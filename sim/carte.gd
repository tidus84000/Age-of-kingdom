class_name Carte
extends RefCounted
## Génère une carte équitable à partir d'une graine : chaque camp reçoit les
## mêmes ressources proches, le reste du monde est réparti au hasard.

const TAILLES := {"petite": 48, "moyenne": 64, "grande": 84, "immense": 104}

var n := 48
var rng := RandomNumberGenerator.new()
var eau := {}
var gisements := {}
var mammouths: Array = []
var faune: Array = []  # [type, case]
var epoque := 0  # voir Faune
var civs: Array = []
var relief := "terres"  # "terres", "lac", "baies" ou "iles"
var departs: Array = []  # coin du foyer de chaque joueur

static func generer(graine: int, taille: int, joueurs: int, p_relief := "terres", p_epoque := 0, p_civs := []) -> Carte:
	var essai := 0
	while true:
		var c := Carte.new()
		c.n = taille
		c.relief = p_relief
		c.epoque = p_epoque
		c.civs = p_civs
		c.rng.seed = graine + essai * 7919
		c._remplir(joueurs)
		if c._reliee():
			return c
		essai += 1
	return null

func _remplir(joueurs: int) -> void:
	# Camps répartis en cercle ; à deux, face à face à gauche et à droite de l'écran
	var angle0 := 135 if joueurs == 2 else rng.randi_range(0, 359)
	var rayon := n * 38 / 100
	for j in joueurs:
		var a := deg_to_rad(angle0 + 360.0 * j / joueurs)
		departs.append(Vector2i(n / 2 - 1 + roundi(cos(a) * rayon), n / 2 - 1 + roundi(sin(a) * rayon)))
	if relief == "iles":
		_ilots(joueurs, angle0)
	elif relief != "terres":
		_creuser(joueurs, angle0)
	var surface := n * n
	for i in surface / 1000:
		var p := _hasard(3)
		if _loin(p, 13):
			_tache(p, rng.randi_range(16, 45), func(q): eau[q] = true)
	# Autour de chaque camp : de quoi démarrer sans attendre
	var tourne := rng.randi_range(0, 7)
	for d in departs:
		var c: Vector2i = d + Vector2i(1, 1)
		_amas(c + _dir(tourne, 6), "baies", 7)
		_amas(c + _dir(tourne + 2, 7), "arbre", 17)
		_amas(c + _dir(tourne + 5, 8), "arbre", 17)
		_amas(c + _dir(tourne + 4, 6), "rocher", 6)
		_amas(c + _dir(tourne + 7, 9), "minerai", 5)
		_amas(c + _dir(tourne + 3, 11), "filon", 4)
		_amas(c + _dir(tourne + 6, 12), "petrole", 3)
		_amas(c + _dir(tourne + 1, 12), "rocher", 6)
	# Le reste du monde
	for i in surface / 130:
		_amas(_hasard(1), "arbre", rng.randi_range(9, 24), 11)
	for x in [["baies", 6, 700], ["rocher", 6, 480], ["minerai", 5, 620], ["filon", 4, 800], ["petrole", 3, 900]]:
		for i in maxi(2, surface / int(x[2])):
			_amas(_hasard(3), x[0], x[1], 13)
	# Des mammouths entre les camps : à chasser à plusieurs
	var essais := 0
	while mammouths.size() < maxi(4, surface / 600) and essais < 400:
		essais += 1
		var p := _hasard(4)
		if _loin(p, 13) and _libre(p) and not p in mammouths:
			mammouths.append(p)
	_peupler()

