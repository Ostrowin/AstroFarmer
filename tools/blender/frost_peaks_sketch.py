"""Szkic Mroźnych Szczytów (etap 1, "Pierwszy Śnieg"): bryły + rendery nastroju do akceptacji (to nie są modele do gry).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/frost_peaks_sketch.py -- [widoki...]

Widoki: valley, reading, ledge, springs, robot, summit, night, overview, spindrift (bez argumentów wszystkie).
Env SKETCH_FAST=1 = mały podgląd (szybko).
Wynik: art/source/sketches/peaks_*.png (+ peaks_9_spindrift.gif), źródło art/source/frost_peaks.blend.
Korzysta z funkcji tools/blender/forest_props.py (Builder, tube, lathe).

Co jest w szkicu (decyzje autora z 2026-11-29: mapa 400 x 400 m, mini-biom Parujące Źródła, zamarznięty robot,
na szczycie zawsze śnieżyca, nic nie prowadzi do bossa):
  - teren z mapy wysokości jak w grze: masyw ze szczytem (ok. 140 m nad doliną), granie z szumu "ridged",
    warstwy skał (półki co ok. 6,5 m), dolina z lądowiskiem na południu, wysokie granie na brzegach mapy,
  - "czytanie gór": skała i żwir (pewny krok), gładki śnieg w zaspach po zawietrznej (wolniej), niebieski lód
    (ślisko: zamarznięty strumień, lodowiec), para nad ziemią (ciepło),
  - szlak: półka wycięta w zboczu serpentynami od lądowiska do szczytu (w grze gwarancja przejścia),
  - lodowiec ze szczelinami, seraki, sople pod półkami, szronowe pióra przy szczycie,
  - Parujące Źródła: tarasy trawertynu z turkusową wodą, para, mech, ciepło w białym świecie,
  - zamarznięty robot (ok. 28 m w siadzie) w lodospadzie pod klifem, nocą tli się wizjer,
  - kocioł na szczycie w wiecznej śnieżycy (arena bossa: stado śnieżnych kocurów, w szkicu tylko oczy),
  - rośliny: Frostspire (spiralna sosna z kryształowym grotem i śniegiem na gałęziach), Chimeglass (szklane
    drzewa z dzwoneczkami), Heater Bloom (ciepłe, świecące bulwy, topią śnieg wokół), Frost Thistle, szronowa trawa,
  - nocą zorza, gwiazdy, świecące bulwy, dzwonki, groty sosen i wizjer robota.
"""
import bpy, bmesh, math, os, random, sys, subprocess, shutil
import numpy as np
from mathutils import Vector, Matrix
from mathutils.noise import noise as pnoise, fractal, ridged_multi_fractal

sys.path.insert(0, os.path.dirname(__file__))
import forest_props as fp  # noqa: E402  (czyści scenę; bierzemy Builder, tube, lathe)

ROOT = fp.ROOT
SKETCH_DIR = fp.SKETCH_DIR
FAST = fp.FAST
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ALL_VIEWS = ["valley", "reading", "ledge", "springs", "robot", "summit", "night", "overview", "spindrift"]
VIEWS = [a for a in ARGV if a in ALL_VIEWS] or ALL_VIEWS
scene = bpy.context.scene
M = fp.M
rng = random.Random(7)

SIZE = 400.0                       # bok mapy (m), decyzja autora: "szkic zróbmy w 400x400"
HALF = SIZE / 2
N = 250 if FAST else 500           # oczka siatki szkicu (gra: 257 punktów co 2 m)
STEP = SIZE / N
PAD = Vector((0.0, -135.0))        # lądowisko w dolinie
PAD_R = 9.0
SUMMIT = Vector((30.0, 105.0))     # środek kotła na szczycie (arena)
SUMMIT_H = 175.0
# granie i szczyty na brzegach mapy (x, y, wysokość, promień): linia nieba za doliną
PEAKS = [(-150, 150, 150, 80), (150, 150, 165, 85), (178, 20, 120, 70), (-182, -110, 95, 60), (130, -178, 85, 55),
         (-178, 40, 110, 65)]
ARENA_R = 24.0
SPRINGS_HILL = Vector((-128.0, -30.0))   # wzgórze, po którym spływają tarasy źródeł
ROBOT = Vector((-45.0, 5.0))       # zamarznięty robot na półce pod klifem
WIND = Vector((1.0, 0.25)).normalized()  # dokąd wieje (zaspy po zawietrznej, pióra szronu pod wiatr)
GROVE = Vector((-48.0, -95.0))     # zagajnik szklanych drzew
VENT = Vector((36.0, -100.0))      # parujący komin przy kadrze "czytania gór"
READ_P = Vector((26.0, -113.0))
READ_CAM = Vector((20.5, -120.5))
READ_GRAVEL = Vector((24.0, -112.0))
READ_DRIFT = Vector((31.5, -117.5))
# szlak: od lądowiska serpentynami po wschodnim zboczu do krawędzi kotła
TRAIL_CTRL = [(4, -126), (14, -104), (40, -92), (66, -70), (48, -48), (74, -28), (58, -4), (84, 18), (64, 40),
              (88, 60), (72, 80), (50, 82)]
STREAM_CTRL = [(-92, -62), (-62, -80), (-30, -92), (0, -102), (30, -108), (60, -114), (95, -128), (130, -150)]
GLACIER_CTRL = [(5, 128), (-20, 150), (-60, 150), (-100, 132), (-135, 102), (-162, 70)]

GLOW = []   # (gniazdo, dzień, noc)
ANIM = {}   # wartości animowane w GIF-ie (przesunięcie szumu śnieżycy i zamieci)


# ---------------------------------------------------------------- pomocnicze (liczby)

def clamp01(x):
    return 0.0 if x < 0 else (1.0 if x > 1 else x)


def lerp(a, b, t):
    return a + (b - a) * t


def smooth(e0, e1, x):
    t = clamp01((x - e0) / (e1 - e0))
    return t * t * (3 - 2 * t)


def np_smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def catmull(ctrl, per):
    pts = [Vector((c[0], c[1])) for c in ctrl]
    out = []
    for i in range(len(pts) - 1):
        p0, p1, p2, p3 = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for k in range(per):
            t = k / per
            t2, t3 = t * t, t * t * t
            out.append(0.5 * ((p1 * 2.0) + (p2 - p0) * t + (p0 * 2.0 - p1 * 5.0 + p2 * 4.0 - p3) * t2
                              + (p1 * 3.0 - p0 - p2 * 3.0 + p3) * t3))
    out.append(pts[-1].copy())
    return out


def poly_field(X, Y, pts):
    """Odległość od łamanej i droga wzdłuż niej (s) dla całej siatki."""
    best = np.full(X.shape, 1e9)
    sb = np.zeros(X.shape)
    cum = 0.0
    for a, b in zip(pts[:-1], pts[1:]):
        dx, dy = b.x - a.x, b.y - a.y
        L2 = dx * dx + dy * dy
        L = math.sqrt(L2)
        t = np.clip(((X - a.x) * dx + (Y - a.y) * dy) / L2, 0.0, 1.0)
        d = np.hypot(X - a.x - dx * t, Y - a.y - dy * t)
        m = d < best
        best = np.where(m, d, best)
        sb = np.where(m, cum + t * L, sb)
        cum += L
    return best, sb, cum


def _read_layout():
    pts = catmull(STREAM_CTRL, 8)
    want = Vector((30.0, -108.0))
    k = min(range(len(pts) - 1), key=lambda i: (pts[i] - want).length)
    t = (pts[k + 1] - pts[k]).normalized()
    nrm = Vector((-t.y, t.x))
    if nrm.y < 0:
        nrm = -nrm
    return pts[k], t, nrm


READ_SP, READ_T, READ_N = _read_layout()        # punkt strumienia, wzdłuż, w poprzek (na północ)
READ_P = READ_SP - READ_N * 3.6                 # farmer na bliższym brzegu
VENT = READ_SP + READ_N * 7.5 + READ_T * 1.5    # parujący komin za lodem
READ_GRAVEL = READ_P - READ_T * 2.0 - READ_N * 1.2
READ_DRIFT = READ_SP - READ_N * 3.2 + READ_T * 7.5


def box1d(a, r, axis):
    pad = [(0, 0)] * a.ndim
    pad[axis] = (r + 1, r)
    p = np.pad(a, pad, mode="edge")
    c = np.cumsum(p, axis=axis)
    n = a.shape[axis]
    hi = np.take(c, np.arange(2 * r + 1, 2 * r + 1 + n), axis=axis)
    lo = np.take(c, np.arange(0, n), axis=axis)
    return (hi - lo) / (2 * r + 1)


def blur(a, r, passes=3):
    for _ in range(passes):
        a = box1d(box1d(a, r, 0), r, 1)
    return a


