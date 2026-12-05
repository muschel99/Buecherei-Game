"""Frisuren aus Strähnen (seit Schritt 4d von .scratch/outfits).

Wunsch der Entwicklerin: Volumen, dicke stilisierte Strähnen wie bei den Figuren aus Disney Dreamlight Valley, und jede
Strähne hat einen Ursprung (Scheitel, Wirbel, Haaransatz) – nichts sieht aus wie ein runder Körper, der nur angeklebt
ist. Darum ist hier jede Strähne ein eigener geschlossener Körper: eine leicht abgeflachte Linse (unten flacher, oben
gewölbt), die an der Wurzel aus der Kopfhaut wächst, über den Kopf fließt und spitz endet. Benachbarte Strähnen liegen
übereinander wie Dachziegel; zwischen ihnen bleiben Rillen mit Schatten. Darunter liegt eine dünne Haube (damit nirgends
Kopfhaut durchschaut, z. B. am Scheitel).

Maße der Schlüsselpunkte in Kopf-Einheiten wie chibi_sdf.head_point (Kinn auf 0, Kopf 0,41 hoch gebaut), gebaut wird in
Metern. Eine Strähne = Liste von Schlüsseln (Punkt, lift): mit lift wird der Punkt vom Schädel-Mittelpunkt aus auf die
Kopfhaut gelegt und lift weiter außen (Volumen), ohne lift ist er frei (hängende Haare; dann nur mit Abstand zu Kopf
und Körper). Läuft in Blender (Verschattung mit mathutils.bvhtree).
"""

import math

import numpy as np

import chibi_sdf as S

K = S.HEAD_K
CRANIUM_C = np.array((0.0, 0.012, 0.232))   # Schädel-Mittelpunkt (Kopf-Einheiten, wie chibi_sdf.head_group)
RING = 12          # Ecken je Querschnitt einer Strähne (gerade)
STEP = 0.010       # Abstand der Querschnitte entlang der Strähne (m)
ROOT_SINK = 0.006  # Wurzel so weit unter der Haube (m): die Strähne wächst sichtbar heraus


def smoothstep(a, b, x):
    t = np.clip((np.asarray(x, np.float64) - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def _normal(field, p, h=1e-4):
    p = np.atleast_2d(p)
    g = np.zeros_like(p)
    for i in range(3):
        e = np.zeros(3)
        e[i] = h
        g[:, i] = field.eval_points(p + e) - field.eval_points(p - e)
    return g / np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-12)


def catmull(points, step):
    """Weicher Weg durch die Punkte (Catmull-Rom, zentripetal), etwa alle step Meter ein Punkt."""
    p = np.asarray(points, np.float64)
    if len(p) == 2:
        p = np.array([p[0], 0.5 * (p[0] + p[1]), p[1]])
    p = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]])
    out = []
    for i in range(1, len(p) - 2):
        p0, p1, p2, p3 = p[i - 1], p[i], p[i + 1], p[i + 2]
        n = max(2, int(math.ceil(np.linalg.norm(p2 - p1) / step)))
        t0 = 0.0
        t1 = t0 + max(np.linalg.norm(p1 - p0), 1e-6) ** 0.5
        t2 = t1 + max(np.linalg.norm(p2 - p1), 1e-6) ** 0.5
        t3 = t2 + max(np.linalg.norm(p3 - p2), 1e-6) ** 0.5
        for t in np.linspace(t1, t2, n, endpoint=False):
            a1 = (t1 - t) / (t1 - t0) * p0 + (t - t0) / (t1 - t0) * p1
            a2 = (t2 - t) / (t2 - t1) * p1 + (t - t1) / (t2 - t1) * p2
            a3 = (t3 - t) / (t3 - t2) * p2 + (t - t2) / (t3 - t2) * p3
            b1 = (t2 - t) / (t2 - t0) * a1 + (t - t0) / (t2 - t0) * a2
            b2 = (t3 - t) / (t3 - t1) * a2 + (t - t1) / (t3 - t1) * a3
            out.append((t2 - t) / (t2 - t1) * b1 + (t - t1) / (t2 - t1) * b2)
    out.append(p[-2])
    return np.array(out)


