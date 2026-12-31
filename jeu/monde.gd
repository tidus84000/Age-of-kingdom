class_name Monde
extends Node2D
## Dessine la simulation : terrain, unités, brouillard, effets. Ne décide de rien.

const DEMI := Vector2(48, 24)
const S := 0.5  # les images sont dessinées en double résolution

static var _fiches: Dictionary = {}

var sim: Simulation
var N := 48
var moi := 0
var melange := 0.0  # 0 à 1 entre deux tours de simulation
var selection: Array = []
var fantome := {}  # bâtiment en cours de placement
var lasso := Rect2()
var temps := 0.0
var ecran := Rect2()  # partie visible du monde

var vues := {}  # id -> noeuds
var explore := PackedByteArray()
var _visible := PackedByteArray()
var _tex_vue: ImageTexture
var _tex_avant: ImageTexture
var _passage := 1.0
var _brume: ShaderMaterial
var _tex_terrain: ImageTexture  # eau
var _tex_voirie: ImageTexture  # chemins et places, 4 points par case
const V := 4
static var reperes := 2  # écussons au-dessus des bâtiments : 0 aucun, 1 les miens, 2 tous
static var troupes := true  # plusieurs soldats dessinés par unité
var _murs_sens := {}  # orientation de chaque pan de mur
var trace: Array = []  # murs en cours de tracé
var trace_ok := 0
var rives: Array = []  # les deux bouts du pont tracé
var _pieces := {}  # travée -> [tablier, pièce haute, rang, longueur]
var _pieces_sig := 0
var dernier_choc := -1000
var _dernier_id := 0
var _nb_bat := -1
var _teintes := {}
var vus := {}  # bâtiments adverses déjà aperçus
var _projectiles: Array = []
var nature: Nature
var ciel: Meteo
var _semis: Node2D
var _chocs: Array = []  # [délai, matière, où]
var _particules: Array = []
var _marques: Array = []
var _soins: Array = []
var _ruines: Array = []
var _nb_abrites := {}
var _attendus := {}  # appareils où l'on est en train de monter
var _sauts := {}  # parachutistes : unité -> début de la chute
const CHUTE := 2.2
var _confirmations: Array = []  # ordres de récolte acceptés
var _couche_sol := Node2D.new()
var _couche := Node2D.new()
var _couche_air := Node2D.new()
var _sous := Node2D.new()
var _sur := Node2D.new()
var _fumees := Node2D.new()
var _feux: Node2D
var _souffles: Array = []  # explosions de missiles
var _impulsions: Array = []  # ondes des impulsions IEM
var _eclairs: Array = []  # tirs des dômes
var _mouettes: Array = []
var _mouches: Array = []  # carcasses qui attirent les mouches
var _brulants: Array = []  # [position, taille, gravité]

static func fiches() -> Dictionary:
	if _fiches.is_empty():
		_fiches = Donnees._lire("sprites")
	return _fiches

static func vers_ecran(x: float, y: float) -> Vector2:
	return Vector2((x - y) * DEMI.x, (x + y) * DEMI.y) / 1000.0

static func vers_carte(p: Vector2) -> Vector2:
	var a := p.x / DEMI.x
	var b := p.y / DEMI.y
	return Vector2(a + b, b - a) * 500.0

func couleur(j: int) -> Color:
	if j < 0:
		return Color.WHITE
	if _teintes.is_empty():
		# Deux camps n'ont jamais la même couleur : on pioche une teinte de secours
		var libres := [Color("2fa39a"), Color("8a5a3c"), Color("e07ab0"), Color("7fa03a"), Color("54606e"), Color("d8c9a6")]
		var prises := []
		for k in [moi] + range(sim.joueurs.size()):
			if _teintes.has(k):
				continue
			var c := Color(Donnees.civilisations[sim.joueurs[k]["civ"]]["couleur"])
			if c in prises:
				c = libres.pop_front()
			prises.append(c)
			_teintes[k] = c
	return _teintes[j]

func _ready() -> void:
	N = sim.n
	nature = Nature.new(self)
	if explore.size() != N * N:
		explore.resize(N * N)
	_visible.resize(N * N)
	var i := Image.create_from_data(N, N, false, Image.FORMAT_L8, explore)
	_tex_vue = ImageTexture.create_from_image(i)
	_tex_avant = ImageTexture.create_from_image(i)
	var eau := Image.create(N, N, false, Image.FORMAT_RG8)
	for p in sim.eau:
		eau.set_pixel(p.x, p.y, Color(1, 1 if sim.gues.has(p) else 0, 0))
	_tex_terrain = ImageTexture.create_from_image(eau)
	_tex_voirie = ImageTexture.create_from_image(Image.create(N * V, N * V, false, Image.FORMAT_RG8))
	var sol := _plan("sol", 0)
	add_child(sol)
	_semis = _semer()
	add_child(_semis)
	add_child(_couche_sol)
	_couche_sol.y_sort_enabled = true
	add_child(_sous)
	_sous.draw.connect(_dessiner_dessous)
	add_child(_couche)
	_couche.y_sort_enabled = true
	add_child(_couche_air)
	_couche_air.y_sort_enabled = true
	var feux := Node2D.new()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	feux.material = mat
	add_child(_fumees)
	_fumees.draw.connect(_dessiner_fumees)
	add_child(feux)
	feux.draw.connect(_dessiner_feux.bind(feux))
	_feux = feux
	ciel = Meteo.new()
	ciel.preparer(self, sol.material, [sol, _semis, _couche_sol, _couche, _couche_air, _fumees])
	add_child(ciel)
	add_child(_plan("brouillard", 6))
	add_child(_sur)
	_sur.draw.connect(_dessiner_dessus)

func _plan(nom: String, marge: float) -> Node2D:
	var n := Node2D.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://jeu/%s.gdshader" % nom)
	m.set_shader_parameter("n", float(N))
	if nom == "sol":
		m.set_shader_parameter("carte", _tex_terrain)
		m.set_shader_parameter("voirie", _tex_voirie)
		if sim.planete != "":
			var monde_ := Conquete.fiche(sim.planete)
			m.set_shader_parameter("autre_sol", Color(monde_["sol"]))
			m.set_shader_parameter("autre", monde_["sec"] / 100.0)
			m.set_shader_parameter("autre_eau", Color(monde_["eau"]))
		for x in ["herbe", "terre", "sable", "paves"]:
			m.set_shader_parameter(x, load("res://assets/sprites/t_%s.webp" % x))
		var b := FastNoiseLite.new()
		b.seed = sim.graine
		b.frequency = 0.018
		b.fractal_octaves = 4
		var img := b.get_seamless_image(256, 256)
		img.generate_mipmaps()
		m.set_shader_parameter("bruit", ImageTexture.create_from_image(img))
	else:
		m.set_shader_parameter("vue", _tex_vue)
		m.set_shader_parameter("avant", _tex_avant)
		_brume = m
	n.material = m
	var a := -marge
	var z := N + marge
	var uv := PackedVector2Array([Vector2(a, a), Vector2(z, a), Vector2(z, z), Vector2(a, z)])
	var pts := PackedVector2Array()
	for q in uv:
		pts.append(vers_ecran(q.x * 1000, q.y * 1000))
	n.draw.connect(func(): n.draw_polygon(pts, PackedColorArray([Color.WHITE]), uv))
	return n

func _ready_brouillard() -> void:
	var t := sim.tour
	sim.tour = 0
	maj_brouillard()
	sim.tour = t
	_passage = 1.0

func celebrer() -> void:
	for b in sim.batiments[moi]:
		eclats(vers_ecran(b.x, b.y) + Vector2(0, -30), 6, Color("e3b655"))

func _semer() -> Node2D:
	## Touffes d'herbe, fleurs et cailloux, dessinés d'un seul bloc.
	var n := Node2D.new()
	if sim.planete != "":
		return n  # pas un brin d'herbe là-haut
	var rng := RandomNumberGenerator.new()
	rng.seed = sim.graine
	for v in 4:
		var f: Array = fiches()["touffe_%d" % v]
		var mm := MultiMesh.new()
		var q := QuadMesh.new()
		q.size = Vector2(f[0], -f[1])
		mm.mesh = q
		var ou := []
		for i in N * N / [6, 8, 22, 26][v]:
			var p := Vector2(rng.randf() * N, rng.randf() * N)
			if not sim.eau.has(Vector2i(p)):
				ou.append(p)
		mm.instance_count = ou.size()
		for i in ou.size():
			var k := rng.randf_range(0.7, 1.15)
			mm.set_instance_transform_2d(i, Transform2D(Vector2(k if rng.randf() < 0.5 else -k, 0), Vector2(0, k), vers_ecran(ou[i].x * 1000, ou[i].y * 1000)))
		var mi := MultiMeshInstance2D.new()
		mi.multimesh = mm
		mi.texture = Style.image("touffe_%d" % v)
		n.add_child(mi)
	return n

func _maj_terrain() -> void:
	## Chemins qui relient chaque bâtiment au foyer : terre battue, puis pavés à partir de l'âge du fer.
	var img := Image.create(N * V, N * V, false, Image.FORMAT_RG8)
	_murs_sens.clear()
	var murs := {}
	for l in sim.batiments:
		for b in l:
			if b.type in Simulation.MURS:
				murs[Vector2i(b.cx, b.cy)] = b
	for passe in 2:
		for j in sim.batiments.size():
			var pave: bool = sim.joueurs[j]["age"] >= 2
			if pave != (passe == 1):
				continue
			var c := Color(1, 1, 0) if pave else Color(0.75, 0, 0)
			var foyer: Entite = null
			for b in sim.batiments[j]:
				if b.type == "foyer" and est_visible(b):
					foyer = b
					break
			for b in sim.batiments[j]:
				if b.type in Simulation.PASSIFS or b.type in ["port", "plateforme"] or not b.fini or not est_visible(b):
					continue
				if b.type != "champ":
					var g := 1 if b.taille > 1 else 0
					img.fill_rect(Rect2i(b.cx * V - g, b.cy * V - g, b.taille * V + 2 * g, b.taille * V + 2 * g), c)
				if foyer and b != foyer:
					_route(img, b, foyer, c)
	_tex_voirie.update(img)
	for p in murs:
		var ex: bool = murs.has(p + Vector2i(1, 0)) and murs.has(p + Vector2i(-1, 0))
		var ey: bool = murs.has(p + Vector2i(0, 1)) and murs.has(p + Vector2i(0, -1))
		var bx: bool = murs.has(p + Vector2i(1, 0)) or murs.has(p + Vector2i(-1, 0))
		var by: bool = murs.has(p + Vector2i(0, 1)) or murs.has(p + Vector2i(0, -1))
		var b: Entite = murs[p]
		if b.type == "porte":
			_murs_sens[b.id] = "y" if by and not bx else "x"
		else:
			_murs_sens[b.id] = "x" if ex and not by else ("y" if ey and not bx else "t")

func _route(img: Image, a: Entite, b: Entite, c: Color) -> void:
	var p := Vector2i(a.x * V / 1000, a.y * V / 1000)
	var q := Vector2i(b.x * V / 1000, b.y * V / 1000)
	# Un seul coude, au milieu du plus long côté : les routes se rejoignent en rues
	var pts := [p, Vector2i(q.x, p.y), q] if absi(p.x - q.x) > absi(p.y - q.y) else [p, Vector2i(p.x, q.y), q]
	for i in 2:
		var u: Vector2i = pts[i].min(pts[i + 1])
		var w: Vector2i = pts[i].max(pts[i + 1])
		img.fill_rect(Rect2i(u - Vector2i(1, 1), w - u + Vector2i(3, 3)), c)

# ---------------------------------------------------------------- mise à jour

func est_visible(e: Entite) -> bool:
	if e.genre == Entite.GISEMENT or (e.joueur >= 0 and not sim.ennemis(moi, e.joueur)):
		return true
	if e.genre == Entite.BATIMENT:
		return vus.has(e.id)
	if e.type == "ninja" and sim.cache(e) and not _demasque(e):
		return false
	return _visible[(e.y / 1000) * N + e.x / 1000] == 255

func _demasque(e: Entite) -> bool:
	## Un ninja adverse tapi dans l'ombre ne se voit que de tout près.
	for j in sim.joueurs.size():
		if j == moi or not sim.ennemis(moi, j):
			for l in [sim.unites[j], sim.batiments[j]]:
				for x in l:
					if x.pv > 0 and sim.distance(x, e) <= Simulation.OMBRE:
						return true
	return false

func voit(x: int, y: int) -> bool:
	return _visible[(y / 1000) * N + x / 1000] == 255

func sur_tablier(b: Entite, m: Vector2) -> bool:
	## Le doigt touche-t-il cette travée, là où elle est dessinée ?
	var z := _z_tablier(b.palier, _pieces.get(b.id, ["m"])[0], 0.5) * Z_PX
	return Vector2i((vers_carte(m + Vector2(0, z)) / 1000.0).floor()) == Vector2i(b.cx, b.cy)

func a_explore(p: Vector2i) -> bool:
	return sim.dedans(p) and explore[p.y * N + p.x] > 0

func maj_brouillard() -> void:
	## À appeler à chaque tour de simulation.
	if sim.tour % 4 != 0 and sim.tour > 2:
		return
	var avant := _composer()
	_visible.fill(0)
	var faits := {}
	for j in sim.joueurs.size():
		if sim.ennemis(moi, j):
			continue
		for l in [sim.unites[j], sim.batiments[j]]:
			for e in l:
				var r: int = sim.vision(e) if e.fini else 2
				var cx: int = e.x / 1000
				var cy: int = e.y / 1000
				var cle := (cy * N + cx) * 16 + r
				if faits.has(cle):
					continue
				faits[cle] = true
				var r2 := r * r + r
				for dy in range(-r, r + 1):
					var y := cy + dy
					if y < 0 or y >= N:
						continue
					var l2 := int(sqrt(float(r2 - dy * dy)))
					for i in range(y * N + maxi(0, cx - l2), y * N + mini(N - 1, cx + l2) + 1):
						_visible[i] = 255
						explore[i] = 130
	for j in sim.adversaires(moi):
		for b in sim.batiments[j]:
			if not vus.has(b.id) and (not Pieges.cache(b) or (_visible[b.cy * N + b.cx] == 255 and Pieges.repere(sim, moi, b))):
				for i in b.taille:
					if _visible[(b.cy + i) * N + b.cx + i] == 255:
						vus[b.id] = true
						break
	_tex_avant.update(Image.create_from_data(N, N, false, Image.FORMAT_L8, avant))
	_tex_vue.update(Image.create_from_data(N, N, false, Image.FORMAT_L8, _composer()))
	_passage = 0.0

func _composer() -> PackedByteArray:
	var r := explore.duplicate()
	for i in r.size():
		if _visible[i] == 255:
			r[i] = 255
	return r

