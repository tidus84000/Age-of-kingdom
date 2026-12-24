shader_type canvas_item;
// Herbe, terre battue, sable et eau. UV est en cases.
uniform sampler2D carte : filter_linear, repeat_disable; // r : eau, g : terre usée
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
uniform sampler2D herbe : filter_linear_mipmap, repeat_enable, source_color;
uniform sampler2D terre : filter_linear_mipmap, repeat_enable, source_color;
uniform sampler2D sable : filter_linear_mipmap, repeat_enable, source_color;
uniform float n = 48.0;

void fragment() {
	vec2 p = UV;
	float grand = texture(bruit, p / 37.0).r;
	float moyen = texture(bruit, p / 11.0 + 0.37).r;
	vec4 m = texture(carte, p / n);
	// Deux échelles d'herbe mêlées : on ne voit pas la répétition
	vec3 h = mix(texture(herbe, p / 5.3).rgb, texture(herbe, p.yx / 8.9 + 0.3).rgb, 0.45);
	h *= mix(vec3(0.80, 0.90, 0.72), vec3(1.18, 1.10, 0.92), smoothstep(0.32, 0.68, grand));
	vec3 t = texture(terre, p / 4.1).rgb;
	float usure = smoothstep(0.42, 0.62, m.g * 0.9 + (moyen - 0.5) * 0.7);
	float naturelle = smoothstep(0.63, 0.76, moyen) * 0.6;
	vec3 c = mix(h, t, max(usure * 0.85, naturelle));
	float e = m.r + (moyen - 0.5) * 0.24;
	c = mix(c, texture(sable, p / 3.7).rgb, smoothstep(0.14, 0.30, e));
	c *= 1.0 - 0.30 * smoothstep(0.30, 0.40, e);
	// Eau : fond, reflets mouvants, écume au bord
	float a = texture(bruit, p / 6.0 + vec2(TIME * 0.011, TIME * 0.017)).r;
	float b = texture(bruit, p / 3.1 - vec2(TIME * 0.019, TIME * 0.008)).r;
	vec3 eau = mix(vec3(0.21, 0.36, 0.34), vec3(0.07, 0.19, 0.25), smoothstep(0.42, 0.85, e));
	eau += vec3(0.10, 0.15, 0.17) * smoothstep(0.50, 0.66, (a + b) * 0.5);
	eau += vec3(0.75, 0.80, 0.78) * smoothstep(0.675, 0.70, (a + b) * 0.5);
	float ecume = smoothstep(0.035, 0.0, abs(e - 0.425 - (a - 0.5) * 0.10));
	eau = mix(eau, vec3(0.80, 0.86, 0.84), ecume * 0.55);
	c = mix(c, eau, smoothstep(0.375, 0.42, e));
	COLOR = vec4(c, 1.0);
}
