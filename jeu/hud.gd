class_name Hud
extends Control
## Interface pendant la partie.

var partie: Partie
var alerte := Vector2.ZERO
var alerte_t := 0.0
var ralliement := false
var onglet := ""  # "", batir, former, evoluer, repartition

var combat := false  # avancer en combattant au lieu d'aller tout droit
var _defile := 0  # position du défilement des types d'unités
var visee := ""  # consigne en attente d'un endroit ou d'une unité à toucher
var tir := 0  # silo ou centre de données dont on choisit la cible
var geste := ""  # le prochain toucher choisit où creuser, bondir ou ouvrir une porte
var debarquement := false  # le prochain toucher choisit où débarquer
var par := 1  # unités formées par toucher
var cat_batir := 0
var cat_former := 0
var _onglets := HBoxContainer.new()
var _patience: Label
var _chrono: Label
var _arret := ""  # la situation du réseau affichée en ce moment
var cadre := false  # le prochain glissement dessine un cadre de sélection
var groupes := [[], [], []]
var _pastilles: Array = []
var _bateaux: Array = []  # compteur de bateaux de pêche, dans la pastille de nourriture
var _pop: Label
var _age: Button
var _age_titre: Label
var _age_detail: HBoxContainer
var _age_barre: ProgressBar
var _age_sig := ""
var _bas := PanelContainer.new()
var _attente := HBoxContainer.new()
var _contenu := HBoxContainer.new()
var _ameliorations := GridContainer.new()
var _etudes: Array = []  # recherches affichées : bâtiment, nom, texte, barre
var _flottant: PanelContainer  # priorités, évolution ou marché
var iem := false  # `tir` vise une impulsion, pas un piratage
var _objectif: Label
var _utile := -1  # ressource la plus utile en ce moment, dorée
var _utile_t := -1000
var _bonus: Control  # étoiles des objectifs facultatifs
var _bonus_l: Array = []
var _fete: Control
var mini: Minicarte
var didacticiel: Didacticiel
var _compte: Label
var _messages := VBoxContainer.new()
var _avis: PanelContainer
var _modale: Control
var _dialogue: PanelContainer
var _vitesse: Button
var _cadre: Button
var _cloche: Button
var _groupes: Array = []
var _signature := ""
var _t := 0.0
var _etape := 0
var _payants: Array = []  # [bouton, coût, condition, contenu]
var _appui := {}

const UNIQUES := ["paladin", "trappeur", "droujinnik", "repetition", "elephant", "samourai", "hospitalier", "plaines", "orgue", "terrecuite", "chakram", "ninja"]
const LIGNES := ["melee", "lance", "tir", "paladin", "trappeur", "droujinnik", "repetition", "elephant", "samourai", "hospitalier", "plaines", "orgue", "terrecuite", "chakram", "ninja", "monte", "siege", "belier", "soin", "pretre", "peche", "transport", "navire", "bombarde", "ballon", "cargo", "chasseur", "bombardier", "helico", "vaisseau", "drone", "titan", "robot", "rover", "foreur", "bouclier", "glacier", "araignee", "sauteur", "mirage", "tisseur", "passeur"]
const CHAMPIONS := ["tortue", "aigle", "ours", "dragon", "tigre", "renard"]
const ARMEE := ["melee", "lance", "tir", "paladin", "trappeur", "droujinnik", "repetition", "elephant", "samourai", "hospitalier", "plaines", "orgue", "terrecuite", "chakram", "ninja", "monte", "siege", "belier", "soin", "pretre", "navire", "bombarde", "transport", "ballon", "cargo", "chasseur", "bombardier", "helico", "vaisseau", "drone", "titan", "robot", "foreur", "bouclier", "glacier", "araignee", "sauteur", "mirage", "tisseur", "passeur", "heros", "tortue", "aigle", "ours", "dragon", "tigre", "renard"]
const A_BATIR := [["Peuple", ["hutte", "foyer", "eglise", "universite"]], ["Récolte", ["depot", "champ", "enclos", "mine", "terraformeur"]],
	["Industrie", ["marche", "port", "fonderie", "derrick", "plateforme", "centrale", "station"]], ["Armée", ["camp", "atelier", "aerodrome", "serveur", "silo"]],
	["Défense", ["tour", "mur", "porte", "chateau", "pont", "piege", "obstacle", "dome"]], ["Espace", ["fusee", "portail"]]]
const AU_MAXIMUM := 6  # onglet de ceux que l'on ne peut plus bâtir
const A_FORMER := [["Troupes", ["villageois", "melee", "lance", "tir", "paladin", "trappeur", "droujinnik", "repetition", "elephant", "samourai", "hospitalier", "plaines", "orgue", "terrecuite", "chakram", "ninja", "monte", "tortue", "aigle", "ours", "dragon", "tigre", "renard"]], ["Engins et soins", ["siege", "belier", "soin", "pretre", "robot", "charrette"]], ["En mer", ["peche", "marchand", "transport", "navire", "bombarde"]], ["Dans le ciel", ["ballon", "cargo", "chasseur", "bombardier", "helico", "drone", "vaisseau"]], ["Pionniers", ["rover", "titan", "foreur", "bouclier", "glacier", "araignee", "sauteur", "mirage", "tisseur", "passeur"]]]
const CONSIGNES := [["patrouille", "Patrouiller", "Aller-retour entre ici et l'endroit touché", "i_echange"], ["proteger", "Protéger", "Suivre un villageois, une unité ou un bâtiment", "i_population"],
	["zone", "Garder une zone", "Repousser ce qui approche, sans poursuivre", "i_cadre"], ["tenir", "Tenir la position", "Ne plus bouger, frapper à portée", "i_drapeau"], ["libre", "Libre", "Comportement ordinaire", "i_armee"]]
const EN_VRAC := 9  # au-delà, les menus se rangent par catégories
const ETAPES := ["Forme des villageois (bouton Former)", "Touche une ressource en haut pour y envoyer un villageois", "Construis une hutte pour loger ton peuple", "Construis un camp de guerre",
	"Forme 5 guerriers", "Change d'âge : touche le bouton doré en haut", "Atteins l'âge du fer", "Construis un atelier pour les montés", "Bâtis un marché pour échanger tes surplus", "Détruis les foyers adverses, ou vise les étoiles"]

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
	haut.add_theme_constant_override("separation", 6)
	for i in 6:
		haut.add_child(_pastille(i))
	var pp := PanelContainer.new()
	pp.custom_minimum_size.y = 62
	var h := HBoxContainer.new()
	h.add_child(Style.icone("i_population", 34))
	_pop = Style.etiquette("", 22)
	_pop.custom_minimum_size.x = 64
	h.add_child(_pop)
	pp.add_child(h)
	haut.add_child(pp)
	var vide := Control.new()
	vide.size_flags_horizontal = SIZE_EXPAND_FILL
	vide.mouse_filter = MOUSE_FILTER_IGNORE
	haut.add_child(vide)
	_age = Style.bouton("", func(): _basculer("evoluer"), Vector2(312, 62))
	haut.add_child(_age)
	var ha := HBoxContainer.new()
	ha.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 6)
	ha.mouse_filter = MOUSE_FILTER_IGNORE
	_age.add_child(ha)
	ha.add_child(Style.icone("i_evoluer", 46))
	var va := VBoxContainer.new()
	va.size_flags_horizontal = SIZE_EXPAND_FILL
	va.alignment = BoxContainer.ALIGNMENT_CENTER
	va.add_theme_constant_override("separation", -2)
	va.mouse_filter = MOUSE_FILTER_IGNORE
	ha.add_child(va)
	_age_titre = Style.etiquette("", 18)
	va.add_child(_age_titre)
	_age_detail = HBoxContainer.new()
	_age_detail.mouse_filter = MOUSE_FILTER_IGNORE
	va.add_child(_age_detail)
	_age_barre = ProgressBar.new()
	_age_barre.show_percentage = false
	_age_barre.custom_minimum_size = Vector2(0, 14)
	_age_barre.mouse_filter = MOUSE_FILTER_IGNORE
	_age_barre.add_theme_stylebox_override("background", Style.boite(Style.FOND, Style.BORD, 1, 4, 0))
	_age_barre.add_theme_stylebox_override("fill", Style.boite(Style.OCRE, Style.OCRE, 0, 4, 0))
	va.add_child(_age_barre)
	_vitesse = Style.bouton("x1", _changer_vitesse, Vector2(66, 62))
	haut.add_child(_vitesse)
	var bp := Style.bouton("", func(): menu_pause(true), Vector2(66, 62))
	_icone(bp, "i_pause")
	haut.add_child(bp)
	# Colonne de droite : cadre de sélection et groupes mémorisés
	var col := VBoxContainer.new()
	add_child(col)
	col.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	col.grow_horizontal = GROW_DIRECTION_BEGIN
	col.offset_top = m.y + 72
	col.offset_right = -m.z
	col.offset_left = -m.z - 78
	col.add_theme_constant_override("separation", 8)
	_cadre = Style.bouton("", func():
		cadre = not cadre
		if cadre:
			message("Trace un cadre autour des unités à choisir"), Vector2(78, 72))
	_icone(_cadre, "i_cadre")
	col.add_child(_cadre)
	_cloche = Style.bouton("", func():
		var s := partie.sim
		if s.unites[partie.moi].any(func(u): return u.abri > 0 or u.etat == Entite.VERS_ABRI):
			partie.ordre({"t": "sortir", "cible": 0})
			message("Fin de l'alerte : tout le monde au travail !")
		else:
			partie.ordre({"t": "alerte"})
			Son.jouer("cor_alerte", -5)
			message("Villageois, à l'abri !", Style.ROUGE), Vector2(78, 72))
	_icone(_cloche, "i_cor")
	col.add_child(_cloche)
	for g in 3:
		var b := Style.bouton(str(g + 1), func(): pass, Vector2(78, 66))
		b.button_down.connect(func(): _appui[g] = Time.get_ticks_msec())
		b.button_up.connect(_groupe.bind(g))
		b.add_theme_font_size_override("font_size", 21)
		_groupes.append(b)
		col.add_child(b)

	var ciel := Meteo.Cadran.new()
	ciel.partie = partie
	add_child(ciel)
	ciel.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	ciel.offset_left = -m.z - 78 - 8 - 66
	ciel.offset_right = -m.z - 78 - 8
	ciel.offset_top = m.y + 72
	ciel.offset_bottom = m.y + 72 + 62

	_objectif = Style.etiquette("", 20, Style.CREME)
	_objectif.position = Vector2(m.x + 6, m.y + 72)
	_ombre(_objectif)
	add_child(_objectif)
	_bonus = VBoxContainer.new()
	_bonus.mouse_filter = MOUSE_FILTER_IGNORE
	_bonus.add_theme_constant_override("separation", 0)
	_bonus.visible = false
	add_child(_bonus)
	for i in 2:
		var hb := HBoxContainer.new()
		hb.mouse_filter = MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 6)
		var et := Etoile.new()
		et.custom_minimum_size = Vector2(26, 26)
		hb.add_child(et)
		var lb := Style.etiquette("", 20, Style.CREME)
		_ombre(lb)
		hb.add_child(lb)
		_bonus.add_child(hb)
		_bonus_l.append([et, lb])
	_compte = Style.etiquette("", 30, Style.OCRE, Style.titre)
	_ombre(_compte)
	_compte.position = Vector2(m.x + 6, m.y + 100)
	add_child(_compte)

	_messages.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	_messages.offset_top = m.y + 104
	_messages.grow_horizontal = GROW_DIRECTION_BOTH
	_messages.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_messages)

	mini = Minicarte.new()
	mini.partie = partie
	mini.hud = self
	add_child(mini)
	mini.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	mini.offset_left = -m.z - 236
	mini.offset_top = -m.w - 126
	mini.offset_right = -m.z
	mini.offset_bottom = -m.w

	add_child(_onglets)
	_onglets.add_theme_constant_override("separation", 6)
	_onglets.mouse_filter = MOUSE_FILTER_IGNORE
	_patience = Style.etiquette("", 30, Style.OCRE, Style.titre)
	_patience.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ombre(_patience)
	add_child(_patience)
	_patience.set_anchors_and_offsets_preset(PRESET_HCENTER_WIDE)
	_vitesse.visible = partie.reseau == null
	add_child(_attente)
	_attente.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_bas)
	_bas.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_bas.grow_vertical = GROW_DIRECTION_BEGIN
	_bas.offset_left = m.x
	_bas.offset_bottom = -m.w
	_bas.offset_top = -m.w
	_contenu.add_theme_constant_override("separation", 8)
	var etages := VBoxContainer.new()
	etages.add_theme_constant_override("separation", 8)
	for s in ["h_separation", "v_separation"]:
		_ameliorations.add_theme_constant_override(s, 6)
	_ameliorations.hide()
	etages.add_child(_ameliorations)
	etages.add_child(_contenu)
	_bas.add_child(etages)
	rafraichir()
	if partie.sim.mission.get("id", 0) < 0:
		didacticiel = Didacticiel.new()
		didacticiel.hud = self
		didacticiel.partie = partie
		add_child(didacticiel)
		_messages.offset_left += 220  # à côté du panneau des leçons
		_messages.offset_right += 220

