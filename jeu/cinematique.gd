class_name Cinematique
extends Node
## Courte scène avant une mission, jouée par le vrai moteur sur la vraie carte : le décor est celui qui attend le joueur.
## Les plans sont décrits dans data/cinematiques.json.

signal finie

const DT := 1.0 / Simulation.TOURS_PAR_S
const TEINTES := {"": Color.WHITE, "nuit": Color(0.46, 0.54, 0.86), "aube": Color(1.0, 0.84, 0.70), "soir": Color(1.0, 0.74, 0.56), "cendre": Color(0.80, 0.70, 0.64), "hiver": Color(0.84, 0.92, 1.0), "orage": Color(0.60, 0.66, 0.76)}
const FONDU := 0.45

var id := 0
var epilogue := false  # la scène qui suit la victoire
var sim: Simulation
var monde := Monde.new()
var plans: Array = []

var _plan := -1
var _t := 0.0
var _duree := 5.0
var _reste := 0.0
var _de := Vector2.ZERO
var _a := Vector2.ZERO
var _effets: Array = []
var _acteurs: Array = []
var _secousse := 0.0
var _meteo := ""
var _calque := Control.new()
var _teinte := ColorRect.new()
var _voile := ColorRect.new()
var _haut := ColorRect.new()
var _bas := ColorRect.new()
var _qui: Label
var _texte: Label
var _titre: VBoxContainer
var _termine := false
var _cle := ""
var _parole: AudioStream

static func scenes() -> Dictionary:
	# Lu ici et non par Donnees, qui arrondit tout à l'entier pour la simulation
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/cinematiques.json"))

static func existe(id_: int, fin := false) -> bool:
	return id_ >= 0 and scenes().has(Donnees.campagne["missions"][id_]["cle"] + ("_fin" if fin else ""))

