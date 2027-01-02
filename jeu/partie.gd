class_name Partie
extends Node
## Une partie en cours : fait avancer la simulation et traduit les gestes en commandes.

signal quitter
signal mission_suivante(id: int)
signal rejouer_mission(id: int)
signal vers_espace
signal epilogue(etoiles: int)
signal remonter(victoire: bool)
var _coince_t := 0  # pas plus d'un avertissement toutes les 45 secondes
signal ordre_donne(c: Dictionary)

const DT := 1.0 / Simulation.TOURS_PAR_S
const ZOOM_MIN := 0.42
const ZOOM_MAX := 2.2
const SEUIL := 16.0  # au-delà, le doigt glisse au lieu de toucher

var sim: Simulation
var etat_vue := {}
var moi := 0
var monde := Monde.new()
var hud := Hud.new()
var reseau: Reseau  # nul hors d'une partie entre amis
var identifiant := 0  # de la partie en réseau
var depuis_galaxie := false  # bataille d'une course galactique
var pause := false
var vitesse := 1
var zoom := 1.15
var centre := Vector2.ZERO  # point du monde au milieu de l'écran
var elan := Vector2.ZERO
var finie := false
var _spectateur := false

var _reste := 0.0
var _doigts := {}
var _depart := Vector2.ZERO
var _temps_appui := 0.0
var tracer_mur := false
var tracer_type := "mur"  # mur, piege ou obstacle
var tracer_pont := false  # le même geste, d'une rive à l'autre
var levis := false
var pont := {}  # ce que donnerait le tracé, voir Ponts.travee
var _mode := ""  # "", glisse, lasso, fantome, pince
var _dernier_tap := {"t": -1.0, "id": 0}
var _alerte := -1000
var _fauve := -1000
var _temps_sauve := 0.0
var _prise := Vector2.ZERO
var _agacement := 0
var _dernier_cor := -20000

func _ready() -> void:
	Style.peuple = sim.joueurs[moi]["civ"]
	Son.peuple = Style.peuple
	monde.sim = sim
	monde.moi = moi
	add_child(monde)
	var f: Entite = null
	for b in sim.batiments[moi]:
		if f == null or b.type == "foyer":
			f = b
	if f == null and not sim.unites[moi].is_empty():
		f = sim.unites[moi][0]
	if f:
		centre = Monde.vers_ecran(f.x, f.y)
	if etat_vue.has("explore"):
		monde.explore = etat_vue["explore"]
		monde.vus = etat_vue["vus"]
		centre = etat_vue["centre"]
		zoom = etat_vue["zoom"]
		if sim.oublie and reseau == null:
			# Partie d'avant la 0.33 : le joueur garde ce qu'il a exploré, les autres ce qu'ils savaient
			sim.oublie = false
			for j in sim.joueurs.size():
				if j != moi:
					sim.reveler(j)
			for i in mini(monde.explore.size(), sim.n * sim.n):
				if monde.explore[i] == 0:
					sim.connu[i] &= ~(1 << moi)
				else:
					sim.connu[i] |= 1 << moi
	monde._ready_brouillard()
	var c := CanvasLayer.new()
	add_child(c)
	hud.partie = self
	c.add_child(hud)
	_cadrer()
	if Hud.recits and sim.tour == 0 and reseau == null and (sim.mission.get("id", -1) >= 0 or (sim.planete != "" and not depuis_galaxie)):
		hud.carnet.call_deferred()

func ordre(c: Dictionary) -> void:
	if reseau:
		reseau.ordre(c)
		return
	c["j"] = moi
	sim.commander(c)
	ordre_donne.emit(c)

func taille_ecran() -> Vector2:
	return get_viewport().get_visible_rect().size

func _process(dt: float) -> void:
	if reseau:
		_jouer_reseau(dt)
	elif not pause and not finie:
		_reste = minf(_reste + dt * vitesse, DT * 6)
		while _reste >= DT:
			_reste -= DT
			sim.avancer()
			_apres_tour()
			if finie:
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
				Son.vibrer(25)
			monde.lasso = Rect2(vers_monde(_depart), Vector2(1, 1))
	var age: int = sim.joueurs[moi]["age"]
	Son.musique("" if finie else Son.theme(sim.joueurs[moi]["civ"], age, sim.tour * DT))
	Son.doser(dt, (0 if age < 4 else (1 if age < 7 else 2)) if sim.tour - monde.dernier_choc < 70 and not finie else -1)
	if _doigts.is_empty() and elan.length() > 8:
		centre -= elan * dt / zoom
		elan *= pow(0.02, dt)
	_cadrer()

func _apres_tour() -> void:
	_evenements()
	monde.maj_brouillard()
	if sim.gagnant != -2 and not finie:
		_terminer()

func _jouer_reseau(dt: float) -> void:
	## L'hôte bat la mesure ; les autres jouent les tours reçus, un peu plus vite s'ils ont du retard.
	if reseau.nouvel_etat:
		sim = reseau.nouvel_etat
		reseau.nouvel_etat = null
		monde.remplacer(sim)
		selectionner([])
	if reseau.hote and not reseau.a_accueillir.is_empty():
		reseau.accueillir(sim)
	hud.suivre_reseau()
	_temps_sauve += dt
	if _temps_sauve > 45:
		sauvegarder()
	# En pause, un invité finit de jouer les tours déjà reçus : tout le monde s'arrête au même
	if not reseau.on_joue() and (reseau.hote or reseau.tours.is_empty()):
		monde.melange = 1.0
		return
	var retard := reseau.tours.size()
	_reste = minf(_reste + dt * (1.0 if reseau.hote or retard < 4 else 1.0 + 0.15 * retard), DT * 8)
	while _reste >= DT and sim.gagnant == -2:
		var l: Array
		if reseau.hote:
			l = reseau.composer_tour(sim.tour + 1)
		elif reseau.tours.is_empty():
			_reste = DT * 0.99
			break
		else:
			l = reseau.tours.pop_front()[1]
		_reste -= DT
		for c in l:
			sim.commander(c)
		sim.avancer()
		reseau.apres_tour(sim)
		_apres_tour()
		if reseau == null:
			return
		if reseau.hote and not reseau.a_resynchroniser.is_empty():
			reseau.renvoyer_etat(reseau.a_resynchroniser.pop_front(), sim)
	monde.melange = clampf(_reste / DT, 0, 1)

func hote_parti(raison: String) -> void:
	reseau = null
	if not finie:
		hud.sans_hote(raison)

func continuer_seul() -> void:
	## La partie continue ici, des bots remplacent les absents.
	if reseau:
		reseau.fermer()
	reseau = null
	pause = false
	hud.message("Des bots prennent la relève", Style.OCRE)
	for k in sim.joueurs.size():
		if k != moi and sim.joueurs[k]["niveau"] == 0:
			sim.commander({"j": k, "t": "relais", "niveau": 3})

