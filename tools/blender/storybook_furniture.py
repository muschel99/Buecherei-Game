"""Bausteine für Möbel und Deko im Bilderbuch-Stil (Etappe 6, Möbelkatalog im neuen Stil).

Gleiche Regeln wie draußen (docs/STYLE_GUIDE.md, „Bilderbuch-Stil“):
  - Jedes Teil (Bein, Sitz, Lehne, Blatt, Blüte, Topf) ist ein eigener, geschlossener Körper mit
    Volumen – in der .blend ein eigenes Objekt (Pflanzen: je Material ein Objekt, jedes Blatt eine
    eigene Insel, in Blender mit P → „Nach losen Teilen“ trennbar).
  - Weich und rund (Bevel-Modifikator, Kissen als Superellipsoid), leicht unregelmäßig: settle()
    verzieht alle Teile eines Objekts gemeinsam um wenige Millimeter (handgemacht, nie verbogen,
    Teile bleiben verbunden).
  - Einfärbbare Teile haben Materialien mit englischem Rollennamen (fabric, leather, paint, wood,
    metal, glass_shade, bloom, pot …) – die Farbvarianten im Datenblatt färben genau diese
    (FurnitureUtils.apply_variant, docs/ASSET_GUIDE.md „Farbvarianten“).

Koordinaten wie bei den Häusern: Blender x rechts, y nach hinten, z oben; die Vorderseite zeigt nach
-y (= Godot +Z). Stehende Dinge: Ursprung unten in der Mitte. Wand-Dinge: Ursprung hinten in der
Mitte (Rückseite bei y = 0, Mitte der Höhe bei z = 0). Decken-Dinge: Ursprung oben am
Aufhängepunkt (z = 0, das Ding hängt nach -z).

Kit sammelt neben den Körpern alles, was die Godot-Szene braucht (Kollision, Ablageflächen, Fächer,
Sitzplätze, Licht) – write_scene() schreibt daraus scenes/furniture/<id>.tscn.
"""

import json
import math
import os
import random
import shutil
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import storybook_common as SC  # noqa: E402
import storybook_greenery as G  # noqa: E402
import storybook_lib as SB  # noqa: E402
from storybook_lib import Body  # noqa: E402

ROOT = SC.ROOT
SCENE_DIR = os.path.join(ROOT, "scenes", "furniture")
DATA_DIR = os.path.join(ROOT, "data", "furniture")
SHOTS = os.path.join(ROOT, "screenshots", "blender", "furniture")

# Arten (Beschreibung: kind=…): gewöhnliche Möbel (Szene + Datenblatt in data/furniture/), Theken
# (nur Modell + Datenblatt in data/counters/ – die feste Theken-Szene setzt das Modell ein),
# Einwürfe des Rückgabekastens (Modell + Datenblatt in data/return_slots/) und Teile (nur Modell,
# z. B. Kasse und Tablet – ihre Szenen gibt es schon und binden die .glb ein).
KINDS = {
    "furniture": dict(model="assets/models/furniture", source="assets/models/source/furniture",
                      mat="assets/materials/furniture", template="assets/models/templates/furniture"),
    "counter": dict(model="assets/models/furniture", source="assets/models/source/furniture",
                    mat="assets/materials/furniture", template="assets/models/templates/furniture", data="data/counters"),
    "return_slot": dict(model="assets/models/objects/return_slots", source="assets/models/source/objects",
                        mat="assets/materials/objects", template="assets/models/templates/objects", data="data/return_slots"),
    "part": dict(model="assets/models/furniture", source="assets/models/source/furniture",
                 mat="assets/materials/furniture", template="assets/models/templates/furniture"),
    # Innenseite des Rückgabekastens (seit Etappe 6b): nur Modell, neben den Einwürfen
    "slot_inside": dict(model="assets/models/objects/return_slots", source="assets/models/source/objects",
                        mat="assets/materials/objects", template="assets/models/templates/objects"),
}


def dirs(spec):
    """Ordner (absolut) für die Art des Objekts: model, source, mat, template (+ data)."""
    return {key: os.path.join(ROOT, *rel.split("/")) for key, rel in KINDS[spec.get("kind", "furniture")].items()}

# Steht in jeder erzeugten Datei. Speichert Godot die Datei (z. B. nach einer Änderung im Inspektor),
# verschwindet die Zeile – dann überschreibt das Bau-Script die Datei nie wieder.
MARK = "; Erzeugt von tools/blender/build_storybook_furniture.py"

CATEGORIES = {"shelf": 0, "seating": 1, "table": 2, "counter": 3, "lighting": 4, "deco": 5, "divider": 6, "outdoor": 7}
PLACEMENT = {"floor": 1, "surface": 2, "wall": 4, "door": 8, "ceiling": 16}
GRID = 1.0 / 9.0

# Farbtöne (sRGB) für Pflanzen-Materialien, die die Pflanzen-Bausteine von draußen verlangen
PLANT_COLORS = {
    "leaf": (0.34, 0.52, 0.2), "leaf_dark": (0.15, 0.3, 0.12), "leaf_blue": (0.3, 0.45, 0.37),
    "leaf_lime": (0.5, 0.63, 0.22), "leaf_silver": (0.56, 0.62, 0.52), "leaf_bronze": (0.3, 0.14, 0.17),
    "box_leaf": (0.27, 0.45, 0.17), "ivy": (0.26, 0.42, 0.16), "ivy_young": (0.42, 0.58, 0.22), "ivy_light": (0.42, 0.58, 0.22),
    "leaf_evergreen": (0.15, 0.3, 0.12),
    "olive_leaf": (0.52, 0.6, 0.4), "grass_leaf": (0.42, 0.56, 0.24), "leaf_core": (0.12, 0.21, 0.08),
    "stem": (0.4, 0.42, 0.22), "bark": (0.45, 0.34, 0.24), "soil": (0.25, 0.17, 0.11),
    "red": (0.86, 0.2, 0.17), "pink": (0.93, 0.52, 0.62), "rose": (0.82, 0.32, 0.45), "coral": (0.95, 0.45, 0.38),
    "lilac": (0.7, 0.58, 0.82), "blush_flower": (0.97, 0.8, 0.8), "cream_flower": (0.97, 0.93, 0.8),
    "white_flower": (0.95, 0.94, 0.9), "gold_flower": (0.93, 0.72, 0.25), "yellow_flower": (0.97, 0.84, 0.36),
    "orange_flower": (0.95, 0.52, 0.2), "peach_flower": (0.98, 0.72, 0.58), "purple_flower": (0.48, 0.27, 0.6),
    "magenta_flower": (0.78, 0.24, 0.5), "burgundy_flower": (0.48, 0.1, 0.17), "sky_flower": (0.58, 0.72, 0.92),
    "blue_flower": (0.42, 0.52, 0.85), "brown_disc": (0.3, 0.19, 0.1), "fruit": (0.95, 0.58, 0.2),
    "fruit_lemon": (0.97, 0.85, 0.3), "blue_flower_core": (0.3, 0.34, 0.58), "pink_core": (0.62, 0.3, 0.4),
    "bloom": (0.93, 0.52, 0.62), "bloom2": (0.97, 0.93, 0.8), "bloom_core": (0.93, 0.78, 0.3),
}


def lin(c):
    """Farbton je Teil (Farbattribut "tint") aus einer sRGB-Farbe: Das Spiel liest "tint" linear –
    ohne Umrechnung wirken kräftige Farben (Bucheinbände, Flicken) blass."""
    return SB.srgb(c)


# Immergrüne Blätter: färben sich im Herbst draußen nicht (Shader-Schalter evergreen)
EVERGREEN = {"box_leaf", "ivy", "ivy_light", "olive_leaf", "leaf_evergreen"}


class Mats(dict):
    """Materialien eines Objekts: fehlt ein Name (z. B. eine Blütenfarbe aus den Pflanzen-
    Bausteinen), wird er mit passender Voreinstellung angelegt."""

    def __missing__(self, key):
        plant = key in PLANT_COLORS and key not in ("soil", "bark")
        color = PLANT_COLORS.get(key, (0.75, 0.7, 0.62))
        grain = "leaf" if plant else ("wood" if key == "bark" else "plaster")
        extra = {"evergreen": True} if key in EVERGREEN else {}
        mat = SC.make_material(key, color, grain=grain, rough=0.72 if plant else 0.9, vary=0.1, plant=plant, **extra)
        self[key] = mat
        return mat


