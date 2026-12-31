class_name Didacticiel
extends Control
## Leçons jouées : un panneau explique, un repère montre quoi toucher, et l'on
## avance quand le joueur a vraiment fait le geste. L'étape vit dans `sim.mission`.

const CHAPITRES := [["La carte", "Se déplacer et regarder", "i_cadre"], ["Les villageois", "Choisir, récolter, chasser", "i_ouvrier"], ["Le village", "Former et construire", "i_batir"],
	["L'armée", "Commander et défendre", "i_armee"], ["Grandir", "Âges, améliorations, murs", "i_evoluer"],
	["Aller plus loin", "Marché, mer, ciel, piratage, missile", "i_missile"],
	["Mieux commander", "Raccourcis, tri, consignes, repli", "i_groupe"],
	["Terrain et pièges", "Mine, pont-levis, pièges, siège", "r_mine"]]
const AVANCE := 5  # à partir d'ici, chaque chapitre est à part : autre carte, autre époque
const SUITE := [6, 7, 5]  # les chapitres avancés, dans l'ordre des époques

# chapitre, clé, titre, explication. {x} : nom de l'unité ou du bâtiment pour le peuple choisi.
const LECONS := [
	[0, "bouger", "Regarder autour de toi", "Pose un doigt sur la carte et fais-la glisser."],
	[0, "zoom", "Voir de plus loin", "Écarte ou rapproche deux doigts pour changer le zoom."],
	[0, "minicarte", "La petite carte", "Touche la petite carte, en bas à droite, pour aller quelque part d'un seul coup."],
	[1, "choisir", "Choisir un villageois", "Touche un de tes villageois. Vise bien, ils sont petits."],
	[1, "recolter", "L'envoyer au travail", "Il est choisi : touche maintenant un arbre pour qu'il coupe du bois. Pour un champ ou des baies, c'est pareil."],
	[1, "chasser", "Chasser", "Touche un villageois, puis un animal. Les petits fuient, les gros se défendent : un mammouth, c'est pour les guerriers."],
	[1, "compteur", "Le raccourci", "Touche une ressource en haut de l'écran : un villageois part aussitôt en chercher."],
	[1, "priorites", "Les priorités", "Garde le doigt sur une ressource en haut, puis relâche. Avec + et −, dis à tes villageois ce qui compte le plus."],
	[2, "former", "Former des villageois", "Ferme les panneaux avec la croix, touche Former, puis Villageois, deux fois. S'il manque de quoi payer, l'unité attend son tour."],
	[2, "hutte", "Loger ton peuple", "Touche Construire, puis {hutte}. Fais glisser le bâtiment où tu veux et valide avec la coche."],
	[2, "camp", "Le camp de guerre", "Construis maintenant : {camp}. C'est là que naissent tes guerriers."],
	[2, "vitesse", "Accélérer le temps", "Les villageois bâtissent seuls. Touche x1 en haut pour jouer deux ou trois fois plus vite."],
	[3, "guerriers", "Former des guerriers", "Touche ton camp, puis forme quatre {lance}s. « Par toucher » permet d'en demander 5 ou 10 à la fois."],
	[3, "ralliement", "Point de ralliement", "Touche ton camp, puis Ralliement, puis la carte : les nouveaux guerriers iront droit là-bas."],
	[3, "cadre", "Choisir une troupe", "Touche le cadre, à droite, et entoure tes guerriers du doigt. Un double toucher sur une unité prend toutes celles du même type."],
	[3, "marcher", "Donner un ordre", "Tes guerriers sont choisis : touche le sol pour les envoyer. Avec « Combat : oui », ils se battent en chemin."],
	[3, "groupe", "Retenir une troupe", "Garde le doigt sur 1, à droite, pour mémoriser cette troupe. Ensuite, un simple toucher la rappelle."],
	[3, "combat", "Se battre", "Des pillards approchent ! Choisis tes guerriers, puis touche un ennemi pour l'attaquer."],
	[3, "consigne", "Donner une consigne", "Choisis tes guerriers, puis Consignes : patrouiller, protéger quelqu'un, garder une zone ou tenir la position."],
	[3, "abri", "Sonner l'alerte", "Touche le cor, à droite : tous les villageois courent s'abriter. C'est utile pendant une attaque."],
	[3, "sortir", "Fin de l'alerte", "Touche encore le cor pour les renvoyer au travail."],
	[4, "evoluer", "Changer d'âge", "Touche le bouton doré, en haut, puis choisis une voie. Elle est définitive : à toi de voir ce qui te ressemble."],
	[4, "attendre_age", "Ton peuple change", "Pendant la transition, la vie continue. Encore un instant…"],
	[4, "ameliorer", "Améliorer", "Touche ton bâtiment principal : ses améliorations s'affichent aussitôt. Lances-en une. Plus elle est puissante, plus elle demande de temps."],
	[4, "mur", "Tracer un mur", "Touche Construire, puis {mur}, et trace une ligne du doigt. Valide avec la coche."],
	[4, "porte", "Ouvrir une porte", "Touche Terminé, puis Construire, puis {porte}, et pose-la sur le mur. Seuls les tiens peuvent passer."],
	[4, "pause", "Pause et sauvegarde", "Le bouton pause, en haut à droite, permet de souffler, de régler le son et de sauvegarder. Touche-le."],
	[5, "marche", "Le marché", "Touche ton marché, puis Échanger. Choisis ce que tu donnes, puis ce que tu reçois."],
	[5, "reparer", "Réparer", "Cette maison a souffert. Touche-la, puis Réparer : deux villageois s'en chargent."],
	[5, "peche", "La pêche", "Touche ton port et forme un bateau de pêche. Il trouvera les bancs de poissons tout seul."],
	[5, "pretre", "Convertir", "Un soldat ennemi s'est perdu par ici. Touche ton prêtre, puis ce soldat : il changera de camp."],
	[5, "embarquer", "Prendre la mer", "Choisis tes guerriers avec le cadre, puis Embarquer. Un transport prend dix personnes."],
	[5, "debarquer", "Débarquer", "Touche le transport, puis Débarquer, puis la plage d'en face."],
	[5, "avion", "Dans le ciel", "Touche ton aérodrome et forme un hélicoptère. Ni les murs ni la mer ne l'arrêtent."],
	[5, "bombarder", "Bombarder", "Touche ton bombardier, puis un bâtiment ennemi. Il craint les tours, les tireurs et les chasseurs."],
	[5, "pirater", "Pirater", "Touche ton centre de données, puis Pirater, puis une tour ennemie : elle tombe en panne 25 secondes."],
	[5, "impulsion", "L'impulsion", "Touche ton centre de données, puis Impulsion, puis les machines ennemies : toutes celles que l'onde touche restent paralysées."],
	[5, "charger", "Garder un missile", "Touche ton silo, puis Charger : un missile attendra, prêt à partir. Le silo en garde jusqu'à trois."],
	[5, "missile", "Le missile", "Touche ton silo, puis Lancer, puis la base ennemie. Tout le monde voit la cible, et seul un dôme peut l'arrêter."],
	[6, "jumeaux", "Toutes les casernes d'un coup", "Touche deux fois de suite une caserne : elles sont toutes choisies ensemble. C'est pareil pour les ateliers et les ports."],
	[6, "serie", "Commander en série", "Touche « Par toucher » jusqu'à lire x5, puis {lance}. Tes casernes se partagent le travail."],
	[6, "annuler", "Changer d'avis", "Trop de soldats ? Touche la case « En file » : la dernière commande s'annule, et son prix t'est rendu."],
	[6, "armee", "Toute l'armée", "Touche « Toute l'armée » : tous tes guerriers répondent, où qu'ils soient. « À l'écran » ne prend que ceux que tu vois."],
	[6, "trier", "Trier la troupe", "Chaque case est un type de guerrier. Touche {tir} : ceux-là restent de côté, les autres sont toujours choisis."],
	[6, "double", "Tous les mêmes", "Touche deux fois de suite un guerrier : tous ceux du même type, à l'écran, sont choisis avec lui."],
	[6, "retrouver", "Retrouver une troupe", "Une troupe est déjà retenue sur le 1. Touche 1 pour la choisir, puis encore 1 : la vue file jusqu'à elle."],
	[6, "foncer", "Passer sans se battre", "Choisis tes guerriers, touche « Combat : oui » pour le couper, puis touche le sol. Ils iront droit au but, sans s'arrêter en route."],
	[6, "repli", "Battre en retraite", "Choisis tes guerriers, puis Repli : ils rentrent aussitôt près de ton bâtiment principal. Mieux vaut reculer que tout perdre."],
	[6, "proteger", "Escorter quelqu'un", "Choisis tes guerriers, touche Consignes, puis Protéger, puis un villageois. Ils le suivront partout."],
	[6, "garnir", "Renforcer une tour", "Touche un villageois, puis ta tour : il s'y abrite et aide à tirer. Elle peut en accueillir cinq."],
	[6, "ajouter", "Un bras de plus, ici", "Sans rien choisir, touche un arbre, puis « +1 villageois ». Le mieux placé s'en charge."],
	[6, "tout_reparer", "Tout réparer", "Deux bâtiments ont souffert. Touche Construire, puis « Tout réparer », au bout de la liste."],
	[7, "mine", "Ouvrir une mine", "Touche Construire, puis Récolte, puis {mine}. Elle se place seule sur un gisement : valide avec la coche."],
	[7, "mineur", "Envoyer un mineur", "Touche ta mine, puis « +1 villageois ». À l'abri sous terre, on creuse sans perdre de temps en aller-retour."],
	[7, "pont", "Un pont-levis", "Touche Construire, puis Défense, puis {pont}. Active « Pont-levis », touche l'eau entre les deux rives, et valide."],
	[7, "lever", "Lever le pont", "Touche ton pont, puis Lever : plus personne ne traverse, mais les bateaux passent. Toi seul peux le manœuvrer."],
	[7, "piege", "Poser des pièges", "Touche Construire, puis Défense, puis {piege}. Trace une courte ligne du doigt et valide. L'ennemi ne la verra pas, sauf près d'une tour ou d'un ballon."],
	[7, "obstacle", "Barrer la route", "Touche Terminé, puis Construire, puis {obstacle}. Trace et valide. L'ennemi est gêné, les tiens passent sans souci."],
	[7, "muraille", "Percer un mur", "Contre un mur, rien ne vaut un engin de siège. Touche l'un des tiens, puis le mur ennemi."],
	[7, "epave", "Démonter une épave", "Une machine détruite laisse du métal. Touche un villageois, puis l'épave, avant que la rouille la gagne."],
]

