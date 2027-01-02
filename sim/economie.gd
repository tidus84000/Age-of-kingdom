class_name Economie
extends RefCounted
## Mines, derricks, plateformes, fonderies, commerce, butin, épaves et trésors.

const EXPLOITATIONS := {"mine": ["rocher", "minerai", "filon"], "derrick": ["petrole"], "plateforme": ["nappe"]}
const RELAIS := {"charrette": "marche", "marchand": "port"}  # entre quels bâtiments l'on commerce
const SANS_BRAS := ["poisson", "nappe", "coffre", "flottant", "matiere"]  # ce qu'aucun villageois ne récolte
const MINEURS := 5  # par mine
const BOISEE := 20  # une galerie bien tenue rend un peu mieux que la surface, en pour cent
const FILON := 72  # l'or se creuse moins vite que le reste, en pour cent
const GALERIE := 3000  # une fois son gisement épuisé, la mine gagne le voisin
const ROUTE_MIN := 8000
const PORTEE_COFFRE := 1600
const TRESOR := 150
const RESERVE := 100  # la fonderie n'entame jamais ce fond de bois et de pierre
const DEBRIS_BOIS := 60  # à partir de ce prix en bois, une machine ou un navire laisse des débris
const DEBRIS_PRES := 8000  # un bateau de pêche se détourne jusque-là pour du bois flottant
const EPAVE_AGE := 5
const EPAVE_PART := 35  # part du prix en métal que l'on récupère

# ---------------------------------------------------------------- gisements

static func gisement_en(s: Simulation, p: Vector2i) -> Entite:
	for g in s.gisements:
		if g.cx == p.x and g.cy == p.y and g.quantite > 0:
			return g
	return null

static func couverts(s: Simulation, type: String, cx: int, cy: int) -> Array:
	## Les gisements sous l'emprise du bâtiment. Vide si l'endroit ne convient pas.
	var t: int = Donnees.batiments[type]["taille"]
	var mer := type == "plateforme"
	var r := []
	for x in range(cx, cx + t):
		for y in range(cy, cy + t):
			var p := Vector2i(x, y)
			if not s.dedans(p) or s.ponts.has(p) or s.pieges.has(p) or (mer and not s.mers.has(p)):
				return []
			if not (s._mer if mer else s.grille).is_point_solid(p):
				continue
			var g := gisement_en(s, p)
			if g == null or not g.type in EXPLOITATIONS[type] or (not r.is_empty() and r[0].type != g.type):
				return []
			r.append(g)
	return r

static func metier(g: Entite) -> int:
	## La ressource que l'on tire d'un gisement ou d'une mine ; les champs nourrissent.
	if g.genre == Entite.GISEMENT:
		return Simulation._metier_de(g)
	return Donnees.ressources["ordre"].find(Donnees.ressources["gisements"][g.espece]["donne"]) if g.espece != "" else 0

static func absorber(s: Simulation, b: Entite, g: Entite) -> void:
	## Le gisement passe dans la réserve du bâtiment et libère sa case.
	b.espece = g.type
	b.quantite += g.quantite
	b.pourri = b.quantite  # la réserve pleine, pour la jauge
	g.quantite = 0
	s.ents.erase(g.id)
	s.gisements.erase(g)
	s._solidifier(Vector2i(g.cx, g.cy), false)
	s.evenements.append({"t": "vide", "id": g.id, "pourri": 0})
	for j in s._proches.size():
		s._proches[j] = {}

static func rendre(s: Simulation, b: Entite) -> void:
	## Mine ou derrick détruit : ce qui restait dans le sol y est toujours.
	if EXPLOITATIONS.has(b.type) and b.quantite > 0:
		var g := s._creer(Entite.GISEMENT, b.espece, Simulation.NEUTRE)
		s._poser_gisement(g, Vector2i(b.cx, b.cy), b.quantite / Simulation.CASE)
		s._degager_case(Vector2i(b.cx, b.cy), g)

