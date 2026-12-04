# 07 – Telefonzelle, Briefkasten, Uhr, Mülleimer: bessere Plätze
Status: done

Die Machart gefällt der Entwicklerin sehr, aber wo sie stehen, stören sie und sind etwas zu viel. Bessere Plätze suchen
(Vorschlag mit Draufsicht, sie entscheidet). Heute in `scenes/main.tscn` unter `Outside/StreetFurniture`.

## Comments

03.12.2026 (Claude): Vorschlag mit Draufsicht: `screenshots/zettel07-plaetze.png` (nicht in Git; neu machen mit
`tools/screenshots.sh --time=12 --tag=top --fov=22 --no_street_life "--cams=wide@-10,110,-7.5:-10,0,-8"`, Umrechnung
px = 800 + (x+10)·21,05, py = 450 + (z+8)·21,05, dann Markierungen mit ImageMagick). Rote Kreuze = heute, grüne Punkte = Vorschläge:
- **Telefonzelle:** T1 = ganz rechts gegenüber (x 16, z −13,3) · T2 = links auf der Bücherei-Seite vor dem Nachbarhaus des Pubs (x −14,5, z −7,05)
- **Briefkasten:** B1 = an der Ecke der kleinen Gasse gegenüber (x 6,1, z −13,15) · B2 = rechts auf der Bücherei-Seite neben der Laterne (x 16,8, z −7,05)
- **Straßenuhr:** U1 = gegenüber vor den Läden links (x −12, z −13,15) · U2 = links auf der Bücherei-Seite hinter der Laterne (x −21,5, z −7,05)
- **Mülleimer:** nur noch zwei – der links gegenüber an der Bank bleibt, der an der Bücherei rückt neben die Bank an der Hauswand (M,
  x 13,6, z −4,95), der ganz rechts (hinter der unsichtbaren Grenze) kommt weg.
- Empfehlung: T1, B2, U2 und M – dann ist vor der Bücherei und gegenüber ihrer Tür alles frei, die Dinge stehen an den Enden der
  Straße. Alles ist frei kombinierbar; sie kann auch „weg“ sagen.
- Danach: `scenes/main.tscn` (Outside/StreetFurniture) umsetzen, street_life_check (Ausweichen der Passanten) und Testbilder.

04.12.2026 (Entwicklerin): „Die Straßenitems kannst du so platzieren.“ → Empfehlung umgesetzt.

04.12.2026 (Claude): Erledigt in `scenes/main.tscn` (Outside/StreetFurniture): PhoneBox (16, −13,3), PillarBox (16,8, −7,05),
StreetClock (−21,5, −7,05, zur Straße gedreht), LitterBinLibrary (13,6, −4,95) neben der Bank an der Hauswand,
LitterBinOppositeEast entfernt.
