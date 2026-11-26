"""Modele otoczenia Bagien Mgieł (etap 1, wg zaakceptowanego szkicu docs/Bagna_Mgiel_szkic.md).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -P tools/blender/marsh_props.py -- [export] [sheet]

  export - zapisuje art/models/marsh/<nazwa>.glb (jeden obiekt na model)
  sheet  - render podglądu wszystkich modeli z farmerem dla skali: art/source/sketches/marsh_props_*.png
Bez argumentów robi oba. Źródło: art/source/marsh_props.blend.

Konwencje jak w forest_props.py (z niego są Builder, tube, lathe, Fan):
  - Blender Z w górę, modele stoją na Z = 0. Modele "wodne" (trzciny, kolana, lilie) mają Z = 0 na poziomie wody
    i sięgają w dół pod wodę, żeby dotknąć dna w płyciźnie,
  - kolor wierzchołków "Col" = kolor (już liniowy), alfa = maska świecenia,
  - UV: U = od nasady/zaczepienia (0) do końca (1) - shader w Godocie z tego robi zwisanie i kołysanie
    (brody mchu, pasma wierzb), V = dookoła albo w poprzek,
  - materiały rozpoznawane w Godocie po nazwie (scripts/fx/marsh_props.gd).
Modele nie są low poly: pnie mają pofałdowaną korę, przypory i dziesiątki pasm mchu, wierzby setki pasm liści.
"""
import bpy, bmesh, math, os, random, sys
from mathutils import Vector, Matrix
from mathutils.noise import noise as pnoise

sys.path.insert(0, os.path.dirname(__file__))
import forest_props as fp  # noqa: E402  (czyści scenę; bierzemy Builder, tube, lathe, Fan, export)

ROOT = fp.ROOT
OUT = os.path.join(ROOT, "art", "models", "marsh")
fp.OUT = OUT
SKETCH_DIR = fp.SKETCH_DIR
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
DO_EXPORT = not ARGV or "export" in ARGV
DO_SHEET = not ARGV or "sheet" in ARGV
FAST = fp.FAST
scene = bpy.context.scene
M = fp.M

# Materiały podglądu (w grze i tak dostają shader marsh_prop.gdshader po nazwie).
for name, color, rough in (("Blackbark", (1, 1, 1), 0.45), ("MossBeard", (1, 1, 1), 0.85), ("WeeperBark", (1, 1, 1), 0.6),
                           ("WeeperFrond", (1, 1, 1), 0.5), ("Sedge", (1, 1, 1), 0.65), ("Reed", (1, 1, 1), 0.55),
                           ("Cattail", (0.32, 0.19, 0.1), 0.85), ("LilyPad", (1, 1, 1), 0.3), ("Bone", (1, 1, 1), 0.7),
                           ("Heather", (1, 1, 1), 0.85), ("Stump", (1, 1, 1), 0.6), ("Mound", (1, 1, 1), 0.9)):
    M[name] = fp.plain(name, color, rough)
M["HoneyBead"] = fp.glow("HoneyBead", (0.95, 0.62, 0.22), (1.0, 0.6, 0.16), 3.0, 3.0)
M["Honeybell"] = fp.glow("Honeybell", (0.95, 0.6, 0.2), (1.0, 0.62, 0.2), 1.0, 3.0)
M["LilyFlower"] = fp.glow("LilyFlower", (0.95, 0.85, 0.8), (1.0, 0.72, 0.3), 2.5, 0.0)
M["Bracket"] = fp.glow("Bracket", (0.55, 0.6, 0.55), (0.3, 1.0, 0.8), 0.4, 0.8)
M["BracketGill"] = fp.glow("BracketGill", (0.4, 0.55, 0.5), (0.3, 1.0, 0.8), 2.0, 1.0, 30, 0.5)

lathe, tube, Builder, Fan, fan_cap, frame = fp.lathe, fp.tube, fp.Builder, fp.Fan, fp.fan_cap, fp.frame


def clamp01(x):
    return 0.0 if x < 0 else (1.0 if x > 1 else x)


def smooth(e0, e1, x):
    t = clamp01((x - e0) / (e1 - e0))
    return t * t * (3 - 2 * t)


def const(c, a=0.0):
    return lambda u, v, p: (c[0], c[1], c[2], a)


def bez(p0, p1, p2, u):
    return p0 * (1 - u) ** 2 + p1 * (2 * u * (1 - u)) + p2 * (u * u)


def ribbon(b, path, width, side, nu, mat, color):
    """Pasek (liść, źdźbło): path(u) -> punkt, width(u) -> szerokość, side -> wektor w poprzek. U = wzdłuż."""
    b.grid(lambda u, v: path(u) + side * ((v - 0.5) * width(u)), nu, 1, mat, color=color)


def blob(b, c, r, mat, color, seg=8, squash=1.0, low=False):
    if low:  # tania kropla (setki na jednym drzewie): 3 punkty profilu
        prof = [(0.0, -r * squash), (r, 0.0), (0.0, r * squash)]
    else:
        prof = [(0.0, -r * squash), (r * 0.7, -r * 0.7 * squash), (r, 0.0), (r * 0.7, r * 0.7 * squash), (0.0, r * squash)]
    lathe(b, prof, mat, Matrix.Translation(c), seg, color)


