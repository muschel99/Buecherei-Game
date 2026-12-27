// Gemeinsamer Teil der Bilderbuch-Shader (storybook.gdshader, storybook_plant.gdshader).
// Bilderbuch-Stil (Modegeschäft "Zwirn und Zwirbel", tools/blender/build_storybook_shop.py):
// rechnet die Blender-Materialien im Spiel nach – ohne Bilddateien, alles aus der Lage im Modell.
//   Grundfarbe x Farbton je Teil (Vertex-Farbe "tint" aus Blender) x leichte Flecken,
//   dazu je nach Art (grain) Holzmaserung, Ziegel, Steinstruktur, Gewebe oder Putz als feines Relief.
// Ein Material je Blender-Material (assets/materials/storybook/*.tres, vom Bau-Script geschrieben).
// Lage im Modell: Godot-Koordinaten (x rechts, y oben, z nach vorn) – in Blender (x, -z, y).
uniform vec4 base_color : source_color = vec4(0.9, 0.85, 0.75, 1.0);
// Zweite Farbe: Streifen (Markise) bzw. Fugen der Ziegel
uniform vec4 second_color : source_color = vec4(0.75, 0.35, 0.27, 1.0);
// 0 Putz, 1 Stein, 2 Holz, 3 Ziegel, 4 Gewebe, 5 Blatt, 6 glatt, 7 Lack (gestrichenes Holz),
// 8 Quader (große, runde Steinblöcke), 9 Bretter (waagerechte Holzverschalung, seit Etappe 6b), 10 Rasen (seit dem Feinschliff
// am Garten: Flecken, Büschel, feine Halme, ab und zu Gänseblümchen – nach der Lage im Modell, ohne Nähte zwischen Teilen)
uniform int grain = 0;
// Breite der Streifen in m (0 = keine)
uniform float stripe_width = 0.0;
// Flecken: Helligkeit wandert um +-vary, Größe über blot_scale
uniform float vary = 0.08;
uniform float blot_scale = 4.0;
uniform float bump_strength = 0.25;
uniform float rough = 0.85;
uniform float metal = 0.0;
uniform vec4 emission_color : source_color = vec4(1.0, 0.75, 0.45, 1.0);
uniform float emission_energy = 0.0;
// Innenräume leuchten leicht in ihrer eigenen Farbe (keine Lampen-Lichter im Spiel)
uniform float glow = 0.0;
// Stoffmuster (seit Etappe 6, Möbel): 0 keins, 1 Vichy-Karo, 2 Blümchen, 3 Schottenkaro.
// Karo: base_color = Karofarbe, third_color = heller Grund. Blümchen: base_color = Grund,
// second_color = Blüten, third_color = Blütenmitte. Schottenkaro: base_color = Grund,
// second_color und third_color = Streifen. Farbvarianten ändern base_color.
uniform int pattern = 0;
// Größe eines Musterfelds in m (ein Karo, eine Blume)
uniform float pattern_size = 0.04;
uniform vec4 third_color : source_color = vec4(0.95, 0.91, 0.82, 1.0);
// Verwitterung (seit Etappe 6c, alte Bücherei-Fassade): 0 = neu … 1 = alt. Mauerwerk: Reste von altem
// Putz in weather_color, abgeplatzte Stellen, Risse, einzelne fehlende Steine, Schmutzstreifen, ein Hauch
// Moos unten. Anstrich: abblätternde Farbe (darunter weather_color), ausgeblichen. Putz: Risse und Flecken.
uniform float weather = 0.0;
// Saubere Seite (seit Etappe 6j): wo dot(Lage, xyz) > w gilt, verwittert nichts – die Innenseite von Fensterrahmen
// und Türblatt der Bücherei (drinnen regnet es nicht; vorher blätterte die Farbe auch innen ab). xyz = 0: aus.
uniform vec4 weather_clean_side = vec4(0.0);
uniform vec4 weather_color : source_color = vec4(0.84, 0.78, 0.68, 1.0);
// Wie viel Farbe abgeblättert ist (seit Etappe 8d, Holzhäuschen im Garten: „abgekratztes Blau, helles Holz schaut durch“):
// 0 = wie bei der Bücherei-Fassade (nur einzelne Stellen) … 1 = gut die Hälfte; nur Anstrich (grain 7) mit weather > 0.
uniform float peel = 0.0;
// Holzmaserung je Brett (seit dem Feinschliff am Holzhäuschen, Wunsch der Entwicklerin: „mehr Holzmaserung sehen, auch da, wo
// Farbe ist“): 0 = aus, 1 = kräftig. Das Bau-Script legt jedem Brett Koordinaten in UV (x entlang der Faser, y quer, in m;
// storybook_common.board_uv). Holz (grain 2): Jahresringe, feine Poren, ab und zu ein Ast. Anstrich (grain 7): die Maserung
// drückt sich durch die Farbe, die Farbe ist längs der Faser abgerieben und blättert in Streifen ab, darunter graues altes Holz.
uniform float board_grain = 0.0;

// Die Häuser bekommen von HouseFacade immer diese Werte – hier ohne Wirkung
#ifndef REST_POSITION
instance uniform vec4 wall_color : source_color = vec4(1.0);
instance uniform vec4 door_color : source_color = vec4(1.0);
instance uniform vec4 accent_color : source_color = vec4(1.0);
instance uniform int wall_layer = -1;
// Ladenlicht (seit dem zweiten Nachtest der Überarbeitung, ShopGlow): -1 = kein Laden; sonst 0 = Licht aus (Verkäufer nicht
// da) … 1 = an. Gilt nur fürs Erdgeschoss (bis SHOP_FLOOR_TOP über dem Modell) – oben wohnen Leute (window_glow wie sonst).
instance uniform float shop_lit = -1.0;
const float SHOP_FLOOR_TOP = 3.0;
// Laternenglas (seit der Design-Runde): jede Laterne geht für sich an und aus (main.gd, Laternen nacheinander mit kurzem
// Flackern) – 0 = aus (mattes Glas in lamp_off_color, kein Leuchten) … 1 = an; -1 = wie alle (lamps_on, z. B. Laternen einer
// neuen Fassade). Wirkt nur mit lamp_glass.
instance uniform float lamp_level = -1.0;
// Winter (seit dem 22.12.2026, .scratch/winter): snow_mode 0 = draußen, die Schnee-Höhenkarte sagt, wo Schnee liegt; 1 = fährt
// herum (Autos: Schnee auf dem Dach, auch unter dem Torbogen); 2 = kein Winter (Fahrräder, was Leute tragen, Bilder im Menü).
// SnowMap setzt es für alles, was zum Leben auf der Straße gehört.
instance uniform int snow_mode = 0;
// Laub und Blüten draußen fallen im Winter ab, Stamm und Äste bleiben. winter_keep: 0 = kahl, 1 = das grüne Laub bleibt (Hecken,
// Buchs, Lorbeer …; Blüten fallen ab), 2 = alles bleibt (Heide, Winter-Stiefmütterchen, Blumen-Eimer). Greenery setzt es je
// Pflanzen-Gruppe (GameConfig.winter_green_*, winter_bloom_*); Material „immergrün“ zählt mindestens wie 1.
instance uniform float winter_keep = 0.0;
#endif
uniform bool lamp_glass = false;
// Dächer (seit der Design-Runde; roof = true setzen die Bau-Scripts für alle „Dachziegel …“): Ziegel in Flecken etwas heller und
// dunkler getönt, Moos in Flecken (mehr auf der Schattenseite nach Norden, +z), helle Flechten-Tupfen. Aus der Ferne bleibt nur
// der Farbton.
uniform bool roof = false;
uniform float roof_moss = 0.55;
uniform vec4 roof_moss_color : source_color = vec4(0.36, 0.43, 0.19, 1.0);
uniform float roof_lichen = 0.5;
uniform vec4 roof_lichen_color : source_color = vec4(0.84, 0.79, 0.56, 1.0);
uniform float lamps_on = 1.0;
uniform vec3 lamp_off_color : source_color = vec3(0.86, 0.87, 0.82);

// Wind (Markisenstoff): so weit (m) schwingt der Stoff; wie stark jede Ecke mitgeht, steht im
// Alpha der Vertex-Farbe (1 = fest, z. B. am Kasten und an der Stange; 0 = frei, unten am Volant).
// Feste Teile haben Alpha 1 und bewegen sich nie.
uniform float wind_strength = 0.0;
global uniform float weather_wind;
// Immergrün (seit Etappe 8d, Wunsch der Entwicklerin): Buchs, Efeu, Olive, Lorbeer … färben sich im Herbst nicht.
uniform bool evergreen = false;
#include "res://assets/shaders/snow.gdshaderinc"

