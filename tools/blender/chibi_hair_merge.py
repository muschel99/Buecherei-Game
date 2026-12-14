"""Frisur zu einer Oberfläche verschmelzen (Wunsch der Entwicklerin vom 11.12.2026: „man schaut durch die einzelnen
Strähnen durch und sieht nur Kanten, die sich überschneiden“).

Die Strähnen aus chibi_hair sind einzelne geschlossene Schläuche, die wie Dachziegel übereinanderliegen. Wo zwei davon sich
flach schneiden, wechselt das Bild fleckig zwischen der oberen und der unteren Strähne, und die Schnittlinie ist zackig (die
Querschnitte sind Vielecke) – das sah aus, als schaute man durch die Strähnen hindurch. Darum werden alle Strähnen, die Haube
und die Haar-Teile der Dutts hier zu einem einzigen Körper verschmolzen (Voxel-Remesh von Blender: ein feines Raster, innen
oder außen je Punkt): Innen bleibt nichts übrig, jede Schnittlinie wird zu einer glatten Rille. Danach wird leicht geglättet
und auf eine feste Zahl Dreiecke vereinfacht (vorher 50 000 bis 98 000 je Frisur, meist im Innern unsichtbar).

Die Verschattung entsteht danach neu auf der fertigen Oberfläche: Rillen zwischen den Strähnen dunkler (Hohlkehle), Kämme
etwas heller, dazu die Strahlen-Verschattung (chibi_hair.bvh_ao) und der Grundton jeder Strähne (etwas heller oder dunkler,
vom nächsten Punkt der alten Strähne übernommen). Teile mit fester Farbe (Haarbänder, Schleifen, Haargummis) bleiben, wie sie
sind. Läuft in Blender (bpy, mathutils).
"""

import numpy as np

import bpy
from mathutils.kdtree import KDTree

VOXEL = 0.0016        # Rasterweite beim Verschmelzen (m): viel feiner als jede Rille zwischen zwei Strähnen (Strähnen
                      # sind 4–12 cm breit), grob genug für schnelles Rechnen
SMOOTH = 2            # so oft wird danach geglättet (Taubin: ohne zu schrumpfen) – die Treppchen des Rasters verschwinden,
                      # die Rillen bleiben scharf
TRIANGLES = 26000     # so viele Dreiecke behält eine Frisur ungefähr
HIDDEN = 0.004        # Flächen so tief im Kopf entfallen (wie chibi_outfit.HAIR_HIDDEN)
RELIEF_RADIUS = 0.012 # Rillen und Kämme bis etwa so breit (m) werden erkannt (Vergleich mit der stark geglätteten Fläche)
GROOVE = 0.45         # so viel dunkler wird es in einer tiefen Rille zwischen zwei Strähnen
GROOVE_DEPTH = (0.0004, 0.0035)   # ab/bis zu dieser Tiefe (m) unter der geglätteten Fläche beginnt bzw. ist die Rille ganz dunkel
RIDGE = 0.07          # so viel heller auf einem Kamm (gewölbte Mitte einer Strähne)
RIDGE_HEIGHT = (0.0004, 0.0030)   # ab/bis zu dieser Höhe (m) über der geglätteten Fläche
TONE_BLUR = 3         # der Grundton jeder Strähne wird so oft mit den Nachbarn gemittelt (keine harten Flecken)
CARVE_WIDTH = 0.0045  # Rille zwischen zwei Strähnen: so weit (m) reicht sie zu jeder Seite der Grenze …
CARVE_DEPTH = 0.0026  # … und so tief (m) ist sie in der Mitte (gerundet wie ein U)
SLIVER = 0.0040       # Flecken einer Strähne, die nirgends breiter sind als 2 × so viel (m), gehören zur Strähne daneben
                      # (Splitter, wo zwei Strähnen sich flach schneiden – sahen aus, als schaute man durch)
