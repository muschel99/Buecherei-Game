"""Ferne hinter dem kleinen Park am Torhaus (Testrunde „Story“, Wunsch der Entwicklerin: „Park hinterm Tor ⇒ dahinter ist leer –
Bäume, Häuser oder eine entfernte Berglandschaft“).

Hinter der hinteren Parkmauer beginnt jetzt Land: erst Wiese mit Bäumen, dann Felder auf sanften Hügeln mit Hecken, ein kleines
Dorf mit Kirchturm, ein Waldrücken und drei blaue Bergketten. Alles ist nur Kulisse (man sieht es durch den Torbogen über die
Mauer hinweg, hin kommt man nicht): wenige große, weiche Formen wie in einem Bilderbuch, keine Kollision. Die Berge stehen viel
näher, als sie aussehen (gut 100 m) – den Rest macht der Dunst des Spiels (GameConfig.haze_density), der mit Wetter und
Tageszeit mitgeht. Die Laubbäume haben Blatt-Materialien: im Herbst färben sie sich wie alle anderen. Nachts brennt in einigen
Fenstern des Dorfs Licht (Material mit glow, window_glow im Bilderbuch-Shader).

Aufruf (Terminal, im Projektordner):
    blender -b --factory-startup --python tools/blender/build_storybook_landscape.py [-- --force] [--render=<bild.png>]

Ergebnis (Koordinaten wie unter "Outside" im Spiel, y = 0 = Gehweg; Lage aus layout.json „street_parks“):
    assets/models/world/gate_landscape.glb      Modell (steht in scenes/world/gate_park.tscn neben dem Park)
    assets/models/source/gate_landscape_storybook.blend
"""

import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_storybook_alleys as A  # noqa: E402
import build_storybook_park as PK  # noqa: E402
import storybook_common as SC  # noqa: E402
import storybook_lib as SB  # noqa: E402
from storybook_lib import Body  # noqa: E402

BLEND = os.path.join(SC.ROOT, "assets", "models", "source", "gate_landscape_storybook.blend")
STAMP = os.path.join(os.path.dirname(BLEND), "gate_landscape_storybook.stamp")

# Land: so breit (u, m nach links und rechts der Parkmitte), von gleich hinter der Mauer bis unter den Waldrücken (v)
HALF_WIDTH = 78.0
NEAR, FAR = 0.45, 104.0
FIELD = 15.0              # Größe eines Felds
VILLAGE = 0.68            # so viel kleiner als echte Häuser (wirkt weiter weg)
MEADOW = (0.43, 0.54, 0.27)
# Farben der Felder: Wiesen, Weide, reifes Korn, Stoppelfeld, Acker, Kohl
FIELD_COLORS = (MEADOW, (0.39, 0.52, 0.25), (0.49, 0.58, 0.29), (0.76, 0.66, 0.35), (0.68, 0.60, 0.37), (0.48, 0.40, 0.28),
                (0.37, 0.53, 0.33), (0.54, 0.58, 0.27))
SNOW = (0.87, 0.90, 0.95)
# Bergketten: Abstand, Tiefe, Höhe der Gipfel, Grundfarbe, Schneegrenze
RANGES = (("Waldrücken", 88.0, 22.0, 15.0, (0.22, 0.35, 0.24), None),
          ("Berge vorn", 102.0, 26.0, 25.0, (0.24, 0.36, 0.36), None),
          ("Berge Mitte", 120.0, 30.0, 39.0, (0.29, 0.40, 0.50), None),
          ("Berge hinten", 142.0, 34.0, 58.0, (0.40, 0.49, 0.63), 37.0))


def lin(c):
    """sRGB-Farbe → linear (so rechnet der Shader; Eckenfarben sind Faktoren im Linearen)."""
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def unlin(c):
    return tuple(x * 12.92 if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055 for x in c)


def base_of(colors, head=1.0):
    """Grundfarbe eines Materials, dessen Ecken verschiedene Farben haben: je Kanal die hellste (mal head). Eckenfarben über 1
    schneidet Godot ab, darum wird immer nur abgedunkelt."""
    return unlin([min(1.0, max(lin(c)[k] for c in colors) * head) for k in range(3)])


