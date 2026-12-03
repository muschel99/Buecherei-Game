"""Torbogen mit Gartentor in der Gasse neben der Bücherei (Zettel 04b der Oase, Wunsch der Entwicklerin vom 03.12.2026: „ein
schöner gemauerter Torbogen mit einem Gartentor darunter – der Eingang in den Garten“).

Aufbau (Bilderbuch-Stil, wie das Torhaus): zwei Pfeiler und die Mauer darüber aus demselben Backstein wie die Seitenwand des Pubs,
ein Rundbogen aus Sandstein-Keilsteinen mit größerem Schlussstein, Kämpfersteine, Sockelsteine und oben eine Sandstein-Abdeckung;
von der Pub-Wand rankt Efeu über die Abdeckung. Darunter ein zweiflügeliges Tor aus grün gestrichenem Schmiedeeisen (Stäbe, ein
Band mit Ringen, oben ein flacher Bogen, Griff mit Ring), darüber ein festes Oberlicht-Gitter als Sonne im Bogen.

Würde es in echt funktionieren?
- Der linke Pfeiler steht an der Seitenwand des Pubs (1,5 cm in der Wand, der Efeu des Pubs lässt dort Platz:
  build_storybook_pub.py, Loch „Torbogen“). Der rechte Pfeiler steht frei auf eigenem Sockel 13 cm hinter der Ecke der Bücherei –
  an der Ecke stehen Sockelstein, Gesimsband und Schildbalken der Fassade vor; durch den schmalen Spalt passt kein Mensch.
- Die Flügel hängen an Rundstäben mit Kragen auf Kloben, die im Pfeiler stecken, und gehen in den Garten auf (90°): Dort steht nichts
  im Weg, sie stoßen weder an Pfeiler noch an Kämpfer, und die Durchgangsbreite (1,96 m) bleibt frei. Zwischen den Flügeln 1 cm,
  unten 5 cm Luft, über ihnen 6 cm bis zum Querstab des Oberlichts.

Koordinaten (Godot, Ursprung = Mitte der Öffnung auf dem Boden an der Vorderseite der Pfeiler zur Gasse): x quer (links = Pub),
y oben, z in den Garten. Blender = (x, -z, y). Im Spiel setzt Alley das Modell an StreetLayout.alley_gate_origin(); AlleyGate
(scripts/world/alley_gate.gd) baut die Kollision nach den Maßen unten (dort gleich halten) und dreht die Flügel an den Punkten
„GameSpot_gate_hinge_L/R“ (Knoten „GateLeafL …“/„GateLeafR …“).

Aufruf (Terminal, im Projektordner):
    blender -b --factory-startup --python tools/blender/build_storybook_alley_gate.py [-- --render [--quick]] [--force]
Ergebnis: assets/models/world/alley_gate.glb und assets/models/source/alley_gate_storybook.blend.
"""

import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import storybook_common as SC  # noqa: E402
import storybook_greenery as GR  # noqa: E402
import storybook_lib as SB  # noqa: E402
import storybook_town as T  # noqa: E402
from storybook_lib import Body  # noqa: E402

GLB = os.path.join(SC.ROOT, "assets", "models", "world", "alley_gate.glb")
BLEND = os.path.join(SC.ROOT, "assets", "models", "source", "alley_gate_storybook.blend")
STAMP = os.path.join(os.path.dirname(BLEND), "alley_gate_storybook.stamp")

# Maße (Meter) – AlleyGate in Godot benutzt dieselben
A = 0.98                 # halbe lichte Breite
PIER = 0.42              # Breite eines Pfeilers
DEPTH = 0.42             # Tiefe der Mauer (Gasse → Garten)
EMBED = 0.015            # so weit steckt die Mauer links in der Pub-Wand
SPRING = 2.05            # Kämpferlinie (Beginn des Bogens)
RING = 0.26              # Höhe der Keilsteine
JOINT = 0.008            # Fuge zwischen den Steinen
TOP = 3.55               # Oberkante Backstein
COPE = 0.12              # Abdeckung darauf
OVER = 0.035             # Überstand der Abdeckung
HINGE_X = A - 0.025      # Drehachse der Flügel (quer)
HINGE_Z = 0.36           # Ebene der Flügel und des Oberlichts
LEAF_TOP_HINGE, LEAF_TOP_MID = 1.80, 1.95
LEAF_BOTTOM = 0.05
X_LEFT = -(A + PIER) - EMBED
X_RIGHT = A + PIER


