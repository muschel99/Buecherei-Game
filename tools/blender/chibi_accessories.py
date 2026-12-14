"""Beiwerk der Figuren: Brille, Bärte, Schal und Maßband der Hauptfiguren (seit der Story „Das Buch der Torgasse“) und alle
Kopfbedeckungen außer Violettas Sonnenhut (Testrunde „Story“, Punkt 16: auch für Passanten).
Gebaut wie die Stücke in chibi_garments (geschlossene Körper, feste Farben je Ecke, Farbe des Stücks aus Godot), von
build_chibi_clothes.py in assets/models/characters/chibi/clothes/<id>.glb geschrieben; Datenblätter data/clothes/<id>.tres.
Hüte und Mützen sitzen auf dem angelegten Haar (chibi_hair.under_hat, Formregler „hat“ der Frisuren) und wachsen beim Bauen so
lange, bis nirgends Haar hindurchsticht (_fitted).

- glasses_round   runde Brille: zwei Ringe, Steg und Bügel bis über die Ohren (Farbe = Gestell)
- beard_sailor    Seemannsbart: rund um das Kinn bis zu den Ohren, der Mund bleibt frei (Farbe = Haare)
- moustache_curl  gezwirbelter Schnurrbart unter der Nase
- hat_captain     Schiffermütze: Band, weicher bauschiger Deckel, schwarzer Schirm, goldene Kordel
- hat_flat        Schiebermütze: weicher runder Deckel aus acht Keilen, kleiner Schirm
- hat_baker       Bäckermütze: hohes Band, darüber bauschiger Stoff
- hat_beret       Barett: schmaler Bund, weicher Filz, der zu einer Seite fällt, oben das Stielchen
- hat_knit        Strickmütze: umgeschlagener Bund mit Rippen, dicker Bommel
- hat_felt        Filzhut: Kopfteil mit Kniff, geschwungene Krempe, dunkles Hutband
- hat_bucket      Stoffhut für den Sommer: weiches Kopfteil, kurze, nach unten geneigte Krempe mit Steppnähten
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
           "hat_beret": (0.50, 0.14, 0.16), "hat_knit": (0.72, 0.42, 0.20), "hat_felt": (0.42, 0.27, 0.17),
           "hat_bucket": (0.80, 0.74, 0.60),
           "scarf": (0.72, 0.30, 0.22), "tape_measure": (0.95, 0.80, 0.30)}

VISOR = (0.07, 0.07, 0.08)
CORD = (0.86, 0.66, 0.26)
TICK = (0.22, 0.14, 0.08)
TAPE_END = (0.72, 0.72, 0.74)
RIBBON = (0.22, 0.13, 0.08)      # Hutband am Filzhut
WOOL = (0.93, 0.89, 0.81)        # Bommel: cremeweiße Wolle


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
        # zwischen Nase (Unterkante bei 0,090) und Mund (0,068): von der Mitte nach außen, die Spitze zwirbelt sich nach oben
        # (Testrunde „Story“, Punkt 18 – vorher saß er auf der Nase)
        line = [(0.003, 0.0805), (0.021, 0.0825), (0.043, 0.0775), (0.064, 0.0715), (0.083, 0.0735), (0.096, 0.083), (0.100, 0.096),
                (0.094, 0.104), (0.087, 0.101)]
        r = np.array([0.0080, 0.0108, 0.0106, 0.0090, 0.0072, 0.0058, 0.0046, 0.0036, 0.0025]) * K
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
    """Sitz einer Mütze über den Frisuren (wie chibi_garments.hat): Ursprung o, Drehung R, Oval rx/ry um yc, Höhe h.
    tilt: nach hinten gekippt, roll: zur Seite gekippt (+ = zur linken Seite der Figur hin tiefer), Grad."""

    def __init__(self, ctx, hair_points, base=0.285, tilt=G.HAT_TILT, room=0.004, roll=0.0):
        self.o = S.head_point(ctx["body"].chin, 0.0, 0.022, base)
        a, r = math.radians(-tilt), math.radians(roll)
        self.R = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]]) \
            @ np.array([[math.cos(r), 0, math.sin(r)], [0, 1, 0], [-math.sin(r), 0, math.cos(r)]])
        lp = (np.concatenate(hair_points) - self.o) @ self.R
        band = lp[lp[:, 2] > -0.008]
        self.yc = 0.5 * (band[:, 1].max() + band[:, 1].min())
        self.rx = np.abs(band[:, 0]).max() + room
        self.ry = np.abs(band[:, 1] - self.yc).max() + room
        self.h = band[:, 2].max() + 0.006
        self.band = band
        self.rm = 0.5 * (self.rx + self.ry)

    def grow(self, factor):
        self.rx, self.ry, self.h, self.rm = (v * factor for v in (self.rx, self.ry, self.h, self.rm))

    def poke(self, outer, place):
        """Prüfung: so weit (m) steht irgendwo Haar durch die Außenseite der Mütze (Profil outer) – negativ = überall Luft."""
        from mathutils import Vector
        from mathutils.bvhtree import BVHTree
        v, f = G.revolve(list(outer) + [("c", 0.0, -0.02)], 48, place)
        tree = BVHTree.FromPolygons([tuple(p) for p in v], [tuple(int(i) for i in q) for q in f])
        mid = self.o + self.R @ np.array([0.0, self.yc, 0.012])
        worst = -1.0
        for p in self.band[self.band[:, 2] > 0.004][::2]:
            d = self.o + self.R @ p - mid
            r = float(np.linalg.norm(d))
            hit = tree.ray_cast(Vector(mid), Vector(d / r))
            if hit[0] is not None:
                worst = max(worst, r - hit[3])
        return worst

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


def _fitted(ctx, hair_points, shape, name, **sit):
    """Mütze in der passenden Größe: shape(fit) liefert (Außenprofil, place); wächst in kleinen Schritten, bis nirgends Haar
    durch den Stoff steht. Liefert (fit, Außenprofil, place)."""
    fit = _HatFit(ctx, hair_points, **sit)
    for step in range(24):
        outer, place = shape(fit)
        worst = fit.poke(outer, place)
        if worst < -0.0025:
            break
        fit.grow(1.010)
    print(f"  {name}: Oval {fit.rx * 200:.1f} × {fit.ry * 200:.1f} cm, {fit.h * 100:.1f} cm hoch, Haar {-worst * 1000:.1f} mm unter dem "
          f"Stoff ({step} Schritte größer)")
    return fit, outer, place


def _fine(profile, fit, until, sub=3):
    """Profil bis zum Eintrag Nr. until mit weichen Zwischenringen (sonst sieht man Kanten im Stoff): Kurve durch die Punkte in
    (Anteil am Oval, Höhe, 4. Wert); die Art eines Eintrags („c“ oder „b“) bleibt bis zum nächsten."""
    pts = np.array([[e[1] if e[0] == "c" else 1.0 + e[1] / fit.rm, e[2] / fit.rm, (e[3] if len(e) > 3 else 0.0) / fit.rm]
                    for e in profile[:until + 1]])
    # über den Pol hinweg gespiegelt: oben läuft das Profil waagerecht aus
    row = np.vstack([pts[1] * np.array([-1.0, 1.0, 1.0]), pts, 2.0 * pts[-1] - pts[-2]])
    t = np.concatenate([[0.0], np.cumsum(np.sqrt(np.linalg.norm(np.diff(row[:, :2], axis=0), axis=1)))])
    out = []
    for i in range(1, len(row) - 2):
        kind = profile[i - 1][0]
        for k in range(sub):
            x = t[i] + (t[i + 1] - t[i]) * k / sub
            a = [row[i + j] + (row[i + j + 1] - row[i + j]) * (x - t[i + j]) / (t[i + j + 1] - t[i + j]) for j in (-1, 0, 1)]
            b = [a[j] + (a[j + 1] - a[j]) * (x - t[i + j - 1]) / (t[i + j + 1] - t[i + j - 1]) for j in (0, 1)]
            r, z, w = b[0] + (b[1] - b[0]) * (x - t[i]) / (t[i + 1] - t[i])
            out.append((kind, r if kind == "c" else (r - 1.0) * fit.rm, z * fit.rm, w * fit.rm))
    out[0] = ("c", 0.0, profile[0][2], profile[0][3] if len(profile[0]) > 3 else 0.0)
    return out + list(profile[until:])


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


def _cap(fit, names, outer, inner_h, segs=64, place=None):
    """Mützenkörper: Außenprofil vom Pol bis zum Rand (place: verformt es), innen eine schlichte Höhlung."""
    us = np.linspace(0.0, 1.0, 9)
    inner = [("c", 1.0 - 0.002 / fit.rm, -0.004)] + [("c", float(math.sqrt(max(1.0 - s ** 2.4, 0.0))) * 0.995, inner_h * s) for s in us[1:-1]]
    inner.append(("c", 0.0, inner_h))

    def at(entry, ang):
        # innen ("i") ohne die Verformung des Stoffs
        return fit.place(entry[1], ang) if entry[0] == "i" else (place or fit.place)(entry, ang)
    v, f = G.revolve(outer + [("i", e) for e in inner], segs, at)
    d = G._rigid(v, f, names, G.WHITE)
    # innen ist es dunkler
    d["ao"] = np.where(np.arange(len(v)) >= 1 + segs * (len(outer) - 1), 0.55, 1.0)
    return d


def hat_captain(ctx, hair_points):
    """Schiffermütze: gerades Band, darüber der weiche, rund gewölbte Deckel, der sich über das Band bauscht (vorn etwas höher),
    Schirm und goldene Kordel."""
    names = ctx["names"]
    w = 0.005
    zb = 0.044                       # Höhe des Bands

    def shape(fit):
        H = fit.h + 0.010

        def place(entry, ang):
            # der Deckel steht vorn etwas höher und fällt nach hinten ab; das Band bleibt gerade
            kind, val, z = entry[:3]
            up = 0.010 * -math.sin(ang) * _step(zb + 0.010, zb + 0.060, z)
            return fit.place((kind, val, z + up * (val if kind == "c" else 1.0)), ang)
        prof = [("c", 0.0, H), ("c", 0.30, H - 0.002), ("c", 0.56, H - 0.010), ("c", 0.77, H - 0.024), ("c", 0.92, H - 0.044),
                ("b", 0.007, H - 0.066), ("b", 0.020, H - 0.090), ("b", 0.0215, zb + 0.040), ("b", 0.0165, zb + 0.019),
                ("b", w + 0.005, zb + 0.005), ("b", w, zb), ("b", w, zb * 0.5), ("b", w, 0.002), ("b", w - 0.002, -0.004)]
        return _fine(prof, fit, 9), place
    fit, outer, place = _fitted(ctx, hair_points, shape, "hat_captain", base=0.280)
    main = _cap(fit, names, outer, fit.h * 0.94, place=place)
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
    """Schiebermütze: weicher, rund gewölbter Deckel aus acht Keilen, der sich rundum ein wenig über den schmalen Bund bauscht –
    vorn am meisten, dort liegt er auf dem kleinen Schirm –, oben ein Stoffknopf."""
    names = ctx["names"]

    def shape(fit):
        H = fit.h + 0.008

        def place(entry, ang):
            # der Stoff bauscht sich hinten kaum, an den Seiten etwas, vorn am meisten (4. Wert = so weit, m)
            kind, val, z = entry[:3]
            puff = entry[3] if len(entry) > 3 else 0.0
            front = 0.5 - 0.5 * math.sin(ang)
            out = puff * front ** 1.2
            return fit.place((kind, val + (out / fit.rm if kind == "c" else out), z, 0.35 * puff * front), ang)
        prof = [("c", 0.0, H), ("c", 0.28, H - 0.004, 0.003), ("c", 0.52, H - 0.015, 0.007), ("c", 0.72, H - 0.034, 0.011),
                ("c", 0.88, H - 0.060, 0.015), ("b", -0.006, H - 0.092, 0.020), ("b", 0.006, 0.064, 0.022), ("b", 0.010, 0.044, 0.022),
                ("b", 0.0085, 0.027, 0.015), ("b", 0.0055, 0.015, 0.005), ("b", 0.0050, 0.008), ("b", 0.0045, 0.001), ("b", 0.0025, -0.005)]
        return _fine(prof, fit, 9), place
    fit, outer, place = _fitted(ctx, hair_points, shape, "hat_flat", base=0.276)
    parts = [_cap(fit, names, outer, fit.h * 0.96, place=place)]
    visor = _visor(fit, names, 0.050, 0.024, 56.0, z0=0.008)
    visor["color"] = np.tile(G.WHITE, (len(visor["margin"]), 1))
    visor["ao"] = np.full(len(visor["margin"]), 0.82)
    parts.append(visor)
    p = place(outer[0], 0.0)
    v, f = G.ellipsoid(p, fit.R @ np.array([0.0, 0.0, 1.0]), 0.010, 0.010)
    parts.append(G._rigid(v, f, names, G.WHITE))
    # Nähte: acht Keile (feine dunklere Wülste vom Knopf zum Rand)
    for k in range(8):
        a = 2.0 * math.pi * (k + 0.5) / 8.0
        line = np.array([place(e, a) for e in outer[1:] if e[2] > 0.006])
        v, f = G.tube(line, np.full(len(line), 0.0016), 6)
        seam = G._rigid(v, f, names, G.WHITE)
        seam["ao"][:] = 0.62
        parts.append(seam)
    return G.merge(parts)


def hat_baker(ctx, hair_points):
    """Bäckermütze: hohes glattes Band, darüber der bauschige Stoff in Falten."""
    names = ctx["names"]
    zb = 0.056
    puffs = 14

    def shape(fit):
        H = max(fit.h + 0.016, zb + 0.075)

        def place(entry, ang):
            kind, val, z = entry[:3]
            amount = entry[3] if len(entry) > 3 else 0.0
            fold = amount * (0.5 + 0.5 * math.cos(puffs * ang))
            if kind == "c":
                return fit.place((kind, val, z + fold * 0.5), ang)
            return fit.place((kind, val + fold, z), ang)
        top = [("c", 0.0, H), ("c", 0.35, H + 0.002, 0.003), ("c", 0.75, H - 0.004, 0.006), ("b", 0.000, H - 0.016, 0.008),
               ("b", 0.022, H - 0.036, 0.011), ("b", 0.027, H - 0.054, 0.011), ("b", 0.017, zb + 0.008, 0.009),
               ("b", 0.005, zb + 0.001, 0.003)]
        # dazu der Bund (wird unten als eigenes Teil gebaut, zählt aber bei der Prüfung, ob das Haar darunter passt)
        return _fine(top, fit, 6) + [("b", 0.006, zb), ("b", 0.007, zb * 0.5), ("b", 0.006, -0.002)], place
    fit, outer, place = _fitted(ctx, hair_points, shape, "hat_baker", base=0.288)
    top = outer[:-3]
    us = np.linspace(0.0, 1.0, 9)
    inner = [("b", -0.002, zb - 0.004)] + [("c", float(math.sqrt(max(1.0 - u ** 2.4, 0.0))) * 0.99, zb + (fit.h - zb) * u) for u in us[1:-1]] \
        if fit.h > zb + 0.01 else [("b", -0.002, zb - 0.004), ("c", 0.6, zb + 0.004)]
    v, f = G.revolve(top + inner + [("c", 0.0, max(fit.h, zb + 0.006))], 112, place)
    puff = G._rigid(v, f, names, G.WHITE)
    ang = np.arctan2(((v - fit.o) @ fit.R)[:, 1] - fit.yc, ((v - fit.o) @ fit.R)[:, 0])
    puff["ao"] = 0.78 + 0.22 * (0.5 + 0.5 * np.cos(puffs * ang))
    band = [("b", 0.006, -0.002), ("b", 0.007, zb * 0.5), ("b", 0.006, zb + 0.003), ("b", 0.002, zb + 0.005), ("b", -0.001, zb),
            ("b", -0.001, 0.0)]
    bv, bf = G.revolve_loop(band, 72, fit.place)
    return G.merge([puff, G._rigid(bv, bf, names, G.WHITE)])


# --- Mützen und Hüte für alle (Testrunde „Story“, Punkt 16) ---

def _step(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


def hat_beret(ctx, hair_points):
    """Barett: schmaler Bund, darüber der weiche Filz – bauscht sich über den Bund hinaus und fällt zur rechten Seite der Figur
    und nach hinten; oben in der Mitte das Stielchen."""
    names = ctx["names"]
    fall = math.radians(155.0)       # dorthin fällt der Stoff (0 = linke Seite der Figur, 90 = hinten)

    def shape(fit):
        H = fit.h + 0.009

        def place(entry, ang):
            kind, val, z = entry[:3]
            side = 0.5 + 0.5 * math.cos(ang - fall)
            soft = _step(0.012, 0.045, z)                     # der Bund bleibt rund und fest
            wave = 0.0022 * math.sin(3.0 * ang + 0.7) + 0.0016 * math.sin(5.0 * ang + 2.1)    # weicher, nie ganz glatter Rand
            if kind == "b":
                return fit.place((kind, val + soft * (0.052 * side ** 1.4 - 0.002 + wave), z - soft * 0.020 * side), ang)
            return fit.place((kind, val * (1.0 + 0.20 * soft * val ** 2 * side), z - 0.020 * side * val ** 2), ang)
        prof = [("c", 0.0, H), ("c", 0.16, H - 0.0005), ("c", 0.32, H - 0.003), ("c", 0.50, H - 0.009), ("c", 0.67, H - 0.019),
                ("c", 0.82, H - 0.033), ("c", 0.95, H - 0.051), ("b", 0.009, H - 0.068), ("b", 0.018, 0.5 * (H - 0.068) + 0.026),
                ("b", 0.019, 0.044), ("b", 0.0155, 0.031), ("b", 0.0095, 0.0215), ("b", 0.0055, 0.0155), ("b", 0.0042, 0.0125),
                ("b", 0.0046, 0.0100), ("b", 0.0046, 0.0020), ("b", 0.0025, -0.0045)]
        return _fine(prof, fit, 12), place
    fit, outer, place = _fitted(ctx, hair_points, shape, "hat_beret", base=0.296, roll=-6.0)
    main = _cap(fit, names, outer, fit.h * 0.95, segs=72, place=place)
    # Bund etwas dunkler abgesetzt (die Rille darüber liegt im Schatten)
    z = ((main["P"]["Basis"] - fit.o) @ fit.R)[:, 2]
    rim = np.arange(len(z)) < 1 + 72 * (len(outer) - 1)
    main["ao"] = np.where(rim & (z < 0.0185), np.where(z > 0.0105, 0.62, 0.86), main["ao"])
    up = fit.R @ np.array([0.0, 0.0, 1.0])
    top = place(outer[0], 0.0)
    v, f = G.tube(np.array([top - up * 0.003, top + up * 0.006, top + up * 0.013 + np.array([0.0015, 0.0, 0.0]),
                            top + up * 0.018 + np.array([0.004, 0.0, 0.0])]), [0.0052, 0.0038, 0.0034, 0.0030], 8)
    return G.merge([main, G._rigid(v, f, names, G.WHITE)])


def _pompom(at, up, radius, names, color):
    """Bommel aus Wolle: Kugel mit vielen kleinen Buckeln (Fadenenden)."""
    v, f = G.cube_sphere(14)
    rng = np.random.default_rng(4)
    dirs = rng.normal(size=(150, 3))
    dirs /= np.linalg.norm(dirs, axis=1, keepdims=True)
    tuft = np.exp(-np.maximum(1.0 - v @ dirs.T, 0.0) / 0.011).max(axis=1)
    p = at + up * radius * 0.80 + v * (radius * (0.90 + 0.14 * tuft))[:, None]
    d = G._rigid(p, G.outward(p, f), names, G.fixed(color))
    d["ao"] = 0.70 + 0.30 * tuft
    return d


def hat_knit(ctx, hair_points):
    """Strickmütze: breiter umgeschlagener Bund mit kräftigen Rippen, darüber der gewölbte Kopf, dessen Rippen oben
    zusammenlaufen, und ein dicker Bommel aus heller Wolle."""
    names = ctx["names"]
    ribs = 40
    segs = ribs * 4
    cuff = 0.050

    def shape(fit):
        H = fit.h + 0.008

        def place(entry, ang):
            kind, val, z = entry[:3]
            amount = entry[3] if len(entry) > 3 else 0.0
            rib = amount * math.cos(ribs * ang)
            if kind == "c":
                return fit.place((kind, val + rib / fit.rm, z), ang)
            return fit.place((kind, val + rib, z), ang)
        dome = [("c", float((1.0 - u ** 2.5) ** 0.48) * 1.012, H * u, 0.0016 * min(1.0, 2.2 * (1.0 - u))) for u in
                (0.985, 0.95, 0.89, 0.81, 0.71, 0.60, 0.49, 0.40)]
        return [("c", 0.0, H)] + dome + [
            ("b", 0.005, cuff + 0.004, 0.0010), ("b", 0.0115, cuff + 0.002, 0.0016), ("b", 0.0155, cuff - 0.005, 0.0022),
            ("b", 0.0165, cuff * 0.5, 0.0024), ("b", 0.0155, 0.004, 0.0022), ("b", 0.0115, -0.004, 0.0016), ("b", 0.0045, -0.006, 0.0006)], place
    fit, outer, place = _fitted(ctx, hair_points, shape, "hat_knit", base=0.274)
    main = _cap(fit, names, outer, fit.h * 0.96, segs=segs, place=place)
    # Rillen zwischen den Rippen dunkler, ebenso die Kante über dem Bund
    k = np.arange(len(main["margin"])) - 1
    rim = (k >= 0) & (k < segs * (len(outer) - 1))
    ring = np.where(rim, k // segs, 0)
    amount = np.array([e[3] for e in outer[1:]])[np.minimum(ring, len(outer) - 2)]
    groove = 0.5 - 0.5 * np.cos(2.0 * math.pi * (k % segs) / 4.0)
    shade = 1.0 - 0.30 * groove * np.clip(amount / 0.0016, 0.0, 1.0)
    shade = np.where(ring == len(outer) - 9, shade * 0.80, shade)
    main["ao"] = np.where(rim, shade, main["ao"])
    up = fit.R @ np.array([0.0, 0.0, 1.0])
    return G.merge([main, _pompom(place(outer[0], 0.0), up, 0.050, names, WOOL)])


def _brim(fit, width, drop, wave, steps=9, thick=0.0060, ripple=0.0, flare=1.7):
    """Krempe: Profil außen am Kopfteil hinaus und darunter zurück. Liefert (Einträge, wave) – wave biegt sie an den Seiten hoch und
    vorn und hinten hinunter."""
    top, bottom = [], []
    for i in range(1, steps + 1):
        u = i / steps
        z = 0.004 - drop * u ** flare + ripple * math.sin(2.0 * math.pi * u * width / 0.011)
        top.append(("b", 0.006 + width * u, z, wave * u ** 1.5))
        bottom.append(("b", 0.006 + width * u, z - thick * (1.0 - 0.45 * u), wave * u ** 1.5))
    edge = [("b", 0.006 + width + 0.0025, top[-1][2] - 0.0018, wave)]
    return top + edge + bottom[::-1]


def _ribbon_band(fit, names, height, lift, color, bow_at=None):
    """Hutband um das Kopfteil, an der Seite eine kleine flache Schleife (bow_at: Winkel in Grad)."""
    prof = [("b", lift, 0.007), ("b", lift + 0.0005, 0.5 * height), ("b", lift, height), ("b", lift - 0.0035, height + 0.001), ("b", lift - 0.0035, 0.006)]
    v, f = G.revolve_loop(prof, 64, fit.place)
    band = G._rigid(v, f, names, G.fixed(color))
    band["ao"][:] = 0.92
    parts = [band]
    if bow_at is not None:
        ang = math.radians(bow_at)
        p = fit.place(("b", lift, 0.5 * height + 0.003), ang)
        n = p - fit.place(("b", lift - 0.05, 0.5 * height + 0.003), ang)
        n /= np.linalg.norm(n)
        up = fit.R @ np.array([0.0, 0.0, 1.0])
        t = np.cross(up, n)
        # zwei flach gelegte Enden hinter einem schmalen Steg
        for sd, far in ((1.0, 0.031), (-1.0, 0.024)):
            rows = np.array([[p + t * sd * x + up * (y * (0.80 + 0.2 * x / far)) - n * 0.9 * x * x / fit.rm * 0.5 for y in
                              (-0.44 * height, 0.44 * height)] for x in np.linspace(0.0, far, 6)])
            v, f = G.slab_grid(rows + n * 0.0042, rows - n * 0.0005)
            parts.append(G._rigid(v, G.outward(v, f), names, G.fixed(color)))
        rows = np.array([[p + t * x + up * y for y in (-0.5 * height, 0.5 * height)] for x in (-0.0055, 0.0, 0.0055)])
        v, f = G.slab_grid(rows + n * 0.0068, rows - n * 0.0005)
        parts.append(G._rigid(v, G.outward(v, f), names, G.fixed(color)))
    return parts


def _saddle(fit):
    """Krempe an den Seiten hochgebogen, vorn und hinten tiefer (4. Wert eines Eintrags = Ausschlag in m)."""
    def place(entry, ang):
        wave = entry[3] if len(entry) > 3 else 0.0
        return fit.place((entry[0], entry[1], entry[2] + wave * math.cos(2.0 * ang)), ang)
    return place


def hat_felt(ctx, hair_points):
    """Filzhut: Kopfteil mit Kniff (flache Mulde von vorn nach hinten), geschwungene Krempe, dunkles Hutband mit Schleife an der
    linken Seite."""
    names = ctx["names"]

    def shape(fit):
        H = fit.h + 0.014
        saddle = _saddle(fit)

        def place(entry, ang):
            kind, val, z = entry[:3]
            if kind == "c" and val < 0.95:
                # Kniff: in der Mitte tiefer, rechts und links davon zwei sanfte Wülste; vorn etwas niedriger zugespitzt
                x, y = val * math.cos(ang) * fit.rx, val * math.sin(ang)
                flat = _step(0.95, 0.45, val)
                z -= (0.015 * math.exp(-(x / 0.052) ** 2) - 0.003 * math.exp(-((abs(x) - 0.090) / 0.040) ** 2)) * flat
                z -= 0.008 * _step(0.1, 0.8, -y) * _step(0.95, 0.7, val)
                return fit.place((kind, val, z), ang)
            return saddle(entry, ang)
        crown = [("c", 0.0, H), ("c", 0.14, H), ("c", 0.28, H - 0.001), ("c", 0.42, H - 0.004), ("c", 0.55, H - 0.010), ("c", 0.67, H - 0.019),
                 ("c", 0.78, H - 0.032), ("c", 0.87, H - 0.049), ("c", 0.935, H - 0.070), ("c", 0.978, H - 0.097), ("b", 0.001, 0.046),
                 ("b", 0.0055, 0.030), ("b", 0.0065, 0.010)]
        return _fine(crown, fit, 10) + _brim(fit, 0.094, 0.012, 0.016), place
    fit, outer, place = _fitted(ctx, hair_points, shape, "hat_felt", base=0.276)
    main = _cap(fit, names, outer, fit.h * 0.95, segs=72, place=place)
    return G.merge([main] + _ribbon_band(fit, names, 0.034, 0.0095, RIBBON, bow_at=18.0))


def hat_bucket(ctx, hair_points):
    """Stoffhut für den Sommer: weiches Kopfteil mit Deckelnaht, kurze Krempe schräg nach unten mit feinen Steppnähten."""
    names = ctx["names"]

    def shape(fit):
        H = fit.h + 0.004
        crown = [("c", 0.0, H), ("c", 0.25, H - 0.001), ("c", 0.45, H - 0.005), ("c", 0.62, H - 0.013), ("c", 0.715, H - 0.021),
                 ("c", 0.730, H - 0.0235), ("c", 0.800, H - 0.033), ("c", 0.885, H - 0.052), ("c", 0.950, H - 0.077), ("b", -0.002, 0.052),
                 ("b", 0.0040, 0.030), ("b", 0.0065, 0.010)]
        return _fine(crown, fit, 10, sub=2) + _brim(fit, 0.074, 0.040, 0.003, steps=18, thick=0.0050, ripple=0.0006, flare=1.15), _saddle(fit)
    fit, outer, place = _fitted(ctx, hair_points, shape, "hat_bucket", base=0.276)
    main = _cap(fit, names, outer, fit.h * 0.95, segs=72, place=place)
    # Deckelnaht: feine dunklere Linie rundum
    for j, entry in enumerate(outer[1:]):
        if entry[0] == "c" and 0.712 < entry[1] < 0.726:
            main["ao"][1 + 72 * j:1 + 72 * (j + 1)] = 0.72
    return G.merge([main])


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


class _Cloth:
    """Was jemand darunter trägt (die sichtbaren Stücke builders, außen): für Teile, die lose darauf liegen."""

    def __init__(self, ctx, builders):
        from mathutils.bvhtree import BVHTree
        parts = [build(ctx) for build in builders]
        base, faces, seen = 0, [], []
        for d in parts:
            show = d["margin"] > -0.001                     # dahinter schneidet der Shader den Stoff ab
            seen.append(show)
            faces.append(d["faces"][show[d["faces"]].any(axis=1)] + base)
            base += len(show)
        P = {s: np.concatenate([d["P"][s] for d in parts]) for s in parts[0]["P"]}
        self.tree = BVHTree.FromPolygons([tuple(p) for p in P["Basis"]], [tuple(int(i) for i in q) for q in np.concatenate(faces)])
        seen = np.concatenate(seen)
        # Gewichte und Formregler für alles, was aufliegt (solid_on): nur von sichtbaren Ecken
        self.data = {"P": {s: p[seen] for s, p in P.items()}, "W": np.concatenate([d["W"] for d in parts])[seen],
                     "ao": np.concatenate([d["ao"] for d in parts])[seen]}

    def height(self, p, d, reach=0.035):
        """So weit (m) liegt die äußerste Stofflage in Richtung d über dem Punkt p (kein Stoff: −1)."""
        from mathutils import Vector
        start = p + d * reach
        hit = self.tree.ray_cast(Vector(start), Vector(-d), 2.0 * reach)
        return reach - hit[3] if hit[0] is not None else -1.0


def tape_measure(ctx):
    """Maßband: liegt im Nacken auf Kragen und Strickjacke, beide Enden hängen vorn (links etwas länger); Striche alle 1,2 cm,
    Enden aus Blech. Der Weg wird mit Strahlen auf die äußerste Stofflage gelegt und bewegt sich genau mit ihr – vorher lag er in
    festem Abstand über der Haut und verschwand stellenweise in der Jacke (Testrunde „Story“)."""
    b = ctx["body"]
    nb = b.neck_base
    half, thick, gap = 0.0095, 0.0022, 0.0016
    cloth = _Cloth(ctx, [G.blouse_collar, G.cardigan] if b.gender == "female" else [G.turtleneck, G.cardigan])
    ring, d = _neck_ring(ctx, nb + 0.012, 0.015, 64)
    back = [ring[i] for i in range(10, 55)]            # von vorn rechts (+x) um den Nacken nach vorn links
    # um den Hals liegt das Band flach auf der Schräge von Nacken und Schultern
    back_n = [d[i] * math.cos(0.85) + np.array([0.0, 0.0, math.sin(0.85)]) for i in range(10, 55)]
    steps = 34
    x0 = back[0][0]
    left = _front_path(ctx, lambda t: x0 + (0.050 - x0) * min(1.0, t * 2.5), back[0][2] - 0.006, b.crotch + 0.34 * b.T,
                       lambda t: 0.012, steps)
    right = _front_path(ctx, lambda t: -x0 - (0.050 - x0) * min(1.0, t * 2.5), back[-1][2] - 0.006, b.crotch + 0.46 * b.T,
                        lambda t: 0.012, steps)
    path = np.concatenate([left[::-1], np.array(back), right])
    out = np.concatenate([np.tile([0.0, -1.0, 0.0], (steps, 1)), np.array(back_n), np.tile([0.0, -1.0, 0.0], (steps, 1))])
    for _ in range(6):
        path[1:-1] = 0.25 * path[:-2] + 0.5 * path[1:-1] + 0.25 * path[2:]
        out[1:-1] = 0.25 * out[:-2] + 0.5 * out[1:-1] + 0.25 * out[2:]

    def resample(step):
        seg = np.linalg.norm(np.diff(path, axis=0), axis=1)
        s = np.concatenate([[0.0], np.cumsum(seg)])
        n = int(s[-1] / step)
        si = np.linspace(0.0, s[-1], n + 1)
        return n, np.stack([np.interp(si, s, path[:, k]) for k in range(3)], axis=1), \
            np.stack([np.interp(si, s, out[:, k]) for k in range(3)], axis=1)

    def frames():
        tan = np.gradient(path, axis=0)
        tan /= np.linalg.norm(tan, axis=1, keepdims=True)
        nrm = out - tan * np.einsum("ij,ij->i", out, tan)[:, None]
        nrm /= np.linalg.norm(nrm, axis=1, keepdims=True)
        return tan, nrm, np.cross(tan, nrm)

    # auf den Stoff legen: quer über die Breite des Bands die höchste Stelle, dann weich (nie tiefer als der Stoff)
    for _ in range(2):
        n, path, out = resample(0.004)
        tan, out, side = frames()
        need = np.array([max(cloth.height(path[i] + side[i] * half * u, out[i]) for u in (-1.0, -0.5, 0.0, 0.5, 1.0)) for i in range(n + 1)])
        need = np.where(need > -0.05, need + gap, 0.0)
        lift = need.copy()
        for _k in range(5):
            lift = np.maximum(lift, np.concatenate([[lift[0]], 0.25 * lift[:-2] + 0.5 * lift[1:-1] + 0.25 * lift[2:], [lift[-1]]]))
        for _k in range(8):
            soft = lift.copy()
            soft[1:-1] = 0.25 * lift[:-2] + 0.5 * lift[1:-1] + 0.25 * lift[2:]
            lift = np.maximum(soft, need)
        path = path + out * lift[:, None]
    # gleichmäßig alle 4 mm (dann sitzen die Striche in festen Abständen)
    n, path, out = resample(0.004)
    tan, out, side = frames()

    def lay(v, f, color=None):
        return G.solid_on(cloth.data, v, G.outward(v, f), color)
    us = np.array([-1.0, -0.2, 0.2, 1.0])
    top = path[:, None] + side[:, None] * (us * half)[None, :, None] + out[:, None] * thick
    bot = path[:, None] + side[:, None] * (us * half)[None, :, None]
    parts = [lay(*G.slab_grid(top, bot))]
    for i in range(4, n - 2, 3):
        long = (i // 3) % 5 == 0
        c = path[i] + out[i] * (thick + 0.0002)
        u0, u1 = (-0.9, 0.9) if long else (-0.9, -0.1)
        t2 = tan[i] * 0.0006
        quad = np.array([[c + side[i] * half * u0 - t2, c + side[i] * half * u1 - t2], [c + side[i] * half * u0 + t2, c + side[i] * half * u1 + t2]])
        parts.append(lay(*G.slab_grid(quad + out[i] * 0.0004, quad - out[i] * 0.0008), G.fixed(TICK)))
    for i, sign in ((0, 1.0), (n, -1.0)):
        c = path[i] + out[i] * thick * 0.5
        rows = [[c + side[i] * half * u * 1.08 + tan[i] * sign * w for u in (-1.0, 1.0)] for w in (-0.002, 0.007)]
        parts.append(lay(*G.slab_grid(np.array(rows) + out[i] * 0.0020, np.array(rows) - out[i] * 0.0020), G.fixed(TAPE_END, metal=True)))
    return G.merge(parts)


# id → (nur für Frauen/Männer oder beide: "", Bau-Funktion)
PIECES = {"glasses_round": ("", glasses_round), "beard_sailor": ("male", beard_sailor), "moustache_curl": ("male", moustache_curl),
          "scarf": ("", scarf), "tape_measure": ("", tape_measure)}
# Mützen und Hüte: id → (Bau-Funktion, Frisuren darunter) – dieselbe Liste wie only_with im Datenblatt
SHORT_HAIRS = ("hair_short", "hair_side_part", "hair_medium", "hair_bob", "hair_pixie")
ALL_HAIRS = SHORT_HAIRS + ("hair_long_wavy", "hair_braids", "hair_long_straight")
HATS = {"hat_captain": (hat_captain, ("hair_short", "hair_side_part")), "hat_flat": (hat_flat, SHORT_HAIRS),
        "hat_baker": (hat_baker, SHORT_HAIRS), "hat_beret": (hat_beret, ALL_HAIRS), "hat_knit": (hat_knit, ALL_HAIRS),
        "hat_felt": (hat_felt, ALL_HAIRS), "hat_bucket": (hat_bucket, ALL_HAIRS)}
