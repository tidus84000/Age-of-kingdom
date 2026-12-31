class_name Reseau
extends Node
## Partie entre amis sur le même Wi-Fi (ou le partage de connexion d'un téléphone).
##
## L'hôte rassemble les ordres de chacun et envoie, tour par tour, la même liste à tous.
## Chaque téléphone calcule la partie de son côté : mêmes ordres, même résultat.
## Une empreinte est comparée toutes les 5 secondes ; en cas d'écart, l'hôte renvoie l'état complet.
##
## L'hôte décide seul si l'on joue ou non (`situation`) : pause demandée, joueur absent, décompte de reprise.
## Chaque téléphone a une clé secrète, connue de lui et de l'hôte, qui lui rend sa place quand il revient.

signal salon_change
signal trouve_change
signal debut(sim: Simulation, moi: int)
signal fermee(raison: String)

const PORT := 24680
const PORT_ANNONCE := 24681
const PROTOCOLE := 18
const PLACES := 6
const RETARD_MAX := 40  # tours d'avance tolérés sur le joueur le plus lent
const MUET_MAX := 4.0  # secondes sans nouvelles avant de croire un joueur absent
const DECOMPTE := 3.0
const REESSAI := 6.0
const PATIENCE_ENET := 600000  # un téléphone en veille ne répond plus : ce n'est pas un départ
const FICHIER := "user://reseau.sav"
const FICHIER_VUE := "user://reseau_vue.sav"
const CHAMPS := {  # ordres acceptés d'un autre joueur, et leurs contenus
	"aller": {"ids": TYPE_ARRAY, "x": TYPE_INT, "y": TYPE_INT}, "assaut": {"ids": TYPE_ARRAY, "x": TYPE_INT, "y": TYPE_INT},
	"attaquer": {"ids": TYPE_ARRAY, "cible": TYPE_INT}, "recolter": {"ids": TYPE_ARRAY, "cible": TYPE_INT},
	"renfort": {"cible": TYPE_INT}, "renfort_ressource": {"r": TYPE_INT}, "abriter": {"ids": TYPE_ARRAY, "cible": TYPE_INT},
	"consigne": {"ids": TYPE_ARRAY, "m": TYPE_STRING}, "alerte": {}, "sortir": {"cible": TYPE_INT}, "batir": {"cible": TYPE_INT}, "construire": {"type": TYPE_STRING, "x": TYPE_INT, "y": TYPE_INT},
	"murer": {"cases": TYPE_ARRAY}, "pieger": {"type": TYPE_STRING, "cases": TYPE_ARRAY}, "ponter": {"x": TYPE_INT, "y": TYPE_INT, "axe": TYPE_INT, "levis": TYPE_BOOL}, "moderniser": {"cible": TYPE_INT}, "lever": {"cible": TYPE_INT}, "arreter": {"cible": TYPE_INT}, "former": {"type": TYPE_STRING}, "annuler_attente": {"i": TYPE_INT}, "tout_reparer": {},
	"annuler": {"batiment": TYPE_INT}, "ralliement": {"batiment": TYPE_INT, "x": TYPE_INT, "y": TYPE_INT}, "repartition": {"poids": TYPE_ARRAY},
	"echanger": {"de": TYPE_INT, "vers": TYPE_INT}, "evoluer": {"voie": TYPE_STRING}, "detruire": {"cible": TYPE_INT}, "abandonner": {},
	"annuler_etude": {"tech": TYPE_STRING, "batiment": TYPE_INT}, "rechercher": {"tech": TYPE_STRING, "batiment": TYPE_INT}, "embarquer": {"ids": TYPE_ARRAY, "cibles": TYPE_ARRAY},
	"geste": {"ids": TYPE_ARRAY, "quoi": TYPE_STRING, "x": TYPE_INT, "y": TYPE_INT}, "mode": {"ids": TYPE_ARRAY, "m": TYPE_INT},
	"impulsion": {"batiment": TYPE_INT, "x": TYPE_INT, "y": TYPE_INT}, "charger": {"batiment": TYPE_INT}, "tirer": {"batiment": TYPE_INT, "x": TYPE_INT, "y": TYPE_INT, "cible": TYPE_INT}, "debarquer": {"ids": TYPE_ARRAY, "x": TYPE_INT, "y": TYPE_INT}}

