"""Herrn Quasts alte Buchwerkstatt im Hinterzimmer (seit der Testrunde nach Zettel 04 der Oase, Zettel 06): Werkbank,
Buchpresse, Werkzeugbrett für die Wand, Werkstattregal mit Leim und Papier und der alte, verhängte Spiegel (gehört zur
Geschichte, Zettel 08 – fest zur Bücherei gehörig wie das Tablet, aber frei umstellbar).
Normale Möbel: Sie stehen beim Spielstart im Hinterzimmer und lassen sich im Gestaltungsmodus umstellen oder wegräumen.
Jedes Objekt: Beschreibung + Bau-Funktion (storybook_furniture, Vorderseite -y). Kein Stil-Merkmal.
Bauen: tools/build_furniture.sh --style=workshop
"""

import math

import bmesh
from mathutils import Matrix, Vector

import storybook_furniture as F

STYLE = []
BEECH = (0.8, 0.64, 0.46)
OAK = (0.66, 0.48, 0.3)
WALNUT = (0.42, 0.28, 0.18)
WOODS = [("beech", "Buche", BEECH), ("oak", "Eiche", OAK), ("walnut", "Nussbaum", WALNUT)]
IRON = (0.15, 0.15, 0.16)
BOOK_COLORS = [(0.55, 0.18, 0.16), (0.16, 0.3, 0.22), (0.2, 0.24, 0.38), (0.62, 0.5, 0.3), (0.45, 0.3, 0.22)]
PAPER = [(0.93, 0.89, 0.8), (0.72, 0.36, 0.3), (0.32, 0.42, 0.6), (0.82, 0.7, 0.45)]


def wood(k, color=BEECH, slot="wood"):
    return k.mat(slot, color, grain="wood", rough=0.62, vary=0.07, bump=0.1)


def iron(k, color=IRON, slot="iron"):
    return k.mat(slot, color, grain="smooth", rough=0.45, metal=0.55, vary=0.06, bump=0.05)


def books_mats(k):
    k.mat("cover", (1, 1, 1), grain="paint", rough=0.7, vary=0.0, bump=0.05)
    k.mat("pages", (0.93, 0.88, 0.76), grain="paint", rough=0.85, vary=0.04)


def wood_variants(slot="wood"):
    return [(vid, name, {slot: col}) for vid, name, col in WOODS]


def lying_book(cover, pages, x0, y, z_bottom, size, tint, turn=0.0):
    """Ein liegendes Buch: size = (Dicke, Tiefe, Höhe) wie F.book; links bei x0, Unterseite bei z_bottom."""
    t = size[0]
    F.book(cover, pages, (x0, y, z_bottom + t / 2), size, turn=turn, tint=tint, tilt=90.0)


def drape(b, nu, nv, at, thickness):
    """Tuch als geschlossener Körper: at(u, v) -> Punkt der Außenseite (u, v = 0..1); die Dicke geht nach innen
    (gegen die Normale aus den Ableitungen). Wie Body.sheet, nur frei gebogen (über einen Rahmen gelegt)."""
    bm = b.bm
    eps = 1e-3

    def normal(u, v):
        du = (at(min(u + eps, 1.0), v) - at(max(u - eps, 0.0), v))
        dv = (at(u, min(v + eps, 1.0)) - at(u, max(v - eps, 0.0)))
        return du.cross(dv).normalized()

    front = [[None] * (nv + 1) for _ in range(nu + 1)]
    back = [[None] * (nv + 1) for _ in range(nu + 1)]
    for i in range(nu + 1):
        for j in range(nv + 1):
            u, v = i / nu, j / nv
            p = at(u, v)
            front[i][j] = bm.verts.new(p)
            back[i][j] = bm.verts.new(p - normal(u, v) * thickness)
    faces = []
    for i in range(nu):
        for j in range(nv):
            faces.append(bm.faces.new((front[i][j], front[i + 1][j], front[i + 1][j + 1], front[i][j + 1])))
            faces.append(bm.faces.new((back[i][j + 1], back[i + 1][j + 1], back[i + 1][j], back[i][j])))
    for i in range(nu):
        for j in (0, nv):
            faces.append(bm.faces.new((front[i][j], back[i][j], back[i + 1][j], front[i + 1][j])))
    for j in range(nv):
        for i in (0, nu):
            faces.append(bm.faces.new((front[i][j], front[i][j + 1], back[i][j + 1], back[i][j])))
    b._finish_island([v for row in front + back for v in row], faces, None)
    return faces


# --- Werkbank ---

