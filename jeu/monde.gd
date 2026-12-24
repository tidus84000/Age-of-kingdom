class_name Monde
extends Node2D
## Dessine la simulation : terrain, unités, brouillard, effets. Ne décide de rien.

const DEMI := Vector2(48, 24)
const S := 0.5  # les images sont dessinées en double résolution
const N := Carte.N

static var _fiches: Dictionary = {}

var sim: Simulation
var moi := 0
var melange := 0.0  # 0 à 1 entre deux tours de simulation
var selection: Array = []
var fantome := {}  # bâtiment en cours de placement
var lasso := Rect2()
var temps := 0.0

var vues := {}  # id -> noeuds
var explore := PackedByteArray()
var _visible := PackedByteArray()
var _affiche := PackedByteArray()
var _image_vue: Image
var _tex_vue: ImageTexture
var vus := {}  # bâtiments adverses déjà aperçus
var _projectiles: Array = []
var _particules: Array = []
var _marques: Array = []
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
	var c := Color(Donnees.civilisations[sim.joueurs[j]["civ"]]["couleur"])
	# Deux civilisations identiques : l'adversaire est assombri
	if j != moi and sim.joueurs[0]["civ"] == sim.joueurs[1]["civ"]:
		c = c.darkened(0.5)
	return c

func _ready() -> void:
	explore.resize(N * N)
	_visible.resize(N * N)
	_affiche.resize(N * N)
	_image_vue = Image.create_from_data(N, N, false, Image.FORMAT_L8, _affiche)
	_tex_vue = ImageTexture.create_from_image(_image_vue)
	add_child(_plan("sol", 0))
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
	if nom == "sol":
		var eau := Image.create(N, N, false, Image.FORMAT_L8)
		for p in sim.eau:
			eau.set_pixel(p.x, p.y, Color.WHITE)
		m.set_shader_parameter("eau", ImageTexture.create_from_image(eau))
		var b := FastNoiseLite.new()
		b.seed = sim.graine
		b.frequency = 0.018
		b.fractal_octaves = 4
		var img := b.get_seamless_image(256, 256)
		img.generate_mipmaps()
		m.set_shader_parameter("bruit", ImageTexture.create_from_image(img))
	else:
		m.set_shader_parameter("vue", _tex_vue)
	n.material = m
	var a := -marge
	var z := N + marge
	var uv := PackedVector2Array([Vector2(a, a), Vector2(z, a), Vector2(z, z), Vector2(a, z)])
	var pts := PackedVector2Array()
	for q in uv:
		pts.append(vers_ecran(q.x * 1000, q.y * 1000))
	n.draw.connect(func(): n.draw_polygon(pts, PackedColorArray([Color.WHITE]), uv))
	return n

# ---------------------------------------------------------------- mise à jour

func est_visible(e: Entite) -> bool:
	if e.joueur == moi or e.genre == Entite.GISEMENT:
		return true
	if e.genre == Entite.BATIMENT:
		return vus.has(e.id)
	return _visible[(e.y / 1000) * N + e.x / 1000] == 255

func a_explore(p: Vector2i) -> bool:
	return Carte.dedans(p) and explore[p.y * N + p.x] > 0

func maj_brouillard() -> void:
	## À appeler à chaque tour de simulation.
	if sim.tour % 3 == 0 or sim.tour < 2:
		_visible.fill(0)
		var faits := {}
		for l in [sim.unites[moi], sim.batiments[moi]]:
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
					for x in range(maxi(0, cx - l2), mini(N - 1, cx + l2) + 1):
						_visible[y * N + x] = 255
						explore[y * N + x] = 130
		for b in sim.batiments[1 - moi]:
			if not vus.has(b.id):
				for i in b.taille:
					if _visible[(b.cy + i) * N + b.cx + i] == 255:
						vus[b.id] = true
						break
	for i in N * N:
		var but := maxi(_visible[i], explore[i])
		var ici := _affiche[i]
		if ici != but:
			_affiche[i] = but if absi(but - ici) < 6 else ici + (but - ici) / 3
	_image_vue.set_data(N, N, false, Image.FORMAT_L8, _affiche)
	_tex_vue.update(_image_vue)

func tout_reveler() -> void:
	explore.fill(130)
	for b in sim.batiments[1 - moi]:
		vus[b.id] = true

