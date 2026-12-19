"""Szkice etapu 1 planu postaci (docs/Postacie_plan.md): kosmiczny język stworów. Do akceptacji, nie modele do gry.

Sześć obecnych ról w obcej wersji, każda na innym planie ciała (ta sama rola w grze, inny wygląd i ruch):
  Muncher        -> tocznik: obręcz toczy się, ciało wisi w środku na ścięgnach, na obręczy pyszczki
  Puffer Frog    -> skoczek: pęcherz z gazem na jednej sprężystej nodze, w środku świecące gruczoły
  Razorwing      -> wirnik: pierścień płetw-ostrzy kręci się wokół ciała z jednym okiem
  Thornback      -> promienisty: pięć ramion z kolcami, kopuła z trojgiem oczu, szczęki od spodu
  Bog Basilisk   -> sześcionóg ślizgacz: sunie po wodzie, zamiast grzebienia wachlarz oczu na słupkach
  Stilt Shoebill -> trójnóg z wabikiem: trzy szczudła, bez głowy, ze środka zwisa świecąca paszcza-wabik

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/alien_sketch.py -- [arkusze...]
Arkusze: lineup (dzień), night (noc), silhouettes (dziś / propozycja jako czarne cienie z boku), gifs (ruch każdego stwora;
`only=muncher,puffer,...` wybiera stwory). Bez argumentów wszystkie. SKETCH_FAST=1 = szybki podgląd.
Wynik: art/source/sketches/alien_1_lineup_day.png, alien_1_lineup_night.png, alien_2_silhouettes.png, alien_3_<stwór>.gif
(klatki w katalogu tymczasowym, GIF składa ffmpeg). Źródło: art/source/alien_sketch.blend.
"""
import bpy, math, os, sys, shutil, subprocess, tempfile
from mathutils import Vector, Matrix
from mathutils.noise import noise as pnoise

sys.path.insert(0, os.path.dirname(__file__))
import marsh_stage1_sketch as sk  # noqa: E402  (czyści scenę, materiały szkiców, lsphere, ellip_tube, cone, farmer)
import forest_props as fp  # noqa: E402

ROOT = fp.ROOT
SKETCH_DIR = fp.SKETCH_DIR
FAST = fp.FAST
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ALL_SHEETS = ["lineup", "night", "silhouettes", "gifs"]
SHEETS = [a for a in ARGV if a in ALL_SHEETS] or ALL_SHEETS
ONLY = next((a.split("=", 1)[1].split(",") for a in ARGV if a.startswith("only=")), None)
FRAMES_DIR = os.environ.get("ALIEN_FRAMES") or os.path.join(tempfile.gettempdir(), "alien_frames")
scene = bpy.context.scene
Builder, tube, lathe = fp.Builder, fp.tube, fp.lathe
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))


# ------------------------------------------------------------------ materiały (kolor z wierzchołków, jak w modelach do gry)

def add(name, m):
    fp.M[name] = m
    return m


