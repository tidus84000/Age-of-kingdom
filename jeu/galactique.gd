class_name Galactique
extends Control
## Écran de la course galactique : on touche ses mondes, puis la cible.

signal quitter
signal descendre(camps: Array, options: Dictionary)

const FICHIER := "user://galaxie.sav"
const TIC := 0.28  # secondes par tour à vitesse normale
const NIV := ["", "Très facile", "Facile", "Normal", "Difficile", "Expert"]

var g: Galaxie
var moi := 0
var choisis: Array = []
var part := 50
var bord := 0  # ce que les flottes font en chemin, voir Voyage
var vitesse := 1
var pause := false

var _reste := 0.0
var _globes: Array = []
var _ciel := Control.new()
var _dessus := Control.new()
var _haut := HBoxContainer.new()
var _bas := HBoxContainer.new()
var _msg: Label
var _titre: Label
var _barre: ProgressBar
var _evol: Button
var _fenetre: Control
var _signature := []
var _echelle := 1.0
var _origine := Vector2.ZERO
var _t := 0.0
var _eclats: Array = []
var vise := -1  # pouvoir qui attend sa cible
var _pouvoirs: Array = []
var _glisse_de := -1
var _trace := PackedVector2Array()  # chemin du doigt, en coordonnées de la galaxie
var _doigt := Vector2.ZERO
var _etoiles := PackedVector3Array()
var _score: Array = []
var _carnet: Button
var _delais := {}  # monde : tours de trajet depuis la sélection
var _delais_t := -1

static func existe() -> bool:
	return FileAccess.file_exists(FICHIER)

static func lire() -> Galaxie:
	return Galaxie.charger(FileAccess.get_file_as_bytes(FICHIER)) if existe() else null

static func effacer() -> void:
	if existe():
		DirAccess.remove_absolute(FICHIER)

func sauvegarder() -> void:
	if g.gagnant >= 0:
		effacer()
		return
	var f := FileAccess.open(FICHIER, FileAccess.WRITE)
	f.store_buffer(g.sauver())

func couleur(j: int) -> Color:
	if j < 0:
		return Color("8a8f98")
	return Color(Donnees.civilisations[g.empires[j]["civ"]]["couleur"])

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Style.theme()
	var rng := RandomNumberGenerator.new()
	rng.seed = g.rng.seed
	for i in 260:
		_etoiles.append(Vector3(rng.randf(), rng.randf(), rng.randf()))
	_ciel.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_ciel.mouse_filter = MOUSE_FILTER_IGNORE
	_ciel.draw.connect(_dessiner_fond)
	add_child(_ciel)
	for i in g.mondes.size():
		var b := _globe(i)
		_globes.append(b)
		add_child(b)
	_dessus.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_dessus.mouse_filter = MOUSE_FILTER_IGNORE
	_dessus.draw.connect(_dessiner_dessus)
	add_child(_dessus)
	var e := Style.marges()
	add_child(_haut)
	_haut.add_theme_constant_override("separation", 16)
	_haut.position = Vector2(e.x + 10, e.y + 8)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	_titre = Style.etiquette("", 22, Style.OCRE, Style.titre)
	v.add_child(_titre)
	_barre = ProgressBar.new()
	_barre.custom_minimum_size = Vector2(300, 18)
	_barre.show_percentage = false
	v.add_child(_barre)
	_haut.add_child(v)
	_evol = Style.bouton("Évoluer", _evoluer, Vector2(210, 58), true)
	_haut.add_child(_evol)
	for j in g.empires.size():
		var s := Style.etiquette("", 19, couleur(j).lightened(0.25))
		s.custom_minimum_size.y = 58
		s.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_haut.add_child(s)
		_score.append(s)
	var d := HBoxContainer.new()
	d.add_theme_constant_override("separation", 8)
	_carnet = Style.bouton("Pages 0/5", _pages, Vector2(140, 58))
	_carnet.add_theme_font_size_override("font_size", 19)
	d.add_child(_carnet)
	d.add_child(Style.bouton("x1", func():
		vitesse = vitesse % 3 + 1
		d.get_child(1).text = "x%d" % vitesse, Vector2(62, 58)))
	d.add_child(Style.bouton("II", _menu, Vector2(62, 58)))
	add_child(d)
	d.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	d.position = Vector2(size.x - 290 - e.z, e.y + 8)
	add_child(_bas)
	_bas.add_theme_constant_override("separation", 8)
	_msg = Style.etiquette("Touche ton monde, puis celui à prendre", 24, Style.CREME)
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.add_theme_constant_override("outline_size", 8)
	_msg.add_theme_color_override("font_outline_color", Color.BLACK)
	_msg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_msg)
	var pv := HBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	add_child(pv)
	for k in 5:
		var b := Pouvoir.new()
		b.course = self
		b.k = k
		b.pressed.connect(func(): pouvoir(k))
		pv.add_child(b)
		_pouvoirs.append(b)
	pv.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	pv.position = Vector2(size.x - 5 * 70 - 4 - e.z, size.y - 80 - e.w)
	resized.connect(_placer)
	_placer()
	_rafraichir()
	if not g.debarquement.is_empty():
		_proposer()
	elif not g.rencontre.is_empty():
		_rencontrer()

func _globe(i: int) -> Globe:
	var m: Dictionary = g.mondes[i]
	var teinte: Color = [Color("7fa6d8"), Color("d8925c"), Color("8fc49a"), Color("cdbb8a"), Color("a58ad0"), Color("c96a55"), Color("6fc3c4")][m["graine"] % 7]
	var vert: bool = m.get("terraforme", false)
	return Globe.creer(17.0 + 7 * m["taille"], Color("4d9f6a") if vert else teinte, m["graine"], m["graine"] % 3 == 0 and not vert, m["graine"] % 5 == 1, 0.6 if vert else (0.35 if m["graine"] % 2 else 0.0))

func dire(s: String, c := Style.CREME) -> void:
	_msg.text = s
	_msg.add_theme_color_override("font_color", c)
	_msg.modulate.a = 1.0
	var t := create_tween()
	t.tween_interval(3.0)
	t.tween_property(_msg, "modulate:a", 0.0, 0.8)

func _placer() -> void:
	_echelle = minf(size.x / Galaxie.LARGEUR, (size.y - 190) / Galaxie.HAUTEUR)
	_origine = Vector2((size.x - Galaxie.LARGEUR * _echelle) / 2, 78)
	_msg.position = Vector2(0, 74)
	_msg.size.x = size.x
	for i in _globes.size():
		_globes[i].placer(_pos(i))

func _pos(i: int) -> Vector2:
	return _origine + Vector2(g.mondes[i]["x"], g.mondes[i]["y"]) * _echelle

func _process(dt: float) -> void:
	_t += dt
	if not pause and _fenetre == null and g.gagnant < 0:
		_reste = minf(_reste + dt * vitesse, TIC * 4)
		while _reste >= TIC and _fenetre == null and g.gagnant < 0:
			_reste -= TIC
			g.avancer()
			for ev in g.evenements:
				_evenement(ev)
			if g.tour % 50 == 0:
				sauvegarder()
	if g.gagnant >= 0 and _fenetre == null:
		_fin()  # une victoire au compte à rebours n'a pas d'autre signal
	for x in _eclats:
		x[2] += dt * 1.4
	_eclats = _eclats.filter(func(x): return x[2] < 1.0)
	choisis = choisis.filter(func(i): return g.mondes[i]["j"] == moi)
	_estimer()
	_rafraichir()
	_ciel.queue_redraw()
	_dessus.queue_redraw()

func ordre(c: Dictionary) -> void:
	c["j"] = moi
	g.commander(c)

func _nom(j: int) -> String:
	return "Toi" if j == moi else Donnees.civilisations[g.empires[j]["civ"]]["nom"]

