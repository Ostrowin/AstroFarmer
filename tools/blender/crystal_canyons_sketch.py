"""Szkic Kryształowych Kanionów (etap 1 „Rezonans”): bryły i rendery nastroju do akceptacji (to nie są modele do gry).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/crystal_canyons_sketch.py -- [widoki...]

Widoki: rim, floor, reading, chord, mesa, arena, rimnight, floornight, overview, chain (bez argumentów wszystkie).
Env SKETCH_FAST=1 = mały podgląd. Wynik: art/source/sketches/canyons_*.png (+ canyons_9_chain.gif),
źródło art/source/crystal_canyons.blend. Plan: docs/Krysztalowe_Kaniony_plan.md.
Korzysta z helperów tools/blender/frost_peaks_sketch.py (szum, siatki, materiały, render).

Teren jest mapą wysokości 400 x 400 m, jak w grze: płaskowyż, trzy kaniony schodzące się w rozlewisku, zejścia
rampami, samotna Mesa Ula, ślepa odnoga z amfiteatrem. Reszta to bryły na terenie.
"""
import bpy, math, os, random, shutil, subprocess, sys
import numpy as np
from mathutils import Vector, Matrix, Quaternion
from mathutils.noise import noise as pnoise, fractal

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
sys.path.insert(0, os.path.dirname(__file__))
import frost_peaks_sketch as pk  # noqa: E402
fp = pk.fp
scene = bpy.context.scene
M, F, H = pk.M, pk.F, pk.H
FAST, SIZE, HALF, N, STEP = pk.FAST, pk.SIZE, pk.HALF, pk.N, pk.STEP
smooth, lerp, clamp01, nps = pk.smooth, pk.lerp, pk.clamp01, pk.np_smooth
ALL = ["rim", "floor", "reading", "chord", "mesa", "arena", "rimnight", "floornight", "overview", "chain"]
VIEWS = [a for a in ARGS if a in ALL] or ALL
rng = random.Random(21)
Z = Vector((0, 0, 1))

RIM = 40.0
BASIN, BASIN_R = Vector((5.0, 20.0)), 36.0
ARENA, ARENA_R = Vector((118.0, 112.0)), 28.0
MESA, MESA_R = Vector((-122.0, 88.0)), 33.0
PAD = Vector((8.0, -66.0))
CANYONS = {  # oś, połowa szerokości dna
    "A": ([(-205, -150), (-150, -112), (-104, -88), (-72, -44), (-34, -14), (5, 20)], 11.0),
    "B": ([(205, -78), (158, -44), (112, -56), (72, -20), (40, 4), (5, 20)], 9.5),
    "C": ([(-52, 205), (-24, 160), (8, 124), (18, 84), (2, 50), (5, 20)], 10.0),
    "D": ([(16, 96), (48, 112), (82, 104), (118, 112)], 7.0),
}
RAMPS = [("B", 0.52, 0.8, -1), ("A", 0.50, 0.78, 1), ("A", 0.12, 0.42, -1), ("B", 0.12, 0.36, 1), ("C", 0.16, 0.50, -1)]
RAMP_PTS = []
TURQ, VIOL, DEEP, GOLD = (0.03, 0.62, 0.72), (0.36, 0.11, 0.90), (0.10, 0.28, 0.85), (1.0, 0.62, 0.16)


# ---------------------------------------------------------------- teren

def path3(name):
    return pk.catmull(CANYONS[name][0], 10)


def at(pts, t):
    f = clamp01(t) * (len(pts) - 1)
    i = min(int(f), len(pts) - 2)
    p = pts[i].lerp(pts[i + 1], f - i)
    d = (pts[i + 1] - pts[i]).normalized()
    return p, d, Vector((-d.y, d.x))


def build_heights():
    n = N + 1
    xs = np.linspace(-HALF, HALF, n)
    X, Y = np.meshgrid(xs, xs, indexing="ij")
    D, W, L = np.empty((n, n)), np.empty((n, n)), np.empty((n, n))
    for i in range(n):
        for j in range(n):
            x, y = float(xs[i]), float(xs[j])
            D[i, j] = fractal((x * 0.045, y * 0.045, 1.7), 0.8, 2.1, 4)
            W[i, j] = fractal((x * 0.011, y * 0.011, 5.5), 0.8, 2.0, 3)
            L[i, j] = pnoise((x * 0.2, y * 0.2, 4.4))
    # płaskowyż: łagodne fale, schodkowe garby skał
    top = RIM + 3.5 * W + 1.6 * D
    hump = nps(0.22, 0.34, W + 0.25 * D) * 7.0 + nps(0.42, 0.5, W + 0.3 * D) * 7.0
    near_pad = nps(16.0, 45.0, np.hypot(X - PAD.x, Y - PAD.y))
    top = top + hump * near_pad
    e = np.maximum(np.abs(X), np.abs(Y)) + 10.0 * W
    top += 14.0 * nps(168, 176, e + 5 * D) + 18.0 * nps(184, 192, e + 7 * D)
    # odległość od najbliższego dna (ujemna = na dnie), z żebrami skalnymi na ścianach
    dist = np.hypot(X - BASIN.x, Y - BASIN.y) - BASIN_R
    dist = np.minimum(dist, np.hypot(X - ARENA.x, Y - ARENA.y) - ARENA_R)
    for k in CANYONS:
        d, s, _ = pk.poly_field(X, Y, path3(k))
        dist = np.minimum(dist, d - CANYONS[k][1] * (1.0 + 0.45 * W))
    rib = np.abs(np.sin((X * 0.17 + 1.3 * W * 6) + np.cos(Y * 0.13) * 2.2))
    wd = dist + 3.2 * D + 2.4 * (rib - 0.5) * nps(1.0, 5.0, dist)
    floor = 1.0 + 1.3 * D + 0.6 * L
    t = np.clip(wd / 13.0, 0.0, 1.0)
    # ściana w piętrach: strome stopnie i wąskie półki
    k = 4.0
    q = t * k + 0.35 * W
    st = np.floor(q)
    t2 = np.clip((st + nps(0.28, 0.85, q - st) - 0.35 * W) / k, 0.0, 1.0)
    t = np.where(dist > 14.5, 1.0, t2)
    h = floor + (top - floor) * t
    F["wall"] = t
    # Mesa Ula: samotna góra z płaskim szczytem
    dm = np.hypot(X - MESA.x, Y - MESA.y) + 4.0 * D + 2.0 * (rib - 0.5)
    mt = np.clip((MESA_R + 9.0 - dm) / 12.0, 0.0, 1.0)
    q = mt * 3.0
    mt = np.clip((np.floor(q) + nps(0.2, 0.8, q - np.floor(q))) / 3.0, 0.0, 1.0)
    h = h + (RIM + 44.0 + 2.0 * D - h) * mt
    # krąg pustej ziemi wokół Mesy
    # lądowisko
    dp = np.hypot(X - PAD.x, Y - PAD.y)
    w = 1.0 - nps(8.0, 16.0, dp)
    h = h + (RIM + 0.5 - h) * w
    # amfiteatr: gładkie, szkliste dno
    da = np.hypot(X - ARENA.x, Y - ARENA.y)
    h = h + (0.6 - h) * (1.0 - nps(ARENA_R - 5, ARENA_R - 1, da))
    F["glass"] = 1.0 - nps(ARENA_R - 7.0, ARENA_R - 4.0, da + 3.0 * D)
    F["h"], F["X"], F["Y"], F["D"], F["L"], F["W2"] = h, X, Y, D, L, W
    # zejścia: półka wzdłuż ściany od krawędzi do dna (nachylenie najwyżej ok. 0,6)
    F["ramp"] = np.zeros((n, n))
    for (name, a, b, side) in RAMPS:
        pts, half = path3(name), CANYONS[name][1]
        line = []
        for i in range(31):
            u = i / 30
            p, d, nr = at(pts, lerp(a, b, u))
            q2 = p + nr * side * lerp(half + 19.0, half - 1.0, smooth(0.0, 1.0, u))
            line.append(Vector((q2.x, q2.y)))
        z0, z1 = pk.bil(h, line[0].x, line[0].y), 1.5
        rd, rs, rl = pk.poly_field(X, Y, line)
        rz = z0 + (z1 - z0) * np.clip(rs / rl, 0, 1)
        w = 1.0 - nps(2.6, 5.4, rd)
        h = h + (rz - h) * w
        F["ramp"] = np.maximum(F["ramp"], 1.0 - nps(1.8, 3.2, rd + 0.8 * D))
        RAMP_PTS.append([Vector((v.x, v.y, lerp(z0, z1, i / 30))) for i, v in enumerate(line)])
        print("ramp", name, "len", round(rl), "slope", round((z0 - z1) / rl, 2))
    F["h"] = h
    gx, gy = np.gradient(h, STEP, axis=0), np.gradient(h, STEP, axis=1)
    F["slope"] = np.hypot(gx, gy)
    F["gx"], F["gy"] = gx, gy
    F["flat"] = 1.0 - nps(0.35, 0.9, F["slope"])


