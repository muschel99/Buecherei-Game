// Kleidung der Chibi-Figuren (seit Etappe 5c): eine Farbe je Kleidungsstück (Instanz-Wert),
// dazu die eingebaute Verschattung (UV2.x) und bei Schuhen eine helle Sohle: UV2.y = Höhe über
// dem Boden in m (glTF dreht v um: 1 - UV2.y).
// Saum (seit Etappe 6j): UV.x = Abstand zur Schnittlinie des Kleidungsstücks in m – was jenseits liegt (negativ), wird
// verworfen. So ist jeder Saum eine glatte Linie statt einer zackigen Kante; beide Seiten des Stoffs werden gezeichnet
// (man schaut am Saum auf die Innenseite).
// Feste Farben (seit Schritt 2 von .scratch/outfits): Teile mit Eckenfarbe behalten ihre eigene Farbe statt base_color –
// Deckkraft 0 = Stoff (Socken, Schnürsenkel, Hutband), Deckkraft 0,25 = Metall (Messingknöpfe). Ohne Eckenfarben (weiß,
// Deckkraft 1) nimmt das ganze Stück base_color.
// Unter einer Jacke (seit Schritt 4e, ClothingData.hides_top_sleeves): hide_sleeves = 1 verwirft die Ärmel des Oberteils
// (Zuschnitt-Teile ab 2, siehe chibi_pattern_uv.py) – Puffärmel und Bündchen drückten sonst durch die Ärmel der Jacke.
// Mehrere Lagen: layer_back rückt innere Stücke beim Zeichnen ein wenig nach hinten (chibi_layers.gdshaderinc).
// Muster (seit Schritt 3 von .scratch/outfits, ClothPattern): CUSTOM0 = (u, 1 - v, Nahtabstand, 1 - Zuschnitt-Teil) in m auf
// dem Stoff (tools/blender/chibi_pattern_uv.py; v = Höhe, u = um Körper, Arm oder Bein herum). Die Tangenten zeigen in
// Richtung u – Relief über NORMAL_MAP aus dem Gefälle der Muster (nie aus Bildschirm-Ableitungen). Feine Muster werden
// in der Ferne zur Mischfarbe (pattern_fade).
shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;

#include "res://assets/shaders/chibi_layers.gdshaderinc"

instance uniform vec4 base_color : source_color = vec4(0.8, 0.75, 0.6, 1.0);
instance uniform vec4 sole_color : source_color = vec4(0.86, 0.82, 0.74, 1.0);
// Sohle bis zu dieser Höhe (0 = keine Sohle, z. B. bei Hemd und Hose)
instance uniform float sole_height = 0.0;
// Muster: Art (ClothPattern.Kind), zwei Farben, Größe
instance uniform int pattern_kind = 0;
instance uniform vec4 pattern_color_a : source_color = vec4(0.25, 0.3, 0.45, 1.0);
instance uniform vec4 pattern_color_b : source_color = vec4(0.75, 0.35, 0.25, 0.0);
instance uniform float pattern_scale = 1.0;
// 1 = Ärmel ausblenden (unter einer Jacke)
instance uniform float hide_sleeves = 0.0;
// So viel (m) rückt diese Lage beim Zeichnen nach hinten (innere Stücke), negativ = nach vorn (Schal, Maßband)
instance uniform float layer_back = 0.0;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.8;
uniform float roughness : hint_range(0.0, 1.0) = 0.85;
// Feine Muster (Köper, Rippen, Stiche) ab dieser Entfernung (m) ausblenden: von x bis y
uniform vec2 pattern_fade = vec2(2.5, 6.0);
// Stärke des Reliefs (Rippen, Cord, Zopfstrick)
uniform float relief_strength : hint_range(0.0, 2.0) = 1.0;

varying vec4 pattern_uv;
varying float layer_push;

void vertex() {
	pattern_uv = CUSTOM0;
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = MODELVIEW_NORMAL_MATRIX * NORMAL;
	TANGENT = MODELVIEW_NORMAL_MATRIX * TANGENT;
	BINORMAL = MODELVIEW_NORMAL_MATRIX * BINORMAL;
	// nie weiter zurück als hoch über dem Boden (1 - UV2.y) – sonst versänke die Sohle im Pflaster
	layer_push = IN_SHADOW_PASS ? 0.0 : min(layer_back, max(1.0 - UV2.y, 0.0));
	VERTEX = layer_shift(VERTEX, layer_push, PROJECTION_MATRIX);
}