static func puiser(s: Simulation, b: Entite, voulu: int) -> int:
	## Prend dans la réserve ; vide, elle s'étend au gisement voisin de même nature.
	if b.quantite <= 0:
		var mieux: Entite = null
		var md: int = GALERIE + s.stats[b.joueur]["special"]["mine_galerie"] * Simulation.CASE * (1 if b.type == "mine" else 0) + 1
		for g in s.gisements:
			if g.type == b.espece and g.quantite > 0:
				var d := s.distance(g, b)
				if d < md:
					md = d
					mieux = g
		if mieux == null:
			return 0
		absorber(s, b, mieux)
	var pris := mini(voulu, b.quantite)
	b.quantite -= pris
	return pris

static func fermer(s: Simulation, b: Entite) -> void:
	## Plus rien à tirer : tout le monde sort et l'installation est démontée.
	if not s.ents.has(b.id):
		return
	for x in b.etudes:  # une recherche interrompue est remboursée
		s._payer(b.joueur, s.prix(b.joueur, "@" + x), 1)
	b.etudes.clear()
	for u in s.unites[b.joueur]:
		if u.abri == b.id:
			quitter(s, u)
			u.metier = -1
			u.gisement = 0
			u.etat = Entite.REPOS
	s._oter(b)
	s.evenements.append({"t": "epuise", "j": b.joueur, "type": b.type, "x": b.x, "y": b.y})

static func gagner(s: Simulation, j: int, r: int, n: int) -> void:
	s.joueurs[j]["stock"][r] += n
	s.joueurs[j]["bilan"]["recolte"] += n

# ---------------------------------------------------------------- mineurs

static func accueille(s: Simulation, j: int, b: Entite) -> bool:
	return b.type == "mine" and b.joueur == j and b.fini and b.pv > 0 and not b.arret and s.ressource_ouverte(j, metier(b))

static func places(s: Simulation, j: int) -> int:
	return MINEURS + s.stats[j]["special"]["mine_places"]

static func mineurs(s: Simulation, b: Entite) -> int:
	## Au fond, ou en chemin.
	var n := 0
	for u in s.unites[b.joueur]:
		if u.gisement == b.id and u.metier >= 0:
			n += 1
	return n

static func descendre(u: Entite, b: Entite) -> void:
	u.etat = Entite.RECOLTE
	u.abri = b.id
	u.x = b.x
	u.y = b.y
	u.charge = 0

static func quitter(s: Simulation, u: Entite) -> void:
	## Remonte à l'air libre avant tout autre travail.
	var b: Entite = s.ents.get(u.abri)
	if u.abri == 0 or (b and b.type != "mine"):
		return
	if b:
		var p := s.case_libre_autour(b, Vector2i(s.n / 2, s.n / 2))
		u.x = p.x * Simulation.CASE + Simulation.CASE / 2
		u.y = p.y * Simulation.CASE + Simulation.CASE / 2
		u.px = u.x
		u.py = u.y
	u.abri = 0
	u.charge = 0
	u.chemin = PackedInt32Array()

static func ouvrir(s: Simulation, b: Entite) -> void:
	## Mine terminée : ceux qui récoltaient la même chose tout près y descendent.
	var r := metier(b)
	var l := []
	for u in s.unites[b.joueur]:
		if u.type == "villageois" and u.metier == r and u.gisement != b.id and u.abri == 0 and u.etat != Entite.RAPPORTE and s.distance(u, b) < 12 * Simulation.CASE:
			l.append([s.distance(u, b), u.id])
	l.sort()
	var libres := places(s, b.joueur) - 3 - mineurs(s, b)  # les bâtisseurs ont leur place réservée
	for x in l.slice(0, maxi(0, libres)):
		s._envoyer_recolter(s.ents[x[1]], b)

