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
			_canards.append({"c": c, "o": Monde.vers_ecran(c.x * 1000 + 500, c.y * 1000 + 500), "ph": rng.randf() * TAU, "n": [2, 2, 1, 5, 6][rng.randi() % 5], "r": 62.0 if [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(2, -1), Vector2i(-1, 2)].all(func(v): return m.sim.eau.has(c + v)) else 24.0})
	for g in m.sim.gisements:
		if g.type == "baies" and rng.randf() < 0.22:
			_papillons.append({"c": Vector2i(g.cx, g.cy), "o": Monde.vers_ecran(g.x, g.y), "ph": rng.randf() * TAU, "t": [Color("f7d154"), Color("f2f2f2"), Color("e8834a"), Color("8fb8f0")][rng.randi() % 4]})

func avancer(dt: float) -> void:
	if monde.sim.planete != "":
		return
	_attente -= dt
	if _attente <= 0 and monde.ciel.calme() and _vols.size() < 2:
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
		if not monde.a_explore(d["c"]) or not monde.ecran.grow(90).has_point(d["o"]):
			continue
		var l := []
		for i in d["n"]:
			var p := _nage(d, t - i * 1.5)
			l.append([p + Vector2(0, (i % 3) * 5.0 - 5.0 if i > 1 else 0.0), _nage(d, t - i * 1.5 + 0.2) - p, i])
		l.sort_custom(func(x, y): return x[0].y < y[0].y)
		for x in l:
			_canard(o, d, x[0], x[1], x[2], t)

func _nage(d: Dictionary, t: float) -> Vector2:
	## Une promenade paresseuse, avec des haltes.
	var a: float = d["ph"] + t * 0.16 + 0.32 * sin(t * 0.45 + d["ph"])
	return d["o"] + Vector2(cos(a) * d["r"] + 9.0 * sin(t * 0.21), (sin(a) * d["r"] + 7.0 * sin(t * 0.33 + d["ph"])) * 0.5)

func _canard(o: CanvasItem, d: Dictionary, p: Vector2, v: Vector2, i: int, t: float) -> void:
	## Le mâle devant, la cane derrière, et les petits à la file.
	var petit := i > 1
	var k := (0.42 + 0.03 * (i % 2)) if petit else 0.86
	var sens := 1.0 if v.x >= 0 else -1.0
	var pente := v.y / maxf(0.01, absf(v.x))
	var ligne := 0 if pente > 0.28 else (2 if pente < -0.28 else 1)
	var vite := clampf(v.length() / 1.2, 0.0, 1.0)
	var image := int(t * (3.0 + 2.0 * vite) + i * 1.7) % 4
	var cycle := fposmod(t + i * 5.3 + d["ph"] * 7.0, 23.0)
	if not petit and cycle < 2.6:
		image = 4  # la tête sous l'eau
	elif not petit and cycle > 12.0 and cycle < 13.0:
		image = 5 + int(t * 9.0) % 2  # il s'ébroue
	var u := v.normalized()
	for c in 2:
		var h := fposmod(t * 0.7 + c * 0.5 + i * 0.3, 1.0)
		var q := p - u * (9.0 + 22.0 * h) * k
		var n := u.orthogonal() * (4.0 + 9.0 * h) * k
		o.draw_line(q + n, q + n - u * 7.0 * k, Color(1, 1, 1, 0.34 * vite * (1.0 - h)), 1.3)
		o.draw_line(q - n, q - n - u * 7.0 * k, Color(1, 1, 1, 0.34 * vite * (1.0 - h)), 1.3)
	if image >= 4:
		monde._ellipse(o, p, (9.0 + 14.0 * fposmod(t * 0.9, 1.0)) * k, Color(1, 1, 1, 0.4 * (1.0 - fposmod(t * 0.9, 1.0))), 1.3)
	o.draw_set_transform(p + Vector2(0, 0.7 * sin(t * 1.7 + i)), 0, Vector2(k * sens, k))
	o.draw_texture_rect_region(Style.image("canard" if i == 0 else "cane"), Rect2(-32, -38, 64, 56), Rect2(image * 128, ligne * 112, 128, 112), Color(1.25, 1.12, 0.62) if petit else Color.WHITE)
	o.draw_set_transform(Vector2.ZERO)

func dessiner_ciel(o: CanvasItem) -> void:
	var t := monde.temps
	for d in (_papillons if monde.ciel.calme() else []):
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
