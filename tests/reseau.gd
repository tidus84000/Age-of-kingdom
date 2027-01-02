extends Node
## Deux jeux sur la même machine jouent une vraie partie en réseau.
##   godot --headless -- reseau hote &   puis   godot --headless -- reseau invite

var p: Node
var erreurs := 0
var role := ""
var etats := 0

func _ready() -> void:
	p = get_parent()
	role = OS.get_cmdline_user_args()[1]
	get_tree().create_timer(260).timeout.connect(func():
		print(role, " : temps dépassé")
		get_tree().quit(2))
	_derouler.call_deferred()

func verifier(nom: String, ok: bool) -> void:
	print(role, " OK     " if ok else " ÉCHEC  ", nom)
	if not ok:
		erreurs += 1

func jusqu_a(c: Callable, s: float) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000:
		if c.call():
			return true
		await get_tree().process_frame
	return false

func _derouler() -> void:
	var r: Reseau = p.reseau
	r.cle = role + "-0123456789"  # les deux jeux partagent le même dossier
	p.menu()
	if role == "hote":
		verifier("héberge", r.heberger("Alice", "japon"))
		r.reglages["bots"] = 2
		r.reglages["taille"] = 1
		verifier("un ami arrive", await jusqu_a(func(): return r.joueurs.size() == 2, 40))
		await jusqu_a(func(): return r.joueurs[1]["civ"] == "inde", 10)
		verifier("peuple de l'ami reçu", r.joueurs[1]["civ"] == "inde")
		r.lancer()
	else:
		p.ecran.amis()
		verifier("partie trouvée toute seule", await jusqu_a(func(): return not r.trouves.is_empty(), 30))
		verifier("connexion", r.rejoindre("127.0.0.1", "Bob", "russie"))
		verifier("salon reçu", await jusqu_a(func(): return r.joueurs.size() == 2, 10))
		r.changer_civ("inde")
	verifier("partie lancée", await jusqu_a(func(): return p.ecran is Partie, 30))
	var e: Partie = p.ecran
	verifier("chacun son camp", e.moi == (0 if role == "hote" else 1))
	await jusqu_a(func(): return e.sim.tour > 20, 20)
	e.ordre({"t": "former", "type": "villageois"})
	e.ordre({"t": "repartition", "poids": [1, 6, 1, 0, 0, 0]})
	if role != "hote":
		# Un ordre truqué ne doit rien faire
		e.reseau._envoyer(1, ["ordre", {"t": "aller", "ids": "tout", "x": 1, "y": 2}])
		e.reseau._envoyer(1, ["ordre", {"t": "abandonner", "j": 0, "x": "a"}])
		e.reseau._envoyer(1, ["ordre", {"t": "relais", "j": 0, "niveau": 1}])
	await jusqu_a(func(): return e.sim.tour > 200, 60)
	verifier("ordres des deux joueurs appliqués", e.sim.joueurs[0]["poids"][1] == 6 and e.sim.joueurs[1]["poids"][1] == 6)
	verifier("tricherie refusée", e.sim.joueurs[0]["niveau"] == 0 and not e.sim.joueurs[0]["elimine"])
	if role == "hote":
		verifier("aucun écart entre les deux jeux", e.reseau.a_resynchroniser.is_empty() and e.reseau._controles.size() >= 3)
	else:
		# On fausse exprès sa copie : l'hôte doit la réparer
		var avant := e.sim
		e.sim.joueurs[1]["stock"][0] += 5000
		verifier("copie faussée réparée par l'hôte", await jusqu_a(func(): return e.sim != avant, 20))
	if role == "hote":
		await _hote(r)
	else:
		await _invite(r)
	DirAccess.remove_absolute(Reseau.FICHIER)
	DirAccess.remove_absolute(Reseau.FICHIER_VUE)
	print("SUCCÈS" if erreurs == 0 else "%d ÉCHECS" % erreurs)
	get_tree().quit(1 if erreurs else 0)

