// Kleidung in mehreren Lagen (seit der Testrunde „Story“, „Kleidungen Überschneidungen“): Innere Lagen (Haut unter dem Stoff,
// Bluse unter der Jacke, Hose unter dem Pullover, Stiefelschaft in der Hose) rücken beim Zeichnen ein paar Millimeter vom
// Betrachter weg – auf dem Sehstrahl, am Bild verschiebt sich also nichts. Stechen zwei Lagen in einer Haltung ein wenig
// ineinander, gewinnt so immer die äußere. Schatten und Licht rechnen mit der wahren Lage (LIGHT_VERTEX, kein Versatz im
// Schatten-Durchgang). Wie viel je Stück: ChibiCharacter._apply_layers (GameConfig.chibi_layer_gap).

// Ecke in Blick-Koordinaten um push Meter vom Betrachter weg (negativ = zu ihm hin)
vec3 layer_shift(vec3 view_pos, float push, mat4 projection) {
	// gerade Projektion (ohne Fluchtpunkt): alle Sehstrahlen laufen gleich
	vec3 ray = projection[3][3] > 0.5 ? vec3(0.0, 0.0, -1.0) : normalize(view_pos);
	return view_pos + ray * push;
}
