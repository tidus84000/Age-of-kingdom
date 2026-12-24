class_name Style
extends RefCounted
## Couleurs, polices et petits fabricants de composants d'interface.

const FOND := Color("14110d")
const PANNEAU := Color("1e1a15ee")
const BORD := Color("7a6238")
const OCRE := Color("e3b655")
const CREME := Color("efe4cc")
const GRIS := Color("b3a78f")
const ROUGE := Color("e2745c")
const VERT := Color("9ccf74")

static var titre: Font = load("res://assets/polices/Cinzel.woff2")
static var texte: Font = load("res://assets/polices/Nunito.woff2")
static var _images := {}

static func image(nom: String) -> Texture2D:
	if not _images.has(nom):
		var c := "res://assets/sprites/%s.webp" % nom
		_images[nom] = load(c) if ResourceLoader.exists(c) else null
	return _images[nom]

static func boite(fond: Color, bord := BORD, ep := 2, rayon := 7, marge := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(ep)
	s.set_corner_radius_all(rayon)
	s.set_content_margin_all(marge)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 3
	return s

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = texte
	t.default_font_size = 22
	t.set_color("font_color", "Label", CREME)
	t.set_stylebox("panel", "PanelContainer", boite(PANNEAU))
	t.set_stylebox("normal", "Button", boite(Color("332b20f2"), Color("7a6238")))
	t.set_stylebox("hover", "Button", boite(Color("332b20f2"), Color("7a6238")))
	t.set_stylebox("pressed", "Button", boite(Color("55452cf5"), OCRE))
	t.set_stylebox("hover_pressed", "Button", boite(Color("55452cf5"), OCRE, 3))
	t.set_stylebox("disabled", "Button", boite(Color("221e18e6"), Color("453b2a")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for e in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(e, "Button", CREME)
	t.set_color("font_disabled_color", "Button", Color("8d7c69"))
	return t

static func etiquette(s: String, taille := 22, coul := CREME, police: Font = null) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", coul)
	if police:
		l.add_theme_font_override("font", police)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func bouton(s: String, action: Callable, mini := Vector2(84, 76), principal := false) -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = mini
	b.focus_mode = Control.FOCUS_NONE
	if principal:
		for e in ["normal", "hover"]:
			b.add_theme_stylebox_override(e, boite(OCRE, Color("ffe3a0")))
		b.add_theme_stylebox_override("pressed", boite(Color("d8a436"), Color("ffe3a0")))
		for e in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(e, Color("2b1a10"))
	b.pressed.connect(func():
		Son.jouer("clic")
		action.call())
	return b

static func icone(nom: String, taille: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = image(nom)
	r.custom_minimum_size = Vector2(taille, taille)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func portrait(type: String, taille: float, couleur: Color, age := 0) -> Control:
	## Image d'une unité ou d'un bâtiment, teintée à la couleur du joueur.
	var nom := Monde.apparence(type, age)
	var c := Control.new()
	c.custom_minimum_size = Vector2(taille, taille)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for couche in [nom, nom + "_e"]:
		var t := image(couche)
		if t == null:
			continue
		var a := AtlasTexture.new()
		a.atlas = t
		var f: Array = Monde.fiches()[nom]
		var l := t.get_width() / int(f[4])
		var h := t.get_height() / int(f[5])
		# Vue de face (première ligne), cadrée sur le sujet et pas sur son ombre
		if f[4] > 1 and l < 200:
			a.region = Rect2(f[2] * 2 - 38, f[3] * 2 - 108, 84, 118)
		elif f[4] > 1:
			a.region = Rect2(l * 0.06, h * 0.1, l * 0.84, h * 0.86)
		else:
			a.region = Rect2(l * 0.05, h * 0.06, l * 0.84, h * 0.86)
		var r := TextureRect.new()
		r.texture = a
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if couche != nom:
			r.modulate = couleur
		c.add_child(r)
	return c

static func marges() -> Vector4:
	## Encoches et coins arrondis : gauche, haut, droite, bas en unités d'interface.
	var m := Vector4(14, 10, 14, 10)
	var f := Vector2(DisplayServer.window_get_size())
	if not OS.has_feature("mobile") or f.y <= 0:
		return m
	var z := DisplayServer.get_display_safe_area()
	var k := 720.0 / f.y
	m.x = maxf(m.x, z.position.x * k)
	m.y = maxf(m.y, z.position.y * k)
	m.z = maxf(m.z, (f.x - z.end.x) * k)
	m.w = maxf(m.w, (f.y - z.end.y) * k)
	return m