func _evenement(ev: Dictionary) -> void:
	match ev["t"]:
		"depart":
			if ev["j"] == moi:
				Son.jouer("pose", -8, 900)
		"pris":
			_eclats.append([_pos(ev["monde"]), couleur(ev["j"]), 0.0])
			var n: String = g.mondes[ev["monde"]]["nom"]
			if ev["j"] == moi:
				Son.jouer("fini")
				dire("%s est à toi !" % n, Style.VERT)
			elif ev["ancien"] == moi:
				Son.jouer("cor_alerte")
				dire("%s est tombé aux mains de : %s" % [n, _nom(ev["j"])], Style.ROUGE)
		"repousse":
			_eclats.append([_pos(ev["monde"]), Color("ff7a4a"), 0.0])
			if ev["j"] == moi:
				dire("Assaut repoussé sur %s" % g.mondes[ev["monde"]]["nom"], Style.ROUGE)
			elif ev["ancien"] == moi:
				dire("%s a tenu bon !" % g.mondes[ev["monde"]]["nom"], Style.VERT)
		"ere":
			if ev["j"] == moi:
				Son.jouer("age")
			dire(("Nouvel âge : " if ev["j"] == moi else _nom(ev["j"]) + " passe à : ") + Galaxie.ERES[ev["ere"]]["nom"], Style.OCRE if ev["j"] == moi else Style.GRIS)
		"pouvoir":
			_effet_pouvoir(ev)
		"porte":
			Son.jouer("cor_alerte")
			dire("Ta Porte galactique s'ouvre : tiens %s !" % g.mondes[ev["monde"]]["nom"] if ev["j"] == moi else "%s ouvre une Porte galactique sur %s : prends ce monde, vite !" % [_nom(ev["j"]), g.mondes[ev["monde"]]["nom"]], Style.OCRE if ev["j"] == moi else Style.ROUGE)
		"porte_detruite":
			dire("La Porte galactique est tombée", Style.OCRE)
		"elimine":
			dire("%s : empire éliminé" % _nom(ev["j"]), Style.GRIS)
		"debarquement":
			_proposer()
		"rencontre":
			_rencontrer()
		"page":
			if ev["j"] == moi:
				Son.jouer("tresor", -4)
				var p: Dictionary = Donnees.voyage["pages"][ev["p"]]
				dire("Page retrouvée : « %s » (%d sur %d)" % [p["nom"], g.empires[moi]["pages"].size(), Voyage.PAGES], Color("ffe2a0"))
		"estime":
			if ev["j"] == moi:
				_eclats.append([_pos(ev["monde"]), _teinte(ev["monde"]), 0.0])
				if g.mondes[ev["monde"]]["j"] < 0:
					dire("%s : estime %+d (%d sur 100)" % [_peuple(ev["monde"])["nom"], ev["n"], g.mondes[ev["monde"]]["estime"][moi]], _teinte(ev["monde"]).lightened(0.3))
		"ami":
			_eclats.append([_pos(ev["monde"]), _teinte(ev["monde"]), 0.0])
			if ev["j"] == moi:
				Son.jouer("fini")
				dire("%s sont tes amis ! %s" % [_peuple(ev["monde"])["nom"], _peuple(ev["monde"])["don"]], Style.VERT)
			else:
				dire("%s ont choisi un autre ami : %s" % [_peuple(ev["monde"])["nom"], _nom(ev["j"])], Style.GRIS)
		"soleil":
			Son.jouer("cor_alerte")
			_annoncer()
		"evacue":
			if ev["j"] == moi:
				Son.jouer("forme")
				dire("%d réfugiés à bord, on rentre" % ev["n"], Color("ffd0b0"))
		"accueil":
			_eclats.append([_pos(ev["monde"]), Color("ffd0b0"), 0.0])
			if ev["j"] == moi:
				dire("%d réfugiés s'installent sur %s : sa production augmente" % [ev["n"], g.mondes[ev["monde"]]["nom"]], Style.VERT)
		"explosion":
			for q in 6:
				_eclats.append([_pos(ev["monde"]), [Color("fff0c0"), Color("ff8a4a"), Color("c07aff")][q % 3], -0.14 * q])
			Son.frapper("choc_explosion", 2.0, 0.0, 0)
			Son.vibrer(250)
			dire("%s n'est plus. Tu as sauvé %d personnes%s." % [g.mondes[ev["monde"]]["nom"], ev["sauves"][moi], "" if ev["perdus"] == 0 else ", %d sont restées" % ev["perdus"]], Color("ffb08a"))
		"etude":
			if ev["j"] == moi:
				Son.jouer("tresor")
				dire("Les restes du soleil livrent leurs secrets : +%d de recherche" % ev["n"], Style.OCRE)
		"phare":
			Son.jouer("age")
			dire("Le Phare brûle sur %s ! Tiens bon jusqu'à ce que la galaxie le voie." % g.mondes[ev["monde"]]["nom"], Style.OCRE)
	if g.gagnant >= 0 and _fenetre == null:
		_fin()

func pouvoir(k: int) -> void:
	var d: Dictionary = Galaxie.POUVOIRS[k]
	Son.jouer("clic")
	if g.empires[moi]["ere"] < k:
		dire("%s : arrive avec l'âge « %s »" % [d["nom"], Galaxie.ERES[k]["nom"]], Style.GRIS)
	elif not g.pouvoir_pret(moi, k):
		dire("%s : encore %d s" % [d["nom"], ceili(g.empires[moi]["recharges"][k] * TIC)], Style.GRIS)
	elif d["cible"] == "":
		if g.flottes.any(func(f): return f["j"] == moi):
			ordre({"t": "pouvoir", "k": k})
		else:
			dire("Aucune flotte en route", Style.GRIS)
	elif vise == k:
		vise = -1
	else:
		vise = k
		choisis = []
		dire("%s : %s. Touche le monde." % [d["nom"], d["texte"]], Style.OCRE)

func _effet_pouvoir(ev: Dictionary) -> void:
	var a_moi: bool = ev["j"] == moi
	var i: int = ev["monde"]
	var teinte: Color = [Color("ffd97a"), Color("7fe08c"), Color("7fc8ff"), Color("ff7a4a"), Color("c9a2ff")][ev["k"]]
	if i >= 0:
		for q in 3:
			_eclats.append([_pos(i), teinte, -0.18 * q])
	var n: String = g.mondes[i]["nom"] if i >= 0 else ""
	match ev["k"]:
		0:
			if a_moi:
				Son.jouer("forme")
		1:
			_globes[i].queue_free()
			_globes[i] = _globe(i)
			add_child(_globes[i])
			move_child(_globes[i], 1)
			_globes[i].placer(_pos(i))
			if a_moi:
				Son.jouer("fini")
				dire("%s verdit et s'agrandit" % n, Style.VERT)
		2:
			if a_moi:
				Son.jouer("soin")
		3:
			Son.frapper("bombarde_8", -4, 0.0)
			if g.mondes[i]["j"] == moi:
				dire("Frappe orbitale sur %s !" % n, Style.ROUGE)
			elif a_moi:
				dire("%s perd un tiers de ses troupes" % n, Style.OCRE)
		4:
			Son.frapper("navire_9", -5, 0.0)
			if a_moi:
				dire("Saut !", Style.OCRE)

