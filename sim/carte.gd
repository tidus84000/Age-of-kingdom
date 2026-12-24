class_name Carte
extends RefCounted
## Génère une carte symétrique (équitable) à partir d'une graine.

const N := 48
const DEPARTS := [Vector2i(9, 36), Vector2i(36, 9)]  # coin du foyer de chaque joueur

static func generer(graine: int) -> Dictionary:
	var essai := 0
	while true:
		var c := _essai(graine + essai * 7919)
		if _reliee(c):
			return c
		essai += 1
	return {}

static func _essai(graine: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	var c := {"eau": {}, "gisements": {}, "mammouths": []}
	# Mares
	for i in 2:
		var p := Vector2i(rng.randi_range(8, 40), rng.randi_range(4, 43))
		if _loin(p, 13):
			_tache(rng, p, rng.randi_range(14, 30), func(q): _double(c["eau"], q, true))
	# Autour de chaque camp : de quoi démarrer sans attendre
	var centre: Vector2i = DEPARTS[0] + Vector2i(1, 1)
	var angle := rng.randi_range(0, 7)
	_amas(c, rng, centre + _dir(angle, 6), "baies", 7)
	_amas(c, rng, centre + _dir(angle + 2, 7), "arbre", 16)
	_amas(c, rng, centre + _dir(angle + 5, 8), "arbre", 16)
	_amas(c, rng, centre + _dir(angle + 4, 6), "rocher", 5)
	# Le reste du monde
	for i in 9:
		_amas(c, rng, Vector2i(rng.randi_range(2, 45), rng.randi_range(2, 45)), "arbre", rng.randi_range(9, 24), 11)
	for i in 2:
		_amas(c, rng, Vector2i(rng.randi_range(6, 41), rng.randi_range(6, 41)), "baies", 6, 13)
		_amas(c, rng, Vector2i(rng.randi_range(6, 41), rng.randi_range(6, 41)), "rocher", 5, 13)
	# Des mammouths entre les deux camps : à chasser à plusieurs
	var essais := 0
	while c["mammouths"].size() < 4 and essais < 200:
		essais += 1
		var p := Vector2i(rng.randi_range(10, 37), rng.randi_range(10, 37))
		var q := Vector2i(N - 1, N - 1) - p
		if _loin(p, 13) and _libre(c, p) and _libre(c, q) and p != q:
			c["mammouths"].append(p)
			c["mammouths"].append(q)
	return c

static func _dir(a: int, d: int) -> Vector2i:
	var v: Vector2i = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)][a % 8]
	return v * d if v.x == 0 or v.y == 0 else v * (d * 3 / 4)

static func _loin(p: Vector2i, d: int) -> bool:
	for s in DEPARTS:
		var v: Vector2i = p - s - Vector2i(1, 1)
		if v.x * v.x + v.y * v.y < d * d:
			return false
	return true

static func _libre(c: Dictionary, p: Vector2i) -> bool:
	return dedans(p) and not c["eau"].has(p) and not c["gisements"].has(p)

static func dedans(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < N and p.y < N

static func _double(d: Dictionary, p: Vector2i, v) -> void:
	d[p] = v
	d[Vector2i(N - 1, N - 1) - p] = v

static func _amas(c: Dictionary, rng: RandomNumberGenerator, p: Vector2i, type: String, n: int, loin := 0) -> void:
	if loin > 0 and not _loin(p, loin):
		return
	_tache(rng, p, n, func(q):
		if _libre(c, q) and _loin(q, 4) and _libre(c, Vector2i(N - 1, N - 1) - q):
			_double(c["gisements"], q, type))

static func _tache(rng: RandomNumberGenerator, p: Vector2i, n: int, poser: Callable) -> void:
	var vus := {p: true}
	var bord := [p]
	while n > 0 and not bord.is_empty():
		var i := rng.randi_range(0, bord.size() - 1)
		var q: Vector2i = bord[i]
		bord.remove_at(i)
		if dedans(q):
			poser.call(q)
		n -= 1
		for v in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
			if not vus.has(q + v) and dedans(q + v):
				vus[q + v] = true
				bord.append(q + v)

static func _reliee(c: Dictionary) -> bool:
	var but: Vector2i = DEPARTS[1] + Vector2i(-1, -1)
	var pile: Array = [DEPARTS[0] + Vector2i(-1, -1)]
	var vus := {pile[0]: true}
	while not pile.is_empty():
		var q: Vector2i = pile.pop_back()
		if q == but:
			return true
		for v in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
			var r: Vector2i = q + v
			if not vus.has(r) and _libre(c, r):
				vus[r] = true
				pile.append(r)
	return false
