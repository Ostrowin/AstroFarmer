"""Szkice planu rozgrywki etapu 3 Mroźnych Szczytów „Noc Polarna” (docs/Mrozne_Szczyty_etap3.md): nowe stwory,
The Mimic Crew (mini-boss Arki w Lodowcu), Hjaltar, the Glacier Wyrm (boss), przedmioty i kadry miejsc.
Do akceptacji, nie modele do gry. Zasady wyglądu postaci v2 (docs/Postacie_plan.md).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/peaks_stage3_sketch.py -- [arkusze...]
Arkusze: creatures, mimic, hjaltar, items, places (bez argumentów wszystkie); pojedyncze kadry miejsc: glacier, tunnel,
ark, corridor, reactor, arena, floes. SKETCH_FAST=1 = szybki podgląd.
Wynik: art/source/sketches/peaks_stage3_*.png, źródło art/source/peaks_stage3_sketch.blend.
Korzysta z tools/blender/peaks_stage2_sketch.py (teren kadrów, podpisy, zwały), peaks_stage1_sketch.py (materiały,
łuski, kryształki) i alien_sketch.py (scena, oczy).

Stwory (przód = +X):
  Thawborer   - drążyciel tuneli: teleskopowe ciało z wsuniętych w siebie przeświecających kielichów, w środku
                żarzący się sznur ciepła, głowa z pięciu gorących palców jak dłoń; topi lód i wyskakuje spod niego,
  Rimeweaver  - unosząca się soczewka z kryształową rozetą i wieńcem oczu-kropel, spod spodu zwisają przędne
                wici; przerzuca szronowe sieci nad nowymi szczelinami i przywiązuje farmera nićmi,
  Mimic Crew  - jedna istota w kilku skorupach udających kolonistów w skafandrach; rdzeń przenosi się między nimi
                (pokazuje go skaner), a bez przebrania to wysoki snop wstęg na czterech szczudłach z latarnią oczu,
  Hjaltar     - boss: bardzo długi wąż z lodowego szkła, w każdym członie świecący rdzeń, po bokach rzędy kryształowych
                kolców z błoną (w locie rozkłada je w falujące wstęgi), głowa bez szczęk: korona sześciu kłów wokół
                okrągłej paszczy-lejka, po bokach rzędy fioletowych oczu, pod spodem broda lodowych nitek.
"""
import bpy, math, os, sys, random
from mathutils import Vector, Matrix
from mathutils.noise import noise as pnoise

sys.path.insert(0, os.path.dirname(__file__))
import peaks_stage2_sketch as s2  # noqa: E402  (teren kadrów, podpisy, zwały; main nie rusza)

ps, al = s2.ps, s2.al
sk, fp = al.sk, al.fp
Builder, tube, lathe, C, torus, bands = ps.Builder, ps.tube, ps.lathe, ps.C, ps.torus, ps.bands
glow_eye, done, put, label, shot, wipe = ps.glow_eye, ps.done, ps.put, ps.label, ps.shot, ps.wipe
plate, crumbs, spikes, basis, smooth01 = ps.plate, ps.crumbs, ps.spikes, ps.basis, ps.smooth01
rock_deform, terrain_patch, face_label, snow_lumps = s2.rock_deform, s2.terrain_patch, s2.face_label, s2.snow_lumps
X, Y, Z = al.X, al.Y, al.Z
FAST = al.FAST
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ALL = ["creatures", "mimic", "hjaltar", "items", "places"]
PLACES = ["glacier", "tunnel", "ark", "corridor", "reactor", "arena", "floes"]
SHEETS = [a for a in ARGV if a in ALL + PLACES] or ALL
scene = bpy.context.scene

# ------------------------------------------------------------------ materiały


def _bsdf(m):
    return next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")


def metal(name, rough, metallic=0.85):
    m = al.add(name, fp.plain(name, (1, 1, 1), rough))
    _bsdf(m).inputs["Metallic"].default_value = metallic
    return m


