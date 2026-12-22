"""Szkic Pływowych Rozlewisk (etap 1, "Między Przypływami"): bryły + rendery nastroju do akceptacji (nie modele do gry).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/tidal_shallows_sketch.py -- [widoki...]

Widoki: low, high, reading, mangroves, wreck, bay, night, over_low, over_high, cycle (bez argumentów wszystkie).
Env SKETCH_FAST=1 = mały podgląd. Wynik: art/source/sketches/tidal_*.png i tidal_10_cycle.gif, źródło
art/source/tidal_shallows.blend. Plan: docs/Plywowe_Rozlewiska_plan.md.

Jak w grze: jedna mapa wysokości (400 x 400 m), a poziom wody to jedna liczba (TIDE). Z niej shader liczy wodę, pianę,
mokry piasek, lśniące kałuże i wzory światła na dnie. Odpływ -1,5 m, wysoka woda +1,5 m. Morze na północy (+Y).
"""
import bpy, bmesh, math, os, random, sys, subprocess, shutil
import numpy as np
from mathutils import Vector, Matrix
from mathutils.noise import noise as pnoise, fractal

sys.path.insert(0, os.path.dirname(__file__))
import frost_peaks_sketch as fps  # noqa: E402  (materiały, niebo, ustawienia renderu; main() się nie uruchamia)

fp = fps.fp
M, scene, FAST, SKETCH_DIR, ROOT = fp.M, fps.scene, fps.FAST, fps.SKETCH_DIR, fps.ROOT
Builder, tube, lathe = fp.Builder, fp.tube, fp.lathe
clamp01, lerp, smooth, nps, const = fps.clamp01, fps.lerp, fps.smooth, fps.np_smooth, fps.const
math_node, map_range, mix_col, sk, vc_mat, emit_mat, link = (fps.math_node, fps.map_range, fps.mix_col, fps.sk,
                                                             fps.vc_mat, fps.emit_mat, fps.link)
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ALL = ["low", "high", "reading", "mangroves", "wreck", "bay", "night", "over_low", "over_high", "cycle"]
VIEWS = [a for a in ARGV if a in ALL] or ALL
LOW, HIGH = -1.5, 1.5
HALF = 200.0
V2 = lambda x, y: Vector((x, y))

PAD = V2(0, -120)
WRECK = V2(-98, 2)
BAY = V2(98, 48)
BAY_R = 28.0
READ = V2(62, -84)
# wyspy-azyle: x, y, promień, wysokość
ISLES = [(0, -122, 34, 4.6), (-58, -70, 19, 3.6), (-30, -38, 13, 3.1), (48, -42, 17, 3.7), (112, -78, 24, 4.4),
         (-120, -92, 26, 4.2), (6, 28, 15, 3.3), (-48, 62, 18, 3.8), (46, 92, 16, 3.5), (-132, 66, 22, 4.0),
         (146, 6, 18, 3.6), (134, 112, 20, 3.9), (-16, 128, 14, 3.2), (-96, 132, 16, 3.4), (68, -140, 18, 3.6),
         (-72, -150, 24, 4.4)]
CHANNELS = [([(-230, -30), (-140, -28), (-78, -34), (-8, -8), (24, -18), (70, 10), (60, 60), (78, 130), (70, 230)], 6.0, -3.6),
            ([(230, -40), (160, -40), (110, -30), (70, 10)], 5.0, -3.2),
            ([(-78, -34), (-92, 40), (-70, 100), (-60, 230)], 5.0, -3.2)]
ISLES = [ISLES[0]] + [(x, y, r * 1.5, t) for x, y, r, t in ISLES[1:] + [
    (-168, -14, 17, 3.4), (174, 62, 15, 3.3), (166, -134, 22, 4.0), (24, 64, 9, 2.9), (-168, 122, 17, 3.5),
    (106, 142, 13, 3.2), (-164, -150, 24, 4.2), (-24, -84, 7, 2.7), (12, -150, 14, 3.4), (-6, 92, 9, 2.8)]]
# skalne stoły (x, y, promień, wysokość szczytu) i wysokie ostańce
TABLES = [(22, -62, 6.5, 3.6), (-22, 4, 8.0, 4.2), (74, -22, 6.0, 3.4), (-70, 26, 7.0, 3.9), (30, 56, 6.0, 3.6),
          (-112, -38, 6.0, 3.4), (118, 84, 7.0, 4.0), (10, 92, 6.5, 3.8), (86, -100, 4.2, 3.3)]
STACKS = [(-30, 86, 7, 17), (-44, 98, 5, 11), (60, 118, 8, 21), (72, 132, 5, 12), (152, 60, 8, 19), (-150, 20, 9, 22),
          (-140, 110, 8, 16), (14, 160, 9, 25), (-70, 170, 8, 18), (176, 140, 10, 27), (110, 176, 7, 15)]
GROVE = [(-52, -62, 8.5), (-43, -52, 9.5), (-34, -43, 8.0), (-64, -56, 7.5), (-40, -66, 7.0), (-20, -30, 8.5), (-8, -18, 8.0)]
LIGHT = V2(34, 330)

rng = random.Random(11)


# ---------------------------------------------------------------- szum w numpy (cała siatka naraz)

def vnoise(x, y, seed):
    xi, yi = np.floor(x).astype(np.int64), np.floor(y).astype(np.int64)
    u, v = x - xi, y - yi
    u, v = u * u * u * (u * (u * 6 - 15) + 10), v * v * v * (v * (v * 6 - 15) + 10)

    def h(i, j):
        n = (i * 374761393 + j * 668265263 + seed * 144269) & 0xFFFFFFFF
        n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
        return ((n ^ (n >> 16)) & 0xFFFF) / 32767.5 - 1.0
    return (h(xi, yi) * (1 - u) + h(xi + 1, yi) * u) * (1 - v) + (h(xi, yi + 1) * (1 - u) + h(xi + 1, yi + 1) * u) * v


def fbm(x, y, f, seed, octs=4):
    out, amp, tot = 0.0, 1.0, 0.0
    for o in range(octs):
        out = out + amp * vnoise(x * f + 17.3 * o, y * f - 9.1 * o, seed + o)
        tot += amp
        amp *= 0.5
        f *= 2.03
    return out / tot


# ---------------------------------------------------------------- teren

_in = np.linspace(-HALF, HALF, 321 if FAST else 641)
_out = HALF + np.concatenate([np.arange(2, 110, 3.0), np.array([125, 170, 300, 600, 1400.0])])
AX = np.concatenate([-_out[::-1], _in, _out])
G = {}


def build_heights():
    X, Y = np.meshgrid(AX, AX, indexing="ij")
    n1, n2, n3 = fbm(X, Y, 0.016, 3), fbm(X, Y, 0.05, 9), fbm(X, Y, 0.2, 21, 3)
    h = -0.6 + 1.15 * n1 + 0.5 * n2 + 0.08 * n3
    # niskie wydłużone łachy w poprzek kierunku fal
    bars = np.sin(Y * 0.085 + 2.6 * n1 + 0.012 * X)
    h += 0.42 * nps(0.2, 0.95, bars)
    h += 5.0 * nps(-165, -215, Y) * (0.7 + 0.5 * n2)         # ląd za plecami
    h -= 6.5 * nps(112, 205, Y + 34 * n1 + 12 * n2)                              # otwarte morze
    h -= 5.0 * nps(168, 262, np.abs(X) + 42 * n1 + 14 * n2)
    for (pts, half, depth) in CHANNELS:
        d, _s, _l = fps.poly_field(X, Y, fps.catmull(pts, 8))
        w = 1.0 - nps(half * 0.45, half * 1.9, d + 2.2 * n2)
        h = h + (depth - h) * w
    for i, (x, y, r, top) in enumerate(ISLES):
        ang = i * 1.7
        dx, dy = X - x, Y - y
        a, b = dx * math.cos(ang) + dy * math.sin(ang), -dx * math.sin(ang) + dy * math.cos(ang)
        d = np.hypot(a / 1.25, b / 0.85) / r + 0.22 * n2 + 0.1 * n3
        k = 1.0 - nps(0.25, 1.15, d)
        h = np.maximum(h, h + (top + 0.5 * n2 - h) * k)
    for (c, r, dep) in ((BAY, BAY_R, -1.15),):
        d = np.hypot(X - c.x, Y - c.y)
        w = 1.0 - nps(r * 0.9, r * 1.25, d)
        h = h + (dep + 0.12 * n3 - h) * w
    dw = np.hypot((X - WRECK.x) / 1.7, Y - WRECK.y)
    h = h + (-0.75 + 0.2 * n3 - h) * (1.0 - nps(17, 27, dw))
    # kadr czytania dna: rynna w głębi, azyl z lewej, między nimi pochyła plaża
    dr = np.hypot(X - READ.x, Y - READ.y)
    slope = 2.6 - 0.16 * (X - READ.x + 16) - 0.03 * (Y - READ.y)
    slope = np.where(X - READ.x > 15, slope - 0.35 * (X - READ.x - 15), slope)
    h = h + (np.clip(slope, -3.4, 3.0) + 0.1 * n2 + 0.05 * n3 - h) * (1.0 - nps(20, 34, dr))
    dp = np.hypot(X - PAD.x, Y - PAD.y)
    h = h + (4.4 - h) * (1.0 - nps(6.5, 10.5, dp))
    G["h"] = h
    G["n1"], G["n2"], G["n3"] = n1, n2, n3
    G["quick"] = nps(0.3, 0.42, fbm(X, Y, 0.032, 40, 2)) * (h < 0.2) * (h > -1.3)
    qd = np.hypot((X - READ.x - 3.2) / 1.5, Y - READ.y + 6.0)
    G["quick"] = np.maximum(G["quick"] * (dr > 34), (1 - nps(2.6, 3.8, qd + 0.5 * n3)))
    # gdzie na płasko zostaje cienka warstwa wody
    G["film"] = nps(0.02, 0.3, fbm(X, Y, 0.06, 55, 3)) * nps(1.2, 0.5, h)
    gx, gy = np.gradient(h, AX, AX)
    G["slope"] = np.hypot(gx, gy)


def samp(f, x, y):
    i = int(np.clip(np.searchsorted(AX, x) - 1, 0, len(AX) - 2))
    j = int(np.clip(np.searchsorted(AX, y) - 1, 0, len(AX) - 2))
    u = clamp01((x - AX[i]) / (AX[i + 1] - AX[i]))
    v = clamp01((y - AX[j]) / (AX[j + 1] - AX[j]))
    a = G[f]
    return float((a[i, j] * (1 - u) + a[i + 1, j] * u) * (1 - v) + (a[i, j + 1] * (1 - u) + a[i + 1, j + 1] * u) * v)


def H(x, y):
    return samp("h", x, y)


