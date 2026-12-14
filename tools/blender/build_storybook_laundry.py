"""Wäsche für die Leinen über den Gassen (Testrunde „Story“, Wunsch der Entwicklerin: „Kleidung auf Wäscheleine sieht noch nicht gut
aus“ – vorher waren es flache, eckige Umrisse wie aus Pappe).

Jedes Stück wird wie echte Wäsche gemacht: ein Schnittmuster (Umriss mit runden Ecken), bei Kleidung vorn und hinten eine Lage,
an den Nähten verbunden, an Kragen, Ärmeln und Saum offen. Dann hängt es an seinen Klammern und fällt mit der Stoff-Physik von
Blender, bis es ruhig ist – so entstehen die Falten von selbst, Ärmel und Schürzenbänder baumeln. Handtuch und Laken liegen über
der Leine. Zum Schluss kommen Kragen, Knopfleiste, Taschen, Schleifen, Spitze und Fransen darauf, und der Stoff bekommt seine Dicke
(alles geschlossene Körper).

Aufruf (Terminal, im Projektordner):
    blender -b --factory-startup --python tools/blender/build_storybook_laundry.py [-- --only=shirt,towel] [--render=<bild.png>
        [--side=back]] [--force]
    (mit --render oder --only wird nichts ins Spiel geschrieben)

Ergebnis: assets/models/props/laundry.glb – je Stück ein Netz „Laundry_<name>“ (Ursprung = Mitte oben auf der Leine, x entlang der
Leine, vorn = +z) und je Klammer ein leerer Knoten „Peg_<name>_<n>“. WashingLines setzt sie auf die Leinen, färbt sie ein
(laundry.gdshader) und lässt sie im Wind flattern. Je Ecke:
    UV          Lage auf dem Schnittmuster (m, für Streifen, Punkte, Karos)
    UV2.x       Abstand zum nächsten Rand des Schnittmusters (0 … 1 = 0 … 10 cm, für Saumnaht und Borte)
    Farbe rgb   Verschattung (Falten) mal Farbe; Farbe a: 1 = Stoff (Farbe und Muster des Stücks), 0,6 = zweite Farbe des Stücks (Kragen,
                Tasche, Schleife …), 0,2 = feste Farbe (Knöpfe, Spitze)
"""

import math
import os
import random
import sys

import bpy
import bmesh
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree
from mathutils.geometry import delaunay_2d_cdt

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import storybook_common as SC  # noqa: E402
import storybook_lib as SB  # noqa: E402

ROOT = SC.ROOT
OUT = os.path.join(ROOT, "assets", "models", "props", "laundry.glb")
BLEND = os.path.join(ROOT, "assets", "models", "source", "props", "laundry_storybook.blend")
# Fingerabdrücke: Hat die Entwicklerin die .blend oder die .glb selbst geändert, überschreibt das Script nichts (nur mit --force)
STAMP, GLB_STAMP = BLEND.replace(".blend", ".stamp"), BLEND.replace(".blend", ".glbstamp")

THICK = 0.0026            # Stoffdicke
MAIN, ACCENT, FIXED = 1.0, 0.6, 0.2
WHITE = (0.96, 0.95, 0.91)
WOOD_BUTTON = (0.46, 0.30, 0.19)
ROPE_R = 0.0045           # Leine (wie WashingLines.ROPE_RADIUS)


# --- Schnittmuster ---

def rounded(points, radius):
    """Umriss mit runden Ecken. points: (x, y) oder (x, y, eigener Radius)."""
    out = []
    n = len(points)
    for i in range(n):
        p = Vector(points[i][:2])
        r = points[i][2] if len(points[i]) > 2 else radius
        a, b = Vector(points[i - 1][:2]), Vector(points[(i + 1) % n][:2])
        la, lb = (a - p).length, (b - p).length
        cut = min(r, la * 0.48, lb * 0.48)
        if cut < 0.002:
            out.append((p.x, p.y))
            continue
        pa, pb = p + (a - p) / la * cut, p + (b - p) / lb * cut
        for k in range(5):
            t = k / 4.0
            q = pa * (1 - t) ** 2 + p * 2 * t * (1 - t) + pb * t ** 2
            out.append((q.x, q.y))
    return out


def mirror(right):
    """Rechte Hälfte (von oben Mitte im Uhrzeigersinn nach unten Mitte) zum ganzen Umriss spiegeln."""
    left = [(-p[0], *p[1:]) for p in reversed(right) if abs(p[0]) > 1e-5]
    return list(right) + left


def resample(outline, step):
    """Umriss mit gleichmäßigen Schritten (die Ecken bleiben)."""
    out = []
    n = len(outline)
    for i in range(n):
        a, b = Vector(outline[i]), Vector(outline[(i + 1) % n])
        k = max(1, int(round((b - a).length / step)))
        for j in range(k):
            q = a.lerp(b, j / k)
            if not out or (Vector(out[-1]) - q).length > step * 0.3:
                out.append((q.x, q.y))
    if (Vector(out[0]) - Vector(out[-1])).length < step * 0.3:
        out.pop()
    return out