def factor(color, base, shade=1.0):
    return tuple(min(1.0, a * shade / b) for a, b in zip(lin(color), lin(base)))


class Land:
    """Achsen des Parks: u entlang der hinteren Mauer (nach rechts, vom Tor aus gesehen), v von der Stadt weg."""

    def __init__(self):
        front, back_l, back_r, gate, street = PK.park_shape()
        self.o = PK.bv((back_l + back_r) / 2)
        self.du = (PK.bv(back_r) - PK.bv(back_l)).normalized()
        self.dv = Vector((-self.du.y, self.du.x))
        if self.dv.dot(PK.bv(gate) - self.o) > 0:
            self.dv = -self.dv

    def p(self, u, v, z=0.0):
        q = self.o + self.du * u + self.dv * v
        return Vector((q.x, q.y, z))

    def height(self, u, v):
        """Höhe des Lands: hinter der Mauer flach, eine Senke, dann Hügel, hinten ansteigend zum Waldrücken."""
        near = smoothstep(4.0, 26.0, v)
        z = -0.25 - 1.5 * math.exp(-((v - 20.0) / 12.0) ** 2)
        z += 9.5 * smoothstep(26.0, 92.0, v)
        for (hu, hv, hh, r) in ((-22.0, 56.0, 4.6, 19.0), (15.0, 66.0, 4.2, 18.0), (44.0, 48.0, 5.0, 22.0), (-54.0, 64.0, 5.5, 24.0),
                                (2.0, 70.0, 3.4, 15.0)):
            z += hh * math.exp(-(((u - hu) / r) ** 2 + ((v - hv) / (r * 0.8)) ** 2))
        z += near * 0.5 * noise.noise(Vector((u * 0.06, v * 0.06, 3.1)))
        return z


def smoothstep(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3.0 - 2.0 * t)


# --- Felder ---

class Fields:
    """Felder wie ein Flickenteppich: zufällig verschobene Mittelpunkte, jedes mit eigenem Farbton; die nächste Grenze sagt,
    wo Hecken stehen."""

    def __init__(self, rnd):
        self.c = []
        n_u, n_v = int(2 * HALF_WIDTH / FIELD) + 2, int(FAR / FIELD) + 2
        for i in range(-1, n_u + 1):
            for j in range(-1, n_v + 1):
                u = -HALF_WIDTH + (i + 0.5 + rnd.uniform(-0.33, 0.33)) * FIELD
                v = (j + 0.5 + rnd.uniform(-0.33, 0.33)) * FIELD
                # gleich hinter der Mauer nur Wiese
                color = MEADOW if v < 24.0 else FIELD_COLORS[rnd.randrange(len(FIELD_COLORS))]
                tint = factor(color, base_of(FIELD_COLORS))
                self.c.append((u, v, tint))

    def near(self, u, v):
        d = sorted(((u - a) ** 2 + (v - b) ** 2, k) for k, (a, b, _t) in enumerate(self.c))[:2]
        a, b = self.c[d[0][1]], self.c[d[1][1]]
        gap = (math.sqrt(d[1][0]) - math.sqrt(d[0][0])) / 2.0
        return a[2], gap


