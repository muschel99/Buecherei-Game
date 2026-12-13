"""Sperren der Erweiterungen (Story „Das Buch der Torgasse“): So sehen die Orte aus, bevor man sie herrichten lässt.

Fünf Modelle (assets/models/world/blockades/):
- alley.glb       Torbogen in der Gasse nach dem großen Sturm: abgebrochene Pfeiler, davor eine Bretterwand (man sieht den Garten
                  nicht), davor ein Schutthaufen aus Backsteinen, Bogensteinen und drei Balken – und der verlorene Regenschirm.
                  Ursprung wie alley_gate.glb (Mitte der Öffnung, Vorderseite der Pfeiler, +z in den Garten).
- passage.glb     Durchgang vom Laden in den Glasanbau: senkrechte Bretter im Bogen, zwei Querleisten, ein Schild. Ursprung: Mitte
                  des Durchgangs auf dem Ladenboden an der Innenseite der Ladenwand, +z in den Anbau, -z in den Laden.
- glass_door.glb  Gartentür des Glasanbaus von außen: drei Bretter über dem Türrahmen. Ursprung: Mitte der Öffnung auf der Schwelle
                  in der Wandmitte, +z in den Garten.
- cottage.glb     Holzhäuschen: Bretter vor Tür und den beiden vorderen Fenstern, an der Tür ein Zettel. Ursprung wie
                  garden_cottage.glb.
- terrace.glb     Platz vor der Tür: alte Kisten (an einer ein Zettel), ein Fass und ein zusammengerollter Teppich an der Hauswand.
                  Ursprung: Mitte an der Hauswand auf dem Gehweg, +z zur Straße.
- works.glb       Baustelle (solange die Handwerker arbeiten): zwei Böcke mit Brett, Werkzeugkiste, Eimer, Kalksack.
                  Ursprung: Mitte auf dem Boden.

Würde es in echt funktionieren? Die Bretterwand steckt mit ihren Riegeln in beiden Pfeilern, jedes Brett ist auf die Riegel genagelt;
die Steine liegen auf einem Haufen aus Erde und Mörtel (keiner schwebt); die Bretter an Tür und Fenstern liegen auf den Rahmen auf.
Alle Zettel und Schilder sind von Hand beschriftet (Testrunde „Story“: Schrift Caveat, tools/blender/fonts, Funktion sign).

Koordinaten: Godot (x rechts, y oben, z nach vorn) → Blender (x, -z, y).

Aufruf (Terminal, im Projektordner):
    blender -b --factory-startup --python tools/blender/build_storybook_blockades.py [-- --model=alley] [--render [--quick]] [--force]
"""

import math
import os
import random
import sys

from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import storybook_common as SC  # noqa: E402
import storybook_greenery as GR  # noqa: E402
import storybook_lib as SB  # noqa: E402
import storybook_town as T  # noqa: E402
from storybook_lib import Body  # noqa: E402

OUT = os.path.join(SC.ROOT, "assets", "models", "world", "blockades")
SOURCE = os.path.join(SC.ROOT, "assets", "models", "source")
UP = Vector((0.0, 0.0, 1.0))


def G(x, y, z):
    """Godot → Blender"""
    return Vector((x, -z, y))


