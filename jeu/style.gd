class_name Style
extends RefCounted
## Couleurs, polices et petits fabricants de composants d'interface.

const FOND := Color("1f1611")
const PANNEAU := Color("2c2019f0")
const BORD := Color("6e4f35")
const OCRE := Color("f2c14e")
const CREME := Color("f6ead2")
const GRIS := Color("c4b196")
const ROUGE := Color("f07a63")
const VERT := Color("8fdc6a")

static var titre: Font = load("res://assets/polices/LilitaOne.woff2")
static var texte: Font = load("res://assets/polices/Nunito.woff2")
static var _images := {}

static func image(nom: String) -> Texture2D:
	if not _images.has(nom):
		var c := "res://assets/sprites/%s.png" % nom
		_images[nom] = load(c) if ResourceLoader.exists(c) else null
	return _images[nom]

static func boite(fond: Color, bord := BORD, ep := 2, rayon := 14, marge := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(ep)
	s.set_corner_radius_all(rayon)
	s.set_content_margin_all(marge)
	return s

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = texte
	t.default_font_size = 22
	t.set_color("font_color", "Label", CREME)
	t.set_stylebox("panel", "PanelContainer", boite(PANNEAU))
	t.set_stylebox("normal", "Button", boite(Color("4a3425"), Color("8a6543")))
	t.set_stylebox("hover", "Button", boite(Color("4a3425"), Color("8a6543")))
	t.set_stylebox("pressed", "Button", boite(Color("6b4a30"), OCRE))
	t.set_stylebox("hover_pressed", "Button", boite(Color("6b4a30"), OCRE, 3))
	t.set_stylebox("disabled", "Button", boite(Color("2f2520"), Color("4a3a2e")))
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
	var nom := type
	if type == "villageois":
		nom = "villageois_0"
	elif Donnees.batiments.has(type):
		nom = "%s_%d" % [type, age]
	var c := Control.new()
	c.custom_minimum_size = Vector2(taille, taille)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for couche in [nom, nom + "_e"]:
		var t := image(couche)
		if t == null:
			continue
		var a := AtlasTexture.new()
		a.atlas = t
		var n: int = Monde.fiches()[nom][4]
		a.region = Rect2(0, 0, t.get_width() / n, t.get_height())
		if n > 1 and type != "mammouth":
			a.region = Rect2(36, 26, 100, 136)  # cadrage serré sur le personnage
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
