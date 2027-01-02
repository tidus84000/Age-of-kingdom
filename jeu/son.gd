class_name Son
extends RefCounted
## Bruitages, répliques et ambiance.

static var _lecteurs: Array = []
static var _voix: AudioStreamPlayer
static var _fond: AudioStreamPlayer
static var _dernier := {}
static var _boucles := {}  # pluie, grillons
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
const COMBAT := ["ecroulement", "galop", "mecha", "moteur", "voix/clameur"]
const MELEE_MAX := 10  # bruits de combat simultanés : au-delà, ce n'est plus qu'un brouhaha
const TRAVAIL := ["bois", "marteau", "pioche", "soin", "pose"]
static var _pile := {}  # pour ne pas répéter la même réplique

static func canal(nom: String) -> String:
	var famille := nom.trim_suffix("_" + nom.get_slice("_", nom.get_slice_count("_") - 1)) if nom.right(1).is_valid_int() else nom
	if nom == "oiseaux" or nom.begins_with("tonnerre"):
		return "Ambiance"
	return "Combat" if nom.begins_with("combat/") or famille in COMBAT else ("Travail" if famille in TRAVAIL else "Alertes")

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

	# Les combats à gauche ou à droite de l'écran s'entendent du bon côté
	for x in [["CombatG", -0.55], ["CombatD", 0.55]]:
		if AudioServer.get_bus_index(x[0]) < 0:
			var i := AudioServer.bus_count
			AudioServer.add_bus(i)
			AudioServer.set_bus_name(i, x[0])
			AudioServer.set_bus_send(i, "Combat")
			var p := AudioEffectPanner.new()
			p.pan = x[1]
			AudioServer.add_bus_effect(i, p)

static func vibrer(ms: int) -> void:
	if vibrations:
		Input.vibrate_handheld(ms)

static func installer(n: Node) -> void:
	appliquer()
	_lecteurs.clear()
	for i in 24:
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
	for x in ["pluie", "grillons"]:
		_boucles[x] = AudioStreamPlayer.new()
		_boucles[x].bus = "Ambiance"
		_boucles[x].volume_db = -60
		n.add_child(_boucles[x])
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
		for l in _boucles.values():
			l.stop()
			l.volume_db = -60

static func doser_ciel(pluie: float, nuit: float, dt: float) -> void:
	## Pluie et grillons montent et descendent avec le temps qu'il fait ; les oiseaux se taisent la nuit.
	for x in [["pluie", pluie], ["grillons", nuit * (1.0 - pluie)]]:
		var l: AudioStreamPlayer = _boucles.get(x[0])
		if l == null or not is_instance_valid(l):
			continue
		var but: float = -60.0 if x[1] < 0.02 else linear_to_db(x[1]) - (7.0 if x[0] == "pluie" else 16.0)
		l.volume_db = move_toward(l.volume_db, but, dt * 14.0)
		if but > -60.0 and not l.playing:
			var s: AudioStreamOggVorbis = load("res://assets/sons/%s.ogg" % x[0])
			s.loop = true
			l.stream = s
			l.play()
		elif l.playing and l.volume_db <= -59.0:
			l.stop()
	_fond.volume_db = move_toward(_fond.volume_db, -14.0 - 16.0 * maxf(nuit, pluie), dt * 6.0)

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

static var _armes := {}
# Les espèces proches partagent la même voix
const VOIX := {"rhinolaineux": "bison", "aurochs": "bison", "megaceros": "cerf", "renne": "cerf", "chamois": "biche", "cygne": "oie", "raton": "castor", "ours_cavernes": "ours_brun", "veilleur": "ours_brun"}
static var _variante := {}

