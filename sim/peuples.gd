class_name Peuples
extends RefCounted
## Ce que chaque peuple fait autrement : sa règle propre, active dès le début, et son départ.
## Les effets restent modestes : ils changent la façon de jouer, pas l'issue. Réglages ici, textes dans data/civilisations.json.

const RAYON_ATELIER := 10 * 1000  # Europe : autour d'un forum ou d'un château
const REPARATION := 4  # pour mille, chaque seconde
const TREVE := 100  # tours sans coup reçu avant de se réparer ou de se soigner
const DECOUVERTE := 4  # États-Unis : par gisement repéré, et autant de plus à chaque âge
const PIONNIER := 3  # leurs dépôts se montent trois fois plus vite
const CHEZ_SOI := 10 * 1000  # Russie
const TERRE_NATALE := 15  # % de dégâts en moins ; un de moins à chaque âge, jusqu'à 8
const RANG := 2  # Chine : % de dégâts en moins par voisin
const RANG_MAX := 8
const CHAMP := 3500  # Inde
const RECOLTE_SOIN := 8  # pour mille, chaque seconde
const GRADES := [1, 3, 6]  # Japon : victoires pour passer d'un grade au suivant
const GRADE := 5  # % d'attaque et de vie en plus par grade

static func de(s: Simulation, j: int) -> String:
	return s.joueurs[j]["civ"] if j >= 0 else ""

static func installer(s: Simulation, j: int, f: Entite) -> void:
	## Le petit plus du départ.
	var stock: Array = s.joueurs[j]["stock"]
	var pres := func() -> Vector2i: return s.case_libre_autour(f, Vector2i(s.n / 2, s.n / 2))
	if de(s, j) in ["etats_unis", "chine", "japon"] and s.population(j) + 1 >= s.population_max(j):
		stock[0] += 60  # aux âges avancés, tout est déjà plein : le prix d'une recrue à la place
		stock[1] += 40
		return
	match de(s, j):
		"europe":
			stock[1] += 60
			stock[2] += 80
		"etats_unis": s._creer_unite("tir", j, pres.call())
		"russie": stock[1] += 100
		"chine": s._creer_unite("villageois", j, pres.call())
		"japon": s._creer_unite("melee", j, pres.call())
		"inde":
			for d in range(3, 9):
				for x in range(-d, d + 1):
					for y in ([-d, d] if absi(x) != d else range(-d, d + 1)):
						if s.peut_placer("champ", f.cx + 1 + x, f.cy + 1 + y, 1, j):
							s._creer_batiment("champ", j, f.cx + 1 + x, f.cy + 1 + y, true)
							return

static func veiller(s: Simulation) -> void:
	## Une fois par seconde.
	for j in s.joueurs.size():
		match de(s, j):
			"europe": _entretenir(s, j)
			"etats_unis": _explorer(s, j)
			"russie": _defendre(s, j)
			"chine": _serrer(s, j)
			"inde": _nourrir(s, j)

static func _calme(s: Simulation, e: Entite) -> bool:
	return e.vu_t == 0 or s.tour - e.vu_t > TREVE

static func _entretenir(s: Simulation, j: int) -> void:
	var ateliers: Array = s.batiments[j].filter(func(b): return b.type in ["foyer", "chateau"] and b.fini and b.pv > 0)
	for b in s.batiments[j]:
		if b.fini and b.pv > 0 and b.pv < b.pv_max and _calme(s, b):
			for a in ateliers:
				if s.distance(a, b) <= RAYON_ATELIER:
					b.pv = mini(b.pv_max, b.pv + b.pv_max * REPARATION / 1000)
					break

static func _explorer(s: Simulation, j: int) -> void:
	if s.tour % 20 != 0:
		return
	var yeux := {}
	for l in [s.unites[j], s.batiments[j]]:
		for u in l:
			yeux[Vector2i(u.x / 4000, u.y / 4000)] = true
	var debut: bool = not s.joueurs[j].has("reperes")
	if debut:
		s.joueurs[j]["reperes"] = {}
	var connus: Dictionary = s.joueurs[j]["reperes"]
	for g in s.gisements:
		if connus.has(g.id):
			continue
		var r := Simulation._metier_de(g)
		if r < 0 or r == 1:
			continue  # une forêt n'a rien d'une découverte
		var p := Vector2i(g.x / 4000, g.y / 4000)
		var vu := false
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				vu = vu or yeux.has(p + Vector2i(dx, dy))
		if not vu:
			continue
		connus[g.id] = true
		if debut or not g.type in Donnees.ressources["gisements"] or g.espece != "":
			continue
		var i: int = r if s.ressource_ouverte(j, r) else 0
		var n: int = DECOUVERTE + DECOUVERTE * s.age_vecu(j)
		s.joueurs[j]["stock"][i] += n
		s.evenements.append({"t": "decouverte", "j": j, "x": g.x, "y": g.y, "r": i, "n": n})

static func _defendre(s: Simulation, j: int) -> void:
	var forts: Array = s.batiments[j].filter(func(b): return b.type in ["foyer", "chateau"] and b.fini and b.pv > 0)
	var abri := maxi(8, TERRE_NATALE - s.age_vecu(j))
	for u in s.unites[j]:
		u.aplomb = 0
		for b in forts:
			if absi(b.x - u.x) <= CHEZ_SOI and absi(b.y - u.y) <= CHEZ_SOI:
				u.aplomb = abri
				break

static func _serrer(s: Simulation, j: int) -> void:
	var cases := {}
	var troupe: Array = s.unites[j].filter(func(u): return u.abri == 0 and u.pv > 0 and s.est_militaire(u) and not u.type in Simulation.AVIATION)
	for u in troupe:
		var p := Vector2i(u.x / 2000, u.y / 2000)
		cases[p] = cases.get(p, 0) + 1
	for u in troupe:
		var n := -1
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				n += cases.get(Vector2i(u.x / 2000 + dx, u.y / 2000 + dy), 0)
		u.aplomb = mini(RANG_MAX, n * RANG)

static func _nourrir(s: Simulation, j: int) -> void:
	var champs: Array = s.batiments[j].filter(func(b): return b.type in ["champ", "enclos"] and b.fini and b.pv > 0)
	for u in s.unites[j]:
		if u.pv > 0 and u.pv < u.pv_max and u.abri == 0 and _calme(s, u):
			for b in champs:
				if s.distance(b, u) <= CHAMP:
					u.pv = mini(u.pv_max, u.pv + u.pv_max * RECOLTE_SOIN / 1000)
					break

# ---------------------------------------------------------------- au combat

static func grade(u: Entite) -> int:
	var g := 0
	for x in GRADES:
		g += 1 if u.faits >= x else 0
	return g

static func honorer(s: Simulation, a: Entite) -> void:
	## Un soldat japonais vient de vaincre : il finit par monter en grade.
	if a.genre != Entite.UNITE or de(s, a.joueur) != "japon" or not s.est_militaire(a):
		return
	var avant := grade(a)
	a.faits += 1
	if grade(a) > avant:
		var plus: int = s.carac(a)["pv"] * GRADE
		a.pv_max += plus
		a.pv = mini(a.pv_max, a.pv + plus)
		s.evenements.append({"t": "grade", "j": a.joueur, "id": a.id, "x": a.x, "y": a.y, "n": grade(a)})
