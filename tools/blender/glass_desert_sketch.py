"""Szkic Szklanej Pustyni (etap 1, "Morze Szklanych Wydm"): bryły + rendery nastroju do akceptacji (nie modele do gry).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/glass_desert_sketch.py -- [widoki...]

Widoki: landing, reading, shade, fulgurite, oasis, herd, plants, night, map, sweep (bez argumentów wszystkie).
Env SKETCH_FAST=1 = mały podgląd (szybko).
Wynik: art/source/sketches/desert_*.png + desert_10_shadows.gif, źródło art/source/glass_desert.blend.
Korzysta z tools/blender/forest_props.py (Builder, tube, lathe) i frost_peaks_sketch.py (materiały, niebo, render).

Plan: docs/Szklana_Pustynia_plan.md. Układ w metrach: X wschód, Y północ (w grze -Z). Słońce liczone tym samym wzorem
co DayNight._light_dir, więc długość i kierunek cieni są takie jak w grze.
Wysokość terenu to funkcja height(X, Y) na tablicach numpy: ta sama dla całej mapy i dla gęstych łat przy kamerach.
"""
import bpy, bmesh, math, os, random, sys, subprocess, shutil
import numpy as np
from mathutils import Vector, Matrix
from mathutils.noise import fractal

sys.path.insert(0, os.path.dirname(__file__))
import frost_peaks_sketch as fs  # noqa: E402  (tylko funkcje i materiały; main() Szczytów się nie uruchamia)

fp = fs.fp
M, T, rot_x, rot_y, rot_z = fs.M, fs.T, fs.rot_x, fs.rot_y, fs.rot_z
const, blob, superblob, lerp, smooth = fs.const, fs.blob, fs.superblob, fs.lerp, fs.smooth
vc_mat, emit_mat, math_node, map_range, mix_col, sk, reg = (fs.vc_mat, fs.emit_mat, fs.math_node, fs.map_range,
                                                            fs.mix_col, fs.sk, fs.reg)
scene = bpy.context.scene
FAST = fs.FAST
OUT = fs.SKETCH_DIR
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ALL = ["landing", "reading", "shade", "fulgurite", "oasis", "herd", "plants", "night", "map", "sweep"]
VIEWS = [a for a in ARGV if a in ALL] or ALL

HALF = 200.0
WIND = Vector((0.5, -0.866))          # dokąd wieje; strome zbocza wydm patrzą w tę stronę
PAD = Vector((0.0, -140.0))
FULG = Vector((22.0, 40.0))           # Great Fulgurite
OASIS = Vector((-125.0, -15.0))
ARENA = Vector((118.0, 112.0))        # niecka Glimmerjawa
READ = Vector((70.0, -104.0))         # kadr "czytanie piasku"
HERD = Vector((-60.0, -82.0))         # otwarta niecka, przez którą idzie stado
SHADE = Vector((76.0, -18.0))         # skała do porównania pór dnia
PLANTS = Vector((-34.0, -128.0))


# ---------------------------------------------------------------- szum i teren (numpy)

def _hash(ix, iy, seed):
    n = (ix.astype(np.int64) * 374761393 + iy.astype(np.int64) * 668265263 + seed * 1442695040888963) & 0x7fffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
    return ((n ^ (n >> 16)) & 0xffff) / 65535.0 * math.tau


def perlin(x, y, seed=0):
    x, y = np.asarray(x, float), np.asarray(y, float)
    ix, iy = np.floor(x), np.floor(y)
    fx, fy = x - ix, y - iy
    u, v = fx * fx * fx * (fx * (fx * 6 - 15) + 10), fy * fy * fy * (fy * (fy * 6 - 15) + 10)

    def g(dx, dy):
        a = _hash(ix + dx, iy + dy, seed)
        return np.cos(a) * (fx - dx) + np.sin(a) * (fy - dy)
    return ((g(0, 0) * (1 - u) + g(1, 0) * u) * (1 - v) + (g(0, 1) * (1 - u) + g(1, 1) * u) * v) * 1.5


def fbm(x, y, seed=0, octaves=4):
    s, a, k = 0.0, 0.5, 1.0
    for o in range(octaves):
        s = s + a * perlin(np.asarray(x) * k, np.asarray(y) * k, seed + o * 17)
        a *= 0.5
        k *= 2.03
    return s


def cracks(x, y, seed=0):
    """Odległość od krawędzi komórek Voronoi (0 = pęknięcie): płytki wyschniętej skorupy."""
    ix, iy = np.floor(x), np.floor(y)
    a, b = np.full(x.shape, 9.0), np.full(x.shape, 9.0)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            h = _hash(ix + dx, iy + dy, seed)
            d = np.hypot(ix + dx + .5 + .42 * np.cos(h) - x, iy + dy + .5 + .42 * np.sin(h * 3) - y)
            b = np.where(d < a, a, np.minimum(b, d))
            a = np.minimum(a, d)
    return b - a


