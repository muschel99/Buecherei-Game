# Eigene Grafik und Sounds einbauen

Alle Objekte im Spiel bestehen im Moment aus einfachen Platzhaltern (Kisten, Zylinder, Farben).
Sie sind so gebaut, dass du sie später leicht durch eigene Dateien ersetzen kannst.

## Wohin mit meinen Dateien?
| Art             | Ordner                  | Formate             |
|-----------------|-------------------------|---------------------|
| 3D-Modelle      | `assets/models/`        | `.glb` (empfohlen)  |
| Vorlagen        | `assets/models/templates/` | `.glb` (nur zum Modellieren, siehe unten) |
| Texturen        | `assets/textures/`      | `.png`, `.jpg`      |
| Materialien     | `assets/materials/`     | `.tres` (Godot)     |
| Musik           | `assets/audio/music/`   | `.ogg` (auch `.mp3`, `.wav`) |
| Geräusche       | `assets/audio/<bereich>/` (siehe „Eigene Geräusche“) | `.ogg` (auch `.wav`, `.mp3`) |

Dateien einfach in den passenden Ordner kopieren. Godot erkennt sie automatisch.

## Eigene Geräusche (seit Etappe 6d)
Das Spiel hat ein kleines Audio-System (Autoload „Audio“, `scripts/autoload/audio.gd`): Du legst eine
Datei mit dem richtigen Namen in den richtigen Ordner – fertig. **Fehlt eine Datei, bleibt es einfach
still**, es gibt keine Fehlermeldung. Nach dem Hineinlegen Godot einmal öffnen (Import).

- **Format:** am besten **`.ogg`** (klein, gute Qualität, läuft in Schleife ohne Lücke). `.wav` und `.mp3`
  gehen auch. Umwandeln geht z. B. mit Audacity: Datei öffnen → *Exportieren* → *Als OGG exportieren*.
- **Lautstärke:** Im Pausenmenü unter **Ton** gibt es vier Regler: **Musik**, **Umgebung**, **Effekte**
  und **Stimmen**. Jeder Ordner spielt über einen dieser Regler (siehe Tabelle).
- **Abwandlungen:** Damit z. B. Schritte nicht immer gleich klingen, darfst du mehrere Dateien anlegen:
  `wood.ogg`, `wood_1.ogg`, `wood_2.ogg` … – das Spiel nimmt jedes Mal zufällig eine davon (dazu leicht
  veränderte Tonhöhe bei Schritten).
- **Kurz und leise schneiden:** Einzelgeräusche (Schritt, Klick, Buch) möglichst ohne Stille am Anfang;
  Schleifen (Kamin, Umgebung, Motor) so schneiden, dass Ende und Anfang zusammenpassen.

| Ordner | Regler | Dateiname (ohne Endung) | Wann |
|---|---|---|---|
| `assets/audio/ambience/` | Umgebung | `bird` (Varianten) | Zwitschern am einzelnen Vogel (seit Etappe 6g, räumlich) |
| | | `bird_flap`, `pigeon_flap` | Flattern beim Auffliegen (Singvögel bzw. Tauben, seit 6h aus deinen Aufnahmen) |
| | | `pigeon`, `bird_<art>` | Gurren der Tauben, eigene Laute je Vogelart (fehlen noch; werden am Dateinamen erkannt, siehe „Eigene Tiere“) |
| | | `cat_purr`, `cat_meow_1`, `cat_meow_2`, `cat_chatter` | Schnurren (Streicheln, Ruhen), kurzes Miau (Begrüßen der Spielfigur), langes Miau (an der geschlossenen Tür), Schnattern (beim Belauern von Vögeln) |
| | | `fireplace` | Kaminknistern in Schleife, solange das Feuer brennt |
| | | `plant_rustle` | Rascheln, wenn du (oder eine Katze) dicht an Beeten, Hecken, Töpfen und Grasbüscheln vorbeigehst (seit 6h) |
| | | `outdoor` | Hintergrund in Schleife (fehlt noch, freiwillig) |
| `assets/audio/footsteps/` | Effekte | `wood`, `stone` | deine Schritte: drinnen Holzboden, draußen Stein – je Schritt ein Laut |
| | | `land_wood`, `land_stone` | Landen nach einem Sprung (drinnen bzw. draußen, seit 6h) |
| `assets/audio/lights/` | Effekte | `candle_on`, `candle_off` | Kerzen und Kamin anzünden bzw. löschen (seit 6h) |
| `assets/audio/furniture/` | Effekte | `sit_down` | Hinsetzen auf Sessel, Sofa, Stuhl, Bank (seit 6h) |
| | | `street`, `heels` | Schritte der Passanten in deiner Nähe (manche Passantinnen mit Absatz) |
| `assets/audio/doors/` | Effekte | `door_open`, `door_close`, `shop_bell` | Ladentür auf/zu, Ladenglocke (beim Öffnen, leiser beim Schließen) |
| `assets/audio/vehicles/` | Effekte | `car_engine`, `van_engine` | Motor der Autos bzw. des Lieferwagens in Schleife (Tonhöhe folgt dem Tempo) |
| | | `horn_car`, `horn_van` | freundliches „mip mip“, wenn jemand vor dem Auto auf der Fahrbahn steht (selten) |
| | | `bike_bell` | Fahrradklingel, wenn jemand auf der Fahrbahn im Weg ist, und ab und zu einfach so |
| | | `road_rumble` | leichtes Rumpeln der Reifen auf dem Kopfsteinpflaster, unter dem Motor, lauter mit dem Tempo (seit Etappe 6f; von `tools/make_road_rumble.py` erzeugt – eigene Aufnahme einfach austauschen) |
| `assets/audio/ui/` | Effekte | `tablet_open`, `plop`, `tab` | Tablet und Bücher-Menü öffnen, jedes Antippen in allen Apps (seit 6f auch Lager und Bücherladen), Reiter/Kategorien wechseln |
| | | `kaching` | Bezahlen: „Bestellen“ im Shop, „Bauen“ in der App Fassade (seit 6h) |
| `assets/audio/books/` | Effekte | `take`, `place`, `shelve`, `page` | Buch aufnehmen, frei ablegen, ins Regal stellen, im Stapel blättern |
| `assets/audio/voices/` | Stimmen | `laugh_female`, `giggle_female`, `hmm_male`, `oh_female` | kurze Laute der Passanten (siehe „Laute der Passanten und Sprechblasen“; Männer lachen seit 6f nicht, sondern sagen „hm“ oder lächeln still) |
| `assets/audio/computer/` | Effekte | `keyboard_soft`, `keyboard_loud`, `mouse_click` | vorbereitet für die Computer am Arbeitsplatz (noch nicht benutzt) |
| `assets/audio/music/day/` | Musik | beliebig | tagsüber (jetzt die drei Lo-fi-Stücke): zufällige Reihenfolge, ohne Pause, weich ineinander übergeblendet |
| `assets/audio/music/night/`, `rain/`, `winter/` | Musik | beliebig | vorbereitet (seit 6f): Musik für Abend/Nacht, Regen und Winter; `rain/` spielt seit dem Wetter, wenn es kräftig regnet; leer = Musik von `day` |
| `assets/audio/ambience/` | Hintergrund | `rain` | Regenrauschen als Schleife (seit dem Wetter vorbereitet): wird mit dem Regen lauter und leiser (`rain_sound_volume_db`); fehlt die Datei, regnet es still |

In jedem Ordner liegt eine kleine `LIESMICH.txt` mit denselben Namen und der Liste der vorhandenen Dateien.
Feineinstellung in `scripts/autoload/game_config.gd`: `footstep_volume_db` (deine Schritte),
`passerby_step_*` (Schritte der Passanten), `car_engine_volume_db`, `car_horn_*`, `bike_bell_*`,
`road_rumble_volume_db`, `passerby_voice_*` (Laute der Passanten), `music_crossfade` (Sekunden Überblenden zwischen
den Liedern), `audio_unit_size`/`audio_max_distance` (wie schnell räumliche Geräusche mit der Entfernung leiser
werden), `footstep_rate_walk`/`footstep_rate_sprint` (Schritte je Sekunde).

**Deine heruntergeladenen Geräusche aufbereiten (seit Etappe 6e):** Die Originale liegen unverändert in
`Game design/Sounds Cozy Bücherei/`. Das Script `tools/prepare_sounds.py` macht daraus die Dateien oben:
Sammeldateien („10x_…“ = zehn Klingeln) werden an den stillen Stellen bzw. an den Schritt-Anschlägen in
einzelne Laute geschnitten (das Spiel nimmt dann jedes Mal zufällig einen, mit leicht anderer Tonhöhe und
Geschwindigkeit), Stille am Rand entfernt, sanft ein- und ausgeblendet, die Lautstärken angeglichen,
Motoren und Tastatur als nahtlose Schleifen, alles als `.ogg`. Welche Datei wofür, steht oben im Script
(`JOBS`). Neue Geräusche: Datei in den Ordner legen, eine Zeile in `JOBS` ergänzen und
`python3 tools/prepare_sounds.py` ausführen (braucht ffmpeg; auf Fedora: `sudo dnf install ffmpeg-free`).
Bewusst nicht verwendet: `Female_eww`, `female_urgh`.

**Noch fehlende Geräusche (Wunschliste, Stand Etappe 6f):** Bis eine Datei da ist, bleibt es an dieser Stelle still.
- `ambience/outdoor` – sehr leiser Straßen-Hintergrund als Schleife (Wind, fernes Stadtgeräusch; freiwillig)
- `voices/…` – eine echte Männerstimme (Lachen, „oh“) und mehr Varianten für alle Laute; bis dahin lachen
  Männer nicht (nur „hm“ oder stilles Lächeln), Frauen sagen „hm“ mit der höher gestellten Männerstimme
- Vogel- und Katzengeräusche hängen seit Etappe 6g an sichtbaren Vögeln und Katzen (siehe „Eigene Tiere“)
- Musik für Abend/Nacht, Regen und Winter (Ordner sind vorbereitet)
- `ambience/rain` – Regenrauschen als Schleife (seit dem Wetter vorbereitet; schön wären auch Tropfen auf dem Schirm)
- eine echte Aufnahme für das Pflaster-Rumpeln (jetzt erzeugt)
- schön wären noch: Wind in Bäumen und Markisen, Lieferwagen-Tür und abgestellte Kartons, Tablet schließen

**Für Programmierer:** `Audio.play("ui/open")` (ohne Ort), `Audio.play_at("doors/shop_bell", position)`,
`Audio.play_on(knoten, "vehicles/bike_bell")` (wandert mit dem Knoten), `Audio.loop_at(knoten,
"ambience/fireplace")` (Schleife an einem Knoten), `Audio.vary()` (leicht zufällige Tonhöhe) und an
Lichtquellen das Feld
**Loop Sound** (`LightSource.loop_sound`: läuft, solange das Licht an ist).

## Ein neues Möbelstück anlegen (ohne Code)
Jedes Möbelstück im Katalog besteht aus zwei Teilen:
- einer **Szene** oder einem **3D-Modell** (wie es aussieht), z. B. `scenes/furniture/table_bistro.tscn`
  oder direkt eine `.glb`-Datei aus `assets/models/`,
- einem **Datenblatt** in `data/furniture/` (Name, Preis, Stil usw.), z. B. `table_bistro.tres`.

Der Katalog liest den Ordner `data/furniture/` beim Spielstart automatisch ein.
Ein neues Datenblatt dort = ein neues Möbelstück im Shop (kaufen, dann liegt es im Inventar).

**Am einfachsten: ein vorhandenes Datenblatt kopieren**
1. Im **Dateisystem**-Fenster (unten links) den Ordner `data/furniture/` öffnen.
2. Rechtsklick auf ein ähnliches Datenblatt (z. B. `table_bistro.tres`) → **Duplizieren…**
   → neuen Dateinamen eingeben, z. B. `table_marble.tres` (klein, englisch, Unterstriche statt Leerzeichen).
3. Das neue Datenblatt anklicken. Rechts im **Inspektor** erscheinen die Felder:

| Feld                  | Bedeutung                                                                 |
|-----------------------|---------------------------------------------------------------------------|
| Id                    | Eindeutiger Name, z. B. `table_marble`. Später nicht mehr ändern (Spielstand!) |
| Display Name          | Name im Katalog, z. B. „Marmortisch“                                       |
| Description           | Kurzer Text, erscheint, wenn die Maus über der Karte steht                |
| Category              | Reiter im Katalog (Regale, Sitzmöbel, Tische, Theke, Beleuchtung …)       |
| Subcategory           | Unterkategorie für die Filter, z. B. `armchair` (Sessel) – Auswahlliste passend zur Kategorie |
| Price                 | Preis in Talern im Shop (beim Verkaufen gibt es die Hälfte zurück)        |
| Style Ids             | Stile des Objekts: mit **+** einen Eintrag anlegen und den Stil wählen (Dark Academia = `dark_academia`, Minimalistisch = `minimalist`, Landhaus = `country`) – leer = stilneutral |
| Scene Path            | Die Szene (`.tscn`) oder das Modell (`.glb`) – mit dem Ordner-Symbol auswählen |
| Footprint             | Grundfläche in Rasterfeldern: x = Breite, y = Tiefe. 1 Feld = 1/9 m (≈ 11,1 cm), 9 Felder = 1 m |
| Icon                  | Eigenes Vorschaubild für den Shop (freiwillig) – leer = das Spiel fotografiert das Modell selbst |
| Is Unlocked           | Häkchen = erscheint im Shop                                               |
| Is Essential          | Gehört fest zur Bücherei (wie das Tablet): nicht im Shop, nicht verkaufbar |
| Placement             | Wo darf es hin? Häkchen bei Boden, Ablagefläche, Wand, Tür und/oder Decke |

4. Mit **Strg+S** speichern und das Spiel starten (F5). Das Möbelstück steht im Shop.

**Eine neue Unterkategorie anlegen** (z. B. „Leselampen“): In `scripts/data/furniture_data.gd`
ganz oben bei `SUBCATEGORIES` in der Zeile der Kategorie ein Paar ergänzen, z. B.
`["reading_lamp", "Leselampen"]` (erst eine kurze englische id, dann der Name im Spiel).
Danach steht sie im Datenblatt bei **Subcategory** zur Auswahl und erscheint als Filter.

**Ablageflächen festlegen:** Ob man Deko auf ein Möbelstück stellen kann, bestimmt seine Szene.
Jede Ablagefläche ist ein Knoten vom Typ **PlacementSurface** (z. B. unter dem Knoten `Surfaces`):
1. Szene öffnen, Rechtsklick auf den obersten Knoten → **Kind-Knoten hinzufügen** → `PlacementSurface`.
2. Den Knoten genau auf die Oberkante der Fläche schieben (z. B. die Tischplatte).
3. Ihm eine **CollisionShape3D** mit einer flachen **BoxShape3D** geben, so groß wie die Fläche
   (Höhe ca. 0,03 m).
Ein Möbelstück darf beliebig viele Ablageflächen haben (Sitzfläche, beide Armlehnen …).
Am einfachsten schaust du dir eine fertige Szene an, z. B. `scenes/furniture/armchair_velvet.tscn`.

**Dinge zum Aufhängen** (Wandbild, Türkranz, Lichtschalter): Hier liegt der Ursprung der Szene
hinten in der Mitte (dort, wo es die Wand berührt), die Vorderseite zeigt nach +Z.

**Eine neue Möbel-Szene bauen:** Am einfachsten eine vorhandene Szene in `scenes/furniture/`
duplizieren und die Optik unter `Model` austauschen (siehe nächster Abschnitt).
Wichtig: Der Fußpunkt (Höhe 0) ist der Boden, die Vorderseite zeigt in Richtung **+Z**
(im Editor: die blaue Pfeilrichtung).

**Lampen und Kerzen:** Damit sich etwas mit E an- und ausschalten lässt, an den obersten Knoten
der Szene das Script `scripts/objects/light_source.gd` hängen und einen `Interactable`-Knoten mit
Kollisionsform hinzufügen. Im Inspektor bei **Kind** „Electric“ (Lampe) oder „Flame“ (Kerze,
Laterne) wählen. Lichter und leuchtende Teile (Materialien mit „Emission“) findet das Script
selbst. Deckenlampen: Ursprung oben am Aufhängepunkt, die Lampe hängt nach unten; beim
Interactable das Häkchen **Long Reach** setzen.

**Sitzmöbel:** Einen Knoten `Seating` (Script `scripts/objects/seating.gd`) hinzufügen. Darunter für
jeden Sitzplatz einen `Marker3D` mit dem Script `scripts/objects/seat_point.gd` mitten auf die
Sitzfläche setzen (blaue Pfeilrichtung = nach vorn) und einen `Interactable` über der Sitzfläche.
Beispiel: `scenes/furniture/sofa_chesterfield.tscn` (drei Sitzplätze).

**Nur eine .glb-Datei?** Geht auch: Bei „Scene Path“ direkt die `.glb`-Datei auswählen.
Das Spiel legt dann automatisch eine Kollisions-Kiste in Größe des Modells an.
Für Regale ist eine eigene Szene besser, damit jedes Regalbrett eine eigene Kollision bekommt
(sonst kann man keine Deko hineinstellen).

## Farbvarianten (seit Etappe 6)
Jedes Möbelstück kann mehrere Farben haben (im Shop wählt man die Farbe vor dem Kauf, im Inventar
ist jede Farbe ein eigener Eintrag). Eingefärbt werden **nur Teile mit einem bestimmten
Materialnamen** – so bleibt z. B. das Holzgestell eines Sessels, wie es ist, und nur der Stoff
wechselt die Farbe.

**So funktioniert es**
- Im Modell heißt jedes einfärbbare Material so wie seine Rolle, z. B. `fabric` (Stoff), `leather`
  (Leder), `paint` (Lack/Anstrich), `metal` (Metall), `glass_shade` (Lampenschirm), `bloom` (Blüten),
  `pot` (Topf). Groß/klein ist egal; Blenders Anhängsel wie `fabric.001` zählen mit.
- Im Datenblatt (`data/furniture/…tres`) steht unter **Farben → Color Variants** eine Liste von
  Varianten. Jede Variante hat:
  - **Id** – kurzer englischer Name, z. B. `bordeaux` (steht im Spielstand, später nicht mehr ändern),
  - **Display Name** – Name im Spiel, z. B. „Bordeaux“ (erscheint im Tooltip),
  - **Colors** – Liste „Materialname → Farbe“, z. B. `fabric` → Bordeauxrot, `piping` → Gold,
  - **Swatch** – Farbe des Farbtupfers im Shop (leer = die erste Farbe aus Colors).
- Die **erste Variante ist die Standardfarbe** (ältere Spielstände ohne Farbe bekommen sie).

**Mit eigenem Modell (Blender oder Nomad Sculpt)**
1. Im Modell den Teilen, die ihre Farbe wechseln sollen, ein eigenes Material geben und es genau
   so nennen wie in den Varianten (z. B. `fabric`). In Blender: Material-Reiter → Name doppelklicken.
2. Am besten das Material hell und neutral färben (Weiß bis Hellgrau): Das Spiel ersetzt die
   **Grundfarbe** (Base Color) durch die Farbe der Variante.
3. Alle anderen Teile bekommen andere Namen (z. B. `wood`) – sie bleiben unverändert.
4. Als `.glb` exportieren und wie unten beschrieben einsetzen. Die Farbvarianten im Datenblatt
   funktionieren dann sofort mit deinem Modell.

Neue Variante ohne Code: im Datenblatt bei **Color Variants** auf **+** klicken, **Neue
ColorVariant** wählen, Felder ausfüllen, speichern.

## Der Möbelkatalog im Bilderbuch-Stil (seit Etappe 6)
Alle Möbel, die Deko, die Theken und die Einwürfe werden per Script in Blender gebaut – im selben
Stil wie die Häuser: weich, rund, leicht schief, jedes Teil ein geschlossener Körper.

| Was | Wo |
|-----|----|
| Bau-Scripts je Stil (Beschreibung + Bau-Funktion je Objekt) | `tools/blender/furniture_dark_academia.py`, `furniture_minimalist.py`, `furniture_country.py`, `furniture_neutral.py`, `furniture_fixtures.py` (Theken, Einwürfe) |
| Bausteine (Kissen, Beine, Bücher, Kerzen, Lampenschirme, Töpfe, Pflanzen …) | `tools/blender/storybook_furniture.py` |
| Spiel-Modelle | `assets/models/furniture/<id>.glb` (Einwürfe: `assets/models/objects/return_slots/`) |
| Blender-Quellen (Einzelteile, zum Weiterbauen) | `assets/models/source/furniture/<id>.blend` |
| Materialien (je Rolle, z. B. `wood.tres`, `fabric.tres`) | `assets/materials/furniture/<id>/` |
| Szenen und Datenblätter | `scenes/furniture/<id>.tscn`, `data/furniture/<id>.tres`, `data/counters/`, `data/return_slots/` |
| Vorlagen in echter Größe | `assets/models/templates/furniture/`, `…/templates/objects/` |
| Übersicht aller Objekte | `scenes/tools/catalog_showroom.tscn` |

