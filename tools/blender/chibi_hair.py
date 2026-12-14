"""Frisuren aus Strähnen (seit Schritt 4d von .scratch/outfits).

Wunsch der Entwicklerin: Volumen, dicke stilisierte Strähnen wie bei den Figuren aus Disney Dreamlight Valley, und jede
Strähne hat einen Ursprung (Scheitel, Wirbel, Haaransatz) – nichts sieht aus wie ein runder Körper, der nur angeklebt
ist. Darum ist hier jede Strähne ein eigener geschlossener Körper, der an der Wurzel aus der Kopfhaut wächst, über den
Kopf fließt und spitz endet. Sein Querschnitt (profile, Wunsch der Entwicklerin vom 09.12.2026: rund, nie scharf) ist
ein abgerundetes Viereck, das nach oben schmaler wird – alle Seiten nach außen gewölbt, alle Ecken rund, keine Rillen.
Benachbarte Strähnen liegen übereinander wie Dachziegel; zwischen ihnen bleiben Kerben mit Schatten. Darunter liegt eine
dünne Haube (damit nirgends Kopfhaut durchschaut, z. B. am Scheitel).
Ausnahme seit dem 13.12.2026: Der Bob ist eine einzige geordnete Fläche mit Rillen darin (Sheet, sheet_hair) – überlagerte
Strähnen sahen am Hinterkopf durcheinander aus.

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
RING = 16          # Ecken je Querschnitt einer Strähne (gerade)
PROFILE_ASPECT = 0.60  # Querschnitt: Höhe über der Mitte / halbe Breite (bei üblicher Dicke = 0,44 × Breite)
PROFILE_GAIN = PROFILE_ASPECT / 0.44   # so viel höher als die angegebene Dicke: runde Kanten brauchen Fülle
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
    weg). Breite und Dicke laufen an der Wurzel (root) und zur Spitze (tip) aus; round_tip: eine breite
    Spitze endet rund (Halbkreis) statt gerade abgeschnitten."""

    def __init__(self, path, width, thick, out, root=0.12, tip=0.35, tip_width=0.0, shade=1.0, root_width=0.85,
                 round_tip=False):
        self.path, self.width, self.thick, self.out = path, width, thick, out
        self.root, self.tip, self.tip_width, self.shade = root, tip, tip_width, shade
        self.root_width = root_width   # Breite an der Wurzel (Anteil): schmal, wo viele aus einem Wirbel wachsen
        self.round_tip = round_tip
        self.chain = None   # frei hängend: Name der Kette aus Feder-Knochen, an der sie schwingt (chibi_hair_rig)


def turn_flat(path, out, face, free):
    """Die flache Seite einer Strähne dort, wo free (0…1 je Punkt) groß ist, in Richtung face drehen (z. B. nach vorn bei
    Strähnen neben dem Gesicht – sonst sähe man von vorn nur ihre schmale Kante)."""
    free = np.asarray(free, np.float64)[:, None]
    out = out * (1.0 - free) + np.asarray(face, np.float64) / np.linalg.norm(face) * free
    t = np.gradient(path, axis=0)
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-12)
    for _ in range(4):
        out[1:-1] = 0.25 * out[:-2] + 0.5 * out[1:-1] + 0.25 * out[2:]
    out -= t * np.einsum("ij,ij->i", out, t)[:, None]
    return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)


def below_face(head, path):
    """Anteil je Punkt, der frei neben dem Gesicht hängt (für turn_flat)."""
    return smoothstep(0.0, 6.0, np.cumsum(path[:, 2] < head.chin + 0.06))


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
        # vom Scheitel weg steigt das Haar sofort an (wie echte Haare: sie heben sich am Scheitel und fallen dann
        # zur Seite) – danach weich von Schlüssel zu Schlüssel
        ease = 1.0 - (1.0 - t) ** 2 if i == 0 else smoothstep(0.0, 1.0, t)
        lift_v[sel] = (lifts[i] + (lifts[i + 1] - lifts[i]) * ease) * K
        on[sel] = True
    if on.any():
        path[on], _ = head.on_scalp(path[on], lift_v[on])
    # die freien Teile mit Abstand zu Kopf und Körper, die Kopfhaut-Teile bleiben liegen
    n_fixed = int(np.argmin(on)) if (on[0] and not on.all()) else (len(path) if on.all() else 1)
    path = head.keep_out(path, clear_head, clear_trunk, fixed=max(n_fixed, 1))
    out = outward(head, path)
    if face is not None:
        out = turn_flat(path, out, face, smoothstep(0.0, 6.0, np.cumsum(~on)))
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


def lean_rings(verts, tol=0.0009, span=5):
    """Welche Querschnitte (Ecken je Ring) nötig sind: auf geraden und sanft gebogenen Stücken reicht jeder zweite bis fünfte
    (Abweichung höchstens tol m, nicht zu sehen) – halb so viele Dreiecke bei gleicher Form. Liefert die Nummern."""
    keep, i, n = [0], 0, len(verts)
    while i < n - 1:
        j = min(i + span, n - 1)
        while j > i + 1:
            mid = np.arange(i + 1, j)
            f = ((mid - i) / (j - i))[:, None, None]
            if np.linalg.norm(verts[mid] - (verts[i] * (1.0 - f) + verts[j] * f), axis=2).max() <= tol:
                break
            j -= 1
        keep.append(j)
        i = j
    return keep


def _rounded_shape(core, r, rays=1440):
    """Rand der konvexen Form core (Ecken gegen den Uhrzeigersinn), um r nach außen gewachsen (jede Ecke ein Kreisbogen vom
    Halbmesser r, jede Seite bleibt gewölbt): Punkte im Abstand r vom Kern, je Richtung vom Mittelpunkt aus gesucht."""
    core = np.asarray(core, np.float64)
    nxt = np.roll(core, -1, axis=0)

    def dist(p):
        d = np.full(len(p), np.inf)
        inside = np.ones(len(p), bool)
        for a, b in zip(core, nxt):
            e = b - a
            t = np.clip(((p - a) @ e) / (e @ e), 0.0, 1.0)
            d = np.minimum(d, np.linalg.norm(p - (a + t[:, None] * e), axis=1))
            inside &= e[0] * (p[:, 1] - a[1]) - e[1] * (p[:, 0] - a[0]) >= 0.0
        return np.where(inside, -d, d)

    c = core.mean(axis=0)
    th = np.linspace(0.0, 2.0 * math.pi, rays, endpoint=False)
    dirs = np.stack([np.cos(th), np.sin(th)], axis=1)
    lo, hi = np.zeros(rays), np.full(rays, 4.0)
    for _ in range(40):
        mid = 0.5 * (lo + hi)
        far = dist(c + dirs * mid[:, None]) > r
        hi, lo = np.where(far, mid, hi), np.where(far, lo, mid)
    return c + dirs * lo[:, None], c


def _profile():
    """Querschnitt einer Strähne (Wunsch der Entwicklerin vom 09.12.2026: rund, nie scharf): wie ein Dreieck mit nach außen
    gewölbten Seiten und runden Ecken – unten breit (liegt auf der Lage darunter), oben schmaler. Gebaut im echten
    Seitenverhältnis (halbe Breite 1, Höhe PROFILE_ASPECT), damit die Ecken wirklich rund sind und nicht platt gedrückt.
    RING Punkte gegen den Uhrzeigersinn, der erste ganz rechts; an den Rundungen dichter als auf den flachen Stücken.
    Liefert (x quer -1 … 1, y nach außen, oben 1, Richtung vom Mittelpunkt als cos und sin)."""
    A, top, bottom, r = PROFILE_ASPECT, 0.50, 0.40, 0.28
    w0, w1, y0, y1 = 1.0 - r, top - r, -bottom * A + r, A - r
    # Kern: Trapez, jede Seite mit einem Mittelpunkt leicht nach außen gewölbt
    core = [(w0, y0), (0.5 * (w0 + w1) + 0.05, 0.5 * (y0 + y1)), (w1, y1), (0.0, y1 + 0.06), (-w1, y1),
            (-0.5 * (w0 + w1) - 0.05, 0.5 * (y0 + y1)), (-w0, y0), (0.0, y0 - 0.04)]
    edge, _ = _rounded_shape(core, r)
    # Punkte verteilen: halb nach Weglänge, halb nach Krümmung (Rundungen bekommen mehr Punkte)
    closed = np.vstack([edge, edge[:1]])
    step = np.diff(closed, axis=0)
    length = np.linalg.norm(step, axis=1)
    ang = np.arctan2(step[:, 1], step[:, 0])
    turn = np.abs((np.diff(np.concatenate([ang, ang[:1]])) + math.pi) % (2.0 * math.pi) - math.pi)
    weight = np.concatenate([[0.0], np.cumsum(0.5 * length / length.sum() + 0.5 * turn / turn.sum())])
    # Anfang: der äußerste Punkt rechts (Breite 1)
    start = weight[np.argmax(edge[:, 0])]
    want = (start + np.arange(RING) / RING) % 1.0
    pts = np.stack([np.interp(want, weight, closed[:, k]) for k in range(2)], axis=1)
    pts[:, 0] /= np.abs(pts[:, 0]).max()
    pts[:, 1] /= pts[:, 1].max()
    d = pts / np.linalg.norm(pts, axis=1, keepdims=True)   # Richtung von der Mittellinie der Strähne aus
    return pts[:, 0], pts[:, 1], d[:, 0], d[:, 1]


PROFILE = _profile()


def profile():
    """Querschnitt einer Strähne (siehe _profile, einmal berechnet): (x, y, cos, sin) je Punkt."""
    return PROFILE


def sweep(st, lean=False, tangents=False):
    """Geschlossener Körper einer Strähne aus Vierecken (lean: nur so viele Querschnitte wie nötig, siehe lean_rings).
    Liefert (Ecken, Flächen, Schatten je Ecke, Anteil entlang) – mit tangents dazu die Richtung der Strähne je Ecke
    (für chibi_hair_merge: Rillen nur entlang der Strähnen)."""
    path, out = st.path, st.out
    n = len(path)
    t = np.gradient(path, axis=0)
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-12)
    side = np.cross(t, out)
    side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-12)
    up = np.cross(side, t)
    arc = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    s = arc / max(arc[-1], 1e-9)
    # an der Wurzel schon fast voll breit (sonst bleibt zwischen den Ansätzen ein breiter Spalt, Wunsch der Entwicklerin:
    # flächendeckend Strähnen, kein breiter Ansatz)
    grow = st.root_width + (1.0 - st.root_width) * smoothstep(0.0, st.root, s)
    fade = 1.0 - smoothstep(1.0 - st.tip, 1.0, s)
    narrow = st.tip_width + (1.0 - st.tip_width) * fade
    w = st.width * grow * narrow
    # an der Wurzel schon kräftig: das Haar steigt am Scheitel auf (kein flacher, breiter Ansatz); zur Spitze hin nie
    # flacher als schmaler (sonst wird eine breite Spitze zur scharfen Klinge)
    h = PROFILE_GAIN * st.thick * (0.55 + 0.45 * smoothstep(0.0, st.root, s)) * np.maximum(0.15 + 0.85 * np.sqrt(fade),
                                                                                         0.85 * narrow)
    # Querschnitt: abgerundetes Viereck, oben schmaler (profile); zur Spitze hin runder (Ellipse), damit sie weich ausläuft
    x, y, ca, sa = profile()
    tipr = smoothstep(1.0 - st.tip, 1.0, s)[:, None]
    x = x[None, :] * (1.0 - tipr) + ca[None, :] * tipr
    y = y[None, :] * (1.0 - tipr) + np.where(sa > 0, sa, -y.min() * sa)[None, :] * tipr
    # wie bei echten Haaren: am Scheitel eine glatte Fläche, nach unten teilen sich die Strähnen immer deutlicher
    split = smoothstep(st.root * 0.5, st.root * 0.5 + 0.35, s)[:, None]
    verts = (path[:, None, :] + side[:, None, :] * (0.5 * w[:, None, None] * x[:, :, None])
             + up[:, None, :] * (0.5 * h[:, None, None] * y[:, :, None]))
    # Schatten: Ränder und Unterseite dunkler (Rillen zwischen den Strähnen) – am Scheitel kaum, nach unten mehr
    edge = 1.0 - (0.26 * smoothstep(0.50, 1.0, np.abs(ca)) + 0.14 * (sa < 0))[None, :] * (0.3 + 0.7 * split)
    shade = edge * st.shade
    tan = t
    if lean:
        keep = lean_rings(verts)
        verts, shade, s, tan = verts[keep], shade[keep], s[keep], tan[keep]
    end = path[-1] + t[-1] * 0.002
    if st.round_tip:
        # Halbkreis am Ende: noch drei Querschnitte, jeder schmaler
        r = 0.5 * w[-1]
        flat = verts[-1] - path[-1]
        for a_t in np.radians((35.0, 62.0, 82.0)):
            ring = path[-1] + flat * math.cos(a_t) + t[-1] * (r * math.sin(a_t))
            verts = np.concatenate([verts, ring[None]])
            shade = np.concatenate([shade, shade[-1:]])
            s = np.concatenate([s, [1.0]])
            tan = np.concatenate([tan, tan[-1:]])
        end = path[-1] + t[-1] * (1.03 * r)
    n = len(verts)
    verts = verts.reshape(-1, 3)
    faces = []
    for i in range(n - 1):
        for j in range(RING):
            j2 = (j + 1) % RING
            faces.append([i * RING + j, i * RING + j2, (i + 1) * RING + j2, (i + 1) * RING + j])
    # Kappen: Wurzel und Spitze je ein Mittelpunkt, Vierecke rundum (je zwei Randecken)
    root_c = len(verts)
    tip_c = root_c + 1
    verts = np.concatenate([verts, [path[0] - t[0] * 0.002, end]])
    last = (n - 1) * RING
    for j in range(0, RING, 2):
        faces.append([root_c, (j + 2) % RING, (j + 1) % RING, j])
        faces.append([tip_c, last + j, last + (j + 1) % RING, last + (j + 2) % RING])
    shade = np.concatenate([shade.ravel(), [0.6 * st.shade, 0.9 * st.shade]])
    along = np.concatenate([np.repeat(s, RING), [0.0, 1.0]])
    if tangents:
        tan = np.concatenate([np.repeat(tan, RING, axis=0), [t[0], t[-1]]])
        return verts, np.array(faces, np.int64), shade, along, tan
    return verts, np.array(faces, np.int64), shade, along


def sweep_loop(path, width, thick, out, shade=1.0):
    """Wie sweep, aber ringförmig geschlossen (ohne Anfang und Ende, z. B. im Dutt): der letzte Querschnitt schließt an den
    ersten an, Querschnitt wie sweep (profile). Liefert (Ecken, Flächen, Schatten je Ecke)."""
    n = len(path)
    t = np.roll(path, -1, axis=0) - np.roll(path, 1, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    side = np.cross(t, out)
    side /= np.linalg.norm(side, axis=1, keepdims=True)
    up = np.cross(side, t)
    x, y, ca, sa = profile()
    w = np.broadcast_to(np.asarray(width, np.float64), (n,))[:, None, None]
    verts = (path[:, None, :] + side[:, None, :] * (0.5 * w * x[None, :, None])
             + up[:, None, :] * (0.5 * PROFILE_GAIN * thick * y[None, :, None]))
    edge = 1.0 - 0.26 * smoothstep(0.50, 1.0, np.abs(ca)) - 0.14 * (sa < 0)
    faces = [[i * RING + j, i * RING + (j + 1) % RING, ((i + 1) % n) * RING + (j + 1) % RING, ((i + 1) % n) * RING + j]
             for i in range(n) for j in range(RING)]
    return verts.reshape(-1, 3), np.array(faces, np.int64), np.tile(edge * shade, n)


def braid_strands(head, path, width, thick, period, taper=0.55, face=None):
    """Drei verflochtene Stränge entlang path (m): jeder läuft im Querschnitt eine liegende Acht (sin t, sin 2t / 2),
    um ein Drittel versetzt – so liegt bei jeder Kreuzung einer oben. width/thick = Breite/Dicke eines Strangs oben am
    Kopf; zum Gummi hin werden die Stränge schmaler und dünner (taper = Anteil am Ende, wie echte Haare, die nach unten
    dünner werden), die Kreuzungen rücken enger zusammen, und am Gummi laufen die drei zusammen. face: wohin die breite,
    geflochtene Seite unterhalb des Ansatzes zeigt (nach vorn, wenn der Zopf auf der Brust liegt)."""
    path = resample(path, STEP * 0.5)
    t = np.gradient(path, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    seg = np.linalg.norm(np.diff(path, axis=0), axis=1)
    arc = np.concatenate([[0.0], np.cumsum(seg)])
    u = arc / arc[-1]
    out = outward(head, path)
    if face is not None:
        turn = smoothstep(0.04, 0.30, u)[:, None]
        out = out * (1.0 - turn) + np.asarray(face, np.float64) / np.linalg.norm(face) * turn
        out -= t * np.einsum("ij,ij->i", out, t)[:, None]
        out /= np.linalg.norm(out, axis=1, keepdims=True)
    lat = np.cross(t, out)
    lat /= np.linalg.norm(lat, axis=1, keepdims=True)
    scale = 1.0 - (1.0 - taper) * u
    # Phase: je Kreuzung gleich viel Zopf, gemessen an seiner Breite (unten enger)
    phase = 2.0 * math.pi * np.concatenate([[0.0], np.cumsum(seg / (period * 0.5 * (scale[1:] + scale[:-1])))])
    gather = 1.0 - 0.75 * smoothstep(0.78, 1.0, u)     # am Gummi zusammengefasst
    # die drei Stränge liegen nebeneinander (nicht übereinander): klare, dicke Glieder
    al = 0.55 * width * scale * gather
    ad = 0.35 * thick * scale * gather
    strands = []
    for k in range(3):
        ph = phase + 2.0 * math.pi * k / 3.0
        p = path + lat * (al * np.sin(ph))[:, None] + out * (ad * np.sin(2.0 * ph))[:, None]
        # Lage der flachen Seite: zur Seite gekippt, wohin der Strang gerade läuft (schräge Glieder wie beim Zopf)
        o = out * np.cos(0.5 * np.cos(ph))[:, None] + lat * np.sin(0.5 * np.cos(ph))[:, None]
        tt = np.gradient(p, axis=0)
        tt /= np.linalg.norm(tt, axis=1, keepdims=True)
        o -= tt * np.einsum("ij,ij->i", o, tt)[:, None]
        o /= np.linalg.norm(o, axis=1, keepdims=True)
        strands.append(Strand(p, width * scale, thick * scale, o, root=0.04, tip=0.05, tip_width=0.65))
    return strands


def join_strands(a, b, blend=0.3):
    """Strähne a (vom Scheitel) läuft ohne Absatz als Strähne b weiter (Zopfstrang): Weg, Lage, Breite und Dicke gehen
    über das letzte Stück von a (blend, Anteil von a) in die von b über. Eine Strähne vom Ursprung bis zum Gummi."""
    path = np.concatenate([a.path, b.path[1:]])
    arc = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    na = len(a.path)
    len_a, total = arc[na - 1], arc[-1]
    wb = np.broadcast_to(np.asarray(b.width, np.float64), (len(b.path),))
    hb = np.broadcast_to(np.asarray(b.thick, np.float64), (len(b.path),))
    mix = smoothstep(len_a * (1.0 - blend), len_a, arc[:na])
    width = np.concatenate([a.width * (1.0 - mix) + wb[0] * mix, wb[1:]])
    thick = np.concatenate([a.thick * (1.0 - mix) + hb[0] * mix, hb[1:]])
    out = np.concatenate([a.out, b.out[1:]])
    t = np.gradient(path, axis=0)
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-12)
    for _ in range(6):
        out[1:-1] = 0.25 * out[:-2] + 0.5 * out[1:-1] + 0.25 * out[2:]
    out -= t * np.einsum("ij,ij->i", out, t)[:, None]
    out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)
    joined = Strand(path, width, thick, out, root=a.root * len_a / total, tip=b.tip * (total - len_a) / total,
                    tip_width=b.tip_width, shade=a.shade)
    joined.chain = b.chain
    return joined