func _ombre(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", Style.FOND)
	l.add_theme_constant_override("outline_size", 7)

func _icone(b: Button, nom: String) -> void:
	b.icon = Style.image(nom)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER

func valider_ressource(vers: int, de: int) -> void:
	## Confirmation : le compteur choisi s'allume en vert avec un +1, l'autre perd 1 en rouge.
	for x in [[vers, Style.VERT, "+1"], [de, Style.ROUGE, "−1"]]:
		if x[0] < 0:
			continue
		var b: Button = _pastilles[x[0]][2]
		b.self_modulate = x[1] * 2.2
		b.create_tween().tween_property(b, "self_modulate", Color.WHITE, 1.2)
		var l := Style.etiquette(x[2], 28, x[1])
		_ombre(l)
		add_child(l)
		l.global_position = b.global_position + Vector2(b.size.x / 2 - 14, b.size.y - 4)
		var t := l.create_tween()
		t.tween_property(l, "position:y", l.position.y + 34, 1.1)
		t.parallel().tween_property(l, "modulate:a", 0.0, 1.1).set_ease(Tween.EASE_IN)
		t.tween_callback(l.queue_free)

func _groupe(g: int) -> void:
	## Appui court : rappelle le groupe. Appui long, ou groupe vide : mémorise la sélection.
	var tous: Array = groupes[g].filter(func(i): return partie.sim.ents.has(i))
	var choix := partie.choix_militaires()
	if Time.get_ticks_msec() - _appui.get(g, 0) > 450 or tous.is_empty():
		if choix.is_empty():
			message("Choisis des guerriers, puis garde le doigt sur %d pour créer le groupe" % (g + 1))
			return
		groupes[g] = choix.duplicate()
		message("Groupe %d : %d unités" % [g + 1, choix.size()], Style.OCRE)
	elif tous == choix:
		# Deuxième appui : la vue rejoint le groupe
		partie.centre = partie.monde.pos(partie.sim.ents[tous[0]])
	else:
		partie.selectionner(tous)
		partie._parler(partie.sim.ents[tous[0]], 0)

func _pastille(i: int) -> Button:
	var nom: String = Donnees.ressources["ordre"][i]
	# Appui court : un villageois de plus ici. Appui long : toutes les priorités.
	var b := Style.bouton("", func(): pass, Vector2(124, 62))
	b.button_down.connect(func(): _appui["r%d" % i] = Time.get_ticks_msec())
	b.button_up.connect(func():
		if Time.get_ticks_msec() - _appui.get("r%d" % i, 0) > 450:
			_basculer("repartition")
		else:
			partie.ordre({"t": "renfort_ressource", "r": i}))
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 6)
	h.add_theme_constant_override("separation", 4)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(h)
	h.add_child(Style.icone("i_" + nom, 40))
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -7)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(v)
	var q := Style.etiquette("0", 23)
	v.add_child(q)
	var o := Style.etiquette("0", 15, Style.GRIS)
	v.add_child(o)
	_pastilles.append([q, o, b])
	if i == 0:
		# Les bateaux de pêche nourrissent aussi le peuple, mais se comptent à part
		var w := VBoxContainer.new()
		w.alignment = BoxContainer.ALIGNMENT_CENTER
		w.add_theme_constant_override("separation", -7)
		w.mouse_filter = MOUSE_FILTER_IGNORE
		w.add_child(Style.icone("i_peche", 34))
		var n := Style.etiquette("0", 15, Color("8fc7e8"))
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		w.add_child(n)
		h.add_child(w)
		w.hide()
		_bateaux = [w, n, b]
	return b

func _changer_vitesse() -> void:
	partie.vitesse = partie.vitesse % 3 + 1
	_vitesse.text = "x%d" % partie.vitesse

func _basculer(o: String) -> void:
	onglet = "" if onglet == o else o
	rafraichir()

func suivre_reseau() -> void:
	## Montre à tous pourquoi la partie s'est arrêtée, et ce qu'on peut y faire.
	var r := partie.reseau
	var t: String = r.situation["type"] if not partie.finie else ""
	var qui: String = r.situation["qui"]
	_patience.text = ""
	if t == "attente" or (t == "" and not r.hote and r._muet > 2.0):
		_patience.text = "En attente de %s…" % (qui if t != "" else r.joueurs[0]["nom"])
	elif t == "reprise":
		_patience.text = "La partie reprend dans %d…" % ceili(r.reste_decompte)
	var k := "" if t in ["", "attente", "reprise"] else "%s/%s/%d" % [t, qui, r.a_decider]
	if is_instance_valid(_chrono) and _modale:
		_chrono.text = "%d:%02d" % [int(r.depuis) / 60, int(r.depuis) % 60]
	if k == _arret:
		return
	_arret = k
	if k == "":
		if not partie.finie:
			fermer_fenetre()
		return
	var moi_meme: bool = qui == r.nom
	if r.hote and r.a_decider >= 0:
		var absent: int = r.a_decider
		var v := _fenetre("%s ne revient pas" % r.joueurs[absent]["nom"])
		v.add_child(_phrase("On l'attend depuis un moment. Un bot peut jouer à sa place : s'il revient, il reprendra son peuple."))
		v.add_child(Style.bouton("Attendre encore", r.patienter_encore, Vector2(0, 76), true))
		v.add_child(Style.bouton("Mettre un bot", func(): r.mettre_un_bot(absent)))
		v.add_child(Style.bouton("Sauvegarder et quitter", _garder_et_quitter))
		return
	match t:
		"pause":
			var v := _fenetre("Pause")
			v.add_child(_phrase("Demandée par toi" if moi_meme else "Demandée par %s" % qui))
			v.add_child(Style.bouton("Reprendre", func(): r.demander_pause(false), Vector2(0, 76), true))
			v.add_child(Style.bouton("Réglages", reglages))
			_boutons_depart(v)
		"absent":
			var v := _fenetre("On attend %s" % qui)
			_chrono = Style.etiquette("0:00", 34, Style.CREME)
			_chrono.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(_chrono)
			v.add_child(_phrase("Un appel, une autre appli ou le Wi-Fi perdu. La partie reprendra toute seule à son retour."))
			_boutons_depart(v)
		"coupee", "salon":
			var v := _fenetre("Connexion perdue" if t == "coupee" else "%s rouvre la partie" % qui)
			_chrono = Style.etiquette("0:00", 34, Style.CREME)
			_chrono.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(_chrono)
			v.add_child(_phrase("On essaie de rejoindre %s. Garde le jeu ouvert." % qui if t == "coupee" else "Tu as retrouvé ta place. La partie va reprendre."))
			_boutons_seul(v)

func _phrase(t: String) -> Label:
	var l := Style.etiquette(t, 20, Style.CREME)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _garder_et_quitter() -> void:
	partie.sauvegarder()
	partie.quitter.emit()

func _boutons_depart(v: VBoxContainer) -> void:
	if partie.reseau.hote:
		v.add_child(Style.bouton("Sauvegarder et quitter", _garder_et_quitter))
		v.add_child(Style.bouton("Arrêter sans sauvegarder", func(): _confirmer("Effacer cette partie pour tout le monde ?", "Effacer", func():
			partie.reseau.effacer()
			partie.quitter.emit())))
	else:
		v.add_child(Style.bouton("Quitter la partie", func(): _confirmer("Un bot jouera à ta place. Tu pourras revenir tant que l'hôte garde la partie.", "Quitter", func():
			partie.sauvegarder()
			partie.quitter.emit())))

func _boutons_seul(v: VBoxContainer) -> void:
	v.add_child(Style.bouton("Continuer seul contre des bots", func():
		fermer_fenetre()
		partie.continuer_seul()))
	if FileAccess.file_exists("user://partie.sav"):
		v.add_child(Style.etiquette("Continuer seul remplacera ta partie solo sauvegardée.", 16, Style.GRIS))
	v.add_child(Style.bouton("Retour au menu", func(): partie.quitter.emit()))

func sans_hote(raison: String) -> void:
	## L'hôte est parti pour de bon : la partie s'arrête là, ou continue ici sans les autres.
	partie.pause = true
	_arret = ""
	_patience.text = ""
	var v := _fenetre(raison)
	v.add_child(_phrase("S'il l'a sauvegardée, vous la retrouverez ensemble : il la rouvre, et tu la rejoins depuis « Entre amis »."))
	_boutons_seul(v)

func dialogue(qui: String, texte: String) -> void:
	## Réplique d'un personnage de la campagne, affichée le temps de la lire.
	if _dialogue and is_instance_valid(_dialogue):
		_dialogue.queue_free()
	_dialogue = PanelContainer.new()
	_dialogue.mouse_filter = MOUSE_FILTER_IGNORE
	_dialogue.add_theme_stylebox_override("panel", Style.boite(Style.PANNEAU, Style.BORD, 1, 20, 14))
	add_child(_dialogue)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 560
	v.mouse_filter = MOUSE_FILTER_IGNORE
	_dialogue.add_child(v)
	v.add_child(Style.etiquette(qui, 21, Style.OCRE, Style.titre))
	var l := Style.etiquette(texte, 20)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	_dialogue.position = Vector2((size.x - 590) / 2, size.y - 290)
	var t := _dialogue.create_tween()
	_dialogue.modulate.a = 0.0
	t.tween_property(_dialogue, "modulate:a", 1.0, 0.3)
	t.tween_interval(3.0 + texte.length() * 0.055)
	t.tween_property(_dialogue, "modulate:a", 0.0, 0.6)
	t.tween_callback(_dialogue.queue_free)

var _chef: PanelContainer

func chef(civ: String, texte: String) -> void:
	## Un dirigeant adverse prend la parole, à gauche, sans arrêter le jeu.
	if is_instance_valid(_chef):
		_chef.queue_free()
	_chef = PanelContainer.new()
	_chef.mouse_filter = MOUSE_FILTER_IGNORE
	_chef.add_theme_stylebox_override("panel", Style.boite(Color(Style.PANNEAU, 0.93), Color(Donnees.civilisations[civ]["couleur"]), 2, 16, 10))
	add_child(_chef)
	var h := HBoxContainer.new()
	h.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 12)
	_chef.add_child(h)
	h.add_child(Style.chef(civ, 92))
	var v := VBoxContainer.new()
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.custom_minimum_size.x = 300
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var d: Dictionary = Donnees.civilisations[civ]["chef"]
	v.add_child(Style.etiquette(d["nom"], 20, Style.OCRE, Style.titre))
	v.add_child(Style.etiquette("%s, %s" % [d["titre"], Donnees.civilisations[civ]["nom"]], 14, Style.GRIS))
	var l := Style.etiquette("« %s »" % texte, 17)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	_chef.position = Vector2(Style.marges().x, 150)
	_chef.modulate.a = 0.0
	var t := _chef.create_tween()
	t.tween_property(_chef, "modulate:a", 1.0, 0.3)
	t.tween_interval(3.5 + texte.length() * 0.05)
	t.tween_property(_chef, "modulate:a", 0.0, 0.6)
	t.tween_callback(_chef.queue_free)

var _sous_titre: Label

func _sous_titrer() -> void:
	## Traduction de ce que vient de dire un villageois dans sa langue.
	if _sous_titre == null:
		_sous_titre = Style.etiquette("", 19, Color("f1e2b8"))
		_sous_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_sous_titre.mouse_filter = MOUSE_FILTER_IGNORE
		_ombre(_sous_titre)
		add_child(_sous_titre)
		_sous_titre.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
		_sous_titre.grow_horizontal = GROW_DIRECTION_BOTH
	var age := (Time.get_ticks_msec() - Son.sous_titre_t) / 1000.0
	_sous_titre.visible = Son.sous_titre != "" and age < 2.6
	if _sous_titre.visible:
		_sous_titre.text = Son.sous_titre
		_sous_titre.position = Vector2((size.x - _sous_titre.size.x) / 2, size.y - 262)
		_sous_titre.modulate.a = clampf((2.6 - age) * 2.0, 0, 1)

func avis(type: String, manque: Dictionary, etat: String, c: Color) -> void:
	## Commande sans les ressources : ce qu'il manque, et ce que devient l'unité.
	_panneau_avis(Style.portrait(type, 60, partie.monde.couleur(partie.moi), partie.sim.joueurs[partie.moi]["age"]),
		"%s : %s" % [partie.sim.stats[partie.moi][type]["nom"], etat.to_lower() if etat.begins_with("En ") else etat], manque, "Les bâtiments sont occupés : elle attend une place", c)

func _panneau_avis(img: Control, titre: String, manque: Dictionary, sinon: String, c: Color) -> void:
	if is_instance_valid(_avis):
		_avis.hide()
		_avis.queue_free()
	_avis = PanelContainer.new()
	_avis.mouse_filter = MOUSE_FILTER_IGNORE
	_avis.add_theme_stylebox_override("panel", Style.boite(Color(Style.PANNEAU, 0.94), c, 2, 16, 12))
	var h := HBoxContainer.new()
	h.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 14)
	_avis.add_child(h)
	h.add_child(img)
	var v := VBoxContainer.new()
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	h.add_child(v)
	v.add_child(Style.etiquette(titre, 21, c))
	var l := HBoxContainer.new()
	l.add_theme_constant_override("separation", 6)
	v.add_child(l)
	if manque.is_empty():
		l.add_child(Style.etiquette(sinon, 18, Style.CREME))
	else:
		l.add_child(Style.etiquette("Il manque", 18, Style.CREME))
		for x in manque:
			l.add_child(Style.icone("i_" + x, 28))
			l.add_child(Style.etiquette("%d %s" % [manque[x], Donnees.ressources["noms"][Donnees.ressources["ordre"].find(x)].to_lower()], 20, Style.ROUGE.lightened(0.25)))
	add_child(_avis)
	_avis.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	_avis.grow_horizontal = GROW_DIRECTION_BOTH
	_avis.offset_top = _messages.offset_top + 96
	_avis.offset_left += _messages.offset_left if _messages.offset_left > 100 else 0.0
	Son.jouer("clic", -6)
	var t := _avis.create_tween()
	t.tween_interval(3.4)
	t.tween_property(_avis, "modulate:a", 0.0, 0.5)
	t.tween_callback(_avis.queue_free)

func _expliquer(b: Button, c: Dictionary, condition: Callable, titre: String, image: Callable, motif: Callable) -> void:
	## Un bouton grisé répond quand même au doigt : il dit pourquoi il est grisé.
	var debut := [Vector2.INF]
	b.gui_input.connect(func(ev):
		if not ev is InputEventMouseButton or ev.button_index != MOUSE_BUTTON_LEFT:
			return
		if ev.pressed:
			debut[0] = ev.global_position
		elif b.disabled and debut[0].distance_to(ev.global_position) < 24:
			var manque := {}
			var texte := ""
			if condition.call():
				for x in c:
					var m: int = c[x] - partie.sim.joueurs[partie.moi]["stock"][Donnees.ressources["ordre"].find(x)]
					if m > 0:
						manque[x] = m
				if manque.is_empty():
					return  # il vient de redevenir disponible
			else:
				texte = motif.call()
			_panneau_avis(image.call(), titre, manque, texte, Style.ROUGE.lightened(0.15)))

func _pourquoi_pas(t: String) -> String:
	## Pourquoi cette unité ou ce bâtiment ne peut plus être commandé.
	var s := partie.sim
	var j := partie.moi
	if Donnees.batiments.has(t):
		if t == "hutte":
			return "Limite atteinte (%d) : tu peux déjà loger tout ton peuple" % s.limite(j, t)
		return "Limite atteinte : tu en as déjà %d sur %d" % [s.nombre(j, t), s.limite(j, t)]
	if s.champion_pris(j, t):
		return "Un seul champion à la fois : le tien est vivant ou en formation"
	if not _reste_a_former(t):
		return "Limite atteinte : %d au plus, en comptant ceux en formation" % s.limite(j, t)
	for b in Donnees.batiments:
		if t in s.stats[j][b].get("forme", []) and s.debloque(j, b):
			var nom: String = s.stats[j][b]["nom"]
			return "%s : attends la fin du chantier" % nom if s.nombre(j, b) > 0 else "Construis d'abord : " + nom
	return "Indisponible pour l'instant"

