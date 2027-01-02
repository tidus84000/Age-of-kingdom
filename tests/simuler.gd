extends SceneTree
## Tests sans écran :
##   godot --headless -s tests/simuler.gd              -> vérifications
##   godot --headless -s tests/simuler.gd -- duels 6   -> équilibrage des civilisations
##   godot --headless -s tests/simuler.gd -- niveaux 6 -> progression des bots
##   godot --headless -s tests/simuler.gd -- styles 8  -> équilibrage des caractères
##   godot --headless -s tests/simuler.gd -- campagne 4 1 -> un bot de ce niveau joue les missions (difficulté 0 à 2)
##   godot --headless -s tests/simuler.gd -- voir 1 104 3 3 3 3 3 3 -> suivre une partie (graine, carte, niveaux)

const LIMITE := 10 * 60 * 60

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var ok := true
	if a.is_empty():
		ok = _verifier()
	elif a[0] == "duels":
		_duels(int(a[1]), int(a[2]) if a.size() > 2 else 0, int(a[3]) if a.size() > 3 else 0)
	elif a[0] == "niveaux":
		_niveaux(int(a[1]))
	elif a[0] == "styles":
		_styles(int(a[1]))
	elif a[0] == "chasse":
		ok = _chasse()
	elif a[0] == "epoques":
		ok = _epoques()
	elif a[0] == "portage":
		ok = _portage()
	elif a[0] == "climat":
		ok = _climat()
	elif a[0] == "carcasses":
		ok = _carcasses()
	elif "rempart" in a:
		ok = _rempart()
	elif a[0] == "tardif":
		ok = _tardif()
	elif a[0] == "consignes":
		ok = _consignes()
	elif a[0] == "faune":
		ok = _faune()
	elif a[0] == "ponts":
		ok = _ponts()
	elif a[0] == "pieges":
		ok = _pieges()
	elif a[0] == "lieux":
		ok = _lieux()
	elif a[0] == "etoiles":
		ok = _etoiles()
	elif a[0] == "recoltes":
		ok = _recoltes()
	elif a[0] == "ciel":
		ok = _ciel()
	elif a[0] == "champions":
		ok = _champions()
	elif a[0] == "paliers":
		ok = _paliers()
	elif a[0] == "rovers":
		ok = _rovers()
	elif a[0] == "alertes":
		ok = _alertes()
	elif a[0] == "brouillard":
		ok = _brouillard()
	elif a[0] == "prudents":
		ok = _prudents()
	elif a[0] == "quais":
		ok = _quais()
	elif a[0] == "pionniers":
		ok = _pionniers()
	elif a[0] == "matiere":
		ok = _matiere()
	elif a[0] == "mondes":
		_mondes(int(a[1]) if a.size() > 1 else 4)
	elif a[0] == "peuples":
		ok = _peuples()
	elif a[0] == "uniques":
		ok = _uniques()
	elif a[0] == "campagne":
		_campagne(int(a[1]), int(a[2]), a[3] if a.size() > 3 else "")
	elif a[0] == "voir":
		_voir(a)
	quit(0 if ok else 1)

func camps(civs: Array, niv: Array) -> Array:
	var r := []
	for i in civs.size():
		r.append({"civ": civs[i], "niveau": niv[i], "equipe": i, "style": "peuple"})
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
	ok = _climat() and ok
	ok = _ponts() and ok
	ok = _ciel() and ok
	ok = _pieges() and ok
	ok = _recoltes() and ok
	ok = _etoiles() and ok
	ok = _chasse() and ok
	ok = _portage() and ok
	ok = _epoques() and ok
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
	# 4 quater. Rempart : l'ennemi doit ouvrir une brèche, les nôtres passent par la porte
	var r := Simulation.nouvelle(5, camps(["inde", "europe"], [0, 0]), {"age": 3})
	r.mission = {"difficulte": 1}
	Mission._rempart(r, 0, r.departs[0] + Vector2i(1, 1), 8)
	r.mission = {}
	var nb_murs := r.nombre(0, "mur")
	var dehors: Vector2i = r._places(r.departs[0] + (r.departs[1] - r.departs[0]) * 45 / 100, 1)[0]
	var ami := r._creer_unite("melee", 0, r.departs[0] + Vector2i(-2, 0))
	r.commander({"j": 0, "t": "aller", "ids": [ami.id], "x": dehors.x * 1000 + 500, "y": dehors.y * 1000 + 500})
	var sorti := false
	for i in 400:
		r.avancer()
		sorti = sorti or r.case_de(ami) == dehors
	ok = _dire("la porte s'ouvre aux nôtres", sorti and r.nombre(0, "mur") == nb_murs and r.nombre(0, "porte") >= 3) and ok
	ami.pv = 0
	r._morts = true
	var assaillants := []
	for i in 14:
		assaillants.append(r._creer_unite("melee", 1, r._places(dehors, 14)[i]).id)
	r.commander({"j": 1, "t": "assaut", "ids": assaillants, "x": r.departs[0].x * 1000 + 1500, "y": r.departs[0].y * 1000 + 1500})
	var dedans := -1
	for i in 1500:
		r.avancer()
		var f0: Entite = r.batiments[0][0]
		if dedans < 0 and r.unites[1].any(func(u): return u.type == "melee" and maxi(absi(u.x - f0.x), absi(u.y - f0.y)) < 6500):
			dedans = i
	ok = _dire("les murs retiennent l'ennemi, puis cèdent (%d s)" % (dedans / 10), dedans > 120 and r.nombre(0, "mur") + r.nombre(0, "porte") < nb_murs + 4) and ok
	r = Simulation.nouvelle(5, camps(["inde", "europe"], [0, 0]), {"age": 1})
	r.joueurs[0]["stock"] = [500, 500, 0, 0, 0, 0]
	var ligne := []
	for i in 8:
		ligne.append(r.departs[0] + Vector2i(i - 2, -4))
	r.commander({"j": 0, "t": "murer", "cases": ligne})
	r.avancer()
	var poses := r.nombre(0, "mur")
	for i in 900:
		r.avancer()
	ok = _dire("ligne de murs bâtie d'une traite (%d)" % poses, poses >= 5 and r.nombre(0, "mur", true) == poses and r.par_metier(0)[6] == 0) and ok
	var mu: Entite = r.batiments[0][-1]
	r.commander({"j": 0, "t": "construire", "type": "porte", "x": mu.cx, "y": mu.cy})
	for i in 300:
		r.avancer()
	ok = _dire("une porte percée dans un mur", r.nombre(0, "porte", true) == 1 and r.nombre(0, "mur") == poses - 1) and ok
	# 4 quater bis. Marine, château et bélier
	r = Simulation.nouvelle(8, camps(["russie", "chine"], [0, 0]), {"relief": "lac", "taille": 64, "age": 4})
	r.joueurs[0]["stock"] = [5000, 5000, 5000, 5000, 5000, 5000]
	var quai := Vector2i(-1, -1)
	var dq := 1 << 40
	for p in r.mers:
		var v: Vector2i = p - r.departs[0]
		if v.length_squared() < dq and r.peut_placer("port", p.x, p.y):
			dq = v.length_squared()
			quai = p
	ok = _dire("le lac accueille un port, la terre non", quai.x >= 0 and not r.peut_placer("port", r.departs[0].x + 5, r.departs[0].y)) and ok
	r.commander({"j": 0, "t": "construire", "type": "port", "x": quai.x, "y": quai.y})
	for i in 900:
		r.avancer()
	ok = _dire("port bâti depuis la rive", r.nombre(0, "port", true) == 1) and ok
	for i in 2:
		r.commander({"j": 0, "t": "former", "type": "peche"})
		r.commander({"j": 0, "t": "former", "type": "navire"})
	for u in r.unites[0]:
		if u.type == "villageois":
			u.pv = 0
	r._morts = true
	for i in 1500:
		r.avancer()
	var a_flot: bool = r.unites[0].all(func(u): return not u.type in Simulation.MARINE or r.eau.has(r.case_de(u)))
	var repas: int = r.joueurs[0]["stock"][0]
	for i in 600:
		r.avancer()
	ok = _dire("la pêche nourrit (+%d en une minute), les bateaux restent sur l'eau" % (r.joueurs[0]["stock"][0] - repas), a_flot and r.nombre(0, "navire") == 2 and r.joueurs[0]["stock"][0] > repas) and ok
	# Un navire coulé par des tireurs sur la rive, jamais par des lanciers
	var nav: Entite = r.unites[0].filter(func(u): return u.type == "navire")[0]
	var rive: Vector2i = r._places(r.case_de(nav), 1)[0]
	r.commander({"j": 0, "t": "aller", "ids": [nav.id], "x": rive.x * 1000, "y": rive.y * 1000})
	for i in 200:
		r.avancer()
	var pvn := nav.pv
	var l1 := r._creer_unite("lance", 1, r._places(rive, 1)[0])
	var sous := l1.pv
	for i in 40:
		r.avancer()
	var intact: bool = nav.pv >= pvn and l1.pv < sous
	for i in 24:
		r._creer_unite("tir", 1, r._places(rive, 24)[i])
	for i in 500:
		r.avancer()
	ok = _dire("navire : hors d'atteinte des lances (%s), coulé par les tireurs (vie %d, distance %d, tireurs %d)" % [intact, nav.pv, Simulation.CASE * int((rive - r.case_de(nav)).length()), r.nombre(1, "tir")], intact and nav.pv <= 0) and ok
	for i in 400:
		r.avancer()
	r = Simulation.nouvelle(5, camps(["inde", "europe"], [0, 0]), {"age": 3})
	var place: Vector2i = r.departs[0] + Vector2i(-6, 0)
	for k in 200:
		if r.peut_placer("chateau", place.x, place.y):
			break
		place = r.departs[0] + Vector2i(r.rng.randi_range(-9, 9), r.rng.randi_range(-9, 9))
	var ch := r._creer_batiment("chateau", 0, place.x, place.y, true)
	var essai := {}
	for type in ["belier", "tir"]:
		ch.pv = ch.pv_max
		var troupe := []
		for i in 6:
			troupe.append(r._creer_unite(type, 1, r._places(place + Vector2i(6, 2), 6)[i]).id)
		r.commander({"j": 1, "t": "attaquer", "ids": troupe, "cible": ch.id})
		for i in 400:
			r.avancer()
		essai[type] = ch.pv_max - ch.pv
		for i in troupe:
			if r.ents.has(i):
				r.ents[i].pv = 0
		r._morts = true
		r.avancer()
	ok = _dire("les béliers ouvrent un château, pas les archers (%d %% contre %d %%)" % [essai["belier"] * 100 / ch.pv_max, essai["tir"] * 100 / ch.pv_max], essai["belier"] > essai["tir"] * 5) and ok
	for relief in ["lac", "baies"]:
		for nb in [2, 4]:
			var x := Simulation.nouvelle(31, camps(["japon", "russie", "inde", "chine"].slice(0, nb), [4, 4, 4, 4].slice(0, nb)), {"relief": relief, "taille": 64})
			var bat := 0
			for i in 9000:
				x.avancer()
				x.evenements.clear()
				if i == 4000:
					x = Simulation.charger(bytes_to_var(var_to_bytes(x.sauver())))
			for q in nb:
				bat = maxi(bat, x.nombre(q, "peche") + x.nombre(q, "navire") + x.nombre(q, "bombarde"))
			ok = _dire("carte « %s » à %d : %d cases navigables, jusqu'à %d bateaux par bot" % [relief, nb, x.mers.size(), bat], bat >= 3) and ok
	# 4 sexies. Recherche, prêtres, aviation, transports, unités uniques
	r = Simulation.nouvelle(6, camps(["japon", "russie"], [0, 0]), {"age": 6, "taille": 64})
	r.joueurs[0]["stock"] = [9000, 9000, 9000, 9000, 9000, 9000]
	var base: Vector2i = r.departs[0]
	var poser := func(type: String) -> Entite:
		for d in range(4, 16):
			for x in range(-d, d + 1):
				for y in range(-d, d + 1):
					if r.peut_placer(type, base.x + x, base.y + y, 1):
						return r._creer_batiment(type, 0, base.x + x, base.y + y, true)
		return null
	var uni: Entite = poser.call("universite")
	var att: int = r.stats[0]["melee"]["attaque"]
	r.commander({"j": 0, "t": "rechercher", "tech": "metallurgie", "batiment": uni.id})
	r.commander({"j": 0, "t": "rechercher", "tech": "metallurgie", "batiment": uni.id})
	r.commander({"j": 0, "t": "rechercher", "tech": "lames", "batiment": uni.id})
	r.avancer()
	var file_ok := uni.etudes == ["metallurgie"]
	for i in 800:
		r.avancer()
	ok = _dire("une amélioration se paie une fois et renforce l'armée", file_ok and r.stats[0]["melee"]["attaque"] > att and "metallurgie" in r.joueurs[0]["techs"] and r.stats[1]["melee"]["attaque"] < r.stats[0]["melee"]["attaque"]) and ok
	ok = _dire("unité unique réservée à sa civilisation", r.debloque(0, "samourai") and not r.debloque(0, "paladin") and not r.debloque(1, "samourai") and r.unique_de(1) == "droujinnik") and ok
	var loin: Vector2i = r._places(Vector2i(32, 32), 1)[0]
	var pr := r._creer_unite("pretre", 0, loin)
	var vic := r._creer_unite("melee", 1, r._places(loin + Vector2i(4, 0), 1)[0])
	vic.etat = Entite.MARCHE  # il ne se défend pas
	r.commander({"j": 0, "t": "attaquer", "ids": [pr.id], "cible": vic.id})
	for i in 90:
		vic.dest = Vector2i(vic.x, vic.y)
		vic.cible = 0
		vic.recharge = 50
		r.avancer()
	ok = _dire("le prêtre convertit un soldat", vic.joueur == 0 and vic in r.unites[0] and not vic in r.unites[1]) and ok
	vic.pv = vic.pv_max / 2
	var pv0 := vic.pv
	for i in 200:
		r.avancer()
	ok = _dire("puis il le soigne", vic.pv > pv0) and ok
	var char_ := r._creer_unite("siege", 1, loin)
	ok = _dire("pas d'engin converti sans Rédemption", not r.convertible(0, char_)) and ok
	char_.pv = 0
	var avion := r._creer_unite("bombardier", 1, loin)
	var canon := r._creer_unite("siege", 0, loin)
	ok = _dire("les canons n'atteignent pas le ciel, les tireurs si", not r._peut_viser(canon, avion) and r._peut_viser(r._creer_unite("tir", 0, loin), avion)) and ok
	r = Simulation.nouvelle(6, camps(["japon", "russie"], [0, 0]), {"age": 7, "taille": 64})
	var bombes := []
	for i in 6:
		bombes.append(r._creer_unite("bombardier", 0, r.departs[0]).id)
	var cible_: Entite = r.batiments[1][0]
	r.commander({"j": 0, "t": "attaquer", "ids": bombes, "cible": cible_.id})
	for i in 900:
		r.avancer()
	ok = _dire("les bombardiers volent par-dessus tout (foyer à %d %%)" % (100 * maxi(0, cible_.pv) / cible_.pv_max), cible_.pv < cible_.pv_max * 7 / 10) and ok
	r = Simulation.nouvelle(12, camps(["europe", "inde"], [0, 0]), {"age": 3, "relief": "iles", "taille": 64})
	var sep: bool = r.ile(r.departs[0] + Vector2i(-1, -1)) != r.ile(r.departs[1] + Vector2i(-1, -1))
	var bac := r._creer_unite("transport", 0, r._places(r.departs[0], 1, r._mer)[0])
	var troupe_ := []
	for i in 12:
		troupe_.append(r._creer_unite("melee", 0, r._places(r.departs[0] + Vector2i(4, 4), 12)[i]).id)
	r.commander({"j": 0, "t": "embarquer", "ids": troupe_, "cibles": [bac.id]})
	for i in 500:
		r.avancer()
	var montes := r.abrites(bac)
	r.commander({"j": 0, "t": "debarquer", "ids": [bac.id], "x": r.departs[1].x * 1000, "y": r.departs[1].y * 1000})
	for i in 60:
		r.avancer()
	var r2 := Simulation.charger(bytes_to_var(var_to_bytes(r.sauver())))
	for i in 700:
		r.avancer()
		r2.avancer()
	var arrives := 0
	for i in troupe_:
		if r.ents.has(i) and r.ile(r.case_de(r.ents[i])) == r.ile(r.departs[1] + Vector2i(-1, -1)):
			arrives += 1
	ok = _dire("îles séparées ; %d embarqués, %d débarqués et au combat" % [montes, arrives], sep and montes == 10 and arrives >= 5 and r.empreinte() == r2.empreinte()) and ok
	for nb in [2, 3, 4, 6]:
		var x := Simulation.nouvelle(77 + nb, camps(["japon", "russie", "inde", "chine", "europe", "etats_unis"].slice(0, nb), [5, 5, 5, 5, 5, 5].slice(0, nb)), {"relief": "iles", "taille": [0, 0, 48, 64, 64, 84, 104][nb], "age": 4})
		var ter := 0
		var vus_ := {}
		while x.tour < 15000 and x.gagnant == -2:
			x.avancer()
			for e in x.evenements:
				if e["t"] in ["debarque", "converti", "tech"]:
					vus_[e["t"]] = vus_.get(e["t"], 0) + 1
			x.evenements.clear()
		for q in nb:
			ter += x.joueurs[q]["techs"].size()
		ok = _dire("bots sur %d îles : gagnant %d à %d min, %s" % [nb, x.gagnant, x.tour / 600, vus_], vus_.get("debarque", 0) > 0 and ter > 5) and ok
	for monde_ in Donnees.planetes:
		var cs := [{"civ": "inde", "niveau": 0, "equipe": 0}]
		for k in monde_["nombre"]:
			cs.append({"civ": "russie", "niveau": monde_["niveau"], "equipe": 1})
		var x := Simulation.nouvelle(5, cs, {"relief": monde_["relief"], "taille": monde_["taille"], "age": monde_["age"], "planete": monde_["id"], "colonie": true, "regles": [monde_["effets"]]})
		for k in 300:
			x.avancer()
		var y := Simulation.charger(bytes_to_var(var_to_bytes(x.sauver())))
		ok = _dire("monde : " + monde_["nom"], y.empreinte() == x.empreinte() and not x.debloque(0, "fusee")) and ok
	ok = _lieux() and ok
	# 4 quinquies. Campagne : chaque mission démarre, se sauvegarde et se perd si le foyer tombe
	var bonnes := 0
	for i in Donnees.campagne["missions"].size():
		var o := Mission.options(i, "japon", 1)
		o[1]["climat"] = 1
		var c := Simulation.nouvelle(int(Donnees.campagne["missions"][i]["graine"]), o[0], o[1])
		for k in 300:
			c.avancer()
		var d := Simulation.charger(bytes_to_var(var_to_bytes(c.sauver())))
		for k in 200:
			c.avancer()
			d.avancer()
		if c.gagnant == -2 and c.empreinte() == d.empreinte():
			c.commander({"j": 0, "t": "abandonner"})
			for k in 25:
				c.avancer()
			if c.gagnant == -1 and c.mission["perdu"] != "":
				bonnes += 1
			else:
				print("  mission ", i + 1, " : l'abandon ne la termine pas")
		else:
			print("  mission ", i + 1, " : gagnant ", c.gagnant, " ", c.mission["perdu"], " empreintes ", c.empreinte() == d.empreinte())
	ok = _dire("campagne : %d missions saines sur %d" % [bonnes, Donnees.campagne["missions"].size()], bonnes == Donnees.campagne["missions"].size()) and ok
	ok = _paliers() and ok
	ok = _faune() and ok
	ok = _consignes() and ok
	ok = _champions() and ok
	ok = _uniques() and ok
	ok = _peuples() and ok
	ok = _rovers() and ok
	ok = _matiere() and ok
	ok = _pionniers() and ok
	ok = _quais() and ok
	ok = _prudents() and ok
	ok = _brouillard() and ok
	ok = _alertes() and ok
	# 5. Les dix âges s'enchaînent
	for i in 9:
		s.joueurs[0]["stock"] = [9000, 9000, 9000, 9000, 9000, 9000]
		s.commander({"j": 0, "t": "evoluer", "voie": "b"})
		for k in 610:
			s.avancer()
	ok = _dire("les dix âges s'enchaînent", s.joueurs[0]["age"] == 9) and ok
	# 6. Victoire par la fusée
	s.joueurs[0]["stock"] = [9000, 9000, 9000, 9000, 9000, 9000]
	for ecart in range(5, 14):
		s.commander({"j": 0, "t": "construire", "type": "fusee", "x": s.departs[0].x + ecart, "y": s.departs[0].y - 5})
	for i in 5000:
		s.avancer()
	ok = _dire("victoire spatiale", s.gagnant == 0) and ok
	ok = _carcasses() and ok
	ok = _rempart() and ok
	return _tardif() and ok

