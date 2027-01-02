shader_type canvas_item;
// Ombres de nuages, brouillard, pluie et neige en une seule passe. UV est en points d'écran, attaché au monde.
uniform sampler2D bruit : filter_linear_mipmap, repeat_enable;
uniform float nuages = 0.0;
uniform float brume = 0.0;
uniform float pluie = 0.0;
uniform float neige = 0.0;
uniform float eclair = 0.0;
uniform float nuit = 0.0;
uniform float zoom = 1.0;

float h1(float x) { return fract(sin(x * 91.3458) * 47453.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

vec4 sur(vec4 bas, vec3 c, float a) {
	float t = a + bas.a * (1.0 - a);
	return vec4((c * a + bas.rgb * bas.a * (1.0 - a)) / max(t, 0.0001), t);
}

void fragment() {
	vec2 p = UV;
	vec2 m = p / zoom;  // en points du monde : les nuages suivent la carte
	vec4 o = vec4(0.0);
	if (nuages > 0.01) {
		float n = texture(bruit, m / vec2(2600.0, 1500.0) + TIME * vec2(0.006, 0.003)).r * 0.7 + texture(bruit, m / vec2(1100.0, 640.0) + TIME * vec2(0.011, 0.005)).r * 0.3;
		o = sur(o, vec3(0.03, 0.05, 0.09), nuages * 0.36 * smoothstep(0.44, 0.62, n));
	}
	if (brume > 0.01) {
		float n = texture(bruit, m / vec2(1900.0, 900.0) + TIME * vec2(0.008, 0.002)).r * 0.6 + texture(bruit, m / vec2(800.0, 420.0) - TIME * vec2(0.010, 0.004)).r * 0.4;
		o = sur(o, mix(vec3(0.78, 0.82, 0.85), vec3(0.15, 0.19, 0.28), nuit), brume * (0.24 + 0.40 * smoothstep(0.34, 0.66, n)));
	}
	if (pluie > 0.01) {
		o = sur(o, vec3(0.16, 0.21, 0.28), pluie * 0.13);
		float s = 0.0;
		for (int i = 0; i < 3; i++) {
			float k = 1.0 + float(i) * 0.55;
			vec2 q = vec2(p.x + p.y * 0.20, p.y) / vec2(17.0, 210.0) * k + float(i) * 7.3;
			float col = floor(q.x);
			q.y -= TIME * (4.6 + 1.6 * h1(col + float(i) * 31.0)) + h1(col) * 9.0;
			float r = h2(vec2(col, floor(q.y)));
			float x = abs(fract(q.x) - 0.2 - 0.6 * r);
			float y = fract(q.y);
			s += step(1.0 - 0.62 * pluie, r) * smoothstep(0.075, 0.0, x) * smoothstep(0.50, 0.95, y) * smoothstep(1.0, 0.97, y) / k;
		}
		o = sur(o, mix(vec3(0.80, 0.87, 0.95), vec3(0.42, 0.50, 0.66), nuit), min(0.55, s * 0.48));
	}
	if (neige > 0.01) {
		float s = 0.0;
		for (int i = 0; i < 4; i++) {
			float t = 74.0 - float(i) * 14.0;
			vec2 q = p / t + float(i) * 5.7;
			q.y -= TIME * (1.25 + 0.28 * float(i));
			q.x += 0.45 * sin(TIME * 0.6 + float(i) * 1.9 + q.y * 0.7) + TIME * 0.22;
			vec2 c = floor(q);
			vec2 a = vec2(h2(c), h2(c + 17.0));
			float d = length(fract(q) - 0.22 - 0.56 * a) * t;
			s += step(0.25, h2(c + 41.0)) * smoothstep(4.6 - float(i) * 0.7, 0.8, d) * (0.95 - 0.12 * float(i));
		}
		o = sur(o, mix(vec3(0.97, 0.98, 1.0), vec3(0.60, 0.68, 0.86), nuit), min(0.92, s) * neige);
	}
	o = sur(o, vec3(0.82, 0.88, 1.0), eclair * 0.42);
	COLOR = o;
}
