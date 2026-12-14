"""Kleidungsstücke mit Details für die Chibi-Figuren (seit Schritt 2 von .scratch/outfits: Violettas Gärtner-Outfit).

Baut auf chibi_outfit auf (Hülle aus dem Körper, Saum im Shader) und ergänzt:
- Lagen auf einem Stück (patch): Brusttasche, Umschlag – aus der Außenseite des Stücks, ein Stück weiter außen.
- feste Teile (solid): Knöpfe, Rüschen, Schnürsenkel, Hutband – geschlossene Körper aus Vierecken. Gewichte und
  Formregler (dünn/dick) kommen von den nächsten Körper-Ecken, so bewegen sie sich mit. Feste Farbe je Ecke ("color":
  Deckkraft 0 = Stoff, 0,25 = Metall; ohne feste Farbe weiß mit Deckkraft 1 = Farbe aus Godot, chibi_cloth.gdshader).
- Hut: gedrehtes Profil, passt sich an die Frisuren darunter an (hat).
- Frisuren aus Strähnen (auch Violettas Zöpfe) seit Schritt 4d: chibi_hair.py.

Würde es in echt funktionieren? Knöpfe sitzen auf dem Stoff, Träger enden an Knöpfen, Rüschen wachsen aus dem Saum,
Schnürsenkel liegen auf dem Stiefel, Lagen liegen außen auf dem Stück, der Hut sitzt auf der Frisur.

Reines numpy (bis auf den Suchbaum aus mathutils); ctx = build_chibi.outfit_context(...).
"""

import math

import numpy as np

import chibi_outfit as O
import chibi_sdf as S

WHITE = np.array([1.0, 1.0, 1.0, 1.0])

# Farben (sRGB wie im Malprogramm; fixed() rechnet sie für die Ecken um)
PEARL = (0.94, 0.91, 0.84)        # Blusenknöpfe
BRASS = (0.80, 0.62, 0.30)        # Knöpfe der Latzhose
SOCK = (0.92, 0.87, 0.76)         # cremefarbene Socken
LACE = (0.80, 0.68, 0.50)         # Schnürsenkel
HAT_BAND = (0.52, 0.27, 0.13)     # Band am Sonnenhut

# Vorschau-Farben (Kontrollbilder in Blender; in Godot frei wählbar)
PREVIEW = {"shoes_loafer": (0.36, 0.16, 0.12), "shoes_mary_jane": (0.13, 0.12, 0.12), "boots_chelsea": (0.42, 0.27, 0.16),
           "skirt_pleated": (0.42, 0.20, 0.18), "skirt_midi": (0.55, 0.38, 0.22), "trousers_wide": (0.30, 0.38, 0.52),
           "blouse_collar": (0.95, 0.93, 0.88), "turtleneck": (0.42, 0.18, 0.18), "blouse_puff": (0.93, 0.88, 0.76), "dungarees": (0.56, 0.64, 0.50), "boots_lace": (0.50, 0.32, 0.18),
           "hair_braids": (0.30, 0.19, 0.12), "hat_sun": (0.82, 0.46, 0.20),
           "cardigan": (0.66, 0.47, 0.32), "blazer": (0.16, 0.34, 0.32)}


def srgb_to_linear(c):
    c = np.asarray(c, np.float64)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def fixed(rgb, metal=False):
    """Feste Farbe je Ecke (linear, Deckkraft 0 = Stoff, 0,25 = Metall)."""
    return np.concatenate([srgb_to_linear(rgb), [0.25 if metal else 0.0]])


# ---------------------------------------------------------------------------------------------
# Körper abtasten
# ---------------------------------------------------------------------------------------------

def body_surface(field, origins, dirs, r_max=0.4):
    """Punkte auf der Oberfläche: von origins (innen) entlang dirs bis zum Rand (Halbieren)."""
    origins = np.atleast_2d(np.asarray(origins, np.float64))
    dirs = np.atleast_2d(np.asarray(dirs, np.float64))
    dirs = dirs / np.linalg.norm(dirs, axis=1, keepdims=True)
    lo = np.zeros(len(origins))
    hi = np.full(len(origins), r_max)
    for _ in range(34):
        mid = 0.5 * (lo + hi)
        inside = field.eval_points(origins + dirs * mid[:, None]) < 0
        lo = np.where(inside, mid, lo)
        hi = np.where(inside, hi, mid)
    return origins + dirs * hi[:, None]


def first_surface(field, origins, dirs, r_max=0.35, step=0.002):
    """Wie body_surface, aber der erste Austritt aus dem Körper (nach oben kommt hinter der Schulter noch der Kopf)."""
    origins = np.atleast_2d(np.asarray(origins, np.float64))
    dirs = np.atleast_2d(np.asarray(dirs, np.float64))
    dirs = dirs / np.linalg.norm(dirs, axis=1, keepdims=True)
    t = np.arange(0.0, r_max, step)
    outside = field.eval_points((origins[:, None] + dirs[:, None] * t[None, :, None]).reshape(-1, 3)) > 0
    k = np.argmax(outside.reshape(len(origins), -1), axis=1)
    lo, hi = t[np.maximum(k - 1, 0)], t[k]
    for _ in range(16):
        mid = 0.5 * (lo + hi)
        inside = field.eval_points(origins + dirs * mid[:, None]) < 0
        lo, hi = np.where(inside, mid, lo), np.where(inside, hi, mid)
    return origins + dirs * hi[:, None]


def from_body(ctx, pts, k=6):
    """Gewichte, Versatz je Formregler und Verschattung für Punkte nahe am Körper (aus den k nächsten Körper-Ecken)."""
    from mathutils import kdtree
    base = ctx["P"]["Basis"]
    if "_kd" not in ctx:
        tree = kdtree.KDTree(len(base))
        for i, p in enumerate(base):
            tree.insert(p, i)
        tree.balance()
        ctx["_kd"] = tree
    tree = ctx["_kd"]
    shapes = [s for s in ctx["P"] if s != "Basis"]
    W = np.zeros((len(pts), ctx["W"].shape[1]))
    D = {s: np.zeros((len(pts), 3)) for s in shapes}
    ao = np.zeros(len(pts))
    for i, p in enumerate(pts):
        found = tree.find_n(p, k)
        idx = np.array([f[1] for f in found])
        d = np.array([f[2] for f in found])
        w = 1.0 / (d + 1e-3) ** 2
        w /= w.sum()
        W[i] = w @ ctx["W"][idx]
        for s in shapes:
            D[s][i] = w @ (ctx["P"][s][idx] - base[idx])
        ao[i] = w @ ctx["ao"][idx]
    return W, D, ao


# ---------------------------------------------------------------------------------------------
# Netze aus Vierecken (jedes Teil ein geschlossener Körper)
# ---------------------------------------------------------------------------------------------

def signed_volume(v, f):
    a, b, c, d = (v[f[:, i]] for i in range(4))
    return (np.einsum("ij,ij->i", a, np.cross(b, c)) + np.einsum("ij,ij->i", a, np.cross(c, d))).sum() / 6.0


def outward(v, f):
    """Flächen so drehen, dass sie nach außen zeigen (alle gleich herum gebaut, nur das Vorzeichen fehlt)."""
    return f if signed_volume(v, f) > 0 else f[:, ::-1].copy()


def cube_sphere(n=3):
    """Einheitskugel aus Vierecken (aufgeblasener Würfel)."""
    verts, faces, index = [], [], {}

    def vid(p):
        key = tuple(np.round(p, 6))
        if key not in index:
            index[key] = len(verts)
            verts.append(p)
        return index[key]

    g = np.linspace(-1.0, 1.0, n + 1)
    for axis in range(3):
        u, w = (axis + 1) % 3, (axis + 2) % 3
        for sign in (-1.0, 1.0):
            ids = np.empty((n + 1, n + 1), np.int64)
            for i, a in enumerate(g):
                for j, b in enumerate(g):
                    p = np.zeros(3)
                    p[axis], p[u], p[w] = sign, a, b
                    ids[i, j] = vid(p)
            for i in range(n):
                for j in range(n):
                    q = [ids[i, j], ids[i + 1, j], ids[i + 1, j + 1], ids[i, j + 1]]
                    faces.append(q if sign > 0 else q[::-1])
    v = np.array(verts)
    v /= np.linalg.norm(v, axis=1, keepdims=True)
    return v, np.array(faces, np.int64)


def frame(normal):
    """Zwei Richtungen quer zu normal."""
    n = normal / np.linalg.norm(normal)
    ref = np.array([0.0, 0.0, 1.0]) if abs(n[2]) < 0.9 else np.array([1.0, 0.0, 0.0])
    a = np.cross(n, ref)
    a /= np.linalg.norm(a)
    return a, np.cross(n, a)


def ellipsoid(center, normal, radius, thickness, n=3):
    """Flache Linse (Knopf): radius quer, thickness entlang normal."""
    v, f = cube_sphere(n)
    a, b = frame(normal)
    nn = normal / np.linalg.norm(normal)
    p = center + v[:, :1] * a * radius + v[:, 1:2] * b * radius + v[:, 2:3] * nn * (thickness / 2.0)
    return p, outward(p, f)


