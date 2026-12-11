// Wände, Böden und Decken der Räume im Bilderbuch-Stil (seit Etappe 6j; vorher einfache Platzhalter-Muster).
// Die Muster richten sich nach der Position in der Welt, deshalb passen sie nahtlos über alle Wände und den
// ganzen Boden. Alles wirkt von Hand gemacht: Putz mit Kellenstrichen, Dielen mit Maserung und weichen Kanten,
// Fliesen mit kleinen Farbunterschieden. Feine Muster blenden aus, sobald sie kleiner als ein paar Bildpunkte
// werden (sonst flimmert es); das Relief wird nie über Bildschirm-Ableitungen gerechnet (gäbe Treppchen).
// Seit der Design-Runde: Blümchentapete (kleine Blüten mit Blättchen, versetzt), Damast (Ornament Ton in Ton, seidig glänzend),
// Ranken (geschwungene Stiele mit Blättern und Beeren, wie alte englische Tapeten), Fischgrät (Parkett in Zickzack-Reihen) und
// Terrazzo (bunte Steinsplitter, poliert). Motive in accent_color.
shader_type spatial;

// Grundfarbe und zweite Farbe des Musters
uniform vec4 base_color : source_color = vec4(0.8, 0.75, 0.65, 1.0);
uniform vec4 second_color : source_color = vec4(0.7, 0.62, 0.52, 1.0);
// Welches Muster?
uniform int pattern : hint_enum("Einfarbig", "Dielen", "Schachbrett", "Streifen", "Kassetten", "Blümchen", "Damast", "Ranken", "Fischgrät", "Terrazzo") = 0;
// Farbe der Motive (Blüten, Beeren, Splitter)
uniform vec4 accent_color : source_color = vec4(0.86, 0.56, 0.52, 1.0);
// Dielen: Brettbreite, Schachbrett: Feldgröße, Streifen: Streifenbreite (in Metern)
uniform float tile_size = 0.5;
// Anteil des zweiten Farbstreifens (nur Streifen; 0.5 = gleich breit, 0.2 = schmale Balken)
uniform float stripe_ratio : hint_range(0.05, 0.95) = 0.5;
// Breite des Rahmens um jede Kassette (nur Kassetten, in Metern)
uniform float frame_width = 0.06;
// Länge eines Bretts (nur Dielen)
uniform float plank_length = 1.6;
// Fugen zwischen Brettern bzw. Fliesen
uniform float joint_width = 0.006;
uniform vec4 joint_color : source_color = vec4(0.12, 0.08, 0.05, 1.0);
// Leichte Flecken für einen natürlicheren Eindruck (0 = aus)
uniform float mottling : hint_range(0.0, 1.0) = 0.0;
uniform float mottling_scale = 1.5;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.85;
// Wie stark die Handarbeit zu sehen ist: Kellenstriche im Putz, Maserung im Holz, weiche Kanten (0 = glatt)
uniform float handmade : hint_range(0.0, 2.0) = 1.0;

// Frisch streichen (seit der großen Überarbeitung, BuildFeedback.paint_wipe): eine Kopie des ALTEN Belags liegt kurz als
// Überzug auf der Wand; um die Pinselstelle reveal_center wächst ein Loch (reveal_radius, Rand unruhig wie gestrichen) –
// so breitet sich die neue Farbe von dort aus. -1 = aus.
uniform vec3 reveal_center = vec3(0.0);
uniform float reveal_radius = -1.0;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x);
	float b = mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x);
	return mix(a, b, u.y);
}

float fbm(vec2 p) {
	return value_noise(p) * 0.55 + value_noise(p * 2.03 + 17.0) * 0.3 + value_noise(p * 4.1 + 43.0) * 0.15;
}

// Feines blendet aus, wenn eine Wiederholung (1/freq Meter) kleiner als etwa drei Bildpunkte wird
float detail_fade(float px, float freq) {
	return 1.0 - smoothstep(0.16, 0.45, px * freq);
}