func _lieux() -> bool:
	var ok := true
	# Chaque lieu de mission est accessible à pied depuis la base
	var perdus := []
	for i in Donnees.campagne["missions"].size():
		var m: Dictionary = Donnees.campagne["missions"][i]
		if m.get("relief", "") == "iles":
			continue
		var o := Mission.options(i, "japon", 1)
		var c := Simulation.nouvelle(int(m["graine"]), o[0], o[1])
		var lieux: Array = m["objectifs"].filter(func(x): return x.has("ou")).map(func(x): return Mission.lieu_de(c, x))
		if Mission.vip(c):
			lieux.append(c.case_de(Mission.vip(c)))
		for l in lieux:
			var de: Vector2i = c._places(c.departs[0] + Vector2i(4, 4), 1)[0]
			var a: Vector2i = c._places(l, 1)[0]
			if c.grille.get_id_path(de, a).is_empty() or maxi(absi(a.x - l.x), absi(a.y - l.y)) > 2:
				perdus.append([m["cle"], l, a])
	ok = _dire("tous les lieux de mission sont accessibles %s" % str(perdus), perdus.is_empty()) and ok
	return ok

func _dire(nom: String, ok: bool) -> bool:
	print("OK     " if ok else "ÉCHEC  ", nom)
	return ok

func _duels(n: int, part := 0, age := 0) -> void:
	## Tous contre tous. `part` : autre série de graines, pour lancer deux essais à la fois.
	var civs: Array = Donnees.civilisations.keys()
	var v := {}
	var m := {}
	var durees := []
	for i in civs.size():
		for k in range(i + 1, civs.size()):
			var ici := [0, 0]
			for g in n:
				var paire := [civs[i], civs[k]] if g % 2 == 0 else [civs[k], civs[i]]
				var s := _jouer(1000 + part * 7919 + g * 31 + i * 7 + k, paire, [4, 4], {"age": age})
				for c in paire:
					m[c] = m.get(c, 0) + 1
				if s.gagnant >= 0:
					v[paire[s.gagnant]] = v.get(paire[s.gagnant], 0) + 1
					ici[0 if paire[s.gagnant] == civs[i] else 1] += 1
				durees.append(s.tour / 600)
			print("DUEL %s %s %d %d %d" % [civs[i], civs[k], ici[0], ici[1], n])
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

func _styles(n: int) -> void:
	## Chaque caractère contre l'équilibré, puis entre eux.
	var noms: Array = Bot.STYLES.keys().filter(func(x): return x != "peuple")
	var v := {}
	var m := {}
	for i in noms.size():
		for k in range(i + 1, noms.size()):
			var ici := [0, 0, 0]
			var t := 0
			for g in n:
				var p: Array = [noms[i], noms[k]] if g % 2 == 0 else [noms[k], noms[i]]
				var c := camps(["europe", "europe"], [3 + g / 2 % 3, 3 + g / 2 % 3])
				for x in 2:
					c[x]["style"] = p[x]
					m[p[x]] = m.get(p[x], 0) + 1
				var s := Simulation.nouvelle(900 + g * 13 + i, c)
				while s.gagnant == -2 and s.tour < LIMITE:
					s.avancer()
					s.evenements.clear()
				t += s.tour
				if s.gagnant >= 0:
					v[p[s.gagnant]] = v.get(p[s.gagnant], 0) + 1
					ici[0 if p[s.gagnant] == noms[i] else 1] += 1
				else:
					ici[2] += 1
			print("%-10s %d - %d %-10s (nuls %d) %d min" % [noms[i], ici[0], ici[1], noms[k], ici[2], t / n / 600])
	for x in noms:
		print("%-10s %d %%" % [x, 100 * v.get(x, 0) / m[x]])

func _tardif() -> bool:
	## Âges atomique et numérique : missile, dôme, piratage, centrale, robots.
	var ok := true
	var s := Simulation.nouvelle(77, camps(["inde", "japon"], [0, 0]), {"taille": 64, "age": 8})
	for l in s.joueurs:
		l["stock"] = [5000, 5000, 5000, 5000, 5000, 5000]
	var d: Array = s.departs
	for x in [[0, "silo"], [0, "serveur"], [0, "centrale"], [1, "tour"], [1, "centrale"]]:
		Mission._poser(s, x[0], x[1], d[x[0]] + Vector2i(1, 1), 5)
	var bat := func(j: int, t: String) -> Entite: return s.batiments[j].filter(func(b): return b.type == t)[0]
	var tirer := func(t: String, v: Entite) -> void:
		s.commander({"j": 0, "t": "tirer", "batiment": bat.call(0, t).id, "x": v.x, "y": v.y, "cible": v.id})
	var passer := func(n: int) -> void:
		for i in n:
			s.avancer()
	var e0: int = s.joueurs[0]["stock"][5]
	passer.call(100)
	ok = _dire("centrale : %d d'énergie en 10 s" % (s.joueurs[0]["stock"][5] - e0), s.joueurs[0]["stock"][5] - e0 >= 25) and ok
	var foyer: Entite = bat.call(1, "foyer")
	var tour_: Entite = bat.call(1, "tour")
	tirer.call("serveur", tour_)
	passer.call(2)
	var u := s._creer_unite("monte", 0, s.case_libre_autour(tour_, Vector2i(32, 32)))
	u.pv_max *= 50
	u.pv = u.pv_max
	var coups := func(n: int) -> int:
		s.evenements.clear()
		passer.call(n)
		return s.evenements.filter(func(ev): return ev.get("de", 0) == tour_.id).size()
	var muets: int = coups.call(100)
	tour_.panne = s.tour
	var bavards: int = coups.call(60)
	ok = _dire("piratage : %d tir pendant la panne, %d après" % [muets, bavards], muets == 0 and bavards > 2) and ok
	u.pv = 0
	s._morts = true
	var pv := 0
	tirer.call("silo", foyer)
	passer.call(50)
	var copie := Simulation.charger(bytes_to_var(var_to_bytes(s.sauver())))
	ok = _dire("missile en vol, gardé par la sauvegarde", s.missiles.size() == 1 and copie.missiles.size() == 1 and copie.empreinte() == s.empreinte()) and ok
	passer.call(60)
	ok = _dire("impact : foyer à %d %%, encore debout" % (100 * foyer.pv / foyer.pv_max), foyer.pv > 0 and foyer.pv < foyer.pv_max * 80 / 100) and ok
	Mission._poser(s, 1, "dome", d[1] + Vector2i(1, 1), 4)
	bat.call(0, "silo").recharge = 0
	pv = foyer.pv
	tirer.call("silo", foyer)
	passer.call(110)
	ok = _dire("dôme : missile intercepté", foyer.pv == pv and bat.call(1, "dome").recharge > 0) and ok
	bat.call(0, "silo").recharge = 0
	tirer.call("silo", foyer)
	passer.call(110)
	ok = _dire("dôme déchargé : le suivant passe", foyer.pv < pv) and ok
	s.joueurs[1]["techs"].append("parefeu")
	s._recalculer(1)
	bat.call(0, "serveur").recharge = 0
	tour_.panne = 0
	tirer.call("serveur", tour_)
	passer.call(2)
	ok = _dire("pare-feu : panne écourtée à %d s" % ((tour_.panne - s.tour) / 10), tour_.panne > s.tour + 80 and tour_.panne <= s.tour + 100) and ok
	var c1: Entite = bat.call(1, "centrale")
	var temoin := s._creer_unite("melee", 1, s.case_libre_autour(c1, Vector2i(32, 32)))
	pv = temoin.pv
	c1.pv = 0
	s._morts = true
	passer.call(2)
	ok = _dire("la centrale détruite explose", temoin.pv < pv) and ok
	var mien: Entite = bat.call(0, "foyer")
	mien.pv = mien.pv_max / 2
	s._creer_unite("robot", 0, s.case_libre_autour(mien, Vector2i(32, 32)))
	passer.call(200)
	ok = _dire("robot : foyer remonté à %d %%" % (100 * mien.pv / mien.pv_max), mien.pv > mien.pv_max * 60 / 100) and ok
	# Missiles chargés d'avance
	var silo_: Entite = bat.call(0, "silo")
	silo_.recharge = 0
	s.joueurs[0]["stock"] = [5000, 5000, 5000, 5000, 5000, 5000]
	for i in 4:
		s.commander({"j": 0, "t": "charger", "batiment": silo_.id})
	passer.call(2)
	ok = _dire("silo : trois missiles payés, pas quatre (%d prêt, %d à venir)" % [silo_.charges, silo_.a_charger], silo_.charges == 1 and silo_.a_charger == 2 and s.joueurs[0]["stock"][3] == 5000 - 3 * 250) and ok
	passer.call(2 * int(s.carac(silo_)["attente"]) + 5)
	ok = _dire("silo : %d missiles prêts, aucun parti" % silo_.charges, silo_.charges == 3 and s.missiles.is_empty()) and ok
	var metal: int = s.joueurs[0]["stock"][3]
	tirer.call("silo", foyer)
	passer.call(Simulation.SALVE + 1)
	tirer.call("silo", foyer)
	passer.call(2)
	ok = _dire("salve : deux missiles en l'air, rien à repayer", s.missiles.size() == 2 and silo_.charges == 1 and s.joueurs[0]["stock"][3] >= metal) and ok
	passer.call(120)
	# Toucher une ressource : on trouve toujours un gisement tant qu'il en reste un d'accessible
	var r_ := Simulation.nouvelle(44, camps(["inde", "japon"], [0, 0]), {"taille": 64, "age": 5})
	r_.joueurs[0]["poids"] = [0, 1, 0, 0, 0, 0]
	for i in 30:
		r_._creer_unite("villageois", 0, r_.case_libre_autour(r_.batiments[0][0], Vector2i(32, 32)))
	for i in 60:
		r_.avancer()
	var rocs := r_.gisements.filter(func(g): return g.type == "rocher")
	rocs.sort_custom(func(a, b): return r_.distance(a, r_.batiments[0][0]) < r_.distance(b, r_.batiments[0][0]))
	for g in rocs.slice(2):  # deux rochers seulement : trois places chacun d'ordinaire
		g.quantite = 0
	for i in 400:
		r_.avancer()
	r_.evenements.clear()
	var suivis := 0
	var refus := []
	for i in 18:
		r_.commander({"j": 0, "t": "renfort_ressource", "r": 2})
		r_.avancer()
		for ev in r_.evenements:
			suivis += 1 if ev["t"] == "renfort" else 0
			if ev["t"] == "renfort_non":
				refus.append(ev.get("raison", ""))
		r_.evenements.clear()
	ok = _dire("ressource touchée 18 fois, 2 rochers : %d y vont, puis « %s »" % [suivis, refus[0] if not refus.is_empty() else ""], suivis >= 12 and (refus.is_empty() or refus[0] == "complet")) and ok
	for g in rocs.slice(0, 2):
		g.quantite = 0
	r_.commander({"j": 0, "t": "renfort_ressource", "r": 2})
	r_.evenements.clear()
	r_.avancer()
	ok = _dire("plus un rocher : le motif est juste", r_.evenements.any(func(ev): return ev["t"] == "renfort_non" and ev.get("raison", "") == "aucun")) and ok
	# Compteur doré : la ressource la plus utile en ce moment
	var u_ := Simulation.nouvelle(3, camps(["inde", "japon"], [0, 0]), {"taille": 48, "age": 6})
	var u0 := u_.utile(0)
	u_.joueurs[0]["stock"] = [500, 500, 500, 500, 500, 500]
	Mission._poser(u_, 0, "camp", u_.departs[0] + Vector2i(1, 1), 5)
	for i in 6:
		u_.commander({"j": 0, "t": "former", "type": "lance", "batiments": [], "nombre": 1, "attendre": true})
	u_.avancer()
	var ordre: Array = Donnees.ressources["ordre"]
	var u1 := u_.utile(0)
	u_.joueurs[0]["stock"] = [5000, 5000, 5000, 5000, 5000, 5000]
	u_.joueurs[0]["depenses"] = [0, 0, 0, 0, 0, 0]
	u_.joueurs[0]["stock"][2] = 10
	for i in 5:
		u_.joueurs[0]["attente"].append(["tour", []])
	var u2 := u_.utile(0, u1)
	u_.joueurs[0]["attente"].clear()
	ok = _dire("ressource utile : %s au repos, %s pour des antichars, %s pour des tours en attente" % [ordre[u0], ordre[u1], ordre[u2]], u0 == u_.vedette(0) and ordre[u1] in ["nourriture", "metal"] and ordre[u2] == "pierre" and u_.utile(0) == u_.vedette(0)) and ok
	# Impulsion IEM, lancée du centre de données
	var centres: Array = s.batiments[0].filter(func(b): return b.type == "serveur")
	if centres.is_empty():
		Mission._poser(s, 0, "serveur", d[0] + Vector2i(1, 1), 5)
	var iem: Entite = bat.call(0, "serveur")
	iem.recharge = 0
	iem.panne = 0
	s.joueurs[0]["stock"] = [9000, 9000, 9000, 9000, 9000, 9000]
	var la: Vector2i = s._places(Vector2i(s.n / 2, s.n / 2), 1)[0]
	var pres := s._places(la, 5)
	var vus := []
	for x in ["drone", "monte", "melee", "drone"]:
		vus.append(s._creer_unite(x, 1, pres[vus.size()]))
	var ami := s._creer_unite("drone", 0, pres[4])
	var ordre_iem := {"j": 0, "t": "impulsion", "batiment": iem.id, "x": la.x * 1000, "y": la.y * 1000}
	s.commander(ordre_iem)
	passer.call(1)
	ok = _dire("impulsion : drones et char paralysés, ni le fantassin ni les miens", vus[0].brouille > s.tour and vus[1].brouille > s.tour and vus[2].brouille == 0 and ami.brouille == 0) and ok
	ok = _dire("elle grille les drones, se paie et partage la recharge du piratage", vus[0].pv < vus[0].pv_max * 70 / 100 and iem.recharge > 500 and s.joueurs[0]["stock"][5] < 9000 and not s.peut_tirer(0, iem)) and ok
	var avant: int = vus[1].brouille
	s.commander(ordre_iem)
	passer.call(1)
	ok = _dire("pas deux impulsions de suite", vus[1].brouille == avant) and ok
	vus[1].pv = vus[1].pv_max
	var ici := Vector2i(vus[1].x, vus[1].y)
	s.commander({"j": 1, "t": "aller", "ids": [vus[1].id], "x": d[1].x * 1000, "y": d[1].y * 1000})
	passer.call(20)
	ok = _dire("un char paralysé ne bouge plus", Vector2i(vus[1].x, vus[1].y) == ici) and ok
	Mission._poser(s, 1, "tour", d[1] + Vector2i(1, 1), 5)
	var tourelle: Entite = bat.call(1, "tour")
	iem.recharge = 0
	s.commander({"j": 0, "t": "impulsion", "batiment": iem.id, "x": tourelle.x, "y": tourelle.y})
	passer.call(1)
	ok = _dire("une tourelle visée tombe en panne, moins longtemps avec un pare-feu", tourelle.panne > s.tour and tourelle.panne <= s.tour + 32) and ok
	# Les bots s'en servent
	var n := {}
	var fins := []
	for g in 3:
		var b := Simulation.nouvelle(12 + g, camps(["inde", "chine"], [4, 4]), {"taille": 64, "age": 7})
		while b.gagnant == -2 and b.tour < 18000:
			b.avancer()
			for ev in b.evenements:
				if ev["t"] in ["missile", "pirate", "intercepte", "iem", "charge"]:
					n[ev["t"]] = n.get(ev["t"], 0) + 1
			b.evenements.clear()
		fins.append(b.tour / 600)
		for j in 2:
			for q in ["centrale", "silo", "serveur", "dome", "helico", "drone", "robot"]:
				n[q] = n.get(q, 0) + b.nombre(j, q)
	return _dire("les bots tirent et piratent : %s, fins à %s min" % [n, fins], n.get("missile", 0) > 0) and ok

func _carcasses() -> bool:
	## Une carcasse délaissée disparaît ; une carcasse travaillée reste fraîche.
	var s := Simulation.nouvelle(5, camps(["inde", "japon"], [0, 0]), {"taille": 48})
	var ici := Vector2i(24, 24)
	var b := s._creer_unite("biche", Simulation.NEUTRE, s._places(ici, 1)[0])
	b.pv = 0
	s._morts = true
	s.avancer()
	var g: Entite = s.gisements[-1]
	var plein := g.quantite
	for i in Simulation.FRAICHEUR - 20:
		s.avancer()
	var ok := _dire("carcasse de %s encore fraîche" % g.espece, g.espece == "biche" and g.quantite == plein)
	for i in Simulation.POURRITURE / 2:
		s.avancer()
	ok = _dire("elle se gâte : reste %d %%" % (100 * g.quantite / plein), g.quantite < plein * 60 / 100 and g.quantite > plein * 40 / 100) and ok
	var copie := Simulation.charger(bytes_to_var(var_to_bytes(s.sauver())))
	ok = _dire("carcasse gardée par la sauvegarde", copie.empreinte() == s.empreinte() and copie.ents[g.id].espece == "biche") and ok
	for i in Simulation.POURRITURE:
		s.avancer()
	return _dire("puis elle a disparu", not s.ents.has(g.id)) and ok

func _rempart() -> bool:
	## Une palissade sans porte autour du foyer : dehors, on cherche une issue sans jamais se figer.
	var s := Simulation.nouvelle(5, camps(["inde", "japon"], [0, 0]), {"taille": 48, "relief": "terres"})
	var c: Vector2i = s.departs[0]
	var murs := []
	for x in range(-7, 8):
		for y in range(-7, 8):
			var p := c + Vector2i(x, y)
			if maxi(absi(x), absi(y)) == 7 and s.dedans(p) and not s.grille.is_point_solid(p):
				murs.append(s._creer_batiment("mur", 0, p.x, p.y, true))
	var vill: Array = s.unites[0].filter(func(u): return u.type == "villageois")
	var dehors: Vector2i = c + (Vector2i(24, 24) - c) * 11 / maxi(1, maxi(absi(24 - c.x), absi(24 - c.y)))
	var places: Array = s._places(dehors, vill.size() + 1)
	for i in vill.size():
		vill[i].x = places[i].x * 1000 + 500
		vill[i].y = places[i].y * 1000 + 500
		vill[i].charge = 5000
		vill[i].charge_type = 1
		vill[i].metier = 1
		s._rapporter(vill[i])
	var g := s._creer_unite("lancier" if Donnees.unites.has("lancier") else Donnees.unites.keys()[1], 0, places[-1])
	s.commander({"j": 0, "t": "aller", "ids": [g.id], "x": c.x * 1000 + 500, "y": (c.y + 4) * 1000 + 500})
	s.avancer()
	print("murs %d, villageois %s, guerrier %d" % [murs.size(), vill.map(func(u): return u.etat), g.etat])
	var ok := _dire("tous cherchent une issue", vill.all(func(u): return u.etat == Entite.RODE))
	var bouge := {}
	var fige := 0
	var vus := {}
	var avant: int = s.joueurs[0]["bilan"]["recolte"]
	for i in 600:
		s.avancer()
		if i % 60 == 59:
			for u in vill:
				if bouge.get(u.id, Vector2i.ZERO) == Vector2i(u.x, u.y):
					fige += 1
				bouge[u.id] = Vector2i(u.x, u.y)
				vus[Vector2i(u.x, u.y) / 4000] = true
	ok = _dire("personne ne se fige (%d arrêts), %d endroits longés" % [fige, vus.size()], fige <= 3 and vus.size() >= 6) and ok
	ok = _dire("le guerrier longe aussi la palissade", g.etat == Entite.RODE) and ok
	ok = _dire("la charge n'est pas perdue", vill.all(func(u): return u.charge == 5000)) and ok
	var copie := Simulation.charger(bytes_to_var(var_to_bytes(s.sauver())))
	for i in 100:
		s.avancer()
		copie.avancer()
	ok = _dire("recherche d'issue gardée par la sauvegarde", copie.empreinte() == s.empreinte()) and ok
	murs[murs.size() / 2].pv = 0  # un passage s'ouvre
	s._morts = true
	for i in 700:
		s.avancer()
	return _dire("passage ouvert : ils rentrent déposer (%d)" % (s.joueurs[0]["bilan"]["recolte"] - avant), s.joueurs[0]["bilan"]["recolte"] - avant >= 5 * vill.size() and g.etat != Entite.RODE) and ok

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

func _campagne(niveau: int, difficulte: int, seule := "") -> void:
	## Un bot tient la base ; _guider poursuit les objectifs à la place du joueur.
	for i in Donnees.campagne["missions"].size():
		var m: Dictionary = Donnees.campagne["missions"][i]
		if seule != "" and not m["cle"] in seule.split(","):
			continue
		var o := Mission.options(i, "europe", difficulte)
		o[0][0]["niveau"] = niveau if o[0][0].get("base", "normale") != "aucune" and m["cle"] != "pont_levis" else 0
		o[1]["climat"] = 1
		var s := Simulation.nouvelle(int(m["graine"]), o[0], o[1])
		var t0 := Time.get_ticks_msec()
		var etapes := []
		while s.gagnant == -2 and s.tour < 18000:
			s.avancer()
			for ev in s.evenements:
				if ev["t"] == "objectif":
					etapes.append("%d:%02d" % [s.tour / 600, s.tour / 10 % 60])
			s.evenements.clear()
			if s.tour % (30 if m.has("vip") else 100) == 0:
				_guider(s)
		var l := []
		for x in m["objectifs"]:
			l.append(Mission.avancement(s, x))
		print("%2d. %-24s %s à %2d:%02d  étapes %s  objectifs %s bonus %s  or %s  %s  unités %d (%d ms/100 tours)" % [i + 1, m["nom"], {0: "GAGNÉE", -1: "perdue", -2: "en cours"}.get(s.gagnant, "?"), s.tour / 600, s.tour / 10 % 60, etapes, l, s.mission["bonus"], s.tour <= int(m["temps_or"]) * 10, s.mission["perdu"], s.unites[0].size(), (Time.get_ticks_msec() - t0) * 100 / s.tour])

