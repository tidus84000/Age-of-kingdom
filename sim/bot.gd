class_name Bot
extends RefCounted
## Adversaire artificiel. Il a les mêmes règles et les mêmes coûts que le joueur,
## et ne connaît que ce que ses unités ont vu. Un bot plus fort réfléchit plus
## vite et joue mieux : il ne reçoit jamais de ressources gratuites.

const REGLAGES := [
	{},
	{"nom": "Débutant",  "techs": 0, "cadence": 60, "villageois": 10, "camps": 1, "vague": 5,  "debut": 6600, "contre": 0,  "evolue": 4800, "tours": 0, "repli": 0,  "chasse": 0,  "armee": 8,  "groupe": false},
	{"nom": "Facile",    "techs": 3, "cadence": 45, "villageois": 14, "camps": 1, "vague": 7,  "debut": 6000, "contre": 0,  "evolue": 3300, "tours": 0, "repli": 0,  "chasse": 0,  "armee": 13, "groupe": false},
	{"nom": "Normal",    "techs": 9, "cadence": 32, "villageois": 20, "camps": 1, "vague": 9,  "debut": 5400, "contre": 30, "evolue": 2400, "tours": 1, "repli": 0,  "chasse": 0,  "armee": 25, "groupe": false},
	{"nom": "Difficile", "techs": 24, "cadence": 20, "villageois": 28, "camps": 2, "vague": 12, "debut": 4800, "contre": 45, "evolue": 1800, "tours": 2, "repli": 25, "chasse": 10, "armee": 45, "groupe": true},
	{"nom": "Expert",    "techs": 99, "cadence": 7,  "villageois": 34, "camps": 2, "vague": 13, "debut": 4500, "contre": 65, "evolue": 1300, "tours": 3, "repli": 30, "chasse": 0,  "armee": 66, "groupe": true},
]
# Le caractère d'un bot. En pourcentage des réglages du niveau, sauf « + » : à ajouter.
const STYLES := {
	"equilibre": {"nom": "Équilibré", "texte": "Un peu de tout"},
	"agressif": {"nom": "Agressif", "texte": "Attaque tôt et souvent", "debut": 68, "vague": 85, "evolue": 130, "armee": 100, "villageois": 90, "techs": 60, "tours+": -1, "camps+": 1, "contre": 80, "choix": ["melee", "melee", "tir", "lance"], "monte": 2},
	"batisseur": {"nom": "Bâtisseur", "texte": "Se fortifie, puis frappe fort", "debut": 125, "vague": 130, "evolue": 105, "villageois": 110, "tours+": 3, "choix": ["lance", "tir", "tir", "melee"], "siege": 2},
	"savant": {"nom": "Savant", "texte": "Court après les âges et les découvertes", "debut": 110, "vague": 105, "evolue": 80, "armee": 105, "villageois": 105, "techs": 200, "choix": ["tir", "tir", "lance", "melee"]},
	"peuple": {"nom": "Selon le peuple", "texte": "Chaque rival joue comme son peuple"},
}
# Avec le style « peuple », chacun joue à sa manière.
const PEUPLES := {
	"europe": {"texte": "se fortifie, puis assiège", "vague": 104, "tours+": 1, "choix": ["lance", "tir", "melee"], "siege": 2},
	"etats_unis": {"texte": "s'étend vite et frappe à cheval", "debut": 100, "monte": 2, "choix": ["tir", "melee", "tir", "lance"]},
	"russie": {"texte": "use l'adversaire, puis le noie sous l'artillerie", "vague": 104, "armee": 110, "siege": 2, "choix": ["melee", "tir", "lance"]},
	"chine": {"texte": "attaque en nombre, sans relâche", "debut": 98, "vague": 106, "armee": 106, "choix": ["melee", "lance", "tir", "melee"]},
	"inde": {"texte": "s'enrichit d'abord, puis envoie une armée moderne", "debut": 104, "villageois": 108, "techs": 120, "evolue": 95, "choix": ["tir", "lance", "melee"]},
	"japon": {"texte": "frappe rarement, avec une troupe choisie", "debut": 102, "vague": 110, "techs": 130, "choix": ["melee", "tir", "melee", "lance"]},
}
const LIGNES := ["melee", "lance", "tir", "monte", "siege"]
const CONTRE := {"melee": "lance", "lance": "tir", "tir": "monte", "monte": "lance", "siege": "monte"}

var j := 0
var r: Dictionary
var memoire := {"vus": {}, "ennemis": {"melee": 0, "lance": 0, "tir": 0, "monte": 0, "siege": 0, "soin": 0}, "cible": -1, "age_t": 0, "assaut": false, "vague": 0, "effectif": 0, "ronde": 0, "attente": 0, "inv": 0, "inv_t": 0, "tech_t": 0, "frappe": 0, "pont_t": 0, "mine_t": 0, "piege_t": 0, "cap": Vector2i(-1, -1)}
var style: Dictionary

func _init(joueur: int, niveau: int, caractere := "equilibre", civ := "") -> void:
	j = joueur
	r = REGLAGES[niveau].duplicate()
	style = PEUPLES.get(civ, {}) if caractere == "peuple" else STYLES.get(caractere, STYLES["equilibre"])
	for k in ["debut", "vague", "evolue", "armee", "villageois", "techs", "contre"]:
		r[k] = r[k] * style.get(k, 100) / 100
	for k in ["tours", "camps"]:
		r[k] = maxi(0, r[k] + (style.get(k + "+", 0) if niveau >= 2 else 0))

func reflechir(s: Simulation) -> void:
	if (s.tour + j * 3) % r["cadence"] != 0:
		return
	_observer(s)
	_economie(s)
	_armee(s)
	_reconnaitre(s)
	if s.age_vecu(j) >= 7 and r["cadence"] < 40:
		_frapper_loin(s)
	if s.port_possible():
		_marine(s)