def build_workbench(k):
    """Schwere Werkbank: dicke Platte, Vorderzange mit Spindel und Knebel, unten ein Brett mit alten Büchern."""
    wood(k)
    iron(k)
    books_mats(k)
    W, D, H = 1.3, 0.62, 0.86
    top_t = 0.06
    leg = 0.075
    lx, ly = 0.56, 0.23
    under = H - top_t
    frame = k.part("Gestell", "wood", bevel=0.006)
    for x in (-lx, lx):
        for y in (-ly, ly):
            frame.box((x, y, (under + 0.005) / 2), (leg, leg, under + 0.005), step=0.3, dent=0.0012)
    # Zargen unter der Platte (vorn/hinten und an den Seiten, in die Beine gezapft; 2 mm hinter der Außenseite der Beine)
    for y in (-1, 1):
        frame.box((0, y * (ly + leg / 2 - 0.017), under - 0.045), (2 * lx, 0.03, 0.09), step=0.3, dent=0.001)
    for x in (-1, 1):
        frame.box((x * (lx + leg / 2 - 0.017), 0, under - 0.045), (0.03, 2 * ly, 0.09), step=0.3, dent=0.001)
    # untere Riegel an den Seiten und das Ablagebrett darauf (schmaler als der Abstand der Beine)
    for x in (-lx, lx):
        frame.box((x, 0, 0.15), (0.05, 2 * ly, 0.05), step=0.3, dent=0.001)
    shelf = k.part("Ablagebrett", "wood", bevel=0.004)
    shelf_top = 0.175 + 0.022
    shelf.box((0, 0, 0.175 + 0.011), (2 * lx - 0.02, 2 * ly - leg - 0.004, 0.022), step=0.3, dent=0.001)
    top = k.part("Platte", "wood", bevel=0.008)
    top.box((0, 0, H - top_t / 2), (W, D, top_t), step=0.3, dent=0.0015)
    # Vorderzange links: Backe vor der Platte, Spindel durch die Backe in die Zarge, Knebel davor
    vx, vz = -0.42, 0.77
    jaw = k.part("Zangenbacke", "wood", bevel=0.006)
    jaw.box((vx, -D / 2 - 0.025, H - 0.065), (0.3, 0.05, 0.13), step=0.3, dent=0.001)
    screw = k.part("Spindel", "iron", bevel=0.0)
    screw.tube([(vx, -0.2, vz), (vx, -D / 2 - 0.06, vz)], 0.012, segs=10)
    screw.tube([(vx + 0.12, -0.2, vz), (vx + 0.12, -D / 2 - 0.05, vz)], 0.009, segs=8, round_ends=True)
    hub = k.part("Knebel", "wood", bevel=0.0)
    hub.tube([(vx, -D / 2 - 0.05, vz), (vx, -D / 2 - 0.09, vz)], 0.022, segs=12)
    hub.tube([(vx - 0.11, -D / 2 - 0.07, vz), (vx + 0.11, -D / 2 - 0.07, vz)], 0.008, segs=8, round_ends=True)
    for x in (vx - 0.11, vx + 0.11):
        F.sphere(hub, (x, -D / 2 - 0.07, vz), 0.014, segs=12, rings=6)
    # alte Bücher auf dem Brett (liegend, zum Reparieren)
    cover = k.part("Buchdeckel", "cover", bevel=0.0015, vary=0.0)
    pages = k.part("Buchseiten", "pages", bevel=0.0008, vary=0.02)
    z = shelf_top
    for n, (t, d, h) in enumerate([(0.04, 0.2, 0.27), (0.03, 0.18, 0.24), (0.035, 0.16, 0.22)]):
        lying_book(cover, pages, -0.35 + n * 0.012, 0.02 - n * 0.01, z, (t, d, h), BOOK_COLORS[n], turn=n * 4.0)
        z += t - 0.0015   # das nächste liegt ein wenig eingesunken auf (keine Flächen genau übereinander)
    lying_book(cover, pages, 0.15, 0.0, shelf_top, (0.045, 0.21, 0.29), BOOK_COLORS[3], turn=-6.0)
    k.collider((0, 0, under / 2), (2 * lx + leg, 2 * ly + leg, under))
    k.collider((0, 0, H - top_t / 2), (W, D, top_t))
    k.collider((vx, -D / 2 - 0.05, H - 0.07), (0.3, 0.1, 0.14))
    k.surface((0, 0, H), (W - 0.06, D - 0.06))


# --- Buchpresse ---

def build_book_press(k):
    """Gusseiserne Stockpresse auf einem Holzbrett: zwei Säulen mit Querhaupt, Spindel mit Handrad, darunter zwei Bücher,
    die gerade gepresst werden (die Pressplatte liegt auf ihnen auf)."""
    wood(k, WALNUT)
    iron(k)
    books_mats(k)
    base = k.part("Brett", "wood", bevel=0.005)
    base.box((0, 0, 0.0175), (0.34, 0.26, 0.035), step=0.2, dent=0.0008)
    body = k.part("Gestell", "iron", bevel=0.004)
    board = 0.035
    body.box((0, 0, board + 0.009), (0.21, 0.2, 0.018), step=0.2, dent=0.0004)          # Tisch
    bed_top = board + 0.018
    for x in (-0.135, 0.135):
        body.box((x, 0, board + 0.005), (0.05, 0.08, 0.012), step=0.2, dent=0.0003)     # Fuß der Säule (1 mm im Brett)
        body.box((x, 0, board + 0.13), (0.035, 0.05, 0.24), step=0.2, dent=0.0004)      # Säule (steht im Fuß)
    body.box((0, 0, board + 0.25 + 0.025), (0.31, 0.06, 0.05), step=0.2, dent=0.0004)   # Querhaupt
    crown_top = board + 0.3
    body.lathe([(0.0, 0.0), (0.026, 0.0), (0.024, 0.025), (0.018, 0.03), (0.0, 0.03)], (0, 0, crown_top - 0.002), segs=16)
    # zwei Bücher unter der Pressplatte
    cover = k.part("Buchdeckel", "cover", bevel=0.0015, vary=0.0)
    pages = k.part("Buchseiten", "pages", bevel=0.0008, vary=0.02)
    z = bed_top
    for n in range(2):
        lying_book(cover, pages, -0.1 + n * 0.004, 0.0, z - 0.001, (0.03, 0.15, 0.2 - n * 0.008), BOOK_COLORS[n + 1])
        z += 0.03 - 0.001
    plate = k.part("Pressplatte", "iron", bevel=0.003)
    plate.box((0, 0, z + 0.01), (0.2, 0.17, 0.02), step=0.2, dent=0.0003)
    plate.lathe([(0.0, 0.0), (0.022, 0.0), (0.016, 0.018), (0.0, 0.018)], (0, 0, z + 0.019), segs=14)
    wheel_z = crown_top + 0.06
    spindle = k.part("Spindel", "iron", bevel=0.0)
    spindle.tube([(0, 0, z + 0.03), (0, 0, wheel_z + 0.004)], 0.011, segs=10)
    wheel = k.part("Handrad", "iron", bevel=0.0)
    F.ring(wheel, (0, 0, wheel_z), 0.11, 0.008, n=40, segs=7)
    wheel.lathe([(0.0, -0.016), (0.022, -0.016), (0.022, 0.016), (0.0, 0.016)], (0, 0, wheel_z), segs=14)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        d = Vector((math.cos(a), math.sin(a), 0))
        wheel.tube([Vector((0, 0, wheel_z)) + d * 0.018, Vector((0, 0, wheel_z)) + d * 0.108], 0.006, segs=6)
    grip = k.part("Griff", "wood", bevel=0.0)
    grip.tube([(0.11, 0, wheel_z + 0.004), (0.11, 0, wheel_z + 0.05)], 0.009, segs=8)
    F.sphere(grip, (0.11, 0, wheel_z + 0.052), 0.012, segs=12, rings=6)
    k.collider((0, 0, 0.0175), (0.34, 0.26, 0.035))
    k.collider((0, 0, board + 0.15), (0.31, 0.2, 0.3))
    k.collider((0, 0, wheel_z + 0.02), (0.24, 0.24, 0.06))


# --- Werkzeugbrett (Wand) ---

