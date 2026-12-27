// Boden der Außenwelt im Bilderbuch-Stil (Stil-Umbau der Welt, Etappe 4h): Straße, Gehwege,
// Bordsteine, Platz, Gassen und Eingangstreppe. Alles aus der Lage in der Welt berechnet (keine
// Bilder): runde, unregelmäßige Steine in warmen Tönen, weiche Fugen, jeder Stein leicht gewölbt.
// Aus der Ferne werden Fugen und Wölbung weich ausgeblendet (sonst flimmert es). Die Wölbung (Relief)
// wird an jedem Bildpunkt genau aus der Steinform berechnet – nicht über Bildschirm-Ableitungen, die in
// 2x2-Blöcken arbeiten und Treppchen und Pixel an den Fugen machten.
//   pattern 0 = Kopfsteinpflaster (rund, unregelmäßig – Fahrbahn)
//   pattern 1 = Platten (verschieden breite Reihen – Gehwege, Platz, Gasse)
//   pattern 2 = Bordstein-Quader (lange Steine)
//   pattern 3 = Kleinpflaster (kleine runde Steine in Reihen – Gassen)
//   pattern 4 = ruhiger Sandstein ohne Fugen, nach der Lage im Modell (Eingangstreppe: jede Stufe
//               ein ganzer Stein, Muster dreht sich mit der Treppe)
// Wetter (seit dem Auftrag „20 Verbesserungen“): bei Nässe (weather_wet, setzt Weather) werden die Steine dunkler und
// glänzen, in Senken bleiben Pfützen stehen (Pflaster und Platten), in denen bei Regen (weather_rain) Tropfenringe entstehen.
// Die Ringe sind kleine Wellen im Relief, genau aus dem Abstand zur Ringmitte berechnet (keine Bildschirm-Ableitungen).
// Wie von Hand verlegt (seit der Design-Runde): jeder Stein liegt etwas schief (tilt), in Flecken wachsen Moos und Gras in den
// Fugen und kriechen über die Steinränder (moss), in grünen Plattenfugen blühen winzige Blümchen (flowers), manche Platten haben
// einen Sprung (cracks). Feines blendet aus der Ferne aus.
// Winter (seit dem 22.12.2026, snow.gdshaderinc): dicke Schneedecke; auf den Gehwegen in der Mitte festgetreten (grauer, glatter),
// auf der Straße Fahrspuren mit grauem Matsch; unter Dächern und Markisen kein Schnee.
shader_type spatial;

#include "res://assets/shaders/snow.gdshaderinc"

global uniform float weather_wet;
global uniform float weather_rain;
// Himmel zum Spiegeln (setzt DayCycle): Pfützen und nasse Steine spiegeln ihn im flachen Blickwinkel
global uniform vec4 sky_reflect_color : source_color;
// Pfützen erlaubt (Pflaster, Platten; Stufen und Bordsteine nie)
uniform bool puddles = true;

uniform int pattern = 0;
// Größe eines Steins in m (Kopfstein: Abstand der Steine; Platten: Reihenhöhe)
uniform float stone_size = 0.17;
// Farben der Steine (je Stein gemischt) und der Fuge
uniform vec4 color_a : source_color = vec4(0.62, 0.5, 0.42, 1.0);
uniform vec4 color_b : source_color = vec4(0.72, 0.6, 0.48, 1.0);
uniform vec4 color_c : source_color = vec4(0.55, 0.47, 0.44, 1.0);
uniform vec4 color_accent : source_color = vec4(0.78, 0.55, 0.42, 1.0);
uniform vec4 joint_color : source_color = vec4(0.34, 0.28, 0.23, 1.0);
// Fugenbreite als Anteil des Steins (Kopfstein) bzw. in m (Platten, Bordstein)
uniform float joint = 0.12;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.9;
uniform float bump_strength = 1.0;
// Muster um 90° drehen (Reihen quer statt längs)
uniform bool rotate_90 = false;
// Wie von Hand verlegt: Neigung je Stein (Höhe je m), Moos/Gras in den Fugen (0 = keins), seine Farbe, Blümchen in grünen
// Plattenfugen (0 = keine), Anteil gesprungener Platten
uniform float tilt = 0.08;
uniform float moss = 0.6;
uniform vec4 moss_color : source_color = vec4(0.36, 0.46, 0.2, 1.0);
uniform float flowers = 0.6;
uniform float cracks = 0.12;

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 local_pos;
varying vec3 local_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	local_pos = VERTEX;
	local_normal = NORMAL;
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

