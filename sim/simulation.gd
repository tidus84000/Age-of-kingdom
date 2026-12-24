class_name Simulation
extends RefCounted
## Cœur du jeu, totalement séparé de l'affichage.
##
## Règles à respecter (indispensables pour le futur mode en ligne) :
##  - 10 tours par seconde, uniquement des nombres entiers ;
##  - tout hasard passe par `rng` ;
##  - joueurs et bots n'agissent QUE par `commander()`.
## Ainsi, même graine + mêmes commandes = même partie, partout.

const TOURS_PAR_S := 10
const CASE := 1000
const NB_RES := 6
const NEUTRE := -1
const MELEE := 900
const VERSION := 5
const MURS := ["mur", "porte"]
const ENGINS := ["siege", "belier"]  # ne visent que les bâtiments
const MARINE := ["peche", "navire", "bombarde"]
const PLAN_D_EAU := 60  # en dessous, une mare n'est pas navigable
const DUREE_FUSEE := 900  # 90 secondes à tenir
const SECTEUR := 8000
const AGE_REPARER := 2  # âge du fer
const ATTENTE_MAX := 12

var tour := 0
var n := 48  # côté de la carte, en cases
var pop_max := 60
var departs: Array = []
var graine := 0
var rng := RandomNumberGenerator.new()
var joueurs: Array = []  # dictionnaires : civ, stock, voie, age...
var stats: Array = []  # caractéristiques calculées par joueur
var ents: Dictionary = {}  # id -> Entite
var prochain_id := 1
var eau: Dictionary = {}
var bots: Array = []
var gagnant := -2  # -2 : partie en cours
var evenements: Array = []  # pour l'affichage et le son uniquement
var inaccessibles: Dictionary = {}

var grille := AStarGrid2D.new()  # commune : une porte y est un obstacle
var mers := {}  # cases navigables
var _mer := AStarGrid2D.new()
var _grilles := {}  # par équipe : ses propres portes y sont ouvertes
var mission := {}  # état de la mission de campagne, vide en partie libre
var unites: Array = []  # par joueur ; la dernière liste = animaux
var batiments: Array = []
var gisements: Array = []
var _commandes: Array = []
var _morts := false
var _proches: Array = []  # par joueur : gisements proches des dépôts, par ressource
var _secteurs: Array = []  # par joueur : unités rangées par zone, pour chercher vite
var _secteurs_bat: Array = []
var _bat_change := true
var _adversaires: Array = []

# ---------------------------------------------------------------- création

static func nouvelle(p_graine: int, camps: Array, options := {}) -> Simulation:
	## camps : [{"civ": "europe", "niveau": 0, "equipe": 0}, ...] ; niveau 0 = humain, 1 à 5 = bot
	## options : "taille" (cases), "age" (âge de départ), "relief" ("terres", "lac", "baies")
	var s := Simulation.new()
	s.graine = p_graine
	s.rng.seed = p_graine
	s.n = options.get("taille", 48)
	s.pop_max = 70 if camps.size() == 2 else (60 if camps.size() <= 4 else 50)
	var age: int = options.get("age", 0)
	var c := Carte.generer(p_graine, s.n, camps.size(), options.get("relief", "terres"))
	s.eau = c.eau
	s.departs = c.departs
	s._preparer(camps.size())
	for p in c.gisements:
		var g := s._creer(Entite.GISEMENT, c.gisements[p], NEUTRE)
		s._poser_gisement(g, p, Donnees.ressources["gisements"][g.type]["quantite"])
	for j in camps.size():
		var stock := [250, 200, 120, 0, 0, 0]
		for i in NB_RES:
			if Donnees.ressources["age"][i] <= age:
				stock[i] += age * 90 + (100 if i > 2 else 0)
		var voies := []
		for i in age:
			voies.append("a" if (p_graine + i + j) % 2 == 0 else "b")
		s.joueurs.append({"civ": camps[j]["civ"], "niveau": camps[j]["niveau"], "equipe": camps[j].get("equipe", j), "stock": stock,
			"voies": voies, "age": age, "evolution": 0, "voie_en_cours": "", "poids": [5, 4, 1, 0, 0, 0], "elimine": false, "compte": 0, "attente": [],
			"bilan": {"formes": 0, "perdus": 0, "tues": 0, "recolte": 0, "batiments": 0}})
		s.stats.append(Donnees.calculer(camps[j]["civ"], voies, age))
		if camps[j].get("base", "normale") == "aucune":
			continue
		var d: Vector2i = s.departs[j]
		var f := s._creer_batiment("foyer", j, d.x, d.y, true)
		for i in 5 + mini(age, 5):
			s._creer_unite("villageois", j, s.case_libre_autour(f, Vector2i(s.n / 2, s.n / 2) + Vector2i(i % 3, i / 3)))
	for p in c.mammouths:
		s._creer_unite("mammouth", NEUTRE, p)
	s._apres_joueurs()
	if options.has("mission"):
		Mission.preparer(s, options["mission"], options.get("difficulte", 1))
	return s

func _preparer(nb: int) -> void:
	for j in nb:
		unites.append([])
		batiments.append([])
		_proches.append({})
	unites.append([])
	_creer_grille()

func _apres_joueurs() -> void:
	bots.clear()
	_adversaires.clear()
	for j in joueurs.size():
		if joueurs[j]["niveau"] > 0:
			bots.append(Bot.new(j, joueurs[j]["niveau"]))
		_adversaires.append(range(joueurs.size()).filter(func(k): return joueurs[k]["equipe"] != joueurs[j]["equipe"]))

func adversaires(j: int) -> Array:
	return _adversaires[j]

func ennemis(a: int, b: int) -> bool:
	return a != b and (a < 0 or b < 0 or joueurs[a]["equipe"] != joueurs[b]["equipe"])