func _reconnaitre(s: Simulation) -> void:
	## Comme un joueur, il doit sortir du brouillard les alentours de chez lui avant d'y récolter.
	if s.tour < memoire.get("eclaire_t", 0) or s.batiments[j].is_empty():
		return
	memoire["eclaire_t"] = s.tour + 60
	var qui: Entite = s.ents.get(memoire.get("eclaireur", 0))
	if qui and qui.pv > 0 and qui.abri == 0 and qui.etat != Entite.REPOS and memoire.get("eclaire_fin", 0) > s.tour:
		return  # en route
	var d: Vector2i = s.departs[j] + Vector2i(1, 1)
	var chez: int = s._sols.get(s._places(d, 1, s.grille)[0], 0)
	var but := Vector2i(-1, -1)
	for r in [9, 13, 17, 21, 25]:
		for k in 16:
			var p := d + Vector2i(r * COS[k] / 100, r * COS[(k + 12) % 16] / 100)
			if but.x < 0 and s.dedans(p) and not s.connait(j, p.x, p.y) and s._sols.get(p, -1) == chez and not s.grille.is_point_solid(p) and not memoire.get("vains", {}).has(p):
				but = p
	if but.x < 0:
		memoire["eclaire_t"] = s.tour + 600
		return
	if qui == null or qui.pv <= 0 or qui.abri > 0 or qui.joueur != j:
		qui = null
		for u in s.unites[j]:
			if s.est_militaire(u) and u.abri == 0 and u.etat == Entite.REPOS and Simulation.milieu(u.type) == 0 and (qui == null or u.type == "monte"):
				qui = u
		if qui == null:  # pas encore de soldat : un villageois y va
			for u in s.unites[j]:
				if u.type == "villageois" and u.abri == 0 and u.charge == 0 and not u.etat in [Entite.CONSTRUIT, Entite.VERS_CHANTIER]:
					qui = u
	if qui == null:
		return
	if not memoire.has("vains"):
		memoire["vains"] = {}
	memoire["vains"][but] = true  # jamais deux fois la même case
	memoire["eclaireur"] = qui.id
	memoire["eclaire_fin"] = s.tour + 300
	_ordre(s, {"t": "aller", "ids": [qui.id], "x": but.x * 1000 + 500, "y": but.y * 1000 + 500})

const COS := [100, 92, 71, 38, 0, -38, -71, -92, -100, -92, -71, -38, 0, 38, 71, 92]

func _observer(s: Simulation) -> void:
	## Retient les bâtiments vus et la composition des armées adverses visibles.
	var yeux := {}
	for l in [s.unites[j], s.batiments[j]]:
		for u in l:
			yeux[Vector2i(u.x / 4000, u.y / 4000)] = true
	var vois := func(x: int, y: int) -> bool:
		var p := Vector2i(x / 4000, y / 4000)
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				if yeux.has(p + Vector2i(dx, dy)):
					return true
		return false
	for id in memoire["vus"].keys():
		if not s.ents.has(id):
			memoire["vus"].erase(id)
	var n := {"melee": 0, "lance": 0, "tir": 0, "monte": 0, "siege": 0, "soin": 0}
	var total := 0
	for e in s.adversaires(j):
		for b in s.batiments[e]:
			if not b.type in Simulation.PASSIFS and not memoire["vus"].has(b.id) and vois.call(b.x, b.y):
				memoire["vus"][b.id] = true
		for u in s.unites[e]:
			var genre: String = Donnees.unites[u.type].get("classe", u.type)
			if n.has(genre) and vois.call(u.x, u.y):
				n[genre] += 1
				total += 1
	if total >= 2:
		memoire["ennemis"] = n
	# L'adversaire à attaquer : le plus proche encore en vie, ou parfois un autre
	var c: int = memoire["cible"]
	if c < 0 or s.joueurs[c]["elimine"]:
		var choix := []
		for e in s.adversaires(j):
			if not s.joueurs[e]["elimine"]:
				var v: Vector2i = s.departs[e] - s.departs[j]
				choix.append([v.x * v.x + v.y * v.y, e])
		choix.sort()
		if not choix.is_empty():
			memoire["cible"] = choix[s.rng.randi_range(0, mini(1, choix.size() - 1))][1]
			memoire["ronde"] = 0

func _ordre(s: Simulation, c: Dictionary) -> void:
	c["j"] = j
	s.commander(c)

# ---------------------------------------------------------------- économie