def resample(path, step):
    """Gleichmäßig verteilte Punkte entlang des Wegs (alle step Meter)."""
    seg = np.linalg.norm(np.diff(path, axis=0), axis=1)
    arc = np.concatenate([[0.0], np.cumsum(seg)])
    n = max(3, int(math.ceil(arc[-1] / step)) + 1)
    s = np.linspace(0.0, arc[-1], n)
    return np.stack([np.interp(s, arc, path[:, i]) for i in range(3)], axis=1)


class Head:
    """Kopf einer Figur für die Frisuren: Kopfhaut (ohne Nase und Ohren) zum Auflegen, mit Ohren für den Abstand, und
    der Körper der dicken Form (Hals, Schultern, Brust) für hängende Haare."""

    def __init__(self, body, fat_body=None):
        self.chin = body.chin
        self.scalp = S.head_group(body.chin, with_nose=False, with_ears=False)
        self.head = S.head_group(body.chin, with_nose=True, with_ears=True)
        fat = (fat_body or body).parts
        self.trunk = S.Group("trunk", [("union", fat["torso"], 0.0), ("union", fat["neck"], 0.01)])
        self.center = self.m(CRANIUM_C)

    def m(self, hu):
        """Kopf-Einheiten → Meter."""
        out = np.asarray(hu, np.float64) * K
        out[..., 2] += self.chin
        return out

    def on_scalp(self, p, lift):
        """Punkte (m) vom Schädel-Mittelpunkt aus auf die Kopfhaut gelegt, lift (m) weiter außen."""
        p = np.atleast_2d(p)
        d = p - self.center
        d /= np.linalg.norm(d, axis=1, keepdims=True)
        hit, ok = S.raycast(self.scalp, self.center + d * 0.6, -d, tmax=0.6)
        hit = np.where(ok[:, None], hit, p)
        n = _normal(self.scalp, hit)
        return hit + n * np.asarray(lift, np.float64).reshape(-1, 1), n

    def keep_out(self, path, clear_head, clear_trunk, fixed=1):
        """Freie Teile einer Strähne nie näher als clear_head an Kopf (mit Ohren) und clear_trunk an Hals und Rumpf."""
        p = path.copy()
        for _ in range(4):
            for field, clear in ((self.head, clear_head), (self.trunk, clear_trunk)):
                d = field.eval_points(p) - clear
                push = np.maximum(-d, 0.0)
                push[:fixed] = 0.0
                p = p + _normal(field, p) * push[:, None]
            q = p.copy()
            q[1:-1] = 0.25 * p[:-2] + 0.5 * p[1:-1] + 0.25 * p[2:]
            q[:fixed] = p[:fixed]
            p = q
        return p


class Strand:
    """Eine Strähne: Weg (m), Breite und Dicke (m, am breitesten Teil), Lage der flachen Seite (out: zeigt vom Kopf
    weg). Breite und Dicke laufen an der Wurzel (root) und zur Spitze (tip) aus; lobes=2: zwei Wülste nebeneinander
    (breite Strähne, aus zwei kleineren zusammengelegt – wie die Rillen der geschnitzten Vorlagen)."""

    def __init__(self, path, width, thick, out, root=0.12, tip=0.35, lobes=1, tip_width=0.0, shade=1.0):
        self.path, self.width, self.thick, self.out = path, width, thick, out
        self.root, self.tip, self.lobes, self.tip_width, self.shade = root, tip, lobes, tip_width, shade


