class_name Mission
extends RefCounted
## Moteur des missions de campagne. Les missions sont décrites dans data/campagne.json ;
## l'état vit dans `Simulation.mission`, il est donc sauvegardé avec la partie.

const RENFORT := [70, 95, 130]  # taille des vagues ennemies selon la difficulté, en %
const PLUS_TARD := 1 << 30  # vague qui attend qu'un objectif soit rempli
const DIDACTICIEL := -1
const AVANCE := -2  # chapitres avancés du didacticiel : -2, -3 et -4
const CHAPITRES := ["didacticiel", "avance", "manoeuvres", "ouvrages"]
const PAS := 10  # tours entre deux vérifications
# Ordre des dix missions d'avant la 0.9, pour relire les anciennes sauvegardes
const ANCIENNES := ["premier_feu", "nuit_cendre", "route_or", "siege", "carte_perdue", "vapeur", "ligne", "atome", "silence", "etoiles"]

static func donnees(id: int) -> Dictionary:
	return Donnees.campagne[CHAPITRES[-1 - id]] if id < 0 else Donnees.campagne["missions"][id]

static func rang(cle: String) -> int:
	var l: Array = Donnees.campagne["missions"]
	for i in l.size():
		if l[i]["cle"] == cle:
			return i
	return 0

static func moderniser(e: Dictionary) -> void:
	if not e.is_empty() and not e.has("cle"):
		e["cle"] = ANCIENNES[e["id"]]
	if not e.is_empty() and e["id"] >= 0:
		e["id"] = rang(e["cle"])
		# Mission refaite depuis la sauvegarde : les listes retrouvent leur longueur
		var m := donnees(e["id"])
		for x in [["faits", "objectifs", false], ["vagues", "vagues", -1], ["dits", "textes", true]]:
			while e[x[0]].size() < m.get(x[1], []).size():
				e[x[0]].append(x[2])

static func fiche(s: Simulation) -> Dictionary:
	return donnees(s.mission["id"])

static func options(id: int, civ: String, difficulte: int) -> Array:
	## -> [camps, options] à passer à Simulation.nouvelle
	var m := donnees(id)
	var autres: Array = Donnees.civilisations.keys().filter(func(x): return x != civ)
	var camps := []
	for j in m["camps"].size():
		var c: Dictionary = m["camps"][j].duplicate(true)
		c["civ"] = civ if j == 0 else autres[(m.get("rang", id + 1) + j) % autres.size()]
		c["niveau"] = c.get("niveau", 0 if j == 0 else -1)
		if c["niveau"] > 0:
			c["niveau"] = clampi(c["niveau"] + difficulte - 1, 1, 5)
		camps.append(c)
	return [camps, {"taille": m["taille"], "age": m["age"], "mission": id, "difficulte": difficulte, "relief": m.get("relief", "terres")}]

