class_name Menu
extends Control
## Écran d'accueil et préparation de la partie.

signal lancer(camps: Array, options: Dictionary)
signal continuer
signal revoir(id: int, acte: int)
signal mission(id: int)
signal didacticiel_choisi(chapitre: int)
signal galaxie(g: Galaxie)
signal planete(id: String, civ: String)

const NIVEAUX := ["", "Débutant", "Facile", "Normal", "Difficile", "Expert"]
const TAILLES := ["petite", "moyenne", "grande", "immense"]
const RELIEFS := ["Grand lac", "Baies", "Terres", "Îles", "Au hasard"]
const CARTES := ["lac", "baies", "terres", "iles", "lac"]

const FAUNES := ["Paisible", "Sauvage"]  # les prédateurs attaquent-ils les villageois ?
const CIELS := ["Toujours beau", "Changeant"]  # météo et nuit
var choix := {"civ": "europe", "niveau": 2, "ennemis": 1, "taille": 0, "age": 0, "relief": 0, "allie": 0, "style": 0, "climat": 1, "faune": 1, "fin": 1}
const CARACTERES := ["peuple", "equilibre", "agressif", "batisseur", "savant", ""]
var reseau: Reseau
var pseudo := ""
var _raison := ""
var _page: Control
var _nom_page := ""
var _fond: Texture2D = load("res://assets/menu.webp")

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Style.theme()
	var c := ConfigFile.new()
	if c.load("user://choix.cfg") == OK:
		for k in choix:
			choix[k] = c.get_value("choix", k, choix[k])
	if not Donnees.civilisations.has(choix["civ"]):
		choix["civ"] = "europe"
	pseudo = c.get_value("choix", "pseudo", "")
	Campagne.charger()
	Conquete.charger()
	choix["age"] = mini(choix["age"], Campagne.dernier_age())
	reseau.salon_change.connect(func(): if _nom_page == "Salon": salon())
	reseau.trouve_change.connect(func(): if _nom_page == "Amis": amis())
	resized.connect(queue_redraw)
	accueil()

func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _nom_page != "Accueil":
			if _nom_page == "Annonce":
				Conquete.voir("annonce")
			accueil()
		else:
			get_tree().quit()

func _process(dt: float) -> void:
	Son.musique("menu")
	Son.doser(dt, -1)

func _draw() -> void:
	var t := _fond.get_size()
	var k := maxf(size.x / t.x, size.y / t.y)
	draw_texture_rect(_fond, Rect2((size - t * k) / 2, t * k), false)
	if _nom_page != "Accueil":
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.05, 0.07, 0.62))
	else:
		var n := Color(0.03, 0.05, 0.07, 0.80)
		var v := Color(0.03, 0.05, 0.07, 0.05)
		draw_polygon([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, size.y * 0.4), Vector2(0, size.y * 0.4)], [n, v, v, v])
		draw_polygon([Vector2(0, size.y * 0.4), Vector2(size.x, size.y * 0.4), size, Vector2(0, size.y)], [v, v, n, n])

func _nouvelle_page(nom: String) -> MarginContainer:
	if _page:
		_page.hide()
		_page.queue_free()
	var m := MarginContainer.new()
	_nom_page = nom
	var z := Style.marges()
	m.add_theme_constant_override("margin_left", int(z.x) + 16)
	m.add_theme_constant_override("margin_right", int(z.z) + 16)
	m.add_theme_constant_override("margin_top", int(z.y) + 6)
	m.add_theme_constant_override("margin_bottom", int(z.w) + 6)
	add_child(m)
	m.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_page = m
	queue_redraw()
	return m

func accueil() -> void:
	Son.se_taire()
	reseau.fermer()
	if Conquete.a_annoncer():
		annonce()
		return
	var m := _nouvelle_page("Accueil")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)
	# Bandeau : nom du jeu à gauche, réglages à droite
	var haut := HBoxContainer.new()
	haut.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(haut)
	var t := Style.etiquette("Everflame Kingdom", 62, Style.CREME, Style.logo)
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	t.add_theme_constant_override("shadow_offset_y", 4)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", -10)
	tv.size_flags_horizontal = SIZE_EXPAND_FILL
	tv.add_child(t)
	tv.add_child(Style.etiquette("De la pierre aux étoiles", 25, Style.OCRE))
	haut.add_child(tv)
	if Conquete.ouverte:
		var res := _reserve()
		res.size_flags_vertical = SIZE_SHRINK_BEGIN
		haut.add_child(res)
	var bd := Style.bouton("Didacticiel", didacticiel, Vector2(190, 66))
	bd.size_flags_vertical = SIZE_SHRINK_BEGIN
	haut.add_child(bd)
	var br := Style.bouton("Réglages", reglages, Vector2(170, 66))
	br.size_flags_vertical = SIZE_SHRINK_BEGIN
	haut.add_child(br)
	# Grande carte pour reprendre, puis une carte par mode
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	var suite := FileAccess.file_exists("user://partie.sav")
	var faites := Campagne.etoiles.filter(func(x): return x > 0).size()
	var civ := Color(Donnees.civilisations[choix["civ"]]["couleur"])
	Style.peuple = choix["civ"]
	Son.peuple = choix["civ"]
	if suite:
		h.add_child(_carte("Continuer la partie", "Reprendre là où tu t'es arrêté", Style.portrait("chateau", 150, civ, 3), func(): continuer.emit(), Vector2(380, 332), true))
	elif not Campagne.forme:
		h.add_child(_carte("Apprendre à jouer", "Ama te montre tout, pas à pas", Style.portrait("villageois", 150, civ, 0), func(): didacticiel_choisi.emit(0), Vector2(380, 332), true))
	else:
		h.add_child(_carte("Campagne", "Trente missions en cinq actes", Style.portrait("chateau", 150, civ, 3), func(): campagne(Campagne.prochaine()), Vector2(380, 332), true))
	var g := VBoxContainer.new()
	g.size_flags_horizontal = SIZE_EXPAND_FILL
	g.add_theme_constant_override("separation", 12)
	h.add_child(g)
	var galactique: Globe = Globe.creer(30, Color("8f7be0"), 11, true, true, 0.0)
	var solaire: Globe = Globe.creer(33, Color("d3603c"), 21, false, false, 0.2)
	var cartes := []
	if suite or not Campagne.forme:
		cartes.append(["Campagne", "%d mission%s sur %d" % [faites, "s" if faites > 1 else "", Campagne.etoiles.size()], Style.portrait("foyer", 96, civ, 2), func(): campagne(Campagne.prochaine())])
	if not suite and Campagne.forme:
		cartes.append(["Partie rapide", "Petite carte, un rival", Style.portrait("camp", 96, civ, 1), func(): _partir({"civ": choix["civ"], "niveau": choix["niveau"], "ennemis": 1, "taille": 0, "relief": 4, "age": 0, "allie": 0})])
	cartes.append(["Partie libre", "Carte, rivaux et âge au choix", Style.portrait("melee", 96, civ, 3), preparation])
	cartes.append(["Grande bataille", "Cinq ennemis, carte immense", Style.portrait("monte", 96, civ, 3), func():
		_partir({"civ": choix["civ"], "niveau": choix["niveau"], "ennemis": 5, "taille": 3, "relief": choix["relief"], "age": choix["age"], "allie": 0})])
	# Rien ne dit ce qui attend : une seule carte mystère, jusqu'à ce que le mode s'ouvre
	var secret := ""
	if not Conquete.ouverte:
		secret = "Finis la campagne : %d / %d" % [faites, Campagne.etoiles.size()]
	elif not Conquete.galaxie_ouverte() and not Galactique.existe():
		secret = "Conquiers des mondes : %d / %d" % [Conquete.conquis.size(), Conquete.MONDES_COURSE]
	if Conquete.ouverte:
		cartes.append(["Système solaire", ("Prochaine étape : %s" % Donnees.planetes[Conquete.suivant()]["nom"] if Conquete.suivant() >= 0 else "Les huit mondes sont à toi"), _vignette(solaire), func(): espace()])
	if secret != "":
		cartes.append(["???", secret])
	else:
		cartes.append(["Course galactique", "Course en cours" if Galactique.existe() else "Évolue vite, envahis tout", _vignette(galactique), func(): course()])
	cartes.append(["Entre amis", "Sur le même Wi-Fi", Style.portrait("villageois", 96, civ, 2), func(): amis()])
	# Deux rangées qui remplissent toute la largeur, qu'il y ait cinq ou six cartes
	var haut_ := cartes.size() / 2
	var neuves := []
	for rang in [cartes.slice(0, haut_), cartes.slice(haut_)]:
		var l := HBoxContainer.new()
		l.add_theme_constant_override("separation", 12)
		g.add_child(l)
		for x in rang:
			var ca := _mystere(x[1]) if x[0] == "???" else _carte(x[0], x[1], x[2], x[3], Vector2(0, 160), false)
			l.add_child(ca)
			var cle: String = {"Système solaire": "solaire", "Course galactique": "galaxie"}.get(x[0], "")
			if cle != "" and not cle in Conquete.vues:
				neuves.append([ca, cle])
	for i in neuves.size():
		_reveler(neuves[i][0], neuves[i][1], 0.7 + i * 1.1)

