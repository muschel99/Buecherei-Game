"""Leben am Bach im Bilderbuch-Stil (seit der Design-Runde „22 Verbesserungen“): Seerosen und eine Libelle.

- Seerosenblatt: flache, runde Platte mit der typischen Kerbe bis fast zur Mitte, weicher Rand (schwimmt: Ursprung = Wasserspiegel,
  die Unterseite liegt 1,5 mm im Wasser).
- Seerosenblüte: zwei Kränze spitzer Blütenblätter (außen weit offen, innen aufrecht) um einen gelben Kern, unten ein grüner
  Kelch, der auf dem Wasser liegt (Ursprung = Wasserspiegel).
- Libelle (7 cm): Brust im Ursprung, Kopf mit großen Augen vorn (Blender +y = Spiel -z), langer Hinterleib, vier gläserne Flügel.
  Die Flügel jeder Seite haben ein eigenes Material („Libelle Flügel links/rechts“) – das Spiel lässt sie um die Körperachse
  schwirren (scripts/world/dragonflies.gd).
Das Spiel setzt Seerosen an die Plätze in GameConfig.stream_lily_spots (scripts/world/water_lilies.gd).

Aufruf (Terminal, im Projektordner):
    blender -b --factory-startup --python tools/blender/build_storybook_pond.py [-- --render] [-- --force]
Ergebnis: assets/models/world/water_lily_pad.glb, water_lily_flower.glb, dragonfly.glb; Quelle
assets/models/source/world/storybook_pond.blend; mit --render ein Kontrollbild nach screenshots/blender/.
Selbst Bearbeitetes bleibt (wie bei den Möbeln): Wurde die .blend in Blender geändert (Fingerabdruck in storybook_pond.stamp
stimmt nicht), baut das Script nichts; wurde eine .glb durch ein eigenes Modell ersetzt (<name>.glbstamp stimmt nicht), bleibt
diese eine stehen. --force baut trotzdem alles neu.
"""

import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import storybook_common as SC  # noqa: E402
import storybook_lib as SB  # noqa: E402
from storybook_lib import Body  # noqa: E402

BLEND = os.path.join(SC.ROOT, "assets", "models", "source", "world", "storybook_pond.blend")
STAMP = os.path.join(os.path.dirname(BLEND), "storybook_pond.stamp")
OUT = os.path.join(SC.ROOT, "assets", "models", "world")


def glb_stamp(name):
    """Fingerabdruck der zuletzt gebauten .glb (stimmt er nicht mehr, ist es ein eigenes Modell)."""
    return os.path.join(os.path.dirname(BLEND), name + ".glbstamp")


def lily_pad(coll):
    """Seerosenblatt (Halbmesser 12 cm): Umriss rund mit leicht welligem Rand und einer schmalen Kerbe bis kurz vor die Mitte."""
    rnd = random.Random(71)
    mat = SC.make_material("Seerosenblatt", (0.34, 0.5, 0.27), grain="smooth", rough=0.45, vary=0.12, bump=0.15, own=True)
    pad = Body("Seerosenblatt", mat, coll, seed=71, vary=0.05, bevel=0.0012)
    r = 0.12
    notch = math.radians(9)
    outline = [(0.012 * math.cos(0.0), 0.012 * math.sin(0.0))]
    steps = 48
    for i in range(steps + 1):
        a = notch + (2 * math.pi - 2 * notch) * i / steps
        rr = r * (1.0 + rnd.uniform(-0.025, 0.025))
        outline.append((math.cos(a) * rr, math.sin(a) * rr))
    pad.slab(outline, 0.004, Matrix.Translation((0, 0, -0.0015)), dent=0.0006)
    return pad.build(smooth_angle=60)


def lily_flower(coll):
    """Seerosenblüte: Kelch (grün, liegt auf dem Wasser), außen 8 weit offene, innen 8 aufrechte Blütenblätter, gelber Kern."""
    petal = SC.make_material("Seerose Blüte", (0.97, 0.93, 0.92), grain="smooth", rough=0.5, vary=0.06, own=True)
    core = SC.make_material("Seerose Kern", (0.96, 0.78, 0.26), grain="smooth", rough=0.6, vary=0.08, own=True)
    calyx = SC.make_material("Seerose Kelch", (0.36, 0.5, 0.27), grain="smooth", rough=0.5, vary=0.1, own=True)
    base = Body("Seerose Kelch", calyx, coll, seed=81, vary=0.04, bevel=0.0)
    base.lathe([(0.0, -0.004), (0.022, -0.002), (0.026, 0.004), (0.018, 0.012), (0.0, 0.014)], (0, 0, 0), segs=16)
    leaves = Body("Seerose Blüte", petal, coll, seed=82, vary=0.06, bevel=0.0)
    for ring, (count, el, length, width, start, turn) in enumerate(((8, 24, 0.052, 0.024, 0.012, 0.0), (8, 58, 0.044, 0.021, 0.008, 22.5))):
        for k in range(count):
            a = math.radians(turn + 360.0 * k / count)
            e = math.radians(el + (k % 2) * 4)
            d = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)))
            n = Vector((-math.cos(a) * math.sin(e), -math.sin(a) * math.sin(e), math.cos(e)))
            root = Vector((math.cos(a) * start, math.sin(a) * start, 0.011 + ring * 0.004))
            leaves.leaf(root, d, n, length, width, shape="petal", thick=0.003, curl=0.22)
    middle = Body("Seerose Kern", core, coll, seed=83, vary=0.04, bevel=0.0)
    middle.blob((0, 0, 0.02), 0.011, subdiv=2, lump=0.15, scale=(1.0, 1.0, 0.75))
    return [base.build(smooth_angle=60), leaves.build(smooth_angle=70), middle.build(smooth_angle=80)]