def build_tool_rack(k):
    """Brett an der Wand mit Holzstiften: Hammer (Kopf auf zwei Stiften, Stiel hängt dazwischen), Schere (an einem Ring),
    drei Garnrollen; unten ein Bord mit Leimtopf, Pinseldose, Papier mit Falzbein und einem Knäuel Bindfaden."""
    wood(k)
    iron(k)
    k.mat("zinc", (0.66, 0.68, 0.66), grain="smooth", rough=0.5, metal=0.4, vary=0.05)
    k.mat("glue_pot", (0.45, 0.3, 0.2), grain="paint", rough=0.6, vary=0.08)
    k.mat("bristle", (0.32, 0.24, 0.16), grain="fabric", rough=0.95, vary=0.1)
    k.mat("thread", (1, 1, 1), grain="fabric", rough=0.9, vary=0.04)
    k.mat("paper", (1, 1, 1), grain="paint", rough=0.85, vary=0.03)
    k.mat("bone", (0.92, 0.88, 0.78), grain="smooth", rough=0.5, vary=0.04)
    k.mat("twine", (0.74, 0.62, 0.44), grain="fabric", rough=0.95, vary=0.08)
    board = k.part("Brett", "wood", bevel=0.004)
    board.box((0, -0.01, 0), (0.72, 0.02, 0.5), step=0.25, dent=0.0008)
    # Bord unten mit zwei Konsolen
    shelf_z = -0.17
    board.box((0, -0.02 - 0.055, shelf_z), (0.66, 0.11, 0.018), step=0.25, dent=0.0006)
    for x in (-0.26, 0.26):
        board.box((x, -0.02 - 0.045, shelf_z - 0.009 - 0.03), (0.018, 0.09, 0.06), step=0.25, dent=0.0005)
    shelf_top = shelf_z + 0.009
    pegs = k.part("Stifte", "wood", bevel=0.0)
    peg_r = 0.006

    def peg(x, z):
        pegs.tube([(x, -0.015, z), (x, -0.066, z)], peg_r, segs=8, round_ends=True)

    # Hammer: Kopf liegt auf zwei Stiften, der Stiel hängt dazwischen
    hx, hz = -0.21, 0.15
    peg(hx - 0.03, hz)
    peg(hx + 0.03, hz)
    head_z = hz + peg_r + 0.014
    hammer = k.part("Hammerkopf", "iron", bevel=0.003)
    hammer.box((hx, -0.042, head_z), (0.11, 0.03, 0.028), step=0.2, dent=0.0003)
    handle = k.part("Hammerstiel", "wood", bevel=0.0)
    handle.tube([(hx, -0.042, head_z + 0.002), (hx, -0.042, head_z - 0.2)], 0.011, segs=8, round_ends=True)
    # Schere: ein Griffring hängt am Stift, der zweite daneben, die Klingen nach unten
    sx, sz = -0.06, 0.16
    peg(sx, sz)
    ring_r, wire = 0.017, 0.0035
    rz = sz + peg_r - ring_r + wire
    scissors = k.part("Schere", "iron", bevel=0.0)
    vertical = Matrix.Rotation(math.radians(90), 4, "X")
    F.ring(scissors, (sx, -0.04, rz), ring_r, wire, matrix=vertical, n=20, segs=8)
    x2, z2, r2 = sx + 0.047, rz - 0.01, ring_r * 0.9
    F.ring(scissors, (x2, -0.04, z2), r2, wire, matrix=vertical, n=20, segs=8)
    pivot = Vector((sx + 0.021, -0.04, rz - 0.05))
    # Schenkel dünner als der Draht der Ringe (sonst liegen ihre Flächen dort, wo sie ineinandergehen, fast aufeinander)
    scissors.tube([(sx, -0.04, rz - ring_r + 0.001), pivot], 0.0026, segs=6)
    scissors.tube([(x2, -0.04, z2 - r2 + 0.001), pivot], 0.0026, segs=6)
    for dx, dy in ((-0.006, -0.037), (0.006, -0.043)):
        scissors.box((pivot.x + dx * 0.4, dy, pivot.z - 0.055), (0.011, 0.003, 0.11), step=0.2, dent=0.0, turn=(0, dx * 160, 0))
    F.sphere(scissors, (pivot.x, -0.045, pivot.z), 0.005, segs=8, rings=4)
    # drei Garnrollen, auf Stifte gesteckt
    spools = k.part("Garnrollen", "wood", bevel=0.0)
    thread = k.part("Garn", "thread", bevel=0.0, vary=0.0)
    for n, (x, col) in enumerate([(0.12, (0.62, 0.2, 0.18)), (0.2, (0.24, 0.36, 0.56)), (0.28, (0.86, 0.78, 0.6))]):
        peg(x, 0.13)
        prof = [(0.0, 0.0), (0.018, 0.0), (0.018, 0.005), (0.01, 0.005), (0.01, 0.03), (0.018, 0.03), (0.018, 0.035), (0.0, 0.035)]
        spools.lathe(prof, (x, -0.022, 0.13), segs=16, turn=(90, 0))
        thread.lathe([(0.0, 0.0055), (0.0148, 0.0055), (0.0148, 0.0295), (0.0, 0.0295)], (x, -0.022, 0.13), segs=16, turn=(90, 0),
                     tint=F.lin(col))
    # Bord: Leimtopf mit Pinsel, Dose mit Pinseln, Papierstapel mit Falzbein, Bindfaden
    pot = k.part("Leimtopf", "glue_pot", bevel=0.0)
    pot.lathe([(0.0, 0.0), (0.036, 0.0), (0.04, 0.01), (0.04, 0.06), (0.042, 0.066), (0.034, 0.068), (0.0, 0.066)],
              (-0.22, -0.075, shelf_top), segs=18)
    brushes = k.part("Pinselstiele", "wood", bevel=0.0)
    ferrules = k.part("Zwingen", "zinc", bevel=0.0)
    bristles = k.part("Borsten", "bristle", bevel=0.0)
    brushes.tube([(-0.215, -0.075, shelf_top + 0.04), (-0.19, -0.085, shelf_top + 0.16)], 0.0045, segs=6, round_ends=True)
    can = k.part("Pinseldose", "zinc", bevel=0.0)
    can.lathe([(0.0, 0.0), (0.03, 0.0), (0.03, 0.08), (0.028, 0.082), (0.0, 0.08)], (-0.08, -0.075, shelf_top), segs=16)
    for n, (dx, dy, lean) in enumerate([(-0.01, 0.004, -0.02), (0.008, -0.006, 0.015), (0.0, 0.01, 0.0)]):
        base = Vector((-0.08 + dx, -0.075 + dy, shelf_top + 0.05))
        tip = base + Vector((lean, -0.004, 0.11 + n * 0.012))
        brushes.tube([base, tip], 0.004, segs=6, round_ends=True)
        ferrules.tube([tip - (tip - base).normalized() * 0.004, tip + (tip - base).normalized() * 0.014], 0.0055, segs=8)
        bristles.blob(tip + (tip - base).normalized() * 0.024, 0.009, subdiv=1, lump=0.1, scale=(1.0, 0.6, 1.4))
    paper = k.part("Papier", "paper", bevel=0.0015, vary=0.0)
    z = shelf_top
    for n, col in enumerate(PAPER):
        paper.box((0.09 + n * 0.004, -0.075 + (n % 2) * 0.004, z + 0.002), (0.14, 0.085, 0.004), step=0.3, dent=0.0,
                  turn=(0, 0, (n - 1.5) * 3), tint=F.lin(col))
        z += 0.004
    folder = k.part("Falzbein", "bone", bevel=0.002)
    folder.box((0.09, -0.08, z + 0.003), (0.15, 0.022, 0.006), step=0.3, dent=0.0, turn=(0, 0, 8))
    twine = k.part("Bindfaden", "twine", bevel=0.0)
    twine.blob((0.25, -0.072, shelf_top + 0.027), 0.032, subdiv=2, lump=0.06, scale=(1.0, 1.0, 0.92))
    k.collider((0, -0.01, 0), (0.72, 0.02, 0.5))
    k.collider((0, -0.075, shelf_z - 0.02), (0.66, 0.11, 0.06))
    k.collider((0, -0.045, 0.08), (0.66, 0.05, 0.32))


