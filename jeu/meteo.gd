class_name Meteo
extends Node2D
## Dessine le ciel de la partie : lumière du jour, nuit, nuages, pluie, neige, brouillard, éclairs.
## Les règles sont dans sim/climat.gd ; ici, rien n'a d'effet sur la partie.

static var active := true

const NUIT := Color(0.42, 0.50, 0.76)
const CREPUSCULE := Color(1.10, 0.84, 0.66)
const GRIS := Color(0.80, 0.84, 0.90)

var monde: Monde
var nuit := 0.0
var couche := {"nuages": 0.0, "brume": 0.0, "pluie": 0.0, "neige": 0.0}
var teinte := Color.WHITE
var _tapis := 0.0  # neige au sol
var _mouille := 0.0
var _eclair := 0.0
var _foudre := 6.0
var _tonnerre := -1.0
var _calques: Array = []
var _sol: ShaderMaterial
var _halo: GradientTexture2D
var _neuf := true
var _givre: ShaderMaterial
var _pose := 0.0

func preparer(m: Monde, sol: ShaderMaterial, calques: Array) -> void:
	monde = m
	_sol = sol
	_calques = calques
	var s := ShaderMaterial.new()
	s.shader = load("res://jeu/meteo.gdshader")
	s.set_shader_parameter("bruit", sol.get_shader_parameter("bruit"))
	material = s
	_givre = ShaderMaterial.new()
	_givre.shader = load("res://jeu/givre.gdshader")
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.09), Color(1, 1, 1, 0)])
	_halo = GradientTexture2D.new()
	_halo.gradient = g
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5)
	_halo.fill_to = Vector2(1.0, 0.5)
	_halo.width = 128
	_halo.height = 128

func calme() -> bool:
	## Oiseaux et papillons ne sortent que de jour et au sec.
	return nuit < 0.4 and couche["pluie"] + couche["neige"] < 0.2

func avancer(dt: float) -> void:
	var s := monde.sim
	if s.climat == 0:
		return
	var t := s.meteo
	var but := {"nuages": [0.0, 1.0, 0.7, 1.0, 0.0, 0.4][t], "brume": [0.0, 0.0, 0.10, 0.18, 1.0, 0.15][t], "pluie": [0.0, 0.0, 0.62, 1.0, 0.0, 0.0][t], "neige": 1.0 if t == Climat.NEIGE else 0.0}
	var pas := 1000.0 if _neuf else dt
	for k in couche:
		couche[k] = move_toward(couche[k], but[k], pas / 7.0)
	nuit = move_toward(nuit, Climat.obscurite(s.tour) / 100.0, pas / 3.0)
	_mouille = move_toward(_mouille, 1.0 if couche["pluie"] > 0.3 else 0.0, pas / (12.0 if couche["pluie"] > 0.3 else 45.0))
	_tapis = move_toward(_tapis, 1.0 if couche["neige"] > 0.5 else 0.0, pas / (35.0 if couche["neige"] > 0.5 else 70.0))
	_neuf = false
	Son.doser_ciel(couche["pluie"], nuit, dt)
	_orage(dt, t == Climat.ORAGE and couche["pluie"] > 0.8)
	visible = active and (couche.values().any(func(v): return v > 0.01) or _eclair > 0.01)
	var w := 4.0 * nuit * (1.0 - nuit)
	teinte = Color.WHITE.lerp(NUIT, nuit * (1.0 - 0.15 * _tapis)) * Color.WHITE.lerp(CREPUSCULE, w * (1.0 - couche["pluie"]))
	teinte *= Color.WHITE.lerp(GRIS, maxf(couche["pluie"], maxf(0.5 * couche["nuages"], 0.4 * couche["brume"])))
	teinte = teinte.lerp(Color(1.15, 1.2, 1.3), _eclair * 0.6)
	teinte.a = 1.0
	if not active:
		teinte = Color.WHITE
	for c in _calques:
		c.modulate = teinte
	monde._semis.modulate.a = 1.0 - (0.65 * _tapis if active else 0.0)
	monde._sous.modulate = teinte.lerp(Color.WHITE, 0.45)
	for x in [["neige", _tapis], ["mouille", _mouille], ["nuit", nuit]]:
		_sol.set_shader_parameter(x[0], x[1] if active else 0.0)
	_givrer(dt)
	if visible:
		var m: ShaderMaterial = material
		for k in couche:
			m.set_shader_parameter(k, couche[k])
		m.set_shader_parameter("eclair", _eclair)
		m.set_shader_parameter("nuit", nuit)
		m.set_shader_parameter("zoom", monde.scale.x)
		queue_redraw()

