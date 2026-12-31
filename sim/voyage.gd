class_name Voyage
extends RefCounted
## Ce qui se passe entre les mondes de la course galactique, sans tirer un coup de feu : courants stellaires, vie à bord,
## rencontres, peuples anciens, pages perdues et Phare. Que des entiers, et le hasard de la galaxie.

enum { ETUDIER, ENTRAINER, REPARER }

const LARGEUR_COURANT := 75  # de part et d'autre de l'axe
const DUREE_COURANT := 75  # secondes de course courte
const FIN_COURANT := 15  # il s'estompe
const PAGES := 5
const PHARE_COUT := 700
const PHARE_DUREE := 80 * Galaxie.PAR_S
const ESTIME_OK := 100
const TROC := 14  # estime gagnée par un échange
const ENIGME := 30
const PAUSE_TROC := 22
const DETOUR := 3  # une route tracée ne dépasse pas trois fois la ligne droite
const POINTS := 8
const FOYER_TROU := 28  # au plus près du trou noir, la flotte se brise
const REFUGIES := 60
const AGONIE := 45  # secondes de course courte avant qu'un soleil n'explose
const SOUFFLE := 120

static func _s(g: Galaxie, secondes: int) -> int:
	return secondes * Galaxie.PAR_S * 100 / g.rythme

# ---------------------------------------------------------------- mise en place

static func peupler(g: Galaxie, joueurs: int) -> void:
	## Des mondes neutres deviennent ceux des peuples anciens, d'autres cachent une page.
	var loin := range(joueurs, g.mondes.size()).filter(func(i): return range(joueurs).all(func(j): return g.distance(i, j) > 240))
	if loin.size() < 4:
		loin = range(joueurs, g.mondes.size())
	var qui := range(Donnees.voyage["peuples"].size())
	var questions := range(Donnees.voyage["enigmes"].size())
	for k in clampi(g.mondes.size() / 7, 2, 4):
		if loin.is_empty():
			break
		var i: int = loin.pop_at(g.rng.randi_range(0, loin.size() - 1))
		var m: Dictionary = g.mondes[i]
		m["nature"] = "ancien"
		m["ancien"] = qui.pop_at(g.rng.randi_range(0, qui.size() - 1))
		m["enigme"] = questions.pop_at(g.rng.randi_range(0, questions.size() - 1))
		m["estime"] = []
		m["tente"] = []
		m["attente"] = []
		for j in joueurs:
			m["estime"].append(0)
			m["tente"].append(false)
			m["attente"].append(0)
		m["troupes"] = 20000
	var caches := range(joueurs, g.mondes.size())
	for p in PAGES:
		if not caches.is_empty():
			g.mondes[caches.pop_at(g.rng.randi_range(0, caches.size() - 1))]["page"] = p
	for e in g.empires:
		e["pages"] = []
	zoner(g)
	g.soleil_t = _s(g, g.rng.randi_range(60, 100))
	for k in clampi(g.mondes.size() / 7, 2, 4):
		courant(g, g.rng.randi_range(20, DUREE_COURANT))

static func ancien(m: Dictionary) -> bool:
	return m.has("ancien")

static func attaquable(m: Dictionary, j: int) -> bool:
	return not ancien(m) and m["j"] != j and not m.has("soleil") and not m.has("mort")

# ---------------------------------------------------------------- courants

static func courant(g: Galaxie, secondes := DUREE_COURANT) -> void:
	var a := Vector2i(g.rng.randi_range(60, Galaxie.LARGEUR - 60), g.rng.randi_range(40, Galaxie.HAUTEUR - 40))
	var b := a
	for essai in 30:
		b = Vector2i(g.rng.randi_range(60, Galaxie.LARGEUR - 60), g.rng.randi_range(40, Galaxie.HAUTEUR - 40))
		var l := (b - a).length_squared()
		if l > 480 * 480 and l < 900 * 900:
			break
	g.courants.append({"x": a.x * 100, "y": a.y * 100, "x2": b.x * 100, "y2": b.y * 100, "dx": g.rng.randi_range(-14, 14), "dy": g.rng.randi_range(-8, 8), "reste": _s(g, secondes), "age": 0})