def solid(name, color, rough, alpha=1.0, emit=None, strength=0.0):
    """Materiał bez koloru wierzchołków (na zaimportowanego farmera i stożek skanera)."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = _bsdf(m)
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Alpha"].default_value = alpha
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1)
        b.inputs["Emission Strength"].default_value = strength
    al.add(name, m)
    return m


metal("PkMetal", 0.32)
metal("PkMetalDark", 0.5, 0.7)
metal("PkHull", 0.45, 0.45)
al.add("PkGlowCyan", fp.glow("PkGlowCyan", (0.4, 0.9, 1.0), (0.35, 0.95, 1.0), 6.0, 6.0))
al.add("PkGlowDim", fp.glow("PkGlowDim", (0.2, 0.35, 0.4), (0.3, 0.8, 0.9), 0.5, 0.5))
al.add("PkWater", fp.plain("PkWater", (1, 1, 1), 0.04))
FROST = solid("PkFrostShell", (0.8, 0.86, 0.93), 0.75)
VISOR = solid("PkVisor", (0.015, 0.02, 0.03), 0.06)
SCAN = solid("PkScan", (0.4, 0.95, 1.0), 0.5, alpha=0.1, emit=(0.4, 0.95, 1.0), strength=1.5)
ps._translucent("PkCup", 0.86, 0.3)
ps._translucent("PkClearIce", 0.34, 0.03)
ps._translucent("PkHaze", 0.12, 0.95)

ICE_A, ICE_B, ICE_DEEP = (0.66, 0.83, 0.98), (0.47, 0.68, 0.92), (0.24, 0.42, 0.72)
HULL, HULL_EDGE, PATINA = (0.27, 0.33, 0.34), (0.52, 0.57, 0.55), (0.33, 0.48, 0.45)
INNER, RIB = (0.15, 0.17, 0.19), (0.27, 0.29, 0.31)
ROCK = (0.36, 0.36, 0.4)


# ------------------------------------------------------------------ pomocnicze

def bez(ctrl, u):
    pts = list(ctrl)
    while len(pts) > 1:
        pts = [pts[i].lerp(pts[i + 1], u) for i in range(len(pts) - 1)]
    return pts[0]


def frames(pts):
    """(t, side, up) dla każdego punktu łamanej, jak w ellip_tube: side = t x Z, up = side x t."""
    out, n = [], len(pts)
    for i in range(n):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        side = t.cross(Z)
        if side.length < 1e-4:
            side = Y.copy()
        side.normalize()
        out.append((t, side, side.cross(t).normalized()))
    return out


def prof(s, table):
    for (s0, r0), (s1, r1) in zip(table, table[1:]):
        if s <= s1:
            return r0 + (r1 - r0) * (s - s0) / (s1 - s0)
    return table[-1][1]


def axis_matrix(c, fwd):
    """Macierz 4x4: lokalne Z wzdłuż fwd (lathe, cone)."""
    return Matrix.Translation(c) @ fwd.normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()


def lamp(name, kind, loc, energy, color, size=0.0, rot=None):
    li = bpy.data.lights.new(name, kind)
    li.energy, li.color = energy, color
    if kind == "AREA":
        li.size = size or 1.0
    elif size:
        li.shadow_soft_size = size
    o = bpy.data.objects.new(name, li)
    scene.collection.objects.link(o)
    o.location = loc
    if rot:
        o.rotation_euler = rot
    al.track([o])
    return o


def world(color, strength):
    bg = next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (*color, 1)
    bg.inputs["Strength"].default_value = strength


def dark_mood(color=(0.008, 0.01, 0.016), key=0.05):
    al.mood("night")
    world(color, 1.0)
    bpy.data.lights["Key"].energy = key
    bpy.data.lights["Rim"].energy = key * 1.5


def ice_col(scale=0.35, deep=False):
    def f(u, v, p):
        n = pnoise(p * scale)
        col = ICE_A if n > 0.15 else (ICE_B if n > -0.25 else ICE_DEEP if deep else ICE_B)
        if abs(pnoise(p * 2.1)) < 0.03:
            col = (0.9, 0.96, 1.0)  # rysy i pęcherzyki
        return (*col, 0.0)
    return f


def finish(b, name):
    o = b.finish(name)
    al.track([o])
    return o


def serac(b, base, r, h, rng, lean=0.0):
    """Serak: wysoki, kanciasty blok lodu z odłupanymi fasetami i ukośnym wierzchem, z resztkami śniegu na półkach
    i soplami; lean = przechył (rad) wokół Y w lokalnym układzie."""
    rot = Matrix.Rotation(lean, 3, "Y") @ Matrix.Rotation(rng.uniform(0, math.tau), 3, "Z")
    seed = rng.uniform(0, 9)
    cut = rng.uniform(0.15, 0.35)

    def facet(p, u, v):
        q = Vector((math.copysign(abs(p.x) ** 0.35, p.x), math.copysign(abs(p.y) ** 0.35, p.y), math.copysign(abs(p.z) ** 0.45, p.z)))
        q *= 1.0 + 0.16 * pnoise(p * 2.2 + Vector((seed, 0, 0)))  # bryła jak blok, nierówne ściany
        if q.z > 0.6:
            q.z = 0.6 + (q.z - 0.6) * 0.4 - cut * q.x  # ukośny wierzch
        return q
    sk.lsphere(b, base + rot @ (Z * h * 0.48), 1.0, "PkIce", rot=rot, scale=(r * 0.85, r * 0.65, h * 0.5), seg=14, deform=facet, color=ice_col(0.5, deep=True))
    for k in range(4):  # odłupane fasety
        a = rng.uniform(0, math.tau)
        n = rot @ Vector((math.cos(a), math.sin(a) * 0.75, 0.15)).normalized()
        plate(b, base + rot @ (Z * h * rng.uniform(0.25, 0.7)) + n * r * 0.72, rot @ Z, n, h * 0.35, r * 0.6, 0.07, 0.0, 0.03, "PkIce", C(*ICE_A))
    q = base + rot @ (Z * h * 0.93 + X * r * 0.25)  # czapa śniegu zsunięta na niższą stronę wierzchu
    sk.lsphere(b, q, r * 0.55, "PkSnow", rot=rot, scale=(1.0, 0.9, 0.3), seg=10, deform=rock_deform(seed, 0.35, 2.5))
    q = base + rot @ (Z * h * rng.uniform(0.4, 0.6) + Vector((0, -r * 0.62, 0)))  # łata śniegu na półce
    sk.lsphere(b, q, r * 0.3, "PkSnow", rot=rot, scale=(1.2, 0.6, 0.3), seg=8, deform=rock_deform(seed + 2, 0.35, 2.5))
    for k in range(5):  # sople
        a = rng.uniform(0, math.tau)
        q = base + rot @ (Z * h * rng.uniform(0.55, 0.85) + Vector((math.cos(a), math.sin(a) * 0.75, 0)) * r * 0.85)
        sk.cone(b, q, q - Z * rng.uniform(0.3, 0.9), 0.07, "PkIce", color=C(0.8, 0.93, 1.0), seg=5)


# ------------------------------------------------------------------ Thawborer

def thawborer(pose="emerge", t=0.0):
    """Drążyciel tuneli. Ciało teleskopowe: siedem przeświecających kielichów wsuniętych jeden w drugi (wysuwa się
    i chowa jak luneta), w środku żarzący się sznur ciepła, na brzegu każdego kielicha pomarańczowy pierścień i rzęski
    szronu. Głowa: pięć gorących palców, które otwierają się jak dłoń wokół okrągłej paszczy z zębami. Rzecz znajoma:
    otwiera się jak dłoń. pose: emerge (wyskakuje z otworu), under (pod lodem: wybrzuszenie i blask)."""
    rng = random.Random(41)
    b, d = Builder([]), Builder([])
    if pose == "under":
        sk.lsphere(b, Vector((0, 0, -0.15)), 1.3, "PkIce", scale=(1.7, 1.1, 0.32), seg=18, deform=rock_deform(3, 0.15, 1.2),
                   color=ice_col(0.6))
        for k in range(9):  # pęknięcia z pomarańczowym blaskiem
            a = k / 9 * math.tau + rng.uniform(-0.2, 0.2)
            pts = [Vector((0, 0, 0.27))]
            for j in range(4):
                a += rng.uniform(-0.4, 0.4)
                q = pts[-1] + Vector((math.cos(a) * 1.7, math.sin(a) * 1.1, 0)) * 0.3
                q.z = 0.27 * (1 - ((q.x / 2.2) ** 2 + (q.y / 1.4) ** 2)) + 0.03
                pts.append(q)
            tube(d, pts, [0.03, 0.025, 0.02, 0.012, 0.004], "PkGlowOrange", seg=4)
        sk.lsphere(d, Vector((0, 0, -0.2)), 0.5, "PkGlowEmber", scale=(1.4, 1.0, 0.4), seg=12)
        for k in range(6):  # para z pęknięć
            sk.lsphere(d, Vector((rng.uniform(-1, 1), rng.uniform(-0.6, 0.6), 0.5 + 0.3 * k)), 0.25 + 0.08 * k, "PkSteam", seg=8)
        trail = [Vector((-1.8 - 0.9 * j, 0.25 * math.sin(j * 1.3), 0.02)) for j in range(9)]  # zamarzający ślad
        tube(d, trail, [0.12 - 0.01 * j for j in range(9)], "PkIce", seg=6, color=C(0.85, 0.94, 1.0))
        for q in trail[1::2]:
            spikes(d, q, Z, 4, 0.18, 0.03, rng, color=C(0.85, 0.95, 1.0))
        return done("ThawborerUnder", b, d)
    ctrl = [Vector((0, 0, -1.2)), Vector((0.05, 0, 0.9)), Vector((0.5, 0, 2.3)), Vector((1.4, 0, 3.2)),
            Vector((2.5, 0, 3.35 + 0.15 * math.sin(t * math.tau)))]
    n_cup = 7
    head_u = 0.97
    pts = [bez(ctrl, k / 40 * head_u) for k in range(41)]
    tube(d, pts, [0.075] * 41, "PkGlowOrange", seg=8)  # sznur ciepła w środku
    ink, pale = (0.18, 0.26, 0.42), (0.68, 0.82, 0.95)

    def cup_col(u, v, p):
        n = pnoise(p * 4.0)
        col = pale if n > -0.1 else (0.5, 0.64, 0.84)
        if n > 0.42:
            col = ink
        return (*col, 0.0)
    for k in range(n_cup):
        u0, u1 = k / n_cup * head_u, (k + 1) / n_cup * head_u
        p0, p1 = bez(ctrl, u0), bez(ctrl, u1)
        fwd = (p1 - p0)
        L = fwd.length * 1.12
        r = 0.6 - 0.04 * k
        m = axis_matrix(p0, fwd)
        lathe(b, [(r * 0.7, 0.0), (r * 0.9, L * 0.3), (r, L * 0.78), (r * 1.06, L * 0.93), (r * 0.98, L)], "PkCup", m,
              seg=20, color=cup_col)
        rim = p0 + fwd.normalized() * L
        t_, s_, n_ = basis(fwd, Z if abs(fwd.normalized().z) < 0.9 else X)
        torus(d, rim, t_, s_, fwd.normalized(), r * 1.03, 0.018, "PkGlowOrange", nu=28, nv=4)
        for j in range(4):  # podłużne żeberka kielicha
            a = j / 4 * math.tau + 0.4 * k
            out = t_ * math.cos(a) + s_ * math.sin(a)
            tube(d, [p0 + fwd.normalized() * L * f + out * r * (0.92 + 0.12 * f) for f in (0.25, 0.55, 0.9)], [0.025, 0.03, 0.02], "AlShell",
                 seg=5, color=C(*ink))
        for j in range(12):  # rzęski szronu
            a = j / 12 * math.tau + k
            out = (t_ * math.cos(a) + s_ * math.sin(a))
            q = p0 + fwd.normalized() * L * 0.55 + out * r * 0.98
            tube(d, [q, q + out * 0.2 - fwd.normalized() * 0.18, q + out * 0.32 - fwd.normalized() * 0.38], [0.014, 0.009, 0.0],
                 "PkIce", seg=4, color=C(0.86, 0.95, 1.0))
        for j in range(5):  # ciemne plamki na kielichu
            a = rng.uniform(0, math.tau)
            q = p0 + fwd.normalized() * L * rng.uniform(0.3, 0.8) + (t_ * math.cos(a) + s_ * math.sin(a)) * r * 0.97
            sk.lsphere(d, q, 0.05, "AlBody", seg=6, color=C(*ink))
    # głowa: pięć gorących palców wokół paszczy
    hp = bez(ctrl, head_u)
    hf = (bez(ctrl, 1.0) - bez(ctrl, head_u - 0.04)).normalized()
    t_, s_, n_ = basis(hf, Z if abs(hf.z) < 0.9 else X)
    sk.lsphere(b, hp, 0.42, "AlShell", rot=Matrix((hf, s_, t_)).transposed(), scale=(0.7, 1.0, 1.0), seg=16, color=C(0.32, 0.24, 0.28))
    lathe(d, [(0.3, 0.0), (0.22, -0.12), (0.1, -0.25), (0.0, -0.3)], "AlBody", axis_matrix(hp + hf * 0.28, hf), seg=16,
          color=C(0.08, 0.04, 0.05))
    sk.lsphere(d, hp + hf * 0.08, 0.1, "PkGlowEmber", seg=10)
    for j in range(14):  # zęby w paszczy
        a = j / 14 * math.tau
        out = t_ * math.cos(a) + s_ * math.sin(a)
        q = hp + hf * 0.26 + out * 0.27
        sk.cone(d, q, q - out * 0.12 - hf * 0.05, 0.025, "PkIce", color=C(0.95, 0.95, 0.9), seg=5)
    for j in range(5):
        a = j / 5 * math.tau + 0.3
        out = t_ * math.cos(a) + s_ * math.sin(a)
        base = hp + hf * 0.15 + out * 0.36
        k1 = base + hf * 0.35 + out * 0.32
        k2 = k1 + hf * 0.38 + out * 0.12
        tip = k2 + hf * 0.25 - out * 0.12
        tube(b, [base, k1, k2, tip], [0.11, 0.09, 0.07, 0.03], "AlShell", seg=10, color=bands((0.34, 0.22, 0.24), (0.42, 0.3, 0.3), 6))
        tube(d, [base + hf * 0.05 - out * 0.06, k1 - out * 0.07, k2 - out * 0.06], [0.03, 0.026, 0.02], "PkGlowOrange", seg=5)
        sk.lsphere(d, tip, 0.06, "PkGlowEmber", seg=8)
        for q in (k1, k2):
            sk.lsphere(d, q, 0.085, "AlShell", seg=8, color=C(0.26, 0.18, 0.2))
    for j in range(4):  # para spod palców
        sk.lsphere(d, hp + hf * (0.7 + 0.25 * j) + Z * (0.15 * j) + Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 0)),
                   0.14 + 0.04 * j, "PkSteam", seg=8)
    # otwór w lodzie: wytopiony, szklisty brzeg, kawałki lodu, para i żar w głębi
    torus(b, Vector((0, 0, 0.05)), X, Y, Z, 1.0, 0.22, "PkIce", nu=40, nv=8, color=C(0.75, 0.9, 1.0))
    sk.lsphere(d, Vector((0, 0, -0.05)), 1.05, "AlBody", scale=(1, 1, 0.03), seg=24, color=C(0.05, 0.09, 0.16))
    sk.lsphere(d, Vector((0, 0, -0.6)), 0.6, "PkGlowOrange", scale=(1, 1, 0.3), seg=14)
    for k in range(16):
        a = rng.uniform(0, math.tau)
        rr = rng.uniform(1.15, 2.1)
        sk.lsphere(d, Vector((math.cos(a) * rr, math.sin(a) * rr, 0.05)), rng.uniform(0.08, 0.26), "PkIce", seg=7,
                   deform=rock_deform(k, 0.3), color=C(*ICE_A))
    for k in range(3):
        sk.lsphere(d, Vector((rng.uniform(-0.8, 0.8), rng.uniform(-0.8, 0.8), 0.3 + 0.3 * k)), 0.3 + 0.07 * k, "PkSteam", seg=8)
    return done("Thawborer", b, d)


# ------------------------------------------------------------------ Rimeweaver

def lattice(d, a0, a1, b0, b1, rng, sag=0.5, n=9, glow=False):
    """Szronowa sieć: czworokąt (a0-a1 jeden brzeg, b0-b1 drugi) przecięty nićmi w dwie strony, z grudkami szronu w węzłach."""
    def at(u, v):
        p = a0.lerp(a1, u).lerp(b0.lerp(b1, u), v)
        return p - Z * sag * math.sin(math.pi * v) * (0.6 + 0.4 * math.sin(math.pi * u))
    mat = "PkGlowIce" if glow else "PkIce"
    for k in range(n + 1):
        f = k / n
        tube(d, [at(max(0.0, f - j / 8), j / 8) for j in range(9)], [0.018] * 9, mat, seg=4, color=C(0.88, 0.96, 1.0))
        tube(d, [at(min(1.0, f + j / 8), j / 8) for j in range(9)], [0.018] * 9, mat, seg=4, color=C(0.88, 0.96, 1.0))
    for k in range(n + 1):
        for j in range(1, 8):
            if rng.random() < 0.45:
                sk.lsphere(d, at(k / n, j / 8), rng.uniform(0.03, 0.06), "PkSnow", seg=5)
    for u in (0.0, 0.33, 0.66, 1.0):  # grube nici kotwiczące
        tube(d, [at(u, 0.0) - Z * 0.1, at(u, 0.0), at(u, 0.15)], [0.04, 0.035, 0.02], "PkIce", seg=5, color=C(0.9, 0.97, 1.0))
        tube(d, [at(u, 1.0) - Z * 0.1, at(u, 1.0), at(u, 0.85)], [0.04, 0.035, 0.02], "PkIce", seg=5, color=C(0.9, 0.97, 1.0))


def rimeweaver(pose="float", t=0.0):
    """Unosząca się soczewka (ok. 2 m): spód ciemny, góra blada w liliowych plamach, pod przeźroczystą kopułką zwinięte
    fioletowe jądro, na szczycie rozeta siedmiu kryształowych ostrzy, na brzegu wieniec czternastu oczu-kropel i
    falbana. Spod spodu zwisa osiem przędnych wici z koralikami światła. Rzecz znajoma: tka jak pająk.
    pose: float (wici wiszą i falują), weave (opuszczona, wici rozpięte do ziemi, z końców schodzą nici sieci)."""
    rng = random.Random(53)
    b, d = Builder([]), Builder([])
    c = Vector((0, 0, 2.5 if pose == "float" else 1.25))
    tilt = Matrix.Rotation(0.12 if pose == "float" else 0.0, 3, "Y")
    top, under = (0.84, 0.85, 0.96), (0.28, 0.3, 0.48)

    def body_col(u, v, p):
        q = p - c
        col = top if pnoise(p * 2.5) < 0.25 else (0.64, 0.6, 0.86)
        if q.z < -0.05:
            col = under
        return (*col, 0.0)
    sk.lsphere(b, c, 1.0, "AlBody", rot=tilt, scale=(1.0, 1.0, 0.27), seg=36, color=body_col)
    sk.lsphere(d, c + tilt @ (Z * 0.2), 0.52, "AlMembrane", rot=tilt, scale=(1, 1, 0.62), seg=20, color=C(0.75, 0.85, 1.0))
    for k in range(3):  # zwinięte jądro
        a0 = k / 3 * math.tau
        tube(d, [c + tilt @ Vector((math.cos(a0 + j * 0.7) * (0.1 + 0.05 * j), math.sin(a0 + j * 0.7) * (0.1 + 0.05 * j), 0.2 + 0.03 * j))
                 for j in range(7)], [0.035] * 7, "PkGlowViolet", seg=5)
    for k in range(7):  # rozeta ostrzy
        a = k / 7 * math.tau
        out = tilt @ Vector((math.cos(a), math.sin(a), 0))
        base = c + tilt @ (Z * 0.42) + out * 0.12
        plate(d, base + out * 0.3 + tilt @ Z * 0.18, (out + tilt @ Z * 0.6).normalized(), (out.cross(tilt @ Z)).normalized(),
              0.7, 0.18, 0.025, 0.06, 0.03, "PkIce", C(0.82, 0.92, 1.0))
        sk.lsphere(d, base + out * 0.62 + tilt @ Z * 0.4, 0.035, "PkGlowIce", seg=6)
    for k in range(14):  # oczy-krople i falbana
        a = k / 14 * math.tau
        out = tilt @ Vector((math.cos(a), math.sin(a), 0))
        q = c + out * 0.97 + tilt @ Z * 0.03
        glow_eye(d, q, out, 0.055, "PkGlowViolet")
    def frill(u, v):
        a = u * math.tau
        out = tilt @ Vector((math.cos(a), math.sin(a), 0))
        drop = 0.06 + 0.05 * math.sin(a * 14) * v
        return c + out * (0.98 + 0.2 * v) - tilt @ Z * (0.05 + drop + 0.12 * v * v)
    d.grid(frill, 84, 3, "AlFin", color=lambda u, v, p: (*((0.7, 0.62, 0.95) if v > 0.6 else (0.82, 0.84, 0.96)), 0.0))
    for k in range(3):  # stery
        a = k / 3 * math.tau + 0.5
        out = tilt @ Vector((math.cos(a), math.sin(a), 0))
        plate(d, c + out * 0.72 + tilt @ Z * 0.22, (tilt @ Z * 0.4 - out).normalized(), out.cross(tilt @ Z).normalized(), 0.45, 0.22,
              0.015, 0.08, 0.0, "AlFin", C(0.7, 0.74, 0.95))
    sk.cone(d, c - tilt @ Z * 0.2, c - tilt @ Z * 0.62, 0.16, "AlBody", color=C(*under), seg=10)  # przędzidło
    sk.lsphere(d, c - tilt @ Z * 0.62, 0.06, "PkGlowIce", seg=8)
    for k in range(8):  # przędne wici
        a = k / 8 * math.tau + 0.2
        out = tilt @ Vector((math.cos(a), math.sin(a), 0))
        root = c + out * 0.62 - tilt @ Z * 0.2
        if pose == "float":  # wici podkurczone: schodzą w dół i zawijają się do środka jak palce
            side_ = out.cross(Z)
            pts = []
            for j in range(8):
                f = j / 7
                rad = 0.62 + 0.55 * math.sin(math.pi * f * 0.85) - 0.75 * f * f
                pts.append(c - tilt @ Z * 0.2 + out * rad - Z * (1.25 * math.sin(math.pi * f * 0.6)) + side_ * (0.35 * f * f)
                           + Z * 0.08 * math.sin(f * 6 + k + t * math.tau))
        else:
            anchor = Vector((math.cos(a) * rng.uniform(2.6, 3.2), math.sin(a) * rng.uniform(2.6, 3.2), 0.02))
            knee = root.lerp(anchor, 0.4) + Z * 0.55
            pts = [bez([root, knee, anchor], j / 7) for j in range(8)]
        tube(b, pts, [0.06, 0.055, 0.05, 0.042, 0.034, 0.026, 0.018, 0.008], "AlShell", seg=8, color=bands(under, (0.42, 0.42, 0.62), 8))
        for j in (2, 4):  # stawy z kolcami szronu
            sk.lsphere(d, pts[j], 0.07, "AlShell", seg=8, color=C(*under))
            spikes(d, pts[j], (pts[j] - c).normalized(), 2, 0.12, 0.018, rng, color=C(0.86, 0.95, 1.0))
        for j in range(1, 8, 2):
            sk.lsphere(d, pts[j], 0.035, "PkGlowViolet", seg=6)
        sk.lsphere(d, pts[-1], 0.05, "PkGlowIce", seg=8)
        if pose == "float" and k % 3 == 0:  # pojedyncza nić zwisa do ziemi
            tube(d, [pts[-1], pts[-1] - Z * (pts[-1].z * 0.5), Vector((pts[-1].x, pts[-1].y, 0.0))], [0.006, 0.006, 0.004], "PkIce", seg=3,
                 color=C(0.9, 0.97, 1.0))
        if pose == "weave":
            for j in range(3):  # nici sieci
                a2 = a + (j - 1) * 0.35
                far = Vector((math.cos(a2) * 4.6, math.sin(a2) * 4.6, 0.02))
                tube(d, [pts[-1], pts[-1].lerp(far, 0.5) + Z * 0.05, far], [0.012, 0.012, 0.008], "PkIce", seg=4, color=C(0.9, 0.97, 1.0))
    if pose == "weave":
        for k in range(4):  # pierścienie sieci
            rr = 1.6 + 0.9 * k
            pts = [Vector((math.cos(j / 24 * math.tau) * rr, math.sin(j / 24 * math.tau) * rr, 0.03)) for j in range(25)]
            tube(d, pts, [0.012] * 25, "PkIce", seg=4, color=C(0.9, 0.97, 1.0))
    crumbs(d, c + Z * 0.1, 0.9, 14, rng, size=0.02)
    return done("Rimeweaver", b, d)


# ------------------------------------------------------------------ The Mimic Crew

def shell_figure(loc, yaw=0.0, core=False, lean=0.0, z=0.0):
    """Skorupa Mimika: kopia kolonisty w skafandrze (zaimportowany farmer), cała w szronie, z ciemnym wizjerem, ze
    wstęgami szronu z ramion i grudami lodu na hełmie. Skorupa z rdzeniem ma pęknięcie z fioletowym światłem z przodu i
    wąsy wstęg wystające u dołu. lean = lekki przechył (coś jest nie tak z postawą)."""
    rng = random.Random(61 + int(core))
    rig = al.farmer((loc[0], loc[1], loc[2] + z), yaw)
    rig.rotation_euler.x = lean
    for o in rig.children_recursive:
        if o.type == "MESH":
            for slot in o.material_slots:
                name = (slot.material.name if slot.material else "").lower()
                slot.material = VISOR if any(k in name for k in ("visor", "glass", "bubble", "lens")) else FROST
    d = Builder([])
    for sd in (-1, 1):  # grudy szronu na ramionach
        spikes(d, Vector((0.24 * sd, 0.02, 1.47)), Vector((0.5 * sd, 0, 1)).normalized(), 6, 0.16, 0.025, rng, color=C(0.86, 0.95, 1.0))
        crumbs(d, Vector((0.24 * sd, 0.0, 1.42)), 0.12, 8, rng, mat="PkIce", size=0.035, color=C(0.85, 0.94, 1.0))
    spikes(d, Vector((0.0, 0.0, 1.9)), Z, 7, 0.14, 0.022, rng, color=C(0.86, 0.95, 1.0))
    for k in range(4):  # wstęgi szronu spływające z ramion i pleców
        x0 = -0.2 + 0.13 * k
        def ribbon(u, v, x0=x0, k=k):
            y = 0.16 + 0.35 * u * u + 0.04 * math.sin(u * 7 + k)
            return Vector((x0 + 0.06 * (v - 0.5) * (1 + u) + 0.08 * math.sin(u * 4 + k), y, 1.42 - 1.38 * u))
        d.grid(ribbon, 14, 2, "AlMembrane", color=lambda u, v, p: (*((0.82, 0.86, 0.98) if u < 0.7 else (0.7, 0.66, 0.92)), 0.0))
    if core:
        seam = [Vector((0.012 * math.sin(j * 2.1), -0.205 - 0.015 * math.sin(j), 1.52 - 0.11 * j)) for j in range(7)]
        tube(d, seam, [0.02, 0.03, 0.038, 0.038, 0.03, 0.022, 0.01], "PkGlowViolet", seg=6)
        for j in range(1, 6):  # rysy szronu od szwu
            for sd in (-1, 1):
                q = seam[j]
                tube(d, [q, q + Vector((0.05 * sd, -0.01, 0.03)), q + Vector((0.1 * sd, 0.0, 0.08))], [0.008, 0.006, 0.0], "PkGlowViolet", seg=3)
        for j in range(5):  # wąsy wstęg u dołu
            a = rng.uniform(-1.2, 1.2)
            base = Vector((0.12 * math.sin(a), -0.12 * math.cos(a), 0.9))
            tube(d, [base, base + Vector((0.1 * math.sin(a), -0.15, -0.3)), base + Vector((0.25 * math.sin(a), -0.3, -0.75))],
                 [0.02, 0.014, 0.0], "AlMembrane", seg=5, color=C(0.86, 0.82, 0.98))
    objs = put([o for o in (d.finish("ShellFrost"),) if o], (loc[0], loc[1], loc[2] + z), yaw)
    for o in objs:
        o.rotation_euler.x = lean
    return rig


def mimic_true(t=0.0):
    """Mimic bez przebrania (ok. 3,4 m): cztery szczudła z hakami, nad nimi latarnia: przeźroczysta bańka z fioletowym
    sercem i wieńcem bladych soczewek-oczu, z góry snop dziewięciu wstęg z odciśniętym wzorem skafandra (paski, łaty),
    z tyłu zwisają dwie połówki rozłupanej skorupy jak łupina nasiona, pod spodem rzęski szronu. Rzecz znajoma:
    otwiera się jak strąk."""
    rng = random.Random(67)
    b, d = Builder([]), Builder([])
    core = Vector((0, 0, 2.35))
    bone, band = (0.84, 0.84, 0.88), (0.52, 0.6, 0.78)
    for k in range(4):  # szczudła
        a = (k + 0.5) / 4 * math.tau
        dv = Vector((math.cos(a), math.sin(a), 0))
        hip = core - Z * 0.42 + dv * 0.22
        knee = hip + dv * 0.75 + Z * 0.55
        ankle = hip + dv * 1.35 - Z * 0.9
        foot = Vector((hip.x + dv.x * 1.55, hip.y + dv.y * 1.55, 0.05))
        tube(b, [hip, hip.lerp(knee, 0.5) + Z * 0.06, knee], [0.08, 0.065, 0.055], "AlShell", seg=10, color=bands(bone, band, 7))
        tube(b, [knee, ankle], [0.055, 0.045], "AlShell", seg=8, color=bands(band, bone, 5))
        tube(b, [ankle, foot + Z * 0.1, foot + dv * 0.12], [0.045, 0.03, 0.0], "AlShell", seg=8, color=C(*bone))
        for jn in (knee, ankle):
            sk.lsphere(d, jn, 0.08, "AlShell", seg=10, color=C(*band))
        spikes(d, knee + Z * 0.04, (Z + dv).normalized(), 3, 0.14, 0.02, rng, color=C(0.86, 0.95, 1.0))
    tube(b, [core - Z * 0.6, core - Z * 0.3], [0.14, 0.2], "AlShell", seg=10, color=C(*band))  # szyjka pod latarnią
    sk.lsphere(b, core, 0.48, "AlMembrane", scale=(1, 1, 1.15), seg=22, color=C(0.78, 0.84, 1.0))
    sk.lsphere(d, core, 0.24, "PkGlowViolet", seg=14)
    for k in range(3):  # żyłki serca
        a0 = k / 3 * math.tau
        tube(d, [core + Vector((math.cos(a0 + j * 0.5) * (0.22 + 0.04 * j), math.sin(a0 + j * 0.5) * (0.22 + 0.04 * j), -0.25 + 0.12 * j))
                 for j in range(6)], [0.015] * 6, "PkGlowViolet", seg=4)
    for k in range(9):  # soczewki-oczy na równiku
        a = k / 9 * math.tau
        out = Vector((math.cos(a), math.sin(a), 0.1)).normalized()
        q = core + out * 0.5
        sk.lsphere(d, q, 0.075, "PkGlowIce", seg=10)
        torus(d, q, *basis(out, Z)[:2], out, 0.08, 0.015, "AlShell", nu=16, nv=4, color=C(*bone))
    for k in range(9):  # snop wstęg
        a = k / 9 * math.tau + 0.2
        out = Vector((math.cos(a), math.sin(a), 0))
        L = rng.uniform(1.8, 3.0)
        lean = rng.uniform(0.55, 1.1)

        def strip(u, v, out=out, L=L, lean=lean, k=k):
            sway = 0.25 * math.sin(u * 3.0 + k + t * math.tau) * u
            side = out.cross(Z)
            twist = 0.6 * u + 0.3 * k
            across = side * math.cos(twist) + out * math.sin(twist) * 0.4
            p = core + Z * 0.4 + out * 0.2 + (Z * (1 - lean * u) + out * lean * u * 1.4) * L * u + side * sway
            return p + across * (v - 0.5) * (0.5 - 0.3 * u)

        def strip_col(u, v, p):
            col = (0.88, 0.88, 0.94)
            if int(u * 9) % 3 == 1:
                col = (0.62, 0.6, 0.66)  # odcisk paneli skafandra
            if 0.42 < v < 0.58 and int(u * 9) % 3 == 2:
                col = (0.92, 0.55, 0.3)  # odcisk pomarańczowego paska
            return (*col, 0.0)
        d.grid(strip, 18, 3, "AlFin", color=strip_col)
        tip = strip(1.0, 0.5)
        sk.lsphere(d, tip, 0.04, "PkGlowViolet", seg=6)
    for sd in (-1, 1):  # połówki skorupy z tyłu
        def half(u, v, sd=sd):
            a = math.pi * (0.5 + 0.5 * v) * sd
            el = (u - 0.5) * math.pi
            r = 0.58
            p = Vector((math.cos(el) * math.cos(a) * r * 0.9, math.cos(el) * math.sin(a) * r, math.sin(el) * 1.0))
            p = Matrix.Rotation(0.8 * sd, 3, "Z") @ p
            return core + Vector((-0.7, 0.35 * sd, -0.75)) + p
        d.grid(half, 10, 8, "AlShell", color=lambda u, v, p: (*((0.82, 0.87, 0.94) if pnoise(p * 6) > -0.3 else (0.6, 0.66, 0.78)), 0.0))
    sk.lsphere(d, core + Vector((-0.95, 0.75, -0.35)), 0.22, "Eye", scale=(0.5, 1, 0.8), seg=12)  # wizjer na łupinie
    for sd in (-1, 1):  # nici łączące łupiny z latarnią
        for j in range(4):
            q = core + Vector((-0.7 - 0.1 * j, 0.5 * sd, -0.5 + 0.3 * j))
            tube(d, [core + Vector((-0.2, 0.1 * sd, -0.2 + 0.1 * j)), q], [0.012, 0.006], "AlMembrane", seg=4, color=C(0.86, 0.82, 0.98))
    for k in range(26):  # rzęski szronu pod latarnią
        a = rng.uniform(0, math.tau)
        q = core + Vector((math.cos(a) * 0.3, math.sin(a) * 0.3, -0.3))
        tube(d, [q, q - Z * rng.uniform(0.3, 0.7) + Vector((math.cos(a), math.sin(a), 0)) * 0.08], [0.012, 0.0], "PkIce", seg=4,
             color=C(0.88, 0.96, 1.0))
    return done("MimicTrue", b, d)


# ------------------------------------------------------------------ Hjaltar, the Glacier Wyrm

HJ_R = [(0.0, 1.05), (0.04, 1.45), (0.1, 1.7), (0.3, 1.9), (0.5, 1.75), (0.7, 1.3), (0.88, 0.75), (1.0, 0.28)]
HJ_TOP, HJ_FLANK, HJ_BELLY = (0.12, 0.2, 0.34), (0.26, 0.4, 0.56), (0.72, 0.82, 0.9)


def hj_spine(pose, n=64, L=30.0):
    pts = []
    for i in range(n + 1):
        s = i / n
        if pose == "fly":
            p = Vector((L * (0.5 - s), 2.8 * math.sin(math.tau * (s * 0.9 + 0.1)), 1.0 * math.sin(math.tau * s * 1.4)))
        elif pose == "breach":
            p = bez([Vector((8.0, 0, 7.0)), Vector((5.5, 0, 13.5)), Vector((-3.0, 0, 10.0)), Vector((-4.5, 0, 0.0)),
                     Vector((-6.0, 0, -6.0)), Vector((-17.0, 0, -7.0))], s)
            p.y = 1.8 * math.sin(math.pi * s)
        elif pose == "swim":
            p = Vector((L * (0.5 - s), 3.4 * math.sin(math.tau * (s * 1.2 + 0.1)), -1.1 + 0.5 * math.sin(math.tau * s * 2.0)))
            p.z += 2.6 * smooth01(1.0 - s / 0.18)  # głowa wyżej, gryzie krę
        else:  # crawl, inhale
            p = Vector((L * (0.5 - s), 3.0 * math.sin(math.tau * (s * 1.1 + 0.15)) * smooth01(s * 4.0), prof(s, HJ_R) * 0.8))
            if pose == "inhale":
                p.z += 4.0 * smooth01(1.0 - s / 0.28)
        pts.append(p)
    return pts


def hjaltar(pose="crawl", t=0.0):
    """Hjaltar (ok. 30 m, gruby na 3,8 m): wąż z lodowego szkła. Ciało z 14 lekko wypukłych członów, grzbiet
    ciemnoniebieski w nakładających się łuskach ze szronem i grzebieniem kryształków, na bokach kryształowe narośla
    z błękitnym rdzeniem w środku (28 rdzeni, słabe punkty), brzuch blady. Po bokach rzędy kryształowych kolców z błoną:
    złożone wzdłuż ciała, w locie rozłożone w długie falujące wstęgi. Głowa: szeroki sierp (ok. 7 m) z lodową krawędzią,
    na końcach sierpa rzędy fioletowych oczu i dwa długie rogi odgięte do tyłu, na wierzchu kryształowe kolce; paszcza
    pod sierpem: szeroka szpara z hakowatymi kłami i świecącym gardłem, z brzegów sierpa zwisa kurtyna lodowych nitek.
    Ogon: wachlarz kryształowych płyt. Rzecz znajoma: faluje jak węgorz.
    pose: crawl, fly, breach (wyskok spod lodu), inhale (głowa w górze, paszcza otwarta, wciąga śnieg), swim (między krami)."""
    rng = random.Random(97)
    b, d = Builder([]), Builder([])
    pts = hj_spine(pose, n=150)
    frs = frames(pts)
    n = len(pts)
    radii = [prof(i / (n - 1), HJ_R) * (1.0 + 0.07 * math.cos(math.tau * 14.0 * (i / (n - 1) - 0.07))) for i in range(n)]

    def body_col(u, v, p):
        up = math.sin(v * math.tau)
        col = HJ_TOP if up > 0.3 else (HJ_FLANK if up > -0.45 else HJ_BELLY)
        if up > 0.1 and pnoise(p * 0.7) > 0.28:
            col = (0.78, 0.86, 0.96)  # smugi szronu
        if -0.45 < up <= 0.3 and pnoise(p * 1.6) > 0.35:
            col = (0.4, 0.58, 0.78)
        return (*col, 0.0)
    sk.ellip_tube(b, pts, radii, [r * 0.82 for r in radii], "AlBody", color=body_col, seg=26)
    spread = pose == "fly"
    spine_base, spine_tip = {-1: [], 1: []}, {-1: [], 1: []}

    def scale_col(u, v, p):
        n_ = pnoise(p * 1.4)
        return (*((0.74, 0.84, 0.95) if n_ > 0.42 else ((0.15, 0.26, 0.42) if n_ > -0.3 else (0.22, 0.34, 0.52))), 0.0)
    for k in range(14):
        s = 0.07 + k * 0.064
        i = int(s * (n - 1))
        P, (tg, side, up), r = pts[i], frs[i], radii[i]
        for j, ang in enumerate((-0.75, 0.0, 0.75)):  # łuski grzbietu
            nrm = (up * math.cos(ang) + side * math.sin(ang)).normalized()
            off = nrm * (r * 0.9 if j == 1 else r * 0.88) + side * math.sin(ang) * r * 0.05
            plate(d, P + off * (0.82 + 0.18 * abs(math.cos(ang))) + tg * r * 0.2, -tg, nrm, r * 1.5, r * (0.8 if j == 1 else 0.75), 0.06, 0.3, 0.18,
                  "AlShell", scale_col)
        spikes(d, P + up * r * 0.85, up, 5, r * 0.4, 0.06, rng, color=C(0.82, 0.93, 1.0), spread=0.45)
        plate(d, P - up * r * 0.8, -tg, -up, r * 1.2, r * 1.1, 0.05, 0.05, 0.1, "AlShell", C(0.8, 0.88, 0.94))  # łuska brzucha
        for sd in (-1, 1):
            nrm = side * sd
            q = P + nrm * r * 0.92 + up * r * 0.05  # kryształowa narośl z rdzeniem
            sk.lsphere(d, q, r * 0.2, "PkGlowIce", rot=Matrix((tg, up, nrm)).transposed(), scale=(1.3, 0.9, 0.6), seg=12,
                       deform=rock_deform(k * 2 + sd, 0.25, 4.0))
            sk.lsphere(d, q + nrm * r * 0.04, r * 0.32, "PkIce", rot=Matrix((tg, up, nrm)).transposed(), scale=(1.2, 0.85, 0.45), seg=12,
                       deform=rock_deform(k * 3 + sd, 0.3, 3.0), color=C(0.62, 0.84, 1.0))
            for j in range(6):
                a = j / 6 * math.tau + k
                dv = (nrm + (tg * math.cos(a) + up * math.sin(a)) * 0.9).normalized()
                sk.cone(d, q + (tg * math.cos(a) + up * math.sin(a)) * r * 0.25, q + dv * r * rng.uniform(0.4, 0.7), r * 0.07, "PkIce",
                        color=C(0.8, 0.93, 1.0), seg=6)
            if 1 <= k <= 11:
                base = P + nrm * r * 0.7 + up * r * 0.5
                if spread:
                    L = (6.0 - 0.3 * k) * (0.9 + 0.1 * math.sin(k * 1.3 + t * math.tau))
                    dirv = (nrm * 0.92 - tg * 0.35 + up * (0.12 + 0.25 * math.sin(k * 0.9 + t * math.tau))).normalized()
                else:
                    L = 2.2 - 0.07 * k
                    dirv = (-tg * 0.85 + nrm * 0.4 + up * 0.32).normalized()
                tip = base + dirv * L
                mid = base.lerp(tip, 0.5) + up * 0.06 * L
                tube(d, [base, mid, tip], [0.2, 0.11, 0.0], "PkIce", seg=7, color=C(0.78, 0.92, 1.0))
                tube(d, [base.lerp(tip, 0.1), mid, base.lerp(tip, 0.9)], [0.025, 0.025, 0.01], "PkGlowIce", seg=4)
                spine_base[sd].append(base)
                spine_tip[sd].append(tip)

    def mem_col(u, v, p):
        col = (0.3, 0.48, 0.85) if v < 0.5 else ((0.5, 0.66, 0.98) if v < 0.88 else (0.72, 0.55, 1.0))
        return (*col, 0.0)
    for sd in (-1, 1):  # błona między kolcami
        bs, ts = spine_base[sd], spine_tip[sd]
        for k in range(len(bs) - 1):
            def mem(u, v, k=k, bs=bs, ts=ts):
                base = bs[k].lerp(bs[k + 1], u)
                tip = ts[k].lerp(ts[k + 1], u)
                return base.lerp(tip, v * (1.0 - 0.2 * math.sin(math.pi * u)))
            d.grid(mem, 5, 6, "AlFin", color=mem_col)
            for j in (1, 2):  # żyłki błony
                tube(d, [mem(j / 3, vv) for vv in (0.1, 0.5, 0.85)], [0.012] * 3, "PkGlowViolet", seg=3)
    # głowa: sierp
    P0, (t0, side0, up0) = pts[0], frs[0]
    fwd = -t0
    hc = P0 + fwd * 0.9 + up0 * 0.2
    W = 3.6

    def centre(uu):
        return hc + side0 * W * uu - fwd * (2.3 * uu * uu) + up0 * (0.5 * uu * uu)

    def head(u, v):
        uu = u * 2.0 - 1.0
        a = v * math.tau
        depth = 1.45 * (1.0 - 0.55 * uu * uu)
        thick = 0.75 * (1.0 - 0.45 * uu * uu)
        ca = math.cos(a)
        sharp = math.copysign(abs(ca) ** 0.6, ca)  # ostrzejsza przednia krawędź
        return centre(uu) + fwd * (sharp * depth) + up0 * (math.sin(a) * thick)

    def head_col(u, v, p):
        a = v * math.tau
        if math.cos(a) > 0.85:
            return (0.82, 0.92, 1.0, 0.0)  # lodowa krawędź
        if math.sin(a) > 0.0:
            return (*((0.12, 0.2, 0.34) if pnoise(p * 1.1) < 0.3 else (0.78, 0.86, 0.96)), 0.0)
        return (*HJ_BELLY, 0.0)
    b.grid(head, 40, 28, "AlBody", color=head_col)
    for sd in (-1, 1):  # zaślepki końców sierpa
        sk.lsphere(b, centre(sd * 1.0), 0.5, "AlBody", scale=(1.0, 1.0, 0.8), seg=12, color=C(*HJ_TOP))
    tube(d, [centre(uu / 10.0) + fwd * 1.45 * (1.0 - 0.55 * (uu / 10.0) ** 2) for uu in range(-10, 11)], [0.05] * 21, "PkGlowIce", seg=4)
    for sd in (-1, 1):
        tip = centre(sd * 1.0)
        horn = [tip, tip - fwd * 1.6 + side0 * sd * 0.6 + up0 * 0.6, tip - fwd * 3.6 + side0 * sd * 0.4 + up0 * 1.4,
                tip - fwd * 5.2 - side0 * sd * 0.3 + up0 * 1.6]
        tube(d, horn, [0.4, 0.28, 0.15, 0.0], "PkIce", seg=10, color=C(0.84, 0.94, 1.0))
        tube(d, [horn[0], horn[1], horn[2]], [0.04, 0.035, 0.02], "PkGlowIce", seg=4)
        for row in range(2):  # oczy na końcach sierpa
            for k in range(6):
                uu = sd * (0.45 + 0.09 * k)
                q = centre(uu) + fwd * 1.45 * (1.0 - 0.55 * uu * uu) * (0.72 - 0.12 * row) + up0 * (0.28 - 0.3 * row)
                out = (fwd * 0.8 + side0 * sd * 0.4 + up0 * (0.2 - 0.3 * row)).normalized()
                glow_eye(d, q, out, 0.13 - 0.02 * row, "PkGlowViolet")
    for k in range(9):  # kolce na wierzchu sierpa
        uu = (k - 4) / 5.0
        q = centre(uu) + up0 * 0.72 * (1.0 - 0.45 * uu * uu) - fwd * 0.2
        spikes(d, q, (up0 - fwd * 0.6).normalized(), 3, 0.9 - 0.08 * abs(k - 4), 0.09, rng, color=C(0.84, 0.94, 1.0), spread=0.4)
    inhale = pose == "inhale"
    mo = 1.0 if inhale else 0.35  # paszcza pod sierpem
    mc = hc + fwd * 0.5 - up0 * 0.75
    sk.lsphere(d, mc, 1.0, "AlBody", rot=Matrix((fwd, side0, up0)).transposed(), scale=(0.7, 1.7, 0.25 + 0.45 * mo), seg=24,
               color=C(0.1, 0.05, 0.16))
    sk.lsphere(d, mc - fwd * 0.2, 0.5 if inhale else 0.3, "PkGlowIce", seg=14)
    for lip in (1, -1):
        for k in range(13):
            uu = (k - 6) / 6.0
            q = mc + side0 * 1.55 * uu * (1.0 - 0.1 * uu * uu) + up0 * lip * (0.22 + 0.42 * mo) * (1.0 - 0.6 * uu * uu) + fwd * 0.35
            sk.cone(d, q, q - up0 * lip * (0.35 + 0.1 * (k % 2)) - fwd * 0.15, 0.07, "PkIce", color=C(0.94, 0.96, 1.0), seg=5)
    for k in range(34):  # kurtyna lodowych nitek spod sierpa
        uu = rng.uniform(-1.0, 1.0)
        base = centre(uu) + fwd * rng.uniform(-0.6, 1.0) * (1.0 - 0.55 * uu * uu) - up0 * 0.6 * (1.0 - 0.45 * uu * uu)
        if abs(uu) < 0.45 and inhale:
            continue
        tip = base - up0 * rng.uniform(1.0, 2.4) - fwd * rng.uniform(0.2, 0.8)
        tube(d, [base, base.lerp(tip, 0.5) - fwd * 0.12, tip], [0.05, 0.03, 0.0], "PkIce", seg=5, color=C(0.86, 0.95, 1.0))
    if inhale:  # wir wciąganego śniegu
        for k in range(80):
            a = k * 0.55
            rr = 0.3 + k * 0.04
            q = mc + fwd * (0.8 + k * 0.09) + (side0 * math.cos(a) * 1.4 + up0 * math.sin(a)) * rr
            sk.lsphere(d, q, 0.03 + 0.0012 * k, "PkSnow", seg=5)
    # ogon: wachlarz płyt
    PT, (tT, sT, uT) = pts[-1], frs[-1]
    for k in range(7):
        a = (k - 3) * 0.26
        dv = (tT * math.cos(a) + sT * math.sin(a)).normalized()
        plate(d, PT + dv * 1.4, dv, uT, 3.0, 0.6, 0.05, 0.15, 0.05, "PkIce", C(0.7, 0.88, 1.0))
        tube(d, [PT, PT + dv * 2.8], [0.05, 0.01], "PkGlowIce", seg=4)
    return done("Hjaltar", b, d)


# ------------------------------------------------------------------ przedmioty

def cryo_rifle():
    """Cryo Rifle (ok. 1,2 m, długość wzdłuż +X): ciemna komora z blach Arki, nad nią klatka z rdzeniem Frost Core,
    lufa z żebrami chłodzącymi i spiralą świecącego przewodu, wylot z trzech lodowych zębów, kolba i chwyt."""
    rng = random.Random(71)
    b, d = Builder([]), Builder([])
    y0, z0 = 0.0, 0.9
    sk.ellip_tube(b, [Vector((x, y0, z0)) for x in (-0.12, 0.05, 0.25, 0.45)], [0.05, 0.06, 0.06, 0.045], [0.07, 0.085, 0.08, 0.055],
                  "PkMetalDark", color=C(0.22, 0.26, 0.28), seg=16)
    sk.ellip_tube(b, [Vector((-0.55, y0, z0 - 0.07)), Vector((-0.35, y0, z0 - 0.02)), Vector((-0.12, y0, z0))], [0.03, 0.035, 0.045],
                  [0.07, 0.06, 0.06], "PkMetalDark", color=C(0.18, 0.2, 0.22), seg=12)
    tube(b, [Vector((-0.02, y0, z0 - 0.05)), Vector((-0.06, y0, z0 - 0.2))], [0.028, 0.025], "PkMetalDark", seg=10, color=C(0.16, 0.18, 0.2))
    tube(b, [Vector((0.45, y0, z0 + 0.01)), Vector((1.05, y0, z0 + 0.01))], [0.026, 0.024], "PkMetal", seg=12, color=C(0.42, 0.48, 0.5))
    for k in range(7):  # żebra chłodzące
        x = 0.5 + 0.075 * k
        torus(d, Vector((x, y0, z0 + 0.01)), Y, Z, X, 0.04, 0.012, "PkMetal", nu=20, nv=5, color=C(0.62, 0.7, 0.74))
    tube(d, [Vector((0.48 + 0.55 * j / 40, y0 + 0.05 * math.cos(j * 0.9), z0 + 0.01 + 0.05 * math.sin(j * 0.9))) for j in range(41)],
         [0.006] * 41, "PkGlowIce", seg=4)
    for k in range(3):  # wylot: trzy lodowe zęby
        a = k / 3 * math.tau
        q = Vector((1.05, y0 + 0.03 * math.cos(a), z0 + 0.01 + 0.03 * math.sin(a)))
        sk.cone(d, q, q + Vector((0.09, 0.03 * math.cos(a), 0.03 * math.sin(a))), 0.016, "PkIce", color=C(0.85, 0.95, 1.0), seg=5)
    sk.lsphere(d, Vector((1.07, y0, z0 + 0.01)), 0.018, "PkGlowIce", seg=8)
    core = Vector((0.18, y0, z0 + 0.13))
    sk.cone(d, core - X * 0.09, core + X * 0.1, 0.035, "PkGlowIce", seg=6)
    sk.cone(d, core + X * 0.1, core - X * 0.12, 0.03, "PkGlowIce", seg=6)
    for k in range(4):  # klatka rdzenia
        a = k / 4 * math.tau + 0.4
        off = Vector((0, math.cos(a) * 0.055, math.sin(a) * 0.05))
        tube(d, [core - X * 0.13 + off * 0.6, core + off, core + X * 0.13 + off * 0.6], [0.008] * 3, "PkMetal", seg=5, color=C(0.6, 0.66, 0.7))
    for x in (-0.12, 0.13):
        torus(d, core + X * x, Y, Z, X, 0.045, 0.01, "PkMetal", nu=16, nv=4, color=C(0.55, 0.6, 0.64))
    tube(d, [Vector((0.05, y0 + 0.062, z0 + 0.02)), Vector((0.4, y0 + 0.062, z0 + 0.02))], [0.006, 0.006], "PkGlowCyan", seg=4)
    crumbs(d, core, 0.08, 10, rng, size=0.01)
    return done("CryoRifle", b, d)


def ark_alloy():
    """Ark Alloy (ok. 0,45 m): wygięty kawałek poszycia Arki z patyną, z rozdartym brzegiem, przez płytę biegnie świecący
    znak, na wierzchu szron."""
    rng = random.Random(73)
    b, d = Builder([]), Builder([])
    c = Vector((0, 0, 0.12))
    plate(b, c, X, Vector((0.2, -0.3, 1)).normalized(), 0.46, 0.32, 0.035, 0.05, 0.06, "PkMetal",
          lambda u, v, p: (*(PATINA if pnoise(p * 9) > 0.15 else HULL_EDGE), 0.0))
    for k in range(7):  # rozdarty brzeg
        q = c + Vector((0.2 + rng.uniform(-0.02, 0.03), -0.14 + 0.045 * k, 0.03))
        sk.cone(d, q, q + Vector((rng.uniform(0.04, 0.09), rng.uniform(-0.02, 0.02), rng.uniform(-0.02, 0.03))), 0.016, "PkMetal",
                color=C(*HULL_EDGE), seg=4)
    glyph = [c + Vector((-0.17 + 0.05 * j, 0.03 * math.sin(j * 1.7) + (0.03 if j % 3 == 0 else 0), 0.045 + 0.01 * j * 0.1)) for j in range(7)]
    tube(d, glyph, [0.008] * 7, "PkGlowCyan", seg=4)
    torus(d, c + Vector((-0.1, -0.08, 0.045)), X, Y, Z, 0.035, 0.007, "PkGlowCyan", nu=16, nv=4)
    crumbs(d, c + Z * 0.04, 0.12, 12, rng, size=0.012)
    return done("ArkAlloy", b, d)


def ark_log():
    """Ark Log: soczewkowa płytka (ok. 0,3 m) z ciemnego metalu z przeźroczystą szybką, pod nią koncentryczne pierścienie
    świecących znaków; oparta o bryłkę lodu. Treść dziennika pisze autor."""
    rng = random.Random(79)
    b, d = Builder([]), Builder([])
    c = Vector((0, 0, 0.2))
    rot = Matrix.Rotation(-1.1, 3, "X")
    sk.lsphere(b, c, 0.17, "PkMetalDark", rot=rot, scale=(1.0, 0.75, 0.12), seg=24, color=C(0.18, 0.2, 0.22))
    n = rot @ Z
    sk.lsphere(d, c + n * 0.016, 0.13, "PkIce", rot=rot, scale=(1.0, 0.75, 0.06), seg=20, color=C(0.7, 0.9, 1.0))
    ex, ey = rot @ X, rot @ Y
    for k, rr in enumerate((0.04, 0.07, 0.1)):
        for j in range(6 + 3 * k):  # pierścienie znaków (przerywane)
            a0 = j / (6 + 3 * k) * math.tau
            arc = [c + n * 0.022 + (ex * math.cos(a0 + q * 0.12) + ey * math.sin(a0 + q * 0.12) * 0.75) * rr for q in range(4)]
            tube(d, arc, [0.004] * 4, "PkGlowCyan", seg=4)
    sk.lsphere(d, Vector((0.02, 0.1, 0.07)), 0.14, "PkIce", scale=(1.3, 1.0, 0.6), seg=10, deform=rock_deform(2, 0.3), color=C(*ICE_A))
    crumbs(d, c, 0.16, 10, rng, size=0.01)
    return done("ArkLog", b, d)


def cryo_pylon():
    """Cryo Pylon (budowla w bazie, ok. 2,3 m): kamienny cokół w szronie, trzy wygięte ramiona z blach Arki trzymają
    unoszące się grono Frost Core wokół jasnego rdzenia Hjaltara, wokół krążą lodowe pierścienie, u dołu mgła."""
    rng = random.Random(83)
    b, d = Builder([]), Builder([])
    lathe(b, [(0.62, 0.0), (0.66, 0.12), (0.5, 0.22), (0.42, 0.45), (0.48, 0.55), (0.0, 0.58)], "PkRock", seg=20,
          color=lambda u, v, p: (*((0.42, 0.42, 0.47) if pnoise(p * 4) > 0 else ROCK), 0.0), deform=rock_deform(4, 0.06, 3.0))
    sk.lsphere(d, Vector((0, 0, 0.56)), 0.48, "PkSnow", scale=(1, 1, 0.12), seg=14)
    core = Vector((0, 0, 1.6))
    for k in range(3):
        a = k / 3 * math.tau
        out = Vector((math.cos(a), math.sin(a), 0))
        arm = [out * 0.35 + Z * 0.5, out * 0.6 + Z * 1.0, out * 0.55 + Z * 1.7, out * 0.22 + Z * 2.15]
        tube(b, arm, [0.07, 0.06, 0.05, 0.02], "PkMetal", seg=10, color=bands(HULL, HULL_EDGE, 6))
        tube(d, [arm[0] + out * 0.06, arm[1] + out * 0.06, arm[2] + out * 0.055], [0.012] * 3, "PkGlowCyan", seg=4)
        plate(d, arm[1] + out * 0.08, Z, out, 0.5, 0.16, 0.02, 0.0, 0.03, "PkMetal", C(*PATINA))
    sk.lsphere(d, core, 0.18, "PkGlowIce", seg=14)
    for k in range(9):  # grono Frost Core
        dv = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.6, 1))).normalized()
        sk.cone(d, core + dv * 0.1, core + dv * rng.uniform(0.35, 0.55), 0.06, "PkIce", color=C(0.72, 0.92, 1.0), seg=6)
    for k, (rr, tilt) in enumerate(((0.62, 0.3), (0.78, -0.5), (0.95, 0.9))):
        m = Matrix.Rotation(tilt, 3, "X") @ Matrix.Rotation(k * 1.1, 3, "Z")
        torus(d, core, m @ X, m @ Y, m @ Z, rr, 0.018, "PkIce", nu=40, nv=5, color=C(0.82, 0.95, 1.0))
    for k in range(6):
        sk.lsphere(d, Vector((rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), 0.15)), rng.uniform(0.25, 0.4), "PkSteam", seg=8)
    return done("CryoPylon", b, d)


def hjaltar_tusk():
    """Hjaltar's Tusk (trofeum, ok. 1,3 m): jeden kieł z korony wbity w kamień, u nasady w gnieździe tli się rdzeń."""
    rng = random.Random(89)
    b, d = Builder([]), Builder([])
    sk.lsphere(b, Vector((0, 0, 0.18)), 0.4, "PkRock", scale=(1.3, 1.0, 0.55), seg=14, deform=rock_deform(5, 0.25),
               color=C(*ROCK))
    tusk = [Vector((0.0, 0, 0.3)), Vector((0.2, 0, 0.75)), Vector((0.15, 0, 1.15)), Vector((-0.15, 0, 1.38))]
    tube(b, tusk, [0.17, 0.13, 0.08, 0.0], "PkIce", seg=12, color=C(0.86, 0.94, 1.0))
    tube(d, [tusk[0] + X * 0.02, tusk[1], tusk[2]], [0.025, 0.022, 0.012], "PkGlowIce", seg=4)
    sk.lsphere(d, Vector((0.25, -0.2, 0.32)), 0.07, "PkGlowIce", seg=10)
    torus(d, Vector((0.25, -0.2, 0.32)), X, Y, Vector((0.3, -0.5, 0.8)).normalized(), 0.08, 0.02, "PkRock", nu=16, nv=4, color=C(*ROCK))
    sk.lsphere(d, Vector((0, 0, 0.36)), 0.35, "PkSnow", scale=(1.2, 1.0, 0.22), seg=12)
    crumbs(d, Vector((0.1, 0, 0.9)), 0.18, 10, rng, mat="PkIce", size=0.02)
    return done("HjaltarTusk", b, d)