func _ready() -> void:
	var m: Dictionary = Donnees.campagne["missions"][id]
	_cle = m["cle"] + ("_fin" if epilogue else "")
	plans = scenes()[_cle]
	var o := Mission.options(id, Campagne.civ, 1)
	sim = Simulation.nouvelle(int(m["graine"]), o[0], o[1])
	sim.bots = []  # chacun joue son rôle, personne ne joue la partie
	for i in sim.mission["vagues"].size():
		sim.mission["vagues"][i] = 1 << 29
	for i in sim.mission["dits"].size():
		sim.mission["dits"][i] = true
	monde.sim = sim
	monde.sans_brouillard = true
	add_child(monde)
	monde._ready_brouillard()
	monde.tout_reveler()
	var c := CanvasLayer.new()
	add_child(c)
	var mul := CanvasItemMaterial.new()
	mul.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_teinte.material = mul
	for x in [_teinte, _calque, _haut, _bas]:
		x.theme = Style.theme()
		x.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		x.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(x)
	_calque.draw.connect(_dessiner)
	for x in [_haut, _bas]:
		x.color = Color.BLACK
	_haut.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_haut.offset_bottom = 64
	_bas.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_bas.offset_top = -118
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bas.add_child(v)
	_qui = Style.etiquette("", 19, Style.OCRE)
	_texte = Style.etiquette("", 26)
	for x in [_qui, _texte]:
		x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(x)
	_titre = VBoxContainer.new()
	_titre.theme = Style.theme()
	_titre.alignment = BoxContainer.ALIGNMENT_CENTER
	_titre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_titre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_titre)
	for x in [["Mission %d  ·  %s" % [id + 1, Donnees.ages[m["age"]]["nom"]], 24, Style.CREME, null], [m["nom"], 62, Style.OCRE, Style.titre]]:
		var l := Style.etiquette(x[0], x[1], x[2], x[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_constant_override("outline_size", 10)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
		_titre.add_child(l)
	_voile.color = Color.BLACK
	_voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_voile)
	var b := Style.bouton("Passer", _fin, Vector2(130, 52))
	b.theme = Style.theme()
	c.add_child(b)
	var g := Style.marges()
	b.position = Vector2(get_viewport().get_visible_rect().size.x - 130 - g.z, 6)
	Son.musique("age_%d" % m["age"])
	_suivant()

func _unhandled_input(ev: InputEvent) -> void:
	# Un toucher passe au plan suivant
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and _t > 0.6:
		_t = maxf(_t, _duree - FONDU)

func _fin() -> void:
	if not _termine:
		_termine = true
		Son.se_taire()
		finie.emit()

# ---------------------------------------------------------------- repères

func _ancre(nom) -> Vector2i:
	if nom is Array:
		return Vector2i(nom[0], nom[1]) * sim.n / 100
	var base: Vector2i = sim.departs[0] + Vector2i(1, 1)
	match nom:
		"ennemi", "allie":
			for j in range(1, sim.joueurs.size()):
				if sim.ennemis(0, j) == (nom == "ennemi"):
					return sim.departs[j] + Vector2i(1, 1)
		"fusee":
			for l in sim.batiments:
				for b in l:
					if b.type == "fusee":
						return Vector2i(b.cx + 1, b.cy + 1)
		"centre":
			return Vector2i(sim.n, sim.n) / 2
		"poisson":
			var mieux := base
			var md := 1 << 60
			for g in sim.gisements:
				var d: int = (Vector2i(g.cx, g.cy) - base).length_squared()
				if g.type == "poisson" and d < md:
					md = d
					mieux = Vector2i(g.cx, g.cy)
			return mieux
	return base

func _case(ancre: Vector2i, p: Array) -> Vector2:
	## [vers le centre de la carte, de côté], en cases depuis le repère.
	var f := Vector2(sim.n / 2.0, sim.n / 2.0) - Vector2(ancre)
	f = Vector2(1, 1).normalized() if f.length() < 4 else f.normalized()
	return (Vector2(ancre) + f * p[0] + f.orthogonal() * p[1]).clamp(Vector2.ONE, Vector2.ONE * (sim.n - 2))

func _camp(qui: String) -> int:
	if qui == "nature":
		return Simulation.NEUTRE
	for j in range(1, sim.joueurs.size()):
		if qui != "moi" and sim.ennemis(0, j) == (qui == "ennemi"):
			return j
	return 0

# ---------------------------------------------------------------- déroulé

func _suivant() -> void:
	_plan += 1
	if _plan >= plans.size():
		_fin()
		return
	for u in _acteurs:
		if sim.ents.has(u.id):
			sim.ents.erase(u.id)
			sim.unites[u.joueur].erase(u)
			monde.retirer(u.id)
	_acteurs.clear()
	var p: Dictionary = plans[_plan]
	var ancre := _ancre(p.get("lieu", "base"))
	for x in p.get("acteurs", []):
		var j := _camp(x["camp"])
		var type: String = sim.champion_de(j) if x["type"] == "champion" else x["type"]
		var mer: bool = type in Simulation.MARINE
		var ids := []
		var g: AStarGrid2D = sim._mer if mer else (sim._ciel if type in Simulation.AVIATION else sim.grille)
		for q in sim._places(Vector2i(_case(ancre, x["en"])), int(x["n"]), g):
			var u := sim._creer_unite(type, j, q)
			ids.append(u.id)
			_acteurs.append(u)
		if x.has("vers"):
			var v := _case(ancre, x["vers"]) * 1000.0
			sim.commander({"j": j, "t": "assaut" if x.get("assaut", false) else "aller", "ids": ids, "x": int(v.x), "y": int(v.y)})
	for x in p.get("chantiers", []):
		var t: int = Donnees.batiments[x[0]]["taille"]
		var q := Vector2i(_case(ancre, x[1]))
		for d in 40:  # l'emplacement libre le plus proche
			var r := q + Vector2i(Vector2.from_angle(d * 2.4) * sqrt(d))
			if sim.peut_placer(x[0], r.x, r.y, 0, 0):
				var b := sim._creer_batiment(x[0], 0, r.x, r.y, x[2])
				if not x[2]:
					sim._appeler_batisseurs(b, 4)
				break
	sim.avancer()
	_evenements()
	var de := _case(ancre, p["de"]) * 1000.0
	var a := _case(ancre, p["a"]) * 1000.0
	_de = Monde.vers_ecran(de.x, de.y)
	_a = Monde.vers_ecran(a.x, a.y)
	_duree = p.get("duree", 5.5)
	_t = 0.0
	_effets = p.get("effets", []).duplicate()
	_meteo = p.get("meteo", "")
	_teinte.color = TEINTES[p.get("teinte", "")]
	_qui.text = p.get("qui", "")
	_qui.visible = _qui.text != ""
	_texte.text = p.get("texte", "")
	_titre.visible = _plan == 0 and not epilogue
	# Le personnage dit sa réplique ; le plan attend qu'il ait fini
	Son.se_taire()
	var son := "res://assets/sons/voix/scene_%s_%d.ogg" % [_cle, _plan]
	_parole = load(son) if _texte.text != "" and ResourceLoader.exists(son) else null
	if _parole:
		_duree = maxf(_duree, _parole.get_length() + 1.5)
	_cadrer()

func _process(dt: float) -> void:
	if _termine:
		return
	_t += dt
	_reste = minf(_reste + dt, DT * 6)
	while _reste >= DT:
		_reste -= DT
		sim.gagnant = -2
		sim.avancer()
		_evenements()
		monde.maj_brouillard()
	monde.melange = clampf(_reste / DT, 0, 1)
	if _parole and _t > 0.6:
		Son.parler(_parole)
		_parole = null
	while not _effets.is_empty() and _effets[0][0] <= _t:
		_effet(_effets.pop_front())
	_secousse = move_toward(_secousse, 0.0, dt * 1.4)
	_voile.color.a = maxf(1.0 - _t / FONDU, 1.0 - (_duree - _t) / FONDU)
	var parle := clampf((_t - 0.5) * 2.5, 0, 1)
	_qui.modulate.a = parle
	_texte.modulate.a = parle
	if _titre.visible:
		_titre.modulate.a = clampf(_t * 1.6, 0, 1) * clampf((3.4 - _t) * 1.6, 0, 1)
	_cadrer()
	_calque.queue_redraw()
	if _t >= _duree:
		_suivant()

func _cadrer() -> void:
	var p: Dictionary = plans[mini(_plan, plans.size() - 1)]
	var ecran := get_viewport().get_visible_rect().size
	var k := smoothstep(0.0, 1.0, clampf(_t / _duree, 0, 1))
	var z: float = lerpf(p["zoom"][0], p["zoom"][1], k)
	var c := _de.lerp(_a, k) + Vector2(sin(_t * 47.0), cos(_t * 39.0)) * 9.0 * _secousse
	c = c.clamp(Vector2(-sim.n * 46, 40), Vector2(sim.n * 46, sim.n * 47))
	monde.scale = Vector2(z, z)
	monde.position = ecran / 2 + Vector2(0, -27) - c * z  # le bandeau du bas est plus haut
	monde.ecran = Rect2(c - ecran / 2 / z, ecran / z)

func _evenements() -> void:
	for ev in sim.evenements:
		if ev["t"] in ["tir", "coup", "mort", "ruine", "souffle", "vide", "fini", "eclair", "zone", "priere", "converti", "soin"]:
			monde.evenement(ev)
	sim.evenements.clear()

func _effet(x: Array) -> void:
	## [instant, genre, …]
	var ancre := _ancre(plans[_plan].get("lieu", "base"))
	match x[1]:
		"son": Son.jouer(x[2], x[3] if x.size() > 3 else 0.0)
		"cri": Son.guerrier(x[2], sim.joueurs[0]["age"], true)
		"secousse": _secousse = x[2]
		"decollage":
			for l in sim.batiments:
				for b in l:
					if b.type == "fusee":
						_secousse = 1.6
						monde.decoller(b)
		"fete":
			var p := _case(ancre, x[2]) * 1000.0
			var haut := Monde.vers_ecran(p.x, p.y) + Vector2(0, -150)
			for k in 3:
				monde.eclats(haut, 22, [Color("ffd36b"), Color("ff7a59"), Color("9fe0ff")][(k + int(p.x)) % 3])
			Son.varier("bois", -8, 0)
		"boum":
			var p := _case(ancre, x[2]) * 1000.0
			_secousse = 1.0
			monde.evenement({"t": "souffle", "x": int(p.x), "y": int(p.y), "r": 3000})
		"feu", "ruine":
			# Le bâtiment le plus proche du point brûle, ou s'effondre
			var p := _case(ancre, x[2]) * 1000.0
			var mieux: Entite = null
			for l in sim.batiments:
				for b in l:
					if b.pv > 0 and not b.type in Simulation.MURS and (mieux == null or Vector2(b.x, b.y).distance_to(p) < Vector2(mieux.x, mieux.y).distance_to(p)):
						mieux = b
			if mieux:
				mieux.pv = 0 if x[1] == "ruine" else mieux.pv_max / 4
				sim._morts = true
				_secousse = 0.6 if x[1] == "ruine" else _secousse
		"missile":
			var p := _case(ancre, x[2]) * 1000.0
			sim.missiles.append([_camp("ennemi"), int(p.x), int(p.y), sim.tour + 22, 0, 0])

# ---------------------------------------------------------------- temps qu'il fait

func _dessiner() -> void:
	var s := _calque.size
	if _meteo == "":
		return
	var nb: int = {"neige": 170, "pluie": 220, "cendres": 90, "braises": 70}[_meteo]
	for i in nb:
		var g := Vector2(fposmod(i * 0.61803, 1.0), fposmod(i * 0.75488, 1.0)) * (s + Vector2(80, 80))
		var pres: float = 0.5 + 0.5 * fposmod(i * 0.3819, 1.0)
		var t := _t + _plan * 9.0
		var v := Vector2.ZERO
		match _meteo:
			"neige": v = Vector2(-60, 120) * pres
			"pluie": v = Vector2(-260, 1150) * pres
			"cendres": v = Vector2(38, 46) * pres
			"braises": v = Vector2(24, -90) * pres
		var p := g + v * t
		if _meteo != "pluie":
			p.x += 18.0 * sin(t * (0.8 + pres) + i)
		p = Vector2(fposmod(p.x, s.x + 80), fposmod(p.y, s.y + 80)) - Vector2(40, 40)
		match _meteo:
			"neige": _calque.draw_circle(p, 1.2 + 2.6 * pres, Color(1, 1, 1, 0.75 * pres))
			"pluie": _calque.draw_line(p, p + Vector2(-5, 22) * pres, Color(0.75, 0.84, 1.0, 0.38 * pres), 1.4)
			"cendres": _calque.draw_circle(p, 1.0 + 1.6 * pres, Color(0.25, 0.23, 0.22, 0.7 * pres))
			"braises": _calque.draw_circle(p, 0.8 + 1.7 * pres, Color(1.0, 0.55 + 0.25 * sin(t * 5 + i), 0.2, 0.85 * pres))
