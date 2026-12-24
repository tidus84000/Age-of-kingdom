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
	get_tree().create_timer(200).timeout.connect(func():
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
	await jusqu_a(func(): return e.sim.tour > 200, 40)
	verifier("ordres des deux joueurs appliqués", e.sim.joueurs[0]["poids"][1] == 6 and e.sim.joueurs[1]["poids"][1] == 6)
	verifier("tricherie refusée", e.sim.joueurs[0]["niveau"] == 0 and not e.sim.joueurs[0]["elimine"])
	if role == "hote":
		verifier("aucun écart entre les deux jeux", e.reseau.a_resynchroniser.is_empty() and e.reseau._controles.size() >= 3)
	else:
		# On fausse exprès sa copie : l'hôte doit la réparer
		var avant := e.sim
		e.sim.joueurs[1]["stock"][0] += 5000
		verifier("copie faussée réparée par l'hôte", await jusqu_a(func(): return e.sim != avant, 20))
		await jusqu_a(func(): return e.sim.tour > 330, 30)
		print(role, " tour ", e.sim.tour)
		r.fermer()
		get_tree().quit(1 if erreurs else 0)
		return
	verifier("départ de l'ami : un bot le remplace", await jusqu_a(func(): return e.sim.joueurs[1]["niveau"] == 3, 60))
	var t0 := e.sim.tour
	await jusqu_a(func(): return e.sim.tour > t0 + 30, 10)
	verifier("la partie continue", e.sim.tour > t0 + 30)
	print("SUCCÈS" if erreurs == 0 else "%d ÉCHECS" % erreurs)
	get_tree().quit(1 if erreurs else 0)