func message(s: String, c := Style.CREME) -> void:
	for v in _messages.get_children():
		if v.text == s:
			return  # déjà affiché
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
	_sous_titrer()
	alerte_t = maxf(0, alerte_t - dt)
	_t += dt
	if _t < 0.1:
		return
	_t = 0
	var s := partie.sim
	var j := partie.moi
	var m := s.par_metier(j)
	if absi(s.tour - _utile_t) >= 20:
		_utile_t = s.tour
		_utile = s.utile(j, _utile)
	for i in 6:
		_pastilles[i][2].visible = s.ressource_ouverte(j, i)
		_pastilles[i][0].text = str(s.joueurs[j]["stock"][i])
		_pastilles[i][1].text = "%d ouvr." % m[i]
		# La ressource clé de l'époque se repère d'un coup d'œil
		_pastilles[i][0].add_theme_color_override("font_color", Style.OCRE if i == _utile else Style.CREME)
	var peche := s.nombre(j, "peche")
	_bateaux[0].visible = peche > 0
	_bateaux[1].text = str(peche)
	_bateaux[2].custom_minimum_size.x = 164 if peche > 0 else 124
	var p := s.population(j)
	var pm := s.population_max(j)
	_pop.text = "%d/%d" % [p, pm] if pm > 0 else str(p)  # une troupe sans village n'a pas de limite
	_pop.add_theme_color_override("font_color", Style.ROUGE if pm > 0 and p >= pm and s.nombre(j, "hutte") < s.limite(j, "hutte") else Style.CREME)
	_maj_age()
	_cadre.modulate = Style.OCRE if cadre else Color.WHITE
	_cloche.modulate = Style.OCRE if s.unites[j].any(func(u): return u.abri > 0) else Color.WHITE
	for g in 3:
		var n: int = groupes[g].filter(func(i): return s.ents.has(i)).size()
		_groupes[g].text = "%d\n(%d)" % [g + 1, n] if n > 0 else str(g + 1)
		_groupes[g].modulate.a = 1.0 if n > 0 else 0.6
	partie.monde.selection = partie.monde.selection.filter(func(i): return s.ents.has(i))
	for x in _payants:
		if is_instance_valid(x[0]):
			# Les unités restent commandables sans ressources : elles passent en attente
			var riche := s.peut_payer(j, x[1])
			var attendre: bool = x.size() > 4 and x[4]
			x[0].disabled = not x[2].call() or not (riche or attendre)
			x[3].modulate.a = 0.45 if x[0].disabled else (1.0 if riche else 0.72)
	_suivre_etudes()
	var sig := _signer()
	if sig != _signature and not _doigt_pose():
		rafraichir()
	_suivre_objectif()
	var c := ""
	for k in s.joueurs.size():
		if s.joueurs[k]["compte"] > 0:
			var porte: bool = s.joueurs[k]["age"] == Simulation.DERNIER and s.nombre(k, "portail", true) > 0
			c += "%s : %s dans %d s\n" % [("Ta porte" if porte else "Ta fusée") if k == j else ("Porte (%s)" if porte else "Fusée (%s)") % partie.nom(k), "ouverture" if porte else "décollage", s.joueurs[k]["compte"] / 10]
	if c != _compte.text and c != "":
		Son.jouer("compte", -10, 950)
	_compte.text = c

func _doigt_pose() -> bool:
	## Redessiner un bouton pendant qu'on le touche ferait perdre le toucher.
	for boite in [_contenu, _ameliorations, _attente, _onglets]:
		for b in boite.get_children():
			if b is Button and b.is_pressed():
				return true
	return _flottant != null and _flottant.find_children("*", "Button", true, false).any(func(b): return b.is_pressed())

func _maj_age() -> void:
	## Le bouton d'âge montre en permanence où l'on en est et ce qui manque.
	var s := partie.sim
	var e: Dictionary = s.joueurs[partie.moi]
	var a: int = e["age"]
	var fini := not s.peut_evoluer(partie.moi)
	var apres := s.suivant(partie.moi)
	var prix: Dictionary = apres.get("cout", {})
	var pret: bool = not fini and e["evolution"] == 0 and s.peut_payer(partie.moi, prix)
	_age_titre.text = Donnees.ages[a]["nom"] if not s.colonie_en_cours(partie.moi) else Donnees.colonie[e["stade"]]["nom"]
	_age_barre.visible = e["evolution"] > 0
	_age_detail.visible = e["evolution"] == 0
	if e["evolution"] > 0:
		_age_titre.text = "Vers : %s (%d s)" % [apres["nom"], e["evolution"] / 10]
		_age_barre.max_value = apres["temps"]
		_age_barre.value = apres["temps"] - e["evolution"]
	var manques := []
	for i in 6:
		var r: String = Donnees.ressources["ordre"][i]
		var m: int = prix.get(r, 0) - e["stock"][i]
		if m > 0:
			manques.append([r, m])
	var sig := str(a, e.get("stade", -1), fini, pret, manques)
	if sig != _age_sig:
		_age_sig = sig
		for c in _age_detail.get_children():
			c.hide()
			c.queue_free()
		if fini:
			_age_detail.add_child(Style.etiquette("Détruis les foyers ennemis" if s.planete != "" and a < Simulation.DERNIER else ("Lance ta fusée pour aller plus loin" if s.apres else "Construis la fusée !") if a == 9 and s.debloque(partie.moi, "fusee") else "Ouvre la Porte galactique !" if a == Simulation.DERNIER else "Dernier âge de la mission", 16, Style.OCRE))
		elif pret:
			_age_detail.add_child(Style.etiquette("Touche pour évoluer !", 17, Style.OCRE))
		else:
			_age_detail.add_child(Style.etiquette("Manque", 15, Style.GRIS))
			for x in manques.slice(0, 3):
				_age_detail.add_child(Style.icone("i_" + x[0], 18))
				_age_detail.add_child(Style.etiquette(str(x[1]), 15, Style.CREME))
			if manques.size() > 3:
				_age_detail.add_child(Style.etiquette("+%d" % (manques.size() - 3), 15, Style.GRIS))
	# Il brille quand on peut évoluer
	_age.self_modulate = Color(1, 1, 1).lerp(Color(2.4, 1.9, 0.9), 0.5 + 0.5 * sin(Time.get_ticks_msec() / 220.0)) if pret else Color.WHITE

func _signer() -> String:
	## Le panneau n'est reconstruit que si ce qu'il montre a changé.
	var s := partie.sim
	var j := partie.moi
	var r := [tir, _etat_tir(), visee, partie.choix_militaires().map(func(i): return s.ents[i].consigne).hash(), par, partie.batiments_choisis().map(func(i): return s.ents[i].file.size()), cat_batir, cat_former, geste, debarquement, s.joueurs[j]["techs"].size(), onglet, s.joueurs[j]["age"], s.joueurs[j]["evolution"] > 0, ralliement, partie.monde.selection.map(func(i): return s.ents[i].arret if s.ents.has(i) else false)]
	if onglet == "batir":
		r.append(Donnees.batiments.keys().filter(_au_maximum))
	var types := {}
	for i in partie.monde.selection:
		var e: Entite = s.ents[i]
		types[e.type] = types.get(e.type, 0) + 1
		if e.genre != Entite.UNITE:
			if e.genre == Entite.BATIMENT and e.joueur == j:
				r.append(s.abrites(e))
			r.append([e.file.duplicate(), e.fini, s.techs_de(j, e.type) if e.joueur == j else [], s.batiments[j].filter(func(b): return b.type == e.type).map(func(b): return b.etudes.duplicate()) if e.joueur == j else [], e.file_t / 5, e.pv < e.pv_max, e.quantite / (1000 if e.genre == Entite.GISEMENT else 25000)])
		elif partie.monde.selection.size() == 1:
			r.append([e.pv / 100, e.charge / 1000])
		if e.genre == Entite.UNITE and s.soute(e) > 0:
			r.append([debarquement, s.abrites(e)])
	r.append(types)
	if not partie.choix_militaires().is_empty():
		for l in ARMEE:
			r.append(s.nombre(j, l))
		for i in partie.choix_militaires():
			if Donnees.unites[s.ents[i].type].has("pouvoir"):
				r.append([s.ents[i].mode, maxi(0, s.ents[i].pret - s.tour) / 10])
	if onglet == "former":
		r.append(s.en_file(j))
		for x in ["camp", "atelier", "eglise", "chateau", "port", "aerodrome", "serveur"]:
			r.append(s.nombre(j, x, true))
	r.append(s.joueurs[j]["attente"].duplicate())
	if onglet == "echange":
		r.append(s.joueurs[j]["stock"].map(func(x): return x / 100))
	return str(r)

func _suivre_objectif() -> void:
	var s := partie.sim
	var j := partie.moi
	var a: int = s.joueurs[j]["age"]
	var m_pierre: bool = s.par_metier(j)[2] > 0
	var faits := [s.nombre(j, "villageois") >= 8, m_pierre, s.nombre(j, "hutte", true) > 0, s.nombre(j, "camp", true) > 0,
		partie.guerriers().size() >= 5, a > 0, a > 1, s.nombre(j, "atelier", true) > 0, s.nombre(j, "marche", true) > 0, false]
	if a > 0:
		for i in 5:
			faits[i] = true
	while _etape < faits.size() - 1 and faits[_etape]:
		_etape += 1
	_objectif.visible = _flottant == null and didacticiel == null
	if not s.mission.is_empty():
		var m := Mission.fiche(s)
		var l := []
		for i in m["objectifs"].size():
			var o: Dictionary = m["objectifs"][i]
			var x := Mission.avancement(s, o)
			var detail := ""
			if o["type"] == "survivre":
				detail = "  %d:%02d" % [(x[1] - x[0]) / 60, (x[1] - x[0]) % 60]
			elif o["type"] == "extraire":
				if not Mission.actif(s, i):
					continue
				if o.has("delai"):
					var reste: int = maxi(0, s.mission.get("delai", 0) - s.tour) / 10
					detail = "  %d:%02d" % [reste / 60, reste % 60]
			elif o["type"] == "copier" and not s.mission["faits"][i]:
				var etat := Mission.etat_copie(s, o)
				detail = "  %d/%d s" % x if x[0] > 0 or etat != "absente" else ""
				detail += {"ennemis": "  ennemis trop près !", "absente": "  %s doit rester tout près" % m["vip"]["nom"].get_slice(",", 0).split(" ")[-1] if x[0] > 0 else "", "": "  copie en cours…"}[etat]
			elif x[1] > 1 and not s.mission["faits"][i]:
				detail = "  %d/%d" % x
			l.append(("✔  " if s.mission["faits"][i] else "•  ") + o["texte"] + detail)
		for x in m.get("echecs", []):
			if x["type"] == "temps":
				var r: int = maxi(0, int(x["n"]) - s.tour / 10)
				l.append("•  Temps restant  %d:%02d" % [r / 60, r % 60])
		_objectif.text = "\n".join(l)
		_bonus.visible = _objectif.visible and s.mission["id"] >= 0
		_bonus.position = _objectif.position + Vector2(0, _objectif.get_minimum_size().y + 2)
		_compte.position.y = _objectif.position.y + _objectif.size.y + 6 + (_bonus.size.y if _bonus.visible else 0.0)
		if _bonus.visible:
			_suivre_bonus(s, m)
		return
	if s.planete != "":
		var mo := Conquete.fiche(s.planete)
		_objectif.text = "Détruis tous les foyers adverses pour prendre ce monde" if partie.depuis_galaxie else "%s : fais grandir ta colonie, puis détruis les foyers de la Cendre\n%s" % [mo["nom"], mo["regle"]]
		_compte.position.y = _objectif.position.y + 60
		return
	_objectif.text = "Objectif : " + ETAPES[_etape]

func _suivre_bonus(s: Simulation, m: Dictionary) -> void:
	## Une étoile par objectif facultatif : vide, dorée au bord quand il est en bonne voie, pleine quand il est acquis.
	var acquis: bool = s.mission["bonus"]
	var x := Mission.avancement(s, m["bonus"])
	var voie: bool = x[0] >= x[1]
	_bonus_l[0][0].regler(2 if acquis else (1 if voie else 0))
	_bonus_l[0][1].text = m["bonus"]["texte"] + ("" if acquis or x[1] <= 1 else "  %d/%d" % x)
	_bonus_l[0][1].add_theme_color_override("font_color", Style.OCRE if acquis or voie else Style.CREME)
	var r: int = int(m["temps_or"]) - s.tour / 10
	_bonus_l[1][0].regler(1 if r >= 0 else -1)
	_bonus_l[1][1].text = "Finir vite  %d:%02d" % [r / 60, r % 60] if r >= 0 else "Trop tard pour l'étoile du temps"
	_bonus_l[1][1].add_theme_color_override("font_color", Style.GRIS if r < 0 else (Style.ROUGE if r < 30 else Style.CREME))

func fete_bonus(texte: String) -> void:
	## Objectif facultatif accompli : une étoile éclate au milieu de l'écran, puis file rejoindre la liste.
	if is_instance_valid(_fete):
		_fete.queue_free()
	_fete = Control.new()
	_fete.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_fete)
	var c := Vector2(size.x / 2, size.y * 0.42)
	_fete.position = c
	var et := Etoile.new()
	et.rayons = true
	et.size = Vector2(130, 130)
	et.pivot_offset = et.size / 2
	et.position = Vector2(-65, -105)
	et.regler(2)
	_fete.add_child(et)
	var v := VBoxContainer.new()
	v.mouse_filter = MOUSE_FILTER_IGNORE
	_fete.add_child(v)
	for x in [["Objectif bonus accompli !", 34, Style.OCRE], [texte, 23, Style.CREME]]:
		var l := Style.etiquette(x[0], x[1], x[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_ombre(l)
		v.add_child(l)
	v.reset_size()
	v.position = Vector2(-v.get_combined_minimum_size().x / 2, 34)
	et.scale = Vector2.ZERO
	v.modulate.a = 0.0
	Son.jouer("tresor", -2)
	Son.vibrer(60)
	var t := _fete.create_tween()
	t.tween_property(et, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(v, "modulate:a", 1.0, 0.4)
	t.tween_interval(2.4)
	t.tween_property(v, "modulate:a", 0.0, 0.3)
	t.parallel().tween_property(et, "global_position", _bonus.global_position - Vector2(52, 52), 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(et, "scale", Vector2.ONE * 0.2, 0.6)
	t.tween_callback(_fete.queue_free)

class Etoile extends Control:
	## Étoile dessinée. -1 : manquée, 0 : à faire, 1 : en bonne voie, 2 : gagnée.
	var etat := 0
	var rayons := false
	var _t := 0.0

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func regler(e: int) -> void:
		if e != etat:
			etat = e
			_t = 0.0
			queue_redraw()

	func _process(dt: float) -> void:
		if rayons or _t < 0.8:
			_t += dt
			queue_redraw()

	func _draw() -> void:
		var c := size / 2
		var r := minf(size.x, size.y) * 0.44
		if etat == 2 and not rayons:
			r *= 1.0 + 0.5 * maxf(0.0, 1.0 - _t / 0.8)
		if rayons:
			for i in 12:
				var a := i * TAU / 12 + _t * 0.5
				draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.07) * r * 2.1, c + Vector2.from_angle(a + 0.07) * r * 2.1]), Color(1, 0.85, 0.35, 0.22))
		var p := PackedVector2Array()
		for i in 10:
			p.append(c + Vector2.from_angle(i * TAU / 10 - PI / 2) * r * (1.0 if i % 2 == 0 else 0.46))
		draw_colored_polygon(p, [Color(0.35, 0.37, 0.4, 0.7), Color(0, 0, 0, 0.35), Color(Style.OCRE, 0.28), Style.OCRE][etat + 1])
		p.append(p[0])
		draw_polyline(p, [Color(0.5, 0.52, 0.55), Style.CREME, Style.OCRE, Color("fff0b8")][etat + 1], maxf(1.6, r * 0.09), true)