// 1 direkt auf der Fuge, 0 abseits davon (nie schmaler als ein Bildpunkt – sonst flimmert die Fuge)
float joint_mask(float distance_to_edge, float px) {
	float w = max(joint_width, px * 1.2);
	return (1.0 - smoothstep(w * 0.5, w, distance_to_edge)) * min(1.0, joint_width / w * 1.6);
}

// Dielen: Abstand zur nächsten Fuge und Kennung des Bretts
float plank_edge(vec2 uv, out vec2 id, out float along_f) {
	float row = floor(uv.x / tile_size);
	// jedes Brett ist etwas anders lang
	float len = plank_length * (0.8 + 0.4 * hash(vec2(row, 3.0)));
	float along = uv.y / len + hash(vec2(row, 7.0));
	id = vec2(row, floor(along));
	along_f = fract(along) * len;
	float across = fract(uv.x / tile_size);
	float dx = min(across, 1.0 - across) * tile_size;
	float dy = min(fract(along), 1.0 - fract(along)) * len;
	return min(dx, dy);
}

// Fischgrät (französisch, „Chevron“): Spalten der Breite plank_length, darin schräge Bretter (Breite tile_size), Richtung je
// Spalte abwechselnd – so treffen sich die Bretter an den Spaltengrenzen im Zickzack. Liefert Abstand zur Fuge, Kennung und
// die Lage entlang des Bretts (für die Maserung).
float chevron_edge(vec2 uv, out vec2 id, out float along) {
	float column = floor(uv.x / plank_length);
	float xl = uv.x - column * plank_length;
	float dir = mod(column, 2.0) < 0.5 ? 1.0 : -1.0;
	float period = tile_size * 1.41421;
	float t = (uv.y + dir * xl) / period;
	id = vec2(column, floor(t));
	along = (xl - dir * uv.y) * 0.70711;
	float across = min(fract(t), 1.0 - fract(t)) * tile_size;
	float to_column = min(xl, plank_length - xl);
	return min(across, to_column);
}

// Terrazzo: je Zelle (2,5 cm) höchstens ein Splitter, unregelmäßig rund und eckig; liefert Deckung und Kennung
float terrazzo_chip(vec2 uv, float px, out vec2 chip_id) {
	float best = 0.0;
	chip_id = vec2(0.0);
	for (int layer = 0; layer < 2; layer++) {
		float cell_size = layer == 0 ? 0.05 : 0.022;
		vec2 q = uv / cell_size + float(layer) * vec2(0.37, 0.71);
		vec2 cell = floor(q);
		if (hash(cell + float(layer) * 9.1) > (layer == 0 ? 0.5 : 0.35)) {
			continue;
		}
		vec2 f = fract(q) - 0.5 - (vec2(hash(cell + 2.3), hash(cell + 5.7)) - 0.5) * 0.3;
		float a = hash(cell + 7.7) * 6.2832;
		f = vec2(cos(a) * f.x - sin(a) * f.y, sin(a) * f.x + cos(a) * f.y);
		// eckig-rund: Mischung aus Kreis und Quadrat, Rand etwas unruhig
		float r = mix(length(f), max(abs(f.x), abs(f.y) * 1.3), 0.55) + (value_noise(f * 9.0 + cell) - 0.5) * 0.08;
		float size = mix(0.18, 0.36, hash(cell + 3.3));
		float aa = px / cell_size;
		float m = 1.0 - smoothstep(size - aa, size + aa, r);
		if (m > best) {
			best = m;
			chip_id = cell + float(layer) * 31.0;
		}
	}
	return best;
}

float tile_edge(vec2 uv) {
	vec2 f = fract(uv / tile_size);
	vec2 d = min(f, 1.0 - f) * tile_size;
	return min(d.x, d.y);
}

