"""Holzhäuschen im großen Garten (Etappe 8d, Zettel 05 der Oase; Wünsche der Entwicklerin nach der Testrunde): klein, frei
stehend, schräg gestellt, eine Etage, wie ein Tiny House mit Gauben (Fenster im Dach mit eigenem kleinen Satteldach).
Innen ein offener Raum bis unters schräge Dach mit sichtbaren Balken; durch die Gauben fällt Licht von oben (Wunsch: „ein
offener Raum“). Seit dem Lageplan der Entwicklerin größer (5,8 × 4,4 m) und übers Eck in der Gartenecke: die Gartenmauern stoßen
an die Seitenwände, die Veranda zeigt zum Bach, die Brücke führt direkt auf sie. Außen waagerechte Bretter als „ästhetische Mischung“ (Beispielbilder der Entwicklerin): türkis- und himmelblau
gestrichene Bretter, deren Farbe abblättert (helles Holz schaut durch – storybook.gdshaderinc weather/peel), dazwischen nacktes
Holz in Honig, Rotbraun, Silbergrau und ein paar dunkle Bretter, einzelne moosgrün gestrichene. Vor der Tür eine kleine
überdachte Veranda (zwei Pfosten, eigenes Satteldach) – Wunsch der Entwicklerin.

Aufruf (Terminal, im Projektordner):
    blender -b --factory-startup --python tools/blender/build_storybook_cottage.py [-- --render [--quick]] [--force]
Ergebnis: assets/models/world/garden_cottage.glb, Quelle assets/models/source/garden_cottage_storybook.blend
Lage: Ursprung = Mitte der Grundfläche am Boden; Vorderseite (Tür, Gauben) Blender -y = Godot +z. Das Spiel dreht das Häuschen
an seinen Platz (GameConfig.backyard_cottage_*, scripts/world/alley.gd); Breite und Tiefe aus GameConfig.backyard_cottage_size
(über assets/models/source/layout.json). Die Tür baut das Spiel (scenes/objects/cottage_door.tscn) an den Punkt
„GameSpot_cottage_door“ (Mitte der Öffnung unten auf der Außenfläche; Extras: Maße, Wanddicke, Veranda).
Kollision: Wände als Kästen „…-colonly“; Boden und Rampe vor der Tür setzt das Spiel (Boden FLOOR über dem Rasen).

Feinschliff (Wünsche der Entwicklerin nach dem Test): Jedes Brett hat seine eigene Holzmaserung – auch unter der Farbe, die
längs der Faser abgerieben ist und in Streifen abblättert (storybook_common.board_uv, Shader board_grain). Keine Vorhänge.
Innen senkrechte Bretter an den Wänden, unter dem Dach helle Bretter parallel zum First, darunter Sparren (an den Gauben
Wechsel wie beim Zimmermann), Firstpfette, Zangen; die Gauben-Nischen sind rundum mit Brettern ausgekleidet. Die Tür ist eine
Rahmentür mit Brettern und Fenster (eigene Datei assets/models/world/garden_cottage_door.glb, das Spiel hängt sie unter das
Scharnier von scenes/objects/cottage_door.tscn).
"""

import json
import math
import os
import random
import sys

from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import storybook_common as SC  # noqa: E402
import storybook_houses as SH  # noqa: E402
import storybook_lib as SB  # noqa: E402
import storybook_town as T  # noqa: E402
from storybook_lib import Body  # noqa: E402

GLB = os.path.join(SC.ROOT, "assets", "models", "world", "garden_cottage.glb")
DOOR_GLB = os.path.join(SC.ROOT, "assets", "models", "world", "garden_cottage_door.glb")
BLEND = os.path.join(SC.ROOT, "assets", "models", "source", "garden_cottage_storybook.blend")
STAMP = BLEND.replace(".blend", ".stamp")
L = json.load(open(os.path.join(SC.ROOT, "assets", "models", "source", "layout.json")))

## Grundfläche (Außenkante der Wände): Breite (Blender x) und Tiefe (Blender y)
W, D = float(L["backyard_cottage"][2]), float(L["backyard_cottage"][3])
## Höhen: Steinsockel, Oberkante Fußboden, Oberkante der Wände; Wanddicke
PLINTH = 0.12
FLOOR = 0.15
EAVES = 2.45
WALL_T = 0.14
## Dach: Neigung (Grad), Überstand an Traufe und Giebel; Dachkern 16 cm (storybook_town.cozy_roof: Oberfläche bis 17 cm darunter)
PITCH = 44.0
OVER = 0.32
GABLE_OVER = 0.3
TAN = math.tan(math.radians(PITCH))
SPAN = D / 2 + OVER
CORE_DOWN = 0.17 / math.cos(math.radians(PITCH))     # senkrechter Abstand Dachfläche – Unterseite des Dachkerns
ROOF_EAVES = EAVES - OVER * TAN + CORE_DOWN          # Höhe der Traufkante: Unterseite des Dachs liegt genau auf den Wänden
RIDGE = ROOF_EAVES + SPAN * TAN
## Tür (Mitte vorn) und Fenster: (Wand, Mitte entlang der Wand ab ihrem Anfang, Unterkante über dem Boden, Breite, Höhe)
DOOR_W, DOOR_H = 0.9, 1.95
WIN_W, WIN_H, WIN_SILL = 0.7, 0.95, 0.9
## Veranda vor der Tür: Tiefe (ab der Wand), Pfosten bei x = ±PORCH_X, Traufhöhe und Neigung des Vordachs
PORCH_DEPTH = 1.15
PORCH_X = 0.95
PORCH_EAVES = 2.3
PORCH_PITCH = 40.0
## Bretter: Arten (Material, Anteil); jede Reihe ist aus 1–3 Brettern zusammengesetzt, jedes Brett bekommt eine Art
BOARD_KINDS = (("b_turq", 24), ("b_sky", 19), ("b_honey", 17), ("b_red", 12), ("b_grey", 11), ("b_dark", 6), ("b_moss", 10))
## Gauben vorn: Mitte x, Vorderwand bei y = DY0, äußere halbe Breite, Fenster (Breite, Höhe)
DORMER_X = (-(W / 2 - 1.55), W / 2 - 1.55)
DY0 = -1.55
DORMER_HW = 0.5
DORMER_WIN = (0.56, 0.6)
DORMER_PITCH = 40.0


def roof_top(y):
    """Höhe der Dachfläche über dem Punkt y (beide Seiten)."""
    return ROOF_EAVES + (SPAN - abs(y)) * TAN


def roof_under(y):
    """Unterseite des Dachkerns über dem Punkt y – dort endet die Innenverkleidung."""
    return roof_top(y) - CORE_DOWN


## Gauben: Traufhöhe = Dachfläche an der Vorderwand + Fenster mit etwas Rand; dort, wo die Dachfläche diese Höhe erreicht,
## endet die Gaube hinten (DY1)
DORMER_EAVES = roof_top(DY0) + 0.12 + DORMER_WIN[1] + 0.14
DY1 = -(ROOF_EAVES + SPAN * TAN - DORMER_EAVES) / TAN


