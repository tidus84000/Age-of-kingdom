class_name Campagne
extends RefCounted
## Progression du joueur dans la campagne : étoiles gagnées, peuple et difficulté.

const FICHIER := "user://campagne.cfg"

static var etoiles: Array = []
static var civ := "europe"
static var forme := false  # didacticiel terminé ou écarté
static var difficulte := 1  # 0 : tranquille, 1 : normale, 2 : ardue

static func charger() -> void:
	var c := ConfigFile.new()
	etoiles = []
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
		forme = c.get_value("campagne", "didacticiel", etoiles.any(func(x): return x > 0))
		civ = c.get_value("campagne", "civ", civ)
		difficulte = c.get_value("campagne", "difficulte", difficulte)
	if not Donnees.civilisations.has(civ):
		civ = "europe"

static func enregistrer() -> void:
	var c := ConfigFile.new()
	var d := {}
	for i in etoiles.size():
		if etoiles[i] > 0:
			d[Donnees.campagne["missions"][i]["cle"]] = etoiles[i]
	c.set_value("campagne", "gagnees", d)
	c.set_value("campagne", "didacticiel", forme)
	c.set_value("campagne", "civ", civ)
	c.set_value("campagne", "difficulte", difficulte)
	c.save(FICHIER)

static func gagner(id: int, nb: int) -> void:
	if etoiles.is_empty():
		charger()
	etoiles[id] = maxi(etoiles[id], nb)
	enregistrer()

static func ouverte(id: int) -> bool:
	## Une mission gagnée ouvre la suivante, et laisse ouvertes celles d'avant.
	return id == 0 or etoiles.slice(id - 1).any(func(x): return x > 0)

static func terminee() -> bool:
	## Toutes les missions gagnées : le système solaire et la galaxie s'ouvrent.
	if etoiles.is_empty():
		charger()
	return etoiles.all(func(x): return x > 0)

static func didacticiel_fini() -> void:
	forme = true
	enregistrer()

static func prochaine() -> int:
	for i in etoiles.size():
		if etoiles[i] == 0:
			return i
	return 0