def sst(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def dist(X, Y, c):
    return np.hypot(X - c.x, Y - c.y)


FUNNEL = READ + Vector((6.0, 0.8))
CRUST = READ + Vector((1.2, 4.6))


def dunes(X, Y):
    """Wysokość wydm i faza w poprzek grzbietu (0..1; grzbiet ok. 0,72)."""
    s = X * WIND.x + Y * WIND.y
    c = -X * WIND.y + Y * WIND.x
    s = s + 26.0 * fbm(c / 95.0, s / 150.0, 3, 3) + 5.0 * perlin(c / 24.0, s / 60.0, 9)
    ph = s / 54.0
    f = ph - np.floor(ph)
    up = np.clip(f / 0.74, 0, 1)
    up = up ** 1.35 * (1.35 - 0.35 * up)
    dn = 1.0 - sst(0.72, 1.0, f)
    prof = np.where(f < 0.74, up, dn)
    amp = 4.5 + 9.0 * sst(-0.35, 0.45, fbm(X / 120.0 + 5.2, Y / 120.0, 21, 3))
    return prof * amp, f


def fields(X, Y):
    """Wysokość, szkło, skorupa, lej, oaza (zieleń) w punktach."""
    r = np.maximum(np.abs(X), np.abs(Y))
    d, f = dunes(X, Y)
    d = d * (1.0 + 0.9 * sst(190.0, 330.0, r))
    base = 5.0 * fbm(X / 130.0, Y / 130.0, 40, 3)
    h = base + d
    glass = sst(0.5, 0.6, f) * (1.0 - sst(0.9, 0.97, f))
    blot = fbm(X / 34.0, Y / 34.0, 60, 3) + 0.10 * perlin(X / 3.2, Y / 3.2, 61)
    glass = glass * sst(0.04, 0.10, blot)
    for c, r0, r1, z in ((PAD, 13.0, 34.0, 1.2), (FULG, 12.0, 34.0, 4.0), (OASIS, 22.0, 52.0, -1.0),
                         (ARENA, 25.0, 46.0, -1.5), (READ, 11.0, 24.0, 2.0), (HERD, 20.0, 46.0, 1.0),
                         (SHADE, 12.0, 32.0, 2.4), (PLANTS, 8.0, 20.0, 1.4),
                         (Vector((9, -97)), 12.0, 46.0, 2.4), (Vector((15, -48)), 8.0, 44.0, 3.2),
                         (FULG + Vector((6, -50)), 18.0, 40.0, 3.6)):
        k = sst(r0, r1, dist(X, Y, c))
        h = h * k + (z + 0.5 * fbm(X / 14.0, Y / 14.0, 77, 2)) * (1 - k)
        glass = glass * k
    # oaza: misa z wodą
    do = dist(X, Y, OASIS) + 3.0 * perlin(X / 9.0, Y / 9.0, 5)
    h = h - 2.2 * (1 - sst(8.0, 17.0, do))
    green = 1 - sst(22.0, 33.0, do + 3.0 * perlin(X / 4.0, Y / 4.0, 6))
    # szklany rozbryzg wokół Fulgurite (piorun stopił piasek)
    df = dist(X, Y, FULG)
    an = np.arctan2(Y - FULG.y, X - FULG.x)
    reach = 13.0 + 6.0 * perlin(np.cos(an) * 2.4, np.sin(an) * 2.4, 8) + 5.0 * np.abs(np.sin(an * 5.5)) ** 6
    glass = np.maximum(glass, 1 - sst(reach - 0.8, reach + 0.3, df))
    # arena: płaty szkła w niecce
    da = dist(X, Y, ARENA)
    glass = np.maximum(glass, (1 - sst(22.0, 26.0, da)) * sst(0.06, 0.12, fbm(X / 13.0, Y / 13.0, 90, 2)))
    h = h + 5.0 * sst(27.0, 36.0, da) * (1 - sst(38.0, 52.0, da))
    # kadr "czytania": z tyłu szklany stok, z prawej lej, pośrodku skorupa
    u = (X - READ.x) * 0.25 + (Y - READ.y)
    ridge = sst(8.5, 18.0, u) * (1 - sst(24.0, 60.0, dist(X, Y, READ + Vector((-4, 16)))))
    h = h + 6.5 * ridge
    rb = u + 1.2 * perlin(X / 3.0, Y / 3.0, 31)
    tongue = (1 - sst(4.4, 4.75, np.abs(X - READ.x + 6.0 + 2.6 * perlin(Y / 3.2, X / 5.0, 33)
                                       + 0.25 * (Y - READ.y)))) * sst(1.2, 1.5, rb + 2.2 * perlin(X / 1.6, 0 * Y + 3.3, 37)) * (1 - sst(26.0, 30.0, rb))
    glass = np.maximum(glass, tongue)
    dq = dist(X, Y, FUNNEL)
    funnel = 1 - sst(0.3, 3.4, dq)
    h = h - 1.5 * funnel ** 1.3 + 0.12 * np.exp(-((dq - 3.5) / 0.5) ** 2)
    dc = dist(X, Y, CRUST) * 1.0 + 0.9 * perlin(X / 1.7, Y / 1.7, 44)
    crust = (1 - sst(2.9, 3.2, dc)) * (1 - tongue)
    h = h + 0.10 * glass + 0.22 * np.sqrt(np.clip(tongue, 0, 1)) + 0.07 * crust * sst(0.02, 0.12, cracks(X / 0.75, Y / 0.75, 5))
    return h, glass, crust, 1 - sst(1.2, 3.6, dq), green, f, dq


def H(x, y):
    return float(fields(np.array([float(x)]), np.array([float(y)]))[0][0])


def srgb(*c):
    return np.array([((v / 255.0 + 0.055) / 1.055) ** 2.4 for v in c])


def sv(*c):
    """Kolor do Buildera (warstwa bajtowa trzyma sRGB)."""
    return tuple(v / 255.0 for v in c)


SAND_A, SAND_B = srgb(236, 178, 104), srgb(232, 146, 112)
SAND_LOW, SAND_CREST = srgb(176, 108, 100), srgb(250, 212, 150)
GLASS_A, GLASS_B = srgb(96, 178, 150), srgb(214, 168, 84)
CRUST_C, FUNNEL_C = srgb(238, 224, 206), srgb(120, 70, 74)
GREEN_A, GREEN_B = srgb(64, 128, 108), srgb(112, 84, 140)


def ground_mesh(name, xs, ys, keep=None):
    X, Y = np.meshgrid(xs, ys, indexing="ij")
    h, glass, crust, funnel, green, f, dq = fields(X, Y)
    nx, ny = len(xs), len(ys)
    n1 = np.clip(0.5 + 0.9 * fbm(X / 60.0, Y / 60.0, 101, 3), 0, 1)[..., None]
    n2 = np.clip(0.5 + 0.8 * fbm(X / 7.0, Y / 7.0, 120, 3), 0, 1)[..., None]
    col = SAND_A * (1 - n1) + SAND_B * n1
    lo = (1 - sst(0.02, 0.3, f))[..., None] * 0.55
    col = col * (1 - lo) + SAND_LOW * lo
    cr = (sst(0.55, 0.74, f) * (1 - sst(0.78, 0.9, f)))[..., None] * 0.6
    col = col * (1 - cr) + SAND_CREST * cr
    col = col * (0.9 + 0.2 * n2)
    g = glass[..., None]
    n3 = np.clip(0.45 + 1.3 * fbm(X / 11.0, Y / 11.0, 140, 3), 0, 1)[..., None]
    gc = GLASS_A * (1 - n3) + GLASS_B * n3
    swirl = np.abs(fbm(X / 6.0 + 1.5 * perlin(X / 5.0, Y / 5.0, 151), Y / 6.0, 150, 3))[..., None]
    gc = gc * (0.28 + 0.5 * sst(0.0, 0.22, swirl)) + srgb(255, 236, 180) * 0.5 * (1 - sst(0.0, 0.035, swirl))
    edge = (glass * (1 - glass) * 4)[..., None]
    col = col * (1 - g) + gc * g
    col = col * (1 - 0.35 * edge)
    c = crust[..., None]
    crack = (1 - sst(0.02, 0.10, cracks(X / 0.75, Y / 0.75, 5)))[..., None]
    col = col * (1 - c) + (CRUST_C * (1 - 0.6 * crack)) * c
    q = funnel[..., None]
    sw = 0.5 + 0.5 * np.sin(np.arctan2(Y - FUNNEL.y, X - FUNNEL.x) * 3 + np.sqrt(np.maximum(dq, 0.01)) * 9)
    col = col * (1 - q) + FUNNEL_C * (0.75 + 0.5 * sw[..., None]) * q
    gr = green[..., None]
    col = col * (1 - gr) + (GREEN_A * n2 + GREEN_B * (1 - n2)) * gr
    ii, jj = np.meshgrid(np.arange(nx - 1), np.arange(ny - 1), indexing="ij")
    if keep is not None:
        m = keep(0.5 * (xs[ii] + xs[ii + 1]), 0.5 * (ys[jj] + ys[jj + 1]))
        ii, jj = ii[m], jj[m]
    a = (ii * ny + jj).ravel()
    faces = np.stack([a, a + ny, a + ny + 1, a + 1], axis=1)
    me = bpy.data.meshes.new(name)
    me.from_pydata(np.stack([X.ravel(), Y.ravel(), h.ravel()], 1).tolist(), [], faces.tolist())
    me.shade_smooth()
    k = nx * ny
    ca = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    ca.data.foreach_set("color", np.concatenate([col.reshape(-1, 3), np.ones((k, 1))], 1).astype(np.float32).ravel())
    # maska: R szkło, G gładkie (skorupa, lej, zieleń: bez fal piasku), B żar nocą
    still = np.maximum(np.maximum(glass, crust), np.maximum(green, funnel))
    vein = (1 - sst(0.0, 0.07, np.abs(fbm(X / 9.0, Y / 9.0, 160, 3))))
    heat = glass * (0.05 + 0.75 * sst(0.66, 0.73, f) * (1 - sst(0.74, 0.80, f)) + 0.45 * vein) + 1.4 * glass * (1 - glass)
    mk = me.color_attributes.new("Mask", "FLOAT_COLOR", "POINT")
    mk.data.foreach_set("color", np.stack([glass.ravel(), still.ravel(), np.clip(heat, 0, 1).ravel(), np.ones(k)], 1)
                        .astype(np.float32).ravel())
    me.materials.append(M["DGround"])
    return fs.link(bpy.data.objects.new(name, me))


PATCHES = [(PAD, 26), (READ, 17), (FULG, 24), (OASIS, 30), (HERD + Vector((0, -6)), 26), (SHADE, 28), (PLANTS, 13)]


def terrain():
    def outside(x, y):
        k = np.ones(x.shape, bool)
        for c, r in PATCHES:
            k &= ~((np.abs(x - round(c.x)) < r) & (np.abs(y - round(c.y)) < r))
        return k
    ground_mesh("Ground", np.arange(-HALF - 20, HALF + 20.1, 1.0), np.arange(-HALF - 20, HALF + 20.1, 1.0), outside)
    for i, (c, r) in enumerate(PATCHES):
        st = (0.25 if FAST else 0.1) if r < 20 else (0.4 if FAST else 0.2)
        n = int(round(2 * r / st)) + 1
        ground_mesh(f"Patch{i}", np.linspace(round(c.x) - r, round(c.x) + r, n),
                    np.linspace(round(c.y) - r, round(c.y) + r, n))
    far = np.arange(-900, 900.1, 10.0)
    ground_mesh("Far", far, far, lambda x, y: np.maximum(np.abs(x), np.abs(y)) > HALF + 15)


# ---------------------------------------------------------------- materiały

def ground_mat():
    m = bpy.data.materials.new("DGround")
    m.use_nodes = True
    nt = m.node_tree
    b = fs._bsdf(m)
    col = nt.nodes.new("ShaderNodeVertexColor")
    col.layer_name = "Col"
    nt.links.new(col.outputs["Color"], b.inputs["Base Color"])
    mask = nt.nodes.new("ShaderNodeVertexColor")
    mask.layer_name = "Mask"
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(mask.outputs["Color"], sep.inputs[0])
    glass, still, heat = sep.outputs[0], sep.outputs[1], sep.outputs[2]
    nt.links.new(math_node(nt, "SUBTRACT", 0.88, math_node(nt, "MULTIPLY", glass, 0.78)), b.inputs["Roughness"])
    nt.links.new(math_node(nt, "MULTIPLY", glass, 0.7), b.inputs["Coat Weight"])
    b.inputs["Coat Roughness"].default_value = 0.06
    tc = nt.nodes.new("ShaderNodeTexCoord")
    cam = nt.nodes.new("ShaderNodeCameraData")
    near = map_range(nt, cam.outputs["View Distance"], 12.0, 60.0, 1.0, 0.0)
    # drobne fale piasku w poprzek wiatru
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Rotation"].default_value[2] = -math.atan2(WIND.y, WIND.x)
    nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
    wav = nt.nodes.new("ShaderNodeTexWave")
    wav.wave_type, wav.bands_direction = "BANDS", "X"
    for k, v in (("Scale", 1.5), ("Distortion", 4.5), ("Detail", 2.0), ("Detail Scale", 0.35)):
        wav.inputs[k].default_value = v
    nt.links.new(mp.outputs[0], wav.inputs["Vector"])
    b1 = nt.nodes.new("ShaderNodeBump")
    b1.inputs["Distance"].default_value = 0.05
    nt.links.new(math_node(nt, "MULTIPLY", near, math_node(nt, "SUBTRACT", 0.8, math_node(nt, "MULTIPLY", still, 0.8))),
                 b1.inputs["Strength"])
    nt.links.new(wav.outputs["Fac"], b1.inputs["Height"])
    # miękkie fałdy zastygłego szkła
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 0.55
    nz.inputs["Detail"].default_value = 1.0
    nt.links.new(tc.outputs["Object"], nz.inputs["Vector"])
    b2 = nt.nodes.new("ShaderNodeBump")
    b2.inputs["Distance"].default_value = 0.5
    nt.links.new(math_node(nt, "MULTIPLY", glass, 0.5), b2.inputs["Strength"])
    nt.links.new(nz.outputs["Fac"], b2.inputs["Height"])
    nt.links.new(b1.outputs["Normal"], b2.inputs["Normal"])
    nt.links.new(b2.outputs["Normal"], b.inputs["Normal"])
    # żar nocą + rzadkie iskry ziaren w dzień
    b.inputs["Emission Color"].default_value = (1.0, 0.34, 0.1, 1)
    mul = nt.nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    nt.links.new(heat, mul.inputs[0])
    reg(mul.inputs[1], 0.0, 1.7)
    nt.links.new(mul.outputs[0], b.inputs["Emission Strength"])
    M["DGround"] = m


def glass_mat(name, color, rough=0.12, trans=0.45, glow=(1.0, 0.42, 0.14), day=0.05, night=1.2):
    m = vc_mat(name, color, rough, glow, day, night)
    b = fs._bsdf(m)
    b.inputs["Transmission Weight"].default_value = trans
    b.inputs["Coat Weight"].default_value = 0.5
    for k, v in (("use_raytrace_refraction", True), ("thickness_mode", "SLAB")):
        try:
            setattr(m, k, v)
        except Exception as e:
            print("glass", k, e)
    return m


def materials():
    ground_mat()
    vc_mat("DRock", rough=0.85, bump=0.35, bump_scale=2.0)
    glass_mat("Glaze", (1, 1, 1), 0.1, 0.35, day=0.03, night=0.9)
    glass_mat("Fulg", (1, 1, 1), 0.16, 0.45, day=0.1, night=1.5)
    glass_mat("Bead", (1, 1, 1), 0.06, 0.7, day=0.1, night=1.0)
    vc_mat("Skin", rough=0.55, glow=(0.3, 0.95, 0.85), glow_day=0.15, glow_night=4.0, bump=0.12, bump_scale=3.0)
    vc_mat("Leaf", rough=0.5, glow=(0.95, 0.35, 0.75), glow_day=0.12, glow_night=2.2)
    vc_mat("Veil", rough=0.4, glow=(1.0, 0.45, 0.7), glow_day=0.32, glow_night=1.3)
    vc_mat("Cloth", rough=0.9, bump=0.2, bump_scale=8.0)
    vc_mat("Bark", rough=0.8, bump=0.3, bump_scale=3.0)
    vc_mat("DPad", (0.2, 0.22, 0.25), 0.5, metallic=0.6)
    w = fs.ice_mat("DWater", (0.08, 0.5, 0.52), 0.04, 0.35, (0.1, 0.7, 0.65), 0.12, 0.7)
    fs._bsdf(w).inputs["IOR"].default_value = 1.33
    emit_mat("DPadLight", (0.3, 0.95, 1.0), 3.0, 12.0)
    emit_mat("Amber", (1.0, 0.55, 0.15), 2.0, 9.0)
    emit_mat("Teal", (0.25, 1.0, 0.85), 1.2, 8.0)
    emit_mat("SunSpot", (1.0, 0.85, 0.5), 7.0, 0.0)


# ---------------------------------------------------------------- skały ze szklaną polewą

ROCK_A, ROCK_B, ROCK_C = Vector(sv(112, 66, 82)), Vector(sv(186, 112, 88)), Vector(sv(226, 178, 140))
GL_A, GL_B = Vector(sv(116, 196, 168)), Vector(sv(232, 176, 92))


def rock_col(u, v, p):
    n = fractal(p * 0.35, 0.7, 2.0, 3)
    z = p.z * 1.7 + n * 1.6
    c = ROCK_A.lerp(ROCK_B, 0.5 + 0.5 * math.sin(z * 1.5))
    c = c.lerp(ROCK_C, smooth(0.65, 0.95, 0.5 + 0.5 * math.sin(z * 0.63 + 1.0)))
    return (c.x, c.y, c.z, 0)


def glaze_col(u, v, p):
    k = 0.5 + 0.8 * fractal(p * 0.3 + Vector((9, 2, 0)), 0.7, 2.0, 2)
    c = GL_A.lerp(GL_B, fs.clamp01(k))
    return (c.x, c.y, c.z, smooth(0.6, 1.0, u))


def shroom_rock(b, x, y, height, cap, seed, lean=0.12):
    """Skalny grzyb: cienki trzon, szeroki nawis (cień w południe), na wierzchu stopione szkło ściekające z brzegu."""
    r = random.Random(seed)
    off = Vector((seed * 1.37, seed * 0.61, 0))
    asp = r.uniform(0.72, 0.95)
    m = T((x, y, H(x, y) - 1.2)) @ rot_z(r.uniform(0, math.tau)) @ rot_x(r.uniform(-lean, lean))
    s = cap
    prof = [(s * .62, 0), (s * .46, height * .14), (s * .30, height * .38), (s * .28, height * .56), (s * .46, height * .70),
            (s * .92, height * .78), (s * 1.0, height * .85), (s * .9, height * .93), (s * .5, height * .99), (0, height)]

    def warp(p, grow=0.0):
        a = math.atan2(p.y, p.x)
        q = Vector((math.cos(a) * 1.3, math.sin(a) * 1.3, p.z * 0.16))
        k = 1.0 + 0.30 * fractal(q + off, 0.7, 2.0, 4) + 0.035 * math.sin(p.z * 4.2 + off.x)
        return Vector((p.x * k, p.y * k * asp, p.z + 0.5 * fractal(q * 1.4 - off, 0.6, 2, 2) * (p.z / height)))
    fp.lathe(b, prof, "DRock", m, 56, rock_col, lambda p, u, v: warp(p))
    up = prof[::-1][:5]   # ten sam profil co skała, od czubka pod krawędź nawisu
    drips = [(r.uniform(0, math.tau), r.uniform(.4, 1.0)) for _ in range(11)]

    def edge(a):
        return .62 + .13 * math.sin(a * 3 + seed) + .07 * math.sin(a * 7 + 1.7 * seed) + .06 * math.sin(a * 13)

    def surf(w, a, grow):
        w = min(w, 3.999)
        i = int(w)
        rr, zz = lerp(up[i][0], up[i + 1][0], w - i), lerp(up[i][1], up[i + 1][1], w - i)
        p = warp(Vector((rr * math.cos(a), rr * math.sin(a), zz)))
        side = smooth(1.2, 2.6, w)
        return p + Vector((math.cos(a) * side, math.sin(a) * side * asp, 1 - side)) * grow

    def pos(u, v):
        a = v * math.tau
        end = 2.0 + edge(a) * 1.9
        return surf(u * end, a, .26 * (1 - u ** 9) - .05 * u ** 9)
    b.grid(pos, 18, 112, "Glaze", m, glaze_col)
    for a, L in drips:
        w = 2.0 + edge(a) * 1.7
        q = surf(w, a, .16)
        L *= height * .16
        rad = .13 + .1 * L
        pts = [q - Vector((0, 0, L * t)) for t in (-.35, 0, .25, .5, .68, .8, .9, .97, 1.0)]
        fp.tube(b, [m @ t for t in pts], [rad * t for t in (1.9, 1.3, .7, .45, .62, .85, .85, .55, .05)], "Glaze", 12, glaze_col)


def arch_rock(b, x, y, span, height, rad, yaw, seed):
    off = seed * 2.3
    d = Vector((math.cos(yaw), math.sin(yaw), 0))
    pts, rr = [], []
    for k in range(17):
        a = math.pi * k / 16
        p = Vector((x, y, 0)) + d * (-math.cos(a) * span / 2) + Vector((-d.y, d.x, 0)) * (1.6 * math.sin(a * 2 + off))
        p.z = H(x, y) - 1.5 + (height + 1.5) * math.sin(a) ** 0.75
        pts.append(p)
        rr.append(rad * (1.25 - 0.55 * math.sin(a)) * (1 + 0.18 * math.sin(k * 1.9 + off)))
    fp.tube(b, pts, rr, "DRock", 22, rock_col, wobble=0.35, seed=seed)
    # szklana polewa na grzbiecie łuku z soplami
    side = Vector((-d.y, d.x, 0))

    def pos(u, v):
        f = 3 + u * 10
        i = int(min(f, 15))
        p = pts[i].lerp(pts[i + 1], f - i)
        rk = lerp(rr[i], rr[i + 1], f - i) * 1.1
        a = (v - 0.5) * math.pi * (1.05 + 0.35 * math.sin(u * 23 + off) * abs(v - .5) * 2)
        n = (pts[i + 1] - pts[i]).cross(side).normalized()
        if n.z < 0:
            n = -n
        return p + n * (rk * math.cos(a)) + side * (rk * math.sin(a))
    b.grid(pos, 50, 18, "Glaze", color=lambda u, v, p: glaze_col(abs(v - .5) * 2, v, p))


def rib_rock(b, x, y, height, yaw, seed):
    """Pochylone żebro: wysoki, zakrzywiony ząb skały."""
    z = H(x, y) - 1.5
    d = Vector((math.cos(yaw), math.sin(yaw), 0))
    for k, (o, hh) in enumerate(((0, 1.0), (4.6, 0.72), (-4.0, 0.5))):
        c = Vector((x, y, z)) + Vector((-d.y, d.x, 0)) * o
        L = height * hh
        pts = [c + d * (L * 0.55 * (t / 8) ** 2) + Vector((0, 0, L * math.sin(t / 8 * 1.35))) for t in range(9)]
        fp.tube(b, pts, [L * 0.2 * (1 - t / 8.5) ** 0.7 for t in range(9)], "DRock", 16, rock_col, wobble=0.4, seed=seed + k)
        fp.tube(b, [p + Vector((0, 0, .12)) for p in pts[6:]], [L * 0.2 * (1 - t / 8.5) ** 0.7 + .1 for t in range(6, 9)], "Glaze", 14,
                glaze_col, wobble=0.3, seed=seed + k)


def pebble(b, x, y, s, seed):
    r = random.Random(seed)
    superblob(b, "DRock", T((x, y, H(x, y) + s * .12)) @ rot_z(r.uniform(0, 6.3)), s * r.uniform(.7, 1.2), s * r.uniform(.6, 1), s * .55, 0.85, rock_col,
              8, 12, 0.35, seed)


ROCKS = []   # (x, y, promień) wysp cienia


def clear_of(x, y, pad):
    for c, r in ((PAD, 20), (FULG, 24), (OASIS, 38), (ARENA, 46), (READ, 20), (HERD, 40), (SHADE, 26), (PLANTS, 16)):
        if math.hypot(x - c.x, y - c.y) < r + pad:
            return False
    for c, t in SIGHT:
        a, e = Vector(c[:2]), Vector(t[:2])
        d = e - a
        k = max(0.0, min(1.0, (Vector((x, y)) - a).dot(d) / d.length_squared))
        if (a + d * k - Vector((x, y))).length < 7 + pad * .5:
            return False
    return True


def rocks():
    b = fp.Builder([])
    shroom_rock(b, PAD.x - 14, PAD.y + 8, 10.5, 8.2, 3, 0.05)
    shroom_rock(b, SHADE.x, SHADE.y, 10.0, 6.6, 12, 0.04)
    ROCKS.extend([(PAD.x - 14, PAD.y + 8, 8), (SHADE.x, SHADE.y, 7)])
    for k in range(6):
        a = k / 6 * math.tau + .3
        x, y = ARENA.x + math.cos(a) * 17, ARENA.y + math.sin(a) * 17
        (shroom_rock(b, x, y, 7 + k % 3 * 1.5, 4.4, 40 + k) if k % 2 else rib_rock(b, x, y, 9, a + 2.5, 40 + k))
    b.finish("Rocks0")
    r = random.Random(11)
    tries = 0
    while len(ROCKS) < 36 and tries < 9000:
        tries += 1
        x, y = r.uniform(-186, 186), r.uniform(-186, 186)
        if not clear_of(x, y, 4) or any(math.hypot(x - a, y - c) < 34 for a, c, _ in ROCKS):
            continue
        b = fp.Builder([])
        kind, sd = r.random(), len(ROCKS) * 7 + 5
        if kind < 0.55:
            shroom_rock(b, x, y, r.uniform(9, 15), r.uniform(5.5, 9), sd)
        elif kind < 0.8:
            arch_rock(b, x, y, r.uniform(15, 24), r.uniform(8, 13), r.uniform(1.8, 2.8), r.uniform(0, 3.1), sd)
        else:
            rib_rock(b, x, y, r.uniform(11, 17), r.uniform(0, 6.2), sd)
        b.finish(f"Rock{len(ROCKS)}")
        ROCKS.append((x, y, 7))
    print("shade islands", len(ROCKS))
    b = fp.Builder([])
    for k in range(260):
        if k < 150 and ROCKS:
            c = r.choice(ROCKS)
            a, d = r.uniform(0, 6.3), r.uniform(4, 13)
            x, y = c[0] + math.cos(a) * d, c[1] + math.sin(a) * d
        else:
            x, y = r.uniform(-195, 195), r.uniform(-195, 195)
        if math.hypot(x - PAD.x, y - PAD.y) > 6 and math.hypot(x - READ.x, y - READ.y) > 9:
            pebble(b, x, y, r.uniform(.15, .9) ** 1.3, k)
    b.finish("Pebbles")
    # stoły skalne na horyzoncie
    b = fp.Builder([])
    for k in range(15):
        a = k / 15 * math.tau + r.uniform(-.12, .12)
        d = r.uniform(380, 620)
        R, hh = r.uniform(38, 85), r.uniform(45, 115)
        off = Vector((k * 3.1, k, 0))
        pr = [(R * 1.5, -10), (R * 1.1, hh * .25), (R * .9, hh * .5), (R * .82, hh * .52), (R * .78, hh * .9), (R * .7, hh), (0, hh * 1.02)]

        def deform(p, u, v, off=off):
            an = math.atan2(p.y, p.x)
            q = Vector((math.cos(an) * 1.6, math.sin(an) * 1.6, p.z * .01)) + off
            n = 1 + .55 * fractal(q, .7, 2, 4)
            return Vector((p.x * n, p.y * n, p.z * (1 + .2 * fractal(q * .6, .7, 2, 2))))
        fp.lathe(b, pr, "DRock", T((math.cos(a) * d, math.sin(a) * d, 0)), 60,
                 lambda u, v, p: rock_col(u, v, p * .12), deform)
    b.finish("Mesas")


# ---------------------------------------------------------------- Great Fulgurite

def fulg_col(u, v, p):
    k = fs.clamp01(.5 + .9 * fractal(p * .22, .7, 2, 3))
    c = Vector(sv(206, 224, 190)).lerp(Vector(sv(236, 178, 104)), k)
    crust = smooth(.1, .35, fractal(p * .6 + Vector((4, 4, 1)), .7, 2, 3)) * (1 - smooth(14, 40, p.z))
    c = c.lerp(Vector(sv(190, 132, 96)), crust * .8)
    return (c.x, c.y, c.z, .15 + .85 * smooth(.1, .4, fractal(p * Vector((.5, .5, .12)).x + Vector((1, 7, 3)), .6, 2, 2)))


def bolt(r, p, d, length, rad, depth, out):
    """Gałąź jak zastygły piorun: kanciaste załamania, dzieci przy załamaniach."""
    n = max(4, int(length / 3.2))
    pts, rr = [p.copy()], [rad]
    cur = d.normalized()
    for k in range(n):
        j = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.5, .5))) * (.5 if depth else .34)
        cur = (cur + j + d * .55).normalized()
        pts.append(pts[-1] + cur * (length / n))
        rr.append(rad * (1 - (k + 1) / n) ** .6 + .05)
        if depth < 3 and k > (1 if depth else 2) and r.random() < (.72 if depth else .9):
            a = r.uniform(0, math.tau)
            side = Vector((math.cos(a), math.sin(a), r.uniform(.25, .9)))
            bolt(r, pts[-1], (cur * .5 + side).normalized(), length * (r.uniform(.28, .46) if depth else r.uniform(.3, .5)), rr[-1] * .6, depth + 1, out)
    out.append((pts, rr, depth))