def mats(M):
    """Alle Holzteile mit Maserung je Brett (board = Stärke, storybook_common.board_uv); gestrichene Bretter mit verwitterter
    Farbe, die längs der Faser abgerieben ist und in Streifen abblättert (helles, ergrautes Holz schaut durch)."""
    mk = SC.make_material
    wood = (0.76, 0.6, 0.42)       # helles Holz unter der Farbe
    # gestrichene Bretter: Farbe blättert ab (eigene Materialien – nur die tragen die Verwitterung ins Spiel)
    M["b_turq"] = mk("Bretter Türkis abgeblättert", (0.36, 0.64, 0.68), grain="paint", rough=0.8, vary=0.08, own=True,
                     weather=0.85, weather_color=wood, peel=0.62, board=1.0, bump=0.35)
    M["b_sky"] = mk("Bretter Himmelblau verblichen", (0.55, 0.7, 0.78), grain="paint", rough=0.82, vary=0.08, own=True,
                    weather=0.9, weather_color=(0.72, 0.56, 0.38), peel=0.78, board=1.0, bump=0.35)
    M["b_moss"] = mk("Bretter Moosgrün abgeblättert", (0.38, 0.5, 0.36), grain="paint", rough=0.85, vary=0.1, own=True,
                     weather=0.8, weather_color=(0.66, 0.51, 0.35), peel=0.55, board=1.0, bump=0.35)
    # nacktes Holz
    M["b_honey"] = mk("Bretter Holz Honig", (0.7, 0.5, 0.31), grain="wood", rough=0.85, vary=0.1, bump=0.35, board=1.0)
    M["b_red"] = mk("Bretter Holz Rotbraun", (0.58, 0.34, 0.21), grain="wood", rough=0.85, vary=0.1, bump=0.35, board=1.0)
    M["b_grey"] = mk("Bretter Holz Silbergrau", (0.64, 0.6, 0.53), grain="wood", rough=0.9, vary=0.1, bump=0.35, board=1.0)
    M["b_dark"] = mk("Bretter Holz Dunkel", (0.42, 0.31, 0.22), grain="wood", rough=0.85, vary=0.1, bump=0.35, board=1.0)
    M["core"] = mk("Wandkern Häuschen", (0.3, 0.23, 0.18), grain="wood", rough=0.9, vary=0.06)
    M["h_join"] = mk("Lack Rahmen Häuschen", (0.93, 0.89, 0.8), grain="paint", rough=0.75, vary=0.04, own=True, weather=0.45,
                     weather_color=wood, peel=0.2, board=0.8, bump=0.4)
    M["shutter"] = mk("Lack Läden Häuschen", (0.24, 0.45, 0.48), grain="paint", rough=0.78, vary=0.06, own=True, weather=0.75,
                      weather_color=wood, peel=0.4, board=0.8, bump=0.4)
    M["in_wood"] = mk("Holz Häuschen innen", (0.8, 0.63, 0.43), grain="wood", rough=0.85, vary=0.07, bump=0.4, board=0.7)
    M["ceiling"] = mk("Dachbretter Häuschen innen", (0.86, 0.72, 0.52), grain="wood", rough=0.85, vary=0.07, bump=0.4, board=0.75)
    M["in_floor"] = mk("Dielen Häuschen", (0.6, 0.42, 0.27), grain="wood", rough=0.8, vary=0.08, bump=0.45, board=0.9)
    M["beam"] = mk("Balken Häuschen", (0.5, 0.34, 0.21), grain="wood", rough=0.85, vary=0.08, bump=0.45, board=0.8)
    M["shingle"] = mk("Holzschindeln Häuschen", (0.42, 0.34, 0.29), grain="wood", rough=0.9, vary=0.1, bump=0.4)
    M["shingle_cap"] = mk("Holzschindeln First", (0.33, 0.26, 0.22), grain="wood", rough=0.9, vary=0.08)
    M["deck"] = mk("Holz Veranda", (0.56, 0.42, 0.3), grain="wood", rough=0.85, vary=0.1, bump=0.45, board=0.9)
    M["pipe"] = mk("Ofenrohr Eisen", (0.22, 0.21, 0.2), grain="smooth", rough=0.55, metal=0.5, vary=0.04)
    # Tür: Lack wie die Bretter, innen blättert nichts ab (im Türblatt-Modell ist innen Spiel +z)
    M["door_paint"] = mk("Tür Häuschen Petrol", (0.27, 0.5, 0.53), grain="paint", rough=0.75, vary=0.05, own=True, weather=0.6,
                         weather_color=wood, peel=0.3, board=1.0, bump=0.35, clean_side=(0.0, 0.0, 1.0, 0.0))
    M["door_brass"] = mk("Messing Türknauf", (0.8, 0.62, 0.32), grain="smooth", rough=0.32, metal=0.85, vary=0.03)


def board_kind(rnd, avoid=None):
    """Zufällige Brettart nach Anteil (nicht dieselbe wie avoid – Nachbarn sollen sich unterscheiden)."""
    kinds = [(k, w) for k, w in BOARD_KINDS if k != avoid]
    r = rnd.uniform(0, sum(w for _, w in kinds))
    for k, w in kinds:
        r -= w
        if r <= 0:
            return k
    return kinds[-1][0]


def clip_band(poly, axis, lo, hi):
    """Konvexes Vieleck poly [(x, y), …] auf das Band lo <= Koordinate[axis] <= hi beschneiden."""
    def clip(pts, inside):
        out = []
        for i in range(len(pts)):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            fa, fb = inside(a), inside(b)
            if fa >= 0:
                out.append(a)
            if (fa >= 0) != (fb >= 0):
                t = fa / (fa - fb)
                out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
        return out
    pts = clip(poly, lambda q: q[axis] - lo)
    pts = clip(pts, lambda q: hi - q[axis]) if pts else []
    clean = []
    for q in pts:
        if not clean or (abs(q[0] - clean[-1][0]) > 1e-5 or abs(q[1] - clean[-1][1]) > 1e-5):
            clean.append(q)
    if len(clean) > 1 and abs(clean[0][0] - clean[-1][0]) < 1e-5 and abs(clean[0][1] - clean[-1][1]) < 1e-5:
        clean.pop()
    return clean


def poly_area(pts):
    return 0.5 * sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts)))


def plank_outlines(outline, axis, width, gap=0.004, phase=0.0):
    """Ein Feld (konvexer Umriss) in Bretter teilen: Streifen quer zur Achse axis (0 = senkrechte Bretter nebeneinander, 1 =
    waagerechte Bretter übereinander), je width breit, mit schmaler Fuge. Liefert die Umrisse (gegen den Uhrzeigersinn)."""
    if poly_area(outline) < 0:
        outline = list(reversed(outline))
    lo = min(q[axis] for q in outline)
    hi = max(q[axis] for q in outline)
    out = []
    a = lo - phase
    while a < hi - 0.012:
        b = a + width
        pts = clip_band(outline, axis, max(a, lo) + gap / 2, min(b, hi) - gap / 2 if b < hi else hi)
        if len(pts) >= 3 and poly_area(pts) > 2e-4:
            out.append(pts)
        a = b
    return out


def walls_list():
    """Die vier Wände als (Anfang, Ende) der Außenkante, außen rechts der Laufrichtung (wie storybook_town.wall_matrix):
    vorn (-y), rechts (+x), hinten (+y), links (-x)."""
    a, b, c, d = (-W / 2, -D / 2), (W / 2, -D / 2), (W / 2, D / 2), (-W / 2, D / 2)
    return {"front": (a, b), "right": (b, c), "back": (c, d), "left": (d, a)}


## Seitenfenster so weit hinter der Vorderkante (m): im Garten steht das Häuschen übers Eck, die Gartenmauern treffen die
## Seitenwände etwa 2,7 m hinter der Vorderkante – die Fenster liegen davor, im Garten
SIDE_WIN = 1.5