static func preparer(s: Simulation, id: int, difficulte: int) -> void:
	var m := donnees(id)
	s.mission = {"id": id, "cle": m["cle"], "convertis": 0, "tenus": {}, "difficulte": difficulte, "age_max": m.get("age_max", 9), "permis": m.get("permis", []), "faits": [], "bonus": false, "tues": {},
		"vagues": [], "dits": [], "perdu": "", "sans_fusee": not m["objectifs"].any(func(o): return o["type"] == "fusee"), "lieu": Vector2i(-1, -1)}
	for o in m["objectifs"]:
		s.mission["faits"].append(false)
	for v in m.get("vagues", []):
		s.mission["vagues"].append(PLUS_TARD if v.has("apres") or v.has("copie") or v.has("active") else int(v["t"]) * 10)
	for v in m.get("textes", []):
		s.mission["dits"].append(false)
	for j in m["camps"].size():
		var c: Dictionary = m["camps"][j]
		if c.has("stock"):
			s.joueurs[j]["stock"] = c["stock"].duplicate()
		elif j == 0 and c.get("base", "normale") == "aucune":
			s.joueurs[j]["stock"] = [0, 0, 0, 0, 0, 0]  # une troupe en route ne fonde pas de village
		var centre: Vector2i = s.departs[j] + Vector2i(1, 1)
		for x in c.get("batiments", []):
			for i in x[1]:
				_poser(s, j, x[0], centre, 5 if x[0] != "tour" else 7)
		if c.get("rempart", 0) > 0:
			_rempart(s, j, centre, c["rempart"])
		_garnison(s, j, centre, c.get("unites", {}), j != 0)
		for g in c.get("groupes", []):
			_garnison(s, j, Vector2i(g["ou"][0], g["ou"][1]) * s.n / 100, g["unites"], true)
		for g in c.get("postes", []):
			for x in g["batiments"]:
				for i in x[1]:
					_poser(s, j, x[0], Vector2i(g["ou"][0], g["ou"][1]) * s.n / 100, 2 if x[0] != "tour" else 4)
	for x in m.get("decor", []) + ([m["vip"]] if m.has("vip") and m["vip"].has("ou") else []):
		_degager(s, lieu_de(s, x))
	if m.has("vip"):
		var u: Entite = s.ents[_garnison(s, 0, lieu_de(s, m["vip"]) if m["vip"].has("ou") else s.departs[0] + Vector2i(1, 1), {m["vip"]["type"]: 1}, false)[0]]
		_proteger(s, u)
	_viser(s)

# ---------------------------------------------------------------- experte, nuages et stations à copier

static func _degager(s: Simulation, l: Vector2i) -> void:
	## Une clairière autour du lieu, et un passage vers la base si la forêt l'entoure.
	var de: Vector2i = s._places(s.departs[0] + Vector2i(4, 4), 1)[0]
	var r := 2
	while r < 14:
		for g in s.gisements.duplicate():
			if maxi(absi(g.cx - l.x), absi(g.cy - l.y)) <= r:
				s.ents.erase(g.id)
				s.gisements.erase(g)
				s._solidifier(Vector2i(g.cx, g.cy), false)
		if not s.grille.get_id_path(de, s._places(l, 1)[0]).is_empty():
			return
		r += 1

static func _proteger(s: Simulation, u: Entite) -> void:
	## La personne dont dépend la mission : solide, mais elle ne bouge que sur ordre.
	s.mission["vip"] = u.id
	u.pv_max = u.pv_max * int(fiche(s)["vip"]["pv"]) / 100
	u.pv = u.pv_max
	u.consigne = Entite.TENIR
	if fiche(s)["vip"].has("cache"):
		u.abri = u.id

static func vip(s: Simulation) -> Entite:
	return s.ents.get(s.mission.get("vip", 0)) if not s.mission.is_empty() else null

static func nuages(s: Simulation) -> Array:
	## Nuages radioactifs : [x, y, rayon] en millièmes de case. Chacun suit sa boucle, à la même heure pour tous.
	if s.mission.is_empty() or s.mission["id"] < 0 or s.mission.get("vents", false):
		return []
	var r := []
	for x in fiche(s).get("nuages", []):
		var l: Array = x["chemin"]
		var pas: int = int(x["duree"]) * 10 / l.size()
		var t := s.tour % (pas * l.size())
		var a: Array = l[t / pas]
		var b: Array = l[(t / pas + 1) % l.size()]
		var k := t % pas
		r.append([(a[0] * (pas - k) + b[0] * k) * s.n * 10 / pas, (a[1] * (pas - k) + b[1] * k) * s.n * 10 / pas, int(x["rayon"]) * 1000])
	return r

static func dans_nuage(l: Array, x: int, y: int) -> bool:
	return l.any(func(q): return (x - q[0]) * (x - q[0]) + (y - q[1]) * (y - q[1]) <= q[2] * q[2])