# --- Werkstattregal mit Leim und Papier ---

def build_workshop_shelf(k):
    """Offenes Regal: unten gerollte Papiere, in der Mitte Leimtöpfe, Pinseldose und Garn, oben Kästchen und Papier –
    die Platte oben ist frei zum Abstellen."""
    wood(k)
    k.mat("zinc", (0.66, 0.68, 0.66), grain="smooth", rough=0.5, metal=0.4, vary=0.05)
    k.mat("glue_pot", (0.45, 0.3, 0.2), grain="paint", rough=0.6, vary=0.08)
    k.mat("enamel", (0.9, 0.88, 0.82), grain="paint", rough=0.45, vary=0.05)
    k.mat("paper", (1, 1, 1), grain="paint", rough=0.85, vary=0.03)
    k.mat("thread", (1, 1, 1), grain="fabric", rough=0.9, vary=0.04)
    k.mat("box_wood", (0.58, 0.42, 0.28), grain="wood", rough=0.65, vary=0.07, bump=0.1)
    W, D, H = 0.7, 0.32, 1.1
    side_t, board_t, top_t, back_t = 0.025, 0.022, 0.025, 0.012
    inner = W - 2 * side_t
    case = k.part("Korpus", "wood", bevel=0.004)
    for x in (-1, 1):
        case.box((x * (W / 2 - side_t / 2), 0, (H - top_t) / 2), (side_t, D, H - top_t), step=0.3, dent=0.001)
    case.box((0, 0, H - top_t / 2), (W, D, top_t), step=0.3, dent=0.001)
    case.box((0, D / 2 - back_t / 2, (H - top_t) / 2), (inner + 0.006, back_t, H - top_t - 0.004), step=0.3, dent=0.0006)
    case.box((0, -D / 2 + 0.03, 0.035), (inner + 0.006, 0.02, 0.07), step=0.3, dent=0.0006)       # Sockelblende
    levels = (0.08, 0.45, 0.8)
    for z in levels:
        case.box((0, -back_t / 2, z), (inner + 0.008, D - back_t, board_t), step=0.3, dent=0.0008)
    tops = [z + board_t / 2 for z in levels]
    # unten: drei Papierrollen (zwei liegen, eine obenauf)
    rolls = k.part("Papierrollen", "paper", bevel=0.0, vary=0.0)
    r = 0.03
    zr = tops[0] + r
    dz = math.sqrt((2 * r) ** 2 - 0.0325 ** 2) + 0.0002
    for y, z, col in ((-0.03, zr, PAPER[0]), (0.035, zr, PAPER[1]), (0.0025, zr + dz, PAPER[2])):
        rolls.tube([(-0.25, y, z), (0.25, y, z)], r, segs=14, tint=F.lin(col))
    # Mitte: zwei Leimtöpfe, Pinseldose, zwei Garnrollen
    pots = k.part("Leimtöpfe", "glue_pot", bevel=0.0)
    pots.lathe([(0.0, 0.0), (0.04, 0.0), (0.044, 0.012), (0.044, 0.07), (0.046, 0.077), (0.037, 0.079), (0.0, 0.077)],
               (-0.2, -0.02, tops[1]), segs=18)
    enamel = k.part("Emailletopf", "enamel", bevel=0.0)
    enamel.lathe([(0.0, 0.0), (0.035, 0.0), (0.038, 0.06), (0.04, 0.064), (0.0, 0.062)], (-0.09, 0.03, tops[1]), segs=18)
    can = k.part("Pinseldose", "zinc", bevel=0.0)
    can.lathe([(0.0, 0.0), (0.03, 0.0), (0.03, 0.09), (0.028, 0.092), (0.0, 0.09)], (0.04, -0.03, tops[1]), segs=16)
    sticks = k.part("Pinselstiele", "wood", bevel=0.0)
    for dx, dy, lean in ((-0.01, 0.004, -0.02), (0.01, -0.006, 0.015), (0.0, 0.01, 0.004)):
        base = Vector((0.04 + dx, -0.03 + dy, tops[1] + 0.05))
        sticks.tube([base, base + Vector((lean, 0.0, 0.13))], 0.0045, segs=6, round_ends=True)
    spools = k.part("Garnrollen", "box_wood", bevel=0.0)
    thread = k.part("Garn", "thread", bevel=0.0, vary=0.0)
    for x, col in ((0.17, (0.62, 0.2, 0.18)), (0.23, (0.3, 0.46, 0.34))):
        prof = [(0.0, 0.0), (0.022, 0.0), (0.022, 0.006), (0.012, 0.006), (0.012, 0.044), (0.022, 0.044), (0.022, 0.05), (0.0, 0.05)]
        spools.lathe(prof, (x, 0.0, tops[1]), segs=16)
        thread.lathe([(0.0, 0.0065), (0.0185, 0.0065), (0.0185, 0.0435), (0.0, 0.0435)], (x, 0.0, tops[1]), segs=16, tint=F.lin(col))
    # oben: zwei Holzkästchen übereinander und ein Papierstapel
    boxes = k.part("Kästchen", "box_wood", bevel=0.004)
    boxes.box((-0.17, 0.0, tops[2] + 0.04), (0.24, 0.2, 0.08), step=0.3, dent=0.0006)
    boxes.box((-0.17, 0.0, tops[2] + 0.08 + 0.006), (0.25, 0.21, 0.012), step=0.3, dent=0.0004)       # Deckel
    boxes.box((-0.15, 0.01, tops[2] + 0.092 + 0.03), (0.16, 0.14, 0.06), step=0.3, dent=0.0006)
    paper = k.part("Papier", "paper", bevel=0.0015, vary=0.0)
    z = tops[2]
    for n in range(7):
        col = PAPER[n % len(PAPER)]
        paper.box((0.14 + (n % 3) * 0.004, -0.01 + (n % 2) * 0.005, z + 0.003), (0.26, 0.2, 0.006), step=0.3, dent=0.0,
                  turn=(0, 0, (n - 3) * 1.5), tint=F.lin(col))
        z += 0.006
    k.collider((0, 0, H / 2), (W, D, H))
    k.surface((0, 0, H), (W - 0.04, D - 0.04))