func _guider(s: Simulation) -> void:
	var m := Mission.fiche(s)
	var armee: Array = s.unites[0].filter(func(u): return s.est_militaire(u) and u.abri == 0 and Simulation.milieu(u.type) == 0 and u.type != "pretre" and (u != Mission.vip(s) or not m["cle"] == "silence") and (u.type != "soin" or s.batiments[0].is_empty()))
	var foyer: Vector2i = s.departs[0] + Vector2i(1, 1)
	var aller := func(l: Array, p: Vector2i, mode: String) -> void:
		s.commander({"j": 0, "t": mode, "ids": l.map(func(u): return u.id), "x": p.x * 1000 + 500, "y": p.y * 1000 + 500})
	var plus_pres := func(l: Array) -> Entite:
		var x: Entite = null
		for e in l:
			if x == null or absi(e.x / 1000 - foyer.x) + absi(e.y / 1000 - foyer.y) < absi(x.x / 1000 - foyer.x) + absi(x.y / 1000 - foyer.y):
				x = e
		return x
	for i in m["objectifs"].size():
		if s.mission["faits"][i]:
			continue
		var o: Dictionary = m["objectifs"][i]
		match o["type"]:
			"consigne":
				var q := armee.filter(func(u): return u.type != "soin").slice(0, o["n"])
				var colon: Array = s.unites[0].filter(func(u): return u.type == "villageois")
				s.commander({"j": 0, "t": "consigne", "ids": q.map(func(u): return u.id), "m": "patrouille" if o["quoi"] == "patrouille" else "proteger", "cible": colon[0].id, "x": foyer.x * 1000 + 8000, "y": foyer.y * 1000 + 3000})
				if o["quoi"] == "protege":
					return
			"equipage":
				for b in s.batiments[0]:
					if b.type == "fusee" and b.fini:
						s.commander({"j": 0, "t": "abriter", "ids": s.unites[0].filter(func(u): return u.type == "villageois" and u.abri == 0).slice(0, 5).map(func(u): return u.id), "cible": b.id})
				return
			"abri":
				if s.tour > 1700:
					s.commander({"j": 0, "t": "alerte"})
				return
			"levis", "leve":
				var ponts: Array = s.batiments[0].filter(func(b): return b.type == "pont" and b.levis != Ponts.FIXE)
				if o["type"] == "leve":
					s.commander({"j": 0, "t": "lever", "cible": ponts[0].id})
				elif ponts.is_empty():
					for x in Ponts.possibles(s, 0, s.ile(s.departs[0] - Vector2i.ONE)):
						if Ponts.travee(s, 0, x[0], x[1])["motif"] == "" and s.peut_payer(0, Ponts.prix(s, 0, x[2], true)):
							s.commander({"j": 0, "t": "ponter", "x": x[0].x, "y": x[0].y, "axe": x[1], "levis": true})
							break
				return
			"pirater":
				for b in s.batiments[0]:
					if b.type == "serveur" and b.fini:
						var t: Array = s.batiments[1].filter(func(x): return s.piratable(0, x))
						if not t.is_empty():
							s.commander({"j": 0, "t": "tirer", "batiment": b.id, "x": t[0].x, "y": t[0].y, "cible": t[0].id})
				return
			"copier", "extraire":
				if not Mission.actif(s, i):
					continue
				var but := Mission.lieu_de(s, o)
				var ilin := Mission.vip(s)
				var garde := armee.filter(func(u): return u != ilin)
				if o["type"] == "extraire" and not s.batiments[0].is_empty():  # l'escorte va le chercher et rentre dans ses pas
					var proches := garde.filter(func(u): return s.distance(u, ilin) < 8000)
					aller.call(garde.slice(0, 20), s.case_de(ilin), "assaut")
					if proches.size() >= 2 or s.tour % 900 > 600:
						aller.call([ilin], but, "aller")
					return
				var la := garde.filter(func(u): return Mission._pres(u, but, 7)).size()
				var forme := 0
				for u in garde:
					forme += 100 * u.pv / u.pv_max
				var menace: bool = s.unites[1].any(func(u): return garde.any(func(v): return s.distance(u, v) < 9000))
				if not menace and o["type"] == "copier" and la == 0 and forme < 82 * garde.size():
					return  # on souffle et on se soigne avant la station suivante
				aller.call(garde, but, "assaut")
				if ilin and not garde.is_empty():
					var calme: bool = la * 2 >= garde.size() and Mission.etat_copie(s, o) != "ennemis"
					var ou := but if calme or Mission._pres(ilin, but, 3) else s.case_de(garde[garde.size() / 2])
					if maxi(absi(ilin.x / 1000 - ou.x), absi(ilin.y / 1000 - ou.y)) > 1:
						aller.call([ilin], ou, "aller")
				for q in Mission.nuages(s):  # on s'écarte des nuages
					for u in s.unites[0]:
						var v := Vector2(u.x - q[0], u.y - q[1])
						if v.length() < q[2] + 1500 and u.abri == 0:
							var p: Vector2 = Vector2(q[0], q[1]) + v.normalized() * (q[2] + 3500)
							aller.call([u], Vector2i(clampi(int(p.x / 1000), 1, s.n - 2), clampi(int(p.y / 1000), 1, s.n - 2)), "aller")
				return
			"atteindre", "tenir":
				if m["cle"] in ["pont_levis", "ballons", "parachutes"]:
					_transporter(s, armee, s.mission["lieu"], {"pont_levis": "transport", "ballons": "ballon", "parachutes": "cargo"}[m["cle"]])
					return
				if s.relief == "iles":
					_debarquer(s, armee)
					return
				var but: Vector2i = s.mission["lieu"]
				aller.call(s.unites[0].filter(func(u): return s.est_militaire(u) and u.type != "heros"), but, "assaut")
				var suite: Array = s.unites[0].filter(func(u): return u.type in ["villageois", "heros"])
				if o.get("quoi", "") == "villageois" and not s.batiments[0].is_empty():
					aller.call(suite.slice(0, o["n"] + 1), but, "aller")
				var la := armee.filter(func(u): return absi(u.x / 1000 - but.x) + absi(u.y / 1000 - but.y) < 9).size()
				if not suite.is_empty() and s.batiments[0].is_empty() and not armee.is_empty():
					# Les protégés restent dans les pas de l'escorte
					aller.call(suite, but if la * 2 >= armee.size() else s.case_de(armee[0]), "aller")
				return
			"nombre", "fusee":
				if o["type"] == "fusee":
					o = {"quoi": "fusee", "n": 1}
				if Donnees.batiments.has(o["quoi"]):
					if s.nombre(0, o["quoi"]) < o["n"] and s.peut_payer(0, s.cout(0, o["quoi"])):
						for r in range(4, s.n):
							for k in 40:
								var p := foyer + Vector2i(randi_range(-r, r), randi_range(-r, r))
								if s.peut_placer(o["quoi"], p.x, p.y, 1):
									s.commander({"j": 0, "t": "construire", "type": o["quoi"], "x": p.x, "y": p.y})
									return
				else:
					var q: String = s.champion_de(0) if o["quoi"] == "champion" else (s.unique_de(0) if o["quoi"] == "unique" else o["quoi"])
					if s.nombre(0, q) + s.joueurs[0]["attente"].size() < o["n"] and s.en_file(0) < 6:
						s.commander({"j": 0, "t": "former", "type": q, "batiments": [], "nombre": 1, "attendre": true})
				if o["quoi"] in ["chateau", "champion"]:
					return
			"tuer":
				var types: Array = o["quoi"] if o["quoi"] is Array else [o["quoi"]]
				var proies := []
				for l in s.unites:
					for u in l:
						var nom: String = "champion" if s.carac(u).get("champion", false) else u.type
						if nom + ("" if u.joueur < 0 else "_%d" % u.joueur) in types:
							proies.append(u)
				var v: Entite = plus_pres.call(proies)
				if v and armee.size() >= (8 if v.joueur >= 0 else 3):
					s.commander({"j": 0, "t": "attaquer", "ids": armee.map(func(u): return u.id), "cible": v.id})
					return
			"detruire":
				if m["cle"] == "missile":
					for b in s.batiments[0]:
						if b.type == "silo" and b.fini:
							for v in s.batiments[1].filter(func(x): return x.type == "silo"):
								s.commander({"j": 0, "t": "tirer", "batiment": b.id, "x": v.x, "y": v.y, "cible": v.id})
					return
				if m["cle"] == "parachutes":
					var la := armee.filter(func(u): return Mission._pres(u, s.departs[1], 11))
					for v in s.batiments[1].filter(func(x): return x.type == o["quoi"]).slice(0, 1):
						s.commander({"j": 0, "t": "attaquer", "ids": la.map(func(u): return u.id), "cible": v.id})
					if la.size() < 4:
						_transporter(s, armee, s.departs[1] + Vector2i(1, 1), "cargo")
					return
				if s.relief == "iles":
					_debarquer(s, armee)
				var v: Entite = plus_pres.call(s.batiments[o["joueur"]].filter(func(b): return b.type == o["quoi"]))
				if v and (armee.size() >= (40 if m["cle"] == "rebours" else 26) or s.batiments[0].is_empty()):
					aller.call(armee, s.case_de(v), "assaut")
				return
			"tech":
				for b in s.batiments[0]:
					var l := s.techs_de(0, b.type)
					if b.fini and not l.is_empty() and b.file.size() < 2:
						s.commander({"j": 0, "t": "rechercher", "tech": l[0], "batiment": b.id})
						break

func _transporter(s: Simulation, armee: Array, but: Vector2i, type: String) -> void:
	## Embarque ce qui reste, puis dépose tout le monde au but.
	var places: int = Donnees.unites[type]["formes"][0].get("places", Donnees.unites[type].get("places", 0))
	var reste := armee.filter(func(u): return not Mission._pres(u, but, 9) and u.type in ["melee", "lance", "tir"])
	for t in s.unites[0]:
		if t.type != type or t.etat == Entite.DEBARQUE:
			continue
		if s.abrites(t) >= mini(places, 8):
			s.commander({"j": 0, "t": "debarquer", "ids": [t.id], "x": but.x * 1000 + 500, "y": but.y * 1000 + 500})
		elif s.tour % 200 == 0:
			var l := reste.slice(0, places)
			reste = reste.slice(places)
			s.commander({"j": 0, "t": "embarquer", "ids": l.map(func(u): return u.id), "cibles": [t.id]})

func _debarquer(s: Simulation, armee: Array) -> void:
	var ile: int = s.ile(s.departs[1] + Vector2i(-1, -1))
	var but: Vector2i = s.departs[1] + Vector2i(1, 1)
	var la := armee.filter(func(u): return s.ile(s.case_de(u)) == ile)
	if not la.is_empty() and s.tour % 200 == 0:
		var v: Entite = null
		for t in ["tour", "camp", "port"]:
			for b in s.batiments[1]:
				if v == null and b.type == t:
					v = b
		if v:
			s.commander({"j": 0, "t": "assaut", "ids": la.map(func(u): return u.id), "x": v.x, "y": v.y})
	var marine: Array = s.unites[0].filter(func(u): return u.type == "navire")
	s.commander({"j": 0, "t": "assaut", "ids": marine.map(func(u): return u.id), "x": but.x * 1000 - 9000, "y": but.y * 1000 + 9000})
	var ici := armee.filter(func(u): return s.ile(s.case_de(u)) != ile and not u.type in ["belier", "siege"])
	for t in s.unites[0]:
		if t.type == "transport":
			if s.abrites(t) >= 8 and t.etat != Entite.DEBARQUE:
				s.commander({"j": 0, "t": "debarquer", "ids": [t.id], "x": but.x * 1000 - 7000, "y": but.y * 1000 + 7000})
			elif s.abrites(t) < 8 and t.etat != Entite.DEBARQUE and ici.size() >= 10:
				s.commander({"j": 0, "t": "embarquer", "ids": ici.slice(0, 10).map(func(u): return u.id), "cibles": [t.id]})
			return
	if s.nombre(0, "transport") == 0 and s.tour % 600 == 0:
		s.commander({"j": 0, "t": "former", "type": "transport", "batiments": [], "nombre": 1, "attendre": true})

func _paliers() -> bool:
	## Peu de choses au début, un peu plus à chaque âge, et rien d'impossible à payer.
	var ok := true
	var total := 0
	var detail := []
	for age in 10:
		var st := Donnees.calculer("inde", [], age)
		var n := 0
		for x in Donnees.batiments.keys() + Donnees.unites.keys():
			if x in ["heros", "pont", "porte"] or Simulation.est_animal(x) or st[x].get("age", 0) > age:
				continue
			n += 1
			for k in st[x]["cout"]:
				if Donnees.ressources["age"][Donnees.ressources["ordre"].find(k)] > age:
					ok = false
					print("  ", st[x]["nom"], " coûte ", k, " trop tôt (âge ", age, ")")
		detail.append(n - total)
		ok = ok and n - total <= 8
		total = n
	# Les guerriers : trois ressources au plus, et la ressource clé de l'époque dans au moins la moitié
	for age in range(1, 10):
		var st := Donnees.calculer("europe", [], age)
		var cle: String = Donnees.ressources["ordre"][Donnees.ressources["vedette"][age]]
		var avec := 0
		var tous := 0
		for x in Donnees.unites:
			if x != "heros" and Donnees.unites[x].get("militaire", false) and st[x].get("age", 0) <= age:
				tous += 1
				avec += 1 if st[x]["cout"].has(cle) else 0
				ok = ok and st[x]["cout"].size() <= 3
		ok = _dire("âge %d : %s dans %d guerriers sur %d, trois ressources au plus" % [age, cle, avec, tous], avec * 5 >= tous * 2) and ok
	for x in Donnees.technologies:
		var d: Dictionary = Donnees.technologies[x]
		if Donnees.batiments[d["batiment"]].get("age", 0) > d["age"]:
			ok = false
			print("  ", d["nom"], " avant son bâtiment")
	var longs := []
	for x in Donnees.technologies:
		for age in range(Donnees.technologies[x]["age"], Donnees.ages.size()):
			var t := Donnees.texte_tech(x, age)
			if t.length() > 78 or t.contains("{") or Donnees.nom_tech(x, age).length() > 26:
				longs.append("%d %s : %s" % [age, Donnees.nom_tech(x, age), t])
	ok = _dire("améliorations nommées selon l'âge : %s, %s %s" % [Donnees.nom_tech("lames", 7), Donnees.texte_tech("lames", 7), "" if longs.is_empty() else str(longs)], longs.is_empty()) and ok
	return _dire("nouveautés par âge %s" % str(detail), ok)

func _rovers() -> bool:
	## Quand on les a, ce qu'ils ramassent, et ce qu'ils refusent.
	var ok := true
	var libre := func(age: int) -> Simulation: return Simulation.nouvelle(61, [{"civ": "europe", "niveau": 0}, {"civ": "inde", "niveau": 0}], {"taille": 48, "age": age, "relief": "terres", "apres": true})
	ok = _dire("rover : pas à l'âge spatial, mais aux colonies orbitales", not libre.call(9).debloque(0, "rover") and libre.call(10).debloque(0, "rover")) and ok
	var c := Simulation.nouvelle(62, [{"civ": "europe", "niveau": 0}, {"civ": "inde", "niveau": 0}], {"taille": 48, "age": 10, "relief": "terres", "planete": "lune", "colonie": true, "apres": true})
	var stades := []
	for x in 4:
		c.joueurs[0]["stade"] = x
		c._recalculer(0)
		stades.append(c.debloque(0, "rover"))
	ok = _dire("rover : au comptoir de la colonie (%s)" % str(stades), stades == [false, false, true, true]) and ok
	var s: Simulation = libre.call(10)
	var f: Entite = s.batiments[0][0]
	for u in s.unites[0]:
		u.pv = 0
	s._morts = true
	s.avancer()
	s.joueurs[0]["stock"] = [500, 500, 0, 500, 500, 500]
	var r := s._creer_unite("rover", 0, s.case_libre_autour(f, Vector2i(24, 24)))
	for i in 1500:
		s.avancer()
	var pierre: int = s.joueurs[0]["stock"][2]
	ok = _dire("rover : seul, il ramasse d'abord ce qui manque (%d pierre en 2 min 30)" % pierre, pierre >= 100) and ok
	var arbre: Entite = s.gisements.filter(func(g): return g.type == "arbre")[0]
	ok = _dire("rover : ni bois ni champ", not s._envoyer_recolter(r, arbre)) and ok
	var la: Vector2i = s._places(Vector2i(24, 24), 1)[0]
	s.commander({"j": 0, "t": "aller", "ids": [r.id], "x": la.x * 1000, "y": la.y * 1000})
	for i in 200:
		s.avancer()
	ok = _dire("rover : il observe là où on l'envoie, puis repart", absi(s.case_de(r).x - la.x) <= 2 and absi(s.case_de(r).y - la.y) <= 2 and r.etat == Entite.REPOS) and ok
	for i in 400:
		s.avancer()
	ok = _dire("rover : reparti au travail", r.etat != Entite.REPOS) and ok
	# Jamais avant le décollage : ni dans la campagne, ni dans une partie libre où la fusée n'est pas partie
	var trop_tot := []
	for i in Donnees.campagne["missions"].size():
		var o := Mission.options(i, "inde", 1)
		if Simulation.nouvelle(int(Donnees.campagne["missions"][i]["graine"]), o[0], o[1]).debloque(0, "rover"):
			trop_tot.append(i)
	var sol: Simulation = libre.call(9)
	ok = _dire("rover : jamais avant le décollage %s" % str(trop_tot), trop_tot.is_empty() and sol.age_max(0) == Simulation.FUSEE and not sol.debloque(0, "rover")) and ok
	# À trois dedans, et les roues dans l'eau
	for g in 30:
		var l := Simulation.nouvelle(g, [{"civ": "europe", "niveau": 0}, {"civ": "inde", "niveau": 0}], {"taille": 64, "age": 10, "relief": "iles", "apres": true})
		var trajet := []  # deux terres séparées, à portée de rover
		var rv := l._creer_unite("rover", 0, l._places(l.departs[0] + Vector2i(4, 4), 1)[0])
		for x in 64:
			for y in 64:
				var q := Vector2i(x, y)
				if trajet.is_empty() and not l.grille.is_point_solid(q) and l.ile(q) != l.ile(l.case_de(rv)) and l._joignable(rv, q) and l._places(q, 6).all(func(z): return l.ile(z) == l.ile(q)):
					trajet = [q]
		if trajet.is_empty():
			continue
		var gens := []
		for type in ["melee", "tir", "lance", "melee", "monte"]:
			gens.append(l._creer_unite(type, 0, l._places(l.case_de(rv), 8)[gens.size() + 1]))
		ok = _dire("rover : ni char ni colon à bord", not l.embarquable(gens[4], rv) and not l.embarquable(l.unites[0][0], rv) and l.embarquable(gens[0], rv)) and ok
		l.commander({"j": 0, "t": "embarquer", "ids": gens.map(func(u): return u.id), "cibles": [rv.id]})
		for i in 150:
			l.avancer()
		ok = _dire("rover : trois guerriers à bord (%d)" % l.abrites(rv), l.abrites(rv) == 3) and ok
		for i in 400:
			l.avancer()
		ok = _dire("rover : chargé, il attend les ordres", rv.etat == Entite.REPOS and l.abrites(rv) == 3) and ok
		var but: Vector2i = trajet[0]
		l.commander({"j": 0, "t": "debarquer", "ids": [rv.id], "x": but.x * 1000 + 500, "y": but.y * 1000 + 500})
		var mouille := 0
		var profond := 0
		for i in 1500:
			l.avancer()
			if l.eau.has(l.case_de(rv)) and not l.ponts.has(l.case_de(rv)):
				mouille += 1
				profond += 0 if l.gues.has(l.case_de(rv)) else 1
			if i == 30:
				var c2 := Simulation.charger(l.sauver())
				for k in 60:
					c2.avancer()
				var c3 := Simulation.charger(l.sauver())
				for k in 60:
					c3.avancer()
				ok = _dire("rover : traversée identique après reprise", c2.empreinte() == c3.empreinte()) and ok
			if l.abrites(rv) == 0:
				break
		ok = _dire("rover : passé à gué sur une autre île (%d tours dans l'eau, %d en eau profonde)" % [mouille, profond], mouille > 0 and profond == 0 and gens.slice(0, 3).all(func(u): return u.abri == 0 and l.ile(l.case_de(u)) == l.ile(but))) and ok
		l.commander({"j": 0, "t": "embarquer", "ids": gens.slice(0, 3).map(func(u): return u.id), "cibles": [rv.id]})
		for i in 150:
			l.avancer()
		var dedans := l.abrites(rv)
		rv.pv = 0
		l._morts = true
		l.avancer()
		ok = _dire("rover : détruit, ses %d passagers sautent" % dedans, dedans == 3 and gens.slice(0, 3).all(func(u): return u.abri == 0 and u.pv > 0 and not l.grille.is_point_solid(l.case_de(u)))) and ok
		return ok
	return _dire("rover : une carte d'îles à passer à gué", false)

