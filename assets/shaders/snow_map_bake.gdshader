// Schnee-Höhenkarte aufnehmen (SnowMap, seit dem Winter 22.12.2026): ein Viereck über das ganze Bild einer Kamera, die senkrecht
// von oben schaut (orthogonal). Es liest die Tiefe aller festen Teile und schreibt je Bildpunkt
//   r = Höhe der obersten Fläche,
//   g = die niedrigste „oberste Höhe“ im Umkreis von near_px Bildpunkten (kurze Reichweite),
//   b = dasselbe im Umkreis von far_px Bildpunkten (weite Reichweite):
// so weit weht Schnee noch unter eine Kante (Traufe, Markise) – Fensterbänke unter dem Dach bekommen so auch welchen
// (snow.gdshaderinc snow_open). Höhen als 0–1 über heights (y bei 0, Spanne in m). Nur für die Kamera der Karte: jede andere
// Kamera (mit Perspektive) zeichnet hier nichts.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec2 heights = vec2(-6.0, 34.0);
uniform float near_px = 4.0;
uniform float far_px = 12.0;
uniform int near_samples = 16;
uniform int far_samples = 40;

void vertex() {
	// ganzes Bild, unabhängig von der Lage des Vierecks
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

// Höhe in der Welt zu einer Tiefe (Tiefe der Grafikkarte) an der Bildstelle uv
float height_of(vec2 uv, float depth, mat4 inv_proj, mat4 inv_view) {
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, depth, 1.0);
	v.xyz /= v.w;
	return (inv_view * vec4(v.xyz, 1.0)).y;
}

void fragment() {
	if (PROJECTION_MATRIX[3][3] < 0.5) {
		discard;
	}
	vec2 texel = 1.0 / VIEWPORT_SIZE;
	// Die Kamera schaut genau senkrecht und orthogonal: die Höhe hängt gleichmäßig von der Tiefe ab
	float h0 = height_of(SCREEN_UV, 0.0, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	float h1 = height_of(SCREEN_UV, 1.0, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	float top = mix(h0, h1, texture(depth_tex, SCREEN_UV).r);
	// Prüfstellen auf einer Spirale (gleichmäßig über die Kreisfläche verteilt)
	const float GOLDEN = 2.39996323;
	float low_near = top;
	for (int i = 0; i < near_samples; i++) {
		float r = near_px * sqrt((float(i) + 0.5) / float(near_samples));
		float a = float(i) * GOLDEN;
		low_near = min(low_near, mix(h0, h1, texture(depth_tex, SCREEN_UV + vec2(cos(a), sin(a)) * r * texel).r));
	}
	float low_far = low_near;
	for (int i = 0; i < far_samples; i++) {
		float r = far_px * sqrt((float(i) + 0.5) / float(far_samples));
		float a = float(i) * GOLDEN + 1.3;
		low_far = min(low_far, mix(h0, h1, texture(depth_tex, SCREEN_UV + vec2(cos(a), sin(a)) * r * texel).r));
	}
	ALBEDO = clamp((vec3(top, low_near, low_far) - heights.x) / heights.y, 0.0, 1.0);
}