def grid_obj(name, Z, mat, cols=None, attrs=None):
    n = len(AX)
    X, Y = np.meshgrid(AX, AX, indexing="ij")
    co = np.stack([X, Y, Z], -1).reshape(-1, 3).astype(np.float32)
    i, j = np.meshgrid(np.arange(n - 1), np.arange(n - 1), indexing="ij")
    a = (i * n + j).ravel()
    quads = np.stack([a, a + n, a + n + 1, a + 1], -1).astype(np.int32)
    me = bpy.data.meshes.new(name)
    me.vertices.add(len(co))
    me.vertices.foreach_set("co", co.ravel())
    me.loops.add(quads.size)
    me.loops.foreach_set("vertex_index", quads.ravel())
    me.polygons.add(len(quads))
    me.polygons.foreach_set("loop_start", np.arange(0, quads.size, 4, dtype=np.int32))
    me.update(calc_edges=True)
    me.shade_smooth()
    if cols is not None:
        at = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        at.data.foreach_set("color", cols.reshape(-1, 4).astype(np.float32).ravel())
    for k, v in (attrs or {}).items():
        at = me.attributes.new(k, "FLOAT", "POINT")
        at.data.foreach_set("value", v.astype(np.float32).ravel())
    me.materials.append(mat)
    return link(bpy.data.objects.new(name, me))


# ---------------------------------------------------------------- materiały zależne od przypływu

TIDE_SOCKETS = []    # wejścia "poziom wody" we wszystkich materiałach
DAMP_SOCKETS = []    # dokąd sięgała ostatnio woda (mokry piasek przy odpływie)
NIGHT_SOCKETS = []
ANIM = []            # (gniazdo W szumu, prędkość)


def value(nt, store, v=0.0):
    n = nt.nodes.new("ShaderNodeValue")
    n.outputs[0].default_value = v
    store.append(n.outputs[0])
    return n.outputs[0]


def noise4(nt, scale, detail=3.0, speed=None, stretch=None, distortion=0.0):
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    vec = geo.outputs["Position"]
    if stretch:
        mp = nt.nodes.new("ShaderNodeMapping")
        mp.inputs["Scale"].default_value = stretch
        nt.links.new(vec, mp.inputs["Vector"])
        vec = mp.outputs["Vector"]
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.noise_dimensions = "4D"
    nz.inputs["Scale"].default_value = scale
    nz.inputs["Detail"].default_value = detail
    nz.inputs["Distortion"].default_value = distortion
    nt.links.new(vec, nz.inputs["Vector"])
    if speed:
        ANIM.append((nz.inputs["W"], speed))
    return nz.outputs["Fac"]


def attr(nt, name):
    a = nt.nodes.new("ShaderNodeAttribute")
    a.attribute_name = name
    return a.outputs["Fac"]


def mul(nt, a, b):
    return math_node(nt, "MULTIPLY", a, b)


def add(nt, a, b):
    return math_node(nt, "ADD", a, b)


def sub(nt, a, b):
    return math_node(nt, "SUBTRACT", a, b)


def caustics(nt, depth):
    """Ruchoma siatka światła na dnie pod płytką wodą."""
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    warp = nt.nodes.new("ShaderNodeTexNoise")
    warp.inputs["Scale"].default_value = 0.8
    nt.links.new(geo.outputs["Position"], warp.inputs["Vector"])
    mx = mix_col(nt, geo.outputs["Position"], warp.outputs["Color"], 0.35, "ADD")
    vor = nt.nodes.new("ShaderNodeTexVoronoi")
    vor.voronoi_dimensions = "4D"
    vor.feature = "SMOOTH_F1"
    vor.inputs["Scale"].default_value = 0.9
    nt.links.new(sk(mx, "Result", True), vor.inputs["Vector"])
    ANIM.append((vor.inputs["W"], 1.0))
    c = math_node(nt, "POWER", map_range(nt, vor.outputs["Distance"], 0.25, 0.75, 0.0, 1.0), 3.0)
    return mul(nt, c, mul(nt, map_range(nt, depth, 0.02, 0.35, 0.0, 1.0), map_range(nt, depth, 1.2, 3.2, 1.0, 0.15)))


def sand_mat():
    m = bpy.data.materials.new("Sand")
    m.use_nodes = True
    nt = m.node_tree
    b = fps._bsdf(m)
    col = nt.nodes.new("ShaderNodeVertexColor")
    col.layer_name = "Col"
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(geo.outputs["Position"], sep.inputs[0])
    z = sep.outputs["Z"]
    tide, damp = value(nt, TIDE_SOCKETS, LOW), value(nt, DAMP_SOCKETS, HIGH)
    rag = map_range(nt, noise4(nt, 0.35, 4.0), 0.3, 0.7, -0.14, 0.14)
    zz = add(nt, z, rag)
    quick, film = attr(nt, "quick"), attr(nt, "film")
    # wilgotny (ciemniejszy) do linii ostatniej wody, mokry i lśniący tuż nad taflą i w zagłębieniach
    isdamp = map_range(nt, sub(nt, damp, zz), -0.06, 0.1, 0.0, 1.0)
    wet = map_range(nt, sub(nt, tide, zz), -0.5, -0.08, 0.0, 1.0)
    wet = math_node(nt, "MAXIMUM", wet, mul(nt, isdamp, math_node(nt, "MAXIMUM", film, mul(nt, quick, 0.85))))
    grain = map_range(nt, noise4(nt, 5.0, 6.0), 0.3, 0.7, 0.9, 1.1)
    g3 = nt.nodes.new("ShaderNodeCombineColor")
    for k in range(3):
        nt.links.new(grain, g3.inputs[k])
    base = sk(mix_col(nt, col.outputs["Color"], g3.outputs[0], 1.0, "MULTIPLY"), "Result", True)
    c1 = sk(mix_col(nt, base, (0.66, 0.56, 0.6), isdamp, "MULTIPLY"), "Result", True)
    c2 = sk(mix_col(nt, c1, (0.6, 0.58, 0.68), wet, "MULTIPLY"), "Result", True)
    c3 = sk(mix_col(nt, c2, (0.1, 0.06, 0.1), mul(nt, quick, 0.8)), "Result", True)
    nt.links.new(c3, b.inputs["Base Color"])
    nt.links.new(map_range(nt, wet, 0.0, 1.0, 0.8, 0.07), b.inputs["Roughness"])
    nt.links.new(map_range(nt, wet, 0.0, 1.0, 0.3, 0.9), b.inputs["Specular IOR Level"])
    # wzory światła pod wodą; nocą kroki i krawędź świecą
    depth = sub(nt, tide, z)
    nz = nt.nodes.new("ShaderNodeMath")
    nz.operation = "MULTIPLY"
    nt.links.new(caustics(nt, depth), nz.inputs[0])
    fps.reg(nz.inputs[1], 0.32, 0.2)
    b.inputs["Emission Color"].default_value = (0.55, 1.0, 0.92, 1)
    nt.links.new(nz.outputs[0], b.inputs["Emission Strength"])
    # zmarszczki na piasku: pasma w poprzek fal, znikają tam, gdzie lśni woda
    wav = nt.nodes.new("ShaderNodeTexWave")
    wav.bands_direction = "Y"
    wav.inputs["Scale"].default_value = 1.1
    wav.inputs["Distortion"].default_value = 7.0
    wav.inputs["Detail"].default_value = 2.0
    wav.inputs["Detail Scale"].default_value = 0.35
    nt.links.new(geo.outputs["Position"], wav.inputs["Vector"])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Distance"].default_value = 0.05
    nt.links.new(mul(nt, map_range(nt, wet, 0.0, 0.9, 0.55, 0.02), map_range(nt, z, 2.2, 3.0, 1.0, 0.0)), bump.inputs["Strength"])
    nt.links.new(wav.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


def water_mat():
    """Tafla: turkusowa i przejrzysta na płyciźnie, granatowa w głębi, piana przy brzegu i grzywy na mieliznach."""
    m = bpy.data.materials.new("TideWater")
    m.use_nodes = True
    m.surface_render_method = "BLENDED"
    nt = m.node_tree
    b = fps._bsdf(m)
    tide = value(nt, TIDE_SOCKETS, LOW)
    depth = sub(nt, tide, attr(nt, "ground"))
    deep = map_range(nt, depth, 0.3, 3.4, 0.0, 1.0)
    c1 = sk(mix_col(nt, (0.2, 0.74, 0.66), (0.03, 0.42, 0.5), map_range(nt, depth, 0.1, 1.5, 0.0, 1.0)), "Result", True)
    c2 = sk(mix_col(nt, c1, (0.01, 0.1, 0.27), deep), "Result", True)
    # piana: poszarpany pas przy krawędzi + druga, cieńsza linia za nią
    n = noise4(nt, 0.9, 4.0, 0.5)
    lace = map_range(nt, noise4(nt, 3.2, 3.0, 0.8, None, 1.2), 0.42, 0.56, 0.0, 1.0)
    dj = sub(nt, depth, map_range(nt, n, 0.3, 0.7, -0.05, 0.12))
    edge = mul(nt, map_range(nt, dj, 0.16, 0.05, 0.0, 1.0), map_range(nt, lace, 0, 1, 0.55, 1.0))
    line2 = mul(nt, map_range(nt, math_node(nt, "ABSOLUTE", sub(nt, dj, 0.27)), 0.0, 0.035, 1.0, 0.0), lace)
    # grzywy: pasma faz z głębokości i położenia, tylko na mieliznach od strony morza
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(geo.outputs["Position"], sep.inputs[0])
    ph = add(nt, mul(nt, sep.outputs["Y"], 0.34), mul(nt, noise4(nt, 0.03, 2.0), 13.0))
    w = value(nt, [], 0.0)
    ANIM.append((w, 5.0))
    crest = math_node(nt, "SINE", add(nt, ph, w))
    crest = mul(nt, map_range(nt, crest, 0.86, 0.99, 0.0, 1.0), map_range(nt, noise4(nt, 0.07, 3.0), 0.48, 0.6, 0.0, 1.0))
    crest = mul(nt, crest, map_range(nt, depth, 4.5, 2.5, 0.0, 1.0))
    crest = mul(nt, crest, mul(nt, map_range(nt, sep.outputs["Y"], 60.0, 130.0, 0.0, 1.0), map_range(nt, lace, 0, 1, 0.35, 1)))
    foam = math_node(nt, "MINIMUM", add(nt, edge, add(nt, mul(nt, line2, 0.5), mul(nt, crest, 0.85))), 1.0)
    c3 = sk(mix_col(nt, c2, (0.93, 0.96, 0.95), foam), "Result", True)
    nt.links.new(c3, b.inputs["Base Color"])
    alpha = add(nt, map_range(nt, depth, 0.0, 1.1, 0.16, 0.72), map_range(nt, depth, 1.1, 3.2, 0.0, 0.26))
    alpha = math_node(nt, "MAXIMUM", alpha, mul(nt, foam, 0.95))
    alpha = mul(nt, alpha, map_range(nt, dj, -0.02, 0.03, 0.0, 1.0))
    nt.links.new(alpha, b.inputs["Alpha"])
    nt.links.new(map_range(nt, foam, 0, 1, 0.06, 0.8), b.inputs["Roughness"])
    b.inputs["IOR"].default_value = 1.33
    b.inputs["Specular IOR Level"].default_value = 0.22
    # nocą świeci linia wody i grzywy
    glow = nt.nodes.new("ShaderNodeMath")
    glow.operation = "MULTIPLY"
    nt.links.new(add(nt, foam, mul(nt, map_range(nt, depth, 1.6, 0.1, 0.0, 1.0), mul(nt, lace, 0.1))), glow.inputs[0])
    fps.reg(glow.inputs[1], 0.0, 2.6)
    b.inputs["Emission Color"].default_value = (0.1, 0.62, 1.0, 1)
    nt.links.new(glow.outputs[0], b.inputs["Emission Strength"])
    rip = add(nt, mul(nt, noise4(nt, 0.55, 3.0, 0.7, (1.0, 1.9, 1.0)), 1.0), mul(nt, noise4(nt, 2.6, 2.0, 1.2), 0.25))
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.32
    bump.inputs["Distance"].default_value = 0.25
    nt.links.new(rip, bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], b.inputs["Normal"])
    return m