func dedans(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < n and p.y < n

func _creer_grille() -> void:
	_preparer_grille(grille)
	# Grandes étendues d'eau : là où vont les navires
	var vus := {}
	for p in eau:
		if vus.has(p):
			continue
		var lac := [p]
		vus[p] = true
		var i := 0
		while i < lac.size():
			for v in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				var q: Vector2i = lac[i] + v
				if eau.has(q) and not vus.has(q):
					vus[q] = true
					lac.append(q)
			i += 1
		if lac.size() >= PLAN_D_EAU:
			for q in lac:
				mers[q] = true
	_preparer_grille(_mer)
	_mer.fill_solid_region(_mer.region, true)
	for p in mers:
		_mer.set_point_solid(p, false)
	for q in 6:
		_grilles[q] = AStarGrid2D.new()
		_preparer_grille(_grilles[q])

func _preparer_grille(g: AStarGrid2D) -> void:
	g.region = Rect2i(0, 0, n, n)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	for p in eau:
		g.set_point_solid(p)

func _solidifier(p: Vector2i, oui: bool, amis := -1) -> void:
	var mouille := eau.has(p)
	grille.set_point_solid(p, oui or mouille)
	for q in _grilles:
		_grilles[q].set_point_solid(p, mouille or (oui and q != amis))
	if mers.has(p):
		_mer.set_point_solid(p, oui)

func _grille_de(j: int) -> AStarGrid2D:
	return _grilles[joueurs[j]["equipe"]] if j >= 0 else grille

func _grille_pour(u: Entite) -> AStarGrid2D:
	return _mer if u.type in MARINE else _grille_de(u.joueur)

func _libre_pour(u: Entite) -> AStarGrid2D:
	## Où l'on peut poser une unité : jamais sur une porte.
	return _mer if u.type in MARINE else grille

func _peut_viser(u: Entite, v: Entite) -> bool:
	## Entre la terre et l'eau, on ne se touche qu'à distance.
	if v.genre != Entite.UNITE and not u.type in MARINE:
		return true
	return (u.type in MARINE) == (v.type in MARINE) or carac(u)["portee"] > 2000

func _meme_milieu(u: Entite, v: Entite) -> bool:
	return (u.type in MARINE) == (v.type in MARINE)

func _creer(genre: int, type: String, j: int) -> Entite:
	var e := Entite.new()
	e.id = prochain_id
	prochain_id += 1
	e.genre = genre
	e.type = type
	e.joueur = j
	ents[e.id] = e
	_ranger(e)
	return e

func _ranger(e: Entite) -> void:
	match e.genre:
		Entite.UNITE: unites[e.joueur].append(e)  # -1 : la dernière liste, celle des animaux
		Entite.BATIMENT:
			batiments[e.joueur].append(e)
			_bat_change = true
		Entite.GISEMENT: gisements.append(e)

func _poser_gisement(g: Entite, p: Vector2i, quantite: int) -> void:
	g.cx = p.x
	g.cy = p.y
	g.x = p.x * CASE + CASE / 2
	g.y = p.y * CASE + CASE / 2
	g.px = g.x
	g.py = g.y
	g.quantite = quantite * CASE
	g.pv_max = g.quantite
	_solidifier(p, true)

func _creer_unite(type: String, j: int, p: Vector2i) -> Entite:
	var u := _creer(Entite.UNITE, type, j)
	u.pv_max = carac(u)["pv"] * 100
	u.pv = u.pv_max
	u.x = p.x * CASE + CASE / 2
	u.y = p.y * CASE + CASE / 2
	u.px = u.x
	u.py = u.y
	u.dest = Vector2i(u.x, u.y)
	return u

func _creer_batiment(type: String, j: int, cx: int, cy: int, fini: bool) -> Entite:
	var b := _creer(Entite.BATIMENT, type, j)
	var c := carac(b)
	b.cx = cx
	b.cy = cy
	b.taille = c["taille"]
	b.x = cx * CASE + b.taille * CASE / 2
	b.y = cy * CASE + b.taille * CASE / 2
	b.px = b.x
	b.py = b.y
	b.pv_max = c["pv"] * 100
	b.pv = b.pv_max if fini else b.pv_max / 10
	b.fini = fini
	if not c.get("traversable", false):
		_bloquer(b, true)
		for l in unites:
			for u in l:
				var g := _libre_pour(u)
				if g.is_point_solid(case_de(u)):
					var p := case_libre_autour(b, case_de(u), g)
					u.x = p.x * CASE + CASE / 2
					u.y = p.y * CASE + CASE / 2
					u.chemin = PackedInt32Array()
	return b

func _bloquer(e: Entite, oui: bool) -> void:
	for i in e.taille:
		for k in e.taille:
			_solidifier(Vector2i(e.cx + i, e.cy + k), oui, joueurs[e.joueur]["equipe"] if e.type == "porte" else -1)

# ---------------------------------------------------------------- lecture

func carac(e: Entite) -> Dictionary:
	return stats[e.joueur][e.type] if e.joueur >= 0 else _neutre(e.type)

static var _fiches_neutres := {}
static func _neutre(type: String) -> Dictionary:
	if _fiches_neutres.is_empty():
		_fiches_neutres = Donnees.calculer("europe", [], 0)
	return _fiches_neutres[type]

func case_de(e: Entite) -> Vector2i:
	return Vector2i(e.x / CASE, e.y / CASE)

func est_militaire(u: Entite) -> bool:
	return not u.type in ["villageois", "mammouth", "peche"]

func population(j: int) -> int:
	return unites[j].size()

func population_max(j: int) -> int:
	var n := 0
	for b in batiments[j]:
		if b.fini:
			n += stats[j][b.type].get("population", 0)
	return mini(n, pop_max)

func en_file(j: int) -> int:
	var n := 0
	for b in batiments[j]:
		n += b.file.size()
	return n

func nombre(j: int, type: String, finis_seulement := false) -> int:
	var n := 0
	for e in unites[j]:
		if e.type == type:
			n += 1
	for b in batiments[j]:
		if b.type == type and (b.fini or not finis_seulement):
			n += 1
	return n

func par_metier(j: int) -> Array:
	var n := [0, 0, 0, 0, 0, 0, 0]  # le dernier : bâtisseurs et inoccupés
	for u in unites[j]:
		if u.type == "villageois":
			n[u.metier if u.metier >= 0 else NB_RES] += 1
	return n

func peut_reparer(j: int) -> bool:
	return joueurs[j]["age"] >= AGE_REPARER

func debloque(j: int, type: String) -> bool:
	return stats[j][type].get("age", 0) <= joueurs[j]["age"]

func age_max(j: int) -> int:
	return mission.get("age_max", 9) if j == 0 or not mission.is_empty() else 9

func ressource_ouverte(j: int, i: int) -> bool:
	return Donnees.ressources["age"][i] <= joueurs[j]["age"]

func cout(j: int, type: String) -> Dictionary:
	return stats[j][type]["cout"]

func peut_payer(j: int, c: Dictionary) -> bool:
	for i in NB_RES:
		if joueurs[j]["stock"][i] < c.get(Donnees.ressources["ordre"][i], 0):
			return false
	return true

func _payer(j: int, c: Dictionary, sens := -1) -> void:
	for i in NB_RES:
		joueurs[j]["stock"][i] += sens * c.get(Donnees.ressources["ordre"][i], 0)

func distance(a: Entite, b: Entite) -> int:
	## Du centre de `a` au bord de `b` (ou au centre, si c'est une unité).
	var dx := absi(a.x - b.x)
	var dy := absi(a.y - b.y)
	if b.genre != Entite.UNITE:
		dx = maxi(0, dx - b.taille * CASE / 2)
		dy = maxi(0, dy - b.taille * CASE / 2)
	return _racine(dx * dx + dy * dy)

static func _racine(n: int) -> int:
	return int(sqrt(float(n)))

func mur_en(j: int, cx: int, cy: int) -> Entite:
	for b in batiments[j]:
		if b.type == "mur" and b.cx == cx and b.cy == cy:
			return b
	return null

func peut_placer(type: String, cx: int, cy: int, marge := 0, j := -1) -> bool:
	if type == "porte" and j >= 0 and mur_en(j, cx, cy) != null:
		return true  # une porte se perce dans un mur existant
	var t: int = Donnees.batiments[type]["taille"]
	if type == "port":
		# Sur l'eau navigable, contre la rive et sans boucher la passe
		for x in range(cx, cx + t):
			for y in range(cy, cy + t):
				var p := Vector2i(x, y)
				if not mers.has(p) or _mer.is_point_solid(p):
					return false
		var terre := 0
		var large := 0
		for i in range(-1, t + 1):
			for p in [Vector2i(cx + i, cy - 1), Vector2i(cx + i, cy + t), Vector2i(cx - 1, cy + i), Vector2i(cx + t, cy + i)]:
				if dedans(p):
					terre += 0 if grille.is_point_solid(p) else 1
					large += 0 if _mer.is_point_solid(p) else 1
		return terre >= 2 and large >= 3
	for x in range(cx - marge, cx + t + marge):
		for y in range(cy - marge, cy + t + marge):
			var p := Vector2i(x, y)
			if not dedans(p) or grille.is_point_solid(p):
				return false
	# Les champs ne bloquent pas le passage : on les vérifie à part
	for l in batiments:
		for b in l:
			if b.type == "champ" and cx - marge < b.cx + b.taille and b.cx < cx + t + marge \
					and cy - marge < b.cy + b.taille and b.cy < cy + t + marge:
				return false
	return true

func port_possible() -> bool:
	return not mers.is_empty()

func case_libre_autour(e: Entite, vers: Vector2i, g: AStarGrid2D = null) -> Vector2i:
	## Case libre la plus proche de `vers`, sur les anneaux autour de `e`.
	if g == null:
		g = grille
	for r in range(1, 8 if g == grille and mers.is_empty() else n):
		var mieux := Vector2i(-1, -1)
		var md := 1 << 60
		for p in _anneau(e, r):
			if not g.is_point_solid(p):
				var v: Vector2i = p - vers
				var d := v.x * v.x + v.y * v.y
				if d < md:
					md = d
					mieux = p
		if mieux.x >= 0:
			return mieux
	return vers

func _anneau(e: Entite, r: int) -> Array:
	var res := []
	for x in range(e.cx - r, e.cx + e.taille + r):
		for y in [e.cy - r, e.cy + e.taille + r - 1]:
			if dedans(Vector2i(x, y)):
				res.append(Vector2i(x, y))
	for y in range(e.cy - r + 1, e.cy + e.taille + r - 1):
		for x in [e.cx - r, e.cx + e.taille + r - 1]:
			if dedans(Vector2i(x, y)):
				res.append(Vector2i(x, y))
	return res

# ---------------------------------------------------------------- commandes

func commander(c: Dictionary) -> void:
	_commandes.append(c)

func _executer(c: Dictionary) -> void:
	var j: int = c["j"]
	match c["t"]:
		"aller", "assaut":
			_deplacer_groupe(j, c["ids"], Vector2i(c["x"], c["y"]), Entite.MARCHE if c["t"] == "aller" else Entite.ASSAUT)
		"attaquer":
			var v: Entite = ents.get(c["cible"])
			if v == null or not ennemis(j, v.joueur) or v.genre == Entite.GISEMENT:
				return
			for u in _mes_unites(j, c["ids"]):
				if not _peut_viser(u, v):
					continue
				u.etat = Entite.ATTAQUE
				u.cible = v.id
				u.metier = -1
				u.chemin = PackedInt32Array()
		"recolter":
			var g: Entite = ents.get(c["cible"])
			if g == null:
				return
			for u in _mes_unites(j, c["ids"]):
				if u.type == "villageois" or u.type == "peche":
					if _envoyer_recolter(u, g):
						evenements.append({"t": "recolte_ok", "j": j, "u": u.id, "g": g.id})
		"renfort":  # un villageois de plus sur ce gisement
			var g: Entite = ents.get(c["cible"])
			if g and g.type != "poisson":
				_renforcer(j, _metier_de(g) if g.genre == Entite.GISEMENT else 0, g)
		"renfort_ressource":  # un villageois de plus sur cette ressource, au meilleur endroit
			_renforcer(j, c["r"], null)
		"abriter":
			var b: Entite = ents.get(c["cible"])
			if b and b.joueur == j and places_abri(b) > 0:
				for u in _mes_unites(j, c["ids"]).slice(0, places_abri(b)):
					_envoyer_abri(u, b)
		"alerte":  # tous les villageois courent se cacher
			for u in unites[j]:
				if u.type == "villageois" and u.abri == 0 and u.etat != Entite.VERS_ABRI:
					var refuges: Array = batiments[j].filter(func(b): return places_abri(b) > 0)
					refuges.sort_custom(func(a, b): return distance(u, a) < distance(u, b) or (distance(u, a) == distance(u, b) and a.id < b.id))
					for b in refuges:
						_envoyer_abri(u, b)
						if u.etat == Entite.VERS_ABRI:
							break
		"sortir":  # cible 0 : fin de l'alerte, tout le monde retourne au travail
			for u in unites[j]:
				if u.type == "villageois" and (u.abri > 0 or u.etat == Entite.VERS_ABRI) and (c["cible"] == 0 or c["cible"] == u.abri):
					_sortir(u)
		"batir":  # aider un chantier ou réparer
			var b: Entite = ents.get(c["cible"])
			if b and b.joueur == j and b.genre == Entite.BATIMENT and (not b.fini or (b.pv < b.pv_max and peut_reparer(j))):
				var ids: Array = c.get("ids", [])
				if ids.is_empty():
					_appeler_batisseurs(b, 2)
				for u in _mes_unites(j, ids):
					if u.type == "villageois":
						_envoyer_batir(u, b)
		"construire":
			var type: String = c["type"]
			if not Donnees.batiments.has(type) or not debloque(j, type) or nombre(j, type) >= stats[j][type].get("limite", 999) or not peut_placer(type, c["x"], c["y"], 0, j) or not peut_payer(j, cout(j, type)):
				return
			if type == "fusee" and j != 0 and not mission.is_empty():
				return  # en campagne, la course à l'espace est celle du joueur
			_payer(j, cout(j, type))
			if type == "porte":
				var m := mur_en(j, c["x"], c["y"])
				if m:
					_oter(m)
			var b := _creer_batiment(type, j, c["x"], c["y"], false)
			_appeler_batisseurs(b, 6 if type == "fusee" else (4 if type in ["foyer", "chateau"] else (3 if type == "port" else 2)))
			evenements.append({"t": "chantier", "j": j})
		"murer":  # une ligne de murs, tracée d'un geste
			var poses := []
			for p in c["cases"]:
				if peut_payer(j, cout(j, "mur")) and peut_placer("mur", p.x, p.y):
					_payer(j, cout(j, "mur"))
					poses.append(_creer_batiment("mur", j, p.x, p.y, false))
			for i in mini(3, poses.size()):
				_appeler_batisseurs(poses[i * (poses.size() - 1) / 2], 1)
			if not poses.is_empty():
				evenements.append({"t": "chantier", "j": j})
		"former":
			# Sans les ressources, l'unité est mise en attente au lieu d'être refusée
			if not _former(j, c["type"], c.get("batiment", 0)) and c.get("attendre", false) and debloque(j, c["type"]):
				if joueurs[j]["attente"].size() < ATTENTE_MAX:
					joueurs[j]["attente"].append([c["type"], c.get("batiment", 0)])
		"annuler_attente":
			if c["i"] >= 0 and c["i"] < joueurs[j]["attente"].size():
				joueurs[j]["attente"].remove_at(c["i"])
		"tout_reparer":
			if peut_reparer(j):
				var abimes: Array = batiments[j].filter(func(b): return b.fini and b.pv < b.pv_max)
				for b in abimes.slice(0, 4):
					_appeler_batisseurs(b, 2)
		"annuler":
			var b: Entite = ents.get(c["batiment"])
			if b and b.joueur == j and not b.file.is_empty():
				_payer(j, cout(j, b.file.pop_back()), 1)
				if b.file.is_empty():
					b.file_t = 0
		"ralliement":
			var b: Entite = ents.get(c["batiment"])
			if b and b.joueur == j:
				b.ralliement = Vector2i(c["x"], c["y"])
		"repartition":
			joueurs[j]["poids"] = c["poids"].duplicate()
		"echanger":
			var de: int = c["de"]
			var vers: int = c["vers"]
			if de != vers and joueurs[j]["stock"][de] >= 100 and ressource_ouverte(j, vers) and nombre(j, "marche", true) > 0:
				joueurs[j]["stock"][de] -= 100
				joueurs[j]["stock"][vers] += 55
		"evoluer":
			var s: Dictionary = joueurs[j]
			if s["age"] >= age_max(j) or s["evolution"] > 0:
				return
			var a: Dictionary = Donnees.ages[s["age"] + 1]
			if a["voies"].has(c["voie"]) and peut_payer(j, a["cout"]):
				_payer(j, a["cout"])
				s["evolution"] = a["temps"]
				s["voie_en_cours"] = c["voie"]
		"detruire":
			var e: Entite = ents.get(c["cible"])
			if e and e.joueur == j:
				e.pv = 0
				_morts = true
		"abandonner":
			for l in [unites[j], batiments[j]]:
				for e in l:
					e.pv = 0
			_morts = true

func _oter(b: Entite) -> void:
	## Retire un bâtiment sans fracas (remplacé par un autre).
	ents.erase(b.id)
	batiments[b.joueur].erase(b)
	_bloquer(b, false)
	_bat_change = true
	evenements.append({"t": "vide", "id": b.id})

func abrites(b: Entite) -> int:
	var nb := 0
	for u in unites[b.joueur]:
		if u.abri == b.id:
			nb += 1
	return nb

func places_abri(b: Entite) -> int:
	## Places libres, en comptant ceux qui sont déjà en chemin.
	if b.genre != Entite.BATIMENT or not b.fini or b.pv <= 0:
		return 0
	var nb: int = carac(b).get("abri", 0)
	for u in unites[b.joueur]:
		if u.abri == b.id or (u.etat == Entite.VERS_ABRI and u.cible == b.id):
			nb -= 1
	return nb

func _retenir(u: Entite) -> void:
	## Note le travail en cours pour le reprendre après l'ordre.
	if u.type == "villageois" and u.metier >= 0:
		u.ancien_metier = u.metier
		u.ancien = u.gisement

func _reprendre(u: Entite) -> void:
	var m := u.ancien_metier
	var g: Entite = ents.get(u.ancien)
	u.ancien_metier = -1
	u.ancien = 0
	u.etat = Entite.REPOS
	u.metier = -1
	if m < 0:
		return
	if g == null or not _envoyer_recolter(u, g):
		_chercher(u, m)

func _envoyer_abri(u: Entite, b: Entite) -> void:
	if u.type != "villageois" or u.abri > 0:
		return
	_retenir(u)
	if _aller_vers(u, b):
		u.etat = Entite.VERS_ABRI
		u.cible = b.id
		u.metier = -1
		u.gisement = 0

func _sortir(u: Entite) -> void:
	var b: Entite = ents.get(u.abri)
	if b:
		var p := case_libre_autour(b, Vector2i(n / 2, n / 2))
		u.x = p.x * CASE + CASE / 2
		u.y = p.y * CASE + CASE / 2
		u.px = u.x
		u.py = u.y
	u.abri = 0
	u.cible = 0
	u.chemin = PackedInt32Array()
	_reprendre(u)

func _renforcer(j: int, but: int, g: Entite) -> void:
	## Le villageois est pris sur la ressource dont le joueur a le plus en stock.
	if not ressource_ouverte(j, but):
		return
	var nb := par_metier(j)
	var source := -1
	for i in NB_RES:
		if i != but and nb[i] > 0 and (source < 0 or joueurs[j]["stock"][i] > joueurs[j]["stock"][source]):
			source = i
	var choisi: Entite = null
	for u in unites[j]:
		if u.type == "villageois" and u.metier == source and u.etat != Entite.VERS_CHANTIER and u.etat != Entite.CONSTRUIT:
			if choisi == null or (g != null and distance(u, g) < distance(choisi, g)):
				choisi = u
	if choisi == null:
		evenements.append({"t": "renfort_non", "j": j, "vers": but, "plein": true})
		return
	if not (_envoyer_recolter(choisi, g) if g else _chercher(choisi, but)):
		# Rien à récolter par là : il retourne à ce qu'il faisait
		if source >= 0:
			_chercher(choisi, source)
		evenements.append({"t": "renfort_non", "j": j, "vers": but, "plein": false})
		return
	# Les priorités suivent ce choix, sinon il serait aussitôt rappelé
	joueurs[j]["poids"] = par_metier(j).slice(0, NB_RES)
	evenements.append({"t": "renfort", "j": j, "de": source, "vers": but, "u": choisi.id})
	evenements.append({"t": "recolte_ok", "j": j, "u": choisi.id, "g": choisi.gisement})

func _mes_unites(j: int, ids: Array) -> Array:
	var res := []
	for i in ids:
		var u: Entite = ents.get(i)
		if u and u.joueur == j and u.genre == Entite.UNITE:
			res.append(u)
	return res

func _former(j: int, type: String, id_bat: int) -> bool:
	if not debloque(j, type) or not peut_payer(j, cout(j, type)):
		return false
	var choix: Entite = null
	for b in batiments[j]:
		if b.fini and type in stats[j][b.type].get("forme", []) and b.file.size() < 5 and (id_bat == 0 or b.id == id_bat):
			if choix == null or b.file.size() < choix.file.size():
				choix = b
	if choix:
		_payer(j, cout(j, type))
		choix.file.append(type)
	return choix != null

func _servir_attente(j: int) -> void:
	## Dans l'ordre d'arrivée : la première unité garde la priorité sur les suivantes.
	var file: Array = joueurs[j]["attente"]
	while not file.is_empty():
		if not _former(j, file[0][0], file[0][1] if ents.has(file[0][1]) else 0):
			return
		file.pop_front()

func _deplacer_groupe(j: int, ids: Array, p: Vector2i, etat: int) -> void:
	p = p.clamp(Vector2i.ZERO, Vector2i(n * CASE - 1, n * CASE - 1))
	var tous := _mes_unites(j, ids)
	for flotte in [false, true]:
		var groupe := tous.filter(func(u): return (u.type in MARINE) == flotte)
		if not groupe.is_empty():
			_conduire(groupe, p, etat)

func _conduire(groupe: Array, p: Vector2i, etat: int) -> void:
	var places := _places(p / CASE, groupe.size(), _libre_pour(groupe[0]))
	var voie := _grille_pour(groupe[0])
	var chef: Entite = null
	for i in groupe.size():
		var u: Entite = groupe[i]
		var q: Vector2i = places[i] * CASE + Vector2i(CASE / 2, CASE / 2)
		if u.abri > 0:
			_sortir(u)
		_retenir(u)
		u.cible = 0
		u.metier = -1
		u.etat = etat
		u.dest = q
		# Les suivants reprennent la route du premier quand ils la voient
		if chef and chef.chemin.size() > 1 and maxi(absi(chef.x - u.x), absi(chef.y - u.y)) < 7000 \
				and _degage(case_de(u), _case(chef.chemin[0]), voie) and _degage(_case(chef.chemin[-2]), places[i], voie):
			u.etape = 0
			u.chemin = chef.chemin.duplicate()
			u.chemin[-1] = places[i].x * n + places[i].y
			continue
		_tracer(u, places[i])
		if chef == null:
			chef = u

func _case(c: int) -> Vector2i:
	return Vector2i(c / n, c % n)

func _places(centre: Vector2i, nb: int, g: AStarGrid2D = null) -> Array:
	## nb cases libres et reliées entre elles autour du centre.
	if g == null:
		g = grille
	if g.is_point_solid(centre):
		var f := Entite.new()
		f.cx = centre.x
		f.cy = centre.y
		centre = case_libre_autour(f, centre, g)
	var res := []
	var vus := {centre: true}
	var bord := [centre]
	while res.size() < nb and not bord.is_empty():
		var q: Vector2i = bord.pop_front()
		res.append(q)
		for v in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			var r: Vector2i = q + v
			if dedans(r) and not vus.has(r) and not g.is_point_solid(r):
				vus[r] = true
				bord.append(r)
	while res.size() < nb:
		res.append(centre)
	return res

# ---------------------------------------------------------------- déplacement

func _tracer(u: Entite, but: Vector2i) -> bool:
	## Calcule le chemin ; renvoie faux si le but est inaccessible.
	u.etape = 0
	u.chemin = PackedInt32Array()
	var ici := case_de(u)
	if ici == but:
		u.chemin.append(but.x * n + but.y)
		return true
	var g := _grille_pour(u)
	var brut := g.get_id_path(ici, but, true)
	if brut.size() < 2:
		return false
	# On coupe au plus court quand la voie est dégagée
	var i := 0
	while i < brut.size() - 1:
		var k := mini(i + 7, brut.size() - 1)
		while k > i + 1 and not _degage(brut[i], brut[k], g):
			k -= 1
		u.chemin.append(brut[k].x * n + brut[k].y)
		i = k
	return brut[brut.size() - 1] == but

func _degage(a: Vector2i, b: Vector2i, g: AStarGrid2D) -> bool:
	var d := b - a
	var pas := maxi(absi(d.x), absi(d.y)) * 3
	for i in range(1, pas):
		# Deux points de part et d'autre de la ligne : évite de raser les coins
		var x := a.x * CASE + 500 + d.x * CASE * i / pas
		var y := a.y * CASE + 500 + d.y * CASE * i / pas
		for v in [Vector2i(300, 300), Vector2i(-300, -300), Vector2i(300, -300), Vector2i(-300, 300)]:
			if g.is_point_solid(Vector2i((x + v.x) / CASE, (y + v.y) / CASE)):
				return false
	return true

func _avancer(u: Entite) -> bool:
	## Un pas sur le chemin ; vrai quand on est arrivé.
	if u.etape >= u.chemin.size():
		return true
	var c := u.chemin[u.etape]
	var p := _case(c)
	if _grille_pour(u).is_point_solid(p) and u.etape < u.chemin.size():
		# Un bâtiment est apparu sur la route
		var but := u.chemin[u.chemin.size() - 1]
		var pb := _case(but)
		if _libre_pour(u).is_point_solid(pb):
			pb = _places(pb, 1, _libre_pour(u))[0]
		if not _tracer(u, pb):
			u.chemin = PackedInt32Array()
			return true
		return false
	var dx := p.x * CASE + CASE / 2 - u.x
	var dy := p.y * CASE + CASE / 2 - u.y
	var d := _racine(dx * dx + dy * dy)
	var v: int = carac(u)["vitesse"]
	if d <= v:
		u.x += dx
		u.y += dy
		u.etape += 1
		return u.etape >= u.chemin.size()
	u.x += dx * v / d
	u.y += dy * v / d
	return false

func _insister(u: Entite) -> bool:
	## Arrêté en route (foule, chantier posé sur le chemin) : on repart tant qu'on peut se rapprocher.
	if maxi(absi(u.dest.x - u.x), absi(u.dest.y - u.y)) <= CASE:
		return false
	_tracer(u, u.dest / CASE)
	return not u.chemin.is_empty() and _case(u.chemin[-1]) != case_de(u)

func _ecarter() -> void:
	## Les guerriers se poussent doucement au lieu de s'empiler.
	var cases := {}
	for l in unites:
		for u in l:
			if u.type != "villageois":
				var k: int = (u.x / CASE) * n + u.y / CASE
				if cases.has(k):
					cases[k].append(u)
				else:
					cases[k] = [u]
	for k in cases:
		for v in [0, 1, n, n + 1, n - 1]:
			if not cases.has(k + v):
				continue
			for a in cases[k]:
				for b in cases[k + v]:
					if a == b or (v == 0 and a.id > b.id):
						continue
					var dx: int = b.x - a.x
					var dy: int = b.y - a.y
					var d2 := dx * dx + dy * dy
					if d2 >= 490000:
						continue
					if d2 == 0:
						dx = 1 if a.id % 2 else -1
						dy = 1
						d2 = 2
					var d := maxi(1, _racine(d2))
					_pousser(a, -dx * 35 / d, -dy * 35 / d)
					_pousser(b, dx * 35 / d, dy * 35 / d)

func _pousser(u: Entite, dx: int, dy: int) -> void:
	var p := Vector2i(u.x + dx, u.y + dy)
	if p.x < 0 or p.y < 0 or p.x >= n * CASE or p.y >= n * CASE:
		return
	if not _grille_pour(u).is_point_solid(p / CASE):
		u.x = p.x
		u.y = p.y

# ---------------------------------------------------------------- un tour de jeu

func avancer() -> void:
	if gagnant != -2:
		return
	tour += 1
	for l in unites:
		for u in l:
			u.px = u.x
			u.py = u.y
	_ranger_secteurs()
	for b in bots:
		b.reflechir(self)
	var cs := _commandes
	_commandes = []
	for c in cs:
		_executer(c)
	for j in unites.size():
		for u in unites[j]:
			if u.pv <= 0:
				continue
			if u.recharge > 0:
				u.recharge -= 1
			if u.type == "villageois":
				_villageois(u)
			elif u.type == "peche":
				_pecheur(u)
			elif u.type == "soin":
				_soigneur(u)
			elif u.type == "mammouth":
				_mammouth(u)
			else:
				_guerrier(u)
	for l in batiments:
		for b in l:
			_batiment(b)
	if tour % 2 == 0:
		_ecarter()
	for j in joueurs.size():
		if tour % 60 == j * 7:
			_proches[j] = {}
		if tour % 5 == j % 5:
			_repartir(j)
			_servir_attente(j)
	_evoluer()
	_revenus()
	if _morts:
		_enterrer()
	if tour % 10 == 0:
		_verifier_fin()

func _ranger_secteurs() -> void:
	_secteurs.clear()
	for j in joueurs.size():
		var d := {}
		for u in unites[j]:
			if u.abri > 0:
				continue
			var k: int = (u.x / SECTEUR) * 64 + u.y / SECTEUR
			if d.has(k):
				d[k].append(u)
			else:
				d[k] = [u]
		_secteurs.append(d)
	if _bat_change:
		_bat_change = false
		_secteurs_bat.clear()
		for j in joueurs.size():
			var d := {}
			for b in batiments[j]:
				if b.type != "champ" and not b.type in MURS:
					var k: int = (b.x / SECTEUR) * 64 + b.y / SECTEUR
					if d.has(k):
						d[k].append(b)
					else:
						d[k] = [b]
			_secteurs_bat.append(d)

func _evoluer() -> void:
	for j in joueurs.size():
		var s: Dictionary = joueurs[j]
		if s["evolution"] > 0:
			s["evolution"] -= 1
			if s["evolution"] == 0:
				s["age"] += 1
				s["voies"].append(s["voie_en_cours"])
				var avant: Dictionary = stats[j]
				stats[j] = Donnees.calculer(s["civ"], s["voies"], s["age"])
				for l in [unites[j], batiments[j]]:
					for e in l:
						# Chacun garde sa proportion de vie
						var pm: int = stats[j][e.type]["pv"] * 100
						e.pv = maxi(1, e.pv * (pm / 100) / maxi(1, e.pv_max / 100))
						e.pv_max = pm
				# La nouvelle ressource est exploitée d'office
				for i in NB_RES:
					if Donnees.ressources["age"][i] == s["age"]:
						s["poids"][i] = maxi(s["poids"][i], 2)
				evenements.append({"t": "age", "j": j, "age": s["age"]})

func _revenus() -> void:
	## Or des marchés et compte à rebours des fusées.
	for j in joueurs.size():
		if tour % 20 == 0 and joueurs[j]["age"] >= 2:
			joueurs[j]["stock"][4] += mini(3, nombre(j, "marche", true))
		if joueurs[j]["age"] < 9:
			continue
		var prete := false
		for b in batiments[j]:
			if b.type == "fusee" and b.fini and b.pv > 0:
				prete = true
		if not prete:
			joueurs[j]["compte"] = 0
		elif joueurs[j]["compte"] == 0:
			joueurs[j]["compte"] = DUREE_FUSEE
			evenements.append({"t": "fusee", "j": j})
		else:
			joueurs[j]["compte"] -= 1
			if joueurs[j]["compte"] == 1:
				gagnant = j
				evenements.append({"t": "decollage", "j": j})

func _verifier_fin() -> void:
	if not mission.is_empty():
		Mission.verifier(self)
		return
	var equipes := {}
	for j in joueurs.size():
		if joueurs[j]["elimine"]:
			continue
		var vivant := false
		for b in batiments[j]:
			if b.type == "foyer" and b.pv > 0:
				vivant = true
				break
		if vivant:
			equipes[joueurs[j]["equipe"]] = j
		else:
			joueurs[j]["elimine"] = true
			for l in [unites[j], batiments[j]]:
				for e in l:
					e.pv = 0
			_morts = true
			evenements.append({"t": "elimine", "j": j})
	if equipes.size() == 1:
		gagnant = equipes.values()[0]
	elif equipes.is_empty():
		gagnant = -1

func _enterrer() -> void:
	_morts = false
	for id in ents.keys():
		var e: Entite = ents[id]
		if e.pv > 0 and (e.genre != Entite.GISEMENT or e.quantite > 0):
			continue
		ents.erase(id)
		match e.genre:
			Entite.UNITE:
				unites[e.joueur].erase(e)
				evenements.append({"t": "mort", "id": e.id, "x": e.x, "y": e.y, "type": e.type, "j": e.joueur})
				if e.joueur >= 0:
					joueurs[e.joueur]["bilan"]["perdus"] += 1
				if not mission.is_empty():
					Mission.compter(self, e)
				if e.joueur < 0 and e.type == "mammouth":
					var p := case_de(e)
					if not grille.is_point_solid(p):
						var g := _creer(Entite.GISEMENT, "gibier", NEUTRE)
						_poser_gisement(g, p, Donnees.ressources["gisements"]["gibier"]["quantite"])
						_degager_case(p, g)
			Entite.BATIMENT:
				for u in unites[e.joueur]:
					if u.abri == e.id:
						var p := case_libre_autour(e, Vector2i(n / 2, n / 2))
						u.x = p.x * CASE + CASE / 2
						u.y = p.y * CASE + CASE / 2
						u.abri = 0
						_reprendre(u)
				batiments[e.joueur].erase(e)
				_bat_change = true
				_proches[e.joueur] = {}
				if not stats[e.joueur][e.type].get("traversable", false):
					_bloquer(e, false)
				evenements.append({"t": "ruine", "id": e.id, "x": e.x, "y": e.y, "taille": e.taille, "j": e.joueur})
			Entite.GISEMENT:
				gisements.erase(e)
				evenements.append({"t": "vide", "id": e.id})
				_solidifier(Vector2i(e.cx, e.cy), false)

func _degager_case(p: Vector2i, g: Entite) -> void:
	for l in unites:
		for u in l:
			if case_de(u) == p:
				var q := case_libre_autour(g, p)
				u.x = q.x * CASE + CASE / 2
				u.y = q.y * CASE + CASE / 2

# ---------------------------------------------------------------- villageois

func _repartir(j: int) -> void:
	## Les villageois s'organisent seuls selon les priorités du joueur.
	var actifs := []
	var nb := [0, 0, 0, 0, 0, 0]
	for u in unites[j]:
		if u.type != "villageois":
			continue
		if u.metier >= 0:
			nb[u.metier] += 1
			actifs.append(u)
		elif u.etat == Entite.REPOS:
			actifs.append(u)
	# Chantiers abandonnés
	var murs_vus := false
	for b in batiments[j]:
		if not b.fini and tour % 20 == 0:
			if b.type in MURS:
				# Une même équipe enchaîne toute la ligne : inutile d'appeler tout le monde
				if murs_vus:
					continue
				murs_vus = true
				if unites[j].any(func(u): return (u.etat == Entite.VERS_CHANTIER or u.etat == Entite.CONSTRUIT) and ents.has(u.cible) and ents[u.cible].type in MURS):
					continue
			var occupe := false
			for u in unites[j]:
				if u.cible == b.id and (u.etat == Entite.VERS_CHANTIER or u.etat == Entite.CONSTRUIT):
					occupe = true
					break
			if not occupe:
				_appeler_batisseurs(b, 2)
				return
	var absents := 0
	for u in unites[j]:
		if u.type == "villageois" and u.ancien_metier >= 0 and u.metier < 0 and u.etat != Entite.REPOS:
			nb[u.ancien_metier] += 1
			absents += 1
	var buts := _objectifs(_poids_ouverts(j), actifs.size() + absents)
	for u in actifs:
		if u.metier < 0:
			var m := _plus_grand_manque(buts, nb)
			for essai in NB_RES:
				var r := (m + essai) % NB_RES
				if ressource_ouverte(j, r) and _chercher(u, r):
					nb[u.metier] += 1
					break
	# Un seul changement de métier à la fois, pour éviter les va-et-vient
	if tour % 10 == 0:
		var m := _plus_grand_manque(buts, nb)
		if buts[m] > nb[m]:
			for u in actifs:
				if u.metier >= 0 and nb[u.metier] > buts[u.metier] and u.charge == 0:
					var ancien: int = u.metier
					if not _chercher(u, m):
						_chercher(u, ancien)
					break

func _poids_ouverts(j: int) -> Array:
	var p: Array = joueurs[j]["poids"].duplicate()
	for i in NB_RES:
		if not ressource_ouverte(j, i):
			p[i] = 0
	if p.max() == 0:
		p[0] = 1
	return p

static func _objectifs(poids: Array, total: int) -> Array:
	var somme := 0
	for p in poids:
		somme += p
	var buts := []
	var reste := total
	for i in NB_RES:
		buts.append(total * poids[i] / somme)
		reste -= buts[i]
	while reste > 0:
		var mieux := 0
		var manque := -(1 << 40)
		for i in NB_RES:
			var m: int = total * poids[i] - buts[i] * somme
			if poids[i] > 0 and m > manque:
				manque = m
				mieux = i
		buts[mieux] += 1
		reste -= 1
	return buts

static func _plus_grand_manque(buts: Array, n: Array) -> int:
	var m := 0
	for i in NB_RES:
		if buts[i] - n[i] > buts[m] - n[m]:
			m = i
	return m

func depot_proche(j: int, e: Entite) -> Entite:
	var mieux: Entite = null
	var md := 1 << 60
	for b in batiments[j]:
		if b.fini and stats[j][b.type].get("depot", false):
			var d := distance(e, b)
			if d < md:
				md = d
				mieux = b
	return mieux

func _lister_proches(j: int) -> void:
	## Pour chaque ressource, les gisements les plus proches d'un dépôt.
	var depots := []
	for b in batiments[j]:
		if b.fini and stats[j][b.type].get("depot", false):
			depots.append(b)
	var listes := []
	for i in NB_RES:
		listes.append([])
	for g in gisements:
		if g.quantite <= 0 or g.type == "poisson":
			continue
		var dd := 1 << 40
		for b in depots:
			dd = mini(dd, distance(g, b))
		if dd < 26 * CASE:
			listes[_metier_de(g)].append([dd, g.id])
	for i in NB_RES:
		listes[i].sort()
		_proches[j][i] = listes[i].slice(0, 45)

static var _metiers := {}
static func _metier_de(g: Entite) -> int:
	if _metiers.is_empty():
		for t in Donnees.ressources["gisements"]:
			_metiers[t] = Donnees.ressources["ordre"].find(Donnees.ressources["gisements"][t]["donne"])
	return _metiers[g.type]

func _chercher(u: Entite, metier: int) -> bool:
	## Trouve le meilleur gisement pour ce métier et y envoie le villageois.
	var occupes := {}
	for v in unites[u.joueur]:
		if v.gisement > 0 and v != u and v.metier >= 0:
			occupes[v.gisement] = occupes.get(v.gisement, 0) + 1
	var mieux: Entite = null
	var md := 1 << 60
	if _proches[u.joueur].is_empty():
		_lister_proches(u.joueur)
	for x in _proches[u.joueur][metier]:
		if x[0] * 3 >= md:
			break  # la liste est triée : plus rien de meilleur ensuite
		var g: Entite = ents.get(x[1])
		if g == null or g.quantite <= 0:
			continue
		var pris: int = occupes.get(g.id, 0)
		if pris >= (6 if g.type == "gibier" else 3) or inaccessibles.get(g.id, 0) > tour:
			continue
		var d: int = distance(u, g) + x[0] * 3 + pris * 700
		if d < md:
			md = d
			mieux = g
	if metier == 0:
		for b in batiments[u.joueur]:
			if b.type == "champ" and b.fini and occupes.get(b.id, 0) < 2:
				var dep := depot_proche(u.joueur, b)
				var d := distance(u, b) + (distance(b, dep) * 3 if dep else 0) + 2500
				if d < md:
					md = d
					mieux = b
	if mieux == null:
		u.metier = -1
		u.gisement = 0
		u.etat = Entite.REPOS
		return false
	return _envoyer_recolter(u, mieux)

func _envoyer_recolter(u: Entite, g: Entite) -> bool:
	if u.type == "peche":
		if g.type != "poisson" or not _aller_vers(u, g):
			return false
		u.gisement = g.id
		u.etat = Entite.VERS_GISEMENT
		return true
	var metier := 0
	if g.type == "poisson":
		return false
	if g.genre == Entite.GISEMENT:
		metier = _metier_de(g)
		if not ressource_ouverte(u.joueur, metier):
			return false
	elif g.type != "champ" or g.joueur != u.joueur or not g.fini:
		return false
	u.cible = 0
	if u.charge > 0 and u.charge_type != metier:
		# On rapporte d'abord ce qu'on porte
		u.metier = metier
		u.gisement = g.id
		_rapporter(u)
		return true
	if not _aller_vers(u, g):
		inaccessibles[g.id] = tour + 300
		u.metier = -1
		u.gisement = 0
		u.etat = Entite.REPOS
		return false
	u.metier = metier
	u.gisement = g.id
	u.etat = Entite.VERS_GISEMENT
	return true

func _aller_vers(u: Entite, e: Entite) -> bool:
	if e.type == "champ":
		return _tracer(u, Vector2i(e.cx + u.id % 2, e.cy + (u.id / 2) % 2))
	# Premier essai : la case la plus proche ; sinon, les autres côtés
	var ici := case_de(u)
	var cases := _anneau(e, 1).filter(func(p): return not _libre_pour(u).is_point_solid(p))
	if e.genre == Entite.BATIMENT and e.type in MURS and e.joueur == u.joueur:
		# On construit un rempart depuis l'intérieur, pour ne pas rester dehors
		for b in batiments[u.joueur]:
			if b.type == "foyer":
				ici = case_de(b)
				break
	cases.sort_custom(func(a, b):
		var da: Vector2i = a - ici
		var db: Vector2i = b - ici
		var na := da.x * da.x + da.y * da.y
		var nb := db.x * db.x + db.y * db.y
		return na < nb or (na == nb and a < b))
	for i in mini(cases.size(), 6):
		if _tracer(u, cases[i * (cases.size() - 1) / 5 if cases.size() > 5 else i]):
			return true
	return false

func _rapporter(u: Entite) -> void:
	var d := depot_proche(u.joueur, u)
	if d == null or not _aller_vers(u, d):
		u.etat = Entite.REPOS
		u.metier = -1
		u.charge = 0
		return
	u.cible = d.id
	u.etat = Entite.RAPPORTE

func _appeler_batisseurs(b: Entite, n: int) -> void:
	var dispo := []
	for u in unites[b.joueur]:
		if u.type == "villageois" and not u.etat in [Entite.VERS_CHANTIER, Entite.CONSTRUIT, Entite.MARCHE, Entite.ASSAUT, Entite.VERS_ABRI, Entite.ABRITE]:
			dispo.append([distance(u, b), u.id])
	dispo.sort()
	for i in mini(n, dispo.size()):
		_envoyer_batir(ents[dispo[i][1]], b)

func _envoyer_batir(u: Entite, b: Entite) -> void:
	if _aller_vers(u, b):
		u.etat = Entite.VERS_CHANTIER
		u.cible = b.id
		u.metier = -1
		u.gisement = 0

func _villageois(u: Entite) -> void:
	match u.etat:
		Entite.MARCHE, Entite.ASSAUT:
			# L'ordre d'abord ; une fois arrivé, on reprend son travail
			if _avancer(u) and not _insister(u):
				_reprendre(u)
		Entite.VERS_ABRI:
			var b: Entite = ents.get(u.cible)
			if b == null or b.pv <= 0:
				u.cible = 0
				_reprendre(u)
			elif _avancer(u):
				if distance(u, b) <= 1500:
					u.etat = Entite.ABRITE
					u.abri = b.id
					u.cible = 0
					u.x = b.x
					u.y = b.y
				elif not _aller_vers(u, b):
					_reprendre(u)
		Entite.ABRITE:
			var b: Entite = ents.get(u.abri)
			if b == null or b.pv <= 0:
				_reprendre(u)
				u.abri = 0
			elif tour % 10 == 0:
				u.pv = mini(u.pv_max, u.pv + u.pv_max / 50)
		Entite.ATTAQUE:
			_combattre(u)
		Entite.VERS_GISEMENT:
			var g: Entite = ents.get(u.gisement)
			if g == null:
				_chercher(u, u.metier)
			elif _avancer(u):
				if distance(u, g) <= MELEE:
					u.etat = Entite.RECOLTE
				else:
					inaccessibles[g.id] = tour + 300
					_chercher(u, u.metier)
		Entite.RECOLTE:
			var g: Entite = ents.get(u.gisement)
			if g == null or (g.genre == Entite.GISEMENT and g.quantite <= 0):
				if u.charge > 0:
					_rapporter(u)
				else:
					_chercher(u, u.metier)
				return
			var s: Dictionary = stats[u.joueur]
			var pris: int = Donnees.ressources["vitesse"][g.type] * s["recolte"][u.metier] / 100
			if g.genre == Entite.GISEMENT:
				pris = mini(pris, g.quantite)
				g.quantite -= pris
				if g.quantite <= 0:
					_morts = true
			u.charge_type = u.metier
			u.charge += pris
			if u.charge >= s["villageois"]["charge"] * CASE:
				_rapporter(u)
		Entite.RAPPORTE:
			var d: Entite = ents.get(u.cible)
			if d == null:
				_rapporter(u)
			elif _avancer(u):
				var gain := u.charge / CASE
				joueurs[u.joueur]["stock"][u.charge_type] += gain
				joueurs[u.joueur]["bilan"]["recolte"] += gain
				u.charge = 0
				u.cible = 0
				var g: Entite = ents.get(u.gisement)
				if g:
					_envoyer_recolter(u, g)
				elif u.metier >= 0:
					_chercher(u, u.metier)
				else:
					u.etat = Entite.REPOS
		Entite.VERS_CHANTIER:
			var b: Entite = ents.get(u.cible)
			if b == null:
				u.etat = Entite.REPOS
				u.cible = 0
			elif _avancer(u):
				u.etat = Entite.CONSTRUIT
		Entite.CONSTRUIT:
			var b: Entite = ents.get(u.cible)
			if b == null or (b.fini and b.pv >= b.pv_max):
				u.etat = Entite.REPOS
				u.cible = 0
				if b and b.type == "champ":
					_envoyer_recolter(u, b)
				elif b and carac(b).get("depot", false):
					_inaugurer(u, b)
				elif b == null or b.type in MURS:
					var suite := _mur_suivant(u)
					if suite:
						_envoyer_batir(u, suite)
				return
			var c := carac(b)
			var total: int = c["temps"] * 100
			var pas: int = stats[u.joueur]["construction"]
			if b.fini:
				b.pv = mini(b.pv_max, b.pv + b.pv_max * pas / (total * 2))
				return
			b.avance += pas
			b.pv = mini(b.pv_max, b.pv + b.pv_max * 9 / 10 * pas / total)
			if b.avance >= total:
				b.fini = true
				if stats[b.joueur][b.type].get("depot", false):
					_proches[b.joueur] = {}
				b.pv = mini(b.pv_max, b.pv + 100)
				joueurs[b.joueur]["bilan"]["batiments"] += 1
				evenements.append({"t": "fini", "j": b.joueur, "type": b.type, "x": b.x, "y": b.y})

func _pecheur(u: Entite) -> void:
	## Va seul du banc de poissons le plus proche au port, sans jamais s'arrêter.
	match u.etat:
		Entite.MARCHE, Entite.ASSAUT, Entite.ATTAQUE:
			if u.etat == Entite.ATTAQUE or (_avancer(u) and not _insister(u)):
				u.etat = Entite.REPOS
				u.cible = 0
		Entite.VERS_GISEMENT, Entite.RECOLTE:
			var g: Entite = ents.get(u.gisement)
			if g == null or g.quantite <= 0:
				if u.charge > 0:
					_rapporter_peche(u)
				else:
					u.etat = Entite.REPOS
			elif u.etat == Entite.VERS_GISEMENT:
				if _avancer(u):
					u.etat = Entite.RECOLTE if distance(u, g) <= MELEE else Entite.REPOS
			else:
				var s: Dictionary = stats[u.joueur]
				var pris: int = mini(g.quantite, Donnees.ressources["vitesse"]["poisson"] * s["recolte"][0] / 100)
				g.quantite -= pris
				if g.quantite <= 0:
					_morts = true
				u.charge_type = 0
				u.charge += pris
				if u.charge >= s["peche"]["charge"] * CASE:
					_rapporter_peche(u)
		Entite.RAPPORTE:
			if not ents.has(u.cible):
				_rapporter_peche(u)
			elif _avancer(u):
				var gain := u.charge / CASE
				joueurs[u.joueur]["stock"][0] += gain
				joueurs[u.joueur]["bilan"]["recolte"] += gain
				u.charge = 0
				u.cible = 0
				var g: Entite = ents.get(u.gisement)
				if g == null or not _envoyer_recolter(u, g):
					u.etat = Entite.REPOS
		_:
			if (tour + u.id) % 10 == 0:
				var mieux: Entite = null
				var md := 1 << 60
				for g in gisements:
					if g.type == "poisson" and g.quantite > 0:
						var d := distance(u, g)
						for v in unites[u.joueur]:
							if v != u and v.gisement == g.id:
								d += 4 * CASE
						if d < md:
							md = d
							mieux = g
				if mieux:
					_envoyer_recolter(u, mieux)

func _rapporter_peche(u: Entite) -> void:
	var port: Entite = null
	for b in batiments[u.joueur]:
		if b.type == "port" and b.fini and (port == null or distance(u, b) < distance(u, port)):
			port = b
	if port and _aller_vers(u, port):
		u.cible = port.id
		u.etat = Entite.RAPPORTE
	else:
		u.etat = Entite.REPOS
		u.gisement = 0

func _mur_suivant(u: Entite) -> Entite:
	var mieux: Entite = null
	var md := 14 * CASE
	for b in batiments[u.joueur]:
		if not b.fini and b.type in MURS:
			var d := distance(u, b)
			for v in unites[u.joueur]:
				if v != u and v.cible == b.id:
					d += 5 * CASE  # un collègue s'en occupe déjà
			if d < md:
				md = d
				mieux = b
	return mieux

func _inaugurer(u: Entite, b: Entite) -> void:
	## Dépôt terminé : on y vide son sac, puis on exploite ce qu'il y a de plus près.
	if u.charge > 0:
		var gain := u.charge / CASE
		joueurs[u.joueur]["stock"][u.charge_type] += gain
		joueurs[u.joueur]["bilan"]["recolte"] += gain
		u.charge = 0
	var occupes := {}
	for v in unites[u.joueur]:
		if v.gisement > 0 and v != u and v.metier >= 0:
			occupes[v.gisement] = occupes.get(v.gisement, 0) + 1
	var liste := []
	for g in gisements:
		if g.quantite > 0 and g.type != "poisson" and occupes.get(g.id, 0) < 3 and inaccessibles.get(g.id, 0) <= tour and ressource_ouverte(u.joueur, _metier_de(g)):
			var d := distance(g, b)
			if d < 9 * CASE:
				liste.append([d, g.id])
	liste.sort()
	for x in liste.slice(0, 6):
		if _envoyer_recolter(u, ents[x[1]]):
			u.ancien_metier = -1
			if joueurs[u.joueur]["niveau"] == 0:
				joueurs[u.joueur]["poids"] = par_metier(u.joueur).slice(0, NB_RES)
			return

# ---------------------------------------------------------------- combat

func _guerrier(u: Entite) -> void:
	match u.etat:
		Entite.MARCHE:
			if _avancer(u) and not _insister(u):
				u.etat = Entite.REPOS
				u.dest = Vector2i(u.x, u.y)
		Entite.ATTAQUE:
			_combattre(u)
		_:  # ASSAUT ou REPOS : on engage ce qu'on voit
			if u.cible != 0:
				var v: Entite = ents.get(u.cible)
				if v == null or v.pv <= 0:
					u.cible = 0
				elif v.genre == Entite.BATIMENT and not u.type in ENGINS and (tour + u.id) % 10 == 0:
					var mieux := _ennemi_proche(u, carac(u)["vision"] * CASE, false)
					# Devant un mur, seulement pour qui est vraiment à portée
					if mieux and (not v.type in MURS or distance(u, mieux) <= carac(u)["portee"]):
						u.cible = mieux.id
			if u.cible == 0 and (tour + u.id) % 4 == 0:
				var v := _batiment_proche(u) if u.type in ENGINS else null
				if v == null and u.type != "belier":
					v = _ennemi_proche(u, carac(u)["vision"] * CASE, true)
				if v:
					u.cible = v.id
					u.chemin = PackedInt32Array()
				elif u.chemin.is_empty():
					var but := u.dest / CASE
					if maxi(absi(u.dest.x - u.x), absi(u.dest.y - u.y)) > 1500:
						if not _tracer(u, but):
							var m := _breche(u, u.dest) if u.etat == Entite.ASSAUT and not u.type in MARINE else null
							if m:
								u.cible = m.id
								u.chemin = PackedInt32Array()
							elif u.chemin.is_empty():
								u.dest = Vector2i(u.x, u.y)
					elif u.etat == Entite.ASSAUT:
						u.etat = Entite.REPOS
			if u.cible != 0:
				_combattre(u)
			elif not u.chemin.is_empty() and _avancer(u):
				u.chemin = PackedInt32Array()
				if u.etat == Entite.ASSAUT:
					u.etat = Entite.REPOS

func _soigneur(u: Entite) -> void:
	## Suit les ordres de marche, et le reste du temps soigne le blessé le plus proche.
	if u.etat == Entite.MARCHE:
		if _avancer(u) and not _insister(u):
			u.etat = Entite.REPOS
			u.dest = Vector2i(u.x, u.y)
		return
	if u.etat == Entite.ATTAQUE:
		# Il ne se bat pas : il accompagne l'assaut
		var v: Entite = ents.get(u.cible)
		u.etat = Entite.ASSAUT
		u.cible = 0
		if v:
			u.dest = Vector2i(v.x, v.y)
			_tracer(u, _places(case_de(v), 1)[0])
	var b: Entite = ents.get(u.cible)
	if u.cible != 0 and (b == null or b.pv <= 0 or b.pv >= b.pv_max or ennemis(u.joueur, b.joueur)):
		u.cible = 0
		b = null
		u.chemin = PackedInt32Array()
	if b == null and (tour + u.id) % 4 == 0:
		b = _blesse_proche(u)
		if b:
			u.cible = b.id
			u.chemin = PackedInt32Array()
	if b:
		var c := carac(u)
		if distance(u, b) <= c["portee"]:
			u.chemin = PackedInt32Array()
			if u.recharge == 0:
				u.recharge = c["cadence"]
				b.pv = mini(b.pv_max, b.pv + 300 + b.pv_max * 5 / 100)
				evenements.append({"t": "soin", "x": b.x, "y": b.y, "j": u.joueur})
		else:
			if u.chemin.is_empty() or (tour + u.id) % 10 == 0:
				_tracer(u, case_de(b))
			if _avancer(u):
				u.chemin = PackedInt32Array()
	elif not u.chemin.is_empty():
		if _avancer(u):
			u.chemin = PackedInt32Array()
			u.etat = Entite.REPOS
			u.dest = Vector2i(u.x, u.y)
	elif u.etat == Entite.ASSAUT:
		if maxi(absi(u.dest.x - u.x), absi(u.dest.y - u.y)) < 1500 or not _tracer(u, u.dest / CASE):
			u.etat = Entite.REPOS

func _blesse_proche(u: Entite) -> Entite:
	var mieux: Entite = null
	var md := 9 * CASE
	for j in joueurs.size():
		if ennemis(u.joueur, j):
			continue
		for v in unites[j]:
			if v.pv < v.pv_max and v.pv > 0 and v != u and v.abri == 0 and not v.type in MARINE and absi(v.x - u.x) < md and absi(v.y - u.y) < md:
				var d := distance(u, v)
				if d < md:
					md = d
					mieux = v
	return mieux

func _batiment_proche(u: Entite) -> Entite:
	var mieux: Entite = null
	var md: int = 9 * CASE
	for j in _adversaires[u.joueur]:
		for b in batiments[j]:
			if b.type != "champ" and not b.type in MURS and absi(b.x - u.x) < 12 * CASE and absi(b.y - u.y) < 12 * CASE and b.pv > 0:
				var d := distance(u, b)
				if d < md:
					md = d
					mieux = b
	return mieux

func _mammouth(u: Entite) -> void:
	if u.cible != 0:
		var v: Entite = ents.get(u.cible)
		var loin := maxi(absi(u.dest.x - u.x), absi(u.dest.y - u.y)) > 7 * CASE
		if v == null or v.pv <= 0 or loin:
			u.cible = 0
			_tracer(u, u.dest / CASE)
		else:
			_combattre(u)
			return
	if not u.chemin.is_empty():
		if _avancer(u):
			u.chemin = PackedInt32Array()
	elif tour % 50 == u.id % 50:
		if u.pv < u.pv_max:
			u.pv = mini(u.pv_max, u.pv + u.pv_max / 20)
		if rng.randi_range(0, 3) == 0:
			var p := u.dest / CASE + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-2, 2))
			if dedans(p) and not grille.is_point_solid(p):
				_tracer(u, p)

