# 03b – Glasanbau anpassen
Status: done
Blocked by: 03

Wunsch der Entwicklerin (01.12.2026): „dass man später das noch ein bisschen anpassen kann – die Farbe von den Streben,
schwarz-weiß, und auch die Treppe, die dann innen ist“.

- In der Tablet-App „Fassade“ eigene Wahlmöglichkeiten für den Glasanbau (neue Kategorien, Datenblätter in `data/facade/`):
  - Farbe der Streben: weiß (wie jetzt), schwarz – vielleicht noch weitere Farben. Alles Weiße im Modell hat ein Material
    („Wintergarten Weiß“), das Spiel kann es umfärben (auch die Türflügel).
  - Stufen innen: Sandstein (wie jetzt), Holz, Fliesen … (eigenes Material „Stufen Wintergarten“).
- Wie bei der Fassade: erst im Entwurf, „Bauen“ setzt es um, wird gespeichert.

## Comments

03.12.2026: Umgesetzt.
- Modell (`build_storybook_conservatory.py`): Die Schnörkel haben ein eigenes Material „Wintergarten Zier“ (Zierkamm, Spitze,
  Knäufe, Zierbögen und Zapfen am Stirnbrett, Bögen in den Oberlichtern und das Fächer-Oberlicht der Tür) – so geht auch
  „weiß mit schwarzen Schnörkeln“. Streben, Rahmen, Säulen, Sparren und Türflügel bleiben „Wintergarten Weiß“.
- App „Fassade“: neuer Reiter „Glasanbau“ (nur, wenn der Laden einen hat) mit drei Reihen:
  - Streben (`conservatory_frame`): Weiß, Creme, Schwarz, Dunkelgrün, Salbei, Taubenblau (je 120 Taler)
  - Verzierungen (`conservatory_trim`): Weiß, Creme, Schwarz, Dunkelgrün (je 40), Messing (Material, 80)
  - Stufen innen (`conservatory_steps`): Sandstein, Marmor, Schiefer, Terrakotta, Eiche, Nussbaum (je 90)
  Alle frei wählbar (der Glasanbau selbst wird später freigeschaltet, Zettel 07). Datenblätter und Materialien schreibt
  `tools/blender/facade_options.py`. Kacheln: gezeichneter Glasanbau in den Farben (Streben + Schnörkel), Stufen als Materialprobe.
- Polaroid: Auf dem Reiter zeigt es den Glasanbau im Entwurf (mit Türen, Hauswand, Hinterzimmer, Rasen), der langsam hin- und
  herschwenkt (`TurntablePreview.show_conservatory`, `Conservatory.make_preview`, `GameConfig.facade_conservatory_swing`).
- Spiel: `Conservatory.apply_design` belegt die drei Materialien nach `FacadeDesign.config` (auch die Türflügel), bei jedem
  „Bauen“ und beim Laden. Erst Entwurf, „Bauen“ kostet und setzt um, wird gespeichert (wie die Fassade).
