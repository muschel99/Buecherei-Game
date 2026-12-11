#[compute]
#version 450

// Bildstil „Weich“ (Design-Runde, Wunsch der Entwicklerin: statt Aquarell etwas Schöneres, das nicht gezeichnet
// aussehen muss): legt sich wie bei einem warmen, alten Foto über das fertige 3D-Bild – vor Belichtung und Leuchten.
// Gestartet von scripts/rendering/soft_look_effect.gd, alle Werte aus GameConfig (Abschnitt „Bildstil Weich“).
// Das sanfte Leuchten um helle Stellen und die leichte Unschärfe in der Ferne macht Godot selbst (ImageStyle).
//   1. Tiefen leicht angehoben und warm getönt (nie ganz schwarz, wie Farbe auf Papier)
//   2. sanfte Sättigung und Wärme
//   3. warme, etwas dunklere Ecken (lenkt den Blick in die Mitte, wie ein Guckkasten)
//   4. feine Körnung wie Fotopapier (in den Mitteltönen am stärksten, wechselt jedes Bild)

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(rgba16f, set = 0, binding = 0) uniform restrict image2D color_image;

layout(push_constant, std430) uniform Params {
	vec2 raster_size;
	float vignette;        // Stärke der dunkleren Ecken (0 = keine)
	float vignette_start;  // ab hier beginnen sie (0 = Bildmitte, 1 = Ecke)
	vec4 vignette_color;   // rgb: Farbton der Ecken (linear, warm), a: Körnung
	vec4 lift_color;       // rgb: Farbton der angehobenen Tiefen (linear), a: wie stark
	float time;            // wechselt die Körnung jedes Bild
	float saturation;      // 1 = unverändert
	float warmth;          // 0 = neutral, 1 = deutlich warm
	float reserved;
} params;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void main() {
	ivec2 pixel = ivec2(gl_GlobalInvocationID.xy);
	vec2 size = params.raster_size;
	if (pixel.x >= int(size.x) || pixel.y >= int(size.y)) {
		return;
	}
	vec4 color = imageLoad(color_image, pixel);
	vec3 c = max(color.rgb, vec3(0.0));
	vec2 uv = (vec2(pixel) + 0.5) / size;

	// 1. Tiefen leicht anheben (warm) – nur in dunklen Stellen, helle bleiben unberührt
	float luma = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c += params.lift_color.rgb * params.lift_color.a * (1.0 - smoothstep(0.0, 0.3, luma));

	// 2. Sättigung und Wärme
	luma = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = max(mix(vec3(luma), c, params.saturation), vec3(0.0));
	c *= mix(vec3(1.0), vec3(1.05, 1.0, 0.92), params.warmth);

	// 3. Ecken: runder Verlauf (Bildformat berücksichtigt), warm statt grau
	float aspect = size.x / max(size.y, 1.0);
	vec2 d = (uv - 0.5) * vec2(aspect, 1.0);
	float r = length(d) / length(vec2(0.5 * aspect, 0.5));
	float v = smoothstep(params.vignette_start, 1.15, r) * params.vignette;
	c = mix(c, c * params.vignette_color.rgb, v);

	// 4. Körnung: zwei Zufallswerte gemittelt (weicher als einer), in hellen und dunklen Stellen schwächer
	float t = fract(params.time * 0.37) * 731.0;
	float n = (hash12(vec2(pixel) + t) + hash12(vec2(pixel) * 1.37 + t * 1.91)) * 0.5 - 0.5;
	luma = dot(c, vec3(0.2126, 0.7152, 0.0722));
	float mid = 1.0 - abs(clamp(luma * 1.6, 0.0, 2.0) - 1.0) * 0.7;
	c *= 1.0 + n * params.vignette_color.a * mid * 2.0;

	imageStore(color_image, pixel, vec4(c, color.a));
}
