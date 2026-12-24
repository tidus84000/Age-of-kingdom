class_name Partie
extends Node
## Une partie en cours : fait avancer la simulation et traduit les gestes en commandes.

signal quitter

const DT := 1.0 / Simulation.TOURS_PAR_S
const ZOOM_MIN := 0.42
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
var _agacement := 0
var _dernier_cor := -20000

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
	monde._ready_brouillard()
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
		if (_temps_appui > 0.32 or hud.cadre) and monde.fantome.is_empty():
			_mode = "lasso"
			if not hud.cadre:
				Input.vibrate_handheld(25)
			monde.lasso = Rect2(vers_monde(_depart), Vector2(1, 1))
	if _doigts.is_empty() and elan.length() > 8:
		centre -= elan * dt / zoom
		elan *= pow(0.02, dt)
	_cadrer()

func _cadrer() -> void:
	centre = centre.clamp(Vector2(-sim.n * 46, 40), Vector2(sim.n * 46, sim.n * 47))
	monde.scale = Vector2(zoom, zoom)
	monde.position = taille_ecran() / 2 - centre * zoom
	monde.ecran = Rect2(centre - taille_ecran() / 2 / zoom, taille_ecran() / zoom)

func vers_monde(p: Vector2) -> Vector2:
	return (p - monde.position) / zoom

func _evenements() -> void:
	for ev in sim.evenements:
		monde.evenement(ev)
		match ev["t"]:
			"tir", "coup":
				if ev["cj"] == moi and ev["j"] >= 0 and sim.tour - _alerte > 250:
					_alerte = sim.tour
					hud.message("On nous attaque ! (%s)" % nom(ev["j"]), Style.ROUGE)
					hud.alerte = Vector2(ev["x2"], ev["y2"])
					hud.alerte_t = 6.0
					Son.jouer("cor_alerte", 0, 8000)
					Input.vibrate_handheld(120)
				elif ev["cj"] == moi and ev["j"] >= 0:
					_alerte = maxi(_alerte, sim.tour - 180)
			"fini":
				if ev["j"] == moi:
					Son.jouer("fini", -6)
					hud.message(sim.stats[moi][ev["type"]]["nom"] + " : construction terminée")
					if randi() % 3 == 0:
						Son.villageois(randi(), "fini", 9000)
			"forme":
				if ev["j"] == moi:
					Son.jouer("forme", -8)
			"age":
				var a: String = Donnees.ages[ev["age"]]["nom"]
				if ev["j"] == moi:
					Son.jouer("age")
					hud.message("Ton peuple entre dans une nouvelle ère : %s !" % a, Style.OCRE)
					monde.celebrer()
				else:
					hud.message("%s : %s" % [nom(ev["j"]), a], Style.GRIS)
			"renfort":
				if ev["j"] == moi:
					var noms: Array = Donnees.ressources["noms"]
					hud.valider_ressource(ev["vers"], ev["de"])
					hud.message("Un villageois part pour : %s%s" % [noms[ev["vers"]].to_lower(), "" if ev["de"] < 0 else " (il quitte : %s)" % noms[ev["de"]].to_lower()])
					Son.villageois(ev["u"], Donnees.ressources["ordre"][ev["vers"]], 4000)
			"renfort_non":
				if ev["j"] == moi:
					var r: String = Donnees.ressources["noms"][ev["vers"]].to_lower()
					hud.message("Aucun villageois disponible" if ev["plein"] else "Aucun gisement accessible (%s) : construis un dépôt plus près" % r, Style.ROUGE)
			"elimine":
				hud.message("Peuple vaincu : %s" % nom(ev["j"]), Style.OCRE)
			"fusee":
				Son.jouer("cor_attaque")
				if sim.ennemis(moi, ev["j"]):
					hud.message("Fusée ennemie prête (%s) : détruis-la avant 90 secondes !" % nom(ev["j"]), Style.ROUGE)
				else:
					hud.message("La fusée est prête : protège-la 90 secondes !", Style.OCRE)
			"decollage":
				Son.jouer("decollage")
	sim.evenements.clear()
	if sim.joueurs[moi]["elimine"] and sim.gagnant == -2:
		sim.gagnant = -1

func nom(j: int) -> String:
	return Donnees.civilisations[sim.joueurs[j]["civ"]]["nom"]

