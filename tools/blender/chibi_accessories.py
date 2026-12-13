"""Erkennungszeichen der Hauptfiguren (seit der Story „Das Buch der Torgasse“): Brille, Bärte, Mützen, Schal und Maßband.
Gebaut wie die Stücke in chibi_garments (geschlossene Körper, feste Farben je Ecke, Farbe des Stücks aus Godot), von
build_chibi_clothes.py in assets/models/characters/chibi/clothes/<id>.glb geschrieben; Datenblätter data/clothes/<id>.tres
(only_looks = true: nur für Hauptfiguren, Passanten ziehen sie nicht an).

- glasses_round   runde Brille: zwei Ringe, Steg und Bügel bis über die Ohren (Farbe = Gestell)
- beard_sailor    Seemannsbart: rund um das Kinn bis zu den Ohren, der Mund bleibt frei (Farbe = Haare)
- moustache_curl  gezwirbelter Schnurrbart unter der Nase
- hat_captain     Schiffermütze: Band, überstehender Deckel, schwarzer Schirm, goldene Kordel
- hat_flat        Schiebermütze mit kleinem Schirm
- hat_baker       Bäckermütze: hohes Band, darüber bauschiger Stoff
- scarf           Strickschal einmal um den Hals, ein Ende hängt vorn herunter
- tape_measure    Maßband um den Nacken, beide Enden hängen vorn herunter

Kopf-Einheiten wie in chibi_sdf.head_point (x quer, y nach hinten, z über dem Kinn, Kopf 0,41 hoch)."""

import math

import numpy as np

import chibi_face as F
import chibi_garments as G
import chibi_outfit as O
import chibi_sdf as S

K = S.HEAD_K

PREVIEW = {"glasses_round": (0.45, 0.28, 0.14), "beard_sailor": (0.92, 0.90, 0.86), "moustache_curl": (0.30, 0.19, 0.12),
           "hat_captain": (0.14, 0.18, 0.28), "hat_flat": (0.45, 0.38, 0.30), "hat_baker": (0.96, 0.94, 0.90),
           "scarf": (0.72, 0.30, 0.22), "tape_measure": (0.95, 0.80, 0.30)}

VISOR = (0.07, 0.07, 0.08)
CORD = (0.86, 0.66, 0.26)
TICK = (0.22, 0.14, 0.08)
TAPE_END = (0.72, 0.72, 0.74)


def _normals(field, pts, e=0.0015):
    pts = np.atleast_2d(pts)
    g = np.stack([field.eval_points(pts + d) - field.eval_points(pts - d) for d in np.eye(3) * e], axis=1)
    return g / np.linalg.norm(g, axis=1, keepdims=True)


def _face_point(ctx, x, z):
    """Punkt auf dem Gesicht (Kopf-Einheiten x, z) und Richtung nach außen."""
    field = ctx["fields"]["Basis"]
    o = S.head_point(ctx["body"].chin, x, 0.0, z)
    p = G.body_surface(field, o[None], np.array([[0.0, -1.0, 0.0]]))[0]
    return p, _normals(field, p)[0]


def _lift_out(field, pts, gap):
    """Punkte, die näher als gap an der Haut liegen (oder darin), nach außen schieben."""
    pts = np.array(pts, np.float64)
    for _ in range(6):
        d = field.eval_points(pts)
        near = d < gap
        if not near.any():
            break
        pts[near] += _normals(field, pts[near]) * (gap - d[near])[:, None]
    return pts


