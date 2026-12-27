# Cozy Bücherei – Game Design

## Kurzbeschreibung
Ein gemütlicher Cozy-Simulator in der Ego-Perspektive. Man kauft ein altes, renovierungsbedürftiges
Reihenhaus in einer kleinen englischen Gasse und baut darin Schritt für Schritt eine Bücherei mit
optionalem Café auf. Am Anfang ist nur der erste Raum im Erdgeschoss nutzbar, weitere Räume und ein
Obergeschoss werden mit verdientem Geld freigeschaltet und renoviert.

## Grundprinzipien
- **Entspannt:** ohne Hektik, ohne Zeitdruck, ohne Strafen. Besucher warten geduldig.
- **Ästhetik:** gemütlich, nicht kitschig. Inspiriert von Miniatur-Book-Nooks, in Richtung
  Paralives oder Garden Life. Stimmung entsteht vor allem über warmes, weiches Licht.
  Seit Etappe 4g ein einheitlicher, **stilisiert-realistischer** Look: englische Ladenstraße
  aus Backstein, Sandstein und Putz, lackierte Holz-Ladenfronten mit Goldschrift,
  Schieferdächer mit Gauben – nicht zu süß, mit echten Proportionen und Materialien
  (Stil-Leitfaden: docs/STYLE_GUIDE.md, Bilder in `Game design/`).
- **Gestaltung:** Möbel und Raumteiler frei platzieren, Wände streichen, Böden tauschen.
  Kein freier Wandbau. Gestaltet wird in der Ego-Perspektive (Taste Tab), frei oder mit
  Einrasten. Deko kann auf Ablageflächen stehen oder an Wand und Tür hängen.
  Der Eingangsbereich vor der Tür bleibt frei – für Möbel und (seit Etappe 3k) auch für
  ausgelegte Bücher. Gestaltet wird mit dem, was man besitzt
  (Inventar); Neues kauft man am Theken-Tablet (Laden „Nest & Nook“).
- **Stile:** Zum Start drei Stile: *Dark Academia*, *Minimalistisch* und *Landhaus* (seit Etappe 6;
  vorher Botanisch, Modern, Dark Academia). Möbel tragen Stil-Merkmale. Der Stil dient nur dem
  Einrichten (Filter, Stilanzeige). Verworfen (Etappe 6): Der Stil bestimmt nicht, welche Besucher
  kommen oder welche Musik läuft. Neue Stile lassen sich ohne Code ergänzen (`data/styles/`).

## Bücherei-Wirtschaft

### Geld, Inventar, Shop und Lieferung (seit Etappe 2f)
- **Geld:** Ein zentraler Kontostand (Taler), zum Start 500 Taler. Er steht dezent oben links;
  Einnahmen und Ausgaben erscheinen kurz darunter (+80 / −320).
- **Inventar:** Alles, was mir gehört und gerade nicht im Raum steht. Möbel und Deko werden
  gezählt (z. B. „Bücherregal ×2“). Die Möbel, die zum Start im Raum stehen, gehören mir.
  Seit Etappe 4a startet der Laden fast leer (ich soll ihn selbst einrichten): Es stehen nur
  die feste Theke (mit Kasse und Tablet darauf), ein Samtsessel und ein Deko-Regal da. Alles
  Weitere kaufe ich am Tablet.
  **Farben (seit Etappe 6):** Fast jedes Möbelstück gibt es in 3–5 Farben (Pflanzen in
  verschiedenen Blütenfarben). Jede Farbe ist im Inventar ein eigener Eintrag („Samtsessel ·
  Bordeaux ×1“) und bleibt beim Speichern erhalten.
  Wandfarben, Böden und Decken kauft man einmal und kann sie danach unbegrenzt verwenden;
  ein paar schlichte Farben (Warmer Putz, Kalkweiß, Nebelgrau), ein Boden (Eichendielen) und
  zwei Decken sind von Anfang an da.
- **Theken-Tablet mit Apps** (seit Etappe 3g, neu aufgeteilt in 3h): Auf der Theke steht ein
  Tablet. E öffnet es (Mauszeiger sichtbar, die Figur steht solange still) – als echte
  Tablet-Ansicht in derselben Gestaltung wie das Regal-Menü (gemeinsame Vorlage `TabletFrame`).
  Das Tablet ist zum Schauen und Einkaufen da; Bücher nimmt man über das R-Menü (siehe
  „Regal-Menü“).
  - **Startbildschirm:** große, freundliche App-Symbole mit Namen auf einem ruhigen,
    gemütlichen Hintergrund: Nest & Nook, Bücherladen, Lager, Fassade, Statistik, Tipps & Tricks.
    Oben eine schmale Leiste mit dezent dem Kontostand. In einer App zeigt die Leiste ihr
    kleines Logo und ihren Namen – bei Läden den Ladennamen mit kurzem Untertitel, damit es
    sich wie ein richtiger Laden anfühlt.
  - Ein Klick auf ein Symbol öffnet die App; das **Home-Symbol** oben links führt zurück. Das
    **Kreuz** oben rechts schließt das ganze Tablet. **Esc** (seit Etappe 6d) schließt zuerst nur die
    offene App – sie schrumpft zurück zu ihrem Symbol, und ich lande auf dem Startbildschirm; erst
    dort schließt Esc das ganze Tablet. Beim nächsten Öffnen startet es wieder auf dem Startbildschirm.
  - **Öffnen wie auf einem echten Tablet (seit Etappe 6b):** Das angetippte Symbol wächst weich,
    bis es den ganzen Bildschirm füllt; darauf erscheinen kurz (etwa 1 Sekunde) das Logo, eine
    Begrüßung in der Schrift der App (z. B. „Willkommen bei Nest & Nook“) und ein feiner
    Ladebalken, dann blendet die App ein. Home, Kreuz und Esc lassen sie wieder zu ihrem Symbol
    zusammenschrumpfen. Zeiten in GameConfig (`tablet_app_*`).
  - **Jede App hat ihren eigenen Look (seit Etappe 6b)**, alles im gemütlichen Stil: eigene
    Farben, ein feines Muster im Hintergrund (Leinen, Papier, Linien, Raster, Packpapier, Punkte),
    eigene Schrift für Überschriften, eigene Rundungen von Kacheln und Knöpfen und eine eigene
    Begrüßung. Nest & Nook: warmes Leinen mit Terrakotta; Bücherladen: Packpapier mit Serifenschrift;
    Lager: ruhiges Grün mit Linien; Fassade: helles Architekten-Raster mit feiner Schrift in
    Großbuchstaben; Statistik: Punkte und klare Zahlen; Tipps & Tricks: cremefarbenes Papier.
    Festgelegt im Datenblatt der App (`TabletAppData.style`), die Schriften liegen in
    `assets/ui/fonts/` (frei nutzbar, OFL: Nunito, Fredoka, Playfair, Caveat, Patrick Hand …).
  - In den Apps gilt dieselbe Gestaltung wie im Regal-Menü: Symbol-Knöpfe mit kurzem Tooltip,
    wenig Text, bei jeder Auflösung ganz sichtbar.
  - **Neue Apps** (z. B. später Vorbestellungen, Besucher, Einstellungen) sind leicht: eine
    kleine Szene in `scenes/ui/tablet_apps/` und ein Datenblatt in `data/tablet_apps/` – der
    Startbildschirm zeigt sie von selbst (Reihenfolge, Name, Untertitel, Farbe und Symbol im
    Datenblatt). **Ladennamen ändern:** nur `display_name` im Datenblatt (z. B.
    `data/tablet_apps/books.tres` für den Bücherladen) – das ist die einzige Stelle.
  - **Laden „Nest & Nook“** (Möbel, Deko & Farben; App „furnishing“, Logo: kleines Haus mit
    Herz): oben links zwei Symbole – Kaufen (Tasche) und Verkaufen (Münze).
    - *Kaufen:* alle freigeschalteten Möbel, Deko, Wandfarben, Böden und Decken nach
      Kategorien, als **große Bild-Kacheln** (seit Etappe 6): das Vorschaubild in der gewählten
      Farbe, der Preis klein als Münze in der Ecke, darunter kleine Farbtupfer – ein Klick auf
      einen Tupfer wählt die Farbe vor dem Kauf. Name, Größe, Stil und Beschreibung stehen nur im
      Tooltip (Maus über die Kachel). Über den Kacheln helfen Filter beim Suchen (siehe
      „Filter“). Ein Klick auf die Kachel legt das Stück in der gewählten Farbe in den Warenkorb
      (Möbel auch mehrfach, Oberflächen einmal; − und + ändern die Anzahl); „Bestellen“ bezahlt.
      Reicht das Geld nicht, steht dort freundlich, wie viel fehlt – ohne Strafe.
    - *Verkaufen:* Möbel aus dem Inventar (nicht die im Raum) bringen die Hälfte des Preises
      zurück (Anteil in GameConfig), jede Farbe einzeln. Oberflächen behält man.
  - **„Bücherladen“** (Platzhaltername, ein schönerer gemütlicher Name kommt später; App
    „books“, Logo: Einkaufstasche mit Buch): Bücherpakete je Genre kaufen (siehe „Bücher
    kaufen“), mit eigenem Warenkorb.
  - **App „Lager“:** Übersicht über alle Bücher mit der Sammlung, siehe „Bücher“ unten.
  - **App „Statistik“** (seit Etappe 3h): ein ruhiger Überblick zum gelegentlichen
    Reinschauen, bewusst kein Dashboard: ein paar große Zahlen (Bücher insgesamt, im Regal,
    ausgelegt, im Lager, Titel entdeckt) und schlichte Balken „Bücher je Genre“ in einer
    warmen Farbe. Später kommen Werte dazu, die es noch nicht gibt (Besucher, ausgeliehene
    Bücher je Genre, Kaffee und Kuchen …): Jedes System meldet sie selbst (Gruppe
    `stat_sources`, `get_stats()`); was es noch nicht gibt, erscheint einfach nicht.
  - **App „Fassade“** (seit Etappe 3l, seit Etappe 6b ganz neu; Symbol: Hausfront): Hier gestalte
    ich die Bücherei außen und innen zusammen – Fassade, Pflanzen draußen, Briefkasten und Theke.
    - Oben acht Reiter mit Symbol und einem Wort (seit Etappe 6c): **Mauer** (Wand, Ecksteine),
      **Erdgeschoss** (Verkleidung, Anstrich, Schildbalken, Schaufenster), **Obergeschoss** (Fenster,
      Rahmenfarbe), **Tür** (Türform, Fenster um die Tür, Türfarbe), **Pflanzen** (Blumenkästen,
      Ampeln, Mischung, Fülle), **Draußen** (Markise, Stoff, Deko vor der Bücherei), **Briefkasten**
      (Einwurf außen, Gegenstück innen) und **Theke**.
    - **Freischaltungen (seit Etappe 6c):** Jede Variante ist frei oder gesperrt (Datenblatt-Feld
      „Unlocked“). Gesperrte Kacheln sind grau mit einem kleinen Schloss und lassen sich nicht wählen;
      später schaltet die Geschichte sie frei. Frei sind zu Beginn Backstein beige oder rot, je mit
      oder ohne Ecksteine, und in jedem Bereich die Start-Wahl. Testtaste F11 schaltet alles frei.
    - Darunter je Reiter Reihen **großer Bild-Kacheln** mit wenig Text: Fotos der Teile (Fenster,
      Markisen, Türen, Kästen, Pflanzen, Einwürfe, Theken), gezeichnete Proben für Farben, Putz,
      Ziegel, Bretter, Stein und Stoffmuster. Name und Preis stehen im Tooltip, über der Reihe nur
      der Name der aktuellen Wahl. Pflanzenarten mit mehreren Farben (z. B. Geranien) sind eine
      Kachel mit Farbtupfern darunter.
    - **Neben dem Tablet liegt ein großes, schräg gelegtes Polaroid** (das Tablet rückt dafür nach
      links; seit Etappe 6d): ein **ruhiges Modell der Bücherei** – nur das Haus mit seiner Treppe auf
      dem Gehweg unter blauem Himmel (seit Etappe 6f), ohne Nachbarhäuser, Laternen und Bewegung, die Tür
      immer geschlossen. Es wird nur neu gezeichnet, wenn ich etwas ändere. Die App ist sofort bedienbar;
      das Bild entwickelt sich einen Moment später („Einen Moment …“). Nur in den Reitern
      **Briefkasten** und **Theke** liegt darunter ein zweites Polaroid, langsam drehend: die
      **Theke** bzw. ein **Stück Hauswand mit dem Briefkasten** (außen der Einwurf auf der gewählten
      Fassade, innen das Gegenstück).
    - Alles, was ich antippe, ist erst ein **Entwurf**. Unten zwei klare Knöpfe: **„Bauen“** zeigt
      die Kosten (nur, was sich ändert) und baut erst dann wirklich um – die echte Fassade, die
      Theke und der Briefkasten ändern sich nur hier. **„Abbrechen“** verwirft den Entwurf, es
      ändert sich nichts, und die App schließt sich. Mache ich das Tablet einfach zu, bleibt der
      Entwurf erhalten (auch im Spielstand) und wartet beim nächsten Öffnen.
    - Preise: Erdgeschoss-Verkleidung 160–260, Wand oben 120, Fenster 150 (Erker 300), Markise
      120, Stoff 30, Tür 90, Farben 30–40, Kästen 40, Ampeln 30, Pflanzen 15–20 (Fülle kostenlos),
      Einwurf 20–60, Theke 120–260 Taler.
    - Neue Wahl-Möglichkeiten brauchen keinen Code: Datenblätter in `data/facade/` (FacadeOption),
      `data/return_slots/` und `data/counters/`.
  - **App „Tipps & Tricks“** (seit Etappe 3h): ein kleines, gemütliches Büchlein auf
    cremefarbenem Papier. Zuerst das Inhaltsverzeichnis (Themen mit kleinem Symbol, Pünktchen
    und Seitenzahl: Steuerung, Bücher einräumen, Regale und Fächer, Dekorieren, Einrichten und
    Stile, Einkaufen und Lieferung). Ein Klick schlägt das Thema auf; mit den Pfeilen neben
    dem Büchlein blättert man vor und zurück (über alle Themen hinweg, sanft überblendet), das
    Symbol oben links führt zurück ins Inhaltsverzeichnis. Wenig Text pro Seite, Tasten als
    kleine Kappen, unten ein zartes Symbol des Themas und die Seitenzahl. Alle Texte stehen in
    `data/tips/tips.txt` (Aufbau oben in der Datei: `= Thema | Symbol`, `== Überschrift`,
    Text, `<E>` für Tasten) – dort ergänzen, umschreiben oder umsortieren, ohne Code.
  - Das Tablet gehört fest zur Bücherei: Es ist nicht zu kaufen und lässt sich nicht verkaufen.
- **Lieferung:** Kurz nach der Bestellung (10 Sekunden, GameConfig) stehen die Kartons draußen
  vor dem vorderen Schaufenster (abseits der Eingangstür, damit der Eingang frei bleibt) –
  **ein Karton pro Objekt** (drei Stühle und eine Lampe = vier Kartons) –,
  und ein dezenter Hinweis erscheint: „Lieferung ist da“.
  - **Lieferwagen (seit Etappe 5a):** Die Kartons bringt ein kleiner, rundlicher Lieferwagen
    (mintgrün, große runde Scheinwerfer, ein kleines Lächeln vorn, ein Paket auf dem Dach). Ist
    eine Bestellung fällig, kommt er vom geraden Straßenende herangefahren, hält dicht am
    Bordstein vor der Bücherei, schiebt seine Seitentür auf, und die Kartons hüpfen einer nach
    dem anderen in einem kleinen Bogen an ihren Platz. Mit dem ersten Karton erscheint der
    Hinweis „Lieferung ist da“. Dann schließt er die Tür, fährt weiter und verschwindet hinter
    dem Torhaus. Steht dort, wo ein Karton hinkommen soll, gerade die Spielfigur oder ein
    Passant, kommt er auf den nächsten freien Platz; ist alles besetzt, wartet der Wagen kurz.
    Steht die Spielfigur auf der Fahrbahn, hält er davor an. Was während seiner Fahrt fällig
    wird, bringt er bei der nächsten Fahrt. Was gerade im Wagen ist, wird mitgespeichert und
    nach dem Laden noch einmal gebracht. Ohne Straßenleben (`GameConfig.street_life_enabled`)
    erscheinen die Kartons wie früher direkt.
  - Die Kartons stapeln sich ordentlich: erst nebeneinander an der Hauswand (4 Stapel), dann
    bis zu 3 übereinander, dann eine Reihe davor (seit Etappe 5a höchstens zwei Reihen, damit
    auf dem Gehweg immer ein Durchgang bleibt; danach geht es in die Höhe). Jeder steht leicht
    schief, keiner steckt im anderen. Auch mehrere Bestellungen stapeln sich so weiter; neue
    Kartons füllen Lücken.
  - E auf einen Karton – von jeder Seite und auch von oben: Der Inhalt wandert direkt ins
    Inventar, der Karton hebt sich, dreht sich und schrumpft sanft weg. Wird ein unterer Karton
    eingesammelt, rutschen die oberen nach. Es reagiert immer der Karton, den man ansieht.
  - **Lager-Anzeige** statt Text: Unten rechts erscheint dezent ein kleines Lager-Symbol
    (Häuschen). Darüber ploppt das Bild des Objekts mit einem kleinen „+“ auf, rutscht ein
    kurzes Stück hinein, und das Lager-Symbol federt kurz auf wie eine Blase. Danach blendet es
    nach ein paar Sekunden sanft aus. Mehrere Dinge erscheinen nacheinander (Abstand 0,7 s,
    GameConfig) – das Einsammeln selbst geht sofort, man muss nie warten. Die Bilder entstehen
    automatisch aus den 3D-Modellen (auch für eigene Modelle). Das System ist wiederverwendbar,
    z. B. später für Bücher.
  - Der Lieferort ist ein verschiebbarer Punkt (`Outside/Deliveries` in der Hauptszene);
    Richtung der Stapel im Inspektor, Stapelhöhe und -anzahl in GameConfig.
  - Nichts tragen, nichts einsortieren.
- Geld, Inventar, Bestellungen unterwegs und noch nicht abgeholte Kartons werden mit der
  Einrichtung gespeichert.

### Kategorien und Filter (seit Etappe 2g)
- Kategorien (Reiter): Regale, Sitzmöbel, Tische, Theke, Beleuchtung, Deko, Raumteiler sowie
  Wandfarben, Böden und Decken.
- Unterkategorien:
  - Regale: Bücherregale, Deko-Regale (nur zum Dekorieren, keine Bücher), Wandregale, Vitrinen,
    Schränke und Kommoden
  - Sitzmöbel: Sessel, Sofas, Stühle, Hocker
  - Tische: Beistelltische, Couchtische, Schreibtische, Esstische
  - Beleuchtung: Tischlampen, Stehlampen, Deckenlampen, Wandlampen, Kerzen und Laternen,
    Lichtschalter
  - Deko: Pflanzen, Vasen und Blumen, Teppiche, Bilder und Wandschmuck, Figuren und
    Kuriositäten, Textilien (Kissen, Decken), Geschirr, Aufbewahrung und Organisation, Bücher,
    Buchstützen