def meadow(M, C, land, fields):
    """Das Land als ein geschlossener Körper (Oberseite als feines Gitter, unten eine Platte)."""
    b = Body("Felder und Wiesen", M["fields"], C["deco"], seed=11, vary=0.0)
    nu, nv = 92, 68
    top, low = [], []
    grass = factor(MEADOW, base_of(FIELD_COLORS))
    for j in range(nv + 1):
        v = NEAR + (FAR - NEAR) * (j / nv) ** 1.15
        for i in range(nu + 1):
            u = -HALF_WIDTH + 2 * HALF_WIDTH * i / nu
            z = land.height(u, v)
            tint, gap = fields.near(u, v)
            vert = b.bm.verts.new(land.p(u, v, z))
            # am Feldrand ein Streifen Gras
            k = smoothstep(0.2, 1.3, gap)
            vert[b.tint] = (*[g + (t - g) * k for g, t in zip(grass, tint)], 1.0)
            top.append(vert)
            if j in (0, nv) or i in (0, nu):
                lv = b.bm.verts.new(land.p(u, v, -4.5))
                lv[b.tint] = (*grass, 1.0)
                low.append(lv)
            else:
                low.append(None)
    w = nu + 1
    faces = []
    for j in range(nv):
        for i in range(nu):
            faces.append(b.bm.faces.new((top[j * w + i], top[j * w + i + 1], top[(j + 1) * w + i + 1], top[(j + 1) * w + i])))
    ring = [j for j in range(w)] + [j * w + nu for j in range(1, nv + 1)] + [nv * w + i for i in range(nu - 1, -1, -1)] \
        + [j * w for j in range(nv - 1, 0, -1)]
    for a, c in zip(ring, ring[1:] + ring[:1]):
        faces.append(b.bm.faces.new((top[a], low[a], low[c], top[c])))
    faces.append(b.bm.faces.new([low[a] for a in ring]))
    import bmesh
    bmesh.ops.recalc_face_normals(b.bm, faces=faces)
    for f in faces:
        f.smooth = True
    b.build(smooth_angle=60)


# --- Bäume und Hecken ---

def round_tree(crowns, trunks, pos, h, rnd, tint=None):
    """Laubbaum für die Ferne: Stamm, zwei bis drei ineinander gewachsene Kugeln."""
    r = h * 0.33
    trunks.tube([pos - Vector((0, 0, 0.4)), pos + Vector((0, 0, h * 0.5))], h * 0.035, segs=5)
    t = tint or (rnd.uniform(0.7, 1.0),) * 3
    for k in range(rnd.choice((2, 3))):
        a = rnd.uniform(0, 2 * math.pi)
        off = Vector((math.cos(a), math.sin(a), 0.0)) * r * (0.0 if k == 0 else 0.55)
        s = 1.0 if k == 0 else rnd.uniform(0.62, 0.8)
        crowns.blob(pos + off + Vector((0, 0, h * (0.66 if k == 0 else rnd.uniform(0.5, 0.78)))), r * s, subdiv=2, lump=0.32,
                    scale=(1.0, 1.0, 0.92), tint=t)


def spruce(b, pos, h, rnd, segs=6):
    """Fichte für die Ferne: zwei Kegel übereinander, unten im Boden."""
    r = h * rnd.uniform(0.2, 0.26)
    v = rnd.uniform(0.68, 0.95)
    tint = (v, v * rnd.uniform(0.95, 1.05), v)
    b.lathe([(0.0, -0.4), (r * 0.5, -0.4), (r, h * 0.16), (r * 0.42, h * 0.58), (0.0, h * 0.62)], pos, segs=segs, dent=0.0, tint=tint,
            spin=rnd.uniform(0, 6))
    b.lathe([(0.0, h * 0.4), (r * 0.72, h * 0.44), (r * 0.3, h * 0.8), (0.0, h)], pos, segs=segs, dent=0.0, tint=tint,
            spin=rnd.uniform(0, 6))