def movavg(a, w):
    p = np.pad(a, (w // 2, w // 2), mode="edge")
    return np.convolve(p, np.ones(w) / w, mode="valid")


def bil(a, x, y):
    fx = min(max((x + HALF) / STEP, 0.0), N - 1e-6)
    fy = min(max((y + HALF) / STEP, 0.0), N - 1e-6)
    i, j = int(fx), int(fy)
    u, v = fx - i, fy - j
    return float(a[i, j] * (1 - u) * (1 - v) + a[i + 1, j] * u * (1 - v) + a[i, j + 1] * (1 - u) * v
                 + a[i + 1, j + 1] * u * v)


def near(a, x, y):
    i = min(max(int(round((x + HALF) / STEP)), 0), N)
    j = min(max(int(round((y + HALF) / STEP)), 0), N)
    return float(a[i, j])


def rot_x(a):
    return Matrix.Rotation(a, 4, "X")


def rot_y(a):
    return Matrix.Rotation(a, 4, "Y")


def rot_z(a):
    return Matrix.Rotation(a, 4, "Z")


def T(v):
    return Matrix.Translation(Vector(v))


# ---------------------------------------------------------------- teren (mapa wysokości)

F = {}   # pola siatki: h, nx, ny, nz, slope, snow, ice, trail_d, stream_d, glacier_d, ...
POOLS = []
TRAIL_PTS = []
TRAIL_S = []
TRAIL_Z = []
ARENA_Z = 0.0
SHELF_Z = 0.0
PAD_Z = 0.0


def H(x, y):
    return bil(F["h"], x, y)


def build_heights():
    global ARENA_Z, SHELF_Z, PAD_Z, TRAIL_PTS, TRAIL_S, TRAIL_Z
    n = N + 1
    xs = np.linspace(-HALF, HALF, n)
    X, Y = np.meshgrid(xs, xs, indexing="ij")
    R = np.empty((n, n))
    D = np.empty((n, n))
    L = np.empty((n, n))
    W2 = np.empty((n, n))
    for i in range(n):
        x = float(xs[i])
        for j in range(n):
            y = float(xs[j])
            R[i, j] = ridged_multi_fractal((x * 0.0075, y * 0.0075, 0.37), 1.0, 2.05, 5, 1.0, 2.0)
            D[i, j] = fractal((x * 0.035, y * 0.035, 1.7), 0.7, 2.0, 4)
            L[i, j] = pnoise((x * 0.21, y * 0.21, 4.4))
            W2[i, j] = fractal((x * 0.012, y * 0.012, 5.5), 0.8, 2.0, 3)
    lo, hi = np.percentile(R, 2), np.percentile(R, 98)
    R = np.clip((R - lo) / (hi - lo), 0.0, 1.0)
    F["D"], F["L"], F["R"], F["W2"] = D, L, R, W2

    # masyw, granie na brzegach, pagórki
    dS = np.hypot(X - SUMMIT.x, Y - SUMMIT.y)
    massif = SUMMIT_H * np.clip(1.0 - dS / 175.0, 0.0, 1.0) ** 1.7
    h = massif * (0.5 + 0.75 * R)
    for (px, py, ph, pr) in PEAKS:
        d = np.hypot(X - px, Y - py)
        h = np.maximum(h, ph * np.clip(1.0 - d / pr, 0.0, 1.0) ** 1.6 * (0.5 + 0.75 * R))
    e = np.maximum(np.abs(X), np.abs(Y))
    h += 70.0 * np_smooth(130.0, 215.0, e) ** 1.3 * (0.45 + 0.8 * R)
    h += 3.0 + 4.0 * D
    dH = np.hypot(X - SPRINGS_HILL.x, Y - SPRINGS_HILL.y)
    h += 17.0 * np.clip(1.0 - dH / 55.0, 0.0, 1.0) ** 1.6

    # warstwy skał: półki co 6,5 m (wyżej mocniej)
    step = 11.0
    t = h / step + 0.7 * W2
    fl = np.floor(t)
    hq = (fl + np_smooth(0.15, 0.85, t - fl) - 0.7 * W2) * step
    patchy = np_smooth(-0.15, 0.25, W2 + 0.35 * D)
    h = h + (hq - h) * np_smooth(14.0, 34.0, h) * (0.2 + 0.6 * patchy) * np.clip(1.2 - dS / 180.0, 0.0, 1.0)
    gx0 = np.gradient(h, STEP, axis=0)
    gy0 = np.gradient(h, STEP, axis=1)
    steep = np_smooth(0.25, 0.7, np.hypot(gx0, gy0))
    theta = np.arctan2(Y - SUMMIT.y, X - SUMMIT.x)
    gully = np.abs(np.sin(theta * 13.0 + 3.0 * W2 + 1.5 * D))
    h -= 4.0 * steep * np_smooth(0.9, 0.995, gully) * np_smooth(30.0, 60.0, h) * np.clip(1.0 - dS / 170.0, 0.0, 1.0)

    # półka robota i klif za nim (robot patrzy w stronę lądowiska)
    f = (PAD - ROBOT).normalized()
    perp = Vector((-f.y, f.x))
    SHELF_Z = bil(h, ROBOT.x, ROBOT.y)
    dR = np.hypot(X - ROBOT.x, Y - ROBOT.y)
    h = h + (SHELF_Z - h) * (1.0 - np_smooth(30.0, 75.0, dR)) ** 1.5
    along = (X - ROBOT.x) * f.x + (Y - ROBOT.y) * f.y
    lat = (X - ROBOT.x) * perp.x + (Y - ROBOT.y) * perp.y
    cliff = np_smooth(-10.0, -14.0, along) * np.clip(1.0 - np.abs(lat) / 40.0, 0.0, 1.0) ** 0.5
    cliff *= 1.0 - np_smooth(45.0, 75.0, dR)
    h = np.maximum(h, h * (1.0 - cliff) + (SHELF_Z + 24.0 + 3.0 * D) * cliff)

    # kocioł na szczycie (arena)
    ring = (dS > ARENA_R + 2.0) & (dS < ARENA_R + 9.0)
    rim = float(np.percentile(h[ring], 35))
    ARENA_Z = rim - 7.0
    bowl = ARENA_Z + 10.0 * (dS / ARENA_R) ** 2.4
    w = 1.0 - np_smooth(ARENA_R * 1.0, ARENA_R * 1.3, dS)
    h = h - (h - np.minimum(h, bowl)) * w

    # lodowiec: wygładzony jęzor ze szczelinami w poprzek
    gpts = catmull(GLACIER_CTRL, 8)
    gd, gs, glen = poly_field(X, Y, gpts)
    hb = blur(h, max(1, int(10.0 / STEP)))
    gm = 1.0 - np_smooth(14.0, 24.0, gd)
    h = h + (hb - 1.5 - h) * gm
    ph = (gs + 9.0 * D + 14.0 * W2) / 11.0
    crev = (np.abs(ph - np.floor(ph) - 0.5) < 0.045 + 0.03 * D) & (gd < 9.0 + 5.0 * L) & (gs > 25.0) & (gs < glen - 15.0)
    crev &= (D + 0.4 * L) > -0.15
    h = np.where(crev, h - 3.5, h)

    # zamarznięty strumień w dolinie
    spts = catmull(STREAM_CTRL, 8)
    sd, _ss, _sl = poly_field(X, Y, spts)
    h = h - 0.45 * (1.0 - np_smooth(2.4, 4.6, sd))

    # zaspa przy kadrze czytania gór
    dd = np.hypot(X - READ_DRIFT.x, Y - READ_DRIFT.y)
    h += 1.4 * np.exp(-(dd / 4.5) ** 2)

    # Parujące Źródła: tarasy w dół zbocza wzgórza (od góry do dołu, każdy 0,9-1,3 m niżej)
    rs = random.Random(5)
    c0 = SPRINGS_HILL + Vector((7.0, -5.0))
    chain = catmull([c0, c0 + Vector((10, -11)), c0 + Vector((20, -15)), c0 + Vector((30, -25)),
                     c0 + Vector((40, -34)), c0 + Vector((47, -46))], 2)
    POOLS.clear()
    z_prev = None
    for k, c in enumerate(chain):
        side = Vector((-0.7, -0.7)) if k % 2 else Vector((0.7, 0.7))
        cc = c + side * rs.uniform(0.5, 2.5)
        r = rs.uniform(2.8, 4.3)
        zb = bil(h, cc.x, cc.y)
        z = zb if z_prev is None else min(zb, z_prev - rs.uniform(0.9, 1.3))
        POOLS.append((cc, r, z, rs.uniform(0, math.tau)))
        z_prev = z
    for (cc, r, z, _a) in POOLS:
        d = np.hypot(X - cc.x, Y - cc.y)
        inner = d < r
        lip = (d >= r) & (d < r + 1.3)
        blend = 1.0 - np_smooth(r + 1.3, r + 5.0, d)
        h = np.where(inner, z - 0.35, np.where(lip, z + 0.12, h + (z + 0.05 - h) * blend))

    # szlak: półka wycięta w zboczu, wysokość rośnie od lądowiska do kotła
    TRAIL_PTS = catmull(TRAIL_CTRL, 8)
    td, ts, tlen = poly_field(X, Y, TRAIL_PTS)
    hs = blur(h, max(1, int(3.0 / STEP)))
    s_list = [0.0]
    for k in range(1, len(TRAIL_PTS)):
        s_list.append(s_list[-1] + (TRAIL_PTS[k] - TRAIL_PTS[k - 1]).length)
    zs = np.array([bil(hs, p.x, p.y) for p in TRAIL_PTS])
    zs = np.maximum.accumulate(movavg(zs, 9))
    TRAIL_S, TRAIL_Z = s_list, list(zs)
    zt = np.interp(ts, np.array(s_list), zs)
    h = h + (zt - h) * (1.0 - np_smooth(2.4, 6.5, td))

    # lądowisko
    dP = np.hypot(X - PAD.x, Y - PAD.y)
    PAD_Z = max(1.0, bil(h, PAD.x, PAD.y))
    h = h + (PAD_Z - h) * (1.0 - np_smooth(PAD_R, PAD_R + 14.0, dP))

    gx = np.gradient(h, STEP, axis=0)
    gy = np.gradient(h, STEP, axis=1)
    nrm = np.sqrt(gx * gx + gy * gy + 1.0)
    F.update(dict(X=X, Y=Y, h=h, nx=-gx / nrm, ny=-gy / nrm, nz=1.0 / nrm, slope=1.0 - 1.0 / nrm,
                  trail_d=td, stream_d=sd, glacier_d=gd, glacier=gm, crev=crev.astype(float), dS=dS, dR=dR,
                  dP=dP, dH=dH))


HEATERS = []   # (xy, skala) - topią śnieg wokół


def pick_heaters():
    r = random.Random(21)
    HEATERS.extend([(VENT + Vector((-2.2, -1.5)), 1.25), (VENT + Vector((1.8, -2.4)), 1.0),
                    (VENT + Vector((-4.0, 1.5)), 0.9), (READ_P + Vector((3.5, 2.8)), 0.8)])
    for k in range(4, len(TRAIL_PTS) - 4, 7):         # przy szlaku, jak ciepłe przystanki
        p, q = TRAIL_PTS[k], TRAIL_PTS[k + 1]
        d = (q - p).normalized()
        side = Vector((-d.y, d.x)) * (1 if k % 2 else -1)
        HEATERS.append((p + side * 3.6, r.uniform(0.8, 1.2)))
    tries = 0
    while len(HEATERS) < (32 if FAST else 48) and tries < 4000:
        tries += 1
        p = Vector((r.uniform(-150, 150), r.uniform(-175, 60)))
        if H(p.x, p.y) > 40 or near(F["slope"], p.x, p.y) > 0.2 or near(F["trail_d"], p.x, p.y) < 4:
            continue
        if near(F["stream_d"], p.x, p.y) < 3 or (p - PAD).length < 16 or blocked(p, 2.0):
            continue
        HEATERS.append((p, r.uniform(0.7, 1.3)))
    for (cc, rr, z, _a) in POOLS[::3]:
        HEATERS.append((cc + Vector((rr + 2.0, 0.5)), 0.9))


def ground_fields():
    """Kolor (Col) i maska (Mask: R = śnieg, G = lód) terenu."""
    h, nx, ny, nz, slope = F["h"], F["nx"], F["ny"], F["nz"], F["slope"]
    X, Y, D, L = F["X"], F["Y"], F["D"], F["L"]
    alt = np_smooth(12.0, 36.0, h)
    flat = 1.0 - np_smooth(0.19, 0.33, slope)
    lee = np.clip(nx * WIND.x + ny * WIND.y, 0.0, 1.0)
    patch = np_smooth(0.12, 0.42, D + 0.15 * L)
    snow = flat * (alt * np.clip(0.8 + 0.6 * lee + 0.25 * D, 0.0, 1.0) + (1.0 - alt) * patch * 0.95)
    snow = np.clip(snow + 0.35 * lee * flat * np_smooth(10, 30, h), 0.0, 1.0)
    pc = sum((p[0] for p in POOLS), Vector((0.0, 0.0))) / len(POOLS)
    springs = 1.0 - np_smooth(20.0, 34.0, np.hypot(X - pc.x, Y - pc.y))
    snow *= 1.0 - springs
    trail = 1.0 - np_smooth(2.8, 4.0, F["trail_d"])
    snow *= 1.0 - 0.85 * trail
    melt = np.zeros_like(h)
    for (p, s) in HEATERS:
        melt = np.maximum(melt, np.exp(-(np.hypot(X - p.x, Y - p.y) / (2.4 * s)) ** 2))
    snow *= 1.0 - melt
    gravel = np.exp(-(np.hypot(X - READ_GRAVEL.x, Y - READ_GRAVEL.y) / 4.0) ** 2)
    snow *= 1.0 - gravel
    drift = np.exp(-(np.hypot(X - READ_DRIFT.x, Y - READ_DRIFT.y) / 5.5) ** 2)
    snow = np.maximum(snow, drift)
    pad = 1.0 - np_smooth(PAD_R - 1, PAD_R + 4, F["dP"])
    snow *= 1.0 - pad

    ice = np.maximum(F["glacier"] * np.clip(0.55 + 0.45 * np_smooth(0.0, 0.4, D), 0, 1),
                     1.0 - np_smooth(2.2, 3.0, F["stream_d"]))
    ice = np.maximum(ice, F["crev"])
    ice *= 1.0 - trail

    def c3(r, g, b):
        return np.array([r, g, b])[None, None, :]

    band = 0.5 + 0.5 * np.sin(h * 0.45 + 4.0 * D + 3.0 * F["W2"])
    rk = np.clip(0.3 + 0.25 * band + 0.45 * (0.5 + 0.5 * L) * (0.6 + 0.4 * np_smooth(-0.3, 0.3, D)), 0.0, 1.0)
    rock = c3(0.075, 0.068, 0.078) * (1 - rk[..., None]) + c3(0.2, 0.18, 0.2) * rk[..., None]
    rock = rock * (0.85 + 0.3 * (0.5 + 0.5 * L))[..., None]
    lich = (np_smooth(0.42, 0.6, L) * np_smooth(0.18, 0.35, slope) * np_smooth(0.0, 0.3, D))[..., None]
    rock = rock * (1 - lich * 0.7) + c3(0.62, 0.26, 0.07) * lich * 0.7
    tundra = c3(0.3, 0.24, 0.13) * (1 - np_smooth(-0.2, 0.3, L)[..., None]) + c3(0.15, 0.17, 0.10) * np_smooth(-0.2, 0.3, L)[..., None]
    scree = c3(0.2, 0.185, 0.19) * (0.85 + 0.3 * (0.5 + 0.5 * D))[..., None]
    base = tundra * (1 - alt[..., None]) + scree * alt[..., None]
    r_mix = np_smooth(0.14, 0.26, slope)[..., None]
    col = base * (1 - r_mix) + rock * r_mix
    gravel_c = c3(0.19, 0.17, 0.16) * (0.85 + 0.3 * (0.5 + 0.5 * L))[..., None]
    gm = np.maximum(trail, gravel)[..., None]
    col = col * (1 - gm) + gravel_c * gm
    wet = melt[..., None] * 0.8
    col = col * (1 - wet) + c3(0.10, 0.08, 0.07) * wet
    snow_c = c3(0.92, 0.95, 1.0) * (0.96 + 0.04 * L)[..., None]
    col = col * (1 - snow[..., None]) + snow_c * snow[..., None]
    ice_c = c3(0.17, 0.4, 0.6) * (1 - F["crev"][..., None]) + c3(0.03, 0.17, 0.36) * F["crev"][..., None]
    col = col * (1 - ice[..., None]) + ice_c * ice[..., None]
    # źródła: mech, trawertyn (pomarańczowy i biały nalot)
    moss = c3(0.16, 0.27, 0.1) * (0.8 + 0.4 * (0.5 + 0.5 * L))[..., None]
    trav = c3(0.74, 0.42, 0.17) * (1 - np_smooth(0.0, 0.5, D)[..., None]) + c3(0.86, 0.82, 0.72) * np_smooth(0.0, 0.5, D)[..., None]
    near_pool = np.zeros_like(h)
    for (cc, rr, z, _a) in POOLS:
        near_pool = np.maximum(near_pool, 1.0 - np_smooth(rr + 1.0, rr + 3.5, np.hypot(X - cc.x, Y - cc.y)))
    sp = springs[..., None]
    col = col * (1 - sp) + (moss * (1 - near_pool[..., None]) + trav * near_pool[..., None]) * sp
    F["snow"], F["ice"] = snow, ice
    return col, snow, ice


# ---------------------------------------------------------------- materiały

def reg(sock, day, night):
    sock.default_value = day
    GLOW.append((sock, day, night))


def _bsdf(m):
    return next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")


def sk(node, name, out=False):
    coll = node.outputs if out else node.inputs
    for s in coll:
        if s.name == name and getattr(s, "enabled", True) and not getattr(s, "is_unavailable", False):
            return s
    return coll[name]


def math_node(nt, op, a, b=None):
    n = nt.nodes.new("ShaderNodeMath")
    n.operation = op
    for i, v in enumerate((a, b)):
        if v is None:
            continue
        if isinstance(v, (int, float)):
            n.inputs[i].default_value = v
        else:
            nt.links.new(v, n.inputs[i])
    return n.outputs[0]


def map_range(nt, val, fmin, fmax, tmin, tmax):
    n = nt.nodes.new("ShaderNodeMapRange")
    n.inputs["From Min"].default_value = fmin
    n.inputs["From Max"].default_value = fmax
    n.inputs["To Min"].default_value = tmin
    n.inputs["To Max"].default_value = tmax
    nt.links.new(val, n.inputs["Value"])
    return n.outputs["Result"]


def mix_col(nt, a, b, fac, blend="MIX"):
    mx = nt.nodes.new("ShaderNodeMix")
    mx.data_type = "RGBA"
    mx.blend_type = blend
    for key, val in (("A", a), ("B", b)):
        if isinstance(val, tuple):
            sk(mx, key).default_value = (*val, 1) if len(val) == 3 else val
        else:
            nt.links.new(val, sk(mx, key))
    if isinstance(fac, (int, float)):
        sk(mx, "Factor").default_value = fac
    else:
        nt.links.new(fac, sk(mx, "Factor"))
    return mx


def add_bump(nt, b, strength, scale, detail=4.0):
    tc = nt.nodes.new("ShaderNodeTexCoord")
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = scale
    nz.inputs["Detail"].default_value = detail
    nt.links.new(tc.outputs["Object"], nz.inputs["Vector"])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = strength
    nt.links.new(nz.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], b.inputs["Normal"])


def vc_mat(name, color=(1, 1, 1), rough=0.7, glow=None, glow_day=0.0, glow_night=0.0, metallic=0.0, bump=0.0,
           bump_scale=4.0):
    """Kolor bazowy x kolor wierzchołków "Col"; alfa koloru = maska świecenia."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = _bsdf(m)
    attr = nt.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Col"
    mx = mix_col(nt, color, attr.outputs["Color"], 1.0, "MULTIPLY")
    nt.links.new(sk(mx, "Result", True), b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metallic
    if glow:
        b.inputs["Emission Color"].default_value = (*glow, 1)
        mul = nt.nodes.new("ShaderNodeMath")
        mul.operation = "MULTIPLY"
        nt.links.new(attr.outputs["Alpha"], mul.inputs[0])
        reg(mul.inputs[1], glow_day, glow_night)
        nt.links.new(mul.outputs[0], b.inputs["Emission Strength"])
    if bump > 0:
        add_bump(nt, b, bump, bump_scale)
    M[name] = m
    return m


def emit_mat(name, color, day, night):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*color, 1)
    reg(em.inputs["Strength"], day, night)
    nt.links.new(em.outputs[0], out.inputs["Surface"])
    M[name] = m
    return m


def ice_mat(name, color, rough=0.1, trans=0.85, glow=(0.35, 0.8, 1.0), glow_day=0.04, glow_night=0.6, vc=False):
    """Lód: przepuszcza światło (raytracing EEVEE), lekko świeci nocą (szron i lód bioluminescencyjny)."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = _bsdf(m)
    if vc:
        attr = nt.nodes.new("ShaderNodeVertexColor")
        attr.layer_name = "Col"
        mx = mix_col(nt, color, attr.outputs["Color"], 1.0, "MULTIPLY")
        nt.links.new(sk(mx, "Result", True), b.inputs["Base Color"])
    else:
        b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    for key, val in (("Transmission Weight", trans), ("IOR", 1.31), ("Coat Weight", 0.4)):
        try:
            b.inputs[key].default_value = val
        except KeyError as e:
            print("ice", key, e)
    b.inputs["Emission Color"].default_value = (*glow, 1)
    reg(b.inputs["Emission Strength"], glow_day, glow_night)
    add_bump(nt, b, 0.15, 1.5, 3.0)
    for attr_name, val in (("use_raytrace_refraction", True), ("thickness_mode", "SLAB")):
        try:
            setattr(m, attr_name, val)
        except Exception as e:
            print("ice", attr_name, e)
    M[name] = m
    return m


def ground_mat():
    """Teren: kolor z wierzchołków, maska śniegu i lodu: śnieg z falami od wiatru i iskrami, lód gładki."""
    m = bpy.data.materials.new("Ground")
    m.use_nodes = True
    nt = m.node_tree
    b = _bsdf(m)
    col = nt.nodes.new("ShaderNodeVertexColor")
    col.layer_name = "Col"
    nt.links.new(col.outputs["Color"], b.inputs["Base Color"])
    mask = nt.nodes.new("ShaderNodeVertexColor")
    mask.layer_name = "Mask"
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(mask.outputs["Color"], sep.inputs[0])
    snow, ice = sep.outputs[0], sep.outputs[1]
    rough = math_node(nt, "SUBTRACT", 0.86, math_node(nt, "MULTIPLY", snow, 0.3))
    rough = math_node(nt, "SUBTRACT", rough, math_node(nt, "MULTIPLY", ice, 0.72))
    nt.links.new(rough, b.inputs["Roughness"])
    try:
        nt.links.new(math_node(nt, "MULTIPLY", ice, 0.6), b.inputs["Coat Weight"])
    except KeyError:
        pass
    tc = nt.nodes.new("ShaderNodeTexCoord")
    # iskry na śniegu
    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.inputs["Scale"].default_value = 22.0
    nt.links.new(tc.outputs["Object"], vor.inputs["Vector"])
    spark = map_range(nt, vor.outputs["Distance"], 0.0, 0.11, 1.0, 0.0)
    spark = math_node(nt, "POWER", spark, 3.0)
    spark = math_node(nt, "MULTIPLY", spark, snow)
    sm = nt.nodes.new("ShaderNodeMath")
    sm.operation = "MULTIPLY"
    nt.links.new(spark, sm.inputs[0])
    reg(sm.inputs[1], 9.0, 1.2)
    b.inputs["Emission Color"].default_value = (0.85, 0.93, 1.0, 1)
    nt.links.new(sm.outputs[0], b.inputs["Emission Strength"])
    # fale od wiatru na śniegu (sastrugi) + drobny relief skały
    wav = nt.nodes.new("ShaderNodeTexWave")
    wav.wave_type = "BANDS"
    wav.bands_direction = "X"
    wav.inputs["Scale"].default_value = 0.55
    wav.inputs["Distortion"].default_value = 5.0
    wav.inputs["Detail"].default_value = 3.0
    nt.links.new(tc.outputs["Object"], wav.inputs["Vector"])
    b1 = nt.nodes.new("ShaderNodeBump")
    nt.links.new(math_node(nt, "MULTIPLY", snow, 0.35), b1.inputs["Strength"])
    nt.links.new(wav.outputs["Fac"], b1.inputs["Height"])
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 1.3
    nz.inputs["Detail"].default_value = 7.0
    nt.links.new(tc.outputs["Object"], nz.inputs["Vector"])
    b2 = nt.nodes.new("ShaderNodeBump")
    nt.links.new(math_node(nt, "MULTIPLY", math_node(nt, "SUBTRACT", 1.0, snow), 0.45), b2.inputs["Strength"])
    nt.links.new(nz.outputs["Fac"], b2.inputs["Height"])
    nt.links.new(b1.outputs["Normal"], b2.inputs["Normal"])
    nt.links.new(b2.outputs["Normal"], b.inputs["Normal"])
    M["Ground"] = m
    return m


def vol_nodes(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    vol = nt.nodes.new("ShaderNodeVolumePrincipled")
    nt.links.new(vol.outputs[0], out.inputs["Volume"])
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(tc.outputs["Object"], sep.inputs[0])
    M[name] = m
    return m, nt, vol, tc, sep


def streak_noise(nt, tc, scale, stretch, key, detail=4.0):
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = stretch
    nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
    ANIM[key + "_loc"] = mp.inputs["Location"]
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.noise_dimensions = "4D"
    nz.inputs["Scale"].default_value = scale
    nz.inputs["Detail"].default_value = detail
    nt.links.new(mp.outputs["Vector"], nz.inputs["Vector"])
    ANIM[key + "_w"] = nz.inputs["W"]
    return nz.outputs["Fac"]


def blizzard_mat():
    """Wieczna śnieżyca nad kotłem: gęsta w środku, rzednie ku brzegom, smugi wzdłuż wiatru."""
    m, nt, vol, tc, sep = vol_nodes("Blizzard")
    fac = streak_noise(nt, tc, 2.4, (0.35, 1.0, 1.0), "bliz")
    rad = nt.nodes.new("ShaderNodeVectorMath")
    rad.operation = "LENGTH"
    comb = nt.nodes.new("ShaderNodeCombineXYZ")
    nt.links.new(sep.outputs["X"], comb.inputs["X"])
    nt.links.new(sep.outputs["Y"], comb.inputs["Y"])
    nt.links.new(math_node(nt, "MULTIPLY", math_node(nt, "ADD", sep.outputs["Z"], 0.35), 1.15), comb.inputs["Z"])
    nt.links.new(comb.outputs[0], rad.inputs[0])
    edge = math_node(nt, "ADD", math_node(nt, "MULTIPLY", fac, 0.9),
                     math_node(nt, "MULTIPLY", math_node(nt, "SUBTRACT", 1.0, rad.outputs["Value"]), 0.95))
    d = map_range(nt, edge, 0.72, 1.15, 0.0, 1.4)
    k = nt.nodes.new("ShaderNodeMath")
    k.operation = "MULTIPLY"
    nt.links.new(d, k.inputs[0])
    k.inputs[1].default_value = 0.07
    nt.links.new(k.outputs[0], vol.inputs["Density"])
    vol.inputs["Color"].default_value = (0.8, 0.85, 0.93, 1)
    vol.inputs["Anisotropy"].default_value = 0.25
    return m, k.inputs[1]


def spindrift_mat():
    """Śnieg zdmuchiwany z grani: smugi, gęste przy grani (x = -1), rzedną z wiatrem."""
    m, nt, vol, tc, sep = vol_nodes("Spindrift")
    fac = streak_noise(nt, tc, 3.0, (0.18, 1.0, 1.0), "drift", 5.0)
    streak = map_range(nt, fac, 0.42, 0.72, 0.0, 1.3)
    fade = map_range(nt, sep.outputs["X"], -1.0, 1.0, 1.0, 0.0)
    fade = math_node(nt, "POWER", fade, 1.4)
    ay = math_node(nt, "ABSOLUTE", sep.outputs["Y"])
    side = map_range(nt, ay, 0.3, 1.0, 1.0, 0.0)
    az = math_node(nt, "ABSOLUTE", sep.outputs["Z"])
    vert = map_range(nt, az, 0.2, 1.0, 1.0, 0.0)
    d = math_node(nt, "MULTIPLY", math_node(nt, "MULTIPLY", streak, fade), math_node(nt, "MULTIPLY", side, vert))
    k = nt.nodes.new("ShaderNodeMath")
    k.operation = "MULTIPLY"
    nt.links.new(d, k.inputs[0])
    k.inputs[1].default_value = 0.35
    nt.links.new(k.outputs[0], vol.inputs["Density"])
    vol.inputs["Color"].default_value = (0.95, 0.97, 1.0, 1)
    vol.inputs["Anisotropy"].default_value = 0.5
    return m, k.inputs[1]


def steam_mat():
    """Para: gęsta przy wodzie, rzednie w górę, kłęby; nocą ciepła poświata od źródeł."""
    m, nt, vol, tc, sep = vol_nodes("Steam")
    fac = streak_noise(nt, tc, 1.6, (1.0, 1.0, 0.45), "steam", 3.0)
    puff = map_range(nt, fac, 0.38, 0.72, 0.0, 1.2)
    vert = map_range(nt, sep.outputs["Z"], -1.0, 1.0, 1.0, 0.0)
    vert = math_node(nt, "POWER", vert, 1.6)
    rad = nt.nodes.new("ShaderNodeVectorMath")
    rad.operation = "LENGTH"
    comb = nt.nodes.new("ShaderNodeCombineXYZ")
    nt.links.new(sep.outputs["X"], comb.inputs["X"])
    nt.links.new(sep.outputs["Y"], comb.inputs["Y"])
    nt.links.new(comb.outputs[0], rad.inputs[0])
    radial = map_range(nt, rad.outputs["Value"], 0.3, 1.0, 1.0, 0.0)
    d = math_node(nt, "MULTIPLY", math_node(nt, "MULTIPLY", puff, vert), radial)
    k = nt.nodes.new("ShaderNodeMath")
    k.operation = "MULTIPLY"
    nt.links.new(d, k.inputs[0])
    k.inputs[1].default_value = 0.8
    nt.links.new(k.outputs[0], vol.inputs["Density"])
    vol.inputs["Color"].default_value = (0.95, 0.96, 0.97, 1)
    vol.inputs["Anisotropy"].default_value = 0.4
    vol.inputs["Emission Color"].default_value = (1.0, 0.6, 0.35, 1)
    em = math_node(nt, "MULTIPLY", d, 1.0)
    e2 = nt.nodes.new("ShaderNodeMath")
    e2.operation = "MULTIPLY"
    nt.links.new(em, e2.inputs[0])
    reg(e2.inputs[1], 0.0, 0.35)
    nt.links.new(e2.outputs[0], vol.inputs["Emission Strength"])
    return m, k.inputs[1]


def haze_mat():
    m, nt, vol, tc, sep = vol_nodes("Haze")
    return m, vol


M_GROUND = ground_mat()
M_BLIZ, BLIZ_K = blizzard_mat()
M_DRIFT, DRIFT_K = spindrift_mat()
M_STEAM, STEAM_K = steam_mat()
M_HAZE, HAZE_VOL = haze_mat()
vc_mat("Rock", rough=0.82, bump=0.35, bump_scale=2.5)
vc_mat("Snow", (0.93, 0.96, 1.0), 0.55)
vc_mat("PineBark", rough=0.7)
vc_mat("PineNeedle", rough=0.6)
vc_mat("FrostGrass", rough=0.75)
vc_mat("Moss", rough=0.85)
vc_mat("HeaterLeaf", (0.32, 0.08, 0.08), 0.6)
vc_mat("HeaterBulb", rough=0.35, glow=(1.0, 0.45, 0.12), glow_day=1.6, glow_night=9.0)
vc_mat("ThistleStem", (0.35, 0.4, 0.45), 0.7)
vc_mat("Thistle", (0.78, 0.88, 0.98), 0.3, glow=(0.5, 0.85, 1.0), glow_day=0.0, glow_night=1.5)
vc_mat("Rime", (0.9, 0.95, 1.0), 0.45)
vc_mat("Travertine", rough=0.6)
vc_mat("RobotPaint", rough=0.42, metallic=0.25, bump=0.08, bump_scale=6.0)
vc_mat("RobotDark", (0.13, 0.14, 0.16), 0.5, metallic=0.5)
vc_mat("RobotVisor", (0.03, 0.05, 0.07), 0.08, metallic=0.3)
vc_mat("PadMetal", (0.2, 0.22, 0.25), 0.5, metallic=0.6, bump=0.1, bump_scale=3.0)
vc_mat("ChimeThread", (0.7, 0.8, 0.9), 0.3)
ice_mat("Ice", (0.42, 0.74, 0.95), rough=0.06, trans=0.75, glow_night=0.22)
ice_mat("Serac", (0.7, 0.88, 1.0), rough=0.2, trans=0.55, vc=True)
ice_mat("Chimeglass", (0.7, 0.92, 1.0), rough=0.05, trans=0.9, glow=(0.35, 0.85, 1.0), glow_day=0.15, glow_night=0.8)
ice_mat("SpringWater", (0.12, 0.72, 0.78), rough=0.04, trans=0.3, glow=(0.2, 0.85, 0.8), glow_day=0.25, glow_night=1.0)
emit_mat("PineTip", (0.45, 0.9, 1.0), 0.7, 7.0)
emit_mat("ChimeTip", (0.5, 0.95, 1.0), 0.8, 8.0)
emit_mat("ChimeBell", (1.0, 0.78, 0.42), 0.35, 9.0)
emit_mat("RobotGlow", (0.3, 0.9, 1.0), 0.6, 7.0)
emit_mat("RobotLamp", (1.0, 0.25, 0.15), 0.0, 14.0)
emit_mat("CatEye", (0.65, 0.95, 1.0), 25.0, 25.0)
emit_mat("PadLight", (0.3, 0.95, 1.0), 3.0, 12.0)
emit_mat("Flake", (0.95, 0.97, 1.0), 1.2, 0.25)


# ---------------------------------------------------------------- pomocnicze (siatki)

def link(obj):
    scene.collection.objects.link(obj)
    return obj


def mesh_from_bm(name, bm, material):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(material)
    return link(bpy.data.objects.new(name, me))


def ribbon(b, path, width, side, nu, mat, color):
    def pos(u, v):
        return path(u) + side * ((v - 0.5) * width(u))
    b.grid(pos, nu, 1, mat, color=color)


def blob(b, c, r, mat, color, seg=8, squash=1.0):
    prof = [(0.0, -r * squash), (r * 0.7, -r * 0.7 * squash), (r, 0.0), (r * 0.7, r * 0.7 * squash), (0.0, r * squash)]
    fp.lathe(b, prof, mat, Matrix.Translation(c), seg, color)


def const(c, a=0.0):
    return lambda u, v, p: (c[0], c[1], c[2], a)


def superblob(b, mat, mtx, rx, ry, rz, e=0.5, color=None, nu=12, nv=20, noise=0.0, seed=0.0):
    """Superelipsoida: e < 1 kanciasta (płyty, bloki), e = 1 kula. Szum przesuwa wzdłuż promienia."""
    def sp(x, p):
        return math.copysign(abs(x) ** p, x)

    def pos(u, v):
        th = (u - 0.5) * math.pi
        ph = v * math.tau
        c, s = sp(math.cos(th), e), sp(math.sin(th), e)
        p = Vector((rx * c * sp(math.cos(ph), e), ry * c * sp(math.sin(ph), e), rz * s))
        if noise:
            q = Vector((math.cos(th) * math.cos(ph), math.cos(th) * math.sin(ph), math.sin(th)))
            p = p * (1.0 + noise * fractal(q * 1.6 + Vector((seed, seed * 0.7, 0.0)), 0.6, 2.0, 3))
        return p
    b.grid(pos, nu, nv, mat, mtx, color)


def snow_dust(obj, thresh=0.6, mats=None, col=(0.92, 0.95, 1.0)):
    """Śnieg na górnych powierzchniach (wg normalnych) gotowego obiektu z Buildera."""
    me = obj.data
    layer = me.color_attributes.get("Col")
    if layer is None:
        return
    names = [m.name for m in me.materials]
    try:
        normals = [v.normal for v in me.vertices]
    except Exception:
        normals = [n.vector for n in me.vertex_normals]
    for poly in me.polygons:
        if mats and names[poly.material_index] not in mats:
            continue
        for li in poly.loop_indices:
            vi = me.loops[li].vertex_index
            nz = normals[vi].z
            if nz <= thresh:
                continue
            co = me.vertices[vi].co
            k = smooth(thresh, thresh + 0.18, nz) * clamp01(0.75 + 0.6 * pnoise(co * 0.7))
            c = layer.data[li].color
            layer.data[li].color = (lerp(c[0], col[0], k), lerp(c[1], col[1], k), lerp(c[2], col[2], k), c[3])


def box_obj(name, center, size, rotz, material):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2.0)
    o = mesh_from_bm(name, bm, material)
    o.location = center
    o.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
    o.rotation_euler.z = rotz
    return o


def cyl_obj(name, center, radius, height, material):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=24, radius1=1.0, radius2=1.0, depth=2.0)
    o = mesh_from_bm(name, bm, material)
    o.location = center
    o.scale = (radius, radius, height / 2)
    return o