class Kit:
    """Ein Möbelstück im Bau: Körper, Materialien und alles für die Godot-Szene."""

    def __init__(self, spec):
        self.spec = spec
        self.id = spec["id"]
        self.dirs = dirs(spec)
        seed = sum(ord(c) * (i + 1) for i, c in enumerate(self.id))
        self.rnd = random.Random(seed)
        self.seed = seed
        self.coll = SB.collection(spec["name"])
        self.M = Mats()
        self.bodies = []      # (Body, settle?) – werden in finish() gebaut
        self.objects = []     # fertige Blender-Objekte
        self.flames = []      # Flammen: eigene Objekte (Ursprung am Docht, schrumpfen beim Löschen)
        self.colliders = []   # (Mitte, Größe, Drehung z in Grad) in Blender-Koordinaten
        self.surfaces = []    # (Mitte der Oberkante, Größe x/y, lichte Höhe)
        self.seats = []       # (Punkt auf der Sitzfläche, Drehung z)
        self.rows = []        # Fächer: (Mitte Oberkante Brett, Breite, lichte Höhe, Tiefe)
        self.lights = []      # dict(pos, energy, range, color, shadow)
        self.spark_spots = [] # Funken (Marker „SparkSpot“, seit Etappe 6f)
        self.light_kind = None   # "electric" / "flame"
        self.shadow = "important"
        self.interact = None  # (Mitte, Größe) des E-Bereichs (Lampen, Sitzmöbel)
        self.book_spot = None  # Buch-Aufsteller: (Punkt, Neigung)
        self.cat_spots = []    # Liegeplätze für Katzen (Marker „CatSpot“, Gruppe cat_spots, seit Etappe 6h)
        self.root_script = None  # eigenes Skript am obersten Knoten (z. B. Lichtschalter)
        self.interact_prompt = None  # Wort neben E (mit root_script: E ruft _on_interactable_interacted)
        self.settle_amount = spec.get("settle", 1.0)

    # --- Materialien und Teile ---

    def mat(self, slot, color, **kw):
        """Material mit Rollennamen (z. B. "fabric"). Gleicher Name = dasselbe Material."""
        if slot in self.M:
            return self.M[slot]
        # Werte nur fürs Spiel (Stoffmuster, dritte Farbe, Deckkraft von Glas) – Blender kennt sie nicht
        game_only = {key: kw.pop(key) for key in ("color3", "pattern", "pattern_size", "alpha") if key in kw}
        self.M[slot] = SC.make_material(slot, color, **kw)
        SC.GAME_MATERIALS[slot].update(game_only)
        return self.M[slot]

    def part(self, name, slot, bevel=0.006, vary=0.04, settle=True):
        """Neuer Körper (ein Blender-Objekt) im Material slot."""
        b = Body(name, self.M[slot], self.coll, seed=self.seed + len(self.bodies) * 7, vary=vary, bevel=bevel)
        self.bodies.append((b, settle))
        return b

    def plant(self, container="potfill", seed_offset=0):
        """Pflanze aus den Pflanzen-Bausteinen von draußen (storybook_greenery)."""
        return G.Plant(self.M, self.coll, self.seed + 101 + seed_offset,
                       container=G.CONTAINERS.get(container) if container else None)

    def add_plant(self, p, at=(0, 0, 0), scale=1.0, turn=0.0):
        """Baut eine Pflanze (in Topfgröße der Bausteine gebaut) und setzt sie verkleinert auf at."""
        objs = p.build()
        m = Matrix.Translation(Vector(at)) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Scale(scale, 4)
        for o in objs:
            o.data.transform(m)
            o.data.update()
            self.objects.append(o)
        return objs

    # --- Angaben für die Godot-Szene (Blender-Koordinaten) ---

    def cat_spot(self, pos, turn=0.0):
        """Liegeplatz für Katzen (seit Etappe 6h): Punkt auf dem Kissen, turn = Blickrichtung (Grad um z)."""
        self.cat_spots.append((Vector(pos), turn))

    def collider(self, center, size, turn=0.0):
        self.colliders.append((Vector(center), Vector(size), turn))

    def surface(self, top_center, size_xy, max_height=0.0):
        self.surfaces.append((Vector(top_center), (size_xy[0], size_xy[1]), max_height))

    def seat(self, pos, turn=0.0):
        self.seats.append((Vector(pos), turn))

    def row(self, top_center, width, height, depth):
        self.rows.append((Vector(top_center), width, height, depth))

    def light(self, pos, energy=1.0, rng=4.0, color=(1.0, 0.74, 0.46), shadow=True):
        self.lights.append(dict(pos=Vector(pos), energy=energy, range=rng, color=color, shadow=shadow))

    def sparks(self, pos):
        """Platz für aufsteigende Funken (im Spiel ein Marker „SparkSpot“, LightSource lässt dort Funken sprühen)."""
        self.spark_spots.append(Vector(pos))

    def fire_tongue(self, base, height, width, lean=(0.0, 0.0), seed=0):
        """Feuerzunge für Kaminfeuer (seit Etappe 6f): unten breit und flach, wellig nach oben spitz zulaufend,
        leicht geneigt; Material „fire“ (im Spiel die bewegte Flamme mit stärkerem Lodern). Ursprung = Fuß."""
        if "fire" not in self.M:
            self.mat("fire", (1.0, 0.62, 0.22), grain="smooth", rough=0.4, vary=0.04, emit=6.5, emit_color=(1.0, 0.55, 0.2))
        rnd = random.Random(self.seed + seed)
        b = Body("Feuerzunge", self.M["fire"], self.coll, seed=self.seed + 950 + len(self.flames), vary=0.0)
        w, h = width * 1.2, height
        prof = [(0.0, 0.0), (w * 0.42, h * 0.04), (w * 0.5, h * 0.18), (w * 0.44, h * 0.36), (w * 0.3, h * 0.58),
                (w * 0.18, h * 0.76), (w * 0.07, h * 0.92), (0.0, h)]
        b.lathe(prof, (0, 0, 0), segs=12)
        o = b.build(smooth_angle=180)
        # flach (vorn/hinten schmaler) und mit der Spitze etwas zur Seite geneigt
        ph = rnd.uniform(0, 6)
        for v in o.data.vertices:
            t = max(v.co.z, 0.0) / h
            v.co.y *= 0.55
            v.co.x += lean[0] * h * t * t + math.sin(t * 5.0 + ph) * w * 0.06 * t
            v.co.y += lean[1] * h * t * t
        o.data.update()
        o.location = Vector(base)
        self.flames.append(o)
        return o

    def flame(self, base, size=0.022):
        """Kerzenflamme als eigenes Objekt, Ursprung am Docht (LightSource lässt sie wachsen/schrumpfen)."""
        if "flame" not in self.M:
            self.mat("flame", (1.0, 0.72, 0.32), grain="smooth", rough=0.4, vary=0.04, emit=6.0,
                     emit_color=(1.0, 0.66, 0.28))
        b = Body("Flamme", self.M["flame"], self.coll, seed=self.seed + 900 + len(self.flames), vary=0.02)
        h = size * 2.2
        b.lathe([(0.0, 0.0), (size * 0.32, h * 0.12), (size * 0.5, h * 0.35), (size * 0.38, h * 0.62),
                 (size * 0.14, h * 0.88), (0.0, h)], (0, 0, 0), segs=10)
        o = b.build(smooth_angle=180)
        o.location = Vector(base)
        self.flames.append(o)
        return o

    # --- Bauen ---

    def finish(self):
        """Alle Körper bauen und gemeinsam leicht verziehen (handgemacht)."""
        settled = []
        for b, does_settle in self.bodies:
            if not b.bm.verts:
                b.bm.free()
                continue
            o = b.build()
            self.objects.append(o)
            if does_settle:
                settled.append(o)
        settle(settled, self.seed, self.settle_amount)
        self.lower_seat()
        self.lower_table()
        self.scale_height()
        self.attach_feet()
        return self.objects

    def _compress(self, top, target, keep):
        """Staucht alles unter top - keep so, dass top auf target liegt (weicher Übergang SEAT_BLEND); darüber wird nur
        verschoben. Mit Kollision, Ablagen, Sitzen, Fächern, Lichtern, Katzenplätzen, Funken und E-Bereich."""
        k = (target - keep) / (top - keep)
        a = top - keep
        w = min(SEAT_BLEND, a * 0.5)

        def f(z):
            # unten gestaucht (Faktor k), oben unverändert; dazwischen ein weicher Übergang über 2·w – sonst entsteht auf
            # Polstern, die über diese Höhe reichen, eine sichtbare Knickkante
            if z <= a - w:
                return z * k
            if z >= a + w:
                return z - a * (1.0 - k)
            u = (z - (a - w)) / (2.0 * w)
            return z * k + (1.0 - k) * 2.0 * w * (u ** 3 - u ** 4 / 2.0)

        for o in self.objects:
            inv = o.matrix_world.inverted()
            for v in o.data.vertices:
                p = o.matrix_world @ v.co
                v.co = inv @ Vector((p.x, p.y, f(p.z)))
            o.data.update()

        def box(center, size):
            z0, z1 = f(center.z - size.z / 2.0), f(center.z + size.z / 2.0)
            return Vector((center.x, center.y, (z0 + z1) / 2.0)), Vector((size.x, size.y, z1 - z0))

        self.colliders = [box(c, s) + (t,) for c, s, t in self.colliders]
        self.surfaces = [(Vector((c.x, c.y, f(c.z))), size, h) for c, size, h in self.surfaces]
        self.seats = [(Vector((c.x, c.y, f(c.z))), t) for c, t in self.seats]
        self.rows = [(Vector((c.x, c.y, f(c.z))), w, h, d) for c, w, h, d in self.rows]
        for light in self.lights:
            light["pos"] = Vector((light["pos"].x, light["pos"].y, f(light["pos"].z)))
        self.cat_spots = [(Vector((c.x, c.y, f(c.z))), t) for c, t in self.cat_spots]
        self.spark_spots = [Vector((c.x, c.y, f(c.z))) for c in self.spark_spots]
        if self.interact:
            self.interact = box(Vector(self.interact[0]), Vector(self.interact[1]))

    def lower_table(self):
        """Tische in Chibi-Höhe (seit Etappe 8, einheitlich mit den Sitzmöbeln): alles unter der Platte wird gestaucht, die
        Platte selbst bleibt; Plattenhöhe nach Unterkategorie (TABLE_HEIGHTS) oder "top_height" in der Beschreibung."""
        if self.spec.get("category") != "table" or not self.surfaces or not self.spec.get("low_table", True):
            return
        target = self.spec.get("top_height", TABLE_HEIGHTS.get(self.spec.get("sub", "")))
        if target is None:
            return
        top = max(c.z for c, _size, _h in self.surfaces)
        if top <= target + 0.02:
            return
        self._compress(top, target, TABLE_KEEP)
        print("  Tischplatte von %.2f auf %.2f m gesenkt" % (top, target))

    def scale_height(self):
        """Gleichmäßig niedriger (z. B. die Theken seit Etappe 8: Platte 1,0 → 0,85 m, "z_scale" in der Beschreibung)."""
        k = self.spec.get("z_scale", 1.0)
        if abs(k - 1.0) < 1e-6:
            return
        for o in self.objects:
            inv = o.matrix_world.inverted()
            for v in o.data.vertices:
                p = o.matrix_world @ v.co
                v.co = inv @ Vector((p.x, p.y, p.z * k))
            o.data.update()
        self.colliders = [(Vector((c.x, c.y, c.z * k)), Vector((s.x, s.y, s.z * k)), t) for c, s, t in self.colliders]
        self.surfaces = [(Vector((c.x, c.y, c.z * k)), size, h * k) for c, size, h in self.surfaces]
        self.seats = [(Vector((c.x, c.y, c.z * k)), t) for c, t in self.seats]
        print("  Höhe auf %.0f %%" % (k * 100))

    def attach_feet(self):
        """Jedes Bein muss am Grundkörper befestigt sein (Wunsch der Entwicklerin, Testrunde 7b): Beine und Füße, die oben knapp
        unter dem Körper darüber enden (gerundete Polster an den Ecken, gestauchte Sitzmöbel), werden bis in ihn hinein
        verlängert. Ein Bein = Stück, das auf dem Boden steht und oben schmal endet; verlängert wird nur, wenn direkt darüber
        (bis LEG_REACH) ein großes Teil mit Unterseite liegt. Gilt für Sitzmöbel, Tische und Regale (spec "attach_feet")."""
        if not self.spec.get("attach_feet", self.spec.get("category") in ("seating", "table", "shelf")):
            return
        bpy.context.view_layer.update()
        trees = {}
        for o in self.objects:
            bm = bmesh.new()
            bm.from_mesh(o.data)
            bm.transform(o.matrix_world)
            dims = [max(v.co[a] for v in bm.verts) - min(v.co[a] for v in bm.verts) for a in (0, 1)] if bm.verts else [0, 0]
            trees[o.name] = (BVHTree.FromBMesh(bm), min(dims) > 0.15)
            bm.free()
        for o in self.objects:
            bm = bmesh.new()
            bm.from_mesh(o.data)
            bm.verts.ensure_lookup_table()
            mw, inv = o.matrix_world, o.matrix_world.inverted()
            changed = False
            for island in _islands(bm):
                pts = [mw @ v.co for v in island]
                zmin, zmax = min(p.z for p in pts), max(p.z for p in pts)
                if zmin > 0.01 or zmax - zmin < 0.02:
                    continue
                top = [p for p in pts if p.z > zmax - 0.012]
                if max(max(p.x for p in top) - min(p.x for p in top), max(p.y for p in top) - min(p.y for p in top)) > 0.11:
                    continue
                c = sum(top, Vector()) / len(top)
                start = Vector((c.x, c.y, zmax - 0.002))
                if _touches(start, trees, o.name):
                    continue
                gap = None
                for name, (tree, big) in trees.items():
                    if name == o.name or not big:
                        continue
                    hit = tree.ray_cast(start, Vector((0, 0, 1)), LEG_REACH)
                    if hit[0] is not None and hit[1].z < -0.2 and (gap is None or hit[3] < gap):
                        gap = hit[3]
                if gap is None:
                    continue
                scale = (zmax + gap + LEG_SINK) / zmax
                for v in island:
                    p = mw @ v.co
                    v.co = inv @ Vector((p.x, p.y, p.z * scale))
                changed = True
                print("  Bein bei (%.2f, %.2f) um %.1f cm bis in den Körper verlängert" % (c.x, c.y, (gap + LEG_SINK) * 100))
            if changed:
                bm.to_mesh(o.data)
                o.data.update()
            bm.free()

    def lower_seat(self):
        """Sitzmöbel in Chibi-Höhe (seit Testrunde 7b: die Sitze waren für die Figuren zu hoch). Alles unter der Sitzfläche
        (Beine, Sockel, Gestell) wird gestaucht, Sitz, Lehne und Kissen bleiben, wie sie sind – die Sitzfläche liegt dann auf
        SEAT_HEIGHT. Möbel ohne Sitzplatz und mit low_seat=False in der Beschreibung bleiben unverändert."""
        if not self.seats or not self.spec.get("low_seat", True):
            return
        top = max(pos.z for pos, _turn in self.seats)
        target = self.spec.get("seat_height", SEAT_HEIGHT)
        if top <= target + 0.02:
            return
        self._compress(top, target, SEAT_KEEP)
        print("  Sitz von %.2f auf %.2f m gesenkt" % (top, target))


# Beine verlängern (Kit.attach_feet): so weit darf der Körper über dem Bein liegen, so tief steckt es danach in ihm
LEG_REACH = 0.08
LEG_SINK = 0.008


def _islands(bm):
    """Zusammenhängende Stücke eines bmesh als Listen von Ecken."""
    seen = set()
    result = []
    for v in bm.verts:
        if v.index in seen:
            continue
        stack = [v]
        seen.add(v.index)
        group = []
        while stack:
            cur = stack.pop()
            group.append(cur)
            for e in cur.link_edges:
                nb = e.other_vert(cur)
                if nb.index not in seen:
                    seen.add(nb.index)
                    stack.append(nb)
        result.append(group)
    return result