static func debit(s: Simulation, b: Entite) -> int:
	## Ce que tire un mineur, en millièmes par tour.
	var st: Dictionary = s.stats[b.joueur]
	return Donnees.ressources["vitesse"][b.espece] * (st["recolte"][metier(b)] + BOISEE + st["special"]["mine"]) / 100 * (FILON if metier(b) == 4 else 100) / 100

static func miner(s: Simulation, u: Entite, b: Entite) -> void:
	if b.arret:
		quitter(s, u)
		u.metier = -1
		u.gisement = 0
		u.etat = Entite.REPOS
		return
	var pris := puiser(s, b, debit(s, b))
	if pris <= 0:
		fermer(s, b)
		return
	u.charge_type = u.metier
	u.charge += pris
	if u.charge >= Simulation.CASE:
		gagner(s, u.joueur, u.metier, u.charge / Simulation.CASE)
		trier(s, b, u.charge / Simulation.CASE)
		u.charge %= Simulation.CASE

static func trier(s: Simulation, b: Entite, n: int) -> void:
	## Un peu d'or au milieu de la pierre et du métal.
	if metier(b) == 4 or not s.ressource_ouverte(b.joueur, 4):
		return
	b.tri += n * s.stats[b.joueur]["special"]["mine_tri"]
	if b.tri >= 100:
		gagner(s, b.joueur, 4, b.tri / 100)
		b.tri %= 100

static func forer(s: Simulation, b: Entite) -> void:
	## La foreuse creuse sans personne, tant que la mine est ouverte.
	var force: int = s.stats[b.joueur]["special"]["mine_foreuse"]
	if force <= 0 or not accueille(s, b.joueur, b):
		return
	var pris := puiser(s, b, debit(s, b) * force / 100)
	if pris <= 0:
		fermer(s, b)
		return
	b.charge += pris
	if b.charge >= Simulation.CASE:
		gagner(s, b.joueur, metier(b), b.charge / Simulation.CASE)
		trier(s, b, b.charge / Simulation.CASE)
		b.charge %= Simulation.CASE

# ---------------------------------------------------------------- bâtiments

static func produire(s: Simulation, b: Entite) -> void:
	## Un tour de derrick, de plateforme ou de fonderie.
	var j := b.joueur
	if b.type == "fonderie":
		var c := s.carac(b)
		if b.arret or s.tour % int(c["cycle"]) != b.id % int(c["cycle"]):
			return
		var stock: Array = s.joueurs[j]["stock"]
		if stock[1] >= RESERVE + c["bois"] and stock[2] >= RESERVE + c["pierre"]:
			stock[1] -= c["bois"]
			stock[2] -= c["pierre"]
			stock[3] += c["metal"]
			b.avance = s.tour  # le four rougeoie
	elif b.type in ["derrick", "plateforme"]:
		var pris := puiser(s, b, s.carac(b)["debit"] * s.stats[j]["recolte"][5] / 100)
		if pris <= 0:
			fermer(s, b)
			return
		b.charge += pris
		if b.charge >= Simulation.CASE:
			gagner(s, j, 5, b.charge / Simulation.CASE)
			b.charge %= Simulation.CASE

static func assembler(s: Simulation, b: Entite) -> void:
	## La plateforme se monte sans ouvriers, au large.
	var total: int = s.carac(b)["temps"] * 100
	b.avance += 100
	b.pv = mini(b.pv_max, b.pv + b.pv_max * 9 / 10 * 100 / total)
	if b.avance >= total:
		b.fini = true
		s.joueurs[b.joueur]["bilan"]["batiments"] += 1
		s.evenements.append({"t": "fini", "j": b.joueur, "type": b.type, "x": b.x, "y": b.y})

# ---------------------------------------------------------------- commerce

static func rapport(d: int) -> int:
	## L'or d'un trajet : la longue route paie mieux, même à la minute.
	var c := mini(d / Simulation.CASE, 45)
	return maxi(1, c * (165 + 13 * c) / 1000)