def gbox(body, x0, x1, y0, y1, z0, z1, **kw):
    """Kasten nach Godot-Bereichen."""
    return body.box(G((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, z1 - z0, y1 - y0), **kw)


def mats(M):
    """Verwittertes Holz (grau-braun) in drei Tönen, Nägel, dunkle Rückwand."""
    mk = SC.make_material
    M["old_a"] = mk("Altes Brett A", (0.46, 0.37, 0.27), grain="wood", rough=0.92, vary=0.12, bump=0.35)
    M["old_b"] = mk("Altes Brett B", (0.40, 0.34, 0.28), grain="wood", rough=0.92, vary=0.12, bump=0.35)
    M["old_dark"] = mk("Altes Brett dunkel", (0.20, 0.15, 0.11), grain="wood", rough=0.95, vary=0.08, bump=0.2)
    M["nail"] = mk("Nagel", (0.24, 0.21, 0.19), grain="smooth", rough=0.6, metal=0.4, vary=0.1)
    M["rubble"] = mk("Schutt Erde", (0.56, 0.47, 0.38), grain="stone", rough=0.97, vary=0.1, bump=0.5)
    M["note"] = mk("Schild Papier", (0.94, 0.89, 0.76), grain="plaster", rough=0.95, vary=0.02, bump=0.05)
    M["ink"] = mk("Schild Tinte", (0.23, 0.15, 0.11), grain="smooth", rough=0.9, vary=0.02, bump=0.0)
    M["umbrella"] = mk("Regenschirm Stoff", (0.62, 0.17, 0.2), grain="fabric", rough=0.9, vary=0.04)
    M["tool_red"] = mk("Werkzeugkiste Rot", (0.6, 0.2, 0.16), grain="paint", rough=0.7, vary=0.05, bump=0.1)
    M["sack"] = mk("Kalksack", (0.82, 0.76, 0.64), grain="fabric", rough=0.95, vary=0.05)
    M["rug"] = mk("Alter Teppich", (0.52, 0.24, 0.2), grain="fabric", rough=0.97, vary=0.06)


def nail(body, x, y, z, out=-1.0):
    """Nagelkopf auf einer Fläche bei z (Godot), Kopf steht 4 mm vor (out = Richtung nach vorn)."""
    body.tube([G(x, y, z - out * 0.012), G(x, y, z + out * 0.004)], 0.009, segs=7)


def board(body, nails, a, b, width, z0, thick, rnd, out=-1.0, nail_in=0.07):
    """Brett von a nach b (x, y) quer vor einer Fläche: Rückseite bei z0, Dicke nach out; je Ende zwei Nägel."""
    z = z0 + out * thick / 2
    va, vb = Vector(a), Vector(b)
    d = (vb - va).normalized()
    n = Vector((-d.y, d.x))
    length = (vb - va).length
    ang = math.degrees(math.atan2(d.y, d.x))
    c = (va + vb) / 2
    m = Matrix.Translation(G(c.x, c.y, z)) @ Matrix.Rotation(-math.radians(ang), 4, "Y")
    body.box((0, 0, 0), (length, thick, width), step=0.3, dent=0.004, matrix=m)
    for end, s in ((va, 1.0), (vb, -1.0)):
        for k in (-1, 1):
            p = end + d * s * (nail_in + rnd.uniform(-0.01, 0.01)) + n * k * width * 0.27
            nail(nails, p.x, p.y, z0 + out * thick, out)


# --- Gasse: eingestürzter Torbogen ---

A, PIER, DEPTH = 0.98, 0.42, 0.42      # wie build_storybook_alley_gate.py
X_LEFT, X_RIGHT = -(A + PIER) - 0.015, A + PIER
FENCE_TOP = 2.72


def mound_height(x, z):
    """Höhe des Schutthaufens (Godot x, z ≤ 0 vor der Wand): hinten in der Mitte am höchsten, zu den Seiten und nach vorn flach."""
    side = max(0.0, 1.0 - abs((x - 0.12) / 1.5) ** 2.4)
    reach = 1.28 + 0.2 * noise.noise(Vector((x * 1.9, 7.7, 0.0))) - 0.12 * abs(x) ** 2
    front = max(0.0, 1.0 - (max(0.0, -z) / reach) ** 1.35)
    bumps = noise.noise(Vector((x * 2.3, z * 2.3, 4.1))) * 0.16
    return max(0.0, (1.05 + bumps) * (0.35 + 0.65 * side) * front * (0.25 + 0.75 * side))


def alley():
    M, C = T.house_scene("Sperre Gasse")
    mats(M)
    rnd = random.Random(71)
    walls, deco = C["walls"], C["deco"]
    # abgebrochene Pfeiler (Backstein, oben ausgezackt wie Ziegel-Schichten)
    b = Body("Pfeiler Rest", M["pub_side"], walls, seed=701, vary=0.03, bevel=0.008)
    left = [(X_LEFT, 0.0), (-A, 0.0), (-A, 1.95), (-A + 0.09, 1.95), (-A + 0.09, 2.18), (-A - 0.08, 2.18), (-A - 0.08, 2.48),
            (-A - 0.2, 2.48), (-A - 0.2, 2.85), (-A - 0.3, 2.85), (-A - 0.3, 3.15), (X_LEFT, 3.15)]
    right = [(A, 0.0), (X_RIGHT, 0.0), (X_RIGHT, 2.78), (A + 0.3, 2.78), (A + 0.3, 2.62), (A + 0.17, 2.62), (A + 0.17, 2.4),
             (A + 0.06, 2.4), (A + 0.06, 2.1), (A, 2.1)]
    for outline in (left, right):
        b.slab(outline, DEPTH, SC.front_matrix(0.0, 0.0, 0.0), dent=0.004)
    b.build()
    # Sockelsteine (wie am Torbogen) und einzelne lose Ziegel auf den Bruchkanten
    st = Body("Sockel", M["stone"], walls, seed=702, vary=0.08, bevel=0.01)
    gbox(st, X_LEFT, -A, 0.0, 0.26, -0.02, DEPTH + 0.02, step=0.3, dent=0.003)
    gbox(st, A, X_RIGHT + 0.02, 0.0, 0.26, -0.02, DEPTH + 0.02, step=0.3, dent=0.003)
    st.build()
    # Bretterwand: zwei Riegel (Enden 6 cm in den Pfeilern), Bretter davor, dichte dunkle Bretter dahinter
    back = Body("Bretterwand hinten", M["old_dark"], walls, seed=703, vary=0.05)
    gbox(back, -A - 0.0, A + 0.0, 0.02, 2.5, 0.262, 0.285, step=0.4, dent=0.002)
    back.build()
    rails = Body("Riegel", M["old_b"], walls, seed=704, vary=0.08, bevel=0.004)
    for y in (0.55, 2.05):
        gbox(rails, -A - 0.06, A + 0.06, y - 0.05, y + 0.05, 0.2, 0.26, step=0.4, dent=0.004)
    rails.build()
    fence = [Body("Bretter %s" % k, M[k], walls, seed=705 + i, vary=0.1, bevel=0.004) for i, k in enumerate(("old_a", "old_b"))]
    nails = Body("Nägel", M["nail"], walls, seed=708, vary=0.1)
    x = -A + 0.004
    i = 0
    while x < A - 0.05:
        w = min(rnd.uniform(0.13, 0.19), A - 0.004 - x)
        if A - x - w < 0.07:
            w = A - 0.004 - x
        top = FENCE_TOP - rnd.uniform(0.0, 0.16)
        cut = rnd.uniform(-0.04, 0.04)
        outline = [(x + 0.003, 0.02), (x + w - 0.003, 0.02), (x + w - 0.003, top + cut), (x + 0.003, top - cut)]
        fence[i % 2].slab(outline, 0.024, SC.front_matrix(0.0, 0.0, -0.175), dent=0.002)
        for y in (0.55, 2.05):
            for dx in (0.3, 0.7):
                nail(nails, x + w * dx, y + rnd.uniform(-0.015, 0.015), 0.175)
        x += w
        i += 1
    # ein Brett schräg darüber
    board(fence[1], nails, (-A + 0.05, 1.28), (A - 0.05, 1.86), 0.15, 0.1745, 0.026, rnd)
    # schmaler Spalt zwischen Pfeiler und Ecke der Bücherei: mit einem Brett zugestellt (sonst sähe man seitlich in den Garten)
    gbox(fence[0], X_RIGHT - 0.052, X_RIGHT - 0.026, 0.02, 2.45, -0.3, -0.022, step=0.4, dent=0.003)
    for f in fence:
        f.build()
    # Zettel an den Brettern
    sign(M, deco, Vector((0.27, 2.2)), 0.1745, 0.86, 0.4, ("Vorsicht, Steine!", "Hier ist erst mal Schluss."), rnd, tilt=-3.0, size=0.145, underline=0.58)
    nails.build()
    rubble(M, C, rnd)
    weeds(M, deco)
    env(M, C, 1.4)
    return M, C, []


def sign(M, coll, at, z, w, h, lines, rnd, tilt=0.0, size=0.12, out=-1.0, underline=0.0, turn=0.0):
    """Handgeschriebener Zettel (Wunsch der Entwicklerin: „Schilder an Erweiterungen mit Handschrift“), an den oberen Ecken angenagelt:
    Rückseite bei z, Vorderseite nach -z (out = 1: nach +z); at = Mitte (x, y). Schrift Caveat wie mit dem Pinsel geschrieben; die
    erste Zeile groß (size), alle weiteren kleiner. underline = Breite eines schwungvollen Strichs unter der ersten Zeile (0 = keiner),
    turn = Drehung um die Senkrechte (Grad, wie crate)."""
    # Ebene zum Betrachter, Schrift von dort lesbar: lokal x nach rechts, y nach oben, z zum Betrachter
    if out < 0:
        basis = Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    else:
        basis = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    m = Matrix.Translation(G(at.x, at.y, z)) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ basis @ Matrix.Rotation(math.radians(tilt), 4, "Z")
    b = Body("Schild", M["note"], coll, seed=730, vary=0.02, bevel=0.003)
    # Rand von Hand zugeschnitten: ringsum leicht unregelmäßig
    edge = []
    for (x0, y0), (x1, y1) in (((-w / 2, -h / 2), (w / 2, -h / 2)), ((w / 2, -h / 2), (w / 2, h / 2)), ((w / 2, h / 2), (-w / 2, h / 2)),
                               ((-w / 2, h / 2), (-w / 2, -h / 2))):
        for k in range(4):
            edge.append((x0 + (x1 - x0) * k / 4 + rnd.uniform(-0.004, 0.004), y0 + (y1 - y0) * k / 4 + rnd.uniform(-0.004, 0.004)))
    b.slab(edge, 0.012, m, dent=0.0)
    b.build()
    t = Body("Schild Schrift", M["ink"], coll, seed=731, vary=0.02)
    small = size * 0.66
    heights = [size if k == 0 else small for k in range(len(lines))]
    total = sum(heights) * 0.92
    y = total / 2
    for k, line in enumerate(lines):
        y -= heights[k] * 0.70
        wide = t.text(line, heights[k], 0.003, m @ Matrix.Translation((0, y, 0.0115)) @ Matrix.Rotation(math.radians(rnd.uniform(-0.6, 1.4)), 4, "Z"),
                      font=SB.HAND_FONT, jitter=0.025, resolution=4, spacing=0.4, bold=0.012)
        print("   Schild „%s“: %.2f m breit (Zettel %.2f)" % (line, wide, w))
        if k == 0 and underline > 0.0:
            n = 14
            line_y = y - heights[k] * 0.2
            top, low = [], []
            for i in range(n + 1):
                u = i / n
                x = (u - 0.5) * underline
                yy = line_y + math.sin(u * 5.2) * size * 0.035 + u * size * 0.05
                thick = size * 0.028 * math.sin(math.pi * min(1.0, 0.12 + u * 0.95)) + size * 0.008
                top.append((x, yy + thick))
                low.append((x, yy - thick))
            t.slab(low + top[::-1], 0.003, m @ Matrix.Translation((0, 0, 0.0115)), dent=0.0)
        y -= heights[k] * 0.22
    t.build()
    n = Body("Schild Nägel", M["nail"], coll, seed=732, vary=0.1)
    for sx in (-1, 1):
        p = m @ Vector((sx * (w / 2 - 0.028), h / 2 - 0.03, 0.0))
        n.tube([p - m.to_3x3() @ Vector((0, 0, 0.002)), p + m.to_3x3() @ Vector((0, 0, 0.016))], 0.007, segs=8)
    n.build()


def rubble(M, C, rnd):
    """Schutthaufen: fester Kern (Erde und Mörtel), darauf Ziegel und Bogensteine (jeder ein Stück eingesunken), drei Balken, Schirm."""
    deco = C["deco"]
    core = Body("Schutt", M["rubble"], deco, seed=710, vary=0.05)
    nx, nz = 26, 16
    x0, x1, z0, z1 = X_LEFT + 0.02, X_RIGHT - 0.01, -1.5, 0.17
    grid = {}
    bm = core.bm
    for ix in range(nx + 1):
        for iz in range(nz + 1):
            gx, gz = x0 + (x1 - x0) * ix / nx, z0 + (z1 - z0) * iz / nz
            if abs(gx) > A - 0.01:
                gz = min(gz, -0.021)    # vor den Pfeilern endet er an der Mauer
            h = mound_height(gx, min(gz, 0.0))
            edge = ix in (0, nx) or iz == 0
            grid[(ix, iz, 1)] = bm.verts.new(G(gx, -0.03 if edge else h - 0.02, gz))
            grid[(ix, iz, 0)] = bm.verts.new(G(gx, -0.12, gz))
    faces = []
    for ix in range(nx):
        for iz in range(nz):
            q = [(ix, iz), (ix + 1, iz), (ix + 1, iz + 1), (ix, iz + 1)]
            faces.append(bm.faces.new([grid[(a, b, 1)] for a, b in q]))
            faces.append(bm.faces.new([grid[(a, b, 0)] for a, b in reversed(q)]))
    for ix in range(nx):
        for iz in (0, nz):
            a, b2 = (ix, iz), (ix + 1, iz)
            faces.append(bm.faces.new((grid[(*a, 0)], grid[(*b2, 0)], grid[(*b2, 1)], grid[(*a, 1)])))
    for iz in range(nz):
        for ix in (0, nx):
            a, b2 = (ix, iz), (ix, iz + 1)
            faces.append(bm.faces.new((grid[(*a, 0)], grid[(*b2, 0)], grid[(*b2, 1)], grid[(*a, 1)])))
    core._finish_island(list(grid.values()), faces)
    core.build()

    def on_mound(x, z, sink):
        h = mound_height(x, z)
        e = 0.06
        dx = (mound_height(x + e, z) - mound_height(x - e, z)) / (2 * e)
        dz = (mound_height(x, z + e) - mound_height(x, z - e)) / (2 * e)
        n = G(-dx, 1.0, -dz).normalized()
        return G(x, h, z) + n * sink, n

    bricks = Body("Schutt Ziegel", M["terra"], deco, seed=711, vary=0.14, bevel=0.008)
    dark = Body("Schutt Ziegel alt", M["pot_dark"], deco, seed=712, vary=0.12, bevel=0.008)
    for k in range(290):
        x = rnd.uniform(-1.28, 1.28)
        z = -rnd.uniform(0.0, 1.5) ** 0.9
        if mound_height(x, z) < 0.02 and rnd.random() < 0.75:
            continue
        if abs(x) > A - 0.15 and z > -0.2:
            z = -0.2
        z = min(z, -0.1)
        p, n = on_mound(x, z, 0.012)
        yaw = rnd.uniform(0, 360)
        half = rnd.random() < 0.3
        q = n.to_track_quat("Z", "Y").to_matrix().to_4x4()
        m = Matrix.Translation(p) @ q @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Rotation(
            math.radians(rnd.uniform(-16, 16)), 4, "X") @ Matrix.Rotation(math.radians(rnd.uniform(-14, 14)), 4, "Y")
        body = dark if rnd.random() < 0.28 else bricks
        body.box((0, 0, 0), (0.22 * (0.55 if half else 1.0), 0.108, 0.07), step=0.12, dent=0.006, dent_scale=8.0, matrix=m)
    bricks.build()
    dark.build()
    # Mörtelbrocken und Steinchen dazwischen
    chips = Body("Schutt Brocken", M["curb"], deco, seed=717, vary=0.12)
    for k in range(170):
        x, z = rnd.uniform(-1.3, 1.3), -rnd.uniform(0.12, 1.55)
        p, n = on_mound(x, z, 0.004)
        r = rnd.uniform(0.018, 0.05)
        chips.blob(p, r, subdiv=1, lump=0.35, scale=(1.0, rnd.uniform(0.7, 1.0), rnd.uniform(0.55, 0.8)))
    chips.build()
    # Bogensteine (Sandstein-Keile) des alten Torbogens
    stones = Body("Schutt Bogensteine", M["stone"], deco, seed=713, vary=0.08, bevel=0.012)
    for x, z, yaw, tilt in ((-0.72, -0.62, 20, 14), (0.55, -0.95, -40, -10), (0.9, -0.5, 75, 18), (-0.25, -1.12, 8, 6), (-1.05, -0.35, -62, 20)):
        p, n = on_mound(x, z, 0.06)
        q = n.to_track_quat("Z", "Y").to_matrix().to_4x4()
        m = Matrix.Translation(p) @ q @ Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Rotation(math.radians(tilt), 4, "X")
        wedge = [(-0.1, -0.13), (0.1, -0.13), (0.145, 0.13), (-0.145, 0.13)]
        stones.slab(wedge, 0.2, m @ Matrix.Translation((0, 0, -0.1)), dent=0.006)
    stones.build()
    # drei Balken: unten im Haufen, oben an die Bretterwand gelehnt bzw. quer liegend
    beams = Body("Schutt Balken", M["old_b"], deco, seed=714, vary=0.08, bevel=0.008)
    beams.span(G(-0.35, 0.1, -1.18), G(-0.82, 1.72, 0.075), 0.12, 0.14, dent=0.006)
    beams.span(G(0.98, 0.16, -1.12), G(0.42, 1.36, 0.06), 0.11, 0.13, dent=0.006)
    beams.span(G(-1.2, mound_height(-1.2, -0.7) + 0.11, -0.78), G(0.2, mound_height(0.2, -0.72) + 0.03, -0.66), 0.11, 0.12, dent=0.006)
    beams.build()
    # der Regenschirm (zugeklappt, steckt mit der Spitze im Haufen)
    tip = G(0.62, mound_height(0.62, -0.42) - 0.08, -0.42)
    d = G(0.22, 1.0, -0.38).normalized()
    stick = Body("Schirm Stock", M["wood"], deco, seed=715, vary=0.03)
    side = d.cross(UP).normalized()
    top = tip + d * 0.82
    hook = [top + side * (0.045 * (1 - math.cos(t))) + d * 0.045 * math.sin(t) for t in [math.pi * k / 8 for k in range(9)]]
    stick.tube([tip, tip + d * 0.4, top] + hook[1:] + [hook[-1] - d * 0.03], 0.011, segs=8, round_ends=True)
    stick.build()
    cloth = Body("Schirm Stoff", M["umbrella"], deco, seed=716, vary=0.04)
    rot = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
    prof = [(0.0, 0.06), (0.016, 0.07), (0.034, 0.2), (0.046, 0.36), (0.05, 0.5), (0.038, 0.56), (0.0, 0.57)]
    n0 = len(cloth.bm.verts)
    cloth.lathe(prof, (0, 0, 0), segs=20, wave=0.16, waves=8)
    cloth.bm.verts.ensure_lookup_table()
    for v in cloth.bm.verts[n0:]:
        v.co = Matrix.Translation(tip) @ rot @ v.co
    cloth.build()


def weeds(M, coll):
    """Grasbüschel im Schutt und am Fuß der Pfeiler."""
    GR.plant_palette(M)
    spots = [(-1.18, -0.55, 0.22), (1.12, -0.85, 0.26), (0.1, -1.3, 0.2), (-0.62, -1.2, 0.18), (0.3, -0.25, 0.2), (1.2, -0.16, 0.24)]
    for k, (x, z, h) in enumerate(spots):
        p = GR.Plant(M, coll, seed=760 + k)
        GR.grass_tuft(p, blades=16, height=h, flowers=("cream_flower", "gold_flower") if k % 2 == 0 else None)
        y = max(0.0, mound_height(x, z) - 0.02)
        for body in p.bodies.values():
            for v in body.bm.verts:
                v.co += G(x, y, z)
        p.build(sway_height=0.25)


def env(M, C, half):
    """Vorschau-Umgebung: Boden und Wände links und rechts (nicht im Spiel)."""
    for name, lo, hi, mat in (("Boden", (-4.0, -0.05, -4.0), (4.0, 0.0, 4.0), "slab"),
                              ("Wand links", (-half - 0.6, 0.0, -3.0), (-half - 0.015, 5.0, 1.6), "pub_brick"),
                              ("Wand rechts", (half + 0.05, 0.0, -3.0), (half + 0.6, 4.0, -0.13), "brick")):
        e = Body(name, M[mat], C["env"], seed=1)
        e.box(G(*[(a + b) / 2 for a, b in zip(lo, hi)]), (hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1]))
        e.build()