func rafraichir() -> void:
	if not is_inside_tree():
		return
	_etudes.clear()
	_ameliorations.hide()
	for boite in [_contenu, _ameliorations, _onglets]:
		for c in boite.get_children():
			c.hide()
			c.queue_free()
	_payants.clear()
	if _flottant:
		_flottant.hide()
		_flottant.queue_free()
		_flottant = null
	var s := partie.sim
	var sel: Array = partie.monde.selection.filter(func(i): return s.ents.has(i))
	if partie.tracer_mur:
		_panneau_mur()
	elif not partie.monde.fantome.is_empty():
		_panneau_placement()
	elif not sel.is_empty():
		_panneau_selection(sel)
	else:
		match onglet:
			"batir": _panneau_batir()
			"former": _panneau_former()
			_: _panneau_principal()
	match onglet:
		"evoluer": _panneau_evoluer()
		"repartition": _panneau_repartition()
		"echange": _panneau_echange()
		"ordres":
			if not partie.choix_militaires().is_empty():
				_panneau_consignes()
	_maj_attente()
	_signature = _signer()
	_caler_bas.call_deferred()

func _caler_bas() -> void:
	# Le texte replié change de hauteur une image plus tard : on recale deux fois
	for i in 2:
		_bas.reset_size()
		# Un bâtiment qui propose beaucoup de choix : le panneau se resserre à côté de la mini-carte
		var place := size.x - _bas.position.x - Style.marges().z - 244
		_bas.scale = Vector2.ONE * clampf(place / maxf(1.0, _bas.size.x), 0.72, 1.0)
		_bas.position.y = size.y - Style.marges().w - _bas.size.y * _bas.scale.y
		_onglets.position = Vector2(_bas.position.x, _bas.position.y - 62)
		_attente.position = Vector2(_bas.position.x + 4, _bas.position.y - (76 if _onglets.get_child_count() == 0 or onglet == "" else 138))
		await get_tree().process_frame
		if not is_inside_tree():
			return

func _etat_tir() -> Array:
	## Le compte à rebours du bâtiment choisi, pour rafraîchir sa tuile chaque seconde.
	var b := partie.batiments_choisis()
	if b.size() != 1:
		return []
	var e: Entite = partie.sim.ents[b[0]]
	return [ceili(e.recharge / 10.0) if e.type in ["silo", "serveur", "dome"] else 0, e.charges, e.a_charger, e.brouille > partie.sim.tour, ceili(maxi(0, e.panne - partie.sim.tour) / 10.0)]

func _tuile(nom: String, img: Control, action: Callable, l := 118) -> Button:
	var b := Style.bouton("", action, Vector2(l, 116))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 6)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	img.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(img)
	var t := Style.etiquette(nom, 15)
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.custom_minimum_size.x = l - 12
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	b.add_child(v)
	_contenu.add_child(b)
	return b

func _cout_serre(c: Dictionary) -> Control:
	## Dans une tuile : deux ressources par ligne au plus.
	if c.size() <= 2:
		return _cout(c, 13)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -5)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	var cles := c.keys()
	var par := 2 if c.size() < 5 else 3
	for i in range(0, cles.size(), par):
		var d := {}
		for k in cles.slice(i, i + par):
			d[k] = c[k]
		v.add_child(_cout(d, 12 if par == 2 else 9))
	return v

func _cout(c: Dictionary, taille := 18) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 1)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	for r in Donnees.ressources["ordre"]:
		if c.has(r):
			h.add_child(Style.icone("i_" + r, taille + 2))
			h.add_child(Style.etiquette(str(c[r]), taille, Style.GRIS))
	return h

func _tuile_payante(type: String, action: Callable, condition := func(): return true, attendre := false) -> void:
	var s := partie.sim
	var c := s.cout(partie.moi, type)
	var d: Dictionary = s.stats[partie.moi][type]
	var b := _tuile(d["nom"], Style.portrait(type, 58 if c.size() <= 2 else 48, partie.monde.couleur(partie.moi), s.joueurs[partie.moi]["age"]), action, 116)
	b.get_child(0).add_child(_cout_serre(c))
	_payants.append([b, c, condition, b.get_child(0), attendre])
	_expliquer(b, c, condition, d["nom"], func(): return Style.portrait(type, 60, partie.monde.couleur(partie.moi), s.joueurs[partie.moi]["age"]), func(): return _pourquoi_pas(type))

func _retour() -> void:
	var b := Style.bouton("", func():
		onglet = ""
		ralliement = false
		debarquement = false
		geste = ""
		visee = ""
		tir = 0
		partie.selectionner([]), Vector2(70, 112))
	b.icon = Style.image("i_fermer")
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_contenu.add_child(b)

func _panneau_principal() -> void:
	_tuile("Construire", Style.icone("i_batir", 60), func(): _basculer("batir"))
	_tuile("Former", Style.icone("i_ouvrier", 60), func(): _basculer("former"))
	_tuile("Toute l'armée", Style.icone("i_armee", 60), func():
		var g := partie.guerriers()
		if g.is_empty():
			message("Aucun guerrier : construis un camp de guerre")
		partie.selectionner(g))
	_tuile("À l'écran", Style.icone("i_groupe", 60), func():
		var g := partie.guerriers().filter(func(i): return partie.monde.ecran.has_point(partie.monde.pos(partie.sim.ents[i])))
		if g.is_empty():
			message("Aucun guerrier à l'écran")
		partie.selectionner(g))

func _categories(noms: Array, choisie: int, choisir: Callable, ouvertes := []) -> void:
	for i in noms.size():
		var b := Style.bouton(noms[i], func():
			choisir.call(i)
			rafraichir(), Vector2(158, 56))
		b.add_theme_font_size_override("font_size", 19)
		b.visible = ouvertes.is_empty() or ouvertes[i]
		if i == choisie:
			for e in ["normal", "hover"]:
				b.add_theme_stylebox_override(e, Style.boite(Style.CHOISI, Style.OCRE, 2))
		_onglets.add_child(b)

func _liste_ameliorations(e: Entite, bats: Array) -> void:
	## Les recherches du bâtiment choisi, directement au-dessus de ses autres actions.
	var s := partie.sim
	var j := partie.moi
	var pareils: Array = s.batiments[j].filter(func(b): return b.type == e.type and b.fini)
	for b in pareils:
		for x in b.etudes:
			var c := _carte_amelioration(x, func(): partie.ordre({"t": "annuler_etude", "tech": x, "batiment": b.id}))
			c[0].add_theme_stylebox_override("normal", Style.boite(Style.CHOISI, Style.OCRE, 2))
			c[1].add_child(Style.etiquette("Toucher pour annuler", 13, Style.GRIS))
			var reste := Style.etiquette("", 15, Style.OCRE)
			c[1].add_child(reste)
			var barre := ColorRect.new()
			barre.color = Style.OCRE
			barre.mouse_filter = MOUSE_FILTER_IGNORE
			barre.position = Vector2(8, 85)
			barre.size = Vector2(0, 4)
			c[0].add_child(barre)
			_etudes.append([b, x, reste, barre])
	# La recherche part dans le bâtiment choisi le moins occupé
	var lieu := e
	for i in bats:
		if s.ents[i].etudes.size() < lieu.etudes.size():
			lieu = s.ents[i]
	for x in s.techs_de(j, e.type):
		var d: Dictionary = Donnees.technologies[x]
		var prix := s.prix(j, "@" + x)
		var c := _carte_amelioration(x, func(): partie.ordre({"t": "rechercher", "tech": x, "batiment": lieu.id}))
		var q := Style.etiquette(Donnees.texte_tech(x, s.joueurs[j]["age"]), 13, Style.GRIS)
		q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		q.add_theme_constant_override("line_spacing", -4)
		c[1].add_child(q)
		var bas := _cout(prix, 14)
		bas.alignment = BoxContainer.ALIGNMENT_BEGIN
		bas.add_child(Style.etiquette("  " + _duree(s.duree(j, "@" + x)), 14, Style.OCRE))
		c[1].add_child(bas)
		var libre := func(): return lieu.etudes.size() < Simulation.FILE_MAX
		_payants.append([c[0], prix, libre, c[0].get_child(0)])
		_expliquer(c[0], prix, libre, Donnees.nom_tech(x, s.joueurs[j]["age"]), func(): return Style.icone(d["icone"], 56), func(): return "File de recherche pleine : %d au plus" % Simulation.FILE_MAX)
	var nb := _ameliorations.get_children().filter(func(c): return c.visible).size()
	_ameliorations.columns = 4 if nb <= 8 else 5
	_ameliorations.visible = nb > 0
	_suivre_etudes()

static func _duree(t: int) -> String:
	var s := ceili(t / 10.0)
	return "%d s" % s if s < 60 else "%d min %02d" % [s / 60, s % 60]

func _carte_amelioration(x: String, action: Callable) -> Array:
	var d: Dictionary = Donnees.technologies[x]
	var b := Style.bouton("", action, Vector2(284, 92))
	var w := HBoxContainer.new()
	w.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 6)
	w.add_theme_constant_override("separation", 8)
	w.mouse_filter = MOUSE_FILTER_IGNORE
	w.add_child(Style.icone(d["icone"], 42))
	var t := VBoxContainer.new()
	t.add_theme_constant_override("separation", -4)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	t.mouse_filter = MOUSE_FILTER_IGNORE
	t.add_child(Style.etiquette(Donnees.nom_tech(x, partie.sim.joueurs[partie.moi]["age"]), 17, Style.CREME))
	w.add_child(t)
	b.add_child(w)
	_ameliorations.add_child(b)
	return [b, t]

func _suivre_etudes() -> void:
	## Fait avancer les barres sans reconstruire le panneau.
	for x in _etudes:
		if is_instance_valid(x[2]):
			var b: Entite = x[0]
			var total := partie.sim.duree(partie.moi, "@" + x[1])
			var en_cours: bool = not b.etudes.is_empty() and b.etudes[0] == x[1]
			x[2].text = "Encore " + _duree(maxi(0, total - b.etude_t)) if en_cours else "À suivre (%s)" % _duree(total)
			x[3].size.x = 268.0 * b.etude_t / total if en_cours else 0.0

func _au_maximum(t: String) -> bool:
	return partie.sim.nombre(partie.moi, t) >= partie.sim.limite(partie.moi, t)

static func categorie(t: String) -> int:
	for i in A_BATIR.size():
		if t in A_BATIR[i][1]:
			return i
	return 0

func _panneau_batir() -> void:
	_retour()
	# Tout sur une ligne aux premiers âges, puis par catégories quand la liste s'allonge
	var pleins := []
	var groupes := A_BATIR.map(func(x): return x[1].filter(func(t): return partie.sim.debloque(partie.moi, t) and (not t in ["pont", "plateforme"] or partie.sim.port_possible())))
	var tout := []
	for g in groupes:
		pleins.append_array(g.filter(_au_maximum))
	groupes = groupes.map(func(g): return g.filter(func(t): return not _au_maximum(t)))
	groupes.append(pleins)
	for g in groupes:
		tout.append_array(g)
	if tout.size() > EN_VRAC:
		if groupes[cat_batir].is_empty():  # le dernier de l'onglet vient d'atteindre sa limite
			for i in range(groupes.size() - 1, -1, -1):
				cat_batir = i if not groupes[i].is_empty() else cat_batir
		_categories(A_BATIR.map(func(x): return x[0]) + ["Au maximum"], cat_batir, func(i): cat_batir = i, groupes.map(func(g): return not g.is_empty()))
		tout = groupes[cat_batir]
	for t in tout:
		var lim := partie.sim.limite(partie.moi, t)
		_tuile_payante(t, func(): partie.commencer_placement(t), func(): return partie.sim.nombre(partie.moi, t) < partie.sim.limite(partie.moi, t))
		if Monde.fiches().has("r_" + t):
			var ec := TextureRect.new()  # le même écusson que sur la carte
			ec.texture = Style.image("r_" + t)
			ec.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ec.mouse_filter = MOUSE_FILTER_IGNORE
			_contenu.get_child(-1).add_child(ec)
			ec.position = Vector2(84, 3)
			ec.size = Vector2(29, 29)
		if lim < 999:  # combien il en reste à bâtir
			var nb := partie.sim.nombre(partie.moi, t)
			var q := Style.etiquette("%d/%d" % [nb, lim], 15, Style.ROUGE if nb >= lim else Style.GRIS)
			_ombre(q)
			_contenu.get_child(-1).add_child(q)
			q.position = Vector2(8, 4)
	if partie.sim.peut_reparer(partie.moi):
		var abimes: int = partie.sim.batiments[partie.moi].filter(func(b): return b.fini and b.pv < b.pv_max).size()
		if abimes > 0:
			_tuile("Tout réparer (%d)" % abimes, Style.icone("i_batir", 52), func():
				partie.ordre({"t": "tout_reparer"})
				Son.villageois(randi(), "batir"), 116)

func _reste_a_former(t: String) -> bool:
	var s := partie.sim
	return not t in Simulation.COMPTEES or s.nombre(partie.moi, t) + s.commandes_de(partie.moi, t) < s.limite(partie.moi, t)

