class_name Donnees
extends RefCounted
## Charge les fichiers de data/. Pour ajouter une civilisation ou régler
## l'équilibrage, il suffit de modifier ces fichiers JSON.

static var ressources: Dictionary = _lire("ressources")
static var unites: Dictionary = _lire("unites")
static var batiments: Dictionary = _lire("batiments")
static var ages: Array = _lire("ages")["ages"]
static var civilisations: Dictionary = _lire("civilisations")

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

## Caractéristiques finales d'un joueur : base + civilisation + voie choisie.
static func calculer(civ: String, voie: String) -> Dictionary:
	var effets := {}
	for source in [civilisations[civ]["effets"], ages[1]["voies"][voie]["effets"] if voie != "" else {}]:
		for k in source:
			effets[k] = effets.get(k, 0) + source[k]
	var res := {"recolte": {}, "construction": 100 + effets.get("construction", 0)}
	for r in ressources["ordre"]:
		res["recolte"][r] = 100 + effets.get("recolte", 0) + effets.get("recolte." + r, 0)
	for t in unites:
		var u: Dictionary = unites[t].duplicate(true)
		var familles := ["unite", t]
		if u.get("militaire", false):
			familles.append("militaire")
		_appliquer(u, familles, effets)
		res[t] = u
	for t in batiments:
		var b: Dictionary = batiments[t].duplicate(true)
		_appliquer(b, ["batiment", t], effets)
		if effets.has(t + ".population"):
			b["population"] += effets[t + ".population"]
		res[t] = b
	return res

static func _appliquer(d: Dictionary, familles: Array, effets: Dictionary) -> void:
	for champ in ["pv", "attaque", "vitesse", "temps"]:
		var p := 100
		for f in familles:
			p += effets.get(f + "." + champ, 0)
		if d.has(champ):
			# L'attaque est gardée en centièmes pour que +5 % compte vraiment.
			d[champ] = d[champ] * p if champ == "attaque" else d[champ] * p / 100
	var pc := 100
	for f in familles:
		pc += effets.get(f + ".cout", 0)
	for r in d["cout"]:
		d["cout"][r] = d["cout"][r] * pc / 100