- Bei „Nest & Nook“ und im Gestaltungsmodus stehen über den Kacheln kleine runde
  **Symbol-Knöpfe** (seit Etappe 6, Name im Tooltip): „Alle“ und die Unterkategorien, die es
  dort gerade gibt, daneben der Stil-Filter als Farbpunkte – alle Stile, Dark Academia,
  Minimalistisch, Landhaus, Neutral (= ohne Stil-Merkmal).
  Leere Unterkategorien werden nicht gezeigt; sie erscheinen von selbst, sobald es
  passende Objekte gibt (im Gestaltungsmodus: sobald dort etwas im Inventar liegt). Bei schmalen Bildschirmen rutschen die Schaltflächen in eine
  zweite Zeile.
- Beim Wechsel der Kategorie springt die Unterkategorie auf „Alle“, der Stil bleibt.

### Bücher und Regale (seit Etappe 3, echte Bücher seit 3b, freies Einräumen seit 3c)
Grundsatz: Einsortieren soll befriedigend sein, aber nie mühsam. Man **kann** jedes Buch
einzeln an seinen Platz stellen, **muss** es aber nie: Auffüllen, Einräumen und Sortieren
gehen jederzeit mit einem Klick bzw. einem langen E. Kein Zeitdruck, keine Strafe.
Möglichst wenig Text auf dem Bildschirm: kleine Tastensymbole statt Sätzen, ausführliche
Erklärungen nur in der Tastenhilfe im Pausenmenü.

- **Genres** sind Daten (`data/genres/`, ein Datenblatt je Genre): Name, Farbpalette der
  Einbände, passender Stil (freiwillig, zählt noch nicht zur Stilberechnung), Preis eines
  Bücherpakets, freigeschaltet ja/nein, Schriftart und passende Cover-Gestaltungen.
  Umbenennen, hinzufügen und freischalten geht ohne Code.
  - Zum Start frei: Roman, Krimi, Fantasy, Sachbuch, Kinderbuch.
  - Angelegt, aber gesperrt (Freischaltung in Etappe 10): Klassiker, Lyrik, Natur und Garten,
    Philosophie, Science-Fiction, Kochen und Backen, Reisen, Kunst, Geschichte, Achtsamkeit,
    Comics und Graphic Novels.
- **Echte Bücher:** Jedes Genre hat 50 feste Titel (zusammen 800), deutsch und englisch, alle
  erfunden und gemütlich – nichts Düsteres, auch die Krimis sind gemütliche Rätsel
  („Das Rätsel der verschwundenen Teekanne“, „The Case of the Curious Cat“). Sie stehen in
  `data/books/<genre>.txt` (eine Zeile pro Buch: Titel | Motiv) und lassen sich leicht ergänzen.
- Jeder Titel hat eine erfundene Autorin bzw. einen erfundenen Autor, eine feste Größe
  (zufällig, aber immer gleich), Farben, eine **Gestaltung** und ein **Motiv**, das zum
  Titel passt (Leuchtturm, Teekanne, Fuchs, Drache … 71 Motive):
  - classic: Einband mit feinem Doppelrahmen und Goldschrift (Klassiker, Geschichte, Fantasy)
  - picture: großes Bild vor zweifarbigem Hintergrund (Kinderbuch, Reisen, Natur)
  - minimal: helles Papier, farbiger Streifen, große Schrift (Sachbuch, Philosophie, Lyrik)
  - pattern: Muster (Punkte, Streifen, Karos, Wellen) mit hellem Titelschild (Kochen, Kunst)
  - band: Bild oben, helles Titelfeld unten (Krimi, Roman)
  - comic: kräftige Farben, Rasterpunkte und Strahlenkranz (Comics)
  Schriften kommen vom eigenen PC (mit Serifen, ohne Serifen oder verspielt, je Genre).
- **Cover und Buchrücken:** Der Rücken (mit Titel, Bändern und kleinem Motiv) ist im Regal zu
  sehen. Das Cover sieht man, wenn man ein Buch im Regal kurz länger anschaut (etwa 0,5 s,
  `GameConfig.book_info_delay`: kleine, dezente Karte neben der Bildmitte mit Cover, Titel,
  Autor und Genre – nicht bei jedem flüchtigen Blick) und wenn man es in der Hand hält
  (das Buch obenauf mit Cover; nach dem Nehmen oder Wechseln zeigt die Karte es kurz).
- Von einem Titel kann es mehrere Exemplare geben; alle sehen gleich aus. Jedes Exemplar hat
  einen Zustand (vorerst immer „gut“; beschädigte Bücher kommen in Etappe 7).
- **Sammlung:** Bücherpakete bringen zuerst Titel, die ich noch nicht kenne – man weiß nie
  genau, was als Nächstes kommt. Beim Auspacken freut sich ein kurzer Hinweis mit
  („7 neue Titel · Krimi“). Erst wenn alle 50 Titel eines Genres entdeckt
  sind, kommen doppelte (die mit den wenigsten Exemplaren zuerst). Grundlage für das spätere
  Freischalten einzelner Bücher (Etappe 10).
- **Bücherbestand** (getrennt vom Möbel-Inventar): Jedes Buch ist im Lager, in einem Regal,
  im Rückgabekasten oder in meinen Händen. Zum Start liegen 12 verschiedene Titel je freiem
  Genre im Lager (GameConfig).
- **Bücher kaufen:** Am Theken-Tablet gibt es den „Bücherladen“ mit einem Bücherpaket je
  freigeschaltetem Genre (10 Bücher, Anzahl in GameConfig, Preis im Genre-Datenblatt: 35–55 Taler)
  und dem Sammelstand („Sammlung: 12 von 50 Titeln“). Jedes Paket kommt als eigener Karton vor
  die Tür; E packt die Bücher ins Lager (Lager-Anzeige mit Bücherstapel in Genre-Farben).
- **App „Lager“** (seit Etappe 3h, vorher „Bestand“ und „Sammlung“): je Genre auf einen Blick,
  wie viele Bücher ich habe und wo sie sind – mit kleinen Symbolen und Zahlen statt Text:
  Kiste = im Lager, Regal = im Regal, liegendes Buch = ausgelegt, Pfeile = unterwegs (in der
  Hand oder im Rückgabekasten). Unter dem Genre klein, wie viele Titel ich schon entdeckt habe.
  Oben die Summe aller Bücher.
  - **Sammlung:** Der Pfeil rechts klappt ein Genre auf und zeigt seine Sammlung: alle 50
    Titel als Cover-Kacheln, unentdeckte als „?“, darunter klein, wo meine Exemplare gerade
    sind („2 im Lager · 1 im Regal“).
  - Nur zum Schauen: Bücher in die Hand nehmen geht hier nicht (dafür gibt es das R-Menü,
    überall). Getragene Bücher zurück ins Lager: Q halten.
- **Regale:** Bücherregale haben Bretter für Bücher und Deko (das obere Brett bleibt Ablage
  für Deko). Jedes Buch steht **frei** auf seinem Brett – links, rechts, in der Mitte, mit
  Lücken. Ein feines Raster (1 cm, `GameConfig.shelf_grid_step`) hält alles ordentlich.
  Die Maus ist für Bücher da, E für das Menü (seit Etappe 3d):
  - **Buch anschauen:** Es rutscht ein Stück heraus und leuchtet sanft; nach kurzem Hinsehen
    erscheint die kleine Karte. Unter dem Fadenkreuz: Maus rechts „Nehmen“, R „Menü“.
  - **Rechtsklick auf ein Buch:** genau dieses Buch nehmen (auch aus der Mitte) – es kommt
    obenauf auf den Stapel in der Hand. Die anderen bleiben stehen, wo sie sind.
  - **Mit Büchern in der Hand:** Wohin ich schaue, steht eine halbdurchsichtige Vorschau des
    Buchs obenauf. **Linksklick** stellt es genau dort ab. Nah an einem anderen Buch, an Deko
    oder an der Seitenwand rastet es bündig ein (`GameConfig.shelf_snap_distance`). Schaue
    ich zwischen zwei Bücher, schwebt die Vorschau davor; beim Abstellen rücken die Nachbarn
    nur so weit zur Seite wie nötig. Passt es nicht (kein Platz, anderes Genre des Fachs),
    ist die Vorschau dezent rötlich und schüttelt sich beim Klick kurz – ganz ohne Text.
  - **Linksklick halten** (ein Ring füllt sich, `GameConfig.place_all_hold_time`): alle
    getragenen Bücher, die in die Fächer passen, auf einmal einräumen – **dort, wo ich
    hinschaue** (seit Etappe 3f): Sie beginnen in dem Fach und an der Stelle, auf die ich
    schaue, und füllen von dort die freien Plätze dieses Fachs (erst nach rechts, dann nach
    links). Was dort nicht hinpasst (Platz oder Genre), kommt in die nächstgelegenen anderen
    Fächer mit passendem Genre. Was nirgends passt, bleibt in der Hand. Ein kurzer Klick zählt erst beim Loslassen; solange
    der Ring läuft, wird nichts abgestellt.
  - **R** (kurzer Druck, ohne Halten und ohne Ring): Regal-Menü (seit Etappe 3e; seit 3h
    überall, siehe unten). R ist bewusst eine eigene, ruhige Taste – so öffnet sich nie aus
    Versehen ein Menü. E öffnet am Regal nichts, sondern blättert durch die Bücher in der Hand.
  - **Fächer** (seit Etappe 3f statt „Etagen“ – ein Würfelregal hat mehrere Fächer pro Reihe):
    Sie sind von oben links nach unten rechts durchnummeriert (Fach 1, Fach 2 …). Jedes Fach
    hat sein eigenes Genre oder „Gemischt“, z. B. oben „Gemischt“, darunter „Krimi“ und
    „Kinderbuch“. Fächer ohne Genre nehmen jedes Buch.
  - **Automodus** (seit Etappe 3i, Standard für alle Fächer, auch für leere und neue): Steht
    ein Fach auf „Auto“, nimmt es jedes Buch an und übernimmt sein Genre aus den Büchern darin –
    alle vom selben Genre → dieses Genre, verschiedene → „Gemischt“, leer → kein Genre. So
    stelle ich einfach Bücher hinein, ohne vorher etwas festzulegen. Wähle ich ein Genre von
    Hand, ist das Fach darauf festgelegt (nimmt nur Bücher dieses Genres an, auch wenn es leer
    ist). Auto ist kein Genre, sondern ein eigener Schalter (siehe Regal-Menü).
- **R-Menü überall** (seit Etappe 3h): R öffnet das Menü immer, egal wohin ich schaue – so kann
  ich Bücher aus dem Lager holen, ohne vor einem Regal zu stehen (z. B. zum Dekorieren). Es
  ist dasselbe Menü; es erkennt nur, worauf ich schaue:
  - Schaue ich ein Regal an – oder Deko bzw. ein Buch, das darin steht –, gehört es zu diesem
    Regal (alles unten Beschriebene).
  - Schaue ich kein Regal an, steht oben „Bücher“ und „Kein Regal im Blick“; die Regal-Teile
    (Genre je Fach, „Alle Fächer gleich“, Auffüllen, Sortieren, Alle ins Lager) sind dezent
    ausgegraut und nicht anklickbar (Tooltip „Nur am Regal“). Die Ansicht dreht sich nicht.
  - Die **Bücherauswahl** ist immer da: ohne Regal mit allen Genres im Lager, am Regal mit den
    Genres, die in seine Fächer passen. Sie beginnt mit **„Alle Bücher“** (alle Genres
    zusammen, nach Genre und Titel geordnet); in der Liste darunter wählt man ein einzelnes
    Genre (seit Etappe 3k).
  - Jede Cover-Kachel ist **dezent in der Farbe ihres Genres** hinterlegt (Farbe aus dem
    Genre-Datenblatt, Stärke `GameConfig.book_picker_tint`) – so sieht man in „Alle Bücher“
    auf einen Blick, was wozu gehört.
  - **Genommene Bücher bleiben sichtbar** (seit Etappe 3k): Ein Buch, das ich gerade in die
    Hand genommen habe, verschwindet nicht aus der Übersicht, sondern wird leicht ausgegraut
    und bekommt ein kleines Handsymbol. Ein Klick auf diese Kachel legt es zurück ins Lager,
    die Markierung verschwindet. Das gilt für die Bücher, die ich im offenen Menü genommen
    habe.
  - **Mehrere Bücher nacheinander:** Nach einem Klick auf ein Cover bleibt das Menü offen; es
    schließt sich erst, wenn die Hände mit sieben Büchern voll sind (oder mit Esc, R oder dem
    Kreuz). Oben rechts zeigt ein kleiner Stapel, wie viele Bücher ich trage („3 / 7“).
  - Bücher aus dem Lager nimmt man nur hier (nicht am Theken-Tablet).
  - R geht auch im Sitzen; solange das Menü offen ist, stehe ich nicht aus Versehen auf. Im
    Gestaltungsmodus, am offenen Theken-Tablet und in der Pause öffnet R nichts.
- **Regal-Menü als Tablet** (R am Regal, seit Etappe 3f): Es erscheint als Tablet, groß und gut
  lesbar am rechten Bildrand – in derselben Gestaltung wie das Tablet an der Theke (gemeinsame
  Vorlage `TabletFrame`). Es ist immer gleich groß und bei jeder Auflösung ganz zu sehen; eine
  lange Fächerliste lässt sich scrollen. Bewusst schlicht: wenige klare Aktionen.
  - Oben eine Leiste mit **Symbol-Knöpfen** statt langer Textzeilen; fährt die Maus darüber,
    erscheint kurz ein Tooltip mit einem Wort:
    - **Buch aus dem Lager:** Cover-Kacheln der passenden Bücher im Lager direkt auf dem
      Tablet (Pfeil zurück); ein Klick legt das Buch obenauf in die Hand, dann stellt man es
      mit Linksklick an die gewünschte Stelle.
    - **Auffüllen:** Jedes Fach bekommt passende Bücher aus dem Lager, von oben nach unten;
      sie gleiten nacheinander in die freien Plätze (höchstens 2,5 Sekunden), je Genre nach
      Titel sortiert. Gemischte Fächer werden gleichmäßig aus allen Genres befüllt, Fächer
      ohne Genre bleiben leer. Bei „Auto“ zählt das erkannte Genre: Ein Auto-Fach mit Krimis
      bekommt Krimis, ein gemischtes Auto-Fach nur Bücher der Genres, die schon darin stehen;
      leere Auto-Fächer bleiben leer.
    - **Sortieren** (Filtersymbol): Ein Klick öffnet eine kleine Auswahl – nach Genre und
      Titel, nach Titel, nach Autor oder nach Farbe. Die Bücher rücken sanft an ihre neuen
      Plätze (dicht an dicht von links, jedes in ein passendes Fach); Deko bleibt stehen. Das
      Regal merkt sich die gewählte Art (wird gespeichert).
    - **Alle ins Lager:** alle Bücher des Regals zurück ins Lager.
  - Darunter **„Fächer“**: „Alle Fächer gleich“ und alle Fächer untereinander. Jede Zeile:
    Fachname, die Tickbox **„Auto“** (seit Etappe 3i), dann die Auswahlliste für das Genre
    („Gemischt“, Roman, Krimi, Fantasy …).
    - Ist „Auto“ angehakt, zeigt die Auswahlliste das erkannte Genre (leer: „Noch leer“) und
      folgt den Büchern, die hineinkommen oder herausgehen.
    - Die Auswahlliste bleibt immer anklickbar: Wähle ich von Hand ein Genre, geht „Auto“
      aus und das Fach ist festgelegt. Hake ich „Auto“ wieder an, gilt wieder das Genre aus den
      Büchern. Nehme ich den Haken weg, bleibt das Fach bei dem Genre, das es gerade hat.
    - „Alle Fächer gleich“ hat dieselbe Kombi und setzt alle Fächer auf einmal (sind die
      Fächer verschieden, steht dort „Verschieden“).
    - Bücher, die nach einem Wechsel nicht mehr passen, gleiten heraus und gehen ins Lager.
  - **Fach hervorheben:** Fahre ich über die Auswahlliste oder die Tickbox eines Fachs oder klappe die Liste auf,
    leuchtet genau dieses Fach im Regal dezent weiß (wie Möbel im Gestaltungsmodus); bei „Alle
    Fächer gleich“ alle Fächer.
  - **Das Regal bleibt sichtbar:** Beim Öffnen dreht sich die Ansicht sanft ein Stück nach
    rechts (und zoomt bei Bedarf etwas heraus, höchstens bis `GameConfig.shelf_menu_max_fov`),
    sodass das Regal links neben dem Tablet ganz zu sehen ist; die Kamera bleibt dabei an
    ihrem Platz. Beim Schließen gleitet sie zurück. Steht man sehr nah (unter 1 m) vor einem
    breiten Regal, kann sein äußerster Rand knapp hinter dem Tablet liegen.
  - Getragene Bücher räumt man nicht im Menü ein (dafür: Linksklick halten am Regal) und legt
    sie dort auch nicht ins Lager (dafür: Q halten) – jede Aktion hat nur einen Weg.
  - Schließen mit dem kleinen Kreuz oben rechts (wie im Browser), Esc oder R.
- **Genre ohne Schild:** Schaue ich ein Regal an, erscheint unten in der Bildmitte nur das
  Genre-Wort des Fachs, auf das ich schaue (z. B. „Krimi“), in ruhiger Serifenschrift; es
  blendet sanft ein und aus.
- **Deko im Regal:** Im Gestaltungsmodus lässt sich kleine Deko frei entlang der Regalbretter
  stellen (kleine Pflanzen, Kerzen, Figuren, Bilderrahmen, Vasen, Buchstützen …). Nur, was in
  der Höhe ins Fach passt, und nur an freie Stellen: Bücher und Deko überschneiden sich nie.
  Für Regale gibt es im Shop Buchstützen (Holz, Beton), eine Mini-Sukkulente, einen
  Bilderrahmen zum Hinstellen, einen kleinen Globus, eine Kerze im Glas und eine kleine Vase
  mit Lavendel.
- **Leistung:** Alle Bücher eines Regals werden in einem einzigen Rutsch gezeichnet (MultiMesh);
  die Buchrücken kommen aus einem gemeinsamen Bild, das beim Start einmal gezeichnet wird.
  So bleiben auch hunderte Bücher im Raum leicht für den PC.
- **Gestalten:** Verschiebt man ein Regal, bleiben Bücher und Deko darin (auch in der Vorschau
  sichtbar). Räumt man es weg (aufnehmen, Mausrad-Klick), gehen seine Bücher ins Lager und die Deko ins Inventar.

### Bücher in der Hand und Rückgabekasten (seit Etappe 3, neue Steuerung seit 3c/3d/3e)
- Ich trage höchstens **7 Bücher** (`GameConfig.max_carried_books`). Das Buch obenauf sieht man
  unten rechts mit seinem Cover, dahinter die anderen als kleiner Stapel mit echten
  Buchrücken. Sind die Hände voll und ich möchte noch eins nehmen, wackelt der Stapel kurz –
  ohne Text.
- **Tragehinweise:** Solange ich Bücher trage, steht klein am unteren Rand neben dem
  Stapel-Symbol (mit der Zahl): Maus links „Ablegen“, am passenden Regal Maus links mit Ring
  „Einräumen“, Mausrad „Drehen“ (nur dort, wo das Drehen wirkt), E „Blättern“ (nur bei mehreren
  Büchern und wenn E gerade nichts anderes tut), Q mit Ring „Lager“ (je nach Einstellung
  „Hinweise“). Ohne Bücher verschwinden sie. Beim Halten füllt sich der Ring um das Symbol.