def glasses_round(ctx):
    names, field, chin = ctx["names"], ctx["fields"]["Basis"], ctx["body"].chin
    white = G.WHITE
    parts = []
    ring_r = 0.066 * K
    wire = 0.0042 * K / 0.9
    rims = {}
    for s in (1.0, -1.0):
        c, n = _face_point(ctx, s * F.EYE_X, F.EYE_Z - 0.004)
        # die Gläser stehen fast gerade nach vorn (halb der Wölbung des Gesichts folgend)
        n = np.array([n[0] * 0.45, n[1], n[2] * 0.3])
        n /= np.linalg.norm(n)
        a = np.cross(np.array([0.0, 0.0, 1.0]), n)
        a /= np.linalg.norm(a)
        b = np.cross(n, a)
        t = 2.0 * math.pi * np.arange(40) / 40
        ring = np.cos(t)[:, None] * a + np.sin(t)[:, None] * b
        # so weit nach vorn, dass der Ring überall vor der Haut liegt
        out = 0.006
        for _ in range(40):
            pts = c + n * out + ring * ring_r
            if field.eval_points(pts).min() > 0.0045:
                break
            out += 0.0015
        pts = c + n * out + ring * ring_r
        v, f = G.tube(pts, wire, 8, closed=True, hint=n)
        parts.append(G._rigid(v, f, names, white))
        rims[s] = (c + n * out, pts)
    # Steg: kleiner Bogen zwischen den Ringen
    inner = {s: rims[s][1][np.argmin(np.abs(rims[s][1][:, 0]) + np.abs(rims[s][1][:, 2] - rims[s][0][2] - 0.012) * 0.5)] for s in rims}
    u = np.linspace(0.0, 1.0, 9)[:, None]
    bridge = inner[1.0] * (1.0 - u) + inner[-1.0] * u
    bridge[:, 2] += np.sin(np.pi * u[:, 0]) * 0.012
    bridge[:, 1] -= np.sin(np.pi * u[:, 0]) * 0.004
    v, f = G.tube(bridge, wire * 0.95, 8)
    parts.append(G._rigid(v, f, names, white))
    # Bügel: vom äußeren Rand an der Schläfe entlang bis über das Ohr
    for s in (1.0, -1.0):
        ring = rims[s][1]
        start = ring[np.argmax(ring[:, 0] * s - np.abs(ring[:, 2] - rims[s][0][2] - 0.008) * 0.8)]
        ear, _, er = S.ear_frame(chin, s)
        end = ear + np.array([0.0, 0.004, er[2] * 0.72])
        u = np.linspace(0.0, 1.0, 18)[:, None]
        path = start * (1.0 - u) + end * u
        path[1:] = _lift_out(field, path[1:], wire + 0.002)
        v, f = G.tube(path, wire * 0.9, 8)
        parts.append(G._rigid(v, f, names, white))
    return G.merge(parts)


def beard_sailor(ctx):
    names, field, chin = ctx["names"], ctx["fields"]["Basis"], ctx["body"].chin
    tip = S.Ellipsoid("tip", S.head_point(chin, 0.0, -0.145, 0.000), np.array((0.098, 0.058, 0.060)) * K)

    def f(x, y, z):
        pts = np.stack([np.ravel(x), np.ravel(y), np.ravel(z)], axis=1)
        skin = field.eval_points(pts)
        hx, hy, hz = pts[:, 0] / K, pts[:, 1] / K, (pts[:, 2] - chin) / K
        ax = np.abs(hx)
        # Oberkante: vorn unter dem Mund, zu den Ohren hin hinauf; hinten endet er vor den Ohren, unten unter dem Kinn
        top = 0.030 + 0.150 * O.smoothstep(0.075, 0.185, ax)
        back = 0.030 - 0.05 * O.smoothstep(0.06, -0.02, hz)
        thick = 0.030 * O.smoothstep(0.0, 0.055, top - hz) * O.smoothstep(0.0, 0.055, back - hy) * O.smoothstep(-0.085, -0.03, hz)
        # Strähnen: Rillen strahlenförmig vom Mund weg, leicht gewellt
        a = np.arctan2(hx, 0.10 - hz)
        groove = 0.0028 * np.cos(34.0 * a + 2.0 * np.sin(38.0 * hz)) * np.clip(thick / 0.02, 0.0, 1.0)
        body = np.maximum(skin - (thick + groove) * K, (0.004 - thick) * K)
        long_tip = np.maximum(tip.eval_points(pts) - groove * K * 1.2, (hz - 0.032) * K)
        h = np.clip(0.5 + 0.5 * (long_tip - body) / (0.02 * K), 0.0, 1.0)
        return (long_tip * (1 - h) + body * h - 0.02 * K * h * (1 - h)).reshape(np.shape(x))

    node = S.Func("beard", f)
    lo, hi = S.head_point(chin, -0.24, -0.25, -0.10), S.head_point(chin, 0.24, 0.06, 0.20)
    v, q = O.surface_nets(node, lo, hi, 0.0072)
    return _only_big(G._rigid(v, q, names, G.WHITE))