func _cadrer() -> void:
	centre = centre.clamp(Vector2(-sim.n * 46, 40), Vector2(sim.n * 46, sim.n * 47))
	monde.scale = Vector2(zoom, zoom)
	monde.position = taille_ecran() / 2 - centre * zoom
	monde.ecran = Rect2(centre - taille_ecran() / 2 / zoom, taille_ecran() / zoom)

func vers_monde(p: Vector2) -> Vector2:
	return (p - monde.position) / zoom

var _chefs := {}  # par rival : ce qu'il a déjà dit, et quand
var _parole := -900  # tour de la dernière réplique d'un dirigeant

func _declamer(j: int, cle: String, repos := 1800, urgent := false) -> void:
	## Un dirigeant adverse réagit. Rarement, et jamais en campagne : l'histoire a ses propres voix.
	if j < 0 or j == moi or not sim.ennemis(moi, j) or sim.joueurs[j]["niveau"] == 0 or not sim.mission.is_empty() or not Partie.dirigeants:
		return
	if not _chefs.has(j):
		_chefs[j] = {}
	if (_chefs[j].has(cle) and sim.tour - _chefs[j][cle] < repos) or (sim.tour - _parole < 150 and not urgent):
		return
	_chefs[j][cle] = sim.tour
	_parole = sim.tour
	hud.chef(sim.joueurs[j]["civ"], Donnees.civilisations[sim.joueurs[j]["civ"]]["chef"]["repliques"][cle].pick_random())

func _ecouter(ev: Dictionary) -> void:
	match ev["t"]:
		"tir", "coup":
			if ev["cj"] == moi and ev["j"] >= 0 and sim.ents.has(ev["de"]) and sim.ents[ev["de"]].genre == Entite.UNITE:
				var v: Entite = sim.ents.get(ev["vers"])
				if v and v.genre == Entite.BATIMENT:
					_declamer(ev["j"], "attaque", 3600)
		"ruine":
			if ev["taille"] >= 3:
				if ev["j"] == moi:
					_declamer(ev.get("par", -1), "prend", 2400)
				elif ev.get("par", -1) == moi:
					_declamer(ev["j"], "perd", 2400)
		"elimine":
			_declamer(ev["j"], "vaincu", 100000, true)

static var dirigeants := true

func _saluer() -> void:
	## Les présentations, une par rival, au tout début ; puis le respect, quand on leur tient tête.
	if sim.tour % 50 != 0 or not sim.mission.is_empty():
		return
	for j in sim.joueurs.size():
		if sim.tour >= 80 and sim.tour < 1200:
			_declamer(j, "salut", 1000000)
		if sim.joueurs[moi]["bilan"]["tues"] >= 25 and sim.tour - _chefs.get(j, {}).get("attaque", 1 << 30) > 300:
			_declamer(j, "respect", 1000000)