def ellipsoid(center, axes, radii, rings=10, segs=16):
    """Geschlossenes Ellipsoid aus Vierecken (Kern eines Dutts): axes = drei Richtungen, radii = Halbmesser; an den
    Polen Vierecke aus Mittelpunkt und drei Randecken (wie die Kappen der Strähnen)."""
    a, b, c = (np.asarray(x, np.float64) for x in axes)
    verts = []
    for i in range(1, rings):
        th = math.pi * i / rings
        for j in range(segs):
            ph = 2.0 * math.pi * j / segs
            verts.append(center + a * radii[0] * math.sin(th) * math.cos(ph) + b * radii[1] * math.sin(th) * math.sin(ph)
                         + c * radii[2] * math.cos(th))
    faces = []
    for i in range(rings - 2):
        for j in range(segs):
            j2 = (j + 1) % segs
            faces.append([i * segs + j, (i + 1) * segs + j, (i + 1) * segs + j2, i * segs + j2])
    top, bot = len(verts), len(verts) + 1
    verts += [center + c * radii[2], center - c * radii[2]]
    last = (rings - 2) * segs
    for j in range(0, segs, 2):
        faces.append([top, j, (j + 1) % segs, (j + 2) % segs])
        faces.append([bot, last + (j + 2) % segs, last + (j + 1) % segs, last + j])
    return np.array(verts), np.array(faces, np.int64)[:, ::-1].copy()     # Umlaufsinn wie sweep und torus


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
    polys, off = [], 0
    for v, f in [(verts, faces)] + list(extra):
        # Dreiecke (verschmolzene Frisur) und Vierecke (Körper) gemischt
        polys += [tuple(int(i) + off for i in q) for q in np.asarray(f)]
        off += len(v)
    V = np.concatenate(all_v)
    tree = BVHTree.FromPolygons([tuple(p) for p in V], polys)
    rng = np.random.default_rng(3)
    dirs = rng.normal(size=(rays, 3))
    dirs /= np.linalg.norm(dirs, axis=1, keepdims=True)
    ao = np.zeros(len(verts))
    for i, (p, n) in enumerate(zip(verts, normals)):
        d = dirs * np.sign(dirs @ n)[:, None]
        d = 0.6 * d + 0.4 * n
        d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9)   # (an Spitzen kann n null sein)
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
    tris = (faces[:, [0, 1, 2]], faces[:, [0, 2, 3]]) if faces.shape[1] == 4 else (faces,)
    for tri in tris:
        fn = np.cross(verts[tri[:, 1]] - verts[tri[:, 0]], verts[tri[:, 2]] - verts[tri[:, 0]])
        for c in range(3):
            np.add.at(nrm, tri[:, c], fn)
    return nrm / np.maximum(np.linalg.norm(nrm, axis=1, keepdims=True), 1e-12)


def assemble(strands, solids=(), lean=False):
    """Alle Strähnen (und feste Teile: (Ecken, Flächen, Farbe oder None, Schatten)) zu einem Netz; lean wie bei sweep.
    Liefert (Ecken, Flächen, Schatten je Ecke, Eckenfarbe, info) – info["base"] = Grundton je Ecke (shade der Strähne bzw.
    des Teils, ohne dunkle Ränder), info["part"] = Nummer der Strähne bzw. des Teils je Ecke, info["flow"] = Richtung der
    Strähne je Ecke (0 bei festen Teilen): alles gilt nach dem Verschmelzen (chibi_hair_merge) weiter; info["strands"] und
    info["solids"] (Anzahl) für die Feder-Knochen (chibi_hair_rig). Dazu setzt eine Frisur mit Haargummi info["cinch"] = [(Mitte,
    Achse, Halbmesser des Haars dort, halbe Breite)]: chibi_hair_merge zieht das Haar dort zusammen."""
    from chibi_garments import outward
    V, F, sh, col, base, part, flow, off = [], [], [], [], [], [], [], 0
    for k, st in enumerate(strands):
        v, f, s, _, tan = sweep(st, lean, tangents=True)
        flow.append(tan)
        V.append(v)
        F.append(f + off)
        sh.append(s)
        col.append(np.ones((len(v), 4)))
        base.append(np.full(len(v), st.shade))
        part.append(np.full(len(v), k))
        off += len(v)
    for k, (v, f, c, s) in enumerate(solids):
        V.append(v)
        F.append(outward(v, f) + off)
        sh.append(np.full(len(v), s))
        col.append(np.tile(np.ones(4) if c is None else c, (len(v), 1)))
        base.append(np.full(len(v), s))
        part.append(np.full(len(v), len(strands) + k))
        flow.append(np.zeros((len(v), 3)))
        off += len(v)
    info = {"base": np.concatenate(base), "part": np.concatenate(part), "flow": np.concatenate(flow),
            "strands": list(strands), "solids": len(solids)}
    return np.concatenate(V), np.concatenate(F), np.concatenate(sh), np.concatenate(col), info


# ---------------------------------------------------------------------------------------------
# Schleifen: liegen auf dem Haar (Testrunde „Story“, Punkt 12 – vorher steckten sie halb darin)
# ---------------------------------------------------------------------------------------------

class HairSurface:
    """Äußere Oberfläche fertiger Strähnen und Teile: Strahlen von außen sagen, wie hoch das Haar an einer Stelle liegt."""

    def __init__(self, strands, solids=()):
        from mathutils.bvhtree import BVHTree
        V, F, _, _, _ = assemble(strands, solids, lean=True)
        self.tree = BVHTree.FromPolygons([tuple(p) for p in V], [tuple(int(i) for i in f) for f in F])

    def height(self, p, n, reach=0.12):
        """So weit (m) liegt das Haar über dem Punkt p in Richtung n (negativ: darunter); ohne Treffer -reach."""
        from mathutils import Vector
        hit = self.tree.ray_cast(Vector(p + n * reach), Vector(-n), 2.0 * reach)
        return reach - hit[3] if hit[0] is not None else -reach


BOW_GAP = 0.0015             # so viel Luft (m) bleibt zwischen Schleife und Haar


def bow(center, n, up, size, color, hair, rest=0.0):
    """Schleife aus Stoffband: Knoten, zwei echte Schlaufen (das Band läuft nach außen, kehrt um und kommt darunter zurück),
    zwei Bandenden. size = halbe Breite in m; n zeigt vom Haar weg, up nach oben. Der Knoten sitzt über center auf der
    Haaroberfläche hair (HairSurface, mindestens rest m darüber), Schlaufen und Enden liegen auf dem Haar daneben auf und
    stecken nirgends darin. Liefert feste Teile."""
    from chibi_garments import fixed
    n = n / np.linalg.norm(n)
    up = up - n * up.dot(n)
    up /= np.linalg.norm(up)
    side = np.cross(up, n)
    sc = size / 0.064
    paint = fixed(color)
    parts = []

    def top(x, y):
        return hair.height(center + side * x + up * y, n)

    # Knoten: auf die höchste Stelle unter ihm
    base = max(rest, max(top(dx * 0.011 * sc, dy * 0.013 * sc) for dx in (-1, 0, 1) for dy in (-1, 0, 1))) + BOW_GAP

    def ribbon(pts, width, thick, floor, outward, **kw):
        # Band durch die Punkte (zur Seite, nach oben, vom Haar weg; für size 0,064). floor: Höhe des unteren Bands über dem
        # Knotenfuß – wo das Haar höher steht, hebt es das Band an, weich verteilt
        pts = np.array(pts, np.float64) * sc
        path = resample(catmull(pts, STEP * 0.15), STEP * 0.35)
        half = 0.5 * float(np.max(width)) * sc
        need = np.array([max(top(x, y + d * half) for d in (-1.0, -0.5, 0.0, 0.5, 1.0)) for x, y, _ in path])
        lift = np.maximum(need + BOW_GAP + 0.5 * thick * sc - (base + floor * sc), 0.0)
        for _ in range(3):
            lift = np.maximum(lift, np.convolve(np.pad(lift, 2, mode="edge"), np.full(5, 0.2), mode="valid"))
        for _ in range(4):
            lift = np.convolve(np.pad(lift, 1, mode="edge"), (0.25, 0.5, 0.25), mode="valid")
        world = center + side * path[:, :1] + up * path[:, 1:2] + n * (base + path[:, 2:3] + np.minimum(lift, 0.045)[:, None])
        t = np.gradient(world, axis=0)
        t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-12)
        u = np.linspace(0.0, 1.0, len(path))
        w = np.interp(u, np.linspace(0.0, 1.0, len(width)), width) * sc
        vv, ff, _, _ = sweep(Strand(world, w, thick * sc, outward(t), **kw), lean=True)
        parts.append((vv, ff, paint, 0.9))

    for sd in (1.0, -1.0):
        # Schlaufe: am Knoten gerafft, außen breit; die Außenseite des Bands zeigt immer aus der Schlaufe heraus
        loop = [(0.003, 0.000, 0.010), (0.020, 0.005, 0.019), (0.042, 0.011, 0.023), (0.059, 0.014, 0.019),
                (0.066, 0.013, 0.011), (0.058, 0.010, 0.004), (0.040, 0.006, 0.003), (0.020, 0.002, 0.004), (0.003, 0.000, 0.006)]
        ribbon([(sd * x, y, z) for x, y, z in loop], (0.017, 0.028, 0.041, 0.047, 0.041, 0.047, 0.041, 0.028, 0.017), 0.0050, 0.003,
               lambda t, sd=sd: sd * np.cross(t, up), root=0.02, root_width=1.0, tip=0.02, tip_width=0.9)
        # Bandende: unter dem Knoten hervor, leicht schräg nach unten
        tail = [(0.003, -0.004, 0.006), (0.011, -0.024, 0.007), (0.019, -0.048, 0.004), (0.028, -0.074, 0.003)]
        ribbon([(sd * x, y, z) for x, y, z in tail], (0.013, 0.021, 0.024, 0.025), 0.0045, 0.003,
               lambda t: np.tile(n, (len(t), 1)), root=0.05, root_width=0.8, tip=0.03, tip_width=0.9)
    vv, ff = ellipsoid(center + n * (base + 0.011 * sc), (side, up, n), (0.0135 * sc, 0.0155 * sc, 0.0125 * sc), rings=10, segs=16)
    parts.append((vv, ff, paint, 0.95))
    return parts


# ---------------------------------------------------------------------------------------------
# Haube unter den Strähnen
# ---------------------------------------------------------------------------------------------

def cap_field(chin, front, half_w, side, back, lift=0.010, corner=0.035):
    """Dünne Haube über dem Schädel (lift Kopf-Einheiten über der Kopfhaut): vorn bis zum Haaransatz front (Mitte, so
    breit wie half_w, Ecken mit Halbmesser corner gerundet), an den Seiten bis side, hinten bis back hinunter. Liegt unter
    den Strähnen (Scheitel, Lücken)."""
    k = K
    r = corner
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
# Haar unter Hut und Mütze (Testrunde „Story“, Punkt 16)
# ---------------------------------------------------------------------------------------------

HAT_LINE = 0.272       # so hoch (Kopf-Einheiten über dem Kinn, in der Kopfmitte) sitzt der Rand der Hüte
HAT_HAIR = 0.027       # so hoch (m) liegt das Haar unter einem Hut noch über der Kopfhaut (offen sind es 4 bis 6 cm)
HAT_FLARE = 0.10       # unter dem Rand fällt das Haar gerade herunter und wird auf jeden Zentimeter so viele Zentimeter weiter
HAT_FADE = (-0.30, -0.15)   # so weit (m) unter dem Rand hängt es wieder ganz frei (bis/ab)


def _hat_core(d):
    """Halbmesser (m) des Schädels ab seiner Mitte in Richtung d; unter der breitesten Stelle senkrecht weiter nach unten (dort
    hängt das Haar, der Kopf darunter wird schmaler)."""
    up = np.where(d[..., 2] > 0.0, d[..., 2] / 0.178, 0.0)
    return K / np.sqrt(np.maximum((d[..., 0] / 0.204) ** 2 + (d[..., 1] / 0.184) ** 2 + up ** 2, 1e-9))


def _hair_height(az, el, x):
    """Wie hoch liegt die Frisur in jeder Richtung über dem Kopf (m)? Die äußersten Punkte je Feld von 5 × 5 Grad, Lücken von den
    Nachbarn gefüllt, weich geglättet – ohne die einzelnen Strähnen. Liefert eine Funktion (Winkel, Höhe in Grad) → m."""
    n_a, n_e = 72, 36
    top = np.zeros((n_a, n_e))
    np.maximum.at(top, (((az / 5.0).astype(int)) % n_a, np.clip(((el + 90.0) / 5.0).astype(int), 0, n_e - 1)), x)

    def around(g):
        low, high = np.roll(g, 1, axis=0), np.roll(g, -1, axis=0)
        e = np.pad(g, ((0, 0), (1, 1)), mode="edge")
        return low + high + e[:, :-2] + e[:, 2:]
    known = (top > 0.0).astype(np.float64)
    while known.min() < 0.5:
        count = around(known)
        fill = (known < 0.5) & (count > 0.5)
        top = np.where(fill, around(top * known) / np.maximum(count, 1.0), top)
        known = np.where(fill, 1.0, known)
    for _ in range(5):
        top = 0.5 * top + 0.125 * around(top)

    def read(az, el):
        a, e = az / 5.0 - 0.5, np.clip((el + 90.0) / 5.0 - 0.5, 0.0, n_e - 1.001)
        i, j = np.floor(a).astype(int), e.astype(int)
        fa, fe = a - i, e - j
        return (top[i % n_a, j] * (1 - fa) + top[(i + 1) % n_a, j] * fa) * (1 - fe) + \
            (top[i % n_a, j + 1] * (1 - fa) + top[(i + 1) % n_a, j + 1] * fa) * fe
    return read


def under_hat(body, V):
    """Formregler „hat“ einer Frisur: Unter dem Hut liegt das Haar flacher am Kopf (HAT_HAIR), und darunter fällt es vom Rand aus
    gerade herunter und wird nur ganz allmählich weiter – wie in echt. (Vorher bauschte es sich gleich unter dem Rand wieder auf
    volle Höhe: die Mütze sah aus, als schnürte sie die Haare ab, „wie Playmobil“.) Das Haar wird dabei in seiner ganzen Dicke
    gleichmäßig zusammengedrückt, darum bleiben die Strähnen erhalten. Godot stellt den Regler, sobald die Figur etwas auf dem Kopf
    trägt (ChibiCharacter); die Hüte richten sich beim Bauen nach diesem Haar."""
    from chibi_garments import HAT_TILT
    out = np.asarray(V, np.float64).copy()
    c = S.head_point(body.chin, *CRANIUM_C)
    tilt = math.radians(-HAT_TILT)
    up = np.array((0.0, -math.sin(tilt), math.cos(tilt)))
    o = S.head_point(body.chin, 0.0, 0.022, HAT_LINE)
    r = np.maximum(np.linalg.norm(out - c, axis=1), 1e-6)
    d = (out - c) / r[:, None]
    az, el = np.degrees(np.arctan2(d[:, 0], -d[:, 1])) % 360.0, np.degrees(np.arcsin(np.clip(d[:, 2], -1.0, 1.0)))
    x = r - _hat_core(d)
    # der Rand: wo die Haarfläche unter dem Hut seine Ebene trifft (je Winkel: Höhe in Grad, Abstand von der Achse, Höhe)
    rim = []
    els = np.radians(np.linspace(-30.0, 60.0, 361))
    for a in np.radians(np.arange(0.0, 365.0, 5.0)):
        ray = np.stack([math.sin(a) * np.cos(els), -math.cos(a) * np.cos(els), np.sin(els)], axis=1)
        p = c + ray * (_hat_core(ray) + HAT_HAIR)[:, None]
        i = int(np.argmax((p - o) @ up > 0.0))
        rim.append((math.degrees(els[i]), math.hypot(p[i, 0] - c[0], p[i, 1] - c[1]), p[i, 2] - c[2]))
    rim_el, rim_r, rim_z = (np.interp(az, np.arange(0.0, 365.0, 5.0), col) for col in np.array(rim).T)
    # so viel Platz hat das Haar: unter dem Hut HAT_HAIR, darunter bis zu der Linie, die vom Rand gerade herunterläuft
    slope = np.cos(np.radians(el)) + HAT_FLARE * np.sin(np.radians(el))
    falls = (rim_r + HAT_FLARE * rim_z) / np.maximum(slope, 0.05) - _hat_core(d)
    space = np.maximum(np.where(el > rim_el, HAT_HAIR, falls), 0.008)
    outside = (x > 0.0) & (el > -75.0)
    height = np.maximum(_hair_height(az[outside], el[outside], x[outside])(az, el), 1e-4)
    squeeze = (1.0 + (height / space) ** 6) ** (-1.0 / 6.0)
    free = 1.0 - smoothstep(HAT_FADE[0], HAT_FADE[1], (out - o) @ up)
    keep = np.where(outside, squeeze + (1.0 - squeeze) * free, 1.0)
    return c + d * (r - x * (1.0 - keep))[:, None]


# ---------------------------------------------------------------------------------------------
# Violetta: Mittelscheitel, zwei dicke geflochtene Zöpfe (hair_braids)
# ---------------------------------------------------------------------------------------------

BRAID_TIE = (0.47, 0.57, 0.42)    # Haarband (salbeigrün wie die Latzhose)

# Strähnen vom Scheitel zum Zopfansatz hinter dem Ohr (rechte Kopfseite der Figur = +x; links gespiegelt):
# je Zeile u (0 = vorn an der Stirn, 1 = hinten am Wirbel, darüber hinaus der Nacken) die Schlüssel
# Wurzel am Scheitel, drei Punkte auf dem Kopf (x, y, z, lift) – alle in Kopf-Einheiten. Die Wurzel liegt direkt an der
# Scheitellinie, ihre Unterseite auf der Kopfhaut: das Haar steigt dort auf (schmaler Scheitel wie bei echten Haaren).
BRAID_ROWS = [
    (0.00, [(0.003, -0.092, 0.390, 0.011), (0.105, -0.112, 0.358, 0.036), (0.182, -0.066, 0.272, 0.034),
            (0.206, 0.000, 0.200, 0.026)]),
    (0.30, [(0.003, -0.040, 0.410, 0.011), (0.112, -0.046, 0.380, 0.038), (0.188, 0.000, 0.292, 0.034),
            (0.205, 0.048, 0.206, 0.024)]),
    (0.65, [(0.003, 0.055, 0.405, 0.011), (0.115, 0.072, 0.372, 0.036), (0.176, 0.106, 0.276, 0.030),
            (0.182, 0.116, 0.190, 0.022)]),
    (1.00, [(0.003, 0.150, 0.350, 0.011), (0.080, 0.190, 0.292, 0.030), (0.130, 0.190, 0.202, 0.026),
            (0.165, 0.150, 0.146, 0.018)]),
    (1.20, [(0.003, 0.195, 0.255, 0.011), (0.060, 0.205, 0.200, 0.020), (0.120, 0.182, 0.150, 0.018),
            (0.160, 0.142, 0.126, 0.014)]),
    (1.40, [(0.003, 0.172, 0.150, 0.011), (0.060, 0.176, 0.132, 0.016), (0.110, 0.156, 0.116, 0.014),
            (0.150, 0.126, 0.110, 0.012)]),
]
BRAID_START = (0.180, 0.088, 0.118)    # Zopfansatz hinter dem Ohr (Kopf-Einheiten)
BRAID_WIDTH = 0.058     # Breite eines Zopfstrangs oben am Kopf (m) – der ganze Zopf ist dort etwa 12 cm breit
BRAID_THICK = 0.040     # Dicke eines Zopfstrangs oben (m)
BRAID_TAPER = 0.55      # so viel ist am Gummi davon übrig (Haare werden nach unten dünner)
BRAID_PERIOD = 0.150    # Länge einer ganzen Runde eines Strangs oben (m), unten entsprechend kürzer
BRAID_VARY = (1.0, 0.86, 1.14, 0.93, 1.2, 0.9, 1.06, 0.84, 1.16, 0.96, 0.9, 1.1, 0.95, 1.08, 0.88, 1.02)  # Breiten
BRAID_ROOT = -0.010     # Feder-Knochen (chibi_hair_rig): der Zopf schwingt ab dieser Höhe über dem Kinn (m, unter dem Ohr)


