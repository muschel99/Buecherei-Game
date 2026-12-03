# 04b – Torbogen mit Gartentor in der Gasse (fertiger Zustand)
Status: done
Blocked by: 02

Wunsch der Entwicklerin (03.12.2026): In der Gasse zwischen Bücherei und Pub ein schöner gemauerter Torbogen mit einem
Gartentor darunter – der Eingang in den Garten. (Bisher geht die Gasse offen in den Garten über.)

- Gemauerter Bogen über der Gasse (passend zu den Häusern: Backstein/Sandstein, Schlussstein, vielleicht Efeu oder Kletterrosen),
  darunter ein Gartentor (zwei Flügel oder ein Flügel, Eisen oder Holz), das sich öffnet. Spaziergänger, Gäste und Katzen gehen
  hindurch; das Tor darf niemandem den Weg versperren (Würde es in echt funktionieren?).
- Der zerstörte Zustand (eingestürzte Mauer, Steinhaufen, man sieht den Garten nicht) kommt in Zettel 07.

## Comments

**Erledigt (03.12.2026):** Torbogen mit Gartentor zwischen Bücherei und Pub (`scripts/world/alley_gate.gd`, Klasse `AlleyGate`,
gebaut von `Alley`; Modell `assets/models/world/alley_gate.glb` aus `tools/blender/build_storybook_alley_gate.py`).

- **Bogen:** zwei Pfeiler aus Backstein wie die Seitenwand des Pubs, Rundbogen aus Sandstein-Keilsteinen mit vorstehendem
  Schlussstein, Kämpfersteine, Sockel und eine Abdeckung aus Sandsteinplatten. Lichte Breite 1,96 m, Scheitel 2,05 + 0,98 m.
- **Wo:** Der linke Pfeiler lehnt an der Pub-Wand (dort hat der Efeu des Pubs eine Lücke, `ARCH_HOLE` in
  `build_storybook_pub.py`). Der rechte Pfeiler steht frei, 13 cm hinter der Ecke der Bücherei (`GameConfig.alley_gate_setback`):
  An der Ecke stehen Sockel, Gesimsband und Schildbalken der Fassade vor, und Laterne und Topf hängen dort – an die Wand der
  Bücherei angebaut, hätten sie im Stein gesteckt. Der Spalt ist nur für Katzen.
- **Tor:** zwei Flügel aus grün gestrichenem Schmiedeeisen (Stäbe mit Ringen, oben ein Bogen), sie hängen an Kloben am Pfeiler und
  gehen in den Garten auf. Darüber ein festes Oberlicht-Gitter (Sonne mit Strahlen). Oben auf der Mauer wächst Efeu vom Pub her
  herüber und hängt in Ranken über die Kante.
- **Bedienung:** E öffnet und schließt. Zum Start steht das Tor offen. Ist es zu, geht es für Spaziergänger, Katzen und Gäste
  von allein auf, die davor oder dahinter gehen (`GameConfig.alley_gate_reach`; wer in der Nähe sitzt, zählt nicht), und nach
  ihnen wieder zu (`alley_gate_hold_time`) – aber nie, solange jemand im Weg der Flügel oder gleich davor steht oder die Spielfigur dort, wo die
  Flügel schwingen. Geht gerade jemand hindurch, wartet auch das Zumachen mit E, bis alle durch sind. Gespeichert wird nichts
  (draußen).
- **Prüfen:** `street_life_check … --only=alley_gate,alley_gate_swing,garden --garden_decor --cats --gate_closed --garden_walk`
  (`--garden_walk`: alle Spaziergänger und Katzen gehen in den Garten; meldet, wie oft das Tor von allein aufging; `--gate_log`
  schreibt jedes Auf und Zu mit), Testbilder `screenshots.sh … --gate_closed`. Das Tor rechnet im Takt des Straßenlebens
  (`StreetLife.step`), damit es auch beim Vorspulen im Prüfwerkzeug rechtzeitig aufgeht.
- **Würde es in echt funktionieren?** Die Flügel schwingen frei (offen stehen sie quer im Garten, dort steht nichts), nichts
  schwebt (`geo_check`: keine schwebenden Teile; die Blattstiele reichen bis in die Kerbe der Herzblätter), nichts steckt im
  Stein; das Flimmern, das bleibt, sind sich überlappende Efeublätter (wie am Pub).