# ------------------------------------------------------------------ arkusze

def sheet_creatures():
    g = ps.snow_ground()
    al.farmer((0, 0, 0))
    label("Farmer\n1,9 m", (0, -2.6, 0.3), 0.15)
    items = [("Thawborer\nwyskakuje spod lodu", lambda: thawborer("emerge", 0.2), 3.2, -0.6),
             ("Thawborer pod lodem\nblask i para", lambda: thawborer("under"), 8.2, 0.0),
             ("Rimeweaver\nunosi się", lambda: rimeweaver("float", 0.3), 12.4, -0.4),
             ("Rimeweaver\nrozpina sieć", lambda: rimeweaver("weave"), 18.0, 0.2)]
    for text, make, x, yaw in items:
        put(make(), (x, 0, 0), yaw)
        label(text, (x, -2.6 if x < 15 else -4.6, 0.3), 0.15)
    for kind in ("day", "night"):
        al.mood(kind)
        shot("peaks_stage3_1_creatures_%s.png" % kind, (9.0, -21.0, 4.4), (9.0, 0, 1.4), 32, res=(2200, 1000))
    wipe()
    bpy.data.objects.remove(g, do_unlink=True)


def sheet_mimic():
    g = al.ground((0.2, 0.22, 0.25), (0.16, 0.18, 0.2), 0.5, 3.0)
    al.farmer((-2.4, 0, 0), 0.3)
    label("Farmer", (-2.4, -2.4, 0.25), 0.15)
    shell_figure((0.4, 0, 0), 0.0)
    label("Skorupa\nskan: „No life signs”", (0.4, -2.4, 0.25), 0.15)
    shell_figure((2.6, 0, 0), -0.25, core=True, lean=0.08)
    label("Skorupa z rdzeniem\nskan: „Life signs: ???”", (2.6, -2.4, 0.25), 0.15)
    put(mimic_true(0.2), (6.4, 0.4, 0), -0.3)
    label("Mimic bez przebrania\n(faza 2, reaktor)", (6.4, -2.4, 0.25), 0.15)
    for kind in ("day", "ark"):
        if kind == "day":
            al.mood("day")
        else:
            dark_mood((0.01, 0.014, 0.02), 0.08)
            lamp("ArkCyan", "POINT", (1.5, -3.0, 3.5), 900.0, (0.45, 0.9, 1.0), 2.0)
            lamp("ArkWarm", "POINT", (7.5, 2.5, 2.0), 700.0, (1.0, 0.55, 0.25), 1.5)
        shot("peaks_stage3_2_mimic_%s.png" % kind, (2.2, -12.5, 2.6), (2.2, 0, 1.5), 32, res=(2000, 1000))
    wipe()
    bpy.data.objects.remove(g, do_unlink=True)


