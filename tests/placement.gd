extends Node
## Le jeu doit toujours proposer un emplacement valable.
func _ready() -> void:
	var rates := 0
	for g in 25:
		var p := Partie.new()
		p.sim = Simulation.nouvelle(g, [{"civ": "japon", "niveau": 0}, {"civ": "europe", "niveau": 1}])
		add_child(p)
		p.sim.joueurs[0]["stock"] = [9000, 9000, 9000, 9000, 9000, 9000]
		for t in ["hutte", "camp", "tour", "depot", "champ", "hutte", "hutte", "hutte"]:
			p.commencer_placement(t)
			if not p.monde.fantome["ok"]:
				rates += 1
				print("graine ", g, " ", t, " ", p.monde.fantome, " centre ", (Monde.vers_carte(p.centre) / 1000.0))
				p.annuler_placement()
			else:
				p.valider_placement()
			p.sim.avancer()
		p.free()
	print("placements ratés : ", rates)
	get_tree().quit(1 if rates else 0)
