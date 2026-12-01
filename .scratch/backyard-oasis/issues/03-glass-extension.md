# 03 – Glasanbau (fertiger Zustand)
Status: ready-for-human
Blocked by: 02

- Hinter der Bücherei ein Glasanbau (Wintergarten) mit Türen in den Garten; Tür hinten im Laden.
- Der Glasanbau gehört zum Laden: im Gestaltungsmodus einrichten, Gäste sitzen und lesen dort (wie das Hinterzimmer:
  `scripts/rooms/back_room.gd`, weitere Baufläche im Raum).
- Der kaputte Zustand und das Story-Projekt (reparieren lassen) kommen in Zettel 07.

## Comments

01.12.2026: Die Entwicklerin: „einfach weiter machen“ – Aussehen selbst gewählt (sie kann es jederzeit ändern lassen): klassischer
Wintergarten mit **weiß gestrichenem Holz**, unten eine Brüstung aus demselben **Backstein** wie die Bücherei mit Sandstein-
Abdeckung, **Glasdach** mit dem First parallel zur Hauswand (bleibt unter den Fenstern im Obergeschoss), Glasgiebel rechts und
links mit verzierten Ortgangbrettern und gedrechselten Spitzen, grüner Zierkamm auf dem First, Zierblende mit kleinen Bögen,
Dachrinne mit Fallrohren; innen **Terrakotta-Fliesen** auf Höhe des Ladens.
Erledigt:
- Modell `tools/blender/build_storybook_conservatory.py` → `assets/models/world/conservatory.glb` (5,7 × 3,65 m,
  `GameConfig.conservatory_size`) und ein Glasflügel `conservatory_door.glb` (das Spiel nimmt ihn viermal).
- Im Spiel `scripts/rooms/conservatory.gd` (Kind des Ladens, `Room.with_conservatory`): breiter Durchgang in der Ladenrückwand
  (Futter, Zierleisten, Schwelle; die Glasflügel stehen offen und liegen im Wintergarten an der Wand), Doppeltür in den Garten
  (`conservatory_doors.gd`, E öffnet beide Flügel, sie schwingen nach innen), drei Stufen auf den Rasen, Kollision.
- Gehört zum Laden: im Gestaltungsmodus einrichten (weitere Fläche), an der Rückwand der Bücherei im Wintergarten aufhängen;
  Besucher gehen hinein, stöbern an Regalen und lesen dort (`LibraryVisits`: Raster der Wege über Laden + Glasanbau).
- Licht: der Bau bekommt das Himmelslicht wie draußen, Möbel darin ein weiches Tageslicht von oben; Glas wirft keinen Schatten,
  im Herbst landen Blätter auf dem Glasdach; Zimmerpflanzen darin färben sich nicht.
- Garten: schmaler Kiesweg von den Stufen zum Kiesweg aus der Gasse, keine Grasbüschel unter dem Anbau, die große Wiese für
  Vögel und Katzen beginnt hinter den Stufen.
Der kaputte Zustand und das Story-Projekt (reparieren lassen) kommen mit Zettel 07.

01.12.2026 (Umbau nach ihrem Test): Die Entwicklerin wünscht sich den Glasanbau **ebenerdig mit den Stufen innen**, einen
**breiteren Durchgang**, ihn **größer und etwa 1 m nach rechts** gerückt, so dass die **Ecke des Hinterzimmers darin steht**, nicht
so kastig (**zwei abgeschrägte Ecken** wie an der Ladentür), schnörkelig und verträumt, später anpassbar (Farbe der Streben,
Treppe). Ihre Wahl in der Rückfrage: breiter Bogen (ca. 2,4 m), Tür auf der schrägen Ecke zur Gasse, Dach schräg an 3 Seiten,
Streben erst einmal ganz weiß.
Erledigt:
- Neuer Grundriss (`GameConfig.conservatory_x/_depth/_chamfer`, x −1,85 … 4,5, 4,1 m tief, Schrägen 1,2 m): rechts um die
  Ecke des Hinterzimmers herum (seine Ziegelwand und der Sockel stehen im Anbau), vorn zwei abgeschrägte Ecken.
- Walmdach aus Glas, alle Flächen 20° (über den Schrägen eigene Flächen), kurzer First zur Hauswand mit Zierkamm und
  gedrechselter Spitze, Knäufe, wo sich drei Flächen treffen; bleibt unter dem Gesims der Bücherei und rechts unter dem Zinkdach
  des Hinterzimmers (Bau-Script prüft das); gedrechselte Ecksäulen, Stirnbrett mit Bögen und Zapfen an den Ecken.
- Boden auf Höhe des Gartens (0,45 m unter dem Laden); vom Durchgang halbrunde Sandsteinstufen (Podest, zwei Stufen; eigenes
  Material „Stufen Wintergarten“ für später). Durchgang als flacher Bogen (`conservatory_passage_x/_width`), gebogene Leisten,
  Fassaden-Haut im Bogen ausgeschnitten (Shader `library_cut2_arch`).
- Doppeltür auf der linken Schräge (zur Gasse), davor ein halbrunder Stein und ein kurzer Kiesweg zum Weg aus der Gasse.
- Tieferer Boden im Spiel: `Room.floor_offset` (Gestaltungsmodus: Raster auf dem Boden des Anbaus, Möbel stehen auf dem Boden,
  den der Strahl trifft; Besucher gehen die Stufen hinunter, sitzen und greifen richtig – `Passerby.floor_offset`,
  `LibraryVisits`); Fläche zum Einrichten ohne die Schrägen und das Hinterzimmer (`Conservatory.has_build_point`).
- Alte Spielstände: Was noch im alten Anbau stand (Ladenhöhe, anderer Grundriss), kommt mit Hinweis ins Lager.
Nächster Schritt dazu: Zettel 03b (Anpassen in der App „Fassade“).
