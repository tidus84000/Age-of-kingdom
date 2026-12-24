class_name Son
extends RefCounted

static var _lecteurs: Array = []
static var _dernier := {}
static var actif := true

static func installer(n: Node) -> void:
	_lecteurs.clear()
	for i in 8:
		var l := AudioStreamPlayer.new()
		n.add_child(l)
		_lecteurs.append(l)

static func jouer(nom: String, volume := 0.0, ecart := 90) -> void:
	var t := Time.get_ticks_msec()
	if not actif or t - _dernier.get(nom, -10000) < ecart:
		return
	_dernier[nom] = t
	for l in _lecteurs:
		if not l.playing:
			l.stream = load("res://assets/sons/%s.wav" % nom)
			l.volume_db = volume
			l.pitch_scale = randf_range(0.94, 1.06)
			l.play()
			return
