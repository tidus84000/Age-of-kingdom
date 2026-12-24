class_name Bot
extends RefCounted
## Adversaire artificiel. Il a les mêmes règles et les mêmes coûts que le joueur,
## et ne connaît que ce que ses unités ont vu. Un bot plus fort réfléchit plus
## vite et joue mieux : il ne reçoit jamais de ressources gratuites.

const REGLAGES := [
	{},
	{"nom": "Débutant",  "cadence": 60, "villageois": 9,  "camps": 1, "vague": 5,  "debut": 5400, "contre": 0,   "evolue": 0,    "tours": 0, "repli": 0,  "chasse": 0, "armee": 7,  "groupe": false},
	{"nom": "Facile",    "cadence": 45, "villageois": 11, "camps": 1, "vague": 6,  "debut": 4500, "contre": 0,   "evolue": 7500, "tours": 0, "repli": 0,  "chasse": 0, "armee": 9,  "groupe": false},
	{"nom": "Normal",    "cadence": 32, "villageois": 14, "camps": 1, "vague": 9,  "debut": 3900, "contre": 30,  "evolue": 6000, "tours": 1, "repli": 0,  "chasse": 0, "armee": 14, "groupe": false},
	{"nom": "Difficile", "cadence": 24, "villageois": 15, "camps": 1, "vague": 12, "debut": 3800, "contre": 35,  "evolue": 5400, "tours": 1, "repli": 0,  "chasse": 10, "armee": 17, "groupe": true},
	{"nom": "Expert",    "cadence": 7,  "villageois": 20, "camps": 2, "vague": 12, "debut": 3300, "contre": 60,  "evolue": 4600, "tours": 1, "repli": 30, "chasse": 0,  "armee": 34, "groupe": true},
]
const CONTRE := {"massier": "lancier", "lancier": "frondeur", "frondeur": "massier"}

var j := 0
var r: Dictionary
var memoire := {"vus": {}, "ennemis": {"massier": 0, "lancier": 0, "frondeur": 0}, "assaut": false, "vague": 0, "effectif": 0, "ronde": 0, "attente": 0}

func _init(joueur: int, niveau: int) -> void:
	j = joueur
	r = REGLAGES[niveau]

func reflechir(s: Simulation) -> void:
	if (s.tour + j * 3) % r["cadence"] != 0:
		return
	_observer(s)
	_economie(s)
	_armee(s)

func _observer(s: Simulation) -> void:
	## Retient les bâtiments vus et la composition de l'armée adverse visible.
	var e := 1 - j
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
	for b in s.batiments[e]:
		if vois.call(b.x, b.y):
			memoire["vus"][b.id] = true
	var n := {"massier": 0, "lancier": 0, "frondeur": 0}
	var total := 0
	for u in s.unites[e]:
		if s.est_militaire(u) and vois.call(u.x, u.y):
			n[u.type] += 1
			total += 1
	if total >= 2:
		memoire["ennemis"] = n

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
	var guerriers := s.population(j) - vill
	var age: int = s.joueurs[j]["age"]

	# Priorités de récolte
	var poids := [6, 4, 0]
	if vill >= 8:
		poids = [6, 3, 2] if r["groupe"] else [5, 4, 2]
	if stock[1] > 400:
		poids[1] = 2
	if stock[2] > 350:
		poids[2] = 1
	if stock[0] > 600:
		poids[0] = 3
	if poids != s.joueurs[j]["poids"]:
		_ordre(s, {"t": "repartition", "poids": poids})

	if foyer.file.size() < (2 if r["cadence"] > 30 else 1) and vill + foyer.file.size() < r["villageois"]:
		_ordre(s, {"t": "former", "type": "villageois"})

	var marge := 3 if r["cadence"] > 20 else 5
	if pop + marge >= pmax and pmax < Simulation.POP_MAX and chantiers.get("hutte", 0) < (1 if pop < 30 else 2):
		if _batir(s, "hutte", foyer, 5):
			return
	var camps := s.nombre(j, "camp")
	var camps_voulus: int = 0 if vill < 8 else (1 if vill < 16 else (mini(2, r["camps"]) if vill < 22 else r["camps"]))
	if camps < camps_voulus:
		if _batir(s, "camp", foyer, 6) or camps == 0:
			return
	# Nourriture : des champs avant que les baies ne manquent
	var reste := 0
	for g in s.gisements:
		if g.type in ["baies", "gibier"] and s.distance(g, foyer) < 11000 and s.inaccessibles.get(g.id, 0) <= s.tour:
			reste += g.quantite / 1000
	var champs := s.nombre(j, "champ")
	var besoin: int = clampi((vill / 2 + 1) / 2, 0, 6)
	if reste < 500 and champs < besoin and chantiers.get("champ", 0) == 0:
		if _batir(s, "champ", foyer, 4):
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
	if s.nombre(j, "tour") < r["tours"] and guerriers >= 5:
		if _batir(s, "tour", foyer, 5):
			return
	var danger := _menace(s, foyer) != null
	# Évolution : on économise dès que l'heure approche
	if r["evolue"] > 0 and age == 0 and s.joueurs[j]["evolution"] == 0 and s.tour > r["evolue"]:
		if s.peut_payer(j, Donnees.ages[1]["cout"]):
			_ordre(s, {"t": "evoluer", "voie": "guerriere" if s.graine % 2 == 0 or r["cadence"] < 10 else "savante"})
			return
		if guerriers >= mini(r["vague"], 14) and not danger:
			return
	# Les bons joueurs font grandir leur économie avant leur armée
	if r["groupe"] and not danger and foyer.file.is_empty() and vill < r["villageois"] and guerriers >= maxi(vill / 3, s.tour / 210):
		return
	if guerriers + s.en_file(j) - foyer.file.size() < r["armee"]:
		# Jamais de longue file : ce serait bloquer des ressources pour rien
		for b in s.batiments[j]:
			if b.type == "camp" and b.fini and (b.file.is_empty() or (b.file.size() < 2 and (danger or not r["groupe"]))):
				_ordre(s, {"t": "former", "type": _choisir(s), "batiment": b.id})