class Pouvoir extends Button:
	## Bouton rond qui se recharge comme une horloge.
	var course: Galactique
	var k := 0

	func _init() -> void:
		custom_minimum_size = Vector2(64, 70)
		focus_mode = FOCUS_NONE
		for e in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(e, StyleBoxEmpty.new())

	func _process(_dt: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var e: Dictionary = course.g.empires[course.moi]
		var c := Vector2(32, 34)
		var acquis: bool = e["ere"] >= k
		var reste: float = e["recharges"][k] / float(course.g.duree_recharge(k))
		var teinte: Color = [Color("ffd97a"), Color("7fe08c"), Color("7fc8ff"), Color("ff7a4a"), Color("c9a2ff")][k]
		draw_circle(c, 30, Color("121a22e6"), true, -1, true)
		draw_arc(c, 30, 0, TAU, 50, Color(1, 1, 1, 0.14) if not acquis or reste > 0 else teinte, 2.5, true)
		if course.vise == k:
			draw_circle(c, 29, Color(teinte, 0.3), true, -1, true)
		var t := teinte if acquis and reste <= 0 else Color(teinte.lerp(Color("66747f"), 0.75), 0.45 if not acquis else 0.7)
		match k:
			0:
				for s in [-1, 0, 1]:
					draw_colored_polygon(PackedVector2Array([c + Vector2(s * 12, -13 + 5 * absi(s)), c + Vector2(s * 12 + 5, 3 + 5 * absi(s)), c + Vector2(s * 12 - 5, 3 + 5 * absi(s))]), t)
				draw_line(c + Vector2(-9, 15), c + Vector2(9, 15), t, 4, true)
			1:
				draw_arc(c, 15, 0, TAU, 32, t, 2.5, true)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, 11), c + Vector2(-9, 1), c + Vector2(-3, -9), c + Vector2(9, -9), c + Vector2(8, 3)]), t)
			2: draw_colored_polygon(PackedVector2Array([c + Vector2(-13, -13), c + Vector2(0, -17), c + Vector2(13, -13), c + Vector2(11, 4), c + Vector2(0, 17), c + Vector2(-11, 4)]), t)
			3:
				draw_line(c + Vector2(0, -20), c + Vector2(0, 6), t, 5, true)
				for a in 5:
					draw_line(c + Vector2(0, 9), c + Vector2(0, 9) + Vector2.from_angle(PI + a * PI / 4) * 15, t, 3, true)
			4:
				for s in [-10, 0, 10]:
					draw_polyline(PackedVector2Array([c + Vector2(s - 5, -11), c + Vector2(s + 5, 0), c + Vector2(s - 5, 11)]), t, 4, true)
		if acquis and reste > 0:
			draw_arc(c, 30, -PI / 2, -PI / 2 + TAU * (1.0 - reste), 50, teinte, 4, true)
		if not acquis:
			draw_rect(Rect2(c + Vector2(9, 11), Vector2(15, 11)), Color("a3b2c0"))
			draw_arc(c + Vector2(16.5, 11), 4.5, PI, TAU, 12, Color("a3b2c0"), 2.5, true)

# ---------------------------------------------------------------- panneaux

func _rafraichir() -> void:
	var e: Dictionary = g.empires[moi]
	var fin: bool = e["ere"] == Galaxie.ERES.size() - 1
	var cout: int = Galaxie.PORTE_COUT if fin else g.cout_ere(moi)
	_titre.text = Galaxie.ERES[e["ere"]]["nom"]
	_barre.max_value = cout
	_barre.value = e["science"] / 1000
	_evol.text = "Ouvrir la Porte" if fin else "Évoluer"
	_evol.disabled = not (g.peut_porte(moi) if fin else g.peut_evoluer(moi))
	if _evol.disabled:
		var r: int = g.rendement(moi)[0]
		_evol.text = "Dans %d s" % maxi(1, int((cout * 1000 - e["science"]) / float(maxi(r, 1)) * TIC * Galaxie.PAR_S)) if cout * 1000 > e["science"] else "Porte adverse !"
	for j in _score.size():
		_score[j].text = "%s : %d (âge %d)" % [_nom(j), g.possede(j).size(), g.empires[j]["ere"] + 1]
		_score[j].visible = g.empires[j]["vivant"]
	_carnet.text = "Pages %d/%d" % [e["pages"].size(), Voyage.PAGES]
	_carnet.self_modulate = Color(1.0, 0.86, 0.5).lerp(Color(1.6, 1.4, 0.9), 0.5 + 0.5 * sin(_t * 5)) if Voyage.motif_phare(g, moi) == "" else Color.WHITE
	var sig := [choisis, part, bord, e["priorite"], g.mondes.size()]
	if sig.hash() == _signature.hash() and _bas.get_child_count() > 0:
		return
	_signature = sig.duplicate(true)
	for c in _bas.get_children():
		c.hide()
		c.queue_free()
	for i in 3:
		_choix(Galaxie.PRIORITES[i][0], e["priorite"] == i, func(): ordre({"t": "priorite", "v": i}), 122)
	var vide := Control.new()
	vide.custom_minimum_size.x = 12
	_bas.add_child(vide)
	_choix("À bord : " + Donnees.voyage["bord"][bord]["nom"], false, func():
		bord = (bord + 1) % 3
		dire(Donnees.voyage["bord"][bord]["texte"]), 218)
	for p in [25, 50, 100]:
		_choix("%d %%" % p, part == p, func(): part = p, 80)
	_choix("Tous", false, func(): choisis = g.possede(moi), 84)
	if not choisis.is_empty():
		_choix("Annuler", false, func(): choisis = [], 100)
	(func(): _bas.position = Vector2(maxf(Style.marges().x + 10, 10), size.y - 70 - Style.marges().w)).call_deferred()

func _choix(texte: String, actif: bool, f: Callable, l: float) -> void:
	var b := Style.bouton(texte, f, Vector2(l, 60))
	b.add_theme_font_size_override("font_size", 19)
	if actif:
		for x in ["normal", "hover"]:
			b.add_theme_stylebox_override(x, Style.boite(Style.CHOISI, Style.OCRE, 2))
	_bas.add_child(b)

func _ouvrir(titre: String) -> VBoxContainer:
	if _fenetre:
		_fenetre.queue_free()
	_fenetre = ColorRect.new()
	_fenetre.color = Color(0, 0, 0, 0.6)
	_fenetre.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_fenetre)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_fenetre.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.boite(Style.PANNEAU, Style.BORD, 1, 20, 22))
	c.add_child(p)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 620
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var t := Style.etiquette(titre, 36, Style.OCRE, Style.titre)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	return v

func _fermer() -> void:
	if _fenetre:
		_fenetre.queue_free()
	_fenetre = null

func _texte(v: VBoxContainer, s: String, c := Style.CREME) -> void:
	var l := Style.etiquette(s, 21, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)

func _menu() -> void:
	var v := _ouvrir("Pause")
	_texte(v, "Tiens %d %% des mondes, ou ouvre la Porte galactique et protège-la, pour gagner. Chaque âge porte tes flottes plus loin, apporte un vaisseau et un pouvoir." % Galaxie.SEUIL)
	_texte(v, "Ou bien, sans bataille : retrouve les cinq pages perdues, gagne l'amitié d'un peuple ancien, puis allume le Phare.", Color("ffe2a0"))
	_texte(v, "Éprouvette : recherche doublée. Marteau : flottes formées plus vite. Bouclier : défense +50 %. Main : peuple ancien, touche-le pour lui parler. Feuille : une page y dort. Bandes claires : des courants, deux fois plus rapides dans leur sens. Glisse le doigt d'un monde à l'autre pour tracer ta route : la nébuleuse violette te cache, les astéroïdes ralentissent mais nourrissent la flotte, le trou noir la lance en lui coûtant des troupes.", Style.GRIS)
	v.add_child(Style.bouton("Reprendre", _fermer, Vector2(0, 74), true))
	v.add_child(Style.bouton("Sauvegarder et quitter", func():
		sauvegarder()
		quitter.emit(), Vector2(0, 70)))
	v.add_child(Style.bouton("Abandonner la course" + (" (%d de matière noire rendus)" % Conquete.course if Conquete.course > 0 else ""), func():
		effacer()
		Conquete.rendre_course()
		quitter.emit(), Vector2(0, 70)))

