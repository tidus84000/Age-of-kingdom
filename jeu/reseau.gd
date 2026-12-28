class_name Reseau
extends Node
## Partie entre amis sur le même Wi-Fi (ou le partage de connexion d'un téléphone).
##
## L'hôte rassemble les ordres de chacun et envoie, tour par tour, la même liste à tous.
## Chaque téléphone calcule la partie de son côté : mêmes ordres, même résultat.
## Une empreinte est comparée toutes les 5 secondes ; en cas d'écart, l'hôte renvoie l'état complet.

signal salon_change
signal trouve_change
signal debut(sim: Simulation, moi: int)
signal fermee(raison: String)

const PORT := 24680
const PORT_ANNONCE := 24681
const PROTOCOLE := 13
const PLACES := 6
const RETARD_MAX := 40  # tours d'avance tolérés sur le joueur le plus lent
const CHAMPS := {  # ordres acceptés d'un autre joueur, et leurs contenus
	"aller": {"ids": TYPE_ARRAY, "x": TYPE_INT, "y": TYPE_INT}, "assaut": {"ids": TYPE_ARRAY, "x": TYPE_INT, "y": TYPE_INT},
	"attaquer": {"ids": TYPE_ARRAY, "cible": TYPE_INT}, "recolter": {"ids": TYPE_ARRAY, "cible": TYPE_INT},
	"renfort": {"cible": TYPE_INT}, "renfort_ressource": {"r": TYPE_INT}, "abriter": {"ids": TYPE_ARRAY, "cible": TYPE_INT},
	"consigne": {"ids": TYPE_ARRAY, "m": TYPE_STRING}, "alerte": {}, "sortir": {"cible": TYPE_INT}, "batir": {"cible": TYPE_INT}, "construire": {"type": TYPE_STRING, "x": TYPE_INT, "y": TYPE_INT},
	"murer": {"cases": TYPE_ARRAY}, "pieger": {"type": TYPE_STRING, "cases": TYPE_ARRAY}, "ponter": {"x": TYPE_INT, "y": TYPE_INT, "axe": TYPE_INT, "levis": TYPE_BOOL}, "moderniser": {"cible": TYPE_INT}, "lever": {"cible": TYPE_INT}, "former": {"type": TYPE_STRING}, "annuler_attente": {"i": TYPE_INT}, "tout_reparer": {},
	"annuler": {"batiment": TYPE_INT}, "ralliement": {"batiment": TYPE_INT, "x": TYPE_INT, "y": TYPE_INT}, "repartition": {"poids": TYPE_ARRAY},
	"echanger": {"de": TYPE_INT, "vers": TYPE_INT}, "evoluer": {"voie": TYPE_STRING}, "detruire": {"cible": TYPE_INT}, "abandonner": {},
	"annuler_etude": {"tech": TYPE_STRING, "batiment": TYPE_INT}, "rechercher": {"tech": TYPE_STRING, "batiment": TYPE_INT}, "embarquer": {"ids": TYPE_ARRAY, "cibles": TYPE_ARRAY},
	"tirer": {"batiment": TYPE_INT, "x": TYPE_INT, "y": TYPE_INT, "cible": TYPE_INT}, "debarquer": {"ids": TYPE_ARRAY, "x": TYPE_INT, "y": TYPE_INT}}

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

func _process(dt: float) -> void:
	_repondre_annonces()
	_chercher(dt)
	if _pair == null:
		return
	_pair.poll()
	_muet += dt
	while _pair != null and _pair.get_available_packet_count() > 0:
		var de := _pair.get_packet_peer()
		_lire(de, _pair.get_packet())
	if _attente_debut:
		_t_debut += dt
		if _prets.size() >= joueurs.size() - 1 or _t_debut > 25:
			var s := _attente_debut
			_attente_debut = null
			en_partie = true
			debut.emit(s, 0)
	if _pair != null and not hote and _pair.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		_perdu("La connexion a été coupée")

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
			if x.size() == 3 and int(x[0]) == PROTOCOLE:
				change = change or not trouves.has(ip) or trouves[ip]["nb"] != int(x[1])
				trouves[ip] = {"nom": x[2].left(20), "nb": int(x[1]), "vu": Time.get_ticks_msec()}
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
		if _annonce.get_packet().get_string_from_utf8() == "AOK?" and not en_partie and joueurs.size() < PLACES:
			_annonce.set_dest_address(_annonce.get_packet_ip(), _annonce.get_packet_port())
			_annonce.put_packet(("AOK!%d|%d|%s" % [PROTOCOLE, joueurs.size(), nom.replace("|", " ")]).to_utf8_buffer())

# ---------------------------------------------------------------- salon

