"""Feder-Knochen für Frisuren (seit dem 11.12.2026, Wunsch der Entwicklerin: „bitte verbessere … auch die Physik der
Haare/Strähnen“). Lange offene Haare, Zöpfe und Pferdeschwänze hängen in Godot an Ketten aus Knochen, die
ChibiHairPhysics (ein SpringBoneSimulator3D) nachschwingen, nach unten hängen und im Wind wehen lässt; Rumpf, Schultern,
Oberarme, Hals und Kopf halten sie als Kugeln und Kapseln auf Abstand.

Ketten: Jede frei hängende Strähne gehört zu einer Kette (Strand.chain, gesetzt in den Frisuren von chibi_hair). Eine Kette
beginnt dort, wo ihre Strähnen den Kopf verlassen ({"z": Höhe} oder {"point": Punkt}, z. B. der Haargummi), und endet an
den Spitzen; ihre Gelenke liegen auf der mittleren Linie ihrer Strähnen (oder auf {"line": …}, z. B. der Mitte eines
Zopfs). Knochen: "Hair<Kette>1" … "Hair<Kette><n>" (Eltern: Head bzw. das vorige Glied) und "Hair<Kette>Tip" an der
Spitze (ohne Gewichte: zeigt Godot, wo die Kette endet).
Gewichte: oberhalb des Ansatzes der Kopf, darunter die Glieder der Kette (je Ecke die Kette der Strähne, die dort oben
liegt; Haargummis und Bänder die Kette, an der sie sitzen), danach über die Oberfläche geglättet (kein Riss zwischen zwei
Ketten), höchstens vier Knochen je Ecke.
Kollision (je Figur, für Godot in dessen Achsen x, z, -y): Kugeln im Rumpf und an den Schultern, Kapseln an Oberarmen und
Hals, Kugeln in Schädel und Kiefer – Halbmesser für dünn, mittel und dick. Dazu je Glied ein Halbmesser (so viel Abstand
hält das Haar): aus dem Abstand in Ruhe zur dicken Form (an die passen die Frisuren), höchstens RADIUS_MAX.
"""

import numpy as np

import chibi_rig as R
import chibi_sdf as S

SEGMENT = 0.07          # Länge eines Glieds (m): so viele Glieder bekommt eine Kette (2 bis MAX_LINKS)
MAX_LINKS = 5
SAMPLES = 48            # Punkte der mittleren Linie einer Kette
ROOT_BLEND = (0.012, 0.030)   # Übergang Kopf → Kette: so weit vor bzw. hinter dem Ansatz (m)
BLUR = 5                # Gewichte so oft über die Oberfläche glätten
SOLID_REACH = 0.06      # Haargummis, Bänder …: gehören zur Kette, wenn sie so nah an ihr sitzen (m) …
SOLID_PAST_ROOT = 0.03  # … und so weit hinter ihrem Ansatz
RADIUS_MIN = 0.004      # Halbmesser der Glieder (m)
RADIUS_MAX = 0.024
RADIUS_SHARE = 0.85     # Anteil des Abstands in Ruhe
COLLIDER_MIN = 0.01     # kleinste Kugel/Kapsel (m)
TORSO_LEVELS = (0.10, 0.30, 0.50, 0.70)   # Kugeln im Rumpf: Reihen so weit unter dem Halsansatz (Anteil der Rumpflänge)
TORSO_SIDE = 0.5        # … je Reihe eine in der Mitte und zwei so weit außen (Anteil der halben Breite)


def smoothstep(a, b, x):
    t = np.clip((np.asarray(x, np.float64) - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def godot(p):
    """Blender (x, y, z) → Godot (x, z, -y), als Liste."""
    return [float(p[0]), float(p[2]), float(-p[1])]


def arc(path):
    return np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])


def resample(path, n):
    """n Punkte in gleichen Abständen entlang path."""
    a = arc(path)
    u = np.linspace(0.0, a[-1], n)
    return np.stack([np.interp(u, a, path[:, k]) for k in range(3)], axis=1)


def below(path, z):
    """Teil des Wegs ab der ersten Stelle unter der Höhe z (Anfang genau auf z); None, wenn er nie so tief kommt."""
    idx = np.flatnonzero(path[:, 2] < z)
    if len(idx) == 0:
        return None
    i = int(idx[0])
    if i == 0:
        return path
    a, b = path[i - 1], path[i]
    t = (a[2] - z) / (a[2] - b[2])
    return np.concatenate([[a + (b - a) * t], path[i:]])


def after(path, point):
    """Teil des Wegs ab der Stelle, die point am nächsten liegt."""
    i = int(np.argmin(np.linalg.norm(path - np.asarray(point), axis=1)))
    return path[i:] if len(path) - i >= 2 else None


