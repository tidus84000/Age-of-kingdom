class_name Son
extends RefCounted
## Bruitages, répliques et ambiance.

static var _lecteurs: Array = []
static var _voix: AudioStreamPlayer
static var _fond: AudioStreamPlayer
static var _dernier := {}
static var _musiques: Array = []
static var _tambours: AudioStreamPlayer
static var _morceau := ""
static var _cote := 0
static var musique_active := true
static var actif := true
static var repliques := true
static var _pile := {}  # pour ne pas répéter la même réplique

static func installer(n: Node) -> void:
	_lecteurs.clear()
	for i in 14:
		var l := AudioStreamPlayer.new()
		n.add_child(l)
		_lecteurs.append(l)
	_musiques.clear()
	for i in 2:
		var l := AudioStreamPlayer.new()
		l.volume_db = -60
		n.add_child(l)
		_musiques.append(l)
	_tambours = AudioStreamPlayer.new()
	_tambours.volume_db = -60
	n.add_child(_tambours)
	_voix = AudioStreamPlayer.new()
	n.add_child(_voix)
	_fond = AudioStreamPlayer.new()
	_fond.volume_db = -14
	n.add_child(_fond)

static func ambiance(oui: bool) -> void:
	if oui and actif:
		if not _fond.playing:
			var s: AudioStreamOggVorbis = load("res://assets/sons/ambiance.ogg")
			s.loop = true
			_fond.stream = s
			_fond.play()
	else:
		_fond.stop()

static func jouer(nom: String, volume := 0.0, ecart := 90) -> void:
	var t := Time.get_ticks_msec()
	if not actif or t - _dernier.get(nom, -10000) < ecart:
		return
	_dernier[nom] = t
	for l in _lecteurs:
		if not l.playing:
			l.stream = load("res://assets/sons/%s.ogg" % nom)
			l.volume_db = volume
			l.pitch_scale = randf_range(0.95, 1.05)
			l.play()
			return

static func varier(nom: String, volume := 0.0, ecart := 90) -> void:
	## Sons qui existent en trois variantes.
	var t := Time.get_ticks_msec()
	if t - _dernier.get(nom, -10000) < ecart:
		return
	_dernier[nom] = t
	jouer("%s_%d" % [nom, randi() % 3], volume, 0)

const NOMBRES := {"choisi": 5, "ordre": 5, "nourriture": 2, "bois": 2, "pierre": 2, "metal": 2, "or": 2, "energie": 2, "batir": 3, "fini": 3, "agace": 5}

static func villageois(qui: int, theme: String, ecart := 2500) -> void:
	_dire("%s_%s" % ["h" if qui % 2 == 0 else "f", theme], NOMBRES[theme], ecart)

static func guerrier(ligne: String, age: int, attaque: bool) -> void:
	if ligne == "peche":
		villageois(randi(), "ordre")
		return
	var l: String = "blinde" if ligne == "monte" and age >= 6 else {"heros": "tir", "belier": "siege", "navire": "tir", "bombarde": "siege"}.get(ligne, ligne)
	_dire("%s_%s" % [l, "attaque" if attaque else "choisi"], 3 if attaque else 2, 1500)

static func _dire(nom: String, nombre: int, ecart: int) -> void:
	var t := Time.get_ticks_msec()
	if not actif or not repliques or _voix.playing or t - _dernier.get("voix", -10000) < ecart:
		return
	_dernier["voix"] = t
	if _pile.get(nom, []).is_empty():
		_pile[nom] = range(nombre)
		_pile[nom].shuffle()
	_voix.stream = load("res://assets/sons/voix/%s_%d.ogg" % [nom, _pile[nom].pop_back()])
	_voix.volume_db = -1
	_voix.play()

# ---------------------------------------------------------------- musique

static func musique(nom: String) -> void:
	## Change de morceau en fondu ; "" pour le silence.
	if not musique_active:
		nom = ""
	if nom == _morceau:
		return
	_morceau = nom
	_cote = 1 - _cote
	if nom != "":
		var s: AudioStreamOggVorbis = load("res://assets/sons/musique/%s.ogg" % nom)
		s.loop = true
		_musiques[_cote].stream = s
		_musiques[_cote].play()

static func doser(dt: float, bataille: int) -> void:
	## À appeler à chaque image. bataille : -1 au calme, sinon 0 à 2 selon l'époque.
	var combat := bataille >= 0 and musique_active and _morceau != ""
	for i in 2:
		var but := -60.0
		if i == _cote and _morceau != "":
			but = -15.0 if combat else (-13.0 if _voix.playing else -8.0)
		var l: AudioStreamPlayer = _musiques[i]
		l.volume_db = move_toward(l.volume_db, but, dt * (28.0 if but > l.volume_db else 18.0))
		if l.playing and l.volume_db <= -59.0 and i != _cote:
			l.stop()
	if combat:
		var nom := "res://assets/sons/musique/bataille_%d.ogg" % bataille
		if not _tambours.playing or _tambours.stream.resource_path != nom:
			var s: AudioStreamOggVorbis = load(nom)
			s.loop = true
			_tambours.stream = s
			_tambours.play()
	_tambours.volume_db = move_toward(_tambours.volume_db, -9.0 if combat else -60.0, dt * (45.0 if combat else 12.0))
	if _tambours.playing and _tambours.volume_db <= -59.0:
		_tambours.stop()

static func reciter(mission: int) -> void:
	if actif and repliques:
		_voix.stream = load("res://assets/sons/voix/recit_%d.ogg" % mission)
		_voix.volume_db = 0
		_voix.play()

static func se_taire() -> void:
	_voix.stop()

static func charger_reglages() -> void:
	var c := ConfigFile.new()
	if c.load("user://reglages.cfg") == OK:
		actif = c.get_value("son", "actif", true)
		repliques = c.get_value("son", "repliques", true)
		musique_active = c.get_value("son", "musique", true)
		Monde.troupes = c.get_value("image", "troupes", true)

static func enregistrer_reglages() -> void:
	var c := ConfigFile.new()
	c.set_value("son", "actif", actif)
	c.set_value("son", "repliques", repliques)
	c.set_value("son", "musique", musique_active)
	c.set_value("image", "troupes", Monde.troupes)
	c.save("user://reglages.cfg")