func _ennemi_proche(u: Entite, rayon: int, avec_batiments: bool) -> Entite:
	var mieux: Entite = null
	var md := rayon + 1
	var portee: int = carac(u).get("portee", 0)
	var marin := u.type in MARINE
	if u.genre == Entite.BATIMENT:
		portee = 1 << 30  # une tour tire aussi bien sur l'eau
	var x0 := maxi(0, u.x - rayon) / SECTEUR
	var x1 := (u.x + rayon) / SECTEUR
	var y0 := maxi(0, u.y - rayon) / SECTEUR
	var y1 := (u.y + rayon) / SECTEUR
	for j in _adversaires[u.joueur]:
		var zone: Dictionary = _secteurs[j]
		for sx in range(x0, x1 + 1):
			for sy in range(y0, y1 + 1):
				if not zone.has(sx * 64 + sy):
					continue
				for v in zone[sx * 64 + sy]:
					if absi(v.x - u.x) < md and absi(v.y - u.y) < md and v.pv > 0:
						# À distance égale, les guerriers passent avant les villageois
						var d := distance(u, v) + (1500 if v.type == "villageois" else 0)
						if d < md:
							if (v.type in MARINE) != marin and (portee < 2000 or distance(u, v) > portee):
								continue  # sur l'eau quand on est à terre, ou l'inverse
							md = d
							mieux = v
	if mieux == null and avec_batiments:
		x0 = maxi(0, u.x - rayon - 2000) / SECTEUR
		x1 = (u.x + rayon + 2000) / SECTEUR
		y0 = maxi(0, u.y - rayon - 2000) / SECTEUR
		y1 = (u.y + rayon + 2000) / SECTEUR
		for j in _adversaires[u.joueur]:
			var zone: Dictionary = _secteurs_bat[j]
			for sx in range(x0, x1 + 1):
				for sy in range(y0, y1 + 1):
					for b in zone.get(sx * 64 + sy, []):
						if b.pv > 0:
							var d := distance(u, b)
							if d < md and (not marin or d <= portee):
								md = d
								mieux = b
	return mieux

