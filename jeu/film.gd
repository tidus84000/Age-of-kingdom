class_name Film
extends Control
## Le film qui ouvre chaque acte de la campagne (assets/films), avec ses sous-titres.

signal fini

const PAR_ACTE := 6  # missions
const FIN := 5  # le film du décollage, après la dernière mission

var acte_ := 0
var _video := VideoStreamPlayer.new()
var _texte: Label
var _repliques: Array = []
var _termine := false

static func acte(mission: int) -> int:
	return mission / PAR_ACTE

static func fichier(a: int) -> String:
	return "res://assets/films/%s.ogv" % cle(a)

static func cle(a: int) -> String:
	return "fin" if a == FIN else "acte%d" % (a + 1)

static func existe(a: int) -> bool:
	return ResourceLoader.exists(fichier(a))

static func ouvre(mission: int) -> bool:
	return mission >= 0 and mission % PAR_ACTE == 0 and existe(acte(mission))

func _ready() -> void:
	theme = Style.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var fond := ColorRect.new()
	fond.color = Color.BLACK
	fond.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fond)
	var cadre := AspectRatioContainer.new()  # l'image garde ses proportions, bandes noires autour
	cadre.ratio = 1280.0 / 544.0
	cadre.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	cadre.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(cadre)
	_video.stream = load(fichier(acte_))
	_video.expand = true
	_video.volume_db = 0.0 if Son.actif else -80.0
	_video.mouse_filter = MOUSE_FILTER_IGNORE
	_video.finished.connect(_fin)
	cadre.add_child(_video)
	_texte = Style.etiquette("", 27)
	_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texte.add_theme_constant_override("outline_size", 9)
	_texte.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_texte.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_texte.offset_top = -92
	_texte.offset_bottom = -46
	add_child(_texte)
	var b := Style.bouton("Passer", _fin, Vector2(130, 52))
	add_child(b)
	b.position = Vector2(get_viewport_rect().size.x - 130 - Style.marges().z - 10, 14)
	b.modulate.a = 0.75
	_repliques = JSON.parse_string(FileAccess.get_file_as_string("res://data/films.json")).get(cle(acte_), [])
	Son.musique("")
	Son.ambiance(false)
	_video.play()

func _process(_dt: float) -> void:
	var t := _video.stream_position
	_texte.text = ""
	for r in _repliques:
		if t >= r["de"] and t <= r["a"]:
			_texte.text = r["texte"]

func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_GO_BACK_REQUEST:
		_fin()

func _fin() -> void:
	if not _termine:
		_termine = true
		_video.stop()
		fini.emit()
