"""Szkic Jaskiń Lawowych (etap 1, "Gardło Wulkanu"): bryły + rendery nastroju do akceptacji (to nie są modele do gry).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/lava_caves_sketch.py -- [widoki...]

Widoki: shaft, reading, falls, island, lake, arena, light, overview, flow (bez argumentów wszystkie).
Env SKETCH_FAST=1 = mały podgląd (szybko).
Wynik: art/source/sketches/lava_*.png (+ lava_9_flow.gif), źródło art/source/lava_caves.blend.
Plan: docs/Jaskinie_Lawowe_plan.md.

Teren liczy się tak, jak ma się liczyć w grze: układ komór i korytarzy -> pole "ile metrów do ściany" -> dwie mapy
wysokości (podłoga i strop). Ściana jest tam, gdzie obie się spotykają. Blask lawy na skale to pole odległości od lawy
zapisane w kolorze wierzchołków (w grze to samo policzy shader), a nie dziesiątki świateł.
"""
import bpy, bmesh, math, os, random, sys, subprocess, shutil, tempfile
import numpy as np
from mathutils import Vector, Matrix
from mathutils.noise import noise as pnoise, fractal

sys.path.insert(0, os.path.dirname(__file__))
import forest_props as fp  # noqa: E402  (czyści scenę; bierzemy Builder, tube, lathe)

ROOT, SKETCH_DIR, FAST, M = fp.ROOT, fp.SKETCH_DIR, fp.FAST, fp.M
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ALL_VIEWS = ["shaft", "reading", "falls", "island", "lake", "arena", "light", "overview", "flow"]
VIEWS = [a for a in ARGV if a in ALL_VIEWS] or ALL_VIEWS
scene = bpy.context.scene
V = Vector

SIZE = 400.0
HALF = SIZE / 2
N = 320 if FAST else 560
STEP = SIZE / N

# komory: x, y, promień, podłoga, wysokość stropu
CH = {
    "pad": (0, -152, 27, 30, 26),
    "read": (-82, -92, 27, 26, 18),
    "east": (88, -98, 27, 24, 18),
    "falls": (8, 4, 50, 14, 46),
    "lava": (122, 14, 50, 5, 34),
    "lake": (-134, 34, 40, 7, 24),
    "west": (-62, 108, 28, 6, 18),
    "arena": (34, 138, 31, 0, 30),
    "north": (134, 118, 25, 3, 18),
}
# korytarze: komory, punkt pośredni, pół szerokości, wysokość
LINKS = [
    ("pad", "falls", (2, -85), 9.5, 13), ("pad", "read", (-48, -138), 6.5, 10), ("pad", "east", (52, -140), 6.5, 10),
    ("read", "falls", (-58, -42), 7, 11), ("read", "lake", (-138, -38), 6.5, 10), ("east", "lava", (128, -52), 7, 11),
    ("falls", "lava", (66, 2), 13, 15), ("falls", "west", (-52, 58), 7, 11), ("lake", "west", (-112, 92), 6.5, 10),
    ("west", "arena", (-12, 136), 7, 11), ("lava", "north", (148, 74), 7, 11), ("north", "arena", (84, 146), 7, 11),
    ("falls", "lake", (-72, 12), 6.5, 10),
]
RIVER = [(6, 36), (14, 27), (26, 15), (42, 8), (58, 9), (74, 10), (92, 14), (104, 16)]
RIVER_W = 4.6
ISLAND = V((122.0, 20.0))
LAVA_R = 39.0          # jezioro lawy
WATER_C, WATER_R = V((-140.0, 40.0)), 27.0

GLOWS = []
ANIM = {}


# ---------------------------------------------------------------- liczby

def clamp01(x):
    return 0.0 if x < 0 else (1.0 if x > 1 else x)


def lerp(a, b, t):
    return a + (b - a) * t


def smooth(e0, e1, x):
    t = clamp01((x - e0) / (e1 - e0))
    return t * t * (3 - 2 * t)


