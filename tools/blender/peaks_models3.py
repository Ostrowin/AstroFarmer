"""Modele etapu 3 Mroźnych Szczytów do gry (wg zaakceptowanych szkiców peaks_stage3_*, plan docs/Mrozne_Szczyty_etap3.md).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/peaks_models3.py [-- nazwy...]

Zapisuje art/models/peaks/:
  thawborer.glb      - Thawborer w częściach: Cup0..Cup6 (kielichy, początek u dołu, rosną w +Y gry; gra ustawia je jak lunetę),
                       Head (paszcza i palce wzdłuż +Y), Hole (wytopiony otwór), Under0, Under1 (wybrzuszenie pod lodem)
  rimeweaver.glb     - Rimeweaver: FloatBody, FloatDetail (w locie), WeaveBody, WeaveDetail (tka); środek = soczewka
  web.glb            - szronowa sieć (4,5 m wzdłuż X, 5 m w poprzek szczeliny, Z)
  mimic_frost.glb    - szron na skorupie Mimika: Frost (grudy, wstęgi), Core (fioletowy szew i wąsy)
  mimic_true.glb     - prawdziwa postać: Body, Detail (bańka latarni), Strips (wstęgi, początek nad latarnią),
                       Leg0..Leg3 (początek w biodrze)
  hjaltar.glb        - Hjaltar w członach: Seg00..Seg13, FinL01..FinL11, FinR01..FinR11 (kolce z błoną, początek u nasady),
                       Head, Mouth, MouthOpen, Tail; każdy człon wokół (0,0,0), przód +Z gry
  serac3.glb         - trzy seraki: Serac0..Serac2 (początek u podstawy)
  ice_tomb.glb       - lodowy grób
  ark_hull.glb       - Arka z zewnątrz: Hull (kolizja), Detail; (0,0,0) = dół wyrwy, dziób +Z, wyrwa po stronie -X
  ark_inside.glb     - wnętrze Arki: Shell (ściany i podłoga, kolizja), Detail, Pods, ReactorA, ReactorB
  ark_alloy, ark_log, wyrm_core, cryo_rifle, cryo_pylon, hjaltar_tusk .glb - przedmioty i budowla
"""
import math, os, sys, random
import bpy
from mathutils import Vector, Matrix
from mathutils.noise import noise as pnoise

sys.path.insert(0, os.path.dirname(__file__))
import peaks_models as pm  # noqa: E402
import peaks_stage3_sketch as s3  # noqa: E402  (budowniczowie szkiców etapu 3; main nie rusza)

al, sk, fp, ps = s3.al, s3.sk, s3.fp, s3.ps
Builder, tube, lathe, C, torus, bands = s3.Builder, s3.tube, s3.lathe, s3.C, s3.torus, s3.bands
plate, crumbs, spikes, basis, glow_eye = s3.plate, s3.crumbs, s3.spikes, s3.basis, s3.glow_eye
rock_deform, prof = s3.rock_deform, s3.prof
finish, prep, reorigin = pm.finish, pm.prep, pm.reorigin
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
pm.GLOW |= {"PkGlowCyan", "PkGlowDim", "PkGlowRose", "PkGlowGold"}
ps._translucent("PkLantern", 0.35, 0.05)

# Para i mgła ze szkiców: w grze robią ją cząsteczki, więc modele ich nie mają.
ball = sk.lsphere


def _no_steam(b, center, r, mat, *a, **k):
    if mat not in ("PkSteam", "PkHaze"):
        ball(b, center, r, mat, *a, **k)


sk.lsphere = _no_steam


def two(objs, a, b, scale=1.0):
    objs = prep(objs, scale)
    for o, n in zip(objs, (a, b)):
        o.name = n
    return objs


def rnd_dir(a):
    return Vector((math.cos(a), math.sin(a), 0))


# ------------------------------------------------------------------ Thawborer