func _panneau_former() -> void:
	_retour()
	var s := partie.sim
	var camp := s.nombre(partie.moi, "camp", true) > 0
	var atelier := s.nombre(partie.moi, "atelier", true) > 0
	var forme := func(t: String) -> bool: return t == "villageois" or s.batiments[partie.moi].any(func(b): return b.fini and t in s.stats[partie.moi][b.type].get("forme", []))
	var groupes := A_FORMER.map(func(x): return x[1].filter(func(t): return s.debloque(partie.moi, t)))
	# Mer et ciel n'apparaissent qu'avec un port ou un aérodrome
	for g in [2, 3]:
		if not groupes[g].any(forme):
			groupes[g] = []
	var tout := []
	for g in groupes:
		tout.append_array(g)
	if tout.size() > EN_VRAC:
		if groupes[cat_former].is_empty():
			cat_former = 0
		_categories(A_FORMER.map(func(x): return x[0]), cat_former, func(i): cat_former = i, groupes.map(func(g): return not g.is_empty()))
		tout = groupes[cat_former]
	for t in tout:
		_tuile_payante(t, func(): _commander(t), func(): return forme.call(t) and not s.champion_pris(partie.moi, t) and _reste_a_former(t), true)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.custom_minimum_size.x = 190
	v.add_child(Style.etiquette("En formation : %d" % s.en_file(partie.moi), 18))
	var aide := "Sans ressources, l'unité\nattend son tour"
	if not camp:
		aide = "Construis un camp\npour les fantassins"
	elif s.debloque(partie.moi, "atelier") and not atelier:
		aide = "Construis un atelier\npour les montés"
	v.add_child(Style.etiquette(aide, 15, Style.GRIS))
	if _contenu.get_child_count() < 9:
		_contenu.add_child(v)
	else:
		v.queue_free()
		if s.en_file(partie.moi) == 0 and not (camp and atelier):
			message(aide.replace("\n", " "))

func _commander(type: String, batiments := [], nombre := 1) -> void:
	var s := partie.sim
	var pauvre := not s.peut_payer(partie.moi, s.cout(partie.moi, type))
	if pauvre and s.joueurs[partie.moi]["attente"].size() >= Simulation.ATTENTE_MAX:
		avis(type, s.manque(partie.moi, type), "File d'attente pleine : pas commandé", Style.ROUGE)
		return
	partie.ordre({"t": "former", "type": type, "batiments": batiments, "nombre": nombre, "attendre": true})

func _maj_attente() -> void:
	## Bandeau des unités en attente de ressources ; en toucher une l'annule.
	for c in _attente.get_children():
		c.hide()
		c.queue_free()
	var l: Array = partie.sim.joueurs[partie.moi]["attente"]
	_attente.visible = not l.is_empty()
	if l.is_empty():
		return
	var titre := Style.etiquette("En attente\n(toucher\n= annuler)", 14, Style.GRIS)
	_ombre(titre)
	_attente.add_child(titre)
	# Une case par type, avec le nombre : la liste peut compter jusqu'à quarante unités
	var types := []
	for x in l:
		if not x[0] in types:
			types.append(x[0])
	for t in types:
		var rangs := range(l.size()).filter(func(k): return l[k][0] == t)
		var b := Style.bouton("", func(): partie.ordre({"t": "annuler_attente", "i": rangs[-1]}), Vector2(66, 66))
		var p := Style.portrait(t, 50, partie.monde.couleur(partie.moi), partie.sim.joueurs[partie.moi]["age"])
		p.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 5)
		b.add_child(p)
		var n := Style.etiquette("x%d" % rangs.size(), 19, Style.OCRE, Style.titre)
		_ombre(n)
		n.position = Vector2(34, 38)
		b.add_child(n)
		_attente.add_child(b)

func _flotter(titre: String) -> VBoxContainer:
	var m := Style.marges()
	_flottant = PanelContainer.new()
	_flottant.add_theme_stylebox_override("panel", Style.boite(Style.PANNEAU, Style.BORD, 1, 20, 14))
	add_child(_flottant)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_flottant.add_child(v)
	v.add_child(Style.etiquette(titre, 25, Style.OCRE, Style.titre))
	_flottant.position = Vector2(m.x, m.y + 70)
	return v

func _panneau_consignes() -> void:
	var v := _flotter("Consignes pour %d unités" % partie.choix_militaires().size())
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	for x in CONSIGNES:
		var b := Style.bouton("", func():
			onglet = ""
			if x[0] in ["tenir", "libre"]:
				partie.consigne(x[0])
			else:
				visee = x[0]
				message({"patrouille": "Touche l'autre bout de la ronde", "proteger": "Touche le villageois, l'unité ou le bâtiment à protéger", "zone": "Touche le centre de la zone à garder"}[x[0]])
			rafraichir(), Vector2(440, 84))
		var w := HBoxContainer.new()
		w.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 10)
		w.add_theme_constant_override("separation", 12)
		w.mouse_filter = MOUSE_FILTER_IGNORE
		w.add_child(Style.icone(x[3], 46))
		var t := VBoxContainer.new()
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		t.add_theme_constant_override("separation", -2)
		t.mouse_filter = MOUSE_FILTER_IGNORE
		t.add_child(Style.etiquette(x[1], 20))
		t.add_child(Style.etiquette(x[2], 15, Style.GRIS))
		w.add_child(t)
		b.add_child(w)
		g.add_child(b)
	v.add_child(Style.bouton("Fermer", func(): _basculer("ordres"), Vector2(160, 54)))
	_centrer_flottant.call_deferred()

func _panneau_evoluer() -> void:
	var s := partie.sim
	var e: Dictionary = s.joueurs[partie.moi]
	if not s.peut_evoluer(partie.moi):
		var w := _flotter(Donnees.ages[e["age"]]["nom"])
		w.add_child(Style.etiquette(("Construis une fusée et protège-la : quand elle s'envole, les âges suivants s'ouvrent." if s.apres else "C'est le dernier âge. Construis la fusée pour gagner !") if e["age"] == 9 and s.debloque(partie.moi, "fusee") else "Le bout du voyage. Construis la Porte galactique pour gagner !" if e["age"] == Simulation.DERNIER else "C'est le dernier âge ici : détruis les foyers adverses." if s.planete != "" else "Cette mission se joue sans aller plus loin.", 20))
		return
	var a := s.suivant(partie.moi)
	var colonie := s.colonie_en_cours(partie.moi)
	var v := _flotter(a["nom"])
	if e["evolution"] > 0:
		v.add_child(Style.etiquette("Transition en cours, encore un peu de patience.", 20))
	else:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 5)
		v.add_child(h)
		for i in 6:
			var r: String = Donnees.ressources["ordre"][i]
			if a["cout"].has(r):
				h.add_child(Style.icone("i_" + r, 30))
				var l := Style.etiquette("%d/%d  " % [e["stock"][i], a["cout"][r]], 20)
				h.add_child(l)
				_suivre_cout(l, i, a["cout"][r])
		if not colonie:
			var cle: int = Donnees.ressources["vedette"][e["age"] + 1]
			h.add_child(Style.etiquette("   Ressource clé de cet âge :", 18, Style.GRIS))
			h.add_child(Style.icone("i_" + Donnees.ressources["ordre"][cle], 30))
			h.add_child(Style.etiquette(Donnees.ressources["noms"][cle], 20, Style.OCRE))
		v.add_child(Style.etiquette("Choisis ta voie, c'est définitif :", 18, Style.GRIS))
		var hv := HBoxContainer.new()
		hv.add_theme_constant_override("separation", 10)
		v.add_child(hv)
		for id in a["voies"]:
			var d: Dictionary = a["voies"][id]
			var b := Style.bouton("", func():
				partie.ordre({"t": "evoluer", "voie": id})
				onglet = ""
				rafraichir(), Vector2(350, 104))
			var w := VBoxContainer.new()
			w.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 10)
			w.alignment = BoxContainer.ALIGNMENT_CENTER
			w.mouse_filter = MOUSE_FILTER_IGNORE
			w.add_child(Style.etiquette(d["nom"], 21, Style.CREME, Style.titre))
			var t := Style.etiquette(d["texte"], 17, Style.GRIS)
			t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			w.add_child(t)
			b.add_child(w)
			hv.add_child(b)
			_payants.append([b, a["cout"], func(): return true, w])
			_expliquer(b, a["cout"], func(): return true, d["nom"], func(): return Style.icone("i_evoluer", 56), func(): return "")
	if colonie:
		# Ce que la colonie saura bâtir : les nouveautés du stade suivant
		var ouverts := []
		var jusque: int = mini(a["age"], e["age"])
		for t in Donnees.batiments.keys() + LIGNES + CHAMPIONS:
			var quand: int = s.stats[partie.moi][t].get("age", 0) if not Donnees.unites.get(t, {}).has("stade") else (Donnees.colonie[Donnees.unites[t]["stade"]]["age"] if s.stats[partie.moi][t]["age"] <= e["age"] else 999)
			if quand > s.age_vecu(partie.moi) and quand <= jusque and t != "fusee" and (s.port_possible() or not (t in ["port", "plateforme", "pont"] or (Donnees.unites.has(t) and Simulation.milieu(t) == 1))):
				ouverts.append(t)
		v.add_child(Style.etiquette("Ta colonie saura faire", 18, Style.OCRE))
		var gr := GridContainer.new()
		gr.columns = 9
		for t in ouverts:
			gr.add_child(_vignette_age(Style.portrait(t, 52, partie.monde.couleur(partie.moi), e["age"]), s.stats[partie.moi][t]["nom"]))
		v.add_child(gr)
		_centrer_flottant.call_deferred()
		return
	# Ce que l'âge apporte : d'abord les nouveautés, nommées, puis ce qui se modernise
	var suivant := Donnees.calculer(e["civ"], [], e["age"] + 1)
	var neufs := []
	var evolues := []
	var partis := []  # remplacées par les nouvelles
	for t in Donnees.batiments.keys() + LIGNES + CHAMPIONS:
		if Donnees.unites.has(t) and Donnees.unites[t].get("retire", 99) <= e["age"] + 1:
			if Donnees.unites[t]["retire"] == e["age"] + 1:
				partis.append(t)
			continue
		if t in evolues or t in neufs or suivant[t].get("age", 0) > e["age"] + 1 or (Donnees.unites.has(t) and Simulation.milieu(t) == 1 and not s.port_possible()) or (t == "port" and not s.port_possible()) or (t == "fusee" and s.planete != ""):
			continue
		if suivant[t].get("age", 0) == e["age"] + 1:
			neufs.append(t)
		elif Donnees.unites.has(t) and suivant[t]["nom"] != s.stats[partie.moi][t]["nom"]:
			evolues.append(t)
	var res := []
	for i in 6:
		if Donnees.ressources["age"][i] == e["age"] + 1:
			res.append(i)
	if not s.port_possible():
		partis = partis.filter(func(t): return Simulation.milieu(t) != 1)
	for x in [["Nouveautés", neufs, true], ["Tes unités deviennent", evolues, false], ["Remplacées : tu gardes celles que tu as", partis, false]]:
		if x[1].is_empty() and not (x[2] and not res.is_empty()):
			continue
		v.add_child(Style.etiquette(x[0], 18, Style.OCRE if x[2] else Style.GRIS))
		var hn := HBoxContainer.new()
		hn.add_theme_constant_override("separation", 6)
		if x[2]:
			for i in res:
				hn.add_child(_vignette_age(Style.icone("i_" + Donnees.ressources["ordre"][i], 58), Donnees.ressources["noms"][i]))
		for t in x[1]:
			hn.add_child(_vignette_age(Style.portrait(t, 62 if x[2] else (50 if x[1] != partis else 38), partie.monde.couleur(partie.moi), e["age"] + 1), suivant[t]["nom"]))
		v.add_child(hn)
	_centrer_flottant.call_deferred()

func _vignette_age(image: Control, nom: String) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	image.size_flags_horizontal = SIZE_SHRINK_CENTER
	v.add_child(image)
	var l := Style.etiquette(nom, 13)
	l.custom_minimum_size.x = 98
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return v

func _centrer_flottant() -> void:
	if _flottant:
		_flottant.reset_size()
		_flottant.position.x = (size.x - _flottant.size.x) / 2

func _suivre_cout(l: Label, i: int, prix: int) -> void:
	var m := Timer.new()
	m.wait_time = 0.2
	m.autostart = true
	l.add_child(m)
	var f := func():
		var q: int = partie.sim.joueurs[partie.moi]["stock"][i]
		l.text = "%d/%d  " % [q, prix]
		l.add_theme_color_override("font_color", Style.VERT if q >= prix else Style.ROUGE)
	f.call()
	m.timeout.connect(f)

func _panneau_pont() -> void:
	var s := partie.sim
	var fin_ := Style.bouton("Terminé", partie.finir_mur, Vector2(120, 96))
	var oui := Style.bouton("", partie.valider_mur, Vector2(130, 96))
	_icone(oui, "i_valider")
	partie.juger_pont()
	oui.disabled = partie.monde.trace_ok == 0
	_contenu.add_child(fin_)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.custom_minimum_size.x = 400
	var palier: Dictionary = Ponts.paliers()[Ponts.palier(s.joueurs[partie.moi]["age"])]
	v.add_child(Style.etiquette("%s, %d cases au plus" % [palier["nom"], palier["long"]], 23, Style.OCRE, Style.titre))
	var motif: String = partie.pont.get("motif", "Touche l'eau entre deux îles que tu as visitées")
	if motif != "":
		v.add_child(Style.etiquette(motif, 17, Style.CREME if partie.pont.is_empty() else Style.ROUGE))
	else:
		var nb: int = partie.pont["manque"].size()
		var riche := partie.monde.trace_ok > 0
		v.add_child(Style.etiquette("%d case%s à bâtir%s" % [nb, "s" if nb > 1 else "", "" if riche else " : il manque des ressources"], 18, Style.CREME if riche else Style.ROUGE))
		var hc := _cout(partie.prix_pont(), 20)
		hc.alignment = BoxContainer.ALIGNMENT_BEGIN
		v.add_child(hc)
	_contenu.add_child(v)
	if Ponts.levis_ouvert(s, partie.moi):
		var b := _tuile("Pont-levis : " + ("oui" if partie.levis else "non"), Style.portrait("porte", 54, partie.monde.couleur(partie.moi), 3), func():
			partie.levis = not partie.levis
			rafraichir(), 136)
		if partie.levis:
			b.add_theme_stylebox_override("normal", Style.boite(Style.CHOISI, Style.OCRE, 2))
	_contenu.add_child(oui)

