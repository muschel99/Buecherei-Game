shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled;
// Glühwürmchen (seit dem Feinschliff am Garten, scripts/world/fireflies.gd): ein weiches Lichtpünktchen, das immer zur Kamera
// schaut. Jedes schwirrt um seinen Platz (Lage aus dem MultiMesh) in eigenen, langsamen Bögen und glimmt im eigenen Takt auf
// und ab – alles hier gerechnet, das Script setzt nur visible_amount (0 = Tag … 1 = Nacht).

uniform vec4 glow_color : source_color = vec4(0.82, 1.0, 0.42, 1.0);
uniform float energy = 9.0;
uniform float size = 0.06;
// so weit (m) schwirrt jedes Glühwürmchen um seinen Platz
uniform float roam = 0.55;
uniform float visible_amount = 0.0;

varying float glow;

float h(float x) {
	return fract(sin(x) * 43758.5453);
}

void vertex() {
	float id = float(INSTANCE_ID) + MODEL_MATRIX[3].x * 3.1 + MODEL_MATRIX[3].z * 1.7;
	float h1 = h(id * 12.9898);
	float h2 = h(id * 78.233);
	float h3 = h(id * 39.425);
	float t = TIME;
	vec3 wander = vec3(sin(t * (0.19 + h1 * 0.22) + h2 * 6.28) + 0.45 * sin(t * (0.57 + h3 * 0.3) + h1 * 6.28),
		0.55 * sin(t * (0.27 + h2 * 0.2) + h3 * 6.28),
		cos(t * (0.16 + h3 * 0.2) + h1 * 6.28) + 0.45 * cos(t * (0.49 + h2 * 0.3) + h2 * 6.28)) * roam;
	vec3 center = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + wander;
	vec4 view_center = VIEW_MATRIX * vec4(center, 1.0);
	// aufglimmen: meist schwach, ab und zu hell (eigener Takt)
	float pulse = smoothstep(0.55, 1.0, sin(t * (0.7 + h1 * 0.9) + h3 * 6.28));
	glow = (0.12 + 0.88 * pulse) * visible_amount;
	VERTEX = view_center.xyz + vec3(VERTEX.xy * size * (0.75 + 0.5 * pulse), 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float core = 1.0 - smoothstep(0.0, 0.28, d);
	float halo = exp(-d * d * 4.0) * 0.45;
	ALBEDO = glow_color.rgb * energy * glow;
	ALPHA = clamp(core + halo, 0.0, 1.0);
}