vc_mat("TRock", rough=0.78, bump=0.4, bump_scale=2.2)
vc_mat("DuneGrass", rough=0.6, glow=(0.3, 1.0, 0.8), glow_day=0.0, glow_night=0.9)
vc_mat("Salt", (0.95, 0.93, 0.96), 0.25, glow=(0.8, 0.85, 1.0), glow_day=0.0, glow_night=0.35)
vc_mat("Root", rough=0.62, bump=0.3, bump_scale=5.0)
vc_mat("RootLeaf", rough=0.5, glow=(0.3, 0.95, 0.8), glow_day=0.0, glow_night=1.6)
vc_mat("Jelly", rough=0.18, glow=(1.0, 0.5, 0.85), glow_day=0.25, glow_night=4.5)
vc_mat("JellyBark", (0.5, 0.42, 0.56), 0.5)
vc_mat("BellSkin", rough=0.35, glow=(1.0, 0.72, 0.35), glow_day=0.25, glow_night=6.0)
vc_mat("Kelp", rough=0.28, glow=(0.5, 1.0, 0.4), glow_day=0.0, glow_night=0.8)
vc_mat("Coral", rough=0.6, glow=(1.0, 0.45, 0.35), glow_day=0.0, glow_night=1.2)
vc_mat("Shell", rough=0.3)
vc_mat("Hull", rough=0.5, metallic=0.35, bump=0.12, bump_scale=5.0)
vc_mat("HullDark", (0.05, 0.045, 0.055), 0.7, metallic=0.3)
vc_mat("Crate", rough=0.6, metallic=0.2)
vc_mat("Reef", rough=0.55, bump=0.5, bump_scale=3.0)
vc_mat("Stone", rough=0.75, bump=0.3, bump_scale=1.6)
emit_mat("Pearl", (1.0, 0.9, 0.95), 0.5, 3.0)
emit_mat("Lamp", (1.0, 0.6, 0.2), 8.0, 30.0)
emit_mat("LightHouse", (1.0, 0.82, 0.45), 2.0, 60.0)
try:  # przeświecające dzwony
    _b = fps._bsdf(M["Jelly"])
    _b.inputs["Alpha"].default_value = 0.72
    M["Jelly"].surface_render_method = "DITHERED"
    _b.inputs["Subsurface Weight"].default_value = 0.3
except Exception as e:
    print("jelly", e)


def terrain():
    h, n2, n3, n1 = G["h"], G["n2"], G["n3"], G["n1"]
    X, Y = np.meshgrid(AX, AX, indexing="ij")

    def C(*c):
        return np.array(c)[None, None, :]
    k = nps(-0.5, 0.5, n1 + 0.4 * n3)[..., None]
    col = C(0.74, 0.55, 0.47) * (1 - k) + C(0.82, 0.64, 0.6) * k
    g = (nps(2.2, 3.1, h + 0.5 * n2) * nps(-0.35, 0.25, n2 + 0.5 * n3))[..., None]    # trawa na wydmach
    gk = nps(-0.5, 0.5, fbm(X, Y, 0.35, 91, 3))[..., None]
    col = col * (1 - g) + (C(0.1, 0.27, 0.24) * (1 - gk) + C(0.27, 0.44, 0.3) * gk) * g
    alg = (nps(-1.0, -2.2, h) * 0.75)[..., None]                                       # dno rynien
    col = col * (1 - alg) + C(0.2, 0.3, 0.28) * alg
    # pas muszli i wodorostów: dotąd sięga wysoka woda
    band = np.exp(-((h + 0.12 * n3 - 1.62) / 0.11) ** 2) * nps(-0.3, 0.2, fbm(X, Y, 0.5, 77, 3))
    band = band[..., None] * 0.8
    col = col * (1 - band) + C(0.2, 0.14, 0.16) * band
    col = col * (1 + 0.1 * n3[..., None])
    cols = np.concatenate([np.clip(col, 0, 1), np.ones(h.shape + (1,))], -1)
    grid_obj("Terrain", h, sand_mat(), cols, {"quick": G["quick"], "film": G["film"]})
    w = grid_obj("Water", np.zeros_like(h), water_mat(), None, {"ground": h})
    w.visible_shadow = False
    return w


# ---------------------------------------------------------------- skały

STRATA = [(0.17, 0.12, 0.22), (0.24, 0.16, 0.27), (0.13, 0.1, 0.18), (0.3, 0.19, 0.28)]


def rock_col(seed):
    r = random.Random(seed)
    off = r.uniform(0, 9)

    def f(u, v, p):
        w = pnoise(Vector((p.x * 0.25, p.y * 0.25, seed * 0.37)))
        t = (p.z * 1.4 + off + 0.9 * w) % 4
        a, b = STRATA[int(t) % 4], STRATA[(int(t) + 1) % 4]
        k = smooth(0.35, 0.65, t % 1)
        c = [lerp(a[i], b[i], k) for i in range(3)]
        n = pnoise(p * 1.3 + Vector((seed, 0, 0)))
        line = p.z + 0.25 * w
        if line < 1.45:          # poniżej wysokiej wody: pąkle, glony i koral
            bar = smooth(0.15, 0.35, pnoise(p * 2.6 + Vector((0, seed, 0)))) * smooth(-1.6, 0.2, line)
            c = [lerp(c[i], (0.62, 0.56, 0.5)[i], bar * 0.8) for i in range(3)]
            org = smooth(0.18, 0.4, n) * smooth(1.2, 0.2, line)
            c = [lerp(c[i], (0.85, 0.28, 0.14)[i], org * 0.8) for i in range(3)]
        else:
            lic = smooth(0.15, 0.4, n)
            c = [lerp(c[i], (0.28, 0.5, 0.42)[i], lic * 0.55 * smooth(1.6, 2.6, line)) for i in range(3)]
        return (c[0], c[1], c[2], 0)
    return f


def sea_rock(x, y, r, top, seed, stack=False):
    """Stół: podcięty na wysokości fal, płaski wierzch i półka +1,8 m. Ostaniec: wysoki, z przewężeniami."""
    b = Builder([])
    z0 = H(x, y) - 1.2
    rr = random.Random(seed)
    prof = []
    for i in range(22):
        z = lerp(z0, top, i / 21)
        k = 1.12 - 0.42 * math.exp(-((z - 0.25) / 0.95) ** 2)
        if stack:
            t = clamp01((z - 1.5) / max(top - 1.5, 1))
            k *= lerp(1.05, 0.5, t) * (1 + 0.07 * math.sin(z * 0.6 + seed))
        prof.append((r * k, z))
    prof += [(r * (0.36 if stack else 0.75), top + 0.22), (0.02, top + (1.0 if stack else 0.3))]
    sq = rr.uniform(0.7, 0.95)

    def deform(p, u, v):
        q = Vector((math.cos(v * math.tau) * 1.6, math.sin(v * math.tau) * 1.6, p.z * 0.13 + seed * 3.1))
        n = 1 + 0.42 * fractal(q, 0.7, 2.0, 5) + 0.022 * math.sin(p.z * 5 + 4 * pnoise(q))
        return Vector((p.x * n, p.y * n * sq, p.z + (0.35 * pnoise(p * 0.5) if p.z > top - 0.4 else 0)))
    lathe(b, prof, "TRock", Matrix.Translation((x, y, 0)) @ Matrix.Rotation(rr.uniform(0, 6), 4, "Z"), 44, rock_col(seed), deform)
    if not stack:       # półka dostępna z wody
        a = rr.uniform(0, math.tau)
        c = Vector((x + math.cos(a) * r * 0.85, y + math.sin(a) * r * 0.8, 1.35))
        fps.superblob(b, "TRock", Matrix.Translation(c) @ Matrix.Rotation(a, 4, "Z"), r * 0.5, r * 0.62, 0.5, 0.6,
                      rock_col(seed + 5), 10, 22, 0.35, seed)
    o = b.finish("SeaRock")
    return o


# ---------------------------------------------------------------- gatunki (warianty, potem kopie)

def hide_src(objs):
    for o in objs:
        o.hide_render = True
        o.hide_viewport = True
        o.location = (0, 0, -500)
    return objs


def inst(src, x, y, z, s=1.0, rot=None, tilt=0.0, name=None):
    o = bpy.data.objects.new(name or src.name + "_i", src.data)
    o.location = (x, y, z)
    o.scale = (s, s, s)
    o.rotation_euler = (rng.uniform(-tilt, tilt), rng.uniform(-tilt, tilt), rng.uniform(0, math.tau) if rot is None else rot)
    return link(o)


def v_grass(seed):
    r = random.Random(seed)
    b = Builder([])
    for _ in range(26):
        a, d = r.uniform(0, math.tau), 0.35 * math.sqrt(r.random())
        base = Vector((math.cos(a) * d, math.sin(a) * d, -0.05))
        L, lean = r.uniform(0.45, 1.0), r.uniform(0.1, 0.5)
        dr = Vector((math.cos(a), math.sin(a), 0)) * lean * 0.6 + Vector((0.3, 0.05, 0))
        t = r.uniform(0.8, 1.2)
        side = Vector((-math.sin(a + 1), math.cos(a + 1), 0))
        fps.ribbon(b, lambda u, base=base, L=L, dr=dr: base + Vector((0, 0, L * (u - 0.25 * u * u))) + dr * (L * u * u),
                   lambda u: 0.035 * (1 - u) + 0.003, side, 5, "DuneGrass",
                   lambda u, v, p, t=t: (lerp(0.08, 0.5, u) * t, lerp(0.22, 0.66, u) * t, lerp(0.22, 0.55, u) * t, u ** 4))
    return b.finish("VGrass")


def v_kelp(seed, up):
    """Wstęgi: przy odpływie leżą na piasku, w wodzie stoją i falują (dwa osobne modele)."""
    r = random.Random(seed)
    b = Builder([])
    for _ in range(9):
        a = r.uniform(0, math.tau)
        L = r.uniform(1.6, 2.7)
        d = Vector((math.cos(a), math.sin(a), 0))
        side = Vector((-d.y, d.x, 0))
        ph = r.uniform(0, 6)
        if up:
            path = lambda u, d=d, L=L, ph=ph, side=side: d * (0.1 + 0.35 * u) + Vector((0.5 * u * u, 0.25 * u, L * 0.85 * u)) + side * 0.14 * math.sin(u * 7 + ph)
        else:
            path = lambda u, d=d, L=L, ph=ph, side=side: (d * 0.5 + Vector((0.8, -0.35, 0))) * (L * u) + side * 0.2 * math.sin(u * 5 + ph) + Vector((0, 0, 0.16 * math.sin(math.pi * min(u * 3, 1)) + 0.035 + 0.02 * math.sin(u * 20)))
        t = r.uniform(0.75, 1.2)
        fps.ribbon(b, path, lambda u: 0.17 * math.sin(math.pi * (0.12 + 0.86 * u)) * (1 + 0.15 * math.sin(u * 40)), side, 18, "Kelp",
                   lambda u, v, p, t=t: ((0.16 + 0.2 * u) * t, (0.2 + 0.16 * u) * t, 0.06 * t, abs(v - 0.5) * 1.2 * u))
        for k in range(3):
            fps.blob(b, path(0.3 + 0.22 * k), 0.055, "Kelp", const((0.5, 0.4, 0.12), 0.7), 7)
    return b.finish("VKelp")