def sheet_hjaltar():
    g = ps.snow_ground()
    g.scale = (3.0, 3.0, 1.0)
    al.farmer((-3.0, -8.0, 0), 0.4)
    label("Farmer", (-3.0, -9.6, 0.3), 0.6)
    put(hjaltar("crawl"), (0, 0, 0), 0.0)
    label("Hjaltar, the Glacier Wyrm (ok. 30 m)", (6.0, -9.6, 0.3), 0.8)
    for kind in ("day", "night"):
        al.mood(kind)
        shot("peaks_stage3_3_hjaltar_%s.png" % kind, (-6.0, -36.0, 11.0), (1.0, 0.0, 2.0), 30, res=(2400, 1100))
    wipe()
    put(hjaltar("fly", 0.3), (0.0, 0.0, 12.0), 0.25)
    al.farmer((4.0, -6.0, 0), 0.4)
    cam = (-16.0, -34.0, 34.0)
    face_label("faza 3: lot nad lodowcem, kolce i błona rozłożone w wstęgi", (0.0, 0.0, 19.5), 1.0, cam)
    face_label("Farmer", (4.0, -6.0, 2.6), 0.6, cam)
    al.mood("day")
    shot("peaks_stage3_3_hjaltar_flight.png", cam, (0.0, 0.0, 7.0), 30, res=(2200, 1200))
    wipe()
    put(hjaltar("inhale"), (0, 0, 0), 0.0)
    al.farmer((10.0, -6.0, 0), 2.4)
    face_label("wdech: paszcza otwarta = słaby punkt ×2,5", (16.0, 0.0, 8.6), 0.55, (26.0, -16.0, 7.0))
    al.mood("day")
    shot("peaks_stage3_3_hjaltar_head.png", (26.0, -16.0, 7.0), (14.0, 0.0, 5.0), 30, res=(2000, 1100))
    wipe()
    bpy.data.objects.remove(g, do_unlink=True)


