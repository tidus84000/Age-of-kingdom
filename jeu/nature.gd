class_name Nature
extends RefCounted
## Petite vie sans effet sur la partie : vols d'oiseaux, canards sur l'eau, papillons.
## Rien ici ne touche à la simulation, donc rien ne peut désaccorder deux joueurs.

var monde: Monde
var _vols: Array = []  # {p, v, n, t, type}
var _attente := 4.0
var _canards: Array = []
var _papillons: Array = []

func _init(m: Monde) -> void:
	monde = m
	if m.sim.planete != "":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = m.sim.graine
	var eaux: Array = m.sim.eau.keys()
	eaux.sort()
	for i in mini(14, eaux.size() / 22):
		var c: Vector2i = eaux[rng.randi_range(0, eaux.size() - 1)]
		if [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].all(func(v): return m.sim.eau.has(c + v)):
			_canards.append({"c": c, "o": Monde.vers_ecran(c.x * 1000 + 500, c.y * 1000 + 500), "ph": rng.randf() * TAU, "n": rng.randi_range(2, 4)})
	for g in m.sim.gisements:
		if g.type == "baies" and rng.randf() < 0.22:
			_papillons.append({"c": Vector2i(g.cx, g.cy), "o": Monde.vers_ecran(g.x, g.y), "ph": rng.randf() * TAU, "t": [Color("f7d154"), Color("f2f2f2"), Color("e8834a"), Color("8fb8f0")][rng.randi() % 4]})

func avancer(dt: float) -> void:
	if monde.sim.planete != "":
		return
	_attente -= dt
	if _attente <= 0 and _vols.size() < 2:
		_attente = randf_range(14, 30)
		var sens := 1.0 if randf() < 0.5 else -1.0
		var e := monde.ecran
		var y := randf_range(e.position.y + e.size.y * 0.1, e.end.y - e.size.y * 0.3)
		_vols.append({"p": Vector2(e.position.x - 120 if sens > 0 else e.end.x + 120, y), "v": Vector2(sens * randf_range(105, 150), randf_range(-26, 26)), "n": randi_range(4, 9), "t": randf() * TAU, "blanc": randf() < 0.45})
		if not monde.sim.eau.is_empty() and randf() < 0.6:
			Son.jouer("oiseaux", -15, 9000)
	for v in _vols:
		v["p"] += v["v"] * dt
		v["t"] += dt
	_vols = _vols.filter(func(v): return v["p"].x > monde.ecran.position.x - 400 and v["p"].x < monde.ecran.end.x + 400)

func dessiner_eau(o: CanvasItem) -> void:
	var t := monde.temps
	for d in _canards:
		if not monde.a_explore(d["c"]) or not monde.ecran.has_point(d["o"]):
			continue
		var c: Vector2 = d["o"] + Vector2(cos(t * 0.13 + d["ph"]) * 26, sin(t * 0.13 + d["ph"]) * 10)
		var s := 1.0 if sin(t * 0.13 + d["ph"]) < 0 else -1.0
		for i in d["n"]:
			var p := c + Vector2(-s * i * 24, (i % 2) * 11 + sin(t * 1.7 + i) * 0.8)
			var petit := 1.6 if i < 2 else 1.05
			o.draw_line(p + Vector2(-9 * s, 4) * petit, p + Vector2(-24 * s, 7) * petit, Color(1, 1, 1, 0.22), 1.5)
			o.draw_set_transform(p, 0, Vector2(petit * s, petit))
			o.draw_colored_polygon(PackedVector2Array([Vector2(-11, -3), Vector2(-7, 2), Vector2(4, 3), Vector2(8, -1), Vector2(4, -4), Vector2(-5, -4)]), Color("8a7355") if i % 2 else Color("b9b4a8"))
			o.draw_colored_polygon(PackedVector2Array([Vector2(-8, -3), Vector2(-2, 0), Vector2(3, -3), Vector2(-3, -5)]), Color("5f4d38"))
			o.draw_circle(Vector2(8, -8), 3.4, Color("2f6b45") if i % 2 == 0 else Color("7a6348"))
			o.draw_line(Vector2(7, -5), Vector2(6, -1), Color("e9e4d6"), 2.5)
			o.draw_line(Vector2(11, -7.5), Vector2(15, -7), Color("e9a93a"), 2.2)
			o.draw_set_transform(Vector2.ZERO)

func dessiner_ciel(o: CanvasItem) -> void:
	var t := monde.temps
	for d in _papillons:
		if not monde.a_explore(d["c"]) or not monde.ecran.has_point(d["o"]):
			continue
		var p: Vector2 = d["o"] + Vector2(sin(t * 0.9 + d["ph"]) * 24 + sin(t * 2.3) * 6, -22 + cos(t * 1.3 + d["ph"]) * 12)
		var a := 1.5 + 3.5 * absf(sin(t * 11 + d["ph"]))
		for s in [-1, 1]:
			o.draw_colored_polygon(PackedVector2Array([p, p + Vector2(s * a, -4), p + Vector2(s * a * 0.8, 2.5)]), d["t"])
	for v in _vols:
		var d: Vector2 = v["v"].normalized()
		var l := d.orthogonal()
		for i in v["n"]:
			# En V derrière le premier
			var p: Vector2 = v["p"] - d * 21 * ((i + 1) / 2) + l * 17 * ((i + 1) / 2) * (1 if i % 2 else -1)
			var b := sin(v["t"] * 7.0 - i * 0.6)
			o.draw_line(p + Vector2(-5, 118), p + Vector2(5, 118), Color(0, 0, 0, 0.16), 3)
			var c := Color("f4f4f0") if v["blanc"] else Color("33302e")
			for s in [-1.0, 1.0]:
				var coude: Vector2 = p + l * s * 7 + Vector2(0, -4.5 * b)
				o.draw_colored_polygon(PackedVector2Array([p + d * 3, coude + d * 2, p + l * s * 15 + Vector2(0, 3.0 * b) - d * 4, coude - d * 3, p - d * 3]), c)
			o.draw_colored_polygon(PackedVector2Array([p + d * 8, p + l * 2, p - d * 8, p - l * 2]), c.darkened(0.12))
