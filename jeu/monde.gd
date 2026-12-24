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
var _terrain := PackedByteArray()  # eau et terre usée
var _tex_terrain: ImageTexture
var _dernier_id := 0
var _nb_bat := -1
var _teintes := {}
var vus := {}  # bâtiments adverses déjà aperçus
var _projectiles: Array = []
var _particules: Array = []
var _marques: Array = []
var _soins: Array = []
var _nb_abrites := {}
var _confirmations: Array = []  # ordres de récolte acceptés
var _couche_sol := Node2D.new()
var _couche := Node2D.new()
var _sous := Node2D.new()
var _sur := Node2D.new()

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
	if explore.size() != N * N:
		explore.resize(N * N)
	_visible.resize(N * N)
	var i := Image.create_from_data(N, N, false, Image.FORMAT_L8, explore)
	_tex_vue = ImageTexture.create_from_image(i)
	_tex_avant = ImageTexture.create_from_image(i)
	_terrain.resize(N * N * 2)
	for p in sim.eau:
		_terrain[(p.y * N + p.x) * 2] = 255
	_tex_terrain = ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RG8, _terrain))
	add_child(_plan("sol", 0))
	add_child(_semer())
	add_child(_couche_sol)
	_couche_sol.y_sort_enabled = true
	add_child(_sous)
	_sous.draw.connect(_dessiner_dessous)
	add_child(_couche)
	_couche.y_sort_enabled = true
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
		for x in ["herbe", "terre", "sable"]:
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
	## La terre se tasse autour des bâtiments.
	for i in N * N:
		_terrain[i * 2 + 1] = 0
	for l in sim.batiments:
		for b in l:
			var m := 1 if b.type != "champ" else 0
			for y in range(maxi(0, b.cy - m), mini(N, b.cy + b.taille + m)):
				for x in range(maxi(0, b.cx - m), mini(N, b.cx + b.taille + m)):
					_terrain[(y * N + x) * 2 + 1] = 255 if x >= b.cx and y >= b.cy and x < b.cx + b.taille and y < b.cy + b.taille else maxi(_terrain[(y * N + x) * 2 + 1], 150)
	_tex_terrain.update(Image.create_from_data(N, N, false, Image.FORMAT_RG8, _terrain))

# ---------------------------------------------------------------- mise à jour

func est_visible(e: Entite) -> bool:
	if e.genre == Entite.GISEMENT or (e.joueur >= 0 and not sim.ennemis(moi, e.joueur)):
		return true
	if e.genre == Entite.BATIMENT:
		return vus.has(e.id)
	return _visible[(e.y / 1000) * N + e.x / 1000] == 255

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
				var r: int = sim.carac(e)["vision"] if e.fini else 2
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
			if not vus.has(b.id):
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
	for u in sim.unites[moi]:
		if u.abri > 0:
			_nb_abrites[u.abri] = _nb_abrites.get(u.abri, 0) + 1
	for l in sim.batiments:
		nb += l.size() * 1000
		for e in l:
			nb += e.id
			_maj_batiment(e, vues[e.id])
	if nb != _nb_bat:
		_nb_bat = nb
		_maj_terrain()
	_avancer_effets(dt)
	_sous.queue_redraw()
	_sur.queue_redraw()

func retirer(id: int) -> void:
	if vues.has(id):
		vues[id]["n"].queue_free()
		vues.erase(id)

func _creer_vue(e: Entite) -> Dictionary:
	var n := Node2D.new()
	n.position = vers_ecran(e.x, e.y)
	var v := {"n": n, "nom": "", "sens": 1.0 if e.id % 2 == 0 else -1.0, "phase": e.id * 0.37}
	var nom := e.type
	match e.type:
		"arbre": nom = "arbre_%d" % ([0, 1, 2, 0, 1] if (e.cx / 9 + e.cy / 9) % 3 != 0 else [3, 4, 3, 4, 2])[(e.cx * 7 + e.cy * 13) % 5]
		"rocher", "minerai", "filon": nom = "%s_%d" % [e.type, (e.cx + e.cy) % 2]
	if e.genre == Entite.BATIMENT:
		nom = ""
		(_couche_sol if e.type == "champ" else _couche).add_child(n)
	else:
		_couche.add_child(n)
		if e.genre == Entite.GISEMENT or e.type == "mammouth":
			_habiller(v, nom, e.joueur)
		if e.genre == Entite.GISEMENT:
			# Léger désordre naturel
			n.position += Vector2((e.cx * 31 + e.cy * 17) % 21 - 10, (e.cx * 13 + e.cy * 29) % 13 - 6)
			if e.type in ["arbre", "baies"]:
				n.scale = Vector2.ONE * (0.88 + ((e.cx * 11 + e.cy * 5) % 7) * 0.04)
	if e.type == "villageois":
		var p := Sprite2D.new()
		p.scale = Vector2(0.2, 0.2)
		p.position = Vector2(-9, -27)
		n.add_child(p)
		v["charge"] = p
	return v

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
	match type:
		"champ": return "champ_%d" % (0 if age < 5 else (5 if age < 8 else 8))
		"fusee": return "fusee_9"
		"villageois": return "villageois_%s_%d" % ["h" if id % 2 == 0 else "f", [0, 1, 1, 1, 1, 2, 2, 2, 3, 4][age]]
		"mammouth": return "mammouth"
		"soin": return "soin_%d" % (3 if age < 5 else (5 if age < 8 else 8))
		"atelier", "monte": return "%s_%d" % [type, maxi(age, 1)]
		"marche", "siege": return "%s_%d" % [type, maxi(age, 2)]
	return "%s_%d" % [type, age]