# ------------------------------------------------------------------ kolory

def bark_col(u, v, p):
    n = pnoise(Vector((v * 6.0, u * 9.0, 0.7)))
    c = Vector((0.05, 0.045, 0.042)) * (0.75 + 0.5 * max(0.0, n))
    lich = pnoise(p * 0.9 + Vector((3.0, 1.0, 2.0)))
    if lich > 0.32:
        c = c.lerp(Vector((0.3, 0.31, 0.26)), min(1.0, (lich - 0.32) * 3) * 0.6)
    if p.z < 1.0:  # przy wodzie zielony nalot glonów
        c = c.lerp(Vector((0.07, 0.1, 0.045)), clamp01((1.0 - p.z) / 1.0) * 0.75)
    return (c.x, c.y, c.z, 0.0)


def beard_col(u, v, p):
    c = Vector((0.55, 0.58, 0.42)).lerp(Vector((0.35, 0.4, 0.28)), u)
    return (c.x, c.y, c.z, 0.15 + 0.5 * u)


def bone_col(u, v, p):
    n = pnoise(p * 1.6)
    c = Vector((0.82, 0.78, 0.67)) * (0.85 + 0.18 * n)
    if pnoise(p * 7.0 + Vector((2, 2, 2))) > 0.45:
        c *= 0.55
    if p.z < 0.8:
        c = c.lerp(Vector((0.25, 0.27, 0.12)), clamp01(1 - p.z / 0.8) * 0.7)
    return (c.x, c.y, c.z, 0.0)


# ------------------------------------------------------------------ Blackroot (martwy, czarny pień)

def beards_from(b, p, r, count, max_len, floor=0.3):
    for _ in range(count):
        q = p + Vector((r.uniform(-0.3, 0.3), r.uniform(-0.3, 0.3), r.uniform(-0.1, 0.05)))
        L = min(max_len, r.uniform(0.5, 1.0) * max_len)
        if q.z - L < floor:
            L = max(0.2, q.z - floor)
        sway = Vector((r.uniform(-1, 1), r.uniform(-1, 1), 0)) * 0.12 * L
        pts = [q, q + sway * 0.4 - Vector((0, 0, L * 0.33)), q + sway - Vector((0, 0, L * 0.7)), q + sway * 0.8 - Vector((0, 0, L))]
        tube(b, pts, [0.035, 0.03, 0.018, 0.004], "MossBeard", seg=3, color=beard_col, cap_end=False)


def bracket_cluster(b, center, out, r):
    for j in range(r.randint(2, 4)):
        R = r.uniform(0.12, 0.28)
        fan = Fan(R, r, cup=r.uniform(0.1, 0.25), droop=0.1)
        base = center + Vector((r.uniform(-0.15, 0.15), r.uniform(-0.15, 0.15), j * 0.22))
        mat = Matrix.Translation(base) @ frame(out + Vector((0, 0, 0.4))).to_4x4()
        fan_cap(b, fan, mat, "Bracket", "BracketGill", top_color=const((1, 1, 1), 0.3), gill_color=const((1, 1, 1), 1.0),
                nu=6, nv=14)


def blackroot(name, seed, height, r0, branches):
    r = random.Random(seed)
    b = Builder([])
    z0 = -0.6
    lean = Vector((r.uniform(-1, 1), r.uniform(-1, 1), 0)) * 0.05 * height
    pts, radii = [], []
    for k in range(10):
        t = k / 9
        wob = Vector((math.sin(t * 5 + seed) * 0.3, math.cos(t * 4 + seed * 1.3) * 0.3, 0)) * r0
        pts.append(Vector((0, 0, z0)) + lean * t ** 1.4 + wob + Vector((0, 0, (height - z0) * t)))
        radii.append(r0 * (1 + 1.9 * math.exp(-k * 1.25)) * (1 - 0.5 * t))
    tube(b, pts, radii, "Blackbark", seg=18, color=bark_col, cap_end=False, wobble=0.2, seed=seed)
    top = pts[-1]
    lathe(b, [(radii[-1], 0.0), (radii[-1] * 0.5, 0.0), (0.0, 0.0)], "Blackbark", Matrix.Translation(top), 16,
          lambda u, v, p: (0.28, 0.26, 0.23, 0.0),
          lambda p, u, v: p + Vector((0, 0, (0.7 * max(0.0, math.sin(v * math.tau * 3 + seed)) + 0.2 * pnoise(p * 4))
                                    * radii[-1] * 2 * (1 - u * 0.5))))
    for k in range(r.randint(4, 6)):  # przypory korzeni
        a = k / 5 * math.tau + r.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        p0 = pts[0] + Vector((0, 0, 0.5 + r.uniform(0.9, 1.6)))
        reach = r0 * r.uniform(2.6, 4.0)
        tube(b, [p0 + d * r0 * 1.2, Vector((0, 0, 0.3)) + d * reach * 0.6, Vector((0, 0, -0.5)) + d * reach],
             [r0 * 0.55, r0 * 0.4, r0 * 0.15], "Blackbark", seg=8, color=bark_col)
    for k in range(branches):  # konary z brodami mchu
        t = r.uniform(0.45, 0.88)
        fi = t * 9
        i = min(int(fi), 8)
        start = pts[i].lerp(pts[i + 1], fi - i)
        rs = radii[i] * 0.4
        a = r.uniform(0, math.tau)
        d = Vector((math.cos(a), math.sin(a), 0))
        L = r.uniform(1.5, 0.28 * height)
        up = r.uniform(0.2, 0.7)
        bp = [start, start + d * L * 0.35 + Vector((0, 0, L * up * 0.5)), start + d * L * 0.7 + Vector((0, 0, L * up * 0.7)),
              start + d * L + Vector((0, 0, L * up * 0.45))]
        bp = [q + Vector((r.uniform(-0.2, 0.2), r.uniform(-0.2, 0.2), r.uniform(-0.15, 0.15))) for q in bp]
        tube(b, bp, [rs, rs * 0.7, rs * 0.4, rs * 0.12], "Blackbark", seg=8, color=bark_col)
        for q in range(r.randint(6, 12)):
            u = r.uniform(0.2, 1.0)
            fi2 = u * 3
            j = min(int(fi2), 2)
            bq = bp[j].lerp(bp[j + 1], fi2 - j)
            beards_from(b, bq, r, r.randint(2, 5), r.uniform(0.6, min(3.5, height * 0.25)))
    if height > 6:
        beards_from(b, top + Vector((0, 0, -0.2)), r, r.randint(3, 8), 1.6)
    for k in range(r.randint(1, 3)):  # turkusowe huby
        a = r.uniform(0, math.tau)
        hz = r.uniform(0.8, 3.0)
        fi = (hz - z0) / (height - z0) * 9
        i = max(0, min(int(fi), 8))
        c = pts[i].lerp(pts[i + 1], clamp01(fi - i))
        out = Vector((math.cos(a), math.sin(a), 0))
        bracket_cluster(b, c + out * radii[i] * 0.95, out, r)
    return b.finish(name)


