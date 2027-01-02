class_name Reglages
extends RefCounted
## Page de réglages, la même depuis l'accueil et pendant une partie.

const VOLUMES := [["Master", "Volume général", ""], ["Musique", "Musique", "Thèmes de chaque âge et tambours"], ["Combat", "Combats", "Armes, explosions, écroulements"],
	["Travail", "Travaux", "Haches, pioches, marteaux"], ["Voix", "Répliques", "Villageois, guerriers et récits"], ["Alertes", "Alertes et interface", "Cors, fins de chantier, touches"], ["Ambiance", "Nature", "Vent et oiseaux"]]
const ESSAIS := {"Master": "fini", "Combat": "combat/melee_3_0", "Travail": "bois_0", "Alertes": "cor_alerte"}

static func panneau(appliquer: Callable = Callable()) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 34)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var g := _colonne(h, "Son", 620)
	for x in VOLUMES:
		g.add_child(_curseur(x[0], x[1], x[2]))
	g.add_child(_segments("Repères au-dessus des bâtiments", ["Aucun", "Les miens", "Tous"], Monde.reperes, func(i): Monde.reperes = i))
	var d := _colonne(h, "Confort", 500)
	d.add_child(_bascule("Couper tout le son", "", not Son.actif, func(v):
		Son.actif = not v
		Son.appliquer()))
	d.add_child(_bascule("Baisser la musique quand on parle", "", Son.effacer_musique, func(v): Son.effacer_musique = v))
	d.add_child(_bascule("Tambours de bataille", "La musique s'emballe pendant les combats", Son.tambours, func(v): Son.tambours = v))
	d.add_child(_segments("Bavardage des unités", ["Discret", "Normal", "Pipelette"], Son.bavardage, func(i): Son.bavardage = i))
	d.add_child(_bascule("Langue de chaque peuple", "Villageois et soldats parlent la leur, sous-titrée", Son.langues, func(v): Son.langues = v))
	d.add_child(_bascule("Vibrations", "", Son.vibrations, func(v): Son.vibrations = v))
	d.add_child(_bascule("Météo et nuit à l'écran", "Pluie, neige et obscurité ; les règles du jeu ne changent pas", Meteo.active, func(v): Meteo.active = v))
	d.add_child(_bascule("Troupes nombreuses", "Plusieurs soldats par unité ; à couper si le jeu ralentit", Monde.troupes, func(v):
		Monde.troupes = v
		if appliquer.is_valid():
			appliquer.call()))
	return h

static func _colonne(h: Control, titre: String, l: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.custom_minimum_size.x = l
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(Style.etiquette(titre, 24, Style.OCRE, Style.titre))
	return v

static func _libelle(nom: String, aide: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(Style.etiquette(nom, 20))
	if aide != "":
		var a := Style.etiquette(aide, 15, Style.GRIS)
		v.add_child(a)
	return v

static func _curseur(bus: String, nom: String, aide: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.custom_minimum_size.y = 60
	var l := _libelle(nom, aide)
	l.custom_minimum_size.x = 262
	h.add_child(l)
	var c := HSlider.new()
	c.max_value = 100
	c.step = 5
	c.value = Son.volumes[bus]
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.custom_minimum_size = Vector2(200, 60)
	c.focus_mode = Control.FOCUS_NONE
	h.add_child(c)
	var n := Style.etiquette("%d %%" % c.value, 19, Style.GRIS)
	n.custom_minimum_size.x = 66
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(n)
	c.value_changed.connect(func(v):
		Son.volumes[bus] = int(v)
		Son.appliquer()
		n.text = "%d %%" % v if v > 0 else "Muet")
	c.drag_ended.connect(func(_x):
		Son.enregistrer_reglages()
		if ESSAIS.has(bus):
			Son.jouer(ESSAIS[bus])
		elif bus == "Voix":
			Son.villageois(randi(), "choisi", 0))
	return h

static func _ligne(nom: String, aide: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.custom_minimum_size.y = 56
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _libelle(nom, aide)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return h

static func _bascule(nom: String, aide: String, actif: bool, f: Callable) -> Control:
	var h := _ligne(nom, aide)
	var b := Bascule.new()
	b.button_pressed = actif
	b.toggled.connect(func(v):
		f.call(v)
		Son.jouer("clic")
		Son.enregistrer_reglages())
	h.add_child(b)
	return h

static func _segments(nom: String, choix: Array, actuel: int, f: Callable) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.add_child(Style.etiquette(nom, 20))
	v.add_child(Style.segments(choix, actuel, func(i):
		f.call(i)
		Son.enregistrer_reglages()))
	return v

class Bascule extends Button:
	## Interrupteur à glissière.
	var _x := 0.0

	func _init() -> void:
		toggle_mode = true
		custom_minimum_size = Vector2(96, 54)
		focus_mode = FOCUS_NONE
		for e in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(e, StyleBoxEmpty.new())

	func _ready() -> void:
		_x = 1.0 if button_pressed else 0.0

	func _process(dt: float) -> void:
		var but := 1.0 if button_pressed else 0.0
		if _x != but:
			_x = move_toward(_x, but, dt * 7)
			queue_redraw()

	func _draw() -> void:
		var c := size / 2
		var f := Color("3a4653").lerp(Style.OCRE, _x)
		for s in [-1, 1]:
			draw_circle(c + Vector2(16 * s, 0), 19, f, true, -1, true)
		draw_rect(Rect2(c - Vector2(16, 19), Vector2(32, 38)), f)
		draw_circle(c + Vector2(lerpf(-16, 16, _x), 0), 15, Color.WHITE, true, -1, true)