func _combattre(u: Entite) -> void:
	var v: Entite = ents.get(u.cible)
	if v == null or v.pv <= 0 or v.abri > 0:
		u.cible = 0
		u.chemin = PackedInt32Array()
		if u.etat == Entite.ATTAQUE:
			if u.ancien > 0 and ents.has(u.ancien) and est_militaire(u):
				u.cible = u.ancien
				u.ancien = 0
				return
			u.etat = Entite.REPOS
			u.dest = Vector2i(u.x, u.y)
		return
	var c := carac(u)
	if distance(u, v) <= c["portee"]:
		u.chemin = PackedInt32Array()
		if u.recharge == 0:
			u.recharge = c["cadence"]
			_frapper(u, v, c)
		return
	if not _meme_milieu(u, v) and u.genre == Entite.UNITE and (v.genre == Entite.UNITE or u.type in MARINE):
		# De la rive à l'eau : on s'approche si c'est un ordre, sinon on laisse filer
		if u.etat != Entite.ATTAQUE:
			u.cible = 0
			u.chemin = PackedInt32Array()
			return
		if u.chemin.is_empty():
			_tracer(u, _places(case_de(v), 1, _libre_pour(u))[0])
		if _avancer(u):
			u.cible = 0
			u.etat = Entite.REPOS
			u.dest = Vector2i(u.x, u.y)
			u.chemin = PackedInt32Array()
		return
	if u.chemin.is_empty() or (tour + u.id) % 8 == 0:
		var barre := false
		if v.genre == Entite.UNITE:
			barre = not _tracer(u, case_de(v))
		elif u.chemin.is_empty():
			barre = not _aller_vers(u, v)
		var m := _breche(u, Vector2i(v.x, v.y)) if barre and not v.type in MURS and u.joueur >= 0 else null
		if m:
			# Un rempart barre la route : on l'abat, puis on revient à sa cible
			u.ancien = v.id if u.etat == Entite.ATTAQUE else 0
			u.cible = m.id
			u.chemin = PackedInt32Array()
			return
		if barre and v.genre != Entite.UNITE:
			u.cible = 0
			if u.etat == Entite.ATTAQUE:
				u.etat = Entite.REPOS
			return
	if _avancer(u):
		u.chemin = PackedInt32Array()

