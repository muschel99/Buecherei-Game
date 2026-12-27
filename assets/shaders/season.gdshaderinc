// Jahreszeiten für die Bilderbuch-Shader (Autoload Season): gemeinsame Werte für storybook.gdshaderinc, storybook_ground und den
// Schnee (snow.gdshaderinc). Kann mehrfach eingebunden werden (Schutz unten).
#ifndef SEASON_INC
#define SEASON_INC

// Herbst (seit der großen Überarbeitung): season_autumn 0 = kein Herbst … 1 = Herbst. Winter (seit dem 22.12.2026):
// season_winter 0 … 1 = Winter.
global uniform float season_autumn;
global uniform float season_winter;
// Höhe des Bodens draußen (Laub färbt sich oben in den Bäumen kräftiger als unten in den Beeten)
global uniform float season_ground_y;
// Innenräume, in denen nie Herbst oder Winter ist (Zimmerpflanzen, Möbel drinnen): der Laden (Room) und der Glasanbau
// (Conservatory) als Kasten von min bis max (min = max = kein Kasten) …
global uniform vec3 season_inside_min;
global uniform vec3 season_inside_max;
global uniform vec3 season_inside2_min;
global uniform vec3 season_inside2_max;
// … ohne ihre schrägen Ecken (seit Schritt 2 des Winters; vorher zählten der Treppenabsatz vor der Ladentür und zwei Rasenecken am
// Glasanbau als drinnen): je Schnitt die Richtung nach außen (x, z) und der Abstand der Außenkante (drinnen: dot(xz, Richtung) <=
// Abstand); (0, 0, 1) = kein Schnitt. Laden: die Ecke mit der Tür (Room), Glasanbau: die beiden Ecken zum Garten (Conservatory).
global uniform vec3 season_inside_cut;
global uniform vec3 season_inside2_cut_a;
global uniform vec3 season_inside2_cut_b;
// … und seit dem Winter das Holzhäuschen im Garten (steht schräg): Welt → Kasten (innen -1 … 1 in jeder Richtung), setzt alley.gd;
// dazu ein kleiner geschlossener Unterstand draußen (die Telefonzelle, Gruppe „snow_shelter“), setzt SnowMap
global uniform mat4 season_inside3;
global uniform mat4 season_inside4;

bool season_in_box(vec3 wpos, vec3 a, vec3 b) {
	return b.x > a.x && all(greaterThan(wpos, a)) && all(lessThan(wpos, b));
}

// Diesseits eines Schnitts (drinnen)?
bool season_within(vec3 wpos, vec3 cut) {
	return dot(wpos.xz, cut.xy) <= cut.z;
}

// Liegt die Stelle in einem Innenraum (dort gibt es keine Jahreszeit)?
bool season_inside(vec3 wpos) {
	vec3 q = (season_inside3 * vec4(wpos, 1.0)).xyz;
	vec3 q4 = (season_inside4 * vec4(wpos, 1.0)).xyz;
	return (season_in_box(wpos, season_inside_min, season_inside_max) && season_within(wpos, season_inside_cut))
		|| (season_in_box(wpos, season_inside2_min, season_inside2_max) && season_within(wpos, season_inside2_cut_a)
			&& season_within(wpos, season_inside2_cut_b))
		|| all(lessThan(abs(q), vec3(1.0))) || all(lessThan(abs(q4), vec3(1.0)));
}

#endif