def v_tidebell(seed, opened):
    """Klosze na giętkich łodygach: otwarte przy odpływie, zwinięte i pochylone przed przypływem."""
    r = random.Random(seed)
    b = Builder([])
    for _ in range(8):
        a, d = r.uniform(0, math.tau), r.uniform(0.05, 0.4)
        L = r.uniform(0.7, 1.5)
        base = Vector((math.cos(a) * d, math.sin(a) * d, -0.05))
        out = Vector((math.cos(a), math.sin(a), 0))
        tip = base + out * (0.35 if opened else 0.5) * L + Vector((0, 0, L * (1.0 if opened else 0.8)))
        pts = [fps.fp_bez(base, base + Vector((0, 0, L * 0.75)), tip, i / 7) for i in range(8)]
        tube(b, pts, [0.035 - 0.0025 * i for i in range(8)], "BellSkin", 7, const((0.24, 0.4, 0.4)))
        s = r.uniform(0.14, 0.23)
        ax = (out * 0.55 + Vector((0, 0, 1))).normalized() if opened else (out + Vector((0, 0, -0.35))).normalized()
        mt = Matrix.Translation(tip) @ ax.to_track_quat("Z", "Y").to_matrix().to_4x4()
        if opened:
            prof = [(0.02, 0), (0.5, 0.25), (0.3, 0.7), (0.22, 1.1), (0.5, 1.5), (1.25, 1.62), (1.6, 1.3), (1.5, 1.28), (1.15, 1.5), (0.4, 1.4), (0.1, 1.0)]
            scal = 0.05
        else:
            prof = [(0.02, 0), (0.5, 0.25), (0.3, 0.7), (0.24, 1.0), (0.42, 1.3), (0.34, 1.9), (0.12, 2.4), (0.02, 2.5)]
            scal = 0.14

        def dfm(p, u, v, s=s, scal=scal):
            k = 1 + scal * u * math.sin(v * math.tau * 5 + p.z * 4)
            return Vector((p.x * s * k, p.y * s * k, p.z * s))
        lathe(b, prof, "BellSkin", mt, 24,
              lambda u, v, p: (lerp(0.16, 0.95, smooth(.25, .62, u)), lerp(0.16, 0.6, smooth(.3, .7, u)), lerp(0.42, 0.5, u), smooth(0.45, 0.65, u) * (.5 + .5 * math.sin(v * math.tau * 15)) ** 2), dfm)
        if opened:
            for k in range(6):
                q = mt @ Vector((s * .9 * math.cos(k * 1.05), s * .9 * math.sin(k * 1.05), s * (2.6 + .5 * (k % 2))))
                tube(b, [mt @ Vector((0, 0, s * 0.3)), q], [0.008, 0.005], "BellSkin", 5, const((1, 0.8, 0.5), 1))
                fps.blob(b, q, 0.022, "BellSkin", const((1, 0.85, 0.5), 1), 6)
    for k in range(7):
        a = k * 0.9
        o = Vector((math.cos(a), math.sin(a), 0))
        fps.ribbon(b, lambda u, o=o: o * 0.5 * u + Vector((0, 0, 0.3 * math.sin(math.pi * u * 0.7))),
                   lambda u: 0.16 * math.sin(math.pi * (0.1 + 0.88 * u)), Vector((-o.y, o.x, 0)), 6, "BellSkin",
                   const((0.14, 0.34, 0.34)))
    return b.finish("VBell")


def v_coral(seed):
    r = random.Random(seed)
    b = Builder([])
    pal = [(0.95, 0.32, 0.2), (0.98, 0.66, 0.16), (0.92, 0.35, 0.55), (0.55, 0.3, 0.75)][seed % 4]
    kind = seed % 3
    if kind == 0:       # rurki
        for _ in range(12):
            a, d = r.uniform(0, math.tau), r.uniform(0, 0.3)
            h, w = r.uniform(0.2, 0.65), r.uniform(0.05, 0.09)
            mt = Matrix.Translation((math.cos(a) * d, math.sin(a) * d, -0.05)) @ Matrix.Rotation(d * 1.3, 4, Vector((-math.sin(a), math.cos(a), 0)))
            lathe(b, [(w * 0.7, 0), (w * 0.8, h * 0.6), (w * 1.25, h), (w * 0.9, h), (w * 0.6, h * 0.7), (0.005, h * 0.6)], "Coral", mt, 12,
                  lambda u, v, p: (*[c * lerp(0.45, 1.1, u) for c in pal], smooth(0.4, 0.6, u)))
    elif kind == 1:     # gałązki
        def br(p, d, L, w, n):
            q = p + d * L
            tube(b, [p, p.lerp(q, 0.5) + Vector((0, 0, 0.02)), q], [w, w * 0.85, w * 0.7], "Coral", 7,
                 const([c * lerp(1.05, 0.6, n / 4) for c in pal], 1.0 if n == 0 else 0))
            if n:
                for _ in range(2 + (n > 2)):
                    br(q, (d + Vector((r.uniform(-.8, .8), r.uniform(-.8, .8), r.uniform(0, .5)))).normalized(), L * 0.75, w * 0.7, n - 1)
            else:
                fps.blob(b, q, w * 0.9, "Coral", const((1, 0.85, 0.75), 1), 6)
        br(Vector((0, 0, -0.05)), Vector((0, 0, 1)), 0.2, 0.05, 3)
    else:               # wachlarz-talerz
        for k in range(4):
            R = r.uniform(0.25, 0.45)
            fan = fp.Fan(R, r, span=math.radians(250), cup=0.25, ruffle=0.12, th=0.08)
            a = r.uniform(0, math.tau)
            d = Vector((math.cos(a), math.sin(a), 0.5))
            mt = Matrix.Translation(Vector((0, 0, 0.1 + 0.14 * k))) @ fp.frame(d).to_4x4()
            fp.fan_cap(b, fan, mt, "Coral", "Coral", lambda u, v, p: (*[c * lerp(0.5, 1.15, u) for c in pal], smooth(0.8, 1, u)),
                       lambda u, v, p: (*[c * 0.6 for c in pal], 0), 6, 22)
    return b.finish("VCoral")


def v_shell(seed):
    r = random.Random(seed)
    b = Builder([])
    c1, c2 = [((0.95, 0.75, 0.7), (0.75, 0.35, 0.42)), ((0.9, 0.87, 0.8), (0.5, 0.36, 0.5)), ((0.95, 0.62, 0.4), (0.96, 0.9, 0.82))][seed % 3]
    if seed % 2:        # wachlarz z żebrami (czasem z perłą)
        def pos(u, v):
            a = (v - 0.5) * 2.5
            rr = u * 0.2 * (1 + 0.05 * math.cos(v * 34))
            return Vector((rr * math.sin(a), rr * math.cos(a), 0.01 + 0.075 * math.sin(u * 2.4) + 0.008 * math.cos(v * 70) * u))
        b.grid(pos, 8, 36, "Shell", color=lambda u, v, p: (*[lerp(c1[i], c2[i], smooth(0.4, 0.6, 0.5 + 0.5 * math.sin(u * 26))) for i in range(3)], 0))
        if seed % 4 == 1:
            fps.blob(b, Vector((0, 0.1, 0.11)), 0.035, "Pearl", const((1, 1, 1)), 10)
    else:               # spirala obca: trzy zwoje rozchodzące się na boki
        pts, rad = [], []
        for i in range(46):
            t = i / 45
            a = t * math.tau * 2.6
            R = 0.17 * (1 - t) ** 1.2
            pts.append(Vector((R * math.cos(a), R * math.sin(a), 0.06 + 0.22 * t)))
            rad.append(0.075 * (1 - t) ** 0.9 + 0.004)
        tube(b, pts, rad, "Shell", 10, lambda u, v, p: (*[lerp(c1[i], c2[i], smooth(0.3, 0.7, 0.5 + 0.5 * math.sin(u * 60))) for i in range(3)], 0))
    return b.finish("VShell")


def v_pebble(seed):
    b = Builder([])
    r = random.Random(seed)
    for _ in range(5):
        s = r.uniform(0.05, 0.22)
        fps.superblob(b, "TRock", Matrix.Translation((r.uniform(-.5, .5), r.uniform(-.5, .5), s * 0.2)), s * 1.3, s, s * 0.65, 0.9,
                      (lambda c: lambda u, v, p: (*[q * (.85 + .25 * pnoise(p * 9)) for q in c], 0))(
                          r.choice([(.3, .22, .34), (.5, .38, .44), (.62, .5, .48), (.2, .16, .26), (.4, .46, .5)])), 7, 12, 0.3, seed)
    return b.finish("VPebble")


def v_salt(seed):
    """Saltbloom: rozeta białych płytek kryształu, warstwa na warstwie."""
    r = random.Random(seed)
    b = Builder([])
    for ring in range(5):
        n = 13 - ring * 2
        for k in range(n):
            a = math.tau * (k + 0.5 * (ring % 2)) / n + r.uniform(-.1, .1)
            el = 0.15 + ring * 0.3
            d = Vector((math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el)))
            L = (0.62 - 0.07 * ring) * r.uniform(0.85, 1.15)
            mt = Matrix.Translation(d * 0.08) @ fp.frame(d).to_4x4()
            w = 0.11
            pr = [Vector((0, 0, 0)), Vector((L * 0.6, w, 0)), Vector((L, 0, 0.0)), Vector((L * 0.6, -w, 0))]

            def pos(u, v, pr=pr, L=L, w=w):
                x = u * L
                ww = w * min(u / 0.55, (1 - u) / 0.45 + 0.02)
                ang = v * math.tau
                return Vector((x, ww * math.copysign(abs(math.cos(ang)) ** 0.5, math.cos(ang)), 0.035 * math.sin(ang) * (1 - u * 0.6)))
            t = r.uniform(0.85, 1.0)
            b.grid(pos, 5, 8, "Salt", mt, lambda u, v, p, t=t: (lerp(0.9, 1, u) * t, lerp(0.62, 0.98, u) * t, lerp(0.7, 1, u) * t, u))
    return b.finish("VSalt")