var hote := false
var moi := 0
var en_partie := false
var joueurs: Array = []  # {"id": pair, "nom", "civ"} ; l'hôte est le premier
var reglages := {"taille": 1, "relief": 0, "age": 0, "bots": 0, "niveau": 3, "equipes": 0, "style": 0, "climat": 1, "faune": 1}
var trouves := {}  # adresse -> {"nom", "nb", "vu"}
var tours: Array = []  # reçus de l'hôte, pas encore joués
var nouvel_etat: Simulation = null
var nom := "Joueur"

var _pair: ENetMultiplayerPeer
var _annonce: PacketPeerUDP
var _recherche: PacketPeerUDP
var _t_recherche := 0.0
var _balayage: Array = []
var _ordres: Array = []
var _acquis := {}  # pair -> dernier tour joué
var _prets := {}
var _controles := {}
var _attente_debut: Simulation = null
var _t_debut := 0.0
var _muet := 0.0

var cle := ""  # ce téléphone, pour retrouver sa place
var identifiant := 0  # la partie en cours
var tour_joue := 0
var situation := {"type": "", "qui": ""}  # "" : on joue ; pause, absent, attente, reprise, coupee, salon
var reste_decompte := 0.0
var depuis := 0.0  # secondes passées dans la situation présente
var a_decider := -1  # hôte : le joueur absent depuis trop longtemps
var a_accueillir: Array = []  # hôte : places à qui renvoyer la partie
var reprise := false  # salon d'une partie sauvegardée
var delai_absence := 120.0
var vue := {}  # ce que l'hôte avait exploré, à la reprise
var _garde := {}  # la partie sauvegardée qu'on rouvre
var _cles: Array = []  # hôte : la clé de chaque place
var _vu := {}  # pair -> dernier signe de vie, en ms
var _loin := {}  # place -> vrai si le joueur a prévenu qu'il quittait l'écran
var _absence := {}  # place -> secondes d'absence
var _limite := {}
var _pause_de := ""
var _hote_loin := false
var _fini := false
var _t_signe := 0.0
var _avant := 0
var _rappel := 0
var _adieux: Array = []  # liens qu'on referme dans un instant
var _ip := ""
var _civ := ""
var _t_reessai := 0.0

func _ready() -> void:
	var c := ConfigFile.new()
	c.load("user://reseau.cfg")
	cle = c.get_value("moi", "cle", "")
	if cle == "":
		cle = Crypto.new().generate_random_bytes(16).hex_encode()
		c.set_value("moi", "cle", cle)
		c.save("user://reseau.cfg")

func _process(dt: float) -> void:
	_repondre_annonces()
	_chercher(dt)
	_retenter(dt)
	_refermer(dt)
	if _pair == null:
		return
	# Notre propre téléphone sortait de veille : le silence des autres ne prouve rien
	var ici := Time.get_ticks_msec()
	if ici - _avant > 1500:
		for id in _vu:
			_vu[id] = ici
		_muet = 0.0
	_avant = ici
	_pair.poll()
	_muet += dt
	while _pair != null and _pair.get_available_packet_count() > 0:
		var de := _pair.get_packet_peer()
		_lire(de, _pair.get_packet())
	if _attente_debut:
		_t_debut += dt
		if _prets.size() >= joueurs.filter(func(x): return x["id"] > 1).size() or _t_debut > 25:
			var s := _attente_debut
			_attente_debut = null
			en_partie = true
			tour_joue = s.tour
			for id in _acquis:
				_vu[id] = ici
			debut.emit(s, 0)
	if _pair != null and en_partie:
		_t_signe += dt
		if _t_signe > 1.0:  # signe de vie, même en pause
			_t_signe = 0.0
			_envoyer(0 if hote else 1, ["la", tour_joue])
	depuis += dt
	if hote:
		_gouverner(dt)
	elif situation["type"] == "reprise":
		reste_decompte = maxf(0.0, reste_decompte - dt)
	if _pair != null and not hote:
		if _pair.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED or (en_partie and _muet > (30.0 if situation["type"] in ["absent", "pause"] else 12.0)):
			if en_partie:
				_couper()
			else:
				_perdu("La connexion a été coupée")

# ---------------------------------------------------------------- pause et absences