varying vec3 model_pos;
varying vec3 model_normal;

#ifdef REST_POSITION
// Tiere (seit Etappe 6g, storybook_animal.gdshader): Muster aus der Ruhehaltung (UV = x, y; UV2.x = z – vom
// Bau-Script tools/blender/build_animals.py eingetragen), sonst rutscht das Fell beim Laufen unter den
// Flecken hindurch. Tigerstreifen (Katzen): tabby = Stärke (0 = keine), tabby_color = Farbe der Streifen
// (wird mit der Fellfarbe malgenommen), tabby_scale = Streifen je Meter.
uniform float tabby = 0.0;
uniform vec4 tabby_color : source_color = vec4(0.55, 0.4, 0.3, 1.0);
uniform float tabby_scale = 13.0;
// Farbmaske im Netz (UV2.y, seit Etappe 6h): > 0 = Brust/Kehle bzw. helles Fell (second_color), < 0 = Kappe/Hals
// (third_color); mask_from = ab welchem Maskenwert die Farbe beginnt, mask_soft = wie weich der Übergang ist.
// Mit mask_shimmer > 0 schillert die dritte Farbe je nach Blickwinkel nach shimmer_color (Taubenhals).
uniform float mask_from = 0.25;
uniform float mask_soft = 0.35;
uniform float mask_shimmer = 0.0;
uniform vec4 shimmer_color : source_color = vec4(0.45, 0.25, 0.55, 1.0);
varying float animal_mask;
#endif

#ifdef CAT_FACE
// Gemaltes Katzengesicht (storybook_cat.gdshader). Lage in der Ruhehaltung (Godot: x = links der Katze, y oben,
// z vorn), eingetragen vom Bau-Script: linkes Auge (das rechte ist gespiegelt), Achsen quer (nach außen) und hoch.
uniform vec3 eye_center = vec3(0.034, 0.198, 0.167);
uniform vec3 eye_right = vec3(0.86, 0.0, -0.5);
uniform vec3 eye_up = vec3(0.0, 1.0, 0.0);
uniform vec2 eye_size = vec2(0.0165, 0.0185);
uniform vec4 eye_color : source_color = vec4(0.7, 0.42, 0.16, 1.0);      // Iris (je Katze)
uniform vec4 pupil_color : source_color = vec4(0.07, 0.045, 0.035, 1.0);
uniform vec4 line_color : source_color = vec4(0.22, 0.12, 0.08, 1.0);    // Lidrand, Mund
// 0 = offen … 1 = zu: blink = Linie nach unten gebogen (schlafen, blinzeln), happy = Bogen nach oben (zufrieden)
uniform float eye_blink = 0.0;
uniform float eye_happy = 0.0;
uniform vec3 mouth_center = vec3(0.0, 0.174, 0.176);
uniform vec2 mouth_size = vec2(0.0085, 0.0035);
uniform vec4 blush_color : source_color = vec4(1.0, 0.62, 0.62, 1.0);
uniform float blush = 0.35;
// Linkes Ohr (rechtes gespiegelt): schräges Dreieck – Ecke innen unten (Ursprung), Achsen e1 (zur äußeren Ecke),
// e2 (zur Spitze), n (vorn); 2D-Lage der äußeren Ecke und der Spitze. Innenseite rosa gemalt.
uniform vec3 ear_origin = vec3(0.036, 0.262, 0.098);
uniform vec3 ear_e1 = vec3(0.73, -0.66, 0.23);
uniform vec3 ear_e2 = vec3(0.66, 0.75, 0.0);
uniform vec3 ear_n = vec3(0.0, 0.0, 1.0);
uniform vec2 ear_out = vec2(0.06, 0.0);
uniform vec2 ear_tip = vec2(0.045, 0.05);
uniform vec4 ear_color : source_color = vec4(0.96, 0.66, 0.66, 1.0);
// Streifen: Kopf (Mitte, Halbmesser), Schwanz ab z < tail_start, Beine unter y < leg_top
uniform vec3 head_center = vec3(0.0, 0.205, 0.112);
uniform float head_radius = 0.07;
uniform float tail_start = -0.124;
uniform float leg_top = 0.062;
#endif

void vertex() {
#ifdef REST_POSITION
	model_pos = vec3(UV.x, 1.0 - UV.y, UV2.x);
	animal_mask = 1.0 - UV2.y;
#else
	model_pos = VERTEX;
#endif
	model_normal = NORMAL;
	// windige Tage (seit dem Wetter, weather_wind setzt Weather): bis gut die Hälfte mehr Schwung
	float sway = (1.0 - COLOR.a) * wind_strength * (1.0 + 0.8 * max(weather_wind - 0.2, 0.0));
	if (sway > 0.0) {
		// Beide Seiten des Stoffs bewegen sich gleich (fester Richtungsvektor, nicht die Normale).
		// Der Wind bläht den Stoff nur nach außen und oben auf (0..1), nie zurück zu Kasten und
		// Stange – so sticht nichts durch.
		float t = TIME;
		// Phase aus der Lage in der Welt (gebündelte Pflanzen schwingen nicht alle gleich)
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float wave = sin(t * 1.6 + wp.x * 1.4 + wp.z * 0.9) * 0.6
			+ sin(t * 2.9 + wp.x * 3.1 - wp.y * 1.7) * 0.3
			+ sin(t * 0.7 + wp.x * 0.5 + wp.z * 0.3) * 0.4;
		float puff = clamp(0.5 + 0.5 * wave / 1.3, 0.0, 1.0);
		VERTEX += vec3(0.0, 0.55, 0.85) * sway * puff;
	}
}

// 1 = Muster mit dieser Frequenz (Wiederholungen je Meter) gut sichtbar, 0 = feiner als ein paar
// Bildpunkte – dann ausblenden (sonst flimmert es und wirkt sandig)
float detail_fade(float px, float freq) {
	return 1.0 - smoothstep(0.1, 0.33, px * freq);
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float value_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p, int octaves) {
	float sum = 0.0;
	float amp = 0.5;
	for (int k = 0; k < octaves; k++) {
		sum += value_noise(p) * amp;
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		amp *= 0.5;
	}
	return sum;
}

// Abstand zur nächsten Kante einer Steinzelle (grobe Voronoi-Kanten)
float cell_edge(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 g = vec3(float(x), float(y), float(z));
				vec3 o = vec3(hash(i + g), hash(i + g + 11.3), hash(i + g + 23.7));
				float d = length(g + o - f);
				if (d < d1) {
					d2 = d1;
					d1 = d;
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
	}
	return d2 - d1;
}

// Mauerwerk im Läuferverband: Abstand zur nächsten Fuge (m) und Nummer des Steins (id); edges = Abstand
// zur nächsten senkrechten bzw. waagerechten Fuge einzeln (für die runde Kissenform der Steine)
float masonry_d(vec3 p, out vec2 id, out vec2 edges) {
	bool ashlar = grain == 8;
	float BW = ashlar ? 0.46 : 0.34;
	float BH = ashlar ? 0.27 : 0.115;
	float JOINT = ashlar ? 0.024 : 0.02;
	vec2 q = vec2(p.x - p.z, p.y);
	float row = floor(q.y / BH);
	q.x += ashlar ? hash(vec3(row, 1.7, 2.9)) * BW : mod(row, 2.0) * BW * 0.5;
	id = vec2(floor(q.x / BW), row);
	vec2 f = vec2(fract(q.x / BW) * BW, fract(q.y / BH) * BH);
	float dx = min(f.x, BW - f.x);
	if (ashlar && hash(vec3(id, 5.0)) < 0.35) {
		// geteilter Block: zweite Fuge etwa in der Mitte
		dx = min(dx, abs(f.x - BW * (0.4 + 0.2 * hash(vec3(id, 9.0)))));
	}
	// Kanten leicht unregelmäßig, wie von Hand gesetzt
	float jitter = (value_noise(p * 14.0) - 0.5) * (ashlar ? 0.014 : 0.008) - JOINT * 0.5;
	edges = vec2(dx, min(f.y, BH - f.y)) + jitter;
	return min(edges.x, edges.y);
}

// Holzverschalung: Höhe eines Bretts (m) und Lage im Brett (0 unten … 1 oben); id = Brett (Reihe, Stück)
const float BOARD_H = 0.15;
const float BOARD_L = 2.2;
float board_f(vec3 p, out vec2 id) {
	float row = floor(p.y / BOARD_H);
	float along = p.x - p.z + hash(vec3(row, 4.1, 8.3)) * BOARD_L;
	id = vec2(floor(along / BOARD_L), row);
	return fract(p.y / BOARD_H);
}

