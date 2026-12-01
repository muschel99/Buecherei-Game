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