def greens(M, C, land, fields, rnd, houses):
    crowns = [Body("Laubkronen Ferne %d" % k, M[m], C["deco"], seed=20 + k, vary=0.12) for k, m in enumerate(("tree_a", "tree_b", "tree_c"))]
    trunks = Body("Stämme Ferne", M["bark"], C["deco"], seed=24, vary=0.08)
    hedge = Body("Hecken Ferne", M["tree_a"], C["deco"], seed=25, vary=0.14)
    firs = Body("Fichten Ferne", M["fir"], C["deco"], seed=26, vary=0.1)

    def free(u, v, r):
        return all((u - hu) ** 2 + (v - hv) ** 2 > (r + hr) ** 2 for hu, hv, hr in houses)

    # Hecken auf den Feldgrenzen: dicht an dicht kleine Büsche, dazwischen ab und zu ein Baum
    tries = 0
    count = {"hedge": 0, "tree": 0, "fir": 0}
    while tries < 9000:
        tries += 1
        v = rnd.uniform(24.0, 94.0)
        u = rnd.uniform(-HALF_WIDTH + 4, HALF_WIDTH - 4)
        # am Rand des Bildes genügt weniger
        if abs(u) > 45 and rnd.random() < 0.5:
            continue
        _t, gap = fields.near(u, v)
        if gap > 0.5 or not free(u, v, 1.2):
            continue
        z = land.height(u, v)
        if rnd.random() < 0.10 and count["tree"] < 46:
            round_tree(crowns[rnd.randrange(3)], trunks, land.p(u, v, z), rnd.uniform(3.6, 5.8), rnd)
            count["tree"] += 1
        elif count["hedge"] < 260:
            r = rnd.uniform(0.55, 0.95)
            hedge.blob(land.p(u, v, z + r * 0.3), r, subdiv=1, lump=0.3, scale=(1.15, 1.15, 0.85))
            count["hedge"] += 1
    # Baumgruppen: unten in der Senke (über die Mauer schauen die Kronen), am Dorf und vor dem Waldrücken
    for (cu, cv, n, rad) in ((-20.0, 18.0, 6, 5.0), (19.0, 20.0, 7, 5.5), (-31.0, 34.0, 6, 5.0), (30.0, 38.0, 6, 5.5), (-5.0, 78.0, 6, 5.0),
                            (-44.0, 46.0, 6, 6.0), (49.0, 60.0, 6, 7.0)):
        for _k in range(n):
            a, q = rnd.uniform(0, 2 * math.pi), rad * math.sqrt(rnd.random())
            u, v = cu + math.cos(a) * q, cv + math.sin(a) * q
            if not free(u, v, 2.2):
                continue
            round_tree(crowns[rnd.randrange(3)], trunks, land.p(u, v, land.height(u, v)), rnd.uniform(4.6, 7.6), rnd)
            count["tree"] += 1
    # Fichten am Fuß des Waldrückens, unten locker, oben dicht
    for _k in range(900):
        v = rnd.uniform(78.0, 101.0)
        u = rnd.uniform(-HALF_WIDTH + 3, HALF_WIDTH - 3)
        if rnd.random() > smoothstep(76.0, 98.0, v) ** 1.5 * 0.5 or not free(u, v, 2.0):
            continue
        spruce(firs, land.p(u, v, land.height(u, v)), rnd.uniform(4.0, 6.5), rnd)
        count["fir"] += 1
    for b in crowns + [trunks, hedge, firs]:
        b.build(smooth_angle=180 if b is not firs else 60)
    print("Bäume und Hecken:", count)


# --- Dorf ---

