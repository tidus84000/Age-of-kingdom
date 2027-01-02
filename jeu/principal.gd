extends Node
## Point d'entrée : passe du menu à la partie et inversement.

const SAUVEGARDE := "user://partie.sav"

var ecran: Node
var reseau := Reseau.new()

func _ready() -> void:
	Son.installer(self)
	Son.charger_reglages()
	add_child(reseau)
	reseau.debut.connect(func(s, j):
		# Revenu dans la même partie : on garde ce qu'on avait exploré
		if ecran is Partie and ecran.reseau and ecran.identifiant == reseau.identifiant:
			reseau.vue = ecran.vue()
		_partie(s, reseau.vue, j))
	reseau.fermee.connect(func(raison):
		if ecran is Partie and ecran.reseau:
			ecran.hote_parti(raison)
		elif ecran is Menu:
			ecran.amis(raison))
	var a := OS.get_cmdline_user_args()
	if not a.is_empty() and a[0] in ["captures", "placement", "reseau"]:
		var c = load("res://tests/%s.gd" % a[0]).new()
		add_child(c)
		return
	menu()

func _changer(n: Node) -> void:
	if ecran:
		ecran.queue_free()
	ecran = n
	add_child(n)

func menu() -> void:
	Son.ambiance(false)
	reseau.fermer()
	Conquete.verifier()
	var m := Menu.new()
	m.reseau = reseau
	m.planete.connect(planete)
	m.galaxie.connect(galaxie)
	m.lancer.connect(nouvelle)
	m.continuer.connect(reprendre)
	m.mission.connect(mission)
	m.revoir.connect(func(id, acte): film(acte, func():
		menu()
		ecran.campagne(id)))
	m.didacticiel_choisi.connect(didacticiel)
	_changer(m)

func nouvelle(camps: Array, options: Dictionary) -> void:
	_partie(Simulation.nouvelle(randi() % 1000000, camps, options), {})

func mission(id: int) -> void:
	## La première mission d'un acte s'ouvre sur son film. Rejouer après une défaite y va tout droit.
	if Film.ouvre(id):
		film(Film.acte(id), commencer.bind(id))
	else:
		commencer(id)

func epilogue(etoiles: int) -> void:
	## La campagne s'achève : le film du décollage, puis ce qu'elle a ouvert.
	var suite := func():
		menu()
		ecran.epilogue(etoiles)
	if Film.existe(Film.FIN):
		film(Film.FIN, suite)
	else:
		suite.call()

func film(acte: int, suite: Callable) -> void:
	var f := Film.new()
	f.acte_ = acte
	f.fini.connect(suite, CONNECT_DEFERRED)
	_changer(f)

func commencer(id: int) -> void:
	if id < 0:
		didacticiel(Didacticiel.chapitre_de(id))
		return
	Campagne.choisir(id, Campagne.peuple_de(id), Campagne.difficulte_de(id))  # même sans y avoir touché
	var o := Mission.options(id, Campagne.peuple_de(id), Campagne.difficulte_de(id))
	o[1]["climat"] = 1
	_partie(Simulation.nouvelle(int(Donnees.campagne["missions"][id]["graine"]), o[0], o[1]), {})

func didacticiel(chapitre: int) -> void:
	_partie(Didacticiel.partie_neuve(chapitre, Campagne.civ), {})

func galaxie(g: Galaxie) -> Galactique:
	reseau.fermer()
	var x := Galactique.new()
	x.g = g
	x.quitter.connect(menu)
	x.descendre.connect(func(camps, options): _partie(Galactique.bataille(camps, options), {}, -1, true))
	_changer(x)
	return x

func _remonter(victoire: bool) -> void:
	var g := Galactique.lire()
	if g == null:
		menu()
	else:
		galaxie(g).revenir(victoire)

func planete(id: String, civ: String) -> void:
	if not Conquete.partir(id):
		return
	var o := Conquete.partie(id, civ)
	_partie(Simulation.nouvelle(randi() % 1000000, o[0], o[1]), {})

func reprendre() -> void:
	var f := FileAccess.open(SAUVEGARDE, FileAccess.READ)
	if f == null:
		return
	var d = f.get_var()
	var s: Simulation = Simulation.charger(d["sim"]) if d is Dictionary and d.has("sim") else null
	if s == null:
		DirAccess.remove_absolute(SAUVEGARDE)
		menu()
		return
	_partie(s, d["vue"])

func _partie(s: Simulation, vue: Dictionary, moi := -1, depuis_galaxie := false) -> void:
	Son.ambiance(true)
	if moi < 0 and Conquete.vol.get("id", "") != ("" if depuis_galaxie or vue.get("galaxie", false) else s.planete):
		Conquete.rembourser()  # une autre partie prend la place du voyage en cours
	var p := Partie.new()
	p.sim = s
	p.etat_vue = vue
	p.depuis_galaxie = depuis_galaxie or vue.get("galaxie", false)
	p.remonter.connect(_remonter)
	if moi >= 0:
		p.moi = moi
		p.reseau = reseau
		p.identifiant = reseau.identifiant
	p.vers_espace.connect(func():
		menu()
		ecran.espace())
	p.quitter.connect(menu)
	p.mission_suivante.connect(func(id):
		menu()
		ecran.campagne(id))
	p.rejouer_mission.connect(commencer)
	p.epilogue.connect(epilogue)
	_changer(p)