float vnoise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1, 0)), f.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), f.x), f.y);
}

// Ableitung von smoothstep(a, b, x) nach x
float smoothstep_slope(float a, float b, float x) {
	float t = clamp((x - a) / (b - a), 0.0, 1.0);
	return 6.0 * t * (1.0 - t) / (b - a);
}

// Tropfenringe in einer Pfütze: Steigung (Höhe je m) der Wellen an der Stelle p (m). Zwei versetzte Raster, je Zelle ein Tropfen
// an zufälliger Stelle und Zeit; der Ring wächst und verebbt.
vec2 ripple_slope(vec2 p, float t) {
	vec2 s = vec2(0.0);
	for (int layer = 0; layer < 2; layer++) {
		float cell_size = 0.32;
		vec2 q = p / cell_size + float(layer) * vec2(0.5, 0.37);
		vec2 cell = floor(q);
		vec2 center = cell + 0.3 + 0.4 * hash22(cell + float(layer) * 13.0);
		float phase = fract(t * (0.75 + 0.5 * hash12(cell + 5.0)) + hash12(cell * 1.7 + float(layer)));
		vec2 d = (q - center) * cell_size;
		float dist = length(d);
		float radius = phase * 0.075;
		float x = (dist - radius) / 0.008;
		// Welle: Ableitung einer Glocke um den Ring, nach außen hin schwächer
		float wave = -2.0 * x * exp(-x * x) * (1.0 - phase) * (1.0 - phase);
		s += d / max(dist, 1e-4) * wave;
	}
	return s;
}

// Farbe eines Steins aus seiner Nummer: Mischung aus drei warmen Tönen, selten ein Akzentstein
vec3 stone_color(vec2 id) {
	float h = hash12(id * 1.37 + 4.1);
	float h2 = hash12(id * 2.11 + 9.7);
	vec3 c = h < 0.4 ? mix(color_a.rgb, color_b.rgb, h / 0.4) : mix(color_b.rgb, color_c.rgb, (h - 0.4) / 0.6);
	c = mix(c, color_accent.rgb, step(0.9, h2) * 0.8);
	return c * (0.88 + 0.22 * hash12(id + 17.3));
}

