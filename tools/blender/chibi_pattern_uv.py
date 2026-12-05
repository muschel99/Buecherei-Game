"""Muster-Koordinaten für die Kleidung der Chibi-Figuren (seit Schritt 3 von .scratch/outfits: Muster im Stoff).

Jede Ecke jeder Fläche bekommt (u, v) in Metern auf dem Stoff, zugeschnitten wie echte Kleidung:
- Rumpf (Oberteile, Rock, Latz): Vorder- und Rückenteil mit Seitennähten; v = Höhe, u = Bogenlänge um den Körper.
- Ärmel: ein Teil mit der Naht unten (dort, wo der hängende Arm am Körper liegt); v wie beim hängenden Arm (Schulterhöhe
  minus Abstand von der Schulter), u = um den Arm herum.
- Hosenbeine: je Bein Vorder- und Hinterteil mit Innen- und Außennaht, bis zum Bund hinauf (dort Mittelnaht vorn und
  hinten).
Die Nähte sind gerade Schnitte durch das Netz (cut_seams, Ebenen wie beim Zuschneiden) – so verlaufen sie glatt statt in
Zacken entlang der Flächen. Dazu je Ecke der Abstand zur nächsten Naht in m (Ziernähte, z. B. bei Jeans) und die Nummer
des Zuschnitt-Teils. Die Muster kleben so am Stoff: Sie dehnen sich mit dünn/dick und wandern beim Gehen nicht.

Godot liest beides als CUSTOM0 (glTF TEXCOORD_2 = u, v; TEXCOORD_3 = Nahtabstand, Teil; v jeweils als 1 - v) –
siehe chibi_cloth.gdshader. Die Tangenten (Richtung von u) rechnet der glTF-Export aus diesen Koordinaten.

Zuschnitt je Stück (data["pattern"] = layout):
  "top"       Rumpf + zwei Ärmel (T-Shirt, Pullover, Bluse)
  "bottom"    zwei Hosenbeine bis zum Bund (Hose)
  "dungarees" Hosenbeine bis zur Taille, darüber Latz und Träger als Rumpf
  "skirt"     nur Rumpf (Rock: Vorder- und Rückenteil)
"""

import math

import numpy as np

TORSO, ARM_L, ARM_R, LEG_L, LEG_R = range(5)
BIN = 0.01   # Höhenstreifen für den mittleren Umfang (m)


def _wrap(a):
    return (a + math.pi) % (2.0 * math.pi) - math.pi


def _limits(body):
    sx = abs(body.joints_arm["Left"]["shoulder"][0]) + 0.004
    waist = body.crotch + (0.30 if body.gender == "female" else 0.32) * body.T
    return sx, body.crotch + 0.25 * body.T, waist


def region_of(layout, body, c):
    """Zuschnitt-Bereich für Punkte c (Mittelpunkte der Flächen, (n, 3))."""
    c = np.atleast_2d(c)
    x, z = c[:, 0], c[:, 2]
    sx, arm_z, waist = _limits(body)
    reg = np.full(len(c), TORSO)
    if layout == "top":
        arm = (np.abs(x) > sx) & (z > arm_z)
        reg[arm & (x > 0)] = ARM_L
        reg[arm & (x <= 0)] = ARM_R
    elif layout == "bottom":
        reg[:] = np.where(x > 0, LEG_L, LEG_R)
    elif layout == "dungarees":
        leg = z < waist
        reg[leg & (x > 0)] = LEG_L
        reg[leg & (x <= 0)] = LEG_R
    return reg


def _mid_depth(p):
    """Mitte zwischen vorn und hinten (y), gemittelt über die Höhe – dort liegen die Seitennähte."""
    z = p[:, 2]
    lo = z.min()
    idx = ((z - lo) / BIN).astype(int)
    mids = [0.5 * (p[idx == i, 1].max() + p[idx == i, 1].min()) for i in np.unique(idx)]
    return float(np.median(mids))


