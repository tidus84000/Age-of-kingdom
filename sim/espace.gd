class_name Espace
extends RefCounted
## Ce que savent faire les unités d'après la fusée : creuser, protéger, geler l'eau, bondir, leurrer, attirer, ouvrir des portes.
## Chaque pouvoir est décrit par « pouvoir » dans data/unites.json. Tout est en entiers : les parties en réseau restent identiques.

enum { ORDINAIRE, CONVERSION, SOUS_TERRE, BOND }  # Entite.mode

const DESSOUS := 999999999  # valeur d'`abri` sous terre : ni visible, ni visable
const VITESSE_FOREUR := 130
const VITESSE_BOND := 500
const TREMBLE := 30  # tours où le sol tremble avant la sortie
const DOME := 2800
const ABSORBE := 65  # part des dégâts que le dôme prend pour lui
const DOME_TOMBE := 150
const GLACE_DUREE := 600
const LEURRES := 6
const LEURRE_DUREE := 300
const PUITS := 3500
const PUITS_DUREE := 55
const PORTE_ATTENTE := 30
const PORTE_DUREE := 400
const PORTE_LOIN := 9000  # pas de porte plus près d'un foyer ennemi

static func pouvoir(u: Entite) -> Dictionary:
	return Donnees.unites[u.type].get("pouvoir", {})

static func pret(s: Simulation, u: Entite) -> bool:
	return u.abri == 0 and u.mode < SOUS_TERRE and u.pret <= s.tour and u.brouille <= s.tour and u.pv > 0

static func _case(p: Vector2i) -> Vector2i:
	return Vector2i(p.x * 1000 + 500, p.y * 1000 + 500)

static func _portee(u: Entite, p: Vector2i) -> Vector2i:
	## Le point visé, ramené à la portée du pouvoir.
	var r: int = pouvoir(u)["portee"] * 1000
	var d := p - Vector2i(u.x, u.y)
	var m := maxi(absi(d.x), absi(d.y))
	return p if m <= r else Vector2i(u.x, u.y) + d * r / m

# ---------------------------------------------------------------- ordres

static func geste(s: Simulation, j: int, c: Dictionary) -> void:
	var gens: Array = s._mes_unites(j, c["ids"])
	var p := Vector2i(c["x"], c["y"]).clamp(Vector2i.ZERO, Vector2i.ONE * (s.n * 1000 - 1))
	var prets := gens.filter(func(u): return pouvoir(u).get("quoi", "") == c["quoi"] and pret(s, u))
	if prets.is_empty():
		return
	match c["quoi"]:
		"creuser", "bondir":
			var but := _portee(prets[0], p)
			var places: Array = s._places(but / 1000, prets.size())
			for i in prets.size():
				partir(s, prets[i], places[i])
		"leurrer":
			for u in prets:
				leurrer(s, u)
		"ouvrir":
			ouvrir(s, j, prets[0], p, gens)

static func partir(s: Simulation, u: Entite, but: Vector2i) -> void:
	## Sous terre pour un foreur, dans les airs pour un sauteur.
	Economie.quitter(s, u)
	var sol := u.type == "foreur"
	u.mode = SOUS_TERRE if sol else BOND
	u.mode_t = 0
	u.prise = Vector2i(u.x, u.y)
	u.dest = _case(but)
	u.cible = 0
	u.chemin = PackedInt32Array()
	u.consigne = Entite.LIBRE
	u.etat = Entite.REPOS
	if sol:
		u.abri = DESSOUS
	s.evenements.append({"t": "geste", "quoi": "creuse" if sol else "bond", "j": u.joueur, "id": u.id, "x": u.x, "y": u.y})

static func bouger(s: Simulation, u: Entite) -> void:
	var d := u.dest - Vector2i(u.x, u.y)
	var m := s._racine(d.x * d.x + d.y * d.y)
	var v := VITESSE_FOREUR if u.mode == SOUS_TERRE else VITESSE_BOND
	if m > v:
		u.x += d.x * v / m
		u.y += d.y * v / m
		return
	u.x = u.dest.x
	u.y = u.dest.y
	if u.mode == SOUS_TERRE:
		if u.mode_t == 0:
			u.mode_t = s.tour + TREMBLE
			s.evenements.append({"t": "geste", "quoi": "tremble", "j": u.joueur, "id": u.id, "x": u.x, "y": u.y})
		if s.tour < u.mode_t:
			return
	var sol := u.mode == SOUS_TERRE
	var p: Vector2i = s._places(s.case_de(u), 1)[0]  # l'endroit a pu se remplir entre-temps
	u.x = p.x * 1000 + 500
	u.y = p.y * 1000 + 500
	u.dest = Vector2i(u.x, u.y)
	u.abri = 0
	u.mode = ORDINAIRE
	u.pret = s.tour + pouvoir(u)["attente"]
	s.evenements.append({"t": "geste", "quoi": "jaillit" if sol else "atterrit", "j": u.joueur, "id": u.id, "x": u.x, "y": u.y})
	for a in s.adversaires(u.joueur):  # ceux qui étaient dessus ou dessous
		for v2 in s.unites[a]:
			if v2.pv > 0 and v2.abri == 0 and Simulation.milieu(v2.type) == 0 and s.distance(u, v2) <= 1700:
				v2.pv -= maxi(1, s.carac(u)["attaque"] * (100 - s.carac(v2).get("armure", 0)) / 100)
				v2.vu_t = s.tour
				v2.recharge += 8
				if v2.pv <= 0:
					s._morts = true
					s.joueurs[u.joueur]["bilan"]["tues"] += 1
	if sol:
		s._debarquer_ici(u)

