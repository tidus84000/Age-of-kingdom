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
const INSTRUCTION := 170  # durée de formation des guerriers, en pour cent
const INSTRUCTION_MISSION := 135  # les assauts de la campagne ont leur horaire
const CASE := 1000
const NB_RES := 6
const NEUTRE := -1
const MELEE := 900
const VERSION := 7
const MURS := ["mur", "porte"]
const PASSIFS := ["mur", "porte", "pont", "piege", "obstacle"]  # on ne les attaque que sur ordre
const POLAIRES := 30  # celles des marcheurs des glaces : toute l'eau leur est ouverte
const AMPHIBIES := 20  # et de celles des rovers, qui passent à gué
const GUE := 2  # cases d'eau peu profonde le long des rives
const LOURDES := 10  # décalage des cartes de passage réservées aux montés et aux engins
const ENGINS := ["siege", "belier", "foreur"]  # ne visent que les bâtiments
const MARINE := ["peche", "navire", "bombarde", "transport", "marchand"]
const CIVILS := ["villageois", "peche", "charrette", "marchand", "rover"]
const AVIATION := ["ballon", "chasseur", "bombardier", "aigle", "helico", "drone", "cargo", "vaisseau"]
const COMPTEES := ["charrette", "marchand", "rover", "titan", "vaisseau", "passeur"]  # unités en nombre limité
const GUET_ROVER := 300  # tours passés à observer là où on l'envoie
const DERNIER := 14  # voyage interstellaire
const FUSEE := 9  # au-delà, il faut avoir décollé
const LAISSE := 9  # en cases : une troupe en faction ne poursuit pas plus loin
const PAISIBLES := ["transport", "ballon", "cargo", "passeur"]  # n'attaquent jamais
const CONVERSION := 60  # tours de prière pour gagner une unité ordinaire
const PLAN_D_EAU := 60  # en dessous, une mare n'est pas navigable
const DUREE_FUSEE := 900  # 90 secondes à tenir
const SECTEUR := 8000
const FRAICHEUR := 1200  # une carcasse délaissée se garde deux minutes…
const POURRITURE := 1200  # … puis disparaît en deux minutes
const VOL_MISSILE := 100  # tours entre le tir et l'impact : le temps de fuir
const SOUFFLE := 4500
const ABRI_DOME := 12000
const RECHARGE_DOME := 600
const LOIN := 45  # cases entre un gisement et le dépôt, quand le joueur le montre du doigt
const PRES := 16  # cases d'un dépôt : au-delà, un villageois du joueur n'y va pas de lui-même
const PRES_INSISTE := 24  # s'il touche « +1 villageois » et qu'il n'y a plus rien de proche
const ABRI_SUR := 6  # à cette distance d'un dépôt, on est chez soi
const SERRES := 8  # récolteurs par gisement, dans le même cas
const PANNE := 250
const RAYON_IEM := 5000
const RECHARGE_IEM := 600
const OMBRE := 2500  # distance à laquelle on démasque un ninja
const CHOC_IEM := 80  # tours de paralysie ; drones et robots restent plus longtemps à terre
const BESTIAIRE := ["ours", "dragon", "tigre", "renard", "aigle", "tortue"]  # champions sans la moindre puce
const SOUTE_SILO := 3
const SALVE := 30  # entre deux missiles déjà chargés
const AGE_REPARER := 2  # âge du fer
const ATTENTE_MAX := 40
const FILE_MAX := 15  # unités ou recherches par bâtiment

var tour := 0
var n := 48  # côté de la carte, en cases
var pop_max := 100
var departs: Array = []
var graine := 0
var faune := 0  # 1 : les prédateurs s'en prennent aux villageois isolés
var faune_but := 0  # viande sur pied que la nature cherche à garder
var climat := 0  # 1 : la nuit tombe et le temps change
var meteo := 0  # météo du tour, voir Climat
var _vue := 100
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
var glaces := {}  # eau gelée : tour où elle fond
var porteurs: Array = []  # unités à dôme, relevées à chaque tour
var puits: Array = []  # [joueur, x, y, fin]
var portails: Array = []  # [joueur, x, y, x2, y2, ouverture, fin, passeur]
var gues := {}  # eau peu profonde : un rover la traverse
var _mer := AStarGrid2D.new()
var _grilles := {}  # par équipe : ses propres portes y sont ouvertes
var connu := PackedByteArray()  # une case par octet, un bit par joueur : ce qui est sorti du brouillard
var _regards: Array = []  # par joueur : (case, portée) déjà regardées ; se recalcule
var oublie := false  # partie d'avant la 0.33 : personne ne sait ce qui était exploré
var planete := ""  # monde du système solaire, vide sur Terre
var relief := "terres"
var _ciel := AStarGrid2D.new()
var _sols := {}  # case -> numéro de l'île
var ponts := {}  # case -> travée
var pieges := {}  # case -> piège ou obstacle, voir Pieges
var _liens := {}  # île -> île à laquelle un pont la rattache
var _pays_ponts := {}
var _conversions: Array = []
var apres := false  # les âges d'après la fusée sont-ils ouverts ? (campagne terminée)
var mission := {}  # état de la mission de campagne, vide en partie libre
var unites: Array = []  # par joueur ; la dernière liste = animaux
var batiments: Array = []
var gisements: Array = []
var _commandes: Array = []
var missiles: Array = []  # en vol : [joueur, x, y, tour d'impact, x et y du silo]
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
	var age: int = options.get("age", 0)
	var c := Carte.generer(p_graine, s.n, camps.size(), options.get("relief", "terres"), Faune.epoque(age), camps.map(func(c): return c["civ"]))
	s.eau = c.eau
	s.departs = c.departs
	s.relief = c.relief
	s.planete = options.get("planete", "")
	s.apres = (options.get("apres", false) or age > FUSEE) and not options.has("mission")
	s.climat = options.get("climat", 0) if s.planete == "" else 0
	s._maj_climat()
	s._preparer(camps.size())
	for p in c.gisements:
		var g := s._creer(Entite.GISEMENT, c.gisements[p], NEUTRE)
		s._poser_gisement(g, p, Donnees.ressources["gisements"][g.type]["quantite"])
	for j in camps.size():
		var neuve: bool = options.get("colonie", false)  # on repart de presque rien, avec le savoir de l'époque
		var stock := [250, 200, 120, 0, 0, 0]
		for i in NB_RES:
			if Donnees.ressources["age"][i] <= age:
				stock[i] += (age * 90 if not neuve else 0) + (100 if i > 2 else 40)
		var voies := []
		for i in age:
			voies.append("" if neuve else ("a" if (p_graine + i + j) % 2 == 0 else "b"))
		s.joueurs.append({"civ": camps[j]["civ"], "niveau": camps[j]["niveau"], "equipe": camps[j].get("equipe", j), "stock": stock,
			"voies": voies, "age": age, "stade": 0 if neuve else -1, "evolution": 0, "voie_en_cours": "", "style": camps[j].get("style", "equilibre"), "poids": [5, 4, 1, 0, 0, 0], "elimine": false, "compte": 0, "envol": s.apres and (age > FUSEE or s.planete != ""), "attente": [], "techs": [], "matiere": 0,
			"extra": options.get("regles", []) + camps[j].get("acquis", []),
			"bilan": {"formes": 0, "perdus": 0, "tues": 0, "recolte": 0, "batiments": 0}})
		s.stats.append(s._calculer(j))
		if camps[j].get("base", "normale") == "aucune":
			continue
		var d: Vector2i = s.departs[j]
		var f := s._creer_batiment("foyer", j, d.x, d.y, true)
		for i in (5 + mini(age, 5) if not neuve else 5):
			s._creer_unite("villageois", j, s.case_libre_autour(f, Vector2i(s.n / 2, s.n / 2) + Vector2i(i % 3, i / 3)))
		if not neuve and not options.has("mission") and options.get("peuples", true):
			Peuples.installer(s, j, f)
	s.faune = options.get("faune", 0)
	for i in (0 if s.planete != "" else c.mammouths.size()):
		var gros := Faune.gros(Faune.epoque(age), i)
		if gros != "":
			s._creer_unite(gros, NEUTRE, c.mammouths[i])
	for x in ([] if s.planete != "" else c.faune):
		s._creer_unite(x[0], NEUTRE, x[1])
	s._apres_joueurs()
	if options.has("mission"):
		Mission.preparer(s, options["mission"], options.get("difficulte", 1))
	elif options.get("tresors", true):
		Economie.enrichir(s)
	if options.get("matiere", 0) > 0:
		Matiere.poser(s, options["matiere"], options.get("veilleurs", 4))
	return s

func _maj_climat() -> void:
	if climat == 1:
		meteo = Climat.temps(tour, graine)
		_vue = Climat.vue(tour, graine)

func vision(e: Entite) -> int:
	## Cases visibles, nuit et météo comprises.
	var v: int = carac(e)["vision"]
	return v if _vue == 100 else maxi(2, (v * _vue + 50) / 100)

func _decouvrir(j: int) -> void:
	## Ce que ses unités et ses bâtiments voient reste connu. Un même regard ne se refait jamais.
	if connu.size() != n * n:
		connu.resize(n * n)
	while _regards.size() < joueurs.size():
		_regards.append({})
	var faits: Dictionary = _regards[j]
	var bit := 1 << j
	for l in [unites[j], batiments[j]]:
		for e in l:
			var r: int = vision(e) if e.fini else 2
			var cx: int = e.x / CASE
			var cy: int = e.y / CASE
			var cle := (cy * n + cx) * 32 + r
			if faits.has(cle):
				continue
			faits[cle] = true
			var r2 := r * r + r
			var l2 := 0  # demi-largeur de la ligne, sans racine : le calcul reste entier
			for dy in range(r, -1, -1):
				while (l2 + 1) * (l2 + 1) <= r2 - dy * dy:
					l2 += 1
				for y in ([cy] if dy == 0 else [cy - dy, cy + dy]):
					if y >= 0 and y < n:
						for i in range(y * n + maxi(0, cx - l2), y * n + mini(n - 1, cx + l2) + 1):
							connu[i] |= bit

func connait(j: int, x: int, y: int) -> bool:
	## Cette case est-elle sortie du brouillard, pour lui ou pour un allié ?
	var c: int = connu[y * n + x] if connu.size() == n * n and x >= 0 and y >= 0 and x < n and y < n else 0
	if c & (1 << j):
		return true
	if c:
		for k in joueurs.size():
			if c & (1 << k) and not ennemis(j, k):
				return true
	return false

func reveler(j: int) -> void:
	if connu.size() != n * n:
		connu.resize(n * n)
	for i in connu.size():
		connu[i] |= 1 << j
	_proches[j] = {}

func _calculer(j: int) -> Dictionary:
	var x: Dictionary = joueurs[j]
	return Donnees.calculer(x["civ"], x["voies"], x["age"], x["techs"], x["extra"])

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
			bots.append(Bot.new(j, joueurs[j]["niveau"], joueurs[j].get("style", "equilibre"), joueurs[j]["civ"]))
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
	_ciel.region = Rect2i(0, 0, n, n)
	_ciel.update()
	var nb := 0
	for x in n:
		for y in n:
			var p0 := Vector2i(x, y)
			if eau.has(p0) or _sols.has(p0):
				continue
			nb += 1
			_sols[p0] = nb
			var ile := [p0]
			while not ile.is_empty():
				var q: Vector2i = ile.pop_back()
				for v in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
					if dedans(q + v) and not eau.has(q + v) and not _sols.has(q + v):
						_sols[q + v] = nb
						ile.append(q + v)
	gues.clear()
	for p in eau:
		for x in range(-GUE, GUE + 1):
			for y in range(-GUE, GUE + 1):
				if dedans(p + Vector2i(x, y)) and not eau.has(p + Vector2i(x, y)):
					gues[p] = true
	for q in POLAIRES + 6:
		if q % 10 >= 6:
			continue
		_grilles[q] = AStarGrid2D.new()
		_preparer_grille(_grilles[q])
		if q >= AMPHIBIES:
			for p in (gues if q < POLAIRES else eau):
				_grilles[q].set_point_solid(p, false)

func _preparer_grille(g: AStarGrid2D) -> void:
	g.region = Rect2i(0, 0, n, n)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	for p in eau:
		g.set_point_solid(p)

func _solidifier(p: Vector2i, oui: bool, amis := -1) -> void:
	if ponts.has(p):
		Ponts.poser(self, p)
		return
	var mouille := eau.has(p) and not glaces.has(p)
	grille.set_point_solid(p, oui or mouille)
	for q in _grilles:
		_grilles[q].set_point_solid(p, noyee(q, p) or (oui and q % LOURDES != amis))
	if mers.has(p):
		_mer.set_point_solid(p, oui)

func noyee(q: int, p: Vector2i) -> bool:
	## Cette case d'eau arrête-t-elle ceux qui suivent la carte q ?
	return eau.has(p) and not glaces.has(p) and (q < AMPHIBIES or (q < POLAIRES and not gues.has(p)))

func _grille_de(j: int) -> AStarGrid2D:
	return _grilles[joueurs[j]["equipe"]] if j >= 0 else grille

static func milieu(type: String) -> int:
	## 0 : terre, 1 : mer, 2 : ciel.
	return 1 if type in MARINE else (2 if type in AVIATION else 0)

func ile(p: Vector2i) -> int:
	return Ponts.pays(self, p) if relief == "iles" else 0

func banc_en(p: Vector2i) -> Entite:
	for g in gisements:
		if g.type == "poisson" and g.cx == p.x and g.cy == p.y and g.quantite > 0:
			return g
	return null

func a_bord(u: Entite) -> bool:
	return u.abri > 0 and ents.has(u.abri) and ents[u.abri].genre == Entite.UNITE

func _grille_pour(u: Entite) -> AStarGrid2D:
	match milieu(u.type):
		1: return _mer
		2: return _ciel
	if u.type in ["rover", "glacier"]:
		return _grilles[joueurs[u.joueur]["equipe"] + (AMPHIBIES if u.type == "rover" else POLAIRES)]
	if u.joueur >= 0 and Ponts.lourd(u):
		return _grilles[joueurs[u.joueur]["equipe"] + LOURDES]
	return _grille_de(u.joueur)

func _libre_pour(u: Entite) -> AStarGrid2D:
	## Où l'on peut poser une unité : jamais sur une porte.
	return [grille, _mer, _ciel][milieu(u.type)]

func _peut_viser(u: Entite, v: Entite) -> bool:
	## Entre la terre, l'eau et le ciel, on ne se touche qu'à distance.
	if u.type == "araignee" and (v.genre != Entite.UNITE or not electronique(v)):
		return false
	if v.genre == Entite.UNITE and milieu(v.type) == 2:
		return u.genre == Entite.BATIMENT or carac(u).get("ciel", false)
	if u.genre == Entite.BATIMENT or milieu(u.type) == 2:
		return true
	if v.genre != Entite.UNITE and not u.type in MARINE:
		return true
	return _meme_milieu(u, v) or carac(u)["portee"] > 2000

func _meme_milieu(u: Entite, v: Entite) -> bool:
	return milieu(u.type) == milieu(v.type)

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
	if g.type != "flottant":  # le bois flottant ne barre pas la route aux navires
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
	if type == "bouclier":
		u.charge = Espace.capacite(self, u)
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
				if u.abri == 0 and g.is_point_solid(case_de(u)) and not a_gue(u) and not (u.type == "glacier" and eau.has(case_de(u))):
					var p := case_libre_autour(b, case_de(u), g)
					u.x = p.x * CASE + CASE / 2
					u.y = p.y * CASE + CASE / 2
					u.chemin = PackedInt32Array()
	return b

func a_gue(u: Entite) -> bool:
	## Un rover, les roues dans l'eau.
	if u.type != "rover":
		return false
	var p := case_de(u)
	return gues.has(p) and not ponts.has(p) and not glaces.has(p) and not _grille_pour(u).is_point_solid(p)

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
	return not u.type in CIVILS and not est_animal(u.type)

static func est_animal(type: String) -> bool:
	return Donnees.unites.get(type, {}).get("animal", false)

func population(j: int) -> int:
	var n_ := 0
	for u in unites[j]:
		n_ += 1 if u.leurre == 0 else 0
	return n_

func population_max(j: int) -> int:
	var n := 0
	for b in batiments[j]:
		if b.fini:
			n += stats[j][b.type].get("population", 0)
	return mini(n, plafond(j))

func plafond(j: int) -> int:
	## Le maximum ordinaire, plus ce que les bonus ajoutent à chaque maison.
	return pop_max + nombre(j, "hutte", true) * (stats[j]["hutte"]["population"] - Donnees.batiments["hutte"]["population"])