// Höhe der Oberfläche in Metern (für das Relief): Kanten der Bretter und Fliesen sind weich abgerundet, Putz
// ist leicht wellig
float surface_height(vec2 uv, float px) {
	if (pattern == 1) {
		vec2 id;
		float along_f;
		float edge = plank_edge(uv, id, along_f);
		float bevel = 0.007;
		float h = smoothstep(0.0, bevel, edge) * 0.0016;
		// Bretter liegen nie ganz eben
		h += (hash(id + 11.0) - 0.5) * 0.0006;
		return h * detail_fade(px, 1.0 / bevel * 0.35);
	}
	if (pattern == 2) {
		float edge = tile_edge(uv);
		return smoothstep(0.0, 0.006, edge) * 0.0014 * detail_fade(px, 60.0);
	}
	if (pattern == 4) {
		float edge = tile_edge(uv);
		// vertieftes Feld mit schräger Kante
		return -smoothstep(frame_width, frame_width + 0.02, edge) * 0.006;
	}
	if (pattern == 8) {
		vec2 id;
		float along;
		float edge = chevron_edge(uv, id, along);
		float bevel = 0.006;
		return (smoothstep(0.0, bevel, edge) * 0.0015 + (hash(id + 11.0) - 0.5) * 0.0005) * detail_fade(px, 1.0 / bevel * 0.35);
	}
	if (pattern == 9) {
		// poliert: fast eben
		return fbm(uv * 2.0) * 0.0006;
	}
	if (pattern >= 5) {
		// Tapete: Papier, kaum Relief
		return fbm(uv * vec2(30.0, 24.0)) * 0.0004 * detail_fade(px, 30.0) + fbm(uv * 2.5) * 0.0008;
	}
	// Putz und Tapete: breite, flache Kellenstriche
	float h = fbm(uv * 3.0) * 0.0035;
	h += fbm(uv * vec2(14.0, 9.0) + 5.0) * 0.0009 * detail_fade(px, 14.0);
	return h;
}