func _breche(u: Entite, but: Vector2i) -> Entite:
	## Le pan de mur ennemi le plus commode à abattre pour aller vers `but`.
	var mieux: Entite = null
	var md := 1 << 60
	for j in _adversaires[u.joueur]:
		for b in batiments[j]:
			if b.type in MURS and b.pv > 0:
				var d := distance(u, b)
				if d < 16 * CASE:
					d = d * 2 + maxi(absi(b.x - but.x), absi(b.y - but.y))
					if d < md:
						md = d
						mieux = b
	return mieux

func _frapper(a: Entite, v: Entite, c: Dictionary) -> void:
	var force: int = c["attaque"]
	var bonus: Dictionary = c.get("bonus", {})
	if a.genre == Entite.BATIMENT:
		force = force * (100 + 15 * abrites(a)) / 100  # les abrités aident à tirer
	force = force * bonus.get("batiment" if v.genre == Entite.BATIMENT else v.type, 100) / 100
	v.pv -= maxi(1, force * (100 - carac(v).get("armure", 0)) / 100)
	v.vu_t = tour
	evenements.append({"t": "tir" if c["portee"] > 2000 else "coup", "son": c.get("son", "arc" if joueurs[maxi(0, a.joueur)]["age"] < 4 else "fusil"), "de": a.id, "vers": v.id, "x": a.x, "y": a.y, "x2": v.x, "y2": v.y, "j": a.joueur, "cj": v.joueur})
	if v.pv <= 0:
		_morts = true
		if a.joueur >= 0 and v.joueur >= 0:
			joueurs[a.joueur]["bilan"]["tues"] += 1
	elif v.genre == Entite.UNITE and v.cible == 0 and a.genre == Entite.UNITE:
		# On riposte, sauf si on a reçu l'ordre de se replier
		if v.type == "mammouth" or (est_militaire(v) and v.type != "soin" and v.etat != Entite.MARCHE and _peut_viser(v, a) and v.type != "belier"):
			v.cible = a.id
			v.chemin = PackedInt32Array()

