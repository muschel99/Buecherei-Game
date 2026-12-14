"""Kleiderschrank der Chibi-Figuren (seit Schritt 1 von .scratch/outfits): jedes Kleidungsstück und jede Frisur als
eigene Datei assets/models/characters/chibi/clothes/<id>.glb.

In jeder Datei steckt das Stück für alle sechs Figuren (Frau/Mann, klein/mittel/groß): je ein Skelett mit dem Namen
der Figur ("female_small" …) und darunter das Netz "<id>_<figur>" mit denselben Gewichten und Formreglern (thin, fat,
beim Rock auch sit) wie der Körper. Godot (ChibiCharacter) lädt nur, was eine Figur trägt, und hängt das Netz an das
Skelett der Figur – die Knochen heißen gleich, also bewegt sich der Stoff genau mit.

So entsteht ein Stück: Für jede Figur wird der Körper gebaut (build_chibi.build_body, ohne Bewegungen), daraus die
Hülle bzw. der Rock bzw. die Frisur (build_chibi.build_outfit, Bausteine in chibi_outfit). Neues Stück = Eintrag in
chibi_outfit (bzw. später eigene Bausteine) + Datenblatt data/clothes/<id>.tres – kein Code in Godot.

Aufruf:
  blender -b --factory-startup --python tools/blender/build_chibi_clothes.py -- [Optionen]
    --only=tshirt,hair_bob     nur diese Stücke schreiben (sonst alle)
    --figures=female_medium    nur diese Figuren bauen (zum Ausprobieren – die Datei enthält dann nur sie)

Neu gebaute .glb: die .glb.import ohne die bisherige uid= – alte Zeile aus Git zurückholen, dann importieren.
"""

import json
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Vector  # noqa: E402

import build_chibi as B  # noqa: E402
import chibi_accessories as X  # noqa: E402
import character_lib as C  # noqa: E402
import chibi_garments as G  # noqa: E402
import chibi_hair as H  # noqa: E402
import chibi_hair_styles as HS  # noqa: E402
import chibi_outfit as O  # noqa: E402

OUT_DIR = os.path.join(B.OUT_DIR, "clothes")
FIGURES = [(g, h) for g in ("female", "male") for h in ("small", "medium", "tall")]


# Stücke mit Details aus chibi_garments (seit Schritt 2 von .scratch/outfits): id → (nur für Frauen?, Bau-Funktion)
GARMENTS = {
    "blouse_puff": (True, G.blouse_puff),
    "dungarees": (False, G.dungarees),
    "boots_lace": (False, G.lace_boots),
    # seit Schritt 4 (erstes Paket Frauen)
    "blouse_collar": (True, G.blouse_collar),
    "turtleneck": (False, G.turtleneck),
    "skirt_pleated": (True, G.skirt_pleated),
    "skirt_midi": (True, G.skirt_midi),
    "trousers_wide": (False, G.trousers_wide),
    "shoes_loafer": (False, G.shoes_loafer),
    "shoes_mary_jane": (True, G.shoes_mary_jane),
    "boots_chelsea": (False, G.boots_chelsea),
    # seit Schritt 4e: Strickjacke als neue Schicht (über dem Oberteil)
    "cardigan": (False, G.cardigan),
    # Testrunde „Story“: Blazer (Maklerin, manche Passanten)
    "blazer": (False, G.blazer),
}
# Frisuren, die unter Hüte und Mützen passen (mit Formregler „hat“, chibi_hair.under_hat; die Hüte richten sich nach ihnen;
# Schleifen, Dutt, Knoten und Pferdeschwanz oben am Kopf, Tolle und Locken passen nicht darunter)
HAT_HAIRS = ("hair_bob", "hair_short", "hair_braids", "hair_long_wavy", "hair_side_part", "hair_medium", "hair_pixie", "hair_long_straight")


