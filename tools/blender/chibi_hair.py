"""Frisuren aus Strähnen (seit Schritt 4d von .scratch/outfits).

Wunsch der Entwicklerin: Volumen, dicke stilisierte Strähnen wie bei den Figuren aus Disney Dreamlight Valley, und jede
Strähne hat einen Ursprung (Scheitel, Wirbel, Haaransatz) – nichts sieht aus wie ein runder Körper, der nur angeklebt
ist. Darum ist hier jede Strähne ein eigener geschlossener Körper, der an der Wurzel aus der Kopfhaut wächst, über den
Kopf fließt und spitz endet. Sein Querschnitt (profile, Wunsch der Entwicklerin vom 09.12.2026: rund, nie scharf) ist
ein abgerundetes Viereck, das nach oben schmaler wird – alle Seiten nach außen gewölbt, alle Ecken rund, keine Rillen.
Benachbarte Strähnen liegen übereinander wie Dachziegel; zwischen ihnen bleiben Kerben mit Schatten. Darunter liegt eine
dünne Haube (damit nirgends Kopfhaut durchschaut, z. B. am Scheitel).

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
    info["solids"] (Anzahl) für die Feder-Knochen (chibi_hair_rig)."""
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
        F.append(f + off)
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
    strands, solids, ties, chains = [], [], [], {}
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
        v, f = torus(tc + tt * 0.002, tt, r_tie, 0.0095)
        from chibi_garments import fixed
        solids.append((v, f, fixed(BRAID_TIE), 0.9))
        ties.append((tc, tt))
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
    return finish(ctx, V, F, shade, color, ties, info=info, chains=chains)


# ---------------------------------------------------------------------------------------------
# Bob mit Seitenscheitel (hair_bob, seit Schritt 4d-2 aus Strähnen; Vorlage: Foto der Entwicklerin)
# ---------------------------------------------------------------------------------------------

BOB_SIDE = 1                 # Scheitel auf dieser Seite (+1 = linke Seite der Figur, von vorn gesehen rechts wie im
                             # Foto); das Haar schwingt zur anderen Seite
# Scheitel-Linie (u 0 = vorn am Haaransatz, 1 = Wirbel am Hinterkopf), x für BOB_SIDE = +1 (Kopf-Einheiten; die Punkte
# werden auf die Kopfhaut gelegt)
BOB_PART = [(0.00, (0.080, -0.160, 0.305)), (0.35, (0.082, -0.060, 0.400)), (0.70, (0.070, 0.040, 0.412)),
            (1.00, (0.036, 0.135, 0.372))]
BOB_SWEEP_N = 13             # Strähnen zur Schwung-Seite (die vorderen im Bogen über die Stirn)
BOB_TUCK_N = 7               # Strähnen zur Scheitel-Seite (über dem Ohr nach hinten, hinter dem Ohr hängend)
BOB_TEMPLE_N = 3             # dazu vom Haaransatz an der Schläfe der Scheitel-Seite (bedecken die Schläfe)
BOB_BACK_N = 9               # Strähnen vom Wirbel nach hinten
BOB_VOLUME = 0.050           # so hoch steht das Haar neben dem Scheitel auf der Schwung-Seite (Kopf-Einheiten)
BOB_RISE = 0.026             # erster Anstieg gleich neben dem Scheitel (Kopf-Einheiten), dann sanft bis BOB_VOLUME
BOB_FULL = 0.036             # so weit liegt das Haar an den Seiten über dem Kopf (Kopf-Einheiten): dicht am Kopf
                             # (Wunsch der Entwicklerin: nicht weit vom Kopf entfernt)
BOB_END = 0.010              # Länge: Spitzen etwa auf Kinnhöhe (Kopf-Einheiten über dem Kinn); vorn etwas länger
BOB_STRAND = (0.100, 0.052)  # Breite und Dicke einer Strähne (Kopf-Einheiten): wenige dicke Strähnen mit stumpfen,
                             # runden Spitzen (Wunsch der Entwicklerin: Enden nicht so fransig)
BOB_BEHIND = 2.2             # hinter dem Ohr der Scheitel-Seite so viel stärker gewölbt: von vorn sieht man dort Haar
                             # bis zum Kiefer (sonst wirkt die Seite wie abrasiert)
BOB_ROUND = (0.012, (0.018, 0.030), 0.060)   # runder Bob (wie im Foto): Wölbung nach außen (m), die Spitzen so weit
                             # nach innen (m, von/bis), auf den letzten … m
BOB_SEED = 11                # Zufall mit festem Startwert: unregelmäßig wie echtes Haar, aber bei jedem Bau gleich
BOB_FILL = 0.65              # so viele Lücken bekommen eine Strähne der unteren Lage (etwas kürzer, füllt nur Lücken)
BOB_SPIRAL = 8.0             # Wirbel: Strähnen am Wirbel um so viele Grad verdreht (stärker kreuzten sie die
                             # Strähnen vom Scheitel wie ein Gitter)


def spread(rng, a, b, n, jitter=0.32):
    """n Werte von a bis b, ungefähr gleich verteilt, jeder etwas verschoben (nicht wie mit dem Lineal)."""
    step = (b - a) / max(n - 1, 1)
    return np.linspace(a, b, n) + rng.uniform(-jitter, jitter, n) * step


