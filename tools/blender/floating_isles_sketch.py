"""Szkic Lewitujących Wysp (etap 1, "Niebo pod Stopami"): bryły + rendery nastroju do akceptacji (to nie są modele do gry).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/floating_isles_sketch.py -- [widoki...]

Widoki: landing, jump, reading, cascade, underside, undercloud, arena, night, overview, gif (bez argumentów wszystkie).
Env SKETCH_FAST=1 = mały podgląd (szybko).
Wynik: art/source/sketches/isles_*.png (+ isles_10_falls.gif), źródło art/source/floating_isles.blend.
Plan: docs/Lewitujace_Wyspy_plan.md. Pomocnicze funkcje (materiały, niebo, render): frost_peaks_sketch.py, forest_props.py.

Co jest w szkicu:
  - mapa 500 x 500 m, wyspy nigdy nie leżą jedna nad drugą; odstępy na drodze 6-11 m (skok z marszu przy grawitacji x0,4),
    duże różnice wysokości pokonuje się wznoszącym prądem,
  - morze chmur, wodospady z lekkim łukiem (niska grawitacja), The Cascade (trzy wyspy, woda z wyższej na niższą),
  - Loftleaf (drzewo, którego korona unosi się i nie dotyka gałęzi), Veilwillow (rośnie z krawędzi w dół), Floatroot,
    Gravity Bulb, Wind Puff, Skystone,
  - Skyjelly, Foldwing (tylko do kadru "czytania nieba"), Skywhale daleko na horyzoncie,
  - Podchmurze: spadła wyspa pod sufitem chmur.
"""
import bpy, bmesh, math, os, random, sys, subprocess, shutil, time
import numpy as np
from mathutils import Vector, Matrix, Quaternion
from mathutils.noise import noise as pnoise, fractal

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import frost_peaks_sketch as pk  # noqa: E402  (czyści scenę; bierzemy materiały, niebo, render)

fp = pk.fp
M, FAST, ROOT, SKETCH_DIR, scene = pk.M, pk.FAST, pk.ROOT, pk.SKETCH_DIR, pk.scene
lerp, smooth, clamp01, const, T, blob, link = pk.lerp, pk.smooth, pk.clamp01, pk.const, pk.T, pk.blob, pk.link
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ALL = ["landing", "jump", "reading", "cascade", "underside", "undercloud", "arena", "night", "overview", "gif"]
VIEWS = [a for a in ARGV if a in ALL] or ALL
CLOUD_Z = -42.0
UNDER_Z = -600.0
UNDER = Vector((0.0, 0.0))
rng = random.Random(11)
ANIM = {}


T0 = time.time()


def log(*a):
    print("[%5.0f s]" % (time.time() - T0), *a, flush=True)


def mixc(a, b, t):
    t = clamp01(t)
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def V2(a, b=None):
    return Vector((a[0], a[1])) if b is None else Vector((a, b))


# ---------------------------------------------------------------- materiały

pk.vc_mat("Isle", rough=0.85, bump=0.55, bump_scale=0.9, glow=(0.25, 0.85, 1.0), glow_day=0.9, glow_night=5.0)
pk.vc_mat("IsleRock", rough=0.85, bump=0.35, bump_scale=2.0, glow=(0.25, 0.85, 1.0), glow_day=0.9, glow_night=5.0)
pk.vc_mat("Blade", rough=0.6, glow=(0.2, 1.0, 0.75), glow_day=0.0, glow_night=0.9)
pk.vc_mat("LoftBark", rough=0.7, bump=0.3, bump_scale=5.0, glow=(1.0, 0.45, 0.75), glow_day=0.1, glow_night=1.2)
pk.vc_mat("LoftLeaf", rough=0.5, glow=(1.0, 0.35, 0.6), glow_day=0.12, glow_night=1.1)
pk.vc_mat("Veil", rough=0.5, glow=(0.3, 1.0, 0.85), glow_day=0.35, glow_night=2.6)
pk.vc_mat("Bladder", rough=0.2, glow=(1.0, 0.72, 0.35), glow_day=0.25, glow_night=2.2)
pk.vc_mat("Lens", rough=0.12, glow=(0.45, 0.75, 1.0), glow_day=0.35, glow_night=2.2)
pk.vc_mat("Sheet", rough=0.3, glow=(1.0, 0.65, 0.3), glow_day=0.25, glow_night=1.4)
pk.vc_mat("ShroomCap", rough=0.4, glow=(0.3, 0.95, 0.9), glow_day=2.2, glow_night=2.2)
pk.vc_mat("Whale", rough=0.9, glow=(0.55, 0.75, 1.0), glow_day=0.25, glow_night=0.5)
pk.emit_mat("Skystone", (0.3, 0.75, 1.0), 2.0, 8.0)
pk.emit_mat("SkyDeep", (0.55, 0.4, 1.0), 1.2, 5.0)
pk.emit_mat("Thread", (0.75, 0.95, 1.0), 4.0, 14.0)
pk.emit_mat("Puff", (1.0, 0.93, 0.75), 1.5, 5.0)
pk.emit_mat("Ring", (1.0, 0.75, 0.3), 4.0, 8.0)
pk.emit_mat("Crack", (1.0, 0.5, 0.2), 4.0, 9.0)
pk.emit_mat("Petal", (1.0, 0.45, 0.6), 5.0, 5.0)


def translucent(name, alpha):
    """Cienka błona: prześwituje to, co za nią."""
    m = M[name]
    b = pk._bsdf(m)
    b.inputs["Alpha"].default_value = alpha
    m.surface_render_method = "BLENDED"


for _n, _a in (("Lens", 0.5), ("Sheet", 0.85), ("Bladder", 0.82), ("Veil", 0.85)):
    translucent(_n, _a)


def soft_mat(name, color, day, night, kind):
    """Świecąca, przezroczysta powierzchnia: woda (smugi w dół), prąd (smugi w górę), mgiełka (miękki brzeg).
    UV: U wzdłuż przepływu 0-1, V w poprzek 0-1."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    mx = nt.nodes.new("ShaderNodeMixShader")
    uv = nt.nodes.new("ShaderNodeUVMap")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(uv.outputs["UV"], sep.inputs[0])
    u, v = sep.outputs["X"], sep.outputs["Y"]
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = {"water": (2.2, 12.0, 1), "draft": (1.2, 9.0, 1), "mist": (2.5, 2.5, 1)}[kind]
    nt.links.new(uv.outputs["UV"], mp.inputs["Vector"])
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.noise_dimensions = "4D"
    nz.inputs["Scale"].default_value = 1.6
    nz.inputs["Detail"].default_value = 4.0
    nt.links.new(mp.outputs["Vector"], nz.inputs["Vector"])
    ANIM.setdefault(kind, []).append((mp.inputs["Location"], nz.inputs["W"]))
    n = nz.outputs["Fac"]
    mul = lambda a, b: pk.math_node(nt, "MULTIPLY", a, b)  # noqa: E731
    cross = pk.math_node(nt, "ABSOLUTE", pk.math_node(nt, "SUBTRACT", v, 0.5))
    side = pk.map_range(nt, cross, 0.28, 0.5, 1.0, 0.0)
    if kind == "water":
        # u góry zwarta tafla, niżej rwie się na smugi i znika
        thr = pk.math_node(nt, "SUBTRACT", pk.map_range(nt, u, 0.0, 1.0, 1.5, 0.25), pk.map_range(nt, n, 0.3, 0.7, 0.75, 0.0))
        a = mul(pk.map_range(nt, thr, 0.0, 0.45, 0.0, 0.9), side)
    elif kind == "draft":
        ends = mul(pk.map_range(nt, u, 0.0, 0.12, 0.0, 1.0), pk.map_range(nt, u, 0.6, 1.0, 1.0, 0.0))
        a = mul(mul(pk.map_range(nt, n, 0.5, 0.72, 0.0, 0.55), ends), 1.0)
    else:
        rad = pk.math_node(nt, "SQRT", pk.math_node(nt, "ADD", mul(pk.math_node(nt, "SUBTRACT", u, 0.5), pk.math_node(nt, "SUBTRACT", u, 0.5)),
                                                    mul(cross, cross)))
        a = mul(pk.map_range(nt, rad, 0.08, 0.48, 0.5, 0.0), pk.map_range(nt, n, 0.3, 0.65, 0.3, 1.0))
    col = pk.mix_col(nt, color, (1, 1, 1), pk.map_range(nt, n, 0.45, 0.7, 0.0, 1.0))
    nt.links.new(pk.sk(col, "Result", True), em.inputs["Color"])
    pk.reg(em.inputs["Strength"], day, night)
    nt.links.new(a, mx.inputs[0])
    nt.links.new(tr.outputs[0], mx.inputs[1])
    nt.links.new(em.outputs[0], mx.inputs[2])
    nt.links.new(mx.outputs[0], out.inputs["Surface"])
    m.surface_render_method = "BLENDED"
    M[name] = m


soft_mat("Water", (0.25, 0.75, 0.95), 1.15, 0.9, "water")
soft_mat("Draft", (0.7, 1.0, 0.85), 1.2, 0.7, "draft")
soft_mat("Mist", (0.9, 0.95, 1.0), 0.9, 0.25, "mist")


def pool_mat():
    m = pk.ice_mat("Pool", (0.08, 0.5, 0.58), rough=0.06, trans=0.0, glow=(0.15, 0.8, 0.85), glow_day=0.12, glow_night=0.7)
    return m


pool_mat()


def cloud_mat(name):
    """Chmury: jasny wierzch, różowo-fioletowe doliny; z oddali zlewają się z horyzontem."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    attr = nt.nodes.new("ShaderNodeVertexColor")
    attr.layer_name = "Col"
    dif = nt.nodes.new("ShaderNodeBsdfDiffuse")
    top = pk.mix_col(nt, (0.42, 0.26, 0.6), (0.95, 0.82, 0.78), attr.outputs["Alpha"])
    nt.links.new(pk.sk(top, "Result", True), dif.inputs["Color"])
    tc = nt.nodes.new("ShaderNodeTexCoord")
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 0.09
    nz.inputs["Detail"].default_value = 5.0
    nt.links.new(tc.outputs["Object"], nz.inputs["Vector"])
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.3
    bump.inputs["Distance"].default_value = 3.0
    nt.links.new(nz.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], dif.inputs["Normal"])
    em = nt.nodes.new("ShaderNodeEmission")       # światło rozproszone w chmurze
    low = pk.mix_col(nt, (0.95, 0.5, 0.62), (1.0, 0.85, 0.82), attr.outputs["Alpha"])
    nt.links.new(pk.sk(low, "Result", True), em.inputs["Color"])
    add = nt.nodes.new("ShaderNodeAddShader")
    nt.links.new(dif.outputs[0], add.inputs[0])
    nt.links.new(em.outputs[0], add.inputs[1])
    fog = nt.nodes.new("ShaderNodeEmission")
    cd = nt.nodes.new("ShaderNodeCameraData")
    mx = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(pk.map_range(nt, cd.outputs["View Distance"], 300.0, 1500.0, 0.0, 1.0), mx.inputs[0])
    nt.links.new(add.outputs[0], mx.inputs[1])
    nt.links.new(fog.outputs[0], mx.inputs[2])
    nt.links.new(mx.outputs[0], out.inputs["Surface"])
    M[name] = m
    return pk.sk(low, "A"), pk.sk(low, "B"), em.inputs["Strength"], fog.inputs["Color"], fog.inputs["Strength"]


