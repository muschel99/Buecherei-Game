// Himmel im Bilderbuch-Stil (seit Etappe 7): Farbverlauf, weiche Sonnenscheibe, Mond mit sanftem Schein, Sterne und gemalte
// Wolken, die langsam ziehen. Alle Farben und Lagen setzt DayCycle (scripts/world/day_cycle.gd) je nach Uhrzeit.
// Wetter: cloud_cover = Bedeckung 0–1, cloud_darkness = Regenwolken.
// Seit der Design-Runde bauschige Haufenwolken (cloud_puff): großes Rauschen bestimmt, wo Wolken sind, kleine runde Ballen
// (Abstand zum nächsten Zellpunkt) machen die Ränder bauschig; je dichter die Decke, desto mehr gehen sie in eine flache
// Schicht über (Regentage). Licht kommt von der Sonnenseite (Dichte ein Stück zur Sonne hin abgetastet), dicke Kerne sind
// dunkler, und dünne Ränder in Sonnennähe leuchten hell (cloud_rim, Silberstreif; abends golden).
shader_type sky;
render_mode use_debanding;

uniform vec3 top_color : source_color = vec3(0.30, 0.52, 0.84);
uniform vec3 horizon_color : source_color = vec3(0.96, 0.84, 0.68);
uniform vec3 ground_color : source_color = vec3(0.32, 0.29, 0.26);
uniform float curve = 0.12;
// Sonne: Richtung zur Sonne (Welt), Farbe, Größe der Scheibe (Kosinus), Schein drumherum
uniform vec3 sun_dir = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_color : source_color = vec3(1.0, 0.9, 0.7);
uniform float sun_visible = 1.0;
uniform float sun_size = 0.9994;
uniform float sun_glow = 0.25;
// Mond
uniform vec3 moon_dir = vec3(0.0, -1.0, 0.0);
uniform float moon_visible = 0.0;
uniform float moon_size = 0.99955;
uniform vec3 moon_color : source_color = vec3(0.95, 0.94, 0.86);
// Sterne (0 = keine)
uniform float stars = 0.0;
// Sterne warm und gedämpft (seit Testrunde 7b), Sternschnuppen: alle shooting_period Sekunden mit shooting_chance eine
uniform vec3 star_color : source_color = vec3(1.0, 0.86, 0.66);
uniform float star_brightness = 0.6;
uniform float shooting_period = 23.0;
uniform float shooting_chance = 0.35;
// Milchstraße (seit der Design-Runde): zartes Band quer über den Himmel (Achse = Senkrechte auf seiner Ebene), wolkig mit dunklen
// Staubstreifen und einem helleren Kern, darin viele winzige Sterne; nur in klaren Nächten (stars), Wolken liegen davor.
// Mondhof: ein blasser Ring um den Mond bei dünnem Dunst (Wolkendecke dazwischen).
uniform float milky_way = 0.5;
uniform vec3 milky_way_axis = vec3(0.25, 0.72, 0.65);
uniform float moon_halo = 0.5;
// Wolken: Bedeckung, Versatz (wandert mit dem Wind), Farbe von unten/oben, Schatten, wie stark Sonne/Mond sie anstrahlen
uniform float cloud_cover = 0.42;
uniform vec2 cloud_offset = vec2(0.0);
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.97, 0.92);
uniform vec3 cloud_shade : source_color = vec3(0.70, 0.74, 0.84);
uniform float cloud_darkness = 0.0;
uniform float cloud_opacity = 0.92;
// Haufenwolken (0 = alte flache Wolken, 1 = bauschig) und heller Sonnenrand (0 = keiner); setzt DayCycle aus GameConfig
uniform float cloud_puff = 1.0;
uniform float cloud_rim = 1.6;
// Regenbogen (seit der Design-Runde; 0 = keiner): Bogen gegenüber der Sonne, Mitte etwas angehoben, damit er über den Dächern
// steht (steht die Sonne höher als gut 40°, liegt er ganz unter dem Horizont); dazu ein blasser zweiter Bogen außen
uniform float rainbow = 0.0;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), u.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm2n(vec2 p, int octaves) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < octaves; i++) {
		v += a * noise2(p);
		p = p * 2.03 + vec2(13.1, 7.7);
		a *= 0.5;
	}
	return v;
}

float fbm2(vec2 p) {
	return fbm2n(p, 5);
}