static func deriver(g: Galaxie) -> void:
	for c in g.courants.duplicate():
		c["age"] += 1
		c["reste"] -= 1
		for k in [["x", "dx"], ["x2", "dx"], ["y", "dy"], ["y2", "dy"]]:
			c[k[0]] += c[k[1]] * g.rythme / 100
		if c["reste"] <= 0:
			g.courants.erase(c)
			courant(g)

static func porte_par(g: Galaxie, x: int, y: int, vx: int, vy: int) -> bool:
	## Ce point est-il dans un courant qui va dans le même sens ?
	for c in g.courants:
		var ax: int = c["x"] / 100
		var ay: int = c["y"] / 100
		var ux: int = c["x2"] / 100 - ax
		var uy: int = c["y2"] / 100 - ay
		if ux * vx + uy * vy <= 0:
			continue
		var l2 := maxi(1, ux * ux + uy * uy)
		var t := clampi(((x - ax) * ux + (y - ay) * uy) * 1000 / l2, 0, 1000)
		var ex := x - ax - ux * t / 1000
		var ey := y - ay - uy * t / 1000
		if ex * ex + ey * ey <= LARGEUR_COURANT * LARGEUR_COURANT:
			return true
	return false

# ---------------------------------------------------------------- zones et routes

static func zoner(g: Galaxie) -> void:
	## Des régions fixes : nébuleuses où l'on se cache, astéroïdes où l'on glane, un trou noir qui lance et qui broie.
	var n: int = g.mondes.size()
	for x in [["trou", 1 + int(n > 22), 85, 105], ["asteroides", 1 + n / 12, 95, 75], ["nebuleuse", 1 + n / 12, 125, 0]]:
		for k in x[1]:
			for essai in 120:
				var p := Vector2i(g.rng.randi_range(130, Galaxie.LARGEUR - 130), g.rng.randi_range(90, Galaxie.HAUTEUR - 90))
				if g.mondes.all(func(m): return Vector2i(m["x"] - p.x, m["y"] - p.y).length_squared() > x[3] * x[3]) and g.zones.all(func(z): return Vector2i(z["x"] - p.x, z["y"] - p.y).length_squared() > (z["r"] + x[2] / 2) * (z["r"] + x[2] / 2)):
					g.zones.append({"t": x[0], "x": p.x, "y": p.y, "r": x[2]})
					break

static func zone_en(g: Galaxie, x: int, y: int) -> Dictionary:
	for z in g.zones:
		var dx: int = x - z["x"]
		var dy: int = y - z["y"]
		if dx * dx + dy * dy <= z["r"] * z["r"]:
			return z
	return {}

static func route(g: Galaxie, de: int, vers: int, milieu := []) -> Array:
	## [x, y, x, y…] du départ à l'arrivée. Sans tracé, tout droit, en contournant seulement les trous noirs.
	var r := [g.mondes[de]["x"], g.mondes[de]["y"]]
	var droite := maxi(1, g.distance(de, vers))
	if not milieu.is_empty():
		for k in mini(POINTS * 2, milieu.size() / 2 * 2):
			r.append(clampi(milieu[k], 0, Galaxie.LARGEUR if k % 2 == 0 else Galaxie.HAUTEUR))
	else:
		for z in g.zones:
			if z["t"] != "trou":
				continue
			var ux: int = g.mondes[vers]["x"] - r[0]
			var uy: int = g.mondes[vers]["y"] - r[1]
			var t: int = ((z["x"] - r[0]) * ux + (z["y"] - r[1]) * uy) * 1000 / (droite * droite)
			if t <= 0 or t >= 1000:
				continue
			var ex: int = r[0] + ux * t / 1000 - z["x"]
			var ey: int = r[1] + uy * t / 1000 - z["y"]
			var d := Galaxie._racine(ex * ex + ey * ey)
			if d < z["r"]:
				if d == 0:
					ex = -uy
					ey = ux
					d = maxi(1, Galaxie._racine(ex * ex + ey * ey))
				var loin: int = z["r"] * 14 / 10
				r.append(clampi(z["x"] + ex * loin / d, 10, Galaxie.LARGEUR - 10))
				r.append(clampi(z["y"] + ey * loin / d, 10, Galaxie.HAUTEUR - 10))
				break
	r.append(g.mondes[vers]["x"])
	r.append(g.mondes[vers]["y"])
	return r if longueur(r) <= droite * DETOUR else route(g, de, vers)