add("AlBody", fp.plain("AlBody", (1, 1, 1), 0.55))
add("AlShell", fp.plain("AlShell", (1, 1, 1), 0.3))
_mem = add("AlMembrane", fp.plain("AlMembrane", (1, 1, 1), 0.2))
_bsdf = next(n for n in _mem.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
_bsdf.inputs["Alpha"].default_value = 0.5
_fin = add("AlFin", fp.plain("AlFin", (1, 1, 1), 0.3))
next(n for n in _fin.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Alpha"].default_value = 0.82
add("AlGlowTeal", fp.glow("AlGlowTeal", (0.3, 0.9, 0.85), (0.3, 1.0, 0.9), 4.0, 4.0))
add("AlGlowAmber", fp.glow("AlGlowAmber", (1.0, 0.6, 0.2), (1.0, 0.55, 0.15), 6.0, 6.0))
add("AlGlowPink", fp.glow("AlGlowPink", (1.0, 0.45, 0.7), (1.0, 0.35, 0.7), 4.0, 4.0))
add("AlGlowLime", fp.glow("AlGlowLime", (0.7, 1.0, 0.3), (0.75, 1.0, 0.25), 5.0, 5.0))
add("AlGlowYellow", fp.glow("AlGlowYellow", (1.0, 0.9, 0.35), (1.0, 0.85, 0.3), 5.0, 5.0))


def C(r, g, b):
    return lambda u, v, p: (r, g, b, 0.0)


def mottle(c1, c2, scale, thr):
    return lambda u, v, p: (*(c2 if pnoise(p * scale) > thr else c1), 0.0)


def bands(c1, c2, n):
    return lambda u, v, p: (*(c1 if int(u * n) % 2 == 0 else c2), 0.0)


def smooth01(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3 - 2 * x)


def cubic(p0, p1, p2, p3, u):
    a, b, c = p0.lerp(p1, u), p1.lerp(p2, u), p2.lerp(p3, u)
    return a.lerp(b, u).lerp(b.lerp(c, u), u)


def along(pts, u):
    fi = u * (len(pts) - 1)
    i = min(int(fi), len(pts) - 2)
    return pts[i].lerp(pts[i + 1], fi - i)


def torus(b, c, ex, ey, n, R, r, mat, nu=48, nv=12, phase=0.0, color=None):
    """Pierścień: okrąg w płaszczyźnie (ex, ey), przekrój wokół normalnej n."""
    def pos(u, v):
        a, w = phase + u * math.tau, v * math.tau
        rad = ex * math.cos(a) + ey * math.sin(a)
        return c + rad * (R + r * math.cos(w)) + n * (r * math.sin(w))
    b.grid(pos, nu, nv, mat, color=color)


def friendly_eye(d, c, fwd, r):
    """Oko przyjazne: białko, źrenica, błysk."""
    sk.lsphere(d, c, r, "KinEyeWhite", seg=16)
    sk.lsphere(d, c + fwd * r * 0.62, r * 0.55, "Eye", seg=12)
    sk.lsphere(d, c + fwd * r * 1.0 + Vector((0, -0.3 * r, 0.38 * r)), r * 0.17, "EyeGlow", seg=8)


def glow_eye(d, c, fwd, r, mat):
    """Oko wroga: świecąca kula z pionową, ciemną źrenicą (patrzy wzdłuż fwd = +X)."""
    sk.lsphere(d, c, r, mat, seg=14)
    sk.lsphere(d, c + fwd * r * 0.82, r * 0.42, "Eye", scale=(0.35, 0.5, 1.15), seg=10)


def fin(b, name, smooth=0):
    if len(b.bm.faces) == 0:
        b.bm.free()
        return None
    o = b.finish(name)
    if smooth:
        md = o.modifiers.new("Smooth", "SUBSURF")
        md.levels = smooth
        md.render_levels = smooth
    return o


def done(name, b, d, loc=(0, 0, 0), rot=(0, 0, 0)):
    objs = [o for o in (fin(b, name + "Body", 1), fin(d, name + "Detail")) if o]
    for o in objs:
        o.location = loc
        o.rotation_euler = rot
    return objs


# ------------------------------------------------------------------ stwory (przód = +X, t = faza ruchu 0..1)

def muncher(t=0.1):
    """Tocznik: obręcz z chityny toczy się, ciało wisi w środku na ścięgnach i zostaje poziomo; na obręczy pyszczki."""
    b, d = Builder([]), Builder([])
    R, r = 0.42, 0.075
    H = R + r
    spin = t * math.tau
    lilac, pale, mint, mint2 = (0.48, 0.36, 0.72), (0.84, 0.78, 0.94), (0.55, 0.85, 0.7), (0.38, 0.68, 0.55)
    torus(b, Vector((0, 0, H)), Z, X, Y, R, r, "AlShell", nu=64, nv=12, phase=spin,
          color=lambda u, v, p: (*(lilac if int(u * 24) % 2 else pale), 0.0))
    for k in range(16):  # zęby-chwytaki i świecące pyszczki na obwodzie
        a = spin + k / 16 * math.tau
        rad = Vector((math.sin(a), 0, math.cos(a)))
        base = Vector((0, 0, H)) + rad * (R + r * 0.8)
        sk.cone(d, base, base + rad * 0.07, 0.028, "AlShell", color=C(*pale), seg=8)
        a2 = a + math.pi / 16
        rad2 = Vector((math.sin(a2), 0, math.cos(a2)))
        sk.lsphere(d, Vector((0, 0, H)) + rad2 * (R + r * 0.92), 0.026, "AlGlowPink", seg=10)
    hubs = []
    for s in (-1, 1):  # piasty po bokach ciała i szprychy-ścięgna
        hub = Vector((0, s * 0.16, H))
        hubs.append(hub)
        lathe(b, [(0.0, 0.025), (0.08, 0.022), (0.095, 0.0), (0.08, -0.022), (0.0, -0.025)], "AlShell",
              Matrix.Translation(hub) @ Matrix.Rotation(math.pi / 2, 4, "X"), 20, C(*lilac))
        for k in range(5):
            a = spin + k / 5 * math.tau + (math.pi / 5 if s > 0 else 0)
            rad = Vector((math.sin(a), 0, math.cos(a)))
            inner = Vector((0, s * 0.03, H)) + rad * (R - r * 0.6)
            tube(d, [hub + rad * 0.07, hub.lerp(inner, 0.5) - Z * 0.015, inner], [0.013, 0.011, 0.013], "AlMembrane",
                 seg=6, color=C(1.0, 0.6, 0.75))
    bob = 0.012 * math.sin(t * math.tau * 2)
    sk.lsphere(b, Vector((0, 0, H - 0.02 + bob)), 1.0, "AlBody", scale=(0.22, 0.14, 0.2), seg=22,
               color=mottle(mint, mint2, 7, 0.3))
    for s in (-1, 1):  # oczy na słupkach (przyjazne)
        base = Vector((0.02, s * 0.17, H + 0.04 + bob))
        tip = Vector((0.08, s * 0.33, H + 0.36 + 0.025 * math.sin(t * math.tau * 2 + s) + bob))
        tube(b, [base, base.lerp(tip, 0.5) + Vector((0, s * 0.03, 0)), tip], [0.03, 0.022, 0.018], "AlBody", seg=10, color=C(*mint))
        friendly_eye(d, tip + Vector((0.02, 0, 0.03)), X, 0.07)
    return done("Muncher", b, d)


def thornback(t=0.0, walk=True):
    """Promienisty drapieżnik jak rozgwiazda na palcach: płaska kopuła i pięć grubych, spłaszczonych ramion-łuków
    (bez stawów jak u pająka), na każdym grzebień kolców (bursztynowe końce = ostrzeżenie), jasny pas wzdłuż ramienia,
    świecące stopki na końcach, troje oczu na słupkach, szczęki od spodu. Chód falą; szarża: koziołkuje jak koło."""
    b, d = Builder([]), Builder([])
    C0 = Vector((0, 0, 0.62 + (0.02 * math.sin(t * math.tau * 5) if walk else 0.0)))
    violet, light, stripe = (0.17, 0.11, 0.3), (0.3, 0.2, 0.46), (0.62, 0.36, 0.72)
    spine_col = lambda u, v, p: (0.86 + 0.09 * u, 0.78 - 0.33 * u, 0.6 - 0.48 * u, 0.0)
    lathe(b, [(0.0, 0.3), (0.3, 0.28), (0.5, 0.14), (0.56, 0.0), (0.46, -0.1), (0.0, -0.14)], "AlBody",
          Matrix.Translation(C0), 30, mottle(violet, light, 4.5, 0.25))
    D = 1.0
    for i in range(5):
        a = math.pi / 5 + i * 2 * math.pi / 5
        dv = Vector((math.cos(a), math.sin(a), 0))
        ph = (t + i / 5.0) % 1.0 if walk else 0.3
        stance = 0.72
        s = D * stance
        if ph < stance:
            off, lift = s * 0.5 - s * (ph / stance), 0.0
        else:
            u = (ph - stance) / (1 - stance)
            off, lift = -s * 0.5 + s * smooth01(u), math.sin(math.pi * u) * 0.2
        step = Vector((off, 0, lift))
        tip = dv * 1.45 + step
        pts = [C0 + dv * 0.42 - Z * 0.02, C0 + dv * 0.82 + Z * 0.08 + step * 0.3, dv * 1.2 + Z * 0.45 + step * 0.7,
               dv * 1.42 + Z * 0.13 + step * 0.95, tip]

        def arm_col(u, v, p):
            top = math.sin(v * math.tau) > 0.55  # jasny pas po wierzchu ramienia
            return (*(stripe if top else (violet if int(u * 6) % 2 else light)), 0.0)

        sk.ellip_tube(b, pts, [0.22, 0.19, 0.14, 0.08, 0.035], [0.13, 0.12, 0.09, 0.06, 0.03], "AlBody", color=arm_col, seg=18)
        for k in range(4):
            u = 0.12 + k * 0.17
            p = along(pts, u)
            up = (Z + dv * 0.25).normalized()
            base = p + Z * (0.12 - 0.06 * u)
            sk.cone(d, base, base + up * (0.34 * (1 - 0.5 * u)), 0.055 * (1 - 0.35 * u), "AlShell", color=spine_col, seg=8)
        sk.lsphere(d, tip + Z * 0.02, 0.045, "AlGlowTeal", seg=10)
    for k in range(7):
        a = k / 7 * math.tau + 0.4
        base = C0 + Vector((math.cos(a) * 0.3, math.sin(a) * 0.3, 0.24))
        sk.cone(d, base, base + Vector((math.cos(a) * 0.1, math.sin(a) * 0.1, 0.24)), 0.045, "AlShell", color=spine_col, seg=8)
    for yy, zz in ((-0.14, 0.2), (0.0, 0.27), (0.14, 0.2)):
        base = C0 + Vector((0.38, yy, zz))
        tip = base + Vector((0.12, yy * 0.4, 0.14))
        tube(d, [base, tip], [0.04, 0.03], "AlBody", seg=8, color=C(*violet))
        glow_eye(d, tip, X, 0.06, "AlGlowTeal")
    for i in range(5):
        a = i / 5 * math.tau
        dv = Vector((math.cos(a), math.sin(a), 0))
        p0 = C0 + dv * 0.17 - Z * 0.11
        tube(d, [p0, p0 - Z * 0.1 - dv * 0.06, p0 - Z * 0.14 - dv * 0.14], [0.03, 0.02, 0.006], "AlShell", seg=6,
             color=C(0.85, 0.78, 0.6))
    sk.lsphere(d, C0 - Z * 0.13, 0.07, "AlGlowAmber", seg=12)
    return done("Thornback", b, d)


def _hop(t):
    """Skok: (przysiad c: + ugięta noga, - wyprostowana; wysokość stopy h)."""
    if t < 0.2:
        return smooth01(t / 0.2), 0.0
    if t < 0.3:
        u = (t - 0.2) / 0.1
        return 1 - 1.3 * u, 0.08 * u
    if t < 0.8:
        u = (t - 0.3) / 0.5
        return -0.3 + 0.6 * u, 0.6 * math.sin(math.pi * u) + 0.08 * (1 - u)
    return 0.7 * math.sin(math.pi * (t - 0.8) / 0.2), 0.0


def puffer(t=0.0, inflate=0.0, hop=True, crouch=0.0):
    """Skoczek: pęcherz z gazem (przeświecająca skóra, świecące gruczoły) na jednej sprężystej nodze, trzy oczy na
    słupkach. Skacze ku graczowi, z bliska nadyma się (kolce stają) i pęka chmurą."""
    b, d = Builder([]), Builder([])
    c, h = _hop(t) if hop else (crouch, 0.0)
    L = 0.5 * (1 - 0.5 * c)
    r = 0.32 + 0.23 * inflate
    sq = 1 - 0.18 * c
    center = Vector((0, 0, h + 0.1 + L + r * sq))
    olive, dark = (0.3, 0.36, 0.16), (0.16, 0.2, 0.08)
    sk.lsphere(b, Vector((0, 0, h + 0.035)), 0.15, "AlBody", scale=(1.15, 1, 0.32), color=C(*dark))
    for ta in (-0.7, 0.7, math.pi):
        tdir = Vector((math.cos(ta), math.sin(ta), 0))
        p0 = Vector((0, 0, h + 0.03)) + tdir * 0.1
        tube(d, [p0, p0 + tdir * 0.13 - Z * 0.025], [0.025, 0.006], "AlShell", seg=6, color=C(0.82, 0.78, 0.6))
    hip = center - Z * (r * sq * 0.85)
    ankle = Vector((0, 0, h + 0.08))
    knee = ankle.lerp(hip, 0.5) + Vector((-0.1 - 0.12 * max(c, 0.0), 0, 0))
    tube(b, [ankle, knee, hip], [0.06, 0.075, 0.09], "AlBody", seg=12, color=bands(olive, dark, 9))
    sk.lsphere(d, center, 1.0, "AlMembrane", scale=(r * (1 + 0.08 * c), r * (1 + 0.08 * c), r * sq), seg=30,
               color=C(0.45, 0.62, 0.4))
    sk.lsphere(d, center, r * 0.45, "AlBody", scale=(1, 1, sq), color=C(0.12, 0.15, 0.08))
    for ox, oy, oz, gr in ((0.08, 0.06, 0.05, 0.1), (-0.07, -0.08, 0.0, 0.09), (0.02, -0.02, -0.12, 0.08), (-0.05, 0.1, 0.12, 0.07)):
        sk.lsphere(d, center + Vector((ox, oy, oz * sq)) * (r / 0.32), gr * (1 + 0.6 * inflate), "AlGlowLime", seg=12)
    for k in range(12):
        a = k / 12 * math.tau
        dv = Vector((math.cos(a), math.sin(a), 0))
        base = center + dv * r * (1 + 0.08 * c) * 0.97
        sk.cone(d, base, base + dv * (0.07 + 0.16 * inflate) + Z * 0.03, 0.03, "AlShell", color=C(0.75, 0.7, 0.35), seg=6)
    for ang in (0.0, 2.2, -2.2):
        dv = Vector((math.cos(ang), math.sin(ang), 0))
        base = center + Z * (r * sq * 0.92) + dv * r * 0.25
        tip = base + dv * 0.08 + Z * (0.16 + 0.03 * math.sin(t * math.tau * 2 + ang))
        tube(d, [base, base.lerp(tip, 0.5) + dv * 0.02, tip], [0.025, 0.02, 0.016], "AlBody", seg=8, color=C(*olive))
        glow_eye(d, tip, X, 0.045, "AlGlowYellow")
    return done("Puffer", b, d)


def razorwing(t=0.1, hover=1.5):
    """Wirnik: cztery płetwy-ostrza (pomarańczowe pasy = ostrzeżenie) na pierścieniu kręcą się wokół ciała z jednym
    wielkim okiem; wirnik przechylony jak przy locie naprzód; pod spodem ogonek ze świecącym końcem.
    Atak: przechyla się mocniej i tnie krawędzią."""
    b, d = Builder([]), Builder([])
    spin = t * math.tau * 2
    teal, orange, pale = (0.05, 0.2, 0.22), (0.95, 0.42, 0.08), (0.72, 0.9, 0.95)
    lathe(b, [(0.0, 0.13), (0.15, 0.1), (0.23, 0.0), (0.16, -0.1), (0.0, -0.14)], "AlBody", Matrix(), 26,
          mottle(teal, (0.1, 0.32, 0.34), 9, 0.3))
    glow_eye(d, Vector((0.17, 0, 0.015)), X, 0.1, "AlGlowTeal")
    torus(d, Vector((0, 0, 0)), X, Y, Z, 0.3, 0.022, "AlShell", nu=48, nv=8, color=C(0.08, 0.25, 0.27))
    for k in range(4):
        phi = spin + k * math.pi / 2

        def pos(u, v, phi=phi):
            ang = phi - 0.6 * u
            rr = 0.3 + 0.56 * u
            w = 0.24 * math.sin(math.pi * (0.12 + 0.88 * u)) ** 0.6 + 0.03
            radial = Vector((math.cos(ang), math.sin(ang), 0))
            tang = Vector((-math.sin(ang), math.cos(ang), 0))
            return radial * rr + tang * ((v - 0.5) * w) + Z * ((v - 0.5) * w * 0.4 + 0.04 * math.sin(math.pi * u))

        d.grid(pos, 14, 5, "AlFin", color=lambda u, v, p: (*(orange if (0.5 < u < 0.6 or 0.8 < u < 0.9) else pale), 0.0))
        tube(d, [pos(u, 1.0) for u in (0.0, 0.25, 0.5, 0.75, 1.0)], [0.018, 0.015, 0.012, 0.009, 0.004], "AlShell", seg=6, color=C(*teal))
    pts = [Vector((0.05 * math.sin(t * math.tau + i * 0.7) * i / 8, 0.04 * math.cos(t * math.tau + i) * i / 8, -0.12 - i * 0.07))
           for i in range(9)]
    tube(d, pts, [0.04, 0.035, 0.03, 0.026, 0.022, 0.018, 0.014, 0.01, 0.007], "AlBody", seg=8, color=bands(orange, teal, 10))
    sk.lsphere(d, pts[-1] - Z * 0.02, 0.04, "AlGlowLime", seg=10)
    return done("Razorwing", b, d, (0, 0, hover + 0.06 * math.sin(t * math.tau * 2)), (0, math.radians(22), 0))


def stiltlure(t=0.0, strike=True):
    """Trójnóg z wabikiem: trzy szczudła jak trzciny (kolana wyżej niż ciało), korpus jak kora z porostami, wianuszek
    drobnych oczu; z przodu zwisa długa wić ze świecącą paszczą-wabikiem. Stoi jak martwe trzciny, dziobie wicią."""
    b, d = Builder([]), Builder([])
    sway = Vector((0.03 * math.sin(t * math.tau), 0.02 * math.cos(t * math.tau), 0))
    H = Vector((0, 0, 2.55)) + sway
    reed, dark = (0.62, 0.57, 0.42), (0.24, 0.21, 0.17)
    for k in range(3):
        a = math.radians(60 + k * 120)
        dv = Vector((math.cos(a), math.sin(a), 0))
        hip = H + dv * 0.14 - Z * 0.05
        knee = H + dv * 0.62 + Z * 0.55
        foot = dv * 1.1
        tube(b, [hip, hip.lerp(knee, 0.5) + Z * 0.08, knee], [0.05, 0.045, 0.04], "AlBody", seg=10, color=bands(reed, dark, 5))
        tube(b, [knee, knee.lerp(foot, 0.35) + dv * 0.06, knee.lerp(foot, 0.7) + dv * 0.03, foot], [0.04, 0.034, 0.027, 0.02],
             "AlBody", seg=10, color=bands(reed, (0.5, 0.46, 0.34), 9))
        sk.lsphere(d, knee, 0.065, "AlShell", color=C(*dark))
        for ta in (-0.6, 0.0, 0.6):
            tdir = Vector((math.cos(a + ta), math.sin(a + ta), 0))
            tube(d, [foot, foot + tdir * 0.13 - Z * 0.01], [0.018, 0.006], "AlShell", seg=6, color=C(*dark))
    sk.lsphere(b, H, 1.0, "AlBody", scale=(0.34, 0.25, 0.27), seg=22, color=mottle((0.36, 0.34, 0.3), (0.45, 0.55, 0.38), 6, 0.35))
    for k in range(6):
        th = math.radians(-55 + k * 22)
        e = H + Vector((0.3 * math.cos(th), 0.23 * math.sin(th), -0.08))
        sk.lsphere(d, e, 0.028, "Eye", seg=10)
        sk.lsphere(d, e + Vector((0.02 * math.cos(th), 0.02 * math.sin(th), 0.012)), 0.008, "EyeGlow", seg=6)
    S = H + Vector((0.28, 0, -0.1))
    P1, P2, P3 = S + Vector((0.55, 0, 0.4)), S + Vector((1.15, 0, 0.15)), Vector((1.25, 0, 1.2))
    open_ = 0.25
    pend = Vector((0.07 * math.sin(t * math.tau * 2), 0.05 * math.cos(t * math.tau * 2), 0))
    if strike and t >= 0.5:
        pend = Vector()
        wind = (S + Vector((0.7, 0, 0.5)), S + Vector((0.6, 0, -0.4)))
        hit = (S + Vector((1.6, 0, 0.2)), Vector((2.1, 0, 0.35)))
        if t < 0.62:
            u = smooth01((t - 0.5) / 0.12)
            P2, P3, open_ = P2.lerp(wind[0], u), P3.lerp(wind[1], u), 0.25 * (1 - u)
        elif t < 0.7:
            u = smooth01((t - 0.62) / 0.08)
            P2, P3, open_ = wind[0].lerp(hit[0], u), wind[1].lerp(hit[1], u), u
        else:
            u = smooth01((t - 0.7) / 0.3)
            P2, P3, open_ = hit[0].lerp(P2, u), hit[1].lerp(P3, u), 1.0 - 0.75 * u
    pts = [cubic(S, P1, P2, P3 + pend, i / 13) for i in range(14)]
    tube(b, pts, [0.05 - 0.03 * i / 13 for i in range(14)], "AlBody", seg=10, color=C(0.42, 0.39, 0.33))
    hd = pts[-1]
    dn = (pts[-1] - pts[-2]).normalized()
    e1 = dn.orthogonal().normalized()
    e2 = dn.cross(e1).normalized()
    sk.lsphere(d, hd + dn * 0.08, 0.1, "AlGlowAmber", seg=16)
    for k in range(4):
        ang = k * math.pi / 2 + 0.4
        side = e1 * math.cos(ang) + e2 * math.sin(ang)
        p0 = hd + dn * 0.02
        p1 = p0 + side * (0.08 + 0.12 * open_) + dn * (0.12 - 0.04 * open_)
        p2 = p1 + side * (0.02 + 0.06 * open_) + dn * 0.1
        tube(d, [p0, p1, p2, p2 - side * 0.06 + dn * 0.03], [0.025, 0.022, 0.015, 0.004], "AlShell", seg=6, color=C(0.14, 0.09, 0.09))
    return done("Stiltlure", b, d)


def _fan_open(t):
    if t < 0.45:
        return 0.0
    if t < 0.6:
        return smooth01((t - 0.45) / 0.15)
    if t < 0.88:
        return 1.0
    return 1.0 - smooth01((t - 0.88) / 0.12)


def basilisk(t=0.7, anim=True):
    """Ślizgacz z koroną oczu: gładkie, lśniące ciało sunie po tafli na sześciu wiciach zakończonych świecącymi
    dyskami-płozami (środkowa para wiosłuje, bez stawów jak u owada), rzędy świecących porów po bokach. Na głowie
    korona dziewięciu oczu na słupkach jak ukwiał: rozkłada się, gdy gracz na niego patrzy (spojrzenie spowalnia)."""
    b, d = Builder([]), Builder([])
    bob = 0.03 * math.sin(t * math.tau) if anim else 0.0
    teal, teal2, cream, pad = (0.05, 0.18, 0.2), (0.09, 0.28, 0.3), (0.62, 0.6, 0.45), (0.42, 0.22, 0.58)

    def body_col(u, v, p):
        belly = math.sin(v * math.tau) < -0.25
        col = cream if belly else (teal2 if pnoise(p * 5) > 0.3 else teal)
        return (*col, 0.0)

    pts = [Vector((x, 0, z + bob)) for x, z in ((-0.95, 0.5), (-0.5, 0.56), (0.05, 0.6), (0.5, 0.6), (0.85, 0.56), (1.0, 0.52))]
    sk.ellip_tube(b, pts, [0.06, 0.27, 0.34, 0.3, 0.17, 0.05], [0.05, 0.2, 0.26, 0.23, 0.14, 0.05], "AlBody", color=body_col, seg=26)
    for k in range(6):
        for s in (-1, 1):
            for row in (0, 1):
                sk.lsphere(d, Vector((-0.5 + k * 0.22, s * (0.29 - 0.05 * row), 0.6 + bob + 0.08 * row)), 0.02, "AlGlowTeal", seg=8)
    for j, (rx, fdx, fy) in enumerate(((0.45, 0.75, 1.05), (0.05, -0.05, 1.4), (-0.35, -0.75, 1.1))):
        for s in (-1, 1):
            root = Vector((rx, s * 0.24, 0.55 + bob))
            foot = Vector((rx + fdx, s * fy, 0.0))
            if j == 1 and anim:
                if t < 0.4:
                    foot += Vector((0.35 - 0.75 * smooth01(t / 0.4), 0, 0))
                else:
                    u = (t - 0.4) / 0.6
                    foot += Vector((-0.4 + 0.75 * smooth01(u), 0, 0.22 * math.sin(math.pi * u)))
            mid = root.lerp(foot, 0.35) + Z * 0.32
            top = root.lerp(foot, 0.7) + Z * 0.2
            tube(b, [root, mid, top, foot + Z * 0.04], [0.045, 0.034, 0.024, 0.016], "AlBody", seg=8,
                 color=lambda u, v, p: (*(teal if u < 0.75 else (0.25, 0.75, 0.72)), 0.0))
            sk.lsphere(d, foot + Z * 0.012, 1.0, "AlShell", scale=(0.15, 0.15, 0.02), seg=18, color=C(*pad))
            torus(d, foot + Z * 0.02, X, Y, Z, 0.14, 0.012, "AlGlowTeal", nu=20, nv=6)
    o = _fan_open(t) if anim else 1.0
    hd = Vector((0.72, 0, 0.78 + bob))
    axis = Vector((0.35, 0, 0.94)).normalized()
    e1, e2 = Y, axis.cross(Y).normalized()
    fold = Vector((-0.92, 0, 0.38)).normalized()
    for k in range(9):
        ph = k / 9 * math.tau
        open_dir = (axis * math.cos(math.radians(48)) + (e1 * math.cos(ph) + e2 * math.sin(ph)) * math.sin(math.radians(48))).normalized()
        closed_dir = (fold + (e1 * math.cos(ph) + e2 * math.sin(ph)) * 0.12).normalized()
        dirv = closed_dir.lerp(open_dir, o).normalized()
        L = 0.62 + 0.18 * math.cos(ph)
        tip = hd + dirv * L
        tube(d, [hd, hd + dirv * L * 0.5 + Z * 0.04, tip], [0.026, 0.018, 0.013], "AlBody", seg=6, color=C(*teal))
        glow_eye(d, tip, X, 0.065, "AlGlowYellow")
    tail = [Vector((-0.95 - i * 0.14, (0.06 * math.sin(t * math.tau + i * 0.8) if anim else 0.0), 0.5 + 0.015 * i + bob)) for i in range(6)]
    tube(b, tail, [0.05, 0.04, 0.03, 0.022, 0.014, 0.006], "AlBody", seg=8, color=C(*teal))
    tube(d, [Vector((0.96, -0.07, 0.5 + bob)), Vector((1.03, 0, 0.49 + bob)), Vector((0.96, 0.07, 0.5 + bob))], [0.012] * 3, "Eye", seg=6)
    return done("Basilisk", b, d)


# ------------------------------------------------------------------ scena, światło, kamera

TRACKED = []
CAM = None
LABEL_MAT = None
SILH_MAT = None


def track(objs):
    TRACKED.extend(o for o in objs if o)
    return objs


def wipe():
    for o in TRACKED:
        data = o.data
        bpy.data.objects.remove(o, do_unlink=True)
        if data is not None and data.users == 0:
            if isinstance(data, bpy.types.Mesh):
                bpy.data.meshes.remove(data)
            elif isinstance(data, bpy.types.Curve):
                bpy.data.curves.remove(data)
    TRACKED.clear()


def put(objs, loc, yaw=0.0):
    m = Matrix.Rotation(yaw, 3, "Z")
    for o in objs:
        o.location = Vector(loc) + m @ o.location
        o.rotation_euler.z += yaw
    return track(objs)


def setup():
    global LABEL_MAT, SILH_MAT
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
    w = bpy.data.worlds.new("AlienW")
    scene.world = w
    w.use_nodes = True
    sun = bpy.data.lights.new("Key", "SUN")
    sun.angle = math.radians(6)
    so = bpy.data.objects.new("Key", sun)
    scene.collection.objects.link(so)
    so.rotation_euler = (math.radians(50), 0, math.radians(-30))
    fill = bpy.data.lights.new("Rim", "SUN")
    fo = bpy.data.objects.new("Rim", fill)
    scene.collection.objects.link(fo)
    fo.rotation_euler = (math.radians(65), 0, math.radians(150))
    try:
        tree = bpy.data.node_groups.new("Comp", "CompositorNodeTree")
        scene.compositing_node_group = tree
        tree.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
        rl = tree.nodes.new("CompositorNodeRLayers")
        gl = tree.nodes.new("CompositorNodeGlare")
        out = tree.nodes.new("NodeGroupOutput")
        for sname, val in (("Type", "Bloom"), ("Threshold", 1.0), ("Strength", 0.4), ("Size", 0.5)):
            s = gl.inputs.get(sname)
            if s is not None:
                try:
                    s.default_value = val
                except Exception:
                    pass
        tree.links.new(rl.outputs["Image"], gl.inputs["Image"])
        tree.links.new(gl.outputs["Image"], out.inputs[0])
    except Exception as e:
        print("glare", e)
    LABEL_MAT = bpy.data.materials.new("Label")
    LABEL_MAT.use_nodes = True
    SILH_MAT = bpy.data.materials.new("Silhouette")
    SILH_MAT.use_nodes = True
    nt = SILH_MAT.node_tree
    for n in list(nt.nodes):
        if n.type != "OUTPUT_MATERIAL":
            nt.nodes.remove(n)
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (0, 0, 0, 1)
    nt.links.new(em.outputs[0], next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL").inputs["Surface"])
    try:
        bpy.context.preferences.filepaths.file_preview_type = "NONE"
    except Exception:
        pass


def mood(kind):
    """Światło arkusza: day (neutralne studio), night (ciemno, świecą tylko stwory), silhouette (białe tło)."""
    bg = next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND")
    key, rim = bpy.data.lights["Key"], bpy.data.lights["Rim"]
    lb = next(n for n in LABEL_MAT.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    scene.view_settings.view_transform = "AgX"
    try:
        scene.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass
    bpy.context.view_layer.material_override = None
    if kind == "day":
        bg.inputs["Color"].default_value = (0.55, 0.6, 0.66, 1)
        bg.inputs["Strength"].default_value = 0.8
        key.energy, key.color = 3.2, (1.0, 0.92, 0.8)
        rim.energy, rim.color = 1.2, (0.7, 0.8, 1.0)
        lb.inputs["Base Color"].default_value = (0.02, 0.02, 0.03, 1)
        lb.inputs["Emission Strength"].default_value = 0.0
    elif kind == "night":
        bg.inputs["Color"].default_value = (0.006, 0.008, 0.02, 1)
        bg.inputs["Strength"].default_value = 1.0
        key.energy, key.color = 0.12, (0.6, 0.65, 1.0)
        rim.energy, rim.color = 0.25, (0.55, 0.45, 1.0)
        lb.inputs["Emission Color"].default_value = (0.8, 0.82, 0.9, 1)
        lb.inputs["Emission Strength"].default_value = 1.0
    else:
        bg.inputs["Color"].default_value = (1, 1, 1, 1)
        bg.inputs["Strength"].default_value = 1.0
        scene.view_settings.view_transform = "Standard"
        try:
            scene.view_settings.look = "None"
        except Exception:
            pass
        bpy.context.view_layer.material_override = SILH_MAT


def ground(color_a=(0.46, 0.49, 0.53), color_b=(0.41, 0.44, 0.48), rough=0.7, squares=2.0):
    bpy.ops.mesh.primitive_plane_add(size=120, location=(0, 0, 0))
    g = bpy.context.active_object
    g.name = "Ground"
    m = bpy.data.materials.new("GroundMat")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = rough
    tc = nt.nodes.new("ShaderNodeTexCoord")
    ck = nt.nodes.new("ShaderNodeTexChecker")
    ck.inputs["Scale"].default_value = squares
    ck.inputs["Color1"].default_value = (*color_a, 1)
    ck.inputs["Color2"].default_value = (*color_b, 1)
    nt.links.new(tc.outputs["Object"], ck.inputs["Vector"])
    nt.links.new(ck.outputs["Color"], bsdf.inputs["Base Color"])
    g.data.materials.append(m)
    return g


def label(text, loc, size=0.2):
    cu = bpy.data.curves.new("Label", "FONT")
    cu.body = text
    cu.size = size
    cu.align_x = "CENTER"
    o = bpy.data.objects.new("Label", cu)
    scene.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = (math.radians(90), 0, 0)
    cu.materials.append(LABEL_MAT)
    return track([o])[0]


def shot(fname, pos, target, lens=50, ortho=None, res=(1800, 1000)):
    global CAM
    if CAM is None:
        CAM = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
        CAM.data.clip_end = 500
        scene.collection.objects.link(CAM)
        scene.camera = CAM
    CAM.location = pos
    CAM.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    if ortho:
        CAM.data.type = "ORTHO"
        CAM.data.ortho_scale = ortho
    else:
        CAM.data.type = "PERSP"
        CAM.data.lens = lens
    k = 0.5 if FAST else 1.0
    scene.render.resolution_x, scene.render.resolution_y = int(res[0] * k), int(res[1] * k)
    scene.render.filepath = fname if os.path.isabs(fname) else os.path.join(SKETCH_DIR, fname)
    bpy.ops.render.render(write_still=True)
    print("rendered", fname)


def import_old(path, loc, yaw, hide=()):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, path))
    new = [o for o in bpy.data.objects if o not in before]
    root = bpy.data.objects.new("Old", None)
    scene.collection.objects.link(root)
    for o in new:
        if o.name.split(".")[0] in hide:
            o.hide_render = True
        if o.parent is None:
            o.parent = root
    root.location = loc
    root.rotation_euler.z = yaw
    track(new + [root])
    return root


def farmer(loc, yaw=0.0):
    before = set(bpy.data.objects)
    rig = sk.farmer(loc, yaw)
    track([o for o in bpy.data.objects if o not in before])
    return rig


# ------------------------------------------------------------------ arkusze

LINE = [
    ("Muncher\ntocznik", lambda: muncher(0.1), 1.5),
    ("Puffer Frog\nskoczek", lambda: puffer(hop=False), 2.9),
    ("Puffer Frog\nnadęty", lambda: puffer(inflate=1.0, hop=False, crouch=0.35), 4.15),
    ("Razorwing\nwirnik", lambda: razorwing(0.1), 5.7),
    ("Thornback\npromienisty", lambda: thornback(0.0), 8.3),
    ("Bog Basilisk\nsześcionóg ślizgacz", lambda: basilisk(0.7, anim=False), 12.0),
    ("Stilt Shoebill\ntrójnóg z wabikiem", lambda: stiltlure(0.0, strike=False), 15.6),
]


def sheet_lineup(kinds):
    g = ground()
    farmer((0, 0, 0))
    label("Farmer\n1,9 m", (0, -2.6, 0.32), 0.17)
    for text, make, x in LINE:
        put(make(), (x, 0, 0), -0.7)
        label(text, (x, -2.6, 0.32), 0.17)
    for kind in kinds:
        mood(kind)
        shot("alien_1_lineup_%s.png" % kind, (7.9, -17.5, 3.6), (7.9, 0, 1.3), 32, res=(2400, 1000))
    wipe()
    bpy.data.objects.remove(g, do_unlink=True)


OLD = [
    ("Muncher", "art/models/creatures/muncher.glb", 1.8, 0.0, lambda: muncher(0.1)),
    ("Puffer Frog", "art/models/marsh/puffer_frog.glb", 3.5, 0.0, lambda: puffer(hop=False)),
    ("Razorwing", "art/models/marsh/razorwing.glb", 5.4, 1.4, lambda: razorwing(0.1)),
    ("Thornback", "art/models/creatures/thornback.glb", 8.3, 0.0, lambda: thornback(0.0)),
    ("Bog Basilisk", "art/models/marsh/basilisk.glb", 12.6, 0.0, lambda: basilisk(0.7, anim=False)),
    ("Stilt Shoebill", "art/models/marsh/shoebill.glb", 16.6, 0.0, lambda: stiltlure(0.0, strike=False)),
]
UP = 4.8  # rząd „dziś” nad rzędem „propozycja”


def sheet_silhouettes():
    """Z boku (rzut prostokątny): na górze dzisiejsze modele, na dole propozycje, w tych samych kolumnach."""
    farmer((0, 0, UP), math.pi / 2)  # profilem, przodem do +X jak stwory
    farmer((0, 0, 0), math.pi / 2)
    for name, path, x, z, make in OLD:
        import_old(path, (x, 0, UP + z), math.pi / 2, hide=("WingL", "WingR") if "shoebill" in path else ())
        put(make(), (x, 0, 0), 0.0)
        label(name, (x, -2.0, -0.55), 0.24)
    label("dziś", (-1.6, -2.0, UP + 1.0), 0.32)
    label("propozycja", (-1.6, -2.0, 1.0), 0.32)
    mood("silhouette")
    shot("alien_2_silhouettes.png", (8.2, -40, 3.6), (8.2, 0, 3.6), ortho=21.5, res=(2400, 1150))
    mood("day")
    wipe()


GIFS = {
    # nazwa: (budowniczy t -> obiekty, droga na pętlę w m (t -> x), kamera, cel, ogniskowa, podłoże)
    "muncher": (lambda t: muncher(t), lambda t: math.tau * 0.495 * t, (2.4, -2.7, 1.25), (0.0, 0, 0.5), 50, "dry"),
    "thornback": (lambda t: thornback(t), lambda t: 1.0 * t, (4.4, -4.8, 2.7), (0.0, 0, 0.6), 42, "dry"),
    "puffer": (lambda t: puffer(t), lambda t: 1.4 * smooth01((t - 0.25) / 0.55), (2.8, -3.1, 1.6), (0.0, 0, 0.75), 46, "dry"),
    "razorwing": (lambda t: razorwing(t), lambda t: 0.8 * t, (2.3, -2.7, 2.0), (0.0, 0, 1.35), 50, "water"),
    "stiltlure": (lambda t: stiltlure(t), lambda t: 0.0, (4.8, -5.6, 2.5), (0.7, 0, 1.45), 38, "water"),
    "basilisk": (lambda t: basilisk(t), lambda t: 2.0 * (0.55 * smooth01(t / 0.4) if t < 0.4 else 0.55 + 0.45 * (t - 0.4) / 0.6),
                 (4.1, -4.7, 2.5), (0.1, 0, 0.6), 40, "water"),
}


def sheet_gifs():
    mood("day")
    try:
        scene.eevee.taa_render_samples = 8 if FAST else 24
    except Exception:
        pass
    n = 12 if FAST else 24
    os.makedirs(FRAMES_DIR, exist_ok=True)
    ffmpeg = shutil.which("ffmpeg")
    for name, (make, dist, cam, target, lens, floor) in GIFS.items():
        if ONLY and name not in ONLY:
            continue
        # Podłoże przesuwa się pod stworem (stwór stoi w miejscu). Okres wzoru (2 pola) dobrany tak, żeby droga na pętlę
        # była jego wielokrotnością: GIF zapętla się bez skoku.
        period = 1.0 if floor == "dry" else 2.0
        total = dist(1.0)
        if total > 0.0:
            period = total / max(1, round(total / period))
        colors = ((0.46, 0.49, 0.53), (0.41, 0.44, 0.48), 0.7) if floor == "dry" else ((0.2, 0.32, 0.36), (0.17, 0.28, 0.32), 0.12)
        g = ground(*colors, squares=2.0 / period)
        for k in range(n):
            t = k / n
            put(make(t), (0, 0, 0))
            g.location.x = -(dist(t) % period)
            shot(os.path.join(FRAMES_DIR, "%s_%03d.png" % (name, k)), cam, target, lens, res=(720, 480))
            wipe()
        bpy.data.objects.remove(g, do_unlink=True)
        out = os.path.join(SKETCH_DIR, "alien_3_%s.gif" % name)
        if ffmpeg:
            subprocess.run([ffmpeg, "-y", "-loglevel", "error", "-framerate", str(n // 2), "-i", os.path.join(FRAMES_DIR, name + "_%03d.png"),
                            "-vf", "split[s0][s1];[s0]palettegen=max_colors=160[p];[s1][p]paletteuse=dither=bayer:bayer_scale=4", out],
                           check=False)
            print("gif", out)
        else:
            print("brak ffmpeg: klatki w", FRAMES_DIR)


def main():
    setup()
    kinds = [k for k in ("lineup", "night") if k in SHEETS]
    if kinds:
        sheet_lineup(["day" if k == "lineup" else "night" for k in kinds])
    if "silhouettes" in SHEETS:
        sheet_silhouettes()
    if "gifs" in SHEETS:
        sheet_gifs()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "source", "alien_sketch.blend"))


if __name__ == "__main__":
    main()