def ground_colors():
    h, D, W, L = F["h"], F["D"], F["W2"], F["L"]

    def c(*v):
        return np.array(v, dtype=float)[None, None, :]
    v = h / 5.2 + 0.9 * W + 0.25 * D
    band = (v - np.floor(v))[..., None]
    b1 = nps(0.0, 0.18, band) * (1 - nps(0.55, 0.72, band))
    rock = c(0.06, 0.05, 0.15) * (1 - b1) + c(0.19, 0.11, 0.33) * b1
    thin = nps(0.82, 0.86, band) * (1 - nps(0.92, 0.96, band))
    rock = rock * (1 - thin) + c(0.42, 0.26, 0.50) * thin
    # z góry światło, na dnie cień i chłód
    rock = rock * (0.75 + 0.55 * nps(0, RIM + 10, h)[..., None])
    rim = c(0.43, 0.27, 0.40) * (0.85 + 0.45 * D[..., None]) + c(0.14, 0.07, -0.03) * nps(-0.1, 0.5, W)[..., None]
    lich = nps(0.12, 0.3, D + 0.35 * L) * nps(-0.2, 0.2, L - 0.5 * W)   # kryształowy porost: turkusowe płaty
    rim = rim * (1 - 0.75 * lich[..., None]) + c(0.10, 0.36, 0.38) * 0.75 * lich[..., None]
    flo = c(0.10, 0.12, 0.22) * (0.9 + 0.5 * D[..., None]) + c(0.02, 0.07, 0.09) * nps(0.0, 0.4, L)[..., None]
    up = nps(14.0, 30.0, h)[..., None]
    flat = F["flat"][..., None]
    ledge = flo * (1 - up) + rim * up
    col = rock * (1 - flat) + ledge * flat
    rp = F["ramp"][..., None]
    col = col * (1 - rp) + (c(0.34, 0.30, 0.42) * (0.75 + 0.35 * up)) * rp
    g = F["glass"][..., None]
    col = col * (1 - g) + c(0.035, 0.06, 0.14) * g
    # żyły kryształu w ścianach (świecą): mocniej na stromym i niżej
    vein = (1 - flat[..., 0]) * (0.3 + 0.7 * nps(-0.25, 0.3, W + 0.7 * D)) * (1 - rp[..., 0])
    vein = vein * nps(2.0, 7.0, h)
    vein = np.maximum(vein, 0.35 * F["glass"])
    hue = nps(-0.35, 0.35, W + 0.4 * L)
    return np.clip(col, 0.005, 1), vein, g[..., 0], hue


def ground_mat():
    m = bpy.data.materials.new("Canyon")
    m.use_nodes = True
    nt = m.node_tree
    b = pk._bsdf(m)
    col = nt.nodes.new("ShaderNodeVertexColor"); col.layer_name = "Col"
    mask = nt.nodes.new("ShaderNodeVertexColor"); mask.layer_name = "Mask"
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(mask.outputs["Color"], sep.inputs[0])
    vein, glass, hue = sep.outputs[0], sep.outputs[1], sep.outputs[2]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 0.6
    nz.inputs["Detail"].default_value = 6.0
    nt.links.new(tc.outputs["Object"], nz.inputs["Vector"])
    var = pk.mix_col(nt, col.outputs["Color"], (0.5, 0.5, 0.5), 0.0)
    shade = pk.map_range(nt, nz.outputs["Fac"], 0.3, 0.7, 0.72, 1.3)
    sc = nt.nodes.new("ShaderNodeVectorMath"); sc.operation = "SCALE"
    nt.links.new(pk.sk(var, "Result", True), sc.inputs[0]); nt.links.new(shade, sc.inputs["Scale"])
    nt.links.new(sc.outputs[0], b.inputs["Base Color"])
    nt.links.new(pk.map_range(nt, glass, 0, 1, 0.8, 0.08), b.inputs["Roughness"])
    # świecące pęknięcia: krawędzie komórek, rozciągnięte w pionie
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (0.16, 0.16, 0.075)
    nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
    vo = nt.nodes.new("ShaderNodeTexVoronoi")
    vo.feature = "DISTANCE_TO_EDGE"
    vo.inputs["Scale"].default_value = 1.0
    nt.links.new(mp.outputs[0], vo.inputs["Vector"])
    line = pk.math_node(nt, "POWER", pk.map_range(nt, vo.outputs["Distance"], 0.0, 0.05, 1.0, 0.0), 2.5)
    halo = pk.math_node(nt, "MULTIPLY", pk.math_node(nt, "POWER", pk.map_range(nt, vo.outputs["Distance"], 0.0, 0.2, 1.0, 0.0), 2.5), 0.05)
    brk = pk.map_range(nt, nz.outputs["Fac"], 0.43, 0.58, 0.0, 1.0)
    em = pk.math_node(nt, "MULTIPLY", pk.math_node(nt, "MULTIPLY", pk.math_node(nt, "ADD", line, halo), brk), vein)
    k = nt.nodes.new("ShaderNodeMath"); k.operation = "MULTIPLY"
    nt.links.new(em, k.inputs[0])
    pk.reg(k.inputs[1], 1.6, 5.0)
    hc = pk.mix_col(nt, (0.05, 0.75, 0.85), (0.42, 0.16, 1.0), hue)
    nt.links.new(pk.sk(hc, "Result", True), b.inputs["Emission Color"])
    nt.links.new(k.outputs[0], b.inputs["Emission Strength"])
    pk.add_bump(nt, b, 0.5, 0.9, 8.0)
    M["Canyon"] = m
    return m


def terrain():
    col, vein, glass, hue = ground_colors()
    n = N + 1
    verts = np.stack([F["X"].ravel(), F["Y"].ravel(), F["h"].ravel()], axis=1)
    ii, jj = np.meshgrid(np.arange(N), np.arange(N), indexing="ij")
    a = (ii * n + jj).ravel()
    faces = np.stack([a, a + n, a + n + 1, a + 1], axis=1)
    me = bpy.data.meshes.new("Ground")
    me.from_pydata(verts.tolist(), [], faces.tolist())
    me.shade_smooth()
    c4 = np.concatenate([col.reshape(-1, 3), np.zeros((n * n, 1))], axis=1).astype(np.float32)
    me.color_attributes.new("Col", "FLOAT_COLOR", "POINT").data.foreach_set("color", c4.ravel())
    ms = np.stack([vein.ravel(), glass.ravel(), hue.ravel(), np.ones(n * n)], axis=1).astype(np.float32)
    me.color_attributes.new("Mask", "FLOAT_COLOR", "POINT").data.foreach_set("color", ms.ravel())
    me.materials.append(ground_mat())
    pk.link(bpy.data.objects.new("Ground", me))


def normal(x, y):
    return Vector((-pk.near(F["gx"], x, y), -pk.near(F["gy"], x, y), 1.0)).normalized()


# ---------------------------------------------------------------- kryształy (płaskie ścianki, kolor i blask w wierzchołkach)

class Shards:
    def __init__(self):
        self.v, self.f, self.c = [], [], []

    def face(self, pts, cols):
        i = len(self.v)
        self.v += [tuple(p) for p in pts]
        self.c += cols
        self.f.append(tuple(range(i, i + len(pts))))

    def prism(self, base, d, length, r, col, glow=0.5, sides=6, tip=0.28, taper=0.9, twist=0.0, double=False, r0=None,
              rnd=rng):
        """Graniastosłup z krzywym ostrzem; blask rośnie od nasady (w głębi skały) ku szczytowi."""
        d = d.normalized()
        x = d.orthogonal().normalized()
        x.rotate(Quaternion(d, rnd.uniform(0, 1.0)))
        y = d.cross(x)
        rj = [rnd.uniform(0.78, 1.15) for _ in range(sides)]

        def ring(u, rad, tw):
            o = []
            for i in range(sides):
                a = i / sides * math.tau + tw
                o.append(base + d * (length * u) + (x * math.cos(a) + y * math.sin(a)) * rad * rj[i])
            return o
        steps = 5 if twist else 2
        rings = []
        if double:
            rings.append((0.0, [base] * sides))
        for k in range(steps + 1):
            u = lerp(tip if double else 0.0, 1 - tip, k / steps)
            rings.append((u, ring(u, r * lerp(r0 or 1.0, taper, k / steps), twist * u)))
        apex = base + d * length + x * r * rnd.uniform(-0.3, 0.3)
        rings.append((1.0, [apex] * sides))

        def cc(u, s):
            g = glow * (0.35 + 0.65 * u)
            return (col[0] * s, col[1] * s, col[2] * s, g)
        for (u0, a0), (u1, a1) in zip(rings[:-1], rings[1:]):
            for i in range(sides):
                j = (i + 1) % sides
                s = 0.72 + 0.42 * ((i * 37 % 10) / 10)
                pts, cs = [a0[i], a0[j], a1[j], a1[i]], [cc(u0, s), cc(u0, s), cc(u1, s * 1.2), cc(u1, s * 1.2)]
                if a1[i] is a1[j] or (a1[i] - a1[j]).length < 1e-6:
                    pts, cs = pts[:3], cs[:3]
                elif (a0[i] - a0[j]).length < 1e-6:
                    pts, cs = [pts[0], pts[2], pts[3]], [cs[0], cs[2], cs[3]]
                self.face(pts, cs)

    def rock(self, c, size, col, seed, glow=0.0, cuts=15, squash=1.0):
        """Kanciasty głaz: rzuty kuli na kilka płaszczyzn."""
        r = random.Random(seed)
        pl = []
        for _ in range(cuts):
            n = Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))).normalized()
            pl.append((n, r.uniform(0.6, 0.92)))
        nu, nv = (14, 24) if size > 0.8 else (6, 10)

        def p(i, j):
            th, ph = (i / nu - 0.5) * math.pi, j % nv / nv * math.tau
            q = Vector((math.cos(th) * math.cos(ph), math.cos(th) * math.sin(ph), math.sin(th)))
            k = 1.0
            for n, dd in pl:
                a = q.dot(n)
                if a > 0.01:
                    k = min(k, dd / a)
            if size > 0.8:  # drobne odłupki i warstwy na dużych głazach
                k *= 1.0 + 0.05 * pnoise(q * 5.0 + Vector((seed % 97, 0, 0))) - 0.035 * (math.sin(q.z * 17 + 2.5 * pnoise(q * 2)) > 0.55)
            q = q * k * size
            q.z *= squash
            return c + q
        for i in range(nu):
            for j in range(nv):
                pts = [p(i, j), p(i, j + 1), p(i + 1, j + 1), p(i + 1, j)]
                if i == 0:
                    pts = [pts[0], pts[2], pts[3]]
                elif i == nu - 1:
                    pts = pts[:3]
                up = (pts[1] - pts[0]).cross(pts[2] - pts[0])
                s = 0.85 + 0.5 * clamp01(up.normalized().z if up.length > 1e-9 else 0)
                self.face(pts, [(col[0] * s, col[1] * s, col[2] * s, glow)] * len(pts))

    def build(self, name, mat):
        me = bpy.data.meshes.new(name)
        me.from_pydata(self.v, [], self.f)
        ca = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        ca.data.foreach_set("color", np.array(self.c, dtype=np.float32).ravel())
        me.materials.append(M[mat])
        return pk.link(bpy.data.objects.new(name, me))