static func longueur(r: Array) -> int:
	var l := 0
	for k in range(2, r.size(), 2):
		var dx: int = r[k] - r[k - 2]
		var dy: int = r[k + 1] - r[k - 1]
		l += Galaxie._racine(dx * dx + dy * dy)
	return maxi(1, l)

static func ou(r: Array, fait: int) -> Array:
	## [x, y, dx, dy] après `fait` unités de chemin.
	for k in range(2, r.size(), 2):
		var dx: int = r[k] - r[k - 2]
		var dy: int = r[k + 1] - r[k - 1]
		var l := maxi(1, Galaxie._racine(dx * dx + dy * dy))
		if fait <= l or k == r.size() - 2:
			fait = mini(fait, l)
			return [r[k - 2] + dx * fait / l, r[k - 1] + dy * fait / l, dx, dy]
		fait -= l
	return [r[0], r[1], 1, 0]

static func route_de(g: Galaxie, f: Dictionary) -> Array:
	if not f.has("route"):  # flotte partie avant la 0.28
		f["route"] = [g.mondes[f["de"]]["x"], g.mondes[f["de"]]["y"], g.mondes[f["vers"]]["x"], g.mondes[f["vers"]]["y"]]
	return f["route"]

static func cachee(g: Galaxie, f: Dictionary) -> bool:
	## Dans une nébuleuse, personne d'autre ne la voit.
	var p := ou(route_de(g, f), f["fait"] / 1000)
	return zone_en(g, p[0], p[1]).get("t", "") == "nebuleuse"

static func subir(g: Galaxie, f: Dictionary, parcouru: int) -> void:
	## Ce que la région traversée fait à la flotte.
	var p := ou(route_de(g, f), f["fait"] / 1000)
	var z := zone_en(g, p[0], p[1])
	var n0: int = f.get("n0", f["n"])
	match z.get("t", ""):
		"asteroides":
			f["mine"] = f.get("mine", 0) + g.rythme * n0
			while f["mine"] >= 100 * Galaxie.PAR_S * 45 and f.get("glane", 0) < maxi(2, n0 * 30 / 100):
				f["mine"] -= 100 * Galaxie.PAR_S * 45
				f["glane"] = f.get("glane", 0) + 1
				f["n"] += 1
		"trou":
			var dx: int = p[0] - z["x"]
			var dy: int = p[1] - z["y"]
			var d := Galaxie._racine(dx * dx + dy * dy)
			f["perte"] = f.get("perte", 0) + n0 * 24 * (z["r"] - d) / z["r"] * parcouru / 10
			if d < FOYER_TROU and not f.get("brise", false):
				f["brise"] = true
				f["perte"] += f["n"] * 500
			while f["perte"] >= 1000:
				f["perte"] -= 1000
				f["n"] = maxi(1, f["n"] - 1)