def sheet_items():
    g = ps.snow_ground()
    al.farmer((-1.4, 0.6, 0), 0.4)
    label("Farmer", (-1.4, -1.0, 0.22), 0.11)
    rows = [("Cryo Rifle\n(projekt od Mimika)", cryo_rifle, -0.2, 0.0, -0.55), ("Ark Alloy\n(z Arki)", ark_alloy, 1.15, 0.0, -0.3),
            ("Ark Log\n(dziennik, tekst autora)", ark_log, 2.1, 0.0, 0.3), ("Cryo Pylon\n(budowla w bazie)", cryo_pylon, 3.4, 0.0, 0.0),
            ("Hjaltar's Tusk\n(trofeum)", hjaltar_tusk, 4.9, 0.0, -0.4)]
    for text, make, x, z, yaw in rows:
        objs = put(make(), (x, 0, z), yaw)
        if make is cryo_rifle:
            for o in objs:
                o.location.z -= 0.2
        label(text, (x + (0.3 if make is cryo_rifle else 0.0), -1.0, 0.22), 0.11)
    for kind in ("day", "night"):
        al.mood(kind)
        shot("peaks_stage3_4_items_%s.png" % kind, (1.8, -8.8, 2.2), (1.8, 0, 0.7), 36, res=(1800, 900))
    wipe()
    bpy.data.objects.remove(g, do_unlink=True)


# ------------------------------------------------------------------ kadry miejsc

def crack_line(d, pts, rng, mat="PkGlowIce", r=0.07, branches=10, height=None):
    """Świecące pęknięcie lodowca z odgałęzieniami (zapowiedź otwarcia szczeliny)."""
    tube(d, pts, [r] * len(pts), mat, seg=5)
    for k in range(branches):
        q = pts[rng.randint(1, len(pts) - 2)]
        a = rng.uniform(0, math.tau)
        br = [q]
        for j in range(3):
            a += rng.uniform(-0.5, 0.5)
            nq = br[-1] + Vector((math.cos(a), math.sin(a), 0)) * rng.uniform(0.6, 1.4)
            if height:
                nq.z = height(nq.x, nq.y) + 0.05
            br.append(nq)
        tube(d, br, [r * 0.6, r * 0.45, r * 0.3, r * 0.1], mat, seg=4)


def place_glacier():
    """Kadr: lodowiec etapu 3. Trzeszczy: świecące pęknięcie zapowiada nową szczelinę, obok szczelina właśnie otwarta
    (lecą bryły lodu), nad nią Rimeweaver rozpiął sieć, w polu seraków jeden się przewraca (cień na lodzie), wytopiony
    otwór tunelu z parą, Thawborer pod lodem (pomarańczowy blask), a przez czysty lód widać coś ogromnego."""
    rng = random.Random(101)
    WIN = (-14.0, -3.0, 9.5, 4.6)  # okno czystego lodu nad wnęką z Hjaltarem
    CX = 10.0  # oś otwartej szczeliny

    def in_win(x, y):
        return ((x - WIN[0]) / WIN[2]) ** 2 + ((y - WIN[1]) / WIN[3]) ** 2

    def base_h(x, y):
        z = 0.06 * x + 7.0 * smooth01((abs(y) - 16.0) / 7.0) + 0.15 * math.sin(y * 0.9 + 3.0 * pnoise(Vector((x * 0.05, y * 0.05, 1))))
        return z + 0.3 * pnoise(Vector((x * 0.12, y * 0.12, 0)))

    def crev_x(y):
        return CX + 0.6 * math.sin(y * 0.4)

    def h(x, y):
        z = base_h(x, y)
        dx = x - crev_x(y)
        if abs(dx) < 1.7 and abs(y) < 15.0:
            z -= 4.2 * (1.0 - (dx / 1.7) ** 6) * smooth01((15.0 - abs(y)) / 1.5)
        dt = math.hypot(x + 12.0, y - 9.0)  # otwór tunelu
        if dt < 2.3:
            z -= 3.0 * (1.0 - (dt / 2.3) ** 4)
        if in_win(x, y) < 1.0:
            z -= 3.0 * smooth01((1.0 - in_win(x, y)) * 1.6)
        return z

    def col(u, v, p):
        if abs(p.y) > 16.5 and p.z > base_h(p.x, 15.0) + 0.8:  # morena w śniegu (płynne przejście)
            k = smooth01((pnoise(p * 0.25 + Vector((3, 0, 0))) + 0.05) / 0.35)
            rock = (0.36 + 0.06 * pnoise(p), 0.37, 0.42)
            snow = (0.88, 0.91, 0.98)
            return (*[rock[i] * (1 - k) + snow[i] * k for i in range(3)], 0.0)
        flow = math.sin(p.y * 0.8 + 2.0 * pnoise(p * 0.05))
        c = (0.84, 0.9, 0.98) if flow > -0.3 else (0.68, 0.8, 0.95)
        if p.z < base_h(p.x, p.y) - 0.8:
            c = (0.1, 0.2, 0.42) if pnoise(p * 0.5) > 0 else (0.16, 0.3, 0.55)  # wnętrze szczelin i wnęki
        return (*c, 0.0)
    terrain_patch("Glacier", 70, 230, h, mat="AlBody", color=col, x0=2.0)
    cam = (-30.0, -33.0, 17.0)
    d = Builder([])
    line = []  # świecące pęknięcie: tu zaraz otworzy się szczelina
    for k in range(15):
        y = -13.0 + k * 1.86
        x = 1.5 + 0.8 * math.sin(k * 1.7) + 0.4 * rng.uniform(-1, 1)
        line.append(Vector((x, y, h(x, y) + 0.05)))
    crack_line(d, line, rng, height=h, branches=12)
    for k in range(26):  # otwarta szczelina: nawisy na brzegach, lecące bryły i pył
        y = rng.uniform(-14.0, 14.0)
        for sd in (-1, 1):
            x = crev_x(y) + sd * 1.8
            sk.lsphere(d, Vector((x, y, base_h(x, y) + 0.05)), rng.uniform(0.3, 0.7), "PkSnow", scale=(1.0, 1.4, 0.5), seg=8)
    for k in range(16):
        y = rng.uniform(-11.0, 11.0)
        x = crev_x(y) + rng.uniform(-0.8, 0.8)
        sk.lsphere(d, Vector((x, y, base_h(x, y) - rng.uniform(0.3, 2.5))), rng.uniform(0.2, 0.55), "PkIce", seg=7,
                   deform=rock_deform(k, 0.3), color=C(*ICE_A))
    for k in range(6):
        y = rng.uniform(-12.0, -2.0)
        sk.lsphere(d, Vector((crev_x(y) + rng.uniform(-2.0, 2.0), y, base_h(CX, y) + rng.uniform(0.6, 2.2))), rng.uniform(0.7, 1.4), "PkSteam", seg=8)
    finish(d, "GlacierDetail")
    lb = Builder([])  # sieć Rimeweavera nad otwartą szczeliną
    xa, xb = CX - 2.0, CX + 2.4
    lattice(lb, Vector((xa, 3.0, base_h(xa, 3.0) + 0.1)), Vector((xa, 7.5, base_h(xa, 7.5) + 0.1)),
            Vector((xb, 3.0, base_h(xb, 3.0) + 0.1)), Vector((xb, 7.5, base_h(xb, 7.5) + 0.1)), rng, sag=0.6, n=10)
    finish(lb, "Lattice")
    put(rimeweaver("float", 0.1), (CX + 0.6, 9.5, base_h(CX, 9.5) + 0.6), 0.6)
    sb = Builder([])  # pole seraków, jeden się przewraca
    for x, y in ((17.0, 4.0), (19.5, -1.0), (22.0, 8.0), (24.5, 2.0), (28.5, -6.0), (27.5, 10.5), (16.5, 11.0), (29.0, 2.0)):
        x += rng.uniform(-0.8, 0.8)
        serac(sb, Vector((x, y, base_h(x, y) - 0.3)), rng.uniform(1.3, 2.0), rng.uniform(4.0, 7.0), rng)
    finish(sb, "Seracs")
    tb = Builder([])
    serac(tb, Vector((0, 0, 0)), 1.8, 7.0, rng)
    to = finish(tb, "ToppleSerac")
    x0, y0 = 25.0, -9.5
    to.location = (x0, y0, base_h(x0, y0) - 0.3)
    to.rotation_euler = (0.0, -0.55, 0.0)
    shb = Builder([])  # cień: tu upadnie
    shb.grid(lambda u, v: Vector((x0 - 1.0 - 7.0 * u, y0 + (v - 0.5) * 3.2, base_h(x0 - 1.0 - 7.0 * u, y0 + (v - 0.5) * 3.2) + 0.04)), 16, 3,
             "AlBody", color=C(0.3, 0.42, 0.6))
    edge = [(x0 - 1.0, y0 - 1.6), (x0 - 1.0, y0 + 1.6), (x0 - 8.0, y0 + 1.6), (x0 - 8.0, y0 - 1.6), (x0 - 1.0, y0 - 1.6)]
    tube(shb, [Vector((x, y, base_h(x, y) + 0.08)) for x, y in edge], [0.06] * 5, "PkGlowIce", seg=4)
    finish(shb, "ToppleShadow")
    ob = Builder([])  # otwór tunelu: szklisty brzeg, para, ciepły blask w głębi
    torus(ob, Vector((-12.0, 9.0, base_h(-12.0, 9.0) + 0.1)), X, Y, Z, 2.5, 0.35, "PkIce", nu=40, nv=8, color=C(0.76, 0.9, 1.0))
    sk.lsphere(ob, Vector((-12.0, 9.0, h(-12.0, 9.0) + 0.2)), 0.9, "PkGlowOrange", scale=(1, 1, 0.3), seg=12)
    for k in range(6):
        sk.lsphere(ob, Vector((-12.0 + rng.uniform(-1, 1), 9.0 + rng.uniform(-1, 1), base_h(-12.0, 9.0) + 0.6 + 0.6 * k)), 0.45 + 0.13 * k,
                   "PkSteam", seg=8)
    finish(ob, "TunnelMouth")
    put(thawborer("under"), (-2.0, -8.5, h(-2.0, -8.5)), 0.5)
    wb = Builder([])  # okno czystego lodu nad Hjaltarem

    def win(u, v):
        a = v * math.tau
        rr = u * 1.02
        x = WIN[0] + math.cos(a) * rr * WIN[2]
        y = WIN[1] + math.sin(a) * rr * WIN[3]
        return Vector((x, y, base_h(x, y) + 0.04))
    wb.grid(win, 10, 48, "PkClearIce", color=C(0.55, 0.8, 1.0))
    for k in range(40):  # pęcherzyki i rysy w czystym lodzie
        a = rng.uniform(0, math.tau)
        rr = math.sqrt(rng.random()) * 0.95
        x, y = WIN[0] + math.cos(a) * rr * WIN[2], WIN[1] + math.sin(a) * rr * WIN[3]
        sk.lsphere(wb, Vector((x, y, base_h(x, y) + 0.06)), rng.uniform(0.03, 0.08), "PkSnow", seg=5)
    finish(wb, "ClearIce")
    for o in put(hjaltar("crawl"), (WIN[0] + 0.5, WIN[1], base_h(WIN[0], WIN[1]) - 2.15), 0.12):
        o.scale = (0.55, 0.55, 0.55)
    lamp("UnderIce", "POINT", (WIN[0], WIN[1] - 2.0, base_h(WIN[0], WIN[1]) + 2.0), 3000.0, (0.7, 0.9, 1.0), 4.0)
    al.farmer((-5.0, -13.5, h(-5.0, -13.5)), 0.9)
    for text, pos, size in (("lodowiec trzeszczy: pęknięcie świeci 4 s,\npotem otwiera się szczelina", (1.5, -1.0, 3.6), 0.6),
                            ("nowa szczelina", (CX, -12.5, 2.0), 0.6), ("Rimeweaver przerzucił sieć:\nmożna przejść, ale lepi się", (CX, 6.0, 5.2), 0.5),
                            ("serak się przewraca:\ncień pokazuje, gdzie upadnie", (22.0, -11.0, 9.0), 0.55),
                            ("wytopiony otwór tunelu", (-12.0, 9.0, 4.6), 0.55), ("Thawborer pod lodem", (-2.0, -8.5, 2.6), 0.55),
                            ("przez czysty lód: coś ogromnego\n(Hjaltar przepływa, nie prowadzi do areny)", (-14.0, -3.0, 3.4), 0.6)):
        face_label(text, pos, size, cam)
    al.mood("day")
    shot("peaks_stage3_5a_glacier.png", cam, (2.0, 0.0, 0.0), 28, res=(2100, 1150))