func _process(dt: float) -> void:
	temps += dt
	for id in vues.keys():
		if not sim.ents.has(id):
			vues[id]["n"].queue_free()
			vues.erase(id)
	for id in sim.ents:
		var e: Entite = sim.ents[id]
		if not vues.has(id):
			vues[id] = _creer_vue(e)
		var v: Dictionary = vues[id]
		if e.genre == Entite.UNITE:
			_animer(e, v)
		elif e.genre == Entite.BATIMENT:
			_maj_batiment(e, v)
		elif e.type == "arbre" and e.vu_t != 0:
			v["n"].rotation = 0.0
	_avancer_effets(dt)
	_sous.queue_redraw()
	_sur.queue_redraw()

func _creer_vue(e: Entite) -> Dictionary:
	var n := Node2D.new()
	n.position = vers_ecran(e.x, e.y)
	var v := {"n": n, "nom": "", "sens": 1.0 if e.id % 2 == 0 else -1.0, "phase": e.id * 0.37}
	var nom := e.type
	match e.type:
		"arbre": nom = "arbre_%d" % [0, 1, 2, 0, 2][(e.cx * 7 + e.cy * 13 + (e.cx / 5) * 3) % 5]
		"rocher": nom = "rocher_%d" % ((e.cx + e.cy) % 2)
		"villageois": nom = "villageois_%d" % (e.id % 2)
	if e.genre == Entite.BATIMENT:
		nom = ""
		(_couche_sol if e.type == "champ" else _couche).add_child(n)
	else:
		_couche.add_child(n)
		_habiller(v, nom, e.joueur)
		if e.genre == Entite.GISEMENT:
			# Léger désordre naturel
			n.position += Vector2((e.cx * 31 + e.cy * 17) % 15 - 7, (e.cx * 13 + e.cy * 29) % 9 - 4)
	if e.type == "villageois":
		var p := Sprite2D.new()
		p.scale = Vector2(0.27, 0.27)
		p.position = Vector2(-11, -24)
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
		s.centered = false
		s.offset = -Vector2(f[2], f[3]) / S
		s.scale = Vector2(S, S)
		if cle == "equipe":
			s.modulate = couleur(j)

func _maj_batiment(e: Entite, v: Dictionary) -> void:
	v["n"].visible = est_visible(e)
	var age: int = sim.joueurs[e.joueur]["age"]
	var nom := "%s_%d" % [e.type, age]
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
	n.visible = est_visible(e)
	if not n.visible:
		return
	n.position = pos(e)
	var dx := e.x - e.px
	var dy := e.y - e.py
	var img := 0
	var c := sim.carac(e)
	var sens := 0
	if absi(dx) + absi(dy) > 60:
		img = 1 + int(temps * 9.0 * (1.0 if e.type != "mammouth" else 0.6) + v["phase"]) % 4
		sens = dx - dy
	elif e.etat == Entite.RECOLTE or e.etat == Entite.CONSTRUIT:
		img = 5 if fmod(temps * 1.5 + v["phase"], 1.0) < 0.55 else 6
		var g: Entite = sim.ents.get(e.gisement if e.etat == Entite.RECOLTE else e.cible)
		if g:
			sens = (g.x - e.x) - (g.y - e.y)
	elif e.cible != 0:
		var g: Entite = sim.ents.get(e.cible)
		if g:
			sens = (g.x - e.x) - (g.y - e.y)
		if e.recharge > c["cadence"] - 4:
			img = 6
		elif e.recharge > 0 and e.recharge < 5:
			img = 5
	if absi(sens) > 20:
		v["sens"] = 1.0 if sens > 0 else -1.0
	n.scale.x = v["sens"]
	v["base"].frame = img
	if v.has("equipe"):
		v["equipe"].frame = img
	var touche := e.vu_t > 0 and sim.tour - e.vu_t < 2
	n.modulate = Color(1.7, 1.5, 1.4) if touche else Color.WHITE
	if v.has("charge"):
		var p: Sprite2D = v["charge"]
		p.visible = e.charge > 3000 and e.etat != Entite.RECOLTE
		if p.visible:
			p.texture = Style.image("i_" + Donnees.ressources["ordre"][e.charge_type])

# ---------------------------------------------------------------- effets

