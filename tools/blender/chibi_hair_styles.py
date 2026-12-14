"""Frisuren aus geordneten Haarflächen (seit dem 14.12.2026, Wunsch der Entwicklerin: das Kurzhaar der Männer neu und je
Geschlecht vier weitere Frisuren).

Gebaut wie der Bob (chibi_hair.Sheet, sheet_hair): Das Haar ist eine einzige gebogene Fläche, die Strähnen sind Streifen darin –
Nachbarn teilen sich ihre Grenze, darum kreuzt keine eine andere, und es gibt keine Schuppen und keine Löcher. Kurze Haare wachsen
rundum aus dem Wirbel am Hinterkopf (closed) und liegen überall am Kopf an (hug). Wo Haare in echt verschieden lang geschnitten
sind (kurze Seiten, langes Deckhaar), liegen zwei solche Flächen übereinander.
Nur die Locken sind einzelne gewickelte Haarbänder, die zum Schluss verschmelzen (ribbon, melt).

Winkel hier immer wie chibi_hair.scalp_dir: 0 = vorn, 90 = linke Seite der Figur (+x), 180 = hinten, 270 = rechte Seite; Höhe in Grad
über der Waagerechten durch die Schädelmitte. Die Ohren sitzen bei 90 bis 102 Grad, Höhe -20 bis -38. lift in Kopf-Einheiten.
"""

import math

import numpy as np

import chibi_hair as H

LIFT_TS = (0.0, 0.12, 0.35, 0.65, 0.88, 1.0)     # an diesen Stellen der Strähne stehen die lift-Werte der Leitlinien
WHORL_START = 0.6                                # so nah (Grad) am Wirbel beginnen die Strähnen


def angles(d):
    """Richtungen → [(Winkel, Höhe in Grad)]."""
    d = np.asarray(d, np.float64)
    d = d / np.linalg.norm(d, axis=-1, keepdims=True)
    return list(zip(np.degrees(np.arctan2(d[:, 0], -d[:, 1])), np.degrees(np.arcsin(np.clip(d[:, 2], -1.0, 1.0)))))


def even(line, steps=120):
    """Richtungen gleichmäßig entlang des Wegs verteilt."""
    line = np.asarray(line, np.float64)
    seg = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    want = np.linspace(0.0, seg[-1], steps + 1)
    return np.stack([np.interp(want, seg, line[:, k]) for k in range(3)], axis=1)


def way(points, steps=120):
    """Leitlinie durch Wegpunkte (Winkel, Höhe) – ein weicher Bogen über den Kopf."""
    return angles(even(H.catmull([H.scalp_dir(*p) for p in points], 0.02), steps))


def lifts(values, steps=120):
    """lift entlang einer Leitlinie (Werte an den Stellen LIFT_TS)."""
    return H.spline_weights(LIFT_TS, np.linspace(0.0, 1.0, steps + 1)) @ np.array(values)


def on_skull(head, theta, el, lift):
    """Punkt (m) auf dem Schädel in Richtung (Winkel, Höhe), um lift größer; unter der breitesten Stelle senkrecht darunter."""
    d = H.scalp_dir(theta, el)
    flat = math.hypot(d[0] / (0.204 + lift), d[1] / (0.184 + lift))
    return head.m(H.CRANIUM_C + d / math.hypot(flat, max(d[2], 0.0) / (0.178 + lift)))


def trail(head, on_head, free=(), steps=120, soft=6, over=0.0):
    """Linie (Punkte in m) für frei hängendes Haar (Sheet.through): erst über den Kopf – on_head = [(Winkel, Höhe, lift)] –, dann
    frei nach unten – free = [(Winkel, Höhe über dem Kinn in Kopf-Einheiten, lift)]. Überall gleich dicht, der Übergang weich.
    over = so weit (Kopf-Einheiten, + = nach links) liegt der Ansatz jenseits des Scheitels: die beiden Seiten greifen dort
    ineinander, kein Spalt."""
    keys = np.array([(*H.scalp_dir(a, e), li) for a, e, li in on_head])
    keys[0, 0] += over / 0.2
    line = [on_skull(head, *angles(k[None, :3])[0], k[3]) for k in H.catmull(keys, 0.04)]
    for theta, z, lift in free:
        p = on_skull(head, theta, 0.0, lift)
        p[2] = head.m(np.array((0.0, 0.0, z)))[2]
        line.append(p)
    line = H.resample(H.catmull(np.array(line), 0.01), 0.008)
    for _ in range(soft * soft):
        line[1:-1] = 0.25 * line[:-2] + 0.5 * line[1:-1] + 0.25 * line[2:]
    return even(line, steps)


def over_body(head, b, clear):
    """Funktion für Sheet.through: Haare, die über die Schultern reichen, halten clear Meter Abstand zu Hals und Rumpf – wo er im Weg
    ist, rutschen sie waagerecht zur Seite und hängen darunter gerade weiter (nie wieder enger)."""
    def shape(P):
        P = P.copy()
        shift = np.zeros((P.shape[0], 2))
        for j in range(P.shape[1]):
            p = P[:, j].copy()
            p[:, :2] += shift
            if p[:, 2].min() < b.chin:
                for _ in range(6):
                    d = head.trunk.eval_points(p) - clear
                    out = p[:, :2] - np.array((0.0, 0.02))
                    out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-6)
                    move = out * np.clip(-d, 0.0, 0.01)[:, None] * 1.2
                    p[:, :2] += move
                    shift += move
            P[:, j] = p
        for _ in range(40):     # die Verschiebung läuft weich aus
            P[:, 1:-1] = 0.25 * P[:, :-2] + 0.5 * P[:, 1:-1] + 0.25 * P[:, 2:]
        return P
    return shape


