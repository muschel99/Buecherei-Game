// Haare der Chibi-Figuren (seit Etappe 5c): eine Farbe je Frisur (Instanz-Wert), eingebaute
// Verschattung (UV2.x: dunkler am Ansatz und unter dem Pony) und ein weicher Glanz.
// Feste Farben (seit Schritt 2 von .scratch/outfits): Teile mit Eckenfarbe (Deckkraft unter 0,5, z. B. Haarbänder) behalten
// ihre eigene Farbe; ohne Eckenfarben nimmt die ganze Frisur base_color.
shader_type spatial;

instance uniform vec4 base_color : source_color = vec4(0.36, 0.24, 0.16, 1.0);
uniform float ao_strength : hint_range(0.0, 1.0) = 0.9;
// seit Schritt 4d (Strähnen-Frisuren) matter: seidig wie die geschnitzten Vorlagen statt nass glänzend
uniform float roughness : hint_range(0.0, 1.0) = 0.62;

void fragment() {
	float ao = mix(1.0, UV2.x, ao_strength);
	vec3 tint = COLOR.a < 0.5 ? COLOR.rgb : base_color.rgb;
	ALBEDO = tint * ao;
	ROUGHNESS = roughness;
	SPECULAR = 0.32;
}