def thawborer_model():
    out = []
    ink, pale = (0.18, 0.26, 0.42), (0.68, 0.82, 0.95)
    rng = random.Random(41)

    def cup_col(u, v, p):
        n = pnoise(p * 4.0)
        return (*(ink if n > 0.42 else (pale if n > -0.1 else (0.5, 0.64, 0.84))), 0.0)
    for k in range(7):
        b = Builder([])
        L, r = 0.82, 0.6 - 0.04 * k
        lathe(b, [(r * 0.7, 0.0), (r * 0.9, L * 0.3), (r, L * 0.78), (r * 1.06, L * 0.93), (r * 0.98, L)], "PkCup", Matrix(), seg=24, color=cup_col)
        tube(b, [Z * 0.0, Z * L * 0.5, Z * L * 1.05], [0.085] * 3, "PkGlowOrange", seg=8)
        torus(b, Z * L, X, Y, Z, r * 1.03, 0.026, "PkGlowOrange", nu=28, nv=5)
        for j in range(6):
            o = rnd_dir(j / 6 * math.tau + 0.4 * k)
            tube(b, [Z * L * f + o * r * (0.92 + 0.12 * f) for f in (0.2, 0.55, 0.9)], [0.025, 0.032, 0.02], "AlShell", seg=5, color=C(*ink))
        for j in range(14):
            o = rnd_dir(j / 14 * math.tau + k)
            q = Z * L * 0.55 + o * r * 0.98
            tube(b, [q, q + o * 0.2 - Z * 0.18, q + o * 0.32 - Z * 0.38], [0.014, 0.009, 0.0], "PkIce", seg=4, color=C(0.86, 0.95, 1.0))
        for j in range(6):
            ball(b, Z * L * rng.uniform(0.3, 0.8) + rnd_dir(rng.uniform(0, math.tau)) * r * 0.97, 0.05, "AlBody", seg=6, color=C(*ink))
        out.append(finish(b, "Cup%d" % k))
    h = Builder([])
    ball(h, Vector(), 0.42, "AlShell", scale=(1.0, 1.0, 0.7), seg=18, color=C(0.32, 0.24, 0.28))
    lathe(h, [(0.3, 0.0), (0.22, -0.12), (0.1, -0.25), (0.0, -0.3)], "AlBody", Matrix.Translation(Z * 0.31), seg=16, color=C(0.08, 0.04, 0.05))
    ball(h, Z * 0.12, 0.12, "PkGlowEmber", seg=10)
    for j in range(14):
        o = rnd_dir(j / 14 * math.tau)
        q = Z * 0.29 + o * 0.27
        sk.cone(h, q, q - o * 0.12 + Z * 0.03, 0.025, "PkIce", color=C(0.95, 0.95, 0.9), seg=5)
    for j in range(5):
        o = rnd_dir(j / 5 * math.tau + 0.3)
        base = Z * 0.15 + o * 0.36
        k1 = base + Z * 0.35 + o * 0.32
        k2 = k1 + Z * 0.38 + o * 0.12
        tip = k2 + Z * 0.25 - o * 0.12
        tube(h, [base, k1, k2, tip], [0.11, 0.09, 0.07, 0.03], "AlShell", seg=10, color=bands((0.34, 0.22, 0.24), (0.42, 0.3, 0.3), 6))
        tube(h, [base + Z * 0.05 - o * 0.1, k1 - o * 0.09, k2 - o * 0.08], [0.035, 0.03, 0.024], "PkGlowOrange", seg=5)
        ball(h, tip, 0.07, "PkGlowEmber", seg=8)
        for q in (k1, k2):
            ball(h, q, 0.1, "AlShell", seg=8, color=C(0.26, 0.18, 0.2))
    out.append(finish(h, "Head"))
    o_ = Builder([])
    torus(o_, Vector((0, 0, 0.05)), X, Y, Z, 1.0, 0.22, "PkIce", nu=40, nv=8, color=C(0.75, 0.9, 1.0))
    ball(o_, Vector((0, 0, 0.0)), 1.05, "AlBody", scale=(1, 1, 0.05), seg=24, color=C(0.05, 0.09, 0.16))
    ball(o_, Vector((0, 0, 0.03)), 0.55, "PkGlowOrange", scale=(1, 1, 0.12), seg=14)
    for k in range(18):
        ball(o_, rnd_dir(rng.uniform(0, math.tau)) * rng.uniform(1.15, 2.1) + Z * 0.05, rng.uniform(0.08, 0.26), "PkIce", seg=7,
             deform=rock_deform(k, 0.3), color=C(*s3.ICE_A))
    out.append(finish(o_, "Hole"))
    under = prep(s3.thawborer("under"))
    for k, u in enumerate(under):
        u.name = "Under%d" % k
    return out + under


# ------------------------------------------------------------------ Rimeweaver

def rimeweaver_model():
    out = []
    for pose, cz, names in (("float", 2.5, ("FloatBody", "FloatDetail")), ("weave", 1.25, ("WeaveBody", "WeaveDetail"))):
        got = {}
        keep = s3.done
        s3.done = lambda name, b, d: got.update(b=b, d=d)
        s3.rimeweaver(pose)
        s3.done = keep
        for key, n in zip(("b", "d"), names):
            o = finish(got[key], n)
            o.data.transform(Matrix.Translation((0, 0, -cz)))
            out.append(o)
    return out


def web_model():
    d = Builder([])
    rng = random.Random(5)
    s3.lattice(d, Vector((2.5, -2.25, 0)), Vector((2.5, 2.25, 0)), Vector((-2.5, -2.25, 0)), Vector((-2.5, 2.25, 0)), rng, sag=0.35, n=10)
    return [finish(d, "Web")]


# ------------------------------------------------------------------ Mimic

def mimic_frost_model():
    """Szron skorupy w układzie farmera gry: szkic farmera patrzy już w -Y (przód +Z gry), więc bez obrotu TURN."""
    class Rig:
        children_recursive = []

        def __init__(self):
            self.rotation_euler = Vector((0, 0, 0))
    keep, back = al.farmer, pm.TURN
    al.farmer = lambda loc, yaw=0.0: Rig()
    pm.TURN = Matrix()
    out = []
    for core in (False, True):
        before = set(bpy.data.objects)
        s3.shell_figure((0, 0, 0), 0.0, core=core)
        objs = prep([o for o in bpy.data.objects if o not in before])
        objs[0].name = "Core" if core else "Frost"
        out += objs[:1]
    al.farmer, pm.TURN = keep, back
    return out