LENGTHWISE = 0.5      # eine Kante kreuzt eine Grenze „entlang der Strähne“, wenn sie höchstens so schräg (cos) zur Strähne
                      # läuft (nur dort wird eine Rille geschnitzt)
BRIGHTNESS = 0.86     # die verschmolzene Frisur insgesamt so viel dunkler (ohne die dunklen Ränder jeder Strähne wäre sie
                      # heller als vorher – die Haarfarben der Figuren sollen bleiben)


def triangles(F):
    """Vierecke (oder Dreiecke) → Dreiecke."""
    F = np.asarray(F, np.int64)
    if F.shape[1] == 3:
        return F
    return np.concatenate([F[:, [0, 1, 2]], F[:, [0, 2, 3]]])


def _object(name, V, F):
    """Blender-Objekt aus Ecken und Flächen (alle Flächen gleich viele Ecken)."""
    F = np.asarray(F, np.int32)
    n = F.shape[1]
    me = bpy.data.meshes.new(name)
    me.vertices.add(len(V))
    me.vertices.foreach_set("co", np.asarray(V, np.float32).ravel())
    me.loops.add(len(F) * n)
    me.loops.foreach_set("vertex_index", F.ravel())
    me.polygons.add(len(F))
    me.polygons.foreach_set("loop_start", np.arange(0, len(F) * n, n, dtype=np.int32))
    me.polygons.foreach_set("loop_total", np.full(len(F), n, np.int32))
    me.update(calc_edges=True)
    me.validate()
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def _evaluated(obj):
    """Ecken und Flächen des Objekts nach allen Modifikatoren (als Arrays); das Objekt wird danach gelöscht."""
    dg = bpy.context.evaluated_depsgraph_get()
    ev = obj.evaluated_get(dg)
    me = ev.to_mesh()
    V = np.zeros(len(me.vertices) * 3, np.float64)
    me.vertices.foreach_get("co", V)
    loops = np.zeros(len(me.loops), np.int64)
    me.loops.foreach_get("vertex_index", loops)
    start = np.zeros(len(me.polygons), np.int64)
    total = np.zeros(len(me.polygons), np.int64)
    me.polygons.foreach_get("loop_start", start)
    me.polygons.foreach_get("loop_total", total)
    ev.to_mesh_clear()
    data = obj.data
    bpy.data.objects.remove(obj)
    bpy.data.meshes.remove(data)
    faces = [loops[s:s + t] for s, t in zip(start, total)]
    tris = []
    for f in faces:
        for k in range(1, len(f) - 1):
            tris.append((f[0], f[k], f[k + 1]))
    return V.reshape(-1, 3), np.array(tris, np.int64)


def voxel_union(V, F, voxel=VOXEL):
    """Alle geschlossenen Körper in V/F zu einem: Oberfläche ihrer Vereinigung (Dreiecke)."""
    obj = _object("hair_union", V, F)
    m = obj.modifiers.new("Remesh", "REMESH")
    m.mode = "VOXEL"
    m.voxel_size = voxel
    m.adaptivity = 0.0
    m.use_smooth_shade = True
    return _evaluated(obj)


def decimate(V, F, target):
    """Auf etwa target Dreiecke vereinfachen (Kanten zusammenziehen; die Form bleibt, flache Stellen werden gröber)."""
    if len(F) <= target:
        return V, F
    obj = _object("hair_lean", V, F)
    m = obj.modifiers.new("Decimate", "DECIMATE")
    m.decimate_type = "COLLAPSE"
    m.ratio = target / len(F)
    m.use_collapse_triangulate = True
    return _evaluated(obj)


def drop_faces(V, F, keep):
    """Nur die Flächen mit keep behalten, unbenutzte Ecken entfernen. Liefert (V, F, alte Nummern der Ecken)."""
    F = F[keep]
    used = np.unique(F)
    remap = np.full(len(V), -1, np.int64)
    remap[used] = np.arange(len(used))
    return V[used], remap[F], used


