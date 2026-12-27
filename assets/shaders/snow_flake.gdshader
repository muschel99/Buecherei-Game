// Schneeflocken (seit dem Winter, Snowfall): weiche, runde Flocken, die immer zur Kamera zeigen. Jede trudelt sacht hin und her
// (Pendel in zwei Richtungen mit eigener Phase aus dem Zufallswinkel des Teilchens) und blendet zu Beginn und am Ende ihres Lebens
// weich ein und aus – so taucht nirgends eine Flocke plötzlich auf oder verschwindet. Ganz nah an der Kamera ausgeblendet (keine
// großen Flecken vor dem Auge). Ungeschattet, Helligkeit vom Tageslicht (brightness, setzt Snowfall).
// In Innenräumen (season_inside: Laden, Glasanbau, Holzhäuschen, Telefonzelle) keine Flocken – durchs Glasdach fielen sie sonst
// hindurch (Glas ist nicht im Höhenfeld der Landung, es schreibt keine Tiefe).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://assets/shaders/season.gdshaderinc"

uniform vec4 flake_color : source_color = vec4(0.97, 0.98, 1.0, 0.92);
uniform float brightness = 1.0;
// Trudeln: Weite (m) und Tempo
uniform float swirl = 0.35;
uniform float swirl_speed = 0.9;
// Näher als das (m) an der Kamera blenden die Flocken aus
uniform float near_fade = 0.45;

varying vec2 uv;
varying float fade;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	// Zufallswinkel des Teilchens (0 … 2π) und Anteil des Lebens (0 … 1), von den Teilchen mitgegeben
	float seed = INSTANCE_CUSTOM.x;
	float age = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	float t = TIME * swirl_speed * (0.7 + 0.6 * fract(seed * 7.13));
	center += vec3(sin(t + seed * 3.0), 0.0, cos(t * 0.83 + seed * 5.0)) * swirl * (0.5 + 0.5 * fract(seed * 3.71));
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 world = center + (right * VERTEX.x + up * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
	uv = UV;
	float dist = length(CAMERA_POSITION_WORLD - center);
	fade = smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.82, 1.0, age)) * smoothstep(near_fade * 0.5, near_fade, dist);
	if (season_inside(center)) {
		fade = 0.0;
	}
}

void fragment() {
	// weich und rund, in der Mitte dichter
	float r = length(uv - 0.5) * 2.0;
	float soft = 1.0 - smoothstep(0.3, 1.0, r);
	ALBEDO = flake_color.rgb * brightness;
	ALPHA = flake_color.a * soft * fade * COLOR.a;
}
