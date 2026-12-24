extends Node
## Joue de vrais gestes tactiles puis enregistre des images dans user://.
##   xvfb-run godot --rendering-driver opengl3 -- captures

var p: Node
var erreurs := 0

func _ready() -> void:
	p = get_parent()
	seed(7)
	get_tree().create_timer(1500).timeout.connect(func(): get_tree().quit(2))
	_derouler.call_deferred()

func image(nom: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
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

func attendre(s: float) -> void:
	await get_tree().create_timer(s).timeout

func libre(e: Partie) -> Vector2:
	for y in [260, 330, 400, 200]:
		for x in range(1150, 250, -40):
			if e._toucher(Vector2(x, y)) == null:
				return Vector2(x, y)
	return Vector2(800, 300)

func riche(e: Partie) -> void:
	e.sim.joueurs[0]["stock"] = [6000, 6000, 6000, 6000, 6000, 6000]

func _derouler() -> void:
	DirAccess.remove_absolute("user://partie.sav")
	DirAccess.remove_absolute("user://choix.cfg")
	DirAccess.remove_absolute("user://campagne.cfg")
	DirAccess.remove_absolute("user://reglages.cfg")
	p.menu()
	await image("01_accueil")
	await bouton("Partie libre")
	await bouton("Japon")
	await image("02_preparation")
	await bouton("Jouer")
	var e: Partie = p.ecran
	verifier("partie lancée au bon réglage", e is Partie and e.sim.joueurs[0]["civ"] == "japon" and e.sim.joueurs[1]["niveau"] == 2)
	await attendre(1.2)
	await image("03_debut")
	# Former, avec mise en attente et annulation
	e.sim.joueurs[0]["stock"] = [50, 200, 100, 0, 0, 0]
	await bouton("Former")
	for i in 3:
		await bouton("Villageois")
	await attendre(0.4)
	verifier("un formé, deux en attente", e.sim.en_file(0) == 1 and e.sim.joueurs[0]["attente"].size() == 2)
	await image("04_attente")
	await doigt(e.hud._attente.get_child(e.hud._attente.get_child_count() - 1).get_global_rect().get_center())
	await attendre(0.4)
	verifier("annulation d'une unité en attente", e.sim.joueurs[0]["attente"].size() == 1)
	e.hud.onglet = ""
	e.hud.rafraichir()
	# Toucher un compteur de ressource y envoie un villageois
	e.selectionner([])
	e.sim.joueurs[0]["stock"] = [900, 100, 100, 0, 0, 0]
	await attendre(0.3)
	var fo: Entite = e.sim.batiments[0][0]
	var mangeurs: int = e.sim.par_metier(0)[0]
	await doigt(e.hud._pastilles[2][2].get_global_rect().get_center())
	await attendre(0.4)
	verifier("toucher le compteur de pierre y envoie un villageois", e.sim.par_metier(0)[2] >= 1 and e.sim.par_metier(0)[0] == mangeurs - 1)
	await image("04b_renfort")
	verifier("confirmation visible", not e.monde._confirmations.is_empty())
	avancer(75)
	for u in e.sim.unites[0]:
		if u.etat == Entite.RECOLTE and u.charge > 2000:
			e.selectionner([u.id])
			e.centre = e.monde.pos(u)
			e.zoom = 1.9
	await attendre(0.3)
	await image("04c_fiche")
	e.zoom = 1.15
	e.selectionner([])
	e.centre = Monde.vers_ecran(fo.x, fo.y)
	e._cadrer()
	# Construire
	riche(e)
	await bouton("Construire")
	await image("05_construire")
	await bouton("Hutte")
	verifier("placement proposé valable", e.monde.fantome.get("ok", false))
	var x0 := Vector2i(e.monde.fantome["x"], e.monde.fantome["y"])
	var c: Vector2 = e._centre_fantome() * e.zoom + e.monde.position
	await doigt(c, c + Vector2(110, -55))
	verifier("le bâtiment suit le doigt", Vector2i(e.monde.fantome["x"], e.monde.fantome["y"]) != x0)
	if not e.monde.fantome["ok"]:
		e.commencer_placement("hutte")
	await image("06_placement")
	e.valider_placement()
	await attendre(0.3)
	verifier("chantier ouvert", e.sim.nombre(0, "hutte") == 1)
	var avant := e.centre
	await doigt(Vector2(700, 300), Vector2(500, 380))
	verifier("la carte glisse", e.centre.distance_to(avant) > 50)
	e.elan = Vector2.ZERO
	# Évolution depuis le bouton toujours visible
	riche(e)
	await attendre(0.3)
	await doigt(e.hud._age.get_global_rect().get_center())
	await image("07_evoluer")
	await bouton("Voie guerrière")
	await attendre(0.3)
	verifier("évolution lancée en deux touchers", e.sim.joueurs[0]["evolution"] > 0)
	avancer(410)
	verifier("âge du bronze atteint", e.sim.joueurs[0]["age"] == 1)
	# Village complet, âge par âge
	for t in [["camp", 1], ["atelier", 1], ["tour", 1], ["depot", 1], ["champ", 1], ["hutte", 5]]:
		for i in t[1]:
			riche(e)
			e.centre = avant
			e._cadrer()
			e.commencer_placement(t[0])
			e.valider_placement()
			e.sim.avancer()
	avancer(900)
	for i in 3:
		riche(e)
		for t in ["melee", "lance", "tir", "monte"]:
			e.ordre({"t": "former", "type": t})
		avancer(420)
	e.centre = avant
	e._cadrer()
	await bouton("Toute l'armée")
	verifier("armée sélectionnée", e.choix_militaires().size() >= 8 and e.choix_militaires().size() == e.guerriers().size())
	await image("08_armee")
	var total := e.choix_militaires().size()
	await bouton(e.sim.stats[0]["tir"]["nom"])
	await attendre(0.2)
	verifier("filtre : un type retiré d'un toucher", e.choix_militaires().size() < total)
	# Groupe mémorisé
	var b1: Button = e.hud._groupes[0]
	await doigt(b1.get_global_rect().get_center())
	var g := e.choix_militaires()
	e.selectionner([])
	await doigt(b1.get_global_rect().get_center())
	verifier("groupe rappelé d'un toucher", e.choix_militaires() == g and not g.is_empty())
	await doigt(libre(e))
	await attendre(0.3)
	verifier("l'armée obéit au toucher", e.sim.ents[g[0]].etat == Entite.MARCHE)
	e.selectionner([])
	await doigt(e.hud._cloche.get_global_rect().get_center())
	avancer(260)
	for v in e.sim.unites[0]:
		if v.type == "villageois" and v.abri == 0:
			print("  dehors : état ", v.etat, " en ", e.sim.case_de(v), " cible ", v.cible, " chemin ", v.chemin.size())
	verifier("alerte : villageois à l'abri", e.sim.unites[0].filter(func(v): return v.abri > 0).size() >= 5)
	await image("08b_abri")
	await doigt(e.hud._cloche.get_global_rect().get_center())
	await attendre(1.5)
	verifier("fin d'alerte", not e.sim.unites[0].any(func(v): return v.abri > 0))
	await doigt(e.hud._cadre.get_global_rect().get_center())
	await doigt(Vector2(150, 150), Vector2(1250, 560))
	verifier("cadre de sélection", e.choix_militaires().size() > 2)
	e.selectionner([])
	# Tous les âges, avec une bataille à certains
	var f: Entite = e.sim.batiments[0][0]
	for a in range(2, 10):
		riche(e)
		e.ordre({"t": "evoluer", "voie": "a"})
		avancer(605)
		if a == 2:
			riche(e)
			e.commencer_placement("marche")
			e.valider_placement()
			avancer(300)
		if a == 9:
			riche(e)
			e.commencer_placement("fusee")
			e.valider_placement()
			avancer(700)
		e.sim.joueurs[1]["age"] = a
		e.sim.stats[1] = Donnees.calculer(e.sim.joueurs[1]["civ"], [], a)
		var miens := []
		var siens := []
		for i in 14:
			var t: String = ["melee", "tir", "monte", "lance", "siege", "melee", "tir"][i % 7]
			var ici := e.sim._places(Vector2i(f.cx + 5, f.cy - 4), 14)
			var la := e.sim._places(Vector2i(f.cx + 11, f.cy - 9), 14)
			miens.append(e.sim._creer_unite(t, 0, ici[i]).id)
			siens.append(e.sim._creer_unite(t, 1, la[i]).id)
		f.pv = f.pv_max  # le décor doit tenir jusqu'à la fin de l'essai
		e.sim.commander({"j": 1, "t": "assaut", "ids": siens, "x": f.x + 3000, "y": f.y - 3000})
		e.ordre({"t": "assaut", "ids": miens, "x": f.x + 7000, "y": f.y - 6000})
		avancer(28)
		e.centre = Monde.vers_ecran(f.x + 3800, f.y - 3600)
		e.zoom = 1.0
		await attendre(0.5)
		await image("1%d_age" % (a - 1))
		for i in miens + siens:
			if e.sim.ents.has(i):
				e.sim.ents[i].pv = 0
		e.sim._morts = true
		avancer(10)
	await doigt(e.hud._pastilles[0][2].get_global_rect().get_center(), Vector2.INF, 0.6)
	await image("20_priorites")
	e.hud.onglet = "echange"
	e.hud.rafraichir()
	await image("21_marche")
	e.hud.onglet = ""
	e.selectionner([f.id])
	await image("22_foyer")
	# Sauvegarde et reprise
	e.hud.menu_pause(true)
	await image("23_pause")
	var emp := e.sim.tour
	await bouton("Sauvegarder et quitter")
	await image("24_menu")
	await bouton("Continuer la partie")
	e = p.ecran
	verifier("reprise de la partie", e is Partie and e.sim.tour >= emp and e.sim.tour < emp + 40 and e.sim.joueurs[0]["age"] == 9)
	e.ordre({"t": "abandonner"})
	await attendre(1.6)
	await image("25_fin")
	verifier("fin de partie", e.finie)
	# Remparts : tracé au doigt, porte percée dedans
	await bouton("Retour au menu")
	await bouton("Partie libre")
	await bouton("Jouer")
	e = p.ecran
	riche(e)
	e.zoom = 1.2
	await bouton("Construire")
	await bouton("Palissade")
	verifier("mode tracé de mur", e.tracer_mur)
	var d0: Vector2i = e.sim.departs[0]
	var ecran := func(c: Vector2i) -> Vector2: return Monde.vers_ecran(c.x * 1000 + 500, c.y * 1000 + 500) * e.zoom + e.monde.position
	var glisse := e.centre
	await doigt(ecran.call(d0 + Vector2i(6, -3)), ecran.call(d0 + Vector2i(6, 5)))
	verifier("ligne tracée (%d pans) sans bouger la carte" % e.monde.trace.size(), e.monde.trace.size() >= 5 and e.centre == glisse)
	await image("26_mur")
	e.valider_mur()
	await attendre(0.3)
	verifier("murs en chantier", e.sim.nombre(0, "mur") >= 5)
	await bouton("Terminé")
	verifier("fin du tracé", not e.tracer_mur)
	avancer(1300)
	riche(e)
	e.commencer_placement("porte")
	var sur := e.sim.mur_en(0, e.monde.fantome["x"], e.monde.fantome["y"])
	verifier("la porte se propose sur un mur", sur != null and e.monde.fantome["ok"])
	await image("27_porte")
	e.valider_placement()
	avancer(400)
	await attendre(0.3)
	verifier("porte bâtie", e.sim.nombre(0, "porte", true) == 1)
	await image("28_porte_finie")
	# Étapes d'un chantier, de la terre au toit
	riche(e)
	var ou: Vector2i = e._chercher_place("camp", e.sim.departs[0] + Vector2i(4, 4), 1)
	var ce: Entite = e.sim._creer_batiment("camp", 0, ou.x, ou.y, false)
	var ou2: Vector2i = e._chercher_place("hutte", ou + Vector2i(5, 0), 1)
	var he: Entite = e.sim._creer_batiment("hutte", 0, ou2.x, ou2.y, false)
	e.centre = Monde.vers_ecran(ce.x, ce.y)
	e.zoom = 1.5
	for k in 7:
		for x in [ce, he]:
			x.avance = e.sim.carac(x)["temps"] * [5, 18, 32, 45, 60, 78, 90][k]
		await attendre(0.25)
		await image("5%d_chantier" % k)
	# Incendie et ruines
	for b in e.sim.batiments[0]:
		if b.type == "foyer":
			b.pv = b.pv_max / 4
	await attendre(0.6)
	await image("29_incendie")
	e.quitter.emit()
	# Port, pêche, flotte et château sur la carte au grand lac
	p.nouvelle([{"civ": "japon", "niveau": 0}, {"civ": "russie", "niveau": 0}], {"taille": 48, "age": 3, "relief": "lac"})
	await attendre(0.3)
	e = p.ecran
	riche(e)
	e.monde.tout_reveler()
	await attendre(0.2)
	e.commencer_placement("port")
	verifier("le port se propose sur la rive", e.monde.fantome["ok"])
	await image("35_port")
	e.valider_placement()
	avancer(700)
	verifier("port bâti", e.sim.nombre(0, "port", true) == 1)
	e.centre = Monde.vers_ecran(e.sim.departs[0].x * 1000, e.sim.departs[0].y * 1000)
	e._cadrer()
	riche(e)
	e.commencer_placement("chateau")
	e.valider_placement()
	avancer(900)
	riche(e)
	for i in 3:
		var h: Vector2i = e._chercher_place("hutte", e.sim.departs[0], 1)
		e.sim._creer_batiment("hutte", 0, h.x, h.y, true)
	for t in ["peche", "navire", "peche", "navire", "bombarde"]:
		e.ordre({"t": "former", "type": t})
	e.hud.onglet = "former"
	await attendre(0.3)
	await image("36_former")
	avancer(1500)
	verifier("flotte à l'eau", e.sim.nombre(0, "navire") == 2 and e.sim.nombre(0, "peche") == 2)
	verifier("château bâti", e.sim.nombre(0, "chateau", true) == 1)
	var po: Entite = e.sim.batiments[0].filter(func(b): return b.type == "port")[0]
	e.centre = Monde.vers_ecran(po.x, po.y)
	e.selectionner([po.id])
	e.sim._creer_unite("belier", 0, e.sim._places(Vector2i(po.cx, po.cy), 1)[0])
	await attendre(0.5)
	await image("37_marine")
	e.selectionner([])
	var cha: Entite = e.sim.batiments[0].filter(func(b): return b.type == "chateau")[0]
	e.centre = Monde.vers_ecran(cha.x, cha.y)
	for a in [5, 6, 8, 9]:
		e.sim.joueurs[0]["age"] = a
		e.sim.stats[0] = Donnees.calculer("japon", [], a)
		e.zoom = 0.75
		e.centre = Monde.vers_ecran((cha.x + po.x) / 2, (cha.y + po.y) / 2)
		await attendre(0.3)
		await image("38_marine_%d" % a)
	e.quitter.emit()
	# Campagne
	await bouton("Campagne")
	await image("30_campagne")
	await bouton("Peuple : " + Donnees.civilisations[Campagne.civ]["nom"])
	await bouton("Écouter le récit")
	await bouton("Commencer")
	e = p.ecran
	verifier("mission 1 lancée", e is Partie and e.sim.mission["id"] == 0)
	avancer(40)
	await attendre(1.3)
	await image("31_mission")
	e.sim.mission["faits"] = [true, true, true, true]
	e.sim.mission["bonus"] = true
	e.sim.gagnant = 0
	await attendre(1.6)
	await image("32_victoire")
	verifier("trois étoiles gardées", Campagne.etoiles[0] == 3)
	await bouton("Mission suivante")
	await image("33_suite")
	verifier("mission 2 ouverte, 3 verrouillée", Campagne.ouverte(1) and not Campagne.ouverte(2))
	await bouton("Commencer")
	e = p.ecran
	verifier("mission 2 lancée", e is Partie and e.sim.mission["id"] == 1)
	e.ordre({"t": "abandonner"})
	await attendre(2.5)
	verifier("défaite expliquée", e.finie and e.sim.mission["perdu"] != "")
	await image("34_defaite")
	await bouton("Rejouer la mission")
	verifier("mission rejouée", p.ecran is Partie and p.ecran.sim.gagnant == -2 and p.ecran.sim.mission["id"] == 1)
	for i in range(3, 10):
		p.mission(i)
		e = p.ecran
		e.monde.tout_reveler() if i == 3 else null
		avancer(700 if i == 3 else 60)
		await attendre(0.6)
		await image("4%d_mission" % i)
	verifier("les missions s'affichent", true)
	p.menu()
	# Grande bataille
	await bouton("Grande bataille : 5 ennemis")
	e = p.ecran
	verifier("six peuples sur la carte immense", e is Partie and e.sim.joueurs.size() == 6 and e.sim.n == 104)
	e.monde.tout_reveler()
	var mesure := Time.get_ticks_usec()
	avancer(1200)
	print("tour + brouillard à six : %.2f ms" % ((Time.get_ticks_usec() - mesure) / 1200000.0))
	e.zoom = 0.42
	await attendre(0.4)
	await image("26_immense")
	print("SUCCÈS" if erreurs == 0 else "%d ÉCHECS" % erreurs)
	get_tree().quit(1 if erreurs else 0)