def edges_of(F):
    e = np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]])
    e.sort(axis=1)
    return np.unique(e, axis=0)


def border_vertices(F, n):
    """Ecken am offenen Rand (Kanten mit nur einer Fläche)."""
    e = np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]])
    e.sort(axis=1)
    uniq, count = np.unique(e, axis=0, return_counts=True)
    out = np.zeros(n, bool)
    out[uniq[count == 1].ravel()] = True
    return out


def neighbor_mean(V, E):
    """Mittelpunkt der Nachbarn je Ecke (über die Kanten; V darf auch eine Zahl je Ecke sein)."""
    n = len(V)
    cnt = np.bincount(E[:, 0], minlength=n) + np.bincount(E[:, 1], minlength=n)
    cols = V.reshape(n, -1)
    acc = np.stack([np.bincount(E[:, 0], weights=cols[E[:, 1], k], minlength=n)
                    + np.bincount(E[:, 1], weights=cols[E[:, 0], k], minlength=n) for k in range(cols.shape[1])], axis=1)
    mean = acc / np.maximum(cnt, 1)[:, None]
    return mean.reshape(V.shape), cnt


def taubin(V, F, iterations=SMOOTH, lam=0.5, mu=-0.53, fixed=None):
    """Glätten ohne Schrumpfen (abwechselnd ein Schritt zur Mitte der Nachbarn und ein etwas größerer zurück)."""
    E = edges_of(F)
    V = V.copy()
    for _ in range(iterations):
        for f in (lam, mu):
            mean, _ = neighbor_mean(V, E)
            step = (mean - V) * f
            if fixed is not None:
                step[fixed] = 0.0
            V += step
    return V


def vertex_normals(V, F):
    n = np.zeros_like(V)
    fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
    for c in range(3):
        np.add.at(n, F[:, c], fn)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def relief(V, F, radius=None):
    """Höhe jeder Ecke über (positiv: Kamm) bzw. unter (negativ: Rille) der stark geglätteten Fläche (m, längs der
    Normalen) – nur das Feine: die Wölbung des ganzen Kopfs wird abgezogen. radius: so breite Rillen werden erkannt."""
    radius = RELIEF_RADIUS if radius is None else radius
    E = edges_of(F)
    length = np.linalg.norm(V[E[:, 0]] - V[E[:, 1]], axis=1).mean()
    steps = int(np.clip((radius / length) ** 2, 4, 400))
    W = V.copy()
    for _ in range(steps):
        W = 0.5 * W + 0.5 * neighbor_mean(W, E)[0]
    d = np.einsum("ij,ij->i", V - W, vertex_normals(V, F))
    dm = d.copy()
    for _ in range(steps):
        dm = 0.5 * dm + 0.5 * neighbor_mean(dm, E)[0]
    return d - dm


def blur(values, F, times):
    """Werte je Ecke so oft mit den Nachbarn mitteln."""
    E = edges_of(F)
    for _ in range(times):
        values = 0.5 * values + 0.5 * neighbor_mean(values, E)[0]
    return values