def chain_line(strands, name, spec):
    """Mittlere Linie einer Kette vom Ansatz bis zu den Spitzen (SAMPLES Punkte)."""
    if "line" in spec:
        return resample(np.asarray(spec["line"], np.float64), SAMPLES)
    subs = []
    for st in strands:
        if getattr(st, "chain", None) != name:
            continue
        sub = below(st.path, spec["z"]) if "z" in spec else after(st.path, spec["point"])
        if sub is not None and len(sub) >= 2 and arc(sub)[-1] > 0.02:
            subs.append(sub)
    if not subs:
        return None
    lengths = np.array([arc(s)[-1] for s in subs])
    keep = [s for s, ln in zip(subs, lengths) if ln >= 0.5 * np.median(lengths)]
    line = np.mean([resample(s, SAMPLES) for s in keep], axis=0)
    if "point" in spec:
        line[0] = spec["point"]
    return line


def joints(line):
    """Gelenke einer Kette (Ansatz, …, Spitze): Glieder gleich lang, etwa SEGMENT."""
    length = arc(line)[-1]
    n = int(np.clip(round(length / SEGMENT), 2, MAX_LINKS))
    return resample(line, n + 1)


def project(points, J):
    """Lage der Punkte entlang der Kette J: Bogenlänge s des nächsten Punkts (vor dem Ansatz negativ, hinter der Spitze
    über die Länge hinaus – entlang der ersten bzw. letzten Richtung) und Abstand."""
    seg = J[1:] - J[:-1]
    ln = np.linalg.norm(seg, axis=1)
    cum = np.concatenate([[0.0], np.cumsum(ln)])
    d = points[:, None, :] - J[None, :-1, :]
    t = np.einsum("pnk,nk->pn", d, seg) / (ln ** 2)[None, :]
    near = J[None, :-1, :] + np.clip(t, 0.0, 1.0)[..., None] * seg[None]
    dist = np.linalg.norm(points[:, None, :] - near, axis=2)
    k = np.argmin(dist, axis=1)
    tk = t[np.arange(len(points)), k]
    lo = np.where(k == 0, -np.inf, 0.0)
    hi = np.where(k == len(seg) - 1, np.inf, 1.0)
    tk = np.clip(tk, lo, hi)
    return cum[k] + tk * ln[k], dist[np.arange(len(points)), k]


def link_weights(s, J):
    """Gewichte der Glieder (n) je Punkt aus der Bogenlänge s: zwischen den Mitten zweier Glieder linear überblendet."""
    ln = np.linalg.norm(np.diff(J, axis=0), axis=1)
    cum = np.concatenate([[0.0], np.cumsum(ln)])
    mid = cum[:-1] + 0.5 * ln
    n = len(ln)
    w = np.zeros((len(s), n))
    pos = np.interp(s, mid, np.arange(n, dtype=np.float64))   # außerhalb: erstes bzw. letztes Glied
    k0 = np.floor(pos).astype(int)
    k1 = np.minimum(k0 + 1, n - 1)
    f = pos - k0
    w[np.arange(len(s)), k0] += 1.0 - f
    w[np.arange(len(s)), k1] += f
    return w


# ---------------------------------------------------------------------------------------------
# Kollision
# ---------------------------------------------------------------------------------------------

def _rays(n=64):
    """n Richtungen gleichmäßig über die Kugel verteilt."""
    i = np.arange(n) + 0.5
    phi = np.arccos(1.0 - 2.0 * i / n)
    th = np.pi * (1.0 + 5.0 ** 0.5) * i
    return np.stack([np.cos(th) * np.sin(phi), np.sin(th) * np.sin(phi), np.cos(phi)], axis=1)


RAYS = _rays()


def _depth(field, p):
    """Abstand eines Punkts im Inneren zur Oberfläche (m; 0, wenn er außen liegt) – mit Strahlen gemessen: Innen sind die
    Felder aus weich vereinigten Teilen kein echter Abstand (in der Schädelmitte zeigte das Feld 3 statt 20 cm)."""
    p = np.asarray(p, np.float64)
    if field.eval_points(p[None])[0] >= 0.0:
        return 0.0
    hit, ok = S.raycast(field, np.repeat(p[None], len(RAYS), axis=0), RAYS, tmax=0.5, steps=250)
    dist = np.linalg.norm(hit - p, axis=1)[ok]
    return float(dist.min()) if len(dist) else 0.0