def G(x, y, z):
    """Godot (x quer, y oben, z in den Garten) → Blender (x, -z, y)."""
    return Vector((x, -z, y))


def gbox(body, x0, x1, y0, y1, z0, z1, **kw):
    """Kasten nach Godot-Bereichen."""
    return body.box(G((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, z1 - z0, y1 - y0), **kw)


def wall_plane(y=0.0, z=0.0):
    """Ebene parallel zur Mauer (lokal x = quer, y = Höhe, Dicke nach +z = in den Garten) auf Höhe y, Tiefe z."""
    return SC.front_matrix(0.0, y, -z)


def leaf_top(x):
    """Oberkante der Flügel: flacher Bogen von LEAF_TOP_HINGE an den Achsen bis LEAF_TOP_MID in der Mitte."""
    rise = LEAF_TOP_MID - LEAF_TOP_HINGE
    r = (HINGE_X ** 2 + rise ** 2) / (2 * rise)
    return LEAF_TOP_MID - r + math.sqrt(r * r - x * x)


# --- Mauerwerk ---

def masonry(M, C, rnd):
    """Pfeiler und Mauer (Backstein) mit Ausschnitt für Öffnung und Bogen, Keilsteine, Kämpfer, Sockel, Abdeckung."""
    b = Body("Torbogen Mauer", M["pub_side"], C["walls"], seed=401, vary=0.03)
    gbox(b, X_LEFT, X_RIGHT, 0.0, TOP, 0.0, DEPTH, step=0.25, dent=0.005, dent_scale=1.5)
    wall = b.build()
    # Öffnung bis zum Kämpfer, darüber der Kranz der Keilsteine
    ro = A + RING
    outline = [(-A, -0.4), (A, -0.4), (A, SPRING), (ro, SPRING)]
    outline += [(ro * math.cos(math.pi * k / 40), SPRING + ro * math.sin(math.pi * k / 40)) for k in range(1, 40)]
    outline += [(-ro, SPRING), (-A, SPRING)]
    SB.boolean_cut(wall, [SB.slab_cutter(outline, wall_plane(), -1.0, 2.0)])
    SC.add_bevel(wall, 0.01)
    # Mörtel hinter den Fugen der Keilsteine (1 cm hinter den Flächen)
    mo = Body("Torbogen Mörtel", M["curb"], C["walls"], seed=402, vary=0.03)
    ri, rr = A + 0.006, ro - 0.006
    ring = [(rr * math.cos(math.pi * k / 40), rr * math.sin(math.pi * k / 40)) for k in range(41)]
    ring += [(ri * math.cos(math.pi * k / 40), ri * math.sin(math.pi * k / 40)) for k in range(40, -1, -1)]
    mo.slab(ring, DEPTH - 0.02, wall_plane(SPRING, 0.01), dent=0.0)
    mo.build()
    # Keilsteine (echte Keile, parallele Fugen), der mittlere als Schlussstein höher und weiter vorstehend
    st = Body("Torbogen Bogensteine", M["stone"], C["walls"], seed=403, vary=0.08, bevel=0.01)
    n = 11
    for k in range(n):
        key = k == n // 2
        t0, t1 = math.pi * k / n, math.pi * (k + 1) / n
        r_out = ro + (0.08 if key else 0.0)
        proud = 0.025 if key else 0.01

        def edge(t, r, s):
            # Punkt auf der Fuge bei Winkel t, um die halbe Fuge in den Stein hinein (s = +1 Anfang, -1 Ende)
            return (r * math.cos(t) - s * JOINT / 2 * math.sin(t), r * math.sin(t) + s * JOINT / 2 * math.cos(t))
        quad = [edge(t0, A, 1), edge(t0, r_out, 1), edge(t1, r_out, -1), edge(t1, A, -1)]
        st.slab(quad, DEPTH + 2 * proud, wall_plane(SPRING, -proud), dent=0.002)
    # Kämpfer: über die Pfeiler, vorn und hinten 3 cm vorstehend, innen bündig (die Flügel hängen dicht daneben)
    for s in (-1, 1):
        x0, x1 = sorted((s * A, s * (ro + 0.08)))
        gbox(st, x0, x1, SPRING - 0.14, SPRING - 0.001, -0.03, DEPTH + 0.03, step=0.3, dent=0.003)
        # Sockel: unten um die Pfeiler, vorn/hinten (und am freien Ende rechts) 2 cm vor, innen bündig
        if s < 0:
            gbox(st, X_LEFT, -A, 0.0, 0.26, -0.02, DEPTH + 0.02, step=0.3, dent=0.003)
        else:
            gbox(st, A, X_RIGHT + 0.02, 0.0, 0.26, -0.02, DEPTH + 0.02, step=0.3, dent=0.003)
    st.build()
    # Abdeckung: Sandsteinplatten, an allen freien Seiten mit Tropfkante-Überstand
    cp = Body("Torbogen Abdeckung", M["stone"], C["walls"], seed=404, vary=0.06, bevel=0.012)
    x = X_LEFT
    while x < X_RIGHT + OVER - 0.01:
        x1 = min(X_RIGHT + OVER, x + rnd.uniform(0.62, 0.8))
        if X_RIGHT + OVER - x1 < 0.3:
            x1 = X_RIGHT + OVER
        gbox(cp, x + JOINT / 2, x1 - JOINT / 2, TOP, TOP + COPE, -OVER, DEPTH + OVER, step=0.3, dent=0.003,
             turn=(0, 0, rnd.uniform(-0.4, 0.4)))
        x = x1
    cp.build()
    # Mörtelbett unter der Abdeckung (füllt die Fugen zwischen den Platten von unten)
    bed = Body("Torbogen Mörtelbett", M["curb"], C["walls"], seed=405, vary=0.03)
    gbox(bed, X_LEFT, X_RIGHT - 0.01, TOP - 0.01, TOP + COPE - 0.012, 0.01, DEPTH - 0.01, step=0.4, dent=0.0)
    bed.build()


# --- Eisen ---

def iron_mat():
    return SC.make_material("Gartentor Eisen grün", (0.11, 0.2, 0.15), grain="smooth", rough=0.55, metal=0.35, vary=0.04)


def fixed_iron(mat, C):
    """Fest am Mauerwerk: Kloben für die Flügel, Querstab und Oberlicht (Sonne im Bogen)."""
    f = Body("Torbogen Eisen", mat, C["deco"], seed=410, vary=0.03, bevel=0.002)
    for s in (-1, 1):
        for h in (0.35, 1.55):
            # Kloben: Platte im Pfeiler, Dorn nach innen bis an den Kragen des Flügels
            x0, x1 = sorted((s * (A - 0.006), s * (A + 0.015)))
            gbox(f, x0, x1, h - 0.035, h + 0.035, HINGE_Z - 0.03, HINGE_Z + 0.03, step=1, dent=0.0)
            x0, x1 = sorted((s * (HINGE_X + 0.012), s * (A - 0.004)))
            gbox(f, x0, x1, h - 0.012, h + 0.012, HINGE_Z - 0.012, HINGE_Z + 0.012, step=1, dent=0.0)
    # Querstab auf Kämpferhöhe, an beiden Enden 1,5 cm in den Kämpfersteinen
    gbox(f, -A - 0.015, A + 0.015, SPRING - 0.035, SPRING, HINGE_Z - 0.012, HINGE_Z + 0.012, step=1, dent=0.0)
    # Rahmen am Bogen (liegt an den Keilsteinen an), innerer Halbring, Nabe und Strahlen
    r_frame = A - 0.012
    arc = [G(r_frame * math.cos(math.pi * k / 36), SPRING + r_frame * math.sin(math.pi * k / 36), HINGE_Z) for k in range(37)]
    f.tube(arc, 0.012, segs=8)
    inner = [G(0.48 * math.cos(math.pi * k / 24), SPRING + 0.48 * math.sin(math.pi * k / 24), HINGE_Z) for k in range(25)]
    f.tube(inner, 0.009, segs=6)
    hub = [(0.11 * math.cos(math.pi * k / 16), 0.11 * math.sin(math.pi * k / 16)) for k in range(17)]
    f.slab(hub, 0.024, wall_plane(SPRING - 0.004, HINGE_Z - 0.012), dent=0.0)
    for k in range(9):
        t = math.pi * (k + 1) / 10
        a, b = 0.1, r_frame - 0.004
        f.tube([G(a * math.cos(t), SPRING + a * math.sin(t), HINGE_Z), G(b * math.cos(t), SPRING + b * math.sin(t), HINGE_Z)], 0.009,
               segs=6)
    # kleine Ringe zwischen innerem Halbring und Rahmen (jeder zweite Zwischenraum)
    for k in range(0, 10, 2):
        t = math.pi * (k + 0.5) / 10 + math.pi / 20
        rc = (0.48 + r_frame) / 2
        c = Vector((rc * math.cos(t), SPRING + rc * math.sin(t)))
        rr = 0.075
        pts = [G(c.x + rr * math.cos(2 * math.pi * j / 20), c.y + rr * math.sin(2 * math.pi * j / 20), HINGE_Z) for j in range(20)]
        T.loop_tube(f, pts, 0.006, segs=6, axis=(0, 1, 0))
    return f.build()


def leaf(mat, C, s):
    """Ein Flügel (s = -1 links, +1 rechts), geschlossen; Achse bei x = s·HINGE_X, Ebene z = HINGE_Z."""
    name = "GateLeafL" if s < 0 else "GateLeafR"
    b = Body("Gartentor Flügel %s" % ("links" if s < 0 else "rechts"), mat, C["deco"], seed=420 + s, vary=0.03, bevel=0.0015)
    z = HINGE_Z
    xa = s * 0.016                 # Mitte der Schließseite (Stab 22 mm, 5 mm Luft zur Mitte)
    # Rundstab an der Achse mit zwei Kragen (sitzen auf den Kloben), Stab an der Schließseite
    b.tube([G(s * HINGE_X, LEAF_BOTTOM, z), G(s * HINGE_X, LEAF_TOP_HINGE, z)], 0.016, segs=10, round_ends=True)
    for h in (0.35, 1.55):
        b.tube([G(s * HINGE_X, h + 0.008, z), G(s * HINGE_X, h + 0.06, z)], 0.022, segs=10)
    x0, x1 = sorted((s * 0.005, s * 0.027))
    gbox(b, x0, x1, LEAF_BOTTOM, leaf_top(0.016), z - 0.011, z + 0.011, step=1, dent=0.0)
    # Riegel unten, in der Mitte und über dem Ring-Band
    for y0, y1 in ((0.10, 0.14), (0.935, 0.965), (1.175, 1.205)):
        x0, x1 = sorted((xa, s * HINGE_X))
        gbox(b, x0, x1, y0, y1, z - 0.01, z + 0.01, step=1, dent=0.0)
    # oberer Bogen
    xs = [0.016 + (HINGE_X - 0.016) * k / 16 for k in range(17)]
    b.tube([G(s * x, leaf_top(x) - 0.012, z) for x in xs], 0.013, segs=8)
    # Stäbe, auf jedem ein Ring (der Stab läuft mitten hindurch – oben und unten quer verschweißt); Abstand 11,4 cm: eine Katze
    # kommt hindurch, ein Hund nicht
    n = 8
    lo, hi = 0.027, HINGE_X - 0.016
    bars = [lo + (hi - lo) * (k + 0.5) / n for k in range(n)]
    for x in bars:
        b.tube([G(s * x, 0.12, z), G(s * x, leaf_top(x) - 0.012, z)], 0.009, segs=6)
        rr = 0.044
        pts = [G(s * x + rr * math.cos(2 * math.pi * j / 24), 1.07 + rr * math.sin(2 * math.pi * j / 24), z) for j in range(24)]
        T.loop_tube(b, pts, 0.006, segs=6, axis=(0, 1, 0))
    # Griff mit Ring (nur rechts, zur Gasse hin) am mittleren Riegel
    if s > 0:
        gbox(b, 0.06, 0.09, 0.93, 0.97, z - 0.04, z - 0.009, step=1, dent=0.0)
        c = Vector((0.075, 0.902))      # oben im Knauf eingehängt
        pts = [G(c.x + 0.032 * math.cos(2 * math.pi * j / 20), c.y + 0.032 * math.sin(2 * math.pi * j / 20), z - 0.032)
               for j in range(20)]
        T.loop_tube(b, pts, 0.005, segs=6, axis=(0, 1, 0))
    obj = b.build()
    SC.door_leaf(obj, name)
    hinge = SC.game_spot("GameSpot_gate_hinge_%s" % ("L" if s < 0 else "R"), G(s * HINGE_X, 0.0, z), side=s, width=HINGE_X - 0.005,
                         height=LEAF_TOP_MID)
    return obj, hinge


# --- Efeu ---

UP = Vector((0.0, 0.0, 1.0))


def ivy_leaf(p, at, d, n, size):
    """Ein Efeublatt mit Stiel bis in die Kerbe des Herzblatts (leaf_on endet 2 cm davor – frei hängende Blätter berührten so
    nichts)."""
    tip = GR.leaf_on(p, at, d, n, size, shape="heart", mat="ivy", petiole=0.012, width=0.95, segs=11, petiole_segs=3)
    p.body("stem", vary=0.06).tube([tip - d * 0.002, tip + d * (0.24 * size)], 0.0026, segs=4)


def ivy_leaves(p, pts, out, rnd, every=1, wall=None):
    """Efeublätter an den Punkten eines Triebs (genau auf der Röhre, die Stiele setzen in ihrer Mitte an): Oberseite nach oben bzw.
    von der Wand weg (wall = Blender-Richtung von der Wand weg; sonst liegen sie auf der Abdeckung), Spitzen zur Seite und nach außen."""
    for j, q in enumerate(pts[1:], 1):
        if j % every:
            continue
        for _ in range(rnd.choice((1, 2, 2))):
            # jedes Blatt etwas anders geneigt: zwei, die sich überdecken, liegen nie in derselben Ebene (Flimmern)
            if wall is None:
                lat = Vector((rnd.choice((-1, 1)), 0.0, 0.0))
                d = (lat * rnd.uniform(0.5, 0.9) + out * rnd.uniform(0.3, 0.7) + UP * rnd.uniform(0.2, 0.55)).normalized()
                n = (UP + out * rnd.uniform(-0.1, 0.5) + lat * rnd.uniform(-0.45, 0.45)).normalized()
            else:
                lat = Vector((0.0, rnd.choice((-1, 1)), 0.0))
                d = (lat * rnd.uniform(0.5, 0.9) + wall * rnd.uniform(0.3, 0.6) + UP * rnd.uniform(-0.2, 0.3)).normalized()
                n = (wall + UP * rnd.uniform(0.0, 0.5) + lat * rnd.uniform(-0.4, 0.4)).normalized()
            ivy_leaf(p, q, d, n, 0.085 * rnd.uniform(0.8, 1.15))


def ivy(M, C):
    """Efeu vom Pub her: ein Trieb kommt vom Efeu an der Pub-Wand herab, Triebe liegen auf der Abdeckung (zur Gasse zwei, zum Garten
    einer), und an der Kante hängen Ranken über die Mauer."""
    rr = random.Random(4471)
    GR.plant_palette(M)
    p = GR.Plant(M, C["deco"], seed=4471)
    stem = p.body("stem", vary=0.06)
    lie = TOP + COPE + 0.006            # Röhre (6 mm) liegt auf dem Stein
    wall_x = X_LEFT + EMBED + 0.006     # liegt an der Pub-Wand
    # Trieb an der Pub-Wand: von oben (dort wächst der Efeu des Pubs wieder) bis auf die Abdeckung
    climb = [G(wall_x, 4.08 - 0.06 * k, 0.12 + rr.uniform(-0.02, 0.02)) for k in range(7)] + [G(wall_x, lie, 0.1)]
    stem.tube(climb, 0.006, segs=5, round_ends=True)
    ivy_leaves(p, climb[:-1], None, rr, wall=Vector((1.0, 0.0, 0.0)))
    edges = []
    for side, zc, x1 in ((-1, 0.0, 0.62), (-1, 0.09, -0.15), (1, 0.37, -0.2)):
        ph, k = rr.uniform(0, 6.28), rr.uniform(5.0, 8.0)
        xs = [wall_x + 0.045 * i for i in range(int((x1 - wall_x) / 0.045) + 1)]
        pts = [G(x, lie, zc + 0.022 * math.sin(k * x + ph)) for x in xs]
        if side < 0 and zc < 0.05 or side > 0:
            pts[0] = G(wall_x, lie, 0.1 if side < 0 else 0.3)
        stem.tube(pts, 0.006, segs=5, round_ends=True)
        out = Vector((0.0, -side * 1.0, 0.0))
        ivy_leaves(p, pts, out, rr)
        if zc < 0.05 or side > 0:
            edges.append((side, pts))
    # hängende Ranken über die Kante (beginnen auf den Trieben an der Kante)
    for side, pts in edges:
        for i in range(3, len(pts) - 1, rr.choice((4, 5))):
            tendril(p, pts[i], side, rr.uniform(0.22, 0.5), rr)
    p.build()


def tendril(p, start, side, length, rnd):
    """Hängende Efeuranke: beginnt auf einem Trieb oben auf der Abdeckung, geht über die Kante und hängt vor der Mauer herab
    (side = -1 zur Gasse, +1 zum Garten) – immer vor den Flächen, nie im Stein."""
    edge = -OVER if side < 0 else DEPTH + OVER
    top = TOP + COPE
    out = Vector((0.0, -side, 0.0))          # Blender: von der Mauer weg
    x = start.x
    pts = [start.copy(), G(x + rnd.uniform(-0.015, 0.015), top + 0.012, edge + side * 0.018)]
    y = top - 0.03
    while top - y < length:
        x += rnd.uniform(-0.02, 0.02)
        pts.append(G(x, y, edge + side * rnd.uniform(0.024, 0.036)))
        y -= 0.06
    p.body("stem", vary=0.06).tube(pts, 0.004, segs=5, round_ends=True)
    for j, q in enumerate(pts[2:], 2):
        flip = 1 if j % 2 else -1
        d = (Vector((flip, 0.0, 0.0)) * rnd.uniform(0.6, 0.9) + out * rnd.uniform(0.35, 0.6) - UP * rnd.uniform(0.1, 0.35)).normalized()
        ivy_leaf(p, q, d, (out + UP * rnd.uniform(0.1, 0.5) + Vector((flip, 0, 0)) * rnd.uniform(-0.3, 0.3)).normalized(),
                 0.085 * rnd.uniform(0.8, 1.15))


def build_scene():
    M, C = T.house_scene("Torbogen Gasse")
    rnd = random.Random(41)
    masonry(M, C, rnd)
    mat = iron_mat()
    fixed_iron(mat, C)
    for s in (-1, 1):
        leaf(mat, C, s)
    ivy(M, C)
    # Vorschau-Umgebung: Pub-Wand links, Ecke der Bücherei rechts, Boden
    env = C["env"]
    for name, lo, hi in (("Pub", (X_LEFT - 0.6, -2.0, 0.0), (X_LEFT + EMBED, 1.6, 6.0)),
                         ("Bücherei", (A + PIER, -2.0, 0.0), (A + PIER + 2.0, -0.13, 4.0)),
                         ("Boden", (-4.0, -4.0, -0.05), (4.0, 4.0, 0.0))):
        e = Body(name, M["slab"] if name == "Boden" else M["pub_brick"], env, seed=1)
        e.box(G((lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2, (lo[1] + hi[1]) / 2), (hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2]))
        e.build()
    return M, C, []


VIEWS = {
    "gartentor_gasse": ((-0.6, 5.2, 1.5), (0.1, 0.0, 1.8), 32, (1000, 1200)),
    "gartentor_garten": ((1.4, -4.6, 1.6), (-0.1, 0.0, 1.8), 32, (1000, 1200)),
    "gartentor_nah": ((0.9, 1.4, 1.1), (0.35, -0.3, 1.0), 35, (1000, 1000)),
}


if __name__ == "__main__":
    T.run(build_scene, BLEND, STAMP, GLB, VIEWS, "build_storybook_alley_gate.py")