func on_joue() -> bool:
	return situation["type"] == ""

func terminer() -> void:
	## La partie a un vainqueur : plus rien à attendre de personne.
	_fini = true
	_situer("")
	effacer()

func demander_pause(oui: bool) -> void:
	if hote:
		_pause_de = nom if oui else ""
		if oui:
			_gouverner(0.0)
	else:
		_envoyer(1, ["pause", oui])

func quitter_ecran() -> void:
	## Appel, autre appli : on prévient avant que le téléphone ne nous endorme.
	if _pair == null or not en_partie:
		return
	if hote:
		_hote_loin = true
		_gouverner(0.0)
	else:
		_envoyer(1, ["loin", true])
	_vider()

func revenir() -> void:
	if _pair == null or not en_partie:
		return
	_hote_loin = false
	if not hote:
		_envoyer(1, ["loin", false])

func patienter_encore() -> void:
	if a_decider >= 0:
		_limite[a_decider] = _absence.get(a_decider, 0.0) + delai_absence
		a_decider = -1

func mettre_un_bot(k: int) -> void:
	if k <= 0 or k >= joueurs.size() or joueurs[k].get("bot", false):
		return
	joueurs[k]["bot"] = true
	joueurs[k]["id"] = 0
	a_decider = -1
	_absence.erase(k)
	_limite.erase(k)
	_ordres.append({"t": "relais", "j": k, "niveau": 3})

func _absent(k: int) -> bool:
	if joueurs[k].get("bot", false):
		return false
	var id: int = joueurs[k]["id"]
	return id == 0 or _loin.get(k, false) or Time.get_ticks_msec() - _vu.get(id, 0) > MUET_MAX * 1000

func _gouverner(dt: float) -> void:
	if not en_partie or _fini:
		return
	var absent := -1
	var tardif := -1
	for k in range(1, joueurs.size()):
		if _absent(k):
			_absence[k] = _absence.get(k, 0.0) + dt
			if absent < 0:
				absent = k
			if _absence[k] >= _limite.get(k, delai_absence) and tardif < 0:
				tardif = k
		else:
			_absence.erase(k)
			_limite.erase(k)
	a_decider = tardif
	if _hote_loin:
		_situer("absent", nom)
	elif absent > 0:
		_situer("absent", joueurs[absent]["nom"])
	elif _pause_de != "":
		_situer("pause", _pause_de)
	elif situation["type"] in ["absent", "pause"]:
		_situer("reprise")
	elif situation["type"] == "reprise":
		reste_decompte -= dt
		if reste_decompte <= 0:
			_situer("")
	else:
		# Il est là mais son téléphone calcule moins vite : on l'attend sans cérémonie
		var lent := ""
		for k in range(1, joueurs.size()):
			var id: int = joueurs[k]["id"]
			if id > 0 and tour_joue - _acquis.get(id, 0) > (RETARD_MAX if situation["type"] == "" else RETARD_MAX / 4):
				lent = joueurs[k]["nom"]
				break
		_situer("" if lent == "" else "attente", lent)

func _situer(type: String, qui := "") -> void:
	if situation["type"] == type and situation["qui"] == qui:
		return
	situation = {"type": type, "qui": qui}
	depuis = 0.0
	if type == "reprise":
		reste_decompte = DECOMPTE
	if hote:
		_envoyer(0, ["situation", type, qui])

# ---------------------------------------------------------------- coupure et retour

func _couper() -> void:
	## Le lien est rompu sans adieu : on garde la partie à l'écran et on frappe à la porte.
	_lacher()
	en_partie = false
	_situer("coupee", joueurs[0]["nom"] if not joueurs.is_empty() else "")
	_t_reessai = 0.0

func _retenter(dt: float) -> void:
	if situation["type"] != "coupee":
		return
	_t_reessai -= dt
	if _t_reessai <= 0:
		_t_reessai = REESSAI
		_lacher()
		_connecter()

func _refermer(dt: float) -> void:
	for x in _adieux:
		x[0].poll()
		x[1] -= dt
		if x[1] <= 0:
			x[0].close()
	_adieux = _adieux.filter(func(x): return x[1] > 0)

func _lacher() -> void:
	if _pair:
		var p := _pair
		_pair = null
		p.close()