def _touches(point, trees, own):
    """Steckt der Punkt in einem anderen Teil oder berührt er es (4 mm)?"""
    for name, (tree, _big) in trees.items():
        if name == own:
            continue
        hit = tree.find_nearest(point, 0.05)
        if hit[0] is not None and (hit[3] < 0.004 or (point - hit[0]).dot(hit[1]) < 0.0):
            return True
    return False


# Sitzhöhe der Sitzmöbel (m, Oberkante Sitz) – passend zu den Chibi-Figuren (Sitz-Animation 0,22–0,27 m, seit Testrunde 7b)
SEAT_HEIGHT = 0.3
SEAT_KEEP = 0.07
SEAT_BLEND = 0.04   # halbe Breite des weichen Übergangs zwischen gestaucht und unverändert (m)
# Tischplatten in Chibi-Höhe (seit Etappe 8) je Unterkategorie; TABLE_KEEP = so viel unter der Platte bleibt ungestaucht
TABLE_HEIGHTS = {"dining_table": 0.5, "desk": 0.5, "side_table": 0.3, "coffee_table": 0.3}
TABLE_KEEP = 0.06


def settle(objs, seed, amount=1.0):
    """Verzieht alle Teile gemeinsam: Neigung um Bruchteile eines Grads, ein paar Millimeter weiche
    Wellen – dieselbe Verschiebung an derselben Stelle, darum bleiben Teile verbunden."""
    if not objs or amount <= 0:
        return
    rnd = random.Random(seed)
    lean_x = math.radians(rnd.uniform(-0.6, 0.6)) * amount
    lean_y = math.radians(rnd.uniform(-0.5, 0.5)) * amount
    off = Vector((rnd.uniform(0, 50), rnd.uniform(0, 50), rnd.uniform(0, 50)))
    wave = 0.0022 * amount
    for o in objs:
        for v in o.data.vertices:
            p = o.matrix_world @ v.co
            d = Vector((p.z * lean_x, p.z * lean_y, 0.0)) + noise.noise_vector(p * 2.4 + off) * wave
            v.co = o.matrix_world.inverted() @ (p + d)
        o.data.update()


# --- Grundformen ---