func _peupler() -> void:
	## Du gibier partout, par petits groupes espacés : vivant sans encombrer.
	var s := mini(n * n, 6400)
	# Chacun trouve une harde et des lapins à une distance raisonnable de chez lui
	var tourne := rng.randi_range(0, 7)
	var foyers: Array = []
	for d in departs:
		for x in [["biche", 2, 11], ["lapin", 5, 9]]:
			foyers.append([x[0], d + Vector2i(1, 1) + _dir(tourne + x[1], x[2])])
	# Les animaux de la région de chacun, un peu plus loin
	for j in civs.size():
		for t in Faune.REGIONS.get(civs[j], []):
			for essai in 30:
				var p: Vector2i = departs[j] + Vector2i(1, 1) + _dir(rng.randi_range(0, 7), rng.randi_range(17, 21) if t in Faune.PREDATEURS else rng.randi_range(11, 15))
				if _libre(p) and _loin(p, 16 if t in Faune.PREDATEURS else 9):
					foyers.append([t, p])
					break
	for x in Faune.HARDES[epoque]:
		for i in maxi(1, s / int(x[1])):
			var bord: bool = x[0] in Faune.RIVE
			for essai in (200 if bord else 40):
				var p := _hasard(3)
				if _loin(p, 9 if bord else (16 if x[0] in Faune.PREDATEURS else 11)) and _libre(p) and (not bord or _rive(p)) \
						and foyers.all(func(q): return (q[1] - p).length_squared() > 30) and mammouths.all(func(q): return (q - p).length_squared() > 16):
					foyers.append([x[0], p])
					break
	for q in foyers:
		var groupe: Array = Faune.GROUPES[q[0]].duplicate()
		if q[0] in ["biche", "bison"] and rng.randi_range(0, 1) == 0:
			groupe.pop_back()
		for t in groupe:
			for essai in 12:
				var p: Vector2i = q[1] + Vector2i(rng.randi_range(-2, 2), rng.randi_range(-2, 2))
				if _libre(p) and _loin(p, 5) and faune.all(func(z): return z[1] != p):
					faune.append([t, p])
					break

func _rive(p: Vector2i) -> bool:
	for x in range(-2, 3):
		for y in range(-2, 3):
			if eau.has(p + Vector2i(x, y)):
				return true
	return false

func _creuser(joueurs: int, angle0: int) -> void:
	## Grandes eaux, toujours à égale distance des camps, puis bancs de poissons.
	var r := n * 17 / 100
	var plans := []
	if relief == "lac":
		plans.append(Vector2i(n / 2, n / 2))
	else:
		r = n * 20 / 100
		for j in joueurs:
			var a := deg_to_rad(angle0 + 360.0 * (j + 0.5) / joueurs)
			plans.append(Vector2i(n / 2 + roundi(cos(a) * n * 0.50), n / 2 + roundi(sin(a) * n * 0.50)))
	var ondes := [rng.randf_range(0, TAU), rng.randf_range(0, TAU)]
	for c in plans:
		for x in range(-r - 4, r + 5):
			for y in range(-r - 4, r + 5):
				var p: Vector2i = c + Vector2i(x, y)
				var a := atan2(y, x)
				# Rive ondulée, mais identique à un demi-tour près
				var bord := r * (1.0 + 0.10 * sin(a * 2 + ondes[0]) + 0.07 * sin(a * 4 + ondes[1]))
				if dedans(p) and x * x + y * y < bord * bord and _loin(p, 8):
					eau[p] = true
		var bancs := maxi(6, r * r / 11)
		for i in bancs * 6:
			var p: Vector2i = c + Vector2i(rng.randi_range(-r, r), rng.randi_range(-r, r))
			var libre := dedans(p) and not gisements.has(p)
			for v in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
				libre = libre and eau.has(p + v) and not gisements.has(p + v)
			if libre:
				gisements[p] = "poisson"
				bancs -= 1
				if bancs == 0:
					break