func _givrer(dt: float) -> void:
	## Arbres, rochers et toits blanchissent eux aussi.
	_givre.set_shader_parameter("neige", _tapis if active else 0.0)
	_givre.set_shader_parameter("teinte", Vector3(teinte.r, teinte.g, teinte.b))
	_pose -= dt
	if _pose > 0 or (_tapis <= 0.0 and _pose > -1.0 and couche["neige"] <= 0.0):
		return
	_pose = 0.5
	var fixe := _tapis > 0.0
	for id in monde.vues:
		var v: Dictionary = monde.vues[id]
		var e: Entite = monde.sim.ents.get(id)
		if e == null or not v.has("base") or e.genre == Entite.UNITE or not is_instance_valid(v["base"]):
			continue
		if fixe and v["base"].material == null:
			v["base"].material = _givre
		elif not fixe and v["base"].material == _givre:
			v["base"].material = null

func _orage(dt: float, gronde: bool) -> void:
	_eclair = maxf(0.0, _eclair - dt * (2.2 if _eclair < 0.55 else 5.0))
	if _tonnerre > 0:
		_tonnerre -= dt
		if _tonnerre <= 0:
			Son.jouer("tonnerre_%d" % (randi() % 3), randf_range(-9, -3), 0)
	if not gronde:
		return
	_foudre -= dt
	if _foudre <= 0:
		# Souvent deux éclats rapprochés
		_eclair = randf_range(0.7, 1.0)
		_foudre = 0.22 if randf() < 0.45 else randf_range(5, 14)
		if _tonnerre <= 0:
			_tonnerre = randf_range(0.3, 2.2)

func _draw() -> void:
	var r := monde.ecran.grow(4)
	var z := monde.scale.x
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var uv := PackedVector2Array()
	for p in pts:
		uv.append(p * z)
	draw_polygon(pts, PackedColorArray([Color.WHITE]), uv)

