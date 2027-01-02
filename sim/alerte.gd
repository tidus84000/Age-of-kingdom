class_name Alerte
extends RefCounted
## Ce que font les villageois d'un joueur quand l'ennemi arrive : réparer ce qui les défend, s'abriter, ou courir
## vers un bâtiment défensif. Le calme revenu, chacun reprend son travail. Calcul entier, comme toute la simulation.

const PROCHE := 5500  # un ennemi armé à cette distance fait lâcher les outils
const CONTACT := 2500  # trop près pour rester réparer
const AUTOUR := 9000  # on ne ressort pas tant qu'un ennemi rôde à cette distance
const REFUGE := 20000  # jusqu'où l'on court
const CHANTIER := 8000
const CALME := 60  # tours sans ennemi avant de ressortir
const COURAGE := 120  # tours pendant lesquels un ordre du joueur passe avant la peur
const REPARATEURS := 4
const DEFENSES := ["tour", "foyer", "chateau"]
const OCCUPES := [Entite.MARCHE, Entite.ASSAUT, Entite.VERS_ABRI, Entite.ABRITE, Entite.BLOTTI, Entite.EMBARQUE, Entite.DEBARQUE, Entite.RODE]

static func menace(s: Simulation, j: int, x: int, y: int, rayon: int) -> Entite:
	## L'ennemi armé le plus proche de ce point.
	var mieux: Entite = null
	var md := rayon + 1
	for k in s.adversaires(j):
		var zone: Dictionary = s._secteurs[k]
		for sx in range(maxi(0, x - rayon) / Simulation.SECTEUR, (x + rayon) / Simulation.SECTEUR + 1):
			for sy in range(maxi(0, y - rayon) / Simulation.SECTEUR, (y + rayon) / Simulation.SECTEUR + 1):
				for v in zone.get(sx * 64 + sy, []):
					var d := maxi(absi(v.x - x), absi(v.y - y))
					if d < md and v.pv > 0 and s.est_militaire(v) and s.carac(v)["attaque"] > 0 and not (v.type == "ninja" and s.cache(v)):
						md = d
						mieux = v
	return mieux

static func veiller(s: Simulation, u: Entite) -> void:
	## Un tour sur cinq pour chaque villageois.
	if u.etat == Entite.ABRITE or u.etat == Entite.BLOTTI:
		_attendre(s, u)
	elif u.abri == 0 and s.tour >= u.brave and not u.etat in OCCUPES and not (u.etat == Entite.ATTAQUE and s.ents.has(u.cible) and s.ents[u.cible].joueur >= 0):
		var m := menace(s, u.joueur, u.x, u.y, PROCHE)
		if m:
			reagir(s, u, m)

static func reagir(s: Simulation, u: Entite, m: Entite) -> void:
	var pres := s.distance(u, m)
	if pres > CONTACT and s.peut_reparer(u.joueur):
		if u.etat in [Entite.VERS_CHANTIER, Entite.CONSTRUIT] and s.ents.has(u.cible) and s.ents[u.cible].fini and s.ents[u.cible].type in DEFENSES + ["mur", "porte"]:
			return  # il répare déjà ce qui le protège
		var b := _a_reparer(s, u)
		if b:
			s._retenir(u)
			s._envoyer_batir(u, b)
			if u.etat == Entite.VERS_CHANTIER:
				return
	fuir(s, u, m)

static func _a_reparer(s: Simulation, u: Entite) -> Entite:
	var mieux: Entite = null
	var md := CHANTIER + 1
	for b in s.batiments[u.joueur]:
		if b.fini and b.pv > 0 and b.pv * 100 < b.pv_max * 85 and b.type in DEFENSES + ["mur", "porte"]:
			var d := s.distance(u, b)
			if d < md and s.unites[u.joueur].reduce(func(n, v): return n + int(v.cible == b.id and v.etat in [Entite.VERS_CHANTIER, Entite.CONSTRUIT]), 0) < REPARATEURS:
				md = d
				mieux = b
	return mieux

static func fuir(s: Simulation, u: Entite, m: Entite) -> void:
	## Dans une tour, le foyer ou le château s'il y reste une place ; sinon, tout contre.
	var dedans: Entite = null
	var contre: Entite = null
	var md := 1 << 40
	var mc := 1 << 40
	for b in s.batiments[u.joueur]:
		if not b.fini or b.pv <= 0 or not (b.type in DEFENSES or b.type == "camp"):
			continue
		var d := s.distance(u, b)
		if d > REFUGE:
			continue
		if s.distance(m, b) < d:
			d += 8000  # il faudrait passer devant l'ennemi
		if d < md and s.places_abri(b) > 0:
			md = d
			dedans = b
		if d < mc:
			mc = d
			contre = b
	u.peur = s.tour
	if dedans:
		s._envoyer_abri(u, dedans)
		if u.etat == Entite.VERS_ABRI:
			return
	if contre and s.distance(u, contre) > 1500 and s.distance(m, contre) > PROCHE:
		_courir(s, u, contre)
	elif contre:
		_detaler(s, u, m)  # tout est plein, ou l'ennemi y est déjà
	else:
		var chez := s.depot_proche(u.joueur, u)
		if chez and s.distance(u, chez) > 1500:
			_courir(s, u, chez)

static func _detaler(s: Simulation, u: Entite, m: Entite) -> void:
	## Droit à l'opposé de l'ennemi, en restant sur la carte.
	var d := Vector2i(u.x - m.x, u.y - m.y)
	var long := maxi(1, maxi(absi(d.x), absi(d.y)))
	for essai in [d, Vector2i(d.y, -d.x), Vector2i(-d.y, d.x)]:
		var p: Vector2i = (Vector2i(u.x, u.y) + essai * 9000 / long) / Simulation.CASE
		p = p.clamp(Vector2i(1, 1), Vector2i(s.n - 2, s.n - 2))
		var c: Array = s._places(p, 1, s._libre_pour(u))
		if c.is_empty() or (c[0] - s.case_de(u)).length_squared() < 9:
			continue
		Economie.quitter(s, u)
		s._retenir(u)
		if s._tracer(u, c[0]):
			u.etat = Entite.BLOTTI
			u.cible = 0
			u.metier = -1
			u.gisement = 0
			return

static func _courir(s: Simulation, u: Entite, b: Entite) -> void:
	Economie.quitter(s, u)
	s._retenir(u)
	if s._aller_vers(u, b):
		u.etat = Entite.BLOTTI
		u.cible = b.id
		u.metier = -1
		u.gisement = 0

static func _attendre(s: Simulation, u: Entite) -> void:
	if u.peur == 0:
		return  # à l'abri sur ordre : c'est le joueur qui le fera sortir
	var b: Entite = s.ents.get(u.abri if u.abri > 0 else u.cible)
	var ici := b if b else u
	if menace(s, u.joueur, ici.x, ici.y, AUTOUR):
		u.peur = s.tour
		if u.etat == Entite.BLOTTI and u.etape >= u.chemin.size():
			var m := menace(s, u.joueur, u.x, u.y, PROCHE)
			if m:
				fuir(s, u, m)  # une place s'est peut-être libérée
	elif s.tour - u.peur > CALME:
		u.peur = 0
		var g: Entite = s.ents.get(u.ancien)
		if g and g.genre == Entite.GISEMENT and s.dangereux(u.joueur, g):
			u.ancien = 0  # l'ennemi y campe : il travaillera ailleurs
		if u.etat == Entite.ABRITE:
			s._sortir(u)
		else:
			u.cible = 0
			s._reprendre(u)
