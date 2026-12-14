// Wäscheleinen über den Gassen (WashingLines, seit der Design-Runde „22 Verbesserungen“; seit der Testrunde „Story“ mit genähter
// Wäsche aus tools/blender/build_storybook_laundry.py). Derselbe Shader für Leine, Halter und Klammern (Netz aus Code) und für
// jedes Wäschestück. Die Leine läuft entlang x (span lang), Wäsche hängt nach unten; alles schwingt zusammen: Ein Stück, dessen
// Mitte bei offset_x auf der Leine hängt, rechnet mit derselben Formel wie die Leine dort.
// Wäschestück (cloth = 1): COLOR.rgb = Verschattung bzw. feste Farbe, COLOR.a = 1 Stoff (color, pattern), 0,6 = zweite Farbe
//   (accent: Kragen, Tasche, Schleife …), 0,2 = feste Farbe (Knöpfe, Spitze); UV = Lage auf dem Schnittmuster (m), UV2.x = Abstand
//   zum Rand (0 … 1 = 0 … 10 cm).
// Leine und Halter (cloth = 0): COLOR.rgb = Farbe, UV2.x = Art (0 Seil, 1 Holz, 2 Metall), UV2.y = 1 beweglich, 0 fest an der Wand.
// Muster: 0 schlicht, 1 Ringel, 2 Punkte, 3 Vichy-Karo, 4 Längsstreifen, 5 Blümchen, 6 Strick, 7 Borte am Rand, 8 Frottee mit
// Streifen an den Enden.
shader_type spatial;
render_mode cull_back;

instance uniform float cloth = 0.0;
instance uniform vec4 color : source_color = vec4(0.62, 0.76, 0.9, 1.0);
instance uniform vec4 accent : source_color = vec4(0.95, 0.93, 0.88, 1.0);
instance uniform float pattern = 0.0;
instance uniform float span = 1.5;
instance uniform float phase = 0.0;
instance uniform float offset_x = 0.0;
global uniform float weather_wind;
uniform float sway_strength = 0.08;
uniform float flutter_strength = 0.035;

varying float part;

// So weit ist die Leine bei x gerade nach vorn geschwungen (in der Mitte am meisten)
float rope_sway(float x, float wind) {
	float t = clamp(x / max(span, 0.01), 0.0, 1.0);
	return 4.0 * t * (1.0 - t) * sin(TIME * 1.1 + phase) * sway_strength * wind;
}

// Ausschlag des Stoffs an der Stelle p (x entlang der Leine, y = wie tief unter ihr)
float cloth_sway(vec2 p, float wind) {
	float swing = p.y * sin(TIME * 1.5 + phase * 1.3 + offset_x * 2.1) * 0.30;
	// Wellen laufen von oben nach unten durch den Stoff, unten am stärksten
	float waves = sin(TIME * 3.1 - p.y * 9.0 + p.x * 4.0 + phase) + 0.6 * sin(TIME * 4.7 - p.y * 5.0 - p.x * 7.0 + offset_x * 5.0);
	return (swing + p.y * waves * flutter_strength * 2.2) * wind;
}

void vertex() {
	part = COLOR.a;
	float wind = 0.22 + weather_wind * 1.3;
	if (cloth > 0.5) {
		float x = offset_x + VERTEX.x;
		vec2 p = vec2(VERTEX.x, max(-VERTEX.y, 0.0));
		float z = cloth_sway(p, wind);
		// Richtung der Oberfläche mitdrehen (sonst sähe man die Wellen kaum)
		float e = 0.02;
		float fx = (cloth_sway(p + vec2(e, 0.0), wind) - z) / e;
		float fy = -(cloth_sway(p + vec2(0.0, e), wind) - z) / e;
		NORMAL = normalize(vec3(NORMAL.x - fx * NORMAL.z, NORMAL.y - fy * NORMAL.z, NORMAL.z));
		VERTEX.z += z + rope_sway(x, wind);
		// beim Ausschwingen hebt sich der Stoff ein wenig
		VERTEX.y += z * z * 0.5;
	} else if (UV2.y > 0.5) {
		VERTEX.z += rope_sway(VERTEX.x, wind);
	}
}

float dots(vec2 p, float cell, float radius) {
	vec2 g = p / cell;
	g.x += 0.5 * mod(floor(g.y), 2.0);
	return 1.0 - smoothstep(radius - 0.05, radius + 0.05, length(fract(g) - 0.5));
}