# --- Durchgang Laden → Glasanbau ---

PASS_HALF, SPRING, RISE = 1.2 - 0.025 - 0.006, 2.0, 0.45 - 0.025 - 0.006


def arch_y(x, inset=0.0):
    """Unterkante des Bogens an der Stelle x (Höhe)."""
    t = max(0.0, 1.0 - (x / (PASS_HALF - inset + 1e-6)) ** 2)
    return SPRING + (RISE - inset) * math.sqrt(t)


def passage():
    M, C = T.house_scene("Sperre Durchgang")
    mats(M)
    rnd = random.Random(72)
    coll = C["shop"]
    planks = [Body("Bretter %s" % k, M[k], coll, seed=801 + i, vary=0.1, bevel=0.003) for i, k in enumerate(("old_a", "old_b"))]
    nails = Body("Nägel", M["nail"], coll, seed=804, vary=0.1)
    # Rückwand (dicht, kein Licht und kein Blick durch die Fugen)
    back = Body("Rückwand", M["old_dark"], coll, seed=803, vary=0.04)
    n = 24
    outline = [(-PASS_HALF, 0.014), (PASS_HALF, 0.014)] + [(PASS_HALF * math.cos(math.pi * k / n), SPRING + RISE * math.sin(math.pi * k / n))
                                                         for k in range(n + 1)]
    back.slab(outline, 0.02, SC.front_matrix(0.0, 0.0, -0.1085), dent=0.0)
    back.build()
    # senkrechte Bretter, oben dem Bogen nach geschnitten
    x = -PASS_HALF
    i = 0
    while x < PASS_HALF - 0.01:
        w = min(rnd.uniform(0.15, 0.21), PASS_HALF - x)
        if PASS_HALF - x - w < 0.08:
            w = PASS_HALF - x
        a, b = x + 0.003, x + w - 0.003
        tops = [(b + (a - b) * k / 4, arch_y(b + (a - b) * k / 4) - 0.004) for k in range(5)]
        planks[i % 2].slab([(a, 0.016), (b, 0.016)] + tops, 0.022, SC.front_matrix(0.0, 0.0, -0.086), dent=0.0015)
        x += w
        i += 1
    for y in (0.42, 1.62):
        x = -PASS_HALF + 0.06
        board(planks[1], nails, (-PASS_HALF + 0.01, y), (PASS_HALF - 0.01, y + rnd.uniform(-0.02, 0.02)), 0.13, 0.0855, 0.026, rnd)
        for k in range(6):
            nail(nails, -0.95 + k * 0.38 + rnd.uniform(-0.03, 0.03), y + rnd.uniform(-0.02, 0.02), 0.0595)
    board(planks[0], nails, (-PASS_HALF + 0.12, 0.58), (PASS_HALF - 0.12, 1.47), 0.12, 0.0845, 0.024, rnd)
    for p in planks:
        p.build()
    nails.build()
    sign(M, coll, Vector((0.0, 1.93)), 0.0855, 0.96, 0.4, ("Vorsicht, Scherben!", "– H. Quast"), rnd, tilt=2.0, size=0.145, underline=0.66)
    for name, lo, hi in (("Boden", (-3, -0.05, -3), (3, 0.0, 0.3)),):
        e = Body(name, M["wood"], C["env"], seed=1)
        e.box(G(*[(a + b) / 2 for a, b in zip(lo, hi)]), (hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1]))
        e.build()
    return M, C, []