// --- Hilfen ---------------------------------------------------------------------------------------------------------

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

// weiche Kante (Breite w) für Bänder: 1 innerhalb |x| < half
float band(float x, float half_width, float w) {
	return 1.0 - smoothstep(half_width - w, half_width + w, abs(x));
}

// Band, das in der Ferne in seinen Flächenanteil share übergeht (wird die weiche Kante breiter als das Band, sieht man
// nur noch die Mischfarbe – kein Flimmern und keine Moiré-Streifen)
float band_avg(float x, float half_width, float w, float share) {
	return mix(band(x, half_width, w), share, smoothstep(0.5 * half_width, 2.0 * half_width, w));
}

// Abstand zum nächsten Vielfachen von period (gegen Mitte gezählt: -period/2 … period/2)
float centered(float x, float period) {
	return (fract(x / period + 0.5) - 0.5) * period;
}

// --- Muster ---------------------------------------------------------------------------------------------------------
// q = (u, v) in m, fw = Breite eines Bildpunkts auf dem Stoff (gegen Flimmern), near = 1 nah … 0 fern (feine Teile aus)
// col = Farbe (vorher Grundfarbe). Relief: Höhe je Muster (relief_height), daraus das Gefälle (Unterschied der Höhe an
// zwei nahen Punkten auf dem Stoff – kein Bildschirm-Gefälle).

// Querstreifen (color_a), dazu eine dünne Linie in color_b (wenn Deckkraft)
void pattern_stripes(vec2 q, float fw, float near, inout vec3 col) {
	float period = 0.024 * pattern_scale;
	// leicht unregelmäßig wie gestrickt
	float y = q.y + 0.0006 * sin(q.x * 37.0) * near;
	float stripe = band_avg(centered(y, period), period * 0.22, fw, 0.44);
	col = mix(col, pattern_color_a.rgb, stripe);
	if (pattern_color_b.a > 0.5) {
		float line = band_avg(centered(y + period * 0.5, period), period * 0.045, fw, 0.09);
		col = mix(col, pattern_color_b.rgb, line);
	}
}

// Faden eines Karos quer zu x: Grundfarbe, breites Band (color_a), dunkle Doppelstreifen, feine Linie (color_b)
vec3 tartan_thread(float x, float fw, vec3 ground) {
	float period = 0.075 * pattern_scale;
	float a = abs(centered(x, period)) / period;
	float w = fw / period;
	vec3 c = ground;
	vec3 dark = mix(ground, pattern_color_a.rgb, 0.5) * 0.42;
	c = mix(c, pattern_color_a.rgb, band_avg(a, 0.17, w, 0.34));
	c = mix(c, dark, band_avg(a - 0.235, 0.02, w, 0.08));
	c = mix(c, dark, band_avg(a - 0.30, 0.012, w, 0.048));
	if (pattern_color_b.a > 0.5) {
		c = mix(c, pattern_color_b.rgb, band_avg(a - 0.5, 0.024, w, 0.048));
	}
	return c;
}

void pattern_tartan(vec2 q, float fw, float near, inout vec3 col) {
	vec3 warp = tartan_thread(q.x, fw, col);
	vec3 weft = tartan_thread(q.y, fw, col);
	// Köperbindung: je zwei Fäden schräg versetzt oben – in der Ferne die Mischung beider Farben
	float th = 0.0011 * pattern_scale;
	float k = floor(q.x / th) + floor(q.y / th);
	float twill = step(2.0, mod(k, 4.0));
	float fine = near * (1.0 - smoothstep(0.35 * th, 0.9 * th, fw));
	col = mix(mix(weft, warp, 0.5), mix(weft * 0.96, warp * 1.03, twill), fine);
}

// Cord: Rippen der Länge nach (entlang v), Täler dunkler, Glanz (color_a) auf den Rippen
float cord_profile(float u) {
	float w = 0.0032 * pattern_scale;
	float f = fract(u / w) * 2.0 - 1.0;
	return max(1.0 - f * f, 0.0);
}