# ---------------------------------------------------------------- kadry (kamery i farmer)

VIEWS_GEOM = {}


def define_frames():
    g = VIEWS_GEOM
    pz = lambda p: H(p.x, p.y)
    cam = PAD + Vector((-3.5, -10.5))
    g["valley"] = dict(cam=(cam.x, cam.y, pz(cam) + 3.1), player=PAD + Vector((-1.2, -0.5)), face=Vector((0.1, 1.0)),
                       player_z=PAD_Z + 0.25, target=(-8.0, 30.0, 34.0), lens=20)
    rc = READ_P - READ_N * 4.6 - READ_T * 2.4
    tg = READ_SP + READ_N * 3.5 + READ_T * 1.0
    g["reading"] = dict(cam=(rc.x, rc.y, pz(rc) + 3.0), player=READ_P, face=READ_N + READ_T * 0.3,
                        target=(tg.x, tg.y, pz(tg) - 0.4), lens=22)
    # półka: punkt szlaku ze ścianą po jednej stronie i przepaścią po drugiej (30-80% drogi)
    best, pick = -1e9, None
    for k in range(int(len(TRAIL_PTS) * 0.3), int(len(TRAIL_PTS) * 0.8)):
        p, q = TRAIL_PTS[k], TRAIL_PTS[k + 2]
        d = (q - p).normalized()
        s_ = Vector((-d.y, d.x))
        up_side = s_ if pz(p + s_ * 9) > pz(p - s_ * 9) else -s_
        zt = TRAIL_Z[k]
        wall = pz(p + up_side * 9) - zt
        drop = zt - pz(p - up_side * 14)
        if wall < 3 or drop < 6:
            continue
        score = min(wall, 12.0) + min(drop, 30.0)
        if score > best:
            best, pick = score, (k, p, d, up_side, zt)
    if pick is None:
        k = len(TRAIL_PTS) // 2
        p, d = TRAIL_PTS[k], (TRAIL_PTS[k + 2] - TRAIL_PTS[k]).normalized()
        pick = (k, p, d, Vector((-d.y, d.x)), TRAIL_Z[k])
    k, p, d, up_side, zt = pick
    c = p - d * 7.0 - up_side * 0.9
    g["ledge"] = dict(cam=(c.x, c.y, zt + 2.4), player=p - d * 1.2, face=d, player_z=zt,
                      target=(*(p + d * 24 - up_side * 7), zt + 0.5), lens=20)
    top, low = POOLS[1][0], POOLS[-1][0]
    dd = (low - top).normalized()
    sd = Vector((-dd.y, dd.x))
    c = low + dd * 9.0 + sd * 2.5
    mid = POOLS[len(POOLS) // 2]
    pl = mid[0] + sd * (mid[1] + 0.5)
    g["springs"] = dict(cam=(c.x, c.y, pz(c) + 2.3), player=pl, face=-dd,
                        target=(*POOLS[3][0], POOLS[3][2] + 1.0), lens=22)
    f = (PAD - ROBOT).normalized()
    perp = Vector((-f.y, f.x))
    c = ROBOT + f * 56.0 + perp * 15.0
    g["robot"] = dict(cam=(c.x, c.y, max(pz(c), SHELF_Z - 4.0) + 4.0), player=ROBOT + f * 30.0 + perp * 6.0,
                      face=-f, target=(*(ROBOT + f * 6.0), SHELF_Z + 17.0), lens=20)
    c = SUMMIT + Vector((6.0, -14.0))
    g["summit"] = dict(cam=(c.x, c.y, pz(c) + 2.4), player=SUMMIT + Vector((3.0, -3.0)), face=Vector((-0.3, 1.0)),
                       target=(SUMMIT.x - 5.0, SUMMIT.y + 18.0, pz(SUMMIT + Vector((-5, 18))) + 0.5), lens=20)
    tgt = Vector((SUMMIT.x + 18.0, SUMMIT.y, ARENA_Z + 18.0))
    pick = None
    for dist in (120.0, 140.0, 100.0, 160.0):
        for ang in (-90, -75, -105, -60, -120, -45, -135):
            a = math.radians(ang)
            q = SUMMIT + Vector((math.cos(a), math.sin(a))) * dist
            cz = pz(q) + 3.0
            cpos = Vector((q.x, q.y, cz))
            if all(H(*cpos.lerp(tgt, i / 40.0).xy) < cpos.lerp(tgt, i / 40.0).z - 3.0 for i in range(2, 38)):
                pick = cpos
                break
        if pick is not None:
            break
    if pick is None:
        pick = Vector((SUMMIT.x, SUMMIT.y - 130.0, pz(Vector((SUMMIT.x, SUMMIT.y - 130.0))) + 30.0))
    g["spindrift"] = dict(cam=tuple(pick), player=None, target=tuple(tgt), lens=30)


def view_list():
    out = []
    if "valley" in VIEWS_GEOM:
        vc = Vector(VIEWS_GEOM["valley"]["cam"][:2])
        out.append((vc, vc, ROBOT))
        out.append((vc, vc, SUMMIT))
    for key, v in VIEWS_GEOM.items():
        c = Vector(v["cam"][:2])
        p = v["player"] if v.get("player") is not None else c
        t = Vector(v["target"][:2])
        out.append((c, p, t))
    return out


def blocked(p, r=2.5):
    """Nie zasłaniaj kadrów: nic tuż przy kamerze, przy farmerze i na linii kamera -> farmer."""
    for c, pl, _t in view_list():
        if (p - c).length < r + 0.8 or (p - pl).length < 1.3:
            return True
        if seg_dist2(p, c, pl) < r * 0.6:
            return True
    return False


def in_sight(p, r=4.0, reach=90.0):
    """Duże rzeczy (drzewa, głazy) poza linią kamera -> cel ujęcia (tylko bliższy kawałek)."""
    for c, _pl, t in view_list():
        d = t - c
        if d.length > reach:
            t = c + d.normalized() * reach
        if seg_dist2(p, c, t) < r:
            return True
    return False


def seg_dist2(p, a, b):
    d = b - a
    L2 = d.dot(d)
    t = 0.0 if L2 < 1e-9 else clamp01((p - a).dot(d) / L2)
    return (p - (a + d * t)).length


def near_cam(p, r):
    return any((p - Vector(v["cam"][:2])).length < r for v in VIEWS_GEOM.values())


FOCUS = []


def detail_weight(p):
    d = min((p - f).length for f in FOCUS) if FOCUS else 0.0
    return 1.0 if d < 55 else 0.25


# ---------------------------------------------------------------- teren w scenie

def terrain():
    col, snow, ice = ground_fields()
    n = N + 1
    h = F["h"]
    verts = np.stack([F["X"].ravel(), F["Y"].ravel(), h.ravel()], axis=1)
    ii, jj = np.meshgrid(np.arange(N), np.arange(N), indexing="ij")
    a = (ii * n + jj).ravel()
    faces = np.stack([a, a + n, a + n + 1, a + 1], axis=1)
    me = bpy.data.meshes.new("Ground")
    me.from_pydata(verts.tolist(), [], faces.tolist())
    me.update()
    try:
        me.shade_smooth()
    except Exception:
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    cols = np.concatenate([col.reshape(-1, 3), np.zeros((n * n, 1))], axis=1).astype(np.float32)
    ca = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    ca.data.foreach_set("color", cols.ravel())
    mask = np.stack([snow.ravel(), ice.ravel(), np.zeros(n * n), np.ones(n * n)], axis=1).astype(np.float32)
    mk = me.color_attributes.new("Mask", "FLOAT_COLOR", "POINT")
    mk.data.foreach_set("color", mask.ravel())
    me.materials.append(M_GROUND)
    link(bpy.data.objects.new("Ground", me))


# ---------------------------------------------------------------- rośliny i kamienie

def bark_col(u, v, p):
    n = pnoise(Vector((p.x * 1.3, p.y * 1.3, p.z * 0.4)))
    c = Vector((0.15, 0.12, 0.15)).lerp(Vector((0.27, 0.22, 0.25)), clamp01(0.5 + n))
    return (c.x, c.y, c.z, 0.0)


def needle_col(u, v, p):
    n = pnoise(Vector((p.x * 0.8, p.y * 0.8, p.z * 0.8)))
    c = Vector((0.05, 0.15, 0.17)).lerp(Vector((0.09, 0.25, 0.25)), clamp01(0.5 + n))
    c = c.lerp(Vector((0.55, 0.7, 0.75)), smooth(0.8, 1.0, u))   # oszronione końce
    return (c.x, c.y, c.z, 0.0)


def snow_col(u, v, p):
    k = 0.95 + 0.05 * pnoise(p * 2.0)
    return (0.92 * k, 0.95 * k, 1.0 * k, 0.0)


def frostspire(b, x, y, height, seed):
    """Spiralna sosna mrozu: skręcony pień, okółki płaskich, opadających gałęzi ze śniegiem, kryształowy grot."""
    r = random.Random(seed)
    z = H(x, y) - 0.4
    twist = r.uniform(0.3, 0.65)
    pts, radii = [], []
    for k in range(9):
        t = k / 8
        pts.append(Vector((x + 0.2 * math.sin(t * 5 + seed), y + 0.2 * math.cos(t * 4 + seed), z + t * height)))
        radii.append(max(0.05, (0.08 + 0.03 * height) * (1 - t * 0.92)))
    fp.tube(b, pts, radii, "PineBark", seg=7, color=bark_col)
    whorls = int(6 + height * 0.55)
    up = Vector((0, 0, 1))
    for w in range(whorls):
        t = 0.14 + 0.8 * w / whorls
        c = Vector((x, y, z + t * height))
        R = 0.45 + height * 0.3 * (1 - t) ** 0.85
        nb = 5 + int(R * 1.6)
        rot = w * twist + r.uniform(0, 0.3)
        for k in range(nb):
            a = rot + k * math.tau / nb + r.uniform(-0.15, 0.15)
            d = Vector((math.cos(a), math.sin(a), 0.0))
            side = Vector((-d.y, d.x, 0.0))
            L = R * r.uniform(0.85, 1.1)

            def path(u, d=d, L=L, c=c):
                return c + d * (L * u) + up * (-0.33 * L * math.sin(math.pi * u * 0.85) + 0.22 * L * u ** 3)

            def wid(u, L=L):
                return L * 0.42 * (0.25 + 0.75 * math.sin(math.pi * min(1.0, u * 1.05 + 0.02)))
            ribbon(b, path, wid, side, 5, "PineNeedle", needle_col)
            ribbon(b, lambda u, path=path: path(0.05 + 0.72 * u) + up * (0.05 + 0.03 * L),
                   lambda u, wid=wid: wid(0.05 + 0.72 * u) * 0.7, side, 4, "Snow", snow_col)
    tip = Vector((x, y, z + height))
    fp.tube(b, [tip - Vector((0, 0, 0.4)), tip + Vector((0, 0, 0.9 + 0.06 * height))], [0.13 + 0.012 * height, 0.0],
            "PineTip", seg=6)


def glass_col(u, v, p):
    k = 0.85 + 0.15 * pnoise(p * 1.7)
    return (k, k, k, 0.0)


def chimeglass(b, x, y, height, seed):
    """Szklane drzewo: kryształowy pień i gałęzie-pryzmaty z grotami, zwisają świecące dzwoneczki."""
    r = random.Random(seed)
    z = H(x, y) - 0.3
    base = Vector((x, y, z))
    lean = Vector((r.uniform(-1, 1), r.uniform(-1, 1), 0.0)) * 0.6
    top = base + lean + Vector((0, 0, height))
    mid = base + lean * 0.3 + Vector((r.uniform(-0.4, 0.4), r.uniform(-0.4, 0.4), height * 0.5))
    trunk = [fp_bez(base, mid, top, k / 6) for k in range(7)]
    fp.tube(b, trunk, [0.04 * height * (1 - k / 7) + 0.08 for k in range(7)], "Chimeglass", seg=6, color=glass_col)
    fp.tube(b, [top, top + (top - mid).normalized() * 1.2], [0.12, 0.0], "ChimeTip", seg=6)
    for k in range(r.randint(5, 8)):
        t = r.uniform(0.3, 0.85)
        p0 = fp_bez(base, mid, top, t)
        a = r.uniform(0, math.tau)
        d = Vector((math.cos(a), math.sin(a), r.uniform(0.35, 1.0))).normalized()
        L = height * r.uniform(0.25, 0.45) * (1.15 - t)
        p1 = p0 + d * L * 0.6
        p2 = p0 + d * L + Vector((0, 0, L * 0.15))
        fp.tube(b, [p0, p1, p2], [0.12, 0.08, 0.035], "Chimeglass", seg=6, color=glass_col)
        fp.tube(b, [p2, p2 + (p2 - p1).normalized() * 0.55], [0.08, 0.0], "ChimeTip", seg=6)
        for q in range(r.randint(2, 4)):
            hp = p1.lerp(p2, r.random())
            L2 = r.uniform(0.3, 0.9)
            bp = hp - Vector((0, 0, L2))
            fp.tube(b, [hp, bp], [0.012, 0.012], "ChimeThread", seg=3, cap_end=False)
            blob(b, bp - Vector((0, 0, 0.12)), 0.1, "ChimeBell", const((1, 1, 1)), seg=6, squash=1.6)


def fp_bez(p0, p1, p2, u):
    return p0 * (1 - u) ** 2 + p1 * (2 * u * (1 - u)) + p2 * (u * u)


def heater_bloom(b, x, y, s, seed):
    """Heater Bloom: bulwy ze świecącymi szczelinami na krótkich łodygach, wokół ciemne, mięsiste liście."""
    r = random.Random(seed)
    z = H(x, y) - 0.05
    c = Vector((x, y, z))
    up = Vector((0, 0, 1))
    for k in range(r.randint(5, 7)):
        a = k * math.tau / 6 + r.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0.0))
        side = Vector((-d.y, d.x, 0.0))
        L = s * r.uniform(0.6, 0.9)
        ribbon(b, lambda u, d=d, L=L: c + d * (L * u) + up * (0.25 * L * math.sin(math.pi * u * 0.8)),
               lambda u, L=L: L * 0.45 * math.sin(math.pi * min(1.0, u * 0.95 + 0.05)), side, 4, "HeaterLeaf",
               const((0.9, 0.6, 0.6)))

    def bulb_col(u, v, p):
        slit = 1.0 if math.sin(v * math.tau * 7) > 0.55 and 0.25 < u < 0.85 else 0.25
        cc = Vector((0.55, 0.12, 0.06)).lerp(Vector((1.0, 0.5, 0.16)), smooth(0.1, 0.6, u))
        return (cc.x, cc.y, cc.z, slit)
    for k in range(r.randint(3, 5)):
        a = r.uniform(0, math.tau)
        base = c + Vector((math.cos(a), math.sin(a), 0.0)) * s * r.uniform(0.05, 0.3)
        hgt = s * r.uniform(0.35, 0.75)
        rb = s * r.uniform(0.16, 0.26)
        fp.tube(b, [base, base + up * hgt * 0.6], [0.05 * s, 0.04 * s], "HeaterLeaf", seg=5, cap_end=False)
        prof = [(0.0, 0.0), (rb * 0.6, rb * 0.2), (rb, rb * 0.9), (rb * 0.85, rb * 1.6), (rb * 0.35, rb * 2.1),
                (0.0, rb * 2.4)]
        fp.lathe(b, prof, "HeaterBulb", Matrix.Translation(base + up * hgt * 0.5), seg=12, color=bulb_col)


