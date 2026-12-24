class_name Hud
extends Control
## Interface pendant la partie.

var partie: Partie
var alerte := Vector2.ZERO
var alerte_t := 0.0
var ralliement := false
var onglet := ""  # "", batir, former, evoluer, repartition

var _pastilles: Array = []
var _pop: Label
var _bas := PanelContainer.new()
var _contenu := HBoxContainer.new()
var _boite_repartition: PanelContainer
var _objectif: Label
var _messages := VBoxContainer.new()
var _modale: Control
var _vitesse: Button
var _signature := ""
var _t := 0.0
var _etape := 0
var _payants: Array = []  # [bouton, coût, condition]

const ETAPES := ["Forme des villageois (bouton Former)", "Construis une hutte pour loger ton clan", "Construis un camp de guerre",
	"Forme 5 guerriers", "Chasse un mammouth pour sa viande", "Évolue vers l'âge du bronze", "Détruis le foyer adverse"]

func _ready() -> void:
	theme = Style.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var m := Style.marges()
	var haut := HBoxContainer.new()
	haut.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	haut.offset_left = m.x
	haut.offset_top = m.y
	haut.offset_right = -m.z
	haut.mouse_filter = MOUSE_FILTER_IGNORE
	haut.add_theme_constant_override("separation", 8)
	add_child(haut)
	for i in 3:
		haut.add_child(_pastille(i))
	var pp := PanelContainer.new()
	pp.custom_minimum_size.y = 64
	var h := HBoxContainer.new()
	h.add_child(Style.icone("i_population", 36))
	_pop = Style.etiquette("", 24)
	_pop.custom_minimum_size.x = 74
	h.add_child(_pop)
	pp.add_child(h)
	haut.add_child(pp)
	var vide := Control.new()
	vide.size_flags_horizontal = SIZE_EXPAND_FILL
	vide.mouse_filter = MOUSE_FILTER_IGNORE
	haut.add_child(vide)
	_vitesse = Style.bouton("x1", _changer_vitesse, Vector2(76, 64))
	haut.add_child(_vitesse)
	var bp := Style.bouton("", func(): menu_pause(true), Vector2(76, 64))
	bp.icon = Style.image("i_pause")
	bp.expand_icon = true
	bp.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	haut.add_child(bp)

	_objectif = Style.etiquette("", 20, Style.CREME)
	_objectif.position = Vector2(m.x + 6, m.y + 72)
	_ombre(_objectif)
	add_child(_objectif)

	_messages.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	_messages.offset_top = m.y + 104
	_messages.grow_horizontal = GROW_DIRECTION_BOTH
	_messages.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_messages)

	var mini := Minicarte.new()
	mini.partie = partie
	mini.hud = self
	add_child(mini)
	mini.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	mini.offset_left = -m.z - 236
	mini.offset_top = -m.w - 126
	mini.offset_right = -m.z
	mini.offset_bottom = -m.w

	add_child(_bas)
	_bas.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_bas.grow_vertical = GROW_DIRECTION_BEGIN
	_bas.offset_left = m.x
	_bas.offset_bottom = -m.w
	_bas.offset_top = -m.w
	_contenu.add_theme_constant_override("separation", 8)
	_bas.add_child(_contenu)
	_objectif.text = ""
	rafraichir()

func _ombre(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Style.FOND)
	l.add_theme_constant_override("outline_size", 7)

func _pastille(i: int) -> Button:
	var nom: String = Donnees.ressources["ordre"][i]
	var b := Style.bouton("", func(): _basculer("repartition"), Vector2(172, 64))
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(h)
	h.add_child(Style.icone("i_" + nom, 38))
	var q := Style.etiquette("0", 25)
	q.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(q)
	var v := Style.etiquette("0", 18, Style.GRIS)
	h.add_child(v)
	h.add_child(Style.icone("i_ouvrier", 22))
	_pastilles.append([q, v])
	return b

func _changer_vitesse() -> void:
	partie.vitesse = partie.vitesse % 3 + 1
	_vitesse.text = "x%d" % partie.vitesse

func _basculer(o: String) -> void:
	onglet = "" if onglet == o else o
	rafraichir()