def _only_big(d, share=0.05):
    """Winzige abgetrennte Stückchen weglassen."""
    n = len(d["margin"])
    parent = np.arange(n)

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    for q in d["faces"]:
        r = find(q[0])
        for k in q[1:]:
            parent[find(k)] = r
    root = np.array([find(i) for i in range(n)])
    ids, counts = np.unique(root, return_counts=True)
    keep = np.isin(root, ids[counts > n * share])
    index = np.cumsum(keep) - 1
    d["faces"] = index[d["faces"][keep[d["faces"][:, 0]]]]
    d["P"] = {s: p[keep] for s, p in d["P"].items()}
    for key in ("W", "ao", "height", "margin", "color"):
        d[key] = d[key][keep]
    return d


def moustache_curl(ctx):
    names, field = ctx["names"], ctx["fields"]["Basis"]
    parts = []
    for s in (1.0, -1.0):
        # vom Grübchen unter der Nase nach außen, die Spitze zwirbelt sich nach oben
        line = [(0.004, 0.098), (0.022, 0.101), (0.045, 0.096), (0.066, 0.089), (0.085, 0.090), (0.098, 0.099), (0.102, 0.112),
                (0.096, 0.120), (0.089, 0.117)]
        r = np.array([0.010, 0.0135, 0.0130, 0.0105, 0.0082, 0.0064, 0.0050, 0.0038, 0.0026]) * K
        pts = []
        for (x, z), rad in zip(line, r):
            p, n = _face_point(ctx, s * x, z)
            pts.append(p + n * (rad * 0.75 + 0.001))
        pts, r = _spline(np.array(pts), r, 5)
        v, f = G.tube(pts, r, 10)
        parts.append(G._rigid(v, f, names, G.WHITE))
    return G.merge(parts)


def _spline(pts, r, sub):
    """Glatte Linie durch die Punkte (Catmull-Rom), sub Zwischenschritte."""
    p = np.concatenate([pts[:1], pts, pts[-1:]])
    q = np.concatenate([r[:1], r, r[-1:]])
    out, rad = [], []
    for i in range(1, len(p) - 2):
        for j in range(sub):
            t = j / sub
            w = 0.5 * np.array([-t + 2 * t ** 2 - t ** 3, 2 - 5 * t ** 2 + 3 * t ** 3, t + 4 * t ** 2 - 3 * t ** 3, -t ** 2 + t ** 3])
            out.append(w @ p[i - 1:i + 3])
            rad.append(w @ q[i - 1:i + 3])
    out.append(p[-2])
    rad.append(q[-2])
    return np.array(out), np.array(rad)


# --- Mützen ---