**Alles ansehen:** In Godot `scenes/tools/catalog_showroom.tscn` öffnen und mit **F6** starten.
Je Stil steht eine Reihe da (Wanddinge an der Wand, Deckenlampen am Balken), zuletzt „Theken und
Einwürfe“. **Pfeiltasten hoch/runter** = andere Reihe, **rechte Maustaste halten und ziehen** =
drehen, **Mausrad** = näher/weiter.

**Deine Änderungen bleiben:** Das Bau-Script überschreibt nie
- ein Datenblatt oder eine Szene, die Godot gespeichert hat (z. B. nachdem du im Inspektor den
  Preis geändert hast),
- eine `.blend`-Quelle, die du in Blender geändert und gespeichert hast,
- eine `.glb`, die du durch dein eigenes Modell ersetzt hast.

**Ein Modell in Blender weiterbauen:** `assets/models/source/furniture/<id>.blend` öffnen – dort
ist jedes Teil einzeln, die Materialien heißen wie ihre Rollen (`wood`, `fabric`, `brass` …).
Ändern, speichern, dann **Datei → Exportieren → glTF 2.0 (.glb)** nach
`assets/models/furniture/<id>.glb` (wie „Weg 1“ oben).

## Eigene Wandfarben, Böden und Decken
Wandfarben, Böden und Decken funktionieren genauso – ihre Datenblätter liegen in `data/surfaces/`.
Felder: Id, Display Name, **Kind** (Wall = Wandfarbe, Floor = Boden, Ceiling = Decke), Price,
**Style Ids** (freiwillig – leer = stilneutral), **Material** (das Aussehen) und
**Preview Color** (Farbe des Feldes im Shop und im Inventar) und **Owned At Start**
(Häkchen = von Anfang an vorhanden, muss nicht gekauft werden).
Die bisherigen Oberflächen sind alle stilneutral. Für ein besonderes Design (z. B. eine
Dark-Academia-Holzvertäfelung) einfach bei **Style Ids** den passenden Stil eintragen – dann zählt es mit.

## Einen neuen Stil anlegen (ohne Code)
Jeder Stil ist ein Datenblatt in `data/styles/` (z. B. `country.tres` = Landhaus).
1. Im Dateisystem-Fenster Rechtsklick auf ein Stil-Datenblatt → **Duplizieren…**, z. B. `cottagecore.tres`.
2. Im Inspektor: **Id** (klein, englisch, z. B. `cottagecore` – später nicht mehr ändern),
   **Display Name** (Name im Spiel), **Description** (ein Satz für den Tooltip), **Color**
   (Erkennungsfarbe), **Icon** (freiwillig: kleines Bild für den Filter-Knopf, sonst ein Farbpunkt),
   **Order** (Reihenfolge).
3. Speichern und das Spiel neu starten – der Stil erscheint von selbst als Filter, in der
   Stilanzeige und im Inspektor der Möbel bei **Style Ids**.

So nutzt du eine eigene Textur:
1. Bild (z. B. `oak_planks.png`) nach `assets/textures/` kopieren.
2. Im Dateisystem Rechtsklick auf `assets/materials/surfaces/` → **Neu erstellen → Ressource…**
   (je nach Version heißt der Menüpunkt auch nur „Neu“) →
   `StandardMaterial3D` wählen → speichern, z. B. als `floor_my_planks.tres`.
3. Das Material anklicken. Im Inspektor bei **Albedo → Texture** dein Bild hineinziehen.
   Unter **UV1** das Häkchen **Triplanar** setzen und bei **Scale** die Kachelgröße einstellen
   (z. B. 0,5 = Textur wiederholt sich alle 2 Meter).
4. Ein vorhandenes Datenblatt in `data/surfaces/` duplizieren, Id und Namen ändern und
   bei **Material** dein neues Material hineinziehen. Fertig.

Die Muster (Dielen, Schachbrett, Streifen, Kassetten, seit der Design-Runde auch Blümchen, Damast, Ranken, Fischgrät und
Terrazzo) kommen aus dem Shader `assets/shaders/surface_pattern.gdshader`. Bei diesen Materialien kannst du im Inspektor unter
**Shader Parameters** Farben, Muster und Größe verändern (Blüten, Beeren und Steinsplitter in **Accent Color**).

## Bücher und Genres

### Ein Genre ändern oder ein neues anlegen (ohne Code)
Jedes Genre ist ein Datenblatt in `data/genres/` (z. B. `crime.tres` für Krimi).
1. Im **Dateisystem**-Fenster den Ordner `data/genres/` öffnen und ein Datenblatt anklicken
   (für ein neues Genre: Rechtsklick → **Duplizieren…**, z. B. `poetry_modern.tres`).
2. Rechts im **Inspektor** stehen die Felder:

| Feld              | Bedeutung                                                                    |
|-------------------|------------------------------------------------------------------------------|
| Id                | Eindeutiger Name, z. B. `crime`. Später nicht mehr ändern (Spielstand!)      |
| Display Name      | Name im Spiel, z. B. „Krimi“ – **hier umbenennen**                           |
| Description       | Kurzer Text im Shop                                                          |
| Spine Colors      | Farben der Buchrücken (mehrere; jedes Buch nimmt eine, leicht abgewandelt)   |
| Style Ids         | Passender Stil (freiwillig), z. B. `dark_academia`                           |
| Price             | Preis eines Bücherpakets in Talern                                           |
| Is Unlocked       | Häkchen = freigeschaltet (im Shop und im Regal-Menü)                         |
| Sort Order        | Reihenfolge in Listen (kleiner = weiter vorn)                                |
| Books Path        | Bücherliste des Genres – leer = `data/books/<Id>.txt`                        |
| Cover Font        | Schriftart der Titel: Serif (klassisch), Sans (modern), Playful (verspielt)  |
| Cover Styles      | Passende Gestaltungen, z. B. `classic`, `picture` (mehrfach = häufiger)      |

3. **Strg+S** speichern. Wie viele Bücher in einem Paket stecken und wie viele Bücher es zum
   Start gibt, steht in `scripts/autoload/game_config.gd` (`books_per_package`,
   `start_books_per_genre`).

### Bücher ergänzen
Jedes Genre hat eine Bücherliste in `data/books/` (z. B. `crime.txt` für Krimi). Öffnen kannst
du sie in Godot mit Doppelklick oder in jedem Texteditor. Eine Zeile pro Buch:

```
Das Rätsel der verschwundenen Teekanne | teapot
```

- Vor dem Strich steht der Titel, dahinter das **Motiv** (das kleine Bild auf Cover und Rücken).
- Optional dahinter: `| Gestaltung | Autor`, z. B. `Mein Buch | moon | classic | Ada Wren`.
  Gestaltungen: `classic`, `picture`, `minimal`, `pattern`, `band`, `comic`.
  Leer = passend zum Genre (Feld **Cover Styles** im Genre-Datenblatt). Ohne Autor wird ein
  erfundener Name gewählt.
- Neues Buch = neue Zeile. **Titel bitte nachträglich nicht ändern** – der Titel ist der Name
  des Buchs im Spielstand (wird er doch geändert, bleibt das alte Buch mit altem Titel erhalten).
- Bitte nur erfundene, gemütliche Titel verwenden (deutsch oder englisch).
- Größe und Farben entstehen automatisch aus dem Titel (Spannweiten in `game_config.gd`:
  `book_height_range`, `book_thickness_range`, `book_depth_range`, `book_color_variation`).
- Hinweis für später: Beim Exportieren des fertigen Spiels müssen `.txt`-Dateien im
  Export-Dialog unter „Ressourcen → Filter“ mit `*.txt` eingeschlossen werden.

**Alle Motive** (Name so in die Liste schreiben):
`anchor`, `apple`, `balloon`, `bee`, `bicycle`, `bird`, `boat`, `book`, `bowl`, `bread`, `brush`, `butterfly`, `cactus`, `cake`, `candle`, `castle`, `cat`, `clock`, `cloud`, `compass`, `crown`, `dog`, `dragon`, `feather`, `fish`, `flower`, `fox`, `glasses`, `heart`, `hedgehog`, `hourglass`, `house`, `island`, `key`, `kite`, `lantern`, `leaf`, `lemon`, `letter`, `lighthouse`, `magnifier`, `map`, `moon`, `mountain`, `mushroom`, `music`, `owl`, `palette`, `pine`, `planet`, `plant`, `rabbit`, `rainbow`, `rocket`, `scroll`, `shell`, `snail`, `snowflake`, `sparkle`, `star`, `stars`, `sun`, `teacup`, `teapot`, `telescope`, `train`, `tree`, `tulip`, `umbrella`, `wave`, `whale`

Ein neues Motiv zeichnen: In `scripts/ui/book_motifs.gd` eine Funktion `_motif_<name>`
nach dem Vorbild der anderen ergänzen (Koordinaten von 0 bis 1). Danach kann der Name in
den Bücherlisten benutzt werden.

**Schriften:** Die Titel nutzen mitgelieferte freie Schriften aus `assets/ui/fonts/` (Lizenz OFL daneben; seit dem
Nachtest von Etappe 8 – vorher Systemschriften): Serifen (Lora, Playfair Display, EB Garamond, Libre Baskerville,
Alegreya), rund (Nunito, Quicksand, Comfortaa, Fredoka), verspielt (Fredoka, Baloo 2, Bree Serif …) – bewusst keine
Handschrift. Welche Art ein Genre benutzt, steht im Genre-Datenblatt bei **Cover Font** (Serif, Sans, Playful); jedes
Buch bekommt fest eine Schrift dieser Art. Die Listen stehen oben in `scripts/autoload/book_art.gd` (`TITLE_FONTS`).
Eine neue Schrift: freie Schrift (OFL) als .woff2 nach `assets/ui/fonts/` legen und in die Liste schreiben.

### Ein Bücherregal bauen
Ein Regal bekommt Bücher, wenn seine Szene einen Knoten `BookShelf`
(Script `scripts/objects/book_shelf.gd`) hat. Vorlage: `scenes/furniture/bookshelf_oak.tscn`.
- Darunter je Fach ein `Marker3D` mit dem Script `scripts/objects/book_row.gd`. Der Marker liegt
  **mitten auf dem Regalbrett** (Mitte der Breite und Tiefe, genau auf der Oberkante). Im
  Inspektor: **Width** (nutzbare Breite), **Height** (lichte Höhe bis zum nächsten Brett),
  **Depth** (Tiefe des Bretts). Befüllt wird in der Reihenfolge im Szenenbaum.
- Ein `Interactable` **ohne** Kollisionsform: Man trifft das Regal über seinen festen Körper
  (`Body`). So bleibt Deko im Regal (z. B. eine Kerze) mit E erreichbar.
- Bretter mit Büchern brauchen keine eigene Ablagefläche: Das Regal legt für jedes Fach
  automatisch eine an (so hoch, wie **Height** angibt) – darauf passt kleine Deko neben die
  Bücher. Das obere Brett (über allen Fächern) darf eine normale `PlacementSurface` haben.
- Ein Genre-Schild gibt es nicht mehr: Das Genre erscheint als Schriftzug, wenn man das Regal
  anschaut.
- Eigene Buch-Modelle sind nicht nötig: Bücher sind gestreckte Würfel mit dem Shader
  `assets/shaders/book_spine.gdshader` (Rücken aus dem Atlas, den `BookArt` beim Start
  zeichnet). Die Farbe der Seiten kann man dort ändern.
- Flächen zweier Teile nie genau in derselben Ebene enden lassen (sonst flimmert die Kante,
  „Z-Fighting“) – die kleinere Fläche lieber 2 mm nach innen setzen.

### Kleine Deko für Regale
Jede Deko mit Häkchen bei **Ablagefläche** passt auf Regalbretter, wenn sie niedriger ist als das
Fach (z. B. unter 0,42 m). Breite und Tiefe bestimmt der umgebende Quader des Modells – danach
richten sich die Bücher. Beispiele zum Abschauen: `bookend_wood.tscn`, `bookend_concrete.tscn`
(Unterkategorie „Buchstützen“), `succulent_mini.tscn`, `photo_frame.tscn`, `globe_small.tscn`,
`candle_jar.tscn` (Kerze mit `LightSource`, ohne Schatten), `vase_lavender.tscn`.

### Rückgabekasten (fest in der Hauswand)
Szene `scenes/objects/return_box.tscn` (Ursprung = Mitte der Wand am Boden, +Z zeigt in den
Raum, die Wand ist 20 cm dick):
- `Inside` = die Klappe innen (nur Optik, darf durch ein eigenes Modell ersetzt werden).
- `SlotPoint` = wo außen der Einwurf sitzt (die gewählte Variante kommt dort hinein).
- `Body` (Kollision der Klappe), `Interactable` (E/Rechtsklick), `KeepClear` (Bereich davor,
  der frei bleibt) und `DropPoint` (wo später Besucher davor stehen) müssen bleiben.

**Neuer Einwurf (ohne Code):**
1. Ein Modell bauen – eine `.glb` (z. B. in `assets/models/objects/return_slots/`, Vorlagen in
   `assets/models/templates/objects/`) oder eine kleine Szene in `scenes/objects/return_slots/`.
   Vorderseite zeigt nach +Z (zur Straße; in Blender nach -Y), Ursprung hinten auf der Hauswand,
   in der Mitte des Schlitzes. Etwa 30–40 cm breit und 20–35 cm hoch. Nur Optik, keine Kollision.
2. Ein Datenblatt in `data/return_slots/` anlegen (am einfachsten eines kopieren): `id`,
   `display_name` (Name in der App „Fassade“), `style_ids` (passender Stil, erscheint als Farbpunkt;
   leer = stilneutral), `scene_path`, `order` (Reihenfolge), freiwillig `icon` (eigenes
   Vorschaubild, sonst wird das Modell fotografiert).
3. Fertig – die App „Fassade“ zeigt die neue Variante von selbst.

Seit Etappe 6 gibt es je Stil einen Einwurf im Bilderbuch-Stil: Messingklappe (Dark Academia),
Schlichte Platte (Minimalistisch), Briefkasten mit Dach (Landhaus). Die drei schlichten
Einwürfe von früher sind weiter wählbar.

**Innen das Gegenstück (seit Etappe 6b):** Im Datenblatt steht unter `inside_path` das Modell für
innen (Ursprung innen auf der Wand **am Boden**, Vorderseite +Z in den Raum, Klappe in 0,95 m Höhe,
etwa 40 x 45 cm). Leer = die neutrale Innenklappe
(`assets/models/objects/return_slots/inside_neutral.glb`). In der App wählt man „passend zum Einwurf“
oder „neutral“. Außen sitzt der Einwurf 7 cm vor der Wand auf der Montageplatte der Fassade
(`GameConfig.facade_slot_out`) – ein eigenes Modell braucht dafür nichts zu beachten.
`price` = Kosten beim Bauen in der App.

### Theke (fest im Laden, je Stil ein Modell)
Die Theke (`scenes/furniture/counter.tscn`) hat feste Kollision und Ablagefläche; wie sie aussieht,
wählt man in der App „Fassade“. Jede Theke ist ein Datenblatt in `data/counters/` mit eigenem
Modell: Schlichte Holztheke (stilneutral, Start), Bibliothekstheke (Dark Academia), Helle Theke
(Minimalistisch), Landhaustheke.

**Eigene Theke (ohne Code):**
1. Modell bauen – am besten auf der Vorlage `templates/furniture/counter_classic.glb`:
   **2 m breit, 0,65 m tief, die Platte oben genau auf 1 m Höhe**, Fußpunkt in der Mitte am
   Boden, Kundenseite vorn (in Blender -Y, in Godot +Z), hinten die Seite, an der du stehst.
   In Godot reicht die Tiefe von z = -0,305 (hinten) bis 0,345 (vorn). Die Kasse und das Tablet
   kommen von selbst obendrauf.
2. Als `.glb` speichern, z. B. `assets/models/my_models/counter_mine.glb`.
3. Ein Datenblatt in `data/counters/` kopieren und anpassen: `id`, `display_name`,
   `description` (Tooltip), `style_ids`, `scene_path` (dein Modell), `order`, `price` (Kosten beim
   Bauen in der App), freiwillig `icon`.
4. Fertig – die App „Fassade“ zeigt die neue Theke von selbst.

## Ein Möbelstück durch ein eigenes Modell ersetzen
Jede Möbel-Szene (z. B. `scenes/furniture/armchair_velvet.tscn`) hat diesen Aufbau:
```
ArmchairVelvet  (Wurzel-Knoten)
├── Model       ← nur die Optik: das Modell assets/models/furniture/armchair_velvet.glb
├── Body        ← die Kollision (damit man nicht durchlaufen kann)
└── …           ← je nach Möbel: Ablageflächen, Fächer, Sitzplatz, Licht
```
Zum Modellieren nimmst du die Vorlage in echter Größe (siehe „Vorlagen zum Modellieren“) – dann
passt dein Modell ohne Verschieben.

**Weg 1 (am einfachsten): die Modell-Datei ersetzen**
1. Dein Modell in Blender als `.glb` exportieren und **unter demselben Namen** speichern:
   `~/Buecherei-Game/assets/models/furniture/<id>.glb` (die alte Datei überschreiben).
2. Godot öffnen (oder in Godot kurz ins Fenster klicken) – es liest die Datei neu ein. Alle
   Exemplare im Spiel sehen jetzt so aus wie dein Modell.
3. Materialien: Heißt ein Material so wie eine Rolle des Originals (z. B. `wood`, `fabric`),
   bekommt es automatisch das passende Bilderbuch-Material und die Farbvarianten. Andere Namen
   behalten dein eigenes Material.
Das Bau-Script erkennt deine Datei an ihrem Fingerabdruck (`<id>.glbstamp` neben der .blend-Quelle)
und überschreibt sie nie.

**Weg 2: in der Szene tauschen (eigener Dateiname)**
1. Deine `.glb` in einen eigenen Ordner legen, z. B. `assets/models/my_models/`.
2. Die Möbel-Szene im **Dateisystem**-Fenster (unten links) doppelklicken.
3. Deine `.glb` aus dem Dateisystem auf den obersten Knoten ziehen.
4. Den alten Knoten `Model` löschen (Rechtsklick → **Löschen**), deinen neuen Knoten auswählen,
   **F2** drücken und ihn `Model` nennen.
5. Speichern mit **Strg+S**. Eine Szene, die Godot gespeichert hat, überschreibt das Bau-Script
   nicht mehr.

Ist deine Form deutlich anders, passe unter `Body` die Kollisionskästen (`CollisionShape3D`)
grob an. Ablageflächen (`Surfaces`) müssen oben genau auf der Fläche liegen, auf die man etwas
stellen kann.

## Türen, Läden und Gegenstände der Figuren (seit Etappe 6i)
Eigene Haus- und Ladenmodelle können mitspielen, wenn ihre `.glb` diese **leeren Objekte** (Empties) und Teile enthält:

| Name im Modell | Wofür | Angaben (Benutzerdefinierte Eigenschaften in Blender) |
|---|---|---|
| Teile `DoorLeaf …` | Türblatt: dreht sich mit | – (Scharnier siehe nächste Zeile) |
| `DoorHinge_0` | Scharnier der Tür | `swing` (1 oder -1: Drehsinn nach innen), `width`, `height`, `dir_x`/`dir_y` (vom Scharnier zum Griff), `out_x`/`out_y` (nach außen) |
| `WindowSpot_<n>` | Stelle hinter einem Fenster: Anwohner schaut hinaus | Boden des Zimmers, etwa 40 cm hinter dem Glas |
| `ShopSpot_counter_0` | Kundin an der Theke | `face_x`, `face_y` (Blickrichtung) |
| `ShopSpot_vendor_0` | Verkäuferin hinter der Theke | `face_x`, `face_y` |
| `ShopSpot_browse_<n>` | Regal oder Auslage anschauen | `face_x`, `face_y` |
| `ShopSpot_seat_<n>` | Sitzplatz (Pub) | `face_x`, `face_y`, `height`, `floor`, `backrest`, `via_x`/`via_y` (Weg am Tisch vorbei), `table_x`/`table_y`/`table_z` (Stelle für Getränk oder Kuchen) |

Hinter der Tür muss etwas sein (Raum oder dunkler Flur), die Tür geht nach innen auf und braucht etwa 1 m Platz. Sitzplätze: Sitzfläche 25 cm über dem Boden,
Tischplatte etwa 46 cm, Theke etwa 95 cm (passend zu den Chibi-Figuren).

**Gegenstände der Figuren** (`tools/blender/build_storybook_chore_props.py`, Dateien in `assets/models/characters/props/`): `watering_can` (Ursprung = Griff), `broom` (Ursprung = Unterkante der
Borsten, Stiel nach oben), `mug`, `tea_cup`, `cake_plate` (Ursprung = Unterseite). Wie sie in der Hand liegen, steht in `GameConfig.passerby_prop_hold`; welche Tüte es in welchem Laden gibt, in `GameConfig.shop_bag_models`.
Regenschirm (seit dem Wetter): `umbrella` (Ursprung = Mitte des Holzgriffs, Stiel nach oben, Krücke nach vorn; eigene
Materialien „Schirmstoff“ und „Schirmspeichen“ – das Spiel färbt den Stoff je Passant aus `GameConfig.umbrella_colors` und
klappt Dach und Speichen beim Auf- und Zumachen zusammen). Er sitzt in der linken Hand (`GameConfig.umbrella_hold`, Haltung
`umbrella_wrist_offset`); eigenes Modell: gleiche Namen und Ursprung, sonst nichts zu tun. Bau einzeln:
`blender -b --factory-startup --python tools/blender/build_storybook_chore_props.py -- --only=umbrella`. Probe: `pose_probe -- umbrella`.
Alle Häufigkeiten: `GameConfig`, Abschnitte „Anwohner und Türen“, „Läden“, „Begegnungen“.