def scalp_dir(theta, phi):
    """Richtung vom Schädel-Mittelpunkt: theta Grad um die Hochachse (0 = vorn, 90 = +x = linke Seite der Figur, 180 =
    hinten), phi Grad Höhe über der Waagerechten."""
    t, p = math.radians(theta), math.radians(phi)
    return np.array((math.sin(t) * math.cos(p), -math.cos(t) * math.cos(p), math.sin(p)))


def slerp(a, b, f):
    """Zwischen zwei Richtungen auf dem Großkreis."""
    w = math.acos(float(np.clip(np.dot(a, b), -1.0, 1.0)))
    if w < 1e-6:
        return a
    return (math.sin((1.0 - f) * w) * a + math.sin(f * w) * b) / math.sin(w)


def toward(d):
    """Schlüssel-Punkt (Kopf-Einheiten) in Richtung d – außerhalb des Kopfs; path_from_keys legt ihn auf die Kopfhaut."""
    return CRANIUM_C + np.asarray(d) * 0.25


def head_radius(d, lift=0.0):
    """Punkt auf dem Schädel-Ellipsoid in Richtung d plus lift (Kopf-Einheiten) – Startpunkt für frei hängende Teile."""
    r = 1.0 / math.sqrt((d[0] / 0.204) ** 2 + (d[1] / 0.184) ** 2 + (d[2] / 0.178) ** 2)
    return CRANIUM_C + np.asarray(d) * (r + lift)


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
    strands, solids, ties, cinches, chains = [], [], [], [], {}
    for s in (1, -1):
        mirror = np.array((s, 1.0, 1.0))
        side = "L" if s > 0 else "R"
        start = head.m(np.array(BRAID_START) * mirror)
        # Zopf: Ansatz hinter dem Ohr, unter dem Ohr nach vorn, über die Schulter auf die Brust; Abstand zu Kopf und
        # Körper = halbe Dicke des Zopfs (oben dick, unten dünner – er liegt auf, schwebt nicht)
        keys = [start, head.m((0.190 * s, 0.040, -0.020)),
                np.array([s * 0.150 * k_body, -0.05, b.chin - 0.24 * b.T]),
                np.array([s * 0.120 * k_body, -0.12, b.chin - 0.42 * b.T]),
                np.array([s * 0.110 * k_body, -0.14, b.chin - 0.56 * b.T])]
        center = resample(catmull(keys, STEP * 0.5), STEP * 0.5)
        seg = np.linalg.norm(np.diff(center, axis=0), axis=1)
        arc = np.concatenate([[0.0], np.cumsum(seg)])
        half = 0.8 * BRAID_THICK * (1.0 - (1.0 - BRAID_TAPER) * arc / arc[-1])
        # auch der Ansatz selbst hält Abstand (sonst knickt der dicke Zopf gleich am Anfang nach außen – Kringel)
        center = head.keep_out(center, half + 0.006, half + 0.004, fixed=0)
        seg = np.linalg.norm(np.diff(center, axis=0), axis=1)
        arc = np.concatenate([[0.0], np.cumsum(seg)])
        tie_a = arc[-1] - 0.055
        braid_path = center[arc <= tie_a]
        braid = braid_strands(head, braid_path, BRAID_WIDTH, BRAID_THICK, BRAID_PERIOD, taper=BRAID_TAPER,
                              face=(0.3 * s, -1.0, 0.0))
        for st in braid:
            st.chain = side
        # Anfänge der drei Stränge von vorn nach hinten: die Strähnen vom Kopf laufen in drei Bündeln hinein (vorn die
        # von der Stirn, in der Mitte die vom Scheitel, hinten die aus dem Nacken) – wie beim Flechten. Die mittlere
        # Strähne jedes Bündels läuft ohne Absatz als Zopfstrang weiter, die anderen laufen spitz in ihn hinein.
        firsts = sorted(braid, key=lambda st: st.path[0][1])
        rows_u = np.linspace(0.0, 1.4, 16)
        bundle = np.minimum((rows_u / 1.4 * 3.0).astype(int), 2)
        leads = {kb: np.flatnonzero(bundle == kb)[len(np.flatnonzero(bundle == kb)) // 2] for kb in range(3)}
        for i, u in enumerate(rows_u):
            keys = rows_at(BRAID_ROWS, u)
            # abwechselnd etwas höher: benachbarte Strähnen liegen übereinander wie Dachziegel (Stufe, Schatten) – erst
            # ein Stück weg vom Scheitel, an der Linie selbst liegen alle gleich (sauberer Strich)
            kk = [(row[:3] * mirror, row[3] * (1.0 + 0.12 * (i % 2) * min(j, 2) / 2)
                   + (0.004 * max(0.0, 1.0 - u) if j else 0.0)) for j, row in enumerate(keys)]
            target = firsts[bundle[i]]
            into = target.path
            lead = i == leads[bundle[i]]
            # Ende: am Anfang des Strangs (die mittlere läuft dort weiter – sie kommt schon in seiner Richtung an, kein
            # Knick) bzw. ein Stück in ihn hinein (läuft spitz aus)
            for q in (into[0], into[6]):
                kk.append(((q - np.array((0.0, 0.0, b.chin))) / K, None))
            path, out = path_from_keys(head, kk)
            path[-1] = into[6]
            if lead:
                cut = len(path) - 1 - int(np.argmin(np.linalg.norm(path[::-1] - into[0], axis=1)))
                path, out = path[:cut + 1].copy(), out[:cut + 1].copy()
                path[-1] = into[0]
            vary = BRAID_VARY[i % len(BRAID_VARY)]
            st = Strand(path, 0.082 * K * vary, 0.036 * K * (0.6 + 0.4 * vary), out, root=0.10, tip=0.22,
                        tip_width=0.25)
            strands.append(join_strands(st, target) if lead else st)
        # Vorhang vorn: drei Strähnen vom Scheitel über die Ecken der Stirn, an der Schläfe vorbei und vor dem Ohr bis
        # zur Wange (rahmen das Gesicht; die flache Seite unten zeigt nach vorn), unterschiedlich lang: die vorderste
        # endet an der Wange, die mittlere am Kinn, die hintere dazwischen
        for kk, w in (
            ([((0.003 * s, -0.146, 0.342), 0.011), ((0.052 * s, -0.182, 0.302), 0.040), ((0.118 * s, -0.170, 0.266), 0.040),
              ((0.172 * s, -0.130, 0.226), 0.032), ((0.192 * s, -0.124, 0.168), None), ((0.190 * s, -0.114, 0.118), None),
              ((0.176 * s, -0.104, 0.090), None)], 0.060),
            ([((0.003 * s, -0.126, 0.364), 0.011), ((0.075 * s, -0.166, 0.328), 0.046), ((0.150 * s, -0.150, 0.276), 0.044),
              ((0.196 * s, -0.096, 0.214), 0.034), ((0.208 * s, -0.096, 0.146), None), ((0.200 * s, -0.086, 0.078), None),
              ((0.184 * s, -0.076, 0.036), None)], 0.064),
            ([((0.003 * s, -0.100, 0.386), 0.011), ((0.095 * s, -0.134, 0.356), 0.050), ((0.176 * s, -0.112, 0.286), 0.046),
              ((0.212 * s, -0.050, 0.212), 0.034), ((0.218 * s, -0.052, 0.140), None), ((0.210 * s, -0.044, 0.096), None),
              ((0.198 * s, -0.036, 0.066), None)], 0.068)):
            path, out = path_from_keys(head, kk, clear_head=0.014, face=(0.35 * s, -1.0, 0.0))
            strands.append(Strand(path, w * K, 0.034 * K, out, root=0.10, tip=0.30))
        # Haarband um die zusammengefassten Stränge und ein volles Büschel darunter
        tc = braid_path[-1]
        tt = braid_path[-1] - braid_path[-3]
        tt /= np.linalg.norm(tt)
        r_tie = 0.5 * BRAID_WIDTH * BRAID_TAPER * 0.8 + 0.006
        v, f = torus(tc + tt * 0.002, tt, r_tie - 0.0012, 0.0076)
        from chibi_garments import fixed
        solids.append((v, f, fixed(BRAID_TIE), 0.9))
        ties.append((tc, tt))
        cinches.append((tc + tt * 0.002, tt, r_tie - 0.0034, 0.0075))
        e1 = np.cross(tt, np.array([0.0, 0.0, 1.0]) if abs(tt[2]) < 0.9 else np.array([1.0, 0.0, 0.0]))
        e1 /= np.linalg.norm(e1)
        e2 = np.cross(tt, e1)
        for i in range(5):
            a = 2.0 * math.pi * (i + 0.15) / 5
            d = e1 * math.cos(a) + e2 * math.sin(a)
            curl = np.cross(tt, d)
            pts = [tc - tt * 0.010 + d * 0.006, tc + tt * 0.022 + d * 0.017, tc + tt * 0.052 + d * 0.022 + curl * 0.006,
                   tc + tt * 0.076 + d * 0.019 + curl * 0.015]
            path = resample(catmull(pts, STEP * 0.4), STEP * 0.6)
            o = np.tile(d, (len(path), 1))
            strands.append(Strand(path, 0.036, 0.022, o, root=0.05, tip=0.55))
            strands[-1].chain = side
        # Feder-Knochen: entlang der Mitte des Zopfs vom Ohr bis ans Ende des Büschels
        import chibi_hair_rig as RG
        chains[side] = {"line": np.concatenate([RG.below(braid_path, b.chin + BRAID_ROOT), [tc + tt * 0.070]])}
    v_cap, f_cap = cap
    solids.append((v_cap, f_cap, None, 0.85))
    V, F, shade, color, info = assemble(strands, solids, lean=True)
    info["cinch"] = cinches
    return finish(ctx, V, F, shade, color, ties, info=info, chains=chains)


# ---------------------------------------------------------------------------------------------
# Haar als eine geordnete Fläche (Testrunde „Story“, Punkt 6: der Bob sah hinten durcheinander aus)
# ---------------------------------------------------------------------------------------------

def spline_weights(knots, x):
    """Gewichte (len(x) × len(knots)) der glatten Kurve (natürlicher kubischer Spline) durch Werte an den Stellen knots,
    abgelesen an den Stellen x; außerhalb der Stützstellen geht es gerade weiter."""
    k = np.asarray(knots, np.float64)
    x = np.atleast_1d(np.asarray(x, np.float64))
    n = len(k)
    h = np.diff(k)
    # zweite Ableitungen M aus den Werten y: A · M = B · y (am Rand 0)
    A, B = np.eye(n), np.zeros((n, n))
    for i in range(1, n - 1):
        A[i, i - 1:i + 2] = h[i - 1] / 6.0, (h[i - 1] + h[i]) / 3.0, h[i] / 6.0
        B[i, i - 1:i + 2] = 1.0 / h[i - 1], -1.0 / h[i - 1] - 1.0 / h[i], 1.0 / h[i]
    M = np.linalg.solve(A, B)
    i = np.clip(np.searchsorted(k, x, side="right") - 1, 0, n - 2)
    inside = np.clip(x, k[0], k[-1])
    a, b = (k[i + 1] - inside) / h[i], (inside - k[i]) / h[i]
    eye = np.eye(n)
    value = a[:, None] * eye[i] + b[:, None] * eye[i + 1] \
        + ((a ** 3 - a)[:, None] * M[i] + (b ** 3 - b)[:, None] * M[i + 1]) * (h[i] ** 2 / 6.0)[:, None]
    slope = (eye[i + 1] - eye[i]) / h[i][:, None] \
        + ((1.0 - 3.0 * a ** 2)[:, None] * M[i] + (3.0 * b ** 2 - 1.0)[:, None] * M[i + 1]) * (h[i] / 6.0)[:, None]
    return value + slope * (x - inside)[:, None]


class Sheet:
    """Haar als eine einzige gebogene Fläche. Leitlinien laufen vom Scheitel bis zur Spitze; dazwischen fließt das Haar weich von
    einer zur nächsten. Die Strähnen sind Streifen dieser Fläche (sheet_hair): Nachbarn teilen sich ihre Grenze, darum kreuzt
    keine eine andere, nirgends klafft eine Lücke, und am Wirbel werden alle von selbst schmal.

    guides = [(s, [(Winkel, Höhe) je Schritt t], [lift je Schritt t])] mit gleich vielen Schritten t von 0 (Ansatz) bis 1
    (Spitze); s ordnet die Linien. Winkel in Grad rund um den Kopf von vorn über die Schwung-Seite (90 = Seite, 180 = hinten,
    270 = andere Seite), Höhe in Grad über der Waagerechten durch die Schädelmitte; lift = so weit liegt das Haar über der
    Kopfhaut (Kopf-Einheiten). Unterhalb der breitesten Stelle des Kopfs hängt das Haar senkrecht (lift zählt ab dort);
    hug = kurzes Haar: es liegt überall an der Kopfhaut an, auch im Nacken. closed = rundum geschlossen (Haar rund um einen
    Wirbel oder zu einem Knoten hin): s läuft einmal im Kreis, 360 ist wieder 0. shape = eigene Funktion (Punkte, lift) →
    Punkte, die die fertige Fläche noch verändert (z. B. über die Schultern legt)."""

    STEPS = 560          # so fein wird die Fläche quer abgetastet

    def __init__(self, head, guides, mirror, margin=8.0, closed=False, hug=False, shape=None):
        self.head = head
        rows = np.array([[(*scalp_dir(-mirror * az, el), li) for (az, el), li in zip(line, lift)] for _, line, lift in guides])
        grid = self._between([g[0] for g in guides], rows, margin, closed)        # (s, t, Richtung x/y/z und lift)
        self.P = self._on_head(grid[..., :3], grid[..., 3]) if hug else self._surface(grid[..., :3], grid[..., 3])
        if shape:
            self.P = shape(self.P, grid[..., 3])
        self._measure()

    @classmethod
    def through(cls, head, lines, margin=8.0, closed=False, shape=None):
        """Fläche durch fertige Linien [(s, Punkte (m) von der Wurzel zur Spitze)] mit gleich vielen Punkten – für Haare, die frei
        vom Kopf herunterhängen. shape = eigene Funktion (Punkte) → Punkte (z. B. über Schultern und Brust gelegt)."""
        self = cls.__new__(cls)
        self.head = head
        self.P = self._between([s for s, _ in lines], np.array([p for _, p in lines]), margin, closed)
        if shape:
            self.P = shape(self.P)
        self._measure()
        return self

    def _between(self, s, rows, margin, closed):
        """Werte der Leitlinien (Linie, Schritt, …) auf das feine Netz (STEPS Stellen quer) verteilt, weich dazwischen."""
        s = np.array(s, np.float64)
        begin, end = s[0], s[0] + 360.0 if closed else s[-1]
        if closed:
            s, rows = np.concatenate([s - 360.0, s, s + 360.0]), np.concatenate([rows] * 3)
        self.t_steps = rows.shape[1] - 1
        self.grid_s = np.linspace(begin - margin, end + margin, self.STEPS + 1)
        return np.einsum("bk,kac->bac", spline_weights(s, self.grid_s), rows)

    def _measure(self):
        """Richtung nach außen, Breite eines Grads und Länge der Linien aus den Punkten P."""
        n = np.cross(np.gradient(self.P, axis=0), np.gradient(self.P, axis=1))
        n /= np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-12)
        self.N = n * np.sign(np.einsum("abc,abc->ab", n, self.P - self.head.center).sum())
        # so breit (m) ist ein Grad quer, so lang jede Linie vom Ansatz bis zur Spitze
        self.G = np.linalg.norm(np.gradient(self.P, axis=0), axis=-1)[..., None] / (self.grid_s[1] - self.grid_s[0])
        self.length = np.linalg.norm(np.diff(self.P, axis=1), axis=-1).sum(axis=1)

    def _surface(self, d, lift):
        """Richtungen und lift → Punkte (m): oben der Schädel-Ellipsoid, um lift größer, unter der breitesten Stelle senkrecht."""
        d = d / np.linalg.norm(d, axis=-1, keepdims=True)
        flat = np.hypot(d[..., 0] / (0.204 + lift), d[..., 1] / (0.184 + lift))
        up = np.where(d[..., 2] > 0.0, d[..., 2] / (0.178 + lift), 0.0)
        return self.head.m(CRANIUM_C + d / np.sqrt(flat ** 2 + up ** 2)[..., None])

    def _on_head(self, d, lift):
        """Richtungen und lift → Punkte (m) lift über der Kopfhaut (kurzes Haar)."""
        d = d / np.linalg.norm(d, axis=-1, keepdims=True)
        p, _ = self.head.on_scalp((self.head.center + d * 0.25).reshape(-1, 3), np.maximum(lift, 0.0).reshape(-1) * K)
        return p.reshape(d.shape)

    def thickness(self, p, s, t, least, most):
        """So dick (m) ist das Haar an der Stelle: bis in die Kopfhaut hinein, höchstens most."""
        scalp = self.head.on_scalp(p.reshape(-1, 3), 0.0)[0].reshape(p.shape)
        return np.clip(np.linalg.norm(p - scalp, axis=-1) + 0.006, least, most)

    def _read(self, s, t, *grids):
        s, t = np.broadcast_arrays(s, t)
        a = np.clip((s - self.grid_s[0]) / (self.grid_s[1] - self.grid_s[0]), 0.0, self.STEPS - 1e-6)
        b = np.clip(t * self.t_steps, 0.0, self.t_steps - 1e-6)
        i, j = a.astype(int), b.astype(int)
        fa, fb = (a - i)[..., None], (b - j)[..., None]
        return [(g[i, j] * (1 - fa) + g[i + 1, j] * fa) * (1 - fb) + (g[i, j + 1] * (1 - fa) + g[i + 1, j + 1] * fa) * fb
                for g in grids]

    def at(self, s, t):
        """Punkt (m) und Richtung nach außen an den Stellen s, t (gleich große Felder)."""
        p, n = self._read(s, t, self.P, self.N)
        return p, n / np.maximum(np.linalg.norm(n, axis=-1, keepdims=True), 1e-12)

    def degree(self, s, t):
        """So breit (m) ist dort ein Grad quer zu den Strähnen."""
        return self._read(s, t, self.G)[0][..., 0]


def sheet_line(root, az, tip_z, lift_tip, way=None, steps=120, soft=0.24):
    """Leitlinie für Sheet: [(Winkel, Höhe)] gleichmäßig vom Ansatz root (Winkel, Höhe) bis zur Spitze beim Winkel az, tip_z über
    dem Kinn (Kopf-Einheiten). Über den Kopf auf dem kürzesten Weg, ab der breitesten Stelle senkrecht nach unten, der Übergang
    ein runder Bogen (soft = so weit, im Bogenmaß; zu klein gibt einen Knick); way = eigene Wegpunkte (Winkel, Höhe) bis zur
    breitesten Stelle (Kanten am Gesicht, bleiben genauer erhalten)."""
    e = scalp_dir(-az, 0.0)
    r = 1.0 / math.hypot(e[0] / (0.204 + lift_tip), e[1] / (0.184 + lift_tip))
    el_tip = math.degrees(math.atan2(tip_z - CRANIUM_C[2], r))
    if way is None:
        d0, d1 = scalp_dir(-root[0], root[1]), scalp_dir(-az, 0.0)
        line = [slerp(d0, d1, f) for f in np.linspace(0.0, 1.0, 60)]
    else:
        pts = [scalp_dir(-a, el) for a, el in [root] + list(way)]
        line = list(catmull(pts, 0.03))
        soft = 0.12
    last = math.degrees(math.asin(line[-1][2] / np.linalg.norm(line[-1])))
    # (unter der Spitze noch ein Stück weiter, damit sie nach dem Runden senkrecht hängt)
    line += [scalp_dir(-az, el) for el in np.linspace(last, el_tip - 25.0, 60)[1:]]
    line = resample(np.array([d / np.linalg.norm(d) for d in line]), 0.01)
    # weich: jeder Punkt mittelt seine Nachbarn (der Ansatz bleibt)
    for _ in range(int(2.0 * (soft / 0.01) ** 2)):
        line[1:-1] = 0.25 * line[:-2] + 0.5 * line[1:-1] + 0.25 * line[2:]
    line /= np.linalg.norm(line, axis=1, keepdims=True)
    below = np.nonzero(np.degrees(np.arcsin(line[:, 2])) <= el_tip)[0]
    line = line[:below[0] + 1] if len(below) else line
    seg = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    want = np.linspace(0.0, seg[-1], steps + 1)
    d = np.stack([np.interp(want, seg, line[:, k]) for k in range(3)], axis=1)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    az_out = np.degrees(np.arctan2(-d[:, 0], -d[:, 1]))
    return list(zip(az_out, np.degrees(np.arcsin(np.clip(d[:, 2], -1.0, 1.0)))))


def _shoulder(z):
    """Rundung eines Strangs neben einer Rille: 1 an der Rille (z = 0), 0 ab z = 1, dazwischen ein Viertelkreis."""
    return 1.0 - np.sqrt(np.maximum(1.0 - np.clip(1.0 - z, 0.0, 1.0) ** 2, 0.0))


def head_free(head_field, V, F, deep=0.004):
    """Flächen ohne die, die tiefer als deep (m) im Kopf stecken."""
    return F[head_field.eval_points(V[F].mean(axis=1)) > -deep]


# Maße einer Haarfläche (sheet_hair), jede Frisur kann einzelne davon anders wählen
SHEET = dict(
    rows=38,               # Reihen vom Scheitel zur Spitze
    hem=5,                 # … und um die Spitze herum
    mesh=0.0078,           # Breite (m) der Vierecke quer …
    columns=(4, 8),        # … und so viele je Streifen (mindestens, höchstens)
    thick=(0.014, 0.042),  # so dick (m) ist das Haar mindestens und höchstens …
    tip=0.027,             # … und so dick an den Spitzen (oder [(Stelle quer, Dicke), …])
    tip_from=0.70,         # ab hier geht es in die Dicke der Spitzen über
    groove=(0.011, 0.55),  # Rillen: höchstens so tief (m), und höchstens dieser Anteil der Rundung daneben
    round=0.023,           # so breit (m) ist die Rundung neben einer Rille höchstens
    fine=(0.0042, 0.010),  # feine Linien in einer Strähne: Tiefe, Breite der Rundung (m)
    notch=(0.010, 0.017),  # so tief (m) sind die Spitzen zweier Strähnen geteilt, und so breit ist ihre Rundung dort
    point=0.0,             # Spitzen zulaufend: so weit (Anteil ihrer Breite) steht die Mitte einer Strähne über ihre Ränder vor
    web=1.0,               # zwischen den Spitzen schaut man auf Haar (1) oder zwischen ihnen hindurch (0)
    dark=(0.42, 0.007),    # in der Rille so viel dunkler, bis so weit (m) daneben
    uneven=0.016,          # die Strähnen sind verschieden lang (höchstens dieser Anteil ihrer Länge)
    lift=(-0.0020, 0.0022),  # jede liegt ein wenig tiefer oder höher (m)
    tone=(0.92, 1.0),      # … und ist etwas dunkler oder heller
    sway=(0.5, 1.2),       # die Rillen schwingen so weit (Grad) hin und her
    flat=(0.12, 0.16),     # am Ansatz sind die Rillen nur so tief (Anteil), bis zu dieser Stelle werden sie voll
)


def sheet_hair(head, sheet, grooves, rng, closed=False, **shape):
    """Alle Strähnen einer Sheet-Fläche als ein einziger geschlossener Körper: außen gewölbte Strähnen mit Rillen dazwischen, unten
    runde Spitzen, innen glatt. Die Linien des Netzes laufen genau in den Rillen – kein Verschmelzen, kein Raster, darum sind die
    Rillen glatt und sauber. grooves = [(Stelle an der Spitze, Stärke, ab wo, bis wo sie zu sehen ist)]: Stärke 1 = Rille zwischen
    zwei Strähnen, kleiner = feine Linie in einer Strähne; die erste und die letzte sind die Kanten. Jede Strähne liegt ein wenig
    anders hoch, ist etwas anders lang und hell. closed = rundum geschlossen (wie beim Sheet): die Rillen einmal im Kreis, ohne
    Kanten, am Ansatz laufen alle in einem Punkt (dem Wirbel) zusammen. shape = eigene Maße (siehe SHEET).
    Liefert (Ecken, Dreiecke, Schatten je Ecke)."""
    size_of = {**SHEET, **shape}
    n = len(grooves)
    place, power, start, stop = (np.array(c, np.float64) for c in zip(*grooves))
    amp = rng.uniform(*size_of["sway"], n)
    freq, phase = rng.uniform(0.45, 0.75, n), rng.uniform(0.0, 1.0, n)
    if closed:      # dreimal hintereinander: so hat jede Rille überall ihre Nachbarn; gebaut wird die mittlere Runde
        place = np.concatenate([place - 360.0, place, place + 360.0])
        power, start, stop, amp, freq, phase = (np.tile(c, 3) for c in (power, start, stop, amp, freq, phase))
        first, last = n, 2 * n
        n *= 3
    else:
        amp[[0, -1]] = 0.0
        first, last = 0, n - 1
    main = np.nonzero(power >= 1.0)[0]

    def line(k, t):
        # Verlauf der Rille k: schwingt ein wenig (nicht wie mit dem Lineal)
        return place[k] + amp[k] * np.sin(2.0 * math.pi * (freq[k] * t + phase[k])) * smoothstep(0.0, 0.25, t)

    def seen(k, t):
        a = 1.0 if start[k] <= 0.0 else smoothstep(start[k] - 0.10, start[k] + 0.20, t)
        b = 1.0 if stop[k] >= 1.0 else smoothstep(stop[k] + 0.14, stop[k] - 0.16, t)
        return a * b * np.ones_like(t)
    # Spalten des Netzes: zwischen je zwei Rillen einige, an den Rillen dichter
    cols = []
    for k in range(first, last):
        wide = (place[k + 1] - place[k]) * sheet.degree(0.5 * (place[k] + place[k + 1]), np.linspace(0.0, 1.0, 20)).max()
        m = int(np.clip(round(wide / size_of["mesh"]), *size_of["columns"]))
        x = np.arange(m) / m
        cols += [(k, v) for v in 0.45 * x + 0.55 * (0.5 - 0.5 * np.cos(math.pi * x))]
    cols.append((last - 1, 1.0))
    which, inside = np.array([c[0] for c in cols]), np.array([c[1] for c in cols])
    lock = np.clip(np.searchsorted(main, which, side="right") - 1, 0, len(main) - 2)

    def spots(t):
        """Stelle quer je Spalte (Felder Reihe × Spalte)."""
        a, b = np.zeros_like(t), np.zeros_like(t)
        for k in range(first, last):
            at = which == k
            a[:, at], b[:, at] = line(k, t[:, at]), line(k + 1, t[:, at])
        return a + (b - a) * inside

    def mix(values, s, t):
        """Wert je Strähne, an den Rillen weich von einer zur nächsten."""
        out = np.broadcast_to(values[lock], s.shape).copy()
        deg = sheet.degree(s, t)
        for i in range(1, len(main) - 1):
            k = main[i]
            gap = (s - line(k, t)) * deg
            for side, own, other in ((gap >= 0.0, i, i - 1), (gap < 0.0, i - 1, i)):
                at = side & (lock == own)
                out[at] += (values[other] - values[own]) * 0.5 * (1.0 - smoothstep(0.0, 0.014, np.abs(gap[at])))
        return out

    def relief(s, t):
        """(Tiefe der Rillen in m, Dunkel 0…1, Rundung der Kanten 0…1) an jeder Stelle."""
        dip, dark, edge = np.zeros_like(s), np.zeros_like(s), np.zeros_like(s)
        deg = sheet.degree(s, t)
        for k in range(n):
            here = line(k, t)
            gap = (s - here) * deg
            if closed and not first - 4 <= k <= last + 4:
                continue        # (in der Runde davor oder danach, weit weg)
            if k in (0, n - 1):
                edge = np.maximum(edge, _shoulder(np.abs(gap) / 0.026))
                continue
            own = sheet.degree(here, t)
            before, after = main[main < k].max(), main[main > k].min()
            left, right = (here - line(before, t)) * own, (line(after, t) - here) * own
            if power[k] >= 1.0:
                r = np.minimum(0.5 * np.where(gap < 0.0, left, right), size_of["round"])
                deep = np.minimum(size_of["groove"][0], size_of["groove"][1] * 0.5 * np.minimum(left, right))
            else:
                r = np.minimum(0.45 * np.minimum(left, right), size_of["fine"][1])
                deep = power[k] * np.minimum(size_of["fine"][0], 0.5 * r)
            g = seen(k, t)
            # (am Scheitel noch flach: sonst stößt dort jede Rille als kleines Loch auf die andere Seite)
            g = g * (size_of["flat"][0] + (1.0 - size_of["flat"][0]) * smoothstep(0.0, size_of["flat"][1], t))
            dip += g * deep * _shoulder(0.015 + np.abs(gap) / np.maximum(r, 1e-5))
            dark = np.maximum(dark, g * power[k] * np.clip(deep / 0.006, 0.0, 1.0) * smoothstep(size_of["dark"][1], 0.0, np.abs(gap)))
        return dip * (1.0 - edge), dark * (1.0 - edge), edge
    count = len(main) // 3 if closed else len(main) - 1
    lift, tone, short = (rng.uniform(*r, count) for r in (size_of["lift"], size_of["tone"], (0.0, size_of["uneven"])))
    if closed:
        lift, tone, short = (np.tile(c, 3) for c in (lift, tone, short))
    # Länge je Spalte: jede Strähne etwas anders, an den Rillen eine Kerbe, vorn runde Ecken
    end = np.ones((1, len(cols)))
    s = spots(end)
    deg = sheet.degree(s, end)
    full = np.interp(s[0], sheet.grid_s, sheet.length)
    base = 1.0 - mix(short, s, end)[0]
    notch = np.zeros(len(cols))
    for k in main[1:-1]:
        notch += size_of["notch"][0] * _shoulder(0.015 + np.abs(s[0] - line(k, end)[0]) * deg[0] / size_of["notch"][1])
    if size_of["point"]:
        peak = rng.uniform(-0.45, 0.45, count)      # die Spitze sitzt nicht genau in der Mitte
        for i in np.unique(lock):
            at = lock == i
            a, b = line(main[i], end)[0, at], line(main[i + 1], end)[0, at]
            u, c = 2.0 * (s[0, at] - a) / (b - a) - 1.0, peak[i % count]
            side = np.where(u < c, (c - u) / (1.0 + c), (u - c) / (1.0 - c))
            notch[at] += size_of["point"] * ((b - a) * deg[0, at]).max() * np.clip(side, 0.0, 1.0) ** 2
    to_edge = np.minimum(s[0] - place[0], place[-1] - s[0]) * deg[0]
    if closed:
        to_edge = np.ones(len(cols))
    notch += 0.016 * _shoulder(to_edge / 0.024)
    out_end = base - notch / full
    # innen ohne Kerben und etwas kürzer: zwischen den Spitzen schaut man auf Haar, nicht hindurch
    in_end = out_end + ((base - out_end) * size_of["web"] - 0.010 / full) * smoothstep(0.0, 0.03, to_edge)
    v = np.linspace(0.0, 1.0, size_of["rows"] + 1)
    v = 0.6 * v + 0.4 * (0.5 - 0.5 * np.cos(math.pi * v))

    def layer(ends, inner):
        t = v[:, None] * ends
        s = spots(t)
        p, out = sheet.at(s, t)
        thick = sheet.thickness(p, s, t, *size_of["thick"])
        tip = size_of["tip"]
        if not np.isscalar(tip):
            tip = np.interp(s, *zip(*tip))
        thick += (tip - thick) * smoothstep(size_of["tip_from"], 1.0, t)
        dip, dark, edge = relief(s, t)
        if inner:
            down = thick - 0.5 * thick * edge
            shade = np.full(s.shape, 0.80)
        else:
            down = dip + 0.5 * thick * edge - mix(lift, s, t) * smoothstep(0.02, 0.25, t) * (1.0 - edge)
            shade = mix(tone, s, t) * (1.0 - size_of["dark"][0] * dark)
        return p - out * down[..., None], shade
    outer, shade_o = layer(out_end, False)
    inner, shade_i = layer(in_end, True)
    # um die Spitze herum: ein halber Kreis von außen nach innen
    fall = outer[-1] - outer[-3]
    fall /= np.maximum(np.linalg.norm(fall, axis=1, keepdims=True), 1e-9)
    mid, half = 0.5 * (outer[-1] + inner[-1]), 0.5 * (outer[-1] - inner[-1])
    size = np.linalg.norm(half, axis=1, keepdims=True)
    angles = np.linspace(0.0, math.pi, size_of["hem"] + 2)[1:-1]
    hem = np.array([mid + half * math.cos(a) + fall * size * 0.9 * math.sin(a) for a in angles])
    f = (0.5 - 0.5 * np.cos(angles))[:, None]
    rows = np.concatenate([outer, hem, inner[::-1]])
    shade = np.concatenate([shade_o, shade_o[-1] * (1.0 - f) + shade_i[-1] * f, shade_i[::-1]])
    n_r, n_c = rows.shape[:2]
    idx = np.arange(n_r * n_c).reshape(n_r, n_c)
    n_row = size_of["rows"] + 1
    if closed:
        idx[:, -1] = idx[:, 0]      # einmal herum: die letzte Spalte ist wieder die erste
        if np.ptp(outer[0], axis=0).max() < 0.02:
            for r in (0, n_r - 1):  # … und am Wirbel treffen sich alle in einer Ecke
                rows[r] = rows[r].mean(axis=0)
                idx[r] = idx[r, 0]
    else:
        # an den beiden Kanten liegen außen und innen aufeinander: dieselbe Ecke
        for c in (0, n_c - 1):
            idx[n_row:n_row + size_of["hem"], c] = idx[n_row - 1, c]
            idx[n_row + size_of["hem"]:, c] = idx[:n_row, c][::-1]
    V = rows.reshape(-1, 3)
    a, b = idx[:, :-1], np.roll(idx, -1, axis=0)[:, :-1]
    d, c = idx[:, 1:], np.roll(idx, -1, axis=0)[:, 1:]
    quads = np.stack([a, b, c, d], axis=-1).reshape(-1, 4)
    # jedes Viereck entlang der kürzeren Diagonale teilen
    first = np.linalg.norm(V[quads[:, 0]] - V[quads[:, 2]], axis=1) <= np.linalg.norm(V[quads[:, 1]] - V[quads[:, 3]], axis=1)
    F = np.concatenate([quads[first][:, [0, 1, 2]], quads[first][:, [0, 2, 3]], quads[~first][:, [0, 1, 3]], quads[~first][:, [1, 2, 3]]])
    F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 2] != F[:, 0])]
    o = V - head.center
    if np.einsum("ij,ij->i", o[F[:, 0]], np.cross(o[F[:, 1]], o[F[:, 2]])).sum() < 0.0:
        F = F[:, ::-1]
    return V, F, shade.ravel()


