# Kleidung und Frisuren für die Figuren
Status: ready-for-agent (Plan von der Entwicklerin bestätigt am 04.12.2026; Schritt 1 erledigt)

Wunsch der Entwicklerin (03.12.2026): „Die Charaktere, also die Passanten, haben noch gar keine richtige Kleidung. Ich möchte
wirklich richtig schön detailreiche Kleidungsstücke und richtig schön ästhetische Outfits, die man verschieden zusammenwürfeln
kann, sodass es passt. Ich schicke dir Bilder (Pinterest) und lasse dich das nachmodellieren. Klamotten und Frisuren könnten
sehr viel ausmachen – in Richtung Funke.“

04.12.2026: 16 Bilder geschickt („So das sind alle Bilder. Darauf siehst du Frisuren, Männer- und Frauen-Outfits. So in die
Richtung soll das gehen.“) und: **Violetta**, die Verkäuferin im Blumenladen, ist eine Hauptfigur und bekommt das
Gärtner-Outfit mit der grünen Latzhose.

## Heute
- Grundausstattung aus Etappe 5c (`tools/blender/chibi_outfit.py`, gebaut von `build_chibi.py`): T-Shirt, Pullover, Hose, Rock,
  Schuhe, vier Frisuren (Bob, Dutt, Zöpfe, kurz) – einfache Hüllen um den Körper, eine Farbe je Stück.
- Jede der sechs Figuren (Frau/Mann, klein/mittel/groß) trägt alle Stücke in ihrer .glb, `ChibiCharacter` blendet ein
  (Enums `Top`, `Bottom`, `Hair`); Passanten würfeln in `ChibiPasserbyModel.randomize_look` frei aus Farblisten in GameConfig.

## Die Bilder (liegen in `Game design/Kleidung/pinterest_2026-12-04_01…16.jpg`, nicht in Git)
Grundton: gemütlich, Herbst und Winter, Cottagecore und Dark Academia. Erdfarben: Creme, Camel, Braun, Rost, Senf, Oliv,
Salbeigrün, Weinrot, Jeansblau, Dunkelblau, wenig Schwarz.
- **Oberteile Frauen:** Bluse mit Puffärmeln und Bubikragen (auch Rüschenkragen, Schleife am Kragen), Zopfstrick-Pullover und
  -Cardigan (auch mit gestickten Blumentaschen), grobe Strickjacke, Rollkragen, Pullunder über Bluse, Carmen-Bluse kariert,
  gestreifter Oversize-Pulli, Norweger-Pulli, Top mit Spitze, Spitzen-Langarm unter Trägerkleid, Hoodie.
- **Unterteile Frauen:** Faltenrock kariert (kurz), A-Linien-Midirock aus Cord oder Jeans, Stufenrock bodenlang (Blümchen,
  Patchwork), Tweed-Minirock, weite Jeans mit Umschlag, Cargohose, weite Stoffhose, Cordhose, Jogginghose mit Kordel.
- **Kleider und Latzhosen:** Trägerkleid aus Cord mit Taschen, Kleid mit Streublümchen und Bubikragen, Strickkleid mit Gürtel,
  Latzhose lang (Jeans, Salbeigrün, Rost-Cord, mit Stickblümchen) und kurz (mit Sonnenblumen).
- **Jacken und Mäntel:** Trenchcoat mit Gürtel, langer Wollmantel, Caban (Doppelreihe, Goldknöpfe), Teddymantel, Steppmantel,
  Hemdjacke kariert, Jeansjacke, Sherpa-Jacke.
- **Schuhe:** Loafer, Mary Janes (Riemchen), Chelsea-Boots, Schnürstiefel, hohe Stiefel, Gummistiefel, Lammfellstiefel,
  Clogs, Turnschuhe (Leinen), Hausschuhe; dazu Kniestrümpfe, Söckchen mit Rüsche, Strumpfhose, Stulpen.
- **Accessoires:** Baskenmütze, Strickmütze, Strohhut und breiter Hut mit Band, Ohrenwärmer, Fransenschal kariert, Haarband,
  Schleifen, Haarklammer, Seidentuch im Haar, runde Brille; Taschen: Umhängetasche (Leder, Satteltasche), Rucksack, Stoffbeutel,
  Halbmondtasche, gehäkelte Beutel; Regenschirm.
- **Männer:** Streifen- und Zopfpullover, Hoodie (auch unter Jacke), Hemdjacke kariert, Flanellhemd, Jeansjacke, Sherpa-Jacke,
  langer Mantel, Rollkragen; Chinos, Cargohose, weite Hose mit Umschlag, Karohose, Jogginghose, Jeans; Turnschuhe, Schnürstiefel;
  Strickmütze, Kappe, Schal, Hosenträger, Hut.