## Vorlagen zum Modellieren
Für jedes Möbelstück, jeden Haustyp, das Gassenende, die Eingangstreppe und (seit Etappe 5a)
den Lieferwagen, das Auto, das Fahrrad und einen Passanten gibt es eine
schlichte **Vorlage** als `.glb`-Datei – in echter Größe (1 Einheit = 1 Meter) und genau so
gelegen wie im Spiel. Darauf (oder daneben) modellierst du dein eigenes Modell; dann passt es
später ohne Verschieben oder Skalieren.

| Was            | Ordner                                   | Dateiname                     |
|----------------|------------------------------------------|-------------------------------|
| Möbel und Deko | `assets/models/templates/furniture/`     | Id des Möbelstücks, z. B. `armchair_velvet.glb` |
| Theken         | `assets/models/templates/furniture/`     | `counter_classic.glb`, `counter_country.glb` … |
| Einwürfe (Rückgabekasten) | `assets/models/templates/objects/` | `slot_dark_academia.glb` …      |
| Häuser         | `assets/models/templates/houses/`        | Haustyp, z. B. `pub.glb`      |
| Gassenende, Treppe | `assets/models/templates/world/`     | `alley_end.glb`, `entrance_steps.glb` |
| Straßenleben   | `assets/models/templates/street_life/`   | `delivery_van.glb`, `car.glb`, `cyclist.glb`, `passerby.glb` |

Der Ordner `templates` enthält eine leere Datei `.gdignore`: Godot zeigt ihn darum im
Dateisystem-Fenster nicht an und lädt die Vorlagen nicht ins Spiel. Du öffnest sie über den
Dateimanager: `~/Buecherei-Game/assets/models/templates/`.

**In Blender:**
1. **Datei → Importieren → glTF 2.0 (.glb/.gltf)** und die Vorlage wählen.
2. Nicht verschieben, drehen oder skalieren: Der Ursprung (Nullpunkt) ist derselbe wie im Spiel.
   Die Vorderseite zeigt in Blender nach **-Y** – das ist die Seite, die du in der
   **Vorderansicht** (Ziffernblock **1**) siehst. Der Boden liegt auf Höhe 0.
3. Dein Modell darüber bauen. Danach die Vorlage löschen (oder ausblenden und beim Export
   nur dein Modell auswählen).
4. **Datei → Exportieren → glTF 2.0**, Format **glTF Binary (.glb)**, Einstellung „+Y Up“ an
   lassen (Standard). Speichern in `~/Buecherei-Game/assets/models/` (nicht in `templates`).

**In Nomad Sculpt:** Über das Datei-Menü die `.glb` importieren, darauf modellieren, die
Vorlage löschen und als `.glb` exportieren. Danach die Datei nach `assets/models/` kopieren.

Die Vorlagen neu erzeugen (z. B. nach neuen Möbeln oder geänderten Haus-Maßen): In Godot die
Szene `scenes/world/tools/export_templates.tscn` öffnen und mit **F6** starten. Das Fenster
schließt sich nach ein paar Sekunden von selbst.

**Für Möbel:** Vorlage `templates/furniture/<id>.glb` nehmen (seit Etappe 6 ist sie eine Kopie
des echten Modells), Modell bauen, dann wie im Abschnitt „Ein Möbelstück durch ein eigenes Modell
ersetzen“ einsetzen. Weil die Vorlage genau so liegt wie die Szene, muss nichts verschoben werden.

## Außenwelt: Häuser, Gassenende und Eingangstreppe
Draußen besteht alles aus Platzhaltern, die du einzeln durch eigene Modelle ersetzen kannst.
Für alle gilt: Man legt in der Szene einen Kind-Knoten **„Model“** an (genau so geschrieben)
und zieht dein `.glb` hinein. Sobald es „Model“ gibt, verschwindet der Platzhalter; die
unsichtbare Kollision (damit man nicht hindurchläuft) bleibt.

### Wo steht was?
- `scenes/world/houses.tscn` – **alle Häuser**, jedes als eigener Knoten. Öffne die Szene mit
  Doppelklick: Du siehst alle Häuser und kannst jedes anklicken und verschieben. Sie sind in
  Gruppen sortiert: `LibraryRow` (Nachbarn der Bücherei), `Opposite` (gegenüber),
  `StraightEnd` (am geraden Straßenende: bis zur Grenze, das Eckhaus in der runden Kurve,
  die Häuser um die Kurve und in der Seitenstraße), `GateStreet` (am anderen Ende: die Häuser
  durch die sanfte Kurve, das Eckhaus innen in der Kurve, das Torhaus und die Häuser dahinter).
- `scenes/world/houses/` – die **Haustypen**. Jedes Haus in `houses.tscn` ist ein Exemplar
  eines dieser Typen. Gleiche Häuser nutzen dieselbe Szene (das spart Rechenleistung).
- `scenes/world/alley_end.tscn` – Mauer mit Tor am Ende der Gasse (mit Haus dahinter); auch am
  Ende der kleinen Gasse gegenüber (`scenes/world/opposite_alley.tscn`).
- `scenes/world/entrance_steps.tscn` – Podest mit Stufen vor der Ladentür.
- **Schatten draußen heller oder dunkler:** Ein sanftes Himmelslicht (Knoten `SkyFill` in
  `main.tscn`) hellt nur die Außenwelt auf, innen bleibt alles wie es ist. Stärke und Farbe
  stehen in `scripts/autoload/game_config.gd`: `outdoor_fill_energy` (0 = aus, 0,55 = jetzt,
  höher = hellere Schatten) und `outdoor_fill_color`.

### Die Haustypen und ihre Maße
Alle Häuser: **Ursprung unten in der Mitte der Vorderseite** (auf Gehweg-Höhe), die
**Vorderseite zeigt nach +Z** (im Editor die blaue Pfeilrichtung), das Haus reicht 8 m nach
hinten (-Z). Die Traufe ist die Unterkante des Dachs; darüber steigt das Dach 2 m bis zum
First, vorn und hinten steht es 20 cm über.

| Haustyp (Datei)      | Rolle                                        | Breite | Traufhöhe | Tiefe |
|----------------------|----------------------------------------------|--------|-----------|-------|
| `terrace_45.tscn`    | Reihenhaus, schmal                           | 4,5 m  | 6,4 m     | 8 m   |
| `terrace_50.tscn`    | Reihenhaus                                   | 5,0 m  | 6,9 m     | 8 m   |
| `terrace_55.tscn`    | Reihenhaus, breit                            | 5,5 m  | 7,2 m     | 8 m   |
| `terrace_60.tscn`    | Reihenhaus, sehr breit                       | 6,0 m  | 6,6 m     | 8 m   |
| `residential.tscn`   | Wohnhaus (gegenüber der Ladentür)            | 5,4 m  | 7,0 m     | 8 m   |
| `pub.tscn`           | Restaurant / Pub (erstes Haus hinter der Gasse, am Platz) | 5,6 m | 7,2 m | 8 m |
| `fashion_shop.tscn`  | Modegeschäft (direkt neben der Bücherei)     | 5,4 m  | 6,8 m     | 8 m   |
| `gatehouse.tscn`     | Torhaus mit Durchfahrt (am abbiegenden Ende, siehe unten) | 9,8 m | 9,4 m | 6 m |
| `corner_90.tscn`     | Eckhaus mit abgeschrägter Ecke in der runden 90°-Kurve (siehe unten) | 6,0 m | 6,8 m | 7 m |
| `corner_30.tscn`     | Eckhaus mit abgeschrägter Ecke in der sanften 30°-Kurve (siehe unten) | 6,0 m | 7,0 m | 8 m |

Die Kollision ist ein Kasten so groß wie Breite × Traufhöhe × Tiefe (bei den Eckhäusern ihr
Grundriss, beim Torhaus nur die beiden Pfeiler). Dein Modell darf darüber hinausragen (Dach,
Schornstein, Markise); unten sollte es die Grundfläche ausfüllen.

### Das Torhaus durch ein eigenes Modell ersetzen
Am abbiegenden Straßenende macht die Straße eine sanfte Kurve und läuft auf ein **Torhaus**
zu (man sieht es schon von der Ladentür aus): unten ein gemauerter Rundbogen über der
Fahrbahn, darüber ein Band für ein Schild, ein Obergeschoss in Fachwerk und eine Gaube mit
Sprossenfenster. Die Straße läuft durch den Bogen hindurch und biegt dahinter in einer Kurve
ab. Szene: `scenes/world/houses/gatehouse.tscn`,
Vorlage: `templates/houses/gatehouse.glb`.

**Wichtig: Dein Modell muss die Öffnung des Bogens frei lassen.** Die Straße darunter
(Fahrbahn, Bordsteine, schmale Gehwege) baut das Spiel selbst – dein Modell besteht nur aus
dem Haus um die Durchfahrt herum (Pfeiler, Bogen, Gewölbe innen, Obergeschoss, Dach).
Modelliere also keinen Boden in die Durchfahrt und nichts, was in die Öffnung hineinragt.

Maße (Ursprung unten in der Mitte der Vorderseite, Vorderseite +Z, wie bei allen Häusern):
- Gesamt: 9,8 m breit (genau so breit wie die Straße zwischen den Hausfronten), 6 m tief (von
  0 bis -6 m), Traufe 9,4 m, First 11,8 m.
- **Öffnung:** 6,5 m breit (von x = -3,25 bis +3,25), senkrecht bis 2,6 m hoch, darüber ein
  Halbkreis – der Scheitel liegt bei 5,85 m. Sie geht ganz durch (von vorn bis hinten).
  In der Vorlage siehst du die Öffnung genau so; lass die Wände der Durchfahrt (innen) an
  derselben Stelle, dann passt die Straße.
- Die beiden Pfeiler links und rechts (je 1,65 m breit) sind fest: Dort kann man nicht
  hindurchlaufen. Die Durchfahrt selbst ist frei; eine unsichtbare Grenze im Bogen hält die
  Spielfigur auf (sie bleibt knapp unter dem Bogen stehen).
- Das Torhaus steht mittig zwischen den Hausfronten, darum sind beide Pfeiler gleich breit
  zu sehen. Die Fahrbahn läuft darunter 25 cm aus der Mitte (die Gehwege sind verschieden
  breit) – das passt schon. Die Rückseite sieht man im Spiel nicht – dort darf dein Modell
  schlicht sein.

So geht's:
1. `scenes/world/houses/gatehouse.tscn` doppelklicken.
2. Dein `.glb` aus `assets/models/` auf den obersten Knoten `Gatehouse` ziehen und den neuen
   Knoten in **Model** umbenennen (**F2**). Nichts verschieben.
3. **Strg+S**. Der Platzhalter verschwindet, die Straße läuft durch deinen Bogen.
Ist dein Bogen breiter oder schmaler: Im Inspektor unter **Durchfahrt** die **Passage Width**
(lichte Breite) anpassen – die schmalen Gehwege unter dem Bogen und die Grenze passen sich
beim nächsten Start von selbst an. Änderst du Breite oder Tiefe des ganzen Torhauses (unter
**Maße**), stelle danach die Häuser neu auf (siehe „Häuser neu aufstellen“). Die Straße vor
dem Bogen (sanfte Kurve, Abstand zum Torhaus) und hinter dem Bogen (Kurve, Länge, Breite der
Gehwege) stellst du in `game_config.gd` ein (`gate_bend_offset`, `gate_bend_angle`,
`gate_bend_radius`, `gate_approach_length`, `gate_curve_radius`, `gate_curve_angle`,
`gate_road_before_curve`, `gate_road_after_curve`, `gate_sidewalk_width`).

### Die Eckhäuser (abgeschrägte Ecke) durch eigene Modelle ersetzen
Innen in beiden Straßenkurven steht ein **Eckhaus mit abgeschrägter Ecke**, wie die Bücherei –
gut geeignet für kleine Läden: In der Abschrägung sitzt eine Ladentür mit einem Schild
darüber. Jedes Eckhaus ist ein eigener Haustyp mit eigener Vorlage:

| Haustyp (Datei)   | Wo                                      | Vorlage                         |
|-------------------|-----------------------------------------|---------------------------------|
| `corner_90.tscn`  | runde 90°-Kurve am geraden Straßenende  | `templates/houses/corner_90.glb` |
| `corner_30.tscn`  | sanfte 30°-Kurve vor dem Torhaus        | `templates/houses/corner_30.glb` |

Grundriss (Ursprung unten in der Mitte der **Vorderseite**, Vorderseite +Z, die Ecke liegt
**rechts**, wenn du von vorn auf das Haus schaust):
- **corner_90:** Vorderseite 6,0 m (von x = -3 bis zur gedachten Ecke bei x = +3), dann
  rechtwinklig die Seitenfassade 7,0 m nach hinten. Die Ecke ist 2,2 m breit schräg
  abgeschnitten (sie beginnt 1,56 m vor der gedachten Ecke). Traufe 6,8 m, Walmdach oben flach.
  In der Straße zeigt die Vorderseite in die Seitenstraße, die Seitenfassade zur langen Straße.
- **corner_30:** Vorderseite 6,0 m, dann knickt die Front an der 2,2 m breiten Abschrägung
  um 30° nach hinten und läuft 5,0 m weiter (gemessen ab der gedachten Ecke). Hinten gerade,
  8 m tief, Traufe 7,0 m. In der Straße liegt die Vorderseite am Stück zum Torhaus, die
  Seitenfassade zur langen Straße.
- Beide Fassaden sind Straßenfassaden (mit Fenstern), die Rückseite sieht man nicht.

So geht's (wie bei allen Häusern): Szene doppelklicken, dein `.glb` auf den obersten Knoten
ziehen, in **Model** umbenennen (**F2**), nichts verschieben, **Strg+S**. Die Kollision ist der
Grundriss als Prisma und bleibt. Im Inspektor unter **Ecke** stehen Winkel, Breite der
Abschrägung und Länge der Seitenfassade; ändern sie sich, stelle die Häuser neu auf.

**Fenster in einer Seitenwand:** Wo eine Seitenwand frei zu sehen ist (z. B. das erste Haus
nach den zurückversetzten Häusern am Platz), bekommt das Haus Fenster darin – im Inspektor
unter **Aussehen → Side Windows** (0 = keine, -1 = links, 1 = rechts, 2 = beide).

### Stil-Modelle aus Blender (seit Etappe 4g)
Nach und nach bekommen die Häuser fertige Modelle im einheitlichen Stil (siehe
docs/STYLE_GUIDE.md). Sie werden nicht von Hand geklickt, sondern von einem Python-Script in
Blender gebaut – so bleiben alle Häuser gleich in Maßstab, Materialien und Detailgrad.
- **Anschauen in Blender:** `assets/models/source/houses/<typ>.blend` öffnen (z. B.
  `terrace_55.blend`). Oben im Kopf auf **Material-Vorschau** schalten (Taste **Z** →
  „Material Preview“), dann siehst du die Texturen und Farben wie im Spiel.
- **Im Spiel:** `assets/models/houses/<typ>.glb` liegt als Knoten **Model** in der
  Haustyp-Szene (z. B. `scenes/world/houses/terrace_55.tscn`). Farben je Haus wählst du wie
  bisher in `houses.tscn` (Wand-, Tür-, Akzentfarbe) – sie färben auch das Modell.
- **Neu bauen** (Terminal, im Projektordner):
  `blender -b --factory-startup --python tools/blender/build_houses.py -- terrace_55 --render`
  (ohne `--render` geht es schneller, dann ohne Kontrollbilder in `screenshots/blender/`;
  `--check` macht Prüfbilder rundherum, auf denen jede Rückseite pink leuchtet – pink wäre im
  Spiel ein Loch, durch das man hindurchsieht).
- **Texturen:** Alle Modelle teilen sich 20 selbst erzeugte, nahtlose Texturen
  (`assets/textures/style/house_albedo.png` und `house_normal.png`, je ein großes Bild mit
  4 × 5 Feldern). Neu erzeugen: `godot --headless -s res://scripts/tools/generate_style_textures.gd`.
  In Godot sind sie eine „Texturliste“ (Texture2DArray), darum zeigt Godot sie als ein Bild
  mit 20 Ebenen.
- **Änderungswünsche:** Die .blend-Datei ist zum Anschauen gedacht. Wünsche (z. B. „Tür
  grün statt blau“, „Markise länger“, anderer Ladenname) sagst du Claude – das Script baut
  das Haus dann neu, und es bleibt einheitlich. Farben je Haus kannst du jederzeit selbst in
  `houses.tscn` ändern. Möchtest du ein Haus ganz selbst modellieren, gilt der nächste
  Abschnitt („Alle Häuser eines Typs ersetzen“) – dann mit deinen eigenen Materialien.

### Pflanzen (seit Etappe 4g, Teil 4f) – alter Stil
> Seit dem Stil-Umbau (Etappe 4h) gelten die Pflanzen im Bilderbuch-Stil, siehe
> „Die Welt im Bilderbuch-Stil“ weiter unten. Dieser Abschnitt beschreibt den alten Stil (nur noch
> die Laternen-Hängekörbe nutzen ihn).
Alle Pflanzen der Außenwelt (Efeu, Blumenkästen, Hängekörbe, Kübel, Sträuße, Garten) baut
`tools/blender/style_plants.py`. Jedes Blatt ist eine gebogene Fläche mit einer echten
Blattform, jedes Blatt hängt an einem Stiel, jeder Stiel an einem Trieb – nichts schwebt.
- **Blatt- und Blütenbilder:** `assets/textures/plants/plant_albedo.png` (Farbe, Alpha =
  Form: was durchsichtig ist, wird weggeschnitten) und `plant_normal.png` (Adern als Relief),
  je 4 × 4 Felder: Efeublatt, Laubblatt, schmales Blatt (Olive, Lavendel), Geranienblatt,
  Funkienblatt, Buchs-Zweig, Laubzweig, Farnwedel, Gras, Blüten (Geranie, Hortensie,
  Petunie, Margerite, Blütenblatt), Lavendelähre, Rinde. Neu erzeugen:
  `godot --headless -s res://scripts/tools/generate_plant_textures.gd`.
  **Eigene Bilder:** Du kannst ein Feld in einem Malprogramm ersetzen (gleiche Größe 512 × 512,
  Stielansatz unten in der Mitte, Blüten mittig, Hintergrund durchsichtig). Achtung: Ein neuer
  Lauf des Scripts überschreibt die Bilder – sag Claude Bescheid, dann wird das Script
  angepasst.
- **Material:** `assets/materials/plant_style.tres` (Shader `plant_style.gdshader`): beide
  Seiten sichtbar, Licht scheint leicht durch die Blätter (**Translucency Layers**), in der
  Ferne bleiben Blätter dicht. Rauheit je Feld: **Roughness Layers**.
- **Töpfe und Gruppen:** Töpfe gibt es in vier Größen (`POT_SIZES`: small, medium, large,
  xl). `pot_cluster` stellt 1–3 verschieden große Töpfe dicht nebeneinander an eine Wand
  (groß hinten, kleiner davor) – so stehen sie an der Straße und in den Gassen.
- **Hängekörbe:** drei Arten (`style_parts.BASKET_VARIANTS`): „summer“ (Drahtkorb mit
  Kokosmatte, Geranien, Lobelien, Petunien, Efeu), „fuchsia“ (Weidenkorb, Fuchsien hängen in
  Bögen über) und „cascade“ (grüne Schale, Petunien-Wasserfall). `hanging_basket(...,
  variant="fuchsia")` wählt die Art.
- **Efeu über die ganze Wand:** In `build_street.py` bei `SPECIAL` für ein Haus
  `ivy_cover=True` eintragen (bisher: GateStreet/Bend1, das hohe Steinhaus am Platz beim Pub).
- **Anschauen ohne Spiel:** `blender -b --factory-startup --python tools/blender/plant_showcase.py`
  stellt alle Pflanzen nebeneinander auf und macht Bilder nach `screenshots/blender/plants/`.
- **Prüfen:** `blender -b --factory-startup --python tools/blender/geo_check.py` sucht in allen
  fertigen Modellen schwebende Teile und Blätter, die in Wänden, Töpfen oder Kästen stecken
  (mit `-- --source` nennt es zu jedem Fund die Programmzeile).

### Schilder selbst gestalten (seit Etappe 4g)
Alle Schilder an den Stil-Häusern sind **Bilder** (PNG) – du kannst sie selbst malen oder
gestalten (z. B. in Krita, GIMP, Procreate oder auf Papier und eingescannt). Für jedes Schild
gibt es ein Startbild, das genau so groß ist, wie es sein muss:

