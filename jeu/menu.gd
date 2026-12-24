class_name Menu
extends Control
## Écran d'accueil et préparation de la partie.

signal lancer(civ: String, adverse: String, niveau: int)
signal continuer

var civ := "europe"
var adverse := "hasard"
var niveau := 2
var _page: Control
var _nom_page := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Style.theme()
	var c := ConfigFile.new()
	if c.load("user://choix.cfg") == OK:
		civ = c.get_value("choix", "civ", civ)
		niveau = c.get_value("choix", "niveau", niveau)
		if not Donnees.civilisations.has(civ):
			civ = "europe"
	accueil()

func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _nom_page == "Preparation":
			accueil()
		else:
			get_tree().quit()

func _draw() -> void:
	# Crépuscule sur la steppe
	var t := size
	var haut := Color("22314f")
	var milieu := Color("c8683a")
	var bas := Color("f0b45a")
	var h := t.y * 0.72
	draw_polygon([Vector2(0, 0), Vector2(t.x, 0), Vector2(t.x, h * 0.62), Vector2(0, h * 0.62)], [haut, haut, milieu, milieu])
	draw_polygon([Vector2(0, h * 0.62), Vector2(t.x, h * 0.62), Vector2(t.x, h), Vector2(0, h)], [milieu, milieu, bas, bas])
	draw_circle(Vector2(t.x * 0.72, h * 0.72), 62, Color("fff2d0"))
	for k in 2:
		var pts := PackedVector2Array([Vector2(0, t.y)])
		for i in 41:
			var x := t.x * i / 40.0
			pts.append(Vector2(x, h - 34 + k * 64 + sin(i * 0.33 + k * 2) * 26 + sin(i * 0.9 + k) * 9))
		pts.append(t)
		draw_colored_polygon(pts, Color("5b3a2c") if k == 0 else Color("33231b"))
	if _nom_page == "Accueil":
		_dessin("foyer_0", Vector2(t.x * 0.77, t.y * 0.86), 1.75)
		_dessin("arbre_1", Vector2(t.x * 0.95, t.y * 0.83), 1.6)
		_dessin("mammouth", Vector2(t.x * 0.53, t.y * 0.90), 1.5)
		_dessin("lancier", Vector2(t.x * 0.655, t.y * 0.96), 1.7)
		_dessin("massier", Vector2(t.x * 0.89, t.y * 0.97), 1.7)

func _dessin(nom: String, p: Vector2, k: float) -> void:
	var f: Array = Monde.fiches()[nom]
	for n in [nom, nom + "_e"]:
		var i := Style.image(n)
		if i:
			draw_texture_rect_region(i, Rect2(p - Vector2(f[2], f[3]) * k, Vector2(f[0], f[1]) * k), Rect2(0, 0, f[0] * 2, f[1] * 2),
				Color.WHITE if n == nom else Color(Donnees.civilisations[civ]["couleur"]))

func _nouvelle_page(nom: String) -> MarginContainer:
	if _page:
		_page.hide()
		_page.queue_free()
	var m := MarginContainer.new()
	_nom_page = nom
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var z := Style.marges()
	m.add_theme_constant_override("margin_left", int(z.x) + 20)
	m.add_theme_constant_override("margin_right", int(z.z) + 20)
	m.add_theme_constant_override("margin_top", int(z.y) + 8)
	m.add_theme_constant_override("margin_bottom", int(z.w) + 8)
	add_child(m)
	_page = m
	queue_redraw()
	return m

func accueil() -> void:
	var m := _nouvelle_page("Accueil")
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = SIZE_SHRINK_BEGIN
	v.add_theme_constant_override("separation", 14)
	m.add_child(v)
	var t := Style.etiquette("Age of\nKingdom", 104, Style.CREME, Style.titre)
	t.add_theme_constant_override("line_spacing", -26)
	t.add_theme_color_override("font_outline_color", Style.FOND)
	t.add_theme_constant_override("outline_size", 16)
	v.add_child(t)
	var s := Style.etiquette("De la pierre aux étoiles", 26, Style.OCRE)
	s.add_theme_color_override("font_outline_color", Style.FOND)
	s.add_theme_constant_override("outline_size", 8)
	v.add_child(s)
	var suite := FileAccess.file_exists("user://partie.sav")
	if suite:
		v.add_child(Style.bouton("Continuer la partie", func(): continuer.emit(), Vector2(400, 88), true))
	v.add_child(Style.bouton("Nouvelle partie", preparation, Vector2(400, 88), not suite))