void pattern_corduroy(vec2 q, float fw, float near, inout vec3 col) {
	float w = 0.0032 * pattern_scale;
	// schon ab etwa 8 Bildpunkten je Rippe ausblenden (sonst Moiré-Streifen auf mittlere Entfernung)
	float fine = near * (1.0 - smoothstep(0.12 * w, 0.35 * w, fw));
	float h = cord_profile(q.x);
	vec3 ribbed = col * mix(0.78, 1.04, h);
	ribbed = mix(ribbed, pattern_color_a.rgb, 0.18 * pow(h, 6.0));
	col = mix(col * 0.94, ribbed, fine);
}

// Jeans: Köper schräg (color_a = helle Querfäden), leichte Streifen der Fäden, Ziernähte (color_b) an Nähten und Säumen
void pattern_denim(vec2 q, float fw, float near, float seam, float hem, inout vec3 col) {
	float th = 0.0013 * pattern_scale;
	float fine = near * (1.0 - smoothstep(0.35 * th, 0.9 * th, fw));
	float tw = 0.5 + 0.5 * sin(6.2831853 * (q.x + q.y) / (3.0 * th));
	// Fäden ungleich dick: feine Längsstreifen, dazu größere helle und dunkle Stellen
	float slub = hash12(vec2(floor(q.x / 0.0025), floor(q.y / 0.04))) - 0.5;
	float mottle = hash12(floor(q / 0.03)) - 0.5;
	vec3 woven = mix(col, pattern_color_a.rgb, 0.05 + 0.13 * tw) * (1.0 + 0.10 * slub);
	col = mix(mix(col, pattern_color_a.rgb, 0.10), woven, fine) * (1.0 + 0.06 * mottle * near);
	// an Nähten und Säumen etwas heller abgerieben, direkt in der Naht eine Rinne
	float worn = (1.0 - smoothstep(0.0, 0.006, seam)) + (1.0 - smoothstep(0.0, 0.008, hem));
	col = mix(col, pattern_color_a.rgb, 0.10 * min(worn, 1.0));
	col *= mix(0.68, 1.0, smoothstep(0.0, 0.0018, seam));
	// Ziernähte: zwei Reihen Stiche neben jeder Naht und über jedem Saum
	float dash = step(0.35, fract((q.x + q.y) / 0.0055));
	float sw = max(fw, 0.0003);
	float lines = max(band(seam - 0.0035, 0.0005, sw), band(seam - 0.0068, 0.0005, sw));
	lines = max(lines, max(band(hem - 0.0045, 0.0005, sw), band(hem - 0.0080, 0.0005, sw)));
	float stitch_near = 1.0 - smoothstep(0.0009, 0.0022, fw);
	col = mix(col, pattern_color_b.rgb, lines * dash * stitch_near * step(0.5, pattern_color_b.a));
}

// Rippenstrick: rechte Maschen erhaben, linke vertieft; in den rechten Maschen kleine V
float rib_height(vec2 q) {
	float r = 0.0055 * pattern_scale;
	float c = centered(q.x, r) / r;
	float knit = 0.5 + 0.5 * cos(6.2831853 * c);
	float row = 0.0042 * pattern_scale;
	float vee = 0.5 + 0.5 * cos(6.2831853 * (q.y / row + abs(c) * 1.4));
	return knit * (0.85 + 0.15 * vee);
}