| Bild (`assets/textures/signs/`) | Wo | Größe am Haus | Startbild (Pixel) |
|---|---|---|---|
| `fashion_shop_fascia.png` | Ladenschild des Modegeschäfts | 4,66 × 0,50 m | 2048 × 219 |
| `fashion_shop_hanging.png` | Ausleger-Schild (beide Seiten gleich, oben Bogen) | 0,60 × 0,56 m | 512 × 478 |
| `fashion_shop_chalkboard.png` | Kreidetafel vor dem Modegeschäft (beide Seiten) | 0,42 × 0,70 m | 360 × 600 |
| `fashion_shop_open.png` | „Geöffnet“-Kärtchen in der Tür | 0,26 × 0,11 m | 360 × 152 |
| `flower_shop_fascia.png` | Schild des Blumenladens | 4,4 × 0,40 m | 2048 × 185 |
| `flower_shop_chalkboard.png` | Kreidetafel vor dem Blumenladen | 0,42 × 0,70 m | 360 × 600 |
| `flower_shop_hanging.png` | Hängeschild am Blumenladen | 0,60 × 0,56 m | 512 × 478 |
| `pub_fascia.png` | Schild des Pubs („The Ink & Ivy“, ganze Breite zwischen den Pilastern) | 4,92 × 0,57 m | 2048 × 239 |
| `pub_chalkboard.png` | Kreidetafel vor dem Pub | 0,42 × 0,70 m | 360 × 600 |
| `corner_90_fascia.png` | Schild der Teestube (Eckhaus am geraden Ende, über dem Schaufenster) | 2,4 × 0,6 m | 768 × 192 |
| `gatehouse_fascia.png` | Schildband am Torhaus („Alte Torgasse“) | 4,6 × 0,42 m | 2048 × 187 |
| `pub_hanging.png` | Rundes Hängeschild am Pub | 0,60 × 0,56 m (rund) | 512 × 478 |
| `corner_90_hanging.png` | Teekannen-Hängeschild der Teestube | 0,60 × 0,56 m | 512 × 478 |
| `bakery_shop_fascia.png` | Schild der Bäckerei (rechts neben dem Blumenladen) | 3,7 × 0,40 m | 2048 × 224 |
| `bakery_shop_chalkboard.png` | Kreidetafel vor der Bäckerei | 0,42 × 0,70 m | 360 × 600 |
| `corner_30_fascia.png` | Schild „Wolle & Stoff“ (Eckhaus vor dem Torhaus, zweimal: über jedem Schaufenster) | 2,4 × 0,6 m | 768 × 192 |
| `corner_30_hanging.png` | Hängeschild des Wolleladens | 0,60 × 0,56 m | 512 × 478 |
| `corner_30_chalkboard.png` | Kreidetafel vor dem Wolleladen | 0,42 × 0,70 m | 360 × 600 |
| `library_fascia.png` | Schild der Bücherei über den Fenstern (vorn und an der Gasse) | 3,6 × 0,52 m | 2048 × 296 |
| `library_door.png` | Schild der Bücherei über der Tür | 2,99 × 0,52 m | 1536 × 267 |

So geht's:
1. Das Startbild öffnen und darüber malen – oder ein neues Bild im **gleichen
   Seitenverhältnis** anlegen (gern größer, z. B. doppelt so viele Pixel, dann wird es schärfer).
2. Unter **genau demselben Namen** in `assets/textures/signs/` speichern (das alte ersetzen).
3. Godot öffnen – das Bild wird von selbst neu geladen und hängt sofort am Haus.
- Beim Ausleger-Schild ist oben ein Bogen: Was im Bild außerhalb des Bogens liegt (die grauen
  Ecken oben), sieht man nicht. Das Bild erscheint auf beiden Seiten lesbar.
- Deine Bilder werden **nie** überschrieben, auch nicht, wenn Claude das Haus neu baut. Nur
  wenn ein Bild fehlt, legt das Bau-Script wieder ein Startbild an.
- Etwas glänzender oder matter: das Material in `assets/materials/signs/` anklicken, im
  Inspektor **Roughness** (0 = glänzend, 1 = matt).

### Jedes Haus einzeln (seit Etappe 4g, Teil 2b) – alter Stil
> Seit dem Stil-Umbau baut `build_storybook_street.py` alle Wohnhäuser neu (siehe „Die Welt im
> Bilderbuch-Stil“); `build_street.py` liefert nur noch die Beschreibungen.
Jedes Reihenhaus und das Wohnhaus hat ein **eigenes Modell**:
`assets/models/houses/street/<Gruppe>_<Name>.glb` (z. B. `Opposite_Opposite1_3.glb`). In
`houses.tscn` steht es beim Haus unter **Dieses Haus → Unique Model** (leer = Modell des
Haustyps). Die ganze Straße zum Anschauen in Blender: `assets/models/source/street.blend`.
- Gebaut werden sie mit `blender -b --factory-startup --python tools/blender/build_street.py`.
  Welche Häuser etwas Besonderes haben (Fachwerk, Vorgarten, Balkon …), steht oben im Script
  unter `SPECIAL`; alle anderen mischt der Zufall – bei jedem Bau gleich.
- **Farben** stehen weiter je Haus in `houses.tscn`: Wall Color (Wand), Door Color (Fenster
  und Tür), Accent Color (Läden, Blumenkästen). Das Wandmaterial ist „As Built“ (wie gebaut).
- **Selbst nachbearbeiten:** Jedes Haus ist eine eigene Datei. In Blender
  **Datei → Importieren → glTF 2.0** und z. B. `assets/models/houses/street/Opposite_Opposite1_3.glb`
  wählen (oder die ganze Straße in `assets/models/source/street.blend` anschauen). Nach dem
  Bearbeiten **Datei → Exportieren → glTF 2.0**, Format „glTF Binary“, unter **demselben Namen**
  speichern. Die Materialnamen „house“ und „glass“ bitte lassen – dann bleiben Texturen und
  Farben aus dem Spiel. Deine Datei wird beim nächsten Bau erkannt und **nicht überschrieben**
  (Hinweis „selbst bearbeitet“). Soll Claude sie wieder neu bauen: Datei löschen.
- **Glas:** Fenster der Wohnhäuser rau und leicht milchig (Material
  `assets/materials/house_glass.tres`: **Blur** = wie unscharf, **Spread** = wie weit verwischt,
  **Milkiness** = wie milchig); Schaufenster klar (`house_glass_clear.tres`).
- **Straße und Gehweg:** Materialien `assets/materials/cobblestone.tres` (Fahrbahn),
  `sidewalk.tres` (Gehweg, Platz, Gassen), `curb_stone.tres` (Bordstein, Treppe). Im Inspektor:
  **Layer** (welche Stil-Textur), **Tile Size** (Größe in Metern), **Tint** (Farbe).
  Abflussdeckel: Knoten `Outside/Street` → **Drain Spacing** (Abstand).
- Achtung: Stellst du die Häuser neu auf (`generate_houses.tscn`), danach `build_street.py`
  noch einmal laufen lassen – sonst zeigen die Häuser wieder ihr Typ-Modell.

### Wandmaterial je Haus (seit Etappe 4g)
Bei den Stil-Häusern wählst du für jedes Haus in `houses.tscn` im Inspektor unter
**Dieses Haus → Wall Material**: *Auto* (Standard: rote und braune Wandfarben werden
Backstein, helle Farben Putz, jedes dritte Rauputz), *As Built* (wie gebaut), *Brick*
(Backstein), *Stone* (Sandstein), *Render* (glatter Putz), *Roughcast* (Rauputz). Die
**Wall Color** färbt das Material – ein heller Ton auf Backstein ergibt gestrichenen Backstein.

### Bücherei-Fassade, Gassen und Laternen (seit Etappe 4g)
> Fassade der Bücherei und Gassen sind seit dem Stil-Umbau neu (`build_storybook_alleys.py`, siehe
> „Die Welt im Bilderbuch-Stil“), die Fassade seit Etappe 6b ein Baukasten (siehe nächster Abschnitt).
> Laternen und Bank wie hier.
- **Gassen:** `assets/models/world/alley_library.glb` und `alley_opposite.glb`. Neu bauen:
  erst `godot --headless --path . res://scenes/tools/export_layout.tscn` (schreibt die Lage
  nach `assets/models/source/layout.json`), dann
  `blender -b --factory-startup --python tools/blender/build_alleys.py`. Länge der Gasse und
  Größe des Gartens: `alley_depth`, `alley_garden_depth`, `alley_garden_extra_width`,
  Höhe der Hauswände `alley_wall_height` in `game_config.gd`.
- **Laternen:** Laternenmast `assets/models/props/street_lamp.glb`, Stellen am Knoten
  `Outside/Street` (**Lamp Positions**, x-Werte auf der Bücherei-Seite), Abflussdeckel
  ebenda (**Drain Spacing**). Hängende Laterne am Wandarm:
  `assets/models/props/wall_street_lantern.glb` (Ursprung = Befestigung an der Wand, +Z von der
  Wand weg); welche Häuser eine haben, steht in `tools/blender/build_street.py` unter
  `LANTERNS`, den Platz trägt das Script je Haus in `houses.tscn` ein (**Lanterns**).
  Neu bauen: `blender -b --factory-startup --python tools/blender/build_props.py -- street_lamp wall_street_lantern`.
- **Laternen selbst nachmodellieren:** In Blender `assets/models/source/props/storybook_lamps.blend`
  öffnen (oder **Datei → Importieren → glTF 2.0** und die
  .glb wählen), bearbeiten, dann **Datei → Exportieren → glTF 2.0**, Format „glTF Binary“, unter
  demselben Namen nach `assets/models/props/` speichern. Ursprung und Größe beibehalten
  (Mast: Fuß auf dem Boden; Wandlaterne: Wandplatte im Ursprung). Deine Datei wird beim
  nächsten Bau erkannt und nicht überschrieben.
- **Bank im Garten:** Die Sitzplätze baut `Alley` (Knoten `Outside/Alley/Bench`, Winkel und
  Höhe oben im Script `scripts/world/alley.gd`); Passanten setzen sich nur auf die Plätze, die
  vom Weg aus erreichbar sind. Eigene Passanten-Figuren brauchen dafür eine Animation „Sit“
  (Gesäß auf 0,45 m).
- **Kleine Gasse gegenüber:** Boden `assets/materials/alley_setts.tres` (großes Kopfsteinpflaster,
  **Tile Size** = Größe der Steine).


### Fassade der Bücherei als Baukasten (seit Etappe 6b)
Die Fassade besteht aus Teilen, die man in der App „Fassade“ frei kombiniert. Alle Teile liegen in
`assets/models/facade/` (Quellen in `assets/models/source/facade/`), in **Raumkoordinaten** (wie der
Laden: Ladenboden y = 0, Gehweg 0,5 m tiefer):
- `core.glb` – Dach, Gesimse, Schildbänder, Laternen und die Ankerpunkte (leere Knoten
  `Anchor_awning_…`, `Anchor_box_…`, `Anchor_basket_…`), an die Markisen, Blumenkästen und Ampeln kommen.
- `ground_*.glb` – Erdgeschoss (Holzverkleidung bzw. Naturstein, mit Montageplatte für den Einwurf).
- `upper_*.glb` – Obergeschoss mit Fenstern (Bogen, Sprossen, Erker; Erker mit eigenen Kasten-Ankern).
- `awning_*.glb`, `box_*.glb`, `basket_*.glb` – einzelne Teile, Ursprung am Ankerpunkt, +Z von der Wand
  weg; Kästen und Ampeln haben Pflanzplätze (`FacadeSpot_box_…`, `FacadeSpot_basket_…`).
- `door_*.glb` – Türblatt in Scharnier-Koordinaten (Drehachse bei x = 0, Blatt nach -x, draußen -z).

Flächen mit diesen Materialnamen färbt bzw. ersetzt das Spiel nach der Wahl: `facade_paint` (+
`facade_paint_dark`) = Anstrich unten, `facade_frame` = Fensterrahmen, `facade_door` = Türfarbe,
`facade_upper_wall` = Wand oben, `facade_stone` = Naturstein unten, `facade_awning` = Markisenstoff,
`facade_quoin` = Ecksteine (bei Holz ausgeblendet). Ein eigenes Teil (z. B. eine eigene Tür) braucht nur
diese Materialnamen dort, wo die Farbe wechseln soll.

**Neue Wahl (ohne Code):** ein Datenblatt in `data/facade/` kopieren (`FacadeOption`): `id`,
`display_name`, `category` (ground, ground_color, upper, window, frame_color, awning, fabric, door,
door_color, box, box_plant, basket, basket_plant, fullness), `order`, `price` und je nach Art
`scene_path` (Modell), `material` (Wand oben, Stein, Stoff), `color` (Farben), `plants` (Szenen-Namen aus
`scenes/world/plants/`), `group` (gleiche Gruppe = eine Kachel mit Farbtupfern) oder `amount` (Fülle).
Die mitgelieferten Datenblätter schreibt `tools/blender/facade_options.py`; ändert man eines in Godot,
überschreibt das Script es nicht mehr. Teile neu bauen:
`blender -b --factory-startup --python tools/blender/build_storybook_facade.py -- [teile]`, danach
Godot einmal öffnen (Import).

**Seit Etappe 6c** baut das Spiel Mauer, Obergeschoss, Fenster und Türen selbst – aus einem Umriss je
Öffnung, damit Wandausschnitt, Rahmen, Glas, Fensterbank und Vorhang innen und außen genau
zusammenpassen. Aus Blender kommen nur noch Kern (Dach, Gesimse, Schildbalken), die Holz-Erdgeschosse,
Türblätter, Markisen, Kästen, Ampeln und die Deko vor der Tür (`deco_*.glb`).
- **Kategorien jetzt:** wall (Mauerwerk), quoins (Ecksteine), ground (Erdgeschoss), ground_color,
  fascia (Schildbalken), window_ground (Schaufenster), window (Fenster oben), frame_color, door,
  door_lights (Fenster um die Tür), door_color, awning, fabric, box, basket, plants (Mischung), fullness,
  deco_steps / deco_walk / deco_seat (Deko vor der Bücherei: Treppe, Gehweg, Sitzplatz – jeder Bereich hat einen
  festen, freien Platz; das Schild ist seit Etappe 6f vorerst entfernt).
- **Frei oder gesperrt:** Häkchen **Unlocked** im Datenblatt. Gesperrte Varianten zeigt die App grau mit
  Schloss; später schaltet die Geschichte sie frei. Zum Ausprobieren schaltet **F11** alles frei.
- **Fensterformen** (window, window_ground): **Shape** (rect, arch, chamfer = oben abgeschrägte Ecken; „round“ gibt
  es seit Etappe 6f nicht mehr in der Auswahl), **Opening** (Breite × Höhe in Metern), **Bottom** (Höhe der
  Unterkante), **Rise** (Bogenhöhe bzw. Länge der Schräge), **Muntins** (Sprossen: Spalten × Reihen), **Pattern**
  (Sprossenbild: grid = Raster, transom = Kämpfer mit kleinen Scheiben oben, tripartite = große Mittelscheibe mit
  schmalen Seitenfeldern), **Bay Depth** (> 0 = Erker so tief). Ein neues Fenster ist nur ein neues Datenblatt;
  bitte unten gerade lassen, damit die Fensterbank über die ganze Breite reicht.
- **Türen:** **Shape** arch = Rundbogen über die ganze Breite (Mauer passt sich an); door_lights mit
  **Side Width** (Seitenlichter) und **Transom** (Oberlicht-Höhe).
- **Verwitterung:** **Weather** (0–1) bei Mauer/Anstrichen – 1 = alter Backstein mit Putzresten,
  Rissen und fehlenden Steinen, bei Farben blätternder Lack.
- **Pflanzen-Mischungen** (plants): **Plants** = Blumen der Kästen (abwechselnd), **Rim Plants** =
  Ranken über den Rand, **Basket Plants** = Ampeln (Szenen-Namen aus `scenes/world/plants/`).
- **Kreidetafel vor der Tür:** seit Etappe 6f vorerst entfernt; das Bild `assets/textures/signs/library_chalkboard.png`
  bleibt gespeichert, falls der Aufsteller zurückkommt.

**Vorhänge und Gardinen (seit Etappe 6c):** Möbel-Datenblätter `data/furniture/curtain_*.tres`
(Platzierung **Fenster**, Unterkategorie Textilien) mit der Szene `scenes/furniture/curtain_*.tscn`;
der Knoten **Model** trägt das Script `WindowCurtain` (Stil Gardine, Schals, Scheibengardine,
gebunden; Material **Fabric** und **Rod Material**). Die Form rechnet das Script aus dem Fenster aus,
an dem der Vorhang hängt. Farben: Farbvarianten färben das Material „fabric“ (Stoffe in
`assets/materials/furniture/curtains/`).
### Modegeschäft im Bilderbuch-Stil selbst weiterbauen (seit Etappe 4h)
Das Modegeschäft „Zwirn und Zwirbel“ ist ein eigenes Modell aus vielen Einzelteilen – jedes ein
geschlossener Körper, den du in Blender wie gewohnt umformen kannst.
- **Öffnen:** `assets/models/source/houses/fashion_shop_storybook.blend` in Blender. Rechts oben
  im **Outliner** liegen die Sammlungen (Mauern, Dach, Fenster, Laden, Innen, Pflanzen, Deko,
  Licht, Kollision). Taste **Z → Rendered** zeigt Licht und Farben, **Tab** bearbeitet das
  angeklickte Teil. Die weichen Kanten sind ein Modifikator („Weiche Kanten“, Schraubenschlüssel-
  Reiter rechts) – Breite dort einstellbar.
- **Speichern** mit **Strg+S** (Datei behalten, nicht umbenennen).
- **Ins Spiel bringen** (Terminal, im Projektordner):
  `blender -b assets/models/source/houses/fashion_shop_storybook.blend --python tools/blender/export_storybook.py`
  – schreibt `assets/models/houses/fashion_shop.glb`; Godot übernimmt es beim nächsten Öffnen.
  Neue Teile mit einem vorhandenen Material sehen im Spiel genauso aus; neue Materialien zeigen
  ihre Grundfarbe.
- **Kollision:** Feste Dinge vor dem Laden (Buchs, Kübel, Olivenbaum, Tafel) haben je einen
  Kasten in der Sammlung „Kollision (Spiel)“ (Name endet auf `-colonly`). Verschiebst du ein
  Teil, den Kasten mitverschieben – dann gehen Spielfigur und Passanten richtig darum herum.
- **Geschützt:** Hast du die Datei bearbeitet, überschreibt Claudes Bau-Script
  (`build_storybook_shop.py`) sie nicht mehr (es erkennt das am Fingerabdruck in
  `fashion_shop_storybook.stamp`).
- **Farben und Oberflächen im Spiel** stehen in `assets/materials/storybook/` (ein Material je
  Blender-Material, Shader `assets/shaders/storybook.gdshader`): z. B. `lack_taubenblau.tres`
  anklicken → Inspektor → **Shader Parameters → Base Color**. Achtung: Ein Neubau durch
  Claude schreibt diese Dateien neu – dauerhafte Wünsche lieber sagen.
- **Schilder sind deine Bilder** (wie früher): Ladenschild `fashion_shop_fascia.png`, Ausleger-Schild
  `fashion_shop_hanging.png`, Kreidetafel `fashion_shop_chalkboard.png`, Kärtchen in der Tür
  `fashion_shop_open.png` (alle in `assets/textures/signs/`). Bild austauschen (gleicher Name, am
  besten gleiche Pixelgröße) – fertig, nichts neu bauen. Beim Pub genauso: `pub_fascia.png`,
  `pub_hanging.png` (rundes Hängeschild), `pub_chalkboard.png`.
- **Pub „The Ink & Ivy“** genauso: `assets/models/source/houses/pub_storybook.blend` öffnen,
  bearbeiten, speichern, ins Spiel bringen mit
  `blender -b assets/models/source/houses/pub_storybook.blend --python tools/blender/export_storybook.py`.
- **Weitere Häuser** genauso (je eine .blend in `assets/models/source/houses/`, gleicher Befehl):
  | Haus | .blend | Spiel-Datei | Bau-Script |
  |---|---|---|---|
  | Bäckerei | `bakery_storybook.blend` | `bakery.glb` | `build_storybook_bakery.py` |
  | Blumenladen | `flower_shop_storybook.blend` | `flower_shop.glb` | `build_storybook_flowers.py` |
  | Teeladen (Eckhaus am geraden Ende) | `tea_shop_storybook.blend` | `tea_shop.glb` | `build_storybook_tea.py` |
  | Wolleladen (Eckhaus vor dem Torhaus) | `wool_shop_storybook.blend` | `wool_shop.glb` | `build_storybook_wool.py` |
  | Torhaus | `gatehouse_storybook.blend` | `gatehouse.glb` | `build_storybook_gatehouse.py` |
  Ihre Schilder sind die Bilder aus der Tabelle oben (`bakery_shop_*`, `flower_shop_*`,
  `corner_90_*`, `corner_30_*`, `gatehouse_fascia.png` = Schildband „Alte Torgasse“).
- **Markisen** (Bäckerei, Modegeschäft) sind ein Stück Stoff aus Blenders Stoffsimulation, mit
  Dicke. Im Spiel schwingen sie leicht im Wind: Stärke im Material `markisenstoff.tres` bzw.
  `markisenstoff_rot.tres` → **Shader Parameters → Wind Strength** (0 = still). Wie frei jede
  Stelle schwingt, steht in der Vertex-Farbe (Alpha) – am Kasten und an der Stange fest.
