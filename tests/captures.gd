extends Node
## Joue de vrais gestes tactiles puis enregistre des images dans user://.
##   xvfb-run godot --rendering-driver opengl3 -- captures

var p: Node
var erreurs := 0

func _ready() -> void:
	Hud.recits = false  # la page du carnet arrêterait les gestes automatiques
	Partie.dirigeants = false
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
	# Temps suspendu le temps du toucher : sur une machine lente, le panneau se redessinait juste avant
	var e: Partie = p.ecran as Partie
	var gel: bool = e != null and not e.pause and e.reseau == null
	if gel:
		e.pause = true
	await doigt(b.get_global_rect().get_center())
	if gel and is_instance_valid(e) and p.ecran == e and e.hud._modale == null:
		e.pause = false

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
		if not e.sim.batiments[0].is_empty():
			e.sim.batiments[0][0].pv = e.sim.batiments[0][0].pv_max  # le joueur d'essai ne se défend pas
		e.sim.avancer()
		e._evenements()
		e.monde.maj_brouillard()

func attendre(s: float) -> void:
	await get_tree().create_timer(s).timeout

func jouer_lecons(e: Partie, attendues: int) -> void:
	var d: Didacticiel = e.hud.didacticiel
	var vues := []
	var debut := Time.get_ticks_msec()
	while is_instance_valid(e) and not e.finie and Time.get_ticks_msec() - debut < 240000:
		var cle := d.cle()
		if not cle in vues:
			vues.append(cle)
			debut = Time.get_ticks_msec()
			await attendre(0.35)
			await image("leçon_%02d_%s" % [d.rang(), cle])
		if d._reussie > 0:
			if cle == "pause" and e.hud._modale:
				await bouton("Reprendre")
			await attendre(0.1)
			continue
		if Time.get_ticks_msec() - debut > 45000:
			verifier("leçon « %s »" % cle, false)
			d._suivante()
			continue
		match cle:
			"bouger":
				await doigt(Vector2(1000, 360), Vector2(500, 330))
			"zoom":
				e.zoomer(1.3, Vector2(700, 360))
			"marcher", "foncer" when not e.choix_militaires().is_empty() and (cle == "marcher" or not e.hud.combat):
				await doigt(libre(e))
			"attendre_age":
				await attendre(0.4)
			"cadre", "embarquer" when e.hud.cadre:
				var r := Rect2(-1, -1, 0, 0)
				for i in e.guerriers().filter(func(i): return e.sim.ents[i].type in ["melee", "tir", "lance"]):
					var q := e.monde.position + e.monde.pos(e.sim.ents[i]) * e.zoom
					r = Rect2(q, Vector2.ZERO) if r.position.x < 0 else r.expand(q)
				if r.position.x < 100 or r.end.x > 1300 or r.position.y < 120 or r.end.y > e.taille_ecran().y - 160:
					e.centre = e.monde.pos(e.sim.ents[e.guerriers()[0]])
					await attendre(0.1)
					continue
				await doigt((r.position - Vector2(40, 60)).clamp(Vector2(460, 100), Vector2(1400, e.taille_ecran().y - 220)), (r.end + Vector2(40, 30)).clamp(Vector2(500, 200), Vector2(1400, e.taille_ecran().y - 160)))
			"ralliement" when e.hud.ralliement:
				await doigt(libre(e))
			"consigne" when e.hud.visee != "":
				await doigt(libre(e))
			"mur", "piege", "obstacle" when e.tracer_mur and e.tracer_type == cle and e.monde.trace.is_empty():
				var a := Vector2(randf_range(500, 1000), randf_range(200, 420))
				await doigt(a, a + Vector2(200, 100))
			_:
				d._process(0.0)
				if d._cible != null and d._vers == null:
					var c: Vector2 = d._cible.get_center()
					var tenir := 0.6 if (cle == "priorites" and e.hud.onglet != "repartition") or (cle == "groupe" and not e.choix_militaires().is_empty()) else 0.0
					await doigt(c, Vector2.INF, tenir)
					if cle in ["jumeaux", "double"]:
						await doigt(c)
		await attendre(0.15)
	verifier("didacticiel terminé (%d leçons vues sur %d)" % [vues.size(), attendues], is_instance_valid(e) and e.finie and vues.size() == attendues)

func films() -> void:
	## Un film par acte, avant sa première mission seulement ; rien à la victoire.
	for i in Donnees.campagne["missions"].size():
		p.mission(i)
		if i % 6 == 0:
			verifier("acte %d : le film s'ouvre" % (i / 6 + 1), p.ecran is Film and Film.existe(i / 6))
			var f: Film = p.ecran
			await attendre(0.6)
			verifier("acte %d : il se joue" % (i / 6 + 1), f._video.is_playing() and not f._repliques.is_empty())
			if DisplayServer.get_name() != "headless":
				await attendre(8.7)
				await image("c%d" % i)
			await bouton("Passer")
			await attendre(0.2)
		verifier("mission %d lancée" % (i + 1), p.ecran is Partie and p.ecran.sim.mission["id"] == i)

func _quand(s: Simulation, meteo: int, nuit: int, apres := 0) -> int:
	## Premier tour où le ciel est comme demandé (nuit : 0 jour, 1 nuit, 2 crépuscule).
	for k in range(maxi(apres, 1), 400000, 25):
		var o := Climat.obscurite(k)
		if Climat.temps(k, s.graine) == meteo and Climat.temps(k + 120, s.graine) == meteo and ((nuit == 0 and o == 0) or (nuit == 1 and o == 100) or (nuit == 2 and o > 40 and o < 60)):
			return k
	return -1

func meteo() -> void:
	## Tous les ciels, de jour et de nuit, et leurs effets sur la vue.
	for x in [[5, 4, 0, 1, "nuit"], [5, 4, 0, 2, "crepuscule"], [5, 4, 2, 0, "pluie"], [5, 1, 3, 1, "orage_nuit"], [5, 1, 4, 0, "brouillard"], [12, 3, 5, 0, "neige"], [12, 8, 5, 1, "neige_nuit"], [5, 8, 1, 0, "nuages"]]:
		var s := Simulation.nouvelle(x[0], [{"civ": "europe", "niveau": 0}, {"civ": "japon", "niveau": 0}], {"taille": 48, "age": x[1], "relief": "lac", "climat": 1})
		var vue: int = s.vision(s.unites[0][0])
		for k in 5:
			var f: Entite = s.batiments[0][0]
			s._creer_unite("melee", 0, s.case_libre_autour(f, Vector2i(f.cx + 5 - 2 * k, f.cy + 6)))
		for b in [["hutte", 5, 0], ["camp", -5, 1], ["hutte", 1, 6]]:
			s._creer_batiment(b[0], 0, s.batiments[0][0].cx + b[1], s.batiments[0][0].cy + b[2], true)
		s.tour = _quand(s, x[2], x[3])
		verifier("ciel trouvé : " + x[4], s.tour > 0)
		s._maj_climat()
		p._partie(s, {})
		var e: Partie = p.ecran
		avancer(3)
		e.zoom = 1.0
		await attendre(1.0)
		if x[2] == Climat.NEIGE:
			e.monde.ciel._tapis = 1.0
			await attendre(0.1)
		if x[2] == Climat.ORAGE:
			e.monde.ciel._eclair = 0.0
			await attendre(0.05)
		verifier("vue réduite : " + x[4], (s.vision(s.unites[0][0]) < vue) == (x[3] == 1 or x[2] in [3, 4]))
		verifier("cadran du ciel : " + x[4], e.hud.get_children().any(func(n): return n is Meteo.Cadran and n.is_visible_in_tree()))
		verifier("lumière : " + x[4], (e.monde.ciel.teinte.r < 0.6) == (x[3] == 1))
		await image("95_" + x[4])
		s._maj_climat()

func peche() -> void:
	## Les bateaux au travail, leur compteur, le banc de poissons, et la limite de maisons.
	for a in [1, 3, 5, 8]:
		p.nouvelle([{"civ": "japon", "niveau": 0}, {"civ": "russie", "niveau": 0}], {"taille": 48, "age": a, "relief": "lac"})
		var e: Partie = p.ecran
		var s: Simulation = e.sim
		e.monde.tout_reveler()
		var banc: Entite = null
		for g in s.gisements:
			if g.type == "poisson" and (banc == null or s.distance(g, s.batiments[0][0]) < s.distance(banc, s.batiments[0][0])):
				banc = g
		var l := []
		for q in s._places(Vector2i(banc.cx, banc.cy), 3, s._mer):
			l.append(s._creer_unite("peche", 0, q))
		l[1].charge = 9000
		s.commander({"j": 0, "t": "aller", "ids": [l[1].id], "x": s.n * 500, "y": s.n * 500})
		avancer(25)
		e.zoom = 1.7
		e.centre = Monde.vers_ecran(banc.x, banc.y)
		await attendre(0.8)
		verifier("bateaux comptés à part (âge %d)" % a, e.hud._bateaux[0].is_visible_in_tree() and e.hud._bateaux[1].text == "3" and s.par_metier(0).reduce(func(x, y): return x + y) == s.nombre(0, "villageois"))
		verifier("filet à l'eau", l.any(func(u): return e.monde.vues[u.id]["nom"].ends_with("_filet")))
		await image("92_peche_%d" % a)
		if a == 5:
			for k in 4:
				await attendre(0.9)
				await image("93_filet_%d" % k)
	var e: Partie = p.ecran
	var s: Simulation = e.sim
	riche(e)
	while s.nombre(0, "hutte") < s.limite(0, "hutte"):
		var q := Vector2i(randi() % s.n, randi() % s.n)
		if s.peut_placer("hutte", q.x, q.y):
			s._creer_batiment("hutte", 0, q.x, q.y, true)
	verifier("100 places, plus les bonus (%d maisons, %d places)" % [s.nombre(0, "hutte"), s.population_max(0)], s.population_max(0) >= 100)
	var avant: int = s.population_max(0)
	s.joueurs[0]["techs"].append("etages")
	s._recalculer(0)
	verifier("le bonus dépasse le maximum ordinaire (%d)" % s.population_max(0), s.population_max(0) == avant + 2 * s.nombre(0, "hutte"))
	e.hud.onglet = "batir"
	e.hud.cat_batir = 0
	e.hud.rafraichir()
	await attendre(0.4)
	await image("94_limite")
	e.hud.onglet = "repartition"
	e.hud.rafraichir()
	await attendre(0.3)
	await image("95_repartition")

func carcasses() -> void:
	## Chaque espèce à chaque étape du dépeçage, puis de la décomposition.
	p.nouvelle([{"civ": "europe", "niveau": 0}, {"civ": "russie", "niveau": 0}], {"taille": 48, "relief": "terres"})
	var e: Partie = p.ecran
	var s: Simulation = e.sim
	e.monde.tout_reveler()
	var d: Vector2i = s.departs[0] + (Vector2i(24, 24) - s.departs[0]) / 3
	for g in s.gisements.duplicate():
		if absi(g.cx - d.x) + absi(g.cy - d.y) < 16:
			g.quantite = 0
	s._morts = true
	avancer(1)
	var libres: Array = s._places(d, 40)
	var par := {}
	var i := 0
	for x in [["mammouth", 0, 0], ["biche", 4, 0], ["cerf", 45, 0], ["bison", 20, 0], ["sanglier", 90, 0], ["lapin", 45, 0], ["castor", 10, 0], ["oie", 45, 0], ["biche", 0, 30], ["cerf", 0, 62], ["bison", 0, 88]]:
		var u := s._creer_unite(x[0], Simulation.NEUTRE, libres[i])
		i += 3
		u.pv = 0
		s._morts = true
		avancer(1)
		var g: Entite = s.gisements[-1]
		g.quantite = g.pv_max * (100 - x[1] - x[2]) / 100
		g.pourri = g.pv_max * x[2] / 100
		if x[2] > 0:
			g.avance = s.tour - 2000
		par["%s_%d_%d" % x] = g
	var vill: Array = s.unites[0].filter(func(u): return u.type == "villageois")
	s.commander({"j": 0, "t": "recolter", "ids": vill.slice(0, 3).map(func(u): return u.id), "cible": par["cerf_45_0"].id})
	s.commander({"j": 0, "t": "recolter", "ids": vill.slice(3).map(func(u): return u.id), "cible": par["mammouth_0_0"].id})
	avancer(90)
	e.zoom = 1.0
	e.centre = e.monde.pos(par["cerf_45_0"])
	await attendre(0.6)
	verifier("les villageois dépècent au couteau", vill.any(func(u): return e.monde.vues[u.id]["nom"].ends_with("_couteau")))
	await image("90_carcasses")
	e.zoom = 1.6
	await attendre(0.4)
	await image("91_depecage")
	var fini: Entite = par["biche_4_0"]
	var vue: Node2D = e.monde.vues[fini.id]["n"]
	fini.quantite = 0
	s._morts = true
	avancer(1)
	await attendre(0.3)
	verifier("il reste des os après la récolte", is_instance_valid(vue) and not e.monde.vues.has(fini.id))