func _mystere(detail: String) -> Button:
	## Un mode qu'on n'a pas encore découvert : un ciel étoilé, et rien d'autre.
	var c := Control.new()
	c.custom_minimum_size = Vector2(96, 96)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	var q := Style.etiquette("?", 72, Color("b9c8ff"), Style.titre)
	q.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c.add_child(q)
	var b := _carte("???", detail, c, func(): pass, Vector2(0, 160), false)
	b.disabled = true
	b.add_theme_stylebox_override("disabled", Style.boite(Color("0a1024"), Color("5566a8"), 1, 22))
	var ciel := Ciel.new()
	ciel.mouse_filter = MOUSE_FILTER_IGNORE
	ciel.libre = Rect2(0.3, 0.2, 0.7, 0.62)
	b.add_child(ciel)
	b.move_child(ciel, 0)
	ciel.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
	return b

func _reveler(ca: Button, cle: String, delai: float) -> void:
	## La carte mystère se retourne et montre le mode, une seule fois.
	var dos := _mystere("")
	dos.mouse_filter = MOUSE_FILTER_IGNORE
	ca.add_child(dos)
	dos.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var t := ca.create_tween()
	t.tween_interval(delai)
	t.tween_callback(func(): ca.pivot_offset = ca.size / 2)
	t.tween_property(ca, "scale", Vector2(0.0, 1.08), 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(func():
		dos.queue_free()
		Son.jouer("tresor")
		Conquete.voir(cle))
	t.tween_property(ca, "scale", Vector2(1.06, 1.06), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(ca, "modulate", Color(1.7, 1.55, 1.2), 0.15)
	t.tween_property(ca, "scale", Vector2.ONE, 0.25)
	t.parallel().tween_property(ca, "modulate", Color.WHITE, 0.5)

class Ciel extends Control:
	## Quelques étoiles qui scintillent.
	var _t := 0.0
	var libre := Rect2()  # la place du texte, en parts de la taille : pas d'étoile derrière les mots

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw() -> void:
		for i in 70:
			var p := Vector2(fposmod(i * 0.6180339, 1.0), fposmod(i * 0.7548776 + 0.13, 1.0))
			if libre.has_point(p):
				continue
			p *= size
			draw_circle(p, 0.8 + (i % 4) * 0.45, Color(0.8, 0.87, 1.0, 0.2 + 0.3 * (1.0 + sin(_t * (0.7 + i % 5 * 0.3) + i))))

func _vignette(b: Globe) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(96, 96)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.add_child(b)
	b.placer(Vector2(48, 48))
	return c

func _carte(nom: String, detail: String, image: Control, f: Callable, mini: Vector2, grande: bool) -> Button:
	## Carte tactile : une image, un nom, une ligne d'explication.
	var b := Style.bouton("", f, mini)
	b.size_flags_horizontal = SIZE_EXPAND_FILL if not grande else SIZE_FILL
	for e in ["normal", "hover"]:
		b.add_theme_stylebox_override(e, Style.boite(Color("16202bde") if not grande else Color("3b3218e8"), Style.BORD if not grande else Style.OCRE, 1 if not grande else 2, 22))
	var v: BoxContainer = VBoxContainer.new() if grande else HBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 16)
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER if grande else BoxContainer.ALIGNMENT_BEGIN
	v.mouse_filter = MOUSE_FILTER_IGNORE
	image.size_flags_vertical = SIZE_EXPAND_FILL if grande else SIZE_SHRINK_CENTER
	v.add_child(image)
	var t := VBoxContainer.new()
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.add_theme_constant_override("separation", 0)
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	t.mouse_filter = MOUSE_FILTER_IGNORE
	var n := Style.etiquette(nom, 32 if grande else 24, Style.OCRE if grande else Style.CREME, Style.titre)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_child(n)
	var d := _texte(detail, 18, Style.CREME if grande else Style.GRIS)
	d.mouse_filter = MOUSE_FILTER_IGNORE
	t.add_child(d)
	v.add_child(t)
	b.add_child(v)
	return b

func reglages() -> void:
	var m := _nouvelle_page("Reglages")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	var t := Style.etiquette("Réglages", 40, Style.CREME, Style.titre)
	t.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(t)
	h.add_child(Style.bouton("Ma progression", progression, Vector2(230, 62)))
	h.add_child(Style.bouton("Terminé", accueil, Vector2(170, 62), true))
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.boite(Style.PANNEAU, Style.BORD, 1, 24, 22))
	p.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(p)
	p.add_child(Reglages.panneau())

func progression(mot := "", bon := true) -> void:
	## Sauvegarder toute la progression dans un fichier, ou la reprendre.
	var v := _boite_progression("Ma progression")
	v.add_child(_texte("Aujourd'hui : " + Coffre.resume(), 21, Style.CREME))
	v.add_child(_texte("Le fichier contient ta campagne, tes mondes, tes parties en cours et tes réglages. Garde-le sur Drive ou envoie-le toi : il marche aussi sur un autre téléphone.", 18, Style.GRIS))
	if mot != "":
		v.add_child(_texte(mot, 21, Style.VERT if bon else Style.ROUGE))
	v.add_child(Style.bouton("Sauvegarder dans un fichier", func(): Coffre.choisir(self, false, func(c):
		if c != "":
			var ok := Coffre.ecrire(c)
			progression("Sauvegarde faite et vérifiée." if ok else "Le fichier n'a pas pu être écrit ici. Essaie un autre dossier.", ok)), Vector2(0, 76), true))
	v.add_child(Style.bouton("Restaurer depuis un fichier", func(): Coffre.choisir(self, true, func(c):
		if c != "":
			var d := Coffre.deballer(FileAccess.get_file_as_bytes(c))
			if d.is_empty():
				progression("Ce fichier n'est pas une sauvegarde du jeu, ou il est abîmé. Rien n'a changé.", false)
			else:
				confirmer_restauration(d)), Vector2(0, 76)))
	if FileAccess.file_exists(Coffre.SECOURS):
		v.add_child(Style.bouton("Annuler la dernière restauration", func():
			var d := Coffre.deballer(FileAccess.get_file_as_bytes(Coffre.SECOURS))
			var ok := Coffre.remettre(d, false)
			if ok:
				DirAccess.remove_absolute(Coffre.SECOURS)
			_relire()
			progression("Ta progression d'avant est revenue." if ok else "Impossible de revenir en arrière.", ok), Vector2(0, 66)))
	v.add_child(Style.bouton("Retour", reglages, Vector2(0, 66)))