# --- Alter Spiegel (verhängt) ---

# Höhen der Striche am Rahmen (m, unskaliert) – dieselben wie in scripts/objects/story_mirror.gd
MIRROR_MARKS = (0.42, 0.5, 0.57, 0.65, 0.76, 0.85, 0.93, 1.02)


def build_mirror_covered(k):
    """Standspiegel: zwei Pfosten auf Kufen, dazwischen der Rahmen mit Bogenaufsatz an Messingzapfen; ein Tuch ist darüber
    gelegt und reicht vorn bis knapp über den unteren Rahmen (dort blitzt das Glas hervor). Gehört zur Geschichte."""
    wood(k, WALNUT)
    k.mat("brass", (0.8, 0.62, 0.32), grain="smooth", rough=0.35, metal=0.65, vary=0.05)
    k.mat("mirror", (0.78, 0.82, 0.84), grain="smooth", rough=0.06, metal=0.85, vary=0.02, bump=0.0)
    k.mat("cloth", (0.88, 0.84, 0.74), grain="fabric", rough=0.95, vary=0.05, bump=0.2)
    px, post = 0.3, 0.04
    stand = k.part("Gestell", "wood", bevel=0.006)
    for x in (-px, px):
        stand.box((x, 0, 0.025), (0.055, 0.38, 0.05), step=0.2, dent=0.001)                       # Kufe
        stand.box((x, 0, 0.045 + 1.105 / 2), (post, post, 1.105), step=0.25, dent=0.001)        # Pfosten
        stand.lathe([(0.0, 0.0), (0.016, 0.0), (0.024, 0.02), (0.022, 0.034), (0.01, 0.046), (0.012, 0.052), (0.0, 0.056)],
                    (x, 0, 1.148), segs=14)                                                      # Knauf
    stand.box((0, 0, 0.16), (2 * px - post + 0.01, 0.03, 0.035), step=0.25, dent=0.0008)        # Steg unten
    fw, fh, fz, depth, bar = 0.5, 0.98, 0.75, 0.04, 0.045
    frame = k.part("Rahmen", "wood", bevel=0.005)
    F.frame(frame, (0, depth / 2, fz), fw, fh, depth, bar, normal_y=-1)
    top = fz + fh / 2
    arch = [(-0.2 + 0.4 * i / 16, 0.08 * (1 - ((-0.2 + 0.4 * i / 16) / 0.2) ** 2)) for i in range(17)]
    outline = [(-0.2, -0.004), (0.2, -0.004)] + list(reversed(arch[1:-1]))
    frame.slab(outline, 0.03, Matrix.Translation((0, 0.015, top)) @ Matrix.Rotation(math.radians(90), 4, "X"), dent=0.0)
    glass = k.part("Spiegelglas", "mirror", bevel=0.0, settle=False)
    glass.box((0, 0.006, fz), (fw - 2 * bar + 0.01, 0.006, fh - 2 * bar + 0.01), step=0.5, dent=0.0)
    back = k.part("Rückwand", "wood", bevel=0.002)
    back.box((0, 0.014, fz), (fw - 2 * bar + 0.02, 0.01, fh - 2 * bar + 0.02), step=0.5, dent=0.0)
    pins = k.part("Zapfen", "brass", bevel=0.0)
    for s in (-1, 1):
        pins.tube([(s * (fw / 2 - 0.004), 0, 0.8), (s * (px - post / 2 + 0.004), 0, 0.8)], 0.01, segs=10)
        F.knob(pins, (s * (px + post / 2), 0, 0.8), r=0.016, normal=(s, 0, 0))
    # Tuch: hinten bis 0,78 m herab, über den Aufsatz, vorn bis knapp über den unteren Rahmen; Falten nur nach außen
    half = 0.265
    crest = lambda x: 0.08 * max(0.0, 1.0 - (x / 0.2) ** 2)

    def at(u, v):
        x = -half + 2 * half * u
        lift = top + crest(x) + 0.012
        fold = 0.5 + 0.5 * math.sin(u * math.pi * 7 + 0.6) * math.cos(u * math.pi * 3)
        cap = 0.034
        back_len = lift - cap - 0.78
        front_len = lift - cap - (0.5 + 0.035 * math.sin(u * math.pi * 2.3 + 0.5))
        arc = math.pi * cap
        total = back_len + arc + front_len
        s = v * total
        if s < back_len:
            depth_in = (back_len - s) / back_len
            y = cap + 0.006 + 0.02 * depth_in ** 2 + 0.012 * depth_in * fold
            return Vector((x * (1 + 0.03 * depth_in), y, 0.78 + s))
        s -= back_len
        if s < arc:
            a = s / cap
            return Vector((x, (cap + 0.006) * math.cos(a), lift - cap + cap * math.sin(a)))
        s -= arc
        depth_in = s / front_len
        y = -(cap + 0.006) - 0.03 * depth_in ** 2 - 0.018 * depth_in * fold
        return Vector((x * (1 + 0.03 * depth_in), y, lift - cap - s))

    cloth = k.part("Tuch", "cloth", bevel=0.0, vary=0.03)
    drape(cloth, 40, 90, at, 0.006)
    # Nach der Geschichte (StoryMirror blendet um): dasselbe Tuch zusammengelegt über den unteren Steg gehängt …
    k.mat("cloth_down", (0.88, 0.84, 0.74), grain="fabric", rough=0.95, vary=0.05, bump=0.2)

    def hung(u, v):
        x = -0.15 + 0.3 * u + 0.004 * math.sin(v * 9.0)
        cap, lift = 0.022, 0.1785
        back, front = 0.1, 0.125 + 0.006 * math.sin(u * 5.0)
        arc = math.pi * cap
        s = v * (back + arc + front)
        wave = 0.5 + 0.5 * math.sin(u * math.pi * 3 + 0.4)
        if s < back:
            return Vector((x, cap + 0.004 + 0.008 * (back - s) / back * wave, lift + 0.012 - back + s))
        s -= back
        if s < arc:
            a = s / cap
            return Vector((x, (cap + 0.004) * math.cos(a), lift + 0.012 + cap * math.sin(a) * 0.5))
        s -= arc
        return Vector((x, -(cap + 0.004) - 0.01 * s / front * wave, lift + 0.012 - s))

    folded = k.part("Tuch zusammengelegt", "cloth_down", bevel=0.0, vary=0.03)
    drape(folded, 24, 40, hung, 0.009)
    # … und die Bleistiftstriche am Rahmen (silbrig auf dem dunklen Holz; die Namen schreibt StoryMirror daneben)
    k.mat("pencil", (0.8, 0.79, 0.76), grain="smooth", rough=0.6, vary=0.02, bump=0.0)
    lines = k.part("Striche", "pencil", bevel=0.0, vary=0.0, settle=False)
    for z in MIRROR_MARKS:
        lines.box((fw / 2 - bar / 2, -0.0152, z), (bar * 0.7, 0.0016, 0.003), step=1.0, dent=0.0)
    k.collider((0, 0, 0.66), (2 * px + 0.06, 0.38, 1.32))
    k.root_script = "res://scripts/objects/story_mirror.gd"
    k.interact_prompt = "Aufdecken"
    k.interact = (Vector((0, -0.03, 0.75)), Vector((0.62, 0.2, 1.1)))


