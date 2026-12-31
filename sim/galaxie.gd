class_name Galaxie
extends RefCounted
## Course galactique : chaque empire part d'un seul monde et doit évoluer plus vite que les autres
## pour aller plus loin. Même règle que le reste de `sim/` : que des entiers, le hasard par `rng`,
## et tout le monde passe par `commander()`.

const VERSION := 3
const PAR_S := 5
const LARGEUR := 1560
const HAUTEUR := 560
const TAILLES := [14, 20, 27]
# Les âges d'après les fusées. Chacun apporte un vaisseau et un pouvoir, qui reste acquis ensuite.
const ERES := [
	{"nom": "Colonies orbitales", "portee": 250, "vitesse": 17, "cout": 0, "vaisseau": "Navette"},
	{"nom": "Terraformation", "portee": 340, "vitesse": 24, "cout": 110, "vaisseau": "Cargo à serres"},
	{"nom": "Fusion", "portee": 460, "vitesse": 34, "cout": 290, "vaisseau": "Croiseur à fusion"},
	{"nom": "Vaisseaux-mondes", "portee": 640, "vitesse": 48, "cout": 560, "vaisseau": "Vaisseau-monde"},
	{"nom": "Voyage interstellaire", "portee": 5000, "vitesse": 80, "cout": 950, "vaisseau": "Nef interstellaire"}]
# cible : "mien", "autre" ou "" ; recharge en secondes de course courte
const POUVOIRS := [
	{"nom": "Ravitailler", "texte": "+15 troupes sur un de tes mondes", "cible": "mien", "recharge": 45},
	{"nom": "Terraformer", "texte": "Agrandit un de tes mondes, une fois chacun", "cible": "mien", "recharge": 50},
	{"nom": "Bouclier", "texte": "Défense doublée sur un monde, un moment", "cible": "mien", "recharge": 60},
	{"nom": "Frappe orbitale", "texte": "Détruit 35 % des troupes d'un monde à portée", "cible": "autre", "recharge": 70},
	{"nom": "Saut", "texte": "Toutes tes flottes arrivent d'un coup", "cible": "", "recharge": 80}]
const BOUCLIER_DUREE := 25 * PAR_S
# Deux voies à chaque passage d'ère, comme pour les âges
const VOIES := {"a": {"nom": "Armada", "texte": "Attaque +15 %", "effets": {"attaque": 15}},
	"b": {"nom": "Savoir", "texte": "Recherche +20 %, défense +10 %", "effets": {"science": 20, "defense": 10}}}
const PRIORITES := [["Recherche", 75], ["Équilibre", 50], ["Flottes", 20]]  # part de la production qui va à la recherche
const NATURES := {
	"ordinaire": "Monde ordinaire", "science": "Laboratoires : recherche doublée",
	"industrie": "Chantiers : flottes plus rapides à former", "fort": "Forteresse : défense +50 %", "ancien": "Peuple ancien : on gagne son amitié, on ne le prend pas"}
const PORTE_COUT := 2400  # recherche demandée par la Porte galactique
const PORTE_DUREE := 90 * PAR_S
const RYTHMES := [90, 52, 30]  # courte, normale, longue
const SEUIL := 75  # pour cent des mondes à tenir pour gagner
const NOMS := ["Aldara", "Boréon", "Cyrane", "Drakir", "Élysis", "Fomora", "Galdor", "Hespéra", "Ixion", "Jorun", "Képhra", "Lyssia", "Mirador", "Nébula", "Orphée",
	"Pélagor", "Quasar", "Rhéa", "Séléna", "Tharsis", "Umbriel", "Véga", "Wotan", "Xanthe", "Yggdra", "Zéphyr", "Ambre", "Brume", "Corail", "Dune"]