static func _irradier(s: Simulation) -> void:
	var l := nuages(s)
	if l.is_empty():
		return
	var touches := 0
	for j in s.unites.size():
		for u in s.unites[j]:
			# En poste, la Cendre porte ses masques ; en marche ou au combat, non
			if u.pv <= 0 or u.abri != 0 or Simulation.milieu(u.type) == 2 or (j != 0 and u.etat == Entite.REPOS) or not dans_nuage(l, u.x, u.y):
				continue
			var part := 15 if s.carac(u).get("famille", "") in ["montes", "engins"] else 30  # un char protège un peu
			u.pv = maxi(0, u.pv - u.pv_max * part / 1000)
			touches += 1 if j == 0 else 0
			if u.pv == 0:
				s._morts = true
	if touches > 0 and s.tour >= s.mission.get("alerte", 0):
		s.mission["alerte"] = s.tour + 80
		s.evenements.append({"t": "irradie", "n": touches})

static func etat_copie(s: Simulation, o: Dictionary) -> String:
	## Ce qui empêche de copier : "" si tout va bien.
	var v := vip(s)
	var l := lieu_de(s, o)
	if v == null or not _pres(v, l, 3):
		return "absente"
	for j in s.adversaires(0):
		if s.unites[j].any(func(u): return s.est_militaire(u) and _pres(u, l, 5)):
			return "ennemis"
	return ""

static func actif(s: Simulation, i: int) -> bool:
	## L'extraction n'arrive qu'une fois tout le reste accompli.
	if fiche(s)["objectifs"][i]["type"] != "extraire":
		return true
	for k in i:
		if not s.mission["faits"][k]:
			return false
	return true

static func lieux(s: Simulation) -> Array:
	## Tous les endroits où il reste à faire.
	if s.mission.is_empty():
		return []
	var r := []
	var l: Array = fiche(s)["objectifs"]
	for i in l.size():
		if l[i]["type"] in ["copier", "extraire"] and not s.mission["faits"][i] and actif(s, i):
			r.append(lieu_de(s, l[i]))
	if r.is_empty() and s.mission.get("lieu", Vector2i(-1, -1)).x >= 0:
		r.append(s.mission["lieu"])
	return r

static func _declencher(s: Simulation, cle: String, i: int) -> void:
	## Vagues et répliques liées au début d'une copie ou à un objectif qui s'ouvre.
	var m := fiche(s)
	for k in m.get("vagues", []).size():
		if s.mission["vagues"][k] == PLUS_TARD and m["vagues"][k].get(cle, -1) == i:
			s.mission["vagues"][k] = s.tour + int(m["vagues"][k]["t"]) * 10
	for k in m.get("textes", []).size():
		if not s.mission["dits"][k] and m["textes"][k].get(cle, -1) == i:
			s.mission["dits"][k] = true
			s.evenements.append({"t": "texte", "qui": m["textes"][k]["qui"], "texte": m["textes"][k]["texte"]})

static func _copier(s: Simulation, m: Dictionary) -> void:
	for i in m["objectifs"].size():
		var o: Dictionary = m["objectifs"][i]
		if s.mission["faits"][i]:
			continue
		if o["type"] == "copier" and etat_copie(s, o) == "":
			var cle := str(o["ou"])
			if not s.mission["tenus"].has(cle):
				_declencher(s, "copie", i)
			s.mission["tenus"][cle] = s.mission["tenus"].get(cle, 0) + PAS
		elif o["type"] == "extraire" and actif(s, i) and not s.mission.has("delai"):
			s.mission["delai"] = s.tour + int(o["delai"]) * 10 if o.has("delai") else PLUS_TARD
			_declencher(s, "active", i)
			if o.has("renfort"):
				_garnison(s, 0, lieu_de(s, o), o["renfort"], false)

static func _recompenser(s: Simulation, o: Dictionary) -> void:
	## Chaque station copiée change la suite : l'ordre compte.
	match o.get("effet", ""):
		"renfort":
			var ids := _garnison(s, 0, lieu_de(s, o), o["unites"], false)
			var l := lieu_de(s, o)
			s.evenements.append({"t": "debarque", "j": 0, "x": l.x * 1000, "y": l.y * 1000, "id": ids[0], "ids": ids, "para": true})
		"tourelles":
			for j in s.adversaires(0):
				for b in s.batiments[j]:
					if b.type == "tour":
						b.panne = PLUS_TARD
		"vents":
			s.mission["vents"] = true