# --- Gartentür des Glasanbaus und Holzhäuschen ---

def glass_door():
    M, C = T.house_scene("Sperre Glastür")
    mats(M)
    rnd = random.Random(73)
    coll = C["shop"]
    wood = [Body("Bretter %s" % k, M[k], coll, seed=811 + i, vary=0.1, bevel=0.004) for i, k in enumerate(("old_a", "old_b"))]
    nails = Body("Nägel", M["nail"], coll, seed=814, vary=0.1)
    z = 0.102                        # knapp vor der Außenfläche der Wand (Wandmitte + halbe Dicke)
    board(wood[0], nails, (-0.74, 0.42), (0.74, 0.5), 0.16, z, 0.026, rnd, out=1.0, nail_in=0.05)
    board(wood[1], nails, (-0.74, 1.46), (0.74, 1.38), 0.16, z, 0.026, rnd, out=1.0, nail_in=0.05)
    board(wood[1], nails, (-0.7, 0.62), (0.7, 1.28), 0.14, z, 0.024, rnd, out=1.0, nail_in=0.05)
    for w in wood:
        w.build()
    nails.build()
    e = Body("Wand", M["frame"], C["env"], seed=1)
    gbox(e, -0.8, 0.8, 0.0, 2.1, -0.1, 0.1)
    e.build()
    return M, C, []