def thistle(b, x, y, s, seed):
    r = random.Random(seed)
    z = H(x, y) - 0.05
    top = Vector((x + r.uniform(-0.1, 0.1), y + r.uniform(-0.1, 0.1), z + s * r.uniform(0.45, 0.85)))
    fp.tube(b, [Vector((x, y, z)), top], [0.025 * s, 0.018 * s], "ThistleStem", seg=4, cap_end=False)
    n = 22
    for k in range(n):
        yk = 1 - 2 * (k + 0.5) / n
        rr = math.sqrt(1 - yk * yk)
        a = k * 2.39996 + seed
        d = Vector((math.cos(a) * rr, math.sin(a) * rr, yk))
        L = s * r.uniform(0.16, 0.3)
        fp.tube(b, [top + d * 0.04 * s, top + d * L], [0.016 * s, 0.0], "Thistle", seg=3,
                color=lambda u, v, p: (1, 1, 1, u))


def grass_col(u, v, p):
    c = Vector((0.36, 0.28, 0.14)).lerp(Vector((0.86, 0.9, 0.95)), u ** 3)
    return (c.x, c.y, c.z, 0.0)


def moss_col(u, v, p):
    c = Vector((0.08, 0.2, 0.05)).lerp(Vector((0.3, 0.5, 0.12)), u)
    return (c.x, c.y, c.z, 0.0)