static func pas(g: Galaxie, j: int, r: Array, fait: int) -> int:
	## Chemin parcouru en un tour : âge, dons, courants et régions compris.
	var v: int = Galaxie.ERES[g.empires[j]["ere"]]["vitesse"] * 10 * g.rythme / Galaxie.PAR_S * (100 + g.empires[j]["bonus"].get("vitesse", 0)) / 100
	var p := ou(r, fait / 1000)
	if porte_par(g, p[0], p[1], p[2], p[3]):
		v *= 2
	match zone_en(g, p[0], p[1]).get("t", ""):
		"asteroides": v = v * 50 / 100
		"trou": v = v * 3
	return v

static func duree(g: Galaxie, j: int, r: Array) -> int:
	## Tours de trajet si l'on partait maintenant.
	var total := longueur(r) * 1000
	var fait := 0
	var n := 0
	while fait < total and n < 4000:
		fait += pas(g, j, r, fait)
		n += 1
	return n

# ---------------------------------------------------------------- vie à bord

static func vivre(g: Galaxie, f: Dictionary) -> void:
	f["temps"] = f.get("temps", 0) + g.rythme
	match f.get("bord", ETUDIER):
		ETUDIER:
			g.empires[f["j"]]["science"] += f["n"] * 4 * g.rythme / 100
		ENTRAINER:  # +1,5 % par seconde
			f["elan"] = mini(30, f["temps"] * 3 / (200 * Galaxie.PAR_S))
		REPARER:
			var n0: int = f.get("n0", f["n"])
			var gain: int = mini(25, f["temps"] * 5 / (400 * Galaxie.PAR_S))
			while f.get("soin", 0) < n0 * gain / 100:
				f["soin"] = f.get("soin", 0) + 1
				f["n"] += 1

# ---------------------------------------------------------------- rencontres

static func croiser(g: Galaxie, f: Dictionary) -> void:
	## Une fois par trajet au plus, à mi-chemin, et jamais coup sur coup.
	if not f.has("signe"):
		f["signe"] = g.rng.randi_range(30, 65) if f["total"] > 140000 and g.rng.randi_range(0, 99) < 55 else 0
	if f["signe"] == 0 or f["fait"] < f["total"] / 100 * f["signe"]:
		return
	f["signe"] = 0
	var e: Dictionary = g.empires[f["j"]]
	if g.tour < e.get("calme", 0):
		return
	e["calme"] = g.tour + _s(g, 28)
	var libres := range(Donnees.voyage["rencontres"].size()).filter(func(k): return not k in e.get("vues", []))
	if libres.is_empty():
		e["vues"] = []
		libres = range(Donnees.voyage["rencontres"].size())
	var k: int = libres[g.rng.randi_range(0, libres.size() - 1)]
	e["vues"] = e.get("vues", []) + [k]
	if f["j"] == g.au_sol:
		g.rencontre = {"flotte": f["id"], "k": k}
		g.evenements.append({"t": "rencontre"})
	else:
		appliquer(g, f, k, g.rng.randi_range(0, 2))

static func appliquer(g: Galaxie, f: Dictionary, k: int, c: int) -> Dictionary:
	## Rend ce qui s'est passé : {"dit", "effets"}.
	var choix: Dictionary = Donnees.voyage["rencontres"][k]["choix"][clampi(c, 0, 2)]
	var r: Dictionary = choix["oui"] if g.rng.randi_range(1, 100) <= choix.get("chance", 100) else choix["non"]
	var j: int = f["j"]
	var suite := []
	if r.has("troupes"):
		var n: int = f["n"] * r["troupes"] / 100
		n = maxi(1, n) if r["troupes"] > 0 else mini(-1, n)
		n = maxi(n, 1 - f["n"])
		f["n"] += n
		suite.append("%+d troupes" % n)
	if r.has("retard"):
		f["fait"] = maxi(0, f["fait"] - f["total"] / 100 * r["retard"])
		suite.append("du retard")
	if r.has("avance"):
		f["fait"] = mini(f["total"], f["fait"] + f["total"] / 100 * r["avance"])
		suite.append("de l'avance")
	if r.has("science"):
		var n: int = r["science"] * (2 + g.empires[j]["ere"]) / 2
		g.empires[j]["science"] += n * 1000
		suite.append("+%d recherche" % n)
	if r.has("estime"):
		for m in g.mondes:
			if ancien(m) and m["j"] < 0:
				m["estime"][j] = clampi(m["estime"][j] + r["estime"], 0, ESTIME_OK - 1)  # le dernier pas se fait chez eux
		suite.append("estime des peuples anciens %+d" % r["estime"])
	if r.has("page"):
		var manque := range(PAGES).filter(func(p): return not p in g.empires[j]["pages"])
		if manque.is_empty():
			g.empires[j]["science"] += 20000
		else:
			page(g, j, manque[g.rng.randi_range(0, manque.size() - 1)])
			suite.append("une page du carnet")
	return {"dit": r["dit"], "effets": ", ".join(suite)}

