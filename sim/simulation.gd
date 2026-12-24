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
const N := Carte.N
const POP_MAX := 60
const NEUTRE := -1
const MELEE := 900
const VERSION := 1

var tour := 0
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

var grille := AStarGrid2D.new()
var unites: Array = [[], [], []]  # par joueur ; la dernière liste = animaux
var batiments: Array = [[], []]
var gisements: Array = []
var _commandes: Array = []
var _morts := false

# ---------------------------------------------------------------- création

static func nouvelle(p_graine: int, civs: Array, niveaux: Array) -> Simulation:
	## niveaux[j] : 0 = humain, 1 à 5 = bot
	var s := Simulation.new()
	s.graine = p_graine
	s.rng.seed = p_graine
	var c := Carte.generer(p_graine)
	s.eau = c["eau"]
	s._creer_grille()
	for p in c["gisements"]:
		var g := s._creer(Entite.GISEMENT, c["gisements"][p], NEUTRE)
		s._poser_gisement(g, p, Donnees.ressources["gisements"][g.type]["quantite"])
	for j in 2:
		s.joueurs.append({"civ": civs[j], "niveau": niveaux[j], "stock": [250, 200, 100], "voie": "", "age": 0,
			"evolution": 0, "voie_en_cours": "", "poids": [5, 4, 1],
			"bilan": {"formes": 0, "perdus": 0, "tues": 0, "recolte": 0, "batiments": 0}})
		s.stats.append(Donnees.calculer(civs[j], ""))
		var d: Vector2i = Carte.DEPARTS[j]
		var f := s._creer_batiment("foyer", j, d.x, d.y, true)
		for i in 5:
			s._creer_unite("villageois", j, s.case_libre_autour(f, Vector2i(d.x + (3 if j == 0 else -1), d.y + i - 1)))
	for p in c["mammouths"]:
		s._creer_unite("mammouth", NEUTRE, p)
	s._creer_bots()
	return s

func _creer_bots() -> void:
	bots.clear()
	for j in joueurs.size():
		if joueurs[j]["niveau"] > 0:
			bots.append(Bot.new(j, joueurs[j]["niveau"]))

func _creer_grille() -> void:
	grille.region = Rect2i(0, 0, N, N)
	grille.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grille.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grille.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grille.update()
	for p in eau:
		grille.set_point_solid(p)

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
		Entite.UNITE: unites[e.joueur if e.joueur >= 0 else 2].append(e)
		Entite.BATIMENT: batiments[e.joueur].append(e)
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
	grille.set_point_solid(p)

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
				if grille.is_point_solid(case_de(u)):
					var p := case_libre_autour(b, case_de(u))
					u.x = p.x * CASE + CASE / 2
					u.y = p.y * CASE + CASE / 2
					u.chemin = PackedInt32Array()
	return b

func _bloquer(e: Entite, oui: bool) -> void:
	for i in e.taille:
		for k in e.taille:
			grille.set_point_solid(Vector2i(e.cx + i, e.cy + k), oui)

# ---------------------------------------------------------------- lecture

func carac(e: Entite) -> Dictionary:
	return stats[e.joueur][e.type] if e.joueur >= 0 else Donnees.unites[e.type]

func case_de(e: Entite) -> Vector2i:
	return Vector2i(e.x / CASE, e.y / CASE)

func est_militaire(u: Entite) -> bool:
	return u.type != "villageois" and u.type != "mammouth"

func population(j: int) -> int:
	return unites[j].size()

func population_max(j: int) -> int:
	var n := 0
	for b in batiments[j]:
		if b.fini:
			n += stats[j][b.type].get("population", 0)
	return mini(n, POP_MAX)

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
	var n := [0, 0, 0, 0]  # le dernier : bâtisseurs et inoccupés
	for u in unites[j]:
		if u.type == "villageois":
			n[u.metier if u.metier >= 0 else 3] += 1
	return n

func cout(j: int, type: String) -> Dictionary:
	return stats[j][type]["cout"]

func peut_payer(j: int, c: Dictionary) -> bool:
	for i in 3:
		if joueurs[j]["stock"][i] < c.get(Donnees.ressources["ordre"][i], 0):
			return false
	return true

func _payer(j: int, c: Dictionary, sens := -1) -> void:
	for i in 3:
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