void fragment() {
	if (reveal_radius >= 0.0) {
		vec3 d = world_pos - reveal_center;
		// Pinselstriche: waagerecht etwas weiter, Rand ausgefranst
		float wobble = 0.12 * sin(world_pos.y * 23.0 + world_pos.x * 7.0) + 0.08 * sin((world_pos.x + world_pos.z) * 31.0);
		if (length(d * vec3(0.8, 1.15, 0.8)) < reveal_radius * (1.0 + wobble)) {
			discard;
		}
	}
	// Flächen-Koordinaten: Boden und Decke nach x/z, Wände entlang der Wand (auch die schräge) und nach oben
	vec3 n_world = normalize(world_normal);
	vec3 tangent;
	vec3 bitangent;
	if (abs(n_world.y) > 0.5) {
		tangent = vec3(1.0, 0.0, 0.0);
		bitangent = vec3(0.0, 0.0, 1.0);
	} else {
		// Richtung entlang der Wand, immer mit demselben Vorzeichen (sonst spränge das Muster an Ecken)
		vec3 flat_n = normalize(vec3(n_world.x, 0.0, n_world.z));
		tangent = abs(flat_n.x) > abs(flat_n.z) ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
		// schräge Wände: entlang der Wand messen statt verzerrt auf eine Achse zu legen
		if (abs(abs(flat_n.x) - abs(flat_n.z)) < 0.9) {
			tangent = normalize(cross(vec3(0.0, 1.0, 0.0), flat_n));
			if (tangent.x + tangent.z * 0.001 < 0.0) {
				tangent = -tangent;
			}
		}
		bitangent = vec3(0.0, 1.0, 0.0);
	}
	vec2 uv = vec2(dot(world_pos, tangent), dot(world_pos, bitangent));
	// Größe eines Bildpunkts auf der Fläche in Metern
	float px = max(0.0004, -VERTEX.z * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y));

	vec3 color = base_color.rgb;
	float joint = 0.0;
	float rough = roughness_value;

	if (pattern == 1) {
		// Dielen: Reihen nebeneinander, jede Reihe gegeneinander versetzt, jedes Brett in eigenem Ton
		vec2 id;
		float along_f;
		float edge = plank_edge(uv, id, along_f);
		float tone = hash(id);
		color = mix(base_color.rgb, second_color.rgb, tone);
		color *= 0.94 + 0.12 * hash(id + 5.0);
		// Maserung: lange, leicht geschwungene Linien entlang des Bretts
		float warp = value_noise(vec2(uv.y * 1.3 + id.x * 3.1, id.y * 5.7)) * 0.05;
		float lines = value_noise(vec2((uv.x + warp) * 140.0 + id.y * 19.0, uv.y * 3.0 + id.x * 7.0));
		float broad = value_noise(vec2((uv.x + warp) * 38.0 + id.x * 13.0, uv.y * 1.1 + id.y * 3.0));
		float grain = (lines - 0.5) * 0.10 * detail_fade(px, 140.0) + (broad - 0.5) * 0.12 * detail_fade(px, 38.0);
		color *= 1.0 + grain * handmade;
		rough = clamp(rough + (broad - 0.5) * 0.12 * handmade, 0.0, 1.0);
		joint = joint_mask(edge, px);
	} else if (pattern == 2) {
		// Schachbrett mit Fugen, jede Fliese eine Spur anders
		vec2 cell = floor(uv / tile_size);
		color = mix(base_color.rgb, second_color.rgb, mod(cell.x + cell.y, 2.0));
		color *= 0.95 + 0.1 * hash(cell + 3.0) * handmade;
		float cloud = fbm(uv * 9.0 + cell * 2.7);
		color *= 1.0 + (cloud - 0.5) * 0.08 * handmade * detail_fade(px, 9.0);
		joint = joint_mask(tile_edge(uv), px);
	} else if (pattern == 3) {
		// Streifen (z. B. Tapete oder Holzbalken an der Decke): Kanten nie schärfer als ein Bildpunkt
		float f = fract(uv.x / (tile_size * 2.0));
		float w = clamp(px / (tile_size * 2.0), 0.0005, 0.2);
		float stripe = smoothstep(-w, w, stripe_ratio - f) * smoothstep(-w, w, f) + (1.0 - smoothstep(-w, w, 1.0 - f));
		stripe = clamp(stripe, 0.0, 1.0);
		color = mix(base_color.rgb, second_color.rgb, stripe);
	} else if (pattern == 4) {
		// Kassetten: helle Rahmen, vertiefte Felder mit leichtem Schatten am Rand
		float edge = tile_edge(uv);
		float frame = 1.0 - smoothstep(frame_width * 0.9, frame_width, edge);
		color = mix(second_color.rgb, base_color.rgb, frame);
		float shadow = smoothstep(frame_width, frame_width * 1.2, edge) * (1.0 - smoothstep(frame_width * 1.2, frame_width * 1.8, edge));
		color *= 1.0 - shadow * 0.3;
		joint = joint_mask(edge, px);
	} else if (pattern == 5) {
		// Blümchen: je Feld eine kleine Blüte mit zwei Blättchen, Felder versetzt, jede Blüte etwas gedreht
		vec2 g = uv / tile_size;
		g.y += mod(floor(g.x), 2.0) * 0.5;
		vec2 cell = floor(g);
		vec2 f = (fract(g) - 0.5 + (vec2(hash(cell + 1.3), hash(cell + 4.1)) - 0.5) * 0.25) * tile_size;
		float a = hash(cell) * 6.2832;
		vec2 q = vec2(cos(a) * f.x - sin(a) * f.y, sin(a) * f.x + cos(a) * f.y);
		float r = length(q);
		float th = atan(q.y, q.x);
		float petal_r = tile_size * 0.21 * (0.7 + 0.3 * cos(5.0 * th));
		float aa = px * 0.8;
		float bloom = 1.0 - smoothstep(petal_r - aa, petal_r + aa, r);
		float heart = 1.0 - smoothstep(tile_size * 0.055 - aa, tile_size * 0.055 + aa, r);
		// zwei Blättchen schräg unter der Blüte
		float leaves = 0.0;
		for (int k = 0; k < 2; k++) {
			float side = k == 0 ? 1.0 : -1.0;
			vec2 lc = q - vec2(side * tile_size * 0.24, -tile_size * 0.17);
			float la = side * 0.7;
			vec2 lq = vec2(cos(la) * lc.x - sin(la) * lc.y, sin(la) * lc.x + cos(la) * lc.y);
			float le = length(lq / vec2(tile_size * 0.14, tile_size * 0.06));
			leaves = max(leaves, 1.0 - smoothstep(1.0 - aa / (tile_size * 0.06), 1.0 + aa / (tile_size * 0.06), le));
		}
		float fine = detail_fade(px, 1.0 / (tile_size * 0.1));
		color = mix(color, second_color.rgb, leaves * fine);
		vec3 petal = accent_color.rgb * (0.9 + 0.2 * hash(cell + 8.8));
		color = mix(color, mix(base_color.rgb, petal, fine), bloom);
		color = mix(color, mix(petal, vec3(0.95, 0.78, 0.38), fine), heart);
	} else if (pattern == 6) {
		// Damast: großes Ornament (Medaillon) im Rautengitter, dazwischen kleine Blüten, alles gespiegelt und Ton in Ton; das
		// Muster glänzt seidig (weniger rau)
		vec2 cs = vec2(tile_size, tile_size * 1.4);
		vec2 g = uv / cs;
		float motif = 0.0;
		float aa = px;
		for (int k = 0; k < 2; k++) {
			// k = 0: Medaillon in der Zellmitte, k = 1: kleine Blüte an den Ecken (um eine halbe Zelle versetzt)
			vec2 gk = g + (k == 1 ? vec2(0.5) : vec2(0.0));
			vec2 f = fract(gk) - 0.5;
			vec2 p = vec2(abs(f.x), f.y) * cs;
			float s = tile_size;
			if (k == 0) {
				// Körper: Tropfen mit Rand und Kern
				vec2 bp = p - vec2(0.0, -0.03 * s);
				float body = length(bp / vec2(0.17 * s, 0.3 * s + bp.y * 0.25));
				float aa_n = aa / (0.17 * s);
				float ring = 1.0 - smoothstep(0.09 - aa_n, 0.09 + aa_n, abs(body - 0.86));
				float core = 1.0 - smoothstep(0.42 - aa / (0.17 * s), 0.42 + aa / (0.17 * s), body);
				// Blätter, die sich nach außen rollen (zwei je Seite)
				float leaves = 0.0;
				for (int j = 0; j < 2; j++) {
					vec2 lc = p - (j == 0 ? vec2(0.22 * s, 0.12 * s) : vec2(0.2 * s, -0.24 * s));
					float la = j == 0 ? 0.75 : -0.6;
					vec2 lq = vec2(cos(la) * lc.x - sin(la) * lc.y, sin(la) * lc.x + cos(la) * lc.y);
					float lw = j == 0 ? 0.055 : 0.045;
					leaves = max(leaves, 1.0 - smoothstep(1.0 - aa / (lw * s), 1.0 + aa / (lw * s), length(lq / vec2(0.15 * s, lw * s))));
				}
				// Knospe oben auf Stiel, Raute unten
				float bud = 1.0 - smoothstep(0.065 * s - aa, 0.065 * s + aa, length((p - vec2(0.0, 0.43 * s)) / vec2(0.8, 1.2)));
				float stem = (1.0 - smoothstep(0.012 * s - aa, 0.012 * s + aa, p.x)) * step(0.28 * s, p.y) * step(p.y, 0.4 * s);
				float diamond = 1.0 - smoothstep(0.06 * s - aa, 0.06 * s + aa, abs(p.x) + abs(p.y + 0.43 * s) * 0.8);
				motif = max(motif, max(max(ring, core), max(max(leaves, bud), max(stem, diamond))));
			} else {
				// kleine Blüte: vier runde Blätter um einen Punkt
				float r = length(p);
				float th = atan(p.y, p.x);
				float petals = 1.0 - smoothstep(0.0, aa, r - 0.085 * s * (0.6 + 0.4 * abs(cos(2.0 * th))));
				motif = max(motif, petals);
			}
		}
		float fine = detail_fade(px, 1.0 / (0.05 * tile_size));
		color = mix(base_color.rgb, second_color.rgb, motif * mix(0.5, 1.0, fine));
		rough = mix(rough, rough * 0.6, motif);
	} else if (pattern == 7) {
		// Ranken: geschwungene Stiele nach oben, Blätter abwechselnd links und rechts, ab und zu eine Beere
		float colw = tile_size;
		float column = floor(uv.x / colw);
		float wave_len = tile_size * 2.2;
		float phase = hash(vec2(column, 2.0)) * 6.2832;
		float stem_x = (column + 0.5) * colw + sin(uv.y / wave_len * 6.2832 + phase) * colw * 0.22;
		float slope_x = cos(uv.y / wave_len * 6.2832 + phase) * colw * 0.22 * 6.2832 / wave_len;
		float d_stem = abs(uv.x - stem_x) / sqrt(1.0 + slope_x * slope_x);
		float aa = px;
		float stem_w = tile_size * 0.016;
		float stem = 1.0 - smoothstep(stem_w - aa, stem_w + aa, d_stem);
		// Blätter: je halbe Welle eines, abwechselnd zur Seite
		float seg = floor(uv.y / (wave_len * 0.25));
		float side = mod(seg, 2.0) < 0.5 ? 1.0 : -1.0;
		float ly = (seg + 0.5) * wave_len * 0.25;
		float lx = (column + 0.5) * colw + sin(ly / wave_len * 6.2832 + phase) * colw * 0.22;
		vec2 lc = uv - vec2(lx + side * tile_size * 0.15, ly + tile_size * 0.06);
		float la = side * 0.9;
		vec2 lq = vec2(cos(la) * lc.x - sin(la) * lc.y, sin(la) * lc.x + cos(la) * lc.y);
		// Blattform: vorn spitz (Breite nimmt zur Spitze ab)
		float taper = 1.0 - 0.45 * clamp(lq.x / (tile_size * 0.17), -1.0, 1.0) * side;
		float leaf_e = length(lq / vec2(tile_size * 0.17, tile_size * 0.07 * taper));
		float leaf = 1.0 - smoothstep(1.0 - aa / (tile_size * 0.07), 1.0 + aa / (tile_size * 0.07), leaf_e);
		// Mittelrippe heller
		float rib = (1.0 - smoothstep(0.0, aa + tile_size * 0.005, abs(lq.y))) * leaf * step(abs(lq.x), tile_size * 0.15);
		// Beere neben jedem dritten Blatt
		float berry = 0.0;
		if (hash(vec2(column, seg)) < 0.3) {
			// kleine Blüte (fünf Blätter) auf der anderen Seite
			vec2 bc = uv - vec2(lx - side * tile_size * 0.12, ly - tile_size * 0.04);
			float bth = atan(bc.y, bc.x);
			float br = tile_size * 0.055 * (0.7 + 0.3 * cos(5.0 * bth));
			berry = 1.0 - smoothstep(br - aa, br + aa, length(bc));
		}
		float fine = detail_fade(px, 1.0 / (tile_size * 0.05));
		vec3 leaf_col = second_color.rgb * (0.85 + 0.3 * hash(vec2(column, seg) + 3.0));
		color = mix(color, leaf_col, max(stem, leaf) * mix(0.6, 1.0, fine));
		color = mix(color, leaf_col * 1.35, rib * 0.5 * fine);
		color = mix(color, accent_color.rgb, berry * fine);
	} else if (pattern == 8) {
		// Fischgrät (französisch): schräge Bretter im Zickzack, jedes Brett in eigenem Ton, Maserung entlang des Bretts
		vec2 id;
		float along;
		float edge = chevron_edge(uv, id, along);
		color = mix(base_color.rgb, second_color.rgb, hash(id));
		color *= 0.93 + 0.14 * hash(id + 5.0);
		float across_c = dot(uv, vec2(0.70711, mod(id.x, 2.0) < 0.5 ? 0.70711 : -0.70711));
		float lines = value_noise(vec2(across_c * 140.0 + id.y * 19.0, along * 3.0 + id.x * 7.0));
		float broad = value_noise(vec2(across_c * 38.0 + id.x * 13.0, along * 1.1 + id.y * 3.0));
		float grain = (lines - 0.5) * 0.1 * detail_fade(px, 140.0) + (broad - 0.5) * 0.12 * detail_fade(px, 38.0);
		color *= 1.0 + grain * handmade;
		rough = clamp(rough + (broad - 0.5) * 0.1 * handmade, 0.0, 1.0);
		joint = joint_mask(edge, px);
	} else if (pattern == 9) {
		// Terrazzo: heller Grund mit bunten Splittern (drei Töne), fein gesprenkelt, poliert
		vec2 chip_id;
		float chip = terrazzo_chip(uv, px, chip_id);
		float h = hash(chip_id + 1.7);
		vec3 chip_col = h < 0.4 ? second_color.rgb : (h < 0.75 ? accent_color.rgb : base_color.rgb * 0.45);
		chip_col *= 0.9 + 0.2 * hash(chip_id + 4.4);
		vec2 sc = floor(uv / 0.006);
		float speck = step(0.9, hash(sc)) * (1.0 - smoothstep(0.15, 0.3, length(fract(uv / 0.006) - 0.3 - 0.4 * vec2(hash(sc + 1.1), hash(sc + 2.2)))))
			* detail_fade(px, 160.0);
		color = mix(base_color.rgb, base_color.rgb * 0.7, speck * 0.6);
		color = mix(color, chip_col, chip * mix(0.55, 1.0, detail_fade(px, 40.0)));
	}

	if (pattern != 1 && pattern != 8) {
		// Von Hand gestrichen: große, weiche Wolken und feine Striche (bei Putz, Tapete, Fliesen, Kassetten)
		float cloud = fbm(uv * 0.9 + 3.0);
		float strokes = fbm(uv * vec2(7.0, 4.0) + 9.0);
		float amount = (pattern == 0 || pattern == 3) ? 1.0 : (pattern == 9 ? 0.25 : 0.5);
		color *= 1.0 + ((cloud - 0.5) * 0.09 + (strokes - 0.5) * 0.05 * detail_fade(px, 7.0)) * handmade * amount;
	}

	if (mottling > 0.0) {
		float m = value_noise(uv * mottling_scale) * 0.6 + value_noise(uv * mottling_scale * 4.0) * 0.4 * detail_fade(px, mottling_scale * 4.0);
		color *= 1.0 + (m - 0.5) * mottling;
	}

	ALBEDO = mix(color, joint_color.rgb, joint * joint_color.a);
	ROUGHNESS = rough;

	// Relief: Höhe an drei Stellen im Abstand eines Bildpunkts (nie dFdx/dFdy – die arbeiten in 2x2-Blöcken)
	if (handmade > 0.0) {
		float e = max(px, 0.0015);
		float h0 = surface_height(uv, px);
		float hu = surface_height(uv + vec2(e, 0.0), px);
		float hv = surface_height(uv + vec2(0.0, e), px);
		vec2 slope = vec2(hu - h0, hv - h0) / e * handmade;
		// in der Ferne flacher (sonst rauscht das Licht)
		slope *= 1.0 - smoothstep(6.0, 18.0, -VERTEX.z);
		vec3 bumped = normalize(n_world - tangent * slope.x - bitangent * slope.y);
		NORMAL = normalize((VIEW_MATRIX * vec4(bumped, 0.0)).xyz);
	}
}