func _vider() -> void:
	## Fait partir tout de suite ce qui attend.
	if _pair and _pair.host:
		_pair.host.flush()

# ---------------------------------------------------------------- sauvegarde

func enregistrer(s: Simulation, p_vue: Dictionary) -> void:
	## L'hôte garde la partie entière ; un invité, seulement ce qu'il a exploré.
	if _fini or identifiant == 0:
		return
	if hote:
		var gens := []
		for k in joueurs.size():
			gens.append({"nom": joueurs[k]["nom"], "civ": joueurs[k]["civ"], "cle": _cles[k]})
		_ecrire(FICHIER, {"id": identifiant, "sim": s.sauver(), "gens": gens, "reglages": reglages, "vue": p_vue, "date": Time.get_unix_time_from_system()})
	else:
		_ecrire(FICHIER_VUE, {"id": identifiant, "vue": p_vue})

func effacer() -> void:
	DirAccess.remove_absolute(FICHIER if hote else FICHIER_VUE)

static func _ecrire(chemin: String, d: Dictionary) -> void:
	# On écrit à côté puis on remplace : une coupure ne détruit pas la partie
	var f := FileAccess.open(chemin + ".tmp", FileAccess.WRITE)
	if f:
		f.store_var(d)
		f.close()
		DirAccess.rename_absolute(chemin + ".tmp", chemin)

static func lire(chemin := FICHIER) -> Dictionary:
	var f := FileAccess.open(chemin, FileAccess.READ)
	if f == null:
		return {}
	var d = f.get_var()
	return d if d is Dictionary and d.has("id") else {}

static func resume_garde() -> Dictionary:
	## La partie à plusieurs qu'on peut rouvrir : {"noms", "jour"}, ou rien.
	var d := lire()
	if d.is_empty() or not d.get("gens") is Array or d["sim"].get("version", 0) != Simulation.VERSION:
		return {}
	var t := Time.get_datetime_dict_from_unix_time(int(d["date"]) + Time.get_time_zone_from_system()["bias"] * 60)
	return {"noms": d["gens"].slice(1).map(func(x): return x["nom"]), "jour": "%02d/%02d à %dh%02d" % [t["day"], t["month"], t["hour"], t["minute"]], "minutes": int(d["sim"]["tour"]) / 600}

func reprendre_garde(p_nom: String) -> bool:
	## L'hôte rouvre la partie : chacun retrouvera sa place en se connectant.
	var d := lire()
	if d.is_empty() or Simulation.charger(d["sim"]) == null or not heberger(p_nom, d["gens"][0]["civ"]):
		return false
	reprise = true
	_garde = d
	reglages = d["reglages"]
	identifiant = d["id"]
	joueurs = []
	_cles = []
	for k in d["gens"].size():
		var x: Dictionary = d["gens"][k]
		joueurs.append({"id": 1 if k == 0 else 0, "nom": p_nom if k == 0 else x["nom"], "civ": x["civ"]})
		_cles.append(x["cle"])
	return true

func _place(p_cle: String, p_nom: String) -> int:
	## La place de celui qui frappe. Sans sa clé (téléphone changé), son nom suffit si la place est vide.
	for k in range(1, joueurs.size()):
		if _cles[k] == p_cle:
			return k
	for k in range(1, joueurs.size()):
		if joueurs[k]["id"] == 0 and joueurs[k]["nom"].to_lower() == p_nom.to_lower():
			return k
	return -1

func _asseoir(k: int, de: int, p_cle: String) -> void:
	var ancien: int = joueurs[k]["id"]
	joueurs[k]["id"] = de
	_cles[k] = p_cle
	_loin.erase(k)
	if ancien > 0 and ancien != de:
		_acquis.erase(ancien)
		_vu.erase(ancien)
		_pair.disconnect_peer(ancien)
	_vu[de] = Time.get_ticks_msec()
	_acquis[de] = tour_joue

func accueillir(s: Simulation) -> void:
	## Rend la partie, là où elle en est, à ceux qui sont revenus.
	for k in a_accueillir:
		var id: int = joueurs[k]["id"]
		if id <= 0:
			continue
		if joueurs[k].get("bot", false) or s.joueurs[k]["niveau"] > 0:
			joueurs[k].erase("bot")
			_ordres.append({"t": "retour", "j": k})
		_envoyer(id, ["debut", k, s.sauver(), identifiant])
		_envoyer(id, ["situation", situation["type"], situation["qui"]])
		_acquis[id] = s.tour
		_vu[id] = Time.get_ticks_msec()
		_diffuser_salon()
	a_accueillir.clear()