// Farben des Regenbogens: t = 0 innen (violett) … 1 außen (rot)
vec3 bow_colors(float t) {
	float hue = (1.0 - clamp(t, 0.0, 1.0)) * 0.78;
	vec3 c = clamp(vec3(abs(hue * 6.0 - 3.0) - 1.0, 2.0 - abs(hue * 6.0 - 2.0), 2.0 - abs(hue * 6.0 - 4.0)), 0.0, 1.0);
	return mix(vec3(0.5), c, 0.85);
}

// Bauschige Ballen: 1 - Abstand zum nächsten Zellpunkt, zwei Größen (rund, ohne Lücken dazwischen)
float cloud_lobes(vec2 p) {
	float total = 0.0;
	for (int layer = 0; layer < 2; layer++) {
		float scale = layer == 0 ? 1.0 : 2.1;
		vec2 q = p * scale + float(layer) * vec2(17.3, 5.1);
		vec2 i = floor(q);
		vec2 f = fract(q);
		float f1 = 9.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 g = vec2(float(x), float(y));
				float h = hash2(i + g);
				vec2 o = vec2(0.1 + 0.8 * h, 0.1 + 0.8 * fract(h * 37.7));
				f1 = min(f1, length(g + o - f));
			}
		}
		total += (1.0 - clamp(f1, 0.0, 1.0)) * (layer == 0 ? 0.65 : 0.35);
	}
	return total;
}

