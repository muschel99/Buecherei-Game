// Fensterglas der Bilderbuch-Modelle (seit dem Wetter; vorher ein einfaches durchsichtiges Material): fast klar, leicht getönt.
// Nach Regen sitzen Tropfen auf der Scheibe (weather_wet, trocknen langsam ab), während es regnet laufen Tropfen in Bahnen
// herunter und ziehen eine feine Spur (weather_rain). Lage aus der Welt (senkrechte Scheiben: waagerecht entlang der Scheibe
// und nach oben; Dächer aus Glas: nur sitzende Tropfen). Die Tropfen wirken wie kleine Linsen: Rand dunkler, oben ein Glanz.
// Aus der Ferne blenden sie aus (sonst flimmert es). drops = 0 schaltet sie ab (Glas, das nie nass wird).
// Spiegelung (seit der Design-Runde): oben der Himmel (sky_reflect_color, setzt DayCycle), unten Häuser und Straße als warmer,
// dunklerer Ton; bei geradem Blick kaum, am Rand (flacher Blick) stärker – wie echtes Glas. Nachts fast keine (dunkler Himmel),
// damit die warm erleuchteten Fenster nicht verdeckt werden.
shader_type spatial;
render_mode blend_mix, cull_back;

global uniform float weather_wet;
global uniform float weather_rain;
global uniform vec4 sky_reflect_color;

uniform vec4 glass_color : source_color = vec4(0.92, 0.95, 0.93, 0.06);
uniform float glass_specular = 0.12;
uniform float glass_roughness = 0.15;
uniform float drops : hint_range(0.0, 1.0) = 1.0;
// Spiegelung: Stärke am Rand, Anteil bei geradem Blick, Ton der gespiegelten Häuser und Straße (mal Himmelslicht)
uniform float reflect_strength : hint_range(0.0, 1.0) = 0.5;
uniform float reflect_base = 0.05;
uniform vec3 street_reflect : source_color = vec3(0.42, 0.36, 0.31);
// Größe der sitzenden Tropfen (Rasterweite in m) und Abstand der Bahnen laufender Tropfen (m)
uniform float bead_cell = 0.03;
uniform float run_spacing = 0.06;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.103, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

// Sitzende Tropfen: je Zelle höchstens einer (so viele wie cover), etwas länger als breit. Liefert Deckung (x) und die Lage im
// Tropfen (yz, -1 … 1) für den Linsen-Glanz.
vec3 beads(vec2 p, float cover) {
	vec2 q = p / bead_cell;
	vec2 cell = floor(q);
	vec3 best = vec3(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = cell + vec2(float(x), float(y));
			if (hash12(c + 3.1) > cover) {
				continue;
			}
			vec2 center = c + 0.2 + 0.6 * hash22(c);
			float r = mix(0.12, 0.42, pow(hash12(c * 1.9 + 7.7), 2.0));
			vec2 d = (q - center) / vec2(r, r * 1.25);
			float m = 1.0 - smoothstep(0.75, 1.0, length(d));
			if (m > best.x) {
				best = vec3(m, d);
			}
		}
	}
	return best;
}

// Laufende Tropfen: Bahnen im Abstand run_spacing, je Bahn ein Tropfen, der mit eigener Geschwindigkeit herunterläuft (leicht
// schlängelnd) und eine schmale, nach oben verblassende Spur zieht.
vec3 runs(vec2 p, float amount) {
	float lane = floor(p.x / run_spacing);
	float h = hash12(vec2(lane, 4.2));
	if (h > amount) {
		return vec3(0.0);
	}
	float period = 0.9 + 0.8 * hash12(vec2(lane, 9.1));
	float speed = 0.12 + 0.18 * hash12(vec2(lane, 1.3));
	float head = fract(h * 7.0 - TIME * speed / period);
	float v = fract(p.y / period);
	float above = fract(v - head);   // 0 = am Tropfen, wächst nach oben
	float wiggle = 0.5 + 0.18 * sin(p.y * 23.0 + h * 40.0) + 0.08 * sin(p.y * 61.0 + h * 9.0);
	float u = (fract(p.x / run_spacing) - wiggle) * run_spacing;
	// Kopf: ein runder Tropfen
	float dy = (above < 0.5 ? above : above - 1.0) * period;
	vec2 d = vec2(u, dy) / vec2(0.0045, 0.0055);
	float m = 1.0 - smoothstep(0.7, 1.0, length(d));
	// Spur: schmal, oben ausblendend
	float trail_len = 0.35;
	float trail = (1.0 - smoothstep(0.0015, 0.0025, abs(u))) * (1.0 - smoothstep(0.0, trail_len / period, above))
		* step(0.004 / period, above);
	return m > trail * 0.5 ? vec3(m, d) : vec3(trail * 0.5, u / 0.0025, 0.0);
}

void fragment() {
	vec3 col = glass_color.rgb;
	float alpha = glass_color.a;
	float rough = glass_roughness;
	float spec = glass_specular;
	float wet = clamp(weather_wet, 0.0, 1.0) * drops;
	float rain = clamp(weather_rain, 0.0, 1.0) * drops;
	if (wet > 0.01 || rain > 0.01) {
		float px = length(fwidth(world_pos)) + 1e-5;
		float near = 1.0 - smoothstep(0.0015, 0.005, px);
		bool upright = abs(world_normal.y) < 0.6;
		vec3 axis_u;
		vec2 p;
		if (upright) {
			axis_u = normalize(cross(vec3(0.0, 1.0, 0.0), world_normal));
			p = vec2(dot(world_pos, axis_u), world_pos.y);
		} else {
			axis_u = vec3(1.0, 0.0, 0.0);
			p = world_pos.xz;
		}
		vec3 axis_v = normalize(cross(world_normal, axis_u));
		vec3 b = beads(p, 0.55 * wet);
		vec3 r = upright ? runs(p, 0.7 * rain) : vec3(0.0);
		vec3 drop = r.x > b.x ? r : b;
		float m = drop.x * near;
		if (m > 0.001) {
			vec2 lens = clamp(drop.yz, -1.0, 1.0);
			// Linse: Rand dunkler und dichter, oben ein heller Glanz
			float rim = smoothstep(0.4, 1.0, length(lens));
			col = mix(col, mix(vec3(0.86, 0.9, 0.95), vec3(0.32, 0.36, 0.4), rim * 0.7), m);
			alpha = mix(alpha, 0.22 + 0.3 * rim, m);
			rough = mix(rough, 0.04, m);
			spec = mix(spec, 0.5, m);
			vec3 tilt = (lens.x * axis_u + lens.y * axis_v) * 0.9 * m;
			NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(tilt, 0.0)).xyz);
		}
	}
	// Spiegelung: das Glas lässt (1 - Spiegelung) durch und zeigt so viel vom Gespiegelten
	vec3 n_world = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v_world = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-v_world, n_world);
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = reflect_base + (1.0 - reflect_base) * pow(1.0 - facing, 4.0);
	vec3 sky = sky_reflect_color.rgb;
	float daylight = clamp(dot(sky, vec3(0.3, 0.5, 0.2)) * 2.0, 0.0, 1.0);
	vec3 refl = mix(street_reflect * sky, sky, smoothstep(-0.12, 0.3, r.y));
	float refl_a = clamp(fres * reflect_strength * daylight, 0.0, 0.85);
	float total = alpha + refl_a * (1.0 - alpha);
	ALBEDO = col;
	EMISSION = refl * refl_a * (1.0 - alpha) / max(total, 0.0001);
	ALPHA = total;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