func _economie(s: Simulation) -> void:
	var vill := s.nombre(j, "villageois")
	var pop := s.population(j) + s.en_file(j)
	var pmax := s.population_max(j)
	var foyer: Entite = null
	var chantiers := {}
	for b in s.batiments[j]:
		if b.type == "foyer" and b.fini and foyer == null:
			foyer = b
		if not b.fini:
			chantiers[b.type] = chantiers.get(b.type, 0) + 1
	if foyer == null:
		return
	var stock: Array = s.joueurs[j]["stock"]
	var marins := s.nombre(j, "charrette") + s.nombre(j, "rover") + s.nombre(j, "marchand") + s.nombre(j, "peche") + s.nombre(j, "navire") + s.nombre(j, "bombarde") + s.nombre(j, "transport")
	var guerriers := s.population(j) - vill - marins
	var age: int = s.age_vecu(j)

	_priorites(s, vill, stock, age)

	if foyer.file.size() < (2 if r["cadence"] > 30 else 1) and vill + foyer.file.size() < r["villageois"]:
		_ordre(s, {"t": "former", "type": "villageois"})

	var marge := 3 if r["cadence"] > 20 else 5
	if pop + marge >= pmax and s.nombre(j, "hutte") < s.limite(j, "hutte") and chantiers.get("hutte", 0) < (1 if pop < 30 else 2):
		if _batir(s, "hutte", foyer, 5):
			return
	var camps := s.nombre(j, "camp")
	var camps_voulus: int = 0 if vill < 8 else (1 if vill < 16 else (mini(2, r["camps"]) if vill < 22 else r["camps"]))
	if camps < camps_voulus:
		if _batir(s, "camp", foyer, 6) or camps == 0:
			return
	# Réparations, quand tout est calme
	if s.peut_reparer(j) and s.tour % 200 < r["cadence"] and _menace(s, foyer) == null:
		_ordre(s, {"t": "tout_reparer"})
	# Nourriture : des champs avant que les baies ne manquent
	var reste := 0
	for g in s.gisements:
		if Simulation._metier_de(g) == 0 and s.distance(g, foyer) < 11000 and s.inaccessibles.get(g.id, 0) <= s.tour and s.connait(j, g.cx, g.cy):
			reste += g.quantite / 1000
	var champs := s.nombre(j, "champ")
	var besoin: int = clampi((vill * 45 / 100 + 1) / s.stats[j]["champ"]["places"], 0, 8)
	if reste < 500 and champs < besoin and chantiers.get("champ", 0) == 0:
		if _batir(s, "champ", foyer, 4):
			return
	# Quelques moutons, une fois les champs en place
	if s.age_vecu(j) >= 1 and champs >= 2 and s.joueurs[j]["niveau"] >= 3 and s.nombre(j, "enclos") < 2 and chantiers.get("enclos", 0) == 0:
		if _batir(s, "enclos", foyer, 5):
			return
	# Un dépôt près des récoltes lointaines
	if chantiers.get("depot", 0) == 0 and vill >= 7:
		for u in s.unites[j]:
			if u.etat == Entite.RECOLTE and u.metier > 0:
				var d := s.depot_proche(j, u)
				if d and s.distance(u, d) > 4500:
					if _batir(s, "depot", u, 1):
						return
					break
	if age >= 1 and guerriers >= 4 and s.nombre(j, "atelier") < style.get("monte", 1) - 1 + (1 if age < 6 or r["cadence"] > 20 else 2) and vill >= 9 and r["cadence"] < 60:
		if _batir(s, "atelier", foyer, 6):
			return
	if age >= 2 and s.nombre(j, "marche") < (1 if r["cadence"] > 20 else 2) and vill >= 10:
		if _batir(s, "marche", foyer, 6):
			return
	for x in ["fusee", "portail"]:
		if s.joueurs[j]["age"] >= s.stats[j][x]["age"] and s.debloque(j, x) and s.nombre(j, x) == 0 and guerriers >= r["vague"] and r["cadence"] < 40:
			if _batir(s, x, foyer, 7):
				return
	for x in ["station", "terraformeur"]:
		if age > 9 and s.debloque(j, x) and s.nombre(j, x) < (2 if r["cadence"] < 25 else 1) and _batir(s, x, foyer, 6):
			return
	if s.nombre(j, "tour") < r["tours"] + age / 3 and guerriers >= 5:
		if _batir(s, "tour", foyer, 5):
			return
	if age >= 2 and guerriers >= 8 and vill >= 14 and r["cadence"] < 40 and s.nombre(j, "chateau") < 1 and stock[2] >= 650 and s.joueurs[j]["evolution"] == 0:
		if _batir(s, "chateau", foyer, 6):
			return
	if age >= 3 and vill >= 14 and guerriers >= 6 and r["techs"] > 3 and s.nombre(j, "universite") == 0:
		if _batir(s, "universite", foyer, 6):
			return
	if age >= 2 and vill >= 14 and guerriers >= 10 and r["cadence"] < 40 and s.nombre(j, "eglise") == 0:
		if _batir(s, "eglise", foyer, 6):
			return
	if age >= 5 and vill >= 15 and guerriers >= 10 and r["cadence"] < 40 and s.nombre(j, "aerodrome") == 0:
		if _batir(s, "aerodrome", foyer, 7):
			return
	# Âges atomique et numérique
	if age >= 7 and vill >= 14 and guerriers >= 8 and r["cadence"] < 60:
		if s.nombre(j, "centrale") < (2 if r["cadence"] < 25 else 1) and _batir(s, "centrale", foyer, 8):
			return
		if r["cadence"] < 40 and age >= 8 and s.nombre(j, "serveur") == 0 and _batir(s, "serveur", foyer, 6):
			return
		if r["cadence"] < 40 and age >= 8 and s.nombre(j, "dome") < (2 if style.has("tours+") and style["tours+"] > 0 else 1) and _batir(s, "dome", foyer, 4):
			return
		if r["cadence"] < 40 and guerriers >= 12 and s.nombre(j, "silo") == 0 and _batir(s, "silo", foyer, 7):
			return
	if _exploiter(s, foyer, vill, chantiers):
		return
	_pieger(s, foyer, guerriers)
	var danger := _menace(s, foyer) != null
	# Évolution : on économise dès que l'heure approche
	if s.peut_evoluer(j) and s.joueurs[j]["evolution"] == 0 and s.tour - memoire["age_t"] > (r["evolue"] if not s.colonie_en_cours(j) else mini(r["evolue"], 900)):
		var prix: Dictionary = s.suivant(j)["cout"]
		if s.peut_payer(j, prix):
			memoire["age_t"] = s.tour
			_ordre(s, {"t": "evoluer", "voie": "a" if (s.graine + age + j) % 2 == 0 else "b"})
			return
		_echanger(s, prix)
		if guerriers >= 5 + mini(age, 6) and not danger:
			return
	if not danger and _rechercher(s, vill, guerriers):
		return
	# Les bons joueurs font grandir leur économie avant leur armée
	if r["groupe"] and not danger and foyer.file.is_empty() and vill < r["villageois"] and guerriers >= maxi(vill / 3, s.tour / 210):
		return
	if guerriers + s.en_file(j) - foyer.file.size() < r["armee"]:
		# Jamais de longue file : ce serait bloquer des ressources pour rien
		for b in s.batiments[j]:
			if b.type == "eglise" and b.fini and b.file.is_empty() and s.nombre(j, "pretre") + s.nombre(j, "tisseur") < 1 + guerriers / 14:
				_ordre(s, {"t": "former", "type": "tisseur" if s.debloque(j, "tisseur") else "pretre", "batiments": [b.id]})
			elif b.type == "aerodrome" and b.fini and b.file.is_empty():
				if s.debloque(j, "vaisseau") and s.nombre(j, "vaisseau") == 0 and s.peut_payer(j, s.cout(j, "vaisseau")):
					_ordre(s, {"t": "former", "type": "vaisseau", "batiments": [b.id]})
					continue
				var avions := s.nombre(j, "chasseur") + s.nombre(j, "bombardier") + s.nombre(j, "helico")
				if avions < r["armee"] / 7:
					_ordre(s, {"t": "former", "type": "bombardier" if avions % 3 == 0 or not s.debloque(j, "chasseur") else ("helico" if avions % 3 == 1 and s.debloque(j, "helico") else "chasseur"), "batiments": [b.id]})
			elif b.type == "atelier" and b.fini and b.file.is_empty() and s.debloque(j, "rover") and s.nombre(j, "rover") < 3 and s.nombre(j, "villageois") >= 10:
				_ordre(s, {"t": "former", "type": "rover", "batiments": [b.id]})
			elif b.type == "serveur" and b.fini and b.file.is_empty() and s.debloque(j, "mirage") and s.nombre(j, "mirage") < 1 + guerriers / 20:
				_ordre(s, {"t": "former", "type": "mirage", "batiments": [b.id]})
			elif b.type == "serveur" and b.fini and b.file.is_empty() and s.debloque(j, "robot") and s.nombre(j, "robot") < 2:
				_ordre(s, {"t": "former", "type": "robot", "batiments": [b.id]})
			elif b.type == "serveur" and b.fini and b.file.is_empty() and s.debloque(j, "drone") and s.nombre(j, "drone") < r["armee"] / 9:
				_ordre(s, {"t": "former", "type": "drone", "batiments": [b.id]})
			elif b.type == "chateau" and b.fini and b.file.is_empty() and r["groupe"] and s.debloque(j, s.champion_de(j)) and not s.champion_pris(j, s.champion_de(j)) and s.peut_payer(j, s.cout(j, s.champion_de(j))):
				_ordre(s, {"t": "former", "type": s.champion_de(j), "batiments": [b.id]})
			elif b.type == "chateau" and b.fini and b.file.is_empty():
				var choix: Array = s.uniques_de(j).filter(func(x): return s.debloque(j, x))
				choix.sort_custom(func(a, c): return s.nombre(j, a) < s.nombre(j, c) or (s.nombre(j, a) == s.nombre(j, c) and a < c))
				if not choix.is_empty():
					_ordre(s, {"t": "former", "type": choix[0], "batiments": [b.id]})
			if b.type in ["camp", "atelier"] and b.fini and (b.file.is_empty() or (b.file.size() < 2 and (danger or not r["groupe"]))):
				_ordre(s, {"t": "former", "type": _choisir(s, b.type), "batiments": [b.id]})