def openings():
    """Öffnungen je Wand: (Mitte entlang der Wand ab ihrem Anfang, Unterkante, Breite, Höhe) – z ab Boden des Modells. Die
    rechte Wand beginnt vorn, die linke hinten (walls_list). Hinten ein Fenster mit Blick auf die Wiese hinter der Mauer."""
    win = lambda x, w=WIN_W: (x, FLOOR + WIN_SILL, w, WIN_H)  # noqa: E731
    return {
        "front": [(W / 2, FLOOR, DOOR_W, DOOR_H), win(W / 2 - (W / 2 - 1.1)), win(W / 2 + (W / 2 - 1.1))],
        "right": [win(SIDE_WIN)],
        "back": [win(W / 2, 0.9)],
        "left": [win(D - SIDE_WIN), (D / 2, EAVES + 0.55, 0.42, 0.42)],   # Fensterchen im Giebel (Raum offen bis unters Dach)
    }


def wall_outline(key, length):
    """Umriss einer Wand in ihrer Ebene (x entlang, y hoch): Vorder- und Rückwand rechteckig bis zur Traufe, die Seiten mit
    Giebeldreieck bis knapp unter die Dachunterseite (3 cm in den Dachkern hinein, damit keine Fuge bleibt)."""
    if key in ("front", "back"):
        return [(0.0, PLINTH), (length, PLINTH), (length, EAVES), (0.0, EAVES)]
    return [(0.0, PLINTH), (length, PLINTH), (length, EAVES), (length / 2, roof_under(0.0) + 0.03), (0.0, EAVES)]


def lining_outline(key, length):
    """Umriss der Innenverkleidung einer Wand (in ihrer Ebene): unten am Fußboden, oben 3 mm in die Dachbretter hinein."""
    a0, a1 = WALL_T, length - WALL_T
    yin = D / 2 - WALL_T - 0.02
    if key in ("front", "back"):
        top = roof_under(yin) - 0.017
        return [(a0, FLOOR - 0.01), (a1, FLOOR - 0.01), (a1, top), (a0, top)]
    top = lambda a: roof_under(a - length / 2) - 0.017  # noqa: E731   (entlang der Seitenwand: Abstand zur Mitte = |y|)
    return [(a0, FLOOR - 0.01), (a1, FLOOR - 0.01), (a1, top(a1)), (length / 2, top(length / 2)), (a0, top(a0))]


def walls(M, C):
    """Wände: Kern (Holz), außen waagerechte Bretter in gemischten Arten (jede Reihe aus 1–3 Brettern, schmale Schattenfuge
    dazwischen), an den Giebeln senkrechte Bretter, innen helle Verkleidung; alles mit den Öffnungen geschnitten. Ecken: Vorder-
    und Rückwand laufen über die Ecken, die Seiten liegen dazwischen."""
    ops = openings()
    rnd = random.Random(77)
    for key, (p0, p1) in walls_list().items():
        length = T.seg_len(p0, p1)
        inset = 0.0 if key in ("front", "back") else WALL_T
        m = T.wall_matrix(p0, p1)
        core = Body("Wand %s" % key, M["core"], C["walls"], seed=500 + len(key), vary=0.03)
        outline = [(max(inset, min(length - inset, x)), y) for x, y in wall_outline(key, length)]
        core.slab(outline, WALL_T, m @ Matrix.Translation((0, 0, -WALL_T)), dent=0.0)
        boards = {k: Body("Bretter %s %s" % (key, k), M[k], C["walls"], seed=510 + len(key) + n, vary=0.07)
                  for n, (k, _) in enumerate(BOARD_KINDS)}
        z = PLINTH + 0.06
        row = 0
        above = []
        while z < EAVES - 0.05:
            top = min(z + 0.16, EAVES - 0.01)
            x0 = -0.03 if key in ("front", "back") else 0.0
            x1 = length + 0.03 if key in ("front", "back") else length
            # Stöße: 0–2 je Reihe, jedes Stück mindestens 0,8 m
            cuts = [x0, x1]
            for _ in range(rnd.choice((0, 1, 1, 2))):
                c = rnd.uniform(x0 + 0.8, x1 - 0.8)
                if all(abs(c - q) > 0.8 for q in cuts):
                    cuts.append(c)
            cuts.sort()
            row_kinds = []
            for a, b in zip(cuts, cuts[1:]):
                mid = (a + b) / 2
                over = [k for (aa, bb, k) in above if aa <= mid <= bb]
                kind = board_kind(rnd, row_kinds[-1] if row_kinds else (over[0] if over else None))
                row_kinds.append(kind)
                boards[kind].box(((a + b) / 2, (z + top) / 2, 0.012 + 0.004 * (row % 2)), (b - a - 0.006, top - z, 0.024),
                                 step=0.7, dent=0.003, matrix=m)
            above = [(a, b, k) for (a, b), k in zip(zip(cuts, cuts[1:]), row_kinds)]
            z = top + 0.005
            row += 1
        if key in ("left", "right"):
            x = 0.12
            last = None
            while x < length - 0.1:
                h = roof_under(0.0) - (abs(x - length / 2) / (length / 2)) * (roof_under(0.0) - EAVES) - EAVES - 0.02
                if h > 0.08:
                    last = board_kind(rnd, last)
                    boards[last].box((x, EAVES + h / 2 + 0.01, 0.014), (0.2, h, 0.028), step=0.7, dent=0.003, matrix=m)
                x += 0.21
        # innen senkrechte Bretter: an den Längswänden bis unter die Dachbretter (ein Fries über den Wandfarben des Raums),
        # an den Giebeln bis unter die Dachschräge
        lining = Body("Verkleidung %s" % key, M["in_wood"], C["inside"], seed=520 + len(key), vary=0.07, bevel=0.003)
        for pts in plank_outlines(lining_outline(key, length), 0, 0.125, gap=0.004, phase=rnd.uniform(0.0, 0.1)):
            lining.slab(pts, 0.02, m @ Matrix.Translation((0, 0, -WALL_T - 0.02)), dent=0.0008)
        cuts = [(p0, p1, x, z0, w, h, 0.0, 0.0) for x, z0, w, h in ops.get(key, [])]
        for body in [core, lining] + [b for b in boards.values() if len(b.bm.verts)]:
            obj = body.build()
            T.cut(obj, cuts, bevel=0.0)