const RESERVES := {"former": [200, 0, 0], "hutte": [150, 250, 100], "camp": [150, 350, 200], "guerriers": [400, 350, 150], "evoluer": [800, 400, 300], "ameliorer": [600, 500, 400], "mur": [300, 400, 500], "porte": [200, 300, 300],
	"serie": [1500, 1500, 1500, 1500, 1500], "tout_reparer": [500, 500, 500, 500], "mine": [500, 500, 500], "pont": [1500, 1500, 1500, 1500, 1500, 1500], "piege": [500, 800, 500, 500], "obstacle": [500, 800, 500, 500],
	"impulsion": [500, 500, 500, 500, 500, 600], "charger": [500, 500, 500, 800, 800, 800]}

var hud: Hud
var partie: Partie
var _panneau := PanelContainer.new()
var _titre: Label
var _texte: Label
var _suivi: Label
var _barre: ProgressBar
var _memo := {}
var _reussie := 0.0
var _t := 0.0
var _vers = null  # point du monde que la vue rejoint toute seule
var _montree := 0
var _perdue := 0.0  # dernier instant où la cible était à l'écran
var _cible = null  # Rect2 à l'écran, ou nul

static func premiere(chapitre: int) -> int:
	for i in LECONS.size():
		if LECONS[i][0] == chapitre:
			return i
	return 0

static func partie_neuve(chapitre: int, civ: String) -> Simulation:
	## Une partie prête pour ce chapitre : on n'a pas à refaire les précédents.
	if chapitre >= AVANCE:
		return _partie_avancee(chapitre, civ)
	var o := Mission.options(Mission.DIDACTICIEL, civ, 1)
	var s := Simulation.nouvelle(int(Mission.donnees(Mission.DIDACTICIEL)["graine"]), o[0], o[1])
	s.mission["lecon"] = premiere(chapitre)
	var centre: Vector2i = s.departs[0] + Vector2i(1, 1)
	if chapitre >= 3:
		Mission._poser(s, 0, "hutte", centre, 5)
		Mission._poser(s, 0, "camp", centre, 5)
	if chapitre >= 4:
		Mission._garnison(s, 0, centre, {"lance": 4}, false)
	return s

static func mission_de(chapitre: int) -> int:
	## Les chapitres avancés sont des missions négatives : -2, -3, -4.
	return Mission.AVANCE + AVANCE - chapitre if chapitre >= AVANCE else Mission.DIDACTICIEL

static func chapitre_de(id: int) -> int:
	return AVANCE + Mission.AVANCE - id if id <= Mission.AVANCE else 0