def knees(name, seed, count=7):
    """Kępa "kolan" cypryśnika wystających z wody (Z = 0 to poziom wody, podstawa sięga dna)."""
    r = random.Random(seed)
    b = Builder([])
    for k in range(count):
        a = r.uniform(0, math.tau)
        d = r.uniform(0.3, 2.6)
        kx, ky = math.cos(a) * d, math.sin(a) * d
        s = r.uniform(0.7, 1.4)
        top = r.uniform(0.15, 0.75)
        prof = [(0.26 * s, -1.4), (0.24 * s, -0.4), (0.17 * s, top * 0.3), (0.1 * s, top * 0.75), (0.04 * s, top * 0.97), (0.0, top)]
        lathe(b, prof, "Blackbark", Matrix.Translation((kx, ky, 0)), 12, bark_col,
              lambda p, u, v: p + Vector((0.03 * pnoise(p * 5), 0.03 * pnoise(p * 5 + Vector((4, 0, 0))), 0)))
    return b.finish(name)


def marsh_log(name, seed, length=7.0, rad=0.55):
    r = random.Random(seed)
    b = Builder([])
    pts = [Vector((length * (k / 8 - 0.5), r.uniform(-0.1, 0.1), rad * 0.4 + r.uniform(-0.06, 0.06))) for k in range(9)]
    tube(b, pts, [rad * (1 - 0.15 * k / 8) for k in range(9)], "Blackbark", seg=16, color=bark_col, cap_end=True,
         wobble=0.12, seed=seed)
    for k in range(2):
        bracket_cluster(b, pts[r.randint(2, 6)] + Vector((0, 0, rad * 0.8)), Vector((r.uniform(-0.3, 0.3), 0, 1)), r)
    return b.finish(name)


# ------------------------------------------------------------------ Weeping Mire (obca wierzba)