static func comptoirs(s: Simulation, j: int, type: String) -> Array:
	## Les marchés (ou les ports) à soi et chez ses alliés.
	var r := []
	for k in s.joueurs.size():
		if k == j or s.joueurs[k]["equipe"] == s.joueurs[j]["equipe"]:
			for b in s.batiments[k]:
				if b.type == RELAIS[type] and b.fini and b.pv > 0:
					r.append(b)
	return r

static func route(s: Simulation, u: Entite) -> Array:
	## Les deux comptoirs les plus éloignés que l'on puisse relier, le plus proche d'abord.
	var l := comptoirs(s, u.joueur, u.type)
	var mieux := []
	var md := ROUTE_MIN - 1
	for a in l.size():
		for b in range(a + 1, l.size()):
			if l[a].joueur != u.joueur and l[b].joueur != u.joueur:
				continue
			if s.inaccessibles.get(l[a].id, 0) > s.tour or s.inaccessibles.get(l[b].id, 0) > s.tour:
				continue
			var d := trajet(s, l[a], l[b])
			if d > md:
				md = d
				mieux = [l[a], l[b]]
	if not mieux.is_empty() and s.distance(u, mieux[1]) < s.distance(u, mieux[0]):
		mieux.reverse()
	return mieux

static func trajet(s: Simulation, a: Entite, b: Entite) -> int:
	var dx := a.x - b.x
	var dy := a.y - b.y
	return Simulation._racine(dx * dx + dy * dy)

static func commercer(s: Simulation, u: Entite) -> void:
	match u.etat:
		Entite.COMMERCE:
			var b: Entite = s.ents.get(u.cible)
			if b == null or b.pv <= 0:
				u.etat = Entite.REPOS
				u.cible = 0
			elif s._avancer(u):
				if s.distance(u, b) > 2500:
					if not s._aller_vers(u, b):
						s.inaccessibles[b.id] = s.tour + 300
						u.etat = Entite.REPOS
						u.cible = 0
					return
				var de: Entite = s.ents.get(u.ancien)
				if de and de != b:
					var or_ := rapport(trajet(s, de, b))
					gagner(s, u.joueur, 4, or_)
					s.evenements.append({"t": "commerce", "j": u.joueur, "x": b.x, "y": b.y, "n": or_})
				u.ancien = b.id
				u.cible = 0
				u.etat = Entite.REPOS
				_repartir(s, u)
		Entite.MARCHE, Entite.ASSAUT:
			if s._avancer(u) and not s._insister(u):
				u.etat = Entite.REPOS
		Entite.REPOS:
			if (s.tour + u.id) % 10 == 0:
				_repartir(s, u)
		_:
			u.etat = Entite.REPOS
			u.cible = 0

static func _repartir(s: Simulation, u: Entite) -> void:
	var r := route(s, u)
	if r.is_empty():
		return
	var but: Entite = r[0]
	if u.ancien == but.id:
		but = r[1]
	if s._aller_vers(u, but):
		u.cible = but.id
		u.etat = Entite.COMMERCE
	else:
		s.inaccessibles[but.id] = s.tour + 300

# ---------------------------------------------------------------- butin et épaves

static func piller(s: Simulation, j: int, b: Entite) -> void:
	## Droit de butin : une part du prix de ce que l'on détruit.
	if j < 0 or b.genre != Entite.BATIMENT or b.joueur < 0 or not b.fini or not s.ennemis(j, b.joueur) or Peuples.de(s, b.joueur) == "russie":
		return
	var part: int = s.stats[j]["special"]["butin"]
	if part <= 0:
		return
	var pris := {}
	var c := s.cout(b.joueur, b.type)
	for r in c:
		var i: int = Donnees.ressources["ordre"].find(r)
		var n: int = c[r] * part / 100
		if n > 0 and s.ressource_ouverte(j, i):
			s.joueurs[j]["stock"][i] += n
			pris[i] = n
	if not pris.is_empty():
		s.evenements.append({"t": "butin", "j": j, "x": b.x, "y": b.y, "pris": pris})