func confirmer_restauration(d: Dictionary) -> void:
	var v := _boite_progression("Remplacer ta progression ?")
	v.add_child(_texte("Dans le fichier (%s) :\n%s" % [str(d.get("date", "")).left(16), d["resume"]], 21, Style.OCRE))
	v.add_child(_texte("Aujourd'hui :\n" + Coffre.resume(), 21, Style.CREME))
	v.add_child(_texte("Celle d'aujourd'hui sera remplacée. Tu pourras annuler depuis cette page.", 18, Style.GRIS))
	v.add_child(Style.bouton("Restaurer", func():
		var ok := Coffre.remettre(d)
		_relire()
		progression("Progression restaurée : bon retour !" if ok else "La restauration n'a pas abouti. Tu peux l'annuler ci-dessous.", ok), Vector2(0, 76), true))
	v.add_child(Style.bouton("Annuler", progression, Vector2(0, 66)))

func _relire() -> void:
	var c := ConfigFile.new()
	if c.load("user://choix.cfg") == OK:
		for k in choix:
			choix[k] = c.get_value("choix", k, choix[k])
	pseudo = c.get_value("choix", "pseudo", pseudo)
	choix["age"] = mini(choix["age"], Campagne.dernier_age())

func _boite_progression(titre: String) -> VBoxContainer:
	var m := _nouvelle_page("Progression")
	var c := CenterContainer.new()
	m.add_child(c)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = 760
	p.add_theme_stylebox_override("panel", Style.boite(Style.PANNEAU, Style.BORD, 1, 24, 28))
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(Style.etiquette(titre, 38, Style.OCRE, Style.titre))
	return v

func _paire(a: Control, b: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.add_child(a)
	h.add_child(b)
	return h

# ---------------------------------------------------------------- course galactique

func course() -> void:
	var m := _nouvelle_page("Course")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)
	var tete := HBoxContainer.new()
	v.add_child(tete)
	var titre := Style.etiquette("Course galactique", 44, Style.OCRE, Style.titre)
	titre.size_flags_horizontal = SIZE_EXPAND_FILL
	tete.add_child(titre)
	tete.add_child(_reserve())
	v.add_child(_texte("Chaque empire part d'un seul monde. Évolue plus vite que les autres : des colonies orbitales au voyage interstellaire, chaque âge apporte un vaisseau et un pouvoir. Tiens %d %% des mondes, ou ouvre la Porte galactique, pour gagner." % Galaxie.SEUIL, 21, Style.CREME))
	var p := PanelContainer.new()
	v.add_child(p)
	var q := VBoxContainer.new()
	q.add_theme_constant_override("separation", 8)
	p.add_child(q)
	var civs: Array = Donnees.civilisations.keys()
	for x in [["Ton empire", "civ", 0, civs.size() - 1, func(i): return Donnees.civilisations[civs[i]]["nom"]], ["Rivaux", "g_rivaux", 1, 5, str],
			["Niveau", "g_niveau", 1, 5, func(i): return NIVEAUX[i]], ["Galaxie", "g_taille", 0, 2, func(i): return ["Petite", "Moyenne", "Grande"][i]],
			["Durée", "g_duree", 0, 2, func(i): return ["Courte", "Normale", "Longue"][i]]]:
		var l := HBoxContainer.new()
		var t := Style.etiquette(x[0], 22, Style.GRIS)
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		l.add_child(t)
		var val: int = civs.find(choix["civ"]) if x[1] == "civ" else choix.get(x[1], {"g_rivaux": 2, "g_niveau": 2, "g_taille": 1, "g_duree": 1}[x[1]])
		var change := func(d: int):
			var w := wrapi(val + d, x[2], x[3] + 1)
			choix[x[1]] = civs[w] if x[1] == "civ" else w
			course()
		l.add_child(Style.pas(x[4].call(val), change, 400))
		q.add_child(l)
	var garde := Galactique.lire()
	var taille: int = choix.get("g_taille", 1)
	var prix := Conquete.cout_course(taille)
	var avoir := Conquete.matiere + Conquete.course  # la course en cours serait remboursée
	if not Conquete.galaxie_ouverte():
		v.add_child(_texte("Conquiers d'abord %d mondes du système solaire (%d pour l'instant)." % [Conquete.MONDES_COURSE, Conquete.conquis.size()], 20, Style.ROUGE))
	elif avoir < prix:
		v.add_child(_texte(Conquete.conseil(prix - avoir), 20, Style.ROUGE))
	elif Conquete.suivant() >= 0:
		v.add_child(_texte("Moitié prix quand les huit mondes seront à toi. Carburant rendu si tu perds, +%d si tu gagnes." % Conquete.PRIX_COURSE, 20, Style.GRIS))
	else:
		v.add_child(_texte("Carburant rendu si tu perds, +%d si tu gagnes." % Conquete.PRIX_COURSE, 20, Style.GRIS))
	var vide := Control.new()
	vide.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(vide)
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", 10)
	v.add_child(b)
	b.add_child(Style.bouton("Retour", accueil, Vector2(180, 76)))
	if garde:
		b.add_child(Style.bouton("Reprendre la course", func(): galaxie.emit(garde), Vector2(320, 76)))
	var go := Style.bouton(("Nouvelle course : %d" if garde else "Partir : %d") % prix, func():
		if not Conquete.partir_course(taille):
			course()
			return
		var camps := [{"civ": choix["civ"], "niveau": 0}]
		var autres := civs.filter(func(c): return c != choix["civ"])
		autres.shuffle()
		for i in choix.get("g_rivaux", 2):
			camps.append({"civ": autres[i], "niveau": choix.get("g_niveau", 2)})
		var g := Galaxie.nouvelle(randi() % 1000000, camps, choix.get("g_taille", 1), choix.get("g_duree", 1))
		g.au_sol = 0
		galaxie.emit(g), Vector2(200, 76), true)
	go.disabled = not Conquete.galaxie_ouverte() or avoir < prix
	_carburant(go)
	go.size_flags_horizontal = SIZE_EXPAND_FILL
	b.add_child(go)

# ---------------------------------------------------------------- système solaire