def crystal_mat(name, day, night, rough=0.12, depth=True):
    """Nieprzezroczysty kryształ z udawaną głębią: jasny brzeg, ciemniejszy rdzeń, iskry i pęknięcia w środku."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = pk._bsdf(m)
    at_ = nt.nodes.new("ShaderNodeVertexColor"); at_.layer_name = "Col"
    lw = nt.nodes.new("ShaderNodeLayerWeight"); lw.inputs["Blend"].default_value = 0.35
    dark = pk.mix_col(nt, at_.outputs["Color"], (0.25, 0.25, 0.45), 1.0, "MULTIPLY")
    body = pk.mix_col(nt, pk.sk(dark, "Result", True), at_.outputs["Color"],
                      pk.map_range(nt, lw.outputs["Facing"], 0.0, 0.7, 0.35, 1.0))
    nt.links.new(pk.sk(body, "Result", True), b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    b.inputs["Coat Weight"].default_value = 0.6
    nt.links.new(at_.outputs["Color"], b.inputs["Emission Color"])
    core = pk.map_range(nt, lw.outputs["Facing"], 0.0, 1.0, 0.12, 1.5)
    if depth:
        geo = nt.nodes.new("ShaderNodeNewGeometry")
        off = nt.nodes.new("ShaderNodeVectorMath"); off.operation = "SCALE"; off.inputs["Scale"].default_value = -0.5
        nt.links.new(geo.outputs["Incoming"], off.inputs[0])
        add = nt.nodes.new("ShaderNodeVectorMath"); add.operation = "ADD"
        nt.links.new(geo.outputs["Position"], add.inputs[0]); nt.links.new(off.outputs[0], add.inputs[1])
        mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (1.7, 1.7, 0.22)
        nt.links.new(add.outputs[0], mp.inputs["Vector"])
        vo = nt.nodes.new("ShaderNodeTexNoise")
        vo.inputs["Scale"].default_value = 1.0; vo.inputs["Detail"].default_value = 5.0
        nt.links.new(mp.outputs[0], vo.inputs["Vector"])
        crack = pk.math_node(nt, "MULTIPLY", pk.math_node(nt, "POWER", pk.map_range(nt, vo.outputs["Fac"], 0.48, 0.72, 0, 1), 2.0), 3.2)
        core = pk.math_node(nt, "ADD", core, crack)
    g = pk.math_node(nt, "MULTIPLY", core, at_.outputs["Alpha"])
    k = nt.nodes.new("ShaderNodeMath"); k.operation = "MULTIPLY"
    nt.links.new(g, k.inputs[0])
    pk.reg(k.inputs[1], day, night)
    nt.links.new(k.outputs[0], b.inputs["Emission Strength"])
    M[name] = m


crystal_mat("Crystal", 0.6, 2.2)
crystal_mat("Dull", 0.0, 0.05, rough=0.55, depth=False)
pk.vc_mat("CRock", rough=0.8, bump=0.35, bump_scale=2.0)
pk.vc_mat("Resin", rough=0.22, glow=(1.0, 0.45, 0.08), glow_day=0.9, glow_night=3.0)
pk.vc_mat("SGrass", rough=0.4, glow=(0.12, 0.75, 0.95), glow_day=0.06, glow_night=0.45)
pk.vc_mat("Sap", rough=0.35, glow=(1.0, 0.12, 0.12), glow_day=0.25, glow_night=1.6)
pk.emit_mat("Mote", (0.45, 0.95, 1.0), 2.0, 9.0)
pk.emit_mat("Spark", (0.75, 0.95, 1.0), 9.0, 22.0)
pk.emit_mat("GoldCore", (1.0, 0.6, 0.15), 5.0, 14.0)
pk.emit_mat("Ring", (0.3, 0.95, 1.0), 6.0, 9.0)

CR, DU, RK = Shards(), Shards(), Shards()
LIGHTS = []   # (poz, kolor, dzień, noc)
KEEP = []     # (xy, promień) wolne miejsca: kadry, farmer


def free(x, y, r=0.0):
    return all((Vector((x, y)) - c).length > rr + r for c, rr in KEEP)


def tint(a, b, t, s=1.0):
    return tuple(lerp(a[i], b[i], t) * s for i in range(3))


def hue_at(x, y):
    return smooth(-0.35, 0.35, pk.near(F["W2"], x, y) + 0.4 * pk.near(F["L"], x, y))


def light(p, col, day, night):
    LIGHTS.append((Vector(p), col, day, night))


def cluster(p, d, size, n, col, glow, spread=0.6, sh=CR):
    for i in range(n):
        q = (d + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.6, 1))) * spread * (0 if i == 0 else 1))
        L = size * (1.0 if i == 0 else rng.uniform(0.3, 0.8))
        o = p + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0)) * size * 0.16 * (i > 0)
        sh.prism(o - q.normalized() * L * 0.15, q, L, L * rng.uniform(0.08, 0.15), tint(col, (1, 1, 1), rng.uniform(0, 0.10)),
                 glow * rng.uniform(0.7, 1.2), tip=rng.uniform(0.15, 0.35))


def chime(x, y, h, tall=1.0, glow=1.0, lit=True):
    """Chime: wysoki, prosty graniastosłup z iskrą w środku i wianuszkiem małych u stóp."""
    z = H(x, y)
    lean = Vector((rng.uniform(-0.07, 0.07), rng.uniform(-0.07, 0.07), 1))
    CR.prism(Vector((x, y, z - 0.3)), lean, h, h * 0.115, TURQ, 0.85 * glow, tip=0.2, taper=0.96)
    for k in range(6):
        a = k / 6 * math.tau + rng.uniform(-0.3, 0.3)
        o = Vector((x + math.cos(a) * h * 0.15, y + math.sin(a) * h * 0.15, z - 0.2))
        CR.prism(o, Vector((math.cos(a) * 0.5, math.sin(a) * 0.5, 1)), h * rng.uniform(0.16, 0.34), h * 0.04, TURQ, 0.5)
    if lit:
        light((x, y, z + h * 0.6), (0.25, 0.9, 1.0), 25 * h / 4, 170 * h / 4)


def dullstone(x, y, s, seed):
    """Dullstone: tępy, mleczny blok z równo ściętych płyt."""
    r = random.Random(seed)
    z = H(x, y)
    for k in range(7):
        a = r.uniform(0, math.tau)
        o = Vector((x + math.cos(a) * s * 0.42 * (k > 0), y + math.sin(a) * s * 0.42 * (k > 0), z - 0.3))
        hh = s * (1.25 if k == 0 else r.uniform(0.5, 0.95))
        DU.prism(o, Vector((r.uniform(-.06, .06), r.uniform(-.06, .06), 1)), hh, s * r.uniform(0.28, 0.42), tint((0.36, 0.38, 0.48), (0.52, 0.52, 0.60), r.random()),
                 0.0, sides=6, tip=0.05, taper=0.82, rnd=r)


def vein(x, y, s, d=Z, z=None):
    """Energy vein: skręcone słupy ze złotym rdzeniem prześwitującym w szczelinie."""
    z = H(x, y) if z is None else z
    for k in range(5):
        a = k / 5 * math.tau
        o = Vector((x + math.cos(a) * s * 0.3, y + math.sin(a) * s * 0.3, z - 0.25))
        q = d + Vector((math.cos(a), math.sin(a), 0)) * rng.uniform(0.12, 0.4)
        CR.prism(o, q, s * rng.uniform(0.75, 1.35), s * 0.17, tint((0.55, 0.28, 0.5), GOLD, 0.25), 0.28, sides=4, tip=0.18,
                 taper=0.75, twist=2.4)
        CR.prism(o + Vector((math.cos(a), math.sin(a), 0)) * s * 0.17, q, s * rng.uniform(0.5, 0.9), s * 0.10, GOLD, 3.4, sides=4, tip=0.3,
                 taper=0.8, twist=2.4)
    light((x, y, z + s), (1.0, 0.6, 0.2), 25, 130)


def walk_slots(a, b, n, sag=0.0):
    """Miejsca i obroty płyt ułożonej kładki Shardwalk."""
    out = []
    d = (b - a)
    yaw = math.atan2(d.y, d.x)
    for i in range(n):
        t = (i + 0.5) / n
        p = a.lerp(b, t) + Z * (-sag * 4 * t * (1 - t))
        out.append((p, yaw))
    return out


def shardwalk(a, b, n, w, order=0.15, seed=1):
    """Shardwalk w spoczynku: rząd płyt wisi rozsypany nad przepaścią (order 0..1 = jak bardzo ułożony)."""
    r = random.Random(seed)
    L = (b - a).length / n
    obs = []
    for (p, yaw) in walk_slots(a, b, n):
        s = Shards()
        s.prism(Vector((-L * 0.58, 0, 0)), Vector((1, 0, 0)), L * 1.16, w * 0.5, VIOL, 0.7, sides=6, tip=0.22, double=True, rnd=r)
        o = s.build("Walk", "Crystal")
        o.scale = (1, 1, 0.22)
        off = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1.2, 1.2))) * L * 0.75
        rot = (r.uniform(-1.1, 1.1), r.uniform(-0.9, 0.9), r.uniform(-1.2, 1.2))
        o["p"], o["yaw"], o["off"], o["rot"] = tuple(p), yaw, tuple(off), rot
        obs.append(o)
        set_walk(o, order)
    return obs


def set_walk(o, k):
    p, off, rot = Vector(o["p"]), Vector(o["off"]), o["rot"]
    o.location = p + off * (1 - k)
    o.rotation_euler = (rot[0] * (1 - k), rot[1] * (1 - k), o["yaw"] + rot[2] * (1 - k))


def arch(a, b, rise, r, seed):
    """Skalny łuk nad kanionem: gruby, warstwowy, z kryształami od spodu."""
    b_ = fp.Builder([])
    pts, rad = [], []
    for i in range(15):
        t = i / 14
        p = a.lerp(b, t) + Z * (rise * (1 - (2 * t - 1) ** 2) - 2.0)
        p += Vector((pnoise((seed, t * 3, 0)), pnoise((seed, t * 3, 5)), 0)) * 2.0
        pts.append(p)
        rad.append(r * 1.35 * (1.0 + 1.5 * abs(2 * t - 1) ** 2.2) * (1 + 0.2 * pnoise((t * 7, seed, 2))))

    def col(u, v, p):
        t = p.z / 5.2 + 0.4 * pnoise(p * 0.15)
        k = smooth(0.3, 0.5, abs((t - math.floor(t)) * 2 - 1))
        c = tint((0.10, 0.08, 0.20), (0.22, 0.16, 0.34), k)
        return (*c, 0)
    fp.tube(b_, pts, rad, "CRock", seg=26, color=col, wobble=0.6, seed=seed)
    b_.finish("Arch")
    for i in range(90):
        t = rng.uniform(0.0, 1.0)
        k = min(int(t * 14), 13)
        c = pts[k].lerp(pts[k + 1], t * 14 - k) + Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(-0.4, 0.8))).normalized() * rad[k] * 0.85
        RK.rock(c, rng.uniform(0.8, 2.4), tint((0.09, 0.07, 0.19), (0.21, 0.15, 0.33), rng.random()), i + int(seed * 100), cuts=11, squash=0.8)
    for i in range(46):
        t = rng.uniform(0.12, 0.88)
        k = min(int(t * 14), 13)
        c = pts[k].lerp(pts[k + 1], t * 14 - k)
        side = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), -rng.uniform(0.5, 1.4))).normalized()
        cluster(c + side * rad[k] * 0.8, side, rng.uniform(1.0, 3.2), 3, tint(TURQ, VIOL, rng.random()), 0.6, 0.4)


def great_chord():
    """Great Chord: ściana kryształowych słupów jak zastygła fala, ok. 58 m nad dnem."""
    n = 46
    for row in range(3):
        for i in range(n):
            t = i / (n - 1)
            a = math.radians(lerp(196, 84, t))
            rr = BASIN_R + 1.5 + row * 4.0 + rng.uniform(-1.2, 1.2)
            x, y = BASIN.x + math.cos(a) * rr, BASIN.y + math.sin(a) * rr
            wave = 0.5 + 0.5 * math.sin(t * 13.5 - 0.6)
            env = 0.45 + 0.55 * math.sin(t * math.pi) ** 0.8
            h = (15 + 46 * wave ** 1.2 * env + row * 5 * env) * rng.uniform(0.88, 1.08)
            inward = Vector((-math.cos(a), -math.sin(a), 0))
            along = Vector((-math.sin(a), math.cos(a), 0))
            d = Z + inward * (0.10 + 0.16 * wave) + along * -0.10
            c = tint(TURQ, VIOL, smooth(0.15, 0.95, 1 - wave) * 0.9, rng.uniform(0.8, 1.15))
            CR.prism(Vector((x, y, -2)), d, h, rng.uniform(1.25, 2.5) * (0.75 + 0.35 * wave), c, 0.55 + 0.35 * wave, tip=rng.uniform(0.08, 0.16),
                     taper=0.9)
            if row == 0 and i % 2 == 0:
                cluster(Vector((x, y, 1)) + inward * 2.5, inward * 0.7 + Z, rng.uniform(2, 6), 5, c, 0.7, 0.7)
    for t in (0.2, 0.4, 0.6, 0.8):
        a = math.radians(lerp(196, 84, t))
        light((BASIN.x + math.cos(a) * (BASIN_R - 8), BASIN.y + math.sin(a) * (BASIN_R - 8), 12), (0.35, 0.7, 1.0), 900, 4200)


def wall_crystals():
    cnt = 0
    tries = 0
    want = 700 if FAST else 1700
    while cnt < want and tries < 90000:
        tries += 1
        x, y = rng.uniform(-192, 192), rng.uniform(-192, 192)
        if pk.near(F["slope"], x, y) < 1.3 or pk.near(F["ramp"], x, y) > 0.1 or not free(x, y, 3):
            continue
        if (Vector((x, y)) - MESA).length < MESA_R + 14:
            continue
        if pnoise((x * 0.05, y * 0.05, 9)) < -0.12:
            continue
        nr = normal(x, y)
        p = Vector((x, y, H(x, y)))
        s = rng.uniform(0.9, 3.2) * (1.9 if rng.random() < 0.13 else 1.0)
        d = (nr + Z * rng.uniform(0.15, 0.8)).normalized()
        cluster(p, d, s, rng.randint(3, 6), tint(TURQ, VIOL, hue_at(x, y)), 0.55)
        cnt += 1
    # kanciaste żebra skalne przy ścianach: przełamują gładką siatkę terenu
    for _ in range(900 if FAST else 2200):
        x, y = rng.uniform(-192, 192), rng.uniform(-192, 192)
        sl = pk.near(F["slope"], x, y)
        if sl < 0.9 or pk.near(F["ramp"], x, y) > 0.05 or not free(x, y, 4):
            continue
        z = H(x, y)
        c = tint((0.09, 0.075, 0.18), (0.2, 0.15, 0.32), rng.random(), 0.8 + 0.4 * smooth(0, 45, z))
        q = rng.uniform(1.0, 2.3)
        RK.rock(Vector((x, y, z)) - normal(x, y) * q * 0.45, q, c, int(x * 91 + y * 17), cuts=16, squash=rng.uniform(1.0, 1.9))


def scatter():
    g = fp.Builder([])
    nrm = 0
    # głazy, piarg i drobne kryształy wszędzie
    for _ in range(2600 if FAST else 6500):
        x, y = rng.uniform(-190, 190), rng.uniform(-190, 190)
        if pk.near(F["slope"], x, y) > 0.8 or pk.near(F["ramp"], x, y) > 0.2 or not free(x, y):
            continue
        if (Vector((x, y)) - PAD).length < 9 or pk.near(F["glass"], x, y) > 0.2:
            continue
        z = H(x, y)
        low = z < 15
        r = rng.random()
        if r < 0.5:
            s = rng.uniform(0.15, 0.6) if rng.random() < 0.9 else rng.uniform(0.9, 1.7)
            c = tint((0.10, 0.09, 0.19), (0.17, 0.15, 0.28), rng.random()) if low else tint((0.27, 0.22, 0.36), (0.42, 0.35, 0.48), rng.random())
            RK.rock(Vector((x, y, z + s * 0.25)), s, c, int(x * 31 + y * 7), squash=rng.uniform(0.6, 1.0))
        elif r < 0.85 and (low or pnoise((x * 0.06, y * 0.06, 3)) > 0.1):
            cluster(Vector((x, y, z)), Z, rng.uniform(0.3, 1.3), rng.randint(2, 5), tint(TURQ, VIOL, hue_at(x, y)), 0.5, 0.8)
            nrm += 1
    # Staticgrass: szklane źdźbła kępami na krawędziach i na dnie; gęściej w kadrach
    focus = [v["grass"] for v in FR.values() if "grass" in v]
    for k in range(5200 if FAST else 12000):
        if k % 2:
            c, rad = focus[(k // 2) % len(focus)]
            a, q = rng.uniform(0, math.tau), rad * math.sqrt(rng.random())
            x, y = c[0] + math.cos(a) * q, c[1] + math.sin(a) * q
        else:
            x, y = rng.uniform(-185, 185), rng.uniform(-185, 185)
        if pnoise((x * 0.11, y * 0.11, 6)) < -0.05 or abs(x) > 190 or abs(y) > 190:
            continue
        if pk.near(F["slope"], x, y) > 0.6 or pk.near(F["ramp"], x, y) > 0.2 or pk.near(F["glass"], x, y) > 0.2 or (Vector((x, y)) - PAD).length < 5.5:
            continue
        z = H(x, y)
        low = z < 15
        c1, c2 = ((0.10, 0.22, 0.34), (0.35, 0.8, 0.9)) if low else ((0.36, 0.24, 0.40), (0.95, 0.82, 0.72))
        for _b in range(5):
            a = rng.uniform(0, math.tau)
            hh = rng.uniform(0.25, 0.7)
            o = Vector((x + rng.uniform(-.15, .15), y + rng.uniform(-.15, .15), z - 0.03))
            lean = Vector((math.cos(a), math.sin(a), 0)) * hh * rng.uniform(0.15, 0.5)
            side = Vector((-math.sin(a), math.cos(a), 0))
            g.grid(lambda u, v, o=o, l=lean, s=side, hh=hh: o + l * u * u + Z * hh * u + s * (v - 0.5) * 0.035 * (1 - u * 0.85), 3, 1,
                   "SGrass", color=lambda u, v, p, c1=c1, c2=c2: (*tint(c1, c2, u), u))
    g.finish("Staticgrass")


def shardburst(x, y, s):
    """Shardburst: kula cienkich ostrzy wokół napiętego pąka."""
    z = H(x, y)
    c = Vector((x, y, z + s * 0.45))
    for k in range(46):
        d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), abs(rng.gauss(0.3, 0.8)))).normalized()
        CR.prism(c + d * s * 0.2, d, s * rng.uniform(0.6, 1.05), s * 0.03, (0.95, 0.35, 0.75), 0.35, sides=3, tip=0.6)
    CR.prism(c - Z * s * 0.3, Z, s * 0.75, s * 0.2, (1.0, 0.3, 0.55), 1.6, sides=6, tip=0.4, double=True)


def bloodsap(x, y, h, seed):
    """Bloodsap Tree: skręcony pień w żyłkach i parasol zachodzących płyt; spod płyt ścieka czerwona żywica."""
    r = random.Random(seed)
    b = fp.Builder([])
    o = Vector((x, y, H(x, y) - 0.3))
    bark = lambda u, v, p: (*tint((0.13, 0.08, 0.13), (0.34, 0.24, 0.31), 0.5 + 0.5 * pnoise(p * 2.2)), 0)
    top = o + Vector((r.uniform(-0.8, 0.8), r.uniform(-0.8, 0.8), h * 0.66))
    for k in range(3):  # pień spleciony z trzech
        pts = []
        for i in range(8):
            t = i / 7
            a = k / 3 * math.tau + t * 3.2
            w = h * 0.085 * (1.5 - 1.35 * t)
            pts.append(o.lerp(top, t) + Vector((math.cos(a) * w, math.sin(a) * w, 0)))
        fp.tube(b, pts, [h * 0.05 * (1.2 - 0.5 * i / 7) for i in range(8)], "CRock", seg=8, color=bark)
        fp.tube(b, [p + Vector((0.06, -0.06, 0)) * h * 0.4 for p in pts[1:]], [0.03 * h * 0.2] * 7, "Sap", seg=5,
                color=lambda u, v, p: (0.6, 0.03, 0.05, 1))
    n = 15
    for k in range(n):
        a = k / n * math.tau + r.uniform(-0.15, 0.15)
        R = h * r.uniform(0.34, 0.62)
        tip = top + Vector((math.cos(a) * R, math.sin(a) * R, h * r.uniform(0.16, 0.34)))
        mid = top.lerp(tip, 0.55) - Z * h * 0.05
        fp.tube(b, [top, mid, tip], [h * 0.026, h * 0.018, h * 0.009], "CRock", seg=6, color=bark)
        for _p in range(3):  # płyty korony
            c = top.lerp(tip, r.uniform(0.6, 1.05)) + Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(0.0, 0.8))) * h * 0.06
            rr = h * r.uniform(0.10, 0.18)
            tl = Vector((math.cos(a) * 0.35, math.sin(a) * 0.35, 1)).normalized()
            mt = Matrix.Translation(c) @ tl.to_track_quat("Z", "Y").to_matrix().to_4x4()
            prof = [(0, rr * 0.16), (rr * 0.6, rr * 0.12), (rr, -rr * 0.12), (rr * 0.8, -rr * 0.2), (0, -rr * 0.04)]
            fp.lathe(b, prof, "CRock", mt, 14, lambda u, v, p: (*tint((0.16, 0.30, 0.36), (0.42, 0.20, 0.36), clamp01(u * 1.5 + 0.25 * math.sin(v * 44))), 0))
        e = tip - Z * h * r.uniform(0.05, 0.16)
        fp.tube(b, [tip, tip.lerp(e, 0.6), e], [0.02, 0.03, 0.055], "Sap", seg=6, color=lambda u, v, p: (0.7, 0.04, 0.06, 1))
    b.finish("Bloodsap")


def prismvines():
    """Prismvine: girlandy pryzmatów zwisające z krawędzi ścian."""
    done = 0
    for _ in range(20000):
        if done > (110 if FAST else 240):
            break
        x, y = rng.uniform(-170, 170), rng.uniform(-170, 170)
        z = H(x, y)
        if z < 26 or pk.near(F["slope"], x, y) < 1.6 or not free(x, y, 3) or (Vector((x, y)) - MESA).length < 50:
            continue
        nr = normal(x, y)
        out = Vector((nr.x, nr.y, 0)).normalized()
        p = Vector((x, y, z)) + out * 0.6
        col = tint((0.3, 0.9, 0.75), (0.9, 0.4, 0.9), rng.random())
        for k in range(rng.randint(8, 18)):
            p = p + Vector((out.x * 0.25, out.y * 0.25, -0.75)) + Vector((-out.y, out.x, 0)) * 0.3 * math.sin(k * 0.8 + x)
            zz = H(p.x, p.y)
            if p.z < zz + 0.2:
                p = p + out * 0.5
            CR.prism(p, Vector((rng.uniform(-.4, .4), rng.uniform(-.4, .4), -1)), rng.uniform(0.5, 1.0), 0.12, col, 0.6, sides=3, tip=0.5, double=True)
        done += 1


def mesa_ula():
    """Mesa Ula: wyloty tuneli z bursztynowej żywicy, nacieki, plastry; wokół krążą klucze jednoskrzydłych Hummers."""
    b = fp.Builder([])
    amber = lambda u, v, p: (*tint((0.42, 0.17, 0.04), (0.85, 0.47, 0.13), 0.5 + 0.5 * pnoise(p * 1.1)), 0.10)
    core = lambda u, v, p: (0.75, 0.16, 0.01, 0.9)
    r = random.Random(5)
    holes = 0
    for _ in range(4000):
        if holes >= 62:
            break
        a = r.uniform(0, math.tau)
        d = r.uniform(MESA_R - 6, MESA_R + 14)
        x, y = MESA.x + math.cos(a) * d, MESA.y + math.sin(a) * d
        z = H(x, y)
        if pk.near(F["slope"], x, y) < 1.2 or z < RIM + 2:
            continue
        out = Vector((math.cos(a), math.sin(a), r.uniform(-0.1, 0.25))).normalized()
        R = r.uniform(0.6, 1.5) if holes > 7 else r.uniform(2.2, 3.6)
        mt = Matrix.Translation(Vector((x, y, z)) + out * 0.6) @ out.to_track_quat("Z", "Y").to_matrix().to_4x4()
        wob = lambda p, u, v, s=holes: p * (1 + 0.13 * math.sin(v * math.tau * 3 + s) + 0.08 * math.sin(v * math.tau * 7 + s * 2))
        fp.lathe(b, [(R * 1.9, -R * 0.9), (R * 1.6, 0), (R * 1.25, R * 0.45), (R, R * 0.4), (R * 0.85, -R * 0.1)], "Resin", mt, 26, amber, wob)
        fp.lathe(b, [(R * 0.9, -R * 0.1), (0, -R * 0.35)], "Resin", mt, 26, core, wob)
        for k in range(r.randint(2, 5)):  # nacieki
            aa = r.uniform(-1, 1)
            sd = Vector((-math.sin(a), math.cos(a), 0)) * aa * R
            pts = [Vector((x, y, z)) + out * 1.0 + sd - Z * R * 0.8]
            for i in range(6):
                q = pts[-1] - Z * R * r.uniform(0.5, 0.9) + out * 0.25
                q.z = max(q.z, H(q.x, q.y))
                pts.append(q)
            fp.tube(b, pts, [R * 0.24, R * 0.2, R * 0.17, R * 0.15, R * 0.13, R * 0.14, R * 0.19], "Resin", seg=8, color=amber)
        if holes < 7:
            light(Vector((x, y, z)) + out * 4, (1.0, 0.5, 0.15), 500, 1600)
        holes += 1
    print("mesa holes", holes)
    # plastry na szczycie
    for k in range(20):
        a, d = r.uniform(0, math.tau), r.uniform(0, MESA_R * 0.75)
        x, y = MESA.x + math.cos(a) * d, MESA.y + math.sin(a) * d
        hh = r.uniform(3, 9)
        fp.lathe(b, [(hh * 0.4, -1), (hh * 0.34, hh * 0.3), (hh * 0.2, hh * 0.7), (hh * 0.09, hh), (0, hh * 1.04)], "Resin", pk.T((x, y, H(x, y))), 18, amber,
                 lambda p, u, v, s=k: p * (1 + 0.12 * math.sin(u * 40) + 0.06 * math.sin(v * 25 + s)))
    b.finish("Hive")
    # Hummers: nasionko z jednym skrzydłem, lecą kluczami
    w = fp.Builder([])
    for flock in range(11):
        a, d = r.uniform(0, math.tau), r.uniform(MESA_R + 6, MESA_R + 24)
        c = Vector((MESA.x + math.cos(a) * d, MESA.y + math.sin(a) * d, RIM + r.uniform(16, 48)))
        t = Vector((-math.sin(a), math.cos(a), r.uniform(-0.2, 0.2)))
        for i in range(13):
            s = (i + 1) // 2 * (1 if i % 2 else -1)
            p = c - t * abs(s) * 1.5 + Vector((math.cos(a), math.sin(a), 0)) * s * 1.1 + Z * r.uniform(-0.4, 0.4)
            pk.blob(w, p, 0.22, "Resin", core, 8, 1.3)
            sp = r.uniform(0, math.tau)
            dr = Vector((math.cos(sp), math.sin(sp), 0.25))
            sd = Vector((-math.sin(sp), math.cos(sp), 0))
            w.grid(lambda u, v: p + dr * u * 1.3 + sd * (v - 0.5) * 0.5 * math.sin(math.pi * (0.15 + 0.8 * u)), 6, 2, "SGrass",
                   color=lambda u, v, q: (0.95, 0.8, 0.5, 0.6))
    w.finish("Hummers")


def arena_props():
    for k in range(8):
        a = k / 8 * math.tau + 0.62
        chime(ARENA.x + math.cos(a) * 19.5, ARENA.y + math.sin(a) * 19.5, 7.5)
    for k in range(4):
        a = k / 4 * math.tau + 0.75
        dullstone(ARENA.x + math.cos(a) * 11.5, ARENA.y + math.sin(a) * 11.5, 2.6, k)
    # pod szkłem podłogi: zwinięte światło (coś tam jest)
    b = fp.Builder([])
    pts = []
    for i in range(60):
        t = i / 59
        a = t * 8.5
        rr = 3.0 + 11.0 * t
        pts.append(Vector((ARENA.x + math.cos(a) * rr, ARENA.y + math.sin(a) * rr * 0.8, H(ARENA.x, ARENA.y) + 0.02)))
    for i in range(0, 59, 3):
        p, q = pts[i], pts[i + 1]
        d = (q - p).normalized()
        s = Vector((-d.y, d.x, 0))
        w = 0.5 * math.sin(math.pi * clamp01(0.1 + i / 59 * 0.9)) + 0.15
        b.grid(lambda u, v: p + d * (u - 0.5) * 2.3 + s * (v - 0.5) * 2 * w * math.sin(math.pi * clamp01(0.06 + u * 0.88)) + Z * 0.03, 8, 4, "UnderGlow",
               color=lambda u, v, c: (1, 1, 1, 1))
    b.finish("UnderLight")


pk.emit_mat("UnderGlow", (0.12, 0.45, 0.75), 0.7, 2.2)


def chain_row():
    """Rząd Chime'ów na dnie kanionu A: bohaterowie kadru floor i GIF-a."""
    out = []
    pts = path3("A")
    for i, (t, side) in enumerate([(0.955, 0.9), (0.925, 0.55), (0.865, -0.6), (0.805, 0.6), (0.745, -0.55), (0.685, 0.55)]):
        p, d, nr = at(pts, t)
        q = p + nr * side * CANYONS["A"][1]
        hh = (6.0, 5.0, 6.5, 5.2, 7.5, 6.0)[i]
        chime(q.x, q.y, hh)
        out.append((Vector((q.x, q.y, H(q.x, q.y))), hh))
    return out