// Höhe des feinen Reliefs (0 … 1) an der Stelle p; px = Größe eines Bildpunkts (m)
// Musterfläche: die zwei Achsen quer zur Hauptrichtung der Fläche (wie aufgedruckt)
vec2 pattern_uv(vec3 p, vec3 n) {
	vec3 a = abs(n);
	if (a.y >= a.x && a.y >= a.z) {
		return p.xz;
	}
	if (a.x >= a.z) {
		return p.zy;
	}
	return p.xy;
}

// weiche Streifen 0/1 mit Kantenglättung (w = Breite eines Bildpunkts im Muster)
float soft_band(float x, float w) {
	float f = abs(fract(x) - 0.5) * 2.0;
	return smoothstep(0.5 - w, 0.5 + w, f);
}

vec3 fabric_pattern(vec3 col, vec3 p, vec3 n, float px) {
	vec2 uv = pattern_uv(p, n) / pattern_size;
	float w = clamp(px / pattern_size * 1.5, 0.02, 0.5);
	float fade = detail_fade(px, 1.0 / pattern_size);
	if (pattern == 1) {
		float a = soft_band(uv.x, w);
		float b = soft_band(uv.y, w);
		vec3 light = third_color.rgb;
		vec3 c = mix(light, col, (a + b) * 0.5);
		return mix(mix(light, col, 0.5), c, fade);
	}
	if (pattern == 2) {
		vec2 cell = floor(uv);
		vec2 f = fract(uv) - 0.5;
		float h1 = hash(vec3(cell, 1.0));
		float h2 = hash(vec3(cell, 2.0));
		float h3 = hash(vec3(cell, 3.0));
		vec2 q = f - (vec2(h1, h2) - 0.5) * 0.35;
		float r = length(q);
		float ang = atan(q.y, q.x) + h3 * 6.2832;
		float petal = 0.2 + 0.07 * cos(ang * 5.0);
		float flower = 1.0 - smoothstep(petal - w, petal + w, r);
		float heart = 1.0 - smoothstep(0.06 - w, 0.06 + w, r);
		vec3 c = mix(col, second_color.rgb, flower);
		c = mix(c, third_color.rgb, heart);
		return mix(mix(col, second_color.rgb, 0.18), c, fade);
	}
	if (pattern == 3) {
		float a = soft_band(uv.x * 0.5, w);
		float b = soft_band(uv.y * 0.5, w);
		float thin_a = 1.0 - smoothstep(0.04, 0.04 + w, abs(fract(uv.x * 0.5 + 0.25) - 0.5));
		float thin_b = 1.0 - smoothstep(0.04, 0.04 + w, abs(fract(uv.y * 0.5 + 0.25) - 0.5));
		vec3 c = mix(col, second_color.rgb, (a + b) * 0.35);
		c = mix(c, third_color.rgb, max(thin_a, thin_b) * 0.85);
		return mix(mix(col, second_color.rgb, 0.3), c, fade);
	}
	return col;
}

// Verwitterung an der Stelle p: x = alter Putz (1 = Putz liegt noch drauf), y = Riss (1 = mitten im Riss),
// z = fehlender Stein bzw. abgeblätterte Farbe (1 = weg), w = Schmutz (0 … 1)
vec4 weathering(vec3 p, vec2 brick_id, float px) {
	if (weather <= 0.0) {
		return vec4(0.0);
	}
	if (dot(weather_clean_side.xyz, weather_clean_side.xyz) > 0.0 && dot(p, weather_clean_side.xyz) > weather_clean_side.w) {
		return vec4(0.0);
	}
	vec3 q = vec3(p.x - p.z, p.y, p.x + p.z);
	float fade = detail_fade(px, 30.0);
	// Putzreste (seit der großen Überarbeitung „alt, aber liebenswert“): nur noch kleine, verstreute Inseln – vorher große
	// ausgefranste Flächen wie ein Tarnmuster. Am meisten unten und unter dem Gesims, wo alter Putz am längsten hält.
	float patch = fbm(q * vec3(0.95, 0.8, 0.95) + vec3(3.1, 7.7, 1.3), 4);
	float edge = fbm(q * 7.0 + vec3(1.9), 2) * 0.1;
	float keep = 0.035 * smoothstep(1.2, 0.0, p.y) + 0.03 * smoothstep(2.8, 3.6, p.y);
	float plaster = smoothstep(0.645, 0.66, patch + edge + 0.01 * weather + keep) * weather;
	// Risse: schmale, verzweigte Linien
	float rn = fbm(q * vec3(1.6, 1.1, 1.6) + vec3(8.3, 2.2, 5.1), 4);
	float crack = (1.0 - smoothstep(0.0, 0.006 + px * 0.5, abs(rn - 0.5))) * smoothstep(0.55, 0.62, fbm(q * 0.8 + vec3(4.4), 2));
	crack *= weather * fade;
	// fehlende Steine (Mauerwerk) bzw. abgeblätterte Farbe (Anstrich)
	float missing = 0.0;
	if (grain == 3 || grain == 8) {
		missing = step(hash(vec3(brick_id, 13.0)), 0.022 * weather) * (1.0 - plaster);
	} else if (grain == 7) {
		float flake = fbm(q * vec3(7.0, 4.5, 7.0) + vec3(2.7), 3) + fbm(q * 26.0, 2) * 0.1 * fade;
		float edge0 = 0.66 - 0.17 * peel;
		missing = smoothstep(edge0, edge0 + 0.012, flake + 0.03 * weather) * weather;
	}
	// Schmutz: zarte senkrechte Streifen (Regen), unten etwas dunkler
	float streak = fbm(vec3(q.x * 5.0, q.y * 0.35, q.z * 5.0), 3);
	float dirt = (smoothstep(0.5, 0.85, streak) * 0.45 + smoothstep(0.6, -0.4, p.y) * 0.4) * weather;
	return vec4(plaster, crack, missing, dirt);
}

// Feine Halme: gestrecktes Rauschen, dessen Richtung sich über die Fläche langsam dreht (wie Gras, das in Wirbeln liegt – kein
// gleichmäßiges Gewebe-Muster); zwei Schichten mit verschiedenen Richtungsfeldern
float lawn_blades(vec2 q) {
	float b = 0.0;
	for (int k = 0; k < 2; k++) {
		float fk = float(k);
		float ang = value_noise(vec3(q * 0.9 + fk * 7.3, fk)) * 6.2832 * 1.5;
		vec2 d = vec2(cos(ang), sin(ang));
		vec2 a = vec2(dot(q, d), dot(q, vec2(-d.y, d.x)));
		b += value_noise(vec3(a.x * 16.0, a.y * 85.0, 0.5 + fk * 3.0)) * 0.5;
	}
	return b;
}

// Höhe des Rasens fürs Relief (Büschel und Halme; billig, wird dreimal gerechnet)
float lawn_height(vec2 q, float px) {
	return lawn_blades(q) * detail_fade(px, 40.0) * 0.8 + value_noise(vec3(q * 4.0, 2.2)) * 0.4;
}

// Rasen (grain 10) an der Stelle q (Boden, m): Farbe aus der Grundfarbe col. Große Flecken (satter, heller, etwas trockener),
// Büschel, feine Halme in wechselnden Richtungen, dunklere Kleeflecken und kleine Gänseblümchen in Gruppen; Feines blendet in
// der Ferne aus. height = Höhe fürs Relief (Halme).
vec3 lawn_color(vec3 col, vec2 q, float px, out float height) {
	float big = fbm(vec3(q * 0.22, 1.3), 3);
	float mid = fbm(vec3(q * 0.9, 4.7), 3);
	vec3 lush = col * vec3(0.8, 0.92, 0.8);
	vec3 dry = col * vec3(1.22, 1.12, 0.78);
	vec3 c = mix(lush, col, smoothstep(0.3, 0.52, big));
	c = mix(c, dry, smoothstep(0.52, 0.74, big) * 0.75);
	// Klee: dunkler, etwas blaugrün
	float clover = smoothstep(0.6, 0.7, fbm(vec3(q * 0.8 + vec2(7.0, 3.0), 9.1), 3));
	c = mix(c, col * vec3(0.68, 0.84, 0.8), clover * 0.5);
	// Büschel: kleine dunkle Lücken dazwischen
	float tuft = fbm(vec3(q * 4.5, 2.2), 3);
	c *= mix(0.8, 1.1, smoothstep(0.25, 0.7, tuft)) * mix(0.94, 1.06, mid);
	float fade = detail_fade(px, 40.0);
	float blades = lawn_blades(q);
	c *= mix(1.0, mix(0.84, 1.12, blades), fade);
	// Gänseblümchen: in Gruppen, je Zelle (0,3 m) eines – weiß mit gelber Mitte
	float group = smoothstep(0.55, 0.7, fbm(vec3(q * 0.45 + vec2(2.0, 11.0), 6.6), 2));
	vec2 cell = floor(q / 0.3);
	vec2 f = q - (cell + 0.2 + 0.6 * vec2(hash(vec3(cell, 1.0)), hash(vec3(cell, 2.0)))) * 0.3;
	float has = step(hash(vec3(cell, 3.0)), 0.5 * group);
	float r = length(f);
	float petal = 0.012 + 0.003 * cos(atan(f.y, f.x) * 8.0 + hash(vec3(cell, 4.0)) * 6.28);
	float aa = max(px, 0.0015);
	float df = detail_fade(px, 25.0);
	float daisy = has * (1.0 - smoothstep(petal - aa, petal + aa, r)) * df;
	float heart = has * (1.0 - smoothstep(0.0045 - aa * 0.5, 0.0045 + aa * 0.5, r)) * df;
	c = mix(c, vec3(0.95, 0.93, 0.88), daisy);
	c = mix(c, vec3(0.98, 0.76, 0.2), heart);
	height = blades * fade * 0.8 + tuft * 0.4 + daisy * 0.5;
	return c;
}

