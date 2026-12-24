class_name Partie
extends Node
## Une partie en cours : fait avancer la simulation et traduit les gestes en commandes.

signal quitter

const DT := 1.0 / Simulation.TOURS_PAR_S
const ZOOM_MIN := 0.55
const ZOOM_MAX := 2.2
const SEUIL := 16.0  # au-delà, le doigt glisse au lieu de toucher

var sim: Simulation
var etat_vue := {}
var moi := 0
var monde := Monde.new()
var hud := Hud.new()
var pause := false
var vitesse := 1
var zoom := 1.15
var centre := Vector2.ZERO  # point du monde au milieu de l'écran
var elan := Vector2.ZERO
var finie := false

var _reste := 0.0
var _doigts := {}
var _depart := Vector2.ZERO
var _temps_appui := 0.0
var _mode := ""  # "", glisse, lasso, fantome, pince
var _dernier_tap := {"t": -1.0, "id": 0}
var _alerte := -1000
var _temps_sauve := 0.0
var _prise := Vector2.ZERO

func _ready() -> void:
	monde.sim = sim
	monde.moi = moi
	add_child(monde)
	var f: Entite = null
	for b in sim.batiments[moi]:
		if f == null or b.type == "foyer":
			f = b
	if f:
		centre = Monde.vers_ecran(f.x, f.y)
	if etat_vue.has("explore"):
		monde.explore = etat_vue["explore"]
		monde.vus = etat_vue["vus"]
		centre = etat_vue["centre"]
		zoom = etat_vue["zoom"]
	for i in 12:
		monde.maj_brouillard()
	var c := CanvasLayer.new()
	add_child(c)
	hud.partie = self
	c.add_child(hud)
	_cadrer()

func ordre(c: Dictionary) -> void:
	c["j"] = moi
	sim.commander(c)

func taille_ecran() -> Vector2:
	return get_viewport().get_visible_rect().size

func _process(dt: float) -> void:
	if not pause and not finie:
		_reste = minf(_reste + dt * vitesse, DT * 6)
		while _reste >= DT:
			_reste -= DT
			sim.avancer()
			_evenements()
			monde.maj_brouillard()
			if sim.gagnant != -2:
				_terminer()
				break
		monde.melange = clampf(_reste / DT, 0, 1)
		_temps_sauve += dt
		if _temps_sauve > 45:
			sauvegarder()
	if _doigts.size() == 1 and _mode == "" and not finie:
		_temps_appui += dt
		if _temps_appui > 0.32 and monde.fantome.is_empty():
			_mode = "lasso"
			Input.vibrate_handheld(25)
			monde.lasso = Rect2(vers_monde(_depart), Vector2(1, 1))
	if _doigts.is_empty() and elan.length() > 8:
		centre -= elan * dt / zoom
		elan *= pow(0.02, dt)
	_cadrer()

func _cadrer() -> void:
	centre = centre.clamp(Vector2(-Monde.N * 46, 40), Vector2(Monde.N * 46, Monde.N * 47))
	monde.scale = Vector2(zoom, zoom)
	monde.position = taille_ecran() / 2 - centre * zoom

func vers_monde(p: Vector2) -> Vector2:
	return (p - monde.position) / zoom

func _evenements() -> void:
	for ev in sim.evenements:
		monde.evenement(ev)
		match ev["t"]:
			"tir", "coup":
				if ev["cj"] == moi and ev["j"] >= 0 and sim.tour - _alerte > 200:
					_alerte = sim.tour
					hud.message("On nous attaque !", Style.ROUGE)
					hud.alerte = Vector2(ev["x2"], ev["y2"])
					hud.alerte_t = 6.0
					Son.jouer("alerte")
					Input.vibrate_handheld(120)
				elif ev["cj"] == moi and ev["j"] >= 0:
					_alerte = maxi(_alerte, sim.tour - 150)
			"fini":
				if ev["j"] == moi:
					Son.jouer("fini", -4)
					hud.message(Donnees.batiments[ev["type"]]["nom"] + " : construction terminée")
			"forme":
				if ev["j"] == moi:
					Son.jouer("forme", -6)
			"age":
				Son.jouer("age")
				if ev["j"] == moi:
					hud.message("Ton clan entre dans l'âge du bronze !", Style.OCRE)
				else:
					hud.message("L'adversaire entre dans l'âge du bronze.", Style.ROUGE)
	sim.evenements.clear()