static func _partie_avancee(chapitre: int, civ: String) -> Simulation:
	var id := mission_de(chapitre)
	var o := Mission.options(id, civ, 1)
	var s := Simulation.nouvelle(int(Mission.donnees(id)["graine"]), o[0], o[1])
	s.mission["lecon"] = premiere(chapitre)
	var ici: Vector2i = s.departs[0] + Vector2i(1, 1)
	var la: Vector2i = s.departs[1] + Vector2i(1, 1)
	if chapitre == 6:
		for t in ["camp", "camp", "tour", "hutte", "hutte", "hutte", "hutte"]:
			Mission._poser(s, 0, t, ici, 4)
		Mission._garnison(s, 0, ici + Vector2i(signi(s.n / 2 - ici.x), signi(s.n / 2 - ici.y)) * 6, {"lance": 4, "tir": 4, "melee": 3}, false)
		return s
	if chapitre == 7:
		for t in ["hutte", "hutte", "camp"]:
			Mission._poser(s, 0, t, ici, 4)
		return s
	for t in ["marche", "hutte", "hutte", "port", "aerodrome", "serveur", "silo"]:
		Mission._poser(s, 0, t, ici, 4)
	Mission._garnison(s, 0, ici, {"melee": 4, "tir": 4, "pretre": 1, "transport": 1}, false)
	s._creer_unite("bombardier", 0, s._places(ici + Vector2i(0, 6), 1, s._ciel)[0])
	for t in ["camp", "hutte", "hutte", "tour"]:
		Mission._poser(s, 1, t, la, 2)
	return s

func _tranche() -> Vector2i:
	## Première leçon et nombre de leçons du parcours en cours : les bases, ou un chapitre avancé.
	var bases := premiere(AVANCE)
	if rang() < bases:
		return Vector2i(0, bases)
	var ch: int = LECONS[rang()][0]
	return Vector2i(premiere(ch), LECONS.filter(func(l): return l[0] == ch).size())

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 5
	var m := Style.marges()
	_panneau.add_theme_stylebox_override("panel", Style.boite(Color("16202bf2"), Style.OCRE, 2, 20, 14))
	add_child(_panneau)
	_panneau.position = Vector2(m.x, m.y + 74)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 420
	v.add_theme_constant_override("separation", 6)
	_panneau.add_child(v)
	_suivi = Style.etiquette("", 15, Style.GRIS)
	v.add_child(_suivi)
	_titre = Style.etiquette("", 25, Style.OCRE, Style.titre)
	v.add_child(_titre)
	_texte = Style.etiquette("", 20)
	_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_texte)
	_barre = ProgressBar.new()
	_barre.show_percentage = false
	_barre.custom_minimum_size.y = 8
	_barre.max_value = _tranche().y
	_barre.add_theme_stylebox_override("background", Style.boite(Style.FOND, Style.BORD, 0, 4, 0))
	_barre.add_theme_stylebox_override("fill", Style.boite(Style.OCRE, Style.OCRE, 0, 4, 0))
	v.add_child(_barre)
	v.add_child(Style.bouton("Passer cette leçon", func(): _suivante(), Vector2(0, 52)))
	partie.ordre_donne.connect(_ordre)
	_commencer()

func rang() -> int:
	return partie.sim.mission.get("lecon", 0)

func cle() -> String:
	return LECONS[rang()][1]

func _nom(type: String) -> String:
	return partie.sim.stats[0][type]["nom"]

