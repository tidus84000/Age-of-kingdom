class_name Pieges
extends RefCounted
## Pièges cachés (fosse, puis mine) et obstacles (chevaux de frise, barbelés, hérissons antichars).
## Tout ce qui est posé prend la version de l'époque de son propriétaire, sans rien payer.
##
## s.pieges : case -> bâtiment d'une case, que chacun peut traverser sauf mention contraire.

const TYPES := ["piege", "obstacle"]
const LIGNES := ["mur", "porte", "piege", "obstacle"]  # se posent en ligne, une équipe enchaîne
const FIGE := 45  # tours passés au fond d'une fosse
const VUE := 5000  # d'ici, une tour ou un ballon repère un piège caché

static func version(type: String, age: int) -> String:
	if type == "piege":
		return "fosse" if age < 6 else "mine"
	return "frise" if age < 5 else ("barbele" if age < 6 else "herisson")

static func version_de(s: Simulation, b: Entite) -> String:
	return version(b.type, s.joueurs[b.joueur]["age"])

static func barre(s: Simulation, b: Entite) -> bool:
	## Arrête chevaux, engins et chars, mais pas les hommes à pied.
	return b.type == "obstacle" and b.fini and b.pv > 0 and version_de(s, b) != "barbele"

static func poser(s: Simulation, b: Entite) -> void:
	## Accorde les cartes de passage des unités lourdes adverses.
	var c := Vector2i(b.cx, b.cy)
	var ferme: bool = s.pieges.get(c) == b and barre(s, b)
	for q in s._grilles:
		if q >= Simulation.LOURDES and not (q >= Simulation.AMPHIBIES and s.eau.has(c)):
			s._grilles[q].set_point_solid(c, ferme and q % Simulation.LOURDES != s.joueurs[b.joueur]["equipe"])
	if ferme:
		for j in s.unites.size() - 1:
			if s.ennemis(j, b.joueur):
				for u in s.unites[j]:
					if s.case_de(u) == c and Simulation.milieu(u.type) == 0 and u.abri == 0 and Ponts.lourd(u):
						Ponts._ecarter(s, u, s.case_libre_autour(b, c, s._grille_pour(u)))

static func actualiser(s: Simulation, j: int) -> void:
	for b in s.batiments[j]:
		if b.type in TYPES:
			b.tirs = 0
			poser(s, b)

static func ligne(s: Simulation, j: int, type: String, cases: Array) -> void:
	if not type in TYPES or not s.debloque(j, type):
		return
	var poses := []
	for p in cases:
		if s.nombre(j, type) < s.limite(j, type) and s.peut_payer(j, s.cout(j, type)) and s.peut_placer(type, p.x, p.y):
			s._payer(j, s.cout(j, type))
			var b := s._creer_batiment(type, j, p.x, p.y, false)
			s.pieges[p] = b
			poses.append(b)
	for i in mini(2, poses.size()):
		s._appeler_batisseurs(poses[i * (poses.size() - 1)], 1)
	if not poses.is_empty():
		s.evenements.append({"t": "chantier", "j": j})

static func retirer(s: Simulation, b: Entite) -> void:
	var c := Vector2i(b.cx, b.cy)
	if s.pieges.get(c) == b:
		s.pieges.erase(c)
		poser(s, b)

static func fouler(s: Simulation, u: Entite, b: Entite) -> int:
	## Un ennemi marche dessus. Rend sa vitesse sur cette case, en pourcentage.
	if not b.fini or b.pv <= 0 or not s.ennemis(b.joueur, u.joueur):
		return 100
	var gros := Ponts.lourd(u)
	var c := s.carac(u)
	match version_de(s, b):
		"fosse":
			_blesser(s, u, b, 12 if c.get("champion", false) else (35 if gros else 45))
			u.fige = s.tour + FIGE
			b.tirs += 1
			if b.tirs >= 2:  # deux victimes, puis elle est à refaire
				b.pv = 0
				s._morts = true
			return 0
		"mine":
			_blesser(s, u, b, 15 if c.get("champion", false) else (70 if gros else 25))
			b.pv = 0
			s._morts = true
			return 0
		"frise", "herisson":
			return 100 if gros else 70
		"barbele":
			if gros:
				b.pv = 0  # les chenilles passent dessus
				s._morts = true
				return 100
			if (s.tour + u.id) % 10 == 0:
				u.pv -= maxi(1, u.pv_max / 100)
				s._morts = s._morts or u.pv <= 0
			return 35
	return 100

static func _blesser(s: Simulation, u: Entite, b: Entite, part: int) -> void:
	u.pv -= u.pv_max / 100 * part
	u.vu_t = s.tour
	s.evenements.append({"t": "piege", "v": version_de(s, b), "id": b.id, "j": b.joueur, "cj": u.joueur, "x": b.x, "y": b.y})
	if u.pv <= 0:
		s._morts = true
		s.joueurs[b.joueur]["bilan"]["tues"] += 1

static func cache(b: Entite) -> bool:
	return b.type == "piege"

static func repere(s: Simulation, j: int, b: Entite) -> bool:
	## Une tour, un ballon ou un drone tout proche révèle ce qui est caché.
	for k in s.joueurs.size():
		if s.ennemis(j, k):
			continue
		for t in s.batiments[k]:
			if t.type == "tour" and t.fini and s.distance(t, b) <= VUE:
				return true
		for u in s.unites[k]:
			if u.type in ["ballon", "drone"] and u.abri == 0 and s.distance(u, b) <= VUE:
				return true
	return false