func heberger(p_nom: String, civ: String) -> bool:
	fermer()
	nom = p_nom
	_pair = ENetMultiplayerPeer.new()
	if _pair.create_server(PORT, PLACES - 1) != OK:
		_pair = null
		return false
	hote = true
	moi = 0
	joueurs = [{"id": 1, "nom": nom, "civ": civ}]
	_annonce = PacketPeerUDP.new()
	if _annonce.bind(PORT_ANNONCE) != OK:
		_annonce = null  # on pourra encore rejoindre avec l'adresse
	_pair.peer_disconnected.connect(_parti)
	return true

func rejoindre(ip: String, p_nom: String, civ: String) -> bool:
	fermer()
	nom = p_nom
	hote = false
	_pair = ENetMultiplayerPeer.new()
	if _pair.create_client(ip, PORT) != OK:
		_pair = null
		return false
	_pair.peer_connected.connect(func(_id): _envoyer(1, ["bonjour", PROTOCOLE, nom, civ]))
	_pair.peer_disconnected.connect(func(_id): _perdu("L'hôte a quitté la partie"))
	return true

func fermer() -> void:
	ne_plus_chercher()
	if _annonce:
		_annonce.close()
	_annonce = null
	if _pair:
		var p := _pair
		_pair = null
		p.close()
	joueurs = []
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
	if _pair == null:
		return
	fermer()
	fermee.emit(raison)

func _parti(id: int) -> void:
	_prets.erase(id)
	_acquis.erase(id)
	for k in joueurs.size():
		if joueurs[k]["id"] == id:
			if en_partie or _attente_debut:
				joueurs[k]["id"] = 0
				_ordres.append({"t": "relais", "j": k, "niveau": 3})
			else:
				joueurs.remove_at(k)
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
	## L'hôte crée la partie et en envoie une copie à chacun.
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
	var o := {"taille": Carte.TAILLES[Carte.TAILLES.keys()[taille]], "age": reglages["age"], "relief": Menu.CARTES[reglages["relief"]], "climat": reglages["climat"], "faune": reglages["faune"]}
	var etat := Simulation.nouvelle(randi() % 1000000, camps, o).sauver()
	_prets.clear()
	for k in range(1, joueurs.size()):
		_envoyer(joueurs[k]["id"], ["debut", k, etat])
		_acquis[joueurs[k]["id"]] = 0
	_pair.refuse_new_connections = true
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
	if s.tour % 50 == 0:
		if hote:
			_controles[s.tour] = s.controle()
			_controles.erase(s.tour - 1000)
		else:
			_envoyer(1, ["controle", s.tour, s.controle()])
	elif s.tour % 10 == 0 and not hote:
		_envoyer(1, ["joue", s.tour])

func attend(tour: int) -> String:
	## Qui fait attendre la partie ? "" si personne.
	if hote:
		for k in range(1, joueurs.size()):
			var id: int = joueurs[k]["id"]
			if id > 0 and tour - _acquis.get(id, 0) > RETARD_MAX:
				return joueurs[k]["nom"]
		return ""
	return joueurs[0]["nom"] if _muet > 1.5 and not joueurs.is_empty() else ""

func exclure_lents(tour: int) -> void:
	for k in range(1, joueurs.size()):
		var id: int = joueurs[k]["id"]
		if id > 0 and tour - _acquis.get(id, 0) > RETARD_MAX:
			_pair.disconnect_peer(id)
			_parti(id)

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
		_lire_hote(de, m)
	else:
		_lire_client(m)

func _lire_hote(de: int, m: Array) -> void:
	var k := -1
	for i in joueurs.size():
		if joueurs[i]["id"] == de:
			k = i
	match m[0]:
		"bonjour":
			if k >= 0 or m.size() != 4 or not m[2] is String or not m[3] is String:
				return
			if not m[1] is int or m[1] != PROTOCOLE or en_partie or _attente_debut or joueurs.size() >= PLACES:
				_envoyer(de, ["refus", "Partie pleine, déjà commencée, ou version du jeu différente"])
				return
			var libre: String = m[2].strip_edges().left(14)
			joueurs.append({"id": de, "nom": libre if libre != "" else "Invité", "civ": m[3] if Donnees.civilisations.has(m[3]) else "europe"})
			_diffuser_salon()
		"civ":
			if k > 0 and m.size() == 2 and m[1] is String and Donnees.civilisations.has(m[1]) and not en_partie:
				joueurs[k]["civ"] = m[1]
				_diffuser_salon()
		"pret":
			_prets[de] = true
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
			salon_change.emit()
		"debut":
			moi = m[1]
			tours.clear()
			var s := Simulation.charger(m[2])
			if s == null:
				_perdu("Les deux jeux n'ont pas la même version")
				return
			en_partie = true
			_envoyer(1, ["pret"])
			debut.emit(s, moi)
		"tour":
			tours.append([m[1], m[2]])
		"etat":
			tours.clear()
			nouvel_etat = Simulation.charger(m[1])
