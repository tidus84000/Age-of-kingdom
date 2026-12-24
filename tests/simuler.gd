extends SceneTree
## Tests sans écran :
##   godot --headless -s tests/simuler.gd              -> vérifications
##   godot --headless -s tests/simuler.gd -- duels 6   -> équilibrage des civilisations
##   godot --headless -s tests/simuler.gd -- niveaux 6 -> progression des bots
##   godot --headless -s tests/simuler.gd -- voir 1 104 3 3 3 3 3 3 -> suivre une partie (graine, carte, niveaux)

const LIMITE := 10 * 60 * 60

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
		_voir(a)
	quit(0 if ok else 1)

func camps(civs: Array, niv: Array) -> Array:
	var r := []
	for i in civs.size():
		r.append({"civ": civs[i], "niveau": niv[i], "equipe": i})
	return r

func _jouer(g: int, civs: Array, niv: Array, options := {}) -> Simulation:
	var s := Simulation.nouvelle(g, camps(civs, niv), options)
	while s.gagnant == -2 and s.tour < LIMITE:
		s.avancer()
		s.evenements.clear()
	return s

func _verifier() -> bool:
	var ok := true
	# 1. Même graine = même partie, et une sauvegarde ne change rien
	for x in [[["russie", "japon"], [4, 5], {}, 6000], [["russie", "japon", "inde", "chine"], [3, 5, 4, 2], {"taille": 84, "age": 4}, 4000]]:
		var a := Simulation.nouvelle(42, camps(x[0], x[1]), x[2])
		var b := Simulation.nouvelle(42, camps(x[0], x[1]), x[2])
		for i in x[3]:
			a.avancer()
			b.avancer()
			if i in [700, 2500, 4303]:
				b = Simulation.charger(bytes_to_var(var_to_bytes(b.sauver())))
		ok = _dire("déterminisme et sauvegarde à %d joueurs" % x[0].size(), a.empreinte() == b.empreinte()) and ok
	# 2. Les parties se terminent
	var finies := 0
	for g in 4:
		var s := _jouer(100 + g, ["europe", "chine"], [4, 4], {"age": g * 3})
		finies += 1 if s.gagnant >= 0 else 0
	ok = _dire("parties terminées : %d/4" % finies, finies >= 3) and ok
	# 3. On ne construit pas à crédit, ni ce qui n'est pas encore inventé
	var s := Simulation.nouvelle(7, camps(["inde", "europe"], [0, 0]))
	s.joueurs[0]["stock"] = [0, 0, 0, 0, 0, 0]
	s.commander({"j": 0, "t": "former", "type": "villageois"})
	s.avancer()
	ok = _dire("rien n'est gratuit", s.en_file(0) == 0) and ok
	s.joueurs[0]["stock"] = [9000, 9000, 9000, 9000, 9000, 9000]
	s.commander({"j": 0, "t": "construire", "type": "atelier", "x": s.departs[0].x + 5, "y": s.departs[0].y})
	s.avancer()
	ok = _dire("pas d'atelier à l'âge de pierre", s.nombre(0, "atelier") == 0) and ok
	# 4. Les villageois travaillent seuls
	for i in 600:
		s.avancer()
	ok = _dire("récolte autonome", s.joueurs[0]["bilan"]["recolte"] > 60) and ok
	s.joueurs[0]["stock"] = [10, 900, 10, 0, 0, 0]
	s.joueurs[0]["poids"] = [2, 3, 0, 0, 0, 0]
	for i in 60:
		s.avancer()
	var avant := s.par_metier(0)
	for g in s.gisements:
		if g.type == "rocher" and s.distance(s.batiments[0][0], g) < 9000:
			s.commander({"j": 0, "t": "renfort", "cible": g.id})
			break
	for i in 120:
		s.avancer()
	var apres := s.par_metier(0)
	ok = _dire("renfort pris sur la ressource la plus fournie", apres[2] == 1 and apres[1] == avant[1] - 1) and ok
	# Un ordre va jusqu'au bout, puis le villageois reprend son travail
	var ouvrier: Entite = null
	for u in s.unites[0]:
		if u.etat == Entite.RECOLTE:
			ouvrier = u
	var metier := ouvrier.metier
	var but := s.case_libre_autour(s.batiments[0][0], s.departs[0] + (Vector2i(24, 24) - s.departs[0]) / 2)
	but = s._places(s.departs[0] + (Vector2i(24, 24) - s.departs[0]) * 2 / 3, 1)[0]
	s.commander({"j": 0, "t": "aller", "ids": [ouvrier.id], "x": but.x * 1000 + 500, "y": but.y * 1000 + 500})
	var arrive := false
	for i in 400:
		s.avancer()
		arrive = arrive or s.case_de(ouvrier) == but
		if arrive and ouvrier.metier >= 0:
			break
	ok = _dire("ordre accompli jusqu'au bout, puis reprise", arrive and ouvrier.metier == metier) and ok
	# Dépôt neuf : le bâtisseur y vide son sac et exploite la ressource la plus proche
	var roc: Entite = null
	for g in s.gisements:
		if g.type == "rocher" and s.distance(s.batiments[0][0], g) > 7000 and s.distance(s.batiments[0][0], g) < 16000:
			roc = g
	s.joueurs[0]["stock"] = [0, 60, 0, 0, 0, 0]
	var pose := Vector2i(-1, -1)
	for r in range(1, 5):
		for x in range(roc.cx - r - 1, roc.cx + r + 1):
			for y in range(roc.cy - r - 1, roc.cy + r + 1):
				if pose.x < 0 and s.peut_placer("depot", x, y):
					pose = Vector2i(x, y)
	s.commander({"j": 0, "t": "construire", "type": "depot", "x": pose.x, "y": pose.y})
	s.avancer()
	var batisseurs: Array = s.unites[0].filter(func(u): return u.etat == Entite.VERS_CHANTIER)
	for b in batisseurs:
		b.charge = 5000
		b.charge_type = 1
	var ok_depot := false
	for i in 900:
		s.avancer()
		if s.nombre(0, "depot", true) == 1:
			var d: Entite = s.batiments[0][-1]
			for k in 3:
				s.avancer()
			ok_depot = batisseurs.all(func(b): return b.metier >= 0 and s.ents.has(b.gisement) and s.distance(s.ents[b.gisement], d) < 6000)
			break
	ok = _dire("dépôt neuf : sac vidé, récolte au plus près", ok_depot) and ok
	# Abri : à l'intérieur, personne ne peut les viser ; l'alerte finie, tous retravaillent
	s.commander({"j": 0, "t": "alerte"})
	for i in 200:
		s.avancer()
	var caches: int = s.unites[0].filter(func(u): return u.abri > 0).size()
	s.commander({"j": 0, "t": "sortir", "cible": 0})
	for i in 30:
		s.avancer()
	ok = _dire("abri et sortie", caches == s.unites[0].size() and s.par_metier(0)[6] == 0) and ok
	# 4 bis. File d'attente : l'unité part dès que les ressources arrivent, et s'annule
	s.joueurs[0]["stock"] = [0, 0, 0, 0, 0, 0]
	s.joueurs[0]["poids"] = [0, 1, 0, 0, 0, 0]
	for i in 3:
		s.commander({"j": 0, "t": "former", "type": "villageois", "attendre": true})
	s.avancer()
	s.commander({"j": 0, "t": "annuler_attente", "i": 2})
	s.avancer()
	var mise: bool = s.joueurs[0]["attente"].size() == 2 and s.en_file(0) == 0
	s.joueurs[0]["stock"][0] = 60
	for i in 10:
		s.avancer()
	ok = _dire("file d'attente", mise and s.en_file(0) == 1 and s.joueurs[0]["attente"].size() == 1) and ok
	# 4 ter. Réparer s'apprend à l'âge du fer, soigner au Moyen Âge
	var f: Entite = s.batiments[0][0]
	f.pv = f.pv_max / 2
	s.commander({"j": 0, "t": "tout_reparer"})
	for i in 200:
		s.avancer()
	ok = _dire("pas de réparation au début", f.pv == f.pv_max / 2) and ok
	var m := Simulation.nouvelle(9, camps(["inde", "europe"], [0, 0]), {"age": 3})
	f = m.batiments[0][0]
	f.pv = f.pv_max / 2
	var blesse := m._creer_unite("melee", 0, m.departs[0] + Vector2i(-2, 0))
	blesse.pv = blesse.pv_max / 4
	m._creer_unite("soin", 0, m.departs[0] + Vector2i(-3, 0))
	m.commander({"j": 0, "t": "tout_reparer"})
	for i in 400:
		m.avancer()
	ok = _dire("réparation et soins", f.pv > f.pv_max * 6 / 10 and blesse.pv == blesse.pv_max) and ok
	# 5. Les dix âges s'enchaînent
	for i in 9:
		s.joueurs[0]["stock"] = [9000, 9000, 9000, 9000, 9000, 9000]
		s.commander({"j": 0, "t": "evoluer", "voie": "b"})
		for k in 610:
			s.avancer()
	ok = _dire("les dix âges s'enchaînent", s.joueurs[0]["age"] == 9) and ok
	# 6. Victoire par la fusée
	s.joueurs[0]["stock"] = [9000, 9000, 9000, 9000, 9000, 9000]
	for r in range(5, 14):
		s.commander({"j": 0, "t": "construire", "type": "fusee", "x": s.departs[0].x + r, "y": s.departs[0].y - 5})
	for i in 5000:
		s.avancer()
	ok = _dire("victoire spatiale", s.gagnant == 0) and ok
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

