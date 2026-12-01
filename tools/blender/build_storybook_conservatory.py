"""Glasanbau (Wintergarten) hinter der Bücherei (Etappe 8d, Zettel 03 der Oase – fertiger Zustand; Skizze der Entwicklerin:
„Glasanbau“ direkt hinter dem Laden, Türen in den Garten).

Ein Wintergarten wie aus einem alten Bilderbuch: unten eine niedrige Mauer aus demselben Backstein wie die Bücherei mit einer
Sandstein-Abdeckung, darauf weiß gestrichene Holzpfosten mit viel Glas (oben kleine Oberlichter mit Bögen), ein Glasdach mit
dem First parallel zur Hauswand (so bleibt es unter den Fenstern im Obergeschoss), Giebel aus Glas rechts und links mit
verzierten Ortgangbrettern und gedrechselten Spitzen, auf dem First ein grünes Zierkamm-Gitter. Vorn eine Dachrinne mit
Fallrohren und eine Zierblende mit kleinen Bögen. Innen ein Boden aus Terrakotta-Fliesen auf Höhe des Ladens. Zum Garten eine
Doppeltür mit Oberlicht (Fächer), davor drei Sandsteinstufen hinunter auf den Rasen. In der Rückwand der Bücherei ein breiter
Durchgang; seine Glastüren stehen offen und liegen innen flach an der Wand.

Aufruf (Terminal, im Projektordner):
    godot --headless --path . res://scenes/tools/export_layout.tscn      (Maße: GameConfig.conservatory_size)
    blender -b --factory-startup --python tools/blender/build_storybook_conservatory.py [-- --render [--quick]] [--force]
Ergebnis: assets/models/world/conservatory.glb (Anbau) und assets/models/world/conservatory_door.glb (ein Türflügel, das Spiel
hängt ihn viermal ein), Quelle assets/models/source/conservatory_storybook.blend.
Lage: Ursprung = Rückwand der Bücherei (Außenkante des Mauerwerks, ohne Ziegelhaut) in der Mitte, Höhe = Fußboden des Ladens;
der Garten liegt bei Blender -y (= Godot +z). Das Spiel setzt das Modell unter den Raum des Ladens (scripts/rooms/conservatory.gd)
und baut Kollision, Durchgang in der Ladenwand, Türen und die Fläche zum Einrichten aus den Angaben der Punkte
„GameSpot_conservatory_*“.
"""

import json
import math
import os
import random
import sys

from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import storybook_common as SC  # noqa: E402
import storybook_lib as SB  # noqa: E402
import storybook_town as T  # noqa: E402
from storybook_lib import Body  # noqa: E402

GLB = os.path.join(SC.ROOT, "assets", "models", "world", "conservatory.glb")
DOOR_GLB = os.path.join(SC.ROOT, "assets", "models", "world", "conservatory_door.glb")
BLEND = os.path.join(SC.ROOT, "assets", "models", "source", "conservatory_storybook.blend")
STAMP = BLEND.replace(".blend", ".stamp")
L = json.load(open(os.path.join(SC.ROOT, "assets", "models", "source", "layout.json")))

# Alle Maße wie im Spiel (Godot): x quer, y oben, z vom Haus weg in den Garten; Blender = (x, -z, y)
WIDTH, DEP = L["conservatory"]
HW = WIDTH / 2                  # halbe Breite außen
WALL = 0.2                      # Mauer (Brüstung) unten
SKIN = 0.04                     # Ziegelhaut der Bücherei vor ihrer Rückwand
XC = HW - WALL / 2              # Mitte der Seitenwände
ZC = DEP - WALL / 2             # Mitte der Vorderwand
GROUND = -0.5                   # Rasen (Gehweg-Höhe) unter dem Ladenboden
FOUND = -0.62                   # Unterkante der Mauer (im Boden)
CAP = (0.42, 0.48)              # Sandstein-Abdeckung der Brüstung
RAIL = 0.55                     # Oberkante der unteren Schwelle (dort beginnt das Glas)
TRANSOM = (1.92, 1.98)          # Kämpfer (darüber die Oberlichter)
PLATE = (2.3, 2.4)              # Rähm (Balken oben auf den Wänden)
EAVES = PLATE[1]                # Unterkante der Sparren auf der Wand
RIDGE = 3.4                     # Unterkante der Sparren am First
ZR = (SKIN + ZC) / 2            # First (Mitte zwischen Hauswand und Vorderwand)
RUN = ZC - ZR
RISE = RIDGE - EAVES
PITCH = math.atan2(RISE, RUN)
SLOPE_L = math.hypot(RUN, RISE)
RAFTER = (0.055, 0.08)          # Sparren (Breite, Höhe)
GLASS_T = 0.008
OVER = 0.15                     # Dachüberstand vorn (waagerecht)
EDGE = HW + 0.02                # Glas des Dachs endet seitlich hier
POST = 0.09
DOOR_HW = 0.72                  # halbe lichte Breite der Gartentür (= Durchgang zum Laden)
DOOR_H = 2.1                    # lichte Höhe beider Türen
JAMB = 0.09                     # Türpfosten
HEAD = (DOOR_H, DOOR_H + 0.06)  # Kämpfer über der Gartentür, darüber das Fächer-Oberlicht bis zum Rähm
INNER_HW = DOOR_HW + 0.025      # Öffnung in der Ladenwand (mit Futter)
INNER_H = DOOR_H + 0.025
ARCH = 0.08                     # Zierleiste um den Durchgang
STEPS = 3
STEP_RISE = -GROUND / (STEPS + 1)
STEP_RUN = 0.32
STEP_HW = 0.86
LEAF_W = DOOR_HW - 0.004        # Türflügel (zwei je Tür)
LEAF_H = DOOR_H - 0.008
LEAF_T = 0.045
## Pfosten der Seitenwände (z) und der Vorderwand (x, ohne Türpfosten)
SIDE_POSTS = [SKIN + POST / 2 + 0.002] + [SKIN + (ZC - SKIN) * k / 5 for k in range(1, 5)] + [ZC]
FRONT_POSTS = [XC, XC - (XC - DOOR_HW - JAMB) / 3, XC - 2 * (XC - DOOR_HW - JAMB) / 3]
## Pfeiler rechts: schließt die Lücke zur Außenwand des Hinterzimmers (sie steht etwas weiter rechts und ein Stück weiter vorn)
BR_X0 = L["back_room"][0] - 0.2 - 0.03                    # Ziegelhaut links am Hinterzimmer (x)
BR_PLINTH_X = BR_X0 - 0.03                                 # davor sein Sandsteinsockel (bis BR_PLINTH_Y hoch)
BR_PLINTH_Y = 0.35
BR_Z1 = L["back_room"][1] + L["back_room"][3] + 0.2 + 0.03 - L["library_back_z"]   # Rückseite seiner Ziegelhaut (z ab Rückwand)
BR_PLINTH_Z1 = BR_Z1 + 0.03