def strand_hair(octx, arm, pid, build, grid=0.0085, **cap_shape):
    """Frisur aus Strähnen (chibi_hair) über ihrer dünnen Haube (Rasterweite grid in m) als Blender-Objekt. Die Haube ist
    ein geschlossener Körper: chibi_hair_merge verschmilzt sie mit den Strähnen und schneidet erst danach weg, was tief im
    Kopf liegt. Ohne Maße (cap_shape leer, der Bob) gibt es keine Haube. Frisuren mit Feder-Knochen (chibi_hair_rig) merken
    sich die Knochen am Objekt ("chibi_hair_rig"), bis export_piece sie in eine Kopie des Skeletts setzt."""
    cap = None
    if cap_shape:      # (der Bob braucht keine Haube)
        field = H.cap_field(octx["body"].chin, **cap_shape)
        cap = O.surface_nets(field, field.lo, field.hi, grid)
    data = build(octx, cap)
    if pid in HAT_HAIRS:
        # darüber passt ein Hut oder eine Mütze: Formregler „hat“ (das Haar liegt unter ihm flacher an)
        data["P"]["hat"] = H.under_hat(octx["body"], data["P"]["Basis"])
    obj = B.piece_object("Hair_" + pid[len("hair_"):], data, arm, data.get("names", octx["names"]),
                         B.principled(pid, G.PREVIEW["hair_braids"], rough=0.45))
    if "rig" in data:
        obj["chibi_hair_rig"] = json.dumps(data["rig"])
    return obj


# Frisuren (seit Schritt 4d von .scratch/outfits alle aus Strähnen, chibi_hair): je Geschlecht id → (Bau-Funktion, Maße
# der dünnen Haube darunter, siehe chibi_hair.cap_field, grid siehe strand_hair)
STRAND_HAIRS = {
    "female": {
        "hair_bob": (H.bob, {}),
        "hair_long_wavy": (H.long_wavy, dict(front=0.330, half_w=0.165, side=0.150, back=0.060)),
        "hair_half_up": (H.half_up, dict(front=0.330, half_w=0.165, side=0.150, back=0.060)),
        "hair_messy_bun": (H.messy_bun, dict(front=0.335, half_w=0.165, side=0.200, back=0.050)),
        "hair_braids": (H.braids, dict(front=0.330, half_w=0.165, side=0.175, back=0.110)),
        "hair_bun": (H.low_bun, dict(front=0.300, half_w=0.165, side=0.170, back=0.050, grid=0.016)),
        "hair_pixie": (HS.pixie, {}),
        "hair_long_straight": (HS.long_straight, {}),
        "hair_ponytail": (HS.ponytail, {}),
        "hair_curly": (HS.curly, dict(front=0.325, half_w=0.165, side=0.130, back=0.050, lift=0.020)),
        "hair_pigtails": (H.pigtails, dict(front=0.322, half_w=0.165, side=0.215, back=0.040, grid=0.016)),
    },
    "male": {
        "hair_bun": (H.man_bun, dict(front=0.300, half_w=0.165, side=0.170, back=0.050, corner=0.090, lift=0.005,
                                     grid=0.010)),
        "hair_short": (HS.short, {}),
        "hair_side_part": (HS.side_part, {}),
        "hair_quiff": (HS.quiff, {}),
        "hair_medium": (HS.medium, {}),
        "hair_curls": (HS.curls, {}),
    },
}


def hat_points(obj):
    """Ecken einer Frisur, wie sie unter einem Hut liegt (Formregler „hat“) – danach richtet sich seine Größe."""
    keys = obj.data.shape_keys.key_blocks
    a = np.zeros(len(obj.data.vertices) * 3, np.float32)
    keys["hat"].data.foreach_get("co", a)
    return a.reshape(-1, 3).astype(np.float64)


def piece_id(object_name):
    """Name des Objekts ("Cloth_tshirt", "Hair_bob", "Hat_sun") → id der Datei ("tshirt", "hair_bob", "hat_sun")."""
    base = object_name.split(".")[0]
    if base.startswith("Cloth_"):
        return base[len("Cloth_"):]
    if base.startswith("Hair_"):
        return "hair_" + base[len("Hair_"):]
    if base.startswith("Hat_"):
        return "hat_" + base[len("Hat_"):]
    return None