def v_jellyleaf(seed):
    r = random.Random(seed)
    b = Builder([])
    hgt = r.uniform(4.2, 6.5)
    lean = Vector((r.uniform(-1, 1), r.uniform(-1, 1), 0))
    pts = [Vector((0, 0, -0.3)) + lean * (t * t) + Vector((0.2 * math.sin(t * 6), 0.2 * math.cos(t * 5), hgt * t)) for t in [i / 9 for i in range(10)]]
    tube(b, pts, [0.26 * (1 - 0.75 * i / 9) for i in range(10)], "JellyBark", 11,
         lambda u, v, p: (*[c * (0.8 + 0.35 * math.sin(u * 50)) for c in (0.8, 0.75, 0.9)], 0), wobble=0.25)
    for k in range(17):
        t = r.uniform(0.45, 1.0)
        p0 = pts[min(int(t * 9), 9)]
        a = k * 2.4
        L = r.uniform(0.8, 2.3) * (1.35 - t * 0.6)
        tip = p0 + Vector((math.cos(a) * L, math.sin(a) * L, r.uniform(0.3, 1.1)))
        tube(b, [fps.fp_bez(p0, p0 + Vector((0, 0, 0.8)), tip, i / 5) for i in range(6)], [0.05 - 0.006 * i for i in range(6)], "JellyBark", 6,
             const((0.7, 0.6, 0.8)))
        s = r.uniform(0.3, 0.62)
        pal = r.choice([(0.95, 0.55, 0.78), (0.72, 0.6, 0.98), (0.5, 0.86, 0.92)])
        prof = [(0.02, 0.62), (0.45, 0.55), (0.8, 0.28), (1.0, -0.1), (0.96, -0.2), (0.72, 0.1), (0.02, 0.35)]
        lathe(b, prof, "Jelly", Matrix.Translation(tip), 22,
              lambda u, v, p, pal=pal: (*[lerp(1.0, c, smooth(0, 0.6, u)) for c in pal], smooth(0.4, 0.62, u) * 0.8 + 0.12),
              lambda p, u, v, s=s: p * s * (1 + 0.07 * math.sin(v * math.tau * 8) * u))
        for j in range(6):
            aa = j * math.tau / 6
            q = tip + Vector((math.cos(aa) * s * 0.7, math.sin(aa) * s * 0.7, 0))
            ln = r.uniform(0.5, 1.3)
            side = Vector((-math.sin(aa), math.cos(aa), 0))
            fps.ribbon(b, lambda u, q=q, ln=ln, aa=aa: q + Vector((0.18 * u, 0.1 * math.sin(u * 8 + aa), -ln * u)), lambda u: 0.05 * (1 - u) + 0.006, side, 8, "Jelly",
                       lambda u, v, p, pal=pal: (*pal, 0.6 * u))
    return b.finish("VJelly")


# ---------------------------------------------------------------- namorzyny Rootline

def root_col(u, v, p):
    n = pnoise(p * 1.7)
    c = [0.34 + 0.09 * n, 0.22 + 0.07 * n, 0.26 + 0.06 * n]
    if p.z < 1.5 + 0.2 * n:
        k = smooth(1.6, 0.6, p.z)
        c = [lerp(c[0], 0.16, k), lerp(c[1], 0.22, k), lerp(c[2], 0.2, k)]
    s = smooth(0.12, 0.3, pnoise(p * 2.3 + Vector((7, 0, 0)))) * math.exp(-((p.z - 1.7) / 0.5) ** 2)
    c = [lerp(c[0], 0.95, s), lerp(c[1], 0.9, s), lerp(c[2], 0.92, s)]
    return (*c, 0)


def rootline(x, y, hgt, seed):
    r = random.Random(seed)
    b = Builder([])
    c = Vector((x, y, 0))
    crown = 3.4
    n = 10
    for k in range(n):
        a = math.tau * k / n + r.uniform(-.2, .2)
        R = r.uniform(2.6, 5.2)
        e = V2(x + math.cos(a) * R, y + math.sin(a) * R)
        ez = H(e.x, e.y) - 0.5
        p0 = c + Vector((math.cos(a) * 0.35, math.sin(a) * 0.35, crown + r.uniform(-.3, .6)))
        p1 = c + Vector((math.cos(a) * R * 0.85, math.sin(a) * R * 0.85, crown - 0.2))
        p2 = Vector((e.x, e.y, ez))
        pts = [fps.fp_bez(p0, p1, p2, i / 9) + Vector((pnoise(Vector((i, k, seed))) * .15, pnoise(Vector((k, i, seed))) * .15, 0)) for i in range(10)]
        tube(b, pts, [lerp(0.3, 0.14, i / 9) for i in range(10)], "Root", 9, root_col, wobble=0.35, seed=k)
        if r.random() < 0.6:
            q = pts[4]
            a2 = a + r.choice((-.6, .6))
            q2 = V2(q.x + math.cos(a2) * 1.6, q.y + math.sin(a2) * 1.6)
            tube(b, [q, q + Vector((math.cos(a2) * 1.0, math.sin(a2) * 1.0, -.1)), Vector((q2.x, q2.y, H(q2.x, q2.y) - .3))], [0.13, 0.11, 0.07], "Root", 7, root_col)
    lean = Vector((r.uniform(-.8, .8), r.uniform(-.8, .8), 0))
    tr = [c + Vector((0, 0, crown - 0.5)) + lean * (t * t) + Vector((0.3 * math.sin(t * 5 + seed), 0.3 * math.cos(t * 4 + seed), (hgt - crown) * t)) for t in [i / 8 for i in range(9)]]
    tube(b, tr, [lerp(0.55, 0.2, i / 8) for i in range(9)], "Root", 12, root_col, wobble=0.4, seed=seed)
    for k in range(9):
        p0 = tr[r.randint(5, 8)]
        a = k * 2.4 + seed
        L = r.uniform(1.4, 3.6)
        tip = p0 + Vector((math.cos(a) * L, math.sin(a) * L, r.uniform(0.2, 1.4)))
        tube(b, [fps.fp_bez(p0, p0 + Vector((math.cos(a) * .5, math.sin(a) * .5, 0.9)), tip, i / 5) for i in range(6)], [0.14 - .018 * i for i in range(6)], "Root", 7, root_col)
        # korona z talerzowatych, postrzępionych liści piętrami
        for j in range(5):
            R = r.uniform(0.55, 1.15)
            q = tip + Vector((r.uniform(-.9, .9), r.uniform(-.9, .9), r.uniform(-.35, .5)))
            t = r.uniform(0.75, 1.2)
            w0 = r.uniform(0, 6)
            lathe(b, [(0.03, 0.05), (0.35, 0.12), (0.75, 0.05), (1.0, -0.14)], "RootLeaf", Matrix.Translation(q) @ Matrix.Rotation(r.uniform(-.35, .35), 4, "X"), 42,
                  lambda u, v, p, t=t: (lerp(0.1, 0.34, u) * t, lerp(0.34, 0.62, u) * t, lerp(0.36, 0.5, u) * t, smooth(0.86, 1, u)),
                  lambda p, u, v, R=R, w0=w0: Vector((p.x * R * (1 + .14 * u * math.sin(v * math.tau * 7 + w0)), p.y * R * (1 + .14 * u * math.sin(v * math.tau * 7 + w0)), p.z * R + .06 * u * math.sin(v * math.tau * 5))))
            if r.random() < 0.5:
                for m_ in range(3):
                    qa = q + Vector((r.uniform(-.5, .5) * R, r.uniform(-.5, .5) * R, -0.05))
                    ln = r.uniform(.4, 1.1)
                    tube(b, [qa, qa - Vector((0, 0, ln))], [0.015, 0.01], "RootLeaf", 5, const((.3, .5, .45)))
                    fps.blob(b, qa - Vector((0, 0, ln)), 0.05, "Salt", const((1, .95, .97), 1), 6)
    b.finish("Rootline")


BRIDGES = []


def root_bridge(a, c, seed, z=2.15):
    """Splecione korzenie między drzewami: jedyna sucha droga przy wysokiej wodzie."""
    b = Builder([])
    r = random.Random(seed)
    A, C = Vector((*a, 0)), Vector((*c, 0))
    d = (C - A).normalized()
    side = Vector((-d.y, d.x, 0))
    line = [A.lerp(C, i / 14) + side * 0.8 * math.sin(i / 14 * math.pi * 1.5 + seed) + Vector((0, 0, z + 0.35 * math.sin(i / 14 * math.pi))) for i in range(15)]
    BRIDGES.append(line)
    tube(b, line, [0.62 + .1 * math.sin(i * 1.7) for i in range(15)], "Root", 16, root_col, wobble=0.3, seed=seed)
    for k in range(4):
        ph = k * 1.57
        tube(b, [p + side * 0.58 * math.cos(i * 0.75 + ph) + Vector((0, 0, -0.1 + 0.5 * math.sin(i * 0.75 + ph))) for i, p in enumerate(line)],
             [0.16] * 15, "Root", 8, root_col, wobble=0.3, seed=k)
    for i in range(2, 13, 2):
        p = line[i]
        q = V2(p.x + r.uniform(-1.4, 1.4), p.y + r.uniform(-1.4, 1.4))
        tube(b, [p, p.lerp(Vector((q.x, q.y, 0)), 0.5) + Vector((0, 0, .5)), Vector((q.x, q.y, H(q.x, q.y) - .4))], [0.2, 0.15, 0.11], "Root", 8, root_col, wobble=.3)
    b.finish("RootBridge")


# ---------------------------------------------------------------- Wrak "Nadziei"

def hull_point(t, a):
    """t wzdłuż (0 rufa, 1 dziób), a dookoła; spłaszczona, kanciasta beczka z nosem."""
    L = 46.0
    w = 5.6 * (smooth(-0.12, 0.12, t) * 0.25 + 0.75) * (1 - smooth(0.74, 1.0, t) ** 2.0 * 0.66)
    h = 4.4 * (1 - smooth(0.78, 1.0, t) ** 2.0 * 0.62)
    ca, sa = math.cos(a), math.sin(a)
    e = 0.62
    return Vector((-L / 2 + L * t, w * math.copysign(abs(ca) ** e, ca), h * math.copysign(abs(sa) ** e, sa) - 1.0 * smooth(0.7, 1, t)))


def hull_col(u_rng):
    def f(u, v, p):
        t = u
        ca, sa = math.cos(v * math.tau), math.sin(v * math.tau)
        n = fractal(Vector((t * 9, ca * 1.3, sa * 1.3 + 4)), .7, 2, 4)
        n2 = fractal(Vector((t * 40, ca * 5, sa * 1.6)), .7, 2, 3)      # zacieki w dół
        c = (0.72, 0.68, 0.62)
        if 0.10 < v < 0.17 or 0.33 < v < 0.40:
            c = (0.85, 0.33, 0.1)                                   # pas w kolorze kolonii
        seam = (t * 24) % 1 < 0.09 or (v * 18) % 1 < 0.1
        rust = smooth(0.0, 0.4, n + 0.45 * n2)
        c = [lerp(c[i], (0.34, 0.13, 0.06)[i], rust * 0.85) for i in range(3)]
        if seam:
            c = [x * 0.35 for x in c]
        low = smooth(0.35, -0.3, math.sin(v * math.tau) + 0.35 * n)  # dół: glony i pąkle do linii wody
        c = [lerp(c[i], (0.13, 0.2, 0.14)[i], low * 0.85) for i in range(3)]
        if n2 > 0.38 and low > 0.4:
            c = (0.75, 0.7, 0.62)
        return (*c, 0)
    return f