def mimic_true_model():
    rng = random.Random(67)
    b, d, st = Builder([]), Builder([]), Builder([])
    core = Vector((0, 0, 2.35))
    bone, band = (0.84, 0.84, 0.88), (0.52, 0.6, 0.78)
    out = []
    for k in range(4):
        dv = rnd_dir((k + 0.5) / 4 * math.tau)
        hip = core - Z * 0.42 + dv * 0.22
        knee = hip + dv * 0.75 + Z * 0.55
        ankle = hip + dv * 1.35 - Z * 0.9
        foot = Vector((hip.x + dv.x * 1.55, hip.y + dv.y * 1.55, 0.05))
        g = Builder([])
        tube(g, [hip, hip.lerp(knee, 0.5) + Z * 0.06, knee], [0.08, 0.065, 0.055], "AlShell", seg=10, color=bands(bone, band, 7))
        tube(g, [knee, ankle], [0.055, 0.045], "AlShell", seg=8, color=bands(band, bone, 5))
        tube(g, [ankle, foot + Z * 0.1, foot + dv * 0.12], [0.045, 0.03, 0.0], "AlShell", seg=8, color=C(*bone))
        for jn in (knee, ankle):
            ball(g, jn, 0.08, "AlShell", seg=10, color=C(*band))
        spikes(g, knee + Z * 0.04, (Z + dv).normalized(), 4, 0.18, 0.02, rng, color=C(0.86, 0.95, 1.0))
        out.append(reorigin(finish(g, "Leg%d" % k), hip))
    tube(b, [core - Z * 0.6, core - Z * 0.3], [0.14, 0.2], "AlShell", seg=10, color=C(*band))
    ball(b, core, 0.24, "PkGlowViolet", seg=16)
    for k in range(3):
        a0 = k / 3 * math.tau
        tube(b, [core + rnd_dir(a0 + j * 0.5) * (0.22 + 0.04 * j) + Z * (-0.25 + 0.12 * j) for j in range(6)], [0.018] * 6, "PkGlowViolet", seg=4)
    for k in range(9):
        o = (rnd_dir(k / 9 * math.tau) + Z * 0.1).normalized()
        q = core + o * 0.5
        ball(b, q, 0.075, "PkGlowIce", seg=10)
        torus(b, q, *basis(o, Z)[:2], o, 0.08, 0.015, "AlShell", nu=16, nv=4, color=C(*bone))
    for sd in (-1, 1):
        def half(u, v, sd=sd):
            a = math.pi * (0.5 + 0.5 * v) * sd
            el = (u - 0.5) * math.pi
            p = Vector((math.cos(el) * math.cos(a) * 0.52, math.cos(el) * math.sin(a) * 0.58, math.sin(el)))
            return core + Vector((-0.7, 0.35 * sd, -0.75)) + Matrix.Rotation(0.8 * sd, 3, "Z") @ p
        b.grid(half, 10, 8, "AlShell", color=lambda u, v, p: (*((0.82, 0.87, 0.94) if pnoise(p * 6) > -0.3 else (0.6, 0.66, 0.78)), 0.0))
        for j in range(4):
            tube(b, [core + Vector((-0.2, 0.1 * sd, -0.2 + 0.1 * j)), core + Vector((-0.7 - 0.1 * j, 0.5 * sd, -0.5 + 0.3 * j))], [0.012, 0.006],
                 "AlMembrane", seg=4, color=C(0.86, 0.82, 0.98))
    ball(b, core + Vector((-0.95, 0.75, -0.35)), 0.22, "Eye", scale=(0.5, 1, 0.8), seg=12)
    for k in range(26):
        o = rnd_dir(rng.uniform(0, math.tau))
        q = core + o * 0.3 - Z * 0.3
        tube(b, [q, q - Z * rng.uniform(0.3, 0.7) + o * 0.08], [0.012, 0.0], "PkIce", seg=4, color=C(0.88, 0.96, 1.0))
    ball(d, core, 0.48, "PkLantern", scale=(1, 1, 1.15), seg=24, color=C(0.78, 0.84, 1.0))
    for k in range(9):
        o = rnd_dir(k / 9 * math.tau + 0.2)
        L, lean = rng.uniform(1.8, 3.0), rng.uniform(0.55, 1.1)

        def strip(u, v, o=o, L=L, lean=lean, k=k):
            side = o.cross(Z)
            tw = 0.6 * u + 0.3 * k
            across = side * math.cos(tw) + o * math.sin(tw) * 0.4
            p = core + Z * 0.4 + o * 0.2 + (Z * (1 - lean * u) + o * lean * u * 1.4) * L * u + side * 0.25 * math.sin(u * 3.0 + k) * u
            return p + across * (v - 0.5) * (0.5 - 0.3 * u)

        def strip_col(u, v, p):
            col = (0.88, 0.88, 0.94)
            if int(u * 9) % 3 == 1:
                col = (0.62, 0.6, 0.66)
            if 0.42 < v < 0.58 and int(u * 9) % 3 == 2:
                col = (0.92, 0.55, 0.3)
            return (*col, 0.0)
        st.grid(strip, 18, 3, "AlFin", color=strip_col)
        ball(st, strip(1.0, 0.5), 0.05, "PkGlowViolet", seg=6)
    out += [finish(b, "Body"), finish(d, "Detail"), reorigin(finish(st, "Strips"), core + Z * 0.4)]
    return out


# ------------------------------------------------------------------ Hjaltar

SEG_L = 2.1