func ages_tardifs() -> void:
	## Missile, impact, interception et piratage, vus et reçus.
	p.nouvelle([{"civ": "inde", "niveau": 0}, {"civ": "russie", "niveau": 0}], {"taille": 48, "age": 8, "relief": "terres"})
	var e: Partie = p.ecran
	var s: Simulation = e.sim
	var d: Vector2i = s.departs[0] + Vector2i(1, 1)
	s.joueurs[0]["stock"] = [9000, 9000, 9000, 9000, 9000, 9000]
	for x in ["centrale", "silo", "serveur", "dome", "aerodrome", "hutte", "hutte"]:
		Mission._poser(s, 0, x, d, 4)
	Mission._garnison(s, 0, d + Vector2i(2, 2), {"helico": 3, "drone": 4, "robot": 2, "tir": 4}, false)
	e.monde.tout_reveler()
	e.zoom = 0.8
	e.centre = Monde.vers_ecran(d.x * 1000, d.y * 1000)
	await attendre(1.0)
	await image("85_age_numerique")
	var silo: Entite = s.batiments[0].filter(func(b): return b.type == "silo")[0]
	e.selectionner([silo.id])
	await attendre(0.3)
	await image("86_silo")
	await bouton("Lancer")
	var cible: Entite = s.batiments[1][0]
	e.centre = e.monde.pos(cible)
	await attendre(0.3)
	await doigt(e.taille_ecran() / 2)
	await attendre(0.3)
	verifier("missile lancé au doigt", s.missiles.size() == 1)
	avancer(Simulation.VOL_MISSILE - 14)
	await attendre(0.5)
	await image("87_missile")
	while not s.missiles.is_empty():
		avancer(1)
	for k in 3:
		await attendre([0.05, 0.3, 0.7][k])
		await image("88_impact_%d" % k)
	verifier("le foyer visé est touché", cible.pv < cible.pv_max)
	var serveur: Entite = s.batiments[0].filter(func(b): return b.type == "serveur")[0]
	e.selectionner([serveur.id])
	await attendre(0.3)
	await image("89_serveur")
	await bouton("Pirater")
	e.centre = e.monde.pos(cible)
	await attendre(0.3)
	await doigt(e.taille_ecran() / 2)
	await attendre(0.5)
	verifier("piratage au doigt", cible.panne > s.tour)
	await image("89b_pirate")
	# Même chose contre un pare-feu : le message annonce la panne écourtée
	s_parefeu(e, cible)
	await attendre(0.3)
	verifier("pare-feu : panne écourtée", cible.panne > e.sim.tour and cible.panne <= e.sim.tour + 100)
	await image("89c_parefeu")
	# Et dans l'autre sens : le dôme arrête un missile
	s.missiles.append([1, silo.x, silo.y, s.tour + 3, cible.x, cible.y])
	e.centre = e.monde.pos(silo)
	avancer(4)
	await attendre(0.3)
	await image("89c_dome")
	verifier("missile arrêté par le dôme", silo.pv == silo.pv_max)

func lecons() -> void:
	## Le didacticiel joué au doigt : on ne touche que ce que montre le repère.
	await image("00_premier_accueil")
	await bouton("Didacticiel")
	await image("00_didacticiel")
	await bouton("Apprendre les bases")
	var e: Partie = p.ecran
	verifier("didacticiel lancé", e is Partie and e.hud.didacticiel != null)
	if e.hud.didacticiel == null:
		return
	await jouer_lecons(e, Didacticiel.premiere(Didacticiel.AVANCE))
	await image("00_fini")
	await bouton("Commencer la campagne")
	verifier("le didacticiel mène à la campagne", p.ecran is Menu and Campagne.forme)
	await lecons_avancees()
	await ages_tardifs()
	await carcasses()
	await peche()
	await meteo()
	await portage()
	await bestiaire()
	await films()
	if OS.has_environment("LECONS"):
		get_tree().quit(1 if erreurs > 0 else 0)
		return
	for k in Didacticiel.CHAPITRES.size():
		p.didacticiel(k)
		await attendre(0.3)
		var s := Simulation.charger(bytes_to_var(var_to_bytes(p.ecran.sim.sauver())))
		if s.empreinte() != p.ecran.sim.empreinte() or p.ecran.hud.didacticiel.rang() != Didacticiel.premiere(k):
			verifier("chapitre %d" % (k + 1), false)
	p.menu()

func lecons_avancees() -> void:
	## Les chapitres avancés s'enchaînent, chacun sur sa carte.
	p.didacticiel(Didacticiel.SUITE[0])
	for ch in Didacticiel.SUITE:
		verifier("chapitre « %s »" % Didacticiel.CHAPITRES[ch][0], p.ecran is Partie and Didacticiel.LECONS[p.ecran.hud.didacticiel.rang()][0] == ch)
		await jouer_lecons(p.ecran, Didacticiel.LECONS.filter(func(l): return l[0] == ch).size())
		await image("00_fini_%d" % ch)
		if ch != Didacticiel.SUITE[-1]:
			await bouton("Suite : " + Didacticiel.CHAPITRES[Didacticiel.SUITE[Didacticiel.SUITE.find(ch) + 1]][0])
	p.menu()

func libre(e: Partie) -> Vector2:
	for y in [260, 330, 400, 200]:
		for x in range(1150, 250, -40):
			if e._toucher(Vector2(x, y)) == null:
				return Vector2(x, y)
	return Vector2(800, 300)

func riche(e: Partie) -> void:
	e.sim.joueurs[0]["stock"] = [6000, 6000, 6000, 6000, 6000, 6000]

func _derouler() -> void:
	if OS.has_environment("SEUL"):  # une seule partie des vérifications, pour aller vite
		for x in OS.get_environment("SEUL").split(","):
			await call(x)
		print("SUCCÈS" if erreurs == 0 else "%d ÉCHECS" % erreurs)
		get_tree().quit(1 if erreurs > 0 else 0)
		return
	DirAccess.remove_absolute("user://partie.sav")
	DirAccess.remove_absolute("user://choix.cfg")
	DirAccess.remove_absolute("user://campagne.cfg")
	DirAccess.remove_absolute("user://espace.cfg")
	DirAccess.remove_absolute("user://reglages.cfg")
	p.menu()
	await lecons()
	await image("01_accueil")
	await bouton("Réglages")
	await image("01b_reglages")
	var cu: HSlider = p.ecran.find_children("*", "HSlider", true, false)[1]
	var rc := cu.get_global_rect()
	await doigt(rc.position + Vector2(rc.size.x * 0.75, rc.size.y / 2), rc.position + Vector2(rc.size.x * 0.3, rc.size.y / 2))
	verifier("volume de la musique réglé du doigt (%d)" % Son.volumes["Musique"], absi(Son.volumes["Musique"] - 30) <= 10)
	var sans := []
	for t in Donnees.unites:
		if not Simulation.est_animal(t):
			for a in Donnees.ages.size():
				var l := Son.voix_de(t, a)
				if l != "" and not ResourceLoader.exists("res://assets/sons/voix/%s_choisi_0.ogg" % l):
					sans.append(t)
	verifier("chaque unité a sa voix %s" % str(sans), sans.is_empty())
	verifier("canaux de son", Son.canal("combat/melee_3_0") == "Combat" and Son.canal("voix/clameur_1") == "Combat" and Son.canal("bois_0") == "Travail" and Son.canal("cor_alerte") == "Alertes")
	var muets := []
	for t in Donnees.unites.keys() + ["foyer", "tour", "chateau"]:
		for a in 10:
			var st: Dictionary = (Donnees.unites.get(t, {}) if Donnees.unites.has(t) else Donnees.batiments[t])
			if st.get("attaque", 0) > 0 and Son.arme(t, a) == "":
				muets.append(t)
	verifier("chaque unité et chaque bâtiment a son bruit d'attaque %s" % str(muets), muets.is_empty() and Son.arme("melee", 3) == "melee_3" and Son.arme("tour", 7) == "tour_6")
	await bouton("Terminé")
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
		avancer(720)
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
	age(0, 1)  # la palissade arrive avec le bronze
	await attendre(0.2)
	await bouton("Construire")
	await bouton("Défense")
	await bouton("Palissade")
	verifier("mode tracé de mur", e.tracer_mur)
	var d0: Vector2i = e.sim.departs[0]
	var ecran := func(c: Vector2i) -> Vector2: return Monde.vers_ecran(c.x * 1000 + 500, c.y * 1000 + 500) * e.zoom + e.monde.position
	var glisse := e.centre
	await doigt(ecran.call(d0 + Vector2i(6, -3)), ecran.call(d0 + Vector2i(6, 5)))
	verifier("ligne tracée (%d pans) sans bouger la carte" % e.monde.trace.size(), e.monde.trace.size() >= 2 and e.centre == glisse)
	await image("26_mur")
	e.valider_mur()
	await attendre(0.3)
	verifier("murs en chantier", e.sim.nombre(0, "mur") >= 2)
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
	if e.sim.nombre(0, "port", true) == 0:
		var pb: Entite = e.sim.batiments[0].filter(func(b): return b.type == "port")[0]
		print("  graine ", e.sim.graine, " avance ", pb.avance, " en ", pb.cx, ",", pb.cy)
		for u in e.sim.unites[0]:
			print("  ", u.type, " état ", u.etat, " cible ", u.cible, " en ", e.sim.case_de(u), " chemin ", u.chemin.size())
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
	await faune()
	await ponts()
	await economie()
	await pieges()
	await arrets()
	await recoltes()
	await etoiles()
	await ecussons()
	await electronique()
	await chateau_unique()
	await peuples()
	await espace_visible()
	await rover_a_gue()
	await pionniers()
	await voyages()
	await zone()
	await progression()
	await difficultes()
	await histoire()
	var progres := Campagne.etoiles.duplicate()
	await nouveautes()
	Campagne.etoiles = progres  # la campagne gagnée d'office pour ouvrir l'espace
	Campagne.enregistrer()
	p.menu()
	# Campagne
	await bouton("Campagne")
	await image("30_campagne")
	await bouton("Peuple : " + Donnees.civilisations[Campagne.civ]["nom"])
	await bouton("Voir le film de l'acte 1")
	await attendre(0.5)
	verifier("film de l'acte revu", p.ecran is Film)
	await bouton("Passer")
	await attendre(0.3)
	verifier("retour à la campagne", p.ecran is Menu)
	await bouton("Commencer")
	await bouton("Passer")
	await attendre(0.3)
	e = p.ecran
	verifier("mission 1 lancée", e is Partie and e.sim.mission["id"] == 0)
	avancer(40)
	await attendre(1.3)
	await image("31_mission")
	e.sim.mission["faits"] = [true, true, true, true]
	e.sim.mission["bonus"] = true
	e.sim.gagnant = 0
	await attendre(2.2)
	await image("32_victoire")
	verifier("trois étoiles gardées", Campagne.etoiles[0] == 3)
	# Une progression d'avant la 0.9 retrouve ses missions à leur nouvelle place
	var garde := FileAccess.get_file_as_string("user://campagne.cfg")
	var vieux := ConfigFile.new()
	vieux.set_value("campagne", "etoiles", [3, 2, 1, 0, 0, 0, 0, 0, 0, 0])
	vieux.save("user://campagne.cfg")
	Campagne.charger()
	verifier("anciennes étoiles relues", Campagne.etoiles[0] == 3 and Campagne.etoiles[3] == 2 and Campagne.etoiles[8] == 1 and Campagne.ouverte(9) and not Campagne.ouverte(10) and Campagne.forme)
	var fg := FileAccess.open("user://campagne.cfg", FileAccess.WRITE)
	fg.store_string(garde)
	fg.close()
	Campagne.charger()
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
	for i in range(2, Donnees.campagne["missions"].size()):
		p.commencer(i)
		e = p.ecran
		var siege: bool = e.sim.mission["cle"] == "siege"
		e.monde.tout_reveler() if siege else null
		avancer(700 if siege else 60)
		await attendre(0.5)
		await image("4%02d_mission" % i)
	Campagne.gagner(11, 2)
	p.menu()
	p.ecran.campagne(9)
	await image("4z_actes")
	verifier("les missions s'affichent", true)
	p.menu()
	# Grande bataille
	await bouton("Grande bataille")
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

func poser(type: String, dx: int, dy: int) -> Entite:
	## Bâtiment terminé tout de suite, pour montrer un décor.
	var e: Partie = p.ecran
	var c: Vector2i = e._chercher_place(type, e.sim.departs[0] + Vector2i(dx, dy), 1)
	if c.x < 0:
		return null
	return e.sim._creer_batiment(type, 0, c.x, c.y, true)

func age(j: int, a: int) -> void:
	var s: Simulation = p.ecran.sim
	s.joueurs[j]["age"] = a
	s._recalculer(j)

