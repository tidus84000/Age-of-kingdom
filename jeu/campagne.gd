class_name Campagne
extends RefCounted
## Progression du joueur dans la campagne : étoiles gagnées, peuple et difficulté de chaque mission.

const FICHIER := "user://campagne.cfg"

static var etoiles: Array = []
static var civ := "europe"  # le dernier peuple choisi : celui proposé pour une mission jamais jouée
static var forme := false  # didacticiel terminé ou écarté
# Les vingt missions d'avant la 0.14 : qui les a toutes gagnées garde l'espace ouvert
const AVANT_14 := ["premier_feu", "grande_chasse", "nuit_cendre", "gens_du_lac", "caravane", "route_or", "siege", "convertis", "carte_perdue", "archipel",
	"vapeur", "lumieres", "ailes", "ligne", "zone", "atome", "silence", "champion", "rebours", "etoiles"]

static var univers := false
const DIFFICULTES := ["tranquille", "normale", "ardue"]
static var choix := {}  # clé de mission -> [peuple, difficulté], gardé d'une partie à l'autre

static func charger() -> void:
	var c := ConfigFile.new()
	etoiles = []
	univers = false
	choix = {}
	for i in Donnees.campagne["missions"].size():
		etoiles.append(0)
	if c.load(FICHIER) == OK:
		# Avant la 0.9, une simple liste de dix missions ; depuis, les étoiles suivent la clé
		var l: Array = c.get_value("campagne", "etoiles", [])
		for i in mini(l.size(), Mission.ANCIENNES.size()):
			etoiles[Mission.rang(Mission.ANCIENNES[i])] = l[i]
		var d: Dictionary = c.get_value("campagne", "gagnees", {})
		for k in d:
			etoiles[Mission.rang(k)] = d[k]
		univers = c.get_value("campagne", "univers", AVANT_14.all(func(k): return d.has(k)))
		forme = c.get_value("campagne", "didacticiel", etoiles.any(func(x): return x > 0))
		civ = c.get_value("campagne", "civ", civ)
		# Avant la 0.32, une seule difficulté pour toute la campagne : chaque mission repart de « normale »
		choix = c.get_value("campagne", "choix", {})
	if not Donnees.civilisations.has(civ):
		civ = "europe"

static func enregistrer() -> void:
	var c := ConfigFile.new()
	var d := {}
	for i in etoiles.size():
		if etoiles[i] > 0:
			d[Donnees.campagne["missions"][i]["cle"]] = etoiles[i]
	univers = terminee()
	c.set_value("campagne", "gagnees", d)
	c.set_value("campagne", "univers", univers)
	c.set_value("campagne", "didacticiel", forme)
	c.set_value("campagne", "civ", civ)
	c.set_value("campagne", "choix", choix)
	c.save(FICHIER)

static func peuple_de(id: int) -> String:
	var c: String = choix.get(Donnees.campagne["missions"][id]["cle"], [civ])[0]
	return c if Donnees.civilisations.has(c) else civ

static func difficulte_de(id: int) -> int:
	return clampi(choix.get(Donnees.campagne["missions"][id]["cle"], ["", 1])[1], 0, 2)

static func choisir(id: int, peuple: String, difficulte: int) -> void:
	## Retenu pour cette mission seulement ; le peuple est aussi proposé aux missions jamais jouées.
	if etoiles.is_empty():
		charger()
	civ = peuple
	choix[Donnees.campagne["missions"][id]["cle"]] = [peuple, difficulte]
	enregistrer()

static func gagner(id: int, nb: int) -> int:
	## Rend la matière noire gagnée : chaque étoile neuve en rapporte, une fois la fusée partie.
	if etoiles.is_empty():
		charger()
	var mieux := maxi(0, nb - int(etoiles[id]))
	var apres := terminee()  # la fusée doit avoir décollé avant cette victoire
	etoiles[id] = maxi(etoiles[id], nb)
	enregistrer()
	return Conquete.crediter(mieux * Conquete.PAR_ETOILE) if apres and mieux > 0 else 0

static func ouverte(id: int) -> bool:
	## Une mission gagnée ouvre la suivante, et laisse ouvertes celles d'avant.
	return id == 0 or etoiles.slice(id - 1).any(func(x): return x > 0)

static func terminee() -> bool:
	## La fusée de la dernière mission a décollé : les âges suivants, le système solaire et la galaxie s'ouvrent.
	if etoiles.is_empty():
		charger()
	return univers or (not etoiles.is_empty() and etoiles[-1] > 0)

static func dernier_age() -> int:
	## L'âge le plus avancé que l'on puisse choisir dans les parties libres.
	return Simulation.DERNIER if terminee() else Simulation.FUSEE

static func didacticiel_fini() -> void:
	forme = true
	enregistrer()

static func prochaine() -> int:
	for i in etoiles.size():
		if etoiles[i] == 0:
			return i
	return 0
