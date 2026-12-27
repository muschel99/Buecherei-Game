shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, specular_schlick_ggx;
// Bachwasser im Garten. Seit dem Feinschliff am Garten (Wunsch der Entwicklerin: „das Wasser soll richtig fließen, leicht blau
// aber durchscheinend, sodass man einzelne Steine auf dem Grund sieht“): durchsichtig – man sieht das Bachbett mit den Kieseln
// (aus dem Bild hinter dem Wasser, leicht gebrochen von den Wellen), je tiefer, desto blauer. Die Wellen fließen entlang des
// Bachs (Texturkoordinaten vom Bau-Script: x = Weg in Fließrichtung, y = quer, in m), schneller in der Mitte als am Rand; am Grund
// tanzen Lichtkringel; am flachen Ufer ein Hauch Schaum. Neigung aus Nachbarwerten des Rauschens (keine Bildschirm-Ableitungen –
// die gäben Treppchen); in der Ferne werden die Wellen ruhiger (kein Flimmern).
// Seit der Design-Runde „22 Verbesserungen“: Sonnenglitzer – winzige Wellenfacetten (Zellen, die sich auf den Wellen wiegen)
// spiegeln die Sonne kurz zur Kamera. Richtung und Stärke setzt DayCycle (sun_glint, w = 0 nachts, bei Regen,
// Nebel, dichten Wolken); in der Ferne und am flachen Rand keins.
// Winter (seit dem Winter, Schritt 2 in .scratch/winter): der Bach ist zugefroren (season_winter) – bläulich-weißes Eis mit feinen
// Rissen und Bläschen, milchig in Flecken; wo es klar ist, schimmert das Bachbett schwach durch. Schnee liegt in Flecken darauf
// und am flachen Ufer. Die Wellen stehen still (nur noch ein sanftes, festes Relief).

uniform vec4 shallow_color : source_color = vec4(0.3, 0.55, 0.62, 1.0);
uniform vec4 deep_color : source_color = vec4(0.08, 0.27, 0.4, 1.0);
// Wie schnell das Wasser mit der Tiefe blau wird (je m)
uniform float absorption = 2.6;
// Farbton des Wassers über dem Grund (1 = ungefärbt)
uniform vec4 tint : source_color = vec4(0.76, 0.9, 0.95, 1.0);
// Fließgeschwindigkeit (m/s, in der Mitte), Größe und Stärke der Wellen, Lichtbrechung
uniform float speed = 0.42;
uniform float ripple_scale = 2.4;
uniform float ripple_strength = 0.5;
uniform float refraction = 0.06;
uniform float fade_distance = 18.0;
uniform float caustics = 0.35;
uniform float foam = 0.35;
uniform float roughness_value : hint_range(0.0, 1.0) = 0.04;

// Funken: Größe der Facetten (je m), wie scharf sie spiegeln, wie hell
uniform float glint_cells = 42.0;
uniform float glint_sharpness = 420.0;
uniform float glint_strength = 6.0;
global uniform vec4 sun_glint;
global uniform float season_winter;
global uniform vec4 snow_color : source_color;

// Eis im Winter: Farbe (klar, milchig), Größe der Risse (je m), so viel Schnee liegt in Flecken darauf (0–1)
uniform vec4 ice_clear : source_color = vec4(0.5, 0.66, 0.75, 1.0);
uniform vec4 ice_milky : source_color = vec4(0.8, 0.87, 0.92, 1.0);
uniform float ice_cracks = 2.2;
uniform float ice_snow = 0.45;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Wellen-Höhe an der Stelle g (x entlang, y quer, m) zur Zeit t: zwei Schichten, die verschieden schnell mitfließen
float waves(vec2 g, float t) {
	float v = speed * (1.0 - 0.45 * clamp(abs(g.y) / 0.65, 0.0, 1.0));
	float a = value_noise(vec2(g.x - t * v, g.y * 1.6) * ripple_scale);
	float b = value_noise(vec2(g.x * 1.9 - t * v * 2.1, g.y * 2.8 + t * 0.07) * ripple_scale * 1.3);
	return a * 0.62 + b * 0.38;
}