func _commencer() -> void:
	var l: Array = LECONS[rang()]
	var s := partie.sim
	_memo = {"centre": partie.centre, "zoom": partie.zoom, "nb": 0}
	_reussie = 0.0
	_montree = 0
	_vers = null
	_suivi.text = "%s   %d / %d" % [CHAPITRES[l[0]][0], rang() + 1 - _tranche().x, _tranche().y]
	_titre.text = l[2]
	var t: String = l[3]
	for x in ["hutte", "camp", "lance", "foyer", "mur", "porte", "tir", "mine", "pont", "piege", "obstacle"]:
		t = t.replace("{%s}" % x, _nom(x))
	_texte.text = t
	_barre.value = rang() - _tranche().x
	_panneau.reset_size()
	if l[0] == 3 and rang() > premiere(3) + 1 and partie.guerriers().size() < 4:
		_renfort(4 - partie.guerriers().size())
	match l[1]:
		"choisir", "cadre", "guerriers", "former", "hutte", "camp", "ameliorer", "mur", "peche", "embarquer", "avion", "bombarder", "pirater", "missile":
			hud.onglet = ""
			partie.selectionner([])
			if l[1] == "missile":
				for b in s.batiments[0]:
					if b.type == "silo":
						b.charges = maxi(1, b.charges + b.a_charger)
						b.a_charger = 0
						b.recharge = 0
		"marche", "debarquer":
			partie.monde.tout_reveler()
		"jumeaux", "armee", "double", "proteger", "garnir", "ajouter", "epave", "mineur":
			hud.onglet = ""
			for u in s.unites[0]:
				u.consigne = Entite.LIBRE
			partie.selectionner([])
			partie.monde.tout_reveler()
			if l[1] == "mineur":
				_finir(_ma_mine())
			elif l[1] == "epave" and not s.gisements.any(func(g): return g.type == "epave"):
				var machine := Entite.new()
				machine.type = "siege"
				Economie._abandonner(s, machine, "epave", s._places(s.departs[0] + Vector2i(7, 3), 1)[0], 300)
		"serie":
			hud.par = 1
			partie.selectionner(partie.tous_les("camp"))
		"annuler":
			for b in s.batiments[0]:
				if b.type == "camp" and b.file.size() < 2:
					b.file.append("lance")
					b.file.append("lance")
			partie.selectionner(partie.tous_les("camp"))
		"trier":
			partie.selectionner(partie.guerriers())
		"retrouver":
			hud.groupes[0] = s.unites[0].filter(func(u): return u.type == "tir").map(func(u): return u.id)
			partie.selectionner([])
			partie.monde.tout_reveler()
			partie.centre = Monde.vers_ecran(s.n * 500, s.n * 500)
			_memo["centre"] = partie.centre
		"foncer", "repli":
			hud.combat = l[1] == "foncer"
			hud.onglet = ""
			partie.selectionner([])
		"tout_reparer":
			hud.onglet = ""
			partie.selectionner([])
			for b in s.batiments[0].filter(func(x): return x.type == "hutte").slice(0, 2):
				b.pv = b.pv_max * 45 / 100
		"mine":
			partie.monde.tout_reveler()
			hud.onglet = ""
			partie.selectionner([])
		"pont":
			partie.monde.tout_reveler()
			hud.onglet = ""
			partie.selectionner([])
			partie.levis = false
			_memo["eau"] = _passage()
		"lever":
			_pont_pret()
			partie.selectionner([])
		"piege", "obstacle":
			if partie.tracer_pont or partie.tracer_type != l[1]:
				partie.selectionner([])
			partie.centre = Monde.vers_ecran(s.departs[0].x * 1000 + 6000, s.departs[0].y * 1000 - 2000)
		"muraille":
			if partie.tracer_mur:
				partie.finir_mur()
			hud.onglet = ""
			partie.selectionner([])
			if not s.batiments[1].any(func(b): return b.type == "mur"):
				var ici: Vector2i = s.departs[0] + Vector2i(5, -4)
				Mission._garnison(s, 0, ici, {"siege": 2}, false)
				for k in range(-2, 3):
					var c := ici + Vector2i(4 + k, -4 + k)
					for q in [c, c + Vector2i(1, 0)]:
						if s.peut_placer("mur", q.x, q.y):
							s._creer_batiment("mur", 1, q.x, q.y, true)
			partie.monde.tout_reveler()
		"impulsion":
			var ou: Vector2i = s._places(s.departs[1] + Vector2i(-2, -2), 1)[0]
			for q in s._places(ou, 3):
				var m := s._creer_unite("robot", 1, q)
				m.consigne = Entite.TENIR
				m.recharge = 100000
				_memo["u"] = m.id
			partie.monde.tout_reveler()
			for b in s.batiments[0]:
				if b.type == "serveur":
					b.recharge = 0  # il vient de servir : on n'attend pas
			partie.selectionner([])
		"charger":
			hud.onglet = ""
			partie.selectionner([])
		"reparer":
			for b in s.batiments[0]:
				if b.type == "hutte":
					b.pv = b.pv_max * 45 / 100
					_memo["b"] = b.id
			hud.onglet = ""
			partie.selectionner([])
		"pretre":
			var p: Entite = s.unites[0].filter(func(u): return u.type == "pretre")[0] if s.nombre(0, "pretre") > 0 else s._creer_unite("pretre", 0, s._places(s.departs[0] + Vector2i(1, 5), 1)[0])
			var perdu := s._creer_unite("melee", 1, s._places(s.case_de(p) + Vector2i(3, 0), 1)[0])
			perdu.consigne = Entite.TENIR
			perdu.recharge = 100000  # il est perdu, pas méchant
			_memo["u"] = perdu.id
			# Les autres le laissent au prêtre
			for u in s.unites[0]:
				if s.est_militaire(u) and u.type != "pretre":
					u.consigne = Entite.TENIR
			hud.onglet = ""
			partie.selectionner([])
		"chasser":
			# Toujours une proie à portée de vue
			var pres: Vector2i = s.departs[0] + Vector2i(1, 1)
			if not s.unites[-1].any(func(u): return u.type in ["biche", "cerf"] and maxi(absi(u.x / 1000 - pres.x), absi(u.y / 1000 - pres.y)) < 8):
				for q in s._places(pres + Vector2i(signi(s.n / 2 - pres.x), signi(s.n / 2 - pres.y)) * 5, 2):
					s._creer_unite("biche", Simulation.NEUTRE, q)
		"combat":
			if s.unites[1].is_empty():
				var f: Vector2i = s.departs[0] + Vector2i(1, 1)
				var ou := f + Vector2i(signi(s.n / 2 - f.x), signi(s.n / 2 - f.y)) * 9
				var ids := Mission._garnison(s, 1, ou, {"lance": 2, "tir": 1}, false)
				s._deplacer_groupe(1, ids, f * 1000 + Vector2i(500, 500), Entite.ASSAUT)
				s.evenements.append({"t": "vague", "j": 1, "x": ou.x * 1000, "y": ou.y * 1000})
	Son.lecon(l[1])

func _finir(b: Entite) -> void:
	## Un chantier de la leçon d'avant : inutile de l'attendre.
	if b == null or b.fini:
		return
	b.fini = true
	b.pv = b.pv_max
	if b.type == "pont":
		Ponts.achever(partie.sim, b)
	partie.sim._bat_change = true

func _ma_mine() -> Entite:
	var s := partie.sim
	var l: Array = s.batiments[0].filter(func(b): return b.type == "mine")
	if l.is_empty():
		var p := partie._chercher_place("mine", s.departs[0], 0)
		if p.x < 0:
			return null
		s.commander({"t": "construire", "j": 0, "type": "mine", "x": p.x, "y": p.y})
		s.avancer()
		l = s.batiments[0].filter(func(b): return b.type == "mine")
	return null if l.is_empty() else l[0]

func _passage() -> Vector2i:
	## Le bras de mer le plus proche qu'un pont peut franchir. On fait comme si l'autre rive était connue.
	var s := partie.sim
	var chez: Vector2i = s.departs[0]
	var mieux := Vector2i(-1, -1)
	Ponts.explorer(s)
	var connus: Dictionary = s.joueurs[0]["visites"].duplicate()
	for i in s._sols.values():
		s.joueurs[0]["visites"][i] = true
	var rives := []
	for p in s.eau:
		if mieux.x >= 0 and (p - chez).length_squared() >= (mieux - chez).length_squared():
			continue
		var x := Ponts.travee(s, 0, p, 0)
		var y := Ponts.travee(s, 0, p, 1)
		var note := func(t: Dictionary) -> int: return t["cases"].size() + (0 if t["motif"] == "" else 1000)
		var t: Dictionary = x if note.call(x) <= note.call(y) else y
		if t["motif"] != "" or t["cases"].size() < 3 or t["cases"].size() > 9 or p != t["cases"][t["cases"].size() / 2]:
			continue
		if s._sols.get(t["rives"][0], 0) == s._sols.get(t["rives"][1], 0) or not s._sols.get(chez + Vector2i(4, 4), 0) in t["rives"].map(func(c): return s._sols.get(c, 0)):
			continue
		mieux = p
		rives = t["rives"]
	s.joueurs[0]["visites"] = connus
	for c in rives:
		s.joueurs[0]["visites"][s._sols.get(c, 0)] = true
	return mieux

func _pont_pret() -> void:
	var s := partie.sim
	if not s.batiments[0].any(func(b): return b.type == "pont" and b.levis == Ponts.MOBILE):
		var p := _passage()
		if p.x >= 0:
			for b in s.batiments[0].filter(func(b): return b.type == "pont"):
				b.levis = Ponts.BAS
			var x := Ponts.travee(s, 0, p, 0)
			s.joueurs[0]["stock"] = [3000, 3000, 3000, 3000, 3000, 3000]
			Ponts.batir(s, 0, p, 0 if x["motif"] == "" and x["cases"].size() <= 9 else 1, true)
	for b in s.batiments[0].duplicate():
		if b.type == "pont":
			_finir(b)

