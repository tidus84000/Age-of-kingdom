extends SceneTree
## Mesure la course galactique : godot --headless -s tests/galaxie.gd [-- parties]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if not a.is_empty() and a[0] == "voyages":
		var n := _voyages()
		print("OK" if n == 0 else "ÉCHEC : %d" % n)
		quit(1 if n else 0)
		return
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
	# Pouvoirs : chacun fait ce qu'il dit, et rien avant son âge
	var gp := Galaxie.nouvelle(3, [{"civ": "inde", "niveau": 0}, {"civ": "chine", "niveau": 0}], 0)
	gp._pouvoir(0, 1, 0)
	var bon: bool = not gp.mondes[0].get("terraforme", false)
	gp.empires[0]["ere"] = 4
	var av: Array = [gp.mondes[0]["troupes"], gp.mondes[0]["taille"], gp.defense(0), gp.mondes[1]["troupes"]]
	for k in 3:
		gp._pouvoir(0, k, 0)
	gp._pouvoir(0, 3, 1)
	gp.commander({"j": 0, "t": "envoyer", "de": [0], "vers": 5, "part": 50})
	gp.avancer()
	gp.commander({"j": 0, "t": "pouvoir", "k": 4})
	gp.avancer()
	bon = bon and av[0] == 20000 and gp.mondes[0]["taille"] == av[1] + 1 and gp.defense(0) == av[2] * 2 and gp.mondes[1]["troupes"] < av[3] * 7 / 10 and gp.flottes.is_empty() and gp.empires[0]["recharges"].all(func(q): return q > 0)
	print("pouvoirs : ", "OK" if bon else "ÉCHEC")
	erreurs += int(not bon)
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
	erreurs += _voyages()
	print("OK" if erreurs == 0 else "ÉCHEC : %d" % erreurs)
	quit(1 if erreurs else 0)

func _dire(nom: String, ok: bool) -> int:
	print("OK     " if ok else "ÉCHEC  ", nom)
	return 0 if ok else 1

func _nue() -> Galaxie:
	## Deux empires sans rivalité, une carte vide de surprises.
	var g := Galaxie.nouvelle(9, [{"civ": "inde", "niveau": 0}, {"civ": "chine", "niveau": 0}], 0)
	g.courants.clear()
	g.zones.clear()
	g.soleil_t = 0
	return g

