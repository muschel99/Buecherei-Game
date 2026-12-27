// Spritzer eines Regentropfens am Boden (seit dem Wetter, Rain): ein flacher Ring, der in seiner kurzen Lebenszeit wächst und
// verblasst. Liegt waagerecht (die Teilchen werden nicht gedreht). INSTANCE_CUSTOM.y = Anteil der Lebenszeit (0 … 1).
// Seit dem Winter: in Innenräumen (season_inside, z. B. auf dem Boden des Glasanbaus) keine Spritzer.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://assets/shaders/season.gdshaderinc"

uniform vec4 splash_color : source_color = vec4(0.85, 0.9, 0.97, 0.45);
uniform float brightness = 1.0;
varying float age;
varying float shown;

void vertex() {
	age = INSTANCE_CUSTOM.y;
	shown = season_inside(MODEL_MATRIX[3].xyz) ? 0.0 : 1.0;
	VERTEX.xz *= mix(0.3, 1.0, age);
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float ring = smoothstep(0.55, 0.8, r) * (1.0 - smoothstep(0.85, 1.0, r));
	ALBEDO = splash_color.rgb * brightness;
	ALPHA = splash_color.a * ring * (1.0 - age) * shown;
}