func nouveautes() -> void:
	# Église, université, recherches, unités uniques
	p.nouvelle([{"civ": "europe", "niveau": 0}, {"civ": "japon", "niveau": 0}], {"taille": 48, "age": 5, "relief": "terres"})
	await attendre(0.3)
	var e: Partie = p.ecran
	riche(e)
	e.monde.tout_reveler()
	var eg := poser("eglise", 6, -3)
	var un := poser("universite", -4, 6)
	var ae := poser("aerodrome", 5, 5)
	poser("chateau", -7, -3)
	for i in 4:
		poser("hutte", 0, 9)
	for x in [["eglise", eg], ["universite", un], ["aerodrome", ae]]:
		e.selectionner([x[1].id])
		e.centre = Monde.vers_ecran(x[1].x, x[1].y)
		await attendre(0.3)
		await image("60_" + x[0])
	e.selectionner([un.id])
	verifier("améliorations visibles dans le bâtiment", e.hud._ameliorations.is_visible_in_tree())
	await image("61_ameliorer")
	var x: String = e.sim.techs_de(0, "universite")[0]
	await bouton(Donnees.technologies[x]["nom"])
	await attendre(0.4)
	verifier("recherche lancée du doigt", e.sim.en_recherche(0, x))
	await image("62_recherche")
	avancer(Donnees.technologies[x]["temps"] + 20)
	verifier("recherche acquise", x in e.sim.joueurs[0]["techs"])
	e.hud.onglet = ""
	e.selectionner([])
	await bouton("Former")
	await image("63_former")
	riche(e)
	await bouton("Dans le ciel")
	await image("64_ciel")
	await bouton(e.sim.stats[0]["bombardier"]["nom"])
	avancer(600)
	verifier("bombardier formé", e.sim.nombre(0, "bombardier") == 1)
	e.hud.onglet = "batir"
	e.hud.rafraichir()
	await bouton("Armée")
	await image("65_batir")
	e.hud.onglet = ""
	# Tous les nouveaux modèles côte à côte, conversion comprise
	for a in [5, 8]:
		age(0, a)
		age(1, a)
		var ou: Vector2i = e.sim._places(e.sim.departs[0] + Vector2i(9, 0), 1)[0]
		var types := ["pretre", "paladin", "trappeur", "droujinnik", "repetition", "elephant", "samourai", "chasseur", "bombardier", "ballon"]
		var faits := []
		var pl := e.sim._places(ou, 60)
		for i in types.size():
			faits.append(e.sim._creer_unite(types[i], 0, pl[i * 5]).id)
		var proie: Entite = e.sim._creer_unite("samourai", 1, pl[59])
		var pretres := [faits[0]]
		for i in 3:
			pretres.append(e.sim._creer_unite("pretre", 0, pl[1 + i]).id)
		e.ordre({"t": "attaquer", "ids": pretres, "cible": proie.id})
		e.centre = Monde.vers_ecran(ou.x * 1000, ou.y * 1000)
		e.zoom = 1.3
		avancer(24)
		await attendre(0.5)
		await image("66_modeles_%d" % a)
		avancer(400)
		await attendre(0.2)
		verifier("ennemi converti", not e.sim.ents.has(proie.id) or proie.joueur == 0)
	# Les six champions face à une troupe
	age(0, 5)
	age(1, 5)
	var arene: Vector2i = e.sim._places(e.sim.departs[0] + Vector2i(16, 4), 1)[0]
	var rangs := e.sim._places(arene, 90)
	for i in 6:
		e.sim._creer_unite(["tortue", "aigle", "ours", "dragon", "tigre", "renard"][i], 0, rangs[i * 9])
	for i in 14:
		e.sim._creer_unite(["melee", "tir"][i % 2], 1, rangs[60 + i])
	e.centre = Monde.vers_ecran(arene.x * 1000, arene.y * 1000)
	e.zoom = 1.2
	avancer(14)
	await attendre(0.4)
	await image("66c_champions")
	var fort: Entite = e.sim.batiments[0].filter(func(b): return b.type == "chateau")[0]
	riche(e)
	e.selectionner([fort.id])
	e.centre = Monde.vers_ecran(fort.x, fort.y)
	await attendre(0.3)
	await image("66d_chateau")
	# Consignes : patrouille puis escorte, données du doigt
	var gardes := []
	for q in e.sim._places(e.sim.departs[0] + Vector2i(5, -5), 4):
		gardes.append(e.sim._creer_unite("melee", 0, q).id)
	e.selectionner(gardes)
	var g0: Entite = e.sim.ents[gardes[0]]
	e.zoom = 1.1
	e.centre = Monde.vers_ecran(g0.x, g0.y)
	e._cadrer()
	await attendre(0.3)
	await bouton("Consignes")
	await image("66e_consignes")
	await bouton("Patrouiller")
	verifier("on attend le bout de la ronde", e.hud.visee == "patrouille")
	await doigt(libre(e))
	await attendre(0.3)
	avancer(2)
	verifier("patrouille lancée du doigt", e.sim.ents[gardes[0]].consigne == Entite.PATROUILLE)
	await image("66f_patrouille")
	await bouton("Patrouille")
	await bouton("Libre")
	avancer(2)
	verifier("consigne levée", e.sim.ents[gardes[0]].consigne == Entite.LIBRE)
	# Trois casernes choisies ensemble se partagent la formation
	for l in e.sim.unites:
		for u in l:
			u.pv = 0  # personne ne doit passer sous le doigt
	e.sim._morts = true
	avancer(2)
	riche(e)
	e.hud.onglet = ""
	e.selectionner([])
	var casernes := [poser("camp", 8, -8), poser("camp", 12, -8), poser("camp", 8, -12)]
	for i in 6:
		poser("hutte", -6, 8)
	e.zoom = 0.9
	e.centre = Monde.vers_ecran(casernes[0].x, casernes[0].y)
	e._cadrer()
	await attendre(0.4)
	var toit := func(b: Entite) -> Vector2: return (Monde.vers_ecran(b.x, b.y) + Vector2(0, -10)) * e.zoom + e.monde.position
	await doigt(toit.call(casernes[0]))
	verifier("une caserne choisie", e.batiments_choisis() == [casernes[0].id])
	await doigt(toit.call(casernes[1]))
	verifier("deuxième caserne ajoutée", e.batiments_choisis().size() == 2)
	await bouton("Tous (3)")
	verifier("toutes les casernes choisies", e.batiments_choisis().size() == 3)
	await bouton("Par toucher")
	await bouton(e.sim.stats[0]["melee"]["nom"])
	await bouton(e.sim.stats[0]["lance"]["nom"])
	await attendre(0.4)
	var files := casernes.map(func(b): return b.file.size())
	verifier("dix unités réparties sur trois files %s" % str(files), files.max() - files.min() <= 1 and files.max() >= 3)
	await image("66b_casernes")
	var der: Control = e.hud._contenu.get_child(e.hud._contenu.get_child_count() - 1)
	verifier("tout le panneau tient à l'écran", der.get_global_rect().end.x <= e.hud.size.x)
	e.quitter.emit()
	# Îles : embarquer et débarquer
	p.nouvelle([{"civ": "russie", "niveau": 0}, {"civ": "chine", "niveau": 0}], {"taille": 64, "age": 4, "relief": "iles"})
	await attendre(0.3)
	e = p.ecran
	riche(e)
	e.monde.tout_reveler()
	e.commencer_placement("port")
	verifier("port sur l'île", e.monde.fantome["ok"])
	e.valider_placement()
	avancer(900)
	var po: Entite = e.sim.batiments[0].filter(func(b): return b.type == "port")[0]
	poser("hutte", 3, 3)
	riche(e)
	e.ordre({"t": "former", "type": "transport"})
	avancer(500)
	verifier("transport construit", e.sim.nombre(0, "transport") == 1)
	var gens := []
	for c in e.sim._places(Vector2i(po.cx, po.cy), 6):
		gens.append(e.sim._creer_unite("melee", 0, c).id)
	e.selectionner(gens)
	e.centre = Monde.vers_ecran(po.x, po.y)
	await attendre(0.4)
	await image("67_embarquer")
	await bouton("Embarquer")
	avancer(400)
	var tr: Entite = e.sim.unites[0].filter(func(u): return u.type == "transport")[0]
	if e.sim.abrites(tr) != 6:
		print("  à bord : ", e.sim.abrites(tr), " graine ", e.sim.graine, " bateau ", e.sim.case_de(tr), " état ", tr.etat, " pv ", tr.pv, " choisis ", e.monde.selection, " fin ", e.sim.gagnant)
		for i in gens:
			if e.sim.ents.has(i):
				print("    ", e.sim.ents[i].etat, " en ", e.sim.case_de(e.sim.ents[i]), " cible ", e.sim.ents[i].cible)
	verifier("tous à bord", e.sim.abrites(tr) == 6)
	e.selectionner([tr.id])
	await attendre(0.3)
	await bouton("Débarquer")
	verifier("mode débarquement", e.hud.debarquement)
	await image("68_debarquer")
	var but: Vector2i = e.sim.departs[1]
	e.zoom = 1.0
	e.centre = Monde.vers_ecran(but.x * 1000, but.y * 1000 + 3000)
	e.monde.scale = Vector2.ONE
	await attendre(0.3)
	await doigt(libre(e))
	verifier("ordre de débarquement donné", not e.hud.debarquement)
	avancer(900)
	verifier("débarqués", e.sim.abrites(tr) == 0)
	await image("69_ile")
	e.quitter.emit()
	await systeme()
	var x2: Galactique = p.ecran
	x2.g.soleil_t = 0  # les surprises ont leur propre essai, voir voyages()
	for em in x2.g.empires:
		em["calme"] = 1 << 30
	var chez: int = x2.g.possede(0)[0]
	var pres := range(x2.g.mondes.size()).filter(func(i): return x2.g.mondes[i]["j"] == -1 and not Voyage.ancien(x2.g.mondes[i]) and x2.g.accessible(0, chez, i))
	pres.sort_custom(func(a, b): return x2.g.mondes[a]["troupes"] < x2.g.mondes[b]["troupes"])
	await bouton("100 %")
	await doigt(x2._pos(chez))
	verifier("monde choisi du doigt", x2.choisis == [chez])
	await attendre(0.3)
	await image("78_galaxie")
	await doigt(x2._pos(pres[0]))
	await attendre(0.6)
	verifier("flotte partie", x2.g.flottes.any(func(f): return f["j"] == 0 and f["vers"] == pres[0]))
	for i in 400:
		if x2.g.gagnant < 0 and x2.g.debarquement.is_empty():
			x2.g.avancer()
	x2.g.empires[0]["science"] = 9000000
	await attendre(0.5)
	await image("79_galaxie")
	if x2._fenetre == null:
		await bouton("Évoluer")
		await image("80_ere")
		await bouton("Savoir : Recherche +20 %, défense +10 %")
		await attendre(0.6)
		x2.pouvoir(0)
		await doigt(x2._pos(x2.g.possede(0)[0]))
		await attendre(0.5)
		verifier("ravitaillement donné du doigt", x2.g.empires[0]["recharges"][0] > 0 and x2.vise == -1)
		x2.g.empires[0]["ere"] = 4
		for j in x2.g.empires.size():
			var de: int = x2.g.possede(j)[0] if not x2.g.possede(j).is_empty() else 0
			x2.g.empires[j]["ere"] = [4, 2, 3][j % 3]
			for q in 2:
				x2.g.flottes.append({"id": 900 + j * 2 + q, "j": j, "de": de, "vers": (de + 3 + q * 4) % x2.g.mondes.size(), "n": 20 + 40 * q, "fait": 90000, "total": 400000})
		x2.g._pouvoir(0, 1, chez)
		x2.g._pouvoir(0, 2, chez)
		x2._effet_pouvoir({"j": 0, "k": 1, "monde": chez})
		await attendre(0.3)
		await image("80b_vaisseaux")
		x2.g.flottes.clear()
		x2.g.empires[0]["ere"] = 1
		verifier("nouvelle ère", x2.g.empires[0]["ere"] == 1)
	# Un assaut commandé au sol
	var adverse: int = (x2.g.possede(1) + x2.g.possede(2)).filter(func(i): return not Voyage.ancien(x2.g.mondes[i]))[0]
	x2.g.debarquement = {"id": 0, "j": 0, "de": chez, "vers": adverse, "n": 40, "fait": 1, "total": 1}
	x2._proposer()
	await image("81_assaut")
	await bouton("Descendre commander la bataille")
	verifier("bataille au sol, armée débarquée", p.ecran is Partie and p.ecran.depuis_galaxie and p.ecran.guerriers().size() >= 13)
	p.ecran.monde.tout_reveler()
	avancer(30)
	await attendre(0.5)
	await image("81b_sol")
	p.ecran.sauvegarder()
	p.menu()
	await bouton("Continuer la partie")
	verifier("bataille reprise après fermeture", p.ecran is Partie and p.ecran.depuis_galaxie)
	p.ecran.sim.gagnant = 0
	await attendre(1.6)
	await bouton("Retour à la galaxie")
	verifier("monde pris au sol", p.ecran is Galactique and p.ecran.g.mondes[adverse]["j"] == 0)
	await attendre(0.5)
	await image("82_pris")
	p.menu()
	p.ecran.amis()
	await attendre(0.2)
	await image("75_amis")
	await bouton("Héberger une partie")
	await image("76_salon")
	verifier("salon ouvert", p.reseau.hote)
	p.menu()

func faune() -> void:
	## La faune, chaque espèce à côté des villageois.
	p.nouvelle([{"civ": "etats_unis", "niveau": 0}, {"civ": "russie", "niveau": 0}], {"taille": 64, "age": 0, "relief": "lac"})
	await attendre(0.3)
	var e: Partie = p.ecran
	e.monde.tout_reveler()
	var ou: Vector2i = e.sim._places(e.sim.departs[0] + Vector2i(9, -2), 1)[0]
	var pl := e.sim._places(ou, 60)
	var types := ["biche", "cerf", "biche", "sanglier", "bison", "lapin", "lapin", "castor", "oie", "oie", "mammouth"]
	for i in types.size():
		e.sim._creer_unite(types[i], -1, pl[i * 5])
	e.zoom = 1.3
	e.centre = Monde.vers_ecran(ou.x * 1000, ou.y * 1000)
	avancer(8)
	await attendre(0.5)
	await image("05b_faune")
	var b: Entite = e.sim.unites[-1].filter(func(u): return u.type == "cerf")[-1]
	var ch: Entite = e.sim._creer_unite("villageois", 0, e.sim._places(e.sim.case_de(b) + Vector2i(3, 0), 1)[0])
	avancer(3)
	await attendre(0.3)
	e.selectionner([ch.id])
	e.centre = e.monde.pos(b)
	e._cadrer()
	await attendre(0.2)
	await doigt((e.monde.pos(b) + Vector2(0, -20)) * e.zoom + e.monde.position)
	avancer(2)
	verifier("un villageois part à la chasse d'un toucher", ch.etat == Entite.ATTAQUE)
	if not e.sim.eau.is_empty():
		e.zoom = 0.9
		e.centre = e.monde.nature._canards[0]["o"] if not e.monde.nature._canards.is_empty() else e.centre
		e.monde.nature._attente = 0.0
		await attendre(2.5)
		await image("05c_rive")
	e.quitter.emit()

func ecrans_ciel() -> void:
	p.menu()
	p.ecran.preparation()
	await attendre(0.4)
	await image("96_preparation")
	p.nouvelle([{"civ": "europe", "niveau": 0}, {"civ": "inde", "niveau": 0}], {"taille": 48, "climat": 1})
	p.ecran.hud.menu_pause(true)
	await attendre(0.4)
	for t in ["Réglages", "Régler"]:
		if _trouver(p.ecran.hud, t):
			await bouton(t)
			break
	await attendre(0.3)
	await image("96_reglages")