- **E blättert** (seit Etappe 3e): E tippen legt das nächste Buch obenauf, **Umschalt + E**
  das vorige. Schaue ich etwas an, das selbst auf E reagiert (Lampe, Lichtschalter, Tür,
  Karton, Sitz, Tablet, Rückgabekasten mit Büchern), hat diese Aktion Vorrang. Am Regal, an
  ausgelegten Büchern oder ohne Ziel blättert E.
- Das **Mausrad** dreht das Buch obenauf vor dem freien Ablegen (siehe „Bücher als Deko“).
- **Q halten:** Alle getragenen Bücher kommen ins Lager.
- **Rückgabekasten** (seit Etappe 3l fest eingebaut, seit 4a in der schrägen Eingangswand): Es
  gibt genau einen, von Anfang an – fest in der schrägen Eingangswand rechts neben der Tür, wie
  ein Briefkasten-Einwurf. Außen sitzt der
  Einwurf, innen eine Klappe zum Herausnehmen. Er wird nicht aufgestellt, nicht gekauft und
  nicht verkauft; davor bleibt ein kleiner Bereich frei (Möbel und Bücher, Vorschau rot).
  - Wie der Einwurf außen aussieht, wähle ich in der App „Fassade“ (schlichter Schlitz, Klappe,
    Holzschild und je Stil einer). Der Ort bleibt vorerst fest; weitere Orte und Varianten lassen
    sich später ergänzen (Varianten: Datenblatt in `data/return_slots/`).
  - **Sauber eingebaut (seit Etappe 6b):** Außen sitzt der Einwurf auf einer eigenen Montageplatte
    mit Rahmen in der Fassade – ohne Lücken, passend zur gewählten Verkleidung (Holz oder Stein).
    Innen sitzt das **passende Gegenstück** (Messingklappe, schlichte Platte, Landhaus-Klappe …)
    oder – wählbar in der App – eine **neutrale Innenklappe**.
  - Platz für **50 Bücher** (`GameConfig.return_box_capacity`). Ist er voll, nimmt er nichts
    mehr an (später regelt das der Kundenverkehr).
  - Er ist immer geschlossen; die Bücher darin sieht man nicht. Schaue ich die Klappe innen
    an, zeigt eine kleine Anzeige neben der Bildmitte ein Buchsymbol mit der Zahl (voll: in
    der Hinweisfarbe).
- Später werfen Besucher von außen ihre ausgeliehenen Bücher ein – auch bei geschlossenem
  Laden. Bis dahin legt die Testtaste **F9** ein paar Bücher bereits entdeckter Titel hinein.
- E an der Klappe (innen): so viele Bücher nehmen, wie in die Hände passen (7); Rechtsklick:
  eines. Dann am Regal: einzeln mit Linksklick abstellen oder alle passenden mit Linksklick
  halten. Was nicht passt, trage ich weiter.
- Ältere Spielstände: Ein früher aufgestellter Rückgabekasten verschwindet (auch aus Inventar
  und Shop); seine Bücher wandern in den festen Kasten, was dort nicht mehr passt, ins Lager.
  Kästen, die noch im Inventar lagen, werden zum Verkaufspreis erstattet, bestellte (noch im
  Karton) zum vollen Preis.
- Keine Eile: Bücher dürfen beliebig lange im Kasten liegen oder getragen werden.

### Bücher als Deko: frei ablegen (seit Etappe 3d)
- Bücher aus der Hand lassen sich nicht nur ins Regal stellen, sondern überall ablegen, wo
  auch Deko hindarf: Tische, Theke, Fensterbank, Sitzmöbel (z. B. auf die Armlehne), Boden und
  andere Ablageflächen. **Linksklick** legt das Buch obenauf genau dorthin, wo ich hinschaue;
  vorher zeigt eine halbdurchsichtige Vorschau, wo es hinkommt (rötlich, wenn es dort nicht
  geht).
- **Vorschau** (seit Etappe 3i ruhig, seit der Design-Runde vom 10.12.2026 neu – das blaue Leuchten gefiel mir nicht mehr):
  Möbel zeigen sich beim Platzieren echt, in ihren eigenen Farben und im Licht des Raums; darüber liegt nur ein feiner, warm-
  heller Rand, der langsam atmet. Geht es dort nicht, wird die Vorschau sanft korallrot. Bücher zeigen sich als Skizze in
  warmem Papierweiß mit feinen Bleistift-Kanten (`GameConfig.preview_opacity`). Die Vorschau wird ein paar Millimeter zur
  Kamera hin gezeichnet, damit sie nie flackert. In allen drei Grafikstufen gleich.
- **Eine Regel für alles** (seit Etappe 3i): Ein Buch darf nie in ein anderes Objekt
  hineinragen – Möbel, Deko, Wände. Überschneidet sich die Vorschau mit etwas, ist sie rötlich,
  und ein Klick lässt sie nur kurz wackeln. Aufliegen und Anlehnen ist erlaubt. Das gilt flach,
  aufrecht und angelehnt gleich; die Vorschau liegt immer dort, wo ich hinschaue (sie springt
  nicht mehr vor ein Möbelstück). Geprüft wird mit den Kollisionsformen der Möbel – darum
  sollen sie zur sichtbaren Form passen (z. B. Leiterregal: die zwei Seitenholme statt einer
  unsichtbaren Rückwand).
- **Flach:** Standardmäßig liegt das Buch flach mit dem Cover nach oben (man sieht das echte
  Cover), ausgerichtet nach meiner Blickrichtung und minimal schräg. Auf ein liegendes Buch
  gelegt, entsteht ein kleiner, leicht versetzter Stapel (höchstens
  `GameConfig.loose_book_stack_max` Bücher).
- **Aufrecht, ganz ohne neue Taste:**
  - Schaue ich auf eine **Wand** (z. B. hinter dem Tisch oder am Boden), lehnt das Buch dort
    an, das Cover zeigt in den Raum (`GameConfig.loose_book_lean_angle`).
  - **Anlehnen an mehr Stellen** (seit Etappe 3j), genauso wie an der Wand: an die Rücken- und
    Armlehnen von Sofas, die Lehnen von Sesseln und Stühlen und an große Blumentöpfe (im
    Datenblatt `books_can_lean`). Das Buch steht dabei auf dem, was darunter ist (Sitzfläche,
    Boden, Tisch). Ist die Lehne niedriger als das Buch (z. B. eine Armlehne), liegt das Buch an
    ihrer Oberkante an.
  - **An einen Bücherstapel** (seit Etappe 3j): Schaue ich auf die Seite eines liegenden
    Stapels, lehnt das Buch daneben – wie leicht heruntergerutscht, oben an der Kante des
    Stapels. (Schaue ich von oben darauf, kommt es wie bisher obendrauf.)
  - An kleiner Deko (Figuren, kleine Vasen …) und an Lampen lehnt nichts an; dort ist die
    Vorschau rot. Frei hochkant hinstellen geht nie – zum Präsentieren gibt es den Aufsteller.
  - Im Bücherregal stehen Bücher in Reihen (das Regal räumt selbst ein); Anlehnen an seine
    Rückwand gibt es dort (noch) nicht.
  - Schaue ich auf eine **Buchstütze** oder ein **aufrecht stehendes Buch**, stellt sich das
    Buch aufrecht direkt daneben, der Rücken zeigt nach vorn – so entstehen kleine Buchreihen
    auf Tischen und der Theke.
  - **Buchstützen** (seit Etappe 3k): Bücher rasten an der Buchstütze ein, nicht umgekehrt.
    Ziele ich knapp neben eine Buchstütze (höchstens `GameConfig.bookend_snap_distance`, 5 cm),
    steht das Buch aufrecht und bündig an ihr (nur ein Hauch Luft). Im Bücherregal stehen
    Bücher ebenso bündig an der Buchstütze; schaue ich mit einem Buch in der Hand direkt auf
    eine Buchstütze im Regal, stellt das Regal das Buch an die Seite, auf die ich schaue.
    **Seit Etappe 6b ist jede Buchstütze ein einzelnes Stück** (Holz mit Bogen und Knauf, Beton-
    Viertelbogen, Messingeule) und wird einzeln verkauft: Man stellt links und rechts neben einen
    Bücherblock je eine, mit beliebigem Abstand. Die flache Seite zeigt zu den Büchern, die Zierde
    nach außen; vorn und hinten sehen gleich aus, darum dreht man die zweite mit dem Mausrad einfach
    um 180°. Im Gestaltungsmodus rückt eine Buchstütze im Regalfach bündig an den Bücherblock heran,
    wenn sie höchstens `GameConfig.shelf_snap_distance` (2,5 cm) daneben steht oder so weit
    hineinragt – aber nie zwischen zwei Bücher. Sonst steht sie genau dort, wo ich hinschaue.
- **Flach auf Polster** (seit Etappe 3j): Auch auf Sofakissen und eine Sofadecke lassen sich
  Bücher flach legen (im Datenblatt `books_can_lie`), wie auf einen Tisch – Cover oben, leicht
  schräg, Stapel möglich.
- **Buch-Aufsteller** (seit Etappe 3j, bei Nest & Nook, 18 Taler): ein schlichter dreieckiger
  Aufsteller aus hellem Holz (Platzhalter). Als Deko darf er überall hin, wo Deko hindarf:
  Theke, Fensterbank, Tisch, Boden, Bücherregal und andere Regale.
  - **Linksklick** auf den Aufsteller (mit Buch in der Hand): Das Buch obenauf legt sich nach
    hinten geneigt hinein, Cover nach vorn (die Vorschau zeigt es vorher).
  - **Rechtsklick** auf das Buch: wieder in die Hand (obenauf).
  - Ein Aufsteller hält genau ein Buch; ist er belegt, ist die Vorschau rot und ein Klick lässt
    sie nur kurz wackeln. Passt das Buch nicht (z. B. Regalbrett darüber zu niedrig), auch rot.
  - Das Buch zählt zum Bestand als „ausgelegt“. Verschiebe ich den Aufsteller (oder das
    Möbelstück, auf dem er steht), wandert es mit; räume ich ihn weg (Mausrad-Klick), geht es ins Lager.
  - Für eigene Modelle: Szene mit dem Knoten `BookStand` und dem Marker `BookSpot` (hintere
    Unterkante des Buchs, +Z nach vorn), Neigung `lean_angle`.
- **Drehen mit dem Mausrad** (seit Etappe 3e): Vor dem Ablegen dreht das Mausrad das Buch
  obenauf um die Hochachse – genauso wie Möbel im Gestaltungsmodus; die Vorschau zeigt die
  Drehung. So liegt ein Buch z. B. quer oder mit dem Buchrücken zu mir, und Stapel lassen sich
  aus unterschiedlich gedrehten Büchern bauen. Die leichte Zufallsschräge kommt dazu.
  - Die Drehung gilt relativ zu meiner Blickrichtung (auf einem Stapel relativ zum Buch
    darunter) und bleibt erhalten, bis ich ein Buch ablege (frei, ins Regal oder ins Lager);
    danach beginnt das nächste wieder gerade. Blättern mit E behält die Drehung.
    Schrittweite: `GameConfig.book_turn_step` (z. B. 5 = fast stufenlos).
  - An die Wand gelehnte Bücher lassen sich ein Stück zur Seite drehen (höchstens
    `GameConfig.loose_book_lean_max_turn`), damit das Cover sichtbar bleibt.
  - Im Regal und in Reihen aufrecht stehender Bücher bleibt der Buchrücken vorn – dort hat das
    Mausrad keine Wirkung.
- **Rechtsklick** auf ein ausgelegtes Buch nimmt es wieder in die Hand; was darauf lag,
  rutscht nach.
- Ausgelegte Bücher gehören zu meinem Bestand („ausgelegt“). Verschiebe ich ein Möbelstück im
  Gestaltungsmodus, wandern die Bücher darauf mit; räume ich es weg (Mausrad-Klick), gehen sie zurück
  ins Lager. Mitten auf ausgelegte Bücher lässt sich kein Möbelstück stellen („Hier liegen
  Bücher.“). Steht eine Buchstütze im Bücherregal, räumt dort das Regal selbst ein.
  Ausgelegte Bücher und Buchstützen werden gespeichert wie bisher; ältere Spielstände laden
  unverändert.
- Wiederverwendbar: Das System (`LooseBooks`, ein Knoten je Raum) ist so gebaut, dass später
  auch Besucher Bücher auf Tischen liegen lassen können, die man dann einsammelt. Im
  Datenformat (`LooseBook`) ist der Zustand „aufgeschlagen“ schon vorgesehen (noch nicht
  umgesetzt).
- Leistung: Alle ausgelegten Bücher eines Raums werden in einem einzigen Rutsch gezeichnet; die
  Cover kommen aus einem gemeinsamen Bild (bis zu 112 verschiedene Titel gleichzeitig mit
  Cover, weitere mit schlichtem Einband in ihrer Farbe).

### Speichern der Bücher
- Gespeichert werden Bestand, Sammlung, Regalinhalte (jedes Buch mit seiner Lage auf dem
  Brett), das Genre jedes Fachs, die gewählte Sortierart jedes Regals, Deko in den Regalen, ausgelegte Bücher (Lage samt gewählter
  Drehung, Haltung, Möbelstück darunter), Inhalt des Rückgabekastens (welche Bücher) samt
  gewähltem Einwurf, die getragenen Bücher und welches obenauf liegt.
- Ältere Spielstände laden weiter: Bücher ohne Lage stehen dicht von links, das bisherige
  Regal-Genre gilt für alle Fächer, ausgelegte Bücher gibt es dort noch keine, sortiert wird
  dort nach Genre und Titel.

### Testtasten (bis es Besucher und Einnahmen gibt)
- **F9:** ein paar Bücher in den Rückgabekasten. **F10:** 500 Taler Testgeld
  (`GameConfig.debug_money_amount`). **F11**: alles freischalten – alle Erweiterungen, Bucharten, Fassaden-Varianten und Seiten im
  Buch der Torgasse (wird gespeichert; die Besuche der Geschichte gehen trotzdem weiter).
- **F1** (seit der Story): Der nächste Besuch der Geschichte kommt sofort; worauf er warten würde, gilt als erledigt. **F2:** eine
  Stunde vor. **F4:** Bildstil. **F12:** Wetter.
- Alle lassen sich zentral abschalten: `GameConfig.debug_keys_enabled = false`.

### Später (Etappe 7)
- Leihgebühren über Leseausweise (Buch abstempeln statt Wechselgeld).
- Mitgliedschaften.
- Café als zusätzliche Einnahmequelle.
- Bücher können kaputtgehen (Reparatur) – der Zustand ist im Buch schon vorgesehen.
- Genres werden nach und nach freigeschaltet (Etappe 10, `BookStock.unlock_genre`).

## Theke
- Gehört seit Etappe 4a **fest zum Laden**: nicht kaufbar, nicht verkaufbar und nicht im
  Inventar (`is_essential` + `is_fixed`). Im Gestaltungsmodus lässt sie sich frei verschieben,
  aber nicht wegräumen (der Mausrad-Klick stellt sie freundlich zurück an ihren Platz).
- Modular: Kasse von Anfang an, dazu das Tablet mit seinen Apps (Nest & Nook, Bücherladen,
  Lager, Fassade, Statistik, Tipps & Tricks). Die Struktur für weitere Theken-Module (z. B.
  Backshop-Auslage, Kaffeeautomat) ist vorgesehen (Knoten „Modules“ in der Theken-Szene,
  `CounterStyle.modules`) – umgesetzt ist davon noch nichts.
- **Welche Theke:** Über das Tablet in der App „Fassade“ wähle ich eine Theke – seit Etappe 6 je
  Stil eine eigene im Bilderbuch-Stil; seit Etappe 6b wie alles in der App erst als Entwurf
  (drehend auf dem Polaroid neben dem Tablet) und mit „Bauen“ (120–260 Taler):
  - *Schlichte Holztheke* (stilneutral, zum Start): Eiche mit drei Feldern vorn.
  - *Bibliothekstheke* (Dark Academia): Walnuss, Pilaster, grüne Lederauflage mit Goldlinie,
    Messing-Fußstange, Messingschild „Ausleihe“, hinten Karteikasten und Messinggriffe.
  - *Helle Theke* (Minimalistisch): weiß mit runden Ecken, Eichenlamellen, helle Eichenplatte.
  - *Landhaustheke* (Landhaus): salbeigrün mit Nut-und-Feder-Brettern, gemalter Blumenranke,
    Kiefernplatte, hinten ein Karovorhang und Porzellanknäufe.
  Hinten (wo ich stehe) haben alle offene Fächer und Schübe mit ein paar Büchern und Kleinkram.
  Die Wahl liegt zentral im Autoload `CounterStyle` und lässt sich leicht auch an anderer Stelle
  aufrufen (z. B. später direkt beim Anschauen der Theke). Ältere Spielstände bekommen die
  passende neue Theke.
- Der Rückgabekasten sitzt seit Etappe 4a fest in der schrägen Eingangswand, rechts neben der
  Tür (siehe oben).

## Tagesablauf
- Verkürzter Tag: 20 bis 30 Minuten Echtzeit pro Spieltag.
- Öffnen-Schild an der Tür, Pause und Vorspulen.

## Story: „Das Buch der Torgasse“ (seit 12.12.2026)
Herr Quast, der Vorbesitzer, ist ans Meer gezogen. Auf seiner Werkbank liegt ein selbst gebundenes Buch – ohne eine einzige Seite.
Die Seiten hat er verschenkt, jede an jemanden aus der Straße: „Wer nach mir kommt, soll nicht nur ein Haus bekommen. Sondern
Nachbarn.“ Wer mich kennenlernt, bringt mir seine Seite. Auf jeder steht eine kleine Geschichte über einen vergessenen Ort am Haus.
Danach kommt Frau Lindemann und bietet an, genau diesen Ort wieder herzurichten. Keine Feen, kein Zauber – nur Menschen.
Das Buch spricht niemand an: Man findet es beim Erkunden auf der Werkbank (seit der ersten Testrunde).

**Der Anfang (umgebaut nach der ersten Testrunde, 13.12.2026):** Frau Lindemann begrüßt mich vor der Tür und führt mich durchs Haus:
Theke, Sessel und Deko-Regal, Werkstatt. Zum Schluss stehen wir innen vor der Ladentür. Dort zeigt sie mir die Klappe des
Rückgabekastens und das Türschild (es hängt jetzt an beiden Seiten der Tür) und gibt mir den Schlüssel – er erscheint groß in der
Bildmitte, mit einer kleinen Melodie. In Bücherei und Werkstatt hängen von Anfang an alte Lampen mit Lichtschaltern; an den
gesperrten Orten stecken handgeschriebene Zettel.

- **Frau Lindemann** (Maklerin, rote Haare, dunkelgrüner Blazer): leitet das Tutorial und bringt alle Erweiterungen. Misst und
  zählt alles, „Häuser lügen nicht“. Am Ende kommt heraus: Als Kind war sie jeden Tag hier – und hat seit 31 Jahren ein Buch nicht
  zurückgegeben.