def weeper(name, seed, height):
    r = random.Random(seed)
    b = Builder([])
    z0 = -0.5
    a = r.uniform(0, math.tau)
    lean = Vector((math.cos(a), math.sin(a), 0)) * 0.22 * height
    pts = [Vector((0, 0, z0)) + lean * (k / 7) ** 1.6 + Vector((0, 0, (height - z0) * k / 7))
           + Vector((math.sin(k * 1.3 + seed) * 0.3, math.cos(k * 1.1 + seed) * 0.3, 0)) for k in range(8)]
    radii = [0.95 * (1 + 0.9 * math.exp(-k * 1.4)) * (1 - 0.45 * k / 7) for k in range(8)]

    def wcol(u, v, p):
        n = pnoise(Vector((v * 7, u * 12, 2.0)))
        c = Vector((0.14, 0.11, 0.07)) * (0.75 + 0.4 * n)
        if p.z < 1.0:
            c = c.lerp(Vector((0.07, 0.1, 0.045)), 0.6)
        return (c.x, c.y, c.z, 0.0)

    tube(b, pts, radii, "WeeperBark", seg=18, color=wcol, cap_end=True, wobble=0.15, seed=seed)
    top = pts[-1]
    C = top + Vector((0, 0, 0.8))
    Rc = 0.48 * height
    for k in range(7):  # konary do kopuły
        aa = k / 7 * math.tau + r.uniform(-0.3, 0.3)
        d = Vector((math.cos(aa), math.sin(aa), 0))
        tube(b, [top - Vector((0, 0, 1.0)), top + d * Rc * 0.35 + Vector((0, 0, Rc * 0.28)), C + d * Rc * 0.75 + Vector((0, 0, Rc * 0.12))],
             [0.42, 0.25, 0.08], "WeeperBark", seg=8, color=wcol)
    for _ in range(640):  # pasma liści zwisające do wody (U = od korony w dół)
        aa = r.uniform(0, math.tau)
        rr = Rc * math.sqrt(r.random())
        dz = Rc * 0.32 * (1 - (rr / Rc) ** 2)
        q = C + Vector((math.cos(aa) * rr, math.sin(aa) * rr, dz))
        out = Vector((math.cos(aa), math.sin(aa), 0))
        L = (q.z - 0.3) * r.uniform(0.35, 0.9) * (0.55 + 0.45 * rr / Rc)
        q1 = q + out * r.uniform(0.4, 1.0) + Vector((0, 0, 0.2))
        q2 = q + out * r.uniform(0.6, 1.3) + Vector((r.uniform(-0.3, 0.3), r.uniform(-0.3, 0.3), -L))
        side = Vector((-out.y, out.x, 0))
        c_top = Vector((0.11, 0.14, 0.045))
        c_tip = Vector((0.48, 0.4, 0.13)) if r.random() < 0.7 else Vector((0.3, 0.34, 0.1))

        def col(u, v, p, c_top=c_top, c_tip=c_tip):
            c = c_top.lerp(c_tip, u ** 0.9)
            return (c.x, c.y, c.z, 0.0)

        ribbon(b, lambda u, q=q, q1=q1, q2=q2: bez(q, q1, q2, u), lambda u: 0.09 * (1 - 0.5 * u) + 0.015, side, 6,
               "WeeperFrond", col)
        if r.random() < 0.42:
            blob(b, q2 - Vector((0, 0, 0.04)), r.uniform(0.045, 0.09), "HoneyBead", const((1, 1, 1), 1.0), seg=5, low=True)
    for _ in range(160):  # gęste liście na wierzchu kopuły
        aa = r.uniform(0, math.tau)
        rr = Rc * 0.9 * math.sqrt(r.random())
        dz = Rc * 0.32 * (1 - (rr / Rc) ** 2)
        q = C + Vector((math.cos(aa) * rr, math.sin(aa) * rr, dz + 0.1))
        out = Vector((math.cos(aa), math.sin(aa), 0))
        q2 = q + out * r.uniform(1.0, 2.2) - Vector((0, 0, r.uniform(0.4, 1.2)))
        ribbon(b, lambda u, q=q, q2=q2: q.lerp(q2, u) + Vector((0, 0, 0.35 * math.sin(u * math.pi))), lambda u: 0.22 * (1 - 0.6 * u),
               Vector((-out.y, out.x, 0)), 4, "WeeperFrond", const((0.2, 0.22, 0.07)))
    return b.finish(name)


# ------------------------------------------------------------------ rośliny niskie

def tussock(name, seed, size=1.0, kind="green"):
    """Kępa turzycy na małym kopczyku (mech, torfowiec)."""
    r = random.Random(seed)
    b = Builder([])
    mound = {"green": (0.15, 0.2, 0.08), "red": (0.22, 0.12, 0.07), "dry": (0.36, 0.31, 0.16)}[kind]
    lathe(b, [(0.0, -0.1), (0.55 * size, -0.08), (0.5 * size, 0.04 * size), (0.3 * size, 0.1 * size), (0.0, 0.12 * size)], "Mound",
          Matrix(), 14, lambda u, v, p: (mound[0] * (0.8 + 0.3 * pnoise(p * 6)), mound[1] * (0.8 + 0.3 * pnoise(p * 6)), mound[2], 0.0),
          lambda p, u, v: p + p.normalized() * 0.04 * pnoise(p * 6))
    for cl in range(r.randint(2, 4)):
        cx, cy = r.uniform(-0.25, 0.25) * size, r.uniform(-0.25, 0.25) * size
        tip_red = kind == "red" or (kind == "green" and r.random() < 0.2)
        for _ in range(r.randint(12, 20)):
            a = r.uniform(0, math.tau)
            h = size * r.uniform(0.45, 0.95)
            bend = r.uniform(0.3, 0.9)
            d = Vector((math.cos(a), math.sin(a), 0))
            base = Vector((cx + d.x * 0.05 * size, cy + d.y * 0.05 * size, 0.07 * size))
            if kind == "dry":
                c0, c1 = Vector((0.3, 0.24, 0.1)), Vector((0.78, 0.66, 0.36))
            else:
                c0, c1 = Vector((0.06, 0.1, 0.035)), (Vector((0.5, 0.2, 0.08)) if tip_red else Vector((0.42, 0.4, 0.16)))
            ribbon(b, lambda u, base=base, d=d, h=h, bend=bend: base + d * (bend * h * u * u + 0.07 * size * u)
                   + Vector((0, 0, h * u * (1 - 0.4 * bend * u))),
                   lambda u: 0.032 * size * (1 - u) ** 0.7 + 0.003, Vector((-d.y, d.x, 0)), 4, "Sedge",
                   lambda u, v, p, c0=c0, c1=c1: (*(c0.lerp(c1, u ** 0.8)), 0.0))
    return b.finish(name)