def build_garments(octx, arm, gender, wanted):
    """Die Stücke mit Details, die Frisuren und den Hut bauen (Blender-Objekte)."""
    names = octx["names"]
    out = []

    def want(pid):
        return wanted is None or pid in wanted

    for pid, (female_only, build) in GARMENTS.items():
        if female_only and gender != "female" or not want(pid):
            continue
        data = build(octx)
        data["pattern"] = B.PATTERN_LAYOUTS.get(pid)
        mat = B.principled("cloth_" + pid, G.PREVIEW[pid], rough=0.8)
        out.append(B.piece_object("Cloth_" + pid, data, arm, names, mat, octx["body"]))
    # Frisuren aus Strähnen; die unter dem Hut werden auch für ihn gebaut (er passt sich an sie an)
    hairs = {}
    for pid, (build, cap_shape) in STRAND_HAIRS[gender].items():
        if not (want(pid) or (pid in HAT_HAIRS and want("hat_sun")) or any(want(h) and pid in X.HATS[h][1] for h in X.HATS)):
            continue
        obj = strand_hair(octx, arm, pid, build, **cap_shape)
        hairs[pid] = obj
        if want(pid):
            out.append(obj)
    if want("hat_sun"):
        points = [hat_points(hairs[h]) for h in HAT_HAIRS if h in hairs]
        data = G.hat(octx, points)
        out.append(B.piece_object("Hat_sun", data, arm, names, B.principled("cloth_hat_sun", G.PREVIEW["hat_sun"], rough=0.8)))
    # Erkennungszeichen der Hauptfiguren (seit der Story, chibi_accessories)
    for pid, (only, build) in X.PIECES.items():
        if (only and only != gender) or not want(pid):
            continue
        out.append(B.piece_object("Cloth_" + pid, build(octx), arm, names, B.principled("cloth_" + pid, X.PREVIEW[pid], rough=0.8)))
    for pid, (build, below) in X.HATS.items():
        if not want(pid):
            continue
        points = [hat_points(hairs[h]) for h in below if h in hairs]
        if not points:      # keine passende Frisur für diese Figuren (Schiffermütze: nur Männer)
            continue
        out.append(B.piece_object("Hat_" + pid[len("hat_"):], build(octx, points), arm, names,
                                  B.principled("cloth_" + pid, X.PREVIEW[pid], rough=0.8)))
    return out


def build_figure(gender, height, wanted):
    """Körper bauen, Kleidung daraus machen, Körper wieder entfernen. Liefert (Skelett, {id: Objekt})."""
    figure = f"{gender}_{height}"
    ctx = B.build_body(gender, height)
    arm = ctx["arm"]
    arm.name = figure
    arm.data.name = figure
    parts = B.build_outfit(ctx["obj"], arm, ctx["bodies"], ctx["weights"], ctx["names"], ctx["offsets"])
    octx = B.outfit_context(ctx["obj"], ctx["bodies"], ctx["weights"], ctx["names"], ctx["offsets"])
    # die alten Hüllen-Frisuren (chibi_outfit.hair_field) sind nur noch für die Kontrollbilder von build_chibi da
    for o in [o for o in parts if o.name.startswith("Hair_")]:
        parts.remove(o)
        mesh = o.data
        bpy.data.objects.remove(o)
        bpy.data.meshes.remove(mesh)
    parts += build_garments(octx, arm, gender, wanted)
    pieces = {}
    for o in parts:
        pid = piece_id(o.name)
        if pid is None or (wanted and pid not in wanted):
            bpy.data.objects.remove(o)
            continue
        o.name = f"{pid}_{figure}"
        o.data.name = o.name
        pieces[pid] = o
    # der Körper selbst gehört in die Figur (build_chibi.py), nicht in die Kleidung
    body = ctx["obj"]
    mesh = body.data
    bpy.data.objects.remove(body)
    bpy.data.meshes.remove(mesh)
    # Zusatzangaben der Figur (Gelenk-Verschiebungen) braucht die Kleidung nicht
    if "chibi_bone_offsets" in arm:
        del arm["chibi_bone_offsets"]
    return arm, pieces


def crossed_legs(o, limit=0.008):
    """Prüfung: so viele Ecken hängen an einem Bein, liegen aber mehr als limit m jenseits der Körpermitte. Beim Gehen zöge sich
    dort ein Zipfel Stoff quer zwischen den Beinen (chibi_outfit.own_side verhindert das)."""
    side = {}
    for g in o.vertex_groups:
        for prefix, sign in (("Left", 1.0), ("Right", -1.0)):
            if g.name.startswith(prefix) and g.name[len(prefix):] in ("UpperLeg", "LowerLeg", "Foot", "Toes"):
                side[g.index] = sign
    count = 0
    for v in o.data.vertices:
        w = sum(side.get(g.group, 0.0) * g.weight for g in v.groups)
        if abs(w) > 0.2 and v.co.x * np.sign(w) < -limit:
            count += 1
    return count


