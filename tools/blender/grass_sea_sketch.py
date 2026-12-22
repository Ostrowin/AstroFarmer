"""Szkic Morza Nucącej Trawy (etap 1 „Pieśń Traw”): bryły i rendery nastroju do akceptacji (to nie są modele do gry).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/grass_sea_sketch.py -- [widoki...]

Widoki: pad, inside, reading, calm, hum, spires, mesa, night, overview, wave (bez argumentów wszystkie).
Env SKETCH_FAST=1 = mały podgląd. Wynik: art/source/sketches/grass_*.png i grass_9_wave.gif.
Plan: docs/Morze_Nucacej_Trawy_plan.md.

Trawa to prawdziwe źdźbła liczone w numpy osobno dla każdej kamery: blisko gęste i wąskie, dalej rzadsze i szersze,
w oddali sama „skorupa” na wysokości czubków. Tak samo ma działać w grze. Kładzie ją wspólna mapa (ścieżki, bruzdy,
droga Mesy, poryw), więc ten sam wzór pokazuje zasady etapu.
"""
import bpy, math, os, shutil, subprocess, sys
import numpy as np
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "art", "source", "sketches")
FAST = os.environ.get("SKETCH_FAST") == "1"
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ALL = ["pad", "inside", "reading", "calm", "hum", "spires", "mesa", "night", "overview", "wave"]
VIEWS = [a for a in ARGV if a in ALL] or ALL
TAU = math.tau

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# --- układ mapy (m; x na wschód, y na północ) --------------------------------------
HALF = 200.0
PAD = (0.0, -140.0)
WIND = np.array([0.94, 0.34])
TALL = 2.4
SPIRES = [(-92, 18, 45, 7.5), (-66, 38, 33, 6.0), (-112, 46, 27, 5.5), (-78, -8, 22, 5.0), (-122, 8, 36, 6.2),
          (-100, 74, 20, 4.6)]
MESA = (70.0, -18.0)
MESA_YAW = math.radians(160)
ARENA = (55.0, 135.0, 32.0)
ARENA_ROCKS = [(39, 125), (68, 121), (44, 150), (74, 146)]
HERDS = [(22, -62, 0.5), (-35, 120, 2.6), (140, 70, 4.0)]
MEADOWS = [(0, -140, 24), (-30, -85, 17), (95, -110, 22), (-150, -60, 24), (10, 45, 20), (150, 20, 18), (-30, 165, 20),
           (-150, 130, 26)]
STREAMS = [[(-200, -100), (-140, -95), (-90, -60), (-45, -45), (0, -20), (20, 20), (10, 70), (-15, 130), (-10, 200)],
           [(200, -70), (150, -60), (120, -20), (125, 30), (105, 80), (110, 140), (130, 200)]]
MESA_ROAD = [(200, -66), (160, -52), (120, -36), (70, -18)]
# kadr czytania trawy / porywu
RC = np.array([-18.0, -100.0])


# --- liczby ------------------------------------------------------------------------
def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def hsh(ix, iy, seed=0):
    n = np.sin(ix * 127.1 + iy * 311.7 + seed * 74.7) * 43758.5453
    return n - np.floor(n)


def noise(x, y, seed=0):
    x, y = np.asarray(x, float), np.asarray(y, float)
    ix, iy = np.floor(x), np.floor(y)
    fx, fy = x - ix, y - iy
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a = hsh(ix, iy, seed) * (1 - fx) + hsh(ix + 1, iy, seed) * fx
    b = hsh(ix, iy + 1, seed) * (1 - fx) + hsh(ix + 1, iy + 1, seed) * fx
    return a * (1 - fy) + b * fy


def fbm(x, y, seed=0, o=3):
    v, amp, tot = 0.0, 1.0, 0.0
    for i in range(o):
        v = v + amp * noise(x * 2 ** i, y * 2 ** i, seed + i)
        tot += amp
        amp *= 0.5
    return v / tot


def line_dist(x, y, pts):
    """(odległość, kierunek odcinka) do łamanej."""
    best = np.full(np.shape(x), 1e9)
    dx_, dy_ = np.zeros(np.shape(x)), np.zeros(np.shape(x))
    for (ax, ay), (bx, by) in zip(pts[:-1], pts[1:]):
        dx, dy = bx - ax, by - ay
        L = math.hypot(dx, dy)
        t = np.clip(((x - ax) * dx + (y - ay) * dy) / (L * L), 0, 1)
        d = np.hypot(x - ax - dx * t, y - ay - dy * t)
        m = d < best
        best = np.where(m, d, best)
        dx_, dy_ = np.where(m, dx / L, dx_), np.where(m, dy / L, dy_)
    return best, dx_, dy_


def curve(pts, per=8):
    p = np.array(pts, float)
    out = []
    for i in range(len(p) - 1):
        a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]
        for k in range(per):
            t = k / per
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2
                                    + (3 * b - a - 3 * c + d) * t ** 3)))
    out.append(tuple(p[-1]))
    return out


STREAMS = [curve(s) for s in STREAMS]


def H(x, y):
    x, y = np.asarray(x, float), np.asarray(y, float)
    h = 13.0 * (fbm(x / 95 + 3.1, y / 95 + 7.7, 1, 3) - 0.5) + 1.2 * (noise(x / 17, y / 17, 5) - 0.5)
    far = np.maximum(np.abs(x), np.abs(y))
    h = h + 20 * ss(200, 700, far) * fbm(x / 260, y / 260, 9, 2)
    p = np.hypot(x - PAD[0], y - PAD[1])
    h = h * ss(8, 34, p) + 6.0 * (1 - ss(8, 46, p))       # lądowisko na pagórku
    a = np.hypot(x - ARENA[0], y - ARENA[1])
    h = h * ss(20, 44, a) + 0.5 * (1 - ss(20, 44, a))
    for s in STREAMS:
        d, _, _ = line_dist(x, y, s)
        h = h - 1.5 * (1 - ss(1.5, 7.0, d))
    return h


class Field:
    """Mapa trawy jednego kadru: wysokość, położenie (0..1) i kierunek; gust = poryw."""
    def __init__(self):
        self.paths = []      # (punkty, pół szerokości, siła)
        self.discs = []      # (x, y, r, siła): kładzie na zewnątrz
        self.gust = lambda x, y: 0.42 * band(x, y, 0.0)

    def tall(self, x, y):
        k = np.ones(np.shape(x))
        wob = 7 * (noise(x / 9, y / 9, 21) - 0.5)
        for mx, my, r in MEADOWS:
            k = k * ss(r - 3, r + 3, np.hypot(x - mx, y - my) + wob)
        for s in STREAMS:
            d, _, _ = line_dist(x, y, s)
            k = k * ss(2.2, 5.0, d)
        for sx, sy, _, r in SPIRES:
            k = k * ss(r + 1.5, r + 5, np.hypot(x - sx, y - sy) + wob * 0.3)
        return k

    def lie(self, x, y):
        f, dx, dy = np.zeros(np.shape(x)), np.zeros(np.shape(x)), np.zeros(np.shape(x))
        for pts, w, s in self.paths:
            d, ax, ay = line_dist(x, y, pts)
            k = s * (1 - ss(w * 0.75, w * 1.2, d + 0.35 * w * (noise(x * 1.1, y * 1.1, 31) - 0.5)))
            m = k > f
            f, dx, dy = np.where(m, k, f), np.where(m, ax, dx), np.where(m, ay, dy)
        for cx, cy, r, s in self.discs:
            d = np.hypot(x - cx, y - cy)
            k = s * (1 - ss(r * 0.65, r, d))
            m = k > f
            f, dx, dy = np.where(m, k, f), np.where(m, (x - cx) / (d + .01), dx), np.where(m, (y - cy) / (d + .01), dy)
        return f, dx, dy


def band(x, y, t):
    """Zwykły wiatr: długie pasy idące z wiatrem."""
    u = x * WIND[0] + y * WIND[1]
    v = -x * WIND[1] + y * WIND[0]
    w = u + 16 * noise(v / 34, u / 70, 12) + 5 * noise(v / 9, u / 20, 14)
    return 0.5 + 0.5 * np.sin(w / 26 * TAU - t)


# --- siatki --------------------------------------------------------------------------
def make(name, V, Fq, C, mat, smooth=True):
    me = bpy.data.meshes.new(name)
    me.vertices.add(len(V))
    me.vertices.foreach_set("co", np.asarray(V, np.float32).ravel())
    n = len(Fq)
    me.loops.add(n * 4)
    me.loops.foreach_set("vertex_index", np.asarray(Fq, np.int32).ravel())
    me.polygons.add(n)
    me.polygons.foreach_set("loop_start", np.arange(0, n * 4, 4, dtype=np.int32))
    me.polygons.foreach_set("use_smooth", np.full(n, smooth))
    me.update(calc_edges=True)
    a = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    a.data.foreach_set("color", np.asarray(C, np.float32).ravel())
    me.materials.append(mat)
    o = bpy.data.objects.new(name, me)
    scene.collection.objects.link(o)
    return o