func _choisir(s: Simulation) -> String:
	var n: Dictionary = memoire["ennemis"]
	if s.rng.randi_range(0, 99) < r["contre"]:
		var pire := "massier"
		for t in n:
			if n[t] > n[pire]:
				pire = t
		if n[pire] > 0:
			return CONTRE[pire]
	return ["massier", "lancier", "frondeur"][s.rng.randi_range(0, 2)]

func _batir(s: Simulation, type: String, pres: Entite, rmin: int) -> bool:
	## Essaie de poser un bâtiment ; vrai si commandé, ou si on doit économiser pour.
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

# ---------------------------------------------------------------- armée

func _armee(s: Simulation) -> void:
	var tous := []
	var libres := []
	var chasseurs := []
	var somme := Vector2i.ZERO
	for u in s.unites[j]:
		if s.est_militaire(u):
			tous.append(u.id)
			somme += Vector2i(u.x, u.y)
			var proie: Entite = s.ents.get(u.cible)
			if u.etat == Entite.REPOS and u.cible == 0:
				libres.append(u.id)
			elif u.etat == Entite.ATTAQUE and proie and proie.type == "mammouth":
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
			for v in s.unites[1 - j]:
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

	if memoire["assaut"]:
		if r["repli"] > 0 and tous.size() * 100 < memoire["effectif"] * r["repli"]:
			memoire["assaut"] = false
			_ordre(s, {"t": "aller", "ids": tous, "x": foyer.x + (3500 if j == 0 else -3500), "y": foyer.y + (-3500 if j == 0 else 3500)})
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
		for m in s.unites[2]:
			var d := s.distance(m, foyer)
			if d < md:
				md = d
				proie = m
		if proie:
			_ordre(s, {"t": "attaquer", "ids": libres, "cible": proie.id})

func _menace(s: Simulation, foyer: Entite) -> Entite:
	for v in s.unites[1 - j]:
		if s.distance(v, foyer) < 10000:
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
			if b.type == "champ":
				d += 20000
			if d < md:
				md = d
				mieux = Vector2i(b.x, b.y)
	if mieux.x >= 0:
		return mieux
	# Rien de connu : le camp adverse est en face, puis on fouille la carte
	var points := [Carte.DEPARTS[1 - j] + Vector2i(1, 1), Vector2i(24, 24), Vector2i(8, 8), Vector2i(40, 40), Vector2i(24, 6), Vector2i(24, 42), Vector2i(6, 24), Vector2i(42, 24)]
	var p: Vector2i = points[memoire["ronde"] % points.size()] * 1000
	if absi(p.x - centre.x) + absi(p.y - centre.y) < 6000:
		memoire["ronde"] += 1
		p = points[memoire["ronde"] % points.size()] * 1000
	return p