float surface_height(vec3 p, float px) {
	if (grain == 3 || grain == 8) {
		bool ashlar = grain == 8;
		float JOINT = ashlar ? 0.024 : 0.02;
		vec2 id;
		vec2 edges;
		masonry_d(p, id, edges);
		float far = smoothstep(0.4, 1.1, px / JOINT);
		// runde Steinkanten wie ein Kissen: Rundung zu jeder Fuge für sich, malgenommen – so sind auch die
		// Ecken rund (mit dem kleinsten Abstand allein liefen Knickkanten diagonal von den Ecken zur Mitte)
		float w = ashlar ? 0.05 : 0.026;
		float h = smoothstep(-0.004, w, edges.x) * smoothstep(-0.004, w, edges.y) * (1.0 - far);
		if (weather > 0.0) {
			vec4 wt = weathering(p, id, px);
			// Putzreste liegen über den Steinen, fehlende Steine sind tief, Risse kleine Kerben
			h = mix(h, 1.25 + fbm(p * 30.0, 2) * 0.15, wt.x);
			h *= 1.0 - wt.z * 0.9;
			h -= wt.y * 0.5;
		}
		return h;
	} else if (grain == 1) {
		return fbm(p * 9.0, 3) * 0.7 + fbm(p * 45.0, 2) * 0.3 * detail_fade(px, 45.0);
	} else if (grain == 0) {
		return fbm(p * 7.0, 3) * 0.65 + fbm(p * 40.0, 2) * 0.35 * detail_fade(px, 40.0);
	} else if (grain == 4) {
		return fbm(p * 90.0, 2) * detail_fade(px, 90.0);
	} else if (grain == 6) {
		return fbm(p * 25.0, 2) * detail_fade(px, 25.0);
	} else if (grain == 7) {
		float h7 = fbm(p * 6.0, 3) * 0.7 + fbm(p * 30.0, 2) * 0.3 * detail_fade(px, 30.0);
		if (weather > 0.0) {
			vec4 wt = weathering(p, vec2(0.0), px);
			h7 -= wt.z * 0.8 + wt.y * 0.4;
		}
		return h7;
	} else if (grain == 10) {
		return lawn_height(p.xz, px);
	} else if (grain == 9) {
		// jedes Brett unten dicker (liegt über dem nächsten), die Kante weich gerundet
		vec2 id;
		float f = board_f(p, id);
		return (1.0 - f * 0.85) * smoothstep(0.0, 0.06, f) * detail_fade(px, 1.0 / BOARD_H);
	}
	return 0.0;
}


#ifndef REST_POSITION
// Maserung eines Bretts an der Stelle g (m; x entlang der Faser, y quer, Mitte 0), id = Zufall je Brett (0 … 1), px = Größe
// eines Bildpunkts (m). Liefert x = Jahresring (1 = dunkle Linie), y = Farbton (0 … 1), z = Ast (1 = mitten drin),
// w = Höhe fürs Relief (Ringe und Poren leicht vertieft).
vec4 wood_figure(vec2 g, float id, float px) {
	// Wie echt gesägtes Holz: Die Jahresringe sind Kreise um das Mark des Stamms. Das Mark läuft längs des Bretts, seitlich bei
	// y0 und in der Tiefe dd unter der Fläche – dd wechselt langsam entlang des Bretts, so entstehen die Bögen (Fladern) in der
	// Mitte und fast gerade Linien am Rand.
	float h1 = hash(vec3(id, 2.3, 7.1));
	float h2 = hash(vec3(id, 5.9, 1.3));
	float warp = fbm(vec3(g.x * 0.7, g.y * 8.0, id * 17.0), 3) - 0.5;
	float y0 = (h1 - 0.5) * 0.12;
	float dd = 0.05 + 0.1 * h2 + 0.07 * sin(g.x * 0.45 + id * 6.28) + 0.025 * sin(g.x * 1.3 + id * 17.0);
	float r = length(vec2(g.y - y0 + 0.012 * warp, max(dd, 0.008)));
	float rings = 30.0 + 18.0 * hash(vec3(id, 9.1, 4.4));
	float s = r * rings + warp * 0.8;
	// Ast: je 1,4 m vielleicht einer, nahe der Brettmitte – die Ringe laufen im Kreis darum herum
	float cell = floor(g.x / 1.4);
	float has = step(0.66, hash(vec3(cell, id * 31.0, 3.3)));
	vec2 kc = vec2((cell + 0.2 + 0.6 * hash(vec3(cell, id * 31.0, 5.1))) * 1.4, (hash(vec3(cell, id * 31.0, 8.7)) - 0.5) * 0.04);
	float kr = length((g - kc) * vec2(0.42, 1.0));
	s = mix(s, kr * 70.0 + id * 3.0, has * smoothstep(0.07, 0.02, kr));
	float fade = detail_fade(px, rings * 0.7);
	// Spätholz: ein dunkles Band je Ring, zur Rinde hin scharf; jeder Ring etwas anders kräftig
	float t = fract(s);
	float late = smoothstep(0.6, 0.9, t) * (1.0 - smoothstep(0.93, 1.0, t));
	late *= 0.45 + 0.55 * hash(vec3(floor(s), id, 3.0));
	late = mix(0.22, late, fade);
	// feine Poren längs der Faser (nur von nah)
	float pores = mix(0.5, fbm(vec3(g.x * 3.0, g.y * 230.0, id * 7.0), 2), detail_fade(px, 230.0));
	float tone = fbm(vec3(g.x * 0.3, g.y * 8.0, id * 3.0 + 1.7), 2) * 0.6 + hash(vec3(id, 1.0, 2.0)) * 0.4;
	tone = clamp(tone + (pores - 0.5) * 0.4, 0.0, 1.0);
	float knot = has * (1.0 - smoothstep(0.006, 0.015, kr)) + has * smoothstep(0.03, 0.014, kr) * 0.3;
	float h = 1.0 - late * 0.35 * fade - (pores - 0.5) * 0.4 - knot * 0.3;
	return vec4(late, tone, clamp(knot, 0.0, 1.0), h);
}

// Gestrichenes Brett (grain 7) über der Maserung wf: Farbe paint, darunter weather_color als altes Holz. height = Höhe fürs
// Relief (Farbe liegt höher als das Holz, wo sie abgeblättert ist).
vec3 board_paint(vec3 paint, vec2 g, float id, float px, vec4 wf, out float height) {
	vec3 wood = weather_color.rgb * mix(0.94, 1.12, wf.y) * mix(1.0, 0.76, wf.x);
	wood = mix(wood, vec3(dot(wood, vec3(0.33))) * 1.04, 0.12);
	wood = mix(wood, wood * 0.5, wf.z);
	// die Maserung drückt sich durch die Farbe, in den Jahresringen ist sie dünn (das Holz schimmert durch)
	vec3 col = paint * mix(1.0, 0.85, wf.x * board_grain) * mix(0.96, 1.04, wf.y);
	col = mix(col, wood, wf.x * 0.3 * weather * board_grain);
	// abgeriebene Stellen: die Farbe ist längs der Faser dünn, das Holz schimmert durch
	float rub = smoothstep(0.5, 0.78, fbm(vec3(g.x * 0.7, g.y * 22.0, id * 5.0 + 2.0), 3)) * weather;
	col = mix(col, wood, rub * 0.5 * (0.55 + 0.45 * wf.x));
	// abgeblätterte Farbe: Streifen längs der Faser
	float fade = detail_fade(px, 60.0);
	float flake = fbm(vec3(g.x * 1.4, g.y * 12.0, id * 9.0), 3) + (fbm(vec3(g.x * 7.0, g.y * 60.0, id * 4.0), 2) - 0.5) * 0.16 * fade
		+ 0.03 * weather;
	float edge0 = 0.66 - 0.17 * peel;
	float missing = smoothstep(edge0, edge0 + 0.012, flake) * weather;
	// Rand der Farbe etwas heller (abgehobene Kante)
	float rim = smoothstep(edge0 - 0.03, edge0, flake) * (1.0 - missing) * weather * fade;
	col *= 1.0 + 0.1 * rim;
	height = wf.w * 0.5 + (1.0 - missing) * 0.9 + rim * 0.15;
	return mix(col, wood, missing);
}