def bob(ctx, cap):
    """Kinnlanger Bob mit tiefem Seitenscheitel, ohne Pony (Foto der Entwicklerin): neben dem Scheitel hebt sich das Haar
    etwas an, sonst liegt es dicht am Kopf; zur Schwung-Seite laufen die vorderen Strähnen im Bogen tief über die Stirn
    zur Schläfe und hängen neben dem Gesicht bis knapp unters Kinn, die anderen über den Kopf zur Seite; auf der
    Scheitel-Seite laufen sie vom Scheitel und vom Haaransatz an der Schläfe über dem Ohr nach hinten und hängen
    dahinter; hinten wachsen sie aus dem Wirbel am Ende des Scheitels bis in den Nacken. Bis zur Wange folgen sie der
    Kopfform, darunter hängen sie gerade nach unten (nicht am Hals anliegend), verschieden tief übereinander (kein
    flaches Brett), leicht nach außen gewölbt, alle Spitzen nach innen – rund wie im Foto. Natürlich statt regelmäßig: jede Strähne etwas anders breit, lang, hell und gebogen,
    darunter eine Lage, die nur Lücken füllt; wenige dicke Strähnen mit stumpfen Spitzen (nicht fransig). Auf der
    Scheitel-Seite hängt das Haar direkt hinter dem Ohr, etwas gewölbt – von vorn sichtbar. cap = Haube aus cap_field."""
    head = Head(ctx["body"], ctx["bodies"]["fat"])
    body = ctx["body"]
    rng = np.random.default_rng(BOB_SEED)
    p = BOB_SIDE
    strands = []

    def part(u, toward_side):
        # Punkt auf dem Scheitel, ein Hauch zur Seite, zu der die Strähne fällt
        q = part_point(u, BOB_PART) * np.array((p, 1.0, 1.0))
        q[0] += 0.005 * toward_side
        return q

    def direction(q):
        d = np.asarray(q, np.float64) - CRANIUM_C
        return d / np.linalg.norm(d)

    def side_dir(t):
        return np.array((math.sin(math.radians(t)), -math.cos(math.radians(t)), 0.0))

    def z_at(z_hu):
        return head.m(np.array((0.0, 0.0, z_hu)))[2]

    def ends(scale=1.0):
        # alle Spitzen nach innen (runder Bob wie im Foto), verschieden stark; kaum zur Seite
        return scale * rng.uniform(*BOB_ROUND[1]), rng.uniform(-0.003, 0.003)

    def finish_strand(path, out, width, thick, tip=None, tip_width=None, root=0.14, root_width=0.35):
        # dicke Strähnen mit stumpfen, runden Spitzen (nicht fransig)
        v = rng.uniform(0.85, 1.15)
        strands.append(Strand(path, width * v, thick * rng.uniform(0.85, 1.05), out, root=root,
                              tip=rng.uniform(0.10, 0.14) if tip is None else tip,
                              tip_width=rng.uniform(0.50, 0.65) if tip_width is None else tip_width,
                              root_width=root_width, shade=rng.uniform(0.90, 1.0)))

    def beside(t, z_hu, lift):
        # Punkt dicht neben dem Kopf (mit Ohren) in Richtung t auf Höhe z_hu, lift weiter außen (Kopf-Einheiten): bis
        # dorthin folgt das Haar der Kopfform, danach hängt es gerade
        sd = side_dir(t)
        axis = np.array((0.0, head.center[1], z_at(z_hu)))
        hit, ok = S.raycast(head.head, (axis + sd * 0.6)[None], (-sd)[None], tmax=0.6)
        q = (hit[0] if ok[0] else axis + sd * 0.2) + sd * lift * K
        return (q - np.array((0.0, 0.0, head.chin))) / K

    def hang_from(keys, t, lift_free, z_free, z_end, clear_head=0.014, width=BOB_STRAND[0] * K, root_width=0.75,
                  bulge=1.0):
        # Kopf-Schlüssel, dann dicht neben dem Kopf (verschieden tief: kein flaches Brett) nach unten bis z_end, leicht
        # nach außen gewölbt (bulge: Anteil von BOB_ROUND), die Spitzen nach innen (rund)
        keys = keys + [(beside(t, z_free, lift_free + rng.uniform(-0.004, 0.010)), None)]
        curl, lean = ends()
        path, out, _ = hanging_path(head, body, keys, z_at(z_end), clear_head=clear_head, curl=curl, lean=lean,
                                    bulge=BOB_ROUND[0] * bulge * rng.uniform(0.85, 1.15), curl_len=BOB_ROUND[2])
        # am Scheitel schon breit: die Ansätze wachsen zu einer geschlossenen Fläche zusammen (sonst Zacken)
        finish_strand(path, out, width, BOB_STRAND[1] * K, root=0.10, root_width=root_width)

    # Schwung-Seite: vorn im Bogen über die Stirn zur Schläfe und neben dem Gesicht herunter, weiter hinten über den
    # Kopf zur Seite; neben dem Scheitel hoch aufgestellt (Volumen)
    for i, u in enumerate(np.clip(spread(rng, 0.0, 1.0, BOB_SWEEP_N, 0.25), 0.0, 1.0)):
        r = part(u, -1)
        root = (r, 0.011)
        if u < 0.32:
            # tief über die Stirn (Wunsch der Entwicklerin: nicht so viel Stirn frei)
            f = u / 0.32
            d_fore = scalp_dir(-p * (8.0 + 30.0 * f), 13.0 + 24.0 * f)
            d_temple = scalp_dir(-p * (54.0 + 12.0 * f), 12.0 * f)
            # erst ein Stück ansteigen, dann sanft bis zum höchsten Punkt (zu steil zeigten die Strähnen von der
            # Scheitel-Seite ihre breite Seite wie Dachziegel)
            keys = [root, (toward(slerp(direction(r), d_fore, 0.18)), BOB_RISE),
                    (toward(slerp(direction(r), d_fore, 0.55)), BOB_VOLUME * (0.90 + rng.uniform(-0.03, 0.03))),
                    (toward(d_fore), 0.034), (toward(d_temple), BOB_FULL)]
            hang_from(keys, -p * (68.0 + 8.0 * f), BOB_FULL, 0.140, BOB_END - 0.012 + rng.uniform(-0.005, 0.004))
        else:
            # nur bis zur Seite des Hinterkopfs – dahinter liegen die Strähnen aus dem Wirbel (sonst kreuzen sie sich)
            th = 62.0 + 66.0 * (u - 0.32) / 0.68 + rng.uniform(-3.0, 3.0)
            low = th > 118.0
            d_eq = scalp_dir(-p * th, -16.0 if low else 2.0)
            lift = BOB_FULL * (1.0 - 0.15 * low) + rng.uniform(-0.003, 0.004)
            keys = [root, (toward(slerp(direction(r), d_eq, 0.16)), BOB_RISE),
                    (toward(slerp(direction(r), d_eq, 0.50)),
                           BOB_VOLUME * (1.0 - 0.30 * u) * (1.0 + rng.uniform(-0.03, 0.03))),
                    (toward(d_eq), lift)]
            z_end = BOB_END - 0.018 + 0.050 * smoothstep(0.3, 1.0, u) + rng.uniform(-0.005, 0.004)
            hang_from(keys, -p * th, lift, 0.120 if low else 0.150, z_end)
    # Scheitel-Seite vorn: vom Haaransatz an der Schläfe über dem Ohr nach hinten (der Haaransatz sitzt tiefer, die
    # Schläfe ist bedeckt – sonst wirkt die Stirn zu groß)
    for th in spread(rng, 40.0, 76.0, BOB_TEMPLE_N, 0.25):
        d_h = scalp_dir(p * th, 20.0 - 0.30 * (th - 40.0))
        d_over = scalp_dir(p * (th + 30.0), 2.0)
        th_end = p * (104.0 + rng.uniform(-2.0, 2.0))
        keys = [(toward(d_h), 0.011), (toward(slerp(d_h, d_over, 0.35)), BOB_RISE), (toward(d_over), 0.038),
                (toward(scalp_dir(th_end, -10.0)), 0.042)]
        hang_from(keys, th_end, 0.046, 0.110, BOB_END + 0.004 + rng.uniform(-0.005, 0.004), width=0.090 * K,
                  bulge=BOB_BEHIND)
    # Scheitel-Seite: vom Scheitel über dem Ohr nach hinten, hinter dem Ohr gerade herunter (das Ohr bleibt frei)
    for u in np.clip(spread(rng, 0.0, 0.88, BOB_TUCK_N, 0.25), 0.0, 1.0):
        r = part(u, 1)
        # direkt hinter dem Ohr (von vorn sichtbar), die hinteren weiter zum Hinterkopf
        th_end = p * (106.0 + 30.0 * u + rng.uniform(-3.0, 3.0))
        d_over = scalp_dir(p * (70.0 + 30.0 * u), 12.0 - 6.0 * u)
        d_behind = scalp_dir(th_end, -12.0)
        keys = [(r, 0.011), (toward(slerp(direction(r), d_over, 0.14)), BOB_RISE),
                (toward(slerp(direction(r), d_over, 0.40)), 0.044 + rng.uniform(-0.003, 0.003)),
                (toward(d_over), 0.044), (toward(d_behind), 0.046)]
        hang_from(keys, th_end, 0.054 - 0.010 * u, 0.110, BOB_END + 0.004 + rng.uniform(-0.005, 0.004),
                  bulge=BOB_BEHIND * (1.0 - 0.5 * u))
    # hinten: aus dem Wirbel am Ende des Scheitels (Spirale) über den Hinterkopf bis in den Nacken
    dW = direction(part(1.0, 0))
    for psi in spread(rng, -50.0, 50.0, BOB_BACK_N):
        t = 180.0 + psi
        phi_mid, phi_low = 22.0 + rng.uniform(-4.0, 4.0), -24.0 + rng.uniform(-3.0, 3.0)
        lift = 0.036 + rng.uniform(-0.002, 0.003)
        d_mid, d_low = scalp_dir(t, phi_mid), scalp_dir(t, phi_low)
        keys = [(toward(slerp(dW, scalp_dir(t + BOB_SPIRAL, phi_mid), 0.10)), 0.011),
                (toward(slerp(dW, scalp_dir(t + 0.4 * BOB_SPIRAL, phi_mid), 0.45)), 0.75 * lift),
                (toward(d_mid), lift), (toward(d_low), 0.034)]
        hang_from(keys, t, 0.034, 0.110, BOB_END + 0.025 + rng.uniform(-0.005, 0.004))
    # Schwung-Seite: zwei Strähnen der unteren Lage direkt über dem Ohr (es darf nirgends durch eine Lücke schauen)
    for t in (-p * 94.0, -p * 108.0):
        keys = [(toward(scalp_dir(t, 24.0)), 0.012), (toward(scalp_dir(t, 0.0)), 0.024), (beside(t, 0.150, 0.024), None)]
        path, out, _ = hanging_path(head, body, keys, z_at(BOB_END + 0.004), clear_head=0.012, curl=0.020,
                                    bulge=BOB_ROUND[0], curl_len=BOB_ROUND[2])
        finish_strand(path, out, 0.090 * K, 0.034 * K, root=0.25, root_width=0.5)
    # untere Lage: beginnt verdeckt unter den Strähnen darüber, schaut unten verschieden weit hervor
    for t0, t1, n, phi_hi, phi_lo, lift_lo, z_free, z_end in (
            (-p * 66.0, -p * 130.0, 6, 24.0, 0.0, 0.020, 0.150, BOB_END),
            (p * 150.0, p * 214.0, 5, 0.0, -24.0, 0.018, 0.110, BOB_END + 0.025),
            (p * 124.0, p * 150.0, 3, 0.0, -24.0, 0.018, 0.110, BOB_END + 0.006)):
        for t in spread(rng, t0, t1, n, 0.4):
            if rng.random() > BOB_FILL:
                continue
            d_hi, d_lo = scalp_dir(t, phi_hi), scalp_dir(t, phi_lo)
            keys = [(toward(d_hi), 0.012), (toward(d_lo), lift_lo), (beside(t, z_free, lift_lo), None)]
            path, out, _ = hanging_path(head, body, keys, z_at(z_end + rng.uniform(0.006, 0.014)), clear_head=0.012,
                                        curl=0.8 * rng.uniform(*BOB_ROUND[1]), bulge=BOB_ROUND[0],
                                        curl_len=BOB_ROUND[2])
            finish_strand(path, out, 0.080 * K, 0.034 * K, root=0.25, root_width=0.5)
    v_cap, f_cap = cap
    V, F, shade, color, info = assemble(strands, [(v_cap, f_cap, None, 0.85)], lean=True)
    return finish(ctx, V, F, shade, color, info=info)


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
BOW_SIZE = 0.064              # Schleife: halbe Breite (m)
BOW_LIFT = 0.074              # Schleife: Abstand von der Kopfhaut (m) – liegt auf dem zusammengefassten Haar