func message(s: String, c := Style.CREME) -> void:
	while _messages.get_child_count() > 2:
		var v := _messages.get_child(0)
		_messages.remove_child(v)
		v.queue_free()
	var l := Style.etiquette(s, 26, c)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ombre(l)
	_messages.add_child(l)
	var t := l.create_tween()
	t.tween_interval(2.6)
	t.tween_property(l, "modulate:a", 0.0, 0.6)
	t.tween_callback(l.queue_free)

# ---------------------------------------------------------------- rafraîchissement

func _process(dt: float) -> void:
	alerte_t = maxf(0, alerte_t - dt)
	_t += dt
	if _t < 0.1:
		return
	_t = 0
	var s := partie.sim
	var j := partie.moi
	var m := s.par_metier(j)
	for i in 3:
		_pastilles[i][0].text = str(s.joueurs[j]["stock"][i])
		_pastilles[i][1].text = str(m[i])
	var p := s.population(j)
	var pm := s.population_max(j)
	_pop.text = "%d/%d" % [p, pm]
	_pop.add_theme_color_override("font_color", Style.ROUGE if p >= pm and pm < Simulation.POP_MAX else Style.CREME)
	partie.monde.selection = partie.monde.selection.filter(func(i): return s.ents.has(i))
	for x in _payants:
		if is_instance_valid(x[0]):
			x[0].disabled = not (s.peut_payer(j, x[1]) and x[2].call())
			x[3].modulate.a = 0.45 if x[0].disabled else 1.0
	var sig := _signer()
	if sig != _signature:
		rafraichir()
	_suivre_objectif()

func _signer() -> String:
	## Le panneau n'est reconstruit que si ce qu'il montre a changé.
	var s := partie.sim
	var r := [onglet, s.joueurs[partie.moi]["age"], s.joueurs[partie.moi]["evolution"] / 10, ralliement]
	var types := {}
	for i in partie.monde.selection:
		var e: Entite = s.ents[i]
		types[e.type] = types.get(e.type, 0) + 1
		if e.genre != Entite.UNITE:
			r.append([e.file.duplicate(), e.fini, e.file_t / 5, e.pv < e.pv_max, e.quantite / 1000])
		elif partie.monde.selection.size() == 1:
			r.append(e.pv / 100)
	r.append(types)
	if onglet == "former":
		r.append([s.en_file(partie.moi), s.nombre(partie.moi, "camp", true)])
	return str(r)

func _suivre_objectif() -> void:
	var s := partie.sim
	var j := partie.moi
	var g := partie.guerriers().size()
	var faits := [s.nombre(j, "villageois") >= 8, s.nombre(j, "hutte", true) > 0, s.nombre(j, "camp", true) > 0,
		g >= 5, s.unites[2].size() < 4 or s.joueurs[j]["age"] > 0, s.joueurs[j]["age"] > 0, false]
	while _etape < faits.size() - 1 and faits[_etape]:
		_etape += 1
	_objectif.visible = _boite_repartition == null
	_objectif.text = "Objectif : " + ETAPES[_etape]

func rafraichir() -> void:
	if not is_inside_tree():
		return
	for c in _contenu.get_children():
		c.hide()
		c.queue_free()
	_payants.clear()
	if _boite_repartition:
		_boite_repartition.hide()
		_boite_repartition.queue_free()
		_boite_repartition = null
	var s := partie.sim
	var sel: Array = partie.monde.selection.filter(func(i): return s.ents.has(i))
	if not partie.monde.fantome.is_empty():
		_panneau_placement()
	elif not sel.is_empty():
		_panneau_selection(sel)
	else:
		match onglet:
			"batir": _panneau_batir()
			"former": _panneau_former()
			"evoluer": _panneau_evoluer()
			_: _panneau_principal()
		if onglet == "repartition":
			_panneau_repartition()
	_signature = _signer()
	_caler_bas.call_deferred()

func _caler_bas() -> void:
	# Le texte replié change de hauteur une image plus tard : on recale deux fois
	for i in 2:
		_bas.reset_size()
		_bas.position.y = size.y - Style.marges().w - _bas.size.y
		await get_tree().process_frame
		if not is_inside_tree():
			return

func _tuile(nom: String, img: Control, action: Callable, l := 118) -> Button:
	var b := Style.bouton("", action, Vector2(l, 116))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 6)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	img.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(img)
	var t := Style.etiquette(nom, 17)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	b.add_child(v)
	_contenu.add_child(b)
	return b