class _HatFit:
    """Sitz einer Mütze über den Frisuren (wie chibi_garments.hat): Ursprung o, Drehung R, Oval rx/ry um yc, Höhe h."""

    def __init__(self, ctx, hair_points, base=0.285, tilt=G.HAT_TILT, room=0.008):
        self.o = S.head_point(ctx["body"].chin, 0.0, 0.022, base)
        a = math.radians(-tilt)
        self.R = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
        lp = (np.concatenate(hair_points) - self.o) @ self.R
        band = lp[lp[:, 2] > -0.015]
        self.yc = 0.5 * (band[:, 1].max() + band[:, 1].min())
        self.rx = np.abs(band[:, 0]).max() + room
        self.ry = np.abs(band[:, 1] - self.yc).max() + room
        self.h = band[:, 2].max() + 0.012
        self.band = band
        self.rm = 0.5 * (self.rx + self.ry)

    def place(self, entry, ang):
        """("c", Anteil am Oval, z) oder ("b", Meter über das Oval hinaus, z[, Verschiebung nach vorn]) → Punkt."""
        kind, val, z = entry[:3]
        fwd = entry[3] if len(entry) > 3 else 0.0
        c, s = math.cos(ang), math.sin(ang)
        if kind == "c":
            xy = np.array([self.rx * c * val, self.yc + self.ry * s * val])
        else:
            xy = np.array([self.rx * c + c * val, self.yc + self.ry * s + s * val])
        return self.o + self.R @ np.array([xy[0], xy[1] - fwd, z])

    def fits(self, outer_at):
        """Prüfung: Wie weit stehen die Haare über die Mütze hinaus? outer_at(z) = Halbmesser (Anteil am Oval)."""
        rho = np.sqrt((self.band[:, 0] / self.rx) ** 2 + ((self.band[:, 1] - self.yc) / self.ry) ** 2)
        return float((rho - outer_at(self.band[:, 2])).max())


def _visor(fit, names, reach, drop, width, z0=0.004, color=VISOR):
    """Schirm vorn: gebogene Platte, deren Innenkante in der Mütze steckt."""
    angs = np.linspace(-width, width, 25)
    top, bot = [], []
    for j in range(7):
        u = j / 6.0
        row_t, row_b = [], []
        for a in angs:
            side = math.cos(0.5 * math.pi * a / width) ** 0.55
            d = -0.004 + (reach * side + 0.004) * u
            z = z0 - drop * (u ** 1.4) * side
            ang = -0.5 * math.pi + math.radians(a)
            row_t.append(fit.place(("b", d, z), ang))
            row_b.append(fit.place(("b", d, z - 0.0055 * (1.0 - 0.35 * u)), ang))
        top.append(row_t)
        bot.append(row_b)
    v, f = G.slab_grid(np.array(top), np.array(bot))
    return G._rigid(v, G.outward(v, f), names, G.fixed(color))


def _cap(fit, names, outer, inner_h, segs=64):
    """Mützenkörper: Außenprofil vom Pol bis zum Rand, innen eine schlichte Höhlung."""
    us = np.linspace(0.0, 1.0, 9)
    inner = [("c", 1.0 - 0.002 / fit.rm, -0.004)] + [("c", float(math.sqrt(max(1.0 - s ** 2.4, 0.0))) * 0.995, inner_h * s) for s in us[1:-1]]
    inner.append(("c", 0.0, inner_h))
    v, f = G.revolve(outer + inner, segs, fit.place)
    d = G._rigid(v, f, names, G.WHITE)
    local = (v - fit.o) @ fit.R
    rho = np.sqrt((local[:, 0] / fit.rx) ** 2 + ((local[:, 1] - fit.yc) / fit.ry) ** 2)
    d["ao"] = np.where((rho < 1.0005) & (local[:, 2] < inner_h), 0.55, 1.0)
    return d


