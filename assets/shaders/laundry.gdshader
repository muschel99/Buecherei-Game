// Wäscheleinen über den Gassen (WashingLines, seit der Design-Runde „22 Verbesserungen“): Leine, Rollen, Halter, Klammern und
// die Wäsche einer Leine sind ein Modell. Die Leine läuft entlang x (von Rolle zu Rolle, span lang), die Wäsche hängt nach unten.
// Je Ecke: COLOR.rgb = Farbe, UV = Lage auf dem Stoff (m), UV2.x = Muster (0 schlicht, 1 Querstreifen, 2 Punkte,
// 3 Karos, 4 Längsstreifen, 5 Metall, 6 Holz), UV2.y = wie tief die Stelle unter der Leine hängt (m; 0 = fest an der Wand).
// Wind (global weather_wind) schaukelt die Leine in der Mitte und lässt die Wäsche flattern – je tiefer, desto mehr.
shader_type spatial;
render_mode cull_back;

instance uniform float span = 1.5;
instance uniform float phase = 0.0;
global uniform float weather_wind;
uniform float sway_strength = 0.08;
uniform float flutter_strength = 0.05;

varying float pattern;

void vertex() {
	pattern = UV2.x;
	float hang = UV2.y;
	float t = clamp(VERTEX.x / max(span, 0.01), 0.0, 1.0);
	float wind = 0.25 + weather_wind * 1.3;
	// fest an der Wand (Halter): nichts bewegt sich
	float free = hang < 0.0 ? 0.0 : 1.0;
	float rope = 4.0 * t * (1.0 - t) * sin(TIME * 1.1 + phase) * sway_strength * wind;
	float swing = hang * sin(TIME * 1.7 + phase * 1.3 + VERTEX.x * 2.0) * 0.35 * wind;
	float flutter = hang * hang * sin(TIME * 6.0 + VERTEX.x * 11.0 + phase) * flutter_strength * 6.0 * wind;
	VERTEX.z += (rope + swing + flutter) * free;
	// beim Ausschwingen hebt sich der Stoff ein wenig
	VERTEX.y += abs(swing) * hang * 0.4 * free;
}

float dots(vec2 p, float cell, float radius) {
	vec2 g = fract(p / cell + vec2(0.5 * floor(p.y / cell), 0.0)) - 0.5;
	return 1.0 - smoothstep(radius - 0.06, radius + 0.06, length(g));
}

void fragment() {
	vec3 col = COLOR.rgb;
	vec3 light = mix(col, vec3(0.98, 0.96, 0.9), 0.75);
	vec2 p = UV;
	float rough = 0.95;
	float metal = 0.0;
	if (pattern > 0.5 && pattern < 1.5) {
		col = mix(col, light, step(0.5, fract(p.y / 0.05)));
	} else if (pattern < 2.5 && pattern > 1.5) {
		col = mix(col, light, dots(p, 0.045, 0.28));
	} else if (pattern < 3.5 && pattern > 2.5) {
		float a = step(0.5, fract(p.x / 0.04));
		float b = step(0.5, fract(p.y / 0.04));
		col = mix(col, light, (a + b) * 0.35);
	} else if (pattern < 4.5 && pattern > 3.5) {
		col = mix(col, light, step(0.6, fract(p.x / 0.06)));
	} else if (pattern < 5.5 && pattern > 4.5) {
		metal = 0.6;
		rough = 0.5;
	} else if (pattern > 5.5) {
		col *= 0.92 + 0.12 * sin(p.y * 140.0 + p.x * 20.0);
		rough = 0.8;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	// dünner Stoff: etwas Licht scheint durch
	BACKLIGHT = pattern < 4.5 ? col * 0.25 : vec3(0.0);
}