# ---------------------------------------------------------------------------------------------
# Bob mit Seitenscheitel (hair_bob, seit Schritt 4d-2 aus Strähnen; Vorlage: Foto der Entwicklerin)
# ---------------------------------------------------------------------------------------------

BOB_SIDE = 1                 # Scheitel auf dieser Seite (+1 = linke Seite der Figur, von vorn gesehen rechts wie im
                             # Foto); das Haar schwingt zur anderen Seite
# Scheitel-Linie (u 0 = vorn am Haaransatz, 1 = Wirbel am Hinterkopf), x für BOB_SIDE = +1 (Kopf-Einheiten; die Punkte
# werden auf die Kopfhaut gelegt) – auch für den tiefen Dutt (low_bun)
BOB_PART = [(0.00, (0.080, -0.160, 0.305)), (0.35, (0.082, -0.060, 0.400)), (0.70, (0.070, 0.040, 0.412)),
            (1.00, (0.036, 0.135, 0.372))]
# Leitlinien des Bobs (siehe Sheet), von der vordersten Strähne über der Stirn rund um den Hinterkopf bis zur Kante hinter dem
# Ohr der Scheitel-Seite – lauter ineinanderliegende Bögen. Je Linie: Winkel der Spitze (ordnet die Linien), Ansatz auf dem
# Scheitel (u, Seite: -1 = Schwung-Seite, +1 = Scheitel-Seite) oder als (Winkel, Höhe), eigene Wegpunkte (Kanten am Gesicht;
# None = kürzester Weg), lift an den Stellen BOB_TS, Höhe der Spitze über dem Kinn (Kopf-Einheiten)
BOB_TS = (0.0, 0.12, 0.32, 0.60, 0.82, 1.0)
BOB_GUIDES = [
    (66.0, (-34.0, 8.0), ((-12.0, 4.5), (11.0, -1.0), (31.0, -7.5), (47.0, -16.0), (58.0, -27.0), (64.0, -38.0)),
     (0.012, 0.026, 0.036, 0.038, 0.040, 0.020), -0.004),
    (88.0, (0.22, -1), ((6.0, 41.5), (40.0, 32.0), (63.0, 18.5), (76.5, 3.0), (84.0, -13.0), (87.5, -28.0)),
     (0.012, 0.036, 0.050, 0.044, 0.044, 0.020), -0.005),
    (126.0, (0.62, -1), None, (0.012, 0.036, 0.048, 0.040, 0.041, 0.014), 0.008),
    (147.0, (0.84, -1), None, (0.014, 0.036, 0.047, 0.039, 0.039, 0.008), 0.018),
    (165.0, (0.93, -1), None, (0.018, 0.037, 0.046, 0.038, 0.037, 0.003), 0.026),
    (183.0, (0.93, 1), None, (0.018, 0.037, 0.046, 0.038, 0.037, 0.003), 0.027),
    (199.0, (0.82, 1), None, (0.014, 0.036, 0.046, 0.039, 0.039, 0.007), 0.024),
    (214.0, (0.56, 1), None, (0.012, 0.035, 0.045, 0.041, 0.042, 0.013), 0.018),
    (231.0, (0.25, 1), None, (0.012, 0.034, 0.044, 0.044, 0.045, 0.018), 0.013),
    (248.0, (-28.0, 8.0), ((314.0, 1.0), (297.0, -7.0), (280.0, -13.0), (265.0, -19.5), (254.0, -29.0), (249.5, -38.0)),
     (0.012, 0.024, 0.034, 0.042, 0.045, 0.022), 0.010),
]
# Rillen (siehe sheet_hair): Winkel an der Spitze, Stärke, ab wo, bis wo sie entlang der Strähne zu sehen ist (0 = Scheitel, 1 =
# Spitze). Zwölf breite Strähnen, verschieden breit wie mit den Fingern geteilt; darin feine Linien, die erst unterwegs beginnen
# oder vorher auslaufen (wie echtes Haar). Die erste und die letzte sind die Kanten am Gesicht.
BOB_GROOVES = ((66.0, 1.0, 0.0, 1.0), (72.0, 0.6, 0.15, 0.60), (78.5, 1.0, 0.0, 1.0), (87.5, 0.7, 0.45, 1.0), (95.0, 1.0, 0.0, 1.0),
               (102.0, 0.6, 0.0, 0.55), (109.0, 1.0, 0.0, 1.0), (119.0, 0.7, 0.35, 0.90), (127.0, 1.0, 0.0, 1.0), (134.0, 0.6, 0.0, 0.50),
               (141.5, 1.0, 0.0, 1.0), (151.0, 0.7, 0.40, 1.0), (159.0, 1.0, 0.0, 1.0), (165.5, 0.6, 0.10, 0.60), (172.0, 1.0, 0.0, 1.0),
               (181.0, 0.7, 0.35, 0.90), (189.0, 1.0, 0.0, 1.0), (196.0, 0.6, 0.0, 0.50), (203.0, 1.0, 0.0, 1.0), (212.5, 0.7, 0.40, 1.0),
               (221.0, 1.0, 0.0, 1.0), (227.5, 0.6, 0.0, 0.55), (234.0, 1.0, 0.0, 1.0), (241.0, 0.6, 0.35, 0.85), (248.0, 1.0, 0.0, 1.0))
BOB_SEED = 11                # Zufall mit festem Startwert: unregelmäßig wie echtes Haar, aber bei jedem Bau gleich


def spread(rng, a, b, n, jitter=0.32):
    """n Werte von a bis b, ungefähr gleich verteilt, jeder etwas verschoben (nicht wie mit dem Lineal)."""
    step = (b - a) / max(n - 1, 1)
    return np.linspace(a, b, n) + rng.uniform(-jitter, jitter, n) * step