def big_fulgurite():
    r = random.Random(23)
    z = H(FULG.x, FULG.y) - 1
    out, strands = [], []
    bolt(r, Vector((FULG.x, FULG.y, z)), Vector((.06, -.02, 1)), 54, 3.1, 0, out)
    # dwie cieńsze nitki oplatają pień: piorun uderzał wiele razy
    for k in (1, 2):
        main, rads, _ = out[-1]
        pts = [p + Vector((math.cos(t * .9 + k * 3.1), math.sin(t * .9 + k * 3.1), 0)) * (rads[t] * 1.25 + .5) for t, p in enumerate(main[:-3])]
        strands.append((pts, [x * .36 + .12 for x in rads[:-3]], 1))
    out += strands
    b = fp.Builder([])
    for k, (pts, rr, depth) in enumerate(out):
        fp.tube(b, pts, rr, "Fulg", (26, 14, 8, 6)[depth], fulg_col, wobble=(.5, .4, .25, .1)[depth], seed=k)
    # korzenie: szklane odnogi rozlane po piasku
    for k in range(11):
        a = k / 11 * math.tau + r.uniform(-.15, .15)
        L = r.uniform(9, 19)
        pts = []
        for t in range(9):
            d = 3 + L * t / 8
            aa = a + .22 * math.sin(t * 1.3 + k)
            x, y = FULG.x + math.cos(aa) * d, FULG.y + math.sin(aa) * d
            pts.append(Vector((x, y, H(x, y) + 1.9 * (1 - t / 8) ** 2.2 - .1)))
        fp.tube(b, pts, [1.5 * (1 - t / 8.3) + .06 for t in range(9)], "Fulg", 12, fulg_col, wobble=.4, seed=k)
    b.finish("GreatFulgurite")
    # wejście: ciemny, owalny otwór w pniu od południa
    b = fp.Builder([])
    superblob(b, "Bark", T((FULG.x + .2, FULG.y - 3.6, z + 3.0)) @ rot_x(-.06), 1.45, 1.6, 2.4, 1, const((.015, .01, .012)), 12, 20, .15, 2)
    b.finish("Door")
    b = fp.Builder([])
    for k in range(5):
        blob(b, Vector((FULG.x + (-1.1 + .55 * k), FULG.y - 5.35, z + 1.6 + .1 * k)), .07, "Amber", const((1, 1, 1)), 6)
    b.finish("DoorLights")