def cut_seams(obj, layout, body):
    """Das Netz entlang der Nähte aufschneiden (gerade Ebenen wie beim Zuschneiden; Formregler, Gewichte und
    Koordinaten der neuen Ecken werden dazwischen gemittelt). Liefert je Fläche die Nummer des Zuschnitt-Teils
    (Bereich * 2 + 1 beim Rücken- bzw. Hinterteil)."""
    import bmesh
    me = obj.data
    bm = bmesh.new()
    bm.from_mesh(me)
    sx, arm_z, waist = _limits(body)

    def faces_where(pred):
        return [f for f in bm.faces if pred(np.array(f.calc_center_median()))]

    def cut(faces, co, no):
        if not faces:
            return
        edges = {e for f in faces for e in f.edges}
        verts = {v for f in faces for v in f.verts}
        bmesh.ops.bisect_plane(bm, geom=list(verts) + list(edges) + faces, dist=1e-7, plane_co=co, plane_no=no)

    def region_faces(region):
        return faces_where(lambda c: region_of(layout, body, c)[0] == region)

    # 1. Grenzen der Bereiche: Armloch, Mittelnaht der Hose, Taille der Latzhose
    if layout == "top":
        for s in (1.0, -1.0):
            cut(faces_where(lambda c, s=s: c[2] > arm_z and c[0] * s > 0), (s * sx, 0.0, 0.0), (1.0, 0.0, 0.0))
    elif layout == "bottom":
        cut(list(bm.faces), (0.0, 0.0, 0.0), (1.0, 0.0, 0.0))
    elif layout == "dungarees":
        cut(list(bm.faces), (0.0, 0.0, waist), (0.0, 0.0, 1.0))
        cut(faces_where(lambda c: c[2] < waist), (0.0, 0.0, 0.0), (1.0, 0.0, 0.0))
    # 2. Nähte in den Bereichen: Seitennähte (Rumpf), Innen- und Außennaht (Beine), Naht unter dem Ärmel
    planes = {}
    for region in (TORSO, LEG_L, LEG_R):
        faces = region_faces(region)
        if not faces:
            continue
        p = np.array([v.co[:] for v in {v for f in faces for v in f.verts}])
        planes[region] = _mid_depth(p)
        cut(faces, (0.0, planes[region], 0.0), (0.0, 1.0, 0.0))
    for region, side in ((ARM_L, "Left"), (ARM_R, "Right")):
        j = body.joints_arm[side]
        axis_y, axis_z = j["shoulder"][1], j["shoulder"][2]
        cut(faces_where(lambda c, r=region, az=axis_z: region_of(layout, body, c)[0] == r and c[2] < az),
            (0.0, axis_y, 0.0), (0.0, 1.0, 0.0))
    # beim Schneiden entstehen auch Fünfecke – die Tangenten (Relief) gibt es nur für Drei- und Vierecke
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    bm.to_mesh(me)
    centers = np.array([f.calc_center_median()[:] for f in bm.faces])
    bm.free()
    me.update()
    reg = region_of(layout, body, centers)
    back = np.zeros(len(centers), np.int64)
    for region, y in planes.items():
        m = reg == region
        back[m] = (centers[m, 1] > y).astype(np.int64)
    return reg * 2 + back


def _arm_coords(region, body, p):
    """Ärmel (T-Pose, Arm entlang x): Winkel um die Armachse (oben 0, vorn +π/2, unten zum Körper ±π), Höhe v wie
    beim hängenden Arm, Abstand zur Achse, Abstand von der Schulter."""
    j = body.joints_arm["Left" if region == ARM_L else "Right"]
    a0, a1 = j["shoulder"], j["wrist"]
    t = (a1 - a0) / np.linalg.norm(a1 - a0)
    along = (p - a0) @ t
    d = p - a0 - along[:, None] * t
    return np.arctan2(-d[:, 1], d[:, 2]), a0[2] - along, np.linalg.norm(d, axis=1), along


def _band_profile(key, values, how=np.median):
    """Wert je Streifen von key (geglättet, Lücken aufgefüllt) → Funktion key → Wert."""
    lo, hi = key.min(), key.max()
    n = max(2, int(math.ceil((hi - lo) / BIN)) + 1)
    idx = np.clip(((key - lo) / BIN).astype(int), 0, n - 1)
    prof = np.full(n, np.nan)
    for i in range(n):
        m = idx == i
        if m.any():
            prof[i] = how(values[m])
    ok = ~np.isnan(prof)
    prof = np.interp(np.arange(n), np.where(ok)[0], prof[ok])
    prof = np.convolve(np.pad(prof, 2, mode="edge"), np.ones(5) / 5.0, mode="valid")

    def at(k):
        return np.interp((k - lo) / BIN, np.arange(n), prof)
    return at