def place_tunnel():
    """Kadr: tunel w lodowcu. Ściany z niebieskiego lodu przepuszczają światło, w lodzie zamarznięte kamienie, kości
    i świecące żyły Frost Core, z sufitu sople; z podłogi wyskakuje Thawborer; w głębi coś nadchodzi (błękitny blask,
    sypie się szron), z boku wnęka, w której da się przeczekać."""
    rng = random.Random(103)
    LEN = 44.0

    def axis(u):
        return Vector((3.0 * math.sin(u * 2.2), LEN * u, 0.0))

    def shell(scale, color, name):
        b = Builder([])

        def pos(u, v):
            a = v * math.tau
            c = axis(u)
            nz = 1.0 + 0.08 * pnoise(Vector((u * 30.0, a * 2.0, scale * 3.0)))
            z = 1.9 + math.sin(a) * 3.1 * scale * nz
            return Vector((c.x + math.cos(a) * 3.5 * scale * nz, c.y, max(z, 0.02)))
        b.grid(pos, 110, 40, "PkIce", color=color, flip=True)
        return finish(b, name)
    shell(1.0, ice_col(0.45, deep=True), "TunnelIn")
    shell(1.35, C(0.3, 0.5, 0.8), "TunnelOut")
    fb = Builder([])
    fb.grid(lambda u, v: axis(u) + Vector(((v - 0.5) * 6.6, 0, 0.04 + abs(v - 0.5) ** 2 + 0.05 * pnoise(axis(u) * 0.5 + Vector((v * 3, 0, 0))))),
            110, 12, "PkSnow", color=lambda u, v, p: (*((0.9, 0.93, 1.0) if pnoise(p * 0.6) > -0.2 else (0.7, 0.82, 0.96)), 0.0))
    finish(fb, "TunnelFloor")
    d = Builder([])
    for k in range(30):  # zamarznięte w ścianach: kamienie, kości, żyły Frost Core
        u = rng.uniform(0.05, 0.95)
        a = rng.choice([rng.uniform(-0.2, 1.2), rng.uniform(1.9, 3.3)])
        c = axis(u)
        q = Vector((c.x + math.cos(a) * 3.9, c.y, 1.9 + math.sin(a) * 3.45))
        if k % 3 == 0:
            sk.lsphere(d, q, rng.uniform(0.4, 0.9), "PkRock", seg=10, deform=rock_deform(k, 0.3), color=C(*ROCK))
        elif k % 3 == 1:
            for j in range(4):  # żebra obcej kości
                base = q + Vector((0, 0.4 * j, 0))
                tube(d, [base, base + Vector((math.cos(a) * -0.5, 0.2, 0.9)), base + Vector((math.cos(a) * -1.0, 0.5, 1.4))],
                     [0.09, 0.07, 0.03], "AlShell", seg=6, color=C(0.86, 0.84, 0.78))
        else:
            vein = [q + Vector((0.15 * math.sin(j), 0.8 * j, 0.3 * math.cos(j * 1.3))) for j in range(6)]
            tube(d, vein, [0.08] * 6, "PkGlowIce", seg=5)
            for vq in vein[::2]:
                inward = (Vector((c.x, vq.y, 1.9)) - vq).normalized()
                spikes(d, vq, inward, 3, 0.35, 0.05, rng, mat="PkGlowIce", spread=0.5)
    for k in range(60):  # sople
        u = rng.uniform(0.0, 1.0)
        c = axis(u)
        a = math.pi / 2 + rng.uniform(-0.9, 0.9)
        q = Vector((c.x + math.cos(a) * 3.3, c.y, 1.9 + math.sin(a) * 2.95))
        sk.cone(d, q + Z * 0.2, q - Z * rng.uniform(0.3, 1.4), rng.uniform(0.06, 0.16), "PkIce", color=C(0.82, 0.94, 1.0), seg=5)
    nich = axis(0.33)  # wnęka po prawej
    torus(d, Vector((nich.x + 3.25, nich.y, 1.4)), Y, Z, X, 1.4, 0.25, "PkIce", nu=30, nv=6, color=C(0.8, 0.93, 1.0))
    sk.lsphere(d, Vector((nich.x + 3.45, nich.y, 1.4)), 1.35, "AlBody", scale=(0.05, 1, 1), seg=16, color=C(0.06, 0.12, 0.24))
    far = axis(0.93)  # w głębi coś nadchodzi
    sk.lsphere(d, far + Z * 1.9, 2.8, "PkGlowIce", scale=(1.0, 0.08, 0.9), seg=24)
    for k in range(80):
        c = axis(rng.uniform(0.55, 0.92))
        sk.lsphere(d, Vector((c.x + rng.uniform(-3, 3), c.y, rng.uniform(0.3, 4.5))), rng.uniform(0.02, 0.05), "PkSnow", seg=5)
    finish(d, "TunnelDetail")
    tb_pos = axis(0.47)
    put(thawborer("emerge", 0.1), (tb_pos.x - 0.6, tb_pos.y, 0.06), -math.pi / 2 - 0.3)
    fa = axis(0.15)
    al.farmer((fa.x + 0.6, fa.y, 0.05), math.pi + 0.1)
    lamp("TunnelFill", "POINT", (axis(0.25).x, axis(0.25).y, 3.5), 600.0, (0.6, 0.85, 1.0), 2.0)
    lamp("TunnelFill2", "POINT", (axis(0.55).x, axis(0.55).y, 3.5), 400.0, (0.6, 0.85, 1.0), 2.0)
    lamp("WyrmGlow", "POINT", (far.x, far.y - 2.0, 2.0), 7000.0, (0.4, 0.85, 1.0), 3.0)
    cam = (axis(0.04).x - 1.0, axis(0.04).y, 2.3)
    for text, pos, size in (("wnęka: tu przeczekasz", (nich.x + 2.2, nich.y, 3.4), 0.35), ("Thawborer wyskakuje z podłogi", (tb_pos.x, tb_pos.y, 4.9), 0.4),
                            ("w głębi drży lód: coś nadchodzi", (far.x, far.y - 4.0, 4.6), 0.5),
                            ("żyły Frost Core w ścianach", (axis(0.22).x - 2.4, axis(0.22).y, 3.6), 0.3)):
        face_label(text, pos, size, cam)
    al.mood("day")
    world((0.25, 0.42, 0.7), 0.5)
    bpy.data.lights["Key"].energy = 1.0
    bpy.data.lights["Rim"].energy = 0.3
    shot("peaks_stage3_5b_tunnel.png", cam, (axis(0.5).x, axis(0.5).y, 1.7), 22, res=(2000, 1100))


ARK_PROF = [(0.0, 0.55), (0.06, 0.8), (0.4, 1.0), (0.75, 0.93), (0.93, 0.55), (1.0, 0.02)]


def ark_hull_matrix():
    return Matrix.Translation(Vector((2.0, 22.0, 8.0))) @ Matrix.Rotation(-0.3, 4, "Z") @ Matrix.Rotation(0.3, 4, "Y")


def ark_local(u, a, out=1.0):
    f = prof(u, ARK_PROF)
    z = math.sin(a) * 6.5 * f * out + 1.4 * f * max(0.0, math.sin(a)) ** 10
    return Vector((-36.0 + 72.0 * u, math.cos(a) * 9.0 * f * out, z))


def place_ark():
    """Kadr: Arka w Lodowcu. Wielki statek obcych wbity dziobem w lodowiec, rufa w górze: poszycie z długich
    nakładających się płyt z patyną, żebra, płetwa grzbietowa, dwie pary połamanych skrzydeł bocznych, rufa rozchylona jak
    kwiat z pięciu płatów, rzędy okien (część świeci, część zgasła), wszędzie sople i zaspy; w burcie wyrwa z wygiętymi
    blachami, z której bije ciepły blask reaktorów i wypływa mgła."""
    rng = random.Random(107)

    def h(x, y):
        return 0.16 * y + 2.5 * pnoise(Vector((x * 0.03, y * 0.03, 2))) + 0.25 * pnoise(Vector((x * 0.2, y * 0.2, 0)))

    def ground_col(u, v, p):
        k = smooth01((pnoise(p * 0.12) + 0.25) / 0.4)
        a, b_ = (0.68, 0.8, 0.95), (0.88, 0.92, 0.99)
        return (*[a[i] * (1 - k) + b_[i] * k for i in range(3)], 0.0)
    terrain_patch("ArkGround", 130, 200, h, mat="AlBody", y0=10.0, color=ground_col)
    M = ark_hull_matrix()
    R = M.to_3x3()

    def W(p):
        return M @ p

    def nrm_at(u, a):
        return (R @ (ark_local(u, a, 1.1) - ark_local(u, a, 1.0))).normalized()
    b = Builder([])

    def hull_col(u, v, p):
        c = HULL if pnoise(p * 0.25) > -0.1 else PATINA
        if (u * 30) % 1.0 < 0.05:
            c = (0.14, 0.17, 0.18)
        return (*c, 0.0)
    b.grid(lambda u, v: W(ark_local(u, v * math.tau)), 120, 48, "PkHull", color=hull_col)
    finish(b, "ArkHull")
    d = Builder([])

    def plate_col(uu, vv, pp):
        return (*(HULL_EDGE if pnoise(pp * 0.8) > 0.35 else (HULL if pnoise(pp * 0.3) > -0.2 else PATINA)), 0.0)
    for j in range(9):  # panele poszycia (prostokątne blachy ze szczelinami, strona do kamery i grzbiet)
        a0 = math.radians(58 + j * 17)
        a1 = a0 + math.radians(16)
        u = 0.03 + (0.012 if j % 2 else 0.0)
        while u < 0.95:
            du = rng.uniform(0.035, 0.07)
            u0, u1 = u, min(u + du, 0.97)
            lift = rng.uniform(1.008, 1.02)
            glow = rng.random() < 0.08

            def panel(uu, vv, u0=u0, u1=u1, a0=a0, a1=a1, lift=lift):
                return W(ark_local(u0 + (u1 - u0) * uu, a0 + (a1 - a0) * vv, lift))

            def panel_col(uu, vv, pp, glow=glow):
                if uu < 0.06 or uu > 0.94 or vv < 0.08 or vv > 0.92:
                    return (*HULL_EDGE, 0.0)
                return (*(PATINA if pnoise(pp * 0.35) > 0.15 else HULL), 0.0)
            d.grid(panel, 4, 3, "PkHull", color=panel_col)
            if glow:
                tube(d, [panel(t_, 0.5) for t_ in (0.1, 0.5, 0.9)], [0.07] * 3, "PkGlowCyan", seg=4)
            u = u1 + 0.004
    for i in range(6):  # żebra
        u = 0.12 + i * 0.14
        tube(d, [W(ark_local(u, math.radians(55 + 20 * k), 1.035)) for k in range(10)], [0.22] * 10, "PkHull", seg=8, color=C(*HULL_EDGE))
    for wa in (math.radians(150), math.radians(165)):  # okna
        for i in range(24):
            u = 0.12 + i * 0.034
            p = W(ark_local(u, wa, 1.02))
            nrm = nrm_at(u, wa)
            t_, s_ = basis(nrm, R @ X)[:2]
            sk.lsphere(d, p, 0.5, "PkGlowCyan" if rng.random() < 0.55 else "PkGlowDim", rot=Matrix((t_, s_, nrm)).transposed(),
                       scale=(1.0, 0.8, 0.15), seg=12)
            torus(d, p, t_, s_, nrm, 0.58, 0.1, "PkHull", nu=20, nv=5, color=C(*HULL_EDGE))
    for i in range(7):  # pas okien mostka z przodu
        u = 0.66 + i * 0.022
        p = W(ark_local(u, math.radians(125), 1.02))
        nrm = nrm_at(u, math.radians(125))
        t_, s_ = basis(nrm, R @ X)[:2]
        sk.lsphere(d, p, 0.9, "PkGlowCyan", rot=Matrix((t_, s_, nrm)).transposed(), scale=(1.2, 0.5, 0.12), seg=12)

    def fin(u, v):  # płetwa grzbietowa
        uu = 0.12 + 0.4 * u
        base = ark_local(uu, math.pi / 2, 0.98)
        hgt = 7.5 * math.sin(math.pi * u) ** 0.8 * (1.0 - 0.35 * u)
        return W(base + Vector((-2.5 * v * v, 0, hgt * v)))
    d.grid(fin, 24, 8, "PkHull", color=lambda u, v, p: (*(HULL_EDGE if (u * 12) % 1.0 < 0.12 else HULL), 0.0))
    for k in range(13):  # żebra płetwy i sople
        u = k / 12
        tube(d, [fin(u, vv) for vv in (0.0, 0.5, 1.0)], [0.18, 0.12, 0.04], "PkHull", seg=6, color=C(*HULL_EDGE))
        q = fin(u, 0.95)
        sk.cone(d, q, q - Z * rng.uniform(0.5, 1.6), 0.12, "PkIce", color=C(0.8, 0.93, 1.0), seg=5)
        sk.lsphere(d, fin(u, 1.0), 0.45, "PkSnow", scale=(1.4, 1.0, 0.4), seg=8)
    for k, (u, a, L, broken) in enumerate(((0.3, math.radians(185), 13.0, False), (0.55, math.radians(190), 9.0, True))):  # skrzydła boczne
        root = ark_local(u, a, 0.95)
        out = Vector((-0.3, -1.0, 0.3)).normalized()

        def wing(uu, vv, root=root, out=out, L=L, broken=broken):
            span = L * (0.55 if broken else 1.0)
            p = root + out * span * uu + Vector((-4.0 * vv * (1.0 - 0.6 * uu), 0, 0.6 * vv)) + Vector((-2.5 * uu * uu, 0, -1.0 * uu * uu))
            if broken and uu > 0.85:
                p += Vector((0, 0, -1.5 * (uu - 0.85)))  # odłamany koniec
            return W(p)
        d.grid(wing, 16, 4, "PkHull", color=lambda u_, v_, p: (*(HULL_EDGE if v_ < 0.15 else (PATINA if pnoise(p * 0.4) > 0 else HULL)), 0.0))
        for j in range(8):
            q = wing(j / 7, 0.0)
            sk.cone(d, q, q - Z * rng.uniform(0.6, 2.0), 0.14, "PkIce", color=C(0.8, 0.93, 1.0), seg=5)
        sk.lsphere(d, wing(1.0, 0.5), 0.35, "PkGlowDim" if broken else "PkGlowCyan", seg=8)
        if broken:
            for j in range(6):
                q = wing(1.0, j / 5)
                sk.cone(d, q, q + R @ Vector((-0.2, -rng.uniform(0.4, 1.0), rng.uniform(-0.3, 0.3))), 0.12, "PkHull", color=C(*HULL_EDGE), seg=4)
    tail = ark_local(0.0, 0.0)  # rufa: pięć rozchylonych płatów
    for k in range(5):
        a = k / 5 * math.tau + 0.3
        rad = Vector((0, math.cos(a), math.sin(a) * 0.72))
        base = Vector((-35.0, 0, 0)) + rad * 4.6
        petal = [base, base + Vector((-3.0, 0, 0)) + rad * 1.4, base + Vector((-6.0, 0, 0)) + rad * 3.2, base + Vector((-7.5, 0, 0)) + rad * 5.0]
        tube(d, [W(p) for p in petal], [1.1, 0.9, 0.6, 0.1], "PkHull", seg=10, color=bands(HULL, HULL_EDGE, 5))
        tube(d, [W(p - rad * 0.5) for p in petal[:3]], [0.08, 0.08, 0.05], "PkGlowDim", seg=4)
        for j in range(4):
            q = W(petal[1].lerp(petal[3], j / 3))
            sk.cone(d, q, q - Z * rng.uniform(0.5, 1.5), 0.12, "PkIce", color=C(0.8, 0.93, 1.0), seg=5)
    sk.lsphere(d, W(tail + Vector((-1.0, 0, 0))), 3.6, "PkGlowDim", scale=(0.3, 1.0, 0.75), seg=16)
    for i in range(36):  # zaspy na grzbiecie i sople spod płyt
        u = rng.uniform(0.1, 0.9)
        sk.lsphere(d, W(ark_local(u, math.pi / 2 + rng.uniform(-0.5, 0.5), 1.02)), rng.uniform(0.8, 1.8), "PkSnow", scale=(1.6, 1.2, 0.35), seg=10)
        q = W(ark_local(u, math.radians(rng.uniform(170, 200)), 1.03))
        sk.cone(d, q, q - Z * rng.uniform(0.6, 2.2), 0.15, "PkIce", color=C(0.8, 0.93, 1.0), seg=5)
    bu, ba = 0.42, math.radians(183)  # wyrwa w burcie
    bc = W(ark_local(bu, ba, 1.0))
    bn = nrm_at(bu, ba)
    t_, s_ = basis(bn, Z)[:2]
    lathe(d, [(3.4, 0.3), (2.8, -0.8), (1.7, -2.0), (0.0, -2.6)], "AlBody", axis_matrix(bc, bn), seg=24, color=C(0.03, 0.03, 0.035))
    sk.lsphere(d, bc - bn * 2.0, 1.1, "PkGlowOrange", seg=12)
    for k in range(16):  # wygięte blachy wokół wyrwy
        a = k / 16 * math.tau
        out = t_ * math.cos(a) * 1.3 + s_ * math.sin(a)
        plate(d, bc + out * 3.0 + bn * 0.4, (out + bn * 0.8).normalized(), (bn - out * 0.5).normalized(), rng.uniform(1.2, 2.4), 0.8, 0.06, 0.45,
              0.1, "PkHull", C(*HULL_EDGE))
    for k in range(7):
        sk.lsphere(d, bc + bn * (2.0 + 1.0 * k) + Z * (0.7 * k + 1.5) + t_ * rng.uniform(-1, 1), 0.35 + 0.12 * k, "PkSteam", seg=8)
    for k in range(90):  # lód obejmujący kadłub przy ziemi
        u = rng.uniform(0.35, 1.0)
        q = W(ark_local(u, math.radians(rng.uniform(150, 330)), 1.0))
        if q.z < h(q.x, q.y) + 2.0:
            sk.lsphere(d, q, rng.uniform(1.2, 3.0), "PkIce", seg=9, deform=rock_deform(k, 0.25, 0.6), color=ice_col(0.4))
    finish(d, "ArkDetail")
    lamp("Breach", "POINT", tuple(bc - bn * 1.2), 8000.0, (1.0, 0.55, 0.25), 2.0)
    fp_ = bc + bn * 7.0
    al.farmer((fp_.x, fp_.y, h(fp_.x, fp_.y)), 0.9)
    cam = (-40.0, -30.0, 14.0)
    for text, pos, size in (("Arka w Lodowcu (ok. 70 m)", (-6.0, 22.0, 27.0), 1.4),
                            ("wyrwa: wejście,\nw środku ciepło reaktorów", tuple(bc + bn * 4.0 + Z * 4.5), 0.9),
                            ("okna migają, część zgasła", tuple(W(ark_local(0.3, math.radians(150), 1.0)) + bn * 3.0 + Z * 3.0), 0.8)):
        face_label(text, pos, size, cam)
    al.mood("day")
    shot("peaks_stage3_5c_ark.png", cam, (0.0, 16.0, 8.0), 24, res=(2100, 1150))


