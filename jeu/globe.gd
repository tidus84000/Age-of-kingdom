class_name Globe
extends ColorRect
## Planète animée, posée par son centre.
static var _shader: Shader

static func creer(rayon: float, c: Color, graine: int, gazeuse := false, anneaux := false, nuages := 0.3) -> Globe:
	if _shader == null:
		_shader = load("res://jeu/globe.gdshader")
	var g := Globe.new()
	g.size = Vector2.ONE * rayon * 4
	g.mouse_filter = MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = _shader
	var c2 := Color.from_hsv(fposmod(c.h + 0.04 + (graine % 7) * 0.02, 1.0), minf(1.0, c.s * 1.15), c.v * 0.5)
	for x in [["couleur", c], ["seconde", c2], ["graine", (graine % 100) * 0.63], ["gazeuse", 1.0 if gazeuse else 0.0], ["anneaux", 1.0 if anneaux else 0.0], ["nuages", nuages]]:
		m.set_shader_parameter(x[0], x[1])
	g.material = m
	return g

func placer(p: Vector2, soleil := Vector2.ZERO, sombre := false) -> void:
	position = p - size / 2
	if soleil != Vector2.ZERO:
		material.set_shader_parameter("soleil", soleil.normalized() * 0.85)
	material.set_shader_parameter("sombre", 1.0 if sombre else 0.0)
