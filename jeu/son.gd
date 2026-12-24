class_name Son
extends RefCounted
## Bruitages, répliques et ambiance.

static var _lecteurs: Array = []
static var _voix: AudioStreamPlayer
static var _fond: AudioStreamPlayer
static var _dernier := {}
static var actif := true
static var repliques := true
static var _pile := {}  # pour ne pas répéter la même réplique

static func installer(n: Node) -> void:
	_lecteurs.clear()
	for i in 14:
		var l := AudioStreamPlayer.new()
		n.add_child(l)
		_lecteurs.append(l)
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
	var l := "blinde" if ligne == "monte" and age >= 6 else ligne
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