func peut_placer(type: String, cx: int, cy: int, marge := 0) -> bool:
	var t: int = Donnees.batiments[type]["taille"]
	for x in range(cx - marge, cx + t + marge):
		for y in range(cy - marge, cy + t + marge):
			var p := Vector2i(x, y)
			if not Carte.dedans(p) or grille.is_point_solid(p):
				return false
	# Les champs ne bloquent pas le passage : on les vérifie à part
	for l in batiments:
		for b in l:
			if b.type == "champ" and cx - marge < b.cx + b.taille and b.cx < cx + t + marge \
					and cy - marge < b.cy + b.taille and b.cy < cy + t + marge:
				return false
	return true

func case_libre_autour(e: Entite, vers: Vector2i) -> Vector2i:
	## Case libre la plus proche de `vers`, sur les anneaux autour de `e`.
	for r in range(1, 8):
		var mieux := Vector2i(-1, -1)
		var md := 1 << 60
		for p in _anneau(e, r):
			if not grille.is_point_solid(p):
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
			if Carte.dedans(Vector2i(x, y)):
				res.append(Vector2i(x, y))
	for y in range(e.cy - r + 1, e.cy + e.taille + r - 1):
		for x in [e.cx - r, e.cx + e.taille + r - 1]:
			if Carte.dedans(Vector2i(x, y)):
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
			if v == null or v.joueur == j or v.genre == Entite.GISEMENT:
				return
			for u in _mes_unites(j, c["ids"]):
				u.etat = Entite.ATTAQUE
				u.cible = v.id
				u.metier = -1
				u.chemin = PackedInt32Array()
		"recolter":
			var g: Entite = ents.get(c["cible"])
			if g == null:
				return
			for u in _mes_unites(j, c["ids"]):
				if u.type == "villageois":
					_envoyer_recolter(u, g)
		"batir":  # aider un chantier ou réparer
			var b: Entite = ents.get(c["cible"])
			if b and b.joueur == j and b.genre == Entite.BATIMENT and (not b.fini or b.pv < b.pv_max):
				var ids: Array = c.get("ids", [])
				if ids.is_empty():
					_appeler_batisseurs(b, 2)
				for u in _mes_unites(j, ids):
					if u.type == "villageois":
						_envoyer_batir(u, b)
		"construire":
			var type: String = c["type"]
			if not Donnees.batiments.has(type) or not peut_placer(type, c["x"], c["y"]) or not peut_payer(j, cout(j, type)):
				return
			_payer(j, cout(j, type))
			var b := _creer_batiment(type, j, c["x"], c["y"], false)
			_appeler_batisseurs(b, 4 if type == "foyer" else 2)
			evenements.append({"t": "chantier", "j": j})
		"former":
			_former(j, c["type"], c.get("batiment", 0))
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
		"evoluer":
			var a: Dictionary = Donnees.ages[1]
			if joueurs[j]["age"] == 0 and joueurs[j]["evolution"] == 0 and a["voies"].has(c["voie"]) and peut_payer(j, a["cout"]):
				_payer(j, a["cout"])
				joueurs[j]["evolution"] = a["temps"]
				joueurs[j]["voie_en_cours"] = c["voie"]
		"detruire":
			var e: Entite = ents.get(c["cible"])
			if e and e.joueur == j:
				e.pv = 0
				_morts = true
		"abandonner":
			gagnant = 1 - j

func _mes_unites(j: int, ids: Array) -> Array:
	var res := []
	for i in ids:
		var u: Entite = ents.get(i)
		if u and u.joueur == j and u.genre == Entite.UNITE:
			res.append(u)
	return res

func _former(j: int, type: String, id_bat: int) -> void:
	if not peut_payer(j, cout(j, type)):
		return
	var choix: Entite = null
	for b in batiments[j]:
		if b.fini and type in stats[j][b.type].get("forme", []) and b.file.size() < 5 and (id_bat == 0 or b.id == id_bat):
			if choix == null or b.file.size() < choix.file.size():
				choix = b
	if choix:
		_payer(j, cout(j, type))
		choix.file.append(type)