// Höhe fürs Relief an der Stelle g (wie oben, ohne Farbe)
float board_height(vec2 g, float id, float px, vec3 paint) {
	vec4 wf = wood_figure(g, id, px);
	if (grain == 7) {
		float h;
		board_paint(paint, g, id, px, wf, h);
		return h;
	}
	return wf.w;
}
#endif

#ifdef CAT_FACE
// Weiche Kante: 1 innen, 0 außen (aa = Breite des Übergangs)
float cat_inside(float d, float r, float aa) {
	return 1.0 - smoothstep(r - aa, r + aa, d);
}

// Abstand zu einem Dreieck in der Ebene (negativ = innen), nach Inigo Quilez
float cat_triangle(vec2 p, vec2 p0, vec2 p1, vec2 p2) {
	vec2 e0 = p1 - p0, e1 = p2 - p1, e2 = p0 - p2;
	vec2 v0 = p - p0, v1 = p - p1, v2 = p - p2;
	vec2 pq0 = v0 - e0 * clamp(dot(v0, e0) / dot(e0, e0), 0.0, 1.0);
	vec2 pq1 = v1 - e1 * clamp(dot(v1, e1) / dot(e1, e1), 0.0, 1.0);
	vec2 pq2 = v2 - e2 * clamp(dot(v2, e2) / dot(e2, e2), 0.0, 1.0);
	float s = sign(e0.x * e2.y - e0.y * e2.x);
	vec2 d = min(min(vec2(dot(pq0, pq0), s * (v0.x * e0.y - v0.y * e0.x)),
		vec2(dot(pq1, pq1), s * (v1.x * e1.y - v1.y * e1.x))),
		vec2(dot(pq2, pq2), s * (v2.x * e2.y - v2.y * e2.x)));
	return -sqrt(d.x) * sign(d.y);
}

// Streifen-Band (0..1) aus einer Größe f (Streifen je Einheit), breit = Anteil des Streifens
float cat_band(float f, float wide) {
	return smoothstep(1.0 - wide - 0.12, 1.0 - wide + 0.05, 0.5 + 0.5 * cos(f * 6.2832));
}

// Tigerstreifen wie in den Vorlagen: auf dem Kopf oben längs (3 Streifen, nach unten schmaler), an den Wangen quer,
// am Rumpf quer um den Körper (oben kräftiger), an Beinen und Schwanz als Ringe.
float cat_stripes(vec3 p) {
	float n = value_noise(p * 55.0) - 0.5;
	vec3 dh = p - head_center;
	float head = 1.0 - smoothstep(head_radius * 1.02, head_radius * 1.25, length(dh * vec3(0.9, 1.0, 1.0)));
	float tail = smoothstep(tail_start + 0.008, tail_start - 0.008, p.z) * (1.0 - head);
	float leg = smoothstep(leg_top + 0.008, leg_top - 0.012, p.y) * (1.0 - head) * (1.0 - tail);
	float body = (1.0 - head) * (1.0 - tail) * (1.0 - leg);
	// Kopf oben: Streifen längs (Funktion von x), von hinten über die Stirn bis knapp über die Augen
	float top = smoothstep(0.018, 0.04, dh.y) * smoothstep(0.034, 0.022, abs(p.x));
	float fore = cat_band(p.x / 0.0135 + n * 0.25, 0.3 + 0.12 * smoothstep(0.02, 0.05, dh.y)) * top;
	// Wangen: zwei Streifen quer (Funktion von y), nur an den Seiten
	float side = smoothstep(0.04, 0.058, abs(p.x)) * smoothstep(0.03, 0.0, dh.z) * smoothstep(-0.04, -0.025, dh.y)
		* smoothstep(0.02, 0.008, dh.y);
	float cheek = cat_band(dh.y / 0.012 + n * 0.3, 0.3) * side;
	float h = max(fore, cheek);
	// Rumpf: quer um den Körper (Funktion von z, leicht gebogen), oben kräftiger
	float b = cat_band(p.z / 0.03 + 0.25 * abs(p.x) / 0.03 + n * 0.6, 0.32) * (0.45 + 0.55 * smoothstep(0.09, 0.15, p.y));
	float l = cat_band(p.y / 0.022 + n * 0.4, 0.3) * 0.85;
	float t = cat_band(p.z / 0.03 + n * 0.3, 0.4);
	return h * head + b * body + l * leg + t * tail;
}

// Augen, Mund und Wangenröte aufs Fell malen; gloss = wie glänzend (Augen)
vec3 cat_face(vec3 p, vec3 col, float px, inout float gloss) {
	float side = p.x < 0.0 ? -1.0 : 1.0;
	vec3 q = vec3(abs(p.x), p.y, p.z);
	vec3 d = q - eye_center;
	vec3 nrm = normalize(cross(eye_right, eye_up));
	if (abs(dot(d, nrm)) < 0.02) {
		vec2 e = vec2(dot(d, normalize(eye_right)) / eye_size.x, dot(d, normalize(eye_up)) / eye_size.y);
		float r = length(e);
		if (r < 1.6) {
			float aa = clamp(length(fwidth(e)) * 0.75, 0.02, 0.6);
			// Lider: offen zwischen lower und upper; zu = beide auf der Linie c (blink ∪, happy ∩)
			float k = clamp(max(eye_blink, eye_happy), 0.0, 1.0);
			float hw = eye_happy / (eye_blink + eye_happy + 1e-4);
			float c = mix(-0.32 + 0.38 * e.x * e.x, 0.12 - 0.5 * e.x * e.x, hw);
			float upper = mix(1.25, c, k);
			float lower = mix(-1.25, c, k);
			float open = smoothstep(lower - aa, lower + aa, e.y) * (1.0 - smoothstep(upper - aa, upper + aa, e.y));
			float inside = cat_inside(r, 1.0, aa);
			// Iris (unten heller), große Pupille, dunkler Rand (oben breiter = Oberlid), Glanzpunkte
			vec3 iris = mix(eye_color.rgb * 0.5, eye_color.rgb * 1.12, smoothstep(0.35, -0.85, e.y));
			vec3 eye = mix(iris, pupil_color.rgb, cat_inside(length(e - vec2(0.0, 0.08)), 0.63, aa));
			eye = mix(eye, line_color.rgb, smoothstep(0.85 - aa, 0.85 + aa, r + 0.08 * smoothstep(0.0, 0.8, e.y)));
			vec2 ew = vec2(e.x * side, e.y);   // in der Welt: Glanz bei beiden Augen auf derselben Seite
			float g1 = cat_inside(length((ew - vec2(-0.3, 0.36)) * vec2(1.0, 1.15)), 0.27, aa);
			float g2 = cat_inside(length(ew - vec2(0.3, -0.38)), 0.12, aa);
			eye = mix(eye, vec3(0.98, 0.97, 0.95), max(g1, g2 * 0.85));
			float shown = inside * open;
			col = mix(col, eye, shown);
			gloss = max(gloss, shown);
			// Lidstrich an der Lidkante (beim Schließen), nur über dem Auge
			float lid = cat_inside(abs(e.y - upper), 0.13, aa) * cat_inside(abs(e.x), 0.98, aa)
				* smoothstep(0.03, 0.2, k) * step(r, 1.3);
			col = mix(col, line_color.rgb, lid);
		}
	}
	// Rosa Innenohr: das Ohr-Dreieck, nach innen versetzt und abgerundet, nur auf der Vorderseite (Mulde)
	{
		vec3 de = q - ear_origin;
		vec2 e = vec2(dot(de, ear_e1), dot(de, ear_e2));
		float w = dot(de, ear_n);
		if (abs(w) < 0.02 && e.y > -0.01 && e.y < ear_tip.y + 0.01) {
			float d = cat_triangle(e, vec2(0.0), ear_out, ear_tip);
			float h = e.y / ear_tip.y;
			float inner = cat_inside(d, -0.0052, max(px, 0.0007)) * smoothstep(0.04, 0.12, h) * smoothstep(-0.005, -0.001, w);
			vec3 pink = mix(ear_color.rgb, ear_color.rgb * vec3(0.9, 0.78, 0.8), cat_inside(d, -0.012, 0.004));
			col = mix(col, pink, inner);
		}
	}
	// Wangenröte: weich, schräg unter den Augen
	vec3 bc = eye_center + vec3(0.012, -0.022, -0.008);
	float bl = 1.0 - smoothstep(0.004, 0.014, length((q - bc) * vec3(1.0, 1.4, 1.0)));
	col = mix(col, col * blush_color.rgb, bl * blush);
	// Mund: „w“ (je Seite ein Bogen nach unten) und ein kurzer Strich hinauf zur Nase
	vec3 dm = p - mouth_center;
	if (abs(dm.x) < mouth_size.x * 1.4 && abs(dm.y) < 0.014 && dm.z > -0.012) {
		float X = abs(dm.x) / mouth_size.x;
		float arc = -mouth_size.y * (1.0 - pow((X - 0.5) / 0.5, 2.0));
		float w = 0.0008;
		float dist = abs(dm.y - arc) + max(0.0, abs(dm.x) - mouth_size.x);
		float line = cat_inside(dist, w, px) * clamp(w * 2.0 / px, 0.0, 1.0);
		float stem = cat_inside(abs(dm.x), w * 0.9, px) * step(0.0, dm.y) * cat_inside(dm.y, 0.006, px)
			* clamp(w * 2.0 / px, 0.0, 1.0);
		col = mix(col, line_color.rgb, max(line, stem));
	}
	return col;
}
#endif