// weicher Streifen: 1 im Anteil share jeder Breite w
float band(float v, float w, float share) {
	float f = abs(fract(v / w) - 0.5) * 2.0;
	float soft = clamp(fwidth(v / w) * 2.0, 0.02, 0.5);
	return 1.0 - smoothstep(share - soft, share + soft, f);
}

vec3 flowers(vec2 p, vec3 ground, vec3 petal) {
	float cell = 0.048;
	vec2 g = p / cell;
	g.x += 0.5 * mod(floor(g.y), 2.0);
	vec2 c = fract(g) - 0.5;
	float turn = fract(sin(dot(floor(g), vec2(12.9, 78.2))) * 43758.5);
	float a = atan(c.y, c.x) + turn * 6.28;
	float r = length(c);
	float flower = 1.0 - smoothstep(0.20, 0.25, r / (0.78 + 0.30 * abs(cos(a * 2.5))));
	vec3 col = mix(ground, petal, flower);
	return mix(col, vec3(0.80, 0.50, 0.12), 1.0 - smoothstep(0.055, 0.085, r));
}

void fragment() {
	float rough = 0.95;
	float metal = 0.0;
	vec3 col = COLOR.rgb;
	vec3 through = vec3(0.0);
	if (cloth > 0.5) {
		vec3 main = color.rgb;
		vec3 light = mix(main, vec3(0.95, 0.91, 0.82), 0.82);
		vec2 p = UV;
		float rim = UV2.x * 0.1;
		float kind = floor(pattern + 0.5);
		vec3 stuff = main;
		if (kind == 1.0) {
			stuff = mix(light, main, band(p.y, 0.036, 0.5));
		} else if (kind == 2.0) {
			stuff = mix(main, light, dots(p, 0.034, 0.27));
		} else if (kind == 3.0) {
			stuff = mix(light, main, 0.5 * (band(p.x, 0.040, 0.5) + band(p.y, 0.040, 0.5)));
		} else if (kind == 4.0) {
			stuff = mix(light, main, band(p.x, 0.030, 0.42));
		} else if (kind == 5.0) {
			stuff = flowers(p, light, main);
		} else if (kind == 6.0) {
			// Strick: kleine V-Maschen
			float v = abs(fract(p.x / 0.011) - 0.5);
			float row = fract(p.y / 0.0075 + v * 1.1);
			float far = clamp(fwidth(p.y) / 0.0075, 0.0, 1.0);
			stuff = main * mix(mix(0.80, 1.06, smoothstep(0.0, 0.55, row) * (0.7 + 0.6 * (0.5 - v))), 0.95, far);
		} else if (kind == 7.0) {
			float line = step(0.022, rim) * step(rim, 0.033) + step(0.039, rim) * step(rim, 0.043);
			stuff = mix(light, main, clamp(line, 0.0, 1.0));
		} else if (kind == 8.0) {
			float end = min(abs(p.y + 0.44), abs(p.y - 0.33));
			float line = step(0.045, end) * step(end, 0.075) + step(0.084, end) * step(end, 0.091);
			stuff = mix(main, accent.rgb, clamp(line, 0.0, 1.0));
			stuff *= 0.96 + 0.06 * sin(p.x * 900.0) * sin(p.y * 900.0) * (1.0 - clamp(fwidth(p.x) * 500.0, 0.0, 1.0));
		}
		// Saumnaht: gestrichelte Linie knapp vor dem Rand
		float near = 1.0 - clamp(fwidth(rim) * 900.0, 0.0, 1.0);
		float seam = (1.0 - smoothstep(0.0004, 0.0011, abs(rim - 0.0085))) * step(0.4, fract((p.x + p.y) / 0.007)) * near;
		vec3 plain = part > 0.8 ? stuff : (part > 0.4 ? accent.rgb : vec3(1.0));
		plain *= 1.0 - 0.22 * seam * step(0.4, part);
		col = plain * COLOR.rgb;
		// dünner Stoff: etwas Licht scheint durch
		through = part > 0.4 ? col * 0.30 : vec3(0.0);
	} else if (UV2.x > 1.5) {
		metal = 0.6;
		rough = 0.5;
	} else if (UV2.x > 0.5) {
		col *= 0.92 + 0.12 * sin(UV.y * 140.0 + UV.x * 20.0);
		rough = 0.8;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = cloth > 0.5 ? 0.2 : 0.5;
	BACKLIGHT = through;
}
