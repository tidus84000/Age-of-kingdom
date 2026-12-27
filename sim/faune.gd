class_name Faune
extends RefCounted
## Quels animaux vivent à quelle époque et dans quelle région, et en quelle abondance.

const EPOQUE := [0, 1, 1, 2, 2, 3, 3, 4, 4, 5]  # selon l'âge du joueur le plus avancé
# [espèce, une harde pour tant de cases]
const HARDES := [
	[["biche", 1000], ["lapin", 900], ["sanglier", 1100], ["bison", 1900], ["oie", 1000], ["castor", 1300], ["megaceros", 2200], ["ours_cavernes", 3000]],
	[["biche", 900], ["lapin", 900], ["sanglier", 1100], ["bison", 1900], ["oie", 1000], ["castor", 1300], ["loup", 2600], ["ours_brun", 3200]],
	[["biche", 800], ["lapin", 850], ["sanglier", 950], ["goupil", 2000], ["faisan", 1200], ["oie", 1000], ["castor", 1700], ["loup", 3000]],
	[["biche", 700], ["lapin", 750], ["sanglier", 850], ["goupil", 1800], ["faisan", 1200], ["oie", 1000], ["loup", 6000], ["ours_brun", 6400]],
	[["biche", 650], ["lapin", 700], ["sanglier", 950], ["goupil", 2000], ["oie", 1000], ["cygne", 1500], ["raton", 1600], ["castor", 1400], ["loup", 4500]],
	[["biche", 650], ["lapin", 700], ["sanglier", 950], ["goupil", 2000], ["oie", 1000], ["cygne", 1500], ["raton", 1600], ["castor", 1400], ["loup", 4500], ["mammouth", 9000]],
]
const GROUPES := {"biche": ["cerf", "biche", "biche", "biche"], "lapin": ["lapin", "lapin"], "sanglier": ["sanglier", "sanglier"], "bison": ["bison", "bison", "bison"],
	"oie": ["oie", "oie", "oie", "oie"], "castor": ["castor", "castor"], "megaceros": ["megaceros", "megaceros"], "ours_cavernes": ["ours_cavernes"], "loup": ["loup", "loup", "loup"],
	"ours_brun": ["ours_brun"], "goupil": ["goupil"], "faisan": ["faisan", "faisan", "faisan"], "cygne": ["cygne", "cygne"], "raton": ["raton", "raton"], "mammouth": ["mammouth"], "aurochs": ["aurochs", "aurochs"],
	"renne": ["renne", "renne"], "chamois": ["chamois", "chamois", "chamois"], "panda": ["panda", "panda"], "macaque": ["macaque", "macaque", "macaque", "macaque", "macaque"],
	"dindon": ["dindon", "dindon", "dindon", "dindon"], "paon": ["paon", "paon", "paon", "paon"], "tigre_bengale": ["tigre_bengale"]}
const REGIONS := {"inde": ["paon", "tigre_bengale"], "chine": ["panda"], "japon": ["macaque"], "etats_unis": ["dindon"], "russie": ["renne"], "europe": ["chamois"]}
const RIVE := ["oie", "castor", "cygne"]
const PREDATEURS := ["loup", "ours_brun", "ours_cavernes", "tigre_bengale", "goupil"]
const DANGEREUX := ["loup", "ours_brun", "ours_cavernes", "tigre_bengale"]  # pour les villageois
const PETITES_PROIES := ["lapin", "faisan", "oie", "dindon", "paon"]

static func epoque(age: int) -> int:
	return EPOQUE[clampi(age, 0, 9)]

static func gros(e: int, i: int) -> String:
	## Le gros gibier solitaire, entre les camps ; i : son rang sur la carte.
	match e:
		0: return "rhinolaineux" if i % 3 == 2 else "mammouth"
		1: return "aurochs"
		2: return "aurochs" if i < 3 else ""
		5: return "mammouth" if i == 0 else ""
	return ""

static func de_saison(type: String, e: int) -> bool:
	## Cette espèce a-t-elle sa place à cette époque ? Celles des régions sont de tout temps.
	for r in REGIONS.values():
		if type in r:
			return true
	if type == "cerf":
		type = "biche"
	for i in 3:
		if gros(e, i) == type:
			return true
	return HARDES[e].any(func(h): return h[0] == type)