def _section(field, z, x):
    """Vorder- und Rückseite (y) des Felds auf der Linie (x, ·, z)."""
    ys = np.linspace(-0.35, 0.35, 701)
    p = np.stack([np.full_like(ys, x), ys, np.full_like(ys, z)], axis=1)
    inside = np.flatnonzero(field.eval_points(p) < 0)
    if len(inside) == 0:
        return None
    return ys[inside[0]], ys[inside[-1]]


def _half_width(field, z, y):
    xs = np.linspace(0.0, 0.4, 401)
    p = np.stack([xs, np.full_like(xs, y), np.full_like(xs, z)], axis=1)
    inside = np.flatnonzero(field.eval_points(p) < 0)
    return xs[inside[-1]] if len(inside) else 0.0


def colliders(ctx):
    """Kugeln und Kapseln einer Figur in Blender-Achsen: {Name: (Knochen, a, b, [dünn, mittel, dick])} (Kugel: a = b)."""
    bodies = ctx["bodies"]
    b = bodies["medium"]
    bones = {n: (np.asarray(h, np.float64), np.asarray(t, np.float64)) for n, h, t, _ in R.bones(b)}
    shapes = ("thin", "medium", "fat")
    trunk = {s: S.Group("trunk_" + s, [("union", bodies[s].parts["torso"], 0.0),
                                       ("union", bodies[s].parts["neck"], 0.01)]) for s in shapes}
    head = {s: bodies[s].parts["head_shell"] for s in shapes}
    out = {}
    z_chest, z_upper = bones["Chest"][0][2], bones["UpperChest"][0][2]
    for i, f in enumerate(TORSO_LEVELS):
        z = b.neck_base - f * b.T
        bone = "Spine" if z < z_chest else ("Chest" if z < z_upper else "UpperChest")
        sec = _section(trunk["medium"], z, 0.0)
        if sec is None:
            continue
        y_mid = 0.5 * (sec[0] + sec[1])
        w = _half_width(trunk["medium"], z, y_mid)
        for j, x in enumerate((0.0, TORSO_SIDE * w, -TORSO_SIDE * w)):
            sx = _section(trunk["medium"], z, x)
            if sx is None:
                continue
            c = np.array((x, 0.5 * (sx[0] + sx[1]), z))
            out[f"torso{i}{'CLR'[j]}"] = (bone, c, c, [_depth(trunk[s], c) for s in shapes])
    for side, sgn in R.SIDES:
        # Schulter: zwischen Hals und Schultergelenk (Kappe, auf der die Haare vorn und hinten liegen)
        sh = bones[side + "Shoulder"]
        c = 0.5 * (sh[0] + sh[1])
        sec = _section(trunk["medium"], c[2], c[0])
        if sec is not None:
            c[1] = 0.5 * (sec[0] + sec[1])
        out["shoulder" + side[0]] = (side + "Shoulder", c, c, [_depth(trunk[s], c) for s in shapes])
        # Oberarm: Kapsel vom Schultergelenk bis zum Ellbogen (Halbmesser wie der Arm dort, der dünnere Teil)
        up = bones[side + "UpperArm"]
        out["arm" + side[0]] = (side + "UpperArm", up[0], up[1],
                                [float(min(bodies[s].r_arm[0], bodies[s].r_arm[1])) for s in shapes])
    # Hals: vom Halsansatz bis unters Kinn
    a = np.array((0.0, 0.014, b.neck_base - 0.02))
    c = np.array((0.0, 0.022, b.chin + 0.03))
    out["neck"] = ("Neck", a, c, [float(bodies[s].neck_r) for s in shapes])
    # Kopf: Schädel und Kiefer (Kugeln im Inneren)
    for name, hp in (("skull", (0.0, 0.012, 0.232)), ("jaw", (0.0, -0.030, 0.105))):
        c = np.asarray(S.head_point(b.chin, *hp), np.float64)
        out[name] = ("Head", c, c, [_depth(head[s], c) for s in shapes])
    return {k: (bone, a, c, [max(float(r), COLLIDER_MIN) for r in radii]) for k, (bone, a, c, radii) in out.items()}


def clearance(p, cols, shape=2):
    """Abstand von Punkten p zur Oberfläche der nächsten Kugel/Kapsel (Form shape: 0 dünn, 1 mittel, 2 dick)."""
    p = np.atleast_2d(p)
    best = np.full(len(p), np.inf)
    for bone, a, c, radii in cols.values():
        ab = c - a
        t = np.clip(np.einsum("pk,k->p", p - a, ab) / max(float(ab @ ab), 1e-12), 0.0, 1.0)
        d = np.linalg.norm(p - (a + t[:, None] * ab), axis=1) - radii[shape]
        best = np.minimum(best, d)
    return best


