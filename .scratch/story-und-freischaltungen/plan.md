# Story „Das Buch der Torgasse“ und Freischaltungen

Status: ready-for-human

Auftrag der Entwicklerin (11.12.2026): Das Spiel soll spielbar („playable“) werden. Alle Erweiterungen sind am Anfang gesperrt und
werden nach und nach freigeschaltet. Eine Testtaste schaltet alles frei. Dazu eine gemütliche, detailverliebte Story mit Violetta,
anderen Verkäufern, zwei bis drei markanten Figuren und der Maklerin als Hauptfigur (sie leitet das Tutorial und bringt bei ihren
Besuchen die Erweiterungen). Reihenfolge, Art der Freischaltung und Story durfte Claude selbst bestimmen.

## Die Geschichte in kurz

Herr Quast, der Vorbesitzer, ist ans Meer gezogen. Auf seiner Werkbank hat er ein selbst gebundenes Buch liegen lassen – mit
goldener Schrift auf dem Deckel, „Das Buch der Torgasse“, aber **ohne eine einzige Seite**. Die Seiten hat er nämlich verschenkt: je
eine an die Menschen, die ihm in der Straße wichtig waren. „Wer nach mir kommt, soll nicht nur ein Haus bekommen, sondern Nachbarn.“

Wer dich kennenlernt und dir vertraut, bringt dir seine Seite. Auf jeder steht eine kleine Geschichte über einen Ort, der zum Haus
gehört und vergessen wurde: die Bank vor der Tür, den verschütteten Garten, das Glashaus, das Holzhäuschen. Weil man die Geschichte
kennt, will man den Ort wiederhaben – und Frau Lindemann hat zufällig immer schon alles nachgemessen.

Auch der verhängte Spiegel klärt sich ganz ohne Zauber auf: Auf seinem Rahmen stehen Bleistiftstriche. Herr Quast hat dort vierzig Jahre
lang jedes Kind der Straße gemessen. Ein Strich heißt „Hilde, 7 Jahre“ – das ist Frau Lindemann, die seit 31 Jahren ein Buch nicht
zurückgegeben hat. Am Ende feiert die Straße im Garten das Lichterfest, Herr Quast kommt zu Besuch, und die letzte Seite im Buch ist
leer: Die gehört dir.

## Die Figuren (Datenblätter in data/characters/)

| Figur | Wer | Eigenart |
| --- | --- | --- |
| **Frau Lindemann** (Hilde) | Maklerin, leitet das Tutorial, bringt alle Erweiterungen | siezt, misst und zählt alles, „Häuser lügen nicht“, Maßband um den Hals, hat ein schlechtes Gewissen wegen eines Buchs |
| **Violetta** | Blumenladen | duzt sofort, verträumt, gibt jeder Pflanze einen Namen, weint bei schönen Dingen |
| **Käpt’n Ole Petersen** | alter Kapitän, bringt Herrn Quasts Postkarten | brummig, kurze Sätze, weicher Kern, Kapitänsmütze und Bart |
| **Pim** | sammelt Wörter in einem Marmeladenglas | hibbelig, redet ohne Punkt und Komma, erfindet Wörter |
| **Professor Balthasar Nebel** | Sternengucker | zerstreut, kommt am Abend, sucht seine Brille (sie sitzt auf der Stirn) |
| Bruno Krume | Bäcker „The Golden Crust“ | schreibt kleine Reime auf Brottüten |
| Trude Masche | Wollladen „The Yarn Barn“ | strickt immer, weiß alles über jeden, meint es gut |
| Mabel Assam, Zacharias Zwirbel, Amber Hopfen | Teestube, Modeladen, Pub | Verkäufer mit festem Aussehen und Namen |
| **Herr Quast** | Vorbesitzer | erst nur in Postkarten, kommt zum Schluss |

## Reihenfolge der Erweiterungen

1. **Platz vor der Tür** (Draußen-Deko vor dem Haus) – 80 Taler
2. **Gasse und Garten** (ein Schutthaufen und eine zugemauerte Öffnung versperren den Torbogen) – 250 Taler
3. **Glasanbau** (Durchgang mit Brettern vernagelt, von außen verstaubt) – 450 Taler
4. **Holzhäuschen** (Tür und Fenster vernagelt; bis dahin steht ein Klappbett in der Werkstatt) – 350 Taler

So läuft eine Erweiterung: Eine Figur bringt eine Seite → Frau Lindemann kommt und bietet das Projekt an → im Tablet die neue App
„Lindemann & Co.“ → Auftrag geben (Taler) → Handwerker arbeiten über Nacht → am nächsten Morgen ist es fertig.

Dazu schaltet die Story die 11 gesperrten Bucharten und alle gesperrten Fassaden-Varianten frei und bringt kleine Geschenke.

## Technik

- Autoload `Story` (`scripts/autoload/story.gd`, save_key „story“): Kapitel, Seiten, Zustand der Projekte, Merkzettel.
- Texte und Bedingungen in `data/story/chapters.txt` (von Hand änderbar), Projekte in `data/expansions/*.tres`.
- `StoryVisit` (`scripts/story/story_visit.gd`): Figur kommt die Straße entlang, herein, geht auf die Spielfigur zu, redet, geht.
- `ExpansionSites` (`scripts/world/expansion_sites.gd`): Sperren in der Welt auf- und abbauen (nie im Blickfeld).
- Modelle der Sperren: `tools/blender/build_storybook_blockades.py`; Beiwerk der Figuren (Mütze, Bart, Brille, Maßband …):
  `chibi_garments.py`.
- Buch der Torgasse als Gegenstand auf der Werkbank, E „Lesen“.
- Alte Spielstände (ohne Eintrag „story“): alles bleibt offen, nichts wird gesperrt.
- **F11** = alles freischalten (gespeichert), **F1** = nächster Besuch der Geschichte sofort.

## Schritte

1. Sperren und Projekte (Daten, Zustand, Testtaste F11, Katalog, Garten, Glasanbau, Häuschen, Klappbett)
2. Sperr-Modelle in Blender
3. Figuren und ihre Merkmale
4. Kapitel, Besuche, Merkzettel, Testtaste F1
5. App „Lindemann & Co.“ und Buch der Torgasse
6. Finale, Feinschliff, Prüfungen, Doku