// Dichte der Wolken an einer Stelle der Wolkenebene (cheap: ohne feine Einzelheiten, für das Abtasten zur Sonne hin)
float cloud_density(vec2 p, bool cheap) {
	float shape = fbm2n(p * 0.55, cheap ? 3 : 5);
	float detail = cheap ? 0.5 : fbm2(p * 1.9 + 4.0);
	float flat_clouds = shape * 0.8 + detail * 0.2;
	if (cloud_puff <= 0.0) {
		return flat_clouds;
	}
	vec2 warp = vec2(noise2(p * 0.8 + vec2(3.1, 0.0)), noise2(p * 0.8 + vec2(0.0, 8.7))) - 0.5;
	float puffy = shape * 0.8 + cloud_lobes((p + warp * 0.5) * 1.6) * 0.45 + detail * 0.08 - 0.16;
	// je dichter die Decke, desto flacher (Regentage: eine geschlossene Schicht)
	float k = max(smoothstep(0.6, 0.9, cloud_cover), 1.0 - cloud_puff);
	return mix(puffy, flat_clouds, k);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float up = dir.y;
	// Farbverlauf: Horizont → oben; unter dem Horizont zum Boden
	vec3 col;
	if (up >= 0.0) {
		float t = pow(clamp(up, 0.0, 1.0), curve * 3.0);
		col = mix(horizon_color, top_color, smoothstep(0.0, 1.0, t));
	} else {
		col = mix(horizon_color, ground_color, smoothstep(0.0, 0.25, -up));
	}
	// Schein um die Sonne (auch durch die Wolken leicht sichtbar)
	float sun_cos = dot(dir, normalize(sun_dir));
	float glow = pow(max(sun_cos, 0.0), 8.0) * sun_glow + pow(max(sun_cos, 0.0), 64.0) * sun_glow;
	col += sun_color * glow * sun_visible;
	if (!AT_CUBEMAP_PASS && up > -0.02) {
		// Sterne: feste Punkte auf der Himmelskugel, leicht funkelnd
		if (stars > 0.0) {
			vec3 p = dir * 180.0;
			vec3 cell = floor(p);
			float h = fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
			if (h > 0.985) {
				vec3 center = cell + 0.5 + (vec3(fract(h * 13.1), fract(h * 71.7), fract(h * 37.3)) - 0.5) * 0.6;
				float d = length(p - center);
				float twinkle = 0.75 + 0.25 * sin(TIME * (1.5 + h * 3.0) + h * 40.0);
				float star = smoothstep(0.35, 0.0, d) * twinkle * (0.5 + 0.5 * fract(h * 97.0));
				col += star_color * star * stars * star_brightness * smoothstep(-0.02, 0.15, up);
			}
			// Milchstraße
			if (milky_way > 0.0) {
				vec3 ax = normalize(milky_way_axis);
				float lat = dot(dir, ax);
				float band = exp(-lat * lat / 0.02);
				if (band > 0.01) {
					vec3 e1 = normalize(cross(ax, vec3(0.0, 1.0, 0.0)));
					vec3 e2 = cross(ax, e1);
					float lon = atan(dot(dir, e2), dot(dir, e1));
					vec2 bp = vec2(lon * 3.0, lat * 12.0);
					float cloud_mw = fbm2(bp * 1.3 + 4.0) * 0.85 + 0.15;
					float dust = smoothstep(0.45, 0.68, fbm2(bp * 2.6 + vec2(9.1, 2.3))) * exp(-pow(lat - 0.015, 2.0) / 0.004);
					float core = 0.55 + 0.9 * exp(-pow(lon - 0.8, 2.0) * 1.5);
					float mw = band * cloud_mw * core * (1.0 - dust * 0.75);
					// winzige Sterne, im Band viel dichter
					vec3 sp = dir * 260.0;
					vec3 sc = floor(sp);
					float sh = fract(sin(dot(sc, vec3(41.3, 289.1, 113.7))) * 43758.5453);
					float tiny = step(1.0 - 0.012 - 0.08 * band, sh) * smoothstep(0.42, 0.0, length(sp - sc - 0.5));
					col += vec3(0.78, 0.82, 0.96) * (mw * 0.085 + tiny * 0.3) * stars * milky_way * smoothstep(0.0, 0.25, up);
				}
			}
			// Sternschnuppe: ein kurzer Strich, der schräg nach unten zieht (ab und zu, nur bei klarer Nacht)
			float slot = floor(TIME / shooting_period);
			if (stars > 0.3 && hash2(vec2(slot, 7.3)) < shooting_chance) {
				float t = (TIME - slot * shooting_period) / 0.9;
				if (t < 1.0) {
					float az = hash2(vec2(slot, 1.7)) * 6.2832;
					float el = mix(0.5, 1.05, hash2(vec2(slot, 3.1)));
					vec3 a = vec3(cos(el) * cos(az), sin(el), cos(el) * sin(az));
					vec3 east = normalize(cross(vec3(0.0, 1.0, 0.0), a));
					float side = hash2(vec2(slot, 5.9)) < 0.5 ? -1.0 : 1.0;
					vec3 b = normalize(a + east * side * 0.32 - vec3(0.0, 0.16, 0.0));
					vec3 head = normalize(mix(a, b, t));
					vec3 tail = normalize(mix(a, b, max(t - 0.3, 0.0)));
					vec3 seg = head - tail;
					float k = clamp(dot(dir - tail, seg) / max(dot(seg, seg), 1e-6), 0.0, 1.0);
					float d = length(dir - (tail + seg * k));
					float streak = smoothstep(0.0022, 0.0, d) * k * sin(3.14159 * t);
					col += star_color * 1.6 * streak * stars;
				}
			}
		}
		// Sonnenscheibe (weich)
		float disc = smoothstep(sun_size - 0.00025, sun_size + 0.00015, sun_cos);
		col = mix(col, sun_color * 1.25, disc * sun_visible);
		// Mond: Scheibe mit sanftem Schein und ein paar weichen Flecken (seit dem Feinschliff am Garten etwas dunkler, Wunsch der
		// Entwicklerin)
		vec3 md = normalize(moon_dir);
		float moon_cos = dot(dir, md);
		col += moon_color * pow(max(moon_cos, 0.0), 300.0) * 0.14 * moon_visible;
		// Mondhof bei dünnem Dunst: blasser Ring (22°), innen etwas rötlich, außen bläulich
		float haze_ring = smoothstep(0.2, 0.45, cloud_cover) * (1.0 - smoothstep(0.7, 0.9, cloud_cover)) * moon_halo;
		if (haze_ring > 0.0 && moon_visible > 0.0) {
			float ma = degrees(acos(clamp(moon_cos, -1.0, 1.0)));
			float ring = exp(-pow(ma - 22.0, 2.0) / 2.5);
			col += mix(vec3(1.0, 0.85, 0.75), vec3(0.75, 0.85, 1.0), smoothstep(20.5, 23.5, ma)) * ring * 0.035 * haze_ring * moon_visible;
		}
		float mdisc = smoothstep(moon_size - 0.00012, moon_size + 0.00008, moon_cos);
		if (mdisc > 0.0) {
			vec3 side = normalize(cross(md, vec3(0.0, 1.0, 0.0)));
			vec3 upv = cross(side, md);
			vec2 mp = vec2(dot(dir, side), dot(dir, upv)) * 1800.0;
			float spots = noise2(mp * 0.12 + 3.0) * 0.6 + noise2(mp * 0.3) * 0.4;
			col = mix(col, moon_color * (0.85 + 0.25 * smoothstep(0.35, 0.75, spots)) * 0.85, mdisc * moon_visible);
		}
	}
	// Gemalte Wolken: auf eine Ebene über der Stadt projiziert, weiche Ränder
	if (up > 0.0 && cloud_cover > 0.0) {
		vec2 plane = dir.xz / (up + 0.12) * 1.6 + cloud_offset;
		float density = cloud_density(plane, AT_CUBEMAP_PASS);
		float edge = 1.0 - cloud_cover;
		float c = smoothstep(edge, edge + 0.16, density);
		float lit;
		vec3 ccol;
		if (cloud_puff > 0.0 && !AT_CUBEMAP_PASS && c > 0.0) {
			// Licht von der Sonnenseite: wird es zur Sonne hin dünner, ist das die angestrahlte Seite
			vec3 sd = normalize(sun_dir);
			vec2 sun_plane = sd.xz / (max(sd.y, 0.0) + 0.12) * 1.6 + cloud_offset;
			vec2 toward = sun_plane - plane;
			float toward_len = max(length(toward), 0.0001);
			float ahead = cloud_density(plane + toward / toward_len * 0.22, true);
			lit = clamp(0.62 + (density - ahead) * 3.2, 0.0, 1.0);
			// dicke Kerne etwas dunkler
			lit = clamp(lit - smoothstep(edge + 0.05, edge + 0.45, density) * 0.25, 0.0, 1.0);
			ccol = mix(cloud_shade, cloud_lit, lit);
			// heller Sonnenrand: dünne Ränder in Sonnennähe leuchten (nicht bei Regenwolken)
			float thin = 1.0 - smoothstep(edge, edge + 0.22, density);
			ccol += sun_color * thin * pow(max(sun_cos, 0.0), 5.0) * cloud_rim * sun_visible * (1.0 - cloud_darkness);
		} else {
			// Licht von oben (flache Wolken, Spiegel-Abbild für das Umgebungslicht)
			lit = clamp(0.55 + 0.45 * (density - edge) * 4.0, 0.0, 1.0);
			ccol = mix(cloud_shade, cloud_lit, lit);
		}
		ccol = mix(ccol, cloud_shade * 0.55, cloud_darkness);
		// am Horizont ausblenden (sonst Streifen)
		c *= smoothstep(0.0, 0.18, up) * cloud_opacity;
		col = mix(col, ccol, c);
	}
	// Regenbogen: liegt vor den Wolken (im Regen davor), heller Himmel innen, dunkleres Band zwischen den Bögen
	if (rainbow > 0.0 && !AT_CUBEMAP_PASS && up > -0.02) {
		vec3 sd = normalize(sun_dir);
		vec3 center = normalize(vec3(-sd.x, min(-sd.y, -0.05) * 0.35, -sd.z));
		float angle = degrees(acos(clamp(dot(dir, center), -1.0, 1.0)));
		// mal kräftiger, mal blasser entlang des Bogens
		vec3 side = normalize(cross(center, vec3(0.0, 1.0, 0.0)));
		vec3 upv = cross(side, center);
		float along = atan(dot(dir, upv), dot(dir, side));
		float patchy = 0.45 + 0.55 * noise2(vec2(along * 2.2, 3.7));
		float strength = rainbow * patchy * smoothstep(0.0, 0.1, up);
		float brightness = clamp(dot(col, vec3(0.3, 0.5, 0.2)) * 1.4 + 0.25, 0.3, 1.2);
		float t1 = (angle - 40.6) / 1.9;
		float band1 = smoothstep(-0.2, 0.15, t1) * (1.0 - smoothstep(0.85, 1.2, t1));
		float t2 = 1.0 - (angle - 50.4) / 2.6;
		float band2 = smoothstep(-0.2, 0.15, t2) * (1.0 - smoothstep(0.85, 1.2, t2)) * 0.35;
		col += (bow_colors(t1) * band1 + bow_colors(t2) * band2) * strength * brightness;
		col *= 1.0 + strength * (0.08 * (1.0 - smoothstep(28.0, 40.6, angle)) - 0.05 * step(42.6, angle) * step(angle, 50.4));
	}
	COLOR = col;
}
