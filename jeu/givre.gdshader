shader_type canvas_item;
// La neige se pose sur ce qui est clair et tourné vers le ciel.
uniform float neige = 0.0;
uniform vec3 teinte = vec3(1.0);

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float haut = texture(TEXTURE, UV - vec2(0.0, 7.0) * TEXTURE_PIXEL_SIZE).a;
	float l = dot(t.rgb, vec3(0.30, 0.55, 0.15)) / max(t.a, 0.01);
	float w = neige * clamp(0.62 * smoothstep(0.16, 0.52, l) + 0.55 * (1.0 - haut), 0.0, 0.88);
	COLOR.rgb = mix(COLOR.rgb, vec3(0.90, 0.94, 1.0) * (0.70 + 0.45 * l) * teinte, w);
}