# ---------------------------------------------------------------- pages perdues et Phare

static func page(g: Galaxie, j: int, p: int) -> void:
	if p in g.empires[j]["pages"]:
		return
	g.empires[j]["pages"].append(p)
	g.evenements.append({"t": "page", "j": j, "p": p})

static func motif_phare(g: Galaxie, j: int) -> String:
	## Ce qui manque encore pour l'allumer. Vide : tout est prêt.
	if not g.phare.is_empty():
		return "Le Phare brûle déjà"
	if g.empires[j]["pages"].size() < PAGES:
		return "Il manque %d page%s" % [PAGES - g.empires[j]["pages"].size(), "s" if PAGES - g.empires[j]["pages"].size() > 1 else ""]
	if allies(g, j).is_empty():
		return "Aucun peuple ancien n'est encore ton ami"
	if g.empires[j]["science"] < PHARE_COUT * 1000:
		return "Il faut %d de recherche" % PHARE_COUT
	return ""

static func allies(g: Galaxie, j: int) -> Array:
	return range(g.mondes.size()).filter(func(i): return ancien(g.mondes[i]) and g.mondes[i]["j"] == j)

static func allumer(g: Galaxie, j: int) -> void:
	if motif_phare(g, j) != "":
		return
	g.empires[j]["science"] -= PHARE_COUT * 1000
	g.phare = {"j": j, "monde": allies(g, j)[0], "reste": PHARE_DUREE}
	g.evenements.append({"t": "phare", "j": j, "monde": g.phare["monde"]})

# ---------------------------------------------------------------- peuples anciens

static func prix_troc(g: Galaxie, j: int) -> int:
	return 16 * (2 + g.empires[j]["ere"])

static func a_portee(g: Galaxie, j: int, i: int) -> bool:
	return g.possede(j).any(func(q): return g.accessible(j, q, i))

static func peut_troquer(g: Galaxie, j: int, i: int) -> bool:
	var m: Dictionary = g.mondes[i]
	return ancien(m) and m["j"] < 0 and m["attente"][j] <= g.tour and g.empires[j]["science"] >= prix_troc(g, j) * 1000 and a_portee(g, j, i)

static func troquer(g: Galaxie, j: int, i: int) -> void:
	if peut_troquer(g, j, i):
		g.empires[j]["science"] -= prix_troc(g, j) * 1000
		g.mondes[i]["attente"][j] = g.tour + _s(g, PAUSE_TROC)
		estimer(g, j, i, TROC)

static func repondre(g: Galaxie, j: int, i: int, juste: bool) -> void:
	var m: Dictionary = g.mondes[i]
	if ancien(m) and m["j"] < 0 and not m["tente"][j] and a_portee(g, j, i):
		m["tente"][j] = true
		if juste:
			estimer(g, j, i, ENIGME)

static func aider(g: Galaxie, f: Dictionary) -> void:
	## Une flotte envoyée chez un peuple ancien n'attaque pas : elle se met à son service.
	var m: Dictionary = g.mondes[f["vers"]]
	if m["j"] >= 0:
		g.mondes[f["de"]]["troupes"] += f["n"] * 1000 if g.mondes[f["de"]]["j"] == f["j"] else 0  # déjà l'ami d'un autre : on rentre
		return
	estimer(g, f["j"], f["vers"], clampi(f["n"] * 7 / 10, 3, 40))