def hull_piece(t0, t1, seed, mt, torn0, torn1):
    b = Builder([])
    nu, nv = int(240 * (t1 - t0)), 150
    cf = hull_col(None)
    uv, cl = b.uv, b.col
    for inner in (0, 1):
        mi = b.mat_index("HullDark" if inner else "Hull")
        V = []
        for i in range(nu + 1):
            t = lerp(t0, t1, i / nu)
            row = []
            for j in range(nv):
                p = hull_point(t, j / nv * math.tau)
                if inner:
                    p = Vector((p.x, p.y * 0.94, p.z * 0.94))
                dent = 0.18 * pnoise(Vector((t * 12, math.cos(j / nv * math.tau) * 2, math.sin(j / nv * math.tau) * 2 + seed)))
                row.append(b.bm.verts.new(mt @ (p * (1 + dent * 0.25))))
            V.append(row)
        for i in range(nu):
            t = lerp(t0, t1, (i + .5) / nu)
            for j in range(nv):
                v = (j + .5) / nv
                jag = 0.05 * abs(pnoise(Vector((v * 14, seed, 0)))) + 0.03 * abs(pnoise(Vector((v * 45, seed, 3))))
                if (torn0 and t - t0 < jag * 1.7) or (torn1 and t1 - t < jag * 1.7):
                    continue
                if pnoise(Vector((t * 13, v * 11, seed + .5))) > 0.46:      # dziury po wyrwanych płytach
                    continue
                j2 = (j + 1) % nv
                q = [V[i][j], V[i + 1][j], V[i + 1][j2], V[i][j2]]
                if inner:
                    q.reverse()
                f = b.bm.faces.new(q)
                f.material_index = mi
                f.smooth = True
                for lo in f.loops:
                    lo[cl] = cf(t0 + (t1 - t0) * (i + (lo.vert in (V[i + 1][j], V[i + 1][j2]))) / nu, (j + (lo.vert in (V[i][j2], V[i + 1][j2]))) / nv, lo.vert.co)
    for k in range(int((t1 - t0) * 22)):           # wręgi widać w dziurach i w wyrwie
        t = lerp(t0, t1, (k + .3) / ((t1 - t0) * 22))
        ring = [mt @ (hull_point(t, j / 28 * math.tau) * 0.955) for j in range(29)]
        ring = [mt @ Vector((hull_point(t, 0).x, *(hull_point(t, j / 28 * math.tau).yz * 0.95))) for j in range(29)]
        tube(b, ring, [0.16] * 29, "HullDark", 6, const((1.6, 1.0, 0.8)), cap_end=False)
    o = b.finish("HullPiece")
    return o


def crate(b, mt, half, cf):
    """Skrzynia z żebrowanymi ścianami."""
    for ax in range(3):
        for s in (1, -1):
            o1, o2 = (ax + 1) % 3, (ax + 2) % 3

            def pos(u, v):
                q = [0, 0, 0]
                q[o1], q[o2] = (u * 2 - 1) * half[o1], (v * 2 - 1) * half[o2]
                rim = min(u, v, 1 - u, 1 - v) < .08
                rib = 0 if rim else -.05 - (.05 if (q[0 if ax else 1] * 3.2) % 1 < .5 else 0)
                q[ax] = s * (half[ax] + rib)
                return Vector(q)
            b.grid(pos, 26, 26, "Crate", mt, cf, flip=s < 0)


def wreck():
    c = Vector((WRECK.x, WRECK.y, 0))
    z0 = H(c.x, c.y)
    Ry = lambda d, ax: Matrix.Rotation(math.radians(d), 4, ax)
    rear = Matrix.Translation(c + Vector((-3, 0, z0 + 3.3))) @ Ry(-14, "Z") @ Ry(4, "Y") @ Ry(17, "X")
    front = Matrix.Translation(c + Vector((4.5, -3.6, z0 + 2.5))) @ Ry(-34, "Z") @ Ry(7, "Y") @ Ry(-9, "X")
    hull_piece(0.0, 0.55, 1, rear, False, True)
    hull_piece(0.6, 1.0, 2, front, True, False)
    b = Builder([])
    r = random.Random(4)
    for (y, z) in ((-2.9, 1.0), (2.9, 1.0), (0, -1.6)):     # dysze silników
        mt = rear @ Matrix.Translation((-23, y, z)) @ Ry(-90, "Y")
        lathe(b, [(1.1, -1.2), (1.2, 0.2), (1.7, 1.9), (1.85, 2.4), (1.7, 2.4), (1.05, 0.5), (0.02, 0.3)], "Hull", mt, 28,
              lambda u, v, p: (*[k_ * (0.55 + .45 * math.sin(u * 40) ** 2) for k_ in ((0.3, 0.24, 0.24) if u < .75 else (.07, .06, .07))], 0))
    # okna mostka, statecznik, antena, lampy
    for k in range(6):
        a = math.radians(34 + k * 22)
        p = front @ (hull_point(0.885, a) * .955)
        fps.superblob(b, "HullDark", Matrix.Translation(p) @ front.to_3x3().to_4x4(), 0.8, 0.5, 0.32, 0.5, const((.5, .9, 1.2)), 10, 16)
    fin = [(0, 0), (5.5, 0), (2.2, 6.2), (0.4, 6.4)]
    fp_ = lambda u, v: Vector((lerp(lerp(fin[0][0], fin[1][0], u), lerp(fin[3][0], fin[2][0], u), v), 0.28 * math.sin(math.pi * u) * (1 - .5 * v), lerp(0, 6.3, v)))
    for s in (1, -1):
        b.grid(lambda u, v, s=s: Vector((fp_(u, v).x, s * fp_(u, v).y, fp_(u, v).z)), 12, 14, "Hull", rear @ Matrix.Translation((-21, 0, 3.6)),
               lambda u, v, p: ((.8, .32, .1, 0) if .55 < v < .75 else (.5 + .2 * pnoise(p), .4, .34, 0)), flip=s < 0)
    ant = [rear @ Vector((-6 + .1 * i, .5 * math.sin(i * .6), 4 + i * .8)) for i in range(8)]
    tube(b, ant, [.09 - .008 * i for i in range(8)], "HullDark", 6, const((2, 1.6, 1.4)))
    fps.blob(b, ant[-1], .16, "Lamp", const((1, 1, 1)), 10)
    for (t, a) in ((.12, 60), (.3, 118), (.46, 62)):
        fps.blob(b, rear @ (hull_point(t, math.radians(a)) * 1.02), .2, "Lamp", const((1, 1, 1)), 10)
    # wyrwane płyty, kable i kontenery
    for k in range(26):
        x, y = c.x + r.uniform(-26, 30), c.y + r.choice((-1, 1)) * r.uniform(7, 17)
        mt = Matrix.Translation((x, y, H(x, y) + .1)) @ Ry(r.uniform(0, 360), "Z") @ Ry(r.uniform(-28, 28), "X")
        sx = r.uniform(.5, 1.7)
        fps.superblob(b, "Hull", mt, sx, sx * .7, .06, .3, lambda u, v, p: (*[q * (.7 + .5 * pnoise(p)) for q in (.5, .3, .2)], 0), 5, 14)
    cols = [(.85, .36, .1), (.16, .45, .5), (.75, .7, .62), (.8, .62, .16)]
    for k, (dx, dy, yaw, tilt) in enumerate(((9, -13, 20, 5), (12.5, -14.5, 65, -12), (4, -15.5, -10, 24), (19, -10, 40, 8), (-8, -12, 5, -6),
                                            (-14, -15, 80, 14), (9.4, -13.2, 34, 3), (25, -16, 10, -18), (-2, 12, 40, 9), (15, 10, 70, -8))):
        x, y = c.x + dx, c.y + dy
        z = H(x, y) + (.75 if k != 6 else 2.5)
        mt = Matrix.Translation((x, y, z)) @ Ry(yaw, "Z") @ Ry(tilt if k != 6 else 0, "Y")
        cc = cols[k % 4]

        def cf(u, v, p, cc=cc):
            q = mt.inverted() @ p
            rib = .65 if (q.x * 3.2) % 1 < .25 else 1.0
            rst = smooth(0, .4, pnoise(p * 1.1))
            lw = smooth(.9, -.2, p.z) * .6
            a_ = [lerp(cc[i] * rib, (.3, .12, .06)[i], rst * .7) for i in range(3)]
            return (*[lerp(a_[i], (.13, .2, .14)[i], lw) for i in range(3)], 0)
        crate(b, mt, (1.9, 1.0, 1.0), cf)
    for k in range(9):                              # kable zwisające z wyrwy
        p = rear @ (hull_point(.53, math.radians(r.uniform(10, 170))) * .9)
        e = Vector((p.x + r.uniform(1, 3), p.y + r.uniform(-1.5, 1.5), 0))
        e.z = max(H(e.x, e.y), p.z - r.uniform(1.5, 4))
        tube(b, [fps.fp_bez(p, Vector((p.x + 1, p.y, p.z - 1.6)), e, i / 8) for i in range(9)], [.05] * 9, "HullDark", 6, const((1.6, .8, .5)))
    b.finish("WreckBits")


# ---------------------------------------------------------------- Zatoka, latarnia, lądowisko, niebo

def bay():
    """Arena: krąg skał otwarty na dwie strony, płyty (na nich nie wyskoczy) i zakopana kopuła z dwiema kleszczami."""
    for k in range(15):
        a = math.tau * k / 15 + .1
        if k in (9, 10, 3):
            continue
        R = BAY_R + 5 + 2.5 * math.sin(k * 2.3)
        sea_rock(BAY.x + math.cos(a) * R, BAY.y + math.sin(a) * R, 3.0 + 1.2 * math.sin(k * 1.7), 3.2 + 3.6 * abs(math.sin(k * 1.3)), 70 + k, k % 3 == 0)
    b = Builder([])
    r = random.Random(2)
    for k in range(7):
        a = k * .9 + .3
        d = 9 + 12 * ((k * .618) % 1)
        x, y = BAY.x + math.cos(a) * d, BAY.y + math.sin(a) * d
        fps.superblob(b, "TRock", Matrix.Translation((x, y, H(x, y) + .12)) @ Matrix.Rotation(a, 4, "Z"), 2.3, 1.9, .62, .55, rock_col(90 + k), 12, 30, .12, k)
    c = Vector((BAY.x + 1, BAY.y + 2, H(BAY.x, BAY.y) - 1.1))

    def reef(u, v, p):
        n, n2 = pnoise(p * .9), pnoise(p * 2.4)
        q = [(.36, .2, .34), (.9, .36, .2), (.95, .68, .25), (.3, .55, .5)]
        k = int((n + 1) * 3.2 + n2 + 3 * pnoise(p * 5)) % 4
        s = smooth(1.0, 0.0, p.z - H(p.x, p.y))
        return (*[lerp(q[k][i] * (.75 + .5 * n2), .42 - .06 * i, s * .8) for i in range(3)], 0)
    lathe(b, [(5.9, -.6), (6.0, .6), (5.7, 1.8), (4.9, 3.0), (3.5, 3.9), (1.8, 4.4), (.02, 4.5)], "Reef", Matrix.Translation(c), 60, reef,
          lambda p, u, v: p * (1 + .13 * fractal(p * .6, .7, 2, 4)) + Vector((0, 0, .22 * abs(math.sin(v * math.tau * 5.5)) * (1 - u))))

    def claw(base, d, size, wide, seed):
        """Kleszcza wystająca z piasku: dwa wygięte sierpy z ząbkami."""
        side = Vector((-d.y, d.x, 0))
        for s in (1, -1):
            pts, rad = [], []
            for i in range(12):
                t = i / 11
                bow = math.sin(math.pi * min(t * 1.05, 1)) * wide * s
                pts.append(base + Vector((0, 0, -.8 + size * t)) + d * (.45 * size * t * t) + side * bow * (1 if s > 0 else .55))
                rad.append(size * .16 * (1 - t) ** .7 * (1.25 if s > 0 else .8) + .03)
            tube(b, pts, rad, "Reef", 16, lambda u, v, p: (*[lerp((.3, .14, .26)[i], (.96, .74, .55)[i], smooth(.25, .95, u)) * (.85 + .3 * pnoise(p * 2)) for i in range(3)], 0), wobble=.16, seed=seed)
            for i in range(2, 10):
                q = pts[i] - side * s * rad[i] * .9
                fps.blob(b, q, rad[i] * .34, "Reef", const((.96, .86, .7)), 8)
    claw(c + Vector((-5.4, -3.8, .9)), Vector((-.3, -1, 0)).normalized(), 4.6, 1.15, 1)
    claw(c + Vector((4.9, -4.2, .9)), Vector((.5, -1, 0)).normalized(), 2.9, .55, 2)
    b.finish("Bay")
    vs = [v_coral(s) for s in range(40, 46)]
    for k in range(22):
        a, e = r.uniform(0, math.tau), r.uniform(.55, 1.35)
        p = c + Vector((math.cos(a) * math.cos(e) * 4.9, math.sin(a) * math.cos(e) * 4.9, math.sin(e) * 3.3))
        inst(r.choice(vs), p.x, p.y, p.z, r.uniform(.7, 1.5), tilt=.5)
    hide_src(vs)