def hat_captain(ctx, hair_points):
    """Schiffermütze: gerades Band, darüber der weiche, überstehende Deckel (vorn höher), Schirm und goldene Kordel."""
    names = ctx["names"]
    fit = _HatFit(ctx, hair_points, base=0.292)
    w = 0.005
    H = fit.h + 0.014
    zb = 0.044                       # Höhe des Bands
    outer = [("c", 0.0, H), ("c", 0.35, H - 0.001), ("c", 0.70, H - 0.006), ("b", -0.010, H - 0.016), ("b", 0.020, H - 0.030),
             ("b", 0.034, H - 0.046), ("b", 0.036, H - 0.056), ("b", 0.028, H - 0.068), ("b", w + 0.005, zb + 0.004), ("b", w, zb),
             ("b", w, zb * 0.5), ("b", w, 0.002), ("b", w - 0.002, -0.004)]
    main = _cap(fit, names, outer, fit.h)
    # Kordel über dem Schirm, an den Seiten je ein Knopf
    angs = np.radians(np.linspace(-90.0 - 58.0, -90.0 + 58.0, 30))
    cord = np.array([fit.place(("b", w + 0.0035, 0.012), a) for a in angs])
    parts = [main, _visor(fit, names, 0.066, 0.030, 62.0, z0=0.003)]
    twist = 0.0042 * (1.0 + 0.16 * np.cos(np.arange(len(cord)) * math.pi))
    v, f = G.tube(cord, twist, 8)
    parts.append(G._rigid(v, f, names, G.fixed(CORD, metal=True)))
    for a in (angs[0], angs[-1]):
        p = fit.place(("b", w + 0.002, 0.012), a)
        n = p - fit.place(("b", -0.05, 0.012), a)
        v, f = G.ellipsoid(p, n, 0.0085, 0.010)
        parts.append(G._rigid(v, f, names, G.fixed(CORD, metal=True)))
    # kleiner Anker-Ersatz: runder goldener Knopf vorn auf dem Band
    p = fit.place(("b", w + 0.001, 0.029), -0.5 * math.pi)
    v, f = G.ellipsoid(p, p - fit.place(("b", -0.05, 0.029), -0.5 * math.pi), 0.0095, 0.008)
    parts.append(G._rigid(v, f, names, G.fixed(CORD, metal=True)))
    return G.merge(parts)


def hat_flat(ctx, hair_points):
    """Schiebermütze: flacher, weicher Deckel, der vorn auf dem kleinen Schirm aufliegt, oben ein Stoffknopf."""
    names = ctx["names"]
    fit = _HatFit(ctx, hair_points, base=0.292)
    H = fit.h + 0.012
    outer = [("c", 0.0, H, 0.0), ("c", 0.4, H - 0.004, 0.004), ("c", 0.72, H - 0.016, 0.010), ("b", -0.016, H - 0.036, 0.016),
             ("b", 0.010, H - 0.060, 0.020), ("b", 0.022, 0.055, 0.020), ("b", 0.024, 0.034, 0.016), ("b", 0.016, 0.016, 0.009),
             ("b", 0.006, 0.004, 0.002), ("b", 0.003, -0.004, 0.0)]
    main = _cap(fit, names, outer, fit.h)
    parts = [main]
    visor = _visor(fit, names, 0.052, 0.022, 58.0, z0=0.010)
    visor["color"] = np.tile(G.WHITE, (len(visor["margin"]), 1))
    visor["ao"] = np.full(len(visor["margin"]), 0.82)
    parts.append(visor)
    p = fit.place(("c", 0.0, H), 0.0)
    v, f = G.ellipsoid(p, fit.R @ np.array([0.0, 0.0, 1.0]), 0.010, 0.010)
    parts.append(G._rigid(v, f, names, G.WHITE))
    # Nähte: acht Keile (feine dunklere Wülste vom Knopf zum Rand)
    for k in range(8):
        a = 2.0 * math.pi * (k + 0.5) / 8.0
        line = np.array([fit.place((e[0], e[1], e[2] + 0.0004, e[3]), a) for e in outer[1:7]])
        line, r = _spline(line, np.full(len(line), 0.0016), 3)
        v, f = G.tube(line, r, 6)
        seam = G._rigid(v, f, names, G.WHITE)
        seam["ao"][:] = 0.6
        parts.append(seam)
    return G.merge(parts)