func limite(j: int, type: String) -> int:
	## Combien de bâtiments de ce type au plus. Pour les maisons : juste assez pour loger le maximum ordinaire.
	if type != "hutte":
		return stats[j][type].get("limite", 999)
	var autres := nombre(j, "foyer", true) * int(Donnees.batiments["foyer"]["population"])
	var places: int = Donnees.batiments["hutte"]["population"]
	return maxi(0, (pop_max - autres + places - 1) / places)

func en_file(j: int) -> int:
	var n := 0
	for b in batiments[j]:
		for x in b.file:
			n += 0 if x.begins_with("@") else 1
	return n

func manque(j: int, type: String) -> Dictionary:
	## Ressource -> quantité qui manque pour payer une unité ou un bâtiment.
	var r := {}
	var c := cout(j, type)
	for x in c:
		var m: int = c[x] - joueurs[j]["stock"][Donnees.ressources["ordre"].find(x)]
		if m > 0:
			r[x] = m
	return r

func commandes_de(j: int, type: String) -> int:
	var n := 0
	for b in batiments[j]:
		n += b.file.count(type)
	return n

func nombre(j: int, type: String, finis_seulement := false) -> int:
	var n := 0
	for e in unites[j]:
		if e.type == type and e.leurre == 0:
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
	if type == "fusee" and apres and joueurs[j].get("envol", false):
		return false
	if type == "fusee" and (planete != "" or mission.get("sans_fusee", false)):
		return false
	if type in mission.get("permis", []):
		return true
	var fiche: Dictionary = Donnees.unites.get(type, {})
	if joueurs[j]["age"] >= fiche.get("retire", 99):
		return false  # après la fusée, d'autres ont pris la relève
	if fiche.has("stade") and joueurs[j].get("stade", -1) >= 0:
		return joueurs[j]["stade"] >= fiche["stade"] and stats[j][type]["age"] <= joueurs[j]["age"]  # une colonie attend son heure
	return stats[j][type].get("age", 0) <= age_vecu(j)

func age_vecu(j: int) -> int:
	## Ce que l'on sait bâtir : l'âge du peuple, ou bien moins quand sa colonie vient de se poser.
	var stade: int = joueurs[j].get("stade", -1)
	return joueurs[j]["age"] if stade < 0 else mini(joueurs[j]["age"], Donnees.colonie[stade]["age"])

func colonie_en_cours(j: int) -> bool:
	return joueurs[j].get("stade", -1) >= 0 and joueurs[j]["stade"] < Donnees.colonie.size() - 1

func peut_evoluer(j: int) -> bool:
	return colonie_en_cours(j) or joueurs[j]["age"] < age_max(j)

func suivant(j: int) -> Dictionary:
	## L'étape d'après : un stade de la colonie, puis les âges.
	return Donnees.colonie[joueurs[j]["stade"] + 1] if colonie_en_cours(j) else (Donnees.ages[joueurs[j]["age"] + 1] if joueurs[j]["age"] < age_max(j) else {})

func age_max(j: int) -> int:
	if not mission.is_empty():
		return mission.get("age_max", FUSEE)
	return DERNIER if apres and joueurs[j].get("envol", false) else FUSEE

func ressource_ouverte(j: int, i: int) -> bool:
	return Donnees.ressources["age"][i] <= joueurs[j]["age"]

func vedette(j: int) -> int:
	## La ressource clé de l'époque : la dernière débloquée, dans les guerriers comme dans l'évolution.
	return Donnees.ressources["vedette"][joueurs[j]["age"]]

func viande_enclos(j: int) -> int:
	return stats[j]["enclos"]["viande"] + joueurs[j]["age"] / 3

func cout(j: int, type: String) -> Dictionary:
	return stats[j][type]["cout"]

func unique_de(j: int) -> String:
	## La première des deux ; voir uniques_de().
	for x in Donnees.unites:
		if Donnees.unites[x].get("civ", "") == joueurs[j]["civ"] and Donnees.unites[x].get("unique", false):
			return x
	return ""

func uniques_de(j: int) -> Array:
	return Donnees.unites.keys().filter(func(x): return Donnees.unites[x].get("civ", "") == joueurs[j]["civ"] and Donnees.unites[x].get("unique", false))

func champion_de(j: int) -> String:
	for x in Donnees.unites:
		if Donnees.unites[x].get("civ", "") == joueurs[j]["civ"] and Donnees.unites[x].get("champion", false):
			return x
	return ""

func champion_pris(j: int, type: String) -> bool:
	## Un seul champion à la fois : vivant, en formation ou en attente.
	if not Donnees.unites[type].get("champion", false):
		return false
	return unites[j].any(func(u): return u.type == type and u.pv > 0) or batiments[j].any(func(b): return type in b.file) \
		or joueurs[j]["attente"].any(func(a): return a[0] == type)

func prix(j: int, x: String) -> Dictionary:
	## Prix d'une unité, d'un bâtiment ou d'une amélioration ("@nom").
	if not x.begins_with("@"):
		return cout(j, x)
	var c := {}
	var p: Dictionary = Donnees.technologies[x.substr(1)]["cout"]
	for k in p:
		c[k] = p[k] * (100 + stats[j]["special"]["recherche"]) / 100
	return c

func duree(j: int, x: String) -> int:
	if x.begins_with("@"):
		return Donnees.technologies[x.substr(1)]["temps"]
	# Un guerrier se forme lentement : une armée se prépare, elle ne surgit pas
	var civil: bool = x in CIVILS or x in ["transport", "cargo"] or Donnees.unites[x].get("champion", false) or mission.get("id", 0) < 0  # et pas d'attente dans le didacticiel
	return stats[j][x]["temps"] * (100 if civil else (INSTRUCTION if mission.is_empty() else INSTRUCTION_MISSION)) / 100

func en_recherche(j: int, tech: String) -> bool:
	for b in batiments[j]:
		if tech in b.etudes or "@" + tech in b.file:
			return true
	return false

func techs_de(j: int, type: String) -> Array:
	## Améliorations que ce bâtiment peut encore rechercher aujourd'hui.
	return Donnees.technologies.keys().filter(func(x):
		var d: Dictionary = Donnees.technologies[x]
		return d["batiment"] == type and d.get("civ", joueurs[j]["civ"]) == joueurs[j]["civ"] and d["age"] <= age_vecu(j) and not x in joueurs[j]["techs"] and not en_recherche(j, x) and sert(j, x))

func sert(j: int, x: String) -> bool:
	## Inutile de proposer ce qui n'aurait aucun effet : pas de gibier hors de la Terre, pas d'unité disparue.
	var d: Dictionary = Donnees.technologies[x]
	if d.get("terre", false) and planete != "":
		return false
	return not d.has("unite") or debloque(j, d["unite"]) or nombre(j, d["unite"]) > 0

func peut_payer(j: int, c: Dictionary) -> bool:
	for i in NB_RES:
		if joueurs[j]["stock"][i] < c.get(Donnees.ressources["ordre"][i], 0):
			return false
	return true

func utile(j: int, actuelle := -1) -> int:
	## La ressource dont ce joueur a le plus besoin : ce qui attend en file compte double, puis ses dépenses récentes, face à son stock.
	var besoin := [0, 0, 0, 0, 0, 0]
	var d: Array = joueurs[j].get("depenses", [])
	for i in d.size():
		besoin[i] += d[i]
	for x in joueurs[j]["attente"]:
		var c := cout(j, x[0])
		for r in c:
			besoin[Donnees.ressources["ordre"].find(r)] += 2 * c[r]
	var mieux := -1
	var note := 20  # presque rien dépensé : on garde la ressource clé de l'âge
	for i in NB_RES:
		if ressource_ouverte(j, i):
			var k: int = besoin[i] * 100 / (joueurs[j]["stock"][i] + 100)
			if i == actuelle:
				k = k * 130 / 100  # pour ne pas clignoter d'une ressource à l'autre
			if k > note:
				note = k
				mieux = i
	return mieux if mieux >= 0 else vedette(j)

func _payer(j: int, c: Dictionary, sens := -1) -> void:
	if not joueurs[j].has("depenses"):
		joueurs[j]["depenses"] = [0, 0, 0, 0, 0, 0]
	for i in NB_RES:
		joueurs[j]["depenses"][i] = maxi(0, joueurs[j]["depenses"][i] - sens * c.get(Donnees.ressources["ordre"][i], 0))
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
	if type == "pont":
		return false  # se trace d'une rive à l'autre, voir Ponts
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
					terre += 0 if grille.is_point_solid(p) or ponts.has(p) else 1
					large += 0 if _mer.is_point_solid(p) else 1
		return terre >= 2 and large >= 3 and _rive_ouverte(cx, cy, t)
	if Economie.EXPLOITATIONS.has(type):
		if Economie.couverts(self, type, cx, cy).is_empty() or (type == "plateforme" and j >= 0 and nombre(j, "port", true) == 0):
			return false
		if type == "plateforme":
			return true
		var acces := 0  # il faut pouvoir y venir à pied
		for i in range(-1, t + 1):
			for p in [Vector2i(cx + i, cy - 1), Vector2i(cx + i, cy + t), Vector2i(cx - 1, cy + i), Vector2i(cx + t, cy + i)]:
				acces += 1 if dedans(p) and not grille.is_point_solid(p) else 0
		if acces < 2:
			return false
	for x in range(cx - marge, cx + t + marge):
		for y in range(cy - marge, cy + t + marge):
			var p := Vector2i(x, y)
			if Economie.EXPLOITATIONS.has(type):
				if ponts.has(p) or pieges.has(p):
					return false
				continue
			if not dedans(p) or grille.is_point_solid(p) or ponts.has(p) or pieges.has(p):
				return false
	# Les champs ne bloquent pas le passage : on les vérifie à part
	for l in batiments:
		for b in l:
			if b.type == "champ" and cx - marge < b.cx + b.taille and b.cx < cx + t + marge \
					and cy - marge < b.cy + b.taille and b.cy < cy + t + marge:
				return false
	return true

func _rive_ouverte(cx: int, cy: int, t: int) -> bool:
	## La rive touchée par le port ne doit pas être un recoin fermé par les arbres.
	var vus := {}
	for i in range(-1, t + 1):
		for p in [Vector2i(cx + i, cy - 1), Vector2i(cx + i, cy + t), Vector2i(cx - 1, cy + i), Vector2i(cx + t, cy + i)]:
			if not dedans(p) or grille.is_point_solid(p) or vus.has(p):
				continue
			var pile: Array = [p]
			var ici := {p: true}
			while not pile.is_empty() and ici.size() < 60:
				var c: Vector2i = pile.pop_back()
				for v in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var q: Vector2i = c + v
					if dedans(q) and not ici.has(q) and not grille.is_point_solid(q):
						ici[q] = true
						pile.append(q)
			if ici.size() >= 60:
				return true
			vus.merge(ici)
	return false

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
				if a_bord(u) or u.type in PAISIBLES or u.type in Economie.RELAIS or not (_peut_viser(u, v) or u.type in ["soin", "robot", "pretre"] or (u.type == "tisseur" and v.genre == Entite.UNITE)):
					continue
				Economie.quitter(self, u)
				u.etat = Entite.ATTAQUE
				u.cible = v.id
				u.metier = -1
				u.consigne = Entite.LIBRE
				u.chemin = PackedInt32Array()
		"consigne":
			_donner_consigne(j, c)
		"recolter":
			var g: Entite = ents.get(c["cible"])
			if g == null:
				return
			for u in _mes_unites(j, c["ids"]).slice(0, Economie.places(self, j) if g.type == "mine" else 99):
				if u.type in ["villageois", "peche", "rover"]:
					if _envoyer_recolter(u, g):
						evenements.append({"t": "recolte_ok", "j": j, "u": u.id, "g": g.id})
		"renfort":  # un villageois de plus sur ce gisement
			var g: Entite = ents.get(c["cible"])
			if g and not g.type in Economie.SANS_BRAS:
				_renforcer(j, Economie.metier(g), g)
		"renfort_ressource":  # un villageois de plus sur cette ressource, au meilleur endroit
			_renforcer(j, c["r"], null)
		"abriter":
			var b: Entite = ents.get(c["cible"])
			if b and b.joueur == j and places_abri(b) > 0:
				for u in _mes_unites(j, c["ids"]).slice(0, places_abri(b)):
					_envoyer_abri(u, b)
		"alerte":  # tous les villageois courent se cacher
			for u in unites[j]:
				if u.type == "villageois":
					u.peur = 0  # le cor a sonné : on attend la fin de l'alerte
				if u.type == "villageois" and u.abri == 0 and u.etat != Entite.VERS_ABRI:
					var refuges: Array = batiments[j].filter(func(b): return places_abri(b) > 0)
					refuges.sort_custom(func(a, b): return distance(u, a) < distance(u, b) or (distance(u, a) == distance(u, b) and a.id < b.id))
					for b in refuges:
						_envoyer_abri(u, b)
						if u.etat == Entite.VERS_ABRI:
							break
		"sortir":  # cible 0 : fin de l'alerte, tout le monde retourne au travail
			for u in unites[j]:
				if u.type == "villageois" and not a_bord(u) and u.etat in [Entite.ABRITE, Entite.VERS_ABRI] and (c["cible"] == 0 or c["cible"] == u.abri):
					u.peur = 0
					u.brave = tour + Alerte.COURAGE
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
			if not Donnees.batiments.has(type) or not debloque(j, type) or nombre(j, type) >= limite(j, type) or not peut_placer(type, c["x"], c["y"], 0, j) or not peut_payer(j, cout(j, type)):
				return
			if type == "fusee" and j != 0 and not mission.is_empty():
				return  # en campagne, la course à l'espace est celle du joueur
			_payer(j, cout(j, type))
			if type == "porte":
				var m := mur_en(j, c["x"], c["y"])
				if m:
					_oter(m)
			var sous := Economie.couverts(self, type, c["x"], c["y"]) if Economie.EXPLOITATIONS.has(type) else []
			var b := _creer_batiment(type, j, c["x"], c["y"], false)
			for g in sous:
				Economie.absorber(self, b, g)
			if not sous.is_empty():
				_bloquer(b, true)  # l'absorption a libéré ces cases
			if type != "plateforme":
				_appeler_batisseurs(b, 6 if type == "fusee" else (4 if type in ["foyer", "chateau"] else (3 if type in ["port", "mine"] else 2)))
			evenements.append({"t": "chantier", "j": j})
		"arreter":  # ouvre ou ferme une mine, allume ou éteint une fonderie
			var b: Entite = ents.get(c["cible"])
			if b and b.joueur == j and b.type in ["mine", "fonderie"] and b.fini:
				b.arret = not b.arret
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
		"pieger":  # une ligne de pièges ou d'obstacles
			Pieges.ligne(self, j, c["type"], c["cases"])
		"ponter":
			Ponts.batir(self, j, Vector2i(c["x"], c["y"]), clampi(c["axe"], 0, 1), c["levis"])
		"moderniser", "lever":  # réservé à celui qui a construit le pont
			var b: Entite = ents.get(c["cible"])
			if b and b.joueur == j and b.type == "pont" and b.pv > 0:
				if c["t"] == "lever":
					Ponts.basculer(self, b)
				else:
					Ponts.moderniser(self, b)
		"former":
			# Sans les ressources, l'unité est mise en attente au lieu d'être refusée
			# `batiments` : liste choisie par le joueur, où l'on répartit la formation (vide = tous)
			var ou: Array = c.get("batiments", [])
			var mises := 0
			for k in clampi(c.get("nombre", 1), 1, 10):
				if champion_pris(j, c["type"]):
					return
				if not _former(j, c["type"], ou) and c.get("attendre", false) and debloque(j, c["type"]):
					if joueurs[j]["attente"].size() < ATTENTE_MAX:
						joueurs[j]["attente"].append([c["type"], ou])
						mises += 1
			if mises > 0:
				evenements.append({"t": "attente", "j": j, "type": c["type"], "n": mises, "rang": joueurs[j]["attente"].size(), "manque": manque(j, c["type"])})
		"rechercher":
			var x: String = c["tech"]
			var b: Entite = ents.get(c["batiment"])
			if b == null or b.joueur != j or b.genre != Entite.BATIMENT or not b.fini or b.etudes.size() >= FILE_MAX or not x in techs_de(j, b.type):
				return
			if peut_payer(j, prix(j, "@" + x)):
				_payer(j, prix(j, "@" + x))
				b.etudes.append(x)
		"annuler_etude":
			var b: Entite = ents.get(c["batiment"])
			if b and b.joueur == j and c["tech"] in b.etudes:
				if b.etudes[0] == c["tech"]:
					b.etude_t = 0
				b.etudes.erase(c["tech"])
				_payer(j, prix(j, "@" + c["tech"]), 1)
		"geste":  # le pouvoir d'une unité spatiale
			Espace.geste(self, j, c)
		"mode":  # un tisseur passe de la gravité à la conversion
			for u in _mes_unites(j, c["ids"]):
				if u.type == "tisseur" and c["m"] in [Espace.ORDINAIRE, Espace.CONVERSION]:
					u.mode = c["m"]
					u.cible = 0
					u.charge = 0
					u.chemin = PackedInt32Array()
					if u.etat == Entite.ATTAQUE:
						u.etat = Entite.REPOS
						u.dest = Vector2i(u.x, u.y)
		"embarquer":
			_embarquer(j, c["ids"], c["cibles"])
		"debarquer":
			var rang := 0
			for u in _mes_unites(j, c["ids"]):
				if abrites(u) > 0 or u.type == "transport":
					var p := Vector2i(c["x"], c["y"]).clamp(Vector2i.ZERO, Vector2i.ONE * (n * CASE - 1))
					u.ralliement = p
					if milieu(u.type) != 1:
						# Plusieurs appareils : chacun largue un peu à côté du précédent
						u.dest = _places(p / CASE, rang * 5 + 1, grille)[rang * 5] * CASE + Vector2i(CASE / 2, CASE / 2)
						rang += 1
					else:
						u.dest = _places(p / CASE, 1, _mer)[0] * CASE + Vector2i(CASE / 2, CASE / 2)
					u.cible = 0
					u.consigne = Entite.LIBRE
					u.etat = Entite.DEBARQUE
					_tracer(u, u.dest / CASE)
		"relais":  # un joueur a quitté la partie en réseau : un bot prend sa place
			joueurs[j]["niveau"] = c["niveau"]
			bots = bots.filter(func(b): return b.j != j)
			bots.append(Bot.new(j, c["niveau"]))
			bots.sort_custom(func(a, b): return a.j < b.j)
			evenements.append({"t": "relais", "j": j})
		"retour":  # il est revenu : le bot lui rend son peuple
			joueurs[j]["niveau"] = 0
			bots = bots.filter(func(b): return b.j != j)
			evenements.append({"t": "retour", "j": j})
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
				_payer(j, prix(j, b.file.pop_back()), 1)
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
				joueurs[j]["stock"][vers] += 55 + stats[j]["special"]["echange"]
		"evoluer":
			var s: Dictionary = joueurs[j]
			if not peut_evoluer(j) or s["evolution"] > 0:
				return
			var a := suivant(j)
			if a["voies"].has(c["voie"]) and peut_payer(j, a["cout"]):
				var courantes: Array = s.get("depenses", [0, 0, 0, 0, 0, 0]).duplicate()
				_payer(j, a["cout"])
				s["depenses"] = courantes  # une dépense unique : elle ne dit rien des besoins de tous les jours
				s["evolution"] = a["temps"]
				s["voie_en_cours"] = c["voie"]
		"detruire":
			var e: Entite = ents.get(c["cible"])
			if e and e.joueur == j:
				e.avance = -1  # démontée dans les règles, une centrale n'explose pas
				e.pv = 0
				_morts = true
		"tirer":  # missile du silo, ou piratage du centre de données
			_tirer(j, ents.get(c["batiment"]), Vector2i(c["x"], c["y"]).clamp(Vector2i.ZERO, Vector2i.ONE * (n * CASE - 1)), ents.get(c["cible"]))
		"impulsion":
			_impulsion(j, ents.get(c["batiment"]), Vector2i(c["x"], c["y"]).clamp(Vector2i.ZERO, Vector2i.ONE * (n * CASE - 1)))
		"charger":
			var b: Entite = ents.get(c["batiment"])
			if peut_charger(j, b) and peut_payer(j, carac(b)["tir"]):
				_payer(j, carac(b)["tir"])
				b.a_charger += 1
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
	# Le plus proche de l'endroit d'abord ; s'il est coincé, un autre ira
	var repere := g
	if repere == null:
		if _proches[j].is_empty():
			_lister_proches(j)
		for x in _proches[j][but]:
			repere = ents.get(x[1]) if repere == null else repere
	var libres: Array = unites[j].filter(func(u): return u.type == "villageois" and u.metier == source and u.etat != Entite.VERS_CHANTIER and u.etat != Entite.CONSTRUIT and not a_bord(u))
	if repere:
		libres.sort_custom(func(a, b):
			var da := distance(a, repere)
			var db := distance(b, repere)
			return da < db or (da == db and a.id < b.id))
	var choisi: Entite = libres[0] if not libres.is_empty() else null
	if choisi == null:
		evenements.append({"t": "renfort_non", "j": j, "vers": but, "plein": true})
		return
	var raison := "" if (_envoyer_recolter(choisi, g) if g else _chercher(choisi, but)) else "bloque"
	if raison != "":
		var refus := raison
		for u in libres.slice(0, 5):
			raison = _chercher_partout(u, but, g)
			if raison in ["", "loin"]:
				choisi = u
				break
			refus = raison
			if source >= 0:  # rien pour lui par là : il retourne à ce qu'il faisait
				_chercher(u, source)
			if raison in ["aucun", "complet"]:
				break  # un autre villageois n'y changerait rien
		if not raison in ["", "loin"]:
			evenements.append({"t": "renfort_non", "j": j, "vers": but, "plein": false, "raison": refus})
			return
	# Les priorités suivent ce choix, sinon il serait aussitôt rappelé
	joueurs[j]["poids"] = par_metier(j).slice(0, NB_RES)
	evenements.append({"t": "renfort", "j": j, "de": source, "vers": but, "u": choisi.id, "chasse": choisi.etat == Entite.ATTAQUE, "loin": raison == "loin"})
	evenements.append({"t": "recolte_ok", "j": j, "u": choisi.id, "g": choisi.gisement})