func _quais() -> bool:
	## Un bateau arrêté à trois cases de la rive, faute de mieux : tout le monde finit par monter.
	var pris := 0
	var essais := 0
	for g in 40:
		var s := Simulation.nouvelle(g, [{"civ": "europe", "niveau": 0}, {"civ": "inde", "niveau": 0}], {"taille": 48, "age": 6, "relief": "iles"})
		var large := Vector2i(-1, -1)
		for x in 48:
			for y in 48:
				var q := Vector2i(x, y)
				if large.x < 0 and s.mers.has(q) and not s._mer.is_point_solid(q):
					var r: Vector2i = s._places(q, 1, s.grille)[0]
					if maxi(absi(r.x - x), absi(r.y - y)) == 3 and s.ile(r) == s.ile(s.departs[0] + Vector2i(4, 4)):
						large = q
		if large.x < 0:
			continue
		essais += 1
		var b := s._creer_unite("transport", 0, large)
		var gens := []
		for c in s._places(s._places(large, 1, s.grille)[0], 6):
			var u := s._creer_unite("melee", 0, c)
			u.etat = Entite.EMBARQUE
			u.cible = b.id
			gens.append(u)
		for i in 200:
			s.avancer()
		pris += int(s.abrites(b) == 6)
		if essais == 5:
			break
	return _dire("bateau à trois cases de la rive : %d embarquements complets sur %d" % [pris, essais], essais > 0 and pris == essais)

func _alertes() -> bool:
	## L'ennemi arrive : on répare, on s'abrite ou l'on court vers un bâtiment défensif, puis on reprend son travail.
	var ok := true
	for age in [0, 3, 7]:
		var s := Simulation.nouvelle(12, [{"civ": "europe", "niveau": 0}, {"civ": "inde", "niveau": 0}], {"taille": 64, "age": age, "relief": "terres"})
		for p in s._places(s.departs[0] + Vector2i(4, 4), 14):
			s._creer_unite("villageois", 0, p)
		for i in 300:
			s.avancer()
		var gens: Array = s.unites[0].filter(func(u): return u.type == "villageois")
		var nb := gens.size()
		var avant := gens.filter(func(u): return u.metier >= 0).size()
		var f: Entite = s.batiments[0].filter(func(b): return b.type == "foyer")[0]
		for p in s._places(s.departs[0] + Vector2i(6, 6), 5):
			var m := s._creer_unite("melee", 1, p)
			m.consigne = Entite.ZONE
			m.poste = Vector2i(f.x + 5000, f.y + 5000)
		var caches := 0
		for i in 250:
			s.avancer()
			caches = maxi(caches, gens.filter(func(u): return u.pv > 0 and u.abri > 0).size())
		var perdus := gens.filter(func(u): return u.pv <= 0).size()
		for u in s.unites[1].duplicate():
			u.pv = 0
		s._morts = true
		for i in 400:
			s.avancer()
		var apres: int = s.unites[0].filter(func(u): return u.type == "villageois" and u.metier >= 0).size()
		ok = _dire("alerte, âge %d : %d abrités sur %d, %d perdus, %d au travail avant, %d après" % [age, caches, nb, perdus, avant, apres], caches >= 8 and perdus <= nb / 4 and apres >= (nb - perdus) * 8 / 10) and ok
	# Une tour abîmée, l'ennemi encore loin : on la répare
	var s := Simulation.nouvelle(12, [{"civ": "europe", "niveau": 0}, {"civ": "inde", "niveau": 0}], {"taille": 64, "age": 3, "relief": "terres"})
	Mission._poser(s, 0, "tour", s.departs[0] + Vector2i(1, 1), 7)
	var tour_: Entite = s.batiments[0].filter(func(b): return b.type == "tour")[0]
	tour_.pv = tour_.pv_max / 2
	var la := s._places(s.case_de(tour_), 1)[0] as Vector2i
	var u := s._creer_unite("villageois", 0, la)
	var loin: Vector2i = s._places(la + Vector2i(signi(s.n / 2 - la.x), signi(s.n / 2 - la.y)) * 4, 1)[0]
	var m := s._creer_unite("tir", 1, loin)
	m.recharge = 100000
	m.fige = 100000
	m.consigne = Entite.TENIR
	for i in 30:
		s.avancer()
	ok = _dire("alerte : la tour abîmée est réparée", s.unites[0].any(func(x): return x.cible == tour_.id and x.etat in [Entite.VERS_CHANTIER, Entite.CONSTRUIT])) and ok
	# Un ordre du joueur passe d'abord
	s.commander({"j": 0, "t": "aller", "ids": [u.id], "x": m.x, "y": m.y})
	for i in 10:
		s.avancer()
	ok = _dire("alerte : un ordre passe avant la peur", u.etat == Entite.MARCHE or u.brave > s.tour) and ok
	return ok

func _brouillard() -> bool:
	## Personne, bot compris, ne part récolter dans ce qu'il n'a pas encore vu.
	var ok := true
	var fautes := 0
	var vus := 0
	var gagne := 0
	for g in 4:
		var s := Simulation.nouvelle(60 + g, [{"civ": "europe", "niveau": 0}, {"civ": "inde", "niveau": 3}], {"taille": 64, "age": [0, 1, 3, 6][g], "relief": "terres"})
		s.avancer()
		var avant := s.connu.count(0)
		for i in 5000:
			s.avancer()
			if i % 10 == 0:
				for j in 2:
					for u in s.unites[j]:
						var q: Entite = s.ents.get(u.gisement)
						if q and q.genre == Entite.GISEMENT:
							vus += 1
							fautes += int(not s.connait(j, q.cx, q.cy))
		gagne += int(s.connu.count(0) < avant)
		if g == 0:
			var t := Simulation.charger(s.sauver())
			ok = _dire("brouillard : gardé dans la sauvegarde", t.connu == s.connu and t.empreinte() == s.empreinte()) and ok
	ok = _dire("brouillard : %d récoltes dans l'inconnu sur %d" % [fautes, vus], fautes == 0 and vus > 1000 and gagne == 4) and ok
	var s := Simulation.nouvelle(3, [{"civ": "europe", "niveau": 0}, {"civ": "inde", "niveau": 0}], {"taille": 64, "age": 12, "planete": "mercure", "apres": true})
	var terre := Simulation.nouvelle(3, [{"civ": "europe", "niveau": 0}, {"civ": "inde", "niveau": 0}], {"taille": 64, "age": 3})
	return _dire("pas de chasse à améliorer hors de la Terre", not "silex" in s.techs_de(0, "depot") and not "fumoir" in s.techs_de(0, "depot") and "paniers" in s.techs_de(0, "depot") and "silex" in terre.techs_de(0, "depot")) and ok

func _prudents() -> bool:
	## Les villageois du joueur travaillent près de chez eux, et laissent les endroits dangereux.
	var ok := true
	var loin := 0
	var oisifs := 0
	var vus := 0
	for g in 6:
		var o := Conquete.partie(["lune", "venus", "titan"][g % 3], "europe")
		if g >= 3:
			o = [[{"civ": "europe", "niveau": 0}, {"civ": "inde", "niveau": 0}], {"taille": 64, "age": g - 3, "relief": "terres"}]
		for c in o[0]:
			c["niveau"] = 0
		var s := Simulation.nouvelle(40 + g, o[0], o[1])
		for p in s._places(s.departs[0] + Vector2i(4, 4), 10):
			s._creer_unite("villageois", 0, p)
		for i in 4800:
			s.avancer()
			if i % 50 == 0:
				for u in s.unites[0]:
					if u.type == "villageois":
						vus += 1
						var d := s.depot_proche(0, u)
						loin += int(d != null and s.distance(u, d) > 19000)
						oisifs += int(u.etat == Entite.REPOS)
	ok = _dire("villageois : loin de chez eux %d fois sur %d, sans travail %d fois" % [loin, vus, oisifs], loin * 200 < vus and oisifs * 20 < vus) and ok
	# Un ennemi s'installe à côté d'un gisement éloigné : on n'y retourne pas tout seul
	var s := Simulation.nouvelle(4, [{"civ": "europe", "niveau": 0}, {"civ": "inde", "niveau": 0}], {"taille": 64, "age": 3, "relief": "terres"})
	s.reveler(0)
	s._lister_proches(0)
	var cible: Entite = null
	for l in 6:
		for x in s._proches[0][l]:
			if cible == null and x[0] > 9000 and x[0] < 15000 and not s.dangereux(0, s.ents[x[1]]):
				cible = s.ents[x[1]]
	var u: Entite = s.unites[0].filter(func(v): return v.type == "villageois")[0]
	s.commander({"j": 0, "t": "recolter", "ids": [u.id], "cible": cible.id})
	for i in 400:
		s.avancer()
	ok = _dire("villageois : il va où on lui montre", u.gisement == cible.id) and ok
	var garde := s._creer_unite("melee", 1, s._places(Vector2i(cible.cx + 2, cible.cy + 2), 1)[0])
	garde.consigne = Entite.TENIR
	for i in 900:
		s.avancer()
	ok = _dire("villageois : attaqué au loin, il rentre et travaille ailleurs", u.pv > 0 and u.gisement != cible.id and not s.dangereux(0, u)) and ok
	return ok

func _mondes(niveau: int) -> void:
	## Combien de temps un bot de ce niveau met à prendre chaque monde : de quoi régler les étoiles.
	for m in Donnees.planetes:
		var l := []
		for g in 3:
			var o := Conquete.partie(m["id"], "europe")
			o[0][0]["niveau"] = niveau
			o[0][0]["acquis"] = Donnees.planetes.slice(0, Donnees.planetes.find(m)).map(func(x): return x["bonus"])
			var s := Simulation.nouvelle(100 + g, o[0], o[1])
			while s.gagnant < 0 and s.tour < 36000:
				s.avancer()
			l.append("%s %d min, stade %d, perdus %d" % ["gagné" if s.gagnant == 0 else ("perdu" if s.gagnant > 0 else "rien"), s.tour / 600, s.joueurs[0]["stade"], s.joueurs[0]["bilan"]["perdus"]])
		print(m["id"], " : ", l)

func _matiere() -> bool:
	## Le gisement, ses veilleurs, puis la réserve : gains, coûts, remboursements.
	var ok := true
	for m in Donnees.planetes:
		var mauvais := []
		for g in 6:
			var o := Conquete.partie(m["id"], "inde")
			var s := Simulation.nouvelle(g * 7 + 3, o[0], o[1])
			var l: Array = s.gisements.filter(func(x): return x.type == "matiere")
			var total: int = l.reduce(func(a, x): return a + x.quantite / 1000, 0)
			var v: int = s.unites[Simulation.NEUTRE].size()
			if total != m["matiere"] or l.size() != (2 if m["taille"] >= 84 else 1) or v != l.size() * int(m["veilleurs"]):
				mauvais.append([g, total, l.size(), v])
		ok = _dire("matière noire posée et gardée sur %s %s" % [m["nom"], str(mauvais) if not mauvais.is_empty() else ""], mauvais.is_empty()) and ok
	var o := Conquete.partie("lune", "inde")
	for c in o[0]:
		c["niveau"] = 0
	var s := Simulation.nouvelle(12, o[0], o[1])
	var g: Entite = s.gisements.filter(func(x): return x.type == "matiere")[0]
	var gardes: Array = s.unites[Simulation.NEUTRE].duplicate()
	for i in 600:
		s.avancer()
	ok = _dire("veilleurs : paisibles tant qu'on ne vient pas", gardes.all(func(u): return u.cible == 0 and s.distance(u, g) < 6000) and s.unites[0].size() == 5) and ok
	var col: Entite = s.unites[0][0]
	s.commander({"j": 0, "t": "recolter", "ids": [col.id], "cible": g.id})
	for i in 500:
		s.avancer()
	ok = _dire("veilleurs : un colon seul n'y arrive pas", col.pv <= 0 and s.joueurs[0]["matiere"] == 0) and ok
	var armee := []
	for p in s._places(Vector2i(g.cx - 6, g.cy - 2), 16):
		armee.append(s._creer_unite("tir" if armee.size() % 2 else "melee", 0, p).id)
	s.commander({"j": 0, "t": "assaut", "ids": armee, "x": g.x + 1000, "y": g.y + 1000})
	for i in 600:
		s.avancer()
	var reste: int = armee.filter(func(i): return s.ents.has(i)).size()
	ok = _dire("veilleurs : seize soldats les écartent (%d survivants)" % reste, s.unites[Simulation.NEUTRE].is_empty() and reste >= 6) and ok
	ok = _dire("veilleurs : ni viande ni butin", not s.gisements.any(func(x): return x.type == "gibier")) and ok
	var rover := s._creer_unite("rover", 0, s._places(Vector2i(g.cx + 2, g.cy), 1)[0])
	var gens: Array = s.unites[0].filter(func(u): return u.type == "villageois").map(func(u): return u.id) + [rover.id]
	s.commander({"j": 0, "t": "recolter", "ids": gens, "cible": g.id})
	var stock: Array = s.joueurs[0]["stock"].duplicate()
	s.avancer()
	ok = _dire("matière noire : trois ouvriers au plus", s.unites[0].filter(func(u): return u.gisement == g.id).size() == Matiere.BRAS) and ok
	for i in 200:
		s.avancer()
	var copie := Simulation.charger(s.sauver())
	for i in 900:
		s.avancer()
		copie.avancer()
	ok = _dire("matière noire : dix unités extraites, gisement vidé", s.joueurs[0]["matiere"] == 10 and not s.ents.has(g.id)) and ok
	ok = _dire("matière noire : la partie sauvegardée continue pareil", copie.joueurs[0]["matiere"] == 10 and copie.empreinte() == s.empreinte()) and ok
	ok = _dire("matière noire : les ouvriers retournent au travail", s.unites[0].filter(func(u): return u.type == "villageois").all(func(u): return u.etat != Entite.REPOS)) and ok
	# La réserve, sans toucher à la vraie progression
	var garde := {}
	for n in ["campagne.cfg", "espace.cfg", "partie.sav", "galaxie.sav"]:
		if FileAccess.file_exists("user://" + n):
			garde[n] = FileAccess.get_file_as_bytes("user://" + n)
			DirAccess.remove_absolute("user://" + n)
	Campagne.charger()
	Conquete.charger()
	var r := []
	r.append(Campagne.gagner(Campagne.etoiles.size() - 1, 3) == 0 and Conquete.matiere == 0)  # le décollage lui-même ne rapporte rien
	r.append(Campagne.gagner(0, 2) == 10 and Campagne.gagner(0, 2) == 0 and Campagne.gagner(0, 3) == 5 and Conquete.matiere == 15)
	r.append(not Conquete.partir("mars") and Conquete.matiere == 15 and Conquete.partir("lune"))
	var x := Conquete.gagner("lune", 1, 4)
	r.append(x["etoiles"] == 20 and Conquete.matiere == 39)
	r.append(Conquete.partir("mars") and Conquete.matiere == 19 and Conquete.rembourser() == 20 and Conquete.matiere == 39 and Conquete.rembourser() == 0)
	r.append(Conquete.partir("mars") and Conquete.partir("lune") and Conquete.matiere == 39)  # retourner sur la Lune abandonne Mars
	r.append(Conquete.gagner("lune", 3, 0)["etoiles"] == 25 and Conquete.gagner("lune", 2, 0)["etoiles"] == 0 and Conquete.matiere == 64)
	r.append(Conquete.partir("mars"))
	Conquete.verifier()  # plus de partie sur le disque : le voyage est rendu
	r.append(Conquete.matiere == 64 and Conquete.vol.is_empty())
	r.append(not Conquete.partir_course(0))
	for id in ["mars", "venus", "mercure"]:
		Conquete.gagner(id, 3, 0)
	r.append(Conquete.galaxie_ouverte() and Conquete.matiere == 199 and not Conquete.partir_course(1) and Conquete.partir_course(0) and Conquete.matiere == 39)
	r.append(Conquete.partir_course(0) and Conquete.matiere == 39 and Conquete.rendre_course() == 160 and Conquete.matiere == 199)
	r.append(Conquete.partir_course(0) and Conquete.gagner_course() == 60 and Conquete.rendre_course() == 0 and Conquete.matiere == 99)
	for m in Donnees.planetes:
		Conquete.gagner(m["id"], 1, 0)
	r.append(Conquete.cout_course(2) == 140 and Conquete.suivant() == -1)
	# Progression d'avant la 0.25 : seulement la liste des mondes
	var c := ConfigFile.new()
	c.set_value("espace", "conquis", ["lune", "mars", "venus"])
	c.save(Conquete.FICHIER)
	Conquete.charger()
	r.append(Conquete.matiere == 90 and Conquete.etoiles["mars"] == 2 and Conquete.cout("mars") == 0 and Conquete.cout("mercure") == 30)
	ok = _dire("réserve : gains, coûts, remboursements %s" % (str(r) if r.has(false) else ""), not r.has(false)) and ok
	for n in ["campagne.cfg", "espace.cfg"]:
		DirAccess.remove_absolute("user://" + n)
	for n in garde:
		var fi := FileAccess.open("user://" + n, FileAccess.WRITE)
		fi.store_buffer(garde[n])
		fi.close()
	Campagne.charger()
	Conquete.charger()
	return ok

