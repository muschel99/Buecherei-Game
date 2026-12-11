// Vögel hoch am Himmel (seit der Design-Runde, SkyFlocks): kleine dunkle Silhouetten, die mit den Flügeln schlagen.
// Je Vogel (INSTANCE_CUSTOM): x = Versatz im Takt (0–1), y = Flügelschläge je Sekunde, z = Gleiten (0 = schlagen, 1 = gleiten).
// Die Flügel sind dünne Flächen: beide Seiten sichtbar (von unten sieht man sie meist).
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform vec3 color : source_color = vec3(0.17, 0.15, 0.14);
// Wie weit die Flügelspitzen hoch und runter schlagen (je m Abstand vom Körper)
uniform float flap_amount = 0.55;

void vertex() {
	float span = abs(VERTEX.x);
	float s = sin(TIME * INSTANCE_CUSTOM.y * 6.2832 + INSTANCE_CUSTOM.x * 6.2832) * (1.0 - INSTANCE_CUSTOM.z);
	// beim Gleiten leicht nach oben gebogen (V-Form)
	VERTEX.y += (s * flap_amount + INSTANCE_CUSTOM.z * 0.12) * span;
	VERTEX.x *= 1.0 - abs(s) * 0.1;
}

void fragment() {
	ALBEDO = color;
	ROUGHNESS = 1.0;
}