# ---------------------------------------------------------------- bâtiments

func _batiment(b: Entite) -> void:
	if not b.fini or b.pv <= 0:
		return
	var c := carac(b)
	if c.has("attaque"):
		if b.recharge > 0:
			b.recharge -= 1
		elif (tour + b.id) % 3 == 0:
			var v := _ennemi_proche(b, c["portee"], false)
			if v:
				b.recharge = c["cadence"]
				_frapper(b, v, c)
	if b.type == "port" and tour % 10 == b.id % 10:
		for u in unites[b.joueur]:  # les navires se réparent à quai
			if u.type in MARINE and u.pv < u.pv_max and distance(u, b) < 2500:
				u.pv = mini(u.pv_max, u.pv + u.pv_max / 40)
	if b.file.is_empty():
		return
	var type: String = b.file[0]
	var j := b.joueur
	if b.file_t >= stats[j][type]["temps"]:
		if population(j) >= population_max(j):
			return
		b.file.pop_front()
		b.file_t = 0
		var vers := b.ralliement / CASE if b.ralliement.x >= 0 else Vector2i(b.cx + b.taille, b.cy + b.taille)
		var u := _creer_unite(type, j, case_libre_autour(b, vers, _mer if type in MARINE else grille))
		joueurs[j]["bilan"]["formes"] += 1
		evenements.append({"t": "forme", "j": j, "type": type})
		if b.ralliement.x >= 0 and not type in ["villageois", "peche"]:
			_deplacer_groupe(j, [u.id], b.ralliement, Entite.ASSAUT)
	else:
		b.file_t += 1