func tout_reveler() -> void:
	explore.fill(130)
	for l in sim.batiments:
		for b in l:
			vus[b.id] = true
	_tex_vue.update(Image.create_from_data(N, N, false, Image.FORMAT_L8, explore))
	_passage = 1.0

func _process(dt: float) -> void:
	temps += dt
	_passage = minf(1.0, _passage + dt * 3.0)
	_brume.set_shader_parameter("passage", _passage)
	if sim.prochain_id != _dernier_id:
		for id in range(_dernier_id, sim.prochain_id):
			if sim.ents.has(id):
				vues[id] = _creer_vue(sim.ents[id])
		_dernier_id = sim.prochain_id
	var nb := 0
	for l in sim.unites:
		for e in l:
			_animer(e, vues[e.id])
	_nb_abrites.clear()
	_attendus.clear()
	for id in _sauts.keys():
		if temps - _sauts[id] > CHUTE:
			_sauts.erase(id)
	for l in sim.unites:
		for u in l:
			if u.abri > 0 and u.joueur == moi:
				_nb_abrites[u.abri] = _nb_abrites.get(u.abri, 0) + 1
			elif u.etat == Entite.EMBARQUE:
				_attendus[u.cible] = true
	for l in sim.batiments:
		nb += l.size() * 1000
		for e in l:
			nb += e.id
			_maj_batiment(e, vues[e.id])
	if nb != _nb_bat:
		_nb_bat = nb
		_maj_terrain()
	_avancer_effets(dt)
	ciel.avancer(dt)
	_brulants.clear()
	_mouches.clear()
	for g in sim.gisements:
		if g.type == "gibier" and vues.has(g.id) and vues[g.id].has("suite"):
			_maj_carcasse(g, vues[g.id])
	for l in sim.batiments:
		for b in l:
			if b.fini and b.type != "champ" and b.pv * 100 < b.pv_max * 65 and ecran.has_point(vers_ecran(b.x, b.y)) and est_visible(b):
				_brulants.append([vers_ecran(b.x, b.y), b.taille, 1.0 - float(b.pv) / b.pv_max, b.id])
	_fumees.queue_redraw()
	_feux.queue_redraw()
	_sous.queue_redraw()
	_sur.queue_redraw()

func _geste(ev: Dictionary) -> void:
	## Éclats et bruits des pouvoirs spatiaux.
	var p := vers_ecran(ev["x"], ev["y"])
	if not voit(ev["x"], ev["y"]) and ev["j"] != moi:
		return
	var ici := ecran.has_point(p)
	match ev["quoi"]:
		"creuse", "jaillit":
			eclats(p, 22, Color("8a7a68"))
			if ici:
				Son.jouer("ecroulement", -7, 300)
				Son.vibrer(60)
		"tremble":
			if ici:
				Son.jouer("ecroulement", -14, 500)
				Son.vibrer(120)
		"bond", "atterrit":
			eclats(p + Vector2(0, -8), 10, Color("ffb13c"))
			if ici:
				Son.jouer("mecha", -10, 250)
		"mirage":
			eclats(p + Vector2(0, -30), 20, Color("8affea"))
			if ici:
				Son.jouer("soin", -6, 400)
		"puits":
			if ici:
				Son.jouer("ecroulement", -12, 400)
		"dome_tombe":
			eclats(p + Vector2(0, -40), 26, Color("7fd8ff"))
		"passe", "porte":
			eclats(p + Vector2(0, -30), 6 if ev["quoi"] == "passe" else 26, Color("c08bff"))
			eclats(vers_ecran(ev["x2"], ev["y2"]) + Vector2(0, -30), 6 if ev["quoi"] == "passe" else 26, Color("c08bff"))
			if ici:
				Son.jouer("soin", -12, 500)

func _case_ecran(c: Vector2i, marge: float) -> PackedVector2Array:
	## Le losange d'une case, aux bords irréguliers.
	var r := PackedVector2Array()
	for k in [Vector2(0, 0), Vector2(0.5, -0.04), Vector2(1, 0), Vector2(1.04, 0.5), Vector2(1, 1), Vector2(0.5, 1.04), Vector2(0, 1), Vector2(-0.04, 0.5)]:
		var a := sin(c.x * 12.9 + c.y * 78.2 + k.x * 31.0 + k.y * 57.0) * 0.07
		var q: Vector2 = Vector2(c) + Vector2(0.5, 0.5) + (k - Vector2(0.5, 0.5)) * (1.0 + marge + a)
		r.append(vers_ecran(int(q.x * 1000), int(q.y * 1000)))
	return r

func _dessiner_espace() -> void:
	## Au ras du sol : glace, tunnels, puits de gravité, portes.
	for c in sim.glaces:
		var o := vers_ecran(c.x * 1000 + 500, c.y * 1000 + 500)
		if not ecran.grow(80).has_point(o) or not a_explore(c):
			continue
		var reste: float = clampf((sim.glaces[c] - sim.tour) / 100.0, 0.25, 1.0)
		_sous.draw_colored_polygon(_case_ecran(c, 0.10), Color(0.62, 0.84, 0.95, 0.55 * reste))
		_sous.draw_colored_polygon(_case_ecran(c, 0.02), Color(0.86, 0.95, 1.0, 0.85 * reste))
		var g := Vector2(sin(c.x * 7.1 + c.y * 3.3), cos(c.x * 2.7 + c.y * 9.1)) * Vector2(18, 8)
		_sous.draw_polyline(PackedVector2Array([o + g, o + g * 0.2 + Vector2(6, 3), o - g + Vector2(-4, 5)]), Color(0.55, 0.78, 0.92, 0.7 * reste), 1.6, true)
	for l in sim.unites:
		for u in l:
			if u.mode == Espace.SOUS_TERRE and (u.joueur == moi or voit(u.x, u.y)):
				var p := pos(u)
				var fort := 1.0 if u.mode_t == 0 else 2.2
				for k in 5:
					var a: float = k * 1.26 + u.id
					var h := absf(sin(temps * 9.0 + k * 2.0)) * 4.0 * fort
					_ellipse_pleine(p + Vector2(cos(a) * 13, sin(a) * 6 - h), 9.0 + 3.0 * fort, Color(0.42, 0.36, 0.30, 0.9))
				if u.mode_t > 0:
					_ellipse(_sous, p, 34 + 60 * fposmod(temps * 1.6, 1.0), Color(1, 0.75, 0.4, 1.0 - fposmod(temps * 1.6, 1.0)), 4.0)
	for x in sim.puits:
		var p := vers_ecran(x[1], x[2])
		var r: float = 68.0 * Espace.PUITS / 1000.0
		_ellipse_pleine(p, r, Color(0.16, 0.05, 0.30, 0.30))
		for k in 4:
			var t := 1.0 - fposmod(temps * 0.9 + k * 0.25, 1.0)
			_ellipse(_sous, p, r * t, Color(0.62, 0.36, 1.0, 0.85 * (1.0 - t * 0.6)), 3.5)
		_ellipse_pleine(p, 20, Color(0.02, 0.01, 0.05, 0.95))
	for x in sim.portails:
		var plein: bool = sim.tour >= x[5]
		for k in 2:
			var p := vers_ecran(x[1 + 2 * k], x[2 + 2 * k])
			if plein:
				_ellipse_pleine(p, 44, Color(0.45, 0.22, 0.95, 0.35))
			for i in 3:
				_ellipse(_sous, p, (44.0 if plein else 44.0 * fposmod(temps + i * 0.33, 1.0)) + i * 5, Color(1.0, 0.72, 0.30, 0.8 - i * 0.22), 3.0)

func _ellipse_pleine(p: Vector2, r: float, c: Color) -> void:
	_sous.draw_set_transform(p, 0, Vector2(1, 0.5))
	_sous.draw_circle(Vector2.ZERO, r, c, true, -1, true)
	_sous.draw_set_transform(Vector2.ZERO)

func _dessiner_dehors() -> void:
	## Au-dessus de tout le monde : dômes et portes dressées.
	for u in sim.porteurs:
		if Espace.dome_actif(sim, u) and est_visible(u):
			var p := pos(u)
			var r: float = 68.0 * Espace.DOME / 1000.0
			var plein: float = float(u.charge) / Espace.capacite(sim, u)
			var pts := PackedVector2Array()
			for k in 33:
				pts.append(p + Vector2(cos(PI + PI * k / 32.0) * r, sin(PI + PI * k / 32.0) * r * 0.62))
			for k in 33:
				pts.append(p + Vector2(cos(PI * k / 32.0) * r, sin(PI * k / 32.0) * r * 0.5))
			var c := Color("ff8a5a").lerp(Color("5fd0ff"), plein)
			var choc := 1.0 if sim.tour - u.vu_t < 4 and u.vu_t > 0 else 0.0
			_sur.draw_colored_polygon(pts, Color(c, 0.07 + 0.10 * choc))
			_sur.draw_polyline(pts, Color(c.lightened(0.3), 0.45 + 0.4 * choc), 2.5, true)
	for x in sim.portails:
		if sim.tour < x[5]:
			continue
		for k in 2:
			var p := vers_ecran(x[1 + 2 * k], x[2 + 2 * k]) + Vector2(0, -46)
			if not voit(x[1 + 2 * k], x[2 + 2 * k]):
				continue
			_sur.draw_set_transform(p, 0, Vector2(0.62, 1))
			_sur.draw_circle(Vector2.ZERO, 46, Color(0.40, 0.18, 0.90, 0.40 + 0.08 * sin(temps * 4)), true, -1, true)
			for i in 3:
				_sur.draw_arc(Vector2.ZERO, 14 + 10 * i, temps * (2.0 + i) + k, temps * (2.0 + i) + k + 3.6, 24, Color(0.80, 0.62, 1.0, 0.8), 3, true)
			_sur.draw_arc(Vector2.ZERO, 46, 0, TAU, 48, Color("ffcf7a"), 5, true)
			_sur.draw_set_transform(Vector2.ZERO)

func _sillage(c: Vector2, id: int) -> void:
	## Des ronds dans l'eau autour des roues.
	for i in 3:
		var t := fposmod(temps * 0.8 + i / 3.0 + id * 0.17, 1.0)
		_sous.draw_set_transform(c, 0, Vector2(1, 0.5))
		_sous.draw_arc(Vector2.ZERO, 22 + 34 * t, 0, TAU, 28, Color(0.92, 0.98, 1.0, 0.75 * (1.0 - t)), 3.0, true)
	_sous.draw_set_transform(Vector2.ZERO)

func remplacer(s: Simulation) -> void:
	## Partie en réseau : l'hôte a renvoyé l'état exact, on redessine tout.
	for id in vues.keys():
		retirer(id)
	sim = s
	_dernier_id = 0
	_nb_bat = -1

func retirer(id: int) -> void:
	if vues.has(id):
		vues[id]["n"].queue_free()
		if vues[id].has("haut"):
			vues[id]["haut"].queue_free()
		vues.erase(id)

func _creer_vue(e: Entite) -> Dictionary:
	var n := Node2D.new()
	n.position = vers_ecran(e.x, e.y)
	var v := {"n": n, "nom": "", "sens": 1.0 if e.id % 2 == 0 else -1.0, "phase": e.id * 0.37}
	var nom := e.type
	match e.type:
		"arbre":
			# Trois climats selon la carte : tempéré, doré ou méridional
			var bois: Array = [[0, 1, 2, 0, 1], [7, 1, 8, 7, 0], [5, 1, 6, 5, 0]][sim.graine % 3]
			nom = "cristal_%d" % ((e.cx / 7 + e.cy / 7 + sim.graine) % 3) if sim.planete != "" else "arbre_%d" % (bois if (e.cx / 9 + e.cy / 9) % 3 != 0 else [3, 4, 3, 4, bois[2]])[(e.cx * 7 + e.cy * 13) % 5]
		"baies": nom = "mousse" if sim.planete != "" else "baies"
		"poisson":
			return v  # dessiné à fleur d'eau, voir _dessiner_dessous
		"rocher", "minerai", "filon": nom = "%s_%d" % [e.type, (e.cx + e.cy) % 2]
		"epave": nom = "epave_1" if e.espece in Simulation.AVIATION else "epave_0"
		"debris", "flottant": nom = "%s_%d" % [e.type, e.id % 2]
		"coffre": nom = e.espece
		"gibier": nom = "carcasse_" + e.espece if e.espece != "" else "gibier"
	if e.genre == Entite.BATIMENT:
		nom = ""
		(_couche_sol if e.type in ["champ", "pont", "piege"] else _couche).add_child(n)
		if e.type == "pont":
			n.position.y += AVANT
	else:
		(_couche_air if e.type in Simulation.AVIATION else (_couche_sol if e.type in ["nappe", "flottant"] else _couche)).add_child(n)
		if e.genre == Entite.GISEMENT or e.joueur < 0:
			_habiller(v, nom, e.joueur)
		if e.genre == Entite.GISEMENT:
			# Léger désordre naturel
			n.position += Vector2((e.cx * 31 + e.cy * 17) % 21 - 10, (e.cx * 13 + e.cy * 29) % 13 - 6)
			if e.type == "gibier" and e.espece != "":
				_etendre(v)
				_maj_carcasse(e, v)
			elif e.type == "gibier":  # partie commencée avant la 0.11
				n.scale = Vector2.ONE * clampf(0.35 + e.pv_max / 1000000.0, 0.4, 1.0)  # une petite proie, un petit tas
			if e.espece == "riche":
				n.scale = Vector2.ONE * 1.5
			if e.type == "matiere":
				n.scale = Vector2.ONE * 1.35
			if e.type in ["arbre", "baies"]:
				n.scale = Vector2.ONE * (0.88 + ((e.cx * 11 + e.cy * 5) % 7) * 0.04)
	if e.type == "villageois":
		var p := Sprite2D.new()
		p.scale = Vector2(0.2, 0.2)
		p.position = Vector2(-9, -27)
		n.add_child(p)
		v["charge"] = p
	return v

func _etendre(v: Dictionary) -> void:
	## Deux images superposées : l'état présent, et le suivant qui apparaît par-dessus.
	v["suite"] = v["base"].duplicate()
	v["n"].add_child(v["suite"])
	v["n"].scale.x = v["sens"]