func evenement(ev: Dictionary) -> void:
	match ev["t"]:
		"tir", "coup":
			if _visible[(ev["y2"] / 1000) * N + ev["x2"] / 1000] != 255:
				return
			var b := vers_ecran(ev["x2"], ev["y2"]) + Vector2(0, -18)
			if ev["t"] == "tir":
				var de: Entite = sim.ents.get(ev["de"])
				var h := 30.0 if de == null or de.genre == Entite.UNITE else (105.0 if de.type == "tour" else 60.0)
				_projectiles.append({"a": vers_ecran(ev["x"], ev["y"]) + Vector2(0, -h), "b": b, "t": 0.0})
				Son.jouer("tir", -8)
			else:
				eclats(b, 3, Color("f3e6cd"))
				Son.jouer("coup", -7)
		"mort":
			if _visible[(ev["y"] / 1000) * N + ev["x"] / 1000] == 255:
				eclats(vers_ecran(ev["x"], ev["y"]) + Vector2(0, -14), 10, Color("cdbb9d"))
		"ruine":
			var p := vers_ecran(ev["x"], ev["y"])
			for i in ev["taille"] * 3:
				eclats(p + Vector2(randf_range(-40, 40), randf_range(-40, 10)), 6, Color("a98a66"))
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
		p["t"] += dt * 4.5
		if p["t"] >= 1.0:
			eclats(p["b"], 3, Color("d6d2cb"))
	_projectiles = _projectiles.filter(func(p): return p["t"] < 1.0)
	for p in _particules:
		p["t"] -= dt
		p["v"].y += 260 * dt
		p["p"] += p["v"] * dt
	_particules = _particules.filter(func(p): return p["t"] > 0)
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
			_ellipse(_sous, pos(e), 17 if e.type != "mammouth" else 56, Color.WHITE, 3)
		else:
			losange(_sous, e.cx, e.cy, e.taille, Color.WHITE, false)
			if e.ralliement.x >= 0 and e.joueur == moi:
				_sous.draw_dashed_line(vers_ecran(e.x, e.y), vers_ecran(e.ralliement.x, e.ralliement.y), Color(1, 1, 1, 0.6), 2, 10)
	for m in _marques:
		_ellipse(_sous, m["p"], 26 * (1.0 - m["t"]) + 5, Color(m["c"], 1.0 - m["t"]), 4)
	if not fantome.is_empty():
		var ok: bool = fantome["ok"]
		losange(_sous, fantome["x"], fantome["y"], fantome["taille"], Color(Style.VERT if ok else Style.ROUGE, 0.45), true)

func _dessiner_dessus() -> void:
	for e in sim.unites[0] + sim.unites[1] + sim.unites[2]:
		if (e.pv < e.pv_max or e.id in selection) and est_visible(e):
			_barre(pos(e) + Vector2(0, -60 if e.type != "mammouth" else -96), 30.0 if e.type != "mammouth" else 60.0, float(e.pv) / e.pv_max, e.joueur)
	for l in sim.batiments:
		for b in l:
			if est_visible(b) and (b.pv < b.pv_max or not b.fini):
				var p := vers_ecran(b.x, b.y) + Vector2(0, -30 - b.taille * 26)
				if b.fini:
					_barre(p, 26.0 + b.taille * 16, float(b.pv) / b.pv_max, b.joueur)
				elif b.joueur == moi:
					_barre(p, 26.0 + b.taille * 16, float(b.avance) / (sim.carac(b)["temps"] * 100), -2)
	for p in _projectiles:
		var t: float = p["t"]
		var q: Vector2 = p["a"].lerp(p["b"], t) + Vector2(0, -sin(t * PI) * 26)
		_sur.draw_circle(q, 4.2, Color("2b1c14"))
		_sur.draw_circle(q, 3, Color("d6d2cb"))
	for p in _particules:
		_sur.draw_circle(p["p"], p["r"], Color(p["c"], minf(1, p["t"] * 3)))
	if not fantome.is_empty():
		var nom := "%s_%d" % [fantome["type"], sim.joueurs[moi]["age"]]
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
	var c := Style.OCRE if j == -2 else (Style.VERT if j == moi else Style.ROUGE)
	_sur.draw_rect(Rect2(p.x - l / 2, p.y, l * clampf(k, 0, 1), 4), c)