# ---------------------------------------------------------------- se trouver

func chercher() -> void:
	trouves.clear()
	_recherche = PacketPeerUDP.new()
	_recherche.set_broadcast_enabled(true)
	_recherche.bind(0)
	_t_recherche = 0.0

func ne_plus_chercher() -> void:
	if _recherche:
		_recherche.close()
	_recherche = null
	_balayage.clear()

static func adresses() -> Array:
	return Array(IP.get_local_addresses()).filter(func(a): return a.count(".") == 3 and (a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.get_slice(".", 1)) in range(16, 32))))

func _chercher(dt: float) -> void:
	if _recherche == null:
		return
	_t_recherche -= dt
	if _t_recherche <= 0:
		_t_recherche = 3.0
		_balayage = ["255.255.255.255", "127.0.0.1"]
		# Certains téléphones bloquent la diffusion : on demande aussi à chaque adresse du réseau
		for a in adresses():
			var base: String = a.substr(0, a.rfind(".") + 1)
			for i in range(1, 255):
				_balayage.append(base + str(i))
	for i in mini(24, _balayage.size()):
		if _recherche.set_dest_address(_balayage.pop_front(), PORT_ANNONCE) == OK:
			_recherche.put_packet("AOK?".to_utf8_buffer())
	var change := false
	while _recherche.get_available_packet_count() > 0:
		var p := _recherche.get_packet().get_string_from_utf8()
		var ip := _recherche.get_packet_ip()
		if p.begins_with("AOK!"):
			var x := p.substr(4).split("|")
			if x.size() == 5 and int(x[0]) == PROTOCOLE:
				change = change or not trouves.has(ip) or trouves[ip]["nb"] != int(x[1]) or trouves[ip]["etat"] != int(x[2])
				trouves[ip] = {"nom": x[4].left(20), "nb": int(x[1]), "etat": int(x[2]), "id": int(x[3]), "vu": Time.get_ticks_msec()}
	for ip in trouves.keys():
		if Time.get_ticks_msec() - trouves[ip]["vu"] > 9000:
			trouves.erase(ip)
			change = true
	if change:
		trouve_change.emit()

func _repondre_annonces() -> void:
	if _annonce == null:
		return
	while _annonce.get_available_packet_count() > 0:
		if _annonce.get_packet().get_string_from_utf8() == "AOK?" and (en_partie or reprise or joueurs.size() < PLACES):
			_annonce.set_dest_address(_annonce.get_packet_ip(), _annonce.get_packet_port())
			_annonce.put_packet(("AOK!%d|%d|%d|%d|%s" % [PROTOCOLE, joueurs.filter(func(x): return x["id"] > 0).size(), 1 if en_partie or _attente_debut else (2 if reprise else 0), identifiant, nom.replace("|", " ")]).to_utf8_buffer())

# ---------------------------------------------------------------- salon

func heberger(p_nom: String, civ: String) -> bool:
	fermer()
	_refermer(9.0)  # la porte doit être libre
	nom = p_nom
	_pair = ENetMultiplayerPeer.new()
	if _pair.create_server(PORT, PLACES + 4) != OK:
		_pair = null
		return false
	hote = true
	moi = 0
	joueurs = [{"id": 1, "nom": nom, "civ": civ}]
	_cles = [cle]
	_annonce = PacketPeerUDP.new()
	if _annonce.bind(PORT_ANNONCE) != OK:
		_annonce = null  # on pourra encore rejoindre avec l'adresse
	var p := _pair
	p.peer_disconnected.connect(func(id):
		if _pair == p:
			_parti(id))
	p.peer_connected.connect(_patience)
	return true

func _patience(id: int) -> void:
	var x := _pair.get_peer(id) if _pair else null
	if x:
		x.set_timeout(0, PATIENCE_ENET, PATIENCE_ENET)

func rejoindre(ip: String, p_nom: String, civ: String) -> bool:
	fermer()
	nom = p_nom
	hote = false
	_ip = ip
	_civ = civ
	return _connecter()

