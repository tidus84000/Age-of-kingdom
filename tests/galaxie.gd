extends SceneTree
## Mesure la course galactique : godot --headless -s tests/galaxie.gd [-- parties]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var nb: int = int(a[0]) if not a.is_empty() else 6
	var erreurs := 0
	for duree in 3:
		for taille in 3:
			var l := []
			for k in nb:
				var y := Galaxie.nouvelle(500 + k, [{"civ": "inde", "niveau": 3}, {"civ": "chine", "niveau": 3}, {"civ": "japon", "niveau": 3}], taille, duree)
				while y.gagnant < 0 and y.tour < 100000:
					y.avancer()
				erreurs += int(y.gagnant < 0)
				l.append(y.tour * 28 / 6000)
			l.sort()
			print("durée ", duree, " taille ", taille, " : minutes de jeu ", l)
	for cas in [[3, 3], [3, 3, 3, 3], [2, 4], [3, 5], [4, 5], [1, 3], [1, 2, 3, 4, 5]]:
		for taille in 3:
			var durees := []
			var gains := []
			gains.resize(cas.size())
			gains.fill(0)
			var eres := 0
			var portes := 0
			for k in nb:
				var ordre: Array = range(cas.size())
				var dec: int = k % cas.size()
				var camps := []
				for i in cas.size():
					camps.append({"civ": "europe", "niveau": cas[(i + dec) % cas.size()]})
				var g := Galaxie.nouvelle(100 + k / cas.size(), camps, taille)
				while g.gagnant < 0 and g.tour < 5 * 60 * 60:
					g.avancer()
				durees.append(g.tour / 300)
				if g.gagnant < 0:
					erreurs += 1
				else:
					gains[(g.gagnant + dec) % cas.size()] += 1
					portes += int(g.porte.get("reste", 1) <= 0)
					eres += g.empires[g.gagnant]["ere"]
			durees.sort()
			print(cas, " taille ", taille, " : minutes ", durees[0], "/", durees[nb / 2], "/", durees[-1], "  victoires ", gains, "  ère finale ", eres * 10 / nb / 10.0, "  portes ", portes)
	# Sauvegarde : deux copies avancent pareil
	var g1 := Galaxie.nouvelle(5, [{"civ": "inde", "niveau": 3}, {"civ": "chine", "niveau": 4}], 1)
	for i in 700:
		g1.avancer()
	var g2 := Galaxie.charger(g1.sauver())
	for i in 700:
		g1.avancer()
		g2.avancer()
	if g1.sauver() != g2.sauver():
		erreurs += 1
		print("ÉCHEC : la reprise diverge")
	print("OK" if erreurs == 0 else "ÉCHEC : %d" % erreurs)
	quit(1 if erreurs else 0)
