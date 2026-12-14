"""Ohren der Chibi-Figuren (Testrunde „Story“, Punkt 10 „Ohr komisch“): vorher wuchs jedes Ohr aus ein paar Feldern des
Kopf-Gitters und war nur eine flache Scheibe mit zackigem Rand. Jetzt ist jedes Ohr ein eigener glatter, geschlossener Körper aus
Ringen: runder Rand (oben und hinten kräftig), Mulde mit tieferem Gehörgang-Teil, weiches Ohrläppchen. Vorn ist es an der Wange
angewachsen, hinten läuft es in einem runden Bogen zum Kopf; das Ende steckt im Kopf. Lage, Drehung und Größe wie die Ohr-Form in
chibi_sdf (ear_frame), nach der sich Haare und Brillen richten.

Eigene Richtungen am Ohr: a = nach hinten (in der Ohrfläche), b = nach oben, c = aus der Ohrfläche heraus; Maße in Kopf-Einheiten
(× chibi_sdf.HEAD_K = Meter)."""

import math

import numpy as np

import chibi_sdf as S

# Umriss (a, b), von oben über hinten und das Ohrläppchen nach vorn: oben breit, unten schmal
OUTLINE = ((0.002, 0.0415), (0.019, 0.0365), (0.0325, 0.0215), (0.0355, 0.002), (0.029, -0.017), (0.0165, -0.0325), (0.002, -0.0405),
           (-0.0115, -0.0375), (-0.0205, -0.025), (-0.025, -0.004), (-0.0245, 0.016), (-0.0155, 0.0335))
LEAN = 9.0              # oben so viel Grad nach hinten geneigt
SEGMENTS = 40           # Ecken je Ring
MIDDLE = (0.002, 0.0)   # zu diesem Punkt laufen die Ringe zusammen
FRONT = 0.0085          # so dick steht der Rand nach vorn …
ROUND = 0.30            # … und so breit ist seine Rundung (Anteil vom Rand zur Mitte)
FRONT_RINGS = (0.08, 0.20, 0.32, 0.44, 0.54, 0.63, 0.71, 0.78, 0.85, 0.91, 0.96, 0.99)
# Mulde: Mitte (a, b), Halbmaße, Tiefe – und darin der tiefere Teil vor dem Gehörgang
HOLLOW = ((0.0015, 0.0055), (0.0215, 0.0262), 0.0098)
CONCHA = ((-0.0040, -0.0035), (0.0135, 0.0145), 0.0045)
# Rückseite: Rundung des Rands (Anteil vom Rand zur Mitte, so weit hinter der Ohrfläche) …
RIM_BACK = ((0.975, -0.0034), (0.925, -0.0062), (0.86, -0.0078))
# … dann im Bogen zum Ansatz am Kopf: Mitte (a, b), Halbmaße (nach hinten, nach oben)
ROOT = ((-0.0070, 0.0030), (0.0170, 0.0265))
ROOT_STEPS = (0.16, 0.34, 0.52, 0.70, 0.86, 1.0)
# Die untere Hälfte neigt sich zum Kopf (er wird zum Kinn hin schmaler): ab dieser Höhe, so stark; der Übergang ist rund
BEND, BEND_SOFT = (0.016, 0.34), 0.020
GROWN = (0.0020, 0.0060)   # so tief steckt der vordere Rand in der Wange; dafür rückt er höchstens so weit hinein


def _smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def _outline():
    """Umriss als glatte geschlossene Kurve, gleichmäßig verteilte Punkte."""
    p = np.array(OUTLINE)
    n = len(p)
    fine = []
    for i in range(n):
        p0, p1, p2, p3 = (p[(i + k) % n] for k in (-1, 0, 1, 2))
        for k in range(24):
            u = k / 24.0
            fine.append(0.5 * (2 * p1 + (p2 - p0) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u ** 2 + (3 * p1 - p0 - 3 * p2 + p3) * u ** 3))
    closed = np.array(fine + fine[:1])
    s = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(closed, axis=0), axis=1))])
    want = np.linspace(0.0, s[-1], SEGMENTS, endpoint=False)
    out = np.stack([np.interp(want, s, closed[:, k]) for k in range(2)], axis=1)
    a = math.radians(LEAN)
    return out @ np.array([[math.cos(a), -math.sin(a)], [math.sin(a), math.cos(a)]])


def _bowl(ab, center, radius):
    q = np.hypot((ab[:, 0] - center[0]) / radius[0], (ab[:, 1] - center[1]) / radius[1])
    return _smooth(1.0, 0.45, q)


def _front(ab, r):
    """Höhe der Vorderseite über der Ohrfläche an den Punkten ab, r = Anteil von der Mitte zum Rand."""
    edge = np.clip((1.0 - r) / ROUND, 0.0, 1.0)
    # vorn an der Wange flacher: das Ohr läuft dort in sie hinein
    thick = FRONT * (1.0 - 0.55 * _smooth(-0.004, -0.024, ab[:, 0]))
    h = thick * np.sqrt(np.maximum(1.0 - (1.0 - edge) ** 2, 0.0))
    for center, radius, depth in (HOLLOW, CONCHA):
        h = h - depth * _bowl(ab, center, radius)
    return h