def half_up(ctx, cap):
    """Halboffen mit Schleife (Übersichtsblatt „half up half down“ und „ribbon“): Mittelscheitel und Vorhang vorn wie
    bei lang gewellt; das Deckhaar läuft fächerförmig vom Scheitel zum Sammelpunkt am Hinterkopf – die vorderen
    Strähnen tief über die Schläfe, die hinteren direkt über den Oberkopf (so kreuzt keine die andere) –, darunter
    vom Haaransatz an der Schläfe über den Ohren nach hinten. Am Sammelpunkt hält es eine Schleife (Knoten, zwei
    gefüllte Schlaufen, zwei Bandenden – feste Farbe), darunter fällt ein Büschel über das offene Haar. Das Haar unter
    der Trennlinie hängt offen und gewellt über Schultern und Rücken (wavy_strand). cap = Haube aus cap_field."""
    from chibi_garments import fixed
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
        path, out, _ = hanging_path(head, b, keys, b.chin - (HALF_TAIL_END - 0.04 * (k % 2)) * b.T, clear_head=0.072,
                                    clear_trunk=0.050)
        start = int(np.argmax(path[:, 2] < head.m(np.array((0.0, 0.0, 0.16)))[2]))
        if 0 < start < len(path) - 3:
            path, out = add_waves(head, path, start, 0.8 * WAVY_AMP, WAVY_LENGTH, 1.3 * k, 0.050)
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
            strands.append(wavy_strand(head, b, keys, d_e, lane, i + (0 if s > 0 else 7), 0.084 * K))
            strands[-1].chain = lane_chain(lane, s)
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
                below = head_radius(scalp_dir(180.0 + s * (6.0 + 11.0 * (1.0 - f)), -8.0), 0.086 + 0.006 * (k % 2))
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
        below = head_radius(scalp_dir(180.0 - 2.5 * math.copysign(1.0, x), -8.0), 0.096)
        keys = [(r, 0.011), (toward(slerp(direction(r), t_dir, 0.45)), 0.026), (toward(t_dir), 0.040), (below, None)]
        tuft(keys, 8 + j)
    # Schleife: Knoten um das Büschel, zwei gefüllte Schlaufen zur Seite, zwei Bandenden – auf dem Haar liegend
    kc, n0 = head.on_scalp(head.m(toward(dT))[None], BOW_LIFT)
    kc, n0 = kc[0], n0[0]
    side = np.cross(np.array((0.0, 0.0, 1.0)), n0)
    side /= np.linalg.norm(side)
    up = np.cross(n0, side)
    up /= np.linalg.norm(up)
    sc = BOW_SIZE / 0.064
    color = fixed(BOW_COLOR)

    def ribbon(pts2d, lift, width, thick, **kw):
        # Band aus Punkten in der Ebene (zur Seite, nach oben) um den Knoten, auf die Kopfform gelegt
        pts = np.array([kc + side * x * sc + up * y * sc for x, y in pts2d])
        path = resample(catmull(pts, STEP * 0.25), STEP * 0.4)
        q, nrm = head.on_scalp(path, lift(np.linspace(0.0, 1.0, len(path))))
        vv, ff, _, _ = sweep(Strand(q, width * sc, thick * sc, nrm, **kw))
        solids.append((vv, ff, color, 0.9))

    for sd in (1.0, -1.0):
        # Schlaufe: am Knoten schmal, außen breit und rund; leicht gewölbt
        ribbon([(sd * x, y) for x, y in ((0.004, 0.001), (0.024, 0.010), (0.044, 0.016), (0.060, 0.012),
                                         (0.068, 0.004))],
               lambda t: BOW_LIFT + 0.004 + 0.006 * np.sin(math.pi * t), 0.044, 0.016, root=0.60, root_width=0.30, tip=0.30,
               tip_width=0.30)
        # Bandende: hängt schräg nach unten, liegt auf dem Büschel, stumpf abgeschnitten
        ribbon([(sd * x, y) for x, y in ((0.004, -0.006), (0.012, -0.030), (0.020, -0.054), (0.027, -0.078))],
               lambda t: BOW_LIFT + 0.004 + 0.028 * smoothstep(0.0, 0.6, t), 0.022, 0.006, root=0.15,
               root_width=0.70, tip=0.06, tip_width=0.85)
    # Knoten: kleines Kissen quer über der Mitte, zuoberst
    ribbon([(-0.014, 0.0), (0.0, 0.001), (0.014, 0.0)], lambda t: BOW_LIFT + 0.008 + 0.0 * t, 0.030, 0.020,
           root=0.35, root_width=0.55, tip=0.35, tip_width=0.55)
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
BUN_TUBE = 0.040              # Dutt: Halbmesser des gedrehten Strangs (dick: der Ring wird fast zur Kugel)
BUN_ROPE = 6                  # Dutt: so viele Strähnen im gedrehten Strang
BUN_TWIST = 1.5               # Dutt: Drehungen des Strangs auf einer Runde
BUN_BASE = 0.030              # Fuß des Dutts über der Kopfhaut (auf dem hochgenommenen Haar)
BUN_NECK = 0.050              # so hoch ist das zusammengefasste Haar zwischen Kopf und Kugel (dort der Haargummi)
BUN_END = 13.0                # die Strähnen vom Kopf enden so weit (Grad) vom Dutt-Mittelpunkt, unter dem Haargummi
BUN_FRONT_N = 6               # je Seite von der Mittellinie vorn (Mittelscheitel) zum Dutt
BUN_LINE_N = 12               # je Seite vom Haaransatz (Schläfe, über dem Ohr, Nacken) zum Dutt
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
              root=0.08, fan=False):
    """Strähne vom Kopf zum Sammelpunkt; am Ende biegt sie nach außen und läuft unter dem Haargummi (neck Meter über dem
    Fuß, tight Kopf-Einheiten von der Achse) zusammengefasst in den Dutt oder Zopf (goal, dort spread_r m von der
    Achse). fan: zum Sammelpunkt hin schmaler, wie der Abstand der Längengrade (sonst durchdringen sich die Nachbarn)."""
    path, out = path_from_keys(head, keys)
    base, axis = knot.base, knot.axis
    p0 = path[-1]
    rad = p0 - base - axis * np.dot(p0 - base, axis)
    rad /= np.linalg.norm(rad)
    ext = np.array([p0 + (path[-1] - path[-3]) * 0.6,
                    base + axis * (0.5 * neck) + rad * tight * K,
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


def scrunchie(knot, center, radius, tube, color, segs=48, sides=10, folds=11.0):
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


def messy_bun(ctx, cap):
    """Messy Bun (Übersichtsblatt „messy bun (loose strands)“, Vorlage mit dem Dutt und dem gedrehten Haargummi):
    vorn ein kurzer Mittelscheitel, alle Haare straff zum Dutt oben am Hinterkopf – jede Strähne auf ihrem eigenen Weg
    (wie Längengrade um den Dutt: so kreuzt keine die andere), einige etwas locker. Der Dutt aus gewickelten Strähnen
    um einen Kern, oben ein Wirbel, zwei lose Schlaufen; am Fuß ein gedrehter Haargummi (feste Farbe). Lose Strähnen:
    je Seite zwei vor dem Ohr, gelockt, bis zum Kinn; zwei kurze im Nacken. cap = Haube aus cap_field."""
    b = ctx["body"]
    head = Head(b, ctx["bodies"]["fat"])
    rng = np.random.default_rng(BUN_SEED)
    strands, solids = [], []
    pole = scalp_dir(*BUN_DIR)
    at, azimuth = polar(pole)
    # Dutt: Fuß auf dem hochgenommenen Haar, Achse senkrecht zur Kopfhaut; die Kugel sitzt über dem Haargummi
    knot = Knot(head, pole, BUN_BASE * K)
    base, axis, e1, e2 = knot.base, knot.axis, knot.e1, knot.e2
    ring_ctr = base + axis * ((BUN_NECK + BUN_TUBE + 0.014) * K)

    def up_strand(keys, root_width=0.55):
        strands.append(into_knot(head, rng, knot, keys, BUN_NECK * K, ring_ctr, 0.35 * (BUN_RING + BUN_TUBE) * K,
                                 0.088 * K, 0.040 * K, root_width))

    for s in (1, -1):
        # vom Haaransatz rundum: auf dem Großkreis zum Dutt (straff, einige etwas locker gewölbt)
        for th in spread(rng, 32.0, 175.0, BUN_LINE_N, 0.25):
            el = float(np.interp(th, [x[0] for x in BUN_HAIRLINE], [x[1] for x in BUN_HAIRLINE]))
            d_r = scalp_dir(s * th, el + 2.0)
            az, dist = azimuth(d_r)
            loose = rng.uniform(0.0, 0.012) if rng.uniform() < 0.35 and el > -15.0 else 0.0
            keys = [(toward(d_r), 0.010)]
            for f, lift in ((0.25, 0.015), (0.5, 0.020 + loose), (0.75, 0.024 + 0.5 * loose)):
                keys.append((toward(at(az, dist + (BUN_END - dist) * f)), lift))
            keys.append((toward(at(az, BUN_END)), 0.028))
            up_strand(keys)
        # vorn von der Mittellinie (Mittelscheitel vom Haaransatz bis zum Oberkopf): erst zur Seite, dann zum Dutt; die
        # vorderen außen herum
        for i, el in enumerate(spread(rng, 30.0, 76.0, BUN_FRONT_N, 0.25)):
            d_r = scalp_dir(0.0, el)
            r = CRANIUM_C + d_r * 0.25
            r = r + np.array((0.006 * s, 0.0, 0.0))
            _, dist = azimuth(d_r)
            az_t = s * (4.0 + 20.0 * smoothstep(azimuth(scalp_dir(0.0, 76.0))[1], azimuth(scalp_dir(0.0, 30.0))[1], dist))
            w_dir = at(az_t, 0.8 * dist)
            e_dir = at(az_t, BUN_END)
            c = 2.0 * w_dir - 0.5 * (d_r + e_dir)
            keys = [(r, 0.011)]
            for t, lift in zip((0.2, 0.4, 0.6, 0.8, 1.0), (0.020, 0.022, 0.024, 0.026, 0.028)):
                q = (1.0 - t) ** 2 * d_r + 2.0 * t * (1.0 - t) * c + t ** 2 * e_dir
                keys.append((toward(q / np.linalg.norm(q)), lift))
            up_strand(keys, root_width=0.75)
        # lose Strähnen vor dem Ohr: hängen gelockt bis zum Kinn (flache Seite nach vorn)
        for j, (th, el, z_end) in enumerate(((52.0, 17.0, 0.03), (70.0, 6.0, -0.01))):
            d_r = scalp_dir(s * (th + rng.uniform(-3.0, 3.0)), el + 8.0)     # Wurzel unter den hochgenommenen Haaren
            keys = [(toward(d_r), 0.008), (toward(scalp_dir(s * (th + 4.0), el - 4.0)), 0.020),
                    (head_radius(scalp_dir(s * (th + 8.0), el - 24.0), 0.026), None)]
            face = (0.35 * s, -1.0, 0.0)
            path, out, _ = hanging_path(head, b, keys, b.chin + z_end * K, clear_head=0.010, face=face)
            start = int(np.argmax(path[:, 2] < head.m(np.array((0.0, 0.0, 0.18)))[2]))
            if 0 < start < len(path) - 3:
                path, out = add_waves(head, path, start, 0.013, 0.070, 1.7 * j + (0.8 if s > 0 else 0.0), 0.012)
            out = turn_flat(path, out, face, below_face(head, path))
            strands.append(Strand(path, 0.032 * K * rng.uniform(0.9, 1.1), 0.026 * K, out, root=0.10, tip=0.25,
                                  tip_width=0.45, shade=rng.uniform(0.9, 1.0)))
        # lose Strähne im Nacken: kurz, mit kleiner Locke
        d_r = scalp_dir(s * 160.0, -56.0)
        keys = [(toward(d_r), 0.011), (head_radius(scalp_dir(s * 162.0, -70.0), 0.020), None)]
        path, out, _ = hanging_path(head, b, keys, head.m(toward(d_r))[2] - 0.07, clear_head=0.010, curl=0.010)
        strands.append(Strand(path, 0.040 * K, 0.026 * K, out, root=0.10, tip=0.30, tip_width=0.45,
                              shade=rng.uniform(0.9, 1.0)))
    rope, core = rope_ring(rng, knot, ring_ctr, BUN_RING, BUN_TUBE, BUN_ROPE, BUN_TWIST, 0.070 * K, 0.046 * K)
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
    solids.append(scrunchie(knot, base + axis * (0.62 * BUN_NECK * K), 0.062 * K, 0.018 * K, SCRUNCHIE_COLOR))
    v_cap, f_cap = cap
    solids.append((v_cap, f_cap, None, 0.85))
    V, F, shade, color, info = assemble(strands, solids, lean=True)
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
    solids.append(scrunchie(knot, knot.base + knot.axis * (0.6 * MAN_NECK * K), 0.046 * K, 0.010 * K, MAN_TIE, folds=0.0))
    v_cap, f_cap = cap
    solids.append((v_cap, f_cap, None, 0.85))
    V, F, shade, color, info = assemble(strands, solids, lean=True)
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
PIG_HAIRLINE = ((8.0, 31.0), (28.0, 25.0), (42.0, 16.0), (49.0, 4.0), (54.0, -8.0), (64.0, -16.0), (82.0, -15.0),
                (95.0, -12.0), (104.0, -30.0), (114.0, -46.0), (135.0, -56.0), (160.0, -61.0), (180.0, -63.0))
PIG_SEED = 31
PIG_BOW = (0.80, 0.56, 0.27)  # Schleifen: warmes Ocker (Herbstfarben der Vorlagen)


def bow(center, n, up, size, color):
    """Schleife aus Stoff, frei im Raum: Knoten, zwei gefüllte Schlaufen, zwei Bandenden (size = halbe Breite in m);
    n zeigt vom Haar weg, up nach oben. Liefert feste Teile."""
    from chibi_garments import fixed
    n = n / np.linalg.norm(n)
    up = up - n * up.dot(n)
    up /= np.linalg.norm(up)
    side = np.cross(up, n)
    sc = size / 0.064
    parts = []

    def ribbon(pts, width, thick, **kw):
        q = np.array([center + (side * x + up * y + n * z) * sc for x, y, z in pts])
        path = resample(catmull(q, STEP * 0.25), STEP * 0.4)
        vv, ff, _, _ = sweep(Strand(path, width * sc, thick * sc, np.tile(n, (len(path), 1)), **kw), lean=True)
        parts.append((vv, ff, fixed(color), 0.9))

    for sd in (1.0, -1.0):
        ribbon([(sd * x, y, z) for x, y, z in ((0.004, 0.001, 0.002), (0.024, 0.012, 0.010), (0.044, 0.020, 0.010),
                                               (0.060, 0.017, 0.004), (0.068, 0.008, -0.004))],
               0.046, 0.018, root=0.60, root_width=0.30, tip=0.30, tip_width=0.30)
        ribbon([(sd * x, y, z) for x, y, z in ((0.004, -0.006, 0.002), (0.014, -0.028, 0.006), (0.024, -0.050, 0.004),
                                               (0.033, -0.070, 0.000))],
               0.024, 0.007, root=0.15, root_width=0.70, tip=0.06, tip_width=0.85)
    ribbon([(-0.014, 0.0, 0.009), (0.0, 0.001, 0.012), (0.014, 0.0, 0.009)], 0.030, 0.020, root=0.35, root_width=0.55,
           tip=0.35, tip_width=0.55)
    return parts


def pigtails(ctx, cap):
    """Zwei seitliche Zöpfchen mit Schleifen (Vorlage: Mädchen im Herbstlaub): Mittelscheitel von der Stirn bis in den
    Nacken, jede Hälfte läuft wie Längengrade zum Zopfansatz seitlich über und hinter dem Ohr; vorn ein kurzer Vorhang
    über die Stirnecken. Aus dem Haargummi fällt ein voller Zopf in weichem Bogen nach außen und hängt gewellt bis knapp
    über die Schulter (hängt ganz am Kopf, stößt nicht an die Arme). cap = Haube aus cap_field."""
    b = ctx["body"]
    head = Head(b, ctx["bodies"]["fat"])
    rng = np.random.default_rng(PIG_SEED)
    strands, solids, chains = [], [], {}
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
        for th in np.concatenate([(12.0, 27.0, 40.0, 46.0, 50.0, 55.0, 66.0), spread(rng, 108.0, 183.0, PIG_LINE_N - 6, 0.2)]):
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
        solids.append(scrunchie(knot, knot.base + knot.axis * (0.75 * PIG_NECK * K), 0.046 * K, 0.016 * K, PIG_BOW, segs=40, sides=8, folds=9.0))
        n_bow = np.array((0.55 * s, -0.80, 0.30))
        n_bow /= np.linalg.norm(n_bow)
        solids.extend(bow(knot.base + knot.axis * (1.1 * PIG_NECK * K) + n_bow * 0.056 * K, n_bow,
                          np.array((0.20 * s, 0.0, 1.0)), 0.066, PIG_BOW))
    v_cap, f_cap = cap
    solids.append((v_cap, f_cap, None, 0.85))
    V, F, shade, color, info = assemble(strands, solids, lean=True)
    return finish(ctx, V, F, shade, color, on_chest=False, info=info, chains=chains)


# ---------------------------------------------------------------------------------------------
# Kurzhaar (hair_short, Männer, seit Schritt 4d-4 aus Strähnen)
# ---------------------------------------------------------------------------------------------

SHORT_WHORL = (166.0, 56.0)   # Wirbel am Hinterkopf, etwas neben der Mitte (Richtung wie scalp_dir)
SHORT_SWEEP = -1              # das Haar vorn fällt schräg zu dieser Seite (-1 = rechte Seite der Figur)
# Kante rundum (Winkel, Höhe in Grad), an der die Spitzen enden: Schläfe, Kotelette vor dem Ohr, über dem Ohr, dahinter,
# Nacken
SHORT_EDGE = ((44.0, 14.0), (50.0, 4.0), (58.0, -8.0), (68.0, -17.0), (78.0, -21.0), (87.0, -11.0), (98.0, -12.0),
              (106.0, -30.0), (116.0, -44.0), (135.0, -52.0), (160.0, -56.0), (180.0, -57.0))
# Kante des Deckhaars: wo seine Spitzen enden (Winkel zur Schwung-Seite hin positiv, Höhe in Grad)
SHORT_TOP = ((-180.0, -28.0), (-120.0, -14.0), (-95.0, 4.0), (-62.0, 6.0), (-45.0, 18.0), (-15.0, 18.0), (10.0, 14.0),
             (35.0, 8.0), (52.0, 2.0), (64.0, 1.0), (95.0, 4.0), (120.0, -14.0), (180.0, -28.0))
SHORT_TOP_N = 25              # Strähnen rund um den Wirbel
SHORT_UNDER_N = 11            # dazu vorn und an den Seiten eine Lage darunter, die etwas weiter vorschaut
SHORT_BEND = 26.0             # so weit (Grad um den Wirbel) schwingt das Haar vorn zur Seite
SHORT_SEED = 41


def short(ctx, cap):
    """Kurzhaar der Männer (Vorlagen: Männer-Outfits – volles, lockeres Deckhaar, kurze Seiten): alles wächst aus dem Wirbel
    am Hinterkopf. Drei Lagen wie Dachziegel: unten kurz und anliegend (Koteletten, um die Ohren, Nacken), darüber eine
    zweite, oben das längere Deckhaar – gleichmäßig rund um den Wirbel verteilt; vorn schwingen alle gemeinsam zur Seite und
    fallen mit Volumen schräg in die Stirn, verschieden lang. cap = Haube aus cap_field."""
    b = ctx["body"]
    head = Head(b, ctx["bodies"]["fat"])
    rng = np.random.default_rng(SHORT_SEED)
    strands = []
    dW = scalp_dir(*SHORT_WHORL)
    q = SHORT_SWEEP

    def lay(dirs, lifts, width, thick, tip, tip_width, root_width=0.6, root=0.12, whorl=False):
        path, out = path_from_keys(head, [(toward(d), lift) for d, lift in zip(dirs, lifts)])
        v = rng.uniform(0.86, 1.14)
        fan = fan_width(head, path, dW, 0.30) if whorl else 1.0      # am Wirbel schmal, dann breiter
        strands.append(Strand(path, width * K * v * fan, thick * K * rng.uniform(0.9, 1.08), out, root=root, tip=tip,
                              tip_width=tip_width * rng.uniform(0.85, 1.15) if v > 0.95 else 1,
                              root_width=root_width, shade=rng.uniform(0.88, 1.0), round_tip=True))

    at, _ = polar(dW)

    def from_whorl(az, start, longer, lift_k, width):
        # Strähne im Winkel az um den Wirbel bis zur Kante des Deckhaars (longer Grad weiter); vorn zur Seite geschwungen
        front = float(smoothstep(110.0, 45.0, abs(az)))
        swing = q * SHORT_BEND * float(smoothstep(155.0, 25.0, abs(az)))     # nach hinten allmählich weniger (keine Lücke)

        def along(dist):
            return at(az + swing * float(smoothstep(35.0, 115.0, dist)), dist)

        end = start + 20.0
        stop = rng.uniform(-4.0, 4.0) - longer
        while end < 150.0:
            d = along(end)
            th = math.degrees(math.atan2(d[0], -d[1])) * q
            if math.degrees(math.asin(d[2])) < np.interp(th, [x[0] for x in SHORT_TOP], [x[1] for x in SHORT_TOP]) + stop:
                break
            end += 1.0
        vol = 0.036 + 0.014 * front
        f = np.array((0.0, 0.15, 0.38, 0.62, 0.84, 1.0))
        lifts = np.array((0.011, 0.75 * vol, vol, vol, 0.70 * vol, 0.018)) * np.array((1.0, *(lift_k,) * 4, 1.0))
        lay([along(start + (end - start) * x) for x in f], lifts, width, 0.048, tip=0.36, tip_width=0.12, whorl=True,
            root_width=0.8)

    for s in (1, -1):
        # untere Lage: kurz, anliegend (Schläfe, Kotelette, um das Ohr, Nacken)
        for th in np.concatenate([spread(rng, 49.0, 100.0, 8, 0.2), spread(rng, 107.0, 176.0, 9, 0.2)]):
            el = hairline(SHORT_EDGE, th) + rng.uniform(-1.0, 2.0)
            d1 = scalp_dir(s * th, el)
            # an den Seiten schräg wie das Deckhaar darüber (nach vorn bzw. auf der Schwung-Seite nach hinten): kein Gitter
            d0 = scalp_dir(s * (th - s * q * 13.0 * float(smoothstep(112.0, 92.0, th))), el + 40.0)
            lay((d0, slerp(d0, d1, 0.5), d1), (0.008, 0.018, 0.010), 0.074, 0.032, tip=0.50, tip_width=0.10)
    # Lage unter dem Deckhaar vorn und an den Seiten, dann das Deckhaar rundum (abwechselnd höher wie Dachziegel)
    for az in spread(rng, -112.0, 112.0, SHORT_UNDER_N, 0.25):
        from_whorl(az, 40.0, 4.0, 0.72, 0.108)
    for i in range(SHORT_TOP_N):
        az = (i + rng.uniform(-0.25, 0.25)) * 360.0 / SHORT_TOP_N - 180.0
        from_whorl(az, 3.0, 0.0, 1.0 + 0.14 * (i % 2), 0.124)
    v_cap, f_cap = cap
    V, F, shade, color, info = assemble(strands, [(v_cap, f_cap, None, 0.85)], lean=True)
    return finish(ctx, V, F, shade, color, info=info)


def finish(ctx, V, F, shade, color, ties=(), on_chest=True, info=None, chains=None):
    """Strähnen zu einer Oberfläche verschmelzen (chibi_hair_merge, mit info aus assemble), Verschattung
    (Strahlen gegen Frisur und Körper), Gewichte und die Angaben für build_chibi.piece_object.
    Gewichte ohne chains: oben Kopf, unten die Brust (lange Haare liegen auf; mit on_chest=False hängt alles am Kopf).
    Mit chains (Ketten aus Feder-Knochen, siehe chibi_hair_rig – seit dem 11.12.2026 für lange Haare, Zöpfe und
    Pferdeschwänze): oben Kopf, die frei hängenden Strähnen an ihrer Kette; dazu die neuen Knochen ("rig") und alle Namen
    ("names")."""
    b = ctx["body"]
    names = ctx["names"]
    part = None
    if info is not None:
        import chibi_hair_merge as M
        V, F, shade, color, _, part = M.merge(V, F, color, info, b.parts["head"])
    n = vertex_normals(V, F)
    body = (ctx["P"]["Basis"], ctx["faces"])
    ao = bvh_ao(V, F, n, extra=[body])
    out = {"P": {"Basis": V}, "faces": F, "ao": np.clip(shade * (0.62 + 0.38 * ao), 0.45, 1.0), "height": V[:, 2],
           "color": color}
    if chains and part is not None:
        import chibi_hair_rig as RG
        W, all_names, bones, extras = RG.rig(ctx, V, F, part, info["strands"], info["solids"], chains, names, M.blur,
                                             on_chest=on_chest)
        out.update(W=W, names=all_names, rig={"bones": bones, "extras": extras})
        return out
    W = np.zeros((len(V), len(names)))
    chest = smoothstep(b.chin - 0.02, b.chin - 0.13, V[:, 2]) * float(on_chest)
    W[:, names.index("Head")] = 1.0 - chest
    W[:, names.index("UpperChest")] = chest
    out["W"] = W
    return out