func _pionniers() -> bool:
	## Les unités d'après la fusée : la relève, puis chaque pouvoir.
	var ok := true
	var neuve := func(age: int, relief := "terres", taille := 48) -> Simulation:
		return Simulation.nouvelle(77, [{"civ": "europe", "niveau": 0}, {"civ": "inde", "niveau": 0}], {"taille": taille, "age": age, "relief": relief, "apres": true})
	var tourner := func(s: Simulation, nb: int):
		for i in nb:
			s.avancer()
	var formables := func(s: Simulation) -> Array:
		var r := {}
		for b in Donnees.batiments:
			if s.debloque(0, b):
				for u in Donnees.batiments[b].get("forme", []):
					if s.debloque(0, u):
						r[u] = true
		return r.keys()
	var nb := []
	var partis := ["belier", "cargo", "ballon", "robot", "bombarde", "marchand", "transport", "drone", "pretre"]
	for age in range(9, 15):
		var s: Simulation = neuve.call(age, "baies", 64)
		var l: Array = formables.call(s)
		nb.append(l.size())
		for u in Donnees.unites:
			var d: Dictionary = Donnees.unites[u]
			if (d.get("retire", 99) <= age and u in l) or (d.has("pouvoir") and (d["formes"][0]["age"] <= age) != (u in l)):
				ok = _dire("%s à l'âge %d" % [u, age], false) and ok
	ok = _dire("relève : unités formables des âges 9 à 14 %s" % str(nb), nb.max() <= 28 and nb[1] < nb[0]) and ok
	ok = _dire("relève : neuf anciennes laissent la place", Donnees.unites.keys().filter(func(u): return Donnees.unites[u].has("retire")).size() == 9 and partis.all(func(u): return Donnees.unites[u].has("retire"))) and ok
	# Foreur : sous un mur, avec deux guerriers
	var s: Simulation = neuve.call(10)
	var c: Vector2i = s._places(Vector2i(24, 24), 1)[0]
	var f := s._creer_unite("foreur", 0, c)
	var g1 := s._creer_unite("melee", 0, s._places(c, 4)[2])
	var g2 := s._creer_unite("tir", 0, s._places(c, 4)[3])
	s.commander({"j": 0, "t": "embarquer", "ids": [g1.id, g2.id], "cibles": [f.id]})
	tourner.call(s, 60)
	ok = _dire("foreur : deux guerriers à bord", s.abrites(f) == 2) and ok
	var but: Vector2i = s._places(c + Vector2i(9, 0), 1)[0]
	for y in range(-6, 7):
		if s.peut_placer("mur", c.x + 5, c.y + y):
			s._creer_batiment("mur", 1, c.x + 5, c.y + y, true)
	var victime := s._creer_unite("villageois", 1, but)
	s.commander({"j": 0, "t": "geste", "ids": [f.id], "quoi": "creuser", "x": but.x * 1000 + 500, "y": but.y * 1000 + 500})
	tourner.call(s, 20)
	var copie := Simulation.charger(s.sauver())
	ok = _dire("foreur : sous terre, personne ne peut le viser", f.abri > 0 and f.mode == Espace.SOUS_TERRE and s._ennemi_proche(victime, 20000, false) == null) and ok
	tourner.call(s, 160)
	tourner.call(copie, 160)
	ok = _dire("foreur : ressorti derrière le mur, ses guerriers dehors", f.abri == 0 and s.case_de(f).x > c.x + 5 and g1.abri == 0 and g2.abri == 0) and ok
	ok = _dire("foreur : la partie reprise continue pareil", copie.empreinte() == s.empreinte()) and ok
	ok = _dire("foreur : il doit souffler avant de recreuser", not Espace.pret(s, f)) and ok
	# Porte-bouclier : trois tireurs contre un soldat, avec et sans dôme
	var pertes := []
	for avec in [false, true]:
		var t: Simulation = neuve.call(10)
		var o: Vector2i = t._places(Vector2i(24, 24), 1)[0]
		var cible := t._creer_unite("soin", 0, o)
		if avec:
			t._creer_unite("bouclier", 0, t._places(o - Vector2i(1, 0), 1)[0]).consigne = Entite.TENIR
		for i in 3:
			var x := t._creer_unite("tir", 1, t._places(o + Vector2i(5, i), 1)[0])
			x.etat = Entite.ATTAQUE
			x.cible = cible.id
		var n := 0
		while cible.pv > 0 and n < 600:
			t.avancer()
			n += 1
		pertes.append(n)
	ok = _dire("bouclier : on tient bien plus longtemps sous le dôme %s" % str(pertes), pertes[1] > pertes[0] * 13 / 10) and ok
	# Marcheur des glaces : une armée à pied change d'île
	var passe := false
	var detail := []
	for graine in 12:
		var m := Simulation.nouvelle(graine, [{"civ": "europe", "niveau": 0}, {"civ": "inde", "niveau": 0}], {"taille": 48, "age": 11, "relief": "iles", "apres": true})
		var d: Vector2i = m.departs[0] + Vector2i(4, 4)
		var gl := m._creer_unite("glacier", 0, m._places(d, 1)[0])
		var troupe := []
		for i in 6:
			troupe.append(m._creer_unite(["melee", "tir", "monte"][i % 3], 0, m._places(d, 9)[i + 1]))
		var la: Vector2i = m._places(m.departs[1] + Vector2i(5, 5), 1)[0]
		if m.ile(la) == m.ile(d) or m._joignable(troupe[0], la):
			continue
		m.commander({"j": 0, "t": "aller", "ids": [gl.id] + troupe.map(func(u): return u.id), "x": la.x * 1000 + 500, "y": la.y * 1000 + 500})
		var gele := 0
		for i in 900:
			m.avancer()
			gele = maxi(gele, m.glaces.size())
			if i == 200:
				var k1 := Simulation.charger(m.sauver())
				var k2 := Simulation.charger(m.sauver())
				tourner.call(k1, 80)
				tourner.call(k2, 80)
				ok = _dire("glace : la partie reprise continue pareil", k1.empreinte() == k2.empreinte()) and ok
		var arrives: int = troupe.filter(func(u): return m.ile(m.case_de(u)) == m.ile(la)).size()
		detail = [gele, arrives]
		for u in m.unites[0]:
			u.pv = 0
		m._morts = true
		for i in 700:
			m.gagnant = -2  # la troupe a pu raser le foyer adverse en chemin
			m.avancer()
		passe = gele > 10 and arrives >= 5
		ok = _dire("glace : %d cases gelées, %d guerriers sur 6 de l'autre côté, puis tout fond (%d)" % [gele, arrives, m.glaces.size()], passe and m.glaces.size() < 14) and ok
		break
	ok = _dire("glace : une carte essayée", not detail.is_empty()) and ok
	# Araignée : un char immobilisé, un fantassin ignoré
	s = neuve.call(11)
	c = s._places(Vector2i(24, 24), 1)[0]
	var ar := s._creer_unite("araignee", 0, c)
	var char_ := s._creer_unite("monte", 1, s._places(c + Vector2i(3, 0), 1)[0])
	var fige := 0
	for i in 200:
		s.avancer()
		fige += 1 if char_.brouille > s.tour else 0
	ok = _dire("araignée : le marcheur est paralysé %d tours sur 200" % fige, fige > 80 and fige < 180) and ok
	char_.pv = 0
	s._morts = true
	s.avancer()
	s._creer_unite("melee", 1, s._places(c + Vector2i(3, 0), 1)[0])
	ar.cible = 0
	tourner.call(s, 4)
	ok = _dire("araignée : rien contre l'infanterie", ar.cible == 0 or s.electronique(s.ents[ar.cible])) and ok
	# Sauteur
	s = neuve.call(12)
	c = s._places(Vector2i(24, 24), 1)[0]
	for x in range(-7, 8):
		for y in range(-7, 8):
			if maxi(absi(x), absi(y)) == 4 and s.peut_placer("mur", c.x + x, c.y + y):
				s._creer_batiment("mur", 1, c.x + x, c.y + y, true)
	var sa := s._creer_unite("sauteur", 0, c)
	var loin: Vector2i = s._places(c + Vector2i(7, 0), 1)[0]
	s.commander({"j": 0, "t": "geste", "ids": [sa.id], "quoi": "bondir", "x": loin.x * 1000 + 500, "y": loin.y * 1000 + 500})
	tourner.call(s, 40)
	ok = _dire("sauteur : par-dessus le mur", s.case_de(sa).x > c.x + 4 and sa.mode == 0) and ok
	# Mirage
	s = neuve.call(12)
	c = s._places(Vector2i(24, 24), 1)[0]
	var mi := s._creer_unite("mirage", 0, c)
	for i in 3:
		s._creer_unite("melee", 0, s._places(c, 8)[i + 2])
	var pop := s.population(0)
	s.commander({"j": 0, "t": "geste", "ids": [mi.id], "quoi": "leurrer", "x": 0, "y": 0})
	s.avancer()
	var images: Array = s.unites[0].filter(func(u): return u.leurre > 0)
	ok = _dire("mirage : %d images, qui ne comptent pas dans la population" % images.size(), images.size() == Espace.LEURRES and s.population(0) == pop) and ok
	var ti := s._creer_unite("tir", 1, s._places(c + Vector2i(4, 0), 1)[0])
	var vie := ti.pv
	for u in s.unites[0]:
		if u.leurre == 0 and u.type in ["melee", "mirage"]:
			u.pv = 0
	s._morts = true
	tourner.call(s, 120)
	ok = _dire("mirage : un coup les dissipe, et elles ne blessent personne", ti.pv == vie and s.unites[0].filter(func(u): return u.leurre > 0).size() < images.size() and s.joueurs[1]["bilan"]["tues"] <= 1) and ok
	tourner.call(s, 300)
	ok = _dire("mirage : plus rien après trente secondes", s.unites[0].all(func(u): return u.leurre == 0)) and ok
	# Tisseur : gravité, puis conversion
	s = neuve.call(13)
	c = s._places(Vector2i(24, 24), 1)[0]
	var ts := s._creer_unite("tisseur", 0, c)
	var foule := []
	for i in 5:
		foule.append(s._creer_unite("villageois", 1, s._places(c + Vector2i(3, -2 + i), 1)[0]))
	var ecart := func() -> int: return foule.reduce(func(m, u): return maxi(m, s.distance(u, foule[2])), 0)
	var avant: int = ecart.call()
	tourner.call(s, 40)
	ok = _dire("tisseur : la foule se resserre (%d puis %d)" % [avant, ecart.call()], ecart.call() < avant) and ok
	ok = _dire("tisseur : en gravité, il ne convertit pas", foule.all(func(u): return u.joueur == 1)) and ok
	s.commander({"j": 0, "t": "mode", "ids": [ts.id], "m": Espace.CONVERSION})
	tourner.call(s, 200)
	ok = _dire("tisseur : en conversion, un ennemi change de camp", foule.any(func(u): return u.joueur == 0)) and ok
	# Passeur
	s = neuve.call(14, "terres", 64)
	c = s._places(s.departs[0] + Vector2i(5, 5), 1)[0]
	var pa := s._creer_unite("passeur", 0, c)
	var suite := []
	for i in 6:
		suite.append(s._creer_unite("melee", 0, s._places(c, 12)[i + 4]))
	var fin: Vector2i = s._places(Vector2i(32, 32) + (Vector2i(32, 32) - s.departs[0]) / 3, 1)[0]
	s.commander({"j": 0, "t": "geste", "ids": [pa.id] + suite.map(func(u): return u.id), "quoi": "ouvrir", "x": fin.x * 1000 + 500, "y": fin.y * 1000 + 500})
	tourner.call(s, 150)
	var la2: int = suite.filter(func(u): return absi(u.x - fin.x * 1000) < 6000 and absi(u.y - fin.y * 1000) < 6000).size()
	ok = _dire("passeur : %d guerriers sur 6 passés d'un bout à l'autre" % la2, la2 == 6) and ok
	s.commander({"j": 0, "t": "aller", "ids": [suite[0].id], "x": s.portails[0][3] if not s.portails.is_empty() else 0, "y": s.portails[0][4] if not s.portails.is_empty() else 0})
	tourner.call(s, 60)
	ok = _dire("passeur : la porte marche dans les deux sens", s.distance(suite[0], pa) < 7000) and ok
	var pres: Vector2i = s.departs[1]
	pa.pret = 0
	s.portails.clear()
	s.commander({"j": 0, "t": "geste", "ids": [pa.id], "quoi": "ouvrir", "x": pres.x * 1000, "y": pres.y * 1000})
	s.avancer()
	ok = _dire("passeur : jamais au pied d'un foyer ennemi", s.portails.is_empty()) and ok
	return ok

func _peuples() -> bool:
	## La règle propre et le départ de chaque peuple.
	var ok := true
	var partie := func(civ: String, autre: String) -> Simulation: return Simulation.nouvelle(44, [{"civ": civ, "niveau": 0}, {"civ": autre, "niveau": 0}], {"taille": 48, "age": 2, "relief": "terres"})
	var foyer := func(s: Simulation, j: int) -> Entite: return s.batiments[j].filter(func(b): return b.type == "foyer")[0]
	var e: Simulation = partie.call("europe", "japon")
	var f: Entite = foyer.call(e, 0)
	f.pv = f.pv_max / 2
	for i in 100:
		e.avancer()
	ok = _dire("Europe : le forum se répare seul", f.pv > f.pv_max * 52 / 100) and ok
	var u: Simulation = partie.call("etats_unis", "japon")
	for i in 21:
		u.avancer()
	var avant: int = u.joueurs[0]["stock"].reduce(func(a, b): return a + b, 0)
	for g in u.gisements:
		if Simulation._metier_de(g) == 2 and not u.joueurs[0]["reperes"].has(g.id):
			u._creer_unite("tir", 0, u._places(Vector2i(g.cx, g.cy), 1)[0])
			break
	for i in 20:
		u.avancer()
	ok = _dire("États-Unis : une découverte rapporte (%d)" % (u.joueurs[0]["stock"].reduce(func(a, b): return a + b, 0) - avant), u.joueurs[0]["stock"].reduce(func(a, b): return a + b, 0) - avant >= Peuples.DECOUVERTE and u.nombre(0, "tir") >= 1) and ok
	var r: Simulation = partie.call("russie", "japon")
	var chez := r._creer_unite("melee", 0, r._places(r.departs[0] + Vector2i(4, 0), 1)[0])
	var loin := r._creer_unite("melee", 0, r._places(Vector2i(24, 24), 1)[0])
	for i in 11:
		r.avancer()
	ok = _dire("Russie : protégée chez elle seulement", chez.aplomb == Peuples.TERRE_NATALE - 2 and loin.aplomb == 0) and ok
	var c: Simulation = partie.call("chine", "japon")
	var rang := []
	for p in c._places(Vector2i(24, 24), 6):
		rang.append(c._creer_unite("lance", 0, p))
	var seul := c._creer_unite("lance", 0, c._places(Vector2i(34, 14), 1)[0])
	for i in 11:
		c.avancer()
	ok = _dire("Chine : des rangs serrés protègent", rang[0].aplomb >= 8 and rang[0].aplomb <= Peuples.RANG_MAX and seul.aplomb == 0 and c.nombre(0, "villageois") == 8) and ok
	var n: Simulation = partie.call("inde", "japon")
	var champ: Array = n.batiments[0].filter(func(b): return b.type == "champ")
	var blesse := n._creer_unite("melee", 0, n._places(n.case_de(champ[0]) + Vector2i(2, 0), 1)[0]) if not champ.is_empty() else null
	if blesse:
		blesse.pv = blesse.pv_max / 2
		for i in 60:
			n.avancer()
	ok = _dire("Inde : un champ prêt, à trois places, qui soigne", blesse != null and blesse.pv > blesse.pv_max * 52 / 100 and n.stats[0]["champ"]["places"] == 3 and n.stats[1]["champ"]["places"] == 2) and ok
	var j: Simulation = partie.call("japon", "europe")
	var sabre := j._creer_unite("melee", 0, j._places(Vector2i(24, 24), 1)[0])
	var pv := sabre.pv_max
	for i in 3:
		var v := j._creer_unite("villageois", 1, j._places(Vector2i(25, 24), 1)[0])
		v.pv = 1
		j._frapper(sabre, v, j.carac(sabre))
	var grade := Peuples.grade(sabre)
	j._recalculer(0)
	var copie := Simulation.charger(bytes_to_var(var_to_bytes(j.sauver())))
	ok = _dire("Japon : trois victoires, deux grades, gardés par la sauvegarde", grade == 2 and sabre.pv_max == pv * 110 / 100 and copie.empreinte() == j.empreinte()) and ok
	return ok

func _uniques() -> bool:
	## Les secondes unités uniques et leurs talents, puis les deux savoirs de chaque château.
	var ok := true
	var monde := func(a: String, b: String) -> Simulation: return Simulation.nouvelle(31, [{"civ": a, "niveau": 0}, {"civ": b, "niveau": 0}], {"taille": 48, "age": 4, "relief": "terres"})
	for civ in Donnees.civilisations:
		var s: Simulation = monde.call(civ, "europe" if civ != "europe" else "inde")
		var savoirs := 0
		s.joueurs[0]["age"] = 6
		for x in s.techs_de(0, "chateau"):
			savoirs += 1 if Donnees.technologies[x].get("civ", "") == civ else 0
		var effets := 0
		for x in Donnees.technologies:
			if Donnees.technologies[x].get("civ", "") == civ:
				effets += Donnees.technologies[x]["effets"].size()
		ok = _dire("%s : %s, %d savoirs" % [civ, s.uniques_de(0), savoirs], s.uniques_de(0).size() == 2 and savoirs == 2 and effets >= 3) and ok
	# Hospitalier : soigne autour de lui
	var h: Simulation = monde.call("europe", "inde")
	var p: Vector2i = h._places(Vector2i(24, 24), 1)[0]
	h._creer_unite("hospitalier", 0, p)
	var blesse := h._creer_unite("melee", 0, h._places(p + Vector2i(1, 0), 1)[0])
	blesse.pv = blesse.pv_max / 4
	for i in 100:
		h.avancer()
	ok = _dire("l'hospitalier soigne autour de lui", blesse.pv > blesse.pv_max / 4) and ok
	# Terre cuite : se relève une fois, pas deux
	var c: Simulation = monde.call("chine", "inde")
	var t := c._creer_unite("terrecuite", 0, p)
	t.pv = 0
	c._morts = true
	c.avancer()
	var debout: bool = c.ents.has(t.id) and t.pv > 0 and t.pv < t.pv_max
	t.pv = 0
	c._morts = true
	c.avancer()
	ok = _dire("le guerrier de terre cuite se relève une seule fois", debout and not c.ents.has(t.id)) and ok
	# Chakram : quatre ennemis touchés
	var k: Simulation = monde.call("inde", "russie")
	var cible := k._places(p, 5)
	var ch := k._creer_unite("chakram", 0, cible[4])
	var gens := []
	for i in 4:
		gens.append(k._creer_unite("villageois", 1, cible[i]))
	k.commander({"j": 0, "t": "attaquer", "ids": [ch.id], "cible": gens[0].id})
	for i in 12:
		k.avancer()
	ok = _dire("le chakram rebondit", gens.filter(func(u): return u.pv < u.pv_max).size() >= 3) and ok
	# Ninja : ignoré de loin, premier coup double
	var n: Simulation = monde.call("japon", "russie")
	var nin := n._creer_unite("ninja", 0, p)
	var garde := n._creer_unite("tir", 1, n._places(p + Vector2i(4, 0), 1)[0])
	n.tour = 100
	n._ranger_secteurs()
	var cache_ok: bool = n.cache(nin) and n._ennemi_proche(garde, 8000, false) == null
	n._frapper(nin, garde, n.carac(nin))
	var un: int = garde.pv_max - garde.pv
	garde.pv = garde.pv_max
	n._frapper(nin, garde, n.carac(nin))
	var deux: int = garde.pv_max - garde.pv
	ok = _dire("le ninja se cache, frappe double (%d puis %d) et se découvre" % [un, deux], cache_ok and un >= deux * 2 - 2 and n._ennemi_proche(garde, 8000, false) == nin) and ok
	# Général Hiver, et valeur au combat : à coût égal contre l'autre unité unique
	var st := Donnees.calculer("russie", [], 6, ["hiver"])
	ok = _dire("le Général Hiver engourdit", st["special"]["hiver"] == 6) and ok
	for age in [4, 7]:
		for rang in 2:
			var bilan := []
			for civ in Donnees.civilisations:
				var part := 0
				for g in 6:
					var s := Simulation.nouvelle(50 + g, [{"civ": civ, "niveau": 0}, {"civ": civ, "niveau": 0}], {"taille": 48, "age": age, "relief": "terres"})
					var valeur := func(x: String) -> int: return s.cout(0, x).values().reduce(func(a, b): return a + b, 0)
					var u: String = s.uniques_de(0)[rang]
					var camps_ := [[], []]
					for i in 1500 / int(valeur.call(u)):
						camps_[g % 2].append(u)
					var reste := 1500
					var rg := 0
					while reste > 0:
						var x: String = ["melee", "tir", "lance", "monte", "tir"][rg % 5]
						rg += 1
						reste -= int(valeur.call(x))
						camps_[1 - g % 2].append(x)
					for j in 2:
						var pl := s._places(Vector2i(24 + (7 if j else -7), 24), camps_[j].size())
						var ids := []
						for i in camps_[j].size():
							ids.append(s._creer_unite(camps_[j][i], j, pl[i]).id)
						s.commander({"j": j, "t": "aller", "ids": ids, "x": 24000, "y": 24000, "combat": true})
					for i in 900:
						s.avancer()
					var r := [0, 0]
					for j in 2:
						for x in s.unites[j]:
							if x.type != "villageois":
								r[j] += int(valeur.call(x.type)) * x.pv / x.pv_max
					part += 100 * r[g % 2] / maxi(1, r[0] + r[1])
				bilan.append("%s %d %%" % [civ, part / 6])
			print("  âge %d, %s contre une troupe variée du même prix : " % [age, ["ancienne unité unique", "nouvelle"][rang]], bilan)
	return ok

func _champions() -> bool:
	## Un par civilisation, un seul à la fois, et de valeur comparable.
	var ok := true
	var civs: Array = Donnees.civilisations.keys()
	for civ in civs:
		var s := Simulation.nouvelle(77, [{"civ": civ, "niveau": 0}, {"civ": "europe" if civ != "europe" else "inde", "niveau": 0}], {"taille": 48, "age": 4, "relief": "terres"})
		var type := s.champion_de(0)
		var p: Vector2i = s._places(s.departs[0] + Vector2i(6, -6), 1)[0]
		s._creer_batiment("chateau", 0, p.x, p.y, true)
		s.joueurs[0]["stock"] = [9000, 9000, 9000, 9000, 9000, 9000]
		for i in 3:
			s.commander({"j": 0, "t": "former", "type": type, "attendre": true})
		for i in 950:
			s.avancer()
		var un: bool = s.nombre(0, type) == 1 and s.joueurs[0]["stock"][5] >= 9000 and s.joueurs[0]["stock"][4] <= 8700 and s.joueurs[0]["attente"].is_empty()
		# Un groupe mêlé, d'un coût proche de la moitié du champion, doit perdre ; le double doit gagner souvent
		var issues := []
		for nb in [8, 16, 28]:
			var d := Simulation.nouvelle(5, [{"civ": civ, "niveau": 0}, {"civ": "russie" if civ != "russie" else "japon", "niveau": 0}], {"taille": 48, "age": 4, "relief": "terres"})
			var c: Vector2i = d._places(Vector2i(24, 24), 1)[0]
			var h := d._creer_unite(type, 0, c)
			var ids := []
			var pl := d._places(c + Vector2i(7, 0), nb)
			for i in nb:
				ids.append(d._creer_unite(["melee", "tir", "lance", "tir"][i % 4], 1, pl[i]).id)
			d.commander({"j": 0, "t": "assaut", "ids": [h.id], "x": c.x * 1000 + 7000, "y": c.y * 1000})
			d.commander({"j": 1, "t": "assaut", "ids": ids, "x": c.x * 1000, "y": c.y * 1000})
			for i in 900:
				d.avancer()
			issues.append("%d%%/%d" % [100 * maxi(0, h.pv) / h.pv_max, ids.filter(func(i): return d.ents.has(i) and d.ents[i].joueur == 1).size()])
		# Perdu, il peut revenir
		for u in s.unites[0]:
			if u.type == type:
				u.pv = 0
		s._morts = true
		s.avancer()
		s.commander({"j": 0, "t": "former", "type": type})
		s.avancer()
		var revient: bool = s.batiments[0].any(func(b): return type in b.file)
		ok = _dire("champion %s : unique %s, revient %s, contre 8/16/28 guerriers (vie/survivants) %s" % [s.stats[0][type]["nom"], un, revient, issues], un and revient) and ok
	return ok