def inside(poly, x, y):
    ok = False
    j = len(poly) - 1
    for i in range(len(poly)):
        (xi, yi), (xj, yj) = poly[i], poly[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            ok = not ok
        j = i
    return ok


def edge_distance(poly, x, y):
    best = 1e9
    p = Vector((x, y))
    for i in range(len(poly)):
        a, b = Vector(poly[i]), Vector(poly[(i + 1) % len(poly)])
        d = b - a
        t = max(0.0, min(1.0, (p - a).dot(d) / max(d.length_squared, 1e-12)))
        best = min(best, (a + d * t - p).length)
    return best


def triangulate(outline, step, rnd):
    """Feines, leicht unregelmäßiges Netz im Umriss. Liefert Punkte (die ersten = Rand, der Reihe nach) und Dreiecke."""
    rim = resample(outline, step)
    xs, ys = [p[0] for p in rim], [p[1] for p in rim]
    pts = list(rim)
    row = 0
    y = min(ys) + step * 0.5
    while y < max(ys):
        x = min(xs) + (step * 0.5 if row % 2 else 0.0)
        while x < max(xs):
            q = (x + rnd.uniform(-0.14, 0.14) * step, y + rnd.uniform(-0.14, 0.14) * step)
            if inside(rim, *q) and edge_distance(rim, *q) > step * 0.55:
                pts.append(q)
            x += step
        y += step * 0.866
        row += 1
    res = delaunay_2d_cdt([Vector(p) for p in pts], [], [list(range(len(rim)))], 1, 1e-6)
    verts = [(v.x, v.y) for v in res[0]]
    assert len(verts) == len(pts), "Schnittmuster: Punkte fallen zusammen"
    tris = []
    for f in res[2]:
        a, b, c = f[:3]
        area = (verts[b][0] - verts[a][0]) * (verts[c][1] - verts[a][1]) - (verts[c][0] - verts[a][0]) * (verts[b][1] - verts[a][1])
        tris.append((a, b, c) if area > 0 else (a, c, b))
    # Kanten quer durchs Innere, die zwei Randpunkte verbinden, teilen: vorn und hinten lägen sonst auf derselben Kante
    n = len(rim)
    mids = {}

    def mid(i, j):
        if i >= n or j >= n or (i - j) % n in (1, n - 1):
            return None
        key = (min(i, j), max(i, j))
        if key not in mids:
            mids[key] = len(verts)
            verts.append(((verts[i][0] + verts[j][0]) / 2, (verts[i][1] + verts[j][1]) / 2))
        return mids[key]
    done = []
    for a, b, c in tris:
        ring = []
        for i, j in ((a, b), (b, c), (c, a)):
            ring.append(i)
            m = mid(i, j)
            if m is not None:
                ring.append(m)
        if len(ring) == 3:
            done.append((a, b, c))
            continue
        # vom ersten eingefügten Punkt aus fächern
        k = next(i for i, q in enumerate(ring) if q >= len(pts))
        ring = ring[k:] + ring[:k]
        done += [(ring[0], ring[i], ring[i + 1]) for i in range(1, len(ring) - 1)]
    return verts, done, n


# --- Nähen und fallen lassen ---

class Piece:
    """Ein Wäschestück: Netz aus einem oder mehreren Schnittteilen, Klammern (x-Lagen auf der Leine), danach die Auflagen."""

    def __init__(self, name, seed):
        self.name = name
        self.rnd = random.Random(seed)
        self.seed = seed
        self.verts, self.faces, self.uv, self.rim, self.part, self.pin = [], [], [], [], [], {}
        self.fronts, self.backs = [], []   # je Schnittteil: Punkte 2D, Dreiecke, Nummern der Ecken (für Auflagen)
        self.single = False       # nur eine Lage (die Rückseite liegt dann eine Stoffdicke tiefer)
        self.keep_seam = False    # Rand nicht glätten (Bogenkante)
        self.pegs = []
        self.extra = []           # fertige Auflagen: (verts, faces, uv, farbe, art)

    def two_layers(self, outline, step, open_at, peg_x, gap=0.005, part=None, peg_y=0.012):
        """Kleidungsstück: vorn und hinten eine Lage, am Rand verbunden, außer wo open_at(x, y) (Kragen, Ärmelenden, Saum)."""
        pts, tris, n_rim = triangulate(outline, step, self.rnd)
        self.seam_step = step
        rim = outline
        first = len(self.verts)
        back = {}
        opened = [open_at(*pts[i]) for i in range(n_rim)]
        for i, (x, y) in enumerate(pts):
            seam = i < n_rim and not opened[i]
            d = min(1.0, edge_distance(rim, x, y) / (step * 2.2))
            z = 0.0 if seam else gap * (0.35 + 0.65 * d)
            self._vert(x, y, z, rim, part)
            back[i] = first + i
        for i, (x, y) in enumerate(pts):
            if i < n_rim and not opened[i]:
                continue
            d = min(1.0, edge_distance(rim, x, y) / (step * 2.2))
            back[i] = len(self.verts)
            self._vert(x, y, -gap * (0.35 + 0.65 * d), rim, part)
        for a, b, c in tris:
            self.faces.append((first + a, first + b, first + c))
            self.faces.append((back[a], back[c], back[b]))
        self.fronts.append((pts, tris, [first + i for i in range(len(pts))]))
        self.backs.append((pts, [(a, c, b) for a, b, c in tris], [back[i] for i in range(len(pts))]))
        self._pins(first, len(self.verts), peg_x, peg_y)

    def one_layer(self, outline, step, peg_x, part=None, peg_y=0.012, over=None):
        """Tuch aus einer Lage; over = (vorn, hinten): liegt mit der Höhe y = 0 über der Leine, y > 0 hängt hinten herunter."""
        pts, tris, _n = triangulate(outline, step, self.rnd)
        self.seam_step = step
        first = len(self.verts)
        r = ROPE_R + THICK * 0.6 + 0.0012
        for x, y in pts:
            if over is None:
                self._vert(x, y, 0.0, outline, part)
                continue
            half = math.pi * r / 2.0
            if abs(y) <= half:
                a = y / r
                self._vert(x, y, 0.0, outline, part)
                self.verts[-1] = Vector((x, r * math.cos(a), -r * math.sin(a)))
            else:
                s = 1.0 if y < 0 else -1.0
                self._vert(x, y, 0.0, outline, part)
                self.verts[-1] = Vector((x, -(abs(y) - half), s * r))
        self.faces += [(first + a, first + b, first + c) for a, b, c in tris]
        self.single = True
        ids = [first + i for i in range(len(pts))]
        self.fronts.append((pts, tris, ids))
        self.backs.append((pts, [(a, c, b) for a, b, c in tris], ids))
        if over is None:
            self._pins(first, len(self.verts), peg_x, peg_y)
        else:
            # über der Leine: der ganze Streifen auf der Leine liegt fest
            for i in range(first, len(self.verts)):
                if abs(self.uv[i][1]) < r * 1.7:
                    self.pin[i] = self.verts[i].copy()
            self.pegs += list(peg_x)

    def _vert(self, x, y, z, outline, part):
        wob = noise.noise(Vector((x * 22.0, y * 22.0, self.seed))) * 0.0018
        self.verts.append(Vector((x, y, z + wob)))
        self.uv.append((x, y))
        self.rim.append(min(1.0, edge_distance(outline, x, y) / 0.1))
        self.part.append(part(x, y) if part else MAIN)

    def _pins(self, a, b, peg_x, peg_y):
        for x in peg_x:
            self.pegs.append(x)
            near = [i for i in range(a, b) if abs(self.verts[i].x - x) < 0.0115 and self.verts[i].y > -peg_y]
            assert near, "%s: an der Klammer bei %.2f ist kein Stoff" % (self.name, x)
            for i in near:
                v = self.verts[i]
                # beide Lagen an der Klammer zusammengedrückt
                self.pin[i] = Vector((v.x, v.y, math.copysign(0.0016, v.z) if abs(v.z) > 1e-4 else 0.0))

    def drop(self, blow=0.0, reach=0.0, **kw):
        """Fallen lassen. reach: So weit müssen beide Ärmel links und rechts hinausragen – hat der Wind einen nach vorn umgeschlagen,
        noch einmal mit weniger Wind (die Stoff-Physik rechnet nicht jedes Mal genau gleich)."""
        start, pegs = list(self.verts), list(self.pegs)
        for _try in range(5):
            self._fall(blow=blow, **kw)
            xs = [v.x for v in self.verts]
            if -min(xs) >= reach and max(xs) >= reach:
                break
            print("%-10s ein Ärmel ist umgeschlagen (%.2f … %.2f) – noch einmal mit weniger Wind" % (self.name, min(xs), max(xs)))
            self.verts, self.pegs = list(start), list(pegs)
            blow *= 0.5
        else:
            raise SystemExit("%s: die Ärmel bleiben nicht außen" % self.name)
        self._smooth()
        self.normals()
        low, side = min(v.y for v in self.verts), max(abs(v.x) for v in self.verts)
        print("%-10s %5d Ecken, hängt bis %.2f m, halbe Breite %.2f m" % (self.name, len(self.verts), low, side))

    def _fall(self, frames=70, squeeze=1.0, bend=0.35, blow=0.0, mass=0.22, stiff=15.0, damp=2.0):
        """Stoff-Physik. squeeze < 1: Klammern rücken zusammen (der Stoff dazwischen hängt durch), blow: etwas Wind dabei."""
        sc = bpy.context.scene
        me = bpy.data.meshes.new(self.name)
        me.from_pydata([tuple(self._yz(v)) for v in self.verts], [], self.faces)
        me.update()
        obj = bpy.data.objects.new(self.name, me)
        sc.collection.objects.link(obj)
        group = obj.vertex_groups.new(name="pin")
        group.add(list(self.pin), 1.0, "REPLACE")
        obj.shape_key_add(name="Basis")
        key = obj.shape_key_add(name="pins")
        for i, t in self.pin.items():
            key.data[i].co = self._yz(Vector((t.x * squeeze, t.y, t.z)))
        for f, w in ((1, 0.0), (14, 1.0)):
            key.value = w
            key.keyframe_insert("value", frame=f)
        mod = obj.modifiers.new("Stoff", "CLOTH")
        cs = mod.settings
        cs.quality, cs.mass, cs.air_damping = 10, mass, damp
        cs.tension_stiffness = cs.compression_stiffness = stiff
        cs.shear_stiffness, cs.bending_stiffness = stiff * 0.4, bend
        cs.vertex_group_mass = "pin"
        cs.pin_stiffness = 1.0
        co = mod.collision_settings
        co.use_collision = False
        co.use_self_collision = True
        co.self_distance_min = 0.0026
        co.collision_quality = 4
        mod.point_cache.frame_start, mod.point_cache.frame_end = 1, frames
        wind = None
        if blow > 0.0:
            bpy.ops.object.effector_add(type="WIND", rotation=(math.radians(90), 0.0, math.radians(18)))
            wind = bpy.context.object
            wind.field.strength = blow * 120.0
            wind.field.noise = 2.0
            wind.field.seed = self.seed % 100
        sc.frame_start, sc.frame_end = 1, frames
        for f in range(1, frames + 1):
            sc.frame_set(f)
        dg = bpy.context.evaluated_depsgraph_get()
        res = obj.evaluated_get(dg).to_mesh()
        self.verts = [Vector((v.co.x, v.co.z, -v.co.y)) for v in res.vertices]
        obj.evaluated_get(dg).to_mesh_clear()
        bpy.data.objects.remove(obj)
        if wind:
            bpy.data.objects.remove(wind)
        self.pegs = [x * squeeze for x in self.pegs]

    def _smooth(self):
        """Weiche Falten: die Fläche zweimal glätten, dann die Nähte für sich entlang ihres Verlaufs (sonst stehen die Randpunkte wie
        kleine Zacken heraus). Die Klammern und offene Säume bleiben."""
        near = [set() for _v in self.verts]
        count = {}
        for f in self.faces:
            for i in range(3):
                a, b = f[i], f[(i + 1) % 3]
                near[a].add(b)
                near[b].add(a)
                key = (min(a, b), max(a, b))
                count[key] = count.get(key, 0) + 1
        fixed = set(self.pin) | {i for key, n in count.items() if n == 1 for i in key}
        if self.keep_seam:
            fixed |= {i for i, r in enumerate(self.rim) if r <= 1e-6}
        for _k in range(2):
            new = list(self.verts)
            for i, v in enumerate(self.verts):
                if i not in fixed:
                    new[i] = v.lerp(sum((self.verts[j] for j in near[i]), Vector()) / len(near[i]), 0.35)
            self.verts = new
        for _k in range(0 if self.keep_seam else 4):
            new = list(self.verts)
            for i, v in enumerate(self.verts):
                if self.rim[i] > 1e-6 or i in self.pin:
                    continue
                here = Vector(self.uv[i])
                side = [j for j in near[i] if self.rim[j] <= 1e-6 and (Vector(self.uv[j]) - here).length < self.seam_step * 1.8]
                if len(side) == 2:
                    a, b = (Vector(self.uv[j]) - here for j in side)
                    if a.length > 1e-6 and b.length > 1e-6 and a.normalized().dot(b.normalized()) < -0.8:
                        new[i] = v.lerp((self.verts[side[0]] + self.verts[side[1]]) / 2, 0.5)
            self.verts = new

    @staticmethod
    def _yz(v):
        """Spiel (x, y oben, z vorn) → Blender."""
        return Vector((v.x, -v.z, v.y))

    # --- Auflagen nach dem Fallen (sie folgen den Falten) ---

    def at(self, x, y, sheet=0, back=False):
        """Lage und Richtung der Vorderseite (back: Rückseite) an der Stelle (x, y) des Schnittmusters."""
        pts, tris, ids = (self.backs if back else self.fronts)[sheet]
        best = None
        for t in tris:
            a, b, c = (Vector(pts[i]) for i in t)
            det = (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
            if abs(det) < 1e-12:
                continue
            u = ((b.y - c.y) * (x - c.x) + (c.x - b.x) * (y - c.y)) / det
            v = ((c.y - a.y) * (x - c.x) + (a.x - c.x) * (y - c.y)) / det
            w = 1.0 - u - v
            out = max(0.0, -u, -v, -w)
            if best is None or out < best[0]:
                best = (out, t, (u, v, w))
                if out <= 0.0:
                    break
        _o, t, k = best
        p = [self.verts[ids[i]] for i in t]
        pos = p[0] * k[0] + p[1] * k[1] + p[2] * k[2]
        out = (p[1] - p[0]).cross(p[2] - p[0])
        n = Vector((0, 0, 0))
        for i in t:
            m = self._normals[ids[i]]
            n += -m if self.single and back else m
        n = n.normalized() if n.length > 1e-6 and n.dot(out) > 0.0 else out.normalized()
        return pos + (n * THICK if self.single and back else Vector((0, 0, 0))), n

    def normals(self):
        self._normals = [Vector((0, 0, 0)) for _v in self.verts]
        for f in self.faces:
            a, b, c = (self.verts[i] for i in f)
            n = (b - a).cross(c - a)
            for i in f:
                self._normals[i] += n
        self._normals = [n.normalized() if n.length > 0 else Vector((0, 0, 1)) for n in self._normals]

    def patch(self, outline, kind=ACCENT, color=(1, 1, 1), lift=0.0022, thick=0.0022, step=0.011, soft=0.004, sheet=0,
              back=False):
        """Aufgenähtes Stück Stoff (Tasche, Knopfleiste, Kragen, Bund): liegt auf der Vorderseite (back: Rückseite) und folgt ihren
        Falten."""
        rim = rounded(outline, soft)
        pts, tris, n_rim = triangulate(rim, step, self.rnd)
        verts, uv = [], []
        rim_d = []
        for h in (lift + thick, lift - (0.003 if self.single else 0.004)):
            for x, y in pts:
                pos, n = self.at(x, y, sheet, back)
                verts.append(pos + n * h)
                uv.append((x, y))
                rim_d.append(min(1.0, edge_distance(rim, x, y) / 0.1))
        m = len(pts)
        faces = [tuple(t) for t in tris] + [(a + m, c + m, b + m) for a, b, c in tris]
        for i in range(n_rim):
            j = (i + 1) % n_rim
            faces += [(i, i + m, j + m), (i, j + m, j)]
        self.extra.append((verts, faces, uv, rim_d, color, kind))

    def both(self, outline, *args, **kw):
        """Dasselbe Stück vorn und hinten (Bund, Bündchen, Gürtel gehen rundherum)."""
        self.patch(outline, *args, **kw)
        self.patch(outline, *args, back=True, **kw)

    def button(self, x, y, r=0.0065, color=WOOD_BUTTON, lift=0.0044, sheet=0):
        pos, n = self.at(x, y, sheet)
        u = n.orthogonal().normalized()
        v = n.cross(u)
        prof = ((0.0, 0.0011), (0.55, 0.0010), (0.80, 0.0018), (1.0, 0.0010), (1.0, -0.004))
        segs = 10
        verts = [pos + n * (lift + prof[0][1])]
        for k, h in prof[1:]:
            for s in range(segs):
                a = 2 * math.pi * s / segs
                verts.append(pos + n * (lift + h) + (u * math.cos(a) + v * math.sin(a)) * r * k)
        verts.append(pos + n * (lift - 0.004))
        faces = [(0, 1 + s, 1 + (s + 1) % segs) for s in range(segs)]
        for ring in range(len(prof) - 2):
            a0, b0 = 1 + ring * segs, 1 + (ring + 1) * segs
            for s in range(segs):
                s1 = (s + 1) % segs
                faces += [(a0 + s, b0 + s, b0 + s1), (a0 + s, b0 + s1, a0 + s1)]
        last = 1 + (len(prof) - 2) * segs
        faces += [(len(verts) - 1, last + (s + 1) % segs, last + s) for s in range(segs)]
        self.extra.append((verts, faces, [(0, 0)] * len(verts), [1.0] * len(verts), color, FIXED))

    def strand(self, points, r, kind=FIXED, color=WHITE, segs=5, flat=1.0):
        """Faden oder Band entlang einer Punktfolge, an beiden Enden geschlossen."""
        verts, faces = [], []
        n = len(points)
        for i, p in enumerate(points):
            t = (points[min(i + 1, n - 1)] - points[max(i - 1, 0)]).normalized()
            u = t.cross(Vector((0, 0, 1)))
            u = u.normalized() if u.length > 1e-4 else Vector((1, 0, 0))
            v = t.cross(u).normalized()
            for s in range(segs):
                a = 2 * math.pi * s / segs
                verts.append(p + u * math.cos(a) * r + v * math.sin(a) * r * flat)
        for i in range(n - 1):
            for s in range(segs):
                s1 = (s + 1) % segs
                a, b = i * segs, (i + 1) * segs
                faces += [(a + s, a + s1, b + s1), (a + s, b + s1, b + s)]
        faces.append(tuple(reversed(range(segs))))
        faces.append(tuple(range((n - 1) * segs, n * segs)))
        self.extra.append((verts, faces, [(0, 0)] * len(verts), [1.0] * len(verts), color, kind))

    def bow(self, x, y, size, kind=ACCENT, sheet=0):
        """Schleife aus Stoffband: zwei Schlaufen, zwei Enden, ein Knoten."""
        pos, n = self.at(x, y, sheet)
        pos = pos + n * 0.006
        side = Vector((1, 0, 0))
        down = Vector((0, -1, 0))
        for s in (-1.0, 1.0):
            loop = [pos]
            for k in range(1, 8):
                a = math.pi * 2 * k / 8
                loop.append(pos + side * s * size * (0.5 - 0.5 * math.cos(a)) + Vector((0, 1, 0)) * size * 0.36 * math.sin(a) * -1.0
                            + n * size * 0.10 * math.sin(a * 0.5))
            loop.append(pos + n * 0.002)
            self.strand(loop, size * 0.17, kind, (1, 1, 1), segs=6, flat=0.32)
            tail = [pos + (side * s * 0.35 + down).normalized() * size * 1.15 * t + n * size * 0.06 * math.sin(math.pi * t)
                    for t in (0.0, 0.3, 0.65, 1.0)]
            self.strand(tail, size * 0.16, kind, (0.93, 0.93, 0.93), segs=6, flat=0.28)
        self.strand([pos + n * 0.003 + Vector((0, size * 0.17, 0)), pos + n * 0.005, pos + n * 0.003 - Vector((0, size * 0.17, 0))],
                    size * 0.15, kind, (1, 1, 1), segs=7, flat=0.7)

    # --- zusammensetzen ---

    def build(self, coll, mat):
        me = bpy.data.meshes.new("Laundry_" + self.name)
        me.from_pydata([tuple(self._yz(v)) for v in self.verts], [], self.faces)
        obj = bpy.data.objects.new("Laundry_" + self.name, me)
        coll.objects.link(obj)
        # Daten je Ecke, dann die Dicke nach innen
        bm = bmesh.new()
        bm.from_mesh(me)
        layer_uv = bm.loops.layers.uv.new("UVMap")
        layer_uv2 = bm.loops.layers.uv.new("UVEdge")
        col = bm.verts.layers.float_color.new("tint")
        bm.verts.ensure_lookup_table()
        for v in bm.verts:
            v[col] = (1, 1, 1, self.part[v.index])
        for f in bm.faces:
            f.smooth = True
            for loop in f.loops:
                i = loop.vert.index
                loop[layer_uv].uv = self.uv[i]
                loop[layer_uv2].uv = (self.rim[i], 1.0)
        bm.to_mesh(me)
        bm.free()
        mod = obj.modifiers.new("Dicke", "SOLIDIFY")
        mod.thickness, mod.offset = THICK, -1.0
        mod.use_even_offset = False
        mod.use_quality_normals = True
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        solid = bpy.data.meshes.new_from_object(obj.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
        obj.modifiers.clear()
        obj.data = solid
        # Auflagen dazu (jede ein eigener geschlossener Körper)
        bm = bmesh.new()
        bm.from_mesh(solid)
        cloth = BVHTree.FromBMesh(bm)
        layer_uv, layer_uv2 = bm.loops.layers.uv["UVMap"], bm.loops.layers.uv["UVEdge"]
        col = bm.verts.layers.float_color["tint"]
        for verts, faces, uv, rim_d, color, kind in self.extra:
            new = [bm.verts.new(self._yz(v)) for v in verts]
            for v in new:
                v[col] = (*color, kind)
            made = []
            for f in faces:
                face = bm.faces.new([new[i] for i in f])
                face.smooth = True
                made.append(face)
                for loop, i in zip(face.loops, f):
                    loop[layer_uv].uv = uv[i]
                    loop[layer_uv2].uv = (rim_d[i], 1.0)
            bmesh.ops.recalc_face_normals(bm, faces=made)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        self._shade(bm, col, cloth)
        bm.to_mesh(solid)
        bm.free()
        solid.use_auto_smooth = True
        solid.auto_smooth_angle = math.radians(62)
        solid.materials.clear()
        solid.materials.append(mat)
        obj.name = solid.name = "Laundry_" + self.name
        holes = SB.non_manifold(obj)
        print("%-10s %5d Dreiecke, offene Kanten: %s" % (self.name, len(solid.polygons), holes if holes else "keine"))
        objs = [obj]
        for i, x in enumerate(sorted(self.pegs)):
            e = bpy.data.objects.new("Peg_%s_%d" % (self.name, i), None)
            e.location = (x, 0.0, 0.0)
            coll.objects.link(e)
            objs.append(e)
        return objs

    def _shade(self, bm, col, cloth):
        """Verschattung in den Falten: Strahlen in den Halbraum, was nah dahinter Stoff trifft, wird dunkler. Aufgenähte Teile
        verschatten nur schwach (sonst stünde um jede Tasche ein dunkler Hof). cloth = der Stoff ohne Auflagen."""
        bm.normal_update()
        tree = BVHTree.FromBMesh(bm)
        rnd = random.Random(5)
        dirs = []
        for _k in range(26):
            z = rnd.uniform(0.12, 1.0)
            a = rnd.uniform(0, 2 * math.pi)
            r = math.sqrt(1 - z * z)
            dirs.append((r * math.cos(a), r * math.sin(a), z))
        dark = {}
        for v in bm.verts:
            n = v.normal
            u = n.orthogonal().normalized()
            w = n.cross(u)
            hit = 0.0
            for a, b, c in dirs:
                d = u * a + w * b + n * c
                got = cloth.ray_cast(v.co + n * 0.0012, d, 0.09)
                if got[0] is not None:
                    hit += (1.0 - got[3] / 0.09) * c
                elif tree.ray_cast(v.co + n * 0.0012, d, 0.02)[0] is not None:
                    hit += 0.3 * c
            dark[v] = min(1.0, hit / (0.5 * len(dirs) * 0.56))
        # mit den Nachbarn mitteln (sonst Zacken neben aufgenähten Teilen)
        for _k in range(3):
            dark = {v: 0.4 * dark[v] + 0.6 * sum(dark[e.other_vert(v)] for e in v.link_edges) / len(v.link_edges) for v in bm.verts}
        for v in bm.verts:
            k = 1.0 - 0.62 * dark[v]
            c = v[col]
            v[col] = (c[0] * k, c[1] * k, c[2] * k, c[3])


# --- Die Stücke (Maße in m, für die kleinen Figuren des Spiels) ---

def shirt(p):
    """Hemd mit langen Ärmeln, an den Schultern aufgehängt: Kragen, Knopfleiste, Brusttasche, Manschetten."""
    right = [(0.0, -0.026), (0.05, 0.004, 0.012), (0.148, -0.018, 0.02), (0.246, -0.262, 0.01), (0.196, -0.283, 0.01), (0.134, -0.125, 0.02),
             (0.146, -0.46, 0.03), (0.0, -0.485, 0.05)]
    out = rounded(mirror(right), 0.015)
    cuff = lambda x, y: abs(x) > 0.19 and y < -0.255
    p.two_layers(out, 0.0165, lambda x, y: y < -0.44 or cuff(x, y) or (abs(x) < 0.044 and y > -0.03), (-0.092, 0.092), peg_y=0.016)
    p.drop(squeeze=0.95, blow=0.35, reach=0.152)
    p.patch([(-0.012, -0.034), (0.012, -0.034), (0.012, -0.47), (-0.012, -0.47)], MAIN, (1, 1, 1), soft=0.002)
    for k in range(5):
        p.button(0.0, -0.062 - 0.085 * k, 0.0058)
    for s in (-1.0, 1.0):
        # Kragenspitzen
        p.patch([(s * 0.004, -0.028), (s * 0.052, 0.0), (s * 0.064, -0.022), (s * 0.034, -0.066)], ACCENT, (1, 1, 1), lift=0.004, soft=0.004)
        # Manschetten
        p.both([(s * 0.232, -0.228), (s * 0.244, -0.258), (s * 0.198, -0.277), (s * 0.185, -0.248)], ACCENT, (1, 1, 1), soft=0.003)
    p.patch([(0.05, -0.135), (0.108, -0.135), (0.108, -0.19), (0.079, -0.207), (0.05, -0.19)], MAIN, (0.97, 0.97, 0.97))
    # hinten: der umgelegte Kragen und die Passe quer über die Schultern
    p.patch([(0.054, 0.0), (0.0, -0.022), (-0.054, 0.0), (-0.058, -0.022), (0.0, -0.046), (0.058, -0.022)], ACCENT, (1, 1, 1), lift=0.004,
            soft=0.006, back=True)
    p.patch([(0.138, -0.066), (-0.138, -0.066), (-0.137, -0.074), (0.137, -0.074)], MAIN, (0.93, 0.93, 0.93), soft=0.002, back=True)


def tee(p):
    """Ringelshirt mit kurzen Ärmeln, an den Schultern aufgehängt; Bündchen am Hals und kleine Brusttasche."""
    right = [(0.0, -0.036, 0.03), (0.052, 0.004, 0.012), (0.142, -0.016, 0.02), (0.214, -0.118, 0.010), (0.164, -0.152, 0.010),
             (0.134, -0.118, 0.015), (0.138, -0.375, 0.012), (0.0, -0.385, 0.05)]
    out = rounded(mirror(right), 0.012)
    cuff = lambda x, y: abs(x) > 0.16 and y < -0.112 and y > -0.16
    p.two_layers(out, 0.0165, lambda x, y: y < -0.364 or cuff(x, y) or (abs(x) < 0.046 and y > -0.04), (-0.090, 0.090), peg_y=0.016)
    p.drop(squeeze=0.95, blow=0.35, reach=0.152)
    neck = [(0.052, -0.001), (0.028, -0.022), (0.0, -0.031), (-0.028, -0.022), (-0.052, -0.001), (-0.056, -0.014), (-0.032, -0.036),
            (0.0, -0.046), (0.032, -0.036), (0.056, -0.014)]
    p.both(neck, ACCENT, (1, 1, 1), soft=0.004, step=0.009, lift=0.003)
    p.patch([(0.036, -0.105), (0.088, -0.105), (0.088, -0.158), (0.036, -0.158)], ACCENT, (1, 1, 1), soft=0.012)


def sweater(p):
    """Strickpullover an den Schultern: lange Ärmel, Rollkragen-Bündchen, Bündchen an Saum und Ärmeln in der zweiten Farbe."""
    right = [(0.0, -0.022, 0.03), (0.050, 0.004, 0.012), (0.148, -0.018, 0.03), (0.252, -0.272, 0.012), (0.196, -0.295, 0.012),
             (0.140, -0.135, 0.02), (0.146, -0.385, 0.012), (0.0, -0.392, 0.05)]
    out = rounded(mirror(right), 0.014)
    cuff = lambda x, y: abs(x) > 0.18 and y < -0.262
    p.two_layers(out, 0.0165, lambda x, y: y < -0.372 and abs(x) < 0.16 or cuff(x, y) or (abs(x) < 0.044 and y > -0.026), (-0.110, 0.110),
                 gap=0.010, peg_y=0.016)
    p.drop(squeeze=0.96, blow=0.2, bend=1.2, mass=0.28, damp=5.0, reach=0.152)
    p.both([(-0.142, -0.354), (0.142, -0.354), (0.143, -0.383), (0.0, -0.389), (-0.143, -0.383)], ACCENT, (1, 1, 1), soft=0.003, lift=0.003)
    for s in (-1.0, 1.0):
        p.both([(s * 0.237, -0.232), (s * 0.249, -0.268), (s * 0.198, -0.289), (s * 0.184, -0.254)], ACCENT, (1, 1, 1), soft=0.003, lift=0.003)
    neck = [(0.050, 0.001), (0.028, -0.011), (0.0, -0.017), (-0.028, -0.011), (-0.050, 0.001), (-0.055, -0.016), (-0.030, -0.032),
            (0.0, -0.039), (0.030, -0.032), (0.055, -0.016)]
    p.both(neck, ACCENT, (1, 1, 1), soft=0.004, step=0.009, lift=0.0045, thick=0.004)


def dress(p):
    """Sommerkleid an den Trägern: Schleife am Band in der Taille, weiter Rock."""
    right = [(0.0, -0.085, 0.03), (0.038, 0.004, 0.006), (0.07, 0.004, 0.006), (0.082, -0.1, 0.02), (0.088, -0.215, 0.012), (0.262, -0.585, 0.02),
             (0.0, -0.64, 0.12)]
    out = rounded(mirror(right), 0.012)
    p.two_layers(out, 0.018, lambda x, y: y < -0.565 or (abs(x) < 0.04 and y > -0.09) or (abs(x) < 0.075 and y > -0.002),
                 (-0.054, 0.054), gap=0.007, peg_y=0.014)
    p.drop(squeeze=1.0, blow=0.45, bend=0.2)
    p.both([(-0.089, -0.198), (0.089, -0.198), (0.092, -0.228), (-0.092, -0.228)], ACCENT, (1, 1, 1), soft=0.002, lift=0.003)
    p.bow(0.03, -0.212, 0.040)
    for k in range(3):
        p.button(0.0, -0.112 - 0.027 * k, 0.005, WHITE)


def trousers(p):
    """Lange Hose am Bund: Gürtelschlaufen, Hosentaschen, umgeschlagene Säume."""
    right = [(0.0, 0.0), (0.118, 0.0, 0.006), (0.14, -0.2, 0.03), (0.128, -0.50, 0.008), (0.034, -0.50, 0.008), (0.006, -0.205, 0.01)]
    out = rounded(mirror(right), 0.012)
    p.two_layers(out, 0.0165, lambda x, y: y > -0.004 or y < -0.494, (-0.096, 0.096))
    p.drop(squeeze=0.94, blow=0.4)
    p.both([(-0.119, -0.002), (0.119, -0.002), (0.121, -0.03), (-0.121, -0.03)], ACCENT, (0.95, 0.95, 0.95), soft=0.002)
    p.button(0.0, -0.016, 0.006)
    for s in (-1.0, 1.0):
        p.patch([(s * 0.045, -0.037), (s * 0.055, -0.037), (s * 0.118, -0.085), (s * 0.117, -0.097)], ACCENT, (0.9, 0.9, 0.9), soft=0.002)
        p.both([(s * 0.036, -0.466), (s * 0.128, -0.466), (s * 0.127, -0.496), (s * 0.036, -0.496)], ACCENT, (1, 1, 1), soft=0.002)
        # Gesäßtaschen
        p.patch([(s * 0.032, -0.072), (s * 0.092, -0.072), (s * 0.092, -0.128), (s * 0.062, -0.145), (s * 0.032, -0.128)], MAIN,
                (0.94, 0.94, 0.94), soft=0.004, back=True)


def apron(p):
    """Küchenschürze am Latz: zwei lange Bänder, große Tasche."""
    right = [(0.0, 0.0), (0.084, 0.0, 0.01), (0.092, -0.11, 0.03), (0.150, -0.150, 0.010), (0.158, -0.42, 0.06), (0.0, -0.445, 0.05)]
    out = rounded(mirror(right), 0.012)
    p.one_layer(out, 0.015, (-0.068, 0.068))
    p.drop(squeeze=0.98, blow=0.3, bend=1.6, mass=0.3)
    # Bänder zum Binden: hängen an den Seiten herunter, unten ein wenig gedreht
    for s in (-1.0, 1.0):
        q, _n = p.at(s * 0.146, -0.158)
        sway = p.rnd.uniform(-0.01, 0.01)
        p.strand([q + Vector((-s * 0.006, 0.002, 0.002)), q + Vector((s * 0.010, -0.004, 0.004)), q + Vector((s * 0.020, -0.05, 0.006)),
                  q + Vector((s * 0.022 + sway * 0.5, -0.13, 0.002)), q + Vector((s * 0.018 + sway, -0.22, 0.008))], 0.0072, ACCENT, (1, 1, 1),
                 segs=6, flat=0.24)
    p.patch([(-0.078, -0.232), (0.078, -0.232), (0.074, -0.335), (-0.074, -0.335)], ACCENT, (1, 1, 1), soft=0.018)
    p.patch([(-0.08, -0.232), (0.08, -0.232), (0.08, -0.246), (-0.08, -0.246)], MAIN, (1, 1, 1), soft=0.002, lift=0.0046)


def onesie(p):
    """Strampler für das Baby: Knöpfe an der Schulter, ein Herz auf der Brust, kleine Füße."""
    right = [(0.0, -0.022, 0.02), (0.036, 0.004, 0.006), (0.082, -0.008, 0.012), (0.142, -0.094, 0.01), (0.112, -0.118, 0.01),
             (0.078, -0.078, 0.01), (0.088, -0.2, 0.02), (0.092, -0.335, 0.022), (0.03, -0.342, 0.022), (0.008, -0.212, 0.01)]
    out = rounded(mirror(right), 0.01)
    part = lambda x, y: ACCENT if y < -0.302 else MAIN
    p.two_layers(out, 0.0125, lambda x, y: (abs(x) < 0.034 and y > -0.03) or (abs(x) > 0.11 and y < -0.09 and y > -0.13), (-0.056, 0.056),
                 gap=0.007, part=part, peg_y=0.014)
    p.drop(squeeze=0.97, blow=0.3, bend=0.5)
    heart = []
    for k in range(18):
        t = 2 * math.pi * k / 18
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        heart.append((x * 0.0017, -0.092 + y * 0.0017))
    p.patch(heart, ACCENT, (1, 1, 1), soft=0.0, step=0.008)
    for s in (-1.0, 1.0):
        p.button(s * 0.058, -0.026, 0.0045, WHITE)


def socks(p):
    """Ein Paar Ringelsocken, jede mit ihrer Klammer; Ferse, Spitze und Bund in der zweiten Farbe."""
    for s in (-1.0, 1.0):
        cx = s * 0.062
        pts = [(cx - 0.031, 0.0, 0.004), (cx + 0.031, 0.0, 0.004), (cx + 0.030, -0.135, 0.02), (cx + 0.098, -0.172, 0.02), (cx + 0.098, -0.214, 0.022),
               (cx - 0.006, -0.214, 0.03), (cx - 0.034, -0.165, 0.02)]
        out = rounded(pts, 0.01)

        def part(x, y, cx=cx):
            heel = (x - (cx - 0.034)) ** 2 + (y + 0.196) ** 2 < 0.036 ** 2
            return ACCENT if y > -0.026 or x > cx + 0.07 or heel else MAIN
        p.two_layers(out, 0.0095, lambda x, y: y > -0.003, (cx,), gap=0.009, part=part, peg_y=0.01)
    p.drop(blow=0.25, bend=0.8, frames=50)


def towel(p):
    """Handtuch über der Leine, vorn etwas länger, mit Fransen an beiden Enden."""
    f, b, w = 0.44, 0.33, 0.175
    out = rounded([(-w, b), (w, b), (w, -f), (-w, -f)], 0.004)
    p.one_layer(out, 0.0205, (-0.135, 0.135), over=True)
    p.drop(squeeze=0.90, blow=0.5, bend=0.5, mass=0.3)
    for y, d in ((-f, 1.0), (b, 1.0)):
        for k in range(17):
            x = -w + 0.008 + (2 * w - 0.016) * k / 16
            q, _n = p.at(x, y + (0.002 if y < 0 else -0.002))
            q = q - Vector((0, 0, 0))
            sway = p.rnd.uniform(-0.004, 0.004)
            p.strand([q + Vector((0, 0.004, 0)), q + Vector((sway * 0.4, -0.012, 0)), q + Vector((sway, -0.026, p.rnd.uniform(-0.002, 0.002)))],
                     0.0021, ACCENT, (1, 1, 1), segs=4)


def tea_towel(p):
    """Geschirrtuch an zwei Ecken: hängt dazwischen durch; unten ein Band in der zweiten Farbe."""
    out = rounded([(-0.17, 0.0), (0.17, 0.0), (0.17, -0.42), (-0.17, -0.42)], 0.004)
    p.one_layer(out, 0.0175, (-0.158, 0.158))
    p.drop(squeeze=0.86, blow=0.35, bend=0.25)


def sheet(p):
    """Bettlaken über der Leine mit drei Klammern: große, weiche Falten."""
    f, b, w = 0.66, 0.5, 0.37
    out = rounded([(-w, b), (w, b), (w, -f), (-w, -f)], 0.006)
    p.one_layer(out, 0.030, (-0.32, 0.0, 0.32), over=True)
    p.drop(squeeze=0.88, blow=0.7, bend=0.25)


def pillowcase(p):
    """Kissenbezug an zwei Klammern: unten eine Bogenkante aus Spitze, Knöpfe an der Öffnung."""
    w, h = 0.215, 0.32
    n = 9
    low = []
    for k in range(n * 6 + 1):
        t = k / (n * 6)
        low.append((w - 2 * w * t, -h - 0.016 * abs(math.sin(math.pi * n * t)), 0.0))
    out = rounded([(-w, 0.0, 0.006), (w, 0.0, 0.006)], 0.0) + [(x, y) for x, y, _r in low]
    p.keep_seam = True
    p.two_layers(out, 0.019, lambda x, y: False, (-0.18, 0.18), gap=0.010)
    p.drop(squeeze=0.93, blow=0.35)
    lace = [(w * 0.985, -h + 0.034), (-w * 0.985, -h + 0.034)] + [(x * 0.985, y + 0.002) for x, y, _r in reversed(low)]
    p.both(lace, FIXED, WHITE, soft=0.0, step=0.013)
    for k in range(3):
        p.button((k - 1) * 0.1, -0.034, 0.0068, WHITE)


PIECES = {"shirt": shirt, "tee": tee, "sweater": sweater, "dress": dress, "trousers": trousers, "apron": apron, "onesie": onesie,
          "socks": socks, "towel": towel, "tea_towel": tea_towel, "sheet": sheet, "pillowcase": pillowcase}


def preview(path, pieces, back=False):
    """Kontrollbild: alle Stücke nebeneinander an Leinen, mit einfachen Farben (nicht die des Spiels); back = von hinten."""
    STEP_X, STEP_Z = (0.82, 0.78) if any("sheet" in o.name for objs in pieces for o in objs) else (0.6, 0.72)
    sc = bpy.context.scene
    sc.frame_set(1)
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 40
    sc.cycles.use_denoising = False
    cols = min(6, len(pieces))
    rows = math.ceil(len(pieces) / cols)
    sc.render.resolution_x, sc.render.resolution_y = int(STEP_X * 560) * cols, int(STEP_Z * 560) * rows
    sc.render.filepath = path
    sc.view_settings.view_transform = "Standard"
    for i, objs in enumerate(pieces):
        c, r = i % cols, i // cols
        for o in objs:
            if back:
                o.rotation_euler.z = math.pi
            o.location.x += (c - (cols - 1) / 2.0) * STEP_X
            o.location.z += -r * STEP_Z
    cam = bpy.data.cameras.new("cam")
    cam.type, cam.ortho_scale = "ORTHO", max(STEP_X * cols, STEP_Z * rows)
    co = bpy.data.objects.new("cam", cam)
    co.location = (0.0, -4.0, -0.34 - STEP_Z / 2 * (rows - 1) + 0.9)
    co.rotation_euler = (Vector((0.0, 0.0, -0.34 - STEP_Z / 2 * (rows - 1))) - co.location).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(co)
    sc.camera = co
    for loc, e, size in (((-2.2, -3.0, 2.4), 130.0, 1.2), ((2.5, -2.0, 0.5), 36.0, 2.0)):
        li = bpy.data.objects.new("li", bpy.data.lights.new("li", "AREA"))
        li.data.energy, li.data.size = e, size
        li.location = loc
        li.rotation_euler = (Vector((0, 0, -0.4)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(li)
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.70, 0.80, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.7
    sc.world = world
    bpy.ops.render.render(write_still=True)


def preview_material():
    """Stoff für das Kontrollbild: Farbe je Objekt, zweite Farbe und feste Teile nach der Ecken-Farbe."""
    m = bpy.data.materials.new("Waesche")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.9
    bsdf.inputs["Specular"].default_value = 0.1
    attr = nt.nodes.new("ShaderNodeAttribute")
    attr.attribute_name = "tint"
    info = nt.nodes.new("ShaderNodeObjectInfo")
    second = nt.nodes.new("ShaderNodeRGB")
    second.outputs[0].default_value = (0.86, 0.80, 0.66, 1)

    def mix(a, b, fac=None, mode="MIX"):
        n = nt.nodes.new("ShaderNodeMixRGB")
        n.blend_type = mode
        if fac is None:
            n.inputs[0].default_value = 1.0
        else:
            nt.links.new(fac, n.inputs[0])
        nt.links.new(a, n.inputs[1])
        nt.links.new(b, n.inputs[2])
        return n.outputs[0]

    def above(v):
        n = nt.nodes.new("ShaderNodeMath")
        n.operation = "GREATER_THAN"
        n.inputs[1].default_value = v
        nt.links.new(attr.outputs["Alpha"], n.inputs[0])
        return n.outputs[0]
    white = nt.nodes.new("ShaderNodeRGB")
    white.outputs[0].default_value = (1, 1, 1, 1)
    base = mix(white.outputs[0], second.outputs[0], above(0.4))
    base = mix(base, info.outputs["Color"], above(0.8))
    nt.links.new(mix(base, attr.outputs["Color"], None, "MULTIPLY"), bsdf.inputs["Base Color"])
    return m


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    opt = dict(a.lstrip("-").split("=", 1) for a in argv if "=" in a)
    names = opt["only"].split(",") if "only" in opt else list(PIECES)
    writes = "only" not in opt and "render" not in opt
    if writes and "--force" not in argv and (SC.edited_by_hand(BLEND, STAMP) or SC.edited_by_hand(OUT, GLB_STAMP)):
        print("Die Wäsche wurde von Hand bearbeitet (laundry_storybook.blend oder laundry.glb) – nichts überschrieben (--force baut neu).")
        return
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    coll = bpy.data.collections.new("Wäsche")
    bpy.context.scene.collection.children.link(coll)
    mat = preview_material()
    made = []
    tints = ((0.56, 0.71, 0.86), (0.90, 0.60, 0.60), (0.95, 0.80, 0.45), (0.58, 0.76, 0.60), (0.40, 0.50, 0.68), (0.75, 0.64, 0.86))
    for i, name in enumerate(names):
        p = Piece(name, 100 + 17 * list(PIECES).index(name))
        PIECES[name](p)
        objs = p.build(coll, mat)
        objs[0].color = (*[SB.srgb((c, c, c))[0] for c in tints[i % len(tints)]], 1.0)
        made.append(objs)
    if "render" in opt:
        preview(opt["render"], made, opt.get("side") == "back")
        return
    if not writes:
        return
    bpy.ops.object.select_all(action="DESELECT")
    for objs in made:
        for o in objs:
            o.select_set(True)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_apply=True, export_colors=True,
                              export_texcoords=True, export_normals=True, export_yup=True, export_materials="NONE", export_extras=False,
                              export_animations=False)
    # in der .blend hängen alle Stücke nebeneinander (zum Anschauen und Ändern)
    for i, objs in enumerate(made):
        for o in objs:
            o.location.x += i * 0.85
    os.makedirs(os.path.dirname(BLEND), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND, compress=True)
    for path, stamp in ((BLEND, STAMP), (OUT, GLB_STAMP)):
        with open(stamp, "w") as f:
            f.write(SC.blend_fingerprint(path) + "\n")
    print("geschrieben:", os.path.relpath(OUT, ROOT))


if __name__ == "__main__":
    main()
