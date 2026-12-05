"""Kleidungsstücke mit Details für die Chibi-Figuren (seit Schritt 2 von .scratch/outfits: Violettas Gärtner-Outfit).

Baut auf chibi_outfit auf (Hülle aus dem Körper, Saum im Shader) und ergänzt:
- Lagen auf einem Stück (patch): Brusttasche, Umschlag – aus der Außenseite des Stücks, ein Stück weiter außen.
- feste Teile (solid): Knöpfe, Rüschen, Schnürsenkel, Hutband – geschlossene Körper aus Vierecken. Gewichte und
  Formregler (dünn/dick) kommen von den nächsten Körper-Ecken, so bewegen sie sich mit. Feste Farbe je Ecke ("color":
  Deckkraft 0 = Stoff, 0,25 = Metall; ohne feste Farbe weiß mit Deckkraft 1 = Farbe aus Godot, chibi_cloth.gdshader).
- Hut: gedrehtes Profil, passt sich an die Frisuren darunter an (hat).
- Zöpfe: Form aus schrägen Strähnen entlang eines Wegs, der um Schultern und Brust herumführt (braids_field).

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
BRAID_TIE = (0.47, 0.57, 0.42)    # Haarband an den Zöpfen (salbeigrün wie die Latzhose)

# Vorschau-Farben (Kontrollbilder in Blender; in Godot frei wählbar)
PREVIEW = {"shoes_loafer": (0.36, 0.16, 0.12), "shoes_mary_jane": (0.13, 0.12, 0.12), "boots_chelsea": (0.42, 0.27, 0.16),
           "skirt_pleated": (0.42, 0.20, 0.18), "skirt_midi": (0.55, 0.38, 0.22), "trousers_wide": (0.30, 0.38, 0.52),
           "blouse_collar": (0.95, 0.93, 0.88), "turtleneck": (0.42, 0.18, 0.18), "blouse_puff": (0.93, 0.88, 0.76), "dungarees": (0.56, 0.64, 0.50), "boots_lace": (0.50, 0.32, 0.18),
           "hair_braids": (0.30, 0.19, 0.12), "hat_sun": (0.82, 0.46, 0.20)}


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


def field_normal(field, p, h=1e-4):
    p = np.atleast_2d(p)
    g = np.zeros_like(p)
    for i in range(3):
        e = np.zeros(3)
        e[i] = h
        g[:, i] = field.eval_points(p + e) - field.eval_points(p - e)
    return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-12)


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

def shell_piece(ctx, cuts, offset, smooth=10, floor=False, color=None):
    """Hülle aus dem Körper (chibi_outfit.shell) mit Farbe je Ecke."""
    d = O.shell(ctx["P"], ctx["faces"], ctx["W"], ctx["ao"], cuts=cuts, offset=offset, fields=ctx["fields"],
                shifts=ctx["shifts"], smooth=smooth, floor=floor)
    d["color"] = np.tile(WHITE if color is None else color, (len(d["margin"]), 1))
    return d


def patch(ctx, data, region, lift, smooth=3, color=None, rim_dark=0.0, rim_width=0.004, edge_lift=0.0, edge_width=0.006):
    """Lage auf der Außenseite eines Stücks (Tasche, Umschlag): dort, wo region >= 0, lift weiter außen (mehr als
    chibi_outfit.INNER, sonst wäre der Rand dünner als nichts). Eigene Schnittlinie = eigener glatter Saum.
    rim_dark: am Rand so viel dunkler (Naht und Schatten – sonst sieht man eine Lage in derselben Farbe kaum).
    edge_lift: der Rand steht so viel weiter ab (auf edge_width nach innen auslaufend) – wirft einen Schatten (Kragen)."""
    m, fo = data["n_outer"], data["f_outer"]
    P = {s: p[:m] for s, p in data["P"].items()}
    zero = {s: np.zeros((m, 3)) for s in P}

    def offset(p, n):
        return lift + edge_lift * (1.0 - O.smoothstep(0.0, edge_width, region(p)))
    d = O.shell(P, data["faces"][:fo], data["W"][:m], data["ao"][:m], cuts=[region],
                offset=offset, fields=ctx["fields"], shifts=zero, smooth=smooth)
    d["color"] = np.tile(WHITE if color is None else color, (len(d["margin"]), 1))
    if rim_dark > 0.0:
        d["ao"] = d["ao"] * (1.0 - rim_dark * (1.0 - O.smoothstep(0.0, rim_width, d["margin"])))
    return d


def solid(ctx, verts, faces, color=None, ao_scale=0.5):
    """Festes Teil (Knopf, Rüsche …): Gewichte und Formregler von den nächsten Körper-Ecken."""
    W, D, ao = from_body(ctx, verts)
    P = {"Basis": verts}
    for s, dv in D.items():
        P[s] = verts + dv
    n = len(verts)
    return {"P": P, "faces": faces, "W": W, "ao": 1.0 - ao_scale * (1.0 - ao), "height": verts[:, 2],
            "margin": np.ones(n), "color": np.tile(WHITE if color is None else color, (n, 1))}


def merge(parts):
    """Mehrere Teile zu einem Stück (gleiche Formregler)."""
    out = {"P": {s: [] for s in parts[0]["P"]}, "faces": [], "W": [], "ao": [], "height": [], "margin": [],
           "color": []}
    base = 0
    for d in parts:
        n = len(d["margin"])
        for s in out["P"]:
            out["P"][s].append(d["P"][s])
        out["faces"].append(d["faces"] + base)
        for key in ("W", "ao", "height", "margin", "color"):
            out[key].append(d[key])
        base += n
    res = {"P": {s: np.concatenate(v) for s, v in out["P"].items()}, "faces": np.concatenate(out["faces"])}
    for key in ("W", "ao", "height", "margin", "color"):
        res[key] = np.concatenate(out[key])
    return res


def outer_normals(data):
    m, fo = data["n_outer"], data["f_outer"]
    return O.vertex_normals(data["P"]["Basis"][:m], data["faces"][:fo])


def on_piece(data, origin, direction, max_dist=np.inf):
    """Außenpunkt eines Stücks entlang eines Strahls (origin innen, direction nach außen): der äußerste Treffer auf der
    Außenseite (Dreiecke der Vierecke, Möller-Trumbore) bis max_dist (m; sonst trifft ein Strahl zur Innenseite eines
    Fußes auch den anderen Fuß). Liefert (Punkt, Normale der getroffenen Fläche)."""
    m, fo = data["n_outer"], data["f_outer"]
    p = data["P"]["Basis"]
    f = data["faces"][:fo]
    o = np.asarray(origin, np.float64)
    d = np.asarray(direction, np.float64)
    d /= np.linalg.norm(d)
    best_t, best_n = -1.0, None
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
                best_t, best_n = t[i], (n if n @ d > 0 else -n)
    if best_n is None:
        raise ValueError(f"on_piece: kein Treffer von {o} in Richtung {d}")
    return o + d * best_t, best_n


def _shoulder(body):
    """Etwas mehr Luft oben an den Schultern (wie chibi_outfit.garment_specs)."""
    nb = body.neck_base
    return lambda p: 0.0065 * O.smoothstep(nb - 0.085, nb - 0.035, p[:, 2]) * O.smoothstep(0.025, 0.055, np.abs(p[:, 0]))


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

def blouse_puff(ctx):
    """Cremefarbene Bluse: Puffärmel bis unter den Ellbogen mit Rüsche, kleiner Rüschenkragen, Perlmuttknöpfe.
    Wird in Hose, Rock oder Latzhose gesteckt (Saum tief)."""
    b = ctx["body"]
    field = ctx["fields"]["Basis"]
    cr, T, nb, sx = b.crotch, b.T, b.neck_base, b.shoulder_x
    ua, fa = b.upper_arm, b.fore_arm
    elbow = sx + ua
    cut_x = elbow + 0.42 * fa
    sh = _shoulder(b)

    def off(p, n):
        ax = np.abs(p[:, 0])
        puff = 0.019 * O.smoothstep(sx - 0.004, sx + 0.050, ax) * (1.0 - O.smoothstep(sx + 0.40 * ua, sx + 0.85 * ua, ax))
        gather = 0.008 * O.smoothstep(elbow - 0.01, cut_x, ax)
        return 0.0095 + sh(p) + puff + gather

    cuts = [lambda p: p[:, 2] - (cr + 0.10 * T), lambda p: (nb + 0.004) - p[:, 2], lambda p: cut_x - np.abs(p[:, 0])]
    main = shell_piece(ctx, cuts, off, smooth=10)
    parts = [main]
    segs, rings = 40, 5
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
    # Rüschenkragen: steht am Hals hoch und fällt leicht nach außen
    zc = nb + 0.012
    c = np.array([0.0, 0.0, zc])
    ext = body_surface(field, np.tile(c, (4, 1)), [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0)], 0.2)
    c[1] = 0.5 * (ext[2, 1] + ext[3, 1])
    d = np.stack([np.cos(ang), np.sin(ang), np.zeros(segs)], axis=1)
    r_neck = np.linalg.norm(body_surface(field, np.tile(c, (segs, 1)), d, 0.2) - c, axis=1)
    ring_pts, dirs = [], []
    for j in range(rings + 1):
        t = j / rings
        z = nb - 0.004 + 0.030 * t
        r = r_neck + 0.0108 + 0.012 * t ** 1.5 + 0.0028 * t * np.sin(16 * ang)
        ring_pts.append(np.array([c[0], c[1], z]) + d * r[:, None])
        dirs.append(d)
    v, f = strip_ring(np.array(ring_pts), np.array(dirs), 0.0016)
    parts.append(solid(ctx, v, f))
    # Perlmuttknöpfe vorn (unter dem Kragen; weiter unten verdeckt sie meist die Latzhose)
    for z in (nb - 0.030, nb - 0.060, nb - 0.090):
        pt, n = on_piece(main, np.array([0.0, 0.0, z]), (0.0, -1.0, 0.0))
        v, f = ellipsoid(pt + n * 0.0008, n, 0.0042, 0.0022)
        parts.append(solid(ctx, v, f, fixed(PEARL), ao_scale=0.2))
    return merge(parts)


# ---------------------------------------------------------------------------------------------
# Bluse mit Bubikragen (seit Schritt 4 von .scratch/outfits)
# ---------------------------------------------------------------------------------------------

def blouse_collar(ctx):
    """Bluse mit Bubikragen: runder, flacher Kragen in zwei Hälften (vorn treffen sich die runden Ecken), lange
    Puffärmel – oben bauschig, über dem Bündchen gerafft –, Perlmuttknöpfe vorn. Wird in Hose oder Rock gesteckt."""
    b = ctx["body"]
    cr, T, nb, sx = b.crotch, b.T, b.neck_base, b.shoulder_x
    ua, fa = b.upper_arm, b.fore_arm
    elbow = sx + ua
    cut_x = sx + ua + fa - 0.016
    cuff_w = 0.017 * (T / 0.452)
    sh = _shoulder(b)

    def off(p, n):
        ax = np.abs(p[:, 0])
        puff = 0.015 * O.smoothstep(sx - 0.004, sx + 0.045, ax) * (1.0 - O.smoothstep(sx + 0.35 * ua, sx + 0.8 * ua, ax))
        # über dem Bündchen gerafft: der Stoff bauscht sich und fällt dann eng ins Bündchen
        blouson = 0.0065 * O.smoothstep(elbow - 0.01, cut_x - cuff_w - 0.012, ax) \
            * (1.0 - O.smoothstep(cut_x - cuff_w - 0.007, cut_x - cuff_w + 0.001, ax))
        return 0.0095 + sh(p) + puff + blouson

    neck = O.neckline(b, 0.066, 0.058, 0.074, 0.010, -0.002)
    cuts = [lambda p: p[:, 2] - (cr + 0.10 * T), neck, lambda p: cut_x - np.abs(p[:, 0])]
    main = shell_piece(ctx, cuts, off, smooth=10)
    parts = [main]
    # Bündchen: Band am Ärmelende, steht 2 mm über den Ärmel hinaus (verdeckt dessen Saum)
    parts.append(patch(ctx, main, lambda p: np.minimum(np.abs(p[:, 0]) - (cut_x - cuff_w), (cut_x + 0.002) - np.abs(p[:, 0])),
                       0.0028, smooth=2, rim_dark=0.25, rim_width=0.004))
    # Bubikragen: liegt flach um den Ausschnitt, vorn laufen beide Hälften rund zusammen
    width = 0.022 * (T / 0.452)

    def collar(p):
        f = neck(p)
        a = np.arctan2(p[:, 0], -(p[:, 1] - O.NECK_Y))   # 0 = vorn
        k = np.clip((0.65 - np.abs(a)) / 0.65, 0.0, 1.0)
        w = width * np.sqrt(np.maximum(1.0 - k * k, 0.0))
        return np.minimum(w - f, f + 0.0015)
    parts.append(patch(ctx, main, collar, 0.0036, smooth=2, rim_dark=0.45, rim_width=0.005, edge_lift=0.0026))
    # Perlmuttknöpfe vorn unter dem Kragen
    for i in range(4):
        z = nb - 0.040 - i * 0.028 * (T / 0.452)
        pt, n = on_piece(main, np.array([0.0, 0.0, z]), (0.0, -1.0, 0.0))
        v, f = ellipsoid(pt + n * 0.0008, n, 0.0040, 0.0021)
        parts.append(solid(ctx, v, f, fixed(PEARL), ao_scale=0.2))
    return merge(parts)


# ---------------------------------------------------------------------------------------------
# Rollkragenpullover (seit Schritt 4 von .scratch/outfits)
# ---------------------------------------------------------------------------------------------

def turtleneck(ctx):
    """Rollkragenpullover: Pullover mit engem Ausschnitt, darauf ein dicker, umgeschlagener Kragen um den Hals bis knapp
    unters Kinn (vorn etwas tiefer als hinten). Unten sitzt der Kragen auf dem Pullover und verdeckt dessen Ausschnitt."""
    b = ctx["body"]
    field = ctx["fields"]["Basis"]
    cr, T, nb, sx = b.crotch, b.T, b.neck_base, b.shoulder_x
    wrist = sx + b.upper_arm + b.fore_arm
    spec = O.garment_specs(b)["sweater"]
    shell_off = spec["offset"]
    cuts = [lambda p: p[:, 2] - (cr + 0.13 * T), O.neckline(b, 0.060, 0.056, 0.062, 0.004, -0.006),
            lambda p: (wrist - 0.014) - np.abs(p[:, 0])]
    main = shell_piece(ctx, cuts, shell_off, smooth=16)
    # Kragen: Ringe um die Halsmitte von unten (auf dem Pullover) bis oben (unter dem Kinn). Ab FOLD liegt der
    # umgeschlagene Teil darüber (dicker, gerippt, gewölbt); unter seiner Kante eine Schattenfuge.
    segs, rows, fold = 96, 12, 0.30
    a = 2.0 * math.pi * np.arange(segs) / segs
    d = np.stack([np.sin(a), -np.cos(a), np.zeros(segs)], axis=1)   # a = 0: vorn
    z_bot = nb + 0.003
    z_top = nb + 0.044 - 0.004 * np.cos(a)
    rings, dirs, shade = [], [], []
    for j in range(rows + 1):
        t = j / rows
        z = z_bot + (z_top - z_bot) * t
        c = np.stack([np.zeros(segs), np.full(segs, O.NECK_Y), z], axis=1)
        surf = body_surface(field, c, d, 0.3)
        # immer etwas weiter draußen als der Pullover darunter (rundum geglättet)
        off = np.maximum(shell_off(surf, None) + 0.0022, 0.012)
        for _ in range(4):
            off = 0.5 * off + 0.25 * (np.roll(off, 1) + np.roll(off, -1))
        folded = O.smoothstep(fold - 0.04, fold + 0.02, t)
        roll = math.sin(math.pi * float(np.clip((t - fold) / (1.0 - fold), 0.0, 1.0)))
        off = off + folded * (0.0045 + 0.0035 * roll + 0.0010 * np.cos(36.0 * a)) - 0.0020 * (t >= 1.0)
        rings.append(surf + d * off[:, None])
        dirs.append(d)
        shade.append(0.62 if fold - 0.10 <= t < fold else 1.0)
    v, f = strip_ring(np.array(rings), np.array(dirs), 0.005)
    collar = solid(ctx, v, f, ao_scale=0.4)
    collar["ao"] = collar["ao"] * np.tile(np.repeat(shade, segs), 2)
    return merge([main, collar])


# ---------------------------------------------------------------------------------------------
# Latzhose
# ---------------------------------------------------------------------------------------------

def dungarees(ctx):
    """Weite Latzhose: Latz mit Brusttasche, Träger über die Schultern mit Messingknöpfen, Knöpfe an der Hüfte,
    Umschlag unten. Liegt über Bluse und Shirt (Latz und Träger weiter außen als jedes Oberteil)."""
    b = ctx["body"]
    field = ctx["fields"]["Basis"]
    cr, T, nb = b.crotch, b.T, b.neck_base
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
        bib = np.minimum.reduce([bib_top - z, hw(z) - np.abs(x), -(y + 0.02), z - (waist - 0.04)])
        strap = np.minimum.reduce([sw - np.abs(np.abs(x) - xs), (nb + 0.02) - z, z - (waist - 0.01)])
        return np.maximum.reduce([trousers, bib, strap])

    def legs_off(z):
        # unten weit, oben an der Taille so weit draußen, dass keine Bluse und kein Shirt durchschaut
        return 0.0135 + 0.0055 * O.smoothstep(cr - 0.02, z_cb + 0.05, z) + 0.0045 * O.smoothstep(cr - 0.03, cr + 0.06, z)

    def off(p, n):
        z = p[:, 2]
        up = O.smoothstep(waist - 0.02, waist + 0.02, z)
        return legs_off(z) * (1.0 - up) + (0.0168 + sh(p)) * up

    main = shell_piece(ctx, [region], off, smooth=12)
    parts = [main]
    # Umschlag: ein breiter Ring unten an den Beinen, außen auf der Hose
    cuff_h = 0.042 * (T / 0.452)
    parts.append(patch(ctx, main, lambda p: np.minimum(p[:, 2] - z_cb, (z_cb + cuff_h) - p[:, 2]), 0.0052, smooth=2,
                       rim_dark=0.25, rim_width=0.005))
    # Brusttasche mitten auf dem Latz
    pw = 0.032 * (T / 0.452)
    parts.append(patch(ctx, main, lambda p: np.minimum.reduce([(bib_top - 0.016) - p[:, 2], p[:, 2] - (bib_top - 0.078 * (T / 0.452)),
                                                              pw - np.abs(p[:, 0]), -(p[:, 1] + 0.03)]), 0.0036, smooth=2,
                       rim_dark=0.35, rim_width=0.0045))
    # Messingknöpfe: wo die Träger am Latz enden, und seitlich an der Hüfte
    for side in (1, -1):
        pt, n = on_piece(main, np.array([side * xs, 0.0, bib_top - 0.010]), (0.0, -1.0, 0.0))
        v, f = ellipsoid(pt + n * 0.0016, n, 0.0066, 0.0032)
        parts.append(solid(ctx, v, f, fixed(BRASS, metal=True), ao_scale=0.2))
        pt, n = on_piece(main, np.array([0.0, 0.0, waist - 0.012]), (side, 0.0, 0.0))
        v, f = ellipsoid(pt + n * 0.0016, n, 0.0060, 0.0030)
        parts.append(solid(ctx, v, f, fixed(BRASS, metal=True), ao_scale=0.2))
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
    return {"P": P, "faces": faces, "W": W, "ao": 0.6 + 0.4 * ao, "height": verts[:, 2], "margin": np.ones(n),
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


def plate(ctx, main, outline, direction, nu=7, nv=7, lift=0.0026, color=None, rim_dark=0.35):
    """Flaches Teil auf einem Stück (Gesäßtasche) mit scharfen Kanten: outline(u, v) für u, v in 0 … 1 → Punkt innen im
    Körper; von dort entlang direction auf die Außenseite von main projiziert. Am Rand dunkler (Naht, Schatten)."""
    top, bottom, rim = [], [], []
    for i in range(nu):
        for j in range(nv):
            pt, n = on_piece(main, outline(i / (nu - 1), j / (nv - 1)), direction)
            top.append(pt + n * lift)
            bottom.append(pt + n * 0.0004)
            rim.append(i in (0, nu - 1) or j in (0, nv - 1))
    v, f = slab_grid(np.array(top).reshape(nu, nv, 3), np.array(bottom).reshape(nu, nv, 3))
    d = solid(ctx, v, f, color, ao_scale=0.4)
    d["ao"] = d["ao"] * np.tile(np.where(rim, 1.0 - rim_dark, 1.0), 2)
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
        parts.append(plate(ctx, main, pocket, (0.0, 1.0, 0.0)))
    # Knopf vorn am Bund
    pt, n = on_piece(main, np.array([0.0, 0.0, waist - band_h / 2]), (0.0, -1.0, 0.0))
    v, f = ellipsoid(pt + n * 0.0024, n, 0.0042, 0.0024)
    parts.append(solid(ctx, v, f, fixed(JEANS_BUTTON, metal=True), ao_scale=0.2))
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
    # Riegel quer über den Spann, in der Mitte ein Schlitz
    y_s = -0.054

    def saddle(p):
        dx, dy, z = foot_local(b, p)
        band = 0.0055 - np.abs(dy - y_s)
        slot = (np.hypot(dx / 0.0105, (dy - y_s) / 0.0026) - 1.0) * 0.0026
        return np.minimum.reduce([band, z - 0.026, slot])
    parts.append(patch(ctx, main, saddle, 0.0024, smooth=2, rim_dark=0.5, rim_width=0.003))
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
    phis = np.radians(np.linspace(-100.0, 100.0, 25))
    for side in (1, -1):
        top, bot = [], []
        for phi in phis:
            row_t, row_b = [], []
            for off_y in (-w, w):
                o, d = _foot_ray(b, side, dy_s + off_y, 0.030, phi, tilt)
                pt, n = on_piece(sock, o, d, max_dist=0.08)
                row_t.append(pt + n * 0.0022)
                row_b.append(pt + n * 0.0004)
            top.append(row_t)
            bot.append(row_b)
        v, f = slab_grid(np.array(top), np.array(bot))
        parts.append(solid(ctx, v, f, strap_col, ao_scale=0.35))
        # Schnalle außen: Rähmchen auf dem Riemchen
        i = int(np.argmin(np.abs(phis - math.radians(62.0))))
        c = 0.5 * (np.array(top[i][0]) + np.array(top[i][1]))
        tang = np.array(top[i + 1][0]) - np.array(top[i - 1][0])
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
        parts.append(solid(ctx, v, f, fixed(BUCKLE, metal=True), ao_scale=0.2))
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
# Zöpfe
# ---------------------------------------------------------------------------------------------

def _catmull(points, samples):
    p = np.asarray(points, np.float64)
    p = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]])
    out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0.0, 1.0, samples, endpoint=False):
            t2, t3 = t * t, t * t * t
            out.append(0.5 * ((2 * p[i]) + (-p[i - 1] + p[i + 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t2
                              + (-p[i - 1] + 3 * p[i] - 3 * p[i + 1] + p[i + 2]) * t3))
    out.append(p[-2])
    return np.array(out)


def braid_path(ctx, side, clearance):
    """Weg eines Zopfs (Meter): hinter dem Ohr gebunden, unter dem Ohr nach vorn, über das Schlüsselbein und vorn auf
    die Brust. Nie näher als clearance an Rumpf und Hals (dicke Form, mit Platz für Kleidung)."""
    b = ctx["body"]
    chin, T = b.chin, b.T
    k = T / 0.452
    keys = [S.head_point(chin, side * 0.172, 0.085, 0.115), S.head_point(chin, side * 0.178, 0.025, -0.025),
            np.array([side * 0.150 * k, -0.05, chin - 0.24 * T]), np.array([side * 0.120 * k, -0.12, chin - 0.42 * T]),
            np.array([side * 0.110 * k, -0.14, chin - 0.56 * T])]
    path = _catmull(keys, 10)
    fat = ctx["bodies"]["fat"].parts
    trunk = S.Group("trunk", [("union", fat["torso"], 0.0), ("union", fat["neck"], 0.01)])
    for _ in range(3):
        for _ in range(6):
            d = trunk.eval_points(path) - clearance
            push = np.maximum(-d, 0.0)
            push[: len(path) // 5] = 0.0     # oben am Kopf bleibt der Zopf, wo er gebunden ist
            path = path + field_normal(trunk, path) * push[:, None]
        q = path.copy()
        q[1:-1] = 0.25 * path[:-2] + 0.5 * path[1:-1] + 0.25 * path[2:]
        path = q
    return path


def braids_field(ctx):
    """Frisur „zwei geflochtene Zöpfe“ (Kopf-Einheiten wie chibi_outfit.hair_field): Haube mit Mittelscheitel, Strähnen
    an den Schläfen, zwei Zöpfe aus schrägen Strähnen mit Haarband und Büschel. Liefert (Form, Haarbänder [Mitte, Achse])."""
    b = ctx["body"]
    chin = b.chin
    k = S.HEAD_K
    E, C = O._E, O._C
    items = [
        ("union", E(chin, (0, 0.024, 0.240), (0.224, 0.200, 0.198)), 0.0),
        ("union", E(chin, (0.160, 0.020, 0.170), (0.070, 0.130, 0.110)), 0.05 * k),
        ("union", E(chin, (-0.160, 0.020, 0.170), (0.070, 0.130, 0.110)), 0.05 * k),
        # hinten bis in den Nacken (die Haare laufen zu den Zöpfen)
        ("union", E(chin, (0, 0.090, 0.140), (0.205, 0.135, 0.160)), 0.05 * k),
        ("intersect", O._cut_below(chin, 0.090, 0.030), 0.02 * k),
        ("subtract", O._B(chin, (0.0, -0.30, (0.262 - 0.10) / 2.0), (0.150 - 0.035, 0.26 - 0.035, (0.262 + 0.10) / 2.0 - 0.035), 0.035), 0.020 * k),
        # Mittelscheitel
        ("subtract", E(chin, (0.0, -0.05, 0.436), (0.007, 0.17, 0.028)), 0.004 * k),
    ]
    # lose Strähnen an den Schläfen (rahmen das Gesicht, neben den Augen)
    for s in (1, -1):
        items.append(("union", C(chin, (s * 0.160, -0.118, 0.215), (s * 0.172, -0.146, 0.125), 0.016, 0.010), 0.02 * k))
        items.append(("union", C(chin, (s * 0.172, -0.146, 0.125), (s * 0.164, -0.138, 0.065), 0.010, 0.005), 0.01 * k))
    ties = []
    for s in (1, -1):
        path = braid_path(ctx, s, 0.050)
        seg = np.linalg.norm(np.diff(path, axis=0), axis=1)
        arc = np.concatenate([[0.0], np.cumsum(seg)])
        total = arc[-1]

        def at(a):
            i = int(np.clip(np.searchsorted(arc, a) - 1, 0, len(path) - 2))
            t = (a - arc[i]) / max(seg[i], 1e-9)
            p = path[i] * (1 - t) + path[i + 1] * t
            tan = path[i + 1] - path[i]
            return p, tan / np.linalg.norm(tan)

        # Ansatz: dicker Strang aus der Haube
        p0, t0 = at(0.0)
        p1, _ = at(0.035)
        items.append(("union", S.RoundCone("root", p0, p1, 0.032, 0.025), 0.02))
        tie_a = total - 0.050
        a, i = 0.020, 0
        while a < tie_a - 0.006:
            p, t = at(a)
            out = p - S.head_point(chin, 0.0, 0.05, 0.10)
            out -= t * (out @ t)
            out /= np.linalg.norm(out)
            lat = np.cross(t, out)
            r = 0.025 - 0.007 * (a / tie_a)
            sig = 1.0 if i % 2 == 0 else -1.0
            lobe_a = p + lat * sig * 0.40 * r - t * 0.011 + out * 0.002
            lobe_b = p - lat * sig * 0.18 * r + t * 0.013
            items.append(("union", S.RoundCone("lobe", lobe_a, lobe_b, 0.82 * r, 0.66 * r), 0.0035))
            a += 0.022
            i += 1
        pt, tt = at(tie_a)
        rot = np.stack(frame(tt) + (tt,), axis=1)   # Spalten: quer, quer, entlang
        items.append(("union", S.Ellipsoid("tie", pt, np.array([0.0165, 0.0165, 0.0065]), rot=rot), 0.002))
        ties.append((pt, tt))
        pe, te = at(min(total, tie_a + 0.040))
        items.append(("union", S.RoundCone("tuft", pt + tt * 0.004, pe, 0.012, 0.019), 0.004))
        items.append(("union", S.RoundCone("tip", pe, pe + te * 0.014, 0.019, 0.005), 0.004))
    return S.Group("hair_braids", items), ties


def braid_weights_colors(ctx, p, ties):
    """Gewichte (oben Kopf, unten die Brust – die Zöpfe liegen auf) und Farben (Haarbänder) der Zopf-Frisur."""
    b = ctx["body"]
    names = ctx["names"]
    W = np.zeros((len(p), len(names)))
    chest = O.smoothstep(b.chin - 0.02, b.chin - 0.13, p[:, 2])
    W[:, names.index("Head")] = 1.0 - chest
    W[:, names.index("UpperChest")] = chest
    color = np.tile(WHITE, (len(p), 1))
    for c, t in ties:
        along = np.abs((p - c) @ t)
        near = np.linalg.norm(p - c, axis=1) < 0.026
        color[(along < 0.0064) & near] = fixed(BRAID_TIE)
    return W, color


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
    local = (v - o) @ R
    rho = np.sqrt((local[:, 0] / rx) ** 2 + ((local[:, 1] - yc) / ry) ** 2)
    ao[(rho < 1.0005) & (local[:, 2] < h)] = 0.55     # innen im Kopfteil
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