func espace(choisi := "") -> void:
	if Conquete.a_annoncer():
		annonce()
		return
	var m := _nouvelle_page("Espace")
	if choisi == "":
		choisi = Donnees.planetes[maxi(0, Conquete.suivant())]["id"]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	m.add_child(h)
	var c := Systeme.new()
	c.choisi = choisi
	c.size_flags_horizontal = SIZE_EXPAND_FILL
	c.touche.connect(func(id): espace(id))
	h.add_child(c)
	var d := Conquete.fiche(choisi)
	var i := Donnees.planetes.find(d)
	var fait: bool = choisi in Conquete.conquis
	var p := PanelContainer.new()
	p.custom_minimum_size.x = 460
	p.add_theme_stylebox_override("panel", Style.boite(Style.PANNEAU, Style.BORD, 1, 20, 20))
	h.add_child(p)
	var f := VBoxContainer.new()
	f.add_theme_constant_override("separation", 5)
	p.add_child(f)
	var tete := HBoxContainer.new()
	var nom := Style.etiquette(d["nom"], 34, Style.OCRE, Style.titre)
	nom.size_flags_horizontal = SIZE_EXPAND_FILL
	tete.add_child(nom)
	if Conquete.ouverte:
		tete.add_child(_reserve())
	f.add_child(tete)
	f.add_child(_texte(d["texte"] + " Départ avec cinq colons et un foyer.", 17, Style.CREME))
	f.add_child(_texte("Règle : " + d["regle"] + ". %d adversaire%s, niveau %s, carte %s." % [d["nombre"], "s" if d["nombre"] > 1 else "", NIVEAUX[d["niveau"]].to_lower(), {48: "petite", 64: "moyenne", 84: "grande", 104: "immense"}[d["taille"]]], 17, Style.GRIS))
	f.add_child(_texte(("Conquis : " if fait else "À gagner pour toujours : ") + d["gain"], 18, Style.VERT if fait else Style.OCRE))
	# Trois étoiles, et ce que chaque palier rapporte encore
	var eues: int = Conquete.etoiles.get(choisi, 0)
	f.add_child(_texte("★".repeat(eues) + "☆".repeat(3 - eues) + "  " + " · ".join(range(3).map(func(k): return Conquete.but(d, k))), 17, Style.OCRE))
	var gains := HBoxContainer.new()
	gains.add_theme_constant_override("separation", 6)
	gains.add_child(Style.icone("i_matiere", 28))
	var reste: int = Conquete.PAR_MONDE[3] - Conquete.PAR_MONDE[eues]
	var lg := _texte(("Étoiles : +%d. " % reste if eues else "Étoiles : +20, +30 ou +45. ") + "Gisement gardé : +%d." % d["matiere"] if reste else "Gisement gardé : +%d." % d["matiere"], 17, Color("c9a8ff"))
	lg.size_flags_horizontal = SIZE_EXPAND_FILL
	gains.add_child(lg)
	f.add_child(gains)
	var vide := Control.new()
	vide.size_flags_vertical = SIZE_EXPAND_FILL
	f.add_child(vide)
	if not Conquete.ouverte:
		f.add_child(_texte("Termine les trente missions de la campagne pour ouvrir le système solaire.", 19, Style.ROUGE))
	elif not Conquete.accessible(i):
		f.add_child(_texte("Trop loin pour l'instant : conquiers d'abord des mondes plus proches.", 19, Style.ROUGE))
	elif Conquete.matiere + Conquete.vol.get("cout", 0) < Conquete.cout(choisi):
		f.add_child(_texte(Conquete.conseil(Conquete.cout(choisi) - Conquete.matiere - int(Conquete.vol.get("cout", 0))), 18, Style.ROUGE))
	elif Conquete.vol.get("id", "") != "":
		f.add_child(_texte("Une partie est en cours sur %s : partir l'abandonne et rend son carburant." % Conquete.fiche(Conquete.vol["id"])["nom"], 17, Style.GRIS))
	var civs: Array = Donnees.civilisations.keys()
	f.add_child(Style.bouton("Peuple : " + Donnees.civilisations[choix["civ"]]["nom"], func():
		choix["civ"] = civs[(civs.find(choix["civ"]) + 1) % civs.size()]
		espace(choisi), Vector2(0, 62)))
	var go := Style.bouton("Y retourner : gratuit" if fait else ("Décoller : gratuit" if d["cout"] == 0 else "Décoller : %d" % d["cout"]), func(): planete.emit(choisi, choix["civ"]), Vector2(290, 72), true)
	go.disabled = not Conquete.accessible(i) or Conquete.matiere + Conquete.vol.get("cout", 0) < Conquete.cout(choisi)
	if Conquete.cout(choisi) > 0:
		_carburant(go)
	go.size_flags_horizontal = SIZE_EXPAND_FILL
	f.add_child(_paire(Style.bouton("Retour", accueil, Vector2(120, 72)), go))

func _reserve() -> PanelContainer:
	## Matière noire en réserve : montrée dans les menus, jamais pendant une partie.
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.boite(Color("150f26e0"), Color("8f6be0"), 2, 18, 8))
	p.tooltip_text = "Matière noire"
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(Style.icone("i_matiere", 42))
	h.add_child(Style.etiquette(str(Conquete.matiere), 30, Color("e2d2ff"), Style.titre))
	h.add_child(Style.etiquette("Matière\nnoire", 15, Color("c9a8ff")))
	p.add_child(h)
	return p

func _carburant(b: Button) -> void:
	var i := Style.icone("i_matiere", 40)
	b.add_child(i)
	i.set_anchors_preset(PRESET_CENTER_RIGHT)
	i.offset_left = -54
	i.offset_right = -14
	i.offset_top = -20
	i.offset_bottom = 20

class Systeme extends Control:
	## Le système solaire dessiné : on touche un monde pour le choisir.
	signal touche(id: String)
	var choisi := ""
	var _t := 0.0
	var _globes: Array = []

	func _ready() -> void:
		for m in Donnees.planetes:
			var b := Globe.creer(m["rayon"] * 1.25, Color(m["couleur"]), m["nom"].hash() % 100, m["id"] == "venus", m["id"] == "titan", 0.25 if m["id"] in ["venus", "titan", "mars"] else 0.0)
			_globes.append(b)
			add_child(b)

	func _process(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _place(m: Dictionary) -> Vector2:
		var k: float = m["orbite"]
		var r := Vector2(size.x * (0.13 + 0.105 * k), size.y * (0.10 + 0.05 * k))
		var a := k * 2.4 + 0.6 + _t * 0.05 / k
		return Vector2(size.x * 0.5, size.y * 0.5) + Vector2(cos(a) * minf(r.x, size.x * 0.46), sin(a) * minf(r.y * 1.15, size.y * 0.44))

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.07, 0.92))
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		for i in 170:
			draw_circle(Vector2(rng.randf() * size.x, rng.randf() * size.y), rng.randf_range(0.6, 1.8), Color(1, 1, 1, rng.randf_range(0.2, 0.8)))
		var o := size * 0.5
		for m in Donnees.planetes:
			var pts := PackedVector2Array()
			var k: float = m["orbite"]
			for q in 65:
				pts.append(o + Vector2(cos(q * TAU / 64) * minf(size.x * (0.13 + 0.105 * k), size.x * 0.46), sin(q * TAU / 64) * minf(size.y * (0.10 + 0.05 * k) * 1.15, size.y * 0.44)))
			draw_polyline(pts, Color(0.6, 0.55, 0.4, 0.22), 1.5, true)
		for q in 6:
			draw_circle(o, 62 - q * 7, Color(1.0, 0.62 + q * 0.06, 0.25 + q * 0.1, 0.10 + q * 0.14))
		var cap := Conquete.suivant() if Conquete.ouverte else -1
		for i in Donnees.planetes.size():
			var m: Dictionary = Donnees.planetes[i]
			var p := _place(m)
			var r: float = m["rayon"] * 1.25
			var ouvert := Conquete.accessible(i)
			_globes[i].placer(p, o - p, not ouvert)
			if m["id"] == choisi:
				draw_arc(p, r + 9 + 2 * sin(_t * 4), 0, TAU, 40, Style.OCRE, 3, true)
			if m["id"] in Conquete.conquis:
				draw_line(p + Vector2(0, -r), p + Vector2(0, -r - 24), Style.CREME, 2.5)
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r - 24), p + Vector2(20, -r - 18), p + Vector2(0, -r - 11)]), Style.OCRE)
			var nom: String = m["nom"]
			draw_string(Style.texte, p + Vector2(-60, r + 24), nom, HORIZONTAL_ALIGNMENT_CENTER, 120, 19, Style.CREME if ouvert else Style.GRIS.darkened(0.3))
			if i == cap:
				var h := p + Vector2(0, -r - 16 - 5 * absf(sin(_t * 3)))
				draw_colored_polygon(PackedVector2Array([h, h + Vector2(-11, -15), h + Vector2(11, -15)]), Color("c9a8ff"))
				draw_string(Style.texte, p + Vector2(-100, -r - 40), "Prochaine destination", HORIZONTAL_ALIGNMENT_CENTER, 200, 18, Color("e2d2ff"))
			elif m["id"] in Conquete.conquis:
				var n: int = Conquete.etoiles.get(m["id"], 1)
				draw_string(Style.texte, p + Vector2(-60, r + 43), "★".repeat(n) + "☆".repeat(3 - n), HORIZONTAL_ALIGNMENT_CENTER, 120, 16, Style.OCRE)

	func _gui_input(ev: InputEvent) -> void:
		if (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.pressed):
			for m in Donnees.planetes:
				if ev.position.distance_to(_place(m)) < m["rayon"] * 1.25 + 26:
					Son.jouer("clic")
					touche.emit(m["id"])
					accept_event()
					return