static func laisser_epave(s: Simulation, e: Entite) -> void:
	## Une machine détruite laisse du métal ou du bois à qui veut bien la démonter ; un navire, du bois flottant.
	if e.joueur < 0 or not (s.carac(e).get("famille", "") in ["engins", "aviation", "marine"] or e.type in ["monte", "charrette", "rover"]):
		return
	var prix := s.cout(e.joueur, e.type)
	var metal: int = prix.get("metal", 0) * EPAVE_PART / 100 if s.joueurs[e.joueur]["age"] >= EPAVE_AGE else 0
	var bois: int = prix.get("bois", 0) * EPAVE_PART / 100 if prix.get("bois", 0) >= DEBRIS_BOIS else 0
	var p := s.case_de(e)
	if s.mers.has(p):
		if bois > 0 and not s.ponts.has(p):
			_abandonner(s, e, "flottant", p, bois)
		return
	if maxi(metal, bois) < 5 or s.grille.is_point_solid(p) or s.ponts.has(p) or s.pieges.has(p):
		return
	if bois > metal:
		_abandonner(s, e, "debris", p, bois)
	else:
		_abandonner(s, e, "epave", p, metal)

static func _abandonner(s: Simulation, e: Entite, type: String, p: Vector2i, quantite: int) -> void:
	var g := s._creer(Entite.GISEMENT, type, Simulation.NEUTRE)
	s._poser_gisement(g, p, quantite)
	g.espece = e.type
	g.avance = s.tour
	if type != "flottant":
		s._degager_case(p, g)

static func a_repecher(s: Simulation, u: Entite) -> Entite:
	## Du bois flottant tout près du bateau de pêche, dont personne ne s'occupe.
	var mieux: Entite = null
	var md := DEBRIS_PRES
	for g in s.gisements:
		if g.type == "flottant" and g.quantite > 0 and s.inaccessibles.get(g.id, 0) <= s.tour:
			var d := s.distance(u, g)
			if d < md and not s.unites[u.joueur].any(func(v): return v != u and v.gisement == g.id):
				md = d
				mieux = g
	return mieux

# ---------------------------------------------------------------- trésors

static func ramasser(s: Simulation) -> void:
	for g in s.gisements:
		if g.type != "coffre" or g.quantite <= 0:
			continue
		for l in s.unites:
			for u in l:
				if u.joueur >= 0 and u.pv > 0 and u.abri == 0 and absi(u.x - g.x) <= PORTEE_COFFRE and absi(u.y - g.y) <= PORTEE_COFFRE \
						and Simulation.milieu(u.type) == 0 and g.quantite > 0:
					var r := 2 if g.espece == "ruines" else (4 if s.ressource_ouverte(u.joueur, 4) else 0)
					s.joueurs[u.joueur]["stock"][r] += g.quantite / Simulation.CASE
					s.evenements.append({"t": "tresor", "j": u.joueur, "x": g.x, "y": g.y, "r": r, "n": g.quantite / Simulation.CASE, "ruines": g.espece == "ruines"})
					g.quantite = 0
					s._morts = true

# ---------------------------------------------------------------- carte

static func _degage(s: Simulation, p: Vector2i, g: AStarGrid2D) -> bool:
	## Rien alentour : un gisement posé là ne barrera jamais un passage.
	for x in range(-1, 2):
		for y in range(-1, 2):
			var q := p + Vector2i(x, y)
			if not s.dedans(q) or g.is_point_solid(q) or s.ponts.has(q) or s.pieges.has(q) or (g == s._mer and not s.mers.has(q)):
				return false
	for l in s.batiments:
		for b in l:
			if p.x >= b.cx - 1 and p.y >= b.cy - 1 and p.x <= b.cx + b.taille and p.y <= b.cy + b.taille:
				return false
	return true