def pattern_layout(verts, polys, labels, body):
    """verts (n, 3) Ruhelage, polys = Flächen (Ecken-Indizes in Blenders Reihenfolge der Ecken), labels = Zuschnitt-Teil
    je Fläche (cut_seams). Liefert (uv je Ecke der Flächen (Anzahl Ecken, 2), Nahtabstand je Ecke (n,), Teil je Ecke)."""
    lens = np.array([len(f) for f in polys])
    loop_vert = np.concatenate([np.asarray(f) for f in polys])
    loop_face = np.repeat(np.arange(len(polys)), lens)
    centers = np.array([verts[f].mean(axis=0) for f in polys])
    uv = np.zeros((len(loop_vert), 2))
    for label in np.unique(labels):
        region, back = divmod(int(label), 2)
        faces_r = np.where(labels == label)[0]
        # der ganze Bereich (beide Teile) für Achse und Umfang – gleicher Umfang links und rechts der Naht
        faces_all = np.where(labels // 2 == region)[0]
        vids_all = np.unique(np.concatenate([np.asarray(polys[i]) for i in faces_all]))
        pa = verts[vids_all]
        if region in (ARM_L, ARM_R):
            ang_a, _, rad_a, along_a = _arm_coords(region, body, pa)
            r_at = _band_profile(along_a, rad_a)

            def coords(q, region=region, r_at=r_at):
                ang, v, _, along = _arm_coords(region, body, q)
                return ang, v, r_at(along)
            center = 0.0
        else:
            # senkrechte Achse: Rumpf in der Mitte, Beine durch das Hüftgelenk; vorn/hinten je Höhenstreifen halb
            # zwischen vorderster und hinterster Ecke
            cx = 0.0 if region == TORSO else body.joints_leg["Left" if region == LEG_L else "Right"]["hip"][0]
            side = -1.0 if region == LEG_R else 1.0
            yc = _band_profile(pa[:, 2], pa[:, 1], lambda a: 0.5 * (a.max() + a.min()))
            r_at = _band_profile(pa[:, 2], np.hypot(pa[:, 0] - cx, pa[:, 1] - yc(pa[:, 2])))

            def coords(q, cx=cx, side=side, yc=yc, r_at=r_at):
                # vorn 0, außen (Beine) bzw. links (Rumpf) +π/2
                ang = np.arctan2((q[:, 0] - cx) * side, -(q[:, 1] - yc(q[:, 2])))
                return ang, q[:, 2], r_at(q[:, 2])
            center = math.pi if back else 0.0
        sel = np.isin(loop_face, faces_r)
        ang_l, v_l, r_l = coords(verts[loop_vert[sel]])
        ang_c = coords(centers[loop_face[sel]])[0]
        # Winkel je Ecke: von der Mitte der Fläche aus weitergezählt (kein Sprung innerhalb einer Fläche), relativ zur
        # Mitte des Zuschnitt-Teils
        a = _wrap(ang_c - center) + _wrap(ang_l - ang_c)
        uv[sel, 0] = a * r_l
        uv[sel, 1] = v_l
    seam = _seam_distance(verts, polys, loop_vert, loop_face, uv)
    return uv, seam, labels[loop_face].astype(np.float64)


def _seam_distance(verts, polys, loop_vert, loop_face, uv, cap=0.05):
    """Abstand jeder Ecke zur nächsten Naht (Kante, an der die Muster-Koordinaten der beiden Flächen nicht passen)."""
    from mathutils import kdtree
    corner = {}
    for i, (f, v) in enumerate(zip(loop_face, loop_vert)):
        corner[(f, v)] = uv[i]
    edges = {}
    for fi, f in enumerate(polys):
        for k in range(len(f)):
            a, b = f[k], f[(k + 1) % len(f)]
            edges.setdefault((min(a, b), max(a, b)), []).append(fi)
    segs = []
    for (a, b), fs in edges.items():
        if len(fs) != 2:
            continue
        f0, f1 = fs
        if (np.abs(corner[(f0, a)] - corner[(f1, a)]).max() > 1e-5 or
                np.abs(corner[(f0, b)] - corner[(f1, b)]).max() > 1e-5):
            segs.append((a, b))
    n = len(verts)
    if not segs:
        return np.full(n, cap)
    segs = np.array(segs)
    A, B = verts[segs[:, 0]], verts[segs[:, 1]]
    mids = 0.5 * (A + B)
    tree = kdtree.KDTree(len(mids))
    for i, m in enumerate(mids):
        tree.insert(m, i)
    tree.balance()
    out = np.full(n, cap)
    for vi in range(n):
        p = verts[vi]
        best = cap
        for _, si, _ in tree.find_n(p, 8):
            a, ab = A[si], B[si] - A[si]
            t = np.clip((p - a) @ ab / max(ab @ ab, 1e-12), 0.0, 1.0)
            best = min(best, float(np.linalg.norm(p - (a + t * ab))))
        out[vi] = best
    return out