func _maj_carcasse(e: Entite, v: Dictionary) -> void:
	## Le couteau mène de l'animal couché au squelette ; le temps, lui, mène droit aux os.
	var pris := 1.0 - float(e.quantite + e.pourri) / e.pv_max
	var gate := float(e.pourri) / e.pv_max
	var etat := 0.0
	for x in [[0.0, 0.06], [0.28, 0.4], [0.68, 0.82]]:  # peau ouverte, quartiers, os
		etat += smoothstep(x[0], x[1], pris)
	var a := int(etat)
	var b := mini(a + 1, 4)
	var k := etat - a
	if gate > 0.0:
		a = roundi(etat)
		b = 3
		k = smoothstep(0.3, 0.6, gate)
		if gate > 0.65 or a == 3:
			a = 3
			b = 4
			k = smoothstep(0.65, 0.85, gate)
	_montrer_carcasse(v, a, b, k)
	var n: Node2D = v["n"]
	n.modulate = Color.WHITE.lerp(Color(0.62, 0.64, 0.5), minf(1.0, gate * 2.0))
	n.modulate.a = 1.0 - smoothstep(0.8, 1.0, gate)
	n.scale.y = 1.0 - 0.18 * minf(1.0, gate * 1.6)  # elle s'affaisse
	n.rotation = 0.012 * sin(temps * 9.0) if pris > 0.0 and sim.tour - e.avance < 3 else 0.0
	if gate < 0.8 and sim.tour - e.avance > Simulation.FRAICHEUR / 2:
		_mouches.append([n.position, clampf(e.pv_max / 400000.0, 0.5, 1.4), e.id])

func _montrer_carcasse(v: Dictionary, a: int, b: int, k: float) -> void:
	v["base"].frame = a
	v["suite"].frame = b
	v["base"].modulate.a = 1.0 - smoothstep(0.5, 1.0, k)
	v["suite"].modulate.a = smoothstep(0.0, 0.5, k)

func _laisser_os(id: int) -> void:
	## Tout est mangé : les derniers os restent un moment, puis s'effacent.
	var v: Dictionary = vues[id]
	vues.erase(id)
	_montrer_carcasse(v, 3, 4, 0.0)
	var n: Node2D = v["n"]
	n.rotation = 0.0
	var t := n.create_tween()
	t.tween_method(func(k): _montrer_carcasse(v, 3, 4, k), 0.0, 1.0, 5.0)
	t.tween_interval(20.0)
	t.tween_property(n, "modulate:a", 0.0, 15.0)
	t.tween_callback(n.queue_free)

func _habiller(v: Dictionary, nom: String, j: int) -> void:
	v["nom"] = nom
	var f: Array = fiches()[nom]
	for cle in ["base", "equipe"]:
		var tex := Style.image(nom if cle == "base" else nom + "_e")
		if not v.has(cle):
			if tex == null:
				continue
			v[cle] = Sprite2D.new()
			v["n"].add_child(v[cle])
		var s: Sprite2D = v[cle]
		s.texture = tex
		s.hframes = f[4]
		s.vframes = f[5]
		s.frame = 0
		s.centered = false
		s.offset = -Vector2(f[2], f[3]) / S
		s.scale = Vector2(S, S)
		if cle == "equipe":
			s.modulate = couleur(j)

## Apparence selon l'âge : certains dessins servent plusieurs époques.
static func apparence(type: String, age: int, id := 0) -> String:
	if Simulation.est_animal(type):
		return type
	match type:  # ce que les âges d'après la fusée ont en propre
		"foyer" when age >= 10: return "foyer_%d" % (10 if age < 12 else (12 if age < 14 else 14))
		"melee", "lance", "tir" when age >= 12: return type + "_12"
		"station", "terraformeur", "portail", "titan", "vaisseau", "rover", "foreur", "bouclier", "glacier", "araignee", "sauteur", "mirage", "tisseur", "passeur": return type + "_0"
	age = mini(age, 9)
	match type:
		"champ": return "champ_%d" % (0 if age < 5 else (5 if age < 8 else 8))
		"fusee": return "fusee_9"
		"mine": return "mine_%d" % [1, 1, 1, 3, 3, 5, 5, 5, 8, 8][age]
		"derrick": return "derrick_%d" % (5 if age < 8 else 8)
		"plateforme": return "plateforme_%d" % (6 if age < 8 else 8)
		"fonderie", "charrette": return "%s_%d" % [type, 2 if age < 5 else (5 if age < 8 else 8)]
		"marchand": return "marchand_%d" % (3 if age < 5 else (5 if age < 8 else 8))
		"villageois": return "villageois_%s_%d" % ["h" if id % 2 == 0 else "f", [0, 1, 1, 1, 1, 2, 2, 2, 3, 4][age]]
		"enclos": return "enclos_%d" % (0 if age < 5 else (5 if age < 8 else 8))
		"heros": return "heros_0"
		"tortue", "aigle", "ours", "dragon", "tigre", "renard": return type
		"belier": return "belier_%d" % [1, 1, 1, 3, 3, 5, 6, 6, 6, 9][age]
		"peche": return "peche_%d" % [0, 0, 0, 3, 3, 5, 5, 5, 8, 8][age]
		"navire": return "navire_%d" % [1, 1, 1, 3, 4, 5, 6, 6, 8, 9][age]
		"bombarde": return "bombarde_%d" % [3, 3, 3, 3, 4, 4, 6, 6, 8, 8][age]
		"transport": return "transport_%d" % [1, 1, 1, 1, 4, 4, 6, 6, 8, 8][age]
		"ballon": return "ballon_%d" % (4 if age < 6 else (6 if age < 8 else 8))
		"chasseur": return "chasseur_%d" % (6 if age < 7 else (7 if age < 9 else 9))
		"bombardier": return "bombardier_%d" % (5 if age < 6 else (6 if age < 8 else age))
		"pretre": return "pretre_%d" % (2 if age < 5 else (5 if age < 8 else 8))
		"paladin", "trappeur", "droujinnik", "repetition", "elephant", "samourai", "hospitalier", "plaines", "orgue", "terrecuite", "chakram", "ninja": return "%s_%d" % [type, 0 if age < 6 else 1]
		"eglise", "universite": return "%s_%d" % [type, 3 if age < 5 else (5 if age < 8 else 8)]
		"aerodrome": return "aerodrome_%d" % (4 if age < 6 else (6 if age < 9 else 9))
		"port": return "port_%d" % [0, 0, 3, 3, 3, 5, 5, 5, 8, 8][age]
		"centrale", "silo": return "%s_%d" % [type, 7 if age < 9 else 9]
		"serveur", "dome", "drone", "robot": return "%s_%d" % [type, 8 if age < 9 else 9]
		"cargo": return "cargo_%d" % (6 if age < 8 else mini(age, 9))
		"helico": return "helico_%d" % clampi(age, 7, 9)
		"chateau": return "chateau_%d" % maxi(age, 2)
		"mur", "porte": return "%s_x_%d" % [type, age]
		"pont": return "pont_%d_m_x" % Ponts.palier(age)
		"piege", "obstacle": return "piege_" + Pieges.version(type, age)
		"soin": return "soin_%d" % (3 if age < 5 else (5 if age < 8 else 8))
		"atelier", "monte": return "%s_%d" % [type, maxi(age, 1)]
		"marche", "siege": return "%s_%d" % [type, maxi(age, 2)]
	return "%s_%d" % [type, age]

static func demeure(nom: String, civ: String) -> String:
	## Le même bâtiment, dans l'architecture de son peuple s'il en a une.
	return "%s_%s" % [nom, civ] if civ != "europe" and fiches().has("%s_%s" % [nom, civ]) else nom

const RANGS := [Vector2(-17, -6), Vector2(15, -9), Vector2(-3, 10)]

static func dense(e: Entite) -> bool:
	return troupes and Donnees.unites[e.type].get("famille", "") in ["infanterie", "tireurs"]

func hauteur(e: Entite) -> Vector2:
	## Les engins volants sont dessinés au-dessus de leur case.
	if e.mode == Espace.BOND:  # une parabole entre le départ et l'arrivée
		var tout := maxf(1.0, Vector2(e.dest - e.prise).length())
		var t := clampf(Vector2(e.x - e.prise.x, e.y - e.prise.y).length() / tout, 0, 1)
		return Vector2(0, -(50.0 + tout * 0.012) * 4.0 * t * (1.0 - t))
	if _sauts.has(e.id):
		return Vector2(0, -80.0 * maxf(0.0, 1.0 - (temps - _sauts[e.id]) / CHUTE))
	if not e.type in Simulation.AVIATION:
		return Vector2(0, -_hauteur_pont(e)) if not sim.ponts.is_empty() and e.genre == Entite.UNITE and not e.type in Simulation.MARINE else Vector2.ZERO
	return Vector2(0, -80.0 * vues[e.id].get("alt", 1.0) if vues.has(e.id) else -80.0)

func _multiplier(v: Dictionary, e: Entite, nom: String) -> void:
	## Dessine une petite troupe au lieu d'un seul soldat ; elle s'éclaircit avec les pertes.
	for x in v.get("troupe", []):
		x[0].queue_free()
	v["troupe"] = []
	if not dense(e):
		return
	for i in 3:
		var n := Node2D.new()
		n.position = RANGS[i]
		n.show_behind_parent = RANGS[i].y < 0
		var x := [n]
		for cle in ["base", "equipe"]:
			if v.has(cle):
				var s: Sprite2D = v[cle].duplicate()
				n.add_child(s)
				x.append(s)
		v["n"].add_child(n)
		v["troupe"].append(x)

const AVANT := 26.0  # un pont se dessine après les navires qui passent dessous
const PONT_H := 0.42  # hauteur du tablier, voir outils/rendu/ponts.py
const Z_PX := 58.8

func _piece_de(b: Entite) -> Array:
	## Quelle image pour cette travée, selon sa place entre les deux rives.
	var v := Vector2i(0, 1) if b.sens == 1 else Vector2i(1, 0)
	var c := Vector2i(b.cx, b.cy)
	var rang := 0
	while sim.eau.has(c - v * (rang + 1)):
		rang += 1
	var reste := 0
	while sim.eau.has(c + v * (reste + 1)):
		reste += 1
	var l := rang + reste + 1
	if b.levis != Ponts.FIXE:
		var pres := false
		for d in [-v, v]:
			var x: Entite = sim.ponts.get(c + d)
			pres = pres or (x != null and x.levis >= Ponts.MOBILE)
		return [["l", "l", "k", "u"][b.levis], "t" if pres else ("v" if b.levis == Ponts.LEVE else ""), rang, l]
	if b.palier < 2:
		return ["m", "", rang, l]
	var g := "p" if l == 1 else ("a" if rang == 0 else ("b" if reste == 0 else "m"))
	return [g, "y" if b.palier >= 4 and g == "m" and rang % 4 == 1 else ("c" if b.palier == 4 and l > 4 else ""), rang, l]

func _maj_pieces() -> void:
	var sig := sim.ponts.size()
	for p in sim.ponts:
		var b: Entite = sim.ponts[p]
		sig = (sig * 31 + b.id * 8 + b.palier * 5 + b.levis) & 0xffffffffff
	if sig == _pieces_sig:
		return
	_pieces_sig = sig
	_pieces.clear()
	for p in sim.ponts:
		_pieces[sim.ponts[p].id] = _piece_de(sim.ponts[p])

func _hauteur_pont(e: Entite) -> float:
	var q := Vector2(lerpf(e.px, e.x, melange), lerpf(e.py, e.y, melange)) / 1000.0
	var b: Entite = sim.ponts.get(Vector2i(q.floor()))
	if b == null or not _pieces.has(b.id):
		return 0.0
	var t := q.y - floorf(q.y) if b.sens == 1 else q.x - floorf(q.x)
	return _z_tablier(b.palier, _pieces[b.id][0], t) * Z_PX

static func _z_tablier(palier: int, piece: String, t: float) -> float:
	if palier < 2:
		return 0.14
	match piece:
		"a": return lerpf(0.05, PONT_H, t)
		"b": return lerpf(PONT_H, 0.05, t)
		"m": return PONT_H
	return 0.12

func _maj_pont(e: Entite, v: Dictionary) -> void:
	_maj_pieces()
	var n: Node2D = v["n"]
	n.visible = est_visible(e)
	var x: Array = _pieces.get(e.id, ["m", "", 0, 1])
	var axe := "y" if e.sens == 1 else "x"
	var nom := "pont_%d_%s_%s" % [e.palier, x[0], axe]
	if v["nom"] != nom:
		_habiller(v, nom, e.joueur)
		v["base"].position = Vector2(0, -AVANT)
	# Le tracé se devine d'abord sur l'eau, puis la travée prend corps
	var part := 1.0 if e.fini else clampf(float(e.avance) / (sim.carac(e)["temps"] * 100), 0, 1)
	n.modulate.a = 1.0 if e.fini else 0.28 + 0.55 * part
	if part > 0.0 and part < 1.0 and n.visible and randf() < 0.02:
		eclats(vers_ecran(e.x, e.y) + Vector2(randf_range(-30, 30), randf_range(-10, 10)), 2, Color("b9a07a"))
	var haut: String = x[1] if e.fini else ""
	if v.get("haut_nom", "") != haut + nom:
		v["haut_nom"] = haut + nom
		if v.has("haut"):
			v["haut"].queue_free()
			v.erase("haut")
		if haut != "":
			_elever(e, v, haut, axe, x)
	if v.has("haut"):
		v["haut"].visible = n.visible

func _elever(e: Entite, v: Dictionary, haut: String, axe: String, x: Array) -> void:
	## Pylônes, tours et câbles : parmi les passants, qui marchent devant ou derrière.
	var z := _z_tablier(e.palier, x[0], 0.5) * Z_PX
	var h := Node2D.new()
	h.position = vers_ecran(e.x, e.y) + Vector2(0, -z)
	_couche.add_child(h)
	v["haut"] = h
	if haut != "c":
		var nom := "pont_%d_%s_%s" % [e.palier, haut, axe]
		var f: Array = fiches()[nom]
		for cle in [nom, nom + "_e"]:
			var tex := Style.image(cle)
			if tex:
				var s := Sprite2D.new()
				s.texture = tex
				s.centered = false
				s.offset = -Vector2(f[2], f[3]) / S
				s.scale = Vector2(S, S)
				s.position = Vector2(0, z)
				if cle != nom:
					s.modulate = couleur(e.joueur)
				h.add_child(s)
	if e.palier == 4 and x[3] > 4 and x[0] in ["a", "b", "m"]:
		var rang: int = x[2]
		var l: int = x[3]
		h.draw.connect(func(): _cables(h, e.sens, x[0], rang, l, z))
		h.queue_redraw()

static func _z_cable(s: float, l: int) -> float:
	## Hauteur du câble porteur à la distance `s` de la première rive.
	var der := 1 + (l - 3) / 4 * 4  # rang du dernier pylône
	if s <= 1.5:
		return 0.12 + 1.24 * pow(s / 1.5, 1.6)
	if s >= der + 0.5:
		return 0.12 + 1.24 * pow(maxf(0.0, (l - s) / (l - der - 0.5)), 1.6)
	var t := fmod(s - 1.5, 4.0) / 4.0
	return 0.62 + 0.74 * pow(2.0 * t - 1.0, 2.0)

