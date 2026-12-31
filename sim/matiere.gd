class_name Matiere
extends RefCounted
## Matière noire : un gisement par monde du système solaire (deux sur les grands), tenu par des veilleurs neutres.
## Colons et rovers l'extraient sur place, sans rien rapporter. Elle ne sert à rien dans la partie : voir Conquete.

const BRAS := 3  # à la fois sur un même gisement
const RYTHME := 120  # tours par unité et par ouvrier
const GARDE := 5 * 1000  # les veilleurs se jettent sur qui approche à moins de cela de leur poste

static func poser(s: Simulation, quantite: int, veilleurs: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s.graine * 17 + 5
	var parts := 2 if s.n >= 84 else 1
	var faits := []
	for k in parts:
		var mieux := Vector2i(-1, -1)
		var note := 1 << 30
		for essai in 2500:  # un archipel serré : après 500 essais, on se contente de moins loin
			var p := Vector2i(rng.randi_range(4, s.n - 5), rng.randi_range(4, s.n - 5))
			if not Economie._loin(s, p, s.n / 4 + 1 if essai < 500 else 11) or not Economie._degage(s, p, s.grille) or faits.any(func(q): return maxi(absi(q.x - p.x), absi(q.y - p.y)) < s.n / 4):
				continue
			# Ni trop près ni hors de portée : à peu près à mi-chemin de tout le monde
			var d := 0
			for q in s.departs:
				d += absi(q.x - p.x) + absi(q.y - p.y)
			# On y va à pied, sauf dans un archipel
			if d < note and (s.relief == "iles" or s.departs.all(func(q): return not s.grille.get_id_path(s._places(q + Vector2i(4, 4), 1)[0], p).is_empty())):
				note = d
				mieux = p
			if essai > 60 and mieux.x >= 0:
				break
		if mieux.x < 0:
			continue
		faits.append(mieux)
		Economie._poser(s, "matiere", mieux, quantite / parts + (quantite % parts if k == 0 else 0))
		for q in s._places(mieux + Vector2i(1, 1), veilleurs):
			s._creer_unite("veilleur", Simulation.NEUTRE, q)

static func defi(s: Simulation, j: int, d: Dictionary) -> bool:
	## Le défi d'un monde est-il relevé ? Il rapporte la troisième étoile.
	var x: Dictionary = s.joueurs[j]
	match d["quoi"]:
		"rovers": return s.nombre(j, "rover") >= d["nombre"]
		"perdus": return x["bilan"]["perdus"] < d["nombre"]
		"stade": return x.get("stade", -1) >= d["nombre"]
		"champion": return s.nombre(j, s.champion_de(j)) >= d["nombre"]
		"matiere": return x.get("matiere", 0) > 0 and not s.gisements.any(func(g): return g.type == "matiere" and g.quantite > 0)
	return false

static func veiller(s: Simulation, u: Entite) -> void:
	if u.cible != 0 or (s.tour + u.id) % 10 != 0:
		return
	var md := GARDE
	for l in s.unites:
		for v in l:
			if v.joueur >= 0 and v.pv > 0 and v.abri == 0 and Simulation.milieu(v.type) == 0:
				var d := maxi(absi(v.x - u.dest.x), absi(v.y - u.dest.y))
				if d < md:
					md = d
					u.cible = v.id

static func envoyer(s: Simulation, u: Entite, g: Entite) -> bool:
	if not u.type in ["villageois", "rover"] or g.quantite <= 0:
		return false
	if s.unites[u.joueur].filter(func(v): return v != u and v.gisement == g.id).size() >= BRAS:
		return false
	Economie.quitter(s, u)
	if not s._aller_vers(u, g):
		return false
	u.cible = 0
	u.metier = -1
	u.gisement = g.id
	u.etat = Entite.VERS_GISEMENT
	return true

static func extraire(s: Simulation, u: Entite) -> bool:
	## Vrai si cette unité s'occupe de matière noire : personne d'autre n'a à la diriger.
	if u.metier >= 0 or not u.etat in [Entite.VERS_GISEMENT, Entite.RECOLTE]:
		return false
	var g: Entite = s.ents.get(u.gisement)
	if g != null and g.type != "matiere":
		return false
	if g == null or g.quantite <= 0:
		u.etat = Entite.REPOS
		u.gisement = 0
	elif u.etat == Entite.VERS_GISEMENT:
		if s._avancer(u):
			u.etat = Entite.RECOLTE if s.distance(u, g) <= Simulation.MELEE else Entite.REPOS
	elif (s.tour + u.id) % RYTHME == 0:
		g.quantite -= Simulation.CASE
		s.joueurs[u.joueur]["matiere"] = s.joueurs[u.joueur].get("matiere", 0) + 1
		if g.quantite <= 0:
			s._morts = true
			s.evenements.append({"t": "matiere", "j": u.joueur, "x": g.x, "y": g.y, "n": s.joueurs[u.joueur]["matiere"], "reste": s.gisements.filter(func(x): return x.type == "matiere" and x.quantite > 0).size()})
	return true