# ---------------------------------------------------------------- entre amis

func _garder_pseudo(s: String) -> void:
	pseudo = s.strip_edges().left(14)
	var c := ConfigFile.new()
	c.load("user://choix.cfg")
	c.set_value("choix", "pseudo", pseudo)
	c.save("user://choix.cfg")

func _champ(s: String, aide: String, l: float) -> LineEdit:
	var e := LineEdit.new()
	e.text = s
	e.placeholder_text = aide
	e.custom_minimum_size = Vector2(l, 66)
	e.add_theme_stylebox_override("normal", Style.boite(Color("0a0f14e0"), Style.BORD))
	e.add_theme_font_size_override("font_size", 24)
	return e

func amis(raison := "") -> void:
	if raison != "":
		_raison = raison
	var m := _nouvelle_page("Amis")
	if reseau._recherche == null:
		reseau.chercher()
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	m.add_child(h)
	var g := VBoxContainer.new()
	g.add_theme_constant_override("separation", 10)
	g.custom_minimum_size.x = 560
	h.add_child(g)
	g.add_child(Style.etiquette("Partie entre amis", 40, Style.OCRE, Style.titre))
	g.add_child(_texte("Tous sur le même Wi-Fi, ou connectés au partage de connexion d'un des téléphones. Rien ne passe par Internet.", 19, Style.CREME))
	g.add_child(Style.etiquette("Ton nom", 18, Style.GRIS))
	var e := _champ(pseudo, "Joueur", 0)
	e.max_length = 14
	e.text_changed.connect(_garder_pseudo)
	g.add_child(e)
	var nom_ := func() -> String: return pseudo if pseudo != "" else "Joueur"
	g.add_child(Style.bouton("Héberger une partie", func():
		if reseau.heberger(nom_.call(), choix["civ"]):
			_raison = ""
			salon()
		else:
			amis("Impossible d'héberger : une autre partie tourne peut-être déjà"), Vector2(0, 80), true))
	var garde := Reseau.resume_garde()
	if not garde.is_empty():
		g.add_child(Style.bouton("Reprendre avec " + ", ".join(garde["noms"]).left(40), func():
			if reseau.reprendre_garde(nom_.call()):
				_raison = ""
				salon()
			else:
				amis("Impossible de rouvrir cette partie"), Vector2(0, 80)))
		g.add_child(_texte("Sauvegardée le %s, après %d min de jeu." % [garde["jour"], garde["minutes"]], 17, Style.GRIS))
	if _raison != "":
		g.add_child(_texte(_raison, 19, Style.ROUGE))
	var vide := Control.new()
	vide.size_flags_vertical = SIZE_EXPAND_FILL
	g.add_child(vide)
	g.add_child(Style.bouton("Retour", accueil, Vector2(0, 70)))
	var p := PanelContainer.new()
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(p)
	var d := VBoxContainer.new()
	d.add_theme_constant_override("separation", 9)
	p.add_child(d)
	d.add_child(Style.etiquette("Parties trouvées", 26, Style.OCRE, Style.titre))
	var aller := func(ip: String):
		_raison = ""
		if reseau.rejoindre(ip, nom_.call(), choix["civ"]):
			salon()
	var place: int = Reseau.lire(Reseau.FICHIER_VUE).get("id", 0)
	for ip in reseau.trouves:
		var x: Dictionary = reseau.trouves[ip]
		var detail := "%d joueur%s" % [x["nb"], "s" if x["nb"] > 1 else ""]
		if x["etat"] > 0:
			detail = "ta place t'attend" if x["id"] == place and place != 0 else ("déjà commencée" if x["etat"] == 1 else "partie reprise")
		d.add_child(Style.bouton("%s   (%s)" % [x["nom"], detail], aller.bind(ip), Vector2(0, 74), x["id"] == place and place != 0))
	if reseau.trouves.is_empty():
		d.add_child(_texte("Recherche en cours… La partie de ton ami apparaîtra ici.", 20, Style.GRIS))
	var v2 := Control.new()
	v2.size_flags_vertical = SIZE_EXPAND_FILL
	d.add_child(v2)
	d.add_child(_texte("Rien ne s'affiche ? Tape l'adresse écrite sur l'écran de l'hôte :", 18, Style.GRIS))
	var a := _champ("", "192.168.1.12", 300)
	d.add_child(_paire(a, Style.bouton("Rejoindre", func():
		if a.text.strip_edges().is_valid_ip_address():
			aller.call(a.text.strip_edges())
		else:
			amis("Cette adresse n'est pas valable"), Vector2(200, 66))))

