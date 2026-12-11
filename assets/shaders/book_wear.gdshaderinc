// Gemeinsam für book_spine.gdshader und book_loose.gdshader (seit der Design-Runde „22 Verbesserungen“):
// - Goldprägung: Der Buchrücken-Atlas (BookArt) trägt im Alpha-Kanal, wo Gold ist (1 = kein Gold, 0,25 = volles Gold).
//   Dort glänzt der Rücken metallisch – geht man am Regal vorbei, blitzen die Goldtitel im Licht auf.
// - Abgegriffen: Kopf und Fuß des Rückens, die Falze neben dem Rücken, die Ecken und Kanten der Deckel sind etwas heller
//   und stumpfer, wie vom vielen Anfassen. Wie sehr, ist je Titel verschieden (aus der Lage im Atlas, also bei allen
//   Exemplaren gleich); die meisten Bücher nur ein wenig.
// Werte: GameConfig book_foil_metallic, book_foil_roughness, book_wear_strength (gesetzt von BookLook und LooseBooks).

uniform float foil_metallic = 0.5;
uniform float foil_roughness = 0.3;
uniform float wear_strength = 0.6;

float bw_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float bw_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(bw_hash(i), bw_hash(i + vec2(1.0, 0.0)), u.x), mix(bw_hash(i + vec2(0.0, 1.0)), bw_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Gold etwas heller als die gezeichnete Farbe (ein Teil des Lichts geht in den metallischen Glanz)
vec3 book_foil_color(vec3 col, float foil) {
	return mix(col, col * 1.3, foil);
}

// Wie viel Gold an dieser Stelle des Rückens ist (0–1), aus dem Alpha des Atlas
float book_foil(float atlas_alpha) {
	return clamp((1.0 - atlas_alpha) / 0.75, 0.0, 1.0);
}

// Wie abgegriffen dieser Titel ist (0 = neu, 1 = sehr) – meist wenig, ab und zu ein richtig altes Lieblingsbuch
float book_wear(vec4 spine_rect) {
	float h = bw_hash(spine_rect.xy * 517.3 + spine_rect.zw * 91.1 + 3.7);
	return 0.15 + 0.85 * h * h;
}

// Wie stark eine Stelle abgerieben ist (0–1). part: 0 Rücken, 1 vorderer Einband, 2 hinterer Einband, 3 Kanten, 4 Seiten.
// uv: Rücken quer/hoch (0–1), Einband vom Rücken zur Vorderkante/hoch.
float book_rub(float part, vec2 uv, float wear) {
	float rub = 0.0;
	if (part < 0.5) {
		// Kopf und Fuß (oben und unten greift man das Buch) und die Falze am Rand des Rückens
		float ends = 1.0 - smoothstep(0.0, 0.035, min(uv.y, 1.0 - uv.y));
		float hinge = (1.0 - smoothstep(0.0, 0.14, min(uv.x, 1.0 - uv.x))) * bw_noise(vec2(uv.x * 4.0, uv.y * 30.0));
		rub = max(ends * (0.55 + 0.45 * bw_noise(vec2(uv.x * 6.0, uv.y * 3.0 + 7.0))), hinge * 0.55);
	} else if (part < 2.5) {
		// Ecken an der Vorderkante (oben und unten), dazu ein Hauch entlang der Vorderkante
		vec2 corner = vec2(1.0 - uv.x, min(uv.y, 1.0 - uv.y));
		rub = (1.0 - smoothstep(0.0, 0.09, length(corner))) * (0.6 + 0.4 * bw_noise(uv * 23.0));
		rub = max(rub, (1.0 - smoothstep(0.0, 0.03, corner.x)) * 0.35 * bw_noise(vec2(uv.y * 25.0, 2.0)));
	} else if (part < 3.5) {
		// Kanten der Deckel
		rub = 0.35;
	}
	return clamp(rub * wear * wear_strength, 0.0, 1.0);
}

// Abgeriebene Stelle: Stoff und Leder werden heller, blasser und stumpfer
vec3 book_rubbed(vec3 col, float rub) {
	float l = dot(col, vec3(0.3, 0.59, 0.11));
	vec3 worn = mix(vec3(l), col, 0.55) * 1.2 + vec3(0.05, 0.045, 0.035);
	return mix(col, worn, rub);
}