var rng := RandomNumberGenerator.new()
var tour := 0
var gagnant := -1
var rythme := 100  # pour cent : plus bas, la course dure plus longtemps
var mondes: Array = []   # {nom, x, y, taille, nature, j, troupes (millièmes), graine}
var empires: Array = []  # {civ, niveau, ere, science (millièmes), priorite, voies, bonus, vivant}
var flottes: Array = []  # {id, j, de, vers, n, fait, total}
var porte := {}  # {j, monde, reste} : la merveille qui fait gagner si elle tient
var au_sol := -1  # empire qui peut commander ses assauts lui-même
var debarquement := {}  # flotte arrivée, en attente de sa décision
var courants: Array = []  # voir Voyage
var zones: Array = []  # {t, x, y, r} : nébuleuses, astéroïdes, trous noirs
var soleil := {}  # {monde, reste, refugies, sauves} : celui qui se meurt
var soleil_t := 0  # quand le prochain s'éteindra
var rencontre := {}  # {flotte, k} : le joueur doit choisir
var phare := {}  # {j, monde, reste} : la victoire sans bataille
var evenements: Array = []
var _ordres: Array = []
var _prochain := 1

static func nouvelle(graine: int, camps: Array, taille: int, duree := 0) -> Galaxie:
	var g := Galaxie.new()
	g.rythme = RYTHMES[duree]
	g.rng.seed = graine
	for c in camps:
		g.empires.append({"civ": c["civ"], "niveau": c["niveau"], "ere": 0, "science": 0, "priorite": 1, "voies": [], "recharges": [0, 0, 0, 0, 0], "bonus": {"attaque": 0, "science": 0, "defense": 0}, "vivant": true})
	g._placer(TAILLES[taille], camps.size())
	Voyage.peupler(g, camps.size())
	return g

func _placer(nb: int, joueurs: int) -> void:
	var noms := NOMS.duplicate()
	var pts: Array = []
	# Les mondes d'origine, répartis sur une ellipse
	var decalage := rng.randi_range(0, 359)
	for j in joueurs:
		var a := deg_to_rad(decalage + 360.0 * j / joueurs)
		pts.append(Vector2i(int(LARGEUR / 2.0 + cos(a) * 610), int(HAUTEUR / 2.0 + sin(a) * 205)))
	var ecart := 175
	var essais := 0
	while pts.size() < nb:
		var p := Vector2i(rng.randi_range(75, LARGEUR - 75), rng.randi_range(55, HAUTEUR - 60))
		essais += 1
		if essais % 200 == 0:
			ecart -= 8
		if pts.all(func(q): return Vector2i(p - q).length_squared() >= ecart * ecart):
			pts.append(p)
	# Chaque joueur a au moins deux voisins accessibles dès le départ
	for j in joueurs:
		var proches := range(joueurs, nb)
		proches.sort_custom(func(a, b): return Vector2i(pts[a] - pts[j]).length_squared() < Vector2i(pts[b] - pts[j]).length_squared())
		for k in 2:
			var v: Vector2i = pts[proches[k]] - pts[j]
			var d := _racine(v.length_squared())
			if d > 235:
				pts[proches[k]] = pts[j] + v * 225 / d
	for i in nb:
		var k := rng.randi_range(0, noms.size() - 1)
		var nature := "ordinaire"
		var t := 2
		var troupes := 20
		if i >= joueurs:
			nature = ["ordinaire", "ordinaire", "science", "industrie", "fort"][rng.randi_range(0, 4)]
			t = rng.randi_range(1, 3)
			troupes = 5 + t * 4 + rng.randi_range(0, 6)
		mondes.append({"nom": noms[k], "x": pts[i].x, "y": pts[i].y, "taille": t, "nature": nature, "j": i if i < joueurs else -1, "troupes": troupes * 1000, "graine": rng.randi_range(0, 999)})
		noms.remove_at(k)

static func _racine(n: int) -> int:
	var r := int(sqrt(float(n)))
	while r * r > n:
		r -= 1
	while (r + 1) * (r + 1) <= n:
		r += 1
	return r

func commander(c: Dictionary) -> void:
	_ordres.append(c)

func distance(a: int, b: int) -> int:
	var x: int = mondes[a]["x"] - mondes[b]["x"]
	var y: int = mondes[a]["y"] - mondes[b]["y"]
	return _racine(x * x + y * y)