func _cables(h: Node2D, sens: int, piece: String, rang: int, l: int, z: float) -> void:
	for v in [-0.40, 0.40]:
		var pts := PackedVector2Array()
		for i in 9:
			var t := i / 8.0
			var p := Vector2(v, t - 0.5) if sens == 1 else Vector2(t - 0.5, v)
			var q := vers_ecran(p.x * 1000, p.y * 1000) + Vector2(0, z - _z_cable(rang + t, l) * Z_PX)
			pts.append(q)
			var bas := vers_ecran(p.x * 1000, p.y * 1000) + Vector2(0, z - (_z_tablier(4, piece, t) + 0.1) * Z_PX)
			if i % 2 == 1 and q.y < bas.y - 2:
				h.draw_line(q, bas, Color("aeb4b8", 0.9), 1.0, true)
		h.draw_polyline(pts, Color("d8453a").darkened(0.15), 2.6, true)

func _maj_batiment(e: Entite, v: Dictionary) -> void:
	if e.type == "pont":
		_maj_pont(e, v)
		return
	if e.type in Pieges.TYPES:
		var image := apparence(e.type, sim.joueurs[e.joueur]["age"])
		if image in ["piege_frise", "piege_barbele"] and not sim.pieges.has(Vector2i(e.cx + 1, e.cy)) and not sim.pieges.has(Vector2i(e.cx - 1, e.cy)) and (sim.pieges.has(Vector2i(e.cx, e.cy + 1)) or sim.pieges.has(Vector2i(e.cx, e.cy - 1))):
			image += "_y"
		if v["nom"] != image:
			_habiller(v, image, e.joueur)
		v["n"].visible = est_visible(e)
		v["n"].modulate.a = 1.0 if e.fini else 0.3 + 0.5 * clampf(float(e.avance) / (sim.carac(e)["temps"] * 100), 0, 1)
		return
	v["n"].visible = est_visible(e)
	var age: int = sim.joueurs[e.joueur]["age"]
	var nom := apparence(e.type, age) if not v.has("parti") else "fusee_pas"
	if e.type == "mine" and age >= 5 and "foreuse" in sim.joueurs[e.joueur]["techs"]:
		nom += "_f"
	nom = demeure(nom, sim.joueurs[e.joueur]["civ"])
	if e.type in Simulation.MURS:
		nom = "%s_%s_%d" % [e.type, _murs_sens.get(e.id, "t" if e.type == "mur" else "x"), mini(age, 9)]
	var c: int = sim.carac(e)["temps"] * 100
	var part := 1.0 if e.fini else clampf(float(e.avance) / c, 0, 1)
	if v["nom"] != nom:
		if v.has("equipe"):
			v["equipe"].queue_free()
			v.erase("equipe")
		_habiller(v, nom, e.joueur)
	if not e.fini or v.has("chantier"):
		_maj_chantier(e, v, part, age)
	elif e.type in ["mine", "fonderie"]:
		v["base"].modulate = Color(0.62, 0.62, 0.68) if e.arret else Color.WHITE
	elif e.type == "enclos" and v["n"].visible:
		_troupeau(v)

const LOURDS := ["mammouth", "bison", "rhinolaineux", "aurochs", "ours_cavernes", "panda"]
var _gains: Array = []  # [position, texte, début]

func _troupeau(v: Dictionary) -> void:
	## Cinq moutons vont et viennent entre l'herbe, le foin et l'abri.
	var f: Array = fiches()["mouton"]
	if not v.has("moutons"):
		v["moutons"] = []
		for i in 5:
			var s := Sprite2D.new()
			s.texture = Style.image("mouton")
			s.hframes = f[4]
			s.vframes = f[5]
			s.centered = false
			s.offset = -Vector2(f[2], f[3]) / S
			s.scale = Vector2(S, S) * 0.86
			v["n"].add_child(s)
			var p := _coin_enclos()
			v["moutons"].append({"s": s, "p": p, "but": p, "t": temps + randf_range(0, 6), "sens": 1.0})
	var dt := get_process_delta_time()
	for m in v["moutons"]:
		var s: Sprite2D = m["s"]
		var d: Vector2 = m["but"] - m["p"]
		var img := 0
		if d.length() > 1.0:
			m["p"] += d.normalized() * minf(d.length(), 11.0 * dt)
			img = 1 + int(temps * 5.0 + m["t"]) % 4
			m["sens"] = signf(d.x) if absf(d.x) > 1.0 else m["sens"]
			m["t"] = temps + randf_range(3, 9)
		elif temps > m["t"]:
			m["but"] = _coin_enclos()
		else:
			img = 5 if fmod(m["t"], 2.0) < 1.4 else 0
		s.frame = img + f[4] * (0 if d.y >= -1.0 else 2)
		s.position = m["p"]
		s.scale.x = S * 0.86 * m["sens"]
	# Le plus proche passe devant
	v["moutons"].sort_custom(func(a, b): return a["p"].y < b["p"].y)
	var n: Node2D = v["n"]
	for m in v["moutons"]:
		n.move_child(m["s"], -1)

func _coin_enclos() -> Vector2:
	for i in 20:
		var p := Vector2(randf_range(-20, 92), randf_range(-42, 26))
		if absf(p.x) / 131.0 + absf(p.y) / 66.0 < 0.70 and not (p.y > 12 and p.x < 60):
			return p
	return Vector2(20, -10)

const SOL_CHANTIER := 0.12  # terrassement, puis fondations jusqu'à deux fois cette part

func _maj_chantier(e: Entite, v: Dictionary, part: float, age: int) -> void:
	## Terrassement, fondations, charpente, échafaudage, murs rang par rang, et le toit pour finir.
	var n: Node2D = v["n"]
	if e.fini:
		for x in v["chantier"].values():
			x.queue_free()
		v.erase("chantier")
		for cle in ["base", "equipe"]:
			if v.has(cle):
				v[cle].visible = true
				v[cle].material = null
		return
	if not v.has("chantier"):
		v["chantier"] = {}
	var d: Dictionary = v["chantier"]
	var f: Array = fiches()[v["nom"]]
	var acier := 1 if age >= 5 else 0
	var haute: bool = not e.type in Simulation.PASSIFS and not e.type in ["champ", "plateforme"]
	var sol := "pilotis_3" if e.type == "port" else "nappe" if e.type == "plateforme" else ("chantier_%d" % e.taille if part < SOL_CHANTIER else "fondations_%d" % e.taille)
	_piece(n, d, "sol", sol, 0)
	d["sol"].visible = e.type != "champ" or part < 0.3
	if haute:
		_piece(n, d, "charpente", "charpente_%d_%d" % [e.taille, acier], 1)
		_piece(n, d, "echafaudage", "echafaudage_%d_%d" % [e.taille, acier], -1)
		# L'ossature se dresse, puis disparaît derrière les murs et sous le toit
		_monter(d["charpente"], e.taille, clampf((part - 0.20) / 0.22, 0, 1) * 215.0, 1.0)
		d["charpente"].visible = part > 0.20 and part < 0.93
		_monter(d["echafaudage"], e.taille, clampf((part - 0.34) / 0.16, 0, 1) * 330.0, 1.0)
		d["echafaudage"].visible = part > 0.34 and part < 0.96
	var debut := 0.36 if haute else 0.22
	var total: float = f[3] + e.taille * 24.0
	for cle in ["base", "equipe"]:
		if v.has(cle):
			v[cle].visible = part > debut
			_monter(v[cle], e.taille, clampf((part - debut) / (0.97 - debut), 0, 1) * total, clampf((part - debut) / 0.5, 0, 1))
	if part > SOL_CHANTIER and randf() < 0.02 and n.visible:
		eclats(n.position + Vector2(randf_range(-40, 40) * e.taille, randf_range(-6, 12) * e.taille), 2, Color("b9a07a"))

func _piece(n: Node2D, d: Dictionary, cle: String, nom: String, rang: int) -> void:
	if not d.has(cle):
		var s := Sprite2D.new()
		s.centered = false
		s.scale = Vector2(S, S)
		n.add_child(s)
		if rang >= 0:
			n.move_child(s, rang)
		d[cle] = s
	if d[cle].get_meta("nom", "") != nom:
		var f: Array = fiches()[nom]
		d[cle].set_meta("nom", nom)
		d[cle].texture = Style.image(nom)
		d[cle].offset = -Vector2(f[2], f[3]) / S

func _monter(s: Sprite2D, taille: int, niveau: float, part: float) -> void:
	var m: ShaderMaterial = s.material
	if m == null:
		m = ShaderMaterial.new()
		m.shader = load("res://jeu/chantier.gdshader")
		m.set_shader_parameter("ancre", -s.offset * S)
		m.set_shader_parameter("taille", float(taille))
		s.material = m
	m.set_shader_parameter("niveau", niveau)
	m.set_shader_parameter("part", part)

func pos(e: Entite) -> Vector2:
	return vers_ecran(lerpf(e.px, e.x, melange), lerpf(e.py, e.y, melange))

func _animer(e: Entite, v: Dictionary) -> void:
	var n: Node2D = v["n"]
	n.visible = e.abri == 0 and est_visible(e)
	if not n.visible:
		return
	if e.joueur >= 0:
		var nom := apparence(e.type, sim.joueurs[e.joueur]["age"], e.id)
		var o := _outil(e)
		if o != "":
			nom += "_" + o
		if v["nom"] != nom:
			_habiller(v, nom, e.joueur)
			_multiplier(v, e, nom)
	n.position = pos(e)
	if e.leurre > 0:  # les nôtres se devinent ; les leurs trompent l'œil
		n.modulate = Color(0.75, 1.0, 1.0, 0.55 + 0.12 * sin(temps * 5.0 + v["phase"])) if not sim.ennemis(moi, e.joueur) else Color.WHITE
	var dir := Vector2i(e.x - e.px, e.y - e.py)
	var img := 0
	var c := sim.carac(e)
	if e.mode == Espace.BOND:
		img = 6
	elif absi(dir.x) + absi(dir.y) > 60:
		img = 1 + int(temps * (9.0 if not c.get("gros", false) and not e.type in LOURDS else 7.0) + v["phase"]) % 4
	else:
		var g: Entite = null
		if e.joueur < 0 and e.cible == 0 and sin(temps * 0.35 + v["phase"] * 3.0) > 0.1:
			img = 5  # tête basse : il broute
		if e.etat == Entite.RECOLTE or e.etat == Entite.CONSTRUIT:
			var ph := fmod(temps * 1.3 + v["phase"], 1.0)
			img = 5 if ph < 0.55 else 6
			g = sim.ents.get(e.gisement if e.etat == Entite.RECOLTE else e.cible)
			if ph < v.get("ph", 0.0):
				v["frappe"] = false
			if ph > 0.55 and not v.get("frappe", false):
				v["frappe"] = true
				_bruit_travail(e, g)
			v["ph"] = ph
		elif e.cible != 0:
			g = sim.ents.get(e.cible)
			if e.recharge > c["cadence"] - 4:
				img = 6
			elif e.recharge > 0 and e.recharge < 5:
				img = 5
		if g:
			dir = Vector2i(g.x - e.x, g.y - e.y)
	if absi(dir.x) + absi(dir.y) > 60:
		_orienter(v, dir)
	n.scale.x = v["sens"]
	if e.type in Simulation.MARINE:
		n.position.y += 1.6 * sin(temps * 1.9 + v["phase"])
		n.rotation = 0.018 * sin(temps * 1.3 + v["phase"])
		# Sous un pont, ou tout près, le navire se dessine avant le tablier
		var sous := false
		if not sim.ponts.is_empty():
			for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				sous = sous or sim.ponts.has(sim.case_de(e) + d)
		var ou := _couche_sol if sous else _couche
		if n.get_parent() != ou:
			n.reparent(ou, false)  # sinon un navire tourné vers la gauche se retourne
	elif e.mode == Espace.BOND or _sauts.has(e.id) or (not sim.ponts.is_empty() and not e.type in Simulation.AVIATION):
		n.position += hauteur(e)
	elif e.type in Simulation.AVIATION:
		var bas: bool = (_attendus.has(e.id) and absi(dir.x) + absi(dir.y) <= 60) or v.get("pose", -9.0) > temps
		v["alt"] = move_toward(v.get("alt", 1.0), 0.12 if bas else 1.0, get_process_delta_time() * 1.4)
		n.position += hauteur(e) + Vector2(0, 4.0 * sin(temps * 1.6 + v["phase"]))
	var col: int = fiches()[v["nom"]][4]
	var cadre: int = (img if col == 7 else maxi(0, img - 5)) + v.get("ligne", 1) * col
	if e.type == "charrette" and absi(dir.x) + absi(dir.y) > 60:
		cadre = int(temps * 5.0 + v["phase"]) % 2 + v.get("ligne", 1) * col
	if col == 6:
		cadre = _pecher(e, v) + v.get("ligne", 1) * col
	v["base"].frame = cadre
	if v.has("equipe"):
		v["equipe"].frame = cadre
	var reste := ceili(4.0 * e.pv / e.pv_max)
	for i in v.get("troupe", []).size():
		var x: Array = v["troupe"][i]
		x[0].visible = reste > i + 1
		if x[0].visible:
			# Chacun marche et frappe à son rythme
			var k := img
			if img in [1, 2, 3, 4]:
				k = 1 + (img + i) % 4
			elif img >= 5:
				k = [5, 6, 0][(img + i) % 3]
			for s in x.slice(1):
				s.frame = k + v.get("ligne", 1) * col
	var touche := e.vu_t > 0 and sim.tour - e.vu_t < 2
	n.modulate = Color(1.5, 1.35, 1.3) if touche else (Color(0.75, 0.8, 1.0, 0.5) if e.type == "ninja" and sim.cache(e) else Color.WHITE)
	if v.has("charge"):
		var p: Sprite2D = v["charge"]
		p.visible = e.charge > 3000 and e.etat != Entite.RECOLTE
		if p.visible:
			p.texture = Style.image("i_" + Donnees.ressources["ordre"][e.charge_type])

func _pecher(e: Entite, v: Dictionary) -> int:
	## Élan, lancer, filet posé, attente, relevé, prise à bord.
	var t := fposmod(temps + v["phase"] * 3.0, 4.4)
	var k := 0
	for fin in [0.6, 0.95, 1.7, 3.0, 3.75]:
		if t > fin:
			k += 1
	if k != v.get("temps_filet", k) and k in [2, 4]:
		var p: Vector2 = v["n"].position + Vector2([48, 78, 48][v.get("ligne", 1)] * v["sens"], [30, 4, -22][v.get("ligne", 1)])
		eclats(p, 8, Color(0.9, 0.97, 1.0))
	v["temps_filet"] = k
	return k

