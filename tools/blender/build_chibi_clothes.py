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

import os
import sys

sys.path.insert(0, os.path.dirname(__file__))

import bpy  # noqa: E402

import build_chibi as B  # noqa: E402
import character_lib as C  # noqa: E402
import chibi_garments as G  # noqa: E402
import chibi_hair as H  # noqa: E402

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
}
# Frisuren unter dem Sonnenhut (der Hut passt sich an sie an; der Dutt oben auf dem Kopf passt nicht darunter)
HAT_HAIRS = ("hair_bob", "hair_pigtails", "hair_short", "hair_braids", "hair_long_wavy")
# alte Hüllen-Frisuren (chibi_outfit), die seit Schritt 4d aus Strähnen gebaut werden (chibi_hair)
STRAND_HAIRS = ("hair_bob",)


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


def build_garments(octx, arm, gender, hairs, wanted):
    """Die Stücke mit Details bauen (Blender-Objekte). hairs = {id: Frisur-Objekt} (für den Hut)."""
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
    if gender == "female" and (want("hair_bob") or want("hat_sun")):
        # seit Schritt 4d-2 aus Strähnen (chibi_hair): Bob mit Seitenscheitel, ohne Pony
        cap = B.hair_data("cap", octx["body"], names, grid=0.0085,
                          field=H.cap_field(octx["body"].chin, front=0.300, half_w=0.165, side=0.150, back=0.080))
        data = H.bob(octx, (cap["P"]["Basis"], cap["faces"]))
        obj = B.piece_object("Hair_bob", data, arm, names, B.principled("hair_bob", G.PREVIEW["hair_braids"], rough=0.45))
        hairs["hair_bob"] = obj
        if want("hair_bob"):
            out.append(obj)
    if gender == "female" and (want("hair_long_wavy") or want("hat_sun")):
        # seit Schritt 4d-2: lang gewellt mit Mittelscheitel
        cap = B.hair_data("cap", octx["body"], names, grid=0.0085,
                          field=H.cap_field(octx["body"].chin, front=0.330, half_w=0.165, side=0.150, back=0.060))
        data = H.long_wavy(octx, (cap["P"]["Basis"], cap["faces"]))
        obj = B.piece_object("Hair_long_wavy", data, arm, names,
                             B.principled("hair_long_wavy", G.PREVIEW["hair_braids"], rough=0.45))
        hairs["hair_long_wavy"] = obj
        if want("hair_long_wavy"):
            out.append(obj)
    if gender == "female" and want("hair_half_up"):
        # seit Schritt 4d-3: halboffen mit Schleife (das Deckhaar am Hinterkopf zusammengebunden; der Hut passt nicht
        # darüber – die Schleife sitzt, wo die Krempe aufläge)
        cap = B.hair_data("cap", octx["body"], names, grid=0.0085,
                          field=H.cap_field(octx["body"].chin, front=0.330, half_w=0.165, side=0.150, back=0.060))
        data = H.half_up(octx, (cap["P"]["Basis"], cap["faces"]))
        out.append(B.piece_object("Hair_half_up", data, arm, names,
                                  B.principled("hair_half_up", G.PREVIEW["hair_braids"], rough=0.45)))
    if gender == "female" and want("hair_messy_bun"):
        # seit Schritt 4d-3: Messy Bun mit losen Strähnen (Dutt oben – kein Hut darüber, wie beim Dutt)
        cap = B.hair_data("cap", octx["body"], names, grid=0.0085,
                          field=H.cap_field(octx["body"].chin, front=0.330, half_w=0.165, side=0.170, back=0.050))
        data = H.messy_bun(octx, (cap["P"]["Basis"], cap["faces"]))
        out.append(B.piece_object("Hair_messy_bun", data, arm, names,
                                  B.principled("hair_messy_bun", G.PREVIEW["hair_braids"], rough=0.45)))
    if gender == "female" and (want("hair_braids") or want("hat_sun")):
        # seit Schritt 4d aus Strähnen (chibi_hair): Haube darunter, dann Strähnen und Zöpfe
        cap = B.hair_data("cap", octx["body"], names, grid=0.0085,
                          field=H.cap_field(octx["body"].chin, front=0.330, half_w=0.165, side=0.175, back=0.110))
        data = H.braids(octx, (cap["P"]["Basis"], cap["faces"]))
        obj = B.piece_object("Hair_braids", data, arm, names, B.principled("hair_braids", G.PREVIEW["hair_braids"], rough=0.45))
        hairs["hair_braids"] = obj
        if want("hair_braids"):
            out.append(obj)
    if want("hat_sun"):
        points = [B.coords(hairs[h]) for h in HAT_HAIRS if h in hairs]
        data = G.hat(octx, points)
        out.append(B.piece_object("Hat_sun", data, arm, names, B.principled("cloth_hat_sun", G.PREVIEW["hat_sun"], rough=0.8)))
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
    hairs = {piece_id(o.name): o for o in parts if o.name.startswith("Hair_")}
    # Frisuren, die es seit Schritt 4d aus Strähnen gibt (chibi_hair, nur Frauen): die alte Hülle fällt weg – bei den
    # Männern dient sie nur noch dem Hut als Maß (er bleibt, wie er war), bei den Frauen ersetzt die neue sie
    old = [o for o in parts if piece_id(o.name) in STRAND_HAIRS]
    parts = [o for o in parts if o not in old]
    if gender == "female":
        for o in old:
            del hairs[piece_id(o.name)]
    parts += build_garments(octx, arm, gender, hairs, wanted)
    for o in old:
        mesh = o.data
        bpy.data.objects.remove(o)
        bpy.data.meshes.remove(mesh)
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


def export_piece(pid, figures):
    """Ein Stück für alle gebauten Figuren in eine Datei schreiben."""
    bpy.ops.object.select_all(action="DESELECT")
    count = 0
    for arm, pieces in figures:
        if pid not in pieces:
            continue
        arm.select_set(True)
        pieces[pid].select_set(True)
        bpy.context.view_layer.objects.active = arm
        count += 1
    if count == 0:
        return
    path = os.path.join(OUT_DIR, pid + ".glb")
    # Stücke mit Muster-Koordinaten: Tangenten mitschreiben (Richtung der Muster für das Relief, chibi_cloth.gdshader)
    tangents = any("Pattern" in pieces[pid].data.uv_layers for _, pieces in figures if pid in pieces)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_skins=True,
                              export_morph=True, export_morph_normal=True, export_colors=True, export_tangents=tangents,
                              export_animations=False, export_extras=False, export_apply=False, export_yup=True,
                              export_image_format="AUTO")
    print(f"geschrieben: {pid} ({count} Figuren, {os.path.getsize(path) // 1024} KB)")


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


if __name__ == "__main__":
    main()