def dragonfly(coll):
    """Libelle: Brust im Ursprung, Kopf vorn (+y), Hinterleib nach hinten, je Seite zwei Flügel (eigenes Material je Seite)."""
    body_mat = SC.make_material("Libelle Körper", (0.16, 0.52, 0.62), grain="smooth", rough=0.3, metal=0.35, vary=0.05, own=True)
    eye_mat = SC.make_material("Libelle Augen", (0.08, 0.22, 0.26), grain="smooth", rough=0.12, vary=0.0, own=True)
    wings = {side: SC.make_material("Libelle Flügel " + side, (0.86, 0.93, 0.96), glass=True, rough=0.1, vary=0.0, alpha=0.3,
                                    own=True) for side in ("links", "rechts")}
    b = Body("Libelle Körper", body_mat, coll, seed=91, vary=0.03, bevel=0.0)
    b.blob((0, 0, 0), 0.0062, subdiv=2, lump=0.05, scale=(0.85, 1.4, 0.95))
    b.blob((0, 0.0105, 0.0008), 0.0042, subdiv=2, lump=0.05, scale=(1.2, 0.8, 1.0))
    b.tube([(0, -0.004, 0.0), (0, -0.03, -0.001), (0, -0.058, -0.0025)], lambda t: 0.0027 - 0.0011 * t, segs=8, round_ends=True)
    b_obj = b.build(smooth_angle=80)
    eyes = Body("Libelle Augen", eye_mat, coll, seed=92, vary=0.0, bevel=0.0)
    for sx in (-1, 1):
        eyes.blob((sx * 0.0036, 0.0118, 0.0018), 0.0034, subdiv=2, lump=0.0)
    e_obj = eyes.build(smooth_angle=80)
    out = [b_obj, e_obj]
    for side, sx in (("links", -1), ("rechts", 1)):
        w = Body("Libelle Flügel " + side, wings[side], coll, seed=93 + sx, vary=0.0, bevel=0.0)
        for y, length, sweep in ((0.0025, 0.034, 0.12), (-0.0035, 0.031, -0.14)):
            d = Vector((sx * 1.0, sweep, 0.03)).normalized()
            w.leaf((sx * 0.0035, y, 0.0045), d, (0, 0, 1), length, 0.0085, shape="narrow", thick=0.0006, curl=0.0, fan=True)
        out.append(w.build(smooth_angle=30))
    return out


def export(objs, name, force):
    path = os.path.join(OUT, name + ".glb")
    if not force and SC.edited_by_hand(path, glb_stamp(name)):
        print("%s.glb durch eigenes Modell ersetzt – übersprungen (--force baut trotzdem neu)" % name)
        return
    bad = [(o.name, SB.non_manifold(o)) for o in objs if SB.non_manifold(o)]
    tris, count = SC.export_objects(objs, [], path, extra=[])
    mapping = SC.write_game_materials(only=set(SC.LAST_EXPORT_MATERIALS))
    SC.write_import_settings(mapping, path)
    with open(glb_stamp(name), "w") as f:
        f.write(SC.blend_fingerprint(path) + "\n")
    print("Spiel: %s (%d Dreiecke, %d Netze), Offene Kanten: %s" % (path, tris, count, bad if bad else "keine"))


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    force = "--force" in argv
    if not force and SC.edited_by_hand(BLEND, STAMP):
        print("storybook_pond.blend wurde in Blender bearbeitet – nichts überschrieben (--force baut neu).")
        return
    SC.GAME_MATERIALS.clear()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    SB.BEVEL_SEGMENTS = (2, 1)
    SC.materials()
    root = SB.collection("Bach (Bilderbuch)")
    os.makedirs(OUT, exist_ok=True)
    c_pad = SB.collection("Seerosenblatt", root)
    export([lily_pad(c_pad)], "water_lily_pad", force)
    c_flower = SB.collection("Seerosenblüte", root)
    export(lily_flower(c_flower), "water_lily_flower", force)
    c_fly = SB.collection("Libelle", root)
    export(dragonfly(c_fly), "dragonfly", force)
    # erst speichern, dann fürs Kontrollbild zurechtrücken (die .blend behält die echten Lagen und Größen)
    os.makedirs(os.path.dirname(BLEND), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND, compress=True)
    with open(STAMP, "w") as f:
        f.write(SC.blend_fingerprint(BLEND) + "\n")
    if "--render" in argv:
        for o in c_flower.objects:
            o.location.x += 0.2
        for o in c_fly.objects:
            o.location = Vector((0.42, 0.0, 0.06))
            o.scale = (3.0, 3.0, 3.0)
        SC.setup_render(True)
        SC.render("bach_seerosen_libelle", (0.25, -0.75, 0.45), (0.25, 0.0, 0.02), 40, (1000, 600))


if __name__ == "__main__":
    main()
