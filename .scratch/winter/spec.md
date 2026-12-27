# Winter in der Torgasse
Status: ready-for-agent (Plan von der Entwicklerin bestätigt am 22.12.2026)

Wunsch der Entwicklerin (22.12.2026): „Soo ich würde gern beim Spiel weitermachen, was steht als Nächstes an?“ – aus den offenen
Etappen hat sie den **Winter mit Schnee** gewählt (Etappe 11c „Schnee“ und 13 „Jahreszeiten“; bisher gibt es nur Sommer und Herbst).

## Ihre Entscheidungen (22.12.2026)
- **Dicke Schneedecke** wie im Wintermärchen: weicher Schnee auf Dächern, Fensterbänken, Mauern und Rasen; Gehwege festgetreten,
  auf der Straße Fahrspuren (nicht nur gepudert, nicht wechselnd mit dem Wetter).
- **Laubbäume kahl**, Schnee auf den Ästen; Buchs, Efeu, Lorbeer und anderes Immergrünes bleibt grün (mit Schnee obendrauf).
- **Weihnachtsschmuck: ja**, als eigener letzter Schritt.

## Schritte (je ein Commit, nach jedem Schritt testet sie)
1. **Jahreszeit „Winter“ und liegender Schnee**
   - Einstellung „Jahreszeit“: Sommer, Herbst, **Winter**
   - Schnee auf Dächern, Fensterbänken, Markisen, Mauern, Bänken, Laternen, im Garten, auf dem Rasen; Gehwege festgetreten,
     Fahrspuren auf der Straße; nie drinnen, unter Dächern oder Markisen
   - Laubbäume kahl mit Schnee auf den Ästen, Blumen ruhen, Immergrünes bleibt grün mit Schnee
   - Winterlicht: kühler, klarer, Laternen früher an
2. **Schneefall und Winterwetter:** Schneetage, leichter Schneefall, klare Frosttage, Nebel; Flocken rund um die Kamera, im Wind,
   landen auf Dächern (wie der Regen); Pfützen und Bach gefroren; Schneeflocke neben der Uhr, Morgenzettel, Gespräche (@schnee),
   Tipps-Thema „Winter“
3. **Winterkleidung:** Wollmantel, Caban, Teddymantel, Ohrenwärmer, Lammfellstiefel; Look „Winter“ (Mantel, Schal, Mütze)
4. **Winterleben:** Atemwölkchen, Eiszapfen, Schneemänner in Garten und Park, Anwohner schippen Schnee statt zu fegen,
   Rotkehlchen am Vogelhäuschen, Katzen lieber drinnen am Kamin
5. **Weihnachtsschmuck:** Kränze an den Türen, Lichter in den Fenstern, Tannenbaum auf dem Platz, Deko für die Bücherei
   (Bäumchen, Adventskranz, Girlanden)

Geräusche und Musik: Ordner `music/winter` gibt es seit 6f; knirschende Schritte erst, wenn sie Aufnahmen macht (nichts herunterladen).

## Technik (Notizen für Claude)
- **Wo Schnee liegen darf:** Schnee-Karte `scripts/world/snow_map.gd` (SnowMap unter Outside). Eine Kamera schaut einmal senkrecht
  von oben auf alles Feste draußen (Merkzeichen Render-Ebene 13: Böden mit `storybook_ground`, alles unter `SnowMap.SOLID_PATHS`
  außer Pflanzen und Bewegtem, auch interne Kinder wie die Modelle der Möbel; aufgenommen werden schlichte Kopien mit einem
  einfachen Material in einer eigenen Welt – nicht die Bilderbuch-Materialien, das spart Speicher und Zeit) und schreibt mit
  `snow_map_bake.gdshader` je Bildpunkt r = Höhe der obersten Fläche, g/b = niedrigste
  oberste Fläche im Umkreis der kurzen/weiten Reichweite (`GameConfig.snow_reach`). `snow.gdshaderinc snow_open`: Schnee, wo die
  Fläche selbst oben liegt, oder unter einer Kante, wenn schräger Schnee so weit hineinweht (je höher das Dach darüber, desto weiter;
  die weite Reichweite nur unter hohen Dächern – Fensterbänke unter der Traufe ja, Telefonzelle nein). Karte wird ausgelesen
  (ImageTexture, Kommazahlen) und als globaler Wert gesetzt; neu, wenn sich draußen Festes ändert (Fassade, Erweiterungen, Möbel).