func _faune() -> bool:
	## La carte est vivante sans être encombrée, et chaque proie se chasse et se mange.
	var ok := true
	for relief in ["terres", "lac", "iles"]:
		var nb := []
		for taille in [48, 104]:
			var s := Simulation.nouvelle(31, [{"civ": "inde", "niveau": 0}, {"civ": "japon", "niveau": 0}], {"taille": taille, "relief": relief})
			var n := {}
			for u in s.unites[-1]:
				n[u.type] = n.get(u.type, 0) + 1
			nb.append(n)
			var total: int = s.unites[-1].size()
			ok = ok and n.size() >= 6 and total >= 18 and total <= 170
		ok = _dire("faune sur « %s » : petite %s, immense %s" % [relief, nb[0], nb[1]], ok) and ok
	for type in ["lapin", "oie", "castor", "biche", "cerf", "sanglier", "bison", "megaceros", "raton", "faisan", "cygne", "paon", "panda", "macaque", "dindon", "renne", "chamois", "goupil", "aurochs", "ours_brun"]:
		var s := Simulation.nouvelle(8, [{"civ": "inde", "niveau": 0}, {"civ": "japon", "niveau": 0}], {"taille": 48, "relief": "terres"})
		var nb: int = 3 if type in ["sanglier"] else (6 if type in ["bison", "aurochs", "ours_brun"] else 1)
		var p: Vector2i = s._places(s.departs[0] + Vector2i(5, -5), 1)[0]
		var b := s._creer_unite(type, -1, p)
		var ids := []
		for u in s.unites[0]:
			if ids.size() < nb:
				ids.append(u.id)
		s.commander({"j": 0, "t": "attaquer", "ids": ids, "cible": b.id})
		var mort := -1
		var mange := false
		for i in 900:
			s.avancer()
			mange = mange or s.gisements.any(func(g): return g.espece == type and g.quantite < g.pv_max)
			if mort < 0 and not s.ents.has(b.id):
				mort = i
				s.commander({"j": 0, "t": "repartition", "poids": [1, 0, 0, 0, 0, 0]})
		var viande: Array = s.gisements.filter(func(g): return g.type == "gibier" and g.espece == type and g.joueur == -1 and maxi(absi(g.cx - p.x), absi(g.cy - p.y)) < 12)
		mange = mange or viande.is_empty()
		var pertes: int = ids.filter(func(i): return not s.ents.has(i)).size()
		ok = _dire("%d villageois chassent : %s, abattu en %d s, dépecé %s, pertes %d" % [nb, type, mort / 10, mange, pertes], mort > 0 and mange and pertes <= 1) and ok
	return ok

func _consignes() -> bool:
	var ok := true
	var monter := func() -> Array:
		var s := Simulation.nouvelle(77, [{"civ": "inde", "niveau": 0}, {"civ": "japon", "niveau": 0}], {"taille": 64, "relief": "terres", "age": 2})
		for u in s.unites[-1]:
			u.pv = 0
		s._morts = true
		s.avancer()
		var ids := []
		for p in s._places(s.departs[0] + Vector2i(6, -6), 4):
			ids.append(s._creer_unite("melee", 0, p).id)
		return [s, ids]
	# Patrouille : plusieurs allers-retours
	var x: Array = monter.call()
	var s: Simulation = x[0]
	var u: Entite = s.ents[x[1][0]]
	var a := Vector2i(u.x, u.y)
	var but: Vector2i = s._places(s.departs[0] + Vector2i(15, -1), 1)[0] * 1000
	s.commander({"j": 0, "t": "consigne", "ids": x[1], "m": "patrouille", "x": but.x, "y": but.y})
	var bouts := 0
	var chez := true
	for i in 2400:
		s.avancer()
		if chez and maxi(absi(u.x - but.x), absi(u.y - but.y)) < 3000:
			chez = false
			bouts += 1
		elif not chez and maxi(absi(u.x - a.x), absi(u.y - a.y)) < 3000:
			chez = true
			bouts += 1
	ok = _dire("patrouille : %d traversées en 4 min" % bouts, bouts >= 4) and ok
	# Un ennemi sur la ronde est combattu, puis la ronde reprend
	var mi: Vector2i = (a + but) / 2000
	var e := s._creer_unite("lance", 1, s._places(mi, 1)[0])
	for i in 900:
		s.avancer()
	ok = _dire("patrouille : intrus abattu, ronde reprise", not s.ents.has(e.id) and x[1].any(func(i): return s.ents.has(i) and s.ents[i].consigne == Entite.PATROUILLE)) and ok
	# Escorte : elle suit le villageois et le défend
	x = monter.call()
	s = x[0]
	var v: Entite = s.unites[0].filter(func(w): return w.type == "villageois")[0]
	s.commander({"j": 0, "t": "consigne", "ids": x[1], "m": "proteger", "cible": v.id})
	but = s._places(s.departs[0] + Vector2i(16, 2), 1)[0] * 1000
	s.commander({"j": 0, "t": "aller", "ids": [v.id], "x": but.x, "y": but.y})
	for i in 130:
		s.avancer()
	var pire := 0
	for i in x[1]:
		pire = maxi(pire, s.distance(s.ents[i], v))
	e = s._creer_unite("lance", 1, s._places(s.case_de(v) + Vector2i(4, 0), 1)[0])
	s.commander({"j": 1, "t": "attaquer", "ids": [e.id], "cible": v.id})
	for i in 200:
		s.avancer()
	ok = _dire("escorte : au plus à %d cases, villageois sauvé" % (pire / 1000), pire < 7000 and not s.ents.has(e.id) and s.ents.has(v.id)) and ok
	# Zone : on repousse sans se laisser entraîner
	x = monter.call()
	s = x[0]
	var c: Vector2i = s._places(s.departs[0] + Vector2i(8, -4), 1)[0] * 1000
	s.commander({"j": 0, "t": "consigne", "ids": x[1], "m": "zone", "x": c.x, "y": c.y})
	for i in 120:
		s.avancer()
	e = s._creer_unite("monte", 1, s._places(c / 1000 + Vector2i(4, 0), 1)[0])
	s.commander({"j": 1, "t": "aller", "ids": [e.id], "x": s.departs[1].x * 1000, "y": s.departs[1].y * 1000})
	pire = 0
	for i in 500:
		s.avancer()
		for k in x[1]:
			if s.ents.has(k):
				pire = maxi(pire, maxi(absi(s.ents[k].x - c.x), absi(s.ents[k].y - c.y)))
	var fin := 0
	for k in x[1]:
		if s.ents.has(k):
			fin = maxi(fin, maxi(absi(s.ents[k].x - c.x), absi(s.ents[k].y - c.y)))
	ok = _dire("zone gardée : poursuite jusqu'à %d cases, retour à %d" % [pire / 1000, fin / 1000], pire < 12500 and fin < 4500) and ok
	# Tenir : pas un pas
	x = monter.call()
	s = x[0]
	s.commander({"j": 0, "t": "consigne", "ids": x[1], "m": "tenir"})
	s.avancer()
	u = s.ents[x[1][0]]
	a = Vector2i(u.x, u.y)
	e = s._creer_unite("tir", 1, s._places(s.case_de(u) + Vector2i(5, 0), 1)[0])
	for i in 60:
		s.avancer()
	ok = _dire("position tenue sous les tirs (écart %d)" % maxi(absi(u.x - a.x), absi(u.y - a.y)), maxi(absi(u.x - a.x), absi(u.y - a.y)) < 900) and ok
	var copie := Simulation.charger(s.sauver())
	ok = _dire("consignes conservées dans la sauvegarde", copie.ents[u.id].consigne == Entite.TENIR) and ok
	return ok

func _climat() -> bool:
	## Nuit et météo : mêmes pour tous, sauvegardées, et sans bloquer une partie.
	var ok := true
	var vus := {}
	for g in 40:
		for k in range(0, 40000, Climat.BLOC):
			vus[Climat.temps(k, g)] = vus.get(Climat.temps(k, g), 0) + 1
	ok = _dire("les six temps existent : %s" % vus, vus.size() == 6 and vus[Climat.BEAU] > vus[Climat.PLUIE]) and ok
	var saut := 0
	for k in Climat.JOUR * 2:
		saut = maxi(saut, absi(Climat.obscurite(k + 1) - Climat.obscurite(k)))
	ok = _dire("la nuit tombe sans à-coup", saut <= 1 and Climat.obscurite(0) == 0 and Climat.obscurite(Climat.NUIT) == 100) and ok
	var o := {"climat": 1, "taille": 64, "age": 2, "relief": "lac"}
	var a := Simulation.nouvelle(12, camps(["russie", "japon", "inde"], [4, 5, 3]), o)
	var b := Simulation.nouvelle(12, camps(["russie", "japon", "inde"], [4, 5, 3]), o)
	for i in 7000:
		a.avancer()
		b.avancer()
		if i in [900, 3100, 5003]:
			b = Simulation.charger(bytes_to_var(var_to_bytes(b.sauver())))
	ok = _dire("climat : déterminisme et sauvegarde", a.empreinte() == b.empreinte() and b.climat == 1) and ok
	# Un champ sous la pluie, sous le beau temps et sous la neige
	var recolte := {}
	for m in [Climat.BEAU, Climat.PLUIE, Climat.NEIGE]:
		var s := Simulation.nouvelle(5, camps(["inde", "europe"], [0, 0]), {"age": 2})
		var f: Entite = s.batiments[0][0]
		var u: Entite = s.unites[0][0]
		var c: Entite = null
		s.avancer()
		for d in [Vector2i(5, 1), Vector2i(-5, 1), Vector2i(1, 5), Vector2i(1, -5), Vector2i(-5, -4), Vector2i(5, 5)]:
			c = s._creer_batiment("champ", 0, f.cx + d.x, f.cy + d.y, true)
			if s._envoyer_recolter(u, c):
				break
		s.meteo = m
		for i in 900:
			s.avancer()
			if u.etat == Entite.RECOLTE and u.gisement == c.id:
				break
		u.charge = 0
		var avant := 0
		s.avancer()
		recolte[m] = u.charge - avant
	ok = _dire("champs : beau %d, pluie %d, neige %d" % [recolte[0], recolte[2], recolte[5]], recolte[2] > recolte[0] and recolte[0] > recolte[5] and recolte[5] > 0) and ok
	var fin := 0
	for g in 3:
		var s := _jouer(300 + g, ["europe", "chine"], [4, 4], {"age": g * 3, "climat": 1})
		fin += 1 if s.gagnant >= 0 else 0
	ok = _dire("parties avec climat terminées : %d/3" % fin, fin >= 2) and ok
	return ok

func _chasse() -> bool:
	## Toucher la nourriture sans baies alentour : le villageois part chasser, et rapporte.
	var ok := true
	for loin in [false, true]:
		var s := Simulation.nouvelle(5, camps(["russie", "europe"], [0, 0]))
		var f: Entite = s.batiments[0][0]
		for u in s.unites[Simulation.NEUTRE].duplicate():
			s.unites[Simulation.NEUTRE].erase(u)
			s.ents.erase(u.id)
		for g in s.gisements:
			if g.type == "baies" and loin:
				g.quantite = 0
		s.reveler(0)
		for p in s._places(Vector2i(f.cx + (14 if f.cx < s.n / 2 else -14), f.cy + (14 if f.cy < s.n / 2 else -14)), 3):
			s._creer_unite("biche", Simulation.NEUTRE, p)
		for u in s.unites[0]:
			s._chercher(u, 1)
		for i in 20:
			s.avancer()
		var stock: int = s.joueurs[0]["stock"][0]
		s.commander({"j": 0, "t": "renfort_ressource", "r": 0})
		s.avancer()
		s.avancer()
		var chasseurs: int = s.unites[0].filter(func(u): return u.etat == Entite.ATTAQUE).size()
		ok = _dire("nourriture %s : %d chasseur" % ["sans baies" if loin else "avec baies", chasseurs], (chasseurs > 0) == loin) and ok
		if loin:
			for i in 1500:
				s.avancer()
			ok = _dire("la chasse nourrit : +%d" % (s.joueurs[0]["stock"][0] - stock), s.joueurs[0]["stock"][0] > stock) and ok
	var s := Simulation.nouvelle(5, camps(["inde", "europe"], [0, 0]))
	return _dire("guerriers plus longs à former : %d s, villageois %d s" % [s.duree(0, "melee") / 10, s.duree(0, "villageois") / 10], s.duree(0, "melee") >= 200 and s.duree(0, "villageois") <= 100) and ok

func _portage() -> bool:
	## Montgolfière, hélicoptère et avion : par-dessus la mer, à pied seulement, et tous perdus si l'appareil tombe.
	var ok := true
	for x in [["ballon", 5, 3], ["helico", 7, 5], ["cargo", 6, 10]]:
		var s := Simulation.nouvelle(12, camps(["europe", "inde"], [0, 0]), {"age": x[1], "relief": "iles", "taille": 64})
		var d: Vector2i = s.departs[0]
		var engin := s._creer_unite(x[0], 0, s._places(d + Vector2i(-6, 0), 1, s.grille)[0])
		var ids := []
		for p in s._places(d + Vector2i(4, 4), 12):
			ids.append(s._creer_unite("lance", 0, p).id)
		var char_ := s._creer_unite("monte", 0, s._places(d + Vector2i(4, 7), 1)[0])
		s.commander({"j": 0, "t": "embarquer", "ids": [char_.id] + ids, "cibles": [engin.id]})
		for i in 400:
			s.avancer()
		var montes := s.abrites(engin)
		ok = _dire("%s : %d à bord sur %d places, le char reste à terre" % [x[0], montes, x[2]], montes == x[2] and char_.abri == 0) and ok
		var b := Simulation.charger(bytes_to_var(var_to_bytes(s.sauver())))
		var but: Vector2i = s._places(s.departs[1] + Vector2i(9, 0), 1)[0]
		for z in [s, b]:
			z.commander({"j": 0, "t": "debarquer", "ids": [engin.id], "x": but.x * 1000, "y": but.y * 1000})
		var arrives := 0
		for i in 900:
			s.avancer()
			b.avancer()
			for ev in s.evenements:
				if ev["t"] == "debarque":
					arrives = ev["ids"].filter(func(k): return s.ile(s.case_de(s.ents[k])) == s.ile(but)).size()
			s.evenements.clear()
		ok = _dire("%s : %d déposés sur l'autre île, identique après sauvegarde" % [x[0], arrives], arrives == x[2] and s.abrites(engin) == 0 and s.empreinte() == b.empreinte()) and ok
	var s := Simulation.nouvelle(12, camps(["europe", "inde"], [0, 0]), {"age": 6})
	var avion := s._creer_unite("cargo", 0, s.departs[0] + Vector2i(5, 5))
	var gens := []
	for p in s._places(s.departs[0] + Vector2i(4, 4), 4):
		gens.append(s._creer_unite("melee", 0, p))
	s.commander({"j": 0, "t": "embarquer", "ids": gens.map(func(u): return u.id), "cibles": [avion.id]})
	for i in 200:
		s.avancer()
	var dedans := s.abrites(avion)
	avion.pv = 0
	s._morts = true
	for i in 5:
		s.avancer()
	return _dire("avion abattu : %d passagers perdus" % dedans, dedans == 4 and gens.all(func(u): return not s.ents.has(u.id))) and ok

func _compte(s: Simulation) -> Dictionary:
	var n := {}
	for u in s.unites[-1]:
		n[u.type] = n.get(u.type, 0) + 1
	return n

func _epoques() -> bool:
	## Pas d'anachronisme, des espèces qui se relaient, des prédateurs qui chassent, un enclos qui nourrit.
	var ok := true
	for age in 10:
		var s := Simulation.nouvelle(40 + age, camps(["inde", "russie", "chine"], [0, 0, 0]), {"age": age, "taille": 84})
		var n := _compte(s)
		var intrus: Array = n.keys().filter(func(t): return not Faune.de_saison(t, Faune.epoque(age)))
		ok = _dire("âge %d : %s" % [age, n], intrus.is_empty() and n.size() >= 8 and n.has("panda") and n.has("renne") and n.has("tigre_bengale")) and ok
	# Une partie qui traverse les âges : les mammouths s'effacent, la relève arrive
	var a := Simulation.nouvelle(51, camps(["europe", "japon"], [0, 0]), {"taille": 64, "faune": 1, "climat": 1})
	var viande0 := 0
	for u in a.unites[-1]:
		viande0 += Donnees.unites[u.type]["viande"]
	for age in [1, 3, 5, 7, 9]:
		a.joueurs[0]["age"] = age
		a._recalculer(0)
		for i in 5400:
			a.avancer()
		var n := _compte(a)
		var viande := 0
		for u in a.unites[-1]:
			viande += Donnees.unites[u.type]["viande"]
		var intrus: Array = n.keys().filter(func(t): return not Faune.de_saison(t, Faune.epoque(age)))
		ok = _dire("passage à l'âge %d : %s, restes %s, viande %d %%" % [age, n, intrus, viande * 100 / viande0], intrus.size() <= 2 and viande * 100 / viande0 < 130 and viande > 0) and ok
	var b := Simulation.charger(bytes_to_var(var_to_bytes(a.sauver())))
	for i in 1500:
		a.avancer()
		b.avancer()
	ok = _dire("faune identique après sauvegarde", a.empreinte() == b.empreinte()) and ok
	# Le loup et le villageois isolé, puis le villageois entouré
	for groupe in [1, 4]:
		var s := Simulation.nouvelle(8, camps(["europe", "japon"], [0, 0]), {"taille": 64, "age": 1, "faune": 1})
		for u in s.unites[-1].duplicate():
			s.unites[-1].erase(u)
			s.ents.erase(u.id)
		s.tour = 2400
		var p: Vector2i = s._places(Vector2i(s.n / 2, s.n / 2), 1)[0]
		var gens := []
		for q in s._places(p, groupe):
			gens.append(s._creer_unite("villageois", 0, q))
			gens[-1].etat = Entite.MARCHE
		var loup := s._creer_unite("loup", -1, s._places(p + Vector2i(2, 0), 1)[0])
		loup.ronde = s.tour
		s._creer_unite("lapin", -1, s._places(p + Vector2i(5, 0), 1)[0])
		var mordu := false
		var lapin := true
		for i in (700 if groupe == 1 else 3000):
			s.avancer()
			for u in gens:
				mordu = mordu or u.pv < u.pv_max
			lapin = lapin and s.unites[-1].any(func(u): return u.type == "lapin")
		ok = _dire("%d villageois près d'un loup : mordu %s, lapin mangé %s" % [groupe, mordu, not lapin], mordu == (groupe == 1) and (groupe == 1 or not lapin)) and ok
	var s := Simulation.nouvelle(8, camps(["europe", "japon"], [0, 0]), {"taille": 48, "age": 1})
	var f: Entite = s.batiments[0][0]
	s._creer_batiment("enclos", 0, f.cx + 6, f.cy + 5, true)
	var avant: int = s.joueurs[0]["bilan"]["recolte"]
	var gagne := 0
	for i in 1200:
		s.avancer()
		for ev in s.evenements:
			if ev["t"] == "enclos":
				gagne += ev["n"]
		s.evenements.clear()
	ok = _dire("l'enclos rapporte %d de viande en 2 minutes" % gagne, gagne == 24) and ok
	return ok

func _detroit(age: int, longueur: int, graine := 5) -> Array:
	## Deux îles séparées par un bras d'eau de `longueur` cases : [partie, case d'eau, rive gauche, rive droite].
	var s := Simulation.new()
	s.graine = graine
	s.rng.seed = graine  # sinon le tirage change à chaque lancement
	s.n = 48
	s.relief = "iles"
	for x in range(20, 20 + longueur):
		for y in 48:
			s.eau[Vector2i(x, y)] = true
	s.departs = [Vector2i(8, 22), Vector2i(20 + longueur + 6, 22)]
	s._preparer(2)
	for j in 2:
		var voies := []
		for i in age:
			voies.append("a")
		s.joueurs.append({"civ": ["europe", "japon"][j], "niveau": 0, "equipe": j, "stock": [9000, 9000, 9000, 9000, 9000, 9000], "voies": voies, "age": age, "evolution": 0, "voie_en_cours": "",
			"style": "equilibre", "poids": [5, 4, 1, 0, 0, 0], "elimine": false, "compte": 0, "attente": [], "techs": [], "extra": [], "bilan": {"formes": 0, "perdus": 0, "tues": 0, "recolte": 0, "batiments": 0}})
		s.stats.append(s._calculer(j))
		var f := s._creer_batiment("foyer", j, s.departs[j].x, s.departs[j].y, true)
		for i in 5:
			s._creer_unite("villageois", j, s.case_libre_autour(f, Vector2i(24, 22 + i)))
	s._apres_joueurs()
	return [s, Vector2i(22, 24), Vector2i(17, 24), Vector2i(22 + longueur, 24)]

func _tourner(s: Simulation, nb: int) -> void:
	for i in nb:
		s.avancer()
		s.evenements.clear()