def hjaltar_model():
    rng = random.Random(97)
    out = []
    fwd, side, up = X, Y, Z
    tg = -X  # ku ogonowi
    seed = [0.0]

    def body_col(u, v, p):
        w = math.sin(v * math.tau)
        q = p + Vector((seed[0], 0, 0))
        col = s3.HJ_TOP if w > 0.3 else (s3.HJ_FLANK if w > -0.45 else s3.HJ_BELLY)
        if w > 0.1 and pnoise(q * 0.7) > 0.28:
            col = (0.78, 0.86, 0.96)
        if -0.45 < w <= 0.3 and pnoise(q * 1.6) > 0.35:
            col = (0.4, 0.58, 0.78)
        return (*col, 0.0)

    def scale_col(u, v, p):
        n_ = pnoise(p * 1.4 + Vector((seed[0], 0, 0)))
        return (*((0.74, 0.84, 0.95) if n_ > 0.42 else ((0.15, 0.26, 0.42) if n_ > -0.3 else (0.22, 0.34, 0.52))), 0.0)

    def mem_col(u, v, p):
        return (*((0.3, 0.48, 0.85) if v < 0.5 else ((0.5, 0.66, 0.98) if v < 0.88 else (0.72, 0.55, 1.0))), 0.0)
    for k in range(14):
        seed[0] = k * 3.7
        s = 0.07 + k * 0.064
        r = prof(s, s3.HJ_R)
        ra, rb = prof(max(0.0, s - 0.034), s3.HJ_R), prof(min(1.0, s + 0.034), s3.HJ_R)
        b = Builder([])
        pts = [X * x for x in (1.3, 1.0, 0.5, 0.0, -0.5, -1.0, -1.3)]
        rad = [ra * 0.86, ra * 0.97, r * 1.05, r * 1.07, r * 1.04, rb * 0.97, rb * 0.84]
        sk.ellip_tube(b, pts, rad, [q * 0.82 for q in rad], "AlBody", color=body_col, seg=26)
        for j, ang in enumerate((-0.75, 0.0, 0.75)):
            nrm = (up * math.cos(ang) + side * math.sin(ang)).normalized()
            off = nrm * (r * 0.9 if j == 1 else r * 0.88) + side * math.sin(ang) * r * 0.05
            plate(b, off * (0.82 + 0.18 * abs(math.cos(ang))) + tg * r * 0.2, -tg, nrm, r * 1.5, r * 0.8, 0.06, 0.3, 0.18, "AlShell", scale_col)
        spikes(b, up * r * 0.85, up, 5, r * 0.4, 0.06, rng, color=C(0.82, 0.93, 1.0), spread=0.45)
        plate(b, up * r * -0.8, -tg, -up, r * 1.2, r * 1.1, 0.05, 0.05, 0.1, "AlShell", C(0.8, 0.88, 0.94))
        for sd in (-1, 1):
            nrm = side * sd
            q = nrm * r * 0.95 + up * r * 0.05
            ball(b, q + nrm * r * 0.1, r * 0.24, "PkGlowIce", rot=Matrix((tg, up, nrm)).transposed(), scale=(1.3, 0.9, 0.7), seg=12,
                 deform=rock_deform(k * 2 + sd, 0.25, 4.0))
            for j in range(7):
                a = j / 7 * math.tau + k
                o = tg * math.cos(a) + up * math.sin(a)
                sk.cone(b, q + o * r * 0.28, q + (nrm + o * 0.9).normalized() * r * rng.uniform(0.45, 0.75) + o * r * 0.2, r * 0.09, "PkIce",
                        color=C(0.8, 0.93, 1.0), seg=6)
            if 1 <= k <= 11:
                f = Builder([])
                base = nrm * r * 0.7 + up * r * 0.5
                tip = base + (nrm * 0.94 + tg * 0.3 + up * 0.14).normalized() * (6.0 - 0.3 * k)
                mid = base.lerp(tip, 0.5) + up * 0.3
                tube(f, [base, mid, tip], [0.2, 0.11, 0.0], "PkIce", seg=7, color=C(0.78, 0.92, 1.0))
                tube(f, [base.lerp(tip, 0.1) + up * 0.2, mid + up * 0.11, base.lerp(tip, 0.9) + up * 0.09], [0.03, 0.03, 0.012], "PkGlowIce", seg=4)
                b2, t2 = base + tg * SEG_L, tip + tg * SEG_L * 0.95 - nrm * 0.25

                def mem(u, v, base=base, tip=tip, b2=b2, t2=t2):
                    return base.lerp(b2, u).lerp(tip.lerp(t2, u), v * (1.0 - 0.2 * math.sin(math.pi * u)))
                f.grid(mem, 5, 8, "AlFin", color=mem_col)
                for j in (1, 2):
                    tube(f, [mem(j / 3, vv) + up * 0.015 for vv in (0.1, 0.5, 0.85)], [0.018] * 3, "PkGlowViolet", seg=3)
                out.append(reorigin(finish(f, "Fin%s%02d" % ("L" if sd > 0 else "R", k)), base))
        out.append(finish(b, "Seg%02d" % k))
    seed[0] = 1.0
    b = Builder([])
    hc = fwd * 0.9 + up * 0.2
    W = 3.6

    def centre(uu):
        return hc + side * W * uu - fwd * (2.3 * uu * uu) + up * (0.5 * uu * uu)

    def head(u, v):
        uu, a = u * 2.0 - 1.0, v * math.tau
        depth, thick = 1.45 * (1.0 - 0.55 * uu * uu), 0.75 * (1.0 - 0.45 * uu * uu)
        ca = math.cos(a)
        return centre(uu) + fwd * (math.copysign(abs(ca) ** 0.6, ca) * depth) + up * (math.sin(a) * thick)

    def head_col(u, v, p):
        a = v * math.tau
        if math.cos(a) > 0.85:
            return (0.82, 0.92, 1.0, 0.0)
        if math.sin(a) > 0.0:
            return (*((0.12, 0.2, 0.34) if pnoise(p * 1.1) < 0.3 else (0.78, 0.86, 0.96)), 0.0)
        return (*s3.HJ_BELLY, 0.0)
    sk.ellip_tube(b, [X * 1.0, X * 0.2, X * -0.6, X * -1.4], [1.0, 1.3, 1.45, 1.4], [0.75, 1.0, 1.15, 1.1], "AlBody", color=body_col, seg=26)
    b.grid(head, 48, 32, "AlBody", color=head_col)
    tube(b, [centre(uu / 10.0) + fwd * 1.45 * (1.0 - 0.55 * (uu / 10.0) ** 2) for uu in range(-10, 11)], [0.07] * 21, "PkGlowIce", seg=5)
    for sd in (-1, 1):
        tip = centre(sd * 1.0)
        ball(b, tip, 0.5, "AlBody", scale=(1.0, 1.0, 0.8), seg=14, color=C(*s3.HJ_TOP))
        horn = [tip, tip - fwd * 1.6 + side * sd * 0.6 + up * 0.6, tip - fwd * 3.6 + side * sd * 0.4 + up * 1.4, tip - fwd * 5.2 - side * sd * 0.3 + up * 1.6]
        tube(b, horn, [0.4, 0.28, 0.15, 0.0], "PkIce", seg=10, color=C(0.84, 0.94, 1.0))
        tube(b, [horn[0] + up * 0.38, horn[1] + up * 0.27, horn[2] + up * 0.14], [0.05, 0.04, 0.02], "PkGlowIce", seg=4)
        for row in range(2):
            for k in range(6):
                uu = sd * (0.45 + 0.09 * k)
                q = centre(uu) + fwd * 1.45 * (1.0 - 0.55 * uu * uu) * (0.72 - 0.12 * row) + up * (0.28 - 0.3 * row)
                glow_eye(b, q, (fwd * 0.8 + side * sd * 0.4 + up * (0.2 - 0.3 * row)).normalized(), 0.15 - 0.02 * row, "PkGlowViolet")
    for k in range(9):
        uu = (k - 4) / 5.0
        spikes(b, centre(uu) + up * 0.72 * (1.0 - 0.45 * uu * uu) - fwd * 0.2, (up - fwd * 0.6).normalized(), 3, 0.9 - 0.08 * abs(k - 4), 0.09, rng,
               color=C(0.84, 0.94, 1.0), spread=0.4)
    for k in range(44):
        uu = rng.uniform(-1.0, 1.0)
        if abs(uu) < 0.42:
            continue
        base = centre(uu) + fwd * rng.uniform(-0.6, 1.0) * (1.0 - 0.55 * uu * uu) - up * 0.6 * (1.0 - 0.45 * uu * uu)
        tip = base - up * rng.uniform(1.0, 2.4) - fwd * rng.uniform(0.2, 0.8)
        tube(b, [base, base.lerp(tip, 0.5) - fwd * 0.12, tip], [0.05, 0.03, 0.0], "PkIce", seg=5, color=C(0.86, 0.95, 1.0))
    out.append(finish(b, "Head"))
    for name, mo in (("Mouth", 0.35), ("MouthOpen", 1.0)):
        m = Builder([])
        mc = hc + fwd * 0.5 - up * 0.75
        ball(m, mc, 1.0, "AlBody", scale=(0.7, 1.7, 0.25 + 0.45 * mo), seg=24, color=C(0.1, 0.05, 0.16))
        ball(m, mc + fwd * 0.45, 0.34 if mo > 0.9 else 0.2, "PkGlowIce", scale=(1, 2.2, 1), seg=14)
        for lip in (1, -1):
            for k in range(13):
                uu = (k - 6) / 6.0
                q = mc + side * 1.55 * uu * (1.0 - 0.1 * uu * uu) + up * lip * (0.22 + 0.42 * mo) * (1.0 - 0.6 * uu * uu) + fwd * 0.35
                sk.cone(m, q, q - up * lip * (0.35 + 0.1 * (k % 2)) + fwd * 0.2, 0.08, "PkIce", color=C(0.94, 0.96, 1.0), seg=5)
        out.append(finish(m, name))
    t = Builder([])
    sk.ellip_tube(t, [X * 1.2, X * 0.0, X * -1.6], [0.72, 0.5, 0.22], [0.6, 0.42, 0.2], "AlBody", color=body_col, seg=18)
    for k in range(7):
        a = (k - 3) * 0.26
        dv = (tg * math.cos(a) + side * math.sin(a)).normalized()
        plate(t, tg * 1.5 + dv * 1.4, dv, up, 3.0, 0.6, 0.05, 0.15, 0.05, "PkIce", C(0.7, 0.88, 1.0))
        tube(t, [tg * 1.4 + up * 0.06, tg * 1.5 + dv * 2.8 + up * 0.1], [0.05, 0.01], "PkGlowIce", seg=4)
    out.append(finish(t, "Tail"))
    return out