static func estimer(g: Galaxie, j: int, i: int, n: int) -> void:
	var m: Dictionary = g.mondes[i]
	m["estime"][j] = clampi(m["estime"][j] + n, 0, ESTIME_OK)
	g.evenements.append({"t": "estime", "j": j, "monde": i, "n": n})
	if m["estime"][j] < ESTIME_OK:
		return
	m["j"] = j
	m["troupes"] = 10000
	var p: Dictionary = Donnees.voyage["peuples"][m["ancien"]]
	for k in p["effets"]:
		g.empires[j]["bonus"][k] = g.empires[j]["bonus"].get(k, 0) + p["effets"][k]
	g.evenements.append({"t": "ami", "j": j, "monde": i})
	if m.has("page"):
		page(g, j, m["page"])

static func quitter(g: Galaxie, j: int) -> void:
	## Un empire disparaît : ses amis reprennent leur liberté.
	for i in allies(g, j):
		g.mondes[i]["j"] = -1
		g.mondes[i]["estime"][j] = 0

# ---------------------------------------------------------------- soleils mourants

static func vieillir(g: Galaxie) -> void:
	if g.soleil.is_empty():
		if g.soleil_t > 0 and g.tour >= g.soleil_t:
			_condamner(g)
		return
	g.soleil["reste"] -= 1
	if g.soleil["reste"] <= 0:
		_exploser(g)

static func _condamner(g: Galaxie) -> void:
	## Un monde neutre, jamais celui de quelqu'un ni d'un peuple ancien.
	g.soleil_t = 0
	var l := range(g.mondes.size()).filter(func(i): return g.mondes[i]["j"] < 0 and not ancien(g.mondes[i]) and not g.mondes[i].has("mort") and not g.flottes.any(func(f): return f["vers"] == i))
	var pres := l.filter(func(i): return range(g.empires.size()).any(func(j): return a_portee(g, j, i)))
	if not pres.is_empty():
		l = pres
	if l.is_empty() or g.mondes.size() < 8:
		return
	var i: int = l[g.rng.randi_range(0, l.size() - 1)]
	g.mondes[i]["soleil"] = true
	g.soleil = {"monde": i, "reste": _s(g, AGONIE), "refugies": REFUGIES, "sauves": g.empires.map(func(_e): return 0)}
	g.evenements.append({"t": "soleil", "monde": i})

static func embarquer(g: Galaxie, f: Dictionary) -> void:
	## La flotte prend tout ce qu'elle peut et rentre.
	var n: int = mini(f["n"] * 2, g.soleil["refugies"])
	g.soleil["refugies"] -= n
	g.soleil["sauves"][f["j"]] += n
	g.evenements.append({"t": "evacue", "j": f["j"], "monde": f["vers"], "n": n})
	rentrer(g, f, n)

static func rentrer(g: Galaxie, f: Dictionary, n := 0) -> void:
	var r := []
	var a := route_de(g, f)
	for k in range(a.size() - 2, -1, -2):
		r.append(a[k])
		r.append(a[k + 1])
	g.flottes.append({"id": g._prochain, "j": f["j"], "de": f["vers"], "vers": f["de"], "n": f["n"], "n0": f["n"], "bord": f.get("bord", 0), "fait": 0, "total": longueur(r) * 1000, "route": r, "refugies": n, "signe": 0})
	g._prochain += 1