func _mes_unites(j: int, ids: Array) -> Array:
	var res := []
	for i in ids:
		var u: Entite = ents.get(i)
		if u and u.joueur == j and u.genre == Entite.UNITE and u.mode < Espace.SOUS_TERRE:  # ni sous terre ni en plein saut
			if u.type == "villageois":
				u.peur = 0
				u.brave = tour + Alerte.COURAGE
			res.append(u)
	return res

func _former(j: int, type: String, ou: Array) -> bool:
	## La file la plus courte parmi les bâtiments permis reçoit l'unité.
	if not debloque(j, type) or not peut_payer(j, cout(j, type)) or (type in COMPTEES and nombre(j, type) + commandes_de(j, type) >= limite(j, type)):
		return false
	var choix: Entite = null
	for b in batiments[j]:
		if b.fini and type in stats[j][b.type].get("forme", []) and b.file.size() < FILE_MAX and (ou.is_empty() or b.id in ou):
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
		if not _former(j, file[0][0], file[0][1].filter(func(i): return ents.has(i))):
			return
		file.pop_front()

func _donner_consigne(j: int, c: Dictionary) -> void:
	var gens := _mes_unites(j, c["ids"]).filter(func(u): return not a_bord(u) and not u.type in CIVILS)
	var but := Vector2i(c.get("x", 0), c.get("y", 0))
	match c["m"]:
		"libre", "tenir":
			for u in gens:
				u.consigne = Entite.TENIR if c["m"] == "tenir" else Entite.LIBRE
				u.etat = Entite.REPOS
				u.cible = 0
				u.chemin = PackedInt32Array()
				u.dest = Vector2i(u.x, u.y)
		"patrouille", "zone":
			var ids := gens.map(func(u): return u.id)
			var avant := gens.map(func(u): return Vector2i(u.x, u.y))
			_deplacer_groupe(j, ids, but, Entite.ASSAUT)
			for i in gens.size():
				var u: Entite = gens[i]
				u.consigne = Entite.PATROUILLE if c["m"] == "patrouille" else Entite.ZONE
				u.poste = avant[i] if c["m"] == "patrouille" else but.clamp(Vector2i.ZERO, Vector2i(n * CASE - 1, n * CASE - 1))
		"proteger":
			var v: Entite = ents.get(c.get("cible", 0))
			if v == null or v.genre == Entite.GISEMENT or v.joueur < 0 or ennemis(j, v.joueur):
				return
			for u in gens:
				if u.id == v.id:
					continue
				_retenir(u)
				u.consigne = Entite.PROTEGE
				u.garde = v.id
				u.etat = Entite.REPOS
				u.cible = 0
				u.metier = -1
				u.chemin = PackedInt32Array()

func _suivre_consigne(u: Entite) -> bool:
	## Avant le comportement ordinaire. Vrai si la troupe n'a rien d'autre à faire ce tour-ci.
	if u.etat == Entite.MARCHE:
		return false
	var c := carac(u)
	if u.consigne == Entite.TENIR:
		if u.etat == Entite.ATTAQUE:
			return false
		var v: Entite = ents.get(u.cible)
		if v == null or v.pv <= 0 or distance(u, v) > c["portee"]:
			u.cible = 0
			if (tour + u.id) % 4 == 0:
				v = _ennemi_proche(u, maxi(1500, c["portee"]), true)
				if v and distance(u, v) <= c["portee"]:
					u.cible = v.id
		if u.cible != 0:
			_combattre(u)
		return true
	var ancre := u.poste
	var ami: Entite = null
	if u.consigne == Entite.PROTEGE:
		ami = ents.get(u.garde)
		if ami == null or ami.pv <= 0 or ennemis(u.joueur, ami.joueur):
			# Plus personne à protéger : on garde l'endroit
			u.consigne = Entite.ZONE
			u.poste = Vector2i(u.x, u.y)
			u.dest = u.poste
			return false
		ancre = Vector2i(ami.x, ami.y)
	elif u.consigne == Entite.PATROUILLE:
		# Le bout de la ronde le plus proche sert de point d'attache
		var a := maxi(absi(u.dest.x - u.x), absi(u.dest.y - u.y))
		var b := maxi(absi(u.poste.x - u.x), absi(u.poste.y - u.y))
		if u.cible == 0:
			u.garde = u.x * 1000000 + u.y  # d'où l'on a quitté la ronde
			if u.etat == Entite.REPOS and a <= 2500:
				var ici := u.dest
				u.dest = u.poste
				u.poste = ici
				u.etat = Entite.ASSAUT
				u.chemin = PackedInt32Array()
		ancre = Vector2i(u.garde / 1000000, u.garde % 1000000) if u.garde > 0 else (u.dest if a < b else u.poste)
	var loin := maxi(absi(ancre.x - u.x), absi(ancre.y - u.y))
	if u.cible != 0 and loin > LAISSE * CASE:
		# On ne se laisse pas entraîner : retour sans se retourner
		u.cible = 0
		if u.consigne != Entite.PATROUILLE:
			_rejoindre(u, ancre, Entite.MARCHE)
		else:
			u.etat = Entite.MARCHE
			var suite := u.dest
			_tracer(u, suite / CASE)
			u.dest = suite
		return false
	if u.consigne == Entite.PATROUILLE:
		return false
	# Ceux qui montent la garde voient tout ce qui approche de ce qu'ils protègent
	if u.cible == 0 and (tour + u.id) % 6 == 0 and ami:
		var v := _ennemi_proche(ami, 7 * CASE, false)
		if v and _peut_viser(u, v):
			u.cible = v.id
			u.chemin = PackedInt32Array()
	if u.cible == 0 and ami and (tour + u.id) % 8 == 0 and loin > (2 + ami.taille) * CASE:
		_rejoindre(u, ancre, Entite.ASSAUT)
	elif u.cible == 0 and ami and loin <= (2 + ami.taille) * CASE and u.etat == Entite.REPOS:
		u.dest = Vector2i(u.x, u.y)
	return false

func _rejoindre(u: Entite, p: Vector2i, etat: int) -> void:
	## Chacun sa place autour du point, pour ne pas s'empiler.
	var q: Vector2i = p / CASE + [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(2, 0), Vector2i(0, 2)][u.id % 8]
	var libre: Array = _places(q.clamp(Vector2i.ZERO, Vector2i(n - 1, n - 1)), 1, _libre_pour(u))
	if libre.is_empty() or not _tracer(u, libre[0]):
		return
	u.etat = etat
	u.dest = libre[0] * CASE + Vector2i(CASE / 2, CASE / 2)

func _deplacer_groupe(j: int, ids: Array, p: Vector2i, etat: int) -> void:
	p = p.clamp(Vector2i.ZERO, Vector2i(n * CASE - 1, n * CASE - 1))
	var tous := _mes_unites(j, ids).filter(func(u): return not a_bord(u))
	for m in 5:  # les rovers et les marcheurs des glaces à part : ils ne passent pas par les mêmes chemins
		var groupe := tous.filter(func(u): return (3 if u.type == "rover" else (4 if u.type == "glacier" else milieu(u.type))) == m)
		if not groupe.is_empty():
			_conduire(groupe, p, etat)

func _conduire(groupe: Array, p: Vector2i, etat: int) -> void:
	var places := _places(p / CASE, groupe.size(), _libre_pour(groupe[0]))
	var voie := _grille_pour(groupe[0])
	var chef: Entite = null
	for i in groupe.size():
		var u: Entite = groupe[i]
		var q: Vector2i = places[i] * CASE + Vector2i(CASE / 2, CASE / 2)
		Economie.quitter(self, u)
		if u.abri > 0:
			_sortir(u)
		_retenir(u)
		u.cible = 0
		u.metier = -1
		if u.consigne != Entite.TENIR:
			u.consigne = Entite.LIBRE
		u.etat = etat if u.consigne != Entite.TENIR else Entite.MARCHE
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
	if ici == but or milieu(u.type) == 2:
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
	if u.fige > tour:
		return false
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
	if meteo == Climat.NEIGE and milieu(u.type) == 0:
		v = v * 90 / 100
	elif meteo == Climat.ORAGE and milieu(u.type) == 1:
		v = v * 85 / 100
	if a_gue(u):
		v = v * 70 / 100
	if not puits.is_empty() and Espace.englue(self, u):
		v = v * 45 / 100
	if not pieges.is_empty() and u.joueur >= 0 and milieu(u.type) == 0:
		var piege: Entite = pieges.get(case_de(u))
		if piege:
			v = v * Pieges.fouler(self, u, piege) / 100
			if v <= 0:
				return false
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
	if Espace.voie_en_vue(self, u) and (tour + u.id) % 12 != 0:
		return true  # la glace arrive
	_tracer(u, u.dest / CASE)
	if not u.chemin.is_empty() and _case(u.chemin[-1]) != case_de(u):
		return true
	if Espace.voie_en_vue(self, u):
		return true
	return _egarer(u, Entite.MARCHE, u.dest / CASE)

# ---------------------------------------------------------------- remparts sans issue

const ROSE := [Vector2i(100, 0), Vector2i(92, 38), Vector2i(71, 71), Vector2i(38, 92), Vector2i(0, 100), Vector2i(-38, 92), Vector2i(-71, 71), Vector2i(-92, 38),
	Vector2i(-100, 0), Vector2i(-92, -38), Vector2i(-71, -71), Vector2i(-38, -92), Vector2i(0, -100), Vector2i(38, -92), Vector2i(71, -71), Vector2i(92, -38)]

func _remparts(j: int) -> Dictionary:
	## Cases barrées par nos propres murs, et ceux de nos alliés.
	var r := {}
	var g := _grille_de(j)
	for k in joueurs.size():
		if not ennemis(j, k):
			for b in batiments[k]:
				if b.type in MURS and g.is_point_solid(Vector2i(b.cx, b.cy)):
					r[Vector2i(b.cx, b.cy)] = true
	return r

func _abord(u: Entite, e: Entite) -> Vector2i:
	## Une case libre au pied de `e`.
	var mieux := Vector2i(e.cx, e.cy)
	var md := 1 << 60
	for p in _anneau(e, 1):
		if not grille.is_point_solid(p):
			var d: int = (p - case_de(u)).length_squared()
			if d < md:
				md = d
				mieux = p
	return mieux

func _joignable(u: Entite, but: Vector2i) -> bool:
	return case_de(u) == but or not _grille_pour(u).get_id_path(case_de(u), but).is_empty()

func _egarer(u: Entite, reprise: int, but: Vector2i) -> bool:
	## Vrai si seuls nos remparts empêchent de passer : l'unité part alors chercher une issue.
	if u.joueur < 0 or milieu(u.type) != 0 or not dedans(but) or _joignable(u, but):
		return false
	var murs := _remparts(u.joueur)
	if murs.is_empty():
		return false
	var g := _grille_pour(u)
	for p in murs:
		g.set_point_solid(p, false)
	var sans := _joignable(u, but)
	for p in murs:
		g.set_point_solid(p, true)
	if not sans:
		return false
	u.reprise = reprise
	u.ronde = 0
	u.etat = Entite.RODE
	u.chemin = PackedInt32Array()
	u.etape = 0
	evenements.append({"t": "coince", "j": u.joueur, "x": u.x, "y": u.y, "type": u.type})
	return true