func _evenements() -> void:
	_saluer()
	for ev in sim.evenements:
		monde.evenement(ev)
		_ecouter(ev)
		match ev["t"]:
			"tir", "coup":
				if ev["cj"] == moi and ev["j"] < 0 and sim.tour - _fauve > 300 and sim.ents.has(ev["de"]) and sim.ents.has(ev["vers"]) and sim.ents[ev["vers"]].type == "villageois" \
						and sim.ents[ev["de"]].type in Faune.DANGEREUX:
					_fauve = sim.tour
					hud.message("%s : un villageois isolé est attaqué !" % sim.stats[moi][sim.ents[ev["de"]].type]["nom"], Style.ROUGE)
					hud.alerte = Vector2(ev["x2"], ev["y2"])
					hud.alerte_t = 6.0
					Son.vibrer(80)
				if ev["cj"] == moi and ev["j"] >= 0 and sim.tour - _alerte > 250:
					_alerte = sim.tour
					hud.message("On nous attaque ! (%s)" % nom(ev["j"]), Style.ROUGE)
					hud.alerte = Vector2(ev["x2"], ev["y2"])
					hud.alerte_t = 6.0
					Son.jouer("cor_alerte", 0, 8000)
					Son.vibrer(120)
				elif ev["cj"] == moi and ev["j"] >= 0:
					_alerte = maxi(_alerte, sim.tour - 180)
			"pont":
				if ev["j"] == moi:
					Son.jouer("fini", -4)
					hud.message("Le pont est prêt", Style.VERT)
					monde.eclats(Monde.vers_ecran(ev["x"], ev["y"]), 14, Color("f2c14e"))
					hud.rafraichir()
			"piege":
				if monde.voit(ev["x"], ev["y"]):
					monde.vus[ev["id"]] = true
					monde.eclats(Monde.vers_ecran(ev["x"], ev["y"]), 22 if ev["v"] == "mine" else 10, Color("ffb04a") if ev["v"] == "mine" else Color("8a6a45"))
					Son.jouer("mine" if ev["v"] == "mine" else "bois_1", -3)
				if ev["cj"] == moi:
					hud.message("Un des tiens a sauté sur une mine !" if ev["v"] == "mine" else "Un des tiens est tombé dans une fosse !", Style.ROUGE)
				elif ev["j"] == moi:
					hud.message("Un ennemi est pris dans tes pièges", Style.VERT)
			"levis":
				if ev["j"] == moi or monde.voit(ev["x"], ev["y"]):
					Son.jouer("pont_leve" if ev["leve"] else "pont_baisse", -4)
					hud.rafraichir()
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
					if Donnees.ressources["vedette"][ev["age"]] != Donnees.ressources["vedette"][ev["age"] - 1]:
						hud.message("Ressource clé de cet âge : " + Donnees.ressources["noms"][sim.vedette(moi)].to_lower(), Style.OCRE)
					monde.celebrer()
				else:
					hud.message("%s : %s" % [nom(ev["j"]), a], Style.GRIS)
			"stade":
				var st: String = Donnees.colonie[ev["stade"]]["nom"]
				if ev["j"] == moi:
					Son.jouer("age")
					hud.message("Ta colonie grandit : %s ! De nouveaux bâtiments sont ouverts" % st, Style.OCRE)
					monde.celebrer()
				else:
					hud.message("%s : %s" % [nom(ev["j"]), st], Style.GRIS)
			"renfort":
				if ev["j"] == moi:
					var noms: Array = Donnees.ressources["noms"]
					hud.valider_ressource(ev["vers"], ev["de"])
					hud.message("%s%s" % ["Un villageois part chasser" if ev.get("chasse", false) else "Un villageois part pour : " + noms[ev["vers"]].to_lower(), "" if ev["de"] < 0 else " (il quitte : %s)" % noms[ev["de"]].to_lower()])
					if ev.get("loin", false):
						hud.message("C'est loin de tes dépôts : en bâtir un là-bas ferait gagner du temps", Style.OCRE)
					Son.villageois(ev["u"], Donnees.ressources["ordre"][ev["vers"]], 4000)
			"renfort_non":
				if ev["j"] == moi:
					var r: String = Donnees.ressources["noms"][ev["vers"]].to_lower()
					hud.message("Aucun villageois disponible" if ev["plein"] else {
						"complet": "%s : tous les gisements et les mines proches ont déjà leurs ouvriers. Bâtis une mine ou un dépôt ailleurs" % Donnees.ressources["noms"][ev["vers"]],
						"bloque": "%s : il y en a, mais un mur, une forêt ou l'eau barre la route" % Donnees.ressources["noms"][ev["vers"]],
						"aucun": "%s : aucun gisement sûr et connu près de tes dépôts. Envoie quelqu'un explorer, ou bâtis un dépôt ailleurs" % Donnees.ressources["noms"][ev["vers"]]}[ev.get("raison", "aucun")], Style.ROUGE)
			"texte":
				hud.dialogue(ev["qui"], ev["texte"])
			"objectif":
				Son.jouer("fini", -2)
				hud.message("Objectif accompli : " + Mission.fiche(sim)["objectifs"][ev["i"]]["texte"], Style.VERT)
			"bonus":
				if not ev["fin"]:  # à la victoire, c'est l'écran de fin qui le montre
					hud.fete_bonus(Mission.fiche(sim)["bonus"]["texte"])
			"irradie":
				Son.jouer("compte", -4, 700)
				hud.message("Nuage radioactif : %d des tiens sont touchés, sors-les de là !" % ev["n"], Style.ROUGE)
			"bonus_voie":
				hud.message("Bonus en bonne voie : à tenir jusqu'à la fin" if ev["tenu"] else "Bonus en danger : " + Mission.fiche(sim)["bonus"]["texte"].to_lower(), Style.OCRE if ev["tenu"] else Style.ROUGE)
			"vague":
				Son.jouer("cor_alerte", -3, 5000)
				hud.message("Une troupe ennemie se met en marche !", Style.ROUGE)
				hud.alerte = Vector2(ev["x"], ev["y"])
				hud.alerte_t = 8.0
			"elimine":
				hud.message("Peuple vaincu : %s" % nom(ev["j"]), Style.OCRE)
			"fusee":
				Son.cor(sim.joueurs[ev["j"]]["civ"])
				var quoi := "Porte galactique" if ev.get("porte", false) else "Fusée"
				if sim.ennemis(moi, ev["j"]):
					hud.message("%s ennemie prête (%s) : détruis-la avant 90 secondes !" % [quoi, nom(ev["j"])], Style.ROUGE)
				else:
					hud.message("%s prête : protège-la 90 secondes !" % quoi, Style.OCRE)
			"decollage":
				Son.jouer("decollage")
				if sim.apres and not ev["porte"]:
					if ev["j"] == moi:
						hud.message("Ta fusée s'envole ! Cinq nouveaux âges s'ouvrent à ton peuple", Style.OCRE)
					else:
						hud.message("La fusée de %s s'envole : il peut changer d'ère !" % nom(ev["j"]), Style.ROUGE if sim.ennemis(moi, ev["j"]) else Style.OCRE)
			"tech":
				if ev["j"] == moi:
					Son.jouer("fini", -3)
					var a: int = sim.joueurs[moi]["age"]
					hud.message("%s : %s" % [Donnees.nom_tech(ev["tech"], a), Donnees.texte_tech(ev["tech"], a)], Style.OCRE)
			"attente":
				if ev["j"] == moi:
					hud.avis(ev["type"], ev["manque"], "En file d'attente, n° %d" % ev["rang"] if ev["n"] == 1 else "%d en file d'attente" % ev["n"], Style.OCRE)
			"tresor":
				if ev["j"] == moi:
					Son.jouer("tresor", -4)
					hud.message("%s : +%d %s" % ["Ruines fouillées" if ev["ruines"] else "Trésor découvert", ev["n"], Donnees.ressources["noms"][ev["r"]].to_lower()], Style.OCRE)
			"geste":
				if ev["j"] == moi:
					match ev["quoi"]:
						"porte_non": hud.message("Trop près d'un foyer ennemi pour y ouvrir une porte", Style.ROUGE)
						"dome_tombe": hud.message("Un dôme est tombé : il lui faut du calme pour revenir", Style.OCRE)
				elif ev["quoi"] == "tremble" and sim.ennemis(moi, ev["j"]) and monde.voit(ev["x"], ev["y"]):
					hud.message("Le sol tremble : un foreur va sortir !", Style.ROUGE)
					hud.alerte = Vector2(ev["x"], ev["y"])
			"matiere":
				if ev["j"] == moi:
					Son.jouer("tresor", -4)
					hud.message("Gisement vidé. Gagne la partie pour rapporter la matière noire !" if ev["reste"] == 0 else "Gisement vidé. Il en reste un autre sur ce monde.", Color("c9a8ff"))
			"epuise":
				if ev["j"] == moi:
					hud.message({"mine": "Mine épuisée : les mineurs cherchent un autre gisement", "derrick": "Nappe épuisée : derrick démonté", "plateforme": "Nappe épuisée : plateforme démontée"}[ev["type"]], Style.OCRE)
			"prospection":
				if ev["j"] == moi and not ev["neufs"].is_empty():
					hud.message("De nouveaux gisements découverts près de ton foyer !", Style.VERT)
					hud.alerte = Vector2(ev["neufs"][0].x * 1000 + 500, ev["neufs"][0].y * 1000 + 500)
					hud.alerte_t = 8.0
			"converti":
				if ev["j"] == moi:
					hud.message("%s : il est des nôtres !" % sim.stats[moi][ev["type"]]["nom"], Style.VERT)
				elif ev["de"] == moi:
					hud.message("%s : converti par l'ennemi !" % sim.stats[moi][ev["type"]]["nom"], Style.ROUGE)
			"coince":
				if ev["j"] == moi and sim.tour > _coince_t:
					_coince_t = sim.tour + 450
					hud.message("%s bloqué par ton rempart : construis une porte" % ("Un villageois est" if ev["type"] == "villageois" else "Un guerrier est"), Style.OCRE)
					hud.alerte = Vector2(ev["x"], ev["y"])
					hud.alerte_t = 5.0
			"missile":
				Son.jouer("decollage", -9)
				if ev["j"] == moi:
					hud.message("Missile parti : impact dans 10 secondes", Style.OCRE)
				elif sim.ennemis(moi, ev["j"]):
					Son.jouer("cor_alerte", 0, 3000)
					Son.vibrer(250)
					hud.message("Missile ennemi (%s) ! Éloigne tes troupes de la cible" % nom(ev["j"]), Style.ROUGE)
					hud.alerte = Vector2(ev["x"], ev["y"])
					hud.alerte_t = 10.0
			"intercepte":
				hud.message("Missile intercepté par ton dôme !" if ev["cj"] == moi else "Un dôme de %s a arrêté le missile" % nom(ev["cj"]), Style.VERT if ev["cj"] == moi else Style.OCRE)
			"iem":
				if ev["j"] == moi:
					hud.message("Impulsion : %d machine%s paralysée%s" % [ev["ids"].size(), "s" if ev["ids"].size() > 1 else "", "s" if ev["ids"].size() > 1 else ""], Style.VERT)
				elif ev["ids"].any(func(i): return sim.ents.has(i) and sim.ents[i].joueur == moi):
					hud.message("Impulsion ennemie : tes machines sont paralysées !", Style.ROUGE)
			"charge":
				if ev["j"] == moi:
					Son.jouer("fini", -6)
					hud.message("Missile chargé : %d sur %d" % [ev["n"], Simulation.SOUTE_SILO], Style.OCRE)
			"pirate":
				if ev["j"] == moi:
					Son.jouer("fini", -4)
					hud.message(("%s : piraté, mais son pare-feu limite la panne à %d secondes" if ev["parefeu"] else "%s : piratage réussi, %d secondes de panne") % [sim.stats[ev["cj"]][ev["type"]]["nom"], ev["duree"] / 10], Style.OCRE if ev["parefeu"] else Style.VERT)
				elif ev["cj"] == moi:
					Son.jouer("cor_alerte", -3, 3000)
					hud.message(("%s : piraté par %s, ton pare-feu limite la panne à %d secondes" if ev["parefeu"] else "%s : piraté par %s, %d secondes de panne !") % [sim.stats[moi][ev["type"]]["nom"], nom(ev["j"]), ev["duree"] / 10], Style.ROUGE)
			"champion":
				var qui: String = sim.stats[ev["j"]][ev["type"]]["nom"]
				Son.cor(sim.joueurs[moi]["civ"])
				if ev["j"] == moi:
					hud.message("%s rejoint ton armée !" % qui, Style.OCRE)
					monde.eclats(Monde.vers_ecran(ev["x"], ev["y"]) + Vector2(0, -30), 30, Style.OCRE)
				elif sim.ennemis(moi, ev["j"]):
					hud.message("%s a fait venir : %s !" % [nom(ev["j"]), qui], Style.ROUGE)
			"debarque":
				if ev["para"]:
					monde.parachuter(ev["ids"])
				elif Simulation.milieu(sim.ents[ev["id"]].type if sim.ents.has(ev["id"]) else "transport") == 2:
					monde.poser(ev["id"])
				if ev["j"] == moi:
					Son.jouer("pose")
			"sans_rive":
				if ev["j"] == moi:
					hud.message("Impossible de débarquer ici : aucune terre libre à côté", Style.ROUGE)
			"relais":
				hud.message("Un bot joue pour %s" % nom(ev["j"]), Style.GRIS)
			"retour":
				hud.message("Tu as repris ta place" if ev["j"] == moi else "%s est de retour" % nom(ev["j"]), Style.VERT)
	sim.evenements.clear()
	if sim.joueurs[moi]["elimine"] and sim.gagnant == -2:
		if reseau == null:
			sim.gagnant = -1
		elif not _spectateur:
			# En réseau, les autres continuent : on peut regarder la suite
			_spectateur = true
			monde.tout_reveler()
			hud.message("Ton peuple est vaincu. Tu peux regarder la fin.", Style.ROUGE)