func _maj_batiment(e: Entite, v: Dictionary) -> void:
	v["n"].visible = est_visible(e)
	var age: int = sim.joueurs[e.joueur]["age"]
	var nom := apparence(e.type, age)
	var c: int = sim.carac(e)["temps"] * 100
	var part := 1.0 if e.fini else clampf(float(e.avance) / c, 0, 1)
	var chantier := part < 0.12
	if chantier:
		nom = "chantier_%d" % e.taille
	if v["nom"] != nom:
		if v.has("equipe"):
			v["equipe"].queue_free()
			v.erase("equipe")
		_habiller(v, nom, e.joueur)
	if not e.fini or v.get("coupe", false):
		# Le bâtiment sort de terre au fil du chantier
		v["coupe"] = not e.fini
		for cle in ["base", "equipe"]:
			if v.has(cle):
				var s: Sprite2D = v[cle]
				var t := s.texture.get_size()
				var f: Array = fiches()[nom]
				if e.fini or chantier:
					s.region_enabled = false
					s.offset = -Vector2(f[2], f[3]) / S
				else:
					var haut := t.y * (1.0 - part) * 0.85
					s.region_enabled = true
					s.region_rect = Rect2(0, haut, t.x, t.y - haut)
					s.offset = -Vector2(f[2], f[3]) / S + Vector2(0, haut)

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
	n.position = pos(e)
	var dir := Vector2i(e.x - e.px, e.y - e.py)
	var img := 0
	var c := sim.carac(e)
	if absi(dir.x) + absi(dir.y) > 60:
		img = 1 + int(temps * (9.0 if not c.get("gros", false) and e.type != "mammouth" else 7.0) + v["phase"]) % 4
	else:
		var g: Entite = null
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
	var col: int = fiches()[v["nom"]][4]
	var cadre: int = (img if col == 7 else maxi(0, img - 5)) + v.get("ligne", 1) * col
	v["base"].frame = cadre
	if v.has("equipe"):
		v["equipe"].frame = cadre
	var touche := e.vu_t > 0 and sim.tour - e.vu_t < 2
	n.modulate = Color(1.5, 1.35, 1.3) if touche else Color.WHITE
	if v.has("charge"):
		var p: Sprite2D = v["charge"]
		p.visible = e.charge > 3000 and e.etat != Entite.RECOLTE
		if p.visible:
			p.texture = Style.image("i_" + Donnees.ressources["ordre"][e.charge_type])

func _outil(e: Entite) -> String:
	## Au travail, chaque métier a son outil.
	if e.type != "villageois":
		return ""
	if e.etat == Entite.CONSTRUIT:
		return "marteau"
	if e.etat != Entite.RECOLTE:
		return ""
	var g: Entite = sim.ents.get(e.gisement)
	if g == null:
		return ""
	return {"arbre": "hache", "champ": "fourche", "baies": "panier", "gibier": "hache"}.get(g.type, "marteau")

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
			if _visible[(ev["y2"] / 1000) * N + ev["x2"] / 1000] != 255:
				return
			var b := vers_ecran(ev["x2"], ev["y2"]) + Vector2(0, -18)
			var a := vers_ecran(ev["x"], ev["y"])
			var son: String = ev["son"]
			var proche := ecran.has_point(a) or ecran.has_point(b)
			if proche:
				if son == "barrit":
					Son.jouer("barrit", -4, 1500)
				else:
					Son.varier(son, -5 if son in ["canon", "roquette", "catapulte"] else -8)
			if ev["t"] == "tir":
				var de: Entite = sim.ents.get(ev["de"])
				var h := 32.0 if de == null or de.genre == Entite.UNITE else (95.0 if de.type == "tour" else 70.0)
				_projectiles.append({"a": a + Vector2(0, -h), "b": b, "t": 0.0, "g": son, "v": {"fusil": 9.0, "mitraille": 9.0, "laser": 7.0, "canon": 5.0, "roquette": 3.2, "catapulte": 1.8}.get(son, 4.5)})
			else:
				eclats(b, 3, Color("d9c8a8"))
		"mort":
			if _visible[(ev["y"] / 1000) * N + ev["x"] / 1000] == 255:
				eclats(vers_ecran(ev["x"], ev["y"]) + Vector2(0, -14), 8, Color("9c8a6c"))
			retirer(ev["id"])
		"ruine":
			var p := vers_ecran(ev["x"], ev["y"])
			retirer(ev["id"])
			if ecran.has_point(p) and _visible[(ev["y"] / 1000) * N + ev["x"] / 1000] == 255:
				Son.jouer("ecroulement", -4)
			for i in ev["taille"] * 3:
				eclats(p + Vector2(randf_range(-40, 40), randf_range(-40, 10)), 6, Color("a98a66"))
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
			retirer(ev["id"])
		"fini":
			if ev["j"] == moi:
				eclats(vers_ecran(ev["x"], ev["y"]) + Vector2(0, -20), 12, Color("f2c14e"))