def tuft(b, x, y, s, seed, mat="FrostGrass", color=grass_col, blades=(6, 10)):
    r = random.Random(seed)
    z = H(x, y) - 0.03
    for k in range(r.randint(*blades)):
        a = r.uniform(0, math.tau)
        lean = r.uniform(0.15, 0.5)
        d = Vector((math.cos(a) * lean, math.sin(a) * lean, 1.0)).normalized()
        L = s * r.uniform(0.3, 0.6)
        base = Vector((x + math.cos(a) * 0.04, y + math.sin(a) * 0.04, z))
        side = Vector((-math.sin(a), math.cos(a), 0.0))
        out = Vector((math.cos(a), math.sin(a), 0.0))
        ribbon(b, lambda u, base=base, d=d, L=L, out=out: base + d * (L * u) + out * (0.15 * L * u * u),
               lambda u: 0.035 * s * (1 - u * 0.9), side, 3, mat, color)


def rock_color(p, up, snow_bias):
    n2 = pnoise(p * 0.9)
    band = 0.5 + 0.5 * math.sin(p.z * 3.0 + n2 * 2.0)
    c = Vector((0.2, 0.17, 0.18)).lerp(Vector((0.42, 0.4, 0.44)), band)
    lich = smooth(0.25, 0.45, pnoise(p * 0.6 + Vector((3.1, 0, 0)))) * (1 - smooth(0.4, 0.7, up))
    c = c.lerp(Vector((0.62, 0.26, 0.07)), lich * 0.8)
    snow = smooth(0.45 - snow_bias, 0.65 - snow_bias, up + 0.12 * pnoise(p * 1.4))
    c = c.lerp(Vector((0.92, 0.95, 1.0)), snow)
    return (c.x, c.y, c.z, 0.0)


def rock(b, x, y, size, seed, snow_bias=0.0, sink=0.3, res=(9, 14)):
    r = random.Random(seed)
    z = H(x, y)
    sx, sy, sz = size * r.uniform(0.8, 1.3), size * r.uniform(0.7, 1.1), size * r.uniform(0.45, 0.85)
    center = Vector((x, y, z - sz * sink))
    mtx = T(center) @ rot_z(r.uniform(0, math.tau)) @ rot_x(r.uniform(-0.15, 0.15))
    off = Vector((seed * 0.37, seed * 0.11, 0.0))

    def pos(u, v):
        th = (u - 0.5) * math.pi
        ph = v * math.tau
        p = Vector((math.cos(th) * math.cos(ph), math.cos(th) * math.sin(ph), math.sin(th)))
        k = 1.0 + 0.25 * fractal(p * 1.3 + off, 0.6, 2.0, 3)
        q = Vector((p.x * sx * k, p.y * sy * k, p.z * sz * k))
        if q.z < -sz * 0.2:
            q.z = -sz * 0.2 + (q.z + sz * 0.2) * 0.3
        return q

    def col(u, v, p):
        up = (p - center).normalized().z
        return rock_color(p, up, snow_bias)
    b.grid(pos, res[0], res[1], "Rock", mtx, col)


def icicles(b, lip, count, max_len, seed):
    r = random.Random(seed)
    for k in range(count):
        p = lip + Vector((r.uniform(-0.9, 0.9), r.uniform(-0.9, 0.9), r.uniform(-0.1, 0.05)))
        L = max_len * r.uniform(0.25, 1.0) ** 1.5
        rr = 0.035 + 0.06 * L
        j = Vector((r.uniform(-0.05, 0.05), r.uniform(-0.05, 0.05), 0.0))
        fp.tube(b, [p, p - Vector((0, 0, L * 0.5)) + j, p - Vector((0, 0, L))], [rr, rr * 0.55, 0.0], "Ice", seg=6)


def rime(b, p, count, seed):
    """Szronowe pióra: rosną pod wiatr."""
    r = random.Random(seed)
    for k in range(count):
        base = p + Vector((r.uniform(-0.6, 0.6), r.uniform(-0.6, 0.6), r.uniform(-0.2, 0.4)))
        d = Vector((-WIND.x, -WIND.y, r.uniform(-0.1, 0.35))).normalized()
        d = (d + Vector((r.uniform(-0.25, 0.25), r.uniform(-0.25, 0.25), 0))).normalized()
        L = r.uniform(0.25, 1.2)
        side = Vector((-d.y, d.x, 0.0)).normalized()
        ribbon(b, lambda u, base=base, d=d, L=L: base + d * (L * u), lambda u, L=L: 0.28 * L * (1 - u) ** 0.8,
               Vector((0, 0, 1)), 3, "Rime", const((1, 1, 1)))
        ribbon(b, lambda u, base=base, d=d, L=L: base + d * (L * u), lambda u, L=L: 0.18 * L * (1 - u) ** 0.8,
               side, 3, "Rime", const((1, 1, 1)))


def scatter_plants():
    FOCUS.extend([Vector(v["cam"][:2]) for v in VIEWS_GEOM.values()])
    FOCUS.extend([v["player"] for v in VIEWS_GEOM.values() if v.get("player") is not None])
    r = random.Random(3)
    slope, trail_d, stream_d, glac = F["slope"], F["trail_d"], F["stream_d"], F["glacier_d"]

    def free(p, h_max=60.0, s_max=0.25, trail=4.0, stream=3.0, pad=16.0):
        if abs(p.x) > HALF - 8 or abs(p.y) > HALF - 8:
            return False
        if H(p.x, p.y) > h_max or near(slope, p.x, p.y) > s_max:
            return False
        if near(trail_d, p.x, p.y) < trail or near(stream_d, p.x, p.y) < stream or (p - PAD).length < pad:
            return False
        if (p - ROBOT).length < 22 or near(F["dS"], p.x, p.y) < ARENA_R * 1.3:
            return False
        for (cc, rr, z, _a) in POOLS:
            if (p - cc).length < rr + 1.5:
                return False
        return True

    # Frostspire: zagajniki (szum) w dolinie i niżej na zboczach
    b = fp.Builder([])
    n, tries = 0, 0
    want = 70 if FAST else 150
    while n < want and tries < 20000:
        tries += 1
        p = Vector((r.uniform(-190, 190), r.uniform(-190, 120)))
        if pnoise((p.x * 0.018, p.y * 0.018, 9.0)) < 0.05 or not free(p, 48.0, 0.22, 5.0, 4.0, 18.0):
            continue
        if near(glac, p.x, p.y) < 24 or blocked(p, 3.0) or in_sight(p, 6.0) or near_cam(p, 28.0):
            continue
        frostspire(b, p.x, p.y, r.uniform(5.0, 14.0), n + 1)
        n += 1
    b.finish("Frostspire")
    # Chimeglass: zagajnik szklanych drzew + kilka przy szlaku
    b = fp.Builder([])
    n, tries = 0, 0
    while n < (12 if FAST else 22) and tries < 4000:
        tries += 1
        if n < 16:
            a, d = r.uniform(0, math.tau), 26 * math.sqrt(r.random())
            p = GROVE + Vector((math.cos(a), math.sin(a))) * d
        else:
            k = r.randint(10, len(TRAIL_PTS) - 10)
            p = TRAIL_PTS[k] + Vector((r.uniform(-12, 12), r.uniform(-12, 12)))
        if not free(p, 90.0, 0.3, 4.0, 3.0, 14.0) or blocked(p, 3.0) or in_sight(p, 3.0):
            continue
        chimeglass(b, p.x, p.y, r.uniform(4.0, 9.0), 100 + n)
        n += 1
    b.finish("Chimeglass")
    # Heater Bloom (miejsca wybrane wcześniej: topią śnieg)
    b = fp.Builder([])
    for k, (p, s) in enumerate(HEATERS):
        heater_bloom(b, p.x, p.y, s, 200 + k)
    b.finish("HeaterBloom")
    # Frost Thistle
    b = fp.Builder([])
    n, tries = 0, 0
    while n < (130 if FAST else 280) and tries < 8000:
        tries += 1
        p = Vector((r.uniform(-190, 190), r.uniform(-190, 110)))
        if not free(p, 70.0, 0.3, 2.5, 2.0, 12.0) or blocked(p, 1.5) or r.random() > detail_weight(p):
            continue
        for q in range(r.randint(1, 3)):
            pp = p + Vector((r.uniform(-1.2, 1.2), r.uniform(-1.2, 1.2)))
            thistle(b, pp.x, pp.y, r.uniform(0.7, 1.3), 300 + n * 3 + q)
        n += 1
    b.finish("Thistle")
    # szronowa trawa (tam, gdzie mało śniegu) i mech przy źródłach
    b = fp.Builder([])
    n, tries = 0, 0
    want = 900 if FAST else 2400
    snowf = F["snow"]
    while n < want and tries < 40000:
        tries += 1
        p = Vector((r.uniform(-190, 190), r.uniform(-190, 90)))
        if near(snowf, p.x, p.y) > 0.45 or not free(p, 55.0, 0.32, 2.2, 1.8, 10.0) or blocked(p, 1.2):
            continue
        if r.random() > detail_weight(p):
            continue
        for q in range(r.randint(2, 5)):
            pp = p + Vector((r.uniform(-1.0, 1.0), r.uniform(-1.0, 1.0)))
            tuft(b, pp.x, pp.y, r.uniform(0.6, 1.2), 1000 + n * 5 + q)
        n += 1
    b.finish("FrostGrass")
    b = fp.Builder([])
    for k in range(260 if FAST else 520):
        cc, rr, z, _a = POOLS[k % len(POOLS)]
        a = r.uniform(0, math.tau)
        p = cc + Vector((math.cos(a), math.sin(a))) * r.uniform(rr + 1.6, rr + 9.0)
        if any((p - c2).length < r2 + 1.4 for (c2, r2, _z, _b) in POOLS) or blocked(p, 1.0):
            continue
        tuft(b, p.x, p.y, r.uniform(0.3, 0.6), 5000 + k, "Moss", moss_col, (8, 14))
    b.finish("Moss")