def path_from_keys(head, keys, clear_head=0.010, clear_trunk=0.012, face=None):
    """Weg einer Strähne aus Schlüsseln [(Punkt in Kopf-Einheiten, lift in Kopf-Einheiten oder None)].
    face: Richtung, in die die flache Seite der freien (hängenden) Teile zeigen soll (z. B. nach vorn bei Strähnen
    neben dem Gesicht – sonst sähe man von vorn nur ihre schmale Kante). Liefert (Weg in m, Richtung „außen“ je Punkt)."""
    pts, lifts = [], []
    for p, lift in keys:
        pm = head.m(p)
        if lift is not None:
            pm, _ = head.on_scalp(pm, lift * K)
            pm = pm[0]
        pts.append(pm)
        lifts.append(lift)
    path = resample(catmull(pts, STEP * 0.5), STEP)
    # zu jedem Punkt: Anteil entlang der Schlüssel (für lift zwischen zwei Schlüsseln auf dem Kopf)
    key_arc = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(np.array(pts), axis=0), axis=1))])
    seg = np.linalg.norm(np.diff(path, axis=0), axis=1)
    arc = np.concatenate([[0.0], np.cumsum(seg)])
    arc_k = arc / arc[-1] * key_arc[-1]
    on = np.zeros(len(path), bool)
    lift_v = np.zeros(len(path))
    for i in range(len(keys) - 1):
        if lifts[i] is None or lifts[i + 1] is None:
            continue
        sel = (arc_k >= key_arc[i]) & (arc_k <= key_arc[i + 1])
        t = (arc_k[sel] - key_arc[i]) / max(key_arc[i + 1] - key_arc[i], 1e-9)
        lift_v[sel] = (lifts[i] + (lifts[i + 1] - lifts[i]) * smoothstep(0.0, 1.0, t)) * K
        on[sel] = True
    if on.any():
        path[on], _ = head.on_scalp(path[on], lift_v[on])
    # die freien Teile mit Abstand zu Kopf und Körper, die Kopfhaut-Teile bleiben liegen
    n_fixed = int(np.argmin(on)) if (on[0] and not on.all()) else (len(path) if on.all() else 1)
    path = head.keep_out(path, clear_head, clear_trunk, fixed=max(n_fixed, 1))
    out = outward(head, path)
    if face is not None:
        free = smoothstep(0.0, 6.0, np.cumsum(~on))[:, None]
        out = out * (1.0 - free) + np.asarray(face, np.float64) / np.linalg.norm(face) * free
        t = np.gradient(path, axis=0)
        t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-12)
        for _ in range(4):
            out[1:-1] = 0.25 * out[:-2] + 0.5 * out[1:-1] + 0.25 * out[2:]
        out -= t * np.einsum("ij,ij->i", out, t)[:, None]
        out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)
    return path, out


def outward(head, path):
    """Richtung „außen“ je Punkt: vom Schädel-Mittelpunkt weg (oben) bzw. waagerecht von der Körperachse weg (unten),
    quer zur Strähne und entlang des Wegs geglättet."""
    t = np.gradient(path, axis=0)
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-12)
    from_head = path - head.center
    axis = np.stack([np.zeros(len(path)), np.full(len(path), 0.02), path[:, 2]], axis=1)
    from_axis = path - axis
    from_axis[:, 2] = 0.0
    w = smoothstep(head.chin + 0.03, head.chin - 0.06, path[:, 2])[:, None]
    o = (1 - w) * from_head / np.linalg.norm(from_head, axis=1, keepdims=True) + \
        w * from_axis / np.maximum(np.linalg.norm(from_axis, axis=1, keepdims=True), 1e-9)
    for _ in range(4):
        o[1:-1] = 0.25 * o[:-2] + 0.5 * o[1:-1] + 0.25 * o[2:]
    o -= t * np.einsum("ij,ij->i", o, t)[:, None]
    return o / np.maximum(np.linalg.norm(o, axis=1, keepdims=True), 1e-12)