func nom(j: int) -> String:
	return Donnees.civilisations[sim.joueurs[j]["civ"]]["nom"]

func victoire() -> bool:
	return sim.gagnant >= 0 and not sim.ennemis(moi, sim.gagnant) or sim.gagnant == moi

var gains := {}  # matière noire : ce que cette partie rapporte ou rend, pour l'écran de fin

func _terminer() -> void:
	finie = true
	monde.tout_reveler()
	if reseau:
		reseau.terminer()
	else:
		DirAccess.remove_absolute("user://partie.sav")
	Son.jouer("victoire" if victoire() else "defaite")
	Son.doser(0.0, -1)
	if victoire() and not sim.mission.is_empty():
		gains = {"campagne": Campagne.gagner(sim.mission["id"], Mission.etoiles(sim))}
	if sim.planete != "" and not depuis_galaxie:
		if victoire():
			var m := Conquete.fiche(sim.planete)
			var reussi := [true, sim.tour <= int(m["temps_or"]) * 10, Matiere.defi(sim, moi, m["defi"])]
			gains = Conquete.gagner(sim.planete, reussi.count(true), sim.joueurs[moi].get("matiere", 0))
			gains["reussi"] = reussi
		else:
			gains = {"rendu": Conquete.rembourser(), "perdu": sim.joueurs[moi].get("matiere", 0)}
	if victoire() and not sim.mission.is_empty() and sim.mission["id"] == Donnees.campagne["missions"].size() - 1:
		# On regarde la fusée monter, puis le film prend le relais
		var e := Mission.etoiles(sim)
		selectionner([])
		for b in sim.batiments[moi]:
			if b.type == "fusee":
				elan = Vector2.ZERO
				var but := Monde.vers_ecran(b.x, b.y) + Vector2(0, -170)
				create_tween().tween_method(func(p: Vector2):
					centre = p
					_cadrer(), centre, but, 0.8).set_trans(Tween.TRANS_SINE)
		get_tree().create_timer(5.0).timeout.connect(func(): if is_inside_tree(): epilogue.emit(e))
		return
	hud.fin(victoire())

func vue() -> Dictionary:
	return {"explore": monde.explore, "vus": monde.vus, "centre": centre, "zoom": zoom, "galaxie": depuis_galaxie}