FOGS = []


def add_distance_fog():
    """Mgła od odległości kamery w każdym nieprzezroczystym materiale (bez kosztownej mgły objętościowej)."""
    for m in bpy.data.materials:
        if not m.node_tree or m.name in ("CloudSea", "CloudCeil", "Water", "Draft", "Mist", "Haze", "Blizzard", "Spindrift", "Steam"):
            continue
        nt = m.node_tree
        out = next((n for n in nt.nodes if n.type == "OUTPUT_MATERIAL" and n.inputs["Surface"].links), None)
        if out is None or m.surface_render_method == "BLENDED":
            continue
        src = out.inputs["Surface"].links[0].from_socket
        cd = nt.nodes.new("ShaderNodeCameraData")
        em = nt.nodes.new("ShaderNodeEmission")
        mx = nt.nodes.new("ShaderNodeMixShader")
        k = nt.nodes.new("ShaderNodeMath")
        k.operation = "MULTIPLY"
        nt.links.new(pk.map_range(nt, cd.outputs["View Distance"], 50.0, 480.0, 0.0, 1.0), k.inputs[0])
        nt.links.new(k.outputs[0], mx.inputs[0])
        nt.links.new(src, mx.inputs[1])
        nt.links.new(em.outputs[0], mx.inputs[2])
        nt.links.new(mx.outputs[0], out.inputs["Surface"])
        FOGS.append((em.inputs["Color"], k.inputs[1]))


CLOUD = cloud_mat("CloudSea")
CEIL = cloud_mat("CloudCeil")


# ---------------------------------------------------------------- szybkie siatki (numpy)

def mesh_np(name, verts, loops, sizes, cols, mats, matidx=None, smooth_shade=True):
    me = bpy.data.meshes.new(name)
    me.vertices.add(len(verts))
    me.vertices.foreach_set("co", np.asarray(verts, np.float32).ravel())
    me.loops.add(len(loops))
    me.loops.foreach_set("vertex_index", np.asarray(loops, np.int32))
    me.polygons.add(len(sizes))
    start = np.concatenate([[0], np.cumsum(sizes)[:-1]])
    me.polygons.foreach_set("loop_start", start.astype(np.int32))
    if matidx is not None:
        me.polygons.foreach_set("material_index", np.asarray(matidx, np.int32))
    me.polygons.foreach_set("use_smooth", np.full(len(sizes), smooth_shade))
    at = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    at.data.foreach_set("color", np.asarray(cols, np.float32).ravel())
    for n in mats:
        me.materials.append(M[n])
    me.update(calc_edges=True)
    return link(bpy.data.objects.new(name, me))


class Template:
    """Gotowy kształt z Buildera jako tablice: potem powielany tysiące razy w jednej siatce."""

    def __init__(self, build):
        b = fp.Builder([])
        build(b)
        o = b.finish("tmp")
        me = o.data
        me.calc_loop_triangles()
        n = len(me.vertices)
        self.v = np.empty(n * 3, np.float32)
        me.vertices.foreach_get("co", self.v)
        self.v = self.v.reshape(-1, 3)
        nt = len(me.loop_triangles)
        self.t = np.empty(nt * 3, np.int32)
        me.loop_triangles.foreach_get("vertices", self.t)
        self.mi = np.empty(nt, np.int32)
        me.loop_triangles.foreach_get("material_index", self.mi)
        self.c = np.ones((n, 4), np.float32)
        lay = me.color_attributes["Col"]
        lc = np.empty(len(me.loops) * 4, np.float32)
        lay.data.foreach_get("color", lc)
        li = np.empty(len(me.loops), np.int32)
        me.loops.foreach_get("vertex_index", li)
        self.c[li] = lc.reshape(-1, 4)
        self.mats = [m.name for m in me.materials]
        bpy.data.objects.remove(o)
        bpy.data.meshes.remove(me)