func _panneau_mur() -> void:
	if partie.tracer_pont:
		_panneau_pont()
		return
	var s := partie.sim
	var fin_ := Style.bouton("Terminé", partie.finir_mur, Vector2(130, 96))
	var oui := Style.bouton("", partie.valider_mur, Vector2(140, 96))
	_icone(oui, "i_valider")
	oui.disabled = partie.monde.trace_ok == 0 or partie.monde.trace.is_empty()
	_contenu.add_child(fin_)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.custom_minimum_size.x = 400
	v.add_child(Style.etiquette(s.stats[partie.moi][partie.tracer_type]["nom"], 25, Style.OCRE, Style.titre))
	var nb: int = partie.monde.trace.size()
	if nb == 0:
		v.add_child(Style.etiquette("Trace une ligne du doigt sur la carte" if partie.tracer_type == "mur" else "Trace la ligne du doigt : %d sur %d posés" % [s.nombre(partie.moi, partie.tracer_type), s.limite(partie.moi, partie.tracer_type)], 19))
	else:
		var c := {}
		for r in s.cout(partie.moi, partie.tracer_type):
			c[r] = s.cout(partie.moi, partie.tracer_type)[r] * partie.monde.trace_ok
		v.add_child(Style.etiquette(("%d pans" if partie.tracer_type == "mur" else "%d cases") % nb if partie.monde.trace_ok == nb else "%d cases, %d possibles" % [nb, partie.monde.trace_ok], 19, Style.CREME if partie.monde.trace_ok == nb else Style.ROUGE))
		var hc := _cout(c, 20)
		hc.alignment = BoxContainer.ALIGNMENT_BEGIN
		v.add_child(hc)
	_contenu.add_child(v)
	_contenu.add_child(oui)

func _panneau_placement() -> void:
	var f: Dictionary = partie.monde.fantome
	var d: Dictionary = partie.sim.stats[partie.moi][f["type"]]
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
	var v := _flotter("Priorités des villageois")
	v.add_theme_constant_override("separation", 4)
	var s := partie.sim
	var poids: Array = s._poids_ouverts(partie.moi)
	var somme := 0
	for p in poids:
		somme += p
	for i in 6:
		if not s.ressource_ouverte(partie.moi, i):
			continue
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		h.add_child(Style.icone("i_" + Donnees.ressources["ordre"][i], 42))
		var l := Style.etiquette(Donnees.ressources["noms"][i], 20)
		l.custom_minimum_size.x = 118
		h.add_child(l)
		h.add_child(Style.bouton("−", _poids.bind(i, -1), Vector2(76, 58)))
		var p := Style.etiquette("%d %%" % roundi(100.0 * poids[i] / somme), 21)
		p.custom_minimum_size.x = 70
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.add_child(p)
		h.add_child(Style.bouton("+", _poids.bind(i, 1), Vector2(76, 58)))
		v.add_child(h)
	var bateaux := s.nombre(partie.moi, "peche")
	if bateaux > 0:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		h.add_child(Style.icone("i_peche", 42))
		h.add_child(Style.etiquette("%d bateau%s de pêche, en plus des villageois" % [bateaux, "x" if bateaux > 1 else ""], 18, Color("8fc7e8")))
		v.add_child(h)
	var bas := HBoxContainer.new()
	bas.add_theme_constant_override("separation", 8)
	bas.add_child(Style.bouton("Fermer", func(): _basculer("repartition"), Vector2(160, 54)))
	if s.nombre(partie.moi, "marche", true) > 0:
		bas.add_child(Style.bouton("Échanger au marché", func(): _basculer("echange"), Vector2(240, 54)))
	v.add_child(bas)

var _donne := -1
func _panneau_echange() -> void:
	var v := _flotter("Marché : 100 contre %d" % (55 + partie.sim.stats[partie.moi]["special"]["echange"]))
	var s := partie.sim
	for sens in 2:
		v.add_child(Style.etiquette("Je donne 100 :" if sens == 0 else "Je reçois :", 18, Style.GRIS))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		v.add_child(h)
		for i in 6:
			if not s.ressource_ouverte(partie.moi, i):
				continue
			var b := Style.bouton("", func():
				if sens == 0:
					_donne = i
					rafraichir()
				else:
					partie.ordre({"t": "echanger", "de": _donne, "vers": i}), Vector2(84, 74))
			_icone(b, "i_" + Donnees.ressources["ordre"][i])
			if sens == 0:
				b.disabled = s.joueurs[partie.moi]["stock"][i] < 100
				if _donne == i:
					b.add_theme_stylebox_override("normal", Style.boite(Style.CHOISI, Style.OCRE, 2))
			else:
				b.disabled = _donne < 0 or _donne == i or s.joueurs[partie.moi]["stock"][_donne] < 100
			h.add_child(b)
	v.add_child(Style.bouton("Fermer", func(): _basculer("echange"), Vector2(160, 54)))

func _poids(i: int, d: int) -> void:
	var p: Array = partie.sim.joueurs[partie.moi]["poids"].duplicate()
	p[i] = clampi(p[i] + d, 0, 10)
	if p.max() == 0:
		return
	if partie.reseau == null:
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
	var serre: bool = e.genre == Entite.BATIMENT and e.joueur == partie.moi and e.fini and s.carac(e).get("forme", []).size() > 1
	if serre:
		v.custom_minimum_size.x = 200
	if not partie.choix_militaires().is_empty():
		_panneau_armee()
		return
	if sel.size() > 1 and partie.batiments_choisis().size() != sel.size():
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
		_contenu.add_child(Style.portrait(e.type, 96, partie.monde.couleur(e.joueur), (s.joueurs[e.joueur]["age"] if e.type != "pont" else int(Ponts.paliers()[e.palier]["age"])) if e.joueur >= 0 else 0, s.joueurs[e.joueur]["civ"] if e.joueur >= 0 else "") if e.genre != Entite.GISEMENT else Style.icone("i_" + ("pierre" if e.espece == "ruines" else fiche["donne"]), 80))
		v.add_child(Style.etiquette({"arbre": "Cristal", "baies": "Mousse nourricière"}.get(e.type, fiche["nom"]) if s.planete != "" else (_nom_gisement(e) if e.genre == Entite.GISEMENT else (Mission.fiche(s)["vip"]["nom"] if Mission.vip(s) == e and not s.mission.is_empty() else "Mammouth cloné" if e.type == "mammouth" and s.joueurs.any(func(x): return x["age"] == 9) else (fiche["nom"] if e.type != "pont" else ("Pont-levis" if Ponts.mobile(s, e) else Ponts.paliers()[e.palier]["nom"])))), 25, Style.OCRE if e.joueur < 0 or not s.ennemis(partie.moi, e.joueur) else Style.ROUGE, Style.titre))
		if e.genre == Entite.GISEMENT:
			v.add_child(Style.etiquette("Reste : %d" % (e.quantite / 1000), 20))
			if e.type == "nappe":
				v.add_child(Style.etiquette("Demande une plateforme en mer", 16, Style.GRIS))
			elif e.type == "matiere":
				v.add_child(Style.etiquette("Carburant des fusées. Écarte les veilleurs, puis envoie\ntrois colons ou rovers. Elle ne revient que si tu gagnes.", 16, Style.GRIS))
			elif e.type == "coffre":
				v.add_child(Style.etiquette("Envoie quelqu'un le ramasser", 16, Style.GRIS))
			elif e.type == "epave":
				v.add_child(Style.etiquette("La rouille la gagne !" if s.tour - e.avance > Simulation.FRAICHEUR else "À démonter par tes villageois", 16, Style.GRIS))
			elif e.type in ["debris", "flottant"]:
				v.add_child(Style.etiquette("Le bois pourrit !" if s.tour - e.avance > Simulation.FRAICHEUR else ("À ramasser par tes villageois" if e.type == "debris" else "À repêcher par tes bateaux de pêche"), 16, Style.GRIS))
			elif e.type == "gibier" and e.espece != "":
				var gatee: bool = s.tour - e.avance > Simulation.FRAICHEUR
				v.add_child(Style.etiquette("La viande se gâte !" if gatee else "Viande fraîche", 16, Style.ROUGE if gatee else Style.VERT))
		else:
			v.add_child(_fiche(e))
			if e.etat == Entite.RODE and e.joueur == partie.moi:
				v.add_child(Style.etiquette("Bloqué par un rempart, cherche une issue", 15, Style.ROUGE))
			if not e.fini:
				v.add_child(Style.etiquette("En construction", 18, Style.GRIS))
			elif not serre:
				var r := Style.etiquette(fiche["role"], 14, Style.GRIS)
				r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				v.add_child(r)
		_contenu.add_child(v)
	if (e.type == "mine" and Economie.accueille(s, partie.moi, e) and Economie.mineurs(s, e) < Economie.places(s, partie.moi)) or (e.genre == Entite.GISEMENT and not e.type in Economie.SANS_BRAS and s.ressource_ouverte(partie.moi, Simulation._metier_de(e))) or (e.type == "champ" and e.joueur == partie.moi and e.fini):
		_tuile("+1 villageois", Style.icone("i_ouvrier", 56), func(): partie.renforcer(e))
	if e.joueur != partie.moi:
		return
	if e.genre == Entite.UNITE:
		_tuile("Repli", Style.icone("i_repli", 56), _repli)
		if e.type == "villageois":
			_tuile("Construire", Style.icone("i_batir", 56), func():
				onglet = "batir"
				partie.selectionner([]))
			if partie.peut_embarquer(sel):
				_tuile("Embarquer", Style.icone("i_groupe", 54), func(): partie.embarquer(sel), 120)
		var rovers := sel.filter(func(i): return s.ents.has(i) and s.ents[i].type == "rover")
		if rovers.any(func(i): return s.abrites(s.ents[i]) < s.soute(s.ents[i])):
			_tuile("Charger", Style.icone("i_groupe", 54), func(): partie.charger(rovers), 110)
		if rovers.any(func(i): return s.abrites(s.ents[i]) > 0):
			_debarquer("Débarquer")
		return
	var bats := partie.batiments_choisis()
	if e.fini:
		var pareils := partie.tous_les(e.type)
		if s.carac(e).has("forme") and pareils.size() > 1:
			var tb := _tuile("Tous (%d)" % pareils.size() if bats.size() < pareils.size() else "%d choisis" % bats.size(), Style.portrait(e.type, 56, partie.monde.couleur(partie.moi), s.joueurs[partie.moi]["age"]), func(): partie.selectionner(pareils if bats.size() < pareils.size() else [e.id]), 116)
			if bats.size() > 1:
				tb.add_theme_stylebox_override("normal", Style.boite(Style.CHOISI, Style.OCRE, 2))
		if s.carac(e).has("forme"):
			_tuile("Par toucher", Style.etiquette("x%d" % par, 34, Style.OCRE, Style.titre), func():
				par = {1: 5, 5: 10, 10: 1}[par]
				rafraichir(), 104)
		for t in s.stats[partie.moi][e.type].get("forme", []):
			if s.debloque(partie.moi, t):
				_tuile_payante(t, func(): _commander(t, bats, par), func(): return not s.champion_pris(partie.moi, t) and _reste_a_former(t), true)
		if bats.size() > 1:
			var total := 0
			var pleine: Entite = e
			for i in bats:
				total += s.ents[i].file.size()
				if s.ents[i].file.size() > pleine.file.size():
					pleine = s.ents[i]
			if total > 0:
				_tuile("En file : %d" % total, Style.icone("i_fermer", 44), func(): partie.ordre({"t": "annuler", "batiment": pleine.id}), 126)
		elif not e.file.is_empty():
			var q: int = 100 * e.file_t / s.duree(partie.moi, e.file[0])
			var bloque: bool = q >= 100
			_tuile("Plus de place" if bloque else "%d %%  (%d)" % [q, e.file.size()], Style.icone("i_fermer", 44), func(): partie.ordre({"t": "annuler", "batiment": e.id}), 132)
		_liste_ameliorations(e, bats)
		if s.carac(e).has("pouvoir") and bats.size() < 2:
			var missile: bool = s.carac(e)["pouvoir"] == "missile"
			var plein: Dictionary = s.carac(e)["tir"]
			var prix: Dictionary = plein if e.charges == 0 else {}  # un missile chargé est déjà payé
			var tp := _tuile("Touche la cible" if tir == e.id and not iem else "En panne" if e.panne > s.tour else "Prêt dans %d s" % ceili(e.recharge / 10.0) if e.recharge > 0 and e.charges == 0 else "Lancer" if missile else "Pirater", Style.icone("i_missile" if missile else "i_pirater", 48), func():
				tir = 0 if tir == e.id and not iem else e.id
				iem = false
				message("Touche l'endroit à frapper, n'importe où sur la carte" if missile else "Touche le bâtiment ennemi à pirater")
				rafraichir(), 136)
			if e.charges == 0:
				tp.get_child(0).add_child(_cout_serre(prix))
			else:
				var pr := Style.etiquette("%d prêt%s" % [e.charges, "s" if e.charges > 1 else ""], 15, Style.VERT)
				pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				tp.get_child(0).add_child(pr)
			var pret := func(): return e.panne <= s.tour and (e.recharge == 0 if e.charges == 0 else e.brouille <= s.tour)
			_payants.append([tp, prix, pret, tp.get_child(0)])
			_expliquer(tp, prix, pret, "Missile" if missile else "Piratage", func(): return Style.icone("i_missile" if missile else "i_pirater", 56), func(): return "En panne : bâtiment piraté" if e.panne > s.tour else "Se recharge : prêt dans %d s" % ceili((e.recharge if e.charges == 0 else e.brouille - s.tour) / 10.0))
			if missile:
				var tc := _tuile("Charger", Style.icone("i_plus", 48), func(): partie.ordre({"t": "charger", "batiment": e.id}), 126)
				tc.get_child(0).add_child(_cout_serre(plein))
				var q := Style.etiquette("%d/%d" % [e.charges + e.a_charger, Simulation.SOUTE_SILO], 15, Style.GRIS)
				_ombre(q)
				tc.add_child(q)
				q.position = Vector2(8, 4)
				var libre := func(): return s.peut_charger(partie.moi, e)
				_payants.append([tc, plein, libre, tc.get_child(0)])
				_expliquer(tc, plein, libre, "Charger un missile", func(): return Style.icone("i_missile", 56), func(): return "En panne : bâtiment piraté" if e.panne > s.tour else "Silo plein : %d missiles, dont %d en préparation" % [Simulation.SOUTE_SILO, e.a_charger])
			else:
				var pi: Dictionary = s.carac(e)["iem"]
				var ti := _tuile("Touche la zone" if tir == e.id and iem else "Impulsion", Style.icone("r_iem", 48), func():
					tir = 0 if tir == e.id and iem else e.id
					iem = true
					message("Touche l'endroit à griller : drones, robots, chars, avions, navires et tourelles à %d cases" % (Simulation.RAYON_IEM / 1000))
					rafraichir(), 136)
				ti.get_child(0).add_child(_cout_serre(pi))
				_payants.append([ti, pi, pret, ti.get_child(0)])
				_expliquer(ti, pi, pret, "Impulsion IEM", func(): return Style.icone("r_iem", 56), func(): return "En panne : bâtiment piraté" if e.panne > s.tour else "Se recharge : prêt dans %d s" % ceili(e.recharge / 10.0))
				if tir == e.id and iem:
					ti.add_theme_stylebox_override("normal", Style.boite(Style.CHOISI, Style.ROUGE, 2))
			if tir == e.id and not iem:
				tp.add_theme_stylebox_override("normal", Style.boite(Style.CHOISI, Style.ROUGE, 2))
		if e.type == "pont":
			_actions_pont(e)
		if e.type in ["mine", "fonderie"]:
			_tuile(("Rouvrir" if e.arret else "Fermer") if e.type == "mine" else ("Allumer" if e.arret else "Éteindre"), Style.icone("i_ouvrier" if e.type == "mine" else "i_metal", 52), func(): partie.ordre({"t": "arreter", "cible": e.id}), 116)
		if e.type == "marche":
			_tuile("Échanger", Style.icone("i_echange", 52), func(): _basculer("echange"))
		if e.type in ["camp", "atelier", "chateau", "port", "eglise", "aerodrome", "serveur"]:
			_tuile("Touche la carte" if ralliement else "Ralliement", Style.icone("i_drapeau", 52), func():
				ralliement = true
				message("Touche l'endroit où envoyer les nouveaux guerriers")
				rafraichir(), 142)
		if e.pv < e.pv_max and e.type != "pont" and s.peut_reparer(partie.moi):
			_tuile("Réparer", Style.icone("i_batir", 52), func(): partie.ordre({"t": "batir", "cible": e.id}))
	if s.carac(e).has("abri") and s.abrites(e) > 0:
		_tuile("Sortir (%d/%d)" % [s.abrites(e), s.carac(e)["abri"]], Style.icone("i_ouvrier", 52), func(): partie.ordre({"t": "sortir", "cible": e.id}))
	if e.type != "foyer" and bats.size() < 2:
		_tuile("Détruire", Style.icone("i_supprimer", 52), func(): _confirmer("Détruire ce bâtiment ?" if e.type != "pont" else "Couper le pont ici ? Ceux qui passent à cet endroit tomberont.", "Détruire", func(): partie.ordre({"t": "detruire", "cible": e.id})))