def small_fulgurite(b, x, y, s, seed):
    r = random.Random(seed)
    out = []
    for _ in range(3):
        bolt(r, Vector((x + r.uniform(-.2, .2) * s, y + r.uniform(-.2, .2) * s, H(x, y) - .1)), Vector((r.uniform(-.5, .5), r.uniform(-.5, .5), 1)),
             2.1 * s, .13 * s, 2, out)
    for k, (pts, rr, d) in enumerate(out):
        fp.tube(b, pts, rr, "Fulg", 8, fulg_col, wobble=.3, seed=k)


# ---------------------------------------------------------------- rośliny

def dewcup(b, x, y, s, seed):
    """Niski kielich z grubych łusek, w środku woda."""
    r = random.Random(seed)
    z = H(x, y)
    for ring, (n, R, hh, op) in enumerate(((7, .62, .5, .9), (6, .46, .62, .5))):
        for k in range(n):
            a = k / n * math.tau + ring * .4 + r.uniform(-.08, .08)
            m = T((x, y, z - .03)) @ rot_z(a)

            def pos(u, v, R=R, hh=hh, op=op):
                w = math.sin(math.pi * min(1, u * .86 + .1)) ** .7 * .3 * s
                return Vector(((R * .35 + R * op * u ** 1.4) * s - .35 * w * (2 * v - 1) ** 2, (2 * v - 1) * w, hh * s * math.sin(u * 1.7)))
            c1, c2 = Vector(sv(52, 112, 112)), Vector(sv(214, 108, 132))
            b.grid(pos, 8, 6, "Leaf", m, lambda u, v, p: (*c1.lerp(c2, u ** 2), smooth(.8, 1, u)))
    fp.lathe(b, [(0, .3 * s), (.33 * s, .3 * s)], "DWater", T((x, y, z)), 18, const((1, 1, 1), 1))