def reeds(name, seed, size=1.0):
    """Kępa trzcin i pałek pochylonych z wiatrem; Z = 0 to woda, źdźbła sięgają 0,6 m pod wodę."""
    r = random.Random(seed)
    b = Builder([])
    zb = -0.6
    wind = math.radians(35)
    for _ in range(r.randint(26, 40)):
        a = r.uniform(0, math.tau)
        rr = 0.75 * size * math.sqrt(r.random())
        px, py = math.cos(a) * rr, math.sin(a) * rr
        h = r.uniform(1.4, 2.6) * size - zb
        lean = wind + r.uniform(-0.5, 0.5)
        d = Vector((math.cos(lean), math.sin(lean), 0))
        bend = r.uniform(0.04, 0.22)
        base = Vector((px, py, zb))
        twist = r.uniform(-0.6, 0.6)
        side = (Vector((-d.y, d.x, 0)) * math.cos(twist) + d * math.sin(twist)).normalized()

        def col(u, v, p):
            if p.z < 0.0:
                c = Vector((0.05, 0.06, 0.03))
            else:
                c = Vector((0.12, 0.2, 0.07)).lerp(Vector((0.58, 0.5, 0.27)), clamp01(u * 1.3 - 0.25))
            return (c.x, c.y, c.z, 0.0)

        ribbon(b, lambda u, base=base, d=d, h=h, bend=bend: base + d * (bend * h * u * u) + Vector((0, 0, h * u)),
               lambda u: 0.03 * (1 - u) ** 0.5 + 0.002, side, 5, "Reed", col)
    for _ in range(r.randint(2, 6)):  # pałki
        a = r.uniform(0, math.tau)
        rr = 0.6 * size * math.sqrt(r.random())
        h = r.uniform(1.6, 2.4) * size - zb
        lean = Vector((math.cos(wind), math.sin(wind), 0)) * r.uniform(0.05, 0.2)
        p0 = Vector((math.cos(a) * rr, math.sin(a) * rr, zb))
        p1 = p0 + lean * h * 0.5 + Vector((0, 0, h * 0.75))
        p2 = p0 + lean * h + Vector((0, 0, h))
        tube(b, [p0, p1], [0.012, 0.01], "Reed", seg=5, color=const((0.2, 0.25, 0.1)), cap_end=False)
        head1 = p1 + (p2 - p1) * 0.35
        tube(b, [p1, p1.lerp(head1, 0.5), head1], [0.04, 0.048, 0.035], "Cattail", seg=8, color=const((1, 1, 1)))
        tube(b, [head1, p2], [0.008, 0.003], "Reed", seg=4, color=const((0.4, 0.35, 0.2)))
    return b.finish(name)


def lily_group(name, seed, count=4, flowers=1):
    r = random.Random(seed)
    b = Builder([])
    for k in range(count):
        R = r.uniform(0.3, 0.9)
        x, y = r.uniform(-1.6, 1.6), r.uniform(-1.6, 1.6)
        notch = 0.32
        a0 = r.uniform(0, math.tau)
        wob = r.uniform(0, 10)
        decay = r.random()

        def pos(u, v, x=x, y=y, R=R, a0=a0, wob=wob):
            a = a0 + notch / 2 + v * (math.tau - notch)
            rr = R * (0.02 + 0.98 * u) * (1 + 0.04 * math.sin(a * 5 + wob))
            return Vector((x + math.cos(a) * rr, y + math.sin(a) * rr, 0.015 + 0.05 * R * max(0.0, (u - 0.88) / 0.12)))

        def col(u, v, p, decay=decay):
            c = Vector((0.1, 0.2, 0.05)).lerp(Vector((0.36, 0.3, 0.08)), u ** 3)
            if math.sin(v * 70) > 0.93:
                c = c * 1.4
            if pnoise(p * 1.8) > 0.4 - 0.3 * decay:
                c = c.lerp(Vector((0.25, 0.12, 0.05)), 0.7)
            return (c.x, c.y, c.z, 0.0)

        b.grid(pos, 4, 24, "LilyPad", color=col)
        if k < flowers:
            s = r.uniform(0.7, 1.0)
            prof = [(0.0, 0.02), (0.05 * s, 0.03), (0.12 * s, 0.07), (0.17 * s, 0.15), (0.15 * s, 0.22)]

            def deform(p, u, v):
                if u > 0.3:
                    kk = 0.5 + 0.5 * abs(math.cos(v * math.tau * 4))
                    p = Vector((p.x * kk, p.y * kk, p.z))
                return p

            def fcol(u, v, p):
                c = Vector((1.0, 0.75, 0.35)).lerp(Vector((0.95, 0.82, 0.86)), smooth(0.2, 0.6, u))
                return (c.x, c.y, c.z, 1.0 - smooth(0.15, 0.5, u))

            lathe(b, prof, "LilyFlower", Matrix.Translation((x + r.uniform(-0.2, 0.2) * R, y + r.uniform(-0.2, 0.2) * R, 0.0)), 16,
                  fcol, deform)
    return b.finish(name)