func _actions_pont(e: Entite) -> void:
	var s := partie.sim
	var m := Ponts.mobile(s, e)
	if m and m.fini:
		var leve: bool = m.levis == Ponts.LEVE
		var b := _tuile("Baisser" if leve else "Lever", Style.portrait("pont", 60, Color.WHITE, s.joueurs[partie.moi]["age"]) if leve else Style.icone("i_repli", 52), func(): partie.ordre({"t": "lever", "cible": e.id}), 120)
		b.add_theme_stylebox_override("normal", Style.boite(Style.CHOISI, Style.OCRE, 2))
	var c := Ponts.prix_modernisation(s, e)
	if not c.is_empty():
		var t := _tuile(Ponts.paliers()[Ponts.palier(s.joueurs[partie.moi]["age"])]["nom"], Style.portrait("pont", 54, Color.WHITE, s.joueurs[partie.moi]["age"]), func():
			partie.ordre({"t": "moderniser", "cible": e.id}), 136)
		t.get_child(0).add_child(_cout_serre(c))
		var a_faire := func(): return not Ponts.prix_modernisation(s, e).is_empty()
		_payants.append([t, c, a_faire, t.get_child(0)])
		_expliquer(t, c, a_faire, "Moderniser le pont", func(): return Style.icone("i_batir", 56), func(): return "Ce pont est déjà à la page")
	var abimee: Entite = null
	for x in Ponts.tablier(s, e):
		if x.fini and x.pv < x.pv_max and (abimee == null or x.pv < abimee.pv):
			abimee = x
	if abimee and s.peut_reparer(partie.moi):
		_tuile("Réparer", Style.icone("i_batir", 52), func(): partie.ordre({"t": "batir", "cible": abimee.id}))

func _nom_gisement(e: Entite) -> String:
	var s := partie.sim
	var nom: String = Donnees.ressources["gisements"][e.type]["nom"]
	match e.type:
		"gibier": return "%s (carcasse)" % s.stats[0][e.espece]["nom"] if e.espece != "" else nom
		"epave": return "Épave (%s)" % s.stats[partie.moi][e.espece]["nom"].to_lower()
		"debris", "flottant": return "%s (%s)" % ["Débris" if e.type == "debris" else "Bois flottant", s.stats[partie.moi][e.espece]["nom"].to_lower()]
		"coffre": return "Ruines anciennes" if e.espece == "ruines" else nom
	return nom + (" (gisement riche)" if e.espece == "riche" else "")

func _fiche(e: Entite) -> Control:
	## Toutes les caractéristiques, bonus d'âge et de civilisation compris.
	var s := partie.sim
	var c := s.carac(e)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 16)
	g.add_theme_constant_override("v_separation", -3)
	var l := [["Vie", "%d / %d" % [ceili(e.pv / 100.0), e.pv_max / 100]]]
	if c.get("attaque", 0) > 0:
		l.append(["Attaque", str(snappedf(c["attaque"] / 100.0, 0.1))])
	if e.genre == Entite.UNITE:
		l.append(["Armure", "%d %%" % c.get("armure", 0)])
	if c.has("portee"):
		l.append(["Portée", "contact" if c["portee"] < 1500 else "%.1f cases" % (c["portee"] / 1000.0)])
	if c.has("cadence") and c.get("attaque", 0) > 0:
		l.append(["Cadence", "%.1f coups/s" % (10.0 / c["cadence"])])
	if c.has("vitesse"):
		l.append(["Vitesse", "%.1f cases/s" % (c["vitesse"] / 100.0)])
	l.append(["Vision", "%d cases" % s.vision(e)])
	if e.type == "enclos":
		l.append(["Viande", "%d toutes les 20 s" % s.viande_enclos(e.joueur)])
	if Economie.EXPLOITATIONS.has(e.type) and e.espece != "":
		l.append([Donnees.ressources["noms"][Economie.metier(e)], "reste %d" % (e.quantite / 1000)])
		if e.type == "mine":
			var nm := s.abrites(e)
			l.append(["Mineurs", "%d / %d%s" % [nm, Economie.places(s, e.joueur), ", fermée" if e.arret else ""]])
			var sp: Dictionary = s.stats[e.joueur]["special"]
			var debit: float = Economie.debit(s, e) * (nm + (0 if e.arret else sp["mine_foreuse"] / 100.0)) / 100.0
			l.append(["Produit", "%.1f/s" % debit])
			if sp["mine_foreuse"] > 0:
				l.append(["Foreuse", "à l'arrêt" if e.arret else "en marche"])
			if sp["mine_tri"] > 0 and Economie.metier(e) != 4:
				l.append(["Or trié", "%.1f/s" % (debit * sp["mine_tri"] / 100.0)])
		else:
			l.append(["Produit", "%.1f/s" % (c["debit"] * s.stats[e.joueur]["recolte"][5] / 10000.0)])
	if c.has("revenu"):
		l.append(["Produit", " et ".join(c["revenu"].keys().map(func(x): return "%.1f %s/s" % [c["revenu"][x] / 2.0, x])).replace(".0 ", " ")])
	if e.type == "fonderie":
		var sec: float = c["cycle"] / 10.0
		l.append(["Produit", "%.1f métal/s" % (c["metal"] / sec)])
		l.append(["Consomme", "%.1f bois et %.1f pierre/s" % [c["bois"] / sec, c["pierre"] / sec]])
		var manque: bool = s.joueurs[e.joueur]["stock"][1] < Economie.RESERVE + c["bois"] or s.joueurs[e.joueur]["stock"][2] < Economie.RESERVE + c["pierre"]
		l.append(["Four", "éteint" if e.arret else ("attend du bois ou de la pierre" if manque else "allumé")])
	if Economie.RELAIS.has(e.type) and e.joueur == partie.moi:
		var route := Economie.route(s, e)
		if route.is_empty():
			l.append(["Route", "il faut deux %s à 8 cases" % ("marchés" if e.type == "charrette" else "ports")])
		else:
			var d := Economie.trajet(s, route[0], route[1])
			l.append(["Route", "%d cases" % (d / 1000)])
			l.append(["Rapporte", "%d or par trajet" % Economie.rapport(d)])
	if e.genre == Entite.UNITE and e.aplomb > 0:
		l.append(["Terre natale" if s.joueurs[e.joueur]["civ"] == "russie" else "Rangs serrés", "−%d %% de dégâts" % e.aplomb])
	if e.faits > 0:
		l.append(["Grade", ["aucun", "aguerri", "vétéran", "maître"][Peuples.grade(e)] + ", %d vaincu%s" % [e.faits, "s" if e.faits > 1 else ""]])
	if c.has("munitions"):
		l.append(["Munitions", "se réarme" if e.tirs >= c["munitions"] else "%d / %d" % [c["munitions"] - e.tirs, c["munitions"]]])
	if c.has("produit"):
		l.append(["Produit", "%.1f énergie/s" % (c["produit"] * (100 + s.stats[e.joueur]["special"]["centrale"]) / 200.0)])
	if e.type == "silo":
		l.append(["Chargés", "%d / %d" % [e.charges, Simulation.SOUTE_SILO]])
		if e.a_charger > 0:
			l.append(["En préparation", "%d, prochain dans %d s" % [e.a_charger, ceili(e.recharge / 10.0)]])
	if e.genre == Entite.UNITE and e.brouille > s.tour:
		l.append(["Paralysé", "%d s" % ceili((e.brouille - s.tour) / 10.0)])
	if e.type == "dome":
		l.append(["Missiles", "prêt" if e.recharge == 0 else "%d s" % ceili(e.recharge / 10.0)])
	if e.panne > s.tour:
		l.append(["Piraté", "%d s" % ceili((e.panne - s.tour) / 10.0)])
	if e.type == "bouclier":
		l.append(["Dôme", "%d %%" % (e.charge * 100 / Espace.capacite(s, e)) if e.mode_t <= s.tour else "tombé"])
	if e.leurre > 0:
		l.append(["Leurre", "%d s" % ceili((e.leurre - s.tour) / 10.0)])
	if s.soute(e) > 0 and e.genre == Entite.UNITE:
		l.append(["À bord", "%d / %d" % [s.abrites(e), s.soute(e)]])
	if e.type in ["villageois", "peche", "rover"]:
		l.append(["Transporte", "%d / %d%s" % [e.charge / 1000, c["charge"] + (s.stats[e.joueur]["portage"][e.charge_type] if e.type == "villageois" and e.charge_type >= 0 else 0), "" if e.charge < 1000 else " " + Donnees.ressources["noms"][e.charge_type].to_lower()]])
	for x in l:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		h.add_child(Style.etiquette(x[0], 15, Style.GRIS))
		h.add_child(Style.etiquette(x[1], 16))
		g.add_child(h)
	return g

static func bonus(c: Dictionary) -> String:
	var noms := {"melee": "fantassins", "lance": "lanciers", "tir": "tireurs", "monte": "montés", "siege": "engins de siège", "belier": "béliers", "navire": "navires", "bombarde": "bombardiers", "peche": "pêcheurs", "batiment": "bâtiments", "mammouth": "mammouths", "ballon": "ballons", "chasseur": "chasseurs", "bombardier": "avions bombardiers", "unique": "unités uniques", "transport": "transports", "cargo": "avions de transport", "helico": "hélicoptères", "drone": "drones", "villageois": "villageois", "charrette": "charrettes", "titan": "titans", "vaisseau": "vaisseaux-mondes", "marchand": "navires marchands"}
	var r := []
	for k in c.get("bonus", {}):
		if c["bonus"][k] > 100:
			r.append("+%d %% contre %s" % [c["bonus"][k] - 100, noms.get(k, k)])
	return ", ".join(r)

func _pouvoirs(choix: Array) -> void:
	## Un bouton par pouvoir présent dans la troupe ; le sablier dit quand il revient.
	var s := partie.sim
	var vus := []
	for i in choix:
		var u: Entite = s.ents[i]
		var d: Dictionary = Donnees.unites[u.type].get("pouvoir", {})
		if d.is_empty() or u.type in vus:
			continue
		vus.append(u.type)
		var tous: Array = choix.filter(func(k): return s.ents[k].type == u.type)
		if u.type == "tisseur":
			var conv: bool = tous.all(func(k): return s.ents[k].mode == Espace.CONVERSION)
			_tuile("Conversion" if conv else "Gravité", Style.icone("i_echange", 52), func():
				partie.ordre({"t": "mode", "ids": tous, "m": Espace.ORDINAIRE if conv else Espace.CONVERSION})
				message("Il attire et ralentit l'ennemi" if conv else "Il soigne les tiens et convertit l'ennemi"), 122)
			continue
		var attente: int = tous.map(func(k): return maxi(0, s.ents[k].pret - s.tour)).min()
		var b := _tuile("Touche où" if geste == d["quoi"] else (d["nom"] if attente == 0 else "%s : %d s" % [d["nom"], ceili(attente / 10.0)]), Style.portrait(u.type, 54, partie.monde.couleur(partie.moi)), func():
			if tous.all(func(k): return not s.ents.has(k) or s.ents[k].pret > s.tour):
				message("Pas encore prêt", Style.ROUGE)
			elif d["quoi"] == "leurrer":
				partie.ordre({"t": "geste", "ids": tous, "quoi": "leurrer", "x": 0, "y": 0})
			else:
				geste = "" if geste == d["quoi"] else d["quoi"]
				if geste != "":
					message(d["aide"])
			rafraichir(), 136)
		if geste == d["quoi"]:
			b.add_theme_stylebox_override("normal", Style.boite(Style.CHOISI, Style.OCRE, 2))
		elif attente > 0:
			b.modulate.a = 0.6

func _debarquer(nom: String) -> void:
	var bd := _tuile("Touche où" if debarquement else nom, Style.icone("i_drapeau", 54), func():
		debarquement = not debarquement
		message("Touche la terre où les déposer")
		rafraichir(), 126)
	if debarquement:
		bd.add_theme_stylebox_override("normal", Style.boite(Style.CHOISI, Style.OCRE, 2))