# ---------------------------------------------------------------- dômes de protection

static func capacite(s: Simulation, u: Entite) -> int:
	return s.stats[u.joueur][u.type]["pv"] * 200

static func dome_actif(s: Simulation, u: Entite) -> bool:
	return u.charge > 0 and u.mode_t <= s.tour and u.abri == 0 and u.pv > 0 and u.brouille <= s.tour

static func proteger(s: Simulation, a: Entite, v: Entite, degats: int) -> int:
	## Un tir venu de l'extérieur perd de sa force ; qui est entré sous le dôme frappe normalement.
	if v.joueur < 0 or v.genre != Entite.UNITE:
		return degats
	for p in s.porteurs:
		if s.ennemis(v.joueur, p.joueur) or not dome_actif(s, p) or s.distance(p, v) > DOME or s.distance(p, a) <= DOME:
			continue
		var pris := mini(p.charge, degats * ABSORBE / 100)
		p.charge -= pris
		p.vu_t = s.tour
		if p.charge <= 0:
			p.mode_t = s.tour + DOME_TOMBE
			s.evenements.append({"t": "geste", "quoi": "dome_tombe", "j": p.joueur, "id": p.id, "x": p.x, "y": p.y})
		return degats - pris
	return degats

# ---------------------------------------------------------------- glace

static func geler(s: Simulation, u: Entite) -> void:
	var c := s.case_de(u)
	for x in range(-1, 2):
		for y in range(-1, 2):
			var p := c + Vector2i(x, y)
			if not s.eau.has(p) or s.ponts.has(p):
				continue
			if s.glaces.has(p):
				s.glaces[p] = maxi(s.glaces[p], s.tour + GLACE_DUREE)
				continue
			if s.mers.has(p) and s._mer.is_point_solid(p):
				continue  # un port, une plateforme, un banc de poissons
			if s.unites.any(func(l): return l.any(func(v): return v.type in Simulation.MARINE and s.case_de(v) == p)):
				continue
			s.glaces[p] = s.tour + GLACE_DUREE
			figer(s, p)

static func figer(s: Simulation, p: Vector2i) -> void:
	s.grille.set_point_solid(p, false)
	for q in s._grilles:
		s._grilles[q].set_point_solid(p, false)
	if s.mers.has(p):
		s._mer.set_point_solid(p, true)

static func fondre(s: Simulation) -> void:
	var dessus := {}
	for l in s.unites:
		for u in l:
			if u.abri == 0 and Simulation.milieu(u.type) == 0:
				dessus[s.case_de(u)] = true
	for p in s.glaces.keys():
		if s.glaces[p] > s.tour:
			continue
		if dessus.has(p):
			s.glaces[p] = s.tour + 50  # elle tient tant qu'il y a quelqu'un dessus
			continue
		s.glaces.erase(p)
		if s.mers.has(p):
			s._mer.set_point_solid(p, false)
		if s.ponts.has(p):
			Ponts.poser(s, p)
			continue
		s.grille.set_point_solid(p, true)
		for q in s._grilles:
			s._grilles[q].set_point_solid(p, s.noyee(q, p))

static func voie_en_vue(s: Simulation, u: Entite) -> bool:
	## Une troupe arrêtée par l'eau attend le marcheur des glaces qui lui ouvre la route.
	if u.joueur < 0 or s.eau.is_empty() or u.type == "glacier" or Simulation.milieu(u.type) != 0 or not u.etat in [Entite.MARCHE, Entite.ASSAUT]:
		return false
	for g in s.unites[u.joueur]:
		if g.type == "glacier" and g.pv > 0 and g.abri == 0 and g.etat in [Entite.MARCHE, Entite.ASSAUT] and s.distance(g, u) < 14000 and (s.eau.has(s.case_de(g)) or not g.chemin.is_empty()):
			return true
	return false

# ---------------------------------------------------------------- leurres