func _roder(u: Entite) -> void:
	## Longe la palissade en essayant sans cesse de reprendre sa tâche.
	if est_militaire(u) and (tour + u.id) % 10 == 0 and _ennemi_proche(u, vision(u) * CASE, true):
		u.etat = Entite.REPOS  # le danger d'abord
		u.dest = Vector2i(u.x, u.y)
		return
	if (tour + u.id) % 50 == 0 and _issue(u):
		return
	if not _avancer(u) or (tour + u.id) % 10 != 0:
		return
	if _issue(u):
		return
	u.ronde += 1
	if est_militaire(u) and u.ronde > 40:
		u.etat = Entite.REPOS
		u.dest = Vector2i(u.x, u.y)
		return
	var murs := _remparts(u.joueur)
	var centre := case_de(u)
	for b in batiments[u.joueur]:
		if b.type == "foyer":
			centre = Vector2i(b.cx + 1, b.cy + b.taille)
			break
	var ici := case_de(u)
	var dehors := not _joignable(u, _places(centre, 1)[0])
	var cap := 0
	for i in ROSE.size():
		if (ici - centre).x * ROSE[i].x + (ici - centre).y * ROSE[i].y > (ici - centre).x * ROSE[cap].x + (ici - centre).y * ROSE[cap].y:
			cap = i
	var sens := 1 if u.id % 2 == 0 else -1
	for pas in range(1, 7):
		var d: Vector2i = ROSE[posmod(cap + sens * pas, 16)]
		var mur := 0
		for r in range(1, n):
			var p := centre + d * r / 100
			if not dedans(p):
				break
			if murs.has(p):
				mur = r
		var r := maxi(2, (mur + 2 if dehors else mur - 2) if mur > 0 else _racine((ici - centre).length_squared()))
		var but: Vector2i = (centre + d * r / 100).clamp(Vector2i.ONE, Vector2i.ONE * (n - 2))
		_tracer(u, _places(but, 1)[0])
		if not u.chemin.is_empty() and (_case(u.chemin[-1]) - ici).length_squared() >= 4:
			return

func _issue(u: Entite) -> bool:
	## Le passage est-il rouvert ? Alors on reprend là où l'on en était.
	var but: Entite = null
	match u.reprise:
		Entite.RAPPORTE:
			but = depot_proche(u.joueur, u)
		Entite.VERS_GISEMENT:
			but = ents.get(u.gisement)
		Entite.VERS_CHANTIER:
			but = ents.get(u.cible)
			if but and but.fini and but.pv >= but.pv_max:
				but = null
		_:
			if not _joignable(u, u.dest / CASE):
				return false
			u.etat = Entite.MARCHE
			_tracer(u, u.dest / CASE)
			return true
	if but == null:
		u.etat = Entite.REPOS
		u.metier = -1
		u.gisement = 0
		u.cible = 0
		return true
	if not _joignable(u, _abord(u, but)):
		return false
	match u.reprise:
		Entite.RAPPORTE: _rapporter(u)
		Entite.VERS_GISEMENT:
			_aller_vers(u, but)
			u.etat = Entite.VERS_GISEMENT
		Entite.VERS_CHANTIER: _envoyer_batir(u, but)
	return true

func _ecarter() -> void:
	## Les guerriers se poussent doucement au lieu de s'empiler.
	var cases := {}
	for l in unites:
		for u in l:
			if u.type != "villageois" and u.abri == 0:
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
					if a == b or (v == 0 and a.id > b.id) or not _meme_milieu(a, b):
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
	_maj_climat()
	for l in unites:
		for u in l:
			u.px = u.x
			u.py = u.y
	_ranger_secteurs()
	Espace.veiller(self)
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
			if u.leurre > 0 and tour >= u.leurre:
				u.pv = 0
				_morts = true
				continue
			if u.mode >= Espace.SOUS_TERRE:
				Espace.bouger(self, u)
				continue
			if u.brouille > tour and u.abri == 0:
				continue  # circuits grillés : ni geste, ni tir
			if a_bord(u):
				u.x = ents[u.abri].x
				u.y = ents[u.abri].y
			elif u.etat == Entite.EMBARQUE:
				_rejoindre_bateau(u)
			elif u.etat == Entite.RODE:
				_roder(u)
			elif u.type == "villageois":
				if (tour + u.id) % 5 == 0 and prudent(u.joueur):
					Alerte.veiller(self, u)
				_villageois(u)
			elif u.type == "pretre" or (u.type == "tisseur" and u.mode == Espace.CONVERSION):
				_pretre(u)
			elif u.type == "tisseur":
				Espace.tisser(self, u)
			elif u.type in PAISIBLES or (u.type in ["helico", "foreur"] and (u.etat == Entite.DEBARQUE or (u.etat == Entite.REPOS and u.cible == 0 and _attendu(u)))):
				_voyager(u)
			elif u.type == "rover":
				if u.etat == Entite.DEBARQUE or (u.etat == Entite.REPOS and (abrites(u) > 0 or _attendu(u))):
					_voyager(u)  # avec du monde à bord, il attend les ordres
				else:
					_rover(u)
			elif u.type == "peche":
				_pecheur(u)
			elif u.type in Economie.RELAIS:
				Economie.commercer(self, u)
			elif u.type in ["soin", "robot"]:
				_soigneur(u)
			elif u.joueur < 0:
				_animal(u)
			else:
				_guerrier(u)
	for x in _conversions:
		_convertir(ents.get(x[0]), x[1])
	_conversions.clear()
	for l in batiments:
		for b in l:
			_batiment(b)
	if tour % 2 == 0:
		_ecarter()
	for j in joueurs.size():
		if tour % 10 == j or _regards.size() <= j:
			_decouvrir(j)
		if tour % 60 == j * 7:
			_proches[j] = {}
		if tour % 5 == j % 5:
			_repartir(j)
			_servir_attente(j)
	_evoluer()
	_revenus()
	_nature()
	_impacts()
	if tour % 10 == 1:
		Ponts.explorer(self)
	if tour % 10 == 0:
		_decomposer()
		Economie.ramasser(self)
		Peuples.veiller(self)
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
				if b.type != "champ" and not b.type in PASSIFS:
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
			if s["evolution"] == 0 and colonie_en_cours(j):
				s["extra"] = s["extra"] + [suivant(j)["voies"][s["voie_en_cours"]]["effets"]]
				s["stade"] += 1
				_recalculer(j)
				evenements.append({"t": "stade", "j": j, "stade": s["stade"]})
			elif s["evolution"] == 0:
				s["age"] += 1
				s["voies"].append(s["voie_en_cours"])
				_recalculer(j)
				# La nouvelle ressource est exploitée d'office
				for i in NB_RES:
					if Donnees.ressources["age"][i] == s["age"]:
						s["poids"][i] = maxi(s["poids"][i], 4)
				evenements.append({"t": "age", "j": j, "age": s["age"]})

func _recalculer(j: int) -> void:
	stats[j] = _calculer(j)
	for l in [unites[j], batiments[j]]:
		for e in l:
			# Chacun garde sa proportion de vie
			var pm: int = stats[j][e.type]["pv"] * 100 if e.type != "pont" else Ponts.pv_max(self, e)
			if e.faits > 0:
				pm = pm * (100 + Peuples.GRADE * Peuples.grade(e)) / 100
			e.pv = maxi(1, e.pv * (pm / 100) / maxi(1, e.pv_max / 100))
			e.pv_max = pm
	Pieges.actualiser(self, j)

func _revenus() -> void:
	## Or des marchés et compte à rebours des fusées.
	for j in joueurs.size():
		if tour % 60 == 0 and joueurs[j].has("depenses"):  # les vieilles dépenses s'oublient : moitié moins en deux minutes
			for i in NB_RES:
				joueurs[j]["depenses"][i] = joueurs[j]["depenses"][i] * 966 / 1000
		if tour % 20 == 0 and joueurs[j]["age"] >= 7:
			for b in batiments[j]:
				if b.type == "centrale" and b.fini and b.panne <= tour:
					joueurs[j]["stock"][5] += stats[j]["centrale"]["produit"] * (100 + stats[j]["special"]["centrale"]) / 100
		if tour % 20 == 0 and ressource_ouverte(j, 4):
			var part: int = mini(3, nombre(j, "marche", true)) * (100 + stats[j]["special"]["or_marche"])
			joueurs[j]["stock"][4] += part * (tour / 20 + 1) / 100 - part * (tour / 20) / 100
		if tour % 200 == 0:
			for b in batiments[j]:
				if b.type == "enclos" and b.fini and b.pv > 0:
					# Le troupeau grandit avec les époques
					var viande: int = viande_enclos(j)
					joueurs[j]["stock"][0] += viande
					joueurs[j]["bilan"]["recolte"] += viande
					evenements.append({"t": "enclos", "j": j, "id": b.id, "x": b.x, "y": b.y, "n": viande})
		if tour % 20 == 0 and joueurs[j]["age"] > FUSEE:
			for b in batiments[j]:
				if b.type in ["station", "terraformeur"] and b.fini and b.pv > 0:
					var rev: Dictionary = carac(b)["revenu"]
					for r in rev:
						Economie.gagner(self, j, Donnees.ressources["ordre"].find(r), rev[r])
		if joueurs[j]["age"] < FUSEE:
			continue
		var prete := false
		var engin: Entite = null
		for b in batiments[j]:
			# La fusée, puis la Porte galactique tout au bout. En campagne, seule celle du joueur décolle, une fois tout préparé
			if b.type in ["fusee", "portail"] and b.fini and b.pv > 0 and (mission.is_empty() or (j == 0 and Mission.paree(self))):
				prete = true
				engin = b
		if not prete:
			joueurs[j]["compte"] = 0
		elif joueurs[j]["compte"] == 0:
			joueurs[j]["compte"] = DUREE_FUSEE
			evenements.append({"t": "fusee", "j": j, "porte": engin.type == "portail"})
		else:
			joueurs[j]["compte"] -= 1
			if joueurs[j]["compte"] == 1:
				evenements.append({"t": "decollage", "j": j, "id": engin.id, "x": engin.x, "y": engin.y, "porte": engin.type == "portail"})
				if apres and engin.type == "fusee":
					_partir_aux_etoiles(j, engin)
				else:
					gagnant = j

func _partir_aux_etoiles(j: int, f: Entite) -> void:
	## La fusée s'en va : les âges suivants s'ouvrent. Ceux qui s'y abritaient restent au sol.
	joueurs[j]["envol"] = true
	joueurs[j]["compte"] = 0
	for u in unites[j]:
		if u.abri == f.id:
			_sortir(u)
	_oter(f)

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
		if e.genre == Entite.UNITE and not e.releve and e.leurre == 0 and e.joueur >= 0 and carac(e).has("releve") and not joueurs[e.joueur]["elimine"]:
			e.releve = true
			e.pv = e.pv_max * carac(e)["releve"] / 100
			evenements.append({"t": "releve", "x": e.x, "y": e.y, "id": e.id, "j": e.joueur})
			continue
		ents.erase(id)
		match e.genre:
			Entite.UNITE:
				unites[e.joueur].erase(e)
				if e.leurre > 0:
					evenements.append({"t": "dissipe", "id": e.id, "x": e.x, "y": e.y, "j": e.joueur})
					continue
				evenements.append({"t": "mort", "id": e.id, "x": e.x, "y": e.y, "type": e.type, "j": e.joueur})
				if e.joueur >= 0:
					joueurs[e.joueur]["bilan"]["perdus"] += 1
				if soute(e) > 0 or e.type == "ballon":
					for u in unites[e.joueur]:
						if u.abri == e.id and e.type in ["rover", "foreur"]:  # on saute en marche, un peu sonné
							var p: Vector2i = _places(case_de(e), 1 + u.id % 4, grille)[-1]
							u.x = p.x * CASE + CASE / 2
							u.y = p.y * CASE + CASE / 2
							u.px = u.x
							u.py = u.y
							u.abri = 0
							u.pv = maxi(100, u.pv * 70 / 100)
							u.etat = Entite.REPOS
							u.dest = Vector2i(u.x, u.y)
						elif u.abri == e.id:
							u.pv = 0  # tout le monde coule, ou tombe
							_morts = true
				Economie.laisser_epave(self, e)
				if not mission.is_empty():
					Mission.compter(self, e)
				if e.joueur < 0 and est_animal(e.type) and Donnees.unites[e.type]["viande"] > 0:
					var p := case_de(e)
					if not grille.is_point_solid(p) and not ponts.has(p) and not pieges.has(p):
						var g := _creer(Entite.GISEMENT, "gibier", NEUTRE)
						_poser_gisement(g, p, Donnees.unites[e.type]["viande"])
						g.espece = e.type
						g.avance = tour
						_degager_case(p, g)
						# Les villageois qui l'ont abattu le dépècent aussitôt
						for l in unites:
							for u in l:
								if u.type == "villageois" and u.cible == e.id:
									_envoyer_recolter(u, g)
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
				elif e.type == "pont":
					Ponts.tomber(self, e)
				elif e.type in Pieges.TYPES:
					Pieges.retirer(self, e)
				evenements.append({"t": "ruine", "id": e.id, "x": e.x, "y": e.y, "taille": e.taille, "j": e.joueur, "par": e.assaillant})
				Economie.rendre(self, e)
				if e.type == "centrale" and e.fini and e.avance >= 0 and not joueurs[e.joueur]["elimine"]:
					_souffler(-1, Vector2i(e.x, e.y), 3500, 45)
			Entite.GISEMENT:
				gisements.erase(e)
				evenements.append({"t": "vide", "id": e.id, "pourri": e.pourri * 100 / maxi(1, e.pv_max)})
				if e.type != "flottant":
					_solidifier(Vector2i(e.cx, e.cy), false)

func _decomposer() -> void:
	## Personne n'y touche : la viande se gâte peu à peu, puis il ne reste rien.
	for g in gisements:
		if g.type in ["gibier", "epave", "debris", "flottant"] and g.espece != "" and tour - g.avance > FRAICHEUR:
			var perdu := mini(g.quantite, g.pv_max * 10 / POURRITURE + 1)
			g.quantite -= perdu
			g.pourri += perdu
			if g.quantite <= 0:
				_morts = true

func _degager_case(p: Vector2i, g: Entite) -> void:
	for l in unites:
		for u in l:
			if case_de(u) == p and milieu(u.type) == 0 and u.abri == 0:
				var q := case_libre_autour(g, p)
				u.x = q.x * CASE + CASE / 2
				u.y = q.y * CASE + CASE / 2

# ---------------------------------------------------------------- villageois

func _repartir(j: int) -> void:
	## Les villageois s'organisent seuls selon les priorités du joueur.
	if batiments[j].is_empty():
		return  # sans dépôt, une caravane reste une caravane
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
	var ponts_vus := false
	for b in batiments[j]:
		if not b.fini and tour % 20 == 0 and b.type != "plateforme":
			if b.type == "pont":
				if not ponts_vus and not Ponts.en_chantier(self, j):
					Ponts.appeler(self, j, 2)
				ponts_vus = true
				continue
			if b.type in Pieges.LIGNES:
				# Une même équipe enchaîne toute la ligne : inutile d'appeler tout le monde
				if murs_vus:
					continue
				murs_vus = true
				if unites[j].any(func(u): return (u.etat == Entite.VERS_CHANTIER or u.etat == Entite.CONSTRUIT) and ents.has(u.cible) and ents[u.cible].type in Pieges.LIGNES):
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
		if buts[m] > nb[m] and _de_quoi(j, m):
			for u in actifs:
				if u.metier >= 0 and nb[u.metier] > buts[u.metier] and (u.charge == 0 or u.abri > 0):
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
		if g.quantite <= 0 or g.type in Economie.SANS_BRAS or not connait(j, g.cx, g.cy):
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

func prudent(j: int) -> bool:
	## Les villageois d'un joueur restent près de chez eux. Les bots, eux, prennent leurs risques.
	return joueurs[j]["niveau"] == 0

func dangereux(j: int, g: Entite) -> bool:
	## Un gisement gardé, ou à portée d'un ennemi ou d'un prédateur.
	for v in unites[NEUTRE]:
		if (v.type == "veilleur" or v.type in Faune.DANGEREUX) and v.pv > 0 and distance(v, g) < 7 * CASE:
			return true
	for k in _adversaires[j]:
		for v in unites[k]:
			if v.pv > 0 and v.abri == 0 and est_militaire(v) and distance(v, g) < 7 * CASE:
				return true
		for b in batiments[k]:
			if b.type in ["tour", "foyer", "chateau"] and b.pv > 0 and distance(b, g) < 9 * CASE:
				return true
	return false

func _de_quoi(j: int, metier: int) -> bool:
	## Reste-t-il de quoi faire ce métier sans s'éloigner ? Évite de déranger quelqu'un pour rien.
	if metier == 0 or not prudent(j) or batiments[j].any(func(b): return b.type == "mine" and Economie.metier(b) == metier):
		return true
	if _proches[j].is_empty():
		_lister_proches(j)
	return _proches[j][metier].any(func(x): return x[0] <= PRES * CASE and ents.has(x[1]) and ents[x[1]].quantite > 0 and (x[0] <= ABRI_SUR * CASE or not dangereux(j, ents[x[1]])))