def visible_part(V, F, part, queries):
    """Zu welcher Strähne (bzw. welchem Teil) gehört die Oberfläche an jedem Punkt? Die nächste Fläche der alten Strähnen
    (BVH von Blender) – auf der verschmolzenen Oberfläche ist das immer die oberste, sichtbare."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromPolygons([tuple(p) for p in V], [tuple(int(i) for i in f) for f in F])
    face_part = part[F[:, 0]]
    out = np.zeros(len(queries), np.int64)
    for i, q in enumerate(queries):
        hit = tree.find_nearest(Vector(q))
        out[i] = face_part[hit[2]] if hit[2] is not None else -1
    return out


def components(E, labels):
    """Zusammenhängende Flecken gleicher Nummer (Kanten mit gleicher Nummer an beiden Enden): Fleck-Nummer je Ecke."""
    n = len(labels)
    parent = np.arange(n)
    same = E[labels[E[:, 0]] == labels[E[:, 1]]]
    a, b = same[:, 0], same[:, 1]
    while True:
        pa, pb = parent[a], parent[b]
        m = np.minimum(pa, pb)
        before = parent.copy()
        np.minimum.at(parent, pa, m)
        np.minimum.at(parent, pb, m)
        while True:
            jumped = parent[parent]
            if np.array_equal(jumped, parent):
                break
            parent = jumped
        if np.array_equal(parent, before):
            return parent


def border_distance(V, E, labels, reach, seeds=None):
    """Abstand (m, entlang der Kanten) jeder Ecke zur nächsten Grenze zwischen zwei Nummern (höchstens reach, sonst inf).
    seeds: nur diese Kanten zählen als Grenze (Maske je Kante, z. B. nur Grenzen entlang der Strähnen)."""
    n = len(V)
    length = np.linalg.norm(V[E[:, 0]] - V[E[:, 1]], axis=1)
    cross = labels[E[:, 0]] != labels[E[:, 1]]
    if seeds is not None:
        cross &= seeds
    d = np.full(n, np.inf)
    # die Grenze liegt in der Mitte der Kante
    np.minimum.at(d, E[cross, 0], 0.5 * length[cross])
    np.minimum.at(d, E[cross, 1], 0.5 * length[cross])
    steps = int(np.ceil(reach / max(length.mean(), 1e-6))) + 2
    for _ in range(steps):
        before = d.copy()
        np.minimum.at(d, E[:, 0], d[E[:, 1]] + length)
        np.minimum.at(d, E[:, 1], d[E[:, 0]] + length)
        if np.array_equal(before, d):
            break
    return d


def drop_slivers(V, E, labels, width=None, rounds=6):
    """Schmale Splitter und kleine Inseln einer Strähne (nirgends weiter als width von ihrem Rand) bekommen die Nummer der
    Strähne daneben."""
    width = SLIVER if width is None else width
    labels = labels.copy()
    for _ in range(rounds):
        d = border_distance(V, E, labels, 2.0 * width)
        comp = components(E, labels)
        widest = np.zeros(len(V))
        np.maximum.at(widest, comp, np.where(np.isinf(d), 1.0, d))
        thin = widest[comp] < width
        if not thin.any():
            break
        labels[thin] = -2
        # von den Nachbarn auffüllen (die Splitter liegen ganz in anderen Strähnen)
        for _ in range(400):
            todo = labels[E[:, 0]] == -2
            src = E[todo & (labels[E[:, 1]] != -2)]
            labels[src[:, 0]] = labels[src[:, 1]]
            todo = labels[E[:, 1]] == -2
            src = E[todo & (labels[E[:, 0]] != -2)]
            labels[src[:, 1]] = labels[src[:, 0]]
            if not (labels == -2).any():
                break
    return labels


def lengthwise(V, E, flow):
    """Je Kante: Läuft die Grenze, die sie kreuzt, entlang der Strähnen (1) oder quer (0)? Eine Kante quer zur Richtung der
    Strähne (flow, je Ecke) kreuzt eine Grenze entlang der Strähne. Ohne Richtung (Haube, Dutt-Kern): 1."""
    e = V[E[:, 1]] - V[E[:, 0]]
    e /= np.maximum(np.linalg.norm(e, axis=1, keepdims=True), 1e-12)
    f = flow[E[:, 0]] + flow[E[:, 1]] * np.sign(np.einsum("ij,ij->i", flow[E[:, 0]], flow[E[:, 1]]) + 1e-9)[:, None]
    norm = np.linalg.norm(f, axis=1)
    along = np.abs(np.einsum("ij,ij->i", e, f)) / np.maximum(norm, 1e-12)
    return np.where(norm > 0.5, along < LENGTHWISE, True)


def carve(V, F, labels, flow=None, width=None, depth=None):
    """Feine Rille entlang jeder Grenze zwischen zwei Strähnen (U-förmig, width zu jeder Seite, depth tief); mit flow
    (Richtung der Strähnen je Ecke) nur entlang der Strähnen – quer (wo eine gewellte Strähne über die nächste läuft oder
    eine Spitze aufliegt) bleibt die Oberfläche glatt, sonst wirkt das Haar zerknittert."""
    width = CARVE_WIDTH if width is None else width
    depth = CARVE_DEPTH if depth is None else depth
    E = edges_of(F)
    d = border_distance(V, E, labels, width, None if flow is None else lengthwise(V, E, flow))
    t = np.clip(d / width, 0.0, 1.0)
    dip = depth * (1.0 - t * t) ** 2
    return V - vertex_normals(V, F) * dip[:, None]


def nearest(points, queries):
    """Nummer des nächsten Punkts aus points für jede Anfrage (KD-Baum von Blender)."""
    tree = KDTree(len(points))
    for i, p in enumerate(points):
        tree.insert(p, i)
    tree.balance()
    return np.array([tree.find(q)[1] for q in queries], np.int64)


def smoothstep(a, b, x):
    t = np.clip((np.asarray(x, np.float64) - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def cinch(V, center, axis, radius, half, fold=0.06, reach=(1.9, 3.0)):
    """Haar an einem Haargummi oder Band zusammenziehen (Testrunde „Story“: „Haargummi durchsichtig“ – die verschmolzenen Strähnen
    waren am Band dicker als das Band selbst, es schaute nur in Fetzen heraus). Um die Achse des Bands bleibt das Haar innerhalb
    von radius (m), auf half (m) zu beiden Seiten, danach läuft es weich auf seine volle Dicke aus; feine Längsfalten (fold =
    Anteil) wie bei gerafftem Haar. Haar, das weiter als reach × radius von der Achse entfernt ist (ein herabhängender Zopf neben
    seinem Ansatz), bleibt, wo es ist. Liefert (Ecken, dickste Stelle am Band vorher in m)."""
    a = np.asarray(axis, np.float64)
    a = a / np.linalg.norm(a)
    d = V - np.asarray(center, np.float64)
    h = d @ a
    rad = d - h[:, None] * a
    r = np.linalg.norm(rad, axis=1)
    near = r < reach[1] * radius
    at_band = near & (np.abs(h) < 0.4 * half) & (r < reach[0] * radius)
    before = float(r[at_band].max()) if at_band.any() else 0.0
    ref = np.array((0.0, 0.0, 1.0)) if abs(a[2]) < 0.9 else np.array((1.0, 0.0, 0.0))
    e1 = np.cross(a, ref)
    e1 /= np.linalg.norm(e1)
    ang = np.arctan2(rad @ np.cross(a, e1), rad @ e1)
    goal = radius * (1.0 - fold * (0.5 + 0.5 * np.sin(9.0 * ang)))
    w = (1.0 - smoothstep(half, 3.0 * half, np.abs(h))) * (1.0 - smoothstep(reach[0] * radius, reach[1] * radius, r))
    new = np.where(r > goal, r - w * (r - goal), r)
    out = V.copy()
    out += rad * ((new / np.maximum(r, 1e-9)) - 1.0)[:, None]
    return out, before


def merge(V, F, color, info, head_field, voxel=None, target=None):
    """Haar-Teile von V/F (Ecken mit Deckkraft der Eckenfarbe ab 0,5 = Haar) zu einer Oberfläche verschmelzen; Teile mit
    fester Farbe unverändert dazu. info aus chibi_hair.assemble: base = Grundton je alter Ecke (Strähne), part = Nummer der
    Strähne je alter Ecke. Flächen tief im Kopf (head_field) entfallen. Entlang der sichtbaren Grenzen zwischen zwei Strähnen
    wird eine feine Rille geschnitzt (Splitter flacher Schnitte zählen zur Strähne daneben).
    Liefert (Ecken, Dreiecke, Grundton × Rillen/Kämme je Ecke, Eckenfarbe, Maske „ist Haar“, Nummer der sichtbaren Strähne
    bzw. des festen Teils je Ecke – -1 = keine; für die Feder-Knochen, chibi_hair_rig)."""
    voxel = VOXEL if voxel is None else voxel
    target = TRIANGLES if target is None else target
    base, part = info["base"], info["part"]
    V = np.asarray(V, np.float64)
    F = np.asarray(F, np.int64)
    hair_v = color[:, 3] >= 0.5
    hair_f = hair_v[F].all(axis=1)
    hv, hf, old = drop_faces(V, F, hair_f)
    uv, uf = voxel_union(hv, hf, voxel)
    # tief im Kopf: weg (dort sieht man nie hin; der Rand bleibt im Kopf verborgen)
    centers = uv[uf].mean(axis=1)
    uv, uf, _ = drop_faces(uv, uf, head_field.eval_points(centers) > -HIDDEN)
    fixed = border_vertices(uf, len(uv))
    uv = taubin(uv, uf, iterations=SMOOTH, fixed=fixed)
    # welche Strähne ist an jeder Stelle oben? Splitter weg, dann die Rillen schnitzen
    E = edges_of(uf)
    labels = drop_slivers(uv, E, visible_part(hv, triangles(hf), part[old], uv))
    flow = info["flow"][old][nearest(hv, uv)]
    uv = carve(uv, uf, labels, flow)
    uv = taubin(uv, uf, iterations=1, fixed=fixed)
    # an Haargummis und Bändern zusammenziehen (info["cinch"]: je Band Mitte, Achse, Halbmesser des Haars, halbe Breite)
    for center, axis, radius, half in info.get("cinch", ()):
        uv, before = cinch(uv, center, axis, radius, half)
        print(f"  Haargummi: Haar war dort {before * 1000:.0f} mm dick (Halbmesser), jetzt {radius * 1000:.0f} mm")
    # Rillen und Kämme auf dem feinen Netz messen, dann vereinfachen und übertragen
    rel = relief(uv, uf)
    # Grundton je sichtbarer Strähne (wechselt nur an den Rillen), in der Rille weich übergeblendet
    part_tone = np.ones(int(part.max()) + 1)
    part_tone[part[old]] = base[old]
    tone = blur(part_tone[np.maximum(labels, 0)], uf, TONE_BLUR)
    dv, df = decimate(uv, uf, target)
    near_fine = nearest(uv, dv)
    rel, tone = rel[near_fine], tone[near_fine]
    shade = BRIGHTNESS * tone * (1.0 - GROOVE * smoothstep(*GROOVE_DEPTH, -rel)) * (1.0 + RIDGE * smoothstep(*RIDGE_HEIGHT, rel))
    print(f"  verschmolzen: {len(hf)} Vierecke → {len(uf)} Dreiecke fein → {len(df)} Dreiecke; "
          f"{len(np.unique(labels))} sichtbare Strähnen; "
          f"Rillen tiefer als {GROOVE_DEPTH[1] * 1000:.1f} mm: {np.mean(-rel > GROOVE_DEPTH[1]) * 100:.1f} % der Ecken")
    # Teile mit fester Farbe (und alles, was nicht ganz Haar ist) dazu, als Dreiecke
    rest_f = ~hair_f
    rv, rf, rold = drop_faces(V, F, rest_f)
    rf = triangles(rf) if len(rf) else np.zeros((0, 3), np.int64)
    out_v = np.concatenate([dv, rv])
    out_f = np.concatenate([df, rf + len(dv)])
    out_shade = np.concatenate([shade, base[rold]])
    out_color = np.concatenate([np.ones((len(dv), 4)), color[rold]])
    is_hair = np.concatenate([np.ones(len(dv), bool), np.zeros(len(rv), bool)])
    out_part = np.concatenate([labels[near_fine], part[rold]]).astype(np.int64)
    return out_v, out_f, out_shade, out_color, is_hair, out_part
