# 20 Verbesserungen: Wetter und mehr (Auftrag vom 09.12.2026)

Status: erledigt bis auf die Prüfung durch die Entwicklerin

Auftrag der Entwicklerin: „Schaue dir bitte jeden Aspekt des Spieles an, also Modelle, Charaktere, Tiere, Story,
Funktionalität, Wetter usw., und verbessere 20 Dinge. Liste sie mir am Ende auf.“

Beim Rundgang fiel auf: Es gibt noch gar kein Wetter (seit Etappe 6h gewünscht, Etappe 11c), der Himmel hat dafür schon
Regler (`cloud_cover`, `cloud_darkness`), die Musik einen Ordner `rain`. Darum ist das Wetter der rote Faden – es berührt
Himmel, Licht, Boden, Modelle, Figuren, Tiere, Gespräche und die Bedienung.

## Liste (Reihenfolge = Arbeitsreihenfolge)
1. [x] Jeder Tag hat sein Wetter (Autoload `Weather`): sonnig, heiter, wolkig, Schauer, Regentag; Einstellung „Wetter“
   (wechselnd / immer schön), Testtaste F12
2. [x] Himmel und Licht folgen dem Wetter: mehr und dunklere Wolken, gedämpfte Sonne, weichere Schatten, grauer Dunst
3. [x] Regen: Tropfen fallen draußen und enden an Dächern, Markisen und Decken, kleine Spritzer am Boden
4. [x] Nasse Straße: Pflaster, Platten und Stufen werden dunkler und glänzen, trocknen danach langsam
5. [x] Pfützen auf Straße und Gehweg, bei Regen mit Tropfenringen
6. [x] Regentropfen laufen an den Fensterscheiben herunter
7. [x] Passanten mit Regenschirm (neues Modell, Hand am Griff)
8. [x] Passanten bei Regen: weniger unterwegs, eiliger, keine nassen Bänke
9. [x] Vögel bei Regen: weniger, nicht am Boden
10. [x] Katzen bei Regen: suchen Schutz (lieber in die Bücherei, weniger draußen)
11. [x] Morgennebel an manchen Tagen
12. [x] Windige Tage: mehr fallendes Laub, Wimpel flattern stärker, Wolken ziehen schneller
13. [x] Kaminrauch an kühlen und nassen Tagen kräftiger
14. [x] Staub im Sonnenstrahl der Ladenfenster (gab es schon) tanzt jetzt nur bei Sonne kräftig, an trüben Tagen wenig
15. [x] Laternen und Schaufenster gehen an trüben Nachmittagen früher an
16. [x] Wetter-Symbol neben der Uhr
17. [x] Wetter auf dem Morgenzettel und in der Statistik
18. [x] Gespräche passen zum Wetter (neue Sätze, Sonnen-Sätze nur bei Sonne)
19. [x] Tipps-Büchlein: Seite „Wetter“
20. [x] Vögel besuchen die selbst aufgestellte Vogeltränke und das Vogelhäuschen vor der Bücherei (das Vogelbad im
   Gartenhof besuchten sie schon)

## Grenzen
- Keine Geräusche erzeugen (die Entwicklerin mag keine künstlichen Töne): Regenrauschen kommt, sobald es eine Aufnahme
  gibt (Wunschliste in ASSET_GUIDE). Musik bei Regen aus `music/rain`, sonst wie bisher.
- Alles in GameConfig (Abschnitt „Wetter“) einstellbar; jede Wirkung abschaltbar.

## Ergebnis (09.12.2026)
- Prüfung: street_life_check mit `--weather=rainy --cats --visitors=4` in 4.7.2 und 4.6.2: SCRIPT ERROR 0, Erscheinen/
  Verschwinden im Blickfeld 0, overlap 0, stall 0. Testbilder `--weather=rainy|cloudy|fog` (screenshot_tour).
- Neue Werkzeug-Optionen: `--weather=` in screenshot_tour und street_life_check, `pose_probe -- umbrella`.

## Nachprüfung (10.12.2026)
Agenten-Review (bei Gesprächen und Zettel fertig; die anderen Prüfer brach das Nutzungslimit ab, diese Bereiche selbst geprüft):
- Wetter-Sätze: erst „zuletzt gesagt“ aussortieren, dann Wetter-Sätze bevorzugen (vorher kam ein einzelner Wetter-Satz oft
  zweimal hintereinander); „trocken“ macht einen Satz nicht zum bevorzugten Wetter-Satz
- @sonne nur bei Tag, neues @klar (klarer Himmel, auch nachts) für die Sterne
- Zwei Sätze passten nicht: „hier unter dem Dach“ (auf offener Straße) und „Blätter“ bei Wind (auch im Sommer)
- Morgenzettel: Tageszeiten der Schauer sortiert, „immer wieder Schauer“ bei drei und mehr, lange Vorhersage in zwei Zeilen
- Alte Zettel: Wetter wird am Ende des Tages in der Geschichte gemerkt (Zahl, Lending), statt mit heutigen Einstellungen neu
  gewürfelt
- Regenschirm klappt bei Tür, Händeschütteln, Streicheln, Gießen und Heben sofort zu (brauchen beide Hände)
- Selbst geprüft: kein Regen in Räumen (Tropfen starten 9 m über der Kamera und enden auf Dächern, auch Glasdach und
  Holzhäuschen), Markisen schwingen wirklich, Vogelplätze an Tränke und Häuschen