void fragment() {
	bool top = abs(world_normal.y) > 0.5;
	vec2 uv;
	// Richtungen von u und v in der Welt (für das Relief)
	vec3 axis_u;
	vec3 axis_v;
	if (top) {
		uv = rotate_90 ? world_pos.zx : world_pos.xz;
		axis_u = rotate_90 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
		axis_v = rotate_90 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0);
	} else if (abs(world_normal.x) > abs(world_normal.z)) {
		uv = vec2(world_pos.z, world_pos.y);
		axis_u = vec3(0.0, 0.0, 1.0);
		axis_v = vec3(0.0, 1.0, 0.0);
	} else {
		uv = vec2(world_pos.x, world_pos.y);
		axis_u = vec3(1.0, 0.0, 0.0);
		axis_v = vec3(0.0, 1.0, 0.0);
	}
	// Steigung des Reliefs (Höhe je m entlang u und v)
	vec2 slope = vec2(0.0);
	// Größe eines Bildpunkts auf dem Boden (m)
	float px = length(fwidth(world_pos)) + 1e-5;
	vec3 col;
	float height;
	float edge_m;
	vec2 id;
	// Stein (1) oder Fuge (0) und halbe Fugenbreite in m (für Moos)
	float stone_mask = 1.0;
	float joint_half = 0.0;
	if (pattern == 0 || pattern == 3) {
		// runde Steine: Voronoi-Zellen (leicht in Reihen), Abstand zur nächsten Zellgrenze
		float s = stone_size;
		vec2 q = uv / s;
		if (pattern == 3) {
			q.x += mod(floor(q.y), 2.0) * 0.5;
		}
		vec2 cell = floor(q);
		vec2 f = fract(q);
		float d1 = 8.0;
		float d2 = 8.0;
		vec2 best = vec2(0.0);
		vec2 r1 = vec2(1.0, 0.0);
		vec2 r2 = vec2(-1.0, 0.0);
		float ky = pattern == 3 ? 1.0 : 1.15;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 g = vec2(float(x), float(y));
				vec2 o = pattern == 3 ? vec2(0.5) + (hash22(cell + g) - 0.5) * 0.35 : 0.15 + 0.7 * hash22(cell + g);
				vec2 r = g + o - f;
				r.y *= ky;
				float d = dot(r, r);
				if (d < d1) {
					d2 = d1;
					r2 = r1;
					d1 = d;
					r1 = r;
					best = cell + g;
				} else if (d < d2) {
					d2 = d;
					r2 = r;
				}
			}
		}
		id = best;
		edge_m = (sqrt(d2) - sqrt(d1)) * 0.5 * s;
		float j = joint * s;
		float stone = smoothstep(j * 0.5 - px, j * 0.5 + px, edge_m);
		// Wölbung: zur Steinmitte hin weich ansteigend
		// gewölbt nur am Rand, oben flach (sonst laufen Knickkanten von den Ecken zur Steinmitte)
		float rim = j * 0.5 + s * 0.13;
		height = smoothstep(j * 0.3, rim, edge_m);
		// Steigung des Randabstands: zeigt von der Fuge weg zur Steinmitte
		vec2 ge = 0.5 * (vec2(r1.x, r1.y * ky) / max(length(r1), 1e-4) - vec2(r2.x, r2.y * ky) / max(length(r2), 1e-4));
		slope = ge * smoothstep_slope(j * 0.3, rim, edge_m);
		// jeder Stein liegt etwas schief (fest je Stein)
		slope += (hash22(id * 3.7 + 1.3) - 0.5) * tilt * height;
		col = mix(joint_color.rgb, stone_color(id), stone);
		stone_mask = stone;
		joint_half = j * 0.5;
	} else if (pattern == 1) {
		// Platten in Reihen, jede Reihe mit eigener Breite und Versatz
		float rh = stone_size;
		float row = floor(uv.y / rh);
		float w = rh * (0.9 + 0.7 * hash12(vec2(row, 3.7)));
		float xr = uv.x + hash12(vec2(row, 8.1)) * w;
		float colm = floor(xr / w);
		id = vec2(colm, row);
		float fx = fract(xr / w) * w;
		float fy = fract(uv.y / rh) * rh;
		// Ränder leicht unregelmäßig
		float wob = (vnoise(uv * 9.0) - 0.5) * 0.012;
		edge_m = min(min(fx, w - fx), min(fy, rh - fy)) + wob;
		float stone = smoothstep(joint * 0.5 - px, joint * 0.5 + px, edge_m);
		// Kissenform: Rundung zu den Längs- und Querfugen einzeln, malgenommen – runde Ecken ohne Knickkanten
		float ex = min(fx, w - fx) + wob;
		float ey = min(fy, rh - fy) + wob;
		float a0 = joint * 0.3;
		float a1 = joint * 0.5 + 0.05;
		float hx = smoothstep(a0, a1, ex);
		float hy = smoothstep(a0, a1, ey);
		height = hx * hy;
		slope = vec2((fx < w - fx ? 1.0 : -1.0) * smoothstep_slope(a0, a1, ex) * hy,
			(fy < rh - fy ? 1.0 : -1.0) * smoothstep_slope(a0, a1, ey) * hx);
		slope += (hash22(id * 3.7 + 1.3) - 0.5) * tilt * 0.4 * height;
		col = mix(joint_color.rgb, stone_color(id), stone);
		// Flecken und leichte Abnutzung auf jeder Platte
		col *= 0.93 + 0.12 * vnoise(uv * 2.3 + id * 3.1);
		stone_mask = stone;
		joint_half = joint * 0.5;
		// manche Platten haben einen Sprung: eine zackige Linie durch einen Punkt der Platte (nur aus der Nähe)
		float fine = 1.0 - smoothstep(0.002, 0.006, px);
		if (cracks > 0.0 && fine > 0.0 && hash12(id * 5.3 + 0.7) < cracks) {
			vec2 c0 = vec2(w, rh) * (0.3 + 0.4 * hash22(id + 4.4));
			float ang = hash12(id + 8.8) * 3.14159;
			vec2 dir = vec2(cos(ang), sin(ang));
			vec2 rel = vec2(fx, fy) - c0;
			float along_crack = dot(rel, dir);
			float dist = dot(rel, vec2(-dir.y, dir.x)) + (vnoise(vec2(along_crack * 38.0, id.x * 3.1)) - 0.5) * 0.012
				+ (vnoise(vec2(along_crack * 140.0, id.y)) - 0.5) * 0.003;
			float crack = 1.0 - smoothstep(0.0007, 0.0007 + px, abs(dist));
			col = mix(col, joint_color.rgb * 0.75, crack * stone * fine);
		}
	} else if (pattern == 4) {
		// ruhiger Sandstein: weiche Wolken in zwei Tönen, ein paar helle Sprenkel, keine Fugen
		vec3 lp = local_pos;
		vec2 luv = abs(local_normal.y) > 0.5 ? lp.xz : (abs(local_normal.x) > abs(local_normal.z) ? lp.zy : lp.xy);
		uv = luv;
		id = vec2(0.0);
		float cloud = vnoise(luv * 1.6 + 3.1) * 0.6 + vnoise(luv * 4.3) * 0.4;
		col = mix(color_a.rgb, color_b.rgb, smoothstep(0.25, 0.75, cloud));
		col = mix(col, color_c.rgb, smoothstep(0.62, 0.8, vnoise(luv * 7.0 + 11.0)) * 0.5);
		height = 0.0;
		edge_m = 1.0;
	} else {
		// Bordstein: lange Quader entlang u
		float L = stone_size;
		float k = floor(uv.x / L);
		float fx = fract(uv.x / L) * L;
		id = vec2(k, 0.0);
		edge_m = min(fx, L - fx) + (vnoise(uv * 8.0) - 0.5) * 0.008;
		float stone = smoothstep(joint * 0.5 - px, joint * 0.5 + px, edge_m);
		height = smoothstep(joint * 0.3, joint * 0.5 + 0.04, edge_m);
		slope = vec2(fx < L - fx ? 1.0 : -1.0, 0.0) * smoothstep_slope(joint * 0.3, joint * 0.5 + 0.04, edge_m);
		col = mix(joint_color.rgb, stone_color(id), stone);
		stone_mask = stone;
		joint_half = joint * 0.5;
	}
	// Moos und Gras in den Fugen: in Flecken (fest in der Welt), ein wenig kriecht über die Steinränder
	float green = 0.0;
	float patch_m = 0.0;
	if (moss > 0.0 && top && pattern != 4) {
		float patch_n = vnoise(world_pos.xz * 0.45 + 5.0) * 0.7 + vnoise(world_pos.xz * 1.7 + 1.0) * 0.3;
		patch_m = smoothstep(0.42, 0.7, patch_n) * moss;
		float creep = (1.0 - smoothstep(joint_half, joint_half + 0.014, edge_m)) * vnoise(uv * 30.0);
		green = clamp(patch_m * max(1.0 - stone_mask, creep * 0.7), 0.0, 1.0);
		vec3 mc = moss_color.rgb * (0.75 + 0.5 * vnoise(uv * 26.0 + 3.0));
		col = mix(col, mc, green);
		// Blümchen in grünen Plattenfugen (weiß oder gelb, nur aus der Nähe)
		float near_f = 1.0 - smoothstep(0.0015, 0.004, px);
		if (flowers > 0.0 && pattern == 1 && near_f > 0.0) {
			vec2 fq = uv / 0.08;
			vec2 fc = floor(fq);
			float fd = length((fq - fc - (0.15 + 0.7 * hash22(fc + 7.7))) * 0.08);
			float bloom = (1.0 - smoothstep(0.004, 0.0045 + px, fd)) * step(hash12(fc + 2.2), flowers * 0.6);
			bloom *= smoothstep(0.3, 0.6, patch_m) * (1.0 - stone_mask) * near_f;
			vec3 petal = hash12(fc + 9.1) < 0.6 ? vec3(0.97, 0.95, 0.88) : vec3(1.0, 0.84, 0.3);
			col = mix(col, petal, bloom);
		}
	}
	// feine Körnung, aus der Ferne ausgeblendet
	float grain = vnoise(uv * 40.0) * (1.0 - smoothstep(0.004, 0.012, px));
	col *= 0.96 + 0.08 * grain;
	// aus der Ferne: Fugen und Wölbung weich verschwinden lassen
	float far = pattern == 4 ? 0.0 : smoothstep(stone_size * 0.06, stone_size * 0.22, px);
	col = mix(col, mix(stone_color(id), mix(joint_color.rgb, moss_color.rgb, patch_m), 0.15), far * 0.6);
	height *= 1.0 - far;
	// Nässe: Steine dunkler und satter, Oberseiten glänzen (Fugen bleiben matter)
	float wet = clamp(weather_wet, 0.0, 1.0);
	float roughness = roughness_value;
	float specular = 0.3;
	if (wet > 0.001) {
		col = mix(col, col * col * 1.15, 0.35 * wet) * (1.0 - 0.3 * wet);
		roughness = mix(roughness, mix(0.5, 0.22, height), wet);
		specular = mix(0.3, 0.5, wet);
	}
	// Pfützen: in großen, weichen Flecken (fest in der Welt), zuerst in den Fugen; wachsen mit der Nässe, trocknen vom Rand her
	float puddle = 0.0;
	if (puddles && top && pattern != 4 && pattern != 2 && wet > 0.25) {
		float n = vnoise(world_pos.xz * 0.7 + 7.3) * 0.65 + vnoise(world_pos.xz * 2.2 + 2.1) * 0.35;
		float level = mix(0.92, 0.72, smoothstep(0.25, 1.0, wet));
		n += (1.0 - height) * 0.05;
		puddle = smoothstep(level, level + 0.035, n);
		col = mix(col, col * 0.42, puddle);
		roughness = mix(roughness, 0.04, puddle);
		specular = mix(specular, 0.6, puddle);
		// im Wasser kein Steinrelief, dafür Tropfenringe (aus der Ferne ausgeblendet)
		slope *= 1.0 - puddle;
		if (weather_rain > 0.02) {
			float near = 1.0 - smoothstep(0.004, 0.02, px);
			slope += ripple_slope(uv, TIME) * puddle * near * min(weather_rain * 1.5, 1.0) * 30.0;
		}
	}
	// Schnee (seit dem Winter): cover = so viel Schnee deckt die Steine zu (0–1); icy = gefrorene Pfütze (Schritt 2 des Winters)
	float cover = 0.0;
	float icy = 0.0;
	float ice_rim = 0.0;
	vec3 snow_n = vec3(0.0, 1.0, 0.0);
	if (snow_cover > 0.001 && world_normal.y > 0.3) {
		float snow = snow_amount(world_pos, world_normal, snow_open(world_pos));
		if (snow > 0.0) {
			vec2 trail = snow_trails(world_pos);
			// Verkehr (r): auf der Fahrspur etwas grauer, in den Radspuren matschig und zusammengeschoben – am Rand unruhig
			float lane = clamp(trail.x * 3.0, 0.0, 1.0);
			float wheel = smoothstep(0.4, 0.95, trail.x + (snow_noise(world_pos.xz * 2.2) - 0.5) * 0.35);
			float slush = wheel * (0.55 + 0.45 * snow_noise(world_pos.xz * 5.0 + vec2(7.0)));
			// festgetreten (g): grauer und glatter, aus der Nähe ein feines Muster wie von vielen Schritten
			float trod = clamp(trail.y, 0.0, 1.0) * snow_trodden;
			cover = snow * (1.0 - slush * 0.55);
			// gefrorene Pfützen: auf festgetretenen Wegen und in den Radspuren glattes, dunkles Eis – dort, wo bei Regen
			// Pfützen stehen (dasselbe Rauschen)
			if (puddles && top && pattern != 4 && pattern != 2) {
				float pn = vnoise(world_pos.xz * 0.7 + 7.3) * 0.65 + vnoise(world_pos.xz * 2.2 + 2.1) * 0.35;
				icy = smoothstep(0.66, 0.71, pn) * clamp(max(trail.y * 1.8, wheel), 0.0, 1.0);
				// am Rand ein heller, frostiger Saum (so liest es sich als Eis, nicht als Schatten)
				ice_rim = smoothstep(0.66, 0.685, pn) * (1.0 - smoothstep(0.69, 0.73, pn));
			}
			// Eis deckt ganz und glatt zu (in den Radspuren sonst grelle Pflastersteine unter dem Glanz)
			cover = mix(cover, snow, icy);
			vec3 s_col = snow_albedo(world_pos, px);
			float steps = snow_noise(world_pos.xz * 9.0 + vec2(3.0)) * (1.0 - smoothstep(0.006, 0.02, px));
			s_col = mix(s_col, s_col * vec3(0.86, 0.87, 0.9) * (0.96 + 0.06 * steps), trod);
			s_col = mix(s_col, s_col * vec3(0.82, 0.81, 0.79), lane * 0.6);
			s_col = mix(s_col, vec3(0.52, 0.5, 0.48), wheel * 0.5);
			// Eis: bläulich grau mit hellen Bläschen und feinen Rissen (aus der Ferne ausgeblendet)
			float bubbles = smoothstep(0.82, 0.9, snow_noise(world_pos.xz * 14.0)) * (1.0 - smoothstep(0.004, 0.012, px));
			s_col = mix(s_col, mix(vec3(0.5, 0.58, 0.66), vec3(0.82, 0.87, 0.92), max(bubbles * 0.6, ice_rim * 0.9)), icy);
			// unter dem Matsch nasse, dunkle Steine
			col = mix(col, col * col * 0.75, wheel * snow);
			roughness = mix(roughness, 0.35, wheel * snow);
			col = mix(col, s_col, cover);
			roughness = mix(roughness, mix(mix(0.85, 0.62, max(trod, wheel)), 0.06, icy), cover);
			specular = mix(specular, mix(0.36, 0.55, icy), cover);
			// sanfte Wellen der Decke (festgetreten flacher, Eis glatt)
			vec2 sl = snow_slope_xz(world_pos) * (1.0 - max(trod, wheel) * 0.6) * (1.0 - icy);
			snow_n = normalize(world_normal - vec3(sl.x, 0.0, sl.y));
		}
	}
	ALBEDO = col;
	ROUGHNESS = roughness;
	if (bump_strength > 0.0) {
		// Relief aus der Steigung (in der Welt), geglättet auf die Größe eines Bildpunkts: ist die Rundung
		// der Steinkante schmaler als ein paar Bildpunkte, wird sie sanft flacher (sonst flimmert es)
		float soft = 1.0 - smoothstep(0.012, 0.04, px);
		vec3 grad = (slope.x * axis_u + slope.y * axis_v) * (1.0 - far) * mix(soft, 1.0, puddle);
		vec3 g = (VIEW_MATRIX * vec4(grad, 0.0)).xyz;
		NORMAL = normalize(NORMAL - g * bump_strength * 0.035);
	}
	vec3 emit = vec3(0.0);
	if (cover > 0.0) {
		// unter dem Schnee verschwinden Steinrelief und Fugen; Eiskristalle glitzern in der Sonne
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(snow_n, 0.0)).xyz, cover));
		emit += vec3(1.0, 0.98, 0.92) * snow_glitter(world_pos, normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz), px)
			* 1.6 * step(0.5, cover) * (1.0 - icy);
	}
	// Spiegelung des Himmels: in Pfützen kräftig, auf nassen Steinen schwach – stärker, je flacher man darüber schaut
	float sheen = puddle * 0.8 + wet * 0.06 * height + icy * cover * 0.7;
	if (sheen > 0.001) {
		float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
		float fresnel = 0.02 + 0.98 * pow(1.0 - facing, 5.0);
		// schwach: die Pfütze bleibt dunkles Wasser mit hellem Schimmer, kein weißer Fleck
		emit += sky_reflect_color.rgb * sheen * fresnel * 0.5;
	}
	EMISSION = emit;
	SPECULAR = specular;
}