def bob(ctx, cap):
    """Kinnlanger Bob mit tiefem Seitenscheitel, ohne Pony (Foto der Entwicklerin): vom Scheitel aus eine einzige geordnete
    Haarfläche (Sheet, sheet_hair) – vorn im Bogen tief über die Stirn zur Schläfe und neben dem Gesicht herunter, dahinter über
    den Kopf zur Seite, hinten aus dem Wirbel in den Nacken und auf der Scheitel-Seite über dem Ohr zurück und hinter dem Ohr
    herunter. Bis zur breitesten Stelle folgt das Haar der Kopfform, darunter hängt es gerade, die Spitzen runden sich nach innen;
    hinten etwas kürzer als vorn. Ohne Haube (cap = None)."""
    import chibi_hair_merge as M
    head = Head(ctx["body"], ctx["bodies"]["fat"])
    rng = np.random.default_rng(BOB_SEED)
    guides = []
    for az, root, way, lifts, tip_z in BOB_GUIDES:
        if isinstance(root[1], int):
            # Ansatz auf dem Scheitel – ein Hauch jenseits davon: die Seiten greifen dort ineinander, kein Spalt (am Wirbel
            # nicht, dort liegen die Strähnen nebeneinander)
            x = 0.0005 if root[0] > 0.9 else -0.003
            d = part_point(root[0], BOB_PART) - CRANIUM_C + np.array((x * root[1], 0.0, 0.0))
            root = (math.degrees(math.atan2(-d[0], -d[1])), math.degrees(math.asin(d[2] / np.linalg.norm(d))))
        line = sheet_line(root, az, tip_z, lifts[-1], way)
        guides.append((az, line, spline_weights(BOB_TS, np.linspace(0.0, 1.0, len(line))) @ np.array(lifts)))
    V, F, shade = sheet_hair(head, Sheet(head, guides, BOB_SIDE), BOB_GROOVES, rng)
    # was tief im Kopf liegt, sieht man nie (der Kopf ohne Ohren: hinter ihnen muss die Innenseite da sein). Eine Haube braucht es
    # nicht: das Haar deckt den Kopf lückenlos, am Scheitel greifen beide Seiten ineinander
    F = head_free(ctx["body"].parts["head_shell"], V, F)
    V, F, used = M.drop_faces(V, F, np.ones(len(F), bool))
    print(f"  Bob aus einem Stück: {len(F)} Dreiecke")
    return finish(ctx, V, F, M.BRIGHTNESS * shade[used], np.ones((len(V), 4)))


# ---------------------------------------------------------------------------------------------
# Lang gewellt (hair_long_wavy, seit Schritt 4d-2)
# ---------------------------------------------------------------------------------------------

# Scheitel-Linie (u 0 = vorn an der Stirn, 1 = Wirbel): Wurzel (Kopf-Einheiten)
WAVY_PART = [(0.00, (0.003, -0.092, 0.390)), (0.30, (0.003, -0.040, 0.410)), (0.65, (0.003, 0.055, 0.405)),
             (1.00, (0.003, 0.150, 0.350))]
WAVY_ROWS = 12          # Strähnen je Seite vom Scheitel
WAVY_CROWN = (118.0, 133.0, 148.0, 163.0, 176.0)   # vom Wirbel nach hinten (Winkel je Seite)
WAVY_FRONT_END = 0.52   # vorn bis zu diesem Anteil des Rumpfs unter dem Kinn
WAVY_BACK_END = 0.66    # hinten
WAVY_AMP = 0.032        # Wellen: Ausschlag an den Spitzen (m)
WAVY_WAVE_FROM = 0.16   # Wellen ab dieser Höhe über dem Kinn (Kopf-Einheiten, etwa Wangenhöhe)
WAVY_ROOT = (0.0, -0.02)    # Feder-Knochen (chibi_hair_rig): Ketten vorn bzw. hinten beginnen so hoch über dem Kinn (m)
ARM_FRONT = -0.085      # neben den Armen hängen offene Haare vorn vor dieser Linie (y, m) …
ARM_BACK = 0.115        # … bzw. hinten dahinter
WAVY_LENGTH = 0.15      # Wellen: Länge einer Welle (m)
WAVY_PHASE = 0.18       # Wellen: so weit (Bogenmaß) ist die Welle der nächsten Strähne verschoben – benachbarte Strähnen
                        # wellen fast gemeinsam (seit dem Verschmelzen, 11.12.2026: mit 0,55 wirkte das Haar wie Perlenketten)
WAVY_JITTER = 0.12      # dazu je Strähne etwas verschoben (nicht wie mit dem Lineal)
WAVY_SWING = (0.75, 0.55)  # Wellen: Ausschlag zur Seite und nach außen (Anteil von WAVY_AMP) – mehr S-Kurve als Schraube


def lane_chain(lane, s):
    """Kette der Feder-Knochen für eine offen hängende Strähne: vorn je Seite eine ("L" = linke Seite der Figur, +x),
    hinten erst "back" (split_back verteilt sie danach)."""
    return ("L" if s > 0 else "R") if lane == "front" else "back"