def cottage():
    """Maße wie build_storybook_cottage.py: Vorderwand bei z = +2,2 (Godot), Boden 0,15, Tür 0,9 × 1,95, Fenster x = ±1,8, Brüstung 0,9."""
    M, C = T.house_scene("Sperre Häuschen")
    mats(M)
    rnd = random.Random(74)
    coll = C["shop"]
    wood = [Body("Bretter %s" % k, M[k], coll, seed=821 + i, vary=0.1, bevel=0.004) for i, k in enumerate(("old_a", "old_b"))]
    nails = Body("Nägel", M["nail"], coll, seed=824, vary=0.1)
    f, z = 0.15, 2.2 + 0.052        # vor den Zierleisten von Tür und Fenster
    board(wood[0], nails, (-0.56, f + 0.5), (0.56, f + 0.4), 0.15, z, 0.026, rnd, out=1.0, nail_in=0.05)
    board(wood[1], nails, (-0.56, f + 1.42), (0.56, f + 1.52), 0.15, z, 0.026, rnd, out=1.0, nail_in=0.05)
    board(wood[0], nails, (-0.56, f + 0.66), (0.56, f + 1.27), 0.14, z, 0.024, rnd, out=1.0, nail_in=0.05)
    for sx in (-1.8, 1.8):
        y = f + 0.9
        board(wood[1], nails, (sx - 0.41, y + 0.2), (sx + 0.41, y + 0.27), 0.14, z, 0.024, rnd, out=1.0, nail_in=0.035)
        board(wood[0], nails, (sx - 0.41, y + 0.7), (sx + 0.41, y + 0.62), 0.14, z, 0.024, rnd, out=1.0, nail_in=0.035)
    for w in wood:
        w.build()
    nails.build()
    # Zettel an der Tür, zwischen den Brettern über Eck angenagelt (liegt auf den beiden oberen Brettern auf)
    sign(M, coll, Vector((-0.02, f + 1.3)), z + 0.0265, 0.66, 0.34, ("Baufällig!", "Bitte nicht wackeln."), rnd, tilt=3.0, size=0.15, out=1.0,
         underline=0.4)
    e = Body("Wand", M["frame"], C["env"], seed=1)
    gbox(e, -2.9, 2.9, 0.0, 2.6, 2.0, 2.2)
    e.build()
    return M, C, []


