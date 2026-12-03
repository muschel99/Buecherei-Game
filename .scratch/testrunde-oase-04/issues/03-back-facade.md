# 03 – Rückseite der Bücherei
Status: ready-for-agent

- Fehler: Links neben dem Glasanbau hat die weiße Steinreihe unten am Haus (Sockel) ein Loch.
- Die Rückseite (zum Garten) sieht noch nicht schön aus; sie soll sich in der App „Fassade“ mitgestalten lassen (passend zur
  Vorderseite oder eigene Wahl) – erst nachsehen, was die App dort heute schon ändert.

## Comments

03.12.2026: Das Loch in der Steinreihe ist zu (die obere Reihe begann an der Ecke 13 cm eingerückt; jetzt beginnt sie mit einem
kurzen Stein, `build_storybook_library.py plinth`). Der Rest (Gestalten in der App) ist noch offen.

03.12.2026 (später), Befund und Plan (noch nicht gebaut):
- Die zwei Fenster oben an der Rückseite gehören NICHT zur Fassade: `build_storybook_backyard.py house_backs` klebt sie als
  feste „surface_window“ mit zugezogenen rosa Vorhängen auf die Wand – darum ändern sie sich in der App nicht.
- Die Wand hinten (oben: `LibraryFacade._build_upper`, Abschnitt "back"; unten im Glasanbau: Kern „Rückwand Ziegel“, Rolle
  `facade_upper_wall`) folgt schon heute dem „Mauerwerk“. Beim Start „Alter Backstein“ (weather 1.0) → große Putzflecken, im
  Glasanbau auf Augenhöhe wie Gespenster.
- Plan: (1) Fenster hinten aus der Fassade (`FacadeLayout.upper_slots` + "back" bei u 1,6 und 4,8; Form, Rahmen, Gardinen,
  Blumenkästen wie vorn), feste Fenster aus dem Garten-Modell entfernen (Garten neu bauen). (2) Neue Kategorie „Rückwand“ im
  Reiter „Glasanbau“ (`back_wall`: wie die Fassade, Backstein gekalkt, rot, beige, Putz …; Datenblätter über
  `facade_options.py`, eigene Rolle im Kern statt `facade_upper_wall`, Kern neu bauen; FacadeDesign CATEGORIES/DEFAULTS, App
  PAGES, Polaroid `Conservatory.make_preview`). (3) Unten im Glasanbau (unter Glas, wettergeschützt) keine Putzflecken.