func salon() -> void:
	var m := _nouvelle_page("Salon")
	reseau.ne_plus_chercher()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(h)
	var p := PanelContainer.new()
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(p)
	var g := VBoxContainer.new()
	g.add_theme_constant_override("separation", 8)
	p.add_child(g)
	g.add_child(Style.etiquette("Joueurs", 30, Style.OCRE, Style.titre))
	if reseau.joueurs.is_empty():
		g.add_child(_texte("Connexion en cours…", 22, Style.CREME))
	var civs: Array = Donnees.civilisations.keys()
	for k in reseau.joueurs.size():
		var x: Dictionary = reseau.joueurs[k]
		var c: Dictionary = Donnees.civilisations[x["civ"]]
		var l := HBoxContainer.new()
		l.add_theme_constant_override("separation", 12)
		l.add_child(Style.portrait("melee", 64, Color(c["couleur"]), 2))
		var t := Style.etiquette(x["nom"] + ("  (hôte)" if k == 0 else "") + ("  (toi)" if k == reseau.moi else ""), 23)
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		l.add_child(t)
		if reseau.reprise:
			l.add_child(Style.etiquette("Prêt" if x["id"] > 0 else "En attente…", 21, Style.VERT if x["id"] > 0 else Style.GRIS))
		elif k == reseau.moi:
			l.add_child(Style.bouton(c["nom"] + "  >", func():
				choix["civ"] = civs[(civs.find(x["civ"]) + 1) % civs.size()]
				reseau.changer_civ(choix["civ"]), Vector2(220, 62)))
		else:
			l.add_child(Style.etiquette(c["nom"], 21, Style.GRIS))
		g.add_child(l)
	if reseau.hote:
		var w := Control.new()
		w.size_flags_vertical = SIZE_EXPAND_FILL
		g.add_child(w)
		var ad := Reseau.adresses()
		g.add_child(_texte("Adresse à donner si besoin : " + (" ou ".join(ad) if not ad.is_empty() else "aucun Wi-Fi détecté"), 19, Style.GRIS))
	var r := PanelContainer.new()
	r.custom_minimum_size.x = 540
	h.add_child(r)
	var q := VBoxContainer.new()
	q.alignment = BoxContainer.ALIGNMENT_CENTER
	q.add_theme_constant_override("separation", 8)
	r.add_child(q)
	for x in [["Carte", "taille", 0, 3, func(i): return TAILLES[i].capitalize()], ["Relief", "relief", 0, 3, func(i): return RELIEFS[i]],
			["Âge de départ", "age", 0, Campagne.dernier_age(), nom_age],
			["Équipes", "equipes", 0, 1, func(i): return ["Chacun pour soi", "Tous contre bots"][i]], ["Ciel", "climat", 0, 1, func(i): return CIELS[i]], ["Faune", "faune", 0, 1, func(i): return FAUNES[i]], ["Bots", "bots", 0, 5, str], ["Niveau des bots", "niveau", 1, 5, func(i): return NIVEAUX[i]], ["Style des bots", "style", 0, 4, nom_caractere]]:
		var l := HBoxContainer.new()
		l.add_theme_constant_override("separation", 6)
		var t := Style.etiquette(x[0], 20, Style.GRIS)
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		l.add_child(t)
		var val: int = reseau.reglages[x[1]]
		if reseau.hote and not reseau.reprise:
			l.add_child(Style.pas(x[4].call(val), func(d: int): reseau.changer_reglage(x[1], wrapi(val + d, x[2], x[3] + 1)), 310))
		else:
			var s := Style.etiquette(x[4].call(val), 20)
			s.custom_minimum_size.y = 56
			l.add_child(s)
		q.add_child(l)
	var a := HBoxContainer.new()
	a.add_theme_constant_override("separation", 10)
	v.add_child(a)
	a.add_child(Style.bouton("Quitter", func():
		reseau.fermer()
		amis(), Vector2(220, 72)))
	var go := Style.bouton("Lancer la partie" if reseau.hote else "L'hôte va lancer la partie…", func(): reseau.lancer(), Vector2(200, 72), true)
	go.disabled = not reseau.hote or reseau.joueurs.size() < 2
	if reseau.hote and reseau.joueurs.size() < 2:
		go.text = "En attente d'un ami…"
	if reseau.hote and reseau.reprise:
		var manque: int = reseau.joueurs.filter(func(x): return x["id"] == 0).size()
		go.disabled = false
		go.text = "Reprendre la partie" if manque == 0 else "Reprendre, un bot pour chaque absent (%d)" % manque
	go.size_flags_horizontal = SIZE_EXPAND_FILL
	a.add_child(go)

func didacticiel() -> void:
	## Cinq chapitres de base, puis trois avancés : tout d'un trait, ou seulement celui qu'on veut revoir.
	var m := _nouvelle_page("Didacticiel")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)
	v.add_child(_texte("Didacticiel", 40, Style.OCRE))
	v.get_child(0).add_theme_font_override("font", Style.titre)
	v.add_child(_texte("Un repère doré te montre quoi toucher. Compte une dizaine de minutes pour les bases. Le reste peut attendre que tu aies joué quelques missions.", 21, Style.CREME))
	var numero := 0
	for rang in [["Les bases", range(Didacticiel.AVANCE)], ["Commandes avancées", Didacticiel.SUITE]]:
		v.add_child(Style.etiquette(rang[0], 22, Style.OCRE))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		h.size_flags_vertical = SIZE_EXPAND_FILL
		v.add_child(h)
		for i in rang[1]:
			numero += 1
			var x: Array = Didacticiel.CHAPITRES[i]
			var c := _carte("%d. %s" % [numero, x[0]], x[1], Style.icone(x[2], 64), func(): didacticiel_choisi.emit(i), Vector2(0, 0), false)
			c.size_flags_vertical = SIZE_EXPAND_FILL
			h.add_child(c)
	var a := HBoxContainer.new()
	a.add_theme_constant_override("separation", 10)
	v.add_child(a)
	a.add_child(Style.bouton("Retour", accueil, Vector2(140, 72)))
	if not Campagne.forme:
		a.add_child(Style.bouton("Je sais déjà jouer", func():
			Campagne.didacticiel_fini()
			accueil(), Vector2(240, 72)))
	var go := Style.bouton("Apprendre les bases", func(): didacticiel_choisi.emit(0), Vector2(200, 72), true)
	go.size_flags_horizontal = SIZE_EXPAND_FILL
	a.add_child(go)

func campagne(choisie: int) -> void:
	var m := _nouvelle_page("Campagne")
	var missions: Array = Donnees.campagne["missions"]
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(h)
	# Cinq actes, six missions chacun
	var gauche := VBoxContainer.new()
	gauche.add_theme_constant_override("separation", 8)
	h.add_child(gauche)
	var actes: Array = Donnees.campagne["actes"]
	var par := missions.size() / actes.size()
	var acte := choisie / par
	var onglets := HBoxContainer.new()
	onglets.add_theme_constant_override("separation", 6)
	gauche.add_child(onglets)
	for i in actes.size():
		var premiere := i * par
		var t := Style.bouton("Acte %d" % (i + 1), func(): campagne(clampi(Campagne.prochaine(), premiere, premiere + par - 1) if Campagne.ouverte(premiere) else premiere), Vector2(124, 58))
		t.disabled = not Campagne.ouverte(premiere)
		if i == acte:
			_marquer(t)
		onglets.add_child(t)
	var gagnees: int = Campagne.etoiles.slice(acte * par, (acte + 1) * par).reduce(func(a, b): return a + b, 0)
	gauche.add_child(_texte("%s : %s   ★ %d / %d" % [actes[acte]["nom"], actes[acte]["texte"].to_lower(), gagnees, par * 3], 20, Style.OCRE))
	var g := GridContainer.new()
	g.columns = 2
	g.size_flags_vertical = SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	gauche.add_child(g)
	for i in range(acte * par, (acte + 1) * par):
		var x: Dictionary = missions[i]
		var ouverte := Campagne.ouverte(i)
		var b := Style.bouton("", func(): campagne(i), Vector2(318, 0))
		b.size_flags_vertical = SIZE_EXPAND_FILL
		b.disabled = not ouverte
		if i == choisie:
			_marquer(b)
		var bh := HBoxContainer.new()
		bh.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 6)
		bh.add_theme_constant_override("separation", 10)
		bh.mouse_filter = MOUSE_FILTER_IGNORE
		bh.modulate.a = 1.0 if ouverte else 0.4
		bh.add_child(Style.portrait("foyer", 78, Color(Donnees.civilisations[Campagne.peuple_de(i)]["couleur"]), x["age"]))
		var bv := VBoxContainer.new()
		bv.alignment = BoxContainer.ALIGNMENT_CENTER
		bv.add_theme_constant_override("separation", -1)
		bv.mouse_filter = MOUSE_FILTER_IGNORE
		bv.size_flags_horizontal = SIZE_EXPAND_FILL
		var titre := _texte("%d. %s" % [i + 1, x["nom"]], 18, Style.CREME)
		titre.mouse_filter = MOUSE_FILTER_IGNORE
		bv.add_child(titre)
		var dur := Campagne.difficulte_de(i)
		bv.add_child(Style.etiquette(Donnees.ages[x["age"]]["nom"] + ("" if dur == 1 else " · " + Campagne.DIFFICULTES[dur]), 15, Style.GRIS))
		var e: int = Campagne.etoiles[i]
		bv.add_child(Style.etiquette("★".repeat(e) + "☆".repeat(3 - e) if ouverte else "Verrouillée", 19 if ouverte else 15, Style.OCRE if ouverte else Style.GRIS))
		bh.add_child(bv)
		b.add_child(bh)
		g.add_child(b)
	# Récit et objectifs
	var d: Dictionary = missions[choisie]
	var p := PanelContainer.new()
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", Style.boite(Style.PANNEAU, Style.BORD, 1, 20, 20))
	h.add_child(p)
	var f := VBoxContainer.new()
	f.add_theme_constant_override("separation", 8)
	p.add_child(f)
	f.add_child(_texte(d["nom"], 32, Style.OCRE))
	f.get_child(0).add_theme_font_override("font", Style.titre)
	if d.has("apprend"):
		f.add_child(_texte("À apprendre : " + d["apprend"], 18, Style.VERT))
	if d.has("recit"):
		f.add_child(_texte(d["recit"], 19, Style.CREME))
	f.add_child(_texte("Objectifs", 17, Style.GRIS))
	for o in d["objectifs"]:
		f.add_child(_texte("•  " + o["texte"], 19, Style.CREME))
	f.add_child(_texte("☆  " + d["bonus"]["texte"], 19, Style.OCRE))
	f.add_child(_texte("☆  Finir en moins de %d min" % ceili(d["temps_or"] / 60.0), 19, Style.OCRE))
	var vide := Control.new()
	vide.size_flags_vertical = SIZE_EXPAND_FILL
	f.add_child(vide)
	if Film.existe(acte):
		f.add_child(Style.bouton("Voir le film de l'acte %d" % (acte + 1), func(): revoir.emit(choisie, acte), Vector2(0, 58)))
	if choisie == Donnees.campagne["missions"].size() - 1 and Campagne.etoiles[choisie] > 0 and Film.existe(Film.FIN):
		f.add_child(Style.bouton("Revoir le décollage", func(): revoir.emit(choisie, Film.FIN), Vector2(0, 58)))
	# Bas : peuple, difficulté, lancement
	var a := HBoxContainer.new()
	a.add_theme_constant_override("separation", 10)
	v.add_child(a)
	a.add_child(Style.bouton("Retour", accueil, Vector2(140, 72)))
	var civs: Array = Donnees.civilisations.keys()
	var qui := Campagne.peuple_de(choisie)
	var niv := Campagne.difficulte_de(choisie)
	a.add_child(Style.bouton("Peuple : " + Donnees.civilisations[qui]["nom"], func():
		Campagne.choisir(choisie, civs[(civs.find(qui) + 1) % civs.size()], niv)
		campagne(choisie), Vector2(260, 72)))
	a.add_child(Style.bouton("Difficulté : " + Campagne.DIFFICULTES[niv], func():
		Campagne.choisir(choisie, qui, (niv + 1) % 3)
		campagne(choisie), Vector2(270, 72)))
	var go := Style.bouton("Commencer", func(): mission.emit(choisie), Vector2(200, 72), true)
	go.add_theme_font_size_override("font_size", 28)
	go.add_theme_font_override("font", Style.titre)
	go.size_flags_horizontal = SIZE_EXPAND_FILL
	a.add_child(go)