def tube(points, radius, sides=6, closed=False, hint=None):
    """Röhre entlang eines Wegs (Schnürsenkel, Schleifen). sides gerade; offene Enden mit Kappe."""
    pts = np.asarray(points, np.float64)
    m = len(pts)
    r = np.broadcast_to(np.asarray(radius, np.float64), (m,))
    if closed:
        t = np.roll(pts, -1, axis=0) - np.roll(pts, 1, axis=0)
    else:
        t = np.gradient(pts, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    if hint is not None:
        N = hint - t * (t @ hint)[:, None]
        N /= np.linalg.norm(N, axis=1, keepdims=True)
    else:
        N = [frame(t[0])[0]]
        for i in range(1, m):
            q = N[-1] - t[i] * np.dot(N[-1], t[i])
            N.append(q / np.linalg.norm(q))
        N = np.array(N)
    B = np.cross(t, N)
    ang = 2.0 * math.pi * np.arange(sides) / sides
    ring = pts[:, None, :] + r[:, None, None] * (np.cos(ang)[None, :, None] * N[:, None, :] +
                                                 np.sin(ang)[None, :, None] * B[:, None, :])
    verts = list(ring.reshape(-1, 3))
    faces = []
    for i in range(m if closed else m - 1):
        i2 = (i + 1) % m
        for k in range(sides):
            k2 = (k + 1) % sides
            faces.append([i * sides + k, i * sides + k2, i2 * sides + k2, i2 * sides + k])
    if not closed:
        for end, sign in ((0, -1.0), (m - 1, 1.0)):
            c = len(verts)
            verts.append(pts[end] + sign * t[end] * r[end] * 0.35)
            base = end * sides
            for k in range(0, sides, 2):
                q = [c, base + k, base + (k + 1) % sides, base + (k + 2) % sides]
                faces.append(q if sign > 0 else q[::-1])
    v = np.array(verts)
    return v, outward(v, np.array(faces, np.int64))


def strip_ring(rings_outer, thickness_dirs, thick):
    """Geschlossener Streifen aus Ringen (Rüsche, Band): rings_outer (Ringe, Ecken je Ring, 3) ist die Außenseite,
    die Innenseite liegt thick weiter innen (thickness_dirs zeigt nach außen); Ränder oben und unten geschlossen."""
    R, n = rings_outer.shape[:2]
    outer = rings_outer.reshape(-1, 3)
    inner = (rings_outer - thickness_dirs * thick).reshape(-1, 3)
    v = np.concatenate([outer, inner])
    off = R * n
    faces = []
    for j in range(R - 1):
        for k in range(n):
            k2 = (k + 1) % n
            a, b, c, d = j * n + k, j * n + k2, (j + 1) * n + k2, (j + 1) * n + k
            faces.append([a, b, c, d])
            faces.append([off + d, off + c, off + b, off + a])
    for j, flip in ((0, True), (R - 1, False)):
        for k in range(n):
            k2 = (k + 1) % n
            q = [j * n + k, off + j * n + k, off + j * n + k2, j * n + k2]
            faces.append(q[::-1] if flip else q)
    f = np.array(faces, np.int64)
    return v, outward(v, f)


def revolve(profile, segs, place):
    """Gedrehtes Profil von Pol zu Pol (erster und letzter Punkt auf der Achse). place(entry, winkel) → Punkt."""
    ang = 2.0 * math.pi * np.arange(segs) / segs
    verts = [place(profile[0], 0.0)]
    for entry in profile[1:-1]:
        verts += [place(entry, a) for a in ang]
    verts.append(place(profile[-1], 0.0))
    rings = len(profile) - 2
    last = len(verts) - 1
    faces = []
    for k in range(0, segs, 2):
        faces.append([0, 1 + (k + 2) % segs, 1 + (k + 1) % segs, 1 + k])
    for j in range(rings - 1):
        a0, b0 = 1 + j * segs, 1 + (j + 1) * segs
        for k in range(segs):
            k2 = (k + 1) % segs
            faces.append([a0 + k, a0 + k2, b0 + k2, b0 + k])
    lb = 1 + (rings - 1) * segs
    for k in range(0, segs, 2):
        faces.append([last, lb + k, lb + (k + 1) % segs, lb + (k + 2) % segs])
    v = np.array(verts)
    return v, outward(v, np.array(faces, np.int64))


def revolve_loop(profile, segs, place):
    """Gedrehtes geschlossenes Profil ohne Pol (Ring, z. B. Hutband)."""
    ang = 2.0 * math.pi * np.arange(segs) / segs
    verts = [place(entry, a) for entry in profile for a in ang]
    n = len(profile)
    faces = []
    for j in range(n):
        j2 = (j + 1) % n
        for k in range(segs):
            k2 = (k + 1) % segs
            faces.append([j * segs + k, j * segs + k2, j2 * segs + k2, j2 * segs + k])
    v = np.array(verts)
    return v, outward(v, np.array(faces, np.int64))


# ---------------------------------------------------------------------------------------------
# Stücke zusammensetzen
# ---------------------------------------------------------------------------------------------

def shell_piece(ctx, cuts, offset, smooth=10, floor=False, color=None, lip=O.LIP, recut=False, calm=None):
    """Hülle aus dem Körper (chibi_outfit.shell) mit Farbe je Ecke; lip = Dicke des Stoffs am Saum, recut und calm siehe shell."""
    d = O.shell(ctx["P"], ctx["faces"], ctx["W"], ctx["ao"], cuts=cuts, offset=offset, fields=ctx["fields"],
                shifts=ctx["shifts"], smooth=smooth, floor=floor, lip=lip, recut=recut, calm=calm)
    d["color"] = np.tile(WHITE if color is None else color, (len(d["margin"]), 1))
    return d


def patch(ctx, data, region, lift, smooth=3, color=None, rim_dark=0.0, rim_width=0.004, within=None):
    """Lage auf der Außenseite eines Stücks (Umschlag, Bündchen): dort, wo region >= 0, lift weiter außen (mehr als
    chibi_outfit.INNER, sonst wäre der Rand dünner als nichts). Eigene Schnittlinie = eigener glatter Saum. Nur für breite Lagen mit
    geraden Kanten: Die Lage übernimmt die Vierecke des Stücks (knapp 1 cm groß) – schmale Bänder und Kragen mit edge_band und
    collar_strip bauen, sonst sinken sie stückweise ein.
    rim_dark: am Rand so viel dunkler (Naht und Schatten – sonst sieht man eine Lage in derselben Farbe kaum), auf rim_width
    nach innen auslaufend. Den Rand zeichnet der Shader aus dem Abstand zur Schnittlinie; dafür steht in "rim" (2. Wert der
    ersten Texturkoordinate): ganze Zahl = Breite in halben mm, Rest = Stärke.
    within: endet so viel m vor dem Saum des Stücks selbst (für Lagen, die bis an ihn reichen – sonst endet die Lage am Rand
    des Netzes, und der ist zackig)."""
    m, fo = data["n_outer"], data["f_outer"]
    P = {s: p[:m] for s, p in data["P"].items()}
    cuts = [region]
    if within is not None:
        edge = data["margin"][:m] - within
        cuts.append(lambda p: edge)

    d = O.shell(P, data["faces"][:fo], data["W"][:m], data["ao"][:m], cuts=cuts, offset=lambda p, n: np.full(len(p), lift),
                fields=ctx["fields"], shifts=data["shift"], smooth=smooth, halves=False, lip=lift, lining=-0.0003)
    d["color"] = np.tile(WHITE if color is None else color, (len(d["margin"]), 1))
    if rim_dark > 0.0:
        d["rim"] = np.full(len(d["margin"]), round(rim_width * 2000.0) + rim_dark)
    return d


def outward(verts, faces):
    """Geschlossene Teile so drehen, dass alle Flächen nach außen zeigen (Testrunde „Story“: Haargummis, Schleifen und die
    Rüschen der Puffärmel waren auf links gedreht – Godot zeichnet nur Außenseiten, man sah durch sie hindurch). Je
    zusammenhängendem Teil entscheidet sein Rauminhalt; offene Teile (Stoffbahnen) bleiben, wie sie sind."""
    verts, faces = np.asarray(verts, np.float64), np.array(faces, np.int64)
    part = np.arange(len(verts))
    while True:
        low = part[faces].min(axis=1)
        new = part.copy()
        np.minimum.at(new, faces.ravel(), np.repeat(low, faces.shape[1]))
        new = new[new]
        if np.array_equal(new, part):
            break
        part = new
    owner = part[faces[:, 0]]
    for k in np.unique(owner):
        mine = owner == k
        f = faces[mine]
        edges = np.sort(np.stack([f, np.roll(f, -1, axis=1)], axis=-1).reshape(-1, 2), axis=1)
        if (np.unique(edges, axis=0, return_counts=True)[1] % 2).any():
            continue
        q = verts[f] - verts[f[0, 0]]
        volume = sum(np.einsum("ij,ij->i", q[:, 0], np.cross(q[:, i], q[:, i + 1])).sum() for i in range(1, f.shape[1] - 1))
        if volume < 0.0:
            faces[mine] = f[:, ::-1]
    return faces


def solid(ctx, verts, faces, color=None, ao_scale=0.5):
    """Festes Teil (Knopf, Rüsche …): Gewichte und Formregler von den nächsten Körper-Ecken."""
    W, D, ao = from_body(ctx, verts)
    P = {"Basis": verts}
    for s, dv in D.items():
        P[s] = verts + dv
    n = len(verts)
    return {"P": P, "faces": outward(verts, faces), "W": W, "ao": 1.0 - ao_scale * (1.0 - ao), "height": verts[:, 2],
            "margin": np.ones(n), "color": np.tile(WHITE if color is None else color, (n, 1))}


def merge(parts):
    """Mehrere Teile zu einem Stück (gleiche Formregler)."""
    out = {"P": {s: [] for s in parts[0]["P"]}, "faces": [], "W": [], "ao": [], "height": [], "margin": [],
           "color": [], "rim": []}
    base = 0
    for d in parts:
        n = len(d["margin"])
        for s in out["P"]:
            out["P"][s].append(d["P"][s])
        out["faces"].append(d["faces"] + base)
        for key in ("W", "ao", "height", "margin", "color"):
            out[key].append(d[key])
        out["rim"].append(d.get("rim", np.zeros(n)))
        base += n
    res = {"P": {s: np.concatenate(v) for s, v in out["P"].items()}, "faces": np.concatenate(out["faces"])}
    for key in ("W", "ao", "height", "margin", "color", "rim"):
        res[key] = np.concatenate(out[key])
    return res


def outer_normals(data):
    m, fo = data["n_outer"], data["f_outer"]
    return O.vertex_normals(data["P"]["Basis"][:m], data["faces"][:fo])


def hit_piece(data, origin, direction, max_dist=np.inf):
    """Wo ein Strahl (origin innen, direction nach außen) ein Stück verlässt: der äußerste Treffer auf der Außenseite
    (Dreiecke der Vierecke, Möller-Trumbore) bis max_dist (m; sonst trifft ein Strahl zur Innenseite eines Fußes auch den
    anderen Fuß). Liefert (Punkt, Normale der getroffenen Fläche, ihre drei Ecken, deren Anteile am Punkt)."""
    fo = data["f_outer"]
    p = data["P"]["Basis"]
    f = data["faces"][:fo]
    o = np.asarray(origin, np.float64)
    d = np.asarray(direction, np.float64)
    d /= np.linalg.norm(d)
    best_t, best = -1.0, None
    for tri in (f[:, [0, 1, 2]], f[:, [0, 2, 3]]):
        a, b, c = p[tri[:, 0]], p[tri[:, 1]], p[tri[:, 2]]
        e1, e2 = b - a, c - a
        h = np.cross(d, e2)
        det = np.einsum("ij,ij->i", e1, h)
        ok = np.abs(det) > 1e-12
        inv = np.where(ok, 1.0 / np.where(ok, det, 1.0), 0.0)
        sv = o - a
        u = np.einsum("ij,ij->i", sv, h) * inv
        q = np.cross(sv, e1)
        v = (q @ d) * inv
        t = np.einsum("ij,ij->i", e2, q) * inv
        hit = ok & (u >= 0) & (v >= 0) & (u + v <= 1) & (t > 0) & (t < max_dist)
        if hit.any():
            i = np.where(hit)[0][np.argmax(t[hit])]
            if t[i] > best_t:
                n = np.cross(e1[i], e2[i])
                n /= np.linalg.norm(n)
                best_t, best = t[i], (n if n @ d > 0 else -n, tri[i], np.array([1.0 - u[i] - v[i], u[i], v[i]]))
    if best is None:
        raise ValueError(f"hit_piece: kein Treffer von {o} in Richtung {d}")
    return (o + d * best_t,) + best


def on_piece(data, origin, direction, max_dist=np.inf):
    """Wie hit_piece, nur (Punkt, Normale)."""
    return hit_piece(data, origin, direction, max_dist)[:2]


def button_at(ctx, centers, normals, W, radius, thickness, color):
    """Knopf: Mitte und Richtung je Form (dict), überall dieselben Gewichte W – so sitzt er in jeder Form richtig auf dem Stoff
    und verzieht sich nicht."""
    n0 = normals["Basis"] / np.linalg.norm(normals["Basis"])
    v, f = ellipsoid(centers["Basis"], n0, radius, thickness)
    d = solid(ctx, v, f, color, ao_scale=0.2)
    P = {}
    for s, c in centers.items():
        # dieselben Ecken, auf kürzestem Weg von n0 nach n gedreht
        n = normals[s] / np.linalg.norm(normals[s])
        q, axis = v - centers["Basis"], np.cross(n0, n)
        P[s] = c + q * (n0 @ n) + np.cross(axis, q) + np.outer(q @ axis, axis) / (1.0 + n0 @ n)
    d["P"] = P
    d["W"] = np.tile(W, (len(v), 1))
    return d


def button(ctx, main, origin, direction, lift, radius, thickness, color):
    """Knopf auf der Außenseite eines Stücks (Strahl wie bei hit_piece), lift über dem Stoff."""
    m, fo = main["n_outer"], main["f_outer"]
    tri, share = hit_piece(main, origin, direction)[2:]
    centers, normals = {}, {}
    for s, p in main["P"].items():
        n = share @ O.vertex_normals(p[:m], main["faces"][:fo])[tri]
        n /= np.linalg.norm(n)
        centers[s], normals[s] = share @ p[tri] + n * lift, n
    return button_at(ctx, centers, normals, share @ main["W"][tri], radius, thickness, color)


def pin(part, base, index):
    """Kleinteil (Schnalle) fest auf eine Ecke von base setzen: Es macht deren Formen und Bewegungen mit, ohne sich zu verziehen."""
    v = part["P"]["Basis"]
    part["P"] = {s: v + (base["P"][s][index] - base["P"]["Basis"][index]) for s in part["P"]}
    part["W"] = np.tile(base["W"][index], (len(v), 1))
    return part


def _shoulder(body):
    """Etwas mehr Luft oben an den Schultern (wie chibi_outfit.garment_specs)."""
    nb = body.neck_base
    return lambda p: 0.0065 * O.smoothstep(nb - 0.085, nb - 0.035, p[:, 2]) * O.smoothstep(0.025, 0.055, np.abs(p[:, 0]))


def _over_waist(body):
    """Etwas mehr Luft unten über dem Bund (wie beim T-Shirt): sonst drückt der Hosenknopf durch die Bluse."""
    waist = body.crotch + 0.30 * body.T
    return lambda p: 0.0028 * (1.0 - O.smoothstep(waist + 0.01, waist + 0.07, p[:, 2]))


def _arm_axis(body, side, x):
    """Punkt auf der Armachse (T-Pose: Arme waagerecht) bei |x| = x."""
    j = body.joints_arm["Left" if side > 0 else "Right"]
    a, b = j["shoulder"], j["wrist"]
    t = (x - abs(a[0])) / (abs(b[0]) - abs(a[0]))
    return a + (b - a) * t


def _leg_axis(body, side, z):
    """Punkt auf der Beinachse bei Höhe z (zwischen Knöchel und Knie)."""
    j = body.joints_leg["Left" if side > 0 else "Right"]
    a, b = j["ankle"], j["knee"]
    t = (z - a[2]) / (b[2] - a[2])
    return a + (b - a) * t


# ---------------------------------------------------------------------------------------------
# Rüschenbluse mit Puffärmeln
# ---------------------------------------------------------------------------------------------

def cloth_edge_x(data, z, side, start, direction=(0.0, -1.0, 0.0), y=-0.02, step=0.0006, reach=0.05):
    """Wo der Stoff eines vorn offenen Stücks in Höhe z wirklich anfängt (|x| ab start nach außen gesucht, dort wo der Shader ihn
    nicht mehr wegschneidet: margin >= 0). Die Schnittlinie ist an der Haut ausgemessen, der Stoff liegt weiter außen – dort
    verschiebt sie sich um ein paar mm."""
    for k in range(int(reach / step)):
        x = start + k * step
        try:
            tri, share = hit_piece(data, (side * x, y, z), direction)[2:]
        except ValueError:
            continue
        if share @ data["margin"][tri] >= 0.0:
            return x
    raise ValueError(f"cloth_edge_x: kein Stoff in Höhe {z}")


def neck_base_line(ctx, neck, segs, beyond=0.005):
    """Grundlinie eines Kragens: rundum beyond (m) außerhalb des Halsausschnitts (neck wie bei chibi_outfit.neck_opening). An
    den Seiten steigt sie mit dem Hals an – auf gleicher Höhe wie vorn läge sie dort weit draußen auf der flachen Schulter und
    hinge am Arm. Liefert: Winkel a (0 = vorn), Richtungen d waagerecht nach außen, skin(z) = Haut je Winkel in Höhe z,
    Höhe der Linie je Winkel, around(werte, n) = n-mal rundum glätten."""
    field, nb = ctx["fields"]["Basis"], ctx["body"].neck_base
    rx, ry_back, ry_front = neck[:3]
    a = 2.0 * math.pi * np.arange(segs) / segs
    d = np.stack([np.sin(a), -np.cos(a), np.zeros(segs)], axis=1)

    def around(values, times):
        for _ in range(times):
            values = 0.5 * values + 0.25 * (np.roll(values, 1) + np.roll(values, -1))
        return values

    def skin(z):
        c = np.stack([np.zeros(segs), np.full(segs, O.NECK_Y), np.broadcast_to(z, (segs,))], axis=1)
        return body_surface(field, c, d, 0.3)
    r_edge = 1.0 / np.hypot(np.sin(a) / rx, np.cos(a) / np.where(np.cos(a) > 0.0, ry_front, ry_back)) + beyond
    levels = nb + np.arange(0.0, 0.0346, 0.0015)
    fits = np.array([np.hypot(s[:, 0], s[:, 1] - O.NECK_Y) <= r_edge for s in (skin(z) for z in levels)])
    fits[-1] = True
    return a, d, skin, around(levels[np.argmax(fits, axis=0)], 16), around


def neck_rings(ctx, main, line, off, z_top, rows, lift):
    """Ringe eines Kragens von der Grundlinie (line aus neck_base_line) bis zur Höhe z_top je Winkel: off = Abstand des Stücks
    von der Haut, darauf lift(t, a) (t = 0 unten … 1 oben). Unten quer zur Haut (der Kragen liegt auf dem Stück main), oben
    waagerecht vom Hals weg. Liefert (Ringe, Richtungen) für strip_ring."""
    field = ctx["fields"]["Basis"]
    a, d, skin, z_bot, around = line

    def cloth(surf, out):
        # wirklicher Abstand der Außenseite (das Stück ist geglättet und spannt über die Mulde am Halsansatz)
        res = off(surf, None)
        for i in range(len(surf)):
            try:
                res[i] = max(res[i], (hit_piece(main, surf[i] - out[i] * 0.02, out[i], 0.045)[0] - surf[i]) @ out[i])
            except ValueError:      # im Ausschnitt ist kein Stoff
                pass
        return res
    rings, dirs = [], []
    for j in range(rows + 1):
        t = j / rows
        surf = skin(z_bot + (z_top - z_bot) * t)
        up = float(O.smoothstep(0.0, 0.5, t))
        out = S.normals(field, surf) * (1.0 - up) + d * up
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        rings.append(surf + out * (around(cloth(surf, out) if t < 0.45 else off(surf, None), 8) + lift(t, a))[:, None])
        dirs.append(out)
    return np.array(rings), np.array(dirs)


def blouse_puff(ctx):
    """Cremefarbene Bluse: Puffärmel bis unter den Ellbogen mit Rüsche, kleiner Rüschenkragen, Perlmuttknöpfe.
    Fällt locker über Hose und Rock; unter der Latzhose liegt sie darunter (`over_top`)."""
    b = ctx["body"]
    field = ctx["fields"]["Basis"]
    cr, T, nb, sx = b.crotch, b.T, b.neck_base, b.shoulder_x
    ua, fa = b.upper_arm, b.fore_arm
    elbow = sx + ua
    cut_x = elbow + 0.42 * fa
    sh, low = _shoulder(b), _over_waist(b)

    def off(p, n):
        ax = np.abs(p[:, 0])
        puff = 0.019 * O.smoothstep(sx - 0.004, sx + 0.050, ax) * (1.0 - O.smoothstep(sx + 0.40 * ua, sx + 0.85 * ua, ax))
        gather = 0.008 * O.smoothstep(elbow - 0.01, cut_x, ax)
        return 0.0095 + sh(p) + low(p) + puff + gather

    neck = (0.061, 0.056, 0.064, 0.005, -0.006)
    opening = O.neck_opening(b, *neck)
    off_neck = O.snug_neck(off, opening, 0.0075)
    cuts = [lambda p: p[:, 2] - (cr + 0.10 * T), O.neckline(b, *neck), lambda p: cut_x - np.abs(p[:, 0])]
    main = shell_piece(ctx, cuts, off_neck, smooth=10)
    # Schatten des Kragens auf der Bluse
    main["ao"] = main["ao"] * (1.0 - 0.22 * (1.0 - O.smoothstep(0.006, 0.024, opening(main["P"]["Basis"]))))
    parts = [main]
    segs, rings = 54, 5
    ang = 2.0 * math.pi * np.arange(segs) / segs
    # Rüschen an den Ärmeln: wachsen aus dem Saum heraus und fallen weit über den Unterarm
    for side in (1, -1):
        length = 0.030
        ring_pts, dirs = [], []
        for j in range(rings + 1):
            t = j / rings
            x = cut_x - 0.008 + length * t
            c = _arm_axis(b, side, x)
            d = np.stack([np.zeros(segs), np.cos(ang), np.sin(ang)], axis=1)
            r = np.linalg.norm(body_surface(field, np.tile(c, (segs, 1)), d, 0.2) - c, axis=1)
            r = r + 0.0150 + 0.015 * t ** 1.3 + 0.0036 * t * np.sin(9 * ang + 0.7 * side)
            ring_pts.append(c + d * r[:, None])
            dirs.append(d)
        v, f = strip_ring(np.array(ring_pts), np.array(dirs), 0.0016)
        parts.append(solid(ctx, v, f))
    # Rüschenkragen: klein, steht am Hals hoch und fällt leicht gewellt nach außen (in den Wellentälern dunkler)
    waves, rows = 15, 5
    line = neck_base_line(ctx, neck, 8 * waves)
    r, dirs = neck_rings(ctx, main, line, off_neck, line[3] + 0.021, rows,
                         lambda t, a: 0.0020 + 0.0115 * t ** 1.4 + 0.0032 * t * np.cos(waves * a))
    v, f = strip_ring(r, dirs, 0.0016)
    frill = solid(ctx, v, f)
    # schmale Paspel über der Naht, mit der sie an der Bluse sitzt
    pv, pf = tube(r[0] - dirs[0] * 0.0012, 0.0021, sides=8, closed=True, hint=np.array([0.0, 0.0, 1.0]))
    parts.append(solid(ctx, pv, pf, ao_scale=0.4))
    t = np.repeat(np.arange(rows + 1) / rows, 8 * waves)
    valley = 0.5 - 0.5 * np.cos(waves * np.tile(line[0], rows + 1))
    frill["ao"] = frill["ao"] * np.tile(1.0 - 0.18 * (1.0 - t) - 0.20 * t * valley, 2)
    parts.append(frill)
    # Perlmuttknöpfe vorn (unter dem Kragen; weiter unten verdeckt sie meist die Latzhose)
    for z in (nb - 0.030, nb - 0.060, nb - 0.090):
        parts.append(button(ctx, main, (0.0, 0.0, z), (0.0, -1.0, 0.0), 0.0008, 0.0042, 0.0022, fixed(PEARL)))
    return merge(parts)


# ---------------------------------------------------------------------------------------------
# Bluse mit Bubikragen (seit Schritt 4 von .scratch/outfits)
# ---------------------------------------------------------------------------------------------

def blouse_collar(ctx):
    """Bluse mit Bubikragen: runder, flacher Kragen in zwei Hälften (vorn treffen sich die runden Ecken), lange
    Puffärmel – oben bauschig, über dem Bündchen gerafft –, Perlmuttknöpfe vorn. Fällt locker über Hose und Rock."""
    b = ctx["body"]
    cr, T, nb, sx = b.crotch, b.T, b.neck_base, b.shoulder_x
    ua, fa = b.upper_arm, b.fore_arm
    elbow = sx + ua
    cut_x = sx + ua + fa - 0.016
    cuff_w = 0.017 * (T / 0.452)
    sh, low = _shoulder(b), _over_waist(b)

    def off(p, n):
        ax = np.abs(p[:, 0])
        puff = 0.015 * O.smoothstep(sx - 0.004, sx + 0.045, ax) * (1.0 - O.smoothstep(sx + 0.35 * ua, sx + 0.8 * ua, ax))
        # über dem Bündchen gerafft: der Stoff bauscht sich und fällt dann eng ins Bündchen
        blouson = 0.0065 * O.smoothstep(elbow - 0.01, cut_x - cuff_w - 0.012, ax) \
            * (1.0 - O.smoothstep(cut_x - cuff_w - 0.007, cut_x - cuff_w + 0.001, ax))
        return 0.0095 + sh(p) + low(p) + puff + blouson

    neck = (0.066, 0.058, 0.074, 0.010, -0.002)
    opening = O.neck_opening(b, *neck)
    cuts = [lambda p: p[:, 2] - (cr + 0.10 * T), O.neckline(b, *neck), lambda p: cut_x - np.abs(p[:, 0])]
    main = shell_piece(ctx, cuts, O.snug_neck(off, opening), smooth=10)
    parts = [main]
    # Bündchen: Band am Ärmelende, steht 2 mm über den Ärmel hinaus (verdeckt dessen Saum)
    parts.append(patch(ctx, main, lambda p: np.minimum(np.abs(p[:, 0]) - (cut_x - cuff_w), (cut_x + 0.002) - np.abs(p[:, 0])),
                       0.0028, smooth=2, rim_dark=0.25, rim_width=0.004))
    # Bubikragen: liegt flach um den Ausschnitt, vorn laufen beide Hälften rund zusammen
    width = 0.022 * (T / 0.452)

    def collar_round(p):
        a = np.arctan2(p[:, 0], -(p[:, 1] - O.NECK_Y))   # 0 = vorn
        k = np.clip((0.65 - np.abs(a)) / 0.65, 0.0, 1.0)
        return np.sqrt(np.maximum(1.0 - k * k, 0.0))
    line = max(cut_chains(main, lambda p: (p[:, 2] > nb - 0.06) & (np.abs(p[:, 0]) < sx) & ((np.abs(p[:, 0]) > 0.0012) | (p[:, 1] > 0.0))),
               key=lambda q: len(q[0]))
    parts.append(collar_strip(main, line, width, lambda u: 0.0016 + 0.0022 * min(u / 0.12, 1.0) ** 0.6 + 0.0022 * u ** 3,
                              taper=collar_round, stretch=lambda p: np.abs(p[:, 0]) - 0.0004))
    # Perlmuttknöpfe vorn unter dem Kragen
    for i in range(4):
        z = nb - 0.040 - i * 0.028 * (T / 0.452)
        parts.append(button(ctx, main, (0.0, 0.0, z), (0.0, -1.0, 0.0), 0.0008, 0.0040, 0.0021, fixed(PEARL)))
    return merge(parts)


# ---------------------------------------------------------------------------------------------
# Rollkragenpullover (seit Schritt 4 von .scratch/outfits)
# ---------------------------------------------------------------------------------------------

def turtleneck(ctx):
    """Rollkragenpullover: Pullover mit engem Ausschnitt, darauf ein dicker, umgeschlagener Kragen um den Hals bis knapp
    unters Kinn (vorn etwas tiefer als hinten). Unten liegt der Kragen rundum auf dem Pullover und verdeckt dessen
    Ausschnitt."""
    b = ctx["body"]
    cr, T, nb, sx = b.crotch, b.T, b.neck_base, b.shoulder_x
    wrist = sx + b.upper_arm + b.fore_arm
    sh = _shoulder(b)
    neck = (0.060, 0.056, 0.062, 0.004, -0.006)
    opening = O.neck_opening(b, *neck)
    # wie der Pullover (chibi_outfit.garment_specs), am Ausschnitt eng am Hals
    off = O.snug_neck(lambda p, n: 0.0108 + 0.002 * O.smoothstep(sx - 0.02, sx + 0.03, np.abs(p[:, 0])) + sh(p), opening, 0.0075)
    cuts = [lambda p: p[:, 2] - (cr + 0.13 * T), O.neckline(b, *neck), lambda p: (wrist - 0.014) - np.abs(p[:, 0])]
    main = shell_piece(ctx, cuts, off, smooth=16)
    # Schatten des Kragens auf dem Pullover
    main["ao"] = main["ao"] * (1.0 - 0.25 * (1.0 - O.smoothstep(0.006, 0.026, opening(main["P"]["Basis"]))))
    # Kragen: von unten (auf dem Pullover) bis oben (unter dem Kinn), dick, gewölbt und gerippt
    ribs, rows = 36, 10
    line = neck_base_line(ctx, neck, 4 * ribs)
    a = line[0]
    r, dirs = neck_rings(ctx, main, line, off, nb + 0.044 - 0.004 * np.cos(a) + 0.005 * np.sin(a) ** 2, rows,
                         lambda t, a: (0.0065 + 0.0060 * math.sin(math.pi * t) - 0.0015 * t ** 3 - 0.0020 * (t >= 1.0)
                                       + 0.0010 * np.cos(ribs * a)))
    v, f = strip_ring(r, dirs, 0.005)
    return merge([main, solid(ctx, v, f, ao_scale=0.4)])


# ---------------------------------------------------------------------------------------------
# Strickjacke (Schritt 4e von .scratch/outfits, seit der Design-Runde „22 Verbesserungen“)
# ---------------------------------------------------------------------------------------------

WOOD_BUTTON = (0.46, 0.31, 0.19)    # Holzknöpfe der Strickjacke
STITCH_PETAL = (0.96, 0.93, 0.85)   # gesticktes Blümchen auf den Taschen: Blütenblätter (Creme)
STITCH_HEART = (0.92, 0.70, 0.28)   # … und die Mitte (Senf)


def cardigan(ctx):
    """Offene Strickjacke: V-Ausschnitt bis zur Brust, darunter hängen beide Vorderteile mit einem Spalt offen. Rundum an der
    Öffnung eine gerippte Knopfleiste (Frauen: Holzknöpfe links, Männer rechts), gerippte Bündchen an Saum und Ärmeln, zwei
    aufgesetzte Taschen mit einem gestickten Blümchen. Endet über dem Saum jedes Oberteils (das schaut unten hervor) – so
    liegt sie nirgends auf Rock oder Hose. Liegt weiter außen als T-Shirt, Bluse mit Bubikragen und Rollkragen; deren Ärmel
    blendet der Shader aus (ClothingData.hides_top_sleeves), denn Puffärmel und Bündchen drückten sonst durch. Hinten und
    seitlich ist der Ausschnitt weiter als die Kragen darunter (Bubikragen und Rollkragen bleiben frei)."""
    b = ctx["body"]
    cr, T, nb, sx = b.crotch, b.T, b.neck_base, b.shoulder_x
    s = T / 0.452
    wrist = sx + b.upper_arm + b.fore_arm
    fem = b.gender == "female"
    sh = _shoulder(b)
    z_hem = cr + 0.17 * T
    z_v = cr + (0.60 if fem else 0.62) * T          # Spitze des V-Ausschnitts
    cut_x = wrist - 0.012
    gap_v, gap_hem = 0.013 * s, 0.022 * s            # halber Spalt vorn: an der Spitze des V, am Saum
    band_w, hem_h, cuff_w = 0.010 * s, 0.020 * s, 0.020 * s
    neck = (0.076, 0.068, 0.074, 0.0, -0.004)
    opening = O.neck_opening(b, *neck)

    def half_gap(z):
        below = gap_hem + (gap_v - gap_hem) * np.clip((z - z_hem) / (z_v - z_hem), 0.0, 1.0)
        # über der Spitze laufen die Kanten schräg bis an den Halsausschnitt
        above = gap_v + (neck[0] - gap_v) * np.clip((z - z_v) / (nb - z_v), 0.0, 1.0)
        return np.where(z < z_v, below, above)

    def front(p):
        # vorn offen; hinten (y > 0) bleibt das Rückenteil ganz
        return np.maximum(np.abs(p[:, 0]) - half_gap(p[:, 2]), p[:, 1])

    def edge(p):
        return np.minimum(front(p), opening(p))

    def off(p, n):
        ax = np.abs(p[:, 0])
        # Ärmel etwas enger als der Rumpf (die Ärmel der Oberteile darunter sind ausgeblendet)
        sleeve = 0.0025 * O.smoothstep(sx + 0.01, sx + 0.06, ax)
        # an der Öffnung steht der Strick etwas ab (liegt dort über Kragen und Knopfleisten der Oberteile)
        rim = 0.003 * (1.0 - O.smoothstep(0.0, 0.025, edge(p)))
        return 0.0165 - sleeve + sh(p) + rim

    cuts = [lambda p: p[:, 2] - z_hem, O.neckline(b, *neck), front, lambda p: cut_x - np.abs(p[:, 0])]
    main = shell_piece(ctx, cuts, off, smooth=14, calm=lambda p: p[:, 2] > nb - 0.05)
    parts = [main]
    # Bündchen am Saum (bis an die Knopfleiste); die Saumlinie des Stoffs liegt vorn etwas tiefer als am Körper
    def at_hem(p):
        return (p[:, 2] < z_hem + 0.004) & (front(p) > band_w + 0.002)
    parts.extend(edge_band(main, at_hem, hem_h, 0.0024, ends=lambda p: front(p) - band_w))
    z_low = min(c[i, 2] for c, _ in cut_chains(main, at_hem) for i in (0, -1)) - 0.0011
    # Knopfleiste rundum an der Öffnung (vorn hinauf, hinten um den Hals, auf der anderen Seite hinunter)
    parts.extend(edge_band(main, lambda p: (p[:, 2] > z_hem + 0.006) & (np.abs(p[:, 0]) < sx), band_w, 0.0026,
                           ends=lambda p: p[:, 2] - z_low))
    # Bündchen an den Ärmeln
    parts.append(patch(ctx, main, lambda p: np.abs(p[:, 0]) - (cut_x - cuff_w), 0.0024, smooth=2, rim_dark=0.22,
                       rim_width=0.003, within=0.0))
    # Holzknöpfe auf der Knopfleiste (Frauen links, Männer rechts) – die Jacke ist offen, gegenüber die Knopflöcher
    side = 1.0 if fem else -1.0
    z_first, z_last = z_v - 0.006 * s, z_hem + hem_h + 0.012 * s
    for i in range(5):
        z = z_first + (z_last - z_first) * i / 4.0
        x = side * (float(half_gap(np.array([z]))[0]) + band_w * 0.5)
        parts.append(button(ctx, main, (x, 0.0, z), (0.0, -1.0, 0.0), 0.0026 + 0.0010, 0.0040 * s, 0.0022,
                            fixed(WOOD_BUTTON)))
    # aufgesetzte Taschen, auf jeder ein gesticktes Blümchen (fünf Blütenblätter um eine Mitte)
    pw, ph = 0.034 * s, 0.032 * s
    z0 = z_hem + hem_h + 0.006 * s
    x0 = gap_hem + band_w + 0.010 * s
    for sd in (1.0, -1.0):
        parts.append(plate(main, lambda u, v, sd=sd: np.array([sd * (x0 + pw * u), -0.02, z0 + ph * v]),
                           (0.0, -1.0, 0.0), steps=9, edge=0.06, lift=0.0032, rim_dark=0.3))
        cx, cz = sd * (x0 + pw * 0.5), z0 + ph * 0.56
        for k in range(5):
            a = math.pi / 2.0 + k * 2.0 * math.pi / 5.0
            parts.append(button(ctx, main, (cx + 0.0044 * s * math.cos(a), 0.0, cz + 0.0044 * s * math.sin(a)),
                                (0.0, -1.0, 0.0), 0.0032 + 0.0006, 0.0028 * s, 0.0014, fixed(STITCH_PETAL)))
        parts.append(button(ctx, main, (cx, 0.0, cz), (0.0, -1.0, 0.0), 0.0032 + 0.0009, 0.0021 * s, 0.0018,
                            fixed(STITCH_HEART)))
    return merge(parts)


# ---------------------------------------------------------------------------------------------
# Blazer (Testrunde „Story“, 13.12.2026: „Maklerin lieber Blazer“)
# ---------------------------------------------------------------------------------------------

HORN_BUTTON = (0.30, 0.19, 0.12)    # Hornknöpfe am Blazer
POCKET_SQUARE = (0.97, 0.94, 0.87)  # Einstecktuch (Creme)


def blazer(ctx):
    """Kurzer, taillierter Blazer: tiefer V-Ausschnitt mit Kragen und fallendem Revers (dazwischen die typische Kerbe), ein Hornknopf
    in der Taille, darunter laufen die Vorderteile rund auseinander. Zwei Klappentaschen, Brusttasche mit Einstecktuch, je zwei Knöpfe
    am Ärmel. Liegt so weit außen wie die Strickjacke (gleiche Regeln: Ärmel der Oberteile blendet der Shader aus, endet über dem Saum
    jedes Oberteils, Halsausschnitt weiter als die Kragen darunter)."""
    b = ctx["body"]
    cr, T, nb, sx = b.crotch, b.T, b.neck_base, b.shoulder_x
    s = T / 0.452
    wrist = sx + b.upper_arm + b.fore_arm
    fem = b.gender == "female"
    sh = _shoulder(b)
    z_hem = cr + 0.17 * T
    z_btn = cr + (0.43 if fem else 0.42) * T        # Knopf = Spitze des V-Ausschnitts
    cut_x = wrist - 0.010
    neck = (0.076, 0.068, 0.074, 0.0, -0.004)
    opening = O.neck_opening(b, *neck)
    closed = 0.0005                                  # am Knopf stoßen beide Vorderteile aneinander

    def half_gap(z):
        # über dem Knopf fast gerade bis an den Halsausschnitt, darunter im Bogen auseinander
        above = closed + (neck[0] - closed) * np.clip((z - z_btn) / (nb - z_btn), 0.0, 1.0)
        below = closed + 0.036 * s * np.clip((z_btn - 0.012 * s - z) / (z_btn - z_hem), 0.0, 1.0) ** 1.8
        return np.where(z < z_btn, below, above)

    def front(p):
        return np.maximum(np.abs(p[:, 0]) - half_gap(p[:, 2]), p[:, 1])

    def edge(p):
        return np.minimum(front(p), opening(p))

    def off(p, n):
        ax = np.abs(p[:, 0])
        sleeve = 0.0015 * O.smoothstep(sx + 0.01, sx + 0.06, ax)
        # in der Taille etwas enger, an den Schultern ein kleines Polster
        waist = 0.0022 * np.exp(-((p[:, 2] - (z_btn - 0.01 * s)) / (0.05 * s)) ** 2) * (1.0 - O.smoothstep(sx - 0.03, sx, ax))
        pad = 0.0030 * O.smoothstep(nb - 0.07, nb - 0.02, p[:, 2]) * np.exp(-((ax - sx) / 0.022) ** 2)
        rim = 0.0026 * (1.0 - O.smoothstep(0.0, 0.025, edge(p)))
        # unter der Taille steht das Schößchen etwas ab (dort liegt der Saum der Bluse darunter)
        flare = 0.0034 * (1.0 - O.smoothstep(z_hem, z_btn - 0.02 * s, p[:, 2]))
        return 0.0165 - sleeve - waist + pad + sh(p) + rim + flare

    cuts = [lambda p: p[:, 2] - z_hem, O.neckline(b, *neck), front, lambda p: cut_x - np.abs(p[:, 0])]
    main = shell_piece(ctx, cuts, off, smooth=14, calm=lambda p: p[:, 2] > nb - 0.05)
    parts = [main]
    # unter dem Knopf eine schmale, abgesteppte Kante bis zum Saum (darüber liegt das Revers)
    hems = cut_chains(main, lambda p: (p[:, 2] < z_hem + 0.004) & (front(p) > 0.006 * s))
    z_low = min(c[i, 2] for c, _ in hems for i in (0, -1))
    parts.extend(edge_band(main, lambda p: (p[:, 2] < z_btn - 0.016 * s) & (p[:, 2] > z_hem + 0.004) & (np.abs(p[:, 0]) < sx),
                           0.0050 * s, 0.0012, ends=lambda p: np.where(p[:, 2] < z_btn - 0.04 * s, p[:, 2] - z_low, 0.0), seam=0.22))
    # Kragen: um den Nacken, seine Enden laufen vorn schräg zur Kerbe im Revers
    z_notch = nb - 0.036 * s
    x_notch = float(half_gap(np.array([z_notch]))[0])
    w_collar, w_lapel, join = 0.0215 * s, 0.0390 * s, 0.0110 * s

    def gorge(x):
        """Naht zwischen Kragen und Revers (Höhe bei x neben der Mitte), fällt nach außen leicht ab."""
        return z_notch - 0.42 * (x - x_notch)

    def collar_end(p):
        x = np.abs(p[:, 0])
        # hinten (y > 0) läuft er ganz herum
        return np.where(p[:, 1] < O.NECK_Y, p[:, 2] - (gorge(x) + 1.35 * np.maximum(x - x_notch - join, 0.0)) - 0.0006, 1.0)
    line = max(cut_chains(main, lambda p: (p[:, 2] > z_notch - 0.02 * s) & (np.abs(p[:, 0]) < sx)), key=lambda q: len(q[0]))
    parts.append(collar_strip(main, line, w_collar, lambda u: 0.0024 + 0.0030 * min(u / 0.12, 1.0) ** 0.6 + 0.0026 * u ** 3,
                              end=collar_end))
    # Revers: feines Gitter von der Umbruchkante (u = 0) nach außen, unten spitz am Knopf, oben an der Naht zum Kragen
    nu, nv = 13, 31
    for sd in (1.0, -1.0):
        rays, lift, dark = [], np.zeros((nu, nv, 1)), np.ones((nu, nv))
        # die Umbruchkante dort, wo der Stoff wirklich anfängt (leicht geglättet)
        zs = [z_btn + 0.004 * s + (z_notch - z_btn - 0.004 * s) * j / (nv - 1) for j in range(nv)]
        edge_x = np.array([cloth_edge_x(main, z, sd, max(float(half_gap(np.array([z]))[0]) - 0.006, 0.0002)) for z in zs])
        for _ in range(4):
            edge_x[1:-1] = np.maximum(0.5 * edge_x[1:-1] + 0.25 * (edge_x[:-2] + edge_x[2:]), edge_x[1:-1])
        for i in range(nu):
            u = i / (nu - 1)
            row = []
            for j in range(nv):
                v = j / (nv - 1)
                # Breite: am Knopf null, nach oben rasch breiter, am Ende leicht geschwungen
                wide = w_lapel * (math.sin(min(1.0, v * 1.04) * math.pi / 2.0) ** 0.85)
                z = zs[j]
                x = edge_x[j] + 0.0003 + u * max(wide, 0.0008)
                # zur Kerbe hin folgt die obere Kante der Naht (sie fällt nach außen ab)
                z -= v ** 6 * 0.42 * u * wide
                row.append((np.array([sd * x, -0.02, z]), np.array([0.0, -1.0, 0.0])))
                # an der Umbruchkante rund gewölbt, am Rand dünn
                # der äußere Rand steht etwas ab (wirft einen feinen Schatten auf die Jacke)
                lift[i, j, 0] = 0.0036 + (0.0018 * math.sin(math.pi * min(1.0, u * 1.25 + 0.12)) + 0.0022 * u ** 3) * min(1.0, v * 6.0)
                if i == nu - 1 or j == nv - 1:
                    dark[i, j] = 0.50
                elif i == nu - 2:
                    dark[i, j] = 0.82
            rays.append(row)
        d, _ = overlay(main, rays, lift, smooth=3)
        shade_grid(d, dark)
        parts.append(d)
    # Hornknopf in der Taille (Frauen: auf dem rechten Vorderteil, Männer: auf dem linken – beide liegen ein Stück über der Mitte)
    side = -1.0 if fem else 1.0
    parts.append(button(ctx, main, (side * 0.0072 * s, 0.0, z_btn - 0.006 * s), (0.0, -1.0, 0.0), 0.0032, 0.0086 * s, 0.0032,
                        fixed(HORN_BUTTON)))
    # Klappentaschen (leicht schräg) und Brusttasche mit Einstecktuch (links, aus Sicht der Figur: +x)
    z_flap = z_hem + 0.030 * s
    x0 = 0.046 * s
    for sd in (1.0, -1.0):
        # Klappe mit runden unteren Ecken (die Unterkante wölbt sich)
        parts.append(plate(main, lambda u, v, sd=sd: np.array(
            [sd * (x0 + 0.042 * s * u), -0.02,
             z_flap + 0.0185 * s * (v + (1.0 - v) * (0.30 * abs(2.0 * u - 1.0) ** 5)) + 0.0040 * s * u]),
            (0.0, -1.0, 0.0), steps=11, edge=0.05, lift=0.0044, rim_dark=0.46))
    z_chest, x_chest = cr + 0.640 * T, 0.0640 * s
    # das Tuch steckt hinter der Leiste: drei Zipfel
    for k, (dx, top) in enumerate(((0.0070, 0.0185), (0.0155, 0.0240), (0.0245, 0.0170))):
        parts.append(plate(main, lambda u, v, dx=dx, top=top: np.array(
            [x_chest + (dx + 0.0125 * (u - 0.5) * (1.0 - 0.85 * v)) * s, -0.02, z_chest + (0.0070 + (top - 0.0070) * v) * s]),
            (0.0, -1.0, 0.0), steps=5, edge=0.2, lift=0.0024 + 0.0006 * (k % 2), color=fixed(POCKET_SQUARE), rim_dark=0.16))
    parts.append(plate(main, lambda u, v: np.array([x_chest + 0.0315 * s * u, -0.02, z_chest + (0.0105 * v + 0.0022 * u) * s]),
                       (0.0, -1.0, 0.0), steps=8, edge=0.08, lift=0.0044, rim_dark=0.42))
    # je zwei kleine Knöpfe hinten am Ärmelende
    for sd in (1.0, -1.0):
        for k in range(2):
            x = cut_x - (0.009 + 0.0105 * k) * s
            parts.append(button(ctx, main, _arm_axis(b, sd, x), (0.0, 0.75, 0.66), 0.0008, 0.0046 * s, 0.0022, fixed(HORN_BUTTON)))
    return merge(parts)


# ---------------------------------------------------------------------------------------------
# Latzhose
# ---------------------------------------------------------------------------------------------

def taut(p):
    """Straffer Verlauf einer Linie p (n, 3) über Höcker: in der Ebene (y, z) ihre konvexe Hülle (Anfang vorn, über oben nach
    hinten) – Mulden werden überspannt."""
    keep = []
    for i in range(len(p)):
        while len(keep) > 1:
            a, b = p[keep[-1]] - p[keep[-2]], p[i] - p[keep[-1]]
            if a[1] * b[2] - a[2] * b[1] < 0.0:     # knickt nach innen um den Körper herum: bleibt
                break
            keep.pop()
        keep.append(i)
    s = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    return np.stack([np.interp(s, s[keep], p[keep, k]) for k in range(3)], axis=1)


def shoulder_strap(ctx, main, side, start, x_top, end, clear, on_main, half, thick=0.0022, steps=48):
    """Träger: ein flaches Band von vorn (start = (x, Höhe)) über die Schulter (x_top neben der Mitte) bis hinten (end = (x,
    Höhe)). Es liegt straff an, Mulden überspannt es. clear(p) = Abstand seiner Unterseite von der Haut, on_main(p) = 1, wo es
    auf dem Stück main selbst liegt (dort macht es dessen Formen und Bewegungen genau mit), half = halbe Breite. Liefert
    (Teil, Oberseite als Gitter je Form)."""
    field, nb = ctx["fields"]["Basis"], ctx["body"].neck_base
    zc = nb - 0.05

    def surface(h, angle, x):
        # Strahlen von innen: bis zur Höhe zc waagerecht nach vorn bzw. hinten (h = Höhe), darüber fächerförmig über die
        # Schulter (Winkel 0 = nach vorn, 90° = nach oben, 180° = nach hinten)
        o = np.stack([side * x, np.zeros(len(h)), h], axis=1)
        d = np.stack([np.zeros(len(h)), -np.cos(angle), np.sin(angle)], axis=1)
        return o, d, first_surface(field, o, d)
    h = np.concatenate([np.linspace(start[1], zc, 60), np.full(88, zc), np.linspace(zc, end[1], 100)])
    angle = np.concatenate([np.zeros(60), np.linspace(0.0, math.pi, 90)[1:-1], np.full(100, math.pi)])
    # von oben gesehen gerade Linien: von vorn zur Schulter und von dort nach hinten
    x = np.full(len(h), x_top)
    for _ in range(6):
        p = surface(h, angle, x)[2]
        z, z_top = p[:, 2], p[:, 2].max()
        near = np.where(angle < math.pi / 2, (z - start[1]) / (z_top - start[1]), (z - end[1]) / (z_top - end[1]))
        x = x_top + (np.where(angle < math.pi / 2, start[0], end[0]) - x_top) * (1.0 - np.clip(near, 0.0, 1.0))
    # gleich lange Schritte
    s = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    grid = np.linspace(0.0, s[-1], steps)
    h, angle, x = (np.interp(grid, s, v) for v in (h, angle, x))
    across = np.array([-1.0, -0.85, 0.0, 0.85, 1.0]) * half
    rows, tri, share, on = [], [], [], []
    for w in across:
        o, d, p = surface(h, angle, x + w)
        n = S.normals(field, p)
        q = p + n * clear(p)[:, None]
        f = on_main(p)
        t3, b3 = np.zeros((steps, 3), np.int64), np.zeros((steps, 3))
        for i in np.where(f > 0.0)[0]:
            # auf dem Stück: knapp über seiner wirklichen Außenseite (es ist geglättet)
            try:
                pt, _, t3[i], b3[i] = hit_piece(main, o[i], d[i], 0.35)
            except ValueError:      # knapp neben dem Rand des Stücks
                f[i] = 0.0
                continue
            short = max((pt - q[i]) @ n[i] + 0.0010, 0.0)
            q[i] = q[i] + n[i] * short * min(1.0, 2.0 * f[i])
        rows.append(q)
        tri.append(t3)
        share.append(b3)
        on.append(f)
    q = np.stack(rows, axis=1)
    # straff ziehen (die Mitte gibt den Verlauf vor), quer eben
    mid = taut(q[:, 2])
    tilt = (q[:, 4] - q[:, 0]) / (2.0 * half)
    for _ in range(6):
        mid[1:-1] = 0.5 * mid[1:-1] + 0.25 * (mid[:-2] + mid[2:])
        tilt[1:-1] = 0.5 * tilt[1:-1] + 0.25 * (tilt[:-2] + tilt[2:])
    out = np.cross(np.gradient(mid, axis=0), tilt)
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    out *= np.sign(np.einsum("ij,ij->i", out, mid - np.array([0.0, 0.0, zc])))[:, None]
    # das Glätten zieht an der Schulter etwas nach innen: wieder auf Abstand
    mid += out * np.maximum(np.einsum("ij,ij->i", q[:, 2] - mid, out), 0.0)[:, None]
    low = mid[:, None] + tilt[:, None] * across[None, :, None]
    top = low + out[:, None] * thick
    v, f = slab_grid(top, low)
    d = solid(ctx, v, f, ao_scale=0.5)
    # Formen und Gewichte: wo das Band auf dem Stück liegt, dessen eigene; dazwischen die der Haut, längs geglättet (sie bewegt
    # sich an Brust und Arm verschieden – das Band bekäme eine Schlangenlinie) und quer überall gleich
    tri, share, on = np.stack(tri, axis=1), np.stack(share, axis=1), np.stack(on, axis=1).min(axis=1) > 0.99

    def along(skin_values, values):
        own = np.einsum("uvk,uvkj->uvj", share, values[tri])
        own[~on] = 0.0
        g = skin_values.reshape(2, steps, 5, -1).mean(axis=(0, 2))
        fixed_rows = own.mean(axis=1)
        for _ in range(120):
            g[on] = fixed_rows[on]
            g[1:-1] = 0.5 * g[1:-1] + 0.25 * (g[:-2] + g[2:])
        full = np.where(on[:, None, None], own, g[:, None])
        return np.tile(full.reshape(steps * 5, -1), (2, 1))
    base = main["P"]["Basis"]
    d["W"] = along(d["W"], main["W"])
    d["P"] = {s: v + (along(p - v, main["P"][s] - base) if s != "Basis" else 0.0) for s, p in d["P"].items()}
    shade_grid(d, np.tile(np.where(np.abs(across) > 0.9 * half, 0.72, 1.0), (steps, 1)))
    return d, {s: p[:steps * 5].reshape(steps, 5, 3) for s, p in d["P"].items()}


def dungarees(ctx):
    """Weite Latzhose: Latz mit Brusttasche, Träger über die Schultern mit Messingknöpfen, Knöpfe an der Hüfte,
    Umschlag unten. Liegt über Bluse und Shirt (Latz und Träger weiter außen als jedes Oberteil)."""
    b = ctx["body"]
    field = ctx["fields"]["Basis"]
    cr, T, sx = b.crotch, b.T, b.shoulder_x
    fem = b.gender == "female"
    waist = cr + (0.30 if fem else 0.32) * T
    top_all = waist + 0.025
    bib_top = cr + (0.78 if fem else 0.80) * T
    j = b.joints_leg["Left"]
    z_cb = j["ankle"][2] + 0.36 * (j["knee"][2] - j["ankle"][2])   # Unterkante (Umschlag)
    sh = _shoulder(b)

    def half_width(z):
        c = np.array([[0.0, 0.0, z]])
        return float(body_surface(field, c, [(1.0, 0.0, 0.0)], 0.3)[0, 0])

    hw_top = 0.62 * half_width(bib_top - 0.03)
    hw_bottom = 0.80 * half_width(waist)
    xs = hw_top - 0.012
    sw = 0.0105 if fem else 0.012

    def hw(z):
        t = np.clip((z - waist) / (bib_top - waist), 0.0, 1.0)
        return hw_bottom + (hw_top - hw_bottom) * t

    def region(p):
        x, y, z = p[:, 0], p[:, 1], p[:, 2]
        trousers = np.minimum(top_all - z, z - z_cb)
        # (0,006: gemessen wird an der Außenseite des Stoffs, sie steht schräg nach oben und zur Seite heraus)
        bib = np.minimum.reduce([bib_top + 0.006 - z, hw(z) + 0.006 - np.abs(x), -(y + 0.02), z - (waist - 0.04)])
        return np.maximum(trousers, bib)

    def legs_off(z):
        # unten weit, oben an der Taille so weit draußen, dass keine Bluse und kein Shirt durchschaut
        return 0.0135 + 0.0055 * O.smoothstep(cr - 0.02, z_cb + 0.05, z) + 0.0045 * O.smoothstep(cr - 0.03, cr + 0.06, z)

    def off(p, n):
        z = p[:, 2]
        up = O.smoothstep(waist - 0.02, waist + 0.02, z)
        return legs_off(z) * (1.0 - up) + (0.0168 + sh(p)) * up

    main = shell_piece(ctx, [region], off, smooth=12, recut=True)
    parts = [main]
    # Umschlag: ein breiter Ring unten an den Beinen, außen auf der Hose
    cuff_h = 0.042 * (T / 0.452)
    parts.append(patch(ctx, main, lambda p: np.minimum(p[:, 2] - z_cb, (z_cb + cuff_h) - p[:, 2]), 0.0052, smooth=2,
                       rim_dark=0.25, rim_width=0.005))
    # Brusttasche mitten auf dem Latz
    pw = 0.032 * (T / 0.452)
    z_low, z_high = bib_top - 0.078 * (T / 0.452), bib_top - 0.016
    parts.append(plate(main, lambda u, v: np.array([pw * (2.0 * u - 1.0), -0.03, z_low + (z_high - z_low) * v]),
                       (0.0, -1.0, 0.0), steps=9, edge=0.05, lift=0.0034))
    # Träger: vorn auf den Latz geknöpft, straff über die Mitte der Schulter, hinten auf den Bund genäht (laufen dort
    # zusammen). Bis Schritt 4d-4 waren sie Streifen aus dem Körpernetz am Halsansatz – dort standen sie hoch wie Bügel.
    def on_main(p):
        return np.where(p[:, 1] < 0.0, O.smoothstep(bib_top + 0.010, bib_top, p[:, 2]),
                        O.smoothstep(top_all + 0.010, top_all, p[:, 2]))

    def clear(p):
        tops = 0.0124 + 0.002 * O.smoothstep(sx - 0.02, sx + 0.03, np.abs(p[:, 0])) + sh(p)    # über jedem Oberteil
        return tops + np.maximum(off(p, None) + 0.0010 - tops, 0.0) * on_main(p)
    x_top = 0.068 + 0.45 * (sx - 0.068)
    for side in (1, -1):
        strap, grid = shoulder_strap(ctx, main, side, (xs, bib_top - 0.024), x_top, (0.60 * xs, waist + 0.004), clear, on_main, sw)
        parts.append(strap)
        # Messingknöpfe: wo die Träger am Latz enden, und seitlich an der Hüfte
        i = int(np.argmin(np.abs(grid["Basis"][:12, 2, 2] - (bib_top - 0.011))))
        normals = {s: np.cross(g[i + 1, 2] - g[i - 1, 2], g[i, 4] - g[i, 0]) for s, g in grid.items()}
        normals = {s: n * np.sign(-n[1]) / np.linalg.norm(n) for s, n in normals.items()}
        parts.append(button_at(ctx, {s: g[i, 2] + normals[s] * 0.0012 for s, g in grid.items()}, normals, strap["W"][i * 5 + 2],
                               0.0066, 0.0032, fixed(BRASS, metal=True)))
        parts.append(button(ctx, main, (0.0, 0.0, waist - 0.012), (side, 0.0, 0.0), 0.0016, 0.0060, 0.0030,
                            fixed(BRASS, metal=True)))
    return merge(parts)


# ---------------------------------------------------------------------------------------------
# Röcke und weite Hose (seit Schritt 4 von .scratch/outfits)
# ---------------------------------------------------------------------------------------------

HORN = (0.33, 0.22, 0.14)        # Knöpfe am Midirock (dunkles Horn)
JEANS_BUTTON = (0.66, 0.55, 0.42)   # Knopf am Bund der weiten Hose (Kupfer)


def solid_on(data, verts, faces, color=None, n_surface=None):
    """Festes Teil auf einem Stück (Knopf auf dem Rock): Gewichte und alle Formregler (auch "sit") von den nächsten
    Ecken des Stücks selbst – nicht vom Körper, denn ein Rock hängt anders an den Beinen als die Haut darunter.
    n_surface = so viele Ecken vorn sind die Außenseite (sonst alle)."""
    from mathutils import kdtree
    base = data["P"]["Basis"][:n_surface]
    tree = kdtree.KDTree(len(base))
    for i, q in enumerate(base):
        tree.insert(q, i)
    tree.balance()
    W = np.zeros((len(verts), data["W"].shape[1]))
    P = {s: np.zeros((len(verts), 3)) for s in data["P"]}
    ao = np.zeros(len(verts))
    for i, q in enumerate(verts):
        found = tree.find_n(q, 4)
        idx = np.array([f[1] for f in found])
        w = 1.0 / (np.array([f[2] for f in found]) + 1e-3) ** 2
        w /= w.sum()
        W[i] = w @ data["W"][idx]
        ao[i] = w @ data["ao"][idx]
        for s in data["P"]:
            P[s][i] = q + w @ (data["P"][s][idx] - base[idx])
    n = len(verts)
    return {"P": P, "faces": outward(verts, faces), "W": W, "ao": 0.6 + 0.4 * ao, "height": verts[:, 2], "margin": np.ones(n),
            "color": np.tile(WHITE if color is None else color, (n, 1))}


def slab_grid(top, bottom):
    """Geschlossener Körper aus zwei gleich großen Gittern (nu, nv, 3): Ober- und Unterseite, dazwischen der Rand."""
    nu, nv = top.shape[:2]
    v = np.concatenate([top.reshape(-1, 3), bottom.reshape(-1, 3)])
    off = nu * nv
    faces = []
    for i in range(nu - 1):
        for j in range(nv - 1):
            a, b, c, d = i * nv + j, (i + 1) * nv + j, (i + 1) * nv + j + 1, i * nv + j + 1
            faces.append([a, b, c, d])
            faces.append([off + d, off + c, off + b, off + a])
    border = ([(i, 0) for i in range(nu - 1)] + [(nu - 1, j) for j in range(nv - 1)] +
              [(i, nv - 1) for i in range(nu - 1, 0, -1)] + [(0, j) for j in range(nv - 1, 0, -1)])
    for k in range(len(border)):
        a = border[k][0] * nv + border[k][1]
        b = border[(k + 1) % len(border)][0] * nv + border[(k + 1) % len(border)][1]
        faces.append([b, a, off + a, off + b])
    return v, outward(v, np.array(faces, np.int64))


def overlay(main, rays, lift, color=None, smooth=4, max_dist=np.inf):
    """Flaches Teil (Tasche, Riemen) auf der Außenseite eines Stücks: rays = Gitter von Strahlen (Start innen, Richtung nach
    außen), lift = Dicke in m. Jede Ecke hängt an der getroffenen Stelle des Stücks und macht dessen Formen und Bewegungen
    genau mit – das Teil sinkt nirgends ein. smooth = so oft wird die Richtung nach außen geglättet (das Stück darunter hat
    flache Vierecke, sonst bekäme das Teil Knicke). Liefert (Teil, Oberseite als Gitter in der Grundform)."""
    m, fo = main["n_outer"], main["f_outer"]
    hits = [[hit_piece(main, o, d, max_dist) for o, d in row] for row in rays]
    tri = np.array([[h[2] for h in row] for row in hits])
    share = np.array([[h[3] for h in row] for row in hits])

    def at(values):
        return np.einsum("uvk,uvk...->uv...", share, values[tri])
    P, faces, grid = {}, None, None
    for s, p in main["P"].items():
        pts, n = at(p[:m]), at(O.vertex_normals(p[:m], main["faces"][:fo]))
        for _ in range(smooth):
            q = np.pad(n, ((1, 1), (1, 1), (0, 0)), mode="edge")
            n = 0.5 * n + 0.125 * (q[:-2, 1:-1] + q[2:, 1:-1] + q[1:-1, :-2] + q[1:-1, 2:])
        n /= np.linalg.norm(n, axis=2, keepdims=True)
        P[s], f = slab_grid(pts + n * lift, pts + n * 0.0004)
        if s == "Basis":
            faces, grid = f, pts + n * lift
    k = tri.shape[0] * tri.shape[1]
    d = {"P": P, "faces": faces, "W": np.tile(at(main["W"][:m]).reshape(k, -1), (2, 1)),
         "ao": np.tile(at(main["ao"][:m]).reshape(k), 2), "height": P["Basis"][:, 2], "margin": np.ones(2 * k),
         "color": np.tile(WHITE if color is None else color, (2 * k, 1))}
    return d, grid


def cut_chains(main, keep, step=0.0045, shortest=0.03):
    """Die Schnittlinie der Außenseite (margin = 0, dort endet der Stoff) als geordnete Punktfolgen in gleichen Abständen step:
    die zusammenhängenden Stücke, für deren Punkte keep(p) gilt, ab shortest m Länge. Liefert [(Punkte, Normalen des Stoffs)]."""
    m, fo = main["n_outer"], main["f_outer"]
    p, margin, faces = main["P"]["Basis"][:m], main["margin"][:m], main["faces"][:fo]
    normal = O.vertex_normals(p, faces)
    inside = margin >= 0.0
    spots, links = {}, {}
    for tri in np.concatenate([faces[:, [0, 1, 2]], faces[:, [0, 2, 3]]]):
        cut = []
        for i in range(3):
            a, b = sorted((int(tri[i]), int(tri[(i + 1) % 3])))
            if inside[a] == inside[b]:
                continue
            if (a, b) not in spots:
                t = margin[a] / (margin[a] - margin[b])
                spots[(a, b)] = np.concatenate([p[a] + t * (p[b] - p[a]), normal[a] + t * (normal[b] - normal[a])])
            cut.append((a, b))
        if len(cut) == 2:
            links.setdefault(cut[0], []).append(cut[1])
            links.setdefault(cut[1], []).append(cut[0])
    good = {k for k, q in spots.items() if bool(keep(q[None, :3])[0])}
    out, seen = [], set()
    for start in sorted(good, key=lambda k: sum(n in good for n in links.get(k, ()))):
        if start in seen:
            continue
        chain = [start]
        seen.add(start)
        while True:
            following = [n for n in links.get(chain[-1], ()) if n in good and n not in seen]
            if not following:
                break
            chain.append(following[0])
            seen.add(following[0])
        q = np.array([spots[k] for k in chain])
        way = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(q[:, :3], axis=0), axis=1))])
        if way[-1] < shortest:
            continue
        at = np.linspace(0.0, way[-1], max(int(round(way[-1] / step)) + 1, 4))
        q = np.stack([np.interp(at, way, q[:, c]) for c in range(6)], axis=1)
        for _ in range(4):
            q[1:-1] = 0.5 * q[1:-1] + 0.25 * (q[:-2] + q[2:])
        out.append((q[:, :3], q[:, 3:] / np.linalg.norm(q[:, 3:], axis=1, keepdims=True)))
    return out