func _voir(a: Array) -> void:
	var niv := a.slice(3).map(func(x): return int(x))
	var civs: Array = Donnees.civilisations.keys().slice(0, niv.size())
	var s := Simulation.nouvelle(int(a[1]), camps(civs, niv), {"taille": int(a[2])})
	var t0 := Time.get_ticks_usec()
	var pire := 0
	while s.gagnant == -2 and s.tour < LIMITE:
		var t1 := Time.get_ticks_usec()
		s.avancer()
		pire = maxi(pire, Time.get_ticks_usec() - t1)
		s.evenements.clear()
		if s.tour % 1800 == 0:
			print("--- %d min, %.2f ms/tour, pire %.1f ms" % [s.tour / 600, (Time.get_ticks_usec() - t0) / 1000.0 / 1800, pire / 1000.0])
			t0 = Time.get_ticks_usec()
			pire = 0
			for j in niv.size():
				if not s.joueurs[j]["elimine"]:
					var arm := {}
					for u in s.unites[j]:
						arm[u.type] = arm.get(u.type, 0) + 1
					print("  %d n%d âge %d pop %d/%d stock %s métiers %s %s bat %d" % [j, niv[j], s.joueurs[j]["age"], s.population(j), s.population_max(j), s.joueurs[j]["stock"], s.par_metier(j), arm, s.batiments[j].size()])
	print("gagnant ", s.gagnant, " à ", s.tour / 600, " min")