# ---------------------------------------------------------------------------------------------
# Ganze Frisur
# ---------------------------------------------------------------------------------------------

def rig(ctx, V, F, part, strands, n_solids, chains, names, blur, on_chest=True):
    """Ketten, Gewichte und Kollision einer Frisur.
    V, F = fertiges Netz; part = Nummer der Strähne (bzw. len(strands) + Nummer des festen Teils) je Ecke, -1 = keine;
    chains = {Kette: {"z": …} | {"point": …} | {"line": …}}; names = Knochen der Figur; blur(Werte, F, mal) glättet;
    on_chest = langes Haar, das bis auf Schultern, Brust und Rücken reicht: Seine Ketten behalten in Godot ihre gebaute Größe,
    auch wenn der Kopf kleiner gerechnet wird ("full_size"; frei schwingende Zöpfchen: False – sie schrumpfen mit dem Kopf).
    Liefert (Gewichte für names + neue Knochen, neue Knochen [(Name, Kopf, Ende, Eltern)], Zusatzangabe für Godot)."""
    lines = {}
    for name, spec in chains.items():
        line = chain_line(strands, name, spec)
        if line is None:
            print(f"  Kette {name}: keine Strähnen – entfällt")
            continue
        lines[name] = joints(line)
    bones, columns = [], {}
    for name, J in lines.items():
        n = len(J) - 1
        for k in range(n):
            bname = f"Hair{name}{k + 1}"
            columns[(name, k)] = len(names) + len(bones)
            bones.append((bname, J[k], J[k + 1], "Head" if k == 0 else f"Hair{name}{k}"))
        d = J[-1] - J[-2]
        bones.append((f"Hair{name}Tip", J[-1], J[-1] + d / np.linalg.norm(d) * 0.02, f"Hair{name}{n}"))
    all_names = list(names) + [bn[0] for bn in bones]
    W = np.zeros((len(V), len(all_names)))
    head_col = names.index("Head")
    W[:, head_col] = 1.0
    # Kette je Ecke: die der sichtbaren Strähne; feste Teile (Gummi, Band) die, an der sie sitzen
    n_strands = len(strands)
    chain_of = [getattr(st, "chain", None) for st in strands] + [None] * n_solids
    vert_chain = np.array([chain_of[p] if 0 <= p < len(chain_of) else None for p in part], dtype=object)
    for p in np.unique(part[part >= n_strands]):
        idx = np.flatnonzero(part == p)
        center = V[idx].mean(axis=0, keepdims=True)
        best = None
        for name, J in lines.items():
            s, dist = project(center, J)
            if dist[0] < SOLID_REACH and s[0] > SOLID_PAST_ROOT and (best is None or dist[0] < best[1]):
                best = (name, dist[0])
        if best:
            vert_chain[idx] = best[0]
    for name, J in lines.items():
        idx = np.flatnonzero(vert_chain == name)
        if len(idx) == 0:
            continue
        s, _ = project(V[idx], J)
        on_chain = smoothstep(-ROOT_BLEND[0], ROOT_BLEND[1], s)
        lw = link_weights(s, J) * on_chain[:, None]
        W[idx, head_col] = 1.0 - on_chain
        for k in range(len(J) - 1):
            W[idx, columns[(name, k)]] = lw[:, k]
        print(f"  Kette {name}: {len(J) - 1} Glieder, {arc(J)[-1] * 100:.0f} cm, {len(idx)} Ecken "
              f"({np.mean(on_chain > 0.5) * 100:.0f} % davon schwingen)")
    # glätten (nur über Kanten: feste Teile bleiben für sich), dann höchstens vier Knochen je Ecke
    W = blur(W, F, BLUR)
    W = R.prune(W)
    # Kollision und Halbmesser der Glieder (Abstand in Ruhe zur dicken Form)
    cols = colliders(ctx)
    radius = {}
    for bname, h, t, _ in bones:
        if bname.endswith("Tip"):
            continue
        c = float(clearance(t, cols)[0])
        if c < RADIUS_MIN:
            print(f"  Achtung: {bname} liegt in Ruhe nur {c * 1000:.1f} mm vor einer Kugel/Kapsel")
        radius[bname] = float(np.clip(RADIUS_SHARE * c, RADIUS_MIN, RADIUS_MAX))
    extras = {
        "colliders": {k: {"bone": bone, "a": godot(a), "b": godot(c), "r": radii} for k, (bone, a, c, radii) in cols.items()},
        "radius": radius,
        "full_size": bool(on_chest),
    }
    return W, all_names, [(bn, [float(v) for v in h], [float(v) for v in t], p) for bn, h, t, p in bones], extras