func _chercher(u: Entite, metier: int) -> bool:
	## Trouve le meilleur gisement pour ce métier et y envoie le villageois.
	var occupes := {}
	for v in unites[u.joueur]:
		if v.gisement > 0 and v != u and v.metier >= 0:
			occupes[v.gisement] = occupes.get(v.gisement, 0) + 1
	var mieux: Entite = null
	var md := 1 << 60
	var sage := prudent(u.joueur)
	if _proches[u.joueur].is_empty():
		_lister_proches(u.joueur)
	for x in _proches[u.joueur][metier]:
		if x[0] * 3 >= md or (sage and x[0] > PRES * CASE):
			break  # la liste est triée : plus rien de meilleur ensuite
		var g: Entite = ents.get(x[1])
		if g == null or g.quantite <= 0:
			continue
		var pris: int = occupes.get(g.id, 0)
		if pris >= (6 if g.type == "gibier" or g.espece == "riche" else 3) or inaccessibles.get(g.id, 0) > tour:
			continue
		var d: int = distance(u, g) + x[0] * 3 + pris * 700
		if d < md and not (sage and x[0] > ABRI_SUR * CASE and dangereux(u.joueur, g)):
			md = d
			mieux = g
	for b in batiments[u.joueur]:
		# Une mine évite tous les trajets : on y descend tant qu'il y a de la place
		if b.type == "mine" and u.type != "rover" and Economie.accueille(self, u.joueur, b) and Economie.metier(b) == metier and occupes.get(b.id, 0) < Economie.places(self, u.joueur) and inaccessibles.get(b.id, 0) <= tour:
			var d := distance(u, b)
			if d < md:
				md = d
				mieux = b
	if metier == 0:
		for b in batiments[u.joueur]:
			if b.type == "champ" and b.fini and occupes.get(b.id, 0) < carac(b)["places"]:
				var dep := depot_proche(u.joueur, b)
				var d := distance(u, b) + (distance(b, dep) * 3 if dep else 0) + 2500
				if d < md:
					md = d
					mieux = b
		# Petit gibier près d'un dépôt : bon à prendre quand les baies s'épuisent.
		# Sans rien à cueillir dans les parages, on part chasser bien plus loin.
		var disette := mieux == null or distance(u, mieux) > 9 * CASE
		var rayon := (26 if disette else 14) * CASE
		if md > 6 * CASE:
			var proie: Entite = null
			for v in unites[NEUTRE]:
				if v.pv <= 0 or carac(v)["attaque"] > 0 or absi(v.x - u.x) > rayon or absi(v.y - u.y) > rayon:
					continue
				var dep := depot_proche(u.joueur, v)
				if dep == null or distance(v, dep) > ((PRES + 2 if sage else 22) if disette else 10) * CASE:
					continue
				var d := distance(u, v) + distance(v, dep) * 2 + (0 if disette else 5000)
				if d < md and connait(u.joueur, v.x / CASE, v.y / CASE) and not (sage and dangereux(u.joueur, v)):
					var deja := 0
					for w in unites[u.joueur]:
						deja += 1 if w.cible == v.id else 0
					if deja < 2:
						md = d
						proie = v
			if proie:
				Economie.quitter(self, u)
				u.metier = 0
				u.gisement = 0
				u.etat = Entite.ATTAQUE
				u.cible = proie.id
				u.chemin = PackedInt32Array()
				return true
	if mieux == null:
		for x in _proches[u.joueur][metier].slice(0, 3):
			var g: Entite = ents.get(x[1])
			if g and g.quantite > 0 and not (sage and x[0] > PRES * CASE) and inaccessibles.get(g.id, 0) > tour and _egarer(u, Entite.VERS_GISEMENT, _abord(u, g)):
				u.metier = metier  # tout est de l'autre côté du rempart
				u.gisement = g.id
				return true
		u.metier = -1
		u.gisement = 0
		u.etat = Entite.REPOS
		return false
	return _envoyer_recolter(u, mieux, false)

func _chercher_partout(u: Entite, metier: int, seul: Entite = null) -> String:
	## Le joueur insiste : on serre les rangs, on va plus loin, et on essaie plusieurs gisements avant de renoncer.
	## Rend "" ou "loin" si c'est trouvé, sinon ce qui bloque.
	var occupes := {}
	for v in unites[u.joueur]:
		if v.gisement > 0 and v != u and v.metier >= 0:
			occupes[v.gisement] = occupes.get(v.gisement, 0) + 1
	var l := []
	var complets := 0
	for g in ([seul] if seul else gisements):
		if g.quantite <= 0 or g.type in Economie.SANS_BRAS or g.genre != Entite.GISEMENT or _metier_de(g) != metier or (seul == null and not connait(u.joueur, g.cx, g.cy)):
			continue
		var dep := depot_proche(u.joueur, g)
		var dd := distance(g, dep) if dep else 0
		if dd > (PRES_INSISTE if seul == null and prudent(u.joueur) else LOIN) * CASE:
			continue
		if seul == null and dd > ABRI_SUR * CASE and prudent(u.joueur) and dangereux(u.joueur, g):
			continue
		var pris: int = occupes.get(g.id, 0)
		if pris >= SERRES:
			complets += 1
			continue
		l.append([distance(u, g) + dd * 3 + pris * 900, g.id, dd])
	l.sort()
	for x in l.slice(0, 10):
		var g: Entite = ents[x[1]]
		if _aller_vers(u, g) and _envoyer_recolter(u, g, false):
			inaccessibles.erase(g.id)
			return "loin" if x[2] > 14 * CASE else ""
	return "bloque" if not l.is_empty() else ("complet" if complets > 0 or batiments[u.joueur].any(func(b): return b.type == "mine" and b.fini and Economie.metier(b) == metier) else "aucun")

func _envoyer_recolter(u: Entite, g: Entite, insiste := true) -> bool:
	if u.type == "peche":
		if not g.type in ["poisson", "flottant"] or not _aller_vers(u, g):
			return false
		u.gisement = g.id
		u.etat = Entite.VERS_GISEMENT
		return true
	if g.type == "matiere":
		return Matiere.envoyer(self, u, g)
	var metier := 0
	if g.type in Economie.SANS_BRAS or (u.type == "rover" and not pour_rover(g)):
		return false
	if g.genre == Entite.GISEMENT:
		metier = _metier_de(g)
		if not ressource_ouverte(u.joueur, metier):
			return false
	elif g.type == "mine":
		if not Economie.accueille(self, u.joueur, g):
			return false
		if u.gisement == g.id and u.metier >= 0 and u.etat != Entite.RAPPORTE and u.etat != Entite.RODE:
			return true  # déjà au fond, ou en chemin
		if Economie.mineurs(self, g) - (1 if u.gisement == g.id and u.metier >= 0 else 0) >= Economie.places(self, u.joueur):
			return false
		metier = Economie.metier(g)
	elif g.type != "champ" or g.joueur != u.joueur or not g.fini:
		return false
	Economie.quitter(self, u)
	u.cible = 0
	if u.charge > 0 and u.charge_type != metier:
		# On rapporte d'abord ce qu'on porte
		u.metier = metier
		u.gisement = g.id
		_rapporter(u)
		return true
	if not _aller_vers(u, g):
		var d := depot_proche(u.joueur, u)
		if (d and _egarer(u, Entite.RAPPORTE, _abord(u, d))) or (insiste and _egarer(u, Entite.VERS_GISEMENT, _abord(u, g))):
			u.metier = metier  # enfermé dehors, ou dedans : on cherche une issue
			u.gisement = g.id
			return true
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
	if e.type == "port":
		# Peu de cases touchent la terre ferme : on les essaie toutes
		return cases.any(func(p): return _tracer(u, p))
	for i in mini(cases.size(), 6):
		if _tracer(u, cases[i * (cases.size() - 1) / 5 if cases.size() > 5 else i]):
			return true
	return false

func _rapporter(u: Entite) -> void:
	if _vers_depot(u):
		return
	var d := depot_proche(u.joueur, u)
	if d and _egarer(u, Entite.RAPPORTE, _abord(u, d)):
		return
	u.etat = Entite.REPOS
	u.metier = -1
	u.charge = 0

func _vers_depot(u: Entite) -> bool:
	## Le dépôt le plus proche où l'on peut vraiment aller.
	var l: Array = batiments[u.joueur].filter(func(b): return b.fini and stats[u.joueur][b.type].get("depot", false))
	l.sort_custom(func(a, b):
		var da := distance(u, a)
		var db := distance(u, b)
		return da < db or (da == db and a.id < b.id))
	for d in l.slice(0, 3):
		if _aller_vers(u, d):
			u.cible = d.id
			u.etat = Entite.RAPPORTE
			return true
	return false

func _appeler_batisseurs(b: Entite, n: int) -> void:
	var dispo := []
	for u in unites[b.joueur]:
		if u.type == "villageois" and not u.etat in [Entite.VERS_CHANTIER, Entite.CONSTRUIT, Entite.MARCHE, Entite.ASSAUT, Entite.VERS_ABRI, Entite.ABRITE, Entite.BLOTTI]:
			dispo.append([distance(u, b), u.id])
	dispo.sort()
	for i in mini(n, dispo.size()):
		_envoyer_batir(ents[dispo[i][1]], b)

func _envoyer_batir(u: Entite, b: Entite) -> void:
	Economie.quitter(self, u)
	if _aller_vers(u, b):
		u.etat = Entite.VERS_CHANTIER
		u.cible = b.id
		u.metier = -1
		u.gisement = 0
	elif _egarer(u, Entite.VERS_CHANTIER, _abord(u, b)):
		u.cible = b.id
		u.metier = -1
		u.gisement = 0

func _villageois(u: Entite) -> void:
	if Matiere.extraire(self, u):
		return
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
		Entite.BLOTTI:
			_avancer(u)
		Entite.ATTAQUE:
			_combattre(u)
		Entite.VERS_GISEMENT:
			var g: Entite = ents.get(u.gisement)
			if g == null:
				_chercher(u, u.metier)
			elif _avancer(u):
				if g.type == "mine" and distance(u, g) <= 1500:
					if u.charge > 0:  # ce qu'il portait est versé à la mine même
						joueurs[u.joueur]["stock"][u.charge_type] += u.charge / CASE
					Economie.descendre(u, g)
				elif distance(u, g) <= MELEE:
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
			if g.type == "mine":
				Economie.miner(self, u, g)
				return
			var s: Dictionary = stats[u.joueur]
			var pris: int = Donnees.ressources["vitesse"][g.type] * (s["recolte"][u.metier] + s["cueillette"][g.type]) / 100
			if g.type == "champ" and meteo != Climat.BEAU:
				pris = pris * [100, 100, 120, 120, 100, 80][meteo] / 100
			pris = pris * carac(u).get("rendement", 100) / 100
			if g.genre == Entite.GISEMENT:
				pris = mini(pris, g.quantite)
				g.quantite -= pris
				g.avance = tour  # une carcasse qu'on travaille reste fraîche
				if g.quantite <= 0:
					_morts = true
			u.charge_type = u.metier
			u.charge += pris
			if u.charge >= (s[u.type]["charge"] + s["portage"][u.metier]) * CASE:
				_rapporter(u)
		Entite.RAPPORTE:
			var d: Entite = ents.get(u.cible)
			if d == null:
				_rapporter(u)
			elif _avancer(u):
				if distance(u, d) > 2500:
					_rapporter(u)  # un mur a poussé sur la route : rien n'est encore déposé
					return
				var gain := u.charge / CASE
				joueurs[u.joueur]["stock"][u.charge_type] += gain
				joueurs[u.joueur]["bilan"]["recolte"] += gain
				u.charge = 0
				u.cible = 0
				var g: Entite = ents.get(u.gisement)
				if g and not (prudent(u.joueur) and u.metier >= 0 and g.genre == Entite.GISEMENT and distance(g, d) > ABRI_SUR * CASE and dangereux(u.joueur, g)):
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
				if distance(u, b) > 2500:
					u.etat = Entite.REPOS
					u.cible = 0
					_envoyer_batir(u, b)
		Entite.CONSTRUIT:
			var b: Entite = ents.get(u.cible)
			if b == null or (b.fini and b.pv >= b.pv_max):
				u.etat = Entite.REPOS
				u.cible = 0
				if b and b.type == "champ":
					_envoyer_recolter(u, b)
				elif b and carac(b).get("depot", false):
					_inaugurer(u, b)
				elif b and b.type == "mine":
					if _envoyer_recolter(u, b) and joueurs[u.joueur]["niveau"] == 0:
						joueurs[u.joueur]["poids"] = par_metier(u.joueur).slice(0, NB_RES)
				elif b and b.type == "pont":
					var suite := Ponts.suivante(self, u)
					if suite == null and peut_reparer(u.joueur):
						for x in Ponts.tablier(self, b):
							if x.fini and x.pv < x.pv_max:
								suite = x
								break
					if suite:
						_envoyer_batir(u, suite)
				elif b == null or b.type in Pieges.LIGNES:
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
			if b.type == "depot" and Peuples.de(self, b.joueur) == "etats_unis":
				pas *= Peuples.PIONNIER
			b.avance += pas
			b.pv = mini(b.pv_max, b.pv + b.pv_max * 9 / 10 * pas / total)
			if b.avance >= total:
				b.fini = true
				if stats[b.joueur][b.type].get("depot", false):
					_proches[b.joueur] = {}
				b.pv = mini(b.pv_max, b.pv + 100)
				joueurs[b.joueur]["bilan"]["batiments"] += 1
				if b.type == "pont":
					Ponts.achever(self, b)
					return
				if b.type in Pieges.TYPES:
					Pieges.poser(self, b)
				if b.type == "mine":
					Economie.ouvrir(self, b)
				evenements.append({"t": "fini", "j": b.joueur, "type": b.type, "x": b.x, "y": b.y})

static func pour_rover(g: Entite) -> bool:
	return g.genre == Entite.GISEMENT and _metier_de(g) >= 2

func _rover(u: Entite) -> void:
	## Récolte seul ce qui se creuse, en commençant par ce qui manque le plus. Après un déplacement, il observe un moment.
	match u.etat:
		Entite.VERS_GISEMENT, Entite.RECOLTE, Entite.RAPPORTE:
			_villageois(u)
		Entite.MARCHE, Entite.ASSAUT:
			if _avancer(u) and not _insister(u):
				u.etat = Entite.REPOS
				u.metier = -1
				u.gisement = 0
				u.recharge = GUET_ROVER
		Entite.REPOS:
			if u.recharge > 0 or (tour + u.id) % 10 != 0:
				return
			var stock: Array = joueurs[u.joueur]["stock"]
			var choix := range(2, NB_RES).filter(func(r): return ressource_ouverte(u.joueur, r))
			choix.sort_custom(func(a, b): return stock[a] < stock[b] or (stock[a] == stock[b] and a < b))
			for r in choix:
				if _chercher(u, r):
					return
			u.recharge = 50
		_:
			u.etat = Entite.REPOS
			u.cible = 0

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
				var sorte := _metier_de(g)
				if u.charge >= CASE and u.charge_type != sorte:
					_rapporter_peche(u)  # on ne mélange pas le bois et le poisson
					return
				var pris: int = mini(g.quantite, Donnees.ressources["vitesse"][g.type] * s["recolte"][sorte] / 100)
				g.quantite -= pris
				if g.quantite <= 0:
					_morts = true
				u.charge_type = sorte
				u.charge += pris
				if u.charge >= s["peche"]["charge"] * CASE:
					_rapporter_peche(u)
		Entite.RAPPORTE:
			if not ents.has(u.cible):
				_rapporter_peche(u)
			elif _avancer(u):
				var gain := u.charge / CASE
				joueurs[u.joueur]["stock"][maxi(u.charge_type, 0)] += gain
				joueurs[u.joueur]["bilan"]["recolte"] += gain
				u.charge = 0
				u.cible = 0
				var g: Entite = ents.get(u.gisement)
				if g == null or not _envoyer_recolter(u, g):
					u.etat = Entite.REPOS
		_:
			if (tour + u.id) % 10 == 0:
				var bois := Economie.a_repecher(self, u)
				if bois and _envoyer_recolter(u, bois):
					return
				var mieux: Entite = null
				var md := 1 << 60
				for g in gisements:
					if g.type == "poisson" and g.quantite > 0 and connait(u.joueur, g.cx, g.cy):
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
		if not b.fini and b.type in Pieges.LIGNES:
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
		if g.quantite > 0 and not g.type in Economie.SANS_BRAS and occupes.get(g.id, 0) < 3 and inaccessibles.get(g.id, 0) <= tour and ressource_ouverte(u.joueur, _metier_de(g)):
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
	if (tour + u.id) % 10 == 0 and (carac(u).get("champion", false) or carac(u).get("talent", false)):
		_champion(u)
	if a_sec(u) and u.etat != Entite.MARCHE:
		_rearmer(u)
		return
	if u.consigne != Entite.LIBRE and _suivre_consigne(u):
		return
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
				elif v.genre == Entite.BATIMENT and not u.type in ENGINS and u.type != "bombardier" and (tour + u.id) % 10 == 0:
					var mieux := _ennemi_proche(u, vision(u) * CASE, false)
					# Devant un mur, seulement pour qui est vraiment à portée
					if mieux and (not v.type in PASSIFS or distance(u, mieux) <= carac(u)["portee"]):
						u.cible = mieux.id
			if u.cible == 0 and (tour + u.id) % 4 == 0:
				var v := _batiment_proche(u) if u.type in ENGINS or u.type == "bombardier" else null
				if v == null and not u.type in ["belier", "foreur"]:
					v = _ennemi_proche(u, vision(u) * CASE if u.type != "bouclier" or u.etat == Entite.ASSAUT else carac(u)["portee"], true)  # le porte-bouclier reste avec les siens
				if v:
					u.cible = v.id
					u.chemin = PackedInt32Array()
				elif u.chemin.is_empty():
					var but := u.dest / CASE
					if maxi(absi(u.dest.x - u.x), absi(u.dest.y - u.y)) > 1500:
						if Espace.voie_en_vue(self, u) and (tour + u.id) % 12 != 0:
							pass
						elif not _tracer(u, but) and u.chemin.is_empty() and Espace.voie_en_vue(self, u):
							pass
						elif u.chemin.is_empty():
							var m := (_breche(u, u.dest) if milieu(u.type) == 0 else _barrage(u)) if u.etat == Entite.ASSAUT else null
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
				# Arrivé pour de bon ? Sinon un rempart ou un obstacle barre la route, et on cherche où l'ouvrir
				if u.etat == Entite.ASSAUT and maxi(absi(u.dest.x - u.x), absi(u.dest.y - u.y)) <= 1500:
					u.etat = Entite.REPOS