const ACQUIS := ["tuer", "detruire", "tech", "convertir", "vaincre"]  # une fois fait, rien ne peut le reprendre

static func lieu_de(s: Simulation, o: Dictionary) -> Vector2i:
	## Case à atteindre : le foyer d'un allié ("camp") ou un point de la carte en % ("ou").
	if o.has("camp"):
		return s.departs[o["camp"]] + Vector2i(1, 1)
	return Vector2i(o["ou"][0], o["ou"][1]) * s.n / 100

static func _viser(s: Simulation) -> void:
	## La destination affichée est celle du premier trajet qui reste à faire.
	s.mission["lieu"] = Vector2i(-1, -1)
	var l: Array = fiche(s)["objectifs"]
	for i in l.size():
		if l[i]["type"] in ["atteindre", "tenir"] and not s.mission["faits"][i]:
			s.mission["lieu"] = lieu_de(s, l[i])
			return

static func _garnison(s: Simulation, j: int, centre: Vector2i, qui: Dictionary, dosable: bool) -> Array:
	var ids := []
	var types := []
	for t in qui:
		var nb: int = qui[t]
		if dosable and s.ennemis(0, j):
			nb = maxi(1, nb * RENFORT[s.mission["difficulte"]] / 100)
		for i in nb:
			types.append(s.champion_de(j) if t == "champion" else t)
	var places := s._places(centre.clamp(Vector2i.ONE, Vector2i.ONE * (s.n - 2)), types.size())
	var a_flot: Array = s._places(centre, types.size(), s._mer) if s.port_possible() else []
	for i in types.size():
		ids.append(s._creer_unite(types[i], j, a_flot[i] if types[i] in Simulation.MARINE else places[i]).id)
	return ids

static func _poser(s: Simulation, j: int, type: String, centre: Vector2i, rmin: int) -> void:
	var t: int = Donnees.batiments[type]["taille"]
	for r in range(rmin, 16 if type != "port" else s.n / 2):
		var options := []
		for x in range(-r, r + 1):
			for y in ([-r, r] if absi(x) != r else range(-r, r + 1)):
				options.append(Vector2i(centre.x + x - t / 2, centre.y + y - t / 2))
		var debut := s.rng.randi_range(0, options.size() - 1)
		for i in options.size():
			var p: Vector2i = options[(debut + i) % options.size()]
			if s.peut_placer(type, p.x, p.y, 1):
				s._creer_batiment(type, j, p.x, p.y, true)
				return

static func _rempart(s: Simulation, j: int, centre: Vector2i, r: int) -> void:
	## Enceinte carrée ; arbres, roches et eau font office de mur là où il y en a.
	var c := centre.clamp(Vector2i.ONE * (r + 1), Vector2i.ONE * (s.n - r - 2))
	for cote in 4:
		var ouverte := false
		for k in range(0, 2 * r + 1):
			# On part du milieu du côté, pour y placer la porte
			var d := (k + 1) / 2 * (1 if k % 2 == 0 else -1)
			var p: Vector2i = c + [Vector2i(d, -r), Vector2i(r, d), Vector2i(d, r), Vector2i(-r, d)][cote]
			if not s.peut_placer("mur", p.x, p.y):
				continue
			s._creer_batiment("mur" if ouverte or k > r else "porte", j, p.x, p.y, true)
			ouverte = true

# ---------------------------------------------------------------- déroulement

static func compter(s: Simulation, e: Entite) -> void:
	var quoi := "champion" if s.carac(e).get("champion", false) else e.type
	var cle := quoi if e.joueur < 0 else "%s_%d" % [quoi, e.joueur]
	s.mission["tues"][cle] = s.mission["tues"].get(cle, 0) + 1