# ------------------------------------------------------------------ lód

def serac3_model():
    out = []
    for k in range(3):
        b = Builder([])
        h = (6.5, 5.0, 5.6)[k]
        keep = sk.lsphere

        def cap(b_, center, r, mat, *a, **kw):  # czapa śniegu siada na ukośnym wierzchu, nie nad nim
            if mat == "PkSnow" and center.z > 0.8 * h:
                center = Vector((center.x, center.y, 0.8 * h))
                kw["scale"] = (1.15, 1.0, 0.55)
            keep(b_, center, r, mat, *a, **kw)
        sk.lsphere = cap
        s3.serac(b, Vector(), (1.8, 1.5, 2.0)[k], h, random.Random(11 + k * 7))
        sk.lsphere = keep
        out.append(finish(b, "Serac%d" % k))
    return out


def tomb_model():
    b = Builder([])
    rng = random.Random(3)
    ball(b, Z * 0.9, 1.5, "PkIce", scale=(1.2, 1.0, 0.95), seg=12, deform=rock_deform(9, 0.28, 0.7), color=s3.ice_col(0.6))
    for j in range(7):
        o = rnd_dir(j / 7 * math.tau)
        spikes(b, Z * 0.9 + o * 0.9, (Z + o * 0.7).normalized(), 4, 1.1, 0.14, rng, color=C(0.8, 0.94, 1.0))
    return [finish(b, "Tomb")]


# ------------------------------------------------------------------ Arka z zewnątrz