func _connecter() -> bool:
	var p := ENetMultiplayerPeer.new()
	if p.create_client(_ip, PORT) != OK:
		return false
	_pair = p
	_muet = 0.0
	p.peer_connected.connect(func(id):
		if _pair == p:
			_patience(id)
			_envoyer(1, ["bonjour", PROTOCOLE, nom, _civ, cle]))
	return true

func fermer() -> void:
	ne_plus_chercher()
	if _annonce:
		_annonce.close()
	_annonce = null
	if _pair and en_partie and not _fini:
		# Un vrai départ se dit ; sans ce mot, les autres croiraient à une coupure
		_envoyer(0 if hote else 1, ["fin", nom] if hote else ["adieu"])
		_vider()
		_adieux.append([_pair, 0.6])  # fermé trop vite, le lien emporterait le message avec lui
		_pair = null
	_lacher()
	joueurs = []
	_cles = []
	_vu.clear()
	_loin.clear()
	_absence.clear()
	_limite.clear()
	a_accueillir.clear()
	a_resynchroniser.clear()
	a_decider = -1
	situation = {"type": "", "qui": ""}
	_pause_de = ""
	_hote_loin = false
	_fini = false
	reprise = false
	_garde = {}
	vue = {}
	identifiant = 0
	tour_joue = 0
	tours.clear()
	_ordres.clear()
	_acquis.clear()
	_prets.clear()
	_controles.clear()
	nouvel_etat = null
	_attente_debut = null
	en_partie = false
	hote = false

func _perdu(raison: String) -> void:
	if _pair == null and situation["type"] != "coupee":
		return
	en_partie = false  # inutile de dire adieu à qui n'est plus là
	fermer()
	fermee.emit(raison)

func _parti(id: int) -> void:
	_prets.erase(id)
	_acquis.erase(id)
	_vu.erase(id)
	for k in joueurs.size():
		if joueurs[k]["id"] == id:
			if en_partie or _attente_debut or reprise:
				joueurs[k]["id"] = 0  # sa place l'attend
				if not en_partie:
					_diffuser_salon()
			else:
				joueurs.remove_at(k)
				_cles.remove_at(k)
				_diffuser_salon()
			salon_change.emit()
			return

func changer_civ(civ: String) -> void:
	if hote:
		joueurs[0]["civ"] = civ
		_diffuser_salon()
	else:
		_envoyer(1, ["civ", civ])

func changer_reglage(cle: String, v: int) -> void:
	reglages[cle] = v
	_diffuser_salon()

func _diffuser_salon() -> void:
	_envoyer(0, ["salon", joueurs, reglages])
	salon_change.emit()

func lancer() -> void:
	## L'hôte crée la partie, ou rouvre celle qu'il avait gardée, et en envoie une copie à chacun.
	if reprise:
		vue = _garde["vue"]
		for k in range(1, joueurs.size()):
			var tenu_par_un_bot: bool = _garde["sim"]["joueurs"][k]["niveau"] > 0
			if joueurs[k]["id"] == 0:
				joueurs[k]["bot"] = true
				if not tenu_par_un_bot:
					_ordres.append({"t": "relais", "j": k, "niveau": 3})
			elif tenu_par_un_bot:
				_ordres.append({"t": "retour", "j": k})
		_distribuer(_garde["sim"])
		return
	var camps := []
	var ensemble: bool = reglages["equipes"] == 1
	for k in joueurs.size():
		camps.append({"civ": joueurs[k]["civ"], "niveau": 0, "equipe": 0 if ensemble else k})
	var civs: Array = Donnees.civilisations.keys()
	civs.shuffle()
	var nb: int = maxi(reglages["bots"], 1 if ensemble or joueurs.size() < 2 else 0)
	for i in mini(nb, PLACES - joueurs.size()):
		camps.append({"civ": civs[i], "niveau": reglages["niveau"], "style": Menu.caractere(reglages["style"]), "equipe": 1 if ensemble else joueurs.size() + i})
	var taille: int = maxi(reglages["taille"], [0, 0, 0, 1, 2, 2, 3][camps.size()])
	var o := {"taille": Carte.TAILLES[Carte.TAILLES.keys()[taille]], "age": reglages["age"], "apres": Campagne.terminee(), "relief": Menu.CARTES[reglages["relief"]], "climat": reglages["climat"], "faune": reglages["faune"]}
	var etat := Simulation.nouvelle(randi() % 1000000, camps, o).sauver()
	identifiant = randi() + 1
	_distribuer(etat)