func _voyages() -> int:
	var e := 0
	# Mise en place, sur trente galaxies
	var bon := true
	for k in 30:
		var g := Galaxie.nouvelle(700 + k, [{"civ": "inde", "niveau": 0}, {"civ": "chine", "niveau": 0}, {"civ": "japon", "niveau": 0}], k % 3)
		var pages := g.mondes.filter(func(m): return m.has("page")).map(func(m): return m["page"])
		var anciens: int = g.mondes.filter(func(m): return Voyage.ancien(m)).size()
		var trous := g.zones.filter(func(z): return z["t"] == "trou")
		pages.sort()
		bon = bon and pages == [0, 1, 2, 3, 4] and anciens == clampi(g.mondes.size() / 7, 2, 4) and g.courants.size() == anciens and range(3).all(func(j): return not Voyage.ancien(g.mondes[j]))
		bon = bon and trous.all(func(z): return g.mondes.all(func(m): return Vector2i(m["x"] - z["x"], m["y"] - z["y"]).length() > z["r"]))
	e += _dire("mise en place : cinq pages, des peuples anciens, des courants, aucun monde dans un trou noir", bon)
	# Trajets
	var g := _nue()
	var a := 0
	var b: int = range(2, g.mondes.size()).filter(func(i): return not Voyage.ancien(g.mondes[i])).reduce(func(x, y): return x if g.distance(0, x) > g.distance(0, y) else y)
	g.empires[0]["ere"] = 4
	g.mondes[b]["troupes"] = 1000
	g.mondes[a]["troupes"] = 60000
	var droite := Voyage.route(g, a, b)
	var libre := Voyage.duree(g, 0, droite)
	var ma := Vector2i(g.mondes[a]["x"], g.mondes[a]["y"])
	var mb := Vector2i(g.mondes[b]["x"], g.mondes[b]["y"])
	var mi := (ma + mb) / 2
	g.courants.append({"x": ma.x * 100, "y": ma.y * 100, "x2": mb.x * 100, "y2": mb.y * 100, "dx": 0, "dy": 0, "reste": 9999, "age": 0})
	var porte := Voyage.duree(g, 0, droite)
	g.mondes[b]["j"] = 0
	var contre := Voyage.duree(g, 0, Voyage.route(g, b, a))
	g.mondes[b]["j"] = -1
	e += _dire("courant : %d tours au lieu de %d, et rien à contresens (%d)" % [porte, libre, contre], porte <= libre * 6 / 10 and contre == libre)
	g.courants.clear()
	g.zones = [{"t": "asteroides", "x": mi.x, "y": mi.y, "r": 90}]
	e += _dire("astéroïdes : plus lent (%d)" % Voyage.duree(g, 0, droite), Voyage.duree(g, 0, droite) > libre)
	g.zones = [{"t": "trou", "x": mi.x, "y": mi.y, "r": 85}]
	var evite := Voyage.route(g, a, b)
	var dedans := Voyage.route(g, a, b, [mi.x, mi.y - 45])
	var frole := range(0, Voyage.longueur(evite), 5).all(func(q): var p := Voyage.ou(evite, q); return Voyage.zone_en(g, p[0], p[1]).is_empty())
	e += _dire("trou noir : évité sans tracé, franchi si on le veut (%d tours contre %d)" % [Voyage.duree(g, 0, dedans), Voyage.duree(g, 0, evite)], evite.size() == 6 and frole and Voyage.duree(g, 0, dedans) < Voyage.duree(g, 0, evite))
	var restes := []
	for y in [60, 45, 0]:
		var h := Galaxie.charger(g.sauver())
		h.commander({"j": 0, "t": "envoyer", "de": [a], "vers": b, "part": 100, "bord": 0, "route": [mi.x, mi.y - y]})
		h.avancer()
		var f: Dictionary = h.flottes[0]
		f["signe"] = 0
		while h.flottes.has(f):
			h.avancer()
		restes.append(f["n"])
	e += _dire("trou noir : plus on passe près, plus on perd (60 partis, %s arrivés)" % str(restes), restes[0] > restes[1] and restes[1] > restes[2] and restes[0] >= 48 and restes[2] <= 40)
	g.zones = [{"t": "nebuleuse", "x": mi.x, "y": mi.y, "r": 125}]
	g.commander({"j": 0, "t": "envoyer", "de": [a], "vers": b, "part": 50, "bord": 1})
	var vue := [false, false]
	g.avancer()
	g.flottes[0]["signe"] = 0
	var fl: Dictionary = g.flottes[0]
	while g.flottes.has(fl):
		vue[int(Voyage.cachee(g, fl))] = true
		g.avancer()
	e += _dire("nébuleuse : la flotte y disparaît, puis reparaît", vue == [true, true])
	e += _dire("vie à bord : entraînée en route (+%d %%)" % fl.get("elan", 0), fl.get("elan", 0) > 0 and fl["elan"] <= 30)
	# Une route folle est refusée
	e += _dire("route : un détour démesuré redevient une ligne droite", Voyage.route(_nue(), 0, 2, [0, 0, 1500, 500, 0, 500, 1500, 0]).size() <= 6)
	# Vie à bord : étudier et réparer
	var gains := []
	for quoi in 3:
		var h := _nue()
		h.empires[0]["priorite"] = 2
		h.mondes[0]["troupes"] = 60000
		h.empires[0]["ere"] = 4
		h.commander({"j": 0, "t": "envoyer", "de": [0], "vers": b, "part": 100, "bord": quoi})
		h.avancer()
		h.flottes[0]["signe"] = 0
		var f: Dictionary = h.flottes[0]
		while h.flottes.has(f):
			h.avancer()
		gains.append([h.empires[0]["science"] / 1000, f["n"], f.get("elan", 0)])
	e += _dire("vie à bord : étudier, s'entraîner, réparer %s" % str(gains), gains[0][0] > gains[1][0] and gains[1][2] > 0 and gains[2][1] > 60 and gains[2][1] <= 75)
	# Rencontres : toutes se jouent, aucune ne casse la flotte
	bon = true
	var pages_ := 0
	for k in Donnees.voyage["rencontres"].size():
		for c in 3:
			for s in 6:
				var h := _nue()
				h.rng.seed = s
				h.au_sol = 0
				h.flottes.append({"id": 5, "j": 0, "de": 0, "vers": b, "n": 3 + 8 * s, "fait": 100000, "total": 300000, "signe": 0})
				h.rencontre = {"flotte": 5, "k": k}
				var tour0 := h.tour
				h.avancer()
				bon = bon and h.tour == tour0  # le temps attend la réponse
				var r := h.choisir(c)
				bon = bon and r["dit"] != "" and h.flottes[0]["n"] >= 1 and h.flottes[0]["fait"] >= 0 and h.flottes[0]["fait"] <= h.flottes[0]["total"] and h.rencontre.is_empty()
				pages_ += h.empires[0]["pages"].size()
	e += _dire("rencontres : %d, trois réponses chacune, %d pages trouvées en route" % [Donnees.voyage["rencontres"].size(), pages_], bon and pages_ > 0)
	# Peuples anciens
	g = _nue()
	var an: int = range(g.mondes.size()).filter(func(i): return Voyage.ancien(g.mondes[i]))[0]
	g.empires[0]["ere"] = 4
	g.empires[0]["science"] = 5000000
	g.mondes[0]["troupes"] = 60000
	Voyage.troquer(g, 0, an)
	Voyage.troquer(g, 0, an)
	bon = g.mondes[an]["estime"][0] == Voyage.TROC
	Voyage.repondre(g, 0, an, true)
	Voyage.repondre(g, 0, an, true)
	bon = bon and g.mondes[an]["estime"][0] == Voyage.TROC + Voyage.ENIGME
	g.commander({"j": 0, "t": "envoyer", "de": [0], "vers": an, "part": 100, "bord": 0})
	g.avancer()
	g.flottes[0]["signe"] = 0
	while not g.flottes.is_empty():
		g.avancer()
	bon = bon and g.mondes[an]["estime"][0] == Voyage.TROC + Voyage.ENIGME + 40 and g.mondes[an]["j"] == -1
	Voyage.estimer(g, 0, an, 60)
	bon = bon and g.mondes[an]["j"] == 0 and not g.cible_valable(1, 3, an)
	g.empires[1]["ere"] = 4
	g.commander({"j": 1, "t": "envoyer", "de": [1], "vers": an, "part": 100, "bord": 0})
	g.avancer()
	e += _dire("peuple ancien : échange, énigme, aide, amitié, et personne ne peut l'attaquer", bon and g.flottes.is_empty())
	# Pages et Phare
	bon = Voyage.motif_phare(g, 0) != ""
	for p in 5:
		Voyage.page(g, 0, p)
		Voyage.page(g, 0, p)
	bon = bon and g.empires[0]["pages"].size() == 5 and Voyage.motif_phare(g, 0) == "" and Voyage.motif_phare(g, 1) != ""
	g.commander({"j": 0, "t": "phare"})
	for i in Voyage.PHARE_DUREE + 3:
		g.avancer()
	e += _dire("Phare : cinq pages et un ami, puis la victoire sans bataille", bon and g.gagnant == 0)
	# Soleil mourant
	g = _nue()
	g.empires[0]["ere"] = 4
	g.mondes[0]["troupes"] = 40000
	g.soleil_t = 1
	g.avancer()
	var so: int = g.soleil["monde"]
	bon = g.mondes[so]["j"] == -1 and not Voyage.ancien(g.mondes[so]) and not Voyage.attaquable(g.mondes[so], 0)
	g.commander({"j": 0, "t": "envoyer", "de": [0], "vers": so, "part": 50, "bord": 0})
	var avant := g._produire(0)
	for i in 700:
		g.avancer()
		for f in g.flottes:
			f["signe"] = 0
	bon = bon and g.soleil.is_empty() and g.mondes[so].has("mort") and g.mondes[0].get("accueil", 0) == 40 and g._produire(0)[1] > avant[1]
	bon = bon and range(g.mondes.size()).filter(func(i): return Voyage.ancien(g.mondes[i])).all(func(i): return g.mondes[i]["estime"][0] > 0 and g.mondes[i]["estime"][1] == 0)
	var sc: int = g.empires[0]["science"]
	g.empires[0]["priorite"] = 2
	g.mondes[0]["troupes"] = 40000
	g.commander({"j": 0, "t": "envoyer", "de": [0], "vers": so, "part": 50, "bord": 2})
	for i in 200:
		g.avancer()
		for f in g.flottes:
			f["signe"] = 0
	bon = bon and not g.mondes[so]["riche"] and g.empires[0]["science"] > sc + 200000 and g.flottes.is_empty()
	e += _dire("soleil mourant : évacué, réfugiés accueillis, explosion, puis étude des restes", bon)
	# Une course commencée avant tout cela
	var v: Dictionary = bytes_to_var(_nue().sauver())
	v["v"] = 2
	for k in ["courants", "rencontre", "phare", "zones", "soleil", "soleil_t"]:
		v.erase(k)
	for m in v["mondes"]:
		for k in ["ancien", "enigme", "estime", "tente", "attente", "page"]:
			m.erase(k)
		if m["nature"] == "ancien":
			m["nature"] = "ordinaire"
	for x in v["empires"]:
		x.erase("pages")
	v["flottes"] = [{"id": 1, "j": 0, "de": 0, "vers": 2, "n": 9, "fait": 0, "total": 200000}]
	var vieux := Galaxie.charger(var_to_bytes(v))
	for i in 300:
		vieux.avancer()
	e += _dire("course d'avant la 0.28 : elle continue", vieux.tour == 300 and vieux.flottes.is_empty())
	return e
