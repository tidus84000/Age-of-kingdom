class_name Ponts
extends RefCounted
## Les ponts : une ligne de travées d'une rive à l'autre. Chaque travée est un bâtiment d'une case.
##
## s.ponts : case -> travée. Une travée finie se marche comme la terre ferme ; un tablier bas arrête les navires.

enum { FIXE, BAS, MOBILE, LEVE }  # Entite.levis : simple pont, tablier d'un pont-levis, partie mobile baissée, levée

static func paliers() -> Array:
	return Donnees.batiments["pont"]["paliers"]

static func palier(age: int) -> int:
	var k := 0
	for i in paliers().size():
		if paliers()[i]["age"] <= age:
			k = i
	return k

static func portee(s: Simulation, j: int) -> int:
	return paliers()[palier(s.joueurs[j]["age"])]["long"]

static func pv_max(s: Simulation, b: Entite) -> int:
	return s.stats[b.joueur]["pont"]["pv"] * int(paliers()[b.palier]["solidite"])

static func bas(b: Entite) -> bool:
	return b.palier < 2 or b.levis != FIXE

static func marchable(b: Entite) -> bool:
	return b.fini and b.pv > 0 and b.levis != LEVE

static func lourd(u: Entite) -> bool:
	## Ni chevaux, ni engins, ni bêtes massives sur de simples troncs.
	var d: Dictionary = Donnees.unites[u.type]
	return d.get("famille", "") in ["montes", "engins"] or d.get("gros", false)

# ---------------------------------------------------------------- tracé

static func travee(s: Simulation, j: int, p: Vector2i, axe: int) -> Dictionary:
	## Le pont droit qui passerait par la case `p`. `motif` : pourquoi il est impossible, vide sinon.
	var v := Vector2i(0, 1) if axe == 1 else Vector2i(1, 0)
	var r := {"cases": [], "manque": [], "rives": [], "axe": axe, "motif": ""}
	if not s.dedans(p) or not s.eau.has(p):
		r["motif"] = "Touche l'eau entre deux rives"
		return r
	var a := p
	while s.eau.has(a - v):
		a -= v
	var q := a
	while s.eau.has(q):
		r["cases"].append(q)
		q += v
	r["rives"] = [a - v, q]
	if not s.dedans(a - v) or not s.dedans(q):
		r["motif"] = "Il faut une rive de chaque côté"
		return r
	for c in r["cases"]:
		var b: Entite = s.ponts.get(c)
		if b == null:
			r["manque"].append(c)
			if s.mers.has(c) and s._mer.is_point_solid(c) and not s.banc_en(c):
				r["motif"] = "Un port est sur le passage"
		elif b.joueur != j:
			r["motif"] = "Le pont d'un autre est sur le passage"
	if r["cases"].size() > portee(s, j):
		r["motif"] = "Trop long : %d cases, %d au plus à cette époque" % [r["cases"].size(), portee(s, j)]
	elif r["motif"] == "" and r["manque"].is_empty():
		r["motif"] = "Ce pont existe déjà"
	for c in r["rives"]:
		if r["motif"] != "":
			break
		if s.grille.is_point_solid(c):
			r["motif"] = "Une des rives est encombrée"
		elif not visitee(s, j, c):
			r["motif"] = "Tu n'as pas encore mis le pied sur les deux rives"
	return r

static func visitee(s: Simulation, j: int, c: Vector2i) -> bool:
	for k in s.joueurs.size():
		if not s.ennemis(j, k) and s.joueurs[k].get("visites", {}).has(s._sols.get(c, 0)):
			return true
	return false

static func explorer(s: Simulation) -> void:
	## Retient les îles où chacun a posé le pied.
	for j in s.joueurs.size():
		if not s.joueurs[j].has("visites"):
			s.joueurs[j]["visites"] = {}
		var vus: Dictionary = s.joueurs[j]["visites"]
		for u in s.unites[j]:
			if u.abri == 0 and Simulation.milieu(u.type) == 0:
				var i: int = s._sols.get(s.case_de(u), 0)
				if i > 0 and not vus.has(i):
					vus[i] = true

static func prix(s: Simulation, j: int, cases: int, levis: bool) -> Dictionary:
	var c: Dictionary = s.cout(j, "pont").duplicate()
	for r in c:
		c[r] *= cases
	if levis:
		for r in Donnees.batiments["pont"]["levis"]["cout"]:
			c[r] = c.get(r, 0) + Donnees.batiments["pont"]["levis"]["cout"][r]
	return c

static func levis_ouvert(s: Simulation, j: int) -> bool:
	return s.joueurs[j]["age"] >= Donnees.batiments["pont"]["levis"]["age"]