func _outil(e: Entite) -> String:
	## Au travail, chaque métier a son outil.
	if e.type == "peche":
		return "filet" if e.etat == Entite.RECOLTE else ("plein" if e.charge > 3000 else "")
	if e.type != "villageois":
		return ""
	if e.etat == Entite.CONSTRUIT:
		return "marteau"
	if e.etat != Entite.RECOLTE:
		return ""
	var g: Entite = sim.ents.get(e.gisement)
	if g == null:
		return ""
	return {"arbre": "hache", "champ": "fourche", "baies": "panier", "gibier": "couteau"}.get(g.type, "marteau")

func _orienter(v: Dictionary, d: Vector2i) -> void:
	# Direction à l'écran, ramenée aux 3 vues dessinées (+ leur miroir)
	var ex := float(d.x - d.y)
	var ey := float(d.x + d.y) * 0.5
	if absf(ex) > 20:
		v["sens"] = 1.0 if ex > 0 else -1.0
	var pente := ey / maxf(1.0, absf(ex))
	v["ligne"] = 0 if pente > 0.22 else (2 if pente < -0.22 else 1)

func _bruit_travail(e: Entite, g: Entite) -> void:
	if g == null or e.joueur != moi or not ecran.has_point(pos(e)):
		return
	if g.genre == Entite.BATIMENT and g.type != "champ":
		Son.varier("marteau", -12, 160)
	elif g.type == "arbre":
		Son.varier("bois", -13, 200)
	elif g.type in ["rocher", "minerai", "filon"]:
		Son.varier("pioche", -15, 200)

# ---------------------------------------------------------------- effets

func evenement(ev: Dictionary) -> void:
	match ev["t"]:
		"tir", "coup":
			if ev["cj"] == moi or ev["j"] == moi:
				if ev["j"] >= 0 and ev["cj"] >= 0:
					dernier_choc = sim.tour
			if _visible[(ev["y2"] / 1000) * N + ev["x2"] / 1000] != 255:
				return
			var vise: Entite = sim.ents.get(ev["vers"])
			var b := vers_ecran(ev["x2"], ev["y2"]) + Vector2(0, -18) + (hauteur(vise) if vise else Vector2.ZERO)
			var a := vers_ecran(ev["x"], ev["y"])
			var son: String = ev["son"]
			var proche := ecran.has_point(a) or ecran.has_point(b)
			if proche:
				_bruit_combat(ev, a if ev["t"] == "tir" else b)
			if ev["t"] == "tir":
				var de: Entite = sim.ents.get(ev["de"])
				var h := 32.0 if de == null or de.genre == Entite.UNITE else (95.0 if de.type == "tour" else 70.0)
				_projectiles.append({"a": a + Vector2(0, -h) + (hauteur(de) if de else Vector2.ZERO), "b": b, "t": 0.0, "g": son, "choc": matiere(vise), "v": {"fusil": 9.0, "mitraille": 9.0, "laser": 7.0, "canon": 5.0, "roquette": 3.2, "catapulte": 1.8}.get(son, 4.5)})
			else:
				eclats(b, 3, Color("d9c8a8"))
		"parti":
			retirer(ev["id"])
		"dissipe":
			if _visible[(ev["y"] / 1000) * N + ev["x"] / 1000] == 255:
				eclats(vers_ecran(ev["x"], ev["y"]) + Vector2(0, -20), 9, Color("8affea"))
			retirer(ev["id"])
		"geste":
			_geste(ev)
		"enclos":
			if ev["j"] == moi and vues.has(ev["id"]) and ecran.has_point(vers_ecran(ev["x"], ev["y"])):
				_gains.append([vers_ecran(ev["x"], ev["y"]) + Vector2(20, -40), "+%d" % ev["n"], temps, "i_nourriture"])
				if randf() < 0.35:
					Son.frapper("cri_mouton", -14.0, _cote(vers_ecran(ev["x"], ev["y"])), 9000)
		"decollage":
			if vues.has(ev["id"]) and _visible[(ev["y"] / 1000) * N + ev["x"] / 1000] == 255:
				_decoller(ev)
		"commerce":
			if ev["j"] == moi and ecran.has_point(vers_ecran(ev["x"], ev["y"])):
				_gains.append([vers_ecran(ev["x"], ev["y"]) + Vector2(20, -60), "+%d" % ev["n"], temps, "i_or"])
				Son.varier("piece", -12, 400)
		"butin":
			if ev["j"] == moi:
				var k := 0
				for i in ev["pris"]:
					_gains.append([vers_ecran(ev["x"], ev["y"]) + Vector2(-60 + 76 * k, -40), "+%d" % ev["pris"][i], temps, "i_" + Donnees.ressources["ordre"][i]])
					k += 1
				Son.varier("piece", -8, 300)
		"tresor":
			if ev["j"] == moi:
				var p := vers_ecran(ev["x"], ev["y"])
				_gains.append([p + Vector2(0, -40), "+%d" % ev["n"], temps, "i_" + Donnees.ressources["ordre"][ev["r"]]])
				eclats(p + Vector2(0, -20), 18, Color("ffd24a"))
		"prospection":
			if ev["j"] == moi:
				for c in ev["cases"]:
					for x in range(-1, 2):
						for y in range(-1, 2):
							var q: Vector2i = c + Vector2i(x, y)
							if sim.dedans(q) and explore[q.y * N + q.x] == 0:
								explore[q.y * N + q.x] = 130
				for c in ev["neufs"]:
					marquer(vers_ecran(c.x * 1000 + 500, c.y * 1000 + 500), Style.OCRE)
		"mort":
			if _visible[(ev["y"] / 1000) * N + ev["x"] / 1000] == 255:
				eclats(vers_ecran(ev["x"], ev["y"]) + Vector2(0, -14), 8, Color("9c8a6c"))
			retirer(ev["id"])
		"ruine":
			var p := vers_ecran(ev["x"], ev["y"])
			retirer(ev["id"])
			if ecran.has_point(p) and _visible[(ev["y"] / 1000) * N + ev["x"] / 1000] == 255:
				Son.jouer("ecroulement", -4)
				if sim.eau.has(Vector2i(ev["x"] / 1000, ev["y"] / 1000)):
					eclats(p, 16, Color("cfe6ee"))
			if ev["taille"] > 1 and _ruines.size() < 40:
				var r := Sprite2D.new()
				var f: Array = fiches()["ruine_%d" % ev["taille"]]
				r.texture = Style.image("ruine_%d" % ev["taille"])
				r.centered = false
				r.offset = -Vector2(f[2], f[3]) / S
				r.scale = Vector2(S, S)
				r.position = p
				_couche_sol.add_child(r)
				_ruines.append(r)
				var t := r.create_tween()
				t.tween_interval(45.0)
				t.tween_property(r, "modulate:a", 0.0, 8.0)
				t.tween_callback(func():
					_ruines.erase(r)
					r.queue_free())
			for i in ev["taille"] * 3:
				eclats(p + Vector2(randf_range(-40, 40), randf_range(-40, 10)), 6, Color("a98a66"))
		"priere":
			if ev["cj"] == moi or ev["j"] == moi or _visible[(ev["y"] / 1000) * N + ev["x"] / 1000] == 255:
				var vise: Entite = sim.ents.get(ev["vers"])
				if vise:
					_projectiles.append({"a": vers_ecran(ev["x"], ev["y"]) + Vector2(6, -46), "b": vers_ecran(ev["x2"], ev["y2"]) + Vector2(0, -26) + hauteur(vise), "t": 0.0, "g": "priere", "v": 1.5})
					if ecran.has_point(vers_ecran(ev["x"], ev["y"])):
						Son.jouer("soin", -12, 900)
		"converti":
			if vues.has(ev["id"]):
				vues[ev["id"]]["nom"] = ""
			eclats(vers_ecran(ev["x"], ev["y"]) + Vector2(0, -20), 16, Color("ffd97a"))
		"eclair", "zone":
			if _visible[(ev["y2"] / 1000) * N + ev["x2"] / 1000] == 255:
				var touche: Entite = sim.ents.get(ev["vers"])
				var ou := vers_ecran(ev["x2"], ev["y2"]) + Vector2(0, -18) + (hauteur(touche) if touche else Vector2.ZERO)
				if ev["t"] == "eclair":
					_projectiles.append({"a": vers_ecran(ev["x"], ev["y"]) + Vector2(0, -26), "b": ou, "t": 0.0, "g": "eclair", "v": 5.0})
				else:
					eclats(ou, 5, Color("ffb35a"))
		"souffle":
			var ou := vers_ecran(ev["x"], ev["y"])
			_souffles.append({"p": ou, "t": 0.0, "r": vers_ecran(ev["r"], 0).x - vers_ecran(0, 0).x})
			if ecran.grow(200).has_point(ou):
				for k in 4:
					eclats(ou + Vector2(randf_range(-60, 60), randf_range(-30, 30)), 14, [Color("ffb04a"), Color("6b5a44"), Color("fff0c0"), Color("d8602c")][k])
				Son.frapper("choc_explosion", 5.0, _cote(ou), 0)
				Son.jouer("ecroulement", 2, 0)
				Son.vibrer(300)
		"decouverte":
			if ev["j"] == moi:
				_gains.append([vers_ecran(ev["x"], ev["y"]) + Vector2(0, -40), "+%d" % ev["n"], temps, "i_" + Donnees.ressources["ordre"][ev["r"]]])
		"grade":
			if ev["j"] == moi:
				eclats(vers_ecran(ev["x"], ev["y"]) + Vector2(0, -40), 8, Color("f2c14e"))
				if ecran.has_point(vers_ecran(ev["x"], ev["y"])):
					Son.jouer("tresor", -14, 1500)
		"releve":
			var pr := vers_ecran(ev["x"], ev["y"])
			eclats(pr, 14, Color("c98a5a"))
			if ecran.has_point(pr):
				Son.jouer("fini", -10, 400)
		"iem":
			var o := vers_ecran(ev["x"], ev["y"])
			_impulsions.append({"p": o, "t": 0.0})
			for i in ev["ids"].slice(0, 12):
				if sim.ents.has(i):
					_eclairs.append({"a": o + Vector2(0, -260), "b": pos(sim.ents[i]) + hauteur(sim.ents[i]) + Vector2(0, -24), "t": 0.0, "fin": true})
			if ecran.has_point(o):
				Son.frapper("choc_explosion", -7.0, 0.0, 0)
		"intercepte":
			_eclairs.append({"a": vers_ecran(ev["x0"], ev["y0"]) + Vector2(0, -60), "b": vers_ecran(ev["x"], ev["y"]) + Vector2(0, -330), "t": 0.0})
			if ecran.has_point(vers_ecran(ev["x"], ev["y"])):
				Son.frapper("choc_explosion", -2.0, 0.0, 0)
		"recolte_ok":
			if ev["j"] == moi:
				_confirmations.append({"u": ev["u"], "g": ev["g"], "t": 0.0})
		"soin":
			if _visible[(ev["y"] / 1000) * N + ev["x"] / 1000] == 255:
				var q := vers_ecran(ev["x"], ev["y"])
				_soins.append({"p": q + Vector2(randf_range(-9, 9), -34), "t": 0.0})
				if ecran.has_point(q):
					Son.jouer("soin", -14, 700)
		"vide":
			if vues.has(ev["id"]) and vues[ev["id"]].has("suite") and ev["pourri"] < 60:
				_laisser_os(ev["id"])
			retirer(ev["id"])
		"fini":
			if ev["j"] == moi:
				eclats(vers_ecran(ev["x"], ev["y"]) + Vector2(0, -20), 12, Color("f2c14e"))

func _decoller(ev: Dictionary) -> void:
	## La fusée quitte le sol, moteurs allumés ; la Porte, elle, s'embrase.
	var p := vers_ecran(ev["x"], ev["y"])
	if ev["porte"]:
		for k in 4:
			eclats(p + Vector2(0, -90), 40, [Color("c9a2ff"), Color("8fd8ff")][k % 2])
		return
	vues[ev["id"]]["parti"] = true
	var f := Node2D.new()
	f.position = p
	_couche_air.add_child(f)
	var v := {"n": f}
	_habiller(v, "fusee_envol", ev["j"])
	var feu := Node2D.new()
	f.add_child(feu)
	feu.show_behind_parent = true
	feu.draw.connect(func():
		var l := 90.0 + 26.0 * sin(temps * 47.0)
		for x in [[17.0, Color(1, 0.55, 0.15, 0.55)], [11.0, Color(1, 0.8, 0.35, 0.8)], [5.0, Color(1, 1, 0.9)]]:
			feu.draw_colored_polygon(PackedVector2Array([Vector2(-x[0], -10), Vector2(x[0], -10), Vector2(0, l * (0.6 + x[0] / 40.0))]), x[1]))
	var t := f.create_tween()
	t.tween_method(func(k: float):
		f.position = p + Vector2(randf_range(-1.5, 1.5) * (1.0 - k), -1700.0 * k * k)
		feu.queue_redraw()
		if k < 0.45:
			eclats(p + Vector2(randf_range(-50, 50), randf_range(-8, 14)), 4, [Color("fff0d0"), Color("d8c8b8"), Color("ff9a3a")][randi() % 3]), 0.0, 1.0, 5.0)
	t.tween_callback(f.queue_free)

func eclats(p: Vector2, n: int, c: Color) -> void:
	if _particules.size() > 220:
		return
	for i in n:
		_particules.append({"p": p, "v": Vector2(randf_range(-70, 70), randf_range(-110, -20)), "t": randf_range(0.3, 0.7), "c": c, "r": randf_range(1.5, 4)})

func marquer(p: Vector2, c: Color) -> void:
	_marques.append({"p": p, "t": 0.0, "c": c})

func matiere(e: Entite) -> String:
	## Ce qui résonne sous le coup ; "" pour un combattant à pied.
	if e == null:
		return ""
	var age: int = sim.joueurs[e.joueur]["age"] if e.joueur >= 0 else 0
	if e.type == "rover":
		return "metal"
	if e.genre == Entite.UNITE:
		match Donnees.unites[e.type].get("famille", ""):
			"marine": return "coque" if age < 5 else "metal"
			"engins": return "bois" if age < 5 and e.type != "tortue" else "metal"
			"aviation": return "metal" if age >= 6 else ""
			"montes": return "metal" if age >= 6 and not Donnees.unites[e.type].get("champion", false) else ""
		return ""
	if e.type == "champ":
		return ""
	if e.type in Pieges.TYPES:
		return "bois" if sim.joueurs[e.joueur]["age"] < 5 else "metal"
	if e.type == "pont":
		return ["bois", "bois", "pierre", "metal", "beton", "metal"][e.palier]
	if e.type == "port":
		return "coque" if age < 5 else "beton"
	if age >= 9 and e.type in Simulation.MURS:
		return "champ"
	return ["bois", "bois", "pierre", "pierre", "pierre", "brique", "beton", "beton", "metal", "metal"][mini(age, 9)]

func _cote(p: Vector2) -> float:
	return clampf((p.x - ecran.get_center().x) / maxf(1.0, ecran.size.x * 0.5), -1, 1)