func _renfort(n: int) -> void:
	Mission._garnison(partie.sim, 0, partie.sim.departs[0] + Vector2i(1, 4), {"lance": n}, false)

func _suivante() -> void:
	if rang() + 1 >= _tranche().x + _tranche().y:
		terminer()
		return
	partie.sim.mission["lecon"] = rang() + 1
	_commencer()

func terminer() -> void:
	hide()
	Son.se_taire()
	Campagne.didacticiel_fini()
	partie.finie = true
	DirAccess.remove_absolute("user://partie.sav")
	Son.jouer("victoire")
	var avance := _tranche().x > 0
	var ch: int = LECONS[rang()][0]
	var apres: int = SUITE[0] if not avance else (SUITE[SUITE.find(ch) + 1] if ch != SUITE[-1] else -1)
	var v := hud._fenetre("Chapitre terminé" if apres >= 0 and avance else "Plus rien ne t'arrête !" if avance else "Tu es prêt !")
	v.custom_minimum_size.x = 620
	var t := Style.etiquette({5: "Marché, mer, ciel et missiles : Ama n'a plus rien à t'apprendre.", 6: "Ton armée t'obéit au doigt et à l'œil.", 7: "Le terrain est devenu ton meilleur allié."}[ch] if avance else "Tu connais toutes les commandes de base. Ama compte sur toi : la campagne commence avec elle, au coin du feu.", 21)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	var suite := Style.bouton("" if apres < 0 else ("Leçons avancées" if not avance else "Suite : " + CHAPITRES[apres][0]), func(): partie.rejouer_mission.emit(mission_de(apres)), Vector2(0, 76), avance)
	var debut := Campagne.etoiles.all(func(x): return x == 0)
	var camp := Style.bouton("Commencer la campagne" if debut else "Retourner à la campagne", func(): partie.mission_suivante.emit(Campagne.prochaine()), Vector2(0, 76), not avance or apres < 0)
	for b in ([suite, camp] if avance else [camp, suite]):
		if b == suite and apres < 0:
			b.free()
		else:
			v.add_child(b)
	v.add_child(Style.bouton("Retour au menu", func(): partie.quitter.emit(), Vector2(0, 66)))

# ---------------------------------------------------------------- ce que le joueur a fait

func _ordre(c: Dictionary) -> void:
	var s := partie.sim
	var bon := false
	match cle():
		"recolter": bon = c["t"] == "recolter" or c["t"] == "renfort"
		"chasser": bon = c["t"] == "attaquer" and s.ents.has(c["cible"]) and Simulation.est_animal(s.ents[c["cible"]].type)
		"compteur": bon = c["t"] == "renfort_ressource"
		"priorites": bon = c["t"] == "repartition"
		"former":
			if c["t"] == "former" and c["type"] == "villageois":
				_memo["nb"] += c.get("nombre", 1)
				bon = _memo["nb"] >= 2
		"hutte", "porte": bon = c["t"] == "construire" and c["type"] == cle()
		"ralliement": bon = c["t"] == "ralliement"
		"marcher": bon = c["t"] in ["aller", "assaut", "attaquer"]
		"consigne": bon = c["t"] == "consigne"
		"abri": bon = c["t"] == "alerte"
		"sortir": bon = c["t"] == "sortir"
		"evoluer": bon = c["t"] == "evoluer"
		"ameliorer": bon = c["t"] == "rechercher"
		"mur": bon = c["t"] == "murer"
		"marche": bon = c["t"] == "echanger"
		"reparer": bon = c["t"] in ["batir", "tout_reparer"]
		"peche": bon = c["t"] == "former" and c["type"] == "peche"
		"pretre": bon = c["t"] == "attaquer" and c["cible"] == _memo.get("u", 0) and c["ids"].any(func(i): return s.ents.has(i) and s.ents[i].type == "pretre")
		"embarquer":
			if c["t"] == "embarquer":
				_memo["parti"] = s.tour
				_texte.text = "Ils rejoignent la rive et montent à bord. Encore un instant…"
		"debarquer": bon = c["t"] == "debarquer"
		"avion": bon = c["t"] == "former" and c["type"] == "helico"
		"bombarder": bon = c["t"] == "attaquer" and c["ids"].any(func(i): return s.ents.has(i) and s.ents[i].type == "bombardier")
		"pirater": bon = c["t"] == "tirer" and s.ents[c["batiment"]].type == "serveur"
		"missile": bon = c["t"] == "tirer" and s.ents[c["batiment"]].type == "silo"
		"impulsion", "charger", "lever": bon = c["t"] == cle()
		"serie": bon = c["t"] == "former" and c.get("nombre", 1) >= 5
		"annuler": bon = c["t"] in ["annuler", "annuler_attente"]
		"foncer": bon = c["t"] == "aller" and not hud.combat and c["ids"].any(func(i): return s.ents.has(i) and s.est_militaire(s.ents[i]))
		"repli":
			var f: Entite = _mien("foyer")
			bon = c["t"] == "aller" and f != null and maxi(absi(c["x"] - f.x), absi(c["y"] - f.y)) <= 4000
		"proteger": bon = c["t"] == "consigne" and c["m"] == "proteger"
		"garnir": bon = c["t"] == "abriter" and s.ents[c["cible"]].type == "tour"
		"ajouter": bon = c["t"] == "renfort"
		"tout_reparer": bon = c["t"] == "tout_reparer"
		"mine": bon = c["t"] == "construire" and c["type"] == "mine"
		"mineur": bon = c["t"] in ["renfort", "recolter"] and s.ents.has(c["cible"]) and s.ents[c["cible"]].type == "mine"
		"pont": bon = c["t"] == "ponter" and c["levis"]
		"piege", "obstacle": bon = c["t"] == "pieger" and c["type"] == cle()
		"muraille": bon = c["t"] == "attaquer" and s.ents.has(c["cible"]) and s.ents[c["cible"]].type == "mur" and c["ids"].any(func(i): return s.ents.has(i) and s.ents[i].type == "siege")
		"epave": bon = c["t"] in ["recolter", "renfort"] and s.ents.has(c["cible"]) and s.ents[c["cible"]].type == "epave"
	if bon:
		_reussir()

