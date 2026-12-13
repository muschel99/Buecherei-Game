"""Der Schlüssel zur Bücherei (Story-Anfang, Wunsch der Entwicklerin: „großer Schlüssel auf dem Bildschirm“).

Alter Messingschlüssel, 11 cm lang: Griff als Herz mit zwei Schnörkeln, gedrechselter Hals, runder Schaft, Bart mit Kerben. Er hängt
an einem Samtband (durch das Herz geschlungen, oben verknotet, mit Schleife), am Knoten baumelt ein Papieranhänger mit Handschrift.
Würde es in echt funktionieren? Das Herz ist ein geschlossener Ring, der im Hals steckt; das Band läuft um den oberen Herzbogen;
der Anhänger hängt an einer Kordel, die im Knoten steckt und durch seine Öse geht.

Ursprung: oben am Band (dort hängt er, KeyMoment lässt ihn darum pendeln). Maße unten in Zentimetern.
Koordinaten: Godot (x rechts, y oben, z nach vorn) → Blender (x, -z, y).

Aufruf (Terminal, im Projektordner):
    blender -b --factory-startup --python tools/blender/build_storybook_key.py [-- --render] [-- --force]
Ergebnis: assets/models/objects/library_key.glb; Quelle assets/models/source/objects/storybook_key.blend. Selbst Bearbeitetes
bleibt (Fingerabdruck .stamp bzw. .glbstamp), --force baut neu.
"""

import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import storybook_common as SC  # noqa: E402
import storybook_lib as SB  # noqa: E402
from storybook_lib import Body  # noqa: E402

SOURCE = os.path.join(SC.ROOT, "assets", "models", "source", "objects")
BLEND = os.path.join(SOURCE, "storybook_key.blend")
STAMP = os.path.join(SOURCE, "storybook_key.stamp")
GLB = os.path.join(SC.ROOT, "assets", "models", "objects", "library_key.glb")
GLB_STAMP = os.path.join(SOURCE, "library_key.glbstamp")
CM = 0.01
# Höhen (cm, von oben): Aufhängung 0, Knoten, Kerbe oben im Herz, Hals, Ende
KNOT = -6.6
HEART_DIP = -9.5
NECK = -12.4
TIP = -20.2


def P(x, y, z):
    """Godot-Richtungen in Zentimetern → Blender in Metern."""
    return Vector((x, -z, y)) * CM


def ribbon(body, pts, across, width, thick, tint=None):
    """Band mit rechteckigem Querschnitt entlang pts; across(t) = Richtung der Breite."""
    bm = body.bm
    rings = []
    n = len(pts)
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        a = across(i / (n - 1)) if callable(across) else Vector(across)
        a = (a - d * a.dot(d)).normalized()
        up = d.cross(a).normalized()
        w = (width(i / (n - 1)) if callable(width) else width) * CM / 2
        h = thick * CM / 2
        # acht Punkte: weiche Kanten
        rings.append([bm.verts.new(p + a * (x * w) + up * (y * h)) for x, y in
                      ((-1, -0.4), (-0.94, -1), (0.94, -1), (1, -0.4), (1, 0.4), (0.94, 1), (-0.94, 1), (-1, 0.4))])
    faces = []
    for i in range(n - 1):
        for k in range(8):
            k1 = (k + 1) % 8
            faces.append(bm.faces.new((rings[i][k], rings[i][k1], rings[i + 1][k1], rings[i + 1][k])))
    faces.append(bm.faces.new(list(reversed(rings[0]))))
    faces.append(bm.faces.new(rings[-1]))
    body._finish_island([v for r in rings for v in r], faces, tint)


def smooth(points, rounds=3):
    pts = [Vector(p) for p in points]
    for _ in range(rounds):
        out = [pts[0]]
        for a, b in zip(pts, pts[1:]):
            out += [a.lerp(b, 0.25), a.lerp(b, 0.75)]
        pts = out + [pts[-1]]
    return pts


def heart_half(side):
    """Halbes Herz (cm) von der Kerbe oben bis in den Hals."""
    return [(0.0, HEART_DIP, 0.0), (side * 0.35, HEART_DIP + 0.75, 0.0), (side * 1.35, HEART_DIP + 1.15, 0.0), (side * 2.2, HEART_DIP + 0.55, 0.0),
            (side * 2.25, HEART_DIP - 0.65, 0.0), (side * 1.45, HEART_DIP - 1.75, 0.0), (side * 0.5, NECK + 0.35, 0.0), (0.0, NECK - 0.25, 0.0)]