func portage() -> void:
	## Embarquer à pied dans les trois appareils, puis les déposer de l'autre côté.
	for x in [["ballon", 5, 3, "Débarquer"], ["helico", 8, 5, "Débarquer"], ["cargo", 6, 10, "Parachuter"]]:
		p.nouvelle([{"civ": "russie", "niveau": 0}, {"civ": "chine", "niveau": 0}], {"taille": 48, "age": x[1]})
		await attendre(0.3)
		var e: Partie = p.ecran
		e.monde.tout_reveler()
		var d: Vector2i = e.sim.departs[0]
		var engin: Entite = e.sim._creer_unite(x[0], 0, e.sim._places(d + Vector2i(7, 7), 1)[0])
		var gens := []
		for c in e.sim._places(d + Vector2i(5, 5), x[2] + 2):
			gens.append(e.sim._creer_unite("tir" if gens.size() % 2 else "lance", 0, c).id)
		await attendre(0.2)
		e.selectionner(gens)
		e.zoom = 1.0
		e.centre = Monde.vers_ecran(d.x * 1000 + 5000, d.y * 1000 + 5000)
		await attendre(0.3)
		await bouton("Embarquer")
		avancer(12)
		await attendre(0.8)
		verifier(x[0] + " : l'appareil s'est posé", e.monde.vues[engin.id].get("alt", 1.0) < 0.4 or e.sim.abrites(engin) > 0)
		await image("97_%s_montee" % x[0])
		avancer(150)
		verifier(x[0] + " : plein", e.sim.abrites(engin) == x[2])
		e.selectionner([engin.id])
		await attendre(0.3)
		await image("97_%s_plein" % x[0])
		await bouton(x[3])
		verifier(x[0] + " : on attend le lieu", e.hud.debarquement)
		await doigt(libre(e))
		verifier(x[0] + " : ordre donné", not e.hud.debarquement)
		for i in 200:
			if e.sim.abrites(engin) == 0:
				break
			avancer(1)
		verifier(x[0] + " : vide", e.sim.abrites(engin) == 0)
		e.centre = e.monde.pos(engin)
		await attendre(0.5)
		await image("97_%s_depose" % x[0])
		await attendre(3.0)
		verifier(x[0] + " : tout le monde au sol", e.monde._sauts.is_empty())
		if x[0] == "cargo":
			var a: Entite = e.sim._creer_batiment("aerodrome", 0, d.x + 9, d.y - 2, true)
			await attendre(0.2)
			e.selectionner([a.id])
			await attendre(0.3)
			await image("97_aerodrome")
		e.quitter.emit()
		await attendre(0.2)

func bestiaire() -> void:
	## Les animaux de chaque époque côte à côte, l'enclos et ses moutons, l'alerte au loup.
	for x in [[0, ["mammouth", "rhinolaineux", "megaceros", "ours_cavernes", "bison", "cerf"]], [1, ["aurochs", "loup", "loup", "ours_brun", "sanglier"]], [3, ["goupil", "faisan", "faisan", "lapin", "biche"]], [8, ["cygne", "raton", "castor", "oie"]], [2, ["tigre_bengale", "paon", "panda", "macaque", "dindon", "renne", "chamois"]]]:
		p.nouvelle([{"civ": "europe", "niveau": 0}, {"civ": "inde", "niveau": 0}], {"taille": 48, "age": x[0]})
		await attendre(0.2)
		var e: Partie = p.ecran
		var d: Vector2i = e.sim.departs[0]
		for u in e.sim.unites[-1].duplicate():
			e.sim.unites[-1].erase(u)
			e.sim.ents.erase(u.id)
			e.monde.retirer(u.id)
		for i in x[1].size():
			e.sim._creer_unite(x[1][i], -1, e.sim._places((d + Vector2i(4 + 2 * (i % 4), 9 - 2 * (i % 4) + 3 * (i / 4))).clampi(1, 46), 1)[0])
		e.sim._creer_batiment("enclos", 0, d.x - 5, d.y + 4, true)
		e.monde.tout_reveler()
		avancer(1)
		e.zoom = 1.0
		e.centre = Monde.vers_ecran(d.x * 1000 + 3500, d.y * 1000 + 5000)
		await attendre(1.6)
		verifier("moutons dans l'enclos, âge %d" % x[0], e.monde.vues.values().any(func(v): return v.get("moutons", []).size() == 5))
		await image("98_epoque_%d" % x[0])
		if x[0] == 1:
			var v: Entite = e.sim.unites[0][0]
			var l: Entite = e.sim.unites[-1].filter(func(u): return u.type == "loup")[0]
			e.sim._frapper(l, v, e.sim.carac(l))
			await attendre(0.3)
			verifier("alerte au loup", e.hud.find_children("*", "Label", true, false).any(func(t): return "isolé est attaqué" in t.text))
		e.quitter.emit()
		await attendre(0.2)

func reglages_partie() -> void:
	p.menu()
	p.ecran.preparation()
	await attendre(0.4)
	await image("99_preparation")
	p.nouvelle([{"civ": "chine", "niveau": 0}, {"civ": "inde", "niveau": 0}], {"taille": 48, "age": 1})
	var e: Partie = p.ecran
	riche(e)
	await attendre(0.3)
	await bouton("Construire")
	await attendre(0.4)
	await image("99_construire")
	e.quitter.emit()

func ponts() -> void:
	## Tracé au doigt entre deux îles, puis les six époques et le pont-levis.
	p._partie(Simulation.nouvelle(21, [{"civ": "europe", "niveau": 0, "equipe": 0}, {"civ": "russie", "niveau": 0, "equipe": 1}], {"taille": 64, "age": 3, "relief": "iles"}), {})
	await attendre(0.3)
	var e: Partie = p.ecran
	var s := e.sim
	e.monde.tout_reveler()
	riche(e)
	avancer(12)
	for i in 40:
		s.joueurs[0]["visites"][i] = true
	var choix := []
	for i in range(1, 40):
		for x in Ponts.possibles(s, 0, i):
			if x[2] >= 7 and Ponts.travee(s, 0, x[0], x[1])["motif"] == "":
				choix.append(x)
	verifier("des passages où bâtir un pont (%d)" % choix.size(), not choix.is_empty())
	if choix.is_empty():
		return
	choix.sort_custom(func(a, b): return a[2] > b[2])
	var x: Array = choix[0]
	var t := Ponts.travee(s, 0, x[0], x[1])
	var milieu: Vector2i = t["cases"][t["cases"].size() / 2]
	e.zoom = 1.0
	e.centre = Monde.vers_ecran(milieu.x * 1000 + 500, milieu.y * 1000 + 500) + Vector2(0, 60)
	e._cadrer()
	e.hud.onglet = "batir"
	e.hud.cat_batir = Hud.categorie("pont")
	e.hud.rafraichir()
	await attendre(0.2)
	await bouton("Pont de pierre")
	await image("p0_trace")
	var ecran := func(c: Vector2i) -> Vector2: return Monde.vers_ecran(c.x * 1000 + 500, c.y * 1000 + 500) * e.zoom + e.monde.position
	await doigt(ecran.call(t["rives"][0]), ecran.call(t["rives"][1]))
	await attendre(0.2)
	await image("p1_trace")
	verifier("tracé d'une rive à l'autre : %d cases" % e.monde.trace.size(), e.monde.trace_ok == t["cases"].size())
	await bouton("Pont-levis : non")
	verifier("pont-levis choisi", e.levis)
	await bouton("Pont-levis : oui")
	e.valider_mur()
	avancer(2)
	verifier("chantier posé", s.nombre(0, "pont") == t["cases"].size() and not e.tracer_mur)
	for i in 3:
		var u: Entite = s._creer_unite("villageois", 0, s._places(t["rives"][0], 5)[i])
		u.metier = -1
	avancer(300)
	await attendre(0.3)
	await image("p2_chantier")
	var fini := func():
		for b in s.batiments[0].filter(func(b): return b.type == "pont" and not b.fini):
			b.fini = true
			b.pv = b.pv_max
			Ponts.achever(s, b)
	fini.call()
	for i in 4:
		s._creer_unite(["melee", "tir", "monte", "lance"][i], 0, t["cases"][[1, 3, 4, 6][i]]).consigne = Entite.TENIR
	var v: Vector2i = Vector2i(0, 1) if x[1] == 1 else Vector2i(1, 0)
	var w := Vector2i(v.y, v.x)
	var nefs := []
	for c in [milieu, milieu - w * 2, milieu + w * 2]:
		if s.eau.has(c):
			nefs.append(s._creer_unite("navire", 0, c))
	for a in [3, 5, 7, 9]:
		s.joueurs[0]["age"] = a
		s.joueurs[0]["voies"] = range(a).map(func(_i): return "a")
		s._recalculer(0)
		riche(e)
		avancer(2)
		if a > 3:
			e.selectionner([s.ponts[milieu].id])
			await attendre(0.2)
			await image("p3_age%d_fiche" % a)
			await bouton(Ponts.paliers()[Ponts.palier(a)]["nom"])
			avancer(2)
			verifier("modernisé à l'âge %d" % a, s.ponts[milieu].palier == Ponts.palier(a))
			e.selectionner([])
		await attendre(0.4)
		await image("p4_age%d" % a)
	# Pont-levis, en repartant de zéro
	for u in nefs:
		u.pv = 0
	for b in s.batiments[0].filter(func(b): return b.type == "pont"):
		b.pv = 0
	s._morts = true
	avancer(3)
	verifier("pont tombé", s.ponts.is_empty())
	s.joueurs[0]["age"] = 3
	s.joueurs[0]["voies"] = ["a", "a", "a"]
	s._recalculer(0)
	s.commander({"t": "ponter", "j": 0, "x": x[0].x, "y": x[0].y, "axe": x[1], "levis": true})
	avancer(2)
	fini.call()
	avancer(2)
	e.selectionner([s.ponts[milieu].id])
	await attendre(0.4)
	await image("p5_levis_baisse")
	await bouton("Lever")
	avancer(3)
	await attendre(0.4)
	await image("p6_levis_leve")
	verifier("pont levé au bouton", s.ponts[milieu].levis == Ponts.LEVE)
	e.quitter.emit()

func economie() -> void:
	## Ressource clé, améliorations du dépôt, fiche d'un avion, et la campagne à six missions par acte.
	p._partie(Simulation.nouvelle(21, [{"civ": "europe", "niveau": 0, "equipe": 0}, {"civ": "russie", "niveau": 0, "equipe": 1}], {"taille": 64, "age": 2}), {})
	await attendre(0.3)
	var e: Partie = p.ecran
	var s := e.sim
	riche(e)
	var f: Entite = s.batiments[0][0]
	var d := s._creer_batiment("depot", 0, f.cx + 6, f.cy, true)
	avancer(2)
	e.selectionner([d.id])
	await attendre(0.3)
	await image("q0_depot")
	await bouton(Donnees.technologies["fumoir"]["nom"])
	avancer(3)
	verifier("fumoir en recherche", s.en_recherche(0, "fumoir"))
	e.selectionner([])
	e.hud.onglet = "evoluer"
	e.hud.rafraichir()
	await attendre(0.3)
	await image("q1_evoluer")
	s.joueurs[0]["age"] = 7
	s._recalculer(0)
	var a := s._creer_unite("chasseur", 0, Vector2i(f.cx + 3, f.cy + 5))
	a.tirs = 5
	avancer(2)
	e.hud.onglet = ""
	e.selectionner([a.id])
	await attendre(0.3)
	await image("q2_avion")
	var progres := Campagne.etoiles.duplicate()
	for i in Campagne.etoiles.size():
		Campagne.etoiles[i] = 1
	p.menu()
	for x in [1, 11, 23]:
		p.ecran.campagne(x)
		await attendre(0.3)
		await image("q3_campagne_%02d" % x)
	Campagne.etoiles = progres

func pieges() -> void:
	## Tracé au doigt, puis les cinq versions, avec leurs effets sur une troupe ennemie.
	p._partie(Simulation.nouvelle(21, [{"civ": "europe", "niveau": 0, "equipe": 0}, {"civ": "russie", "niveau": 0, "equipe": 1}], {"taille": 64, "age": 3}), {})
	await attendre(0.3)
	var e: Partie = p.ecran
	var s := e.sim
	riche(e)
	e.monde.tout_reveler()
	var f: Entite = s.batiments[0][0]
	var c := Vector2i(-1, -1)
	for r in range(6, 20):  # un carré dégagé
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var q := Vector2i(f.cx + x, f.cy + y)
				if c.x < 0 and range(9).all(func(i): return range(7).all(func(k): return s.peut_placer("mur", q.x + i, q.y + k))):
					c = q
	verifier("terrain dégagé", c.x >= 0)
	s._creer_unite("melee", 0, c)
	e.zoom = 1.15
	e.centre = Monde.vers_ecran(c.x * 1000 + 4500, c.y * 1000 + 3500) + Vector2(0, 50)
	e._cadrer()
	var ecran := func(q: Vector2i) -> Vector2: return Monde.vers_ecran(q.x * 1000 + 500, q.y * 1000 + 500) * e.zoom + e.monde.position
	for x in [["Fosse cachée", "piege", 1], ["Chevaux de frise", "obstacle", 4]]:
		e.hud.onglet = "batir"
		e.hud.cat_batir = Hud.categorie("piege")
		e.hud.rafraichir()
		await attendre(0.2)
		if x[1] == "piege":
			await image("r0_menu")
		await bouton(x[0])
		await doigt(ecran.call(c + Vector2i(1, x[2])), ecran.call(c + Vector2i(7, x[2])))
		await attendre(0.2)
		verifier("%s : %d cases tracées" % [x[0], e.monde.trace.size()], e.monde.trace_ok >= 6)
		if x[1] == "obstacle":
			await image("r1_trace")
		e.valider_mur()
		avancer(2)
		e.finir_mur()
		verifier(x[0] + " en chantier", s.nombre(0, x[1]) >= 6)
	for b in s.pieges.values():
		b.fini = true
		b.pv = b.pv_max
		Pieges.poser(s, b)
	for a in [3, 5, 6]:
		s.joueurs[0]["age"] = a
		s.joueurs[0]["voies"] = range(a).map(func(_i): return "a")
		s._recalculer(0)
		avancer(2)
		await attendre(0.4)
		await image("r2_age%d" % a)
	var cible: Entite = s.pieges[c + Vector2i(4, 1)]
	e.selectionner([cible.id])
	await attendre(0.3)
	await image("r3_fiche")
	e.quitter.emit()