static func leurrer(s: Simulation, u: Entite) -> void:
	var l := []
	for v in s.unites[u.joueur]:
		if copiable(s, v) and s.distance(u, v) < 7000:
			l.append([s.distance(u, v), v.id])
	l.sort()
	if l.is_empty():
		return
	var i := 0
	for k in LEURRES:
		var v: Entite = s.ents[l[k % l.size()][1]]
		var p: Vector2i = s._places(s.case_de(v), 6)[2 + k % 4]
		var x := s._creer_unite(v.type, u.joueur, p)
		x.leurre = s.tour + LEURRE_DUREE
		x.charge = 0  # l'image d'un porte-bouclier ne protège personne
		x.etat = v.etat if v.etat in [Entite.ASSAUT, Entite.ATTAQUE] else Entite.REPOS
		x.cible = v.cible if x.etat == Entite.ATTAQUE else 0
		x.dest = v.dest if x.etat != Entite.REPOS else Vector2i(x.x, x.y)
		i += 1
	u.pret = s.tour + pouvoir(u)["attente"]
	s.evenements.append({"t": "geste", "quoi": "mirage", "j": u.joueur, "id": u.id, "x": u.x, "y": u.y})

static func copiable(s: Simulation, v: Entite) -> bool:
	return s.est_militaire(v) and Simulation.milieu(v.type) == 0 and v.leurre == 0 and v.abri == 0 and v.pv > 0 and v.mode < SOUS_TERRE \
		and not v.type in ["mirage", "heros"] and not v.type in Simulation.COMPTEES and not s.carac(v).get("champion", false)

# ---------------------------------------------------------------- gravité

static func tisser(s: Simulation, u: Entite) -> void:
	## Attire en un point la troupe ennemie la plus proche. Seul s'il peut, sur ordre s'il le faut.
	if u.etat == Entite.MARCHE:
		u.cible = 0
		if s._avancer(u) and not s._insister(u):
			u.etat = Entite.REPOS
			u.dest = Vector2i(u.x, u.y)
		return
	var v: Entite = s.ents.get(u.cible)
	if u.cible != 0 and (v == null or v.pv <= 0 or v.abri > 0 or not s.ennemis(u.joueur, v.joueur)):
		u.cible = 0
		u.chemin = PackedInt32Array()
		if u.etat == Entite.ATTAQUE:
			u.etat = Entite.REPOS
			u.dest = Vector2i(u.x, u.y)
		v = null
	if v == null and (s.tour + u.id) % 4 == 0:
		v = s._ennemi_proche(u, s.vision(u) * 1000, false)
		if v and Simulation.milieu(v.type) == 0:
			u.cible = v.id
			u.chemin = PackedInt32Array()
		else:
			v = null
	if v == null:
		if not u.chemin.is_empty():
			if s._avancer(u):
				u.chemin = PackedInt32Array()
		elif u.etat == Entite.ASSAUT:
			if maxi(absi(u.dest.x - u.x), absi(u.dest.y - u.y)) < 1500 or not s._tracer(u, u.dest / 1000):
				u.etat = Entite.REPOS
		return
	if s.distance(u, v) > s.carac(u)["portee"]:
		if u.chemin.is_empty() or (s.tour + u.id) % 10 == 0:
			s._tracer(u, s.case_de(v))
		if s._avancer(u):
			u.chemin = PackedInt32Array()
		return
	u.chemin = PackedInt32Array()
	if u.pret <= s.tour:
		u.pret = s.tour + pouvoir(u)["attente"]
		u.recharge = 14
		s.puits.append([u.joueur, v.x, v.y, s.tour + PUITS_DUREE])
		s.evenements.append({"t": "geste", "quoi": "puits", "j": u.joueur, "id": u.id, "x": v.x, "y": v.y})

static func attirer(s: Simulation) -> void:
	s.puits = s.puits.filter(func(p): return p[3] > s.tour)
	for p in s.puits:
		for j in s.adversaires(p[0]):
			for u in s.unites[j]:
				if u.pv <= 0 or u.abri > 0 or u.mode >= SOUS_TERRE or Simulation.milieu(u.type) != 0:
					continue
				var d := Vector2i(p[1] - u.x, p[2] - u.y)
				var m := s._racine(d.x * d.x + d.y * d.y)
				if m > PUITS or m < 600:
					continue
				var f := 25 if s.carac(u).get("champion", false) or u.type == "titan" else (55 if s.carac(u).get("gros", false) else 110)
				s._pousser(u, d.x * f / m, d.y * f / m)

static func englue(s: Simulation, u: Entite) -> bool:
	for p in s.puits:
		if absi(p[1] - u.x) <= PUITS and absi(p[2] - u.y) <= PUITS and u.joueur >= 0 and s.ennemis(p[0], u.joueur):
			return true
	return false

