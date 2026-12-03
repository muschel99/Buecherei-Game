# 04 – Garten gehört zur Bücherei (fertiger Zustand)
Status: done
Blocked by: 02

- Gestaltungsmodus auch im Garten (wie vor der Bücherei: `OutdoorArea`/`Room.outdoor`, weitere Bauflächen); Besucher und
  Katzen kommen hinein, Gäste setzen sich in den Garten und lesen.
- Trümmer, zerbrochener Torbogen und das Story-Projekt „Gasse aufräumen lassen“ kommen in Zettel 07.

## Comments

03.12.2026: Umgesetzt (Trümmer, Torbogen und Story bleiben in Zettel 07).
- Gestalten: Der Draußen-Raum (`OutdoorArea`) nimmt den großen Garten als weitere Fläche an (`GardenArea`, gebaut von
  `alley.gd`): Rasen hinter Pub und Bücherei; frei bleiben Kieswege, Weg zur Gartentür, Brücke, Bach mit Ufer, Trittsteine,
  Weg und Platz um die Rundbank, Vogeltränke, Beete; Glasanbau und Häuschen gestaltet man von drinnen. Der Gestaltungsmodus
  nennt den Grund (`Room.build_refusal`) und zeigt das Raster auch im Garten.
- Wegenetz im Garten (`GardenArea.find_path`, AStarGrid2D, 20 cm): Spaziergänger aus der Gasse und Katzen gehen zu freien
  Plätzen auf Gartenmöbeln und um die Möbel herum; Katzen meiden Gartenmöbel beim Streifen über die Wiese.
- Bücherei-Gäste: Wer lesen will, geht mit `GameConfig.visitor_garden_chance` (0,5) in den Garten – durch die Gartentür des
  Glasanbaus (`scripts/library/garden_door_link.gd`: öffnet und schließt sie, nicht solange die Spielfigur im Schwenkbereich
  steht; hat die Spielfigur sie geöffnet, bleibt sie offen), sitzt auf einer Bank oder einem Stuhl (an einem Gartentisch mit
  dem Buch auf der Platte), liest und geht dann zurück zur Theke.
- Prüfen: `street_life_check` mit `--garden_decor` (Möbel aus `scripts/tools/garden_staging.gd`), `--garden_read` (alle Gäste
  lesen im Garten), neue Stellen `garden` und `garden_door`; Testbilder `tools/screenshots.sh --garden`.