def split_back(strands):
    """Die hinteren Strähnen (Kette "back") nach der Lage ihrer Spitze auf drei Ketten verteilen: "BL" (linke Seite der
    Figur, +x), "B" in der Mitte, "BR" – je etwa gleich viele."""
    back = sorted([st for st in strands if st.chain == "back"], key=lambda st: -st.path[-1][0])
    for i, st in enumerate(back):
        st.chain = ("BL", "B", "BR")[min(3 * i // max(len(back), 1), 2)]


def wavy_chains(b):
    """Ketten offener langer Haare (lang gewellt, halboffen): vorn links/rechts, hinten links/Mitte/rechts."""
    front, back = ({"z": b.chin + WAVY_ROOT[0]}, {"z": b.chin + WAVY_ROOT[1]})
    return {"L": front, "R": front, "BL": back, "B": back, "BR": back}


def part_point(u, table=None):
    """Punkt auf der Scheitellinie (Kopf-Einheiten), zwischen den Stützpunkten von table (sonst WAVY_PART)."""
    table = WAVY_PART if table is None else table
    us = [r[0] for r in table]
    i = int(np.clip(np.searchsorted(us, u) - 1, 0, len(us) - 2))
    t = (u - us[i]) / (us[i + 1] - us[i])
    a, b = np.array(table[i][1]), np.array(table[i + 1][1])
    return a + (b - a) * t


def drape(head, b, top, z_end, lane=None, clear_trunk=0.012):
    """Frei hängender Teil offener Haare: von top (m) senkrecht nach unten bis z_end. Offene Haare hängen einfach (wie
    mit Schwerkraft): jeder Punkt genau unter dem vorigen; nur wo Kopf, Schultern, Brust oder Rücken im Weg sind,
    rutschen sie waagerecht zur Seite und legen sich darüber – darunter hängen sie gerade weiter und werden nie wieder
    schmaler, auch wenn der Körper es wird (Wunsch der Entwicklerin). Neben den Armen: vorn davor, hinten dahinter
    (lane "front"/"back")."""
    n = max(int(math.ceil((top[2] - z_end) / STEP)), 2)
    pts = [np.array(top, np.float64)]
    for i in range(1, n + 1):
        q = pts[-1].copy()
        q[2] = top[2] - (top[2] - z_end) * i / n
        for _ in range(6):
            moved = False
            for field, clear in ((head.head, 0.012), (head.trunk, clear_trunk)):
                d = field.eval_points(q[None])[0] - clear
                if d >= 0.0:
                    continue
                nrm = _normal(field, q[None])[0]
                h = np.array((nrm[0], nrm[1]))
                ln = float(np.linalg.norm(h))
                if ln < 0.25:           # Fläche fast waagerecht (Schulter oben): vom Körper weg rutschen
                    h = np.array((q[0], q[1] - 0.02))
                    ln = float(np.linalg.norm(h)) + 1e-9
                    q[:2] += h / ln * (-d)
                else:
                    q[:2] += h / ln * (-d) / ln
                moved = True
            if not moved:
                break
        q = arm_corridor(b, q, lane)
        pts.append(q)
    return np.array(pts)


def arm_corridor(b, q, lane):
    """Neben den Armen (unterhalb der Schultern, seitlich) hängen Haare vorn davor bzw. hinten dahinter."""
    k_body = b.T / 0.452
    if lane is None or q[2] > b.chin - 0.08 * b.T or abs(q[0]) < 0.15 * k_body:
        return q
    q = q.copy()
    q[1] = min(q[1], ARM_FRONT) if lane == "front" else max(q[1], ARM_BACK)
    return q


def hanging_path(head, b, keys, z_end, lane=None, clear_head=0.012, clear_trunk=0.012, face=None, curl=0.0,
                 lean=0.0, bulge=0.0, curl_len=0.035):
    """Strähne aus Kopf-Schlüsseln (path_from_keys), danach frei hängend (drape) bis z_end; curl: die Spitze so weit (m)
    nach innen (Bob, negativ: nach außen), auf den letzten curl_len (m); bulge: der hängende Teil in der Mitte so weit
    (m) nach außen gewölbt (runder Bob); lean: die Spitze so weit (m) zur Seite, um den Kopf herum (nicht alle Strähnen
    hängen ganz gleich). Liefert (Weg, außen, Index ab dem sie frei hängt)."""
    head_part, _ = path_from_keys(head, keys, clear_head=clear_head, clear_trunk=clear_trunk)
    top_z = head_part[-1][2]
    hang = drape(head, b, head_part[-1], z_end, lane, clear_trunk)
    path = np.concatenate([head_part, hang[1:]])
    j = len(head_part) - 1
    for _ in range(3):      # Übergang weich
        lo, hi = max(j - 4, 1), min(j + 5, len(path) - 1)
        path[lo:hi] = 0.25 * path[lo - 1:hi - 1] + 0.5 * path[lo:hi] + 0.25 * path[lo + 1:hi + 1]
    path = resample(path, STEP)
    if lean:
        c = smoothstep(top_z, path[-1, 2], path[:, 2]) ** 1.5
        lat = np.stack([-(path[:, 1] - 0.02), path[:, 0], np.zeros(len(path))], axis=1)
        lat /= np.maximum(np.linalg.norm(lat, axis=1, keepdims=True), 1e-9)
        path = path + lat * (lean * c)[:, None]
    if curl or bulge:
        arc = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
        c = smoothstep(arc[-1] - curl_len, arc[-1], arc)
        w = np.sin(math.pi * np.clip((top_z - path[:, 2]) / max(top_z - path[-1, 2], 1e-6), 0.0, 1.0))
        radial = np.stack([path[:, 0], path[:, 1] - 0.02, np.zeros(len(path))], axis=1)
        radial /= np.maximum(np.linalg.norm(radial, axis=1, keepdims=True), 1e-9)
        path = path + radial * (bulge * w - curl * c)[:, None]
        # nach innen gedreht nie in Hals oder Kinn
        free = int(np.argmax(path[:, 2] < top_z)) if (path[:, 2] < top_z).any() else len(path) - 1
        path = head.keep_out(path, clear_head, clear_trunk, fixed=max(free, 1))
    out = outward(head, path)
    start = int(np.argmax(path[:, 2] < b.chin + 0.02))
    if face is not None:
        out = turn_flat(path, out, face, below_face(head, path))
    return path, out, start


def add_waves(head, path, start, amp, length, phase, clear_trunk):
    """S-Wellen im frei hängenden Teil (ab Index start): seitlich (quer zur Strähne, entlang des Körpers), zur Spitze
    hin stärker, dazu etwas nach außen und innen; danach wieder mit Abstand zum Körper. Liefert (Weg, außen)."""
    out = outward(head, path)
    t = np.gradient(path, axis=0)
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-12)
    lat = np.cross(t, out)
    lat /= np.maximum(np.linalg.norm(lat, axis=1, keepdims=True), 1e-12)
    seg = np.linalg.norm(np.diff(path, axis=0), axis=1)
    arc = np.concatenate([[0.0], np.cumsum(seg)])
    a_free = np.maximum(arc - arc[start], 0.0)
    total = max(arc[-1] - arc[start], 1e-6)
    # erst ein Stück unter dem Kopf und sanft beginnend (sonst eine Rüsche direkt unter dem Kopf)
    a = amp * smoothstep(0.0, 0.12, a_free) * (0.65 + 0.35 * a_free / total)
    ph = 2.0 * math.pi * a_free / length + phase
    # wie echtes welliges Haar: eine flache Schraube – vor und zurück (helle und dunkle Bänder quer über das Haar) und
    # etwas zur Seite (welliger Umriss)
    p = path + lat * (WAVY_SWING[0] * a * np.sin(ph))[:, None] + out * (WAVY_SWING[1] * a * np.sin(ph + 0.6))[:, None]
    p = head.keep_out(p, 0.012, clear_trunk, fixed=start)
    return p, outward(head, p)


def wavy_strand(head, b, keys, d_e, lane, i, width, clear_head=0.012, face=None, tip=0.16):
    """Offene, gewellte Strähne (lang gewellt, halboffen): aus Kopf-Schlüsseln (bis zur breitesten Stelle d_e), unter
    dem Kopf mit etwas Volumen nach außen, dann gerade nach unten hängend (vorn vor der Schulter, hinten dahinter) bis
    zur Länge der Frisur; Wellen ab Wangenhöhe, nach unten dünner."""
    layer = 0.012 + 0.008 * (i % 3)          # übereinander, nicht ineinander
    e = head_radius(d_e, 0.070 if lane == "front" else 0.050)
    under = head.m(np.array((e[0] * 1.02, e[1], 0.030)))
    under[2] = b.chin - 0.09 * b.T
    under = arm_corridor(b, under, lane)      # schon neben den Armen: gleich auf der richtigen Seite
    keys = keys + [((under - np.array((0.0, 0.0, b.chin))) / K, None)]
    end = WAVY_FRONT_END - 0.03 * (i % 3) if lane == "front" else WAVY_BACK_END - 0.04 * (i % 3)
    path, out, _ = hanging_path(head, b, keys, b.chin - end * b.T, lane, clear_head=clear_head,
                                clear_trunk=layer, face=face)
    # Wellen ab Wangenhöhe (wie bei echtem welligem Haar schon neben dem Gesicht)
    start = int(np.argmax(path[:, 2] < head.m(np.array((0.0, 0.0, WAVY_WAVE_FROM)))[2]))
    phase = WAVY_PHASE * i + WAVY_JITTER * math.sin(2.3 * i) + (0.4 if lane == "back" else 0.0)
    path, out = add_waves(head, path, start, WAVY_AMP, WAVY_LENGTH, phase,
                          layer)
    if face is not None:
        out = turn_flat(path, out, face, below_face(head, path))
    arc = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    w = width * (1.0 - 0.30 * smoothstep(0.35, 1.0, arc / arc[-1]))     # nach unten dünner
    v = BRAID_VARY[i % len(BRAID_VARY)]
    return Strand(path, w * v, 0.036 * K * (0.6 + 0.4 * v), out, root=0.06, tip=tip, tip_width=0.3)


# Vorhang vorn (lang gewellt, halboffen): drei Strähnen je Seite vom Scheitel über die Stirnecken, vor dem Ohr vorbei,
# innen auf die Brust – Schlüssel (x, y, z, lift) für die Seite +x, Breite
WAVY_CURTAIN = (
    ([((0.003, -0.146, 0.342), 0.011), ((0.052, -0.182, 0.302), 0.040), ((0.118, -0.170, 0.266), 0.040),
      ((0.172, -0.130, 0.226), 0.032)], 0.062),
    ([((0.003, -0.126, 0.364), 0.011), ((0.075, -0.166, 0.328), 0.046), ((0.150, -0.150, 0.276), 0.044),
      ((0.196, -0.096, 0.214), 0.034)], 0.066),
    ([((0.003, -0.100, 0.386), 0.011), ((0.095, -0.134, 0.356), 0.050), ((0.176, -0.112, 0.286), 0.046),
      ((0.212, -0.050, 0.212), 0.034)], 0.070))


def curtain_strands(head, b, s):
    """Der Vorhang vorn auf der Seite s (+1/-1)."""
    mirror = np.array((s, 1.0, 1.0))
    out = []
    for j, (kk, w) in enumerate(WAVY_CURTAIN):
        keys = [(np.array(p) * mirror, lift) for p, lift in kk]
        d_e = np.array(kk[-1][0]) * mirror - CRANIUM_C
        d_e /= np.linalg.norm(d_e)
        out.append(wavy_strand(head, b, keys, d_e, "front", 30 + j, w * K, clear_head=0.014, face=(0.35 * s, -1.0, 0.0)))
    return out


def long_wavy(ctx, cap):
    """Lange, gewellte Haare mit Mittelscheitel bis zur Brust: vom Scheitel über die Seiten, ab der breitesten Stelle
    des Kopfs frei hängend – vorn über die Schulter auf die Brust, hinten über den Rücken (zwischen Hals und Arm, so
    stoßen die Arme nicht an); vom Wirbel nach hinten; vorn ein Vorhang aus drei Strähnen, der das Gesicht rahmt.
    Wellen gleichmäßig über benachbarte Strähnen (wie echtes welliges Haar), nach unten dünner. Die Haare hängen gerade
    nach unten und liegen nicht am Körper an (drape)."""
    b = ctx["body"]
    head = Head(b, ctx["bodies"]["fat"])
    strands = []
    for s in (1, -1):
        mirror = np.array((s, 1.0, 1.0))

        def hang(keys, d_e, lane, i, width, clear_head=0.012, face=None, tip=0.16):
            st = wavy_strand(head, b, keys, d_e, lane, i, width, clear_head, face, tip)
            st.chain = lane_chain(lane, s)
            strands.append(st)

        # vom Scheitel: über die Seite bis zur breitesten Stelle (vorn an der Schläfe, hinten hinter dem Ohr); vorn
        # liegen die vorderen innen auf der Brust, die hinteren außen an der Schulter, hinten umgekehrt
        for i, u in enumerate(np.linspace(0.0, 1.0, WAVY_ROWS)):
            r = part_point(u) * mirror
            th = (55.0 + 62.0 * u) * s
            d_e = scalp_dir(th, 4.0 - 8.0 * u)
            d_r = r - CRANIUM_C
            d_r /= np.linalg.norm(d_r)
            d_m = slerp(d_r, d_e, 0.45)
            sh = 1.0 + 0.12 * (i % 2)
            keys = [(r, 0.011), (toward(d_m), 0.054 * sh), (toward(d_e), 0.050 * sh)]
            front = u < 0.40 or (u < 0.62 and i % 2 == 0)
            hang(keys, d_e, "front" if front else "back", i, 0.082 * K)
        # vom Wirbel nach hinten über den Hinterkopf, dann den Rücken hinunter (bis zur Mitte, keine Lücke)
        crown = part_point(1.0)
        d_c = crown - CRANIUM_C
        d_c /= np.linalg.norm(d_c)
        for j, th in enumerate(WAVY_CROWN):
            d_e = scalp_dir(th * s, -14.0)
            d_m = slerp(d_c, d_e, 0.5)
            keys = [(toward(slerp(d_c, d_e, 0.06)), 0.011), (toward(d_m), 0.050), (toward(d_e), 0.042)]
            hang(keys, d_e, "back", WAVY_ROWS + j, 0.082 * K)
        # Vorhang vorn: drei Strähnen vom Scheitel über die Stirnecken, vor dem Ohr vorbei, innen auf die Brust
        for st in curtain_strands(head, b, s):
            st.chain = lane_chain("front", s)
            strands.append(st)
    split_back(strands)
    v_cap, f_cap = cap
    V, F, shade, color, info = assemble(strands, [(v_cap, f_cap, None, 0.85)], lean=True)
    return finish(ctx, V, F, shade, color, info=info, chains=wavy_chains(b))


# ---------------------------------------------------------------------------------------------
# Halboffen mit Schleife (hair_half_up, seit Schritt 4d-3)
# ---------------------------------------------------------------------------------------------

HALF_TIE = (180.0, 18.0)      # Sammelpunkt am Hinterkopf (Richtung wie scalp_dir): hier läuft das Deckhaar zusammen
HALF_SECTION = ((60.0, 10.0), (110.0, 8.0), (176.0, 8.0))     # Trennlinie Deckhaar/offenes Haar: (Winkel, Höhe in Grad)
HALF_TOP_N = 8                # Deckhaar je Seite vom Scheitel zum Sammelpunkt
# Wegpunkte des Deckhaars je Lage am Scheitel u (0 = vorn, 1 = hinten): (u, Winkel, Höhe in Grad) – vorn tief über die
# Schläfe, hinten über den Oberkopf; ab HALF_TUFT_FROM laufen die Strähnen unter der Schleife weiter ins Büschel
HALF_WAY = ((0.0, 84.0, 20.0), (0.35, 112.0, 26.0), (0.55, 140.0, 40.0), (0.75, 158.0, 46.0), (0.90, 166.0, 44.0))
HALF_TUFT_FROM = 0.5
HALF_TOP_TO = 0.84            # so weit nach hinten am Scheitel; dahinter liegen die Mittelsträhnen
HALF_CENTER = ((0.91, -0.010), (0.99, 0.013))   # Mittelsträhnen vom Ende des Scheitels gerade zur Schleife (u, x)
HALF_TEMPLE_N = 3             # dazu je Seite vom Haaransatz an der Schläfe über dem Ohr nach hinten
HALF_LOWER_N = 9              # offenes Haar je Seite unter der Trennlinie
HALF_TAIL_END = 0.36          # so weit hängt das Büschel (Anteil des Rumpfs unter dem Kinn)
HALF_SEED = 5                 # Zufall mit festem Startwert (natürlich, aber bei jedem Bau gleich)
BOW_COLOR = (0.58, 0.22, 0.24)   # Schleife: warmes Weinrot (Herbstfarben der Vorlagen)
BOW_SIZE = 0.084              # Schleife: halbe Breite (m)


def half_up(ctx, cap):
    """Halboffen mit Schleife (Übersichtsblatt „half up half down“ und „ribbon“): Mittelscheitel und Vorhang vorn wie
    bei lang gewellt; das Deckhaar läuft fächerförmig vom Scheitel zum Sammelpunkt am Hinterkopf – die vorderen
    Strähnen tief über die Schläfe, die hinteren direkt über den Oberkopf (so kreuzt keine die andere) –, darunter
    vom Haaransatz an der Schläfe über den Ohren nach hinten. Am Sammelpunkt hält es eine Schleife (Knoten, zwei
    Schlaufen, zwei Bandenden – feste Farbe), darunter fällt ein Büschel über das offene Haar. Das Haar unter
    der Trennlinie hängt offen und gewellt über Schultern und Rücken (wavy_strand). cap = Haube aus cap_field."""
    b = ctx["body"]
    head = Head(b, ctx["bodies"]["fat"])
    rng = np.random.default_rng(HALF_SEED)
    strands, solids = [], []
    dT = scalp_dir(*HALF_TIE)

    def direction(q):
        d = np.asarray(q, np.float64) - CRANIUM_C
        return d / np.linalg.norm(d)

    def section(th):
        return float(np.interp(th, [x[0] for x in HALF_SECTION], [x[1] for x in HALF_SECTION]))

    def arc_keys(r, w_dir, e_dir, lifts):
        # weicher Bogen vom Scheitelpunkt r über den Wegpunkt w_dir zum Ende e_dir (Bézier auf der Kugel, läuft genau
        # durch w_dir) – sonst knickt die Strähne am Wegpunkt und die Strähnen beider Seiten zeichnen Rauten
        d_r = direction(r)
        c = 2.0 * w_dir - 0.5 * (d_r + e_dir)
        keys = [(r, lifts[0])]
        for t, lift in zip(np.linspace(0.0, 1.0, len(lifts))[1:], lifts[1:]):
            q = (1.0 - t) ** 2 * d_r + 2.0 * t * (1.0 - t) * c + t ** 2 * e_dir
            keys.append((toward(q / np.linalg.norm(q)), lift))
        return keys

    def gathered(keys, width, thick):
        # Deckhaar, das an der Schleife endet: die Spitze taucht unter die Schlaufe
        path, out = path_from_keys(head, keys)
        strands.append(Strand(path, width * rng.uniform(0.88, 1.12), thick * rng.uniform(0.9, 1.05), out, root=0.10,
                              tip=0.25, tip_width=0.5, root_width=0.75, shade=rng.uniform(0.90, 1.0)))

    def tuft(keys, k):
        # Deckhaar, das unter dem Knoten weiter ins Büschel läuft: dort schmal zusammengefasst, darunter wieder etwas
        # breiter, frei über dem offenen Haar hängend und gewellt wie dieses
        path, out, _ = hanging_path(head, b, keys, b.chin - (HALF_TAIL_END - 0.04 * (k % 2)) * b.T, clear_head=0.060,
                                    clear_trunk=0.038)
        start = int(np.argmax(path[:, 2] < head.m(np.array((0.0, 0.0, 0.16)))[2]))
        if 0 < start < len(path) - 3:
            path, out = add_waves(head, path, start, 0.8 * WAVY_AMP, WAVY_LENGTH, WAVY_PHASE * k + WAVY_JITTER * math.sin(2.3 * k) + 0.4,
                                  0.038)
        tie = int(np.argmin(np.linalg.norm(path - head.m(toward(dT)), axis=1)))
        arc = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
        pinch = np.exp(-((arc - arc[tie]) / 0.05) ** 2)           # am Knoten zusammengefasst
        w = 0.088 * K * rng.uniform(0.92, 1.08) * (1.0 - 0.55 * pinch) * (1.0 - 0.25 * smoothstep(arc[tie], arc[-1], arc))
        strands.append(Strand(path, w, 0.042 * K * (1.0 - 0.35 * pinch), out, root=0.06, tip=0.12, tip_width=0.35,
                              root_width=0.75, shade=rng.uniform(0.9, 1.0)))
        strands[-1].chain = "back"    # schwingt mit dem offenen Haar darunter (sonst stießen beide ineinander)

    for s in (1, -1):
        mirror = np.array((s, 1.0, 1.0))
        # offenes Haar unter der Trennlinie: hängt gewellt über Schultern und Rücken (wie lang gewellt); die Wurzeln
        # liegen unter dem Deckhaar
        for i, th in enumerate(spread(rng, 62.0, 174.0, HALF_LOWER_N, 0.25)):
            d_r = scalp_dir(s * th, section(th) - 4.0)
            d_e = scalp_dir(s * (th + rng.uniform(-3.0, 3.0)), -12.0 if th < 150.0 else -18.0)
            keys = [(toward(d_r), 0.011), (toward(slerp(d_r, d_e, 0.5)), 0.016), (toward(d_e), 0.030)]
            lane = "front" if th < 92.0 or (th < 112.0 and i % 2 == 0) else "back"
            strands.append(wavy_strand(head, b, keys, d_e, lane, i + (0 if s > 0 else 7), 0.094 * K))
            strands[-1].chain = lane_chain(lane, s)
        # darunter zwei breite Strähnen neben dem Nacken: wo sich vorn und hinten trennen, bleibt kein Loch
        for k, th in enumerate((122.0, 141.0)):
            d_e = scalp_dir(s * th, -14.0)
            keys = [(toward(scalp_dir(s * th, 2.0)), 0.010), (toward(d_e), 0.016)]
            strands.append(wavy_strand(head, b, keys, d_e, "back", 3 * k + (0 if s > 0 else 6), 0.110 * K))
            strands[-1].chain = "back"
        # Vorhang vorn (rahmt das Gesicht)
        for st in curtain_strands(head, b, s):
            st.chain = lane_chain("front", s)
            strands.append(st)
        # Deckhaar vom Scheitel über den Wegpunkt zum Sammelpunkt: die vorderen von der Seite (enden unter der
        # Schlaufe), die hinteren von oben (laufen weiter ins Büschel, außen die seitlicheren – so kreuzt sich nichts)
        for k, u in enumerate(spread(rng, 0.04, HALF_TOP_TO, HALF_TOP_N, 0.25)):
            # Wurzeln nicht über die Mitte (hinten laufen die Strähnen eher nach hinten, ihre Breite läge quer darüber)
            r = part_point(u) * mirror + np.array(((0.006 + 0.012 * smoothstep(0.3, 0.8, u)) * s, 0.0, 0.0))
            th = float(np.interp(u, [x[0] for x in HALF_WAY], [x[1] for x in HALF_WAY]))
            el = float(np.interp(u, [x[0] for x in HALF_WAY], [x[2] for x in HALF_WAY]))
            w_dir = scalp_dir(s * th, el)
            if u < HALF_TUFT_FROM:
                e_dir = scalp_dir(s * (173.0 - 3.0 * rng.uniform()), HALF_TIE[1] + 0.15 * (el - 22.0))
                gathered(arc_keys(r, w_dir, e_dir, (0.011, 0.030, 0.035, 0.036, 0.036, 0.034, 0.028)), 0.090 * K,
                         0.042 * K)
            else:
                f = (u - HALF_TUFT_FROM) / (HALF_TOP_TO - HALF_TUFT_FROM)
                t_dir = scalp_dir(180.0 - s * (1.0 + 2.0 * (1.0 - f)), HALF_TIE[1])
                below = head_radius(scalp_dir(180.0 + s * (6.0 + 11.0 * (1.0 - f)), -8.0), 0.066 + 0.006 * (k % 2))
                keys = arc_keys(r, w_dir, t_dir, (0.011, 0.030, 0.036, 0.038, 0.038, 0.040)) + [(below, None)]
                tuft(keys, k + (0 if s > 0 else 3))
        # Deckhaar vom Haaransatz an der Schläfe: knapp über der Trennlinie über dem Ohr nach hinten (zuunterst), endet
        # unter der Schlaufe
        for th in spread(rng, 40.0, 66.0, HALF_TEMPLE_N, 0.25):
            d_h = scalp_dir(s * th, 22.0 - 0.35 * (th - 40.0))
            d_over = scalp_dir(s * (th + 40.0), section(th + 40.0) + 3.0)
            d_back = scalp_dir(s * 150.0, section(150.0) + 6.0)
            e_dir = scalp_dir(s * (172.0 - 3.0 * rng.uniform()), HALF_TIE[1] - 1.5)
            keys = [(toward(d_h), 0.011), (toward(slerp(d_h, d_over, 0.5)), 0.024), (toward(d_over), 0.030),
                    (toward(d_back), 0.030), (toward(e_dir), 0.024)]
            gathered(keys, 0.084 * K, 0.040 * K)
    # Mittelsträhnen: vom Ende des Scheitels gerade über den Hinterkopf zur Schleife und ins Büschel, zuoberst (decken die
    # Mitte, wo die Strähnen beider Seiten zusammenkommen – so sieht man kein Kreuzen)
    for j, (u, x) in enumerate(HALF_CENTER):
        r = part_point(u) + np.array((x, 0.0, 0.0))
        th = 180.0 - math.degrees(math.atan2(x, 0.2))
        t_dir = scalp_dir(th, HALF_TIE[1] + 1.0)
        below = head_radius(scalp_dir(180.0 - 2.5 * math.copysign(1.0, x), -8.0), 0.076)
        keys = [(r, 0.011), (toward(slerp(direction(r), t_dir, 0.45)), 0.026), (toward(t_dir), 0.040), (below, None)]
        tuft(keys, 8 + j)
    # unter der Scheitellinie: eine flache Strähne der Länge nach – hinten, wo die Seiten auseinanderlaufen, sähe man sonst durch
    # kleine Löcher auf die Haube
    path, out = path_from_keys(head, [(part_point(u) * np.array((0.0, 1.0, 1.0)), 0.016) for u in (0.12, 0.35, 0.6, 0.8, 1.0)]
                               + [(toward(scalp_dir(180.0, 34.0)), 0.016)])
    strands.append(Strand(path, 0.062 * K, 0.030 * K, out, root=0.15, root_width=0.4, tip=0.2, tip_width=0.5, shade=0.92))
    # Schleife auf dem Sammelpunkt, oben auf dem Haar
    kc, n0 = head.on_scalp(head.m(toward(dT))[None], 0.0)
    solids.extend(bow(kc[0], n0[0], np.array((0.0, 0.0, 1.0)), BOW_SIZE, BOW_COLOR, HairSurface(strands)))
    split_back(strands)
    v_cap, f_cap = cap
    solids.append((v_cap, f_cap, None, 0.85))
    V, F, shade, color, info = assemble(strands, solids, lean=True)
    return finish(ctx, V, F, shade, color, info=info, chains=wavy_chains(b))


# ---------------------------------------------------------------------------------------------
# Messy Bun mit losen Strähnen (hair_messy_bun, seit Schritt 4d-3)
# ---------------------------------------------------------------------------------------------

BUN_DIR = (180.0, 66.0)       # Dutt oben auf dem Kopf, etwas nach hinten (Richtung wie scalp_dir)
BUN_RING = 0.052              # Dutt: Halbmesser des Rings (Kopf-Einheiten, bis zur Mitte des gedrehten Strangs)
BUN_TUBE = 0.042              # Dutt: Halbmesser des gedrehten Strangs (dick: der Ring wird fast zur Kugel)
BUN_ROPE = 8                  # Dutt: so viele Strähnen im gedrehten Strang (fein gewickelt, kein dickes Seil)
BUN_TWIST = 1.5               # Dutt: Drehungen des Strangs auf einer Runde
BUN_BASE = 0.030              # Fuß des Dutts über der Kopfhaut (auf dem hochgenommenen Haar)
BUN_NECK = 0.054              # so hoch ist das zusammengefasste Haar zwischen Kopf und Kugel (dort der Haargummi)
BUN_END = 10.0                # die Strähnen vom Kopf enden so weit (Grad) vom Dutt-Mittelpunkt, unter dem Haargummi
# Testrunde „Story“, Punkt 10 (vorher „wie Rastas“, an Schläfe und Ohr abgehackte Enden): Das Haar vorn schwingt in ineinander
# liegenden Bögen vom Mittelscheitel über die Schläfe und knapp über dem Ohr nach hinten und von dort hinauf zum Dutt. So sieht
# man an Stirn und Schläfe die lange, glatte Kante einer Strähne und keine Wurzeln. Angaben als Winkel um den Dutt (0 = vorn,
# 180 = hinten) und Abstand von ihm (Grad, siehe polar)
BUN_ARC_N = 7                 # Bögen je Seite
BUN_ARC_ROOT = (76.0, 30.0)   # äußerster und innerster Bogen: Abstand der Wurzel (auf dem Mittelscheitel) vom Dutt
BUN_ARC_END = (114.0, 15.0)   # … und der Winkel, unter dem er am Dutt ankommt
BUN_ARC_BEND = (5.0, 2.2)     # … und wie lange er dem Haaransatz folgt, ehe er zum Dutt abbiegt (2 = gleichmäßig rund)
BUN_ARC_LOW = ((0.0, 76.0), (27.0, 80.5), (52.0, 88.5), (76.0, 95.5), (95.0, 100.0), (114.0, 99.0))   # Weg des äußersten Bogens
BUN_LIFT = (0.011, 0.024, 0.032, 0.036, 0.036, 0.034, 0.030, 0.027)   # Höhe über der Kopfhaut entlang eines Bogens …
BUN_LIFT_LOW = 0.60           # … der äußerste liegt so viel flacher an (sonst steht seine Kante wie ein Helmrand ab)
BUN_NAPE_N = 7                # Strähnen je Seite vom Haaransatz hinter dem Ohr und im Nacken hinauf zum Dutt
BUN_STRAND = (0.100, 0.034)   # Breite und Dicke (Kopf-Einheiten): breit und flach – glatt gekämmt, keine runden Wülste
# lose Strähnen je Seite (messy): weich geschwungen und zur Spitze hin immer schmaler. Seite, Schlüssel (Punkt, lift), Breite
BUN_WISPS = (
    (1, (((0.004, -0.158, 0.335), 0.010), ((0.062, -0.180, 0.296), 0.032), ((0.128, -0.160, 0.250), 0.034),
         ((0.176, -0.122, 0.196), 0.030), ((0.196, -0.112, 0.140), None), ((0.186, -0.116, 0.082), None),
         ((0.202, -0.104, 0.036), None)), 0.050),
    (1, (((0.168, -0.076, 0.262), 0.008), ((0.196, -0.052, 0.186), 0.012), ((0.204, -0.044, 0.128), None),
         ((0.196, -0.046, 0.080), None), ((0.208, -0.040, 0.030), None)), 0.034),
    (-1, (((0.004, -0.150, 0.345), 0.010), ((0.070, -0.176, 0.304), 0.034), ((0.140, -0.150, 0.246), 0.034),
          ((0.184, -0.108, 0.190), 0.030), ((0.204, -0.094, 0.134), None), ((0.196, -0.092, 0.092), None),
          ((0.210, -0.082, 0.060), None)), 0.046),
    (-1, (((0.172, -0.066, 0.262), 0.008), ((0.199, -0.046, 0.182), 0.012), ((0.206, -0.038, 0.116), None),
          ((0.197, -0.040, 0.062), None), ((0.208, -0.034, 0.008), None)), 0.036),
)
# Haaransatz rundum (Winkel, Höhe in Grad): Stirnecke, Schläfe, vor dem Ohr, über dem Ohr, hinter dem Ohr, Nacken
BUN_HAIRLINE = ((30.0, 26.0), (55.0, 15.0), (75.0, 2.0), (95.0, -12.0), (104.0, -30.0), (114.0, -46.0), (135.0, -56.0),
                (160.0, -61.0), (180.0, -63.0))
BUN_SEED = 9                  # Zufall mit festem Startwert
SCRUNCHIE_COLOR = (0.80, 0.68, 0.52)   # Haargummi: gedrehter Stoff in Beige (wie auf der Vorlage)


def polar(pole):
    """Winkel um einen Sammelpunkt (Dutt, Zopfansatz): at(az, dist) = Richtung im Abstand dist (Grad) vom Sammelpunkt,
    Winkel az um ihn herum (0 = nach vorn, + = Seite +x); azimuth(d) = umgekehrt. Haare, die auf gleichem az bleiben,
    laufen wie Längengrade zusammen – keine kreuzt die andere."""
    fwd = scalp_dir(0.0, 57.0)
    fwd = fwd - fwd.dot(pole) * pole
    fwd /= np.linalg.norm(fwd)
    left = np.cross(pole, fwd)                 # zeigt zur Seite +x
    left *= math.copysign(1.0, left[0]) / np.linalg.norm(left)

    def at(az, dist):
        a, d = math.radians(az), math.radians(dist)
        return math.cos(d) * pole + math.sin(d) * (math.cos(a) * fwd + math.sin(a) * left)

    def azimuth(d):
        v = d - d.dot(pole) * pole
        return math.degrees(math.atan2(v.dot(left), v.dot(fwd))), math.degrees(math.acos(np.clip(d.dot(pole), -1, 1)))
    return at, azimuth


class Knot:
    """Stelle, an der die Haare zusammenlaufen (Dutt, Zopfansatz): Fuß auf dem Haar in Richtung pole, lift (m) über der
    Kopfhaut; Achse senkrecht zur Kopfhaut, e1/e2 quer dazu."""

    def __init__(self, head, pole, lift):
        self.pole = pole
        base, axis = head.on_scalp(head.m(toward(pole))[None], lift)
        self.base, self.axis = base[0], axis[0] / np.linalg.norm(axis[0])
        self.e1 = np.cross(self.axis, np.array((1.0, 0.0, 0.0)))
        self.e1 /= np.linalg.norm(self.e1)
        self.e2 = np.cross(self.axis, self.e1)


def fan_width(head, path, pole, least=0.40):
    """Breite (Anteil) entlang einer Strähne, die auf pole zuläuft oder dort beginnt: so schmal wie der Abstand der
    Längengrade dort (Sinus des Winkels zu pole), mindestens least."""
    d = path - head.center
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    ang = np.arccos(np.clip(d @ pole, -1.0, 1.0))
    wide = np.where(ang > 0.5 * math.pi, 1.0, np.sin(ang))
    return np.clip(1.25 * wide / max(float(wide.max()), 1e-6), least, 1.0)


def into_knot(head, rng, knot, keys, neck, goal, spread_r, width, thick, root_width=0.55, tight=0.024,
              root=0.08, fan=False, gather=0.5):
    """Strähne vom Kopf zum Sammelpunkt; am Ende biegt sie nach außen und läuft unter dem Haargummi (neck Meter über dem
    Fuß, tight Kopf-Einheiten von der Achse) zusammengefasst in den Dutt oder Zopf (goal, dort spread_r m von der
    Achse). fan: zum Sammelpunkt hin schmaler, wie der Abstand der Längengrade (sonst durchdringen sich die Nachbarn).
    gather: schon auf dieser Höhe (Anteil von neck) eng beisammen – unter einem breiten Haargummi früh, sonst stechen die
    Strähnen durch ihn hindurch."""
    path, out = path_from_keys(head, keys)
    base, axis = knot.base, knot.axis
    p0 = path[-1]
    rad = p0 - base - axis * np.dot(p0 - base, axis)
    rad /= np.linalg.norm(rad)
    ext = np.array([p0 + (path[-1] - path[-3]) * 0.6,
                    base + axis * (gather * neck) + rad * tight * K,
                    base + axis * neck + rad * (tight - 0.002) * K,
                    goal + rad * spread_r])
    tail = resample(catmull(np.vstack([path[-4:], ext]), STEP * 0.25), STEP)
    path = np.vstack([path[:-1], tail[1:]])
    out = np.vstack([out[:-1], np.tile(rad, (len(tail) - 1, 1))])
    for _ in range(3):
        out[1:-1] = 0.25 * out[:-2] + 0.5 * out[1:-1] + 0.25 * out[2:]
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    arc = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    n_head = arc[len(path) - len(tail)]
    squeeze = 1.0 - 0.55 * smoothstep(n_head - 0.03, n_head + 0.02, arc)    # zusammengefasst
    # am Haaransatz dünn (das Haar wächst aus der Haut, keine dicke Kante wie ein Helmrand)
    thin = 0.30 + 0.70 * smoothstep(0.0, 0.05, arc)
    if fan:
        squeeze = np.minimum(squeeze, fan_width(head, path, knot.pole))
    return Strand(path, width * rng.uniform(0.88, 1.12) * squeeze,
                  thick * rng.uniform(0.9, 1.05) * (1.0 - 0.3 * (1.0 - squeeze)) * thin, out, root=root,
                  tip=0.12, tip_width=0.4, root_width=root_width, shade=rng.uniform(0.90, 1.0))


def rope_ring(rng, knot, center, ring, tube, rope, twist, width, thick, closed=False):
    """Dutt: gedrehter Strang aus rope Strähnen, zum Ring gewickelt (von oben ein Wirbel) – jede Strähne läuft schräg um den
    Strang herum wie gedrehtes Haar; ring/tube = Halbmesser von Ring und Strang (Kopf-Einheiten). Dazu ein Kern, der die
    Mitte füllt. closed (nur mit ganzzahligem twist): jede Strähne schließt an sich selbst an – ordentlicher Dutt ohne
    sichtbare Enden. Liefert (Strähnen, feste Teile)."""
    e1, e2, axis = knot.e1, knot.e2, knot.axis
    vv, ff = ellipsoid(center, (e1, e2, axis), ((ring + 0.4 * tube) * K,) * 2 + (0.8 * tube * K,))
    strands, solids = [], [(vv, ff, None, 0.78)]
    rt, rr = tube * K, ring * K
    for k in range(rope):
        if closed:
            phi = np.linspace(0.0, 2.0 * math.pi, 72, endpoint=False)
        else:
            phi = np.linspace(0.0, 2.1 * math.pi, 90) + rng.uniform(0.0, 0.3)
        psi = twist * phi + 2.0 * math.pi * k / rope + rng.uniform(-0.15, 0.15)
        d = np.cos(phi)[:, None] * e1 + np.sin(phi)[:, None] * e2
        rad = np.cos(psi)[:, None] * d + np.sin(psi)[:, None] * axis
        wob = 1.0 + 0.06 * np.sin(3.0 * phi + rng.uniform(0.0, 6.0))
        path = center + rr * d + rt * wob[:, None] * rad
        # innen am Ring (nahe der Achse) schmaler, sonst drängen sich die Strähnen dort und stechen heraus
        inner = np.linalg.norm(np.cross(path - center, axis), axis=1) / (rr + rt)
        w = width * rng.uniform(0.92, 1.08) * np.clip(inner, 0.25, 1.0) ** 0.8
        if closed:
            v, f, sh = sweep_loop(path, w, thick, rad, rng.uniform(0.88, 1.0))
            solids.append((v, f, None, sh))
        else:
            strands.append(Strand(path, w, thick, rad, root=0.10, root_width=0.3, tip=0.10, tip_width=0.3,
                                  shade=rng.uniform(0.88, 1.0)))
    return strands, solids


def scrunchie(knot, center, radius, tube, color, segs=64, sides=12, folds=11.0):
    """Haargummi: gedrehter Stoffring um die Achse des Sammelpunkts (radius/tube in m), feste Farbe."""
    from chibi_garments import fixed
    verts = []
    for i in range(segs):
        u = 2.0 * math.pi * i / segs
        d = knot.e1 * math.cos(u) + knot.e2 * math.sin(u)
        for j in range(sides):
            v = 2.0 * math.pi * j / sides
            rt = tube * (1.0 + 0.22 * math.sin(folds * u + 2.0 * v))
            verts.append(center + d * (radius + rt * math.cos(v)) + knot.axis * rt * math.sin(v))
    faces = [[i * sides + j, i * sides + (j + 1) % sides, ((i + 1) % segs) * sides + (j + 1) % sides,
              ((i + 1) % segs) * sides + j] for i in range(segs) for j in range(sides)]
    return np.array(verts), np.array(faces, np.int64), fixed(color), 0.9


def bun_arc(f, azimuth_at):
    """Bogen vom Mittelscheitel um den Dutt (f 0 = der äußerste, 1 = der innerste): Abstand vom Dutt (Grad) beim Winkel
    azimuth_at (Grad). Wie eine Viertel-Ellipse um den Dutt: am Scheitel quer zu ihm, am Dutt gerade auf ihn zu – je weiter
    innen, desto enger, darum kreuzt kein Bogen den anderen."""
    root = BUN_ARC_ROOT[0] + (BUN_ARC_ROOT[1] - BUN_ARC_ROOT[0]) * f
    last = BUN_ARC_END[0] + (BUN_ARC_END[1] - BUN_ARC_END[0]) * f
    bend = BUN_ARC_BEND[0] + (BUN_ARC_BEND[1] - BUN_ARC_BEND[0]) * f ** 0.5
    low = np.interp(azimuth_at, [x[0] for x in BUN_ARC_LOW], [x[1] for x in BUN_ARC_LOW])
    part_of = (root - BUN_END) / (BUN_ARC_ROOT[0] - BUN_END)
    x = np.clip(np.asarray(azimuth_at, np.float64) / last, 0.0, 1.0)
    return BUN_END + (low - BUN_END) * part_of * (1.0 - x ** bend) ** (1.0 / bend), last


def messy_bun(ctx, cap):
    """Messy Bun (Übersichtsblatt „messy bun (loose strands)“, Vorlage mit dem Dutt und dem gedrehten Haargummi):
    vorn ein Mittelscheitel, von ihm schwingt das Haar in Bögen über Schläfe und Ohr nach hinten und hinauf zum Dutt oben am
    Hinterkopf (bun_arc), im Nacken läuft es gerade hinauf – keine Strähne kreuzt die andere. Der Dutt aus gewickelten
    Strähnen um einen Kern, oben ein Wirbel, zwei lose Schlaufen; am Fuß ein dicker gedrehter Haargummi (feste Farbe). Je Seite
    zwei lose, geschwungene Strähnen: eine vom Scheitel an der Schläfe vorbei, eine feine vor dem Ohr (BUN_WISPS, links und
    rechts verschieden). cap = Haube aus cap_field."""
    b = ctx["body"]
    head = Head(b, ctx["bodies"]["fat"])
    rng = np.random.default_rng(BUN_SEED)
    strands, solids = [], []
    pole = scalp_dir(*BUN_DIR)
    at, azimuth = polar(pole)
    # Dutt: Fuß auf dem hochgenommenen Haar, Achse senkrecht zur Kopfhaut; die Kugel sitzt über dem Haargummi
    knot = Knot(head, pole, BUN_BASE * K)
    base, axis, e1, e2 = knot.base, knot.axis, knot.e1, knot.e2
    ring_ctr = base + axis * ((BUN_NECK + BUN_TUBE + 0.022) * K)

    def up_strand(keys, root_width, width=1.0):
        strands.append(into_knot(head, rng, knot, keys, BUN_NECK * K, ring_ctr, 0.35 * (BUN_RING + BUN_TUBE) * K,
                                 BUN_STRAND[0] * width * K, BUN_STRAND[1] * K, root_width, tight=0.020, fan=True, gather=0.30))

    for s in (1, -1):
        # vom Mittelscheitel in Bögen zum Dutt; jeder etwas anders breit und hoch (nicht wie mit dem Lineal)
        for i, f in enumerate(np.clip(spread(rng, 0.0, 1.0, BUN_ARC_N, 0.22), 0.0, 1.0)):
            _, last = bun_arc(f, 0.0)
            # dicht gesetzte Punkte auf dem Bogen, dann gleichmäßig nach Weglänge verteilt
            turn = last * (1.0 - (1.0 - np.linspace(0.0, 1.0, 160)) ** 2)
            dist = np.array([bun_arc(f, a)[0] for a in turn])
            dirs = np.array([at(s * a, d) for a, d in zip(turn, dist)])
            arc = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(dirs, axis=0), axis=1))])
            loose = rng.uniform(-0.003, 0.005)
            keys = []
            for x, lift in zip(np.linspace(0.0, 1.0, len(BUN_LIFT)), BUN_LIFT):
                k = int(np.argmin(np.abs(arc - x * arc[-1])))
                flat = 1.0 - (1.0 - BUN_LIFT_LOW) * float(smoothstep(0.30, 0.0, f) * smoothstep(0.05, 0.3, x) * smoothstep(1.0, 0.75, x))
                keys.append((toward(dirs[k] / np.linalg.norm(dirs[k])), lift * flat + loose * math.sin(math.pi * x)))
            # die Wurzel ein Hauch neben der Mitte (feine Scheitellinie)
            keys[0] = (keys[0][0] + np.array((0.005 * s, 0.0, 0.0)), BUN_LIFT[0])
            up_strand(keys, 0.75, rng.uniform(0.85, 1.15))
        # hinter dem Ohr und im Nacken: vom Haaransatz wie Längengrade hinauf, am Ansatz dünn (kein Helmrand)
        for az in spread(rng, 117.0, 177.0, BUN_NAPE_N, 0.20):
            line = float(np.interp(az, [azimuth(scalp_dir(*h))[0] for h in BUN_HAIRLINE],
                                   [azimuth(scalp_dir(*h))[1] for h in BUN_HAIRLINE])) - 2.0
            keys = [(toward(at(s * az, line)), 0.008)]
            for f, lift in ((0.2, 0.016), (0.45, 0.025), (0.72, 0.028)):
                keys.append((toward(at(s * az, line + (BUN_END - line) * f)), lift + rng.uniform(-0.002, 0.003)))
            keys.append((toward(at(s * az, BUN_END)), 0.027))
            up_strand(keys, 0.60, rng.uniform(0.80, 1.20))
    # lose Strähnen: flache Seite nach vorn, zur Spitze hin immer schmaler und leicht nach außen geschwungen
    for s, wisp, width in BUN_WISPS:
        mirror = np.array((s, 1.0, 1.0))
        face = (0.45 * s, -1.0, 0.0)
        path, out = path_from_keys(head, [(np.array(q) * mirror, lift) for q, lift in wisp], clear_head=0.012, face=face)
        strands.append(Strand(path, width * K, 0.024 * K, out, root=0.12, root_width=0.6, tip=0.62, tip_width=0.16,
                              shade=rng.uniform(0.94, 1.0)))
    rope, core = rope_ring(rng, knot, ring_ctr, BUN_RING, BUN_TUBE, BUN_ROPE, BUN_TWIST, 0.068 * K, 0.038 * K)
    strands.extend(rope)
    solids.extend(core)
    # zwei lose Schlaufen, die aus dem Dutt herausstehen (messy)
    for k, (ang, hgt) in enumerate(((rng.uniform(0, 360), 0.45), (rng.uniform(0, 360), -0.10))):
        a = math.radians(ang)
        rad = math.cos(a) * e1 + math.sin(a) * e2
        tang = np.cross(axis, rad)
        mid = ring_ctr + axis * (BUN_TUBE * K * hgt) + rad * (BUN_RING * K + BUN_TUBE * K * math.sqrt(1.0 - hgt * hgt))
        loop_r = 0.032 * K
        ph = np.linspace(-0.62 * math.pi, 0.62 * math.pi, 24)
        lp = 0.6 * tang + 0.8 * axis
        out = np.cos(ph)[:, None] * rad + np.sin(ph)[:, None] * lp
        path = mid[None] + loop_r * out - rad * loop_r * 0.55
        strands.append(Strand(path, 0.048 * K, 0.032 * K, out, root=0.25, root_width=0.35, tip=0.25, tip_width=0.35,
                              shade=rng.uniform(0.9, 1.0)))
    # Haargummi: gedrehter Stoffring um den Fuß des Dutts
    solids.append(scrunchie(knot, base + axis * (0.72 * BUN_NECK * K), 0.056 * K, 0.020 * K, SCRUNCHIE_COLOR))
    cinch = [(base + axis * (0.68 * BUN_NECK * K), axis, 0.043 * K, 0.018 * K)]
    v_cap, f_cap = cap
    solids.append((v_cap, f_cap, None, 0.85))
    V, F, shade, color, info = assemble(strands, solids, lean=True)
    info["cinch"] = cinch
    return finish(ctx, V, F, shade, color, on_chest=False, info=info)