static func _poser(s: Simulation, type: String, p: Vector2i, quantite: int, espece := "") -> Entite:
	var g := s._creer(Entite.GISEMENT, type, Simulation.NEUTRE)
	s._poser_gisement(g, p, quantite)
	g.espece = espece
	s._degager_case(p, g)
	return g

static func _pres_de(s: Simulation, c: Vector2i, r0: int, r1: int) -> Vector2i:
	for r in range(r0, r1 + 1):
		for x in range(-r, r + 1):
			for y in ([-r, r] if absi(x) != r else range(-r, r + 1)):
				if _degage(s, c + Vector2i(x, y), s.grille):
					return c + Vector2i(x, y)
	return Vector2i(-1, -1)

static func _loin(s: Simulation, p: Vector2i, d: int) -> bool:
	return s.departs.all(func(c): return maxi(absi(c.x - p.x), absi(c.y - p.y)) >= d)

static func enrichir(s: Simulation) -> void:
	## Gisements riches au centre, trésors et nappes au large. Son propre hasard : le reste de la carte n'en dépend pas.
	var rng := RandomNumberGenerator.new()
	rng.seed = s.graine * 31 + 7
	var q: Dictionary = Donnees.ressources["gisements"]
	var c := Vector2i(s.n / 2, s.n / 2)
	for type in ["filon", "minerai", "filon", "minerai"]:
		var p := _pres_de(s, c, 0, s.n / 5)
		if p.x >= 0:
			_poser(s, type, p, q[type]["quantite"] * 3, "riche")
	var reste := s.n / 12
	for essai in 400:
		var p := Vector2i(rng.randi_range(2, s.n - 3), rng.randi_range(2, s.n - 3))
		if reste > 0 and _loin(s, p, 12) and _degage(s, p, s.grille) \
				and not s.gisements.any(func(g): return g.type == "coffre" and absi(g.cx - p.x) + absi(g.cy - p.y) < 8):
			_poser(s, "coffre", p, TRESOR, "ruines" if reste % 2 == 0 else "coffre")
			reste -= 1
	if s.mers.is_empty():
		return
	reste = clampi(s.mers.size() / 250, 1, 5)
	for essai in 600:
		var p := Vector2i(rng.randi_range(2, s.n - 3), rng.randi_range(2, s.n - 3))
		if reste > 0 and s.mers.has(p) and _loin(s, p, 9) and _degage(s, p, s._mer) \
				and not s.gisements.any(func(g): return g.type == "nappe" and absi(g.cx - p.x) + absi(g.cy - p.y) < 9):
			_poser(s, "nappe", p, q["nappe"]["quantite"])
			reste -= 1

static func prospecter(s: Simulation, j: int) -> void:
	## Révèle les gisements de la carte et en découvre de nouveaux près du foyer.
	var foyer: Entite = null
	for b in s.batiments[j]:
		if b.type == "foyer" and foyer == null:
			foyer = b
	var cases := []
	for g in s.gisements:
		if g.type in ["rocher", "minerai", "filon", "petrole", "nappe"]:
			cases.append(Vector2i(g.cx, g.cy))
	var neufs := []
	if foyer:
		for type in ["filon", "minerai", "filon", "minerai", "rocher"] + (["petrole", "petrole"] if s.ressource_ouverte(j, 5) else ["rocher"]):
			var p := _pres_de(s, Vector2i(foyer.cx + 1, foyer.cy + 1), 6, 16)
			if p.x >= 0:
				_poser(s, type, p, Donnees.ressources["gisements"][type]["quantite"])
				neufs.append(p)
	s._proches[j] = {}
	for c in cases + neufs:
		for x in range(maxi(0, c.x - 1), mini(s.n, c.x + 2)):
			for y in range(maxi(0, c.y - 1), mini(s.n, c.y + 2)):
				if s.connu.size() == s.n * s.n:
					s.connu[y * s.n + x] |= 1 << j
	s.evenements.append({"t": "prospection", "j": j, "cases": cases + neufs, "neufs": neufs})