static func arme(type: String, age: int) -> String:
	## Le bruit propre à cette unité ou à ce bâtiment, à cette époque.
	age = mini(age, 9)
	type = {"titan": "monte", "vaisseau": "bombardier", "helico": "chasseur", "drone": "chasseur", "dome": "tour", "hospitalier": "droujinnik", "plaines": "trappeur", "orgue": "siege", "terrecuite": "samourai", "chakram": "samourai", "ninja": "samourai", "rhinolaineux": "mammouth", "aurochs": "bison", "ours_cavernes": "ours_brun", "goupil": "loup", "veilleur": "belier", "foreur": "belier", "bouclier": "melee", "glacier": "monte", "araignee": "tir", "sauteur": "melee", "mirage": "tir"}.get(type, type)
	var cle := "%s_%d" % [type, age]
	if not _armes.has(cle):
		_armes[cle] = ""
		for a in range(age, -1, -1) + range(age + 1, 10):
			if ResourceLoader.exists("res://assets/sons/combat/%s_%d_0.ogg" % [type, a]):
				_armes[cle] = "%s_%d" % [type, a]
				break
	return _armes[cle]

static func frapper(nom: String, volume: float, cote: float, ecart := 100) -> void:
	## Bruit de combat. cote : -1 à gauche de l'écran, 1 à droite.
	var t := Time.get_ticks_msec()
	if nom == "" or not actif or t - _dernier.get(nom, -10000) < ecart:
		return
	var libre: AudioStreamPlayer = null
	var n := 0
	for l in _lecteurs:
		if not l.playing:
			libre = l
		elif l.bus.begins_with("Combat"):
			n += 1
	if libre == null or n >= MELEE_MAX:
		return
	_dernier[nom] = t
	_variante[nom] = (_variante.get(nom, randi() % 3) + 1 + randi() % 2) % 3  # jamais deux fois la même de suite
	libre.stream = load("res://assets/sons/combat/%s_%d.ogg" % [nom, _variante[nom]])
	libre.bus = "CombatG" if cote < -0.33 else ("CombatD" if cote > 0.33 else "Combat")
	libre.volume_db = volume - 0.6 * n  # plus il y a de bruit, moins chacun ressort
	libre.pitch_scale = randf_range(0.94, 1.07)
	libre.play()

static func varier(nom: String, volume := 0.0, ecart := 90) -> void:
	## Sons qui existent en trois variantes.
	var t := Time.get_ticks_msec()
	if t - _dernier.get(nom, -10000) < ecart:
		return
	_dernier[nom] = t
	jouer("%s_%d" % [nom, randi() % 3], volume, 0)

const NOMBRES := {"choisi": 5, "ordre": 5, "nourriture": 2, "bois": 2, "pierre": 2, "metal": 2, "or": 2, "energie": 2, "batir": 3, "fini": 3, "agace": 5}

# Chaque peuple parle sa langue ; l'Europe garde les voix françaises.
static var peuple := "europe"
static var langues := true
static var sous_titre := ""
static var sous_titre_t := -10000
static var _textes := {}

static func _dire_etranger(voix: String, theme: String, ecart: int) -> bool:
	if not langues or peuple == "europe":
		return false
	if _textes.is_empty():
		_textes = Donnees._lire("voix")
	if not _textes.has(peuple):
		return false
	if not _textes[peuple].has(theme):
		theme = "travail"
	var i := _dire("peuples/%s_%s_%s" % [peuple, voix, theme], _textes[peuple][theme].size(), ecart)
	if i >= 0:
		sous_titre = _textes[peuple][theme][i][1]
		sous_titre_t = Time.get_ticks_msec()
	return true

static func cor(civ: String) -> void:
	## Le cor de guerre de ce peuple.
	jouer("cor_" + civ if civ != "europe" else "cor_attaque", 0.0, 3000)

static func theme(civ: String, age: int, temps: float) -> String:
	## Le thème du peuple et le morceau de l'époque se relaient, deux minutes chacun.
	var epoque := "age_%d" % mini(age, 9)
	return epoque if civ == "europe" or int(temps / 120.0) % 2 == 1 else "%s_%d" % [civ, 0 if age < 5 else 1]