static func verifier(s: Simulation) -> void:
	var m := fiche(s)
	var e := s.mission
	if m.has("vip"):
		if not s.mission.has("vip") and not s.unites[0].is_empty():
			_proteger(s, s.unites[0][0])  # partie commencée avant que la mission soit refaite
		var cache: int = m["vip"].get("cache", -1)
		var v := vip(s)
		if cache >= 0 and v:  # enfermé dans sa capsule, hors d'atteinte, tant qu'on ne l'a pas rejoint
			if not s.mission["faits"][cache]:
				v.abri = v.id
			elif v.abri == v.id:
				v.abri = 0
		_copier(s, m)
		_irradier(s)
	if m.get("brouillage", false):  # les centres de la Cendre grillent ce qui approche
		for b in s.batiments[1]:
			if b.type == "serveur" and b.fini and b.pv > 0 and b.recharge == 0 and b.panne <= s.tour:
				for u in s.unites[0]:
					if u.pv > 0 and u.brouille <= s.tour and s.electronique(u) and s.distance(b, u) <= 9000:
						s._impulsion(1, b, Vector2i(u.x, u.y), true)
						break
	_tenir(s, m)
	# Vagues d'assaut
	for i in e["vagues"].size():
		if e["vagues"][i] >= 0 and s.tour >= e["vagues"][i]:
			var v: Dictionary = m["vagues"][i]
			e["vagues"][i] = s.tour + int(v["chaque"]) * 10 if v.has("chaque") else -1
			_lancer_vague(s, v)
	# Dialogues
	var textes: Array = m.get("textes", [])
	for i in textes.size():
		if not e["dits"][i]:
			var x: Dictionary = textes[i]
			if (x.has("t") and s.tour >= int(x["t"]) * 10) or (x.has("apres") and e["faits"][x["apres"]]):
				e["dits"][i] = true
				s.evenements.append({"t": "texte", "qui": x["qui"], "texte": x["texte"]})
	# Objectifs
	var tous := true
	for i in m["objectifs"].size():
		var o: Dictionary = m["objectifs"][i]
		var a := avancement(s, o)
		var ok: bool = a[0] >= a[1]
		# Un objectif de réserve ou de durée peut se reperdre, pas les autres
		if not ok and e["faits"][i] and (o["type"] != "stock" or o.get("garde", false)):
			ok = true
		if ok and not e["faits"][i]:
			s.evenements.append({"t": "objectif", "i": i})
		var neuf: bool = ok and not e["faits"][i]
		e["faits"][i] = ok
		if neuf and o["type"] in ["atteindre", "tenir"]:
			_viser(s)
		if neuf:
			_recompenser(s, o)
		if neuf:
			for k in e["vagues"].size():
				if e["vagues"][k] == PLUS_TARD and m["vagues"][k].get("apres", -1) == i:
					e["vagues"][k] = s.tour + int(m["vagues"][k]["t"]) * 10
		tous = tous and ok
	if m.has("bonus") and not e["bonus"]:
		var ab := avancement(s, m["bonus"])
		var tenu: bool = ab[0] >= ab[1]
		if not m["bonus"].get("fin", false) or tous or m["bonus"]["type"] in ACQUIS:
			e["bonus"] = tenu
			if tenu:
				s.evenements.append({"t": "bonus", "tenu": true, "fin": tous})
		elif tenu != e.get("voie", tenu):
			# « Garder dix guerriers » : on prévient quand c'est en passe d'être gagné, ou perdu
			s.evenements.append({"t": "bonus_voie", "tenu": tenu})
		e["voie"] = tenu
	# Défaites
	if e["perdu"] == "":
		if m["camps"][0].get("base", "normale") != "aucune":
			if s.nombre(0, "foyer") == 0:
				e["perdu"] = "Ton foyer est tombé."
		elif s.unites[0].is_empty():
			e["perdu"] = "Il ne reste plus personne."
		for x in m.get("echecs", []):
			if x["type"] == "perte" and s.nombre(0, x["quoi"]) < x.get("n", 1):
				e["perdu"] = x["texte"]
			elif x["type"] == "temps" and s.tour > int(x["n"]) * 10 and not tous:
				e["perdu"] = x["texte"]
			elif x["type"] == "vip" and (vip(s) == null or vip(s).pv <= 0):
				e["perdu"] = x["texte"]
			elif x["type"] == "delai" and s.tour > e.get("delai", PLUS_TARD) and not tous:
				e["perdu"] = x["texte"]
	_eliminer(s)
	if e["perdu"] != "":
		s.gagnant = -1
	elif tous and s.gagnant == -2:
		s.gagnant = 0