def pillow(b, center, size, roundness=3.2, puff=0.0, sag=0.0, step=0.03, tint=None, turn=0.0, matrix=None):
    """Kissen, Polster, Matratze: ein fein unterteilter Kasten, der auf ein Superellipsoid gelegt wird
    (roundness 2 = Kugel, groß = fast Kasten). puff wölbt Ober- und Unterseite in der Mitte, sag lässt
    die Mitte etwas einsinken (benutzt)."""
    sx, sy, sz = size
    # Gitter in echter Größe (je Richtung so fein wie step, aber mindestens zwei Abschnitte – sonst
    # wird ein flaches Kissen an den Rändern zu klein), dann auf das Superellipsoid gelegt
    counts = [max(2, int(round(d / step))) for d in (sx, sy, sz)]
    faces, verts = _grid_box(b, (sx, sy, sz), counts, tint)
    m = Matrix.Translation(Vector(center)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
    if matrix is not None:
        m = matrix @ m
    n = roundness
    for v in verts:
        q = Vector((v.co.x / (sx / 2), v.co.y / (sy / 2), v.co.z / (sz / 2)))
        r = (abs(q.x) ** n + abs(q.y) ** n + abs(q.z) ** n) ** (1.0 / n)
        q /= max(r, 1e-6)
        bulge = (1 - q.x * q.x) * (1 - q.y * q.y)
        z = q.z * sz / 2 + (puff * bulge * (1 if q.z > 0 else -0.6)) - (sag * bulge if q.z > 0 else 0.0)
        v.co = m @ Vector((q.x * sx / 2, q.y * sy / 2, z))
    return faces


def pillow_front(center, size, roundness, x, z, side=-1, min_depth=0.88):
    """y der Vorder- (side=-1) bzw. Rückseite eines Kissens (pillow, ohne Drehung) an der Stelle x, z – für kleine Teile,
    die genau auf der Polsterfläche sitzen sollen (Ziernägel). None, wo die Fläche schon stark nach hinten weicht
    (weniger als min_depth der halben Tiefe) – dort säßen sie schräg oder in der Luft."""
    qx = abs((x - center[0]) / (size[0] / 2.0))
    qz = abs((z - center[2]) / (size[2] / 2.0))
    rest = 1.0 - qx ** roundness - qz ** roundness
    if rest <= 0.0:
        return None
    depth = rest ** (1.0 / roundness)
    if depth < min_depth:
        return None
    return center[1] + side * size[1] / 2.0 * depth


def _grid_box(b, size, counts, tint=None):
    """Geschlossener Kasten um den Ursprung mit eigener Unterteilung je Richtung."""
    sx, sy, sz = size
    nx, ny, nz = counts
    idx = {}
    bm = b.bm

    def v(i, j, k):
        key = (i, j, k)
        if key not in idx:
            idx[key] = bm.verts.new(((i / nx - 0.5) * sx, (j / ny - 0.5) * sy, (k / nz - 0.5) * sz))
        return idx[key]
    faces = []
    for j in range(ny):
        for k in range(nz):
            faces.append(bm.faces.new((v(0, j, k), v(0, j + 1, k), v(0, j + 1, k + 1), v(0, j, k + 1))))
            faces.append(bm.faces.new((v(nx, j, k), v(nx, j, k + 1), v(nx, j + 1, k + 1), v(nx, j + 1, k))))
    for i in range(nx):
        for k in range(nz):
            faces.append(bm.faces.new((v(i, 0, k), v(i, 0, k + 1), v(i + 1, 0, k + 1), v(i + 1, 0, k))))
            faces.append(bm.faces.new((v(i, ny, k), v(i + 1, ny, k), v(i + 1, ny, k + 1), v(i, ny, k + 1))))
    for i in range(nx):
        for j in range(ny):
            faces.append(bm.faces.new((v(i, j, 0), v(i + 1, j, 0), v(i + 1, j + 1, 0), v(i, j + 1, 0))))
            faces.append(bm.faces.new((v(i, j, nz), v(i, j + 1, nz), v(i + 1, j + 1, nz), v(i + 1, j, nz))))
    verts = list(idx.values())
    b._finish_island(verts, faces, tint)
    return faces, verts


def piping(b, center, size, z_level, r=0.006, turn=0.0, roundness=3.2, n=48, matrix=None):
    """Keder (Paspel) rund um ein Kissen (pillow) auf Höhe z_level (m über/unter der Mitte). Mit
    size = (x, y, z) liegt er genau auf der gerundeten Kissenkante (Querschnitt auf dieser Höhe)."""
    shrink = 1.0
    if len(size) > 2:
        t = min(0.999, abs(2.0 * z_level / size[2]))
        shrink = (1.0 - t ** roundness) ** (1.0 / roundness)
    sx, sy = size[0] / 2 * shrink, size[1] / 2 * shrink
    pts = []
    for k in range(n + 1):
        a = 2 * math.pi * k / n
        c, s = math.cos(a), math.sin(a)
        rad = (abs(c) ** roundness + abs(s) ** roundness) ** (-1.0 / roundness)
        pts.append((c * rad * sx * 1.002, s * rad * sy * 1.002))
    m = Matrix.Translation(Vector(center)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
    if matrix is not None:
        m = matrix @ m
    path = [m @ Vector((x, y, z_level)) for x, y in pts]
    return b.tube(path, r, segs=6)


def button(b, pos, r=0.009, normal=(0, 0, 1)):
    """Polsterknopf: flache, runde Linse."""
    nrm = Vector(normal).normalized()
    rot = nrm.to_track_quat("Z", "Y").to_matrix().to_4x4()
    m = Matrix.Translation(Vector(pos)) @ rot
    prof = [(0.0, -r * 0.2), (r * 0.9, -r * 0.15), (r, r * 0.05), (r * 0.7, r * 0.35), (0.0, r * 0.45)]
    faces = b.lathe(prof, (0, 0, 0), segs=10)
    for v in {v for f in faces for v in f.verts}:
        v.co = m @ v.co
    return faces


def sphere(b, center, r, segs=24, rings=12, squash=1.0):
    """Kugel als Drehkörper (z. B. Globus, Lampenglas). squash < 1 = flacher."""
    prof = [(math.sin(math.pi * i / rings) * r, (-math.cos(math.pi * i / rings) * r) * squash) for i in range(rings + 1)]
    prof[0] = (0.0, prof[0][1])
    prof[-1] = (0.0, prof[-1][1])
    return b.lathe(prof, center, segs=segs)


def patch(b, pos, normal, r, h, rnd, wobble=0.3, segs=18):
    """Flache, unregelmäßige Linse auf einer Fläche (Kontinent auf dem Globus, Fleck, Siegel):
    Umriss mit welligem Rand, Mitte etwas dicker, zeigt nach normal."""
    nrm = Vector(normal).normalized()
    rot = nrm.to_track_quat("Z", "Y").to_matrix().to_4x4()
    m = Matrix.Translation(Vector(pos)) @ rot
    phases = [rnd.uniform(0, 2 * math.pi) for _ in range(3)]
    bm = b.bm
    rim_top, rim_bot = [], []
    for k in range(segs):
        a = 2 * math.pi * k / segs
        rr = r * (1 + wobble * 0.5 * (math.sin(2 * a + phases[0]) * 0.6 + math.sin(3 * a + phases[1]) * 0.4 + math.sin(5 * a + phases[2]) * 0.25))
        rim_top.append(bm.verts.new(m @ Vector((math.cos(a) * rr, math.sin(a) * rr, h * 0.5))))
        rim_bot.append(bm.verts.new(m @ Vector((math.cos(a) * rr, math.sin(a) * rr, -h * 0.5))))
    top = bm.verts.new(m @ Vector((0, 0, h)))
    bot = bm.verts.new(m @ Vector((0, 0, -h)))
    faces = []
    for k in range(segs):
        k1 = (k + 1) % segs
        faces.append(bm.faces.new((rim_top[k], rim_top[k1], top)))
        faces.append(bm.faces.new((rim_bot[k1], rim_bot[k], bot)))
        faces.append(bm.faces.new((rim_bot[k], rim_bot[k1], rim_top[k1], rim_top[k])))
    b._finish_island(rim_top + rim_bot + [top, bot], faces)
    return faces


def ring(b, center, radius, r, matrix=None, n=40, segs=6):
    """Geschlossener Ring (Röhre im Kreis) in der xy-Ebene von matrix um center."""
    m = matrix if matrix is not None else Matrix.Identity(4)
    c = Vector(center)
    pts = [c + m.to_3x3() @ Vector((math.cos(2 * math.pi * k / n) * radius, math.sin(2 * math.pi * k / n) * radius, 0)) for k in range(n + 1)]
    return b.tube(pts, r, segs=segs)


def curved_leg(b, top, foot, r_top, r_foot, bow=0.05, outward=(0, 0, 0)):
    """Geschwungenes Bein (Dreibein, Stuhl): von top nach foot mit sanftem Bogen nach außen."""
    t, f = Vector(top), Vector(foot)
    out = Vector(outward)
    mid = t.lerp(f, 0.5) + out * bow
    tail = out * bow * 0.4
    tail.z = min(tail.z, 0.0)   # der Fuß bleibt auf dem Boden (vorher hob ein Bogen nach oben ihn um 1 cm an)
    pts = [t, t.lerp(mid, 0.6), mid, mid.lerp(f, 0.6), f + tail]
    return b.tube(pts, lambda u: r_top + (r_foot - r_top) * u, segs=10, smooth=2, round_ends=True)


def turned_leg(b, base, height, r, style="baluster", segs=14, flip=False):
    """Gedrechseltes Bein (Drehkörper). style: baluster (bauchig mit Ringen), taper (schlank
    zulaufend), bun (kurzer Kugelfuß), spindle (Spindel mit Perlen)."""
    h = height
    if style == "taper":
        prof = [(0.0, 0.0), (r * 0.55, 0.0), (r * 0.62, h * 0.04), (r * 0.8, h * 0.6), (r * 1.0, h * 0.97), (r * 0.9, h), (0.0, h)]
    elif style == "bun":
        prof = [(0.0, 0.0), (r * 0.6, 0.0), (r * 1.0, h * 0.35), (r * 0.95, h * 0.7), (r * 0.7, h * 0.92), (r * 0.75, h), (0.0, h)]
    elif style == "spindle":
        prof = [(0.0, 0.0), (r * 0.7, 0.0), (r * 0.75, h * 0.08), (r * 0.55, h * 0.14), (r * 0.9, h * 0.22),
                (r * 0.6, h * 0.3), (r * 0.62, h * 0.7), (r * 0.95, h * 0.78), (r * 0.6, h * 0.86), (r, h * 0.92), (r, h), (0.0, h)]
    else:
        prof = [(0.0, 0.0), (r * 0.7, 0.0), (r * 0.8, h * 0.05), (r * 0.6, h * 0.12), (r * 1.1, h * 0.35),
                (r * 0.75, h * 0.62), (r * 0.6, h * 0.7), (r * 0.95, h * 0.78), (r * 0.7, h * 0.84), (r, h * 0.9), (r, h), (0.0, h)]
    if flip:
        prof = [(x, h - z) for x, z in reversed(prof)]
    return b.lathe(prof, base, segs=segs, dent=0.0008)


def tapered_leg(b, top, bottom, r_top, r_bottom, segs=10, splay=None):
    """Schlankes, rundes Bein von top nach bottom (zulaufend)."""
    return b.tube([Vector(top), Vector(bottom)], lambda t: r_top + (r_bottom - r_top) * t, segs=segs, round_ends=True)


def knob(b, pos, r=0.012, normal=(0, -1, 0)):
    """Runder Möbelknauf (zeigt nach normal, Standard: nach vorn)."""
    nrm = Vector(normal).normalized()
    rot = nrm.to_track_quat("Z", "Y").to_matrix().to_4x4()
    prof = [(0.0, -0.002), (r * 0.35, -0.002), (r * 0.35, r * 0.5), (r * 0.9, r * 0.8), (r, r * 1.15), (r * 0.7, r * 1.5), (0.0, r * 1.6)]
    faces = b.lathe(prof, (0, 0, 0), segs=12)
    m = Matrix.Translation(Vector(pos)) @ rot
    for v in {v for f in faces for v in f.verts}:
        v.co = m @ v.co
    return faces


def bar_handle(b, center, width, r=0.005, depth=0.022, normal_y=-1):
    """Bügelgriff (Schublade, Truhe): flacher Bogen vor der Fläche."""
    c = Vector(center)
    pts = [c + Vector((-width / 2, 0, 0)), c + Vector((-width / 2, normal_y * depth, 0)),
           c + Vector((width / 2, normal_y * depth, 0)), c + Vector((width / 2, 0, 0))]
    return b.tube(pts, r, segs=7, smooth=2, round_ends=True)


def book(cover, pages, pos, size, turn=0.0, tint=None, tilt=0.0):
    """Ein Buch: Einband (cover) und Buchblock (pages) als eigene Körper. size = (Dicke x, Tiefe y,
    Höhe z) – steht aufrecht, Rücken nach vorn (-y). tilt = gekippt (Grad, um y)."""
    t, d, h = size
    m = Matrix.Translation(Vector(pos)) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ \
        Matrix.Rotation(math.radians(tilt), 4, "Y") @ Matrix.Translation((0, 0, h / 2))
    cover.box((0, 0, 0), (t, d, h), step=0.5, dent=0.0008, tint=lin(tint) if tint else None, matrix=m)
    pages.box((0, d * 0.035, 0), (t * 0.84, d * 0.95, h * 0.94), step=0.5, dent=0.0, matrix=m @ Matrix.Translation((0, 0.0025, 0)))


def book_row(kit, cover_slot, pages_slot, start, length, max_h=0.26, depth=0.17, lean_last=True, palette=None, seed=0):
    """Eine Reihe Bücher von start nach +x (aufrecht, Rücken vorn), zuletzt eins angelehnt."""
    rnd = random.Random(kit.seed + seed)
    cover = kit.part("Buchdeckel", cover_slot, bevel=0.0015, vary=0.0)
    pages = kit.part("Buchseiten", pages_slot, bevel=0.0008, vary=0.02)
    palette = palette or [(0.55, 0.18, 0.16), (0.16, 0.3, 0.22), (0.2, 0.24, 0.38), (0.5, 0.36, 0.2), (0.62, 0.52, 0.32)]
    x = 0.0
    s = Vector(start)
    while True:
        t = rnd.uniform(0.022, 0.045)
        if x + t > length:
            break
        h = rnd.uniform(0.72, 1.0) * max_h
        col = palette[rnd.randrange(len(palette))]
        tint = tuple(c * rnd.uniform(0.85, 1.12) for c in col)
        book(cover, pages, s + Vector((x + t / 2, 0, 0)), (t, depth * rnd.uniform(0.85, 1.0), h), tint=tint)
        x += t + 0.0015
    if lean_last and x + 0.06 < length:
        t, h = 0.03, max_h * 0.9
        tilt = 18.0
        dx = math.sin(math.radians(tilt)) * h / 2
        book(cover, pages, s + Vector((x + t / 2 + dx, 0, 0.0)), (t, depth * 0.9, h), tilt=tilt,
             tint=tuple(c * 1.05 for c in palette[0]))


def firebox(kit, half, z0, z1, y_front, y_back, back_half):
    """Brennkammer eines Kamins (seit Etappe 6f): Rückwand und schräge Seitenwände aus Schamottziegeln, Boden
    aus Ziegeln – unten glüht der Stein im Feuerschein warm (leuchtet nur, solange das Feuer brennt), oben ist er
    verrußt. half = halbe Breite der Öffnung vorn, back_half = hinten (Seitenwände laufen schräg zusammen),
    z0/z1 = Boden/Oberkante, y_front/y_back = vorn/hinten (Blender: -y = vorn)."""
    mortar = (0.24, 0.19, 0.16)
    kit.mat("firebrick", (0.5, 0.29, 0.2), grain="brick", rough=0.95, vary=0.1, color2=mortar)
    kit.mat("firebrick_glow", (0.6, 0.33, 0.21), grain="brick", rough=0.95, vary=0.1, color2=mortar, emit=0.55,
            emit_color=(1.0, 0.42, 0.16))
    kit.mat("firebrick_soot", (0.2, 0.15, 0.12), grain="brick", rough=0.95, vary=0.08, color2=(0.12, 0.1, 0.09))
    t = 0.03
    glow_top = z0 + (z1 - z0) * 0.38
    soot_from = z0 + (z1 - z0) * 0.7

    def wall(part, a, b2, za, zb):
        # senkrechte Platte von a nach b2 (x, y), Höhe za..zb, Dicke t nach außen (vom Feuer weg)
        ax, ay = a
        bx, by = b2
        length = math.hypot(bx - ax, by - ay)
        X = Vector((bx - ax, by - ay, 0.0)) / length
        Y = Vector((0.0, 0.0, 1.0))
        Z = X.cross(Y)
        m = Matrix((X.to_4d(), Y.to_4d(), Z.to_4d(), (0, 0, 0, 1))).transposed()
        m.translation = Vector((ax, ay, 0.0))
        part.slab([(0.0, za), (length, za), (length, zb), (0.0, zb)], t, m, dent=0.0)
    back = ((back_half, y_back), (-back_half, y_back))
    left = ((-back_half, y_back), (-half, y_front))
    right = ((half, y_front), (back_half, y_back))
    for slot, za, zb in (("firebrick_glow", z0, glow_top), ("firebrick", glow_top, soot_from), ("firebrick_soot", soot_from, z1)):
        part = kit.part("Brennkammer", slot, bevel=0.0, settle=False)
        for a, b2 in (back, left, right):
            wall(part, a, b2, za, zb)
    floor = kit.part("Brennkammer Boden", "firebrick", bevel=0.0, settle=False)
    floor.slab([(-half, y_front), (half, y_front), (back_half, y_back), (-back_half, y_back)], 0.02,
               Matrix.Translation((0, 0, z0 + 0.004 - 0.02)), dent=0.0)


def fire(kit, base, width=0.5):
    """Kaminfeuer (seit Etappe 6d, in 6f lodernder): eiserner Rost, Holzscheite kreuz und quer, darunter ein Bett
    aus Glut, an den Scheiten glimmende Stellen, darüber viele Feuerzungen in verschiedener Größe (Material
    „fire“, im Spiel bewegt), Funken (Marker) und warmes Licht, das die Brennkammer anleuchtet.
    base = Mitte auf dem Boden des Feuerraums (Blender: -y = vorn)."""
    bx, by, bz = base
    rnd = random.Random(kit.seed + 77)
    kit.mat("iron", (0.13, 0.12, 0.11), grain="smooth", rough=0.6, metal=0.4, vary=0.03)
    kit.mat("logs", (0.36, 0.24, 0.15), grain="wood", rough=0.9, vary=0.1)
    kit.mat("char", (0.1, 0.08, 0.07), grain="wood", rough=0.95, vary=0.08)
    kit.mat("embers", (1.0, 0.42, 0.14), grain="smooth", rough=0.6, vary=0.15, emit=3.0, emit_color=(1.0, 0.36, 0.1))
    grate = kit.part("Rost", "iron", bevel=0.0)
    hw = width / 2
    for x in (-hw * 0.8, hw * 0.8):
        grate.tube([(bx + x, by - 0.12, bz), (bx + x, by - 0.12, bz + 0.06), (bx + x, by + 0.1, bz + 0.06), (bx + x, by + 0.1, bz)],
                   0.008, segs=6, round_ends=True)
    for k in range(5):
        y = by - 0.1 + 0.05 * k
        grate.tube([(bx - hw * 0.82, y, bz + 0.06), (bx + hw * 0.82, y, bz + 0.06)], 0.006, segs=6, round_ends=True)
    top = bz + 0.066
    # Glutbett auf dem Rost (flache, unregelmäßige Brocken)
    glow = kit.part("Glut", "embers", bevel=0.0)
    for k in range(14):
        x = rnd.uniform(-hw * 0.75, hw * 0.75)
        y = rnd.uniform(-0.08, 0.08)
        glow.blob((bx + x, by + y, top + 0.008), rnd.uniform(0.018, 0.034), subdiv=1, lump=0.3, scale=(1.4, 1.0, 0.45))
    # Holzscheite: zwei unten quer, zwei darüber schräg aneinandergelehnt (wie ein kleines Zelt)
    logs = kit.part("Holzscheite", "logs", bevel=0.006)
    char = kit.part("Holzscheite verkohlt", "char", bevel=0.004)
    pieces = [((-hw * 0.78, -0.05, 0.0), (hw * 0.78, -0.02, 0.0), 0.04), ((-hw * 0.72, 0.08, 0.0), (hw * 0.72, 0.06, 0.0), 0.038),
              ((-hw * 0.55, 0.04, 0.03), (hw * 0.05, -0.01, 0.14), 0.034), ((hw * 0.55, 0.05, 0.03), (-hw * 0.05, 0.0, 0.14), 0.032)]
    for (a, b2, r) in pieces:
        pa = Vector((bx + a[0], by + a[1], top + r + a[2]))
        pb = Vector((bx + b2[0], by + b2[1], top + r + b2[2]))
        logs.tube([pa, pb], r, segs=10, round_ends=True)
        # verkohltes Ende (etwas dicker als die Rinde) und eine glimmende Stelle unten am Scheit
        char.tube([pb, pb.lerp(pa, 0.14)], r * 1.04, segs=10, round_ends=True)
        mid = pa.lerp(pb, 0.55)
        glow.blob((mid.x, mid.y, mid.z - r * 0.55), r * 0.62, subdiv=1, lump=0.2, scale=(1.6, 1.0, 0.6))
    # Feuerzungen: in der Mitte groß, außen kleiner; jede leicht anders geneigt (im Spiel eigener Takt)
    tongues = [(0.0, 0.01, 0.34, 0.11), (-0.09, -0.01, 0.26, 0.09), (0.1, 0.02, 0.28, 0.09), (-0.04, 0.05, 0.22, 0.08),
               (0.05, -0.04, 0.2, 0.08), (-0.17, 0.03, 0.16, 0.07), (0.18, 0.0, 0.17, 0.07), (0.0, -0.06, 0.15, 0.07),
               (-0.12, 0.07, 0.13, 0.06), (0.13, 0.07, 0.12, 0.06)]
    scale = width / 0.5
    for k, (x, y, h, w) in enumerate(tongues):
        lean = (rnd.uniform(-0.12, 0.12) - x * 0.6, rnd.uniform(-0.06, 0.06))
        kit.fire_tongue((bx + x * scale, by + y, top + 0.05), h * (0.85 + 0.15 * scale), w * scale, lean=lean, seed=k * 13)
    kit.sparks((bx, by, top + 0.25))
    kit.light_kind = "flame"
    kit.light((bx, by - 0.05, bz + 0.3), energy=1.8, rng=6.5, color=(1.0, 0.6, 0.3), shadow=True)


def candle(kit, wax_slot, base, height, radius, drips=5, flame=True, segs=14):
    """Kerze mit unregelmäßigem Rand, herablaufenden Wachstropfen, Docht und Flamme."""
    rnd = random.Random(kit.seed + int(height * 1000) + int(base[0] * 997))
    b = kit.part("Kerze", wax_slot, bevel=0.0, vary=0.03)
    h, r = height, radius
    prof = [(0.0, 0.0), (r, 0.0), (r * 1.01, h * 0.5), (r * 0.99, h * 0.96), (r * 0.8, h), (r * 0.3, h * 0.985), (0.0, h * 0.99)]
    b.lathe(prof, base, segs=segs, dent=r * 0.03)
    c = Vector(base)
    for k in range(drips):
        a = rnd.uniform(0, 2 * math.pi)
        length = rnd.uniform(0.15, 0.55) * h
        top = c + Vector((math.cos(a) * r * 0.96, math.sin(a) * r * 0.96, h * 0.995))
        out = Vector((math.cos(a), math.sin(a), 0))
        pts = [top + out * r * 0.04, top - Vector((0, 0, length * 0.5)) + out * r * 0.07, top - Vector((0, 0, length)) + out * r * 0.06]
        b.tube(pts, lambda t, rr=r: rr * (0.12 - 0.04 * t), segs=6, smooth=1, round_ends=True)
        b.blob(pts[-1], r * 0.12, subdiv=1, lump=0.1, scale=(1, 1, 1.25))
    wick = kit.part("Docht", "wick" if "wick" in kit.M else _wick(kit), bevel=0.0)
    wick.tube([c + Vector((0, 0, h * 0.97)), c + Vector((0.001, 0, h + 0.012))], 0.0018, segs=5)
    if flame:
        kit.flame(c + Vector((0.0015, 0, h + 0.008)), size=max(0.014, r * 0.5))
    return h


def _wick(kit):
    kit.mat("wick", (0.12, 0.1, 0.08), grain="smooth", rough=0.9, vary=0.02)
    return "wick"


# --- Lichterketten (seit der Design-Runde „22 Verbesserungen“) ---

def sag_path(a, b, sag, n=16):
    """Durchhängendes Kabel von a nach b (Parabel, kaum anders als eine echte Kettenlinie), n Abschnitte."""
    a, b = Vector(a), Vector(b)
    return [a.lerp(b, i / n) - Vector((0, 0, sag * 4 * (i / n) * (1 - i / n))) for i in range(n + 1)]


def points_along(points, spacing, margin):
    """Punkte im Abstand spacing entlang einer Bahn, ohne margin am Anfang und am Ende."""
    pts = [Vector(p) for p in points]
    lengths = [0.0]
    for a, b in zip(pts, pts[1:]):
        lengths.append(lengths[-1] + (b - a).length)
    total = lengths[-1]
    usable = total - 2 * margin
    if usable <= 0:
        return []
    count = int(usable / spacing) + 1
    start = margin + (usable - (count - 1) * spacing) / 2
    out = []
    seg = 0
    for i in range(count):
        d = start + i * spacing
        while seg < len(pts) - 2 and lengths[seg + 1] < d:
            seg += 1
        t = (d - lengths[seg]) / max(lengths[seg + 1] - lengths[seg], 1e-9)
        out.append(pts[seg].lerp(pts[seg + 1], t))
    return out


def hang_bulbs(kit, points, spacing, size="micro", cable="cable", bulb="bulb", margin=0.04, cable_radius=0.0018):
    """Birnchen an einem Kabel (Bahn points), im Abstand spacing, hängend nach unten: je eine Fassung im Material cable, die das
    Kabel oben umfasst, darunter das leuchtende Birnchen (Material bulb; LightSource lässt es leuchten). size: "micro" (kleine
    Tropfen, Lichterkette drinnen), "globe" (runde Kugeln, Feston draußen) oder "seed" (winzige Lichtpunkte direkt auf dem Draht,
    ohne Fassung). Liefert die Mittelpunkte der Birnchen."""
    socket = kit.part("Fassungen", cable, bevel=0.0, vary=0.02) if size != "seed" else None
    glow = kit.part("Birnchen", bulb, bevel=0.0, vary=0.01)
    centers = []
    for p in points_along(points, spacing, margin):
        if size == "seed":
            glow.blob(p, 0.0032, subdiv=1, lump=0.05)
            centers.append(p)
            continue
        if size == "globe":
            sh, sr, gr = 0.03, 0.0075, 0.024
        else:
            sh, sr, gr = 0.012, 0.0045, 0.0065
        top = p + Vector((0, 0, cable_radius * 0.4))
        socket.lathe([(0.0, -sh), (sr, -sh), (sr * 1.08, -sh * 0.35), (sr * 0.7, 0.0), (0.0, cable_radius * 0.2)], top, segs=10)
        # Birnchen: oben ein Hals, der 1 mm in der Fassung steckt
        neck = top + Vector((0, 0, -sh + 0.001))
        if size == "globe":
            prof = [(0.0, -2 * gr - 0.004)]
            for k in range(1, 10):
                a = -math.pi / 2 + math.pi * 0.9 * k / 9
                prof.append((gr * math.cos(a), -gr - 0.004 + gr * math.sin(a)))
            prof += [(sr * 0.75, -0.002), (sr * 0.7, 0.0), (0.0, 0.0002)]
            centers.append(neck + Vector((0, 0, -gr - 0.004)))
        else:
            prof = [(0.0, -0.02), (gr * 0.6, -0.0185), (gr, -0.014), (gr * 0.95, -0.008), (sr * 0.85, -0.003), (sr * 0.75, 0.0),
                    (0.0, 0.0002)]
            centers.append(neck + Vector((0, 0, -0.011)))
        glow.lathe(prof, neck, segs=12 if size == "globe" else 8)
    return centers


def fairy_mats(kit, cable=(0.2, 0.3, 0.22), bulb_glow=4.0, cable_metal=0.0):
    """Materialien der Lichterketten: Kabel (Farbvarianten) und warm leuchtende Birnchen."""
    kit.mat("cable", cable, grain="smooth", rough=0.5 if cable_metal == 0 else 0.35, metal=cable_metal, vary=0.03)
    kit.mat("bulb", (1.0, 0.93, 0.78), grain="smooth", rough=0.3, vary=0.0, emit=bulb_glow, emit_color=(1.0, 0.76, 0.44))


def shade(b, base, r_bottom, r_top, height, kind="pleat", segs=40, wall=0.004):
    """Lampenschirm als Röhre mit Wandstärke (offen oben und unten). kind: pleat (Falten), drum
    (gerade), dome (Kuppel, oben geschlossen mit Loch), bell (geschwungen), scallop (gewellter Saum)."""
    h = height
    if kind == "dome":
        outer = [(r_bottom, 0.0), (r_bottom * 0.98, h * 0.25), (r_bottom * 0.85, h * 0.6), (r_bottom * 0.55, h * 0.88), (r_top, h)]
    elif kind == "bell":
        outer = [(r_bottom, 0.0), (r_bottom * 0.92, h * 0.15), (r_top + (r_bottom - r_top) * 0.45, h * 0.55), (r_top, h)]
    else:
        outer = [(r_bottom, 0.0), (r_top + (r_bottom - r_top) * 0.5, h * 0.5), (r_top, h)]
    inner = [(max(r - wall, 0.002), z) for r, z in reversed(outer)]
    prof = outer + inner
    waves = 0
    wave = 0.0
    if kind == "pleat":
        waves, wave = 28, 0.035
    elif kind == "scallop":
        waves, wave = 10, 0.02
    return b.lathe(prof + [prof[0]], base, segs=segs, wave=wave, waves=waves)


def arc_shell(b, matrix, length, radius, wall, a0, a1, seg_a=20, seg_l=10):
    """Gebogene Schale mit Wandstärke (z. B. Schirm der Bankerlampe): ein Stück Röhre um die lokale
    x-Achse von Winkel a0 bis a1 (Grad, 0 = nach -y vorn, 90 = oben), Länge entlang x."""
    bm = b.bm
    outer, inner = [], []
    for i in range(seg_l + 1):
        x = -length / 2 + length * i / seg_l
        row_o, row_i = [], []
        for j in range(seg_a + 1):
            a = math.radians(a0 + (a1 - a0) * j / seg_a)
            d = Vector((0, -math.cos(a), math.sin(a)))
            row_o.append(bm.verts.new(matrix @ (Vector((x, 0, 0)) + d * radius)))
            row_i.append(bm.verts.new(matrix @ (Vector((x, 0, 0)) + d * (radius - wall))))
        outer.append(row_o)
        inner.append(row_i)
    faces = []
    for i in range(seg_l):
        for j in range(seg_a):
            faces.append(bm.faces.new((outer[i][j], outer[i + 1][j], outer[i + 1][j + 1], outer[i][j + 1])))
            faces.append(bm.faces.new((inner[i][j + 1], inner[i + 1][j + 1], inner[i + 1][j], inner[i][j])))
    for i in range(seg_l):
        for j in (0, seg_a):
            faces.append(bm.faces.new((outer[i][j], inner[i][j], inner[i + 1][j], outer[i + 1][j])))
    for i in (0, seg_l):
        for j in range(seg_a):
            faces.append(bm.faces.new((outer[i][j], outer[i][j + 1], inner[i][j + 1], inner[i][j])))
    b._finish_island([v for r in outer + inner for v in r], faces)
    return faces


def pot(kit, base, radius, height, style="classic", slot="pot", soil=True, segs=None, feet=False, handle=True):
    """Blumentopf als Körper mit Wandstärke und Rand, innen Erde. Liefert die Höhe der Erde
    (Pflanzen setzen dort an) und den Innenradius. style: classic (Terrakotta mit Wulst), cylinder
    (gerade, weich gerundet), bowl (bauchig), urn (Fuß und Bauch), tub (Kübel mit Ringen),
    bucket (Emaille-/Zinkeimer mit Henkel; handle=False: ohne Henkel), basket (geflochtener Korb)."""
    r, h = radius, height
    b = kit.part("Topf", slot, bevel=0.003, vary=0.04)
    wall = max(0.006, r * 0.08)
    if style == "cylinder":
        outside = [(0.0, 0.0), (r * 0.96, 0.0), (r, h * 0.05), (r, h * 0.97), (r * 0.97, h)]
        rim_in = r - wall
    elif style == "bowl":
        outside = [(0.0, 0.0), (r * 0.55, 0.0), (r * 0.9, h * 0.35), (r * 1.0, h * 0.75), (r * 0.98, h * 0.95), (r * 0.95, h)]
        rim_in = r * 0.95 - wall
    elif style == "urn":
        outside = [(0.0, 0.0), (r * 0.55, 0.0), (r * 0.56, h * 0.08), (r * 0.36, h * 0.14), (r * 0.38, h * 0.22),
                   (r * 0.9, h * 0.55), (r * 0.98, h * 0.82), (r * 1.08, h * 0.92), (r * 1.1, h * 0.97), (r * 1.04, h)]
        rim_in = r * 1.04 - wall
    elif style == "tub":
        outside = [(0.0, 0.0), (r * 0.86, 0.0), (r * 0.95, h * 0.5), (r, h * 0.95), (r * 0.98, h)]
        rim_in = r * 0.98 - wall
    elif style == "bucket":
        outside = [(0.0, 0.0), (r * 0.8, 0.0), (r * 0.82, h * 0.03), (r * 0.98, h * 0.94), (r * 1.03, h * 0.97), (r * 1.0, h)]
        rim_in = r - wall * 0.7
    else:  # classic
        outside = [(0.0, 0.0), (r * 0.72, 0.0), (r * 0.9, h * 0.8), (r * 1.06, h * 0.84), (r * 1.08, h * 0.93), (r * 1.04, h)]
        rim_in = r * 1.04 - wall * 1.2
    inside = [(rim_in, h - 0.003), (outside[-2][0] - wall, h * 0.8), (outside[1][0] - wall, wall), (0.0, wall)]
    segs = segs or (32 if r >= 0.12 else 24 if r >= 0.07 else 18)
    b.lathe(outside + inside, base, segs=segs, dent=0.002)
    c = Vector(base)
    if style == "tub":
        for zz in (h * 0.2, h * 0.72):
            rr = r * (0.88 + 0.1 * zz / h)
            b.lathe([(0.0, 0.0), (rr + 0.004, 0.0), (rr + 0.008, 0.007), (rr + 0.004, 0.014), (0.0, 0.014)],
                    c + Vector((0, 0, zz)), segs=segs)
    if style == "bucket" and handle:
        hb = kit.part("Henkel", slot if slot.startswith("metal") else "metal", bevel=0.0)
        if "metal" not in kit.M:
            kit.mat("metal", (0.6, 0.6, 0.58), grain="smooth", rough=0.5, metal=0.5)
        top = c + Vector((0, 0, h * 0.9))
        pts = [top + Vector((-r * 1.02, 0, 0)), top + Vector((-r * 0.7, 0, r * 0.7)), top + Vector((0, 0, r * 0.95)),
               top + Vector((r * 0.7, 0, r * 0.7)), top + Vector((r * 1.02, 0, 0))]
        hb.tube(pts, 0.0028, segs=6, smooth=2, round_ends=True)
    if feet:
        for k in range(3):
            a = 2 * math.pi * k / 3 + 0.5
            b.blob(c + Vector((math.cos(a) * r * 0.62, math.sin(a) * r * 0.62, 0.006)), r * 0.12, subdiv=1, lump=0.05, scale=(1, 1, 0.6))
    soil_z = h * 0.86
    if soil:
        if "soil" not in kit.M:
            kit.mat("soil", (0.25, 0.17, 0.11), grain="stone", rough=0.95, vary=0.12, bump=0.4)
        e = kit.part("Erde", "soil", bevel=0.0, vary=0.08, settle=False)
        sr = rim_in - 0.002
        e.lathe([(0.0, 0.0), (sr, 0.0), (sr * 0.97, 0.02), (sr * 0.5, 0.032), (0.0, 0.036)],
                c + Vector((0, 0, soil_z - 0.02)), segs=max(12, segs * 3 // 4), dent=0.004)
    return c + Vector((0, 0, soil_z + 0.012)), rim_in


def frame(b, center, width, height, depth, bar, normal_y=-1, style="flat"):
    """Bilderrahmen (vier Leisten auf Gehrung als ein Ring-Körper), Rückseite bei y = center.y."""
    c = Vector(center)
    hw, hh = width / 2, height / 2
    outline = [(-hw, -hh), (hw, -hh), (hw, hh), (-hw, hh)]
    inner = [(-hw + bar, -hh + bar), (-hw + bar, hh - bar), (hw - bar, hh - bar), (hw - bar, -hh + bar)]
    # Ring aus zwei Umrissen: als Platte mit Loch geht nicht – darum vier Leisten mit Überlappung
    m = Matrix.Translation(c + Vector((0, normal_y * depth / 2, 0)))
    b.box((0, 0, hh - bar / 2), (width, depth, bar), step=0.5, dent=0.0006, matrix=m)
    b.box((0, 0, -hh + bar / 2), (width, depth, bar), step=0.5, dent=0.0006, matrix=m)
    b.box((-hw + bar / 2, 0, 0), (bar, depth * 0.99, height - bar * 1.6), step=0.5, dent=0.0006, matrix=m)
    b.box((hw - bar / 2, 0, 0), (bar, depth * 0.99, height - bar * 1.6), step=0.5, dent=0.0006, matrix=m)
    if style == "gilded":
        # innerer Wulst (Perlstab) für den Goldrahmen
        for zz in (hh - bar, -hh + bar):
            b.tube([c + Vector((-hw + bar, normal_y * depth * 0.6, zz)), c + Vector((hw - bar, normal_y * depth * 0.6, zz))], bar * 0.18, segs=6)
        for xx in (-hw + bar, hw - bar):
            b.tube([c + Vector((xx, normal_y * depth * 0.6, -hh + bar)), c + Vector((xx, normal_y * depth * 0.6, hh - bar))], bar * 0.18, segs=6)
    return outline, inner


def rug(kit, slot, size, thickness=0.012, shape="rect", fringe_slot=None, border=None, step=0.06):
    """Teppich: weiche Platte (rect, oval, round) mit optionaler Bordüre (inset, Farbe) und Fransen."""
    sx, sy = size
    b = kit.part("Teppich", slot, bevel=0.004, vary=0.02, settle=False)
    if shape == "rect":
        outline = SB.round_outline(48)
        # round_outline: Einheitskreis -> Rechteck mit runden Ecken
        pts = []
        for x, y in outline:
            n = 6.0
            r = (abs(x) ** n + abs(y) ** n) ** (1.0 / n)
            pts.append((x / r * sx / 2, y / r * sy / 2))
    else:
        pts = [(math.cos(2 * math.pi * k / 64) * sx / 2, math.sin(2 * math.pi * k / 64) * sy / 2) for k in range(64)]
    b.slab(pts, thickness, Matrix.Identity(4), dent=0.001)
    if border:
        inset, bslot = border
        bb = kit.part("Bordüre", bslot, bevel=0.002, vary=0.02, settle=False)
        inner = [(x * (1 - inset * 2 / sx), y * (1 - inset * 2 / sy)) for x, y in pts]
        bb.slab(inner, 0.002, Matrix.Translation((0, 0, thickness - 0.0005)), dent=0.0)
    if fringe_slot and shape == "rect":
        fb = kit.part("Fransen", fringe_slot, bevel=0.0, vary=0.05, settle=False)
        rnd = random.Random(kit.seed + 5)
        x = -sx / 2 + 0.03
        while x < sx / 2 - 0.02:
            for side in (-1, 1):
                y0 = side * sy / 2 * 0.985
                ln = rnd.uniform(0.04, 0.06)
                fb.tube([Vector((x, y0, thickness * 0.4)), Vector((x + rnd.uniform(-0.008, 0.008), y0 + side * ln * 0.6, 0.0035)),
                         Vector((x + rnd.uniform(-0.01, 0.01), y0 + side * ln, 0.0025))], 0.0022, segs=4, smooth=1, round_ends=True)
            x += 0.018
    return b


# --- Zimmerpflanzen (üppig; Ursprung = Erde, gebaut für einen Topf mit 20 cm Radius) ---

UP = Vector((0, 0, 1))


def lush_fern(p, size=1.0, fronds=36, leaf_mat="box_leaf", stem_mat="stem"):
    """Üppiger Farn: drei Lagen Wedel (innen aufrecht, Mitte schräg, außen überhängend), jeder mit
    breiten, runden Fiederblättchen paarweise bis zur Spitze; darunter ein dichtes Blattpolster
    (kein Topfrand und keine Erde zu sehen); junge, eingerollte Wedel in der Mitte."""
    rnd = p.rnd
    G.leaf_ball(p, Vector((0, 0, 0.05 * size)), 0.13 * size, 60, 0.05 * size, rnd, mat=leaf_mat, shape="oval",
                squash=(1.0, 1.0, 0.55), stem_mat=stem_mat)
    layers = [(0.28, 0.05, 0.02, 0.8), (0.55, 0.12, 0.07, 1.0), (0.9, 0.17, 0.13, 1.05)]
    for k in range(fronds):
        tilt, bend, droop, length = layers[k % 3]
        a = 2 * math.pi * k / fronds * 2.7 + rnd.uniform(-0.2, 0.2)
        out = Vector((math.cos(a), math.sin(a), 0))
        pts = [out * 0.015 + Vector((0, 0, 0.02))]
        d = (out * tilt + UP).normalized()
        L = rnd.uniform(0.46, 0.6) * size * length
        segs = 13
        for i in range(segs):
            d = (d + out * bend - UP * droop).normalized()
            pts.append(pts[-1] + d * L / segs)
        p.body(stem_mat, vary=0.06).tube(pts, lambda t: 0.0045 * size * (1 - 0.65 * t), segs=5, smooth=1, round_ends=True)
        for i in range(1, len(pts)):
            q = pts[i]
            tang = (pts[i] - pts[i - 1]).normalized()
            side = tang.cross(UP)
            if side.length < 1e-4:
                side = out.cross(UP)
            side.normalize()
            nrm = side.cross(tang).normalized()
            if nrm.z < 0:
                nrm = -nrm
            s = 0.085 * size * (1 - 0.6 * i / len(pts)) * rnd.uniform(0.9, 1.1)
            for sg in (-1, 1):
                p.body(leaf_mat, vary=0.12).leaf(q, (side * sg + tang * 0.35).normalized(), nrm, s, s * 0.5,
                                                 shape="oval", thick=0.0034, curl=0.2, segs=5)
    for k in range(4):
        a = rnd.uniform(0, 2 * math.pi)
        base = Vector((math.cos(a) * 0.025, math.sin(a) * 0.025, 0.04))
        top = base + Vector((0, 0, 0.16 * size))
        curl = [base, top] + [top + Vector((math.cos(a) * 0.022 * (1 - t / 6) * math.sin(t), math.sin(a) * 0.022 * (1 - t / 6) * math.sin(t),
                                           0.022 * (1 - t / 6) * math.cos(t) - 0.022)) for t in [i * 0.6 for i in range(1, 9)]]
        p.body(stem_mat, vary=0.06).tube(curl, 0.004 * size, segs=5, smooth=1, round_ends=True)


def monstera_leaf(p, base, d, n, size, mat="leaf_dark", lobes=4):
    """Monstera-Blatt: Mittelrippe mit tief eingeschnittenen, runden Lappen (jeder Lappen ein
    eigenes Blatt-Körperchen, dazwischen die typischen Schlitze), herzförmig am Ansatz."""
    d, n = Vector(d).normalized(), Vector(n).normalized()
    side = d.cross(n).normalized()
    rib = p.body("stem", vary=0.05)
    rib.tube([base, base + d * size * 0.92], lambda t: 0.004 * (1 - 0.6 * t) * max(size / 0.3, 0.6), segs=5, round_ends=True)
    for i in range(lobes):
        u = 0.08 + 0.8 * i / (lobes - 1)
        # Umriss: am Ansatz breit (Herz), zur Spitze schmaler
        reach = size * (0.5 * math.sin(math.pi * (0.25 + 0.75 * u)) + 0.1)
        at = base + d * size * u
        for sg in (-1, 1):
            out = (side * sg + d * (0.2 + 0.5 * u)).normalized()
            p.body(mat, vary=0.1).leaf(at, out, n, reach, reach * 0.62, shape="round", thick=0.0045, curl=0.12, segs=8)
    p.body(mat, vary=0.1).leaf(base + d * size * 0.82, d, n, size * 0.22, size * 0.14, shape="oval", thick=0.004, curl=0.1, segs=7)


def monstera(p, size=1.0, leaves=11):
    """Monstera: lange Stiele aus der Erde, die sich nach außen neigen, oben große geschlitzte
    Blätter in verschiedenen Höhen; dazwischen ein paar junge, noch eingerollte Blätter."""
    rnd = p.rnd
    for i in range(leaves):
        a = 2 * math.pi * i / leaves * 2.3 + rnd.uniform(-0.3, 0.3)
        out = Vector((math.cos(a), math.sin(a), 0))
        # Blätter in allen Höhen: unten kurz und weit ausladend, oben lang und steiler
        h = (0.14 + 0.5 * ((i * 0.618) % 1.0)) * size
        lean = rnd.uniform(0.55, 1.0) if h < 0.35 * size else rnd.uniform(0.3, 0.6)
        top = out * h * lean + Vector((0, 0, h))
        mid = out * h * lean * 0.3 + Vector((0, 0, h * 0.6))
        p.body("stem", vary=0.06).tube([Vector((0, 0, 0.01)), mid, top], 0.007 * size, segs=6, smooth=2, round_ends=True)
        d = (out * 0.8 + Vector((0, 0, rnd.uniform(-0.1, 0.3)))).normalized()
        nrm = (Vector((0, 0, 1)) - d * d.z).normalized()
        nrm = (nrm + out * 0.45).normalized()
        monstera_leaf(p, top, d, nrm, rnd.uniform(0.32, 0.44) * size)
    for i in range(2):
        a = rnd.uniform(0, 2 * math.pi)
        base = Vector((math.cos(a) * 0.03, math.sin(a) * 0.03, 0.01))
        top = base + Vector((0, 0, 0.32 * size))
        p.body("stem", vary=0.06).tube([base, top], 0.006 * size, segs=6, round_ends=True)
        p.body("leaf_lime", vary=0.08).leaf(top - Vector((0, 0, 0.02)), Vector((0.05, 0, 1)).normalized(), Vector((1, 0, 0)),
                                           0.16 * size, 0.04 * size, shape="narrow", thick=0.006, curl=0.6, segs=6)


def succulent_rosette(p, center, r, mat="leaf_blue", n=16, tip_mat=None):
    """Sukkulente: dicke, runde Blätter in einer Spirale (außen flach, innen steil)."""
    c = Vector(center)
    golden = math.radians(137.5)
    for i in range(n):
        t = i / max(1, n - 1)
        a = i * golden
        out = Vector((math.cos(a), math.sin(a), 0))
        rise = 0.2 + 0.9 * (1 - t)
        d = (out * (1 - 0.6 * (1 - t)) + Vector((0, 0, rise))).normalized()
        nrm = (Vector((0, 0, 1)) - d * d.z).normalized()
        size = r * (0.55 + 0.45 * t)
        p.body(mat, vary=0.08).leaf(c + out * r * 0.1 * t, d, nrm, size, size * 0.55, shape="oval", thick=size * 0.28, curl=0.25, segs=6)


def eucalyptus(p, base, d, length, rnd, mat="leaf_silver", pairs=7):
    """Eukalyptus-Zweig: dünner Stiel, runde Blätter paarweise."""
    d = Vector(d).normalized()
    pts = [Vector(base)]
    for i in range(6):
        pts.append(pts[-1] + (d + Vector((rnd.uniform(-0.1, 0.1), rnd.uniform(-0.1, 0.1), 0))).normalized() * length / 6)
    p.body("stem", vary=0.05).tube(pts, lambda t: 0.0028 * (1 - 0.5 * t), segs=5, smooth=1, round_ends=True)
    for i in range(1, pairs + 1):
        q = pts[0].lerp(pts[-1], i / (pairs + 0.5))
        side = d.cross(Vector((1, 0, 0)) if abs(d.x) < 0.9 else Vector((0, 1, 0))).normalized()
        s = 0.035 * (1 - 0.35 * i / pairs)
        for sg in (-1, 1):
            sd = (side * sg + d * 0.2).normalized()
            p.body(mat, vary=0.08).leaf(q, sd, sd.cross(d).normalized() * sg, s, s * 0.95, shape="round", thick=0.003, curl=0.1, segs=7)


# --- Export ---

def write_materials(kit, names):
    """Godot-Materialien des Objekts nach assets/materials/furniture/<id>/<rolle>.tres. Liefert
    {Blender-Name: res-Pfad}."""
    out_dir = os.path.join(kit.dirs["mat"], kit.id)
    os.makedirs(out_dir, exist_ok=True)
    result = {}
    for name in names:
        v = SC.GAME_MATERIALS.get(name)
        if v is None:
            continue
        path = os.path.join(out_dir, SC.slug(name) + ".tres")
        res = "res://" + os.path.relpath(path, ROOT).replace(os.sep, "/")
        result[name] = res
        c = v["color"]
        head = MARK + " (Möbel „%s“, Material „%s“).\n" % (kit.spec["name"], name)
        if v.get("glass"):
            emit = v.get("emit", 0.0)
            ec = v.get("emit_color") or c
            text = ('[gd_resource type="StandardMaterial3D" format=3]\n\n%s\n[resource]\nresource_name = "%s"\n'
                    'transparency = 1\nalbedo_color = Color(%.3f, %.3f, %.3f, %.2f)\nmetallic_specular = 0.2\nroughness = 0.25\n'
                    % (head, name, c[0], c[1], c[2], v.get("alpha", 0.35)))
            if emit > 0:
                text += ('emission_enabled = true\nemission = Color(%.3f, %.3f, %.3f, 1)\nemission_energy_multiplier = %.3f\n'
                         % (ec[0], ec[1], ec[2], emit * 0.45))
        else:
            c2 = v.get("color2") or c
            c3 = v.get("color3") or (0.95, 0.91, 0.82)
            ec = v.get("emit_color") or c
            emit = v.get("emit", 0.0)
            pattern = {"check": 1, "floral": 2, "tartan": 3}.get(v.get("pattern"), 0)
            text = ('[gd_resource type="ShaderMaterial" load_steps=2 format=3]\n\n%s\n'
                    '[ext_resource type="Shader" path="res://assets/shaders/%s.gdshader" id="1_shader"]\n\n'
                    '[resource]\nresource_name = "%s"\nrender_priority = 0\nshader = ExtResource("1_shader")\n'
                    'shader_parameter/base_color = Color(%.3f, %.3f, %.3f, 1)\n'
                    'shader_parameter/second_color = Color(%.3f, %.3f, %.3f, 1)\n'
                    'shader_parameter/third_color = Color(%.3f, %.3f, %.3f, 1)\n'
                    'shader_parameter/grain = %d\nshader_parameter/stripe_width = %.3f\nshader_parameter/vary = %.3f\n'
                    'shader_parameter/blot_scale = %.3f\nshader_parameter/bump_strength = %.3f\nshader_parameter/rough = %.3f\n'
                    'shader_parameter/metal = %.3f\nshader_parameter/emission_color = Color(%.3f, %.3f, %.3f, 1)\n'
                    'shader_parameter/emission_energy = %.3f\nshader_parameter/glow = %.3f\n'
                    'shader_parameter/pattern = %d\nshader_parameter/pattern_size = %.3f\n'
                    % (head, "storybook_plant" if v["plant"] else "storybook", name, c[0], c[1], c[2], c2[0], c2[1], c2[2],
                       c3[0], c3[1], c3[2], SC.GRAIN_ID[v.get("grain", "plaster")], v.get("stripes") or 0.0,
                       v.get("vary", 0.08), v.get("scale", 4.0), v.get("bump", 0.25), v.get("rough", 0.85), v.get("metal", 0.0),
                       ec[0], ec[1], ec[2], emit * 0.45, v["glow"], pattern, v.get("pattern_size", 0.04)))
            if v.get("evergreen"):
                text += "shader_parameter/evergreen = true\n"
        with open(path, "w") as f:
            f.write(text)
    return result


def write_import(glb_path, mapping):
    """.glb.import: Materialien extern (unsere .tres), Detailstufen an."""
    SC.write_import_settings(mapping, glb_path)


def is_generated(path):
    """Datei fehlt oder stammt noch unverändert vom Bau-Script (dann darf es sie neu schreiben)."""
    if not os.path.exists(path):
        return True
    with open(path, encoding="utf-8") as f:
        head = f.read(600)
    return MARK in head


def g(v):
    """Blender -> Godot (x, z, -y)."""
    return Vector((v[0], v[2], -v[1]))


def gsize(s):
    return Vector((s[0], s[2], s[1]))


def tf(pos, turn=0.0):
    """Godot-Transform als Text (Drehung um die Hochachse in Grad, Blender-Drehung um z)."""
    p = g(pos)
    a = math.radians(turn)
    c, s = math.cos(a), math.sin(a)
    # Drehung um Godot-y (Blender +z gegen den Uhrzeigersinn von oben = Godot +y); Godot schreibt
    # die Basis zeilenweise: (cos, 0, sin | 0, 1, 0 | -sin, 0, cos)
    return "Transform3D(%.5f, 0, %.5f, 0, 1, 0, %.5f, 0, %.5f, %.4f, %.4f, %.4f)" % (c, s, -s, c, p.x, p.y, p.z)


def pascal(name):
    return "".join(part.capitalize() for part in name.split("_"))


def write_scene(kit, bounds, force=False):
    """scenes/furniture/<id>.tscn: Modell (glb), Kollision, Ablageflächen, Fächer, Sitzplätze, Licht."""
    path = os.path.join(SCENE_DIR, kit.id + ".tscn")
    if not force and not is_generated(path):
        print("  Szene von Hand bearbeitet – bleibt:", os.path.relpath(path, ROOT))
        return
    spec = kit.spec
    ext = ['[ext_resource type="PackedScene" path="res://assets/models/furniture/%s.glb" id="1_model"]' % kit.id]
    ids = {}

    def script(key, path_res):
        if key not in ids:
            ids[key] = "%d_%s" % (len(ext) + 1, key)
            ext.append('[ext_resource type="Script" path="%s" id="%s"]' % (path_res, ids[key]))
        return ids[key]

    subs = []
    nodes = []

    def shape(size, kind="Box"):
        sid = "Shape_%d" % len(subs)
        gs = gsize(size)
        subs.append('[sub_resource type="BoxShape3D" id="%s"]\nsize = Vector3(%.4f, %.4f, %.4f)\n' % (sid, max(gs.x, 0.01), max(gs.y, 0.01), max(gs.z, 0.01)))
        return sid

    root = pascal(kit.id)
    lines = ['[node name="%s" type="Node3D"]' % root]
    if kit.root_script:
        lines.append('script = ExtResource("%s")' % script("root", kit.root_script))
    if kit.light_kind:
        lines.append('script = ExtResource("%s")' % script("light", "res://scripts/objects/light_source.gd"))
        lines.append("kind = %d" % (1 if kit.light_kind == "flame" else 0))
        lines.append("shadow_importance = %d" % {"none": 0, "important": 1, "optional": 2}[kit.shadow])
        if kit.spec.get("sound"):
            lines.append('loop_sound = "%s"' % kit.spec["sound"])
        if kit.spec.get("dusk"):
            # geht mit den Straßenlaternen an und aus (Lichterkette draußen, seit der Design-Runde „22 Verbesserungen“)
            lines.append("follows_dusk = true")
    nodes.append("\n".join(lines) + "\n")
    nodes.append('[node name="Model" parent="." instance=ExtResource("1_model")]\n')
    # Kollision (fehlt eine Angabe: ein Kasten um das ganze Modell)
    colliders = kit.colliders or [((bounds[0] + bounds[1]) / 2, bounds[1] - bounds[0], 0.0)]
    nodes.append('[node name="Body" type="StaticBody3D" parent="."]\n')
    for i, (c, s, turn) in enumerate(colliders):
        nodes.append('[node name="Shape%d" type="CollisionShape3D" parent="Body"]\ntransform = %s\nshape = SubResource("%s")\n'
                     % (i, tf(c, turn), shape(s)))
    if kit.surfaces:
        nodes.append('[node name="Surfaces" type="Node3D" parent="."]\n')
        for i, (top, sxy, max_h) in enumerate(kit.surfaces):
            sid = shape((sxy[0], sxy[1], 0.03))
            text = ('[node name="Surface%d" type="Area3D" parent="Surfaces"]\ntransform = %s\ncollision_layer = 32\n'
                    'collision_mask = 0\nmonitoring = false\nscript = ExtResource("%s")\n' % (i, tf(top), script("surface", "res://scripts/building/placement_surface.gd")))
            if max_h > 0:
                text += "max_height = %.3f\n" % max_h
            nodes.append(text)
            nodes.append('[node name="CollisionShape3D" type="CollisionShape3D" parent="Surfaces/Surface%d"]\nshape = SubResource("%s")\n' % (i, sid))
    if kit.rows:
        nodes.append('[node name="BookShelf" type="Node3D" parent="."]\nscript = ExtResource("%s")\n' % script("shelf", "res://scripts/objects/book_shelf.gd"))
        for i, (top, w, h, d) in enumerate(kit.rows):
            nodes.append('[node name="Row%d" type="Marker3D" parent="BookShelf"]\ntransform = %s\nscript = ExtResource("%s")\n'
                         'width = %.3f\nheight = %.3f\ndepth = %.3f\n' % (i + 1, tf(top), script("row", "res://scripts/objects/book_row.gd"), w, h, d))
        nodes.append('[node name="Interactable" type="Area3D" parent="BookShelf"]\ncollision_layer = 2\ncollision_mask = 0\n'
                     'monitoring = false\nscript = ExtResource("%s")\nprompt_text = "Menü"\n' % script("interact", "res://scripts/interaction/interactable.gd"))
    if kit.seats:
        nodes.append('[node name="Seating" type="Node3D" parent="."]\nscript = ExtResource("%s")\n' % script("seating", "res://scripts/objects/seating.gd"))
        for i, (pos, turn) in enumerate(kit.seats):
            nodes.append('[node name="Seat%d" type="Marker3D" parent="Seating"]\ntransform = %s\nscript = ExtResource("%s")\n'
                         % (i + 1, tf(pos, turn), script("seat", "res://scripts/objects/seat_point.gd")))
        ic, isz = kit.interact or ((bounds[0] + bounds[1]) / 2, bounds[1] - bounds[0])
        nodes.append('[node name="Interactable" type="Area3D" parent="Seating"]\ncollision_layer = 2\ncollision_mask = 0\n'
                     'monitoring = false\nscript = ExtResource("%s")\nprompt_text = "Sitzen"\n' % script("interact", "res://scripts/interaction/interactable.gd"))
        nodes.append('[node name="CollisionShape3D" type="CollisionShape3D" parent="Seating/Interactable"]\ntransform = %s\nshape = SubResource("%s")\n'
                     % (tf(ic), shape(isz)))
    if kit.light_kind:
        for i, L in enumerate(kit.lights):
            c = L["color"]
            nodes.append('[node name="Light%d" type="OmniLight3D" parent="."]\ntransform = %s\nlight_color = Color(%.3f, %.3f, %.3f, 1)\n'
                         'light_energy = %.3f\nlight_size = 0.0\nshadow_enabled = %s\nshadow_blur = 2.0\nomni_range = %.2f\n'
                         % (i, tf(L["pos"]), c[0], c[1], c[2], L["energy"], "true" if L["shadow"] else "false", L["range"]))
        ic, isz = kit.interact or ((bounds[0] + bounds[1]) / 2, bounds[1] - bounds[0] + Vector((0.02, 0.02, 0.02)))
        text = ('[node name="Interactable" type="Area3D" parent="."]\ncollision_layer = 2\ncollision_mask = 0\nmonitoring = false\n'
                'script = ExtResource("%s")\nprompt_text = "%s"\n' % (script("interact", "res://scripts/interaction/interactable.gd"),
                                                                   "Löschen" if kit.light_kind == "flame" else "Aus"))
        if "ceiling" in _placements(spec):
            text += "long_reach = true\n"
        nodes.append(text)
        nodes.append('[node name="CollisionShape3D" type="CollisionShape3D" parent="Interactable"]\ntransform = %s\nshape = SubResource("%s")\n'
                     % (tf(ic), shape(isz)))
    if kit.interact_prompt and not kit.light_kind:
        ic, isz = kit.interact or ((bounds[0] + bounds[1]) / 2, bounds[1] - bounds[0] + Vector((0.04, 0.04, 0.04)))
        nodes.append('[node name="Interactable" type="Area3D" parent="."]\ncollision_layer = 2\ncollision_mask = 0\nmonitoring = false\n'
                     'script = ExtResource("%s")\nprompt_text = "%s"\n' % (script("interact", "res://scripts/interaction/interactable.gd"), kit.interact_prompt))
        nodes.append('[node name="CollisionShape3D" type="CollisionShape3D" parent="Interactable"]\ntransform = %s\nshape = SubResource("%s")\n'
                     % (tf(ic), shape(isz)))
    for i, (pos, turn) in enumerate(kit.cat_spots):
        nodes.append('[node name="CatSpot%d" type="Marker3D" parent="." groups=["cat_spots"]]\ntransform = %s\n' % (i, tf(pos, turn)))
    for i, pos in enumerate(kit.spark_spots):
        nodes.append('[node name="SparkSpot%d" type="Marker3D" parent="."]\ntransform = %s\n' % (i, tf(pos)))
    if kit.book_spot:
        pos, lean = kit.book_spot
        nodes.append('[node name="BookStand" type="Node3D" parent="."]\nscript = ExtResource("%s")\nlean_angle = %.1f\n'
                     % (script("stand", "res://scripts/objects/book_stand.gd"), lean))
        nodes.append('[node name="BookSpot" type="Marker3D" parent="BookStand"]\ntransform = %s\n' % tf(pos))
    connections = []
    if kit.light_kind or (kit.interact_prompt and kit.root_script):
        connections.append('[connection signal="interacted" from="Interactable" to="." method="_on_interactable_interacted"]')
    text = "[gd_scene format=3]\n\n%s – Modell, Kollision, Ablageflächen, Fächer und Licht. Wird beim Neubau\n; überschrieben, solange die Datei unverändert ist (speichert Godot sie, bleibt sie, wie sie ist).\n\n" % MARK
    text += "\n".join(ext) + "\n\n" + "\n".join(subs) + "\n" + "\n".join(nodes) + "\n" + "\n".join(connections) + "\n"
    os.makedirs(SCENE_DIR, exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


def _placements(spec):
    p = spec.get("place", "floor")
    return [p] if isinstance(p, str) else list(p)


def _gd_string(s):
    return '"%s"' % s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


def write_data(kit, bounds, force=False):
    """data/furniture/<id>.tres: Datenblatt mit Name, Preis, Stil, Platzierung und Farbvarianten."""
    path = os.path.join(DATA_DIR, kit.id + ".tres")
    if not force and not is_generated(path):
        print("  Datenblatt von Hand bearbeitet – bleibt:", os.path.relpath(path, ROOT))
        return
    spec = kit.spec
    size = bounds[1] - bounds[0]
    # Grundfläche in Rasterfeldern (Breite x Tiefe), mindestens 1
    foot = (max(1, math.ceil(size.x / GRID - 0.15)), max(1, math.ceil(size.y / GRID - 0.15)))
    if _placements(spec)[0] in ("wall", "door"):
        foot = (max(1, math.ceil(size.x / GRID - 0.15)), max(1, math.ceil(size.z / GRID - 0.15)))
    subs = []
    refs = []
    for i, (vid, vname, colors) in enumerate(spec.get("variants", [])):
        entries = ", ".join('"%s": Color(%.3f, %.3f, %.3f, 1)' % (k, c[0], c[1], c[2]) for k, c in colors.items())
        subs.append('[sub_resource type="Resource" id="Variant_%d"]\nscript = ExtResource("2_variant")\nid = "%s"\ndisplay_name = %s\n'
                    'colors = Dictionary[String, Color]({%s})\n' % (i, vid, _gd_string(vname), entries))
        refs.append('SubResource("Variant_%d")' % i)
    placement = 0
    for p in _placements(spec):
        placement |= PLACEMENT[p]
    styles = ", ".join('"%s"' % s for s in spec.get("styles", []))
    lines = [
        '[gd_resource type="Resource" script_class="FurnitureData" load_steps=%d format=3]' % (3 + len(subs)),
        "",
        "%s – Werte gern im Inspektor ändern: Speichert Godot das\n; Datenblatt, überschreibt das Bau-Script es nicht mehr." % MARK,
        "",
        '[ext_resource type="Script" path="res://scripts/data/furniture_data.gd" id="1_data"]',
        '[ext_resource type="Script" path="res://scripts/data/color_variant.gd" id="2_variant"]',
        "",
    ] + subs + [
        "[resource]",
        'script = ExtResource("1_data")',
        'id = "%s"' % kit.id,
        "display_name = %s" % _gd_string(spec["name"]),
        "description = %s" % _gd_string(spec.get("desc", "")),
        "category = %d" % CATEGORIES[spec["category"]],
        'subcategory = "%s"' % spec.get("sub", ""),
        "price = %d" % spec["price"],
        "style_ids = Array[String]([%s])" % styles,
        'scene_path = "res://scenes/furniture/%s.tscn"' % kit.id,
        "footprint = Vector2i(%d, %d)" % foot,
        "is_unlocked = %s" % ("true" if spec.get("unlocked", True) else "false"),
        "is_essential = %s" % ("true" if spec.get("essential") else "false"),
        "is_fixed = %s" % ("true" if spec.get("fixed") else "false"),
        "placement = %d" % placement,
        "books_can_lean = %s" % ("true" if spec.get("lean") else "false"),
        "books_can_lie = %s" % ("true" if spec.get("lie") else "false"),
        'color_variants = Array[ExtResource("2_variant")]([%s])' % ", ".join(refs),
    ]
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


def write_option_data(kit, glb, force=False):
    """Theke (data/counters/) bzw. Einwurf (data/return_slots/): Datenblatt mit Name, Stil, Modell
    und Reihenfolge in der App „Fassade“. Theken: legacy = alte Kennungen aus früheren Spielständen."""
    spec = kit.spec
    path = os.path.join(kit.dirs["data"], kit.id + ".tres")
    if not force and not is_generated(path):
        print("  Datenblatt von Hand bearbeitet – bleibt:", os.path.relpath(path, ROOT))
        return
    os.makedirs(kit.dirs["data"], exist_ok=True)
    script_class, script = {"counter": ("CounterData", "counter_data.gd"),
                            "return_slot": ("ReturnSlotData", "return_slot_data.gd")}[spec["kind"]]
    styles = ", ".join('"%s"' % s for s in spec.get("styles", []))
    lines = [
        '[gd_resource type="Resource" script_class="%s" load_steps=2 format=3]' % script_class,
        "",
        "%s – Werte gern im Inspektor ändern: Speichert Godot das\n; Datenblatt, überschreibt das Bau-Script es nicht mehr." % MARK,
        "",
        '[ext_resource type="Script" path="res://scripts/data/%s" id="1_data"]' % script,
        "",
        "[resource]",
        'script = ExtResource("1_data")',
        'id = "%s"' % kit.id,
        "display_name = %s" % _gd_string(spec["name"]),
    ]
    if spec["kind"] == "counter":
        lines.append("description = %s" % _gd_string(spec.get("desc", "")))
    lines += [
        "style_ids = Array[String]([%s])" % styles,
        'scene_path = "res://%s"' % os.path.relpath(glb, ROOT).replace(os.sep, "/"),
        "order = %d" % spec.get("order", 0),
        "price = %d" % spec.get("price", 0),
    ]
    if spec.get("legacy"):
        lines.append("legacy_ids = PackedStringArray(%s)" % ", ".join('"%s"' % s for s in spec["legacy"]))
    if spec.get("inside"):
        lines.append('inside_path = "res://assets/models/objects/return_slots/%s.glb"' % spec["inside"])
    if spec.get("crate"):
        lines.append('crate_path = "res://assets/models/furniture/%s.glb"' % spec["crate"])
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


def bounds_of(objs):
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    dg = bpy.context.evaluated_depsgraph_get()
    for o in objs:
        ev = o.evaluated_get(dg)
        for v in ev.data.vertices:
            p = o.matrix_world @ v.co
            lo = Vector((min(lo.x, p.x), min(lo.y, p.y), min(lo.z, p.z)))
            hi = Vector((max(hi.x, p.x), max(hi.y, p.y), max(hi.z, p.z)))
    return lo, hi


def export(kit, force_data=False, render=False):
    """Alles schreiben: .blend, .glb (+ .import, Materialien), Szene, Datenblatt, Vorlage."""
    objs = kit.objects
    flames = kit.flames
    bounds = bounds_of(objs + flames)
    # Offene Kanten (jedes Teil muss ein geschlossener Körper sein)
    bad = [(o.name, SB.non_manifold(o)) for o in objs + flames if SB.non_manifold(o)]
    os.makedirs(kit.dirs["model"], exist_ok=True)
    os.makedirs(kit.dirs["source"], exist_ok=True)
    blend = os.path.join(kit.dirs["source"], kit.id + ".blend")
    glb = os.path.join(kit.dirs["model"], kit.id + ".glb")
    tris, parts = SC.export_objects(objs, [], glb, extra=flames)
    names = list(dict.fromkeys(SC.LAST_EXPORT_MATERIALS + [o.data.materials[0].name for o in flames if o.data.materials]))
    mapping = write_materials(kit, names)
    write_import(glb, mapping)
    if kit.spec.get("kind") in ("part", "slot_inside"):
        pass  # nur Modell: die Szene gibt es schon
    elif "data" in kit.dirs:
        write_option_data(kit, glb, force=force_data)
    else:
        write_scene(kit, bounds, force=force_data)
        write_data(kit, bounds, force=force_data)
    os.makedirs(kit.dirs["template"], exist_ok=True)
    shutil.copyfile(glb, os.path.join(kit.dirs["template"], kit.id + ".glb"))
    bpy.ops.wm.save_as_mainfile(filepath=blend, compress=True)
    size = bounds[1] - bounds[0]
    print("  %-26s %6d Dreiecke, %2d Teile, %.2f x %.2f x %.2f m, Offene Kanten: %s"
          % (kit.id, tris, parts + len(flames), size.x, size.y, size.z, bad if bad else "keine"))
    return tris