def grid_faces(nu, nv, off=0):
    i = np.arange((nu - 1) * nv).reshape(nu - 1, nv)[:, :-1].ravel()
    return np.stack([i, i + 1, i + nv + 1, i + nv], 1) + off


class B:
    """Zbiera płaty (siatki punktów) w jedną bryłę; alfa koloru = świecenie."""
    def __init__(self):
        self.v, self.f, self.c, self.n = [], [], [], 0

    def grid(self, P, col, glow=0.0):
        nu, nv = P.shape[:2]
        C = np.empty((nu, nv, 4))
        C[..., :3] = col
        C[..., 3] = glow
        self.v.append(P.reshape(-1, 3))
        self.c.append(C.reshape(-1, 4))
        self.f.append(grid_faces(nu, nv, self.n))
        self.n += nu * nv

    def tube(self, pts, rad, col, glow=0.0, nv=10):
        p = np.array(pts, float)
        r = np.broadcast_to(np.asarray(rad, float), (len(p),))
        t = np.gradient(p, axis=0)
        t /= np.linalg.norm(t, axis=1)[:, None] + 1e-9
        ref = np.where(np.abs(t[:, 2:3]) < 0.9, np.array([[0, 0, 1.0]]), np.array([[1.0, 0, 0]]))
        ref = np.repeat(ref[len(p) // 2:len(p) // 2 + 1], len(p), 0)
        s = np.cross(t, ref)
        s /= np.linalg.norm(s, axis=1)[:, None] + 1e-9
        u = np.cross(s, t)
        a = np.linspace(0, TAU, nv + 1)
        P = p[:, None] + r[:, None, None] * (np.cos(a)[None, :, None] * s[:, None] + np.sin(a)[None, :, None] * u[:, None])
        if np.ndim(col) == 2:
            col = np.asarray(col)[:, None, :]
        if np.ndim(glow) == 1:
            glow = np.asarray(glow)[:, None]
        self.grid(P, col, glow)

    def blob(self, c, r, col, glow=0.0, rough=0.0, seed=0, nu=12, nv=18):
        th, ph = np.meshgrid(np.linspace(0.001, math.pi - 0.001, nu), np.linspace(0, TAU, nv), indexing="ij")
        d = np.stack([np.sin(th) * np.cos(ph), np.sin(th) * np.sin(ph), np.cos(th)], -1)
        k = 1 + rough * (noise(d[..., 0] * 2.2 + d[..., 2] * 1.7 + seed, d[..., 1] * 2.2 + 9, seed) - 0.5) * 2
        self.grid(np.asarray(c) + d * np.asarray(r) * k[..., None], col, glow)

    def build(self, name, mat):
        return make(name, np.concatenate(self.v), np.concatenate(self.f), np.concatenate(self.c), mat)


# --- materiały -------------------------------------------------------------------------
NIGHT = []      # gniazda: 0 dzień, 1 noc
HAZE_COL, HAZE_K = [], []


def mat(name, rough=0.8, up=0.0, rock=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    N, L = nt.nodes, nt.links
    bs = next(n for n in N if n.type == "BSDF_PRINCIPLED")
    out = next(n for n in N if n.type == "OUTPUT_MATERIAL")
    bs.inputs["Roughness"].default_value = rough
    at = N.new("ShaderNodeVertexColor")
    at.layer_name = "Col"
    geo = N.new("ShaderNodeNewGeometry")
    # cienie chmur
    mp = N.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (0.011, 0.02, 0.0)
    mp.inputs["Rotation"].default_value = (0, 0, 0.35)
    L.new(geo.outputs["Position"], mp.inputs[0])
    nz = N.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 1.0
    L.new(mp.outputs[0], nz.inputs["Vector"])
    mr = N.new("ShaderNodeMapRange")
    mr.inputs[1].default_value, mr.inputs[2].default_value = 0.46, 0.6
    mr.inputs[3].default_value, mr.inputs[4].default_value = 1.0, 0.62
    L.new(nz.outputs[0], mr.inputs[0])
    mul = N.new("ShaderNodeVectorMath")
    mul.operation = "SCALE"
    L.new(at.outputs["Color"], mul.inputs[0])
    L.new(mr.outputs[0], mul.inputs["Scale"])
    col = mul.outputs[0]
    if rock:  # drobny wzór warstw i porostów
        n2 = N.new("ShaderNodeTexNoise")
        n2.inputs["Scale"].default_value = 1.6
        n2.inputs["Detail"].default_value = 6
        L.new(geo.outputs["Position"], n2.inputs["Vector"])
        r2 = N.new("ShaderNodeMapRange")
        r2.inputs[1].default_value, r2.inputs[2].default_value = 0.3, 0.7
        r2.inputs[3].default_value, r2.inputs[4].default_value = 0.65, 1.25
        L.new(n2.outputs[0], r2.inputs[0])
        s2 = N.new("ShaderNodeVectorMath")
        s2.operation = "SCALE"
        L.new(col, s2.inputs[0])
        L.new(r2.outputs[0], s2.inputs["Scale"])
        col = s2.outputs[0]
        bmp = N.new("ShaderNodeBump")
        bmp.inputs["Strength"].default_value = 0.5
        bmp.inputs["Distance"].default_value = 0.25
        L.new(n2.outputs[0], bmp.inputs["Height"])
        L.new(bmp.outputs[0], bs.inputs["Normal"])
    L.new(col, bs.inputs["Base Color"])
    if up > 0:
        mx = N.new("ShaderNodeVectorMath")
        mx.operation = "MULTIPLY_ADD"
        mx.inputs[1].default_value = (1 - up,) * 3
        mx.inputs[2].default_value = (0, 0, up)
        L.new(geo.outputs["Normal"], mx.inputs[0])
        nn = N.new("ShaderNodeVectorMath")
        nn.operation = "NORMALIZE"
        L.new(mx.outputs[0], nn.inputs[0])
        L.new(nn.outputs[0], bs.inputs["Normal"])
        bs.inputs["Specular IOR Level"].default_value = 0.15
    # świecenie: alfa * (trochę w dzień, pełne nocą)
    val = N.new("ShaderNodeValue")
    NIGHT.append(val.outputs[0])
    em = N.new("ShaderNodeMath")
    em.operation = "MULTIPLY"
    L.new(at.outputs["Alpha"], em.inputs[0])
    L.new(val.outputs[0], em.inputs[1])
    L.new(at.outputs["Color"], bs.inputs["Emission Color"])
    L.new(em.outputs[0], bs.inputs["Emission Strength"])
    # mgiełka odległości
    cam = N.new("ShaderNodeCameraData")
    k = N.new("ShaderNodeMath")
    k.operation = "MULTIPLY"
    L.new(cam.outputs["View Distance"], k.inputs[0])
    HAZE_K.append(k.inputs[1])
    ex = N.new("ShaderNodeMath")
    ex.operation = "EXPONENT"
    L.new(k.outputs[0], ex.inputs[0])
    hz = N.new("ShaderNodeEmission")
    HAZE_COL.append(hz.inputs["Color"])
    ms = N.new("ShaderNodeMixShader")
    L.new(ex.outputs[0], ms.inputs[0])
    L.new(hz.outputs[0], ms.inputs[1])
    L.new(bs.outputs[0], ms.inputs[2])
    L.new(ms.outputs[0], out.inputs["Surface"])
    return m


M_GRASS = mat("Grass", 0.75, up=0.72)
M_GROUND = mat("Ground", 0.95)
M_ROCK = mat("Rock", 0.9, rock=True)
M_LIFE = mat("Life", 0.5)
M_WATER = mat("Water", 0.08)

# barwy (liniowe)
VIOLET = np.array([0.05, 0.045, 0.13])
TEAL = np.array([0.012, 0.27, 0.23])
MINT = np.array([0.10, 0.62, 0.40])
LILAC = np.array([0.34, 0.22, 0.66])
SILVER = np.array([0.66, 0.90, 0.84])
GLOWC = np.array([0.05, 0.85, 0.72])
ROCK_A, ROCK_B = np.array([0.50, 0.43, 0.42]), np.array([0.30, 0.25, 0.33])
AMBER = np.array([1.0, 0.45, 0.10])


def mixc(a, b, t):
    t = np.asarray(t)[..., None]
    return a * (1 - t) + b * t


def tip_color(x, y):
    return mixc(MINT, LILAC, ss(0.5, 0.68, fbm(x / 38, y / 38, 41, 2)) * 0.6)


# --- trawa -------------------------------------------------------------------------------
SEGS = 6


class Grass:
    """Źdźbła w polu widzenia kamery; update() liczy wierzchołki od nowa (klatki GIF-a)."""
    def __init__(self, cam, target, hfov, field, rmax=260.0, dens=150.0, r0=11.0, farmer=None, seed=1, night=False):
        g = np.random.default_rng(seed)
        self.field, self.cam, self.farmer = field, cam, farmer
        self.night = False
        if FAST:
            dens *= 0.4
        hgt = max(0.0, cam[2] - float(H(cam[0], cam[1])) - 3)
        r0 = r0 + hgt
        half = hfov / 2 + 0.12 + min(0.5, hgt * 0.035)
        az = math.atan2(target[1] - cam[1], target[0] - cam[0])
        # gęstość dens do r0, dalej maleje jak r^-1.6
        rs = np.linspace(0.3, rmax, 4000)
        d = dens / (1 + hgt * 0.12) * np.minimum(1, (r0 / rs)) ** 1.6
        cdf = np.cumsum(d * rs) * (rs[1] - rs[0]) * 2 * half
        n = int(cdf[-1])
        r = np.interp(g.random(n) * cdf[-1], cdf, rs)
        a = az + (g.random(n) * 2 - 1) * half
        x, y = cam[0] + r * np.cos(a), cam[1] + r * np.sin(a)
        keep = np.ones(n, bool)
        for sx, sy, _, sr in SPIRES:
            keep &= np.hypot(x - sx, y - sy) > sr * 0.9
        for s in STREAMS:
            keep &= line_dist(x, y, s)[0] > 1.7
        keep &= np.hypot(x - PAD[0], y - PAD[1]) > 3.6
        x, y, r = x[keep], y[keep], r[keep]
        n = len(x)
        self.x, self.y, self.r = x, y, r
        self.k = field.tall(x, y)
        self.h = (0.2 + 0.3 * g.random(n)) * (1 - self.k) + TALL * (0.72 + 0.42 * g.random(n)) * self.k
        self.w = 0.034 * (0.7 + 0.7 * g.random(n)) * np.maximum(1, r / r0) ** 0.85 * (1 + hgt * 0.03) * (1 + 0.2 * (1 - self.k))
        self.az, self.rnd, self.tw = g.random(n) * TAU, g.random(n), (g.random(n) - 0.5) * 3.4
        self.z = H(x, y)
        self.tip = tip_color(x, y)
        f, dx, dy = field.lie(x, y)
        if farmer is not None:     # rozgarnięta wokół farmera i na linii kamera-farmer
            dd = np.hypot(x - farmer[0], y - farmer[1])
            kk = 1 - ss(0.7, 1.7, dd)
            seg, ax, ay = line_dist(x, y, [tuple(cam[:2]), tuple(farmer[:2])])
            side = np.sign(-(x - cam[0]) * ay + (y - cam[1]) * ax)
            k2 = 0.98 * (1 - ss(0.95, 1.9, seg))
            m = np.maximum(kk, k2) > f
            ox, oy = np.where(kk > k2, (x - farmer[0]) / (dd + .01), -ay * side), np.where(kk > k2, (y - farmer[1]) / (dd + .01), ax * side)
            f, dx, dy = np.maximum(f, np.maximum(kk, k2)), np.where(m, ox, dx), np.where(m, oy, dy)
        self.f, self.dx, self.dy = f, dx, dy
        self.obj = None
        self.night = night
        self.update()
        print("blades", n)

    def update(self):
        gust = np.clip(self.field.gust(self.x, self.y), 0, 1) * (0.35 + 0.65 * self.k)
        n = len(self.x)
        ang = 0.16 + 0.12 * self.rnd + 1.12 * gust * (0.85 + 0.3 * self.rnd)
        lx, ly = WIND[0] + 0.5 * np.cos(self.az), WIND[1] + 0.5 * np.sin(self.az)
        q = np.hypot(lx, ly) + 1e-6
        lx, ly = lx / q, ly / q
        f = self.f
        lx, ly = lx * (1 - f) + self.dx * f, ly * (1 - f) + self.dy * f
        q = np.hypot(lx, ly) + 1e-6
        lx, ly = lx / q, ly / q
        ang = ang * (1 - f) + f * (1.42 + 0.1 * self.rnd)
        P = np.empty((n, SEGS + 1, 2, 3), np.float32)
        C = np.empty((n, SEGS + 1, 2, 4), np.float32)
        px, pz = np.zeros(n), np.zeros(n)
        shine = np.clip(gust * 1.1, 0, 1) * (1 - f)
        for i in range(SEGS + 1):
            s = i / SEGS
            if i:
                # krzywizna: u nasady pion, dalej coraz mocniej w stronę wiatru (leżące kładą się od razu)
                th = ang * np.minimum(1.25, (s * 1.35) ** (1.0 - 0.75 * f))
                px, pz = px + np.sin(th) * self.h / SEGS, pz + np.cos(th) * self.h / SEGS
            taper = self.w * (1 - s) ** 0.6 * (0.55 + 0.9 * s) + 0.002
            a = self.az + self.tw * s
            for j, sg in enumerate((-1, 1)):
                P[:, i, j, 0] = self.x + lx * px + np.cos(a) * taper * sg
                P[:, i, j, 1] = self.y + ly * px + np.sin(a) * taper * sg
                P[:, i, j, 2] = self.z - 0.03 + np.maximum(pz, 0.05 * s)
            c = mixc(VIOLET, TEAL, np.full(n, ss(0.0, 0.5, s)))
            c = mixc(c, self.tip, np.full(n, ss(0.35, 0.95, s)))
            c = mixc(c, GLOWC if self.night else SILVER, shine * ss(0.15, 0.9, s) * 0.8)
            c = mixc(c, np.array([0.30, 0.36, 0.22]), f * 0.45)
            c = c * (0.78 + 0.44 * self.rnd)[:, None]
            C[:, i, :, :3] = c[:, None]
            C[:, i, :, 3] = (ss(0.6, 1.0, s) * (0.06 + (1.5 if self.night else 1.0) * shine ** 2) * (1 - 0.6 * f) + f * 0.16 * s)[:, None]
        V, Co = P.reshape(-1, 3), C.reshape(-1, 4)
        if self.obj is None:
            base = (np.arange(n)[:, None] * (SEGS + 1) * 2 + np.arange(SEGS)[None] * 2).ravel()
            self.obj = make("GrassBlades", V, np.stack([base, base + 1, base + 3, base + 2], 1), Co, M_GRASS)
        else:
            me = self.obj.data
            me.vertices.foreach_set("co", V.ravel())
            me.color_attributes["Col"].data.foreach_set("color", Co.ravel())
            me.update()


def shell(field, size, step, hole=None, lift=0.62, name="Canopy", night=False):
    """Skorupa na wysokości czubków (daleka trawa). hole = (kamera, promień): bliżej schodzi do ziemi."""
    ax = np.arange(-size, size + step / 2, step)
    X, Y = np.meshgrid(ax, ax, indexing="ij")
    k = field.tall(X, Y)
    f, _, _ = field.lie(X, Y)
    g = np.clip(field.gust(X, Y), 0, 1) * (0.35 + 0.65 * k)
    top = TALL * k * (1 - 0.85 * f) * (1 - 0.45 * g) * lift * (0.8 + 0.4 * noise(X / 1.7, Y / 1.7, 51))
    c = mixc(mixc(VIOLET, TEAL, 0.5 + 0.5 * k), tip_color(X, Y), 0.35 + 0.35 * k)
    c = mixc(c, GLOWC if night else SILVER, g * (1 - f) * 0.62)
    c = mixc(c, np.array([0.30, 0.34, 0.20]), f * 0.6)
    c = mixc(c, np.array([0.26, 0.56, 0.24]), (1 - k) * 0.85)
    glow = 0.35 * g * (1 - f) * k
    if hole:
        r = np.hypot(X - hole[0][0], Y - hole[0][1])
        e = ss(hole[1], hole[1] * 2.2, r)
        top = top * e
        c = mixc(mixc(VIOLET * 0.8, np.array([0.07, 0.30, 0.17]), (1 - k) * 0.95), c, e)
        glow = glow * e
    C = np.concatenate([c, glow[..., None]], -1)
    return make(name, np.stack([X, Y, H(X, Y) + top], -1).reshape(-1, 3), grid_faces(len(ax), len(ax)), C.reshape(-1, 4), M_GROUND)


# --- miejsca -------------------------------------------------------------------------------
def spire_r(i, th, z):
    x, y, hh, r = SPIRES[i]
    t = z / hh
    base = r * (1.12 - 0.55 * t + 0.22 * np.exp(-((t) / 0.08) ** 2)) * (1 - 0.5 * ss(0.93, 1.0, t))
    cols = np.abs(noise(th / TAU * 14 + 0.35 * noise(z / 6, th, 66), z / 24, 65 + i) - 0.5) * 2
    base = base * (0.93 + 0.13 * ss(0.0, 0.3, cols)) * (1 + 0.05 * (np.floor(z / 2.7 + 1.5 * noise(th * 1.2, z * 0, 67)) % 2))
    base = base * (1 + 0.16 * (noise(th / TAU * 9, z / 11, 60 + i) - 0.5) + 0.07 * (noise(z * 0.9, 3.0, 70 + i) - 0.5))
    pitch = 9.0
    ph = (z / pitch - th / TAU)
    ph = ph - np.floor(ph)
    return base + (1.1 + 0.9 * noise(th / TAU * 6, z / 9, 68)) * ss(0.78, 0.96, ph) * ss(1.0, 0.975, ph) * ss(0.02, 0.1, t) * ss(1.0, 0.9, t)


def ledge_point(i, turns, out=0.0):
    """Punkt na półce wijącej się wokół iglicy (do ustawienia farmera)."""
    x, y, hh, r = SPIRES[i]
    z = turns * 9.0
    th = (turns % 1.0) * TAU
    rr = float(spire_r(i, np.array(th), np.array(z - 0.35))) - 0.55 + out
    return (x + math.cos(th) * rr, y + math.sin(th) * rr, float(H(x, y)) - 1.0 + z - 0.1)


def spires():
    b, l = B(), B()
    g = np.random.default_rng(5)
    for i, (x, y, hh, r) in enumerate(SPIRES):
        nu, nv = int(hh / 0.28), 97
        Z, Th = np.meshgrid(np.linspace(0, hh, nu), np.linspace(0, TAU, nv), indexing="ij")
        R = spire_r(i, np.where(Th >= TAU - 1e-6, 0, Th), Z)
        R[-1] = 0.01
        z0 = float(H(x, y)) - 1.0
        lean = 0.0014 * hh * (Z / hh) ** 2 * hh
        P = np.stack([x + R * np.cos(Th) + lean * WIND[0] * 0.0, y + R * np.sin(Th), z0 + Z], -1)
        strata = noise(Z * 0.55 + 0.6 * noise(Th * 1.3, Z / 5, 8), np.zeros_like(Z) + i, 80)
        c = mixc(ROCK_B, ROCK_A, ss(0.25, 0.7, strata))
        c = mixc(c, np.array([0.62, 0.50, 0.40]), 0.35 * ss(0.5, 1, Z / hh))
        ph = Z / 9 - Th / TAU
        ph = ph - np.floor(ph)
        moss = np.maximum(ss(0.96, 1.0, ph), ss(0.06, 0.0, ph)) * ss(0.35, 0.6, noise(Th * 3, Z, 88))
        c = mixc(c, np.array([0.14, 0.40, 0.30]), moss)
        b.grid(P, c)
        # gniazdo na szczycie: splecione wstęgi trawy, w środku świecące jajo-pęcherz
        if i in (0, 1, 4):
            rt = r * 0.36
            for k in range(26):
                a0 = g.random() * TAU
                a = a0 + np.linspace(0, 2.4, 12)
                rr = rt * (0.75 + 0.35 * g.random())
                l.tube(np.stack([x + np.cos(a) * rr, y + np.sin(a) * rr, np.full(12, z0 + hh - .25) + 0.35 * np.sin(np.linspace(0, 3.1, 12)) + 0.5 * g.random() - .5], -1),
                       0.09, np.array([0.40, 0.46, 0.34]) * (0.7 + 0.5 * g.random()), nv=5)
            for k in range(3):
                l.blob((x + math.cos(k * 2.1) * 0.8, y + math.sin(k * 2.1) * 0.8, z0 + hh + 0.4), (0.45, 0.45, 0.6),
                       np.array([0.75, 0.45, 0.9]), 0.8)
        # struny wiatru: napięte błony-nici w szczelinach skały
        for k in range(5):
            th = g.random() * TAU
            z1 = hh * (0.35 + 0.4 * g.random())
            r1 = float(spire_r(i, np.array(th), np.array(z1))) + 0.15
            r2 = float(spire_r(i, np.array(th), np.array(z1 + 5))) + 0.15
            rm = max(r1, r2) + 0.7
            l.tube([(x + math.cos(th) * a_, y + math.sin(th) * a_, z0 + z1 + b_) for a_, b_ in
                    ((r1 - .3, 0), (rm, 1.2), (rm, 3.8), (r2 - .3, 5))], 0.035, np.array([0.55, 0.95, 0.9]), 0.7, nv=5)
        # kosmyki zwisające z półek
        for k in range(int(hh * 3)):
            turns = g.uniform(0.6, hh / 9 - 0.4)
            px, py, pz = ledge_point(i, turns, 0.45)
            ln = g.uniform(0.5, 2.0)
            l.tube([(px, py, pz), (px + .15 * WIND[0], py + .15 * WIND[1], pz - ln * .5), (px + .5 * WIND[0] * ln, py + .5 * WIND[1] * ln, pz - ln)],
                   [0.05, 0.04, 0.01], np.array([0.10, 0.36, 0.30]) * g.uniform(.7, 1.3), 0.08, nv=4)
        # Puffseedy na półkach i u stóp
        for k in range(7):
            turns = g.uniform(0.5, hh / 9 - 0.2)
            puffseed(l, ledge_point(i, turns, 0.0), g.uniform(0.8, 1.3), g)
        for k in range(9):
            a, d = g.random() * TAU, r + g.uniform(1.5, 6)
            s = g.uniform(0.5, 1.8)
            xx, yy = x + math.cos(a) * d, y + math.sin(a) * d
            b.blob((xx, yy, float(H(xx, yy)) + s * .2), (s, s * .8, s * .65), mixc(ROCK_B, ROCK_A, g.random()), 0, 0.5, int(g.integers(99)))
    b.build("Spires", M_ROCK)
    l.build("SpireLife", M_LIFE)


def puffseed(l, p, s, g):
    x, y, z = p
    sway = np.array([WIND[0], WIND[1], 0]) * 0.5 * s
    top = np.array([x, y, z + 1.9 * s]) + sway
    l.tube([(x, y, z), (x, y, z + .8 * s), tuple(top)], [0.04 * s, 0.03 * s, 0.02 * s], np.array([0.2, 0.42, 0.4]), nv=5)
    l.blob(top, 0.11 * s, AMBER, 1.0, nu=6, nv=8)
    for k in range(34):
        d = g.normal(size=3)
        d /= np.linalg.norm(d)
        e = top + d * 0.5 * s
        l.tube([tuple(top), tuple(e), tuple(e + np.array([0, 0, .07 * s]))], [0.006, 0.006, 0.028 * s], np.array([0.85, 0.95, 1.0]), 0.55, nv=4)


def mesa():
    """Walking Mesa: warstwowa kopuła na ośmiu filarach, pod spodem świecący szew, na grzbiecie zagajnik."""
    b, l = B(), B()
    g = np.random.default_rng(11)
    mx, my = MESA
    z0 = float(H(mx, my))
    ca, sa = math.cos(MESA_YAW), math.sin(MESA_YAW)

    def W(p):
        p = np.asarray(p, float)
        return np.stack([mx + p[..., 0] * ca - p[..., 1] * sa, my + p[..., 0] * sa + p[..., 1] * ca, z0 + p[..., 2]], -1)

    BASE = 7.5
    U, A = np.meshgrid(np.linspace(0, 1, 60), np.linspace(0, TAU, 121), indexing="ij")
    prof_r = np.where(U < .25, U / .25 * 0.86, np.where(U < .45, 0.86 + (U - .25) / .2 * .14, np.cos(np.clip((U - .45) / .55, 0, 1) * math.pi / 2)))
    prof_z = np.where(U < .25, -2.6 * (1 - (U / .25) ** 2), np.where(U < .45, (U - .25) / .2 * 2.6, 2.6 + 7.6 * np.sin(np.clip((U - .45) / .55, 0, 1) * math.pi / 2)))
    n = 1 + 0.2 * (fbm(np.cos(A) * 1.8 + 4, np.sin(A) * 1.8 + U * 2, 91, 3) - .5) * ss(0, .2, U)
    terr = 0.5 * (np.floor(prof_z / 1.3) * 1.3 - prof_z) * ss(.45, .5, U)
    P = np.stack([20 * prof_r * np.cos(A) * n, 12.5 * prof_r * np.sin(A) * n, BASE + prof_z + terr * .8], -1)
    c = mixc(ROCK_B, ROCK_A, ss(.3, .7, noise(P[..., 2] * .9, A * .6, 92)))
    green = ss(.55, .72, U) * ss(.3, .5, noise(P[..., 0] / 3, P[..., 1] / 3, 93) + .25)
    c = mixc(c, np.array([0.10, 0.36, 0.26]), green)
    c = mixc(c, np.array([.16, .11, .2]), ss(.25, .05, U))
    b.grid(W(P), c)
    # świecący szew pod krawędzią
    a = np.linspace(0, TAU, 121)
    nn = 1 + 0.2 * (fbm(np.cos(a) * 1.8 + 4, np.sin(a) * 1.8 + .25 * 2, 91, 3) - .5)
    for k, (f, zz, rr) in enumerate(((.80, -.35, .14), (.72, -.6, .08))):
        l.tube(W(np.stack([20 * f * np.cos(a) * nn, 12.5 * f * np.sin(a) * nn, np.full(121, BASE + zz)], -1)), rr, AMBER, .55 + .45 * np.sin(a * 9), nv=6)
    # nogi: grube filary z kolanem na zewnątrz i stopą jak kamienny pierścień; co druga w kroku
    for k in range(8):
        sd = 1 if k % 2 else -1
        lx = -13 + (k // 2) * 8.7
        step = (k // 2 + k) % 2
        up = 1.7 * step
        fwd = 2.0 * (1 if step else -1)
        hip, knee, foot = (lx, sd * 7.4, BASE + .2), (lx + fwd * .45, sd * 11.6, BASE - 1.0 + up * .5), (lx + fwd, sd * 11.2, .3 + up)
        t = np.linspace(0, 1, 18)[:, None]
        pts = (1 - t) ** 2 * np.array(hip) + 2 * t * (1 - t) * np.array(knee) * 1.0 + t ** 2 * np.array(foot)
        rad = 1.75 - .75 * np.sin(t[:, 0] * math.pi * .9) + .25 * np.sin(t[:, 0] * 40)
        rad[-3:] += (.3, .65, .7)
        col = mixc(ROCK_B * .8, ROCK_A, ss(.2, .8, noise(t[:, 0] * 14, np.zeros(18) + k, 94)))
        b.tube(W(pts), rad, col, nv=16)
        l.tube(W(np.array([foot]) + np.stack([1.75 * np.cos(a), 1.75 * np.sin(a), np.full(121, .5)], -1)), .07, AMBER, .6, nv=5)
        for m in range(8):   # mech i kosmyki na nogach
            q = pts[int(g.integers(3, 14))]
            aa = g.random() * TAU
            e = q + np.array([math.cos(aa), math.sin(aa), 0]) * 1.2
            l.tube(W([e, e + [0, 0, -.9], e + [.3, 0, -1.8]]), [.07, .05, .01], np.array([.1, .34, .28]), .05, nv=4)
    # korzenie zwisające spod brzucha i kępy na krawędzi
    for k in range(110):
        aa, f = g.random() * TAU, g.uniform(.35, .98)
        p = np.array([20 * f * math.cos(aa), 12.5 * f * math.sin(aa), BASE + (-.5 if f < .85 else .8)])
        ln = g.uniform(1, 3.6)
        l.tube(W([p, p + [.1, 0, -ln * .5], p + [-.5, 0, -ln]]), [.08, .05, .01], np.array([.16, .28, .3]) * g.uniform(.6, 1.4), .06, nv=4)
    # zagajnik: spiralne pnie z parasolami z wstęg
    top = lambda x, y: BASE + 2.6 + 7.6 * math.sqrt(max(0, 1 - ((x / 20) ** 2 + (y / 12.5) ** 2))) - .5
    for k in range(17):
        aa, f = g.random() * TAU, math.sqrt(g.random()) * .68
        x, y = 20 * f * math.cos(aa), 12.5 * f * math.sin(aa)
        tree(l, W(np.array([x, y, top(x, y) - .3])), g.uniform(4.0, 8.0), g)
    for k in range(22):
        aa, f = g.random() * TAU, math.sqrt(g.random()) * .85
        x, y = 20 * f * math.cos(aa), 12.5 * f * math.sin(aa)
        s = g.uniform(.3, 1.0)
        b.blob(W(np.array([x, y, top(x, y)])), (s, s, s * .7), mixc(ROCK_B, ROCK_A, g.random()), 0, .5, k, 8, 12)
    for k in range(6):
        aa = g.random() * TAU
        x, y = 13 * math.cos(aa), 8 * math.sin(aa)
        puffseed(l, tuple(W(np.array([x, y, top(x, y)]))), 1.2, g)
    b.build("Mesa", M_ROCK)
    l.build("MesaLife", M_LIFE)


def tree(l, p, h, g):
    """Obce drzewo stepu: skręcony pień, na nim talerze z promienistych wstęg, od spodu świecące."""
    t = np.linspace(0, 1, 22)
    ph = g.random() * TAU
    P = np.stack([p[0] + .35 * np.sin(t * 9 + ph) * (1 - t * .5) + WIND[0] * t ** 2 * h * .16,
                  p[1] + .35 * np.cos(t * 9 + ph) * (1 - t * .5) + WIND[1] * t ** 2 * h * .16, p[2] + t * h], -1)
    l.tube(P, .26 * (1 - t * .7) * h / 6, mixc(np.array([.17, .11, .2]), np.array([.34, .27, .36]), t), nv=8)
    hue = mixc(np.array([.14, .5, .42]), np.array([.45, .30, .62]), np.array(g.random()))
    for lev, f in enumerate((1.0, .8, .62)):
        c = P[int(f * 21)]
        R = h * (.23 + .09 * lev)
        for k in range(15):
            a = k / 15 * TAU + lev * .3
            s = np.linspace(0, 1, 7)
            mid = np.stack([c[0] + np.cos(a) * s * R, c[1] + np.sin(a) * s * R, c[2] + R * (.28 * np.sin(s * 2.2) - .42 * s ** 3)], -1)
            w = R * .2 * np.sin(np.clip(s * .9 + .12, 0, 1) * math.pi) ** .7 + .01
            sd = np.array([-np.sin(a), np.cos(a), 0])
            G = np.stack([mid - sd * w[:, None], mid + [0, 0, .05], mid + sd * w[:, None]], 1)
            l.grid(G, (hue * g.uniform(.75, 1.2))[None, None] * (0.7 + .5 * s)[:, None, None], (.45 * s ** 3)[:, None])


def grazer(l, x, y, yaw, s, g):
    """Thunderherd (bryła orientacyjna, właściwy szkic w planie etapu 1): dwa łuki nóg, między nimi błona-bęben."""
    z0 = float(H(x, y))
    ca, sa = math.cos(yaw), math.sin(yaw)
    W = lambda p: np.stack([x + s * (p[..., 0] * ca - p[..., 1] * sa), y + s * (p[..., 0] * sa + p[..., 1] * ca), z0 + s * p[..., 2]], -1)
    u = np.linspace(0, math.pi, 25)
    arch = lambda fx, hh, sk: np.stack([fx + sk * np.cos(u * 2) * .25, 1.15 * np.cos(u), hh * np.sin(u) ** .6], -1)
    A1, A2 = arch(1.05, 3.5, .5), arch(-1.05, 3.0, -.5)
    hide = np.array([.20, .16, .30])
    for A in (A1, A2):
        l.tube(W(A), s * (.2 + .2 * np.sin(u) + .12 * (np.abs(np.cos(u)) > .97)), mixc(hide * .7, hide * 1.8, np.sin(u)), nv=10)
        for k in range(2, 23, 2):   # płytki na łukach
            l.blob(W(A[k] + [0, 0, .28 * math.sin(u[k])]), (.2 * s, .26 * s, .14 * s), np.array([.42, .38, .46]), 0, .3, k, 6, 8)
    v = np.linspace(0, 1, 15)
    a, e = np.meshgrid(v, np.arange(4, 21), indexing="ij")
    D = A1[4:21][None] * (1 - v)[:, None, None] + A2[4:21][None] * v[:, None, None]
    D = D.copy()
    D[..., 2] -= .55 * np.sin(v * math.pi)[:, None]
    ring = np.sin(v * math.pi)[:, None] * np.sin(np.linspace(0, math.pi, 17))[None]
    l.grid(W(D), mixc(np.array([.36, .24, .42]), np.array([.85, .55, .45]), ring), .25 * ring)
    seam = D[:, 8]
    l.tube(W(seam + [0, 0, .04]), .07 * s, AMBER, .9, nv=6)
    for k in range(9):   # frędzle wiciowe z przodu: pasie się nimi
        yy = -.8 + k * .2
        l.tube(W(np.array([[1.3, yy, 2.5], [1.9, yy, 1.5], [2.0 + .2 * math.sin(k * 2), yy * 1.2, .5]])), [.07 * s, .05 * s, .02 * s], hide * 1.5, [0, 0, .6], nv=5)


def herd_layout():
    out = []
    for hx, hy, yaw in HERDS:
        g = np.random.default_rng(int(abs(hx) + 300))
        for k in range(6):
            a, d = k / 6 * TAU + g.random() * .5, g.uniform(4.0, 8.5) * (k > 0)
            out.append((hx + math.cos(a) * d * 1.5, hy + math.sin(a) * d, yaw + g.uniform(-.35, .35), 1.0 if k else 1.2))
    return out


def landing():
    """Latarnia ewakuacyjna: model z gry."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "art", "models", "buildings", "evac_beacon_painted.glb"))
    rig = bpy.data.objects.new("Pad", None)
    scene.collection.objects.link(rig)
    for o in [o for o in bpy.data.objects if o not in before and o is not rig]:
        if o.parent is None:
            o.parent = rig
    rig.location = (PAD[0], PAD[1], float(H(*PAD)) + .02)


def water():
    b = B()
    for s in STREAMS:
        p = np.array(s)
        t = np.gradient(p, axis=0)
        t /= np.linalg.norm(t, axis=1)[:, None]
        sd = np.stack([-t[:, 1], t[:, 0]], -1)
        z = H(p[:, 0], p[:, 1]) + .55
        G = np.stack([np.concatenate([p + sd * w, z[:, None]], 1) for w in (-4.2, -1.5, 1.5, 4.2)], 1)
        b.grid(G, np.array([.05, .20, .26]), .03)
    b.build("Streams", M_WATER)


def details():
    """Skały, Windharp Reed przy strumieniach, Tumble Crown, Mortar Pod, skały areny."""
    b, l = B(), B()
    g = np.random.default_rng(23)
    fld = Field()
    for k in range(150):
        x, y = g.uniform(-195, 195, 2)
        s = g.uniform(.5, 1.5) * (2.4 if k < 16 else 1)
        if math.hypot(x - PAD[0], y - PAD[1]) < 13 or math.hypot(x - MESA[0], y - MESA[1]) < 24 or math.hypot(x - RC[0], y - RC[1]) < 24:
            continue
        b.blob((x, y, float(H(x, y)) + s * .15), (s, s * .8, s * .75), mixc(ROCK_B, ROCK_A, g.random()), 0, .55, k, 10, 14)
    for x, y in ARENA_ROCKS:
        b.blob((x, y, float(H(x, y)) + .8), (5.0, 4.0, 4.4), ROCK_A, 0, .5, int(x), 18, 26)
    for s in STREAMS:
        for k in range(26):
            p = np.array(s[int(g.integers(2, len(s) - 2))]) + g.normal(size=2) * 2.6
            z = float(H(*p))
            for m in range(8):
                o = g.normal(size=2) * .25
                hh = g.uniform(1.6, 3.2)
                l.tube([(p[0] + o[0], p[1] + o[1], z), (p[0] + o[0] * 1.6, p[1] + o[1] * 1.6, z + hh * .6),
                        (p[0] + o[0] * 2 + WIND[0] * .3, p[1] + o[1] * 2 + WIND[1] * .3, z + hh)], [.06, .05, .05], np.array([.42, .46, .5]) * g.uniform(.7, 1.2), [0, .05, .9], nv=6)
            for q in (.45, .7):
                l.blob((p[0], p[1], z + 2.2 * q), (.42, .42, .03), np.array([.7, .6, .85]), .25, nu=5, nv=12)
    for k in range(26):
        mx, my, r = MEADOWS[int(g.integers(len(MEADOWS)))]
        p = np.array([mx, my]) + g.normal(size=2) * r * .5
        if math.hypot(p[0] - PAD[0], p[1] - PAD[1]) < 7:
            continue
        if k % 2:
            R = g.uniform(.35, .6)
            c = np.array([p[0], p[1], float(H(*p)) + R])
            for m in range(16):    # Tumble Crown: koronkowa kula z pętli
                q = g.normal(size=(2, 3))
                e1 = q[0] / np.linalg.norm(q[0])
                e2 = np.cross(e1, q[1])
                e2 /= np.linalg.norm(e2)
                a = np.linspace(0, TAU, 22)[:, None]
                l.tube(c + R * (np.cos(a) * e1 + np.sin(a) * e2), .018, np.array([.62, .5, .32]), .04, nv=4)
        else:
            puffseed(l, (p[0], p[1], float(H(*p))), g.uniform(.7, 1.1), g)
    for k in range(1500):   # drobne kwiaty niskich łąk: trzy płatki-wstęgi i świecący środek
        mx, my, r = MEADOWS[int(g.integers(len(MEADOWS)))]
        a, d = g.random() * TAU, math.sqrt(g.random()) * r * .85
        x, y = mx + math.cos(a) * d, my + math.sin(a) * d
        if math.hypot(x - PAD[0], y - PAD[1]) < 4:
            continue
        z, hh, s = float(H(x, y)), g.uniform(.4, .75), g.uniform(.10, .19)
        col = [np.array([.95, .35, .6]), np.array([.98, .72, .25]), np.array([.6, .4, .95])][int(noise(x / 9, y / 9, 77) * 2.99)]
        l.tube([(x, y, z), (x + .05, y, z + hh)], .012, TEAL, nv=3)
        for m in range(3):
            aa = a + m * TAU / 3
            q = np.array([[x + .05, y, z + hh], [x + .05 + math.cos(aa) * s, y + math.sin(aa) * s, z + hh + s * .6], [x + .05 + math.cos(aa) * s * 1.9, y + math.sin(aa) * s * 1.9, z + hh + s * .3]])
            l.tube(q, [.02, s * .5, .01], col, [.1, .25, .5], nv=4)
    b.build("Rocks", M_ROCK)
    l.build("Plants", M_LIFE)


def stillreed(l, x, y, g):
    """Kępa, która nie kładzie się w porywie: sztywne łodygi na korzeniach-szczudłach, w środku rdzeń."""
    z = float(H(x, y))
    for k in range(34):
        a, d = g.random() * TAU, g.uniform(.05, .42)
        hh = g.uniform(1.9, 2.7)
        l.tube([(x + math.cos(a) * d, y + math.sin(a) * d, z + .5), (x + math.cos(a) * d * 1.5, y + math.sin(a) * d * 1.5, z + hh * .6),
                (x + math.cos(a) * d * 1.9, y + math.sin(a) * d * 1.9, z + hh)], [.05, .055, .008],
               np.stack([VIOLET * 1.5, TEAL * .8, np.array([.45, .5, .28])]), [0, 0, .3], nv=5)
    for k in range(6):
        a = k * TAU / 6
        l.tube([(x, y, z + .7), (x + math.cos(a) * .6, y + math.sin(a) * .6, z + .75), (x + math.cos(a) * .95, y + math.sin(a) * .95, z)], [.1, .07, .03], VIOLET * 2, nv=6)
    l.blob((x, y, z + 1.25), (.2, .2, .3), AMBER, 1.6)


def furrower(l, x, y, yaw):
    """Furrower (bryła orientacyjna): płaski klin, nad trawę wystaje tylko grzebień."""
    z = float(H(x, y))
    ca, sa = math.cos(yaw), math.sin(yaw)
    W = lambda p: np.stack([x + p[..., 0] * ca - p[..., 1] * sa, y + p[..., 0] * sa + p[..., 1] * ca, z + p[..., 2]], -1)
    u, v = np.meshgrid(np.linspace(0, 1, 18), np.linspace(-1, 1, 13), indexing="ij")
    w = .75 * np.sin(np.clip(u * .85 + .04, 0, 1) * math.pi) ** .8
    P = np.stack([1.3 - 2.6 * u, v * w, .3 + .5 * (1 - v ** 2) * np.sin(u * math.pi) ** .7], -1)
    l.grid(W(P), mixc(np.array([.12, .10, .22]), np.array([.35, .5, .55]), 1 - np.abs(v)))
    for k in range(6):
        xx = .6 - k * .32
        l.grid(W(np.array([[[xx, 0, .7], [xx - .3, 0, .7]], [[xx - .25, 0, 1.75 - .1 * k], [xx - .4, 0, 1.7 - .1 * k]]])), np.array([.9, .5, .3]), .6)
    l.blob(W(np.array([-1.2, 0, .5])), .18, AMBER, 1.5)


def loot(l, x, y):
    z = float(H(x, y))
    l.blob((x, y, z + 1.3), (.36, .36, .5), np.array([.35, .95, 1.0]), .9, nu=5, nv=6)
    l.blob((x + .3, y + .1, z + 1.1), (.2, .2, .28), np.array([.6, .7, 1.0]), .9, nu=5, nv=6)


def seeds_in_air(cam, target, n, seed):
    """Nasiona niesione wiatrem (małe błyszczące kłębki)."""
    l = B()
    g = np.random.default_rng(seed)
    d = np.array(target) - np.array(cam)
    d = d / np.linalg.norm(d)
    s = np.array([d[1], -d[0], 0])
    for k in range(n):
        r = g.uniform(3, 45)
        p = np.array(cam) + d * r + s * g.uniform(-.8, .8) * r + [0, 0, g.uniform(-.1, .35) * r]
        p[2] = max(p[2], float(H(p[0], p[1])) + 2.6)
        q = .012 + .0009 * r
        l.blob(p, q, np.array([.9, .95, 1]), .8, nu=4, nv=5)
        l.tube([p, p - np.array([WIND[0], WIND[1], .1]) * q * 3], [q * .3, q * .1], np.array([.9, .95, 1]), .4, nv=3)
    return l.build("AirSeeds", M_LIFE)


# --- farmer ----------------------------------------------------------------------------------
def add_farmer():
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "art", "models", "chars", "farmer", "farmer_b.glb"))
    new = [o for o in bpy.data.objects if o not in before]
    rig = bpy.data.objects.new("Farmer", None)
    scene.collection.objects.link(rig)
    for o in new:
        if o.parent is None:
            o.parent = rig
        if o.type == "ARMATURE":
            o.animation_data_clear()
            pb = o.pose.bones
            for nm, ang in (("LeftUpperArm", 78), ("RightUpperArm", 78), ("LeftLowerArm", 14), ("RightLowerArm", 14),
                            ("LeftUpperLeg", 16), ("RightUpperLeg", -14), ("LeftLowerLeg", 8), ("RightLowerLeg", 18)):
                if nm in pb:
                    pb[nm].rotation_mode = "XYZ"
                    pb[nm].rotation_euler = (math.radians(ang), 0, 0)
    for o in new:
        if o.type == "MESH" and o.name.startswith(("Icosphere", "Socket")):
            o.hide_render = True
    return rig


# --- światło i kamera ---------------------------------------------------------------------------
def world():
    w = bpy.data.worlds.new("Sky")
    scene.world = w
    w.use_nodes = True
    nt = w.node_tree
    N, L = nt.nodes, nt.links
    bg = next(n for n in N if n.type == "BACKGROUND")
    tc = N.new("ShaderNodeTexCoord")
    sep = N.new("ShaderNodeSeparateXYZ")
    L.new(tc.outputs["Generated"], sep.inputs[0])
    ramp = N.new("ShaderNodeValToRGB")
    L.new(sep.outputs["Z"], ramp.inputs[0])
    e = ramp.color_ramp.elements
    e[0].position, e[1].position = 0.0, 0.6
    mid = ramp.color_ramp.elements.new(0.16)
    # chmury: wstęgi rozciągnięte wzdłuż wiatru
    mp = N.new("ShaderNodeVectorMath")
    mp.operation = "DIVIDE"
    cz = N.new("ShaderNodeMath")
    cz.operation = "ADD"
    cz.inputs[1].default_value = 0.14
    L.new(sep.outputs["Z"], cz.inputs[0])
    cmb = N.new("ShaderNodeCombineXYZ")
    for i in range(3):
        L.new(cz.outputs[0], cmb.inputs[i])
    L.new(tc.outputs["Generated"], mp.inputs[0])
    L.new(cmb.outputs[0], mp.inputs[1])
    m2 = N.new("ShaderNodeMapping")
    m2.inputs["Scale"].default_value = (0.35, 1.1, 0)
    m2.inputs["Rotation"].default_value = (0, 0, -.35)
    L.new(mp.outputs[0], m2.inputs[0])
    nz = N.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 1.5
    nz.inputs["Detail"].default_value = 5
    nz.inputs["Distortion"].default_value = .6
    L.new(m2.outputs[0], nz.inputs["Vector"])
    mr = N.new("ShaderNodeMapRange")
    mr.inputs[1].default_value, mr.inputs[2].default_value, mr.inputs[4].default_value = .5, .72, .75
    L.new(nz.outputs[0], mr.inputs[0])
    mr2 = N.new("ShaderNodeMapRange")
    mr2.inputs[1].default_value, mr2.inputs[2].default_value = .0, .12
    L.new(sep.outputs["Z"], mr2.inputs[0])
    mm = N.new("ShaderNodeMath")
    mm.operation = "MULTIPLY"
    L.new(mr.outputs[0], mm.inputs[0])
    L.new(mr2.outputs[0], mm.inputs[1])
    mix = N.new("ShaderNodeMixRGB")
    L.new(mm.outputs[0], mix.inputs[0])
    L.new(ramp.outputs[0], mix.inputs[1])
    # gwiazdy
    vo = N.new("ShaderNodeTexVoronoi")
    vo.inputs["Scale"].default_value = 160
    L.new(tc.outputs["Generated"], vo.inputs["Vector"])
    st = N.new("ShaderNodeMapRange")
    st.inputs[1].default_value, st.inputs[2].default_value, st.inputs[3].default_value, st.inputs[4].default_value = .02, .07, 1, 0
    L.new(vo.outputs["Distance"], st.inputs[0])
    sv = N.new("ShaderNodeMath")
    sv.operation = "MULTIPLY"
    L.new(st.outputs[0], sv.inputs[0])
    ad = N.new("ShaderNodeMixRGB")
    ad.blend_type = "ADD"
    ad.inputs[0].default_value = 1
    L.new(mix.outputs[0], ad.inputs[1])
    L.new(sv.outputs[0], ad.inputs[2])
    L.new(ad.outputs[0], bg.inputs["Color"])
    sd = bpy.data.lights.new("Sun", "SUN")
    so = bpy.data.objects.new("Sun", sd)
    scene.collection.objects.link(so)
    sd.angle = .02

    def mode(night, haze=1.0):
        if night:
            e[0].color, mid.color, e[-1].color = (.035, .05, .11, 1), (.014, .02, .06, 1), (.003, .005, .02, 1)
            mix.inputs[2].default_value = (.035, .045, .09, 1)
            sv.inputs[1].default_value = 1.4
            sd.energy, sd.color, d = .35, (.6, .7, 1), (-.4, .5, -.6)
            hz, k = (.025, .04, .09, 1), -.0045
        else:
            e[0].color, mid.color, e[-1].color = (1.0, .58, .40, 1), (.62, .42, .70, 1), (.07, .24, .58, 1)
            mix.inputs[2].default_value = (1.0, .84, .80, 1)
            sv.inputs[1].default_value = 0
            sd.energy, sd.color, d = 6.5, (1, .86, .68), (.75, .38, -.52)
            hz, k = (.82, .56, .58, 1), -.0017
        for s in HAZE_COL:
            s.default_value = hz
        for s in HAZE_K:
            s.default_value = k * haze
        for s in NIGHT:
            s.default_value = 2.6 if night else .22
        so.rotation_euler = Vector(d).to_track_quat("-Z", "Y").to_euler()
    return mode


def setup():
    scene.render.engine = "BLENDER_EEVEE"
    ee = scene.eevee
    for k, v in (("taa_render_samples", 16 if FAST else 48), ("use_shadows", True), ("use_raytracing", False),
                 ("shadow_pool_size", "1024")):
        try:
            setattr(ee, k, v)
        except Exception as ex:
            print("eevee", k, ex)
    scene.render.resolution_x, scene.render.resolution_y = (960, 540) if FAST else (1600, 900)
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Punchy"
    scene.view_settings.exposure = 0.4
    try:
        tree = bpy.data.node_groups.new("Comp", "CompositorNodeTree")
        scene.compositing_node_group = tree
        tree.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
        rl, gl, out = (tree.nodes.new(t) for t in ("CompositorNodeRLayers", "CompositorNodeGlare", "NodeGroupOutput"))
        for nm, v in (("Type", "Bloom"), ("Threshold", 1.1), ("Strength", .3), ("Size", .5)):
            gl.inputs[nm].default_value = v
        tree.links.new(rl.outputs["Image"], gl.inputs["Image"])
        hs = tree.nodes.new("CompositorNodeHueSat")   # żywsze barwy (AgX je blednie)
        hs.inputs["Saturation"].default_value = 1.45
        tree.links.new(gl.outputs["Image"], hs.inputs["Image"])
        tree.links.new(hs.outputs["Image"], out.inputs[0])
    except Exception as ex:
        print("glare", ex)


def gz(x, y, up):
    return (x, y, float(H(x, y)) + up)


def main():
    setup()
    mode = world()
    spires()
    mesa()
    landing()
    water()
    details()
    herd = B()
    g = np.random.default_rng(3)
    for x, y, yaw, s in herd_layout():
        grazer(herd, x, y, yaw, s, g)
    herd.build("Herd", M_LIFE)
    farmer = add_farmer()
    lamp = bpy.data.lights.new("Lamp", "POINT")
    lamp.color = (1, .9, .7)
    lo = bpy.data.objects.new("Lamp", lamp)
    scene.collection.objects.link(lo)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    cam.data.clip_end = 3000
    scene.camera = cam

    def base_field():
        f = Field()
        f.paths.append((curve(MESA_ROAD), 13.0, .97))
        for (hx, hy, yaw) in HERDS:
            f.discs.append((hx, hy, 9.0, .75))
            f.paths.append((curve([(hx - math.cos(yaw) * 70, hy - math.sin(yaw) * 70 + 14), (hx - math.cos(yaw) * 35, hy - math.sin(yaw) * 35 - 5), (hx, hy)]), 4.0, .95))
        return f

    def shot(name, c, t, hfov, f, who=None, face=0.0, night=False, rmax=260.0, extra=None, seeds=70, haze=1.0, blades=True,
             dens=150.0, who_z=None, part=True, keep=False):
        mode(night, haze)
        cam.location = c
        cam.data.angle = hfov
        cam.rotation_euler = (Vector(t) - Vector(c)).to_track_quat("-Z", "Y").to_euler()
        for o in farmer.children_recursive:
            if o.type == "MESH" and not o.name.startswith(("Icosphere", "Socket")):
                o.hide_render = who is None
        if who is not None:
            farmer.location = (who[0], who[1], who_z if who_z is not None else float(H(*who)))
            farmer.rotation_euler = (0, 0, face + math.pi / 2)
            lo.location = (who[0] - math.cos(face) * 1.2, who[1] - math.sin(face) * 1.2, farmer.location.z + 2.6)
        lamp.energy = 30 if night and who else 0
        tmp = [shell(f, 900, 6.0, (c, 60.0), name="Far", night=night)]
        tmp[0].location.z = -.6
        tmp.append(shell(f, 210, 1.0 if not FAST else 2.0, (c, 60.0), night=night))
        gr = None
        if blades:
            gr = Grass(c, t, hfov, f, rmax=rmax, farmer=who if part else None, dens=dens, night=night)
            tmp.append(gr.obj)
        if seeds:
            tmp.append(seeds_in_air(c, t, seeds, len(name)))
        if extra:
            tmp.append(extra.build("Extra", M_LIFE))
        if keep:
            return gr, tmp
        scene.render.filepath = os.path.join(OUT, name)
        bpy.ops.render.render(write_still=True)
        print("rendered", name, flush=True)
        clear(tmp)

    def clear(tmp):
        for o in tmp:
            me = o.data
            bpy.data.objects.remove(o)
            bpy.data.meshes.remove(me)

    # 1 i 7: z lądowiska na północ
    c1, t1 = gz(1.5, -150.5, 3.4), (-4, -60, 12)
    who1 = (.4, -143.5)
    if "pad" in VIEWS:
        shot("grass_1_pad_day.png", c1, t1, math.radians(84), base_field(), who1, math.radians(95), dens=170)
    if "night" in VIEWS:
        f = base_field()
        f.gust = lambda x, y: .85 * band(x, y, .9) ** 2
        shot("grass_7_night.png", c1, t1, math.radians(84), f, who1, math.radians(95), night=True, dens=170, seeds=60)

    # 2: środek trawy, dokładnie kamera gry (4,5 m za farmerem, pionowe pole widzenia 70 stopni)
    if "inside" in VIEWS:
        p = (-52.0, -22.0)
        fa = math.radians(128)
        f = base_field()
        back = [(p[0] - math.cos(fa) * d + math.sin(d * .25) * 1.2, p[1] - math.sin(fa) * d) for d in (0, 5, 10, 18, 28)]
        f.paths.append((curve(back), .75, .96))
        z = float(H(*p)) + 1.6
        bx, by = p[0] - math.cos(fa) * 4.35 + math.sin(fa) * .45, p[1] - math.sin(fa) * 4.35 - math.cos(fa) * .45
        c = (bx, by, max(z + 1.16, float(H(bx, by)) + 2.5))
        t = (p[0] + math.cos(fa) * 8 + math.sin(fa) * .45, p[1] + math.sin(fa) * 8 - math.cos(fa) * .45, c[2] - 12.35 * math.tan(math.radians(9)))
        shot("grass_2_inside.png", c, t, 2 * math.atan(math.tan(math.radians(35)) * 16 / 9), f, p, fa, dens=210)

    # 3: czytanie trawy z góry
    def read_field():
        f = base_field()
        f.paths.append((curve([(-18, -132), (-15, -122), (-20, -114), (-17, -106)]), .9, .97))              # ślad farmera
        f.paths.append((curve([(-52, -98), (-42, -108), (-33, -101), (-27.5, -108.5)]), .62, .95))         # bruzda Furrowera
        f.paths.append((curve([(6, -84), (10, -96), (3, -107)]), .62, .95))
        return f

    c3, t3 = gz(-17, -134, 15.5), (-18, -98, float(H(-18, -98)) + 1)
    if "reading" in VIEWS:
        ex = B()
        furrower(ex, -27.5, -108.5, math.radians(-48))
        furrower(ex, 3, -107, math.radians(237))
        shot("grass_3_reading.png", c3, t3, math.radians(66), read_field(), (-17, -106), math.radians(80), extra=ex, dens=130)

    # 4a / 4b: ten sam kadr przed porywem i w jego szczycie; w trawie kryją się 3 Stillreedy, Furrower i znajdźki
    def hum_scene():
        ex = B()
        gg = np.random.default_rng(2)
        for x, y in ((-12.5, -104.5), (-4.5, -98), (-16.5, -108)):
            stillreed(ex, x, y, gg)
        furrower(ex, -6, -107.5, math.radians(200))
        for x, y in ((-10, -109.5), (-8.5, -100), (0, -104), (-27, -97)):
            loot(ex, x, y)
        f = base_field()
        f.paths.append((curve([(-18, -130), (-17, -121), (-19, -114)]), .8, .96))
        f.gust = lambda x, y: .22 * band(x, y, 0)
        return f, ex

    c4, t4 = gz(-18.6, -122.5, 5.6), (-13.5, -101, float(H(-13.5, -101)) + 1.0)
    who4 = (-19, -115)
    hum4 = math.radians(78)
    if "calm" in VIEWS:
        f, ex = hum_scene()
        shot("grass_4a_before_hum.png", c4, t4, hum4, f, who4, math.radians(85), extra=ex, dens=170)
    if "hum" in VIEWS:
        f, ex = hum_scene()
        f.gust = lambda x, y: .93 + .07 * band(x, y, 0)
        shot("grass_4b_the_hum.png", c4, t4, hum4, f, who4, math.radians(85), extra=ex, dens=170, seeds=160)

    # 5: Kamienne Iglice, farmer na półce
    if "spires" in VIEWS:
        lp = ledge_point(3, 1.72)
        shot("grass_5_spires.png", gz(-70, -46, 4.6), (-92, 18, 20), math.radians(74), base_field(), lp[:2], math.radians(200), who_z=lp[2],
             part=False)

    # 6: Walking Mesa, farmer na wydeptanej drodze
    if "mesa" in VIEWS:
        p = (88.0, -49.0)
        shot("grass_6_walking_mesa.png", gz(95, -60, 3.6), (66, -14, 9), math.radians(80), base_field(), p, math.radians(125))

    # 8: mapa z góry
    if "overview" in VIEWS:
        f = base_field()
        sh = shell(f, 200, .6 if not FAST else 1.5, name="Top")
        for o in list(farmer.children_recursive):
            o.hide_render = True
        mode(False, .12)
        cam.location = (0, -300, 300)
        cam.data.angle = math.radians(64)
        cam.rotation_euler = (Vector((0, -12, 0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(OUT, "grass_8_overview.png")
        bpy.ops.render.render(write_still=True)
        clear([sh])

    # 9: The Hum idzie przez trawę (GIF)
    if "wave" in VIEWS:
        f, ex = hum_scene()
        n = 14 if FAST else 40
        st = {"t": 0.0}

        def gust(x, y):
            u = x * WIND[0] + y * WIND[1] + 5 * (noise(x / 8, y / 8, 15) - .5)
            front = -75 + 115 * st["t"] * 1.7          # czoło porywu i jego koniec
            k = ss(front + 6, front - 4, u) * ss(front - 72, front - 50, u)
            calm = .3 * band(x, y, st["t"] * TAU * 2)
            return calm * (1 - k) + k * (.93 + .07 * band(x, y, st["t"] * TAU * 9))
        f.gust = gust
        rx, ry, sm = scene.render.resolution_x, scene.render.resolution_y, scene.eevee.taa_render_samples
        gr, tmp = shot("wave", c4, t4, hum4, f, who4, math.radians(85), extra=ex, dens=110, seeds=0, rmax=170, keep=True)
        scene.render.resolution_x, scene.render.resolution_y, scene.eevee.taa_render_samples = 720, 405, 12
        fr = os.path.join(OUT, "_grass_frames")
        os.makedirs(fr, exist_ok=True)
        for i in range(n):
            st["t"] = i / n
            gr.update()
            scene.render.filepath = os.path.join(fr, f"f{i:03d}.png")
            bpy.ops.render.render(write_still=True)
        scene.render.resolution_x, scene.render.resolution_y, scene.eevee.taa_render_samples = rx, ry, sm
        ff = shutil.which("ffmpeg")
        if ff:
            subprocess.run([ff, "-y", "-loglevel", "error", "-framerate", "10", "-i", os.path.join(fr, "f%03d.png"), "-vf",
                            "split[a][b];[a]palettegen=max_colors=160[p];[b][p]paletteuse=dither=bayer:bayer_scale=4", os.path.join(OUT, "grass_9_wave.gif")], check=True)
            shutil.rmtree(fr)
        clear(tmp)


main()