static func _pres(u: Entite, l: Vector2i, r: int) -> bool:
	return maxi(absi(u.x / 1000 - l.x), absi(u.y / 1000 - l.y)) <= r

static func _tenir(s: Simulation, m: Dictionary) -> void:
	## Le temps ne compte que si l'on est sur place et que l'ennemi n'y est plus.
	for i in m["objectifs"].size():
		var o: Dictionary = m["objectifs"][i]
		if o["type"] != "tenir" or s.mission["faits"][i] or lieu_de(s, o) != s.mission["lieu"]:
			continue
		var l: Vector2i = s.mission["lieu"]
		var present := func(j: int) -> bool: return s.unites[j].any(func(u): return s.est_militaire(u) and _pres(u, l, 5))
		if present.call(0) and not s.adversaires(0).any(present):
			var cle := str(o["ou"])
			s.mission["tenus"][cle] = s.mission["tenus"].get(cle, 0) + PAS

static func _eliminer(s: Simulation) -> void:
	## Un bot sans foyer est vaincu ; les autres camps le sont quand il ne leur reste rien.
	if s.mission["id"] < 0:
		return
	for j in range(1, s.joueurs.size()):
		if s.joueurs[j]["elimine"]:
			continue
		var fini: bool = s.nombre(j, "foyer") == 0 if s.joueurs[j]["niveau"] > 0 else s.unites[j].is_empty() and s.batiments[j].is_empty() and s.tour > 100
		if fini and not (s.joueurs[j]["niveau"] < 0 and s.mission["vagues"].any(func(v): return v >= 0)):
			s.joueurs[j]["elimine"] = true
			for l in [s.unites[j], s.batiments[j]]:
				for u in l:
					u.pv = 0
			s._morts = true
			s.evenements.append({"t": "elimine", "j": j})

static func _lancer_vague(s: Simulation, v: Dictionary) -> void:
	var j: int = v["de"]
	var ou: Vector2i = Vector2i(v["ou"][0], v["ou"][1]) * s.n / 100 if v.has("ou") else s.departs[j] + Vector2i(1, 1)
	if v.has("pres"):  # ils débarquent tout près de ce camp, et c'est lui qu'ils visent
		ou = s.departs[v["pres"]] + Vector2i(1, 1) + Vector2i(7 if s.departs[v["pres"]].x < s.n / 2 else -7, 0)
	if s.unites[j].size() > 90:
		return
	var ids := _garnison(s, j, ou, v["unites"], true)
	var but: Vector2i = s.departs[0] + Vector2i(1, 1)
	if v.has("pres"):
		but = s.departs[v["pres"]] + Vector2i(1, 1)
	if (s.batiments[0].is_empty() or v.get("but", "") == "vip") and not s.unites[0].is_empty():
		but = s.case_de(vip(s) if vip(s) else s.unites[0][0])  # pas de base : on poursuit la troupe
	s._deplacer_groupe(j, ids, but * 1000 + Vector2i(500, 500), Entite.ASSAUT)
	s.evenements.append({"t": "vague", "j": j, "x": ou.x * 1000, "y": ou.y * 1000})

static func paree(s: Simulation) -> bool:
	## Tout est-il prêt pour le décollage ? Chaque étape avant la dernière doit être faite.
	var l: Array = fiche(s)["objectifs"]
	for i in l.size():
		if l[i]["type"] != "fusee" and not s.mission["faits"][i]:
			return false
	return true