def key(coll):
    brass = SC.make_material("Schlüssel Messing", (0.80, 0.56, 0.24), grain="smooth", rough=0.32, metal=0.55, vary=0.10, bump=0.08, own=True)
    b = Body("Schlüssel", brass, coll, seed=11, vary=0.04, bevel=0.0)
    # Griff: Herz aus rundem Messing (zwei Hälften, oben und im Hals ineinander)
    left = smooth([P(*p) for p in heart_half(-1)])
    right = smooth([P(*p) for p in heart_half(1)])
    b.tube(left + list(reversed(right))[1:], 0.0030, segs=14)
    # kleiner Tropfen innen in der Kerbe, darunter zwei Schnörkel, die an der Herzspitze entspringen
    for side in (-1, 1):
        curl = []
        for k in range(17):
            t = k / 16
            a = math.radians(-90 + side * 0 + 330 * t)
            r = 0.62 * (1.0 - 0.62 * t)
            curl.append(P(side * (0.72 + math.cos(a) * r), HEART_DIP - 0.95 + math.sin(a) * r, 0.0))
        stem = [P(0.0, NECK + 0.25, 0.0), P(side * 0.2, NECK + 0.85, 0.0)]
        b.tube(smooth(stem + curl, 1), lambda t: 0.0017 - 0.0005 * t, segs=10, round_ends=True)
        b.blob(curl[-1], 0.0021, subdiv=2, lump=0.0)
    # Hals: gedrechselte Ringe, dann der Schaft mit runder Spitze
    prof = [(0.0, TIP), (0.30, TIP + 0.06), (0.36, TIP + 0.25), (0.36, TIP + 0.42), (0.33, TIP + 0.55), (0.33, NECK - 1.55), (0.36, NECK - 1.45),
            (0.52, NECK - 1.38), (0.56, NECK - 1.24), (0.52, NECK - 1.10), (0.38, NECK - 1.02), (0.36, NECK - 0.80), (0.46, NECK - 0.62),
            (0.70, NECK - 0.46), (0.76, NECK - 0.26), (0.70, NECK - 0.06), (0.46, NECK + 0.10), (0.30, NECK + 0.24), (0.0, NECK + 0.32)]
    b.lathe([(r * CM, z * CM) for r, z in prof], (0, 0, 0), segs=28)
    # Bart: Platte mit Kerben (steckt 2 mm im Schaft)
    bit = Body("Schlüssel Bart", brass, coll, seed=12, vary=0.04, bevel=0.0006)
    y0, y1 = TIP + 0.55, TIP + 2.75
    outline = [(0.12, y0), (1.95, y0), (1.95, y0 + 0.5), (1.45, y0 + 0.5), (1.45, y0 + 0.78), (1.95, y0 + 0.78), (1.95, y0 + 1.35), (1.2, y0 + 1.35),
               (1.2, y0 + 1.62), (1.95, y0 + 1.62), (1.95, y1), (0.12, y1)]
    outline = [(-x, y) for x, y in reversed(outline)]   # nach links: rechts hängt der Anhänger
    # Platte in der Ebene x/y (Godot), Dicke in z
    m = Matrix(((1, 0, 0, 0), (0, 0, -1, 0.0016), (0, 1, 0, 0), (0, 0, 0, 1)))
    bit.slab([(x * CM, y * CM) for x, y in outline], 0.0032, m, dent=0.0)
    return [b.build(smooth_angle=60), bit.build(smooth_angle=35)]


