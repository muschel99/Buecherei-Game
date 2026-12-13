# Frisuren ohne Durchblick und Haar-Physik (Auftrag der Entwicklerin vom 11.12.2026)

Status: fertig (12.12.2026)

„Schau dir nochmal die Frisuren an. Ich habe das Gefühl, man schaut durch die einzelnen Strähnen durch und sieht daher nur
Kanten, die sich überschneiden. Bitte verbessere die Frisuren und auch die Physik der Haare/Strähnen.“

## Ursache
Die Frisuren bestanden aus vielen einzelnen Strähnen-Röhren, die sich gegenseitig durchdrangen. Man sah die Schnittkanten
der Röhren – wie durchsichtig. Die Haare hingen außerdem starr am Kopf (nur Kopf/Brust als Knochen).

## Plan
1. [x] Strähnen zu einer geschlossenen Haar-Oberfläche verschmelzen (`tools/blender/chibi_hair_merge.py`): Voxel-Vereinigung,
   was im Kopf steckt weg, glätten, feine Rillen in Strähnen-Richtung, Licht und Farbe neu (Rillen dunkler, Spitzen heller)
2. [x] Wellen benachbarter Strähnen fast gleich (sonst Perlenschnur-Optik beim langen Wellenhaar)
3. [x] Feder-Knochen beim Bauen (`tools/blender/chibi_hair_rig.py`): Ketten für lange Haare, Zöpfe, Pferdeschwänze, dazu
   Kugeln/Kapseln für Rumpf, Schultern, Oberarme, Hals und Kopf (Maße je Figur)
4. [x] Eigene Haar-Physik in Godot (`scripts/characters/chibi_hair_physics.gd`), weil Godots SpringBoneSimulator3D die Spitzen
   schon im Stehen umknicken ließ: träge Punkte, Federn zurück in die Frisur, Biege-Steifigkeit, gleich lange Glieder,
   Dämpfung gegenüber dem Kopf, Fahrtwind, Wind draußen, Schwerkraft nur bei geneigtem Kopf; Werte in GameConfig
5. [x] Alle Frisuren neu bauen, an allen Figuren prüfen (Bilder, Prüf-Szene `hair_probe`), Leistung (street_life_check)
6. [x] Godot 4.6.2, Commit, Doku (Roadmap + Notion, Arbeitsregeln, Asset-Anleitung)

## Beim Prüfen gefunden und behoben
- Männer-Dutt: Seit die Haube ein geschlossener Körper ist, lag ihr Boden tief im Kopf – `cap_edge` hielt ihn für den
  Haaransatz, die Strähnen begannen unter dem Kinn und an den Seiten fehlte Haar. Jetzt zählt nur, was nicht tief im Kopf liegt.
- Lange Haare und Zöpfe wurden mit dem kleineren Kopf (`GameConfig.chibi_head_scale`) mitverkleinert; jetzt behalten sie ihre
  gebaute Größe (`full_size`), nur der Ansatz sitzt am Kopf.
- Untere Haare am Oberkörper festhalten (statt am Kopf) klappte nicht: In der Ruhehaltung steht der Kopf anders zur Brust als
  beim Bauen, die Ketten knickten. Verworfen.

## Zum Testen (für die Entwicklerin)
- Figuren mit langen Haaren, Zöpfen oder Pferdeschwänzen ansehen: losgehen, anhalten, umdrehen – die Haare schwingen nach.
- Bei Wind (Wetter) wehen sie draußen, in der Bücherei nicht.
