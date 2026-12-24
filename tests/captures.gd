extends Node
## Joue de vrais gestes tactiles puis enregistre des images dans user://.
##   xvfb-run godot --rendering-driver opengl3 -- captures

var p: Node
var erreurs := 0

func _ready() -> void:
	p = get_parent()
	seed(7)
	get_tree().create_timer(400).timeout.connect(func(): get_tree().quit(2))
	_derouler.call_deferred()

func image(nom: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://%s.png" % nom)

func doigt(a: Vector2, b := Vector2.INF, attente := 0.0) -> void:
	var t := get_viewport().get_screen_transform()
	var e := InputEventScreenTouch.new()
	e.position = t * a
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().create_timer(0.05 + attente).timeout
	if b != Vector2.INF:
		for i in range(1, 9):
			var d := InputEventScreenDrag.new()
			d.position = t * a.lerp(b, i / 8.0)
			d.relative = t.basis_xform((b - a) / 8)
			Input.parse_input_event(d)
			await get_tree().process_frame
	var f := InputEventScreenTouch.new()
	f.position = t * (b if b != Vector2.INF else a)
	f.pressed = false
	Input.parse_input_event(f)
	for i in 4:
		await get_tree().process_frame

func bouton(texte: String) -> void:
	for i in 3:
		await get_tree().process_frame
	var b := _trouver(p.ecran, texte)
	if b == null:
		verifier("bouton « %s »" % texte, false)
		return
	await doigt(b.get_global_rect().get_center())

func _trouver(n: Node, texte: String) -> Button:
	for c in n.get_children():
		if c is Button and c.is_visible_in_tree():
			if c.text == texte:
				return c
			for l in c.find_children("*", "Label", true, false):
				if l.text == texte:
					return c
		var r := _trouver(c, texte)
		if r:
			return r
	return null

func verifier(nom: String, ok: bool) -> void:
	print("OK     " if ok else "ÉCHEC  ", nom)
	if not ok:
		erreurs += 1

func avancer(n: int) -> void:
	var e: Partie = p.ecran
	for i in n:
		e.sim.avancer()
		e._evenements()
		e.monde.maj_brouillard()

func _derouler() -> void:
	DirAccess.remove_absolute("user://partie.sav")
	p.menu()
	await image("1_accueil")
	await bouton("Nouvelle partie")
	await bouton("Japon")
	await image("2_civilisations")
	await bouton("Normal")
	await bouton("Jouer")
	var e: Partie = p.ecran
	verifier("partie lancée au bon réglage", e is Partie and e.sim.joueurs[0]["civ"] == "japon" and e.sim.joueurs[1]["niveau"] == 3)
	await get_tree().create_timer(1.5).timeout
	await image("3_debut")
	# Former
	await bouton("Former")
	await bouton("Villageois")
	await get_tree().create_timer(0.3).timeout
	verifier("un villageois est en formation", e.sim.en_file(0) == 1)
	await image("4_former")
	e.hud.onglet = ""
	e.hud.rafraichir()
	# Construire
	await bouton("Construire")
	await image("5_construire")
	await bouton("Hutte")
	verifier("placement proposé valable", e.monde.fantome.get("ok", false))
	var x0: Vector2i = Vector2i(e.monde.fantome["x"], e.monde.fantome["y"])
	var c: Vector2 = e._centre_fantome() * e.zoom + e.monde.position
	await doigt(c, c + Vector2(110, -55))
	verifier("le bâtiment suit le doigt", Vector2i(e.monde.fantome["x"], e.monde.fantome["y"]) != x0)
	await image("6_placement")
	if not e.monde.fantome["ok"]:
		e.commencer_placement("hutte")
	e.valider_placement()
	await get_tree().create_timer(0.3).timeout
	verifier("chantier ouvert", e.sim.nombre(0, "hutte") == 1)
	# Glisser et pincer
	var avant := e.centre
	await doigt(Vector2(700, 300), Vector2(500, 380))
	verifier("la carte glisse", e.centre.distance_to(avant) > 50)
	e.elan = Vector2.ZERO
	# Une partie avancée, avec une vraie armée
	e.sim.joueurs[0]["stock"] = [3000, 3000, 3000]
	e.centre = avant
	e._cadrer()
	for t in [["camp", 1], ["tour", 1], ["depot", 1], ["champ", 1], ["hutte", 3]]:
		for i in t[1]:
			e.commencer_placement(t[0])
			e.valider_placement()
			e.sim.avancer()
	avancer(150)
	await image("7_chantiers")
	avancer(500)
	for i in 4:
		for t in ["massier", "lancier", "frondeur"]:
			e.ordre({"t": "former", "type": t})
		avancer(420)
	verifier("armée formée", e.guerriers().size() >= 6)
	e.centre = avant
	await bouton("Armée")
	await image("8_armee")
	verifier("armée sélectionnée", e.choix_militaires().size() == e.guerriers().size())
	var u: Entite = e.sim.ents[e.guerriers()[0]]
	var libre := Vector2(900, 260)
	while e._toucher(libre) != null and libre.x > 200:
		libre.x -= 40
	await doigt(libre)
	await get_tree().create_timer(0.3).timeout
	verifier("l'armée obéit au toucher", u.etat == Entite.ASSAUT)
	e.selectionner([])
	# Lasso
	await get_tree().create_timer(2.5).timeout
	await doigt(Vector2(120, 170), Vector2(1250, 540), 0.5)
	verifier("lasso", e.monde.selection.size() > 0)
	e.selectionner([])
	# Bataille
	var f: Entite = e.sim.batiments[0][0]
	var ids := []
	for i in 9:
		ids.append(e.sim._creer_unite(["massier", "lancier", "frondeur"][i % 3], 1, e.sim._places(Vector2i(f.cx + 6, f.cy - 4), 9)[i]).id)
	e.sim.commander({"j": 1, "t": "assaut", "ids": ids, "x": f.x, "y": f.y})
	e.ordre({"t": "assaut", "ids": e.guerriers(), "x": f.x + 5000, "y": f.y - 4000})
	avancer(35)
	e.centre = Monde.vers_ecran(f.x + 3500, f.y - 3000)
	await get_tree().create_timer(0.6).timeout
	await image("9_bataille")
	avancer(300)
	# Répartition, évolution
	await doigt(e.hud._pastilles[0][0].get_global_rect().get_center())
	await image("10_priorites")
	e.hud.onglet = ""
	e.hud.rafraichir()
	e.sim.joueurs[0]["stock"] = [3000, 3000, 3000]
	await bouton("Évoluer")
	await get_tree().create_timer(0.2).timeout
	await image("11_evoluer")
	await bouton("Voie savante")
	avancer(405)
	verifier("âge du bronze atteint", e.sim.joueurs[0]["age"] == 1)
	e.centre = avant
	e.selectionner([f.id])
	await image("12_bronze")
	# Sauvegarde et reprise
	e.hud.menu_pause(true)
	await image("13_pause")
	var emp := e.sim.tour
	await bouton("Sauvegarder et quitter")
	await image("14_menu")
	await bouton("Continuer la partie")
	e = p.ecran
	e.pause = true
	verifier("reprise à l'identique", e is Partie and e.sim.tour >= emp and e.sim.tour < emp + 30 and e.sim.joueurs[0]["age"] == 1 and e.monde.explore.count(130) > 200)
	e.pause = false
	var mesure := Time.get_ticks_usec()
	avancer(100)
	print("tour + brouillard : %.2f ms" % ((Time.get_ticks_usec() - mesure) / 100000.0))
	e.ordre({"t": "abandonner"})
	await get_tree().create_timer(0.4).timeout
	await image("15_fin")
	verifier("fin de partie", e.finie)
	get_tree().quit(1 if erreurs else 0)