func _panneau_armee() -> void:
	## Une case par type de guerrier : la toucher l'ajoute ou le retire de la sélection.
	var s := partie.sim
	var j := partie.moi
	var choix := partie.choix_militaires()
	var bc := _tuile("Combat : oui" if combat else "Combat : non", Style.icone("i_armee", 50), func():
		combat = not combat
		message("L'armée s'arrêtera pour se battre en chemin" if combat else "L'armée ira droit au but, puis se battra")
		rafraichir(), 116)
	if combat:
		bc.add_theme_stylebox_override("normal", Style.boite(Style.CHOISI, Style.ROUGE, 2))
	var en_cours: Array = choix.map(func(i): return s.ents[i].consigne)
	var quoi: int = en_cours[0] if en_cours.all(func(x): return x == en_cours[0]) else Entite.LIBRE
	var bo := _tuile({"patrouille": "Touche où aller", "proteger": "Touche qui", "zone": "Touche où"}.get(visee, ["Consignes", "Patrouille", "Protège", "Garde", "Tient"][quoi]), Style.icone(["i_drapeau", "i_echange", "i_population", "i_cadre", "i_drapeau"][quoi], 52), func():
		visee = ""
		_basculer("ordres"), 122)
	if visee != "" or quoi != Entite.LIBRE:
		bo.add_theme_stylebox_override("normal", Style.boite(Style.CHOISI, Style.OCRE, 2))
	_tuile("Repli", Style.icone("i_repli", 54), _repli)
	var pleins := partie.monde.selection.filter(func(i): return s.ents.has(i) and s.ents[i].joueur == j).filter(func(i): return s.ents[i].genre == Entite.UNITE and s.abrites(s.ents[i]) > 0)
	if not pleins.is_empty():
		_debarquer("Parachuter" if pleins.all(func(i): return s.ents[i].type == "cargo") else "Débarquer")
	_pouvoirs(choix)
	if choix.any(func(i): return s.ents[i].type == "foreur" and s.abrites(s.ents[i]) < s.soute(s.ents[i])):
		_tuile("Charger", Style.icone("i_groupe", 54), func(): partie.charger(choix.filter(func(i): return s.ents[i].type == "foreur")), 110)
	elif partie.peut_embarquer(choix):
		_tuile("Embarquer", Style.icone("i_groupe", 54), func(): partie.embarquer(partie.monde.selection.filter(func(i): return s.ents.has(i))), 120)
	# Les types d'unités défilent du doigt quand il y en a beaucoup ; les ordres restent toujours visibles
	var nb_types := 0
	var debut := _contenu.get_child_count()
	for l in ARMEE:
		var tous: Array = s.unites[j].filter(func(u): return u.type == l).map(func(u): return u.id)
		if tous.is_empty():
			continue
		var pris := tous.filter(func(i): return i in choix)
		nb_types += 1
		var b := _tuile(s.stats[j][l]["nom"], Style.portrait(l, 62, partie.monde.couleur(j), s.joueurs[j]["age"]), func():
			var c := partie.choix_militaires()
			if pris.is_empty():
				partie.selectionner(c + tous)
			else:
				partie.selectionner(c.filter(func(i): return not i in tous)), 116)
		var n := Style.etiquette("%d / %d" % [pris.size(), tous.size()], 18, Style.OCRE if not pris.is_empty() else Style.GRIS)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.get_child(0).add_child(n)
		if pris.is_empty():
			b.modulate.a = 0.55
		else:
			b.add_theme_stylebox_override("normal", Style.boite(Style.CHOISI, Style.OCRE, 2))
			b.add_theme_stylebox_override("hover", Style.boite(Style.CHOISI, Style.OCRE, 2))
	if nb_types > 5:
		var rang := HBoxContainer.new()
		rang.add_theme_constant_override("separation", 8)
		for b in _contenu.get_children().slice(debut):
			b.reparent(rang)
			b.mouse_filter = MOUSE_FILTER_PASS
		var sc := ScrollContainer.new()
		sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		sc.custom_minimum_size = Vector2(600, 116)
		sc.scroll_horizontal = _defile
		sc.get_h_scroll_bar().value_changed.connect(func(x): _defile = int(x))
		sc.add_child(rang)
		_contenu.add_child(sc)
		(func():
			if is_instance_valid(sc):
				sc.scroll_horizontal = _defile).call_deferred()
	if choix.size() == 1:
		var e: Entite = s.ents[choix[0]]
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.custom_minimum_size.x = 340
		v.add_child(_fiche(e))
		var r := Style.etiquette(bonus(s.carac(e)) if bonus(s.carac(e)) != "" else s.stats[j][e.type]["role"], 14, Style.OCRE)
		r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(r)
		_contenu.add_child(v)

func _repli() -> void:
	for b in partie.sim.batiments[partie.moi]:
		if b.type == "foyer":
			partie.ordre({"t": "aller", "ids": partie.monde.selection.duplicate(), "x": b.x + signi(partie.sim.n * 500 - b.x) * 3500, "y": b.y + signi(partie.sim.n * 500 - b.y) * 3500})
			message("Repli vers le foyer")
			return

# ---------------------------------------------------------------- fenêtres

func _fenetre(titre: String, coul := Style.OCRE) -> VBoxContainer:
	fermer_fenetre()
	_modale = ColorRect.new()
	_modale.color = Color(0.02, 0.04, 0.06, 0.62)
	_modale.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_modale)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_modale.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.boite(Style.PANNEAU, Style.BORD, 1, 24, 28))
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size.x = 440
	p.add_child(v)
	var l := Style.etiquette(titre, 44, coul, Style.titre)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	return v

static var recits := true  # la page du carnet, avant chaque mission

func carnet() -> void:
	## L'histoire de la mission, sur une page, avant de commencer.
	var monde_ := Conquete.fiche(partie.sim.planete) if partie.sim.planete != "" else {}
	var m := Mission.fiche(partie.sim) if monde_.is_empty() else monde_
	partie.pause = true
	var v := _fenetre(m["nom"])
	v.custom_minimum_size.x = 860
	v.get_child(0).add_sibling(Style.etiquette("Carnet du ciel, page %d" % (partie.sim.mission["id"] + 1 if monde_.is_empty() else Donnees.campagne["missions"].size() + 1 + Donnees.planetes.find(monde_)), 18, Style.GRIS))
	v.get_child(1).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var l := Style.etiquette(m["recit"], 25, Style.CREME)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	v.add_child(Style.etiquette("À apprendre : " + m["apprend"] if monde_.is_empty() else "Règle du monde : " + m["regle"], 18, Style.VERT))
	if not monde_.is_empty() and not partie.depuis_galaxie:
		v.add_child(Style.etiquette("Matière noire : %d à prendre, gardée par des veilleurs (point violet de la minicarte)" % m["matiere"], 18, Color("c9a8ff")))
	v.add_child(Style.bouton("En route", func():
		partie.pause = false
		fermer_fenetre(), Vector2(0, 78), true))

func fermer_fenetre() -> void:
	if _modale:
		_modale.hide()
		_modale.queue_free()
		_modale = null

func menu_pause(oui: bool) -> void:
	if partie.reseau:
		if partie.finie:
			return
		# En réseau, la pause vaut pour tous : la fenêtre s'ouvre quand l'hôte la confirme
		if oui and partie.reseau.on_joue():
			partie.reseau.demander_pause(true)
		else:
			_arret = "?"  # on revient d'une autre fenêtre : celle de la pause se redessine
			fermer_fenetre()
		return
	partie.pause = oui
	fermer_fenetre()
	if not oui:
		return
	var v := _fenetre("Pause")
	v.add_child(Style.bouton("Reprendre", func(): menu_pause(false), Vector2(0, 76), true))
	v.add_child(Style.bouton("Réglages", reglages))
	v.add_child(Style.bouton("Sauvegarder et quitter", _garder_et_quitter))
	v.add_child(Style.bouton("Abandonner la partie", func(): _confirmer("Abandonner la partie ?", "Abandonner", func():
		partie.pause = false
		partie.ordre({"t": "abandonner"}))))

func reglages() -> void:
	partie.pause = true
	var v := _fenetre("Réglages")
	v.add_child(Reglages.panneau(func():
		for x in partie.monde.vues.values():
			x["nom"] = "" if x.has("troupe") else x["nom"]))
	v.add_child(Style.bouton("Terminé", func(): menu_pause(true), Vector2(0, 66), true))

func _confirmer(question: String, oui: String, action: Callable) -> void:
	partie.pause = true
	var v := _fenetre(question)
	if question.length() > 50:  # une vraie phrase : elle passe à la ligne
		var l: Label = v.get_child(0)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 28)
		v.custom_minimum_size.x = 560
	v.add_child(Style.bouton(oui, func():
		menu_pause(false)
		action.call()))
	v.add_child(Style.bouton("Annuler", func(): menu_pause(false)))

func fin(victoire: bool) -> void:
	if not partie.sim.mission.is_empty():
		_fin_mission(victoire)
		return
	var v := _fenetre("Victoire !" if victoire else "Défaite", Style.OCRE if victoire else Style.ROUGE)
	var s := partie.sim
	var t := s.tour / 10
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 24)
	g.size_flags_horizontal = SIZE_SHRINK_CENTER
	for x in ["%d min %02d" % [t / 60, t % 60], "Âge", "Récolté", "Formés", "Vaincus", "Perdus"]:
		g.add_child(Style.etiquette(x, 18, Style.GRIS))
	for j in s.joueurs.size():
		var e: Dictionary = s.joueurs[j]
		g.add_child(Style.etiquette("Toi (%s)" % partie.nom(j) if j == partie.moi else partie.nom(j) + (", %s" % Bot.STYLES[e.get("style", "equilibre")]["nom"].to_lower() if e["niveau"] > 0 else ""), 21, partie.monde.couleur(j).lightened(0.25)))
		g.add_child(Style.etiquette(Donnees.ages[e["age"]]["id"].capitalize(), 20))
		for k in ["recolte", "formes", "tues", "perdus"]:
			g.add_child(Style.etiquette(str(e["bilan"][k]), 21))
	v.add_child(g)
	# Le mot de la fin revient à un dirigeant adverse
	for j in s.joueurs.size():
		if s.ennemis(partie.moi, j) and s.joueurs[j]["niveau"] > 0 and (victoire or not s.joueurs[j]["elimine"]):
			var c: String = s.joueurs[j]["civ"]
			var h := HBoxContainer.new()
			h.alignment = BoxContainer.ALIGNMENT_CENTER
			h.add_theme_constant_override("separation", 14)
			h.add_child(Style.chef(c, 84))
			h.add_child(Style.etiquette("« %s »" % Donnees.civilisations[c]["chef"]["repliques"]["vaincu" if victoire else "gagne"][0], 19, Style.CREME))
			v.add_child(h)
			break
	if partie.depuis_galaxie:
		v.add_child(Style.bouton("Retour à la galaxie", func(): partie.remonter.emit(victoire), Vector2(0, 76), true))
		return
	if s.planete != "":
		var mo := Conquete.fiche(s.planete)
		if victoire:
			v.add_child(Style.etiquette("%s est à toi. Pour toujours : %s" % [mo["nom"], mo["gain"]], 22, Style.OCRE))
			var ok: Array = partie.gains["reussi"]
			var buts := HBoxContainer.new()
			buts.alignment = BoxContainer.ALIGNMENT_CENTER
			buts.add_theme_constant_override("separation", 10)
			for k in 3:
				var et := Etoile.new()
				et.custom_minimum_size = Vector2(28, 28)
				et.regler(2 if ok[k] else 0)
				buts.add_child(et)
				buts.add_child(Style.etiquette(Conquete.but(mo, k), 17, Style.OCRE if ok[k] else Style.GRIS))
			v.add_child(buts)
			_matiere(v, "+%d" % (partie.gains["etoiles"] + partie.gains["extraite"]), "%d pour les étoiles, %d extraite sur place. Réserve : %d" % [partie.gains["etoiles"], partie.gains["extraite"], Conquete.matiere])
		elif not partie.gains.is_empty():
			_matiere(v, "+%d" % partie.gains["rendu"], ("Carburant rendu" if partie.gains["rendu"] > 0 else "Rien de dépensé") + (", %d extraite perdue" % partie.gains["perdu"] if partie.gains["perdu"] > 0 else "") + ". Réserve : %d" % Conquete.matiere)
		v.add_child(Style.bouton("Retour au système solaire", func(): partie.vers_espace.emit(), Vector2(0, 76), true))
	elif victoire and partie.reseau == null and s.joueurs[partie.moi]["compte"] == 1 and Campagne.terminee():
		v.add_child(Style.etiquette("La Porte est ouverte. Le système solaire t'attend !" if s.joueurs[partie.moi]["age"] == Simulation.DERNIER else "Ta fusée a décollé. Le système solaire t'attend !", 22, Style.OCRE))
		v.add_child(Style.bouton("Cap sur la Lune", func(): partie.vers_espace.emit(), Vector2(0, 76), true))
	v.add_child(Style.bouton("Retour au menu", func(): partie.quitter.emit(), Vector2(0, 76), s.planete == ""))

func _matiere(v: Control, nb: String, detail: String) -> void:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	h.add_child(Style.icone("i_matiere", 40))
	h.add_child(Style.etiquette(nb, 28, Color("c9a8ff")))
	h.add_child(Style.etiquette(detail, 18, Style.CREME))
	v.add_child(h)

func _fin_mission(victoire: bool) -> void:
	var s := partie.sim
	var id: int = s.mission["id"]
	var m := Mission.fiche(s)
	var v := _fenetre("Mission accomplie" if victoire else "Mission échouée", Style.OCRE if victoire else Style.ROUGE)
	v.custom_minimum_size.x = 620
	if victoire:
		var e := Mission.etoiles(s)
		var l := Style.etiquette("★".repeat(e) + "☆".repeat(3 - e), 58, Style.OCRE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		for x in [["Mission accomplie", true], [m["bonus"]["texte"], s.mission["bonus"]], ["Finir en moins de %d min" % ceili(m["temps_or"] / 60.0), s.tour <= int(m["temps_or"]) * 10]]:
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 10)
			var et := Etoile.new()
			et.custom_minimum_size = Vector2(32, 32)
			et.regler(2 if x[1] else 0)
			hb.add_child(et)
			hb.add_child(Style.etiquette(x[0], 21, Style.OCRE if x[1] else Style.GRIS))
			v.add_child(hb)
		if partie.gains.get("campagne", 0) > 0:
			_matiere(v, "+%d" % partie.gains["campagne"], "matière noire, pour tes étoiles neuves")
	else:
		v.add_child(Style.etiquette(s.mission["perdu"], 23))
	if victoire and m.has("heritage"):
		var pg := PanelContainer.new()
		pg.add_theme_stylebox_override("panel", Style.boite(Color("2a2417"), Style.OCRE, 1, 12, 12))
		var pt := Style.etiquette("Carnet du ciel, page %d sur %d\n%s" % [id + 1, Donnees.campagne["missions"].size(), m["heritage"]], 20, Style.OCRE)
		pt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pg.add_child(pt)
		v.add_child(pg)
	if victoire and m.has("fin"):
		var f := Style.etiquette(m["fin"], 20, Style.CREME)
		f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(f)
	if victoire and id + 1 < Donnees.campagne["missions"].size():
		v.add_child(Style.bouton("Mission suivante", func(): partie.mission_suivante.emit(id + 1), Vector2(0, 76), true))
	elif victoire:
		v.add_child(Style.etiquette("Fin de la campagne. Merci d'avoir joué !", 21, Style.OCRE))
	v.add_child(Style.bouton("Rejouer la mission", func(): partie.rejouer_mission.emit(id), Vector2(0, 72), not victoire))
	v.add_child(Style.bouton("Retour au menu", func(): partie.quitter.emit()))