# ---------------------------------------------------------------- portes

static func ouvrir(s: Simulation, j: int, u: Entite, p: Vector2i, gens: Array) -> void:
	for a in s.adversaires(j):
		for b in s.batiments[a]:
			if b.type == "foyer" and maxi(absi(b.x - p.x), absi(b.y - p.y)) < PORTE_LOIN:
				s.evenements.append({"t": "geste", "quoi": "porte_non", "j": j, "id": u.id, "x": p.x, "y": p.y})
				return
	var a_: Vector2i = _case(s._places(s.case_de(u) + Vector2i(1, 1), 3)[2])
	var b_: Vector2i = _case(s._places(p / 1000, 1)[0])
	s.portails = s.portails.filter(func(x): return x[7] != u.id)
	s.portails.append([j, a_.x, a_.y, b_.x, b_.y, s.tour + PORTE_ATTENTE, s.tour + PORTE_ATTENTE + PORTE_DUREE, u.id])
	u.pret = s.tour + pouvoir(u)["attente"]
	s.evenements.append({"t": "geste", "quoi": "porte", "j": j, "id": u.id, "x": a_.x, "y": a_.y, "x2": b_.x, "y2": b_.y})
	var suite := gens.filter(func(v): return v.id != u.id and Simulation.milieu(v.type) == 0 and v.abri == 0 and v.mode < SOUS_TERRE).map(func(v): return v.id)
	if not suite.is_empty():
		s._deplacer_groupe(j, suite, a_, Entite.MARCHE)
		for i in suite:
			s.ents[i].prise = Vector2i(u.id, s.tour + PORTE_ATTENTE + PORTE_DUREE)  # ils passeront, même arrivés avant l'ouverture

static func passer(s: Simulation) -> void:
	## Une unité tous les deux tours à chaque bout. Il faut vouloir aller vers la porte pour la franchir.
	s.portails = s.portails.filter(func(p): return p[6] > s.tour and s.ents.has(p[7]) and s.ents[p[7]].pv > 0)
	for p in s.portails:
		if p[5] > s.tour:
			continue
		var bouts := [Vector2i(p[1], p[2]), Vector2i(p[3], p[4])]
		for k in 2:
			var ici: Vector2i = bouts[k]
			var la: Vector2i = bouts[1 - k]
			var fait := false
			for j in s.joueurs.size():
				if fait or s.ennemis(p[0], j):
					continue
				for u in s.unites[j]:
					if u.pv > 0 and u.abri == 0 and u.mode < SOUS_TERRE and (u.etat in [Entite.MARCHE, Entite.ASSAUT] or (u.etat == Entite.REPOS and u.prise == Vector2i(p[7], p[6]))) and Simulation.milieu(u.type) == 0 \
							and maxi(absi(u.x - ici.x), absi(u.y - ici.y)) <= 3200 and maxi(absi(u.dest.x - ici.x), absi(u.dest.y - ici.y)) <= 5000:
						var q: Vector2i = s._places(la / 1000, 14)[1 + s.tour / 2 % 13]
						s.evenements.append({"t": "geste", "quoi": "passe", "j": j, "id": u.id, "x": u.x, "y": u.y, "x2": la.x, "y2": la.y})
						u.x = q.x * 1000 + 500
						u.y = q.y * 1000 + 500
						u.px = u.x
						u.py = u.y
						u.chemin = PackedInt32Array()
						u.etat = Entite.REPOS
						u.cible = 0
						u.prise = Vector2i.ZERO
						u.dest = Vector2i(u.x, u.y)
						fait = true
						break

# ---------------------------------------------------------------- à chaque tour

static func veiller(s: Simulation) -> void:
	s.porteurs.clear()
	for l in s.unites:
		for u in l:
			match u.type:
				"bouclier":
					s.porteurs.append(u)
					if u.leurre == 0 and s.tour % 10 == 0 and s.tour - u.vu_t > 50 and u.mode_t <= s.tour:
						u.charge = mini(capacite(s, u), u.charge + capacite(s, u) / 20)
				"glacier":
					if (s.tour + u.id) % 3 == 0 and u.abri == 0 and u.pv > 0:
						geler(s, u)
				"mirage":
					if (s.tour + u.id) % 10 == 0 and u.leurre == 0 and pret(s, u) and u.etat != Entite.MARCHE:
						var v := s._ennemi_proche(u, 9000, false)
						if v and v.type != "villageois":
							leurrer(s, u)
	if not s.glaces.is_empty() and s.tour % 10 == 3:
		fondre(s)
	if not s.puits.is_empty():
		attirer(s)
	if not s.portails.is_empty() and s.tour % 2 == 0:
		passer(s)