func _ilots(joueurs: int, angle0: int) -> void:
	## Une île par camp, des îlots riches entre elles, la mer partout ailleurs.
	var iles := []
	var ecart := n
	for i in joueurs:
		for k in i:
			var v: Vector2i = departs[i] - departs[k]
			ecart = mini(ecart, int(sqrt(float(v.x * v.x + v.y * v.y))))
	var r := clampi(ecart / 2 - 3, 10, 16)
	for d in departs:
		iles.append([d + Vector2i(1, 1), r])
	if joueurs > 2 or n > 60:
		iles.append([Vector2i(n / 2, n / 2), clampi(n * 38 / 100 - r - 5, 4, 12)])
	for j in joueurs:
		var a := deg_to_rad(angle0 + 360.0 * (j + 0.5) / joueurs)
		var p := Vector2i(n / 2 + roundi(cos(a) * n * 0.42), n / 2 + roundi(sin(a) * n * 0.42))
		if _loin(p, r + 7):
			iles.append([p, 5])
	var o := rng.randf_range(0, TAU)
	for x in n:
		for y in n:
			var sec := false
			for i in iles:
				var v: Vector2i = Vector2i(x, y) - i[0]
				var bord: float = i[1] * (1.0 + 0.09 * sin(atan2(v.y, v.x) * 3 + o))
				if v.x * v.x + v.y * v.y < bord * bord:
					sec = true
					break
			if not sec:
				eau[Vector2i(x, y)] = true
	for i in iles.slice(joueurs):
		_amas(i[0], "filon", 4)
		_amas(i[0] + Vector2i(2, -1), "minerai", 4)
	var bancs := n * n / 230
	for i in bancs * 8:
		var p := _hasard(3)
		var libre := true
		for x in range(-1, 2):
			for y in range(-1, 2):
				libre = libre and eau.has(p + Vector2i(x, y)) and not gisements.has(p + Vector2i(x, y))
		if libre:
			gisements[p] = "poisson"
			bancs -= 1
			if bancs == 0:
				break

func _hasard(bord: int) -> Vector2i:
	return Vector2i(rng.randi_range(bord, n - 1 - bord), rng.randi_range(bord, n - 1 - bord))

static func _dir(a: int, d: int) -> Vector2i:
	var v: Vector2i = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)][a % 8]
	return v * d if v.x == 0 or v.y == 0 else v * (d * 3 / 4)

func _loin(p: Vector2i, d: int) -> bool:
	for s in departs:
		var v: Vector2i = p - s - Vector2i(1, 1)
		if v.x * v.x + v.y * v.y < d * d:
			return false
	return true

func dedans(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < n and p.y < n

func _libre(p: Vector2i) -> bool:
	return dedans(p) and not eau.has(p) and not gisements.has(p)

func _amas(p: Vector2i, type: String, combien: int, loin := 0) -> void:
	if loin > 0 and not _loin(p, loin):
		return
	p = p.clamp(Vector2i.ONE, Vector2i.ONE * (n - 2))
	_tache(p, combien, func(q):
		if _libre(q) and _loin(q, 4):
			gisements[q] = type)

func _tache(p: Vector2i, combien: int, poser: Callable) -> void:
	var vus := {p: true}
	var bord := [p]
	while combien > 0 and not bord.is_empty():
		var i := rng.randi_range(0, bord.size() - 1)
		var q: Vector2i = bord[i]
		bord.remove_at(i)
		poser.call(q)
		combien -= 1
		for v in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
			if not vus.has(q + v) and dedans(q + v):
				vus[q + v] = true
				bord.append(q + v)

func _reliee() -> bool:
	if relief == "iles":
		# Chacun doit pouvoir vivre sur la sienne
		for d in departs:
			var place := 0
			for x in range(-8, 11):
				for y in range(-8, 11):
					place += 1 if _libre(d + Vector2i(x, y)) else 0
			if place < 130 or not _libre(d + Vector2i(-1, -1)):
				return false
		return true
	var pile: Array = [departs[0] + Vector2i(-1, -1)]
	var vus := {pile[0]: true}
	while not pile.is_empty():
		var q: Vector2i = pile.pop_back()
		for v in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
			var r: Vector2i = q + v
			if not vus.has(r) and _libre(r):
				vus[r] = true
				pile.append(r)
	for d in departs:
		if not vus.has(d + Vector2i(-1, -1)):
			return false
	return true