// Ausschnitt in der Welt, der nicht gezeichnet wird (seit Etappe 7): der Durchgang zum Hinterzimmer durch die Rückwand der
// Fassade (BackRoom setzt die Ecken; min = max = kein Ausschnitt). Zweiter Ausschnitt (seit dem Glasanbau, Conservatory): der
// Durchgang in der Rückwand des Ladens zum Wintergarten – oben ein flacher Bogen (library_cut2_arch: x = Höhe des Kämpfers,
// y = Stich; darüber nur innerhalb der halben Ellipse über der Breite des Kastens; y = 0 = gerade).
global uniform vec3 library_cut_min;
global uniform vec3 library_cut_max;
global uniform vec3 library_cut2_min;
global uniform vec3 library_cut2_max;
global uniform vec2 library_cut2_arch;
// Licht in den Fenstern nachts (seit Testrunde 7b): night_glow 0 = Tag … 1 = Nacht (setzt DayCycle); dann leuchten nur
// noch so viele Häuser/Stockwerke, wie window_lit_share sagt (zufällig, aber fest je Haus und Stockwerk), die anderen sind
// dunkel; die leuchtenden etwas heller (night_glow_boost). Der Laden der Bücherei (library_area) bleibt, wie er ist.
// Seit der Design-Runde geht abends das Licht Fenster für Fenster an: jedes Haus/Stockwerk bei seiner eigenen Dunkelheit.
global uniform float night_glow;
global uniform float window_lit_share;
global uniform float night_glow_boost;
global uniform vec3 library_area_min;
global uniform vec3 library_area_max;

float window_glow(float g, vec3 wpos, vec3 origin) {
#ifndef REST_POSITION
	if (shop_lit >= 0.0 && wpos.y - origin.y < SHOP_FLOOR_TOP) {
		// Laden: an, solange jemand da ist (tagsüber etwas heller als sonst, nachts wie die hellen Fenster), sonst fast dunkel
		return g * mix(0.04, mix(1.15, night_glow_boost * 1.1, night_glow), shop_lit);
	}
#endif
	if (g <= 0.0 || night_glow <= 0.001) {
		return g;
	}
	if (library_area_max.x > library_area_min.x && all(greaterThan(wpos, library_area_min)) && all(lessThan(wpos, library_area_max))) {
		return g;
	}
	vec3 cell = vec3(floor(origin.x * 0.5), floor(wpos.y / 2.6), floor(origin.z * 0.5));
	float h = fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	float lit = step(h, window_lit_share) * step(mix(0.12, 0.6, fract(h * 91.7 + 0.37)), night_glow);
	return g * mix(1.0, mix(0.03, night_glow_boost, lit), night_glow);
}

// Herbst (seit der großen Überarbeitung, Autoload Season): season_autumn 0 = kein Herbst … 1 = Herbst (Werte in
// season.gdshaderinc). Nur grüne Blätter (grain 5, nicht immergrün) draußen färben sich – Blüten, Früchte und Zimmerpflanzen
// (season_inside) bleiben. Flecken über die Krone (Lage in der Welt) + jedes Blatt etwas anders (aus seinem Farbton); oben
// (Bäume, Efeu an Wänden) kräftig, unten in Beeten und Töpfen nur ein Hauch. Ein paar Blätter bleiben grün.
vec3 autumn_leaf(vec3 col, vec3 wpos, vec3 tint) {
	float mx = max(col.r, max(col.g, col.b));
	float mn = min(col.r, min(col.g, col.b));
	float sat = (mx - mn) / max(mx, 0.0001);
	float green = smoothstep(0.0, 0.06, col.g - max(col.r, col.b)) * smoothstep(0.12, 0.3, sat);
	if (green <= 0.0) {
		return col;
	}
	if (season_inside(wpos)) {
		return col;
	}
	float leaf = fract(sin(dot(tint, vec3(127.1, 311.7, 74.7))) * 43758.5453);
	float n = clamp(value_noise(wpos * 0.42) * 0.6 + value_noise(wpos * 2.1 + vec3(5.3)) * 0.4 + leaf * 0.3 - 0.02, 0.0, 1.0);
	vec3 olive = vec3(0.62, 0.58, 0.16);
	vec3 gold = vec3(0.95, 0.66, 0.14);
	vec3 orange = vec3(0.95, 0.38, 0.09);
	vec3 red = vec3(0.78, 0.15, 0.09);
	vec3 a = n < 0.22 ? mix(olive, gold, n / 0.22) : (n < 0.55 ? mix(gold, orange, (n - 0.22) / 0.33)
		: mix(orange, red, clamp((n - 0.55) / 0.3, 0.0, 1.0)));
	// Helligkeit des Blatts behalten (Schattierung und Licht der Bau-Scripts)
	float l = dot(col, vec3(0.3, 0.59, 0.11));
	a *= clamp(l / 0.3, 0.5, 1.3);
	float height = smoothstep(0.3, 3.2, wpos.y - season_ground_y);
	float stays_green = step(0.86, fract(leaf * 7.13));
	float amount = season_autumn * green * mix(0.28, 1.0, height) * (1.0 - stays_green * 0.85);
	return mix(col, a, amount);
}

// Winter: ist dieser Teil einer Pflanze eine Blüte (bunt, aber nicht grün, oder fast weiß) – oder Laub (grün, auch silbrig,
// gelbgrün oder dunkel)?
bool winter_blossom(vec3 c) {
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float sat = (mx - mn) / max(mx, 0.0001);
	bool greenish = c.g >= max(c.r, c.b) - 0.01;
	return (!greenish && sat > 0.25) || (mx > 0.72 && sat < 0.22);
}