# ---------------------------------------------------------------------------------------------
# Dutt (hair_bun, seit Schritt 4d-4 aus Strähnen): Frauen tief im Nacken mit Seitenscheitel, Männer Knoten hinten oben
# ---------------------------------------------------------------------------------------------

LOW_DIR = (180.0, -20.0)      # Frauen: Dutt tief am Hinterkopf, über dem Nacken (Richtung wie scalp_dir)
LOW_RING, LOW_TUBE = 0.050, 0.044    # Halbmesser von Ring und gedrehtem Strang (Kopf-Einheiten)
LOW_BASE = 0.020              # Fuß des Dutts über der Kopfhaut
LOW_END = 11.0                # die Strähnen vom Kopf enden so weit (Grad) vom Mittelpunkt, unter dem Dutt
LOW_SWEEP_N = 13              # Strähnen vom Scheitel zur Schwung-Seite
LOW_TUCK_N = 11               # … und zur Scheitel-Seite
LOW_SEED = 21
# Wege vom Seitenscheitel zum Dutt: u am Scheitel (0 = vorn, 1 = hinten) → Wegpunkte (Winkel, Höhe in Grad) und lift.
# Schwung-Seite: vorn tief über die Stirn zur Schläfe, knapp über dem Ohr nach hinten; je weiter hinten am Scheitel,
# desto höher über den Kopf – alle nebeneinander, keine kreuzt die andere
LOW_SWEEP = ((0.00, ((-2.0, 19.0), (-34.0, 12.0), (-64.0, -1.0), (-98.0, -9.0), (-138.0, -16.0))),
             (0.30, ((-14.0, 45.0), (-46.0, 31.0), (-76.0, 16.0), (-106.0, 4.0), (-142.0, -8.0))),
             (0.65, ((-58.0, 62.0), (-92.0, 46.0), (-118.0, 30.0), (-138.0, 16.0), (-158.0, 1.0))),
             (1.00, ((-174.0, 41.0), (-176.0, 31.0), (-177.0, 21.0), (-178.0, 12.0), (-178.0, 2.0))))
LOW_TUCK = ((0.00, ((40.0, 17.0), (58.0, 7.0), (80.0, -4.0), (104.0, -9.0), (138.0, -15.0))),
            (0.45, ((68.0, 46.0), (88.0, 33.0), (106.0, 20.0), (124.0, 8.0), (146.0, -5.0))),
            (1.00, ((166.0, 41.0), (169.0, 31.0), (171.0, 21.0), (173.0, 12.0), (174.0, 2.0))))
LOW_LIFT = (0.011, 0.032, 0.036, 0.032, 0.030, 0.026, 0.022)     # Scheitel, fünf Wegpunkte, unter dem Dutt

MAN_DIR = (180.0, 40.0)       # Männer: Knoten hinten oben
MAN_RING, MAN_TUBE = 0.040, 0.033
MAN_BASE, MAN_NECK = 0.026, 0.030
MAN_END = 10.0
MAN_LINE_N = 19               # Strähnen je Seite vom Haaransatz zum Knoten (gleichmäßig um den Knoten verteilt)
MAN_TIE = (0.20, 0.17, 0.16)  # Haargummi: schlicht dunkel


def hairline(table, th):
    """Höhe (Grad) des Haaransatzes beim Winkel th (0 … 180)."""
    return float(np.interp(th, [x[0] for x in table], [x[1] for x in table]))


CAP_HIDDEN = 0.004   # so tief im Kopf (m) zählt die Haube nicht mehr zu ihrem Rand (wie chibi_outfit.HAIR_HIDDEN)


def cap_edge(head, cap, head_field):
    """Rand der Haube rundum als Tabelle (Winkel, Höhe in Grad) für hairline: dort wachsen die Strähnen genau aus der Kante
    (glatter Haaransatz). cap = (Ecken, Vierecke) der Haube (m), head_field = Kopf ohne Haar. Die Haube ist ein geschlossener
    Körper (für chibi_hair_merge): Ihr Boden liegt tief im Kopf und zählt nicht – sonst begännen die Strähnen unter dem Kinn."""
    v, q = cap
    deep = head_field.eval_points(v[q].mean(axis=1)) <= -CAP_HIDDEN
    v_cap = v[np.unique(q[~deep])]
    d = v_cap - head.center
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    th = np.abs(np.degrees(np.arctan2(d[:, 0], -d[:, 1])))
    el = np.degrees(np.arcsin(d[:, 2]))
    grid = np.arange(0.0, 181.0, 3.0)
    return [(float(g), float(el[np.abs(th - g) < 2.5].min())) for g in grid]


def way_points(table, u):
    """Wegpunkte (Winkel, Höhe) zwischen den Zeilen der Tabelle: auf der Kugel, nicht über die Winkel."""
    us = [r[0] for r in table]
    i = int(np.clip(np.searchsorted(us, u) - 1, 0, len(us) - 2))
    t = (u - us[i]) / (us[i + 1] - us[i])
    return [slerp(scalp_dir(*a), scalp_dir(*b), t) for a, b in zip(table[i][1], table[i + 1][1])]