# ---------------------------------------------------------------- sauvegarde

func sauver() -> Dictionary:
	var liste := []
	for id in ents:
		liste.append(ents[id].en_dico())
	var bs := []
	for b in bots:
		bs.append(b.memoire.duplicate(true))
	# L'ordre des listes compte : il fait partie de l'état de la partie
	var ordre := []
	for l in unites + batiments + [gisements]:
		ordre.append(l.map(func(e): return e.id))
	return {"version": VERSION, "tour": tour, "n": n, "pop_max": pop_max, "departs": departs.duplicate(), "graine": graine, "rng": rng.state,
		"joueurs": joueurs.duplicate(true), "ents": liste, "ordre": ordre, "prochain_id": prochain_id, "eau": eau.duplicate(), "bots": bs,
		"gagnant": gagnant, "inaccessibles": inaccessibles.duplicate(), "mission": mission.duplicate(true), "proches": _proches.duplicate(true), "commandes": _commandes.duplicate(true)}

static func charger(d: Dictionary) -> Simulation:
	if d.get("version", 0) != VERSION:
		return null
	var s := Simulation.new()
	d = d.duplicate(true)
	for k in ["tour", "n", "pop_max", "departs", "graine", "joueurs", "eau", "prochain_id", "gagnant", "inaccessibles", "mission"]:
		s.set(k, d[k])
	s.rng.seed = s.graine
	s.rng.state = d["rng"]
	s._preparer(s.joueurs.size())
	s._proches = d["proches"]
	s._commandes = d["commandes"]
	for j in s.joueurs:
		s.stats.append(Donnees.calculer(j["civ"], j["voies"], j["age"]))
	for x in d["ents"]:
		var e := Entite.depuis(x)
		s.ents[e.id] = e
		if e.genre == Entite.GISEMENT or (e.genre == Entite.BATIMENT and not Donnees.batiments[e.type].get("traversable", false)):
			s._bloquer(e, true)
	var listes := s.unites + s.batiments + [s.gisements]
	for i in listes.size():
		for id in d["ordre"][i]:
			listes[i].append(s.ents[id])
	s._apres_joueurs()
	for i in s.bots.size():
		s.bots[i].memoire = d["bots"][i]
	return s

func empreinte() -> int:
	## Résumé de la partie : deux appareils synchronisés ont la même.
	return hash(var_to_str(sauver()))