def band(coll):
    satin = SC.make_material("Schlüssel Samtband", (0.66, 0.22, 0.27), grain="fabric", rough=0.75, vary=0.06, bump=0.12, own=True)
    b = Body("Samtband", satin, coll, seed=21, vary=0.04, bevel=0.0)
    flat = Vector((1, 0, 0))
    # Schlaufe um die Kerbe oben im Herz: vorn hinauf zum Knoten, hinten ebenso (zwei Lagen, unten herum verbunden)
    r = 0.40
    loop = [P(0, KNOT, 0.10)] + [P(0, KNOT - 0.9, 0.34), P(0, HEART_DIP + 0.7, r)]
    for k in range(9):
        a = math.radians(180 * k / 8)
        loop.append(P(0, HEART_DIP - 0.02 - math.sin(a) * r, math.cos(a) * r))
    loop += [P(0, HEART_DIP + 0.7, -r), P(0, KNOT - 0.9, -0.34), P(0, KNOT, -0.10)]
    ribbon(b, smooth(loop, 2), flat, 0.62, 0.07)
    # vom Knoten nach oben (dort hält man ihn)
    ribbon(b, smooth([P(0, KNOT - 0.1, 0.0), P(0.05, KNOT * 0.5, 0.05), P(0, 0.0, 0.0)], 3), flat, 0.8, 0.09)
    # Schleife: zwei Schlaufen und zwei Enden
    for side in (-1, 1):
        ear = [P(0, KNOT, 0.16), P(side * 0.9, KNOT + 0.75, 0.50), P(side * 2.1, KNOT + 0.95, 0.55), P(side * 2.65, KNOT + 0.25, 0.42),
               P(side * 2.0, KNOT - 0.40, 0.30), P(side * 0.9, KNOT - 0.22, 0.22), P(0, KNOT, 0.14)]
        ribbon(b, smooth(ear, 3), lambda t: Vector((0.0, -1.0, 0.25)), lambda t: 0.72 + 0.3 * math.sin(math.pi * t), 0.06)
        tail = [P(0, KNOT, 0.2), P(side * 0.55, KNOT - 0.9, 0.42), P(side * 1.15, KNOT - 1.9, 0.5), P(side * 1.35, KNOT - 2.9, 0.42)]
        ribbon(b, smooth(tail, 3), Vector((1.0, 0.0, side * 0.35)), lambda t: 0.55 + 0.25 * t, 0.06)
    b.blob(P(0, KNOT, 0.16), 0.0046, subdiv=3, lump=0.06, scale=(0.95, 0.8, 1.05))
    return [b.build(smooth_angle=60)]


