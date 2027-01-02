class_name Entite
extends RefCounted
## Unité, bâtiment ou gisement. Positions en millièmes de case (entiers).

enum { UNITE, BATIMENT, GISEMENT }
enum { REPOS, MARCHE, ASSAUT, ATTAQUE, VERS_GISEMENT, RECOLTE, RAPPORTE, VERS_CHANTIER, CONSTRUIT, VERS_ABRI, ABRITE, EMBARQUE, DEBARQUE, RODE, COMMERCE, BLOTTI }

const CHAMPS := ["id", "genre", "type", "joueur", "x", "y", "px", "py", "pv", "pv_max", "etat", "cible",
	"chemin", "etape", "dest", "recharge", "metier", "charge", "charge_type", "gisement", "vu_t", "abri", "ancien", "ancien_metier",
	"cx", "cy", "taille", "avance", "fini", "file", "file_t", "ralliement", "quantite", "consigne", "poste", "garde", "panne", "espece", "pourri", "reprise", "ronde", "etudes", "etude_t", "palier", "sens", "levis", "tirs", "fige", "arret", "tri", "brouille", "charges", "a_charger", "releve", "soin_t", "aplomb", "faits", "assaillant", "mode", "mode_t", "prise", "pret", "leurre", "peur", "brave"]

# Consignes permanentes d'une troupe
enum { LIBRE, PATROUILLE, PROTEGE, ZONE, TENIR }

var id := 0
var genre := UNITE
var type := ""
var joueur := -1
var x := 0
var y := 0
var px := 0  # position au tour précédent, pour l'affichage fluide
var py := 0
var pv := 1
var pv_max := 1
# Unités
var etat := REPOS
var cible := 0
var chemin := PackedInt32Array()
var etape := 0
var dest := Vector2i(-1, -1)  # but d'un assaut, ou poste à garder au repos
var recharge := 0
var metier := -1
var charge := 0  # en millièmes
var charge_type := -1
var gisement := 0
var vu_t := 0
var abri := 0  # bâtiment où le villageois est caché
var ancien := 0  # travail à reprendre après un ordre
var ancien_metier := -1
var consigne := LIBRE
var poste := Vector2i(-1, -1)  # l'autre bout de la patrouille, ou le centre de la zone gardée
var garde := 0  # qui l'on protège
# Bâtiments et gisements
var cx := 0
var cy := 0
var taille := 1
var avance := 0
var fini := true
var file: Array = []
var file_t := 0
var ralliement := Vector2i(-1, -1)
var quantite := 0
var panne := 0  # piraté jusqu'à ce tour
var espece := ""  # carcasse : l'animal abattu
var reprise := REPOS  # ce que faisait l'unité avant de longer un rempart sans issue
var ronde := 0
var etudes: Array = []  # améliorations en cours et à suivre, à part des unités
var etude_t := 0
var palier := 0  # travée de pont : son époque
var arret := false  # mine fermée ou fonderie éteinte
var brouille := 0  # électronique hors service jusqu'à ce tour
var charges := 0  # missiles prêts dans le silo
var a_charger := 0  # missiles payés, qui attendent leur tour
var soin_t := -10  # dernier soin d'un hospitalier : leurs soins ne s'ajoutent pas
var assaillant := -1  # joueur qui a porté le dernier coup
var aplomb := 0  # % de dégâts en moins, voir Peuples
var faits := 0  # ennemis vaincus, voir Peuples
var mode := 0  # voir Espace
var mode_t := 0
var prise := Vector2i.ZERO  # d'où part un bond ou un tunnel
var pret := 0  # tour où le pouvoir sera de nouveau disponible
var leurre := 0  # image sans substance : tour où elle se dissipe
var peur := 0  # dernier tour où l'ennemi était là, voir Alerte ; 0 : il ne fuit pas
var brave := 0  # jusqu'à ce tour, l'ordre du joueur passe avant la peur
var releve := false  # guerrier de terre cuite : déjà tombé une fois
var tri := 0  # mine : or en cours de tri, en centièmes
var sens := 0  # 0 : pont le long de x, 1 : le long de y
var fige := 0  # pris au piège jusqu'à ce tour
var tirs := 0  # coups tirés par un avion depuis qu'il s'est réarmé
var levis := 0  # voir Ponts
var pourri := 0  # carcasse : viande perdue ; `avance` garde le tour du dernier coup de couteau

func en_dico() -> Dictionary:
	var d := {}
	for c in CHAMPS:
		d[c] = get(c)
	return d.duplicate(true)

static func depuis(d: Dictionary) -> Entite:
	var e := Entite.new()
	for c in CHAMPS:
		if d.has(c):
			e.set(c, d[c])
	return e
