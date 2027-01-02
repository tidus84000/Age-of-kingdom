shader_type canvas_item;
// Une planète dessinée par le calcul : relief, nuages, terminateur, atmosphère, anneaux.
uniform vec3 couleur : source_color = vec3(0.5);
uniform vec3 seconde : source_color = vec3(0.3);
uniform float graine = 0.0;
uniform float gazeuse = 0.0;
uniform float nuages = 0.3;
uniform float anneaux = 0.0;
uniform vec2 soleil = vec2(-0.6, -0.5);
uniform float sombre = 0.0;

float h(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float bruit(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return bruit(p) * 0.52 + bruit(p * 2.1) * 0.27 + bruit(p * 4.3) * 0.14 + bruit(p * 8.7) * 0.07; }

void fragment() {
	vec2 p = (UV - 0.5) * 4.0;  // la planète occupe la moitié du carré
	float d = length(p);
	vec3 l = normalize(vec3(soleil, 0.55));
	vec4 c = vec4(0.0);
	float bord = fwidth(d) * 1.2;
	if (d < 1.0 + bord) {
		vec3 n = vec3(p, sqrt(max(0.0, 1.0 - d * d)));
		float a = TIME * 0.06 + graine;
		vec3 q = vec3(n.x * cos(a) + n.z * sin(a), n.y, n.z * cos(a) - n.x * sin(a));
		float r = fbm(q * 2.6 + graine * 3.7);
		float b = fbm(vec3(q.y * 7.0 + r * 1.3, graine * 5.0, 1.0));
		float v = mix(smoothstep(0.40, 0.60, r), b, gazeuse);
		vec3 s = mix(seconde, couleur, v) * (0.75 + 0.5 * fbm(q * 9.0 + 4.0));
		s = mix(s, vec3(0.95), nuages * smoothstep(0.50, 0.68, fbm(q * vec3(3.0, 5.5, 3.0) + graine + TIME * 0.02)));
		float lum = smoothstep(-0.18, 0.75, dot(n, l));
		s *= 0.07 + 1.15 * lum;
		s += couleur * pow(1.0 - n.z, 3.0) * lum * 0.8;
		c = vec4(s, 1.0 - smoothstep(1.0 - bord, 1.0 + bord, d));
	}
	c.rgb = mix(c.rgb, couleur * 1.3, 0.0);
	float halo = (1.0 - smoothstep(1.0, 1.28, d)) * 0.30 * smoothstep(-0.7, 0.8, dot(p, l.xy));
	c = mix(vec4(couleur * 1.3, halo), c, c.a);
	if (anneaux > 0.5) {
		vec2 e = vec2(p.x * 0.96 + p.y * 0.28, (p.y * 0.96 - p.x * 0.28) * 3.6);
		float k = length(e);
		float t = smoothstep(1.32, 1.40, k) * (1.0 - smoothstep(1.80, 1.90, k)) * (0.45 + 0.4 * sin(k * 40.0));
		if (p.y * 0.96 - p.x * 0.28 > 0.0 || d > 1.0) { c = mix(c, vec4(mix(couleur, vec3(1.0), 0.4), max(c.a, t)), t * 0.8); }
	}
	c.rgb *= 1.0 - 0.6 * sombre;
	COLOR = c;
}