const REARMEMENT := 80  # huit secondes sur la piste

func a_sec(u: Entite) -> bool:
	var m: int = carac(u).get("munitions", 0)
	return m > 0 and u.tirs >= m

func _rearmer(u: Entite) -> void:
	## Soute vide : l'appareil rentre à sa base, puis reprend son ordre. Sans base, il se réarme bien plus lentement.
	var fin: int = carac(u)["munitions"] + REARMEMENT
	var base: Entite = null
	var md := 1 << 60
	for b in batiments[u.joueur]:
		if b.fini and b.pv > 0 and (b.type == "aerodrome" or (b.type == "serveur" and u.type == "drone")) and distance(u, b) < md:
			md = distance(u, b)
			base = b
	if base == null:
		u.chemin = PackedInt32Array()
		u.tirs += 1 if (tour + u.id) % 5 == 0 else 0
	elif md > 1500:
		if u.chemin.is_empty() or (tour + u.id) % 20 == 0:
			_tracer(u, Vector2i(base.x, base.y) / CASE)
		if _avancer(u):
			u.chemin = PackedInt32Array()
		return
	else:
		u.chemin = PackedInt32Array()
		u.tirs += 1
	if u.tirs >= fin:
		u.tirs = 0
		u.chemin = PackedInt32Array()
		evenements.append({"t": "rearme", "j": u.joueur, "id": u.id})

func convertible(j: int, v: Entite) -> bool:
	if v.genre != Entite.UNITE or v.leurre > 0 or v.joueur < 0 or not ennemis(j, v.joueur) or v.type == "heros" or carac(v).get("champion", false) or v.abri > 0:
		return false
	return stats[j]["special"]["redemption"] > 0 or not carac(v).get("famille", "") in ["engins", "marine", "aviation"]

func effort(j: int, v: Entite) -> int:
	## Tours de prière nécessaires pour convertir `v`.
	var c := carac(v)
	var e := CONVERSION
	if v.type == "villageois":
		e = e * 80 / 100
	elif c.get("unique", false):
		e = e * 170 / 100
	elif c.get("gros", false):
		e = e * 160 / 100
	return e * 100 / (100 + stats[j]["special"]["conversion"])

func _pretre(u: Entite) -> void:
	## Soigne d'abord les blessés proches, sinon prie pour convertir l'ennemi le plus proche.
	if u.etat == Entite.MARCHE:
		u.cible = 0
		if _avancer(u) and not _insister(u):
			u.etat = Entite.REPOS
			u.dest = Vector2i(u.x, u.y)
		return
	var c := carac(u)
	var v: Entite = ents.get(u.cible)
	if u.cible != 0 and (v == null or v.pv <= 0 or v.abri > 0 or (not convertible(u.joueur, v) and (ennemis(u.joueur, v.joueur) or v.pv >= v.pv_max))):
		u.cible = 0
		u.charge = 0
		u.chemin = PackedInt32Array()
		if u.etat == Entite.ATTAQUE:
			u.etat = Entite.REPOS
			u.dest = Vector2i(u.x, u.y)
		v = null
	if v == null and (tour + u.id) % 4 == 0:
		v = _blesse_proche(u)
		if v == null and u.recharge == 0:
			v = _ennemi_proche(u, vision(u) * CASE, false)
			if v and not convertible(u.joueur, v):
				v = null
		if v:
			u.cible = v.id
			u.charge = 0
			u.chemin = PackedInt32Array()
	if v == null:
		if not u.chemin.is_empty():
			if _avancer(u):
				u.chemin = PackedInt32Array()
				u.etat = Entite.REPOS
				u.dest = Vector2i(u.x, u.y)
		elif u.etat == Entite.ASSAUT:
			if maxi(absi(u.dest.x - u.x), absi(u.dest.y - u.y)) < 1500 or not _tracer(u, u.dest / CASE):
				u.etat = Entite.REPOS
		return
	if distance(u, v) > c["portee"]:
		if u.chemin.is_empty() or (tour + u.id) % 10 == 0:
			_tracer(u, case_de(v))
		if _avancer(u):
			u.chemin = PackedInt32Array()
		return
	u.chemin = PackedInt32Array()
	if u.recharge > 0:
		return
	if not ennemis(u.joueur, v.joueur):
		u.recharge = c["cadence"]
		v.pv = mini(v.pv_max, v.pv + (200 + v.pv_max * 3 / 100) * (100 + stats[u.joueur]["special"]["soin"]) / 100)
		evenements.append({"t": "soin", "x": v.x, "y": v.y, "j": u.joueur})
		return
	u.charge += 1
	if u.charge % 8 == 1:
		evenements.append({"t": "priere", "de": u.id, "vers": v.id, "j": u.joueur, "cj": v.joueur, "x": u.x, "y": u.y, "x2": v.x, "y2": v.y})
	if u.charge >= effort(u.joueur, v) and population(u.joueur) < plafond(u.joueur):
		_conversions.append([v.id, u.joueur])
		u.charge = 0
		u.cible = 0
		u.recharge = 120  # il reprend son souffle
		if u.etat == Entite.ATTAQUE:
			u.etat = Entite.REPOS
			u.dest = Vector2i(u.x, u.y)

func _convertir(v: Entite, j: int) -> void:
	if v == null or v.pv <= 0 or not ennemis(j, v.joueur):
		return
	var de := v.joueur
	var tous := [v]
	for u in unites[de]:
		if u.abri == v.id:
			tous.append(u)
	for u in tous:
		unites[de].erase(u)
		unites[j].append(u)
		u.joueur = j
		u.consigne = Entite.LIBRE
		var pm: int = stats[j][u.type]["pv"] * 100
		u.pv = maxi(1, u.pv * (pm / 100) / maxi(1, u.pv_max / 100))
		u.pv_max = pm
		u.cible = 0
		u.gisement = 0
		u.metier = -1
		u.ancien = 0
		u.ancien_metier = -1
		u.charge = 0
		u.chemin = PackedInt32Array()
		u.dest = Vector2i(u.x, u.y)
		if u.abri == 0:
			u.etat = Entite.REPOS
		evenements.append({"t": "converti", "id": u.id, "j": j, "de": de, "x": u.x, "y": u.y, "type": u.type})
		if j == 0 and not mission.is_empty():
			mission["convertis"] = mission.get("convertis", 0) + 1

# ---------------------------------------------------------------- transports

func soute(u: Entite) -> int:
	## Passagers que peut prendre un bateau ou un appareil.
	return carac(u).get("places", 0)

func embarquable(u: Entite, b: Entite) -> bool:
	## Un rover ne prend que des guerriers à pied. Par les airs, seulement des gens à pied ; un bateau prend aussi montures et engins.
	if u.leurre > 0 or u == b:
		return false
	if b.type in ["rover", "foreur"]:
		return milieu(u.type) == 0 and est_militaire(u) and not Ponts.lourd(u)
	return milieu(u.type) == 0 and soute(b) > 0 and (soute(u) == 0 or abrites(u) == 0) and (milieu(b.type) == 1 or not carac(u).get("gros", false))

func _attendu(b: Entite) -> bool:
	for u in unites[b.joueur]:
		if u.etat == Entite.EMBARQUE and u.cible == b.id:
			return true
	return false

func _embarquer(j: int, ids: Array, cibles: Array) -> void:
	var gens: Array = _mes_unites(j, ids).filter(func(u): return milieu(u.type) == 0 and u.abri == 0)
	var bateaux: Array = _mes_unites(j, cibles).filter(func(u): return soute(u) > 0)
	gens = gens.filter(func(u): return not u in bateaux)
	if gens.is_empty() or bateaux.is_empty():
		return
	var somme := Vector2i.ZERO
	for u in gens:
		somme += Vector2i(u.x, u.y)
	# Les bateaux viennent au plus près de la troupe
	var centre: Vector2i = somme / gens.size() / CASE
	var quais := _places(centre, bateaux.size(), _mer)
	var pistes := _places(centre, bateaux.size() * 6, grille)  # les appareils se posent espacés
	for k in bateaux.size():
		var b: Entite = bateaux[k]
		var libres: int = soute(b) - abrites(b)
		var monte: Array = gens.filter(func(u): return embarquable(u, b)).slice(0, maxi(0, libres))
		if monte.is_empty():
			continue
		var quai: Vector2i = pistes[k * 6] if milieu(b.type) != 1 else quais[k]
		if b.type == "rover":
			Economie.quitter(self, b)
			b.metier = -1
			b.gisement = 0
		b.cible = 0
		b.consigne = Entite.LIBRE
		b.etat = Entite.MARCHE
		b.dest = quai * CASE + Vector2i(CASE / 2, CASE / 2)
		_tracer(b, quai)
		var rive := _places(quai, monte.size(), grille)
		for i in monte.size():
			var q: Vector2i = rive[i]
			var u: Entite = monte[i]
			gens.erase(u)
			_retenir(u)
			u.etat = Entite.EMBARQUE
			u.cible = b.id
			u.metier = -1
			u.gisement = 0
			_tracer(u, q)

func _rejoindre_bateau(u: Entite) -> void:
	var b: Entite = ents.get(u.cible)
	if b == null or b.pv <= 0 or b.joueur != u.joueur or b.etat == Entite.DEBARQUE:
		u.cible = 0
		u.etat = Entite.REPOS
		u.chemin = PackedInt32Array()
		u.dest = Vector2i(u.x, u.y)
		return
	if distance(u, b) <= 2800:
		if abrites(b) < soute(b):
			u.abri = b.id
			u.cible = 0
			u.etat = Entite.ABRITE
			u.chemin = PackedInt32Array()
			evenements.append({"t": "a_bord", "j": u.joueur, "id": b.id})
		else:
			u.cible = 0
			u.etat = Entite.REPOS
	elif _avancer(u) and (tour + u.id) % 10 == 0 and b.etat == Entite.REPOS:
		var bord: Vector2i = _places(case_de(b), 1, grille)[0]  # le bateau est à quai : on se serre contre lui
		_tracer(u, bord)
		if distance(u, b) <= 4600 and maxi(absi(case_de(u).x - bord.x), absi(case_de(u).y - bord.y)) <= 1 and abrites(b) < soute(b):
			u.abri = b.id  # la rive ne va pas plus loin : il tend la passerelle
			u.cible = 0
			u.etat = Entite.ABRITE
			u.chemin = PackedInt32Array()
			evenements.append({"t": "a_bord", "j": u.joueur, "id": b.id})

func _voyager(u: Entite) -> void:
	## Ballons et transports : ils vont où on leur dit, sans jamais se battre.
	if u.etat == Entite.REPOS:
		return
	if u.etat == Entite.ATTAQUE:
		u.etat = Entite.REPOS
		u.cible = 0
		return
	if not _avancer(u) or _insister(u):
		return
	var fini := u.etat == Entite.DEBARQUE
	u.etat = Entite.REPOS
	u.dest = Vector2i(u.x, u.y)
	if not fini:
		return
	var gens: Array = unites[u.joueur].filter(func(v): return v.abri == u.id)
	if gens.is_empty():
		return
	var rive := _places(case_de(u), gens.size(), grille)
	if maxi(absi(rive[0].x * CASE + 500 - u.x), absi(rive[0].y * CASE + 500 - u.y)) > 4 * CASE:
		evenements.append({"t": "sans_rive", "j": u.joueur})
		return
	var ids := []
	for i in gens.size():
		var v: Entite = gens[i]
		v.x = rive[i].x * CASE + CASE / 2
		v.y = rive[i].y * CASE + CASE / 2
		v.px = v.x
		v.py = v.y
		v.abri = 0
		v.etat = Entite.REPOS
		v.dest = Vector2i(v.x, v.y)
		ids.append(v.id)
	if u.type == "rover":
		u.recharge = GUET_ROVER
	evenements.append({"t": "debarque", "j": u.joueur, "x": u.x, "y": u.y, "id": u.id, "ids": ids, "para": u.type == "cargo"})
	_deplacer_groupe(u.joueur, ids, u.ralliement, Entite.ASSAUT)

func _debarquer_ici(u: Entite) -> void:
	## Les passagers sortent au pied du véhicule, prêts à se battre.
	var gens: Array = unites[u.joueur].filter(func(v): return v.abri == u.id)
	var places := _places(case_de(u), gens.size() + 1)
	for i in gens.size():
		var v: Entite = gens[i]
		var p: Vector2i = places[i + 1]
		v.x = p.x * CASE + CASE / 2
		v.y = p.y * CASE + CASE / 2
		v.px = v.x
		v.py = v.y
		v.abri = 0
		v.etat = Entite.REPOS
		v.dest = Vector2i(v.x, v.y)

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
		b = _abime_proche(u) if u.type == "robot" else _blesse_proche(u)
		if b:
			u.cible = b.id
			u.chemin = PackedInt32Array()
	if b:
		var c := carac(u)
		if distance(u, b) <= c["portee"]:
			u.chemin = PackedInt32Array()
			if u.recharge == 0:
				u.recharge = c["cadence"]
				b.pv = mini(b.pv_max, b.pv + (300 + b.pv_max * (5 if b.genre == Entite.UNITE else 1) / 100) * (100 + stats[u.joueur]["special"]["soin"]) / 100)
				evenements.append({"t": "soin", "x": b.x, "y": b.y, "j": u.joueur})
		else:
			if u.chemin.is_empty() or ((tour + u.id) % 10 == 0 and b.genre == Entite.UNITE):
				if b.genre == Entite.BATIMENT:
					if not _aller_vers(u, b):
						u.cible = 0
				else:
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
			if v.pv < v.pv_max and v.pv > 0 and v != u and v.abri == 0 and milieu(v.type) == 0 and absi(v.x - u.x) < md and absi(v.y - u.y) < md:
				var d := distance(u, v)
				if d < md:
					md = d
					mieux = v
	return mieux

func _abime_proche(u: Entite) -> Entite:
	## Pour les robots : bâtiments, chars, engins et navires. Le plus abîmé d'abord, à distance égale.
	var mieux: Entite = null
	var md := 11 * CASE
	for j in joueurs.size():
		if ennemis(u.joueur, j):
			continue
		for l in [unites[j], batiments[j]]:
			for v in l:
				if v.pv < v.pv_max and v.pv > 0 and v.fini and v != u and v.abri == 0 and absi(v.x - u.x) < 13 * CASE and absi(v.y - u.y) < 13 * CASE:
					if v.genre == Entite.UNITE and (milieu(v.type) != 0 or not (carac(v).get("gros", false) or v.type in ENGINS or v.type == "robot")):
						continue
					var d := distance(u, v)
					if d < md:
						md = d
						mieux = v
	return mieux