def trims_and_windows(M, C):
    """Eckbretter, Fenster (Rahmen, Sprossen, Glas, Vorhänge), Fensterbänke, Läden und Blumenkästen vorn, Türzarge."""
    t = Body("Eckbretter", M["h_join"], C["walls"], seed=530, vary=0.04, bevel=0.006)
    for sx in (-1, 1):
        for sy in (-1, 1):
            t.box((sx * (W / 2 + 0.005), sy * (D / 2 + 0.005), (PLINTH + EAVES) / 2), (0.13, 0.13, EAVES - PLINTH), step=0.6,
                  dent=0.002)
    t.build()
    ops = openings()
    k = 0
    for key, (p0, p1) in walls_list().items():
        for x, z0, w, h in ops.get(key, []):
            if key == "front" and abs(x - W / 2) < 0.01:
                continue  # Tür
            fm = T.wall_matrix(p0, p1, x, z0, 0.03)
            SH.window(M, C, "Fenster %d" % k, fm, w, h, 0.0, panes=(2, 2) if h > 0.5 else (1, 1), curtains=False, seed=540 + k,
                      frame="h_join")
            sill = Body("Fensterbank %d" % k, M["h_join"], C["windows"], seed=560 + k, vary=0.04, bevel=0.006)
            sill.box((0.0, -0.03, 0.05), (w + 0.16, 0.06, 0.12), step=0.5, dent=0.002, matrix=fm)
            sill.build()
            if key == "front":
                T.shutters(M, C, "Läden %d" % k, fm, w, h, mat="shutter", open_off=8.0, seed=570 + k)
                SC.planter_box(M, C["pots"], "Blumenkasten %d" % k, fm @ Matrix.Translation((0, -0.2, 0.08)), w + 0.06, 0.2, 0.18,
                               seed=580 + k)
            k += 1
    # Türzarge vorn (die Tür selbst baut das Spiel)
    p0, p1 = walls_list()["front"]
    fm = T.wall_matrix(p0, p1, W / 2, FLOOR, 0.0)
    z = Body("Türzarge", M["h_join"], C["walls"], seed=590, vary=0.04, bevel=0.006)
    for sx in (-1, 1):
        z.box((sx * (DOOR_W / 2 + 0.05), DOOR_H / 2, -WALL_T / 2 + 0.02), (0.1, DOOR_H, WALL_T + 0.08), step=0.5, dent=0.002, matrix=fm)
    z.box((0.0, DOOR_H + 0.06, -WALL_T / 2 + 0.02), (DOOR_W + 0.3, 0.12, WALL_T + 0.08), step=0.5, dent=0.002, matrix=fm)
    z.box((0.0, -0.015, -WALL_T / 2), (DOOR_W, 0.03, WALL_T), step=0.5, dent=0.001, matrix=fm)  # Schwelle
    z.build()


def base_and_floor(M, C):
    """Steinsockel rund um die Wände, Dielenboden innen, Veranda vor der Tür (Dielen auf Pfosten, Steinstufe davor, Töpfe)."""
    s = Body("Sockel", M["stone"], C["walls"], seed=600, vary=0.08, bevel=0.01)
    for (p0, p1) in walls_list().values():
        T.wall_run(s, p0, p1, 0.0, PLINTH, thick=WALL_T + 0.06, inset=-0.03, ext=(0.03, 0.03), step=0.4, dent=0.006)
    s.build()
    f = Body("Dielen", M["in_floor"], C["inside"], seed=601, vary=0.06)
    inner = W - 2 * WALL_T, D - 2 * WALL_T
    n = int(inner[0] / 0.16)
    for i in range(n):
        x = -inner[0] / 2 + (i + 0.5) * inner[0] / n
        f.box((x, 0.0, FLOOR - 0.035), (inner[0] / n - 0.004, inner[1], 0.07), step=0.9, dent=0.002)
    f.build()
    under = Body("Unterboden", M["beam"], C["inside"], seed=602, vary=0.04)
    under.box((0.0, 0.0, (0.02 + FLOOR - 0.07) / 2), (inner[0], inner[1], FLOOR - 0.07 - 0.02), step=1.0, dent=0.0)
    under.build()
    v = Body("Veranda", M["deck"], C["deco"], seed=603, vary=0.1, bevel=0.006)
    y0 = -D / 2 - 0.035
    rows = 6
    step_y = (PORCH_DEPTH - 0.04) / rows
    for i in range(rows):
        v.box((0.0, y0 - step_y * (i + 0.5), FLOOR - 0.02), (2 * PORCH_X + 0.16, step_y - 0.008, 0.04), step=0.6, dent=0.003)
    for sx in (-1, 1):
        for y in (y0 - 0.1, porch_front() + 0.06):
            v.box((sx * PORCH_X, y, (FLOOR - 0.04) / 2), (0.1, 0.1, FLOOR - 0.04), step=0.5, dent=0.002)
    v.build()
    st = Body("Stufe", M["stone"], C["deco"], seed=604, vary=0.08, bevel=0.01)
    st.box((0.0, porch_front() - 0.16, (FLOOR / 2) / 2), (1.3, 0.3, FLOOR / 2), step=0.5, dent=0.004)
    st.build()
    for k, sx in enumerate((-1, 1)):
        SC.pot(M, C["pots"], "Topf Veranda %d" % k, (sx * (PORCH_X - 0.2), y0 - 0.25, FLOOR), 0.16, 0.28, seed=610 + k)


def porch_front():
    """Vorderkante der Veranda (Blender y)."""
    return -D / 2 - PORCH_DEPTH


def porch_roof(M, C):
    """Vordach über der Veranda: zwei Pfosten auf den Dielen, Querbalken darauf, Wandbalken an der Front, kleines Satteldach
    (First quer zur Wand – es läuft hinten in die Traufe des großen Dachs), vorn ein Giebel aus senkrechten Brettern."""
    yf = porch_front() + 0.06
    p = Body("Veranda Pfosten", M["h_join"], C["deco"], seed=700, vary=0.04, bevel=0.008)
    for sx in (-1, 1):
        p.box((sx * PORCH_X, yf, (FLOOR + PORCH_EAVES) / 2), (0.11, 0.11, PORCH_EAVES - FLOOR), step=0.5, dent=0.002)
        # Kopfband zwischen Pfosten und Querbalken
        p.span(Vector((sx * (PORCH_X - 0.05), yf, PORCH_EAVES - 0.38)), Vector((sx * (PORCH_X - 0.34), yf, PORCH_EAVES - 0.08)),
               0.06, 0.06, step=0.3, dent=0.002)
    p.box((0.0, yf, PORCH_EAVES - 0.07), (2 * PORCH_X + 0.24, 0.12, 0.14), step=0.6, dent=0.002)   # Querbalken
    p.box((0.0, -D / 2 - 0.05, PORCH_EAVES - 0.07), (2 * PORCH_X + 0.24, 0.07, 0.14), step=0.6, dent=0.002)   # Wandbalken
    for sx in (-1, 1):
        p.box((sx * (PORCH_X + 0.05), (yf - D / 2 - 0.05) / 2, PORCH_EAVES - 0.07), (0.1, abs(yf + D / 2 + 0.05), 0.14), step=0.6,
              dent=0.002)
    p.build()
    span = PORCH_X + 0.22
    a = math.radians(PORCH_PITCH)
    ridge = PORCH_EAVES + span * math.tan(a)
    y_back = -D / 2 + 0.05
    y_front = yf - 0.22
    frame = Matrix.Translation((0.0, (y_back + y_front) / 2, 0.0)) @ Matrix.Rotation(math.pi / 2, 4, "Z")
    T.cozy_roof(M, C, "Vordach", frame, y_back - y_front, span, PORCH_EAVES, PORCH_PITCH, "shingle", cap_mat="shingle_cap",
                ends=(0.0, 0.0), seed=705, tile_w=0.24, row=0.2)
    # Giebeldreieck vorn aus senkrechten Brettern (gemischte Arten wie die Wände)
    rnd = random.Random(91)
    under = lambda x: ridge - abs(x) * math.tan(a) - 0.2  # noqa: E731
    gb = {}
    x = -PORCH_X - 0.02
    last = None
    while x < PORCH_X + 0.02:
        h = under(x) - PORCH_EAVES
        if h > 0.05:
            last = board_kind(rnd, last)
            body = gb.setdefault(last, Body("Vordach Giebel %s" % last, M[last], C["deco"], seed=710 + len(gb), vary=0.07))
            body.box((x, yf, PORCH_EAVES + h / 2), (0.15, 0.03, h), step=0.5, dent=0.002)
        x += 0.16
    for body in gb.values():
        body.build()