CORR = [(-1.6, 0.0), (1.6, 0.0), (2.2, 0.6), (2.2, 2.4), (1.4, 3.4), (-1.4, 3.4), (-2.2, 2.4), (-2.2, 0.6), (-1.6, 0.0)]


def corr_at(v):
    segs = len(CORR) - 1
    f = v * segs
    i = min(int(f), segs - 1)
    a, b = CORR[i], CORR[i + 1]
    k = f - i
    return a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k


def place_corridor():
    """Kadr: korytarz Arki. Żebrowane ściany z ciemnego metalu w szronie, krata w podłodze, pasy świecących znaków
    (część zgasła), lampy w suficie (jedna mruga), mgła przy podłodze. W głębi trzy skorupy-koloniści; skaner farmera
    pokazuje, w której jest rdzeń."""
    rng = random.Random(109)
    LEN = 30.0
    b = Builder([])

    def wall_col(u, v, p):
        c = INNER
        if (p.y % 1.5) < 0.06 or abs((v * 8) % 1.0) < 0.03:
            c = (0.08, 0.09, 0.1)
        k = smooth01((pnoise(p * 0.9) + (0.25 if p.z > 2.8 else 0.0) - 0.15) / 0.3)  # szron, płynnie
        frost = (0.72, 0.8, 0.88)
        return (*[c[i] * (1 - k) + frost[i] * k for i in range(3)], 0.0)
    b.grid(lambda u, v: Vector((corr_at(v)[0], u * LEN, corr_at(v)[1])), 300, 96, "PkMetalDark", color=wall_col, flip=True)
    finish(b, "Corridor")
    cap = Builder([])
    cap.grid(lambda u, v: Vector((corr_at(v)[0] * u, LEN, corr_at(v)[1] * u + 1.7 * (1 - u))), 4, 64, "PkMetalDark", color=C(0.1, 0.11, 0.12))
    finish(cap, "CorridorEnd")
    d = Builder([])
    for k in range(7):  # krata
        x = -1.35 + k * 0.45
        tube(d, [Vector((x, 0, 0.08)), Vector((x, LEN, 0.08))], [0.035, 0.035], "PkMetal", seg=5, color=C(*RIB))
    for k in range(int(LEN / 0.6)):
        tube(d, [Vector((-1.5, k * 0.6, 0.1)), Vector((1.5, k * 0.6, 0.1))], [0.025, 0.025], "PkMetal", seg=4, color=C(*RIB))
    for k in range(int(LEN / 2.0) + 1):  # żebra
        y = k * 2.0
        tube(d, [Vector((x * 0.95, y, z * 0.97 + 0.05)) for x, z in CORR], [0.11] * len(CORR), "PkMetal", seg=6, color=C(*RIB))
        for x, z in CORR[3:7]:
            spikes(d, Vector((x * 0.93, y, z * 0.95)), Vector((-x, 0, -1)).normalized(), 3, 0.2, 0.03, rng, color=C(0.85, 0.94, 1.0))
        for j in range(3):
            q = Vector((rng.uniform(-1.3, 1.3), y + rng.uniform(-0.1, 0.1), 3.3))
            sk.cone(d, q, q - Z * rng.uniform(0.2, 0.6), 0.04, "PkIce", color=C(0.85, 0.95, 1.0), seg=5)
    for sd in (-1, 1):  # pasy znaków
        y = 0.4
        while y < LEN - 1:
            L = rng.uniform(0.8, 2.2)
            mat = "PkGlowCyan" if rng.random() < 0.65 else "PkGlowDim"
            tube(d, [Vector((2.15 * sd, y, 1.55)), Vector((2.15 * sd, y + L, 1.55))], [0.03, 0.03], mat, seg=4)
            for j in range(int(L / 0.3)):
                tube(d, [Vector((2.15 * sd, y + 0.3 * j, 1.65)), Vector((2.15 * sd, y + 0.3 * j + 0.12, 1.72))], [0.012, 0.012], mat, seg=3)
            y += L + rng.uniform(0.4, 1.2)
    for k in range(7):  # lampy w suficie
        sk.lsphere(d, Vector((0, 2.0 + k * 4.0, 3.36)), 0.35, "PkGlowDim" if k == 3 else "PkGlowCyan", scale=(1.4, 0.6, 0.12), seg=12)
    for k in range(26):  # mgła przy podłodze
        sk.lsphere(d, Vector((rng.uniform(-1.4, 1.4), rng.uniform(5.0, LEN - 1.0), rng.uniform(0.1, 0.3))), rng.uniform(0.7, 1.1),
                   "PkHaze", scale=(1.6, 1.6, 0.25), seg=12, color=C(0.75, 0.85, 0.95))
    finish(d, "CorridorDetail")
    shell_figure((-0.9, 9.0, 0.1), 0.15)
    shell_figure((0.4, 13.5, 0.1), -0.1, core=True, lean=0.07)
    shell_figure((-0.3, 19.5, 0.1), 0.05)
    al.farmer((1.05, 2.6, 0.1), math.pi + 0.15)
    scan = Builder([])
    src, dst = Vector((1.0, 3.1, 1.25)), Vector((0.4, 13.5, 1.15))
    lathe(scan, [(0.0, 0.0), (0.35, (dst - src).length * 0.5), (0.7, (dst - src).length)], "PkScan", axis_matrix(src, dst - src), seg=24)
    finish(scan, "ScanCone")
    for k, y in enumerate((4.0, 12.0, 20.0, 26.0)):
        lamp("CorrLamp%d" % k, "POINT", (0.0, y, 2.9), 160.0 if k != 1 else 60.0, (0.5, 0.9, 1.0), 0.6)
    cam = (-1.2, -0.6, 2.1)
    for text, pos, size in (("skan: „No life signs”", (-1.5, 9.0, 2.15), 0.16), ("skan: „Life signs: ???”\ntu jest rdzeń", (1.25, 13.5, 2.0), 0.2),
                            ("skan: „No life signs”", (-0.9, 19.5, 2.95), 0.26), ("lampa mruga", (0.0, 18.0, 3.2), 0.22)):
        face_label(text, pos, size, cam)
    dark_mood((0.006, 0.008, 0.012), 0.02)
    shot("peaks_stage3_5d_corridor.png", cam, (0.0, 14.0, 1.3), 24, res=(2000, 1100))


def reactor_column(d, c, rng):
    lathe(d, [(0.0, 1.1), (0.75, 1.4), (0.95, 2.6), (0.85, 4.0), (0.5, 4.7), (0.0, 4.8)], "PkGlowOrange", Matrix.Translation(c), seg=24)
    for k in range(8):  # klatka
        a = k / 8 * math.tau
        out = Vector((math.cos(a), math.sin(a), 0))
        tube(d, [c + out * 1.15 + Z * 1.1, c + out * 1.2 + Z * 3.0, c + out * 1.0 + Z * 5.0], [0.07, 0.07, 0.06], "PkMetal", seg=6, color=C(*RIB))
    for z in (1.3, 2.6, 3.9):
        torus(d, c + Z * z, X, Y, Z, 1.2, 0.07, "PkMetal", nu=36, nv=5, color=C(*HULL_EDGE))
    lathe(d, [(1.3, 4.9), (1.1, 5.3), (0.6, 5.6), (0.0, 5.7)], "PkMetalDark", Matrix.Translation(c), seg=24, color=C(0.18, 0.2, 0.22))
    lathe(d, [(1.5, 0.0), (1.55, 0.5), (1.25, 0.8), (1.25, 1.1), (0.0, 1.15)], "PkMetalDark", Matrix.Translation(c), seg=24, color=C(0.18, 0.2, 0.22))
    for k in range(8):  # wentyle przy podstawie
        a = k / 8 * math.tau + 0.2
        out = Vector((math.cos(a), math.sin(a), 0))
        sk.lsphere(d, c + out * 1.5 + Z * 0.5, 0.16, "PkGlowEmber", rot=Matrix((out.cross(Z), Z, out)).transposed(), scale=(0.4, 1.0, 0.2), seg=8)
    for k in range(4):
        sk.lsphere(d, c + Z * (5.8 + 0.4 * k) + Vector((rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), 0)), 0.3 + 0.08 * k, "PkSteam", seg=10)


def place_reactor():
    """Kadr: sala reaktorów Arki (arena fazy 2 Mimika). Okrągła sala z rurami, dwa reaktory w klatkach (ciepło),
    wentyle przy podstawie (strzał = wyrzut pary), Mimic bez przebrania między reaktorami, dwie skorupy idą do farmera,
    trzecia pękła w chmurę szronu."""
    rng = random.Random(113)
    RR, H = 9.0, 7.0
    b = Builder([])

    def wall_col(u, v, p):
        c = (0.09, 0.1, 0.11) if (v * 32) % 1.0 < 0.05 else INNER
        k = smooth01((pnoise(p * 0.8) - 0.15) / 0.3) * smooth01((Vector((p.x, p.y - 2.5, 0)).length - 4.0) / 3.0)  # szron dalej od reaktorów
        return (*[c[i] * (1 - k) + (0.72, 0.8, 0.88)[i] * k for i in range(3)], 0.0)
    b.grid(lambda u, v: Vector((math.cos(v * math.tau) * RR, math.sin(v * math.tau) * RR, H * u)), 40, 192, "PkMetalDark", flip=True, color=wall_col)
    b.grid(lambda u, v: Vector((math.cos(v * math.tau) * RR * (1 - 0.7 * u), math.sin(v * math.tau) * RR * (1 - 0.7 * u), H + 1.8 * math.sin(u * math.pi / 2))),
           8, 96, "PkMetalDark", flip=True, color=C(*INNER))
    b.grid(lambda u, v: Vector((math.cos(v * math.tau) * RR * u, math.sin(v * math.tau) * RR * u, 0.0)), 8, 96, "PkMetalDark", color=C(0.12, 0.13, 0.14))
    finish(b, "ReactorRoom")
    d = Builder([])
    for rr in (2.0, 4.0, 6.0, 8.0):
        torus(d, Vector((0, 0, 0.04)), X, Y, Z, rr, 0.05, "PkMetal", nu=64, nv=4, color=C(*RIB))
    for k in range(10):  # rury przy ścianach
        a = k / 10 * math.tau
        out = Vector((math.cos(a), math.sin(a), 0))
        tube(d, [out * 8.7, out * 8.7 + Z * 4.6, out * 8.4 + Z * 5.4, out * 7.6 + Z * 6.6], [0.22, 0.22, 0.2, 0.18], "PkMetal", seg=8, color=C(*RIB))
    torus(d, Vector((0, 0, 5.0)), X, Y, Z, 8.6, 0.18, "PkMetal", nu=96, nv=6, color=C(*RIB))
    for c in (Vector((-3.6, 2.5, 0)), Vector((3.6, 2.5, 0))):
        reactor_column(d, c, rng)
    for k in range(8):  # chmura pękniętej skorupy
        sk.lsphere(d, Vector((-3.6, -1.6, 0.8)) + Vector((rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), rng.uniform(-0.3, 0.8))),
                   rng.uniform(0.25, 0.45), "PkSteam", seg=10)
    crumbs(d, Vector((-3.6, -1.6, 0.9)), 0.9, 30, rng, mat="PkIce", size=0.04, color=C(0.86, 0.95, 1.0))
    finish(d, "ReactorDetail")
    put(mimic_true(0.6), (0.0, 4.4, 0.0), -math.pi / 2)
    shell_figure((-2.2, -0.8, 0.0), 0.3)
    shell_figure((2.4, -1.6, 0.0), -0.3)
    al.farmer((1.7, -5.0, 0.0), math.pi + 0.3)
    for k, c in enumerate((Vector((-3.6, 2.5, 3.0)), Vector((3.6, 2.5, 3.0)))):
        lamp("Core%d" % k, "POINT", tuple(c), 1800.0, (1.0, 0.5, 0.2), 1.0)
    lamp("RoomFill", "POINT", (0.0, -4.0, 5.5), 500.0, (0.5, 0.85, 1.0), 2.0)
    cam = (-1.8, -8.4, 3.3)
    for text, pos, size in (("reaktor grzeje: +5 ciepła/s", (-3.6, 2.5, 6.2), 0.3), ("wentyl: strzał = wyrzut pary,\nogłusza Mimika", (4.6, 0.8, 0.9), 0.24),
                            ("Mimic bez przebrania", (0.0, 4.4, 4.9), 0.3), ("skorupa pękła: chmura szronu", (-3.6, -1.6, 2.1), 0.22)):
        face_label(text, pos, size, cam)
    dark_mood((0.01, 0.012, 0.016), 0.04)
    shot("peaks_stage3_5e_reactor.png", cam, (0.3, 2.5, 2.3), 20, res=(2000, 1100))


