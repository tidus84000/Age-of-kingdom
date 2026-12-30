class_name Coffre
extends RefCounted
## Toute la progression dans un seul fichier, à garder où l'on veut, et le chemin du retour.

const ENTETE := "EVERFLAME-SAUVEGARDE-1\n"
const FICHIERS := ["campagne.cfg", "espace.cfg", "galaxie.sav", "partie.sav", "choix.cfg", "reglages.cfg"]
const SECOURS := "user://avant_restauration.dat"  # ce qu'il y avait avant la dernière restauration
const TAILLE_MAX := 64 * 1024 * 1024

static func emballer() -> PackedByteArray:
	var f := {}
	for n in FICHIERS:
		if FileAccess.file_exists("user://" + n):
			f[n] = FileAccess.get_file_as_bytes("user://" + n)
	var d := {"date": Time.get_datetime_string_from_system(false, true), "jeu": ProjectSettings.get_setting("application/config/version", ""), "resume": resume(), "fichiers": f}
	var brut := var_to_bytes(d)
	var r := ENTETE.to_utf8_buffer()
	r.append_array(_empreinte(brut))
	var t := PackedByteArray()
	t.resize(4)
	t.encode_u32(0, brut.size())
	r.append_array(t)
	r.append_array(brut.compress(FileAccess.COMPRESSION_ZSTD))
	return r

static func deballer(b: PackedByteArray) -> Dictionary:
	## Vide si ce n'est pas une sauvegarde du jeu, ou si elle est abîmée.
	var e := ENTETE.to_utf8_buffer()
	if b.size() < e.size() + 37 or b.slice(0, e.size()) != e:
		return {}
	var taille := b.decode_u32(e.size() + 32)
	if taille <= 0 or taille > TAILLE_MAX:
		return {}
	var brut := b.slice(e.size() + 36).decompress(taille, FileAccess.COMPRESSION_ZSTD)
	if brut.size() != taille or _empreinte(brut) != b.slice(e.size(), e.size() + 32):
		return {}
	var d = bytes_to_var(brut)
	return d if d is Dictionary and d.get("fichiers") is Dictionary and d.get("resume") is String else {}

static func _empreinte(b: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish()

static func resume() -> String:
	Campagne.charger()
	Conquete.charger()
	var faites := Campagne.etoiles.filter(func(x): return x > 0).size()
	var et: int = Campagne.etoiles.reduce(func(a, b): return a + b, 0)
	return "%d missions sur %d, %d étoiles, %d mondes conquis%s" % [faites, Campagne.etoiles.size(), et, Conquete.conquis.size(), ", une partie en cours" if FileAccess.file_exists("user://partie.sav") else ""]

static func remettre(d: Dictionary, secours := true) -> bool:
	## Remplace toute la progression par celle du fichier. L'ancienne reste de côté.
	if d.is_empty():
		return false
	if secours:
		var s := FileAccess.open(SECOURS, FileAccess.WRITE)
		if s == null or not s.store_buffer(emballer()):
			return false
		s.close()
	var ok := true
	for n in FICHIERS:  # jamais d'autres fichiers que les nôtres
		if d["fichiers"].get(n) is PackedByteArray:
			var f := FileAccess.open("user://" + n, FileAccess.WRITE)
			ok = f != null and f.store_buffer(d["fichiers"][n]) and ok
		elif FileAccess.file_exists("user://" + n):
			DirAccess.remove_absolute("user://" + n)
	Campagne.charger()
	Conquete.charger()
	Son.charger_reglages()
	return ok

static func nom_propose() -> String:
	return "everflame-%s.efk" % Time.get_date_string_from_system()

static func ecrire(chemin: String) -> bool:
	## Écrit, puis relit pour être sûr que la sauvegarde est bonne.
	var b := emballer()
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	if f == null or not f.store_buffer(b):
		return false
	f.close()
	return FileAccess.get_file_as_bytes(chemin) == b

static func choisir(parent: Node, ouvrir: bool, suite: Callable) -> void:
	## Le sélecteur de fichiers du téléphone : mémoire, carte, Drive… `suite` reçoit le chemin, ou "" si on renonce.
	var types := PackedStringArray(["*.efk;Sauvegarde Everflame;application/octet-stream"]) if not ouvrir else PackedStringArray()
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		var retour := func(ok: bool, chemins: PackedStringArray, _filtre: int): suite.call_deferred(chemins[0] if ok and not chemins.is_empty() else "")
		if DisplayServer.file_dialog_show("Progression", OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS), "" if ouvrir else nom_propose(), false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE if ouvrir else DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, types, retour) == OK:
			return
	var d := FileDialog.new()
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.file_mode = FileDialog.FILE_MODE_OPEN_FILE if ouvrir else FileDialog.FILE_MODE_SAVE_FILE
	d.current_file = "" if ouvrir else nom_propose()
	d.file_selected.connect(func(c): suite.call(c))
	d.canceled.connect(func(): suite.call(""))
	parent.add_child(d)
	d.popup_centered_ratio(0.8)