func _distribuer(etat: Dictionary) -> void:
	_prets.clear()
	for k in range(1, joueurs.size()):
		if joueurs[k]["id"] > 0:
			_envoyer(joueurs[k]["id"], ["debut", k, etat, identifiant])
			_acquis[joueurs[k]["id"]] = etat["tour"]
	_t_debut = 0.0
	# L'hôte part lui aussi de la copie : tout le monde a exactement le même point de départ
	_attente_debut = Simulation.charger(etat)

# ---------------------------------------------------------------- pendant la partie

func ordre(c: Dictionary) -> void:
	if hote:
		c["j"] = moi
		_ordres.append(c)
	else:
		_envoyer(1, ["ordre", c])

func composer_tour(tour: int) -> Array:
	## Hôte : les ordres du prochain tour, envoyés à tous avant d'être joués.
	var l := _ordres
	_ordres = []
	_envoyer(0, ["tour", tour, l])
	return l

func apres_tour(s: Simulation) -> void:
	tour_joue = s.tour
	if s.tour % 50 == 0:
		if hote:
			_controles[s.tour] = s.controle()
			_controles.erase(s.tour - 1000)
		else:
			_envoyer(1, ["controle", s.tour, s.controle()])
	elif s.tour % 10 == 0 and not hote:
		_envoyer(1, ["joue", s.tour])

func renvoyer_etat(id: int, s: Simulation) -> void:
	_envoyer(id, ["etat", s.sauver()])

var a_resynchroniser: Array = []

static func valide(c) -> bool:
	## Un ordre reçu d'un autre téléphone doit avoir exactement la forme attendue.
	if not c is Dictionary or not c.get("t") is String or not CHAMPS.has(c["t"]):
		return false
	var modele: Dictionary = CHAMPS[c["t"]]
	for k in modele:
		if typeof(c.get(k)) != modele[k]:
			return false
	for k in ["ids", "cibles", "batiments"]:
		if c.has(k) and (not c[k] is Array or c[k].size() > 400 or c[k].any(func(i): return not i is int)):
			return false
	for k in ["batiment", "cible", "x", "y", "nombre"]:
		if c.has(k) and not c[k] is int:
			return false
	if c.has("cases") and (not c["cases"] is Array or c["cases"].size() > 80 or c["cases"].any(func(p): return not p is Vector2i)):
		return false
	if c.has("poids") and (c["poids"].size() != 6 or c["poids"].any(func(p): return not p is int or p < 0 or p > 20)):
		return false
	for k in ["r", "de", "vers"]:
		if c.has(k) and (not c[k] is int or c[k] < 0 or c[k] > 5):
			return false
	if c["t"] == "former" and (not Donnees.unites.has(c["type"]) or c["type"] == "heros" or Simulation.est_animal(c["type"])):
		return false
	return true

# ---------------------------------------------------------------- paquets

func _envoyer(id: int, m: Array) -> void:
	if _pair == null or _pair.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if id == 0 and joueurs.size() < 2:
		return
	var o := var_to_bytes(m)
	var gros := o.size() > 1200
	var p := PackedByteArray([1 if gros else 0])
	if gros:
		p.resize(5)
		p.encode_u32(1, o.size())
		o = o.compress(FileAccess.COMPRESSION_DEFLATE)
	p.append_array(o)
	_pair.set_target_peer(id)
	_pair.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
	_pair.put_packet(p)

func _lire(de: int, p: PackedByteArray) -> void:
	if p.size() < 5:
		return
	var o := p.slice(1)
	if p[0] == 1:
		var taille := p.decode_u32(1)
		if taille > 20000000 or hote:
			return  # l'hôte n'attend jamais de gros paquet
		o = p.slice(5).decompress(taille, FileAccess.COMPRESSION_DEFLATE)
	var m = bytes_to_var(o)
	if not m is Array or m.is_empty() or not m[0] is String:
		return
	_muet = 0.0
	if hote:
		_vu[de] = Time.get_ticks_msec()
		_lire_hote(de, m)
	else:
		_lire_client(m)

