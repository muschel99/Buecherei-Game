# Feinschliff: Holzhäuschen, Bach, Rasen und Nacht im Garten

Status: ready-for-human

Wünsche der Entwicklerin vom 29.11.2026 (Etappe 8d):

> „Das Holzhäuschen im Garten hinter der Bibliothek schöner und natürlicher gestalten. Die Textur gefällt mir noch nicht – ich
> möchte mehr Holzmaserung sehen, auch da, wo Farbe ist. Die Balken auf der Tür sind komisch. Auch den Bach und das Gras
> natürlicher, gern mit kleinen Grashalmen ab und zu. Das Wasser soll richtig fließen, leicht blau, aber durchscheinend, sodass
> man einzelne Steine auf dem Grund sieht – vielleicht auch mal ein kleiner Fisch. Nachts einzelne Glühwürmchenschwärme. Der Mond
> etwas dunkler (scheint fast so hell wie die Sonne). Im Häuschen sieht man Teile der Mauer durch die Wände, die Vorhänge müssen
> weg, das Dach sieht von innen noch nicht schön aus. Im Boden hinter der Bücherei sieht man Schnitte.“

## Umgesetzt

### Holzhäuschen (`tools/blender/build_storybook_cottage.py`)
- Jedes Brett hat seine eigene Holzmaserung: Jahresringe wie bei echt gesägtem Holz (Bögen in der Mitte, fast gerade am Rand),
  feine Poren, ab und zu ein Ast. Neu im Bilderbuch-Shader: `board_grain` (Bau-Scripts: `make_material(…, board=…)`;
  `storybook_common.board_uv` legt jedem Brett Koordinaten an).
- Unter der Farbe: die Maserung drückt sich durch, in den Jahresringen schimmert das Holz durch, die Farbe ist längs der Faser
  abgerieben und blättert in Streifen ab (vorher große Flecken wie ein Tarnmuster).
- Neue Tür: Rahmentür mit Brettern und Fenster, Messingknauf, Wetterschenkel; innen blättert keine Farbe ab
  (`assets/models/world/garden_cottage_door.glb`, `scenes/objects/cottage_door.tscn`).
- Keine Vorhänge mehr.
- Innen: Wände mit senkrechten Brettern, unter dem Dach helle Bretter parallel zum First, Sparren (an den Gauben Wechsel und
  Wechselsparren), Firstpfette, Zangen; die Gauben-Nischen rundum verkleidet; das Gaubendach sticht nicht mehr durch.
- Die Gartenmauern enden schräg in der Wand des Häuschens (5 cm tief) – nichts mehr im Raum
  (`build_storybook_backyard.py`, `cut_at_cottage`).

### Garten (`tools/blender/build_storybook_backyard.py`)
- Der Rasen ist ein einziges Stück (vorher lagen Platten aneinander – das waren die Schnitte) mit eigenem Material „Rasen
  Garten“: Flecken, Büschel, feine Halme, Klee und Gänseblümchen (Shader grain 10).
- Etwa 150 kleine Grasbüschel ab und zu (nicht auf dem Weg, am Bach, an Bank, Brücke und Häuschen), sie wiegen sich im Wind.
- Bach: Mulde im Rasen mit Sand, Kieseln in drei Tönen und großen Steinen; Wasser durchsichtig und leicht blau, je tiefer desto
  blauer, fließt in Kurven den Bach hinab, Lichtkringel am Grund, etwas Schaum am flachen Rand (`stream_water.gdshader`).
  Werte: `GameConfig.backyard_water_level`, `backyard_stream_depth`.
- Fische: zwei kleine Fische schwimmen gemächlich, halten in der Strömung, verschwinden ab und zu im Tunnel
  (`scripts/world/stream_fish.gd`, Werte `GameConfig.stream_fish_*`).

### Nacht
- Glühwürmchen: fünf kleine Schwärme im Garten, die nachts sanft erscheinen und morgens verlöschen
  (`scripts/world/fireflies.gd`, `assets/shaders/firefly.gdshader`, Werte `GameConfig.fireflies_*`).
- Mondlicht halb so hell und etwas kühler, Mondscheibe und ihr Schein dunkler.

## Zum Testen
- Garten bei Tag: Rasen hinter der Bücherei (keine Schnitte mehr), Grasbüschel, Bach von nah (Kiesel am Grund, Wellen fließen).
- Am Bach warten: ab und zu schwimmt ein Fisch vorbei.
- Holzhäuschen von außen (Maserung, Tür), innen (Wände, Dach, Gauben, keine Mauer im Raum).
- Nachts (z. B. schlafen bis… oder Uhr vorstellen): Glühwürmchen im Garten, Mondlicht.