def scatter_rocks():
    r = random.Random(4)
    slope, trail_d, stream_d = F["slope"], F["trail_d"], F["stream_d"]
    b = fp.Builder([])
    n, tries = 0, 0
    while n < (110 if FAST else 240) and tries < 12000:
        tries += 1
        p = Vector((r.uniform(-195, 195), r.uniform(-195, 195)))
        sl = near(slope, p.x, p.y)
        if sl > 0.55 or near(trail_d, p.x, p.y) < 4.5 or near(stream_d, p.x, p.y) < 3 or (p - PAD).length < 15:
            continue
        if (p - ROBOT).length < 20 or blocked(p, 3.5) or in_sight(p, 3.0):
            continue
        if any((p - cc).length < rr + 3 for (cc, rr, z, _a) in POOLS):
            continue
        size = r.uniform(0.6, 2.2) if r.random() < 0.8 else r.uniform(3.0, 6.5)
        rock(b, p.x, p.y, size, 400 + n, snow_bias=0.1 if H(p.x, p.y) > 30 else 0.0)
        n += 1
    # głazy przy kadrze czytania gór (żwir i skała z przodu)
    for k, (ot, on) in enumerate([(-4.0, 0.5), (-5.5, -1.5), (-3.0, 2.2)]):
        p = READ_P + READ_T * ot + READ_N * on
        rock(b, p.x, p.y, (1.6, 1.1, 0.8)[k], 900 + k)
    b.finish("Boulders")
    # piarg pod ścianami
    b = fp.Builder([])
    n, tries = 0, 0
    while n < (400 if FAST else 1000) and tries < 30000:
        tries += 1
        p = Vector((r.uniform(-195, 195), r.uniform(-195, 195)))
        sl = near(slope, p.x, p.y)
        if not 0.12 < sl < 0.4 or H(p.x, p.y) < 8 or near(trail_d, p.x, p.y) < 3 or blocked(p, 1.5):
            continue
        if r.random() > detail_weight(p) * 1.5:
            continue
        rock(b, p.x, p.y, r.uniform(0.18, 0.7), 2000 + n, 0.05, 0.25, (5, 8))
        n += 1
    for k in range(len(TRAIL_PTS) * (1 if FAST else 2)):
        q = TRAIL_PTS[r.randint(2, len(TRAIL_PTS) - 3)]
        a = r.uniform(0, math.tau)
        p = q + Vector((math.cos(a), math.sin(a))) * r.uniform(3.2, 5.5)
        if near(trail_d, p.x, p.y) < 3.0 or blocked(p, 1.2):
            continue
        rock(b, p.x, p.y, r.uniform(0.2, 0.9), 2600 + k, 0.05, 0.3, (6, 9))
    b.finish("Scree")


def scatter_ice():
    r = random.Random(6)
    slope = F["slope"]
    # sople pod krawędziami półek (więcej przy kadrach)
    b = fp.Builder([])
    n, tries = 0, 0
    ledge_c = Vector(VIEWS_GEOM["ledge"]["cam"][:2])
    while n < (160 if FAST else 380) and tries < 40000:
        tries += 1
        p = Vector((r.uniform(-190, 190), r.uniform(-150, 190)))
        if (p - ledge_c).length < 14.0:
            continue
        if near(slope, p.x, p.y) < 0.5 or H(p.x, p.y) < 8:
            continue
        g = Vector((near(F["nx"], p.x, p.y), near(F["ny"], p.x, p.y)))
        if g.length < 1e-3:
            continue
        g.normalize()
        q = p.copy()
        ok = False
        for k in range(14):                       # w górę zbocza do krawędzi półki
            q = q - g * 0.5
            if near(slope, q.x, q.y) < 0.28:
                ok = True
                break
        if not ok or blocked(q, 1.0):
            continue
        lip = Vector((q.x, q.y, H(q.x, q.y) - 0.08)) + Vector((g.x, g.y, 0.0)) * 0.3
        icicles(b, lip, r.randint(3, 8), r.uniform(0.8, 2.6), 3000 + n)
        n += 1
    b.finish("Icicles")
    # szronowe pióra przy kotle
    b = fp.Builder([])
    for k in range(80 if FAST else 170):
        a = r.uniform(0, math.tau)
        p = SUMMIT + Vector((math.cos(a), math.sin(a))) * r.uniform(ARENA_R * 0.85, ARENA_R * 1.7)
        if blocked(p, 1.5):
            continue
        rime(b, Vector((p.x, p.y, H(p.x, p.y) + r.uniform(0.0, 0.6))), r.randint(4, 9), 4000 + k)
    b.finish("Rime")
    # skały z piórami na krawędzi kotła
    b = fp.Builder([])
    for k in range(18 if FAST else 34):
        a = r.uniform(0, math.tau)
        p = SUMMIT + Vector((math.cos(a), math.sin(a))) * r.uniform(ARENA_R * 0.95, ARENA_R * 1.5)
        if blocked(p, 2.5):
            continue
        rock(b, p.x, p.y, r.uniform(1.0, 3.2), 4500 + k, snow_bias=0.15)
    b.finish("RimRocks")
    # seraki na lodowcu
    b = fp.Builder([])
    gpts = catmull(GLACIER_CTRL, 8)
    for k in range(25 if FAST else 48):
        c = gpts[r.randint(3, len(gpts) - 3)] + Vector((r.uniform(-17, 17), r.uniform(-17, 17)))
        if near(F["glacier_d"], c.x, c.y) > 18:
            continue
        sx, sy, sz = r.uniform(2.0, 5.0), r.uniform(1.6, 4.0), r.uniform(2.5, 7.0)
        center = Vector((c.x, c.y, H(c.x, c.y) + sz * 0.35))
        mtx = T(center) @ rot_z(r.uniform(0, math.tau)) @ rot_x(r.uniform(-0.3, 0.3)) @ rot_y(r.uniform(-0.3, 0.3))

        def col(u, v, p, center=center):
            up = (p - center).normalized().z
            s = smooth(0.55, 0.8, up)
            c = Vector((0.8, 0.92, 1.0)).lerp(Vector((1.25, 1.25, 1.25)), s)
            return (c.x, c.y, c.z, 0.0)
        superblob(b, "Serac", mtx, sx, sy, sz, 0.3, col, 10, 16, noise=0.12, seed=k)
    b.finish("Seracs")


# ---------------------------------------------------------------- Parujące Źródła

def trav_col(u, v, p):
    n = pnoise(p * 0.8)
    c = Vector((0.88, 0.84, 0.74)).lerp(Vector((0.78, 0.44, 0.17)), smooth(-0.1, 0.4, n))
    return (c.x, c.y, c.z, 0.0)


def springs():
    b = fp.Builder([])
    w = fp.Builder([])
    steam = []
    for k, (cc, rr, z, ang) in enumerate(POOLS):
        def shape(a, ang=ang):
            return 1.0 + 0.16 * math.sin(2 * a + ang) + 0.07 * math.sin(3 * a + ang * 1.7)

        def deform(p, u, v, rr=rr, shape=shape):
            a = math.atan2(p.y, p.x)
            return Vector((p.x * shape(a), p.y * shape(a), p.z))
        fp.lathe(w, [(0.0, z), (rr, z)], "SpringWater", T((cc.x, cc.y, 0.0)), seg=28,
                 color=const((1, 1, 1)), deform=deform)
        fp.lathe(b, [(rr + 0.3, z + 0.08), (rr + 0.5, z - 0.5), (rr + 0.7, z - 1.2), (rr + 0.95, z - 2.0)],
                 "Travertine", T((cc.x, cc.y, 0.0)), seg=28, color=trav_col, deform=deform)
        ring = []
        for i in range(29):
            a = i / 28 * math.tau
            s = shape(a)
            ring.append(Vector((cc.x + math.cos(a) * rr * s, cc.y + math.sin(a) * rr * s, z + 0.06)))
        fp.tube(b, ring, [0.32] * len(ring), "Travertine", seg=8, color=trav_col, cap_end=False)
        # nacieki na brzegu od strony spadku
        r = random.Random(k)
        nxt = POOLS[min(k + 1, len(POOLS) - 1)][0]
        down = (nxt - cc).normalized() if k < len(POOLS) - 1 else Vector((0.7, -0.7))
        for q in range(9):
            a = math.atan2(down.y, down.x) + r.uniform(-0.9, 0.9)
            s = shape(a)
            p = Vector((cc.x + math.cos(a) * (rr * s + 0.3), cc.y + math.sin(a) * (rr * s + 0.3), z + 0.05))
            L = r.uniform(0.4, 1.1)
            fp.tube(b, [p, p + Vector((math.cos(a) * 0.15, math.sin(a) * 0.15, -L))], [0.12, 0.0], "Travertine",
                    seg=6, color=trav_col)
        steam.append((Vector((cc.x, cc.y, z + 3.0)), rr * 0.95, 6.5))
    # źródło na górze: kopiec z nalotem, z którego bije para
    top = POOLS[0][0] + Vector((-4.5, 3.5))
    zt = H(top.x, top.y)
    fp.lathe(b, [(3.2, zt - 0.4), (2.6, zt + 0.6), (1.4, zt + 1.5), (0.7, zt + 1.6), (0.5, zt + 1.2)], "Travertine",
             T((top.x, top.y, 0.0)), seg=20, color=trav_col)
    steam.append((Vector((top.x, top.y, zt + 5.5)), 1.8, 9.0))
    # komin przy kadrze czytania gór
    zv = H(VENT.x, VENT.y)
    fp.lathe(b, [(2.4, zv - 0.4), (1.8, zv + 0.5), (0.9, zv + 1.0), (0.45, zv + 0.85), (0.3, zv + 0.5)],
             "Travertine", T((VENT.x, VENT.y, 0.0)), seg=18, color=trav_col)
    steam.append((Vector((VENT.x, VENT.y, zv + 4.5)), 2.4, 8.0))
    b.finish("Travertine")
    w.finish("SpringWater")
    for k, (c, r, hgt) in enumerate(steam):
        cyl_obj(f"Steam{k}", c, r, hgt, M_STEAM)


# ---------------------------------------------------------------- zamarznięty robot

def robot_col(u, v, p):
    """Zmatowiała, morsko-szara farba w panelach, rdzawe zacieki, wytarcia, ciemne szwy między płytami."""
    n = pnoise(Vector((p.x * 0.6, p.y * 0.6, p.z * 0.08)))
    n2 = pnoise(p * 0.35 + Vector((7.0, 0, 0)))
    c = Vector((0.27, 0.38, 0.39)).lerp(Vector((0.5, 0.56, 0.54)), clamp01(0.5 + n2))
    panel = (math.floor(p.x * 0.45) + math.floor(p.y * 0.45) + math.floor(p.z * 0.3)) % 3
    c = c * (0.85 + 0.1 * panel)
    seam = min(abs(p.z * 0.3 - round(p.z * 0.3)), abs(p.x * 0.45 - round(p.x * 0.45)))
    if seam < 0.035:
        c = c * 0.45
    c = c.lerp(Vector((0.4, 0.17, 0.07)), smooth(0.2, 0.48, n) * 0.85)
    c = c.lerp(Vector((0.16, 0.17, 0.18)), smooth(0.35, 0.55, n2) * 0.5)
    return (c.x, c.y, c.z, 0.0)


def hand(b, wrist, direction, up, curl, s, seed):
    r = random.Random(seed)
    d = direction.normalized()
    side = d.cross(up).normalized()
    u2 = side.cross(d).normalized()
    mh = Matrix((side, d, u2)).transposed().to_4x4()
    mh.translation = wrist + d * 1.5 * s
    superblob(b, "RobotPaint", mh, 1.7 * s, 1.9 * s, 0.85 * s, 0.45, robot_col)
    for k in range(5):
        thumb = k == 4
        base = wrist + d * (3.1 if not thumb else 1.6) * s + side * (((k - 1.5) * 0.95) if not thumb else 2.0) * s
        dirk = d.copy() if not thumb else (d + side).normalized()
        pts = [base]
        for seg in range(3):
            c = curl * r.uniform(0.7, 1.2)
            dirk = Matrix.Rotation(c, 3, side) @ dirk
            pts.append(pts[-1] + dirk * 1.05 * s)
        fp.tube(b, pts, [0.42 * s, 0.38 * s, 0.34 * s, 0.3 * s], "RobotDark", seg=8)
        for q in pts[1:-1]:
            blob(b, q, 0.44 * s, "RobotPaint", robot_col, seg=8)


RS = 1.3   # skala robota (w siadzie ok. 36 m)


def rtube(b, pts, radii, *args, **kw):
    fp.tube(b, pts, [r * RS for r in radii], *args, **kw)


def rblob(b, c, r, *args, **kw):
    blob(b, c, r * RS, *args, **kw)