def hat_baker(ctx, hair_points):
    """Bäckermütze: hohes glattes Band, darüber der bauschige Stoff in Falten."""
    names = ctx["names"]
    fit = _HatFit(ctx, hair_points, base=0.300)
    zb = 0.056
    H = max(fit.h + 0.018, zb + 0.075)
    puffs = 14

    def place(entry, ang):
        kind, val, z = entry[:3]
        amount = entry[3] if len(entry) > 3 else 0.0
        fold = amount * (0.5 + 0.5 * math.cos(puffs * ang))
        if kind == "c":
            return fit.place((kind, val, z + fold * 0.5), ang)
        return fit.place((kind, val + fold, z), ang)
    top = [("c", 0.0, H), ("c", 0.35, H + 0.004, 0.003), ("c", 0.75, H - 0.002, 0.006), ("b", 0.004, H - 0.014, 0.008),
           ("b", 0.026, H - 0.034, 0.011), ("b", 0.030, H - 0.052, 0.011), ("b", 0.018, zb + 0.008, 0.009), ("b", 0.005, zb + 0.001, 0.003)]
    us = np.linspace(0.0, 1.0, 9)
    inner = [("b", -0.002, zb - 0.004)] + [("c", float(math.sqrt(max(1.0 - s ** 2.4, 0.0))) * 0.99, zb + (fit.h - zb) * s) for s in us[1:-1]] \
        if fit.h > zb + 0.01 else [("b", -0.002, zb - 0.004), ("c", 0.6, zb + 0.004)]
    v, f = G.revolve(top + inner + [("c", 0.0, max(fit.h, zb + 0.006))], 112, place)
    puff = G._rigid(v, f, names, G.WHITE)
    ang = np.arctan2(((v - fit.o) @ fit.R)[:, 1] - fit.yc, ((v - fit.o) @ fit.R)[:, 0])
    puff["ao"] = 0.78 + 0.22 * (0.5 + 0.5 * np.cos(puffs * ang))
    band = [("b", 0.006, -0.002), ("b", 0.007, zb * 0.5), ("b", 0.006, zb + 0.003), ("b", 0.002, zb + 0.005), ("b", -0.001, zb),
            ("b", -0.001, 0.0)]
    bv, bf = G.revolve_loop(band, 72, fit.place)
    return G.merge([puff, G._rigid(bv, bf, names, G.WHITE)])


# --- um den Hals ---

def _neck_ring(ctx, z, lift, segs=64):
    """Ring um den Hals in Höhe z (m), lift vor der Haut; Winkel 0 = vorn. Liefert (Punkte, Richtungen)."""
    a = 2.0 * math.pi * np.arange(segs) / segs
    d = np.stack([np.sin(a), -np.cos(a), np.zeros(segs)], axis=1)
    c = np.tile(np.array([0.0, O.NECK_Y, 0.0]), (segs, 1))
    c[:, 2] = z if np.ndim(z) == 0 else z
    p = G.body_surface(ctx["fields"]["Basis"], c, d, 0.3)
    r = np.hypot(p[:, 0], p[:, 1] - O.NECK_Y)
    for _ in range(10):
        r = 0.5 * r + 0.25 * (np.roll(r, 1) + np.roll(r, -1))
    return c + d * (r + lift)[:, None], d


def _front_path(ctx, x, z_top, z_low, lift, steps):
    """Linie auf der Brust von z_top nach z_low bei x (Funktion von t), lift(t) vor der Haut."""
    field = ctx["fields"]["Basis"]
    out = []
    for i in range(steps):
        t = i / (steps - 1)
        z = z_top + (z_low - z_top) * t
        o = np.array([x(t), 0.0, z])
        p = G.body_surface(field, o[None], np.array([[0.0, -1.0, 0.0]]))[0]
        out.append(p + np.array([0.0, -1.0, 0.0]) * lift(t))
    out = np.array(out)
    # Stoff hängt gerade: wo der Bauch zurückweicht, fällt er senkrecht statt ihm zu folgen
    for i in range(1, steps):
        out[i, 1] = min(out[i, 1], out[i - 1, 1] + 0.0009)
    return out