- **Violetta** (Blumenladen; Latzhose und Strohhut trägt in der ganzen Stadt nur sie): verträumt, herzlich, gibt jeder Pflanze
  einen Namen, weint bei schönen Dingen.
- **Käpt’n Ole** (alter Seemann, Mütze und weißer Bart): brummig, kurze Sätze, weicher Kern. Bringt Herrn Quasts Postkarten.
- **Pim** (rote Zöpfe): sammelt Wörter, die es noch nicht gibt, in einem Marmeladenglas. Redet ohne Punkt und Komma.
- **Professor Nebel**: zerstreuter Sternengucker, kommt nur abends, sucht seine Brille (er hat sie auf).
- **Die Verkäufer**: Bruno (Bäcker, reimt), Trude (Wollladen, Maßband um den Hals, weiß alles), Mabel (Teestube), Amber (Pub),
  Zacharias Zwirbel (Mode, senfgelbes Barett und gezwirbelter Schnurrbart).
- **Herr Quast**: erst nur auf Postkarten, am Ende kommt er zum Lichterfest.

**Ablauf (18 Besuche, der Reihe nach):** Violetta → Lindemann bietet den *Platz vor der Tür* an → Bruno → Ole → Lindemann: *Gasse
und Garten* → Violetta → Mabel → Professor Nebel → Lindemann: *Glasanbau* → Pim → Trude → Lindemann: *Holzhäuschen* → Ole: „Das Tuch
darf ab“ (ich decke den alten Spiegel auf: Am Rahmen stehen Bleistiftstriche aller Kinder der Straße) → Lindemann bringt ihr Buch
zurück → Amber → Violetta → **Lichterfest** im Garten mit allen. Die letzte Seite im Buch gehört mir. Danach geht das Spiel frei weiter.

- **Wann kommt jemand?** Mal nach einer Nacht, mal nach ein paar verliehenen Büchern, mal wenn ein Umbau fertig ist. Das steht auf
  dem Merkzettel am Rand. Nichts lässt sich verpassen: Wer mich nicht antrifft, kommt wieder.
- **Belohnungen:** Seiten für das Buch, alle 11 gesperrten Bucharten, alle gesperrten Fassaden-Varianten, Geschenke ins Lager.
- **Erweiterungen** (App „Lindemann & Co.“ im Theken-Tablet): beauftragen, bezahlen, eine Nacht schlafen, fertig.

  | Reihenfolge | Erweiterung | vorher versperrt durch | Preis |
  | --- | --- | --- | --- |
  | 1 | Platz vor der Tür | altes Gerümpel an der Hauswand | 80 Taler |
  | 2 | Gasse und Garten | Schutt des eingestürzten Torbogens | 250 Taler |
  | 3 | Glasanbau | Bretter vor dem Durchgang, blinde Scheiben | 450 Taler |
  | 4 | Holzhäuschen | vernagelte Tür und Fenster (bis dahin schlafe ich auf dem alten Bett in der Werkstatt) | 350 Taler |
- **Ältere Spielstände** haben keine gesperrten Orte und keine Geschichte (Taste F1 startet sie dort trotzdem).
- Texte zum Ändern: `data/story/chapters.txt` (Besuche), `pages.txt` (Seiten im Buch), `festival.txt` (Lichterfest), `intro.txt`
  (Schlüsselübergabe).

## Steuerung
**Grundregel:** Jede Interaktion in der Spielwelt läuft über die Taste E. Man muss dafür nicht
eine bestimmte Stelle treffen: Wer auf irgendeinen Teil eines Objekts schaut (von vorn, der
Seite, hinten oder oben), kann es benutzen. Ausnahme Bücher (seit Etappe 3d): Rechtsklick
nimmt ein Buch, Linksklick legt das Buch obenauf ab (ins Regal oder frei auf Tisch, Boden …),
Linksklick halten am Regal räumt alle passenden ein, das Mausrad dreht das Buch vor dem
Ablegen (nur im Spiel; der Gestaltungsmodus hat eigene Tasten, siehe dort). Hat das angeschaute
Objekt keine eigene E-Aktion, blättert E durch die Bücher in der Hand. Das Regal-Menü öffnet
die eigene, ruhige Taste R – so öffnet sich nie aus Versehen ein Menü; seit Etappe 3h geht R
überall (ohne Regal im Blick nur mit der Bücherauswahl).
Schaut man auf etwas Interaktives, erscheint unter der Bildmitte nur ein kleines, weiches
Tastensymbol (abgerundetes E, R, Q oder eine Maus, auch mit hellem Mausrad) mit höchstens
einem Wort daneben („Nehmen“,
„Öffnen“, „Sitzen“). Halte-Aktionen haben einen feinen Ring um ihr Symbol, der sich beim
Halten füllt. In den Einstellungen unter „Hinweise“: Aus, Nur Symbole oder Symbol mit Wort
(Standard).
Esc schließt immer zuerst das, was gerade offen ist (Gestaltungsmodus, Tablet, Regal-Menü, Menüs).
Nur wenn nichts offen ist, öffnet Esc das Pausenmenü.

| Taste          | Aktion                                         |
|----------------|------------------------------------------------|
| W A S D        | Laufen                                         |
| Umschalt       | Schneller laufen (gedrückt halten)             |
| Leertaste      | Springen (etwa 0,8 m hoch, weich); im Sitzen: aufstehen |
| Strg           | Hocken (gedrückt halten), langsamer laufen     |
| Maus           | Umsehen                                        |
| E              | Interagieren (Objekt in der Bildmitte): Lampen und Kerzen schalten, hinsetzen, Tür öffnen/schließen, Karton auspacken, Theken-Tablet öffnen, Bücher aus dem Rückgabekasten nehmen (Klappe innen neben der Tür), Katzen streicheln |
| E beim Tragen  | Anderes Buch obenauf (Umschalt + E: zurück) – wenn das Angeschaute nichts mit E macht |
| R              | Bücher-Menü als Tablet, überall: Bücher aus dem Lager nehmen; am Regal auch Genre je Fach, auffüllen, sortieren (noch einmal R, Esc oder das Kreuz schließt es) |
| Rechtsklick    | Buch nehmen (Regal, Tisch, Boden, Rückgabekasten) – bis zu 7 tragen |
| Linksklick     | Buch obenauf genau dort ablegen, wo ich hinschaue (Regal, Tisch, Boden …) |
| Linksklick halten | Am Regal: alle passenden Bücher einräumen – ab dem Fach und der Stelle, auf die ich schaue |
| Mausrad        | Beim Tragen: Buch vor dem Ablegen drehen (flach oder angelehnt) |
| Q halten       | Alle getragenen Bücher ins Lager legen         |
| Tab            | Gestaltungsmodus (Inventar) öffnen/schließen   |
| F3             | Bilder pro Sekunde anzeigen/ausblenden         |
| F9             | Test: zufällige Bücher in den Rückgabekasten (bis es Besucher gibt) |
| F10            | Test: 500 Taler dazu                           |
| Esc            | Schließt, was offen ist – sonst Pausenmenü     |

### Im Gestaltungsmodus
Unten erscheint das **Inventar**: nur Dinge, die gerade im Inventar liegen – seit Etappe 6 als
große Bild-Kacheln in der Farbe des Stücks, die Anzahl (×2) klein in der Ecke, Name und Werte
nur im Tooltip; die Reiter und Filter sind runde Symbol-Knöpfe. Die Leiste lässt sich scrollen und
passt sich jeder Bildschirmgröße an.
Was ganz im Raum steht, erscheint dort nicht (so bleibt es auch bei sehr vielen Objekten
übersichtlich); Wandfarben, Böden und Decken, die mir gehören, sind immer da. Ist ein Reiter
leer, steht dort freundlich: „Hier ist noch nichts. Bei „Nest & Nook“ am Theken-Tablet findest du mehr.“
Platzieren nimmt eins aus dem Inventar; Aufnehmen und Weglegen (Mausrad-Klick) legen es zurück –
samt allem, was darauf steht.

Bedienung (seit Etappe 6b, Wunsch nach dem Test von Etappe 6): **Das Umsehen ist immer an die
Maus gebunden** – wie beim Herumlaufen, ohne Umschalten. In der Bildmitte sitzt ein kleiner, dezenter
Punkt; das Möbelstück, das ich anschaue, leuchtet sanft und warm auf (zarter heller Rand), darüber
steht kurz sein Name.
- **Auswählen mit der Tastatur:** Y und X wechseln die Kategorie (Y zurück, X vor, rundherum),
  C und V das Möbelstück in der Kategorie (C zurück, V vor). Vor dem ersten und nach dem letzten
  liegt ein leerer Platz „nichts ausgewählt“ (vorn in der Leiste, gestrichelter Kreis) – dort gibt es
  keine Blaupause, danach geht es wieder von vorn los. Die Inventarleiste bleibt immer sichtbar:
  Die gewählte Kategorie ist hell umrandet und steht mit Namen daneben, das gewählte Möbelstück hat
  einen kräftigen goldenen Rahmen und rückt ins Bild.
- **Abstellen:** Die Blaupause folgt dem Blick, Linksklick stellt hin. Ist noch eins im Inventar,
  bleibt es in der Hand (gleiche Drehung) – sonst ist danach nichts ausgewählt.
- **Aufnehmen:** Rechtsklick auf das angeschaute Möbelstück nimmt es auf (die Anzahl im Inventar
  steigt um eins). Was ich vorher hielt, gebe ich dafür ab: Neues bleibt im Inventar, ein
  aufgenommenes Möbelstück geht an seinen alten Platz zurück.
- **Weglegen:** Ein Klick auf das Mausrad legt weg, was ich in der Hand habe – keine Blaupause mehr.
  Ein aufgenommenes Möbelstück kommt dabei ins Inventar, samt allem, was darauf steht (so räumt man
  weg); die Theke gehört fest zum Laden und geht an ihren Platz zurück.
- **Filter:** F öffnet den Filter über der Leiste (Unterkategorien und Stile als Symbol-Knöpfe). Nur
  solange er offen ist, ist der Mauszeiger frei – dann lassen sich Filter und Kacheln anklicken.
  F oder Esc schließt ihn, danach ist das Umsehen wieder an der Maus. Aktive Filter stehen als kleine
  Symbole neben dem Namen der Kategorie.
- **Tastenhilfe:** Unten am Rand eine kleine Zeile mit Symbolen und je einem Wort (Kategorie, Möbel,
  Aufnehmen, Ablegen, Drehen, Weglegen, Filter, Raster, Hilfe). H blendet sie aus und ein (bleibt
  gespeichert, auch unter Einstellungen → Oberfläche); ausgeblendet bleibt nur ein dezentes „H Hilfe“.
- Die Statuszeile über der Leiste zeigt nur kurz den Namen (z. B. „Kleiner Globus ×1“) oder, warum es
  gerade nicht passt („Zu hoch für dieses Fach.“, „Hier stehen Bücher.“).

| Taste                    | Aktion                                                         |
|--------------------------|----------------------------------------------------------------|
| Tab / Esc                | Gestaltungsmodus schließen (Gehaltenes geht zurück; Esc schließt zuerst einen offenen Filter) |
| Maus                     | Umsehen (immer)                                                |
| Y / X                    | Kategorie zurück / vor                                         |
| C / V                    | Möbelstück zurück / vor (dazwischen: nichts ausgewählt)        |
| Linksklick               | Abstellen bzw. Abschnitt streichen/belegen                     |
| Linksklick halten + ziehen | Mehrere Wand-, Boden- oder Deckenabschnitte nacheinander     |
| Umschalt + Linksklick    | Wand: ganze Wand · Boden/Decke: Füllwerkzeug (wie Farbeimer)   |
| Rechtsklick              | Angeschautes Möbelstück aufnehmen                              |
| Mausrad                  | Drehen                                                         |
| Mausrad-Klick            | Weglegen (keine Blaupause mehr; Aufgenommenes ins Inventar)    |
| F                        | Filter auf/zu (nur dann ist der Mauszeiger frei)               |
| G                        | Einrasten an/aus (Raster 1/9 m ≈ 11,1 cm und 15°-Schritte)      |
| H                        | Tastenhilfe am unteren Rand aus/ein                            |

### Gestaltungsregeln
- Standard: frei platzieren und stufenlos drehen. Mit G rastet alles am Raster ein.
- Ein ausgewähltes Objekt zeigt mit der Vorderseite zum Spieler; eine Drehung mit dem Mausrad
  bleibt relativ zur Blickrichtung erhalten, bis es platziert ist.
- Jedes Objekt legt fest, wo es hindarf: Boden, Ablagefläche, Wand, Tür, Decke, Fenster.
  Jedes Möbelstück legt fest, welche Ablageflächen es hat (Tische, Regalbretter, Sitzflächen,
  Armlehnen). Auch die Fensterbank ist eine Ablagefläche.
- **Vorhänge und Gardinen (seit Etappe 6c):** in „Nest & Nook“ unter Textilien – Gardine (zart,
  durchscheinend), Schals (schwerer Stoff seitlich), Scheibengardine (nur unten) und gebundene
  Vorhänge, je in vier Farben. Sie rasten im Gestaltungsmodus nur an Fenstern ein (innen vor einem
  Schaufenster, je Fenster einer) und passen sich der Fensterform an: gerade Stange über dem Fenster,
  gerade Bahnen bis knapp über die Fensterbank. Seit Etappe 6f hängen sie **vor** der Fensterbank (lange
  Halter) – Deko auf der Fensterbank steht nie im Stoff. Wechselt die Fensterform in der App „Fassade“,
  passen sich die Vorhänge von selbst an.
- Der **Türkranz** hängt an jeder Tür, auch vor Glas – an einem kleinen Haken mit Band. Seit Etappe 6f rastet
  er immer **mittig** auf dem Türblatt ein, in fester Höhe (1,55 m), auf der Seite, auf die ich schaue – er
  springt nicht mehr mit dem Blick hin und her.
- Was auf einem Möbelstück steht, wandert beim Verschieben mit.
- Wände werden in senkrechten Abschnitten gestrichen (Standard 1 m breit). Boden und Decke werden
  in Abschnitten von 3 x 3 Rasterfeldern (1/3 m) gestaltet; der Raum (6 x 8 m) geht darin ohne
  Rest auf (18 x 24 Abschnitte).
- Füllwerkzeug (Umschalt + Klick bei Boden und Decke): füllt alle zusammenhängenden Abschnitte
  mit demselben Belag wie der angeklickte – wie der Farbeimer in Paint. Grenzen sind Wände und
  Abschnitte mit anderem Belag; nur direkte Nachbarn zählen, nicht diagonale. Ohne Grenze wird
  der ganze Raum gefüllt.
- Hervorhebung: Worauf man im Gestaltungsmodus zeigt und was man mit E benutzen kann, wird
  dezent aufgehellt (feiner heller Rand) – das Objekt bleibt gut erkennbar.

### Stil
- Stil-Merkmale sind bei allen Objekten freiwillig: Möbel, Deko, Wandfarben, Böden, Decken und
  später Fenster und Türen. Ohne Stil-Merkmal ist ein Objekt stilneutral und zählt nicht mit.
- Bei Möbeln und Deko sind Stil-Merkmale die Regel. Stilneutral sind schlichte, praktische Dinge
  (Lichtschalter, Kasse/Theke, später z. B. das Tablet).
- Die bisherigen Wandfarben, Böden und Decken sind stilneutral. Besondere Designs (z. B. eine
  Dark-Academia-Holzvertäfelung) bekommen später Stil-Merkmale; jede verwendete Oberfläche mit
  Stil zählt dann wie ein Möbelstück.
- Die Stil-Anteile stehen oben im Bild, solange der Gestaltungsmodus offen ist.
- **Die Stile (seit Etappe 6):** jeder Stil ein Datenblatt in `data/styles/` (Name, Erkennungsfarbe,
  Symbol, Reihenfolge). Ein neuer Stil = eine neue Datei; er erscheint von selbst in Filtern,
  Stilanzeige und im Inspektor. Bestehende Objekte haben ihren am besten passenden neuen Stil
  bekommen (Botanisch wurde meist Landhaus, Modern wurde Minimalistisch).
  - *Dark Academia:* Studierzimmer und alte Bibliothek – Walnuss, Leder, Messing, Bordeaux,
    Flaschengrün, Dunkelblau, Bankerlampen, Kerzenlicht, Globen, Büsten, Landkarten.
  - *Minimalistisch:* ruhig und aufgeräumt – helles Holz, Weiß, Grau, gedeckte Akzente, klare, aber
    weiche Formen, wenig und dafür schöne Deko.
  - *Landhaus:* ländlich, warm und bewohnt (Cottage, Shabby Chic) – bemaltes Holz, Creme, Salbei,
    Rosa, Karo- und Blümchenstoffe, Spitze, Körbe, Emaille, Keramik, Trockenblumen.
  - Pflanzen gibt es in allen Stilen reichlich (Botanisch als eigener Stil entfällt).
- Der Stil dient nur dem Einrichten: Er bestimmt nicht, welche Besucher kommen oder welche Musik
  läuft (Idee in Etappe 6 verworfen).

### Licht
- Alle Lichtquellen lassen sich mit E schalten (gemeinsames System `LightSource`).
- Elektrische Lampen (Steh-, Kugel- und Deckenlampen) blenden sanft auf und ab.
  Kerzen und Laternen werden einzeln angezündet und gelöscht; die Flamme erlischt sanft.
- **Flammen wie Feuer (seit Etappe 6d):** Alle Flammen (Kerzen, Kerzenlaternen, Kamin) zittern,
  flackern und wiegen sich sanft – jede ein wenig anders, stilisiert im gezeichneten Look (heller Kern,
  warmer Rand). Ihr Licht flackert passend mit. Neue Kerzen und Feuer können das von selbst. Das
  **Kaminfeuer** (seit Etappe 6f) besteht aus vielen breiten Feuerzungen in Orange und Gelb, die nach oben
  züngeln und lodern.
- **Kamin (seit Etappe 6d):** in „Nest & Nook“ für jeden Stil einer – Marmorkamin (Dark Academia,
  Säulen, gusseiserner Bogen, Messinggitter), schlichter Putzkamin (Minimalistisch, schmales
  Eichenbrett), Feldsteinkamin (Landhaus, dicker Eichenbalken) –, je in vier Farben. Jeder Kamin hat seit
  Etappe 6f eine echte **Brennkammer** mit Tiefe: Rückwand und schräge Seitenwände aus Schamottziegeln, die
  unten im Feuerschein warm glühen und oben verrußt sind. Mit E brennt das Feuer (Holzscheite kreuz und
  quer auf dem Rost, darunter ein Glutbett, glimmende Stellen an den Scheiten, lodernde Feuerzungen und ein
  paar aufsteigende Funken, die unter der Decke der Brennkammer verglühen) und erlischt sanft wieder – dann
  wird auch die Glut dunkel; es wirft warmes, flackerndes
  Licht und knistert (sobald eine Datei `assets/audio/ambience/fireplace.ogg` da ist). Auf dem Sims
  lässt sich Deko abstellen. Der Lichtschalter behandelt den Kamin wie Kerzen (nur mit der Option in
  GameConfig). Schatten wirft das Feuer nur auf der Grafikstufe „Hoch“.
- Ein Lichtschalter an der Wand schaltet alle elektrischen Lampen im Raum: Ist mindestens eine an,
  gehen alle aus, sonst alle an. Auf Wunsch auch Kerzen und Laternen (Option in GameConfig).
