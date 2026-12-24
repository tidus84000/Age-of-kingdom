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
static var actif := true
static var effacer_musique := true  # la musique baisse pendant les répliques
static var tambours := true
static var bavardage := 1  # 0 discret, 1 normal, 2 pipelette
static var vibrations := true
static var volumes := {"Master": 100, "Musique": 80, "Combat": 90, "Travail": 80, "Voix": 100, "Alertes": 90, "Ambiance": 70}
const COMBAT := ["arc", "canon", "catapulte", "fronde", "fusil", "lame", "laser", "masse", "mitraille", "roquette", "explosion", "ecroulement", "barrit", "galop", "mecha", "moteur", "voix/clameur"]
const TRAVAIL := ["bois", "marteau", "pioche", "soin", "pose"]
static var _pile := {}  # pour ne pas répéter la même réplique

static func canal(nom: String) -> String:
	var famille := nom.trim_suffix("_" + nom.get_slice("_", nom.get_slice_count("_") - 1)) if nom.right(1).is_valid_int() else nom
	return "Combat" if famille in COMBAT else ("Travail" if famille in TRAVAIL else "Alertes")

static func appliquer() -> void:
	## Un canal de mixage par famille de sons.
	for b in volumes:
		var i := AudioServer.get_bus_index(b)
		if i < 0:
			i = AudioServer.bus_count
			AudioServer.add_bus(i)
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, pow(volumes[b] / 100.0, 1.6))))
		AudioServer.set_bus_mute(i, volumes[b] == 0 or (b == "Master" and not actif))

static func vibrer(ms: int) -> void:
	if vibrations:
		Input.vibrate_handheld(ms)

static func installer(n: Node) -> void:
	appliquer()
	_lecteurs.clear()
	for i in 14:
		var l := AudioStreamPlayer.new()
		n.add_child(l)
		_lecteurs.append(l)
	_musiques.clear()
	for i in 2:
		var l := AudioStreamPlayer.new()
		l.volume_db = -60
		l.bus = "Musique"
		n.add_child(l)
		_musiques.append(l)
	_tambours = AudioStreamPlayer.new()
	_tambours.volume_db = -60
	_tambours.bus = "Musique"
	n.add_child(_tambours)
	_voix = AudioStreamPlayer.new()
	_voix.bus = "Voix"
	n.add_child(_voix)
	_fond = AudioStreamPlayer.new()
	_fond.volume_db = -14
	_fond.bus = "Ambiance"
	n.add_child(_fond)

static func ambiance(oui: bool) -> void:
	if oui:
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
			l.bus = canal(nom)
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
	var l: String = "blinde" if ligne == "monte" and age >= 6 else {"heros": "tir", "belier": "siege", "navire": "tir", "bombarde": "siege", "transport": "tir", "ballon": "tir", "chasseur": "tir", "bombardier": "siege", "pretre": "soin",
		"paladin": "monte" if age < 6 else "blinde", "trappeur": "tir", "droujinnik": "melee", "repetition": "tir", "elephant": "monte" if age < 6 else "blinde", "samourai": "melee", "tortue": "siege", "aigle": "tir", "ours": "monte", "dragon": "monte", "tigre": "monte", "renard": "melee"}.get(ligne, ligne)
	_dire("%s_%s" % [l, "attaque" if attaque else "choisi"], 3 if attaque else 2, 1500)

static func _dire(nom: String, nombre: int, ecart: int) -> void:
	var t := Time.get_ticks_msec()
	if not actif or volumes["Voix"] == 0 or _voix.playing or t - _dernier.get("voix", -10000) < ecart * [4, 1, 0][bavardage]:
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
	var combat := bataille >= 0 and tambours and _morceau != ""
	for i in 2:
		var but := -60.0
		if i == _cote and _morceau != "":
			but = -15.0 if combat else (-14.0 if _voix.playing and effacer_musique else -8.0)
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
	if actif and volumes["Voix"] > 0:
		_voix.stream = load("res://assets/sons/voix/recit_%d.ogg" % mission)
		_voix.volume_db = 0
		_voix.play()

static func se_taire() -> void:
	_voix.stop()

static func charger_reglages() -> void:
	var c := ConfigFile.new()
	if c.load("user://reglages.cfg") == OK:
		actif = c.get_value("son", "actif", true)
		# Réglages d'avant la 0.4 : de simples oui ou non
		if not c.get_value("son", "repliques", true):
			volumes["Voix"] = 0
		if not c.get_value("son", "musique", true):
			volumes["Musique"] = 0
		for b in volumes:
			volumes[b] = clampi(c.get_value("volumes", b, volumes[b]), 0, 100)
		effacer_musique = c.get_value("son", "effacer_musique", true)
		tambours = c.get_value("son", "tambours", true)
		bavardage = clampi(c.get_value("son", "bavardage", 1), 0, 2)
		vibrations = c.get_value("jeu", "vibrations", true)
		Monde.troupes = c.get_value("image", "troupes", true)
	appliquer()

static func enregistrer_reglages() -> void:
	var c := ConfigFile.new()
	for b in volumes:
		c.set_value("volumes", b, volumes[b])
	c.set_value("son", "actif", actif)
	c.set_value("son", "effacer_musique", effacer_musique)
	c.set_value("son", "tambours", tambours)
	c.set_value("son", "bavardage", bavardage)
	c.set_value("jeu", "vibrations", vibrations)
	c.set_value("image", "troupes", Monde.troupes)
	c.save("user://reglages.cfg")