# --- Das Buch der Torgasse ---

def build_torgasse_book(k):
    """Herrn Quasts selbst gebundenes Buch: liegt auf der Werkbank, weinroter Ledereinband mit runden Bünden am Rücken,
    Messingecken und Leseband; der Titel in Gold kommt in Godot dazu (StoryBook)."""
    k.mat("leather", (0.46, 0.15, 0.14), grain="fabric", rough=0.55, vary=0.06, bump=0.12)
    k.mat("pages", (0.93, 0.88, 0.76), grain="paint", rough=0.85, vary=0.04)
    k.mat("brass", (0.8, 0.62, 0.32), grain="smooth", rough=0.35, metal=0.65, vary=0.05)
    k.mat("ribbon", (0.3, 0.46, 0.36), grain="fabric", rough=0.8, vary=0.03)
    W, L, T, board = 0.2, 0.27, 0.036, 0.0045
    cover = k.part("Einband", "leather", bevel=0.0018)
    for z in (board / 2, T - board / 2):
        cover.box((0.004, 0, z), (W - 0.008, L, board), step=0.3, dent=0.0004)
    # runder Rücken links (als halbes Rohr: außen Bogen, innen gerade) mit vier Bünden
    r = T / 2
    arc = [(-W / 2 + 0.012 - 0.016 * math.cos(math.radians(a)), r + r * math.sin(math.radians(a))) for a in range(-90, 91, 15)]
    outline = [(x, z) for x, z in arc] + [(-W / 2 + 0.0165, T), (-W / 2 + 0.0165, 0.0)]
    m = Matrix(((1, 0, 0, 0), (0, 0, 1, -(L - 0.001) / 2), (0, 1, 0, 0), (0, 0, 0, 1)))
    cover.slab(outline, L - 0.001, m, dent=0.0)
    for y in (-0.09, -0.03, 0.03, 0.09):
        pts = [(-W / 2 + 0.012 - 0.0168 * math.cos(math.radians(a)), y, r + (r + 0.0006) * math.sin(math.radians(a))) for a in range(-66, 67, 12)]
        cover.tube(pts, 0.0022, segs=8, round_ends=True)
    pages = k.part("Seiten", "pages", bevel=0.001, vary=0.02)
    pages.box((0.005, 0, T / 2), (W - 0.026, L - 0.014, T - 2 * board + 0.001), step=0.5, dent=0.0)
    brass = k.part("Ecken", "brass", bevel=0.0006)
    for z in (board / 2, T - board / 2):
        for s in (-1, 1):
            x, y = W / 2 - 0.0005, s * (L / 2 + 0.0005)
            brass.slab([(x + 0.0012, y + s * 0.0012), (x - 0.03, y + s * 0.0012), (x + 0.0012, y - s * 0.03)][::-s], board + 0.0024,
                       Matrix.Translation((0, 0, z - (board + 0.0024) / 2)), dent=0.0)
    band = k.part("Leseband", "ribbon", bevel=0.0)
    band.tube([(0.02, -L / 2 + 0.03, T / 2 + 0.002), (0.022, -L / 2 - 0.004, T / 2), (0.026, -L / 2 - 0.02, 0.006), (0.034, -L / 2 - 0.045, 0.0032)],
              0.0022, segs=6, smooth=1, round_ends=True)
    k.collider((0, 0, T / 2), (W, L, T))
    k.root_script = "res://scripts/objects/story_book.gd"
    k.interact_prompt = "Lesen"
    k.interact = (Vector((0, 0, 0.03)), Vector((0.26, 0.33, 0.1)))


# --- Alte Lampen und alter Drehschalter (Testrunde „Story“, Punkt 14: hängen von Anfang an in Bücherei und Werkstatt) ---

OLD_BRASS = (0.5, 0.38, 0.21)
CLOTH_CABLE = (0.36, 0.22, 0.16)
ENAMEL = (0.16, 0.29, 0.23)


def old_canopy(k):
    """Baldachin an der Decke: angelaufene Messingschale, in der Mitte die Tülle für Kabel oder Stab."""
    k.mat("old_brass", OLD_BRASS, grain="smooth", rough=0.5, metal=0.5, vary=0.12, bump=0.08)
    top = k.part("Baldachin", "old_brass", bevel=0.0)
    top.lathe([(0.0, 0.0), (0.062, 0.0), (0.064, -0.006), (0.056, -0.022), (0.032, -0.038), (0.014, -0.044), (0.012, -0.056), (0.0, -0.058)],
              (0, 0, 0), segs=28)
    return top


