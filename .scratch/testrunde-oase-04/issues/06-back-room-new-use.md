# 06 – Hinterzimmer: neue Aufgabe
Status: done

Seit es das Holzhäuschen gibt, braucht man das Hinterzimmer nicht mehr zum Schlafen. Ideen der Entwicklerin: öffnen (zur
Bücherei), ein Lager, eine kleine Kaffeetheke (Etappe 9: Café), oder die Tür weg und kein Hinterzimmer mehr. Sie wünscht sich
gern eine kreative Lösung von Claude – Vorschläge kommen in den Kommentar, die Entscheidung trifft sie.

## Comments

03.12.2026 (Claude): Vorschläge – wichtig auch für den größeren Glasanbau (Zettel 02), denn das Hinterzimmer ragt in ihn hinein:
- **A – Teeküche mit Durchreiche:** Die Wand des Hinterzimmers zum Glasanbau bekommt eine Durchreiche (Fenster mit Brett).
  Drinnen eine kleine Teeküche (Herd, Kessel, Regal mit Tassen) – später das Café aus Etappe 9: Gäste holen sich Tee und
  setzen sich in den Glasanbau oder in den Garten. Verbindet Café, Glasanbau und Garten.
- **B – Lager:** Regale mit Bücherkisten; die Lieferungen landen dort, man sieht, wie der Vorrat wächst. Praktisch, aber wenig
  Zauber.
- **C – Herr Quasts Werkstatt (Empfehlung):** Wenn das Bett ins Holzhäuschen umzieht, findet man hinter dem Bett einen alten,
  verhängten Spiegel – den Spiegel aus dem Spielplan, aus dem kleine Wesen heimlich Bücher ausleihen. Das Hinterzimmer wird
  Herrn Quasts Buchwerkstatt (Werkbank, Buchpresse, Leim, alte Bücher zum Reparieren) und der Ort, an dem die Geschichte
  beginnt. Beantwortet zugleich ihren Wunsch nach Zauber und Story (Zettel 08). Lässt sich mit A verbinden (Durchreiche später).
- **D – weg:** Tür zumauern, Hinterzimmer entfällt; der Glasanbau bekommt eine gerade Rückwand über die ganze Breite.
03.12.2026 – Entscheidung der Entwicklerin: **Werkstatt mit Spiegel.** „Das müsste bedeuten, dass das schon vorher Werkstatt war
und die Geräte entweder drin stehen oder man sie dann im Glasanbau findet und umplatzieren kann, sodass es frei gestaltbar ist.“
- Das Hinterzimmer war schon immer Herrn Quasts Werkstatt: Die Werkstatt-Sachen (Werkbank, Buchpresse, Regal mit Leim und
  Werkzeug, alte Bücher …) sind normale Möbel – sie stehen beim Start dort (oder im Glasanbau) und lassen sich im
  Gestaltungsmodus frei umstellen, ins Lager legen oder woanders hinstellen.
- Das Bett gibt es nur noch im Holzhäuschen (Spielstände mit Bett im Hinterzimmer: Bett ins Lager oder stehen lassen – klären).
- Der alte Spiegel gehört zur Story (Zettel 08, „die kleinen Leser“).


03.12.2026 (Claude): Plan für die Werkstatt
1. Neue Möbel (Bau-Script `tools/blender/furniture_workshop.py`, stilneutral, normale Möbel – im Gestaltungsmodus frei
   umstellbar, ins Lager legen, auch im Shop zu haben):
   - **Werkbank** (Buche, dicke Platte mit Vorderzange, Ablagebrett unten mit alten Büchern; Platte ist Ablagefläche)
   - **Buchpresse** (gusseiserne Stockpresse mit Spindel und Handrad auf einem Holzbrett; auf Tisch oder Boden)
   - **Werkzeugbrett** für die Wand (Falzbein, Schere, Pinsel, Hammer, Garnrollen auf Haken und einem Bord)
   - **Regal mit Leim und Papier** (Leimtöpfe, Papierrollen, Garn, Kästchen)
   - **Alter Spiegel** (Standspiegel mit Tuch darüber – gehört zur Geschichte, Zettel 08): fest zur Bücherei gehörig wie das
     Tablet (nicht verkaufbar, geht nie verloren), aber frei umstellbar
2. Beim neuen Spiel stehen sie im Hinterzimmer (Szene `ground_floor_room.tscn`), das Bett dort fällt weg. Geschlafen wird nur
   noch im Holzhäuschen.
3. Ältere Spielstände: Ist das Hinterzimmer sonst leer, kommt das alte Bett ins Lager und die Werkstatt steht an ihren Plätzen;
   steht dort schon anderes, kommen die Werkstatt-Sachen ins Lager (mit Hinweis). Das alte Bett bleibt ein normales Möbel
   (umstellbar, nicht mehr im Shop).
4. Texte: Maklerin („Da hinten ist Herrn Quasts alte Werkstatt …“), Aufgabe „schlafen“ und Tipp → Holzhäuschen.

03.12.2026: Erledigt.
- Neue Möbel (`tools/blender/furniture_workshop.py`, `tools/build_furniture.sh --style=workshop`): Werkbank (Vorderzange,
  alte Bücher unten), Buchpresse (zwei Bücher darin), Werkzeugbrett (Wand: Hammer, Schere, Garnrollen, Bord mit Leimtopf,
  Pinseln, Papier), Werkstattregal (Papierrollen, Leimtöpfe, Kästchen; oben frei), Alter Spiegel (verhängt, fest zur
  Bücherei gehörig, nicht verkaufbar, aber umstellbar). Alle im Shop außer dem Spiegel.
- Neues Spiel: die Werkstatt steht im Hinterzimmer (Szene), dazu ein Bücherstapel auf der Werkbank; kein Bett mehr dort.
- Ältere Spielstände (einmal, Merker „workshop“ im Spielstand des Ladens): altes Bett ins Lager (jetzt „Altes Bett“, normales
  Möbel, nicht mehr im Shop); Zimmer sonst leer → Werkstatt an ihre Plätze, sonst ins Lager; Hinweis dazu.
- Texte: Maklerin erzählt von der Werkstatt, dem verhängten Spiegel und dem Holzhäuschen; Aufgabe und Tipp „schlafen“ → Holzhäuschen.
- Nebenbei behoben: Lampen in der Nähe der Hinterzimmer-Tür (und der Gartentür) kamen beim Laden ins Lager, weil ihr Licht
  als Größe zählte (`Conservatory.visual_bounds` zählt nur noch sichtbare Körper).