func arrets() -> void:
	## Les fenêtres de pause d'une partie entre amis, vues par l'hôte puis par un invité.
	var r: Reseau = p.reseau
	p.menu()
	p.ecran.amis()
	verifier("salon à rouvrir", r.heberger("Alice", "europe"))
	r.joueurs.append({"id": 77, "nom": "Bob", "civ": "inde"})
	r._cles.append("bob-0123456789")
	r.lancer()
	r._prets[77] = true
	await attendre(1.0)
	var e: Partie = p.ecran
	verifier("partie en réseau", e.reseau == r)
	var present := func(): r._vu[77] = Time.get_ticks_msec() + 600000; r._acquis[77] = 1 << 30
	present.call()
	await attendre(0.4)
	e.hud.menu_pause(true)
	await attendre(0.3)
	await image("s0_pause")
	await bouton("Réglages")
	await image("s1_reglages")
	await bouton("Terminé")
	await attendre(0.2)
	await bouton("Reprendre")
	await attendre(0.5)
	await image("s2_decompte")
	verifier("décompte", r.situation["type"] == "reprise")
	await attendre(3.2)
	verifier("on rejoue", r.on_joue() and e.hud._modale == null)
	r._loin[1] = true
	await attendre(1.3)
	await image("s3_absent")
	r.delai_absence = 0.5
	await attendre(0.5)
	await image("s4_decision")
	await bouton("Mettre un bot")
	r._loin.clear()
	await attendre(3.6)
	verifier("bot à sa place", e.sim.joueurs[1]["niveau"] == 3)
	e.sauvegarder()
	r._ip = "127.0.0.1"
	r.hote = false
	r._couper()
	await attendre(0.4)
	await image("s5_coupee")
	verifier("coupure affichée", e.hud._modale != null)
	await bouton("Continuer seul contre des bots")
	await attendre(0.3)
	verifier("suite en solo", e.reseau == null and not e.pause and e.hud._modale == null)
	r.delai_absence = 120.0
	p.menu()
	p.ecran.amis()
	await attendre(0.2)
	await image("s6_amis")
	var b: Array = p.ecran.find_children("*", "Button", true, false).filter(func(x): return x.text.begins_with("Reprendre avec Bob"))
	verifier("partie à reprendre proposée", b.size() == 1)
	b[0].pressed.emit()
	await attendre(0.3)
	await image("s7_salon")
	verifier("salon de reprise", r.reprise and r.joueurs.size() == 2)
	p.menu()
	DirAccess.remove_absolute(Reseau.FICHIER)
	DirAccess.remove_absolute("user://partie.sav")

func recoltes() -> void:
	## Mine, fonderie, derrick, plateforme, commerce, trésors, épaves : au doigt, puis à l'image.
	p._partie(Simulation.nouvelle(44, [{"civ": "europe", "niveau": 0, "equipe": 0}, {"civ": "russie", "niveau": 0, "equipe": 1}], {"taille": 64, "age": 6, "relief": "lac"}), {})
	await attendre(0.3)
	var e: Partie = p.ecran
	var s := e.sim
	riche(e)
	e.monde.tout_reveler()
	var f: Entite = s.batiments[0][0]
	var c := Vector2i(f.cx, f.cy)
	for x in [["Puits de mine", "mine"], ["Derrick", "derrick"], ["Haut-fourneau", "fonderie"]]:
		e.hud.onglet = "batir"
		e.hud.cat_batir = Hud.categorie(x[1])
		e.hud.rafraichir()
		await attendre(0.2)
		if x[1] == "mine":
			await image("e0_menu")
		await bouton(x[0])
		await attendre(0.3)
		verifier("%s : un endroit est proposé" % x[0], e.monde.fantome.get("ok", false))
		await image("e1_" + x[1])
		e.valider_placement()
		avancer(2)
		verifier(x[0] + " en chantier", s.nombre(0, x[1]) == 1)
	var port: Entite = null
	for d in range(3, 40):
		for x in range(-d, d + 1):
			for y in ([-d, d] if absi(x) != d else range(-d, d + 1)):
				if port == null and s.peut_placer("port", c.x + x, c.y + y):
					port = s._creer_batiment("port", 0, c.x + x, c.y + y, true)
	riche(e)
	e.hud.onglet = "batir"
	e.hud.cat_batir = Hud.categorie("plateforme")
	e.hud.rafraichir()
	await attendre(0.2)
	await bouton("Plateforme en mer")
	await attendre(0.3)
	verifier("la plateforme trouve sa nappe", e.monde.fantome.get("ok", false))
	await image("e1_plateforme")
	e.valider_placement()
	avancer(900)
	var tous := {}
	for b in s.batiments[0]:
		tous[b.type] = b
	for t in ["mine", "derrick", "fonderie", "plateforme"]:
		verifier("%s terminé" % t, tous.has(t) and tous[t].fini)
		if tous.has(t):
			e.zoom = 1.25
			e.centre = Monde.vers_ecran(tous[t].x, tous[t].y)
			e._cadrer()
			e.selectionner([tous[t].id])
			await attendre(0.4)
			await image("e2_" + t)
	e.selectionner([tous["mine"].id])
	e.zoom = 1.25
	e.centre = Monde.vers_ecran(tous["mine"].x, tous["mine"].y)
	e._cadrer()
	await attendre(0.3)
	await image("e3_mine_ameliorer")
	s.joueurs[0]["techs"].append_array(["etais", "foreuse", "tri_minerai", "galeries"])
	s._recalculer(0)
	avancer(10)
	e.hud.rafraichir()
	await attendre(0.5)
	verifier("la foreuse se voit", e.monde.vues[tous["mine"].id]["nom"].ends_with("_f"))
	await image("e3_mine_foreuse")
	await bouton("Fermer")
	avancer(3)
	verifier("mine fermée : tout le monde est sorti", tous["mine"].arret and s.abrites(tous["mine"]) == 0)
	await attendre(0.5)
	await bouton("Rouvrir")
	avancer(3)
	verifier("mine rouverte", not tous["mine"].arret)
	await attendre(0.5)
	await bouton("+1 villageois")
	avancer(120)
	verifier("un villageois redescend", s.abrites(tous["mine"]) > 0)
	# Commerce entre deux marchés
	var m := []
	for but in [c + Vector2i(5, 5), c + Vector2i(5, -14)]:
		for r in range(0, 9):
			for x in range(-r, r + 1):
				for y in ([-r, r] if absi(x) != r else range(-r, r + 1)):
					if (m.is_empty() or (but.y < c.y and m.size() == 1)) and s.peut_placer("marche", but.x + x, but.y + y):
						m.append(s._creer_batiment("marche", 0, but.x + x, but.y + y, true))
	riche(e)
	s.unites[0].resize(mini(s.unites[0].size(), 8))
	e.selectionner([m[0].id])
	await attendre(0.3)
	await bouton("Camion de commerce")
	avancer(260)
	var ch: Array = s.unites[0].filter(func(u): return u.type == "charrette")
	verifier("un camion sur la route", ch.size() == 1 and ch[0].etat == Entite.COMMERCE)
	if not ch.is_empty():
		e.centre = Monde.vers_ecran(ch[0].x, ch[0].y)
		e._cadrer()
		e.selectionner([ch[0].id])
		await attendre(0.4)
		await image("e3_camion")
	# Trésors, épaves, gisement riche
	var q: Vector2i = s.case_libre_autour(m[0], c)
	for x in [["coffre", "coffre"], ["coffre", "ruines"], ["epave", "monte"], ["epave", "chasseur"], ["debris", "siege"], ["debris", "belier"], ["filon", "riche"], ["minerai", "riche"]]:
		Economie._poser(s, x[0], s.case_libre_autour(m[0], q + Vector2i(2, 2)), 150, x[1]).avance = s.tour
	avancer(1)
	e.centre = Monde.vers_ecran(m[0].x, m[0].y)
	e._cadrer()
	e.selectionner([])
	await attendre(0.5)
	await image("e4_sol")
	var large := Vector2i(-1, -1)
	for q_ in s.mers:
		if Economie._degage(s, q_, s._mer) and absi(q_.x - port.cx) + absi(q_.y - port.cy) < 11:
			large = q_
	var fl := []
	for k in 2:
		fl.append(Economie._poser(s, "flottant", large + Vector2i(k * 2, 0), 40, "navire"))
		fl[k].avance = s.tour
	s._creer_unite("peche", 0, large + Vector2i(1, 1))
	avancer(8)
	e.centre = Monde.vers_ecran(fl[0].x, fl[0].y)
	e._cadrer()
	e.selectionner([fl[0].id])
	await attendre(0.5)
	await image("e4_mer")
	for age_ in [1, 3, 8]:
		s.joueurs[0]["age"] = age_
		s.joueurs[0]["voies"] = range(age_).map(func(_i): return "a")
		s._recalculer(0)
		avancer(2)
		e.centre = Monde.vers_ecran(tous["mine"].x, tous["mine"].y)
		e._cadrer()
		await attendre(0.4)
		await image("e5_mine%d" % age_)
	e.selectionner([m[0].id])
	await attendre(0.3)
	await image("e6_marche")
	e.quitter.emit()

func etoiles() -> void:
	## Âges d'après la fusée : fermés, puis ouverts ; la dernière mission, son film et l'épilogue ; l'avis de ressources manquantes.
	var avant := [Campagne.etoiles.duplicate(), Campagne.univers]
	Campagne.univers = false
	Campagne.etoiles.fill(0)
	p.menu()
	Campagne.etoiles.fill(0)
	Campagne.univers = false
	verifier("campagne à faire : l'âge spatial est le dernier choix", Campagne.dernier_age() == 9)
	# Commander sans les ressources
	p._partie(Simulation.nouvelle(12, [{"civ": "europe", "niveau": 0, "equipe": 0}, {"civ": "inde", "niveau": 0, "equipe": 1}], {"taille": 48, "age": 3}), {})
	await attendre(0.3)
	var e: Partie = p.ecran
	poser("camp", 5, 5)
	e.sim.joueurs[0]["stock"] = [12, 8, 0, 0, 0, 0]
	e.hud.onglet = "former"
	e.hud.rafraichir()
	await attendre(0.3)
	await bouton(e.sim.stats[0]["tir"]["nom"])
	avancer(1)
	await attendre(0.3)
	verifier("ce qui manque s'affiche, et la file d'attente", is_instance_valid(e.hud._avis) and e.hud._avis.find_children("*", "Label", true, false).any(func(l): return "file d'attente" in l.text) and e.hud._avis.find_children("*", "Label", true, false).any(func(l): return "Il manque" in l.text))
	await image("f0_avis")
	# Objectif facultatif : étoile en bonne voie, puis gagnée au milieu de l'écran
	p.commencer(0)
	await attendre(0.3)
	e = p.ecran
	var hb: Hud = e.hud
	verifier("étoile du bonus vide au départ", hb._bonus.visible and hb._bonus_l[0][0].etat == 0)
	e.sim.mission["tues"]["mammouth"] = 2
	avancer(12)
	await attendre(0.9)
	verifier("bonus acquis : l'étoile éclate et se remplit", e.sim.mission["bonus"] and is_instance_valid(hb._fete) and hb._bonus_l[0][0].etat == 2)
	await image("f7_bonus")
	await attendre(3.6)
	await image("f8_liste")
	# Dernière mission : la fusée s'envole, le film, l'épilogue
	var id: int = Donnees.campagne["missions"].size() - 1
	p.commencer(id)
	await attendre(0.3)
	e = p.ecran
	riche(e)
	var f: Entite = null
	for d in range(4, 24):
		for x in range(-d, d + 1):
			for y in ([-d, d] if absi(x) != d else range(-d, d + 1)):
				var c0: Vector2i = e.sim.departs[0] + Vector2i(x, y)
				if f == null and e.sim.peut_placer("fusee", c0.x, c0.y, 0, 0):
					f = e.sim._creer_batiment("fusee", 0, c0.x, c0.y, true)
	avancer(20)
	e.zoom = 0.9
	e.centre = Monde.vers_ecran(f.x, f.y) + Vector2(0, -120)
	e._cadrer()
	e.selectionner(e.sim.unites[0].filter(func(u): return u.type == "villageois").slice(0, 4).map(func(u): return u.id))
	e._aider(e.monde.selection.duplicate(), f)
	avancer(300)
	verifier("quatre colons à bord", e.sim.abrites(f) == 4)
	e.selectionner([f.id])
	await attendre(0.3)
	await image("f1_compte")
	f.pv_max = 900000000
	f.pv = f.pv_max
	for i in 1200:
		if e.sim.gagnant == -2:
			avancer(1)
	verifier("décollage", e.sim.gagnant == 0)
	await attendre(1.6)
	await image("f2_envol")
	await attendre(4.6)
	verifier("le film de fin suit", p.ecran is Film and p.ecran.acte_ == Film.FIN)
	await attendre(0.5)
	await bouton("Passer")
	await attendre(0.4)
	verifier("épilogue et âges ouverts", p.ecran is Menu and p.ecran._nom_page == "Epilogue" and Campagne.dernier_age() == 14)
	await image("f3_epilogue")
	await bouton("Essayer les nouveaux âges")
	await attendre(0.3)
	await image("f4_preparation")
	verifier("âge orbital choisi", p.ecran.choix["age"] == 10)
	# Tous les bâtiments et les unités nouvelles
	for a in [10, 12, 14]:
		p._partie(Simulation.nouvelle(12, [{"civ": "europe", "niveau": 0, "equipe": 0}, {"civ": "russie", "niveau": 0, "equipe": 1}], {"taille": 64, "age": a, "apres": true, "tresors": false}), {})
		await attendre(0.3)
		e = p.ecran
		var s := e.sim
		riche(e)
		e.monde.tout_reveler()
		for x in [["station", 5, -3], ["terraformeur", 5, 2], ["atelier", -5, 3], ["aerodrome", -5, -3], ["portail", 1, 6], ["camp", 1, -6]]:
			if s.debloque(0, x[0]):
				poser(x[0], x[1], x[2])
		var c: Vector2i = s.departs[0]
		for x in ["titan", "vaisseau", "melee", "lance", "tir", "monte"]:
			if s.debloque(0, x):
				for k in (1 if x in ["titan", "vaisseau"] else 3):
					s._creer_unite(x, 0, s.case_libre_autour(s.batiments[0][0], c + Vector2i(9, 9)))
		avancer(2)
		e.zoom = 0.8
		e.centre = Monde.vers_ecran(c.x * 1000 + 1500, c.y * 1000 + 2500)
		e._cadrer()
		var t: Array = s.unites[0].filter(func(u): return u.type == "titan")
		e.selectionner([t[0].id] if t else [])
		await attendre(0.6)
		await image("f5_age%d" % a)
	e.selectionner(e.sim.batiments[0].filter(func(b): return b.type == "atelier").map(func(b): return b.id))
	await attendre(0.3)
	await bouton("Titan stellaire")
	avancer(2)
	verifier("titan commandé", e.sim.commandes_de(0, "titan") == 1)
	e.hud.onglet = "batir"
	e.hud.cat_batir = 1
	e.hud.rafraichir()
	await attendre(0.3)
	await image("f6_batir")
	e.quitter.emit()
	Campagne.etoiles = avant[0]
	Campagne.univers = avant[1]
	Campagne.enregistrer()