static func villageois(qui: int, theme: String, ecart := 2500) -> void:
	if _dire_etranger("h" if qui % 2 == 0 else "f", theme, ecart):
		return
	_dire("%s_%s" % ["h" if qui % 2 == 0 else "f", theme], NOMBRES[theme], ecart)

static func voix_de(ligne: String, age: int) -> String:
	if ligne in ["villageois", "peche", "rover", "charrette", "marchand"]:
		return ""  # des ouvriers : ils parlent comme les villageois
	return "blinde" if ligne == "monte" and age >= 6 else {"foreur": "siege", "bouclier": "melee", "glacier": "blinde", "araignee": "tir", "sauteur": "melee", "mirage": "soin", "tisseur": "soin", "passeur": "soin", "titan": "blinde", "vaisseau": "siege", "heros": "tir", "belier": "siege", "navire": "tir", "bombarde": "siege", "transport": "tir", "ballon": "tir", "cargo": "tir", "chasseur": "tir", "bombardier": "siege", "helico": "tir", "drone": "tir", "robot": "soin", "pretre": "soin",
		"paladin": "monte" if age < 6 else "blinde", "trappeur": "tir", "droujinnik": "melee", "repetition": "tir", "elephant": "monte" if age < 6 else "blinde", "samourai": "melee", "hospitalier": "melee", "plaines": "monte" if age < 6 else "blinde", "orgue": "siege", "terrecuite": "melee", "chakram": "tir", "ninja": "melee", "tortue": "siege", "aigle": "tir", "ours": "monte", "dragon": "monte", "tigre": "monte", "renard": "melee"}.get(ligne, ligne)

static func guerrier(ligne: String, age: int, attaque: bool) -> void:
	if ligne in ["peche", "rover", "charrette", "marchand"]:
		villageois(randi(), "ordre")
		return
	if _dire_etranger("s", "attaque" if attaque else "pret", 1500):
		return
	var l := voix_de(ligne, age)
	_dire("%s_%s" % [l, "attaque" if attaque else "choisi"], 3 if attaque else 2, 1500)

static func _dire(nom: String, nombre: int, ecart: int) -> int:
	## Renvoie le numéro de la réplique, ou -1 si l'on se tait.
	var t := Time.get_ticks_msec()
	if not actif or volumes["Voix"] == 0 or _voix.playing or t - _dernier.get("voix", -10000) < ecart * [4, 1, 0][bavardage]:
		return -1
	_dernier["voix"] = t
	if _pile.get(nom, []).is_empty():
		_pile[nom] = range(nombre)
		_pile[nom].shuffle()
	var i: int = _pile[nom].pop_back()
	_voix.stream = load("res://assets/sons/voix/%s_%d.ogg" % [nom, i])
	_voix.volume_db = -1
	_voix.play()
	return i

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

static func lecon(cle: String) -> void:
	## Ama lit la leçon ; muette si les voix sont coupées.
	if actif and volumes["Voix"] > 0:
		_voix.stream = load("res://assets/sons/voix/lecon_%s.ogg" % cle)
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
		langues = c.get_value("son", "langues", true)
		vibrations = c.get_value("jeu", "vibrations", true)
		Monde.troupes = c.get_value("image", "troupes", true)
		Meteo.active = c.get_value("image", "meteo", true)
		Monde.reperes = clampi(c.get_value("image", "reperes", 2), 0, 2)
	appliquer()

static func enregistrer_reglages() -> void:
	var c := ConfigFile.new()
	for b in volumes:
		c.set_value("volumes", b, volumes[b])
	c.set_value("son", "actif", actif)
	c.set_value("son", "effacer_musique", effacer_musique)
	c.set_value("son", "tambours", tambours)
	c.set_value("son", "bavardage", bavardage)
	c.set_value("son", "langues", langues)
	c.set_value("jeu", "vibrations", vibrations)
	c.set_value("image", "troupes", Monde.troupes)
	c.set_value("image", "meteo", Meteo.active)
	c.set_value("image", "reperes", Monde.reperes)
	c.save("user://reglages.cfg")