func _fige(e: Partie) -> bool:
	## La partie est-elle vraiment arrêtée ?
	await get_tree().create_timer(0.8).timeout
	var t := e.sim.tour
	await get_tree().create_timer(1.2).timeout
	return e.sim.tour == t

func _hote(r: Reseau) -> void:
	var e: Partie = p.ecran
	# 1. Pause demandée par l'ami, levée par l'hôte
	verifier("pause de Bob reçue", await jusqu_a(func(): return r.situation == {"type": "pause", "qui": "Bob"}, 60))
	verifier("pause : la partie s'arrête", await _fige(e) and e.hud._modale != null)
	e.ordre({"t": "repartition", "poids": [2, 2, 2, 0, 0, 0]})
	await get_tree().create_timer(1.5).timeout
	r.demander_pause(false)
	verifier("décompte avant la reprise", await jusqu_a(func(): return r.situation["type"] == "reprise", 5))
	var t0 := e.sim.tour
	verifier("la partie repart", await jusqu_a(func(): return e.sim.tour > t0 + 10, 10) and e.hud._modale == null)
	verifier("ordre donné en pause appliqué ensuite", e.sim.joueurs[0]["poids"][0] == 2)
	# 2. L'ami change d'appli puis revient
	verifier("Bob s'absente : pause toute seule", await jusqu_a(func(): return r.situation == {"type": "absent", "qui": "Bob"}, 20) and await _fige(e))
	verifier("il revient, on rejoue", await jusqu_a(func(): return r.on_joue(), 30))
	verifier("aucun bot n'a pris sa place", e.sim.joueurs[1]["niveau"] == 0)
	# 3. Trop longue absence : l'hôte décide
	r.delai_absence = 3.0
	verifier("Bob ne répond plus : à l'hôte de choisir", await jusqu_a(func(): return r.a_decider == 1, 30))
	r.patienter_encore()
	verifier("attendre encore", await jusqu_a(func(): return r.a_decider == -1, 2) and await jusqu_a(func(): return r.a_decider == 1, 8))
	r.mettre_un_bot(1)
	verifier("un bot joue pour lui", await jusqu_a(func(): return e.sim.joueurs[1]["niveau"] == 3, 15))
	verifier("Bob revient et reprend son camp", await jusqu_a(func(): return e.sim.joueurs[1]["niveau"] == 0 and r.joueurs[1]["id"] > 0, 30) and e.sim.bots.all(func(b): return b.j != 1))
	r.delai_absence = 120.0
	# 4. Coupure franche
	verifier("coupure : on attend Bob", await jusqu_a(func(): return r.joueurs[1]["id"] == 0, 30))
	verifier("il se reconnecte tout seul", await jusqu_a(func(): return r.joueurs[1]["id"] > 0 and r.on_joue(), 40))
	await jusqu_a(func(): return false, 6)
	verifier("les deux jeux sont d'accord", r.a_resynchroniser.is_empty())
	# 5. Sauvegarde, fermeture, reprise ensemble
	e.monde.explore[7] = 130
	e.sauvegarder()
	var tour := e.sim.tour
	var controle := e.sim.controle()
	p.menu()
	await get_tree().create_timer(3).timeout
	verifier("la partie gardée se voit au menu", Reseau.resume_garde().get("noms", []) == ["Bob"])
	p.ecran.amis()
	verifier("partie rouverte", r.reprendre_garde("Alice") and r.joueurs.size() == 2 and r.joueurs[1]["id"] == 0)
	p.ecran.salon()
	verifier("Bob retrouve sa place", await jusqu_a(func(): return r.joueurs[1]["id"] > 0, 40) and r.joueurs[1]["nom"] == "Bob")
	r.lancer()
	var neuf := await jusqu_a(func(): return p.ecran is Partie, 30)
	e = p.ecran
	verifier("reprise au même tour (%d)" % tour, neuf and e.sim.tour - tour < 5 and e.monde.explore[7] == 130)
	t0 = e.sim.tour
	verifier("elle continue", await jusqu_a(func(): return e.sim.tour > t0 + 60, 30) and e.sim.joueurs[1]["niveau"] == 0)
	verifier("toujours d'accord", r.a_resynchroniser.is_empty())
	# L'hôte plante, puis rouvre la partie : l'ami revient sans rien toucher
	await get_tree().create_timer(2).timeout
	e.sauvegarder()
	r.en_partie = false
	p.menu()
	verifier("après un plantage, Bob revient tout seul", r.reprendre_garde("Alice") and await jusqu_a(func(): return r.joueurs[1]["id"] > 0, 40))
	r.lancer()
	await jusqu_a(func(): return p.ecran is Partie, 30)
	e = p.ecran
	t0 = e.sim.tour
	verifier("et la partie reprend", await jusqu_a(func(): return e.sim.tour > t0 + 60, 30) and r.a_resynchroniser.is_empty())
	# 6. L'ami quitte pour de bon
	verifier("départ de l'ami : un bot le remplace", await jusqu_a(func(): return e.sim.joueurs[1]["niveau"] == 3, 60))
	t0 = e.sim.tour
	verifier("la partie continue", await jusqu_a(func(): return e.sim.tour > t0 + 30, 15))
	e.sim.gagnant = 0
	e._terminer()
	verifier("partie finie : plus rien à reprendre", e.finie and Reseau.resume_garde().is_empty())