def sunlash(b, x, y, hgt, seed, spot=None):
    """Łodyga z przezroczystą soczewką w obręczy z listew; spot = plamka skupionego światła na ziemi."""
    r = random.Random(seed)
    z = H(x, y)
    pts = [Vector((x + .35 * math.sin(t * .9 + seed) * t / 6, y + .2 * t / 6, z + hgt * t / 6)) for t in range(7)]
    fp.tube(b, pts, [.11 - .008 * t for t in range(7)], "Bark", 10, lambda u, v, p: (*Vector(sv(80, 60, 92)).lerp(Vector(sv(70, 132, 118)), u), 0))
    top = pts[-1]
    m = T(top + Vector((0, 0, .45))) @ rot_z(.5) @ rot_x(.75)
    fp.lathe(b, [(0, .1), (.42, .06), (.6, 0), (.42, -.06), (0, -.1)], "Bead", m, 28, const(tuple(sv(246, 214, 140)), .6))
    for k in range(9):
        a = k / 9 * math.tau
        q = [m @ Vector((math.cos(a + .25 * t) * (.57 + .13 * t), math.sin(a + .25 * t) * (.57 + .13 * t), .04 * t * t)) for t in range(4)]
        fp.tube(b, q, [.075, .06, .035, 0], "Leaf", 7, const(tuple(sv(206, 92, 116)), .5))
    for k in range(6):
        a = k * 2.4 + seed
        m2 = T(pts[0]) @ rot_z(a)
        b.grid(lambda u, v: Vector((.1 + .75 * u, (v - .5) * .24 * math.sin(math.pi * (u * .9 + .08)), .42 * math.sin(u * 2.5))), 7, 3, "Leaf", m2,
               lambda u, v, p: (*Vector(sv(50, 104, 106)).lerp(Vector(sv(132, 92, 150)), u), 0))
    if spot:
        sx, sy = spot
        fp.lathe(b, [(0, .05), (.34, .05)], "SunSpot", T((sx, sy, H(sx, sy))), 18)


def cistern(b, x, y, s, seed):
    """Łańcuch żebrowanych beczek ze świecącymi szwami."""
    r = random.Random(seed)
    z = H(x, y) - .1
    p = Vector((x, y, z))
    ang = r.uniform(0, 6.3)
    n = r.randint(3, 5)
    for k in range(n):
        R = s * (.62 - .09 * k) * r.uniform(.9, 1.1)
        h = R * 1.5
        ribs = r.choice((9, 11, 13))
        m = T(p) @ rot_z(ang) @ rot_y(r.uniform(-.28, .28))

        def deform(q, u, v, ribs=ribs, R=R):
            k2 = 1 + .13 * math.cos(v * math.tau * ribs)
            return Vector((q.x * k2, q.y * k2, q.z))

        def col(u, v, q, ribs=ribs):
            groove = .5 - .5 * math.cos(v * math.tau * ribs)
            c = Vector(sv(70, 138, 124)).lerp(Vector(sv(140, 96, 152)), u)
            c = c * (1 - .45 * groove)
            return (c.x, c.y, c.z, smooth(.9, 1, groove))
        fp.lathe(b, [(R * .45, 0), (R * .9, h * .22), (R, h * .5), (R * .85, h * .8), (R * .4, h * .98), (0, h)], "Skin", m, ribs * 8, col, deform)
        for q in range(5):
            a = q / 5 * math.tau
            fp.tube(b, [m @ Vector((0, 0, h * .97)), m @ Vector((math.cos(a) * R * .3, math.sin(a) * R * .3, h * 1.16))], [.05 * s, .01], "Leaf", 5,
                    const(tuple(sv(240, 150, 120)), 1))
        p = m @ Vector((R * .35 * r.choice((-1, 1)), 0, h * .9))


def stonepetal(b, x, y, s, seed):
    z = H(x, y)
    a = seed * 1.7
    for side in (-1, 1):
        m = T((x, y, z)) @ rot_z(a) @ T((side * .17 * s, 0, .08 * s)) @ rot_y(side * .22)
        superblob(b, "DRock", m, .2 * s, .27 * s, .22 * s, .8, lambda u, v, p: rock_col(u, v, p * 2), 10, 14, .12, seed)
    superblob(b, "Leaf", T((x, y, z + .13 * s)) @ rot_z(a), .035 * s, .2 * s, .1 * s, 1, const(tuple(sv(110, 230, 190)), 1), 6, 10)


def tuft(b, x, y, s, seed, n=12):
    r = random.Random(seed)
    z = H(x, y)
    for k in range(n):
        a = r.uniform(0, 6.3)
        L = s * r.uniform(.5, 1)
        d = Vector((math.cos(a), math.sin(a), 0))
        bend = r.uniform(.2, .6)
        p = Vector((x, y, z)) + d * r.uniform(0, .12) * s
        pts = [p, p + d * L * .25 * bend + Vector((0, 0, L * .55)), p + d * L * .9 * bend + Vector((0, 0, L * .9))]
        c = Vector(sv(186, 140, 110)).lerp(Vector(sv(96, 150, 132)), r.random())
        fp.tube(b, pts, [.022 * s + .006, .016 * s + .004, 0], "Leaf", 4, lambda u, v, q, c=c: (c.x, c.y, c.z, smooth(.8, 1, u)), cap_end=False)


def broad(b, x, y, s, seed):
    """Niska roślina oazy: szerokie, prążkowane wstęgi zwinięte na końcu."""
    r = random.Random(seed)
    z = H(x, y)
    c1, c2 = r.choice(((sv(38, 108, 100), sv(96, 190, 150)), (sv(92, 58, 130), sv(222, 110, 160)), (sv(30, 84, 110), sv(90, 200, 190))))
    c1, c2 = Vector(c1), Vector(c2)
    for k in range(9):
        m = T((x, y, z - .05)) @ rot_z(k * 2.4 + r.uniform(-.2, .2))
        L, W, up = s * r.uniform(.7, 1.1), s * .2, r.uniform(.8, 1.5)

        def pos(u, v, L=L, W=W, up=up):
            t = u * 2.3
            w = W * math.sin(math.pi * min(1, u * .82 + .1)) ** .8
            return Vector((L * (.1 + .62 * u + .1 * math.sin(t * 1.6)), (v - .5) * 2 * w, L * up * .62 * math.sin(t * .95) + .05 * L * abs(v - .5)))
        b.grid(pos, 12, 6, "Leaf", m, lambda u, v, p: (*c1.lerp(c2, u * .7 + .3 * abs(v - .5) * 2), smooth(.06, .0, abs(v - .5)) * .5 + smooth(.93, 1, u)))