func _evoluer() -> void:
	var e: Dictionary = g.empires[moi]
	if e["ere"] == Galaxie.ERES.size() - 1:
		var m := g.possede(moi).filter(func(i): return not Voyage.ancien(g.mondes[i]))
		if m.is_empty():
			return
		m.sort_custom(func(a, b): return g.mondes[a]["troupes"] * g.defense(a) > g.mondes[b]["troupes"] * g.defense(b))
		ordre({"t": "porte", "monde": m[0]})
		return
	var s: Dictionary = Galaxie.ERES[e["ere"] + 1]
	var v := _ouvrir(s["nom"])
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 18)
	h.add_child(Style.portrait("vaisseau", 120, couleur(moi), e["ere"] + 1))
	var hv := VBoxContainer.new()
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	hv.add_child(Style.etiquette("Vaisseau : " + s["vaisseau"], 23, Style.CREME, Style.titre))
	var po: Dictionary = Galaxie.POUVOIRS[e["ere"] + 1]
	hv.add_child(Style.etiquette("Pouvoir : " + po["nom"], 23, Style.OCRE, Style.titre))
	hv.add_child(Style.etiquette(po["texte"], 19, Style.GRIS))
	h.add_child(hv)
	v.add_child(h)
	_texte(v, "Portée %s, flottes %d %% plus rapides, plus de garnison." % ["sans limite" if s["portee"] > 2000 else "+%d %%" % (100 * s["portee"] / Galaxie.ERES[e["ere"]]["portee"] - 100), 100 * s["vitesse"] / Galaxie.ERES[e["ere"]]["vitesse"] - 100])
	for k in Galaxie.VOIES:
		v.add_child(Style.bouton("%s : %s" % [Galaxie.VOIES[k]["nom"], Galaxie.VOIES[k]["texte"]], func():
			ordre({"t": "evoluer", "voie": k})
			_fermer(), Vector2(0, 76), true))
	v.add_child(Style.bouton("Plus tard", _fermer, Vector2(0, 64)))

func _proposer() -> void:
	var f: Dictionary = g.debarquement
	var m: Dictionary = g.mondes[f["vers"]]
	var r := g.issue(moi, f["n"], f["vers"], f.get("elan", 0))
	var v := _ouvrir("Assaut sur " + m["nom"])
	_texte(v, "%d de tes troupes face à %d défenseurs (%s)." % [f["n"], m["troupes"] / 1000, _nom(m["j"])])
	_texte(v, "Issue prévue : " + ("victoire, il t'en resterait %d." % r if r > 0 else "défaite, il leur en resterait %d." % -r), Style.VERT if r > 0 else Style.ROUGE)
	v.add_child(Style.bouton("Laisser la flotte se battre", func():
		_fermer()
		g.resoudre()
		for ev in g.evenements:
			_evenement(ev), Vector2(0, 76), true))
	v.add_child(Style.bouton("Descendre commander la bataille", _descendre, Vector2(0, 76)))
	_texte(v, "Au sol, tu commandes %d unités%s. La course t'attend." % [clampi(f["n"] / 3, 4, 30), " et ton champion" if f["n"] >= 45 else " (45 troupes ou plus : ton champion t'accompagne)"], Style.GRIS)

func _descendre() -> void:
	var f: Dictionary = g.debarquement
	var m: Dictionary = g.mondes[f["vers"]]
	sauvegarder()
	# Le rapport de force dans l'espace fixe la difficulté au sol
	var rapport: int = 100 * (m["troupes"] / 1000 * g.defense(f["vers"])) / maxi(1, f["n"] * (g.force(moi) + f.get("elan", 0)))
	var niveau := 1 if rapport < 50 else (2 if rapport < 85 else (3 if rapport < 120 else (4 if rapport < 170 else 5)))
	var monde: Dictionary = Donnees.planetes[m["graine"] % Donnees.planetes.size()]
	descendre.emit([{"civ": g.empires[moi]["civ"], "niveau": 0, "equipe": 0}, {"civ": g.empires[m["j"]]["civ"], "niveau": niveau, "equipe": 1}],
		{"taille": 48, "relief": "terres", "age": 9, "apres": true, "planete": monde["id"],
		"armees": [clampi(f["n"] / 3, 4, 30), clampi(m["troupes"] / 3000, 4, 30)], "champion": 0 if f["n"] >= 45 else -1})

static func bataille(camps: Array, options: Dictionary) -> Simulation:
	## Bataille au sol : chacun débarque avec l'armée qu'il avait dans l'espace, pour en découdre vite.
	var s := Simulation.nouvelle(randi() % 1000000, camps, options)
	var armees: Array = options["armees"]
	for j in 2:
		var d: Vector2i = s.departs[j]
		var vers := Vector2i(signi(s.n / 2 - d.x) * 6, signi(s.n / 2 - d.y) * 6)
		var places := s._places(d + vers, armees[j])
		for i in armees[j]:
			var type: String = ["melee", "tir", "lance", "monte", "tir", "siege"][i % 6]
			if i == 11:
				type = s.uniques_de(j)[i % 2]
			s._creer_unite(type, j, places[i])
		if options["champion"] == j:
			s._creer_unite(s.champion_de(j), j, s._places(d + vers, 1)[0])
		for i in 6:
			s.joueurs[j]["stock"][i] += 600
	return s

func revenir(victoire: bool) -> void:
	## Résultat d'une bataille commandée au sol.
	if g.debarquement.is_empty():
		return
	_fermer()
	var f: Dictionary = g.debarquement
	g.debarquement = {}
	g.evenements.clear()
	if victoire:
		g.conclure(f, true, maxi(3, f["n"] * 2 / 3))
	else:
		g.conclure(f, false, maxi(1, g.mondes[f["vers"]]["troupes"] / 1500))
	g._juger()
	sauvegarder()

func _fin() -> void:
	effacer()
	var ok: bool = g.gagnant == moi
	Son.jouer("victoire" if ok else "defaite")
	var v := _ouvrir("La galaxie est à toi !" if ok else "La course est perdue")
	if ok and not g.phare.is_empty() and g.phare["reste"] <= 0:
		_texte(v, Donnees.voyage["fin"])
	_texte(v, ("Par le Phare" if not g.phare.is_empty() and g.phare["reste"] <= 0 else "Par la Porte galactique" if not g.porte.is_empty() and g.porte["reste"] <= 0 else "Par la conquête") + (", en %d minutes." % maxi(1, int(g.tour * TIC / 60)) if ok else " : %s l'emporte." % _nom(g.gagnant)))
	var n := Conquete.gagner_course() if ok else Conquete.rendre_course()
	if n > 0:
		_texte(v, ("Matière noire : +%d" if ok else "Carburant rendu : %d de matière noire") % n, Color("c9a8ff"))
	v.add_child(Style.bouton("Retour au menu", func(): quitter.emit(), Vector2(0, 76), true))

# ---------------------------------------------------------------- voyage

func _peuple(i: int) -> Dictionary:
	return Donnees.voyage["peuples"][g.mondes[i]["ancien"]]

func _teinte(i: int) -> Color:
	return Color(_peuple(i)["teinte"]) if Voyage.ancien(g.mondes[i]) else Style.OCRE

func _estimer() -> void:
	## Durée du trajet vers chaque monde à portée : la plus longue des flottes choisies.
	var cle := g.tour / 3 * 1000 + choisis.hash() % 1000
	if cle == _delais_t:
		return
	_delais_t = cle
	_delais.clear()
	if choisis.is_empty():
		return
	for i in g.mondes.size():
		if i in choisis or (g.mondes[i].has("mort") and not g.mondes[i].get("riche", false)) or (Voyage.ancien(g.mondes[i]) and not g.mondes[i]["j"] in [-1, moi]):
			continue
		var l := choisis.filter(func(k): return g.accessible(moi, k, i)).map(func(k): return Voyage.duree(g, moi, Voyage.route(g, k, i)))
		if not l.is_empty():
			_delais[i] = l.max()

func _dessiner_courants() -> void:
	## Une bande claire et des chevrons qui filent dans le sens du courant.
	for c in g.courants:
		var a := _origine + Vector2(c["x"], c["y"]) / 100.0 * _echelle
		var b := _origine + Vector2(c["x2"], c["y2"]) / 100.0 * _echelle
		var u := (b - a).normalized()
		var w := u.orthogonal() * Voyage.LARGEUR_COURANT * _echelle
		var secs: float = c["reste"] * g.rythme / 100.0 / Galaxie.PAR_S
		var f := clampf(c["age"] / 15.0, 0, 1) * clampf(secs / Voyage.FIN_COURANT, 0, 1)
		for k in 5:
			var e := w * (1.0 - k * 0.17)
			_ciel.draw_colored_polygon(PackedVector2Array([a + e, b + e, b + u * 26 , b - e, a - e, a + u * 26]), Color(0.35, 0.75, 0.95, 0.045 * f))
		var l := a.distance_to(b)
		var n := int(l / 70)
		for k in n:
			var t := fposmod(k * 70.0 + _t * 60.0, l)
			var bout := minf(1.0, minf(t, l - t) / 60.0)
			for s in [-0.5, 0.0, 0.5]:
				var p: Vector2 = a + u * t + w * s
				_ciel.draw_polyline(PackedVector2Array([p - u * 7 + w * 0.10, p + u * 5, p - u * 7 - w * 0.10]), Color(0.65, 0.92, 1.0, 0.42 * f * bout), 2.2, true)