// Lichtkringel am Grund (Lage in der Welt, m): helle Netzlinien, die langsam wandern
float caustic(vec2 q, float t) {
	vec2 p = q * 3.2;
	float c = 0.0;
	for (int k = 0; k < 2; k++) {
		vec2 i = floor(p);
		vec2 f = fract(p);
		float d1 = 8.0;
		float d2 = 8.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 g = vec2(float(x), float(y));
				vec2 o = vec2(hash(i + g), hash(i + g + 7.3));
				o = 0.5 + 0.45 * sin(t * 0.9 + 6.2831 * o);
				float d = length(g + o - f);
				if (d < d1) {
					d2 = d1;
					d1 = d;
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
		c += 1.0 - smoothstep(0.0, 0.16, d2 - d1);
		p = p * 1.7 + vec2(3.1, 1.7);
	}
	return c * 0.5;
}

// Risse im Eis (Lage in der Welt, m): 1 auf einem Riss, sonst 0 – Kanten zwischen unregelmäßigen Zellen
float cracks(vec2 q) {
	vec2 p = q * ice_cracks;
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = vec2(hash(i + g), hash(i + g + 7.3));
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return 1.0 - smoothstep(0.0, 0.05, d2 - d1);
}

// Lage in der Kamera hinter dem Bildpunkt uv (aus dem Tiefenbild)
vec3 view_behind(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return v.xyz / v.w;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float ice = clamp(season_winter, 0.0, 1.0);
	// im Eis steht die Zeit still (Wellen, Lichtkringel, Funken)
	float t = ice > 0.999 ? 0.0 : TIME;
	vec2 g = UV;
	float dist = length(CAMERA_POSITION_WORLD - world_pos);
	float strength = ripple_strength * (1.0 - smoothstep(fade_distance * 0.4, fade_distance, dist)) * (1.0 - 0.75 * ice);
	float e = 0.03;
	float h = waves(g, t);
	float hx = waves(g + vec2(e, 0.0), t);
	float hy = waves(g + vec2(0.0, e), t);
	// Neigung in den Texturkoordinaten -> Normale über Tangente (entlang) und Binormale (quer) des Bands
	vec2 slope = vec2(hx - h, hy - h) / e * strength * 0.09;
	NORMAL = normalize(NORMAL - TANGENT * slope.x - BINORMAL * slope.y);

	// Grund hinter dem Wasser: Tiefe (senkrecht) aus dem Tiefenbild, Bild leicht gebrochen
	vec3 behind = view_behind(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 bed_world = (INV_VIEW_MATRIX * vec4(behind, 1.0)).xyz;
	float depth = max(world_pos.y - bed_world.y, 0.0);
	vec2 ruv = SCREEN_UV + slope * refraction * clamp(depth * 6.0, 0.0, 1.0) / max(dist * 0.25, 1.0);
	vec3 behind_r = view_behind(ruv, INV_PROJECTION_MATRIX);
	if (behind_r.z > VERTEX.z) {
		// dort liegt etwas vor dem Wasser (Ufersteine, Schilf): nicht hineinbrechen
		ruv = SCREEN_UV;
		behind_r = behind;
	}
	vec3 bed_r = (INV_VIEW_MATRIX * vec4(behind_r, 1.0)).xyz;
	float depth_r = max(world_pos.y - bed_r.y, 0.0);
	vec3 bed = textureLod(screen_tex, ruv, 0.0).rgb;
	// Lichtkringel am Grund (heller, wo schon Licht ist – nachts nicht)
	float c = ice > 0.999 ? 0.0 : caustic(bed_r.xz, t) * (1.0 - smoothstep(fade_distance * 0.3, fade_distance * 0.8, dist))
		* (1.0 - ice);
	bed *= 1.0 + caustics * c * smoothstep(0.02, 0.08, depth_r);
	// je tiefer, desto blauer
	float a = 1.0 - exp(-absorption * depth_r);
	vec3 water = mix(shallow_color.rgb, deep_color.rgb, clamp(depth_r * 3.2, 0.0, 1.0));
	// Schaum: am flachen Rand ein heller Hauch, der mitfließt
	float froth = smoothstep(0.035, 0.0, depth) * smoothstep(0.55, 0.75, waves(g * vec2(2.0, 4.0), t * 1.3)) * foam * (1.0 - ice);
	// Licht: die Wasserfarbe wird beleuchtet (ALBEDO), der Grund kommt schon beleuchtet aus dem Bild (EMISSION)
	ALBEDO = mix(water * a, vec3(0.95), froth);
	EMISSION = bed * tint.rgb * (1.0 - a) * (1.0 - froth);
	float rough = roughness_value;
	float snow_on_ice = 0.0;
	if (ice > 0.001) {
		// Eis: milchig in großen Flecken, sonst klar (dort schimmert der Grund durch); Risse und Bläschen nur aus der Nähe
		float near_ice = 1.0 - smoothstep(fade_distance * 0.3, fade_distance * 0.7, dist);
		float milky = smoothstep(0.35, 0.75, value_noise(world_pos.xz * 1.3 + 4.1) * 0.7 + value_noise(world_pos.xz * 4.0) * 0.3);
		vec3 ice_col = mix(ice_clear.rgb, ice_milky.rgb, milky);
		float crack = cracks(world_pos.xz) * near_ice * (0.5 + 0.5 * milky);
		float bubble = smoothstep(0.86, 0.93, value_noise(world_pos.xz * 22.0)) * near_ice;
		ice_col = mix(ice_col, vec3(0.93, 0.96, 0.98), max(crack * 0.7, bubble * 0.5));
		// Schnee auf dem Eis: in Flecken, die der Wind zusammengeweht hat, und am flachen Ufer
		float drift = value_noise(world_pos.xz * 0.8 + 11.0) * 0.75 + value_noise(world_pos.xz * 3.1) * 0.25;
		snow_on_ice = clamp(smoothstep(1.0 - ice_snow, 1.0 - ice_snow + 0.12, drift) + smoothstep(0.04, 0.0, depth), 0.0, 1.0);
		float clear = (1.0 - milky) * (1.0 - snow_on_ice);
		vec3 ice_albedo = mix(ice_col * (1.0 - 0.45 * clear), snow_color.rgb, snow_on_ice);
		ALBEDO = mix(ALBEDO, ice_albedo, ice);
		EMISSION = mix(EMISSION, bed * vec3(0.7, 0.85, 0.95) * clear * 0.35, ice);
		rough = mix(rough, mix(0.08, 0.85, snow_on_ice), ice);
	}
	// Sonnenglitzer: je Zelle eine Facette, die sich wiegt; spiegelt sie die Sonne zur Kamera, blitzt sie
	if (sun_glint.w > 0.001) {
		float near = 1.0 - smoothstep(fade_distance * 0.25, fade_distance * 0.6, dist);
		// Zellen in der Welt (nicht in den Texturkoordinaten des Bands – die sind an manchen Stellen verzerrt und gäben Striche);
		// Nummern klein halten, das Zufalls-Rauschen gibt bei großen Zahlen Streifen
		vec2 q = world_pos.xz * glint_cells;
		vec2 cell = mod(floor(q), vec2(241.0));
		vec2 h2 = vec2(hash(cell), hash(cell + 17.31));
		vec2 tilt = vec2(sin(t * (1.3 + h2.x * 1.4) + h2.y * 6.2831), cos(t * (1.1 + h2.y * 1.6) + h2.x * 6.2831)) * 0.22;
		// rund in der Zelle (kein Kästchen): zum Rand hin dunkler
		float round_spot = 1.0 - smoothstep(0.12, 0.34, length(fract(q) - 0.5));
		vec3 n_world = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 n_facet = normalize(n_world + vec3(tilt.x, 0.0, tilt.y));
		vec3 to_cam = normalize(CAMERA_POSITION_WORLD - world_pos);
		float s = max(dot(reflect(-to_cam, n_facet), normalize(sun_glint.xyz)), 0.0);
		float glint = pow(s, glint_sharpness) * glint_strength * sun_glint.w * near * round_spot;
		EMISSION += vec3(1.0, 0.95, 0.84) * glint * (1.0 - froth) * smoothstep(0.02, 0.06, depth) * (1.0 - snow_on_ice);
	}
	ALPHA = 1.0;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = 0.6;
}