def robot():
    """Zamarznięty robot: siedzi pod klifem, do pasa w lodzie z lodospadu, prawa ręka wyciągnięta przed siebie."""
    b = fp.Builder([])
    f = (PAD - ROBOT).normalized()
    yaw = math.atan2(f.y, f.x) - math.pi / 2
    W = T((ROBOT.x, ROBOT.y, SHELF_Z - 1.0)) @ rot_z(yaw) @ Matrix.Scale(RS, 4)
    wv = lambda v: W @ Vector(v)
    superblob(b, "RobotDark", W @ T((0, 0, 4.5)), 6.0, 4.6, 3.6, 0.45, robot_col)
    TM = W @ T((0, 1.0, 13.0)) @ rot_x(math.radians(-16)) @ rot_y(math.radians(7))
    tv = lambda v: TM @ Vector(v)
    superblob(b, "RobotPaint", TM, 8.0, 5.8, 8.2, 0.32, robot_col, 16, 28)
    superblob(b, "RobotPaint", TM @ T((0, 5.3, 1.2)), 5.6, 1.3, 5.2, 0.3, robot_col, 10, 18)    # płyta piersiowa
    for k in range(5):                                                                            # kratka wentylacji
        superblob(b, "RobotDark", TM @ T((0, 6.4, -3.4 + k * 1.0)), 3.6, 0.35, 0.28, 0.2, None, 6, 10)
    fp.lathe(b, [(0.0, 0.0), (1.5, 0.0), (1.5, 0.35), (1.1, 0.5), (0.0, 0.55)], "RobotGlow",
             TM @ T((-3.0, 6.3, 3.6)) @ rot_x(math.radians(-90)), seg=20)                            # rdzeń
    fp.lathe(b, [(1.55, -0.1), (2.1, 0.0), (2.1, 0.4), (1.55, 0.5)], "RobotDark",
             TM @ T((-3.0, 6.2, 3.6)) @ rot_x(math.radians(-90)), seg=20)
    rtube(b, [tv((0, 0, 7.5)), tv((0, 1.4, 9.8))], [1.8, 1.5], "RobotDark", seg=12)              # szyja
    HM = TM @ T((0, 2.2, 11.6)) @ rot_x(math.radians(-24)) @ rot_z(math.radians(18)) @ rot_y(math.radians(-10))
    superblob(b, "RobotPaint", HM, 3.8, 3.4, 3.1, 0.55, robot_col, 14, 24)
    superblob(b, "RobotVisor", HM @ T((0, 3.0, 0.4)), 3.1, 0.6, 0.72, 0.4, None, 8, 16)           # wizjer
    for sgn in (-1, 1):
        superblob(b, "RobotDark", HM @ T((sgn * 3.0, 1.0, -1.1)), 0.7, 1.8, 1.4, 0.4, None, 8, 12)
    rtube(b, [HM @ Vector((1.8, -0.5, 2.6)), HM @ Vector((2.5, -1.0, 5.2)), HM @ Vector((3.4, -0.6, 6.0))],
            [0.22, 0.18, 0.12], "RobotDark", seg=6)                                                  # złamana antena
    for sgn in (-1, 1):
        S = TM @ T((sgn * 9.0, 0.0, 5.2))
        superblob(b, "RobotDark", S, 3.0, 3.0, 3.0, 1.0, None, 10, 16)
        superblob(b, "RobotPaint", S @ T((sgn * 0.8, 0.0, 2.2)) @ rot_y(sgn * math.radians(-22)), 4.6, 4.8, 2.4, 0.42,
                  robot_col, 12, 20)
    rblob(b, tv((9.6, 1.5, 8.6)), 0.5, "RobotLamp", const((1, 1, 1)), seg=8)                         # lampka na barku
    # lewa ręka zwisa, dłoń na ziemi w lodzie
    sL, eL, wL = tv((-9.6, 0.5, 4.2)), wv((-12.5, 3.5, 7.0)), wv((-12.0, 8.5, 1.3))
    rtube(b, [sL, eL], [2.2, 1.9], "RobotPaint", seg=14, color=robot_col)
    rblob(b, eL, 2.2, "RobotDark", None, seg=12)
    rtube(b, [eL, wL], [1.9, 1.5], "RobotPaint", seg=14, color=robot_col)
    hand(b, wL, (wL - eL).normalized() + Vector((0, 0, -0.6)), Vector((0, 0, 1)), 0.25, RS, 1)
    # prawa ręka wyciągnięta w przód i w górę
    sR, eR, wR = tv((9.6, 0.5, 4.2)), wv((12.5, 7.0, 15.0)), wv((9.5, 14.0, 21.5))
    rtube(b, [sR, eR], [2.2, 1.9], "RobotPaint", seg=14, color=robot_col)
    rblob(b, eR, 2.2, "RobotDark", None, seg=12)
    rtube(b, [eR, wR], [1.9, 1.5], "RobotPaint", seg=14, color=robot_col)
    hand(b, wR, (wR - eR).normalized(), Vector((0, 0, 1)), 0.35, RS, 2)
    # nogi w siadzie (kolana nad lodem)
    for sgn in (-1, 1):
        hip, knee, ankle = wv((sgn * 3.6, 0.5, 4.0)), wv((sgn * 5.8, 9.0, 7.5)), wv((sgn * 6.2, 11.5, 0.5))
        rtube(b, [hip, knee], [2.6, 2.2], "RobotDark", seg=14)
        superblob(b, "RobotPaint", T(knee) @ rot_z(yaw), 2.4, 2.3, 2.2, 0.6, robot_col, 10, 16)
        rtube(b, [knee, ankle], [2.1, 1.8], "RobotPaint", seg=14, color=robot_col)
    # przewody z pleców do ziemi
    for sgn in (-1, 0, 1):
        a = tv((sgn * 3.0, -5.6, 3.0))
        c = wv((sgn * 6.5, -9.5, 0.2))
        m = (a + c) * 0.5 + Vector((0, 0, -2.0))
        rtube(b, [fp_bez(a, m, c, k / 6) for k in range(7)], [0.55] * 7, "RobotDark", seg=8)
    # tłoki wzdłuż ramion, pancerne płyty na przedramionach
    up = Vector((0, 0, 1))
    for (s_, e_, w_) in ((sL, eL, wL), (sR, eR, wR)):
        ax = (e_ - s_).normalized()
        side = ax.cross(up)
        side = side.normalized() if side.length > 0.1 else Vector((1, 0, 0))
        for sg in (-1, 1):
            a0 = s_ + side * (sg * 1.9 * RS) + ax * (1.0 * RS)
            a1 = e_ - ax * (1.3 * RS) + side * (sg * 1.6 * RS)
            rtube(b, [a0, a0.lerp(a1, 0.55)], [0.45, 0.45], "RobotDark", seg=8)
            rtube(b, [a0.lerp(a1, 0.5), a1], [0.3, 0.3], "RobotPaint", seg=8, color=robot_col)
        fa = w_ - e_
        y = fa.normalized()
        x = y.cross(up)
        x = x.normalized() if x.length > 0.1 else Vector((1, 0, 0))
        z = x.cross(y)
        mf = Matrix((x, y, z)).transposed().to_4x4()
        mf.translation = e_ + fa * 0.5 + z * (1.1 * RS)
        superblob(b, "RobotPaint", mf @ Matrix.Scale(RS, 4), 2.1, fa.length / RS * 0.36, 0.9, 0.35, robot_col, 10, 16)
    # plecak z reaktorem i żebrami chłodzenia
    superblob(b, "RobotDark", TM @ T((0, -7.0, 1.5)), 6.2, 2.6, 6.5, 0.35, None, 12, 20)
    for k in range(7):
        superblob(b, "RobotPaint", TM @ T((-4.8 + k * 1.6, -9.6, 2.0)), 0.25, 1.5, 5.2, 0.2, robot_col, 6, 10)
    # "uszy" i trzy soczewki w wizjerze (obce, nie ludzkie)
    for sgn in (-1, 1):
        superblob(b, "RobotDark", HM @ T((sgn * 3.9, 0.2, 0.4)), 0.55, 1.5, 1.5, 0.6, None, 8, 12)
    for k, xo in enumerate((-1.6, 0.0, 1.6)):
        rblob(b, HM @ Vector((xo, 3.7, 0.45 + (0.18 if k == 1 else 0.0))), 0.42 if k == 1 else 0.3, "RobotGlow",
              const((1, 1, 1)), seg=10)
    # wyrwana płyta na piersi: ciemna dziura i zwisające przewody
    superblob(b, "RobotDark", TM @ T((4.3, 5.9, -1.2)), 1.9, 0.5, 1.5, 0.5, None, 8, 12)
    hole = tv((4.3, 6.3, -1.8))
    for k in range(4):
        end = hole + Vector((0.5 * k - 0.8, 0.6, -4.5 - k * 1.2)) * RS
        m = hole.lerp(end, 0.5) + Vector((0.3, 0.8, 0.5))
        rtube(b, [fp_bez(hole, m, end, q / 6) for q in range(7)], [0.22] * 7, "RobotDark", seg=6)
    # przewody zwisające z wyciągniętej ręki
    for k in range(3):
        a = eR.lerp(wR, 0.15 + 0.25 * k) - Vector((0, 0, 1.4 * RS))
        c = eR.lerp(wR, 0.35 + 0.25 * k) - Vector((0, 0, 1.4 * RS))
        m = (a + c) * 0.5 - Vector((0, 0, (2.5 + k) * RS))
        rtube(b, [fp_bez(a, m, c, q / 8) for q in range(9)], [0.18] * 9, "RobotDark", seg=6)
    obj = b.finish("Robot")
    snow_dust(obj, 0.55, {"RobotPaint", "RobotDark"})
    # lód: bryła wokół dolnej części, lodospad z klifu, sople na ręce i brodzie
    ib = fp.Builder([])
    superblob(ib, "Ice", W @ T((0, 2.5, 1.5)), 15.0, 12.5, 7.5, 0.65, None, 28, 48, noise=0.26, seed=3.0)
    rc = random.Random(77)
    for k in range(9):                                     # bryły lodu wokół (jak spękany lodospad)
        a = rc.uniform(-2.2, 2.2) - math.pi / 2
        loc = (math.cos(a) * rc.uniform(13, 18), 2.5 + math.sin(a) * -rc.uniform(11, 15), rc.uniform(0.5, 3.0))
        superblob(ib, "Ice", W @ T(loc) @ rot_z(rc.uniform(0, 3)) @ rot_x(rc.uniform(-0.4, 0.4)),
                  rc.uniform(2.0, 4.0), rc.uniform(1.6, 3.2), rc.uniform(2.0, 5.0), 0.4, None, 10, 16, noise=0.2, seed=k)
    sn = fp.Builder([])                                    # zaspy przy lodzie
    for k in range(7):
        a = -math.pi / 2 + (k - 3) * 0.42
        loc = (math.cos(a) * 15.5, 2.5 - math.sin(a) * -13.5, -0.6)
        superblob(sn, "Snow", W @ T(loc) @ rot_z(a), 6.0, 3.5, 1.6, 0.9, snow_col, 10, 16, noise=0.15, seed=k + 20)
    sn.finish("RobotDrifts")
    for k, x in enumerate((-11, -6, -1.5, 3, 8, 12)):
        r = random.Random(30 + k)
        a = wv((x, -14.0, 20.0 + r.uniform(-1, 2)))
        m = wv((x * 0.9, -10.5, 12.0))
        c = wv((x * 0.75, -5.0, 4.0))
        rtube(ib, [fp_bez(a, m, c, q / 8) for q in range(9)], [r.uniform(1.4, 2.2) + q * 0.18 for q in range(9)],
                "Ice", seg=12, wobble=0.25, seed=k)
    sb = fp.Builder([])
    for k in range(9):
        p = eR.lerp(wR, (k + 0.5) / 9) - Vector((0, 0, 1.6))
        icicles(sb, p, 3, 2.6, 60 + k)
    icicles(sb, HM @ Vector((0, 2.8, -2.4)), 6, 1.6, 80)
    icicles(sb, wR + Vector((0, 0, -0.8)), 6, 2.2, 81)
    ib.finish("RobotIce")
    sb.finish("RobotIcicles")


# ---------------------------------------------------------------- szczyt: oczy w śnieżycy, lądowisko

def cat_eyes():
    b = fp.Builder([])
    for k, ang in enumerate((62.0, 92.0, 118.0)):
        a = math.radians(ang)
        p = SUMMIT + Vector((math.cos(a), math.sin(a))) * (ARENA_R * 0.92 + k * 1.5)
        z = H(p.x, p.y) + 1.25 + 0.15 * k
        to_c = (SUMMIT - p).normalized()
        side = Vector((-to_c.y, to_c.x, 0.0))
        for row, (dz, gap) in enumerate(((0.0, 0.26), (-0.32, 0.17))):   # cztery oczy: dwie pary
            for sgn in (-1, 1):
                blob(b, Vector((p.x, p.y, z + dz)) + side * (sgn * gap), 0.075 - 0.015 * row, "CatEye",
                     const((1, 1, 1)), seg=6)
    b.finish("CatEyes")


def landing_pad():
    b = fp.Builder([])
    fp.lathe(b, [(0.0, 0.0), (4.6, 0.0), (4.6, 0.25), (4.2, 0.35), (0.0, 0.35)], "PadMetal",
             T((PAD.x, PAD.y, PAD_Z - 0.1)), seg=40, color=const((1, 1, 1)))
    for k in range(12):
        a = k / 12 * math.tau
        blob(b, Vector((PAD.x + math.cos(a) * 4.35, PAD.y + math.sin(a) * 4.35, PAD_Z + 0.27)), 0.09, "PadLight",
             const((1, 1, 1)), seg=6)
    b.finish("Pad")


def flakes(name, center, radius, count, z_lo, z_hi, streak=0.0, size=0.035, seed=0):
    r = random.Random(seed)
    bm = bmesh.new()
    down = Vector((WIND.x, WIND.y, -0.35)).normalized()
    cams = [Vector(v["cam"]) for v in VIEWS_GEOM.values()]
    for k in range(count):
        a = r.uniform(0, math.tau)
        d = radius * math.sqrt(r.random())
        x, y = center.x + math.cos(a) * d, center.y + math.sin(a) * d
        p = Vector((x, y, H(x, y) + r.uniform(z_lo, z_hi)))
        if any((p - c).length < 5.0 for c in cams):
            continue
        if streak > 0:
            L = streak * r.uniform(0.6, 1.3)
            e = down * L
            for side in (Vector((0, 0, size)), Vector((-WIND.y * size, WIND.x * size, 0))):
                vs = [bm.verts.new(q) for q in (p - side, p + side, p + e + side * 0.3, p + e - side * 0.3)]
                bm.faces.new(vs)
        else:
            s = size * r.uniform(0.6, 1.4)
            vs = [bm.verts.new(p + q * s) for q in (Vector((0, 0, 1)), Vector((0.94, 0, -0.33)),
                                                    Vector((-0.47, 0.82, -0.33)), Vector((-0.47, -0.82, -0.33)))]
            for tri in ((0, 1, 2), (0, 2, 3), (0, 3, 1), (1, 3, 2)):
                bm.faces.new([vs[i] for i in tri])
    return mesh_from_bm(name, bm, M["Flake"])


def volumes():
    haze = box_obj("Haze", (0, 0, 70), (430, 430, 160), 0.0, M_HAZE)
    bliz = box_obj("Blizzard", (SUMMIT.x, SUMMIT.y, ARENA_Z + 30.0), (150, 150, 84), 0.0, M_BLIZ)
    yaw = math.atan2(WIND.y, WIND.x)
    c = SUMMIT + WIND * (ARENA_R + 30.0)
    drift = box_obj("Spindrift", (c.x, c.y, ARENA_Z + 18.0), (70, 16, 20), yaw, M_DRIFT)
    return haze, bliz, drift


# ---------------------------------------------------------------- niebo, światło, render

SKY = {}