def roof(M, C):
    """Satteldach aus Holzschindeln (Traufen vorn und hinten), Löcher für die Gauben in Kern und Schindeln, die Gauben (Vorderwand
    mit Fenster, Seitenwände, eigenes Satteldach) und ein Ofenrohr hinten."""
    a = math.radians(PITCH)
    holes = []
    x_left = -W / 2 - GABLE_OVER
    for cx in DORMER_X:
        s0 = (SPAN - abs(DY0) - 0.06) / math.cos(a)
        s1 = (SPAN - abs(DY1) + 0.25) / math.cos(a)
        holes.append((cx - DORMER_HW - x_left - 0.04, cx + DORMER_HW - x_left + 0.04, s0, s1))
    T.cozy_roof(M, C, "Dach", Matrix.Identity(4), W, SPAN, ROOF_EAVES, PITCH, "shingle", cap_mat="shingle_cap",
                ends=(GABLE_OVER, GABLE_OVER), holes=holes, seed=620, tile_w=0.28, row=0.22)
    core = [o for o in C["roof"].objects if o.name.startswith("Dach Dachflächen")][0]
    cutters = []
    for cx in DORMER_X:
        cutters.append(SB.cutter((cx, (DY0 + 0.06 + DY1 + 0.1) / 2, 3.5), (2 * DORMER_HW - 0.12, DY1 + 0.1 - DY0 - 0.06, 3.0)))
    SB.boolean_cut(core, cutters)
    for i, cx in enumerate(DORMER_X):
        dormer(M, C, cx, i)
    # Ofenrohr auf der hinteren Fläche
    px, py = -1.25, 0.75
    p = Body("Ofenrohr", M["pipe"], C["roof"], seed=640, vary=0.03)
    z0 = roof_top(py) - 0.12
    p.tube([(px, py, z0), (px, py, z0 + 0.85)], 0.075, segs=14)
    p.tube([(px, py, z0 + 0.86), (px, py, z0 + 0.9)], 0.13, segs=14)
    p.lathe([(0.0, 0.0), (0.16, 0.0), (0.0, 0.09)], (px, py, z0 + 0.95), segs=14)
    p.build()


def dormer_under(x_rel):
    """Unterseite des Gaubendach-Kerns (Abstand x_rel von der Gaubenmitte): Dachfläche minus 17 cm senkrecht zur Fläche
    (storybook_town.cozy_roof)."""
    a = math.radians(DORMER_PITCH)
    return DORMER_EAVES + (DORMER_HW + 0.08 - abs(x_rel)) * math.tan(a) - 0.17 / math.cos(a)


## Gauben-Nische innen: halbe lichte Breite (Innenfläche der Wangen-Verkleidung), Vorderkante (Innenfläche der Verkleidung
## vorn), Rückwand (Oberkante des Lochs im Dach)
NICHE_HW = DORMER_HW - 0.085
NICHE_Y0 = DY0 + 0.095
NICHE_Y1 = DY1 + 0.1
## Unterkante der Sparren (14 cm senkrecht zur Dachfläche unter der Dachunterseite: 2 cm Bretter + 12 cm Sparren)
RAFTER_DOWN = 0.14 / math.cos(math.radians(PITCH))


def niche_ceiling(x_rel):
    """Unterkante der Bretter unter dem Gaubendach (in der Nische)."""
    return dormer_under(x_rel) - 0.016


def board_bodies(M, coll, name, seed):
    """Je Brettart ein Körper (gemischte Bretter wie an den Wänden)."""
    return {k: Body("%s %s" % (name, k), M[k], coll, seed=seed + n, vary=0.07) for n, (k, _) in enumerate(BOARD_KINDS)}