func _deplacer_groupe(j: int, ids: Array, p: Vector2i, etat: int) -> void:
	p = p.clamp(Vector2i.ZERO, Vector2i(N * CASE - 1, N * CASE - 1))
	var groupe := _mes_unites(j, ids)
	var places := _places(p / CASE, groupe.size())
	for i in groupe.size():
		var u: Entite = groupe[i]
		var q: Vector2i = places[i] * CASE + Vector2i(CASE / 2, CASE / 2)
		u.cible = 0
		u.metier = -1
		u.etat = etat
		u.dest = q
		_tracer(u, places[i])

func _places(centre: Vector2i, n: int) -> Array:
	## n cases libres et reliées entre elles autour du centre.
	if grille.is_point_solid(centre):
		var f := Entite.new()
		f.cx = centre.x
		f.cy = centre.y
		centre = case_libre_autour(f, centre)
	var res := []
	var vus := {centre: true}
	var bord := [centre]
	while res.size() < n and not bord.is_empty():
		var q: Vector2i = bord.pop_front()
		res.append(q)
		for v in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			var r: Vector2i = q + v
			if Carte.dedans(r) and not vus.has(r) and not grille.is_point_solid(r):
				vus[r] = true
				bord.append(r)
	while res.size() < n:
		res.append(centre)
	return res

# ---------------------------------------------------------------- déplacement

func _tracer(u: Entite, but: Vector2i) -> bool:
	## Calcule le chemin ; renvoie faux si le but est inaccessible.
	u.etape = 0
	u.chemin = PackedInt32Array()
	var ici := case_de(u)
	if ici == but:
		u.chemin.append(but.x * N + but.y)
		return true
	var brut := grille.get_id_path(ici, but, true)
	if brut.size() < 2:
		return false
	# On coupe au plus court quand la voie est dégagée
	var i := 0
	while i < brut.size() - 1:
		var k := mini(i + 7, brut.size() - 1)
		while k > i + 1 and not _degage(brut[i], brut[k]):
			k -= 1
		u.chemin.append(brut[k].x * N + brut[k].y)
		i = k
	return brut[brut.size() - 1] == but

func _degage(a: Vector2i, b: Vector2i) -> bool:
	var d := b - a
	var n := maxi(absi(d.x), absi(d.y)) * 3
	for i in range(1, n):
		# Deux points de part et d'autre de la ligne : évite de raser les coins
		var x := a.x * CASE + 500 + d.x * CASE * i / n
		var y := a.y * CASE + 500 + d.y * CASE * i / n
		for v in [Vector2i(300, 300), Vector2i(-300, -300), Vector2i(300, -300), Vector2i(-300, 300)]:
			if grille.is_point_solid(Vector2i((x + v.x) / CASE, (y + v.y) / CASE)):
				return false
	return true

func _avancer(u: Entite) -> bool:
	## Un pas sur le chemin ; vrai quand on est arrivé.
	if u.etape >= u.chemin.size():
		return true
	var c := u.chemin[u.etape]
	var p := Vector2i(c / N, c % N)
	if grille.is_point_solid(p) and u.etape < u.chemin.size():
		# Un bâtiment est apparu sur la route
		var but := u.chemin[u.chemin.size() - 1]
		var pb := Vector2i(but / N, but % N)
		if grille.is_point_solid(pb):
			pb = _places(pb, 1)[0]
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

func _ecarter() -> void:
	## Les guerriers se poussent doucement au lieu de s'empiler.
	var cases := {}
	for l in unites:
		for u in l:
			if u.type != "villageois":
				var k: int = (u.x / CASE) * N + u.y / CASE
				if cases.has(k):
					cases[k].append(u)
				else:
					cases[k] = [u]
	for k in cases:
		for v in [0, 1, N, N + 1, N - 1]:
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
	if p.x < 0 or p.y < 0 or p.x >= N * CASE or p.y >= N * CASE:
		return
	if not grille.is_point_solid(p / CASE):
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
	for b in bots:
		b.reflechir(self)
	var cs := _commandes
	_commandes = []
	for c in cs:
		_executer(c)
	for j in 3:
		for u in unites[j]:
			if u.pv <= 0:
				continue
			if u.recharge > 0:
				u.recharge -= 1
			if u.type == "villageois":
				_villageois(u)
			elif u.type == "mammouth":
				_mammouth(u)
			else:
				_guerrier(u)
	for l in batiments:
		for b in l:
			_batiment(b)
	if tour % 2 == 0:
		_ecarter()
	if tour % 5 == 0:
		for j in joueurs.size():
			_repartir(j)
	_evoluer()
	if _morts:
		_enterrer()
	if tour % 10 == 0:
		_verifier_fin()