def honeybells(name, seed):
    r = random.Random(seed)
    b = Builder([])
    for _ in range(r.randint(3, 6)):
        h = r.uniform(0.35, 0.8)
        p0 = Vector((r.uniform(-0.25, 0.25), r.uniform(-0.25, 0.25), -0.02))
        lean = Vector((r.uniform(-1, 1), r.uniform(-1, 1), 0)).normalized() * 0.18
        top = p0 + Vector((0, 0, h)) + lean
        tube(b, [p0, p0 + Vector((0, 0, h * 0.7)), top], [0.008, 0.007, 0.005], "Sedge", seg=4, color=const((0.15, 0.22, 0.07)),
             cap_end=False)
        bell = top + lean * 0.4 - Vector((0, 0, 0.06))
        prof = [(0.0, 0.0), (0.02, -0.005), (0.045, -0.04), (0.055, -0.085), (0.065, -0.1), (0.05, -0.095)]
        lathe(b, prof, "Honeybell", Matrix.Translation(bell), 12, lambda u, v, p: (0.95, 0.6, 0.2, 0.4 + 0.6 * u))
        for k in range(3):  # liście u nasady
            a = r.uniform(0, math.tau)
            d = Vector((math.cos(a), math.sin(a), 0))
            ribbon(b, lambda u, p0=p0, d=d: p0 + d * (0.2 * u) + Vector((0, 0, 0.12 * math.sin(u * 2.5))), lambda u: 0.05 * (1 - u),
                   Vector((-d.y, d.x, 0)), 3, "Sedge", const((0.12, 0.2, 0.06)))
    return b.finish(name)


def heather(name, seed, pink=False, size=0.45):
    r = random.Random(seed)
    b = Builder([])
    for _ in range(r.randint(18, 28)):
        aa = r.uniform(0, math.tau)
        dd = Vector((math.cos(aa), math.sin(aa), 0))
        h = size * r.uniform(0.6, 1.0)
        tilt = r.uniform(0.15, 0.6)
        base = Vector((0, 0, -0.03)) + dd * r.uniform(0.0, 0.14) * size

        def hcol(u, v, p):
            if u < 0.45:
                c = Vector((0.16, 0.12, 0.08)).lerp(Vector((0.12, 0.16, 0.08)), u * 2)
            else:
                c = Vector((0.72, 0.36, 0.62)) if pink else Vector((0.5, 0.2, 0.46))
                if pnoise(p * 31) > 0.25:
                    c = c * 0.65
            return (c.x, c.y, c.z, 0.0)

        ribbon(b, lambda u, base=base, dd=dd, h=h, tilt=tilt: base + dd * (tilt * h * u) + Vector((0, 0, h * u)),
               lambda u: 0.05 * size * (1.2 - u) + 0.01, Vector((-dd.y, dd.x, 0)), 3, "Heather", hcol)
    return b.finish(name)


# ------------------------------------------------------------------ Kościany Kurhan

def rib(name, apex=10.0, broken=False, seed=0):
    """Jedno żebro olbrzyma: od kręgosłupa (początek układu) na zewnątrz (+X) i w górę, koniec zakrzywia się
    z powrotem do środka; całe odchylone do tyłu (-Y). Para żeber = to samo żebro odbite w Godocie."""
    r = random.Random(seed)
    b = Builder([])
    Rr = apex / 1.9
    th_max = math.pi * (0.52 if broken else 0.85)
    pts = []
    steps = 14
    for i in range(steps + 1):
        th = -0.12 + (th_max + 0.12) * i / steps
        out = Rr * math.sin(th) * 1.15
        z = -0.5 + Rr * (1 - math.cos(th))
        back = 0.28 * z + 0.4 * math.sin(th)
        pts.append(Vector((0.6 + out, -back, z)))
    rr = 0.5 * apex / 10.0 + 0.1
    radii = [rr * (1.15 - 0.5 * i / steps) for i in range(len(pts))]
    tube(b, pts, radii, "Bone", seg=14, color=bone_col, cap_end=True, wobble=0.12, seed=seed)
    if broken:  # poszarpany koniec złamanego żebra
        tip = pts[-1]
        d = (pts[-1] - pts[-2]).normalized()
        m = Matrix.Translation(tip) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        lathe(b, [(radii[-1], 0.0), (radii[-1] * 0.5, 0.0), (0.0, 0.0)], "Bone", m, 14, bone_col,
              lambda p, u, v: p + Vector((0, 0, (0.6 * max(0.0, math.sin(v * math.tau * 3 + seed)) + 0.2 * pnoise(p * 6))
                                        * radii[-1] * (1 - u * 0.5))))
    return b.finish(name)


def vertebra(name):
    b = Builder([])
    lathe(b, [(0.0, -0.3), (0.85, -0.25), (0.95, 0.15), (0.7, 0.45), (0.0, 0.5)], "Bone",
          Matrix.Rotation(math.pi / 2, 4, "Y"), 16, bone_col)
    tube(b, [Vector((0, 0, 0.4)), Vector((-0.4, 0, 1.6))], [0.3, 0.08], "Bone", seg=10, color=bone_col)
    for sy in (-1, 1):
        tube(b, [Vector((0, 0.5 * sy, 0.2)), Vector((0, 1.2 * sy, 0.35))], [0.18, 0.06], "Bone", seg=8, color=bone_col)
    return b.finish(name)