func _ponts() -> bool:
	var ok := true
	# Longueur, îles visitées
	var l := _detroit(1, 6)
	var s: Simulation = l[0]
	var p: Vector2i = l[1]
	_tourner(s, 12)
	ok = _dire("pas de pont vers une île inconnue", Ponts.travee(s, 0, p, 0)["motif"].begins_with("Tu n'as pas")) and ok
	var eclaireur := s._creer_unite("melee", 0, l[3])
	_tourner(s, 12)
	ok = _dire("pont possible après la visite", Ponts.travee(s, 0, p, 0)["motif"] == "" and s.ile(l[2]) != s.ile(l[3])) and ok
	ok = _dire("dans l'autre sens, pas de rive", Ponts.travee(s, 0, p, 1)["motif"] != "") and ok
	s.joueurs[0]["age"] = 0
	ok = _dire("trop long à l'âge de pierre", Ponts.travee(s, 0, p, 0)["motif"].begins_with("Trop long")) and ok
	s.joueurs[0]["age"] = 1
	var avant: int = s.joueurs[0]["stock"][1]
	s.commander({"t": "ponter", "j": 0, "x": p.x, "y": p.y, "axe": 0, "levis": false})
	s.avancer()
	ok = _dire("prix payé : %d" % (avant - s.joueurs[0]["stock"][1]), avant - s.joueurs[0]["stock"][1] >= 6 * 15) and ok
	var temps := 0
	while s.ile(l[2]) != s.ile(l[3]) and temps < 3000:
		_tourner(s, 10)
		temps += 10
	ok = _dire("pont de 6 cases bâti case par case en %d s" % (temps / 10), temps < 1500 and s.nombre(0, "pont", true) == 6) and ok
	ok = _dire("un pont bas barre la mer", s._mer.is_point_solid(p) and not s.grille.is_point_solid(p)) and ok
	# Traversée des deux camps, sauvegarde au milieu du pont
	var ami := s._creer_unite("melee", 0, l[2])
	s._deplacer_groupe(0, [ami.id], Vector2i(l[3].x + 2, 24) * 1000, Entite.MARCHE)
	var rival := s._creer_unite("villageois", 1, l[3] + Vector2i(1, 3))
	s._deplacer_groupe(1, [rival.id], Vector2i(15, 28) * 1000, Entite.MARCHE)
	_tourner(s, 40)
	var copie := Simulation.charger(bytes_to_var(var_to_bytes(s.sauver())))
	_tourner(s, 200)
	_tourner(copie, 200)
	ok = _dire("chacun a traversé", ami.x > 26000 and s.case_de(rival).x < 20) and ok
	ok = _dire("ponts identiques après sauvegarde", s.empreinte() == copie.empreinte()) and ok
	# Maison sur le pont, montés sur des troncs
	ok = _dire("rien ne se bâtit sur un pont", not s.peut_placer("mur", p.x, p.y)) and ok
	s.ponts[p].palier = 0
	Ponts.poser(s, p)
	var cheval := s._creer_unite("monte", 0, l[2])
	ok = _dire("troncs : à pied oui, à cheval non", not s._joignable(cheval, l[3]) and s._joignable(ami, l[2])) and ok
	s.ponts[p].palier = 1
	Ponts.poser(s, p)
	ok = _dire("pont de bois : à cheval aussi", s._joignable(cheval, l[3])) and ok
	# Effondrement : seul celui qui est sur la travée tombe
	var perdu := s._creer_unite("melee", 0, p)
	var sauf := s._creer_unite("melee", 0, p - Vector2i(1, 0))
	perdu.consigne = Entite.TENIR
	sauf.consigne = Entite.TENIR
	s.ponts[p].pv = 0
	s._morts = true
	_tourner(s, 3)
	ok = _dire("la travée tombe avec son guerrier", not s.ents.has(perdu.id) and s.ents.has(sauf.id) and s.ile(l[2]) != s.ile(l[3]) and not s._mer.is_point_solid(p)) and ok
	ok = _dire("reste une travée à refaire", Ponts.travee(s, 0, p, 0)["manque"].size() == 1) and ok
	s.commander({"t": "ponter", "j": 0, "x": p.x, "y": p.y, "axe": 0, "levis": false})
	_tourner(s, 500)
	ok = _dire("pont réparé", s.ile(l[2]) == s.ile(l[3])) and ok
	# Attaque ennemie
	var brutes := []
	for i in 5:
		brutes.append(s._creer_unite("melee", 1, l[3] + Vector2i(1, i)).id)
	s.commander({"t": "attaquer", "j": 1, "ids": brutes, "cible": s.ponts[p].id})
	_tourner(s, 900)
	ok = _dire("l'ennemi coupe le pont", not s.ponts.has(p)) and ok
	# Pont de pierre, pont-levis, modernisation
	l = _detroit(3, 9)
	s = l[0]
	p = l[1]
	s.joueurs[0]["visites"] = {1: true, 2: true}
	s.commander({"t": "ponter", "j": 0, "x": p.x, "y": p.y, "axe": 0, "levis": false})
	_tourner(s, 1500)
	ok = _dire("les navires passent sous la pierre", s.ile(l[2]) == s.ile(l[3]) and not s._mer.is_point_solid(p)) and ok
	s.commander({"t": "ponter", "j": 0, "x": p.x, "y": 30, "axe": 0, "levis": true})
	_tourner(s, 1500)
	var m: Entite = Ponts.mobile(s, s.ponts[Vector2i(p.x, 30)])
	var c := Vector2i(m.cx, m.cy)
	ok = _dire("pont-levis baissé : mer fermée", m.fini and s._mer.is_point_solid(c) and not s.grille.is_point_solid(c)) and ok
	var dessus := s._creer_unite("melee", 0, c)
	dessus.consigne = Entite.TENIR
	s.commander({"t": "lever", "j": 1, "cible": m.id})
	_tourner(s, 2)
	ok = _dire("l'adversaire ne peut pas le lever", m.levis == Ponts.MOBILE) and ok
	s.commander({"t": "lever", "j": 0, "cible": s.ponts[Vector2i(p.x, 30)].id})
	_tourner(s, 2)
	ok = _dire("levé : navires oui, piétons non, personne ne tombe", m.levis == Ponts.LEVE and not s._mer.is_point_solid(c) and s.grille.is_point_solid(c) and dessus.pv > 0 and s.case_de(dessus) != c) and ok
	var nef := s._creer_unite("navire", 0, c + Vector2i(0, 3))
	s._deplacer_groupe(0, [nef.id], (c - Vector2i(0, 4)) * 1000 , Entite.MARCHE)
	_tourner(s, 200)
	ok = _dire("un navire franchit le pont levé", s.case_de(nef).y < 30) and ok
	copie = Simulation.charger(bytes_to_var(var_to_bytes(s.sauver())))
	s.commander({"t": "lever", "j": 0, "cible": m.id})
	copie.commander({"t": "lever", "j": 0, "cible": m.id})
	_tourner(s, 30)
	_tourner(copie, 30)
	ok = _dire("rebaissé, et pareil après sauvegarde", m.levis == Ponts.MOBILE and s.empreinte() == copie.empreinte()) and ok
	s.joueurs[0]["age"] = 5
	s.joueurs[0]["voies"] = ["a", "a", "a", "a", "a"]
	s._recalculer(0)
	var pr := Ponts.prix_modernisation(s, s.ponts[p])
	var pv: int = s.ponts[p].pv_max
	s.commander({"t": "moderniser", "j": 0, "cible": s.ponts[p].id})
	_tourner(s, 2)
	ok = _dire("modernisé en acier : %s" % pr, not pr.is_empty() and s.ponts[p].palier == 3 and s.ponts[p].pv_max > pv and Ponts.prix_modernisation(s, s.ponts[p]).is_empty()) and ok
	# Bots sur des îles
	var bilan := [0, 0, 0]
	for g in 6:
		s = Simulation.nouvelle(700 + g, camps(["europe", "chine"], [5, 4]), {"taille": [48, 64][g % 2], "age": [2, 4, 5][g % 3], "relief": "iles"})
		var batis := {}
		var relie := false
		while s.gagnant == -2 and s.tour < 14000:
			s.avancer()
			for ev in s.evenements:
				if ev["t"] == "pont":
					batis[ev["j"]] = batis.get(ev["j"], 0) + 1
			s.evenements.clear()
			if s.tour % 100 == 0:
				relie = relie or s.ile(s.departs[0] - Vector2i.ONE) == s.ile(s.departs[1] - Vector2i.ONE)
		bilan[0] += 1 if not batis.is_empty() else 0
		bilan[1] += 1 if relie else 0
		bilan[2] += 1 if s.gagnant != -2 else 0
		print("     îles %d : ponts %s, reliées %s, vainqueur %d à %d s" % [700 + g, batis, relie, s.gagnant, s.tour / 10])
	ok = _dire("bots : ponts dans %d parties sur 6, îles de départ reliées dans %d, %d finies" % bilan, bilan[0] >= 2) and ok
	return ok

func _ciel() -> bool:
	## À prix égal, l'aviation harcèle une armée variée mais ne l'efface plus ; elle rentre se réarmer.
	var ok := true
	for avion in ["chasseur", "bombardier", "helico"]:
		var s := Simulation.nouvelle(5, camps(["europe", "europe"], [0, 0]), {"taille": 64, "age": 7, "faune": 0, "climat": 1})
		s._creer_batiment("aerodrome", 0, s.departs[0].x + 5, s.departs[0].y + 5, true)
		var c := Vector2i(32, 32)
		var prix := func(t: String) -> int: return s.cout(0, t).values().reduce(func(a, b): return a + b, 0)
		var sol := []
		var total := 0
		while total < 1800:
			var t: String = ["melee", "lance", "tir", "monte"][sol.size() % 4]
			total += prix.call(t)
			sol.append(s._creer_unite(t, 1, s._places(c, 30)[mini(29, sol.size())]))
		var air := []
		for i in total / prix.call(avion):
			air.append(s._creer_unite(avion, 0, c + Vector2i(-9, i % 5 - 2)))
		var vie := func() -> int: return sol.reduce(func(a, u): return a + maxi(0, u.pv), 0)
		var debut: int = vie.call()
		s._deplacer_groupe(0, air.map(func(u): return u.id), c * 1000, Entite.ASSAUT)
		_tourner(s, 300)
		var reste: int = vie.call() * 100 / debut
		ok = _dire("%s : l'armée garde %d %% de sa vie après 30 s" % [avion, reste], reste >= 40 and reste < 95) and ok
	var s := Simulation.nouvelle(5, camps(["europe", "europe"], [0, 0]), {"taille": 48, "age": 7, "faune": 0, "climat": 1})
	s._creer_batiment("aerodrome", 0, s.departs[0].x + 5, s.departs[0].y + 5, true)
	var a := s._creer_unite("chasseur", 0, s.departs[0] + Vector2i(12, 8))
	a.tirs = s.carac(a)["munitions"]
	_tourner(s, 40)
	var vide := s.a_sec(a)
	_tourner(s, 200)
	ok = _dire("soute vide, l'avion rentre se réarmer", vide and a.tirs == 0) and ok
	return ok

func _pieges() -> bool:
	## Fosse, chevaux de frise, barbelés, mines, hérissons : chacun son effet, et tous suivent l'époque.
	var ok := true
	var poser := func(s: Simulation, type: String, cases: Array) -> Array:
		s.commander({"t": "pieger", "j": 0, "type": type, "cases": cases})
		s.avancer()
		return cases.map(func(c):
			var b: Entite = s.pieges[c]
			b.fini = true
			b.pv = b.pv_max
			Pieges.poser(s, b)
			return b)
	var terrain := func(age: int) -> Simulation:
		var s := _detroit(age, 3)[0] as Simulation
		return s
	var passer := func(s: Simulation, type: String, j: int, y: int, nb := 60) -> Entite:
		var u := s._creer_unite(type, j, Vector2i(10, y))
		s._deplacer_groupe(j, [u.id], Vector2i(17, y) * 1000 + Vector2i(500, 500), Entite.MARCHE)
		_tourner(s, nb)
		return u
	# Fosse
	var s: Simulation = terrain.call(2)
	var b: Entite = poser.call(s, "piege", [Vector2i(13, 30)])[0]
	var ami: Entite = passer.call(s, "melee", 0, 30, 80)
	ok = _dire("mes troupes traversent la fosse sans mal", ami.pv == ami.pv_max and s.case_de(ami).x >= 16 and b.tirs == 0) and ok
	var pris: Entite = passer.call(s, "melee", 1, 30, 45)
	ok = _dire("l'ennemi y tombe : %d %% de vie, figé" % (100 * pris.pv / pris.pv_max), pris.pv < pris.pv_max * 60 / 100 and s.case_de(pris).x == 13) and ok
	ok = _dire("rien ne se bâtit dessus", not s.peut_placer("hutte", 13, 30)) and ok
	# Chevaux de frise : une ligne complète arrête le cavalier, pas le fantassin
	s = terrain.call(3)
	var ligne: Array = range(48).map(func(y): return Vector2i(13, y))
	s.commander({"t": "pieger", "j": 0, "type": "obstacle", "cases": ligne})
	s.avancer()
	ok = _dire("limite respectée : %d" % s.nombre(0, "obstacle"), s.nombre(0, "obstacle") == 40) and ok
	for y in range(40, 48):
		s.eau[Vector2i(13, y)] = true
		s._solidifier(Vector2i(13, y), false)
	for x in s.pieges.values():
		x.fini = true
		Pieges.poser(s, x)
	var cheval: Entite = passer.call(s, "monte", 1, 30, 100)
	var pieton: Entite = passer.call(s, "melee", 1, 32, 100)
	var mien: Entite = passer.call(s, "monte", 0, 34, 100)
	ok = _dire("chevaux de frise : cavalier arrêté, fantassin et cavalier ami passés", s.case_de(cheval).x < 13 and s.case_de(pieton).x > 13 and s.case_de(mien).x > 13) and ok
	for x in s.unites[0]:
		x.pv = 0
	var horde: Array = range(5).map(func(i): return s._creer_unite("monte", 1, Vector2i(11, 36 + i)))
	for x in horde:
		x.pv_max *= 40
		x.pv = x.pv_max
	s._deplacer_groupe(1, horde.map(func(x): return x.id), Vector2i(17, 38) * 1000, Entite.ASSAUT)
	_tourner(s, 900)
	ok = _dire("à l'assaut, il s'ouvre un passage", s.nombre(0, "obstacle") < 40) and ok
	# La sauvegarde garde les pièges et leurs effets
	var copie := Simulation.charger(bytes_to_var(var_to_bytes(s.sauver())))
	_tourner(s, 100)
	_tourner(copie, 100)
	ok = _dire("pièges identiques après sauvegarde", s.empreinte() == copie.empreinte() and copie.pieges.size() == s.pieges.size()) and ok
	# Industriel : les mêmes deviennent des barbelés
	s = terrain.call(4)
	b = poser.call(s, "obstacle", [Vector2i(13, 30)])[0]
	var t := func(e: Simulation, type: String, y: int) -> int:
		var u := e._creer_unite(type, 1, Vector2i(12, y))
		e._deplacer_groupe(1, [u.id], Vector2i(15, y) * 1000 + Vector2i(500, 500), Entite.MARCHE)
		var k := 0
		while e.case_de(u).x < 14 and k < 200:
			_tourner(e, 1)
			k += 1
		return k
	s.joueurs[0]["evolution"] = 1
	s.joueurs[0]["voie_en_cours"] = "a"
	_tourner(s, 2)
	ok = _dire("frise devenue barbelés au changement d'âge", Pieges.version_de(s, b) == "barbele" and not s._grilles[Simulation.LOURDES + 1].is_point_solid(Vector2i(13, 30))) and ok
	var lent: int = t.call(s, "melee", 30)
	var libre: int = t.call(s, "melee", 27)
	ok = _dire("barbelés : %d tours au lieu de %d" % [lent, libre], lent > libre * 3 / 2) and ok
	passer.call(s, "monte", 1, 30, 60)
	ok = _dire("les lourds écrasent les barbelés", not s.pieges.has(Vector2i(13, 30))) and ok
	# Guerres mondiales : mines et hérissons
	s = terrain.call(6)
	poser.call(s, "piege", [Vector2i(13, 30), Vector2i(13, 32)])
	var char_: Entite = passer.call(s, "monte", 1, 30, 60)
	var soldat: Entite = passer.call(s, "melee", 1, 32, 60)
	ok = _dire("mine : char à %d %%, fantassin à %d %%, usage unique" % [100 * char_.pv / char_.pv_max, 100 * soldat.pv / soldat.pv_max], char_.pv < char_.pv_max * 35 / 100 and soldat.pv > soldat.pv_max * 60 / 100 and s.pieges.is_empty()) and ok
	b = poser.call(s, "obstacle", [Vector2i(13, 36)])[0]
	ok = _dire("hérisson : barre les chars adverses seulement", s._grilles[Simulation.LOURDES + 1].is_point_solid(Vector2i(13, 36)) and not s._grilles[Simulation.LOURDES].is_point_solid(Vector2i(13, 36)) and not s._grilles[1].is_point_solid(Vector2i(13, 36))) and ok
	# Repérage
	b = poser.call(s, "piege", [Vector2i(16, 40)])[0]
	var avant := Pieges.repere(s, 1, b)
	s._creer_unite("ballon", 1, Vector2i(14, 40))
	ok = _dire("un ballon repère la mine cachée", not avant and Pieges.repere(s, 1, b)) and ok
	# Chantier réel, par les villageois
	s = terrain.call(3)
	s.commander({"t": "pieger", "j": 0, "type": "piege", "cases": [Vector2i(13, 26), Vector2i(13, 27), Vector2i(13, 28)]})
	_tourner(s, 700)
	ok = _dire("les villageois creusent toute la ligne", s.nombre(0, "piege", true) == 3) and ok
	return ok