const TECHS := ["paniers", "silex", "jacheres", "haches", "pics", "hottes", "lames", "boucliers", "agronomie", "metallurgie", "viseurs", "armures", "tamis", "ferrures", "geologie", "etages",
	"medecine", "garde", "entrainement", "imprimerie", "balistique", "engrais", "filets", "calfatage", "routes", "ferveur", "chimie", "moteurs", "munitions", "blindages",
	"informatique", "charpenterie", "nanotech", "contrepoids", "caravanes", "compassion", "douves", "meurtrieres", "redemption", "banque", "milice", "vigie", "mortier_chaux", "fission", "tactique", "ogives", "parefeu", "essaim", "radar", "imprimante", "etais", "brouettes", "wagonnets", "foreuse", "tri_minerai", "galeries", "butin", "prospection", "voutes", "chevalerie", "ruee_or", "assemblage", "hiver", "oural", "muraille", "eternelle", "wootz", "mousson", "bushido", "kaizen"]

func _rechercher(s: Simulation, vill: int, guerriers: int) -> bool:
	## Une amélioration à la fois, quand l'économie tourne ; les meilleurs bots en font bien plus.
	if s.joueurs[j]["techs"].size() >= r["techs"] or vill < 10 or guerriers < 4 or s.tour < memoire["tech_t"]:
		return false
	for x in TECHS:
		var d: Dictionary = Donnees.technologies[x]
		if d["age"] > s.age_vecu(j) or d.get("civ", s.joueurs[j]["civ"]) != s.joueurs[j]["civ"] or x in s.joueurs[j]["techs"] or not s.sert(j, x):
			continue
		for b in s.batiments[j]:
			if b.type == d["batiment"] and b.fini and b.etudes.is_empty() and not s.en_recherche(j, x):
				if not s.peut_payer(j, s.prix(j, "@" + x)):
					break
				memoire["tech_t"] = s.tour + 500 / maxi(1, r["techs"] / 9)
				_ordre(s, {"t": "rechercher", "tech": x, "batiment": b.id})
				return true
	return false

func _choisir(s: Simulation, atelier: String) -> String:
	var age: int = s.age_vecu(j)
	if atelier == "atelier":
		var perceur := "foreur" if s.debloque(j, "foreur") else "belier"
		var engins := s.nombre(j, "siege") + s.nombre(j, "belier") + s.nombre(j, "foreur")
		if s.debloque(j, "glacier") and s.relief == "iles" and s.nombre(j, "glacier") < 2 and s.unites[j].size() > 16:
			return "glacier"
		if s.debloque(j, "araignee") and memoire["ennemis"]["monte"] + memoire["ennemis"]["siege"] > 2 and s.nombre(j, "araignee") < 1 + s.unites[j].size() / 25:
			return "araignee"
		if s.debloque(j, "siege") and engins < (1 + s.unites[j].size() / 14) * style.get("siege", 1):
			return perceur if s.debloque(j, perceur) and s.nombre(j, perceur) * 2 < s.nombre(j, "siege") else "siege"
		return "monte"
	if s.debloque(j, "soin") and s.nombre(j, "soin") < (s.unites[j].size() - s.nombre(j, "villageois")) / 10:
		return "soin"
	if s.debloque(j, "bouclier") and s.nombre(j, "bouclier") < (s.unites[j].size() - s.nombre(j, "villageois")) / 10:
		return "bouclier"
	if s.debloque(j, "sauteur") and s.nombre(j, "sauteur") < (s.unites[j].size() - s.nombre(j, "villageois")) / 5:
		return "sauteur"
	var n: Dictionary = memoire["ennemis"]
	if s.rng.randi_range(0, 99) < r["contre"]:
		var pire := "melee"
		for l in LIGNES:
			if n[l] > n[pire]:
				pire = l
		if n[pire] > 0 and CONTRE[pire] in ["melee", "lance", "tir"] and s.debloque(j, CONTRE[pire]):
			return CONTRE[pire]
	var gouts: Array = style.get("choix", ["melee", "lance", "tir"])
	var x: String = gouts[s.rng.randi_range(0, gouts.size() - 1)]
	return x if s.debloque(j, x) else ["lance", "tir"][s.rng.randi_range(0, 1)]

func _priorites(s: Simulation, vill: int, stock: Array, age: int) -> void:
	## Répartit les villageois selon ce qui va manquer pour la suite.
	var ordre: Array = Donnees.ressources["ordre"]
	# La pierre ne sert plus à évoluer après la Renaissance, mais centrales, silos et tours en demandent
	var besoin := [260, 340, 60 + 50 * age, 0, 0, 0]
	if s.peut_evoluer(j):
		for i in 6:
			besoin[i] += s.suivant(j)["cout"].get(ordre[i], 0)
	else:
		for i in 6:
			besoin[i] += s.cout(j, "fusee" if s.joueurs[j]["age"] == 9 else "portail").get(ordre[i], 0)
	for l in LIGNES:
		if s.debloque(j, l):
			for i in 6:
				besoin[i] += 3 * s.cout(j, l).get(ordre[i], 0)
	var poids := []
	for i in 6:
		poids.append(clampi(maxi(0, besoin[i] - stock[i]) / 60 + 1, 1, 20) if s.ressource_ouverte(j, i) else 0)
	if vill < 8:
		poids = [6, 4, 0, 0, 0, 0]
	else:
		poids[0] = maxi(poids[0], 4)
	# On ne change d'avis que si l'écart est net, pour éviter les va-et-vient
	var ecart := 0
	for i in 6:
		ecart += absi(poids[i] - s.joueurs[j]["poids"][i])
	if ecart >= 5:
		_ordre(s, {"t": "repartition", "poids": poids})