static func batir(s: Simulation, j: int, p: Vector2i, axe: int, levis: bool) -> void:
	var t := travee(s, j, p, axe)
	# On complète un pont rompu : la partie mobile n'est posée que si elle manque
	levis = levis and levis_ouvert(s, j)
	if t["motif"] != "" or not s.peut_payer(j, prix(s, j, t["manque"].size(), levis)):
		return
	s._payer(j, prix(s, j, t["manque"].size(), levis))
	var k := palier(s.joueurs[j]["age"])
	var centre: Vector2i = t["cases"][t["cases"].size() / 2]
	for c in t["manque"]:
		var banc := s.banc_en(c)
		if banc:
			banc.quantite = 0  # les poissons s'en vont
			s._morts = true
		var b := s._creer_batiment("pont", j, c.x, c.y, false)
		b.palier = k
		b.sens = axe
		b.levis = FIXE
		b.pv_max = pv_max(s, b)
		b.pv = b.pv_max / 10
		s.ponts[c] = b
	if levis:
		for c in t["cases"]:
			s.ponts[c].levis = MOBILE if c == centre else BAS
	for c in t["cases"]:
		poser(s, c)
	appeler(s, j, 3)
	s.evenements.append({"t": "chantier", "j": j})

static func tablier(s: Simulation, b: Entite) -> Array:
	## Toutes les travées du même pont.
	var v := Vector2i(0, 1) if b.sens == 1 else Vector2i(1, 0)
	var r := [b]
	for d in [-v, v]:
		var p: Vector2i = Vector2i(b.cx, b.cy) + d
		while s.ponts.has(p) and s.ponts[p].joueur == b.joueur:
			r.append(s.ponts[p])
			p += d
	return r

# ---------------------------------------------------------------- vie du pont

static func poser(s: Simulation, c: Vector2i) -> void:
	## Met les cartes de passage en accord avec la travée, ou avec l'eau si elle n'est plus là.
	var b: Entite = s.ponts.get(c)
	var ferme := b == null or not marchable(b)
	ferme = ferme and not s.glaces.has(c)
	s.grille.set_point_solid(c, ferme)
	for q in s._grilles:
		s._grilles[q].set_point_solid(c, (ferme or (q >= Simulation.LOURDES and b.palier == 0)) and (q < Simulation.AMPHIBIES or s.noyee(q, c)))
	if s.mers.has(c):
		var barre := b != null and bas(b) and b.levis != LEVE
		s._mer.set_point_solid(c, barre or (b == null and s.banc_en(c) != null))
		if barre:
			for l in s.unites:
				for u in l:
					if Simulation.milieu(u.type) == 1 and s.case_de(u) == c:
						_ecarter(s, u, s.case_libre_autour(b, c, s._mer))

static func _ecarter(s: Simulation, u: Entite, p: Vector2i) -> void:
	u.x = p.x * Simulation.CASE + Simulation.CASE / 2
	u.y = p.y * Simulation.CASE + Simulation.CASE / 2
	u.chemin = PackedInt32Array()

static func relier(s: Simulation) -> void:
	## Quelles îles ne font plus qu'une ?
	s._liens.clear()
	s._pays_ponts.clear()
	var vus := {}
	for p0 in s.ponts:
		if vus.has(p0) or not marchable(s.ponts[p0]):
			continue
		vus[p0] = true
		var pile := [p0]
		var travees := []
		var terres := {}
		while not pile.is_empty():
			var p: Vector2i = pile.pop_back()
			travees.append(p)
			for v in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				var q: Vector2i = p + v
				if s.ponts.has(q):
					if not vus.has(q) and marchable(s.ponts[q]):
						vus[q] = true
						pile.append(q)
				elif s._sols.has(q):
					terres[_racine(s, s._sols[q])] = true
		var l := terres.keys()
		l.sort()
		for i in range(1, l.size()):
			s._liens[l[i]] = l[0]
		for p in travees:
			s._pays_ponts[p] = l[0] if not l.is_empty() else 0

static func _racine(s: Simulation, i: int) -> int:
	while s._liens.has(i):
		i = s._liens[i]
	return i

static func pays(s: Simulation, p: Vector2i) -> int:
	## Le numéro de la terre où l'on est, ponts compris ; 0 sur l'eau.
	return _racine(s, s._pays_ponts.get(p, s._sols.get(p, 0)))

static func achever(s: Simulation, b: Entite) -> void:
	poser(s, Vector2i(b.cx, b.cy))
	relier(s)
	if tablier(s, b).all(func(x): return x.fini):
		s.evenements.append({"t": "pont", "j": b.joueur, "x": b.x, "y": b.y})

static func tomber(s: Simulation, b: Entite) -> void:
	## La travée s'effondre, avec ceux qui étaient dessus.
	var c := Vector2i(b.cx, b.cy)
	var dessus := marchable_avant(b)
	s.ponts.erase(c)
	poser(s, c)
	relier(s)
	if dessus:
		for l in s.unites:
			for u in l:
				if u.abri == 0 and Simulation.milieu(u.type) == 0 and s.case_de(u) == c:
					u.pv = 0
					s._morts = true

static func marchable_avant(b: Entite) -> bool:
	return b.fini and b.levis != LEVE