func _choc(nom: String, p: Vector2, volume: float) -> void:
	if nom != "" and ecran.has_point(p):
		Son.frapper("choc_" + nom, volume, _cote(p), 130)

func _bruit_combat(ev: Dictionary, p: Vector2) -> void:
	## Chaque unité, à chaque époque, a son propre bruit ; frapper un bâtiment ne sonne pas comme croiser le fer.
	var de: Entite = sim.ents.get(ev["de"])
	if de == null:
		return
	var nom := Son.arme(de.type, sim.joueurs[de.joueur]["age"] if de.joueur >= 0 else 0)
	var vise: Entite = sim.ents.get(ev["vers"])
	var m := matiere(vise)
	if vise and vise.joueur < 0:
		Son.frapper("cri_" + Son.VOIX.get(vise.type, vise.type), -7.0, _cote(p), 1400)
	if ev["t"] == "coup" and m != "":
		if ResourceLoader.exists("res://assets/sons/combat/%s_mur_0.ogg" % nom):
			nom += "_mur"
		_chocs.append([0.1, m, p])  # l'arme touche un dixième de seconde après le début du geste
	# Plus c'est loin du centre de l'écran, plus c'est discret
	Son.frapper(nom, -1.5 - 4.0 * absf(_cote(p)), _cote(p), 1500 if de.type in ["elephant", "mammouth"] and nom.ends_with("_3") or de.type == "mammouth" else 100)

func _avancer_effets(dt: float) -> void:
	nature.avancer(dt)
	for x in _chocs:
		x[0] -= dt
		if x[0] <= 0:
			_choc(x[1], x[2], -6)
	_chocs = _chocs.filter(func(x): return x[0] > 0)
	for p in _projectiles:
		p["t"] += dt * p["v"]
		if p["t"] >= 1.0:
			if p["g"] in ["canon", "roquette", "catapulte"]:
				eclats(p["b"], 12, Color("6b5a44"))
				if p["g"] != "catapulte":
					eclats(p["b"], 10, Color("ffb04a"))
					_choc("explosion", p["b"], -7)
				_choc(p.get("choc", "") if p.get("choc", "") != "" else ("pierre" if p["g"] == "catapulte" else ""), p["b"], -3)
			else:
				_choc(p.get("choc", ""), p["b"], -13)
				eclats(p["b"], 2, {"laser": Color("7fe6ff"), "priere": Color("ffd97a")}.get(p["g"], Color("cbbd9f")))
	_projectiles = _projectiles.filter(func(p): return p["t"] < 1.0)
	for x in _souffles:
		x["t"] += dt / 3.0
	for x in _eclairs:
		x["t"] += dt / 1.6
	_souffles = _souffles.filter(func(x): return x["t"] < 1.0)
	for x in _impulsions:
		x["t"] += dt * 1.3
	_impulsions = _impulsions.filter(func(x): return x["t"] < 1.0)
	_eclairs = _eclairs.filter(func(x): return x["t"] < 1.0)
	for p in _particules:
		p["t"] -= dt
		p["v"].y += 260 * dt
		p["p"] += p["v"] * dt
	_particules = _particules.filter(func(p): return p["t"] > 0)
	for c in _confirmations:
		c["t"] += dt / 1.8
		# Le gisement clignote trois fois
		if vues.has(c["g"]):
			var k := 0.5 - 0.5 * cos(c["t"] * TAU * 3.0) if c["t"] < 1.0 else 0.0
			vues[c["g"]]["n"].modulate = Color.WHITE.lerp(Color(1.9, 1.75, 1.2), k)
	_confirmations = _confirmations.filter(func(c): return c["t"] < 1.0)
	for s in _soins:
		s["t"] += dt * 1.3
	_soins = _soins.filter(func(s): return s["t"] < 1.0)
	for m in _marques:
		m["t"] += dt * 1.8
	_marques = _marques.filter(func(m): return m["t"] < 1.0)

func _ellipse(n: Node2D, p: Vector2, r: float, c: Color, ep: float) -> void:
	n.draw_set_transform(p, 0, Vector2(1, 0.5))
	n.draw_arc(Vector2.ZERO, r, 0, TAU, 28, c, ep, true)
	n.draw_set_transform(Vector2.ZERO)

func losange(n: Node2D, cx: float, cy: float, t: float, c: Color, plein: bool) -> void:
	var pts := PackedVector2Array()
	for q in [Vector2(0, 0), Vector2(t, 0), Vector2(t, t), Vector2(0, t)]:
		pts.append(vers_ecran((cx + q.x) * 1000, (cy + q.y) * 1000))
	if plein:
		n.draw_colored_polygon(pts, c)
	else:
		pts.append(pts[0])
		n.draw_polyline(pts, c, 3, true)

func _poisson(k: int, image: int, p: Vector2, x: Vector2, y: Vector2, teinte: Color) -> void:
	_sous.draw_set_transform_matrix(Transform2D(x, y, p))
	_sous.draw_texture_rect_region(Style.image("poissons"), Rect2(-24, -13, 48, 26), Rect2(posmod(image, 8) * 96, k * 52, 96, 52), teinte)
	_sous.draw_set_transform_matrix(Transform2D.IDENTITY)

func _banc(c: Vector2, g: Entite) -> void:
	## Un banc nage sous la surface, et parfois un poisson saute.
	var nb: int = clampi(g.quantite * 8 / g.pv_max + 1, 2, 8)
	var espece: int = g.id % 3
	var ou := func(i: int, t: float) -> Vector2:
		# Tous suivent le même tour nonchalant, chacun à sa place et à son humeur
		var a: float = t * 0.5 + g.id + i * TAU / nb * 0.8
		var r: float = 24.0 + 13.0 * (i % 2) + 4.0 * sin(t * 0.7 + i * 2.1)
		return Vector2(cos(a) * r + 7 * sin(t * 0.31 + g.id), (sin(a) * r + 5 * sin(t * 0.9 + i * 1.3)) * 0.55)
	for ombre in [true, false]:
		for i in nb:
			var p: Vector2 = ou.call(i, temps)
			var d: Vector2 = ou.call(i, temps + 0.08) - p
			d = Vector2(d.x, d.y / 0.55).normalized()
			var x := Vector2(d.x, d.y * 0.6)
			var y := Vector2(-d.y * 0.8, d.x * 0.85) * (1.0 if d.x >= 0 else -1.0)
			var k: float = 0.68 + 0.08 * ((i * 7) % 4)
			var profond: float = 0.5 + 0.5 * sin(temps * 0.4 + i * 1.9)
			var nage := int(temps * (7.0 + i % 3) + i * 3)
			if ombre:
				_poisson(espece, nage, c + p + Vector2(4, 9 + 5 * profond), x * k, y * k, Color(0, 0.05, 0.1, 0.2))
			else:
				_poisson(espece, nage, c + p, x * k, y * k, Color(1.25, 1.3, 1.3, 1.0).lerp(Color(0.6, 0.9, 1.0, 0.7), profond))
	# Le saut : une gerbe, un arc, une autre gerbe
	var cycle := 7.0 + g.id % 5
	var s := fposmod(temps + g.id * 2.3, cycle)
	if s > 2.2:
		return
	var sens := 1.0 if int((temps + g.id * 2.3) / cycle) % 2 == 0 else -1.0
	var de := c + Vector2(-20 * sens, 6)
	var vol := s / 0.8
	if vol < 1.0:
		var h := 4.0 * vol * (1.0 - vol)
		var pente := Vector2(40 * sens, -4.0 * (1.0 - 2.0 * vol) * 30.0).normalized()
		_sous.draw_set_transform(de + Vector2(40 * sens * vol, 0), 0, Vector2(1, 0.4))
		_sous.draw_circle(Vector2.ZERO, 11.0 - 4.0 * h, Color(0, 0, 0, 0.2))
		_sous.draw_set_transform(Vector2.ZERO)
		_poisson(espece + 3, int(temps * 14), de + Vector2(40 * sens * vol, -30 * h), pente * 0.85, Vector2(-pente.y, pente.x) * 0.85 * sens, Color.WHITE)
	for x in [[de, s], [de + Vector2(40 * sens, 0), s - 0.8]]:
		var t: float = x[1]
		if t < 0 or t > 1.3:
			continue
		for r in 2:
			_ellipse(_sous, x[0], 4.0 + (26.0 - 9 * r) * t, Color(0.92, 1.0, 1.0, 0.5 * (1.0 - t / 1.3)), 1.6)
		if t < 0.45:
			for i in 7:
				var v := Vector2((i - 3) * 13.0, -46.0 - 14.0 * ((i * 5) % 3))
				_sous.draw_circle(x[0] + v * t + Vector2(0, 150.0 * t * t), 1.7, Color(0.95, 1.0, 1.0, 0.9 * (1.0 - t / 0.45)))

func _passagers(p: Vector2, nb: int) -> void:
	_sur.draw_rect(Rect2(p + Vector2(-4, -15), Vector2(46, 20)), Color(0.08, 0.07, 0.05, 0.8))
	_sur.draw_texture_rect(Style.image("i_ouvrier"), Rect2(p + Vector2(-2, -15), Vector2(19, 19)), false)
	_sur.draw_string(Style.texte, p + Vector2(20, 1), str(nb), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Style.CREME)

func _ecusson(b: Entite, loupe: float) -> void:
	## À quoi sert ce bâtiment, et à qui il est : symbole au centre, anneau aux couleurs du joueur.
	var p := vers_ecran(b.x, b.y) + Vector2(0, -20 if b.type in ["champ", "enclos"] else -46 - b.taille * 26 - 24 * loupe)
	var r := 20.0 * loupe
	var a := 1.0 if b.fini else 0.55
	var cj := Color(couleur(b.joueur), a)
	_sur.draw_colored_polygon(PackedVector2Array([p + Vector2(-0.55 * r, 0.85 * r), p + Vector2(0.55 * r, 0.85 * r), p + Vector2(0, 1.65 * r)]), cj)
	_sur.draw_circle(p, r + 2.5 * loupe, cj, true, -1, true)
	_sur.draw_texture_rect(Style.image("r_" + b.type), Rect2(p - Vector2(r, r), Vector2(r, r) * 2), false, Color(1, 1, 1, a))

func parachuter(ids: Array) -> void:
	for i in ids.size():
		_sauts[ids[i]] = temps + 0.07 * i

func poser(id: int) -> void:
	## L'appareil descend au ras du sol le temps de déposer son monde.
	if vues.has(id):
		vues[id]["pose"] = temps + 1.6

func _parachute(p: Vector2, e: Entite) -> void:
	var t: float = temps - _sauts[e.id]
	var k := clampf(t / 0.35, 0.15, 1.0) * clampf((CHUTE - t) / 0.25, 0.0, 1.0)
	if k <= 0.0:
		return
	var c := p + Vector2(3.0 * sin(temps * 2.6 + e.id), -66)
	if k < 0.1:
		return  # la toile ne fait que sortir du sac
	var l := 27.0 * k
	var h := 21.0 * k
	var col: Color = couleur(e.joueur)
	for s in [-1.0, -0.45, 0.45, 1.0]:
		_sur.draw_line(c + Vector2(l * s, 0), p + Vector2(0, -30), Color(0.93, 0.90, 0.82, 0.7), 1.0, true)
	for f in 6:
		var pts := PackedVector2Array([c + Vector2(0, 3.0 * k)])
		for q in 5:
			var a := PI + PI * (f + q / 4.0) / 6.0
			pts.append(c + Vector2(cos(a) * l, sin(a) * h))
		_sur.draw_colored_polygon(pts, (col.lerp(Color.WHITE, 0.15) if f % 2 == 0 else Color("ece3cd")).darkened(0.22 * absf(f - 1.5) / 4.0))

func _dessiner_mer() -> void:
	nature.dessiner_eau(_sous)
	ciel.dessiner_gouttes(_sous)
	## Ombres des avions, bancs de poissons et sillages des navires.
	for liste in sim.unites:
		for u in liste:
			if u.type in Simulation.AVIATION and est_visible(u):
				_sous.draw_set_transform(pos(u), 0, Vector2(1, 0.45))
				_sous.draw_circle(Vector2.ZERO, 54.0 if u.type == "vaisseau" else 34.0 if u.type in ["bombardier", "cargo"] else (12.0 if u.type == "drone" else 22.0), Color(0, 0, 0, 0.28))
				_sous.draw_set_transform(Vector2.ZERO)
	_dessiner_espace()
	if not sim.gues.is_empty():
		for liste in sim.unites:
			for u in liste:
				if u.type == "rover" and u.abri == 0 and est_visible(u) and sim.a_gue(u):
					_sillage(pos(u), u.id)
	if sim.mers.is_empty():
		return
	_mouettes.clear()
	for g in sim.gisements:
		if g.type != "poisson" or not a_explore(Vector2i(g.cx, g.cy)):
			continue
		var c := vers_ecran(g.x, g.y)
		if not ecran.has_point(c):
			continue
		_banc(c, g)
	for liste in sim.unites:
		for u in liste:
			if not u.type in Simulation.MARINE or not est_visible(u):
				continue
			var p := pos(u)
			var v := vers_ecran(u.x, u.y) - vers_ecran(u.px, u.py)
			if v.length() > 1.0:
				var d := v.normalized()
				var l := d.orthogonal()
				for k in 4:
					var t := fposmod(temps * 1.1 + k / 4.0, 1.0)
					var o := p - d * (14 + 60 * t)
					_sous.draw_line(o + l * (8 + 15 * t), o + l * (8 + 15 * t) - d * 11, Color(1, 1, 1, 0.5 * (1.0 - t)), 2.5)
					_sous.draw_line(o - l * (8 + 15 * t), o - l * (8 + 15 * t) - d * 11, Color(1, 1, 1, 0.5 * (1.0 - t)), 2.5)
				if u.type == "peche" and u.charge > 3000 and u.charge_type == 0:
					for k in 3:  # les mouettes suivent la bonne pêche
						var h: float = temps * (1.1 + 0.2 * k) + u.id + k * 2.1
						var m := p + Vector2(cos(h) * 34 - 26 * d.x, -62 - 12 * k + sin(h * 1.7) * 9)
						var a := 5.0 * sin(temps * 9.0 + k * 2)
						_mouettes.append([m, a])
			else:
				_ellipse(_sous, p, 40.0 + 4.0 * sin(temps * 1.6 + u.id), Color(1, 1, 1, 0.16), 2)