def ark_hull_model():
    """Szkic place_ark bez terenu, farmera i kamery: przechwytuję oba budownicze i przesuwam początek w dół wyrwy."""
    keep = (s3.ark_hull_matrix, s3.finish, s3.terrain_patch, al.farmer, s3.shot, s3.face_label, s3.lamp)
    got = {}
    nothing = lambda *a, **k: None  # noqa: E731
    s3.ark_hull_matrix = lambda: Matrix()
    s3.finish = lambda b, name: got.update({name: b})
    s3.terrain_patch = al.farmer = s3.shot = s3.face_label = s3.lamp = nothing
    bc = s3.ark_local(0.42, math.radians(183), 1.0)
    keep_ball = sk.lsphere

    def no_plug(b, center, r, mat, *a, **k):  # bryły lodu i żar nie zatykają wejścia
        if mat in ("PkIce", "PkGlowOrange") and (center - bc).length < 8.0:
            return
        keep_ball(b, center, r, mat, *a, **k)
    sk.lsphere = no_plug
    s3.place_ark()
    sk.lsphere = keep_ball
    s3.ark_hull_matrix, s3.finish, s3.terrain_patch, al.farmer, s3.shot, s3.face_label, s3.lamp = keep
    bc = bc - Z * 2.4
    out = []
    for key, name in (("ArkHull", "Hull"), ("ArkDetail", "Detail")):
        o = finish(got[key], name)
        o.data.transform(Matrix.Translation(-(pm.TURN @ bc)))
        out.append(o)
    return out


# ------------------------------------------------------------------ Arka w środku
# Plan (szkic x, y; podłoga z = 0): pierścień o promieniu 12 m, drzwi: 180 = wejście z wyrwy, 90 = sala reaktorów,
# 270 = mostek, 0 = komora zewnętrzna, 315 do środka = komora wewnętrzna. Te same liczby ma scripts/expedition/frozen_ark.gd.

RING, DOOR_H, DOOR_HALF = 12.0, 3.2, 1.6
DOORS = {180: 1, 90: 1, 270: 1, 0: 1, 315: -1}
ROOMS = [((0.0, 27.0), 9.0, 6.6, 270), ((0.0, -23.0), 6.0, 4.2, 90), ((22.5, 0.0), 5.5, 4.0, 180), ((0.0, 0.0), 6.3, 4.4, 315)]


def polar(r, deg, z=0.0):
    a = math.radians(deg)
    return Vector((math.cos(a) * r, math.sin(a) * r, z))


def frosted(base=None, amount=0.0):
    c = base or s3.INNER

    def f(u, v, p):
        k = s3.smooth01((pnoise(p * 0.7) + 0.3 * pnoise(p * 2.3) + amount - 0.05) / 0.8)
        return (*[c[i] * (1 - k) + (0.42, 0.5, 0.57)[i] * k for i in range(3)], 0.0)
    return f


FLOOR = (0.12, 0.13, 0.14)