func epilogue(etoiles: int) -> void:
	## Après le film de fin : ce que la campagne vient d'ouvrir.
	var m := _nouvelle_page("Epilogue")
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	m.add_child(c)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = 820
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	for x in [["Campagne terminée", 44, Style.OCRE], ["★".repeat(etoiles) + "☆".repeat(3 - etoiles), 44, Style.OCRE], [Donnees.campagne["missions"][-1]["fin"], 21, Style.CREME], ["Tu viens d'ouvrir :", 19, Style.GRIS],
			["Cinq âges après la fusée, dans toutes les parties : " + ", ".join(Donnees.ages.slice(10).map(func(a): return a["nom"].to_lower())), 21, Style.VERT],
			["Le système solaire : huit mondes à conquérir", 21, Style.VERT], ["Et plus loin encore ? Conquiers quatre mondes pour le savoir.", 19, Style.GRIS]]:
		var l := _texte(x[0], x[1], x[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	v.get_child(0).add_theme_font_override("font", Style.titre)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	for x in [["Retour au menu", accueil, false], ["Cap sur la Lune", func(): espace(), false], ["Essayer les nouveaux âges", func():
			choix["age"] = Simulation.FUSEE + 1
			choix["fin"] = 1
			preparation(), true]]:
		var b := Style.bouton(x[0], x[1], Vector2(0, 72), x[2])
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(b)

func annonce() -> void:
	## Quatre mondes conquis : la galaxie se découvre, une seule fois.
	Son.jouer("victoire")
	var m := _nouvelle_page("Annonce")
	var c := CenterContainer.new()
	m.add_child(c)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = 820
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var ciel := Ciel.new()
	ciel.custom_minimum_size = Vector2(0, 170)
	v.add_child(ciel)
	var globes := []
	for x in [[-250, 20, "d3603c", 21, false, false], [-120, -30, "5fae8c", 5, false, false], [0, 0, "8f7be0", 11, true, true], [135, 35, "4d8fd6", 8, true, false], [255, -20, "e0a94a", 3, false, false]]:
		var b := Globe.creer(52 if x[0] == 0 else 24, Color(x[2]), x[3], x[4], x[5], 0.2)
		ciel.add_child(b)
		globes.append([b, Vector2(x[0], x[1])])
	var poser := func():
		for x in globes:
			x[0].placer(ciel.size / 2 + x[1])
	ciel.resized.connect(poser)
	for x in [["La galaxie t'appelle", 44, Style.OCRE], ["Quatre mondes portent ton feu. Vu d'ici, le Soleil n'est plus qu'une étoile parmi les autres. Et les autres ont aussi leurs mondes.", 21, Style.CREME],
			["Tu viens d'ouvrir : la course galactique", 23, Style.VERT]]:
		var l := _texte(x[0], x[1], x[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	v.get_child(1).add_theme_font_override("font", Style.titre)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	v.add_child(h)
	for x in [["Retour au menu", accueil, false], ["Système solaire", func(): espace(), false], ["Voir la course", func(): course(), true]]:
		var b := Style.bouton(x[0], func():
			Conquete.voir("annonce")
			x[1].call(), Vector2(0, 72), x[2])
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(b)
	# Les mondes s'allument un à un
	for i in globes.size():
		var b: Globe = globes[i][0]
		b.modulate.a = 0.0
		var t := b.create_tween()
		t.tween_interval(0.3 + 0.25 * i)
		t.tween_property(b, "modulate:a", 1.0, 0.6)

func preparation() -> void:
	var m := _nouvelle_page("Preparation")
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(h)
	# Liste des civilisations
	var g := VBoxContainer.new()
	g.add_theme_constant_override("separation", 7)
	h.add_child(g)
	for id in Donnees.civilisations:
		var c: Dictionary = Donnees.civilisations[id]
		var b := Style.bouton("", func():
			choix["civ"] = id
			preparation(), Vector2(270, 0))
		b.size_flags_vertical = SIZE_EXPAND_FILL
		if id == choix["civ"]:
			_marquer(b)
		var bh := HBoxContainer.new()
		bh.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 5)
		bh.add_theme_constant_override("separation", 10)
		bh.mouse_filter = MOUSE_FILTER_IGNORE
		bh.add_child(Style.portrait(Bot.LIGNES[g.get_child_count() % 3], 76, Color(c["couleur"]), 1 + g.get_child_count()))
		var bv := VBoxContainer.new()
		bv.alignment = BoxContainer.ALIGNMENT_CENTER
		bv.mouse_filter = MOUSE_FILTER_IGNORE
		bv.add_child(Style.etiquette(c["nom"], 22, Style.CREME, Style.titre))
		bv.add_child(Style.etiquette(c["devise"], 17, Style.GRIS))
		bh.add_child(bv)
		b.add_child(bh)
		g.add_child(b)
	# Fiche
	var d: Dictionary = Donnees.civilisations[choix["civ"]]
	Style.peuple = choix["civ"]
	Son.peuple = choix["civ"]
	var p := PanelContainer.new()
	p.size_flags_horizontal = SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", Style.boite(Style.PANNEAU, Style.BORD, 1, 20, 20))
	h.add_child(p)
	var f := VBoxContainer.new()
	f.add_theme_constant_override("separation", 7)
	p.add_child(f)
	var tete := HBoxContainer.new()
	tete.add_theme_constant_override("separation", 14)
	tete.add_child(Style.chef(choix["civ"], 104))
	var tv := VBoxContainer.new()
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 0)
	tv.add_child(Style.etiquette(d["nom"], 34, Style.OCRE, Style.titre))
	tv.add_child(Style.etiquette("%s, %s" % [d["chef"]["nom"], d["chef"]["titre"].to_lower()], 17, Style.GRIS))
	tete.add_child(tv)
	f.add_child(tete)
	f.add_child(_texte("★  %s : %s" % [d["regle"]["nom"], d["regle"]["texte"]], 17, Style.CREME))
	for x in d["forces"]:
		f.add_child(_texte("+  " + x, 18, Style.VERT))
	for x in d["faiblesses"]:
		f.add_child(_texte("−  " + x, 18, Style.ROUGE))
	f.add_child(_texte("Au départ : " + d["regle"]["depart"][0].to_lower() + d["regle"]["depart"].substr(1), 17, Style.GRIS))
	f.add_child(_texte("Ses bots : " + Bot.PEUPLES[choix["civ"]]["texte"], 17, Style.GRIS))
	var ligne := HBoxContainer.new()
	ligne.alignment = BoxContainer.ALIGNMENT_CENTER
	ligne.size_flags_vertical = SIZE_EXPAND_FILL
	ligne.add_theme_constant_override("separation", 14)
	for t in ["melee", "tir", "monte", "foyer"]:
		ligne.add_child(Style.portrait(t, 104 if t != "foyer" else 170, Color(d["couleur"]), choix["age"] if t != "foyer" else maxi(choix["age"], 3)))
	f.add_child(ligne)
	# Réglages de la partie
	var r := PanelContainer.new()
	r.custom_minimum_size.x = 500
	h.add_child(r)
	var l := VBoxContainer.new()
	l.alignment = BoxContainer.ALIGNMENT_CENTER
	l.add_theme_constant_override("separation", 9)
	r.add_child(l)
	_reglage(l, "Ennemis", "ennemis", 1, 5, str)
	_reglage(l, "Niveau", "niveau", 1, 5, func(x): return NIVEAUX[x])
	_reglage(l, "Style des rivaux", "style", 0, 5, nom_caractere)
	l.add_child(_texte("Chaque rival tire son caractère au sort" if choix["style"] == 5 else Bot.STYLES[CARACTERES[choix["style"]]]["texte"], 15, Style.GRIS))
	_reglage(l, "Carte", "taille", 0, 3, func(x): return TAILLES[x].capitalize())
	_reglage(l, "Relief", "relief", 0, 4, func(x): return RELIEFS[x])
	_reglage(l, "Âge de départ", "age", 0, Campagne.dernier_age(), nom_age)
	if Campagne.terminee():
		_reglage(l, "Victoire spatiale", "fin", 0, 1, func(x): return ["Fusée", "Porte galactique"][x])
	# Deux choix à deux valeurs : une touche suffit pour basculer
	var nature := HBoxContainer.new()
	nature.add_theme_constant_override("separation", 8)
	for x in [["Ciel", "climat", CIELS], ["Faune", "faune", FAUNES], ["Allié", "allie", ["Non", "Oui"]]]:
		var b := Style.bouton("%s : %s" % [x[0], x[2][choix[x[1]]].to_lower()], func():
			choix[x[1]] = 1 - choix[x[1]]
			preparation(), Vector2(0, 56))
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 16)
		nature.add_child(b)
	l.add_child(nature)
	# Lancement
	var a := HBoxContainer.new()
	a.add_theme_constant_override("separation", 10)
	v.add_child(a)
	a.add_child(Style.bouton("Retour", accueil, Vector2(270, 72)))
	var go := Style.bouton("Jouer", func(): _partir(choix), Vector2(200, 72), true)
	go.add_theme_font_size_override("font_size", 30)
	go.add_theme_font_override("font", Style.titre)
	go.size_flags_horizontal = SIZE_EXPAND_FILL
	a.add_child(go)

static func caractere(i: int) -> String:
	## 0 : à la manière de son peuple ; 5 : au hasard, tiré à part pour chaque rival.
	return Bot.STYLES.keys().pick_random() if i == 5 else CARACTERES[i]

static func nom_caractere(i: int) -> String:
	return "Au hasard" if i == 5 else Bot.STYLES[CARACTERES[i]]["nom"]

static func nom_age(i: int) -> String:
	## Nom court, pour tenir dans un réglage.
	return Donnees.ages[i]["nom"].trim_prefix("Âge ").trim_prefix("de ").trim_prefix("du ").capitalize() if i < 10 else ["Orbital", "Terraformation", "Fusion", "Mondes", "Interstellaire"][i - 10]

func _texte(s: String, taille: int, c: Color) -> Label:
	var l := Style.etiquette(s, taille, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _marquer(b: Button) -> void:
	for e in ["normal", "hover"]:
		b.add_theme_stylebox_override(e, Style.boite(Style.CHOISI, Style.OCRE, 2))

func _reglage(parent: Control, nom: String, cle: String, mini_: int, maxi_: int, dire: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var l := Style.etiquette(nom, 20, Style.GRIS)
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(l)
	var changer := func(d: int):
		choix[cle] = wrapi(choix[cle] + d, mini_, maxi_ + 1)
		preparation()
	h.add_child(Style.pas(dire.call(choix[cle]), changer, 292))
	parent.add_child(h)

func _partir(o: Dictionary) -> void:
	var c := ConfigFile.new()
	c.set_value("choix", "pseudo", pseudo)
	for k in choix:
		c.set_value("choix", k, choix[k])
	c.save("user://choix.cfg")
	var camps := [{"civ": o["civ"], "niveau": 0, "equipe": 0}]
	var autres: Array = Donnees.civilisations.keys().filter(func(x): return x != o["civ"])
	autres.shuffle()
	for i in o["ennemis"] + o["allie"]:
		if camps.size() >= 6:
			break
		var allie: bool = o["allie"] == 1 and i == 0
		# Avec un allié, les ennemis font équipe eux aussi
		camps.append({"civ": autres[i % autres.size()], "niveau": o["niveau"], "style": caractere(o.get("style", choix["style"])), "equipe": 0 if allie else (1 if o["allie"] == 1 else i + 1)})
	# La carte s'agrandit d'elle-même s'il y a trop de monde pour elle
	var taille: int = maxi(o["taille"], [0, 0, 0, 1, 2, 2, 3][camps.size()])
	lancer.emit(camps, {"taille": Carte.TAILLES[TAILLES[taille]], "age": o["age"], "apres": Campagne.terminee() and choix["fin"] == 1, "climat": o.get("climat", choix["climat"]), "faune": o.get("faune", choix["faune"]), "relief": CARTES.slice(0, 4).pick_random() if o.get("relief", 0) == 4 else CARTES[o.get("relief", 0)]})