func _sur_route(r: Array, fait: float) -> Array:
	## [position, sens, étapes restantes], à l'écran.
	var l := []
	for k in range(0, r.size(), 2):
		l.append(_origine + Vector2(r[k], r[k + 1]) * _echelle)
	for k in range(1, l.size()):
		var d: float = l[k].distance_to(l[k - 1]) / _echelle
		if fait <= d or k == l.size() - 1:
			return [l[k - 1].lerp(l[k], clampf(fait / maxf(d, 1.0), 0, 1)), (l[k] - l[k - 1]).normalized(), l.slice(k)]
		fait -= d
	return [l[0], Vector2.RIGHT, []]

func _dessiner_zones() -> void:
	for z in g.zones:
		var p := _origine + Vector2(z["x"], z["y"]) * _echelle
		var r: float = z["r"] * _echelle
		var al := RandomNumberGenerator.new()
		al.seed = z["x"] * 7 + z["y"]
		match z["t"]:
			"nebuleuse":
				for k in 16:
					var o := Vector2.from_angle(al.randf() * TAU + _t * 0.02) * r * al.randf_range(0.1, 0.62)
					_ciel.draw_circle(p + o, r * al.randf_range(0.28, 0.5), Color(Color.from_hsv(al.randf_range(0.72, 0.86), 0.6, 0.85), 0.055), true, -1, true)
				for k in 14:
					_ciel.draw_circle(p + Vector2.from_angle(al.randf() * TAU) * r * sqrt(al.randf()) * 0.9, al.randf_range(0.8, 2.0), Color(1, 0.9, 1, 0.5 + 0.4 * sin(_t * 2 + k)))
			"asteroides":
				for k in 34:
					var a := al.randf() * TAU + _t * al.randf_range(0.01, 0.05)
					var o := Vector2.from_angle(a) * r * sqrt(al.randf_range(0.05, 1.0))
					var t := al.randf_range(2.0, 8.0)
					var pts := PackedVector2Array()
					for q in 7:
						pts.append(p + o + Vector2.from_angle(q * TAU / 7 + _t * 0.2 + k) * t * al.randf_range(0.7, 1.15))
					_ciel.draw_colored_polygon(pts, Color("8d8272").darkened(al.randf_range(0.0, 0.45)))
			"trou":
				for k in 10:
					_ciel.draw_arc(p, r * (1.0 - k * 0.075), _t * (0.6 + k * 0.16) + k * 1.7, _t * (0.6 + k * 0.16) + k * 1.7 + 4.2, 40, Color(Color("ff8a4a").lerp(Color("ffe2b0"), k / 10.0), 0.10 + k * 0.05), 3.5, true)
				_ciel.draw_circle(p, r * 0.30, Color.BLACK, true, -1, true)
				_ciel.draw_arc(p, r * 0.31, 0, TAU, 40, Color("ffe8c8"), 2.5, true)

func _annoncer() -> void:
	## Un soleil se meurt.
	if g.soleil.is_empty():
		return
	var m: Dictionary = g.mondes[g.soleil["monde"]]
	var v := _ouvrir("Le soleil de %s se meurt" % m["nom"])
	v.custom_minimum_size.x = 840
	_texte(v, "Il est devenu rouge ce matin. Les habitants ont sorti les lampes, par habitude. Il leur reste %d secondes." % ceili(g.soleil["reste"] * TIC))
	_texte(v, "Encore %d personnes à sauver. Chaque vaisseau en emmène deux." % g.soleil["refugies"], Color("ffb08a"))
	_texte(v, "Envoie une flotte : elle embarque des réfugiés et rentre. Le monde qui les accueille produit davantage, et les peuples anciens t'en estiment. Ne rien faire se saura aussi.", Style.GRIS)
	v.add_child(Style.bouton("J'ai compris", _fermer, Vector2(0, 76), true))

func _rencontrer() -> void:
	var r: Dictionary = Donnees.voyage["rencontres"][g.rencontre["k"]]
	Son.jouer("cor_alerte", -10)
	choisis = []
	var v := _ouvrir(r["nom"])
	v.custom_minimum_size.x = 860
	var f: Array = g.flottes.filter(func(x): return x["id"] == g.rencontre["flotte"])
	if not f.is_empty():
		_texte(v, "Flotte de %d, entre %s et %s" % [f[0]["n"], g.mondes[f[0]["de"]]["nom"], g.mondes[f[0]["vers"]]["nom"]], Style.GRIS)
	_texte(v, r["texte"])
	for c in 3:
		var b := Style.bouton("", func(): _repondre(c), Vector2(0, 84), c == 0)
		var t := VBoxContainer.new()
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		t.mouse_filter = MOUSE_FILTER_IGNORE
		t.add_theme_constant_override("separation", 0)
		t.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		for x in [[r["choix"][c]["nom"], 24, Color("20170a") if c == 0 else Style.CREME], [r["choix"][c]["aide"], 17, Color("5a4210") if c == 0 else Style.GRIS]]:
			var e := Style.etiquette(x[0], x[1], x[2])
			e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			e.mouse_filter = MOUSE_FILTER_IGNORE
			t.add_child(e)
		b.add_child(t)
		b.set_meta("nom", r["choix"][c]["nom"])
		v.add_child(b)

func _repondre(c: int) -> void:
	var nom: String = Donnees.voyage["rencontres"][g.rencontre["k"]]["nom"]
	var r := g.choisir(c)
	var suite := g.evenements.duplicate()
	var v := _ouvrir(nom)
	v.custom_minimum_size.x = 760
	_texte(v, r["dit"])
	if r["effets"] != "":
		_texte(v, r["effets"].left(1).to_upper() + r["effets"].substr(1), Style.OCRE)
	v.add_child(Style.bouton("Reprendre la route", func():
		_fermer()
		for ev in suite:
			_evenement(ev), Vector2(0, 76), true))

func _parler(i: int) -> void:
	## Un peuple ancien : on troque, on répond, on aide.
	var m: Dictionary = g.mondes[i]
	var p := _peuple(i)
	var v := _ouvrir(p["nom"])
	v.custom_minimum_size.x = 820
	_texte(v, p["texte"])
	if m["j"] >= 0:
		_texte(v, "Ils sont les amis de : %s. %s." % [_nom(m["j"]), p["don"]], Style.OCRE)
		v.add_child(Style.bouton("Fermer", _fermer, Vector2(0, 72), true))
		return
	_texte(v, "Leur don, si tu gagnes leur amitié : %s" % p["don"], _teinte(i).lightened(0.3))
	var rival := 0
	for j in g.empires.size():
		if j != moi:
			rival = maxi(rival, m["estime"][j])
	_texte(v, "Estime : %d sur 100%s" % [m["estime"][moi], ". Un rival en est à %d" % rival if rival > 0 else ""], Style.VERT)
	if not Voyage.a_portee(g, moi, i):
		_texte(v, "Trop loin pour l'instant : prends un monde plus proche, ou évolue.", Style.ROUGE)
		v.add_child(Style.bouton("Fermer", _fermer, Vector2(0, 72), true))
		return
	var prix := Voyage.prix_troc(g, moi)
	var attend: int = maxi(0, m["attente"][moi] - g.tour)
	var bt := Style.bouton("Échanger des savoirs : %d de recherche, estime +%d" % [prix, Voyage.TROC] if attend == 0 else "Échanger : encore %d s" % ceili(attend * TIC), func():
		ordre({"t": "troquer", "monde": i})
		_fermer(), Vector2(0, 74), true)
	bt.disabled = not Voyage.peut_troquer(g, moi, i)
	v.add_child(bt)
	if not m["tente"][moi]:
		v.add_child(Style.bouton("Répondre à leur énigme : estime +%d, une seule chance" % Voyage.ENIGME, func(): _enigme(i), Vector2(0, 74)))
	else:
		_texte(v, "Tu as déjà répondu à leur énigme.", Style.GRIS)
	_texte(v, "Rendre service : choisis un de tes mondes, puis touche-les. Plus la flotte est nombreuse, plus ils s'en souviennent.", Style.GRIS)
	v.add_child(Style.bouton("Fermer", _fermer, Vector2(0, 66)))