func _invite(r: Reseau) -> void:
	var e: Partie = p.ecran
	await get_tree().create_timer(1).timeout
	e.hud.menu_pause(true)
	verifier("ma pause est affichée", await jusqu_a(func(): return r.situation["type"] == "pause" and e.hud._modale != null, 5))
	verifier("jeu arrêté ici aussi", await _fige(e))
	verifier("reprise après décompte", await jusqu_a(func(): return r.situation["type"] == "reprise", 20) and await jusqu_a(func(): return r.on_joue(), 6))
	await get_tree().create_timer(2.5).timeout
	e.notification(NOTIFICATION_APPLICATION_PAUSED)
	await get_tree().create_timer(4).timeout
	e.notification(NOTIFICATION_APPLICATION_RESUMED)
	verifier("revenu dans la partie", await jusqu_a(func(): return r.on_joue(), 10))
	await get_tree().create_timer(2).timeout
	OS.delay_msec(19000)  # téléphone endormi sans prévenir
	verifier("place rendue après le bot", await jusqu_a(func(): return p.ecran is Partie and p.ecran != e and r.on_joue(), 30))
	e = p.ecran
	verifier("c'est bien mon camp", e.moi == 1 and e.reseau == r)
	await get_tree().create_timer(3).timeout
	e.monde.explore[5] = 130
	r._couper()
	await get_tree().process_frame
	await get_tree().process_frame
	verifier("coupure affichée", r.situation["type"] == "coupee" and e.hud._modale != null)
	verifier("reconnecté tout seul", await jusqu_a(func(): return p.ecran != e and r.on_joue(), 40))
	e = p.ecran
	verifier("exploration gardée", e.monde.explore[5] == 130)
	e.sauvegarder()
	verifier("l'hôte sauvegarde et s'en va", await jusqu_a(func(): return e.reseau == null, 40) and e.hud._modale != null)
	p.menu()
	p.ecran.amis()
	verifier("la partie rouverte s'annonce", await jusqu_a(func(): return r.trouves.values().any(func(x): return x["etat"] == 2), 40))
	r.rejoindre("127.0.0.1", "Bob", "russie")
	verifier("repris au même endroit", await jusqu_a(func(): return p.ecran is Partie, 40) and p.ecran.moi == 1 and p.ecran.monde.explore[5] == 130)
	e = p.ecran
	verifier("plantage de l'hôte : coupure", await jusqu_a(func(): return r.situation["type"] in ["coupee", "salon"], 40))
	verifier("revenu sans rien toucher", await jusqu_a(func(): return p.ecran != e and r.on_joue(), 40))
	e = p.ecran
	var t0 := e.sim.tour
	await jusqu_a(func(): return e.sim.tour > t0 + 90, 30)
	p.menu()
	await get_tree().create_timer(0.5).timeout