- **Frisuren (Übersichtsblatt):** lang glatt, lang gewellt, Stufen, Pony (auch Curtain Bangs), Halboffen, hoher und tiefer
  Pferdeschwanz, Messy Bun mit losen Strähnen, Zöpfe seitlich (Twintails), Dutt oben/unten, zwei Dutts, Zopfkranz, ein Zopf,
  zwei Zöpfe, seitlicher Zopf, Bob (glatt, gewellt, mit Pony), Pixie, Locken, kurzer Pferdeschwanz; Männer: kurz verwuschelt,
  Seitenscheitel, Locken, etwas länger.

## Plan (bestätigt am 04.12.2026: „Ja so“, in kleinen Schritten)
1. **Kleiderschrank als Grundlage (kein neues Aussehen):** Jedes Kleidungsstück und jede Frisur wird ein eigenes Datenblatt
   (`data/clothes/<id>.tres`: Platz am Körper, Schicht, Farbpaletten, Muster, Jahreszeit, Stil) und eine eigene Datei
   `assets/models/characters/chibi/clothes/<id>.glb` (alle sechs Figuren darin). Die Figur lädt nur, was sie trägt, und hängt es an
   ihr Skelett. Schichten: Unterteil → Oberteil → Latz/Kleid → Strick/Jacke → Mantel → Schal; jede Schicht etwas weiter außen,
   damit nichts durchschaut. Strümpfe, Kniestrümpfe und Strumpfhosen werden auf die Beine gemalt (wie heute die Unterwäsche).
   Neues Stück = Bau-Script-Eintrag + Datenblatt, kein Code. Die heutigen fünf Stücke ziehen um. Probe-Szene „Kleiderschrank“:
   alle Stücke an allen Figuren nebeneinander.
2. **Violetta:** feste Hauptfigur im Blumenladen mit dem Gärtner-Outfit: salbeigrüne Latzhose mit Umschlag und Brusttasche,
   cremefarbene Rüschenbluse mit Puffärmeln, braune Schnürstiefel, zwei geflochtene Zöpfe und der orange Hut mit breiter
   Krempe – den trägt sie immer, auch im Laden (Wunsch der Entwicklerin). Welche Rolle sie in der Story spielt, überlegen wir
   noch zusammen (gehört zum Gespräch über Zauber und Funke, `.scratch/testrunde-oase-04/issues/08`).
3. **Muster im Stoff:** Karo (Tartan), Streifen, Zopfstrick und Rippen, Cord, Jeans mit Naht, Streublümchen, Patchwork – im
   Shader, mitgezogen mit dem Stoff (die Muster kleben an der Ruhelage, wandern beim Gehen nicht). Farben bleiben frei.
4. **Erstes Paket Frauen (Herbst):** Puffärmel-Bluse mit Bubikragen, Zopfstrick-Cardigan, Rollkragen, Faltenrock kariert,
   A-Linien-Midirock, weite Jeans mit Umschlag, Latzhose; Loafer, Mary Janes, Chelsea- und Schnürstiefel; Frisuren lang gewellt,
   Messy Bun, zwei Zöpfe, Halboffen mit Schleife, Bob mit Pony.
5. **Erstes Paket Männer:** Streifen- und Zopfpullover, Hoodie, Hemdjacke kariert, Chinos, Cargohose, Jeans mit Umschlag,
   Turnschuhe, Schnürstiefel; Frisuren verwuschelt, Seitenscheitel, Locken.
6. **Jacken, Mäntel, Kleider:** Trenchcoat, Wollmantel, Caban, Teddymantel, Jeansjacke; Trägerkleid, Blümchenkleid,
   Stufenrock, Strickkleid.
7. **Accessoires:** Mützen und Hüte, Schals mit Fransen, Haarschleifen, Haarband, Brille; Taschen passend zum Outfit.
8. **Stimmig zusammenwürfeln:** „Looks“ als Datenblätter (z. B. Cottagecore, Dark Academia, Café, Regen, Winter): welche Stücke
   zusammenpassen und aus welcher Farbpalette. Jahreszeit und Wetter zählen (Regen → Trench, Gummistiefel, Schirm; Winter →
   Mantel, Schal, Mütze). Stammgäste behalten ihr Outfit (die Entwicklerin kann es festlegen).