def build_old_globe(k):
    """Schulhaus-Leuchte: Opalglaskugel an einem Messingstab."""
    brass = old_canopy(k)
    k.mat("glass_shade", (0.95, 0.91, 0.82), grain="smooth", rough=0.28, vary=0.05, emit=1.5, emit_color=(1.0, 0.82, 0.56))
    brass.tube([(0, 0, -0.05), (0, 0, -0.5)], 0.0075, segs=12)
    F.sphere(brass, (0, 0, -0.27), 0.0135, segs=16, rings=8)
    # Glashalter: Kappe mit Rand, sie umschließt den Hals der Kugel; drei Rändelschrauben halten ihn
    brass.lathe([(0.0, -0.485), (0.02, -0.49), (0.052, -0.502), (0.064, -0.52), (0.066, -0.548), (0.062, -0.55), (0.058, -0.524), (0.03, -0.508),
                 (0.0, -0.506)], (0, 0, 0), segs=28)
    for i in range(3):
        a = math.radians(120 * i + 40)
        d = Vector((math.cos(a), math.sin(a), 0))
        brass.tube([d * 0.056 + Vector((0, 0, -0.537)), d * 0.079 + Vector((0, 0, -0.537))], 0.0035, segs=8, round_ends=True)
    glass = k.part("Opalglas", "glass_shade", bevel=0.0)
    # Hals (steckt im Halter), dann die etwas flache Kugel
    prof = [(0.0, -0.52), (0.048, -0.52), (0.05, -0.55), (0.056, -0.562)]
    for i in range(1, 16):
        t = math.radians(22 + (180 - 22) * i / 16)
        prof.append((0.158 * math.sin(t), -0.69 + 0.137 * math.cos(t)))
    prof.append((0.0, -0.827))
    glass.lathe(prof, (0, 0, 0), segs=36)
    k.light_kind = "electric"
    k.shadow = "none"
    k.light((0, 0, -0.69), energy=1.7, rng=6.5, shadow=False)
    k.collider((0, 0, -0.69), (0.3, 0.3, 0.28))
    k.interact = (Vector((0, 0, -0.69)), Vector((0.4, 0.4, 0.4)))


def build_old_enamel(k):
    """Werkstattlampe: Emailleschirm (außen dunkelgrün, innen hell) an einem Stoffkabel, am Rand ist Emaille abgeplatzt."""
    old_canopy(k)
    k.mat("enamel", ENAMEL, grain="smooth", rough=0.3, vary=0.07, bump=0.05)
    k.mat("enamel_in", (0.93, 0.9, 0.82), grain="smooth", rough=0.35, vary=0.04)
    k.mat("cable", CLOTH_CABLE, grain="fabric", rough=0.95, vary=0.08)
    k.mat("chip", (0.17, 0.12, 0.1), grain="stone", rough=0.8, vary=0.15, bump=0.3)
    k.mat("bulb", (1.0, 0.88, 0.64), grain="smooth", rough=0.3, vary=0.02, emit=4.0, emit_color=(1.0, 0.78, 0.5))
    k.part("Stoffkabel", "cable", bevel=0.0).tube([(0, 0, -0.05), (0, 0, -0.2), (0, 0, -0.4), (0, 0, -0.565)], 0.0045, segs=10)
    socket = k.part("Fassung", "old_brass", bevel=0.0)
    socket.lathe([(0.0, -0.552), (0.012, -0.556), (0.02, -0.572), (0.023, -0.585), (0.023, -0.64), (0.019, -0.655), (0.0, -0.655)], (0, 0, 0), segs=20)
    # Schirm: Hals um die Fassung, dann die flache Glocke; Außen- und Innenhaut sind eigene, geschlossene Schalen
    outer = [(0.02, -0.594), (0.034, -0.596), (0.042, -0.612), (0.052, -0.634), (0.092, -0.655), (0.142, -0.69), (0.176, -0.735), (0.19, -0.765)]
    inner = [(x - 0.0035, z - 0.0028) for x, z in outer]
    inner[0] = (0.0195, -0.5975)
    shade = k.part("Emailleschirm", "enamel", bevel=0.0)
    rim = [(0.196, -0.767), (0.1965, -0.7735), (0.1905, -0.7755)]
    shade.lathe(outer + rim + inner[::-1], (0, 0, 0), segs=40)
    skin = [(x - 0.0005, z - 0.0008) for x, z in inner]
    skin_in = [(x - 0.0022, z - 0.0018) for x, z in inner]
    k.part("Emaille innen", "enamel_in", bevel=0.0).lathe(skin + skin_in[::-1], (0, 0, 0), segs=40)
    # abgeplatzte Stellen: flache, dunkle Flecken auf dem Rand
    chips = k.part("Abgeplatzt", "chip", bevel=0.0, vary=0.1)
    for deg, size in ((18, 0.009), (27, 0.005), (131, 0.011), (204, 0.006), (290, 0.008), (297, 0.004)):
        a = math.radians(deg)
        chips.blob((math.cos(a) * 0.1905, math.sin(a) * 0.1905, -0.7695), size, subdiv=2, lump=0.35, scale=(0.75, 0.75, 0.62))
    bulb = k.part("Glühbirne", "bulb", bevel=0.0)
    bulb.lathe([(0.0, -0.645), (0.013, -0.648), (0.014, -0.665), (0.025, -0.69), (0.031, -0.712), (0.029, -0.731), (0.017, -0.747), (0.0, -0.752)],
               (0, 0, 0), segs=20)
    k.light_kind = "electric"
    k.shadow = "none"
    k.light((0, 0, -0.78), energy=1.5, rng=5.5, shadow=False)
    k.collider((0, 0, -0.69), (0.36, 0.36, 0.18))
    k.interact = (Vector((0, 0, -0.69)), Vector((0.42, 0.42, 0.3)))