func _dessiner_fumees() -> void:
	var tex := Style.image("fumee")
	for b in _brulants:
		var foyers := 1 + int(b[1] * b[2] * 1.4)
		for f in foyers:
			var o := _foyer_de_feu(b, f)
			for k in 9:
				var t := fposmod(temps * 0.20 + k / 9.0 + f * 0.37, 1.0)
				var r: float = (20.0 + 44.0 * t) * (0.7 + b[1] * 0.18)
				var p: Vector2 = o + Vector2(20.0 * t + 7.0 * sin(t * 5.0 + f + k), -125.0 * t - 14.0)
				var g := 0.13 + 0.30 * t
				_fumees.draw_texture_rect_region(tex, Rect2(p - Vector2(r, r), Vector2(r, r) * 2), Rect2(((k + f) % 4) * 96, 0, 96, 96), Color(g, g * 0.95, g * 0.9, sqrt(1.0 - t) * minf(1.0, t * 6.0)))

func _dessiner_feux(n: Node2D) -> void:
	ciel.dessiner_lueurs(n)
	var tex := Style.image("flamme")
	for b in _brulants:
		if b[2] < 0.45:
			continue
		for f in 1 + int(b[1] * b[2] * 1.4):
			var o := _foyer_de_feu(b, f)
			for k in 3:
				var h: float = (19.0 + 7.0 * sin(temps * 9.0 + k * 2.1 + f)) * (0.75 + b[2] * 0.7)
				var x := o + Vector2((k - 1) * 8.0, (k % 2) * 3.0)
				n.draw_texture_rect_region(tex, Rect2(x - Vector2(h * 0.62, h * 1.75), Vector2(h * 1.24, h * 1.9)), Rect2(((int(temps * 11.0) + k + f) % 4) * 96, 0, 96, 96), Color(1, 0.92, 0.8, 0.95))
			n.draw_circle(o + Vector2(0, -8), 26.0, Color(0.30, 0.12, 0.02, 0.35))

static func _foyer_de_feu(b: Array, f: int) -> Vector2:
	var a := float(b[3] * 7 + f * 131)
	return b[0] + Vector2(sin(a) * 26.0 * b[1], cos(a * 1.7) * 11.0 * b[1] - 14.0 - 13.0 * b[1])

func _dessiner_dessous() -> void:
	for id in selection:
		var e: Entite = sim.ents.get(id)
		if e == null:
			continue
		if e.genre == Entite.UNITE:
			_ellipse(_sous, pos(e) + (hauteur(e) if not e.type in Simulation.AVIATION else Vector2.ZERO), 56 if e.type in ["mammouth", "rhinolaineux"] or sim.carac(e).get("champion", false) else (34 if sim.carac(e).get("gros", false) or e.type in LOURDS else (28 if dense(e) else 17)), Color.WHITE if e.joueur == moi else Style.ROUGE, 2.5)
		else:
			losange(_sous, e.cx, e.cy, e.taille, Color.WHITE, false)
			if e.type == "dome":
				_ellipse(_sous, vers_ecran(e.x, e.y), 68.0 * Simulation.ABRI_DOME / 1000.0, Color(0.4, 0.85, 1, 0.6), 4)
			if e.ralliement.x >= 0 and e.joueur == moi:
				_sous.draw_dashed_line(vers_ecran(e.x, e.y), vers_ecran(e.ralliement.x, e.ralliement.y), Color(1, 1, 1, 0.6), 2, 10)
	_dessiner_consignes()
	for c in _confirmations:
		var u: Entite = sim.ents.get(c["u"])
		var g: Entite = sim.ents.get(c["g"])
		if u and g:
			var a: float = 1.0 - c["t"] * c["t"]
			var pg := vers_ecran(g.x, g.y)
			_sous.draw_dashed_line(pos(u), pg, Color(0.61, 0.81, 0.45, a * 0.9), 3, 12)
			_ellipse(_sous, pos(u), 18, Color(0.61, 0.81, 0.45, a), 3.5)
			_ellipse(_sous, pg, 34.0 * g.taille + 5.0 * sin(c["t"] * TAU * 3.0), Color(0.61, 0.81, 0.45, a), 4)
	for m in _marques:
		_ellipse(_sous, m["p"], 26 * (1.0 - m["t"]) + 5, Color(m["c"], 1.0 - m["t"]), 4)
	for i in trace.size():
		losange(_sous, trace[i].x, trace[i].y, 1, Color(Style.VERT if i < trace_ok else Style.ROUGE, 0.45), true)
	for c in rives:
		losange(_sous, c.x, c.y, 1, Color(Style.OCRE, 0.6), true)
	_dessiner_mer()
	_dessiner_cibles()
	_dessiner_decor()
	for lieu in Mission.lieux(sim):
		var c := vers_ecran(lieu.x * 1000 + 500, lieu.y * 1000 + 500)
		for k in 3:
			var t := fposmod(temps * 0.4 + k / 3.0, 1.0)
			_ellipse(_sous, c, 60.0 + 200.0 * t, Color(Style.OCRE, (1.0 - t) * 0.8), 5)
	if not fantome.is_empty():
		var ok: bool = fantome["ok"]
		if Economie.EXPLOITATIONS.has(fantome["type"]):  # où l'on peut le poser
			for g in sim.gisements:
				if g.type in Economie.EXPLOITATIONS[fantome["type"]] and a_explore(Vector2i(g.cx, g.cy)) and ecran.has_point(vers_ecran(g.x, g.y)):
					losange(_sous, g.cx, g.cy, 1, Color(Style.OCRE, 0.35 + 0.2 * sin(temps * 4.0)), true)
		losange(_sous, fantome["x"], fantome["y"], fantome["taille"], Color(Style.VERT if ok else Style.ROUGE, 0.45), true)

func _dessiner_decor() -> void:
	## Ce que raconte la mission : l'étoile tombée, les pierres levées, la capsule.
	if sim.mission.is_empty():
		return
	for x in Mission.fiche(sim).get("decor", []):
		var c := Mission.lieu_de(sim, x)
		if not a_explore(c):
			continue
		var p := vers_ecran(c.x * 1000 + 500, c.y * 1000 + 500)
		var f: Array = fiches()["decor_" + x["quoi"]]
		_sous.draw_texture_rect(Style.image("decor_" + x["quoi"]), Rect2(p - Vector2(f[2], f[3]), Vector2(f[0], f[1])), false)
		if x["quoi"] == "etoile":
			for k in 5:
				_sous.draw_circle(p + Vector2(0, -14), 26.0 + 24.0 * k + 6.0 * sin(temps * 2.0 + k), Color(0.6, 0.9, 1.0, 0.10), true, -1, true)

var _brumes: Array = []  # nuages radioactifs, là où on les dessine

func _dessiner_nuages(dt: float) -> void:
	## Brouillard vert qui se promène : on voit son bord au sol, pour l'éviter.
	var l := Mission.nuages(sim)
	if _brumes.size() != l.size() or l.is_empty():
		_brumes = l.map(func(q): return vers_ecran(q[0], q[1]))
	var tex := Style.image("fumee")
	for i in l.size():
		_brumes[i] = _brumes[i].lerp(vers_ecran(l[i][0], l[i][1]), minf(1.0, dt * 4.0))
		var r: float = 68.0 * l[i][2] / 1000.0
		_sur.draw_set_transform(_brumes[i], 0, Vector2(1, 0.5))
		_sur.draw_circle(Vector2.ZERO, r, Color(0.5, 0.85, 0.15, 0.10))
		for k in 24:
			_sur.draw_arc(Vector2.ZERO, r, k * TAU / 24 + temps * 0.15, (k + 0.55) * TAU / 24 + temps * 0.15, 5, Color(0.75, 1, 0.3, 0.75), 5)
		_sur.draw_set_transform(Vector2.ZERO)
		for k in 26:
			var a := k * 2.4 + temps * (0.10 + 0.03 * (k % 3))
			var d: float = r * sqrt((k + 0.5) / 26.0) * 0.92
			var p: Vector2 = _brumes[i] + Vector2(cos(a) * d, sin(a) * d * 0.5 - 22.0 - 10.0 * sin(temps * 0.7 + k))
			var t := 120.0 + 34.0 * sin(k * 1.7 + temps * 0.5)
			_sur.draw_texture_rect_region(tex, Rect2(p - Vector2(t, t * 0.7), Vector2(t * 2, t * 1.4)), Rect2((k % 4) * 96, 0, 96, 96), Color(0.66, 1.0, 0.25, 0.62))

func _dessiner_vip() -> void:
	## L'experte à protéger se repère de loin.
	var u := Mission.vip(sim)
	if u == null or u.pv <= 0 or not est_visible(u):
		return
	var p := pos(u) + hauteur(u)
	_sur.draw_set_transform(p, 0, Vector2(1, 0.5))
	_sur.draw_arc(Vector2.ZERO, 24 + 3 * sin(temps * 3.0), 0, TAU, 28, Style.OCRE, 4, true)
	_sur.draw_set_transform(Vector2.ZERO)
	var h := p + Vector2(0, -84 + 4 * sin(temps * 3.0))
	_sur.draw_colored_polygon(PackedVector2Array([h + Vector2(-11, -12), h + Vector2(11, -12), h + Vector2(0, 5)]), Style.OCRE)
	if u.pv >= u.pv_max and not u.id in selection:
		_barre(p + Vector2(0, -54), 34.0, 1.0, u.joueur)

func _dessiner_cibles() -> void:
	## Là où va tomber un missile : tout le monde le voit.
	for m in sim.missiles:
		var c := vers_ecran(m[1], m[2])
		var reste := clampf(float(m[3] - sim.tour) / Simulation.VOL_MISSILE, 0, 1)
		var r := vers_ecran(Simulation.SOUFFLE, 0).x - vers_ecran(0, 0).x
		_sous.draw_set_transform(c, 0, Vector2(1, 0.5))
		_sous.draw_circle(Vector2.ZERO, r, Color(1, 0.25, 0.15, 0.10 + 0.12 * absf(sin(temps * (4.0 + 8.0 * (1.0 - reste))))))
		_sous.draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color(1, 0.35, 0.2, 0.9), 5, true)
		_sous.draw_arc(Vector2.ZERO, r * reste, 0, TAU, 48, Color(1, 0.8, 0.4, 0.8), 4, true)
		_sous.draw_set_transform(Vector2.ZERO)

func _fuser(p: Vector2, d: Vector2, k := 1.0) -> void:
	## Un missile en vol, et sa traînée.
	var l := d.orthogonal()
	for i in 9:
		_sur.draw_circle(p - d * (26 + 15 * i) * k + l * sin(temps * 20.0 + i) * i * 0.6, (7 + 1.8 * i) * k, Color(0.9, 0.9, 0.92, 0.5 * (1.0 - i / 9.0)))
	_sur.draw_circle(p - d * 27 * k, 9 * k, Color(1, 0.7, 0.25, 0.9))
	_sur.draw_colored_polygon(PackedVector2Array([p + (d * 26 + l * 5) * k, p + (l * 7 - d * 22) * k, p + (-l * 7 - d * 22) * k, p + (d * 26 - l * 5) * k]), Color("eceff1"))
	_sur.draw_colored_polygon(PackedVector2Array([p + d * 42 * k, p + (d * 26 + l * 5) * k, p + (d * 26 - l * 5) * k]), Color("c8402c"))
	for s in [-1.0, 1.0]:
		_sur.draw_colored_polygon(PackedVector2Array([p + (l * 7 * s - d * 8) * k, p + (l * 15 * s - d * 24) * k, p + (l * 6 * s - d * 22) * k]), Color("c8402c"))

func _visible_en(p: Vector2) -> bool:
	var c := Vector2i((vers_carte(p) / 1000.0).floor())
	return c.x >= 0 and c.y >= 0 and c.x < N and c.y < N and _visible[c.y * N + c.x] == 255

func _dessiner_frappes() -> void:
	for m in sim.missiles:
		var t: float = 1.0 - (m[3] - sim.tour) / float(Simulation.VOL_MISSILE)
		if t < 0.22:  # montée depuis le silo
			_fuser(vers_ecran(m[4], m[5]) + Vector2(0, -60 - 26000.0 * t * t), Vector2.UP)
		elif t > 0.8:  # chute sur la cible
			var k: float = (1.0 - t) / 0.2
			_fuser(vers_ecran(m[1], m[2]) + Vector2(-260, -1100) * k, Vector2(260, 1100).normalized(), 1.25)
	for x in _eclairs:
		var a: float = 1.0 - x["t"]
		_sur.draw_line(x["a"], x["b"], Color(0.35, 0.85, 1, 0.45 * a), 16)
		_sur.draw_line(x["a"], x["b"], Color(0.9, 1, 1, a), 4)
		if not x.has("fin"):
			_sur.draw_circle(x["b"], 30 + 90 * x["t"], Color(1, 0.75, 0.35, 0.5 * a))
			_sur.draw_circle(x["b"], 16 + 40 * x["t"], Color(1, 0.97, 0.85, 0.8 * a))
	var portee: float = 68.0 * Simulation.RAYON_IEM / 1000.0
	for x in _impulsions:
		_sur.draw_set_transform(x["p"], 0, Vector2(1, 0.5))
		_sur.draw_circle(Vector2.ZERO, portee * x["t"], Color(0.3, 0.8, 1, 0.22 * (1.0 - x["t"])))
		_sur.draw_arc(Vector2.ZERO, portee * x["t"], 0, TAU, 64, Color(0.7, 0.97, 1, 1.0 - x["t"]), 10, true)
		_sur.draw_set_transform(Vector2.ZERO)
	_dessiner_dehors()
	for l in sim.unites:  # les machines paralysées crépitent
		for u in l:
			if u.brouille > sim.tour and u.abri == 0 and est_visible(u):
				var p := pos(u) + hauteur(u) + Vector2(0, -26)
				for k in 3:
					var g: int = int(temps * 14.0) * 7 + k * 13 + u.id
					var q := p + Vector2(sin(g * 1.3) * 16, cos(g * 2.1) * 14)
					_sur.draw_polyline(PackedVector2Array([q, q + Vector2(7, -6), q + Vector2(5, 4), q + Vector2(14, -3)]), Color(0.6, 0.95, 1, 0.95), 2.5)
	var fumee := Style.image("fumee")
	for x in _souffles:
		var t: float = x["t"]
		var r: float = x["r"]
		_ellipse(_sur, x["p"], r * minf(1.0, t * 3.2), Color(1, 0.85, 0.55, maxf(0, 0.9 - t * 2.4)), 16.0 * (1.0 - t))
		_sur.draw_set_transform(x["p"], 0, Vector2(1, 0.5))
		_sur.draw_circle(Vector2.ZERO, r * 0.75 * minf(1.0, t * 5.0), Color(1, 0.45, 0.12, 0.5 * maxf(0, 1.0 - t * 1.8)))
		_sur.draw_set_transform(Vector2.ZERO)
		for i in 46:  # socle, colonne puis chapeau de fumée
			var h := (i - 14) / 32.0
			var ouvre := 1.0 - pow(1.0 - minf(1.0, t * 1.7), 3.0)
			var q: Vector2 = x["p"] + Vector2(cos(i * 0.9) * r * 0.55, sin(i * 0.9) * r * 0.25 - 14) * ouvre
			if i >= 14:
				var large := 26.0 if h < 0.55 else 120.0 * ouvre
				q = x["p"] + Vector2(sin(i * 2.4) * large, -(20.0 + 330.0 * h) * ouvre)
			var g := 1.0 - 0.6 * minf(1.0, t * 1.6) - 0.03 * (i % 4)
			var tr: float = (74.0 + 9.0 * (i % 5)) * (0.55 + 0.6 * ouvre)
			_sur.draw_texture_rect_region(fumee, Rect2(q - Vector2(tr, tr), Vector2(tr, tr) * 2), Rect2((i % 4) * 96, 0, 96, 96), Color(g, g * (0.55 + 0.4 * minf(1.0, t * 2.0)), g * (0.25 + 0.65 * minf(1.0, t * 2.0)), minf(1.0, (1.0 - t) * 2.0)))
		if t < 0.12:
			_sur.draw_circle(x["p"] + Vector2(0, -20), r * (0.4 + 4.0 * t), Color(1, 0.98, 0.88, 0.95 * (1.0 - t / 0.12)))
	# Bâtiments piratés : étincelles bleues
	for l in sim.batiments:
		for b in l:
			if b.panne > sim.tour and est_visible(b):
				var c := vers_ecran(b.x, b.y) + Vector2(0, -26.0 * b.taille)
				for i in 5:
					var g := RandomNumberGenerator.new()
					g.seed = b.id * 31 + i * 7 + int(temps * 9.0)
					var p := c + Vector2(g.randf_range(-34, 34) * b.taille, g.randf_range(-22, 30) * b.taille)
					var pts := PackedVector2Array([p])
					for k in 4:
						pts.append(pts[-1] + Vector2(g.randf_range(-16, 16), g.randf_range(-14, 14)))
					_sur.draw_polyline(pts, Color(0.3, 0.8, 1, 0.45), 7, true)
					_sur.draw_polyline(pts, Color(0.88, 1, 1, 0.95), 2, true)

