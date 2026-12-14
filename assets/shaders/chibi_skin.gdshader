// Haut der Chibi-Figuren (seit Etappe 5c): eine Farbe je Figur (Instanz-Wert), dazu die
// eingebaute Verschattung (UV2.x: Achseln, Bauchnabel, Finger) und die aufgemalte Unterwäsche:
// UV2.y = Abstand zum Rand von Bandeau/Hose (glTF dreht v um: 1 - UV2.y), negativ = Stoff.
// Unter Rock und Hose trägt die Unterhose deren Farbe (lower_cloth_color, wie ein Hosenrock); oben und
// unten trennt die Höhe in der Ruhelage (UV = Gesichts-Abwicklung: 1 - UV.y = Höhe über dem Kinn
// in 0,48-m-Einheiten, Hosenbund aller Figuren unter -0,75, Bandeau über -0,62).
// Haut unter der Kleidung rückt beim Zeichnen nach hinten (chibi_layers.gdshaderinc), damit sie nirgends durch den Stoff sticht:
// der ganze Rumpf bis zum Hals, die Beine und unter langen Ärmeln die Arme bis hinter den Ellbogen – nicht Kopf und Hände.
// Auf dem Arm steigt 1 - UV2.y weiter: 0,988 hinter der Schulter bis 1,988 am Handgelenk (Ellbogen bei 1,34 bis 1,39).
// Wie viel, steht in cloth_color.a (alle 16 Instanz-Werte sind belegt): ganze Zahl = Rumpf in mm, Rest = Beine in mm / 100.
shader_type spatial;
render_mode skip_vertex_transform;

#include "res://assets/shaders/chibi_layers.gdshaderinc"

// Instanz-Werte mit festen Nummern – gleich wie in chibi_face.gdshader (beide Oberflächen
// des Körpers teilen sich die Werte über diese Nummern)
instance uniform vec4 base_color : source_color, instance_index(0) = vec4(0.95, 0.80, 0.68, 1.0);
instance uniform vec4 cloth_color : source_color, instance_index(1) = vec4(0.90, 0.89, 0.87, 1.0);
instance uniform vec4 lower_cloth_color : source_color, instance_index(14) = vec4(0.90, 0.89, 0.87, 1.0);
instance uniform vec4 upper_cloth_color : source_color, instance_index(15) = vec4(0.90, 0.89, 0.87, 1.0);
const float LOWER_SPLIT = -0.68;
// Bis hier hinauf reicht jedes Oberteil auch vorn am Ausschnitt (4 cm unter dem Halsansatz, bei allen Figuren gleich)
const float TOP_EDGE = -0.206;
// Ab diesem 1 - UV2.y ist es die Schulter (steigt mit dem Anteil der Armknochen; im Ausschnitt höchstens 0,32)
const float SHOULDER = 0.6;
uniform float ao_strength : hint_range(0.0, 1.0) = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.55;

varying float layer_push;

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = MODELVIEW_NORMAL_MATRIX * NORMAL;
	TANGENT = MODELVIEW_NORMAL_MATRIX * TANGENT;
	BINORMAL = MODELVIEW_NORMAL_MATRIX * BINORMAL;
	layer_push = 0.0;
	if (!IN_SHADOW_PASS) {
		float up = 1.0 - UV.y;          // Höhe über dem Kinn
		float d = 1.0 - UV2.y;
		float torso = floor(cloth_color.a) * 0.001;
		float legs = fract(cloth_color.a) * 0.1;
		float push = mix(torso, legs, 1.0 - smoothstep(LOWER_SPLIT - 0.06, LOWER_SPLIT + 0.06, up));
		push *= 1.0 - smoothstep(-0.035, 0.0, up);      // am Hals auslaufend, der Kopf bleibt
		// an der Schulter auslaufend, unter langen Ärmeln erst hinter dem Ellbogen (die kürzesten enden bei 1,6)
		bool sleeves = upper_cloth_color.a > 1.001;
		push *= 1.0 - smoothstep(sleeves ? 1.46 : 0.70, sleeves ? 1.57 : 0.97, d);
		layer_push = push;
		VERTEX = layer_shift(VERTEX, layer_push, PROJECTION_MATRIX);
	}
}

void fragment() {
	LIGHT_VERTEX = layer_shift(VERTEX, -layer_push, PROJECTION_MATRIX);
	float ao = mix(1.0, UV2.x, ao_strength);
	float d = 1.0 - UV2.y;
	// scharfe, geglättete Kante (Breite = ein Bildpunkt)
	float w = max(fwidth(d), 0.0002);
	float cloth = clamp(0.5 - d / w, 0.0, 1.0);
	// feiner Saum am Rand der Wäsche
	float hem = cloth * (1.0 - smoothstep(0.0, 0.0025, -d)) * 0.12;
	float height = 1.0 - UV.y;
	bool lower = height < LOWER_SPLIT;
	vec3 fabric = lower ? lower_cloth_color.rgb : cloth_color.rgb;
	// Lange Hose (lower_cloth_color.a = 0, seit Etappe 6j): alle Haut unter dem Bund hat die Farbe der Hose – wo sie in
	// der Hüftbeuge oder am Knie durch den Stoff drückt, sieht man es nicht mehr (vorher ein hautfarbener Strich)
	if (lower && lower_cloth_color.a < 0.5) {
		cloth = 1.0;
		hem = 0.0;
	}
	// Oberteil (upper_cloth_color.a nicht 1): Rumpf und Achseln haben seine Farbe – bei kräftigen Figuren drückte dort Haut durch
	// den Stoff. Die Deckkraft sagt, bis zu welchem d die Farbe auf den Arm hinaus reicht: kurze Ärmel kurz hinter die Schulter,
	// lange bis hinter den Ellbogen (ChibiCharacter.SLEEVE_SHORT, SLEEVE_LONG). Zum Hals hin nur bis zum Ausschnitt (TOP_EDGE), auf
	// Schulter und Arm rundum (ihre Oberseite liegt in der Ruhelage höher – dort blitzte bei kräftigen Figuren sonst Haut hervor).
	// Nie auf dem Kopf (height ab 0 = über dem Kinn): dort steigt d auch an – über den Ohren war ein Fleck in der Farbe des Pullovers.
	if (!lower && height < 0.0 && abs(upper_cloth_color.a - 1.0) > 0.001 && (height < TOP_EDGE || d > SHOULDER) && d < upper_cloth_color.a) {
		fabric = upper_cloth_color.rgb;
		cloth = 1.0;
		hem = 0.0;
	}
	ALBEDO = mix(base_color.rgb, fabric * (1.0 - hem), cloth) * ao;
	ROUGHNESS = mix(roughness, 0.85, cloth);
	SPECULAR = 0.3;
}