func eclats(p: Vector2, n: int, c: Color) -> void:
	if _particules.size() > 220:
		return
	for i in n:
		_particules.append({"p": p, "v": Vector2(randf_range(-70, 70), randf_range(-110, -20)), "t": randf_range(0.3, 0.7), "c": c, "r": randf_range(1.5, 4)})

func marquer(p: Vector2, c: Color) -> void:
	_marques.append({"p": p, "t": 0.0, "c": c})

func _avancer_effets(dt: float) -> void:
	for p in _projectiles:
		p["t"] += dt * p["v"]
		if p["t"] >= 1.0:
			if p["g"] in ["canon", "roquette", "catapulte"]:
				eclats(p["b"], 12, Color("6b5a44"))
				if p["g"] != "catapulte":
					eclats(p["b"], 10, Color("ffb04a"))
				if ecran.has_point(p["b"]):
					Son.varier("explosion", -9, 150)
			else:
				eclats(p["b"], 2, Color("7fe6ff") if p["g"] == "laser" else Color("cbbd9f"))
	_projectiles = _projectiles.filter(func(p): return p["t"] < 1.0)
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

func _dessiner_dessous() -> void:
	for id in selection:
		var e: Entite = sim.ents.get(id)
		if e == null:
			continue
		if e.genre == Entite.UNITE:
			_ellipse(_sous, pos(e), 56 if e.type == "mammouth" else (34 if sim.carac(e).get("gros", false) else 17), Color.WHITE if e.joueur == moi else Style.ROUGE, 2.5)
		else:
			losange(_sous, e.cx, e.cy, e.taille, Color.WHITE, false)
			if e.ralliement.x >= 0 and e.joueur == moi:
				_sous.draw_dashed_line(vers_ecran(e.x, e.y), vers_ecran(e.ralliement.x, e.ralliement.y), Color(1, 1, 1, 0.6), 2, 10)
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
	if not fantome.is_empty():
		var ok: bool = fantome["ok"]
		losange(_sous, fantome["x"], fantome["y"], fantome["taille"], Color(Style.VERT if ok else Style.ROUGE, 0.45), true)

func _dessiner_dessus() -> void:
	var choisis := {}
	for i in selection:
		choisis[i] = true
	for l in sim.unites:
		for e in l:
			if (e.pv < e.pv_max or choisis.has(e.id)) and e.abri == 0 and est_visible(e):
				var grand: bool = e.type == "mammouth" or sim.carac(e).get("gros", false)
				_barre(pos(e) + Vector2(0, -92 if e.type == "mammouth" else (-74 if grand else -54)), 44.0 if grand else 26.0, float(e.pv) / e.pv_max, e.joueur)
	for l in sim.batiments:
		for b in l:
			if b.joueur == moi and b.type in ["foyer", "tour"] and _nb_abrites.get(b.id, 0) > 0:
				var p := vers_ecran(b.x, b.y) + Vector2(-14, -52 - b.taille * 26)
				_sur.draw_rect(Rect2(p + Vector2(-4, -15), Vector2(46, 20)), Color(0.08, 0.07, 0.05, 0.8))
				_sur.draw_texture_rect(Style.image("i_ouvrier"), Rect2(p + Vector2(-2, -15), Vector2(19, 19)), false)
				_sur.draw_string(Style.texte, p + Vector2(20, 1), str(_nb_abrites[b.id]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Style.CREME)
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
			_sur.draw_string_outline(Style.texte, q + Vector2(19, 1), "%d/%d" % [u.charge / 1000, sim.carac(u)["charge"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Style.FOND)
			_sur.draw_string(Style.texte, q + Vector2(19, 1), "%d/%d" % [u.charge / 1000, sim.carac(u)["charge"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Style.CREME)
	for s in _soins:
		var q: Vector2 = s["p"] + Vector2(0, -26 * s["t"])
		var c := Color(0.55, 0.95, 0.5, 1.0 - s["t"])
		_sur.draw_line(q - Vector2(5, 0), q + Vector2(5, 0), c, 3.2)
		_sur.draw_line(q - Vector2(0, 5), q + Vector2(0, 5), c, 3.2)
	for p in _particules:
		_sur.draw_circle(p["p"], p["r"], Color(p["c"], minf(1, p["t"] * 3)))
	if not fantome.is_empty():
		var nom := apparence(fantome["type"], sim.joueurs[moi]["age"])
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