func sauvegarder() -> void:
	_temps_sauve = 0.0
	if finie:
		return
	if reseau:
		if reseau.en_partie:
			reseau.enregistrer(sim, vue())
		return
	# On écrit à côté puis on remplace : une coupure ne détruit pas la partie
	var f := FileAccess.open("user://partie.tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_var({"sim": sim.sauver(), "vue": vue()})
	f.close()
	DirAccess.rename_absolute("user://partie.tmp", "user://partie.sav")

func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_APPLICATION_PAUSED:
		sauvegarder()
		if reseau:
			reseau.quitter_ecran()
		elif is_inside_tree() and not finie:
			hud.menu_pause(true)
	elif quoi == NOTIFICATION_APPLICATION_RESUMED:
		if reseau:
			reseau.revenir()
	elif quoi == NOTIFICATION_WM_GO_BACK_REQUEST and not finie:
		if tracer_mur:
			finir_mur()
		elif not monde.fantome.is_empty():
			annuler_placement()
		elif not monde.selection.is_empty():
			selectionner([])
		else:
			hud.menu_pause(not pause if reseau == null else reseau.on_joue())
	elif quoi == NOTIFICATION_WM_CLOSE_REQUEST:
		sauvegarder()

# ---------------------------------------------------------------- sélection

func selectionner(ids: Array) -> void:
	ids = ids.filter(func(i): return sim.ents.has(i))
	monde.selection = ids
	hud.rafraichir()

func guerriers() -> Array:
	return sim.unites[moi].filter(func(u): return sim.est_militaire(u) and u.id != sim.mission.get("vip", 0)).map(func(u): return u.id)

func consigne(quoi: String, but := Vector2.ZERO, cible := 0) -> void:
	ordre({"t": "consigne", "ids": choix_militaires(), "m": quoi, "x": int(but.x), "y": int(but.y), "cible": cible})
	hud.message({"patrouille": "Ronde engagée", "proteger": "Bien reçu, on ne le lâche pas", "zone": "Zone sous bonne garde", "tenir": "On ne bouge plus d'ici", "libre": "À tes ordres"}[quoi])
	Son.jouer("clic")

func tous_les(type: String) -> Array:
	return sim.batiments[moi].filter(func(b): return b.type == type and b.fini).map(func(b): return b.id)

func batiments_choisis() -> Array:
	return monde.selection.filter(func(i):
		var e: Entite = sim.ents.get(i)
		return e and e.genre == Entite.BATIMENT and e.joueur == moi)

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
			var gros: bool = u.type in ["mammouth", "rhinolaineux", "megaceros", "aurochs"]
			var d := m.distance_to(monde.pos(u) + Vector2(0, -40 if gros else (-12 if u.joueur < 0 else -24)) + monde.hauteur(u)) - (28.0 if gros else 0.0)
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
				var haut := 0 if b.type in ["champ", "pont", "piege", "obstacle"] else 1
				if b.type == "pont" and monde.sur_tablier(b, m):
					return b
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
	if hud.tir != 0:
		_viser(e, m, but)
		return
	if hud.geste != "":
		_geste(p, but, sel)
		return
	# Des guerriers choisis, puis un rover ou un foreur : ils montent
	if e and e.joueur == moi and e.type in ["rover", "foreur"] and not e.id in sel and sim.soute(e) > sim.abrites(e) and miennes.any(func(i): return sim.ents[i].abri == 0 and sim.embarquable(sim.ents[i], e)):
		Son.jouer("clic")
		ordre({"t": "embarquer", "ids": miennes.filter(func(i): return sim.embarquable(sim.ents[i], e)), "cibles": [e.id]})
		monde.marquer(monde.pos(e), Style.VERT)
		hud.message("En voiture !")
		return
	if hud.visee != "" and not choix_militaires().is_empty():
		var quoi: String = hud.visee
		if quoi == "proteger" and (e == null or e.genre == Entite.GISEMENT or e.joueur < 0 or sim.ennemis(moi, e.joueur)):
			hud.message("Touche une de tes unités ou un de tes bâtiments", Style.ROUGE)
			return
		hud.visee = ""
		consigne(quoi, but, e.id if e else 0)
		monde.marquer(monde.pos(e) if quoi == "proteger" else m, Style.OCRE)
		return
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
		elif e.genre == Entite.BATIMENT and e.fini and sim.carac(e).has("forme"):
			# Bâtiments du même type : on les ajoute un à un, ou tous d'un double toucher
			var bats := batiments_choisis()
			var meme: bool = not bats.is_empty() and sim.ents[bats[0]].type == e.type
			if _dernier_tap["id"] == e.id and maintenant - _dernier_tap["t"] < 0.4:
				selectionner(tous_les(e.type))
			elif meme and e.id in bats and bats.size() > 1:
				bats.erase(e.id)
				selectionner(bats)
			elif meme and not e.id in bats:
				selectionner(bats + [e.id])
			else:
				selectionner([e.id])
		else:
			selectionner([e.id])
		_agacement = _agacement + 1 if _dernier_tap["id"] == e.id and maintenant - _dernier_tap["t"] < 3.0 else 0
		_dernier_tap = {"t": maintenant, "id": e.id}
		_parler(e, _agacement)
		return
	if e and e.joueur == moi:
		return
	if hud.debarquement:
		hud.debarquement = false
		var bateaux := miennes.filter(func(i): return sim.abrites(sim.ents[i]) > 0)
		if not bateaux.is_empty():
			ordre({"t": "debarquer", "ids": bateaux, "x": int(but.x), "y": int(but.y)})
			monde.marquer(m, Style.OCRE)
			Son.jouer("clic")
			hud.rafraichir()
			return
	if not miennes.is_empty():
		if e and (Simulation.est_animal(e.type) or (e.joueur >= 0 and sim.ennemis(moi, e.joueur))):
			ordre({"t": "attaquer", "ids": miennes, "cible": e.id})
			monde.marquer(monde.pos(e), Style.ROUGE)
			_crier(miennes, true)
		elif e and e.type in ["poisson", "flottant"] and miennes.any(func(i): return sim.ents[i].type == "peche"):
			ordre({"t": "recolter", "ids": miennes, "cible": e.id})
			monde.marquer(monde.pos(e), Style.OCRE)
		elif e and e.type == "matiere" and miennes.any(func(i): return sim.ents[i].type in ["villageois", "rover"]):
			ordre({"t": "recolter", "ids": miennes.filter(func(i): return sim.ents[i].type in ["villageois", "rover"]).slice(0, Matiere.BRAS), "cible": e.id})
			monde.marquer(monde.pos(e), Color("a77bff"))
			if sim.unites[Simulation.NEUTRE].any(func(u): return u.type == "veilleur" and sim.distance(u, e) < Matiere.GARDE):
				hud.message("Les veilleurs gardent la matière noire : amène d'abord ton armée", Style.ROUGE)
		elif e and e.genre == Entite.GISEMENT and miennes.all(func(i): return sim.ents[i].type == "rover") and not Simulation.pour_rover(e):
			hud.message("Un rover ne ramasse que ce qui se creuse : pierre, métal, or et énergie", Style.OCRE)
		elif e and e.type == "coffre":
			ordre({"t": "aller", "ids": miennes, "x": e.x, "y": e.y})
			monde.marquer(monde.pos(e), Style.OCRE)
		elif e and e.genre == Entite.GISEMENT and not e.type in Economie.SANS_BRAS and miennes.any(func(i): return sim.ents[i].type in ["villageois", "rover"]):
			ordre({"t": "recolter", "ids": miennes, "cible": e.id})
			monde.marquer(monde.pos(e), Style.OCRE)
			var res: String = Donnees.ressources["gisements"][e.type]["donne"]
			if sim.ressource_ouverte(moi, Simulation._metier_de(e)):
				Son.villageois(miennes[0], res if randi() % 2 == 0 else "ordre")
			else:
				hud.message("Ton peuple ne sait pas encore exploiter ça : il faut %s" % _article(Donnees.ages[Donnees.ressources["age"][Simulation._metier_de(e)]]["nom"]), Style.ROUGE)
		else:
			# Un ordre de marche va jusqu'au bout ; le mode combat s'arrête pour se battre
			var case_but := Vector2i(int(but.x) / 1000, int(but.y) / 1000)
			if sim.relief == "iles" and miennes.any(func(i): return Simulation.milieu(sim.ents[i].type) == 0 and not sim.ents[i].type in ["rover", "glacier"] and sim.ile(case_but) != sim.ile(sim.case_de(sim.ents[i])) and sim.ile(case_but) != 0):
				if miennes.any(func(i): return sim.ents[i].type == "glacier"):
					hud.message("Le marcheur des glaces ouvre la voie", Style.VERT)
				elif not miennes.any(func(i): return sim._joignable(sim.ents[i], case_but)):
					hud.message("La mer barre la route : il faut un marcheur des glaces, ou un pont" if sim.debloque(moi, "glacier") else "La mer barre la route : il faut un transport (port), ou un pont", Style.OCRE)
			var rover: Array = miennes.filter(func(i): return sim.ents[i].type == "rover")
			if not rover.is_empty() and sim.dedans(case_but) and not sim._joignable(sim.ents[rover[0]], case_but):
				hud.message("Trop profond : un rover ne passe que l'eau claire, à deux cases des rives" if not sim.eau.is_empty() else "Le rover ne peut pas aller là", Style.OCRE)
			ordre({"t": "assaut" if hud.combat else "aller", "ids": miennes, "x": int(but.x), "y": int(but.y)})
			monde.marquer(m, Style.VERT)
			_crier(miennes, _ennemi_vers(but))
		Son.jouer("clic")
		return
	if e == null and hud.ralliement and not batiments_choisis().is_empty():
		for i in batiments_choisis():
			ordre({"t": "ralliement", "batiment": i, "x": int(but.x), "y": int(but.y)})
		hud.ralliement = false
		monde.marquer(m, Color.WHITE)
		hud.rafraichir()
		return
	if e:
		Son.jouer("clic")
		selectionner([e.id])
	else:
		selectionner([])

func _geste(p: Vector2, but: Vector2, sel: Array) -> void:
	## L'endroit choisi pour creuser, bondir ou ouvrir une porte.
	var quoi: String = hud.geste
	hud.geste = ""
	var qui: Array = sel.filter(func(i): return sim.ents[i].joueur == moi and Donnees.unites.get(sim.ents[i].type, {}).get("pouvoir", {}).get("quoi", "") == quoi)
	if qui.is_empty():
		return
	var c := Vector2i(int(but.x) / 1000, int(but.y) / 1000)
	if quoi == "ouvrir" and not monde.a_explore(c):
		hud.message("Une porte ne s'ouvre que là où tu es déjà allé", Style.ROUGE)
		return
	var u: Entite = sim.ents[qui[0]]
	var portee: int = Donnees.unites[u.type]["pouvoir"]["portee"]
	if portee > 0 and maxf(absf(but.x - u.x), absf(but.y - u.y)) > portee * 1000:
		hud.message("Trop loin : %d cases au plus, j'irai aussi loin que possible" % portee, Style.OCRE)
	ordre({"t": "geste", "ids": sel if quoi == "ouvrir" else qui, "quoi": quoi, "x": int(but.x), "y": int(but.y)})
	monde.marquer(vers_monde(p), Color("c9a8ff"))
	Son.jouer("clic")
	hud.rafraichir()

func _viser(e: Entite, m: Vector2, but: Vector2) -> void:
	var b: Entite = sim.ents.get(hud.tir)
	if b == null or not (sim.peut_brouiller(moi, b) if hud.iem and b.type == "serveur" else sim.peut_tirer(moi, b)):
		hud.tir = 0
		hud.message("Pas encore prêt", Style.ROUGE)
		hud.rafraichir()
		return
	if b.type == "serveur" and hud.iem:
		hud.tir = 0
		var ou := Vector2(monde.vers_carte(m)) if e == null else Vector2(e.x, e.y)
		ordre({"t": "impulsion", "batiment": b.id, "x": int(ou.x), "y": int(ou.y)})
		Son.jouer("clic")
		hud.rafraichir()
		return
	if b.type == "serveur" and not sim.piratable(moi, e):
		hud.message("Touche un bâtiment ennemi terminé (ni mur, ni champ, ni fusée)", Style.ROUGE)
		return
	hud.tir = 0
	ordre({"t": "tirer", "batiment": b.id, "x": int(but.x), "y": int(but.y), "cible": e.id if e else 0})
	monde.marquer(monde.pos(e) if b.type == "serveur" else m, Style.ROUGE)
	Son.jouer("clic")
	hud.rafraichir()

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
		Son.jouer("galop" if age < 6 else ("mecha" if age >= 9 else "moteur"), -7, 900)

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
		Son.cor(sim.joueurs[moi]["civ"])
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

func transports() -> Array:
	## Bateaux et appareils où il reste de la place.
	return sim.unites[moi].filter(func(u): return sim.soute(u) > sim.abrites(u))

func peut_embarquer(ids: Array) -> bool:
	return transports().any(func(b): return ids.any(func(i): return i != b.id and sim.ents[i].abri == 0 and sim.embarquable(sim.ents[i], b)))

func charger(rovers: Array) -> void:
	## Les guerriers à pied les plus proches montent dans les rovers ou les foreurs choisis.
	var libres := rovers.filter(func(i): return sim.soute(sim.ents[i]) > sim.abrites(sim.ents[i]))
	if libres.is_empty():
		return
	var r: Entite = sim.ents[libres[0]]
	var gens: Array = sim.unites[moi].filter(func(u): return u.abri == 0 and u.etat != Entite.EMBARQUE and u.id != sim.mission.get("vip", 0) and sim.embarquable(u, r) and sim.distance(u, r) < 25000)
	if gens.is_empty():
		hud.message("Aucun guerrier à pied assez près : les montures et les engins ne montent pas", Style.ROUGE)
		return
	gens.sort_custom(func(a, b): return sim.distance(a, r) < sim.distance(b, r) or (sim.distance(a, r) == sim.distance(b, r) and a.id < b.id))
	var nb: int = libres.reduce(func(t, i): return t + sim.soute(sim.ents[i]) - sim.abrites(sim.ents[i]), 0)
	ordre({"t": "embarquer", "ids": gens.slice(0, nb).map(func(u): return u.id), "cibles": libres})
	hud.message("En voiture !")

func embarquer(ids: Array) -> void:
	## Vers les transports choisis, sinon vers les plus proches. Montures et engins ne vont que sur les bateaux.
	var gens := ids.filter(func(i): return Simulation.milieu(sim.ents[i].type) == 0 and sim.ents[i].abri == 0 and not sim.ents[i].type in ["rover", "foreur"])
	if gens.is_empty():
		return
	var u0: Entite = sim.ents[gens[0]]
	var libres := transports()
	if libres.is_empty():
		hud.message("Aucun transport libre : forme-en un au port, à l'aérodrome ou à l'atelier", Style.ROUGE)
		return
	# Un hélicoptère ou un rover qui n'a pas été choisi ne vient qu'en dernier recours
	var rang := func(b: Entite) -> int: return (0 if b.id in ids else 10000000) + sim.distance(u0, b) + (60000 if b.type in ["helico", "rover", "foreur"] else 0)
	libres.sort_custom(func(a, b): return rang.call(a) < rang.call(b))
	var reste := gens.duplicate()
	var cibles := []
	for b in libres:
		var pris: Array = reste.filter(func(i): return sim.embarquable(sim.ents[i], b)).slice(0, sim.soute(b) - sim.abrites(b))
		if pris.is_empty():
			continue
		cibles.append(b.id)
		for i in pris:
			reste.erase(i)
	if cibles.is_empty():
		hud.message("Rien pour les emmener : montures et engins ne prennent que le bateau, un rover que des guerriers", Style.ROUGE)
		return
	ordre({"t": "embarquer", "ids": gens, "cibles": cibles})
	if reste.is_empty():
		hud.message("Tout le monde à bord !")
	else:
		hud.message("À bord ! %d restent à terre, faute de place" % reste.size(), Style.OCRE)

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
	elif b.type == "mine" and sim.ressource_ouverte(moi, Economie.metier(b)):
		if b.arret:
			ordre({"t": "arreter", "cible": b.id})
		elif Economie.mineurs(sim, b) >= Economie.places(sim, moi):
			hud.message("Cette mine a déjà ses %d mineurs" % Economie.places(sim, moi), Style.ROUGE)
			return true
		ordre({"t": "recolter", "ids": v, "cible": b.id})
	elif b.type == "champ":
		ordre({"t": "recolter", "ids": v, "cible": b.id})
	else:
		return false
	monde.marquer(monde.pos(b), Style.OCRE)
	Son.villageois(v[0], "nourriture" if b.type == "champ" else Donnees.ressources["ordre"][Economie.metier(b)] if b.type == "mine" and b.fini else "batir")
	return true

# ---------------------------------------------------------------- construction

func commencer_placement(type: String) -> void:
	selectionner([])
	if type == "pont":
		tracer_mur = true
		tracer_pont = true
		pont = {}
		monde.trace = []
		hud.message("Touche l'eau entre deux îles, ou glisse d'une rive à l'autre")
		hud.rafraichir()
		return
	if type in ["mur", "piege", "obstacle"]:
		tracer_mur = true
		tracer_type = type
		monde.trace = []
		hud.message("Trace la ligne du doigt. Deux doigts pour déplacer la carte.")
		hud.rafraichir()
		return
	monde.fantome = {"type": type, "taille": Donnees.batiments[type]["taille"], "x": 0, "y": 0, "ok": false}
	# On propose d'emblée un endroit valable près du centre de l'écran
	var c := Vector2i((Monde.vers_carte(centre) / 1000.0).floor())
	var mieux := Vector2i(-1, -1)
	if type == "porte":
		# D'office sur le mur le plus proche du centre de l'écran
		var md := 1 << 40
		for b in sim.batiments[moi]:
			var v := Vector2i(b.cx, b.cy) - c
			if b.type == "mur" and v.length_squared() < md:
				md = v.length_squared()
				mieux = Vector2i(b.cx, b.cy)
	if mieux.x < 0:
		mieux = _chercher_place(type, c, 1)
	if mieux.x < 0:
		mieux = _chercher_place(type, c, 0)
	if mieux.x < 0:
		mieux = c
		if type == "port":
			hud.message("Explore jusqu'à une grande étendue d'eau pour y poser un port", Style.OCRE)
		elif type == "plateforme" and sim.nombre(moi, "port", true) == 0:
			hud.message("Il faut d'abord un port pour servir la plateforme", Style.OCRE)
		elif Economie.EXPLOITATIONS.has(type):
			hud.message({"mine": "Explore jusqu'à un gisement de pierre, de métal ou d'or", "derrick": "Explore jusqu'à une nappe de pétrole", "plateforme": "Explore la mer jusqu'à une nappe sous-marine"}[type], Style.OCRE)
	elif type == "port" or Economie.EXPLOITATIONS.has(type):
		centre = Monde.vers_ecran(mieux.x * 1000 + 1500, mieux.y * 1000 + 1500)
	monde.fantome["x"] = mieux.x
	monde.fantome["y"] = mieux.y
	monde.fantome["ok"] = _libre(type, mieux.x, mieux.y)
	_orienter_porte()
	hud.rafraichir()

func _chercher_place(type: String, c: Vector2i, marge: int) -> Vector2i:
	if Economie.EXPLOITATIONS.has(type):
		# On part des gisements connus : le plus proche du centre de l'écran
		var mieux := Vector2i(-1, -1)
		var md := 1 << 40
		for g in sim.gisements:
			if g.type in Economie.EXPLOITATIONS[type]:
				for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
					var p: Vector2i = Vector2i(g.cx, g.cy) - d
					if (p - c).length_squared() < md and sim.ressource_ouverte(moi, Simulation._metier_de(g)) and _libre(type, p.x, p.y):
						md = (p - c).length_squared()
						mieux = p
		return mieux
	for r in range(0, 18 if type != "port" else sim.n):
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
	return sim.peut_placer(type, x, y, 0, moi)

func _orienter_porte() -> void:
	var f: Dictionary = monde.fantome
	if f["type"] == "porte":
		var p := Vector2i(f["x"], f["y"])
		var voisin := func(d: Vector2i) -> bool: return sim.batiments[moi].any(func(b): return b.type in Simulation.MURS and Vector2i(b.cx, b.cy) == p + d)
		f["sens"] = "y" if (voisin.call(Vector2i(0, 1)) or voisin.call(Vector2i(0, -1))) and not (voisin.call(Vector2i(1, 0)) or voisin.call(Vector2i(-1, 0))) else "x"

func _tracer_mur(de: Vector2, vers: Vector2) -> void:
	## Deux segments droits, le plus long d'abord.
	if tracer_pont:
		_tracer_pont(vers_monde(de), vers_monde(vers))
		return
	var a := Vector2i((Monde.vers_carte(vers_monde(de)) / 1000.0).floor()).clamp(Vector2i.ZERO, Vector2i.ONE * (sim.n - 1))
	var b := Vector2i((Monde.vers_carte(vers_monde(vers)) / 1000.0).floor()).clamp(Vector2i.ZERO, Vector2i.ONE * (sim.n - 1))
	var cases := [a]
	var p := a
	var axes := [Vector2i(1, 0), Vector2i(0, 1)] if absi(b.x - a.x) >= absi(b.y - a.y) else [Vector2i(0, 1), Vector2i(1, 0)]
	for ax in axes:
		var d: int = (b - p).x if ax.x else (b - p).y
		for i in absi(d):
			p += ax * signi(d)
			cases.append(p)
	# Arbres et rochers complètent la ligne : inutile d'y bâtir
	cases = cases.filter(func(c): return _libre(tracer_type, c.x, c.y))
	monde.trace = cases.slice(0, 60)
	monde.trace_ok = _murs_payables()

func _tracer_pont(de: Vector2, vers: Vector2) -> void:
	## Le doigt n'a pas à être précis : on cherche l'eau sous lui, et la rive la plus proche des deux côtés.
	var a := Monde.vers_carte(de) / 1000.0
	var b := Monde.vers_carte(vers) / 1000.0
	var p := Vector2i(-1, -1)
	for i in 41:
		var q := Vector2i(a.lerp(b, i / 40.0).floor())
		if sim.dedans(q) and sim.eau.has(q):
			p = q
			break
	pont = {"cases": [], "rives": [], "manque": [], "motif": "Touche l'eau entre deux rives", "axe": 0}
	if p.x >= 0:
		var d := (b - a).abs()
		if maxf(d.x, d.y) > 1.2:
			pont = Ponts.travee(sim, moi, p, 0 if d.x >= d.y else 1)
		else:
			# Un simple toucher : le plus court des deux sens possibles
			var x := Ponts.travee(sim, moi, p, 0)
			var y := Ponts.travee(sim, moi, p, 1)
			var note := func(t: Dictionary) -> int: return t["cases"].size() + (0 if t["motif"] == "" else 1000)
			pont = x if note.call(x) <= note.call(y) else y
	for c in pont["cases"] + pont["rives"]:
		if sim.dedans(c) and not monde.a_explore(c):
			pont["motif"] = "Explore d'abord ce passage"
			break
	monde.trace = pont["cases"].slice(0, 60)
	monde.rives = pont["rives"].filter(func(c): return sim.dedans(c))
	juger_pont()

func prix_pont() -> Dictionary:
	return Ponts.prix(sim, moi, pont["manque"].size(), levis and Ponts.levis_ouvert(sim, moi))

func juger_pont() -> void:
	monde.trace_ok = monde.trace.size() if pont.get("motif", "?") == "" and sim.peut_payer(moi, prix_pont()) else 0

func _murs_payables() -> int:
	var k := maxi(0, sim.limite(moi, tracer_type) - sim.nombre(moi, tracer_type))
	var c := sim.cout(moi, tracer_type)
	for i in 6:
		var u: int = c.get(Donnees.ressources["ordre"][i], 0)
		if u > 0:
			k = mini(k, sim.joueurs[moi]["stock"][i] / u)
	return mini(k, monde.trace.size())

func valider_mur() -> void:
	if monde.trace.is_empty():
		return
	if tracer_pont:
		juger_pont()
		if monde.trace_ok == 0:
			hud.message(pont["motif"] if pont["motif"] != "" else "Il manque des ressources", Style.ROUGE)
			return
		var c: Vector2i = pont["cases"][0]
		ordre({"t": "ponter", "x": c.x, "y": c.y, "axe": pont["axe"], "levis": levis and Ponts.levis_ouvert(sim, moi)})
		Son.jouer("pose")
		Son.villageois(randi(), "batir", 7000)
		finir_mur()
		return
	if tracer_type == "mur":
		ordre({"t": "murer", "cases": monde.trace.slice(0, monde.trace_ok)})
	else:
		ordre({"t": "pieger", "type": tracer_type, "cases": monde.trace.slice(0, monde.trace_ok)})
	Son.jouer("pose")
	monde.trace = []
	hud.rafraichir()

func finir_mur() -> void:
	tracer_mur = false
	tracer_pont = false
	monde.rives = []
	monde.trace = []
	hud.onglet = ""
	hud.rafraichir()

func _placer_fantome(m: Vector2) -> void:
	var f: Dictionary = monde.fantome
	var c := Vector2i((Monde.vers_carte(m) / 1000.0 - Vector2.ONE * (f["taille"] - 1) / 2.0).floor())
	c = c.clamp(Vector2i.ZERO, Vector2i.ONE * (sim.n - f["taille"]))
	if c != Vector2i(f["x"], f["y"]):
		f["x"] = c.x
		f["y"] = c.y
		f["ok"] = _libre(f["type"], c.x, c.y)
		if not f["ok"] and Economie.EXPLOITATIONS.has(f["type"]):
			for d in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1)]:
				if _libre(f["type"], c.x + d.x, c.y + d.y):  # le doigt n'a pas à être précis
					f["x"] = c.x + d.x
					f["y"] = c.y + d.y
					f["ok"] = true
					break
		_orienter_porte()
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
				if tracer_mur:
					_mode = "mur"
					_tracer_mur(ev.position, ev.position)
				elif not monde.fantome.is_empty() and _sur_fantome(ev.position):
					_mode = "fantome"
					_prise = _centre_fantome() - vers_monde(ev.position)
			else:
				_mode = "pince"
				monde.lasso = Rect2()
				monde.trace = []
		elif _doigts.has(ev.index):
			_doigts.erase(ev.index)
			if _doigts.is_empty():
				if _mode == "":
					_tap(ev.position)
				elif _mode == "lasso":
					_finir_lasso()
				elif _mode == "mur":
					hud.rafraichir()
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
		"mur":
			_tracer_mur(_depart, ev.position)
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