def nps(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def nnoise(x, y, z, seed=0):
    """Szum wartości 3D dla całych tablic, ok. -1..1."""
    xi, yi, zi = np.floor(x).astype(np.int64), np.floor(y).astype(np.int64), np.floor(z).astype(np.int64)
    xf, yf, zf = x - xi, y - yi, z - zi
    u, v, w = (t * t * (3 - 2 * t) for t in (xf, yf, zf))

    def h(a, b, c):
        n = (a * 374761393 + b * 668265263 + c * 2147483647 + seed * 1274126177) & 0xFFFFFFFF
        n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
        return ((n ^ (n >> 16)) & 0xFFFF) / 32767.5 - 1.0
    out = 0.0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                k = (u if dx else 1 - u) * (v if dy else 1 - v) * (w if dz else 1 - w)
                out = out + k * h(xi + dx, yi + dy, zi + dz)
    return out


def nfbm(x, y, z, scale, octaves=4, seed=0):
    s, a, t = 0.0, 1.0, 0.0
    for o in range(octaves):
        s = s + a * nnoise(x * scale, y * scale, z * scale, seed + o)
        t += a
        a *= 0.5
        scale *= 2.03
    return s / t


def catmull(ctrl, per):
    pts = [V((c[0], c[1])) for c in ctrl]
    out = []
    for i in range(len(pts) - 1):
        p0, p1, p2, p3 = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for k in range(per):
            t = k / per
            out.append(0.5 * ((p1 * 2.0) + (p2 - p0) * t + (p0 * 2.0 - p1 * 5.0 + p2 * 4.0 - p3) * t * t
                              + (p1 * 3.0 - p0 - p2 * 3.0 + p3) * t ** 3))
    out.append(pts[-1].copy())
    return out


def poly_field(X, Y, pts):
    best, sb, cum = np.full(X.shape, 1e9), np.zeros(X.shape), 0.0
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
    return best, sb / cum


def bil(a, x, y):
    fx = min(max((x + HALF) / STEP, 0.0), N - 1e-6)
    fy = min(max((y + HALF) / STEP, 0.0), N - 1e-6)
    i, j = int(fx), int(fy)
    u, v = fx - i, fy - j
    return float(a[i, j] * (1 - u) * (1 - v) + a[i + 1, j] * u * (1 - v) + a[i, j + 1] * (1 - u) * v
                 + a[i + 1, j + 1] * u * v)


def T(v):
    return Matrix.Translation(V(v))


def rot(a, axis="Z"):
    return Matrix.Rotation(a, 4, axis)


# ---------------------------------------------------------------- teren

F = {}


def H(x, y):
    return bil(F["floor"], x, y)


def CEIL(x, y):
    return bil(F["ceil"], x, y)


def OPEN(x, y):
    return bil(F["open"], x, y)


def LAVA_D(x, y):
    return bil(F["lava_d"], x, y)


def build_fields():
    ax = np.linspace(-HALF, HALF, N + 1)
    X, Y = np.meshgrid(ax, ax, indexing="ij")
    F["X"], F["Y"] = X, Y
    Z0 = np.zeros_like(X)
    wob = nfbm(X, Y, Z0, 1 / 26, 4, 3)
    feats = []   # (otwartość w m, podłoga, strop, promień zaokrąglenia)
    for key, (x, y, r, z, h) in CH.items():
        d = np.hypot(X - x, Y - y)
        feats.append((r - d + wob * r * 0.2, np.full(X.shape, float(z)), h, r * 0.62))
    for a, b, mid, w, h in LINKS:
        A, B = CH[a], CH[b]
        pts = catmull([A[:2], mid, B[:2]], 10)
        d, s = poly_field(X, Y, pts)
        # podłoga równa w komorach, spadek tylko w korytarzu
        L = sum((q - p).length for p, q in zip(pts[:-1], pts[1:]))
        t = np.clip((s * L - A[2] * 0.75) / max(1.0, L - (A[2] + B[2]) * 0.75), 0, 1)
        feats.append((w - d + wob * 2.6, A[3] + (B[3] - A[3]) * t, h, w * 1.0))
    K = 0.35
    mx = np.max([f[0] for f in feats], axis=0)
    W = sum(np.exp(K * (f[0] - mx)) for f in feats)
    op = mx + np.log(W) / K * 0.6
    base = sum(np.exp(K * (f[0] - mx)) * f[1] for f in feats) / W
    hh = sum(np.exp(K * (f[0] - mx)) * f[2] for f in feats) / W
    ro = sum(np.exp(K * (f[0] - mx)) * f[3] for f in feats) / W
    # podłoga
    rough = nfbm(X, Y, Z0, 1 / 11, 4, 11)
    flat = np.ones_like(X)
    for c, r in ((CH["pad"], 9), (CH["arena"], 20)):
        flat = np.minimum(flat, 0.25 + 0.75 * nps(r * 0.7, r * 1.4, np.hypot(X - c[0], Y - c[1])))
    floor = base + rough * 1.3 * flat + 2.6 * (1 - nps(0, 5.5, op)) ** 2
    # lawa: rzeka i jezioro
    riv = catmull(RIVER, 8)
    rd, rs = poly_field(X, Y, riv)
    rw = RIVER_W * (1 + 0.35 * nfbm(X, Y, Z0, 1 / 14, 2, 21)) + 4.5 * (1 - nps(0.0, 0.2, rs))
    ld = np.hypot(X - ISLAND.x, (Y - ISLAND.y) * 1.08) - LAVA_R * (1 + 0.12 * nfbm(X, Y, Z0, 1 / 24, 3, 22))
    lava_d = np.minimum(rd - rw, ld)            # < 0 w lawie
    lz_river = CH["falls"][3] - 1.5 + (CH["lava"][3] - CH["falls"][3] + 0.2) * nps(0.25, 1.0, rs)
    k = nps(-6, 6, (rd - rw) - ld)
    lava_z = lz_river * (1 - k) + (CH["lava"][3] - 1.3) * k
    bank = nps(0.0, 5.0, lava_d)
    near_l = np.where(lava_d > 0, lava_z + 0.45 + (floor - lava_z - 0.45) * bank, lava_z - 1.0 + lava_d * 0.3)
    floor = np.where(lava_d < 5.0, np.maximum(near_l, lava_z - 3.5), floor)
    # zimne jezioro
    wd = np.hypot(X - WATER_C.x, Y - WATER_C.y) - WATER_R * (1 + 0.18 * nfbm(X, Y, Z0, 1 / 18, 3, 31))
    wz = CH["lake"][3] - 0.7
    floor = np.where(wd < 4.0, np.where(wd > 0, wz + 0.15 + (floor - wz - 0.15) * nps(0, 4, wd),
                                        wz + np.maximum(wd * 0.35, -5.0)), floor)
    F["water_z"] = wz
    # strop: elipsa nad otwartością + nacieki
    t = np.clip(op / ro, 0, 1)
    prof = np.sqrt(np.clip(1 - (1 - t) ** 2.2, 0, 1))
    ridg = np.abs(nfbm(X, Y, Z0, 1 / 17, 3, 41))
    drip = np.maximum(0, nfbm(X, Y, Z0, 1 / 6, 2, 51) - 0.18)
    ceil = base + 1.2 + hh * prof * (1 - 0.28 * ridg) - drip * np.minimum(7, hh * 0.3) * nps(1, 6, op)
    floor = np.where(op < 0, floor + np.minimum(-op * 2.4, 13), floor)
    ceil = np.where(op < 0, base + 1.2 + op * 1.5, ceil)
    F.update(open=op, base=base, floor=floor, ceil=ceil, lava_d=lava_d, lava_z=lava_z, water_d=wd, river_s=rs)
    # blask lawy na skale
    F["glow"] = np.exp(-np.maximum(lava_d, 0) / 4.5) * 0.75 + np.exp(-np.maximum(lava_d, 0) / 16.0) * 0.25
    F["cold"] = np.exp(-np.maximum(wd, 0) / 9.0)


def rock_cols(P, nz, seed):
    """Bazalt: warstwy, plamy, fioletowy odcień, rdzawy nalot, popiół na płaskim."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]
    n1 = nfbm(x, y, z, 1 / 7, 4, seed)
    n2 = nfbm(x, y, z, 1 / 2.2, 3, seed + 9)
    band = 0.5 + 0.5 * np.sin(z * 1.5 + n1 * 5)
    c = np.array([0.046, 0.04, 0.054]) * (1 - band[..., None]) + np.array([0.115, 0.095, 0.125]) * band[..., None]
    c = c * (1 + 0.5 * n2[..., None])
    rust = nps(0.22, 0.5, nfbm(x, y, z, 1 / 13, 3, seed + 20))[..., None]
    c = c * (1 - rust * 0.6) + np.array([0.2, 0.07, 0.045]) * rust * 0.6
    ash = (nps(0.82, 0.97, nz) * nps(-0.25, 0.3, n1))[..., None]
    c = c * (1 - ash * 0.6) + np.array([0.2, 0.185, 0.2]) * ash * 0.6
    return np.clip(c, 0.005, 1)


def normals(h):
    gx, gy = np.gradient(h, STEP)
    k = 1 / np.sqrt(gx * gx + gy * gy + 1)
    return -gx * k, -gy * k, k


def sheet(name, P, cols, mask, keep, mat, flip=False):
    n = N + 1
    ii, jj = np.meshgrid(np.arange(N), np.arange(N), indexing="ij")
    a = (ii * n + jj)
    ok = keep[:-1, :-1] & keep[1:, :-1] & keep[1:, 1:] & keep[:-1, 1:]
    a = a[ok]
    q = np.stack([a, a + n, a + n + 1, a + 1], axis=1)
    if flip:
        q = q[:, ::-1]
    used = np.unique(q)
    remap = np.zeros(n * n, dtype=np.int64)
    remap[used] = np.arange(len(used))
    me = bpy.data.meshes.new(name)
    me.from_pydata(P.reshape(-1, 3)[used].tolist(), [], remap[q].tolist())
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    for nm, arr in (("Col", cols), ("Mask", mask)):
        full = np.concatenate([arr.reshape(-1, 3)[used], np.ones((len(used), 1))], axis=1).astype(np.float32)
        at = me.color_attributes.new(nm, "FLOAT_COLOR", "POINT")
        at.data.foreach_set("color", full.ravel())
    me.update()
    me.materials.append(mat)
    return link(bpy.data.objects.new(name, me))


def build_cave():
    X, Y, op = F["X"], F["Y"], F["open"]
    fl, ce = F["floor"], F["ceil"]
    glow, cold = F["glow"], F["cold"]
    # podłoga
    nx, ny, nz = normals(fl)
    P = np.stack([X, Y, fl], -1)
    cols = rock_cols(P, nz, 100)
    frost = nps(0.35, 0.9, cold)[..., None]
    cols = cols * (1 - frost * 0.75) + np.array([0.3, 0.45, 0.6]) * frost * 0.75
    wet = np.where(F["water_d"] < 0, 1.0, 0)[..., None]
    cols = cols * (1 - wet) + np.array([0.03, 0.14, 0.2]) * wet
    crack = nps(0.72, 0.98, glow) * nps(0.0, 0.5, F["lava_d"])
    sheet("Floor", P, cols, np.stack([glow * nps(-0.5, 0.2, F["lava_d"] + 1), cold, crack], -1), op > -9.5, M["CaveRock"])
    # dla widoku z góry: ta sama podłoga z brzegiem (ściany jak ścięte)
    # strop: punkty na stromych ścianach przesunięte w poziomie szumem 3D (półki, pęknięcia)
    nx, ny, nz = normals(ce)
    steep = nps(0.35, 0.9, 1 - nz)
    nA = nfbm(X, Y, ce, 1 / 9, 3, 61)
    nB = nfbm(X, Y * 1.0, ce * 2.4, 1 / 3.5, 3, 62)
    push = (nA * 2.2 + nB * 0.9) * steep
    P = np.stack([X + nx * push, Y + ny * push, ce + nB * 0.5 * (1 - steep)], -1)
    cols = rock_cols(P, -nz, 200)
    frost = nps(0.3, 0.9, cold)[..., None]
    cols = cols * (1 - frost * 0.6) + np.array([0.22, 0.34, 0.5]) * frost * 0.6
    up = np.exp(-np.maximum(ce - F["lava_z"], 0) / 17.0)
    pad = CH["pad"]
    hole = np.hypot(X - pad[0], Y - pad[1]) + 1.6 * nfbm(X, Y, X * 0, 1 / 5, 2, 70) < 8.6
    sheet("Ceiling", P, cols, np.stack([glow * up * 1.15, cold * 0.8, glow * 0], -1), (op > -2.5) & ~hole, M["CaveRock"], True)
    # komin szybu: od otworu w stropie do nieba
    b = fp.Builder([])
    zt = CEIL(pad[0] + 9, pad[1]) - 3

    def pos(u, v):
        a = v * math.tau
        p = V((math.cos(a), math.sin(a), 0))
        r = 10.5 - 1.5 * u + 2.2 * fractal(V((p.x * 1.6, p.y * 1.6, u * 5)), 0.6, 2.0, 4)
        return V((pad[0] + p.x * r, pad[1] + p.y * r, zt + u * 34))
    b.grid(pos, 40, 72, "Basalt", color=lambda u, v, p: bas_col(p))
    b.finish("Shaft")


def lava_sheet():
    """Lawa: ta sama siatka, wierzch na poziomie lawy; maska = ile skorupy (przejścia po skorupie)."""
    X, Y = F["X"], F["Y"]
    d = F["lava_d"]
    z = F["lava_z"] + 0.1 * nfbm(X, Y, X * 0, 1 / 4, 2, 81)
    P = np.stack([X, Y, z], -1)
    crust = np.maximum(nps(-2.6, 0.2, d) * 0.45, 0)
    for (cx, cy, r) in CRUSTS:
        crust = np.maximum(crust, 1 - nps(r * 0.6, r, np.hypot(X - cx, Y - cy) + nfbm(X, Y, X * 0, 1 / 5, 2, 82) * 2))
    hot = 0.6 * np.where(F["river_s"] < 0.3, 1 - nps(0.02, 0.3, F["river_s"]), 0) * (d < 1)
    sheet("Lava", P, np.zeros_like(P), np.stack([crust, hot, crust * 0], -1), d < 1.4, M["Lava"])


CRUSTS = [(43, 8, 6.5), (74, 11, 7.0), (100, -10, 12.0), (147, 2, 10.0)]


# ---------------------------------------------------------------- materiały

def _bsdf(m):
    return next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")


def sk(node, name, out=False):
    coll = node.outputs if out else node.inputs
    for s in coll:
        if s.name == name and getattr(s, "enabled", True) and not getattr(s, "is_unavailable", False):
            return s
    return coll[name]


def mth(nt, op, a, b=None, clamp=False):
    n = nt.nodes.new("ShaderNodeMath")
    n.operation = op
    n.use_clamp = clamp
    for i, v in enumerate((a, b)):
        if v is None:
            continue
        if isinstance(v, (int, float)):
            n.inputs[i].default_value = v
        else:
            nt.links.new(v, n.inputs[i])
    return n.outputs[0]


def mr(nt, val, a, b, c, d):
    n = nt.nodes.new("ShaderNodeMapRange")
    for k, v in (("From Min", a), ("From Max", b), ("To Min", c), ("To Max", d)):
        n.inputs[k].default_value = v
    nt.links.new(val, n.inputs["Value"])
    return n.outputs["Result"]


def mix(nt, a, b, fac, blend="MIX"):
    mx = nt.nodes.new("ShaderNodeMix")
    mx.data_type = "RGBA"
    mx.blend_type = blend
    for key, val in (("A", a), ("B", b)):
        if isinstance(val, tuple):
            sk(mx, key).default_value = (*val, 1)
        else:
            nt.links.new(val, sk(mx, key))
    if isinstance(fac, (int, float)):
        sk(mx, "Factor").default_value = fac
    else:
        nt.links.new(fac, sk(mx, "Factor"))
    return sk(mx, "Result", True)


def noise_tex(nt, vec, scale, detail=4.0, rough=0.55):
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = scale
    nz.inputs["Detail"].default_value = detail
    nz.inputs["Roughness"].default_value = rough
    nt.links.new(vec, nz.inputs["Vector"])
    return nz


def bump(nt, b, height, strength, dist=0.3):
    bp = nt.nodes.new("ShaderNodeBump")
    bp.inputs["Strength"].default_value = strength
    bp.inputs["Distance"].default_value = dist
    nt.links.new(height, bp.inputs["Height"])
    nt.links.new(bp.outputs["Normal"], b.inputs["Normal"])


def new_mat(name):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    M[name] = m
    return m, m.node_tree, _bsdf(m)


def cave_rock():
    m, nt, b = new_mat("CaveRock")
    col = nt.nodes.new("ShaderNodeVertexColor"); col.layer_name = "Col"
    msk = nt.nodes.new("ShaderNodeVertexColor"); msk.layer_name = "Mask"
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(msk.outputs["Color"], sep.inputs[0])
    tc = nt.nodes.new("ShaderNodeTexCoord")
    big = noise_tex(nt, tc.outputs["Object"], 0.55, 6.0, 0.62)
    fine = noise_tex(nt, tc.outputs["Object"], 3.2, 4.0, 0.6)
    c2 = mix(nt, col.outputs["Color"], (2.1, 2.0, 2.1), mr(nt, fine.outputs["Fac"], 0.35, 0.75, 0.0, 0.25), "MULTIPLY")
    c2 = mix(nt, c2, (0.35, 0.33, 0.36), mr(nt, big.outputs["Fac"], 0.5, 0.36, 0.0, 0.8), "MULTIPLY")
    nt.links.new(c2, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.72
    hgt = mth(nt, "ADD", mth(nt, "MULTIPLY", big.outputs["Fac"], 1.0), mth(nt, "MULTIPLY", fine.outputs["Fac"], 0.25))
    bump(nt, b, hgt, 0.75, 0.9)
    # blask lawy (pomarańczowy) i zimna (błękit) odbity od skały + świecące pęknięcia tuż przy lawie
    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.feature = "DISTANCE_TO_EDGE"
    vor.inputs["Scale"].default_value = 0.75
    nt.links.new(mix(nt, tc.outputs["Object"], big.outputs["Color"], 0.25, "ADD"), vor.inputs["Vector"])
    crack = mth(nt, "MULTIPLY", mr(nt, vor.outputs["Distance"], 0.0, 0.035, 1.0, 0.0), sep.outputs["Blue"])
    tex = mr(nt, hgt, 0.4, 0.85, 0.35, 1.25)
    warm = mix(nt, (0, 0, 0), (1.0, 0.23, 0.045), mth(nt, "MULTIPLY", mth(nt, "POWER", sep.outputs["Red"], 1.3), tex))
    coldc = mix(nt, warm, (0.05, 0.28, 0.5), mth(nt, "MULTIPLY", mth(nt, "POWER", sep.outputs["Green"], 1.6), 0.45), "ADD")
    em = mix(nt, coldc, (4.5, 0.8, 0.06), crack, "ADD")
    nt.links.new(em, b.inputs["Emission Color"])
    b.inputs["Emission Strength"].default_value = 0.26


def lava_mat(name="Lava", flow=True):
    """Płyty skorupy dryfują, szczeliny świecą. Maska R = więcej skorupy, G = świeża, jasna lawa."""
    m, nt, b = new_mat(name)
    msk = nt.nodes.new("ShaderNodeVertexColor"); msk.layer_name = "Mask"
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(msk.outputs["Color"], sep.inputs[0])
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
    ANIM[name] = mp.inputs["Location"]
    if name == "LavaFall":
        mp.inputs["Scale"].default_value = (1.25, 1.0, 0.3)   # strugi w dół zamiast płyt
    warp = noise_tex(nt, mp.outputs["Vector"], 0.16, 3.0)
    w = mix(nt, mp.outputs["Vector"], warp.outputs["Color"], 6.0, "ADD")
    w = mix(nt, w, noise_tex(nt, mp.outputs["Vector"], 0.7, 3.0).outputs["Color"], 1.7, "ADD")
    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.feature = "DISTANCE_TO_EDGE"
    vor.inputs["Scale"].default_value = 0.3
    nt.links.new(w, vor.inputs["Vector"])
    vor2 = nt.nodes.new("ShaderNodeTexVoronoi")
    vor2.feature = "DISTANCE_TO_EDGE"
    vor2.inputs["Scale"].default_value = 1.1
    nt.links.new(w, vor2.inputs["Vector"])
    fine = noise_tex(nt, mp.outputs["Vector"], 1.1, 5.0)
    big = noise_tex(nt, mp.outputs["Vector"], 0.09, 3.0)
    # szerokość szczelin: wąskie pod skorupą, szerokie w nurcie
    wid = mth(nt, "ADD", mr(nt, big.outputs["Fac"], 0.35, 0.65, 0.05, 0.34), mth(nt, "MULTIPLY", sep.outputs["Green"], 0.7))
    wid = mth(nt, "MULTIPLY", wid, mr(nt, sep.outputs["Red"], 0.0, 1.0, 1.0, 0.16))
    wid = mth(nt, "MAXIMUM", wid, 0.025)
    e = mth(nt, "ADD", vor.outputs["Distance"], mth(nt, "MULTIPLY", mth(nt, "SUBTRACT", fine.outputs["Fac"], 0.5), 0.12))
    heat = mth(nt, "SUBTRACT", 1.0, mth(nt, "DIVIDE", e, wid), True)
    thin = mth(nt, "MULTIPLY", mr(nt, vor2.outputs["Distance"], 0.0, 0.05, 1.0, 0.0), 0.22)
    thin = mth(nt, "MULTIPLY", thin, mr(nt, fine.outputs["Fac"], 0.42, 0.6, 0.0, 1.0))
    heat = mth(nt, "MAXIMUM", heat, thin)
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    cr = ramp.color_ramp
    cr.elements[0].position, cr.elements[0].color = 0.0, (0, 0, 0, 1)
    cr.elements[1].position, cr.elements[1].color = 1.0, (1.0, 0.4, 0.05, 1)
    for p, c in ((0.12, (0.25, 0.012, 0.002, 1)), (0.45, (0.9, 0.075, 0.004, 1)), (0.75, (1.0, 0.2, 0.012, 1))):
        cr.elements.new(p).color = c
    nt.links.new(heat, ramp.inputs[0])
    nt.links.new(ramp.outputs["Color"], b.inputs["Emission Color"])
    nt.links.new(mr(nt, heat, 0.0, 1.0, 0.9, 2.5), b.inputs["Emission Strength"])
    crustc = mix(nt, (0.018, 0.015, 0.02), (0.085, 0.07, 0.08), mr(nt, fine.outputs["Fac"], 0.35, 0.7, 0.0, 1.0))
    nt.links.new(crustc, b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.5
    bump(nt, b, mth(nt, "ADD", mth(nt, "MINIMUM", e, 0.22), mth(nt, "MULTIPLY", fine.outputs["Fac"], 0.12)), 0.9, 0.8)


def vc_mat(name, color=(1, 1, 1), rough=0.7, glow=None, power=0.0, trans=0.0, metallic=0.0, bmp=0.0, bscale=3.0, alpha=1.0):
    """Kolor x kolor wierzchołków "Col"; alfa koloru = maska świecenia."""
    m, nt, b = new_mat(name)
    at = nt.nodes.new("ShaderNodeVertexColor"); at.layer_name = "Col"
    nt.links.new(mix(nt, color, at.outputs["Color"], 1.0, "MULTIPLY"), b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metallic
    if trans:
        b.inputs["Transmission Weight"].default_value = trans
        b.inputs["IOR"].default_value = 1.25
    if alpha < 1:
        b.inputs["Alpha"].default_value = alpha
    if glow:
        b.inputs["Emission Color"].default_value = (*glow, 1)
        nt.links.new(mth(nt, "MULTIPLY", at.outputs["Alpha"], power), b.inputs["Emission Strength"])
    if bmp:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        bump(nt, b, noise_tex(nt, tc.outputs["Object"], bscale).outputs["Fac"], bmp, 0.4)
    return m


def emit_mat(name, color, power):
    m, nt, b = new_mat(name)
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Emission Color"].default_value = (*color, 1)
    b.inputs["Emission Strength"].default_value = power


def vol_mat(name, color, density, noise=0.0, emis=None, estr=0.0, aniso=0.35):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    vol = nt.nodes.new("ShaderNodeVolumePrincipled")
    nt.links.new(vol.outputs[0], out.inputs["Volume"])
    vol.inputs["Color"].default_value = (*color, 1)
    vol.inputs["Anisotropy"].default_value = aniso
    vol.inputs["Density"].default_value = density
    if noise:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        nz = noise_tex(nt, tc.outputs["Object"], noise, 3.0)
        sp = nt.nodes.new("ShaderNodeSeparateXYZ")
        nt.links.new(tc.outputs["Generated"], sp.inputs[0])
        fade = mr(nt, sp.outputs["Z"], 0.1, 1.0, 1.0, 0.0)
        nt.links.new(mth(nt, "MULTIPLY", mth(nt, "MULTIPLY", mr(nt, nz.outputs["Fac"], 0.4, 0.7, 0.0, 1.0), fade), density),
                     vol.inputs["Density"])
    if emis:
        vol.inputs["Emission Color"].default_value = (*emis, 1)
        vol.inputs["Emission Strength"].default_value = estr
    M[name] = m
    return m


def materials():
    cave_rock()
    lava_mat()
    lava_mat("LavaFall")
    vc_mat("Basalt", rough=0.7, bmp=0.5, bscale=1.6)
    vc_mat("Slag", rough=0.45, glow=(1.0, 0.13, 0.01), power=2.4, bmp=0.5, bscale=2.4)
    vc_mat("FungusBell", (0.2, 0.75, 0.72), 0.3, glow=(0.12, 0.95, 0.85), power=0.85, trans=0.3)
    vc_mat("FungusStem", (0.42, 0.55, 0.6), 0.5, glow=(0.2, 0.9, 0.85), power=0.4)
    vc_mat("LilyScale", (0.2, 0.055, 0.07), 0.45, glow=(1.0, 0.18, 0.02), power=2.0)
    vc_mat("LilyStem", (0.1, 0.08, 0.1), 0.35, metallic=0.5)
    vc_mat("Root", (0.14, 0.085, 0.09), 0.75, glow=(1.0, 0.25, 0.04), power=3.5)
    vc_mat("Coldglass", (0.2, 0.55, 1.0), 0.1, glow=(0.06, 0.4, 1.0), power=0.4, trans=0.45)
    vc_mat("Frost", (0.75, 0.88, 1.0), 0.5)
    vc_mat("PadMetal", (0.2, 0.22, 0.25), 0.45, metallic=0.6)
    vc_mat("FishPale", (0.75, 0.85, 0.95), 0.3, glow=(0.5, 0.8, 1.0), power=1.1)
    emit_mat("PadLight", (0.3, 0.95, 1.0), 9.0)
    emit_mat("Spark", (1.0, 0.38, 0.06), 9.0)
    emit_mat("SwarmEye", (1.0, 0.72, 0.25), 16.0)
    emit_mat("KolosEye", (1.0, 0.75, 0.2), 8.0)
    m, nt, b = new_mat("Water")
    b.inputs["Base Color"].default_value = (0.02, 0.13, 0.22, 1)
    b.inputs["Roughness"].default_value = 0.05
    b.inputs["Transmission Weight"].default_value = 0.55
    b.inputs["IOR"].default_value = 1.33
    b.inputs["Emission Color"].default_value = (0.03, 0.3, 0.55, 1)
    b.inputs["Emission Strength"].default_value = 0.35
    tc = nt.nodes.new("ShaderNodeTexCoord")
    bump(nt, b, noise_tex(nt, tc.outputs["Object"], 0.9, 2.0).outputs["Fac"], 0.12, 0.25)
    vol_mat("Haze", (0.75, 0.62, 0.62), 0.0035)
    vol_mat("ShaftMist", (0.8, 0.9, 1.0), 0.011)
    vol_mat("LavaSmoke", (0.6, 0.42, 0.42), 0.022, 0.12, (1.0, 0.2, 0.04), 0.002)
    vol_mat("ColdMist", (0.6, 0.8, 1.0), 0.09, 0.14, (0.1, 0.4, 0.8), 0.006)


# ---------------------------------------------------------------- pomocnicze (siatki)

def link(o):
    scene.collection.objects.link(o)
    return o


def const(c, a=0.0):
    return lambda u, v, p: (c[0], c[1], c[2], a)


def bas_col(p, k=1.0):
    n = pnoise(p * 0.45)
    band = 0.5 + 0.5 * math.sin(p.z * 1.7 + n * 4)
    c = [lerp(a, b, band) * (1 + 0.45 * pnoise(p * 1.7)) * k for a, b in ((0.085, 0.22), (0.073, 0.18), (0.098, 0.235))]
    cd = bil(F["cold"], p.x, p.y)
    f = smooth(0.3, 0.9, cd) * 0.6
    c = [lerp(x, y, f) for x, y in zip(c, (0.28, 0.42, 0.58))]
    return (*c, 0.0)


def box_obj(name, center, size, mat):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2.0)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    me.materials.append(M[mat])
    o = link(bpy.data.objects.new(name, me))
    o.location = center
    o.scale = V(size) / 2
    return o


def blob(b, c, r, mat, color, seg=10, squash=1.0, jag=0.0, seed=0):
    def pos(u, v):
        th, ph = (u - 0.5) * math.pi, v * math.tau
        q = V((math.cos(th) * math.cos(ph), math.cos(th) * math.sin(ph), math.sin(th)))
        k = 1 + (jag * fractal(q * 1.4 + V((seed * 0.37, seed * 0.11, 0)), 0.6, 2.0, 3) if jag else 0)
        return V(c) + V((q.x * r * k, q.y * r * k, q.z * r * squash * k))
    b.grid(pos, max(6, seg * 2 // 3), seg, mat, color=color)


def glow_col(p, c):
    """Skała z odbitym blaskiem lawy w alfie (materiał Slag)."""
    return c


# ---------------------------------------------------------------- rośliny i skały

def boulder(b, x, y, s, seed):
    r = random.Random(seed)
    blob(b, (x, y, H(x, y) + s * 0.12), s, "Basalt", lambda u, v, p: bas_col(p), 18 if s > 1 else 11, r.uniform(0.5, 0.85), 0.42, seed)


def spike(b, x, y, z, L, r0, up, seed):
    """Naciek: ze stropu w dół albo z podłogi w górę, pierścienie przyrostu."""
    r = random.Random(seed)
    n = 9
    pts, rad = [], []
    for i in range(n):
        t = i / (n - 1)
        pts.append(V((x + r.uniform(-1, 1) * 0.06 * L * t, y + r.uniform(-1, 1) * 0.06 * L * t, z + (L * t if up else -L * t))))
        rad.append(r0 * (1 - t) ** 1.25 * (1 + 0.18 * math.sin(t * 21 + seed)) + 0.015)
    fp.tube(b, pts, rad, "Basalt", 10, lambda u, v, p: bas_col(p, 1.2), wobble=0.5, seed=seed)


def columns(b, x, y, R, hmax, seed):
    """Bazaltowe kolumny: sześciokąty w plastrze, różne wysokości."""
    r = random.Random(seed)
    s = R / 3.2
    for i in range(-4, 5):
        for j in range(-4, 5):
            px, py = (i + (j % 2) * 0.5) * s * 1.02, j * s * 0.885
            d = math.hypot(px, py)
            if d > R:
                continue
            h = hmax * (1 - (d / R) ** 1.5 * 0.75) * r.uniform(0.6, 1.0)
            wx, wy = x + px, y + py
            z = H(wx, wy) - 0.8
            lz = r.uniform(-0.12, 0.12)

            def pos(u, v, wx=wx, wy=wy, z=z, h=h, lz=lz):
                a = v * math.tau + math.pi / 6
                q = 0.57 * s
                if u > 0.94:
                    q *= 0.9 if u < 0.99 else 0.0
                return V((wx + math.cos(a) * q, wy + math.sin(a) * q, z + (h + 0.8) * min(1.0, u / 0.94) + (u > 0.94) * (0.05 + lz * 0)))
            b.grid(pos, 16, 6, "Basalt", color=lambda u, v, p: bas_col(p, 1.35 if u > 0.93 else 1.0))


def lantern_fungus(b, x, y, s, seed, z=None):
    """Pęk kloszy na cienkich nóżkach: falisty brzeg, żyłki, w środku świecące pręciki."""
    r = random.Random(seed)
    base = V((x, y, H(x, y) if z is None else z))
    for k in range(r.randint(5, 8)):
        a = r.uniform(0, math.tau)
        hgt = s * r.uniform(0.6, 1.5)
        lean = s * r.uniform(0.2, 0.65)
        tip = base + V((math.cos(a) * lean, math.sin(a) * lean, hgt))
        mid = base + V((math.cos(a) * lean * 0.25, math.sin(a) * lean * 0.25, hgt * 0.65))
        fp.tube(b, [base + V((math.cos(a), math.sin(a), 0)) * 0.08 * s, mid, tip], [0.05 * s, 0.032 * s, 0.028 * s], "FungusStem", 7,
                lambda u, v, p: (0.9, 0.9, 1, u * u))
        R = s * r.uniform(0.17, 0.3)
        nr = r.choice((7, 8, 9))
        m = T(tip) @ rot(r.uniform(-0.3, 0.3), "X") @ rot(r.uniform(-0.3, 0.3), "Y")

        def pos(u, v, R=R, nr=nr):
            q = v * math.tau
            rr = R * (math.sin(min(u * 1.75, 1.45)) + 0.22 * u ** 4) * (1 + 0.07 * u ** 3 * math.sin(q * nr))
            return V((rr * math.cos(q), rr * math.sin(q), R * (0.95 - 1.75 * u ** 1.7) + R * 0.09 * u ** 4 * math.cos(q * nr)))
        b.grid(pos, 12, 28, "FungusBell", m, lambda u, v, p, nr=nr: (0.5 + 0.5 * u, 0.8, 1.0, 0.35 + 0.9 * u ** 3 + 0.35 * max(0, math.sin(v * math.tau * nr)) ** 6))
        for q in range(5):
            aa = q / 5 * math.tau
            e = m @ V((math.cos(aa) * R * 0.3, math.sin(aa) * R * 0.3, -R * 1.05))
            fp.tube(b, [tip, e], [0.008 * s, 0.012 * s], "FungusStem", 5, const((1, 1, 1), 1.0))
            blob(b, e, 0.035 * s, "FungusBell", const((1, 1, 1), 3.0), 7)


def flare_lily(b, x, y, s, seed, closed=0.0):
    """Skręcona łodyga jak zastygły drut, na końcu zwinięte łuski z żarem na brzegach (bez oczu i paszczy)."""
    r = random.Random(seed)
    closed = closed or r.uniform(0.45, 1.0)   # zwinięte łuski, nie otwarty kwiat
    base = V((x, y, H(x, y)))
    n = 16
    pts = []
    ph = r.uniform(0, 6)
    for i in range(n):
        t = i / (n - 1)
        pts.append(base + V((math.cos(ph + t * 8) * 0.14 * s * (1 - t * 0.6), math.sin(ph + t * 8) * 0.14 * s * (1 - t * 0.6), s * 1.5 * t)))
    for o in (0, math.tau / 3, 2 * math.tau / 3):
        fp.tube(b, [p + V((math.cos(o + i * 0.7), math.sin(o + i * 0.7), 0)) * 0.035 * s for i, p in enumerate(pts)],
                [0.035 * s] * n, "LilyStem", 6, const((1, 1, 1)))
    top = pts[-1]
    for ring, cnt, tilt, L in ((0, 5, 0.25, 0.5), (1, 7, 0.75, 0.62), (2, 8, 1.35, 0.6)):
        for k in range(cnt):
            a = k / cnt * math.tau + ring * 0.4
            m = T(top) @ rot(a) @ rot(tilt * (1 - closed * 0.6), "Y")

            def pos(u, v, L=L):
                w = 0.15 * s * math.sin(math.pi * (u * 0.86 + 0.1)) ** 0.8
                q = (v - 0.5) * 2
                return V((0.1 * s * u * u + 0.1 * s * (1 - q * q) * 0.5, q * w, L * s * u))
            b.grid(pos, 10, 8, "LilyScale", m, lambda u, v, p: (1, 1, 1, smooth(0.6, 1.0, abs(v - 0.5) * 2) * u + smooth(0.8, 1, u) + (0.5 if abs(v - 0.5) < 0.04 else 0)))
    blob(b, top + V((0, 0, 0.16 * s)), 0.13 * s, "LilyScale", const((1, 0.8, 0.5), 3.0), 12)
    for k in range(5):   # leżące łuski u podstawy
        a = r.uniform(0, math.tau)
        m = T(base) @ rot(a) @ rot(1.35, "Y")
        b.grid(lambda u, v: V((0.1 * s * u, (v - 0.5) * 0.24 * s * math.sin(math.pi * (u * 0.9 + 0.08)), 0.7 * s * u)), 8, 5, "LilyScale", m,
               lambda u, v, p: (0.9, 0.9, 0.9, 0.5 * smooth(0.85, 1, u)))


def emberroot(b, x, y, L, seed):
    """Korzeń zwisający ze stropu, rozgałęziony; żar pulsuje w kropelkach na końcach i w żyłce."""
    r = random.Random(seed)
    z = CEIL(x, y) + 0.8

    def strand(p, L, rad, depth):
        n = 10
        pts = [p.copy()]
        d = V((r.uniform(-0.3, 0.3), r.uniform(-0.3, 0.3), -1))
        for i in range(n - 1):
            d = (d + V((r.uniform(-0.28, 0.28), r.uniform(-0.28, 0.28), -0.15))).normalized()
            pts.append(pts[-1] + d * L / n)
        fp.tube(b, pts, [rad * (1 - 0.8 * i / n) for i in range(n)], "Root", 7,
                lambda u, v, p: (1, 1, 1, (0.9 if abs(v - 0.5) < 0.1 else 0.0) * (0.3 + 0.7 * max(0, math.sin(p.z * 1.3)))))
        blob(b, pts[-1], rad * 0.9 + 0.03, "Root", const((1, 0.7, 0.4), 2.6), 8, 1.5)
        if depth:
            for q in range(r.randint(2, 3)):
                strand(pts[r.randint(2, 6)], L * r.uniform(0.3, 0.6), rad * 0.5, depth - 1)
    strand(V((x, y, z)), L, 0.05 + L * 0.022, 2)


def crystal(b, base, d, L, rad, seed, mat="Coldglass", a=0.5):
    r = random.Random(seed)
    m = T(base) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4() @ rot(r.uniform(0, 1))

    def pos(u, v):
        q = v * math.tau
        rr = rad * (0.8 + 0.25 * min(u / 0.7, 1)) if u < 0.75 else rad * 1.05 * (1 - u) / 0.25
        return V((math.cos(q) * rr, math.sin(q) * rr, L * u))
    o = b.grid(pos, 8, 6, mat, m, lambda u, v, p: (0.7 + 0.3 * u, 0.85, 1.0, a * (0.4 + u)))
    return o


def crystal_cluster(b, x, y, s, seed, z=None, down=False):
    r = random.Random(seed)
    z = (CEIL(x, y) + 0.4 if down else H(x, y) - 0.2) if z is None else z
    for k in range(r.randint(6, 10)):
        a, t = r.uniform(0, math.tau), r.uniform(0, 0.8) * (k > 0)
        d = V((math.cos(a) * t, math.sin(a) * t, -1 if down else 1)).normalized()
        L = s * (1.0 if k == 0 else r.uniform(0.3, 0.75))
        crystal(b, V((x, y, z)) + V((math.cos(a), math.sin(a), 0)) * 0.18 * s * (k > 0), d, L, L * r.uniform(0.1, 0.16), seed * 31 + k)


def keep_clear(x, y, r):
    return any(math.hypot(x - q[0], y - q[1]) < r + q[2] for q in CLEAR)


CLEAR = []


def scatter():
    """Wypełnienie w całej mapie: gęściej przy ścianach i w kadrach."""
    r = random.Random(5)
    parts = {k: fp.Builder([]) for k in ("Rocks", "Spikes", "Flora", "Roots", "Cold")}
    nr = 900 if FAST else 2600
    placed = dict(rock=0, spike=0, fungus=0, lily=0, root=0, cold=0)
    for i in range(nr * 12):
        x, y = r.uniform(-195, 195), r.uniform(-195, 195)
        op = OPEN(x, y)
        if op < 0.5 or LAVA_D(x, y) < 0.8 or bil(F["water_d"], x, y) < 0.3:
            continue
        wall = op < 5.5
        s = r.random() ** 3
        size = 0.15 + s * (2.4 if wall else 0.7)
        if placed["rock"] < nr and not keep_clear(x, y, size) and (wall or r.random() < 0.4):
            boulder(parts["Rocks"], x, y, size, i)
            placed["rock"] += 1
        cold = bil(F["cold"], x, y)
        q = r.random()
        if wall and q < 0.05 and placed["fungus"] < 190 and not keep_clear(x, y, 0.5):
            lantern_fungus(parts["Flora"], x + 0.3, y, r.uniform(0.7, 1.7), i)
            placed["fungus"] += 1
        elif q < 0.1 and 1.5 < LAVA_D(x, y) < 20 and cold < 0.1 and placed["lily"] < 60 and not keep_clear(x, y, 0.7):
            flare_lily(parts["Flora"], x, y, r.uniform(0.7, 1.3), i)
            placed["lily"] += 1
        elif q < 0.28 and cold > 0.25 and placed["cold"] < 90 and not keep_clear(x, y, 0.8):
            crystal_cluster(parts["Cold"], x, y, r.uniform(0.6, 3.2), i)
            placed["cold"] += 1
        elif wall and q > 0.9 and not keep_clear(x, y, 1) and placed["spike"] < 400:
            L = r.uniform(0.8, 4.5)
            spike(parts["Spikes"], x, y, H(x, y) - 0.2, L, 0.12 + L * 0.13, True, i)
    for i in range(1500 if FAST else 3400):
        x, y = r.uniform(-195, 195), r.uniform(-195, 195)
        op = OPEN(x, y)
        if op < 1.5 or math.hypot(x - CH["pad"][0], y - CH["pad"][1]) < 12:
            continue
        hgt = CEIL(x, y) - H(x, y)
        if hgt < 5:
            continue
        L = min(hgt * 0.4, r.uniform(0.6, 2.2) + (r.random() ** 4) * 11)
        if i % 9 == 0 and bil(F["cold"], x, y) < 0.2:
            emberroot(parts["Roots"], x, y, min(hgt * 0.5, r.uniform(2.5, 9)), i)
        elif i % 4 == 0 and bil(F["cold"], x, y) > 0.3:
            crystal_cluster(parts["Cold"], x, y, min(4, L), i, down=True)
        else:
            spike(parts["Spikes"], x, y, CEIL(x, y) + 0.6, L + 0.6, 0.12 + L * 0.11, False, i)
    for vi, v in enumerate(VG.values()):   # drobiazg i rośliny tam, gdzie patrzy kamera
        cx, cy = v["cam"]
        f = (V(v["target"][:2]) - V((cx, cy))).normalized()
        a0 = math.atan2(f.y, f.x)
        for i in range(170 if FAST else 420):
            a, d = a0 + r.uniform(-0.9, 0.9), 3.5 + 42 * r.random() ** 1.5
            x, y = cx + math.cos(a) * d, cy + math.sin(a) * d
            if OPEN(x, y) < 0.6 or LAVA_D(x, y) < 0.6 or bil(F["water_d"], x, y) < 0.2:
                continue
            q, sd = r.random(), 9000 + vi * 500 + i
            size = 0.06 + 0.5 * r.random() ** 4 + (0.9 * r.random() ** 2 if d > 14 else 0)
            if keep_clear(x, y, size - 0.6):
                continue
            if q < 0.82:
                boulder(parts["Rocks"], x, y, size, sd)
            elif keep_clear(x, y, 0.6):
                continue
            elif q < 0.88 and not (v is VG["light"] and d < 24):
                lantern_fungus(parts["Flora"], x, y, r.uniform(0.25, 0.8), sd)
            elif q < 0.93 and LAVA_D(x, y) < 45:
                flare_lily(parts["Flora"], x, y, r.uniform(0.35, 0.9), sd)
            elif d > 10:
                L = r.uniform(0.5, 2.4)
                spike(parts["Spikes"], x, y, H(x, y) - 0.2, L, 0.1 + L * 0.14, True, sd)
    for (x, y, R, h) in COLUMNS:
        columns(parts["Rocks"], x, y, R, h, int(x * 7 + y))
    for k, b in parts.items():
        b.finish(k)
    print("rozsiew", placed)


COLUMNS = [(-29, 14, 5.5, 9), (-21, 24, 4, 6), (36, 34, 5, 11), (48, 25, 3.5, 5), (-28, -22, 4.5, 6), (34, -28, 5, 8),
           (83, 44, 5, 8), (160, 36, 5, 10), (96, -20, 4, 5), (-20, -160, 3.5, 4), (19, 160, 4, 8), (58, 126, 4, 7), (10, 124, 4, 6)]


# ---------------------------------------------------------------- miejsca

FALL_X, FALL_Y = 6.0, 37.0


def lavafall():
    """Wielki Lawospad: wypływa z gardzieli pod stropem, trzy kaskady po progach do misy."""
    b = fp.Builder([])
    top, bot = CH["falls"][3] + 33.0, CH["falls"][3] - 1.4
    path = [(0.0, 12.0, 34.0), (0.1, 5.5, 33.0), (0.2, 3.4, 29.0), (0.45, 2.4, 18.5), (0.5, 1.0, 17.5), (0.56, 0.2, 15.0), (0.8, -0.6, 6.0),
            (0.84, -1.8, 5.2), (0.9, -2.4, 3.0), (1.0, -2.8, -2.0)]

    def prof(u):
        for (a, ya, za), (c, yc, zc) in zip(path[:-1], path[1:]):
            if u <= c:
                t = (u - a) / (c - a)
                return lerp(ya, yc, t), lerp(za, zc, t)
        return path[-1][1:]

    def width(u):
        return 6.6 - 1.8 * smooth(0.0, 0.25, u) + 3.4 * u + 0.8 * math.sin(u * 13)

    def pos(u, v):
        oy, oz = prof(u)
        q = (v - 0.5) * 2
        w = width(u)
        bulge = (1 - q * q) * 1.3 + 0.55 * pnoise(V((q * 5, u * 2.2, 3)))
        return V((FALL_X + q * w + pnoise(V((u * 5, 0, q))) * 0.8, FALL_Y + oy - bulge, CH["falls"][3] + oz))
    b.grid(pos, 90, 34, "LavaFall")
    o = b.finish("Lavafall")
    me = o.data
    at = me.color_attributes.new("Mask", "FLOAT_COLOR", "POINT")
    vals = []
    for vv in me.vertices:
        q = abs(vv.co.x - FALL_X) / 6.5
        vals += [0.85 * smooth(0.55, 1.0, q), 0.42 + 0.3 * pnoise(V((vv.co.x * 0.9, 0, vv.co.z * 0.12))), 0.0, 1.0]
    at.data.foreach_set("color", vals)
    # progi i gardziel
    b = fp.Builder([])
    r = random.Random(3)
    for u, dy in ((0.5, 2.2), (0.84, 0.4)):
        oy, oz = prof(u)
        for k in range(11):
            x = FALL_X + (k - 5) * 1.6 + r.uniform(-0.4, 0.4)
            blob(b, (x, FALL_Y + oy + dy + 0.8, CH["falls"][3] + oz - 2.4), r.uniform(1.8, 2.7), "Basalt", lambda u, v, p: bas_col(p), 16, 0.9, 0.4, k)
    for side in (-1, 1):
        for k in range(16):
            t = k / 15
            oy, oz = prof(t)
            blob(b, (FALL_X + side * (width(t) + 1.6 + r.uniform(-0.3, 0.7)), FALL_Y + oy + 1.6, CH["falls"][3] + oz), r.uniform(1.7, 3.0), "Basalt",
                 lambda u, v, p: bas_col(p), 16, 1.2, 0.45, 40 + k)
    for k in range(9):   # nawis nad gardzielą
        blob(b, (FALL_X + (k - 4) * 2.0, FALL_Y + 1.2 + r.uniform(0, 1), CH["falls"][3] + 36.0 + 0.16 * (k - 4) ** 2 * -1), r.uniform(2.4, 3.4), "Basalt", lambda u, v, p: bas_col(p), 16, 0.8, 0.4, 70 + k)
    # skalny most nad rzeką
    a, c = V((24.0, 2.0)), V((36.0, 24.0))

    def bridge(u, v):
        p = a.lerp(c, u)
        n = V((-(c - a).y, (c - a).x)).normalized()
        q = v * math.tau
        wob = 0.5 * fractal(V((u * 4, math.cos(q), math.sin(q))), 0.6, 2.0, 3)
        z0 = lerp(H(a.x, a.y), H(c.x, c.y), u) + 3.2 * math.sin(u * math.pi)
        th = 3.4 - 2.2 * math.sin(u * math.pi)
        s = math.sin(q)
        return V((*(p + n * math.cos(q) * (2.3 + 1.6 * wob)), z0 + (0.12 * wob if s > 0 else s * (th + wob * 0.6))))
    b.grid(bridge, 40, 20, "Basalt", color=lambda u, v, p: bas_col(p, 1.2))
    for e, sg in ((a, -1), (c, 1)):
        for k in range(7):
            q = e + (c - a).normalized() * sg * r.uniform(-1.0, 1.6) + V((r.uniform(-2.8, 2.8), r.uniform(-1.6, 1.6)))
            boulder(b, q.x, q.y, r.uniform(0.6, 1.7), 600 + k + sg * 20)
    b.finish("FallRocks")


def cinder_island():
    """Cinder Island: wyspa z zastygłego żużlu. Z bliska widać, że to grzbiet kolosa: pierścienie płyt z żarem w szparach,
    łopaty-odnóża w lawie, pod krawędzią rząd przymkniętych szczelin-oczu."""
    b = fp.Builder([])
    z0 = CH["lava"][3] - 1.4
    c = V((ISLAND.x, ISLAND.y, z0))
    R = 12.5
    rings = [(0.0, 3, 0.36), (0.3, 8, 0.34), (0.58, 13, 0.32), (0.84, 18, 0.26)]
    r = random.Random(8)

    def dome(t):
        return 5.4 * (1 - t ** 2.3) + 0.5

    def base(u, v):
        a = v * math.tau
        t = u
        return c + V((math.cos(a) * R * 1.02 * t, math.sin(a) * R * 1.02 * t, dome(t) - 0.75 - (0.9 if t > 0.98 else 0)))
    b.grid(base, 24, 60, "Slag", color=lambda u, v, p: (0.3, 0.08, 0.03, 0.55))
    for t0, cnt, span in rings:
        for k in range(cnt):
            a0 = (k + 0.5 * (cnt % 2)) / cnt * math.tau + t0
            da = math.tau / cnt * 0.93
            lift = r.uniform(0.0, 0.4)
            sd = r.uniform(0, 50)

            def pos(u, v, a0=a0, da=da, t0=t0, span=span, lift=lift, sd=sd):
                # płyta: wierzch + zawinięty brzeg
                q = (v - 0.5) * 2
                w = min(u * 1.12, 1.0)
                edge = max(abs(q), abs(u * 2 - 1)) ** 7
                t = t0 + span * w
                a = a0 + q * da * 0.5 * (1 - 0.1 * edge) if t0 > 0 else a0 + q * da * 0.5
                n = 0.4 * fractal(V((math.cos(a) * t * 4, math.sin(a) * t * 4, sd)), 0.6, 2.0, 4)
                return c + V((math.cos(a) * R * t, math.sin(a) * R * t, dome(t) + lift + 0.55 * (1 - edge) + n - 0.5 * edge))
            b.grid(pos, 12, 12, "Slag", color=lambda u, v, p: (*[min(1, 2.2 * q) for q in bas_col(p)[:3]], 0.5 * max(abs(v - 0.5) * 2, abs(u * 2 - 1)) ** 16))
    for k in range(7):   # łopaty w lawie
        a = k / 7 * math.tau + 0.7
        d = V((math.cos(a), math.sin(a), 0))
        s = V((-d.y, d.x, 0))

        def pad(u, v, d=d, s=s):
            q = v * math.tau
            w = 1.1 + 2.2 * math.sin(min(u * 1.25, 1) * math.pi * 0.62)
            return c + d * (R * 0.86 + 7.0 * u) + s * math.cos(q) * w * (1 if u < 0.97 else 0.5) + V((0, 0, 0.9 - 1.0 * u + 0.8 * math.sin(u * math.pi) + math.sin(q) * (0.9 - 0.55 * u)))
        b.grid(pad, 18, 18, "Slag", color=lambda u, v, p: (*[min(1, 1.8 * q) for q in bas_col(p)[:3]], 0.6 * max(0, math.sin(u * 26)) ** 10 * (1 if v < 0.5 else 0)))
    # przymknięte oczy pod krawędzią, od strony brzegu (dwa uchylone)
    for k in range(5):
        a = -1.55 + (k - 2) * 0.13
        d = V((math.cos(a), math.sin(a), 0))
        s = V((-d.y, d.x, 0))
        p = c + d * R * 1.05 + V((0, 0, 1.5))
        blob(b, p, 0.8, "Slag", lambda u, v, p: (*[2.4 * q for q in bas_col(p)[:3]], 0.0), 16, 0.8, 0.15, k)
        op = 0.3 if k in (1, 3) else 0.1
        b.grid(lambda u, v, p=p, d=d, s=s, op=op: p + d * (0.92 - 0.14 * (2 * u - 1) ** 2) + s * (u - 0.5) * 1.15 + V((0, 0, (v - 0.5) * 2 * op * math.sin(u * math.pi))), 12, 3, "KolosEye")
    # życie na grzbiecie
    b.finish("CinderIsland")
    top = fp.Builder([])
    for k in range(12):
        a, t = r.uniform(0, math.tau), r.uniform(0.15, 0.8)
        x, y = c.x + math.cos(a) * R * t, c.y + math.sin(a) * R * t
        z = z0 + dome(t) + 0.6
        if k < 7:
            lantern_fungus(top, x, y, r.uniform(0.8, 1.7), 900 + k, z)
        else:
            blob(top, (x, y, z), r.uniform(0.4, 0.9), "Basalt", lambda u, v, p: bas_col(p), 12, 0.8, 0.4, k)
    # projekt Heat Shield: mała skrzynka z lampką
    top.grid(lambda u, v: c + V((0.3, -0.4, dome(0) + 1.3)) + V((math.cos(v * math.tau + 0.78) * 0.55 * (1 if 0.05 < u < 0.95 else 0), math.sin(v * math.tau + 0.78) * 0.4 * (1 if 0.05 < u < 0.95 else 0), u * 0.5)), 8, 4, "PadMetal")
    blob(top, c + V((0.3, -0.4, dome(0) + 1.9)), 0.12, "PadLight", const((1, 1, 1)), 8)
    top.finish("IslandTop")


def cold_lake():
    z = F["water_z"]
    b = fp.Builder([])
    b.grid(lambda u, v: V((WATER_C.x + math.cos(v * math.tau) * (WATER_R + 7) * u, WATER_C.y + math.sin(v * math.tau) * (WATER_R + 7) * u, z)), 24, 80, "Water")
    b.finish("Water")
    b = fp.Builder([])
    r = random.Random(12)
    for k in range(26):   # kryształowe kolumny i kry na brzegu
        a = k / 26 * math.tau + r.uniform(-0.1, 0.1)
        d = WATER_R + r.uniform(-3, 3)
        x, y = WATER_C.x + math.cos(a) * d, WATER_C.y + math.sin(a) * d
        if OPEN(x, y) > 0.5 and not keep_clear(x, y, 1.5):
            crystal_cluster(b, x, y, r.uniform(1.5, 5.5), 300 + k)
    for k in range(5):   # olbrzymie kryształy z wody
        a = 0.9 + k * 0.42
        d = r.uniform(8, 19)
        crystal(b, V((WATER_C.x + math.cos(a) * d, WATER_C.y + math.sin(a) * d, z - 3)), V((r.uniform(-0.3, 0.3), r.uniform(-0.3, 0.3), 1)).normalized(), r.uniform(8, 15), r.uniform(0.8, 1.5), 400 + k, a=0.35)
    for k in range(22):   # kry szronu
        a, d = r.uniform(0, math.tau), r.uniform(8, WATER_R)
        blob(b, (WATER_C.x + math.cos(a) * d, WATER_C.y + math.sin(a) * d, z + 0.02), r.uniform(0.4, 1.7), "Frost", const((1, 1, 1)), 9, 0.1, 0.4, k)
    # ślepe ryby: blade wstęgi tuż pod taflą, a głębiej zarys czegoś dużego (Pale Lurker, tylko zapowiedź)
    for k in range(14):
        a, d = r.uniform(0, math.tau), r.uniform(3, 20)
        p = V((WATER_C.x + math.cos(a) * d, WATER_C.y + math.sin(a) * d, z + 0.05))
        h = r.uniform(0, math.tau)
        pts = [p + V((math.cos(h) * t * 1.3 - math.sin(h) * 0.12 * math.sin(t * 6), math.sin(h) * t * 1.3 + math.cos(h) * 0.12 * math.sin(t * 6), 0)) for t in [i / 8 for i in range(9)]]
        fp.tube(b, pts, [0.015 + 0.09 * math.sin(math.pi * min(1, i / 8 * 0.8 + 0.2)) for i in range(9)], "FishPale", 6, const((1, 1, 1), 1.0))
    b.finish("ColdThings")


ARENA = CH["arena"]
TRICKLES = [(22, 150), (50, 146), (34, 121)]


def arena_things():
    """Komora Vurry: misa z zastygłych śladów, zimne strużki ze stropu z taflami szronu, pośrodku śpiący zwał żużlu."""
    b = fp.Builder([])
    r = random.Random(21)
    for (x, y) in TRICKLES:
        zc, zf = CEIL(x, y) + 0.5, H(x, y)
        for k in range(3):
            dx, dy = r.uniform(-0.25, 0.25), r.uniform(-0.25, 0.25)
            fp.tube(b, [V((x + dx, y + dy, lerp(zc, zf, t / 12))) + V((r.uniform(-0.04, 0.04), 0, 0)) for t in range(13)], [(0.035 - k * 0.008) * (1 + 0.6 * math.sin(t * 2.1 + k)) for t in range(13)], "Coldglass", 6, const((1, 1, 1), 0.35))
        blob(b, (x, y, zf + 0.05), 2.4, "Frost", const((0.8, 0.95, 1)), 22, 0.07, 0.35, int(x))
        crystal_cluster(b, x + 1.9, y + 0.6, 1.2, int(x * 3))
        crystal_cluster(b, x - 1.5, y - 1.2, 0.8, int(x * 5))
        crystal_cluster(b, x, y, 2.4, int(x * 9), down=True)
    b.finish("Trickles")
    b = fp.Builder([])
    cx, cy = ARENA[0] + 2, ARENA[1] + 6
    z = H(cx, cy)
    b.grid(lambda u, v: V((cx, cy, z)) + V((math.cos(v * math.tau) * 4.3 * math.cos(u * 1.5), math.sin(v * math.tau) * 3.7 * math.cos(u * 1.5), 2.7 * math.sin(u * 1.5) - 0.2)), 18, 36, "Slag", color=lambda u, v, p: (1, 0.3, 0.1, 0.75))
    for row, (cnt, t) in enumerate(((15, 0.02), (14, 0.22), (12, 0.42), (9, 0.62), (6, 0.8), (3, 0.95))):
        for k in range(cnt):
            a = (k + 0.5 * (row % 2)) / cnt * math.tau + r.uniform(-0.05, 0.05)
            e = t * 1.5
            p = V((cx + math.cos(a) * 4.4 * math.cos(e), cy + math.sin(a) * 3.8 * math.cos(e), z + 2.75 * math.sin(e) + 0.1))
            n = V((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e) + 0.25)).normalized()
            m = T(p) @ n.to_track_quat("Z", "Y").to_matrix().to_4x4()
            s = r.uniform(0.85, 1.15)

            def pos(u, v, s=s, k=k):
                q = v * math.tau
                rr = 1.05 * s * u * (1 + 0.16 * math.cos(q * 3 + k) + 0.1 * math.sin(q * 5 + k))
                return V((rr * math.cos(q), rr * math.sin(q), 0.42 * (1 - u ** 3) + 0.1 * math.sin(u * 12)))
            b.grid(pos, 8, 18, "Slag", m, lambda u, v, p: (*[min(1, 1.9 * q) for q in bas_col(p)[:3]], 0.35 * smooth(0.9, 1, u)))
    b.finish("Vurra")
    # zastygłe ślady: wstęgi żużlu na podłodze
    b = fp.Builder([])
    for k in range(5):
        a0, rr = k * 1.3, 9 + k * 2.9

        def pos(u, v, a0=a0, rr=rr, k=k):
            a = a0 + u * (2.6 + 0.4 * k)
            rad = rr + 2.0 * math.sin(a * 2.3 + k) + (v - 0.5) * 2.4
            x, y = ARENA[0] + math.cos(a) * rad, ARENA[1] + math.sin(a) * rad
            return V((x, y, H(x, y) + 0.04 + 0.2 * math.sin(v * math.pi) ** 0.5 + 0.1 * pnoise(V((x * 1.3, y * 1.3, 0)))))
        b.grid(pos, 150, 8, "Slag", color=lambda u, v, p, k=k: (*[1.3 * q for q in bas_col(p)[:3]],
               (1.0 if k < 2 else 0.1) * smooth(0.1, 0.45, pnoise(p * 1.1)) * (1 - 0.8 * abs(v - 0.5) * 2) * (u if k < 2 else 1)))
    b.finish("Trails")


def slag_trail():
    """Świecący ślad Slagcrawlera w kadrze czytania lawy."""
    b = fp.Builder([])
    pts = catmull(TRAIL, 14)

    def pos(u, v):
        fi = u * (len(pts) - 1)
        i = min(int(fi), len(pts) - 2)
        p = pts[i].lerp(pts[i + 1], fi - i)
        d = (pts[i + 1] - pts[i]).normalized()
        q = p + V((-d.y, d.x)) * (v - 0.5) * (1.1 + 0.2 * math.sin(u * 40))
        return V((q.x, q.y, H(q.x, q.y) + 0.05 + 0.1 * math.sin(v * math.pi)))
    b.grid(pos, 110, 8, "Slag", color=lambda u, v, p: (0.1, 0.05, 0.04, (0.15 + 1.3 * u * u) * clamp01(0.6 + pnoise(p * 2.2)) * math.sin(v * math.pi)))
    b.finish("SlagTrail")


TRAIL = [(58, -12), (53, -7), (49, -6.5), (45, -2.5), (40, -3.5)]


def swarm(cam, player, face):
    """Kadr światła: rój Skitterlings cofa się z kręgu latarki; w mroku widać tylko pary świecących stawów."""
    b = fp.Builder([])
    r = random.Random(4)
    side = V((-face.y, face.x))
    for k in range(24):
        sgn = -1 if k % 2 else 1
        fw = r.uniform(2.0, 8.5)   # tuż za brzegiem kręgu latarki
        q = player + face * fw + side * sgn * (fw * 0.5 + r.uniform(0.5, 1.5))
        if OPEN(q.x, q.y) < 0.6:
            q = player + face * fw + side * sgn * (fw * 0.5 + 0.3)
        z = H(q.x, q.y)
        c = V((q.x, q.y, z + 0.42))
        blob(b, c, 0.11, "SwarmEye", const((1, 1, 1)), 8)
        blob(b, c + V((0, 0, 0.1)), 0.17, "Slag", lambda u, v, p: (*[2 * w for w in bas_col(p)[:3]], 0.0), 7, 0.6, 0.8, k)
        a0 = r.uniform(0, 2)
        for j in range(3):
            a = a0 + j * math.tau / 3
            d = V((math.cos(a), math.sin(a), 0))
            fp.tube(b, [c, c + d * 0.28 + V((0, 0, 0.16)), c + d * 0.46 + V((0, 0, -0.42))], [0.05, 0.04, 0.008], "Slag", 5, const((0.12, 0.1, 0.13), 0.0))
    b.finish("Swarm")


def landing_pad():
    b = fp.Builder([])
    z = H(0, -152)
    fp.lathe(b, [(0.0, 0.0), (4.6, 0.0), (4.6, 0.3), (4.2, 0.42), (0.0, 0.42)], "PadMetal", T((0, -152, z - 0.05)), 40, const((1, 1, 1)))
    for k in range(12):
        a = k / 12 * math.tau
        blob(b, (math.cos(a) * 4.35, -152 + math.sin(a) * 4.35, z + 0.4), 0.09, "PadLight", const((1, 1, 1)), 6)
    b.finish("Pad")


def sparks(name, center, rad, count, zlo, zhi, size, seed, mat="Spark"):
    r = random.Random(seed)
    bm = bmesh.new()
    for k in range(count):
        a, d = r.uniform(0, math.tau), rad * math.sqrt(r.random())
        x, y = center[0] + math.cos(a) * d, center[1] + math.sin(a) * d
        p = V((x, y, center[2] + r.uniform(zlo, zhi)))
        if any(math.hypot(x - q["cam"][0], y - q["cam"][1]) < 7 for q in VG.values()):
            continue
        s = size * r.uniform(0.5, 1.5)
        vs = [bm.verts.new(p + q * s) for q in (V((0, 0, 1.6)), V((0.94, 0, -0.33)), V((-0.47, 0.82, -0.33)), V((-0.47, -0.82, -0.33)))]
        for t in ((0, 1, 2), (0, 2, 3), (0, 3, 1), (1, 3, 2)):
            bm.faces.new([vs[i] for i in t])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    me.materials.append(M[mat])
    return link(bpy.data.objects.new(name, me))


# ---------------------------------------------------------------- światło

def light(kind, name, loc, energy, color, size=1.0, target=None, spot=None, shadow=True):
    l = bpy.data.lights.new(name, kind)
    l.energy, l.color = energy, color
    l.use_shadow = shadow
    if kind == "SPOT":
        l.spot_size, l.spot_blend = spot
        l.shadow_soft_size = size
    elif kind == "POINT":
        l.shadow_soft_size = size
    elif kind == "AREA":
        l.size = size
    o = link(bpy.data.objects.new(name, l))
    o.location = loc
    if target is not None:
        o.rotation_euler = (V(target) - V(loc)).to_track_quat("-Z", "Y").to_euler()
    return o


def lights():
    warm, hot = (1.0, 0.3, 0.07), (1.0, 0.42, 0.12)
    L = {}
    pad = CH["pad"]
    z = H(pad[0], pad[1])
    L["sun"] = light("SPOT", "ShaftSun", (pad[0] + 5, pad[1] - 7, z + 62), 260000, (0.82, 0.92, 1.0), 1.0, (pad[0] - 1, pad[1] + 2, z), (math.radians(25), 0.25))
    L["padfill"] = light("POINT", "PadFill", (pad[0], pad[1], z + 15), 11000, (0.55, 0.75, 1.0), 4.0, shadow=False)
    pts = [(10, 27, 4), (36, 11, 4), (64, 9, 4), (88, 13, 4), (96, -6, 5), (100, 36, 5), (122, -14, 5), (146, 8, 5), (144, 38, 5), (122, 50, 5)]
    for i, (x, y, h) in enumerate(pts):
        light("POINT", "LavaL%d" % i, (x, y, bil(F["lava_z"], x, y) + h), 2600, warm, 2.5)
    for sx in (-1, 1):   # skała po bokach lawospadu
        for i, dz in enumerate((5, 16, 28)):
            light("POINT", "FallSide%d%d" % (sx, i), (FALL_X + sx * 13, FALL_Y - 9, CH["falls"][3] + dz), 4200, warm, 2.0)
    light("POINT", "TunnelL", (2, -98, 27), 6000, warm, 3.0)
    light("AREA", "FallL", (FALL_X, FALL_Y - 7, CH["falls"][3] + 14), 9000, hot, 12.0, (FALL_X, -30, CH["falls"][3] + 8))
    light("POINT", "LakeL", (WATER_C.x, WATER_C.y, CH["lake"][3] + 9), 5200, (0.25, 0.6, 1.0), 4.0)
    light("POINT", "LakeL2", (WATER_C.x + 16, WATER_C.y - 12, CH["lake"][3] + 3), 900, (0.2, 0.85, 1.0), 1.5)
    light("POINT", "ArenaL", (ARENA[0] + 2, ARENA[1] + 1, ARENA[3] + 9), 5200, warm, 3.0)
    for i, (x, y) in enumerate(TRICKLES):
        light("POINT", "TrickL%d" % i, (x, y, H(x, y) + 3), 420, (0.35, 0.7, 1.0), 0.6)
    return L


def volumes():
    box_obj("Haze", (0, 0, 35), (398, 398, 120), "Haze")
    box_obj("ShaftMist", (0, -152, 55), (26, 26, 60), "ShaftMist")
    box_obj("SmokeFalls", (12, 22, 22), (36, 30, 22), "LavaSmoke")
    box_obj("SmokeLake", (122, 18, 10), (76, 72, 14), "LavaSmoke")
    box_obj("MistLake", (WATER_C.x, WATER_C.y, CH["lake"][3] + 1.3), (56, 56, 4.2), "ColdMist")


def world():
    w = bpy.data.worlds.new("Cave")
    scene.world = w
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.3, 0.33, 0.5, 1)
    bg.inputs["Strength"].default_value = 0.13
    return bg


def setup_render():
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = eng
            break
        except TypeError:
            pass
    ee = scene.eevee
    for k, v in (("taa_render_samples", 16 if FAST else 64), ("use_raytracing", True), ("volumetric_end", 260.0),
                 ("volumetric_tile_size", "8" if FAST else "4"), ("use_volumetric_shadows", True), ("volumetric_samples", 64 if FAST else 128),
                 ("volumetric_sample_distribution", 0.85), ("use_shadows", True), ("shadow_pool_size", "1024")):
        try:
            setattr(ee, k, v)
        except Exception as e:
            print("eevee", k, e)
    scene.render.resolution_x = 960 if FAST else 1600
    scene.render.resolution_y = 540 if FAST else 900
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    try:
        scene.view_settings.look = "AgX - Medium High Contrast"
    except Exception as e:
        print("cm", e)
    tree = bpy.data.node_groups.new("Comp", "CompositorNodeTree")
    scene.compositing_node_group = tree
    tree.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    rl = tree.nodes.new("CompositorNodeRLayers")
    gl = tree.nodes.new("CompositorNodeGlare")
    out = tree.nodes.new("NodeGroupOutput")
    for sname, val in (("Type", "Bloom"), ("Threshold", 1.1), ("Strength", 0.35), ("Size", 0.55), ("Quality", "High")):
        s = gl.inputs.get(sname)
        if s is not None:
            try:
                s.default_value = val
            except Exception as e:
                print("glare", sname, e)
    tree.links.new(rl.outputs["Image"], gl.inputs["Image"])
    tree.links.new(gl.outputs["Image"], out.inputs[0])
    scene.render.use_compositing = True


def add_player():
    """Farmer v2 z gry; poza T -> ręce opuszczone."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "art", "models", "chars", "farmer", "farmer_b.glb"))
    new = [o for o in bpy.data.objects if o not in before]
    rig = link(bpy.data.objects.new("PlayerRig", None))
    for o in new:
        if o.parent is None:
            o.parent = rig
    arm = next(o for o in new if o.type == "ARMATURE")
    bpy.context.view_layer.update()
    for n, sgn in (("LeftUpperArm", 1), ("RightUpperArm", -1)):
        pb = arm.pose.bones[n]
        h = pb.head.copy()
        # oś przód-tył w układzie szkieletu
        fwd = (arm.matrix_world.inverted().to_3x3() @ V((0, 1, 0))).normalized()
        pb.matrix = Matrix.Translation(h) @ Matrix.Rotation(sgn * math.radians(72), 4, fwd) @ Matrix.Translation(-h) @ pb.matrix
        bpy.context.view_layer.update()
    return rig


# ---------------------------------------------------------------- kadry

def views():
    fz, lz, kz = CH["falls"][3], CH["lava"][3], CH["lake"][3]
    return {
        "shaft": dict(cam=(4.5, -174.0), up=3.0, target=(-1, -120, 33), lens=19, player=(2.2, -164.0), lamp=1500),
        "reading": dict(cam=(53.5, -10.5), up=3.0, target=(37, 12, fz - 0.6), lens=22, player=(48.2, -4.2), lamp=500),
        "falls": dict(cam=(-13, -38), up=3.2, target=(5, 34, fz + 10.5), lens=19, player=(-6.5, -26), lamp=1200),
        "island": dict(cam=(118.5, -30.5), up=3.4, target=(122, 18, lz + 2.2), lens=20, player=(117.5, -21.0), lamp=700),
        "lake": dict(cam=(-110, 6), up=3.2, target=(-142, 42, kz + 3.0), lens=20, player=(-117.5, 16.5), lamp=0),
        "arena": dict(cam=(29, 110.5), up=3.0, target=(36, 146, 4.8), lens=20, player=(30.6, 119.5), lamp=1100),
        "light": dict(cam=(50, -138.8), up=2.6, target=(66, -129, 25.6), lens=20, player=(54.6, -136.3), lamp=9000),
    }


def place(player, lamp, v):
    if v.get("player") is None:
        player.hide_render = True
        lamp.data.energy = 0
        return
    player.hide_render = False
    x, y = v["player"]
    z = H(x, y)
    if v is VG.get("shaft"):
        z = max(z, H(0, -152) + 0.37) if math.hypot(x, y + 152) < 4.6 else z
    f = (V(v["target"][:2]) - V((x, y))).normalized()
    player.location = (x, y, z)
    player.rotation_euler = (0, 0, math.atan2(f.y, f.x) + math.pi / 2)
    lamp.location = (x + f.x * 0.45, y + f.y * 0.45, z + 1.75)
    tgt = V((x + f.x * 12, y + f.y * 12, H(x + f.x * 12, y + f.y * 12) + 1.0))
    lamp.rotation_euler = (tgt - lamp.location).to_track_quat("-Z", "Y").to_euler()
    lamp.data.energy = v.get("lamp", 0)
    rim = bpy.data.objects.get("Rim")
    if rim:
        rim.location = (x - f.x * 1.6 - f.y * 1.3, y - f.y * 1.6 + f.x * 1.3, z + 2.6)


def aim(cam, v):
    x, y = v["cam"][:2]
    z = v["cam"][2] if len(v["cam"]) > 2 else H(x, y) + v["up"]
    cam.location = (x, y, z)
    cam.data.lens = v["lens"]
    cam.rotation_euler = (V(v["target"]) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam


def render(name):
    scene.render.filepath = os.path.join(SKETCH_DIR if not FAST else os.environ.get("SKETCH_OUT", SKETCH_DIR), name)
    bpy.ops.render.render(write_still=True)
    print("rendered", name, flush=True)


VG = {}
FILES = dict(shaft="lava_1_shaft.png", reading="lava_2_reading.png", falls="lava_3_lavafall.png", island="lava_4_cinder_island.png",
             lake="lava_5_coldglass_lake.png", arena="lava_6_arena.png", light="lava_7_light.png")


def main():
    materials()
    build_fields()
    VG.update(views())
    for k, v in VG.items():
        x, y = v["cam"]
        CLEAR.append((x, y, 2.6))
        CLEAR.append((*v["player"], 1.3))
        a, c = V((x, y)), V(v["player"])
        CLEAR.append((*((a + c) / 2), 2.0))
        f = (V(v["target"][:2]) - a).normalized()
        CLEAR.append((*(a + f * 4), 1.8))
        print("kadr %-8s kamera: otwarcie %.1f m, podloga %.1f, strop %.1f | farmer: otwarcie %.1f, lawa %.1f" %
              (k, OPEN(x, y), H(x, y), CEIL(x, y), OPEN(*v["player"]), LAVA_D(*v["player"])))
    CLEAR.extend([(0, -152, 5.5), (ARENA[0] + 2, ARENA[1] + 6, 6)] + [(x, y, 2.5) for x, y in TRICKLES] + [(*p, 1.5) for p in TRAIL])
    CLEAR.append((FALL_X, FALL_Y, 9))
    CLEAR.append((58.5, -134.0, 6.0))   # kadr światła: widać rój, nie grzyby
    build_cave()
    lava_sheet()
    lavafall()
    cinder_island()
    cold_lake()
    arena_things()
    slag_trail()
    scatter()
    landing_pad()
    lv = VG["light"]
    p = V(lv["player"])
    swarm(None, p, (V(lv["target"][:2]) - p).normalized())
    # bliższe rośliny w kadrach
    b = fp.Builder([])
    f = (V(lv["target"][:2]) - p).normalized()
    s = V((-f.y, f.x))
    q = p + f * 5.5 + s * 3.4
    lantern_fungus(b, (q + s * 1.2 + f * 2).x, (q + s * 1.2 + f * 2).y, 1.1, 7001)
    q = p + f * 9.5 - s * 1.2
    flare_lily(b, q.x, q.y, 1.3, 7002)
    for k, (x, y, kind, size) in enumerate(((40.5, -5.5, "lily", 1.2), (56, -2.5, "fungus", 1.3), (-15.5, -25, "fungus", 1.5), (2.5, -23, "lily", 1.4),
                                            (112, -22.5, "fungus", 1.4), (125, -20.5, "lily", 1.4), (-113, 16.5, "fungus", 1.2), (-124, 10, "fungus", 1.7), (9, -131, "fungus", 1.9), (-9, -133, "fungus", 1.7), (-7, -161, "fungus", 1.2))):
        (lantern_fungus if kind == "fungus" else flare_lily)(b, x, y, size, 7100 + k)
    b.finish("Heroes")
    n = 1 if FAST else 2
    sparks("SparksFalls", (FALL_X + 2, 18, CH["falls"][3]), 26, 260 * n, 0, 26, 0.045, 1)
    sparks("SparksRiver", (46, 4, CH["falls"][3] - 2), 12, 70 * n, 0.5, 7, 0.02, 2)
    sparks("SparksLake", (118, 2, CH["lava"][3] - 1), 36, 260 * n, 0.3, 18, 0.045, 3)
    sparks("SparksArena", (ARENA[0], ARENA[1], 0), 22, 80 * n, 0.5, 10, 0.03, 4)
    L = lights()
    volumes()
    bg = world()
    setup_render()
    player = add_player()
    lamp = light("SPOT", "HelmetLamp", (0, 0, 0), 0, (1.0, 0.92, 0.75), 0.06, None, (math.radians(52), 0.45))
    light("POINT", "Rim", (0, 0, 0), 28, (0.8, 0.85, 1.0), 0.4)
    cam = link(bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")))
    cam.data.clip_end = 1500
    if not FAST:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "source", "lava_caves.blend"))
    for k, fn in FILES.items():
        if k in VIEWS:
            place(player, lamp, VG[k])
            aim(cam, VG[k])
            render(fn)
    if "overview" in VIEWS:
        overview(cam, player, lamp, bg)
    if "flow" in VIEWS:
        flow(cam, player, lamp)


def overview(cam, player, lamp, bg):
    """Mapa z góry, technicznie: bez stropu, z dziennym światłem."""
    hide = [o for o in scene.objects if o.name.split(".")[0] in ("Ceiling", "Shaft", "Haze", "ShaftMist", "SmokeFalls", "SmokeLake", "MistLake", "Spikes", "Roots")
            or o.name.startswith("Sparks")]
    for o in hide:
        o.hide_render = True
    sun = light("SUN", "MapSun", (0, 0, 100), 5.0, (1.0, 0.95, 0.9), target=(40, 30, 0))
    bg.inputs["Strength"].default_value = 0.9
    v = dict(cam=(0.0, -285.0, 375.0), target=(0, -16, 0), lens=34, player=None)
    place(player, lamp, v)
    aim(cam, v)
    render("lava_8_overview.png")
    bg.inputs["Strength"].default_value = 0.13
    bpy.data.objects.remove(sun, do_unlink=True)
    for o in hide:
        o.hide_render = False


def flow(cam, player, lamp):
    """Płynąca lawa: skorupa dryfuje z nurtem, lawospad leje się, iskry lecą w górę. Tam i z powrotem przenikane w ffmpeg."""
    v = VG["falls"]
    place(player, lamp, v)
    aim(cam, dict(v, lens=21, target=(5, 34, CH["falls"][3] + 8.5)))
    rx, ry = scene.render.resolution_x, scene.render.resolution_y
    scene.render.resolution_x, scene.render.resolution_y = 640, 360
    sm = scene.eevee.taa_render_samples
    scene.eevee.taa_render_samples = 12
    d = tempfile.mkdtemp(prefix="lava_flow_")
    sp = bpy.data.objects["SparksFalls"]
    n, fade = (10, 4) if FAST else (36, 12)   # ostatnie `fade` klatek przenika się z początkiem (pętla bez skoku)
    for i in range(n + fade):
        t = i / 12.0
        ANIM["Lava"].default_value = (-0.55 * t, 0.4 * t, 0)
        ANIM["LavaFall"].default_value = (0, 0, 2.6 * t)
        sp.location.z = 0.9 * t
        sp.location.x = 0.25 * math.sin(t * 2)
        scene.render.filepath = os.path.join(d, "f%03d.png" % i)
        bpy.ops.render.render(write_still=True)
    scene.render.resolution_x, scene.render.resolution_y = rx, ry
    scene.eevee.taa_render_samples = sm
    for i in range(fade):   # klatka i = mieszanka (n + i) -> i
        a, b_ = (bpy.data.images.load(os.path.join(d, "f%03d.png" % k)) for k in (n + i, i))
        pa, pb = (np.array(im.pixels[:], dtype=np.float32) for im in (a, b_))
        k = i / fade
        out = bpy.data.images.new("mix", a.size[0], a.size[1])
        out.pixels.foreach_set(pa * (1 - k) + pb * k)
        out.filepath_raw = os.path.join(d, "m%03d.png" % i)
        out.file_format = "PNG"
        out.save()
    seq = [("m%03d.png" if i < fade else "f%03d.png") % i for i in range(n)]
    for i, s in enumerate(seq):
        shutil.copy(os.path.join(d, s), os.path.join(d, "g%03d.png" % i))
    outdir = SKETCH_DIR if not FAST else os.environ.get("SKETCH_OUT", SKETCH_DIR)
    gif = os.path.join(outdir, "lava_9_flow.gif")
    ff = shutil.which("ffmpeg")
    if ff:
        subprocess.run([ff, "-y", "-loglevel", "error", "-framerate", "12", "-i", os.path.join(d, "g%03d.png"), "-vf",
                        "split[a][b];[a]palettegen[p];[b][p]paletteuse", gif], check=False)
        shutil.copy(os.path.join(d, "g%03d.png" % (n // 2)), os.path.join(outdir, "lava_9_flow_frame.png"))
        shutil.rmtree(d, ignore_errors=True)
        print("gif", gif)
    else:
        print("brak ffmpeg, klatki:", d)


if __name__ == "__main__":
    main()