def motes():
    b = fp.Builder([])
    cams = [Vector(v["cam"]) for v in FR.values()]
    for c in cams:
        for _ in range(170):
            p = c + Vector((rng.uniform(-34, 34), rng.uniform(-34, 34), rng.uniform(-6, 12)))
            if min((p - q).length for q in cams) < 7 or p.z < H(p.x, p.y) + 0.3:
                continue
            pk.blob(b, p, rng.uniform(0.018, 0.05), "Mote", pk.const((1, 1, 1)), 4)
    b.finish("Motes")


def arcs():
    """Małe wyładowania między ostrzami Great Chord."""
    b = fp.Builder([])
    r = random.Random(3)
    for k in range(9):
        a0 = math.radians(r.uniform(100, 168))
        rr = BASIN_R - 1.5
        p = Vector((BASIN.x + math.cos(a0) * rr, BASIN.y + math.sin(a0) * rr, r.uniform(14, 34)))
        a1 = a0 + r.choice((-1, 1)) * r.uniform(0.1, 0.22)
        q = Vector((BASIN.x + math.cos(a1) * rr, BASIN.y + math.sin(a1) * rr, p.z + r.uniform(-4, 5)))
        pts = [p.lerp(q, i / 10) + Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1))) * (0.65 if 0 < i < 10 else 0) for i in range(11)]
        fp.tube(b, pts, [0.06] * 11, "Spark", seg=4)
    b.finish("Arcs")