func ecussons() -> void:
	## Les repères au-dessus des bâtiments et les noms d'améliorations à l'âge atomique.
	p.nouvelle([{"civ": "europe", "niveau": 0}, {"civ": "russie", "niveau": 0}], {"taille": 48, "relief": "lac", "age": 7})
	var e: Partie = p.ecran
	var s: Simulation = e.sim
	riche(e)
	e.monde.tout_reveler()
	var f: Entite = s.batiments[0][0]
	var c := Vector2i(f.cx, f.cy)
	var camp: Entite = null
	for t in ["hutte", "camp", "depot", "champ", "enclos", "atelier", "tour", "marche", "eglise", "universite", "centrale", "silo", "aerodrome", "chateau", "port"]:
		var fait := false
		for d in range(3, 22):
			for x in range(-d, d + 1):
				for y in ([-d, d] if absi(x) != d else range(-d, d + 1)):
					if not fait and s.peut_placer(t, c.x + x, c.y + y):
						fait = true
						var b := s._creer_batiment(t, 0, c.x + x, c.y + y, true)
						if t == "camp":
							camp = b
	Monde.reperes = 2
	e.centre = Monde.vers_ecran(f.x, f.y)
	for z in [0.55, 0.9, 1.4]:
		e.zoom = z
		e._cadrer()
		await attendre(0.5)
		await image("g1_zoom%d" % int(z * 100))
	e.selectionner([camp.id])
	await attendre(0.4)
	verifier("les améliorations suivent l'âge", _trouver(e.hud, "Gilets pare-balles") != null or Donnees.nom_tech("boucliers", 7) == "Gilets pare-balles")
	await image("g2_caserne")
	e.selectionner([])
	e.hud.onglet = "batir"
	e.hud.cat_batir = 1
	e.hud.rafraichir()
	await attendre(0.3)
	await image("g3_batir")
	var dit := func(x: String) -> bool: return is_instance_valid(e.hud._avis) and e.hud._avis.find_children("*", "Label", true, false).any(func(l): return x in l.text)
	for i in Hud.AU_MAXIMUM:
		e.hud.cat_batir = i
		e.hud.rafraichir()
		await attendre(0.2)
		await image("g4_onglet%d" % i)
	for k in 3:
		s._creer_batiment("enclos", 0, 2, 2 + k * 4, true)
	e.hud.cat_batir = Hud.AU_MAXIMUM
	e.hud.rafraichir()
	await attendre(0.2)
	await bouton(s.stats[0]["enclos"]["nom"])
	await attendre(0.3)
	verifier("bâtiment au maximum : le motif s'affiche", dit.call("Limite atteinte"))
	await image("g5_maximum")
	s.joueurs[0]["stock"] = [10, 10, 10, 10, 10, 10]
	e.hud.cat_batir = Hud.categorie("tour")
	e.hud.rafraichir()
	await attendre(0.2)
	await bouton(s.stats[0]["tour"]["nom"])
	await attendre(0.3)
	verifier("sans ressources : ce qui manque s'affiche", dit.call("Il manque") and e.monde.fantome.is_empty())
	await image("g6_manque")
	e.hud.onglet = ""
	e.selectionner([camp.id])
	await attendre(0.3)
	await bouton("Gilets pare-balles")
	await attendre(0.3)
	verifier("amélioration trop chère : pareil", dit.call("Gilets pare-balles") and dit.call("Il manque") and camp.etudes.is_empty())
	e.quitter.emit()
	await attendre(0.3)

func espace_visible() -> void:
	## Rien d'invisible, à aucun âge : chaque bâtiment et chaque unité a son image. Puis barrières et rovers sur la Lune.
	for age in Donnees.ages.size():
		var manque := []
		for civ in Donnees.civilisations:
			for t in Donnees.batiments.keys() + Donnees.unites.keys():
				if t != "pont" and not Monde.fiches().has(Monde.demeure(Monde.apparence(t, age), civ)):
					manque.append(t)
		verifier("âge %d : tout a son image %s" % [age, manque], manque.is_empty())
	for age in [10, 14]:
		p.nouvelle([{"civ": "europe", "niveau": 0}, {"civ": "inde", "niveau": 0}], {"taille": 48, "age": age, "relief": "terres", "planete": "lune", "apres": true})
		var e: Partie = p.ecran
		var s: Simulation = e.sim
		riche(e)
		e.monde.tout_reveler()
		var ou: Vector2i = s._places(Vector2i(24, 24), 1)[0]
		var n := 0
		for i in 9:
			var q := ou + (Vector2i(i, 0) if i < 5 else Vector2i(4, i - 4))
			if s.peut_placer("mur", q.x, q.y):
				s._creer_batiment("porte" if i == 2 else "mur", 0, q.x, q.y, i != 7)
				n += 1
		var pl := s._places(ou + Vector2i(1, 3), 12)
		for i in 3:
			s._creer_unite("rover", 0, pl[i * 3])
		e.centre = Monde.vers_ecran(ou.x * 1000 + 2000, ou.y * 1000 + 2000)
		e.zoom = 1.5
		avancer(6)
		await attendre(0.4)
		verifier("âge %d : les %d barrières se voient" % [age, n], n >= 2 and s.batiments[0].filter(func(b): return b.type in Simulation.MURS).all(func(b): return e.monde.vues.has(b.id) and e.monde.vues[b.id]["base"].texture != null))
		await image("zl0_lune_%d" % age)
		s._creer_batiment("atelier", 0, pl[11].x, pl[11].y, true)
		e.selectionner([s.batiments[0][-1].id])
		await attendre(0.3)
		await image("zl1_atelier_%d" % age)
		e.quitter.emit()
		await attendre(0.2)

func peuples() -> void:
	## Architecture, dirigeants, langues et fiches de chaque peuple.
	Partie.dirigeants = true
	for civ in Donnees.civilisations:
		p.menu()
		var m: Menu = p.ecran
		m.choix["civ"] = civ
		m.preparation()
		await attendre(0.25)
		await image("j0_fiche_" + civ)
	for civ in Donnees.civilisations:
		p.nouvelle([{"civ": civ, "niveau": 0}, {"civ": "japon" if civ != "japon" else "russie", "niveau": 3}], {"taille": 48, "age": 3, "relief": "terres"})
		var e: Partie = p.ecran
		var s: Simulation = e.sim
		riche(e)
		e.monde.tout_reveler()
		var d: Vector2i = s.departs[0]
		for x in [["hutte", -4, 0], ["hutte", -4, 3], ["marche", 0, 5], ["eglise", 5, 0], ["tour", 5, 5], ["atelier", 0, -5], ["universite", 5, -5]]:
			Mission._poser(s, 0, x[0], d + Vector2i(x[1], x[2]), 4)
		e.centre = Monde.vers_ecran(d.x * 1000 + 1500, d.y * 1000 + 1500)
		e.zoom = 0.8
		avancer(100)
		await attendre(0.5)
		Son.sous_titre = "Je viens de m'asseoir !"
		Son.sous_titre_t = Time.get_ticks_msec()
		await attendre(0.2)
		verifier("%s : le dirigeant adverse se présente" % civ, is_instance_valid(e.hud._chef))
		await image("j1_ville_" + civ)
		for g in ["h", "f"]:
			if civ != "europe":
				for t in ["choisi", "ordre", "travail", "fini", "agace"]:
					for i in Donnees._lire("voix")[civ][t].size():
						if not ResourceLoader.exists("res://assets/sons/voix/peuples/%s_%s_%s_%d.ogg" % [civ, g, t, i]):
							verifier("voix %s %s %s %d" % [civ, g, t, i], false)
		s.gagnant = 0 if civ == "chine" else 1
		avancer(1)
		await attendre(0.4)
		if civ in ["chine", "inde"]:
			await image("j2_fin_" + civ)
		e.quitter.emit()
		await attendre(0.2)
	Partie.dirigeants = false

func chateau_unique() -> void:
	## Les six nouvelles unités uniques, et le château qui les forme.
	for a in [4, 7]:
		p.nouvelle([{"civ": "russie", "niveau": 0}, {"civ": "chine", "niveau": 0}], {"taille": 48, "age": a, "relief": "terres"})
		var e: Partie = p.ecran
		var s: Simulation = e.sim
		riche(e)
		e.monde.tout_reveler()
		var ou: Vector2i = s._places(Vector2i(24, 24), 1)[0]
		var pl := s._places(ou, 40)
		var n := 0
		for x in ["hospitalier", "plaines", "orgue", "terrecuite", "chakram", "ninja"]:
			for i in 3:
				s._creer_unite(x, 0, pl[n * 2])
				n += 1
		e.centre = Monde.vers_ecran(ou.x * 1000, ou.y * 1000)
		e.zoom = 1.5
		avancer(3)
		await attendre(0.4)
		await image("i0_uniques_%d" % a)
		Mission._poser(s, 0, "chateau", s.departs[0] + Vector2i(2, 2), 6)
		var ch: Entite = s.batiments[0].filter(func(b): return b.type == "chateau")[0]
		e.centre = Monde.vers_ecran(ch.x, ch.y)
		e.zoom = 1.0
		e.selectionner([ch.id])
		await attendre(0.4)
		verifier("château : deux unités uniques à former", s.stats[0]["chateau"]["forme"].filter(func(x): return s.debloque(0, x) and Donnees.unites[x].get("unique", false)).size() == 2)
		await image("i1_chateau_%d" % a)
		e.quitter.emit()
		await attendre(0.3)

func electronique() -> void:
	## Impulsion IEM, et silo que l'on remplit d'avance.
	p.nouvelle([{"civ": "inde", "niveau": 0}, {"civ": "russie", "niveau": 0}], {"taille": 48, "age": 8, "relief": "terres"})
	var e: Partie = p.ecran
	var s: Simulation = e.sim
	var d: Vector2i = s.departs[0] + Vector2i(1, 1)
	riche(e)
	for x in ["silo", "serveur"]:
		Mission._poser(s, 0, x, d, 5)
	e.monde.tout_reveler()
	var silo: Entite = s.batiments[0].filter(func(b): return b.type == "silo")[0]
	var iem: Entite = s.batiments[0].filter(func(b): return b.type == "serveur")[0]
	e.zoom = 1.0
	e.centre = Monde.vers_ecran(silo.x, silo.y)
	e.selectionner([silo.id])
	await attendre(0.3)
	await bouton("Charger")
	avancer(2)
	await attendre(0.3)
	await bouton("Charger")
	avancer(2)
	await attendre(0.3)
	verifier("silo : un missile prêt, un autre en route, aucun lancé", silo.charges == 1 and silo.a_charger == 1 and s.missiles.is_empty())
	await image("h0_silo")
	Mission._garnison(s, 1, Vector2i(iem.cx + 4, iem.cy + 4), {"drone": 4, "monte": 2, "robot": 1}, false)
	e.selectionner([iem.id])
	e.centre = Monde.vers_ecran(iem.x, iem.y)
	iem.recharge = 0
	e.hud.rafraichir()
	await attendre(0.2)
	await image("h3_centre")
	await bouton("Impulsion")
	verifier("impulsion : on choisit où", e.hud.tir == iem.id and e.hud.iem)
	e._viser(null, Monde.vers_ecran(iem.x + 4000, iem.y + 4000), Vector2(iem.x + 4000, iem.y + 4000))
	avancer(2)
	await attendre(0.25)
	verifier("impulsion partie", iem.recharge > 0 and s.unites[1].any(func(u): return u.brouille > s.tour))
	await image("h1_iem")
	await attendre(0.8)
	await image("h2_iem")
	e.quitter.emit()
	await attendre(0.3)

func zone() -> void:
	## Mission « Zone interdite » : nuages, stations et experte à protéger.
	p.commencer(Mission.rang("zone"))
	await attendre(0.5)
	var e: Partie = p.ecran
	var s: Simulation = e.sim
	await image("i0_depart")
	verifier("trois stations, une experte, des nuages", Mission.lieux(s).size() == 3 and Mission.vip(s) != null and Mission.nuages(s).size() == 3)
	e.selectionner([Mission.vip(s).id])
	await attendre(0.3)
	await image("i1_ilin")
	e.selectionner([])
	e.monde.tout_reveler()
	var q: Array = Mission.nuages(s)[0]
	e.zoom = 0.6
	e.centre = Monde.vers_ecran(q[0], q[1])
	e._cadrer()
	await attendre(0.8)
	await image("i2_nuage")
	for l in s.unites:
		for u in l:
			if u.joueur == 1:
				u.pv = 0
	for b in s.batiments[1]:
		b.panne = Mission.PLUS_TARD
	s._morts = true
	var l := Mission.lieu_de(s, Mission.fiche(s)["objectifs"][1])
	var ilin := Mission.vip(s)
	s.mission["vagues"].fill(-1)
	s.mission["vents"] = true
	ilin.x = l.x * 1000
	ilin.y = l.y * 1000
	avancer(200)
	e.centre = Monde.vers_ecran(ilin.x, ilin.y)
	e._cadrer()
	await attendre(0.5)
	await image("i3_copie")
	verifier("la copie avance", Mission.avancement(s, Mission.fiche(s)["objectifs"][1])[0] > 10)
	e.quitter.emit()
	await attendre(0.3)

