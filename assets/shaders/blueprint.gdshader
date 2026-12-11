shader_type spatial;
// Buch-Vorschau: ein Kästchen dort, wo das Buch hinkäme (Bücher und, mit box_edges = false, alles andere ohne echtes
// Modell). Seit der Design-Runde (Wunsch der Entwicklerin: das blaue Leuchten gefiel ihr nicht) wie mit Bleistift auf
// Papier skizziert statt leuchtend blau:
// - warmes Papierweiß, halb durchsichtig, im Licht des Raums (nachts gedämpft statt hell leuchtend); ein wenig
//   Eigenhelligkeit, damit es auch im Schatten eines Regalfachs zu sehen bleibt
// - box_edges: feine Bleistift-Kanten (warmes Graubraun) wie auf einer Skizze
// - der Rand (je nach Blickwinkel) etwas kräftiger, damit die Form klar ist
// - ein paar Millimeter zur Kamera hin gezeichnet: kein Flackern auf der Fläche darunter
// tint 0 = passt (valid_color), 1 = gesperrt (invalid_color, sanftes Korallrot).
render_mode blend_mix, depth_draw_always, cull_back, diffuse_lambert_wrap, specular_disabled, shadows_disabled, fog_disabled;

uniform vec3 valid_color : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 invalid_color : source_color = vec3(0.93, 0.42, 0.36);
uniform float tint = 0.0;
uniform float opacity = 0.62;
// Wie viel kräftiger der Rand ist (Deckkraft)
uniform float rim = 0.25;
// Eigenhelligkeit (0 = nur das Licht der Szene)
uniform float self_light = 0.22;
// Farbe der Bleistift-Kanten
uniform vec3 edge_color : source_color = vec3(0.45, 0.32, 0.24);
// Feine Kanten für quaderförmige Vorschauen (Bücher: Würfel der Größe 1)
uniform bool box_edges = false;
// So weit (in Metern) wird die Vorschau zur Kamera hin gezeichnet
uniform float lift = 0.003;

varying vec3 local_pos;
varying vec3 local_scale;

void vertex() {
	local_pos = VERTEX;
	local_scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	view.xyz += normalize(-view.xyz) * lift;
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	float t = clamp(tint, 0.0, 1.0);
	vec3 col = mix(valid_color, invalid_color, t);
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float alpha = opacity + (1.0 - facing) * rim;
	if (box_edges) {
		// Abstand zur nächsten Würfelkante in Metern (zwei Achsen nahe am Rand = Kante)
		vec3 d = (0.5 - abs(local_pos)) * local_scale;
		// Eine Kante liegt dort, wo zwei der drei Abstände klein sind (der mittlere zählt)
		float smallest = min(d.x, min(d.y, d.z));
		float middle = d.x + d.y + d.z - smallest - max(d.x, max(d.y, d.z));
		float near_edge = 1.0 - smoothstep(0.001, 0.0028, middle);
		col = mix(col, mix(edge_color, invalid_color * 0.55, t), near_edge * 0.85);
		alpha = mix(alpha, 0.95, near_edge);
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	EMISSION = col * self_light;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