def cottage(B, land, u, v, turn, w, d, h, rnd, roof="roof", wall="wall_a", chimney=True):
    """Häuschen: Wände (tief in den Hang hinein), Satteldach mit Überstand, Schornstein, Fenster und Tür (Fenster als dünne
    Platten vor der Wand). Maße wie echte Häuser, VILLAGE verkleinert sie."""
    base = land.p(u, v, land.height(u, v) - 0.6 * VILLAGE)
    m = Matrix.Translation(base) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Scale(VILLAGE, 4)
    B[wall].box((0, 0, (h + 0.6 - 3.4) / 2), (w, d, h + 0.6 + 3.4), step=9.0, dent=0.0, matrix=m)
    rise = d * 0.52
    top = h + 0.6
    # Giebel als Dreieck (Prisma) aus demselben Putz, darüber die beiden Dachflächen als dicke Platten
    gable = [(-d / 2, 0.0), (d / 2, 0.0), (0.0, rise)]
    B[wall].slab(gable, w, m @ Matrix(((0, 0, 1, -w / 2), (1, 0, 0, 0), (0, 1, 0, top - 0.01), (0, 0, 0, 1))), dent=0.0)
    over, thick = 0.35, 0.22
    for s in (1, -1):
        prof = [(s * (d / 2 + over), -over * 2 * rise / d), (0.0, rise), (0.0, rise + thick * 1.25),
                (s * (d / 2 + over), -over * 2 * rise / d + thick)]
        if s < 0:
            prof.reverse()
        B[roof].slab(prof, w + 2 * over * 0.8, m @ Matrix(((0, 0, 1, -w / 2 - over * 0.8), (1, 0, 0, 0), (0, 1, 0, top), (0, 0, 0, 1))),
                     dent=0.0)
    if chimney:
        cx = rnd.choice((-1, 1)) * w * 0.28
        B["brick"].box((cx, 0.15 * d, top + rise * 0.95), (0.5, 0.5, rise * 0.9 + 0.7), step=2.0, dent=0.0, matrix=m)
    # Fenster auf allen Seiten (man sieht immer nur zwei davon)
    for side in range(4):
        along, off = (w, d) if side % 2 == 0 else (d, w)
        rot = Matrix.Rotation(side * math.pi / 2, 4, "Z")
        n = max(1, int(along / 1.7))
        rows = [1.45 + 0.6] if h < 4.2 else [1.45 + 0.6, 3.85 + 0.6]
        for z in rows:
            for k in range(n):
                x = (k - (n - 1) / 2) * along / n
                if side == 0 and z < 3 and k == n // 2:
                    B["door"].box((x, -off / 2, 1.0 + 0.5), (0.9, 0.12, 2.0), step=3.0, dent=0.0, matrix=m @ rot)
                    continue
                B["window"].box((x, -off / 2, z), (0.75, 0.1, 1.0), step=3.0, dent=0.0, matrix=m @ rot)


def village(M, C, land, rnd):
    """Sieben Häuser und eine kleine Kirche mit spitzem Turm auf der Flanke des Hügels. Liefert die belegten Plätze."""
    names = {"wall_a": M["wall_a"], "wall_b": M["wall_b"], "roof": M["clay"], "roof_b": M["roof"], "brick": M["brick"],
             "window": M["window"], "door": M["door"], "trim": M["stone"], "gold": M["gold"]}
    B = {k: Body("Dorf " + k, mat, C["deco"], seed=40 + i, vary=0.06) for i, (k, mat) in enumerate(names.items())}
    spots = []
    for (u, v, turn, w, d, h, wall, roof) in (
            (-2.0, 58.0, 0.25, 6.4, 5.0, 3.1, "wall_a", "roof"), (4.2, 60.5, -0.3, 5.4, 4.8, 4.9, "wall_b", "roof"),
            (10.5, 58.5, 0.12, 6.0, 5.0, 3.2, "wall_a", "roof_b"), (-7.5, 63.0, -0.15, 5.6, 5.0, 4.9, "wall_a", "roof"),
            (-1.0, 66.5, 1.35, 6.0, 4.8, 3.2, "wall_b", "roof_b"), (15.5, 64.0, 0.5, 5.4, 4.6, 3.0, "wall_b", "roof"),
            (-13.5, 60.0, 0.9, 5.2, 4.6, 3.0, "wall_b", "roof"), (8.5, 72.5, 0.35, 5.4, 4.6, 3.2, "wall_b", "roof"),
            (28.0, 64.0, -0.5, 7.0, 5.4, 3.2, "wall_a", "roof"), (-30.0, 68.0, 0.4, 6.6, 5.2, 3.1, "wall_a", "roof_b")):
        cottage(B, land, u, v, turn, w, d, h, rnd, roof=roof, wall=wall)
        spots.append((u, v, max(w, d) * 0.6 * VILLAGE))
    # Kirche: Schiff mit steilem Dach, Turm mit Spitzhelm und Kugel
    cu, cv, turn = 5.0, 67.5, 0.35
    cottage(B, land, cu, cv, turn, 9.0, 5.4, 4.0, rnd, roof="roof_b", wall="wall_a", chimney=False)
    spots.append((cu, cv, 5.5 * VILLAGE))
    base = land.p(cu, cv, land.height(cu, cv) - 0.6 * VILLAGE)
    m = Matrix.Translation(base) @ Matrix.Rotation(turn, 4, "Z") @ Matrix.Scale(VILLAGE, 4) @ Matrix.Translation((-5.4, 0.0, 0.0))
    B["wall_a"].box((0, 0, 3.2), (3.2, 3.2, 13.2), step=9.0, dent=0.0, matrix=m)
    B["trim"].box((0, 0, 9.85), (3.6, 3.6, 0.35), step=4.0, dent=0.0, matrix=m)
    for side in range(4):
        rot = Matrix.Rotation(side * math.pi / 2, 4, "Z")
        B["window"].box((0, -1.6, 8.2), (0.9, 0.1, 1.5), step=3.0, dent=0.0, matrix=m @ rot)
    c = m @ Vector((0, 0, 0))
    # Helm mit vier Seiten, unten etwas ausgestellt
    helm = [(0.0, 9.95), (2.45, 9.95), (1.55, 11.3), (0.12, 16.6), (0.0, 16.7)]
    B["roof_b"].lathe([(r * VILLAGE, z * VILLAGE) for r, z in helm], (c.x, c.y, c.z), segs=4, dent=0.0, spin=turn + math.pi / 4)
    B["gold"].blob(c + Vector((0, 0, 16.85 * VILLAGE)), 0.24 * VILLAGE, subdiv=2, lump=0.0)
    spots.append((cu - 5.4 * VILLAGE * math.cos(turn), cv, 3.0 * VILLAGE))
    for b in B.values():
        b.build(smooth_angle=30)
    return spots