func _echanger(s: Simulation, prix: Dictionary) -> void:
	if s.nombre(j, "marche", true) == 0:
		return
	var ordre: Array = Donnees.ressources["ordre"]
	var stock: Array = s.joueurs[j]["stock"]
	var trop := -1
	var manque := -1
	for i in 6:
		if not s.ressource_ouverte(j, i):
			continue
		var d: int = stock[i] - prix.get(ordre[i], 0)
		if d > 350 and (trop < 0 or d > stock[trop] - prix.get(ordre[trop], 0)):
			trop = i
		if d < 0 and (manque < 0 or d < stock[manque] - prix.get(ordre[manque], 0)):
			manque = i
	if trop >= 0 and manque >= 0:
		_ordre(s, {"t": "echanger", "de": trop, "vers": manque})

func _batir(s: Simulation, type: String, pres: Entite, rmin: int) -> bool:
	## Essaie de poser un bâtiment ; vrai si commandé, ou si on doit économiser pour.
	if not s.debloque(j, type):
		return false
	if not s.peut_payer(j, s.cout(j, type)):
		return type in ["hutte", "camp"]
	var c := s.case_de(pres)
	var t: int = Donnees.batiments[type]["taille"]
	for d in range(rmin, 13):
		var options := []
		for x in range(-d, d + 1):
			for y in ([-d, d] if absi(x) != d else range(-d, d + 1)):
				options.append(Vector2i(c.x + x - t / 2, c.y + y - t / 2))
		var debut := s.rng.randi_range(0, options.size() - 1)
		for i in options.size():
			var p: Vector2i = options[(debut + i) % options.size()]
			if s.peut_placer(type, p.x, p.y, 1):
				_ordre(s, {"t": "construire", "type": type, "x": p.x, "y": p.y})
				return true
	return false

func _exploiter(s: Simulation, foyer: Entite, vill: int, chantiers: Dictionary) -> bool:
	## Mines, derricks, plateformes, fonderie et caravanes : un seul projet à la fois.
	if r["cadence"] >= 60 or vill < 11 or s.tour < memoire["mine_t"]:
		return false
	memoire["mine_t"] = s.tour + 150
	var age: int = s.age_vecu(j)
	var stock: Array = s.joueurs[j]["stock"]
	for x in [["derrick", 2, 5], ["plateforme", 1, 6], ["mine", 1 + mini(2, age / 2), 1]]:
		if age < x[2] or s.nombre(j, x[0]) >= mini(x[1], s.limite(j, x[0])) or chantiers.has(x[0]) or not s.peut_payer(j, s.cout(j, x[0])):
			continue
		if x[0] == "plateforme" and s.nombre(j, "port", true) == 0:
			continue
		var mieux := Vector2i(-1, -1)
		var md: int = (17 if x[0] != "plateforme" else 40) * 1000
		for g in s.gisements:
			if g.type in Economie.EXPLOITATIONS[x[0]] and s.connait(j, g.cx, g.cy) and s.ressource_ouverte(j, Simulation._metier_de(g)):
				# D'abord ce qui manque : le métal et l'or avant la pierre
				var d: int = s.distance(g, foyer) + (stock[Simulation._metier_de(g)] * 10 if x[0] == "mine" else 0)
				if d < md:
					for c in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
						if s.peut_placer(x[0], g.cx - c.x, g.cy - c.y, 0, j):
							md = d
							mieux = Vector2i(g.cx - c.x, g.cy - c.y)
							break
		if mieux.x >= 0:
			_ordre(s, {"t": "construire", "type": x[0], "x": mieux.x, "y": mieux.y})
			return true
	if age >= 2 and vill >= 14 and s.nombre(j, "fonderie") == 0 and stock[3] < 150 and stock[1] > 350 and stock[2] > 250:
		return _batir(s, "fonderie", foyer, 6)
	for b in s.batiments[j]:
		# Le four s'éteint dès que le métal ne manque plus
		if b.type == "fonderie" and b.fini and b.arret != (stock[3] > 500 or stock[1] < 200):
			_ordre(s, {"t": "arreter", "cible": b.id})
			return true
	if age >= 3 and s.joueurs[j]["evolution"] == 0:
		for t in Economie.RELAIS:
			if s.debloque(j, t) and s.nombre(j, t) + s.commandes_de(j, t) < 2 and s.peut_payer(j, s.cout(j, t)):
				var l := Economie.comptoirs(s, j, t)
				for a in l:
					for b in l:
						if a.joueur == j and Economie.trajet(s, a, b) >= Economie.ROUTE_MIN:
							_ordre(s, {"t": "former", "type": t, "batiments": [a.id]})
							return true
	return false

func _pieger(s: Simulation, foyer: Entite, guerriers: int) -> void:
	## De temps en temps, une courte ligne de pièges sur la route de l'adversaire.
	if r["cadence"] >= 40 or guerriers < 8 or s.tour < memoire["piege_t"] or memoire["cible"] < 0:
		return
	memoire["piege_t"] = s.tour + 900
	var type: String = ["piege", "obstacle"][s.rng.randi_range(0, 1)]
	if not s.debloque(j, type) or s.nombre(j, type) >= 9:
		return
	var c := s.case_de(foyer)
	var v: Vector2i = s.departs[memoire["cible"]] - c
	var m := maxi(1, maxi(absi(v.x), absi(v.y)))
	var o: Vector2i = c + v * 12 / m
	var w := Vector2i(0, 1) if absi(v.x) >= absi(v.y) else Vector2i(1, 0)
	_ordre(s, {"t": "pieger", "type": type, "cases": [o - w * 2, o, o + w * 2]})

