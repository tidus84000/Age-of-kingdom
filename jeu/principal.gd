extends Node
## Point d'entrée : passe du menu à la partie et inversement.

const SAUVEGARDE := "user://partie.sav"

var ecran: Node

func _ready() -> void:
	Son.installer(self)
	var a := OS.get_cmdline_user_args()
	if not a.is_empty() and a[0] in ["captures", "placement"]:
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
	var m := Menu.new()
	m.lancer.connect(nouvelle)
	m.continuer.connect(reprendre)
	_changer(m)

func nouvelle(camps: Array, options: Dictionary) -> void:
	_partie(Simulation.nouvelle(randi() % 1000000, camps, options), {})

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

func _partie(s: Simulation, vue: Dictionary) -> void:
	Son.ambiance(true)
	var p := Partie.new()
	p.sim = s
	p.etat_vue = vue
	p.quitter.connect(menu)
	_changer(p)