def stretch_ends(c, ends, most=0.015):
    """Beide Enden einer Linie c (Punkte) gerade verlängern, bis ends(Punkte) dort 0 ist (höchstens most m) – die Ecken des Netzes
    liegen nie genau dort, wo ein Band aufhören soll."""
    for i, j in ((0, 1), (-1, -2)):
        way = c[i] - c[j]
        way /= np.linalg.norm(way)
        before, after = float(ends(c[i][None])[0]), float(ends((c[i] + way * 0.001)[None])[0])
        if before > after:
            c[i] = c[i] + way * min(before / ((before - after) / 0.001), most)


def onto_cloth(main, c, n):
    """Je Punkt c einer Schnittlinie (Normalen n) die Richtung, in der der Stoff liegt: flach auf ihm, quer zur Linie."""
    tangent = np.gradient(c, axis=0)
    into = np.cross(n, tangent / np.linalg.norm(tangent, axis=1, keepdims=True))
    into /= np.linalg.norm(into, axis=1, keepdims=True)
    m = main["n_outer"]
    good = main["P"]["Basis"][:m][main["margin"][:m] > 0.004]
    near = good[[int(np.argmin(((good - q) ** 2).sum(axis=1))) for q in c]]
    return into if np.einsum("ij,ij->i", near - c, into).sum() > 0.0 else -into