def rig_skeleton(arm, o):
    """Frisur mit Feder-Knochen (chibi_hair_rig): eine Kopie des Skeletts der Figur mit den Knochen der Ketten (nur in
    dieser Datei – die übrigen Stücke kennen sie nicht, Godot legt sie beim Anziehen an) und den Maßen für Godot als
    Zusatzangabe "chibi_hair" (Kollision, Halbmesser der Glieder). Die Kopie trägt für die Ausgabe den Namen der Figur;
    liefert, was restore_skeleton zum Aufräumen braucht."""
    rig = json.loads(o["chibi_hair_rig"])
    del o["chibi_hair_rig"]
    dup = arm.copy()
    dup.data = arm.data.copy()
    bpy.context.scene.collection.objects.link(dup)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = dup
    dup.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bones = dup.data.edit_bones
    for name, head, tail, parent in rig["bones"]:
        eb = bones.new(name)
        eb.head, eb.tail = head, tail
        eb.parent = bones[parent]
        eb.use_connect = False
        eb.align_roll(Vector((0.0, -1.0, 0.0)))
    bpy.ops.object.mode_set(mode="OBJECT")
    dup["chibi_hair"] = rig["extras"]
    names = (arm.name, arm.data.name)
    arm.name, arm.data.name = names[0] + "_ohne_Haar", names[1] + "_ohne_Haar"
    dup.name, dup.data.name = names
    o.parent = dup
    o.modifiers["Armature"].object = dup
    return arm, dup, o, names


def restore_skeleton(arm, dup, o, names):
    o.parent = arm
    o.modifiers["Armature"].object = arm
    data = dup.data
    bpy.data.objects.remove(dup)
    bpy.data.armatures.remove(data)
    arm.name, arm.data.name = names


def export_piece(pid, figures):
    """Ein Stück für alle gebauten Figuren in eine Datei schreiben."""
    swaps = [rig_skeleton(arm, pieces[pid]) for arm, pieces in figures
             if pid in pieces and "chibi_hair_rig" in pieces[pid]]
    bpy.ops.object.select_all(action="DESELECT")
    count = 0
    for arm, pieces in figures:
        if pid not in pieces:
            continue
        skeleton = pieces[pid].parent    # das Skelett der Figur bzw. seine Kopie mit den Feder-Knochen
        skeleton.select_set(True)
        pieces[pid].select_set(True)
        bpy.context.view_layer.objects.active = skeleton
        count += 1
    if count == 0:
        return
    path = os.path.join(OUT_DIR, pid + ".glb")
    # Stücke mit Muster-Koordinaten: Tangenten mitschreiben (Richtung der Muster für das Relief, chibi_cloth.gdshader)
    tangents = any("Pattern" in pieces[pid].data.uv_layers for _, pieces in figures if pid in pieces)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_skins=True,
                              export_morph=True, export_morph_normal=True, export_colors=True, export_tangents=tangents,
                              export_animations=False, export_extras=bool(swaps), export_apply=False, export_yup=True,
                              export_image_format="AUTO")
    for swap in swaps:
        restore_skeleton(*swap)
    print(f"geschrieben: {pid} ({count} Figuren, {os.path.getsize(path) // 1024} KB"
          f"{', mit Feder-Knochen' if swaps else ''})")


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    wanted = None
    names = FIGURES
    for a in argv:
        if a.startswith("--only="):
            wanted = set(a.split("=", 1)[1].split(","))
        if a.startswith("--figures="):
            keep = a.split("=", 1)[1].split(",")
            names = [n for n in FIGURES if f"{n[0]}_{n[1]}" in keep]
    C.reset()
    os.makedirs(OUT_DIR, exist_ok=True)
    figures = []
    for g, h in names:
        figures.append(build_figure(g, h, wanted))
    ids = sorted({pid for _, pieces in figures for pid in pieces})
    for pid in ids:
        export_piece(pid, figures)
    crossed = {o.name: crossed_legs(o) for _, pieces in figures for o in pieces.values()}
    bad = [f"{name} ({n} Ecken)" for name, n in crossed.items() if n]
    print("Stoff im anderen Bein (Zipfel beim Gehen):", ", ".join(bad) if bad else "keiner")


if __name__ == "__main__":
    main()