func _constater() -> bool:
	var s := partie.sim
	match cle():
		"bouger": return partie.centre.distance_to(_memo["centre"]) > 260 and hud.mini.touches == 0
		"zoom": return absf(partie.zoom / _memo["zoom"] - 1.0) > 0.12
		"minicarte": return hud.mini.touches > 0
		"choisir": return partie.monde.selection.any(func(i): return s.ents.has(i) and s.ents[i].type == "villageois" and s.ents[i].joueur == 0)
		"camp": return s.nombre(0, "camp") > 0 and partie.monde.fantome.is_empty()
		"vitesse": return partie.vitesse > 1
		"guerriers": return s.nombre(0, "lance") >= 4
		"cadre": return partie.choix_militaires().size() >= 2
		"groupe": return hud.groupes[0].size() > 0
		"combat": return s.unites[1].is_empty() and s.tour > 5
		"evoluer": return s.joueurs[0]["evolution"] > 0 or s.joueurs[0]["age"] > 0
		"attendre_age": return s.joueurs[0]["age"] > 0
		"pause": return partie.pause and hud._modale != null
		"embarquer":
			if not _memo.has("parti"):
				return false
			var a_bord: int = s.unites[0].filter(func(u): return s.a_bord(u)).size()
			var en_route: int = s.unites[0].filter(func(u): return u.etat == Entite.EMBARQUE).size()
			if a_bord == 0 and en_route == 0 and s.tour > _memo["parti"] + 5:
				_memo.erase("parti")  # personne n'a pu monter : on recommence
			return a_bord > 0 and (en_route == 0 or s.tour > _memo["parti"] + 200)
		"jumeaux": return partie.batiments_choisis().filter(func(i): return s.ents[i].type == "camp").size() >= 2
		"armee": return partie.choix_militaires().size() >= partie.guerriers().size() and partie.guerriers().size() > 0
		"trier":
			var pris := _types(partie.choix_militaires())
			return not pris.is_empty() and pris.size() < _types(partie.guerriers()).size()
		"double": return partie.choix_militaires().size() >= 2 and _types(partie.choix_militaires()).size() == 1
		"retrouver":
			var g: Array = hud.groupes[0].filter(func(i): return s.ents.has(i))
			return not g.is_empty() and partie.monde.selection == g and partie.centre.distance_to(partie.monde.pos(s.ents[g[0]])) < 60
		"pretre": return _memo.has("u") and (not s.ents.has(_memo["u"]) or s.ents[_memo["u"]].joueur == 0)
	return false

func _types(ids: Array) -> Array:
	var r := []
	for i in ids:
		if not partie.sim.ents[i].type in r:
			r.append(partie.sim.ents[i].type)
	return r

func _reussir() -> void:
	if _reussie > 0:
		return
	_reussie = {"pretre": 4.0, "embarquer": 1.5, "debarquer": 5.0, "bombarder": 5.0, "pirater": 3.0, "missile": 12.0, "impulsion": 4.0, "retrouver": 1.6, "foncer": 2.0, "repli": 2.0, "garnir": 2.5, "lever": 3.0, "muraille": 5.0, "epave": 2.5}.get(cle(), 1.1)  # le temps de voir
	if cle() in ["guerriers", "former"]:
		partie.sim.joueurs[0]["attente"].clear()
	Son.jouer("fini", -3)
	_titre.text = "✔  Bien joué !"

func _process(dt: float) -> void:
	if partie.finie:
		return
	_t += dt
	var modale := hud._modale != null and is_instance_valid(hud._modale)
	visible = not modale
	if modale and cle() != "pause":
		return
	_panneau.visible = hud._flottant == null
	if _panneau.size.y > _panneau.get_combined_minimum_size().y + 1:
		_panneau.reset_size()  # le texte ne prend sa vraie hauteur qu'une fois affiché
	if _reussie > 0:
		_reussie -= dt
		if _reussie <= 0:
			if cle() == "pause":
				if modale:
					_reussie = 0.01  # on attend le retour en jeu
					return
			_suivante()
			return
	elif _constater():
		_reussir()
	else:
		# De quoi faire l'exercice sans attendre
		var r: Array = RESERVES.get(cle(), [])
		var stock: Array = partie.sim.joueurs[0]["stock"]
		for i in r.size():
			stock[i] = maxi(stock[i], r[i])
	if cle() == "attendre_age":
		# La vraie transition dure bien plus longtemps
		var j: Dictionary = partie.sim.joueurs[0]
		j["evolution"] = mini(j["evolution"], 60)
	if _vers != null:
		partie.elan = Vector2.ZERO
		partie.centre = partie.centre.lerp(_vers, 1.0 - pow(0.004, dt))
		if partie.centre.distance_to(_vers) < 6 or not partie._doigts.is_empty():
			_vers = null
	_cible = null if _reussie > 0 else _montrer()
	queue_redraw()

# ---------------------------------------------------------------- ce qu'il faut montrer

func _bouton(texte: String) -> Control:
	return _trouver(hud, func(b: Button) -> bool:
		return b.text == texte or b.find_children("*", "Label", true, false).any(func(l): return l.text == texte))

func _bouton_image(nom: String) -> Control:
	return _trouver(hud, func(b: Button) -> bool: return b.icon == Style.image(nom))

func _trouver(n: Node, f: Callable) -> Control:
	for c in n.get_children():
		if c == self or c.is_queued_for_deletion():
			continue
		if c is Button and c.is_visible_in_tree() and f.call(c):
			return c
		var r := _trouver(c, f)
		if r:
			return r
	return null

func _cadre_de(c: Control):
	return null if c == null else c.get_global_rect()

func _sur(e: Entite):
	## Repère autour d'un élément de la carte ; au bord de l'écran s'il est plus loin.
	if e == null:
		return null
	var p: Vector2 = partie.monde.position + (partie.monde.pos(e) + partie.monde.hauteur(e)) * partie.zoom
	var ecran := Rect2(Vector2.ZERO, partie.taille_ecran())
	if ecran.grow(-40).has_point(p) or not partie._doigts.is_empty():
		_perdue = _t
	if e.id != _montree or (_vers == null and _t - _perdue > 2.0):
		# Nouvelle chose à montrer, ou sortie de l'écran : la vue y glisse
		_montree = e.id
		_perdue = _t
		var libre := Rect2(480, 130, ecran.size.x - 480 - 260, ecran.size.y - 130 - 220)
		if not libre.has_point(p):
			_vers = partie.monde.pos(e) - (libre.get_center() - ecran.size / 2) / partie.zoom
	var r := (30.0 if e.genre != Entite.BATIMENT else 46.0 * e.taille) * partie.zoom
	var t := partie.taille_ecran()
	p = p.clamp(Vector2(60, 90), t - Vector2(120, 170))
	return Rect2(p - Vector2(r, r * 1.2), Vector2(r * 2, r * 2))