Jedes Stück nach der Regel „Würde es in echt funktionieren?“: nichts schaut durch (auch beim Sitzen, Radfahren, Bücken),
Knöpfe und Taschen sitzen auf dem Stoff, Träger enden an Knöpfen, Säume sind sauber.
Später möglich: Zöpfe, Pferdeschwänze und Schals schwingen beim Gehen mit.

## Stand
- 04.12.2026: **Schritt 1 erledigt – Kleiderschrank.** Jedes Stück ist eine eigene Datei
  `assets/models/characters/chibi/clothes/<id>.glb` (alle sechs Figuren darin, je ein Skelett „female_small“ … mit dem Netz
  „<id>_<figur>“), gebaut von `tools/blender/build_chibi_clothes.py` (nimmt die Schnitte aus `build_chibi.build_outfit`);
  dazu ein Datenblatt `data/clothes/<id>.tres` (`ClothingData`: Name, Platz am Körper, Frauen/Männer, was auf die Beine gemalt
  wird, Sohle, nie vereinfachen). `Wardrobe` liest alle Datenblätter und gibt die Netze heraus (einmal je Stück und Figur).
  `ChibiCharacter` trägt, was in `outfit` steht (id → Farbe, je Platz ein Stück; im Code `wear`, `take_off`, `worn`,
  `wears_skirt`), lädt nur das und hängt es an sein Skelett; die alten Abkürzungen `top`, `bottom`, `shoes`, `hair`,
  `top_color` … gibt es weiter (Passanten würfeln noch genau wie vorher). Die Figur-Dateien enthalten nur noch den Körper
  (je 5,7 statt 10,4 MB). Probe-Szene `scenes/tools/wardrobe_probe.tscn` (Optionen `--pieces=`, `--shape=`, `--turn=`,
  `--row_depth=`).
- Die weiteren Felder im Datenblatt (Schicht, Farbpaletten, Muster, Jahreszeit, Stil) kommen mit den Schritten, die sie
  brauchen (Schichten mit Schritt 4/6, Muster mit 3, Jahreszeit/Stil mit 8) – heute gäbe es noch nichts, was sie benutzt.
- 04.12.2026: **Schritt 2 erledigt – Violetta im Gärtner-Outfit.** Fünf neue Stücke: `blouse_puff` (Rüschenbluse mit
  Puffärmeln, Rüschen an den Ärmeln und am Kragen, Perlmuttknöpfe; nur Frauen), `dungarees` (Latzhose mit Brusttasche,
  Umschlag, Messingknöpfen an den Trägern und an der Hüfte; liegt über jedem Oberteil), `boots_lace` (Schnürstiefel mit
  dunkler, dicker Sohle, Schnürsenkeln mit Schleife und Socken), `hair_braids` (zwei geflochtene Zöpfe über den Schultern,
  grünes Haarband, Mittelscheitel; nur Frauen; unten hängen die Zöpfe an der Brust), `hat_sun` (Sonnenhut mit breiter Krempe,
  Band und Schleife; passt über Bob, Zöpfe, geflochtene Zöpfe und Kurzhaar, nicht über den Dutt). Gebaut in
  `tools/blender/chibi_garments.py` (Lagen auf einem Stück, feste Teile wie Knöpfe, gedrehter Hut, Zöpfe aus Strähnen). Neu im
  Kleiderschrank: Platz „Hut“, feste Farben je Ecke (Knöpfe, Bänder, Socken; Metall glänzt), eigene Sohlenfarbe und -höhe im
  Datenblatt. Hauptfiguren: `CharacterLook` (`data/characters/<id>.tres`: Name, Figur, Gesicht, Outfit, Laden) –
  Violetta arbeitet immer im Blumenladen, im Gespräch steht ihr Name. Probe-Szene mit `--outfit=… --figure=…`.
  Nebenbei: Kamen Anwohner oder Verkäufer vom Straßenende, meldeten sie sich noch an der Stelle, an der sie zuletzt
  verschwunden waren – `street_life_check` zählte das manchmal als „im Blickfeld erschienen“ (Fehlalarm); jetzt erst an den
  Startpunkt, dann melden (`StreetHomes._come_home`, `_vendor_come`).