def skull(name):
    """Czaszka olbrzyma z kłami, pysk wzdłuż +X; wpół zakopana (środek ok. 0,4 m pod Z = 0)."""
    b = Builder([])
    up = Vector((0, 0, 1))
    f3 = Vector((1, 0, 0))
    side3 = f3.cross(up)
    m = Matrix.Translation((0, 0, -0.4)) @ Matrix((up, side3, f3)).transposed().to_4x4()
    inv = m.inverted()
    eyes = [Vector((0.95, 1.4 * sy, 1.0)) for sy in (-1, 1)]

    def sdef(p, u, v):
        p = p.copy()
        if p.z > 0:
            k = 1 - 0.5 * (p.z / 2.7)
            p.x *= k
            p.y *= k
        p.x *= 0.8
        for e in eyes:
            dd = (p - e).length
            if dd < 0.95:
                p = p - Vector((p.x, p.y, 0)).normalized() * (0.95 - dd) * 0.8
        if p.x > 0.4:
            p.x += 0.3 * math.exp(-((p.z - 0.5) ** 2) * 2)
        return p + p.normalized() * 0.1 * pnoise(p * 1.3)

    def scol(u, v, p):
        c = Vector(bone_col(u, v, p + Vector((0, 0, 1.2)))[:3])
        q = inv @ p
        for e in eyes:
            if (q - e).length < 0.8:
                c *= 0.12
        return (c.x, c.y, c.z, 0.0)

    lathe(b, [(0.0, -2.4), (2.0, -2.2), (2.8, -0.8), (2.9, 0.6), (2.3, 1.9), (1.2, 2.6), (0.0, 2.75)], "Bone", m, 30, scol, sdef)
    for sy in (-1, 1):
        base = Vector((2.2, 1.0 * sy, 0.0))
        sd = Vector((0, sy, 0))
        fw = Vector((1, 0, 0))
        pts = [base, base + fw * 1.8 + sd * 0.8 + Vector((0, 0, -0.4)), base + fw * 3.4 + sd * 1.4 + Vector((0, 0, 0.8)),
               base + fw * 3.8 + sd * 0.9 + Vector((0, 0, 2.6))]
        tube(b, pts, [0.42, 0.36, 0.24, 0.04], "Bone", seg=14, color=lambda u, v, p: bone_col(u, v, p + Vector((0, 0, 1.5))),
             cap_end=True)
    return b.finish(name)


def bone_small(name, seed):
    r = random.Random(seed)
    b = Builder([])
    L = r.uniform(1.2, 2.2)
    p0, p1 = Vector((-L / 2, 0, 0.1)), Vector((L / 2, 0, 0.1))
    tube(b, [p0, Vector((0, 0, 0.13)), p1], [0.12, 0.08, 0.12], "Bone", seg=10, color=lambda u, v, p: bone_col(u, v, p + Vector((0, 0, 1))))
    blob(b, p0, 0.2, "Bone", lambda u, v, p: bone_col(u, v, p + Vector((0, 0, 1))), seg=10, squash=0.8)
    blob(b, p1, 0.18, "Bone", lambda u, v, p: bone_col(u, v, p + Vector((0, 0, 1))), seg=10, squash=0.8)
    return b.finish(name)


# ------------------------------------------------------------------ arena: obgryzione pnie

def stump(name, seed, hh=2.4, r0=0.6):
    r = random.Random(seed)
    b = Builder([])
    pts = [Vector((0, 0, -0.5 + hh * k / 4)) + Vector((r.uniform(-0.08, 0.08), r.uniform(-0.08, 0.08), 0)) for k in range(5)]
    radii = [r0 * (1.6 if k == 0 else 1.0) for k in range(5)]
    tube(b, pts, radii, "Blackbark", seg=16, color=bark_col, cap_end=False, wobble=0.15, seed=seed)

    def scol(u, v, p):
        gouge = math.sin(v * math.tau * 13 + 3 * pnoise(p * 3)) > 0.55
        c = Vector((0.36, 0.25, 0.15)) * (0.5 if gouge else 1.0) * (0.85 + 0.3 * pnoise(p * 8))
        return (c.x, c.y, c.z, 0.0)

    def jag(p, u, v, rr=radii[-1], s=seed):
        spikes = max(0.0, pnoise(Vector((math.cos(v * math.tau) * 2.2, math.sin(v * math.tau) * 2.2, s * 3.1)))) * 2.2
        fine = max(0.0, math.sin(v * math.tau * 7 + s)) ** 4 * 0.25
        return p + Vector((0, 0, (spikes + fine) * rr * (1 - u) ** 0.7 + p.x * 0.45))

    lathe(b, [(radii[-1], 0.0), (radii[-1] * 0.75, 0.0), (radii[-1] * 0.35, 0.0), (0.0, 0.0)], "Stump", Matrix.Translation(pts[-1]),
          40, scol, jag)
    for k in range(r.randint(4, 7)):  # drzazgi wokół
        a = r.uniform(0, math.tau)
        dd = r.uniform(0.8, 2.2)
        p0 = Vector((math.cos(a) * dd, math.sin(a) * dd, 0.04))
        p1 = p0 + Vector((math.cos(a + 1), math.sin(a + 1), 0.04)) * r.uniform(0.4, 1.0)
        tube(b, [p0, p1], [0.06, 0.02], "Stump", seg=5, color=const((0.55, 0.42, 0.28)))
    return b.finish(name)


# ------------------------------------------------------------------ eksport i podgląd

