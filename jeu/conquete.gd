class_name Conquete
extends RefCounted
## Progression dans le système solaire : chaque monde conquis donne un avantage qui sert sur les suivants.

const FICHIER := "user://espace.cfg"

const PAR_MONDE := [0, 20, 30, 45]  # matière noire selon les étoiles obtenues, une seule fois
const PAR_ETOILE := 5  # par étoile neuve de la campagne, après le décollage
const COURSES := [160, 220, 280]  # petite, moyenne, grande galaxie
const PRIX_COURSE := 60  # rapporté par une course gagnée
const MONDES_COURSE := 4  # mondes à conquérir avant de viser la galaxie

static var ouverte := false  # seulement une fois la campagne terminée
static var conquis: Array = []
static var etoiles := {}  # par monde, la meilleure victoire
static var matiere := 0  # carburant des fusées : ne se dépense que dans les menus
static var vol := {}  # le voyage en cours, tant qu'il n'est ni gagné ni perdu : {"id", "cout"}
static var vues: Array = []  # surprises déjà montrées : "solaire", "annonce" (la galaxie), "galaxie"
static var course := 0  # ce qu'a coûté la course galactique en cours

static func charger() -> void:
	var c := ConfigFile.new()
	ouverte = Campagne.terminee()
	conquis = []
	etoiles = {}
	matiere = 0
	vol = {}
	course = 0
	vues = []
	if c.load(FICHIER) == OK:
		conquis = c.get_value("espace", "conquis", [])
		matiere = c.get_value("espace", "matiere", PAR_MONDE[2] * conquis.size())  # conquêtes d'avant la 0.25
		etoiles = c.get_value("espace", "etoiles", {})
		for id in conquis:
			if not etoiles.has(id):
				etoiles[id] = 2
		vol = c.get_value("espace", "vol", {})
		course = c.get_value("espace", "course", 0)
		# Progression d'avant la 0.29 : ce qui était déjà connu ne se révèle pas une seconde fois
		vues = c.get_value("espace", "vues", ["solaire", "annonce", "galaxie"] if conquis.size() >= MONDES_COURSE else ["solaire"] if not conquis.is_empty() else [])

static func _enregistrer() -> void:
	var c := ConfigFile.new()
	c.set_value("espace", "conquis", conquis)
	c.set_value("espace", "etoiles", etoiles)
	c.set_value("espace", "matiere", matiere)
	c.set_value("espace", "vol", vol)
	c.set_value("espace", "course", course)
	c.set_value("espace", "vues", vues)
	c.save(FICHIER)

static func crediter(nb: int) -> int:
	charger()
	matiere += nb
	_enregistrer()
	return nb

# ---------------------------------------------------------------- voyages

static func cout(id: String) -> int:
	return 0 if id in conquis else int(fiche(id)["cout"])

static func partir(id: String) -> bool:
	## Fait le plein. Un voyage laissé en plan est d'abord remboursé.
	rembourser()
	if matiere < cout(id):
		return false
	matiere -= cout(id)
	vol = {"id": id, "cout": cout(id)}
	_enregistrer()
	return true

static func rembourser() -> int:
	## Défaite ou abandon : le carburant revient. Ce qui a été extrait là-bas, non.
	charger()
	var n: int = vol.get("cout", 0)
	if not vol.is_empty():
		matiere += n
		vol = {}
		_enregistrer()
	return n

static func gagner(id: String, nb := 1, extraite := 0) -> Dictionary:
	## Rend le détail des gains : {"etoiles", "extraite"}.
	charger()
	if not id in conquis:
		conquis.append(id)
	var gain: int = maxi(0, PAR_MONDE[nb] - PAR_MONDE[etoiles.get(id, 0)])
	etoiles[id] = maxi(nb, etoiles.get(id, 0))
	matiere += gain + extraite
	vol = {}
	_enregistrer()
	return {"etoiles": gain, "extraite": extraite}

static func but(m: Dictionary, k: int) -> String:
	return ["Conquérir ce monde", "En moins de %d min" % (int(m["temps_or"]) / 60), m["defi"]["texte"]][k]

static func suivant() -> int:
	## Le monde conseillé : le premier de la liste qu'il reste à conquérir. -1 quand tout est à nous.
	for i in Donnees.planetes.size():
		if not Donnees.planetes[i]["id"] in conquis:
			return i
	return -1

static func source() -> Dictionary:
	## Le monde déjà conquis qui a le plus de matière noire à redonner : {"monde", "etoiles", "gisement"}.
	var mieux := {}
	for id in conquis:
		var e: int = PAR_MONDE[3] - PAR_MONDE[etoiles.get(id, 1)]
		var g: int = fiche(id)["matiere"]
		if mieux.is_empty() or e + g > mieux["etoiles"] + mieux["gisement"]:
			mieux = {"monde": fiche(id)["nom"], "etoiles": e, "gisement": g}
	return mieux

static func conseil(manque: int) -> String:
	var s := source()
	if s.is_empty():
		return "Il manque %d de matière noire." % manque
	return "Il manque %d de matière noire. Retourne sur %s, le voyage est gratuit : jusqu'à +%d." % [manque, s["monde"], s["etoiles"] + s["gisement"]]

# ---------------------------------------------------------------- galaxie

static func galaxie_ouverte() -> bool:
	return ouverte and conquis.size() >= MONDES_COURSE

static func a_annoncer() -> bool:
	return galaxie_ouverte() and not "annonce" in vues

static func voir(quoi: String) -> void:
	if not quoi in vues:
		vues.append(quoi)
		_enregistrer()

static func cout_course(taille: int) -> int:
	return COURSES[taille] / (2 if conquis.size() >= Donnees.planetes.size() else 1)

static func partir_course(taille: int) -> bool:
	rendre_course()
	if not galaxie_ouverte() or matiere < cout_course(taille):
		return false
	course = cout_course(taille)
	matiere -= course
	_enregistrer()
	return true

static func rendre_course() -> int:
	charger()
	var n := course
	if n > 0:
		matiere += n
		course = 0
		_enregistrer()
	return n

static func gagner_course() -> int:
	charger()
	course = 0
	matiere += PRIX_COURSE
	_enregistrer()
	return PRIX_COURSE

static func verifier() -> void:
	## Au menu : un voyage dont la partie n'existe plus (coupure, fichier perdu) est remboursé.
	charger()
	if not vol.is_empty() and not FileAccess.file_exists("user://partie.sav"):
		rembourser()
	if course > 0 and not Galactique.existe():
		rendre_course()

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
	return [camps, {"taille": m["taille"], "relief": m["relief"], "age": m["age"], "planete": id, "apres": true, "colonie": true, "matiere": m["matiere"], "veilleurs": m["veilleurs"], "regles": [m["effets"]]}]
