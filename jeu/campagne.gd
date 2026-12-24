class_name Campagne
extends RefCounted
## Progression du joueur dans la campagne : étoiles gagnées, peuple et difficulté.

const FICHIER := "user://campagne.cfg"

static var etoiles: Array = []
static var civ := "europe"
static var difficulte := 1  # 0 : tranquille, 1 : normale, 2 : ardue

static func charger() -> void:
	var c := ConfigFile.new()
	etoiles = []
	for i in Donnees.campagne["missions"].size():
		etoiles.append(0)
	if c.load(FICHIER) == OK:
		var l: Array = c.get_value("campagne", "etoiles", [])
		for i in mini(l.size(), etoiles.size()):
			etoiles[i] = l[i]
		civ = c.get_value("campagne", "civ", civ)
		difficulte = c.get_value("campagne", "difficulte", difficulte)
	if not Donnees.civilisations.has(civ):
		civ = "europe"

static func enregistrer() -> void:
	var c := ConfigFile.new()
	c.set_value("campagne", "etoiles", etoiles)
	c.set_value("campagne", "civ", civ)
	c.set_value("campagne", "difficulte", difficulte)
	c.save(FICHIER)

static func gagner(id: int, nb: int) -> void:
	if etoiles.is_empty():
		charger()
	etoiles[id] = maxi(etoiles[id], nb)
	enregistrer()

static func ouverte(id: int) -> bool:
	return id == 0 or etoiles[id - 1] > 0

static func prochaine() -> int:
	for i in etoiles.size():
		if etoiles[i] == 0:
			return i
	return 0