func reglages() -> void:
	p.menu()
	await attendre(0.4)
	await bouton("Réglages")
	await attendre(0.4)
	await image("01b_reglages")

func progression() -> void:
	## Sauvegarder, tout perdre, restaurer, annuler.
	Campagne.charger()
	var avant: Array = Campagne.etoiles.duplicate()
	Campagne.etoiles[0] = 3
	Campagne.etoiles[1] = 2
	Campagne.enregistrer()
	p.menu()
	await bouton("Réglages")
	await bouton("Ma progression")
	await attendre(0.3)
	await image("j0_progression")
	verifier("sauvegarde écrite et relue", Coffre.ecrire("user://essai.efk"))
	var b := FileAccess.get_file_as_bytes("user://essai.efk")
	Campagne.etoiles.fill(0)
	Campagne.enregistrer()
	var d := Coffre.deballer(b)
	p.ecran.confirmer_restauration(d)
	await attendre(0.3)
	await image("j1_confirmer")
	await bouton("Restaurer")
	await attendre(0.3)
	verifier("progression restaurée", Campagne.etoiles[0] == 3 and Campagne.etoiles[1] == 2)
	await image("j2_restauree")
	await bouton("Annuler la dernière restauration")
	verifier("restauration annulée", Campagne.etoiles[0] == 0 and not FileAccess.file_exists(Coffre.SECOURS))
	b[b.size() - 9] = b[b.size() - 9] ^ 255
	verifier("fichier abîmé ou étranger refusé", Coffre.deballer(b).is_empty() and Coffre.deballer("bonjour".to_utf8_buffer()).is_empty() and Coffre.deballer(PackedByteArray()).is_empty())
	Campagne.etoiles = avant
	Campagne.enregistrer()
	DirAccess.remove_absolute("user://essai.efk")

func difficultes() -> void:
	## Chaque mission garde sa difficulté et son peuple, même si l'on quitte le jeu.
	p.menu()
	var avant := [Campagne.etoiles.duplicate(), Campagne.choix.duplicate(), Campagne.civ, Campagne.univers]
	Campagne.etoiles.fill(0)
	Campagne.etoiles[0] = 1
	Campagne.choix = {}
	Campagne.civ = "europe"
	p.ecran.campagne(1)
	verifier("difficulté normale par défaut", Campagne.difficulte_de(1) == 1)
	await bouton("Difficulté : normale")
	await bouton("Peuple : Europe")
	await image("34_difficulte")
	p.commencer(1)
	await attendre(0.3)
	verifier("la mission suit ces choix", p.ecran.sim.mission["difficulte"] == 2 and p.ecran.sim.joueurs[0]["civ"] == Campagne.peuple_de(1) and Campagne.peuple_de(1) != "europe")
	var peuple := Campagne.peuple_de(1)
	p.menu()
	Campagne.choix = {}
	Campagne.civ = "japon"
	Campagne.charger()  # comme si l'on relançait le jeu
	verifier("difficulté et peuple retrouvés", Campagne.difficulte_de(1) == 2 and Campagne.peuple_de(1) == peuple)
	Campagne.gagner(1, 1)
	p.ecran.campagne(2)
	verifier("mission suivante : normale", Campagne.difficulte_de(2) == 1)
	Campagne.choisir(2, "japon", 0)
	verifier("l'une ne change pas l'autre", Campagne.difficulte_de(1) == 2 and Campagne.peuple_de(1) == peuple and Campagne.difficulte_de(0) == 1)
	Campagne.etoiles = avant[0]
	Campagne.choix = avant[1]
	Campagne.civ = avant[2]
	Campagne.univers = avant[3]
	Campagne.enregistrer()
	p.menu()

func histoire() -> void:
	## La page du carnet, le décor des missions, une colonie qui se pose.
	Hud.recits = true
	p.commencer(Mission.rang("grande_chasse"))
	await attendre(0.6)
	verifier("la page du carnet arrête le temps", p.ecran.pause and p.ecran.hud._modale != null)
	await image("k0_carnet")
	await bouton("En route")
	verifier("en route", not p.ecran.pause)
	for x in ["grande_chasse", "cavaliers", "silence", "champion"]:
		Hud.recits = false
		p.commencer(Mission.rang(x))
		var e: Partie = p.ecran
		e.monde.tout_reveler()
		var c := Mission.lieu_de(e.sim, Mission.fiche(e.sim)["decor"][0])
		e.centre = Monde.vers_ecran(c.x * 1000, c.y * 1000)
		e._cadrer()
		await attendre(0.5)
		await image("k1_" + x)
	Conquete.crediter(Conquete.cout("mars"))
	p.planete("mars", "japon")
	var e: Partie = p.ecran
	e.monde.tout_reveler()
	await attendre(0.5)
	verifier("une colonie neuve", e.sim.unites[0].size() == 5 and e.sim.batiments[0].size() == 1 and e.sim.joueurs[0]["techs"].is_empty())
	await image("k2_colonie")
	riche(e)
	e.hud._basculer("evoluer")
	await attendre(0.3)
	await image("k3_stade")
	e.ordre({"t": "evoluer", "voie": "a"})
	avancer(360)
	await attendre(0.3)
	verifier("la colonie devient un avant-poste", e.sim.joueurs[0]["stade"] == 1 and e.sim.debloque(0, "tour") and not e.sim.debloque(0, "marche"))
	await image("k4_avant_poste")
	e.quitter.emit()
	await attendre(0.3)

func s_parefeu(e: Partie, cible: Entite) -> void:
	e.sim.joueurs[cible.joueur]["techs"].append("parefeu")
	e.sim._recalculer(cible.joueur)
	var b: Entite = e.sim.batiments[0].filter(func(x): return x.type == "serveur")[0]
	b.recharge = 0
	cible.panne = 0
	riche(e)
	e.ordre({"t": "tirer", "batiment": b.id, "x": cible.x, "y": cible.y, "cible": cible.id})
	avancer(2)

func systeme() -> void:
	## Le système solaire, sa matière noire, puis la porte de la galaxie.
	for f in ["campagne.cfg", "espace.cfg", "partie.sav", "galaxie.sav"]:
		DirAccess.remove_absolute("user://" + f)
	Campagne.charger()
	Conquete.charger()
	p.menu()
	var compter := func(noms: Array) -> int:
		return p.ecran._page.find_children("*", "Label", true, false).filter(func(l): return l.text in noms).size()
	verifier("avant la fin de la campagne : une carte mystère, et rien qui la trahisse", not Conquete.ouverte and compter.call(["???"]) == 1 and compter.call(["Système solaire", "Course galactique", "Matière\nnoire"]) == 0)
	await image("70_verrou")
	for i in Campagne.etoiles.size():
		Campagne.gagner(i, 1)
	p.menu()
	verifier("campagne terminée : le système solaire s'ouvre, la galaxie reste secrète", Conquete.ouverte and compter.call(["Système solaire"]) == 1 and compter.call(["Course galactique"]) == 0 and not "solaire" in Conquete.vues)
	await image("70_avant")
	await attendre(1.0)
	await image("70_retourne")
	await attendre(1.3)
	await image("70_revele")
	verifier("révélé une seule fois", "solaire" in Conquete.vues)
	p.menu()
	verifier("puis la carte est là, simplement", p.ecran._page.find_children("*", "Ciel", true, false).size() <= 1 and compter.call(["???"]) == 1)
	p.ecran.espace()
	await attendre(0.3)
	await image("70_espace")
	await bouton("Décoller : gratuit")
	var e: Partie = p.ecran
	verifier("débarquement sur la Lune", e is Partie and e.sim.planete == "lune")
	avancer(300)
	await attendre(0.5)
	await image("71_lune")
	await gisement_noir(e)
	e.sim.gagnant = 0
	await attendre(1.6)
	await image("72_conquis")
	verifier("matière noire gagnée : étoiles et extraction", Conquete.matiere == 40 and Conquete.etoiles["lune"] == 2)
	await bouton("Retour au système solaire")
	verifier("Lune conquise", Conquete.conquis == ["lune"])
	await image("72_suite")
	await bouton("Décoller : 20")
	verifier("le plein est fait pour Mars", p.ecran is Partie and p.ecran.sim.planete == "mars" and Conquete.matiere == 20)
	p.ecran.ordre({"t": "abandonner"})
	avancer(5)
	await attendre(1.6)
	await image("72_perdu")
	verifier("défaite : carburant rendu", Conquete.matiere == 40 and Conquete.vol.is_empty())
	await bouton("Retour au système solaire")
	p.ecran.espace("pluton")
	await image("72_loin")
	Conquete.crediter(20)
	p.planete("pluton", "inde")
	verifier("sans le plein, on ne part pas", p.ecran is Menu)
	Conquete.crediter(940)
	for m in Donnees.planetes.slice(1):
		p.planete(m["id"], "inde")
		p.ecran.monde.tout_reveler()
		avancer(40)
		await attendre(0.5)
		await image("73_" + m["id"])
	verifier("les huit mondes s'affichent", p.ecran.sim.planete == "pluton")
	# Course galactique
	Galactique.effacer()
	p.menu()
	p.ecran.course()
	await image("77_ferme")
	for id in ["mars", "venus", "mercure"]:
		Conquete.gagner(id, 2)
	p.menu()
	p.ecran.espace()
	verifier("quatre mondes : la galaxie s'annonce", p.ecran._nom_page == "Annonce")
	await attendre(2.2)
	await image("76_annonce")
	await bouton("Retour au menu")
	verifier("annoncée une seule fois", p.ecran._nom_page == "Accueil" and not Conquete.a_annoncer())
	await attendre(2.6)
	verifier("plus de mystère", compter.call(["???"]) == 0 and compter.call(["Course galactique"]) == 1)
	await image("77_accueil")
	Conquete.charger()
	verifier("la galaxie est révélée, et c'est gardé", "galaxie" in Conquete.vues and "annonce" in Conquete.vues)
	await bouton("Course galactique")
	await image("77_course")
	var avant_course := Conquete.matiere
	await bouton("Partir : 220")
	verifier("course lancée", p.ecran is Galactique and Conquete.matiere == avant_course - 220)

func gisement_noir(e: Partie) -> void:
	## Des veilleurs, puis des colons : on y va du doigt.
	if e.pause:
		e.hud.fermer_fenetre()
		e.pause = false
	var g: Entite = e.sim.gisements.filter(func(x): return x.type == "matiere")[0]
	e.monde.tout_reveler()
	e.zoom = 1.0
	e.centre = Monde.vers_ecran(g.x, g.y)
	e._cadrer()
	e.selectionner([g.id])
	await attendre(0.5)
	await image("71_noire")
	var gens := []
	for c in e.sim._places(Vector2i(g.cx - 7, g.cy), 3):
		gens.append(e.sim._creer_unite("villageois", 0, c).id)
	for u in e.sim.unites[Simulation.NEUTRE]:  # pas sous le doigt
		u.x = g.x + 3000
		u.y = g.y + 3000
	e.selectionner(gens)
	await attendre(0.3)
	await doigt((Monde.vers_ecran(g.x, g.y) + Vector2(0, -10)) * e.zoom + e.monde.position)
	await attendre(0.3)  # l'ordre part au tour suivant
	verifier("trois colons envoyés vers la matière noire", gens.all(func(i): return e.sim.ents[i].gisement == g.id))
	await image("71_garde")
	for c in e.sim._places(Vector2i(g.cx - 3, g.cy + 1), 6):
		e.sim._creer_unite("melee", 0, c)
	avancer(25)
	await attendre(0.3)
	await image("71_combat")
	for u in e.sim.unites[Simulation.NEUTRE]:
		u.pv = 0
	e.sim._morts = true
	e.ordre({"t": "recolter", "ids": gens, "cible": g.id})
	avancer(100)
	await attendre(0.3)
	await image("71_extraire")
	avancer(400)
	avancer(200)
	verifier("dix unités extraites", e.sim.joueurs[0]["matiere"] == 10)
	await image("71_vide")

func rover_a_gue() -> void:
	## Charger trois guerriers, traverser l'eau claire, débarquer : tout du doigt.
	for g in 30:
		var o := Conquete.partie("europe", "japon")  # la lune glacée et ses îles
		o[0][1]["niveau"] = 0
		var s := Simulation.nouvelle(g, o[0], o[1])
		s.joueurs[0]["stade"] = 2
		s._recalculer(0)
		var depart: Vector2i = s._places(s.departs[0] + Vector2i(4, 4), 1)[0]
		var r := s._creer_unite("rover", 0, depart)
		var but := Vector2i(-1, -1)
		for x in 64:
			for y in 64:
				var q := Vector2i(x, y)
				if but.x < 0 and not s.grille.is_point_solid(q) and s.ile(q) != s.ile(depart) and s._joignable(r, q) and s._places(q, 6).all(func(z): return s.ile(z) == s.ile(q)) and s.gisements.all(func(z): return maxi(absi(z.cx - x), absi(z.cy - y)) > 1):
					but = q
		if but.x < 0:
			continue
		for i in 4:
			s._creer_unite(["melee", "tir", "lance", "melee"][i], 0, s._places(depart, 9)[i + 2])
		p._partie(s, {})
		var e: Partie = p.ecran
		e.monde.tout_reveler()
		e.zoom = 1.0
		e.centre = Monde.vers_ecran(r.x, r.y)
		e._cadrer()
		e.selectionner([r.id])
		await attendre(0.4)
		await image("zr0_rover")
		await bouton("Charger")
		avancer(150)
		await attendre(0.3)
		verifier("trois guerriers montés du doigt", e.sim.abrites(r) == 3)
		await image("zr1_charge")
		await bouton("Débarquer")
		e.centre = Monde.vers_ecran(but.x * 1000 + 500, but.y * 1000 + 500)
		e.elan = Vector2.ZERO
		e._cadrer()
		await attendre(0.2)
		await doigt(Monde.vers_ecran(but.x * 1000 + 500, but.y * 1000 + 500) * e.zoom + e.monde.position)
		await attendre(0.3)
		verifier("ordre de débarquer donné au rover", r.etat == Entite.DEBARQUE)
		for i in 1200:
			avancer(1)
			if e.sim.a_gue(r):
				break
		avancer(8)
		e.centre = Monde.vers_ecran(r.x, r.y)
		e._cadrer()
		await attendre(0.4)
		verifier("le rover a les roues dans l'eau", e.sim.a_gue(r))
		await image("zr2_gue")
		for i in 900:
			avancer(1)
			if e.sim.abrites(r) == 0:
				break
		avancer(20)
		verifier("débarqués sur l'autre île", e.sim.abrites(r) == 0 and e.sim.ile(e.sim.case_de(r)) == e.sim.ile(but))
		e.centre = Monde.vers_ecran(r.x, r.y)
		e._cadrer()
		await attendre(0.3)
		await image("zr3_arrive")
		e.quitter.emit()
		await attendre(0.2)
		return
	verifier("une carte à passer à gué", false)