def arena_h(x, y):
    r = math.hypot(x, y)
    if r > 22.0:
        return 10.0 * smooth01((r - 23.0) / 10.0) + 0.4 * pnoise(Vector((x * 0.15, y * 0.15, 0)))
    return 0.03 * pnoise(Vector((x * 0.3, y * 0.3, 0)))


def arena_col(u, v, p):
    r = math.hypot(p.x, p.y)
    if r > 23.5:
        k = smooth01((pnoise(p * 0.3) + 0.1 - 0.3 * smooth01((p.z - 3.0) / 3.0)) / 0.3)
        return (*[ROCK[i] * (1 - k) + (0.9, 0.93, 1.0)[i] * k for i in range(3)], 0.0)
    k = smooth01((pnoise(p * 0.12) + 0.2) / 0.3)
    return (*[(0.42, 0.62, 0.88)[i] * (1 - k) + (0.8, 0.89, 0.98)[i] * k for i in range(3)], 0.0)


def plate_cracks(d, rng, count=14, radius=21.0, height=lambda x, y: 0.05):
    """Ciemne pęknięcia w płycie lodu areny (łamane od środka na zewnątrz)."""
    for k in range(count):
        a = rng.uniform(0, math.tau)
        q = Vector((math.cos(a), math.sin(a), 0)) * rng.uniform(2.0, radius * 0.6)
        pts = [q]
        for j in range(5):
            a += rng.uniform(-0.5, 0.5)
            nq = pts[-1] + Vector((math.cos(a), math.sin(a), 0)) * rng.uniform(1.0, 2.5)
            if nq.length > radius:
                break
            pts.append(nq)
        if len(pts) > 2:
            tube(d, [Vector((p_.x, p_.y, height(p_.x, p_.y) + 0.04)) for p_ in pts], [0.06] * len(pts), "AlBody", seg=4, color=C(0.14, 0.26, 0.48))


def arena_rim(d, rng):
    for k in range(22):
        a = k / 22 * math.tau + rng.uniform(-0.1, 0.1)
        rr = rng.uniform(23.5, 27.0)
        x, y = math.cos(a) * rr, math.sin(a) * rr
        sk.lsphere(d, Vector((x, y, arena_h(x, y) + 0.6)), rng.uniform(1.2, 2.4), "PkRock", scale=(1.3, 1.0, 0.9), seg=12,
                   deform=rock_deform(k, 0.25), color=C(*ROCK))
        sk.lsphere(d, Vector((x, y, arena_h(x, y) + 1.9)), 1.2, "PkSnow", scale=(1.3, 1.1, 0.35), seg=10)


def place_arena():
    """Kadr: Serce Lodowca (arena Hjaltara w kotle na szczycie): płyta lodu nad ciemnym jeziorem, seraki jako osłony,
    Hjaltar wyskakuje spod lodu (dziura z wodą i lecącymi bryłami), na obrzeżu ciepłe szczeliny, jedna zamknięta w
    lodowym grobie, obok zamrożona Lantern Moth; farmer za serakiem."""
    rng = random.Random(127)
    terrain_patch("Arena", 70, 220, arena_h, mat="AlBody", color=arena_col)
    d = Builder([])
    arena_rim(d, rng)
    plate_cracks(d, rng, height=arena_h)
    for k, (a, rr) in enumerate(((3.6, 12.0), (4.3, 15.5), (5.0, 10.5), (2.6, 16.0), (0.2, 13.0), (5.7, 17.0), (1.3, 9.5))):
        serac(d, Vector((math.cos(a) * rr, math.sin(a) * rr, -0.2)), rng.uniform(1.5, 2.1), rng.uniform(3.6, 5.5), rng)
    for k, a in enumerate((0.9, 1.75, 2.6)):  # ciepłe szczeliny na obrzeżu
        c = Vector((math.cos(a) * 21.0, math.sin(a) * 21.0, 0.05))
        tg = Vector((-math.sin(a), math.cos(a), 0))
        sk.lsphere(d, c, 1.6, "AlBody", rot=Matrix((tg, tg.cross(Z), Z)).transposed(), scale=(1.0, 0.25, 0.1), seg=14, color=C(0.08, 0.05, 0.04))
        tube(d, [c - tg * 1.3, c, c + tg * 1.3], [0.08, 0.12, 0.08], "PkGlowOrange", seg=5)
        if k == 1:  # lodowy grób na szczelinie
            sk.lsphere(d, c + Z * 1.2, 2.0, "PkIce", scale=(1.3, 0.9, 0.85), seg=10, deform=rock_deform(9, 0.28, 0.7), color=ice_col(0.6))
            for j in range(5):
                spikes(d, c + Z * 1.6 + tg * (j - 2) * 0.6, (Z + tg * 0.3 * (j - 2)).normalized(), 3, 0.9, 0.12, rng, color=C(0.8, 0.94, 1.0))
        else:
            for j in range(5):
                sk.lsphere(d, c + Z * (0.6 + 0.7 * j) + tg * rng.uniform(-0.6, 0.6), 0.5 + 0.15 * j, "PkSteam", seg=8)
    moth = Vector((math.cos(2.15) * 18.5, math.sin(2.15) * 18.5, 0.0))  # zamrożona Lantern Moth
    sk.lsphere(d, moth + Z * 1.0, 1.0, "PkIce", scale=(1.0, 1.0, 1.1), seg=10, deform=rock_deform(4, 0.25), color=ice_col(0.7))
    sk.lsphere(d, moth + Z * 1.0, 0.18, "AlGlowYellow", seg=10)
    for sd in (-1, 1):
        plate(d, moth + Z * 1.05 + Vector((0.3 * sd, 0, 0)), Vector((sd, 0, 0.3)).normalized(), Vector((0, -1, 0.3)).normalized(), 0.55, 0.4, 0.01,
              0.0, 0.0, "AlFin", C(0.95, 0.85, 0.5))
    yaw = 2.5  # wyskok Hjaltara: dziura z wodą, bryły, pył
    m = Matrix.Rotation(yaw, 3, "Z")
    loc = Vector((3.0, 5.0, 0.0))
    cross = next(p for p in hj_spine("breach") if p.z < 0.0)
    hole = loc + m @ Vector((cross.x, cross.y, 0.0))
    sk.lsphere(d, hole + Z * 0.04, 4.8, "PkWater", rot=m, scale=(1.3, 1.0, 0.01), seg=28, color=C(0.02, 0.05, 0.09))
    for k in range(34):
        a = rng.uniform(0, math.tau)
        rr = rng.uniform(4.0, 7.5)
        q = hole + m @ Vector((math.cos(a) * rr * 1.3, math.sin(a) * rr, rng.uniform(0.0, 0.3)))
        sk.lsphere(d, q, rng.uniform(0.3, 1.0), "PkIce", scale=(1.4, 1.0, 0.35), seg=8, deform=rock_deform(k, 0.3), color=C(*ICE_A))
    for k in range(18):
        q = hole + Vector((rng.uniform(-4, 4), rng.uniform(-4, 4), rng.uniform(1.0, 8.0)))
        sk.lsphere(d, q, rng.uniform(0.15, 0.5), "PkIce", seg=7, deform=rock_deform(k, 0.3), color=C(*ICE_A))
        sk.lsphere(d, q + Vector((0.5, 0.3, -0.4)), rng.uniform(0.6, 1.3), "PkSteam", seg=8)
    finish(d, "ArenaDetail")
    put(hjaltar("breach"), tuple(loc), yaw)
    al.farmer((math.cos(3.6) * 9.2, math.sin(3.6) * 9.2, 0.03), 0.3)
    cam = (-21.0, -20.0, 12.0)
    for text, pos, size in (("Serce Lodowca: płyta lodu nad jeziorem", (14.0, 12.0, 9.5), 0.8), ("wyskok spod lodu:\nrdzenie w bokach ×2", (6.0, 2.0, 13.5), 0.75),
                            ("serak = osłona", (math.cos(3.6) * 12.0, math.sin(3.6) * 12.0, 6.5), 0.6),
                            ("ciepła szczelina w lodowym grobie:\nrozbij, żeby znów grzała", (math.cos(1.75) * 21.0, math.sin(1.75) * 21.0, 5.2), 0.6),
                            ("Lantern Moth zamrożona", (moth.x, moth.y, 3.2), 0.6)):
        face_label(text, pos, size, cam)
    al.mood("day")
    shot("peaks_stage3_5f_arena.png", cam, (3.0, 5.0, 3.5), 26, res=(2100, 1150))


def place_floes():
    """Kadr: faza 4: płyta się zapadła, arena to kry na ciemnej wodzie. Kry przechylają się i pękają, Hjaltar płynie
    między nimi (nad wodą grzbiet, kolce i rdzenie) i gryzie krę; farmer skacze z kry na krę; mała świecąca kra
    z Cryo Rifle."""
    rng = random.Random(131)
    terrain_patch("ArenaRim", 70, 160, lambda x, y: arena_h(x, y) - (2.5 if math.hypot(x, y) < 23.0 else 0.0), mat="AlBody", color=arena_col)
    wb = Builder([])
    wb.grid(lambda u, v: Vector(((u - 0.5) * 50.0, (v - 0.5) * 50.0, 0.0)), 4, 4, "PkWater", color=C(0.02, 0.05, 0.08))
    finish(wb, "Water")
    d = Builder([])
    arena_rim(d, rng)
    floes = []
    for k in range(40):
        a = rng.uniform(0, math.tau)
        rr = 21.0 * math.sqrt(rng.random())
        c = Vector((math.cos(a) * rr, math.sin(a) * rr, 0.0))
        r = rng.uniform(2.0, 4.2)
        if any((c - f[0]).length < f[1] + r + 1.2 for f in floes) or (c - Vector((2.0, 6.0, 0))).length < 5.0:
            continue
        floes.append((c, r))
        tilt = Matrix.Rotation(rng.uniform(-0.12, 0.12), 3, "X") @ Matrix.Rotation(rng.uniform(-0.12, 0.12), 3, "Y")
        sk.lsphere(d, c + Z * 0.1, r, "PkIce", rot=tilt, scale=(1.0, 0.85, 0.11), seg=16, deform=rock_deform(k, 0.28, 2.6),
                   color=lambda u, v, p: (*((0.9, 0.94, 1.0) if p.z > 0.15 else ICE_B), 0.0))
        if rng.random() < 0.4:  # pęknięcia na krze
            a2 = rng.uniform(0, math.tau)
            tube(d, [c + Vector((math.cos(a2 + j * 0.3) * r * (0.8 - 0.4 * j), math.sin(a2 + j * 0.3) * r * (0.8 - 0.4 * j), 0.45)) for j in range(5)],
                 [0.05] * 5, "AlBody", seg=4, color=C(0.12, 0.22, 0.4))
    for k in range(60):
        a = rng.uniform(0, math.tau)
        rr = 22.0 * math.sqrt(rng.random())
        sk.lsphere(d, Vector((math.cos(a) * rr, math.sin(a) * rr, 0.05)), rng.uniform(0.15, 0.5), "PkIce", scale=(1, 1, 0.4), seg=6, color=C(*ICE_A))
    bite = Vector((-2.5, 13.5, 0.0))  # kra rozgryzana przez Hjaltara
    for k in range(8):
        q = bite + Vector((rng.uniform(-2.0, 2.0), rng.uniform(-2.0, 2.0), rng.uniform(0.0, 2.5)))
        sk.lsphere(d, q, rng.uniform(0.4, 1.0), "PkIce", rot=Matrix.Rotation(rng.uniform(-1, 1), 3, "X"), scale=(1.0, 0.8, 0.25), seg=8,
                   deform=rock_deform(k, 0.3), color=C(*ICE_A))
    farmer_floe = Vector((-10.0, -7.0, 0.0))
    sk.lsphere(d, farmer_floe + Z * 0.1, 3.0, "PkIce", scale=(1.0, 0.85, 0.11), seg=16, deform=rock_deform(77, 0.25, 2.6), color=C(0.9, 0.94, 1.0))
    cryo = Vector((-6.2, -4.0, 0.0))  # kra z Cryo Rifle
    sk.lsphere(d, cryo + Z * 0.08, 1.2, "PkIce", scale=(1.0, 1.0, 0.1), seg=14, color=C(0.75, 0.93, 1.0))
    torus(d, cryo + Z * 0.15, X, Y, Z, 1.15, 0.05, "PkGlowIce", nu=40, nv=4)
    spikes(d, cryo + Z * 0.15, Z, 6, 0.3, 0.04, rng, mat="PkGlowIce")
    finish(d, "FloesDetail")
    put(hjaltar("swim"), (1.5, 4.0, 0.0), 1.9)
    al.farmer((farmer_floe.x, farmer_floe.y, 0.42), 0.6)
    cam = (-17.0, -18.0, 9.0)
    for text, pos, size in (("faza 4: lodowiec się zapada, walka na krach", (0.0, 18.0, 8.0), 0.9), ("Hjaltar gryzie krę", (-2.5, 13.5, 5.5), 0.7),
                            ("Cryo Rifle: strzał w wodę = mała kra na 8 s", (-6.2, -4.0, 2.2), 0.45), ("woda: −20 ciepła/s, wyjście na krę", (8.0, -12.0, 1.6), 0.55)):
        face_label(text, pos, size, cam)
    al.mood("day")
    world((0.6, 0.66, 0.74), 0.7)
    shot("peaks_stage3_5g_floes.png", cam, (0.0, 4.0, 0.5), 24, res=(2100, 1150))


PLACE_FN = {"glacier": place_glacier, "tunnel": place_tunnel, "ark": place_ark, "corridor": place_corridor, "reactor": place_reactor,
            "arena": place_arena, "floes": place_floes}


def main():
    al.setup()
    if "creatures" in SHEETS:
        sheet_creatures()
    if "mimic" in SHEETS:
        sheet_mimic()
    if "hjaltar" in SHEETS:
        sheet_hjaltar()
    if "items" in SHEETS:
        sheet_items()
    for name in PLACES:
        if "places" in SHEETS or name in SHEETS:
            PLACE_FN[name]()
            wipe()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(al.ROOT, "art", "source", "peaks_stage3_sketch.blend"))


if __name__ == "__main__":
    main()