def dormer(M, C, cx, i):
    """Gaube bei x = cx: Vorderwand (Kern, außen waagerechte Bretter in gemischten Arten, mit Fenster) von der Dachfläche bis
    unter ihr Dach, zwei Seitenwangen (Kern, außen waagerechte Bretter bis auf die Dachfläche), eigenes kleines Satteldach,
    Ortgangbretter. Innen eine saubere Nische: Wechsel (Balken) unter der Vorderwand, Wangen, Vorderwand mit Fenster, Rückwand
    und Decke unter dem Gaubendach – alles mit Brettern verkleidet."""
    rnd = random.Random(640 + i)
    hw = DORMER_HW
    z_lo = roof_under(DY0) - 0.02
    span = hw + 0.08
    a = math.radians(DORMER_PITCH)
    ridge = DORMER_EAVES + span * math.tan(a)
    under = lambda x: DORMER_EAVES + (span - abs(x)) * math.tan(a) - 0.12 / math.cos(a)  # noqa: E731
    win_z = roof_top(DY0) + 0.12
    fm = Matrix.Translation((cx, DY0, win_z)) @ Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    win_cut = lambda: SB.cutter((0, DORMER_WIN[1] / 2, 0), (DORMER_WIN[0], DORMER_WIN[1], 0.8), matrix=fm)  # noqa: E731
    # Vorderwand: Kern (Umriss x, z in der Ebene y = DY0, Dicke nach +y), davor Bretter
    front = Body("Gaube %d Vorderwand" % i, M["core"], C["roof"], seed=650 + i, vary=0.04)
    outline = [(cx - hw, z_lo), (cx + hw, z_lo), (cx + hw, DORMER_EAVES), (cx, under(0.0) + 0.02), (cx - hw, DORMER_EAVES)]
    to_xz = lambda y: Matrix(((1, 0, 0, 0), (0, 0, 1, y), (0, 1, 0, 0), (0, 0, 0, 1)))  # noqa: E731
    front.slab(outline, 0.08, to_xz(DY0), dent=0.0)
    SB.boolean_cut(front.build(), [win_cut()])
    boards = board_bodies(M, C["roof"], "Gaube %d Bretter vorn" % i, 652 + 10 * i)
    # (die Bretter der Wangen decken die Ecken: vorn enden die Bretter an der Außenkante des Kerns)
    face = [(cx - hw, roof_top(DY0) - 0.05), (cx + hw, roof_top(DY0) - 0.05), (cx + hw, DORMER_EAVES), (cx, under(0.0) + 0.02),
            (cx - hw, DORMER_EAVES)]
    last = None
    for pts in plank_outlines(face, 1, 0.16, gap=0.005, phase=0.02):
        last = board_kind(rnd, last)
        boards[last].slab(pts, 0.024, to_xz(DY0 - 0.024), dent=0.0008)
    for body in boards.values():
        if len(body.bm.verts):
            SB.boolean_cut(body.build(), [win_cut()])
    SH.window(M, C, "Gaubenfenster %d" % i, fm @ Matrix.Translation((0, 0, 0.02)), DORMER_WIN[0], DORMER_WIN[1], 0.0, panes=(2, 2),
              curtains=False, seed=660 + i, frame="h_join")
    # Seitenwangen: Kern (Umriss y, z in der Ebene x = cx ± hw, Dicke nach innen), außen waagerechte Bretter bis auf die Dachfläche
    cheeks = Body("Gaube %d Wangen" % i, M["core"], C["roof"], seed=670 + i, vary=0.04)
    cheek_boards = board_bodies(M, C["roof"], "Gaube %d Bretter Wangen" % i, 672 + 10 * i)
    for side in (-1, 1):
        x = cx + side * hw
        to_yz = lambda xx: Matrix(((0, 0, -side, xx), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # noqa: E731
        pts = [(DY0, roof_under(DY0) - 0.02), (DY1, roof_under(DY1) - 0.02), (DY1, DORMER_EAVES), (DY0, DORMER_EAVES)]
        cheeks.slab(pts, 0.07, to_yz(x), dent=0.0)
        # Bretter: von der Vorderkante (vor den Brettern der Vorderwand) bis dahin, wo die Dachfläche sie verdeckt
        y_back = DY1 + 0.04
        skin = [(DY0 - 0.024, roof_top(DY0 - 0.024) - 0.05), (y_back, roof_top(y_back) - 0.05), (y_back, DORMER_EAVES),
                (DY0 - 0.024, DORMER_EAVES)]
        last = None
        for pts in plank_outlines(skin, 1, 0.16, gap=0.005, phase=0.02):
            last = board_kind(rnd, last)
            cheek_boards[last].slab(pts, 0.024, to_yz(x + side * 0.024), dent=0.0008)
    cheeks.build()
    for body in cheek_boards.values():
        if len(body.bm.verts):
            body.build()
    # --- Nische innen ---
    lining = Body("Gaube %d Nische" % i, M["in_wood"], C["inside"], seed=675 + i, vary=0.07)
    ceil_side = niche_ceiling(NICHE_HW) + 0.004
    # Wangen innen: waagerechte Bretter von der Unterkante der Sparren bis unter die Decke der Nische
    for side in (-1, 1):
        x = cx + side * (hw - 0.07)
        to_yz = Matrix(((0, 0, -side, x), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
        pts = [(NICHE_Y0 - 0.01, roof_under(NICHE_Y0) - RAFTER_DOWN), (NICHE_Y1 + 0.01, roof_under(NICHE_Y1) - RAFTER_DOWN),
               (NICHE_Y1 + 0.01, ceil_side), (NICHE_Y0 - 0.01, ceil_side)]
        for q in plank_outlines(pts, 1, 0.12, gap=0.003, phase=0.01):
            lining.slab(q, 0.015, to_yz, dent=0.0006)
    # Wechsel unter der Vorderwand (trägt sie, wo das Dach ausgeschnitten ist): Innenseite bündig mit der Verkleidung vorn
    beam_top = roof_under(DY0) + 0.1
    beam_bottom = roof_under(NICHE_Y0) - RAFTER_DOWN
    tr = Body("Gaube %d Wechsel" % i, M["beam"], C["inside"], seed=679 + i, vary=0.05, bevel=0.005)
    tr.box((cx, (DY0 - 0.03 + NICHE_Y0) / 2, (beam_top + beam_bottom) / 2), (2 * hw + 0.06, NICHE_Y0 + 0.03 - DY0, beam_top - beam_bottom),
           step=0.5, dent=0.0015)
    tr.build()
    # Vorderwand innen: senkrechte Bretter vom Wechsel bis unter die Decke (Giebelform), mit Fensterloch
    gable = lambda xr: niche_ceiling(xr) + 0.004  # noqa: E731
    pts = [(cx - NICHE_HW, beam_top - 0.004), (cx + NICHE_HW, beam_top - 0.004), (cx + NICHE_HW, gable(NICHE_HW)),
           (cx, gable(0.0)), (cx - NICHE_HW, gable(NICHE_HW))]
    front_in = Body("Gaube %d Nische vorn" % i, M["in_wood"], C["inside"], seed=677 + i, vary=0.07)
    for q in plank_outlines(pts, 0, 0.11, gap=0.003, phase=0.02):
        front_in.slab(q, 0.015, to_xz(NICHE_Y0 - 0.015), dent=0.0006)
    SB.boolean_cut(front_in.build(), [win_cut()])
    # Rückwand der Nische (oberer Rand des Lochs im Dach): von der Unterkante der Sparren bis unter die Decke
    pts = [(cx - NICHE_HW, roof_under(NICHE_Y1) - RAFTER_DOWN), (cx + NICHE_HW, roof_under(NICHE_Y1) - RAFTER_DOWN),
           (cx + NICHE_HW, gable(NICHE_HW)), (cx, gable(0.0)), (cx - NICHE_HW, gable(NICHE_HW))]
    for q in plank_outlines(pts, 0, 0.11, gap=0.003, phase=0.04):
        lining.slab(q, 0.015, to_xz(NICHE_Y1), dent=0.0006)
    # Decke der Nische: Bretter längs (in y) unter beiden Flächen des Gaubendachs
    for side in (-1, 1):
        lo = Vector((cx + side * (NICHE_HW + 0.01), 0.0, niche_ceiling(NICHE_HW + 0.01) + 0.015))
        hi = Vector((cx, 0.0, niche_ceiling(0.0) + 0.015))
        u = (hi - lo).normalized()
        n = Vector((0, 1, 0)).cross(u)
        if n.z > 0:
            n = -n
        m = Matrix(((u.x, 0, n.x, lo.x), (u.y, 1, n.y, 0), (u.z, 0, n.z, lo.z), (0, 0, 0, 1)))
        width = (hi - lo).length + 0.01
        rect = [(0.0, NICHE_Y0 - 0.01), (width, NICHE_Y0 - 0.01), (width, NICHE_Y1 + 0.01), (0.0, NICHE_Y1 + 0.01)]
        for q in plank_outlines(rect, 0, 0.1, gap=0.003, phase=0.0):
            lining.slab(q, 0.015, m, dent=0.0006)
    lining.build()
    # Gaubendach: hinten läuft es ganz in die Dachfläche (der First trifft sie erst bei DY1 + 0,5) – alles, was hinter der
    # Nische unter der großen Dachfläche läge, schneidet der Kasten weg (sonst stachen Ecken innen durch die Dachbretter).
    # self_intersect: Ziegelreihen und Dachkern bestehen aus sich durchdringenden Teilen – ohne leerte Blender sie ganz (die kleinen
    # Dächer fehlten, Hinweis der Entwicklerin)
    y_end = DY1 + 0.6
    frame = Matrix.Translation((cx, (DY0 - 0.12 + y_end) / 2, 0)) @ Matrix.Rotation(math.pi / 2, 4, "Z")
    before = set(C["roof"].objects)
    T.cozy_roof(M, C, "Gaubendach %d" % i, frame, y_end - DY0 + 0.12, span, DORMER_EAVES, DORMER_PITCH, "shingle",
                cap_mat="shingle_cap", ends=(0.0, 0.0), seed=680 + i, tile_w=0.24, row=0.2, verge=False)
    pa = math.radians(PITCH)
    mf = Matrix(((1, 0, 0, cx), (0, math.cos(pa), -math.sin(pa), NICHE_Y1), (0, math.sin(pa), math.cos(pa), roof_top(NICHE_Y1)),
                 (0, 0, 0, 1)))
    for obj in [o for o in C["roof"].objects if o not in before and o.type == "MESH"]:
        SB.boolean_cut(obj, [SB.cutter((0.0, 0.9, -0.52), (2.0, 1.8, 1.0), matrix=mf)], self_intersect=True)
    ob = Body("Gaube %d Ortgang" % i, M["h_join"], C["roof"], seed=690 + i, vary=0.04, bevel=0.005)
    for side in (-1, 1):
        ob.span(Vector((cx + side * (span + 0.03), DY0 - 0.14, DORMER_EAVES - 0.06)), Vector((cx, DY0 - 0.14, ridge + 0.06)), 0.035,
                0.14, step=0.3, dent=0.002)
    ob.build()


def slope_frame(side, y_from):
    """Ebene unter einer Dachfläche (side -1 vorn, +1 hinten): Ursprung bei x = 0 unter der Dachunterseite über |y| = y_from,
    lokal x = Firstrichtung, y = hangaufwärts, z = senkrecht zur Fläche nach unten in den Raum. Liefert (Matrix, Länge bis zum
    First)."""
    lo = Vector((0, side * y_from, roof_under(y_from)))
    hi = Vector((0, 0.0, roof_under(0.0)))
    u = (hi - lo).normalized()
    n = Vector((1, 0, 0)).cross(u)
    if n.z > 0:
        n = -n
    return Matrix(((1, u.x, n.x, 0), (0, u.y, n.y, lo.y), (0, u.z, n.z, lo.z), (0, 0, 0, 1))), (hi - lo).length


def along_slope(y_from, y):
    """Abstand hangaufwärts von |y| = y_from bis |y| (entlang der Dachfläche)."""
    return (y_from - abs(y)) / math.cos(math.radians(PITCH))


## Sparren: Mitte x; an den Gauben Wechselsparren am Rand des Lochs, in der Mitte des Lochs ein kurzer Sparren unten und oben
def rafter_xs():
    xs = [-(W / 2 - WALL_T - 0.2), W / 2 - WALL_T - 0.2, -0.29, 0.29]
    for cx in DORMER_X:
        xs += [cx - DORMER_HW - 0.035 + 0.06, cx + DORMER_HW + 0.035 - 0.06, cx]
    return sorted(xs)


def interior(M, C):
    """Offener Raum bis unters Dach (Wunsch der Entwicklerin: von innen schön): helle Dachbretter parallel zum First mit feinen
    Schattenfugen, darunter Sparren (an den Gauben Wechselsparren, unten der Wechsel unter der Gaubenwand), Firstpfette unter
    dem First, drei Zangen quer durch den Raum auf Höhe der Traufe."""
    rnd = random.Random(707)
    x0, x1 = -W / 2 + WALL_T + 0.02, W / 2 - WALL_T - 0.02     # Innenflächen der Giebel-Verkleidung
    y_in = D / 2 - WALL_T - 0.02                                 # Innenfläche der Längswand-Verkleidung (|y|)
    boards = Body("Dachbretter", M["ceiling"], C["inside"], seed=700, vary=0.08)
    beams = Body("Balken", M["beam"], C["inside"], seed=701, vary=0.06, bevel=0.006)
    holes = [(cx - DORMER_HW + 0.06, cx + DORMER_HW - 0.06) for cx in DORMER_X]
    hole_y = (DY0 + 0.06, DY1 + 0.1)
    for side in (-1, 1):
        m, length = slope_frame(side, y_in)
        # Bretter (14 cm breit) vom Wandfries bis zum First, 3 mm Fuge; die Bahn am First ist schmaler
        s = 0.0
        while s < length - 0.01:
            bw = min(0.14, length - s)
            boards.box(((x0 + x1) / 2, s + bw / 2, 0.01), (x1 - x0, bw - 0.003, 0.02), step=1.2, dent=0.0008, matrix=m)
            s += 0.14
        # Sparren 7 × 12 cm unter den Brettern, vom Wandfries bis an die Firstpfette
        s_ridge = length - 0.06 / math.cos(math.radians(PITCH))
        for x in rafter_xs():
            spans = [(0.0, s_ridge)]
            if side < 0 and any(a - 0.01 < x < b + 0.01 for a, b in holes):
                # mitten im Loch der Gaube: unten bis an den Wechsel, oben ab der Rückwand der Nische
                spans = [(0.0, along_slope(y_in, DY0 - 0.03)), (along_slope(y_in, NICHE_Y1), s_ridge)]
            for s0, s1 in spans:
                # unten 15 cm in die Wand hinein (liegen auf der Wand, das Ende ist hinter der Verkleidung)
                s0 = -0.15 if s0 == 0.0 else s0
                beams.box((x, (s0 + s1) / 2, 0.02 + 0.06), (0.07, s1 - s0, 0.12), step=0.8, dent=0.0015, matrix=m)
        # an den Rand des Lochs: oben ein Wechsel zwischen den Wechselsparren
        if side < 0:
            for (a, b) in holes:
                s1 = along_slope(y_in, NICHE_Y1)
                beams.box(((a + b) / 2, s1 + 0.04, 0.02 + 0.06), (b - a + 0.05, 0.08, 0.12), step=0.6, dent=0.0015, matrix=m)
    bo = boards.build()
    SB.boolean_cut(bo, [SB.cutter((cx, (hole_y[0] + hole_y[1]) / 2, 3.5), (2 * DORMER_HW - 0.12, hole_y[1] - hole_y[0], 3.0))
                        for cx in DORMER_X])
    # Firstpfette unter dem First (die Sparren stoßen seitlich an), Zangen quer durch den Raum
    top = roof_under(0.0) - 0.02
    beams.box((0.0, 0.0, top - 0.11), (x1 - x0 + 0.01, 0.12, 0.22), step=0.8, dent=0.0015)
    # Zangen: seitlich an den äußeren Wechselsparren, eine in der Mitte
    for x in (DORMER_X[0] - DORMER_HW - 0.025 - 0.05, 0.0, DORMER_X[1] + DORMER_HW + 0.025 + 0.05):
        beams.box((x, 0.0, EAVES - 0.05), (0.1, 2 * y_in + 0.01, 0.14), step=0.8, dent=0.0015)
    beams.build()
    rnd.random()


def colliders(C):
    """Kästen für die Kollision im Spiel: Wände (vorn mit Lücke für die Tür)."""
    side_door = (W / 2 - DOOR_W / 2 - 0.02)
    T_ = WALL_T
    return SC.colliders(C, {
        "Kollision Pfosten links": ((-PORCH_X, porch_front() + 0.06), (0.12, 0.12), PORCH_EAVES),
        "Kollision Pfosten rechts": ((PORCH_X, porch_front() + 0.06), (0.12, 0.12), PORCH_EAVES),
        "Kollision vorn links": ((-W / 2 + side_door / 2, -D / 2 + T_ / 2), (side_door, T_), EAVES),
        "Kollision vorn rechts": ((W / 2 - side_door / 2, -D / 2 + T_ / 2), (side_door, T_), EAVES),
        "Kollision hinten": ((0.0, D / 2 - T_ / 2), (W, T_), EAVES),
        "Kollision links": ((-W / 2 + T_ / 2, 0.0), (T_, D), EAVES),
        "Kollision rechts": ((W / 2 - T_ / 2, 0.0), (T_, D), EAVES),
    })


def door_leaf_model(M):
    """Türblatt als eigene .glb (DOOR_GLB): Rahmentür wie bei alten Cottages – zwei Höhenfriese und vier Querfriese (unten
    breit, Schlossfries in der Mitte, Fries unter dem Fenster, oben), dazwischen senkrechte Bretter mit Fugen (in Nuten der
    Friese) und oben ein Fenster mit Sprossenkreuz; Messingknauf mit Rosette auf beiden Seiten, Schlüsselschild außen,
    Wetterschenkel unten außen, drei Scharnierrollen innen. Koordinaten wie im Spiel unter dem Scharnier der Tür: Blatt von
    x = -0,88 bis 0 (Scharnier bei x = 0), Unterkante z = 0,01, Mitte der Dicke y = 0, außen = Blender +y (Spiel -z)."""
    coll = SB.collection("Türblatt")
    L_, H_, T2 = 0.88, 1.93, 0.025
    z0 = 0.01
    xl, xr = -L_, 0.0
    stile = 0.1
    frame = Body("Tür Rahmen", M["door_paint"], coll, seed=900, vary=0.06, bevel=0.004)
    for xa in (xl, xr - stile):
        frame.box((xa + stile / 2, 0.0, z0 + H_ / 2), (stile, 2 * T2, H_), step=0.5, dent=0.0006)
    rails = [(0.0, 0.2), (0.84, 0.98), (1.26, 1.33), (1.83, 1.93)]
    for a, b in rails:
        frame.box(((xl + xr) / 2, 0.0, z0 + (a + b) / 2), (L_ - 2 * stile + 0.006, 2 * T2, b - a), step=0.5, dent=0.0006)
    frame.build()
    # Bretter in den Feldern (unten und über dem Schlossfries), je 1 cm in den Nuten
    planks = Body("Tür Bretter", M["door_paint"], coll, seed=901, vary=0.07, bevel=0.003)
    inner = L_ - 2 * stile
    for (a, b) in ((0.2, 0.84), (0.98, 1.26)):
        n = 4
        for k in range(n):
            x = xl + stile + (k + 0.5) * inner / n
            planks.box((x, 0.0, z0 + (a + b) / 2), (inner / n - 0.005, 0.024, b - a + 0.02), step=0.5, dent=0.0005)
    planks.build()
    # Fenster: Glas in der Mitte der Dicke, Sprossenkreuz und Glasleisten (Creme) auf beiden Seiten
    wa, wb = 1.33, 1.83
    glass = Body("Tür Glas", M["glass"], coll, seed=902, vary=0.0)
    glass.box(((xl + xr) / 2, 0.0, z0 + (wa + wb) / 2), (inner + 0.01, 0.006, wb - wa + 0.01), step=1.0, dent=0.0)
    glass.build()
    bead = Body("Tür Sprossen", M["h_join"], coll, seed=903, vary=0.04, bevel=0.003)
    cx_, cz_ = (xl + xr) / 2, z0 + (wa + wb) / 2
    for sy in (-1, 1):
        y = sy * 0.012
        bead.box((cx_, y, cz_), (0.024, 0.02, wb - wa + 0.004), step=0.5, dent=0.0004)
        bead.box((cx_, y, cz_), (inner + 0.004, 0.02, 0.024), step=0.5, dent=0.0004)
        for zz in (z0 + wa + 0.008, z0 + wb - 0.008):
            bead.box((cx_, y, zz), (inner + 0.004, 0.02, 0.016), step=0.5, dent=0.0004)
        for xx in (xl + stile + 0.008, xr - stile - 0.008):
            bead.box((xx, y, cz_), (0.016, 0.02, wb - wa - 0.02), step=0.5, dent=0.0004)
    bead.build()
    # Wetterschenkel außen unten (Regen tropft vorn ab)
    wb_ = Body("Tür Wetterschenkel", M["door_paint"], coll, seed=904, vary=0.05, bevel=0.008)
    wb_.box(((xl + xr) / 2, T2 + 0.018, z0 + 0.09), (L_ - 0.03, 0.036, 0.055), step=0.5, dent=0.0006)
    wb_.build()
    # Messing: Knauf mit Rosette auf beiden Seiten (Schlossfries), Schlüsselschild außen
    br = Body("Tür Messing", M["door_brass"], coll, seed=905, vary=0.03)
    kx, kz = xl + 0.06, z0 + 0.91
    for sy in (-1, 1):
        base = Vector((kx, sy * T2, kz))
        # Rosette (flacher Teller) und Knauf (Hals + Kugel) entlang ±y
        d = Vector((0, sy, 0))
        br.tube([base, base + d * 0.008], 0.03, segs=16)
        br.tube([base + d * 0.007, base + d * 0.035], 0.009, segs=10)
        br.blob(tuple(base + d * 0.052), 0.024, subdiv=2, lump=0.0, scale=(1.0, 0.8, 1.0))
    br.box((kx, T2 + 0.002, kz - 0.09), (0.03, 0.006, 0.07), step=0.5, dent=0.0)
    br.build()
    hk = Body("Tür Scharniere", M["iron"], coll, seed=906, vary=0.03)
    for zz in (0.22, 1.0, 1.72):
        hk.tube([(0.004, -T2 - 0.006, z0 + zz - 0.045), (0.004, -T2 - 0.006, z0 + zz + 0.045)], 0.009, segs=10)
        hk.box((-0.02, -T2 - 0.002, z0 + zz), (0.04, 0.004, 0.08), step=0.5, dent=0.0)
    hk.build()
    objs = [o for o in coll.objects if o.type == "MESH"]
    bad = [(o.name, k) for o in objs for k in [SB.non_manifold(o)] if k]
    print("Türblatt – offene Kanten: %s" % (bad if bad else "keine"))
    mapping = SC.write_game_materials()
    tris, n = SC.export_objects(objs, [], DOOR_GLB, extra=[])
    SC.write_import_settings({k: v for k, v in mapping.items() if k in SC.LAST_EXPORT_MATERIALS}, DOOR_GLB)
    print("Türblatt: %s (%d Dreiecke, %d Netze)" % (DOOR_GLB, tris, n))


def build_scene():
    M, C = T.house_scene("Holzhäuschen", inside="Innenraum")
    mats(M)
    random.seed(5)
    walls(M, C)
    trims_and_windows(M, C)
    base_and_floor(M, C)
    porch_roof(M, C)
    roof(M, C)
    interior(M, C)
    door_leaf_model(M)
    cols = colliders(C)
    # Leere Knoten fürs Spiel: Mitte der Türöffnung (unten, außen); der Innenraum (Maße und Öffnungen, room_info)
    SC.game_spot("GameSpot_cottage_door", (0.0, -D / 2, FLOOR), width=DOOR_W, height=DOOR_H, wall=WALL_T, porch=PORCH_DEPTH,
                 porch_x=PORCH_X)
    SC.game_spot("GameSpot_cottage_room", (0.0, 0.0, FLOOR), room=json.dumps(room_info()))
    return M, C, cols


def room_info():
    """Innenraum fürs Spiel (Godot-Koordinaten des Modells: x, z = -Blender y): Innenflächen der Verkleidung (dort liegen die
    Wandfarben), Höhe bis zur Traufe, Fußboden, Öffnungen je Wand (Mitte x/z auf der Außenlinie, Unterkante über dem Boden,
    Breite, Höhe) – daraus baut scripts/world/alley.gd den Raum zum Einrichten (Room.home)."""
    inset = WALL_T + 0.02
    out = []
    for key, (p0, p1) in walls_list().items():
        for x, z0, w, h in openings().get(key, []):
            c = T.wall_matrix(p0, p1) @ Vector((x, 0.0, 0.0))
            out.append([key, round(c.x, 4), round(-c.y, 4), round(z0 - FLOOR, 4), w, h])
    return {"x0": -W / 2 + inset, "x1": W / 2 - inset, "z0": -(D / 2 - inset), "z1": D / 2 - inset, "floor": FLOOR,
            "height": EAVES - FLOOR, "openings": out}


VIEWS = {
    "haeuschen_vorn": ((3.6, -8.5, 2.6), (0.0, 0.0, 1.9), 30, (1200, 900)),
    "haeuschen_schraeg": ((-7.0, -5.5, 4.2), (0.0, 0.0, 1.8), 32, (1200, 900)),
    "haeuschen_hinten": ((5.5, 7.5, 3.5), (0.0, 0.0, 1.8), 32, (1200, 900)),
    "haeuschen_innen": ((0.4, 1.4, 1.5), (-0.2, -1.6, 2.4), 20, (1200, 900)),
}


if __name__ == "__main__":
    T.run(build_scene, BLEND, STAMP, GLB, VIEWS, "tools/blender/build_storybook_cottage.py")
