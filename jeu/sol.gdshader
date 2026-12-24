shader_type canvas_item;
// Herbe, terre et eau. UV est en cases (0 à 48).
uniform sampler2D eau : filter_linear, repeat_disable;
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
uniform float n = 48.0;

void fragment() {
	vec2 p = UV;
	float grand = texture(bruit, p / 34.0).r;
	float moyen = texture(bruit, p / 9.0 + 0.37).r;
	float fin = texture(bruit, p / 2.1).r;
	vec3 herbe = mix(vec3(0.36, 0.52, 0.24), vec3(0.55, 0.62, 0.29), smoothstep(0.3, 0.7, grand));
	herbe = mix(herbe, vec3(0.66, 0.56, 0.36), smoothstep(0.62, 0.78, moyen) * 0.55);
	herbe *= 0.88 + fin * 0.24;
	float e = texture(eau, p / n).r + (moyen - 0.5) * 0.28;
	vec3 sable = vec3(0.80, 0.70, 0.47) * (0.92 + fin * 0.16);
	float vague = texture(bruit, p / 5.0 + vec2(TIME * 0.02, TIME * 0.013)).r;
	vec3 onde = mix(vec3(0.16, 0.42, 0.56), vec3(0.27, 0.58, 0.68), smoothstep(0.35, 0.7, vague));
	onde = mix(onde, vec3(0.75, 0.9, 0.92), smoothstep(0.03, 0.0, abs(e - 0.46 - vague * 0.05)) * 0.7);
	vec3 c = mix(herbe, sable, smoothstep(0.16, 0.30, e));
	c = mix(c, onde, smoothstep(0.38, 0.43, e));
	COLOR = vec4(c, 1.0);
}
