shader_type canvas_item;
// Bâtiment en construction : les murs montent rang par rang, le toit vient en dernier.
// La hauteur d'un point est lue par rapport au pied de la façade, à la verticale.
uniform vec2 ancre;      // origine du dessin, en pixels de jeu
uniform float taille;    // côté du bâtiment, en cases
uniform float niveau;    // hauteur déjà bâtie, en pixels de jeu
uniform float part = 1.0;
uniform float rang = 7.0;

float alea(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE / 2.0 - ancre;
	float pied = taille * 24.0 - abs(p.x) * 0.5;
	float h = pied - p.y;
	vec4 c = COLOR;
	// Bord en escalier, comme des moellons posés un à un
	float bloc = floor(p.x / 11.0);
	float bord = floor((niveau + 13.0 * alea(vec2(bloc, floor(niveau / rang)))) / rang) * rang;
	bool ombre = texture(TEXTURE, UV).a < 0.8;
	if (ombre && h < 16.0) {
		c.a *= part;  // l'ombre s'étend avec le bâtiment
	} else {
		if (h > bord) discard;
		c.rgb *= 1.0 - 0.30 * smoothstep(bord - rang * 0.8, bord, h);
	}
	COLOR = c;
}