# --- Berge ---

def range_base(index):
    name, v0, depth, peak, color, snow = RANGES[index]
    return base_of([color] + ([SNOW] if snow is not None else []), 1.3)


def mountain(M, C, land, index):
    """Eine Bergkette als geschlossener Körper: Kamm aus großen und kleinen Wellen, die Hänge mit Rippen und Rinnen; oben (nur
    hinten) liegt Schnee."""
    name, v0, depth, peak, color, snow = RANGES[index]
    base = range_base(index)
    half = HALF_WIDTH + 14.0 + v0 * 0.45
    b = Body(name, M["range_%d" % index], C["deco"], seed=70 + index, vary=0.0)
    nu, nt = (150, 120, 110, 110)[index], (7, 9, 10, 11)[index]
    seed = 17.3 * (index + 1)
    size = (26.0, 34.0, 42.0, 50.0)[index]

    def ridged(x, y):
        """Grat: 1 auf der Kante, zu beiden Seiten abfallend (0 … 1)."""
        return 1.0 - min(1.0, abs(noise.noise(Vector((x, y, 0.7)))) * 2.2)

    def crest(u):
        fine = noise.noise(Vector((u / (size * 0.13), seed + 9.0, 0.0)))
        if index == 0:
            # bewaldeter Rücken: runde Wellen
            big = noise.noise(Vector((u / size, seed, 0.0))) * 0.5 + 0.5
            h = 0.50 + 0.42 * big + 0.14 * noise.noise(Vector((u / (size * 0.38), seed + 5.0, 0.0))) + 0.08 * fine
        else:
            h = 0.40 + 0.46 * ridged(u / size, seed) + 0.20 * ridged(u / (size * 0.42), seed + 5.0) + 0.05 * fine
        # zur Mitte (Blick durchs Tor) etwas höher, außen sinkt die Kette ab
        h *= 0.82 + 0.28 * math.exp(-((u - (8.0, -26.0, 18.0, -8.0)[index]) / 46.0) ** 2)
        return peak * h

    grid, low = [], []
    for j in range(nt + 1):
        t = j / nt
        for i in range(nu + 1):
            u = -half + 2 * half * i / nu
            hc = crest(u)
            # Rippen laufen vom Grat schräg hinunter
            rib = ridged((u + t * size * 0.16) / (size * 0.26), seed + 20.0) * 2.0 - 1.0
            z = -5.0 + (hc + 5.0) * (t ** (1.25 if index else 0.8)) * (1.0 + 0.16 * rib * math.sin(math.pi * t))
            v = v0 + depth * t + rib * 3.0 * math.sin(math.pi * t)
            vert = b.bm.verts.new(land.p(u, v, z))
            shade = 1.0 + 0.10 * noise.noise(Vector((u / 9.0, z / 6.0, seed + 31.0)))
            if index == 0:
                # Wald: kleine Flecken heller und dunkler
                shade *= 1.0 + 0.22 * noise.noise(Vector((u / 2.6, z / 1.9, seed)))
            tint = factor(color, base, shade)
            if snow is not None:
                k = smoothstep(snow - 3.0, snow + 3.0, z + 5.0 * noise.noise(Vector((u / 5.0, z / 7.0, seed + 40.0))))
                tint = tuple(s + (w - s) * k for s, w in zip(tint, factor(SNOW, base)))
            vert[b.tint] = (*tint, 1.0)
            grid.append(vert)
    w = nu + 1
    back = []
    for i in range(nu + 1):
        u = -half + 2 * half * i / nu
        vert = b.bm.verts.new(land.p(u, v0 + depth * 1.6, -5.0))
        vert[b.tint] = (*factor(color, base), 1.0)
        back.append(vert)
    faces = []
    for j in range(nt):
        for i in range(nu):
            faces.append(b.bm.faces.new((grid[j * w + i], grid[j * w + i + 1], grid[(j + 1) * w + i + 1], grid[(j + 1) * w + i])))
    for i in range(nu):
        faces.append(b.bm.faces.new((grid[nt * w + i], grid[nt * w + i + 1], back[i + 1], back[i])))
    faces.append(b.bm.faces.new([back[i] for i in range(nu + 1)] + [grid[i] for i in range(nu, -1, -1)]))
    for i in (0, nu):
        faces.append(b.bm.faces.new([grid[j * w + i] for j in range(nt + 1)] + [back[i]]))
    import bmesh
    bmesh.ops.recalc_face_normals(b.bm, faces=faces)
    for f in faces:
        f.smooth = True
    b.build(smooth_angle=180)
    if index == 0:
        return crest, v0, depth
    return None