def sweep(st):
    """Geschlossener Körper einer Strähne aus Vierecken. Liefert (Ecken, Flächen, Schatten je Ecke, Anteil entlang)."""
    path, out = st.path, st.out
    n = len(path)
    t = np.gradient(path, axis=0)
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-12)
    side = np.cross(t, out)
    side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-12)
    up = np.cross(side, t)
    s = np.linspace(0.0, 1.0, n)
    grow = 0.45 + 0.55 * smoothstep(0.0, st.root, s)
    fade = 1.0 - smoothstep(1.0 - st.tip, 1.0, s)
    w = st.width * grow * (st.tip_width + (1.0 - st.tip_width) * fade)
    h = st.thick * grow * (0.15 + 0.85 * np.sqrt(fade))
    a = np.linspace(0.0, 2.0 * math.pi, RING, endpoint=False)
    ca, sa = np.cos(a), np.sin(a)
    # Querschnitt: Linse, oben gewölbt, unten flacher (liegt auf der Lage darunter)
    x = np.sign(ca) * np.abs(ca) ** 0.8
    y = np.where(sa > 0, sa, 0.45 * sa)
    if st.lobes == 2:
        y = np.where(sa > 0, y * (1.0 - 0.28 * np.exp(-(x / 0.22) ** 2)), y)
    verts = (path[:, None, :] + side[:, None, :] * (0.5 * w[:, None, None] * x[None, :, None])
             + up[:, None, :] * (0.5 * h[:, None, None] * y[None, :, None]))
    verts = verts.reshape(-1, 3)
    # Schatten: Ränder und Unterseite dunkler (Rillen zwischen den Strähnen), an der Wurzel dunkler
    edge = 1.0 - 0.40 * smoothstep(0.50, 1.0, np.abs(ca)) - 0.20 * (sa < 0)
    shade = (0.72 + 0.28 * smoothstep(0.0, 0.25, s))[:, None] * edge[None, :] * st.shade
    faces = []
    for i in range(n - 1):
        for j in range(RING):
            j2 = (j + 1) % RING
            faces.append([i * RING + j, i * RING + j2, (i + 1) * RING + j2, (i + 1) * RING + j])
    # Kappen: Wurzel und Spitze je ein Mittelpunkt, Vierecke rundum (je zwei Randecken)
    root_c = len(verts)
    tip_c = root_c + 1
    verts = np.concatenate([verts, [path[0] - t[0] * 0.002, path[-1] + t[-1] * 0.002]])
    last = (n - 1) * RING
    for j in range(0, RING, 2):
        faces.append([root_c, (j + 2) % RING, (j + 1) % RING, j])
        faces.append([tip_c, last + j, last + (j + 1) % RING, last + (j + 2) % RING])
    shade = np.concatenate([shade.ravel(), [0.6 * st.shade, 0.9 * st.shade]])
    along = np.concatenate([np.repeat(s, RING), [0.0, 1.0]])
    return verts, np.array(faces, np.int64), shade, along


