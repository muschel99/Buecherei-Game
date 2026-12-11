// Vorschau beim Platzieren (Design-Runde, Wunsch der Entwicklerin: das blaue Leuchten gefiel ihr nicht): eine dünne
// Schicht über dem echten Möbel (das in seinen eigenen Farben und im Licht des Raums zu sehen ist). Sie zeigt nur:
// - passt: ein feiner, warm-heller Rand, der langsam atmet (wie „hier könnte es stehen“)
// - passt nicht: sanft korallrot getönt, mit kräftigerem Rand
// tint 0 = passt, 1 = passt nicht (FurnitureUtils.set_blueprint_valid blendet weich über).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec3 valid_color : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 invalid_color : source_color = vec3(0.95, 0.42, 0.36);
uniform float tint = 0.0;
// Deckkraft über die ganze Fläche: passt / passt nicht
uniform float valid_fill = 0.06;
uniform float invalid_fill = 0.4;
// Rand (je nach Blickwinkel): Stärke und wie schmal
uniform float rim_strength = 0.55;
uniform float rim_sharpness = 2.2;
// Atmen: wie schnell (pro Sekunde) und wie stark der Rand schwankt
uniform float breathe_speed = 1.6;
uniform float breathe = 0.35;
// liegt ein winziges Stück außen auf dem Modell (sonst Sprenkel)
uniform float inflate = 0.0015;

void vertex() {
	VERTEX += NORMAL * inflate;
}

void fragment() {
	float t = clamp(tint, 0.0, 1.0);
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - facing, rim_sharpness);
	float pulse = 1.0 - breathe * (0.5 + 0.5 * sin(TIME * breathe_speed * 6.2832));
	ALBEDO = mix(valid_color, invalid_color, t);
	ALPHA = clamp(mix(valid_fill, invalid_fill, t) + rim * rim_strength * pulse, 0.0, 0.9);
}