func _evoluer() -> void:
	for j in joueurs.size():
		var s: Dictionary = joueurs[j]
		if s["evolution"] > 0:
			s["evolution"] -= 1
			if s["evolution"] == 0:
				s["age"] = 1
				s["voie"] = s["voie_en_cours"]
				var avant: Dictionary = stats[j]
				stats[j] = Donnees.calculer(s["civ"], s["voie"])
				for l in [unites[j], batiments[j]]:
					for e in l:
						var plus: int = (stats[j][e.type]["pv"] - avant[e.type]["pv"]) * 100
						e.pv_max += plus
						e.pv += plus
				evenements.append({"t": "age", "j": j})

func _verifier_fin() -> void:
	var vivants := []
	for j in joueurs.size():
		for b in batiments[j]:
			if b.type == "foyer":
				vivants.append(j)
				break
	if vivants.size() == 1:
		gagnant = vivants[0]
	elif vivants.is_empty():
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
				unites[e.joueur if e.joueur >= 0 else 2].erase(e)
				evenements.append({"t": "mort", "x": e.x, "y": e.y, "type": e.type, "j": e.joueur})
				if e.joueur >= 0:
					joueurs[e.joueur]["bilan"]["perdus"] += 1
				elif e.type == "mammouth":
					var p := case_de(e)
					if not grille.is_point_solid(p):
						var g := _creer(Entite.GISEMENT, "gibier", NEUTRE)
						_poser_gisement(g, p, Donnees.ressources["gisements"]["gibier"]["quantite"])
						_degager_case(p, g)
			Entite.BATIMENT:
				batiments[e.joueur].erase(e)
				if not stats[e.joueur][e.type].get("traversable", false):
					_bloquer(e, false)
				evenements.append({"t": "ruine", "x": e.x, "y": e.y, "taille": e.taille, "j": e.joueur})
			Entite.GISEMENT:
				gisements.erase(e)
				grille.set_point_solid(Vector2i(e.cx, e.cy), false)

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
	var n := [0, 0, 0]
	for u in unites[j]:
		if u.type != "villageois":
			continue
		if u.metier >= 0:
			n[u.metier] += 1
			actifs.append(u)
		elif u.etat == Entite.REPOS:
			actifs.append(u)
	# Chantiers abandonnés
	for b in batiments[j]:
		if not b.fini and tour % 20 == 0:
			var occupe := false
			for u in unites[j]:
				if u.cible == b.id and (u.etat == Entite.VERS_CHANTIER or u.etat == Entite.CONSTRUIT):
					occupe = true
					break
			if not occupe:
				_appeler_batisseurs(b, 2)
				return
	var buts := _objectifs(joueurs[j]["poids"], actifs.size())
	for u in actifs:
		if u.metier < 0:
			var m := _plus_grand_manque(buts, n)
			for essai in 3:
				if _chercher(u, (m + essai) % 3):
					n[u.metier] += 1
					break
	# Un seul changement de métier à la fois, pour éviter les va-et-vient
	if tour % 10 == 0:
		var m := _plus_grand_manque(buts, n)
		if buts[m] > n[m]:
			for u in actifs:
				if u.metier >= 0 and n[u.metier] > buts[u.metier] and u.charge == 0:
					var ancien: int = u.metier
					if not _chercher(u, m):
						_chercher(u, ancien)
					break

static func _objectifs(poids: Array, total: int) -> Array:
	var somme := maxi(1, poids[0] + poids[1] + poids[2])
	var buts := [0, 0, 0]
	var reste := total
	for i in 3:
		buts[i] = total * poids[i] / somme
		reste -= buts[i]
	while reste > 0:
		var mieux := 0
		var manque := -(1 << 40)
		for i in 3:
			var m: int = total * poids[i] - buts[i] * somme
			if poids[i] > 0 and m > manque:
				manque = m
				mieux = i
		buts[mieux] += 1
		reste -= 1
	return buts

static func _plus_grand_manque(buts: Array, n: Array) -> int:
	var m := 0
	for i in 3:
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