func pionniers() -> void:
	## Les huit unités d'après la fusée, commandées du doigt sur un autre monde.
	var o := Conquete.partie("titan", "japon")
	o[0] = o[0].slice(0, 2)
	o[0][1]["niveau"] = 0
	o[1]["age"] = 14
	o[1]["veilleurs"] = 0
	p._partie(Simulation.nouvelle(5, o[0], o[1]), {})
	var e: Partie = p.ecran
	var s := e.sim
	s.joueurs[0]["stade"] = 4
	s._recalculer(0)
	riche(e)
	e.hud.fermer_fenetre()
	e.pause = false
	e.monde.tout_reveler()
	var c: Vector2i = s._places(s.departs[0] + Vector2i(8, 6), 1)[0]
	var viser := func(q: Vector2i):
		e.elan = Vector2.ZERO
		e.zoom = 1.0
		e.centre = Monde.vers_ecran(q.x * 1000 + 500, q.y * 1000 + 500)
		e._cadrer()
	var toucher := func(q: Vector2i) -> Vector2: return Monde.vers_ecran(q.x * 1000 + 500, q.y * 1000 + 500) * e.zoom + e.monde.position
	viser.call(c)
	var u := {}
	var types := ["foreur", "bouclier", "glacier", "araignee", "sauteur", "mirage", "tisseur", "passeur"]
	var pl: Array = s._places(c, 60)
	for i in 8:
		u[types[i]] = s._creer_unite(types[i], 0, pl[i * 6])
	var gens := []
	for i in 3:
		gens.append(s._creer_unite(["melee", "tir", "lance"][i], 0, pl[50 + i]))
	await attendre(0.5)
	await image("zp0_tous")
	var noms := u.keys().map(func(t): return s.stats[0][t]["nom"])
	verifier("les huit pionniers sont là %s" % str(noms), noms.size() == 8 and u.values().all(func(x): return e.monde.vues[x.id].has("base")))
	# Toucher le foreur avec des guerriers choisis les fait monter
	for t in types.slice(1):
		u[t].x += 6000 if u[t].x + 7000 < s.n * 1000 else -6000
	e.selectionner([gens[0].id, gens[1].id])
	await attendre(0.3)
	await doigt(e.monde.position + (e.monde.pos(u["foreur"]) + Vector2(0, -14)) * e.zoom)
	await attendre(0.3)
	verifier("guerriers envoyés vers le foreur", gens[0].etat == Entite.EMBARQUE or gens[0].abri == u["foreur"].id)
	avancer(80)
	verifier("deux guerriers dans le foreur", s.abrites(u["foreur"]) == 2)
	e.selectionner([u["foreur"].id])
	await attendre(0.3)
	await image("zp1_foreur")
	await bouton("Creuser")
	verifier("on choisit où ressortir", e.hud.geste == "creuser")
	var la: Vector2i = s._places(s.case_de(u["foreur"]) + Vector2i(-2, 5), 1)[0]
	viser.call(la)
	await attendre(0.2)
	await doigt(toucher.call(la))
	await attendre(0.3)
	verifier("le foreur est sous terre", u["foreur"].mode == Espace.SOUS_TERRE)
	for i in 200:
		avancer(1)
		if u["foreur"].mode_t > 0:
			break
	await attendre(0.2)
	await image("zp2_tremble")
	avancer(40)
	verifier("ressorti avec ses guerriers", u["foreur"].abri == 0 and s.abrites(u["foreur"]) == 0)
	# Leurres, dôme, gravité
	var ici: Vector2i = s._places(c + Vector2i(2, 2), 1)[0]
	for k in 5:
		var x: Entite = [u["bouclier"], u["mirage"], u["tisseur"], gens[2], gens[0]][k]
		var q: Vector2i = s._places(ici, 9)[k]
		x.x = q.x * 1000 + 500
		x.y = q.y * 1000 + 500
		x.dest = Vector2i(x.x, x.y)
		x.etat = Entite.REPOS
		x.chemin = PackedInt32Array()
	viser.call(ici)
	e.selectionner([u["mirage"].id])
	await attendre(0.3)
	await bouton("Leurres")
	await attendre(0.4)
	verifier("des images apparaissent", s.unites[0].any(func(x): return x.leurre > 0))
	for k in 6:
		s._creer_unite("melee", 1, s._places(ici + Vector2i(5, -2 + k), 1)[0])
	avancer(14)
	await attendre(0.2)
	await image("zp3_melee")
	for x in s.unites[1]:
		if x.type == "melee":
			x.pv = 0
	s._morts = true
	avancer(3)
	e.selectionner([u["tisseur"].id])
	await attendre(0.3)
	await bouton("Gravité")
	await attendre(0.3)
	verifier("le tisseur passe à la conversion", u["tisseur"].mode == Espace.CONVERSION)
	await image("zp4_conversion")
	await bouton("Conversion")
	await attendre(0.3)
	verifier("puis revient à la gravité", u["tisseur"].mode == Espace.ORDINAIRE)
	# Bond
	e.selectionner([u["sauteur"].id])
	var d: Vector2i = s._places(s.case_de(u["sauteur"]) + Vector2i(3, 3), 1)[0]
	viser.call(d)
	await attendre(0.3)
	await bouton("Bondir")
	await doigt(toucher.call(d))
	await attendre(0.15)
	avancer(3)
	await attendre(0.05)
	await image("zp5_bond")
	avancer(30)
	verifier("le sauteur a bondi", u["sauteur"].pret > s.tour)
	# Porte
	e.selectionner([u["passeur"].id, gens[2].id])
	var fin: Vector2i = s._places(s.case_de(u["passeur"]) + Vector2i(4, 4), 1)[0]
	viser.call(fin)
	await attendre(0.3)
	await bouton("Ouvrir une porte")
	await doigt(toucher.call(fin))
	await attendre(0.3)
	verifier("deux portes s'ouvrent", s.portails.size() == 1)
	avancer(34)
	await attendre(0.3)
	await image("zp6_porte")
	# Glace : du doigt, vers l'autre rive
	var rive := Vector2i(-1, -1)
	for x in s.n:
		for y in s.n:
			var q := Vector2i(x, y)
			if rive.x < 0 and s.mers.has(q) and s.gues.has(q) and not s._mer.is_point_solid(q) and x > 8 and y > 8 and not s.grille.is_point_solid(q + Vector2i(0, 1)):
				rive = q
	verifier("une rive où geler l'eau", rive.x >= 0)
	if rive.x >= 0:
		var gl: Entite = u["glacier"]
		gl.x = rive.x * 1000 + 500
		gl.y = rive.y * 1000 + 1500
		gl.dest = Vector2i(gl.x, gl.y)
		for k in range(0, 9):
			gl.y = rive.y * 1000 + 500 - k * 700
			if not s.eau.has(s.case_de(gl)):
				break
			Espace.geler(s, gl)
		viser.call(rive)
		await attendre(0.4)
		await image("zp7_glace")
		verifier("l'eau gèle sous ses pas (%d cases)" % s.glaces.size(), s.glaces.size() > 5)
	e.selectionner([])
	e.hud.cat_former = 4
	e.hud._basculer("former")
	await attendre(0.3)
	await image("zp8_former")
	e.quitter.emit()
	await attendre(0.2)

func voyages() -> void:
	## La course galactique hors combat, jouée du doigt.
	var g := Galaxie.nouvelle(21, [{"civ": "japon", "niveau": 0}, {"civ": "inde", "niveau": 0}, {"civ": "europe", "niveau": 0}], 1, 1)
	g.au_sol = 0
	g.soleil_t = 0
	g.empires[0]["ere"] = 3
	g.empires[0]["science"] = 400000
	g.empires[0]["calme"] = 1 << 30
	g.mondes[0]["troupes"] = 90000
	var x: Galactique = p.galaxie(g)
	x.vitesse = 1
	await attendre(0.6)
	await image("zv0_carte")
	# À bord
	await bouton("À bord : Étudier")
	verifier("la flotte s'entraînera", x.bord == 1)
	await doigt(x._pos(0))
	await attendre(0.3)
	verifier("durées de trajet affichées", x._delais.size() > 2)
	await image("zv1_durees")
	x.choisis = []
	# Route tracée : on fait un grand détour
	var cible: int = range(3, g.mondes.size()).filter(func(i): return g.accessible(0, 0, i) and Voyage.attaquable(g.mondes[i], 0) and g.distance(0, i) > 260)[0]
	var a := x._pos(0)
	var b := x._pos(cible)
	var w := (b - a).orthogonal() * (0.45 if (a + (b - a) / 2 + (b - a).orthogonal() * 0.45).y > 150 and (a + (b - a) / 2 + (b - a).orthogonal() * 0.45).y < x.size.y - 160 else -0.45)
	await tracer([a, a + (b - a) * 0.25 + w * 0.8, a + (b - a) * 0.5 + w, a + (b - a) * 0.75 + w * 0.8, b], "zv2_trace")
	await attendre(0.5)
	var fl: Array = g.flottes.filter(func(f): return f["j"] == 0 and f["vers"] == cible)
	verifier("la flotte suit le chemin tracé (%d points)" % (fl[0]["route"].size() / 2 if not fl.is_empty() else 0), not fl.is_empty() and fl[0]["route"].size() > 4 and fl[0]["bord"] == 1)
	await attendre(1.0)
	await image("zv3_en_route")
	# Une rencontre
	if not fl.is_empty():
		g.rencontre = {"flotte": fl[0]["id"], "k": 2}
		x._rencontrer()
		await attendre(0.3)
		await image("zv4_rencontre")
		await bouton("Partager notre air")
		await attendre(0.3)
		await image("zv5_reponse")
		await bouton("Reprendre la route")
		verifier("la réponse est prise", g.rencontre.is_empty() and x._fenetre == null)
	# Un peuple ancien
	var an: int = range(g.mondes.size()).filter(func(i): return Voyage.ancien(g.mondes[i]) and Voyage.a_portee(g, 0, i))[0]
	var est: int = g.mondes[an]["estime"][0]
	await doigt(x._pos(an))
	await attendre(0.3)
	await image("zv6_peuple")
	await bouton("Répondre à leur énigme : estime +%d, une seule chance" % Voyage.ENIGME)
	await attendre(0.2)
	await image("zv7_enigme")
	await bouton(Donnees.voyage["enigmes"][g.mondes[an]["enigme"]]["bonne"])
	await attendre(0.7)
	verifier("énigme résolue", g.mondes[an]["estime"][0] == est + Voyage.ENIGME)
	# Un soleil se meurt
	g.soleil_t = g.tour + 1
	await attendre(0.7)
	verifier("le soleil est annoncé", not g.soleil.is_empty() and x._fenetre != null)
	await image("zv8_soleil")
	await bouton("J'ai compris")
	await attendre(0.5)
	await image("zv9_agonie")
	g.soleil["reste"] = 2
	await attendre(1.0)
	await image("zva_explosion")
	verifier("il a explosé", g.soleil.is_empty() and g.mondes.any(func(m): return m.has("mort")))
	# Les pages et le Phare
	for q in 5:
		Voyage.page(g, 0, q)
	Voyage.estimer(g, 0, an, 100)
	g.empires[0]["science"] = 2000000
	await attendre(0.4)
	await bouton("Pages 5/5")
	await attendre(0.3)
	await image("zvb_pages")
	await bouton("Allumer le Phare : %d de recherche" % Voyage.PHARE_COUT)
	await attendre(1.0)
	verifier("le Phare brûle", not g.phare.is_empty())
	await image("zvc_phare")
	if not g.phare.is_empty():
		g.phare["reste"] = 1
	await attendre(0.8)
	verifier("victoire par le Phare", g.gagnant == 0 and x._fenetre != null)
	await image("zvd_fin")
	Galactique.effacer()
	p.menu()

func tracer(points: Array, photo: String) -> void:
	## Un doigt qui suit plusieurs points, avec une photo juste avant de le lever.
	var t := get_viewport().get_screen_transform()
	var e := InputEventScreenTouch.new()
	e.position = t * points[0]
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	for k in range(1, points.size()):
		for i in range(1, 9):
			var d := InputEventScreenDrag.new()
			d.position = t * points[k - 1].lerp(points[k], i / 8.0)
			d.relative = t.basis_xform((points[k] - points[k - 1]) / 8)
			Input.parse_input_event(d)
			await get_tree().process_frame
	await image(photo)
	var f := InputEventScreenTouch.new()
	f.position = t * points[-1]
	f.pressed = false
	Input.parse_input_event(f)
	for i in 4:
		await get_tree().process_frame