def _left_ear(chin):
    """Ohr auf der linken Seite der Figur (+x): (Ecken in m, Vierecke)."""
    k = S.HEAD_K
    head = S.head_group(chin, with_nose=False, with_ears=False)
    center, n, _ = S.ear_frame(chin, 1)
    turn = math.radians(S.EAR_TURN)
    back, up = np.array((math.sin(turn), math.cos(turn), 0.0)), np.array((0.0, 0.0, 1.0))
    line, mid = _outline(), np.array(MIDDLE)

    def place(ab, c):
        return center + (back * ab[:, :1] + up * ab[:, 1:] + n * np.asarray(c)[:, None]) * k

    def bend(ab):
        d = BEND[0] - ab[:, 1]
        return -BEND[1] * np.where(d > BEND_SOFT, d - 0.5 * BEND_SOFT, np.maximum(d, 0.0) ** 2 / (2.0 * BEND_SOFT))

    # vorn an der Wange angewachsen: so weit muss der Rand dort zum Kopf hin rücken, bis er in der Wange steckt
    steps = np.linspace(0.0, GROWN[1], 31)
    inside = np.stack([head.eval_points(place(line, bend(line) - t)) < -GROWN[0] * k for t in steps])
    reach = np.where(inside.any(axis=0), steps[np.argmax(inside, axis=0)], GROWN[1])
    reach = reach * _smooth(0.002, -0.014, line[:, 0])
    for _ in range(4):
        reach = 0.25 * np.roll(reach, 1) + 0.5 * reach + 0.25 * np.roll(reach, -1)

    def sink(ab):
        return bend(ab) - reach[:len(ab)] * _smooth(0.004, -0.020, ab[:, 0])

    rings = []
    for r in FRONT_RINGS:
        ab = mid + (line - mid) * r
        rings.append(place(ab, _front(ab, np.full(SEGMENTS, r)) + sink(ab)))
    rings.append(place(line, sink(line)))
    for r, c in RIM_BACK:
        ab = mid + (line - mid) * r
        rings.append(place(ab, c + sink(ab)))
    # Ansatz am Kopf: Ellipse auf der Kopfform
    r_mid = S.project(head, place(np.array([ROOT[0]]), [0.0]))[0]
    out = S.normals(head, r_mid[None])[0]
    e_up = up - out * (up @ out)
    e_up /= np.linalg.norm(e_up)
    e_back = np.cross(e_up, out)
    e_back *= np.sign(e_back @ back)
    way = (line - mid) / np.array((0.030, 0.041))
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    foot = S.project(head, r_mid + (e_back * way[:, :1] * ROOT[1][0] + e_up * way[:, 1:] * ROOT[1][1]) * k)
    foot_n = S.normals(head, foot)
    side = foot - r_mid
    side -= foot_n * (side * foot_n).sum(axis=1, keepdims=True)
    side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-9)
    # vorn liegt der Ansatz ganz in der Wange (sonst käme er vor dem Ohr als zweite Falte heraus)
    foot = foot - foot_n * 0.012 * _smooth(0.55, -0.15, way[:, 0])[:, None]
    # Bogen vom Rand (läuft dort nach innen) zum Kopf (läuft dort flach nach außen aus)
    p0 = rings[-1]
    start = rings[-1] - rings[-2]
    start /= np.linalg.norm(start, axis=1, keepdims=True)
    far = np.linalg.norm(foot - p0, axis=1, keepdims=True)
    p1 = p0 + start * far * 0.45
    p2 = foot - side * far * 0.30 + foot_n * far * 0.22
    for t in ROOT_STEPS:
        rings.append((1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t ** 2 * p2 + t ** 3 * foot)
    # unter der Haut in derselben Richtung weiter
    down = foot - p2
    down /= np.linalg.norm(down, axis=1, keepdims=True)
    rings.append(foot + down * 0.010)
    verts = np.concatenate(rings + [place(mid[None], _front(mid[None], np.zeros(1)) + sink(mid[None])), (r_mid - out * 0.012)[None]])
    m, faces = SEGMENTS, []
    for i in range(len(rings) - 1):
        for j in range(m):
            j2 = (j + 1) % m
            faces.append([i * m + j, i * m + j2, (i + 1) * m + j2, (i + 1) * m + j])
    # Mitte vorn (in der Mulde) und hinten (im Kopf)
    first, last, end = len(verts) - 2, len(verts) - 1, (len(rings) - 1) * m
    for j in range(0, m, 2):
        faces.append([first, (j + 2) % m, (j + 1) % m, j])
        faces.append([last, end + j, end + (j + 1) % m, end + (j + 2) % m])
    faces = np.array(faces, np.int64)
    tri = np.concatenate([faces[:, [0, 1, 2]], faces[:, [0, 2, 3]]])
    o = verts - verts.mean(axis=0)
    if np.einsum("ij,ij->i", o[tri[:, 0]], np.cross(o[tri[:, 1]], o[tri[:, 2]])).sum() < 0.0:
        faces = faces[:, ::-1]
    return verts, faces


_made = {}


def ear_mesh(chin, s):
    """Ohr der Seite s (+1 = linke Seite der Figur): (Ecken in m, Vierecke) als geschlossener Körper, Außenseiten nach außen."""
    if chin not in _made:
        _made[chin] = _left_ear(chin)
    v, f = _made[chin]
    return (v, f) if s > 0 else (v * np.array((-1.0, 1.0, 1.0)), f[:, ::-1])