func _frapper_loin(s: Simulation) -> void:
	## Missile sur le plus gros groupe de bâtiments connus ; piratage de ce qui gêne l'assaut.
	if s.tour < memoire["frappe"]:
		return
	for b in s.batiments[j]:
		if b.type == "serveur" and s.peut_brouiller(j, b):  # une impulsion quand les machines ennemies arrivent chez nous
			for e in s.batiments[j]:
				var nb := 0
				for a in s.adversaires(j):
					for u in s.unites[a]:
						nb += 1 if u.pv > 0 and u.abri == 0 and u.brouille <= s.tour and absi(u.x - e.x) < 5000 and absi(u.y - e.y) < 5000 and s.electronique(u) else 0
				if nb >= 4:
					memoire["frappe"] = s.tour + 60
					_ordre(s, {"t": "impulsion", "batiment": b.id, "x": e.x, "y": e.y})
					return
		if not b.type in ["silo", "serveur"] or not s.peut_tirer(j, b):
			continue
		var mieux: Entite = null
		var note := 0
		for id in memoire["vus"]:
			var v: Entite = s.ents.get(id)
			if v == null or not s.ennemis(j, v.joueur):
				continue
			var k := 0
			if b.type == "serveur":
				if s.piratable(j, v) and v.panne <= s.tour:
					k = {"dome": 9, "silo": 7, "tour": 6, "chateau": 6, "aerodrome": 4, "camp": 3, "atelier": 3}.get(v.type, 1)
					if not memoire["assaut"] and k < 7:
						k = 0
			elif v.type != "champ":
				for autre in memoire["vus"]:
					var w: Entite = s.ents.get(autre)
					if w and absi(w.x - v.x) < 4000 and absi(w.y - v.y) < 4000 and s.ennemis(j, w.joueur):
						k += 8 if w.type in ["fusee", "portail"] else (3 if w.type in ["foyer", "chateau", "silo", "centrale"] else 1)
				# On ne souffle pas ses propres troupes
				for u in s.unites[j]:
					if absi(u.x - v.x) < 5000 and absi(u.y - v.y) < 5000:
						k -= 2
			if k > note:
				note = k
				mieux = v
		if mieux and note >= 3:
			memoire["frappe"] = s.tour + 100
			_ordre(s, {"t": "tirer", "batiment": b.id, "x": mieux.x, "y": mieux.y, "cible": mieux.id})
			return
		if mieux == null and s.peut_charger(j, b) and b.a_charger == 0 and b.charges < 2 and s.peut_payer(j, s.carac(b)["tir"]):
			_ordre(s, {"t": "charger", "batiment": b.id})  # rien à viser : on prépare la suite

# ---------------------------------------------------------------- armée

func _armee(s: Simulation) -> void:
	var tous := []
	var libres := []
	var chasseurs := []
	var somme := Vector2i.ZERO
	for u in s.unites[j]:
		if s.est_militaire(u) and not u.type in Simulation.MARINE and not u.type in Simulation.PAISIBLES and u.abri == 0 and u.id != s.mission.get("vip", 0):
			tous.append(u.id)
			somme += Vector2i(u.x, u.y)
			var proie: Entite = s.ents.get(u.cible)
			if u.etat == Entite.REPOS and u.cible == 0:
				libres.append(u.id)
			elif u.etat == Entite.ATTAQUE and proie and proie.joueur < 0:
				chasseurs.append(u.id)
	if tous.is_empty():
		memoire["assaut"] = false
		return
	var centre := somme / tous.size()
	var foyer: Entite = null
	for b in s.batiments[j]:
		if b.type == "foyer":
			foyer = b
			break
	if foyer == null:
		return

	# Défense : priorité absolue
	var menace := _menace(s, foyer)
	if menace and not memoire["assaut"]:
		libres.append_array(chasseurs)  # on abandonne la chasse
		var but := Vector2i(menace.x, menace.y)
		if r["cadence"] <= 35:
			var intrus := 0
			for e in s.adversaires(j):
				for v in s.unites[e]:
					if s.est_militaire(v) and s.distance(v, foyer) < 18000:
						intrus += 1
			if s.distance(menace, foyer) > 5500 and tous.size() * 10 < intrus * 16:
				# On attend l'ennemi groupés, sous la protection du foyer
				var cote := but - Vector2i(foyer.x, foyer.y)
				var m := maxi(1, maxi(absi(cote.x), absi(cote.y)))
				but = Vector2i(foyer.x, foyer.y) + cote * 2600 / m
				libres = libres.filter(func(i): return maxi(absi(s.ents[i].x - but.x), absi(s.ents[i].y - but.y)) > 3000)
		if not libres.is_empty():
			_ordre(s, {"t": "assaut", "ids": libres, "x": but.x, "y": but.y})
		return

	if s.relief == "iles":
		if _ponts(s, foyer, libres, tous.size()):
			return
		# Une fois les îles reliées, on attaque à pied comme sur la terre ferme
		if not _relie(s, foyer) or memoire["inv"] != 0:
			_invasion(s, foyer, centre)
			return
	if memoire["assaut"]:
		if r["repli"] > 0 and tous.size() * 100 < memoire["effectif"] * r["repli"]:
			memoire["assaut"] = false
			_ordre(s, {"t": "aller", "ids": tous, "x": foyer.x + signi(s.n * 500 - foyer.x) * 3500, "y": foyer.y + signi(s.n * 500 - foyer.y) * 3500})
			return
		if tous.size() <= 1:
			memoire["assaut"] = false
			return
		# Le gros de la troupe avance ; les renforts attendent d'être assez nombreux
		var front := []
		var renforts := []
		for i in libres:
			if s.distance(s.ents[i], foyer) > 11000:
				front.append(i)
			else:
				renforts.append(i)
		if memoire["attente"] > s.tour and front.size() * 100 < tous.size() * 70:
			return
		if not front.is_empty():
			memoire["attente"] = 0
			var but := _objectif(s, centre)
			_ordre(s, {"t": "assaut", "ids": front, "x": but.x, "y": but.y})
		if renforts.size() >= maxi(3, r["vague"] / 2):
			var but := _objectif(s, centre)
			_ordre(s, {"t": "assaut", "ids": renforts, "x": but.x, "y": but.y})
		elif renforts.size() >= tous.size():
			memoire["assaut"] = false
		return

	var seuil: int = mini(r["vague"] + memoire["vague"] * 2, r["armee"])
	if s.tour >= r["debut"] and tous.size() >= seuil:
		memoire["assaut"] = true
		memoire["vague"] += 1
		memoire["effectif"] = tous.size()
		var but := _objectif(s, centre)
		if r["groupe"]:
			# On se rassemble à mi-chemin pour frapper tous ensemble
			but = (but + Vector2i(foyer.x, foyer.y)) / 2
			memoire["attente"] = s.tour + 260
		_ordre(s, {"t": "assaut", "ids": tous, "x": but.x, "y": but.y})
		return

	# Chasse au mammouth en attendant
	if r["chasse"] > 0 and libres.size() >= r["chasse"]:
		var proie: Entite = null
		var md := 17000
		for m in s.unites[-1]:
			if not m.type in ["mammouth", "bison", "rhinolaineux", "aurochs"]:
				continue
			var d := s.distance(m, foyer)
			if d < md:
				md = d
				proie = m
		if proie:
			_ordre(s, {"t": "attaquer", "ids": libres, "cible": proie.id})