func portee(j: int) -> int:
	return ERES[empires[j]["ere"]]["portee"]

func accessible(j: int, a: int, b: int) -> bool:
	return a != b and distance(a, b) <= portee(j)

func plafond(i: int) -> int:
	var m: Dictionary = mondes[i]
	return m["taille"] * 40 + (0 if m["j"] < 0 else 15 * empires[m["j"]]["ere"])

func cout_ere(j: int) -> int:
	return ERES[empires[j]["ere"] + 1]["cout"] if empires[j]["ere"] < ERES.size() - 1 else 0

func peut_evoluer(j: int) -> bool:
	return empires[j]["ere"] < ERES.size() - 1 and empires[j]["science"] >= cout_ere(j) * 1000

func peut_porte(j: int) -> bool:
	return porte.is_empty() and empires[j]["ere"] == ERES.size() - 1 and empires[j]["science"] >= PORTE_COUT * 1000

func force(j: int) -> int:
	## Efficacité d'attaque en pour cent.
	return 100 + 22 * empires[j]["ere"] + empires[j]["bonus"]["attaque"]

func defense(i: int) -> int:
	var m: Dictionary = mondes[i]
	var d := 110
	if m["j"] >= 0:
		d += 20 * empires[m["j"]]["ere"] + empires[m["j"]]["bonus"]["defense"]
	if m.get("bouclier", 0) > 0:
		d *= 2
	return d * (150 if m["nature"] == "fort" else 100) / 100

func duree_recharge(k: int) -> int:
	return POUVOIRS[k]["recharge"] * PAR_S * 100 / rythme

func pouvoir_pret(j: int, k: int) -> bool:
	return empires[j]["ere"] >= k and empires[j]["recharges"][k] <= 0

func cible_valable(j: int, k: int, i: int) -> bool:
	if i < 0 or i >= mondes.size():
		return POUVOIRS[k]["cible"] == ""
	var m: Dictionary = mondes[i]
	match k:
		0: return m["j"] == j
		1: return m["j"] == j and not m.get("terraforme", false)
		2: return m["j"] == j and m.get("bouclier", 0) <= 0
		3: return Voyage.attaquable(m, j) and m.get("bouclier", 0) <= 0 and possede(j).any(func(q): return accessible(j, q, i))
	return true

func _pouvoir(j: int, k: int, i: int) -> void:
	if k < 0 or k >= POUVOIRS.size() or not pouvoir_pret(j, k) or not cible_valable(j, k, i):
		return
	match k:
		0: mondes[i]["troupes"] += 15000
		1:
			mondes[i]["taille"] += 1
			mondes[i]["terraforme"] = true
		2: mondes[i]["bouclier"] = BOUCLIER_DUREE * 100 / rythme
		3: mondes[i]["troupes"] = mondes[i]["troupes"] * 65 / 100
		4:
			var ici := flottes.filter(func(f): return f["j"] == j)
			if ici.is_empty():
				return
			for f in ici:
				f["fait"] = f["total"]
	empires[j]["recharges"][k] = duree_recharge(k)
	evenements.append({"t": "pouvoir", "j": j, "k": k, "monde": i})

func rendement(j: int) -> Array:
	## [recherche, troupes] produites par seconde, en millièmes.
	var r := [0, 0]
	for i in mondes.size():
		if mondes[i]["j"] == j:
			var p := _produire(i)
			r[0] += p[0] * PAR_S
			r[1] += p[1] * PAR_S if mondes[i]["troupes"] < plafond(i) * 1000 else 0
	return r

func _produire(i: int) -> Array:
	var m: Dictionary = mondes[i]
	var e: Dictionary = empires[m["j"]]
	var base: int = 90 + 70 * m["taille"] + mini(140, m.get("accueil", 0) * 2)
	var part: int = PRIORITES[e["priorite"]][1]
	var science: int = base * part * (200 if m["nature"] == "science" else 100) * (100 + e["bonus"]["science"]) / 1000000
	var troupes: int = base * (100 - part) * (170 if m["nature"] == "industrie" else 100) / 20000 * (100 + e["bonus"].get("troupes", 0)) / 100
	return [science * 2 * rythme / 100, troupes * rythme / 100]