- 04.12.2026: **Schritt 3 erledigt – Muster im Stoff.** Acht Arten im Shader `chibi_cloth.gdshader`: Streifen, Karo
  (Tartan mit Köperbindung), Cord (Rippen der Länge nach), Jeans (Köper, abgeriebene Nähte, zwei Reihen Ziernähte neben jeder
  Naht und über jedem Saum), Rippenstrick, Zopfstrick (mit Rippenbündchen an den Säumen), Streublümchen, Patchwork (Flicken mit
  kleinen Mustern und Stichen). Rippen, Cord, Zöpfe und Flickennähte haben Relief (aus dem Gefälle der Muster, nie aus
  Bildschirm-Ableitungen); feine Teile werden in der Ferne zur Mischfarbe. Die Muster kleben am Stoff: Beim Bauen bekommen
  T-Shirt, Pullover, Hose, Rock, Rüschenbluse und Latzhose Muster-Koordinaten in m wie echte Schnittteile
  (`tools/blender/chibi_pattern_uv.py`: Vorder- und Rückenteil mit Seitennähten, Ärmel mit Naht unten, Hosenbeine mit Innen-
  und Außennaht, Mittelnaht); das Netz wird dafür an den Nähten gerade aufgeschnitten. Dazu je Ecke der Abstand zur Naht
  (Ziernähte) und die Nummer des Teils. Vorlagen `data/patterns/<id>.tres` (`ClothPattern`: Art, zwei Farben, eigene
  Grundfarbe, Größe) – 13 Stück (Streifen dunkelblau/rost, Karo rot/grün/camel, Cord, Jeans dunkel/hell, Rippen-, Zopfstrick,
  Blümchen creme/rosa, Patchwork). An der Figur: `ChibiCharacter.patterns` (Stück → Muster, im Inspektor „Patterns“),
  `wear(id, farbe, muster)`; Hauptfiguren `CharacterLook.patterns`; im Datenblatt eines Stücks `patterns` = passende Vorlagen,
  davon tragen Passanten manchmal eins (`GameConfig.passerby_pattern_share` = 0,3 je Ober- und Unterteil). Violetta bleibt
  einfarbig. Probe-Szene: `--pattern=<id>`, `--pattern=all` (eine Figur je Vorlage), `--pattern=debug` (Zuschnitte).