- Pflanzen sind an allen Bilderbuch-Häusern vorerst weggelassen; Töpfe, Kübel, Blumenkästen und
  Blumenampeln (mit Erde) stehen schon da.
- **Laternen** (Straßenlaterne und hängende Laterne an den Häusern, gleicher Kopf wie die
  Wandlaternen) liegen zum Weiterbauen in `assets/models/source/props/storybook_lamps.blend`;
  neu bauen: `blender -b --factory-startup --python tools/blender/build_storybook_lamps.py`.

### Alle Häuser eines Typs ersetzen
1. Im Dateisystem-Fenster `scenes/world/houses/` öffnen und den Haustyp doppelklicken
   (z. B. `pub.tscn`).
2. Dein `.glb` aus `assets/models/` auf den obersten Knoten ziehen. Es erscheint als Kind.
3. Den neuen Knoten umbenennen in **Model** (Rechtsklick → Umbenennen oder **F2**).
4. Nichts verschieben – wenn du auf der Vorlage modelliert hast, sitzt es schon richtig.
5. **Strg+S**. Alle Häuser dieses Typs zeigen jetzt dein Modell (auch in `houses.tscn`).

### Nur ein einzelnes Haus ersetzen
1. Den Haustyp duplizieren: Im Dateisystem-Fenster Rechtsklick auf z. B. `terrace_50.tscn` →
   **Duplizieren…** → neuer Name, z. B. `my_bakery.tscn`.
2. Die neue Szene öffnen und dein Modell wie oben als **Model** einsetzen. Passen die Maße
   nicht ganz, im Inspektor beim obersten Knoten unter **Maße** Breite, Tiefe und Traufhöhe
   an dein Modell anpassen (die Kollision passt sich an). **Strg+S**.
3. `scenes/world/houses.tscn` öffnen und das Haus anklicken, das ersetzt werden soll.
   Im Inspektor unter **Transform** Rechtsklick auf **Position** → **Kopieren**.
4. Deine neue Szene aus dem Dateisystem auf dieselbe Gruppe im Szenenbaum ziehen (z. B.
   `Opposite`). Beim neuen Knoten Rechtsklick auf **Position** → **Einfügen**; genauso
   **Rotation** übernehmen.
5. Das alte Haus anklicken und mit **Entf** löschen. **Strg+S**.
Tipp: Auch die Farben eines einzelnen Hauses lassen sich so ändern – Haus anklicken, im
Inspektor unter **Dieses Haus** Wand-, Tür- und Akzentfarbe wählen.

### Häuser neu aufstellen
Die Lage der Häuser wurde einmal aus der Straße berechnet und fest in `houses.tscn`
geschrieben. Änderst du in `game_config.gd` etwas an der Straße (Breiten, gerades Ende,
Grenze und Kurve dahinter, sanfte Kurve und Torhaus, die Eckhäuser `straight_corner_house` /
`gate_corner_house`,
Haustypen der Nachbarn in `neighbor_house_types` / `alley_house_types`, das Haus gegenüber
in `opposite_feature_house`, die Reihenhaus-Typen in `terrace_house_types`), stelle die
Häuser neu auf:
1. Godot: `scenes/world/tools/generate_houses.tscn` öffnen und mit **F6** starten.
2. Das Fenster schließt sich von selbst; unten in der Ausgabe steht „Häuser neu erzeugt“.
3. Fragt Godot, ob `houses.tscn` neu geladen werden soll: **Neu laden**.
**Achtung:** Dabei werden eigene Änderungen in `houses.tscn` (verschobene, getauschte oder
umgefärbte Häuser) überschrieben. Eigene Modelle in den Haustyp-Szenen bleiben erhalten.

### Gassenende ersetzen
Szene `scenes/world/alley_end.tscn`. **Ursprung** unten in der Mitte der Gasse an ihrem Ende,
die **Vorderseite zeigt in die Gasse (-Z)**, also zur Spielfigur hin. Die Mauer ist 3,4 m breit
(Gassenbreite 2,8 m + je 0,3 m), 2,6 m hoch und 0,3 m dick (sie liegt von 0 bis +0,3 m hinter
dem Ursprung). Ein eigenes Model ersetzt Mauer, Tor **und** das Haus dahinter – dein Modell
darf also gern auch eine Hauswand dahinter zeigen. Die feste Mauer-Kollision bleibt.
Vorlage: `templates/world/alley_end.glb` (ohne das Haus dahinter).
Dieselbe Szene schließt auch die **kleine Gasse gegenüber** ab (1,8 m breit, die Mauer dort ist
also 2,4 m breit; das Spiel stellt die Breite über **Width** ein). Soll sie anders aussehen
als die große Gasse: Szene duplizieren (z. B. `small_alley_end.tscn`), dort dein Modell
einsetzen, dann in der Hauptszene den Knoten `Outside/OppositeAlley` anklicken und im
Inspektor bei **End Scene** die neue Szene hineinziehen.

### Eingangstreppe ersetzen
Szene `scenes/world/entrance_steps.tscn`. **Ursprung** außen auf der Hauswand in der Mitte der
Tür, auf Höhe des Ladenbodens; **+Z zeigt von der Wand weg nach draußen**. Die Treppe ist so
breit wie die schräge Wand (2,99 m) und reicht 1,54 m nach vorn (Podest 0,7 m + drei Stufen à
0,28 m; an den Seiten je drei Stufen à 0,2 m). Sie geht vom Ladenboden (0) 0,5 m hinunter bis
zum Gehweg (-0,5 m), vier gleich hohe Absätze à 12,5 cm. Die unsichtbare Rampe zum Laufen
bleibt; dein Modell sollte deshalb ungefähr diese Form haben.
Vorlage: `templates/world/entrance_steps.glb`.

## Die Welt im Bilderbuch-Stil (Stil-Umbau, Etappe 4h)
Alle Häuser, die Bücherei von außen, die Gassen, der Boden und die Pflanzen sind im Bilderbuch-Stil
neu gebaut – jedes Teil ein geschlossener Körper mit weichen Kanten, damit du alles in Blender oder
Nomad Sculpt nachmodellieren kannst.

### Wo liegt was?
| Was | Spiel-Datei | Zum Nachmodellieren | Bau-Script (`tools/blender/`) |
|---|---|---|---|
| 29 Wohn- und Kulissenhäuser | `assets/models/houses/storybook/<Gruppe>_<Name>.glb` | `assets/models/source/houses/storybook/<Gruppe>_<Name>.blend` | `build_storybook_street.py` (Bauteile `storybook_houses.py`) |
| Läden, Pub, Torhaus | `assets/models/houses/<name>.glb` | `assets/models/source/houses/<name>_storybook.blend` | `build_storybook_<haus>.py` |
| Bücherei außen (Baukasten, seit 6b) | `assets/models/facade/*.glb` | `assets/models/source/facade/*.blend` | `build_storybook_facade.py` |
| Gassen | `assets/models/world/alley_library.glb`, `alley_opposite.glb` | `assets/models/source/alleys_storybook.blend` | `build_storybook_alleys.py` |
| Pflanzen | `assets/models/plants/<id>.glb` + Szene `scenes/world/plants/<id>.tscn` | `assets/models/source/plants/<id>.blend` | `build_storybook_plants.py` (Formen `storybook_greenery.py`) |
| Abflussdeckel | `assets/models/props/drain_grate.glb` | `assets/models/source/props/storybook_props.blend` | `build_storybook_props.py` |
| Boden (Pflaster, Platten, Bordstein) | Materialien `assets/materials/cobblestone.tres`, `sidewalk.tres`, `curb_stone.tres`, `alley_setts.tres` | – | Shader `assets/shaders/storybook_ground.gdshader` |

### Ein Haus selbst umbauen
1. Die .blend des Hauses in Blender öffnen (Tabelle oben). Rechts im **Outliner** liegen die Teile in
   Sammlungen (Mauern, Dach, Fenster, Tür, Räume, Kästen und Beete, Deko, Pflanzplätze).
2. Teile umformen, verschieben, neue hinzufügen; **Strg+S**.
3. Ins Spiel bringen (Terminal im Projektordner):
   `blender -b assets/models/source/houses/storybook/Opposite_Opposite1_3.blend --python tools/blender/export_storybook.py`
   (bei Läden und Pub genauso mit ihrer .blend). Godot übernimmt die neue .glb beim nächsten Öffnen.
4. Deine .blend wird nie überschrieben (das Bau-Script erkennt sie am Fingerabdruck in der .stamp-Datei).

**Ganz eigenes Haus-Modell:** In `scenes/world/houses.tscn` das Haus anklicken → Inspektor → **Dieses
Haus → Unique Model** → deine .glb wählen (Ursprung unten in der Mitte der Vorderseite, Vorderseite +Z,
Maße wie der Haustyp, siehe „Die Haustypen und ihre Maße“). Willst du dort Pflanzen haben: leere Objekte
„PlantSpot_<art>_<n>“ mit den Eigenschaften `kind`, `width`, `depth`, `height` (Blender: Objekt-Eigenschaften
→ Benutzerdefiniert) ins Modell legen und mit „Benutzerdefinierte Eigenschaften“ exportieren.

### Pflanzen (Bilderbuch-Stil)
- **So kommen Pflanzen in die Welt:** Die Modelle enthalten leere **Pflanzplätze** („PlantSpot_…“). Beim
  Start sucht der Knoten `Outside/Greenery` (Script `scripts/world/greenery.gd`) alle Plätze und setzt
  passende Pflanzen-Szenen aus `scenes/world/plants/` darauf – gleiche Pflanzen werden für die Leistung
  gebündelt gezeichnet. Arten der Plätze:
  | Art | Wo | Ursprung der Pflanze |
  |---|---|---|
  | `box` | Blumenkästen an Fenstern (mehrere 30-cm-Stücke nebeneinander) | Erde in der Kastenmitte |
  | `potfill` | in vorhandenen Töpfen und Eimern (Läden, Blumenladen innen) | Erde in der Topfmitte (skaliert nach Topfgröße) |
  | `basket` | Blumenampeln | Erde im Ampeltopf |
  | `pot` | Kübel mit Pflanze vor Haustüren | Boden (Topf ist Teil der Pflanze) |
  | `climber` | Kletterpflanzen an Hauswänden, Torhaus, Gassen | Fuß an der Wand, Wand bei z = 0, Pflanze davor (+Z) |
  | `bed`, `hedge` | Beete in Vorgärten und im Garten, Hecke hinter dem Zaun | Boden |
  | `tree`, `tubtree` | Baum im Garten, Bäumchen im Kübel auf dem Platz | Boden |
- **Eigene Pflanze:** In Blender modellieren (Vorlage in echter Größe: `assets/models/templates/plants/<art>.glb`,
  Vorderseite +Z bzw. in Blender -Y), als .glb nach `assets/models/plants/` exportieren. Dann in Godot eine
  vorhandene Szene aus `scenes/world/plants/` duplizieren (Rechtsklick → **Duplizieren…**), das Kind
  „Model“ löschen, deine .glb auf die Wurzel ziehen und in **Model** umbenennen. Im Inspektor der Wurzel:
  **Kind** (Art), **Nominal Size** (Breite, Höhe, Tiefe in m, an denen du gebaut hast), **Weight** (wie oft
  sie gewählt wird, 0 = nie), **Collision Radius** (> 0: man kann nicht hindurchlaufen), **Hint** (z. B.
  „wisteria“ = bevorzugt am Torhaus, „tall“ = hohe Töpfe). Fertig – Greenery nimmt sie beim nächsten Start.
- **Vorhandene Pflanze umformen:** `assets/models/source/plants/<id>.blend` öffnen, bearbeiten, speichern,
  dann `blender -b assets/models/source/plants/<id>.blend --python tools/blender/export_storybook.py`.
- **Wind:** Blätter und Blüten wiegen sich leicht (Material `assets/materials/storybook/sammel_pflanze.tres`
  → **Shader Parameters → Wind Strength**, 0 = still).
- **Leistung:** Kleine Pflanzen werden in großer Entfernung weich ausgeblendet (Greenery → **Fade Distances**);
  auf der Grafikstufe „Niedrig“ werfen Pflanzen keine Schatten (`plant_shadows` in `game_config.gd`).

### Boden
Die Steine werden im Shader aus der Lage berechnet (keine Bilder): in den Materialien
`cobblestone.tres` (Fahrbahn, runde Steine), `sidewalk.tres` (Platten), `curb_stone.tres` (Bordstein,
Treppe) und `alley_setts.tres` (Kleinpflaster) im Inspektor unter **Shader Parameters**: **Pattern**
(0 Kopfstein, 1 Platten, 2 Bordstein, 3 Kleinpflaster), **Stone Size**, Farben **Color A/B/C**,
**Color Accent** (einzelne andersfarbige Steine), **Joint Color** und **Joint** (Fuge).

## Leben auf der Straße: eigene Passanten, Fahrzeuge und Lieferwagen
Seit Etappe 5a sind draußen Passanten, Fahrräder, Autos und ein Lieferwagen unterwegs. Alle
sind eigene Szenen in `scenes/street_life/` mit demselben Aufbau wie die Möbel:
```
Passerby / Car / Cyclist / DeliveryVan   (Wurzel-Knoten mit Script)
├── Body    ← die Kollision (damit man nicht hindurchläuft) – bleibt
└── Model   ← nur die Optik: hier kommt dein Modell hin
```
Für alle gilt: **Vorderseite nach +Z** (das ist die Vorderansicht in Blender, Ziffernblock
**1**), **Füße bzw. Räder auf Höhe 0**, Ursprung in der Mitte. Vorlagen in echter Größe liegen
in `assets/models/templates/street_life/` (siehe „Vorlagen zum Modellieren“).

### Die Chibi-Figuren (seit Etappe 5c)
Niedliche Grundkörper ("Mannequins") wie auf den Vorlagen: großer runder Kopf (bei allen gleich
groß, 0,47 m), weicher Vinyl-Körper, Frauen mit Bandeau-Top und Slip, Männer mit Boxershorts –
die Unterwäsche ist nur **aufgemalt** (Farbe einstellbar), damit unter enger Kleidung nichts
hervorschaut. Noch ohne Haare und Kleidung. Gebaut mit `tools/blender/build_chibi.py` (Form aus weichen
Grundformen: `chibi_sdf.py`; Netz: `chibi_cage.py`; Skelett und Gewichte: `chibi_rig.py`; gezeichnetes
Gesicht: `chibi_face.py`).
- **Aufbau des Körpers (neu gebaut):** ein geschlossener Körper nur aus Vierecken (13.632) mit Ringen
  um jedes Gelenk – Schultern, Ellbogen, Handgelenke, Fingergelenke, Hüfte, Knie, Knöchel –, wie bei
  einer von Hand modellierten Spielfigur. Deshalb ist das Licht auf der Haut gleichmäßig, und beim
  Bewegen biegt sich die Haut an den Gelenken, statt zu knicken. In Blender (`.blend`) siehst du das
  Netz im Bearbeitungsmodus (**Tab**).
- **Sechs Dateien:** `assets/models/characters/chibi/<gender>_<größe>.glb`
  (`female_small`, `female_medium`, `female_tall`, `male_small` …). Größen: Frauen 1,50 / 1,58 / 1,66 m,
  Männer 1,58 / 1,67 / 1,76 m (änderbar oben in `chibi_sdf.py`, `HEIGHTS`).
- **Dünn – mittel – dick:** jede Datei hat die Formregler `thin` und `fat` (auch die Wäsche),
  also gibt es von jeder Größe alle drei Formen und alles dazwischen. In Godot: Eigenschaft
  **Body Shape** der Figur (-1 = dünn, 0 = mittel, 1 = dick).
- **In Godot benutzen:** `scenes/characters/chibi_character.tscn` in eine Szene ziehen und im
  Inspektor einstellen: Figure (welcher Körper), Body Shape, Hautfarbe, Wäschefarbe, Augenfarbe,
  Augenbrauenfarbe, unter „Gesicht“ den Ausdruck (Mood), Blickrichtung (Look), Blinzeln, Sprechen.
  Alle zusammen ansehen: `scenes/tools/chibi_lineup.tscn` öffnen und **F6** drücken.
- **Gesicht im Manga-Chibi-Stil:** je Geschlecht **3 Augenformen** (Eigenschaft **Eye Shape**):
  Frauen süß / elegant / lebhaft (mit Wimpern), Männer sanft / cool / fröhlich (ohne Wimpern,
  dezenter Glanz, kräftige Augenbrauen). Augenfarbe, Augenbrauenfarbe und Hautfarbe frei.
- **Gesichtsausdrücke (Mood, 26 Stück, für jede Augenform):** neutral, fröhlich, lachen,
  zufrieden, grinsen, begeistert, verliebt, Sternchenaugen, zwinkern, frech (Zunge), überrascht,
  schockiert, traurig, Tränen in den Augen, weinen, böse, wütend (><), genervt, selbstgefällig,
  besorgt, verlegen (Rotstriche), schüchtern, nachdenklich, müde, schlafend, schwindelig; dazu
  Blinzeln, Sprechen und Blickrichtung. Animieren: im AnimationPlayer eine Spur auf `mood`,
  `look`, `eyes_override` oder `mouth_override` der Figur. Die Bilder dafür liegen in
  `assets/textures/characters/chibi_face/` und werden von `chibi_face.py` gezeichnet.
- **Neu bauen:** `blender -b --factory-startup --python tools/blender/build_chibi.py`
  (Kontrollbilder: `-- --only=female_medium --render --views=around,faces,compare,shapes` →
  `screenshots/blender/chibi/`). Quellen: `assets/models/source/characters/chibi/*.blend`.
- **Mixamo:** Mixamo liest **keine `.glb`** – hochladen nur die Dateien aus
  `assets/models/characters/chibi/mixamo/`:
  - `<name>.fbx` (z. B. `female_medium.fbx`): T-Pose **mit unserem Skelett** und allen Gewichten (die
    Knochen heißen wie bei Mixamo, `mixamorig:Hips` …). Mixamo erkennt das Skelett und fragt nicht nach
    Punkten; die Bewegungen laufen schon in der Vorschau mit unseren Schultern und Gelenken.
  - `<name>_mesh_only.fbx`: nur der Körper, falls Mixamo das Skelett einmal nicht annimmt – dann setzt
    Mixamo sein eigenes ein (Punkte für Kinn, Handgelenke, Ellbogen, Knie, Leiste setzen).
  Ablauf wie unten bei „Animationen von Mixamo“. Ohne Animation lassen die Figuren in Godot die Arme
  locker hängen (Eigenschaft **Relaxed Arms**, 57°, Ellbogen leicht gebeugt).