def low_bun(ctx, cap):
    """Dutt der Frauen (Vorlage: Skizzenblatt, tiefer Dutt mit Seitenscheitel): tiefer Seitenscheitel wie beim Bob, das
    Haar schwingt vorn weich über die Stirn zur Schläfe und läuft knapp über den Ohren nach hinten zum Dutt im Nacken; auf
    der Scheitel-Seite über dem Ohr zurück; vom Haaransatz hinter den Ohren und im Nacken nach oben. Der Dutt ist ein
    gedrehter, ordentlich gewickelter Strang. Vor jedem Ohr eine weiche lose Strähne. cap = Haube aus cap_field."""
    b = ctx["body"]
    head = Head(b, ctx["bodies"]["fat"])
    rng = np.random.default_rng(LOW_SEED)
    strands, solids = [], []
    p = BOB_SIDE
    pole = scalp_dir(*LOW_DIR)
    at, azimuth = polar(pole)
    knot = Knot(head, pole, LOW_BASE * K)
    ring_ctr = knot.base + knot.axis * (0.85 * LOW_TUBE * K)

    def lay(keys, width=0.088 * K, thick=0.040 * K, root_width=0.75, thin_root=False):
        path, out = path_from_keys(head, keys)
        arc = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
        # am Dutt zusammengefasst, am Haaransatz dünn (kein Helmrand)
        w = width * rng.uniform(0.88, 1.12) * (1.0 - 0.45 * smoothstep(arc[-1] - 0.07, arc[-1], arc))
        h = thick * rng.uniform(0.9, 1.05) * ((0.30 + 0.70 * smoothstep(0.0, 0.05, arc)) if thin_root else 1.0)
        strands.append(Strand(path, w, h, out, root=0.08, tip=0.10, tip_width=0.5, root_width=root_width,
                              shade=rng.uniform(0.90, 1.0)))

    def to_knot(d_last):
        az, _ = azimuth(d_last)
        return toward(at(az, LOW_END))

    for side, table, n in ((-1, LOW_SWEEP, LOW_SWEEP_N), (1, LOW_TUCK, LOW_TUCK_N)):
        for i, u in enumerate(np.clip(spread(rng, 0.0, 1.0, n, 0.22), 0.0, 1.0)):
            r = part_point(u, BOB_PART) * np.array((p, 1.0, 1.0))
            r[0] += 0.005 * side * p
            way = [d * np.array((p, 1.0, 1.0)) for d in way_points(table, u)]
            sh = 1.0 + 0.10 * (i % 2)
            keys = [(r, LOW_LIFT[0])] + [(toward(d), lift * sh) for d, lift in zip(way, LOW_LIFT[1:6])]
            keys.append((to_knot(way[-1]), LOW_LIFT[6]))
            lay(keys)
    for s in (1, -1):
        # vom Haaransatz: Schläfe (nur Scheitel-Seite, auf der anderen liegt der Schwung darüber), hinter dem Ohr, Nacken
        ths = list(spread(rng, 106.0, 174.0, 7, 0.22))
        if s == p:
            ths = list(spread(rng, 44.0, 72.0, 3, 0.22)) + ths
        for th in ths:
            d_r = scalp_dir(s * th, hairline(BUN_HAIRLINE, th) + 2.0)
            az, dist = azimuth(d_r)
            if th < 100.0:
                d_over = scalp_dir(s * 100.0, -8.0 + 0.10 * (72.0 - th))
                d_back = scalp_dir(s * 138.0, -17.0)
                keys = [(toward(d_r), 0.010), (toward(slerp(d_r, d_over, 0.5)), 0.020), (toward(d_over), 0.026),
                        (toward(d_back), 0.024), (to_knot(d_back), 0.020)]
            else:
                keys = [(toward(d_r), 0.010)] + [(toward(at(az, dist + (LOW_END - dist) * f)), lift)
                                                 for f, lift in ((0.33, 0.016), (0.66, 0.020), (1.0, 0.020))]
            lay(keys, root_width=0.55, thin_root=True)
        # lose Strähne vor dem Ohr: folgt dicht der Wange bis zum Kiefer, die Spitze leicht nach außen (flache Seite vorn)
        keys = [(toward(scalp_dir(s * th, el)), lift) for th, el, lift in (
            (58.0, 14.0, 0.010), (62.0, 2.0, 0.028), (65.0, -14.0, 0.026), (68.0, -30.0, 0.024),
            (70.0, -44.0 if s == p else -48.0, 0.030))]
        path, out = path_from_keys(head, keys)
        out = turn_flat(path, out, (0.6 * s, -1.0, 0.0), np.full(len(path), 0.6))
        strands.append(Strand(path, 0.044 * K, 0.028 * K, out, root=0.12, tip=0.40, tip_width=0.25, shade=0.97, round_tip=True))
    rope, core = rope_ring(rng, knot, ring_ctr, LOW_RING, LOW_TUBE, 5, 1.0, 0.086 * K, 0.044 * K, closed=True)
    strands.extend(rope)
    solids.extend(core)
    v_cap, f_cap = cap
    solids.append((v_cap, f_cap, None, 0.85))
    V, F, shade, color, info = assemble(strands, solids, lean=True)
    return finish(ctx, V, F, shade, color, info=info)


def man_bun(ctx, cap):
    """Dutt der Männer: alles vom Haaransatz nach hinten gekämmt (kein Scheitel) zu einem kleinen Knoten hinten oben, mit
    schlichtem dunklem Haargummi; jede Strähne läuft wie ein Längengrad zum Knoten. cap = Haube aus cap_field."""
    b = ctx["body"]
    head = Head(b, ctx["bodies"]["fat"])
    rng = np.random.default_rng(LOW_SEED + 1)
    strands, solids = [], []
    pole = scalp_dir(*MAN_DIR)
    at, azimuth = polar(pole)
    knot = Knot(head, pole, MAN_BASE * K)
    ring_ctr = knot.base + knot.axis * ((MAN_NECK + MAN_TUBE + 0.004) * K)
    # Haaransatz als Kurve um den Knoten: so verteilen sich die Strähnen gleichmäßig, auch an der breiten Stirn
    edge = cap_edge(head, cap, b.parts["head"])
    th_fine = np.linspace(0.0, 180.0, 361)
    pts = np.array([scalp_dir(th, hairline(edge, th)) for th in th_fine])
    arc = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    for s in (1, -1):
        for i, a in enumerate(spread(rng, 0.02 * arc[-1], 0.98 * arc[-1], MAN_LINE_N, 0.18)):
            th = float(np.interp(a, arc, th_fine))
            d_r = scalp_dir(s * th, hairline(edge, th))
            az, dist = azimuth(d_r)
            # Wurzel gleich hinter der Kante der Haube; an der Schläfe laufen die Strähnen schräg zur Kante – dort spitz und
            # etwas weiter drin (sonst Treppchen)
            temple = float(smoothstep(26.0, 40.0, th) * smoothstep(104.0, 92.0, th))
            dist -= 1.0 + 1.8 * temple
            d_r = at(az, dist)
            top = float(smoothstep(60.0, 20.0, th))          # vorn etwas Volumen: das Haar hebt sich an der Stirn
            tile = 0.005 * (i % 2)                           # abwechselnd höher wie Dachziegel (kein Durchdringen)
            keys = [(toward(d_r), 0.005)]
            for f, lift in ((0.15, 0.013 + 0.010 * top), (0.40, 0.020 + 0.018 * top + tile), (0.72, 0.023 + 0.008 * top + tile)):
                keys.append((toward(at(az, dist + (MAN_END - dist) * f)), lift))
            keys.append((toward(at(az, MAN_END)), 0.024))
            strands.append(into_knot(head, rng, knot, keys, MAN_NECK * K, ring_ctr, 0.35 * (MAN_RING + MAN_TUBE) * K,
                                     0.090 * K, 0.040 * K, root_width=0.50 - 0.40 * temple, tight=0.020,
                                     root=0.12 + 0.06 * temple, fan=True))
    rope, core = rope_ring(rng, knot, ring_ctr, MAN_RING, MAN_TUBE, 5, 1.0, 0.064 * K, 0.036 * K, closed=True)
    strands.extend(rope)
    solids.extend(core)
    solids.append(scrunchie(knot, knot.base + knot.axis * (0.6 * MAN_NECK * K), 0.044 * K, 0.009 * K, MAN_TIE, folds=0.0))
    cinch = [(knot.base + knot.axis * (0.6 * MAN_NECK * K), knot.axis, 0.040 * K, 0.008 * K)]
    v_cap, f_cap = cap
    solids.append((v_cap, f_cap, None, 0.85))
    V, F, shade, color, info = assemble(strands, solids, lean=True)
    info["cinch"] = cinch
    return finish(ctx, V, F, shade, color, info=info)


# ---------------------------------------------------------------------------------------------
# Zöpfchen mit Schleifen (hair_pigtails, seit Schritt 4d-4 aus Strähnen)
# ---------------------------------------------------------------------------------------------

PIG_DIR = (102.0, 11.0)       # Zopfansatz seitlich hinter und über dem Ohr (Richtung wie scalp_dir, Seite +x)
PIG_BASE, PIG_NECK = 0.030, 0.034
PIG_END = 10.0
PIG_PART_N = 16               # Strähnen je Seite von der Mittellinie (Stirn – Oberkopf – Nacken) zum Zopfansatz
PIG_LINE_N = 11               # … und vom Haaransatz (Schläfe, hinter dem Ohr, Nacken)
PIG_TAIL_N = 9                # Strähnen in einem Zopf
PIG_TAIL_END = -0.035         # so weit hängen die Zöpfe (Kopf-Einheiten unter dem Kinn: knapp über der Schulter)
# Haaransatz (Winkel, Höhe in Grad): vorn unter dem Vorhang bis zur Schläfe und vor das Ohr, dahinter bis in den Nacken
PIG_HAIRLINE = ((8.0, 31.0), (28.0, 25.0), (42.0, 16.0), (49.0, 8.0), (54.0, 2.0), (64.0, -4.0), (82.0, -7.0),
                (95.0, -10.0), (104.0, -30.0), (114.0, -46.0), (135.0, -56.0), (160.0, -61.0), (180.0, -63.0))
PIG_SEED = 31
PIG_BOW = (0.80, 0.56, 0.27)  # Schleifen: warmes Ocker (Herbstfarben der Vorlagen)


def pigtails(ctx, cap):
    """Zwei seitliche Zöpfchen mit Schleifen (Vorlage: Mädchen im Herbstlaub): Mittelscheitel von der Stirn bis in den
    Nacken, jede Hälfte läuft wie Längengrade zum Zopfansatz seitlich über und hinter dem Ohr; vorn ein kurzer Vorhang
    über die Stirnecken. Aus dem Haargummi fällt ein voller Zopf in weichem Bogen nach außen und hängt gewellt bis knapp
    über die Schulter (hängt ganz am Kopf, stößt nicht an die Arme). cap = Haube aus cap_field."""
    b = ctx["body"]
    head = Head(b, ctx["bodies"]["fat"])
    rng = np.random.default_rng(PIG_SEED)
    strands, solids, bows, cinches, chains = [], [], [], [], {}
    for s in (1, -1):
        mirror = np.array((s, 1.0, 1.0))
        side = "L" if s > 0 else "R"
        pole = scalp_dir(s * PIG_DIR[0], PIG_DIR[1])
        at, azimuth = polar(pole)
        knot = Knot(head, pole, PIG_BASE * K)
        tie = knot.base + knot.axis * (PIG_NECK * K)
        tail_c = knot.base + knot.axis * ((PIG_NECK + 0.006) * K)     # die Strähnen vom Kopf enden im Haargummi

        def gather(keys, root_width):
            strands.append(into_knot(head, rng, knot, keys, PIG_NECK * K, tail_c, 0.012 * K, 0.076 * K, 0.040 * K,
                                     root_width, tight=0.018, fan=True))

        for i, m in enumerate(spread(rng, 32.0, 238.0, PIG_PART_N, 0.12)):
            # Winkel m auf der Mittellinie von der Stirn über den Oberkopf bis in den Nacken; erst gerade vom Scheitel weg
            # (feine Linie, die Seiten greifen nicht ineinander), dann im Bogen zum Zopfansatz
            a = math.radians(m)
            d_r = np.array((0.0, -math.cos(a), math.sin(a)))
            # im Nacken greifen die Wurzeln etwas über die Mitte (dort endet die Haube – sonst blitzt die Haut durch)
            over = 0.004 - 0.016 * float(smoothstep(205.0, 222.0, m))
            r = CRANIUM_C + d_r * 0.25 + np.array((over * s, 0.0, 0.0))
            d_1 = math.cos(math.radians(17.0)) * d_r + np.array((s * math.sin(math.radians(17.0)), 0.0, 0.0))
            az, dist = azimuth(d_1)
            sh = 1.0 + 0.10 * (i % 2)
            low = float(smoothstep(190.0, 225.0, m))          # im Nacken flacher
            keys = [(r, 0.011), (toward(d_1), 0.030 * (1.0 - 0.45 * low))]
            for f, lift in ((0.40, 0.036), (0.75, 0.032)):
                keys.append((toward(at(az, dist + (PIG_END - dist) * f)), lift * sh * (1.0 - 0.45 * low)))
            keys.append((toward(at(az, PIG_END)), 0.028))
            gather(keys, 0.85)
        for th in np.concatenate([(12.0, 27.0, 40.0, 46.0, 50.0, 55.0), spread(rng, 108.0, 183.0, PIG_LINE_N - 6, 0.2)]):
            d_r = scalp_dir(s * th, hairline(PIG_HAIRLINE, th) + 1.0)
            az, dist = azimuth(d_r)
            keys = [(toward(d_r), 0.010)]
            for f, lift in ((0.3, 0.015), (0.65, 0.021)):
                keys.append((toward(at(az, dist + (PIG_END - dist) * f)), lift))
            keys.append((toward(at(az, PIG_END)), 0.024))
            gather(keys, 0.45)
        # kurzer Vorhang vorn (wie Violetta, kürzer): über die Stirnecken, vor dem Ohr bis zur Wange
        for kk, w in (
            ([((0.003, -0.146, 0.342), 0.011), ((0.052, -0.182, 0.302), 0.034), ((0.118, -0.170, 0.262), 0.034),
              ((0.172, -0.130, 0.222), 0.028), ((0.194, -0.118, 0.165), None), ((0.190, -0.112, 0.125), None)], 0.060),
            ([((0.003, -0.126, 0.364), 0.011), ((0.075, -0.166, 0.328), 0.040), ((0.150, -0.150, 0.272), 0.038),
              ((0.196, -0.096, 0.212), 0.030), ((0.210, -0.090, 0.146), None), ((0.202, -0.086, 0.086), None)], 0.062)):
            path, out = path_from_keys(head, [(np.array(q) * mirror, lift) for q, lift in kk], clear_head=0.012,
                                       face=(0.35 * s, -1.0, 0.0))
            strands.append(Strand(path, w * K * rng.uniform(0.95, 1.05), 0.034 * K, out, root=0.10, tip=0.34,
                                  tip_width=0.24, round_tip=True))
        # Zopf: aus dem Haargummi in weichem Bogen nach außen und herunter; innen kürzer, außen länger, Wellen gemeinsam
        out_h = knot.axis * np.array((1.0, 1.0, 0.0))
        out_h /= np.linalg.norm(out_h)
        lat = np.array((-out_h[1], out_h[0], 0.0))
        for k in range(PIG_TAIL_N):
            ang = 2.0 * math.pi * k / (PIG_TAIL_N - 2) if k < PIG_TAIL_N - 2 else math.pi * (k - PIG_TAIL_N + 2.5)
            ro = 1.0 if k < PIG_TAIL_N - 2 else 0.35
            ox, oy = ro * math.cos(ang), ro * math.sin(ang)      # ox: außen/innen, oy: vorn/hinten
            fan = (0.040 + 0.034 * ox) * K
            pts = [tie - knot.axis * 0.006 + out_h * 0.008 * ox * K + lat * 0.010 * oy * K,
                   tie + knot.axis * (0.016 * K) + out_h * 0.012 * ox * K + lat * 0.016 * oy * K + np.array((0, 0, 0.004 * K)),
                   tie + out_h * (0.014 * K + fan) + lat * 0.036 * oy * K + np.array((0, 0, (-0.034 + 0.024 * ox) * K)),
                   tie + out_h * (0.026 * K + fan) + lat * 0.052 * oy * K + np.array((0, 0, -0.110 * K))]
            z_end = head.m(np.array((0.0, 0.0, PIG_TAIL_END + rng.uniform(-0.010, 0.014))))[2]
            last = pts[-1]
            for f in (0.5, 1.0):
                # nach unten schließt sich der Zopf wieder etwas (wie ein Tropfen)
                pts.append(np.array((last[0], last[1], last[2] + (z_end - last[2]) * f))
                           - (lat * 0.048 * oy + out_h * 0.040 * ox) * f * f * K)
            path = resample(catmull(np.array(pts), STEP * 0.4), STEP * 0.8)
            arc = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
            u = arc / arc[-1]
            # Wellen wie eine flache Schraube, zur Spitze stärker, benachbarte Strähnen ähnlich
            ph = 2.0 * math.pi * arc / 0.150 + 0.4 * ox + rng.uniform(-0.2, 0.2)
            amp = 0.014 * smoothstep(0.25, 0.7, u) * (1.0 - 0.6 * smoothstep(0.8, 1.0, u))
            path = path + out_h * (amp * np.sin(ph))[:, None] + lat * (0.8 * amp * np.cos(ph))[:, None]
            path = head.keep_out(path, 0.016, 0.014, fixed=4)
            o = out_h * (ox + 0.15) + lat * oy
            o = np.tile(o / np.linalg.norm(o), (len(path), 1))
            t = np.gradient(path, axis=0)
            t /= np.linalg.norm(t, axis=1, keepdims=True)
            o = o * smoothstep(0.0, 0.3, u)[:, None] + (np.array((0, 0, 1.0)) + 0.5 * o) * (1.0 - smoothstep(0.0, 0.3, u))[:, None]
            o -= t * np.einsum("ij,ij->i", o, t)[:, None]
            o /= np.linalg.norm(o, axis=1, keepdims=True)
            w = 0.088 * K * rng.uniform(0.92, 1.08) * (0.36 + 0.64 * smoothstep(0.02, 0.30, u)) * (1.0 - 0.25 * smoothstep(0.5, 1.0, u))
            strands.append(Strand(path, w, 0.052 * K, o, root=0.05, tip=0.20, tip_width=0.22,
                                  shade=rng.uniform(0.9, 1.0), round_tip=True))
            strands[-1].chain = side
        # Feder-Knochen: der Zopf schwingt ab dem Haargummi
        chains[side] = {"point": tie + knot.axis * (0.010 * K)}
        # Haargummi und Schleife: sitzt außen vorn auf dem Zopfansatz, von vorn zu sehen
        band = knot.base + knot.axis * (0.85 * PIG_NECK * K)
        solids.append(scrunchie(knot, band, 0.040 * K, 0.014 * K, PIG_BOW, segs=40, sides=8, folds=9.0))
        cinches.append((band, knot.axis, 0.035 * K, 0.010 * K))
        bows.append((knot.base + knot.axis * (1.05 * PIG_NECK * K), np.array((0.42 * s, -0.86, 0.30)), np.array((0.16 * s, 0.0, 1.0))))
    # Schleifen erst zum Schluss: sie liegen auf dem fertigen Haar (Zopf, Haargummi und Strähnen am Kopf)
    surface = HairSurface(strands, solids)
    for center, n_bow, up in bows:
        solids.extend(bow(center, n_bow, up, 0.074, PIG_BOW, surface, rest=0.050 * K))
    v_cap, f_cap = cap
    solids.append((v_cap, f_cap, None, 0.85))
    V, F, shade, color, info = assemble(strands, solids, lean=True)
    info["cinch"] = cinches
    return finish(ctx, V, F, shade, color, on_chest=False, info=info, chains=chains)


def finish(ctx, V, F, shade, color, ties=(), on_chest=True, info=None, chains=None, lanes=None):
    """Strähnen zu einer Oberfläche verschmelzen (chibi_hair_merge, mit info aus assemble), Verschattung
    (Strahlen gegen Frisur und Körper), Gewichte und die Angaben für build_chibi.piece_object.
    Gewichte ohne chains: oben Kopf, unten die Brust (lange Haare liegen auf; mit on_chest=False hängt alles am Kopf).
    Mit chains (Ketten aus Feder-Knochen, siehe chibi_hair_rig – seit dem 11.12.2026 für lange Haare, Zöpfe und
    Pferdeschwänze): oben Kopf, die frei hängenden Strähnen an ihrer Kette; dazu die neuen Knochen ("rig") und alle Namen
    ("names"). lanes = (Nummer der Strähne je Ecke, Strähnen mit chain, Zahl der festen Teile) für fertige Haarflächen, die nicht
    mehr verschmolzen werden."""
    b = ctx["body"]
    names = ctx["names"]
    part = None
    if info is not None:
        import chibi_hair_merge as M
        # (der Kopf ohne Ohren: hinter ihnen muss die Innenseite der Haare da sein, sonst schaut man dort hindurch)
        V, F, shade, color, _, part = M.merge(V, F, color, info, b.parts["head_shell"])
    n = vertex_normals(V, F)
    body = (ctx["P"]["Basis"], ctx["faces"])
    ao = bvh_ao(V, F, n, extra=[body])
    out = {"P": {"Basis": V}, "faces": F, "ao": np.clip(shade * (0.62 + 0.38 * ao), 0.45, 1.0), "height": V[:, 2],
           "color": color}
    if lanes is None and info is not None:
        lanes = (part, info["strands"], info["solids"])
    if chains and lanes is not None:
        import chibi_hair_merge as M
        import chibi_hair_rig as RG
        W, all_names, bones, extras = RG.rig(ctx, V, F, *lanes, chains, names, M.blur, on_chest=on_chest)
        out.update(W=W, names=all_names, rig={"bones": bones, "extras": extras})
        return out
    W = np.zeros((len(V), len(names)))
    chest = smoothstep(b.chin - 0.02, b.chin - 0.13, V[:, 2]) * float(on_chest)
    W[:, names.index("Head")] = 1.0 - chest
    W[:, names.index("UpperChest")] = chest
    out["W"] = W
    return out