func _mien(type: String) -> Entite:
	return _proche(partie.sim.batiments[0], func(b): return b.type == type)

func _plage() -> Vector2i:
	## La case de terre ennemie la plus proche du transport.
	if not _memo.has("plage"):
		var s := partie.sim
		var ile: int = s.ile(s.departs[1] + Vector2i(-1, -1))
		var t := s.case_de(s.unites[0].filter(func(u): return u.type == "transport")[0])
		var mieux: Vector2i = s.departs[1]
		for x in s.n:
			for y in s.n:
				var p := Vector2i(x, y)
				if s.ile(p) == ile and not s.grille.is_point_solid(p) and (p - t).length_squared() < (mieux - t).length_squared():
					mieux = p
		_memo["plage"] = mieux
	return _memo["plage"]

func _sur_case(c: Vector2i):
	var e := Entite.new()
	e.id = -1 - c.x - c.y * 100
	e.x = c.x * 1000 + 500
	e.y = c.y * 1000 + 500
	e.px = e.x
	e.py = e.y
	return _sur(e)

func _proche(l: Array, f: Callable) -> Entite:
	var mieux: Entite = null
	var md := INF
	for e in l:
		if e.pv > 0 and f.call(e) and (e.joueur == 0 or partie.monde.est_visible(e) or (e.genre == Entite.GISEMENT and partie.monde.a_explore(Vector2i(e.cx, e.cy)))):
			var d: float = partie.monde.pos(e).distance_to(partie.centre)
			if d < md:
				md = d
				mieux = e
	return mieux

func _choisis(type: String) -> bool:
	return partie.monde.selection.any(func(i): return partie.sim.ents.has(i) and partie.sim.ents[i].type == type and partie.sim.ents[i].joueur == 0)

func _batir(type: String):
	var ligne: bool = type in ["mur", "piege", "obstacle"]
	if not partie.monde.fantome.is_empty() or (ligne and partie.tracer_mur and not partie.tracer_pont and partie.tracer_type == type):
		if ligne and partie.monde.trace.is_empty():
			return null
		return _cadre_de(_bouton_image("i_valider"))
	if partie.tracer_mur:
		return _cadre_de(_bouton("Terminé"))
	if hud.onglet == "batir":
		var tuile := _bouton(_nom(type))
		if tuile == null:  # rangé dans une autre catégorie
			for g in Hud.A_BATIR:
				if type in g[1]:
					tuile = _bouton(g[0])
		return _cadre_de(tuile)
	var b := _bouton("Construire")
	return _cadre_de(b if b else _bouton_image("i_fermer"))

func _troupe():
	## Pour les leçons qui demandent une troupe déjà choisie.
	return _cadre_de(hud._cadre if not hud.cadre else null) if partie.choix_militaires().is_empty() else null

func _armee():
	var b := _bouton("Toute l'armée")
	return _cadre_de(b if b else _bouton_image("i_fermer"))