func possede(j: int) -> Array:
	return range(mondes.size()).filter(func(i): return mondes[i]["j"] == j)

func avancer() -> void:
	evenements.clear()
	if gagnant >= 0 or not debarquement.is_empty() or not rencontre.is_empty():
		return
	tour += 1
	Voyage.deriver(self)
	Voyage.vieillir(self)
	for j in empires.size():
		if empires[j]["niveau"] > 0 and empires[j]["vivant"]:
			_bot(j)
	var l := _ordres
	_ordres = []
	for c in l:
		_executer(c)
	for i in mondes.size():
		var m: Dictionary = mondes[i]
		if m["j"] < 0:
			continue
		var p := _produire(i)
		empires[m["j"]]["science"] += p[0]
		if m["troupes"] < plafond(i) * 1000:
			m["troupes"] += p[1]
		elif m["troupes"] > plafond(i) * 1000 + 1000:
			m["troupes"] -= 60  # une garnison trop nombreuse se disperse peu à peu
	for e in empires:
		for k in 5:
			e["recharges"][k] = maxi(0, e["recharges"][k] - 1)
	for m in mondes:
		if m.get("bouclier", 0) > 0:
			m["bouclier"] -= 1
	for f in flottes.duplicate():
		var avance := Voyage.pas(self, f["j"], Voyage.route_de(self, f), f["fait"])
		f["fait"] += avance
		Voyage.subir(self, f, avance / 1000)
		Voyage.vivre(self, f)
		if rencontre.is_empty():
			Voyage.croiser(self, f)
		if f["fait"] >= f["total"]:
			if f["j"] == au_sol and f["n"] >= 8 and not mondes[f["vers"]]["j"] in [-1, au_sol] and not Voyage.ancien(mondes[f["vers"]]):
				if debarquement.is_empty():
					flottes.erase(f)
					debarquement = f
					evenements.append({"t": "debarquement"})
				continue  # une seule décision à la fois
			flottes.erase(f)
			_arriver(f)
	if not porte.is_empty():
		porte["reste"] -= 1
		if porte["reste"] <= 0:
			gagnant = porte["j"]
	if not phare.is_empty() and mondes[phare["monde"]]["j"] != phare["j"]:
		phare = {}
	if not phare.is_empty() and gagnant < 0:
		phare["reste"] -= 1
		if phare["reste"] <= 0:
			gagnant = phare["j"]
	if tour % PAR_S == 0 and gagnant < 0:
		_juger()

func _executer(c: Dictionary) -> void:
	var j: int = c["j"]
	var e: Dictionary = empires[j]
	match c["t"]:
		"envoyer":
			if Voyage.ancien(mondes[c["vers"]]) and not mondes[c["vers"]]["j"] in [-1, j]:
				return  # ils ont déjà un ami
			if mondes[c["vers"]].has("mort") and not mondes[c["vers"]].get("riche", false):
				return  # plus rien là-bas
			for i in c["de"]:
				var m: Dictionary = mondes[i]
				var n: int = m["troupes"] / 1000 * clampi(c["part"], 1, 100) / 100
				if m["j"] != j or n < 1 or not accessible(j, i, c["vers"]):
					continue
				m["troupes"] -= n * 1000
				var r := Voyage.route(self, i, c["vers"], c.get("route", []))
				flottes.append({"id": _prochain, "j": j, "de": i, "vers": c["vers"], "n": n, "n0": n, "bord": clampi(c.get("bord", 0), 0, 2), "fait": 0, "total": Voyage.longueur(r) * 1000, "route": r})
				_prochain += 1
				evenements.append({"t": "depart", "j": j, "de": i})
		"troquer":
			Voyage.troquer(self, j, c["monde"])
		"enigme":
			Voyage.repondre(self, j, c["monde"], c["juste"])
		"phare":
			Voyage.allumer(self, j)
		"priorite":
			e["priorite"] = clampi(c["v"], 0, 2)
		"pouvoir":
			_pouvoir(j, c["k"], c.get("monde", -1))
		"porte":
			if peut_porte(j) and c["monde"] in possede(j) and not Voyage.ancien(mondes[c["monde"]]):
				e["science"] -= PORTE_COUT * 1000
				porte = {"j": j, "monde": c["monde"], "reste": PORTE_DUREE}
				evenements.append({"t": "porte", "j": j, "monde": c["monde"]})
		"evoluer":
			if peut_evoluer(j) and VOIES.has(c["voie"]):
				e["science"] -= cout_ere(j) * 1000
				e["ere"] += 1
				e["voies"].append(c["voie"])
				for k in VOIES[c["voie"]]["effets"]:
					e["bonus"][k] += VOIES[c["voie"]]["effets"][k]
				evenements.append({"t": "ere", "j": j, "ere": e["ere"]})