def far_mesas():
    """Horyzont poza mapą: schodkowe mesy w oddali."""
    b = fp.Builder([])
    r = random.Random(12)
    b.grid(lambda u, v: Vector((math.cos(v * math.tau), math.sin(v * math.tau), 0)) * (1 + 2000 * u) + Z * (-8 + 34 * smooth(0.1, 0.3, u)), 40, 48, "Far",
           color=lambda u, v, p: (0.34, 0.34, 0.48, 0))
    for k in range(64):
        a = k / 64 * math.tau + r.uniform(-.05, .05)
        d = r.choice((330, 430, 560, 720)) * r.uniform(0.9, 1.1)
        R, hh = r.uniform(28, 80), r.uniform(35, 120) * (0.6 + d / 900)
        haze = smooth(250, 800, d)
        c1, c2 = tint((0.22, 0.18, 0.34), (0.42, 0.52, 0.62), haze), tint((0.36, 0.28, 0.46), (0.5, 0.6, 0.68), haze)
        prof = [(R * 1.35, -20), (R * 1.15, hh * 0.25), (R, hh * 0.3), (R * 0.95, hh * 0.62), (R * 0.8, hh * 0.66), (R * 0.75, hh), (0, hh + 2)]
        fp.lathe(b, prof, "Far", pk.T((math.cos(a) * d, math.sin(a) * d, RIM - 10)), 40,
                 lambda u, v, p, c1=c1, c2=c2: (*tint(c1, c2, 0.5 + 0.5 * math.sin(p.z * 0.35)), 0),
                 lambda p, u, v, s=k: Vector((p.x * (1 + 0.22 * pnoise((math.cos(v * math.tau) * 2, math.sin(v * math.tau) * 2, s)) + 0.05 * math.sin(v * 120)),
                                              p.y * (1 + 0.22 * pnoise((math.cos(v * math.tau) * 2, math.sin(v * math.tau) * 2, s)) + 0.05 * math.sin(v * 120)), p.z)))
    o = b.finish("FarMesas")
    return o