func _relie(s: Simulation, foyer: Entite) -> bool:
	var c: int = memoire["cible"]
	return c >= 0 and s.ile(s.departs[c] - Vector2i.ONE) == s.ile(Vector2i(foyer.cx - 1, foyer.cy - 1))

func _ponts(s: Simulation, foyer: Entite, libres: Array, force: int) -> bool:
	## Couper le pont de l'adversaire quand on est le plus faible, sinon bâtir le sien, île après île.
	if r["cadence"] >= 60:
		return false
	var chez := s.ile(Vector2i(foyer.cx - 1, foyer.cy - 1))
	if force < r["vague"] and libres.size() >= 3:
		var mieux: Entite = null
		var md := 22000
		for e in s.adversaires(j):
			for b in s.batiments[e]:
				if b.type == "pont" and s.distance(foyer, b) < md and (not b.fini or s.ile(Vector2i(b.cx, b.cy)) == chez):
					md = s.distance(foyer, b)
					mieux = b
		if mieux:
			_ordre(s, {"t": "attaquer", "ids": libres, "cible": mieux.id})
			return true
	var c: int = memoire["cible"]
	if c < 0 or s.tour < memoire["pont_t"] or s.tour < r["debut"] / 2 or _relie(s, foyer) or s.batiments[j].any(func(b): return b.type == "pont" and not b.fini):
		return false
	memoire["pont_t"] = s.tour + 150
	memoire["cap"] = Vector2i(-1, -1)
	var but: Vector2i = s.departs[c]
	var ici := 1 << 40
	for i in s.n:  # d'où l'on part : le point de nos terres le plus proche du but
		for k in s.n:
			if s.ile(Vector2i(i, k)) == chez:
				ici = mini(ici, (Vector2i(i, k) - but).length_squared())
	var mieux := []
	var mn := 1 << 40
	for x in Ponts.possibles(s, j, chez):
		var d: int = (x[3] - but).length_squared()
		if s.ile(x[3]) == s.ile(but - Vector2i.ONE):
			d = 0  # droit chez lui
		elif d >= ici:
			continue
		d = d * 4 + x[2] * x[2] * 3
		if d < mn:
			mn = d
			mieux = x
	if mieux.is_empty():
		return false
	if Ponts.visitee(s, j, mieux[3]):
		var prix := Ponts.prix(s, j, mieux[2], false)
		if s.peut_payer(j, prix):
			_ordre(s, {"t": "ponter", "x": mieux[0].x, "y": mieux[0].y, "axe": mieux[1], "levis": false})
		else:
			_echanger(s, prix)
	else:
		memoire["cap"] = mieux[3]  # il faut d'abord y envoyer des éclaireurs
	return false

func _eclaireurs(s: Simulation, gens: Array, bateaux: Array, a_bord: int) -> bool:
	## Deux guerriers traversent en bateau pour reconnaître l'autre rive avant d'y jeter un pont.
	var cap: Vector2i = memoire["cap"]
	match memoire["inv"]:
		0:
			if cap.x < 0 or gens.size() < 4:
				return false
			if bateaux.is_empty():
				for b in s.batiments[j]:
					if b.type == "port" and b.fini and not "transport" in b.file and s.peut_payer(j, s.cout(j, "transport")):
						_ordre(s, {"t": "former", "type": "transport", "batiments": [b.id]})
						break
				return true
			_ordre(s, {"t": "embarquer", "ids": gens.slice(0, 2), "cibles": bateaux.slice(0, 1)})
			memoire["inv"] = 3
			memoire["inv_t"] = s.tour
		3:
			if bateaux.is_empty() or s.tour - memoire["inv_t"] > 700:
				memoire["inv"] = 0
			elif a_bord >= 2 or (s.tour - memoire["inv_t"] > 400 and a_bord > 0):
				if cap.x < 0:
					memoire["inv"] = 0
					return true
				_ordre(s, {"t": "debarquer", "ids": bateaux, "x": cap.x * 1000 + 500, "y": cap.y * 1000 + 500})
				memoire["inv"] = 4
				memoire["inv_t"] = s.tour
		4:
			if a_bord == 0 or s.tour - memoire["inv_t"] > 900:
				memoire["inv"] = 0
				memoire["pont_t"] = 0
		_:
			return false
	return true

func _invasion(s: Simulation, foyer: Entite, centre: Vector2i) -> void:
	## Entre des îles : on embarque, on débarque chez l'ennemi, et l'aviation frappe seule.
	var chez := s.ile(Vector2i(foyer.cx - 1, foyer.cy - 1))
	var gens := []
	var loin := []
	var avions := []
	var bateaux := []
	var a_bord := 0
	for u in s.unites[j]:
		if u.type == "transport":
			bateaux.append(u.id)
		elif u.abri > 0 and s.a_bord(u):
			a_bord += 1
		elif s.est_militaire(u) and Simulation.milieu(u.type) != 1 and u.type != "ballon":
			if Simulation.milieu(u.type) == 2:
				if u.etat == Entite.REPOS and u.cible == 0:
					avions.append(u.id)
			elif s.ile(s.case_de(u)) == chez:
				gens.append(u.id)
			elif u.etat == Entite.REPOS and u.cible == 0:
				loin.append(u.id)
	var c: int = memoire["cible"]
	if c < 0 or s.tour < r["debut"]:
		return
	var but := _objectif(s, centre)
	if avions.size() >= 3:
		_ordre(s, {"t": "assaut", "ids": avions, "x": but.x, "y": but.y})
	if not loin.is_empty():
		_ordre(s, {"t": "assaut", "ids": loin, "x": but.x, "y": but.y})
	var voulu: int = mini(r["vague"], 20)
	if s.debloque(j, "glacier") or (bateaux.is_empty() and not s.debloque(j, "transport")):
		_par_la_glace(s, foyer, gens, voulu, but)
		return
	if _eclaireurs(s, gens, bateaux, a_bord):
		return
	var quais := (voulu + 9) / 10
	match memoire["inv"]:
		0:
			if gens.size() < voulu + 2:
				return
			if bateaux.size() < quais:
				for b in s.batiments[j]:
					if b.type == "port" and b.fini and not "transport" in b.file and s.peut_payer(j, s.cout(j, "transport")):
						_ordre(s, {"t": "former", "type": "transport", "batiments": [b.id]})
						return
				return
			_ordre(s, {"t": "embarquer", "ids": gens.slice(0, quais * 10), "cibles": bateaux})
			memoire["inv"] = 1
			memoire["inv_t"] = s.tour
		1:
			if bateaux.is_empty():
				memoire["inv"] = 0
			elif a_bord >= mini(voulu, bateaux.size() * 10) or (s.tour - memoire["inv_t"] > 450 and a_bord > 0):
				_ordre(s, {"t": "debarquer", "ids": bateaux, "x": (s.departs[c].x + 1) * 1000, "y": (s.departs[c].y + 1) * 1000})
				memoire["inv"] = 2
				memoire["inv_t"] = s.tour
			elif s.tour - memoire["inv_t"] > 700:
				memoire["inv"] = 0
		2:
			if a_bord == 0 or s.tour - memoire["inv_t"] > 1500:
				memoire["inv"] = 0