func _cout(c: Dictionary, taille := 18) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 2)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	for r in Donnees.ressources["ordre"]:
		if c.has(r):
			h.add_child(Style.icone("i_" + r, taille + 2))
			h.add_child(Style.etiquette(str(c[r]), taille, Style.GRIS))
	return h

func _tuile_payante(type: String, action: Callable, condition := func(): return true) -> void:
	var s := partie.sim
	var c := s.cout(partie.moi, type)
	var d: Dictionary = s.stats[partie.moi][type]
	var b := _tuile(d["nom"], Style.portrait(type, 60, partie.monde.couleur(partie.moi), s.joueurs[partie.moi]["age"]), action, 138)
	b.get_child(0).add_child(_cout(c, 17))
	_payants.append([b, c, condition, b.get_child(0)])

func _retour() -> void:
	var b := Style.bouton("", func():
		onglet = ""
		ralliement = false
		partie.selectionner([]), Vector2(70, 112))
	b.icon = Style.image("i_fermer")
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_contenu.add_child(b)

func _panneau_principal() -> void:
	_tuile("Construire", Style.icone("i_batir", 56), func(): _basculer("batir"))
	_tuile("Former", Style.icone("i_ouvrier", 56), func(): _basculer("former"))
	_tuile("Armée", Style.icone("i_armee", 56), func():
		var g := partie.guerriers()
		if g.is_empty():
			message("Aucun guerrier : construis un camp de guerre")
		partie.selectionner(g))
	if partie.sim.joueurs[partie.moi]["age"] == 0:
		var e: int = partie.sim.joueurs[partie.moi]["evolution"]
		if e > 0:
			_tuile("Bronze : %d s" % (e / 10), Style.icone("i_evoluer", 56), func(): pass)
		else:
			_tuile("Évoluer", Style.icone("i_evoluer", 56), func(): _basculer("evoluer"))

func _panneau_batir() -> void:
	_retour()
	for t in ["hutte", "depot", "champ", "camp", "tour", "foyer"]:
		_tuile_payante(t, func(): partie.commencer_placement(t))

func _panneau_former() -> void:
	_retour()
	var s := partie.sim
	_tuile_payante("villageois", func(): partie.ordre({"t": "former", "type": "villageois"}))
	var camp := s.nombre(partie.moi, "camp", true) > 0
	for t in ["massier", "lancier", "frondeur"]:
		_tuile_payante(t, func(): partie.ordre({"t": "former", "type": t}), func(): return camp)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.custom_minimum_size.x = 190
	v.add_child(Style.etiquette("En formation : %d" % s.en_file(partie.moi), 20))
	var aide := Style.etiquette("Massier > Frondeur\nFrondeur > Lancier\nLancier > Massier" if camp else "Il faut un camp de guerre\npour former des guerriers", 17, Style.GRIS)
	v.add_child(aide)
	_contenu.add_child(v)

func _panneau_evoluer() -> void:
	_retour()
	var a: Dictionary = Donnees.ages[1]
	var v0 := VBoxContainer.new()
	v0.alignment = BoxContainer.ALIGNMENT_CENTER
	v0.add_child(Style.etiquette(a["nom"], 26, Style.OCRE, Style.titre))
	v0.add_child(_cout(a["cout"], 20))
	v0.add_child(Style.etiquette("Choix définitif", 17, Style.GRIS))
	_contenu.add_child(v0)
	for id in a["voies"]:
		var d: Dictionary = a["voies"][id]
		var b := Style.bouton("", func():
			partie.ordre({"t": "evoluer", "voie": id})
			onglet = ""
			rafraichir(), Vector2(330, 112))
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 12)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = MOUSE_FILTER_IGNORE
		v.add_child(Style.etiquette(d["nom"], 24, Style.CREME, Style.titre))
		var t := Style.etiquette(d["texte"], 18, Style.GRIS)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(t)
		b.add_child(v)
		_contenu.add_child(b)
		_payants.append([b, a["cout"], func(): return true, v])