pk.vc_mat("Far", rough=0.95)


def pad():
    b = fp.Builder([])
    z = H(PAD.x, PAD.y)
    fp.lathe(b, [(0.0, 0.0), (4.6, 0.0), (4.6, 0.25), (4.2, 0.35), (0.0, 0.35)], "PadMetal", pk.T((PAD.x, PAD.y, z - 0.1)), seg=40, color=pk.const((1, 1, 1)))
    for k in range(12):
        a = k / 12 * math.tau
        pk.blob(b, Vector((PAD.x + math.cos(a) * 4.35, PAD.y + math.sin(a) * 4.35, z + 0.27)), 0.09, "PadLight", pk.const((1, 1, 1)), seg=6)
    b.finish("Pad")


# ---------------------------------------------------------------- kadry

FR = {}


def define_frames():
    def g(x, y, up):
        return (x, y, H(x, y) + up)
    # 1: krawędź nad rozlewiskiem, farmer z tyłu, Great Chord po drugiej stronie
    e = Vector((20.0, -40.0))
    while H(e.x, e.y) > RIM - 4 and e.y < -10:
        e.y += 0.5
    p = Vector((e.x, e.y - 1.8))
    FR["rim"] = dict(player=p, face=Vector((-0.3, 1, 0)), cam=(p.x + 3.5, p.y - 9.0, H(p.x, p.y) + 7.5), target=(p.x - 9.0, p.y + 45, 31.0), lens=20,
                     grass=((p.x, p.y - 2), 11))
    # 2: dno kanionu A, widok ku rozlewisku
    pts = path3("A")
    q, d, nr = at(pts, 0.60)
    c = q + nr * 2.0
    f = q + d * 9.0 - nr * 1.2
    t, _, _ = at(pts, 1.0)
    FR["floor"] = dict(player=f, face=Vector((d.x, d.y, 0)), cam=g(c.x, c.y, 3.2), target=(t.x - 14, t.y + 2, 15.0), lens=22, grass=((f.x, f.y), 13))
    # 3: cztery rodzaje kryształów na równym dnie rozlewiska
    r0 = Vector((14.0, 4.0))
    FR["reading"] = dict(player=r0 + Vector((-0.4, -2.2)), face=Vector((0.2, 1, 0)), cam=(r0.x, r0.y - 13.5, H(r0.x, r0.y) + 3.4), target=(r0.x, r0.y + 3, H(r0.x, r0.y) + 2.0),
                         lens=27, grass=((r0.x, r0.y), 14))
    # 4: Great Chord z dna
    p = Vector((10.0, 23.0))
    FR["chord"] = dict(player=p + Vector((-6.5, 7.0)), face=Vector((-0.6, 0.8, 0)), cam=g(p.x + 3, p.y - 5, 3.6), target=(-16.0, 52.0, 18.0), lens=16, grass=((p.x - 5, p.y + 8), 12))
    # 5: Mesa Ula z płaskowyżu
    p = Vector((-62.0, 40.0))
    best = min(((x, y) for x in range(-100, -44, 3) for y in range(6, 60, 3)
                if H(x, y) > RIM - 3 and 70 < (Vector((x, y)) - MESA).length < 80), key=lambda c_: F["slope"][int((c_[0] + HALF) / STEP), int((c_[1] + HALF) / STEP)] + abs(c_[0] + 62) * 0.01)
    p = Vector(best)
    print("mesa view", best)
    to = (MESA - p).normalized()
    c = p - to * 10 + Vector((to.y, -to.x)) * 3
    FR["mesa"] = dict(player=p, face=Vector((to.x, to.y, 0)), cam=(c.x, c.y, max(H(c.x, c.y), H(p.x, p.y)) + 4.0), target=(MESA.x, MESA.y, RIM + 14), lens=16, grass=((p.x, p.y), 14))
    # 6: amfiteatr
    en, d, nr = at(path3("D"), 0.78)
    FR["arena"] = dict(player=en + d * 12.0, face=Vector((d.x, d.y, 0)), cam=g(en.x, en.y, 6.5), target=(ARENA.x + 4, ARENA.y, 4.0), lens=20, grass=((en.x, en.y), 5))
    # 9: GIF, widok na rząd Chime'ów
    q, d, nr = at(pts, 0.57)
    FR["chain"] = dict(player=q + d * 21.0 - nr * 0.5, face=Vector((d.x, d.y, 0)), cam=g(q.x + nr.x * 1.5, q.y + nr.y * 1.5, 10.5), target=(t.x - 22, t.y - 10, 1.0), lens=25, grass=((f.x, f.y), 8))
    for v in FR.values():
        KEEP.append((v["player"], 1.6))
        KEEP.append((Vector(v["cam"][:2]), 4.5))
        a, b_ = Vector(v["cam"][:2]), v["player"]
        for k in range(1, 4):
            KEEP.append((a.lerp(b_, k / 4), 1.8))
    KEEP.append((r0, 11.0))
    KEEP.append((FR["chain"]["player"], 9.0))