- Deckenlampen hängen an der Decke und lassen sich aus etwas größerer Entfernung schalten.

### Sitzen
- E auf ein Sitzmöbel: Man setzt sich, die Kamera gleitet sanft auf Sitzhöhe. Umsehen geht weiter,
  aufstehen mit E oder einer Bewegungstaste.
- Jedes Sitzmöbel hat eigene Sitzplätze (das Sofa drei). Sie merken sich, ob sie besetzt sind –
  später setzen sich dort auch Besucher hin.

## Das Haus
- Altes englisches Eckhaus an einer Straßenecke (seit Etappe 4a). Der erste Raum ist ein
  Eckladen im Londoner Stil: ein Rechteck von 6 x 8 Metern, 3,2 Meter hoch (Raumhöhe in
  GameConfig), bei dem die vordere linke Ecke abgeschrägt ist. In dieser schrägen Wand sitzt
  mittig die Eingangstür. Das Mass der Schräge steht in `GameConfig.corner_cut` (2,0 m) und
  legt fest, welcher Bereich bebaubar ist – die abgeschnittene Ecke bleibt frei. Die
  Eckposition ist bewusst gewählt: Der Laden soll sich später nach hinten und oben erweitern
  lassen, ohne dass Nachbarhäuser im Weg stehen.
  Die Schräge verläuft durchgehend vom Boden bis zur Decke: auch Boden und Decke sind in der
  Ecke abgeschrägt (seit Etappe 4b), sodass der Raum ein sauberes Fünfeck ist. Boden- und
  Deckenbelag enden genau an der Schräge (seit Etappe 4c; vorher ragten Ecken der Belagfelder
  als kleine Zacken durch die Wand nach draußen).
- Die vordere, die linke und die schräge Wand stoßen auf Gehrung zusammen wie bei einem
  Bilderrahmen (seit Etappe 4c): Von außen ist die Hauswand eine durchgehende, glatte Fläche
  mit zwei sauberen Knicken, ohne vorstehende Kanten – über die volle Hausfläche.
- **Obergeschoss (seit Etappe 4c):** Von außen sieht das Haus wie ein richtiges englisches
  Eckhaus aus: Über dem Laden steht ein Obergeschoss mit derselben Grundfläche (inklusive der
  Schräge), mit einfachen Fenster-Platzhaltern (über der Tür eins, vorn zwei, links drei) und
  einem schlichten Walmdach mit weißer Traufkante, das rundherum gleich geneigt ist und oben
  flach endet. Die Fassade ist flach und glatt; das Aussehen gestalte ich später. Betreten
  kann man vorerst nur das Erdgeschoss – das Obergeschoss ist eine geschlossene Hülle. Es ist
  so gebaut, dass es später als freischaltbare Etage ausgebaut werden kann. Anzahl und Höhe
  der Obergeschosse stehen in GameConfig (`upper_floor_count` = 1, `upper_floor_height` = 3,0 m).
  Die Decke im Laden bleibt, wie sie ist. Seit dem Stil-Umbau (Etappe 4h) zeigt das Fassaden-Modell
  das Obergeschoss aus braunen Ziegeln mit Bogenfenstern und Blumenkästen und ein Walmdach aus
  Ziegelreihen (siehe „Die Welt im Bilderbuch-Stil“).
- **Fassade seit Etappe 6c:** Es gibt immer eine vollständige, geschlossene Fassade. Zu Beginn ist
  die Bücherei ein **altes, heruntergekommenes Backsteinhaus** – bröckelnder Putz, abgeplatzte
  Stellen, verwitterte Farbe an Tür, Rahmen und Schildbalken, Risse, fehlende Steine, etwas Moos –
  charmant, nicht gruselig. Nach und nach wird sie schöner:
  - *Mauer:* Alter Backstein, Backstein beige, rot oder braun, Putz (weiß, creme, rosé), Rauputz,
    Naturstein, Holzbretter (natur, gestrichen); Ecksteine Sandstein, grau oder keine.
  - *Erdgeschoss:* „Mauerwerk wie oben“, Holzfront klassisch, Nut und Feder, viktorianisch (in
    Anstrichen) oder Naturstein; **Schildbalken** eigens wählbar (Anstriche, Eiche natur, Stein hell
    oder grau); **Schaufenster:** Sprossenfenster, ganz aus Glas, Bogenfenster, Oberlichtfenster (große
    Scheiben unten, eine Reihe kleiner Scheiben oben), dreiteiliges Fenster (große Mittelscheibe, schmale
    Seitenfelder mit Sprossen), Fenster mit Schrägecken (oben abgeschrägt, kleine Scheiben im Oberlicht) oder
    Erkerfenster. Alle sind unten gerade, die Fensterbank reicht über die ganze Breite. Das Rundfenster ist
    seit Etappe 6f entfernt (Fensterbank zu kurz, Deko schwebte und hing im Vorhang).
  - *Obergeschoss:* Sprossenfenster, ganz aus Glas, Bogenfenster, Fenster mit Schrägecken (statt des
    Rundfensters) und Erker, Rahmen in sieben Farben.
  - *Tür:* Kassettentür, Glastür, Bogenglas-Tür, Landhaustür, Rundbogentür mit Glas oder
    Rundbogen-Landhaustür; **Fenster um die Tür:** Oberlicht, Seitenlichter, beides oder keins. Die
    Maueröffnung passt sich der Tür an.
  - Wand, Ausschnitt, Rahmen, Glas, Fensterbank und Vorhang entstehen aus **einem** Umriss je Fenster –
    darum passen sie innen wie außen ohne Lücke zusammen, auch bei Bogen- und Schrägeckfenstern und beim
    Erker (der innen eine tiefe Fensterbank bekommt).
  - Die **Ladentür** schließt seit Etappe 6f gegen einen Anschlag (schmale Leiste am Rahmen) – durch die Fuge
    zwischen Tür und Rahmen sieht man nicht mehr hindurch; die Pfosten über und neben der Tür laufen bündig
    aus dem Rahmen weiter.
  - *Pflanzen draußen:* sechs fertige **Mischungen** – Farbenfroh, Ganz grün, Pastell, Wild und
    rankend, Bauerngarten, Weiß und Grün –, in jedem Kasten und jeder Ampel anders angeordnet, dazu
    die Fülle (dezent, üppig, überquellend).
  - *Draußen:* Markisen (bewegen sich im Wind genau wie bei den anderen Läden – der Stoff ist an
    Kasten und Stange fest, nur die Bahn und der Volant schwingen) und **Deko vor der Bücherei** in
    drei Bereichen, frei kombinierbar, jeder auch mit „nichts“ (seit Etappe 6d, Plätze seit 6f neu):
    **Pflanzen auf der Treppe** (Töpfe; oder ein Lorbeerbäumchen im Holzkübel auf dem Podest – statt der
    früheren Laterne – mit Töpfen auf den Stufen), **Pflanzen auf dem Gehweg** (Kübel an den Hausenden;
    Töpfe vor dem Schaufenster, so weit vorn, dass auch ein Erker frei bleibt) und **Sitzgelegenheit**
    (Bank an der Gassenwand zwischen Schräge und linkem Fenster; kleiner Holzstuhl leicht schräg zwischen
    vorderem Fenster und Treppe – niedriger als die Brüstung, er verdeckt die Schaufenster nie). Jeder
    Bereich hat einen festen, freien Platz, der mit jeder Kombination, jedem Erdgeschoss und jedem
    Fenster (auch dem Erker) frei bleibt. Der Aufsteller mit Kreidetafel ist seit Etappe 6f vorerst
    entfernt (Wunsch). Auf Bank und Stuhl kann ich mich mit E setzen, Passanten setzen sich von selbst; um
    alles andere gehen sie herum.
- **Fassade gestalten (seit Etappe 6b):** Die Fassade ist ein Baukasten, alles frei kombinierbar
  (App „Fassade“):
  - *Erdgeschoss:* Holzverkleidung klassisch mit Feldern, Nut und Feder oder viktorianisch (hohe
    Felder mit Bogen und Goldkante) – in sechs Anstrichen (Bücherei-Grün, Nachtblau, Bordeaux,
    Creme, Salbei, Kohlschwarz) – oder Naturstein (hell, grau).
  - *Obergeschoss:* Ziegel (braun, rot), Putz (weiß, creme, rosé), Rauputz, Naturstein oder
    Holzbretter (natur, gestrichen; dann ohne Ecksteine).
  - *Fenster oben:* Bogenfenster, Sprossenfenster oder Erker; Rahmen in sechs Farben.
  - *Markisen* über den Schaufenstern: keine, mit Volant, Korbmarkise oder Kastenmarkise; Stoffe
    gestreift (rot, grün, blau), uni (Senf, Salbei, Terrakotta), Karo blau oder Blümchen.
  - *Tür:* Glastür, Kassettentür, Bogentür oder Landhaustür, in sechs Farben.
  - *Pflanzen draußen:* Blumenkästen (Holz, Zink, Terrakotta, Weidenkorb) mit Geranien, Petunien,
    Begonien, Fuchsien, Lobelien, Heide, Stiefmütterchen, Kräutern, Efeu oder bunt gemischt (je in
    mehreren Farben), Ampeln (Tonschale, Draht mit Moos, Weidenkorb) mit Hängepflanzen, dazu die
    Fülle: dezent, üppig oder überquellend.
- **Fassade (seit Etappe 4g):** eine alte englische Ladenfront aus dunkelgrün lackiertem Holz:
  Sockelfelder, Pilaster mit Konsolen, Holzvertäfelung neben den Fenstern, ein Schildband mit
  „Bücherei“ (über der Tür „Willkommen“ – beides Bilder, die ich selbst gestalte), Gesims,
  Wandlaternen und Hängekörbe; das Obergeschoss ist aus Backstein. Die Fenster reichen fast
  bis zum Boden (0,30 bis 2,60 m), damit man von draußen hineinschaut; die Fensterbank sitzt
  jetzt tief und bleibt eine Ablage für Deko und Bücher.
- In der unteren (vorderen) und in der linken Wand sitzt je ein großes englisches
  Sprossenfenster (seit Etappe 4g 0,3 bis 2,6 m, vorher 0,8 bis 2,6 m): ein Gitter aus vielen kleinen Scheiben, als einfacher
  Platzhalter mit angedeuteter Form. Der Rahmen steht auf beiden Seiten etwas vor der Wand und
  ist von innen und außen sichtbar; durch das Glas schaut man von beiden Seiten hindurch (seit
  Etappe 4c auch beim linken Fenster von innen). Auch der Türrahmen ist seit Etappe 4c von
  beiden Seiten zu sehen (vorher steckte er ganz in der Wand).
- Die Eingangstür ist eine klassische Ladentür mit Sprossenfenster im oberen Teil, verglasten
  Seitenteilen und einem Oberlicht rundherum. Fenster und Tür sind eigene, leicht
  austauschbare Platzhalter-Szenen (`scenes/objects/shop_window.tscn`, `shop_door.tscn`).
- Die Decke ist zu Beginn schlicht; Balken gibt es als Deckenvariante. Das Licht im Raum kommt
  vom Umgebungslicht (Himmel) und durch die Fenster; eigene Lampen kaufe ich bei „Nest & Nook“.
- Die Eingangstür öffnet sich mit E sanft nach innen; was an ihr hängt (z. B. ein Türkranz),
  schwingt mit. Seit Etappe 3k bleibt eine offene Tür auch im Gestaltungsmodus offen, damit
  ich hindurchgehen kann; an die offene Tür hängt man nichts (Vorschau rot), und was an ihr
  hängt, lässt sich erst bei geschlossener Tür verschieben oder wegräumen.
- Der Schwenkbereich der Tür bleibt frei: Dort lassen sich weder Möbel noch Bücher abstellen
  (Vorschau rot, wie gewohnt).
- **Bodenleiste und Fensterbänke (seit Etappe 4d):** Auch an der schrägen Eingangswand läuft
  innen eine Bodenleiste, links und rechts der Tür; sie endet am Türrahmen und trifft in den
  Ecken auf Gehrung auf die Leisten der Nachbarwände. Die inneren Fensterbänke beider Fenster
  sind tiefer (`GameConfig.window_sill_depth` = 0,32 m ab der Scheibe, gut 25 cm Ablage) –
  dort stehen Deko und Bücher. Das Fenster selbst ist gleich groß geblieben.
- **Erhöhter Laden und Eingangstreppe (seit Etappe 4d):** Der Ladenboden liegt 0,5 m über dem
  Gehweg (`GameConfig.shop_floor_rise`). Vor der schrägen Wand steht ein Podest mit drei
  flachen Stufen, die pyramidenförmig vorn und an beiden Seiten herumlaufen. Die ganze Treppe
  ist genau so breit wie die schräge Wand, nie breiter; vorn sind die Stufen tiefer als an den
  Seiten. Hinauf und hinunter geht es weich über eine unsichtbare Rampe, die genau über die
  Stufenkanten läuft. Vom Podest aus erreicht man bequem den Einwurf des Rückgabekastens.
  Unten am Haus läuft ein Sockel (3 cm vorstehend), der zeigt, dass der Laden höher liegt.
  Innen hat sich nichts verändert: Statt den Laden anzuheben, liegt draußen alles tiefer –
  Möbel, Bücher und Deko bleiben genau an ihrem Platz.
- **Die Straße (seit Etappe 4d, großzügiger seit Etappe 4e):** Vor der Bücherei liegt eine
  gerade Straße mit Gehwegen und Bordsteinen auf beiden Seiten (Gehweg vor der Bücherei 2,6 m,
  gegenüber 2,1 m, Fahrbahn 5,1 m – Werte in GameConfig). Gegenüber steht eine Zeile
  englischer Reihenhäuser als Kulisse, abwechselnd in Farbe und Höhe.
  - **Abbiegendes Ende mit Torhaus (seit Etappe 4f):** Hinter den Häusern an der Gasse läuft
    die Straße noch ein Stück geradeaus und macht dann eine sanfte Kurve (30°) von der Bücherei
    weg. Direkt dahinter, gleich nach dem Eckhaus innen in der Kurve, steht quer über der Straße
    ein **Torhaus mit Durchfahrt**, genau so breit wie die Straße zwischen den Hausfronten und
    mittig zwischen ihnen (beide Pfeiler gleich breit, mit Ecksteinen): unten ein hoher
    gemauerter Rundbogen über der Fahrbahn (helle Bogensteine, Schlussstein, Ecksteine),
    darüber ein waagerechtes Band für ein Schild, ein Obergeschoss in Fachwerk-Optik mit zwei
    Sprossenfenstern und im Dach eine mittige Gaube mit Sprossenfenster. Schon von der Ladentür
    aus sieht man das Torhaus am Ende der Straße – seit es näher an die Kurve gerückt ist (die
    Straße wirkte sonst zu weitläufig), zu etwa 95 %; nur ein schmaler Rand verschwindet hinter
    der Häuserreihe gegenüber. So versteckt sich der schöne Blick nicht hinter einer Ecke.
    Die Straße mit Pflaster und Bordsteinen läuft sichtbar durch den Bogen (darunter schmale
    Gehwege) und biegt kurz dahinter in einer weiteren Kurve ab; durch den Bogen sieht man ein
    Stück Straße und die Häuser, die der Kurve folgen – nie weit dahinter und nirgends ins
    Leere. Ich kann die ganze Straße bis an den Bogen entlanglaufen und knapp darunter treten,
    aber nicht hindurch (eine weiche, unsichtbare Grenze im Bogen). Das Torhaus ist ein
    eigener, austauschbarer Haustyp (`scenes/world/houses/gatehouse.tscn`); ein eigenes Modell
    muss die Öffnung des Bogens frei lassen, die Straße darunter kommt aus dem Spiel. Kurven
    und Abstände stehen in GameConfig (`gate_bend_offset`, `gate_bend_angle`,
    `gate_bend_radius`, `gate_approach_length`, `gate_road_before_curve`, `gate_curve_radius`,
    `gate_curve_angle`, `gate_road_after_curve`, `gate_sidewalk_width`).
  - **Gerades Ende (seit Etappe 4e, seit 4f rund):** Das andere Ende läuft geradeaus weiter
    (Schalter `GameConfig.straight_street_end`, Standard: die Seite, wo die Nachbarhäuser
    bündig neben der Bücherei stehen). Die Grenze steht quer über Straße und Gehwegen, 6 m
    hinter dem Ende der festen Nachbarhäuser (`straight_bound_offset`) – bis dorthin kann ich
    laufen, die Häuser dort sind fest. 8 m hinter der Grenze (`straight_street_length`) biegt
    die Straße in einer runden 90°-Kurve (`straight_curve_radius` = 8 m) nach rechts ab, zur
    Bücherei-Seite hin, und läuft noch 8 m weiter (`straight_side_street_length`). Außen folgen
    die Häuser der Kurve. Von der Grenze aus kann man gerade eben nicht um die Kurve schauen:
    Man sieht die Häuser außen in der Kurve, aber nie, wo die Seitenstraße aufhört. Geprüft mit Testbildern und Sichtstrahlen von allen Punkten an
    der Grenze (Fahrbahn, beide Gehwege, alle Richtungen).
  - **Eckhäuser mit abgeschrägter Ecke (seit Etappe 4f):** Innen in beiden Kurven steht ein
    Eckhaus, dessen Ecke schräg abgeschnitten ist wie bei der Bücherei (die Schräge ist etwas
    kürzer, 2,2 m). In der Schräge sitzt eine kleine Ladentür mit einem Schild darüber – daraus
    sollen später kleine Läden werden. Jedes Eckhaus ist ein eigener Haustyp mit eigener
    Vorlage zum Modellieren: `corner_90` (runde 90°-Kurve) und `corner_30` (sanfte Kurve vor
    dem Torhaus). Die Rundung von Fahrbahn, Bordstein und Gehweg folgt der Kurve; das Eckhaus
    steht mit seinen geraden Fassaden davor.
  - Wo die zurückversetzten Häuser am kleinen Platz enden und die Reihe wieder vorn an der
    Straße steht, sieht man die Seitenwand des nächsten Hauses – sie hat Fenster wie ein
    englisches Endhaus (`side_windows`).
  - **Nur was man sieht, wird gebaut (seit Etappe 4f):** Häuser, die man von keiner Stelle aus
    sieht, die man zu Fuß erreicht, gibt es gar nicht (z. B. innen in der Seitenstraße hinter
    der runden Kurve oder quer am Ende hinter dem Torbogen). Das spart Rechenleistung. Geprüft
    mit Sichtstrahlen von allen erreichbaren Stellen (`tools/plan_check.py unseen`): Jedes
    gebaute Haus ist irgendwo zu sehen, und nirgends schaut man ins Leere.
  - **Kleine Gasse gegenüber (seit Etappe 4f):** Die lange Häuserreihe gegenüber ist schräg
    gegenüber der Bücherei von einer schmalen Gasse (1,8 m) unterbrochen. Sie ist mit
    denselben Platten belegt wie der Gehweg, ich kann hineingehen; nach 8 m endet sie an
    einer Mauer mit Holztor, dahinter steht ein Haus (derselbe Abschluss wie bei der Gasse
    neben der Bücherei). Lage und Maße: `GameConfig.opposite_alley_x`, `opposite_alley_width`,
    `opposite_alley_depth`.
  - An beiden Enden liegen außer Sicht unsichtbare Start- und Endpunkte für Autos, Radfahrer
    und Fußgänger – am geraden Ende in der Seitenstraße hinter der Kurve, am anderen Ende hinter
    der Kurve hinter dem Torhaus; dazu je ein Punkt vor dem Tor am Ende der beiden Gassen. Seit
    Etappe 5a ist dort Leben (siehe „Leben auf der Straße“).