def collar_strip(main, line, width, lift, taper=None, end=None, stretch=None, nu=11, nv=96):
    """Umgelegter Kragen: ein geschlossenes, weiches Teil von der Schnittlinie line = (Punkte, Normalen; aus cut_chains, offen) des
    Halsausschnitts width m nach außen, flach auf dem Stück (overlay). lift(u) = Höhe über dem Stoff (u = 0 am Hals … 1 außen).
    taper(Punkte) = Anteil der Breite je Stelle der Linie (runde Ecken vorn), end(Punkte) >= 0 = so weit reicht er vorn (schräge
    Enden), stretch(Punkte) = 0 = bis dorthin die Linie selbst verlängern. Bis zur Testrunde „Story“ kam der Kragen als patch aus
    dem Körpernetz – auf der Schulter war sein Rand zerknittert und eingekerbt."""
    c, n = line
    if stretch is not None:
        stretch_ends(c, stretch)
    into = onto_cloth(main, c, n)
    K = len(c)
    at_k = np.arange(K)
    # Tabelle: wo liegt der Punkt in Abstand dist von der Linie? Weiter außen glatter (keine Falten an Ecken der Linie)
    dists = np.linspace(0.0, width, nu)
    table = []
    for dist in dists:
        q = c + into * max(dist, 0.0004)
        for _ in range(int(round(dist / 0.0012))):
            q[1:-1] = 0.5 * q[1:-1] + 0.25 * (q[:-2] + q[2:])
        table.append(q)
    table = np.array(table)

    def spot(dist, k):
        """Punkte in den Abständen dist an den Stellen k (Kommazahl) der Linie."""
        i0 = np.clip(np.searchsorted(dists, dist, side="right") - 1, 0, nu - 2)
        f = ((dist - dists[i0]) / (dists[1] - dists[0]))[:, None]
        k0 = np.clip(np.floor(k).astype(int), 0, K - 2)
        g = (k - k0)[:, None]
        low = table[i0, k0] * (1.0 - g) + table[i0, k0 + 1] * g
        high = table[i0 + 1, k0] * (1.0 - g) + table[i0 + 1, k0 + 1] * g
        return low * (1.0 - f) + high * f

    def along(values, k):
        return np.stack([np.interp(k, at_k, values[:, a]) for a in range(3)], axis=1)
    share = np.linspace(0.0, 1.0, nv)
    if taper is not None:
        share = share - 0.13 * np.sin(2.0 * np.pi * share)    # an den runden Ecken feiner
    # quer: an der Umbruchkante und am äußeren Rand feiner
    us = np.sort(np.concatenate([np.linspace(0.0, 1.0, nu), [0.04, 0.96]]))
    rays, heights, dark, moved = [], np.zeros((len(us), nv, 1)), np.ones((len(us), nv)), np.zeros((len(us), nv, 3))
    for i, u in enumerate(us):
        first, last = 0.0, K - 1.0
        if end is not None:
            fine = np.linspace(0.0, K - 1.0, 12 * K)
            good = end(spot(np.full(len(fine), u * width), fine)) >= 0.0
            mid = len(fine) // 2
            first = fine[mid - int(np.argmin(good[:mid + 1][::-1]))] if not good[:mid + 1].all() else first
            last = fine[mid + int(np.argmin(good[mid:]))] if not good[mid:].all() else last
        k = first + (last - first) * share
        wide = np.full(nv, u * width)
        if taper is not None:
            wide = wide * np.maximum(taper(along(c, k)), 0.03)
        q, out, inward = spot(wide, k), along(n, k), along(into, k)
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        row = []
        for j in range(nv):
            # (am Hals endet das Netz stellenweise ein paar Zehntel mm früher: dann etwas weiter innen messen, die Lage bleibt)
            for step in (0.0, 0.001, 0.002, 0.004, 0.006):
                start = q[j] + inward[j] * step - out[j] * 0.015
                try:
                    hit_piece(main, start, out[j], 0.035)
                except ValueError:
                    continue
                moved[i, j] = -inward[j] * step
                break
            row.append((start, out[j]))
        rays.append(row)
        heights[i, :, 0] = lift(u)
        dark[i] = 0.50 if u == 1.0 else 0.80 if u >= 0.95 else 1.0
    if end is not None:
        dark[:, [0, -1]] = np.minimum(dark[:, [0, -1]], 0.55)
    d, _ = overlay(main, rays, heights, smooth=3, max_dist=0.035)
    for p in d["P"].values():
        p += np.tile(moved.reshape(-1, 3), (2, 1))
    shade_grid(d, dark)
    return d


