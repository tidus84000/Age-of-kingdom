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
var relief := "terres"  # "terres", "lac" ou "baies"
var departs: Array = []  # coin du foyer de chaque joueur

static func generer(graine: int, taille: int, joueurs: int, p_relief := "terres") -> Carte:
	var essai := 0
	while true:
		var c := Carte.new()
		c.n = taille
		c.relief = p_relief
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
	if relief != "terres":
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