// Zopfstrick: zwei Stränge kreuzen sich (wie ein Seil), daneben linke Maschen und je eine rechte Rippe; am Saum Rippen
float cable_height(vec2 q, float hem) {
	float s = pattern_scale;
	float c = centered(q.x, 0.05 * s);
	float a = abs(c);
	float h;
	if (a < 0.0105 * s) {
		float x = c / (0.0105 * s);
		float y = q.y / (0.03 * s);
		float xa = 0.52 * cos(3.1415927 * y);
		float ha = sqrt(max(1.0 - pow((x - xa) / 0.5, 2.0), 0.0));
		float hb = sqrt(max(1.0 - pow((x + xa) / 0.5, 2.0), 0.0));
		bool a_top = sin(3.1415927 * y) < 0.0;
		h = max(ha * (a_top ? 1.0 : 0.72), hb * (a_top ? 0.72 : 1.0));
		float row = 0.0040 * s;
		h *= 0.9 + 0.1 * (0.5 + 0.5 * cos(6.2831853 * q.y / row));
	} else if (a < 0.0135 * s) {
		h = 0.05;
	} else if (a < 0.0185 * s) {
		float x = (a - 0.016 * s) / (0.0025 * s);
		h = 0.55 * max(1.0 - x * x, 0.0);
	} else {
		// linke Maschen: kleine Noppen
		vec2 g = q / vec2(0.0035, 0.003) / s;
		vec2 f = fract(g + vec2(0.5 * mod(floor(g.y), 2.0), 0.0)) - 0.5;
		h = 0.18 * max(1.0 - 4.0 * dot(f, f), 0.0);
	}
	// Bündchen am Saum (Hals, Ärmel, unten): Rippen
	float cuff = 1.0 - smoothstep(0.018, 0.024, hem);
	return mix(h, rib_height(q) * 0.8, cuff);
}

// Streublümchen: fünf Blütenblätter (color_a), Mitte (color_b), verstreut in zwei versetzten Rastern
void pattern_flowers(vec2 q, float fw, float near, float panel, inout vec3 col) {
	float cell = 0.032 * pattern_scale;
	vec3 base = col;
	float cover = 0.0;
	for (int layer = 0; layer < 2; layer++) {
		vec2 g = q / cell + float(layer) * vec2(0.5, 0.37);
		vec2 id = floor(g);
		vec2 h = hash22(id + vec2(panel * 7.13, float(layer) * 13.7));
		if (h.x < 0.22) {
			continue;
		}
		vec2 p = (fract(g) - 0.5 - (h - 0.5) * 0.45) * cell;
		float r = length(p);
		float ang = atan(p.y, p.x) + h.y * 6.2831853;
		float size = 0.0056 * pattern_scale * (0.8 + 0.4 * h.x);
		float petal = size * (0.5 + 0.5 * abs(cos(2.5 * ang)));
		float aa = max(fw, 0.00015);
		float bloom = 1.0 - smoothstep(petal - aa, petal + aa, r);
		float middle = 1.0 - smoothstep(size * 0.28 - aa, size * 0.28 + aa, r);
		col = mix(col, pattern_color_a.rgb, bloom);
		if (pattern_color_b.a > 0.5) {
			col = mix(col, pattern_color_b.rgb, middle);
		}
		cover += 0.11;
	}
	// in der Ferne nur die Mischfarbe (kein Flimmern)
	float far_mix = near * (1.0 - smoothstep(0.0016, 0.004, fw));
	col = mix(mix(base, pattern_color_a.rgb, 0.18), col, far_mix);
}

// Patchwork: Flicken in Grundfarbe, color_a, color_b und Abstufungen, manche mit Punkten, Streifen oder Vichy-Karo,
// dazwischen Nahtrinnen mit Stichen
float patch_edge(vec2 q) {
	float ps = 0.04 * pattern_scale;
	vec2 f = fract(q / ps);
	return min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * ps;
}

void pattern_patchwork(vec2 q, float fw, float near, float panel, inout vec3 col) {
	float ps = 0.04 * pattern_scale;
	vec2 id = floor(q / ps);
	float h = hash12(id + vec2(panel * 3.71, panel * 1.37));
	float h2 = hash12(id * 1.7 + vec2(11.3, panel));
	vec3 base = col;
	vec3 b = pattern_color_b.a > 0.5 ? pattern_color_b.rgb : mix(base, pattern_color_a.rgb, 0.5) * 1.1;
	vec3 tint = h < 0.2 ? base : (h < 0.4 ? pattern_color_a.rgb : (h < 0.6 ? b : (h < 0.8 ? base * 0.78 : mix(base, pattern_color_a.rgb, 0.5))));
	vec3 accent = mix(tint, vec3(0.95, 0.92, 0.84), 0.6);
	vec2 lp = q;
	float aa = max(fw, 0.0002);
	float motif = 0.0;
	if (h2 < 0.25) {
		vec2 f = fract(lp / 0.009) - 0.5;
		motif = 1.0 - smoothstep(0.18 - aa / 0.009, 0.18 + aa / 0.009, length(f));
	} else if (h2 < 0.45) {
		motif = band(centered(lp.x + lp.y, 0.009), 0.0018, aa);
	} else if (h2 < 0.62) {
		motif = 0.5 * (band(centered(lp.x, 0.008), 0.002, aa) + band(centered(lp.y, 0.008), 0.002, aa));
	}
	float fine = near * (1.0 - smoothstep(0.0008, 0.002, fw));
	col = mix(tint, accent, motif * fine);
	// Nahtrinne und Stiche
	float e = patch_edge(q);
	col *= mix(0.72, 1.0, smoothstep(0.0, 0.0016, e));
	float dash = step(0.4, fract((q.x + q.y) / 0.0055));
	float stitch = band(e - 0.0032, 0.0005, max(fw, 0.0003)) * dash * (1.0 - smoothstep(0.0009, 0.0022, fw));
	col = mix(col, vec3(0.93, 0.89, 0.80), stitch);
}