# --- Platz vor der Tür, Baustelle ---

def crate(body, at, size, turn, rnd, slats=3):
    """Offene Lattenkiste: vier Eckpfosten, je Seite slats Latten, Boden aus Brettern. at = Mitte auf dem Boden (Godot), turn = Grad."""
    w, h, d = size
    m = Matrix.Translation(G(*at)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
    t = 0.014
    for sx in (-1, 1):
        for sy in (-1, 1):
            body.box((sx * (w / 2 - t - 0.012), sy * (d / 2 - t - 0.012), h / 2), (0.024, 0.024, h - 0.004), step=0.3, dent=0.001, matrix=m)
    sh = h / slats
    for k in range(slats):
        z = sh * (k + 0.5)
        bh = sh - 0.016
        for s in (-1, 1):
            body.box((0, s * (d / 2 - t / 2), z), (w, t, bh), step=0.3, dent=0.002, matrix=m)
            body.box((s * (w / 2 - t / 2), 0, z), (t, d - 2 * t - 0.001, bh), step=0.3, dent=0.002, matrix=m)
    n = 4
    for k in range(n):
        x = -w / 2 + t + (w - 2 * t) * (k + 0.5) / n
        body.box((x, 0, 0.018), ((w - 2 * t) / n - 0.006, d - 2 * t - 0.002, 0.014), step=0.3, dent=0.001, matrix=m)


def terrace():
    M, C = T.house_scene("Sperre Platz vor der Tür")
    mats(M)
    rnd = random.Random(75)
    coll = C["deco"]
    a = Body("Kisten A", M["old_a"], coll, seed=831, vary=0.1, bevel=0.002)
    crate(a, (-0.62, 0.0, 0.3), (0.62, 0.36, 0.42), 4.0, rnd)
    a.build()
    b = Body("Kisten B", M["old_b"], coll, seed=832, vary=0.1, bevel=0.002)
    crate(b, (-0.56, 0.362, 0.29), (0.5, 0.3, 0.36), -11.0, rnd)
    crate(b, (0.02, 0.0, 0.34), (0.46, 0.3, 0.36), 18.0, rnd)
    b.build()
    # Zettel an der Vorderseite der unteren Kiste (die Kiste steht 4 Grad gedreht)
    sign(M, coll, Vector((-0.62 + 0.211 * math.sin(math.radians(4.0)), 0.262)), 0.3 + 0.211 * math.cos(math.radians(4.0)), 0.5, 0.17,
         ("Kommt noch weg!",), rnd, tilt=-2.5, size=0.09, out=1.0, turn=4.0)
    # Fass mit Deckel, zwei Reifen
    cx, cz = 0.56, 0.31
    staves = Body("Fass", M["old_a"], coll, seed=833, vary=0.06, bevel=0.002)
    staves.lathe([(0.0, 0.0), (0.2, 0.0), (0.235, 0.15), (0.245, 0.3), (0.235, 0.45), (0.2, 0.6), (0.185, 0.6), (0.185, 0.575), (0.0, 0.575)],
                 G(cx, 0.0, cz), segs=24)
    staves.build()
    hoops = Body("Fass Reifen", M["iron"], coll, seed=834, vary=0.05)
    for y, r in ((0.13, 0.2335), (0.47, 0.2335)):
        hoops.lathe([(r - 0.012, -0.018), (r + 0.004, -0.018), (r + 0.006, 0.018), (r - 0.012, 0.018)], G(cx, y, cz), segs=24)
    hoops.build()
    # zusammengerollter Teppich: liegt vor den Kisten auf dem Boden
    rug = Body("Teppichrolle", M["rug"], coll, seed=835, vary=0.04)
    rug.tube([G(-0.95, 0.075, 0.64), G(0.12, 0.075, 0.68)], 0.075, segs=16)
    rug.build()
    string = Body("Teppich Schnur", M["sack"], coll, seed=836, vary=0.05)
    for x in (-0.72, -0.12):
        zc = 0.64 + (x + 0.95) / 1.07 * 0.04
        ring = [G(x, 0.075 + 0.077 * math.sin(2 * math.pi * k / 18), zc + 0.077 * math.cos(2 * math.pi * k / 18)) for k in range(18)]
        T.loop_tube(string, ring, 0.005, segs=6, axis=(1, 0, 0))
    string.build()
    env(M, C, 2.5)
    return M, C, []


def works():
    M, C = T.house_scene("Baustelle")
    mats(M)
    rnd = random.Random(76)
    coll = C["deco"]
    wood = Body("Böcke", M["wood"], coll, seed=841, vary=0.06, bevel=0.003)
    top = 0.52
    for sx in (-0.42, 0.42):
        gbox(wood, sx - 0.035, sx + 0.035, top - 0.08, top, -0.24, 0.24, step=0.3, dent=0.002)
        for sz in (-1, 1):
            for lean in (-1, 1):
                wood.span(G(sx + lean * 0.13, 0.0, sz * 0.19), G(sx + lean * 0.028, top - 0.03, sz * 0.19), 0.034, 0.026, dent=0.001)
            wood.span(G(sx - 0.1, 0.17, sz * 0.19), G(sx + 0.1, 0.17, sz * 0.19), 0.02, 0.03, dent=0.001)
    for k, z in enumerate((-0.14, 0.02)):
        gbox(wood, -0.72 + 0.05 * k, 0.74, top + 0.0005, top + 0.024, z - 0.07, z + 0.07, step=0.4, dent=0.002)
    wood.build()
    # Werkzeugkiste auf den Brettern
    box = Body("Werkzeugkiste", M["tool_red"], coll, seed=842, vary=0.03, bevel=0.004)
    ty = top + 0.0245
    gbox(box, -0.22, 0.2, ty, ty + 0.15, -0.14, 0.04, step=0.3, dent=0.001)
    gbox(box, -0.232, 0.212, ty + 0.1505, ty + 0.185, -0.152, 0.052, step=0.3, dent=0.001)
    box.build()
    grip = Body("Griff", M["iron"], coll, seed=843, vary=0.03)
    grip.tube([G(-0.09, ty + 0.18, -0.05), G(-0.09, ty + 0.225, -0.05), G(0.07, ty + 0.225, -0.05), G(0.07, ty + 0.18, -0.05)], 0.007, segs=8, smooth=1)
    grip.build()
    # Eimer (mit Boden und Henkel) und Kalksack daneben
    pail = Body("Eimer", M["zinc"], coll, seed=844, vary=0.03)
    pail.lathe([(0.0, 0.0), (0.095, 0.0), (0.135, 0.24), (0.143, 0.245), (0.143, 0.255), (0.13, 0.25), (0.09, 0.02), (0.0, 0.02)], G(0.62, 0.0, 0.45), segs=24)
    h = [G(0.62 + 0.137 * math.cos(t), 0.235 + 0.13 * math.sin(t), 0.45) for t in [math.pi * k / 12 for k in range(13)]]
    pail.tube(h, 0.004, segs=6)
    pail.build()
    sack = Body("Kalksack", M["sack"], coll, seed=845, vary=0.03)
    n0 = len(sack.bm.verts)
    sack.box((0, 0, 0), (0.5, 0.31, 0.2), step=0.03, dent=0.01, dent_scale=6.0)
    sack.bm.verts.ensure_lookup_table()
    for v in sack.bm.verts[n0:]:      # prall in der Mitte, flach an den Nähten (wie ein gefüllter Sack); unten liegt er auf
        u, w = v.co.x / 0.25, v.co.y / 0.155
        k = (1.0 - 0.75 * min(1.0, abs(u)) ** 4) * (1.0 - 0.75 * min(1.0, abs(w)) ** 4)
        v.co.z = max(v.co.z * (0.12 + 0.88 * k), -0.07)
        v.co = Matrix.Translation(G(-0.34, 0.068, 0.47)) @ Matrix.Rotation(math.radians(7), 4, "Z") @ v.co
    sack.build()
    env(M, C, 2.5)
    return M, C, []


MODELS = {"alley": alley, "passage": passage, "glass_door": glass_door, "cottage": cottage, "terrace": terrace, "works": works}
VIEWS = {
    "alley": {"sperre_gasse": ((0.5, 4.6, 1.6), (0.0, 0.2, 1.2), 30, (1000, 1200)), "sperre_gasse_nah": ((-0.9, 2.6, 1.4), (0.2, 0.2, 0.7), 35, (1000, 1000))},
    "passage": {"sperre_durchgang": ((0.4, 4.2, 1.6), (0.0, 0.0, 1.2), 32, (1000, 1000))},
    "glass_door": {"sperre_glastuer": ((0.6, -3.2, 1.5), (0.0, 0.0, 1.0), 32, (800, 900))},
    "cottage": {"sperre_haeuschen": ((1.2, -7.5, 1.6), (0.0, -2.0, 1.2), 32, (1200, 700))},
    "terrace": {"sperre_platz": ((1.2, -2.6, 1.5), (-0.1, -0.3, 0.3), 32, (1100, 800))},
    "works": {"baustelle": ((1.4, -2.4, 1.4), (0.0, 0.0, 0.3), 32, (1100, 800))},
}


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = [a.split("=", 1)[1].split(",") for a in args if a.startswith("--model=")]
    for key, build in MODELS.items():
        if only and key not in only[0]:
            continue
        print("\n== %s ==" % key)
        blend = os.path.join(SOURCE, "blockade_%s_storybook.blend" % key)
        T.run(build, blend, blend.replace(".blend", ".stamp"), os.path.join(OUT, key + ".glb"), VIEWS[key], "build_storybook_blockades.py")