func _enigme(i: int) -> void:
	var q: Dictionary = Donnees.voyage["enigmes"][g.mondes[i]["enigme"]]
	var v := _ouvrir("L'énigme")
	v.custom_minimum_size.x = 760
	_texte(v, "« %s »" % q["q"])
	var l: Array = [q["bonne"]] + q["autres"]
	var d: int = g.mondes[i]["graine"] % 3
	for k in 3:
		var r: String = l[(k + d) % 3]
		v.add_child(Style.bouton(r, func():
			var juste: bool = r == q["bonne"]
			ordre({"t": "enigme", "monde": i, "juste": juste})
			_fermer()
			Son.jouer("tresor" if juste else "clic", -5)
			dire("Un long silence, puis des sourires. C'était ça." if juste else "Un long silence. Ce n'était pas ça : %s." % q["bonne"].to_lower(), Style.VERT if juste else Style.GRIS), Vector2(0, 74)))
	v.add_child(Style.bouton("Réfléchir encore", _fermer, Vector2(0, 64)))

func _pages() -> void:
	## Les pages perdues du carnet, et le Phare.
	var miennes: Array = g.empires[moi]["pages"]
	var v := _ouvrir("Les pages perdues")
	v.custom_minimum_size.x = 1000
	v.add_theme_constant_override("separation", 7)
	for p in Voyage.PAGES:
		var d: Dictionary = Donnees.voyage["pages"][p]
		if p in miennes:
			_texte(v, "%d. %s" % [p + 1, d["nom"]], Style.OCRE)
			var l := Style.etiquette(d["texte"], 17, Style.CREME)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(l)
		else:
			_texte(v, "%d. Encore perdue" % (p + 1), Color(Style.GRIS, 0.7))
	var motif := Voyage.motif_phare(g, moi)
	if miennes.size() < Voyage.PAGES:
		var l := Style.etiquette("Prends les mondes marqués d'une feuille, écoute ce qu'on croise en route. Avec les cinq pages et un peuple ami, on peut allumer le Phare.", 17, Style.GRIS)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	else:
		var b := Style.bouton("Allumer le Phare : %d de recherche" % Voyage.PHARE_COUT if motif == "" else motif, func():
			ordre({"t": "phare"})
			_fermer(), Vector2(0, 74), true)
		b.disabled = motif != ""
		v.add_child(b)
	v.add_child(Style.bouton("Fermer", _fermer, Vector2(0, 64)))

# ---------------------------------------------------------------- gestes

func _monde_sous(p: Vector2) -> int:
	var mieux := -1
	var d := 58.0
	for i in g.mondes.size():
		if _pos(i).distance_to(p) < d:
			d = _pos(i).distance_to(p)
			mieux = i
	return mieux

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouse and ev.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if ev is InputEventMouseMotion or ev is InputEventScreenDrag:
		_doigt = ev.position
		var q := (_doigt - _origine) / _echelle
		if _glisse_de >= 0 and (_trace.is_empty() or _trace[-1].distance_to(q) > 14) and _trace.size() < 400:
			_trace.append(q)
		return
	if not (ev is InputEventMouseButton or ev is InputEventScreenTouch):
		return
	if ev is InputEventMouseButton and ev.button_index != MOUSE_BUTTON_LEFT:
		return
	var i := _monde_sous(ev.position)
	if ev.pressed:
		_doigt = ev.position
		_trace.clear()
		_glisse_de = i if i >= 0 and g.mondes[i]["j"] == moi else -1
		return
	# Glisser d'un de ses mondes vers une cible : envoi direct
	if _glisse_de >= 0 and i >= 0 and i != _glisse_de:
		if not _glisse_de in choisis:
			choisis = [_glisse_de]
		envoyer(i, _etapes(_glisse_de, i))
	elif i >= 0:
		toucher_monde(i)
	elif _glisse_de < 0:
		choisis = []
		vise = -1
	_glisse_de = -1

func toucher_monde(i: int) -> void:
	Son.jouer("clic")
	if vise >= 0:
		if g.cible_valable(moi, vise, i):
			ordre({"t": "pouvoir", "k": vise, "monde": i})
			vise = -1
		else:
			dire("Ce monde ne convient pas", Style.ROUGE)
		return
	if g.mondes[i]["j"] == moi:
		if Voyage.ancien(g.mondes[i]) and choisis.is_empty() and Voyage.motif_phare(g, moi) == "":
			_pages()
			return
		if i in choisis:
			choisis.erase(i)
		else:
			choisis.append(i)
	elif Voyage.ancien(g.mondes[i]) and choisis.is_empty():
		_parler(i)
	elif g.mondes[i].has("soleil") and choisis.is_empty():
		_annoncer()
	elif g.mondes[i].has("mort") and choisis.is_empty():
		dire("Ce qui reste de %s. %s" % [g.mondes[i]["nom"], "Envoies-y une flotte : le premier venu apprendra beaucoup" if g.mondes[i].get("riche", false) else "Tout a été étudié"], Style.GRIS)
	elif choisis.is_empty():
		dire("%s : %s" % [g.mondes[i]["nom"], Galaxie.NATURES[g.mondes[i]["nature"]]])
	else:
		envoyer(i)

func _etapes(de: int, vers: int) -> Array:
	## Les coudes du chemin tracé. Vide si le doigt est allé tout droit : la flotte évitera seule les trous noirs.
	var a := Vector2(g.mondes[de]["x"], g.mondes[de]["y"])
	var b := Vector2(g.mondes[vers]["x"], g.mondes[vers]["y"])
	var l: Array = [a]
	for q in _trace:
		if q.distance_to(a) > 40 and q.distance_to(b) > 40:
			l.append(q)
	l.append(b)
	var trou := false
	for q in l:
		trou = trou or Voyage.zone_en(g, int(q.x), int(q.y)).get("t", "") == "trou"
	var gros := _simplifier(l, 30.0 if not trou else 16.0)
	if gros.size() <= 2 and not trou:
		return []
	while gros.size() > Voyage.POINTS + 2:
		gros = _simplifier(gros, 30.0 + 12.0 * gros.size())
		if gros.size() > Voyage.POINTS + 2:
			gros.remove_at(gros.size() / 2)
	var r := []
	if gros.size() <= 2:
		gros = [a, l[l.size() / 2], b]
	for q in gros.slice(1, -1):
		r.append(int(q.x))
		r.append(int(q.y))
	return r

func _simplifier(l: Array, ecart: float) -> Array:
	## Garde les seuls points qui s'écartent vraiment de la ligne.
	if l.size() < 3:
		return l
	var pire := 0.0
	var ou := 0
	for k in range(1, l.size() - 1):
		var d: float = l[k].distance_to(Geometry2D.get_closest_point_to_segment(l[k], l[0], l[-1]))
		if d > pire:
			pire = d
			ou = k
	if pire < ecart:
		return [l[0], l[-1]]
	return _simplifier(l.slice(0, ou + 1), ecart).slice(0, -1) + _simplifier(l.slice(ou), ecart)