func issue(j: int, n: int, vers: int, elan := 0) -> int:
	## Troupes restantes de l'attaquant (positif) ou du défenseur (négatif ou nul), en unités.
	var fo := force(j) + elan
	var att := n * fo
	var def: int = mondes[vers]["troupes"] / 1000 * defense(vers)
	return maxi(1, (att - def) / fo) if att > def else -((def - att) / defense(vers))

func _arriver(f: Dictionary) -> void:
	var m: Dictionary = mondes[f["vers"]]
	if m.has("soleil"):
		Voyage.embarquer(self, f)
		return
	if m.has("mort"):
		Voyage.explorer(self, f)
		return
	if m["j"] == f["j"]:
		m["troupes"] += f["n"] * 1000
		Voyage.accueillir(self, f)
		return
	if Voyage.ancien(m):
		Voyage.aider(self, f)
		return
	var r := issue(f["j"], f["n"], f["vers"], f.get("elan", 0))
	conclure(f, r > 0, absi(r))

func resoudre() -> void:
	var f := debarquement
	debarquement = {}
	evenements.clear()
	_arriver(f)
	_juger()

func choisir(c: int) -> Dictionary:
	## Le joueur a répondu à une rencontre.
	var f: Array = flottes.filter(func(x): return x["id"] == rencontre.get("flotte", -1))
	var k: int = rencontre.get("k", 0)
	rencontre = {}
	evenements.clear()
	return Voyage.appliquer(self, f[0], k, c) if not f.is_empty() else {"dit": "", "effets": ""}

func conclure(f: Dictionary, pris: bool, reste: int) -> void:
	## Fin d'un assaut, calculé ici ou joué au sol par le joueur.
	var m: Dictionary = mondes[f["vers"]]
	var ancien: int = m["j"]
	m["troupes"] = reste * 1000
	if pris:
		m["j"] = f["j"]
		if m.has("page"):
			Voyage.page(self, f["j"], m["page"])
		if porte.get("monde", -1) == f["vers"]:
			porte = {}
			evenements.append({"t": "porte_detruite", "j": f["j"], "ancien": ancien})
	evenements.append({"t": "pris" if pris else "repousse", "j": f["j"], "ancien": ancien, "monde": f["vers"], "n": f["n"]})

func _juger() -> void:
	var vivants := []
	for j in empires.size():
		if possede(j).all(func(i): return Voyage.ancien(mondes[i])) and not flottes.any(func(f): return f["j"] == j):
			if empires[j]["vivant"]:
				empires[j]["vivant"] = false
				Voyage.quitter(self, j)
				evenements.append({"t": "elimine", "j": j})
		else:
			vivants.append(j)
			if possede(j).size() * 100 >= mondes.filter(func(m): return not m.has("mort")).size() * SEUIL:
				gagnant = j
	if vivants.size() == 1:
		gagnant = vivants[0]