def tag(coll):
    paper = SC.make_material("Schlüssel Anhänger", (0.95, 0.89, 0.75), grain="plaster", rough=0.95, vary=0.04, bump=0.05, own=True)
    ink = SC.make_material("Schlüssel Tinte", (0.26, 0.16, 0.12), grain="smooth", rough=0.9, vary=0.02, own=True)
    cord = SC.make_material("Schlüssel Kordel", (0.62, 0.47, 0.30), grain="fabric", rough=0.95, vary=0.06, own=True)
    # Anhänger: Die Kordel läuft über die rechte Schulter des Herzens, darunter hängt er neben dem Schaft; lokal x rechts, y oben,
    # Öse im Ursprung
    tilt = math.radians(5)
    at = P(3.15, NECK - 1.35, 0.55)
    m = Matrix.Translation(at) @ Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1))) @ Matrix.Rotation(tilt, 4, "Z")
    w, h = 2.35, 5.9
    corner = 0.8
    outline = [(-w + corner, 0.75), (-w, 0.75 - corner), (-w, 0.75 - h), (w, 0.75 - h), (w, 0.75 - corner), (w - corner, 0.75)]
    body = Body("Anhänger", paper, coll, seed=31, vary=0.03, bevel=0.0)
    body.slab([(x * CM, y * CM) for x, y in outline], 0.0009, m @ Matrix.Translation((0, 0, -0.00045)), dent=0.0)
    paper_obj = body.build(smooth_angle=40)
    # Loch für die Öse
    cut = Body("_loch", None, bpy.context.scene.collection, vary=0)
    cut.lathe([(0.0, -0.01), (0.0024, -0.01), (0.0024, 0.01), (0.0, 0.01)], (0, 0, 0), segs=20)
    hole = cut.build()
    hole.matrix_world = m
    mod = paper_obj.modifiers.new("Loch", "BOOLEAN")
    mod.operation, mod.object, mod.solver = "DIFFERENCE", hole, "EXACT"
    bpy.context.view_layer.update()
    bpy.context.view_layer.objects.active = paper_obj
    with bpy.context.temp_override(object=paper_obj, active_object=paper_obj, selected_objects=[paper_obj]):
        bpy.ops.object.modifier_apply(modifier="Loch")
    bpy.data.objects.remove(hole)
    # Messing-Öse
    eye = Body("Öse", bpy.data.materials["Schlüssel Messing"], coll, seed=32, vary=0.03, bevel=0.0)
    ring = [m @ Vector((math.cos(2 * math.pi * k / 24) * 0.0029, math.sin(2 * math.pi * k / 24) * 0.0029, 0.0)) for k in range(25)]
    eye.tube(ring, 0.00085, segs=8)
    # Schrift
    t = Body("Anhänger Schrift", ink, coll, seed=33, vary=0.02, bevel=0.0)
    for k, (line, size) in enumerate((("Cozy", 2.25), ("Bücherei", 1.75))):
        t.text(line, size * CM, 0.0002, m @ Matrix.Translation((0, (-1.95 - 1.5 * k) * CM, 0.00045)), font=SB.HAND_FONT, jitter=0.012,
               resolution=3, spacing=0.12, bold=0.012)
    # kleines Herz darunter
    t.leaf(m @ Vector((0, -0.0395, 0.0005)), m.to_3x3() @ Vector((0, -1, 0)), m.to_3x3() @ Vector((0, 0, 1)), 0.0078, 0.0078, shape="heart",
           thick=0.0004, curl=0.0)
    # Kordel: vom Knoten im Bogen durch die Öse (vorn hinein, hinten zurück)
    c = Body("Kordel", cord, coll, seed=34, vary=0.05, bevel=0.0)
    front = m @ Vector((0, 0.0, 0.0012))
    back = m @ Vector((0, 0.0, -0.0012))
    knot = P(0.15, KNOT - 0.1, 0.2)
    above = m @ Vector((0, 0.009, 0.0012))
    above_b = m @ Vector((0, 0.009, -0.0012))
    # die Schulter des Herzens liegt bei (2,2 | Kerbe + 0,55), Halbmesser des Rings 0,3
    shoulder = [P(1.35, HEART_DIP + 1.62, 0.42), P(2.45, HEART_DIP + 1.05, 0.46), P(3.05, HEART_DIP - 0.2, 0.46)]
    shoulder_b = [P(1.30, HEART_DIP + 1.70, 0.28), P(2.50, HEART_DIP + 1.12, 0.32), P(3.12, HEART_DIP - 0.2, 0.34)]
    path = [knot] + shoulder + [above, front, m @ Vector((0, -0.0006, 0.0)), back, above_b] + shoulder_b[::-1] + [knot + P(0.0, -0.1, -0.1)]
    c.tube(smooth(path, 3), 0.00055, segs=8)
    return [paper_obj, eye.build(smooth_angle=80), t.build(smooth_angle=30), c.build(smooth_angle=80)]


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    force = "--force" in argv
    if not force and (SC.edited_by_hand(BLEND, STAMP) or SC.edited_by_hand(GLB, GLB_STAMP)):
        print("Schlüssel wurde von Hand bearbeitet – nichts überschrieben (--force baut neu).")
        return
    SC.GAME_MATERIALS.clear()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    SB.BEVEL_SEGMENTS = (2, 1)
    SC.materials()
    coll = SB.collection("Schlüssel (Bilderbuch)")
    objs = key(coll) + band(coll) + tag(coll)
    bad = [(o.name, SB.non_manifold(o)) for o in objs if SB.non_manifold(o)]
    os.makedirs(SOURCE, exist_ok=True)
    tris, count = SC.export_objects(objs, [], GLB, extra=[])
    mapping = SC.write_game_materials(only=set(SC.LAST_EXPORT_MATERIALS))
    SC.write_import_settings(mapping, GLB)
    with open(GLB_STAMP, "w") as f:
        f.write(SC.blend_fingerprint(GLB) + "\n")
    print("Spiel: %s (%d Dreiecke, %d Netze), Offene Kanten: %s" % (GLB, tris, count, bad if bad else "keine"))
    bpy.ops.wm.save_as_mainfile(filepath=BLEND, compress=True)
    with open(STAMP, "w") as f:
        f.write(SC.blend_fingerprint(BLEND) + "\n")
    if "--render" in argv:
        for o in objs:
            o.scale = (10, 10, 10)
        SC.setup_render(True)
        SC.render("schluessel", (0.6, -4.2, -0.9), (0.15, 0.0, -1.05), 55, (800, 1000))


if __name__ == "__main__":
    main()