def forest_edge(M, C, land, crest, v0, depth, rnd):
    """Fichten oben auf dem Waldrücken: der Kamm bekommt Spitzen."""
    b = Body("Fichten Waldrücken", M["fir"], C["deco"], seed=90, vary=0.1)
    half = HALF_WIDTH + 10.0
    n = 0
    u = -half
    while u < half:
        u += rnd.uniform(1.0, 2.6)
        z = crest(u)
        spruce(b, land.p(u, v0 + depth - rnd.uniform(-0.6, 2.2), z - rnd.uniform(0.9, 2.2)), rnd.uniform(3.4, 5.4), rnd, segs=5)
        n += 1
    b.build()
    print("Fichten auf dem Kamm:", n)


def mats(M):
    mk = SC.make_material
    M["fields"] = mk("Felder Ferne", base_of(FIELD_COLORS), grain="smooth", rough=0.95, vary=0.06, scale=0.12, bump=0.0)
    M["tree_a"] = mk("Laub Ferne Dunkelgrün", (0.29, 0.44, 0.19), grain="smooth", rough=0.9, vary=0.12, scale=0.8, bump=0.0, plant=True)
    M["tree_b"] = mk("Laub Ferne Grün", (0.37, 0.52, 0.21), grain="smooth", rough=0.9, vary=0.12, scale=0.8, bump=0.0, plant=True)
    M["tree_c"] = mk("Laub Ferne Hellgrün", (0.47, 0.58, 0.24), grain="smooth", rough=0.9, vary=0.12, scale=0.8, bump=0.0, plant=True)
    M["fir"] = mk("Fichten Ferne", (0.20, 0.34, 0.23), grain="smooth", rough=0.95, vary=0.1, scale=0.8, bump=0.0, evergreen=True)
    M["wall_a"] = mk("Dorf Wand Creme", (0.92, 0.86, 0.74), grain="smooth", rough=0.95, vary=0.05, scale=0.5, bump=0.0)
    M["wall_b"] = mk("Dorf Wand Pfirsich", (0.90, 0.76, 0.62), grain="smooth", rough=0.95, vary=0.05, scale=0.5, bump=0.0)
    M["window"] = mk("Dorf Fenster", (0.36, 0.33, 0.30), grain="smooth", rough=0.6, vary=0.03, bump=0.0, emit=0.0)
    M["door"] = mk("Dorf Tür", (0.42, 0.28, 0.18), grain="smooth", rough=0.85, vary=0.06, bump=0.0)
    for i, r in enumerate(RANGES):
        M["range_%d" % i] = mk("Ferne " + r[0], range_base(i), grain="smooth", rough=1.0, vary=0.04, scale=0.1, bump=0.0)