def ark_inside_model():
    rng = random.Random(109)
    w, d, pods = Builder([]), Builder([]), Builder([])
    w.grid(lambda u, v: polar(RING - 1.75 + 3.5 * v, 360 * u, 0.0), 180, 5, "PkMetalDark", color=frosted(FLOOR, -0.2))
    w.grid(lambda u, v: polar(RING - 1.45 + 2.9 * v, 360 * u, 3.4), 180, 4, "PkMetalDark", color=frosted(None, 0.2))
    side = [(1.6, 0.0), (2.2, 0.6), (2.2, 2.4), (1.4, 3.4)]

    def pr(v):
        f = min(v * 3, 2.9999)
        i = int(f)
        return [side[i][j] + (side[i + 1][j] - side[i][j]) * (f - i) for j in (0, 1)]
    for sd in (1, -1):
        cuts = []
        for a, s_ in DOORS.items():
            if s_ == sd:
                h = math.degrees(math.asin(DOOR_HALF / (RING + sd * 1.9)))
                cuts.append((a - h, a + h))
        cuts.sort()
        spans = [(cuts[i][1], cuts[i + 1][0] if i + 1 < len(cuts) else cuts[0][0] + 360) for i in range(len(cuts))]
        for a0, a1 in spans:
            w.grid(lambda u, v: polar(RING + sd * pr(v)[0], a0 + (a1 - a0) * u, pr(v)[1]), max(2, int((a1 - a0) / 1.0)), 18, "PkMetalDark", color=frosted())
            nr = max(1, int((a1 - a0) / 9.5))
            for k in range(nr + 1):  # żebra
                a = a0 + 0.4 + k * (a1 - a0 - 0.8) / nr
                tube(d, [polar(RING + sd * x * 0.96, a, z * 0.98 + 0.03) for x, z in side], [0.11] * 4, "PkMetal", seg=6, color=C(*s3.RIB))
                spikes(d, polar(RING + sd * 2.0, a, 2.6), (polar(-sd, a) - Z).normalized(), 3, 0.22, 0.03, rng, color=C(0.85, 0.94, 1.0))
            a = a0 + 1.5  # pasy znaków
            while a < a1 - 4:
                mat = "PkGlowCyan" if rng.random() < 0.65 else "PkGlowDim"
                e = min(a + rng.uniform(4, 10), a1 - 1.5)
                tube(d, [polar(RING + sd * 2.14, a + (e - a) * j / 6, 1.55) for j in range(7)], [0.035] * 7, mat, seg=4)
                for j in range(int((e - a) / 1.4)):
                    tube(d, [polar(RING + sd * 2.14, a + j * 1.4, 1.66), polar(RING + sd * 2.14, a + j * 1.4 + 0.6, 1.76)], [0.016, 0.016], mat, seg=3)
                a = e + rng.uniform(1.5, 5)
    for r in (-1.2, -0.6, 0.0, 0.6, 1.2):  # krata
        tube(d, [polar(RING + r, 3 * j, 0.02) for j in range(121)], [0.035] * 121, "PkMetal", seg=4, color=C(*s3.RIB))
    for k in range(120):
        tube(d, [polar(RING - 1.5, k * 3, 0.03), polar(RING + 1.5, k * 3, 0.03)], [0.025, 0.025], "PkMetal", seg=4, color=C(*s3.RIB))
    for k in range(36):
        a = k * 10
        tube(d, [polar(RING - 1.4, a, 3.36), polar(RING + 1.4, a, 3.36)], [0.1, 0.1], "PkMetal", seg=6, color=C(*s3.RIB))
        for j in range(3):
            q = polar(RING + rng.uniform(-1.2, 1.2), a + rng.uniform(-4, 4), 3.38)
            sk.cone(d, q, q - Z * rng.uniform(0.2, 0.6), 0.04, "PkIce", color=C(0.85, 0.95, 1.0), seg=5)
    for k in range(12):  # lampy w suficie
        t = polar(1, 105 + k * 30)
        ball(d, polar(RING, 15 + k * 30, 3.36), 0.35, "PkGlowDim" if k % 5 == 3 else "PkGlowCyan", rot=Matrix((t, Z.cross(t), Z)).transposed(),
             scale=(1.6, 0.6, 0.14), seg=12)

    def connector(p0, p1):
        """Łącznik: prosty korytarz (szerokość 3,2, wysokość 3,2 m) z ramami drzwi na końcach."""
        ax = p1 - p0
        L = ax.length
        ax.normalize()
        s_ = Z.cross(ax)
        pr4 = [(-1.6, 0.0), (1.6, 0.0), (1.6, 2.7), (1.1, DOOR_H), (-1.1, DOOR_H), (-1.6, 2.7), (-1.6, 0.0)]
        for i in range(6):
            q0, q1 = pr4[i], pr4[i + 1]
            w.grid(lambda u, v: p0 + ax * L * u + s_ * (q0[0] + (q1[0] - q0[0]) * v) + Z * (q0[1] + (q1[1] - q0[1]) * v), max(2, int(L * 2)), 6, "PkMetalDark",
                   color=frosted(FLOOR if i == 0 else None))
        for e in (0.02, 0.98):
            q = p0 + ax * L * e
            tube(d, [q + s_ * x * 0.97 + Z * (z * 0.98 + 0.02) for x, z in pr4[1:]], [0.13] * 6, "PkMetal", seg=6, color=C(*s3.HULL_EDGE))
            tube(d, [q + s_ * x * 0.9 + Z * z * 0.93 for x, z in pr4[2:6]], [0.03] * 4, "PkGlowCyan", seg=4)
    connector(polar(RING + 1.4, 90), Vector((0, 18.35, 0)))
    connector(polar(RING + 1.4, 270), Vector((0, -17.45, 0)))
    connector(polar(RING + 1.4, 0), Vector((17.45, 0, 0)))
    connector(polar(RING - 1.4, 315), polar(5.95, 315))
    connector(polar(RING + 1.4, 180), Vector((-21.0, 0, 0)))
    cap = [Vector((-21.0, y, z)) for y, z in ((-1.7, -0.1), (1.7, -0.1), (1.7, 3.3), (-1.7, 3.3))]
    w.grid(lambda u, v: cap[0].lerp(cap[1], u).lerp(cap[3].lerp(cap[2], u), v), 2, 2, "PkMetalDark", color=C(0.03, 0.03, 0.035))
    for k in range(14):  # rozdarte blachy i dzienne światło przy wyrwie
        a = k / 14 * math.tau
        plate(d, Vector((-20.8, math.cos(a) * 1.35, 1.6 + math.sin(a) * 1.35)), Vector((0.5, -math.cos(a), -math.sin(a))), X, 0.8, 0.5, 0.04, 0.2, 0.1,
              "PkHull", C(*s3.HULL_EDGE))
    ball(d, Vector((-20.95, 0, 1.6)), 1.25, "PkGlowIce", scale=(0.03, 1, 1), seg=20)

    for (cx, cy), R, H, door in ROOMS:
        c = Vector((cx, cy, 0))
        h = math.degrees(math.asin(DOOR_HALF / R))
        a0, a1 = door + h, door - h + 360
        w.grid(lambda u, v: c + polar(R, a0 + (a1 - a0) * u, H * v), int((a1 - a0) / 1.5), 22, "PkMetalDark", color=frosted(None, 0.05 if R < 8 else -0.2))
        w.grid(lambda u, v: c + polar(R, door - h + 2 * h * u, DOOR_H - 0.06 + (H - DOOR_H + 0.06) * v), 6, 4, "PkMetalDark", color=frosted())
        w.grid(lambda u, v: c + polar(R * (1 - v), 360 * u, 0.0), 96, 14, "PkMetalDark", color=frosted(FLOOR, -0.25))
        w.grid(lambda u, v: c + polar(R * (1 - v), 360 * u, H - 0.04 + 0.2 * R * math.sin(v * math.pi / 2)), 120, 18, "PkMetalDark", color=frosted())
        for rr in range(2, int(R) + 1, 2):
            torus(d, c + Z * 0.01, X, Y, Z, rr - 0.3, 0.05, "PkMetal", nu=64, nv=4, color=C(*s3.RIB))
        for k in range(int((a1 - a0) / 30)):
            a = a0 + 12 + k * 30
            o = polar(1, a)
            tube(d, [c + o * (R - 0.2), c + o * (R - 0.2) + Z * H * 0.7, c + o * (R - 0.5) + Z * H * 0.85, c + o * (R - 1.3) + Z * (H + 0.1)],
                 [0.2, 0.2, 0.18, 0.15], "PkMetal", seg=8, color=C(*s3.RIB))
            if a + 22 < a1:
                tube(d, [c + polar(R - 0.06, a + 5 + j * 3, 1.7) for j in range(6)], [0.035] * 6, "PkGlowCyan" if rng.random() < 0.6 else "PkGlowDim", seg=4)
    for (cx, cy), R, skip in (((22.5, 0.0), 5.5, 180), ((0.0, 0.0), 6.3, 315)):  # puste kapsuły w szronie
        for k in range(1, 10):
            o = polar(1, skip + 36 * k)
            q = Vector((cx, cy, 0)) + o * (R - 0.75)
            t = Z.cross(o)
            m = Matrix((t, o, Z)).transposed()
            ball(pods, q + Z * 1.25, 0.62, "PkMetalDark", rot=m, scale=(1.0, 0.7, 1.95), seg=16, color=C(0.2, 0.22, 0.24))
            ball(pods, q + Z * 1.3 - o * 0.2, 0.5, "PkIce", rot=m, scale=(0.95, 0.62, 1.95), seg=16, color=C(0.62, 0.78, 0.88))
            torus(pods, q + Z * 1.3 - o * 0.28, t, Z, o, 0.75, 0.06, "PkMetal", nu=24, nv=5, color=C(*s3.HULL_EDGE))
            ball(pods, q + Z * 2.55 - o * 0.25, 0.07, "PkGlowCyan" if k % 3 else "PkGlowDim", seg=8)
            spikes(pods, q + Z * 2.4, Z, 4, 0.25, 0.04, rng, color=C(0.86, 0.95, 1.0))
            ball(pods, q + Z * 0.05, 0.7, "PkSnow", scale=(1.1, 0.9, 0.2), seg=10)
    bc = Vector((0, -23.0, 0))  # mostek: pas okien i pulpit
    for k in range(9):
        o = polar(1, 215 + k * 13.75)
        ball(d, bc + o * 5.9 + Z * 2.2, 0.62, "PkGlowCyan" if k not in (2, 6) else "PkGlowDim", rot=Matrix((Z.cross(o), Z, o)).transposed(),
             scale=(1.0, 0.9, 0.12), seg=16)
        torus(d, bc + o * 5.85 + Z * 2.2, Z.cross(o), Z, o, 0.66, 0.08, "PkMetal", nu=24, nv=5, color=C(*s3.HULL_EDGE))
    tube(w, [bc + polar(3.2, 215 + k * 22, 0.55) for k in range(6)], [0.5] * 6, "PkMetalDark", seg=10, color=C(0.18, 0.2, 0.22))
    for k in range(7):
        ball(d, bc + polar(3.1, 220 + k * 16, 1.06), 0.1, "PkGlowCyan" if k % 2 else "PkGlowDim", scale=(1, 1, 0.3), seg=8)
    out = [finish(w, "Shell"), finish(d, "Detail"), finish(pods, "Pods")]
    for name, x in (("ReactorA", -3.8), ("ReactorB", 3.8)):
        r = Builder([])
        s3.reactor_column(r, Vector(), random.Random(3))
        out.append(finish(r, name))
        out[-1].location = pm.TURN @ Vector((x, 28.5, 0))
    return out