static func avancement(s: Simulation, o: Dictionary) -> Array:
	## [où on en est, ce qu'il faut]
	var n: int = o.get("n", 1)
	match o["type"]:
		"stock": return [mini(n, s.joueurs[0]["stock"][Donnees.ressources["ordre"].find(o["quoi"])]), n]
		"nombre": return [mini(n, s.nombre(0, s.champion_de(0) if o["quoi"] == "champion" else o["quoi"], true) if o["quoi"] != "unique" else s.uniques_de(0).reduce(func(a, x): return a + s.nombre(0, x, true), 0)), n]
		"convertir": return [mini(n, s.mission.get("convertis", 0)), n]
		"abri": return [mini(n, s.unites[0].filter(func(u): return u.type == "villageois" and u.abri > 0).size()), n]
		"consigne":
			var c: int = Entite.PATROUILLE if o["quoi"] == "patrouille" else Entite.PROTEGE
			return [mini(n, s.unites[0].filter(func(u): return u.consigne == c).size()), n]
		"levis", "leve":  # un pont-levis complet ; puis levé par le joueur
			var bons: Array = s.batiments[0].filter(func(b): return b.type == "pont" and b.fini and (b.levis == Ponts.LEVE or (o["type"] == "levis" and b.levis == Ponts.MOBILE)) and Ponts.tablier(s, b).all(func(x): return x.fini))
			return [mini(n, bons.size()), n]
		"pirater": return [mini(n, s.mission.get("pirates", 0)), n]
		"tech": return [mini(n, s.joueurs[0]["techs"].size()), n]
		"extraire":
			var ilin := vip(s)
			return [1 if ilin and s.mission.has("delai") and _pres(ilin, lieu_de(s, o), o.get("rayon", 3)) else 0, 1]
		"tenir", "copier": return [mini(n, s.mission["tenus"].get(str(o["ou"]), 0) / 10), n]
		"guerriers": return [mini(n, s.unites[0].filter(func(u): return s.est_militaire(u)).size()), n]
		"tuer":
			var total := 0
			for q in (o["quoi"] if o["quoi"] is Array else [o["quoi"]]):
				total += s.mission["tues"].get(q, 0)
			return [mini(n, total), n]
		"age": return [1 if s.joueurs[0]["age"] >= n else 0, 1]
		"survivre": return [mini(n, s.tour / 10), n]
		"detruire": return [1 if s.tour > 20 and s.nombre(o["joueur"], o["quoi"]) == 0 else 0, 1]
		"vaincre":
			var reste := range(1, s.joueurs.size()).filter(func(j): return s.ennemis(0, j) and not s.joueurs[j]["elimine"]).size()
			var total := range(1, s.joueurs.size()).filter(func(j): return s.ennemis(0, j)).size()
			n = o.get("n", total)
			return [mini(n, total - reste), n]
		"allie": return [1 if not s.joueurs[o["joueur"]]["elimine"] else 0, 1]
		"equipage":  # des colons installés dans la fusée
			var bord: Array = s.batiments[0].filter(func(b): return b.type == "fusee" and b.fini)
			return [0 if bord.is_empty() else mini(n, s.abrites(bord[0])), n]
		"fusee": return [1 if s.gagnant == 0 else 0, 1]
		"atteindre":
			var l := lieu_de(s, o)
			if l != s.mission["lieu"]:
				return [0, n]  # chaque étape en son temps
			var ici := 0
			for u in s.unites[0]:
				if (u.type == o["quoi"] or (o["quoi"] == "guerriers" and s.est_militaire(u) and Simulation.milieu(u.type) == 0)) and u.abri == 0 and _pres(u, l, o.get("rayon", 4)):
					ici += 1
			return [mini(n, ici), n]
	return [0, 1]

static func etoiles(s: Simulation) -> int:
	return 1 + (1 if s.mission["bonus"] else 0) + (1 if s.tour <= int(fiche(s)["temps_or"]) * 10 else 0)