func _par_la_glace(s: Simulation, foyer: Entite, gens: Array, voulu: int, but: Vector2i) -> void:
	## Plus de bateaux : l'armée suit un marcheur des glaces.
	var guides: Array = s.unites[j].filter(func(u): return u.type == "glacier")
	if memoire["inv"] != 9:
		if not guides.is_empty() and gens.size() >= voulu + 2:
			memoire["inv"] = 9
			memoire["inv_t"] = s.tour
			_ordre(s, {"t": "aller", "ids": gens, "x": guides[0].x, "y": guides[0].y})
		return
	var duree: int = s.tour - memoire["inv_t"]
	if guides.is_empty() or duree > 2400:
		memoire["inv"] = 0
		return
	if duree < 150:
		return
	var file: Array = s.unites[j].filter(func(u): return (u.id in gens or u.type == "glacier" or s.glaces.has(s.case_de(u))) and u.etat == Entite.REPOS and u.cible == 0 and u.abri == 0)
	if not file.is_empty():
		_ordre(s, {"t": "assaut", "ids": file.map(func(u): return u.id), "x": but.x, "y": but.y})

func _marine(s: Simulation) -> void:
	## Un port, quelques pêcheurs, puis une flotte qui remonte vers le camp adverse.
	var vill := s.nombre(j, "villageois")
	var port: Entite = null
	var foyer: Entite = null
	for b in s.batiments[j]:
		if b.type == "port":
			port = b
		elif b.type == "foyer":
			foyer = b
	if foyer == null or s.joueurs[j]["evolution"] > 0 and port == null:
		return
	if port == null:
		if s.debloque(j, "port") and vill >= mini(12, r["villageois"]) and r["cadence"] < 60 and s.peut_payer(j, s.cout(j, "port")) and s.nombre(j, "camp") > 0:
			var c := Vector2i(foyer.cx, foyer.cy)
			for d in range(5, s.n / 2):
				for x in range(-d, d + 1):
					for y in ([-d, d] if absi(x) != d else range(-d, d + 1)):
						if s.peut_placer("port", c.x + x, c.y + y):
							_ordre(s, {"t": "construire", "type": "port", "x": c.x + x, "y": c.y + y})
							return
		return
	if not port.fini:
		return
	var flotte := []
	var libres := []
	for u in s.unites[j]:
		if u.type in ["navire", "bombarde"]:
			flotte.append(u.id)
			if u.etat == Entite.REPOS and u.cible == 0:
				libres.append(u.id)
	if port.file.is_empty():
		var pecheurs: int = 0
		for g in s.gisements:
			if g.type == "poisson" and s.connait(j, g.cx, g.cy):
				pecheurs += 1
		pecheurs = mini(mini(4, r["villageois"] / 5), pecheurs)
		if s.nombre(j, "peche") < pecheurs:
			_ordre(s, {"t": "former", "type": "peche", "batiments": [port.id]})
		elif s.debloque(j, "navire") and flotte.size() < r["armee"] / 7 and s.joueurs[j]["evolution"] == 0 and s.unites[j].size() > 20:
			_ordre(s, {"t": "former", "type": "bombarde" if s.debloque(j, "bombarde") and flotte.size() % 3 == 2 else "navire", "batiments": [port.id]})
	var c: int = memoire["cible"]
	if libres.size() >= 3 and c >= 0 and s.tour >= r["debut"]:
		var d: Vector2i = s.departs[c] * 1000
		for b in s.batiments[c]:
			if b.type == "port":
				d = Vector2i(b.x, b.y)
		_ordre(s, {"t": "assaut", "ids": libres, "x": d.x, "y": d.y})

func _menace(s: Simulation, foyer: Entite) -> Entite:
	for e in s.adversaires(j):
		for v in s.unites[e]:
			if absi(v.x - foyer.x) < 11000 and absi(v.y - foyer.y) < 11000 and s.distance(v, foyer) < 10000:
				return v
	return null

func _objectif(s: Simulation, centre: Vector2i) -> Vector2i:
	var mieux := Vector2i(-1, -1)
	var md := 1 << 60
	for id in memoire["vus"]:
		var b: Entite = s.ents.get(id)
		if b:
			var d := absi(b.x - centre.x) + absi(b.y - centre.y)
			if b.type == "foyer":
				d -= 6000
			elif b.type in ["fusee", "portail"]:
				d -= 60000
			elif b.type == "champ":
				d += 20000
			if b.joueur != memoire["cible"]:
				d += 9000
			if d < md:
				md = d
				mieux = Vector2i(b.x, b.y)
	if mieux.x >= 0:
		return mieux
	# Rien de connu : on part vers le camp de départ adverse, puis on fouille la carte
	var c: int = memoire["cible"]
	var points := [s.departs[c] + Vector2i(1, 1)] if c >= 0 else []
	for q in [[50, 50], [17, 17], [83, 83], [50, 12], [50, 88], [12, 50], [88, 50], [83, 17], [17, 83]]:
		points.append(Vector2i(q[0], q[1]) * s.n / 100)
	var p: Vector2i = points[memoire["ronde"] % points.size()] * 1000
	if absi(p.x - centre.x) + absi(p.y - centre.y) < 6000:
		memoire["ronde"] += 1
		p = points[memoire["ronde"] % points.size()] * 1000
	return p