func _chercher(u: Entite, metier: int) -> bool:
	## Trouve le meilleur gisement pour ce métier et y envoie le villageois.
	var res: String = Donnees.ressources["ordre"][metier]
	var occupes := {}
	for v in unites[u.joueur]:
		if v.gisement > 0 and v != u and v.metier >= 0:
			occupes[v.gisement] = occupes.get(v.gisement, 0) + 1
	var mieux: Entite = null
	var md := 1 << 60
	var depots := []
	for b in batiments[u.joueur]:
		if b.fini and stats[u.joueur][b.type].get("depot", false):
			depots.append(b)
	for g in gisements:
		if Donnees.ressources["gisements"][g.type]["donne"] != res or g.quantite <= 0:
			continue
		if occupes.get(g.id, 0) >= (6 if g.type == "gibier" else 3) or inaccessibles.get(g.id, 0) > tour:
			continue
		var dd := 1 << 40
		for b in depots:
			dd = mini(dd, distance(g, b))
		if dd > 16 * CASE:
			continue
		var d: int = distance(u, g) + dd * 3 + occupes.get(g.id, 0) * 700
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
	var metier := 0
	if g.genre == Entite.GISEMENT:
		metier = Donnees.ressources["ordre"].find(Donnees.ressources["gisements"][g.type]["donne"])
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
	var cases := _anneau(e, 1).filter(func(p): return not grille.is_point_solid(p))
	cases.sort_custom(func(a, b):
		var da: Vector2i = a - ici
		var db: Vector2i = b - ici
		var na := da.x * da.x + da.y * da.y
		var nb := db.x * db.x + db.y * db.y
		return na < nb or (na == nb and a < b))
	for i in mini(cases.size(), 3):
		if _tracer(u, cases[i * (cases.size() - 1) / 2 if cases.size() > 2 else i]):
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
		if u.type == "villageois" and u.etat != Entite.VERS_CHANTIER and u.etat != Entite.CONSTRUIT:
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
			if _avancer(u):
				u.etat = Entite.REPOS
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
			var pris: int = Donnees.ressources["vitesse"][g.type] * s["recolte"][Donnees.ressources["ordre"][u.metier]] / 100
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
				b.pv = mini(b.pv_max, b.pv + 100)
				joueurs[b.joueur]["bilan"]["batiments"] += 1
				evenements.append({"t": "fini", "j": b.joueur, "type": b.type, "x": b.x, "y": b.y})

# ---------------------------------------------------------------- combat

func _guerrier(u: Entite) -> void:
	match u.etat:
		Entite.MARCHE:
			if _avancer(u):
				u.etat = Entite.REPOS
				u.dest = Vector2i(u.x, u.y)
		Entite.ATTAQUE:
			_combattre(u)
		_:  # ASSAUT ou REPOS : on engage ce qu'on voit
			if u.cible != 0:
				var v: Entite = ents.get(u.cible)
				if v == null or v.pv <= 0:
					u.cible = 0
				elif v.genre == Entite.BATIMENT and (tour + u.id) % 10 == 0:
					var mieux := _ennemi_proche(u, carac(u)["vision"] * CASE, false)
					if mieux:
						u.cible = mieux.id
			if u.cible == 0 and (tour + u.id) % 4 == 0:
				var v := _ennemi_proche(u, carac(u)["vision"] * CASE, true)
				if v:
					u.cible = v.id
					u.chemin = PackedInt32Array()
				elif u.chemin.is_empty():
					var but := u.dest / CASE
					if maxi(absi(u.dest.x - u.x), absi(u.dest.y - u.y)) > 1500:
						if not _tracer(u, but) and u.chemin.is_empty():
							u.dest = Vector2i(u.x, u.y)
					elif u.etat == Entite.ASSAUT:
						u.etat = Entite.REPOS
			if u.cible != 0:
				_combattre(u)
			elif not u.chemin.is_empty() and _avancer(u):
				u.chemin = PackedInt32Array()
				if u.etat == Entite.ASSAUT:
					u.etat = Entite.REPOS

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
			if Carte.dedans(p) and not grille.is_point_solid(p):
				_tracer(u, p)

func _ennemi_proche(u: Entite, rayon: int, avec_batiments: bool) -> Entite:
	var mieux: Entite = null
	var md := rayon + 1
	for j in joueurs.size():
		if j == u.joueur:
			continue
		for v in unites[j]:
			if absi(v.x - u.x) < md and absi(v.y - u.y) < md and v.pv > 0:
				# À distance égale, les guerriers passent avant les villageois
				var d := distance(u, v) + (1500 if v.type == "villageois" else 0)
				if d < md:
					md = d
					mieux = v
		if mieux == null and avec_batiments:
			for b in batiments[j]:
				if b.type != "champ":
					var d := distance(u, b)
					if d < md:
						md = d
						mieux = b
	return mieux

