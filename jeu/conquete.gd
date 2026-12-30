class_name Conquete
extends RefCounted
## Progression dans le système solaire : chaque monde conquis donne un avantage qui sert sur les suivants.

const FICHIER := "user://espace.cfg"

static var ouverte := false  # seulement une fois la campagne terminée
static var conquis: Array = []

static func charger() -> void:
	var c := ConfigFile.new()
	ouverte = Campagne.terminee()
	conquis = []
	if c.load(FICHIER) == OK:
		conquis = c.get_value("espace", "conquis", [])

static func _enregistrer() -> void:
	var c := ConfigFile.new()
	c.set_value("espace", "conquis", conquis)
	c.save(FICHIER)

static func gagner(id: String) -> void:
	charger()
	if not id in conquis:
		conquis.append(id)
	_enregistrer()

static func fiche(id: String) -> Dictionary:
	for m in Donnees.planetes:
		if m["id"] == id:
			return m
	return {}

static func accessible(i: int) -> bool:
	## Toujours deux mondes de choix d'avance.
	return ouverte and (Donnees.planetes[i]["id"] in conquis or i <= conquis.size() + 1) and (i < Donnees.planetes.size() - 1 or conquis.size() >= Donnees.planetes.size() - 2)

static func avantages() -> Array:
	return conquis.map(func(id): return fiche(id)["bonus"])

static func partie(id: String, civ: String) -> Array:
	## [camps, options] pour attaquer ce monde.
	var m := fiche(id)
	var camps := [{"civ": civ, "niveau": 0, "equipe": 0, "acquis": avantages()}]
	var autres: Array = Donnees.civilisations.keys().filter(func(x): return x != civ)
	autres.shuffle()
	for i in m["nombre"]:
		camps.append({"civ": autres[i % autres.size()], "niveau": m["niveau"], "style": Menu.caractere(0), "equipe": 1})
	return [camps, {"taille": m["taille"], "relief": m["relief"], "age": m["age"], "planete": id, "apres": true, "colonie": true, "regles": [m["effets"]]}]