def build_all():
    props = {}
    props["blackroot_a"] = blackroot("blackroot_a", 11, 8.0, 0.32, 2)
    props["blackroot_b"] = blackroot("blackroot_b", 12, 14.0, 0.42, 4)
    props["blackroot_c"] = blackroot("blackroot_c", 13, 20.0, 0.52, 5)
    props["knees"] = knees("knees", 14)
    props["log_marsh"] = marsh_log("log_marsh", 15)
    props["weeper_a"] = weeper("weeper_a", 16, 11.0)
    props["weeper_b"] = weeper("weeper_b", 17, 14.0)
    props["tussock_a"] = tussock("tussock_a", 18, 1.0, "green")
    props["tussock_b"] = tussock("tussock_b", 19, 0.9, "red")
    props["tussock_dry"] = tussock("tussock_dry", 20, 0.8, "dry")
    props["reeds"] = reeds("reeds", 21, 1.0)
    props["lily_a"] = lily_group("lily_a", 22, 4, 1)
    props["lily_b"] = lily_group("lily_b", 23, 6, 0)
    props["honeybell"] = honeybells("honeybell", 24)
    props["heather_a"] = heather("heather_a", 25, False, 0.45)
    props["heather_b"] = heather("heather_b", 26, True, 0.4)
    props["rib"] = rib("rib", 10.0, False, 27)
    props["rib_broken"] = rib("rib_broken", 10.0, True, 28)
    props["vertebra"] = vertebra("vertebra")
    props["skull"] = skull("skull")
    props["bone_small"] = bone_small("bone_small", 29)
    props["stump_a"] = stump("stump_a", 30, 2.6, 0.6)
    props["stump_b"] = stump("stump_b", 31, 1.5, 0.5)
    return props


def setup_render():
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = eng
            break
        except TypeError:
            pass
    try:
        scene.eevee.taa_render_samples = 16 if FAST else 48
    except Exception:
        pass
    scene.render.resolution_x = 960 if FAST else 1800
    scene.render.resolution_y = 540 if FAST else 1000
    try:
        scene.view_settings.view_transform = "AgX"
        scene.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass
    w = bpy.data.worlds.new("W")
    scene.world = w
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.55, 0.58, 0.5, 1)
    bg.inputs["Strength"].default_value = 0.9
    sun = bpy.data.lights.new("Key", "SUN")
    sun.energy = 3.5
    sun.color = (1.0, 0.85, 0.6)
    so = bpy.data.objects.new("Key", sun)
    scene.collection.objects.link(so)
    so.rotation_euler = (math.radians(50), 0, math.radians(30))


def sheet(props):
    """Podgląd: modele w rzędach na ziemi przy wodzie, farmer dla skali."""
    setup_render()
    gm = fp.plain("SheetGround", (0.2, 0.22, 0.12), 0.95)
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=80)
    me = bpy.data.meshes.new("G")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(gm)
    g = bpy.data.objects.new("G", me)
    scene.collection.objects.link(g)
    g.location = (0, 0, -0.02)
    layout = {
        "blackroot_a": (-22, 14), "blackroot_b": (-14, 16), "blackroot_c": (-4, 18), "weeper_a": (8, 18), "weeper_b": (22, 18),
        "knees": (-20, 4), "log_marsh": (-12, 4), "stump_a": (-4, 4), "stump_b": (-1, 4),
        "rib": (6, 6), "rib_broken": (10, 6), "vertebra": (16, 4), "skull": (22, 4),
        "tussock_a": (-12, -4), "tussock_b": (-10, -4), "tussock_dry": (-8, -4), "reeds": (-5, -4), "lily_a": (-1, -4),
        "lily_b": (3, -4), "honeybell": (6, -4), "heather_a": (8, -4), "heather_b": (9.5, -4), "bone_small": (12, -4),
    }
    for key, (x, y) in layout.items():
        props[key].location = (x, y, 0)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "art", "models", "player.glb"))
    rig = bpy.data.objects.new("PlayerRig", None)
    scene.collection.objects.link(rig)
    for o in bpy.data.objects:
        if o not in before and o.parent is None and o is not rig:
            o.parent = rig
    rig.location = (-7, -7, 0)
    rig.rotation_euler.z = math.radians(200)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.clip_end = 300
    scene.collection.objects.link(cam)
    scene.camera = cam
    try:
        bpy.context.preferences.filepaths.file_preview_type = "NONE"
    except Exception:
        pass

    def shot(pos, target, lens, fname):
        cam.location = pos
        cam.data.lens = lens
        cam.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(SKETCH_DIR, fname)
        bpy.ops.render.render(write_still=True)
        print("rendered", fname)

    shot((0, -38, 16), (0, 8, 5), 24, "marsh_props_1_all.png")
    shot((-6, -16, 3.0), (-6, 0, 1.2), 30, "marsh_props_2_low.png")
    shot((14, -10, 5), (14, 6, 3), 26, "marsh_props_3_bones.png")


def main():
    props = build_all()
    os.makedirs(OUT, exist_ok=True)
    if DO_EXPORT:
        for key, obj in props.items():
            fp.export([obj], key + ".glb")
    try:
        bpy.context.preferences.filepaths.file_preview_type = "NONE"
    except Exception:
        pass
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "source", "marsh_props.blend"))
    if DO_SHEET:
        sheet(props)


if __name__ == "__main__":  # import z marsh_stage1_sketch.py bierze tylko funkcje
    main()
