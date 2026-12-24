shader_type canvas_item;
// Herbe, terre battue, sable et eau. UV est en cases.
uniform sampler2D carte : filter_linear, repeat_disable; // r : eau
uniform sampler2D voirie : filter_linear, repeat_disable; // r : terre battue, g : pavés
uniform sampler2D paves : filter_linear_mipmap, repeat_enable, source_color;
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
	h *= mix(vec3(0.80, 0.94, 0.70), vec3(1.24, 1.14, 0.86), smoothstep(0.32, 0.68, grand));
	vec2 v = texture(voirie, p / n).rg;
	vec3 t = texture(terre, p / 4.1).rgb;
	float usure = smoothstep(0.30, 0.55, v.r + (moyen - 0.5) * 0.8);
	float naturelle = smoothstep(0.63, 0.76, moyen) * 0.6;
	vec3 c = mix(h, t, max(usure * 0.85, naturelle));
	float pave = smoothstep(0.38, 0.50, v.g + (texture(bruit, p / 1.7).r - 0.5) * 0.55);
	vec3 dalle = texture(paves, p / 2.2).rgb * (0.90 + 0.22 * grand);
	// Un liseré d'ombre détache la chaussée de l'herbe
	c *= 1.0 - 0.35 * smoothstep(0.20, 0.42, v.g) * (1.0 - pave);
	c = mix(c, dalle, pave);
	float e = m.r + (moyen - 0.5) * 0.24;
	c = mix(c, texture(sable, p / 3.7).rgb, smoothstep(0.14, 0.30, e));
	c *= 1.0 - 0.30 * smoothstep(0.30, 0.40, e);
	// Eau : fond, reflets mouvants, écume au bord
	float a = texture(bruit, p / 6.0 + vec2(TIME * 0.011, TIME * 0.017)).r;
	float b = texture(bruit, p / 3.1 - vec2(TIME * 0.019, TIME * 0.008)).r;
	vec3 eau = mix(vec3(0.22, 0.60, 0.58), vec3(0.06, 0.34, 0.45), smoothstep(0.42, 1.0, e));
	eau += vec3(0.07, 0.11, 0.12) * smoothstep(0.48, 0.70, (a + b) * 0.5);
	eau += vec3(0.20, 0.23, 0.22) * smoothstep(0.70, 0.76, (a + b) * 0.5);
	float ecume = smoothstep(0.035, 0.0, abs(e - 0.425 - (a - 0.5) * 0.10));
	eau = mix(eau, vec3(0.80, 0.86, 0.84), ecume * 0.55);
	c = mix(c, eau, smoothstep(0.375, 0.42, e));
	COLOR = vec4(c, 1.0);
}