def veilpalm(b, x, y, hgt, yaw, seed):
    """Wygięty pień i kilka wielkich, prześwitujących żagli."""
    r = random.Random(seed)
    z = H(x, y) - .3
    d = Vector((math.cos(yaw), math.sin(yaw), 0))
    pts = [Vector((x, y, z)) + d * (hgt * .36 * math.sin(t / 10 * 1.7) ** 2) + Vector((0, 0, hgt * t / 10)) for t in range(11)]

    def bark(u, v, p):
        k = .5 + .5 * math.sin(u * 90)
        c = Vector(sv(94, 62, 92)).lerp(Vector(sv(196, 132, 124)), k * .7)
        return (c.x, c.y, c.z, 0)
    fp.tube(b, pts, [.5 * (1 - t / 14) * (1.5 if t == 0 else 1) for t in range(11)], "Bark", 14, bark, wobble=.12, seed=seed)
    top = pts[-1]
    n = 4
    for k in range(n):
        m = T(top) @ rot_z(k / n * math.tau + seed)
        L, W = hgt * r.uniform(.62, .78), hgt * r.uniform(.3, .36)
        rise = r.uniform(.5, .68)

        def mid(u, L=L, rise=rise):
            return Vector((L * u * (1 - .12 * u), 0, L * (rise * math.sin(u * 2.5) - .22 * u * u)))

        def pos(u, v, W=W):
            w = W * math.sin(math.pi * min(1, u * .88 + .07)) ** .62
            s = 2 * v - 1
            p = mid(u)
            scallop = 1 - .12 * abs(math.sin(u * 15)) * abs(s) ** 3
            return Vector((p.x, s * w * scallop, p.z - .3 * w * s * s + .04 * L * math.sin(u * 15) * abs(s)))
        c1, c2 = Vector(sv(228, 104, 138)), Vector(sv(250, 188, 150))

        def col(u, v, p):
            s = abs(2 * v - 1)
            vein = max(smooth(.93, 1, abs(math.cos(u * 15))), smooth(.05, 0, s))
            c = c1.lerp(c2, s) * (1 - .35 * vein)
            return (c.x, c.y, c.z, .35 + .65 * vein)
        b.grid(pos, 30, 14, "Veil", m, col)
        fp.tube(b, [m @ (mid(t / 8) - Vector((0, 0, .05))) for t in range(9)], [.1 * (1 - t / 9) + .015 for t in range(9)], "Bark", 7, bark)
        for q in range(3):
            c = m @ (mid(1.0) + Vector((0, (q - 1) * .12, 0)))
            e = c - Vector((0, 0, .5 + .35 * q))
            fp.tube(b, [c, e], [.012, .01], "Bark", 4, bark)
            blob(b, e, .055, "Amber", const((1, 1, 1)), 6)


def nomad(b, x, y, face, seed, s=1.0):
    """Dust Nomad: tylko wstępna sylwetka. Wysoka postać w warstwach tkaniny, pod kapturem trzy światła."""
    z = H(x, y)
    m = T((x, y, z)) @ rot_z(math.atan2(face.y, face.x))
    pal = [(sv(178, 84, 70), sv(232, 164, 106)), (sv(58, 92, 112), sv(150, 190, 180)), (sv(116, 70, 120), sv(222, 142, 150))][seed % 3]
    c1, c2 = Vector(pal[0]), Vector(pal[1])
    for k, (h0, h1, r0, r1) in enumerate(((0, 1.5, .52, .3), (.7, 1.95, .5, .2), (1.3, 2.25, .42, .12))):
        def deform(p, u, v, k=k):
            a = v * math.tau
            f = 1 + .13 * math.sin(a * 7 + k * 2 + seed) * (1 - u)
            return Vector((p.x * f * .85, p.y * f, p.z + .07 * math.sin(a * 3 + k) * (1 - u)))
        fp.lathe(b, [(r0 * s, h0 * s), (lerp(r0, r1, .4) * s, lerp(h0, h1, .45) * s), (r1 * s, h1 * s)], "Cloth", m, 40,
                 lambda u, v, p, k=k: (*(c1.lerp(c2, .5 + .5 * math.sin(u * 14 + k)) * (.75 + .12 * k)), 0), deform)
    superblob(b, "Cloth", m @ T((.04, 0, 2.3 * s)), .27 * s, .24 * s, .33 * s, .9, lambda u, v, p: (*c1, 0), 10, 16, .1, seed)
    superblob(b, "Cloth", m @ T((.17, 0, 2.28 * s)), .17 * s, .16 * s, .21 * s, 1, const((.01, .01, .015)), 8, 12)
    for k, (dy, dz) in enumerate(((-.08, 2.3), (.08, 2.3), (0, 2.4))):
        blob(b, m @ Vector((.335, dy * s, dz * s)), .026, "Amber", const((1, 1, 1)), 6)


def oasis():
    b = fp.Builder([])
    z = H(OASIS.x + 13.6, OASIS.y) - .0
    wz = -1.75
    R = 15.5
    b.grid(lambda u, v: Vector((OASIS.x + u * (R + 2) * math.cos(v * math.tau), OASIS.y + u * (R + 2) * math.sin(v * math.tau), wz)), 10, 60, "DWater", color=const((1, 1, 1), 1))
    o = b.finish("Pond")
    b = fp.Builder([])
    spots = [(17.5, 2.1, 9.5, 3.3), (18.5, 2.75, 12, 4.2), (17.5, 2.95, 10, -.3), (19.5, 1.25, 11, 4.1), (18, .55, 8.5, 2.5), (20, 4.3, 7.5, 1.0), (22, -.15, 10, 2.8)]
    for k, (d, a, h, yaw) in enumerate(spots):
        veilpalm(b, OASIS.x + math.cos(a) * d, OASIS.y + math.sin(a) * d, h, yaw, k + 2)
    b.finish("Veilpalms")
    r = random.Random(5)
    b = fp.Builder([])
    cam = Vector(GEOM["oasis"]["cam"][:2])
    n = 0
    while n < 190:
        a, d = r.uniform(0, 6.3), r.uniform(14.5, 29)
        p = OASIS + Vector((math.cos(a), math.sin(a))) * d
        n += 1
        if (p - cam).length < 5 or fs.seg_dist2(p, cam, OASIS) < (4.2 if d > 17 else 2.2):
            continue
        if math.hypot(p.x - CAMP.x, p.y - CAMP.y) < 4.5:
            continue
        k = r.random()
        if k < .5:
            broad(b, p.x, p.y, r.uniform(.6, 1.5), n)
        elif k < .86:
            tuft(b, p.x, p.y, r.uniform(.7, 1.5), n)
        else:
            cistern(b, p.x, p.y, r.uniform(.6, 1.1), n)
    b.finish("OasisPlants")
    # obóz nomadów: daszek z tkaniny, dywan, dzbany, troje nomadów
    b = fp.Builder([])
    cx, cy = CAMP
    cz = H(cx, cy)
    poles = [Vector((cx + dx, cy + dy, 0)) for dx, dy in ((-2.6, -1.6), (2.6, -1.8), (2.8, 2.0), (-2.4, 2.1))]
    hs = (2.6, 3.3, 2.7, 3.5)
    for p, hh in zip(poles, hs):
        p.z = H(p.x, p.y)
        fp.tube(b, [p, p + Vector((0, 0, hh + .3))], [.06, .04], "Bark", 7, const(tuple(sv(92, 64, 70))))
    tops = [p + Vector((0, 0, hh)) for p, hh in zip(poles, hs)]

    def cloth(u, v):
        p = tops[0].lerp(tops[1], u).lerp(tops[3].lerp(tops[2], u), v)
        p.z -= .75 * math.sin(math.pi * u) * math.sin(math.pi * v) + .06 * math.sin(u * 20)
        return p
    b.grid(cloth, 20, 20, "Cloth", color=lambda u, v, p: (*(Vector(sv(196, 84, 78)) if int(u * 9.99) % 3 else Vector(sv(240, 190, 120))), 0))
    b.grid(lambda u, v: Vector((cx - 2 + 4 * u, cy - 1.4 + 2.8 * v, H(cx - 2 + 4 * u, cy - 1.4 + 2.8 * v) + .05)), 14, 14, "Cloth",
           color=lambda u, v, p: (*(Vector(sv(70, 110, 124)) if (int(u * 11.9) + int(v * 7.9)) % 2 else Vector(sv(214, 132, 104))), 0))
    for k in range(5):
        q = Vector((cx - 1.6 + k * .55, cy + 1.2 - .2 * (k % 2), cz + .05))
        s = .5 + .12 * (k % 3)
        fp.lathe(b, [(.16 * s, 0), (.36 * s, .25 * s), (.3 * s, .6 * s), (.12 * s, .75 * s), (.17 * s, .9 * s)], "Glaze", T(q), 16, glaze_col)
    to = (OASIS - CAMP).normalized()
    nomad(b, cx - 1.1, cy - .6, to, 0, 1.0)
    nomad(b, cx + 1.2, cy - 1.1, Vector((-.6, -1)), 1, 1.08)
    nomad(b, cx + 3.6, cy - 3.2, to, 2, .96)
    b.finish("Camp")
    # coś w wodzie: sześć oczu (mini-boss dostanie własny szkic)
    b = fp.Builder([])
    for k in range(6):
        a = k / 6 * math.tau
        blob(b, Vector((OASIS.x + 4 + math.cos(a) * .8, OASIS.y + 4 + math.sin(a) * .5, wz + .22)), .13, "Amber", const((1, 1, 1)), 8)
    superblob(b, "Skin", T((OASIS.x + 4, OASIS.y + 4, wz - .12)), 1.5, 1.2, .35, 1, const(tuple(sv(60, 62, 92))), 10, 20, .2, 3)
    b.finish("Eyes")


# ---------------------------------------------------------------- Shadeback (wstępna bryła)