def scarf(ctx):
    """Dicker Strickschal: einmal um den Hals gelegt (Wulst mit Rippen), vorn ein Knoten, ein Ende hängt herunter."""
    b = ctx["body"]
    nb = b.neck_base
    segs, sides = 96, 14
    a = 2.0 * math.pi * np.arange(segs) / segs
    z = nb + 0.012 - 0.010 * np.cos(a) + 0.006 * np.sin(a) ** 2
    ring, d = _neck_ring(ctx, z, 0.024, segs)
    verts = []
    for i in range(segs):
        for k in range(sides):
            t = 2.0 * math.pi * k / sides
            rib = 1.0 + 0.045 * math.cos(segs / 2.0 * a[i] * 1.0) * (1 if k % 2 == 0 else 0.6)
            verts.append(ring[i] + d[i] * 0.019 * math.cos(t) * rib + np.array([0.0, 0.0, 1.0]) * 0.023 * math.sin(t) * rib)
    v = np.array(verts)
    faces = []
    for i in range(segs):
        i2 = (i + 1) % segs
        for k in range(sides):
            k2 = (k + 1) % sides
            faces.append([i * sides + k, i * sides + k2, i2 * sides + k2, i2 * sides + k])
    parts = [G.solid(ctx, v, G.outward(v, np.array(faces, np.int64)), ao_scale=0.35)]
    # Ende: gerippter Streifen mit Fransen, beginnt unter dem Wulst
    z_low = b.crotch + 0.52 * b.T
    steps, cols = 30, 9
    half = 0.026
    line = _front_path(ctx, lambda t: 0.034 + 0.010 * t, nb + 0.004, z_low, lambda t: 0.026 - 0.004 * t, steps)
    top, bot = [], []
    for i, p in enumerate(line):
        w = half * (0.82 + 0.18 * i / (steps - 1))
        row_t, row_b = [], []
        for k in range(cols):
            u = -1.0 + 2.0 * k / (cols - 1)
            rib = 0.0012 * math.cos(math.pi * (k + 0.0))
            row_t.append(p + np.array([u * w, 0.004 * u * u - 0.006 - rib, 0.0]))
            row_b.append(p + np.array([u * w, 0.004 * u * u, 0.0]))
        top.append(row_t)
        bot.append(row_b)
    v, f = G.slab_grid(np.array(top), np.array(bot))
    parts.append(_hang(ctx, v, G.outward(v, f), line[0]))
    end = line[-1]
    for k in range(9):
        u = -1.0 + 2.0 * k / 8
        p0 = end + np.array([u * half * 0.94, 0.004 * u * u - 0.003, 0.002])
        v, f = G.tube(np.array([p0, p0 + np.array([0.001 * (k % 3 - 1), 0.0, -0.011]), p0 + np.array([0.002 * (k % 3 - 1), 0.001, -0.021])]),
                      [0.0024, 0.0026, 0.0018], 6)
        parts.append(_hang(ctx, v, f, line[0]))
    return G.merge(parts)


def _hang(ctx, v, f, at, color=None):
    """Teil, das vor der Brust hängt: Gewichte von den Körper-Ecken dahinter, aber ohne die Arme."""
    d = G.solid(ctx, v, f, color, ao_scale=0.25)
    names = ctx["names"]
    arms = [i for i, n in enumerate(names) if any(k in n for k in ("Shoulder", "Arm", "Hand", "Finger", "Thumb", "Index", "Middle",
                                                               "Ring", "Pinky"))]
    W = d["W"]
    W[:, arms] = 0.0
    total = W.sum(axis=1, keepdims=True)
    W /= np.maximum(total, 1e-6)
    return d