func _combattre(u: Entite) -> void:
	var v: Entite = ents.get(u.cible)
	if v == null or v.pv <= 0:
		u.cible = 0
		u.chemin = PackedInt32Array()
		if u.etat == Entite.ATTAQUE:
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
	if u.chemin.is_empty() or (tour + u.id) % 8 == 0:
		if v.genre == Entite.UNITE:
			_tracer(u, case_de(v))
		elif u.chemin.is_empty() and not _aller_vers(u, v):
			u.cible = 0
			if u.etat == Entite.ATTAQUE:
				u.etat = Entite.REPOS
			return
	if _avancer(u):
		u.chemin = PackedInt32Array()

func _frapper(a: Entite, v: Entite, c: Dictionary) -> void:
	var force: int = c["attaque"] if a.joueur >= 0 else c["attaque"] * 100
	var bonus: Dictionary = c.get("bonus", {})
	force = force * bonus.get("batiment" if v.genre == Entite.BATIMENT else v.type, 100) / 100
	v.pv -= force
	v.vu_t = tour
	evenements.append({"t": "tir" if c["portee"] > 2000 else "coup", "de": a.id, "vers": v.id, "x": a.x, "y": a.y, "x2": v.x, "y2": v.y, "j": a.joueur, "cj": v.joueur})
	if v.pv <= 0:
		_morts = true
		if a.joueur >= 0 and v.joueur >= 0:
			joueurs[a.joueur]["bilan"]["tues"] += 1
	elif v.genre == Entite.UNITE and v.cible == 0 and a.genre == Entite.UNITE:
		# On riposte, sauf si on a reçu l'ordre de se replier
		if v.type == "mammouth" or (est_militaire(v) and v.etat != Entite.MARCHE):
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
		var u := _creer_unite(type, j, case_libre_autour(b, vers))
		joueurs[j]["bilan"]["formes"] += 1
		evenements.append({"t": "forme", "j": j, "type": type})
		if b.ralliement.x >= 0 and type != "villageois":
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
	for l in [unites[0], unites[1], unites[2], batiments[0], batiments[1], gisements]:
		ordre.append(l.map(func(e): return e.id))
	return {"version": VERSION, "tour": tour, "graine": graine, "rng": rng.state, "joueurs": joueurs.duplicate(true),
		"ents": liste, "ordre": ordre, "prochain_id": prochain_id, "eau": eau.duplicate(), "bots": bs, "gagnant": gagnant,
		"inaccessibles": inaccessibles.duplicate(), "commandes": _commandes.duplicate(true)}

static func charger(d: Dictionary) -> Simulation:
	if d.get("version", 0) != VERSION:
		return null
	var s := Simulation.new()
	d = d.duplicate(true)
	s.tour = d["tour"]
	s.graine = d["graine"]
	s.rng.seed = s.graine
	s.rng.state = d["rng"]
	s.joueurs = d["joueurs"]
	s.eau = d["eau"]
	s.prochain_id = d["prochain_id"]
	s.gagnant = d["gagnant"]
	s.inaccessibles = d["inaccessibles"]
	s._commandes = d["commandes"]
	s._creer_grille()
	for j in s.joueurs:
		s.stats.append(Donnees.calculer(j["civ"], j["voie"]))
	for x in d["ents"]:
		var e := Entite.depuis(x)
		s.ents[e.id] = e
		if e.genre == Entite.GISEMENT or (e.genre == Entite.BATIMENT and not Donnees.batiments[e.type].get("traversable", false)):
			s._bloquer(e, true)
	var listes := [s.unites[0], s.unites[1], s.unites[2], s.batiments[0], s.batiments[1], s.gisements]
	for i in listes.size():
		for id in d["ordre"][i]:
			listes[i].append(s.ents[id])
	s._creer_bots()
	for i in s.bots.size():
		s.bots[i].memoire = d["bots"][i]
	return s

func empreinte() -> int:
	## Résumé de la partie : deux appareils synchronisés ont la même.
	return hash(var_to_str(sauver()))