def shadeback(b, x, y, yaw, s, phase):
    """Trzy wysokie nogi i szeroka, miękka kopuła, która niesie cień."""
    z = H(x, y)
    hh = 6.6 * s
    R = 4.3 * s
    m = T((x, y, z)) @ rot_z(yaw)
    off = Vector((phase * 3, 1, 2))

    def rim(v):
        a = v * math.tau
        return 1 + .07 * math.sin(a * 3 + phase) + .035 * math.sin(a * 11)

    def top(u, v):
        a = v * math.tau
        r = R * u * lerp(1, rim(v), u)
        return Vector((r * math.cos(a), r * math.sin(a), hh + 1.55 * s * (1 - u ** 2.2) - .35 * s * u ** 6 + .14 * s * math.sin(a * 11) * u ** 4
                       + .22 * s * fractal(Vector((r * math.cos(a), r * math.sin(a), 0)) * .5 + off, .6, 2, 3)))

    def bottom(u, v):
        a = v * math.tau
        r = R * u * lerp(1, rim(v), u)
        return Vector((r * math.cos(a), r * math.sin(a), hh - .75 * s * (1 - u ** 1.5) - .35 * s * u ** 6 + .14 * s * math.sin(a * 11) * u ** 4 - .02
                       + .1 * s * abs(math.sin(a * 22)) * (u * (1 - u)) * 2))
    c1, c2, c3 = Vector(sv(64, 96, 118)), Vector(sv(196, 128, 128)), Vector(sv(238, 190, 150))

    def tcol(u, v, p):
        n = fractal(p * .8 + off, .7, 2, 3)
        ring = .5 + .5 * math.sin(u * 16 + n * 2.5)
        c = c1.lerp(c2, fs.clamp01(u * .8 + .25 * n + .18 * ring))
        spot = smooth(.28, .4, fractal(p * 1.7 - off, .6, 2, 2))
        c = c.lerp(c3, spot * .7)
        return (c.x, c.y, c.z, smooth(.97, 1, u) * .6)
    b.grid(top, 22, 88, "Skin", m, tcol)
    b.grid(bottom, 14, 88, "Skin", m, lambda u, v, p: (*(c1 * (.55 + .35 * abs(math.sin(v * math.tau * 22)))), smooth(.93, 1, abs(math.sin(v * math.tau * 11))) * .8), flip=True)
    # frędzle na brzegu
    r = random.Random(int(phase * 10))
    for k in range(34):
        v = k / 34
        p = m @ bottom(1, v)
        L = s * r.uniform(.4, 1.3)
        sw = Vector((WIND.x, WIND.y, 0)) * .25 * L
        fp.tube(b, [p, p + sw * .4 - Vector((0, 0, L * .6)), p + sw - Vector((0, 0, L))], [.035 * s, .022 * s, .01], "Skin", 5, const(tuple(c2), 0))
        blob(b, p + sw - Vector((0, 0, L)), .045 * s, "Teal", const((1, 1, 1)), 6)
    # ciało pod kopułą: worek z trzema oczami na spodzie brzegu z przodu
    superblob(b, "Skin", m @ T((0, 0, hh - .9 * s)), 1.15 * s, 1.0 * s, .85 * s, .9, lambda u, v, p: (*(c1.lerp(c2, .4 * u)), 0), 14, 24, .2, phase)
    for k in range(3):
        a = (k - 1) * .34
        blob(b, m @ Vector((1.12 * s * math.cos(a), 1.12 * s * math.sin(a), hh - .95 * s)), .11 * s, "Amber", const((1, 1, 1)), 8)
    # nogi: trzy, z kolanem wyżej niż środek, miękka szeroka stopa
    for k in range(3):
        a = k / 3 * math.tau + .5
        step = .9 * math.sin(phase + k * 2.1) * s
        d = Vector((math.cos(a), math.sin(a), 0))
        hip = Vector((0, 0, hh - .9 * s)) + d * .8 * s
        knee = Vector((0, 0, hh * .56)) + d * 2.0 * s + Vector((step * .6, 0, 0))
        foot = d * 1.75 * s + Vector((step, 0, 0))
        w = m @ foot
        foot = m.inverted() @ Vector((w.x, w.y, H(w.x, w.y) + .06))
        pts = [hip, hip.lerp(knee, .5) + Vector((0, 0, .25 * s)), knee, knee.lerp(foot, .35), knee.lerp(foot, .75), foot]
        fp.tube(b, [m @ p for p in pts], [.42 * s, .33 * s, .36 * s, .22 * s, .19 * s, .26 * s], "Skin", 14,
                lambda u, v, p: (*(c1.lerp(c2, .5 + .5 * math.sin(u * 40)) * .9), 0), wobble=.15, seed=k)
        for q in range(4):
            aa = q / 4 * math.tau + .3
            e = m @ (foot + Vector((math.cos(aa), math.sin(aa), 0)) * .6 * s)
            e.z = H(e.x, e.y) + .05
            fp.tube(b, [m @ foot + Vector((0, 0, .1)), (m @ foot).lerp(e, .6) + Vector((0, 0, .14)), e], [.2 * s, .15 * s, .04 * s], "Skin", 8, const(tuple(c1 * .8)))


HERD_POS = [(HERD.x, HERD.y, 1.0), (HERD.x + 13.5, HERD.y + 15, .88), (HERD.x - 15, HERD.y + 24, 1.08)]


def herd():
    for k, (x, y, s) in enumerate(HERD_POS):
        b = fp.Builder([])
        shadeback(b, x, y, 2.0 + .1 * k, s, 1.1 + k * 1.9)
        b.finish(f"Shadeback{k}")


# ---------------------------------------------------------------- rozsiew, lądowisko

def scatter():
    r = random.Random(31)
    b = fp.Builder([])
    P = PLANTS
    dewcup(b, P.x - 3.2, P.y + .6, 1.25, 1)
    sunlash(b, P.x - 1.2, P.y + 2.2, 1.9, 2, (P.x + .1, P.y - .5))
    cistern(b, P.x + 1.6, P.y + 2.0, 1.1, 3)
    stonepetal(b, P.x - .9, P.y - .6, 1.3, 4)
    stonepetal(b, P.x - 1.6, P.y - .9, .9, 5)
    small_fulgurite(b, P.x + 3.9, P.y + .9, .95, 6)
    for k in range(16):
        x, y = P.x + r.uniform(.6, 3.4), P.y + r.uniform(-1.3, -.2)
        rad = r.uniform(.05, .12)
        blob(b, Vector((x, y, H(x, y) + rad)), rad, "Bead", const(tuple(Vector(sv(120, 210, 180)).lerp(Vector(sv(250, 180, 90)), r.random())), 1), 12)
    for k in range(10):
        a = r.uniform(0, 6.3)
        d = r.uniform(4.5, 8)
        tuft(b, P.x + math.cos(a) * d, P.y + abs(math.sin(a)) * d, r.uniform(.4, .8), k)
    b.finish("PlantRow")
    b = fp.Builder([])
    n = 0
    for k in range(1500):
        if n > (330 if not FAST else 220):
            break
        if r.random() < .5:
            c = r.choice(ROCKS)
            a, d = r.uniform(0, 6.3), r.uniform(3, 14)
            x, y = c[0] + math.cos(a) * d, c[1] + math.sin(a) * d
        elif r.random() < .5:
            c = r.choice([Vector(GEOM[g]["cam"][:2]) for g in ("landing", "reading", "herd", "shade", "fulgurite")])
            x, y = c.x + r.uniform(-34, 34), c.y + r.uniform(0, 48)
        else:
            x, y = r.uniform(-190, 190), r.uniform(-190, 190)
        p = Vector((x, y))
        if (p - PAD).length < 7 or (p - READ).length < 10 or (p - OASIS).length < 30 or (p - PLANTS).length < 8 or (p - SHADE - Vector((0, -7))).length < 8:
            continue
        if any((p - Vector(g["cam"][:2])).length < 4.5 or ("player" in g and (p - g["player"]).length < 2.2) for g in GEOM.values()):
            continue
        g = fields(np.array([x]), np.array([y]))[1][0]
        n += 1
        q = r.random()
        if g > .3:
            small_fulgurite(b, x, y, r.uniform(.5, 1.5), k)
        elif q < .5:
            tuft(b, x, y, r.uniform(.4, 1.0), k, 8)
        elif q < .72:
            cistern(b, x, y, r.uniform(.5, 1.3), k)
        elif q < .82:
            sunlash(b, x, y, r.uniform(1.3, 2.3), k)
        elif q < .93:
            small_fulgurite(b, x, y, r.uniform(.5, 1.3), k)
        else:
            stonepetal(b, x, y, 1.1, k)
    b.finish("Scatter")


def landing_pad():
    b = fp.Builder([])
    z = H(PAD.x, PAD.y)
    fp.lathe(b, [(0, 0), (4.6, 0), (4.6, .25), (4.2, .35), (0, .35)], "DPad", T((PAD.x, PAD.y, z - .1)), 40, const((1, 1, 1)))
    for k in range(12):
        a = k / 12 * math.tau
        blob(b, Vector((PAD.x + math.cos(a) * 4.35, PAD.y + math.sin(a) * 4.35, z + .27)), .09, "DPadLight", const((1, 1, 1)), 6)
    b.finish("DPad")


# ---------------------------------------------------------------- kadry