- **Spuren:** zweites Bild (`snow_trail_map`) aus StreetPaths: r = vier Radspuren, g = Mitte der Gehwege, Ladentür, beide Gassen.
- Nie Schnee: in den Innenraum-Kästen (`season.gdshaderinc`: Laden, Glasanbau, Holzhäuschen als gedrehter Kasten, Telefonzelle als
  Unterstand – Gruppe `snow_shelter`, Innenmaß `shelter_size`), auf
  Innenraum-Materialien (`glow`), Laternenglas, Leuchtendem; `snow_mode` 2 (Leben auf der Straße außer Autos, Buch im Hauptmenü).
- Globale Shader-Werte: `season_winter`, `snow_cover` (Season; bis die Karte fertig ist 0), `snow_height_map`, `snow_trail_map`,
  `snow_map_rect` (zuletzt gesetzt), `snow_map_heights`, `snow_color`, `snow_slope`, `snow_sparkle`, `snow_trodden`, `snow_reach`.
- Pflanzen im Winter: Laub und Blüten draußen fallen ab (Stamm und Äste bleiben), außer `winter_keep` (Greenery je Gruppe:
  GameConfig.winter_green_* / winter_bloom_*; Möbel draußen: `winter_green_furniture` / `winter_bloom_furniture`, gesetzt von
  PlacedFurniture; Material `evergreen` zählt wie 1). Hecken bleiben grün (Sichtschutz für Passanten). Das Abfallen entscheidet der
  Shader gleich am Anfang aus Grundfarbe x Farbton (nicht aus der fertigen Farbe) – sonst rechnen Schatten und Tiefe die ganze
  Farbe mit (kostet Leistung, mit lavapipe ~2 GB mehr Speicher).
- Winterlicht in DayCycle (`_apply_winter`), Kreidebilder unter dem Schnee, keine Libellen, keine Seerosen-Blüten, mehr Kaminrauch,
  Passanten mit Strick/Dark-Academia und Stiefeln.
- **Winterwetter (Schritt 2):** `Weather` kennt `snow_showers` (leichter Schneefall) und `snowy` (Schneetag) – hinten an
  `Weather.KINDS` angehängt (Lending speichert die Nummer). Schneefall geht in `Weather.snow` (nie in `rain`: sonst Schirme, Pfützen,
  nasse Bänke), `Weather.frost` (0–1: klare Wintermorgen, taut in der Sonne); globale Werte `weather_snow`, `weather_frost`.
  Wahrscheinlichkeiten und Stärken: `GameConfig.weather_chances["winter"]`, `weather_snow_*`, `weather_snowy_*`, `weather_frost*`.
  Der liegende Schnee (`snow_cover`) hängt nicht am Wetter. Testtaste F12 / `--weather=snowy`.
- **Flocken:** `scripts/world/snowfall.gd` (Snowfall unter Outside) + `snow_flake.gdshader`: entstehen überall im Raum um die Kamera
  (nicht nur oben – sonst fehlt beim Gehen unten der Schnee), leben 6 s mit weichem Ein-/Ausblenden, trudeln im Shader, landen auf
  dem Höhenfeld von AutumnLeaves (`ground_needed_by_snow`). Glas schreibt keine Tiefe – darum blendet der Shader Flocken in den
  Innenraum-Kästen aus (ebenso jetzt Regen und Spritzer; die Kästen ohne ihre schrägen Ecken, `season_inside_cut`,
  `season_inside2_cut_a/b`). Nach einem Kamerasprung oder beim Einsetzen: `restart()` mit preprocess.
- **Eis:** `stream_water.gdshader` mit `season_winter` (Eis, Risse, Schnee in Flecken); Seerosenblätter im Winter weg
  (WaterLilies). Gefrorene Pfützen im Boden-Shader: `icy` auf Trampelpfaden und in Radspuren (gleiches Rauschen wie die Pfützen).
- Bänke: `StreetLife.seats_wet()` ist im Winter immer wahr (Passanten, Gäste im Garten, Katzen).
- Prüfen: `scenes/tools/snow_probe.tscn` (Karte als Bild), `tools/screenshots.sh … --season=winter [--weather=snowy]`,
  street_life_check `--season=winter --weather=snowy` („sitzend … davon draußen“ muss im Winter 0 sein), Godot 4.6.2.