def tape_measure(ctx):
    """Maßband: liegt im Nacken, beide Enden hängen vorn (rechts etwas länger); Striche alle 1,2 cm, Enden aus Blech."""
    b = ctx["body"]
    nb = b.neck_base
    half, thick = 0.0095, 0.0022
    ring, d = _neck_ring(ctx, nb + 0.016, 0.027, 64)
    back = [ring[i] for i in range(10, 55)]            # von vorn rechts (+x) um den Nacken nach vorn links
    back_n = [d[i] for i in range(10, 55)]
    steps = 34
    x0 = back[0][0]
    left = _front_path(ctx, lambda t: x0 + (0.050 - x0) * min(1.0, t * 2.5), back[0][2] - 0.006, b.crotch + 0.30 * b.T,
                       lambda t: 0.0285 - 0.006 * t, steps)
    right = _front_path(ctx, lambda t: -x0 - (0.050 - x0) * min(1.0, t * 2.5), back[-1][2] - 0.006, b.crotch + 0.44 * b.T,
                        lambda t: 0.0285 - 0.006 * t, steps)
    path = np.concatenate([left[::-1], np.array(back), right])
    out = np.concatenate([np.tile([0.0, -1.0, 0.0], (steps, 1)), np.array(back_n), np.tile([0.0, -1.0, 0.0], (steps, 1))])
    for _ in range(6):
        path[1:-1] = 0.25 * path[:-2] + 0.5 * path[1:-1] + 0.25 * path[2:]
        out[1:-1] = 0.25 * out[:-2] + 0.5 * out[1:-1] + 0.25 * out[2:]
    # gleichmäßig alle 4 mm (dann sitzen die Striche in festen Abständen)
    seg = np.linalg.norm(np.diff(path, axis=0), axis=1)
    s = np.concatenate([[0.0], np.cumsum(seg)])
    n = int(s[-1] / 0.004)
    si = np.linspace(0.0, s[-1], n + 1)
    path = np.stack([np.interp(si, s, path[:, k]) for k in range(3)], axis=1)
    out = np.stack([np.interp(si, s, out[:, k]) for k in range(3)], axis=1)
    tan = np.gradient(path, axis=0)
    tan /= np.linalg.norm(tan, axis=1, keepdims=True)
    out -= tan * np.einsum("ij,ij->i", out, tan)[:, None]
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    side = np.cross(tan, out)
    us = np.array([-1.0, -0.2, 0.2, 1.0])
    top = path[:, None] + side[:, None] * (us * half)[None, :, None] + out[:, None] * thick
    bot = path[:, None] + side[:, None] * (us * half)[None, :, None]
    v, f = G.slab_grid(top, bot)
    band = _hang(ctx, v, G.outward(v, f), path[0])
    parts = [band]
    for i in range(4, n - 2, 3):
        long = (i // 3) % 5 == 0
        c = path[i] + out[i] * (thick + 0.0002)
        u0, u1 = (-0.9, 0.9) if long else (-0.9, -0.1)
        t2 = tan[i] * 0.0006
        quad = np.array([[c + side[i] * half * u0 - t2, c + side[i] * half * u1 - t2], [c + side[i] * half * u0 + t2, c + side[i] * half * u1 + t2]])
        v, f = G.slab_grid(quad + out[i] * 0.0004, quad - out[i] * 0.0008)
        parts.append(_hang(ctx, v, G.outward(v, f), path[0], G.fixed(TICK)))
    for i, sign in ((0, 1.0), (n, -1.0)):
        c = path[i] + out[i] * thick * 0.5
        rows = [[c + side[i] * half * u * 1.08 + tan[i] * sign * w for u in (-1.0, 1.0)] for w in (-0.002, 0.007)]
        v, f = G.slab_grid(np.array(rows) + out[i] * 0.0020, np.array(rows) - out[i] * 0.0020)
        parts.append(_hang(ctx, v, G.outward(v, f), path[0], G.fixed(TAPE_END, metal=True)))
    return G.merge(parts)


# id → (nur für Frauen/Männer oder beide: "", Bau-Funktion)
PIECES = {"glasses_round": ("", glasses_round), "beard_sailor": ("male", beard_sailor), "moustache_curl": ("male", moustache_curl),
          "scarf": ("", scarf), "tape_measure": ("", tape_measure)}
# Mützen: id → (Bau-Funktion, Frisuren darunter)
HATS = {"hat_captain": (hat_captain, ("hair_short",)), "hat_flat": (hat_flat, ("hair_short", "hair_bob")),
        "hat_baker": (hat_baker, ("hair_short", "hair_bob"))}