CAMP = OASIS + Vector((-12.5, -11.5))
GEOM = {
    "landing": dict(cam=(1.5, -149.5, 3.6), target=(9, -100, 9.5), player=Vector((2.3, -142.2)), face=Vector((.15, 1)), lens=24, dz=.25),
    "reading": dict(cam=(READ.x + .6, READ.y - 11.5, 7.6), target=(READ.x - .1, READ.y + 3.2, 1.6), player=Vector((READ.x - .6, READ.y - 1.2)), face=Vector((.1, 1)), lens=24),
    "shade": dict(cam=(SHADE.x + 3, SHADE.y - 30, 8.5), target=(SHADE.x, SHADE.y - 2, 4.6), player=Vector((SHADE.x - 1.5, SHADE.y - 5.2)), face=Vector((.2, 1)), lens=34),
    "fulgurite": dict(cam=(FULG.x + 6, FULG.y - 62, 8.0), target=(FULG.x - 1, FULG.y, 22), player=Vector((FULG.x + 4.2, FULG.y - 49)), face=Vector((-.1, 1)), lens=17),
    "oasis": dict(cam=(OASIS.x + 10, OASIS.y - 28, 6.2), target=(OASIS.x - 3.5, OASIS.y + 3, 1.4), player=Vector((OASIS.x + 5.4, OASIS.y - 18.8)), face=Vector((-.3, 1)), lens=23),
    "herd": dict(cam=(HERD.x + 5.5, HERD.y - 18, 3.4), target=(HERD.x + .6, HERD.y + 4, 4.0), player=Vector((HERD.x + .6, HERD.y - 2.4)), face=Vector((-.4, 1)), lens=23),
    "plants": dict(cam=(PLANTS.x + .5, PLANTS.y - 7.6, 3.6), target=(PLANTS.x + .6, PLANTS.y + 1.2, 2.2), player=Vector((PLANTS.x + 5.6, PLANTS.y + 1.6)), face=Vector((-.7, -.8)), lens=26),
}
SIGHT = [(g["cam"], g["target"]) for g in GEOM.values()]


def sun_vec(hour):
    """Ten sam wzór co DayNight._light_dir; wynik w osiach Blendera (Y = -Z gry)."""
    arc = min(max((hour / 24 - .22) / .56, 0), 1)
    el = math.sin(arc * math.pi) * math.radians(62) + math.radians(6)
    az = lerp(math.radians(100), math.radians(-100), arc)
    return Vector((math.sin(az) * math.cos(el), math.cos(az) * math.cos(el), math.sin(el))), el


def mixc(a, b, t):
    return tuple(lerp(x, y, t) for x, y in zip(a, b))


def set_time(hour, env, helmet):
    bg, sun, so = env
    night = hour >= 21 or hour < 5
    for sock, day, nite in fs.GLOW:
        sock.default_value = nite if night else day
    vol = fs.HAZE_VOL
    if night:
        hz, zn, strength = (.075, .05, .12), (.010, .016, .055), 1.0
        d = Vector((.35, .8, .5)).normalized()
        sun.energy, sun.color = .7, (.6, .7, 1.0)
        vol.inputs["Color"].default_value = (.5, .42, .6, 1)
        vol.inputs["Density"].default_value = .0004
    else:
        d, el = sun_vec(hour)
        low = 1 - smooth(math.radians(10), math.radians(42), el)
        hz = mixc((.80, .84, .68), (1.0, .50, .30), low)
        zn = mixc((.004, .27, .47), (.08, .17, .40), low)
        strength = lerp(.72, .6, low)
        sun.energy, sun.color = lerp(5.4, 4.4, low), mixc((1, .93, .8), (1, .55, .3), low)
        vol.inputs["Color"].default_value = (*mixc((.9, .95, .85), (1, .66, .5), low), 1)
        vol.inputs["Density"].default_value = .0004
    skym = fs.SKY["mix"]
    sk(skym, "A").default_value = (*hz, 1)
    sk(skym, "B").default_value = (*zn, 1)
    bg.inputs["Strength"].default_value = strength
    fs.SKY["stars"].default_value = 5.0 if night else 0.0
    fs.SKY["aurora"].default_value = 0.0
    so.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    vol.inputs["Anisotropy"].default_value = .3
    helmet.data.energy = 30.0 if night else 0.0


def add_farmer():
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(fs.ROOT, "art", "models", "chars", "farmer", "farmer_b.glb"))
    new = [o for o in bpy.data.objects if o not in before]
    rig = fs.link(bpy.data.objects.new("FarmerRig", None))
    for o in new:
        if o.parent is None:
            o.parent = rig
        if o.type == "ARMATURE":
            for name, ang in (("LeftUpperArm", 72), ("RightUpperArm", 72), ("LeftLowerArm", 12), ("RightLowerArm", 12),
                              ("LeftUpperLeg", 14), ("RightUpperLeg", -10), ("RightLowerLeg", 18)):
                pb = o.pose.bones.get(name)
                if pb:
                    pb.rotation_mode = "XYZ"
                    pb.rotation_euler = (math.radians(ang), 0, 0)
    return rig


def put(farmer, helmet, cam, v):
    p = v["player"]
    z = H(p.x, p.y) + v.get("dz", 0)
    farmer.location = (p.x, p.y, z)
    farmer.rotation_euler = (0, 0, math.atan2(v["face"].y, v["face"].x) + math.pi / 2)
    helmet.location = (p.x, p.y - .9, z + 2.3)
    c = Vector(v["cam"])
    ground = H(c.x, c.y)
    c.z = max(c.z, ground + 1.6)
    cam.location = c
    cam.data.lens = v["lens"]
    cam.rotation_euler = (Vector(v["target"]) - c).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam


def ff(*args):
    subprocess.run([shutil.which("ffmpeg"), "-y", "-loglevel", "error", *args], check=True)


def frames(env, helmet, cam, farmer, view, hours, w, h, samples, tag):
    d = os.path.join(OUT, "_" + tag)
    os.makedirs(d, exist_ok=True)
    put(farmer, helmet, cam, GEOM[view])
    old = scene.render.resolution_x, scene.render.resolution_y, scene.eevee.taa_render_samples
    scene.render.resolution_x, scene.render.resolution_y, scene.eevee.taa_render_samples = w, h, samples
    for i, hr in enumerate(hours):
        set_time(hr, env, helmet)
        scene.render.filepath = os.path.join(d, f"f{i:03d}.png")
        bpy.ops.render.render(write_still=True)
    scene.render.resolution_x, scene.render.resolution_y, scene.eevee.taa_render_samples = old
    return d


def main():
    materials()
    terrain()
    rocks()
    big_fulgurite()
    oasis()
    herd()
    scatter()
    landing_pad()
    haze = fs.box_obj("Haze", (0, 0, 60), (1900, 1900, 150), 0, fs.M_HAZE)
    env = fs.world_and_sun()
    env[1].angle = math.radians(.7)
    fs.setup_render()
    scene.eevee.volumetric_end = 900
    scene.view_settings.look = "AgX - High Contrast" if "AgX - High Contrast" in [
        i.identifier for i in scene.view_settings.bl_rna.properties["look"].enum_items] else scene.view_settings.look
    farmer = add_farmer()
    hl = bpy.data.lights.new("HelmetLamp", "POINT")
    hl.color = (1, .92, .75)
    helmet = fs.link(bpy.data.objects.new("HelmetLamp", hl))
    cam = fs.link(bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")))
    cam.data.clip_end = 2500
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(fs.ROOT, "art", "source", "glass_desert.blend"))

    def shot(view, hour, name):
        put(farmer, helmet, cam, GEOM[view])
        set_time(hour, env, helmet)
        fs.render(name)
    if "landing" in VIEWS:
        shot("landing", 8.0, "desert_1_landing_morning.png")
    if "reading" in VIEWS:
        shot("reading", 10.8, "desert_2_reading.png")
    if "shade" in VIEWS:
        d = frames(env, helmet, cam, farmer, "shade", (8.0, 12.0, 17.3), 800, 900, 16 if FAST else 64, "shade")
        ff("-i", d + "/f000.png", "-i", d + "/f001.png", "-i", d + "/f002.png", "-filter_complex",
           "[0]pad=iw+10:ih:0:0:white[a];[1]pad=iw+10:ih:0:0:white[b];[a][b][2]hstack=3", os.path.join(OUT, "desert_3_shade_8_12_17.png"))
        shutil.rmtree(d, ignore_errors=True)
    if "fulgurite" in VIEWS:
        shot("fulgurite", 9.5, "desert_4_great_fulgurite.png")
    if "oasis" in VIEWS:
        shot("oasis", 10.0, "desert_5_oasis.png")
    if "herd" in VIEWS:
        shot("herd", 12.0, "desert_6_shadebacks_noon.png")
    if "plants" in VIEWS:
        shot("plants", 9.0, "desert_7_plants.png")
    if "night" in VIEWS:
        shot("landing", 22.0, "desert_8_night.png")
    if "map" in VIEWS:
        mesas = bpy.data.objects["Mesas"]
        haze.hide_render = mesas.hide_render = True
        put(farmer, helmet, cam, GEOM["landing"])
        cam.location = (0, -330, 330)
        cam.data.lens = 30
        cam.rotation_euler = (Vector((0, -12, 0)) - Vector(cam.location)).to_track_quat("-Z", "Y").to_euler()
        set_time(8.5, env, helmet)
        fs.render("desert_9_map.png")
        haze.hide_render = mesas.hide_render = False
    if "sweep" in VIEWS:
        n = 12 if FAST else 40
        d = frames(env, helmet, cam, farmer, "shade", [6.2 + 11.9 * i / (n - 1) for i in range(n)], 720, 405, 16 if FAST else 24, "sweep")
        ff("-framerate", "10", "-i", d + "/f%03d.png", "-vf", "split[a][b];[a]palettegen[p];[b][p]paletteuse", os.path.join(OUT, "desert_10_shadows.gif"))
        shutil.rmtree(d, ignore_errors=True)


if __name__ == "__main__":
    main()