func victoire() -> bool:
	return sim.gagnant >= 0 and not sim.ennemis(moi, sim.gagnant) or sim.gagnant == moi

func _terminer() -> void:
	finie = true
	monde.tout_reveler()
	DirAccess.remove_absolute("user://partie.sav")
	Son.jouer("victoire" if victoire() else "defaite")
	hud.fin(victoire())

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
			if u.abri > 0 or not monde.est_visible(u):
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
	for j in sim.batiments.size():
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
		var armee := choix_militaires()
		if e.genre == Entite.UNITE and _dernier_tap["id"] == e.id and maintenant - _dernier_tap["t"] < 0.4:
			# Double tap : toutes les unités du même type à l'écran
			var r := Rect2(vers_monde(Vector2.ZERO), taille_ecran() / zoom)
			selectionner(sim.unites[moi].filter(func(u): return u.type == e.type and r.has_point(monde.pos(u))).map(func(u): return u.id))
		elif e.genre == Entite.UNITE and sim.est_militaire(e) and not armee.is_empty() and not armee == [e.id]:
			# Une armée est déjà choisie : on ajoute ou on retire cette unité
			if e.id in armee:
				armee.erase(e.id)
			else:
				armee.append(e.id)
			selectionner(armee)
		else:
			selectionner([e.id])
		_agacement = _agacement + 1 if _dernier_tap["id"] == e.id and maintenant - _dernier_tap["t"] < 3.0 else 0
		_dernier_tap = {"t": maintenant, "id": e.id}
		_parler(e, _agacement)
		return
	if e and e.joueur == moi:
		return
	if not miennes.is_empty():
		if e and (e.type == "mammouth" or (e.joueur >= 0 and sim.ennemis(moi, e.joueur))):
			ordre({"t": "attaquer", "ids": miennes, "cible": e.id})
			monde.marquer(monde.pos(e), Style.ROUGE)
			_crier(miennes, true)
		elif e and e.genre == Entite.GISEMENT and miennes.any(func(i): return sim.ents[i].type == "villageois"):
			ordre({"t": "recolter", "ids": miennes, "cible": e.id})
			monde.marquer(monde.pos(e), Style.OCRE)
			var res: String = Donnees.ressources["gisements"][e.type]["donne"]
			if sim.ressource_ouverte(moi, Simulation._metier_de(e)):
				Son.villageois(miennes[0], res if randi() % 2 == 0 else "ordre")
			else:
				hud.message("Ton peuple ne sait pas encore exploiter ça : il faut %s" % _article(Donnees.ages[Donnees.ressources["age"][Simulation._metier_de(e)]]["nom"]), Style.ROUGE)
		else:
			# Un ordre de marche va jusqu'au bout ; le mode combat s'arrête pour se battre
			ordre({"t": "assaut" if hud.combat else "aller", "ids": miennes, "x": int(but.x), "y": int(but.y)})
			monde.marquer(m, Style.VERT)
			_crier(miennes, _ennemi_vers(but))
		Son.jouer("clic")
		return
	if sel.size() == 1 and sim.ents[sel[0]].joueur == moi and sim.ents[sel[0]].type in ["camp", "atelier"] and e == null and hud.ralliement:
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

func _article(age: String) -> String:
	return ("l'" + age.to_lower()) if age.begins_with("Â") else ("la " + age if age == "Renaissance" else "les " + age)

func _ennemi_vers(but: Vector2) -> bool:
	for j in sim.adversaires(moi):
		for l in [sim.unites[j], sim.batiments[j]]:
			for v in l:
				if absf(v.x - but.x) < 7000 and absf(v.y - but.y) < 7000 and monde.est_visible(v):
					return true
	return false

func _parler(e: Entite, agace: int) -> void:
	if e.genre != Entite.UNITE:
		return
	if e.type == "villageois":
		Son.villageois(e.id, "agace" if agace >= 3 else "choisi", 600 if agace >= 3 else 2500)
		return
	Son.guerrier(e.type, sim.joueurs[moi]["age"], false)
	_monture(e.type)

func _monture(type: String) -> void:
	var age: int = sim.joueurs[moi]["age"]
	if type == "monte":
		Son.jouer("galop" if age < 6 else ("mecha" if age == 9 else "moteur"), -7, 900)

