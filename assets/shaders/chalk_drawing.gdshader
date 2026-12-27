// Kreidebild auf dem Gehweg (ChalkDrawings, seit der Design-Runde „22 Verbesserungen“): liegt als dünne Fläche knapp über dem
// Pflaster. Regen wäscht es ungleichmäßig weg (wash: 0 = frisch gemalt, 1 = ganz weg) – erst verschwinden die dünnen Stellen
// und Flecken, zuletzt die kräftigen Striche. Nasse Kreide wirkt dunkler und satter. Im Winter liegt Schnee darüber (snow_cover).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_disabled;

uniform sampler2D drawing : source_color, filter_linear_mipmap, repeat_disable;
uniform float wash : hint_range(0.0, 1.0) = 0.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.85;
// Größe des Bilds in Metern (für gleich große Wasch-Flecken bei allen Bildern)
uniform vec2 size_m = vec2(1.0, 1.0);
global uniform float weather_wet;
global uniform float snow_cover;

float chalk_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float chalk_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(chalk_hash(i), chalk_hash(i + vec2(1.0, 0.0)), u.x), mix(chalk_hash(i + vec2(0.0, 1.0)), chalk_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec4 t = texture(drawing, UV);
	vec2 p = UV * size_m;
	float blotch = chalk_noise(p * 6.0) * 0.6 + chalk_noise(p * 17.0 + 5.0) * 0.4;
	float keep = smoothstep(wash - 0.12, wash + 0.12, blotch * 0.75 + t.a * 0.3);
	keep *= 1.0 - smoothstep(0.85, 1.0, wash);
	ALBEDO = t.rgb * mix(1.0, 0.78, weather_wet);
	ALPHA = t.a * opacity * keep * (1.0 - wash * 0.35) * (1.0 - clamp(snow_cover, 0.0, 1.0));
	ROUGHNESS = 1.0;
}