static func accueillir(g: Galaxie, f: Dictionary) -> void:
	## Des bras et des idées en plus pour ce monde, et les peuples anciens s'en souviennent.
	var n: int = f.get("refugies", 0)
	if n == 0:
		return
	g.mondes[f["vers"]]["accueil"] = g.mondes[f["vers"]].get("accueil", 0) + n
	for m in g.mondes:
		if ancien(m) and m["j"] < 0:
			m["estime"][f["j"]] = clampi(m["estime"][f["j"]] + n / 3, 0, ESTIME_OK - 1)
	g.evenements.append({"t": "accueil", "j": f["j"], "monde": f["vers"], "n": n})

static func _exploser(g: Galaxie) -> void:
	var i: int = g.soleil["monde"]
	var m: Dictionary = g.mondes[i]
	for f in g.flottes:
		var p := ou(route_de(g, f), f["fait"] / 1000)
		var dx: int = p[0] - m["x"]
		var dy: int = p[1] - m["y"]
		if dx * dx + dy * dy < SOUFFLE * SOUFFLE:
			f["n"] = maxi(1, f["n"] * 60 / 100)
	for j in g.empires.size():
		if g.soleil["sauves"][j] == 0 and a_portee(g, j, i):
			for x in g.mondes:
				if ancien(x) and x["j"] < 0:
					x["estime"][j] = maxi(0, x["estime"][j] - 8)
	g.evenements.append({"t": "explosion", "monde": i, "perdus": g.soleil["refugies"], "sauves": g.soleil["sauves"].duplicate()})
	m.erase("soleil")
	m["mort"] = true
	m["riche"] = true
	m["troupes"] = 0
	m["nature"] = "ordinaire"
	g.zones.append({"t": "nebuleuse", "x": m["x"], "y": m["y"], "r": 95})
	g.soleil = {}
	if g.mondes.size() > 16 and g.mondes.filter(func(x): return x.has("mort")).size() < 2:
		g.soleil_t = g.tour + _s(g, g.rng.randi_range(80, 140))

static func explorer(g: Galaxie, f: Dictionary) -> void:
	## Ce qui reste d'un soleil : le premier venu apprend beaucoup.
	var m: Dictionary = g.mondes[f["vers"]]
	if m.get("riche", false):
		m["riche"] = false
		var n: int = 40 * (2 + g.empires[f["j"]]["ere"])
		g.empires[f["j"]]["science"] += n * 1000
		g.evenements.append({"t": "etude", "j": f["j"], "monde": f["vers"], "n": n})
		if m.has("page"):
			page(g, f["j"], m["page"])
	rentrer(g, f)

# ---------------------------------------------------------------- ordinateurs

static func reflechir(g: Galaxie, j: int, miens: Array, niv: int) -> void:
	## Ils soignent aussi leurs relations, sans jamais allumer le Phare.
	if niv < 2:
		return
	if niv >= 3:  # un soleil se meurt, ou vient de mourir
		for i in g.mondes.size():
			var m: Dictionary = g.mondes[i]
			if not (m.has("soleil") and g.soleil.get("refugies", 0) > 0 or m.get("riche", false)) or g.flottes.any(func(f): return f["j"] == j and f["vers"] == i):
				continue
			var de := miens.filter(func(q): return g.accessible(j, q, i) and g.mondes[q]["troupes"] > 14000)
			if not de.is_empty() and (m.has("mort") or duree(g, j, route(g, de[0], i)) < g.soleil["reste"]):
				g.commander({"j": j, "t": "envoyer", "de": [de[0]], "vers": i, "part": 40})
				return
	for i in g.mondes.size():
		var m: Dictionary = g.mondes[i]
		if not ancien(m) or m["j"] >= 0:
			continue
		if peut_troquer(g, j, i) and g.empires[j]["science"] > prix_troc(g, j) * (6 - mini(niv, 4)) * 1000:
			g.commander({"j": j, "t": "troquer", "monde": i})
			return
		if niv >= 3 and a_portee(g, j, i) and not m["tente"][j]:
			g.commander({"j": j, "t": "enigme", "monde": i, "juste": g.rng.randi_range(0, 99) < 40 + niv * 10})
			return
