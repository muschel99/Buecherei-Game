"""Glasanbau (Wintergarten) hinter der Bücherei (Etappe 8d, Zettel 03 der Oase; Umbau nach der Testrunde, Wünsche der
Entwicklerin: ebenerdig mit den Stufen innen, größer und 1 m zur Seite gerückt, die Ecke des Hinterzimmers steht mit darin,
zwei abgeschrägte Ecken zum Garten wie an der Ladentür, Walmdach an der Hauswand, Tür auf der schrägen Ecke zur Gasse,
breiter Bogen als Durchgang, alles weiß).

Ein Wintergarten wie aus einem alten Bilderbuch: unten eine niedrige Mauer aus demselben Backstein wie die Bücherei mit einer
Sandstein-Abdeckung, darauf weiß gestrichene Holzpfosten mit viel Glas (oben kleine Oberlichter mit Bögen), an den Ecken
gedrechselte Säulen. Grundriss: hinten an der Rückwand der Bücherei, rechts um die Ecke des Hinterzimmers (es ragt ein Stück
weiter in den Garten), vorn zwei abgeschrägte Ecken. Dach aus Glas: alle Seiten gleich steil (Walmdach), oben ein kurzer
First zur Hauswand mit Zierkamm und gedrechselter Spitze; rechts liegt es unter dem Zinkdach des Hinterzimmers. Ringsum ein
Stirnbrett mit kleinen Bögen, Dachrinne, zwei Fallrohre. Innen ein Boden aus Terrakotta-Fliesen auf Höhe des Gartens; vom
Durchgang (breiter, flacher Bogen in der Rückwand der Bücherei) führen halbrunde Sandsteinstufen hinunter. Die Doppeltür
mit Fächer-Oberlicht sitzt auf der linken schrägen Ecke (zur Gasse), davor ein flacher Stein im Rasen.
Zum Umfärben im Spiel (Zettel 03b, App „Fassade“, Reiter „Glasanbau“) haben Streben, Schnörkel und Stufen eigene Materialien:
„Wintergarten Weiß“ (Rahmen, Pfosten, Säulen, Sparren, Türflügel), „Wintergarten Zier“ (Zierkamm, Spitze, Knäufe, Zierbögen und
Zapfen am Stirnbrett, Bögen in den Oberlichtern) und „Stufen Wintergarten“.

Aufruf (Terminal, im Projektordner):
    godot --headless --path . res://scenes/tools/export_layout.tscn      (Maße: GameConfig.conservatory_*)
    blender -b --factory-startup --python tools/blender/build_storybook_conservatory.py [-- --render [--quick]] [--force]
Ergebnis: assets/models/world/conservatory.glb (Anbau) und assets/models/world/conservatory_door.glb (ein Türflügel, das Spiel
hängt ihn zweimal ein), Quelle assets/models/source/conservatory_storybook.blend.
Lage: Ursprung = Rückwand der Bücherei (Außenkante des Mauerwerks, ohne Ziegelhaut) bei x = 0 des Ladens, Höhe = Fußboden des
Ladens; der Garten liegt bei Blender -y (= Godot +z). Das Spiel setzt das Modell unter den Raum des Ladens
(scripts/rooms/conservatory.gd) und baut Kollision, Durchgang in der Ladenwand, Türen, Stufen und die Fläche zum Einrichten aus
den Angaben des Punkts „GameSpot_conservatory_room“.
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

# Alle Maße wie im Spiel (Godot): x quer (wie im Laden), y oben, z vom Haus weg in den Garten; Blender = (x, -z, y)
X_L, X_R, DEP, CH, PASS_X, PASS_W = L["conservatory"]
LIB_BACK = L["library_back_z"]
WALL = 0.2                      # Mauer (Brüstung) unten
SKIN = 0.04                     # Ziegelhaut der Bücherei vor ihrer Rückwand
GROUND = -0.5                   # Rasen (Gehweg-Höhe) unter dem Ladenboden
FOUND = -0.62                   # Unterkante der Mauer (im Boden)
FLOOR = -0.45                   # Fliesenboden (knapp über dem Rasen)
CAP = (0.13, 0.19)              # Sandstein-Abdeckung der Brüstung
RAIL = 0.26                     # Oberkante der unteren Schwelle (dort beginnt das Glas)
TRANSOM = (1.6, 1.66)           # Kämpfer (darüber die Oberlichter) = Oberkante der Tür
PLATE = (1.95, 2.05)            # Rähm (Balken oben auf den Wänden)
EAVES = PLATE[1]                # Unterkante der Sparren über der Wandmitte
PITCH = math.radians(15.0)      # alle Dachflächen gleich steil (Walmdach; seit dem größeren Anbau flacher, damit der First unter
                                # dem Gesims der Bücherei und dem Zinkdach des Hinterzimmers bleibt)
TAN, COS, SIN = math.tan(PITCH), math.cos(PITCH), math.sin(PITCH)
RAFTER = (0.055, 0.08)          # Sparren (Breite, Höhe)
GLASS_T = 0.008
OVER = 0.12                     # Dachüberstand (waagerecht ab der Außenkante der Wand)
POST = 0.09
COL_R = 0.065                   # gedrechselte Säulen an den Ecken
MAX_BAY = 0.75
DOOR_HW = 0.65                  # halbe lichte Breite der Gartentür (Doppeltür)
JAMB = 0.09                     # Türpfosten
SILL = FLOOR + 0.01             # Oberkante der Schwelle
LEAF_W = DOOR_HW - 0.004        # Türflügel (zwei)
LEAF_H = TRANSOM[0] - SILL - 0.008
LEAF_T = 0.045
## Die Flügel gehen nach außen auf (seit der Testrunde nach Zettel 04 der Oase): Drehachse an der äußeren Ecke der Türpfosten
## (2 mm vor ihrer Außenseite), der Flügel 2 mm neben der Achse und mit seiner Außenseite 2 mm hinter der der Pfosten
HINGE_W = 0.045 + 0.002
LEAF_GAP = 0.002
LEAF_IN = LEAF_T / 2 + 0.004
PASS_HW = PASS_W / 2            # Durchgang in der Rückwand der Bücherei (lichte halbe Breite)
SPRING = 2.0                    # Kämpferhöhe des Bogens (Ladenboden = 0)
RISE = 0.45                     # Stich des Bogens
ARCHITRAVE = 0.08               # Zierleiste um den Bogen
## Halbrunde Stufen vom Durchgang hinunter: Ellipsen (Halbachse quer, Halbachse in den Raum) der Vorderkanten von oben nach unten
## (Podest auf Ladenhöhe, zwei Stufen) und die Linie, an der die gedachte Schräge über die Kanten den Boden trifft
STEP_Y = [0.0, -0.15, -0.30, FLOOR]
STEP_RX = [PASS_HW + 0.1, PASS_HW + 0.3, PASS_HW + 0.5, PASS_HW + 0.7]
STEP_RZ = [0.35, 0.65, 0.95, 1.25]
## Hinterzimmer (ragt rechts hinten in den Anbau): Ziegelhaut links und hinten, davor der Sandsteinsockel (bis BUMP_PLINTH_Y)
BR = L["back_room"]
BUMP_X = BR[0] - 0.2 - 0.03
BUMP_PX = BUMP_X - 0.03
BUMP_Z = BR[1] + BR[3] + 0.2 + 0.03 - LIB_BACK
BUMP_PZ = BUMP_Z + 0.03
BUMP_PLINTH_Y = 0.35
## Unterkante der Tropfkante seines Zinkdachs (das Glasdach muss darunter bleiben) und Unterkante des Gesimses der Bücherei
BUMP_DRIP = 3.335
LIB_BAND = 3.44
INSIDE = ((X_L + BUMP_X) / 2, DEP / 2 + 0.3)   # ein Punkt sicher im Anbau (für „innen“ bei den Linien)


def B(x, y, z):
    """Godot-Lage (x, y, z) → Blender."""
    return Vector((x, -z, y))


def BV(v):
    """Godot-Richtung (x, y, z) → Blender."""
    return Vector((v[0], -v[2], v[1]))


# --- Geometrie im Grundriss (Godot x, z) ---

def sub(a, b):
    return (a[0] - b[0], a[1] - b[1])


def add(a, b):
    return (a[0] + b[0], a[1] + b[1])


def mul(a, s):
    return (a[0] * s, a[1] * s)


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1]


def norm(a):
    length = math.hypot(*a)
    return (a[0] / length, a[1] / length)


def inward(a, b):
    """Waagerechte Richtung von der Linie a→b in den Anbau hinein."""
    d = norm(sub(b, a))
    n = (-d[1], d[0])
    if dot(n, sub(INSIDE, mul(add(a, b), 0.5))) < 0:
        n = (-n[0], -n[1])
    return n


def intersect(a1, b1, a2, b2):
    d1, d2 = sub(b1, a1), sub(b2, a2)
    den = d1[0] * d2[1] - d1[1] * d2[0]
    t = ((a2[0] - a1[0]) * d2[1] - (a2[1] - a1[1]) * d2[0]) / den
    return add(a1, mul(d1, t))


def offset(pts, d):
    """Linienzug um d nach innen versetzen (negativ = nach außen), Ecken auf Gehrung, Enden senkrecht."""
    lines = []
    for a, b in zip(pts, pts[1:]):
        n = inward(a, b)
        lines.append((add(a, mul(n, d)), add(b, mul(n, d))))
    out = [lines[0][0]]
    for (a1, b1), (a2, b2) in zip(lines, lines[1:]):
        out.append(intersect(a1, b1, a2, b2))
    out.append(lines[-1][1])
    return out


def clip(poly, k0, k):
    """Teil des Vielecks mit k0 + k·p <= 0 (Sutherland-Hodgman)."""
    out = []
    for i in range(len(poly)):
        p, q = poly[i], poly[(i + 1) % len(poly)]
        fp, fq = k0 + dot(k, p), k0 + dot(k, q)
        if fp <= 0:
            out.append(p)
        if (fp < 0) != (fq < 0) and abs(fp - fq) > 1e-12:
            out.append(add(p, mul(sub(q, p), fp / (fp - fq))))
    return out


def area(poly):
    return 0.5 * sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1] for i in range(len(poly)))


def clip_convex(poly, convex):
    """Vieleck poly auf das konvexe Vieleck convex beschneiden."""
    sign = 1.0 if area(convex) > 0 else -1.0
    for i in range(len(convex)):
        a, b = convex[i], convex[(i + 1) % len(convex)]
        d = sub(b, a)
        # innen = links (gegen den Uhrzeigersinn): Kreuzprodukt d × (p - a) >= 0
        k = (sign * d[1], -sign * d[0])
        poly = clip(poly, -dot(k, a), k)
        if not poly:
            return []
    return poly


def dedupe(poly, eps=1e-6):
    out = []
    for p in poly:
        if not out or math.hypot(*sub(p, out[-1])) > eps:
            out.append(p)
    if len(out) > 1 and math.hypot(*sub(out[0], out[-1])) <= eps:
        out.pop()
    return out


# Außenkante der Brüstung (offener Linienzug von der Hauswand links bis an den Sockel des Hinterzimmers), Wandmitte, Innenkante
OUTER = [(X_L, SKIN), (X_L, DEP - CH), (X_L + CH, DEP), (X_R - CH, DEP), (X_R, DEP - CH), (X_R, BUMP_PZ)]
CENTER = offset(OUTER, WALL / 2)
INNER = offset(OUTER, WALL)
EAVE = offset(OUTER, -OVER)
EAVE[0] = (EAVE[0][0], SKIN)
EAVE[-1] = (EAVE[-1][0], BUMP_Z)
## Boden innen (mit der Ecke des Hinterzimmers) und seine beiden konvexen Teile (links vom Hinterzimmer, davor rechts)
FLOOR_POLY = INNER + [(BUMP_PX, BUMP_PZ), (BUMP_PX, SKIN)]
FLOOR_MAIN = [INNER[0], INNER[1], INNER[2], (BUMP_PX, INNER[2][1]), (BUMP_PX, SKIN)]
FLOOR_RIGHT = [(BUMP_PX, BUMP_PZ), (BUMP_PX, INNER[3][1]), INNER[3], INNER[4], INNER[5]]
## Umriss des Glasdachs im Grundriss (Traufe ringsum, hinten Hauswand und Hinterzimmer)
ROOF_OUTLINE = EAVE + [(BUMP_X, BUMP_Z), (BUMP_X, SKIN)]
## Wandabschnitte: 0 links, 1 linke Schräge (Tür), 2 vorn, 3 rechte Schräge, 4 rechts
SEGS = list(zip(CENTER, CENTER[1:]))
DOOR_SEG = 1


def seg_frame(i):
    a, b = SEGS[i]
    u = norm(sub(b, a))
    n = inward(a, b)
    return a, u, (-n[0], -n[1]), math.hypot(*sub(b, a))


def seg_matrix(i, w=0.0):
    """Blender-Matrix eines Wandabschnitts: lokal x entlang, y nach außen, z nach oben (Ursprung am Anfang, w nach außen)."""
    a, u, n, _ = seg_frame(i)
    o = add(a, mul(n, w))
    return Matrix(((u[0], n[0], 0, o[0]), (-u[1], -n[1], 0, -o[1]), (0, 0, 1, 0), (0, 0, 0, 1)))


def seg_point(i, u, y, w=0.0):
    a, ud, n, _ = seg_frame(i)
    p = add(add(a, mul(ud, u)), mul(n, w))
    return B(p[0], y, p[1])


def plane_matrix(i, w):
    """Senkrechte Ebene längs des Abschnitts i, w nach außen versetzt: lokal x entlang, y oben, z (Dicke) nach außen."""
    a, u, n, _ = seg_frame(i)
    o = add(a, mul(n, w))
    return Matrix(((u[0], 0, n[0], o[0]), (-u[1], 0, -n[1], -o[1]), (0, 1, 0, 0), (0, 0, 0, 1)))


def front_plane(z):
    """Ebene parallel zur Hauswand bei Godot z: lokal x = Godot x, lokal y = oben, Dicke nach +z (in den Anbau)."""
    return Matrix(((1, 0, 0, 0), (0, 0, -1, -z), (0, 1, 0, 0), (0, 0, 0, 1)))


def side_plane(x):
    """Ebene einer Seitenwand bei x: lokal x = Godot z, lokal y = oben, Dicke nach -x."""
    return Matrix(((0, 0, -1, x), (-1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def flat(pts):
    """Grundriss-Punkte → Umriss für slab mit waagerechter Matrix (Blender x, y)."""
    return [(p[0], -p[1]) for p in pts]


def vband(body, pts, w_out, w_in, y0, y1, dent=0.002):
    """Senkrecht hochgezogenes Band entlang eines Linienzugs (w_out nach außen, w_in nach innen), von y0 bis y1."""
    poly = offset(pts, -w_out) + list(reversed(offset(pts, w_in)))
    if area(poly) < 0:
        poly = list(reversed(poly))
    body.slab(flat(poly), y1 - y0, Matrix.Translation((0, 0, y0)), dent=dent)


def gbox(body, xr, yr, zr, step=0.5, dent=0.002, **kw):
    """Kasten aus Godot-Bereichen x, y, z (je (von, bis))."""
    c = B((xr[0] + xr[1]) / 2, (yr[0] + yr[1]) / 2, (zr[0] + zr[1]) / 2)
    body.box(tuple(c), (abs(xr[1] - xr[0]), abs(zr[1] - zr[0]), abs(yr[1] - yr[0])), step=step, dent=dent, **kw)


def sbox(body, i, ur, yr, wr, step=0.5, dent=0.002):
    """Kasten im Wandabschnitt i: u entlang, y Höhe, w nach außen (je (von, bis))."""
    body.box(((ur[0] + ur[1]) / 2, (wr[0] + wr[1]) / 2, (yr[0] + yr[1]) / 2), (ur[1] - ur[0], wr[1] - wr[0], yr[1] - yr[0]), step=step,
             dent=dent, matrix=seg_matrix(i))


# --- Pfosten und Felder ---

def door_span():
    """Lage der Türpfosten auf der Schräge (u der Außenkanten links/rechts) und Mitte."""
    length = seg_frame(DOOR_SEG)[3]
    mid = length / 2
    return mid - DOOR_HW - JAMB, mid + DOOR_HW + JAMB, mid


def layout_posts(i):
    """Pfosten (Mitten u) und Glasfelder (u von, bis) eines Wandabschnitts ohne Tür."""
    length = seg_frame(i)[3]
    start = POST + 0.002 if i == 0 else COL_R
    end = length - (POST + 0.002 if i == len(SEGS) - 1 else COL_R)
    posts = []
    if i == 0:
        posts.append(POST / 2 + 0.002)
    n = max(1, math.ceil((end - start - 1e-6) / MAX_BAY))
    bay = (end - start - (n - 1) * POST) / n
    bays = []
    u = start
    for k in range(n):
        bays.append((u, u + bay))
        u += bay
        if k < n - 1:
            posts.append(u + POST / 2)
            u += POST
    if i == len(SEGS) - 1:
        posts.append(length - POST / 2 - 0.002)
    return posts, bays


# --- Dach: Flächen, Bereiche, Grate ---

def gtop(i, p):
    """Oberkante des Dachglases der Fläche i über dem Grundriss-Punkt p (Unterkante der Sparren über der Wandmitte = EAVES)."""
    a, b = SEGS[i]
    return EAVES + TAN * dot(sub(p, a), inward(a, b)) + (RAFTER[1] + GLASS_T) / COS


def roof_height(p):
    return min(gtop(i, p) for i in range(len(SEGS)))


def facet_frame(i):
    """Achsen der Dachfläche i (Godot): U entlang der Traufe, W hangaufwärts, N senkrecht nach oben/außen, O auf der Glas-
    oberkante über dem Anfang der Wandmitte."""
    a, b = SEGS[i]
    u = norm(sub(b, a))
    h = inward(a, b)
    U = (u[0], 0.0, u[1])
    W = (h[0] * COS, SIN, h[1] * COS)
    N = (-h[0] * SIN, COS, -h[1] * SIN)
    O = (a[0], gtop(i, a), a[1])
    return U, W, N, O


def facet_matrix(i, n=0.0):
    U, W, N, O = facet_frame(i)
    o = BV(O) + BV(N) * n
    u, w, nn = BV(U), BV(W), BV(N)
    return Matrix(((u[0], w[0], nn[0], o[0]), (u[1], w[1], nn[1], o[1]), (u[2], w[2], nn[2], o[2]), (0, 0, 0, 1)))


def facet_local(i, p):
    """Grundriss-Punkt p (auf der Glasoberkante) → (u, w) in der Dachfläche i."""
    U, W, N, O = facet_frame(i)
    q = (p[0] - O[0], gtop(i, p) - O[1], p[1] - O[2])
    return (q[0] * U[0] + q[1] * U[1] + q[2] * U[2], q[0] * W[0] + q[1] * W[1] + q[2] * W[2])


def facet_point(i, u, w, n):
    U, W, N, O = facet_frame(i)
    return BV(O) + BV(U) * u + BV(W) * w + BV(N) * n


def regions():
    """Grundriss-Bereich jeder Dachfläche: wo ihre Ebene die niedrigste ist (Walmdach)."""
    out = []
    for i in range(len(SEGS)):
        poly = ROOF_OUTLINE[:]
        for j in range(len(SEGS)):
            if j == i:
                continue
            a_i, b_i = SEGS[i]
            a_j, b_j = SEGS[j]
            ni, nj = inward(a_i, b_i), inward(a_j, b_j)
            # gtop_i - gtop_j <= 0 (beide haben denselben festen Anteil)
            k = (TAN * (ni[0] - nj[0]), TAN * (ni[1] - nj[1]))
            k0 = -TAN * (dot(a_i, ni) - dot(a_j, nj))
            poly = clip(poly, k0, k)
        out.append(dedupe(poly))
    return out


def ridges(regs):
    """Grate und First: Paare (i, j) mit Anfang und Ende (Grundriss), von unten nach oben."""
    out = []
    for i in range(len(SEGS)):
        for j in range(i + 1, len(SEGS)):
            pts = [p for p in regs[i] if abs(gtop(i, p) - gtop(j, p)) < 1e-6]
            pts = [p for p in pts if any(math.hypot(*sub(p, q)) < 1e-5 for q in regs[j])]
            if len(pts) < 2:
                continue
            pts.sort(key=lambda p: gtop(i, p))
            if math.hypot(*sub(pts[0], pts[-1])) > 0.05:
                out.append((i, j, pts[0], pts[-1]))
    return out


def intervals(poly2d, u):
    """Strecken (w von, bis) der Linie u = konstant im Vieleck (lokale u, w)."""
    ws = []
    for k in range(len(poly2d)):
        (u0, w0), (u1, w1) = poly2d[k], poly2d[(k + 1) % len(poly2d)]
        if (u0 - u) * (u1 - u) < 0:
            ws.append(w0 + (w1 - w0) * (u - u0) / (u1 - u0))
    ws.sort()
    return [(ws[k], ws[k + 1]) for k in range(0, len(ws) - 1, 2)]


def mats(M):
    mk = SC.make_material
    M["brick"] = mk("Ziegel Braun", (0.6, 0.38, 0.27), grain="brick", rough=0.92, vary=0.07, bump=0.28, color2=(0.57, 0.5, 0.42))
    # Rahmen, Pfosten, Dach: ein Material (das Spiel färbt es um, App „Fassade“, Reihe „Streben“)
    M["white"] = mk("Wintergarten Weiß", (0.92, 0.91, 0.86), grain="paint", rough=0.7, vary=0.04, bump=0.1)
    # Schnörkel (Zierkamm, Spitze, Knäufe, Zierbögen, Zapfen, Bögen in den Oberlichtern): eigenes Material, sieht zuerst aus wie
    # die Streben – das Spiel färbt es getrennt um (Reihe „Verzierungen“, z. B. weiß mit schwarzen Schnörkeln)
    M["trim"] = mk("Wintergarten Zier", (0.92, 0.91, 0.86), grain="paint", rough=0.7, vary=0.04, bump=0.1)
    M["tile"] = mk("Fliesen Terrakotta", (0.71, 0.39, 0.25), grain="stone", rough=0.85, vary=0.1, bump=0.15)
    M["grout"] = mk("Fliesen Fuge", (0.55, 0.49, 0.42), rough=0.95, vary=0.04)
    # Stufen innen: eigener Name (das Spiel kann sie später anders belegen), aussehen wie Sandstein
    M["steps"] = mk("Stufen Wintergarten", (0.85, 0.77, 0.62), grain="stone", rough=0.9, vary=0.1, bump=0.3)
    # Glas des Wintergartens: etwas sichtbarer als in Fenstern (altes Glas, ein Hauch Grün, spiegelt den Himmel)
    M["glass"] = mk("Glas Wintergarten", (0.84, 0.93, 0.9), grain="smooth", rough=0.03, glass=True, vary=0.0, bump=0.0, alpha=0.13)
    M["brass"] = mk("Messing Türgriff", (0.84, 0.66, 0.34), grain="smooth", rough=0.35, metal=0.6, vary=0.03)


# --- Unten: Brüstung, Schwelle, Stein vor der Tür ---

def base(M, C):
    """Brüstung aus Backstein (bis an die Hauswand und an den Sockel des Hinterzimmers, unter der Tür nur das Fundament),
    Sandstein-Abdeckung, Schwelle der Tür, flacher Stein davor im Rasen."""
    j1, j2, mid = door_span()
    left = CENTER[:2] + [seg_point_plan(DOOR_SEG, j1)]
    right = [seg_point_plan(DOOR_SEG, j2)] + CENTER[2:]
    b = Body("Brüstung Backstein", M["brick"], C["walls"], seed=10, vary=0.03, bevel=0.006)
    for run in (left, right):
        vband(b, run, WALL / 2, WALL / 2, FOUND, CAP[0])
    b.build()
    s = Body("Brüstung Abdeckung", M["stone"], C["walls"], seed=11, vary=0.06, bevel=0.01)
    for run in (left, right):
        vband(s, run, WALL / 2 + 0.03, WALL / 2 + 0.03, CAP[0], CAP[1], dent=0.003)
    # Schwelle der Tür (bis unten ins Fundament, außen 5 cm vor)
    sbox(s, DOOR_SEG, (j1 + 0.002, j2 - 0.002), (FOUND, SILL), (-WALL / 2 + 0.002, WALL / 2 + 0.05), dent=0.002)
    s.build()
    # flacher Stein vor der Tür (halbrund, knapp über dem Rasen)
    st = Body("Stein vor der Tür", M["stone"], C["walls"], seed=12, vary=0.08, bevel=0.012)
    pts = [(mid + (DOOR_HW + 0.22) * math.cos(math.pi * k / 16), WALL / 2 + 0.052 + 0.48 * math.sin(math.pi * k / 16))
           for k in range(17)]
    st.slab(list(reversed(pts)) if area(pts) < 0 else pts, -0.466 - (GROUND - 0.08), seg_matrix(DOOR_SEG) @
            Matrix.Translation((0, 0, GROUND - 0.08)), dent=0.004)
    st.build()


def seg_point_plan(i, u):
    a, ud, _, _ = seg_frame(i)
    return add(a, mul(ud, u))


# --- Boden und Stufen ---

def floor(M, C):
    """Fliesenboden aus Terrakotta (31 cm, Fugen an der Ecke des Hinterzimmers ausgerichtet) auf einem Mörtelbett."""
    rnd = random.Random(20)
    bed = Body("Boden Mörtelbett", M["grout"], C["inside"], seed=21, vary=0.02)
    poly = FLOOR_POLY if area(FLOOR_POLY) > 0 else list(reversed(FLOOR_POLY))
    bed.slab(flat(poly), FLOOR - 0.0125 - (FLOOR - 0.065), Matrix.Translation((0, 0, FLOOR - 0.065)), dent=0.0)
    bed.build()
    t = Body("Boden Fliesen", M["tile"], C["inside"], seed=22, vary=0.12, bevel=0.004)
    size, gap = 0.312, 0.008
    x_min, x_max = INNER[0][0], INNER[4][0]
    i0 = math.floor((x_min - BUMP_PX) / size)
    i1 = math.ceil((x_max - BUMP_PX) / size)
    k0 = math.floor((SKIN - BUMP_PZ) / size)
    k1 = math.ceil((INNER[2][1] - BUMP_PZ) / size)
    for i in range(i0, i1):
        for k in range(k0, k1):
            xa, xb = BUMP_PX + i * size, BUMP_PX + (i + 1) * size
            za, zb = BUMP_PZ + k * size, BUMP_PZ + (k + 1) * size
            if xb <= BUMP_PX + 1e-6:
                region = FLOOR_MAIN
            elif za >= BUMP_PZ - 1e-6:
                region = FLOOR_RIGHT
            else:
                continue
            # (die Fliesen gehen unter den Stufen durch – die Stufen stehen auf dem Fliesenboden; vorher fehlten die Fliesen mit der
            # Mitte unter den Stufen, an der Rundung blieben Löcher im Boden, Testrunde nach Zettel 04 der Oase)
            cell = [(xa + gap / 2, za + gap / 2), (xb - gap / 2, za + gap / 2), (xb - gap / 2, zb - gap / 2), (xa + gap / 2, zb - gap / 2)]
            piece = dedupe(clip_convex(cell, region))
            if len(piece) < 3 or abs(area(piece)) < 0.0004:
                continue
            if area(piece) < 0:
                piece = list(reversed(piece))
            top = FLOOR - 0.0005 + rnd.uniform(-0.0012, 0.0)
            t.slab(flat(piece), top - (FLOOR - 0.013), Matrix.Translation((0, 0, FLOOR - 0.013)), dent=0.0008)
    t.build()


def steps(M, C):
    """Halbrunde Stufen aus Sandstein vom Durchgang hinunter: Podest auf Ladenhöhe, zwei Stufen, dann der Boden."""
    st = Body("Stufen innen", M["steps"], C["inside"], seed=13, vary=0.07, bevel=0.012)
    for k in range(3):
        rx, rz = STEP_RX[k], STEP_RZ[k]
        back = SKIN + 0.002 + 0.004 * k
        pts = [(PASS_X + rx * math.cos(math.pi * j / 28), back + (rz - 0.004 * k) * math.sin(math.pi * j / 28)) for j in range(29)]
        if area(pts) < 0:
            pts = list(reversed(pts))
        bottom = FLOOR - 0.002 - 0.002 * k    # auf dem Fliesenboden (2 mm hinein, keine Fläche in derselben Ebene)
        st.slab(flat(pts), STEP_Y[k] - bottom, Matrix.Translation((0, 0, bottom)), dent=0.003)
    st.build()


# --- Wände ---

def walls(M, C):
    """Weiße Holzwände auf der Brüstung: Schwelle, Pfosten, gedrechselte Ecksäulen, Kämpfer, Rähm, Glas, Bögen in den
    Oberlichtern; Tür auf der linken Schräge (Pfosten, Fächer-Oberlicht); Zierleiste mit Schlussstein um den Bogen in der
    Hauswand; Abschlussleiste am Hinterzimmer."""
    w = Body("Wände Holz", M["white"], C["windows"], seed=30, vary=0.04, bevel=0.006)
    g = Body("Wände Glas", M["glass"], C["windows"], seed=31, vary=0.0)
    arch = Body("Oberlichter Bögen", M["trim"], C["windows"], seed=32, vary=0.03)
    j1, j2, mid = door_span()
    left = CENTER[:2] + [seg_point_plan(DOOR_SEG, j1)]
    right = [seg_point_plan(DOOR_SEG, j2)] + CENTER[2:]
    # untere Schwelle (auf der Abdeckung), Kämpfer und Rähm als durchgehende Bänder
    for run in (left, right):
        vband(w, run, 0.035, 0.035, CAP[1] - 0.004, RAIL)
    vband(w, CENTER, 0.03, 0.03, TRANSOM[0], TRANSOM[1])
    vband(w, CENTER, 0.05, 0.05, PLATE[0], PLATE[1])
    half = POST / 2
    for i in range(len(SEGS)):
        if i == DOOR_SEG:
            continue
        posts, bays = layout_posts(i)
        for u in posts:
            sbox(w, i, (u - half, u + half), (CAP[1], PLATE[0] + 0.004), (-half, half), step=0.6)
        for a, b2 in bays:
            g.box(((a + b2) / 2, 0.0, (RAIL - 0.01 + PLATE[0] + 0.01) / 2), (b2 - a + 0.004, GLASS_T, PLATE[0] - RAIL + 0.02),
                  step=2.0, dent=0.0, matrix=seg_matrix(i))
            for side in (0.024, -0.024):
                oberlicht_bogen(arch, a, b2, lambda u, v, i=i, side=side: seg_point(i, u, v, side))
    # gedrechselte Säulen an den vier Ecken (von der Abdeckung bis unter das Rähm)
    profile = [(0.0, 0.0), (0.082, 0.0), (0.082, 0.05), (0.07, 0.07), (0.072, 0.1), (0.056, 0.13), (0.052, 0.4), (0.049, 0.9),
               (0.05, 1.2), (0.056, 1.25), (0.05, 1.29), (0.058, 1.33), (0.052, 1.37)]
    h = PLATE[0] - CAP[1]
    profile += [(0.05, h - 0.2), (0.062, h - 0.12), (0.07, h - 0.08), (0.082, h - 0.05), (0.082, h + 0.004), (0.0, h + 0.004)]
    for p in CENTER[1:5]:
        w.lathe(profile, tuple(B(p[0], CAP[1], p[1])), segs=16)
    # Tür: Pfosten, Fächer-Oberlicht über dem Kämpfer
    for u0, u1 in ((j1, j1 + JAMB), (j2 - JAMB, j2)):
        sbox(w, DOOR_SEG, (u0, u1), (SILL - 0.004, TRANSOM[0] + 0.004), (-0.045, 0.045), step=0.6)
    g.box((mid, 0.0, (TRANSOM[1] - 0.01 + PLATE[0] + 0.01) / 2), (2 * DOOR_HW + 0.004, GLASS_T, PLATE[0] - TRANSOM[1] + 0.02), step=2.0,
          dent=0.0, matrix=seg_matrix(DOOR_SEG))
    top_h = PLATE[0] - TRANSOM[1]
    for side in (0.02, -0.02):
        for k in range(1, 6):
            a = math.pi * k / 6
            p0 = seg_point(DOOR_SEG, mid - math.cos(a) * 0.115, TRANSOM[1] + math.sin(a) * 0.065, side)
            p1 = seg_point(DOOR_SEG, mid - math.cos(a) * DOOR_HW * 0.98, TRANSOM[1] + math.sin(a) * top_h * 0.96, side)
            arch.tube([p0, p1], 0.0065, segs=6)
        arch.tube([seg_point(DOOR_SEG, mid - 0.12 * math.cos(math.pi * k / 10), TRANSOM[1] - 0.004 + 0.074 * math.sin(math.pi * k / 10),
                             side) for k in range(11)], 0.01, segs=6)
    # Abschlussleiste rechts an der Ziegelhaut des Hinterzimmers (über seinem Sockel bis unter das Rähm)
    xr = CENTER[-1][0]
    gbox(w, (xr - WALL / 2 + 0.004, xr + WALL / 2 - 0.004), (BUMP_PLINTH_Y + 0.002, PLATE[0]), (BUMP_Z + 0.002, BUMP_PZ - 0.003))
    # Zierleiste um den Bogen (innen an der Hauswand) mit Schlussstein
    inner = arch_line(-0.004)
    outer = arch_line(ARCHITRAVE)
    band = outer + list(reversed(inner))
    if area(band) < 0:
        band = list(reversed(band))
    w.slab(band, 0.02, front_plane(SKIN + 0.001), dent=0.0004)
    crown = SPRING + RISE
    w.box((PASS_X, -(SKIN + 0.021), crown + 0.04), (0.13, 0.034, 0.17), step=0.6, dent=0.0006)
    w.build()
    g.build()
    arch.build()


def arch_line(off, n=24):
    """Umriss des Durchgangs (x, y) von links unten über den Bogen nach rechts unten, um off nach außen versetzt."""
    pts = [(PASS_X - PASS_HW - off, 0.0), (PASS_X - PASS_HW - off, SPRING)]
    for k in range(1, n):
        a = math.pi - math.pi * k / n
        nx, ny = math.cos(a) / PASS_HW, math.sin(a) / RISE
        ln = math.hypot(nx, ny)
        pts.append((PASS_X + PASS_HW * math.cos(a) + off * nx / ln, SPRING + RISE * math.sin(a) + off * ny / ln))
    pts += [(PASS_X + PASS_HW + off, SPRING), (PASS_X + PASS_HW + off, 0.0)]
    return pts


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


# --- Dach ---

def roof(M, C):
    """Glasdach: je Fläche Glas auf Sparren (über den Pfosten), Deckleisten, Gratsparren mit Gratkappen, First mit Firstrolle,
    Zierkamm und Spitze, Stirnbrett mit Zierbögen und Zapfen an den Ecken, Dachrinne mit Fallrohren, Blechstreifen an der
    Hauswand und am Hinterzimmer, Wandbalken am Hinterzimmer."""
    w = Body("Dach Holz", M["white"], C["roof"], seed=40, vary=0.04, bevel=0.005)
    g = Body("Dach Glas", M["glass"], C["roof"], seed=41, vary=0.0)
    zier = Body("Dach Zierwerk", M["trim"], C["roof"], seed=43, vary=0.03, bevel=0.003)
    regs = regions()
    lines = ridges(regs)
    for i, reg in enumerate(regs):
        if len(reg) < 3:
            continue
        loc = [facet_local(i, p) for p in reg]
        if area(loc) < 0:
            loc = list(reversed(loc))
        g.slab(loc, GLASS_T, facet_matrix(i, -GLASS_T), dent=0.0)
        # Sparren über den Pfosten und dazwischen, an der Hauswand und am Hinterzimmer
        us = [u for u in rafter_positions(i)]
        for u in us:
            for w0, w1 in intervals(loc, u):
                if w1 - w0 < 0.15:
                    continue
                n_mid = -GLASS_T - RAFTER[1] / 2
                # oben enden sie vor dem Firstbrett bzw. am Gratsparren
                w.span(facet_point(i, u, w0 + 0.004, n_mid), facet_point(i, u, w1 - 0.03, n_mid), RAFTER[0], RAFTER[1], step=0.6,
                       dent=0.0006)
                w.span(facet_point(i, u, w0 + 0.03, 0.009), facet_point(i, u, w1 - 0.01, 0.009), 0.036, 0.018, step=0.8, dent=0.0004)
        # Leiste am unteren Rand der Fläche (hält das Glas), flach auf dem Glas; an den Ecken endet sie vor der Gratkappe
        e0, e1 = facet_local(i, EAVE[i]), facet_local(i, EAVE[i + 1])
        ua = e0[0] + (0.006 if i == 0 else 0.07)
        ub = e1[0] - (0.006 if i == len(SEGS) - 1 else 0.07)
        w.box(((ua + ub) / 2, e0[1] + 0.03, 0.0085), (ub - ua, 0.05, 0.016), step=0.8, dent=0.0004, matrix=facet_matrix(i))
    # Grate und First: Gratsparren unter dem Glas, Kappe darüber
    ridge = None
    for i, j, p0, p1 in lines:
        a = B(p0[0], gtop(i, p0), p0[1])
        b = B(p1[0], gtop(i, p1), p1[1])
        # Gratsparren 2,5 cm unter dem Glas (die Flächen fallen vom Grat zur Seite ab – nichts soll das Glas berühren)
        down = Vector((0, 0, -(GLASS_T / COS + 0.025 + 0.05)))
        if {i, j} == {0, len(SEGS) - 1}:
            ridge = (p0, p1) if p0[1] > p1[1] else (p1, p0)
            continue
        w.span(a + down, b + down, 0.07, 0.1, step=0.6, dent=0.0006)
        top_end = b + (a - b).normalized() * 0.045
        w.span(a + Vector((0, 0, 0.011)), top_end + Vector((0, 0, 0.011)), 0.06, 0.022, step=0.8, dent=0.0004)
    top = None
    if ridge:
        front, back = ridge                     # vorderes Ende (Grate treffen sich) und an der Hauswand
        top = gtop(0, front)
        z_wall = SKIN + 0.004
        gbox(w, (front[0] - 0.025, front[0] + 0.025), (top - (GLASS_T + RAFTER[1]) / COS - 0.08, top + 0.045), (z_wall, front[1] + 0.02),
             step=0.8, dent=0.0008)
        w.tube([B(front[0], top + 0.075, z_wall + 0.002), B(front[0], top + 0.075, front[1] + 0.03)], 0.038, segs=12, round_ends=True)
        crest(zier, front[0], top + 0.11, z_wall + 0.1, front[1] - 0.06)
        # Spitze vorn auf dem First (dort treffen sich die Grate)
        zier.lathe([(0.0, 0.0), (0.058, 0.0), (0.058, 0.07), (0.03, 0.095), (0.038, 0.14), (0.024, 0.18), (0.056, 0.25), (0.024, 0.33),
                 (0.014, 0.38), (0.0, 0.48)], tuple(B(front[0], top - 0.005, front[1] + 0.02)), segs=14)
    # kleine Knäufe, wo sich drei Flächen treffen (außer am First)
    for pt in junctions(lines):
        if ridge and math.hypot(*sub(pt, ridge[0])) < 0.05:
            continue
        y = roof_height(pt)
        zier.lathe([(0.0, 0.0), (0.05, 0.0), (0.052, 0.025), (0.034, 0.05), (0.026, 0.075), (0.032, 0.105), (0.0, 0.17)],
                tuple(B(pt[0], y - 0.005, pt[1])), segs=12)
    fascia(w, zier)
    w.build()
    g.build()
    zier.build()
    gutter(M, C)
    flashing(M, C)
    return top


def rafter_positions(i):
    """u der Sparren einer Fläche: über den Pfosten, dazu weiter entlang (hinter dem Hinterzimmer, an den Wänden)."""
    length = seg_frame(i)[3]
    if i == DOOR_SEG:
        j1, j2, mid = door_span()
        us = [mid]
    else:
        us = layout_posts(i)[0]
    loc = [facet_local(i, p) for p in regions()[i]]
    u_min, u_max = min(p[0] for p in loc), max(p[0] for p in loc)
    us = [u for u in us if u_min + 0.05 < u < u_max - 0.05]
    walls_u = []
    if i in (0, len(SEGS) - 1):
        # Sparren an der Hauswand (z knapp vor SKIN) und – rechts – dicht vor dem Hinterzimmer; dahinter weitere
        a = SEGS[i][0]
        ud = norm(sub(SEGS[i][1], a))
        walls_u.append(dot(sub((a[0], SKIN + RAFTER[0] / 2 + 0.008), a), ud))
        if i == len(SEGS) - 1:
            walls_u.append(dot(sub((a[0], BUMP_Z + RAFTER[0] / 2 + 0.004), a), ud))
            u = length + 0.62
            while u < u_max - 0.25:
                us.append(u)
                u += 0.62
    # Pfosten-Sparren dicht neben einem Wand-Sparren fallen weg
    us = [u for u in us if all(abs(u - wu) > 0.09 for wu in walls_u)]
    return sorted(set(round(u, 4) for u in us + walls_u))


def junctions(lines):
    """Punkte, an denen drei Dachflächen zusammenkommen (oberes Ende von zwei Graten)."""
    tops = [p1 for _, _, _, p1 in lines]
    out = []
    for p in tops:
        if sum(1 for q in tops if math.hypot(*sub(p, q)) < 1e-4) >= 2 and not any(math.hypot(*sub(p, q)) < 1e-4 for q in out):
            out.append(p)
    return out


def crest(body, x, y0, z0, z1):
    """Zierkamm auf dem First (Leiste, Ringe, Lanzen mit Kugeln) von z0 bis z1 bei x."""
    bar_top = y0 + 0.028
    gbox(body, (x - 0.008, x + 0.008), (y0 - 0.03, bar_top), (z0, z1), step=1.0, dent=0.0)
    n = max(2, int((z1 - z0) / 0.18))
    for k in range(n + 1):
        z = z0 + 0.02 + k * (z1 - z0 - 0.04) / n
        if k < n:
            zm = z + (z1 - z0 - 0.04) / n / 2
            ring = [B(x, bar_top + 0.041 + 0.045 * math.cos(math.pi + 2 * math.pi * j / 16), zm + 0.045 * math.sin(math.pi + 2 * math.pi * j / 16))
                    for j in range(17)]
            body.tube(ring, 0.006, segs=5)
        body.tube([B(x, y0, z), B(x, bar_top + 0.145, z)], 0.0065, segs=6)
        body.blob(tuple(B(x, bar_top + 0.16, z)), 0.016, subdiv=1, lump=0.0, scale=(1.0, 1.0, 1.4))


def fascia(w, zier):
    """Stirnbrett unter der Traufe ringsum (auf Gehrung, Körper w), darunter kleine Zierbögen; Zapfen an den vier Ecken (Körper zier)."""
    y_top = EAVES - TAN * (WALL / 2 + OVER) + RAFTER[1] / COS
    y_bot = y_top - 0.19
    vband(w, EAVE, 0.004, 0.021, y_bot, y_top, dent=0.0006)
    for i in range(len(SEGS)):
        a, b = EAVE[i], EAVE[i + 1]
        u = norm(sub(b, a))
        n = inward(a, b)
        length = math.hypot(*sub(b, a))
        o = add(a, mul(n, 0.012))
        m = Matrix(((u[0], 0, -n[0], o[0]), (-u[1], 0, n[1], -o[1]), (0, 1, 0, y_bot), (0, 0, 0, 1)))
        count = max(1, int((length - 0.04) / 0.1))
        step = (length - 0.04) / count
        for k in range(count):
            x = 0.02 + step * (k + 0.5)
            r = step / 2
            pts = [(x - r * math.cos(math.pi * j / 8), 0.004 - 0.045 * math.sin(math.pi * j / 8)) for j in range(9)]
            zier.slab(list(reversed(pts)), 0.015, m, dent=0.0)
    for p in EAVE[1:5]:
        zier.lathe([(0.0, -0.17), (0.016, -0.12), (0.03, -0.06), (0.026, -0.02), (0.034, 0.0), (0.0, 0.0)], tuple(B(p[0], y_bot - 0.004, p[1])),
                segs=12)


def gutter(M, C):
    """Dachrinne vor dem Stirnbrett (ringsum), Haken, Fallrohre an beiden Enden (Hauswand links, Hinterzimmer rechts)."""
    y_top = EAVES - TAN * (WALL / 2 + OVER) + RAFTER[1] / COS
    y_g = y_top - 0.05
    line = offset(EAVE, -0.06)
    line[0] = (line[0][0], SKIN + 0.06)
    line[-1] = (line[-1][0], BUMP_Z + 0.06)
    gu = Body("Dachrinne", M["zinc"], C["roof"], seed=42, vary=0.03)
    gu.tube([B(p[0], y_g, p[1]) for p in line], 0.055, segs=12, round_ends=True)
    for i in range(len(SEGS)):
        a, b = EAVE[i], EAVE[i + 1]
        length = math.hypot(*sub(b, a))
        n = inward(a, b)
        for k in range(1, max(2, int(length / 1.0)) + 1):
            p = add(a, mul(sub(b, a), k / (max(2, int(length / 1.0)) + 1)))
            q = add(p, mul(n, -0.06))
            gu.tube([B(p[0] + n[0] * 0.003, y_g + 0.05, p[1] + n[1] * 0.003), B(q[0], y_g + 0.055, q[1]),
                     B(q[0] - n[0] * 0.055, y_g - 0.02, q[1] - n[1] * 0.055)], 0.006, segs=5)
    # Fallrohre: links an der Rückwand der Bücherei, rechts an der Rückwand des Hinterzimmers
    for (px, pz), wall_z in ((line[0], SKIN), (line[-1], BUMP_Z)):
        pipe_z = wall_z + 0.08
        gu.tube([B(px, y_g - 0.04, pz), B(px, y_g - 0.2, pipe_z), B(px, GROUND + 0.12, pipe_z), B(px - (0.12 if px < 0 else -0.12),
                 GROUND + 0.02, pipe_z)], 0.03, segs=10, round_ends=True)
        for yc in (0.0, 0.9, 1.6):
            gbox(gu, (px - 0.015, px + 0.015), (yc - 0.01, yc + 0.01), (wall_z + 0.002, pipe_z), step=1.0, dent=0.0)
    gu.build()


def flashing(M, C):
    """Blechstreifen, wo das Glasdach an die Hauswand und an das Hinterzimmer stößt (hochgekantet), und ein Wandbalken innen am
    Hinterzimmer unter den Enden der Sparren."""
    fl = Body("Blech Anschluss", M["zinc"], C["roof"], seed=44, vary=0.03)

    def strip(points, matrix):
        pts = [(u, y + 0.006) for u, y in points] + [(u, y + 0.12) for u, y in reversed(points)]
        if area(pts) < 0:
            pts = list(reversed(pts))
        fl.slab(pts, 0.005, matrix, dent=0.0)
    # Hauswand: von der Traufe links bis an das Hinterzimmer (Knick am First)
    xs = [EAVE[0][0] + 0.03] + [x for x in (ridge_x(),) if EAVE[0][0] < x < BUMP_X] + [BUMP_X - 0.002]
    strip([(x, roof_height((x, SKIN))) for x in xs], front_plane(SKIN + 0.001))
    # linke Seite des Hinterzimmers (waagerecht) und seine Rückseite (fällt zur Traufe)
    zs = [SKIN + 0.004, BUMP_Z - 0.002]
    strip([(z, roof_height((BUMP_X, z))) for z in zs], side_plane(BUMP_X - 0.001))
    xs = [BUMP_X + 0.004, EAVE[-1][0] - 0.004]
    strip([(x, roof_height((x, BUMP_Z))) for x in xs], front_plane(BUMP_Z + 0.001))
    fl.build()
    wb = Body("Wandbalken Hinterzimmer", M["white"], C["roof"], seed=45, vary=0.03, bevel=0.004)
    y = roof_height((BUMP_X, SKIN)) - (GLASS_T + RAFTER[1]) / COS
    gbox(wb, (BUMP_X - 0.05, BUMP_X - 0.002), (y - 0.1, y), (SKIN + 0.004, BUMP_Z + 0.04), step=0.8)
    wb.build()


def ridge_x():
    """Lage des Firsts (x): wo sich die linke und die rechte Dachfläche an der Hauswand treffen."""
    a0, b0 = SEGS[0]
    a4, b4 = SEGS[-1]
    return (a0[0] + a4[0]) / 2


# --- Türflügel (eigene Datei) ---

def door_leaf_model(M):
    """Ein Türflügel als eigene .glb (DOOR_GLB): weißer Rahmen, unten eine Füllung mit erhabenem Feld, darüber Glas mit Sprossen
    (2 × 4 Scheiben), Messing-Drücker auf beiden Seiten, drei Scharnierrollen. Beide Seiten gleich – das Spiel nimmt denselben
    Flügel zweimal (einmal gespiegelt). Koordinaten des Flügels: von x = -LEAF_W bis 0, Unterkante z = 0,004, Mitte der Dicke
    y = 0, Außenseite (Garten) -y; die Scharnierrollen sitzen an der Drehachse (x = LEAF_GAP, y = -LEAF_IN), wo das Spiel den
    Flügel aufhängt."""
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
    for zz in (0.25, 1.0, 1.75):
        br.tube([(LEAF_GAP, -LEAF_IN, z0 + zz - 0.045), (LEAF_GAP, -LEAF_IN, z0 + zz + 0.045)], 0.009, segs=10, round_ends=True)
    br.build()
    objs = [o for o in coll.objects if o.type == "MESH"]
    bad = [(o.name, k) for o in objs for k in [SB.non_manifold(o)] if k]
    print("Türflügel – offene Kanten: %s" % (bad if bad else "keine"))
    mapping = SC.write_game_materials()
    tris, n = SC.export_objects(objs, [], DOOR_GLB, extra=[])
    SC.write_import_settings({k: v for k, v in mapping.items() if k in SC.LAST_EXPORT_MATERIALS}, DOOR_GLB)
    print("Türflügel: %s (%d Dreiecke, %d Netze)" % (DOOR_GLB, tris, n))


# --- Angaben fürs Spiel ---

def hang_boxes():
    """Wände zum Aufhängen im Anbau (x0, z0, x1, z1, y0, y1): Hauswand links und rechts vom Bogen, Ziegelhaut des Hinterzimmers
    links und hinten – jeweils bis knapp unter das Dach."""
    out = []
    x_in = INNER[0][0]
    for xa, xb in ((x_in + 0.02, PASS_X - PASS_HW - ARCHITRAVE - 0.02), (PASS_X + PASS_HW + ARCHITRAVE + 0.02, BUMP_X - 0.02)):
        if xb - xa > 0.25:
            y1 = min(roof_height((xa, SKIN)), roof_height((xb, SKIN))) - 0.15
            out.append([xa, SKIN - 0.03, xb, SKIN, FLOOR, y1])
    out.append([BUMP_X, SKIN + 0.02, BUMP_X + 0.03, BUMP_Z - 0.02, BUMP_PLINTH_Y, roof_height((BUMP_X, SKIN)) - 0.15])
    x_r = INNER[-1][0]
    out.append([BUMP_X + 0.02, BUMP_Z - 0.03, x_r - 0.02, BUMP_Z, BUMP_PLINTH_Y, PLATE[0] - 0.05])
    return out


def room_info(top):
    """Angaben fürs Spiel (Godot-Koordinaten des Modells, Ursprung auf der Rückwand bei x = 0)."""
    def pts(seq):
        return [[round(p[0], 5), round(p[1], 5)] for p in seq]
    build = offset(OUTER, WALL + 0.04)
    build[0] = (build[0][0], SKIN + 0.12)
    build_poly = build + [(BUMP_PX - 0.04, build[-1][1] + 0.04), (BUMP_PX - 0.04, SKIN + 0.12)]
    build_poly[-3] = (build_poly[-3][0], BUMP_PZ + 0.04)
    front = build[2][1]
    rects = [[build[0][0], SKIN + 0.12, BUMP_PX - 0.04, front], [BUMP_PX - 0.04, BUMP_PZ + 0.04, build[-1][0], front]]
    j1, j2, mid = door_span()
    a, u, n, _ = seg_frame(DOOR_SEG)
    door_c = add(a, mul(u, mid))
    door_yaw = math.degrees(math.atan2(n[0], n[1]))
    return {
        "outline": pts(OUTER + [(BUMP_PX, BUMP_PZ), (BUMP_PX, SKIN)]),
        "inner": pts(FLOOR_POLY), "floor_parts": [pts(FLOOR_MAIN), pts(FLOOR_RIGHT)],
        "build": pts(build_poly), "rects": [[round(v, 5) for v in r] for r in rects],
        "center": pts(CENTER), "door_segment": DOOR_SEG,
        "wall": WALL, "skin": SKIN, "floor": FLOOR, "ground": GROUND, "found": FOUND, "eaves": EAVES, "top": round(top or 3.3, 4),
        "door": {"center": [round(door_c[0], 5), round(door_c[1], 5)], "yaw": round(door_yaw, 4), "half": DOOR_HW, "jamb": JAMB,
                 "from": round(j1, 5), "to": round(j2, 5), "sill": SILL, "head": TRANSOM[0], "leaf": [LEAF_W, LEAF_H, LEAF_T],
                 # Drehachse vor der Wandmitte, Abstand des Flügels von ihr (quer, nach innen) – die Flügel gehen nach außen auf
                 "hinge": [HINGE_W, LEAF_GAP, round(LEAF_IN, 4)]},
        "passage": [PASS_X, PASS_HW, SPRING, RISE, ARCHITRAVE],
        "stairs": {"x": PASS_X, "z": SKIN, "rx": STEP_RX, "rz": STEP_RZ, "y": STEP_Y},
        "bump": [BUMP_X, BUMP_Z, BUMP_PX, BUMP_PZ],
        "hang": [[round(v, 4) for v in h] for h in hang_boxes()],
    }


def check_roof():
    """Bleibt das Glasdach unter dem Gesims der Bücherei und unter dem Zinkdach des Hinterzimmers?"""
    worst_wall = max(roof_height((x / 50.0, SKIN)) for x in range(int(EAVE[0][0] * 50), int(BUMP_X * 50)))
    worst_bump = max(roof_height((BUMP_X - 0.12, z / 50.0)) for z in range(2, int(BUMP_Z * 50) + 6))
    print("Glasdach: an der Hauswand höchstens %.2f m (Gesims %.2f), am Hinterzimmer %.2f m (Zinkkante %.2f)" % (
        worst_wall, LIB_BAND, worst_bump, BUMP_DRIP))
    if worst_wall + 0.12 > LIB_BAND or worst_bump + 0.04 > BUMP_DRIP:
        print("WARNUNG: Glasdach stößt an")


def build_scene():
    M, C = T.house_scene("Glasanbau", inside="Boden")
    mats(M)
    check_roof()
    base(M, C)
    floor(M, C)
    steps(M, C)
    walls(M, C)
    top = roof(M, C)
    door_leaf_model(M)
    SC.game_spot("GameSpot_conservatory_room", (0.0, 0.0, 0.0), room=json.dumps(room_info(top)))
    return M, C, []


VIEWS = {
    "wintergarten_vorn": ((1.3, -11.0, 1.5), (1.3, -2.0, 1.4), 32, (1200, 900)),
    "wintergarten_schraeg": ((-5.5, -9.5, 3.8), (1.0, -2.0, 1.3), 32, (1200, 900)),
    "wintergarten_innen": ((3.6, -3.4, 0.9), (0.5, -0.3, 0.6), 24, (1200, 900)),
}


if __name__ == "__main__":
    T.run(build_scene, BLEND, STAMP, GLB, VIEWS, "tools/blender/build_storybook_conservatory.py")