## Stand
- 22.12.2026: Plan bestätigt, Schritt 1 begonnen.
- 22.12.2026: Schritt 1 fertig (Jahreszeit „Winter“, liegender Schnee mit Schnee-Karte und Spuren, kahle Bäume, ruhende Blumen,
  Winterlicht; Telefonzelle innen schneefrei; Pflanzen-Möbel draußen bleiben grün nach `GameConfig.winter_green_furniture`).
  Geprüft: Godot 4.7 und 4.6.2 ohne Fehler, Straßenleben im Winter ohne Erscheinen/Verschwinden im Blickfeld. Wartet auf
  ihren Test; danach Schritt 2.
- 27.12.2026: Schritt 1 hochgeladen. Sie: „Mach einfach mit dem nächsten Punkt weiter“ → Schritt 2 ohne ihren Test von Schritt 1.
- 27.12.2026: Schritt 2 fertig (Winterwetter mit Schneefall, Schneetagen, Frost; Flocken; Bach und Pfützen gefroren; niemand auf
  verschneiten Bänken; Symbol, Morgenzettel, Gespräche, Tipps-Thema „Winter“). Nebenbei behoben: Regen fiel durchs Glasdach in den
  Glasanbau. Geprüft: Godot 4.7 und 4.6.2 ohne Script-/Shader-Fehler, Straßenleben im Winter mit Schneefall ohne Erscheinen/
  Verschwinden im Blickfeld, draußen sitzt niemand. Wartet auf ihren Test; danach Schritt 3 (Winterkleidung).
- 27.12.2026: Nachbesserung zu Schritt 2 (eigene Kontrolle): Die Innenraum-Kästen der Jahreszeit (`season_inside`) waren Rechtecke –
  der Treppenabsatz vor der schrägen Ladentür und zwei Rasenecken an den abgeschrägten Ecken des Glasanbaus zählten als drinnen (kein
  Schnee, keine Flocken). Jetzt schneiden `season_inside_cut` (Laden) und `season_inside2_cut_a/b` (Glasanbau) die Ecken ab
  (`Room.cut_plane`). Außerdem: Überschrift des Morgenzettels wird bei langem Wetter kleiner statt abgeschnitten, Eis in den
  Radspuren deckt ganz (vorher grelle Pflastersteine) und hat einen hellen Saum, zehn Themen passen ins Inhaltsverzeichnis der
  Tipps, Testtaste F12 im Winter: wie gewürfelt → sonnig → wolkig → Nebel → Schneefall (ohne Regen und Regenbogen).
  Geprüft mit Godot 4.6.2: Testbilder (Glasanbau bei Schneefall, Gehweg-Eis am Frostmorgen, Bücherei am Abend bei Schneefall) ohne
  Script-/Shader-Fehler; street_life_check Winter/Schneefall: im Blickfeld 0/0, draußen sitzend 0, overlap 1, stall 0.
  Offen (klein, aus Schritt 1): an den schrägen Ecken des Glasanbaus eine feine gepunktete Linie im Schnee, etwa 25 cm vor dem
  Sockel, ähnlich dünne Linien um Markisen und am Gehweg. Vermutete Ursache (`snow_open` in snow.gdshaderinc): Die Höhenkarte wird
  weich gefiltert; an jeder Kante gibt es Stellen, an denen die gefilterte Höhe 8–28 cm über der Stelle liegt – dort ist `open`
  schon 0, `near` greift aber erst ab etwa 28 cm (0,5 × 0,25 / 0,45). Ansatz: `drift` aus dem höchsten Nachbar-Bildpunkt statt aus
  dem gefilterten `m.r` rechnen. Als erster kleiner Schritt vor Schritt 3 beheben. Dachziegel scheinen als Streifen durch den
  Schnee (sie soll beurteilen, ob die Dächer dick genug verschneit sind).
- 27.12.2026: Noch dazu: Die Fußmatte oben auf dem Podest bleibt frei (`snow_mode` 2 in EntranceSteps, wie die Matten an den
  anderen Haustüren), und Testwetter, das es in der neuen Jahreszeit nicht gibt, springt beim Wechsel auf „wie gewürfelt“ zurück.