func _rond(n: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	n.draw_texture_rect(_halo, Rect2(p - Vector2(r, r * 0.56), Vector2(r, r * 0.56) * 2.0), false, c)

func dessiner_lueurs(n: CanvasItem) -> void:
	## Foyers, fenêtres et torches ; n est un calque additif.
	var k := smoothstep(0.35, 0.9, nuit)
	if k <= 0.0 or not active:
		return
	var s := monde.sim
	var zone := monde.ecran.grow(160)
	for l in s.batiments:
		for b in l:
			if not b.fini or b.type in Simulation.MURS or b.type == "champ" or not monde.est_visible(b):
				continue
			var p := Monde.vers_ecran(b.x, b.y)
			if not zone.has_point(p):
				continue
			var age: int = s.joueurs[b.joueur]["age"]
			var feu := age < 5
			var f := 1.0 + (0.10 * sin(monde.temps * 7.0 + b.id) + 0.06 * sin(monde.temps * 17.0 + b.id * 3) if feu else 0.0)
			var c := Color(1.0, 0.52, 0.18) if feu else (Color(1.0, 0.72, 0.38) if age < 8 else Color(0.45, 0.78, 1.0))
			var r: float = 62.0 + 46.0 * b.taille
			_rond(n, p, r * f, c * Color(1, 1, 1, 0.50 * k))
			_rond(n, p + Vector2(0, 6), r * 0.5 * f, c.lerp(Color.WHITE, 0.25) * Color(1, 1, 1, 0.20 * k))
	for j in s.joueurs.size():
		var torche := Color(1.0, 0.58, 0.25) if s.joueurs[j]["age"] < 6 else Color(0.75, 0.85, 1.0)
		for u in s.unites[j]:
			if u.abri > 0 or not monde.est_visible(u):
				continue
			var p := monde.pos(u)
			if zone.has_point(p):
				_rond(n, p + Vector2(0, -10), 46.0 + 3.0 * sin(monde.temps * 9.0 + u.id), torche * Color(1, 1, 1, 0.30 * k))
	for x in monde._brulants:
		_rond(n, x[0], 190.0 + 50.0 * x[1], Color(1.0, 0.42, 0.12, 0.55 * k))

func dessiner_gouttes(n: CanvasItem) -> void:
	## Impacts de pluie au sol et sur l'eau.
	if couche["pluie"] < 0.1 or not active:
		return
	var r := monde.ecran
	var pas := monde.temps * 2.4
	for i in int(46 * couche["pluie"]):
		var t := pas + i * 0.618
		var c := floorf(t)
		var f := t - c
		var q := r.position + r.size * Vector2(fposmod(sin(c * 12.9898 + i * 78.233) * 43758.5453, 1.0), fposmod(sin(c * 39.346 + i * 11.135) * 24634.6345, 1.0))
		monde._ellipse(n, q, 2.0 + 9.0 * f, Color(0.85, 0.92, 1.0, 0.42 * (1.0 - f)), 1.2)

class Cadran extends Button:
	## Petit ciel en haut à droite : course du soleil et de la lune, et temps qu'il fait.
	var partie: Partie
	var _temps := -1
	var _noir := false
	var _pas := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(66, 62)
		focus_mode = FOCUS_NONE

	func _ready() -> void:
		visible = partie.sim.climat == 1
		pressed.connect(func(): partie.hud.message(texte()))

	func texte() -> String:
		var s := partie.sim
		var n := Climat.obscurite(s.tour) >= 50
		var e: String = Climat.EFFETS[s.meteo]
		return "%s, %s%s" % ["Nuit : on voit moins loin" if n else "Jour", Climat.NOMS[s.meteo].to_lower(), " : " + e if e != "" else ""]

	func _process(dt: float) -> void:
		var s := partie.sim
		if s.climat == 0:
			return
		var n := Climat.obscurite(s.tour) >= 50
		if _temps >= 0 and n != _noir:
			partie.hud.message("La nuit tombe : on voit moins loin" if n else "Le jour se lève")
		if _temps >= 0 and s.meteo != _temps and Climat.EFFETS[s.meteo] != "":
			partie.hud.message("%s : %s" % [Climat.NOMS[s.meteo], Climat.EFFETS[s.meteo]])
		_noir = n
		_temps = s.meteo
		_pas -= dt
		if _pas <= 0:
			_pas = 0.2
			queue_redraw()

	func _draw() -> void:
		var s := partie.sim
		var c := size / 2
		var o := Climat.obscurite(s.tour) / 100.0
		draw_circle(c, 24, Color("5fa8d8").lerp(Color("16203c"), o).lerp(Color("e08a4c"), 1.6 * o * (1.0 - o)), true, -1, true)
		var h := Climat.heure(s.tour)
		var debut := Climat.SOIR + 200 if o >= 0.5 else -150
		var duree := 1450.0 if o >= 0.5 else 3350.0
		if o >= 0.5:
			for e in [Vector2(-12, -8), Vector2(9, -13), Vector2(2, 3), Vector2(14, 1), Vector2(-5, -16)]:
				draw_circle(c + e, 1.1, Color(1, 1, 1, 0.8))
		var a := PI * clampf((h - debut) / duree, 0.04, 0.96) if h >= debut else 0.1
		var p := c + Vector2(-cos(a) * 15, 8 - sin(a) * 17)
		if o >= 0.5:
			draw_circle(p, 7, Color("eef0f4"), true, -1, true)
			draw_circle(p + Vector2(3.4, -2), 6, Color("16203c"), true, -1, true)
		else:
			draw_circle(p, 7.5, Color("ffd65a"), true, -1, true)
		if s.meteo != Climat.BEAU:
			var g := Color("f2f5f8") if s.meteo in [Climat.NUAGEUX, Climat.NEIGE] else Color("a9b4c0")
			if s.meteo == Climat.BROUILLARD:
				for i in 4:
					draw_line(c + Vector2(-16 + 3 * (i % 2), 1 + 5 * i), c + Vector2(13 + 3 * (i % 2), 1 + 5 * i), Color(0.9, 0.93, 0.96, 0.9), 2.6, true)
			else:
				for x in [[-9, 5, 6], [0, 1, 8], [9, 5, 6]]:
					draw_circle(c + Vector2(x[0], x[1]), x[2], g, true, -1, true)
				draw_rect(Rect2(c + Vector2(-9, 4), Vector2(18, 7)), g)
			if s.meteo in [Climat.PLUIE, Climat.ORAGE]:
				for i in 3:
					draw_line(c + Vector2(-8 + 8 * i, 13), c + Vector2(-10 + 8 * i, 20), Color("8fd0ff"), 2.4, true)
			if s.meteo == Climat.ORAGE:
				draw_colored_polygon(PackedVector2Array([c + Vector2(3, 6), c + Vector2(-4, 15), c + Vector2(0, 15), c + Vector2(-3, 23), c + Vector2(6, 12), c + Vector2(2, 12)]), Color("ffd65a"))
			if s.meteo == Climat.NEIGE:
				for i in 3:
					draw_circle(c + Vector2(-8 + 8 * i, 16 + 2 * (i % 2)), 2.1, Color.WHITE, true, -1, true)
		draw_arc(c, 24, 0, TAU, 40, Color(Style.OCRE, 0.85), 2, true)