def braid_strands(head, path, width, thick, period, taper=0.75, amp_lat=None, amp_dep=None):
    """Drei verflochtene Stränge entlang path (m): jeder läuft im Querschnitt eine liegende Acht (sin t, sin 2t / 2),
    um ein Drittel versetzt – so liegt bei jeder Kreuzung einer oben. width/thick = Breite/Dicke eines Strangs."""
    path = resample(path, STEP * 0.5)
    t = np.gradient(path, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    out = outward(head, path)
    lat = np.cross(t, out)
    lat /= np.linalg.norm(lat, axis=1, keepdims=True)
    seg = np.linalg.norm(np.diff(path, axis=0), axis=1)
    arc = np.concatenate([[0.0], np.cumsum(seg)])
    u = arc / arc[-1]
    scale = 1.0 - (1.0 - taper) * u
    al = (amp_lat if amp_lat is not None else 0.42 * width) * scale
    ad = (amp_dep if amp_dep is not None else 0.30 * thick) * scale
    strands = []
    for k in range(3):
        ph = 2.0 * math.pi * arc / period + 2.0 * math.pi * k / 3.0
        p = path + lat * (al * np.sin(ph))[:, None] + out * (ad * np.sin(2.0 * ph))[:, None]
        # Lage der flachen Seite: zur Seite gekippt, wohin der Strang gerade läuft (schräge Glieder wie beim Zopf)
        o = out * np.cos(0.5 * np.cos(ph))[:, None] + lat * np.sin(0.5 * np.cos(ph))[:, None]
        tt = np.gradient(p, axis=0)
        tt /= np.linalg.norm(tt, axis=1, keepdims=True)
        o -= tt * np.einsum("ij,ij->i", o, tt)[:, None]
        o /= np.linalg.norm(o, axis=1, keepdims=True)
        strands.append(Strand(p, width * (0.85 + 0.15 * scale[0]), thick, o, root=0.04, tip=0.04, tip_width=0.7))
    return strands


def torus(center, axis, radius, tube, segs=24, sides=8):
    """Ring (Haargummi) aus Vierecken."""
    a = axis / np.linalg.norm(axis)
    ref = np.array([0.0, 0.0, 1.0]) if abs(a[2]) < 0.9 else np.array([1.0, 0.0, 0.0])
    e1 = np.cross(a, ref)
    e1 /= np.linalg.norm(e1)
    e2 = np.cross(a, e1)
    verts = []
    for i in range(segs):
        u = 2.0 * math.pi * i / segs
        d = e1 * math.cos(u) + e2 * math.sin(u)
        for j in range(sides):
            v = 2.0 * math.pi * j / sides
            verts.append(center + d * (radius + tube * math.cos(v)) + a * tube * math.sin(v))
    faces = []
    for i in range(segs):
        for j in range(sides):
            i2, j2 = (i + 1) % segs, (j + 1) % sides
            faces.append([i * sides + j, i * sides + j2, i2 * sides + j2, i2 * sides + j])
    return np.array(verts), np.array(faces, np.int64)


def bvh_ao(verts, faces, normals, extra=(), rays=14, dist=0.06):
    """Verschattung je Ecke: Anteil der Strahlen in die Halbkugel über der Fläche, die nichts trifft (Frisur und Kopf)."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    all_v = [verts] + [e[0] for e in extra]
    all_f, off = [], 0
    for v, f in [(verts, faces)] + list(extra):
        all_f.append(np.asarray(f) + off)
        off += len(v)
    V = np.concatenate(all_v)
    tree = BVHTree.FromPolygons([tuple(p) for p in V], [tuple(int(i) for i in f) for f in np.concatenate(all_f)])
    rng = np.random.default_rng(3)
    dirs = rng.normal(size=(rays, 3))
    dirs /= np.linalg.norm(dirs, axis=1, keepdims=True)
    ao = np.zeros(len(verts))
    for i, (p, n) in enumerate(zip(verts, normals)):
        d = dirs * np.sign(dirs @ n)[:, None]
        d = 0.6 * d + 0.4 * n
        d /= np.linalg.norm(d, axis=1, keepdims=True)
        o = Vector(p + n * 0.0015)
        free = 0
        for di in d:
            hit = tree.ray_cast(o, Vector(di), dist)
            if hit[0] is None:
                free += 1
        ao[i] = free / rays
    return ao


def vertex_normals(verts, faces):
    nrm = np.zeros_like(verts)
    for tri in (faces[:, [0, 1, 2]], faces[:, [0, 2, 3]]):
        fn = np.cross(verts[tri[:, 1]] - verts[tri[:, 0]], verts[tri[:, 2]] - verts[tri[:, 0]])
        for c in range(3):
            np.add.at(nrm, tri[:, c], fn)
    return nrm / np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-12)


def assemble(strands, solids=()):
    """Alle Strähnen (und feste Teile: (Ecken, Flächen, Farbe oder None, Schatten)) zu einem Netz."""
    V, F, sh, col, off = [], [], [], [], 0
    for st in strands:
        v, f, s, _ = sweep(st)
        V.append(v)
        F.append(f + off)
        sh.append(s)
        col.append(np.ones((len(v), 4)))
        off += len(v)
    for v, f, c, s in solids:
        V.append(v)
        F.append(f + off)
        sh.append(np.full(len(v), s))
        col.append(np.tile(np.ones(4) if c is None else c, (len(v), 1)))
        off += len(v)
    return np.concatenate(V), np.concatenate(F), np.concatenate(sh), np.concatenate(col)


# ---------------------------------------------------------------------------------------------
# Haube unter den Strähnen
# ---------------------------------------------------------------------------------------------

def cap_field(chin, front, half_w, side, back, lift=0.010):
    """Dünne Haube über dem Schädel (lift Kopf-Einheiten über der Kopfhaut): vorn bis zum Haaransatz front (Mitte, so
    breit wie half_w), an den Seiten bis side, hinten bis back hinunter. Liegt unter den Strähnen (Scheitel, Lücken)."""
    k = K
    r = 0.035
    window = S.RoundBox("window", S.head_point(chin, 0.0, -0.30, (front - 0.10) / 2.0),
                        np.array((half_w - r, 0.26 - r, (front + 0.10) / 2.0 - r)) * k, r * k)

    def below(x, y, z):
        zc = chin + k * (side + (back - side) * np.clip(y / k / 0.18, 0.0, 1.0))
        return zc - z
    return S.Group("hair_cap", [
        ("union", S.Ellipsoid("cranium", S.head_point(chin, *CRANIUM_C), (np.array((0.204, 0.184, 0.178)) + lift) * k), 0.0),
        ("union", S.Ellipsoid("occiput", S.head_point(chin, 0, 0.072, 0.168), (np.array((0.152, 0.122, 0.092)) + lift) * k),
         0.06 * k),
        ("intersect", S.Func("cut", below), 0.02 * k),
        ("subtract", window, 0.02 * k),
    ])


# ---------------------------------------------------------------------------------------------
# Violetta: Mittelscheitel, zwei dicke geflochtene Zöpfe (hair_braids)
# ---------------------------------------------------------------------------------------------

BRAID_TIE = (0.47, 0.57, 0.42)    # Haarband (salbeigrün wie die Latzhose)

# Strähnen vom Scheitel zum Zopfansatz hinter dem Ohr (rechte Kopfseite der Figur = +x; links gespiegelt):
# je Zeile u (0 = vorn an der Stirn, 1 = hinten am Wirbel, darüber hinaus der Nacken) die Schlüssel
# Wurzel am Scheitel, drei Punkte auf dem Kopf (x, y, z, lift) – alle in Kopf-Einheiten.
BRAID_ROWS = [
    (0.00, [(0.010, -0.092, 0.390, 0.000), (0.105, -0.112, 0.358, 0.036), (0.182, -0.066, 0.272, 0.034),
            (0.206, 0.000, 0.200, 0.026)]),
    (0.30, [(0.010, -0.040, 0.410, 0.000), (0.112, -0.046, 0.380, 0.038), (0.188, 0.000, 0.292, 0.034),
            (0.205, 0.048, 0.206, 0.024)]),
    (0.65, [(0.010, 0.055, 0.405, 0.000), (0.115, 0.072, 0.372, 0.036), (0.176, 0.106, 0.276, 0.030),
            (0.182, 0.116, 0.190, 0.022)]),
    (1.00, [(0.010, 0.150, 0.350, 0.000), (0.080, 0.190, 0.292, 0.030), (0.130, 0.190, 0.202, 0.026),
            (0.165, 0.150, 0.146, 0.018)]),
    (1.20, [(0.010, 0.195, 0.255, 0.000), (0.060, 0.205, 0.200, 0.020), (0.120, 0.182, 0.150, 0.018),
            (0.160, 0.142, 0.126, 0.014)]),
    (1.40, [(0.010, 0.172, 0.150, 0.000), (0.060, 0.176, 0.132, 0.016), (0.110, 0.156, 0.116, 0.014),
            (0.150, 0.126, 0.110, 0.012)]),
]
BRAID_START = (0.180, 0.088, 0.118)    # Zopfansatz hinter dem Ohr (Kopf-Einheiten)


def rows_at(rows, u):
    """Schlüssel einer Strähne zwischen den Zeilen (linear nach u)."""
    us = [r[0] for r in rows]
    i = int(np.clip(np.searchsorted(us, u) - 1, 0, len(rows) - 2))
    t = (u - us[i]) / (us[i + 1] - us[i])
    a, b = np.array(rows[i][1]), np.array(rows[i + 1][1])
    return a + (b - a) * t


def braids(ctx, cap):
    """Violettas Frisur: Mittelscheitel, die Haare vom Scheitel über die Seiten (vorn als Vorhang über die Ecken der
    Stirn) hinter die Ohren zu zwei dicken Zöpfen aus drei verflochtenen Strängen, Haarband und Büschel; vor jedem Ohr
    eine lose Strähne. cap = Haube (Ecken, Flächen) aus cap_field. Liefert die Angaben für build_chibi.piece_object."""
    b = ctx["body"]
    head = Head(b, ctx["bodies"]["fat"])
    k_body = b.T / 0.452
    strands, solids, ties = [], [], []
    for s in (1, -1):
        mirror = np.array((s, 1.0, 1.0))
        start = head.m(np.array(BRAID_START) * mirror)
        for i, u in enumerate(np.linspace(0.0, 1.4, 11)):
            keys = rows_at(BRAID_ROWS, u)
            # abwechselnd etwas höher: benachbarte Strähnen liegen übereinander wie Dachziegel (Stufe, Schatten)
            kk = [(row[:3] * mirror, row[3] * (1.0 + 0.12 * (i % 2)) + 0.004 * max(0.0, 1.0 - u)) for row in keys]
            kk.append((np.array(BRAID_START) * mirror, None))
            path, out = path_from_keys(head, kk)
            path[-1] = start
            strands.append(Strand(path, 0.082 * K, 0.036 * K, out, root=0.10, tip=0.18, tip_width=0.45,
                                  lobes=2 if u < 1.05 else 1))
        # Vorhang vorn: zwei Strähnen vom Scheitel über die Ecken der Stirn, an der Schläfe vorbei und vor dem Ohr bis
        # zur Wange (rahmen das Gesicht; die flache Seite unten zeigt nach vorn)
        # (drei Strähnen, unterschiedlich lang: die vorderste endet an der Wange, die mittlere am Kinn, die hintere
        # dazwischen)
        for kk, w in (
            ([((0.005 * s, -0.146, 0.342), 0.000), ((0.052 * s, -0.182, 0.302), 0.040), ((0.118 * s, -0.170, 0.266), 0.040),
              ((0.172 * s, -0.130, 0.226), 0.032), ((0.192 * s, -0.124, 0.168), None), ((0.190 * s, -0.114, 0.118), None),
              ((0.176 * s, -0.104, 0.090), None)], 0.060),
            ([((0.006 * s, -0.126, 0.364), 0.000), ((0.075 * s, -0.166, 0.328), 0.046), ((0.150 * s, -0.150, 0.276), 0.044),
              ((0.196 * s, -0.096, 0.214), 0.034), ((0.208 * s, -0.096, 0.146), None), ((0.200 * s, -0.086, 0.078), None),
              ((0.184 * s, -0.076, 0.036), None)], 0.064),
            ([((0.008 * s, -0.100, 0.386), 0.000), ((0.095 * s, -0.134, 0.356), 0.050), ((0.176 * s, -0.112, 0.286), 0.046),
              ((0.212 * s, -0.050, 0.212), 0.034), ((0.218 * s, -0.052, 0.140), None), ((0.210 * s, -0.044, 0.096), None),
              ((0.198 * s, -0.036, 0.066), None)], 0.068)):
            path, out = path_from_keys(head, kk, clear_head=0.014, face=(0.35 * s, -1.0, 0.0))
            strands.append(Strand(path, w * K, 0.034 * K, out, root=0.10, tip=0.30, lobes=2))
        # Zopf: Ansatz hinter dem Ohr, unter dem Ohr nach vorn, über die Schulter auf die Brust
        keys = [start, head.m((0.190 * s, 0.040, -0.020)),
                np.array([s * 0.150 * k_body, -0.05, b.chin - 0.24 * b.T]),
                np.array([s * 0.120 * k_body, -0.12, b.chin - 0.42 * b.T]),
                np.array([s * 0.110 * k_body, -0.14, b.chin - 0.56 * b.T])]
        center = head.keep_out(resample(catmull(keys, STEP * 0.5), STEP * 0.5), 0.040, 0.034, fixed=1)
        seg = np.linalg.norm(np.diff(center, axis=0), axis=1)
        arc = np.concatenate([[0.0], np.cumsum(seg)])
        tie_a = arc[-1] - 0.055
        braid_path = center[arc <= tie_a]
        strands += braid_strands(head, braid_path, 0.052, 0.032, period=0.105, taper=0.78)
        # Haarband und Büschel darunter (die Stränge laufen in das Band hinein)
        tc = braid_path[-1]
        tt = braid_path[-1] - braid_path[-3]
        tt /= np.linalg.norm(tt)
        v, f = torus(tc + tt * 0.002, tt, 0.020, 0.0085)
        from chibi_garments import fixed
        solids.append((v, f, fixed(BRAID_TIE), 0.9))
        ties.append((tc, tt))
        e1 = np.cross(tt, np.array([0.0, 0.0, 1.0]) if abs(tt[2]) < 0.9 else np.array([1.0, 0.0, 0.0]))
        e1 /= np.linalg.norm(e1)
        e2 = np.cross(tt, e1)
        for i in range(4):
            a = 2.0 * math.pi * (i + 0.15) / 4
            d = e1 * math.cos(a) + e2 * math.sin(a)
            curl = np.cross(tt, d)
            pts = [tc - tt * 0.008 + d * 0.005, tc + tt * 0.024 + d * 0.014, tc + tt * 0.052 + d * 0.018 + curl * 0.006,
                   tc + tt * 0.072 + d * 0.016 + curl * 0.014]
            path = resample(catmull(pts, STEP * 0.4), STEP * 0.6)
            o = np.tile(d, (len(path), 1))
            strands.append(Strand(path, 0.040, 0.020, o, root=0.05, tip=0.55))
    v_cap, f_cap = cap
    solids.append((v_cap, f_cap, None, 0.70))
    V, F, shade, color = assemble(strands, solids)
    return finish(ctx, V, F, shade, color, ties)


def finish(ctx, V, F, shade, color, ties=()):
    """Verschattung (Strahlen gegen Frisur und Körper), Gewichte (oben Kopf, unten die Brust – lange Haare liegen auf)
    und die Angaben für build_chibi.piece_object."""
    b = ctx["body"]
    names = ctx["names"]
    n = vertex_normals(V, F)
    body = (ctx["P"]["Basis"], ctx["faces"])
    ao = bvh_ao(V, F, n, extra=[body])
    W = np.zeros((len(V), len(names)))
    chest = smoothstep(b.chin - 0.02, b.chin - 0.13, V[:, 2])
    W[:, names.index("Head")] = 1.0 - chest
    W[:, names.index("UpperChest")] = chest
    return {"P": {"Basis": V}, "faces": F, "W": W, "ao": np.clip(shade * (0.45 + 0.55 * ao), 0.2, 1.0),
            "height": V[:, 2], "color": color}