func _recoltes() -> bool:
	## Mines, derricks, plateformes, fonderies, commerce, butin, épaves, trésors, prospection : règles et rendements.
	var ok := true
	var partie := func(age: int, relief := "terres", mission := false) -> Simulation:
		var s := Simulation.nouvelle(44, camps(["europe", "russie"], [0, 0]), {"taille": 64, "age": age, "relief": relief, "tresors": not mission})
		for u in s.unites[-1] + s.unites[0]:
			u.pv = 0
		s._morts = true
		for i in 5:
			s._creer_unite("villageois", 0, s.case_libre_autour(s.batiments[0][0], Vector2i(32, 32)))
		s.avancer()
		return s
	var tours := func(s: Simulation, k: int) -> void:
		for i in k:
			s.avancer()
	var place := func(s: Simulation, type: String, c: Vector2i) -> Vector2i:
		for d in s.n:
			for x in range(-d, d + 1):
				for y in ([-d, d] if absi(x) != d else range(-d, d + 1)):
					if s.peut_placer(type, c.x + x, c.y + y, 0, 0):
						return c + Vector2i(x, y)
		return Vector2i(-1, -1)
	var batir := func(s: Simulation, type: String) -> Entite:
		s.joueurs[0]["stock"] = [5000, 5000, 5000, 5000, 5000, 5000]
		var p: Vector2i = place.call(s, type, s.departs[0])
		s.commander({"t": "construire", "j": 0, "type": type, "x": p.x, "y": p.y})
		s.avancer()
		for b in s.batiments[0]:
			if b.type == type:
				return b
		return null
	# Mine
	var s: Simulation = partie.call(1)
	ok = _dire("pas de mine en plein champ", not s.peut_placer("mine", s.departs[0].x + 4, s.departs[0].y - 4, 0, 0) or Economie.couverts(s, "mine", s.departs[0].x + 4, s.departs[0].y - 4).size() > 0) and ok
	var total := func() -> int:
		var t := 0
		for g in s.gisements:
			t += g.quantite if g.type == "rocher" else 0
		return t
	var avant: int = total.call()
	var mine: Entite = batir.call(s, "mine")
	ok = _dire("la mine avale le gisement sans rien perdre (%s)" % mine.espece, avant == total.call() + mine.quantite and mine.quantite > 0) and ok
	s.joueurs[0]["poids"] = [0, 0, 1, 0, 0, 0]
	tours.call(s, 600)
	ok = _dire("cinq mineurs au fond", mine.fini and s.abrites(mine) == 5 and Economie.mineurs(s, mine) == 5) and ok
	var a: int = s.joueurs[0]["stock"][2]
	tours.call(s, 300)
	var gain: int = (s.joueurs[0]["stock"][2] - a) * 2
	ok = _dire("la mine rend %d pierres par minute à cinq" % gain, gain > 200 and gain < 300) and ok
	var e := s.empreinte()
	var s2 := Simulation.charger(str_to_var(var_to_str(s.sauver())))
	tours.call(s, 50)
	tours.call(s2, 50)
	ok = _dire("une partie rechargée continue à l'identique", e != s.empreinte() and s.empreinte() == s2.empreinte()) and ok
	s.commander({"t": "arreter", "j": 0, "cible": mine.id})
	tours.call(s, 3)
	ok = _dire("mine fermée, mineurs dehors", s.abrites(mine) == 0 and s.unites[0].all(func(u): return u.abri == 0 and not s.grille.is_point_solid(s.case_de(u)))) and ok
	s.commander({"t": "arreter", "j": 0, "cible": mine.id})
	tours.call(s, 3)
	s.commander({"t": "recolter", "j": 0, "ids": s.unites[0].map(func(u): return u.id), "cible": mine.id})
	tours.call(s, 200)
	ok = _dire("ils redescendent sur ordre (%d)" % s.abrites(mine), s.abrites(mine) >= 4) and ok
	var ids: Array = s.unites[0].map(func(u): return u.id)
	s.commander({"t": "aller", "j": 0, "ids": ids.slice(0, 1), "x": s.departs[0].x * 1000 + 6500, "y": s.departs[0].y * 1000 + 6500})
	s.avancer()
	ok = _dire("un ordre fait remonter le mineur", s.ents[ids[0]].abri == 0) and ok
	var reste: int = mine.quantite
	mine.pv = 0
	s._morts = true
	s.avancer()
	var g := Economie.gisement_en(s, Vector2i(mine.cx, mine.cy))
	ok = _dire("mine détruite : le gisement reste, les mineurs aussi", g != null and absi(g.quantite - reste) < 2000 and s.unites[0].size() == 5 and s.unites[0].all(func(u): return u.abri == 0)) and ok
	# Épuisement
	s = partie.call(1)
	s.joueurs[0]["poids"] = [0, 0, 1, 0, 0, 0]
	mine = batir.call(s, "mine")
	tours.call(s, 400)
	for x in s.gisements:
		if x.type == mine.espece and s.distance(x, mine) <= Economie.GALERIE:
			x.quantite = 1000
	mine.quantite = 1000
	tours.call(s, 60)
	ok = _dire("mine épuisée : démontée, plus personne dedans", not s.ents.has(mine.id) and s.unites[0].all(func(u): return u.abri == 0)) and ok
	# Améliorations des mines
	s = partie.call(5)
	s.joueurs[0]["poids"] = [0, 0, 1, 0, 0, 0]
	mine = batir.call(s, "mine")
	tours.call(s, 400)
	s._creer_unite("villageois", 0, s.case_libre_autour(mine, s.departs[0]))
	s._creer_unite("villageois", 0, s.case_libre_autour(mine, s.departs[0]))
	s.commander({"t": "rechercher", "j": 0, "tech": "etais", "batiment": mine.id})
	s.avancer()
	ok = _dire("les étais s'étudient dans la mine", mine.etudes == ["etais"]) and ok
	tours.call(s, 1000)
	s.commander({"t": "recolter", "j": 0, "ids": s.unites[0].map(func(u): return u.id), "cible": mine.id})
	tours.call(s, 200)
	ok = _dire("étais : %d mineurs au fond" % s.abrites(mine), s.abrites(mine) == 7) and ok
	var seul: Array = s.unites[0].map(func(u): return u.id)
	s.joueurs[0]["techs"].append_array(["foreuse", "tri_minerai"])
	s._recalculer(0)
	s.joueurs[0]["poids"] = [0, 1, 0, 0, 0, 0]
	s.commander({"t": "aller", "j": 0, "ids": seul, "x": s.departs[0].x * 1000 + 6500, "y": s.departs[0].y * 1000 + 6500})
	tours.call(s, 5)
	mine.quantite = 400000
	var quoi := Economie.metier(mine)
	var av: Array = s.joueurs[0]["stock"].duplicate()
	tours.call(s, 600)
	var fore: int = s.joueurs[0]["stock"][quoi] - av[quoi]
	ok = _dire("foreuse : %d en une minute sans mineur, %d or trié" % [fore, s.joueurs[0]["stock"][4] - av[4]], s.abrites(mine) == 0 and fore > 40 and fore < 100 and s.joueurs[0]["stock"][4] - av[4] >= fore / 10 - 1) and ok
	s.commander({"t": "arreter", "j": 0, "cible": mine.id})
	tours.call(s, 2)
	fore = s.joueurs[0]["stock"][quoi]
	tours.call(s, 100)
	ok = _dire("mine fermée : la foreuse s'arrête", s.joueurs[0]["stock"][quoi] == fore) and ok
	s.commander({"t": "arreter", "j": 0, "cible": mine.id})
	for x in s.gisements:
		if x.type == mine.espece:
			x.quantite = 0
	var loin := Economie._pres_de(s, Vector2i(mine.cx, mine.cy), 5, 6)
	Economie._poser(s, mine.espece, loin, 50)
	mine.quantite = 0
	s.commander({"t": "rechercher", "j": 0, "tech": "galeries", "batiment": mine.id})
	av = s.joueurs[0]["stock"].duplicate()
	tours.call(s, 3)
	ok = _dire("sans galeries profondes : mine démontée, recherche remboursée", not s.ents.has(mine.id) and s.joueurs[0]["stock"][3] >= av[3]) and ok
	mine = s._creer_batiment("mine", 0, mine.cx, mine.cy, true)
	mine.espece = "rocher" if quoi == 2 else ("minerai" if quoi == 3 else "filon")
	s.joueurs[0]["techs"].append("galeries")
	s._recalculer(0)
	tours.call(s, 3)
	ok = _dire("galeries profondes : elle gagne le gisement voisin", s.ents.has(mine.id) and mine.quantite > 40000) and ok
	# Pétrole et métal sans bras
	s = partie.call(6, "lac")
	ok = _dire("pas de plateforme sans port", (place.call(s, "plateforme", s.departs[0]) as Vector2i).x < 0) and ok
	var pp: Vector2i = place.call(s, "port", s.departs[0])
	s._creer_batiment("port", 0, pp.x, pp.y, true)
	s.joueurs[0]["poids"] = [0, 1, 0, 0, 0, 0]
	for x in [["derrick", 5, 35, 60], ["plateforme", 5, 80, 125], ["fonderie", 3, 65, 85]]:
		var b: Entite = batir.call(s, x[0])
		tours.call(s, 900)
		var stock: Array = s.joueurs[0]["stock"].duplicate()
		for autre in s.batiments[0]:
			if autre != b and autre.type in ["derrick", "plateforme"]:
				autre.pv = 0
				s._morts = true
		s.avancer()
		stock = s.joueurs[0]["stock"].duplicate()
		tours.call(s, 600)
		var r: int = s.joueurs[0]["stock"][x[1]] - stock[x[1]]
		ok = _dire("%s : %d par minute" % [x[0], r], b.fini and r >= x[2] and r <= x[3]) and ok
	var four: Entite = s.batiments[0].filter(func(b): return b.type == "fonderie")[0]
	s.joueurs[0]["poids"] = [1, 0, 0, 0, 0, 0]
	for u in s.unites[0]:
		u.pv = 0
	s._morts = true
	s.joueurs[0]["stock"] = [0, 130, 130, 0, 0, 0]
	tours.call(s, 600)
	ok = _dire("la fonderie garde sa réserve", four.fini and s.joueurs[0]["stock"][1] >= Economie.RESERVE and s.joueurs[0]["stock"][3] > 0) and ok
	# Commerce
	var or_ := []
	for d in [5, 14, 30]:
		s = partie.call(2)
		var m1: Vector2i = place.call(s, "marche", s.departs[0] + Vector2i(4, 4))
		s._creer_batiment("marche", 0, m1.x, m1.y, true)
		var m2: Vector2i = place.call(s, "marche", m1 + (Vector2i(40, -10) if m1.x < 32 else Vector2i(-40, -10)) * d / 40)
		s._creer_batiment("marche", 0, m2.x, m2.y, true)
		var u := s._creer_unite("charrette", 0, s.case_libre_autour(s.batiments[0][-1], m1))
		tours.call(s, 300)
		s.evenements.clear()
		tours.call(s, 1800)
		var n := 0
		for ev in s.evenements:
			if ev["t"] == "commerce":
				n += ev["n"]
		or_.append(n / 3)
		if d == 30:
			s._recalculer(0)
	ok = _dire("charrette : %d, %d puis %d or par minute selon la distance" % or_, or_[0] == 0 and or_[1] > 20 and or_[2] > or_[1] and or_[2] < 95) and ok
	s = partie.call(4)
	s.joueurs[0]["stock"] = [9000, 9000, 9000, 9000, 9000, 9000]
	var mm: Vector2i = place.call(s, "marche", s.departs[0] + Vector2i(4, 4))
	s._creer_batiment("marche", 0, mm.x, mm.y, true)
	for i in 12:
		s.commander({"t": "former", "j": 0, "type": "charrette"})
	s.avancer()
	ok = _dire("pas plus de six charrettes", s.commandes_de(0, "charrette") == s.limite(0, "charrette")) and ok
	# Butin
	for tech in [[], ["butin"]]:
		s = partie.call(3)
		s.joueurs[1]["civ"] = "europe"  # les ruines russes ne laissent rien
		s.joueurs[0]["techs"] = tech
		s._recalculer(0)
		var h: Vector2i = place.call(s, "camp", s.departs[1] + Vector2i(5, 5))
		var b := s._creer_batiment("camp", 1, h.x, h.y, true)
		var soldat := s._creer_unite("melee", 0, s.case_libre_autour(b, h))
		b.pv = 1
		var bois: int = s.joueurs[0]["stock"][1]
		s._frapper(soldat, b, s.carac(soldat))
		ok = _dire("butin %s : +%d bois" % ["avec l'amélioration" if tech else "sans amélioration", s.joueurs[0]["stock"][1] - bois], s.joueurs[0]["stock"][1] - bois == (s.cout(1, "camp")["bois"] * 30 / 100 if tech else 0)) and ok
	s.joueurs[1]["civ"] = "russie"
	var russe := s._creer_batiment("depot", 1, s.departs[1].x + 5, s.departs[1].y - 4, true)
	var avant_r: int = s.joueurs[0]["stock"][1]
	Economie.piller(s, 0, russe)
	ok = _dire("aucun butin sur les bâtiments russes", s.joueurs[0]["stock"][1] == avant_r) and ok
	# Épaves
	s = partie.call(6)
	var lieu: Vector2i = place.call(s, "camp", Vector2i(32, 32))
	var char_ := s._creer_unite("monte", 1, lieu)
	var fantassin := s._creer_unite("melee", 1, lieu + Vector2i(2, 2))
	char_.pv = 0
	fantassin.pv = 0
	s._morts = true
	s.avancer()
	var ep: Array = s.gisements.filter(func(x): return x.type == "epave")
	ok = _dire("un char laisse une épave, pas un fantassin", ep.size() == 1 and ep[0].quantite >= 10000) and ok
	if ep.size() == 1:
		tours.call(s, Simulation.FRAICHEUR + Simulation.POURRITURE + 100)
		ok = _dire("l'épave rouille et disparaît", not s.ents.has(ep[0].id) and not s.grille.is_point_solid(Vector2i(ep[0].cx, ep[0].cy))) and ok
	# Débris de bois
	s = partie.call(3)
	lieu = place.call(s, "camp", Vector2i(32, 32))
	for x in [["siege", 0], ["tir", 3]]:
		s._creer_unite(x[0], 1, lieu + Vector2i(x[1], 0)).pv = 0
	s._morts = true
	s.avancer()
	var db: Array = s.gisements.filter(func(x): return x.type == "debris")
	ok = _dire("un trébuchet laisse %d de bois, pas un archer" % (db[0].quantite / 1000 if db else 0), db.size() == 1 and db[0].quantite >= 40000) and ok
	if db.size() == 1:
		var vi: Entite = s.unites[0][0]
		var v0 := s.case_libre_autour(db[0], lieu)
		vi.x = v0.x * 1000 + 500
		vi.y = v0.y * 1000 + 500
		s.commander({"t": "recolter", "j": 0, "ids": [vi.id], "cible": db[0].id})
		tours.call(s, 60)
		ok = _dire("un villageois y prend du bois", vi.charge_type == 1 and vi.charge > 3000) and ok
	s = partie.call(3, "lac")
	pp = place.call(s, "port", s.departs[0])
	s._creer_batiment("port", 0, pp.x, pp.y, true)
	var large := Vector2i(-1, -1)
	for p in s.mers:
		if Economie._degage(s, p, s._mer) and absi(p.x - pp.x) + absi(p.y - pp.y) < 11:
			large = p
	s._creer_unite("navire", 1, large).pv = 0
	s._morts = true
	s.avancer()
	var fl: Array = s.gisements.filter(func(x): return x.type == "flottant")
	ok = _dire("un navire laisse du bois flottant, sans barrer la mer", fl.size() == 1 and not s._mer.is_point_solid(Vector2i(fl[0].cx, fl[0].cy))) and ok
	s2 = Simulation.charger(str_to_var(var_to_str(s.sauver())))
	ok = _dire("même mer après sauvegarde", not s2._mer.is_point_solid(large)) and ok
	var pe := s._creer_unite("peche", 0, large + Vector2i(1, 0))
	for u in s.unites[0]:
		if u != pe:
			u.pv = 0
	s._morts = true
	a = s.joueurs[0]["stock"][1]
	tours.call(s, 900)
	ok = _dire("le bateau de pêche rapporte %d de bois au port, puis repêche" % (s.joueurs[0]["stock"][1] - a), s.joueurs[0]["stock"][1] - a >= 25 and s.gisements.all(func(x): return x.type != "flottant") and pe.charge_type == 0) and ok
	# Carte : trésors, gisements riches, nappes
	for relief in ["terres", "lac", "iles"]:
		s = Simulation.nouvelle(7, camps(["europe", "russie"], [0, 0]), {"taille": 64, "relief": relief, "age": 3})
		var nb := {}
		for x in s.gisements:
			for k in [x.type, x.espece]:
				nb[k] = nb.get(k, 0) + 1
		ok = _dire("%s : %d gisements riches, %d trésors, %d nappes au large" % [relief, nb.get("riche", 0), nb.get("coffre", 0), nb.get("nappe", 0)], nb.get("riche", 0) == 4 and nb.get("coffre", 0) >= 3 and (nb.get("nappe", 0) > 0) == s.port_possible()) and ok
	var tr: Entite = s.gisements.filter(func(x): return x.type == "coffre")[0]
	var stock_: Array = s.joueurs[0]["stock"].duplicate()
	s._creer_unite("melee", 0, Vector2i(tr.cx + 1, tr.cy))
	tours.call(s, 11)
	var res := 2 if tr.espece == "ruines" else 4
	ok = _dire("un guerrier ramasse le trésor", not s.ents.has(tr.id) and s.joueurs[0]["stock"][res] - stock_[res] >= Economie.TRESOR) and ok
	# Portage et prospection
	s = partie.call(5)
	s.joueurs[0]["techs"] = ["brouettes", "wagonnets"]
	s._recalculer(0)
	ok = _dire("brouettes et wagonnets : +16 de pierre, rien de plus en bois", s.stats[0]["portage"][2] == 16 and s.stats[0]["portage"][1] == 0) and ok
	avant = s.gisements.size()
	Economie.prospecter(s, 0)
	ok = _dire("la prospection découvre %d gisements" % (s.gisements.size() - avant), s.gisements.size() - avant >= 5) and ok
	return ok

func _etoiles() -> bool:
	## Les âges d'après la fusée, la Porte galactique, la dernière mission et la file d'attente.
	var ok := true
	var riche := func(s: Simulation) -> void:
		for j in s.joueurs.size():
			s.joueurs[j]["stock"] = [60000, 60000, 60000, 60000, 60000, 60000]
	var poser := func(s: Simulation, type: String) -> Entite:
		for d in range(4, 24):
			for x in range(-d, d + 1):
				for y in ([-d, d] if absi(x) != d else range(-d, d + 1)):
					var p: Vector2i = s.departs[0] + Vector2i(x, y)
					if s.peut_placer(type, p.x, p.y, 1, 0):
						return s._creer_batiment(type, 0, p.x, p.y, true)
		return null
	for ouvert in [false, true]:
		var s := Simulation.nouvelle(12, camps(["europe", "inde"], [0, 0]), {"taille": 64, "age": 9, "apres": ouvert})
		riche.call(s)
		s.commander({"t": "evoluer", "j": 0, "voie": "a"})
		s.avancer()
		ok = _dire("%s : pas d'âge au-delà avant le décollage" % ("campagne finie" if ouvert else "campagne en cours"), s.joueurs[0]["evolution"] == 0 and s.age_max(0) == 9) and ok
		var f: Entite = poser.call(s, "fusee")
		for i in 910:
			s.avancer()
		if not ouvert:
			ok = _dire("la fusée fait gagner tant que la campagne n'est pas finie", s.gagnant == 0) and ok
			continue
		ok = _dire("la fusée s'envole et la partie continue", s.gagnant == -2 and s.joueurs[0]["envol"] and not s.ents.has(f.id) and s.age_max(0) == 14 and s.age_max(1) == 9 and not s.debloque(0, "fusee")) and ok
		s = Simulation.charger(bytes_to_var(var_to_bytes(s.sauver())))
		ok = _dire("les étoiles restent ouvertes après sauvegarde", s.apres and s.age_max(0) == 14) and ok
		for a in range(10, 15):
			riche.call(s)
			s.commander({"t": "evoluer", "j": 0, "voie": "a" if a % 2 else "b"})
			for i in int(Donnees.ages[a]["temps"]) + 2:
				s.avancer()
			ok = _dire("âge atteint : " + Donnees.ages[a]["nom"], s.joueurs[0]["age"] == a) and ok
		var avant: Array = s.joueurs[0]["stock"].duplicate()
		for t in ["station", "terraformeur"]:
			poser.call(s, t)
		s.unites[0].map(func(u): u.metier = -1)
		for i in 600:
			s.avancer()
		ok = _dire("ascenseur orbital : +%d métal en une minute" % (s.joueurs[0]["stock"][3] - avant[3]), s.joueurs[0]["stock"][3] - avant[3] >= 90) and ok
		for x in [["atelier", "titan", 3], ["aerodrome", "vaisseau", 2]]:
			poser.call(s, x[0])
			riche.call(s)
			for i in 6:
				s.commander({"t": "former", "j": 0, "type": x[1]})
			s.avancer()
			ok = _dire("%s : %d au plus" % [s.stats[0][x[1]]["nom"], x[2]], s.commandes_de(0, x[1]) == x[2]) and ok
		poser.call(s, "portail")
		for i in 910:
			s.avancer()
		ok = _dire("la Porte galactique fait gagner", s.gagnant == 0) and ok
	# Duel : un titan contre des marcheurs au même prix
	var g := Simulation.nouvelle(3, camps(["europe", "europe"], [0, 0]), {"taille": 48, "age": 12, "tresors": false})
	var prix := 0
	for k in ["titan", "monte"]:
		for v in g.cout(0, k).values():
			prix += v if k == "titan" else 0
	var par := 0
	for v in g.cout(0, "monte").values():
		par += v
	var c := g.case_libre_autour(g.batiments[0][0], Vector2i(24, 24))
	var ti := g._creer_unite("titan", 0, c)
	var m := []
	for i in prix / par:
		m.append(g._creer_unite("monte", 1, c + Vector2i(5, i - 1)))
	g.commander({"t": "attaquer", "j": 0, "ids": [ti.id], "cible": m[0].id})
	g.commander({"t": "attaquer", "j": 1, "ids": m.map(func(u): return u.id), "cible": ti.id})
	for i in 900:
		g.avancer()
	print("       duel : titan %d %% de vie, marcheurs restants %d sur %d" % [maxi(0, ti.pv) * 100 / ti.pv_max, m.filter(func(u): return u.pv > 0).size(), m.size()])
	# File d'attente
	var s := Simulation.nouvelle(12, camps(["europe", "inde"], [0, 0]), {"taille": 48, "age": 1})
	s.joueurs[0]["stock"] = [10, 5, 0, 0, 0, 0]
	s.commander({"t": "former", "j": 0, "type": "villageois", "attendre": true})
	s.avancer()
	var ev: Array = s.evenements.filter(func(e): return e["t"] == "attente")
	ok = _dire("sans ressources : on annonce ce qui manque et la mise en attente", ev.size() == 1 and ev[0]["manque"].get("nourriture", 0) == s.cout(0, "villageois")["nourriture"] - 10 and ev[0]["rang"] == 1) and ok
	# Dernière mission : le compte à rebours attend l'équipage
	var id: int = Donnees.campagne["missions"].size() - 1
	var o := Mission.options(id, "europe", 0)
	s = Simulation.nouvelle(97, o[0], o[1])
	riche.call(s)
	var fu: Entite = poser.call(s, "fusee")
	for i in 60:
		s.avancer()
	ok = _dire("mission finale : réservoirs et fusée prêts, mais personne à bord", s.mission["faits"][0] and s.mission["faits"][1] and s.joueurs[0]["compte"] == 0 and s.gagnant == -2) and ok
	s.commander({"t": "abriter", "j": 0, "ids": s.unites[0].filter(func(u): return u.type == "villageois").slice(0, 4).map(func(u): return u.id), "cible": fu.id})
	for i in 400:
		s.avancer()
	ok = _dire("équipage à bord (%d), compte à rebours lancé" % s.abrites(fu), s.mission["faits"][2] and s.joueurs[0]["compte"] > 0) and ok
	fu.pv_max = 900000000
	fu.pv = fu.pv_max
	while s.gagnant == -2 and s.tour < 2500:
		s.avancer()
	ok = _dire("décollage : campagne gagnée", s.gagnant == 0) and ok
	return ok
