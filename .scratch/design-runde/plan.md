# 22 größere Verbesserungen – Design-Runde (Auftrag der Entwicklerin vom 10.12.2026)

Status: erledigt bis auf die Prüfung durch die Entwicklerin (11.12.2026)

„Ich möchte, dass du nochmal 20 größere Verbesserungen machst, gerne mehr zum Design des Spieles.“ Dazu zwei eigene Wünsche:
der Aquarell-Filter gefällt ihr nicht mehr (schönere Variante, muss nicht gezeichnet aussehen, muss zur Ästhetik passen) und
das Licht beim Platzieren von Möbeln gefällt ihr nicht. Zusammen 22.

Reihenfolge: zuerst ihre Wünsche, dann Licht und Himmel, Straße, Innenraum, Figuren und Tiere, Oberflächen, Garten.
Nach jedem Punkt: prüfen (headless, Testbilder, street_life_check, bei Shadern auch 4.6.2), Commit, Push.

## Ihre Wünsche
1. [x] Neuer Bildstil statt Aquarell: „Weich“ – sanftes Leuchten um helle Stellen, leichte Unschärfe in der Ferne
   (Miniaturwelt), warme dunklere Ecken, feine Körnung wie Fotopapier; Auswahl in den Einstellungen (Weich / Klar / Aquarell),
   F4 wechselt zum Vergleichen
2. [x] Licht beim Platzieren: Die Vorschau zeigt das echte Möbel in seinen Farben, im Licht des Raums und mit Schatten; ein
   feiner warmer Rand atmet langsam; passt es nicht, wird sie sanft korallrot; Bücher als Bleistift-Skizze statt blau; die
   Hervorhebung beim Anschauen im Gestaltungsmodus wird zarter

## Licht und Himmel
3. [x] Bauschige Haufenwolken mit hellem Sonnenrand (abends golden und rosa angestrahlt)
4. [x] Regenbogen nach manchen Schauern, wenn die Sonne wieder herauskommt (Leute sprechen ihn an; F12 zeigt ihn)
5. [x] Spiegelungen: Pfützen spiegeln Häuser und Laternen (ab mittlerer Grafikstufe), Fensterscheiben den Himmel
6. [x] Laternen gehen abends nacheinander an (wie ein Laternenanzünder, kurzes Flackern); Fenster gehen einzeln an

## Straße und Häuser
7. [x] Kopfsteinpflaster wie von Hand verlegt: jeder Stein liegt etwas schief, Moos in den Fugen
8. [x] Gehwege mit Leben: gesprungene Platten, Gras und Blümchen in den Fugen
9. [x] Dächer mit Moos, Flechten und unterschiedlich getönten Ziegeln
10. [x] Wäscheleinen mit Wäsche über den Gassen (bewegt sich im Wind)
11. [x] Kleine Details an den Haustüren: Fußmatten, Hausnummern, Milchflaschen, Blumentöpfe

## Innenraum und Bücher
12. [x] Neue Tapeten (Blümchen, Damast, Ranken) und Böden (Fischgrät, Terrazzo)
13. [x] Schönere Bücherrücken: Goldprägung, Muster, Bänder, abgegriffene Kanten

## Himmel und Leben
14. [x] Milchstraße und funkelnder Nachthimmel
15. [x] Vogelschwärme ziehen über den Himmel (im Herbst Zugvögel in V-Form)
16. [x] Kreidebilder auf dem Gehweg (Himmel und Hölle, Blumen, Sonne) – Regen wäscht sie langsam weg

## Figuren
17. [x] Strickjacke als neue Schicht (Schritt 4e der Kleidung)
18. [x] Passanten tragen die neuen Kleider, Frisuren und Muster in stimmigen Farbkombinationen (Schritt 4f)

## Oberflächen
19. [x] Gestaltungsmodus-Leiste im Bilderbuch-Stil (Papier und Holz, schönere Karten)
20. [x] Uhr, Geld und Wetter auf einem hübschen Schildchen; Meldungen als kleine Zettel

## Garten und Zauber
21. [x] Lichterketten für drinnen und draußen (leuchten abends warm)
22. [x] Der Bach im Garten glitzert, mit Seerosen und Libellen

Geändert beim Bauen (es gab schon): Wandvertäfelung, Vorhänge, Laternen für draußen, Kaminöfen, viele Pflanzen und Bäume, den
Bach mit Fischen – dafür neu: Wäscheleinen, Milchstraße, Vogelschwärme, Kreidebilder; Hunde wären zu groß für diese Runde.

## Ergebnis (11.12.2026)
Alle 22 gebaut, geprüft (headless, Testbilder, street_life_check, Godot 4.6.2) und in Gruppen committet. Überblick in
docs/ROADMAP.md („Design-Runde: 22 Verbesserungen“). Anders als geplant:
- 11: Blumentöpfe an den Türen gab es schon (Pflanzplätze der Häuser) – neu sind Hausnummern, Fußmatten und Milchflaschen.
- 13: Bänder als erhabene Bünde auf alten gebundenen Rücken, dazu Goldlinien, Ornament und Titelschild.
- 22: Libellen im Sommer bis zu drei, im Herbst eine (die Jahreszeit steht meist auf Herbst); Seerosen blühen im Herbst nur
  noch einzeln.
- Beim Prüfen gesehen, schon vorher da: Mit `--seed=2` drängeln sich ganz selten zwei Gäste an der Büchereitür (überlappen).

## Grenzen
- Dateien der Entwicklerin nie überschreiben (Schilder, bearbeitete .blend/.glb, „Game design“).
- Neue Modelle nach „Würde es in echt funktionieren?“ prüfen; Offene Kanten: keine.
- Alles Einstellbare in GameConfig, Spieler-Einstellungen in Settings.DEFINITIONS.