def edge_band(main, keep, width, lift, ends=None, color=None, seam=0.28):
    """Band um die Schnittkante eines Stücks (Knopfleiste, abgesteppte Kante; seit der Testrunde „Story“): ein geschlossener,
    weicher Streifen, der außen width m breit und lift m hoch aufliegt, um die Kante herumgreift und innen ein Stück zurückläuft –
    wie ein echter Beleg. Er folgt der Schnittlinie (cut_chains, nur wo keep(p) gilt) und macht jede Form und Bewegung des Stücks
    mit. Vorher kam die Knopfleiste als patch aus dem Körpernetz: dessen Vierecke sind so groß wie sie selbst, sie versank
    stückweise im Stoff. ends(p) verlängert die Enden bis zu diesem Abstand (m, z. B. bis zum Saum); seam = so viel dunkler ist die
    Naht am inneren Rand. Liefert eine Liste von Teilen."""
    m, fo = main["n_outer"], main["f_outer"]
    thick = O.LIP
    # Querschnitt: (Weg von der Kante auf den Stoff, Höhe über ihm, Helligkeit) – außen herum, dann um die Kante nach innen
    profile = [(width, 0.0002, 1.0 - seam), (width - 0.0004, 0.75 * lift, 1.0 - 0.6 * seam), (width - 0.0016, lift, 1.0),
               (0.5 * width, 1.1 * lift, 1.0), (0.0014, lift, 1.0), (-0.0004, 0.6 * lift, 0.96), (-0.0011, -0.30 * thick, 0.88),
               (-0.0006, -0.85 * thick, 0.80), (0.0012, -thick - 0.0009, 0.72), (0.0040, -thick - 0.0009, 0.72),
               (0.0046, -0.5 * thick, 0.72), (width - 0.0020, -0.0006, 0.72)]
    K = len(profile)
    parts = []
    for c, n in cut_chains(main, keep):
        if ends is not None:
            stretch_ends(c, ends)
        into = onto_cloth(main, c, n)
        N = len(c)
        tri, share, shift = np.zeros((N, K, 3), np.int64), np.zeros((N, K, 3)), np.zeros((N, K, 3))
        for k, (v, _, _) in enumerate(profile):
            on = max(v, 0.0010)
            # weiter innen glatter: an einer spitzen Ecke (Halsausschnitt auf der Schulter) legte sich der innere Rand sonst in Falten
            way = into * on
            spot = c + way
            for _ in range(int(round(on / 0.0012)) if on > 0.003 else 0):
                spot[1:-1] = 0.5 * spot[1:-1] + 0.25 * (spot[:-2] + spot[2:])
            way = spot - c
            for i in range(N):
                hit = None
                for part in (1.0, 0.5, 0.2, 0.0):
                    try:
                        hit = hit_piece(main, c[i] + way[i] * part - n[i] * 0.012, n[i], 0.030)
                    except ValueError:
                        continue
                    shift[i, k] = way[i] * (1.0 - part) + into[i] * (v - on)
                    break
                if hit is None:
                    raise ValueError("edge_band: die Kante liegt neben dem Stoff")
                tri[i, k], share[i, k] = hit[2], hit[3]

        def at(values):
            return np.einsum("uvk,uvk...->uv...", share, values[tri])
        high = np.array([q[1] for q in profile])[None, :, None]
        P = {}
        for s, p in main["P"].items():
            pts, nn = at(p[:m]), at(O.vertex_normals(p[:m], main["faces"][:fo]))
            for _ in range(4):
                nn[1:-1] = 0.5 * nn[1:-1] + 0.25 * (nn[:-2] + nn[2:])
                pts[1:-1] = 0.7 * pts[1:-1] + 0.15 * (pts[:-2] + pts[2:])
            nn /= np.linalg.norm(nn, axis=2, keepdims=True)
            P[s] = pts + shift + nn * high
        for s in P:
            # die Formregler etwas glatter als im Stoff darunter (an der Schulter kräftiger Figuren sonst eine Falte im Band)
            move = P[s] - P["Basis"] if s != "Basis" else None
            for _ in range(5 if move is not None else 0):
                move[1:-1] = 0.5 * move[1:-1] + 0.25 * (move[:-2] + move[2:])
            if move is not None:
                P[s] = P["Basis"] + move
        P = {s: q.reshape(-1, 3) for s, q in P.items()}
        k0 = np.arange(K)
        faces = [np.stack([i * K + k0, i * K + (k0 + 1) % K, (i + 1) * K + (k0 + 1) % K, (i + 1) * K + k0], axis=1) for i in range(N - 1)]
        for i in (0, N - 1):
            faces.append(np.array([[i * K + j, i * K + j + 1, i * K + K - 2 - j, i * K + K - 1 - j] for j in range(K // 2 - 1)]))
        shade = np.tile(np.array([q[2] for q in profile]), N)
        parts.append({"P": P, "faces": outward(P["Basis"], np.concatenate(faces)), "W": at(main["W"][:m]).reshape(N * K, -1),
                      "ao": at(main["ao"][:m]).reshape(-1) * shade, "height": P["Basis"][:, 2], "margin": np.ones(N * K),
                      "color": np.tile(WHITE if color is None else color, (N * K, 1))})
    return parts


def shade_grid(d, factor):
    """Verschattung eines Teils aus overlay: factor = Gitter von Faktoren (1 = unverändert), oben und unten gleich."""
    d["ao"] = d["ao"] * np.tile(np.asarray(factor).reshape(-1), 2)


def plate(main, outline, direction, steps=7, edge=0.08, lift=0.0026, color=None, rim_dark=0.35):
    """Flaches Teil auf einem Stück (Tasche) mit scharfen Kanten: outline(u, v) für u, v in 0 … 1 → Punkt innen im Körper;
    von dort entlang direction auf die Außenseite von main projiziert (overlay). Am Rand dunkler (Naht, Schatten), das läuft
    auf dem Anteil edge der Breite aus."""
    t = np.sort(np.concatenate([np.linspace(0.0, 1.0, steps), [edge, 1.0 - edge]]))
    d, _ = overlay(main, [[(outline(u, v), direction) for v in t] for u in t], lift, color)
    rim = (t == 0.0) | (t == 1.0)
    shade_grid(d, np.where(rim[:, None] | rim[None, :], 1.0 - rim_dark, 1.0))
    return d


def _skirt(ctx, hem, **kw):
    """Rock aus chibi_outfit.skirt mit Saum-Abstand (für Ziernähte und Bündchen der Muster) und Farbe je Ecke."""
    b = ctx["body"]
    z_top = b.crotch + (0.30 if b.gender == "female" else 0.32) * b.T
    d = O.skirt(ctx["bodies"], ctx["names"], ctx["offsets"], ctx["P"]["Basis"], ctx["W"], hem=hem, **kw)
    z = d["height"]
    d["margin"] = np.maximum(np.minimum(z - hem, z_top - z), 0.0)
    d["color"] = np.tile(WHITE, (len(z), 1))
    return d


def skirt_pleated(ctx):
    """Kurzer Faltenrock: 20 Falten rundum in eine Richtung gelegt, oben an der Hüfte flach gesteppt, darunter springen
    sie auf (dunkle Schatten in den Falten); schmaler Bund. Passt zu den Karo-Mustern."""
    b = ctx["body"]
    hem = b.crotch - 0.45 * (b.crotch - b.knee_z)
    return _skirt(ctx, hem, flare=0.30, segments=120, pleats=20, pleat_depth=0.008, band=0.014)


def skirt_midi(ctx):
    """A-Linien-Midirock bis über die Wade, Bund und Knopfleiste vorn (Knöpfe aus dunklem Horn). Unter dem Knie hängt er
    an den Unterschenkeln (im Sitzen fällt er an den Schienbeinen herunter). Aus Cord oder Jeans (Muster) besonders schön."""
    b = ctx["body"]
    hem = b.knee_z - 0.5 * (b.knee_z - b.ankle_z)
    segs = 64
    d = _skirt(ctx, hem, flare=0.21, segments=segs, band=0.014, lower_legs=True)
    m = len(d["height"]) // 2
    base = d["P"]["Basis"][:m]
    # vorn in der Mitte (Winkel 3/2 π: x = 0, y vorn) eine Reihe Knöpfe vom Bund bis übers Knie
    front = np.where((np.abs(base[:, 0]) < 1e-6) & (base[:, 1] < 0.0))[0]
    front = front[np.argsort(-base[front, 2])]
    z_top = base[front[0], 2]
    parts = [d]
    for z in np.arange(z_top - 0.024, b.knee_z + 0.02, -0.034):
        i = front[np.argmin(np.abs(base[front, 2] - z))]
        nrm = np.array([0.0, -1.0, 0.24])
        nrm /= np.linalg.norm(nrm)
        v, f = ellipsoid(base[i] + nrm * 0.0016, nrm, 0.0042, 0.0024)
        parts.append(solid_on(d, v, f, fixed(HORN), n_surface=m))
    return merge(parts)


def trousers_wide(ctx):
    """Weite Hose mit Umschlag: gerades, weites Bein bis knapp über den Knöchel, unten ein breiter Umschlag, Bund mit
    Gürtelschlaufen und Kupferknopf, zwei Gesäßtaschen. Mit dem Muster „Jeans“ die weite Jeans, mit „Cord“ die Cordhose."""
    b = ctx["body"]
    cr, T = b.crotch, b.T
    fem = b.gender == "female"
    waist = cr + (0.30 if fem else 0.32) * T
    ankle = b.joints_leg["Left"]["ankle"][2]
    z_bot = ankle + 0.012
    k = T / 0.452

    def off(p, n):
        # oben eng am Bund, nach unten weit und gerade
        return 0.0060 + 0.0160 * O.smoothstep(cr - 0.01, z_bot + 0.10, p[:, 2])

    main = shell_piece(ctx, [lambda p: waist - p[:, 2], lambda p: p[:, 2] - z_bot], off, smooth=14)
    parts = [main]
    # Umschlag unten
    cuff_h = 0.040 * k
    parts.append(patch(ctx, main, lambda p: np.minimum(p[:, 2] - (z_bot - 0.002), (z_bot + cuff_h) - p[:, 2]), 0.0050,
                       smooth=2, rim_dark=0.25, rim_width=0.005))
    # Bund (flach – Oberteile liegen darüber) mit Gürtelschlaufen
    band_h = 0.016 * k
    parts.append(patch(ctx, main, lambda p: np.minimum(p[:, 2] - (waist - band_h), (waist + 0.002) - p[:, 2]), 0.0016,
                       smooth=2, rim_dark=0.22, rim_width=0.004))

    def loops(p):
        a = np.arctan2(p[:, 0], -p[:, 1])
        near = np.max([0.0026 - np.abs((a - c + math.pi) % (2 * math.pi) - math.pi) * 0.11
                       for c in (-2.6, -1.55, -0.55, 0.55, 1.55, 2.6)], axis=0)
        return np.minimum.reduce([near, p[:, 2] - (waist - band_h - 0.002), (waist + 0.001) - p[:, 2]])
    parts.append(patch(ctx, main, loops, 0.0030, smooth=1, rim_dark=0.15, rim_width=0.002))
    # Gesäßtaschen (tief auf dem Po – darüber hängen Pullover und T-Shirt)
    pw, ph = 0.025 * k, 0.044 * k
    z_pt = cr + 0.13 * T - 0.002
    for side in (1, -1):
        def pocket(u, v, side=side):
            # fünfeckig wie bei Jeans: unten in der Mitte spitz
            bottom = z_pt - ph - 0.010 * k * (1.0 - abs(2.0 * u - 1.0))
            x = side * (0.012 * k + 2.0 * pw * u)
            return np.array([x, 0.0, bottom + (z_pt - bottom) * v])
        parts.append(plate(main, pocket, (0.0, 1.0, 0.0)))
    # Knopf vorn am Bund
    parts.append(button(ctx, main, (0.0, 0.0, waist - band_h / 2), (0.0, -1.0, 0.0), 0.0018, 0.0042, 0.0020,
                        fixed(JEANS_BUTTON, metal=True)))
    return merge(parts)


# ---------------------------------------------------------------------------------------------
# Schnürstiefel
# ---------------------------------------------------------------------------------------------

def lace_boots(ctx):
    """Braune Schnürstiefel bis über den Knöchel mit dicker Sohle (Farbe im Datenblatt), helle Schnürsenkel mit
    Schleife, darüber schauen cremefarbene Socken heraus."""
    b = ctx["body"]
    field = ctx["fields"]["Basis"]
    ankle = b.joints_leg["Left"]["ankle"][2]
    z_top = ankle + 0.058

    def off(p, n):
        return 0.0068 * (1.0 - O.smoothstep(-0.55, -0.85, n[:, 2])) + 0.0012

    main = shell_piece(ctx, [lambda p: z_top - p[:, 2]], off, smooth=4, floor=True)
    sock = shell_piece(ctx, [lambda p: np.minimum(p[:, 2] - (z_top - 0.012), (z_top + 0.040) - p[:, 2])],
                       lambda p, n: np.full(len(p), 0.0032), smooth=4, color=fixed(SOCK))
    parts = [main, sock]
    lace = fixed(LACE)
    levels = np.linspace(ankle + 0.012, z_top - 0.010, 5)
    for side in (1, -1):
        # Ösen links und rechts vorn auf dem Schaft, Schnürsenkel kreuzweise
        eyes = []
        for z in levels:
            c = _leg_axis(b, side, z)
            row = []
            for a in (-0.42, 0.42):
                d = np.array([math.sin(a), -math.cos(a), 0.0])
                pt, n = on_piece(main, c, d)
                row.append(pt + n * 0.0012)
            eyes.append(row)
        eyes = np.array(eyes)
        for start in (0, 1):
            path = [eyes[i, (start + i) % 2] for i in range(len(levels))]
            fine = []
            for i in range(len(path) - 1):
                for t in np.linspace(0.0, 1.0, 4, endpoint=False):
                    q = path[i] * (1 - t) + path[i + 1] * t
                    # in der Mitte etwas vom Schaft abheben (liegt auf der Lasche)
                    fine.append(q)
            fine.append(path[-1])
            v, f = tube(np.array(fine), 0.0013, sides=6)
            parts.append(solid(ctx, v, f, lace, ao_scale=0.3))
        # Schleife oben: zwei Schlaufen und zwei kurze Enden
        top = 0.5 * (eyes[-1, 0] + eyes[-1, 1])
        c = _leg_axis(b, side, levels[-1])
        n = top - c
        n[2] = 0.0
        n /= np.linalg.norm(n)
        top = top + n * 0.0012
        lat = np.cross(np.array([0.0, 0.0, 1.0]), n)
        for s in (1, -1):
            ang = np.linspace(0.0, 2.0 * math.pi, 14, endpoint=False)
            loop = top + lat[None, :] * (s * (0.0062 + 0.0055 * np.cos(ang)))[:, None] \
                + np.array([0.0, 0.0, 1.0])[None, :] * (0.0034 * np.sin(ang) + 0.001)[:, None] + n[None, :] * 0.0012
            v, f = tube(loop, 0.0012, sides=6, closed=True, hint=n)
            parts.append(solid(ctx, v, f, lace, ao_scale=0.3))
            tail = np.array([top + n * 0.0016, top + n * 0.0022 + lat * s * 0.0035 - np.array([0, 0, 0.007]),
                             top + n * 0.0020 + lat * s * 0.0050 - np.array([0, 0, 0.013])])
            v, f = tube(tail, 0.0012, sides=6)
            parts.append(solid(ctx, v, f, lace, ao_scale=0.3))
        v, f = ellipsoid(top + n * 0.0016, n, 0.0024, 0.0026)
        parts.append(solid(ctx, v, f, lace, ao_scale=0.3))
    return merge(parts)


# ---------------------------------------------------------------------------------------------
# Schuhe: Loafer, Mary Janes, Chelsea-Stiefel (seit Schritt 4 von .scratch/outfits)
# ---------------------------------------------------------------------------------------------

SOCK_WHITE = (0.95, 0.94, 0.90)    # weiße Söckchen zu den Mary Janes
BUCKLE = (0.78, 0.74, 0.66)        # Schnalle (Silber, matt)
ELASTIC = (0.17, 0.15, 0.14)       # Gummizug der Chelsea-Stiefel


def foot_local(b, p):
    """Lage zum Knöchel des jeweiligen Fußes: (zur Außenseite, nach hinten (+) / vorn (−), Höhe) in m."""
    side = np.where(p[:, 0] >= 0.0, 1.0, -1.0)
    jl, jr = b.joints_leg["Left"]["ankle"], b.joints_leg["Right"]["ankle"]
    ax = np.where(side > 0, jl[0], jr[0])
    ay = np.where(side > 0, jl[1], jr[1])
    return (p[:, 0] - ax) * side, p[:, 1] - ay, p[:, 2]


def shoe_opening(b, collar_side, collar_back, front, back=0.07, width=0.062):
    """Schnitt eines Halbschuhs: von oben gesehen ein Oval um den Knöchel (vorn bis front, m vor dem Knöchel); darin
    bleibt der Schuh nur bis zur Höhe des Rands (seitlich collar_side, an der Ferse collar_back), davor die ganze
    Kappe über den Zehen."""
    cy = 0.5 * (back - front)
    ry = 0.5 * (back + front)

    def f(p):
        dx, dy, z = foot_local(b, p)
        collar = collar_side + (collar_back - collar_side) * O.smoothstep(-0.01, 0.04, dy)
        radial = (np.hypot(dx / width, (dy - cy) / ry) - 1.0) * min(width, ry)
        return np.minimum(0.082 - z, np.maximum(collar - z, radial))
    return f


def _foot_ray(b, side, dy, z, phi, tilt=0.0):
    """Strahl quer über den Fuß: Start innen im Fuß (dy vor/hinter dem Knöchel, Höhe z), Richtung um phi von oben zur
    Außenseite gedreht (phi < 0 zur Innenseite), oben um tilt nach vorn geneigt (auf den Spann statt ins Bein)."""
    a = b.joints_leg["Left" if side > 0 else "Right"]["ankle"]
    c = math.cos(phi)
    return np.array([a[0], a[1] + dy, z]), np.array([side * math.sin(phi), -c * math.sin(tilt), c * math.cos(tilt)])


def shoes_loafer(ctx):
    """Loafer: flacher Halbschuh, oben offen bis über den Spann, Mokassin-Naht rund um die Zehen (erhabene Naht), quer
    darüber ein Riegel mit Schlitz („Penny Loafer“); dünne dunkle Sohle (Datenblatt)."""
    b = ctx["body"]

    def off(p, n):
        return 0.0048 * (1.0 - O.smoothstep(-0.55, -0.85, n[:, 2])) + 0.0012

    main = shell_piece(ctx, [shoe_opening(b, 0.046, 0.056, 0.042)], off, smooth=4, floor=True)
    parts = [main]
    # Riegel quer über den Spann, in der Mitte ein Schlitz (dunkel)
    y_s = -0.054
    phis = np.radians(np.linspace(-98.0, 98.0, 45))
    across = np.array([-0.0055, -0.0046, -0.0027, -0.0016, 0.0016, 0.0027, 0.0046, 0.0055])
    for side in (1, -1):
        strap, _ = overlay(main, [[_foot_ray(b, side, y_s + w, 0.030, phi) for w in across] for phi in phis], 0.0022,
                           max_dist=0.08)
        rim = np.abs(across) > 0.005
        slot = (np.abs(across) < 0.002) & (np.abs(phis)[:, None] < math.radians(19.0))
        shade_grid(strap, np.where(slot, 0.38, np.where(rim, 0.62, 1.0)))
        parts.append(strap)
    # Mokassin-Naht: von oben gesehen ein U um die Zehen, auf die Oberseite gelegt
    for side in (1, -1):
        a = b.joints_leg["Left" if side > 0 else "Right"]["ankle"]
        toe = b.joints_leg["Left" if side > 0 else "Right"]["toe"]
        tip = toe[1] + 0.004 - a[1]
        path = []
        for t in np.linspace(-1.0, 1.0, 25):
            ang = t * math.pi * 0.5
            dx = 0.029 * math.sin(ang)
            dy = (y_s - 0.010) + (tip + 0.016 - (y_s - 0.010)) * math.cos(ang) ** 0.8
            o = np.array([a[0] + side * dx, a[1] + dy, 0.012])
            pt, n = on_piece(main, o, (0.0, 0.0, 1.0))
            path.append(pt + n * 0.0003)
        v, f = tube(np.array(path), 0.0012, sides=6)
        seam = solid(ctx, v, f, ao_scale=0.25)
        seam["ao"] = seam["ao"] * 0.72      # Naht dunkler als das Leder (sonst kaum zu sehen)
        parts.append(seam)
    return merge(parts)


def shoes_mary_jane(ctx):
    """Mary Janes: runde Kappe, weit offen über dem Spann, ein Riemchen quer darüber mit kleiner Schnalle außen; dazu
    weiße Söckchen mit umgeschlagenem Rand (wie auf den Vorlagen der Entwicklerin). Dünne Sohle (Datenblatt)."""
    b = ctx["body"]

    def off(p, n):
        return 0.0050 * (1.0 - O.smoothstep(-0.55, -0.85, n[:, 2])) + 0.0012

    main = shell_piece(ctx, [shoe_opening(b, 0.040, 0.050, 0.072, width=0.064)], off, smooth=4, floor=True)
    z_sock = 0.128
    # unten am Fuß abgeschnitten (liegt dort im Schuh; sonst schaute sie unter der Sohle heraus, die dünner ist)
    sock = shell_piece(ctx, [lambda p: (z_sock - 0.004) - p[:, 2], lambda p: p[:, 2] - 0.020],
                       lambda p, n: np.full(len(p), 0.0030), smooth=4, color=fixed(SOCK_WHITE))
    # Umschlag oben: eigener Ring um das Bein (die Ecken des Bein-Netzes liegen bei großen Figuren weiter auseinander
    # als der Umschlag hoch ist), unten etwas dunkler (Schatten der Falte); die Socke endet darunter
    field = ctx["fields"]["Basis"]
    segs, rows = 48, 5
    ang = np.linspace(0.0, 2.0 * math.pi, segs, endpoint=False)
    d = np.stack([np.cos(ang), np.sin(ang), np.zeros(segs)], axis=1)
    cuffs = []
    for side in (1, -1):
        rings = []
        for j in range(rows + 1):
            z = z_sock - 0.016 + 0.016 * j / rows
            c = _leg_axis(b, side, z)
            r = np.linalg.norm(body_surface(field, np.tile(c, (segs, 1)), d, 0.2) - c, axis=1)
            rings.append(c + d * (r + 0.0050 + 0.0004 * math.sin(math.pi * j / rows))[:, None])
        v, f = strip_ring(np.array(rings), np.tile(d, (rows + 1, 1, 1)), 0.0024)
        cuff = solid(ctx, v, f, fixed(SOCK_WHITE), ao_scale=0.4)
        low = v[:, 2] < z_sock - 0.013
        cuff["ao"] = cuff["ao"] * np.where(low, 0.84, 1.0)
        cuffs.append(cuff)
    cuff = merge(cuffs)
    parts = [main, sock, cuff]
    strap_col = None
    dy_s, w, tilt = -0.012, 0.0040, math.radians(24.0)
    phis = np.radians(np.linspace(-100.0, 100.0, 49))
    for side in (1, -1):
        strap, top = overlay(sock, [[_foot_ray(b, side, dy_s + off_y, 0.030, phi, tilt) for off_y in (-w, 0.0, w)] for phi in phis],
                             0.0024, strap_col, smooth=8, max_dist=0.08)
        parts.append(strap)
        # Schnalle außen: Rähmchen auf dem Riemchen
        i = int(np.argmin(np.abs(phis - math.radians(62.0))))
        c = top[i][1]
        tang = top[i + 2][1] - top[i - 2][1]
        tang /= np.linalg.norm(tang)
        o, d = _foot_ray(b, side, dy_s, 0.030, phis[i], tilt)
        n = c - o
        n -= tang * (n @ tang)
        n /= np.linalg.norm(n)
        across = np.cross(n, tang)
        ring = []
        for k in range(16):
            ang = 2.0 * math.pi * k / 16
            # Rechteck mit runden Ecken (Superellipse)
            ca, sa = math.cos(ang), math.sin(ang)
            ring.append(c + n * 0.0011 + tang * 0.0034 * np.sign(ca) * abs(ca) ** 0.5
                        + across * 0.0058 * np.sign(sa) * abs(sa) ** 0.5)
        v, f = tube(np.array(ring), 0.0008, sides=6, closed=True, hint=n)
        parts.append(pin(solid(ctx, v, f, fixed(BUCKLE, metal=True), ao_scale=0.2), strap, 3 * i + 1))
    return merge(parts)


def boots_chelsea(ctx):
    """Chelsea-Stiefel: Schaft bis über den Knöchel, an beiden Seiten ein Gummizug (dunkler Keil, oben breit), hinten
    eine Schlaufe zum Anziehen; dicke dunkle Sohle (Datenblatt)."""
    b = ctx["body"]
    ankle = b.joints_leg["Left"]["ankle"][2]
    z_top = ankle + 0.056

    def off(p, n):
        return 0.0066 * (1.0 - O.smoothstep(-0.55, -0.85, n[:, 2])) + 0.0012

    main = shell_piece(ctx, [lambda p: z_top - p[:, 2]], off, smooth=4, floor=True)
    parts = [main]
    z_low = ankle - 0.032

    def gore(p):
        dx, dy, z = foot_local(b, p)
        half = 0.0165 * np.clip((z - z_low) / (z_top - z_low), 0.0, 1.0) ** 0.8
        # oben 1 mm unter dem Schaftrand (darüber hat der Schaft nur noch die Reihe, die der Shader abschneidet)
        return np.minimum.reduce([half - np.abs(dy - 0.001), np.abs(dx) - 0.018, z - z_low, (z_top - 0.001) - z])
    parts.append(patch(ctx, main, gore, 0.0021, smooth=2, color=fixed(ELASTIC), rim_dark=0.25, rim_width=0.003))
    # Lasche hinten zum Anziehen: unten auf den Schaft genäht, oben steht sie 9 mm über den Rand
    for side in (1, -1):
        top, bot = [], []
        for z in np.linspace(z_top - 0.012, z_top + 0.009, 8):
            row_t, row_b = [], []
            for dx in (-0.0045, 0.0045):
                c = _leg_axis(b, side, min(z, z_top - 0.002)) + np.array([dx, 0.0, 0.0])
                pt, n = on_piece(main, c, (0.0, 1.0, 0.0), max_dist=0.08)
                n[2] = 0.0
                n /= np.linalg.norm(n)
                pt = pt + np.array([0.0, 0.0, max(z - (z_top - 0.002), 0.0)])
                row_t.append(pt + n * 0.0016)
                row_b.append(pt - n * 0.0004)
            top.append(row_t)
            bot.append(row_b)
        v, f = slab_grid(np.array(top), np.array(bot))
        parts.append(solid(ctx, v, f, fixed(ELASTIC), ao_scale=0.3))
    return merge(parts)


# ---------------------------------------------------------------------------------------------
# Sonnenhut
# ---------------------------------------------------------------------------------------------

HAT_TILT = 11.0       # Grad nach hinten gekippt (vorn höher – das Gesicht bleibt frei)
HAT_BRIM = 0.135      # Breite der Krempe (m)
HAT_WALL = 0.006      # Dicke des Kopfteils (m)


def hat(ctx, hair_points):
    """Sonnenhut mit breiter Krempe und Band: das Kopfteil passt sich an die Frisuren an (hair_points: Ecken aller
    Frisuren, die darunter passen sollen, Meter), sitzt auf ihnen und hängt am Kopf."""
    b = ctx["body"]
    names = ctx["names"]
    chin = b.chin
    o = S.head_point(chin, 0.0, 0.022, 0.285)
    a = math.radians(-HAT_TILT)
    R = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    lp = (np.concatenate(hair_points) - o) @ R          # in Hut-Koordinaten (z oben)
    band = lp[lp[:, 2] > -0.015]
    yc = 0.5 * (band[:, 1].max() + band[:, 1].min())
    rx = np.abs(band[:, 0]).max() + 0.008
    ry = np.abs(band[:, 1] - yc).max() + 0.008
    h = band[:, 2].max() + 0.014

    def dome(u):
        u = np.clip(u, 0.0, 1.0)
        return np.where(u < 0.22, 1.0 - 0.10 * u, (1.0 - 0.10 * 0.22) * np.sqrt(np.maximum(1.0 - ((u - 0.22) / 0.78) ** 2, 0.0)))

    # Passt alles hinein? Sonst das Kopfteil weiter machen
    for _ in range(20):
        rho = np.sqrt((band[:, 0] / rx) ** 2 + ((band[:, 1] - yc) / ry) ** 2)
        need = rho / np.maximum(dome(band[:, 2] / h), 1e-3)
        worst = need.max()
        if worst <= 0.985:
            break
        rx *= worst / 0.97
        ry *= worst / 0.97
        h *= 1.02
    rm = 0.5 * (rx + ry)
    t_out = 1.0 + HAT_WALL / rm

    def place(entry, ang):
        """Profil-Eintrag ("c", Anteil am Kopfteil-Oval, z) oder ("b", Meter über das Kopfteil hinaus, z) → Punkt."""
        kind, val, z = entry
        if kind == "c":
            xy = np.array([rx * math.cos(ang) * val, yc + ry * math.sin(ang) * val])
        else:
            xy = np.array([rx * math.cos(ang) * t_out, yc + ry * math.sin(ang) * t_out]) + np.array([math.cos(ang), math.sin(ang)]) * val
        return o + R @ np.array([xy[0], xy[1], z])

    H = h + HAT_WALL
    us = np.linspace(0.0, 1.0, 12)
    # außen vom Pol (oben) bis zum Rand des Kopfteils (z = 0), dann die Krempe hinaus und unten zurück, innen hinauf
    outer = [("c", 0.0, H)] + [("c", t_out * float(dome(1.0 - s)), H * (1.0 - s)) for s in us[1:]]
    brim_top, brim_bottom = [], []
    ds = np.linspace(0.0, HAT_BRIM, 10)
    for d in ds[1:]:
        u = d / HAT_BRIM
        ripple = 0.0010 * math.sin(2.0 * math.pi * d / 0.017)
        z = -0.002 - 0.028 * u ** 1.7 + ripple
        brim_top.append(("b", d, z))
        brim_bottom.append(("b", d, z - 0.008 * (1.0 - 0.45 * u)))
    edge = [("b", HAT_BRIM + 0.003, brim_top[-1][2] - 0.003)]
    inner = [("c", 1.0, -0.009)] + [("c", float(dome(s)), (h) * s) for s in us[1:-1]] + [("c", 0.0, h)]
    profile = outer + brim_top + edge + brim_bottom[::-1] + inner
    v, f = revolve(profile, 64, place)
    n = len(v)
    W = np.zeros((n, len(names)))
    W[:, names.index("Head")] = 1.0
    ao = np.ones(n)
    ao[1 + 64 * (len(profile) - len(inner) - 1):] = 0.55     # innen im Kopfteil
    main = {"P": {"Basis": v}, "faces": f, "W": W, "ao": ao, "height": v[:, 2], "margin": np.ones(n),
            "color": np.tile(WHITE, (n, 1))}
    # Hutband rund um das Kopfteil, mit kleiner Schleife an der linken Seite
    t_band = t_out + 0.004 / rm
    band_prof = [("c", t_band, 0.004), ("c", t_band, 0.034), ("c", t_out * float(dome(0.034 / H)) + 0.0005 / rm, 0.036),
                 ("c", t_out - 0.002 / rm, 0.004)]
    bv, bf = revolve_loop(band_prof, 64, place)
    nb_ = len(bv)
    Wb = np.zeros((nb_, len(names)))
    Wb[:, names.index("Head")] = 1.0
    parts = [main, {"P": {"Basis": bv}, "faces": bf, "W": Wb, "ao": np.full(nb_, 0.9), "height": bv[:, 2],
                    "margin": np.ones(nb_), "color": np.tile(fixed(HAT_BAND), (nb_, 1))}]
    ang = math.radians(160.0)
    side_pt = place(("c", t_band, 0.019), ang)
    nrm = R @ np.array([math.cos(ang) / rx, math.sin(ang) / ry, 0.0])
    nrm /= np.linalg.norm(nrm)
    up = R @ np.array([0.0, 0.0, 1.0])
    tang = np.cross(up, nrm)
    for s in (1, -1):
        # Schlaufen der Schleife: flach auf dem Band, links und rechts vom Knoten
        lv, lf = ellipsoid(side_pt + nrm * 0.004 + tang * s * 0.013, nrm, 0.011, 0.005)
        parts.append(_rigid(lv, lf, names, fixed(HAT_BAND)))
    kv, kf = ellipsoid(side_pt + nrm * 0.005, nrm, 0.006, 0.006)
    parts.append(_rigid(kv, kf, names, fixed(HAT_BAND)))
    return merge(parts)


def _rigid(v, f, names, color):
    n = len(v)
    W = np.zeros((n, len(names)))
    W[:, names.index("Head")] = 1.0
    return {"P": {"Basis": v}, "faces": f, "W": W, "ao": np.full(n, 0.9), "height": v[:, 2], "margin": np.ones(n),
            "color": np.tile(color, (n, 1))}