- 05.12.2026: **Schritt 4 begonnen – erstes Paket Frauen**, in Etappen (je ein Commit): 4a Oberteile, 4b Röcke und Hosen,
  4c Schuhe, 4d Frisuren, 4e Strickjacke als neue Schicht, 4f Passanten tragen die neuen Stücke. Latzhose und zwei
  geflochtene Zöpfe gibt es schon (Violetta).
  - **4a erledigt – Oberteile:** `blouse_collar` (Bluse mit Bubikragen: flacher runder Kragen in zwei Hälften, der Rand
    steht etwas ab und wirft Schatten; lange Puffärmel, über dem Bündchen gerafft; Perlmuttknöpfe; nur Frauen) und
    `turtleneck` (Rollkragenpullover: dicker umgeschlagener Kragen bis knapp unters Kinn, gerippt, Schattenfuge unter dem
    Umschlag; Frauen und Männer). Gebaut in `chibi_garments.py`. Neu: runder Halsausschnitt `chibi_outfit.neckline`
    (Oval um den Hals statt waagerechtem Schnitt) – auch T-Shirt und Pullover haben ihn jetzt; vorher schnitt der
    waagerechte Schnitt oben an den abfallenden Schultern eine Delle in das T-Shirt. Die Verschattung vom Körper wird auf
    dem Stoff geglättet (`AO_SMOOTH`) – der Bauchnabel zeichnet sich nicht mehr als Punkt auf dem T-Shirt ab.
  - **4b erledigt – Röcke und Hosen:** `skirt_pleated` (kurzer Faltenrock: 20 Falten rundum in eine Richtung gelegt, oben
    flach gesteppt, darunter springen sie auf, Schatten in den Falten, schmaler Bund; passt zu den Karos), `skirt_midi`
    (A-Linien-Midirock bis über die Wade mit Bund und Knopfleiste aus dunklem Horn; unter dem Knie hängt er zur Hälfte an
    den Unterschenkeln – im Gehen schwingt er mit, im Sitzen fällt er über die Knie; Cord oder Jeans) – beide nur Frauen –
    und `trousers_wide` (weite Hose mit Umschlag: gerades weites Bein bis knapp über den Knöchel, breiter Umschlag, Bund
    mit Gürtelschlaufen und Kupferknopf, zwei fünfeckige Gesäßtaschen; mit dem Muster „Jeans“ die weite Jeans; Frauen und
    Männer). Der Rock-Bau `chibi_outfit.skirt` ist dafür einstellbar (Saumhöhe, Weite, Falten, Bund, Unterschenkel);
    der alte Rock bleibt gleich. Cord und Strick blenden ihre feinen Rippen und Maschen früher aus (kein Moiré auf
    mittlere Entfernung), Zöpfe bleiben als grobe Streifen länger sichtbar. Haltungs-Probe: `close … <stücke>` (Sitzen,
    Gehen mit beliebigen Stücken).
  - **4c erledigt – Schuhe:** `shoes_loafer` (flacher Halbschuh, oben offen bis über den Spann, erhabene Mokassin-Naht
    rund um die Zehen, Riegel mit Schlitz quer darüber, dünne dunkle Sohle; Frauen und Männer), `shoes_mary_jane` (runde
    Kappe, weit offen, Riemchen quer über den Spann mit kleiner Silberschnalle außen, dazu weiße Söckchen mit Umschlag –
    wie auf den Vorlagen der Entwicklerin; nur Frauen) und `boots_chelsea` (Stiefelette bis über den Knöchel, an beiden
    Seiten ein dunkler Gummizug-Keil, hinten eine Lasche zum Anziehen, dicke dunkle Sohle; Frauen und Männer). Neu in
    `chibi_garments.py`: `shoe_opening` (Schnitt eines Halbschuhs: Oval um den Knöchel), `foot_local`, `slab_grid`
    (flache Teile mit Ober- und Unterseite), `on_piece(…, max_dist)`.
  - **4d Frisuren – Wunsch der Entwicklerin (05.12.2026):** besonders auf Volumen achten (Violettas Zöpfe waren zu
    dünn, die Stirnhaare nicht natürlich); gern stilisiert mit dicken Strähnen wie auf dem Bild mit den 3D-Köpfen
    (`Game design/Kleidung/pinterest_2026-12-04_01.jpg`, unten); **jede Strähne hat einen Ursprung**, nichts sieht aus
    wie ein runder Körper, der nur angeklebt ist; Machart wie die Frisuren aus Disney Dreamlight Valley, so genau und
    natürlich wie möglich nach den Vorlagen. Darum neuer Baukasten `tools/blender/chibi_hair.py` (siehe ASSET_GUIDE)
    und 4d in Etappen: 4d-1 Baukasten + Violetta neu, 4d-2 Bob mit Pony + lang gewellt, 4d-3 Halboffen mit Schleife +
    Messy Bun, 4d-4 die vier alten Passanten-Frisuren (Bob, Dutt, Zöpfchen, Kurzhaar) im neuen Stil.
  - **4d-1 erledigt – Strähnen-Baukasten und Violetta:** Mittelscheitel (von oben sieht man alle Strähnen vom Scheitel
    ausgehen), je Seite 11 Strähnen vom Scheitel über den Kopf zum Zopfansatz hinter dem Ohr (abwechselnd höher wie
    Dachziegel, oben zwei Wülste je Strähne), vorn ein Vorhang aus drei unterschiedlich langen Strähnen über die
    Stirnecken bis zur Wange (die flache Seite zeigt nach vorn); dicke Zöpfe aus drei verflochtenen Strängen
    (etwa 9 cm breit statt 5 cm), Haarband als Ring, Büschel aus vier Strähnen. Haar-Shader matter (seidig statt nass).
    Der Sonnenhut passt sich an das neue Volumen an.
  - **4d-1 nachgebessert (05.12.2026, Wünsche der Entwicklerin):** „zu viel dunkle Kopfhaut, der Kopf muss flächendeckend
    mit Strähnen bedeckt sein, kein breiter Ansatz“ und Vergleich mit Fotos/Zeichnungen echter Scheitel: jetzt 16 Strähnen
    je Seite, die Wurzeln sitzen direkt an der Scheitellinie und steigen dort auf (schmaler Scheitel, Volumen oben),
    oben eine glatte Haarfläche, die sich nach unten in Strähnen teilt, Breiten unterschiedlich. Vorn kreuzen sich die
    vordersten Strähnen beider Seiten (gefällt ihr am besten; ein V an der Stirn hat sie verworfen). Zöpfe: üppiger, oben
    am Kopf etwa 12 cm breit und bis zum Gummi auf gut die Hälfte schmaler („Haare werden nach unten dünner“), die
    breite geflochtene Seite zeigt auf der Brust nach vorn, klare dicke Glieder; Übergang: die Strähnen vom Kopf laufen
    in drei Bündeln (Stirn, Scheitel, Nacken) in die drei Zopfstränge, die mittlere jedes Bündels läuft ohne Absatz als
    Zopfstrang weiter (jeder Strang hat seinen Ursprung am Scheitel); Büschel aus fünf Strähnen.
  - **4d-2 erledigt – Bob mit Seitenscheitel und lang gewellt** (Vorlagen: Foto der Entwicklerin vom 05.12.2026 –
    Bob mit tiefem Seitenscheitel, ohne Pony –, Übersichtsblatt Bild 09 „2. long wavy“): `hair_bob` (die alte
    Passanten-Frisur „Bob mit Pony“) neu aus Strähnen. Erst mit Pony gebaut; die Entwicklerin fand ihn „zu mechanisch und
    regelmäßig“ und wünschte dann den Bob aus ihrem Foto ohne Pony („das funktioniert bestimmt besser mit der
    Modellierung“). Erster Entwurf mit viel Volumen – Rückmeldung: „Seite hängt wie ein Brett“, „zu viel Stirn frei“,
    „die Haare sind viel zu weit vom Kopf entfernt“. Jetzt: tiefer Seitenscheitel auf der linken Seite der Figur,
    daneben hebt sich das Haar etwas an, sonst liegt es dicht am Kopf; zur anderen Seite schwingen die vorderen
    Strähnen im Bogen tief über die Stirn zur Schläfe und hängen neben dem Gesicht bis knapp unters Kinn; auf der
    Scheitel-Seite laufen sie vom Scheitel und vom Haaransatz an der Schläfe über dem Ohr nach hinten und hängen
    dahinter bis zum Kiefer (das Ohr bleibt frei, die Schläfe ist bedeckt); hinten aus dem Wirbel am Ende des Scheitels
    bis in den Nacken. Bis zur Wange folgen die Haare der Kopfform, darunter verschieden tief übereinander (kein
    Brett). Wunsch „bissl runder so wie auf dem Bild, da richten sich die Enden nach innen“: der hängende Teil wölbt
    sich leicht nach außen, alle Spitzen drehen sich auf den letzten 6 cm nach innen zu Kinn und Hals (`BOB_ROUND`).
    **Nachgebessert (05.12.2026):** „Von vorn sieht die rechte Seite viel zu leer aus, als wären die Haare abrasiert –
    unterm/hinterm Ohr mehr Haare, die man von vorn sieht“ und „die Enden zu fransig, lieber dickere Strähnen“: auf
    der Scheitel-Seite hängt das Haar jetzt direkt hinter dem Ohr, etwas weiter außen und stärker gewölbt
    (`BOB_BEHIND`) – von vorn sichtbar bis zum Kiefer; weniger, dafür breitere und dickere Strähnen (`BOB_STRAND`) mit
    stumpfen, runden Spitzen, gleichmäßigere Längen, keine Wellen, die untere Lage schaut nicht mehr vor; die Strähnen
    vom Scheitel enden an der Seite des Hinterkopfs, dahinter liegen nur die aus dem Wirbel (kein Rautenmuster). Natürlich statt
    regelmäßig: Zufall mit festem Startwert für Lage, Breite, Länge, Helligkeit und Spitzen jeder Strähne (mal nach
    innen, mal nach außen), leichter Schwung, darunter eine Lage, die unten unregelmäßig hervorschaut.
    Neu `hair_long_wavy` („Lang gewellt“, nur Frauen): Mittelscheitel wie bei Violetta, Vorhang-Strähnen, Volumen neben
    dem Gesicht; die Haare hängen gerade nach unten, vorn vor den Schultern und Armen, hinten wie ein Vorhang (beim
    Gehen schwingt der Arm in der Lücke dazwischen); Wellen ab Wangenhöhe wie eine flache Schraube (helle und dunkle
    Bänder quer über das Haar), gleichmäßig über benachbarte Strähnen, nach unten stärker; nach unten dünner. Der
    Sonnenhut passt auch über beide.
    **Wunsch der Entwicklerin (05.12.2026):** „Offene Haare werden nicht enger nach unten, nur weil der Körper schmaler
    ist – die hängen einfach gerade nach unten, nicht am Körper anliegend.“ Darum hängen offene Haare jetzt wie mit
    Schwerkraft (`drape`): jeder Punkt genau unter dem vorigen; nur wo Schultern, Brust oder Rücken im Weg sind, legen
    sie sich darüber, darunter hängen sie gerade weiter.
  - **4d-3 erledigt – Halboffen mit Schleife und Messy Bun** (Vorlagen: Übersichtsblatt Bild 09 „6. half up half down“,
    „9. messy bun (loose strands)“, „41. ribbon“, Bild 02 mit dem Dutt und dem gedrehten Haargummi). Neu
    `hair_half_up` („Halboffen mit Schleife“, nur Frauen): vorn wie lang gewellt (Mittelscheitel, Vorhang); das Deckhaar
    läuft in weichen Bögen vom Scheitel zur Schleife am Hinterkopf – die vorderen Strähnen tief über die Schläfe, die
    hinteren über den Oberkopf, dazu vom Haaransatz an der Schläfe über dem Ohr; von oben gesehen geschwungene „U“ statt
    Rauten, keine Strähne kreuzt die andere. Die hinteren laufen unter dem Knoten weiter in ein Büschel, das gewellt
    über das offene Haar fällt (am Knoten schmal zusammengefasst). Die Schleife in Weinrot: Knoten, zwei gefüllte
    Schlaufen, zwei schräge Bandenden. Darunter hängt das Haar offen und gewellt über Schultern und Rücken. Neu
    `hair_messy_bun` („Messy Bun“, nur Frauen): kurzer Mittelscheitel vorn, alle Haare straff zum Dutt oben auf dem Kopf
    (jede Strähne auf ihrem eigenen Weg, wie Längengrade um den Dutt – keine kreuzt die andere), einige etwas locker; der
    Haaransatz läuft hinter dem Ohr bis in den Nacken, dort sind die Strähnen dünn (kein Helmrand). Am Dutt biegen die
    Strähnen nach oben und laufen unter dem gedrehten Haargummi (Beige) zusammengefasst in den Dutt. Der Dutt ist ein
    gedrehter Strang aus sechs Strähnen, zum Ring gewickelt (von oben ein Wirbel), mit zwei losen Schlaufen. Lose
    Strähnen: je Seite zwei gelockte vor dem Ohr bis zum Kinn, je eine kurze im Nacken. Der Sonnenhut passt über keine
    der beiden (Schleife und Dutt sitzen, wo die Krempe aufläge).
  - **4d-4 erledigt (08.12.2026) – Dutt, Zöpfchen und Kurzhaar:** Die alten Passanten-Frisuren sind neu aus Strähnen gebaut,
    damit ist 4d fertig. `hair_bun` („Dutt“) bei Frauen: tiefer Seitenscheitel wie beim Bob, das Haar schwingt weich über die
    Stirn zur Schläfe und läuft über den Ohren zum gedrehten Dutt im Nacken, vor jedem Ohr eine lose Strähne; bei Männern:
    alles zurückgekämmt zu einem kleinen Knoten hinten oben mit dunklem Haargummi. `hair_pigtails` („Zöpfchen“, nur Frauen):
    Mittelscheitel bis in den Nacken, zwei volle, gewellte Zöpfe mit Haargummi und Schleife bis knapp über die Schulter.
    `hair_short` („Kurzhaar“, nur Männer): alles wächst aus dem Wirbel am Hinterkopf, drei Lagen wie Dachziegel, das längere
    Deckhaar schwingt vorn schräg in die Stirn, Seiten und Nacken kürzer. Der Sonnenhut passt über das neue Kurzhaar.
    Nebenbei: Messy Bun schwingt beim Kopfdrehen frei mit (vorher zogen sich die losen Strähnen lang), weniger Dreiecke bei
    gleicher Form (`lean`). Neue Prüfung am Steuer (`vehicle_showroom -- fit`): keine Frisur stößt in einem Auto an; dafür
    sitzt man im Mini 5 cm weiter vorn. Passanten ziehen sich vor dem Wechsel der Figur aus (`ChibiCharacter.undress`).
  - **Kleidung repariert (08.12.2026, beim Prüfen gefunden):**
    - *Hosen:* Wo die Beine dicht stehen, war der Stoff der Innenseite ins andere Bein gerutscht – beim Gehen zog sich ein
      Zipfel quer zwischen den Beinen, bei der weiten Hose am kleinen Mann klappte ein Stück Hosenbein weg (auch an Hose und
      Latzhose). Jetzt bleibt jedes Hosenbein auf seiner Seite (`chibi_outfit.own_side`), und das Bau-Script prüft es.
      Außerdem: Knopf und Gürtelschlaufen der weiten Hose drücken nicht mehr durchs T-Shirt, keine dunklen Flecken mehr an den
      Säumen.
    - *Kragen:* Bubikragen, Rüschenkragen und Rollkragen reichten seitlich bis auf die Schulter, mit Zacken und (kräftige
      Figur) Zipfeln neben dem Hals. Jetzt liegen sie rundum am Halsausschnitt (`neck_base_line`, `neck_rings`), und der Stoff
      liegt zum Ausschnitt hin eng am Hals (`chibi_outfit.snug_neck`).
    - *Latzhose:* Die Träger waren Streifen aus dem Körpernetz am Halsansatz und standen dort hoch wie Bügel. Jetzt eigene
      Bänder (`shoulder_strap`): vorn auf den Latz geknöpft, straff über die Mitte der Schulter, hinten auf dem Bund.
    - *Achseln:* Bei kräftigen Figuren drückte in der Achsel Haut durch das Oberteil. Die Haut unter dem Oberteil hat jetzt
      dessen Farbe (`upper_cloth_color` in `chibi_skin.gdshader`, wie schon bei den Hosenbeinen), auch bei Mustern; unter
      langen Ärmeln auch der Oberarm, unter kurzen (`ClothingData.short_sleeves`) nur bis zum Ärmelende. Der Hosenknopf der
      weiten Hose ist flacher, die Blusen haben über dem Bund etwas mehr Luft (geprüft mit allen Röcken).
    - *Aufgesetzte Teile:* Latztasche, Gesäßtaschen, Riegel der Loafer und Riemchen der Mary Janes haben ein eigenes Gitter,
      das fest auf dem Stück liegt (`overlay`, `plate`), Knöpfe und Schnallen sitzen fest an ihrer Stelle (`button`, `pin`).
      Nahtschatten zeichnet der Shader je Bildpunkt. Die Sohle der einfachen Schuhe flackert nicht mehr mit der Fußsohle.
  - **Strähnen rund (09.12.2026, Wunsch der Entwicklerin):** „Die Grundform der Strähnen ist wie ein Dreieck, dessen Kanten
    sich nach innen biegen – harte Überschneidungen, scharfe Kanten. Lieber ein Quadrat mit runden Ecken oder ein Dreieck mit
    nach außen gewölbten Seiten und runden Ecken.“ Umgesetzt in `chibi_hair._profile`: Kern-Trapez mit leicht gewölbten Seiten,
    rundum um einen festen Halbmesser gewachsen (jede Ecke ein Kreisbogen), im echten Seitenverhältnis gebaut, 16 Punkte (mehr
    an den Rundungen). Die Rille in breiten Strähnen (`lobes`) ist weg, Spitzen werden nie flacher als schmaler. Alle Frisuren
    sparen jetzt gerade Stücke ein (`lean`): ungefähr so viele Dreiecke wie vorher.
  - **4e erledigt (10.–11.12.2026, Design-Runde „22 Verbesserungen“) – Strickjacke:** `cardigan` – offen, V-Ausschnitt,
    Holzknöpfe, aufgesetzte Taschen mit gestickten Blümchen, Bündchen und Saumband, Zopfmuster möglich. Neue Schicht
    `ClothingData.Slot.JACKET`; `hides_top_sleeves` blendet die Ärmel des Oberteils darunter aus (Shader `hide_sleeves`),
    `not_with` verhindert, was durchstoßen würde (Pullover, Puffärmel-Bluse, Latzhose).
  - **4f erledigt (11.12.2026, Design-Runde) – Passanten tragen alles:** Looks als Datenblätter `data/looks/<id>.tres`
    (`OutfitLook`): Landliebe (Cottagecore), Dark Academia, Café und Alltag, Herbst und Strick, Sommerleicht – je Look Stücke
    mit Gewicht, Farben je Platz, Muster, wie oft Strickjacke und Sonnenhut; Gewicht für Frauen/Männer und je Jahreszeit.
    Regeln: `only_with` (Latzhose nur mit Stiefeln – so sieht man nie Bein in Hosenfarbe unter dem Umschlag; Sonnenhut nur über
    Frisuren, die darunter passen), `not_with` in beide Richtungen, Ober-, Unterteil und Jacke nie in derselben Farbe, höchstens
    ein lautes Muster (Karo, Streifen, Blümchen, Flicken). Bei Regen öfter Stiefel (`rain_proof`), kein Sonnenhut
    (`fair_weather`) – nur bei Passanten ohne festes Geschlecht; Stammgäste und Story-Figuren behalten ihr Outfit. Kleider laden
    beim Start im Hintergrund (`Wardrobe.warm_up`). `GameConfig.passerby_looks = false` schaltet zurück auf die Grundstücke.
- **Nächster Schritt:** offen – nächstes Paket (z. B. mehr Stücke für Männer, Wintersachen) nach Wunsch der Entwicklerin.
  Weiter beachten:
  - Ganz aus der Nähe bleibt bei kräftigen Figuren in heller Bluse ein winziger dunkler Keil vorn in der Achsel: Haut, die im
    Grundmodell über der Grenze `TOP_EDGE` liegt (die Arme sind dort waagerecht). Lösung später: eigene Kennung „Arm“ im
    Körpernetz statt Höhe.