// Zopfstrick grob (für die Ferne): je Streifen die mittlere Höhe – Zöpfe, Rippen und linke Maschen als Flächen
float cable_coarse(vec2 q, float hem) {
	float s = pattern_scale;
	float a = abs(centered(q.x, 0.05 * s));
	float h = a < 0.0105 * s ? 0.70 : (a < 0.0135 * s ? 0.05 : (a < 0.0185 * s ? 0.36 : 0.06));
	float cuff = 1.0 - smoothstep(0.018, 0.024, hem);
	return mix(h, 0.44, cuff);
}

// Größe der feinsten Einzelheit je Muster (m) – danach richtet sich, wann Relief und Maschen ausgeblendet werden
float relief_period(int kind) {
	if (kind == 3) {
		return 0.0032;
	} else if (kind == 5 || kind == 6) {
		return 0.0055;
	} else if (kind == 8) {
		return 0.006;
	}
	return 0.02;
}

// Höhe des Reliefs (0 … 1) je Muster an der Stelle q (hem = Abstand zum Saum)
float relief_height(int kind, vec2 q, float hem) {
	if (kind == 3) {
		return cord_profile(q.x);
	} else if (kind == 5) {
		return rib_height(q);
	} else if (kind == 6) {
		return cable_height(q, hem);
	} else if (kind == 8) {
		return smoothstep(0.0, 0.006, patch_edge(q));
	}
	return 0.0;
}

// Tiefe des Reliefs in m je Muster
float relief_depth(int kind) {
	if (kind == 3) {
		return 0.0005;
	} else if (kind == 5) {
		return 0.0006;
	} else if (kind == 6) {
		return 0.0016;
	} else if (kind == 8) {
		return 0.0010;
	}
	return 0.0;
}

// Prüfmuster (nur zum Nachsehen: Zuschnitt, Nähte, Richtung des Reliefs): Felder 2 cm, u rot, v grün, Rippen quer
void pattern_debug(vec2 q, float fw, inout vec3 col, inout vec2 grad) {
	vec2 cell = floor(q / 0.02);
	float checker = mod(cell.x + cell.y, 2.0);
	col = mix(vec3(0.85), vec3(0.35), checker);
	col.r = mix(col.r, 1.0, band(centered(q.x, 0.1), 0.002, fw));
	col.g = mix(col.g, 1.0, band(centered(q.y, 0.1), 0.002, fw));
	float ph = q.y / 0.01 * 6.2831853;
	grad = vec2(0.0, cos(ph) * 6.2831853 / 0.01 * 0.0006);
}