def world_and_sun():
    w = bpy.data.worlds.new("PeaksWorld")
    scene.world = w
    w.use_nodes = True
    nt = w.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputWorld")
    bg = nt.nodes.new("ShaderNodeBackground")
    nt.links.new(bg.outputs[0], out.inputs["Surface"])
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(tc.outputs["Generated"], sep.inputs[0])
    z = sep.outputs["Z"]
    grad = math_node(nt, "POWER", map_range(nt, z, -0.04, 0.7, 0.0, 1.0), 0.65)
    sky = mix_col(nt, (0.78, 0.86, 0.96), (0.16, 0.38, 0.82), grad)
    SKY["mix"] = sky
    # gwiazdy
    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.inputs["Scale"].default_value = 260.0
    nt.links.new(tc.outputs["Generated"], vor.inputs["Vector"])
    star = math_node(nt, "POWER", map_range(nt, vor.outputs["Distance"], 0.0, 0.05, 1.0, 0.0), 5.0)
    star = math_node(nt, "MULTIPLY", star, map_range(nt, z, 0.02, 0.15, 0.0, 1.0))
    sk_star = nt.nodes.new("ShaderNodeMath")
    sk_star.operation = "MULTIPLY"
    nt.links.new(star, sk_star.inputs[0])
    sk_star.inputs[1].default_value = 0.0
    SKY["stars"] = sk_star.inputs[1]
    # zorza: falista wstęga w poprzek północnego nieba; jasny dolny brzeg, ku górze blednie, pionowe promienie
    az = math_node(nt, "ARCTAN2", sep.outputs["Y"], sep.outputs["X"])

    def noise1d(w_scale, offset, scale=1.0):
        nz = nt.nodes.new("ShaderNodeTexNoise")
        nz.noise_dimensions = "1D"
        nz.inputs["Scale"].default_value = scale
        nz.inputs["Detail"].default_value = 2.0
        nt.links.new(math_node(nt, "ADD", math_node(nt, "MULTIPLY", az, w_scale), offset), nz.inputs["W"])
        return nz.outputs["Fac"]

    inten = None
    for (w_scale, offset, z0, amp, weight) in ((2.2, 0.0, 0.17, 0.2, 1.0),):
        zc = math_node(nt, "ADD", z0, math_node(nt, "MULTIPLY", noise1d(w_scale, offset), amp))
        dz = math_node(nt, "SUBTRACT", z, zc)
        lower = map_range(nt, dz, -0.006, 0.004, 0.0, 1.0)
        fade = math_node(nt, "POWER", map_range(nt, dz, 0.0, 0.16, 1.0, 0.0), 1.8)
        rays = map_range(nt, noise1d(w_scale * 22.0, offset + 3.0), 0.3, 0.7, 0.2, 1.3)
        one = math_node(nt, "MULTIPLY", math_node(nt, "MULTIPLY", lower, fade), math_node(nt, "MULTIPLY", rays, weight))
        inten = one if inten is None else math_node(nt, "ADD", inten, one)
    north = map_range(nt, sep.outputs["Y"], -0.25, 0.3, 0.0, 1.0)
    inten = math_node(nt, "MULTIPLY", inten, north)
    ak = nt.nodes.new("ShaderNodeMath")
    ak.operation = "MULTIPLY"
    nt.links.new(inten, ak.inputs[0])
    ak.inputs[1].default_value = 0.0
    SKY["aurora"] = ak.inputs[1]
    acol = mix_col(nt, (0.15, 1.0, 0.45), (0.65, 0.25, 1.0), map_range(nt, z, 0.2, 0.5, 0.0, 1.0))
    aur = nt.nodes.new("ShaderNodeVectorMath")
    aur.operation = "SCALE"
    nt.links.new(sk(acol, "Result", True), aur.inputs[0])
    nt.links.new(ak.outputs[0], aur.inputs["Scale"])
    s1 = mix_col(nt, sk(sky, "Result", True), (1, 1, 1), sk_star.outputs[0], "ADD")
    s2 = mix_col(nt, sk(s1, "Result", True), aur.outputs["Vector"], 1.0, "ADD")
    nt.links.new(sk(s2, "Result", True), bg.inputs["Color"])
    SKY["bg"] = bg
    sun = bpy.data.lights.new("Sun", "SUN")
    sun.angle = math.radians(1.2)
    so = link(bpy.data.objects.new("Sun", sun))
    return bg, sun, so


def set_mode(mode, env, helmet, lamps=()):
    bg, sun, so = env
    night = mode == "night"
    for sock, day, nite in GLOW:
        sock.default_value = nite if night else day
    skym = SKY["mix"]
    vol = HAZE_VOL
    if mode == "day":
        hz, zn, sk_, st, au = (0.78, 0.86, 0.96), (0.16, 0.38, 0.82), 1.0, 0.0, 0.0
        sun.energy, sun.color, d = 4.6, (1.0, 0.94, 0.85), (-0.86, 0.22, -0.46)
        vol.inputs["Color"].default_value = (0.78, 0.87, 1.0, 1)
        vol.inputs["Density"].default_value = 0.0009
        BLIZ_K.default_value = 0.2
    elif mode == "dusk":
        hz, zn, sk_, st, au = (1.0, 0.62, 0.52), (0.2, 0.26, 0.58), 0.9, 0.0, 0.0
        sun.energy, sun.color, d = 5.5, (1.0, 0.55, 0.4), (-0.93, 0.15, -0.22)
        vol.inputs["Color"].default_value = (1.0, 0.78, 0.74, 1)
        vol.inputs["Density"].default_value = 0.0011
        BLIZ_K.default_value = 0.2
    elif mode == "storm":
        hz, zn, sk_, st, au = (0.42, 0.47, 0.55), (0.28, 0.32, 0.4), 0.7, 0.0, 0.0
        sun.energy, sun.color, d = 0.8, (0.85, 0.9, 1.0), (-0.6, 0.4, -0.7)
        vol.inputs["Color"].default_value = (0.6, 0.66, 0.75, 1)
        vol.inputs["Density"].default_value = 0.002
        BLIZ_K.default_value = 0.02
    else:  # noc
        hz, zn, sk_, st, au = (0.012, 0.02, 0.04), (0.002, 0.004, 0.012), 1.0, 5.0, 0.85
        sun.energy, sun.color, d = 0.28, (0.6, 0.7, 1.0), (0.4, 0.3, -0.6)
        vol.inputs["Color"].default_value = (0.35, 0.45, 0.65, 1)
        vol.inputs["Density"].default_value = 0.0007
        BLIZ_K.default_value = 0.08
    sk(skym, "A").default_value = (*hz, 1)
    sk(skym, "B").default_value = (*zn, 1)
    bg.inputs["Strength"].default_value = sk_
    SKY["stars"].default_value = st
    SKY["aurora"].default_value = au
    so.rotation_euler = Vector(d).to_track_quat("-Z", "Y").to_euler()
    vol.inputs["Anisotropy"].default_value = 0.3
    helmet.data.energy = 25.0 if night else 0.0


def setup_render():
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = eng
            break
        except TypeError:
            pass
    ee = scene.eevee
    for k, v in (("taa_render_samples", 16 if FAST else 64), ("use_raytracing", True),
                 ("volumetric_end", 520.0), ("volumetric_tile_size", "4" if FAST else "2"),
                 ("use_volumetric_shadows", True), ("volumetric_samples", 64 if FAST else 128),
                 ("volumetric_sample_distribution", 0.85), ("use_shadows", True)):
        try:
            setattr(ee, k, v)
        except Exception as e:
            print("eevee", k, e)
    scene.render.resolution_x = 960 if FAST else 1600
    scene.render.resolution_y = 540 if FAST else 900
    scene.render.image_settings.file_format = "PNG"
    try:
        scene.view_settings.view_transform = "AgX"
        scene.view_settings.look = "AgX - Medium High Contrast"
    except Exception as e:
        print("cm", e)
    try:
        tree = bpy.data.node_groups.new("Comp", "CompositorNodeTree")
        scene.compositing_node_group = tree
        tree.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
        rl = tree.nodes.new("CompositorNodeRLayers")
        gl = tree.nodes.new("CompositorNodeGlare")
        out = tree.nodes.new("NodeGroupOutput")
        for sname, val in (("Type", "Bloom"), ("Threshold", 1.2), ("Strength", 0.3), ("Size", 0.5), ("Quality", "High")):
            s = gl.inputs.get(sname)
            if s is not None:
                try:
                    s.default_value = val
                except Exception as e:
                    print("glare", sname, e)
        tree.links.new(rl.outputs["Image"], gl.inputs["Image"])
        tree.links.new(gl.outputs["Image"], out.inputs[0])
        scene.render.use_compositing = True
    except Exception as e:
        print("glare setup failed:", e)


def add_player():
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "art", "models", "player.glb"))
    new = [o for o in bpy.data.objects if o not in before]
    rig = link(bpy.data.objects.new("PlayerRig", None))
    for o in new:
        if o.parent is None:
            o.parent = rig
    return rig


def place(player, helmet, v):
    if v.get("player") is None:
        player.hide_render = True
        return
    player.hide_render = False
    p = v["player"]
    z = v.get("player_z", H(p.x, p.y))
    face = v["face"]
    player.location = (p.x, p.y, z)
    player.rotation_euler.z = math.atan2(face.y, face.x) - math.pi / 2
    c = Vector(v["cam"][:2])
    toward = (c - p).normalized()
    helmet.location = (p.x + toward.x * 0.9, p.y + toward.y * 0.9, z + 2.4)


def aim(cam, v):
    cam.location = v["cam"]
    cam.data.lens = v["lens"]
    cam.rotation_euler = (Vector(v["target"]) - Vector(v["cam"])).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam


def render(name):
    path = os.path.join(SKETCH_DIR, name)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("rendered", path)


def main():
    build_heights()
    define_frames()
    pick_heaters()
    terrain()
    scatter_plants()
    scatter_rocks()
    scatter_ice()
    springs()
    robot()
    cat_eyes()
    landing_pad()
    haze, bliz, drift = volumes()
    fl = {}
    for key in ("valley", "reading", "ledge", "springs", "robot"):
        c = Vector(VIEWS_GEOM[key]["cam"][:2])
        fl[key] = flakes("Flakes_" + key, c, 26.0, 700 if FAST else 1400, 0.3, 12.0, size=0.025, seed=len(fl))
    fl["summit"] = flakes("Flakes_summit", SUMMIT, 30.0, 2500 if FAST else 5000, 0.2, 14.0, streak=0.32,
                          size=0.014, seed=9)
    sd = VIEWS_GEOM["spindrift"]
    fl["spindrift"] = flakes("Flakes_spindrift", Vector(sd["cam"][:2]), 22.0, 900 if FAST else 1800, 0.3, 10.0,
                             seed=11)
    env = world_and_sun()
    setup_render()
    player = add_player()
    hl = bpy.data.lights.new("HelmetLamp", "POINT")
    hl.color = (1.0, 0.92, 0.75)
    hl.shadow_soft_size = 0.3
    helmet = link(bpy.data.objects.new("HelmetLamp", hl))
    cam = link(bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")))
    cam.data.clip_end = 1500
    try:
        bpy.context.preferences.filepaths.file_preview_type = "NONE"
    except Exception as e:
        print("preview", e)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "source", "frost_peaks.blend"))
    print("trail length", round(TRAIL_S[-1]), "m, rise", round(TRAIL_Z[-1] - TRAIL_Z[0]), "m; arena floor",
          round(ARENA_Z, 1), "shelf", round(SHELF_Z, 1), "pad", round(PAD_Z, 1), "max", round(float(F["h"].max()), 1))

    def shot(key, mode, fname, view=None):
        v = VIEWS_GEOM[view or key]
        set_mode(mode, env, helmet)
        place(player, helmet, v)
        aim(cam, v)
        render(fname)

    if "valley" in VIEWS:
        shot("valley", "day", "peaks_1_valley_day.png")
    if "reading" in VIEWS:
        shot("reading", "day", "peaks_2_reading.png")
    if "ledge" in VIEWS:
        shot("ledge", "dusk", "peaks_3_ledge_dusk.png")
    if "springs" in VIEWS:
        shot("springs", "day", "peaks_4_springs.png")
    if "robot" in VIEWS:
        shot("robot", "day", "peaks_5_frozen_robot.png")
    if "summit" in VIEWS:
        shot("summit", "storm", "peaks_6_summit_blizzard.png")
    if "night" in VIEWS:
        shot("night", "night", "peaks_7_night_aurora.png", "valley")
    if "overview" in VIEWS:
        hidden = [haze, bliz, drift] + list(fl.values()) + [o for o in scene.objects if o.name.startswith("Steam")]
        for o in hidden:
            o.hide_render = True
        g = dict(cam=(300.0, -330.0, 330.0), target=(-12.0, 8.0, 30.0), lens=26, player=None)
        set_mode("day", env, helmet)
        place(player, helmet, g)
        aim(cam, g)
        render("peaks_8_overview.png")
        for o in hidden:
            o.hide_render = False
    if "spindrift" in VIEWS:
        render_spindrift(cam, player, helmet, env, fl["spindrift"])


def render_spindrift(cam, player, helmet, env, fl_obj):
    """Zamieć na szczycie i śnieg zdmuchiwany z grani: klatki -> GIF."""
    v = VIEWS_GEOM["spindrift"]
    set_mode("day", env, helmet)
    place(player, helmet, v)
    aim(cam, v)
    rx, ry = scene.render.resolution_x, scene.render.resolution_y
    scene.render.resolution_x, scene.render.resolution_y = 640, 360
    samples = scene.eevee.taa_render_samples
    scene.eevee.taa_render_samples = 16
    frames_dir = os.path.join(SKETCH_DIR, "_spindrift_frames")
    os.makedirs(frames_dir, exist_ok=True)
    n = 12 if FAST else 24
    base = fl_obj.location.copy()
    for i in range(n):
        t = i / n
        ANIM["bliz_loc"].default_value = (-t * 1.6, 0.0, 0.0)
        ANIM["bliz_w"].default_value = math.sin(t * math.tau) * 0.4
        ANIM["drift_loc"].default_value = (-t * 2.2, 0.0, 0.0)
        ANIM["drift_w"].default_value = math.sin(t * math.tau) * 0.5
        fl_obj.location = base + Vector((WIND.x * 3.0 * t, WIND.y * 3.0 * t, -1.2 * t))
        scene.render.filepath = os.path.join(frames_dir, f"f{i:03d}.png")
        bpy.ops.render.render(write_still=True)
    scene.render.resolution_x, scene.render.resolution_y = rx, ry
    scene.eevee.taa_render_samples = samples
    ff = shutil.which("ffmpeg")
    gif = os.path.join(SKETCH_DIR, "peaks_9_spindrift.gif")
    if ff:
        subprocess.run([ff, "-y", "-framerate", "10", "-i", os.path.join(frames_dir, "f%03d.png"),
                        "-vf", "split[a][b];[a]palettegen[p];[b][p]paletteuse", gif], check=False)
        shutil.copy(os.path.join(frames_dir, f"f{n // 2:03d}.png"), os.path.join(SKETCH_DIR, "peaks_9_spindrift_frame.png"))
        shutil.rmtree(frames_dir, ignore_errors=True)
        print("gif", gif)
    else:
        print("ffmpeg not found; frames in", frames_dir)


if __name__ == "__main__":  # import z peaks_robot.py tylko bierze funkcje (robot do gry)
    main()