def render(path, land):
    """Kontrollbild: Blick vom Tor (Höhe der Augen) über die Mauer, mit einem Klotz als Mauer und Dunst."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 24
    sc.cycles.use_denoising = False
    sc.render.resolution_x, sc.render.resolution_y = 1400, 620
    sc.render.filepath = path
    sc.view_settings.view_transform = "Standard"
    cam = bpy.data.cameras.new("cam")
    cam.angle = math.radians(52)
    co = bpy.data.objects.new("cam", cam)
    eye = land.p(0.0, -26.0, 0.95)
    co.location = eye
    co.rotation_euler = (land.p(0.0, 30.0, 5.6) - eye).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(co)
    sc.camera = co
    b = Body("Mauer", SB.material("probe", (0.5, 0.36, 0.28)), sc.collection, seed=1)
    ang = math.atan2(land.du.y, land.du.x)
    b.box((0, 0, 1.3), (60.0, 0.4, 2.6), step=10.0, dent=0.0, matrix=Matrix.Translation(land.o.to_3d()) @ Matrix.Rotation(ang, 4, "Z"))
    b.build()
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.data.angle = 3.2, 0.05
    sun.rotation_euler = (math.radians(48), 0.0, ang + math.radians(40))
    sc.collection.objects.link(sun)
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.72, 0.95, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    sc.world = world
    bpy.ops.render.render(write_still=True)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if SC.edited_by_hand(BLEND, STAMP) and "--force" not in argv:
        print("gate_landscape_storybook.blend wurde in Blender bearbeitet – nichts überschrieben (--force baut neu).")
        return
    SC.GAME_MATERIALS.clear()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    SB.BEVEL_SEGMENTS = (2, 1)
    M = SC.materials()
    A.mats(M)
    mats(M)
    rnd = random.Random(4711)
    C = A.collections("Landschaft")
    SC.SPOTS["coll"] = C["plants"]
    land = Land()
    fields = Fields(rnd)
    meadow(M, C, land, fields)
    houses = village(M, C, land, rnd)
    greens(M, C, land, fields, rnd, houses)
    for i in range(len(RANGES)):
        got = mountain(M, C, land, i)
        if got:
            forest_edge(M, C, land, *got, rnd)
    # gleich hinter der Mauer richtige Bäume (Greenery, sparsame Fassung „far“); in der Mitte bleibt der Blick auf die Berge frei
    spots = []
    for (u, v, h) in ((-13.5, 4.2, 7.5), (-8.4, 8.5, 8.5), (8.8, 5.2, 8.0), (13.6, 9.0, 7.0), (-19.5, 9.5, 8.0), (20.0, 5.5, 8.0)):
        q = land.p(u, v, land.height(u, v))
        spots.append(("tree", (q.x, q.y, q.z), (4.6, 4.6, h), 0.0, "far"))
    shot = [a.split("=", 1)[1] for a in argv if a.startswith("--render=")]
    if shot:
        render(shot[0], land)
        return
    A.export(C, "gate_landscape", None, spots)
    os.makedirs(os.path.dirname(BLEND), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND, compress=True)
    with open(STAMP, "w") as f:
        f.write(SC.blend_fingerprint(BLEND) + "\n")


if __name__ == "__main__":
    main()