func _avion_proche(b: Entite, rayon: int) -> Entite:
	var mieux: Entite = null
	var md := rayon + 1
	for j in _adversaires[b.joueur]:
		for v in unites[j]:
			if v.type in AVIATION and v.pv > 0:
				var d := distance(b, v)
				if d < md:
					md = d
					mieux = v
	return mieux

# ---------------------------------------------------------------- missiles et piratage

func peut_tirer(j: int, b: Entite) -> bool:
	return b != null and b.joueur == j and b.genre == Entite.BATIMENT and b.fini and b.pv > 0 and b.panne <= tour and carac(b).has("pouvoir") \
		and ((b.charges > 0 and b.brouille <= tour) or (b.charges == 0 and b.recharge == 0 and peut_payer(j, carac(b)["tir"])))

func peut_charger(j: int, b: Entite) -> bool:
	## Mettre un missile de côté : on le paie tout de suite, il partira quand on voudra.
	return b != null and b.joueur == j and b.type == "silo" and b.fini and b.pv > 0 and b.panne <= tour and b.charges + b.a_charger < SOUTE_SILO

func electronique(e: Entite) -> bool:
	## Ce qu'une impulsion met à terre : tout ce qui porte une puce, donc presque toutes les machines à partir de l'âge numérique.
	if e.type in ["drone", "robot", "titan", "vaisseau", "foreur", "glacier", "araignee"]:
		return true
	return e.joueur >= 0 and joueurs[e.joueur]["age"] >= 8 and not e.type in BESTIAIRE \
		and (carac(e).get("famille", "") in ["engins", "montes", "aviation", "marine"] or e.type in ["charrette", "peche", "rover"])

func peut_brouiller(j: int, b: Entite) -> bool:
	return b != null and b.joueur == j and b.type == "serveur" and b.fini and b.pv > 0 and b.panne <= tour and b.recharge == 0 and peut_payer(j, carac(b)["iem"])

func _impulsion(j: int, b: Entite, p: Vector2i, gratuite := false) -> void:
	## Le centre de données grille un endroit de la carte : machines paralysées, tourelles et bâtiments électroniques en panne.
	if not gratuite and not peut_brouiller(j, b):
		return
	if not gratuite:
		_payer(j, carac(b)["iem"])
	b.recharge = RECHARGE_IEM if not gratuite else 220
	var ids := []
	for a in _adversaires[j]:
		for u in unites[a]:
			if u.pv <= 0 or u.abri != 0 or maxi(absi(u.x - p.x), absi(u.y - p.y)) > RAYON_IEM or not electronique(u):
				continue
			var puce: bool = u.type in ["drone", "robot"]
			u.brouille = tour + (CHOC_IEM * 3 / 2 if puce else (CHOC_IEM / 2 if carac(u).get("champion", false) or u.type == "titan" else CHOC_IEM))
			if puce:  # rien d'autre que de l'électronique : ils grillent en partie
				u.pv -= u.pv_max * 35 / 100
				u.vu_t = tour
				if u.pv <= 0:
					_morts = true
					joueurs[j]["bilan"]["tues"] += 1
			ids.append(u.id)
		if joueurs[a]["age"] >= 8:
			for v in batiments[a]:
				if v.type in ["tour", "serveur", "silo", "dome", "aerodrome", "centrale"] and v.fini and v.pv > 0 and maxi(absi(v.x - p.x), absi(v.y - p.y)) <= RAYON_IEM:
					v.panne = maxi(v.panne, tour + duree_panne(a, CHOC_IEM))
					ids.append(v.id)
	evenements.append({"t": "iem", "j": j, "x": p.x, "y": p.y, "ids": ids})

func piratable(j: int, v: Entite) -> bool:
	return v != null and v.genre == Entite.BATIMENT and v.fini and v.pv > 0 and ennemis(j, v.joueur) and not v.type in PASSIFS and not v.type in ["fusee", "champ"]

func duree_panne(j: int, base: int) -> int:
	## Le pare-feu de `j` n'empêche pas la panne, il l'écourte.
	return base * (100 - stats[j]["special"]["parefeu"]) / 100

func _tirer(j: int, b: Entite, p: Vector2i, v: Entite) -> void:
	if not peut_tirer(j, b):
		return
	if carac(b)["pouvoir"] == "missile":
		missiles.append([j, p.x, p.y, tour + VOL_MISSILE, b.x, b.y])
		evenements.append({"t": "missile", "j": j, "x": p.x, "y": p.y, "x0": b.x, "y0": b.y})
	elif not piratable(j, v):
		return
	else:
		var duree_ := duree_panne(v.joueur, PANNE)
		v.panne = maxi(v.panne, tour + duree_)
		if j == 0 and not mission.is_empty():
			mission["pirates"] = mission.get("pirates", 0) + 1
		evenements.append({"t": "pirate", "j": j, "cj": v.joueur, "x": v.x, "y": v.y, "type": v.type, "duree": duree_, "parefeu": stats[v.joueur]["special"]["parefeu"] > 0})
	if b.charges > 0:  # celui-ci était déjà payé
		b.charges -= 1
		b.brouille = tour + SALVE
		return
	_payer(j, carac(b)["tir"])
	b.recharge = carac(b)["attente"]

func _impacts() -> void:
	var restants := []
	for m in missiles:
		if tour < m[3]:
			restants.append(m)
			continue
		var gardien: Entite = null
		for j in _adversaires[m[0]]:
			for b in batiments[j]:
				if gardien == null and b.type == "dome" and b.fini and b.pv > 0 and b.recharge == 0 and b.panne <= tour and maxi(absi(b.x - m[1]), absi(b.y - m[2])) <= ABRI_DOME:
					gardien = b
		if gardien:
			gardien.recharge = RECHARGE_DOME
			evenements.append({"t": "intercepte", "j": m[0], "cj": gardien.joueur, "x": m[1], "y": m[2], "x0": gardien.x, "y0": gardien.y})
		else:
			_souffler(m[0], Vector2i(m[1], m[2]), SOUFFLE, 75 * (100 + stats[m[0]]["special"]["missile"]) / 100)
	missiles = restants

func _souffler(j: int, p: Vector2i, rayon: int, part: int) -> void:
	## Dégâts en pourcentage de la vie totale, moitié moindres au bord. Personne n'est épargné, pas même les siens.
	evenements.append({"t": "souffle", "x": p.x, "y": p.y, "r": rayon, "j": j})
	for l in unites + batiments:
		for e in l:
			if e.pv <= 0 or e.abri > 0:
				continue
			var d := maxi(0, _racine((e.x - p.x) * (e.x - p.x) + (e.y - p.y) * (e.y - p.y)) - (e.taille * CASE / 2 if e.genre == Entite.BATIMENT else 0))
			if d > rayon:
				continue
			var k := part * (2 * rayon - d) / (2 * rayon)
			if e.genre == Entite.BATIMENT:
				k = k * (45 if e.type in ["foyer", "fusee", "chateau"] else 80) / 100
			elif carac(e).get("champion", false):
				k /= 2
			e.pv -= e.pv_max / 100 * k
			e.vu_t = tour
			if e.pv <= 0:
				_morts = true
				Economie.piller(self, j, e)
				if j >= 0 and e.joueur >= 0 and ennemis(j, e.joueur):
					joueurs[j]["bilan"]["tues"] += 1

func _batiment_proche(u: Entite) -> Entite:
	var mieux: Entite = null
	var md: int = 9 * CASE
	for j in _adversaires[u.joueur]:
		for b in batiments[j]:
			if b.type != "champ" and not b.type in PASSIFS and absi(b.x - u.x) < 12 * CASE and absi(b.y - u.y) < 12 * CASE and b.pv > 0:
				var d := distance(u, b)
				if d < md:
					md = d
					mieux = b
	return mieux

func _animal(u: Entite) -> void:
	## Les gros font face, les petits détalent un instant puis se remettent à brouter.
	if u.type == "veilleur":
		Matiere.veiller(self, u)
	if u.type in Faune.PREDATEURS and mission.is_empty() and _chasser(u):
		return
	if u.cible != 0:
		var v: Entite = ents.get(u.cible)
		if carac(u)["attaque"] == 0:
			u.cible = 0
			if v:
				_fuir(u, v)
		else:
			var loin := maxi(absi(u.dest.x - u.x), absi(u.dest.y - u.y)) > (14 if v and v.joueur < 0 else 7) * CASE  # le loup suit sa proie plus loin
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

func _chasser(u: Entite) -> bool:
	## Un prédateur blessé décroche ; sinon il cherche une proie, ou un villageois à l'écart.
	if u.cible != 0:
		var v: Entite = ents.get(u.cible)
		if v and v.joueur >= 0 and u.pv < u.pv_max * 2 / 5:
			u.cible = 0
			u.recharge = 0
			u.ronde = tour + 600
			_fuir(u, v)
			return true
		return false
	if u.ronde == 0:
		u.ronde = tour + 200 + u.id % 400
	if (tour + u.id) % 10 != 0 or tour < u.ronde:
		return false
	var mieux: Entite = null
	if faune == 1 and tour > 1800 and u.type in Faune.DANGEREUX:
		var md := (6 if climat == 1 and Climat.obscurite(tour) >= 50 else 3) * CASE
		for j in joueurs.size():
			for v in unites[j]:
				if v.type == "villageois" and v.abri == 0 and v.pv > 0 and distance(u, v) < md and _isole(v, u):
					md = distance(u, v)
					mieux = v
	if mieux == null:
		var md := 8 * CASE
		for v in unites[NEUTRE]:
			if v.pv > 0 and v.type in (Faune.PETITES_PROIES if u.type == "goupil" else Faune.PETITES_PROIES + ["biche", "cerf", "castor", "raton", "renne", "chamois"]) and distance(u, v) < md:
				md = distance(u, v)
				mieux = v
	u.ronde = tour + (900 if mieux else 30)
	if mieux:
		u.cible = mieux.id
		u.chemin = PackedInt32Array()
	return false

func _isole(v: Entite, u: Entite) -> bool:
	## Ni maison, ni compagnon, ni déjà deux bêtes sur lui.
	for b in batiments[v.joueur]:
		if b.type != "champ" and distance(v, b) < 6 * CASE:
			return false
	for x in unites[v.joueur]:
		if x.id != v.id and x.abri == 0 and distance(v, x) < 3 * CASE:
			return false
	return unites[NEUTRE].filter(func(x): return x.id != u.id and x.cible == v.id).size() < 2

func _secourir(v: Entite, a: Entite) -> void:
	## Un villageois mordu se défend, et les guerriers au repos accourent.
	if v.type == "villageois" and v.etat != Entite.ATTAQUE and v.etat != Entite.MARCHE:
		_retenir(v)
		v.etat = Entite.ATTAQUE
		v.cible = a.id
		v.chemin = PackedInt32Array()
	for u in unites[v.joueur]:
		if u.etat == Entite.REPOS and u.cible == 0 and u.abri == 0 and est_militaire(u) and carac(u)["attaque"] > 0 and distance(u, a) < 8 * CASE and _peut_viser(u, a) and not u.type in PAISIBLES:
			u.etat = Entite.ATTAQUE
			u.cible = a.id
			u.chemin = PackedInt32Array()

func _a_lecart(p: Vector2i, cases: int) -> bool:
	## Personne ne peut voir cet endroit.
	for j in joueurs.size():
		for l in [unites[j], batiments[j]]:
			for e in l:
				if maxi(absi(e.x / CASE - p.x), absi(e.y / CASE - p.y)) < cases:
					return false
	return true

func _nature() -> void:
	## Toutes les 30 secondes : les espèces d'une époque passée s'en vont à l'écart des regards, d'autres arrivent.
	if tour % 300 != 0 or planete != "" or not mission.is_empty():
		return
	var viande := 0
	var nb := {}
	for u in unites[NEUTRE]:
		viande += carac(u)["viande"]
		nb[u.type] = nb.get(u.type, 0) + 1
	if faune_but == 0:
		faune_but = maxi(1, viande * 60 / 100)
	var age := 0
	for j in joueurs.size():
		if not joueurs[j]["elimine"]:
			age = maxi(age, joueurs[j]["age"])
	var ep := Faune.epoque(age)
	var partis := 0
	for u in unites[NEUTRE].duplicate():
		if partis < 5 and u.cible == 0 and not Faune.de_saison(u.type, ep) and _a_lecart(case_de(u), 13):
			unites[NEUTRE].erase(u)
			ents.erase(u.id)
			evenements.append({"t": "parti", "id": u.id})
			viande -= carac(u)["viande"]
			partis += 1
	# Les espèces nouvelles d'abord, puis de quoi remplacer ce qui a été chassé
	var manque := []
	var s := mini(n * n, 6400)
	for h in Faune.HARDES[ep]:
		var chef: String = Faune.GROUPES[h[0]][-1]
		var voulu: int = maxi(1, s / int(h[1])) * Faune.GROUPES[h[0]].size()
		if nb.get(chef, 0) == 0 or (viande < faune_but and nb.get(chef, 0) * 2 < voulu):
			manque.append([nb.get(chef, 0) * 100 / voulu, h[0]])
	if Faune.gros(ep, 0) != "" and nb.get(Faune.gros(ep, 0), 0) == 0 and viande < faune_but:
		manque.append([0, Faune.gros(ep, 0)])
	if manque.is_empty() or unites[NEUTRE].size() > 170:
		return
	manque.sort()
	manque = manque.filter(func(m): return m[0] == manque[0][0])
	var type: String = manque[rng.randi_range(0, manque.size() - 1)][1]
	for essai in 40:
		var p := Vector2i(rng.randi_range(1, n - 2), rng.randi_range(1, n - 2))
		if not type in Faune.RIVE:
			# Par un bord de la carte
			match rng.randi_range(0, 3):
				0: p.x = 1
				1: p.x = n - 2
				2: p.y = 1
				3: p.y = n - 2
		elif not _au_bord(p):
			continue
		if grille.is_point_solid(p) or not _a_lecart(p, 14):
			continue
		var but := p + (Vector2i(n / 2, n / 2) - p) * 8 / maxi(1, n / 2)
		var loin: bool = not type in Faune.RIVE and not grille.is_point_solid(but) and ile(but) == ile(p) and _a_lecart(but, 8)
		var places := _places(p, Faune.GROUPES[type].size())
		for i in places.size():
			var u := _creer_unite(Faune.GROUPES[type][i], NEUTRE, places[i])
			if loin:
				_tracer(u, but)
				u.dest = but * CASE + Vector2i(CASE / 2, CASE / 2)
		return

func _au_bord(p: Vector2i) -> bool:
	for x in range(-2, 3):
		for y in range(-2, 3):
			if eau.has(p + Vector2i(x, y)):
				return true
	return false

func _fuir(u: Entite, de: Entite) -> void:
	## Une course à l'opposé du chasseur, puis on souffle : on finit toujours par le rattraper.
	if u.recharge > 0:
		return
	u.recharge = 70
	var v := Vector2i(u.x - de.x, u.y - de.y)
	var m := maxi(1, maxi(absi(v.x), absi(v.y)))
	var d: int = Donnees.unites[u.type]["fuite"]
	for k in [d, d - 2]:
		var p: Vector2i = case_de(u) + v * int(k) / m + Vector2i(rng.randi_range(-1, 1), rng.randi_range(-1, 1))
		if dedans(p) and not grille.is_point_solid(p) and _tracer(u, p):
			u.dest = Vector2i(p.x * CASE + CASE / 2, p.y * CASE + CASE / 2)
			return

func _ennemi_proche(u: Entite, rayon: int, avec_batiments: bool) -> Entite:
	var mieux: Entite = null
	var md := rayon + 1
	var portee: int = carac(u).get("portee", 0)
	var mil := milieu(u.type)
	var ciel: bool = u.genre == Entite.BATIMENT or carac(u).get("ciel", false)
	if u.genre == Entite.BATIMENT or mil == 2:
		portee = 1 << 30  # une tour ou un avion tire partout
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
						if v.type == "ninja" and distance(u, v) > OMBRE and cache(v):
							continue
						if u.type == "araignee" and not electronique(v):
							continue
						# À distance égale, les guerriers passent avant les villageois
						var d := distance(u, v) + (1500 if v.type == "villageois" else 0)
						if d < md:
							var mv := milieu(v.type)
							if mv == 2 and not ciel:
								continue
							if mv != mil and (portee < 2000 or distance(u, v) > portee):
								continue  # sur l'eau quand on est à terre, ou l'inverse
							md = d
							mieux = v
	if mieux == null and avec_batiments and u.type != "araignee":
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
							if d < md and (mil != 1 or d <= portee):
								md = d
								mieux = b
	return mieux