func _terminer() -> void:
	finie = true
	monde.tout_reveler()
	DirAccess.remove_absolute("user://partie.sav")
	Son.jouer("victoire" if sim.gagnant == moi else "defaite")
	hud.fin(sim.gagnant == moi)

func sauvegarder() -> void:
	_temps_sauve = 0.0
	if finie:
		return
	# On écrit à côté puis on remplace : une coupure ne détruit pas la partie
	var f := FileAccess.open("user://partie.tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_var({"sim": sim.sauver(), "vue": {"explore": monde.explore, "vus": monde.vus, "centre": centre, "zoom": zoom}})
	f.close()
	DirAccess.rename_absolute("user://partie.tmp", "user://partie.sav")

func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_APPLICATION_PAUSED:
		sauvegarder()
		if is_inside_tree() and not finie:
			hud.menu_pause(true)
	elif quoi == NOTIFICATION_WM_GO_BACK_REQUEST and not finie:
		if not monde.fantome.is_empty():
			annuler_placement()
		elif not monde.selection.is_empty():
			selectionner([])
		else:
			hud.menu_pause(not pause)
	elif quoi == NOTIFICATION_WM_CLOSE_REQUEST:
		sauvegarder()

# ---------------------------------------------------------------- sélection

func selectionner(ids: Array) -> void:
	monde.selection = ids
	hud.rafraichir()

func guerriers() -> Array:
	return sim.unites[moi].filter(func(u): return sim.est_militaire(u)).map(func(u): return u.id)

func choix_militaires() -> Array:
	return monde.selection.filter(func(i):
		var e: Entite = sim.ents.get(i)
		return e and e.genre == Entite.UNITE and e.joueur == moi and sim.est_militaire(e))

func _toucher(p: Vector2) -> Entite:
	## L'élément sous le doigt : unités d'abord, puis bâtiments, puis gisements.
	var m := vers_monde(p)
	var mieux: Entite = null
	var md := maxf(30.0, 40.0 / zoom)
	for l in sim.unites:
		for u in l:
			if not monde.est_visible(u):
				continue
			var gros: bool = u.type == "mammouth"
			var d := m.distance_to(monde.pos(u) + Vector2(0, -40 if gros else -24)) - (28.0 if gros else 0.0)
			# Un guerrier ou un ennemi est plus facile à toucher qu'un villageois au travail
			if u.type == "villageois" and u.joueur == moi:
				d += 9
			if d < md:
				md = d
				mieux = u
	if mieux:
		return mieux
	var c := Vector2i((Monde.vers_carte(m) / 1000.0).floor())
	for j in 2:
		for b in sim.batiments[j]:
			if monde.est_visible(b):
				var haut := 0 if b.type == "champ" else 1
				for k in range(0, haut + 1):  # toucher le toit compte aussi
					if Rect2i(b.cx, b.cy, b.taille, b.taille).has_point(c + Vector2i(k, k)):
						return b
	for g in sim.gisements:
		if monde.a_explore(Vector2i(g.cx, g.cy)) and (Vector2i(g.cx, g.cy) == c or Vector2i(g.cx, g.cy) == c + Vector2i(1, 1)):
			return g
	return null

func _tap(p: Vector2) -> void:
	if not monde.fantome.is_empty():
		_placer_fantome(vers_monde(p))
		return
	var e := _toucher(p)
	var m := vers_monde(p)
	var but := Monde.vers_carte(m)
	var sel: Array = monde.selection.filter(func(i): return sim.ents.has(i))
	var miennes := sel.filter(func(i): return sim.ents[i].genre == Entite.UNITE and sim.ents[i].joueur == moi)
	var maintenant := Time.get_ticks_msec() / 1000.0
	if e and e.joueur == moi and not (e.genre == Entite.BATIMENT and not miennes.is_empty() and _aider(miennes, e)):
		Son.jouer("clic")
		if e.genre == Entite.UNITE and _dernier_tap["id"] == e.id and maintenant - _dernier_tap["t"] < 0.4:
			# Double tap : toutes les unités du même type à l'écran
			var r := Rect2(vers_monde(Vector2.ZERO), taille_ecran() / zoom)
			selectionner(sim.unites[moi].filter(func(u): return u.type == e.type and r.has_point(monde.pos(u))).map(func(u): return u.id))
		else:
			selectionner([e.id])
		_dernier_tap = {"t": maintenant, "id": e.id}
		return
	if e and e.joueur == moi:
		return
	if not miennes.is_empty():
		if e and (e.joueur == 1 - moi or e.type == "mammouth"):
			ordre({"t": "attaquer", "ids": miennes, "cible": e.id})
			monde.marquer(monde.pos(e), Style.ROUGE)
		elif e and e.genre == Entite.GISEMENT and miennes.any(func(i): return sim.ents[i].type == "villageois"):
			ordre({"t": "recolter", "ids": miennes, "cible": e.id})
			monde.marquer(monde.pos(e), Style.OCRE)
		else:
			ordre({"t": "assaut", "ids": miennes, "x": int(but.x), "y": int(but.y)})
			monde.marquer(m, Style.VERT)
		Son.jouer("clic")
		return
	if sel.size() == 1 and sim.ents[sel[0]].joueur == moi and sim.ents[sel[0]].type == "camp" and e == null and hud.ralliement:
		ordre({"t": "ralliement", "batiment": sel[0], "x": int(but.x), "y": int(but.y)})
		hud.ralliement = false
		monde.marquer(m, Color.WHITE)
		hud.rafraichir()
		return
	if e:
		Son.jouer("clic")
		selectionner([e.id])
	else:
		selectionner([])

func _aider(ids: Array, b: Entite) -> bool:
	var v := ids.filter(func(i): return sim.ents[i].type == "villageois")
	if v.is_empty():
		return false
	if not b.fini or b.pv < b.pv_max:
		ordre({"t": "batir", "ids": v, "cible": b.id})
	elif b.type == "champ":
		ordre({"t": "recolter", "ids": v, "cible": b.id})
	else:
		return false
	monde.marquer(monde.pos(b), Style.OCRE)
	return true

# ---------------------------------------------------------------- construction

func commencer_placement(type: String) -> void:
	selectionner([])
	monde.fantome = {"type": type, "taille": Donnees.batiments[type]["taille"], "x": 0, "y": 0, "ok": false}
	# On propose d'emblée un endroit valable près du centre de l'écran
	var c := Vector2i((Monde.vers_carte(centre) / 1000.0).floor())
	var mieux := _chercher_place(type, c, 1)
	if mieux.x < 0:
		mieux = _chercher_place(type, c, 0)
	if mieux.x < 0:
		mieux = c
	monde.fantome["x"] = mieux.x
	monde.fantome["y"] = mieux.y
	monde.fantome["ok"] = _libre(type, mieux.x, mieux.y)
	hud.rafraichir()

func _chercher_place(type: String, c: Vector2i, marge: int) -> Vector2i:
	for r in range(0, 18):
		for x in range(-r, r + 1):
			for y in ([-r, r] if absi(x) != r else range(-r, r + 1)):
				if _libre(type, c.x + x, c.y + y) and sim.peut_placer(type, c.x + x, c.y + y, marge):
					return c + Vector2i(x, y)
	return Vector2i(-1, -1)

func _libre(type: String, x: int, y: int) -> bool:
	var t: int = Donnees.batiments[type]["taille"]
	for i in t:
		for k in t:
			if not monde.a_explore(Vector2i(x + i, y + k)):
				return false
	return sim.peut_placer(type, x, y)

func _placer_fantome(m: Vector2) -> void:
	var f: Dictionary = monde.fantome
	var c := Vector2i((Monde.vers_carte(m) / 1000.0 - Vector2.ONE * (f["taille"] - 1) / 2.0).floor())
	c = c.clamp(Vector2i.ZERO, Vector2i.ONE * (Monde.N - f["taille"]))
	if c != Vector2i(f["x"], f["y"]):
		f["x"] = c.x
		f["y"] = c.y
		f["ok"] = _libre(f["type"], c.x, c.y)
		hud.rafraichir()

func valider_placement() -> void:
	var f: Dictionary = monde.fantome
	if f.is_empty() or not _libre(f["type"], f["x"], f["y"]):
		hud.message("Impossible de construire ici", Style.ROUGE)
		return
	if not sim.peut_payer(moi, sim.cout(moi, f["type"])):
		hud.message("Il manque des ressources", Style.ROUGE)
		return
	ordre({"t": "construire", "type": f["type"], "x": f["x"], "y": f["y"]})
	Son.jouer("pose")
	monde.fantome = {}
	hud.onglet = ""
	hud.rafraichir()

func annuler_placement() -> void:
	monde.fantome = {}
	hud.rafraichir()

# ---------------------------------------------------------------- gestes

func _unhandled_input(ev: InputEvent) -> void:
	if finie:
		return
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_doigts[ev.index] = ev.position
			elan = Vector2.ZERO
			if _doigts.size() == 1:
				_depart = ev.position
				_temps_appui = 0.0
				_mode = ""
				if not monde.fantome.is_empty() and _sur_fantome(ev.position):
					_mode = "fantome"
					_prise = _centre_fantome() - vers_monde(ev.position)
			else:
				_mode = "pince"
				monde.lasso = Rect2()
		elif _doigts.has(ev.index):
			_doigts.erase(ev.index)
			if _doigts.is_empty():
				if _mode == "":
					_tap(ev.position)
				elif _mode == "lasso":
					_finir_lasso()
				_mode = ""
	elif ev is InputEventScreenDrag and _doigts.has(ev.index):
		_glisser(ev)
	elif ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoomer(1.12, ev.position)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoomer(1 / 1.12, ev.position)

func _glisser(ev: InputEventScreenDrag) -> void:
	var avant: Vector2 = _doigts[ev.index]
	_doigts[ev.index] = ev.position
	if _doigts.size() >= 2:
		var autre := Vector2.ZERO
		for i in _doigts:
			if i != ev.index:
				autre = _doigts[i]
				break
		var d0 := avant.distance_to(autre)
		var d1 := ev.position.distance_to(autre)
		centre -= (ev.position - avant) / 2 / zoom
		if d0 > 20:
			zoomer(d1 / d0, (ev.position + autre) / 2)
		return
	match _mode:
		"":
			if ev.position.distance_to(_depart) > SEUIL:
				_mode = "glisse"
				centre -= (ev.position - _depart) / zoom
		"glisse":
			centre -= (ev.position - avant) / zoom
			elan = ev.velocity.limit_length(2600)
		"lasso":
			monde.lasso.size = vers_monde(ev.position) - monde.lasso.position
		"fantome":
			_placer_fantome(vers_monde(ev.position) + _prise)

func zoomer(k: float, p: Vector2) -> void:
	_cadrer()
	var m := vers_monde(p)
	zoom = clampf(zoom * k, ZOOM_MIN, ZOOM_MAX)
	centre = m - (p - taille_ecran() / 2) / zoom
	_cadrer()

func _finir_lasso() -> void:
	var r := monde.lasso.abs()
	monde.lasso = Rect2()
	var ids := []
	var vill := []
	for u in sim.unites[moi]:
		if r.has_point(monde.pos(u) + Vector2(0, -14)):
			(ids if sim.est_militaire(u) else vill).append(u.id)
	selectionner(ids if not ids.is_empty() else vill)

func _centre_fantome() -> Vector2:
	var f: Dictionary = monde.fantome
	return Monde.vers_ecran((f["x"] + f["taille"] / 2.0) * 1000, (f["y"] + f["taille"] / 2.0) * 1000)

func _sur_fantome(p: Vector2) -> bool:
	return vers_monde(p).distance_to(_centre_fantome() + Vector2(0, -20)) < maxf(70, 34.0 * monde.fantome["taille"])