func _montrer():
	var s := partie.sim
	var vill := func(u): return u.type == "villageois" and u.abri == 0
	match cle():
		"minicarte": return _cadre_de(hud.mini)
		"choisir": return _sur(_proche(s.unites[0], vill))
		"recolter": return _sur(_proche(s.gisements, func(g): return g.type == "arbre") if _choisis("villageois") else _proche(s.unites[0], vill))
		"chasser": return _sur(_proche(s.unites[-1], func(u): return u.type in ["biche", "cerf", "lapin", "oie", "castor"]) if _choisis("villageois") else _proche(s.unites[0], vill))
		"compteur": return _cadre_de(hud._pastilles[2][2])
		"priorites": return _cadre_de(_bouton("+") if hud.onglet == "repartition" else hud._pastilles[0][2])
		"former":
			if hud.onglet == "former":
				return _cadre_de(_bouton(_nom("villageois")))
			var b := _bouton("Former")
			return _cadre_de(b if b else (_bouton("Fermer") if hud._flottant else _bouton_image("i_fermer")))
		"hutte", "camp", "mur", "porte", "mine", "piege", "obstacle": return _batir(cle())
		"vitesse": return _cadre_de(hud._vitesse)
		"guerriers", "ralliement":
			if cle() == "guerriers" and s.nombre(0, "lance") + s.en_file(0) + s.joueurs[0]["attente"].size() >= 4:
				return _cadre_de(hud._vitesse) if partie.vitesse == 1 else null  # il ne reste qu'à attendre
			if _choisis("camp"):
				return _cadre_de(_bouton(_nom("lance")) if cle() == "guerriers" else _bouton("Ralliement"))
			return _sur(_proche(s.batiments[0], func(b): return b.type == "camp"))
		"cadre": return _cadre_de(hud._cadre) if not hud.cadre else _sur(_proche(s.unites[0], func(u): return u.type == "lance"))
		"marcher": return _troupe()
		"groupe": return _troupe() if partie.choix_militaires().is_empty() else _cadre_de(hud._groupes[0])
		"combat": return _troupe() if partie.choix_militaires().is_empty() else _sur(_proche(s.unites[1], func(_u): return true))
		"consigne":
			if partie.choix_militaires().is_empty():
				return _troupe()
			return _cadre_de(_bouton("Patrouiller") if hud.onglet == "ordres" else _bouton("Consignes")) if hud.visee == "" else null
		"abri", "sortir": return _cadre_de(hud._cloche)
		"evoluer":
			return _cadre_de(_bouton(Donnees.ages[1]["voies"]["a"]["nom"]) if hud.onglet == "evoluer" else hud._age)
		"ameliorer":
			if not _choisis("foyer"):
				return _sur(_proche(s.batiments[0], func(b): return b.type == "foyer"))
			return _cadre_de(_trouver(hud._ameliorations, func(b: Button) -> bool: return b.visible and not b.disabled))
		"pause": return _cadre_de(_bouton_image("i_pause"))
		"marche":
			if hud.onglet == "echange":
				# D'abord ce que l'on donne, puis ce que l'on reçoit
				var l := hud._flottant.find_children("*", "Button", true, false).filter(func(b): return b.text == "" and not b.disabled and b.size.x < 100) if hud._flottant else []
				return null if l.is_empty() else _cadre_de(l[0] if hud._donne < 0 else l[-1])
			return _cadre_de(_bouton("Échanger")) if _choisis("marche") else _sur(_mien("marche"))
		"reparer":
			var b: Entite = s.ents.get(_memo.get("b", 0))
			return _cadre_de(_bouton("Réparer")) if _choisis("hutte") else _sur(b)
		"peche": return _cadre_de(_bouton(_nom("peche"))) if _choisis("port") else _sur(_mien("port"))
		"avion": return _cadre_de(_bouton(_nom("helico"))) if _choisis("aerodrome") else _sur(_mien("aerodrome"))
		"pretre": return _sur(s.ents.get(_memo.get("u", 0))) if _choisis("pretre") else _sur(_proche(s.unites[0], func(u): return u.type == "pretre"))
		"embarquer":
			if _memo.has("parti"):
				return null
			if not partie.choix_militaires().is_empty():
				return _cadre_de(_bouton("Embarquer"))
			return _cadre_de(hud._cadre) if not hud.cadre else _sur(_proche(s.unites[0], func(u): return u.type in ["melee", "tir"]))
		"debarquer":
			if not _choisis("transport"):
				return _sur(_proche(s.unites[0], func(u): return u.type == "transport"))
			return _sur_case(_plage()) if hud.debarquement else _cadre_de(_bouton("Débarquer"))
		"bombarder": return _sur(_proche(s.batiments[1], func(b): return b.type != "tour")) if _choisis("bombardier") else _sur(_proche(s.unites[0], func(u): return u.type == "bombardier"))
		"pirater":
			if hud.tir != 0:
				return _sur(_proche(s.batiments[1], func(b): return b.type == "tour"))
			return _cadre_de(_bouton("Pirater")) if _choisis("serveur") else _sur(_mien("serveur"))
		"impulsion":
			if hud.tir != 0 and hud.iem:
				return _sur(s.ents.get(_memo.get("u", 0)))
			return _cadre_de(_bouton("Impulsion")) if _choisis("serveur") else _sur(_mien("serveur"))
		"charger": return _cadre_de(_bouton("Charger")) if _choisis("silo") else _sur(_mien("silo"))
		"jumeaux": return _sur(_mien("camp"))
		"serie":
			if not _choisis("camp"):
				return _sur(_mien("camp"))
			return _cadre_de(_bouton("Par toucher") if hud.par < 5 else _bouton(_nom("lance")))
		"annuler":
			if not _choisis("camp"):
				return _sur(_mien("camp"))
			return _cadre_de(_trouver(hud._contenu, func(b: Button) -> bool: return b.find_children("*", "Label", true, false).any(func(l): return l.text.begins_with("En file") or "%" in l.text or l.text == "Plus de place")))
		"armee": return _armee()
		"trier":
			if partie.choix_militaires().is_empty():
				return _armee()
			return _cadre_de(_bouton(_nom("tir")))
		"double": return _sur(_proche(s.unites[0], func(u): return u.type == "lance"))
		"retrouver": return _cadre_de(hud._groupes[0])
		"foncer":
			if partie.choix_militaires().is_empty():
				return _armee()
			return _cadre_de(_bouton("Combat : oui")) if hud.combat else null
		"repli": return _armee() if partie.choix_militaires().is_empty() else _cadre_de(_bouton("Repli"))
		"proteger":
			if partie.choix_militaires().is_empty():
				return _armee()
			if hud.visee == "proteger":
				return _sur(_proche(s.unites[0], vill))
			return _cadre_de(_bouton("Protéger") if hud.onglet == "ordres" else _bouton("Consignes"))
		"garnir": return _sur(_mien("tour") if _choisis("villageois") else _proche(s.unites[0], vill))
		"ajouter":
			if partie.monde.selection.any(func(i): return s.ents.has(i) and s.ents[i].joueur == 0):
				return _cadre_de(_bouton_image("i_fermer"))
			var b := _bouton("+1 villageois")
			return _cadre_de(b) if b else _sur(_proche(s.gisements, func(g): return g.type == "arbre" and not s.batiments[0].any(func(x): return s.distance(x, g) < 4500)))
		"tout_reparer":
			if hud.onglet != "batir":
				return _batir("hutte")
			return _cadre_de(_trouver(hud._contenu, func(b: Button) -> bool: return b.find_children("*", "Label", true, false).any(func(l): return l.text.begins_with("Tout réparer"))))
		"mineur": return _cadre_de(_bouton("+1 villageois")) if _choisis("mine") else _sur(_mien("mine"))
		"pont":
			if not partie.tracer_pont:
				return _batir("pont")
			if not partie.levis:
				return _cadre_de(_bouton("Pont-levis : non"))
			return _sur_case(_memo["eau"]) if partie.monde.trace_ok == 0 else _cadre_de(_bouton_image("i_valider"))
		"lever": return _cadre_de(_bouton("Lever")) if _choisis("pont") else _sur(_proche(s.batiments[0], func(b): return b.type == "pont" and b.levis == Ponts.MOBILE))
		"muraille": return _sur(_proche(s.batiments[1], func(b): return b.type == "mur")) if _choisis("siege") else _sur(_proche(s.unites[0], func(u): return u.type == "siege"))
		"epave": return _sur(_proche(s.gisements, func(g): return g.type == "epave") if _choisis("villageois") else _proche(s.unites[0], vill))
		"missile":
			if hud.tir != 0:
				return _sur(_proche(s.batiments[1], func(_b): return true))
			return _cadre_de(_bouton("Lancer")) if _choisis("silo") else _sur(_mien("silo"))
	return null

func _draw() -> void:
	if _cible == null:
		return
	var k := 0.5 + 0.5 * sin(_t * 5.0)
	var r: Rect2 = _cible.grow(4 + 6 * k)
	var b := StyleBoxFlat.new()
	b.draw_center = false
	b.set_border_width_all(5)
	b.border_color = Color(Style.OCRE, 0.65 + 0.35 * k)
	b.set_corner_radius_all(22)
	b.shadow_color = Color(Style.OCRE, 0.25)
	b.shadow_size = 10
	draw_style_box(b, r)
	# Flèche qui rebondit : au-dessus s'il y a la place, sinon en dessous
	var haut := r.position.y > 110
	var y := r.position.y - 14 - 12 * k if haut else r.end.y + 14 + 12 * k
	var s := -1.0 if haut else 1.0
	var c := Vector2(r.get_center().x, y)
	var pts := PackedVector2Array([c, c + Vector2(-20, 26 * s), c + Vector2(-8, 26 * s), c + Vector2(-8, 50 * s), c + Vector2(8, 50 * s), c + Vector2(8, 26 * s), c + Vector2(20, 26 * s)])
	draw_colored_polygon(pts, Style.OCRE)
	pts.append(pts[0])
	draw_polyline(pts, Style.FOND, 3, true)