func envoyer(i: int, chemin := []) -> void:
	var de := choisis.filter(func(k): return g.accessible(moi, k, i))
	if de.is_empty():
		dire("Trop loin : évolue pour étendre ta portée", Style.ROUGE)
		return
	if g.mondes[i].has("mort") and not g.mondes[i].get("riche", false):
		dire("Il ne reste rien à étudier ici", Style.GRIS)
		return
	if g.mondes[i].has("soleil"):
		dire("La flotte part évacuer %s, puis rentrera" % g.mondes[i]["nom"], Color("ffb08a"))
	if Voyage.ancien(g.mondes[i]):
		if not g.mondes[i]["j"] in [-1, moi]:
			dire("%s ont déjà un ami, et on ne les attaque pas" % _peuple(i)["nom"], Style.GRIS)
			return
		if g.mondes[i]["j"] < 0:
			dire("La flotte part aider %s : elle ne reviendra pas" % _peuple(i)["nom"], _teinte(i).lightened(0.3))
	ordre({"t": "envoyer", "de": de, "vers": i, "part": part, "bord": bord, "route": chemin})
	choisis = []

# ---------------------------------------------------------------- dessin

func _dessiner_fond() -> void:
	_ciel.draw_rect(Rect2(Vector2.ZERO, size), Color("05070f"))
	for k in 5:  # nébuleuses
		var o := Vector2(size.x * (0.12 + 0.2 * k), size.y * (0.35 + 0.3 * sin(k * 2.3)))
		for q in 9:
			_ciel.draw_circle(o, 300 - q * 30, Color(Color.from_hsv(0.58 + 0.06 * k, 0.65, 0.5), 0.02))
	for s in _etoiles:
		_ciel.draw_circle(Vector2(s.x * size.x, s.y * size.y), 0.5 + s.z * 1.5, Color(1, 1, 1, 0.25 + 0.5 * absf(sin(_t * (0.3 + s.z) + s.x * 50))))
	_dessiner_zones()
	_dessiner_courants()
	for i in choisis:
		var r := g.portee(moi) * _echelle
		if r < size.x:
			_ciel.draw_circle(_pos(i), r, Color(couleur(moi), 0.05))
			_ciel.draw_arc(_pos(i), r, 0, TAU, 90, Color(couleur(moi).lightened(0.3), 0.45), 2, true)
	for i in g.mondes.size():
		var m: Dictionary = g.mondes[i]
		if m["j"] >= 0:
			for q in 4:
				_ciel.draw_circle(_pos(i), 26 + 7 * m["taille"] + q * 6, Color(couleur(m["j"]), 0.10))