void fragment() {
	if (UV.x < -0.00002 || (hide_sleeves > 0.5 && pattern_uv.w < -0.5)) {
		discard;
	}
	LIGHT_VERTEX = layer_shift(VERTEX, -layer_push, PROJECTION_MATRIX);
	float ao = mix(1.0, UV2.x, ao_strength);
	// Naht und Schatten am Rand aufgesetzter Lagen (Kragen, Tasche, Umschlag; chibi_garments.patch): 1 - UV.y = Breite in
	// halben mm (ganze Zahl) + Stärke (Rest). Wird der Rand schmaler als ein Bildpunkt, blendet er aus (kein Flimmern).
	float rim = max(1.0 - UV.y, 0.0);
	float rim_width = floor(rim + 0.001) * 0.0005;
	if (rim_width > 0.0) {
		float seen = 1.0 - smoothstep(0.7, 2.0, fwidth(UV.x) / rim_width);
		ao *= 1.0 - fract(rim) * seen * (1.0 - smoothstep(0.0, rim_width, UV.x));
	}
	float height = 1.0 - UV2.y;
	float w = max(fwidth(height), 0.0002);
	float sole = clamp(0.5 - (height - sole_height) / w, 0.0, 1.0) * step(0.0001, sole_height);
	bool fixed_color = COLOR.a < 0.5;
	float metal = (fixed_color && COLOR.a > 0.125) ? 1.0 : 0.0;
	vec3 tint = fixed_color ? COLOR.rgb : base_color.rgb;
	vec2 grad = vec2(0.0);
	if (pattern_kind > 0 && !fixed_color) {
		vec2 q = vec2(pattern_uv.x, 1.0 - pattern_uv.y);
		float seam = pattern_uv.z;
		float panel = 1.0 - pattern_uv.w;
		float hem = UV.x;
		float fw = max(max(fwidth(q.x), fwidth(q.y)), 0.00005);
		float near = 1.0 - smoothstep(pattern_fade.x, pattern_fade.y, length(VERTEX));
		if (pattern_kind == 1) {
			pattern_stripes(q, fw, near, tint);
		} else if (pattern_kind == 2) {
			pattern_tartan(q, fw, near, tint);
		} else if (pattern_kind == 3) {
			pattern_corduroy(q, fw, near, tint);
		} else if (pattern_kind == 4) {
			pattern_denim(q, fw, near, seam, hem, tint);
		} else if (pattern_kind == 5 || pattern_kind == 6) {
			// feine Maschen in der Ferne zur Mischung (kein Flimmern); die groben Zöpfe bleiben länger, ganz fern
			// nur noch die Mischfarbe
			float r = 0.0055 * pattern_scale;
			float detail = near * (1.0 - smoothstep(0.12 * r, 0.35 * r, fw));
			float h_far = pattern_kind == 6 ? cable_coarse(q, hem) : 0.55;
			h_far = mix(h_far, 0.36, smoothstep(0.004, 0.012, fw));
			float h = mix(h_far, relief_height(pattern_kind, q, hem), detail);
			tint *= mix(0.80, 1.04, h);
			tint = mix(tint, pattern_color_a.rgb, 0.12 * pow(h, 4.0) * detail);
		} else if (pattern_kind == 7) {
			pattern_flowers(q, fw, near, panel, tint);
		} else if (pattern_kind == 8) {
			pattern_patchwork(q, fw, near, panel, tint);
		} else if (pattern_kind == 99) {
			pattern_debug(q, fw, tint, grad);
		}
		float depth = relief_depth(pattern_kind) * pattern_scale;
		if (depth > 0.0) {
			// Gefälle aus der Höhe an zwei nahen Punkten je Richtung; feines Relief in der Ferne glatt
			float period = relief_period(pattern_kind) * pattern_scale;
			float e = min(0.00035 * pattern_scale, period * 0.08);
			float hu = relief_height(pattern_kind, q + vec2(e, 0.0), hem) - relief_height(pattern_kind, q - vec2(e, 0.0), hem);
			float hv = relief_height(pattern_kind, q + vec2(0.0, e), hem) - relief_height(pattern_kind, q - vec2(0.0, e), hem);
			float sharp = 1.0 - smoothstep(0.12 * period, 0.35 * period, fw);
			grad = vec2(hu, hv) / (2.0 * e) * depth * sharp;
		}
		grad *= near * relief_strength;
	}
	ALBEDO = mix(tint, sole_color.rgb, sole * (fixed_color ? 0.0 : 1.0)) * ao;
	// Gefälle → Normale im Raum der Tangenten (x = Richtung u, y = Richtung v)
	NORMAL_MAP = normalize(vec3(-grad, 1.0)) * 0.5 + 0.5;
	ROUGHNESS = mix(roughness, 0.5, metal);
	METALLIC = metal * 0.35;
	SPECULAR = 0.25;
}