# ------------------------------------------------------------------ przedmioty

def wyrm_core_model():
    rng = random.Random(91)
    b, d = Builder([]), Builder([])
    c = Z * 0.24
    ball(d, c, 0.12, "PkGlowIce", seg=14)
    for k in range(11):
        dv = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.7, 1))).normalized()
        sk.cone(b, c + dv * 0.07, c + dv * rng.uniform(0.2, 0.32), 0.05, "PkIce", color=C(0.72, 0.9, 1.0), seg=6)
    for k in range(3):
        o = rnd_dir(k / 3 * math.tau)
        plate(b, c + (o - Z * 0.3) * 0.13, Z, o + Z * 0.1, 0.22, 0.14, 0.02, 0.05, 0.05, "AlShell", C(0.15, 0.26, 0.42))
    return [finish(b, "Core", 0, 1.3), finish(d, "Glow", 0, 1.3)]


MODELS = {
    "thawborer": thawborer_model, "rimeweaver": rimeweaver_model, "web": web_model, "mimic_frost": mimic_frost_model,
    "mimic_true": mimic_true_model, "hjaltar": hjaltar_model, "serac3": serac3_model, "ice_tomb": tomb_model, "ark_hull": ark_hull_model,
    "ark_inside": ark_inside_model, "wyrm_core": wyrm_core_model,
    "ark_alloy": lambda: two(s3.ark_alloy(), "Alloy", "Glyph", 1.5), "ark_log": lambda: two(s3.ark_log(), "Log", "Glyph", 1.6),
    "cryo_rifle": lambda: two(s3.cryo_rifle(), "Rifle", "Detail"), "cryo_pylon": lambda: two(s3.cryo_pylon(), "Pylon", "Detail"),
    "hjaltar_tusk": lambda: two(s3.hjaltar_tusk(), "Tusk", "Detail"),
}


def main():
    al.setup()
    for name, make in MODELS.items():
        if ARGV and name not in ARGV:
            continue
        objs = make()
        print(name, "polygons:", sum(len(o.data.polygons) for o in objs))
        pm.export(objs, name + ".glb")


if __name__ == "__main__":
    main()