- **Häuserreihe, Gasse und Platz (seit Etappe 4d):** Auf der Bücherei-Seite stehen von der
  Straße aus gesehen: Haus, Haus, Bücherei, Gasse, Haus, Haus (danach geht die Reihe an
  beiden Enden weiter bis in die Kurven). Die Gasse liegt an der Seite mit
  der Schräge (vor dem linken Fenster). Die beiden Häuser neben der Bücherei stehen bündig mit
  ihrer Vorderwand; die beiden hinter der Gasse sind zurückversetzt – ihre Vorderkante liegt
  genau dort, wo die schräge Wand auf die Seitenwand an der Gasse trifft. Davor entsteht ein
  kleiner gepflasterter Platz vor der abgeschrägten Ecke und dem Gasseneingang; er bleibt leer
  und kompakt. Gehwege, Platz und Gasse sind durchgehend mit denselben großen Platten belegt
  (ohne Stufe dazwischen); nur die Straße hat eine glatte Fahrbahn. Die Gasse ist schmal (2,8 m) und etwa 11 m begehbar; an ihrem Ende steht als austauschbarer Platzhalter eine Mauer mit einem
  Holztor, dahinter ein Haus. Hinter der Bücherei begrenzt eine niedrige Hofmauer die Gasse –
  nur ein Platzhalter, damit die Bücherei später nach hinten und oben wachsen kann. Alle
  Nachbarhäuser sind nicht betretbare Platzhalter, ungefähr so hoch wie die Bücherei mit
  Obergeschoss. Alle Maße (Straßen-, Gehweg- und Gassenbreite, Gassentiefe, Länge des geraden
  Endes) stehen in GameConfig; Straße, Gasse, Platz, Gassenende und Treppe sind eigene,
  austauschbare Szenen (`scenes/world/`).
- **Häuser zum Austauschen (seit Etappe 4e):** Jedes Haus steht als eigener Knoten fest in
  `scenes/world/houses.tscn` – im Godot-Editor sichtbar, anklickbar und verschiebbar. Jedes
  Haus gehört zu einem Haustyp mit festen Maßen; jeder Typ ist eine eigene Szene in
  `scenes/world/houses/` (vier Reihenhaus-Breiten von 4,5 bis 6,0 m, Wohnhaus, Restaurant/Pub,
  Modegeschäft, alle 8 m tief; seit Etappe 4f das Torhaus, 10,4 m breit und 6 m tief, und die
  beiden Eckhäuser mit abgeschrägter Ecke). Gleiche Häuser nutzen dieselbe Szene und damit dasselbe Mesh,
  nur die Farben unterscheiden sich je Haus. Liegt in einer Typ-Szene ein eigenes Modell
  („Model“), ersetzt es den Platzhalter in allen Häusern dieses Typs; die Kollision bleibt.
  Seit Etappe 4g (Teil 2b) hat **jedes Wohnhaus sein eigenes Modell**, keins gleicht dem
  anderen: zwei oder drei Geschosse, Satteldach, Giebel zur Straße, Mansarddach oder Brüstung
  mit Balustrade; Backstein, Sandstein, Putz oder feiner Rauputz, einzelne Fachwerkhäuser mit
  vorkragendem Obergeschoss und Fensterläden; verschiedene Traufen, Fensterstürze, Eckquader
  und Gesimse; Fenster in verschiedenen Breiten und Sprossen, mit echtem Glas – dahinter
  Vorhänge, Gardinen, Rollos und vereinzelt ein Wohnzimmer oder eine Küche, leicht beleuchtet.
  Fenster und Tür eines Hauses haben dieselbe gedeckte Farbe (Braun, Grau, Grün, Blau). Dazu
  hier und da zwei kleine Stufen vor der Tür (man läuft weich darüber), ein Erker, ein kleiner
  Balkon, Efeu, Blumenkästen und ein zurückgesetztes Haus mit Vorgarten und Eisenzaun.
  Hinter der Gasse am Platz steht der Pub **„The Ink & Ivy“** (dunkelgrüne Holzfront,
  große Sprossenfenster mit geätztem Glas unten, Doppeltür, Laternen, Hängekörbe; drinnen
  warm beleuchtet ein Tresen mit Zapfhähnen und Flaschen; im linken Fenster lehnt eine Tafel mit dem
  selbst gemalten Pub-Schild, seit Etappe 6d; davor schlichte Holzstühle mit vier Beinen an
  Bistrotischen). In den Kurven die **Teestube**
  und die **Bäckerei** (Eckhäuser mit Ladentür und Schild in der Schräge), am Ende das
  **Torhaus „Alte Torgasse“**: Backstein mit hellem Rundbogen und Schlussstein, gewölbte
  Durchfahrt mit Laternen, darüber vorkragendes Fachwerk mit Blumenkästen und ein Tondach.
  Die Namen stehen nur auf den Schild-Bildern und lassen sich frei ändern.
  Alle Läden haben einen eingerichteten Innenraum, den man durch klares Glas sieht: die
  **Bäckerei** (Petrol mit roten Markisen, Brotregale, Glastheke mit Kuchen, Karofliesen), die
  **Teestube** (schwarz-gold, Teekannen-Hängeschild, Tischchen mit Decken, Teekannen,
  Etagere), der **Wolle- und Stoffladen** rechts neben dem Blumenladen (taubenblau,
  Fächerregal voller Wollknäuel, Stoffballen, Körbe) und der **Pub** mit dunkler,
  gemütlicher Gaststube (Kamin, Sitznischen, Tresen mit Spiegel und Flaschen, Zinnkrüge),
  in die man auch durch ein Seitenfenster an der Gasse schaut. Lackiertes Holz sieht leicht
  verwittert aus (Shabby Chic: Maserung, abgeplatzter Lack), Backstein und Putz mit Ruß- und
  Regenspuren.
  Auf der Bücherei-Seite stehen wenige viktorianische Laternenmasten (dunkelgrün, mit Laterne
  und zwei Hängekörben, die seit Etappe 6f an Haken an den Armen hängen; nicht vor der Bücherei); gegenüber ist der Gehweg schmal, dort hängen
  die Laternen an geschwungenen Wandarmen an den Häusern. Am Torhaus hängen zwei Wandlaternen.
  Die **Gasse neben der Bücherei** ist länger, zwischen hohen Hauswänden, und endet in einem
  kleinen Garten mit einem Baum, um dessen Stamm eine runde Holzbank läuft (Kissen, Hocker mit
  Tasse und Buch), Beeten mit Funkien und Hortensien und einem Holzzaun, hinter dem Häuser
  stehen (seitlich mit hohen Backsteinwänden geschlossen). Auf die Bank kann man sich setzen (E),
  ab und zu setzt sich auch ein Passant dorthin. Die **kleine Gasse gegenüber** hat großes
  Kopfsteinpflaster und verläuft sich hinter ihrem Ende zwischen Steinbögen bis zu einer Tür. Schatten reichen über die
  ganze Straße (auch von Passanten und Fahrzeugen); bestellte Kartons sind nach etwa 15 s da.
  Gegenüber der Bücherei ist der **Blumenladen** (Backsteinhaus mit Eckquadern): salbeigrüne
  Ladenfront mit Sprossen-Oberlichtern und Glastür, Grün und Ranken über dem Schild,
  Hängekörbe, links eine hölzerne Blumentreppe mit Zinkeimern, rechts ein altes Fahrrad mit
  Blumenkorb, eine Kreidetafel, Blumenkästen an allen Fenstern; innen Regale voller Eimer,
  eine Theke und getrocknete Sträuße unter der Decke. Schild und Tafel gestalte ich selbst.
  Die Seitenwände der Häuser sind wie ihre Front; wo man sie frei sieht (Gassen, Reihenenden),
  haben sie Fenster, wo nur ein Stück vorn frei ist, wächst Efeu.
  Vorher (Teil 2) waren die Reihenhäuser Stil-Modelle je Haustyp: Schiebefenster mit
  Steinstürzen, Haustüren mit Oberlicht und Messingklopfer, Blumenkästen, einzelne Häuser mit
  Erker, georgianischer Brüstung, Gaube oder (das Wohnhaus) einem Vordach auf Säulen; rote
  und braune Häuser sind aus Backstein, helle verputzt oder mit Rauputz – so wirkt die Straße
  abwechslungsreich, obwohl sich viele Häuser ein Modell teilen.
  Drei Häuser haben eine eigene Rolle: Das **Modegeschäft** steht direkt neben der Bücherei
  (bündig, auf der Seite des geraden Straßenendes) mit Schaufenstern und Markise – seit
  Etappe 4g als erstes fertiges Stil-Modell **„Zwirn und Zwirbel“**, leicht vintage:
  marineblaue Ladenfront mit verspielter, hüpfender Goldschrift und einem Faden-Kringel mit
  Nadel, zwei gestreifte Markisen, Tür mit großer Scheibe in einer kleinen Nische („Geöffnet“-
  Schild), über dem Ladengesims (oberhalb der Markisen) zur Bücherei hin ein Ausleger-Schild (quer zur
  Fassade, Garnrolle mit Nadel), auf der anderen Seite ein Hängekorb. Alle Schilder
  (Ladenschild, Ausleger-Schild, Kreidetafel, „Geöffnet“) sind Bilder, die ich selbst gestalte. Vor dem Laden links eine Hortensie in einer
  Zinkwanne, rechts ein Olivenbäumchen im hohen Topf und eine Kreidetafel („Neu: Herbstmode“) –
  man läuft nicht hindurch, Passanten gehen darum herum. Darüber Sandstein mit Eckquadern,
  drei weiße Schiebefenster mit Vorhängen und Blumenkästen, Zahnschnitt-Gesims, Ziergiebel mit
  Rosette, zwei Gauben und zwei Schornsteine. Durch Tür und Schaufenster sieht man in einen
  ganzen, dezent eingerichteten Laden (warm beleuchtet): Dielen, salbeigrüne Kassetten,
  cremefarbene Tapete, zwei Glas-Pendelleuchten, Theke mit Messingkasse, Wandregal mit
  gefalteten Stoffen und Hutschachteln, Uhr, Umkleide mit Samtvorhang, Spiegel mit Goldrahmen,
  Sessel, Beistelltisch, Läufer, Farn. Schneiderpuppen (in den Schaufenstern und im Raum) und
  Kleidung an zwei Messingstangen sind Platzhalter in Vintage-Farben – später werden dort die
  gestalteten Kleidungsstücke zusammengestellt (eigene Szenen, Farbe je Stück einstellbar); das
  **Restaurant/Pub** steht als erstes Haus hinter der Gasse am kleinen Platz (Ladenfront mit
  großen Fenstern und grünem Schild), das **Wohnhaus** (Tür mit Vordach in der Mitte) steht
  gegenüber, genau vor der Ladentür der Bücherei. Alle anderen sind Reihenhäuser in den
  bisherigen Farben. Erzeugt wird `houses.tscn` einmal aus StreetLayout und GameConfig (Szene
  `scenes/world/tools/generate_houses.tscn`, mit F6 starten) – danach ist sie fest.
- **Vorlagen zum Modellieren (seit Etappe 4e):** Für jeden Haustyp (seit 4f auch das
  Torhaus), jedes Möbelstück, das Gassenende und die Eingangstreppe liegt eine schlichte
  Vorlage als `.glb` in echter Größe in
  `assets/models/templates/` (genau so groß und so gelegen wie im Spiel). Darauf modelliere ich
  in Nomad Sculpt oder Blender meine eigenen Modelle (Anleitung: docs/ASSET_GUIDE.md).
- **Leistung draußen:** Die Kulisse ist bewusst schlicht: Jedes Haus ist ein einziges Mesh,
  gleiche Häuser teilen sich Mesh und Material (die Farben je Haus kosten nichts extra),
  Gehwege, Fahrbahn und Bordsteine sind je ein Mesh, der Boden ist eine einzige
  Kollisionsfläche. Häuser, die man nicht erreicht, haben keine Kollision. Die Häuser gegenüber und an den
  Seitenstraßen werfen keine Schatten (sie würden sonst das Fensterlicht verdecken), die
  Nachbarhäuser neben der Bücherei nur in der Nähe. Insgesamt kostet die Außenwelt je nach
  Blick nur etwa 20 bis 30 Zeichenaufrufe mehr (rund 5–7 %), auf allen drei Grafikstufen.
- Die Lieferkartons stehen auf dem Gehweg vor dem rechten Fenster und stapeln sich nach
  rechts, weg von der Treppe. Die Außenwelt muss nicht gespeichert werden; die
  Ladeneinrichtung bleibt wie gewohnt gespeichert.
- **Speichern und alte Spielstände:** Grundriss, Theken-Position und -Stil, der Rückgabekasten
  und die drei Start-Objekte werden wie gewohnt gespeichert. Weil sich die Raumform mit
  Etappe 4a grundlegend geändert hat, wurde die Speicher-Version erhöht (`SaveManager`, jetzt
  Version 2): Ein alter Spielstand (Version 1) passt nicht mehr und wird beim Laden ignoriert –
  es beginnt automatisch ein frisches Spiel, ohne dass ich etwas löschen muss.

## Draußen gestalten und die Oase hinter der Bücherei (seit Etappe 8c, Plan vom 24.11.2026)
- **Vor der Bücherei gestalten (fertig, Etappe 8c):** Im Gestaltungsmodus (Tab) stelle ich auch draußen auf – auf einem
  Streifen an der Hauswand und klein an den Seiten der Eingangstreppe (die Mitte bleibt als Weg frei). Dafür gibt es im
  Nest & Nook die Abteilung „Draußen“ (Sitzplätze, Tischchen, Pflanzen, Kundenstopper, Laternen, kleine Regale). Passanten
  gehen um meine Sachen herum, die Lieferkartons landen vorn am Bordstein.
- **Die Oase (fertig; Reihenfolge der Freischaltung siehe „Story“; Skizze `.scratch/backyard-oasis/sketch.jpg`):** Hinter Bücherei und Pub liegt ein verwildertes
  Grundstück – eine zauberhafte, gemütliche Welt mitten in der Stadt:
  - Die Gasse zwischen Bücherei und Pub ist zuerst von einem Trümmerhaufen und einem zerbrochenen Torbogen versperrt.
  - Hinter der Bücherei steht ein kaputter Glasanbau mit Türen in den Garten; dahinter ein großer Park/Garten mit dem großen
    Baum hinter dem Pub; hinten links ein morsches Holzhäuschen; ganz hinten ein Bach zwischen den Hausmauern, dahinter eine
    Backsteinmauer.
  - In der Story lasse ich nach und nach reparieren: den Glasanbau (gehört dann zum Laden, Gäste lesen dort) und die Gasse mit
    dem Torbogen (dann gehört der Garten zur Bücherei und ich gestalte ihn) – in beliebiger Reihenfolge; danach das
    Holzhäuschen, in dem ich mir ein richtiges Zuhause einrichte.
  - Stimmung: Lichterketten, Laternen, Glühwürmchen in der Dämmerung, Nebel über dem Bach, eine Feentür am Baum, Blumen und
    Moos überall. Viele neue Möbel für Garten und Wohnhaus.
  - Plan und Zettel: `.scratch/backyard-oasis/`.

## Die Welt im Bilderbuch-Stil (seit Etappe 4h)
Die ganze Straße sieht aus wie eine lebendig gewordene Kinderbuch-Illustration: süß, weich und
gemütlich, leicht stilisiert statt streng realistisch (Vorbild: die Bildersammlung in „Game design“).
- **Häuser:** Cottages und Stadthäuser mit cremefarbenem oder pastelligem Putz (Creme, Butter,
  Pfirsich, Rosé, Salbei), warmen braunen Ziegeln oder großen runden Sandsteinquadern, Sockeln aus
  Feldsteinen, Ecksteinen, Rundbogen- und Segmentbogenfenstern mit dicken Holzrahmen, Brettertüren mit
  Bogen und Eisenbändern, kleinen Vordächern, Brett-Fensterläden, Stoffmarkisen, Briefkästen und
  Fachwerk. Dächer aus Terrakotta- oder Schieferziegeln mit runden Ziegelkanten, Gauben und
  Schornsteinen. Jedes Haus ist ein bisschen schief und gesetzt – nie ganz gerade.
- **Läden:** Modegeschäft, Pub, Bäckerei, Blumenladen, Teestube, Wolle & Stoff und das Torhaus mit
  eigenen Ladenfronten und den Schildern, die ich selbst gestalte.
- **Die Bücherei von außen:** grüne Holz-Ladenfront mit Goldkanten, darüber ein Obergeschoss aus
  braunen Ziegeln mit Bogenfenstern und Blumenkästen und ein Walmdach.
- **Boden:** rundes Kopfsteinpflaster in warmen Tönen, unregelmäßige Gehwegplatten, weich gerundete
  Bordsteine und Stufen, Kleinpflaster in den Gassen.
- **Pflanzen überall:** Efeu, Kletterrosen und Glyzinien an den Fassaden, Geranien, Petunien und
  Lavendel in den Blumenkästen, Hortensien, Buchs und Olivenbäumchen in Töpfen, Blumenampeln,
  Beete und eine Hecke im Garten, ein Baum mit runder Bank. Blätter und Markisen wiegen sich leicht
  im Wind. Jedes Blatt und jedes Teil ist ein eigener runder Körper – ich kann alles in Blender oder
  Nomad Sculpt nachmodellieren und gegen eigene Modelle tauschen (siehe docs/ASSET_GUIDE.md).
- **Licht:** warme Sonne von schräg oben (Höhe und Richtung in GameConfig), Laternen an Masten und an
  Hauswänden.

## Leben auf der Straße (seit Etappe 5a)
Bevor Besucher in die Bücherei kommen, wird die Straße lebendig – ruhig und gemütlich, keine
volle Innenstadt: etwa acht Passanten auf der ganzen Straße, ab und zu ein Fahrrad, ein, zwei
Autos und der Lieferwagen. Alle Mengen, Tempi und Häufigkeiten stehen in GameConfig (Abschnitt
„Leben auf der Straße“); `street_activity` stellt alles zusammen ruhiger oder belebter.
Einen Tag-Nacht-Wechsel gibt es noch nicht – die Menge bleibt gleich, kann aber später von der
Tageszeit abhängen (`StreetLife.activity()`).
- **Grundregel: Niemand erscheint oder verschwindet sichtbar.** Passanten, Räder und Autos
  tauchen nur an festen Orten auf und verschwinden nur dort, wo man es nicht sehen kann – immer
  außerhalb der Reichweite der Spielfigur: hinter der runden Kurve am geraden Straßenende, hinter
  der Kurve hinter dem Torhaus und an der Tür hinter den Steinbögen der kleinen Gasse gegenüber
  (dorthin gehen sie durch die unsichtbare Grenze hindurch). Auch beim Start stehen sie nur
  hinter den Grenzen, nie mitten auf der Straße. Unsichtbare Grenzen verdecken bei der Prüfung
  nichts. Zusätzlich wird jedes Mal geprüft, ob der Ort gerade im Blickfeld liegt
  (im Bild – mit etwas Rand – und nicht von einem Haus verdeckt; durch Fenster und den Torbogen
  sieht man hindurch). Ist er zu sehen, wartet das Erscheinen; wer verschwinden will, geht noch
  ein Stück weiter bzw. bleibt am Gassentor stehen, bis niemand hinsieht. Geprüft mit einem
  Prüfwerkzeug (Spielfigur an allen erreichbaren Stellen, Kamera rundherum, viele Minuten
  vorgespult): kein einziges Erscheinen oder Verschwinden im Blickfeld.