class Tail(H.Sheet):
    """Pferdeschwanz: ein voller, rundum geschlossener Haarstrang um eine Mittellinie (Punkte in m). wide, deep = halbe Breite und
    halbe Tiefe (m) an den Stellen at (0 = Haargummi, 1 = Spitze); s läuft einmal um ihn herum (0 = außen, vom Kopf weg)."""

    def __init__(self, head, axis, at, wide, deep, side=(1.0, 0.0, 0.0), steps=120):
        self.head = head
        line = even(H.resample(H.catmull(np.array(axis), 0.005), 0.005), steps)
        t = np.linspace(0.0, 1.0, steps + 1)
        go = np.gradient(line, axis=0)
        go /= np.linalg.norm(go, axis=1, keepdims=True)
        x = np.asarray(side) - go * (go @ np.asarray(side))[:, None]
        x /= np.linalg.norm(x, axis=1, keepdims=True)
        y = np.cross(x, go)
        y *= np.sign((y[len(y) // 2] @ np.array((0.0, 1.0, 0.0))))      # nach hinten = vom Kopf weg
        self.line = line
        self.t_steps = steps
        self.grid_s = np.linspace(-8.0, 368.0, self.STEPS + 1)
        a = np.radians(self.grid_s)[:, None, None]
        w = (H.spline_weights(at, t) @ np.array(wide))[None, :, None]
        d = (H.spline_weights(at, t) @ np.array(deep))[None, :, None]
        self.P = line[None] + np.cos(a) * d * y[None] + np.sin(a) * w * x[None]
        self._measure()
        self.radius = np.maximum(np.linalg.norm(self.P - line[None], axis=-1, keepdims=True), 1e-5)
        self.N = (self.P - line[None]) / self.radius

    def thickness(self, p, s, t, least, most):
        """Fast bis zur Mitte: der Strang ist voll, nicht hohl."""
        return 0.86 * self._read(s, t, self.radius)[0][..., 0]


def from_whorl(pole, tip, bend, begin=0.25, knee=None, slant=0.0, steps=120, start=WHORL_START):
    """Leitlinie vom Wirbel pole (Winkel, Höhe) zur Spitze tip: gerade wie ein Längengrad um den Wirbel, dann (ab dem Anteil
    begin der Strecke) um bend Grad zur Seite geschwungen. knee = ab dieser Höhe fällt das Haar einfach herunter (alle
    nebeneinander – sonst kreuzten sich die Strähnen vor und hinter dem Ohr); slant = es fällt dabei so weit (Grad) schräg."""
    at, azimuth = H.polar(H.scalp_dir(*pole))
    low = knee is not None and tip[1] < knee
    az, dist = azimuth(H.scalp_dir(tip[0] - slant, knee) if low else H.scalp_dir(*tip))
    f = np.linspace(0.0, 1.0, 60)
    line = [at(az - bend * (1.0 - float(H.smoothstep(begin, 1.0, x))), start + (dist - start) * x) for x in f]
    if low:
        line += [H.scalp_dir(tip[0] - slant * (1.0 - x), knee + (tip[1] - knee) * x) for x in f[1:]]
    line = np.array(even(line, steps))
    for _ in range(60 if low else 0):      # der Übergang ein runder Bogen
        line[1:-1] = 0.25 * line[:-2] + 0.5 * line[1:-1] + 0.25 * line[2:]
    return angles(even(line, steps))


def even_places(sheet, a, b, n, t=0.85):
    """n + 1 Stellen von a bis b, an den Spitzen (t) überall gleich weit (in m) auseinander."""
    s = np.linspace(a, b, 400)
    p, _ = sheet.at(s, np.full_like(s, t))
    arc = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    return np.interp(np.linspace(0.0, arc[-1], n + 1), arc, s)


def around(rng, sheet, n, jitter=0.25, fine=0.6):
    """n Strähnen rund um den Wirbel, verschieden breit, in manchen eine feine Linie, die erst unterwegs beginnt oder vorher
    ausläuft: Rillen für sheet_hair (closed)."""
    edges = even_places(sheet, 0.0, 360.0, n)
    edges[1:-1] += rng.uniform(-jitter, jitter, n - 1) * np.minimum(np.diff(edges)[:-1], np.diff(edges)[1:])
    return grooves(rng, list(edges), fine)[:-1]


def across(rng, sheet, a, b, n, jitter=0.25, fine=0.6):
    """n Strähnen nebeneinander von a bis b (die Ränder der Fläche)."""
    edges = even_places(sheet, a, b, n)
    edges[1:-1] += rng.uniform(-jitter, jitter, n - 1) * np.minimum(np.diff(edges)[:-1], np.diff(edges)[1:])
    return grooves(rng, list(edges), fine)


def grooves(rng, edges, fine=0.6):
    """Rillen an den Stellen edges, dazwischen (mit der Wahrscheinlichkeit fine) feine Linien."""
    out = []
    for a, b in zip(edges[:-1], edges[1:]):
        out.append((a, 1.0, 0.0, 1.0))
        if rng.random() < fine:
            early = rng.random() < 0.5
            out.append((a + (b - a) * rng.uniform(0.38, 0.62), rng.uniform(0.5, 0.75), 0.10 if early else rng.uniform(0.35, 0.5),
                        rng.uniform(0.55, 0.7) if early else 1.0))
    out.append((edges[-1], 1.0, 0.0, 1.0))
    return out


def table(rows, s, period=None):
    """Werte einer Tabelle [(Stelle, Wert …)] an der Stelle s, weich dazwischen (period = im Kreis)."""
    x = np.array([r[0] for r in rows], np.float64)
    y = np.array([r[1:] for r in rows], np.float64)
    if period:
        x = np.concatenate([x - period, x, x + period])
        y = np.tile(y, (3, 1))
    return (H.spline_weights(x, [s]) @ y)[0]


class Lane:
    """Teil einer Frisur, der an einer Kette aus Feder-Knochen schwingt (chibi_hair_rig)."""

    def __init__(self, chain, path):
        self.chain, self.path = chain, path


def uncovered(V, F, others, deep=0.005):
    """Maske der Flächen, die nicht mit allen drei Ecken und der Mitte tiefer als deep (m) in einer der anderen Haarflächen
    others = [(Ecken, Dreiecke)] stecken (die sieht man nie – weniger Dreiecke im Spiel)."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    hidden = np.zeros(len(F), bool)
    centers = V[F].mean(axis=1)
    for v, f in others:
        tree = BVHTree.FromPolygons([tuple(p) for p in v], [tuple(int(i) for i in q) for q in f])

        def inside(points):
            found = np.zeros(len(points), bool)
            for i, p in enumerate(points):
                spot, normal, _, _ = tree.find_nearest(Vector(p), 0.06)
                if spot is not None:
                    # wirklich darunter (nicht nur schräg neben einer Kante)
                    away = Vector(p) - spot
                    found[i] = away.dot(normal) < -max(deep, 0.8 * away.length)
            return found
        hidden |= inside(V)[F].all(axis=1) & inside(centers)
    return ~hidden


def put_on(ctx, layers, solids=(), on_chest=True):
    """Haarflächen und feste Teile zu einer Frisur zusammensetzen; was tief im Kopf liegt, entfällt. layers = [(Ecken, Dreiecke,
    Schatten)] oder [(…, Ketten)] mit Ketten = [(Name, Mittellinie ab dem Ansatz der Kette (m))]: die Ecken schwingen an der
    nächsten davon. solids = [(Ecken, Vierecke, Farbe, Schatten)] wie in chibi_hair.assemble (Haargummis, Schleifen)."""
    import chibi_hair_merge as M
    from chibi_garments import outward
    V, F, shade, color, part, lanes, chains, n = [], [], [], [], [], [], {}, 0
    shown = [uncovered(v, f, [(o[0], o[1]) for o in layers if o[0] is not v]) for v, f, *_ in layers]
    for (v, f, sh, *swing), seen in zip(layers, shown):
        f = f[seen]
        owner = np.full(len(v), -1)
        for name, line in (swing[0] if swing else ()):
            chains[name] = {"line": line}
            lanes.append(Lane(name, line))
        if swing:
            mine = list(range(len(lanes) - len(swing[0]), len(lanes)))
            far = np.stack([np.linalg.norm(v[:, None, :] - lanes[i].path[None, ::4], axis=2).min(axis=1) for i in mine], axis=1)
            owner = np.array(mine)[far.argmin(axis=1)]
        V.append(v)
        F.append(f + n)
        shade.append(sh)
        color.append(np.ones((len(v), 4)))
        part.append(owner)
        n += len(v)
    for i, (v, f, col, sh) in enumerate(solids):
        V.append(v)
        F.append(M.triangles(outward(v, f)) + n)
        shade.append(np.full(len(v), sh) / M.BRIGHTNESS)
        color.append(np.tile(np.asarray(col, np.float64), (len(v), 1)))
        part.append(np.full(len(v), len(lanes) + i))
        n += len(v)
    V, F, shade, color, part = (np.concatenate(x) for x in (V, F, shade, color, part))
    F = H.head_free(ctx["body"].parts["head_shell"], V, F)
    V, F, used = M.drop_faces(V, F, np.ones(len(F), bool))
    print(f"  Haarflächen: {len(layers)}, {len(F)} Dreiecke")
    return H.finish(ctx, V, F, M.BRIGHTNESS * shade[used], color[used], on_chest=on_chest, chains=chains,
                    lanes=(part[used], lanes, len(solids)))


# ---------------------------------------------------------------------------------------------
# Kurzes Haar rund um den Wirbel (Grundlage aller kurzen Frisuren)
# ---------------------------------------------------------------------------------------------

# Haaransatz an der linken Seite: (Winkel, Höhe der Spitzen) – Schläfe, Kotelette vor dem Ohr, im Bogen um das Ohr, Nacken
SIDE_EDGE = ((0.0, 34.0), (24.0, 31.0), (38.0, 20.0), (48.0, 6.0), (57.0, -7.0), (67.0, -17.0), (77.0, -21.0), (85.0, -18.0),
             (93.0, -13.5), (101.0, -15.0), (109.0, -29.0), (118.0, -44.0), (130.0, -53.0), (150.0, -59.0), (180.0, -61.0))


def mirrored(rows):
    """Tabelle der linken Seite [(Winkel, …)] auch für die rechte (360 - Winkel)."""
    return list(rows) + [(360.0 - r[0], *r[1:]) for r in rows[::-1] if 0.0 < r[0] < 180.0]


def short_base(ctx, head, rng, pole, edge=SIDE_EDGE, crown=0.026, side=0.015, tip=0.008, bend=0.0, n=22, tip_thick=0.010,
               **shape):
    """Kurzes, anliegendes Haar vom Wirbel pole rundum bis zum Haaransatz: hinten in einem Zug bis in den Nacken, an den Seiten
    über und um die Ohren. Vorn endet es weit oben (dort liegt das Deckhaar darüber). lift: crown am Oberkopf, side an den Seiten,
    tip an den Spitzen; bend = so weit (Grad) fallen die Strähnen an den Seiten schräg nach vorn."""
    guides = []
    for th, el in mirrored(edge):
        forward = bend * float(H.smoothstep(170.0, 120.0, min(th, 360.0 - th))) * (1.0 if th < 180.0 else -1.0)
        guides.append((th, from_whorl(pole, (th, el), 0.0, knee=2.0, slant=-forward), lifts((crown * 0.6, crown, crown, side * 1.15, side * 0.9, tip))))
    sheet = H.Sheet(head, guides, -1, closed=True, hug=True)
    return H.sheet_hair(head, sheet, around(rng, sheet, n, fine=0.45), rng, closed=True, **{**dict(
        thick=(0.012, 0.034), tip=tip_thick, notch=(0.004, 0.010), point=0.30, web=0.3, groove=(0.0055, 0.5), round=0.016,
        fine=(0.0025, 0.008), mesh=0.0085, columns=(6, 8), rows=30, uneven=0.05, lift=(-0.0012, 0.0012), sway=(0.3, 1.2)), **shape})


# ---------------------------------------------------------------------------------------------
# Kurzhaar (hair_short, Männer)
# ---------------------------------------------------------------------------------------------

SHORT_WHORL = (166.0, 56.0)    # Wirbel am Hinterkopf, etwas neben der Mitte
SHORT_SEED = 41
# Deckhaar vorn und an den Seiten, über dem kurzen Haar: (Winkel der Spitze, Höhe der Spitze, Schwung, lift an LIFT_TS)
SHORT_TOP = (
    (-112.0, 4.0, -10.0, 0.016, 0.026, 0.026, 0.020, 0.016, 0.012),
    (-84.0, -3.0, -14.0, 0.017, 0.036, 0.042, 0.036, 0.026, 0.016),
    (-58.0, -8.0, -20.0, 0.017, 0.040, 0.048, 0.046, 0.036, 0.020),
    (-32.0, -1.0, -26.0, 0.017, 0.042, 0.052, 0.054, 0.044, 0.024),
    (-8.0, 5.0, -28.0, 0.017, 0.042, 0.054, 0.056, 0.046, 0.026),
    (18.0, 11.0, -28.0, 0.017, 0.042, 0.052, 0.052, 0.042, 0.024),
    (42.0, 10.0, -24.0, 0.017, 0.040, 0.048, 0.046, 0.036, 0.020),
    (64.0, 1.0, -20.0, 0.017, 0.038, 0.044, 0.040, 0.030, 0.016),
    (90.0, 2.0, -14.0, 0.017, 0.034, 0.038, 0.032, 0.024, 0.014),
    (116.0, 2.0, -8.0, 0.016, 0.026, 0.026, 0.020, 0.016, 0.012),
)


def short(ctx, cap):
    """Kurzhaar der Männer (Vorlagen: Männer-Outfits – volles, lockeres Deckhaar, kurze Seiten): alles wächst aus dem Wirbel am
    Hinterkopf; hinten läuft es in einem Zug in den kurzen Nacken, vorn schwingt das längere Deckhaar schräg über die Stirn zur
    rechten Seite."""
    head = H.Head(ctx["body"], ctx["bodies"]["fat"])
    rng = np.random.default_rng(SHORT_SEED)
    base = short_base(ctx, head, rng, SHORT_WHORL, bend=8.0)
    guides = [(r[0], from_whorl(SHORT_WHORL, (r[0], r[1]), r[2]), lifts(r[3:])) for r in SHORT_TOP]
    sheet = H.Sheet(head, guides, -1, hug=True, margin=1.0)
    top = H.sheet_hair(head, sheet, across(rng, sheet, -112.0, 116.0, 11, jitter=0.34), rng, thick=(0.016, 0.046),
                       tip=[(-112.0, 0.012), (-60.0, 0.018), (0.0, 0.026), (60.0, 0.018), (116.0, 0.012)],
                       notch=(0.005, 0.012), point=0.42, web=0.2, uneven=0.08, lift=(-0.004, 0.004), sway=(1.0, 3.0))
    return put_on(ctx, [base, top])


# ---------------------------------------------------------------------------------------------
# Seitenscheitel (hair_side_part, Männer)
# ---------------------------------------------------------------------------------------------

PART_SEED = 43
# Scheitel: (u, (Winkel, Höhe)) vom Haaransatz vorn links bis zum Wirbel
PART_LINE = ((0.0, 33.0, 24.0), (0.3, 40.0, 41.0), (0.6, 52.0, 59.0), (0.85, 100.0, 70.0), (1.0, 152.0, 60.0))
# Deckhaar vom Scheitel hinüber zur rechten Seite, von vorn nach hinten: (Stelle, Ansatz u, Wegpunkte, lift)
PART_OVER = (
    (0.0, 0.0, ((12.0, 23.0), (-12.0, 17.5), (-34.0, 8.0), (-52.0, -4.0)), (0.012, 0.030, 0.038, 0.034, 0.026, 0.016)),
    (1.0, 0.10, ((8.0, 37.0), (-22.0, 31.0), (-48.0, 17.0), (-66.0, -1.0)), (0.012, 0.040, 0.054, 0.048, 0.034, 0.018)),
    (2.0, 0.30, ((10.0, 55.0), (-38.0, 47.0), (-68.0, 24.0), (-82.0, 0.0)), (0.012, 0.040, 0.052, 0.046, 0.032, 0.017)),
    (3.0, 0.52, ((10.0, 72.0), (-70.0, 62.0), (-94.0, 32.0), (-102.0, 2.0)), (0.012, 0.036, 0.046, 0.040, 0.027, 0.015)),
    (4.0, 0.74, ((160.0, 84.0), (-122.0, 62.0), (-122.0, 33.0), (-122.0, 4.0)), (0.013, 0.032, 0.038, 0.032, 0.022, 0.013)),
    (5.0, 0.90, ((-178.0, 66.0), (-156.0, 50.0), (-148.0, 22.0), (-146.0, -6.0)), (0.016, 0.028, 0.030, 0.025, 0.019, 0.013)),
    (6.0, 0.985, ((168.0, 50.0), (176.0, 36.0), (180.0, 12.0), (-179.0, -12.0)), (0.018, 0.024, 0.025, 0.021, 0.017, 0.013)),
)
# … und das schmale Stück auf der linken Seite des Scheitels hinunter zur Schläfe und über das Ohr
PART_DOWN = (
    (0.0, 0.02, ((42.0, 18.0), (48.0, 10.0), (53.0, 1.0)), (0.011, 0.018, 0.022, 0.021, 0.017, 0.012)),
    (1.0, 0.28, ((52.0, 33.0), (62.0, 18.0), (69.0, 1.0)), (0.011, 0.023, 0.029, 0.026, 0.020, 0.013)),
    (2.0, 0.52, ((66.0, 47.0), (80.0, 26.0), (87.0, 3.0)), (0.011, 0.024, 0.030, 0.026, 0.020, 0.013)),
    (3.0, 0.76, ((94.0, 54.0), (103.0, 30.0), (107.0, 4.0)), (0.012, 0.023, 0.028, 0.023, 0.018, 0.013)),
    (4.0, 0.93, ((138.0, 50.0), (134.0, 26.0), (132.0, -3.0)), (0.016, 0.023, 0.025, 0.021, 0.017, 0.013)),
    (5.0, 0.985, ((158.0, 46.0), (158.0, 22.0), (158.0, -9.0)), (0.018, 0.023, 0.024, 0.021, 0.017, 0.013)),
)


def part_spot(u):
    """Punkt (Winkel, Höhe) auf dem Scheitel."""
    d = H.spline_weights([r[0] for r in PART_LINE], [u]) @ np.array([H.scalp_dir(*r[1:]) for r in PART_LINE])
    return angles(d)[0]


def side_part(ctx, cap):
    """Ordentlich gekämmter Seitenscheitel: links ein Scheitel vom Haaransatz zum Wirbel, von dort läuft das Deckhaar mit etwas Höhe
    über der Stirn zur rechten Seite, auf der linken glatt hinunter; Seiten und Nacken kurz."""
    head = H.Head(ctx["body"], ctx["bodies"]["fat"])
    rng = np.random.default_rng(PART_SEED)
    layers = [short_base(ctx, head, rng, PART_LINE[-1][1:], crown=0.016)]
    for rows, n, over in ((PART_OVER, 10, -0.004), (PART_DOWN, 6, 0.004)):
        guides = []
        for s, u, points, lift in rows:
            # die beiden Seiten greifen am Scheitel ineinander (kein Spalt)
            d = H.scalp_dir(*part_spot(u)) + np.array((-over, 0.0, 0.0))
            guides.append((s, way([angles(d[None])[0], *points]), lifts(lift)))
        sheet = H.Sheet(head, guides, -1, hug=True, margin=0.05)
        layers.append(H.sheet_hair(head, sheet, across(rng, sheet, rows[0][0], rows[-1][0], n), rng, thick=(0.014, 0.044), tip=0.013,
                                   notch=(0.005, 0.012), point=0.26, web=0.3, uneven=0.05, lift=(-0.0025, 0.0025), sway=(0.01, 0.05)))
    return put_on(ctx, layers)


# ---------------------------------------------------------------------------------------------
# Tolle (hair_quiff, Männer)
# ---------------------------------------------------------------------------------------------

QUIFF_WHORL = (176.0, 52.0)
QUIFF_SEED = 47
# Deckhaar vom Haaransatz über der Stirn hoch und (etwas schräg nach rechts) nach hinten, von der linken Schläfe zur rechten:
# (Stelle, Wegpunkte, lift)
QUIFF = (
    (0.0, ((51.0, 9.0), (66.0, 22.0), (90.0, 23.0), (112.0, 6.0), (122.0, -20.0), (122.0, -46.0)), (0.008, 0.020, 0.027, 0.023, 0.018, 0.010)),
    (1.0, ((39.0, 19.0), (48.0, 40.0), (78.0, 52.0), (122.0, 34.0), (138.0, -8.0), (138.0, -54.0)), (0.009, 0.044, 0.050, 0.035, 0.023, 0.011)),
    (2.0, ((20.0, 25.0), (20.0, 50.0), (38.0, 74.0), (148.0, 50.0), (158.0, -4.0), (158.0, -58.0)), (0.009, 0.066, 0.066, 0.039, 0.025, 0.012)),
    (3.0, ((0.0, 24.0), (-6.0, 50.0), (-22.0, 77.0), (-178.0, 52.0), (180.0, -4.0), (180.0, -59.0)), (0.009, 0.072, 0.070, 0.040, 0.025, 0.012)),
    (4.0, ((-20.0, 23.0), (-32.0, 48.0), (-66.0, 68.0), (-148.0, 48.0), (-159.0, -4.0), (-159.0, -58.0)), (0.009, 0.064, 0.064, 0.038, 0.025, 0.012)),
    (5.0, ((-38.0, 17.0), (-54.0, 36.0), (-86.0, 46.0), (-124.0, 30.0), (-139.0, -8.0), (-139.0, -54.0)), (0.009, 0.041, 0.047, 0.034, 0.023, 0.011)),
    (6.0, ((-51.0, 8.0), (-67.0, 20.0), (-92.0, 20.0), (-113.0, 4.0), (-123.0, -20.0), (-123.0, -46.0)), (0.008, 0.020, 0.026, 0.023, 0.018, 0.010)),
)


def quiff(ctx, cap):
    """Tolle: Das Deckhaar steigt vom Haaransatz über der Stirn in einem vollen Bogen hoch und ist in einem Zug nach hinten bis in den
    Nacken gekämmt; die Seiten sind kurz und liegen an."""
    head = H.Head(ctx["body"], ctx["bodies"]["fat"])
    rng = np.random.default_rng(QUIFF_SEED)
    base = short_base(ctx, head, rng, QUIFF_WHORL, crown=0.015, side=0.013)
    guides = [(s, way(points), lifts(lift)) for s, points, lift in QUIFF]
    sheet = H.Sheet(head, guides, -1, hug=True, margin=0.05)
    top = H.sheet_hair(head, sheet, across(rng, sheet, 0.0, 6.0, 10), rng, thick=(0.012, 0.050), tip=0.012, notch=(0.005, 0.012),
                       point=0.30, web=0.3, uneven=0.03, lift=(-0.0025, 0.0025), sway=(0.02, 0.08), flat=(0.35, 0.08), rows=46)
    return put_on(ctx, [base, top])


# ---------------------------------------------------------------------------------------------
# Pixie (hair_pixie, Frauen)
# ---------------------------------------------------------------------------------------------

PIXIE_WHORL = (170.0, 58.0)
PIXIE_SEED = 53
# Haaransatz mit längeren, weichen Spitzen vor dem Ohr und im Nacken
PIXIE_EDGE = ((0.0, 34.0), (24.0, 31.0), (38.0, 18.0), (48.0, -2.0), (58.0, -20.0), (68.0, -33.0), (77.0, -37.0), (85.0, -25.0),
              (93.0, -17.0), (101.0, -20.0), (109.0, -38.0), (118.0, -53.0), (130.0, -60.0), (150.0, -64.0), (180.0, -65.0))
PIXIE_TOP = (
    (-124.0, -16.0, -6.0, 0.020, 0.036, 0.040, 0.036, 0.026, 0.016),
    (-96.0, -13.0, -12.0, 0.020, 0.042, 0.048, 0.044, 0.032, 0.017),
    (-68.0, -24.0, -20.0, 0.020, 0.044, 0.052, 0.048, 0.034, 0.016),
    (-46.0, -20.0, -28.0, 0.020, 0.046, 0.056, 0.053, 0.038, 0.017),
    (-24.0, -6.0, -33.0, 0.020, 0.046, 0.057, 0.056, 0.041, 0.019),
    (2.0, 6.0, -34.0, 0.020, 0.046, 0.056, 0.053, 0.040, 0.020),
    (28.0, 13.0, -30.0, 0.020, 0.044, 0.052, 0.047, 0.035, 0.018),
    (52.0, 0.0, -22.0, 0.020, 0.042, 0.048, 0.042, 0.030, 0.016),
    (90.0, -10.0, -12.0, 0.020, 0.040, 0.046, 0.040, 0.029, 0.016),
    (124.0, -16.0, -6.0, 0.020, 0.036, 0.040, 0.036, 0.026, 0.016),
)


def pixie(ctx, cap):
    """Pixie: kurz und weich gestuft, ein langer, schräger Pony von links nach rechts bis an die Braue, spitze Strähnen vor den Ohren
    und im Nacken."""
    head = H.Head(ctx["body"], ctx["bodies"]["fat"])
    rng = np.random.default_rng(PIXIE_SEED)
    base = short_base(ctx, head, rng, PIXIE_WHORL, PIXIE_EDGE, crown=0.036, side=0.023, tip=0.018, bend=8.0, n=22, point=0.6,
                      tip_thick=0.012, columns=(6, 12), mesh=0.0070)
    guides = [(r[0], from_whorl(PIXIE_WHORL, (r[0], r[1]), r[2]), lifts(r[3:])) for r in PIXIE_TOP]
    sheet = H.Sheet(head, guides, -1, hug=True, margin=1.0)
    top = H.sheet_hair(head, sheet, across(rng, sheet, -124.0, 124.0, 12, jitter=0.32), rng, thick=(0.016, 0.046),
                       tip=[(-124.0, 0.012), (-60.0, 0.016), (0.0, 0.022), (60.0, 0.016), (124.0, 0.012)],
                       notch=(0.005, 0.012), columns=(6, 8), point=0.5, web=0.2, uneven=0.07, lift=(-0.0035, 0.0035), sway=(1.0, 2.6))
    return put_on(ctx, [base, top])


# ---------------------------------------------------------------------------------------------
# Mittellang, hinter die Ohren gestrichen (hair_medium, Männer)
# ---------------------------------------------------------------------------------------------

MEDIUM_SEED = 59
# Leitlinien von der Kante hinter dem linken Ohr über den Hinterkopf bis hinter das rechte: (Winkel der Spitze, Weg über den Kopf
# (Winkel, Höhe, lift) ab dem Scheitel, dann frei (Winkel, Höhe über dem Kinn, lift) – unter dem Hinterkopf legt es sich in den
# Nacken, die Spitzen schwingen nach außen)
MEDIUM = (
    (110.0, ((15.0, 27.0, 0.013), (28.0, 22.5, 0.030), (45.0, 12.0, 0.035), (62.0, 1.0, 0.034), (78.0, -6.5, 0.031), (91.0, -11.5, 0.029)),
     ((104.0, 0.165, 0.026), (113.0, 0.110, 0.008), (121.0, 0.062, -0.012), (126.0, 0.028, -0.010))),
    (127.0, ((19.0, 42.0, 0.011), (40.0, 42.0, 0.042), (70.0, 28.0, 0.042), (97.0, 10.0, 0.034)),
     ((116.0, 0.190, 0.028), (126.0, 0.120, 0.008), (134.0, 0.060, -0.020), (139.0, 0.006, -0.016))),
    (146.0, ((27.0, 62.0, 0.012), (66.0, 56.0, 0.044), (105.0, 34.0, 0.042), (128.0, 12.0, 0.035)),
     ((138.0, 0.190, 0.028), (146.0, 0.120, 0.006), (152.0, 0.055, -0.026), (156.0, -0.012, -0.022))),
    (164.0, ((72.0, 79.0, 0.013), (120.0, 62.0, 0.040), (146.0, 36.0, 0.041), (157.0, 12.0, 0.035)),
     ((162.0, 0.190, 0.028), (165.0, 0.120, 0.006), (168.0, 0.050, -0.028), (170.0, -0.022, -0.024))),
    (181.0, ((172.0, 66.0, 0.016), (178.0, 52.0, 0.036), (180.0, 32.0, 0.040), (181.0, 12.0, 0.035)),
     ((181.0, 0.190, 0.028), (181.0, 0.120, 0.006), (181.0, 0.050, -0.028), (181.0, -0.024, -0.024))),
    (198.0, ((78.0, 80.0, 0.013), (-116.0, 66.0, 0.040), (-142.0, 38.0, 0.042), (-154.0, 12.0, 0.036)),
     ((-160.0, 0.190, 0.029), (-163.0, 0.120, 0.006), (-166.0, 0.050, -0.028), (-168.0, -0.022, -0.024))),
    (216.0, ((26.0, 63.0, 0.012), (-46.0, 65.0, 0.047), (-97.0, 38.0, 0.045), (-123.0, 12.0, 0.037)),
     ((-136.0, 0.190, 0.029), (-144.0, 0.120, 0.007), (-150.0, 0.055, -0.025), (-154.0, -0.012, -0.021))),
    (234.0, ((18.0, 43.0, 0.011), (-20.0, 46.0, 0.048), (-60.0, 32.0, 0.047), (-93.0, 11.0, 0.036)),
     ((-113.0, 0.190, 0.029), (-124.0, 0.120, 0.009), (-132.0, 0.060, -0.019), (-137.0, 0.006, -0.015))),
    (252.0, ((14.0, 28.0, 0.013), (-9.0, 24.0, 0.036), (-32.0, 14.0, 0.040), (-55.0, 2.0, 0.036), (-75.0, -6.0, 0.032), (-90.0, -11.5, 0.029)),
     ((-103.0, 0.165, 0.026), (-112.0, 0.110, 0.009), (-119.0, 0.062, -0.011), (-124.0, 0.028, -0.009))),
)


def medium(ctx, cap):
    """Mittellanges Haar, hinter die Ohren gestrichen: ein lockerer Scheitel links neben der Mitte, beide Seiten laufen mit etwas
    Fülle über die Schläfen und über den Ohren nach hinten; dahinter legt sich das Haar in den Nacken, die Spitzen schwingen über
    dem Kragen leicht nach außen."""
    head = H.Head(ctx["body"], ctx["bodies"]["fat"])
    rng = np.random.default_rng(MEDIUM_SEED)
    sheet = H.Sheet.through(head, [(s, trail(head, up, down, over=0.007 * np.sign(s - 181.0) * (abs(s - 181.0) > 30.0))) for s, up, down in MEDIUM])
    hair = H.sheet_hair(head, sheet, across(rng, sheet, 110.0, 252.0, 13), rng, tip=0.015, thick=(0.014, 0.036), point=0.40, web=0.3,
                        notch=(0.005, 0.012), uneven=0.07, lift=(-0.003, 0.003), sway=(0.8, 2.6))
    return put_on(ctx, [hair])


# ---------------------------------------------------------------------------------------------
# Lang und glatt mit Pony (hair_long_straight, Frauen)
# ---------------------------------------------------------------------------------------------

STRAIGHT_SEED = 61
STRAIGHT_FRONT, STRAIGHT_BACK = -0.205, -0.290     # so tief hängt es vorn und hinten (Kopf-Einheiten unter dem Kinn)
STRAIGHT_CLEAR = 0.046                             # so weit (m) bleibt die Außenseite vom Rumpf weg (Haar 3 cm dick, 1,5 cm Luft)
# Vorn je Seite vor der Schulter, vom Scheitel neben dem Pony herunter (linke Seite; rechts gespiegelt)
STRAIGHT_SIDE = (
    (54.0, ((4.0, 66.0, 0.012), (27.0, 52.0, 0.032), (45.0, 30.0, 0.036), (56.0, 8.0, 0.034)),
     ((60.0, 0.170, 0.033), (60.0, 0.080, 0.032), (57.0, -0.020, 0.032), (53.0, -0.110, 0.033), (51.0, STRAIGHT_FRONT, 0.032))),
    (70.0, ((0.0, 74.0, 0.013), (44.0, 58.0, 0.040), (65.0, 32.0, 0.044), (73.0, 8.0, 0.042)),
     ((75.0, 0.170, 0.041), (75.0, 0.080, 0.040), (69.0, -0.020, 0.040), (62.0, -0.110, 0.040), (59.0, STRAIGHT_FRONT, 0.038))),
    (87.0, ((-6.0, 82.0, 0.013), (66.0, 66.0, 0.042), (84.0, 36.0, 0.046), (90.0, 8.0, 0.044)),
     ((91.0, 0.170, 0.043), (91.5, 0.080, 0.042), (84.0, -0.010, 0.042), (72.0, -0.110, 0.041), (67.0, STRAIGHT_FRONT + 0.010, 0.039))),
)
# Hinten hinter den Schultern, linke Hälfte bis zur Mitte (rechts gespiegelt)
STRAIGHT_REAR = (
    (85.0, ((-6.0, 82.0, 0.011), (64.0, 66.0, 0.038), (82.0, 36.0, 0.042), (88.0, 8.0, 0.041)),
     ((89.5, 0.170, 0.040), (91.0, 0.080, 0.039), (101.0, -0.010, 0.039), (115.0, -0.110, 0.038), (118.0, STRAIGHT_BACK + 0.030, 0.036))),
    (108.0, ((90.0, 89.6, 0.013), (98.0, 64.0, 0.042), (110.0, 34.0, 0.045), (113.0, 8.0, 0.043)),
     ((114.0, 0.170, 0.042), (116.0, 0.080, 0.041), (122.0, -0.010, 0.040), (130.0, -0.110, 0.039), (132.0, STRAIGHT_BACK + 0.014, 0.037))),
    (140.0, ((174.0, 84.0, 0.014), (146.0, 62.0, 0.042), (143.0, 34.0, 0.044), (143.0, 8.0, 0.042)),
     ((143.0, 0.170, 0.041), (144.0, 0.080, 0.040), (147.0, -0.020, 0.039), (150.0, -0.110, 0.038), (150.0, STRAIGHT_BACK + 0.004, 0.036))),
    (180.0, ((180.0, 78.0, 0.016), (180.0, 60.0, 0.040), (180.0, 34.0, 0.043), (180.0, 8.0, 0.041)),
     ((180.0, 0.170, 0.040), (180.0, 0.080, 0.039), (180.0, -0.020, 0.038), (180.0, -0.110, 0.037), (180.0, STRAIGHT_BACK, 0.036))),
)
# Pony: (Winkel der Spitze, Ansatz, Höhe der Spitze) – er beginnt oben am Scheitel und deckt dessen vorderes Ende
STRAIGHT_FRINGE = ((-57.0, (-62.0, 72.0), -14.0), (-40.0, (-40.0, 78.0), -5.0), (-20.0, (-20.0, 82.0), 0.0), (0.0, (0.0, 84.0), 1.5),
                   (20.0, (20.0, 82.0), 0.0), (40.0, (40.0, 78.0), -5.0), (57.0, (62.0, 72.0), -14.0))


def flipped(keys):
    """Wegpunkte der linken Seite auf die rechte gespiegelt."""
    return tuple((-k[0], *k[1:]) for k in keys)


def middle(sheet, a, b, z):
    """Mittlere Linie der Fläche zwischen den Stellen a und b, ab der Höhe z (m) – für eine Kette aus Feder-Knochen."""
    import chibi_hair_rig as RG
    s = np.linspace(a, b, 9)[:, None] * np.ones((1, 121))
    return RG.below(sheet.at(s, np.linspace(0.0, 1.0, 121)[None] * np.ones((9, 1)))[0].mean(axis=0), z)


def long_straight(ctx, cap):
    """Lang und glatt mit Pony: Mittelscheitel, vorn fällt je Seite eine breite Bahn vor der Schulter auf die Brust, hinten hängt
    das Haar glatt über den Rücken; darüber ein voller Pony bis an die Brauen. Schwingt an fünf Ketten."""
    b = ctx["body"]
    head = H.Head(b, ctx["bodies"]["fat"])
    rng = np.random.default_rng(STRAIGHT_SEED)
    over = over_body(head, b, STRAIGHT_CLEAR)
    look = dict(tip=0.020, thick=(0.014, 0.031), tip_from=0.85, point=0.16, web=0.6, notch=(0.006, 0.012), uneven=0.035, rows=46, mesh=0.0105,
                lift=(-0.0025, 0.0025))
    root = b.chin - 0.005
    rear = [(s, trail(head, up, down)) for s, up, down in STRAIGHT_REAR]
    rear += [(360.0 - s, trail(head, flipped(up), flipped(down))) for s, up, down in STRAIGHT_REAR[-2::-1]]
    sheet = H.Sheet.through(head, rear, margin=1.0, shape=over)
    layers = [(*H.sheet_hair(head, sheet, across(rng, sheet, 85.0, 275.0, 13), rng, **look),
               [(name, middle(sheet, lo, hi, root)) for name, lo, hi in (("BL", 92.0, 140.0), ("B", 150.0, 210.0), ("BR", 220.0, 268.0))])]
    for side, name in ((1.0, "L"), (-1.0, "R")):
        lines = [(side * s, trail(head, up if side > 0 else flipped(up), down if side > 0 else flipped(down)))
                 for s, up, down in STRAIGHT_SIDE][::int(side)]
        sheet = H.Sheet.through(head, lines, margin=0.5, shape=over)
        lo, hi = lines[0][0], lines[-1][0]
        layers.append((*H.sheet_hair(head, sheet, across(rng, sheet, lo, hi, 4), rng, **look), [(name, middle(sheet, lo, hi, root))]))
    guides = [(s, way([start, (s, 0.62 * start[1]), (s, 0.26 * start[1]), (s, el)]),
               lifts((0.016, 0.034, 0.046, 0.044, 0.036, 0.022))) for s, start, el in STRAIGHT_FRINGE]
    sheet = H.Sheet(head, guides, -1, hug=True, margin=1.0)
    layers.append(H.sheet_hair(head, sheet, across(rng, sheet, -57.0, 57.0, 8), rng, tip=0.018, thick=(0.014, 0.040), point=0.14, web=0.4,
                               notch=(0.007, 0.013), uneven=0.035, lift=(-0.002, 0.002), sway=(0.3, 1.2)))
    return put_on(ctx, layers)


# ---------------------------------------------------------------------------------------------
# Hoher Pferdeschwanz (hair_ponytail, Frauen)
# ---------------------------------------------------------------------------------------------

PONY_POLE = (180.0, 42.0)     # hier sitzt der Haargummi (Winkel, Höhe)
PONY_SEED = 67
PONY_TIE = 0.036              # so hoch (Kopf-Einheiten) über der Kopfhaut
PONY_COLOR = (0.60, 0.30, 0.28)   # Haargummi: warmes Altrosa-Rot
# Haaransatz, von dem alles nach hinten oben zusammenläuft (linke Seite)
PONY_LINE = ((0.0, 27.0), (20.0, 26.0), (36.0, 20.0), (48.0, 10.0), (56.0, 0.0), (66.0, -8.0), (78.0, -12.0), (90.0, -14.0), (99.0, -19.0),
             (106.0, -32.0), (116.0, -47.0), (132.0, -56.0), (156.0, -61.0), (180.0, -63.0))
# Pony: vom Scheitel links über die Stirn zur rechten Schläfe und vor dem Ohr herunter: (Stelle, Weg über den Kopf, frei)
PONY_SWEEP = (
    (0.0, ((17.0, 34.0, 0.016), (4.0, 24.0, 0.036), (-15.0, 13.0, 0.039), (-35.0, 1.0, 0.036)),
     ((-50.0, 0.190, 0.032), (-58.0, 0.140, 0.030), (-62.0, 0.098, 0.022))),
    (1.0, ((18.0, 43.0, 0.018), (-4.0, 36.0, 0.044), (-32.0, 23.0, 0.046), (-52.0, 7.0, 0.041)),
     ((-62.0, 0.190, 0.036), (-67.0, 0.130, 0.033), (-69.0, 0.072, 0.024))),
    (2.0, ((19.0, 51.0, 0.020), (-14.0, 48.0, 0.044), (-48.0, 33.0, 0.045), (-66.0, 12.0, 0.040)),
     ((-73.0, 0.190, 0.036), (-76.0, 0.140, 0.033), (-77.0, 0.096, 0.025))),
)
PONY_WISP = (
    (0.0, ((19.0, 34.0, 0.016), (31.0, 25.0, 0.032), (45.0, 13.0, 0.036), (55.0, 1.0, 0.034)),
     ((61.0, 0.190, 0.032), (65.0, 0.140, 0.030), (66.0, 0.090, 0.022))),
    (1.0, ((21.0, 46.0, 0.020), (44.0, 36.0, 0.040), (62.0, 20.0, 0.041), (70.0, 4.0, 0.038)),
     ((74.0, 0.190, 0.035), (76.0, 0.145, 0.032), (77.0, 0.105, 0.024))),
)


def ponytail(ctx, cap):
    """Hoher Pferdeschwanz (Vorlage: Frisuren-Skizzen der Entwicklerin): vom Haaransatz rundum glatt nach hinten oben gekämmt, dort
    ein Haargummi aus Stoff und ein voller Pferdeschwanz, der im Bogen auf den Rücken fällt und schwingt; vorn ein schräger Pony und
    je Seite eine Strähne vor dem Ohr."""
    b = ctx["body"]
    head = H.Head(b, ctx["bodies"]["fat"])
    rng = np.random.default_rng(PONY_SEED)
    guides = [(th, from_whorl(PONY_POLE, (th, el), 0.0, knee=-4.0, start=5.0)[::-1], lifts((0.006, 0.020, 0.028, 0.029, 0.027, 0.026)))
              for th, el in mirrored(PONY_LINE)]
    sheet = H.Sheet(head, guides, -1, closed=True, hug=True)
    edges = even_places(sheet, 0.0, 360.0, 22, t=0.05)
    edges[1:-1] += rng.uniform(-1.5, 1.5, 21)
    layers = [H.sheet_hair(head, sheet, grooves(rng, list(edges), 0.4)[:-1], rng, closed=True, thick=(0.012, 0.036), tip=0.016, point=0.0,
                           notch=(0.0, 0.01), uneven=0.0, lift=(-0.0015, 0.0015), sway=(0.2, 0.8), flat=(0.5, 0.10), groove=(0.007, 0.5), rows=28, mesh=0.0105, hem=2)]
    for rows, n in ((PONY_SWEEP, 4), (PONY_WISP, 2)):
        lines = [(s, trail(head, up, down)) for s, up, down in rows]
        sheet = H.Sheet.through(head, lines, margin=0.05)
        layers.append(H.sheet_hair(head, sheet, across(rng, sheet, rows[0][0], rows[-1][0], n), rng, tip=0.014, thick=(0.012, 0.032),
                                   point=0.5, web=0.2, columns=(6, 8), notch=(0.005, 0.012), uneven=0.10, lift=(-0.002, 0.002), sway=(0.01, 0.05)))
    # der Pferdeschwanz: aus dem Haargummi nach hinten oben und in einem Bogen herunter
    knot = H.Knot(head, H.scalp_dir(*PONY_POLE), 0.020 * H.K)
    tie = knot.base + knot.axis * ((PONY_TIE - 0.020) * H.K)
    axis = [knot.base, tie, tie + np.array((0.0, 0.050, 0.030)) * H.K, tie + np.array((0.0, 0.112, 0.010)) * H.K,
            tie + np.array((0.004, 0.150, -0.070)) * H.K, tie + np.array((0.008, 0.156, -0.170)) * H.K,
            tie + np.array((0.004, 0.142, -0.270)) * H.K, tie + np.array((-0.004, 0.134, -0.360)) * H.K]
    tail = Tail(head, axis, (0.0, 0.06, 0.16, 0.36, 0.62, 0.86, 1.0), np.array((0.030, 0.030, 0.052, 0.082, 0.078, 0.052, 0.022)) * H.K,
                np.array((0.030, 0.030, 0.044, 0.058, 0.054, 0.038, 0.018)) * H.K)
    edges = np.linspace(0.0, 360.0, 10) + np.concatenate([[0.0], rng.uniform(-9.0, 9.0, 8), [0.0]])
    v, f, shade = H.sheet_hair(head, tail, grooves(rng, list(edges), 0.8)[:-1], rng, closed=True, point=0.8, notch=(0.006, 0.010), web=0.0,
                               uneven=0.16, rows=42, columns=(5, 6), lift=(-0.003, 0.003), sway=(3.0, 9.0), groove=(0.012, 0.6), tip_from=2.0, flat=(0.5, 0.1))
    layers.append((v, f, shade, [("T", tail.line[8:])]))
    band = H.scrunchie(knot, tie, 0.031 * H.K, 0.013 * H.K, PONY_COLOR, segs=48, sides=10, folds=9.0)
    return put_on(ctx, layers, [band], on_chest=False)


# ---------------------------------------------------------------------------------------------
# Locken: Lockenkopf (hair_curly, Frauen) und kurze Locken (hair_curls, Männer)
# ---------------------------------------------------------------------------------------------

def ribbon(rng, line, out, size, pitch, width, thick, start, split=2, left=0.5):
    """Eine Korkenzieherlocke: ein breites Haarband, das sich um die Mittellinie line (Punkte in m) wickelt. out = Richtung vom Kopf
    weg je Punkt; size = Halbmesser der Wicklung (m) und pitch = so weit (m) kommt sie je Umdrehung voran; width = Breite des Bands
    (m, am Ansatz und in der Locke), thick = seine Dicke. start = (ab hier, voll ab hier; Anteile der Länge): davor liegt das Haar
    glatt an, dann beginnt es sich zu drehen. Das Band besteht aus split Strähnen nebeneinander (feine Rillen); left = Anteil der
    links herum gedrehten Locken. Liefert Strähnen."""
    n = max(int(np.linalg.norm(np.diff(line, axis=0), axis=1).sum() / 0.002), 20)
    f0 = np.linspace(0.0, 1.0, len(line))
    f = np.linspace(0.0, 1.0, n)
    line, out = (np.stack([np.interp(f, f0, v[:, k]) for k in range(3)], axis=1) for v in (line, out))
    go = np.gradient(line, axis=0)
    go /= np.linalg.norm(go, axis=1, keepdims=True)
    out = out - go * np.einsum("ij,ij->i", go, out)[:, None]
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    side = np.cross(go, out)
    along = np.linalg.norm(np.diff(line, axis=0, prepend=line[:1]), axis=1)
    on = H.smoothstep(start[0], start[1], f)
    hand = -1.0 if rng.random() < left else 1.0
    ph = hand * 2.0 * math.pi * np.cumsum(along * on) / pitch
    r = size * on * (1.0 - 0.30 * H.smoothstep(0.75, 1.0, f))
    radial = out * np.cos(ph)[:, None] + side * np.sin(ph)[:, None]
    path = line + (radial - out * (1.0 - on)[:, None]) * r[:, None]
    tangent = np.gradient(path, axis=0)
    tangent /= np.linalg.norm(tangent, axis=1, keepdims=True)
    across_it = np.cross(tangent, radial)
    across_it /= np.linalg.norm(across_it, axis=1, keepdims=True)
    wide = width[0] + (width[1] - width[0]) * on
    strands, tone = [], rng.uniform(0.90, 1.0)
    for i in range(split):
        x = (i + 0.5) / split - 0.5
        p = path + across_it * (wide * x * 0.94)[:, None]
        seg = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
        want = np.linspace(0.0, seg[-1] * rng.uniform(0.965, 1.0), max(int(seg[-1] / 0.005), 8))
        q, o, w = (np.stack([np.interp(want, seg, v[:, k]) for k in range(v.shape[1])], axis=1) for v in (p, radial, wide[:, None]))
        o /= np.linalg.norm(o, axis=1, keepdims=True)
        strands.append(H.Strand(q, w[:, 0] * 1.16 / split, thick, o, root=0.06, tip=0.10, tip_width=0.72, root_width=0.75,
                                shade=tone * rng.uniform(0.97, 1.0), round_tip=True))
    return strands


def seen_from_outside(V, F, solids=(), rays=48, far=0.5):
    """Maske der Flächen, die man von außen irgendwie sehen kann: Von jeder gehen rays Strahlen in alle Richtungen vor ihr; kommt
    keiner an den Haaren (und den Körpern solids = [(Ecken, Flächen)]) vorbei, liegt sie im Innern einer Locke."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    points, polys = [tuple(p) for p in V], [tuple(int(i) for i in q) for q in F]
    for v, f in solids:
        polys += [tuple(int(i) + len(points) for i in q) for q in f]
        points += [tuple(p) for p in v]
    tree = BVHTree.FromPolygons(points, polys)
    i = np.arange(rays) + 0.5
    up, turn = 1.0 - 2.0 * i / rays, math.pi * (1.0 + 5.0 ** 0.5) * i
    flat = np.sqrt(1.0 - up * up)
    ways = np.stack([flat * np.cos(turn), flat * np.sin(turn), up], axis=1)
    n = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    seen = np.zeros(len(F), bool)
    for k, (c, up_k) in enumerate(zip(V[F].mean(axis=1), n)):
        start, front = Vector(c + up_k * 0.0006), ways @ up_k
        for j in np.argsort(-front):
            if front[j] < 0.05:
                break
            if tree.ray_cast(start, Vector(ways[j]), far)[0] is None:
                seen[k] = True
                break
    return seen


def melt(ctx, strands, solids=(), target=26000):
    """Strähnen zu einer Oberfläche aus etwa target Dreiecken verschmelzen (chibi_hair_merge) – als Lage für put_on. Was im Innern
    der Locken liegt, fällt weg, bevor vereinfacht wird: So bleiben die Dreiecke für die runden Ränder, die man sieht."""
    import chibi_hair_merge as M
    V, F, _, color, info = H.assemble(strands, solids)
    V, F, shade, _, _, _ = M.merge(V, F, color, info, ctx["body"].parts["head_shell"], target=4 * target)
    seen = seen_from_outside(V, F)
    # (ein Ring Nachbarn bleibt mit stehen, damit am Rand nie ein Loch aufgeht)
    near = np.zeros(len(V), bool)
    near[F[seen]] = True
    lv, lf, used = M.drop_faces(V, F, near[F].any(axis=1))
    print(f"  Locken: {len(lf)} von {len(F)} Dreiecken sind von außen zu sehen → {target}")
    dv, df = M.decimate(lv, lf, target)
    return dv, df, shade[used][M.nearest(lv, dv)] / M.BRIGHTNESS


CURLY_SEED = 71
# Leitlinien vom tiefen Seitenscheitel (links) herunter, von der Strähne vor dem linken Ohr über hinten bis vor das rechte: (Winkel
# der Spitze, Weg über den Kopf, frei) – wie beim Bob, mit mehr Fülle
CURLY = (
    (64.0, ((24.0, 30.0, 0.012), (39.0, 22.0, 0.034), (54.0, 8.0, 0.044)), ((63.0, 0.170, 0.048), (66.0, 0.080, 0.052), (67.0, 0.012, 0.052))),
    (86.0, ((28.0, 41.0, 0.012), (53.0, 36.0, 0.047), (75.0, 14.0, 0.056)), ((84.0, 0.170, 0.058), (86.0, 0.080, 0.060), (87.0, -0.010, 0.058))),
    (109.0, ((34.0, 53.0, 0.012), (80.0, 46.0, 0.052), (103.0, 16.0, 0.060)), ((108.0, 0.170, 0.061), (109.0, 0.080, 0.062), (109.0, -0.022, 0.058))),
    (133.0, ((58.0, 74.0, 0.013), (113.0, 56.0, 0.052), (128.0, 20.0, 0.060)), ((132.0, 0.170, 0.061), (133.0, 0.080, 0.061), (133.0, -0.030, 0.056))),
    (157.0, ((120.0, 78.0, 0.014), (146.0, 56.0, 0.051), (154.0, 22.0, 0.059)), ((156.0, 0.170, 0.060), (157.0, 0.080, 0.059), (157.0, -0.034, 0.054))),
    (181.0, ((170.0, 66.0, 0.016), (178.0, 48.0, 0.047), (180.0, 22.0, 0.058)), ((181.0, 0.170, 0.059), (181.0, 0.080, 0.058), (181.0, -0.036, 0.053))),
    (205.0, ((100.0, 82.0, 0.014), (-141.0, 64.0, 0.051), (-153.0, 24.0, 0.059)), ((-155.0, 0.170, 0.060), (-155.0, 0.080, 0.059), (-155.0, -0.034, 0.054))),
    (229.0, ((60.0, 76.0, 0.013), (-95.0, 66.0, 0.054), (-125.0, 22.0, 0.060)), ((-130.0, 0.170, 0.061), (-131.0, 0.080, 0.061), (-131.0, -0.030, 0.056))),
    (253.0, ((36.0, 55.0, 0.012), (-40.0, 64.0, 0.056), (-97.0, 24.0, 0.061)), ((-106.0, 0.170, 0.061), (-107.0, 0.080, 0.062), (-107.0, -0.022, 0.058))),
    (276.0, ((29.0, 43.0, 0.012), (-16.0, 52.0, 0.046), (-67.0, 27.0, 0.052)), ((-83.0, 0.170, 0.059), (-84.0, 0.080, 0.060), (-84.0, -0.010, 0.058))),
    (297.0, ((25.0, 31.0, 0.012), (0.0, 32.0, 0.030), (-31.0, 21.0, 0.037), (-52.0, 6.0, 0.041)),
     ((-62.0, 0.170, 0.048), (-64.0, 0.080, 0.052), (-64.0, 0.012, 0.052))),
)
CURLY_CURL = dict(size=0.027, pitch=0.112, thick=0.030)


def curly(ctx, cap):
    """Lockenkopf: Das Haar läuft glatt vom Seitenscheitel über den Kopf, ab Höhe der Schläfen drehen sich dieselben Strähnen zu
    großen, runden Korkenzieherlocken, rundum bis auf Kinnhöhe und in zwei Lagen (dicht, nirgends ein Loch)."""
    head = H.Head(ctx["body"], ctx["bodies"]["fat"])
    rng = np.random.default_rng(CURLY_SEED)
    sheet = H.Sheet.through(head, [(s, trail(head, up, down, over=0.004 * np.sign(s - 181.0) * (abs(s - 181.0) > 40.0)))
                                   for s, up, down in CURLY])
    strands = []
    t = np.linspace(0.0, 1.0, 100)
    for count, inside, begin, end in ((14, 0.038, 0.08, 0.93), (13, 0.0, 0.0, 1.0)):
        edges = even_places(sheet, 64.0, 297.0, count, t=0.6)
        for a, b in zip(edges[:-1], edges[1:]):
            s = a + (b - a) * (0.5 + rng.uniform(-0.12, 0.12))
            stop = end - rng.uniform(0.0, 0.10)
            at = begin + (stop - begin) * t
            p, n = sheet.at(np.full_like(at, s), at)
            lane = (b - a) * float(sheet.degree(np.array([s]), np.array([0.4]))[0])
            p = p - n * (0.5 * CURLY_CURL["thick"] + inside)
            # (die Locke selbst schwingt ein wenig zur Seite)
            p += np.cross(n, np.array((0.0, 0.0, 1.0))) * (0.012 * H.smoothstep(0.35, 0.7, at) * np.sin(7.0 * at + rng.uniform(0.0, 6.3)))[:, None]
            v = rng.uniform(0.86, 1.14)
            turn = rng.uniform(-0.09, 0.09) + 0.12 * float(s > 270.0)     # jede beginnt woanders, sonst drehen sich alle im Gleichtakt (wie gestrickt)
            strands += ribbon(rng, p, n, CURLY_CURL["size"] * v, CURLY_CURL["pitch"] * v * rng.uniform(0.88, 1.14),
                              (lane * 1.34, 0.074 * v), CURLY_CURL["thick"] * v, (0.22 + turn, 0.50 + turn) if not inside else (0.16, 0.36),
                              left=float(s > 181.0))      # links alle gleich herum, rechts andersherum: sonst wirkt es geflochten
    return put_on(ctx, [melt(ctx, strands, [(*cap, None, 0.80)], target=34000)])


CURLS_SEED = 73
CURLS_WHORL = (174.0, 58.0)
# Lockiges Deckhaar in versetzten Reihen rund um den Wirbel: (Abstand vom Wirbel in Grad, Zahl rundum, Länge (m), lift)
CURLS_ROWS = ((6.0, 4, 0.080, 0.026), (25.0, 11, 0.084, 0.029), (44.0, 17, 0.086, 0.031), (62.0, 20, 0.086, 0.031), (80.0, 22, 0.078, 0.027),
              (98.0, 22, 0.062, 0.020))
# … bis hierher: (Winkel zur Mitte, tiefste Höhe einer Wurzel), links wie rechts – darunter kurze Seiten und kurzer Nacken
CURLS_LINE = ((0.0, 27.0), (30.0, 25.0), (46.0, 14.0), (60.0, 8.0), (90.0, 8.0), (130.0, 4.0), (180.0, -4.0))


def curls(ctx, cap):
    """Kurze, kräftige Locken (Männer): oben voll und dicht an dicht bis in die Stirn, Seiten und Nacken kurz geschnitten."""
    head = H.Head(ctx["body"], ctx["bodies"]["fat"])
    rng = np.random.default_rng(CURLS_SEED)
    base = short_base(ctx, head, rng, CURLS_WHORL, crown=0.020, side=0.015, n=24)
    at, _ = H.polar(H.scalp_dir(*CURLS_WHORL))
    strands = []
    for row, (dist, count, length, lift) in enumerate(CURLS_ROWS):
        for i in range(count):
            az = (i + 0.5 * (row % 2) + rng.uniform(-0.2, 0.2)) * 360.0 / count
            far = dist + rng.uniform(-3.0, 3.0)
            theta, el = angles(at(az, far)[None])[0]
            low = float(np.interp(abs(theta), *zip(*CURLS_LINE)))
            if el < low:
                continue
            # die Mitte der Locke: vom Wirbel weg, etwas zur Seite gedreht, am Rand flacher
            swing, reach = rng.uniform(-38.0, 38.0), length * rng.uniform(0.9, 1.12) / (0.22 * H.K)
            flat = 0.55 + 0.45 * float(H.smoothstep(0.0, 22.0, el - low))
            line = []
            for f in np.linspace(0.0, 1.0, 10):
                d = at(az + swing * f * min(1.0, 25.0 / far), far + math.degrees(reach) * f)
                line.append(on_skull(head, *angles(d[None])[0], 0.012 + lift * flat * float(H.smoothstep(-0.1, 0.5, f))))
            line = np.array(line)
            v = rng.uniform(0.88, 1.12) * (0.80 + 0.20 * flat)
            strands += ribbon(rng, line, H.outward(head, line), 0.0195 * v, 0.066 * v, (0.056 * v, 0.056 * v), 0.026 * v, (-0.2, 0.25))
    return put_on(ctx, [base, melt(ctx, strands, target=24000)])