func preparation() -> void:
	var m := _nouvelle_page("Preparation")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(h)
	# Liste des civilisations
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	h.add_child(g)
	for id in Donnees.civilisations:
		var c: Dictionary = Donnees.civilisations[id]
		var b := Style.bouton("", func():
			civ = id
			preparation(), Vector2(276, 0))
		b.size_flags_vertical = SIZE_EXPAND_FILL
		if id == civ:
			b.add_theme_stylebox_override("normal", Style.boite(Color("6b4a30"), Style.OCRE, 4))
			b.add_theme_stylebox_override("hover", Style.boite(Color("6b4a30"), Style.OCRE, 4))
		var bh := HBoxContainer.new()
		bh.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 10)
		bh.add_theme_constant_override("separation", 12)
		bh.mouse_filter = MOUSE_FILTER_IGNORE
		bh.add_child(Style.portrait(["massier", "lancier", "frondeur"][g.get_child_count() % 3], 88, Color(c["couleur"])))
		var bv := VBoxContainer.new()
		bv.alignment = BoxContainer.ALIGNMENT_CENTER
		bv.mouse_filter = MOUSE_FILTER_IGNORE
		bv.add_child(Style.etiquette(c["nom"], 25, Style.CREME, Style.titre))
		bv.add_child(Style.etiquette(c["devise"], 18, Style.GRIS))
		bh.add_child(bv)
		b.add_child(bh)
		g.add_child(b)
	# Fiche
	var d: Dictionary = Donnees.civilisations[civ]
	var p := PanelContainer.new()
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", Style.boite(Style.PANNEAU, Color(d["couleur"]), 3, 18, 20))
	h.add_child(p)
	var f := VBoxContainer.new()
	f.add_theme_constant_override("separation", 9)
	p.add_child(f)
	f.add_child(Style.etiquette("%s, %s" % [d["nom"], d["devise"].to_lower()], 42, Style.OCRE, Style.titre))
	for x in d["forces"]:
		f.add_child(Style.etiquette("+  " + x, 27, Style.VERT))
	for x in d["faiblesses"]:
		f.add_child(Style.etiquette("−  " + x, 27, Style.ROUGE))
	for x in [["Plus tard dans l'histoire", d["avenir"]], ["Et dans la fiction", d["fiction"]]]:
		f.add_child(Style.etiquette(x[0], 22, Style.GRIS))
		var l := Style.etiquette(x[1], 25)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		f.add_child(l)
	var ligne := HBoxContainer.new()
	ligne.alignment = BoxContainer.ALIGNMENT_CENTER
	ligne.size_flags_vertical = SIZE_EXPAND_FILL
	ligne.add_theme_constant_override("separation", 22)
	for t in ["villageois", "massier", "lancier", "frondeur", "foyer"]:
		ligne.add_child(Style.portrait(t, 110 if t != "foyer" else 170, Color(d["couleur"])))
	f.add_child(ligne)
	# Adversaire et lancement
	var a := HBoxContainer.new()
	a.add_theme_constant_override("separation", 8)
	v.add_child(a)
	a.add_child(Style.bouton("Retour", accueil, Vector2(120, 80)))
	for i in range(1, 6):
		var b := Style.bouton(Bot.REGLAGES[i]["nom"], func():
			niveau = i
			preparation(), Vector2(126, 80))
		b.add_theme_font_size_override("font_size", 20)
		if i == niveau:
			b.add_theme_stylebox_override("normal", Style.boite(Color("6b4a30"), Style.OCRE, 4))
			b.add_theme_stylebox_override("hover", Style.boite(Color("6b4a30"), Style.OCRE, 4))
		a.add_child(b)
	var nom_adv: String = "au hasard" if adverse == "hasard" else Donnees.civilisations[adverse]["nom"]
	var ba := Style.bouton("Contre :\n" + nom_adv, _adversaire_suivant, Vector2(180, 80))
	ba.add_theme_font_size_override("font_size", 20)
	a.add_child(ba)
	var go := Style.bouton("Jouer", _jouer, Vector2(200, 80), true)
	go.add_theme_font_size_override("font_size", 32)
	go.add_theme_font_override("font", Style.titre)
	go.size_flags_horizontal = SIZE_EXPAND_FILL
	a.add_child(go)

func _adversaire_suivant() -> void:
	var l: Array = ["hasard"] + Donnees.civilisations.keys()
	adverse = l[(l.find(adverse) + 1) % l.size()]
	preparation()

func _jouer() -> void:
	var c := ConfigFile.new()
	c.set_value("choix", "civ", civ)
	c.set_value("choix", "niveau", niveau)
	c.save("user://choix.cfg")
	var autres: Array = Donnees.civilisations.keys().filter(func(x): return x != civ)
	lancer.emit(civ, autres.pick_random() if adverse == "hasard" else adverse, niveau)