- **Passanten** gehen auf beiden Gehwegen in beide Richtungen, jeder in eigenem Tempo und auf
  seiner Lieblingsseite des Gehwegs. Sie weichen einander aus (Entgegenkommenden nach links, wie
  man in England geht), ebenso der Spielfigur, der Eingangstreppe und den Kartons; ist kein
  Platz, warten sie geduldig. An Engstellen (Laterne, Kübel oder Kiste, und jemand kommt
  entgegen) tritt einer kurz an den Rand der Fahrbahn und geht vorbei – nur, wenn kein Auto
  kommt; Autos bremsen dafür. Sie laufen nie in die Spielfigur hinein, und die Spielfigur bleibt
  nie an ihnen hängen (sie haben eine runde Kollision; leicht versetzt gleitet man vorbei).
  Versperrt die Spielfigur lange einen schmalen Weg (z. B. in der Gasse), dreht der Passant nach
  ein paar Sekunden um. Die Gehwege passen sich beim Start genau an die Häuser an (auch an
  eigene Haus-Modelle); unter dem schmalen Torbogen gehen sie dicht an der Wand.
  - Manchmal gehen sie über die Straße: an den Bordstein, nach links und rechts schauen, warten,
    bis kein Fahrzeug kommt, dann hinüber (nur auf dem geraden Mittelstück, wo man sie sieht).
  - Manchmal bleiben sie vor einem Schaufenster stehen und schauen hinein: vor dem Modegeschäft,
    dem Pub und dem Fenster der Bücherei. Stehen dort Kartons, schauen sie von etwas weiter weg –
    oder lassen das Fenster aus.
  - Wenige kommen aus der kleinen Gasse gegenüber oder gehen hinein (bis zur Tür ganz hinten).
  - Ab und zu biegt jemand in die Gasse neben der Bücherei ein, setzt sich im Garten eine Weile
    auf die runde Bank unter dem Baum und geht dann weiter.
  - In die Bücherei gehen sie noch nicht. Die Wege sind aber dafür gebaut: Kommt ein Passant vor
    der Bücherei vorbei, meldet er das (`StreetLife.passing_library`), und vor der Treppe liegt
    ein fester Punkt (`StreetPaths.library_entrance()`) – dort setzt der nächste Schritt an.
  - Aussehen: Platzhalter mit angedeuteter Form – Kopf mit Augen, Nase und Frisur (kurz, lang,
    Dutt, lockig, fast keine; manchmal ein Hut), Körper (manchmal Mantel oder Umhängetasche),
    Arme und Beine mit leichter Laufbewegung; jede Figur in eigenen, ruhigen Farben und etwas
    anderer Größe. Eigene Figuren mit Skelett und Animationen (Gehen, Stehen, Umschauen) lassen
    sich einsetzen (docs/ASSET_GUIDE.md, „Eigene Passanten“).
- **Mehr Leben (seit Etappe 6c):**
  - *Gesichter:* Grundgesicht neutral und freundlich; andere Ausdrücke nur zu Anlässen – Lächeln beim
    Grüßen, Staunen und Freude am Schaufenster, Lachen und Zuhören beim Plaudern, zufrieden beim
    Strecken und auf der Bank. Die Anlässe stehen in einer Tabelle (`FaceTriggers`), neue kommen dort
    dazu.
  - *Grüßen:* Begegnet man sich (oder der Spielfigur), nicken sie und winken manchmal kurz. Zur Spielfigur
    schauen sie seit Etappe 6f nur ein paar Sekunden (3 s), dann eine Weile nicht mehr – wer plaudert,
    wendet sich wieder dem Gegenüber zu.
  - *Plaudern:* Zwei Bekannte, die sich auf demselben Gehweg entgegenkommen, bleiben manchmal stehen
    und plaudern ein paar Sekunden: abwechselnd erzählen (mit den Händen) und zuhören, über dem Kopf
    kleine Sprechblasen mit Symbolen (Herz, Buch, Tasse, Sonne, Blume, Note, Katze, Stern, Kuchen),
    dazu ab und zu ein kurzer, leiser Laut – keine Wörter (seit Etappe 6e statt des erzeugten
    Gemurmels, siehe „Geräusche und Musik“). Danach geht jeder weiter.
  - *Kleine Pausen:* stehen bleiben und sich umschauen, sich strecken oder auf die Uhr schauen.
  - *Sitzen:* Bänke und Stühle sind so hoch wie die Sitzhaltung der Figuren (25 cm) – sie rutschen
    beim Hinsetzen und Aufstehen nicht mehr. Vor dem Pub setzen sie sich von vorn auf die Stühle
    neben den Tischen (der Aufsteller vor dem Pub ist seit Etappe 6d weg – dort blieb man hängen).
  - *Hände (seit Etappe 6d):* Bei jeder Geste dreht sich auch die Hand natürlich mit – beim Winken zeigt
    die Handfläche nach vorn, beim Blick auf die Uhr der Handrücken nach oben.
- **Fahrräder** fahren in beide Richtungen durch, ohne anzuhalten: nah am Bordstein, um
  Hindernisse fahren sie langsam außen herum (nur wenn die Gegenspur frei ist, sonst bremsen sie).
  Seit Etappe 6f reagieren sie (wie Autos) nur auf Menschen, die wirklich auf der Fahrbahn sind – an Leuten,
  die am Bordstein auf dem Gehweg stehen, fahren sie nur etwas langsamer vorbei, ohne zu zittern oder
  stehen zu bleiben.
  Seit Etappe 6c ein Hollandrad im Bilderbuch-Stil (runde Rohre, Schutzbleche, Lampe, Klingel,
  Ledersattel, oft ein geflochtener Korb); die Chibi-Figur tritt im Takt, in Kurven legt sich das Rad
  leicht hinein.
- **Autos:** höchstens zwei, gelegentlich. Sie fahren links (wie in England), bremsen weich für
  Fußgänger auf der Fahrbahn und für die Spielfigur, wenn sie auf der Fahrbahn steht, und warten,
  bis frei ist – sie fahren nie jemanden um. Unter dem Torbogen fahren alle Fahrzeuge langsam und
  etwas zur Mitte hin. Damit niemand überholen muss, fährt in jeder Richtung nur dann ein neues
  Fahrzeug los, wenn es kein langsameres einholen würde. Taxi, Mini, Kombi mit Holzrahmen und der
  Lieferwagen (seit Etappe 6d wieder die Modelle von Etappe 5b, verbessert): Die Karosserie hat
  Volumen (Innenseiten und Kanten an den Fensteröffnungen), die Scheiben sind deutlich dunkel getönt –
  dahinter sieht man nur schemenhaft Sitze, Lenkrad und eine Chibi-Figur am Steuer (rechts, wir haben
  Linksverkehr). Seit Etappe 6f: die Scheiben folgen der Form des Autos (runde Ecken, Windschutz- und
  Heckscheibe werden nach oben schmaler, glatte Kanten statt Treppchen), die Dächer sind 8–10 cm höher, die
  Sitze stehen unter dem flachen Dach, und jede Figur wird so groß gewählt, dass sie mit jeder Frisur
  (auch dem Haarknoten) mit mindestens 4 cm Luft unter das Dach passt; die Räder sind geschlossene Reifen
  mit Felge und Radkappe. Sie fahren weich an und bremsen weich, folgen Kurven
  sanft, die Vorderräder lenken mit, und die Karosserie nickt beim Bremsen leicht und neigt sich in
  Kurven. Eine gründliche Neumodellierung aller Fahrzeuge kommt in einer eigenen Etappe.
- **Leistung:** Alle Figuren und Fahrzeuge entstehen beim Start und werden nur ein- und
  ausgeblendet – kein Zuckeln, wenn jemand erscheint. Alle teilen sich ein Material; ein Auto ist
  ein einziges Teil. Schatten nur in der Nähe (Niedrig: keine; Mittel: bis 12 m, als einfacher
  Schatten in Grundhaltung; Hoch: bis 20 m, bis 8 m mit bewegten Armen und Beinen;
  `graphics_presets`, „street_shadow_distance“, „street_shadow_detail“), weiter als 28 m zeigt
  eine Figur nur noch eine vereinfachte Form ohne Bewegung. Gemessen (vier Blicke auf die
  Straße, mit fahrendem Lieferwagen): Niedrig etwa 11–16 Zeichenaufrufe mehr als ohne
  Straßenleben, Mittel etwa 15–26, Hoch etwa 35–42 (rund 5–10 %).
  Unter dem engen Torbogen fahren Räder und Autos langsam; an Fußgängern, die dort am Rand der
  Fahrbahn gehen, kommen Räder mit gut 30 cm Abstand im Schritttempo vorbei.
- **Leistung der ganzen Straße (seit Etappe 6d):** Die fensterlosen Wände der Bücherei verdecken, was
  hinter ihnen liegt – Godot zeichnet es dann gar nicht erst. (Bis Etappe 6f hatte jedes Haus innen einen
  unsichtbaren Verdecker-Kasten; dadurch verschwanden Lampen, Flaschen, Kerzen, Tafeln und Blumen hinter
  Schaufenstern oder flackerten beim Gehen – Verdecker gibt es darum nur noch in massiven Wänden.) Kleine
  Pflanzenteile (niedriger als 50 cm: Blumen in Kästen, Gras, kleine Topfpflanzen) werfen keinen
  Sonnenschatten mehr – ihr Schatten war kaum zu sehen, kostete aber rund ein Drittel aller
  Zeichenaufrufe draußen. Bäume, Büsche, Stockrosen und große Kübelpflanzen werfen weiter Schatten.
- **Speichern:** Draußen wird nichts gespeichert – außer dem, was für eine laufende Lieferung
  nötig ist (Bestellungen und was gerade im Lieferwagen ist).

### Anwohner, Läden und Begegnungen (seit Etappe 6i)
Die Straße lebt jetzt auch in den Häusern. **Niemand erscheint oder verschwindet sichtbar:** Anwohner tauchen nur hinter ihrer
geschlossenen Haustür auf und verschwinden dort wieder, ans Fenster treten sie nur, wenn man das Fenster gerade nicht sieht. Alle
Häufigkeiten stehen in GameConfig (Abschnitte „Anwohner und Türen“, „Läden“, „Begegnungen“).
- **Türen:** Jede Haus- und Ladentür ist ein eigenes bewegliches Teil. Wer hindurchgeht, streckt die Hand aus, die Tür schwingt nach
  innen auf und schließt sich hinter ihm wieder, mit Geräusch; Ladentüren klingeln zusätzlich. Bei Häusern mit Vorgarten geht auch die
  Pforte auf (Weg über die Gartenplatten).
- **Anwohner** (7 Stück, jeder wohnt in einem eigenen Haus und behält sein Aussehen): Sie kommen durch die Haustür heraus und gehen
  zum Straßenende, später kommen sie wieder heim. Sie gießen die Blumenkästen und Beete an ihrem Haus (mit Gießkanne), fegen vor der
  Tür (mit Reisigbesen) oder schauen aus einem Fenster ihres Hauses auf die Straße. Unterwegs zählen sie wie Passanten: Sie grüßen,
  plaudern und weichen aus.
- **Läden:** Modegeschäft, Pub, Blumenladen, Wollladen, Bäckerei und Teeladen haben eine Theke, dahinter steht eine Verkäuferin oder ein
  Verkäufer (immer da, durchs Schaufenster zu sehen; schaut sich ab und zu um oder nickt). Passanten gehen hinein, schauen sich ein,
  zwei Regale an, reden an der Theke mit der Bedienung (Sprechblasen, abwechselnd) und kommen mit einer Tüte wieder heraus, die sie
  dann tragen. Höchstens zwei Kunden sind gleichzeitig drinnen; ist die Theke besetzt, warten sie kurz. Die Läden selbst sind für die
  Spielfigur nicht betretbar.
- **Wollladen neu eingerichtet** (nach den Vorlagen der Entwicklerin): Würfelregale voller Wollknäuel an drei Wänden, Theke hinten in
  der Mitte, niedriger Tisch mit Korb, Sessel mit Strickdecke und Kissen, runder Teppich, Körbe mit Wolle, Wandbretter mit Pflanzen,
  Kranz und gehäkelte Beutel, Hängelampen. Hinter den Schaufenstern nur noch niedrige Auslagen, damit man hineinsieht.
- **Pub:** Innen sitzen fünf feste Gäste auf den Lederbänken an ihren Tischen, vor sich ein Bier, eine Tasse Tee oder ein Stück
  Kuchen. Sie nehmen ab und zu einen Schluck oder einen Bissen und unterhalten sich mit den Nachbarn (Gesten, Nicken, Lachen,
  Sprechblasen). Passanten kommen dazu, setzen sich an freie Plätze und gehen nach einer Weile wieder. Hinter dem Tresen steht jemand
  (Bänke und Tische haben dafür seit 6i die Höhe wie die Stühle draußen, der Tresen ist niedriger und weiter vorn).
- **Begegnungen:** Bekannte umarmen sich manchmal zur Begrüßung (von der Seite, die Köpfe nah beieinander) und gehen nach dem Plaudern
  ab und zu ein Stück gemeinsam weiter. Zwei, die auf verschiedenen Gehwegen gehen, winken sich über die Straße zu. Paare setzen sich
  gemeinsam auf eine Bank und reden dort mit Gesten, Nicken und Lachen. Beim Reden zeigen sie öfter auf etwas.
- **Leistung:** Figuren in Häusern und Läden werden ausgeblendet, solange sie nicht im Bild sind (dann rechnet auch keine Animation),
  werfen keine Schatten und zählen nicht zur Menge der Passanten.

### Tiere: Vögel und Katzen (seit Etappe 6g, verfeinert in 6h)
Im weichen Bilderbuch-Stil der Welt: Seit Etappe 6h ist jedes Tier ein einziger weicher Körper (aus
„Metaballs“ – Kugeln und Ellipsoide, die ohne Nähte ineinanderfließen, wie bei den Chibi-Figuren) mit Skelett
und eigenen Bewegungen. Alle Mengen und Zeiten stehen in GameConfig (Abschnitt „Tiere“), die Startwerte sind
ruhig.
- **Vögel:** kleine Singvögel in vier Arten (Spatz, Rotkehlchen, Blaumeise, Buchfink: eigene Farben für
  Gefieder, Brust/Kehle, Kappe, Flügel, Schnabel und Beine) und **Tauben** (drei Färbungen, Hals schillert je
  nach Blickwinkel). Mal kommen sie zu zweit oder in kleinen Schwärmen, mal ganz allein; ein Schwarm setzt sich
  nebeneinander auf eine Rinne oder verteilt sich einzeln. Höchstens zehn kleine Vögel und sechs Tauben.
  - *Körper und Flügel:* Die Flügel liegen beim Sitzen als dünne Schale genau auf dem Körper (nichts steckt
    darin) und breiten sich beim Fliegen zu richtigen Flügeln aus (Flügelspitzen schwingen nach).
  - *Fliegen:* in sanften Bögen – schräg abheben (nach vorn, vom Haus weg), kleine Vögel fliegen in Wellen
    (ein paar Schläge, kurz gleiten), schräg von vorn oben anfliegen und mit gespreizten Flügeln bremsend
    landen. Tauben fliegen gerader und gleiten mehr. Ab und zu zieht ein Schwarm einfach hoch über die
    Straße, ohne zu landen.
  - *Wo sie sitzen:* kleine Vögel überall, wo man es erwartet – Dachrinnen, Firste, Schornsteine, Gesimse,
    Schildkästen, Fensterbänke, Geländer vor Fenstern, offene Fensterläden, Markisenstangen, im Efeu, auf dem
    Rand von Blumenkästen und Töpfen (auch im zweiten Stock), Querarme der Straßenlaternen und am
    **Vogelhäuschen**. Tauben nur am Boden und auf Dächern (nie in Kübeln oder Kästen). Alle Plätze sind an
    jedem Haus ausgemessen: Vögel sitzen immer wirklich auf etwas – nie mitten auf einer schrägen Dachfläche,
    nie in der Erde, nie unter einer Markise.
  - *Am Boden:* kleine Vögel picken und hüpfen, Tauben gehen mit nickendem Kopf und picken.
  - *Kommen und gehen:* nie aus dem Nichts – hinter einem Dach hervor und wieder dorthin (erst außer Sicht).
  - *Auffliegen:* Kommt jemand einem sitzenden Vogel nahe (eine Kugel um den Vogel – egal ob am Boden, auf
    der Fensterbank oder dem Dach), fliegt der Schwarm auf, weg von der Gefahr, und landet woanders. Auf den
    **Laternen und am Vogelhäuschen** bleiben sie sitzen, wenn man nur vorbeigeht – dort erschreckt sie nur,
    wenn ich in ihrer Nähe springe.
  - *Geräusche:* jeder Vogel zwitschert für sich (räumlich); eigene Laute je Art und Gurren der Tauben,
    sobald es Aufnahmen gibt. Das Auffliegen ist still, bis es eine eigene Flatter-Aufnahme gibt (das erzeugte
    Geräusch klang wie ein Maschinengewehr und ist entfernt).