- **Kleidung und Frisuren (Kleiderschrank, seit Schritt 1 von `.scratch/outfits`):** Jedes Stück ist
  eine eigene Datei `assets/models/characters/chibi/clothes/<id>.glb` mit einem Datenblatt
  `data/clothes/<id>.tres` (Name, Platz am Körper, für Frauen/Männer, was auf die Beine gemalt wird,
  Sohle). In jeder .glb steckt das Stück für alle sechs Figuren (je ein Skelett „female_small“ …
  mit dem Netz „<id>_<figur>“). Die Figur lädt nur, was sie trägt, und hängt es an ihr Skelett.
  Was sie trägt, steht im Inspektor unter **Kleidung → Outfit**: eine Liste aus Stück (die id, also
  der Name des Datenblatts ohne .tres) und Farbe – mit **Add Key/Value Pair** ein Stück dazunehmen.
  Je Platz am Körper (Frisur, Oberteil, Unterteil, Schuhe, Hut, seit Schritt 4e auch Jacke) gilt ein Stück. Heute gibt es: `tshirt`,
  `sweater`, `trousers`, `skirt`, `shoes` (mit heller Sohle), `hair_bob` (Bob mit Seitenscheitel), `hair_bun`
  (Dutt: bei Frauen ein großer gedrehter Knoten im Nacken, bei Männern ein kleiner oben am Hinterkopf), `hair_pigtails`
  (Zöpfchen mit Schleifen, nur Frauen), `hair_short` (Kurzhaar, nur Männer); seit Schritt 2 (Violettas Gärtner-Outfit)
  `blouse_puff` (Rüschenbluse mit Puffärmeln, Perlmuttknöpfen und Rüschenkragen, nur Frauen),
  `dungarees` (Latzhose mit Brusttasche, Umschlag und Messingknöpfen), `boots_lace` (Schnürstiefel mit
  dunkler Sohle, Schnürsenkeln und Socken), `hair_braids` (zwei geflochtene Zöpfe mit Haarband, nur
  Frauen), `hat_sun` (Strohhut mit breiter Krempe und Band, nur für Violetta; passt über Bob, geflochtene Zöpfe,
  lang gewellt und Kurzhaar, nicht über Dutt, Zöpfchen, halboffen und Messy Bun); seit Schritt 4d `hair_long_wavy`
  (lang gewellt), `hair_half_up` (halboffen mit Schleife), `hair_messy_bun` (Messy Bun mit Haargummi und losen
  Strähnen), alle nur Frauen. Seit Schritt 4e (Design-Runde) `cardigan` (Strickjacke: offen, V-Ausschnitt, Holzknöpfe,
  Taschen mit gesticktem Blümchen; Platz „Jacke“ über dem Oberteil, dessen Ärmel sie ausblendet – **Hides Top Sleeves**; nicht
  über Pullover, Puffärmel-Bluse und Latzhose – **Not With**). Seit der ersten Testrunde der Geschichte `blazer` (Frau Lindemann)
  und die Hüte `hat_beret`, `hat_knit`, `hat_felt`, `hat_bucket`. Seit dem 14.12.2026 acht weitere Frisuren – Frauen: `hair_pixie` (kurz, mit
  schrägem Pony), `hair_long_straight` (lang und glatt mit Pony), `hair_ponytail` (hoher Pferdeschwanz, schwingt), `hair_curly`
  (Lockenkopf); Männer: `hair_side_part` (Seitenscheitel), `hair_quiff` (Tolle), `hair_medium` (mittellang, hinter die Ohren),
  `hair_curls` (kurze Locken). Augenbrauen über **Brow Color** passend zum Haar.
  Die Farbe aus dem Outfit gilt für den Stoff; Knöpfe, Bänder, Socken und Schnürsenkel haben eine
  feste Farbe (in der .glb als Farbe je Ecke: Deckkraft 0 = feste Farbe, 0,25 = Metall). Stiefel
  können im Datenblatt eine eigene Sohlenfarbe und -höhe haben. Im Code: `wear(id, farbe)`, `take_off(platz)`, `worn(platz)`; die alten Abkürzungen
  `top`, `bottom`, `shoes`, `hair` und `top_color` … gibt es weiter. Die Kleidung ist eine Hülle aus
  dem Körper – sie bewegt sich genau mit, auch dünn und dick. Neu bauen: `tools/blender/build_chibi_clothes.py` (Schnitte und
  Formen in `tools/blender/chibi_outfit.py`, Stücke mit Details – Knöpfe, Taschen, Rüschen, Hut, Schuhe – in
  `tools/blender/chibi_garments.py`, Frisuren aus Strähnen in `tools/blender/chibi_hair.py`), Kontrollbild in Blender `build_chibi.py --render
  --views=outfits`, in Godot die Probe-Szene `scenes/tools/wardrobe_probe.tscn` (alle Stücke an allen
  Figuren; mit `-- --outfit=blouse_puff,dungarees,… --figure=1` eine Figur mit einem ganzen Outfit von
  vier Seiten). Eigenes Stück aus Blender: an das Skelett der Figur hängen (gleiche Knochennamen),
  Objekt „<id>_<figur>“ nennen, je Figur eine .glb oder alle in eine, dazu ein Datenblatt.
  Farben zur Auswahl für Passanten: `GameConfig.chibi_top_colors`, `chibi_bottom_colors`,
  `chibi_shoe_colors`, `chibi_hair_colors`.
  **Neues Kleidungsstück prüfen:** Das Bau-Script meldet am Ende „Stoff im anderen Bein“ – das muss „keiner“ heißen (stehen
  die Beine dicht, darf der Stoff nie über die Körpermitte rutschen, `chibi_outfit.own_side`, sonst zieht sich beim Gehen ein
  Zipfel quer zwischen den Beinen). Dann alle sechs Figuren dünn, mittel und dick in Bewegung ansehen: `pose_probe -- grid
  <haltung oder all> <stücke>`, z. B. `grid walk trousers_wide,tshirt` (Start oben in `scripts/tools/pose_probe.gd`). Jedes
  Stück kann eine eigene Farbe bekommen (`trousers_wide:navyblue,blouse_puff:f2e6d0`) – so sieht man, ob etwas durchdrückt.
  Haut darunter: Unter einem Oberteil sind Rumpf, Achseln und Arme bis hinter den Ellbogen in dessen Farbe gemalt, unter einer
  langen Hose die Beine (`chibi_skin.gdshader`) – ein Oberteil muss vorn also bis 4 cm unter den Halsansatz hinauf reichen, ein
  langer Ärmel mindestens 8 cm über den Ellbogen hinaus. Kurze Ärmel: im Datenblatt `short_sleeves` setzen (dann nur 4–7 cm
  hinter das Schultergelenk, `ChibiCharacter.SLEEVE_SHORT`), der Ärmel muss mindestens 7 cm reichen.
  **Bausteine in `chibi_garments.py`:** `patch` (Lage mit eigenem Saum: Umschlag, Bund, Bubikragen), `plate` und `overlay`
  (Taschen, Riemen: eigenes Gitter, das fest auf dem Stück liegt und jede Form und Haltung mitmacht), `button` und `pin` (Knöpfe,
  Schnallen), `neck_base_line` und `neck_rings` (Kragen rund um den Ausschnitt), `shoulder_strap` (Träger, straff über die
  Schulter). Nie ein schmales Teil aus dem Körpernetz schneiden: Dessen Vierecke sind rund 1 cm groß.
- **Frisuren aus Strähnen (seit Schritt 4d von `.scratch/outfits`):** Jede Strähne ist ein eigener dicker, leicht
  abgeflachter Körper (oben gewölbt, unten flacher), der an der Wurzel aus dem Scheitel, dem Wirbel oder dem
  Haaransatz wächst, über den Kopf fließt und spitz endet – wie bei den geschnitzten Figuren aus Disney Dreamlight
  Valley. Nachbarn liegen übereinander wie Dachziegel, dazwischen bleiben Rillen mit Schatten; darunter eine dünne
  Haube. Wie bei echten Haaren sitzen die Wurzeln direkt an der Scheitellinie und steigen dort auf (schmaler Scheitel,
  Volumen oben); oben ist das Haar eine glatte Fläche, nach unten teilen sich die Strähnen immer deutlicher. Hängende Teile (Zöpfe, lange Haare) halten Abstand zu Kopf, Ohren,
  Hals und Brust (der kräftigen Form) und hängen unten an der Brust statt am Kopf. Gebaut in
  `tools/blender/chibi_hair.py`: eine Strähne = Schlüsselpunkte in Kopf-Einheiten, mit „lift“ auf die Kopfhaut gelegt
  (Volumen), ohne frei. Zöpfe aus drei echt verflochtenen Strängen (`braid_strands`), oben breit und zum Gummi hin
  schmaler; die Strähnen vom Kopf laufen in drei Bündeln hinein, je eine läuft ohne Absatz als Zopfstrang weiter
  (`join_strands`). Frisuren ohne Scheitel wachsen aus einem Wirbel (`scalp_dir`/`toward`: Richtung vom
  Schädel-Mittelpunkt). Offene Haare hängen unter dem Kopf gerade nach unten wie mit Schwerkraft (`drape`): nur wo
  Schultern, Brust oder Rücken im Weg sind, legen sie sich darüber, darunter hängen sie gerade weiter – sie liegen nie
  am Körper an und werden unten nicht schmaler; neben den Armen vorn davor, hinten dahinter (`arm_corridor`). Wellen
  wie eine flache Schraube (`add_waves`). Natürlich statt regelmäßig: ein Zufall mit festem Startwert
  (`np.random.default_rng`, z. B. `BOB_SEED`) gibt jeder Strähne etwas andere Lage, Breite, Länge, Helligkeit und Spitze –
  bei jedem Bau gleich; links und rechts nie gespiegelt; eine untere Lage schaut unten unregelmäßig hervor. Bisher so
  gebaut: `hair_braids` (Violetta), `hair_bob` (runder Bob mit tiefem Seitenscheitel ohne Pony, nach einem Foto der
  Entwicklerin; seit der Testrunde „Story“ **eine geordnete Fläche** statt einzelner Strähnen, siehe unten), `hair_long_wavy`
  (lang gewellt mit Mittelscheitel, nur Frauen), `hair_half_up` (halboffen mit Schleife: das Deckhaar läuft in weichen
  Bögen – Bézier auf der Kugel, sonst zeichnen die Strähnen beider Seiten Rauten – vom Scheitel zur Schleife am
  Hinterkopf, die hinteren laufen unter dem Knoten weiter ins Büschel; darunter offen und gewellt wie lang gewellt;
  Schleife und Haargummi als feste Farbe) und `hair_messy_bun` (alle Haare straff zum Dutt oben auf dem Kopf, jede
  Strähne auf ihrem eigenen Großkreis um den Dutt, so kreuzt keine; am Dutt biegen sie nach oben und laufen unter dem
  gedrehten Haargummi in den Dutt; der Dutt ist ein gedrehter Strang, zum Ring gewickelt; lose gelockte Strähnen vor
  den Ohren und im Nacken). Am Haaransatz sind die Strähnen dünn (keine dicke Kante wie ein Helmrand).
  Seit Schritt 4d-4 sind auch die alten Passanten-Frisuren so gebaut: `hair_bun` bei Frauen (`low_bun`: tiefer Seitenscheitel,
  die Strähnen legen sich über die Ohren in den Nacken und laufen in einen Knoten aus fünf umeinander gedrehten, ringförmig
  geschlossenen Strähnen – `rope_ring(closed=True)`, so sieht man kein Ende; eine lose Strähne vor jedem Ohr) und bei
  Männern (`man_bun`: alles zurückgekämmt zum kleinen Dutt mit dunklem Gummi, der Haaransatz folgt genau der Haube –
  `cap_edge`), `hair_pigtails` (`pigtails`: Mittelscheitel bis in den Nacken, Haargummi und Schleife in festem Ocker,
  Vorhang-Strähnen an der Stirn). Gemeinsame Bausteine: `into_knot` (Strähnen laufen auf eigenen
  Bahnen in einen Knoten, keine kreuzt), `scrunchie` (Haargummi), `bow` (Schleife). Spitzen enden rund (`round_tip`), gerade
  Stücke bekommen nur so viele Querschnitte wie nötig (`lean`: halb so viele Dreiecke bei gleicher Form). Was frei schwingt
  (Zöpfchen, lose Strähnen), hängt ganz am Kopf (`finish(on_chest=False)`), sonst zieht es sich beim Kopfdrehen lang.
  **Haar aus einem Stück (Bob, seit dem 13.12.2026):** Einzelne Strähnen, die sich am Hinterkopf überlagern, sehen schnell
  durcheinander aus, und beim Verschmelzen werden ihre Rillen ganz nah zackig. Beim Bob spannen darum zehn Leitlinien
  (`BOB_GUIDES`: Wurzel am Scheitel, Richtung und Höhe der Spitze) eine einzige gewölbte Fläche über den Kopf (`Sheet` in
  `chibi_hair.py`), und `sheet_hair` macht daraus einen geschlossenen Körper mit gewölbten Strähnen, Rillen und runden Spitzen.
  Keine Strähne kann über eine andere laufen, und die Linien des Netzes laufen genau in den Rillen. Eine Haube darunter gibt
  es beim Bob nicht, am Scheitel greifen beide Seiten ineinander. Wo die Rillen liegen:
  `BOB_GROOVES` (Stärke 1 = zwischen zwei Strähnen, kleiner = feine Linie darin; dazu, ab wo und bis wo sie zu sehen ist).
  Tiefe, Rundung und Dicke: Werte in `SHEET`. Ein Bob ist so in Sekunden gebaut statt in Minuten.
  **Frisuren aus Flächen (seit dem 14.12.2026, `tools/blender/chibi_hair_styles.py`):** Genauso sind `hair_short` (neu) und die acht
  weiteren gebaut. Kurze Frisuren haben zwei Lagen: `short_base` (kurz und anliegend, rundum vom Wirbel bis in den Nacken,
  `closed=True`) und darüber das Deckhaar. Wo die Spitzen enden, steht in den Listen oben an jeder Frisur (`SHORT_TOP`, `PIXIE_EDGE` …:
  Winkel um den Kopf – 0 vorn, 90 links, 180 hinten –, Höhe in Grad, dann wie weit das Haar vom Kopf absteht). Spitzen
  zulaufend: `point`; Haar oder Lücke zwischen den Spitzen: `web`. Langes Haar: `trail` führt eine Linie über den Kopf und lässt
  sie dann frei hängen (Höhe in Metern über dem Kinn), `over_body` legt sie über die Schultern. `put_on` setzt die Lagen zusammen,
  wirft weg, was ganz unter einer anderen liegt (`uncovered`), und hängt die Feder-Knochen an. Locken (`ribbon`) sind breite Haarbänder,
  um eine Mittellinie gewickelt und dann verschmolzen (`melt`); links und rechts drehen sie sich gegenläufig – wild gemischt
  sehen sie geflochten aus.
  **Eine Oberfläche statt vieler Strähnen (seit dem 11.12.2026, Wunsch der Entwicklerin: „man schaut durch die Strähnen
  durch“):** `tools/blender/chibi_hair_merge.py` verschmilzt am Ende (`finish(info=…)`, `info` aus `assemble`) alle Strähnen,
  Zöpfe und die Haube zu einem geschlossenen Körper (Raster-Vereinigung, Rasterweite `VOXEL`), wirft weg, was tief im Kopf
  liegt, glättet (Taubin, schrumpft nicht) und schnitzt feine Rillen nur dort, wo zwei sichtbare Strähnen aneinandergrenzen,
  und nur entlang der Strähnen; Rillen dunkler, Wölbungen heller (`GROOVE`, `RIDGE`, `BRIGHTNESS`), dann vereinfacht auf etwa
  `TRIANGLES` Dreiecke. Teile mit fester Farbe (Schleifen, Gummis) bleiben, wie sie sind. Die Haube ist dafür ein geschlossener
  Körper (`build_chibi_clothes.strand_hair`); wer ihren Rand braucht (Haaransatz des Männer-Dutts, `cap_edge`), zählt nur, was
  nicht tief im Kopf liegt. Wellen offener Haare: `WAVY_PHASE` und `WAVY_JITTER` klein halten – verschmolzen sehen stark
  versetzte Wellen wie Perlenketten aus.
  **Haar-Physik (seit dem 11.12.2026):** Frisuren mit `finish(chains=…)` bekommen Feder-Knochen
  (`tools/blender/chibi_hair_rig.py`): je Kette (`Strand.chain`, z. B. „L“, „R“, „BL“, „B“, „BR“) 2 bis 5 Glieder
  `Hair<Kette>1 … Hair<Kette>Tip` unter `Head`; die Ecken hängen weich an ihrer Kette, Gummis und Schleifen an der nächsten.
  In der .glb steht am Skelett die Zusatzangabe „chibi_hair“: Kugeln und Kapseln für Kopf, Hals, Schultern, Oberarme und Rumpf
  (Halbmesser für dünn, mittel und dick, mit Strahlen gemessen), der Halbmesser jedes Glieds und `full_size` (lange Haare und
  Zöpfe behalten ihre gebaute Größe, auch wenn der Kopf im Spiel kleiner ist). In Godot rechnet
  `scripts/characters/chibi_hair_physics.gd` (`ChibiHairPhysics`; `ChibiCharacter` legt sie selbst an, wenn die Frisur
  Feder-Knochen hat). Werte in `GameConfig` (`chibi_hair_…`: Federn, Dämpfung, Biegen, Knick- und Ausschlag-Grenze, Mitnahme
  beim Drehen, Luft, Schwerkraft, Wind, Entfernung), je Frisur `hair_stiffness` im Datenblatt (größer = straffer);
  `GameConfig.chibi_hair_physics = false` schaltet sie aus. Eigene Frisur aus Blender mit Physik: Knochen wie oben unter `Head`
  (ohne die Zusatzangabe weicht das Haar dem Körper nicht aus). Prüfen: `godot --headless --path . --fixed-fps 60
  res://scenes/tools/hair_probe.tscn -- --hair=hair_braids --numbers` (stärkster Knick, Ausschlag und Zickzack je Abschnitt)
  oder mit Bildern (Start oben im Script).
  **Neue Frisur prüfen:** von allen Seiten und oben (`wardrobe_probe`), beim Winken und Kopfdrehen
  (`pose_probe -- wave <figur 0-5> <frisur>`) und am Steuer (`godot --headless --path . res://scenes/tools/vehicle_showroom.tscn
  -- fit`: jede Frisur in jedem Auto, mindestens 4 cm Luft zu Dach, Türen und Scheiben).
- **Muster im Stoff (seit Schritt 3 von `.scratch/outfits`):** Streifen, Karo, Cord, Jeans mit Ziernähten, Rippenstrick,
  Zopfstrick, Streublümchen und Patchwork malt der Shader `assets/shaders/chibi_cloth.gdshader` auf den Stoff. Vorlagen sind
  Datenblätter `data/patterns/<id>.tres` (`ClothPattern`: Art, Farbe A, Farbe B, eigene Grundfarbe, Größe – was die Farben je
  Art bedeuten, steht oben in `scripts/characters/cloth_pattern.gd`). An der Figur im Inspektor unter **Kleidung → Patterns**:
  Stück (id) → Muster; eine Vorlage aus `data/patterns/` dorthin ziehen oder „Neues ClothPattern“ mit eigenen Farben. Hat die
  Vorlage keine eigene Grundfarbe (Deckkraft 0), bleibt der Stoff in der Farbe aus dem Outfit (Strick, Cord, Blümchen); Karos
  und Jeans bringen ihre Grundfarbe mit. Im Code `wear(id, farbe, muster)`. Neue Vorlage = neues Datenblatt; neue Art = eine
  Funktion im Shader + ein Eintrag in `ClothPattern.Kind`. Welche Vorlagen zu einem Stück passen, steht in dessen Datenblatt
  unter **Patterns** – Passanten tragen manchmal eins davon (`GameConfig.passerby_pattern_share`), Hauptfiguren im eigenen
  Datenblatt (`CharacterLook.patterns`). Damit die Muster am Stoff kleben, bekommen die Stücke beim Bauen Muster-Koordinaten
  wie echte Schnittteile (Vorder- und Rückenteil mit Seitennähten, Ärmel mit Naht unten, Hosenbeine mit Innen- und Außennaht,
  `tools/blender/chibi_pattern_uv.py`; eingetragen in `build_chibi.PATTERN_LAYOUTS`). Eigene Stücke aus Blender: zweite
  UV-Ebene „Pattern“ (in m auf dem Stoff) und dritte „Seam“ (Abstand zur Naht in m, Nummer des Teils), sonst bleibt das Stück
  einfarbig. Ansehen: `wardrobe_probe` mit `-- --outfit=sweater,trousers --pattern=all` (eine Figur je Vorlage) oder
  `--pattern=<id>`; `--pattern=debug` zeigt die Zuschnitte als 2-cm-Felder.
- **Hauptfiguren mit festem Aussehen (seit Schritt 2 von `.scratch/outfits`):** Datenblatt
  `data/characters/<id>.tres` (`CharacterLook`: Name, Figur, Körperform, Haut, Augen, Augenbrauen, Outfit,
  Muster, Größe, Laden). Steht unter **Shop** ein Teil des Laden-Modells (z. B. `flower_shop`), arbeitet sie dort
  als Verkäuferin statt einer zufälligen Figur. Heute: Violetta (Blumenladen), Bruno, Trude, Mabel, Amber und Zwirbel in ihren
  Läden, dazu die Figuren der Geschichte (Frau Lindemann, Käpt’n Ole, Pim, Professor Nebel, Herr Quast). Aussehen ändern: Datenblatt in Godot doppelklicken, im Inspektor
  Farben und Outfit anpassen, speichern.
- **Rock:** Der Rock hängt unten fast ganz an den Oberschenkeln und mindestens so stark wie die
  Haut darunter – so bleibt das Bein beim großen Schritt und beim Sitzen unter dem Stoff. Unter dem
  Rock trägt die Figur eine aufgemalte Hose in Rockfarbe (wie ein Hosenrock, etwas dunkler:
  `GameConfig.chibi_skort_darken`) – beim Sitzen sieht man zwischen den Knien nur Stoff.
- **Als Passanten:** `scenes/street_life/passerby_chibi.tscn` (eingetragen in
  `GameConfig.passerby_scenes`). Jeder Passant bekommt zufällig Körper, Haut, Augen, Frisur,
  Kleidung und Farben und bewegt sich mit den Mixamo-Animationen (siehe unten). Die alten
  Platzhalter: `res://scenes/street_life/passerby.tscn` wieder in die Liste schreiben.