func _lire_hote(de: int, m: Array) -> void:
	var k := -1
	for i in joueurs.size():
		if joueurs[i]["id"] == de:
			k = i
	if k < 0 and en_partie and m[0] != "bonjour":
		# Un bot a pris sa place pendant son silence : qu'il se présente à nouveau
		if Time.get_ticks_msec() - _rappel > 2000:
			_rappel = Time.get_ticks_msec()
			_envoyer(de, ["place"])
		return
	match m[0]:
		"bonjour":
			if k >= 0 or m.size() < 4 or not m[2] is String or not m[3] is String:
				return
			if not m[1] is int or m[1] != PROTOCOLE or m.size() != 5 or not m[4] is String or m[4].length() < 8 or m[4].length() > 64:
				_envoyer(de, ["refus", "Vous n'avez pas la même version du jeu"])
				return
			if en_partie or _attente_debut or reprise:
				var p := _place(m[4], m[2].strip_edges().left(14))
				if p < 0 or _attente_debut:
					_envoyer(de, ["refus", "Cette partie a commencé sans toi" if p < 0 else "La partie se lance : réessaie dans un instant"])
					return
				_asseoir(p, de, m[4])
				if en_partie:
					a_accueillir.append(p)
				else:
					_diffuser_salon()
				return
			if joueurs.size() >= PLACES:
				_envoyer(de, ["refus", "La partie est pleine"])
				return
			var libre: String = m[2].strip_edges().left(14)
			joueurs.append({"id": de, "nom": libre if libre != "" else "Invité", "civ": m[3] if Donnees.civilisations.has(m[3]) else "europe"})
			_cles.append(m[4])
			_diffuser_salon()
		"civ":
			if k > 0 and m.size() == 2 and m[1] is String and Donnees.civilisations.has(m[1]) and not en_partie and not reprise:
				joueurs[k]["civ"] = m[1]
				_diffuser_salon()
		"pret":
			_prets[de] = true
		"la":
			if k > 0 and m.size() == 2 and m[1] is int:
				_acquis[de] = m[1]
		"pause":
			if k > 0 and m.size() == 2 and m[1] is bool:
				_pause_de = joueurs[k]["nom"] if m[1] else ""
		"loin":
			if k > 0 and m.size() == 2 and m[1] is bool:
				_loin[k] = m[1]
		"adieu":
			if k > 0 and en_partie:
				mettre_un_bot(k)
		"ordre":
			if k > 0 and en_partie and m.size() == 2 and valide(m[1]) and _ordres.size() < 300:
				m[1]["j"] = k  # on ne commande que son propre camp
				_ordres.append(m[1])
		"joue", "controle":
			if k > 0 and m.size() >= 2 and m[1] is int:
				_acquis[de] = m[1]
				if m[0] == "controle" and m.size() == 3 and _controles.has(m[1]) and _controles[m[1]] != m[2] and not de in a_resynchroniser:
					a_resynchroniser.append(de)

func _lire_client(m: Array) -> void:
	match m[0]:
		"refus":
			_perdu(m[1])
		"salon":
			joueurs = m[1]
			reglages = m[2]
			for k in joueurs.size():
				if joueurs[k]["id"] == _pair.get_unique_id():
					moi = k
			if situation["type"] == "coupee":
				_situer("salon", joueurs[0]["nom"])  # l'hôte a rouvert la partie, on attend qu'il la lance
			salon_change.emit()
		"debut":
			moi = m[1]
			tours.clear()
			var s := Simulation.charger(m[2])
			if s == null:
				_perdu("Les deux jeux n'ont pas la même version")
				return
			en_partie = true
			identifiant = m[3]
			tour_joue = s.tour
			situation = {"type": "", "qui": ""}
			var g := lire(FICHIER_VUE)
			vue = g["vue"] if g.get("id", 0) == identifiant and g.has("vue") else {}
			_envoyer(1, ["pret"])
			debut.emit(s, moi)
		"tour":
			tours.append([m[1], m[2]])
		"situation":
			_situer(m[1], m[2])
		"place":
			_envoyer(1, ["bonjour", PROTOCOLE, nom, _civ, cle])
		"fin":
			_perdu("%s a quitté la partie" % m[1])
		"etat":
			tours.clear()
			nouvel_etat = Simulation.charger(m[1])