func _crier(ids: Array, attaque: bool) -> void:
	## Voix et bruits de l'unité la plus nombreuse ; le cor sonne pour une vraie armée.
	var n := {}
	for i in ids:
		n[sim.ents[i].type] = n.get(sim.ents[i].type, 0) + 1
	var chef := ""
	for t in n:
		if chef == "" or n[t] > n[chef]:
			chef = t
	if chef == "villageois":
		Son.villageois(ids[0], "ordre")
		return
	_monture(chef if not n.has("monte") else "monte")
	if not attaque:
		if randi() % 2 == 0:
			Son.guerrier(chef, sim.joueurs[moi]["age"], false)
		return
	if ids.size() >= 5 and Time.get_ticks_msec() - _dernier_cor > 15000:
		_dernier_cor = Time.get_ticks_msec()
		Son.jouer("cor_attaque")
		get_tree().create_timer(1.6).timeout.connect(func(): Son.jouer("voix/clameur_%d" % (randi() % 3), -3))
	else:
		Son.guerrier(chef, sim.joueurs[moi]["age"], true)

func renforcer(g: Entite) -> void:
	## Bouton « +1 villageois » d'un gisement choisi sur la carte.
	Son.jouer("clic")
	if g.genre == Entite.GISEMENT and not sim.ressource_ouverte(moi, Simulation._metier_de(g)):
		hud.message("Ton peuple ne sait pas encore exploiter ça : il faut %s" % _article(Donnees.ages[Donnees.ressources["age"][Simulation._metier_de(g)]]["nom"]), Style.ROUGE)
	else:
		ordre({"t": "renfort", "cible": g.id})
		monde.marquer(monde.pos(g), Style.OCRE)
	selectionner([g.id])

func _aider(ids: Array, b: Entite) -> bool:
	var v := ids.filter(func(i): return sim.ents[i].type == "villageois")
	if v.is_empty():
		return false
	if b.fini and b.pv < b.pv_max and not sim.peut_reparer(moi):
		hud.message("On apprend à réparer à partir de l'âge du fer", Style.GRIS)
		return true
	if not b.fini or b.pv < b.pv_max:
		ordre({"t": "batir", "ids": v, "cible": b.id})
	elif sim.carac(b).has("abri") and b.fini:
		if sim.places_abri(b) == 0:
			hud.message("Il n'y a plus de place ici", Style.ROUGE)
			return true
		ordre({"t": "abriter", "ids": v, "cible": b.id})
		hud.message("À l'abri !")
		monde.marquer(monde.pos(b), Style.OCRE)
		return true
	elif b.type == "champ":
		ordre({"t": "recolter", "ids": v, "cible": b.id})
	else:
		return false
	monde.marquer(monde.pos(b), Style.OCRE)
	Son.villageois(v[0], "batir" if b.type != "champ" else "nourriture")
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
	c = c.clamp(Vector2i.ZERO, Vector2i.ONE * (sim.n - f["taille"]))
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
	if randi() % 2 == 0:
		Son.villageois(randi(), "batir", 7000)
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
			if hud.cadre:
				_mode = "lasso"
				monde.lasso = Rect2(vers_monde(_depart), vers_monde(ev.position) - vers_monde(_depart))
			elif ev.position.distance_to(_depart) > SEUIL:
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
	hud.cadre = false
	var ids := []
	var vill := []
	for u in sim.unites[moi]:
		if u.abri == 0 and r.has_point(monde.pos(u) + Vector2(0, -14)):
			(ids if sim.est_militaire(u) else vill).append(u.id)
	# Un nouveau cadre complète l'armée déjà choisie
	if not ids.is_empty():
		for i in choix_militaires():
			if not i in ids:
				ids.append(i)
	selectionner(ids if not ids.is_empty() else vill)
	if not ids.is_empty():
		_parler(sim.ents[ids[0]], 0)

func _centre_fantome() -> Vector2:
	var f: Dictionary = monde.fantome
	return Monde.vers_ecran((f["x"] + f["taille"] / 2.0) * 1000, (f["y"] + f["taille"] / 2.0) * 1000)

func _sur_fantome(p: Vector2) -> bool:
	return vers_monde(p).distance_to(_centre_fantome() + Vector2(0, -20)) < maxf(70, 34.0 * monde.fantome["taille"])
