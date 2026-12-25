class_name Didacticiel
extends Control
## Leçons jouées : un panneau explique, un repère montre quoi toucher, et l'on
## avance quand le joueur a vraiment fait le geste. L'étape vit dans `sim.mission`.

const CHAPITRES := [["La carte", "Se déplacer et regarder", "i_cadre"], ["Les villageois", "Choisir, récolter, chasser", "i_ouvrier"], ["Le village", "Former et construire", "i_batir"],
	["L'armée", "Commander et défendre", "i_armee"], ["Grandir", "Âges, améliorations, murs", "i_evoluer"]]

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
	[4, "ameliorer", "Améliorer", "Touche ton bâtiment principal, puis Améliorer, et lance une recherche. Beaucoup de bâtiments ont les leurs."],
	[4, "mur", "Tracer un mur", "Touche Construire, puis {mur}, et trace une ligne du doigt. Valide avec la coche."],
	[4, "porte", "Ouvrir une porte", "Touche Terminé, puis Construire, puis {porte}, et pose-la sur le mur. Seuls les tiens peuvent passer."],
	[4, "pause", "Pause et sauvegarde", "Le bouton pause, en haut à droite, permet de souffler, de régler le son et de sauvegarder. Touche-le."],
]

const RESERVES := {"former": [200, 0, 0], "hutte": [150, 250, 100], "camp": [150, 350, 200], "guerriers": [400, 350, 150], "evoluer": [800, 400, 300], "ameliorer": [600, 500, 400], "mur": [300, 400, 500], "porte": [200, 300, 300]}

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
var _cible = null  # Rect2 à l'écran, ou nul

static func premiere(chapitre: int) -> int:
	for i in LECONS.size():
		if LECONS[i][0] == chapitre:
			return i
	return 0

static func partie_neuve(chapitre: int, civ: String) -> Simulation:
	## Une partie prête pour ce chapitre : on n'a pas à refaire les précédents.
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
	_barre.max_value = LECONS.size()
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
	_suivi.text = "%s   %d / %d" % [CHAPITRES[l[0]][0], rang() + 1, LECONS.size()]
	_titre.text = l[2]
	var t: String = l[3]
	for x in ["hutte", "camp", "lance", "foyer", "mur", "porte"]:
		t = t.replace("{%s}" % x, _nom(x))
	_texte.text = t
	_barre.value = rang()
	_panneau.reset_size()
	if l[0] == 3 and rang() > premiere(3) + 1 and partie.guerriers().size() < 4:
		_renfort(4 - partie.guerriers().size())
	match l[1]:
		"choisir", "cadre", "guerriers", "former", "hutte", "camp", "ameliorer", "mur":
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

func _renfort(n: int) -> void:
	Mission._garnison(partie.sim, 0, partie.sim.departs[0] + Vector2i(1, 4), {"lance": n}, false)

func _suivante() -> void:
	if rang() + 1 >= LECONS.size():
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
	var v := hud._fenetre("Tu es prêt !")
	v.custom_minimum_size.x = 620
	var t := Style.etiquette("Tu connais toutes les commandes. Ama compte sur toi : la campagne commence avec elle, au coin du feu.", 21)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	v.add_child(Style.bouton("Commencer la campagne", func(): partie.mission_suivante.emit(0), Vector2(0, 76), true))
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
	return false

func _reussir() -> void:
	if _reussie > 0:
		return
	_reussie = 1.1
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
	var p: Vector2 = partie.monde.position + partie.monde.pos(e) * partie.zoom
	var ecran := Rect2(Vector2.ZERO, partie.taille_ecran())
	if e.id != _montree:
		# Nouvelle chose à montrer : la vue y glisse si le doigt ne peut pas l'atteindre
		_montree = e.id
		var libre := Rect2(480, 130, ecran.size.x - 480 - 260, ecran.size.y - 130 - 220)
		if not libre.has_point(p):
			_vers = partie.monde.pos(e) - (libre.get_center() - ecran.size / 2) / partie.zoom
	var r := (30.0 if e.genre != Entite.BATIMENT else 46.0 * e.taille) * partie.zoom
	var t := partie.taille_ecran()
	p = p.clamp(Vector2(60, 90), t - Vector2(120, 170))
	return Rect2(p - Vector2(r, r * 1.2), Vector2(r * 2, r * 2))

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
	if not partie.monde.fantome.is_empty() or (type == "mur" and partie.tracer_mur):
		if type == "mur" and partie.monde.trace.is_empty():
			return null
		return _cadre_de(_bouton_image("i_valider"))
	if partie.tracer_mur:
		return _cadre_de(_bouton("Terminé"))
	if hud.onglet == "batir":
		return _cadre_de(_bouton(_nom(type)))
	var b := _bouton("Construire")
	return _cadre_de(b if b else _bouton_image("i_fermer"))

func _troupe():
	## Pour les leçons qui demandent une troupe déjà choisie.
	return _cadre_de(hud._cadre if not hud.cadre else null) if partie.choix_militaires().is_empty() else null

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
		"hutte", "camp", "mur", "porte": return _batir(cle())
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
			if hud.onglet == "ameliorer":
				return _cadre_de(_trouver(hud._flottant, func(b: Button) -> bool: return b.text == "" and not b.disabled) if hud._flottant else null)
			return _cadre_de(_trouver(hud, func(b: Button) -> bool: return b.find_children("*", "Label", true, false).any(func(l): return l.text.begins_with("Améliorer"))))
		"pause": return _cadre_de(_bouton_image("i_pause"))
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
