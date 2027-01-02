shader_type canvas_item;
uniform sampler2D avant : filter_linear, repeat_disable;
uniform sampler2D vue : filter_linear, repeat_disable;
uniform float passage = 1.0;
uniform float n = 48.0;

void fragment() {
	vec2 p = UV / n;
	float v = mix(texture(avant, p).r, texture(vue, p).r, passage);
	// Hors de la carte : tout est noir
	vec2 d = smoothstep(vec2(-0.012), vec2(0.012), p) * smoothstep(vec2(1.012), vec2(0.988), p);
	float a = 1.0 - smoothstep(0.0, 1.0, v);
	a = max(a, 1.0 - d.x * d.y);
	COLOR = vec4(0.045, 0.045, 0.05, a);
}