- **Katzen:** drei Katzen mit eigenem Aussehen – „Mandarine“ (rot getigert, helle Schnauze und Brust),
  „Nebel“ (grau getigert, dunklerer Rücken) und „Socke“ (schwarz mit weißer Brust, weißem Bauch und weißen
  Pfoten). Ab und zu kommt eine vorbei (höchstens zwei gleichzeitig), nur von den verdeckten Straßenenden.
  - *Körper und Bewegungen (seit 6h selbst gebaut und animiert, nach dem Vorbild echter Katzen):* weicher
    Körper mit großem runden Kopf, dreieckigen Ohren und Schwanz in fünf Gliedern; Beine mit festen Pfoten
    (sie rutschen nicht). Weicher, federnder Gang (Kopf bleibt ruhig, Schwanz erhoben und schwingt mit),
    Rennen, beim Hinsetzen erst hinten absetzen, Aufstehen, Strecken mit Buckel, Putzen (Pfote zum Mund,
    übers Gesicht), Liegen, eingerollt Schlafen (Kopf am Schwanz), Schnuppern, Lauern, Anschleichen,
    Sprung auf Beute, mit der Pfote Anstupsen, Hochspringen (ansetzen, abspringen, weich landen),
    Herunterspringen (immer vorwärts: erst umdrehen, dann mit dem Kopf voran), Stufen hinaufhüpfen und
    hinuntersteigen.
  - *Gesicht:* blinzelt ab und zu, schaut freundlich (langsames Blinzeln zur Spielfigur), Augen zu beim
    Schlafen; beim Streicheln kneift sie zufrieden die Augen zu.
  - *Unterwegs:* läuft frei – mal an der Hauswand, mal mitten auf dem Gehweg, in Bögen –, bleibt stehen und
    schnuppert; setzt sich auf Bänke (zum Liegen längs), Stühle, Fensterbänke und Stufen (nur, was an der
    Hauswand hängt – nie auf Aufsteller oder Ständer); schaut durchs Schaufenster der Bücherei (Kopf hoch);
    über die Straße: am Bordstein warten, bis nichts kommt, hinunter auf die Fahrbahn, hinüber, hinauf.
  - *Jagd:* Sitzen Vögel auf dem Gehweg, lauert sie geduckt, schleicht sich an und springt – die Vögel fliegen
    immer rechtzeitig auf, sie fängt nie einen. Danach sitzt sie und schaut ihnen nach.
  - *Spielzeug:* Filzmaus, Wollknäuel, Federbüschel und Ball. Sie trägt es im Maul, legt es beim Hinsetzen vor
    sich, spielt richtig damit (anstupsen – Ball und Wolle rollen, Maus und Federn rutschen –, hinterher,
    draufspringen) und lässt es manchmal an einer Hauswand liegen; eine andere Katze findet es später,
    schnuppert, spielt damit und nimmt es vielleicht mit. Manchmal spielen zwei Katzen **Fangen**.
  - *In der Bücherei:* Ist die Ladentür offen, hüpft sie die Stufen hinauf und kommt herein, sucht sich einen
    Weg zwischen den Möbeln und legt sich am liebsten in ein **Katzenkörbchen**, sonst auf einen freien
    Sessel oder ein Sofa, sonst auf einen Teppich; rollt sich ein und **schnurrt**. Ist die Tür zu, wartet sie
    draußen seitlich unter dem Einwurf bzw. drinnen neben der Tür – nie im Schwenkbereich – und miaut ab und
    zu leise. Tiere halten sich nie im Schwenkbereich auf; geht gerade eine Katze durch die Tür, schließt die
    Tür erst, wenn sie durch ist.
  - *Katzenkörbchen (Shop „Nest & Nook“, Deko → „Für Katzen“):* Weidenkörbchen mit Karokissen (Landhaus),
    Katzenbett aus Filz (Minimalistisch), Katzenbett mit Samtkissen auf Messingfüßen (Dark Academia), je in
    vier Farben. So bleiben die Sessel für spätere Besucher frei.
  - *Streicheln:* mit **E** („Streicheln“): Die Katze bleibt stehen, dreht sich zu mir, reibt den Kopf,
    kneift die Augen zu und schnurrt; liegt sie (z. B. auf dem Sessel), bleibt sie liegen, macht ein kurzes
    Miau und schnurrt weiter. Vorbereitet für Passanten (`StreetCat.pet`).
  - *Rücksicht:* Katzen warten, gehen in einem Bogen außen herum oder kehren um; Passanten gehen um sie herum;
    Autos und Fahrräder bremsen für Katzen auf der Fahrbahn (ohne Hupe oder Klingel).
  - *Geräusche:* Schnurren und nur das kurze, sanfte Miau aus den eigenen Aufnahmen.
- **Leistung:** Vögel werfen keinen Schatten, alle Vögel einer Art und jede Katze teilen sich ihre Materialien,
  die Sitzplätze sind einmal ausgemessen (keine Rechnung beim Spielen). Gemessen in 6g: höchstens etwa 3 % mehr
  Zeichenaufrufe.

## Wetter (seit dem Auftrag „20 Verbesserungen“ vom 09.12.2026)
- **Jeder Tag hat sein Wetter**, gewürfelt aus der Nummer des Tages (Autoload `Weather`, Werte in GameConfig „Wetter“):
  sonnig, heiter, wolkig, ein paar Schauer oder ein Regentag; dazu manchmal Wind oder Morgennebel. Im Herbst regnet es öfter.
  Der erste Tag ist immer heiter. Einstellung „Wetter“: wechselnd oder immer schön. Testtaste F12.
- **Was man sieht:** Wolken und Licht (weich und grau bei Bedeckung, dunkle Regenwolken), Regentropfen (enden an Dächern und
  Markisen), nasse, glänzende Straße mit Pfützen und Tropfenringen, Tropfen an den Fensterscheiben, Nebel am Morgen, bei
  Wind flatternde Wimpel und mehr Laub; Laternen und Schaufenster leuchten an trüben Nachmittagen früher, mehr Kaminrauch.
- **Wer sich anpasst:** Passanten spannen Schirme auf, gehen schneller, flüchten öfter in Läden und das Pub und setzen sich nicht
  auf nasse Bänke; Vögel bleiben vom nassen Boden weg, Katzen wollen lieber in die Bücherei; Gespräche passen zum Wetter.
- **Wo man es liest:** Symbol neben der Uhr, „Heute: …“ auf dem Morgenzettel, Thema „Wetter“ im Tipps-Büchlein.
- **Später:** Gewitter, tropfende Regenrinnen, Regenrauschen (sobald es eine Aufnahme gibt). Schnee: siehe „Winter“.

## Winter (Wunsch der Entwicklerin vom 22.12.2026, Plan `.scratch/winter/spec.md`)
- **Jahreszeit „Winter“** in den Einstellungen (Spiel → Jahreszeit: Sommer, Herbst, Winter). Umschalten blendet weich über.
- **Dicke Schneedecke wie im Wintermärchen:** Schnee auf Dächern, Fensterbänken, Mauern, Markisen, Bänken, Laternen, im Garten und
  auf dem Rasen – nur wo er in echt hinfällt: nie drinnen, unter Dächern, Markisen, Bänken oder in der Telefonzelle; unter Kanten
  weht er ein Stück hinein. Auf den Gehwegen ist er in der Mitte festgetreten, auf der Straße fahren die Autos graue Matschspuren,
  vor der Ladentür und in den Gassen sind Trampelpfade. In der Sonne glitzert er. Kreidebilder liegen unter dem Schnee.
- **Pflanzen:** Laubbäume und Sträucher sind kahl (Schnee auf den Ästen), Blumen ruhen. Grün bleiben Hecken, Buchs, Efeu, Lorbeer,
  Olive, Zitrus, Rosmarin und Lavendel (mit Schnee obendrauf); Heide und Winter-Stiefmütterchen blühen weiter, ebenso die
  Blumen-Eimer vor dem Blumenladen. Zimmerpflanzen in Laden, Glasanbau und Holzhäuschen bleiben, wie sie sind.
- **Licht:** Die Sonne steht tiefer, das Licht ist kühler und klarer, der Schnee hellt die Schatten auf; die Laternen gehen
  anderthalb Stunden früher an. Aus fast allen Schornsteinen steigt Rauch.
- **Leben:** Passanten tragen öfter Strick und Wolle (Dark Academia, Herbst und Strick) und Stiefel, keine Sommerkleider und
  Sonnenhüte; keine Libellen, keine Seerosen-Blüten. Auf verschneite Bänke draußen setzt sich niemand (auch keine Katze).
- **Winterwetter (Schritt 2, 27.12.2026):** Statt Regen gibt es klare Frosttage, heitere und wolkige Tage, leichten Schneefall
  (ein- bis dreimal am Tag, eine halbe bis anderthalb Stunden) und Schneetage (morgens und nachmittags lange Schneefall), dazu
  Morgennebel und Wind. Der liegende Schnee bleibt dabei immer gleich dick. Flocken fallen rund um die Kamera, langsam und
  trudelnd, bei Wind schräg, und landen auf Dächern, Markisen und dem Boden – nie drinnen. Bei Schneefall ist der Himmel hell
  grau und die Ferne verschwimmt; weniger Leute sind unterwegs, mehr wärmen sich in den Läden auf. An klaren Morgen ist es
  frostig: der Schnee glitzert stärker, mittags taut der Frost in der Sonne. Der Bach im Garten ist zugefroren (bläuliches Eis
  mit Rissen, Schnee in Flecken darauf), auf Gehwegen und in den Fahrspuren gibt es glatte, gefrorene Pfützen. Neben der Uhr
  steht dann eine Wolke mit Schneeflocken; Morgenzettel, Gespräche und das Tipps-Büchlein (Thema „Winter“) kennen das Winterwetter.
- **Folgt (je ein eigener Schritt):** Winterkleidung (Mäntel, Ohrenwärmer, Lammfellstiefel) · Winterleben (Atemwölkchen,
  Eiszapfen, Schneemänner, Schnee schippen, Rotkehlchen) · Weihnachtsschmuck (Kränze, Lichter, Tannenbaum auf dem Platz, Deko für
  die Bücherei).

## Design-Runde: schöner und lebendiger (Auftrag vom 10.12.2026)
22 größere Verbesserungen, vor allem am Aussehen (Plan: `.scratch/design-runde/plan.md`, Überblick in docs/ROADMAP.md).
- **Bild und Licht:** neuer Bildstil „Weich“ (siehe „Einstellungen“), echte Möbel in der Vorschau beim Platzieren,
  bauschige Haufenwolken mit hellem Sonnenrand, Milchstraße und funkelnde Sterne, Spiegelungen in Pfützen und Fenstern.
  Abends gehen die Laternen nacheinander an (kurzes Flackern, wie ein Laternenanzünder) und das Licht in den Fenstern Haus
  für Haus.
- **Wetter:** Nach manchen Schauern steht ein Regenbogen am Himmel, sobald die Sonne herauskommt – die Leute sprechen ihn an.
- **Straße:** Kopfsteinpflaster wie von Hand verlegt (schiefe Steine, Moos in den Fugen), Gehwegplatten mit Sprüngen und
  Blümchen, Dächer mit Moos und Flechten, Wäscheleinen über den Gassen, Kreidebilder auf dem Gehweg (Regen wäscht sie weg,
  morgens wird neu gemalt), Hausnummern, Fußmatten und morgens Milchflaschen an den Haustüren, Vogelschwärme am Himmel (im
  Herbst Gänse in V-Form).
- **Drinnen:** Blümchen-, Damast- und Rankentapeten, Fischgrätparkett und Terrazzo; Bücher mit Goldprägung (blitzt im Regal
  auf), alten gebundenen Rücken und Gebrauchsspuren; Lichterketten an der Wand und im Glas.
- **Figuren:** Strickjacke als neue Schicht; Passanten tragen stimmige Looks (Landliebe, Dark Academia, Café und Alltag,
  Herbst und Strick, Sommerleicht) mit passenden Farben und höchstens einem lauten Muster; bei Regen öfter Stiefel.
- **Oberfläche:** Gestaltungsmodus als Holzbrett mit Papierkärtchen, Geld, Uhr und Wetter auf einem hängenden Holzschild,
  Meldungen als kleine Zettel.
- **Garten:** Der Bach glitzert in der Sonne, Seerosen schaukeln darauf (Blüten im Sommer), an sonnigen Tagen stehen Libellen
  über dem Wasser und setzen sich auf die Blätter; draußen eine Lichterkette zwischen zwei Pfosten, die abends mit den
  Laternen angeht.

## Geräusche und Musik (seit Etappe 6e)
Alle Geräusche sind Aufnahmen der Entwicklerin (Originale in „Game design/Sounds Cozy Bücherei“ bleiben
unverändert). `tools/prepare_sounds.py` schneidet sie zurecht, entfernt Stille, blendet weich ein und aus,
gleicht die Lautstärke an und speichert sie als .ogg in `assets/audio/…`. Wo eine Aufnahme mehrere Laute
enthält (Schritte, Bücher, Vögel, Katzen, Klingeln), wird sie an den Pausen in einzelne Laute geteilt – das
Spiel nimmt jedes Mal zufällig einen davon und spielt ihn etwas höher oder tiefer (und damit etwas
schneller oder langsamer). So klingt nichts zweimal genau gleich. Fehlt eine Datei, bleibt es still.

- **Räumlich:** Alles in der Welt klingt von dort, wo es passiert – links, rechts, nah oder fern, und es
  wandert mit (Autos, Radfahrer, Passanten). Seit Etappe 6f wird es mit der Entfernung natürlich leiser und
  in der Ferne etwas dumpfer – so lässt sich jedes Geräusch orten.
- **Schritte:** Jeder Schritt macht ein Geräusch. Die Spielfigur geht drinnen auf Holz, draußen auf Stein;
  der Takt passt seit Etappe 6f zum Tempo (beim Gehen 2,2 Schritte je Sekunde, beim Rennen wie bisher,
  dazwischen gleitend – das Kamerawippen geht im selben Takt). Passanten in der Nähe gehen hörbar, im Takt
  ihrer Schritte – manche mit Absätzen.
- **Tür:** Öffnen und Schließen klingen verschieden, dazu bimmelt jedes Mal die Ladenglocke über der Tür
  (beim Schließen etwas leiser; fünf Varianten, eine davon die Türklingel-Aufnahme).
- **Bücher:** Nehmen raschelt, Ablegen klopft leise, Einräumen ins Regal schiebt (beim Einräumen
  vieler Bücher mehrmals hintereinander), Blättern durch die Bücher in der Hand mit E klingt nach
  umgeblätterter Seite.
- **Tablet:** leises Einschalten beim Öffnen (Theken-Tablet und R-Menü), ein „Plopp“ bei **jedem**
  Antippen und Aufklappen in allen Apps (seit Etappe 6f auch im Lager und im Bücherladen), ein leises
  Klicken beim Wechsel von Reitern und Kategorien – auch im Gestaltungsmodus.
- **Straße:** Autos brummen (seit Etappe 6f etwas lauter, der Motor wird mit dem Tempo höher), darunter ein
  leichtes Rumpeln der Reifen auf dem Kopfsteinpflaster, das mit dem Tempo lauter wird; der Lieferwagen hat
  einen eigenen, etwas raueren Motor. Steht jemand auf der Fahrbahn und das Auto muss warten, hupt es kurz
  und freundlich („mip mip“) – höchstens alle 18 Sekunden. Radfahrer klingeln, wenn jemand auf der Fahrbahn
  vor ihnen ist, und sonst ganz selten einfach so.
- **Tiere:** Tiergeräusche kommen nur von einem sichtbaren Tier (seit Etappe 6f). Seit Etappe 6g zwitschern
  die Vögel einzeln an ihrem Platz, Katzen schnurren beim Streicheln und auf dem Sessel; ab und zu ein kurzes,
  sanftes Miau (z. B. vor der geschlossenen Tür). Seit 6h: Auffliegen still bis zur eigenen Flatter-Aufnahme;
  eigene Laute je Vogelart und Gurren der Tauben werden automatisch genutzt, sobald die Aufnahmen da sind.
- **Passanten:** keine Wörter, nur kurze, weiche Laute zum Anlass – Lachen oder Kichern beim Plaudern,
  ein „hm“ beim Zuhören oder beim Blick auf die Uhr, ein „oh“ am Schaufenster. Sparsam: jede Figur
  höchstens alle 14 Sekunden, nie zwei Laute kurz nacheinander. Männer lachen vorerst nicht, sondern sagen
  „hm“ oder lächeln still (seit Etappe 6f).
- **Kamin:** knistert, solange das Feuer brennt (Datei fehlt noch).
- **Musik:** drei ruhige Lo-fi-Stücke in zufälliger Reihenfolge, seit Etappe 6f **ohne Pausen**: das nächste
  Stück blendet weich über das Ende des alten. Die Musik liegt in Ordnern nach Stimmung (`music/day`,
  `night`, `rain`, `winter`); später wechselt das Spiel nach Tageszeit, Wetter und Jahreszeit sanft den
  Ordner (ein leerer Ordner spielt die Tagesmusik).
- **Vorbereitet:** Tastatur- und Mausklicks für spätere Computer (`assets/audio/computer/`).
- **Lautstärke:** vier Regler in den Einstellungen (Musik, Umgebung, Effekte, Stimmen), gespeichert.
- Welche Datei wofür benutzt wird und welche noch fehlen: docs/ASSET_GUIDE.md, „Eigene Geräusche“.

## Einstellungen
- Im Pausenmenü unter „Einstellungen“: Fenster oder Vollbild, Auflösung (gängige Auflösungen
  inklusive Ultrawide), VSync (Standard: an), Bildrate begrenzen (30, 60, 120 oder unbegrenzt;
  Standard: 60). Gespeichert in einer eigenen Datei, getrennt vom Spielstand.
- **Ton (seit Etappe 6d):** vier Lautstärkeregler – Musik, Umgebung, Effekte, Stimmen (0–100 %),
  gespeichert. Geräusche kommen aus Dateien in `assets/audio/…` (siehe „Geräusche und Musik“ und
  docs/ASSET_GUIDE.md, „Eigene Geräusche“); fehlt eine Datei, bleibt es still.
- Grafikqualität Niedrig, Mittel (Standard) oder Hoch. Die Werte jeder Stufe stehen in
  `GameConfig.graphics_presets` (Schatten, Umgebungslicht, Nebel, Kantenglättung, Staub …).
- **Bildstil (seit der Design-Runde vom 10.12.2026):** Weich (Standard: wie ein warmes, altes Foto einer Miniaturwelt – sanftes
  Leuchten, leichte Unschärfe in der Ferne ab Grafikstufe Mittel, warme Bildecken, feine Körnung), Klar (ohne Filter) oder
  Aquarell (der alte Malfilter). Testtaste F4 schaltet durch. Werte in GameConfig („Bildstil Weich“).
- Sparsame Schatten für ruhige Leistung: Nur wichtige Lampen werfen Schatten.
  - Sonne: immer.
  - Steh- und Kugelleuchte: ab „Mittel“ (der Schirm der Stehlampe wirft den gemütlichen
    Lichtkegel nach oben und unten).
  - Schlichte Pendelleuchte: nur auf „Hoch“.
  - Nie: Kerzen, Laternen, Kronleuchter und Rattan-Hängelampe. Ihr Licht sitzt zwischen vielen
    kleinen Teilen (Arme, Kerzen, Ring, Geflecht), deren Schatten seltsame Streifen und Ringe an
    Wände und Decke werfen würden; ihr Licht bleibt trotzdem genauso warm.
- Fensterlicht: Die Sonne verteilt ihre Schatten auf Stufen (Kaskaden) – nah fein, fern gröber.
  Die Übergänge werden weich überblendet, damit keine Linie im Fensterlicht entsteht.
  Niedrig nutzt 2 Stufen, Mittel und Hoch 4. Schattenweite der Sonne: 20 m (GameConfig).
  Die Schattenkanten der Sonne macht ein einfacher weicher Filter glatt (seit Etappe 4c). Ein
  aufwendigeres Verfahren mit „breiter Sonnenscheibe“ ist bewusst aus: Es kostete mehr Leistung
  und zeigte an langen geraden Kanten (Dachkante, Fenster) gezackte Treppenlinien.
- Im Pausenmenü läuft das Spiel mit höchstens 30 Bildern pro Sekunde, damit der Rechner ruht.
- Bilder pro Sekunde anzeigen: in den Einstellungen oder mit F3.
- Hinweise (Tastensymbole unter der Bildmitte): Aus, Nur Symbole oder Symbol mit Wort
  (Standard).
- Alle Menüs und Anzeigen passen sich an jede Auflösung und jedes Seitenverhältnis an.
- Später dazu: Mausempfindlichkeit, Tageslänge.
- Weitere Räume und Obergeschoss werden später freigeschaltet.