def lighthouse():
    b = Builder([])
    mt = Matrix.Translation((LIGHT.x, LIGHT.y, -8)) @ Matrix.Rotation(math.radians(7), 4, Vector((.5, 1, 0)))

    def cf(u, v, p):
        n = pnoise(p * .25)
        sp = (u * 9 + v) % 1
        c = (.5, .44, .5) if sp < .5 else (.3, .24, .34)
        return (*[lerp(c[i] * (.85 + .4 * n), (.22, .34, .28)[i], smooth(9, 3, p.z + 3 * n)) for i in range(3)], 0)
    prof = [(13, 0), (10.5, 8), (8.2, 20), (6.8, 34), (6.0, 48), (6.4, 52), (9.2, 55), (9.4, 57), (6.2, 57.5)]
    lathe(b, prof, "Stone", mt, 48, cf, lambda p, u, v: p * (1 + .02 * pnoise(p * .3)) + Vector((.5 * math.cos((u * 9 + v) * math.tau) * math.cos(v * math.tau), .5 * math.cos((u * 9 + v) * math.tau) * math.sin(v * math.tau), 0)))
    for k in range(9):                                # pęknięta korona: żebra trzymają soczewkę, dwóch brakuje
        if k in (2, 3):
            continue
        a = math.tau * k / 9
        pts = [mt @ Vector((math.cos(a) * R, math.sin(a) * R, z)) for R, z in ((6.2, 57), (8.4, 62), (7.6, 68), (3.0, 73))]
        tube(b, pts, [.7, .6, .5, .35], "Stone", 8, const((.34, .28, .38)))
    lathe(b, [(.1, 59.5), (3.2, 61), (4.0, 64.5), (3.2, 68), (.1, 69.5)], "LightHouse", mt, 28, const((1, 1, 1)))
    for k in range(5):                                # okna wzdłuż spirali
        z, a = 15 + k * 8, -1.2 + k * .5
        R = np.interp(z, [p[1] for p in prof[:5]], [p[0] for p in prof[:5]]) + .2
        fps.superblob(b, "LightHouse" if k == 3 else "HullDark", mt @ Matrix.Translation((math.cos(a) * R, math.sin(a) * R, z)), .9, .9, 1.7, .7, const((1, 1, 1)), 8, 12)
    b.finish("Lighthouse")
    sea_rock(LIGHT.x - 16, LIGHT.y - 6, 11, 6, 301)
    sea_rock(LIGHT.x + 17, LIGHT.y + 3, 8, 9, 302, True)


def landing_pad():
    b = Builder([])
    z = H(PAD.x, PAD.y)
    lathe(b, [(3.4, -.3), (3.4, .1), (3.25, .16), (2.5, .16), (2.45, .12), (.01, .12)], "PadMetal", Matrix.Translation((PAD.x, PAD.y, z)), 48, const((1, 1, 1)))
    for k in range(8):
        a = k * math.tau / 8
        fps.blob(b, Vector((PAD.x + math.cos(a) * 3.1, PAD.y + math.sin(a) * 3.1, z + .2)), .09, "PadLight", const((1, 1, 1)), 10)
    b.finish("Pad")


def moon():
    """Duży blady księżyc nisko nad morzem: to on porusza wodą."""
    m = bpy.data.materials.new("Moon")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    mx = nt.nodes.new("ShaderNodeMixShader")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 2.2
    nz.inputs["Detail"].default_value = 7.0
    nt.links.new(tc.outputs["Object"], nz.inputs["Vector"])
    c = mix_col(nt, (.62, .6, .8), (1, .93, .95), map_range(nt, nz.outputs["Fac"], .38, .62, 0, 1))
    nt.links.new(sk(c, "Result", True), em.inputs["Color"])
    fps.reg(em.inputs["Strength"], .95, 1.3)
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    dot = nt.nodes.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    nt.links.new(geo.outputs["Normal"], dot.inputs[0])
    dot.inputs[1].default_value = (-.45, -.75, .5)
    al = nt.nodes.new("ShaderNodeMath")
    al.operation = "MULTIPLY"
    nt.links.new(map_range(nt, dot.outputs["Value"], -.15, .5, 0.0, 1.0), al.inputs[0])
    fps.reg(al.inputs[1], .8, .95)
    nt.links.new(al.outputs[0], mx.inputs[0])
    nt.links.new(tr.outputs[0], mx.inputs[1])
    nt.links.new(em.outputs[0], mx.inputs[2])
    nt.links.new(mx.outputs[0], out.inputs["Surface"])
    m.surface_render_method = "BLENDED"
    m.use_backface_culling = True
    bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=32, radius=1, location=(-330, 1250, 235))
    o = bpy.context.object
    o.scale = (105, 105, 105)
    o.data.materials.append(m)
    o.data.shade_smooth()
    o.visible_shadow = False
    return o


# ---------------------------------------------------------------- rozsiew

TIDE_PAIRS = {"low": [], "high": []}      # obiekty widoczne tylko przy danej wodzie


def scatter():
    grass, shells, peb = [v_grass(s) for s in range(5)], [v_shell(s) for s in range(8)], [v_pebble(s) for s in range(5)]
    corals, salts = [v_coral(s) for s in range(9)], [v_salt(s) for s in range(3)]
    kl, ku = [v_kelp(s, False) for s in range(4)], [v_kelp(s, True) for s in range(4)]
    bo, bc = [v_tidebell(s, True) for s in range(3)], [v_tidebell(s, False) for s in range(3)]
    jel = [v_jellyleaf(s) for s in range(4)]
    k = .35 if FAST else 1.0

    def pts(n, lo, hi, focus=.65, slope=1.0):
        out, tries = [], 0
        while len(out) < n and tries < n * 60:
            tries += 1
            if rng.random() < focus:
                c, R = rng.choice(FOCUS)
                a, d = rng.uniform(0, math.tau), R * rng.random() ** .8
                x, y = c.x + math.cos(a) * d, c.y + math.sin(a) * d
            else:
                x, y = rng.uniform(-195, 195), rng.uniform(-185, 170)
            if math.hypot(x - PAD.x, y - PAD.y) < 4.5 or blocked(x, y):
                continue
            z = H(x, y)
            if lo < z < hi and samp("slope", x, y) < slope:
                out.append((x, y, z))
        return out
    for x, y, z in pts(int(5200 * k), 2.1, 9):
        if pnoise(Vector((x * .12, y * .12, 3))) > -.12:
            inst(rng.choice(grass), x, y, z, rng.uniform(.6, 1.15))
    for x, y, z in pts(int(1150 * k), 1.45, 1.8, .7):                 # linia wysokiej wody
        inst(rng.choice(shells if rng.random() < .7 else peb), x, y, z, rng.uniform(.5, 1.1), tilt=.5)
    for x, y, z in pts(int(1500 * k), -1.5, 1.4, .75):
        inst(rng.choice(shells), x, y, z, rng.uniform(.5, 1.3), tilt=.5)
    for x, y, z in pts(int(420 * k), -3, 1.6):
        inst(rng.choice(peb), x, y, z, rng.uniform(.5, 1.4))
    for x, y, z in pts(int(260 * k), -2.6, -.1):                       # koral w grupach
        for _ in range(rng.randint(2, 5)):
            xx, yy = x + rng.uniform(-1.1, 1.1), y + rng.uniform(-1.1, 1.1)
            if not blocked(xx, yy):
                inst(rng.choice(corals), xx, yy, H(xx, yy), rng.uniform(.6, 1.5), tilt=.15)
    for x, y, z in pts(int(520 * k), -2.8, -.35):
        i, s, ro = rng.randrange(4), rng.uniform(.7, 1.3), rng.uniform(-.5, .5)
        TIDE_PAIRS["low"].append(inst(kl[i], x, y, z, s, ro))
        TIDE_PAIRS["high"].append(inst(ku[i], x, y, z, s, ro))
    for x, y, z in pts(int(120 * k), 1.7, 3.2, .7):
        i, s, ro = rng.randrange(3), rng.uniform(.8, 1.25), rng.uniform(0, 6)
        TIDE_PAIRS["low"].append(inst(bo[i], x, y, z, s, ro))
        TIDE_PAIRS["high"].append(inst(bc[i], x, y, z, s, ro))
    for x, y, z in pts(10, .6, 1.9, .5):                               # tarasy Saltbloom
        for _ in range(9):
            xx, yy = x + rng.uniform(-2, 2), y + rng.uniform(-2, 2)
            if not blocked(xx, yy):
                inst(rng.choice(salts), xx, yy, H(xx, yy), rng.uniform(.5, 1.5), tilt=.15)
    for (x, y, r, top) in ISLES[1:]:
        for _ in range(3 if r > 15 else 2):
            a, d = rng.uniform(0, math.tau), r * rng.uniform(.1, .5)
            xx, yy = x + math.cos(a) * d, y + math.sin(a) * d
            if H(xx, yy) > 2.0 and not blocked(xx, yy, 2):
                inst(rng.choice(jel), xx, yy, H(xx, yy), rng.uniform(.8, 1.2), name="Jellyleaf")
    for (x, y, s) in ((-13, -111, 1.0), (14.5, -108, .85), (45, -92, .9)):
        if H(x, y) > 1.7:
            inst(rng.choice(jel), x, y, H(x, y), s, name="Jellyleaf")
    for (x, y, t) in ((-3.4, -113.2, 0), (4.6, -112.3, 1), (READ.x - 9, READ.y - 1.5, 2)):
        TIDE_PAIRS["low"].append(inst(bo[t], x, y, H(x, y), 1.2, 1.0))
        TIDE_PAIRS["high"].append(inst(bc[t], x, y, H(x, y), 1.2, 1.0))
    hide_src(grass + shells + peb + corals + salts + kl + ku + bo + bc + jel)


