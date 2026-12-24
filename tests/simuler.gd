extends SceneTree
## Tests sans écran :
##   godot --headless -s tests/simuler.gd            -> vérifications
##   godot --headless -s tests/simuler.gd -- duels 6 -> équilibrage des civilisations
##   godot --headless -s tests/simuler.gd -- niveaux 6

const LIMITE := 10 * 60 * 45

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var ok := true
	if a.is_empty():
		ok = _verifier()
	elif a[0] == "duels":
		_duels(int(a[1]))
	elif a[0] == "niveaux":
		_niveaux(int(a[1]))
	elif a[0] == "voir":
		_voir(int(a[1]), int(a[2]), int(a[3]))
	quit(0 if ok else 1)

func _jouer(g: int, civs: Array, niv: Array) -> Simulation:
	var s := Simulation.nouvelle(g, civs, niv)
	while s.gagnant == -2 and s.tour < LIMITE:
		s.avancer()
		s.evenements.clear()
	return s

func _verifier() -> bool:
	var ok := true
	# 1. Même graine = même partie, et une sauvegarde ne change rien
	var a := Simulation.nouvelle(42, ["russie", "japon"], [4, 5])
	var b := Simulation.nouvelle(42, ["russie", "japon"], [4, 5])
	for i in 6000:
		a.avancer()
		b.avancer()
		if i in [700, 2500, 4300]:
			b = Simulation.charger(bytes_to_var(var_to_bytes(b.sauver())))
	ok = _dire("déterminisme et sauvegarde", a.empreinte() == b.empreinte()) and ok
	# 2. Les parties se terminent
	var finies := 0
	for g in 4:
		var s := _jouer(100 + g, ["europe", "chine"], [3, 3])
		finies += 1 if s.gagnant >= 0 else 0
	ok = _dire("parties terminées : %d/4" % finies, finies >= 3) and ok
	# 3. On ne construit pas à crédit
	var s := Simulation.nouvelle(7, ["inde", "europe"], [0, 0])
	s.joueurs[0]["stock"] = [0, 0, 0]
	s.commander({"j": 0, "t": "former", "type": "villageois"})
	s.commander({"j": 0, "t": "construire", "type": "camp", "x": 15, "y": 30})
	s.avancer()
	ok = _dire("rien n'est gratuit", s.en_file(0) == 0 and s.nombre(0, "camp") == 0) and ok
	# 4. Les villageois travaillent seuls
	for i in 600:
		s.avancer()
	ok = _dire("récolte autonome", s.joueurs[0]["bilan"]["recolte"] > 60) and ok
	return ok

func _dire(nom: String, ok: bool) -> bool:
	print("OK     " if ok else "ÉCHEC  ", nom)
	return ok

func _duels(n: int) -> void:
	var civs: Array = Donnees.civilisations.keys()
	var v := {}
	var m := {}
	var durees := []
	for i in civs.size():
		for k in range(i + 1, civs.size()):
			for g in n:
				var paire := [civs[i], civs[k]] if g % 2 == 0 else [civs[k], civs[i]]
				var s := _jouer(1000 + g * 31 + i * 7 + k, paire, [4, 4])
				for c in paire:
					m[c] = m.get(c, 0) + 1
				if s.gagnant >= 0:
					v[paire[s.gagnant]] = v.get(paire[s.gagnant], 0) + 1
				durees.append(s.tour / 600)
	for c in civs:
		print("%-12s %3d %%" % [c, 100 * v.get(c, 0) / m[c]])
	durees.sort()
	print("durée médiane : %d min, max %d" % [durees[durees.size() / 2], durees[-1]])

func _niveaux(n: int) -> void:
	for a in range(1, 5):
		var v := 0
		var t := 0
		var nuls := 0
		for g in n:
			var niv := [a, a + 1] if g % 2 == 0 else [a + 1, a]
			var s := _jouer(500 + g * 17, ["europe", "europe"], niv)
			t += s.tour
			if s.gagnant < 0:
				nuls += 1
			elif niv[s.gagnant] == a + 1:
				v += 1
		print("niveau %d bat niveau %d : %d/%d (nuls %d), %d min en moyenne" % [a + 1, a, v, n, nuls, t / n / 600])

func _voir(g: int, n1: int, n2: int) -> void:
	var s := Simulation.nouvelle(g, ["europe", "europe"], [n1, n2])
	var t0 := Time.get_ticks_msec()
	while s.gagnant == -2 and s.tour < LIMITE:
		s.avancer()
		s.evenements.clear()
		if s.tour % 900 == 0:
			var l := "%4.1f min" % (s.tour / 600.0)
			for j in 2:
				l += " | v%d m%s pop %d/%d g%d stock %s age %d bat %d" % [s.nombre(j, "villageois"), s.par_metier(j), s.population(j), s.population_max(j), s.population(j) - s.nombre(j, "villageois"), s.joueurs[j]["stock"], s.joueurs[j]["age"], s.batiments[j].size()]
			print(l)
	print("gagnant ", s.gagnant, " tour ", s.tour, " ms/tour ", float(Time.get_ticks_msec() - t0) / s.tour, " ", s.joueurs[0]["bilan"], s.joueurs[1]["bilan"])