func _dessiner_consignes() -> void:
	## Ce que font les troupes choisies : trajet de ronde, zone gardée, protégé.
	var vus := {}
	for id in selection:
		var e: Entite = sim.ents.get(id)
		if e == null or e.genre != Entite.UNITE or e.joueur != moi or vus.size() > 6:
			continue
		match e.consigne:
			Entite.PATROUILLE:
				var cle := (e.dest + e.poste) / 6000
				if not vus.has(cle):
					vus[cle] = true
					var a := vers_ecran(e.dest.x, e.dest.y)
					var b := vers_ecran(e.poste.x, e.poste.y)
					_sous.draw_dashed_line(a, b, Color(Style.OCRE, 0.75), 3, 12)
					_ellipse(_sous, a, 16, Color(Style.OCRE, 0.9), 3)
					_ellipse(_sous, b, 16, Color(Style.OCRE, 0.9), 3)
			Entite.ZONE:
				if not vus.has(e.poste):
					vus[e.poste] = true
					_ellipse(_sous, vers_ecran(e.poste.x, e.poste.y), vers_ecran(6000, 0).x - vers_ecran(0, 0).x, Color(Style.OCRE, 0.55), 3)
			Entite.PROTEGE:
				var g: Entite = sim.ents.get(e.garde)
				if g and not vus.has(e.garde):
					vus[e.garde] = true
					_ellipse(_sous, pos(g), 26.0 * g.taille + 3.0 * sin(temps * 3.0), Color("7fc8ff", 0.9), 3.5)

func _dessiner_dessus() -> void:
	nature.dessiner_ciel(_sur)
	_dessiner_nuages(get_process_delta_time())
	_dessiner_vip()
	var choisis := {}
	for i in selection:
		choisis[i] = true
	for l in sim.unites:
		for e in l:
			if (e.pv < e.pv_max or choisis.has(e.id)) and e.abri == 0 and est_visible(e):
				var grand: bool = e.type == "mammouth" or sim.carac(e).get("gros", false)
				_barre(pos(e) + hauteur(e) + Vector2(0, -92 if e.type == "mammouth" else (-74 if grand else ({"lapin": -22, "castor": -24, "oie": -34, "sanglier": -44, "bison": -62, "rhinolaineux": -80, "aurochs": -70, "megaceros": -100, "ours_cavernes": -64, "ours_brun": -52, "loup": -48, "goupil": -34, "raton": -28, "faisan": -34, "paon": -52, "dindon": -42, "macaque": -40, "tigre_bengale": -50, "panda": -46, "chamois": -56, "renne": -70, "cygne": -52}.get(e.type, -58) if e.joueur < 0 else -54))), 44.0 if grand else 26.0, float(e.pv) / e.pv_max, e.joueur)
	for x in _gains.duplicate():
		var t: float = temps - x[2]
		if t > 1.8:
			_gains.erase(x)
			continue
		_sur.draw_texture_rect(Style.image(x[3]), Rect2(x[0] + Vector2(-24, -16 - 26 * t), Vector2(20, 20)), false, Color(1, 1, 1, clampf(1.8 - t, 0, 1)))
		_sur.draw_string(Style.texte, x[0] + Vector2(0, -26 * t), x[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(Style.CREME, clampf(1.8 - t, 0, 1)))
	for u in sim.unites[moi]:
		if _nb_abrites.has(u.id) and est_visible(u):
			_passagers(pos(u) + hauteur(u) + Vector2(-20, -84), _nb_abrites[u.id])
	for id in _sauts:
		if sim.ents.has(id) and est_visible(sim.ents[id]):
			_parachute(pos(sim.ents[id]) + hauteur(sim.ents[id]), sim.ents[id])
	var loupe := clampf(ecran.size.x / get_viewport_rect().size.x, 0.6, 1.9)  # même taille au doigt, de près comme de loin
	for l in sim.batiments:
		for b in l:
			var repere: bool = (reperes == 2 or (reperes == 1 and b.joueur == moi)) and fiches().has("r_" + b.type) and est_visible(b) and not vues.get(b.id, {}).has("parti")
			if repere:
				_ecusson(b, loupe)
			if b.joueur == moi and (sim.carac(b).has("abri") or b.type == "mine") and not vues.get(b.id, {}).has("parti") and _nb_abrites.get(b.id, 0) > 0:
				var p := vers_ecran(b.x, b.y) + Vector2(-14 if not repere else 20.0 * loupe, -52 - b.taille * 26)
				_passagers(p, _nb_abrites[b.id])
			if est_visible(b) and (b.pv < b.pv_max or not b.fini):
				var p := vers_ecran(b.x, b.y) + Vector2(0, -30 - b.taille * 26)
				if b.fini:
					_barre(p, 26.0 + b.taille * 16, float(b.pv) / b.pv_max, b.joueur)
				elif b.joueur == moi:
					_barre(p, 26.0 + b.taille * 16, float(b.avance) / (sim.carac(b)["temps"] * 100), -2)
	for p in _projectiles:
		var t: float = p["t"]
		var arc: float = {"fusil": 0.0, "mitraille": 0.0, "laser": 0.0, "canon": 14.0, "roquette": 22.0, "catapulte": 120.0}.get(p["g"], 26.0)
		var q: Vector2 = p["a"].lerp(p["b"], t) + Vector2(0, -sin(t * PI) * arc)
		var t0 := maxf(0, t - 0.12)
		var q0: Vector2 = p["a"].lerp(p["b"], t0) + Vector2(0, -sin(t0 * PI) * arc)
		match p["g"]:
			"laser":
				_sur.draw_line(q0, q, Color(0.4, 0.9, 1, 0.5), 7)
				_sur.draw_line(q0, q, Color(0.9, 1, 1), 2.5)
			"eclair":
				var pts := PackedVector2Array([p["a"]])
				for k in range(1, 6):
					pts.append(p["a"].lerp(p["b"], k / 6.0) + Vector2(randf_range(-9, 9), randf_range(-9, 9)))
				pts.append(p["b"])
				_sur.draw_polyline(pts, Color(0.5, 0.8, 1.0, 0.5 * (1.0 - t)), 8, true)
				_sur.draw_polyline(pts, Color(0.95, 1.0, 1.0, 1.0 - t), 2.5, true)
			"priere":
				_sur.draw_circle(q, 9, Color(1, 0.85, 0.45, 0.25))
				_sur.draw_circle(q, 4, Color(1, 0.93, 0.7, 0.95))
				_sur.draw_arc(p["b"], 10 + 16 * t, 0, TAU, 22, Color(1, 0.85, 0.45, 0.6 * (1.0 - t)), 2.5, true)
			"fusil", "mitraille": _sur.draw_line(q0, q, Color(1, 0.88, 0.55, 0.8), 1.6)
			"arc": _sur.draw_line(q - (q - q0).normalized() * 13, q, Color("e6d9bd"), 2)
			"roquette":
				_sur.draw_line(q0, q, Color(0.85, 0.83, 0.8, 0.6), 5)
				_sur.draw_circle(q, 3.5, Color("ffb04a"))
			_: _sur.draw_circle(q, 5.5 if p["g"] == "catapulte" else 3.2, Color("4a4640"))
	for c in _confirmations:
		var g: Entite = sim.ents.get(c["g"])
		if g:
			# Coche verte qui s'élève au-dessus de la ressource
			var q := vers_ecran(g.x, g.y) + Vector2(0, -62 - 22 * minf(1.0, c["t"] * 2.5))
			var a := clampf((1.0 - c["t"]) * 3.0, 0, 1)
			_sur.draw_circle(q, 17, Color(0.08, 0.07, 0.05, 0.85 * a))
			_sur.draw_arc(q, 17, 0, TAU, 28, Color(0.61, 0.81, 0.45, a), 2.5, true)
			_sur.draw_polyline(PackedVector2Array([q + Vector2(-8, 0), q + Vector2(-2, 7), q + Vector2(9, -7)]), Color(0.75, 0.95, 0.55, a), 4.5, true)
	# Charge portée par les villageois choisis
	for i in selection:
		var u: Entite = sim.ents.get(i)
		if u and u.type == "villageois" and u.joueur == moi and u.charge > 0:
			var q := pos(u) + Vector2(-22, -62)
			_sur.draw_texture_rect(Style.image("i_" + Donnees.ressources["ordre"][u.charge_type]), Rect2(q + Vector2(0, -13), Vector2(17, 17)), false)
			_sur.draw_string_outline(Style.texte, q + Vector2(19, 1), "%d/%d" % [u.charge / 1000, sim.carac(u)["charge"] + sim.stats[moi]["portage"][u.charge_type]], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Style.FOND)
			_sur.draw_string(Style.texte, q + Vector2(19, 1), "%d/%d" % [u.charge / 1000, sim.carac(u)["charge"] + sim.stats[moi]["portage"][u.charge_type]], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Style.CREME)
	for s in _soins:
		var q: Vector2 = s["p"] + Vector2(0, -26 * s["t"])
		var c := Color(0.55, 0.95, 0.5, 1.0 - s["t"])
		_sur.draw_line(q - Vector2(5, 0), q + Vector2(5, 0), c, 3.2)
		_sur.draw_line(q - Vector2(0, 5), q + Vector2(0, 5), c, 3.2)
	_dessiner_frappes()
	for m in _mouettes:
		_sur.draw_polyline(PackedVector2Array([m[0] + Vector2(-10, -m[1]), m[0] + Vector2(-4, -2), m[0], m[0] + Vector2(4, -2), m[0] + Vector2(10, -m[1])]), Color(0.98, 0.98, 1.0, 0.95), 2.2)
	for m in _mouches:
		if ecran.has_point(m[0]) and _visible_en(m[0]):
			for i in 5:
				var h: float = temps * (2.1 + 0.5 * i) + m[2] + i * 1.7
				_sur.draw_circle(m[0] + Vector2(cos(h) * 26 + sin(h * 2.7) * 9, sin(h * 1.6) * 10 - 20) * m[1], 1.5, Color(0.08, 0.07, 0.06, 0.85))
	for g in sim.gisements:  # un éclat court sur les gisements riches et les trésors
		if (g.espece == "riche" or g.type in ["coffre", "matiere"]) and g.quantite > 0 and vues.has(g.id) and vues[g.id]["n"].visible and ecran.has_point(vers_ecran(g.x, g.y)):
			for i in 2:
				var t := fposmod(temps * 0.55 + g.id * 0.31 + i * 0.5, 1.0)
				var h := floorf(temps * 0.55 + g.id * 0.31 + i * 0.5) * 2.4 + i
				var q := vers_ecran(g.x, g.y) + Vector2(cos(h) * 20, sin(h * 1.7) * 9 - 24)
				var l := 9.0 * sin(t * PI)
				_sur.draw_line(q - Vector2(l, 0), q + Vector2(l, 0), Color(1, 0.96, 0.75, 0.9), 1.8)
				_sur.draw_line(q - Vector2(0, l), q + Vector2(0, l), Color(1, 0.96, 0.75, 0.9), 1.8)
	for p in _particules:
		_sur.draw_circle(p["p"], p["r"], Color(p["c"], minf(1, p["t"] * 3)))
	if not fantome.is_empty():
		var nom := demeure(apparence(fantome["type"], sim.joueurs[moi]["age"]), sim.joueurs[moi]["civ"])
		if fantome["type"] == "porte" and fantome.get("sens", "x") == "y":
			nom = nom.replace("_x_", "_y_")
		var f: Array = fiches()[nom]
		var c := vers_ecran((fantome["x"] + fantome["taille"] / 2.0) * 1000, (fantome["y"] + fantome["taille"] / 2.0) * 1000)
		var r := Rect2(c - Vector2(f[2], f[3]), Vector2(f[0], f[1]))
		var teinte := Color(1, 1, 1, 0.75) if fantome["ok"] else Color(1, 0.5, 0.45, 0.7)
		_sur.draw_texture_rect(Style.image(nom), r, false, teinte)
		if Style.image(nom + "_e"):
			_sur.draw_texture_rect(Style.image(nom + "_e"), r, false, teinte * couleur(moi))
	if lasso.size != Vector2.ZERO:
		_sur.draw_rect(lasso.abs(), Color(1, 1, 1, 0.12))
		_sur.draw_rect(lasso.abs(), Color.WHITE, false, 2)

func _barre(p: Vector2, l: float, k: float, j: int) -> void:
	_sur.draw_rect(Rect2(p.x - l / 2 - 1.5, p.y - 1.5, l + 3, 7), Color("1f1611d0"))
	var c := Style.OCRE if j == -2 else (Style.VERT if j == moi else (Color("7fc4e8") if j >= 0 and not sim.ennemis(moi, j) else Style.ROUGE))
	_sur.draw_rect(Rect2(p.x - l / 2, p.y, l * clampf(k, 0, 1), 4), c)
