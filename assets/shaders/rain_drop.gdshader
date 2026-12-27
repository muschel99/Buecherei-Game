// Regentropfen (seit dem Wetter, Weather/Rain): ein schmaler, weicher Strich in Fallrichtung. Die Teilchen richten ihre Y-Achse
// nach der Geschwindigkeit aus (align_y); hier dreht sich der Strich um diese Achse zur Kamera (immer von vorn zu sehen, nie als
// Linie von der Seite). Ungeschattet, Helligkeit vom Tageslicht (brightness, setzt Rain).
// Seit dem Winter: in Innenräumen (season_inside: Laden, Glasanbau, Holzhäuschen, Telefonzelle) keine Tropfen – durchs Glasdach des
// Anbaus fielen sie sonst hindurch (Glas ist nicht im Höhenfeld der Landung, es schreibt keine Tiefe).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://assets/shaders/season.gdshaderinc"

uniform vec4 drop_color : source_color = vec4(0.84, 0.88, 0.95, 0.42);
uniform float drop_width = 0.015;
uniform float drop_length = 0.36;
uniform float brightness = 1.0;
varying vec2 uv;
varying float shown;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	shown = season_inside(center) ? 0.0 : 1.0;
	vec3 up = normalize(MODEL_MATRIX[1].xyz);
	vec3 to_cam = normalize(CAMERA_POSITION_WORLD - center);
	vec3 side = cross(up, to_cam);
	side = length(side) > 0.001 ? normalize(side) : vec3(1.0, 0.0, 0.0);
	vec3 world = center + side * VERTEX.x * drop_width + up * VERTEX.y * drop_length;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	uv = UV;
}

void fragment() {
	// weich: quer zur Mitte hin, längs zu beiden Enden ausgeblendet (oben länger – wie ein Schweif)
	float across = 1.0 - abs(uv.x * 2.0 - 1.0);
	float along = smoothstep(0.0, 0.55, 1.0 - uv.y) * smoothstep(0.0, 0.15, uv.y);
	ALBEDO = drop_color.rgb * brightness;
	ALPHA = drop_color.a * across * along * COLOR.a * shown;
}
