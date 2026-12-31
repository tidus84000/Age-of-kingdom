class_name Minicarte
extends Control

var partie: Partie
var hud: Hud
var touches := 0  # suivi par le didacticiel
var _t := 0.0
var _t_mer := 0.0
var _mer: ImageTexture

func _init() -> void:
	custom_minimum_size = Vector2(236, 126)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _process(dt: float) -> void:
	_t += dt
	_t_mer -= dt
	if _t_mer <= 0 and not partie.sim.mers.is_empty():
		_t_mer = 2.0
		var img := Image.create(partie.sim.n, partie.sim.n, false, Image.FORMAT_RGBA8)
		for p in partie.sim.eau:
			if partie.monde.a_explore(p):
				img.set_pixel(p.x, p.y, Color(0.16, 0.42, 0.58))
		if _mer:
			_mer.update(img)
		else:
			_mer = ImageTexture.create_from_image(img)
	if _t > 0.12:
		_t = 0
		queue_redraw()

func _k() -> float:
	return minf((size.x - 12) / (partie.sim.n * 96.0), (size.y - 12) / (partie.sim.n * 48.0))

func _pt(p: Vector2) -> Vector2:
	return Vector2(size.x / 2, 6) + p * _k()

func _draw() -> void:
	var n := partie.sim.n
	var pts := PackedVector2Array()
	var uv := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	for q in uv:
		pts.append(_pt(Monde.vers_ecran(q.x * n * 1000, q.y * n * 1000)))
	draw_colored_polygon(pts, Color("14100d"))
	draw_polygon(pts, PackedColorArray([Color("8f9668")]), uv, partie.monde._tex_vue)
	if _mer:
		draw_polygon(pts, PackedColorArray([Color.WHITE]), uv, _mer)
	pts.append(pts[0])
	draw_polyline(pts, Style.BORD, 3, true)
	var s := partie.sim
	for g in s.gisements:
		if g.type == "matiere":  # signalée dès l'arrivée : c'est un but, pas une découverte
			var c0 := _pt(Monde.vers_ecran(g.x, g.y))
			draw_circle(c0, 5.5, Color("1a1030"))
			draw_circle(c0, 3.5, Color("b388ff"))
			continue
		if partie.monde.a_explore(Vector2i(g.cx, g.cy)):
			var c := Color("3d6b35")
			if g.type != "arbre":
				c = {"rocher": Color("d0d3d6"), "minerai": Color("c47a45"), "filon": Color("ffd24a"), "petrole": Color("101014"), "nappe": Color("101014"), "coffre": Color("fff2a0"), "epave": Color("8a5a3a"), "debris": Color("a8794a"), "flottant": Color("a8794a")}.get(g.type, Color("d8485a"))
			draw_rect(Rect2(_pt(Monde.vers_ecran(g.x, g.y)) - Vector2(1.5, 1), Vector2(3, 2)), c)
	for l in s.batiments + s.unites:
		for e in l:
			if partie.monde.est_visible(e):
				var r: float = 2.0 if e.genre == Entite.UNITE else 1.5 + e.taille * 1.3
				var p := _pt(Monde.vers_ecran(e.x, e.y))
				draw_circle(p, r + 1, Color("1f1611"))
				draw_circle(p, r, partie.monde.couleur(e.joueur) if e.joueur >= 0 else Color("7a4f33"))
	var t := partie.taille_ecran() / partie.zoom
	var rect := Rect2(_pt(partie.centre - t / 2), t * _k())
	draw_rect(rect.intersection(Rect2(Vector2.ZERO, size)), Color.WHITE, false, 2)
	for q in Mission.nuages(s):
		draw_set_transform(_pt(Monde.vers_ecran(q[0], q[1])), 0, Vector2(1, 0.5))
		draw_circle(Vector2.ZERO, q[2] / 1000.0 * 68.0 * _k(), Color(0.55, 0.9, 0.2, 0.45))
		draw_set_transform(Vector2.ZERO)
	var ilin := Mission.vip(s)
	if ilin:
		draw_circle(_pt(Monde.vers_ecran(ilin.x, ilin.y)), 4.5, Color.WHITE)
		draw_circle(_pt(Monde.vers_ecran(ilin.x, ilin.y)), 3, Style.OCRE)
	for lieu in Mission.lieux(s):
		var l := _pt(Monde.vers_ecran(lieu.x * 1000, lieu.y * 1000))
		if not s.unites[partie.moi].is_empty():
			var u: Entite = s.unites[partie.moi][0]
			draw_dashed_line(_pt(Monde.vers_ecran(u.x, u.y)), l, Style.OCRE, 2, 5)
		draw_circle(l, 5, Style.OCRE)
	if hud.alerte_t > 0:
		draw_arc(_pt(Monde.vers_ecran(hud.alerte.x, hud.alerte.y)), 6 + fmod(hud.alerte_t, 1.0) * 14, 0, TAU, 20, Style.ROUGE, 3, true)

func _gui_input(ev: InputEvent) -> void:
	if (ev is InputEventScreenTouch and ev.pressed) or ev is InputEventScreenDrag:
		partie.elan = Vector2.ZERO
		touches += 1
		partie.centre = (ev.position - Vector2(size.x / 2, 6)) / _k()
		accept_event()