# ---------------------------------------------------------------- kadry

def eye(x, y, up):
    return Vector((x, y, H(x, y) + up))


def define_views():
    global GEOM, FOCUS
    GEOM = {
        "low": dict(cam=eye(1.5, -124.5, 3.6), target=Vector((3, -60, 1.2)), lens=26, player=V2(1.0, -116.2), face=V2(.15, 1)),
        "reading": dict(cam=Vector((READ.x - 1.5, READ.y - 17.5, 7.4)), target=Vector((READ.x - .5, READ.y - 1, -.3)), lens=26,
                        player=V2(READ.x - 2.6, READ.y - 5.5), face=V2(1, .35)),
        "mangroves": dict(cam=Vector((-34, -62.5, 4.6)), target=Vector((-44.5, -50.5, 3.0)), lens=27, face=V2(-.65, -.75)),
        "wreck": dict(cam=Vector((-72, -31.5, 4.4)), target=Vector((-97, 0, 3.2)), lens=25, player=V2(-77.5, -23), face=V2(-.6, 1)),
        "bay": dict(cam=Vector((84, 13.5, 4.4)), target=Vector((98, 46, 1.6)), lens=27, player=V2(89.5, 23.5), face=V2(.4, 1)),
        "over": dict(cam=Vector((-250, -330, 265)), target=Vector((0, 12, 0)), lens=30, player=None),
        "cycle": dict(cam=Vector((-12, -133, 14.5)), target=Vector((8, -40, 0)), lens=27, player=V2(1.0, -116.2), face=V2(.15, 1)),
    }
    FOCUS = [(V2(3, -100), 26), (V2(6, -72), 30), (V2(READ.x, READ.y), 13), (V2(READ.x - 4, READ.y - 5), 8), (V2(-42, -54), 17),
             (V2(-80, -18), 15), (V2(-95, -10), 20), (V2(93, 34), 17)]


def blocked(x, y, r=1.1):
    for k, g in GEOM.items():
        if k in ("over",):
            continue
        c = g["cam"]
        if math.hypot(x - c.x, y - c.y) < 2.6 + r:
            return True
        p = g.get("player")
        if p is not None and math.hypot(x - p.x, y - p.y) < .55 + r * .4:
            return True
    return any(math.hypot(x - t[0], y - t[1]) < t[2] * .95 for t in TABLES)


# ---------------------------------------------------------------- farmer, światło, render

def add_farmer():
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "art", "models", "chars", "farmer", "farmer_b.glb"))
    new = [o for o in bpy.data.objects if o not in before]
    rig = link(bpy.data.objects.new("Farmer", None))
    arm = next(o for o in new if o.type == "ARMATURE")
    for o in new:
        if o.parent is None:
            o.parent = rig
        if o.type == "MESH" and o.name.startswith("Ico"):
            o.hide_render = True
    arm.animation_data_clear()
    return rig, arm


def pose_farmer(arm, swim=False, stride=0.0):
    """Poza T -> ręce w dół (albo pływanie); obrót liczony w osiach świata postaci."""
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix()
    bpy.context.view_layer.update()

    def turn(name, axis, deg):
        pb = arm.pose.bones.get(name)
        if pb is None:
            return
        mw = pb.matrix.copy()
        piv = Matrix.Translation(mw.translation)
        pb.matrix = piv @ Matrix.Rotation(math.radians(deg), 4, axis) @ piv.inverted() @ mw
        bpy.context.view_layer.update()
    for s, sg in (("Left", 1), ("Right", -1)):
        if swim:
            turn(s + "UpperArm", "Y", 20 * sg)
            turn(s + "UpperArm", "Z", -38 * sg)
            turn(s + "LowerArm", "Z", -25 * sg)
            turn(s + "UpperLeg", "X", 16 * sg)
            turn(s + "LowerLeg", "X", 22)
        else:
            turn(s + "UpperArm", "Y", 71 * sg)
            turn(s + "UpperArm", "X", 24 * sg * stride)
            turn(s + "LowerArm", "X", -14 - 12 * stride)
            turn(s + "UpperLeg", "X", -22 * sg * stride)
            turn(s + "LowerLeg", "X", 14 * stride)


def place(rig, arm, p, face, z=None, swim=False, stride=.8):
    for o in rig.children_recursive:
        if o.type == "MESH" and not o.name.startswith("Ico"):
            o.hide_render = p is None
    if p is None:
        return
    pose_farmer(arm, swim, stride)
    rig.location = (p.x, p.y, H(p.x, p.y) if z is None else z)
    yaw = math.atan2(face.y, face.x) + math.pi / 2
    rig.rotation_euler = (math.radians(52) if swim else 0, 0, yaw)


def aim(cam, v):
    cam.location = v["cam"]
    cam.data.lens = v["lens"]
    cam.rotation_euler = (v["target"] - v["cam"]).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam


def set_tide(level, water, damp=HIGH, closed=None):
    for s in TIDE_SOCKETS:
        s.default_value = level
    for s in DAMP_SOCKETS:
        s.default_value = max(damp, level)
    water.location.z = level
    closed = level > 0 if closed is None else closed
    for o in TIDE_PAIRS["low"]:
        o.hide_render = closed
    for o in TIDE_PAIRS["high"]:
        o.hide_render = not closed


def set_light(env, night):
    bg, sun, so = env
    for sock, day, nite in fps.GLOW:
        sock.default_value = nite if night else day
    vol = fps.HAZE_VOL
    sky = fps.SKY
    if night:
        hz, zn, st, sun.energy, sun.color, d = (.035, .05, .12), (.006, .008, .03), 1.0, .55, (.62, .7, 1.0), (.35, -.6, -.5)
        vol.inputs["Color"].default_value = (.35, .42, .7, 1)
        vol.inputs["Density"].default_value = .0005
    else:
        hz, zn, st, sun.energy, sun.color, d = (1.0, .66, .56), (.03, .34, .95), 0.0, 4.6, (1.0, .9, .78), (.62, .34, -.52)
        vol.inputs["Color"].default_value = (1.0, .9, .92, 1)
        vol.inputs["Density"].default_value = .00016
    sk(sky["mix"], "A").default_value = (*hz, 1)
    sk(sky["mix"], "B").default_value = (*zn, 1)
    sky["stars"].default_value = st * 5
    sky["aurora"].default_value = 0.0
    sky["bg"].inputs["Strength"].default_value = 1.0
    so.rotation_euler = Vector(d).to_track_quat("-Z", "Y").to_euler()


def main():
    build_heights()
    define_views()
    h = G["h"]
    inner = np.ix_(np.abs(AX) <= HALF, np.abs(AX) <= HALF)
    print("grzaska", samp("quick", READ.x + 3.2, READ.y - 6), H(READ.x + 3.2, READ.y - 6))
    print("zalane przy wysokiej wodzie: %.0f%%, przy odpływie: %.0f%%" % (100 * np.mean(h[inner] < HIGH), 100 * np.mean(h[inner] < LOW)))
    water = terrain()
    for i, (x, y, r, top) in enumerate(TABLES):
        sea_rock(x, y, r, top, 10 + i)
    for i, (x, y, r, top) in enumerate(STACKS):
        sea_rock(x, y, r, top, 40 + i, True)
    for i, (x, y, hh) in enumerate(GROVE):
        rootline(x, y, hh, i + 1)
    root_bridge(GROVE[0][:2], GROVE[1][:2], 1)
    root_bridge(GROVE[1][:2], GROVE[2][:2], 2)
    root_bridge(GROVE[2][:2], GROVE[5][:2], 3)
    wreck()
    bay()
    lighthouse()
    landing_pad()
    scatter()
    moon_o = moon()
    haze = fps.box_obj("Haze", (0, 260, 60), (1000, 1000, 150), 0.0, M["Haze"] if "Haze" in M else fps.M_HAZE)
    env = fps.world_and_sun()
    fps.setup_render()
    scene.eevee.shadow_pool_size = '1024'
    rig, arm = add_farmer()
    cam = link(bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")))
    cam.data.clip_end = 4000
    set_tide(LOW, water)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "source", "tidal_shallows.blend"), compress=True)

    def shot(view, tide, fname, night=False, **kw):
        v = GEOM[view]
        set_light(env, night)
        set_tide(tide, water)
        place(rig, arm, kw.pop("p", v.get("player")), v.get("face"), **kw)
        aim(cam, v)
        fps.render(fname)

    if "low" in VIEWS:
        shot("low", LOW, "tidal_1_low_tide.png")
    if "high" in VIEWS:
        shot("low", HIGH, "tidal_2_high_tide.png")
    if "reading" in VIEWS:
        shot("reading", LOW, "tidal_3_reading.png")
    if "mangroves" in VIEWS:
        q = BRIDGES[0][8]
        shot("mangroves", HIGH, "tidal_4_mangroves_high.png", p=V2(q.x, q.y), z=q.z + .72)
    if "wreck" in VIEWS:
        shot("wreck", LOW, "tidal_5_wreck.png")
    if "bay" in VIEWS:
        shot("bay", -.5, "tidal_6_bay.png")
    if "night" in VIEWS:
        shot("low", -.2, "tidal_7_night.png", night=True)
    if "over_low" in VIEWS or "over_high" in VIEWS:
        haze.hide_render = True
        if "over_low" in VIEWS:
            shot("over", LOW, "tidal_8_overview_low.png")
        if "over_high" in VIEWS:
            shot("over", HIGH, "tidal_9_overview_high.png")
        haze.hide_render = False
    if "cycle" in VIEWS:
        render_cycle(cam, rig, arm, env, water)


def render_cycle(cam, rig, arm, env, water):
    """Pełny cykl w skrócie: odpływ, przypływ, wysoka woda, odpływ."""
    v = GEOM["cycle"]
    set_light(env, False)
    place(rig, arm, v["player"], v["face"], stride=.1)
    aim(cam, v)
    scene.render.resolution_x, scene.render.resolution_y = 640, 360
    scene.eevee.taa_render_samples = 12
    d = os.path.join(SKETCH_DIR, "_cycle_frames")
    os.makedirs(d, exist_ok=True)
    n = 16 if FAST else 60
    for i in range(n):
        t = i / n
        k = smooth(.14, .44, t) - smooth(.64, .94, t)
        lv = lerp(LOW, HIGH, k)
        # piasek wysycha powoli, więc ślad wysokiej wody zostaje przez cały cykl
        set_tide(lv, water, closed=.1 < t < .9)
        for sock, sp in ANIM:
            sock.default_value = sp * (math.sin(t * math.tau) * .9 if sp != 5.0 else -t * math.tau * 4 / 5.0)
        path = os.path.join(d, f"f{i:03d}.png")
        if os.path.exists(path):      # przerwany render wznawia się od brakującej klatki
            continue
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)
    ff = shutil.which("ffmpeg")
    if ff:
        subprocess.run([ff, "-y", "-loglevel", "error", "-framerate", "10", "-i", os.path.join(d, "f%03d.png"), "-vf",
                        "split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4",
                        os.path.join(SKETCH_DIR, "tidal_10_cycle.gif")], check=False)
        shutil.rmtree(d, ignore_errors=True)


if __name__ == "__main__":
    main()