def scatter(name, temps, items):
    """items: (indeks szablonu, pozycja, skala, obrót Z, jasność)."""
    if not items:
        return None
    mats = []
    for t in temps:
        for m in t.mats:
            if m not in mats:
                mats.append(m)
    VV, TT, CC, MI = [], [], [], []
    off = 0
    for (k, p, s, a, l) in items:
        t = temps[k]
        ca, sa = math.cos(a) * s, math.sin(a) * s
        v = t.v
        VV.append(np.stack([v[:, 0] * ca - v[:, 1] * sa + p[0], v[:, 0] * sa + v[:, 1] * ca + p[1], v[:, 2] * s + p[2]], 1))
        TT.append(t.t + off)
        c = t.c.copy()
        c[:, :3] *= l
        CC.append(c)
        MI.append(np.array([mats.index(m) for m in t.mats], np.int32)[t.mi])
        off += len(v)
    T_ = np.concatenate(TT)
    return mesh_np(name, np.concatenate(VV), T_, np.full(len(T_) // 3, 3, np.int32), np.concatenate(CC), mats, np.concatenate(MI))


# ---------------------------------------------------------------- wyspy

ISLES = []


class Isle:
    def __init__(self, x, y, z, R, seed, kind="big", hill=0.0, stream=None, hill_at=None, under=False):
        self.c, self.z, self.R, self.seed, self.kind, self.hill = V2(x, y), z, R, seed, kind, hill
        self.stream = Vector(stream).normalized() if stream else None
        self.hill_at = V2(hill_at) if hill_at else V2(0, 0)
        self.under = under
        ISLES.append(self)

    def edge(self, a):
        c, s, q = math.cos(a), math.sin(a), self.seed * 3.17
        w = 0.3 if self.kind in ("big", "arena") else 0.22
        if self.kind == "arena":
            w = 0.12
        return self.R * (0.93 + w * pnoise((c * 1.3 + q, s * 1.3, q)) + 0.07 * pnoise((c * 4.0, s * 4.0 + q, 2.0)))

    def top(self, x, y):
        d = V2(x, y) - self.c
        e = self.edge(math.atan2(d.y, d.x))
        q = d.length / e
        n = fractal((x * 0.06, y * 0.06, self.seed * 1.3), 0.8, 2.0, 4)
        amp = {"big": 1.3, "arena": 0.45, "mid": 0.7}.get(self.kind, 0.16)
        h = amp * n
        if self.hill:
            dh = (d - self.hill_at).length / (self.R * 0.55)
            hh = self.hill * max(0.0, 1.0 - dh * dh) ** 1.5 * (0.85 + 0.5 * n)
            h += hh
        if self.stream is not None:
            along = d.dot(self.stream)
            side = abs(d.x * self.stream.y - d.y * self.stream.x)
            ds = side if along > 0 else d.length
            bend = 2.0 * math.sin(along * 0.16 + self.seed)
            ds = abs(d.x * self.stream.y - d.y * self.stream.x - bend * smooth(4, 12, along) * (1 - smooth(0.6, 0.9, q))) if along > 0 else d.length
            pond = smooth(7.5, 10.0, d.length)
            chan = smooth(1.5, 3.6, ds)
            k = min(pond, chan)
            h = lerp(-0.85, h * smooth(3.0, 14.0, min(ds + 2.0, d.length)), k)
        h -= (0.035 * self.R + 0.25) * smooth(0.84, 1.0, q) ** 1.5
        return self.z + h

    def inside(self, x, y, margin=0.0):
        d = V2(x, y) - self.c
        return d.length < self.edge(math.atan2(d.y, d.x)) - margin

    def wet(self, x, y):
        if self.stream is None:
            return False
        return self.top(x, y) < self.z - 0.42 and self.inside(x, y, self.R * 0.16)

    def build(self):
        big = self.kind in ("big", "arena")
        nv = 220 if big else (110 if self.kind == "mid" else 56)
        nt = 70 if big else (30 if self.kind == "mid" else 12)
        nb = 60 if big else (36 if self.kind == "mid" else 20)
        if FAST:
            nv, nt, nb = nv // 2, nt // 2, nb // 2
        R, sd = self.R, self.seed
        depth = R * (0.95 if big else (1.15 if self.kind == "mid" else 1.35)) * (0.85 + 0.3 * random.Random(sd).random())
        ax = V2(random.Random(sd + 1).uniform(-0.22, 0.22), random.Random(sd + 2).uniform(-0.22, 0.22)) * R
        verts, cols = [], []
        crumble = self.kind == "crumble"
        for i in range(nt + 1):
            q = (i / nt) ** 0.85
            for j in range(nv):
                a = j / nv * math.tau
                e = self.edge(a)
                x, y = self.c.x + math.cos(a) * e * q, self.c.y + math.sin(a) * e * q
                z = self.top(x, y)
                verts.append((x, y, z))
                n = fractal((x * 0.05, y * 0.05, sd + 9.0), 0.8, 2.0, 3)
                n2 = pnoise((x * 0.45, y * 0.45, 3.0))
                if crumble:
                    c = mixc((0.5, 0.44, 0.56), (0.34, 0.28, 0.42), 0.5 + n2)
                elif self.under:
                    c = mixc((0.1, 0.2, 0.24), (0.16, 0.34, 0.22), 0.5 + n + 0.4 * n2)
                else:
                    c = mixc((0.04, 0.32, 0.27), (0.2, 0.52, 0.2), 0.5 + 1.3 * n + 0.25 * n2)
                    c = mixc(c, (0.78, 0.62, 0.56), 0.55 * smooth(0.32, 0.6, pnoise((x * 0.09, y * 0.09, sd + 30.0))))
                    c = mixc(c, (0.62, 0.9, 0.5), 0.75 * smooth(0.8, 0.96, q))        # jasny brzeg: skok bezpieczny
                    if self.stream is not None:
                        c = mixc(c, (0.36, 0.33, 0.4), smooth(-0.3, -0.7, z - self.z) * (1 - smooth(0.9, 1.0, q)))
                cols.append((*c, 0.0))
        for i in range(1, nb + 1):
            s = i / nb
            for j in range(nv):
                a = j / nv * math.tau
                e = self.edge(a)
                ca, sa = math.cos(a), math.sin(a)
                rid = 1.0 - abs(pnoise((ca * 3.1 + sd, sa * 3.1, s * 1.2))) * 2.0
                rid2 = pnoise((ca * 9.0, sa * 9.0 + sd, s * 4.0))
                rf = (1.0 - s) ** 0.72 * (1.0 + (0.16 * rid - 0.1 + 0.09 * rid2) * smooth(0.02, 0.2, s))
                rf = max(rf, 0.0)
                x = self.c.x + ca * e * rf + ax.x * s
                y = self.c.y + sa * e * rf + ax.y * s
                zt = self.top(self.c.x + ca * e * 0.999, self.c.y + sa * e * 0.999)
                dz = depth * s ** 0.92
                stp = depth / 7.0
                f = dz / stp
                dz = lerp(dz, (math.floor(f) + smooth(0.15, 0.85, f % 1.0)) * stp, 0.8)
                spk = max(0.0, pnoise((x * 0.11, y * 0.11, sd + 5.0)) - 0.05) * depth * 0.75 * smooth(0.12, 0.5, s)
                z = zt - dz - spk
                verts.append((x, y, z))
                band = 0.5 + 0.5 * math.sin(z * (5.0 / max(stp, 1.0)) + 3 * rid2)
                c = mixc((0.44, 0.26, 0.46), (0.11, 0.08, 0.25), 0.75 * band ** 2 + 0.4 * s + 0.5 * rid2)
                if self.under:
                    c = tuple(v * 0.45 for v in c)
                c = mixc((0.3, 0.42, 0.3), c, smooth(0.0, 0.1, s))
                vein = 1.0 - smooth(0.0, 0.05, abs(fractal((x * 0.09, y * 0.09, z * 0.09 + sd), 0.8, 2.0, 2)))
                vein *= smooth(0.12, 0.3, s) * smooth(-0.1, 0.25, pnoise((x * 0.05, y * 0.05, z * 0.05)))
                cols.append((*mixc(c, (0.35, 0.7, 0.95), 0.6 * vein), 0.75 * vein))
        rows = nt + nb
        i, j = np.meshgrid(np.arange(rows), np.arange(nv), indexing="ij")
        j2 = (j + 1) % nv
        F_ = np.stack([i * nv + j, (i + 1) * nv + j, (i + 1) * nv + j2, i * nv + j2], -1).reshape(-1, 4)
        mesh_np("Isle_%s_%d" % (self.kind, len(bpy.data.objects)), verts, F_.ravel(), np.full(len(F_), 4, np.int32), cols, ["Isle"])


def layout():
    """Duże i średnie wyspy ręcznie (szkic), kamienie między nimi z reguły zasięgu skoku."""
    I = {}
    I["pad"] = Isle(0, -190, 20, 34, 1, hill=5, hill_at=(-17, -8))
    I["a"] = Isle(-82, -128, 30, 35, 2, hill=9, hill_at=(-6, 8))
    I["b"] = Isle(84, -132, 14, 31, 3, hill=5, hill_at=(8, -8))
    I["c1"] = Isle(-78, 98, 88, 36, 4, hill=12, hill_at=(-16, 14), stream=(0.82, -0.57))
    I["c2"] = Isle(4, 42, 56, 31, 5, hill=3, hill_at=(-14, 10), stream=(0.85, -0.5))
    I["c3"] = Isle(78, -2, 27, 30, 6, hill=3, hill_at=(6, 14), stream=(0.75, -0.66))
    I["w"] = Isle(-178, -20, 46, 40, 7, hill=13, hill_at=(-8, 4))
    I["arena"] = Isle(160, 130, 58, 28, 8, kind="arena")
    for k, (x, y, z, R) in {"m1": (-40, -66, 34, 17), "m2": (30, -82, 24, 15), "m3": (-118, 34, 60, 18), "m4": (175, -70, 24, 19),
                            "m5": (168, 22, 40, 18), "m6": (62, 98, 60, 17), "m7": (18, 160, 70, 20), "m8": (-190, 120, 72, 18),
                            "m9": (-150, 200, 80, 16), "m10": (190, 205, 66, 15), "m11": (-165, -185, 24, 17),
                            "m12": (180, -190, 10, 18)}.items():
        I[k] = Isle(x, y, z, R, 20 + len(I), kind="mid", hill=R * 0.14)
    links = [("pad", "a"), ("pad", "b"), ("a", "m1"), ("m1", "m2"), ("m2", "b"), ("m1", "c2"), ("a", "w"), ("w", "m3"), ("m3", "c1"),
             ("b", "m4"), ("m4", "m5"), ("c3", "m5"), ("m5", "arena"), ("c2", "m6"), ("m6", "arena"), ("m6", "m7"), ("m7", "c1"),
             ("w", "m8"), ("m8", "c1"), ("m8", "m9"), ("arena", "m10"), ("a", "m11"), ("b", "m12"), ("m4", "m12"), ("m2", "c3")]
    r = random.Random(5)
    drafts, gaps = [], []
    for (p, q) in links:
        A, B = I[p], I[q]
        d = B.c - A.c
        u = d.normalized()
        side = V2(-u.y, u.x)
        s0 = A.edge(math.atan2(u.y, u.x))
        s1 = d.length - B.edge(math.atan2(-u.y, -u.x))
        free = s1 - s0
        n = max(0, round((free - 8.5) / 17.0))
        # n kamieni o promieniu rs i n+1 równych odstępów
        rs = 4.2
        gap = (free - n * 2 * rs) / (n + 1)
        while gap > 11.0:
            n += 1
            gap = (free - n * 2 * rs) / (n + 1)
        rise = abs(B.z - A.z)
        if rise > (n + 1) * 2.4:
            lowI, up = (A, u) if A.z < B.z else (B, -u)
            sg = -0.78 if lowI is I["pad"] else 0.78
            up = Vector((up.x * 0.62 + up.y * sg, up.y * 0.62 - up.x * sg))   # prąd obok drogi po kamieniach
            e = lowI.edge(math.atan2(up.y, up.x))
            drafts.append((lowI.c + up * (e + 5.0), lowI.z - 4.0, max(A.z, B.z) + 5.0))
        s = s0
        prev = (s0, 0.0)
        for k in range(n):
            s = s0 + gap * (k + 1) + rs * (2 * k + 1)
            lat = r.uniform(-1.8, 1.8)
            t = (k + 1) / (n + 1)
            c = A.c + u * s + side * lat
            for q_ in ISLES:
                near_ = (c - q_.c).length - (rs + q_.R) - 2.5
                if near_ < 0:
                    c = c - (c - q_.c).normalized() * near_
            crumble = k % 3 == 1
            o = Isle(c.x, c.y, lerp(A.z, B.z, t) - 0.6 + r.uniform(-0.5, 0.5), rs * r.uniform(0.95, 1.12), 60 + len(ISLES),
                     kind="crumble" if crumble else "stone", hill=0.3)
            I["%s-%s-%d" % (p, q, k)] = o
        gaps.append(gap)
    # wyspy wokół areny
    for k in range(5):
        a = k / 5 * math.tau + 0.55
        Isle(160 + math.cos(a) * 42, 130 + math.sin(a) * 42, 60 + (k % 2) * 2.5, 5.2, 200 + k, kind="stone", hill=0.3)
    # nigdy jedna nad drugą
    bad = 0
    for i, A in enumerate(ISLES):
        for B in ISLES[i + 1:]:
            if (A.c - B.c).length < A.R * 0.93 + B.R * 0.93:
                bad += 1
                log("OVERLAP", A.kind, tuple(A.c), B.kind, tuple(B.c))
    walk = sum(math.pi * (o.R * 0.93) ** 2 for o in ISLES)
    log("isles", len(ISLES), "gaps %.1f-%.1f m" % (min(gaps), max(gaps)), "overlaps", bad, "walkable %d%%" % (100 * walk / 250000), "drafts", len(drafts))
    return I, drafts


# ---------------------------------------------------------------- rośliny i obiekty

def tuft(seed, blades, h, pal):
    r = random.Random(seed)

    def build(b):
        for _ in range(blades):
            a = r.uniform(0, math.tau)
            d = Vector((math.cos(a), math.sin(a), 0))
            L = h * r.uniform(0.6, 1.2)
            o = d * r.uniform(0, 0.22)
            w = r.uniform(0.03, 0.055)
            lean = r.uniform(0.2, 0.75)
            side = Vector((-d.y, d.x, 0))
            c0, c1 = pal
            pk.ribbon(b, lambda u, o=o, d=d, L=L, lean=lean: o + d * (lean * L * u ** 2) + Vector((0, 0, L * (u - 0.25 * lean * u * u))),
                      lambda u, w=w: w * (1 - u ** 2) + 0.004, side, 3, "Blade", lambda u, v, p: (*mixc(c0, c1, u), u ** 3))
    return Template(build)


def flower(seed):
    """Wstęga zwinięta w lejek na cienkiej łodydze (bez twarzy i bez ziemskich płatków)."""
    r = random.Random(seed)
    hue = [(0.95, 0.5, 0.65), (0.98, 0.75, 0.45), (0.7, 0.6, 1.0)][seed % 3]

    def build(b):
        h = r.uniform(0.45, 0.8)
        top = Vector((0.1, 0, h))
        fp.tube(b, [Vector((0, 0, 0)), Vector((0.02, 0, h * 0.5)), top], [0.015, 0.012, 0.01], "Blade", 5, const((0.2, 0.45, 0.35)))

        def spiral(u, v):
            a = u * 9.0
            rr = 0.02 + 0.15 * u
            return top + Vector((math.cos(a) * rr, math.sin(a) * rr, 0.03 + 0.12 * u + (v - 0.5) * 0.09 * (0.4 + u)))
        b.grid(spiral, 22, 1, "Blade", color=lambda u, v, p: (*mixc(hue, (1, 0.95, 0.85), v), 0.4 + 0.6 * v))
    return Template(build)


def rock_tmp(seed):
    def build(b):
        pk.superblob(b, "IsleRock", T((0, 0, 0.2)), 1.0, 0.8, 0.6, 0.7,
                     lambda u, v, p: (*(mixc((0.5, 0.42, 0.55), (0.3, 0.24, 0.42), 0.5 + pnoise(p * 2.0)) if u < 0.8 else (0.3, 0.52, 0.38)), 0.0),
                     12, 18, 0.45, seed * 1.7)
    return Template(build)


def crystal_tmp(seed, down=False):
    """Skystone: pęk rozszczepionych graniastosłupów unoszących się tuż nad gniazdem."""
    r = random.Random(seed)

    def build(b):
        for k in range(7):
            a, tl = r.uniform(0, math.tau), r.uniform(0.05, 0.6)
            d = Vector((math.cos(a) * tl, math.sin(a) * tl, -1 if down else 1)).normalized()
            L, w = r.uniform(0.5, 1.5), r.uniform(0.09, 0.2)
            o = d * r.uniform(0.0, 0.35)
            fr = fp.frame(d)
            prof = [(0.0, 0.0), (w, 0.2 * L), (w * 0.8, 0.75 * L), (0.0, L)]
            mt = Matrix.Translation(o) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
            fp.lathe(b, prof, "Skystone" if k % 3 else "SkyDeep", mt, 5, const((1, 1, 1)))
    return Template(build)


def loftleaf(b, p, h, seed):
    """Loftleaf: kręty pień z ramionami, a nad nimi korona z dużych liści-płytek, które wiszą same (nie dotykają gałęzi)."""
    r = random.Random(seed)
    bark = lambda u, v, q: (*mixc((0.42, 0.3, 0.42), (0.66, 0.52, 0.56), 0.5 + pnoise(q * 1.6)), smooth(0.75, 1.0, u))  # noqa: E731
    bend = Vector((r.uniform(-0.2, 0.2), r.uniform(-0.2, 0.2), 0)) * h
    pts = [p + Vector((math.sin(t * 5 + seed) * 0.05 * h * t, math.cos(t * 4 + seed) * 0.05 * h * t, t * h * 0.62)) + bend * t * t
           for t in (0, 0.15, 0.35, 0.55, 0.75, 1.0)]
    pts[0] -= Vector((0, 0, 0.6))
    R0 = 0.045 * h
    fp.tube(b, pts, [R0 * 1.7, R0 * 1.1, R0 * 0.9, R0 * 0.75, R0 * 0.6, R0 * 0.45], "LoftBark", 12, bark, wobble=0.25, seed=seed)
    for k in range(5):          # korzenie
        a = k / 5 * math.tau + r.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        fp.tube(b, [p + Vector((0, 0, 0.12 * h)), p + d * R0 * 2.4 + Vector((0, 0, 0.03 * h)), p + d * R0 * 5 - Vector((0, 0, 0.35))],
                [R0 * 0.7, R0 * 0.55, R0 * 0.15], "LoftBark", 8, bark)
    top = pts[-1]
    tips = []
    na = 6
    for k in range(na):
        a = k / na * math.tau + r.uniform(-0.25, 0.25)
        d = Vector((math.cos(a), math.sin(a), 0))
        L = h * r.uniform(0.2, 0.3)
        e = top + d * L + Vector((0, 0, h * r.uniform(0.07, 0.16)))
        fp.tube(b, [top - Vector((0, 0, h * 0.06 * (k % 3))), top + d * L * 0.55 - Vector((0, 0, 0.01 * h)), e], [R0 * 0.5, R0 * 0.32, R0 * 0.1],
                "LoftBark", 8, bark)
        tips.append(e)
    c0 = top + Vector((0, 0, h * 0.2))
    pal = [((0.62, 0.16, 0.4), (1.0, 0.5, 0.6)), ((0.75, 0.25, 0.38), (1.0, 0.68, 0.56)), ((0.5, 0.18, 0.5), (0.9, 0.48, 0.72))][seed % 3]
    for layer in range(4):      # warstwy liści: coraz mniejsze ku górze, z wyraźną szczeliną nad gałęziami
        rr = h * (0.36, 0.33, 0.25, 0.13)[layer]
        zc = c0.z + h * 0.085 * layer
        cnt = (15, 13, 9, 4)[layer]
        for k in range(cnt):
            a = (k + 0.5 * layer + r.uniform(-0.2, 0.2)) / cnt * math.tau
            d = Vector((math.cos(a), math.sin(a), 0))
            s = h * r.uniform(0.11, 0.16)
            o = Vector((c0.x, c0.y, zc)) + d * rr * r.uniform(0.55, 1.0) + Vector((0, 0, r.uniform(-0.02, 0.02) * h - 0.05 * h * (1 - layer / 3)))
            q = Matrix.Translation(o) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(r.uniform(0.15, 0.5), 4, "Y")

            def leaf(u, v, s=s):
                w = math.sin(math.pi * min(1.0, u * 0.94 + 0.06)) ** 0.7 * 0.62
                y = (v - 0.5) * 2
                return Vector(((u - 0.5) * 2 * s, y * w * s, s * (0.22 * y * y * w - 0.3 * (u - 0.4) ** 2 + 0.04 * math.sin(u * 16) * abs(y))))

            def lc(u, v, q_, pal=pal):
                vein = 1 - smooth(0.0, 0.12, abs(v - 0.5)) * 0.8
                return (*mixc(pal[0], pal[1], 0.75 * abs(v - 0.5) * 2 + 0.3 * u), 0.35 * vein + 0.6 * smooth(0.8, 1, abs(v - 0.5) * 2))
            b.grid(leaf, 9, 8, "LoftLeaf", q, lc)


def veilwillow(b, seed):
    """Veilwillow: pień wychodzi za krawędź i rośnie w dół, z gałęzi zwisają świecące zasłony."""
    r = random.Random(seed)
    d = Vector((1, 0, 0))       # szablon: krawędź wyspy 2 m dalej w stronę +X
    e, s = 20.0, 1.0
    p0 = Vector((0, 0, -0.3))
    pts = [p0, p0 + d * 1.5 * s + Vector((0, 0, 1.4 * s)), p0 + d * (e * 0.1 + 2.5 * s) + Vector((0, 0, 0.9 * s)),
           p0 + d * (e * 0.1 + 4.0 * s) - Vector((0, 0, 2.2 * s)), p0 + d * (e * 0.1 + 4.2 * s) - Vector((0, 0, 6.0 * s))]
    bark = lambda u, v, q: (*mixc((0.34, 0.36, 0.42), (0.62, 0.62, 0.6), 0.5 + pnoise(q * 2)), 0.0)  # noqa: E731
    fp.tube(b, pts, [0.42 * s, 0.3 * s, 0.22 * s, 0.14 * s, 0.03 * s], "LoftBark", 10, bark, wobble=0.3, seed=seed)
    for k in range(46):
        t = r.uniform(0.35, 1.0) * (len(pts) - 1.001)
        i = int(t)
        o = pts[i].lerp(pts[i + 1], t - i)
        aa = r.uniform(0, math.tau)
        dd = (Vector((math.cos(aa), math.sin(aa), 0)) + d * 0.5) * r.uniform(0.2, 1.1) * s
        L = r.uniform(2.5, 7.0) * s
        w = r.uniform(0.2, 0.42) * s
        m = o + dd + Vector((0, 0, 0.25 * s))
        fp.tube(b, [o, o.lerp(m, 0.6) + Vector((0, 0, 0.25 * s)), m], [0.06 * s, 0.04 * s, 0.015 * s], "LoftBark", 5, bark)
        sw = Vector((math.cos(aa + 1.3), math.sin(aa + 1.3), 0))
        pk.ribbon(b, lambda u, m=m, L=L, sw=sw, k=k: m - Vector((0, 0, L * u)) + sw * 0.2 * s * math.sin(u * 5 + k),
                  lambda u, w=w: w * (0.5 + 0.5 * math.sin(u * 22) ** 2) * (1 - 0.6 * u), sw, 16, "Veil",
                  lambda u, v, p_: (*mixc((0.12, 0.42, 0.4), (0.5, 0.95, 0.8), u), 0.15 + 0.85 * u))


def floatroot(b, p, s, seed):
    r = random.Random(seed)
    for k in range(3):
        a = k * 2.1
        fp.tube(b, [p + Vector((math.cos(a) * 0.3 * s, math.sin(a) * 0.3 * s, -0.2)), p + Vector((math.cos(a + 1.5) * 0.14 * s, math.sin(a + 1.5) * 0.14 * s, 0.7 * s)),
                    p + Vector((math.cos(a + 3) * 0.14 * s, math.sin(a + 3) * 0.14 * s, 1.4 * s)), p + Vector((0, 0, 2.0 * s))],
                [0.1 * s, 0.07 * s, 0.06 * s, 0.03 * s], "LoftBark", 7, const((0.35, 0.42, 0.36)))
    for k in range(9):
        a = k * 2.4
        o = p + Vector((math.cos(a) * 0.75 * s * r.uniform(0.2, 1), math.sin(a) * 0.75 * s * r.uniform(0.2, 1), s * r.uniform(2.4, 3.9)))
        rr = s * r.uniform(0.28, 0.5)
        fp.tube(b, [p + Vector((0, 0, 1.9 * s)), (p + Vector((0, 0, 2.1 * s))).lerp(o, 0.5), o - Vector((0, 0, rr))], [0.025 * s, 0.018 * s, 0.015 * s], "LoftBark", 4,
                const((0.4, 0.5, 0.4)))
        fp.lathe(b, [(0.0, -rr * 1.15), (rr * 0.5, -rr * 0.8), (rr * 0.95, -0.1 * rr), (rr * 0.9, rr * 0.45), (rr * 0.5, rr * 0.85), (0.0, rr)], "Bladder",
                 T(o), 14, lambda u, v, q: (*mixc((0.95, 0.5, 0.3), (1.0, 0.85, 0.6), u), 0.9 - 0.7 * u if math.sin(v * 44) < 0.8 else 1.0))


def gravity_bulb(b, p, s):
    blob(b, p + Vector((0, 0, 1.2 * s)), 0.28 * s, "SkyDeep", const((1, 1, 1)), 12)
    for lay, (rr, n) in enumerate(((0.55, 5), (0.85, 7), (1.2, 9))):
        for k in range(n):
            a = (k + lay * 0.5) / n * math.tau
            mt = T(p + Vector((0, 0, 1.2 * s))) @ Matrix.Rotation(a, 4, "Z")

            def scale_(u, v, rr=rr, n=n):
                th = (v - 0.5) * math.tau / n * 0.72
                ph = lerp(-0.95, 1.05, u)
                w = math.sin(math.pi * clamp01(u * 0.96 + 0.02)) ** 0.5
                R_ = rr * s * (1 + 0.12 * ph)
                return Vector((math.cos(th * w) * math.cos(ph) * R_, math.sin(th * w) * math.cos(ph) * R_, math.sin(ph) * R_ * 1.15))
            b.grid(scale_, 8, 5, "Veil", mt, lambda u, v, q, lay=lay: (*mixc((0.32, 0.22, 0.55), (0.75, 0.55, 0.9), u), 0.1 + 0.3 * abs(v - 0.5)))
    fp.tube(b, [p - Vector((0, 0, 0.3)), p + Vector((0, 0, 0.35 * s))], [0.3 * s, 0.05 * s], "LoftBark", 8, const((0.35, 0.3, 0.42)))


def skyjelly(b, p, s, seed):
    """Stos cienkich soczewek na wspólnej świecącej nici; największa na górze."""
    r = random.Random(seed)
    ax = lambda t: p + Vector((0.16 * s * math.sin(t * 2.3 + seed), 0.16 * s * math.cos(t * 1.9 + seed), -t * s))  # noqa: E731
    fp.tube(b, [ax(t * 0.4) for t in range(11)], [0.035 * s] * 10 + [0.0], "Thread", 6, const((1, 1, 1)))
    for k, rr in enumerate((1.25, 1.0, 0.78, 0.58, 0.42, 0.28)):
        o = ax(k * 0.42)
        th = 0.2 * rr
        prof = [(0.05, th), (rr * 0.45, th * 0.8), (rr * 0.85, th * 0.15), (rr, -th * 0.35), (rr * 0.8, -th * 0.3), (rr * 0.4, 0.0), (0.05, th * 0.2)]
        tilt = Matrix.Rotation(r.uniform(-0.16, 0.16), 4, "X") @ Matrix.Rotation(r.uniform(-0.16, 0.16), 4, "Y")
        warm = k == 0

        def jc(u, v, q, warm=warm):
            rad = 0.5 + 0.5 * math.sin(v * math.tau * 18)
            return (*mixc((0.45, 0.65, 1.0), (1.0, 0.85, 0.6) if warm else (0.8, 0.6, 1.0), u if u < 0.5 else 1 - u), 0.15 + 0.5 * rad * u + (0.35 if 0.4 < u < 0.65 else 0))
        fp.lathe(b, [(x * s, z * s) for (x, z) in prof], "Lens", T(o) @ tilt, 40, jc)
    blob(b, ax(4.0), 0.13 * s, "Petal", const((1, 1, 1)), 10)


def foldwing(b, a, c, h):
    """Foldwing: płaska błona rozpięta między wyspami jak sieć, z wyraźnymi zagięciami."""
    d = (c - a)
    side = Vector((-d.y, d.x, 0)).normalized()

    def sheet(u, v):
        z = (v - 0.5) * h * (0.55 + 0.45 * abs(2 * u - 1))
        fold = 0.35 * abs(((u * 6) % 1.0) - 0.5) + 0.3 * abs(((v * 3) % 1.0) - 0.5)
        return a + d * u + Vector((0, 0, z - 0.5 * math.sin(u * math.pi))) + side * fold

    def col(u, v, p):
        fu, fv = abs(((u * 6) % 1.0) - 0.5), abs(((v * 3) % 1.0) - 0.5)
        line = max(1 - smooth(0, 0.07, fu), 1 - smooth(0, 0.07, fv), 1 - smooth(0.42, 0.5, fu) * -1 - 1)
        return (*mixc((0.75, 0.8, 0.9), (1.0, 0.7, 0.4), line), 0.08 + 0.92 * line)
    b.grid(sheet, 72, 36, "Sheet", color=col)
    m = sheet(0.5, 0.5)
    blob(b, m, 0.16, "Ring", const((1, 1, 1)), 10)
    for (u, v) in ((0, 0), (0, 1), (1, 0), (1, 1)):
        q = sheet(u, v)
        e = q + (q - m).normalized() * 1.0 - Vector((0, 0, 0.3))
        fp.tube(b, [q, e], [0.07, 0.02], "LoftBark", 6, const((0.7, 0.6, 0.55)))


def whale(b, c, s, yaw):
    """Skywhale w oddali: długi kadłub, sześć par żagli-płetw i wlokące się włókna."""
    mt = T(c) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Scale(s, 4)
    prof = lambda u: 0.5 * math.sin(math.pi * u ** 0.62) ** 0.8  # noqa: E731
    path = lambda u: Vector(((u - 0.4) * 6.0, 0, 0.28 * math.sin(u * 4.2)))  # noqa: E731

    def body(u, v):
        a = v * math.tau
        return path(u) + Vector((0, math.cos(a) * prof(u) * 1.25, math.sin(a) * prof(u) * (0.7 if math.sin(a) < 0 else 0.9)))
    b.grid(body, 40, 28, "Whale", mt, lambda u, v, p: (0.42, 0.5, 0.74, 1.0) if v < 0.5 else (0.66, 0.66, 0.84, 1.0))
    for k in range(6):
        u0 = 0.2 + k * 0.1
        L = (1.5, 2.3, 2.1, 1.6, 1.1, 0.7)[k]
        for sg in (-1, 1):
            def fin(u, v, u0=u0, L=L, sg=sg, k=k):
                o = path(u0 + 0.07 * (v - 0.5) * (1 - 0.5 * u))
                return o + Vector((-0.8 * u * u * L * 0.5, sg * (prof(u0) * 1.1 + u * L), 0.5 * math.sin(u * 2.4 + k * 0.7) * L * 0.5))
            b.grid(fin, 12, 4, "Whale", mt, const((0.52, 0.55, 0.8), 1.0))
    for k in range(5):
        y = (k - 2) * 0.12
        fp.tube(b, [mt @ (path(1.0) + Vector((t * 0.7, y * (1 + t * 0.6), 0.16 * math.sin(t * 1.7 + k)))) for t in range(6)], [0.03 * s] * 5 + [0], "Whale", 5,
                const((0.6, 0.65, 0.9), 1.0))


WATERS = []


def waterfall(isle, width, target=None, drop=60.0):
    """Woda wylatuje z krawędzi lekkim łukiem (niska grawitacja) i rwie się w mgłę."""
    d = isle.stream
    a = math.atan2(d.y, d.x)
    e = isle.edge(a)
    p = isle.c + d * (e - 0.4)
    z = isle.z - 0.62
    o = Vector((p.x, p.y, z))
    f = Vector((d.x, d.y, 0))
    side = Vector((-d.y, d.x, 0))
    if target is not None:
        hor = (target - V2(o)).length
        drop = z - target_z(target) + 0.3
        f = Vector(((target - V2(o)).normalized().x, (target - V2(o)).normalized().y, 0))
    else:
        hor = 13.0
    b = fp.Builder([])
    for layer in range(3):
        def sheet(u, v, layer=layer):
            t = u
            w = width * (1 + 0.9 * u) * (1 - 0.18 * layer)
            q = o + f * (hor * t + layer * 0.5 * u - 2.2 * (1 - smooth(0, 0.06, u))) - Vector((0, 0, drop * t * t))
            q += side * ((v - 0.5) * w) + f * 0.5 * u * math.sin(v * 9 + layer * 2 + u * 7)
            return q
        b.grid(sheet, 48, 14, "Water")
    b.finish("Waterfall")
    WATERS.append(isle)
    return o, f, hor, drop


def target_z(t):
    for i in ISLES:
        if i.inside(t.x, t.y):
            return i.top(t.x, t.y)
    return CLOUD_Z


def pools():
    b = fp.Builder([])
    for i in ISLES:
        if i.stream is None:
            continue
        a = math.atan2(i.stream.y, i.stream.x)
        e = i.edge(a)
        z = i.z - 0.45
        fp.lathe(b, [(0.0, 0.0), (9.2, 0.0)], "Pool", T((i.c.x, i.c.y, z)), 40, const((1, 1, 1)))
        side = V2(-i.stream.y, i.stream.x)

        def chan(u, v, i=i, e=e, side=side):
            al = 6 + (e - 6.2) * u
            bend = -2.0 * math.sin(al * 0.16 + i.seed) * smooth(4, 12, al) * (1 - smooth(0.6, 0.9, al / e))
            p = i.c + i.stream * al + side * (bend + (v - 0.5) * 5.2)
            return Vector((p.x, p.y, z - 0.18 * smooth(0.9, 1.0, u)))
        b.grid(chan, 30, 4, "Pool")
    b.finish("Pools")


def mist_cards(items, name="MistCards"):
    """Miękkie kłęby: płaty zwrócone do kamery (ustawiane w aim())."""
    out = []
    for (p, s) in items:
        bm = bmesh.new()
        uvl = bm.loops.layers.uv.new("UVMap")
        vs = [bm.verts.new(q) for q in ((-1, -1, 0), (1, -1, 0), (1, 1, 0), (-1, 1, 0))]
        f = bm.faces.new(vs)
        for lp, uv in zip(f.loops, ((0, 0), (1, 0), (1, 1), (0, 1))):
            lp[uvl].uv = uv
        o = pk.mesh_from_bm(name, bm, M["Mist"])
        o.location = p
        o.scale = (s, s, s)
        o.visible_shadow = False
        out.append(o)
    return out


def updraft(p, z0, z1, seed, R=3.2):
    b = fp.Builder([])
    r = random.Random(seed)
    for layer in range(2):
        rr = R * (1 - 0.35 * layer)
        b.grid(lambda u, v, rr=rr: Vector((p.x + math.cos(v * math.tau + u * 2.2) * rr * (0.75 + 0.5 * u), p.y + math.sin(v * math.tau + u * 2.2) * rr * (0.75 + 0.5 * u), lerp(z0, z1, u))),
               20, 30, "Draft")
    b.finish("Updraft")
    items = []
    for k in range(40):
        t = r.random()
        a = r.uniform(0, math.tau)
        d = R * r.uniform(0.2, 1.1)
        items.append((k % 2, (p.x + math.cos(a) * d, p.y + math.sin(a) * d, lerp(z0, z1, t)), r.uniform(0.5, 1.2), a, 1.0))
    return items


def puff_tmp(seed):
    r = random.Random(seed)

    def build(b):
        blob(b, Vector((0, 0, 0)), 0.045, "Puff", const((1, 1, 1)), 6)
        for _ in range(16):
            d = Vector((r.gauss(0, 1), r.gauss(0, 1), r.gauss(0, 1))).normalized()
            sd = d.orthogonal().normalized()
            pk.ribbon(b, lambda u, d=d: d * 0.24 * u, lambda u: 0.012, sd, 1, "Puff", const((1, 1, 1)))
    return Template(build)


def pad(isle):
    z = isle.top(isle.c.x, isle.c.y)
    b = fp.Builder([])
    fp.lathe(b, [(0.0, 0.0), (4.6, 0.0), (4.6, 0.3), (4.2, 0.42), (0.0, 0.42)], "PadMetal", T((isle.c.x, isle.c.y, z - 0.05)), 40, const((1, 1, 1)))
    for k in range(12):
        a = k / 12 * math.tau
        blob(b, Vector((isle.c.x + math.cos(a) * 4.35, isle.c.y + math.sin(a) * 4.35, z + 0.4)), 0.1, "PadLight", const((1, 1, 1)), 6)
    b.finish("Pad")


# ---------------------------------------------------------------- chmury

def bumps(n, size, half, seed, amp):
    """Wysokość z tysięcy nakładających się kopuł: kłębiaste wierzchy."""
    r = np.random.default_rng(seed)
    h = np.zeros((n, n), np.float32)
    st = 2 * half / (n - 1)
    for (cnt, r0, r1) in size:
        for _ in range(cnt):
            cx, cy = r.uniform(-half, half, 2)
            R = r.uniform(r0, r1)
            i0, i1 = max(0, int((cx - R + half) / st)), min(n, int((cx + R + half) / st) + 2)
            j0, j1 = max(0, int((cy - R + half) / st)), min(n, int((cy + R + half) / st) + 2)
            if i1 <= i0 or j1 <= j0:
                continue
            X = np.arange(i0, i1) * st - half - cx
            Y = np.arange(j0, j1) * st - half - cy
            d2 = X[:, None] ** 2 + Y[None, :] ** 2
            dome = np.sqrt(np.maximum(R * R - d2, 0.0)) * amp
            base = h[i0:i1, j0:j1]
            ci, cj = min(n - 1, max(0, int((cx + half) / st))), min(n - 1, max(0, int((cy + half) / st)))
            # mniejsza kula siedzi na powierzchni większej: kalafior, a nie wydma
            h[i0:i1, j0:j1] = np.where(d2 < R * R, np.maximum(base, h[ci, cj] - 0.42 * R * amp + dome), base)
    return h


def cloud_sea(name, half, n, z, mat, seed, size, amp=0.5, flip=False, center=(0, 0), hole=0.0):
    h = bumps(n, size, half, seed, amp)
    h = pk.blur(h, 1, 1)
    hn = np.clip(h / np.percentile(h, 96), 0, 1)
    xs = np.linspace(-half, half, n)
    X, Y = np.meshgrid(xs, xs, indexing="ij")
    Z = z - h if flip else z + h
    if hole:         # dalsza warstwa nie wchodzi pod bliższą
        Z = np.where(np.maximum(np.abs(X), np.abs(Y)) < hole, z - 120.0, Z)
    V = np.stack([X + center[0], Y + center[1], Z], -1).reshape(-1, 3)
    c = np.ones((n * n, 4), np.float32)
    c[:, 3] = hn.reshape(-1)
    i, j = np.meshgrid(np.arange(n - 1), np.arange(n - 1), indexing="ij")
    F_ = np.stack([i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1], -1).reshape(-1, 4)
    if flip:
        F_ = F_[:, ::-1]
    return mesh_np(name, V, F_.ravel(), np.full(len(F_), 4, np.int32), c, [mat])


# ---------------------------------------------------------------- rozsiew

def scatter_all(I, focus):
    r = random.Random(3)
    mint = ((0.07, 0.3, 0.25), (0.5, 0.88, 0.52))
    teal = ((0.05, 0.25, 0.27), (0.35, 0.8, 0.68))
    rose = ((0.25, 0.3, 0.25), (0.95, 0.68, 0.6))
    tt = [tuft(k, 9, 0.55, (mint, teal, mint, rose)[k % 4]) for k in range(8)] + [tuft(20 + k, 7, 1.0, (teal, rose)[k % 2]) for k in range(4)]
    fl = [flower(k) for k in range(6)]
    rk = [rock_tmp(k) for k in range(6)]
    cr = [crystal_tmp(k) for k in range(5)]
    cd = [crystal_tmp(50 + k, True) for k in range(5)]
    grass, flowers, rocks, crys = [], [], [], []
    misc = fp.Builder([])
    trees, veils = [], []
    lt = [Template(lambda b, k=k: loftleaf(b, Vector((0, 0, 0)), 10.0, k * 7 + 1)) for k in range(6)]
    vt = [Template(lambda b, k=k: veilwillow(b, k * 5 + 2)) for k in range(4)]
    log("szablony")

    def spot(i, m=0.5):
        a = r.uniform(0, math.tau)
        q = math.sqrt(r.random())
        e = i.edge(a) - m
        return i.c.x + math.cos(a) * e * q, i.c.y + math.sin(a) * e * q

    for n, i in enumerate(ISLES):
        if i.under:
            continue
        area = math.pi * i.R ** 2
        padz = i is I["pad"]
        ok = lambda x, y, i=i, padz=padz: not i.wet(x, y) and (not padz or (V2(x, y) - i.c).length > 5.2)  # noqa: E731
        if i.kind != "crumble":
            dens = (0.35 if FAST else 0.9) * (0.45 if i.kind == "arena" else 1.0)
            for _ in range(int(area * dens)):
                x, y = spot(i, 0.15)
                cl = pnoise((x * 0.12, y * 0.12, 8.0))
                if ok(x, y) and cl > r.uniform(-0.7, 0.25):
                    grass.append((r.randrange(8) if cl < 0.25 or r.random() < 0.7 else 8 + r.randrange(4), (x, y, i.top(x, y) - 0.04), r.uniform(0.7, 1.35), r.uniform(0, 6.3), r.uniform(0.8, 1.2)))
            for _ in range(int(area * (0.05 if i.kind != "arena" else 0.01))):
                x, y = spot(i, 0.6)
                if ok(x, y) and pnoise((x * 0.1, y * 0.1, 40.0)) > 0.05:
                    flowers.append((r.randrange(6), (x, y, i.top(x, y) - 0.02), r.uniform(0.8, 1.6), r.uniform(0, 6.3), 1.0))
        for _ in range(int(area * 0.012) + (1 if i.R > 4 and i.kind != "arena" else 0)):
            x, y = spot(i, 1.2)
            if ok(x, y):
                s = r.uniform(0.15, 0.6) * (2.6 if r.random() < 0.1 and i.R > 14 else 1)
                rocks.append((r.randrange(6), (x, y, i.top(x, y) - 0.1 * s), s, r.uniform(0, 6.3), r.uniform(0.85, 1.15)))
        for _ in range(max(2, int(i.R * 0.5))):        # Skystone pod krawędzią
            a = r.uniform(0, math.tau)
            e = i.edge(a)
            x, y = i.c.x + math.cos(a) * e * 0.97, i.c.y + math.sin(a) * e * 0.97
            crys.append((5 + r.randrange(5), (x, y, i.top(x, y) - r.uniform(0.6, 0.12 * i.R + 0.8)), r.uniform(0.5, 1.3) * (0.6 + i.R / 40), r.uniform(0, 6.3), 1.0))
        if i.kind in ("big", "mid"):
            made = []
            want = int(i.R * (0.42 if i.kind == "big" else 0.22))
            for _ in range(want * 14):
                if len(made) >= want:
                    break
                x, y = spot(i, 3.0)
                p = V2(x, y)
                if not ok(x, y) or (i.stream is not None and (p - i.c).length < 12) or any((p - q).length < 5.0 for q in made) or any((p - f).length < rad for (f, rad) in focus):
                    continue
                made.append(p)
                trees.append((r.randrange(6), (x, y, i.top(x, y)), r.uniform(0.6, 1.3) * (1.0 if i.kind == "big" else 0.75), r.uniform(0, 6.3), r.uniform(0.9, 1.1)))
            for _ in range(5 if i.kind == "big" else 2):
                a = r.uniform(0, math.tau)
                x, y = i.c.x + math.cos(a) * i.edge(a) * 0.9, i.c.y + math.sin(a) * i.edge(a) * 0.9
                if any((V2(x, y) - f).length < rad + 2 for (f, rad) in focus):
                    continue
                veils.append((r.randrange(4), (x, y, i.top(x, y)), min(1.6, i.R / 20), a, 1.0))
            for _ in range(3 if i.kind == "big" else 1):
                x, y = spot(i, 4.0)
                if ok(x, y) and not any((V2(x, y) - f).length < rad for (f, rad) in focus):
                    floatroot(misc, Vector((x, y, i.top(x, y))), r.uniform(0.8, 1.3), r.randrange(99))
            # wiszące korzenie pod brzegiem (stabilna wyspa)
            for _ in range(int(i.R * 0.8)):
                a = r.uniform(0, math.tau)
                d = Vector((math.cos(a), math.sin(a), 0))
                e = i.edge(a)
                o = Vector((i.c.x, i.c.y, 0)) + d * e * 0.985
                o.z = i.top(i.c.x + d.x * e * 0.985, i.c.y + d.y * e * 0.985) - 0.1
                L = r.uniform(1.5, 5.5)
                fp.tube(misc, [o - d * 0.6, o + d * 0.35 - Vector((0, 0, 0.3)), o + d * r.uniform(0, 0.8) - Vector((0, 0, L * 0.5)), o + d * r.uniform(-0.5, 0.7) - Vector((0, 0, L))],
                        [0.12, 0.1, 0.06, 0.01], "LoftBark", 5, const((0.36, 0.33, 0.36)))
        if i.kind == "arena":           # spirala żył Skystone w ziemi i pięć niskich kamieni na brzegu
            for k in range(5):
                a0 = k / 5 * math.tau
                pts = []
                for q in range(22):
                    rr = 2.5 + q * 0.95
                    a = a0 + q * 0.085 + 0.05 * math.sin(q * 0.9 + k)
                    x, y = i.c.x + math.cos(a) * rr, i.c.y + math.sin(a) * rr
                    pts.append(Vector((x, y, i.top(x, y) + 0.02)))
                fp.tube(misc, pts, [0.055] * 21 + [0.01], "Skystone", 5, const((1, 1, 1)))
                for m in range(4, 20, 4):
                    q = pts[m]
                    d = V2(q) - i.c
                    d = V2(-d.y, d.x).normalized() * (2.4 if m % 8 else -2.0)
                    e = Vector((q.x + d.x, q.y + d.y, 0))
                    e.z = i.top(e.x, e.y) + 0.02
                    fp.tube(misc, [q, q.lerp(e, 0.5) + Vector((0.2, -0.2, 0.05)), e], [0.04, 0.03, 0.01], "SkyDeep", 4, const((1, 1, 1)))
                x, y = pts[-1].x, pts[-1].y
                crys.append((k, (x, y, i.top(x, y) - 0.2), 1.9, a0, 1.0))
        if i.kind == "crumble":
            for _ in range(9):          # pęknięcia
                a = r.uniform(0, math.tau)
                pts, p = [], i.c + V2(r.uniform(-1, 1), r.uniform(-1, 1))
                for _k in range(6):
                    if not i.inside(p.x, p.y, 0.4):
                        break
                    pts.append(Vector((p.x, p.y, i.top(p.x, p.y) + 0.0)))
                    a += r.uniform(-0.7, 0.7)
                    p = p + V2(math.cos(a), math.sin(a)) * 0.75
                if len(pts) > 2:
                    fp.tube(misc, pts, [0.06] * (len(pts) - 1) + [0.01], "Crack", 4, const((1, 1, 1)))
    scatter("Grass", tt, grass)
    scatter("Flowers", fl, flowers)
    scatter("Rocks", rk, rocks)
    scatter("Skystones", cr + cd, crys)
    scatter("Loftleafs", lt, trees)
    scatter("Veilwillows", vt, veils)
    misc.finish("Misc")
    log("grass", len(grass), "flowers", len(flowers), "rocks", len(rocks))


# ---------------------------------------------------------------- Podchmurze

def undercloud():
    r = random.Random(77)
    i = Isle(UNDER.x, UNDER.y, UNDER_Z, 58, 91, kind="big", hill=9, hill_at=(-18, 22), under=True)
    i.build()
    cloud_sea("CloudCeil", 170, 220 if FAST else 420, UNDER_Z + 33, "CloudCeil", 4, [(90, 14, 24), (900, 6, 12), (5000, 2, 4.5)], 0.6, True)
    cloud_sea("UnderSea", 260, 120 if FAST else 240, UNDER_Z - 40, "CloudCeil", 6, [(160, 20, 40), (900, 6, 14)], 0.4)
    b = fp.Builder([])
    lights = []
    cam = V2(0, -38)
    for k in range(70):
        a, q = r.uniform(0, math.tau), math.sqrt(r.random()) * 50
        x, y = math.cos(a) * q, math.sin(a) * q
        if (V2(x, y) - cam).length < 6 or not i.inside(x, y, 3) or abs(x) < 3 and y < 0:
            continue
        s = r.uniform(0.6, 1.4) * (2.4 if k % 7 == 0 else 1.0)
        for c in range(r.randint(2, 5)):
            ox, oy = x + r.uniform(-1, 1) * s, y + r.uniform(-1, 1) * s
            p = Vector((ox, oy, i.top(ox, oy) - 0.1))
            h = s * r.uniform(0.9, 2.2)
            lean = Vector((r.uniform(-0.3, 0.3), r.uniform(-0.3, 0.3), 0)) * h
            tp = p + lean + Vector((0, 0, h))
            fp.tube(b, [p, p + lean * 0.3 + Vector((0, 0, h * 0.5)), tp], [0.1 * s, 0.07 * s, 0.05 * s], "ShroomCap", 8, lambda u, v, q: (0.3, 0.42, 0.45, 0.03 + 0.1 * u))
            R = s * r.uniform(0.3, 0.6)
            # klosz z wywiniętym brzegiem: świeci od spodu
            fp.lathe(b, [(0.0, 1.0 * R), (R * 0.4, 0.88 * R), (R * 0.75, 0.5 * R), (R, 0.0), (R * 1.2, -0.12 * R), (R * 1.28, 0.0)], "ShroomCap", T(tp), 22, lambda u, v, q: (*mixc((0.1, 0.2, 0.3), (0.3, 0.6, 0.6), u), 0.02 + 0.7 * smooth(0.75, 1, u)))
            fp.lathe(b, [(R, 0.0), (R * 0.5, 0.1 * R), (0.06, 0.12 * R)], "ShroomCap", T(tp), 44, lambda u, v, q: (0.3, 0.7, 0.7, (0.9 if math.sin(v * 138) > 0 else 0.3) * (1 - 0.5 * u)))
        if k % 4 == 0:
            lights.append((Vector((x, y, i.top(x, y) + 1.2 * s)), 45 * s, (0.3, 0.95, 0.9)))
    for k in range(26):                # wici Lurkera z płatkami-dłońmi, wychodzą z sufitu chmur
        if k > 4:
            break
        x, y = [(-13, 2), (-6, 12), (4, 9), (12, 16), (19, 5)][k]
        z0 = UNDER_Z + 42
        z1 = i.top(x, y) + (5.5, 9, 6.5, 10, 8)[k]
        pts = [Vector((x + 1.4 * math.sin(t * 0.9 + k), y + 1.2 * math.cos(t * 1.1 + k), lerp(z0, z1, t / 6))) for t in range(7)]
        fp.tube(b, pts, [0.34, 0.3, 0.26, 0.22, 0.18, 0.14, 0.1], "LoftBark", 10, const((0.12, 0.12, 0.2)), wobble=0.3, seed=k)
        tip = pts[-1]
        for m in range(5):
            a = m / 5 * math.tau + k
            mt = T(tip) @ Matrix.Rotation(a, 4, "Z")
            b.grid(lambda u, v: Vector((0.1 + 0.95 * math.sin(u * 1.5), (v - 0.5) * 0.62 * math.sin(math.pi * (0.12 + 0.86 * u)), -1.15 * u ** 1.4 + 0.3 * (v - 0.5) ** 2)), 10, 5, "ShroomCap", mt,
                   lambda u, v, q: (0.6, 0.2, 0.35, 0.04))
            fp.tube(b, [mt @ Vector((0.1 + 0.95 * math.sin(u * 1.5), 0, -1.15 * u ** 1.4 - 0.03)) for u in (0.1, 0.4, 0.7, 0.98)], [0.03, 0.035, 0.03, 0.0], "Petal", 5, const((1, 1, 1)))
        lights.append((tip - Vector((0, 0, 0.8)), 60, (1.0, 0.4, 0.55)))
        lights.append((Vector((x, y - 5, UNDER_Z + 16)), 1400, (1.0, 0.35, 0.55)))      # plama światła w chmurze nad wicią
    for k in range(260):               # krople spadające z sufitu
        x, y = r.uniform(-30, 30), r.uniform(-34, 30)
        z = r.uniform(UNDER_Z + 1, UNDER_Z + 20)
        fp.tube(b, [Vector((x, y, z)), Vector((x, y, z + r.uniform(0.25, 0.6)))], [0.012, 0.0], "Puff", 3, const((1, 1, 1)), cap_end=False)
    b.finish("UnderStuff")
    rocks = [(k % 6, None) for k in range(90)]
    rk = [rock_tmp(90 + k) for k in range(6)]
    items = []
    for (k, _) in rocks:
        x, y = r.uniform(-50, 50), r.uniform(-50, 50)
        if i.inside(x, y, 2) and (V2(x, y) - cam).length > 5:
            items.append((k, (x, y, i.top(x, y) - 0.1), r.uniform(0.3, 1.6), r.uniform(0, 6), 0.8))
    scatter("UnderRocks", rk, items)
    g = [tuft(300 + k, 8, 0.5, ((0.03, 0.09, 0.1), (0.1, 0.35, 0.3))) for k in range(4)]
    items = []
    for _ in range(2500 if FAST else 6000):
        x, y = r.uniform(-55, 55), r.uniform(-55, 55)
        if i.inside(x, y, 0.5) and pnoise((x * 0.15, y * 0.15, 1)) > -0.1:
            items.append((r.randrange(4), (x, y, i.top(x, y) - 0.03), r.uniform(0.6, 1.3), r.uniform(0, 6), 1.0))
    scatter("UnderGrass", g, items)
    puffs = updraft(V2(24, 22), UNDER_Z, UNDER_Z + 34, 8, 3.4)
    scatter("UnderPuffs", [puff_tmp(1), puff_tmp(2)], puffs)
    lights.append((Vector((4.5, -35.5, UNDER_Z + 5.5)), 160, (1.0, 0.85, 0.65)))     # latarka farmera
    lights.append((Vector((-6, -14, UNDER_Z + 9)), 500, (0.5, 0.75, 0.9)))
    lights.append((Vector((24, 22, UNDER_Z + 5)), 250, (0.8, 1.0, 0.85)))
    for n, (p, e, c) in enumerate(lights):
        L = bpy.data.lights.new("UL%d" % n, "POINT")
        L.energy, L.color, L.shadow_soft_size, L.use_shadow = e, c, 0.6, n % 3 == 0
        o = link(bpy.data.objects.new("UL%d" % n, L))
        o.location = p
    return i


# ---------------------------------------------------------------- farmer

def add_farmer():
    """Farmer v2 z art/source/farmer_b.blend (poza T; ręce i nogi ustawia pose())."""
    path = os.path.join(ROOT, "art", "source", "farmer_b.blend")
    with bpy.data.libraries.load(path) as (src, dst):
        dst.objects = list(src.objects)
    root = link(bpy.data.objects.new("FarmerRoot", None))
    rig = None
    names = []
    for o in dst.objects:
        if o is None or o.type in ("CAMERA", "LIGHT"):
            continue
        link(o)
        names.append((o.name, o.type))
        if o.type == "ARMATURE" and "Hips" in o.data.bones:
            rig = o
    for o in scene.objects:
        if (o.name, o.type) in names and o.parent is None:
            o.parent = root
    log("farmer", names[:12], "rig", rig)
    return root, rig


def pose(rig, kind):
    P = {"stand": {"LeftUpperArm": 68, "RightUpperArm": 72, "LeftLowerArm": 18, "RightLowerArm": 14},
         "jump": {"LeftUpperArm": 8, "RightUpperArm": 22, "LeftLowerArm": 35, "RightLowerArm": 25, "LeftUpperLeg": 62, "LeftLowerLeg": 75, "RightUpperLeg": -14,
                  "RightLowerLeg": 48, "Spine": 10, "LeftFoot": -15, "RightFoot": -25}}[kind]
    for pb in rig.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (math.radians(P.get(pb.name, 0)), 0, 0)


# ---------------------------------------------------------------- kadry

G = {}


def frames(I):
    pad_, a, b = I["pad"], I["a"], I["b"]
    c1, c2, c3 = I["c1"], I["c2"], I["c3"]

    def on(i, off, up=0.0):
        p = i.c + V2(off)
        return Vector((p.x, p.y, i.top(p.x, p.y) + up))
    pl = on(pad_, (1.0, 17.0))
    G["landing"] = dict(player=pl, face=V2(0, 1), cam=Vector((pad_.c.x + 3.2, pad_.c.y + 9.5, pl.z + 3.1)), target=(-4, -60, 36), lens=20)
    # skok: z pierwszego kamienia na drugi, na drodze pad -> a
    s0, s1 = I["pad-a-0"], I["pad-a-1"] if "pad-a-1" in I else a
    if s1 is a:
        u = (a.c - s0.c).normalized()
        land = a.c - u * (a.R * 0.72)
    else:
        u = (s1.c - s0.c).normalized()
        land = s1.c.copy()
    start = s0.c + u * (s0.R * 0.8)
    mid = start.lerp(land, 0.42)
    pz = max(s0.z, s1.z) + 3.3
    sd = V2(-u.y, u.x)
    G["jump"] = dict(player=Vector((mid.x, mid.y, pz)), face=u, cam=Vector((mid.x - u.x * 5.4 + sd.x * -1.6, mid.y - u.y * 5.4 + sd.y * -1.6, pz + 3.2)),
                     target=Vector((land.x + u.x * 5, land.y + u.y * 5, s1.z - 0.2)), lens=20, pose="jump", ring=(land, s1))
    e = V2(0.2, 1).normalized()
    ee = b.c + e * (b.edge(math.atan2(e.y, e.x)))
    G["reading_at"] = ee
    rp = ee - e * 4.0
    G["reading"] = dict(player=Vector((rp.x, rp.y, b.top(rp.x, rp.y))), face=V2(-0.1, 1), cam=Vector((rp.x + 3.6, rp.y - 8.5, b.top(rp.x, rp.y) + 4.4)),
                        target=(rp.x + 1.0, rp.y + 15, b.z + 2.2), lens=21)
    G["cascade"] = dict(player=on(I["m1"], (2.6, 8.0)), face=V2(0.4, 1), cam=on(I["m1"], (-1.0, -2.0), 2.5), target=(0, 45, 44), lens=18)
    st = [o for n, o in I.items() if n.startswith("m1-c2")]
    G["underside"] = dict(player=None, cam=Vector((c2.c.x - 34, c2.c.y - 62, 12)), target=(c2.c.x + 2, c2.c.y, 40), lens=24)
    ar = I["arena"]
    G["arena"] = dict(player=on(ar, (-9, -17)), face=V2(0.35, 1), cam=on(ar, (-14, -25.5), 7.0), target=(166, 138, 60), lens=20)
    G["night"] = G["landing"]
    G["overview"] = dict(player=None, cam=(170, -470, 430), target=(2, -22, 20), lens=31)
    up = I["under"]
    G["undercloud"] = dict(player=Vector((0.8, -32, up.top(0.8, -32))), face=V2(0.1, 1), cam=Vector((2.8, -38.5, up.top(0.8, -32) + 3.1)), target=(2.0, 0, UNDER_Z + 4.5), lens=20)
    G["gif"] = dict(player=None, cam=Vector((c1.c.x + 62, c1.c.y - 92, 72)), target=(c2.c.x - 14, c2.c.y + 14, 66), lens=27)


CARDS = []


def aim(cam, v):
    cam.location = v["cam"]
    cam.data.lens = v["lens"]
    cam.rotation_euler = (Vector(v["target"]) - Vector(v["cam"])).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    for o in CARDS:
        o.rotation_euler = cam.rotation_euler


def set_mode(mode, env, under_lights):
    bg, sun, so = env
    night = mode in ("night", "under")
    for sock, day, nite in pk.GLOW:
        sock.default_value = nite if night else day
    vol = pk.HAZE_VOL
    S = {"day": dict(hz=(1.0, 0.72, 0.8), zn=(0.0, 0.3, 0.72), k=1.0, st=0, e=4.6, c=(1.0, 0.86, 0.68), d=(-0.62, 0.5, -0.52), hc=(1.0, 0.86, 0.85), hd=0.0006,
                     cl=((0.75, 0.3, 0.62), (1.0, 0.72, 0.66), 0.16), fog=((0.95, 0.68, 0.8), 1.0)),
         "dusk": dict(hz=(1.0, 0.5, 0.42), zn=(0.12, 0.16, 0.45), k=0.85, st=0.6, e=4.6, c=(1.0, 0.52, 0.34), d=(-0.85, -0.25, -0.2), hc=(1.0, 0.66, 0.6), hd=0.0009,
                      cl=((0.75, 0.25, 0.5), (1.0, 0.55, 0.5), 0.22), fog=((1.0, 0.5, 0.42), 0.85)),
         "night": dict(hz=(0.03, 0.07, 0.12), zn=(0.003, 0.008, 0.022), k=1.0, st=5, e=0.55, c=(0.55, 0.72, 1.0), d=(0.4, 0.45, -0.6), hc=(0.35, 0.5, 0.7), hd=0.0006,
                       cl=((0.1, 0.75, 0.7), (0.05, 0.1, 0.22), 0.28), fog=((0.03, 0.07, 0.12), 1.0)),
         "under": dict(hz=(0.035, 0.055, 0.07), zn=(0.02, 0.035, 0.05), k=1.6, st=0, e=0.45, c=(0.55, 0.75, 1.0), d=(-0.5, 0.3, -0.8), hc=(0.35, 0.5, 0.55), hd=0.0,
                       cl=((0.12, 0.17, 0.22), (0.05, 0.07, 0.11), 0.4), fog=((0.035, 0.055, 0.07), 1.0))}[mode]
    skym = pk.SKY["mix"]
    pk.sk(skym, "A").default_value = (*S["hz"], 1)
    pk.sk(skym, "B").default_value = (*S["zn"], 1)
    bg.inputs["Strength"].default_value = S["k"]
    pk.SKY["stars"].default_value = S["st"]
    pk.SKY["aurora"].default_value = 0.0
    sun.energy, sun.color = S["e"], S["c"]
    sun.use_shadow = mode != "under"       # sufit chmur nie gasi światła
    so.rotation_euler = Vector(S["d"]).to_track_quat("-Z", "Y").to_euler()
    vol.inputs["Color"].default_value = (*S["hc"], 1)
    vol.inputs["Density"].default_value = S["hd"]
    for (a, b, st, fc, fs) in (CLOUD, CEIL):
        a.default_value = (*S["cl"][0], 1)
        b.default_value = (*S["cl"][1], 1)
        st.default_value = S["cl"][2]
        fc.default_value = (*S["fog"][0], 1)
        fs.default_value = S["fog"][1]
    for (fc, fk) in FOGS:
        fc.default_value = (*S["fog"][0], 1)
        fk.default_value = {"day": 0.62, "dusk": 0.6, "night": 0.7, "under": 0.5}[mode]
    for o in scene.objects:
        if o.name.startswith("UL"):
            o.hide_render = mode != "under"


def main():
    I, drafts = layout()
    # kadr "czytania nieba": kamień, zapadający się kamień, prąd, Skyjelly i Foldwing przed wyspą b
    b_ = I["b"]
    e = V2(0.2, 1).normalized()
    E = b_.c + e * b_.edge(math.atan2(e.y, e.x))
    R1 = Isle(E.x + 1.5, E.y + 12.5, 15.0, 5.6, 301, kind="stone", hill=0.5)
    R2 = Isle(E.x - 12.0, E.y + 10.0, 14.2, 4.2, 302, kind="crumble", hill=0.2)
    R3 = Isle(E.x + 15.0, E.y + 23.0, 17.0, 5.0, 303, kind="stone", hill=0.4)
    drop = [o for n, o in I.items() if n.startswith("m2-b")]
    for o in drop:
        if any((o.c - q.c).length < o.R + q.R + 1 for q in (R1, R2, R3)):
            ISLES.remove(o)
    for i in ISLES:
        i.build()
    log("wyspy")
    I["under"] = undercloud()
    ISLES.remove(I["under"])
    log("podchmurze")
    frames(I)
    focus = [(V2(G["landing"]["player"]), 13.0), (V2(G["landing"]["cam"]), 13.0), (V2(G["arena"]["cam"]), 8.0), (V2(G["reading"]["player"]), 12.0), (V2(G["cascade"]["cam"]), 12.0),
             (V2(G["reading"]["cam"]), 7.0), (I["pad"].c + V2(0, 26), 16.0), (I["m1"].c + V2(4, 8), 14.0)]
    scatter_all(I, focus)
    pools()
    pad(I["pad"])
    c1, c2, c3 = I["c1"], I["c2"], I["c3"]
    cards = []
    for (src, dst, w) in ((c1, c2, 7.0), (c2, c3, 7.0), (c3, None, 7.0)):
        if dst is not None:
            u = (dst.c - src.c).normalized()
            t = dst.c - u * 6.5
            o, f, hor, dr = waterfall(src, w, t)
            foot = Vector((t.x, t.y, dst.z + 0.6))
            for k in range(6):
                cards.append((foot + Vector((rng.uniform(-3, 3), rng.uniform(-3, 3), rng.uniform(0, 2.5))), rng.uniform(2.5, 5)))
        else:
            o, f, hor, dr = waterfall(src, w, None, 62)
        for k in range(5):
            t = rng.uniform(0.6, 1.0)
            cards.append((o + f * hor * t - Vector((0, 0, dr * t * t)), rng.uniform(3, 6)))
    CARDS.extend(mist_cards(cards))
    items = []
    for n, (p, z0, z1) in enumerate(drafts):
        if (p - E).length < 60:      # kadr czytania nieba ma jeden, czytelny prąd
            continue
        items += updraft(p, z0, z1, n)
    items += updraft(V2(E.x - 21, E.y + 19), 8, 34, 70)
    r = random.Random(9)
    for i in ISLES:
        for _ in range(int(i.R * 0.5)):
            a = r.uniform(0, math.tau)
            items.append((r.randrange(2), (i.c.x + math.cos(a) * i.R * r.uniform(0, 1.3), i.c.y + math.sin(a) * i.R * r.uniform(0, 1.3), i.z + r.uniform(1.5, 8)), r.uniform(0.4, 0.9), a, 1.0))
    scatter("Puffs", [puff_tmp(1), puff_tmp(2)], items)
    b = fp.Builder([])
    jel = [(E.x + 7.6, E.y + 7.0, 20.6, 1.15)]
    pc = I["pad"].c
    jel += [(pc.x - 22, pc.y + 48, 34, 1.5), (pc.x + 16, pc.y + 60, 30, 1.2), (pc.x + 34, pc.y + 52, 41, 1.0), (pc.x - 6, pc.y + 86, 46, 1.6)]
    jel += [(c2.c.x - 42, c2.c.y - 12, 64, 1.6), (c2.c.x + 12, c2.c.y - 46, 50, 1.3), (c1.c.x + 52, c1.c.y + 10, 92, 1.4), (150, 88, 70, 1.3), (190, 104, 74, 1.7), (136, 160, 76, 1.4)]
    for _ in range(14):
        jel.append((r.uniform(-200, 200), r.uniform(-150, 210), r.uniform(25, 95), r.uniform(1.0, 1.8)))
    for n, (x, y, z, s) in enumerate(jel):
        if n > 11 and any(i.inside(x, y, -3) and z < i.z + 5 for i in ISLES):
            continue
        skyjelly(b, Vector((x, y, z)), s, n)
    q0 = Vector((R1.c.x + 4.6, R1.c.y + 4.4, 17.6))
    q1 = Vector((R3.c.x - 4.2, R3.c.y - 3.2, 19.0))
    foldwing(b, q0, q1, 4.6)
    bp = G["reading"]["player"]
    gp = V2(bp.x - 8.5, bp.y - 0.5)
    gravity_bulb(b, Vector((gp.x, gp.y, b_.top(gp.x, gp.y))), 1.1)
    whale(b, Vector((330, 760, 150)), 30.0, 0.35)
    b.finish("Sky")
    log("niebo")
    # krąg lądowania
    b = fp.Builder([])
    land, li = G["jump"]["ring"]
    for (r0, r1) in ((0.95, 1.1), (0.28, 0.36)):
        b.grid(lambda u, v, r0=r0, r1=r1: Vector((land.x + math.cos(v * math.tau) * lerp(r0, r1, u), land.y + math.sin(v * math.tau) * lerp(r0, r1, u),
                                                  li.top(land.x + math.cos(v * math.tau) * r1, land.y + math.sin(v * math.tau) * r1) + 0.14)), 1, 48, "Ring")
    ring = b.finish("LandRing")
    n = 300 if FAST else 560
    cloud_sea("CloudSea", 620, n, CLOUD_Z, "CloudSea", 1, [(260, 24, 42), (2600, 10, 18), (9000, 4.5, 9), (9000, 3, 5)], 0.66)
    far = cloud_sea("CloudFar", 2600, 260, CLOUD_Z - 8, "CloudSea", 2, [(700, 70, 130), (6000, 28, 55)], 0.6, hole=585.0)
    log("chmury")
    env = pk.world_and_sun()
    pk.setup_render()
    try:
        scene.view_settings.look = "AgX - Punchy"
    except TypeError as ex:
        print("look", ex)
    scene.eevee.volumetric_end = 900
    scene.eevee.taa_render_samples = 16 if FAST else 40
    root, rig = add_farmer()
    add_distance_fog()
    cam = link(bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")))
    cam.data.clip_end = 5000
    try:
        bpy.context.preferences.filepaths.file_preview_type = "NONE"
    except Exception as ex:
        print("preview", ex)

    def shot(key, mode, fname):
        v = G[key]
        set_mode(mode, env, None)
        under = key == "undercloud"
        for o in scene.objects:
            if o.name in ("CloudSea", "CloudFar", "Haze"):
                o.hide_render = under or (o.name == "Haze" and key == "overview")
        ring.hide_render = key != "jump"
        if key == "overview":
            for (_c, fk) in FOGS:
                fk.default_value = 0.0
        p = v.get("player")
        for o in [root] + list(root.children_recursive):
            o.hide_render = p is None
        if p is not None:
            root.location = p
            root.rotation_euler.z = math.atan2(v["face"].y, v["face"].x) + math.pi / 2
            if rig:
                pose(rig, v.get("pose", "stand"))
        aim(cam, v)
        if fname:
            pk.render(fname)
            if mode != "under":
                grade(os.path.join(SKETCH_DIR, fname))
            log(fname)
    names = {"landing": ("day", 1, "landing_day"), "jump": ("day", 2, "jump"), "reading": ("day", 3, "reading_sky"), "cascade": ("day", 4, "cascade"),
             "underside": ("day", 5, "underside"), "undercloud": ("under", 6, "undercloud"), "arena": ("dusk", 7, "arena_dusk"), "night": ("night", 8, "night"),
             "overview": ("day", 9, "overview")}
    if not FAST:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "source", "floating_isles.blend"))
    for key in VIEWS:
        if key in names:
            mode, k, nm = names[key]
            shot(key, mode, "isles_%d_%s.png" % (k, nm))
    if "gif" in VIEWS:
        shot("gif", "day", None)
        gif()


GRADE = "eq=saturation=1.35:contrast=1.1:brightness=0.02"


def grade(path):
    """Lekka korekta koloru: AgX trochę gasi pastelowe niebo."""
    tmp = path + ".tmp.png"
    subprocess.run([shutil.which("ffmpeg"), "-y", "-loglevel", "error", "-i", path, "-vf", GRADE, tmp], check=False)
    if os.path.exists(tmp):
        os.replace(tmp, path)


def gif():
    scene.render.resolution_x, scene.render.resolution_y = 640, 360
    scene.eevee.taa_render_samples = 16
    d = os.path.join(SKETCH_DIR, "_isles_frames")
    os.makedirs(d, exist_ok=True)
    n = 12 if FAST else 24
    clouds = bpy.data.objects["CloudSea"]
    sky, puffs = bpy.data.objects["Sky"], bpy.data.objects["Puffs"]
    over = 4 if FAST else 8          # nadmiarowe klatki: koniec przenika w początek, więc woda cały czas płynie w dół
    for i in range(n + over):
        t = i / n
        for kind, (dx, dw) in (("water", (-1.3, 0.3)), ("draft", (-0.9, 0.2)), ("mist", (-0.1, 0.5))):
            for (loc, w) in ANIM[kind]:
                loc.default_value = (dx * t, 0, 0)
                w.default_value = dw * t
        sky.location.z = 0.9 * math.sin(t * math.tau)
        puffs.location = (0.6 * math.sin(t * math.tau), 0.4 * math.cos(t * math.tau), 0.5 * math.sin(t * math.tau))
        clouds.location = (3 * math.sin(t * math.tau), 3 * math.cos(t * math.tau), 0)
        scene.render.filepath = os.path.join(d, "f%03d.png" % i)
        bpy.ops.render.render(write_still=True)
    for i in range(over):
        a, b = (bpy.data.images.load(os.path.join(d, "f%03d.png" % k)) for k in (i, n + i))
        pa, pb = (np.empty(len(im.pixels), np.float32) for im in (a, b))
        a.pixels.foreach_get(pa)
        b.pixels.foreach_get(pb)
        k = (i + 1) / (over + 1)
        a.pixels.foreach_set(pa * k + pb * (1 - k))
        a.save()
        os.remove(os.path.join(d, "f%03d.png" % (n + i)))
    out = os.path.join(SKETCH_DIR, "isles_10_falls.gif")
    subprocess.run([shutil.which("ffmpeg"), "-y", "-loglevel", "error", "-framerate", "12", "-i", os.path.join(d, "f%03d.png"), "-vf",
                    GRADE + ",split[a][b];[a]palettegen[p];[b][p]paletteuse", out], check=False)
    shutil.copy(os.path.join(d, "f%03d.png" % (n // 2)), os.path.join(SKETCH_DIR, "isles_10_falls_frame.png"))
    shutil.rmtree(d, ignore_errors=True)
    print("gif", out)


if __name__ == "__main__":
    main()