func _panneau_placement() -> void:
	var f: Dictionary = partie.monde.fantome
	var d: Dictionary = Donnees.batiments[f["type"]]
	var non := Style.bouton("", partie.annuler_placement, Vector2(100, 96))
	non.icon = Style.image("i_fermer")
	var oui := Style.bouton("", partie.valider_placement, Vector2(140, 96))
	oui.icon = Style.image("i_valider")
	oui.disabled = not f["ok"]
	for b in [non, oui]:
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_contenu.add_child(non)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.custom_minimum_size.x = 430
	v.add_child(Style.etiquette(d["nom"], 26, Style.OCRE, Style.titre))
	var t := Style.etiquette(d["role"] if f["ok"] else "Glisse le bâtiment vers un terrain libre", 19, Style.CREME if f["ok"] else Style.ROUGE)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	_contenu.add_child(v)
	_contenu.add_child(oui)

func _panneau_repartition() -> void:
	var m := Style.marges()
	_boite_repartition = PanelContainer.new()
	_boite_repartition.position = Vector2(m.x, m.y + 72)
	var v := VBoxContainer.new()
	_boite_repartition.add_child(v)
	v.add_child(Style.etiquette("Priorités des villageois", 24, Style.OCRE, Style.titre))
	var poids: Array = partie.sim.joueurs[partie.moi]["poids"].duplicate()
	var somme := maxi(1, poids[0] + poids[1] + poids[2])
	for i in 3:
		var nom: String = Donnees.ressources["ordre"][i]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		h.add_child(Style.icone("i_" + nom, 40))
		var l := Style.etiquette(nom.capitalize(), 21)
		l.custom_minimum_size.x = 120
		h.add_child(l)
		h.add_child(Style.bouton("−", _poids.bind(i, -1), Vector2(76, 64)))
		var p := Style.etiquette("%d %%" % roundi(100.0 * poids[i] / somme), 22)
		p.custom_minimum_size.x = 70
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.add_child(p)
		h.add_child(Style.bouton("+", _poids.bind(i, 1), Vector2(76, 64)))
		v.add_child(h)
	v.add_child(Style.bouton("Fermer", func(): _basculer("repartition"), Vector2(0, 60)))
	add_child(_boite_repartition)

func _poids(i: int, d: int) -> void:
	var p: Array = partie.sim.joueurs[partie.moi]["poids"].duplicate()
	p[i] = clampi(p[i] + d, 0, 10)
	if p[0] + p[1] + p[2] == 0:
		return
	partie.sim.joueurs[partie.moi]["poids"] = p  # affichage immédiat
	partie.ordre({"t": "repartition", "poids": p})
	rafraichir()

func _panneau_selection(sel: Array) -> void:
	_retour()
	var s := partie.sim
	var e: Entite = s.ents[sel[0]]
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.custom_minimum_size.x = 340
	if sel.size() > 1:
		var types := {}
		for i in sel:
			types[s.ents[i].type] = types.get(s.ents[i].type, 0) + 1
		for t in types:
			var h := HBoxContainer.new()
			h.add_child(Style.portrait(t, 76, partie.monde.couleur(partie.moi)))
			h.add_child(Style.etiquette("x%d" % types[t], 26))
			_contenu.add_child(h)
	else:
		var fiche: Dictionary = Donnees.ressources["gisements"].get(e.type, {}) if e.genre == Entite.GISEMENT else s.carac(e)
		_contenu.add_child(Style.portrait(e.type, 92, partie.monde.couleur(e.joueur), s.joueurs[e.joueur]["age"]) if e.genre != Entite.GISEMENT else Style.icone("i_" + fiche["donne"], 80))
		v.add_child(Style.etiquette(fiche["nom"], 25, Style.OCRE if e.joueur != 1 - partie.moi else Style.ROUGE, Style.titre))
		if e.genre == Entite.GISEMENT:
			v.add_child(Style.etiquette("Reste : %d" % (e.quantite / 1000), 20))
		else:
			v.add_child(Style.etiquette("Vie : %d / %d" % [ceili(e.pv / 100.0), e.pv_max / 100], 20))
			if not e.fini:
				v.add_child(Style.etiquette("En construction", 18, Style.GRIS))
			else:
				var r := Style.etiquette(fiche["role"], 17, Style.GRIS)
				r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				v.add_child(r)
		_contenu.add_child(v)
	if e.joueur != partie.moi:
		return
	if e.genre == Entite.UNITE:
		_tuile("Repli", Style.icone("i_repli", 56), _repli)
		if e.type == "villageois":
			_tuile("Construire", Style.icone("i_batir", 56), func():
				onglet = "batir"
				partie.selectionner([]))
		return
	if e.fini:
		for t in s.stats[partie.moi][e.type].get("forme", []):
			_tuile_payante(t, func(): partie.ordre({"t": "former", "type": t, "batiment": e.id}), func(): return e.file.size() < 5)
		if not e.file.is_empty():
			var q: int = 100 * e.file_t / s.stats[partie.moi][e.file[0]]["temps"]
			var bloque: bool = q >= 100
			_tuile("Plus de place" if bloque else "%d %%  (%d)" % [q, e.file.size()], Style.icone("i_fermer", 44), func(): partie.ordre({"t": "annuler", "batiment": e.id}), 132)
		if e.type == "camp":
			_tuile("Touche la carte" if ralliement else "Ralliement", Style.icone("i_valider", 48), func():
				ralliement = true
				message("Touche l'endroit où envoyer les nouveaux guerriers")
				rafraichir(), 142)
		if e.pv < e.pv_max:
			_tuile("Réparer", Style.icone("i_batir", 52), func(): partie.ordre({"t": "batir", "cible": e.id}))
	if e.type != "foyer":
		_tuile("Détruire", Style.icone("i_supprimer", 52), func(): _confirmer("Détruire ce bâtiment ?", "Détruire", func(): partie.ordre({"t": "detruire", "cible": e.id})))