# ---------------------------------------------------------------- bots : mêmes informations que le joueur

func _bot(j: int) -> void:
	var e: Dictionary = empires[j]
	var niv: int = e["niveau"]
	if (tour + j * 7) % ([0, 70, 45, 28, 18, 11][niv] as int) != 0:
		return
	if peut_evoluer(j):
		commander({"j": j, "t": "evoluer", "voie": "b" if e["ere"] < 2 else "a"})
	var miens := possede(j)
	if miens.is_empty():
		return
	if niv > 1 and peut_porte(j):
		var abri := miens.filter(func(i): return not Voyage.ancien(mondes[i]))
		if abri.is_empty():
			return
		abri.sort_custom(func(a, b): return mondes[a]["troupes"] * defense(a) > mondes[b]["troupes"] * defense(b))
		commander({"j": j, "t": "porte", "monde": abri[0]})
	if niv > 1:
		_bot_pouvoirs(j, miens, niv)
		if tour % 3 == 0:
			Voyage.reflechir(self, j, miens, niv)
	# Priorité : évoluer tant que personne ne menace, s'armer quand il ne reste que des rivaux à prendre
	var menace := flottes.any(func(f): return f["j"] != j and not Voyage.cachee(self, f) and mondes[f["vers"]]["j"] == j)
	var v := 1
	if niv >= 3:
		v = 2 if menace else (0 if tour > 150 and tour % 900 < 500 else 1)
	if v != e["priorite"]:
		commander({"j": j, "t": "priorite", "v": v})
	var part: int = [0, 50, 60, 75, 80, 80][niv]
	var marge: int = [0, 190, 160, 135, 122, 115][niv]
	var mieux := -1
	var choix := []
	var note := 0
	for c in mondes.size():
		if not Voyage.attaquable(mondes[c], j):
			continue
		var deja := 0
		for f in flottes:
			if f["j"] == j and f["vers"] == c:
				deja += f["n"]
		if issue(j, deja, c) > 2:
			continue
		var pres := miens.filter(func(i): return accessible(j, i, c) and mondes[i]["troupes"] > 6000)
		if pres.is_empty():
			continue
		pres.sort_custom(func(a, b): return distance(a, c) < distance(b, c))
		var n := deja
		var de := []
		# Les troupes adverses grossissent pendant le trajet
		var croissance: int = 0 if mondes[c]["j"] < 0 or niv < 3 else 4
		var besoin: int = (mondes[c]["troupes"] / 1000 + croissance) * defense(c) * marge / 100
		for i in pres:
			de.append(i)
			n += mondes[i]["troupes"] / 1000 * part / 100
			if n * force(j) > besoin:
				break
		if n * force(j) <= besoin:
			continue
		var valeur: int = (30 + mondes[c]["taille"] * 20 + (25 if mondes[c]["nature"] == "science" else 0) + (15 if mondes[c]["nature"] == "industrie" else 0)) * 1000
		var s: int = valeur / (60 + distance(pres[0], c) + mondes[c]["troupes"] / 1000 * 6) + rng.randi_range(0, 60 if niv < 3 else 12)
		if porte.get("monde", -1) == c:
			s *= 6
		if s > note:
			note = s
			mieux = c
			choix = de
	if mieux >= 0:
		commander({"j": j, "t": "envoyer", "de": choix, "vers": mieux, "part": part, "bord": [Voyage.ETUDIER, Voyage.ENTRAINER][int(niv >= 3 and mondes[mieux]["j"] >= 0)]})
	elif niv >= 2 and miens.size() > 1:
		# Rien à prendre : les mondes de l'arrière renforcent celui qui est le plus exposé
		var front := func(i: int) -> int:
			var d := 9999
			for c in mondes.size():
				if Voyage.attaquable(mondes[c], j):
					d = mini(d, distance(i, c))
			return d
		miens.sort_custom(func(a, b): return front.call(a) < front.call(b))
		for i in range(miens.size() - 1, 0, -1):
			if mondes[miens[i]]["troupes"] > plafond(miens[i]) * 700 and accessible(j, miens[i], miens[0]):
				commander({"j": j, "t": "envoyer", "de": [miens[i]], "vers": miens[0], "part": 70})
				break