- **Looks der Passanten (seit der Design-Runde, Schritt 4f von `.scratch/outfits`):** Jeder Passant würfelt zuerst einen Look,
  dann die Stücke daraus. Ein Look ist ein Datenblatt `data/looks/<id>.tres` (`OutfitLook`; heute: Landliebe, Dark Academia,
  Café und Alltag, Herbst und Strick, Sommerleicht). Im Inspektor: **Weight Female/Male** (wie oft bei Frauen/Männern),
  **Season Weights** (z. B. `autumn` → 1,8 = im Herbst öfter), je Platz die Stücke mit Gewicht (**Hair**, **Tops**,
  **Bottoms**, **Shoes**, **Jackets**, **Hats**: größere Zahl = öfter), **Jacket Share**/**Hat Share** (wie oft Strickjacke
  bzw. Hut), Farben je Platz (**Top Colors** …) und Muster (**Pattern Share**, **Pattern Ids**). Neuer Look = ein Datenblatt
  duplizieren und ändern, kein Code. Regeln stehen in den Datenblättern der Stücke: **Only With** (nur zusammen mit diesen
  Stücken – die Latzhose nur mit Stiefeln, Hüte nur über Frisuren, die darunter passen), **Not With**, **Rain Proof**
  (bei Regen öfter, z. B. Stiefel), **Fair Weather** (nie bei Regen, z. B. der Strohhut), **Only Main Characters** (Passanten ziehen
  es nie an). Ober-, Unterteil und Jacke haben nie
  dieselbe Farbe, laute Muster (Karo, Streifen, Blümchen, Flicken) höchstens eins. `GameConfig.passerby_looks = false` schaltet
  zurück auf die einfache Zufallsmischung.
- **Mimik der Passanten (seit Etappe 5c):** Grundausdruck neutral mit offenen Augen (so läuft
  und fährt man). Die Augen schauen hin und her, ab und zu wechselt der Ausdruck kurz (vor dem
  Schaufenster öfter: begeistert, verliebt, nachdenklich …). Kommt die Spielfigur näher (bis 6 m,
  etwa vor dem Passanten, nicht hinter einer Wand), schaut er sie an – Kopf und Augen – und grüßt
  meist mit einem Lächeln und einem ganz leichten Nicken. Begegnen sich zwei Passanten, schauen
  sie sich an und grüßen sich manchmal genauso. Alle Werte in `GameConfig` (`chibi_glance_…`,
  `chibi_mood_…`, `chibi_look_…`, `chibi_greet_…`, `chibi_nod_…`).
- **Animationen in den Figuren (seit Etappe 5c):** Jede Figur-.glb enthält sechs Animationen:
  `walk`, `idle`, `idle_2` (Schaufenster), `sit_down`, `sit_idle`, `stand_up`. Die Mixamo-Dateien
  dazu liegen in `assets/models/characters/animations/<name>.fbx` (gleiche Namen); `build_chibi.py`
  überträgt sie beim Bauen auf alle sechs Figuren (`tools/blender/chibi_anim.py`, Liste `CLIPS`).
  Umschauen nach links und rechts ist keine eigene Animation: Beim Stehen dreht Godot den Kopf
  dazu (`ChibiHeadModifier`), beim Schaufenster senkt sich der Blick leicht. Das Gehtempo passt
  `ChibiPasserbyModel` an die Animation an (Füße rutschen nicht). Hinsetzen und Aufstehen laufen
  als Übergang, beim Sitzen hebt sich die Figur auf die Höhe der Bank.
  **Neue Animation:** von Mixamo herunterladen (wie unten), als `<name>.fbx` in den Ordner legen,
  in `CLIPS` eintragen (Schleife ja/nein, seitliches Wandern der Hüfte entfernen ja/nein), Figuren
  neu bauen; in Godot heißt sie dann im AnimationPlayer der Figur genauso.
- **Deine Animationen aus Etappe 6h** (aus „Game design/Animationen“, englische Namen im Ordner oben):

  | Animation | wofür im Spiel |
  |---|---|
  | `walk_female`, `walk_male`, `stroll` (schlendern) | Gangart je Figur (`passerby_walk_styles`) |
  | `walk_bag`, `idle_bag`, `watch_bag` | Passanten mit Einkaufstasche (gehen, stehen, auf die Uhr schauen) |
  | `idle_happy`, `idle_shift`, `idle_foot` | Art zu stehen je Figur (`passerby_idle_styles`) |
  | `look_around`, `stretch_arms`, `stretch_neck`, `yawn`, `sigh` | Pausen unterwegs (`passerby_pause_clips`) |
  | `wave` | Winken im Stehen (Grüßen, Begrüßung und Abschied beim Plaudern) |
  | `handshake` | Händeschütteln zur Begrüßung beim Plaudern |
  | `talk`, `talk_one`, `talk_two`, `point`, `point_back`, `gesture` | Erzählen beim Plaudern |
  | `nod`, `nod_think`, `shake_head`, `shake_think`, `laugh` | Zuhören beim Plaudern |
  | `sit_talk`, `sit_talk_legs`, `sit_talk_hands`, `sit_laugh`, `sit_restless` | auf der Bank (plaudern, unruhig sitzen) |
  | `pet_reach`, `pet_cat` | Katze streicheln (bücken bzw. hinknien) |
  | `door_in`, `door_out`, `water`, `pick_up`, `lift` | schon in den Figuren, für die Besucher der Bücherei (Etappe 8) |

  **Einkaufstaschen:** `tools/blender/build_storybook_bags.py` baut die Papiertüte und den Stoffbeutel
  (`assets/models/characters/props/shopping_bag_paper.glb`, `shopping_bag_tote.glb`, Ursprung = dort, wo die Hand die
  Henkel hält). Eine eigene Tasche: .glb mit demselben Ursprung dort hinlegen und in `GameConfig.passerby_bag_models`
  eintragen.
- **Dünn und dick in Bewegung:** Bei dünnen und dicken Figuren rücken Arme und Beine samt Gelenken nach
  innen bzw. außen. Das macht in Godot der Knoten **ShapeModifier** unter `Skeleton3D` (legt
  ChibiCharacter selbst an) – auch während Animationen.

### Die alten Figuren aus Etappe 5b (entfernt in Etappe 6j)
Die sechs realistischeren Figuren (Mila, Rosa, Hanna, Theo, Bruno, Arthur) und ihr Baukasten sind seit Etappe 6j
nicht mehr im Projekt – das Spiel benutzt nur noch die Chibi-Figuren (siehe oben). Die Quaternius-Grundkörper
(CC0) liegen weiter unverändert in `assets/models/characters/base_quaternius/`. Wer die alten Figuren noch einmal
braucht, findet sie in der Git-Geschichte (vor dem Commit „Etappe 6j, Teil 3“).

### Animationen von Mixamo (Bewegungen für die Figuren)
Mixamo kann nur im Browser benutzt werden – das machst du, den Rest Claude:
1. Auf mixamo.com anmelden und **Upload Character** wählen. Eine Figur hochladen – immer die
   **.fbx**, nie die .glb (die kann Mixamo nicht lesen):
   - **Chibi-Figuren:** `assets/models/characters/chibi/mixamo/female_medium.fbx` (mit Skelett).
     Mixamo zeigt die Figur gleich mit ihrem Skelett an, es gibt keine Punkte zu setzen – weiter mit
     Schritt 3. Klappt das nicht, stattdessen `female_medium_mesh_only.fbx` hochladen und Schritt 2.
   - Figuren aus Etappe 5b: `assets/models/characters/mixamo/` (z. B. `mila.fbx`; nur das Netz).
2. Nur bei Dateien ohne Skelett: Der Auto-Rigger fragt nach Punkten: Kinn, Handgelenke, Ellbogen,
   Knie, Leiste – auf die Figur ziehen, **Next**. Mixamo setzt das Skelett ein.
3. Animationen suchen und je eine herunterladen (**Download**, Format **FBX Binary**, **Without
   Skin**, 30 fps). Gebraucht werden: Gehen (*Walking*), Stehen (*Idle*), Umschauen
   (*Looking Around*), Sitzen (*Sitting Idle*), gern auch Lesen, Winken, Ins-Schaufenster-Schauen.
   Bei Geh-Animationen **In Place** anhaken.

   **Die Regler in Mixamo – vorher einstellen oder kann Claude das später?** (seit Etappe 6h)

   | Regler in Mixamo | Später in der Datei änderbar? |
   |---|---|
   | *Overdrive* (Tempo) | ja – Claude kann jede Animation schneller oder langsamer abspielen |
   | *Trim* (Anfang/Ende abschneiden) | ja – `CLIP_TRIM` in `chibi_anim.py`, oder nur einen Abschnitt abspielen |
   | *In Place* (auf der Stelle) | ja – das seitliche Wandern entfernt `chibi_anim.py` ohnehin |
   | *Mirror* (links und rechts tauschen) | ja, mit etwas Arbeit (linke und rechte Knochen tauschen) |
   | *Character Arm-Space* (Arme weiter vom Körper) | nur teilweise – besser **in Mixamo** einstellen: Unsere Chibis haben einen runden Körper und einen großen Kopf; eher etwas mehr Abstand wählen, damit die Arme nicht durch Bauch oder Gesicht gehen |
   | Regler, die die Bewegung selbst ändern (z. B. Energie, Schrittweite, Sprunghöhe, „Emotion“) | nein – **in Mixamo** so einstellen, wie es gebraucht wird |

   Kurz: Was die Bewegung selbst verändert, in Mixamo einstellen; Tempo, Länge, auf der Stelle und Spiegeln kann
   Claude auch nachher noch.
4. Die Dateien in den Ordner `assets/models/characters/animations/` legen (oder in den Ordner
   „Game design“ – dann holt Claude sie dort ab) und Claude Bescheid sagen. Einmal herunterladen
   genügt: Alle Chibi-Figuren haben dasselbe Skelett, `build_chibi.py` überträgt die Bewegungen
   auf jede Figur (in der Größe passend).

### Eigene Passanten (Figur mit Skelett und Animationen)
Gedacht für Figuren wie die Quaternius-Grundkörper mit Skelett, dazu deine Frisuren und
Kleidung. So geht's:
1. **In Blender:** Körper, Frisur und Kleidung an dasselbe Skelett hängen (Kleidung und Haare
   als Kinder des Skeletts bzw. mit Gewichten). Die Figur steht mit den Füßen auf dem Boden,
   schaut nach vorn (Vorderansicht) und ist etwa 1,72 m groß – die Vorlage
   `templates/street_life/passerby.glb` zeigt die Größe. Nötige Animationen: **Gehen** (als
   Schleife), **Stehen** (als Schleife), gern auch **Umschauen** (Kopf nach links und rechts)
   und **Ins-Schaufenster-Schauen**. Exportieren als **glTF Binary (.glb)** mit Animationen
   nach `~/Buecherei-Game/assets/models/street_life/` (Ordner anlegen). Jede Kombination aus
   Frisur und Kleidung ist eine eigene `.glb` (z. B. `passerby_anna.glb`, `passerby_ben.glb`).
2. **Schleifen einstellen:** In Godot die `.glb` im Dateisystem-Fenster doppelklicken
   („Erweiterte Importeinstellungen“). Links unter **Animation** die Gehen- und
   Stehen-Animation anklicken und rechts **Loop Mode** auf **Linear** stellen, dann
   **Neu importieren**.
3. **Szene anlegen:** Im Dateisystem-Fenster `scenes/street_life/passerby.tscn` rechts anklicken
   → **Duplizieren…** → Name z. B. `passerby_anna.tscn`. Die neue Szene doppelklicken.
4. Den Knoten **Model** anklicken und löschen (Entf). Deine `.glb` aus dem Dateisystem auf den
   obersten Knoten **Passerby** ziehen und den neuen Knoten in **Model** umbenennen (F2).
5. Oben den Knoten **Passerby** anklicken. Im Inspektor unter **Animationen (eigene Figur)**
   die Namen deiner Animationen eintragen (so, wie sie im AnimationPlayer deiner Figur heißen –
   bei Quaternius z. B. `Walk_Loop`, `Idle_Loop`): **Walk Animation**, **Idle Animation**,
   **Look Animation** (Umschauen, leer = Stehen), **Browse Animation** (Schaufenster, leer =
   Stehen). **Walk Animation Speed** = das Tempo (m/s), bei dem die Füße beim Gehen genau
   passen (ausprobieren: rutschen die Füße nach vorn, Zahl kleiner machen). Schaut die Figur
   rückwärts, **Model Faces Back** einschalten.
6. Speichern (**Strg+S**). Dann in `scripts/autoload/game_config.gd` die Szene in die Liste
   eintragen, z. B.
   `var passerby_scenes: Array[String] = ["res://scenes/street_life/passerby_anna.tscn", "res://scenes/street_life/passerby_ben.tscn"]`.
   Mehrere Szenen wechseln sich ab; den Platzhalter einfach aus der Liste nehmen.
7. Die Größe schwankt leicht von selbst (`GameConfig.passerby_height_range`). Ist deine Figur
   viel größer oder kleiner als 1,7 m, im Knoten **Body > CollisionShape3D** die Höhe anpassen.

Schatten und Leistung regelt das Spiel selbst: Figuren werfen nur in der Nähe Schatten. Weit
entfernte Figuren vereinfacht Godot beim Import automatisch (LOD).

### Autos, Fahrräder und Lieferwagen (seit Etappe 5b, Bilderbuch-Stil seit Etappe 6c)
Alle Fahrzeuge baut `tools/blender/build_storybook_vehicles.py` (ohne Markenzeichen), weich und rund
wie Spielzeug: die Karosserie ist **ein** geschlossener Körper aus Querschnitten (zweimal geglättet),
mit ausgeschnittenen Radkästen und rundem Kotflügel-Rand; darüber Säulen als runde Röhren, ein weiches
Dach und Scheiben dazwischen (dahinter Sitze, Armaturenbrett, Lenkrad – rechts, wir haben Linksverkehr).
Lampen, Grill, Stoßstangen, Türfugen und Griffe sitzen genau auf der Haut.
**Taxi** (immer schwarz, leuchtendes Schild „TAXI“, Trittbretter), **Mini** (Wagenfarbe, helles Dach),
**Kombi mit Holzrahmen** („Traveller“, Holzsäulen am Heck), der **Lieferwagen** (Bulli: unten
Wagenfarbe, oben creme, Logo an beiden Seiten, hinten Kartons im Laderaum, Schiebetür) und das
**Hollandrad** (runde Rohre, Schutzbleche, Kettenschutz, Gepäckträger, Lampe, Klingel, Ledersattel mit
Federn, bei jedem zweiten Rad ein geflochtener Korb vorn).
- Dateien: `assets/models/vehicles/<name>.glb` (Karosserie), `<name>_wheel.glb` (ein Rad – das
  Spiel setzt es viermal ein und dreht es beim Fahren), `delivery_van_door.glb` (Schiebetür),
  `bicycle_chibi.glb` (Rahmen), `bicycle_chibi_saddle.glb`, `bicycle_chibi_crank.glb`,
  `bicycle_wheel.glb`, `bicycle_chibi_basket.glb` (Korb); Blender-Datei zum Anschauen und
  Weiterbauen: `assets/models/source/vehicles/storybook_vehicles.blend` (hast du sie in Blender
  geändert, überschreibt das Bau-Script nichts mehr – nur mit `-- --force`).
- Szenen: `scenes/street_life/car_taxi.tscn`, `car_mini.tscn`, `car_traveller.tscn`,
  `delivery_van.tscn`, `cyclist.tscn`. Welche Autos fahren, steht in
  `scripts/autoload/game_config.gd` bei `car_scenes` (Anzahl gleichzeitig: `car_count`).
- **Farben:** Die Autos (außer dem Taxi) bekommen eine Farbe aus `GameConfig.car_colors`; das Spiel
  färbt dafür das Material **„Autolack“** um (je Auto eine eigene Kopie), **„Autolack zwei“** =
  **Second Color** (Dach, obere Hälfte, Felgen). Am Knoten **Model** einer Auto-Szene: **Fixed
  Color** an = immer **Paint Color** (so beim Taxi). Lieferwagen: `GameConfig.delivery_van_color`.
  Fahrräder: Material **„Fahrradlack“**. In deinem eigenen Modell einfach Materialien mit diesen
  Namen benutzen, dann färbt das Spiel sie genauso.
- **Bewegung:** Die Fahrzeuge fahren weich an und bremsen weich (die Beschleunigung baut sich
  langsam auf und ab), folgen Kurven sanft, die Vorderräder lenken mit, die Karosserie nickt beim
  Bremsen leicht nach vorn und neigt sich in Kurven nach außen; Fahrräder legen sich in die Kurve.
  Stärke: `GameConfig.vehicle_*` und `cyclist_lean_factor`.
- **Logo am Lieferwagen:** Das Bild `assets/textures/signs/delivery_van_logo.png` (1024 × 496
  Pixel, an beiden Seiten 0,86 × 0,42 m auf der cremefarbenen Wand hinten). Selbst gestalten wie
  bei den Schildern: Bild öffnen, darüber malen oder ein neues im gleichen Seitenverhältnis
  anlegen, unter **genau demselben Namen** speichern – Godot lädt es von selbst.
- **Radfahrer (seit Etappe 5c):** `cyclist.tscn` zeigt eine zufällig eingekleidete Chibi-Figur
  auf dem Chibi-Hollandrad (`ChibiCyclistModel`). Das Rad ist für jede Figur eingestellt wie ein
  echtes Rad: Rahmengröße nach der Beinlänge, Sattelhöhe so, dass das Bein am unteren Pedal fast
  gestreckt ist, und der Oberkörper neigt sich so weit, dass die Arme bequem zum Lenker reichen.
  Die Figur tritt genau im Takt der Kurbel (Bewegung „ride“, gebaut von
  `tools/blender/chibi_ride.py`). Die Maße des Rads (Räder, Tretlager, Sitzrohr, Lenkergriffe)
  müssen zu `chibi_ride.py` passen – sie stehen oben in `build_storybook_vehicles.py`
  (`BIKE_R`, `CRANK`, `SEAT_TOP`, `GRIP` …). Den alten Platzhalter-Radfahrer bekommst du zurück,
  indem du in `cyclist.tscn` beim Knoten **Model** das Script
  `res://scripts/street_life/cyclist_placeholder.gd` einträgst.
- **Paketanimation:** die Schiebetür heißt im Modell **Door** und gleitet beim Ausladen um **Door
  Slide** nach hinten, die Kartons hüpfen aus der Mitte der Öffnung (**Door Point** am Knoten
  **DeliveryVan**).
- **Eigenes Modell:** In der Szene unter **Model** die Karosserie (Kind `Car`, `Van`) durch dein
  `.glb` ersetzen (Vorderseite +Z, Räder auf y = 0). Bringt dein Modell eigene Räder mit, bei
  **Model** das Feld **Wheel Scene** leeren. Ist es deutlich länger oder breiter, oben am
  Wurzel-Knoten **Length** und **Width** anpassen und die Kiste in **Body > CollisionShape3D**.
- Neu bauen: `blender -b --factory-startup --python tools/blender/build_storybook_vehicles.py`
  (nur einzelne: `-- taxi mini`; Kontrollbilder: `-- taxi --render` →
  `screenshots/blender/storybook/`). Das alte Script `build_vehicles.py` (Stil von Etappe 5b) baut nur
  noch das Rad des alten Platzhalter-Radfahrers (`bicycle.glb`, `bicycle_crank.glb`).

### Laute der Passanten und Sprechblasen (seit Etappe 6c, Laute seit Etappe 6e)
Plaudern zwei Passanten, zeigen sie kleine Sprechblasen mit Symbolen. Echte Wörter sprechen sie nie – nur
ab und zu ein kurzer Laut passend zum Anlass: Lachen oder Kichern beim Plaudern, „hm“ beim Zuhören und
beim Blick auf die Uhr, „oh“ beim Staunen vor einem Schaufenster. Sparsam: Jede Figur höchstens etwa alle
14 Sekunden, und nie zwei Laute kurz hintereinander (`PasserbyVoice`, Werte `passerby_voice_*`).
- **Eigene Laute:** in `assets/audio/voices/` mit den Namen aus der Tabelle oben (Varianten `_1`, `_2` …).
  Welcher Anlass welchen Laut nimmt, steht oben in `scripts/street_life/passerby_voice.gd` (`LINES`).
  Männer benutzen das „hm“ und ein tiefer gespieltes Lachen, Frauen alle Laute.
- **Eigene Symbole:** Alle Bilder in `assets/textures/ui/bubbles/` (PNG mit durchsichtigem Rand, etwa
  256 × 256 Pixel, Blase und Symbol zusammen) sind mögliche Sprechblasen. Neue einfach dazulegen.
  Größe und Dauer: `chat_bubble_size`, `chat_bubble_time`. Die Platzhalter-Bilder erzeugt
  `python3 tools/make_chat_assets.py` (schreibt nur fehlende Dateien).
- Wie oft geplaudert wird: `passerby_chat_chance`, `passerby_chat_time` (Dauer), `passerby_chat_cooldown`.

### Wo Passanten stehen bleiben
Vor den Schaufenstern der Haustypen in `GameConfig.passerby_window_house_types` (Modegeschäft,
Pub) bleiben Passanten von selbst stehen. Weitere Stellen (z. B. vor dem Fenster der Bücherei)
sind Punkte in der Hauptszene unter **Outside → StreetLife → WindowSpots**: einen Punkt
anklicken und verschieben, mit Strg+D verdoppeln. Der blaue Pfeil zeigt vom Fenster weg (der
Passant schaut in die Gegenrichtung).

### Wo Passanten sich hinsetzen (seit Etappe 5c)
- **Parkbänke:** in der Hauptszene unter **Outside → Benches** (Szene `scenes/world/street_bench.tscn`,
  Modell `assets/models/props/street_bench.glb` aus `tools/blender/build_storybook_props.py`). Eine
  Bank anklicken und verschieben oder mit Strg+D verdoppeln – der blaue Pfeil (Z) zeigt in
  Sitzrichtung, also von der Hauswand weg. Jede Bank hat zwei Plätze.
- **Stühle vor dem Pub:** die drei Stühle sind Sitzplätze (Knoten „SeatChair…“ in
  `scenes/world/houses/pub.tscn`).
- Wer an einem freien Platz vorbeigeht, setzt sich manchmal hin: wie oft und wie lange in
  `GameConfig.passerby_seat_chance` und `passerby_seat_time`. Ein neuer Sitzplatz ist ein Knoten mit
  dem Script `res://scripts/street_life/street_seat.gd` (mitten auf der Sitzfläche, Z = Blickrichtung;
  **Approach** = Stelle, von der aus man sich setzt).

## Eigene Tiere: Vögel, Tauben und Katzen (seit Etappe 6g, neu gebaut in 6h)
Die Tiere sind per Blender-Script gebaut (`tools/blender/build_animals.py` mit `animal_lib.py` = weiche Körper
aus Metaballs, `animal_birds.py` = Vögel, `animal_cat.py` = Katze, `animal_cat_anim.py` = Bewegungen der Katze):
je Tier **ein Netz mit Skelett** und mehreren **Bewegungen**. Das Spiel färbt sie je Art bzw. je Katze selbst
ein – darum haben die Materialien feste Namen.

### Wo liegt was?
| Was | Datei |
|---|---|
| Singvogel, Taube, Katze (Spiel-Modelle) | `assets/models/animals/bird.glb`, `pigeon.glb`, `cat.glb` |
| Vogelhäuschen, Spielzeug | `assets/models/animals/birdhouse.glb`, `cat_toy.glb` (Maus), `toy_yarn.glb`, `toy_feather.glb`, `toy_ball.glb` |
| **Vorlagen** zum Modellieren (echte Größe, gleich dem Spiel-Modell) | `assets/models/templates/animals/` |
| Blender-Quellen zum Weiterbauen | `assets/models/source/animals/<tier>.blend` (+ `toys.blend`) |
| Szenen (Script + austauschbares Kind „Model“) | `scenes/animals/bird.tscn`, `pigeon.tscn`, `cat.tscn` |
| Farben der Vogelarten, Tauben und Katzen, Anzahl, Häufigkeit, Tempo, Lautstärke | `scripts/autoload/game_config.gd`, Abschnitt „Tiere“ |
| Sitzplätze an den Häusern (ausgemessen) | `data/animals/spots.json` (Werkzeug `scenes/tools/bake_animal_spots.tscn`) |
| Katzenkörbchen (Möbel) | `tools/blender/furniture_<stil>.py` (`cat_basket_country`, `cat_bed_min`, `cat_bed_da`) |

Neu bauen (Terminal im Projektordner): `blender -b --factory-startup --python tools/blender/build_animals.py -- cat`
(oder `bird`, `pigeon`, `birdhouse`, `cat_toy`, `toys`; ohne Namen alles). Mit `--seq=walk,sit_down` entstehen
Einzelbilder jeder Bewegung in `screenshots/blender/animals/` (zum Prüfen, ob sie natürlich aussieht).

### Ein eigenes Tier-Modell einsetzen
1. In Blender die Vorlage öffnen (`assets/models/templates/animals/…glb` über *Datei → Importieren → glTF*). Sie
   zeigt Größe, Lage und das Skelett. Ursprung = zwischen den Füßen auf dem Boden, **vorn = −Y** in Blender (im
   Spiel +Z).
2. Eigenes Modell bauen und an das Skelett hängen (*Objekt auswählen, dann Skelett, Strg+P → Mit automatischen
   Gewichten*). Die **Knochennamen** müssen bleiben, sonst passen die Bewegungen nicht:
   - Vogel und Taube: `root`, `body`, `head`, `tail`, `leg_l/r`, `wing_l/r`, `wingtip_l/r` (Flügelspitzen)
   - Katze: `root`, `hips` (Becken), `spine1` (Rücken), `chest` (Brust), `neck`, `head`, `ear_l/r`,
     Vorderbeine `fl_upper_l/r`, `fl_lower_l/r`, `fl_paw_l/r`, Hinterbeine `bl_upper_l/r`, `bl_lower_l/r`,
     `bl_foot_l/r` (Mittelfuß), `bl_paw_l/r`, Schwanz `tail1` … `tail5`.
     (`head` trägt auch das Spielzeug: es hängt am Kopf-Knochen unter der Schnauze.)
3. **Bewegungen** (Aktionen in Blender, als NLA-Spuren mit genau diesen Namen):
   - Vogel/Taube: `idle`, `peck`, `hop` (Singvogel), `walk` (Taube), `fly`, `glide`, `takeoff`, `land`
   - Katze: `idle`, `walk`, `run`, `sit_down` (hinsetzen, einmal), `stand_up` (aufstehen, einmal), `sit`, `groom`,
     `pet`, `lie`, `sleep`, `stretch` (einmal), `crouch` (lauern), `stalk` (anschleichen), `pounce` (Sprung, einmal),
     `jump_up`, `jump_down`, `hop_up`, `step_down` (einmal), `sniff`, `bat` (anstupsen); seit 6h `rub` und `rub_r`
     (reibend um einen Gegenstand links bzw. rechts, Schleife) und `roll` (aus dem Liegen auf den Rücken wälzen, einmal)
   Wichtig: In **jeder** Bewegung alle Knochen mit einem Schlüsselbild versehen – sonst behält ein Knochen die
   Haltung der vorigen Bewegung. Sprünge bewegen sich nicht selbst vom Fleck – das Spiel trägt die Katze in einem
   Bogen (Zeitfenster `StreetCat.JUMP_WINDOW`: wann sie abspringt und landet).
4. **Formvarianten** (Shape Keys): Vögel `spread` (Flügel ausgebreitet – das Spiel blendet beim Fliegen auf 1),
   Die Katzen brauchen keine (junge `cat.glb` und erwachsene `cat_adult.glb` mit Material „Katze Fell groß“, seit 6h):
   Ihre Augen sind gemalt (Shader `storybook_cat.gdshader`), Blinzeln und zufriedenes
   Zukneifen stellt das Spiel über die Material-Werte `eye_blink` und `eye_happy` ein.
5. **Materialnamen** (das Spiel färbt diese um): „Vogel Gefieder“ (mit Farbmaske: Brust = zweite Farbe, Kappe =
   dritte Farbe), „Vogel Flügel“, „Vogel Schnabel“, „Vogel Auge“, „Vogel Beine“; Taube „Taube Gefieder“ (Hals =
   dritte Farbe, schillert), „Taube Flügel“, „Taube Beine“ …; Katze „Katze Fell“ (helles Fell und dunkler
   Rücken über die Farbmaske; Augen, rosa Innenohren, Mund, Wangenröte und Tigerstreifen malt der Katzen-Shader –
   ein eigenes Modell bekommt sie, wenn es das Material „Katze Fell“ mit diesem Shader nutzt), „Katze Nase“. Die **Farbmaske** steckt in der zweiten Texturkoordinate (UV2.y);
   eigene Modelle ohne Maske bekommen einfach die Grundfarbe.
6. Exportieren als glTF-Binär (.glb) mit *Skinning*, *Animationen*, *NLA-Spuren* und *Shape Keys* nach
   `assets/models/animals/` – die alte Datei ersetzen oder in Godot in `scenes/animals/cat.tscn` den Knoten
   **Model** durch das neue Modell ersetzen (Rechtsklick → *Szene ersetzen*). Das Script der Szene bleibt.

Tipp: Die Tempi der Bewegungen passen zu den Laufgeschwindigkeiten (`StreetCat.WALK_ANIM_SPEED` = 0,42 m/s,
`RUN_ANIM_SPEED` = 1,6 m/s, `STALK_ANIM_SPEED` = 0,2 m/s). Läuft eine eigene Katze schneller oder langsamer,
dort anpassen.

### Neue Vogelart, Taube oder Katze (ohne Modell)
- **Vogelart:** in `game_config.gd` bei `bird_species` eine Zeile mit Name, Farben (Gefieder, Flügel, Brust,
  Kappe, Schnabel, Beine) und eigenem Laut (`sound`, z. B. „ambience/bird_sparrow“) ergänzen.
- **Taube:** bei `pigeon_looks` (Gefieder, Flügel, Hals, Schimmer, Beine).
- **Katze:** bei `cat_looks`: Fell, helles Fell (`fur2`), dunkler Rücken (`back`), Augen, Tigerstreifen
  (`tabby` 0 … 1, `tabby_color`), `patches` (wie viel helles Fell: 0,3 = Brust, Bauch, Pfoten und Schnauze;
  0,8 = nur Schnauze und Kinn) und Größe. Jede Zeile ist genau eine Katze.

### Vogelhäuschen, Sitzplätze und Katzenkörbchen
- Das **Vogelhäuschen** hängt an der glatten Wand eines Wohnhauses gegenüber der Bücherei. Eigenes Häuschen:
  `birdhouse.glb` ersetzen (Ursprung = Mitte der Rückwand auf der Mauer, vorn = −Y in Blender) und leere
  Objekte `Perch_1`, `Perch_2` … als Plätze setzen; Eigenschaften `kind` (`feed` = picken, `rim`, `roof` =
  sitzen) und `face` (`in` = zur Mitte, `out` = nach vorn, `along` = längs).
- **Plätze an den Häusern** (Dachrinnen, Firste, Gesimse, Fensterbänke, Geländer, Fensterläden,
  Markisenstangen, Efeu, Kastenränder; breite Fensterbänke und Stufen unten auch für Katzen): nach jeder
  Änderung an Häusern einmal neu ausmessen:
  `godot --headless --path . res://scenes/tools/bake_animal_spots.tscn` (einige Minuten). Ansehen: Testbilder
  mit `--spots` (rot = Dach, gelb = Gesims, blau = unten, türkis = dünne Kante, pink = Kastenrand,
  dunkelgrün = Efeu, grün = Katze, weiß = Vogelhäuschen).
- **Katzenkörbchen:** Ein eigenes Möbelstück wird zum Körbchen, wenn seine Szene einen Marker in der Gruppe
  `cat_spots` hat (Liegeplatz auf dem Kissen; im Möbel-Script `k.cat_spot((x, y, z))`). Katzen nehmen
  Körbchen vor Sesseln.

### Geräusche der Tiere
Neue Aufnahmen einfach in den Sounds-Ordner („Game design/Sounds Cozy Bücherei“, auch Unterordner) legen und
`python3 tools/prepare_sounds.py` starten – das Script erkennt Tiergeräusche am **Dateinamen**:
| Wort im Dateinamen | wird zu | gespielt |
|---|---|---|
| tauben_flügel, pigeon wing | `ambience/pigeon_flap_…` | beim Auffliegen der Tauben |
| flattern, flap, flügel, wing | `ambience/bird_flap_…` | beim Auffliegen eines Schwarms (Stücke unter 0,25 s fallen weg) |
| taube, pigeon, gurr, dove | `ambience/pigeon_…` | Gurren der Tauben (bis dahin still) |
| spatz, sperling, sparrow | `ambience/bird_sparrow_…` | Spatz |
| rotkehlchen, robin | `ambience/bird_robin_…` | Rotkehlchen |
| meise, blue tit | `ambience/bird_tit_…` | Blaumeise |
| fink, finch | `ambience/bird_finch_…` | Buchfink |
| amsel, blackbird | `ambience/bird_blackbird_…` | vorbereitet (noch keine Amsel im Spiel) |
| vogel, bird, zwitscher, chirp | `ambience/bird_…` | alle Arten ohne eigenen Laut |
Mehrere Laute in einer Datei werden an den Pausen getrennt (jeder ein eigener). Katze: Schnurren
`ambience/cat_purr` und nur das kurze, sanfte Miau `ambience/cat_meow_1` (`cat_meow_sound`).

## Farben und Texturen von Wänden und Böden
Die Materialien liegen in `assets/materials/` (z. B. `wall_plaster.tres`, `floor_wood.tres`).
Doppelklicke ein Material, dann siehst du rechts im **Inspektor** die Eigenschaften:
- **Albedo > Color**: die Grundfarbe
- **Albedo > Texture**: hier eine Textur aus `assets/textures/` hineinziehen

Wände und Boden nutzen „Triplanar“-Mapping: Texturen werden automatisch gleichmäßig
über die Fläche gelegt. Die Kachelgröße stellst du unter **UV1 > Scale** ein.

## Eigene Symbole für den Gestaltungsmodus
Beim Gestalten erscheint statt des Punkts ein Farbroller (Wand), ein eingerollter Teppich
(Boden) bzw. ein Roller an einer Stange (Decke). Das Lager-Symbol unten rechts (Häuschen) ist
`storage.svg`. Die Platzhalter liegen in `assets/ui/icons/`
(`paint_roller.svg`, `carpet_roll.svg`, `ceiling_roller.svg`).
Zum Austauschen: eigenes Bild (.png oder .svg, ca. 64 × 64 Pixel) in den Ordner kopieren, dann
`scenes/ui/hud.tscn` öffnen, den obersten Knoten `HUD` anklicken und im Inspektor bei
**Paint Roller Icon**, **Carpet Icon** bzw. **Ceiling Icon** dein Bild hineinziehen.

## Neu aus der Design-Runde (10.12.2026): was du anpassen und austauschen kannst
- **Bildstil „Weich“:** alle Werte in GameConfig im Abschnitt „Bildstil Weich“ (`soft_vignette` = dunklere Bildecken,
  `soft_grain` = Körnung, `soft_warmth` = Wärme, `soft_glow_intensity` = Leuchten um helle Stellen …). Der Filter selbst:
  `assets/shaders/soft/soft_look.glsl` (mit `scripts/rendering/soft_look_effect.gd`).
- **Kreidebilder:** `assets/textures/chalk/<name>.png` (Kreide auf durchsichtigem Grund). Eigene Zeichnung einfach unter
  einem Namen dort ablegen und in `GameConfig.chalk_drawings` mit ihrer Größe auf dem Boden eintragen (Breite × Länge in m).
  Das Werkzeug `scenes/tools/make_chalk.tscn` zeichnet die mitgelieferten Bilder und überschreibt vorhandene nie (nur mit
  `--reset`).
- **Seerosen und Libelle:** `assets/models/world/water_lily_pad.glb`, `water_lily_flower.glb`, `dragonfly.glb`, gebaut von
  `tools/blender/build_storybook_pond.py` (Quelle `assets/models/source/world/storybook_pond.blend`). Eigenes Modell unter
  demselben Namen speichern: Seerosen mit dem Ursprung auf dem Wasserspiegel, die Libelle mit der Brust im Ursprung und dem Kopf
  nach vorn (Spiel −z); ihre Flügel schwirren, wenn ihre Teile „Flügel“ im Namen tragen (eine Seite mit „links“). Das Bau-Script
  lässt eine von dir bearbeitete .blend und eigene .glb stehen (nur `--force` baut neu). Plätze der Seerosen:
  `GameConfig.stream_lily_spots`; Libellen: `GameConfig.dragonfly_…` (Anzahl, Uhrzeit, Tempo, Höhe).
- **Lichterketten:** ganz normale Möbel (`fairy_lights_wall`, `fairy_jar`, `out_festoon`; Bau mit
  `tools/build_furniture.sh fairy_lights_wall fairy_jar out_festoon`). Ein Licht, das abends mit den Laternen angeht: beim
  Licht-Knoten des Möbels (`LightSource`) im Inspektor **Follows Dusk** anhaken.
- **Wäscheleinen und Fußmatten:** Wo die Leinen hängen, steht in `GameConfig.washing_lines`; wie viele Türen eine Fußmatte
  haben, in `GameConfig.doormat_share`.

## Neu mit der Geschichte „Das Buch der Torgasse“ (12.12.2026): was du anpassen kannst
- **Texte:** einfache Textdateien in `data/story/` – mit einem Texteditor öffnen, ändern, speichern. Oben in jeder Datei steht,
  wie sie aufgebaut ist. `chapters.txt` = die Besuche (wer, wann, was gesagt wird, was man bekommt), `pages.txt` = die Seiten im
  Buch, `festival.txt` = Gespräche beim Lichterfest, `intro.txt` = Schlüsselübergabe.
- **Erweiterungen:** je ein Datenblatt in `data/expansions/` (Name, Notiz von Frau Lindemann, Vorteile, Preis). Preise änderst du
  dort im Inspektor.
- **Wartezeiten und Lichterfest:** `GameConfig`, Werte mit `story_…` und `festival_…`.
- **Tuschebilder** im Buch und in der App: zeichnet `scripts/ui/torgasse_drawing.gd` (Linien im Code, keine Bilddateien).
- **Absperrungen** (Gerümpel, Schutt, Bretter): `assets/models/world/blockades/`, gebaut von
  `tools/blender/build_storybook_blockades.py`. **Buch und Spiegel** sind normale Möbel (`torgasse_book`, `mirror_covered`).
- **Beiwerk der Figuren** (Maßband, Kapitänsmütze, Bart, Brille, Schal, Bäckermütze): `tools/blender/chibi_accessories.py`.

## Neu mit der ersten Testrunde der Geschichte (13.12.2026): was du anpassen kannst
- **Der große Schlüssel:** Modell `assets/models/objects/library_key.glb`, gebaut von `tools/blender/build_storybook_key.py` (Quelle
  `assets/models/source/objects/storybook_key.blend`). Eigenes Modell unter demselben Namen speichern: Ursprung oben am Band, dort
  hängt er und pendelt. Wie groß er im Bild ist: `GameConfig.key_moment_height`. Der Klang dazu: `assets/audio/ui/key_get.wav` –
  eine eigene Aufnahme einfach unter diesem Namen ablegen.
- **Zettel an den gesperrten Orten:** Sie gehören zu den Absperrungen (`tools/blender/build_storybook_blockades.py`, dort stehen die
  Texte). Die Handschrift ist die freie Schrift Caveat (`tools/blender/fonts/`, Lizenz daneben).
- **Wäsche auf den Leinen:** `assets/models/props/laundry.glb`, gebaut von `tools/blender/build_storybook_laundry.py` (Quelle
  `assets/models/source/props/laundry_storybook.blend`, dort hängen alle zwölf Stücke nebeneinander). Das Script schneidet jedes
  Stück nach einem Schnittmuster zu und lässt es mit der Stoff-Physik von Blender an seinen Klammern fallen. Farben und Muster
  würfelt `scripts/world/washing_lines.gd` (oben: `COLORS`, `DENIM`, `PIECES`), wo die Leinen hängen, steht in
  `GameConfig.washing_lines`. Eigenes Stück: ein Netz „Laundry_<name>“ und je Klammer ein leerer Knoten „Peg_<name>_<nummer>“ auf
  Höhe der Leine, dann `<name>` in `PIECES` eintragen.
- **Landschaft hinter dem Park:** `assets/models/world/gate_landscape.glb`, gebaut von
  `tools/blender/build_storybook_landscape.py` (Felder, Dorf mit Kirche, Wald und drei Bergketten; oben im Script stehen die Maße).
  Sie hängt als Knoten „Landscape“ in `scenes/world/gate_park.tscn`.
- **Hüte:** neu sind `hat_beret` (Barett), `hat_knit` (Strickmütze), `hat_felt` (Filzhut) und `hat_bucket` (Stoffhut),
  gebaut in `tools/blender/chibi_accessories.py`. Darunter legt sich das Haar von selbst an (Formregler „hat“ in der Frisur) und
  fällt unter dem Rand gerade und locker heraus, ohne Einschnürung. Werte oben im Hut-Abschnitt von `chibi_hair.py`:
  `HAT_LINE` = Höhe des Hutrands, `HAT_HAIR` = wie dick das Haar unter dem Hut bleibt (größer = der Hut wird von selbst weiter),
  `HAT_FADE` = wie weit unter dem Rand das Haar wieder seine volle Fülle hat. Danach Frisuren **und** Hüte neu bauen, denn jeder
  Hut wird um das Haar herum angepasst. Das
  können Bob, Pixie, Kurzhaar, Seitenscheitel, mittellang, lang gewellt, lang und glatt und geflochtene Zöpfe (Liste `HAT_HAIRS` in
  `build_chibi_clothes.py`). Über Dutt, Zöpfchen, halboffen, Messy Bun, Pferdeschwanz, Tolle und Locken passt kein Hut – dafür sorgt **Only With** im Datenblatt des Huts. Welche Passanten Hüte
  tragen: Looks in `data/looks/`.
- **Haarbänder und Schleifen:** Sie sind in jeder Frisur eine eigene Fläche (Material „hair_band“), damit sie auch aus der Ferne
  heil bleiben. Am Band wird das Haar zusammengezogen (`chibi_hair_merge.cinch`); Schleifen liegen auf dem fertigen Haar
  (`chibi_hair.bow`).
- **Ohren:** eigene kleine Körper mit Rand, Mulde und Ohrläppchen (`tools/blender/chibi_ear.py`, Umriss und Tiefen stehen oben).
  Danach die Körper neu bauen: `blender -b --factory-startup --python tools/blender/build_chibi.py`.
- **Nur für Hauptfiguren:** Im Datenblatt eines Kleidungsstücks (`data/clothes/`) gibt es den Haken **Only Main Characters** –
  gesetzt bei Latzhose, Strohhut, Kapitänsmütze und Bäckermütze. Passanten ziehen so ein Stück nie an.
- **Schichten:** Trägt eine Figur mehrere Lagen (Bluse, Rock, Jacke), rückt beim Zeichnen jede innere Lage ein wenig nach hinten;
  so blitzt keine Bluse durch den Rock (`GameConfig.chibi_layer_gap`). Prüfen, wo Stücke ineinander stechen:
  `scenes/tools/clothes_clip_check.tscn`.