void fragment() {
	// Flächen-Normale ohne Relief (für den Schnee: liegt nur, wo die Fläche selbst nach oben zeigt)
	vec3 snow_n0 = NORMAL;
	if (library_cut_max.x > library_cut_min.x || library_cut2_max.x > library_cut2_min.x) {
		vec3 wpos = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		if (all(greaterThan(wpos, library_cut_min)) && all(lessThan(wpos, library_cut_max))) {
			discard;
		}
		if (all(greaterThan(wpos, library_cut2_min)) && all(lessThan(wpos, library_cut2_max))) {
			float half_w = (library_cut2_max.x - library_cut2_min.x) * 0.5;
			float u = (wpos.x - library_cut2_min.x - half_w) / half_w;
			float v = (wpos.y - library_cut2_arch.x) / max(library_cut2_arch.y, 1e-4);
			if (library_cut2_arch.y <= 0.0 || v <= 0.0 || u * u + v * v < 1.0) {
				discard;
			}
		}
	}
#ifndef REST_POSITION
	// Winter (seit dem 22.12.2026): draußen fallen Laub und Blüten ab (beim Umschalten eins nach dem anderen), Stamm und Äste
	// bleiben; was grün bleiben darf (winter_keep, immergrün), behält sein Laub. Gleich am Anfang und nur aus einfachen Werten
	// entschieden (Grundfarbe x Farbton statt der fertigen Farbe): So rechnen Schatten und Tiefe nicht die ganze Farbe mit.
	vec3 wpos_s = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	bool outside_s = snow_mode != 2 && !season_inside(wpos_s);
	if (grain == 5 && season_winter > 0.001 && outside_s) {
		float keep = evergreen ? max(winter_keep, 1.0) : winter_keep;
		if (keep < 1.5 && (keep < 0.5 || winter_blossom(base_color.rgb * COLOR.rgb))) {
			float leaf_id = fract(sin(dot(COLOR.rgb, vec3(127.1, 311.7, 74.7))) * 43758.5453);
			if (leaf_id < season_winter * 1.02) {
				discard;
			}
		}
	}
#endif
	vec3 p = model_pos;
	vec3 col = base_color.rgb;
	// Größe eines Bildpunkts auf der Fläche (m): feine Muster blenden sich aus, bevor sie flimmern
	float px = length(fwidth(p)) + 1e-5;
	if (stripe_width > 0.0) {
		// Streifen entlang x, Kanten leicht unruhig wie gewebt
		float s = fract((p.x + 0.012 * value_noise(p * 3.0)) / (stripe_width * 2.0));
		col = s > 0.5 ? second_color.rgb : base_color.rgb;
	}
#ifdef REST_POSITION
	float light_fur = 0.0;
	float gloss = 0.0;
	{
		// Glatter Übergang zwischen den Farben (Brust, Kappe; Taubenhals schillernd)
		float m = animal_mask;
		float w2 = smoothstep(mask_from, mask_from + mask_soft, m);
		light_fur = w2;
		float w3 = smoothstep(mask_from, mask_from + mask_soft, -m);
		vec3 third = third_color.rgb;
		if (mask_shimmer > 0.0) {
			float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
			third = mix(third, shimmer_color.rgb, mask_shimmer * (1.0 - facing));
		}
		col = mix(col, second_color.rgb, w2);
		col = mix(col, third, w3);
	}
	if (tabby > 0.0) {
#ifdef CAT_FACE
		// Katze: Streifen wie in den Vorlagen, nie auf dem hellen Fell (Latz, Schnauze, Pfoten)
		float st = clamp(cat_stripes(p), 0.0, 1.0) * (1.0 - light_fur);
		col = mix(col, col * tabby_color.rgb, st * tabby * detail_fade(px, tabby_scale));
#else
		// Streifen quer zum Körper (Rumpf: entlang z, Beine und Schwanz: entlang y), unruhig wie gemalt,
		// zum Bauch hin blasser
		float f = p.z * tabby_scale + p.y * tabby_scale * 0.45 + 0.9 * value_noise(p * 7.0) + 0.35 * abs(p.x) * tabby_scale;
		float band = smoothstep(0.62, 0.8, 0.5 + 0.5 * sin(f * 6.2832));
		float back = smoothstep(0.1, 0.24, p.y) * 0.7 + 0.3;
		col = mix(col, col * tabby_color.rgb, band * tabby * back * detail_fade(px, tabby_scale));
#endif
	}
#ifdef CAT_FACE
	col = cat_face(p, col, px, gloss);
#endif
#endif
	bool masonry = grain == 3 || grain == 8;
	if (masonry) {
		// Mauerwerk im Läuferverband, waagerecht auf allen Seiten (Länge entlang x - z), runde
		// Kanten, jeder Stein in eigenem Ton, Fugen zurückgesetzt in gedämpftem Grau-Beige
		// (second_color, nicht eingefärbt). Ziegel: 34 x 11,5 cm, einzelne beige und dunkle Steine.
		// Quader: 46 x 27 cm, Breiten je Reihe verschoben, manche Blöcke geteilt.
		bool ashlar = grain == 8;
		float BW = ashlar ? 0.46 : 0.34;
		float BH = ashlar ? 0.27 : 0.115;
		float JOINT = ashlar ? 0.024 : 0.02;
		vec2 id;
		vec2 edges;
		float d = masonry_d(p, id, edges);
		float stone = smoothstep(-px, px, d);
		float h1 = hash(vec3(id, 3.0));
		float h2 = hash(vec3(id, 7.0));
		vec3 base = base_color.rgb * COLOR.rgb;
		vec3 brick = base * (0.88 + 0.18 * h1);
		if (ashlar) {
			brick = mix(brick, base * vec3(1.06, 1.03, 0.96), smoothstep(0.6, 1.0, h2) * 0.8);
			brick *= 0.93 + 0.1 * fbm(p * 6.0, 2);
		} else {
			brick = mix(brick, vec3(0.8, 0.66, 0.5), smoothstep(0.7, 1.0, h2) * 0.6);
			brick = mix(brick, base * vec3(0.74, 0.7, 0.68), smoothstep(0.25, 0.0, h2) * 0.7);
		}
		// aus der Ferne: Steinfarben und Fugen gemittelt statt flimmernder Linien
		brick = mix(base * 0.97, brick, detail_fade(px, 1.0 / BH));
		float far = smoothstep(0.4, 1.1, px / JOINT);
		vec3 avg = mix(brick, second_color.rgb, JOINT * (BW + BH) / (BW * BH));
		col = mix(mix(second_color.rgb, brick, stone), avg, far);
	}
	if (pattern > 0) {
		col = fabric_pattern(col, p, normalize(model_normal), px);
	}
	if (!masonry) {
		col *= COLOR.rgb;
	}
#ifndef REST_POSITION
	bool boards = board_grain > 0.0 && (grain == 2 || grain == 7);
	float board_id = fract(sin(dot(COLOR.rgb, vec3(127.1, 311.7, 74.7))) * 43758.5453);
	vec3 board_paint_col = col;
	if (boards) {
		vec4 wf = wood_figure(UV, board_id, px);
		if (grain == 2) {
			col *= mix(1.0, 0.64, wf.x * board_grain) * mix(0.86, 1.12, wf.y);
			col = mix(col, col * vec3(0.45, 0.38, 0.33), wf.z);
		} else {
			float h_unused;
			col = board_paint(col, UV, board_id, px, wf, h_unused);
		}
	}
#else
	bool boards = false;
#endif
	if (weather > 0.0) {
		vec2 wid = vec2(0.0);
		vec2 wedges;
		if (masonry) {
			masonry_d(p, wid, wedges);
		}
		vec4 wt = weathering(p, wid, px);
		// von der Sonne ausgeblichen: warm und etwas heller, nicht grau
		col = mix(col, mix(vec3(dot(col, vec3(0.33))), weather_color.rgb, 0.35) * 1.06, 0.16 * weather);
		if (masonry) {
			vec3 plaster_col = weather_color.rgb * (0.9 + 0.14 * fbm(p * 5.0, 2));
			col = mix(col, plaster_col, wt.x);
			// Schattenkante, wo der alte Putz abgebrochen ist
			col *= 1.0 - 0.28 * (1.0 - abs(wt.x * 2.0 - 1.0)) * step(0.02, wt.x);
			col = mix(col, col * 0.35 + vec3(0.06, 0.05, 0.04), wt.z);
		} else if (grain == 7 && !boards) {
			col = mix(col, weather_color.rgb * (0.85 + 0.2 * fbm(p * 9.0, 2)), wt.z);
		}
		col *= 1.0 - wt.y * (boards ? 0.0 : 0.55);
		col *= 1.0 - wt.w * 0.22;
		// Moos unten an der Mauer, in den Fugen und an den Kanten (weich, sattgrün – liebenswert alt)
		float moss_n = fbm(p * 3.0 + vec3(9.0), 3);
		float moss = smoothstep(0.35, -0.45, p.y) * smoothstep(0.4, 0.62, moss_n) * weather;
		if (masonry) {
			moss += smoothstep(1.4, -0.2, p.y) * smoothstep(0.62, 0.72, moss_n) * 0.6 * weather;
		}
		col = mix(col, vec3(0.3, 0.4, 0.17) * (0.85 + 0.3 * fbm(p * 11.0, 2)), clamp(moss, 0.0, 1.0) * 0.6);
	}
	float lawn_h = 0.0;
	if (grain == 10) {
		col = lawn_color(col, p.xz, px, lawn_h);
#ifndef REST_POSITION
		// Herbst: der Rasen wird etwas gelblicher
		col = mix(col, col * vec3(1.12, 1.02, 0.66), season_autumn * 0.3);
#endif
	}
	float blot = fbm(p * blot_scale, 3);
	col *= mix(1.0 - vary, 1.0 + vary, smoothstep(0.3, 0.7, blot));
	if (grain == 2 && !boards) {
		// Holz im Bilderbuch-Stil: ruhige, weiche Maserung – breite, sanft geschwungene Streifen in
		// leicht verschiedenen Brauntönen, ohne harte Linien, Astlöcher oder Fugen. Bewusst
		// niedrige Frequenz und kein Relief (feine Muster ergaben Treppchen-Pixel).
		float warp = fbm(p * vec3(1.2, 0.35, 1.2), 3);
		float streak = 0.5 + 0.5 * sin((p.x * 7.0 - p.z * 7.0 + warp * 3.0) * 6.2832 * 0.5);
		float soft = fbm(vec3((p.x - p.z) * 9.0, p.y * 1.2, 0.0), 2);
		float tone = mix(streak, soft, 0.5);
		col *= mix(0.92, 1.05, smoothstep(0.2, 0.8, tone));
	} else if (grain == 9) {
		// Bretter: jedes in eigenem Ton, unter jeder Kante ein weicher Schatten; ruhige Maserung längs
		vec2 id;
		float f = board_f(p, id);
		float fade = detail_fade(px, 1.0 / BOARD_H);
		float tone = mix(0.9, 1.06, hash(vec3(id, 2.0)));
		float shade = mix(0.68, 1.0, smoothstep(0.0, 0.22, f));
		float streak = fbm(vec3((p.x - p.z) * 1.5, p.y * 22.0, id.x * 3.1), 2);
		col *= mix(0.97, tone * shade * mix(0.94, 1.05, streak), fade);
	} else if (grain == 1) {
		// Stein: weich unregelmäßig, leichte Farbwolken, keine Risslinien
		col *= mix(0.95, 1.04, fbm(p * 3.0 + vec3(5.0), 2));
	}
	// Feines Relief (Putz, Stein, Steinkanten, Gewebe): Höhe an drei Stellen der Fläche, Abstand etwa ein
	// Bildpunkt – so ist das Relief an jedem Bildpunkt genau und weich (die frühere Rechnung über
	// Bildschirm-Ableitungen arbeitete in 2x2-Blöcken und machte Treppchen und Pixel an Fugen und Kanten).
	// Holz (Maserung nur in der Farbe) und Blätter (glatt) ohne Relief.
#ifndef REST_POSITION
	if (boards && bump_strength > 0.0) {
		// Bretter: Relief in den Brett-Koordinaten (UV) gerechnet. Wie UV über die Fläche läuft (∇u, ∇v), kommt aus den
		// Ableitungen von Lage und UV – beide ändern sich innerhalb eines Dreiecks gleichmäßig, das ist also genau (keine
		// Treppchen; die Höhe selbst wird an drei Stellen gerechnet wie unten).
		vec3 dpx = dFdx(p);
		vec3 dpy = dFdy(p);
		vec2 dgx = dFdx(UV);
		vec2 dgy = dFdy(UV);
		vec3 nm = normalize(model_normal);
		vec3 c1 = cross(dpy, nm);
		vec3 c2 = cross(nm, dpx);
		float det = dot(dpx, c1);
		if (abs(det) > 1e-14) {
			vec3 gu = (c1 * dgx.x + c2 * dgy.x) / det;
			vec3 gv = (c1 * dgx.y + c2 * dgy.y) / det;
			float e = max(px, 0.0012);
			float h0 = board_height(UV, board_id, px, board_paint_col);
			float hu = board_height(UV + vec2(e, 0.0), board_id, px, board_paint_col);
			float hv = board_height(UV + vec2(0.0, e), board_id, px, board_paint_col);
			vec3 grad = ((hu - h0) * gu + (hv - h0) * gv) / e;
			vec3 gview = (VIEW_MATRIX * (MODEL_MATRIX * vec4(grad, 0.0))).xyz;
			NORMAL = normalize(NORMAL - gview * bump_strength * 0.012);
		}
	}
	if (!boards && bump_strength > 0.0 && grain != 2 && grain != 5) {
#else
	if (false) {
#endif
		vec3 n = normalize(model_normal);
		vec3 t = normalize(cross(abs(n.y) < 0.99 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0), n));
		vec3 b = cross(n, t);
		float e = max(px, 0.0015);
		float h0 = surface_height(p, px);
		vec3 grad = ((surface_height(p + t * e, px) - h0) * t + (surface_height(p + b * e, px) - h0) * b) / e;
		vec3 g = (VIEW_MATRIX * (MODEL_MATRIX * vec4(grad, 0.0))).xyz;
		NORMAL = normalize(NORMAL - g * bump_strength * 0.02);
	}
	if (roof) {
		vec3 rw = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 rn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		// Ziegel in Flecken heller/dunkler, leicht wärmer oder kühler
		float tone = value_noise(rw * 1.3 + vec3(3.1));
		col *= mix(vec3(0.9, 0.92, 0.95), vec3(1.07, 1.03, 0.98), tone);
		// Moos: Flecken, auf der Nordseite mehr; Rand weich und fusselig (Feines nur aus der Nähe)
		float m = fbm(rw * vec3(0.9, 1.4, 0.9) + vec3(7.7), 3) + clamp(rn.z, 0.0, 1.0) * 0.12 + value_noise(rw * 9.0) * 0.08 * detail_fade(px, 9.0);
		float moss_m = smoothstep(0.62 - roof_moss * 0.12, 0.68 - roof_moss * 0.12, m) * step(0.25, rn.y) * roof_moss;
		vec3 mc = roof_moss_color.rgb * mix(0.8, 1.2, value_noise(rw * 6.0 + vec3(1.3)));
		col = mix(col, mc, clamp(moss_m, 0.0, 1.0));
		// Flechten: kleine helle Tupfen (je Zelle von 0,3 m höchstens einer)
		float near_l = detail_fade(px, 25.0);
		if (roof_lichen > 0.0 && near_l > 0.0) {
			vec3 lc = floor(rw / 0.3);
			vec3 lo = vec3(hash(lc + 3.3), hash(lc + 7.1), hash(lc + 1.9));
			float lr = mix(0.012, 0.035, hash(lc + 5.5));
			float ld = length(rw - (lc + lo) * 0.3);
			float spot = (1.0 - smoothstep(lr * 0.7, lr, ld)) * step(hash(lc + 9.9), roof_lichen * 0.35);
			col = mix(col, roof_lichen_color.rgb * mix(0.85, 1.1, hash(lc)), spot * near_l * 0.85);
		}
	}
#ifndef REST_POSITION
	if (grain == 5 && season_autumn > 0.001 && !evergreen) {
		col = autumn_leaf(col, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, COLOR.rgb);
	}
	// Schnee auf allem, was draußen oben liegt (nie auf Innenräumen hinter Fenstern – glow –, Laternenglas oder Leuchtendem)
	float snow = 0.0;
	if (snow_cover > 0.001 && outside_s && glow <= 0.0 && !lamp_glass && emission_energy <= 0.0) {
		vec3 n_w = normalize((INV_VIEW_MATRIX * vec4(snow_n0, 0.0)).xyz);
		// Autos fahren herum, Markisenstoff schwingt im Wind (er liegt selbst in der Karte): für sie gilt die Karte nicht
		float open = (snow_mode == 1 || (grain == 4 && wind_strength > 0.0)) ? 1.0 : snow_open(wpos_s);
		snow = snow_amount(wpos_s, n_w, open);
		if (snow > 0.0) {
			col = mix(col, snow_albedo(wpos_s, px), snow);
			// Das Relief (Ziegel, Fugen, Maserung) verschwindet unter dem Schnee; dafür sanfte Wellen wie verweht
			vec2 sl = snow_slope_xz(wpos_s);
			vec3 sn_v = normalize((VIEW_MATRIX * vec4(normalize(n_w - vec3(sl.x, 0.0, sl.y)), 0.0)).xyz);
			NORMAL = normalize(mix(NORMAL, sn_v, snow));
		}
	}
#endif
	float lamp = 1.0;
#ifndef REST_POSITION
	if (lamp_glass) {
		lamp = lamp_level < 0.0 ? lamps_on : clamp(lamp_level, 0.0, 1.0);
		col = mix(lamp_off_color, col, lamp);
	}
#endif
	ALBEDO = col;
#ifdef REST_POSITION
	ROUGHNESS = mix(rough, 0.18, gloss);
	METALLIC = metal;
	SPECULAR = 0.3;
#else
	// Schnee ist matt (kein Metall, kein Lack-Glanz)
	ROUGHNESS = mix(rough, 0.82, snow);
	METALLIC = metal * (1.0 - snow);
	SPECULAR = mix(0.3, 0.38, snow);
#endif
	float glow_now = glow;
	if (glow > 0.0) {
		glow_now = window_glow(glow, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, MODEL_MATRIX[3].xyz);
	}
	vec3 emit = emission_color.rgb * emission_energy * lamp + col * glow_now * lamp;
#ifndef REST_POSITION
	// Eiskristalle glitzern in der Sonne
	if (snow > 0.5) {
		emit += vec3(1.0, 0.98, 0.92) * snow_glitter(wpos_s, normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz), px) * 1.6;
	}
#endif
	EMISSION = emit;
}