func _bot_pouvoirs(j: int, miens: Array, niv: int) -> void:
	# Le monde que des flottes adverses vont faire tomber
	var danger := -1
	for i in miens:
		var venant := 0
		for f in flottes:
			if f["j"] != j and f["vers"] == i and not Voyage.cachee(self, f):
				venant += f["n"] * force(f["j"])
		if venant > mondes[i]["troupes"] / 1000 * defense(i):
			danger = i
	if danger >= 0:
		for k in [2, 0]:
			if pouvoir_pret(j, k) and cible_valable(j, k, danger):
				commander({"j": j, "t": "pouvoir", "k": k, "monde": danger})
				return
	if niv >= 3 and porte.get("j", -1) == j and pouvoir_pret(j, 2) and cible_valable(j, 2, porte["monde"]):
		commander({"j": j, "t": "pouvoir", "k": 2, "monde": porte["monde"]})
	if pouvoir_pret(j, 1):
		var l := miens.filter(func(i): return cible_valable(j, 1, i))
		if not l.is_empty():
			l.sort_custom(func(a, b): return mondes[a]["taille"] * 2 + int(mondes[a]["nature"] == "science") > mondes[b]["taille"] * 2 + int(mondes[b]["nature"] == "science"))
			commander({"j": j, "t": "pouvoir", "k": 1, "monde": l[0]})
	elif pouvoir_pret(j, 3):
		var mieux := -1
		for i in mondes.size():
			if mondes[i]["troupes"] > 25000 and cible_valable(j, 3, i) and (mieux < 0 or porte.get("monde", -1) == i or (mondes[i]["troupes"] > mondes[mieux]["troupes"] and porte.get("monde", -1) != mieux)):
				mieux = i
		if mieux >= 0:
			commander({"j": j, "t": "pouvoir", "k": 3, "monde": mieux})
	elif pouvoir_pret(j, 4) and flottes.any(func(f): return f["j"] == j and f["total"] - f["fait"] > 150000):
		commander({"j": j, "t": "pouvoir", "k": 4})
	elif pouvoir_pret(j, 0) and niv >= 3:
		commander({"j": j, "t": "pouvoir", "k": 0, "monde": miens[0]})

# ---------------------------------------------------------------- sauvegarde

func sauver() -> PackedByteArray:
	return var_to_bytes({"v": VERSION, "rng": rng.state, "graine": rng.seed, "tour": tour, "gagnant": gagnant, "mondes": mondes, "empires": empires, "flottes": flottes, "prochain": _prochain, "porte": porte, "au_sol": au_sol, "rythme": rythme, "debarquement": debarquement, "courants": courants, "rencontre": rencontre, "phare": phare, "zones": zones, "soleil": soleil, "soleil_t": soleil_t})

static func charger(o: PackedByteArray) -> Galaxie:
	var d = bytes_to_var(o)
	if not d is Dictionary or not d.get("v") in [2, VERSION]:
		return null
	var g := Galaxie.new()
	g.rng.seed = d["graine"]
	g.rng.state = d["rng"]
	g.tour = d["tour"]
	g.gagnant = d["gagnant"]
	g.mondes = d["mondes"]
	g.empires = d["empires"]
	g.flottes = d["flottes"]
	g._prochain = d["prochain"]
	g.porte = d["porte"]
	g.au_sol = d["au_sol"]
	g.rythme = d["rythme"]
	g.debarquement = d["debarquement"]
	g.courants = d.get("courants", [])
	g.rencontre = d.get("rencontre", {})
	g.zones = d.get("zones", [])
	g.soleil = d.get("soleil", {})
	g.soleil_t = d.get("soleil_t", 0)
	g.phare = d.get("phare", {})
	for e in g.empires:  # course commencée avant la 0.28
		if not e.has("pages"):
			e["pages"] = []
	return g
