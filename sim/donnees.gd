class_name Donnees
extends RefCounted
## Charge les fichiers de data/. Pour ajouter une civilisation ou régler
## l'équilibrage, il suffit de modifier ces fichiers JSON.

static var ressources: Dictionary = _lire("ressources")
static var unites: Dictionary = _lire("unites")
static var batiments: Dictionary = _lire("batiments")
static var ages: Array = _lire("ages")["ages"]
static var colonie: Array = _lire("ages")["colonie"]
static var civilisations: Dictionary = _lire("civilisations")
static var campagne: Dictionary = _lire("campagne")
static var technologies: Dictionary = _lire("technologies")
static var planetes: Array = _lire("planetes")["planetes"]
static var voyage: Dictionary = _lire("voyage")

const SPECIAUX := ["recherche", "conversion", "soin", "redemption", "or_marche", "echange", "centrale", "missile", "parefeu", "butin", "mine", "mine_places", "mine_galerie", "mine_tri", "mine_foreuse", "hiver"]

static func _lire(nom: String) -> Dictionary:
	var texte := FileAccess.get_file_as_string("res://data/%s.json" % nom)
	var brut = JSON.parse_string(texte)
	assert(brut != null, "Fichier de données illisible : " + nom)
	return _entiers(brut)

## JSON ne connaît que les nombres à virgule : la simulation veut des entiers.
static func _entiers(v):
	if v is float:
		return int(v)
	if v is Dictionary:
		for k in v:
			v[k] = _entiers(v[k])
	elif v is Array:
		for i in v.size():
			v[i] = _entiers(v[i])
	return v

## Caractéristiques finales d'un joueur : base + âge + civilisation + voies + améliorations + règles du monde.
static func calculer(civ: String, voies: Array, age: int, techs := [], extra := []) -> Dictionary:
	var effets := {}
	var sources: Array = [civilisations[civ]["effets"]]
	for i in voies.size():
		if voies[i] != "":
			sources.append(ages[i + 1]["voies"][voies[i]]["effets"])
	for t in techs:
		sources.append(technologies[t]["effets"])
	sources.append_array(extra)
	for source in sources:
		for k in source:
			effets[k] = effets.get(k, 0) + source[k]
	var puissance: int = lire_puissance()[age]
	var res := {"recolte": [], "construction": 100 + effets.get("construction", 0) + age * 8}
	res["special"] = {}
	for x in SPECIAUX:
		res["special"][x] = effets.get(x, 0)
	for r in ressources["ordre"]:
		res["recolte"].append(100 + effets.get("recolte", 0) + effets.get("recolte." + r, 0) + age * 5)
	res["portage"] = []  # ce que brouettes et wagonnets ajoutent à la charge
	for r in ressources["ordre"]:
		res["portage"].append(effets.get("charge." + r, 0))
	# Un bonus propre à la baie ou à la viande, en plus de celui de la nourriture
	res["cueillette"] = {}
	for g in ressources["vitesse"]:
		res["cueillette"][g] = effets.get("cueillette." + g, 0)
	for t in unites:
		var u: Dictionary = unites[t].duplicate(true)
		var forme := {}
		for f in u["formes"]:
			if f["age"] <= age or forme.is_empty():
				forme = f
		u.erase("formes")
		u["age"] = unites[t]["formes"][0]["age"]
		for k in forme:
			if k != "age":
				u[k] = forme[k]
		if u.has("civ") and u["civ"] != civ:
			u["age"] = 99  # réservée à une autre civilisation
		u["pv"] = u["pv"] * puissance / 100
		var familles := ["unite", t]
		if u.get("famille", "") != "":
			familles.append(u["famille"])
		if u.has("herite"):  # profite des améliorations de l'unité remplacée
			familles.append(u["herite"])
		if u.get("unique", false):
			familles.append("unique")
		if u.get("militaire", false):
			familles.append("militaire")
			u["attaque"] = u["attaque"] * puissance
		else:
			u["attaque"] = u["attaque"] * 100
		_appliquer(u, familles, effets)
		res[t] = u
	for t in batiments:
		var b: Dictionary = batiments[t].duplicate(true)
		for n in b["noms"]:
			if n[0] <= age or not b.has("nom"):
				b["nom"] = n[1]
		if civilisations[civ].get("lieux", {}).has(t):
			b["nom"] = civilisations[civ]["lieux"][t]
		for x in b.get("cout_ages", []):
			if x[0] <= age:
				b["cout"] = x[1].duplicate()
		for x in b.get("role_ages", []):
			if x[0] <= age:
				b["role"] = x[1]
		b["pv"] = b["pv"] * puissance / 100
		if b.has("attaque"):
			b["attaque"] = b["attaque"] * puissance
		_appliquer(b, ["batiment", t], effets)
		if effets.has(t + ".population"):
			b["population"] += effets[t + ".population"]
		res[t] = b
	return res

## Le nom d'une amélioration suit l'époque : des lames forgées, puis des balles perforantes.
static func nom_tech(x: String, age: int) -> String:
	return _a_l_age(technologies[x]["noms"], age) if technologies[x].has("noms") else technologies[x]["nom"]

static func _a_l_age(l: Array, age: int) -> String:
	var r: String = l[0][1]
	for n in l:
		if n[0] <= age:
			r = n[1]
	return r

## Dans les textes, {melee} ou {tour} devient le nom de l'unité ou du bâtiment à cet âge.
static func texte_tech(x: String, age: int) -> String:
	var t: String = technologies[x]["texte"]
	while t.contains("{"):
		var i := t.find("{")
		var cle := t.substr(i + 1, t.find("}") - i - 1)
		var n := ""
		if cle == "guerriers":
			n = "Guerriers" if age < 5 else "Soldats"
		elif unites.has(cle):
			if unites[cle].get("retire", 99) <= age:  # sa remplaçante profite de l'amélioration
				for t2 in unites:
					cle = t2 if unites[t2].get("herite", "") == cle and unites[t2]["formes"][0]["age"] <= age else cle
			n = _a_l_age(unites[cle]["formes"].map(func(f): return [f["age"], f["pluriel"]]), age)
		else:
			n = _a_l_age(batiments[cle]["pluriels"], age)
		t = t.replace(t.substr(i, t.find("}") - i + 1), n if i == 0 or t.substr(maxi(0, i - 2), 2) == ". " else n.to_lower())
	return t

static var _puissance: Array = []
static func lire_puissance() -> Array:
	if _puissance.is_empty():
		_puissance = _lire("ages")["puissance"]
	return _puissance

static func _appliquer(d: Dictionary, familles: Array, effets: Dictionary) -> void:
	for champ in ["armure", "vision", "charge", "places"]:
		for f in familles:
			if effets.has(f + "." + champ) and (d.has(champ) or champ == "armure"):
				d[champ] = d.get(champ, 0) + effets[f + "." + champ]
	d["armure"] = mini(d.get("armure", 0), 78)
	for champ in ["pv", "attaque", "vitesse", "temps", "portee"]:
		var p := 100
		for f in familles:
			p += effets.get(f + "." + champ, 0)
		if d.has(champ):
			d[champ] = d[champ] * p / 100
	var pc := 100
	for f in familles:
		pc += effets.get(f + ".cout", 0)
	for r in d["cout"]:
		d["cout"][r] = d["cout"][r] * pc / 100