def build_old_switch(k):
    """Drehschalter aus Porzellan auf einem Holzsockel, mit schwarzem Knebel zum Drehen (ganz aus dunklem Bakelit sah er von Weitem
    aus wie ein Loch in der Wand)."""
    wood(k, WALNUT)
    k.mat("porcelain", (0.93, 0.89, 0.79), grain="smooth", rough=0.22, vary=0.05)
    k.mat("bakelite", (0.13, 0.08, 0.06), grain="smooth", rough=0.28, vary=0.06)
    k.mat("old_brass", OLD_BRASS, grain="smooth", rough=0.5, metal=0.5, vary=0.12, bump=0.08)
    base = k.part("Holzsockel", "wood", bevel=0.0)
    base.lathe([(0.0, 0.0), (0.054, 0.0), (0.055, 0.007), (0.049, 0.013), (0.0, 0.014)], (0, 0, 0), segs=36, turn=(90, 0))
    body = k.part("Dose", "porcelain", bevel=0.0)
    body.lathe([(0.0, 0.0), (0.040, 0.0), (0.0405, 0.011), (0.0365, 0.020), (0.024, 0.026), (0.013, 0.0275), (0.0, 0.028)], (0, -0.0125, 0), segs=32,
               turn=(90, 0))
    # Messingring in der Mitte, darin die Achse, darauf der Knebel: ein langer, flacher Flügel (steht schräg, wie gerade gedreht)
    ring = k.part("Schrauben", "old_brass", bevel=0.0)
    ring.lathe([(0.0, 0.0), (0.0145, 0.0), (0.0145, 0.0028), (0.0118, 0.0042), (0.0, 0.0042)], (0, -0.0388, 0), segs=24, turn=(90, 0))
    handle = k.part("Knebel", "bakelite", bevel=0.0)
    handle.lathe([(0.0, 0.0), (0.0085, 0.0), (0.0085, 0.013), (0.0, 0.014)], (0, -0.039, 0), segs=16, turn=(90, 0))
    turn = Matrix.Translation((0, -0.0555, 0)) @ Matrix.Rotation(math.radians(-32), 4, "Y")
    wing = [(math.copysign(abs(math.cos(2 * math.pi * i / 24)) ** 0.8, math.cos(2 * math.pi * i / 24)) * 0.028,
             math.sin(2 * math.pi * i / 24) * 0.0105) for i in range(24)]
    handle.slab(wing, 0.0085, turn @ Matrix(((1, 0, 0, 0), (0, 0, -1, 0.00425), (0, 1, 0, 0), (0, 0, 0, 1))), dent=0.0)
    for x in (-0.0445, 0.0445):
        F.button(ring, (x, -0.0135, 0), r=0.0034, normal=(0, -1, 0))
    k.collider((0, -0.02, 0), (0.11, 0.05, 0.11))
    k.root_script = "res://scripts/objects/light_switch.gd"
    k.interact_prompt = "Licht"
    k.interact = (Vector((0, -0.045, 0)), Vector((0.2, 0.09, 0.2)))


ITEMS = [
    dict(id="workbench", name="Werkbank", category="table", sub="desk", price=140, top_height=0.62,
         desc="Schwere Werkbank mit Vorderzange – darauf hat Herr Quast vierzig Jahre lang Bücher repariert.",
         styles=STYLE, place="floor", build=build_workbench, variants=wood_variants()),
    dict(id="book_press", name="Buchpresse", category="deco", sub="figure", price=85,
         desc="Gusseiserne Stockpresse mit Handrad – zwei frisch geleimte Bücher liegen gerade darin.",
         styles=STYLE, place=["surface", "floor"], build=build_book_press,
         variants=[("black", "Schwarz", {"iron": IRON}), ("green", "Maschinengrün", {"iron": (0.2, 0.32, 0.26)}),
                   ("red", "Rot", {"iron": (0.45, 0.14, 0.12)})]),
    dict(id="tool_rack", name="Werkzeugbrett", category="deco", sub="storage", price=60,
         desc="Brett für die Wand: Hammer, Schere und Garnrollen an Holzstiften, darunter Leimtopf, Pinsel und Papier.",
         styles=STYLE, place="wall", build=build_tool_rack, variants=wood_variants()),
    dict(id="workshop_shelf", name="Werkstattregal", category="shelf", sub="deco_shelf", price=110,
         desc="Offenes Regal voller Papierrollen, Leimtöpfe, Pinsel, Garn und Kästchen – oben ist Platz zum Abstellen.",
         styles=STYLE, place="floor", build=build_workshop_shelf, variants=wood_variants()),
    dict(id="mirror_covered", name="Alter Spiegel", category="deco", sub="figure", price=0,
         desc="Ein alter Standspiegel aus Herrn Quasts Werkstatt, mit einem Tuch verhängt. Warum wohl?",
         styles=STYLE, place="floor", essential=True, build=build_mirror_covered,
         variants=[("linen", "Leinen", {"cloth": (0.88, 0.84, 0.74), "cloth_down": (0.88, 0.84, 0.74)}), ("rose", "Altrosa", {"cloth": (0.8, 0.62, 0.6), "cloth_down": (0.8, 0.62, 0.6)}),
                   ("sage", "Salbei", {"cloth": (0.6, 0.68, 0.58), "cloth_down": (0.6, 0.68, 0.58)})]),
    dict(id="torgasse_book", name="Das Buch der Torgasse", category="deco", sub="figure", price=0,
         desc="Herr Quast hat es selbst gebunden – und dann alle Seiten verschenkt. Mit E schlägst du es auf.",
         styles=STYLE, place=["surface", "floor"], essential=True, build=build_torgasse_book),
    dict(id="lamp_old_globe", name="Alte Kugellampe", category="lighting", sub="ceiling_lamp", price=55,
         desc="Eine Opalglaskugel an einem Messingstab – solche Lampen hingen früher in jedem Schulhaus.",
         styles=STYLE, place="ceiling", build=build_old_globe,
         variants=[("brass", "Altes Messing", {"old_brass": OLD_BRASS}), ("iron", "Eisen", {"old_brass": (0.2, 0.19, 0.19)}),
                   ("copper", "Kupfer", {"old_brass": (0.56, 0.31, 0.2)})]),
    dict(id="lamp_old_enamel", name="Alte Emaille-Lampe", category="lighting", sub="ceiling_lamp", price=45,
         desc="Werkstattlampe mit Emailleschirm am Stoffkabel. Am Rand ist schon etwas abgeplatzt.",
         styles=STYLE, place="ceiling", build=build_old_enamel,
         variants=[("green", "Dunkelgrün", {"enamel": ENAMEL}), ("cream", "Creme", {"enamel": (0.88, 0.82, 0.68)}),
                   ("blue", "Graublau", {"enamel": (0.28, 0.38, 0.46)}), ("red", "Weinrot", {"enamel": (0.45, 0.14, 0.13)})]),
    dict(id="light_switch_old", name="Alter Drehschalter", category="lighting", sub="switch", price=10,
         desc="Ein Drehschalter aus Porzellan auf einem Holzsockel – schaltet alle Lampen im Raum. Er klackt noch richtig.",
         styles=STYLE, place="wall", build=build_old_switch, variants=wood_variants()),
]