def reading_set():
    r0 = Vector((14.0, 4.0))
    dullstone(r0.x - 7.6, r0.y + 1.5, 2.9, 11)
    chime(r0.x - 3.1, r0.y + 2.0, 5.6)
    vein(r0.x + 2.6, r0.y + 1.4, 2.1)
    z = H(r0.x + 7, r0.y) + 1.9
    return shardwalk(Vector((r0.x + 5.2, r0.y - 1.8, z)), Vector((r0.x + 10.5, r0.y + 4.5, z + 0.4)), 6, 1.7, 0.3, 4)


def farmer():
    """Farmer z gry (farmer_b): poza T z kontraktu, ręce opuszczone do szkicu."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(fp.ROOT, "art", "models", "chars", "farmer", "farmer_b.glb"))
    new = [o for o in bpy.data.objects if o not in before]
    rig = pk.link(bpy.data.objects.new("PlayerRig", None))
    for o in new:
        if o.parent is None:
            o.parent = rig
        if o.type == "ARMATURE":
            o.animation_data_clear()
            for side, s in (("Left", 1), ("Right", -1)):
                b = o.pose.bones.get(side + "UpperArm")
                lo = o.pose.bones.get(side + "LowerArm")
                if b:
                    b.matrix = Matrix.Translation(b.head) @ Matrix.Rotation(s * 1.25, 4, "Y") @ Matrix.Translation(-b.head) @ b.matrix
                    bpy.context.view_layer.update()
                if lo:
                    lo.matrix = Matrix.Translation(lo.head) @ Matrix.Rotation(-0.35, 4, "X") @ Matrix.Translation(-lo.head) @ lo.matrix
                    bpy.context.view_layer.update()
        if o.type == "MESH" and o.name.startswith("Icosphere"):
            o.hide_render = True
    return rig


# ---------------------------------------------------------------- światło

LAMPS = []


def build_lights():
    for (p, c, day, night) in LIGHTS:
        l = bpy.data.lights.new("Glow", "POINT")
        l.color = c
        l.shadow_soft_size = 1.0
        l.use_shadow = False
        l.specular_factor = 0.0
        o = pk.link(bpy.data.objects.new("Glow", l))
        o.location = p
        LAMPS.append((o, day, night))
    print("lights", len(LAMPS))


def sky_clouds():
    """Pasma burzowych chmur: rozciągnięty szum przyciemnia i rozświetla niebo."""
    nt = scene.world.node_tree
    bg = pk.SKY["bg"]
    src = bg.inputs["Color"].links[0].from_socket
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (2.2, 2.2, 9.0); mp.inputs["Rotation"].default_value = (0.12, 0.08, 0)
    nt.links.new(tc.outputs["Generated"], mp.inputs["Vector"])
    nz = nt.nodes.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 1.3; nz.inputs["Detail"].default_value = 7.0
    nz.inputs["Distortion"].default_value = 0.6
    nt.links.new(mp.outputs[0], nz.inputs["Vector"])
    k = pk.map_range(nt, nz.outputs["Fac"], 0.42, 0.68, 1.12, 0.42)
    sc = nt.nodes.new("ShaderNodeVectorMath"); sc.operation = "SCALE"
    nt.links.new(src, sc.inputs[0]); nt.links.new(k, sc.inputs["Scale"])
    nt.links.new(sc.outputs[0], bg.inputs["Color"])


def mode(name, env, helmet):
    pk.set_mode("night" if name == "night" else "day", env, helmet)
    bg, sun, so = env
    vol = pk.HAZE_VOL
    pk.SKY["aurora"].default_value = 0.0
    if name == "day":
        hz, zn, k = (0.50, 0.86, 0.72), (0.07, 0.17, 0.52), 0.95
        sun.energy, sun.color, d = 5.0, (1.0, 0.86, 0.74), (-0.62, 0.42, -0.62)
        vol.inputs["Color"].default_value = (0.45, 0.78, 0.82, 1)
        vol.inputs["Density"].default_value = 0.0011
    elif name == "storm":
        hz, zn, k = (0.28, 0.62, 0.52), (0.07, 0.10, 0.24), 0.75
        sun.energy, sun.color, d = 2.2, (0.75, 0.95, 0.9), (-0.55, -0.35, -0.75)
        vol.inputs["Color"].default_value = (0.4, 0.55, 0.7, 1)
        vol.inputs["Density"].default_value = 0.0018
    else:
        hz, zn, k = (0.03, 0.06, 0.09), (0.006, 0.008, 0.03), 1.0
        sun.energy, sun.color, d = 0.35, (0.6, 0.7, 1.0), (0.35, 0.5, -0.7)
        vol.inputs["Color"].default_value = (0.25, 0.45, 0.7, 1)
        vol.inputs["Density"].default_value = 0.0012
    pk.sk(pk.SKY["mix"], "A").default_value = (*hz, 1)
    pk.sk(pk.SKY["mix"], "B").default_value = (*zn, 1)
    bg.inputs["Strength"].default_value = k
    so.rotation_euler = Vector(d).to_track_quat("-Z", "Y").to_euler()
    for o, day, night in LAMPS:
        o.data.energy = night if name == "night" else day
    helmet.data.energy = 40.0 if name == "night" else 0.0


# ---------------------------------------------------------------- GIF: strzał -> łańcuch fal -> kładka

def render_chain(cam, player, helmet, env, chimes, walk):
    v = FR["chain"]
    mode("night", env, helmet)
    pk.place(player, helmet, v)
    pk.aim(cam, v)
    fx = []
    order = list(reversed(chimes))  # od farmera ku rozlewisku
    for (p, hh) in order:
        b = fp.Builder([])
        fp.lathe(b, [(0.94, 0.0), (0.97, 0.10), (1.0, 0.0), (0.97, -0.04), (0.94, 0.0)], "Ring", Matrix(), 64, pk.const((1, 1, 1), 1))
        ring = b.finish("Wave")
        s = Shards()
        s.prism(Vector((0, 0, -0.35)), Z, hh + 0.4, hh * 0.2, (0.6, 1, 1), 3.0, tip=0.2, taper=0.96, rnd=random.Random(2))
        fl = s.build("Flash", "Spark")
        fl.location = p
        l = bpy.data.lights.new("FlashL", "POINT"); l.color = (0.4, 0.95, 1.0); l.use_shadow = False
        lo = pk.link(bpy.data.objects.new("FlashL", l)); lo.location = p + Z * hh * 0.6
        ring.location = p + Z * 0.5
        fx.append((ring, fl, l))
    # smuga strzału
    b = fp.Builder([])
    a = Vector((v["player"].x, v["player"].y, H(v["player"].x, v["player"].y) + 1.3))
    t = order[0][0] + Z * order[0][1] * 0.55
    fp.tube(b, [a, t], [0.03, 0.05], "Spark", seg=5)
    shot = b.finish("Shot")
    frames = os.path.join(pk.SKETCH_DIR, "_canyon_frames")
    os.makedirs(frames, exist_ok=True)
    rx, ry, sm = scene.render.resolution_x, scene.render.resolution_y, scene.eevee.taa_render_samples
    scene.render.resolution_x, scene.render.resolution_y, scene.eevee.taa_render_samples = 800, 450, 16
    fps, n = 12, 24 if FAST else 60
    for i in range(n):
        tt = i / fps * (60 / n)
        shot.hide_render = not (0.25 <= tt < 0.42)
        for k, (ring, fl, l) in enumerate(fx):
            t0 = 0.35 + k * 0.5           # ładuje się, po chwili fala
            ch = clamp01((tt - t0) / 0.45)
            w = (tt - t0 - 0.45) / 0.75
            flash = ch * ch if w < 0 else max(0.0, 1 - w * 1.4)
            fl.hide_render = flash < 0.05
            kk = 0.9 + 0.12 * flash
            fl.scale = (kk * flash ** 0.4 + 0.01, kk * flash ** 0.4 + 0.01, kk)
            l.energy = 2600 * flash
            on = 0 < w < 1
            ring.hide_render = not on
            if on:
                r = 0.8 + 8.2 * (1 - (1 - w) ** 1.6)
                ring.scale = (r, r, 3.2 * (1 - w) + 0.3)
        order_k = smooth(2.6, 3.3, tt) * (1 - smooth(4.5, 4.95, tt))
        for o in walk:
            set_walk(o, lerp(0.0, 1.0, order_k))
        scene.render.filepath = os.path.join(frames, f"f{i:03d}.png")
        bpy.ops.render.render(write_still=True)
    scene.render.resolution_x, scene.render.resolution_y, scene.eevee.taa_render_samples = rx, ry, sm
    gif = os.path.join(pk.SKETCH_DIR, "canyons_9_chain.gif")
    subprocess.run([shutil.which("ffmpeg"), "-y", "-loglevel", "error", "-framerate", str(round(fps * n / 60)), "-i", os.path.join(frames, "f%03d.png"),
                    "-vf", "split[a][b];[a]palettegen[p];[b][p]paletteuse=dither=bayer:bayer_scale=3", gif], check=True)
    for nm, i in (("a", int(n * 0.28)), ("b", int(n * 0.72))):
        shutil.copy(os.path.join(frames, f"f{i:03d}.png"), os.path.join(pk.SKETCH_DIR, f"canyons_9_chain_frame_{nm}.png"))
    shutil.rmtree(frames, ignore_errors=True)
    print("gif", gif)


def main():
    build_heights()
    define_frames()
    terrain()
    pts_a = path3("A")
    chimes = chain_row()
    read_walk = reading_set()
    # kładka nad kanionem w kadrze floor i w GIF-ie: od półki do półki
    p, d, nr = at(pts_a, 0.775)
    p3 = Vector((p.x, p.y, 5.2)); n3 = Vector((nr.x, nr.y, 0))
    walk = shardwalk(p3 - n3 * 13.0, p3 + n3 * 13.0, 13, 2.6, 0.12, 8)
    great_chord()
    arena_props()
    mesa_ula()
    for (nm, t, hh, r, w) in (("A", 0.42, 6, 3.4, 27), ("B", 0.60, 7, 3.6, 26), ("C", 0.42, 5, 3.0, 27), ("B", 0.22, 5, 3.0, 26)):
        p, d, nr = at(path3(nm), t)
        a, b_ = p + nr * w, p - nr * w
        arch(Vector((a.x, a.y, H(a.x, a.y))), Vector((b_.x, b_.y, H(b_.x, b_.y))), hh, r, hh + r)
    # kolejne Chime'y, żyły, Dullstone i Shardbursty na dnie
    for nm in CANYONS:
        pts = path3(nm)
        for k in range(16):
            p, d, nr = at(pts, rng.uniform(0.06, 0.92))
            q = p + nr * rng.uniform(-0.85, 0.85) * CANYONS[nm][1]
            if not free(q.x, q.y, 2) or pk.near(F["ramp"], q.x, q.y) > 0.1 or H(q.x, q.y) > 8 or pk.near(F["glass"], q.x, q.y) > 0.05:
                continue
            if any((Vector(c[0][:2]) - q).length < 6 for c in chimes):
                continue
            kind = k % 4
            if kind < 2:
                chime(q.x, q.y, rng.uniform(3.5, 7), lit=k % 3 == 0)
            elif kind == 2:
                vein(q.x, q.y, rng.uniform(1.0, 1.5))
            else:
                dullstone(q.x, q.y, rng.uniform(1.6, 3.0), k)
                shardburst(q.x + 3, q.y + 1, rng.uniform(0.8, 1.2))
    for k in range(9):
        a, rr = rng.uniform(-2.8, 0.8), rng.uniform(16, 31)
        x, y = BASIN.x + math.cos(a) * rr, BASIN.y + math.sin(a) * rr
        if free(x, y, 3):
            chime(x, y, rng.uniform(4, 9), lit=k % 2 == 0)
    fr = FR["rim"]["player"]
    for (x, y, h) in ((fr.x - 9.5, fr.y - 1.5, 8.0), (fr.x + 14, fr.y + 0.5, 7.0)):
        bloodsap(x, y, h, int(h * 10))
        KEEP.append((Vector((x, y)), 2))
    shardburst(fr.x + 5.2, fr.y - 1.0, 1.1)
    mp = FR["mesa"]["player"]
    bloodsap(mp.x - 3, mp.y + 17, 7.0, 77)
    k = 0
    for _ in range(2000):
        if k >= (12 if FAST else 34):
            break
        x, y = rng.uniform(-170, 170), rng.uniform(-170, 170)
        if H(x, y) > RIM - 4 and pk.near(F["slope"], x, y) < 0.3 and free(x, y, 7) and (Vector((x, y)) - PAD).length > 14 and (Vector((x, y)) - MESA).length > 60:
            bloodsap(x, y, rng.uniform(5, 9), k)
            k += 1
    wall_crystals()
    prismvines()
    scatter()
    arcs()
    motes()
    pad()
    far_mesas()
    CR.build("Crystals", "Crystal"); DU.build("Dullstones", "Dull"); RK.build("Rocks", "CRock")
    build_lights()
    haze = pk.box_obj("Haze", (0, 0, 60), (440, 440, 150), 0.0, pk.M_HAZE)
    env = pk.world_and_sun()
    sky_clouds()
    pk.setup_render()
    try:
        scene.eevee.shadow_pool_size = "512"
    except Exception as e:
        print(e)
    player = farmer()
    hl = bpy.data.lights.new("HelmetLamp", "POINT")
    hl.color, hl.shadow_soft_size = (1.0, 0.92, 0.75), 0.3
    helmet = pk.link(bpy.data.objects.new("HelmetLamp", hl))
    cam = pk.link(bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")))
    cam.data.clip_end = 3000
    if not FAST:
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(fp.ROOT, "art", "source", "crystal_canyons.blend"), compress=True)
    pre = "_fast_" if FAST else ""
    for key, view, md, fn in (("rim", "rim", "day", "1_rim_day"), ("floor", "floor", "day", "2_floor_day"), ("reading", "reading", "day", "3_reading"),
                              ("chord", "chord", "day", "4_great_chord"), ("mesa", "mesa", "day", "5_hive_mesa"), ("arena", "arena", "storm", "6_amphitheatre_storm"),
                              ("rimnight", "rim", "night", "7_rim_night"), ("floornight", "floor", "night", "7b_floor_night")):
        if key not in VIEWS:
            continue
        mode(md, env, helmet)
        pk.place(player, helmet, FR[view])
        pk.aim(cam, FR[view])
        pk.render(pre + "canyons_" + fn + ".png")
    if "overview" in VIEWS:
        haze.hide_render = True
        mode("day", env, helmet)
        g = dict(cam=(60.0, -370.0, 385.0), target=(0, -18, 10), lens=27, player=None)
        pk.place(player, helmet, g)
        pk.aim(cam, g)
        pk.render(pre + "canyons_8_overview.png")
        haze.hide_render = False
    if "chain" in VIEWS:
        render_chain(cam, player, helmet, env, chimes, walk)


if __name__ == "__main__":
    main()
