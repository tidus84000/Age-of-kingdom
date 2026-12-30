class_name Style
extends RefCounted
## Couleurs, polices et petits fabricants de composants d'interface.

const FOND := Color("0d1319")
const PANNEAU := Color("121a22eb")
const TUILE := Color("222d39e6")
const CHOISI := Color("4b3e1cf0")
const BORD := Color(1, 1, 1, 0.11)
const OCRE := Color("ffc44d")
const CREME := Color("f3f6f9")
const GRIS := Color("a3b2c0")
const ROUGE := Color("ff7f6b")
const VERT := Color("7fdc93")

static var logo: Font = load("res://assets/polices/Cinzel.woff2")
static var titre: Font = _gras()
static var texte: Font = load("res://assets/polices/Nunito.woff2")
static var _images := {}

static func _gras() -> Font:
	var f := FontVariation.new()
	f.base_font = load("res://assets/polices/Nunito.woff2")
	f.variation_embolden = 0.55
	f.spacing_glyph = 0
	return f

static func image(nom: String) -> Texture2D:
	if not _images.has(nom):
		var c := "res://assets/sprites/%s.webp" % nom
		_images[nom] = load(c) if ResourceLoader.exists(c) else null
	return _images[nom]

static func boite(fond: Color, bord := BORD, ep := 1, rayon := 14, marge := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(ep)
	s.set_corner_radius_all(rayon)
	s.set_content_margin_all(marge)
	s.corner_detail = 6
	s.shadow_color = Color(0, 0, 0, 0.22)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0, 2)
	return s

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = texte
	t.default_font_size = 22
	t.set_color("font_color", "Label", CREME)
	t.set_stylebox("panel", "PanelContainer", boite(PANNEAU))
	t.set_stylebox("normal", "Button", boite(TUILE))
	t.set_stylebox("hover", "Button", boite(TUILE))
	t.set_stylebox("pressed", "Button", boite(CHOISI, OCRE))
	t.set_stylebox("hover_pressed", "Button", boite(CHOISI, OCRE, 2))
	t.set_stylebox("disabled", "Button", boite(Color("18202890"), Color(1, 1, 1, 0.05)))
	# Curseurs
	var rail := boite(Color("33404dff"), BORD, 0, 6, 0)
	rail.content_margin_top = 6
	rail.content_margin_bottom = 6
	rail.shadow_size = 0
	var plein := rail.duplicate()
	plein.bg_color = OCRE
	t.set_stylebox("slider", "HSlider", rail)
	t.set_stylebox("grabber_area", "HSlider", plein)
	t.set_stylebox("grabber_area_highlight", "HSlider", plein)
	for e in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(e, "HSlider", _pastille())
	var fond := boite(Color("0a0f14e0"), BORD, 0, 6, 0)
	t.set_stylebox("background", "ProgressBar", fond)
	t.set_stylebox("fill", "ProgressBar", boite(OCRE, OCRE, 0, 6, 0))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for e in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(e, "Button", CREME)
	t.set_color("font_disabled_color", "Button", Color("66747f"))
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
			b.add_theme_stylebox_override(e, boite(OCRE, Color("ffe1a1")))
		b.add_theme_stylebox_override("pressed", boite(Color("e0a52f"), Color("ffe1a1")))
		for e in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(e, Color("20170a"))
		b.add_theme_font_override("font", titre)
	b.pressed.connect(func():
		Son.jouer("clic")
		action.call())
	return b

static func _pastille() -> ImageTexture:
	## Bouton rond des curseurs.
	if not _images.has("_pastille"):
		var n := 40
		var i := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length()
				i.set_pixel(x, y, Color(1, 1, 1, clampf(17.0 - d, 0, 1)))
		_images["_pastille"] = ImageTexture.create_from_image(i)
	return _images["_pastille"]

static func segments(choix: Array, actuel: int, f: Callable, l := 0.0) -> Control:
	## Rangée de choix exclusifs dans une seule capsule.
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", boite(Color("0a0f14c0"), BORD, 1, 16, 4))
	p.custom_minimum_size.x = l
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	p.add_child(h)
	var tous: Array = []
	var marquer := func(k: int):
		for i in tous.size():
			for e in ["normal", "hover"]:
				tous[i].add_theme_stylebox_override(e, boite(CHOISI, OCRE, 1, 12, 6) if i == k else StyleBoxEmpty.new())
	for i in choix.size():
		var b := bouton(choix[i], func():
			marquer.call(i)
			f.call(i), Vector2(0, 54))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 19)
		tous.append(b)
		h.add_child(b)
	marquer.call(actuel)
	return p

static func pas(valeur: String, f: Callable, l := 270.0) -> Control:
	## Valeur que l'on fait défiler : ‹ valeur ›. `f` reçoit -1 ou 1.
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", boite(Color("0a0f14c0"), BORD, 1, 16, 3))
	p.custom_minimum_size.x = l
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 0)
	p.add_child(h)
	for d in [-1, 0, 1]:
		if d == 0:
			var v := etiquette(valeur, 20)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.clip_text = true
			h.add_child(v)
		else:
			var b := bouton("‹" if d < 0 else "›", func(): f.call(d), Vector2(60, 56))
			b.add_theme_font_size_override("font_size", 34)
			for e in ["normal", "hover"]:
				b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
			b.add_theme_color_override("font_color", OCRE)
			h.add_child(b)
	return p

static func icone(nom: String, taille: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = image(nom)
	r.custom_minimum_size = Vector2(taille, taille)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static var peuple := "europe"  # architecture des vignettes de bâtiments

static func portrait(type: String, taille: float, couleur: Color, age := 0, civ := "") -> Control:
	## Image d'une unité ou d'un bâtiment, teintée à la couleur du joueur.
	var nom := Monde.demeure(Monde.apparence(type, age), civ if civ != "" else peuple)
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

static func chef(civ: String, taille: float) -> Control:
	## Portrait du dirigeant, sur un médaillon aux couleurs de son peuple.
	var p := PanelContainer.new()
	var c := Color(Donnees.civilisations[civ]["couleur"])
	var b := boite(c.lerp(FOND, 0.55), c, 2, 14, 0)
	p.add_theme_stylebox_override("panel", b)
	p.custom_minimum_size = Vector2(taille, taille)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(icone("chef_" + civ, taille))
	return p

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