static func moderniser(s: Simulation, b: Entite) -> void:
	var l := tablier(s, b)
	var c := prix_modernisation(s, b)
	if c.is_empty() or not s.peut_payer(b.joueur, c):
		return
	s._payer(b.joueur, c)
	var k := palier(s.joueurs[b.joueur]["age"])
	for x in l:
		x.palier = maxi(x.palier, k)
		var m := pv_max(s, x)
		x.pv = maxi(1, x.pv * (m / 100) / maxi(1, x.pv_max / 100))
		x.pv_max = m
		poser(s, Vector2i(x.cx, x.cy))
	s.evenements.append({"t": "pont", "j": b.joueur, "x": b.x, "y": b.y})

static func prix_modernisation(s: Simulation, b: Entite) -> Dictionary:
	## La différence entre le nouveau pont et l'ancien ; vide s'il est déjà au goût du jour.
	var k := palier(s.joueurs[b.joueur]["age"])
	var neuf: Dictionary = s.cout(b.joueur, "pont")
	var total := _somme(paliers()[k]["cout"])
	var c := {}
	for x in tablier(s, b):
		if x.palier < k:
			for r in neuf:
				c[r] = c.get(r, 0) + neuf[r] * 10 * (total - _somme(paliers()[x.palier]["cout"])) / total
	for r in c:
		c[r] = (c[r] + 9) / 10
	return c

static func _somme(c: Dictionary) -> int:
	var n := 0
	for r in c:
		n += int(c[r])
	return n

static func mobile(s: Simulation, b: Entite) -> Entite:
	## La partie qui se lève, ou rien si ce n'est pas un pont-levis.
	for x in tablier(s, b):
		if x.levis >= MOBILE:
			return x
	return null

static func basculer(s: Simulation, b: Entite) -> void:
	var m := mobile(s, b)
	if m == null or not m.fini:
		return
	var c := Vector2i(m.cx, m.cy)
	if m.levis == MOBILE:
		# Personne ne tombe : on recule d'un pas avant la manœuvre
		m.levis = LEVE
		poser(s, c)
		for l in s.unites:
			for u in l:
				if u.abri == 0 and Simulation.milieu(u.type) == 0 and s.case_de(u) == c:
					_ecarter(s, u, s.case_libre_autour(m, c))
	else:
		m.levis = MOBILE
		poser(s, c)
	relier(s)
	s.evenements.append({"t": "levis", "j": m.joueur, "id": m.id, "leve": m.levis == LEVE, "x": m.x, "y": m.y})

# ---------------------------------------------------------------- chantier

static func suivante(s: Simulation, u: Entite) -> Entite:
	## La prochaine travée à portée de ce villageois : on avance case par case depuis la rive.
	var mieux: Entite = null
	var md := 1 << 60
	for b in s.batiments[u.joueur]:
		if b.type == "pont" and not b.fini and _abordable(s, b, pays(s, s.case_de(u))):
			var d := s.distance(u, b)
			if d < md:
				md = d
				mieux = b
	return mieux

static func _abordable(s: Simulation, b: Entite, terre: int) -> bool:
	var v := Vector2i(0, 1) if b.sens == 1 else Vector2i(1, 0)
	for d in [-v, v]:
		var p: Vector2i = Vector2i(b.cx, b.cy) + d
		if s.dedans(p) and not s.grille.is_point_solid(p) and pays(s, p) == terre:
			return true
	return false

static func appeler(s: Simulation, j: int, nb: int) -> void:
	var dispo := []
	for u in s.unites[j]:
		if u.type == "villageois" and u.abri == 0 and not u.etat in [Entite.VERS_CHANTIER, Entite.CONSTRUIT, Entite.MARCHE, Entite.ASSAUT, Entite.VERS_ABRI, Entite.ABRITE, Entite.EMBARQUE]:
			var b := suivante(s, u)
			if b:
				dispo.append([s.distance(u, b), u.id, b.id])
	dispo.sort()
	for x in dispo.slice(0, nb):
		s._envoyer_batir(s.ents[x[1]], s.ents[x[2]])

static func en_chantier(s: Simulation, j: int) -> bool:
	return s.unites[j].any(func(u): return (u.etat == Entite.VERS_CHANTIER or u.etat == Entite.CONSTRUIT) and s.ents.has(u.cible) and s.ents[u.cible].type == "pont")

# ---------------------------------------------------------------- ce que voient les bots

static func possibles(s: Simulation, j: int, depuis: int) -> Array:
	## Tous les ponts à portée entre la terre `depuis` et une autre : [case, axe, longueur, rive d'en face].
	var r := []
	var m := portee(s, j)
	for axe in 2:
		var v := Vector2i(0, 1) if axe == 1 else Vector2i(1, 0)
		for i in s.n:
			var debut := Vector2i(-1, -1)  # dernière case de terre rencontrée
			for k in s.n:
				var p := Vector2i(i, k) if axe == 1 else Vector2i(k, i)
				if s.eau.has(p):
					continue
				var l := (p - debut).x + (p - debut).y - 1
				if debut.x >= 0 and l > 0 and l <= m:
					var a := pays(s, debut)
					var b := pays(s, p)
					if a != b and (a == depuis or b == depuis) and not s.grille.is_point_solid(p) and not s.grille.is_point_solid(debut):
						r.append([debut + v, axe, l, p if a == depuis else debut])
				debut = p
	return r