func _repli() -> void:
	for b in partie.sim.batiments[partie.moi]:
		if b.type == "foyer":
			partie.ordre({"t": "aller", "ids": partie.monde.selection.duplicate(), "x": b.x + 1000, "y": b.y - 3500})
			message("Repli vers le foyer")
			return

# ---------------------------------------------------------------- fenêtres

func _fenetre(titre: String, coul := Style.OCRE) -> VBoxContainer:
	fermer_fenetre()
	_modale = ColorRect.new()
	_modale.color = Color(0.08, 0.05, 0.04, 0.6)
	_modale.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_modale)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_modale.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.boite(Style.PANNEAU, Style.BORD, 3, 20, 28))
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size.x = 440
	p.add_child(v)
	var l := Style.etiquette(titre, 44, coul, Style.titre)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return v

func fermer_fenetre() -> void:
	if _modale:
		_modale.hide()
		_modale.queue_free()
		_modale = null

func menu_pause(oui: bool) -> void:
	partie.pause = oui
	fermer_fenetre()
	if not oui:
		return
	var v := _fenetre("Pause")
	v.add_child(Style.bouton("Reprendre", func(): menu_pause(false), Vector2(0, 76), true))
	v.add_child(Style.bouton("Son : oui" if Son.actif else "Son : non", func():
		Son.actif = not Son.actif
		menu_pause(true)))
	v.add_child(Style.bouton("Sauvegarder et quitter", func():
		partie.sauvegarder()
		partie.quitter.emit()))
	v.add_child(Style.bouton("Abandonner la partie", func(): _confirmer("Abandonner la partie ?", "Abandonner", func():
		partie.pause = false
		partie.ordre({"t": "abandonner"}))))

func _confirmer(question: String, oui: String, action: Callable) -> void:
	partie.pause = true
	var v := _fenetre(question)
	v.add_child(Style.bouton(oui, func():
		menu_pause(false)
		action.call()))
	v.add_child(Style.bouton("Annuler", func(): menu_pause(false)))

func fin(victoire: bool) -> void:
	var v := _fenetre("Victoire !" if victoire else "Défaite", Style.OCRE if victoire else Style.ROUGE)
	var s := partie.sim
	var t := s.tour / 10
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 36)
	g.size_flags_horizontal = SIZE_SHRINK_CENTER
	for x in ["%d min %02d" % [t / 60, t % 60], "Toi", "Adversaire"]:
		g.add_child(Style.etiquette(x, 20, Style.GRIS))
	for ligne in [["Ressources récoltées", "recolte"], ["Unités formées", "formes"], ["Unités vaincues", "tues"], ["Unités perdues", "perdus"], ["Bâtiments construits", "batiments"]]:
		g.add_child(Style.etiquette(ligne[0], 22))
		for j in [partie.moi, 1 - partie.moi]:
			g.add_child(Style.etiquette(str(s.joueurs[j]["bilan"][ligne[1]]), 22))
	v.add_child(g)
	v.add_child(Style.bouton("Retour au menu", func(): partie.quitter.emit(), Vector2(0, 76), true))