func _dessiner_dessus() -> void:
	var police := Style.texte
	if _glisse_de >= 0 and _doigt.distance_to(_pos(_glisse_de)) > 50:
		for i in (choisis if _glisse_de in choisis else [_glisse_de]):
			var avant := _pos(i)
			for q in (_trace if i == _glisse_de else PackedVector2Array()):
				var s := _origine + q * _echelle
				if s.distance_to(avant) > 9:
					var z: String = Voyage.zone_en(g, int(q.x), int(q.y)).get("t", "")
					_dessus.draw_line(avant, s, {"trou": Color("ff8a5a"), "nebuleuse": Color("b79bff"), "asteroides": Color("d8c08a")}.get(z, Color(couleur(moi).lightened(0.3), 0.8)), 4, true)
					avant = s
			_dessus.draw_line(avant, _doigt, Color(couleur(moi).lightened(0.3), 0.7), 4, true)
		var cible := _monde_sous(_doigt)
		if cible >= 0 and cible != _glisse_de and g.accessible(moi, _glisse_de, cible):
			_dessus.draw_string_outline(police, _doigt + Vector2(-60, -60), "%d s" % ceili(Voyage.duree(g, moi, Voyage.route(g, _glisse_de, cible, _etapes(_glisse_de, cible))) * TIC), HORIZONTAL_ALIGNMENT_CENTER, 120, 26, 8, Color.BLACK)
			_dessus.draw_string(police, _doigt + Vector2(-60, -60), "%d s" % ceili(Voyage.duree(g, moi, Voyage.route(g, _glisse_de, cible, _etapes(_glisse_de, cible))) * TIC), HORIZONTAL_ALIGNMENT_CENTER, 120, 26, Color("9fe0ff"))
	for i in g.mondes.size():
		var m: Dictionary = g.mondes[i]
		var p := _pos(i)
		var r: float = 22 + 7 * m["taille"]
		var c := couleur(m["j"]).lightened(0.15)
		_globes[i].visible = not m.has("mort")
		if m.has("mort"):
			for k in 7:
				_dessus.draw_circle(p + Vector2.from_angle(k * 0.9 + _t * 0.1) * (8 + 3 * k), 2.5 + k % 3, Color("8a7a88"), true, -1, true)
			if m.get("riche", false):
				_dessus.draw_arc(p, 30 + 3 * sin(_t * 3), 0, TAU, 40, Color("ffe2a0"), 2.5, true)
				_dessus.draw_string(police, p + Vector2(-70, 52), "%d s" % ceili(_delais[i] * TIC) if _delais.has(i) else "À étudier", HORIZONTAL_ALIGNMENT_CENTER, 140, 16, Color("ffe2a0"))
			continue
		if m.has("soleil"):
			var bat := 0.5 + 0.5 * sin(_t * 5)
			for k in 4:
				_dessus.draw_circle(p, r + 26 - k * 7, Color(1, 0.30, 0.14, 0.13 + 0.05 * bat), true, -1, true)
			_dessus.draw_arc(p, r + 12, -PI / 2, -PI / 2 + TAU * g.soleil["reste"] / float(Voyage._s(g, Voyage.AGONIE)), 50, Color("ff7a4a"), 6, true)
			_dessus.draw_string_outline(police, p + Vector2(-60, -r - 20), "%d s" % ceili(g.soleil["reste"] * TIC), HORIZONTAL_ALIGNMENT_CENTER, 120, 24, 8, Color.BLACK)
			_dessus.draw_string(police, p + Vector2(-60, -r - 20), "%d s" % ceili(g.soleil["reste"] * TIC), HORIZONTAL_ALIGNMENT_CENTER, 120, 24, Color("ffb08a"))
		_dessus.draw_arc(p, r, 0, TAU, 44, Color(c, 0.9 if m["j"] >= 0 else 0.3), 3, true)
		if i in choisis:
			_dessus.draw_arc(p, r + 6 + 2 * sin(_t * 5), 0, TAU, 44, Style.CREME, 3, true)
		if m.get("bouclier", 0) > 0:
			_dessus.draw_circle(p, r + 9, Color(0.5, 0.8, 1.0, 0.13 + 0.05 * sin(_t * 4)), true, -1, true)
			_dessus.draw_arc(p, r + 9, 0, TAU, 44, Color(0.5, 0.8, 1.0, 0.85), 2.5, true)
		if vise >= 0 and g.cible_valable(moi, vise, i):
			_dessus.draw_arc(p, r + 8 + 4 * sin(_t * 6), 0, TAU, 44, Style.OCRE, 3, true)
		if g.porte.get("monde", -1) == i:
			var x: float = 1.0 - g.porte["reste"] / float(Galaxie.PORTE_DUREE)
			_dessus.draw_arc(p, r + 15, -PI / 2, -PI / 2 + TAU * x, 50, Style.OCRE, 6, true)
			_dessus.draw_string(police, p + Vector2(-60, -r - 22), "%d s" % ceili(g.porte["reste"] * TIC), HORIZONTAL_ALIGNMENT_CENTER, 120, 22, Style.OCRE)
		# Garnison dans une pastille
		var n: String = str(m["troupes"] / 1000)
		if m.has("soleil"):
			n = str(g.soleil["refugies"])
			c = Color("ffb08a")
		if Voyage.ancien(m) and m["j"] < 0:
			n = "%d %%" % m["estime"][moi]
			c = _teinte(i)
			_dessus.draw_arc(p, r, 0, TAU, 44, Color(c, 0.35), 3, true)
			_dessus.draw_arc(p, r, -PI / 2, -PI / 2 + TAU * m["estime"][moi] / 100.0, 44, c, 5, true)
			for j in g.empires.size():  # où en sont les autres
				if j != moi and m["estime"][j] > 0:
					_dessus.draw_circle(p + Vector2.from_angle(-PI / 2 + TAU * m["estime"][j] / 100.0) * (r + 7), 4, couleur(j), true, -1, true)
		var q := p + Vector2(0, r + 13)
		_dessus.draw_rect(Rect2(q - Vector2(24, 13), Vector2(48, 25)), Color(0.04, 0.05, 0.08, 0.85))
		_dessus.draw_rect(Rect2(q - Vector2(24, 13), Vector2(48, 25)), Color(c, 0.8), false, 1.5)
		_dessus.draw_string(police, q + Vector2(-24, 7), n, HORIZONTAL_ALIGNMENT_CENTER, 48, 20, Color.WHITE)
		if _delais.has(i):
			_dessus.draw_string(police, q + Vector2(-70, 33), "%d s" % ceili(_delais[i] * TIC), HORIZONTAL_ALIGNMENT_CENTER, 140, 18, Color("9fe0ff"))
		else:
			_dessus.draw_string(police, q + Vector2(-70, 31), m["nom"], HORIZONTAL_ALIGNMENT_CENTER, 140, 15, Color(1, 1, 1, 0.6))
		if m.has("page") and not m["page"] in g.empires[moi]["pages"] and Voyage.a_portee(g, moi, i):
			var o := p + Vector2(-r * 0.8, -r * 0.8 - 2 * sin(_t * 3 + i))
			_dessus.draw_colored_polygon(PackedVector2Array([o + Vector2(-7, -9), o + Vector2(4, -9), o + Vector2(8, -5), o + Vector2(8, 9), o + Vector2(-7, 9)]), Color("ffe9b8"))
			for y in 3:
				_dessus.draw_line(o + Vector2(-4, -3 + y * 4), o + Vector2(5, -3 + y * 4), Color("9a7a48"), 1.3)
		if g.phare.get("monde", -1) == i:
			var y: float = 1.0 - g.phare["reste"] / float(Voyage.PHARE_DUREE)
			for k in 4:
				var h := fposmod(_t * 0.5 + k * 0.25, 1.0)
				_dessus.draw_arc(p, r + 20 + 150 * h, 0, TAU, 60, Color(1, 0.85, 0.5, 0.45 * (1 - h)), 3, true)
			_dessus.draw_arc(p, r + 15, -PI / 2, -PI / 2 + TAU * y, 50, Color("ffe2a0"), 6, true)
			_dessus.draw_string(police, p + Vector2(-60, -r - 22), "%d s" % ceili(g.phare["reste"] * TIC), HORIZONTAL_ALIGNMENT_CENTER, 120, 22, Color("ffe2a0"))
		_symbole(m["nature"], p + Vector2(r * 0.8, -r * 0.8))
	for f in g.flottes:
		if f["j"] != moi and Voyage.cachee(g, f):
			continue  # la nébuleuse garde son secret
		var route := Voyage.route_de(g, f)
		var ici := _sur_route(route, minf(f["total"], f["fait"] + _reste / TIC * Voyage.pas(g, f["j"], route, f["fait"])) / 1000.0)
		var p: Vector2 = ici[0]
		var u: Vector2 = ici[1]
		var w := u.orthogonal()
		var c := couleur(f["j"]).lightened(0.2)
		if f["j"] == moi:
			var avant := p
			for q in ici[2]:
				_dessus.draw_dashed_line(avant, q, Color(c, 0.35), 2, 9)
				avant = q
			if f.get("refugies", 0) > 0:
				_dessus.draw_string(police, p + Vector2(-60, 50), "%d réfugiés" % f["refugies"], HORIZONTAL_ALIGNMENT_CENTER, 120, 14, Color("ffd0b0"))
			# Ce qu'on fait à bord : une petite pastille sous la flotte
			var ob := p + Vector2(0, 26)
			_dessus.draw_circle(ob, 8, Color([Color("7fe6ff"), Color("ff9a6a"), Color("8fe0a0")][f.get("bord", 0)], 0.9), true, -1, true)
			if f.get("elan", 0) > 0:
				_dessus.draw_string(police, ob + Vector2(11, 5), "+%d %%" % f["elan"], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("ffc0a0"))
		if Voyage.porte_par(g, int((p.x - _origine.x) / _echelle), int((p.y - _origine.y) / _echelle), int(u.x * 1000), int(u.y * 1000)):
			for k in 3:
				_dessus.draw_line(p - u * (30 + 14 * k) + w * (12 - 12 * k), p - u * (58 + 14 * k) + w * (12 - 12 * k), Color(0.7, 0.95, 1.0, 0.5), 2, true)
		# Le vaisseau de son âge, plus gros quand la flotte est nombreuse, et son escorte
		var ere: int = g.empires[f["j"]]["ere"]
		var nb: int = 1 if ere == 3 else clampi(1 + f["n"] / 14, 1, 5)
		for k in range(nb - 1, -1, -1):
			var o := p - u * (24.0 * ((k + 1) / 2)) + w * (22.0 * ((k + 1) / 2) * (1 if k % 2 else -1))
			var t: float = ([36.0, 42.0, 48.0, 56.0, 56.0][ere] + minf(14.0, f["n"] * 0.16)) * (1.0 if k == 0 else 0.66)
			_dessus.draw_line(o - u * t * 0.34, o - u * t * (0.5 + 0.07 * sin(_t * 22 + k)), Color([Color("ffb15a"), Color("9affc0"), Color("8fd4ff"), Color("c9a2ff"), Color("d7c2ff")][ere], 0.75), t * 0.11, true)
			_dessus.draw_set_transform(o, u.angle())
			var cadre := Rect2(-t / 2, -t / 2, t, t)
			_dessus.draw_texture_rect(Style.image("vaisseau_%d" % ere), cadre, false)
			_dessus.draw_texture_rect(Style.image("vaisseau_%d_e" % ere), cadre, false, couleur(f["j"]))
			_dessus.draw_set_transform(Vector2.ZERO)
		_dessus.draw_string_outline(police, p + Vector2(-30, -14), str(f["n"]), HORIZONTAL_ALIGNMENT_CENTER, 60, 18, 6, Color.BLACK)
		_dessus.draw_string(police, p + Vector2(-30, -14), str(f["n"]), HORIZONTAL_ALIGNMENT_CENTER, 60, 18, Color.WHITE)
	for x in _eclats:
		if x[2] < 0:
			continue
		_dessus.draw_arc(x[0], 25 + 70 * x[2], 0, TAU, 44, Color(x[1], 1.0 - x[2]), 6 * (1 - x[2]) + 1, true)

func _symbole(nature: String, p: Vector2) -> void:
	if nature == "ordinaire":
		return
	_dessus.draw_circle(p, 12, Color(0.05, 0.06, 0.1, 0.9))
	match nature:
		"ancien":  # une main ouverte
			for k in 4:
				_dessus.draw_line(p + Vector2(-3 + k * 2.2, 2), p + Vector2(-5 + k * 3.3, -7 + absf(k - 1.5)), Color("ffe2a0"), 2, true)
			_dessus.draw_circle(p + Vector2(0, 3), 4.5, Color("ffe2a0"), true, -1, true)
			_dessus.draw_line(p + Vector2(3, 3), p + Vector2(8, -1), Color("ffe2a0"), 2, true)
		"science":
			_dessus.draw_polyline(PackedVector2Array([p + Vector2(-2.5, -7), p + Vector2(-2.5, -1), p + Vector2(-6, 6), p + Vector2(6, 6), p + Vector2(2.5, -1), p + Vector2(2.5, -7)]), Color("7fe6ff"), 2, true)
		"industrie":
			_dessus.draw_line(p + Vector2(-5, 7), p + Vector2(2, -2), Color("e0b070"), 3, true)
			_dessus.draw_line(p + Vector2(-2, -6), p + Vector2(7, 2), Color("d0d4da"), 5, true)
		"fort":
			_dessus.draw_colored_polygon(PackedVector2Array([p + Vector2(-6, -6), p + Vector2(6, -6), p + Vector2(5, 2), p + Vector2(0, 8), p + Vector2(-5, 2)]), Color("d0d4da"))