def B(x, y, z):
    """Godot-Lage (x, y, z) → Blender."""
    return Vector((x, -z, y))


def gbox(body, xr, yr, zr, step=0.5, dent=0.002, **kw):
    """Kasten aus Godot-Bereichen x, y, z (je (von, bis))."""
    c = B((xr[0] + xr[1]) / 2, (yr[0] + yr[1]) / 2, (zr[0] + zr[1]) / 2)
    body.box(tuple(c), (abs(xr[1] - xr[0]), abs(zr[1] - zr[0]), abs(yr[1] - yr[0])), step=step, dent=dent, **kw)


def side_plane(x):
    """Ebene einer Seitenwand bei x: lokal x = Godot z (in den Garten), lokal y = oben, Dicke nach -x."""
    return Matrix(((0, 0, -1, x), (-1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def front_plane(z):
    """Ebene parallel zur Vorderwand bei Godot z: lokal x = Godot x, lokal y = oben, Dicke nach +z (in den Garten)."""
    return Matrix(((1, 0, 0, 0), (0, 0, -1, -z), (0, 1, 0, 0), (0, 0, 0, 1)))


def slope_frame(side):
    """Dachfläche (side +1 vorn zum Garten, -1 hinten zur Hauswand): Ursprung auf der Unterkante der Sparren über der Wand
    (vorn Mitte der Vorderwand, hinten Hauswand), lokal y hangaufwärts zum First, z senkrecht zur Fläche nach oben/außen, x längs."""
    c, s = math.cos(PITCH), math.sin(PITCH)
    if side > 0:
        return Matrix(((1, 0, 0, 0), (0, c, -s, -ZC), (0, s, c, EAVES), (0, 0, 0, 1)))
    return Matrix(((-1, 0, 0, 0), (0, -c, s, -SKIN), (0, s, c, EAVES), (0, 0, 0, 1)))


def plumb_s(h, n):
    """Lage hangaufwärts (s) eines senkrechten Schnitts h m waagerecht von der Wandlinie, in der Höhe n über der Sparrenunterkante."""
    return (h + n * math.sin(PITCH)) / math.cos(PITCH)


def rafter_bottom(z):
    """Unterkante der Sparren (Godot y) über der Stelle z."""
    return EAVES + (min(z - SKIN, ZC - z)) * math.tan(PITCH)


def glass_top(z):
    """Oberkante des Dachglases (Godot y) über der Stelle z."""
    return rafter_bottom(z) + (RAFTER[1] + GLASS_T) / math.cos(PITCH)


def mats(M):
    mk = SC.make_material
    M["brick"] = mk("Ziegel Braun", (0.6, 0.38, 0.27), grain="brick", rough=0.92, vary=0.07, bump=0.28, color2=(0.57, 0.5, 0.42))
    M["white"] = mk("Wintergarten Weiß", (0.92, 0.91, 0.86), grain="paint", rough=0.7, vary=0.04, bump=0.1)
    M["tile"] = mk("Fliesen Terrakotta", (0.71, 0.39, 0.25), grain="stone", rough=0.85, vary=0.1, bump=0.15)
    M["grout"] = mk("Fliesen Fuge", (0.55, 0.49, 0.42), rough=0.95, vary=0.04)
    M["green"] = mk("Lack Bücherei Grün dunkel", (0.09, 0.18, 0.13), grain="paint", rough=0.7, vary=0.05, bump=0.12)
    # Glas des Wintergartens: etwas sichtbarer als in Fenstern (altes Glas, ein Hauch Grün, spiegelt den Himmel)
    M["glass"] = mk("Glas Wintergarten", (0.84, 0.93, 0.9), grain="smooth", rough=0.03, glass=True, vary=0.0, bump=0.0, alpha=0.13)
    M["brass"] = mk("Messing Türgriff", (0.84, 0.66, 0.34), grain="smooth", rough=0.35, metal=0.6, vary=0.03)


def base(M, C):
    """Brüstung aus Backstein (vorn, rechts, links bis zur Hauswand; unter der Tür nur das Fundament), Sandstein-Abdeckung,
    Schwelle der Gartentür, Pfeiler zur Außenwand des Hinterzimmers, Stufen in den Garten."""
    b = Body("Brüstung Backstein", M["brick"], C["walls"], seed=10, vary=0.03, bevel=0.006)
    for sx in (-1, 1):
        gbox(b, sorted((sx * HW, sx * (DOOR_HW + JAMB))), (FOUND, CAP[0]), (ZC - WALL / 2, ZC + WALL / 2), step=0.6)
        gbox(b, sorted((sx * HW, sx * (HW - WALL))), (FOUND, CAP[0]), (SKIN + 0.002, ZC - WALL / 2), step=0.6)
    gbox(b, (-DOOR_HW - JAMB, DOOR_HW + JAMB), (FOUND, -0.045), (ZC - WALL / 2, ZC + WALL / 2), step=0.6)
    # Pfeiler rechts bis unter das Rähm (zwischen Seitenwand und Hinterzimmer)
    if BR_X0 > HW + 0.02:
        gbox(b, (HW + 0.002, BR_PLINTH_X - 0.002), (FOUND, BR_PLINTH_Y + 0.002), (SKIN + 0.002, BR_PLINTH_Z1 - 0.003), step=0.6)
        gbox(b, (HW + 0.002, BR_X0 - 0.002), (BR_PLINTH_Y, PLATE[0]), (SKIN + 0.002, BR_Z1 - 0.003), step=0.6)
    b.build()
    s = Body("Brüstung Abdeckung", M["stone"], C["walls"], seed=11, vary=0.06, bevel=0.01)
    for sx in (-1, 1):
        gbox(s, sorted((sx * (HW + 0.04), sx * (DOOR_HW + JAMB))), CAP, (ZC - WALL / 2 - 0.03, ZC + WALL / 2 + 0.04), dent=0.003)
        gbox(s, sorted((sx * (HW + 0.04), sx * (HW - WALL - 0.03))), CAP, (SKIN + 0.002, ZC - WALL / 2 - 0.03), dent=0.003)
    # Schwelle (5 mm über dem Fliesenboden)
    gbox(s, (-DOOR_HW - JAMB, DOOR_HW + JAMB), (-0.045, 0.005), (ZC - WALL / 2 + 0.002, ZC + WALL / 2 + 0.03), dent=0.002)
    s.build()
    st = Body("Stufen Sandstein", M["stone"], C["walls"], seed=12, vary=0.08, bevel=0.012)
    for k in range(STEPS):
        z0 = DEP + 0.03 + k * STEP_RUN
        top = -(k + 1) * STEP_RISE
        gbox(st, (-STEP_HW + 0.01 * k, STEP_HW - 0.01 * k), (FOUND, top), (z0 + 0.002, z0 + STEP_RUN), dent=0.004)
    st.build()


def floor(M, C):
    """Fliesenboden aus Terrakotta (30 cm, in Reihen vom Eingang aus, angeschnittene Reihe an der Hauswand) auf einem
    Mörtelbett; Sockelleiste an der Hauswand."""
    rnd = random.Random(20)
    x0, x1 = -(HW - WALL) + 0.002, HW - WALL - 0.002
    z0, z1 = SKIN + 0.004, ZC - WALL / 2 - 0.004
    bed = Body("Boden Mörtelbett", M["grout"], C["inside"], seed=21, vary=0.02)
    gbox(bed, (x0, x1), (-0.07, -0.012), (z0, z1), step=1.0, dent=0.0)
    bed.build()
    t = Body("Boden Fliesen", M["tile"], C["inside"], seed=22, vary=0.12, bevel=0.004)
    size, gap = 0.3, 0.008
    z = z1
    while z > z0 + 0.02:
        za = max(z0, z - size)
        x = -size * 9.5
        while x < x1:
            xa, xb = max(x0, x), min(x1, x + size)
            if xb - xa > 0.02:
                gbox(t, (xa + gap / 2, xb - gap / 2), (-0.013, -0.0005 + rnd.uniform(-0.0012, 0.0)), (za + gap / 2, z - gap / 2),
                     step=1.0, dent=0.0008)
            x += size
        z -= size
    t.build()
    sk = Body("Sockelleiste Hauswand", M["white"], C["inside"], seed=23, vary=0.03, bevel=0.003)
    for sx in (-1, 1):
        gbox(sk, sorted((sx * (HW - WALL), sx * (INNER_HW + ARCH))), (0.0, 0.1), (SKIN + 0.001, SKIN + 0.016))
    sk.build()


def walls(M, C):
    """Weiße Holzwände auf der Brüstung: Schwelle, Pfosten, Kämpfer, Rähm, Glas, Bögen in den Oberlichtern; Gartentür
    (Pfosten, Kämpfer, Fächer-Oberlicht); Zierleiste um den Durchgang in der Hauswand."""
    w = Body("Wände Holz", M["white"], C["windows"], seed=30, vary=0.04, bevel=0.006)
    g = Body("Wände Glas", M["glass"], C["windows"], seed=31, vary=0.0)
    arch = Body("Oberlichter Bögen", M["white"], C["windows"], seed=32, vary=0.03)
    half = POST / 2
    # Vorderwand: Bereiche zwischen den Pfosten (links und rechts der Tür)
    xs = sorted([-p for p in FRONT_POSTS] + FRONT_POSTS)
    for xp in xs:
        gbox(w, (xp - half, xp + half), (CAP[1], PLATE[0]), (ZC - half, ZC + half), step=0.6)
    for sx in (-1, 1):
        jx = sx * (DOOR_HW + JAMB / 2)
        gbox(w, (jx - JAMB / 2, jx + JAMB / 2), (0.005, PLATE[0]), (ZC - half, ZC + half), step=0.6)
    for a, b2 in front_bays():
        gbox(w, (a - 0.004, b2 + 0.004), (CAP[1], RAIL), (ZC - 0.035, ZC + 0.035))
        gbox(w, (a - 0.004, b2 + 0.004), TRANSOM, (ZC - 0.03, ZC + 0.03))
        gbox(g, (a + 0.002, b2 - 0.002), (RAIL - 0.01, PLATE[0] + 0.01), (ZC - GLASS_T / 2, ZC + GLASS_T / 2), step=2.0, dent=0.0)
        oberlicht_bogen(arch, a, b2, lambda u, v: B(u, v, ZC + 0.024))
        oberlicht_bogen(arch, a, b2, lambda u, v: B(u, v, ZC - 0.024))
    # Seitenwände
    for sx in (-1, 1):
        x = sx * XC
        for zp in SIDE_POSTS[:-1]:
            gbox(w, (x - half, x + half), (CAP[1], PLATE[0]), (zp - half, zp + half), step=0.6)
        for a, b2 in zip(SIDE_POSTS, SIDE_POSTS[1:]):
            a2, b3 = a + half, b2 - half
            gbox(w, (x - 0.035, x + 0.035), (CAP[1], RAIL), (a2 - 0.004, b3 + 0.004))
            gbox(w, (x - 0.03, x + 0.03), TRANSOM, (a2 - 0.004, b3 + 0.004))
            gbox(g, (x - GLASS_T / 2, x + GLASS_T / 2), (RAIL - 0.01, PLATE[0] + 0.01), (a2 + 0.002, b3 - 0.002), step=2.0, dent=0.0)
            oberlicht_bogen(arch, a2, b3, lambda u, v, x=x: B(x + 0.024, v, u))
            oberlicht_bogen(arch, a2, b3, lambda u, v, x=x: B(x - 0.024, v, u))
    # Rähm rundherum und Wandbalken an der Hauswand (darauf liegen die Sparren)
    gbox(w, (-HW + 0.05, HW - 0.05), PLATE, (ZC - 0.05, ZC + 0.05), step=0.8)
    for sx in (-1, 1):
        gbox(w, sorted((sx * (XC - 0.05), sx * (XC + 0.05))), PLATE, (SKIN + 0.002, ZC - 0.05), step=0.8)
    gbox(w, (-XC + 0.05, XC - 0.05), PLATE, (SKIN + 0.002, SKIN + 0.08), step=0.8)
    # Gartentür: Kämpfer, Fächer im Oberlicht
    gbox(w, (-DOOR_HW, DOOR_HW), HEAD, (ZC - 0.045, ZC + 0.045))
    gbox(g, (-DOOR_HW + 0.002, DOOR_HW - 0.002), (HEAD[1] - 0.01, PLATE[0] + 0.01), (ZC - GLASS_T / 2, ZC + GLASS_T / 2), step=2.0,
         dent=0.0)
    for side_z in (ZC + 0.02, ZC - 0.02):
        for k in range(1, 6):
            a = math.pi * k / 6
            p0 = B(-math.cos(a) * 0.115, HEAD[1] + math.sin(a) * 0.065, side_z)
            p1 = B(-math.cos(a) * DOOR_HW * 0.98, HEAD[1] + math.sin(a) * (PLATE[0] - HEAD[1]) * 0.98, side_z)
            arch.tube([p0, p1], 0.008, segs=6)
        arch.tube([B(-0.12 * math.cos(math.pi * k / 10), HEAD[1] - 0.004 + 0.074 * math.sin(math.pi * k / 10), side_z)
                   for k in range(11)], 0.01, segs=6)
    # Zierleiste um den Durchgang (innen an der Hauswand)
    for sx in (-1, 1):
        gbox(w, sorted((sx * INNER_HW, sx * (INNER_HW + ARCH))), (0.0, INNER_H + ARCH - 0.003), (SKIN + 0.001, SKIN + 0.021), dent=0.0004)
    gbox(w, (-INNER_HW - ARCH - 0.004, INNER_HW + ARCH + 0.004), (INNER_H, INNER_H + ARCH), (SKIN + 0.004, SKIN + 0.024), dent=0.0004)
    w.build()
    g.build()
    arch.build()


def front_bays():
    """Felder der Vorderwand zwischen den Pfosten (x von, bis), ohne die Tür."""
    out = []
    cols = [DOOR_HW + JAMB] + sorted(FRONT_POSTS[1:]) + [XC]    # erst die Außenkante des Türpfostens, dann Pfostenmitten
    for sx in (-1, 1):
        for i in range(len(cols) - 1):
            a = cols[i] + (0.0 if i == 0 else POST / 2)
            b = cols[i + 1] - POST / 2
            out.append(tuple(sorted((sx * a, sx * b))))
    return out


def oberlicht_bogen(body, a, b, at):
    """Spitzbogen im Oberlicht zwischen a und b (entlang der Wand), at(u, v) = Lage (u entlang, v Höhe)."""
    if b - a < 0.2:
        return
    mid = (a + b) / 2
    pts = []
    for k in range(13):
        t = k / 12
        u = a - 0.002 + (b - a + 0.004) * t
        v = TRANSOM[1] + 0.004 + (PLATE[0] - TRANSOM[1] - 0.04) * math.sin(math.pi * t) ** 0.7
        pts.append(at(u, v))
    body.tube(pts, 0.009, segs=6)
    body.tube([at(mid, TRANSOM[1]), at(mid, PLATE[0])], 0.008, segs=6)


def roof(M, C):
    """Glasdach: Sparren (am First und vorn senkrecht abgeschnitten), Glas darauf, Deckleisten über den Sparren, Firstbrett und
    Firstrolle, Giebel aus Glas mit Sprossen, Ortgangbretter, gedrechselte Spitzen und Zapfen, Stirnbrett mit Zierbögen,
    Dachrinne mit Fallrohren, Zierkamm auf dem First, Blechstreifen an der Hauswand."""
    w = Body("Dach Holz", M["white"], C["roof"], seed=40, vary=0.04, bevel=0.005)
    g = Body("Dach Glas", M["glass"], C["roof"], seed=41, vary=0.0)
    n_r = 10
    us = [-XC + 2 * XC * k / n_r for k in range(n_r + 1)]
    for side in (1, -1):
        fm = slope_frame(side)
        h0 = -OVER if side > 0 else 0.002
        h1 = RUN - 0.026
        rm = fm @ Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
        for u in us:
            outline = [(plumb_s(h0, 0.0), 0.0), (plumb_s(h1, 0.0), 0.0), (plumb_s(h1, RAFTER[1]), RAFTER[1]),
                       (plumb_s(h0, RAFTER[1]), RAFTER[1])]
            uu = u if side > 0 else -u
            w.slab(outline, RAFTER[0], rm @ Matrix.Translation((0, 0, uu - RAFTER[0] / 2)), dent=0.0006)
        n0 = RAFTER[1]
        s0 = plumb_s(h0 + (0.005 if side < 0 else 0.0), n0)
        s1 = plumb_s(RUN - 0.027, n0 + GLASS_T)
        g.slab([(-EDGE, s0), (EDGE, s0), (EDGE, s1), (-EDGE, s1)], GLASS_T, fm @ Matrix.Translation((0, 0, n0)), dent=0.0)
        for u in us:
            uu = u if side > 0 else -u
            w.box((uu, (s0 + s1) / 2, n0 + GLASS_T + 0.009), (0.036, s1 - s0, 0.018), step=0.6, dent=0.0005, matrix=fm)
        # Querleiste am unteren Rand (hält das Glas)
        w.box((0.0, s0 + 0.03, n0 + GLASS_T + 0.008), (2 * EDGE, 0.05, 0.016), step=0.8, dent=0.0005, matrix=fm)
    # Firstbrett und Firstrolle
    top = RIDGE + (RAFTER[1] + GLASS_T) / math.cos(PITCH)
    gbox(w, (-EDGE, EDGE), (RIDGE - 0.06, top + 0.05), (ZR - 0.025, ZR + 0.025), step=0.8, dent=0.0008)
    w.tube([B(-EDGE - 0.01, top + 0.08, ZR), B(EDGE + 0.01, top + 0.08, ZR)], 0.04, segs=12, round_ends=True)
    # Giebel: Glas im Dreieck, Sprossen über den Pfosten, Ortgangbretter außen mit Spitze oben und Zapfen unten
    for sx in (-1, 1):
        x = sx * XC
        pm = side_plane(x + GLASS_T / 2)
        za, zb = SKIN + 0.05, ZC - 0.05
        g.slab([(za, PLATE[1]), (zb, PLATE[1]), (zb, rafter_bottom(zb) + 0.015), (ZR, RIDGE + 0.015), (za, rafter_bottom(za) + 0.015)],
               GLASS_T, pm, dent=0.0)
        bm = side_plane(x + 0.025)
        for zp in SIDE_POSTS[1:-1]:
            a, b2 = zp - 0.025, zp + 0.025
            w.slab([(a, PLATE[1] - 0.005), (b2, PLATE[1] - 0.005), (b2, rafter_bottom(b2) + 0.01), (a, rafter_bottom(a) + 0.01)],
                   0.05, bm, dent=0.0005)
        ra = SKIN + (2.91 - EAVES) / math.tan(PITCH) + 0.004
        rb = ZC - (2.91 - EAVES) / math.tan(PITCH) - 0.004
        w.slab([(ra, 2.86), (rb, 2.86), (rb, 2.91), (ra, 2.91)], 0.04, side_plane(x + 0.02), dent=0.0005)
        # Ortgangbrett (außen vor dem Glas des Dachs), oben 3 cm über dem Glas
        ob = side_plane(sx * (EDGE + 0.004) + (0.03 if sx > 0 else 0.0))

        def top_line(z):
            return rafter_bottom(z) + (RAFTER[1] + GLASS_T) / math.cos(PITCH) + 0.03
        zf = ZC + OVER + 0.02
        zf_y = EAVES - (OVER + 0.02) * math.tan(PITCH) + (RAFTER[1] + GLASS_T) / math.cos(PITCH) + 0.03
        zbk = SKIN + 0.004
        band = 0.17
        w.slab([(zbk, top_line(zbk)), (ZR, top_line(ZR)), (zf, zf_y), (zf, zf_y - band), (ZR, top_line(ZR) - band),
                (zbk, top_line(zbk) - band)], 0.03, ob, dent=0.0005)
        # kleine Bögen unter dem Ortgangbrett (vorn)
        for k in range(1, 9):
            z = ZR + (zf - ZR) * k / 9
            pts = []
            for j in range(9):
                zz = z + 0.05 * math.cos(math.pi * j / 8)
                pts.append((zz, top_line(zz) - band + 0.006 - 0.035 * math.sin(math.pi * j / 8)))
            w.slab(list(reversed(pts)), 0.02, side_plane(sx * (EDGE + 0.009) + (0.02 if sx > 0 else 0.0)), dent=0.0)
        apex = top_line(ZR)
        cx = sx * (EDGE + 0.019)
        w.lathe([(0.0, 0.0), (0.04, 0.0), (0.04, 0.06), (0.028, 0.08), (0.034, 0.12), (0.022, 0.16), (0.05, 0.22), (0.022, 0.29),
                 (0.013, 0.33), (0.0, 0.42)], tuple(B(cx, apex - 0.03, ZR)), segs=14)
        w.lathe([(0.0, -0.18), (0.018, -0.12), (0.032, -0.05), (0.028, 0.0), (0.0, 0.0)], tuple(B(cx, apex - band - 0.005, ZR)), segs=14)
    # Stirnbrett vorn mit Zierbögen (Lebkuchen-Blende)
    fz = ZC + OVER + 0.004
    f_top = EAVES - OVER * math.tan(PITCH) + RAFTER[1] / math.cos(PITCH)
    gbox(w, (-EDGE, EDGE), (f_top - 0.19, f_top), (fz, fz + 0.025), step=0.8, dent=0.0006)
    fp = front_plane(fz + 0.005)
    k = 0
    x = -EDGE + 0.05
    while x + 0.05 <= EDGE + 0.001:
        pts = [(x - 0.05 * math.cos(math.pi * j / 8), f_top - 0.19 + 0.004 - 0.045 * math.sin(math.pi * j / 8)) for j in range(9)]
        w.slab(pts, 0.015, fp, dent=0.0)
        x += 0.1
        k += 1
    w.build()
    g.build()
    # Dachrinne vorn mit Haken, Fallrohre an den Ecken, Blechstreifen an der Hauswand
    z_g = fz + 0.025 + 0.06
    y_g = f_top - 0.05
    gu = Body("Dachrinne", M["zinc"], C["roof"], seed=42, vary=0.03)
    gu.tube([B(-EDGE - 0.03, y_g, z_g), B(EDGE + 0.03, y_g, z_g)], 0.055, segs=12, round_ends=True)
    for xh in (-2.2, -1.1, 0.0, 1.1, 2.2):
        gu.tube([B(xh, y_g + 0.05, fz + 0.026), B(xh, y_g + 0.055, z_g), B(xh, y_g - 0.02, z_g + 0.055)], 0.006, segs=5)
    for sx in (-1, 1):
        px = sx * (XC + 0.01)
        pz = DEP + 0.075
        gu.tube([B(px, y_g - 0.04, z_g), B(px, y_g - 0.22, pz + 0.01), B(px, GROUND + 0.12, pz), B(px, GROUND + 0.02, pz + 0.12)], 0.03,
                segs=10, round_ends=True)
        for yc in (0.1, 1.2, 2.0):
            z_from = DEP + 0.002 if yc < CAP[0] else ZC + POST / 2 + 0.002
            gu.box(tuple(B(px, yc, (z_from + pz) / 2)), (0.02, pz - z_from, 0.03), step=1.0, dent=0.0)
    za = SKIN + 0.055
    # Blechstreifen liegt auf den Deckleisten (nicht Fläche auf Fläche mit dem Glas), oben an der Wand hochgekantet
    lift = (0.018 + 0.003 + 0.003) / math.cos(PITCH)
    gu.box(tuple(B(0.0, glass_top(za) + lift, za)), (2 * EDGE, 0.09 / math.cos(PITCH), 0.006), step=1.0, dent=0.0,
           turn=(-math.degrees(PITCH), 0, 0))
    gbox(gu, (-EDGE, EDGE), (glass_top(SKIN + 0.004) + 0.012, glass_top(SKIN + 0.004) + 0.14), (SKIN + 0.001, SKIN + 0.007), step=1.0,
         dent=0.0)
    gu.build()
    # Zierkamm auf dem First: Leiste, Ringe, Lanzen, an den Enden kleine Kugeln
    cr = Body("Firstkamm", M["green"], C["roof"], seed=43, vary=0.03)
    y0 = top + 0.1
    bar_top = y0 + 0.031
    gbox(cr, (-EDGE + 0.06, EDGE - 0.06), (y0, bar_top), (ZR - 0.008, ZR + 0.008), step=1.0, dent=0.0)
    n = int((2 * EDGE - 0.2) / 0.19)
    for k in range(n + 1):
        x = -EDGE + 0.1 + k * (2 * EDGE - 0.2) / n
        if k < n:
            xm = x + (2 * EDGE - 0.2) / n / 2
            ring = [B(xm + 0.045 * math.sin(math.pi + 2 * math.pi * j / 16),
                      bar_top + 0.041 + 0.045 * math.cos(math.pi + 2 * math.pi * j / 16), ZR) for j in range(17)]
            cr.tube(ring, 0.006, segs=5)
        cr.tube([B(x, y0 + 0.01, ZR), B(x, bar_top + 0.145, ZR)], 0.0065, segs=6)
        cr.blob(tuple(B(x, bar_top + 0.16, ZR)), 0.016, subdiv=1, lump=0.0, scale=(1.0, 1.0, 1.4))
    cr.build()


def door_leaf_model(M):
    """Ein Türflügel als eigene .glb (DOOR_GLB): weißer Rahmen, unten eine Füllung mit erhabenem Feld, darüber Glas mit Sprossen
    (2 × 4 Scheiben), Messing-Drücker auf beiden Seiten, drei Scharnierrollen. Beide Seiten gleich – das Spiel nimmt denselben
    Flügel viermal (zweimal um 180° gedreht). Koordinaten wie unter dem Scharnier im Spiel: Flügel von x = -LEAF_W bis 0
    (Scharnier bei x = 0), Unterkante z = 0,004, Mitte der Dicke y = 0."""
    coll = SB.collection("Türflügel")
    xl, xr = -LEAF_W, 0.0
    z0 = 0.004
    st, top_r, bot_r, mid = 0.07, 0.08, 0.16, (0.52, 0.6)
    fr = Body("Flügel Rahmen", M["white"], coll, seed=900, vary=0.04, bevel=0.004)
    for xa in (xl, xr - st):
        fr.box((xa + st / 2, 0.0, z0 + LEAF_H / 2), (st, LEAF_T, LEAF_H), step=0.6, dent=0.0005)
    for a, b in ((0.0, bot_r), mid, (LEAF_H - top_r, LEAF_H)):
        fr.box(((xl + xr) / 2, 0.0, z0 + (a + b) / 2), (LEAF_W - 2 * st + 0.006, LEAF_T, b - a), step=0.6, dent=0.0005)
    inner = LEAF_W - 2 * st
    # Füllung: dünne Platte in der Nut, darauf beidseitig ein erhabenes Feld
    fr.box(((xl + xr) / 2, 0.0, z0 + (bot_r + mid[0]) / 2), (inner + 0.01, 0.016, mid[0] - bot_r + 0.01), step=0.6, dent=0.0004)
    for sy in (-1, 1):
        fr.box(((xl + xr) / 2, sy * 0.012, z0 + (bot_r + mid[0]) / 2), (inner - 0.08, 0.012, mid[0] - bot_r - 0.08), step=0.6,
               dent=0.0004)
    fr.build()
    ga, gb2 = mid[1], LEAF_H - top_r
    gl = Body("Flügel Glas", M["glass"], coll, seed=901, vary=0.0)
    gl.box(((xl + xr) / 2, 0.0, z0 + (ga + gb2) / 2), (inner + 0.01, 0.004, gb2 - ga + 0.01), step=2.0, dent=0.0)
    gl.build()
    bars = Body("Flügel Sprossen", M["white"], coll, seed=902, vary=0.03, bevel=0.002)
    cx, cz = (xl + xr) / 2, z0 + (ga + gb2) / 2
    for sy in (-1, 1):
        y = sy * 0.0125
        # Sprossen 4 mm in Rahmen und Friese (die Glasleisten nur 2 mm – keine Enden in derselben Ebene)
        bars.box((cx, y, cz), (0.022, 0.016, gb2 - ga + 0.008), step=0.6, dent=0.0003)
        for k in (1, 2, 3):
            bars.box((cx, y, z0 + ga + (gb2 - ga) * k / 4), (inner + 0.008, 0.016, 0.022), step=0.6, dent=0.0003)
        # Glasleisten rundum: je 2 mm in Rahmen und Friese hinein (nie Fläche auf Fläche)
        for zz in (z0 + ga + 0.006, z0 + gb2 - 0.006):
            bars.box((cx, y, zz), (inner + 0.004, 0.016, 0.016), step=0.6, dent=0.0003)
        for xx in (xl + st + 0.006, xr - st - 0.006):
            bars.box((xx, y, cz), (0.016, 0.016, gb2 - ga - 0.02), step=0.6, dent=0.0003)
    bars.build()
    br = Body("Flügel Messing", M["brass"], coll, seed=903, vary=0.03)
    kx, kz = xl + 0.04, z0 + 1.0
    for sy in (-1, 1):
        base_p = Vector((kx, sy * LEAF_T / 2, kz))
        d = Vector((0, sy, 0))
        br.box(tuple(base_p + d * 0.003 + Vector((0, 0, -0.03))), (0.034, 0.006, 0.15), step=1.0, dent=0.0)
        br.tube([base_p + d * 0.005, base_p + d * 0.04], 0.008, segs=8)
        br.tube([base_p + d * 0.04, base_p + d * 0.045 + Vector((0.11, 0, -0.004))], 0.008, segs=8, round_ends=True)
    for zz in (0.25, 1.05, 1.85):
        br.tube([(0.004, 0.0, z0 + zz - 0.045), (0.004, 0.0, z0 + zz + 0.045)], 0.009, segs=10, round_ends=True)
    br.build()
    objs = [o for o in coll.objects if o.type == "MESH"]
    bad = [(o.name, k) for o in objs for k in [SB.non_manifold(o)] if k]
    print("Türflügel – offene Kanten: %s" % (bad if bad else "keine"))
    mapping = SC.write_game_materials()
    tris, n = SC.export_objects(objs, [], DOOR_GLB, extra=[])
    SC.write_import_settings({k: v for k, v in mapping.items() if k in SC.LAST_EXPORT_MATERIALS}, DOOR_GLB)
    print("Türflügel: %s (%d Dreiecke, %d Netze)" % (DOOR_GLB, tris, n))


def room_info():
    """Angaben fürs Spiel (Godot-Koordinaten des Modells): Fläche zum Einrichten, Boden, Mauern, Stufen, Türen, Pfeiler."""
    inset = WALL + 0.03
    return {"x0": -HW + inset + 0.01, "x1": HW - inset - 0.01, "z0": SKIN + 0.08, "z1": ZC - WALL / 2 - 0.03, "floor": 0.0,
            "half_width": HW, "depth": DEP, "wall": WALL, "skin": SKIN, "ground": GROUND, "cap": CAP[1], "eaves": EAVES,
            "ridge": RIDGE, "ridge_z": ZR, "door": [DOOR_HW, DOOR_H, JAMB], "inner": [INNER_HW, INNER_H, ARCH],
            "steps": [STEP_HW, DEP + 0.03, DEP + 0.03 + STEPS * STEP_RUN, STEPS], "leaf": [LEAF_W, LEAF_H, LEAF_T],
            "pier": [HW, BR_X0, SKIN, BR_PLINTH_Z1] if BR_X0 > HW + 0.02 else []}


def build_scene():
    M, C = T.house_scene("Glasanbau", inside="Boden")
    mats(M)
    base(M, C)
    floor(M, C)
    walls(M, C)
    roof(M, C)
    door_leaf_model(M)
    SC.game_spot("GameSpot_conservatory_room", (0.0, 0.0, 0.0), room=json.dumps(room_info()))
    SC.game_spot("GameSpot_conservatory_doors", tuple(B(0.0, 0.0, ZC)), width=2 * DOOR_HW, height=DOOR_H)
    SC.game_spot("GameSpot_conservatory_inner", (0.0, 0.0, 0.0), width=2 * INNER_HW, height=INNER_H)
    return M, C, []


VIEWS = {
    "wintergarten_vorn": ((2.5, -9.5, 1.4), (0.0, -2.0, 1.6), 32, (1200, 900)),
    "wintergarten_schraeg": ((-6.0, -7.5, 3.5), (0.0, -1.8, 1.6), 32, (1200, 900)),
    "wintergarten_innen": ((1.8, -3.0, 1.5), (-1.0, -0.5, 1.6), 24, (1200, 900)),
}


if __name__ == "__main__":
    T.run(build_scene, BLEND, STAMP, GLB, VIEWS, "tools/blender/build_storybook_conservatory.py")