func _combattre(u: Entite) -> void:
	var v: Entite = ents.get(u.cible)
	if v == null or v.pv <= 0 or v.abri > 0 or (v.joueur >= 0 and not ennemis(u.joueur, v.joueur)):
		u.cible = 0
		u.chemin = PackedInt32Array()
		if u.etat == Entite.ATTAQUE:
			if u.ancien > 0 and ents.has(u.ancien) and est_militaire(u):
				u.cible = u.ancien
				u.ancien = 0
				return
			u.etat = Entite.REPOS
			u.dest = Vector2i(u.x, u.y)
			if u.type == "villageois":
				u.metier = -1  # proie perdue : on retrouve du travail
		return
	var c := carac(u)
	if distance(u, v) <= c["portee"]:
		u.chemin = PackedInt32Array()
		if u.recharge == 0:
			u.recharge = c["cadence"]
			_frapper(u, v, c)
			if c.has("munitions"):
				u.tirs += 1
				if a_sec(u):
					evenements.append({"t": "a_sec", "j": u.joueur, "id": u.id})
		return
	if milieu(u.type) != 2 and not _meme_milieu(u, v) and u.genre == Entite.UNITE and (v.genre == Entite.UNITE or u.type in MARINE):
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
	if u.type == "sauteur" and u.pret <= tour and v.type in PASSIFS + ["foyer", "tour", "chateau"] and distance(u, v) < 8000:
		var d_ := Vector2i(v.x - u.x, v.y - u.y)
		var l_ := maxi(1, _racine(d_.x * d_.x + d_.y * d_.y))
		var but_ := (Vector2i(v.x, v.y) + (d_ * 1500 / l_ if v.type in PASSIFS else -d_ * 2000 / l_)).clamp(Vector2i.ZERO, Vector2i.ONE * (n * CASE - 1)) / CASE
		Espace.partir(self, u, _places(but_, 1)[0])
		return
	if u.chemin.is_empty() or (tour + u.id) % 8 == 0:
		var barre := false
		if v.genre == Entite.UNITE:
			barre = not _tracer(u, case_de(v))
		elif u.chemin.is_empty():
			barre = not _aller_vers(u, v)
		var m := _breche(u, Vector2i(v.x, v.y)) if barre and not v.type in PASSIFS and u.joueur >= 0 else null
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
	var lourd := Ponts.lourd(u)
	var mieux: Entite = null
	var md := 1 << 60
	for j in _adversaires[u.joueur]:
		for b in batiments[j]:
			if b.pv > 0 and (b.type in MURS or (lourd and b.type == "obstacle" and Pieges.barre(self, b))):
				var d := distance(u, b)
				if d < 16 * CASE:
					d = d * 2 + maxi(absi(b.x - but.x), absi(b.y - but.y))
					if d < md:
						md = d
						mieux = b
	return mieux

func _barrage(u: Entite) -> Entite:
	## Le pont trop bas qui arrête nos navires.
	if milieu(u.type) != 1 or carac(u)["portee"] <= 2000:
		return null
	var mieux: Entite = null
	var md := 14 * CASE
	for j in _adversaires[u.joueur]:
		for b in batiments[j]:
			if b.type == "pont" and b.pv > 0 and Ponts.bas(b) and distance(u, b) < md:
				md = distance(u, b)
				mieux = b
	return mieux

func _frapper(a: Entite, v: Entite, c: Dictionary) -> void:
	var force: int = c["attaque"]
	var bonus: Dictionary = c.get("bonus", {})
	if a.genre == Entite.BATIMENT:
		force = force * (100 + 15 * abrites(a)) / 100  # les abrités aident à tirer
	var cv := carac(v)
	force = force * (bonus.get("batiment", 100) if v.genre == Entite.BATIMENT else bonus.get(v.type, bonus.get(cv.get("classe", ""), 100))) / 100
	if cv.get("unique", false):
		force = force * bonus.get("unique", 100) / 100
	if c.get("furtif", false):
		if cache(a):
			force *= 2  # le premier coup part de l'ombre
		a.vu_t = tour
	if a.genre == Entite.BATIMENT and v.genre == Entite.UNITE:
		v.recharge += stats[a.joueur]["special"]["hiver"] if a.joueur >= 0 else 0
	if c.get("rage", false):
		force += force * (a.pv_max - a.pv) / a.pv_max  # jusqu'au double, au bord de la mort
	if a.faits > 0:
		force = force * (100 + Peuples.GRADE * Peuples.grade(a)) / 100
	var degats := maxi(1, force * (100 - cv.get("armure", 0)) / 100 * (100 - v.aplomb) / 100)
	var deja := v.pv <= 0
	if a.leurre > 0:
		degats = 0  # une image ne blesse personne
	elif v.leurre > 0:
		degats = v.pv
	elif not porteurs.is_empty():
		degats = Espace.proteger(self, a, v, degats)
	if c.has("paralyse") and a.leurre == 0 and v.genre == Entite.UNITE and electronique(v):
		v.brouille = maxi(v.brouille, tour + (c["paralyse"] / 2 if cv.get("champion", false) or v.type == "titan" else c["paralyse"]))
	v.pv -= degats
	if (c.get("champion", false) or c.get("talent", false)) and a.leurre == 0:
		_prouesse(a, v, c, degats)
	v.vu_t = tour
	v.assaillant = a.joueur
	evenements.append({"t": "tir" if c["portee"] > 2000 else "coup", "son": c.get("son", ["fronde", "arc", "arc", "arc", "fusil", "fusil", "mitraille", "mitraille", "mitraille", "laser"][mini(9, joueurs[maxi(0, a.joueur)]["age"])]), "de": a.id, "vers": v.id, "x": a.x, "y": a.y, "x2": v.x, "y2": v.y, "j": a.joueur, "cj": v.joueur})
	if a.joueur < 0 and v.joueur >= 0 and v.pv > 0 and v.genre == Entite.UNITE and mission.is_empty():
		_secourir(v, a)
	if v.pv > 0 and v.type == "villageois" and v.joueur >= 0 and prudent(v.joueur) and v.abri == 0 and not v.etat in Alerte.OCCUPES and v.etat != Entite.ATTAQUE and a.genre == Entite.UNITE:
		Alerte.fuir(self, v, a)  # frappé : plus question d'attendre
	if v.pv <= 0:
		if not deja:
			if v.leurre == 0:
				Economie.piller(self, a.joueur, v)
			if v.leurre == 0 and a.joueur >= 0 and v.joueur >= 0 and v.genre == Entite.UNITE:
				Peuples.honorer(self, a)
		_morts = true
		if a.joueur >= 0 and v.joueur >= 0 and v.leurre == 0:
			joueurs[a.joueur]["bilan"]["tues"] += 1
	elif v.genre == Entite.UNITE and v.cible == 0 and a.genre == Entite.UNITE:
		# On riposte, sauf si on a reçu l'ordre de se replier
		if v.joueur < 0 or (est_militaire(v) and not v.type in ["soin", "robot"] and v.etat != Entite.MARCHE and _peut_viser(v, a) and not v.type in ["belier", "foreur", "pretre", "tisseur", "transport", "ballon", "passeur"]):
			v.cible = a.id
			v.chemin = PackedInt32Array()

func _prouesse(a: Entite, v: Entite, c: Dictionary, degats: int) -> void:
	## Ce que la frappe d'un champion a de spécial : zone, éclair, étourdissement, vie volée.
	if c.has("vol_vie"):
		a.pv = mini(a.pv_max, a.pv + degats * c["vol_vie"] / 100)
	if c.has("etourdit") and v.genre == Entite.UNITE:
		v.recharge += c["etourdit"]
	var centre: Entite = a if c.get("autour", false) else v
	var rayon: int = c["portee"] if c.get("autour", false) else c.get("zone", 3500 if c.has("rebonds") else 0)
	if rayon == 0:
		return
	var proches := []
	for j in _adversaires[a.joueur]:
		for u in unites[j]:
			if u.id != v.id and u.pv > 0 and u.abri == 0 and _peut_viser(a, u):
				var d := distance(centre, u)
				if d <= rayon:
					proches.append([d, u.id])
	proches.sort()
	for p in proches.slice(0, c.get("rebonds", 12)):
		var u: Entite = ents[p[1]]
		u.pv -= maxi(1, c["attaque"] * (75 if c.has("rebonds") else 60) / 100 * (100 - carac(u).get("armure", 0)) / 100)
		u.vu_t = tour
		if c.has("etourdit"):
			u.recharge += c["etourdit"]
		evenements.append({"t": "eclair" if c.has("rebonds") else "zone", "x": centre.x, "y": centre.y, "x2": u.x, "y2": u.y, "de": a.id, "vers": u.id})
		if u.pv <= 0:
			_morts = true
			joueurs[a.joueur]["bilan"]["tues"] += 1

func cache(u: Entite) -> bool:
	## Un ninja qui n'a ni frappé ni été touché depuis quatre secondes se fond dans l'ombre.
	return u.genre == Entite.UNITE and carac(u).get("furtif", false) and (u.vu_t == 0 or tour - u.vu_t > 40)

func _champion(u: Entite) -> void:
	## Pouvoirs permanents, une fois par seconde.
	var c := carac(u)
	if c.has("regeneration") and u.pv < u.pv_max:
		u.pv = mini(u.pv_max, u.pv + u.pv_max * c["regeneration"] / 1000)
	if c.has("aura"):
		for l in unites:
			for v in l:
				if v.pv > 0 and v.pv < v.pv_max and v.abri == 0 and v.joueur >= 0 and not ennemis(u.joueur, v.joueur) and v.id != u.id and tour - v.soin_t >= 10 and distance(u, v) <= 3000:
					v.soin_t = tour
					v.pv = mini(v.pv_max, v.pv + v.pv_max * c["aura"] / 1000)
	if c.has("charme") and ((tour + u.id) / 10) % (c["charme"] / 10) == 0 and population(u.joueur) < plafond(u.joueur):
		var mieux: Entite = null
		var md := 5000
		for j in _adversaires[u.joueur]:
			for v in unites[j]:
				var d := distance(u, v)
				if d < md and convertible(u.joueur, v) and est_militaire(v) and not carac(v).get("gros", false):
					md = d
					mieux = v
		if mieux:
			_conversions.append([mieux.id, u.joueur])
			evenements.append({"t": "priere", "de": u.id, "vers": mieux.id, "j": u.joueur, "cj": mieux.joueur, "x": u.x, "y": u.y, "x2": mieux.x, "y2": mieux.y})

# ---------------------------------------------------------------- bâtiments

func _batiment(b: Entite) -> void:
	if b.pv > 0 and not b.fini and b.type == "plateforme":
		Economie.assembler(self, b)
	if not b.fini or b.pv <= 0:
		return
	var pret := b.recharge == 0
	if not pret:
		b.recharge -= 1
	if b.panne > tour:
		return  # piraté : ni tir, ni formation, ni recherche
	if b.type in ["derrick", "plateforme", "fonderie"]:
		Economie.produire(self, b)
		return
	if b.type == "silo" and b.recharge == 0 and b.a_charger > 0:
		b.a_charger -= 1
		b.charges += 1
		b.recharge = carac(b)["attente"]
		evenements.append({"t": "charge", "j": b.joueur, "n": b.charges})
	if b.type == "mine":
		Economie.forer(self, b)
		if not ents.has(b.id):
			return
	var c := carac(b)
	if c.get("antiaerien", false):
		if (tour + b.id) % c["cadence"] == 0:  # la recharge ne concerne que l'antimissile
			var v := _avion_proche(b, c["portee"])
			if v:
				_frapper(b, v, c)
	elif c.has("attaque"):
		if pret and (tour + b.id) % 3 == 0:
			var v := _ennemi_proche(b, c["portee"], false)
			if v:
				b.recharge = c["cadence"]
				_frapper(b, v, c)
	if b.type == "port" and tour % 10 == b.id % 10:
		for u in unites[b.joueur]:  # les navires se réparent à quai
			if u.type in MARINE and u.pv < u.pv_max and distance(u, b) < 2500:
				u.pv = mini(u.pv_max, u.pv + u.pv_max / 40)
	var j := b.joueur
	if not b.etudes.is_empty():
		# La recherche avance sans gêner la formation des unités
		b.etude_t += 1
		if b.etude_t >= duree(j, "@" + b.etudes[0]):
			var x: String = b.etudes.pop_front()
			b.etude_t = 0
			joueurs[j]["techs"].append(x)
			_recalculer(j)
			if x == "prospection":
				Economie.prospecter(self, j)
			evenements.append({"t": "tech", "j": j, "tech": x})
	if b.file.is_empty():
		return
	var type: String = b.file[0]
	if b.file_t >= duree(j, type) and type.begins_with("@"):
		b.file.pop_front()
		b.file_t = 0
		joueurs[j]["techs"].append(type.substr(1))
		_recalculer(j)
		evenements.append({"t": "tech", "j": j, "tech": type.substr(1)})
	elif b.file_t >= duree(j, type):
		if population(j) >= population_max(j):
			return
		b.file.pop_front()
		b.file_t = 0
		var vers := b.ralliement / CASE if b.ralliement.x >= 0 else Vector2i(b.cx + b.taille, b.cy + b.taille)
		var u := _creer_unite(type, j, case_libre_autour(b, vers, [grille, _mer, _ciel][milieu(type)]))
		joueurs[j]["bilan"]["formes"] += 1
		evenements.append({"t": "champion" if Donnees.unites[type].get("champion", false) else "forme", "j": j, "type": type, "x": u.x, "y": u.y})
		if b.ralliement.x >= 0 and not type in CIVILS and (milieu(type) != 0 or ile(case_de(u)) == ile(b.ralliement / CASE)):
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
		"gagnant": gagnant, "inaccessibles": inaccessibles.duplicate(), "mission": mission.duplicate(true), "planete": planete, "apres": apres, "relief": relief, "climat": climat, "faune": faune, "faune_but": faune_but, "proches": _proches.duplicate(true), "commandes": _commandes.duplicate(true), "missiles": missiles.duplicate(true), "glaces": glaces.duplicate(), "puits": puits.duplicate(true), "portails": portails.duplicate(true), "connu": connu.compress(FileAccess.COMPRESSION_DEFLATE) if connu.size() else connu}

static func charger(d: Dictionary) -> Simulation:
	if d.get("version", 0) != VERSION:
		return null
	var s := Simulation.new()
	d = d.duplicate(true)
	Mission.moderniser(d["mission"])
	for k in ["tour", "n", "pop_max", "departs", "graine", "joueurs", "eau", "prochain_id", "gagnant", "inaccessibles", "mission", "planete", "relief"]:
		s.set(k, d[k])
	s.apres = d.get("apres", false)
	s.climat = d.get("climat", 0)
	s.faune = d.get("faune", 0)
	s.faune_but = d.get("faune_but", 0)
	s._maj_climat()
	s.rng.seed = s.graine
	s.rng.state = d["rng"]
	s._preparer(s.joueurs.size())
	s._proches = d["proches"]
	s.missiles = d.get("missiles", [])
	s._commandes = d["commandes"]
	s.puits = d.get("puits", [])
	s.portails = d.get("portails", [])
	s.glaces = d.get("glaces", {})
	if d.get("connu", PackedByteArray()).size() > 0:
		s.connu = d["connu"].decompress(s.n * s.n, FileAccess.COMPRESSION_DEFLATE)
	s.oublie = not d.has("connu")
	for p in s.glaces:
		Espace.figer(s, p)
	for j in s.joueurs.size():
		s.stats.append(s._calculer(j))
	for x in d["ents"]:
		var e := Entite.depuis(x)
		s.ents[e.id] = e
		if (e.genre == Entite.GISEMENT and e.type != "flottant") or (e.genre == Entite.BATIMENT and not Donnees.batiments[e.type].get("traversable", false)):
			s._bloquer(e, true)
	var listes := s.unites + s.batiments + [s.gisements]
	for i in listes.size():
		for id in d["ordre"][i]:
			listes[i].append(s.ents[id])
	for l in s.batiments:
		for b in l:
			if b.type == "pont":
				s.ponts[Vector2i(b.cx, b.cy)] = b
	for p in s.ponts:
		Ponts.poser(s, p)
	Ponts.relier(s)
	for l in s.batiments:
		for b in l:
			if b.type in Pieges.TYPES:
				s.pieges[Vector2i(b.cx, b.cy)] = b
				Pieges.poser(s, b)
	s._apres_joueurs()
	for i in s.bots.size():
		s.bots[i].memoire.merge(d["bots"][i], true)
	return s

func controle() -> int:
	## Empreinte rapide, échangée pendant les parties en réseau.
	var h := tour * 31 + prochain_id
	for l in unites + batiments:
		for e in l:
			h = (h * 33 + e.x * 7 + e.y * 13 + e.pv + e.id) & 0x7fffffffffff
	for j in joueurs:
		for x in j["stock"]:
			h = (h * 33 + x) & 0x7fffffffffff
	return h

func empreinte() -> int:
	## Résumé de la partie : deux appareils synchronisés ont la même.
	return hash(var_to_str(sauver()))
