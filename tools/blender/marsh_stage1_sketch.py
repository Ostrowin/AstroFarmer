"""Szkice etapu 1 Bagien Mgieł „Kraina Pijawek” (do akceptacji, nie modele do gry): plan w docs/Bagna_Mgiel_etap1.md.

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -P tools/blender/marsh_stage1_sketch.py -- [arkusze...]
Arkusze: creatures, bonepicker, bogmaw, pier, items, deep (bez argumentów wszystkie). SKETCH_FAST=1 = szybki podgląd.
Wynik: art/source/sketches/marsh_stage1_*.png, źródło art/source/marsh_stage1_sketch.blend.
Korzysta z funkcji tools/blender/stage1_sketch.py (Sporekini, chatki, kładki, zęby) i marsh_props.py (rośliny, pnie, żebra).
"""
import bpy, bmesh, math, os, random, sys
from mathutils import Vector, Matrix
from mathutils.noise import noise as pnoise

sys.path.insert(0, os.path.dirname(__file__))
import stage1_sketch as s1  # noqa: E402  (czyści scenę, materiały lasu, funkcje szkiców)
import marsh_props as mp  # noqa: E402  (modele bagna jako funkcje)
import forest_props as fp  # noqa: E402

ROOT = fp.ROOT
SKETCH_DIR = fp.SKETCH_DIR
FAST = fp.FAST
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ALL_SHEETS = ["creatures", "bonepicker", "bogmaw", "pier", "items", "deep"]
SHEETS = [a for a in ARGV if a in ALL_SHEETS] or ALL_SHEETS
scene = bpy.context.scene
M = fp.M
Builder, tube, lathe, Fan, fan_cap, frame = fp.Builder, fp.tube, fp.lathe, fp.Fan, fp.fan_cap, fp.frame
SPHERE = s1.SPHERE
sphere = s1.sphere
place = s1.place
const = mp.const
ribbon = mp.ribbon
bez = mp.bez


def add(name, m):
    M[name] = m
    return m


def water_mat(name, color, rough):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    M[name] = m
    return m


def film_mat():
    """Tęczowy, rdzawy kożuch nad złożem rudy darniowej (jak prawdziwy film żelaza na wodzie)."""
    m = bpy.data.materials.new("IronFilm")
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = 3.0
    nt.links.new(tc.outputs["Object"], nz.inputs["Vector"])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    e = ramp.color_ramp.elements
    # cienkie tęczowe smugi na ciemnej wodzie (olej żelaza), reszta prawie czarna
    e[0].position = 0.44; e[0].color = (0.02, 0.025, 0.02, 1)
    e[1].position = 0.62; e[1].color = (0.02, 0.025, 0.02, 1)
    e.new(0.47).color = (0.55, 0.22, 0.06, 1)
    e.new(0.51).color = (0.7, 0.5, 0.1, 1)
    e.new(0.55).color = (0.4, 0.18, 0.45, 1)
    e.new(0.59).color = (0.15, 0.4, 0.5, 1)
    nt.links.new(nz.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], b.inputs["Base Color"])
    nt.links.new(ramp.outputs["Color"], b.inputs["Emission Color"])
    b.inputs["Emission Strength"].default_value = 0.35
    b.inputs["Roughness"].default_value = 0.05
    M["IronFilm"] = m
    return m


add("MarshGround", fp.plain("MarshGround", (1, 1, 1), 0.85))
water_mat("WaterSk", (0.025, 0.035, 0.028), 0.06)
water_mat("Wake", (0.06, 0.07, 0.055), 0.03)
water_mat("ShallowSk", (0.08, 0.07, 0.035), 0.3)
water_mat("MudSk", (0.06, 0.05, 0.03), 0.35)
film_mat()
add("Chitin", fp.plain("Chitin", (1, 1, 1), 0.3))
add("Membrane", fp.glow("Membrane", (0.55, 0.75, 0.8), (0.45, 0.95, 1.0), 0.25, 0.9, 12, 0.6))
add("RazorEye", fp.glow("RazorEye", (0.2, 0.8, 0.6), (0.3, 1.0, 0.7), 2.5, 2.5))
add("FrogSkin", fp.plain("FrogSkin", (1, 1, 1), 0.4))
add("ToxicSac", fp.glow("ToxicSac", (0.7, 0.9, 0.2), (0.75, 1.0, 0.2), 3.0, 3.0))
add("FrogEye", fp.glow("FrogEye", (1.0, 0.8, 0.2), (1.0, 0.75, 0.15), 2.0, 2.0))
add("Feather", fp.plain("Feather", (1, 1, 1), 0.85))
add("BirdSkin", fp.plain("BirdSkin", (1, 1, 1), 0.6))
add("Beak", fp.plain("Beak", (1, 1, 1), 0.45))
add("BirdLeg", fp.plain("BirdLeg", (1, 1, 1), 0.6))
add("Scale", fp.plain("Scale", (1, 1, 1), 0.35))
add("Frill", fp.glow("Frill", (0.45, 0.2, 0.6), (0.7, 0.35, 1.0), 0.3, 1.4, 9, 0.6))
add("GazeEye", fp.glow("GazeEye", (0.7, 0.4, 1.0), (0.75, 0.4, 1.0), 6.0, 6.0))
add("GazeGold", fp.glow("GazeGold", (1.0, 0.8, 0.3), (1.0, 0.75, 0.2), 4.0, 4.0))
add("BogSkin", fp.plain("BogSkin", (1, 1, 1), 0.32))
add("BogEye", fp.glow("BogEye", (1.0, 0.65, 0.15), (1.0, 0.55, 0.08), 8.0, 8.0))
add("MawGlow", fp.glow("MawGlow", (0.22, 0.05, 0.03), (0.8, 0.22, 0.07), 0.45, 0.05))
add("Leech", fp.plain("Leech", (1, 1, 1), 0.2))
add("LeechGlow", fp.glow("LeechGlow", (0.6, 0.25, 0.08), (1.0, 0.35, 0.1), 1.5, 1.5))
add("Splash", fp.plain("Splash", (0.85, 0.9, 0.88), 0.1))
add("MudBlob", fp.plain("MudBlob", (0.09, 0.07, 0.04), 0.3))
add("StolenGlow", fp.glow("StolenGlow", (1.0, 0.8, 0.3), (1.0, 0.75, 0.25), 6.0, 6.0))
add("Rubber", fp.plain("Rubber", (1, 1, 1), 0.5))


def cloud_mat():
    """Chmura toksyny: półprzezroczysta, lekko świecąca zieleń."""
    m = bpy.data.materials.new("ToxicCloud")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (0.6, 0.85, 0.25, 1)
    em.inputs["Strength"].default_value = 0.8
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    mix = nt.nodes.new("ShaderNodeMixShader")
    mix.inputs["Fac"].default_value = 0.35
    nt.links.new(tr.outputs[0], mix.inputs[1])
    nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs["Surface"])
    for attr, val in (("surface_render_method", "BLENDED"), ("blend_method", "BLEND")):
        try:
            setattr(m, attr, val)
        except Exception:
            pass
    M["ToxicCloud"] = m


cloud_mat()
add("IronOre", fp.plain("IronOre", (1, 1, 1), 0.45))
add("Burlap", fp.plain("Burlap", (1, 1, 1), 0.95))
add("Powder", fp.plain("Powder", (0.92, 0.9, 0.85), 0.95))
add("Parchment", fp.plain("Parchment", (1, 1, 1), 0.8))
add("Ceramic", fp.plain("Ceramic", (1, 1, 1), 0.3))
add("HoneyLiquid", fp.glow("HoneyLiquid", (0.9, 0.55, 0.15), (1.0, 0.6, 0.15), 1.5, 1.5))
add("Soil", fp.plain("Soil", (1, 1, 1), 0.9))
add("RiceLeaf", fp.plain("RiceLeaf", (0.3, 0.55, 0.15), 0.6))
add("Plank", fp.plain("Plank", (1, 1, 1), 0.85))
add("Net", fp.plain("Net", (0.55, 0.5, 0.38), 0.9))
add("ShadowDecal", fp.plain("ShadowDecal", (0.01, 0.01, 0.01), 1.0))


def lerp(a, b, t):
    return a + (b - a) * t


def clamp01(x):
    return 0.0 if x < 0 else (1.0 if x > 1 else x)


def lsphere(b, center, r, mat, rot=Matrix(), scale=(1, 1, 1), seg=16, color=None, deform=None):
    """Kula/elipsoida z obrotem (s1.sphere nie obraca)."""
    m = Matrix.Translation(center) @ rot.to_4x4() @ Matrix.Diagonal((r * scale[0], r * scale[1], r * scale[2], 1))
    lathe(b, SPHERE, mat, m, seg, color, deform)


def ellip_tube(b, pts, rw, rh, mat, color=None, seg=20, wobble=0.0, seed=0):
    """Rura o przekroju eliptycznym (szerokość rw, wysokość rh) wzdłuż łamanej; bok = poziomo, góra = do Z."""
    n = len(pts)
    frames = []
    for i in range(n):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        side = t.cross(Vector((0, 0, 1)))
        if side.length < 1e-4:
            side = Vector((0, 1, 0))
        side.normalize()
        frames.append((side, side.cross(t).normalized()))

    def pos(u, v):
        fi = u * (n - 1)
        i = min(int(fi), n - 2)
        k = fi - i
        p = pts[i].lerp(pts[i + 1], k)
        w = lerp(rw[i], rw[i + 1], k)
        h = lerp(rh[i], rh[i + 1], k)
        s = frames[i][0].lerp(frames[i + 1][0], k).normalized()
        up = frames[i][1].lerp(frames[i + 1][1], k).normalized()
        a = v * math.tau
        if wobble > 0:
            f = 1 + wobble * pnoise(Vector((math.cos(a) * 2.0, math.sin(a) * 2.0, u * 9 + seed)))
            w, h = w * f, h * f
        return p + s * math.cos(a) * w + up * math.sin(a) * h

    b.grid(pos, max(2, (n - 1) * 5), seg, mat, color=color)


def cone(b, base, tip, r, mat, color=None, seg=8):
    d = tip - base
    m = Matrix.Translation(base) @ d.normalized().to_track_quat("Z", "Y").to_matrix().to_4x4()
    lathe(b, [(r, 0.0), (r * 0.6, d.length * 0.5), (0.0, d.length)], mat, m, seg, color)


def dup(obj, loc, rot_z=0.0, scale=1.0):
    o = obj.copy()
    scene.collection.objects.link(o)
    return place(o, loc, rot_z, scale)


def farmer(loc, rot_z=0.0, z=None):
    """Farmer w uchwycie (animacja z pliku trzyma pozycję korzenia, więc przesuwamy uchwyt)."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "art", "models", "player.glb"))
    rig = bpy.data.objects.new("FarmerRig", None)
    scene.collection.objects.link(rig)
    for o in bpy.data.objects:
        if o not in before and o.parent is None and o is not rig:
            o.parent = rig
    rig.location = loc
    rig.rotation_euler.z = rot_z
    return rig


# ------------------------------------------------------------------ teren szkicu

def marsh_patch(name, center, size, height, res=90):
    """Kawałek bagna: siatka z wysokością height(x, y) (lokalnie), kolor wg wysokości (błoto, mokry brzeg, mech)."""
    b = Builder([])

    def pos(u, v):
        x, y = (u - 0.5) * size, (v - 0.5) * size
        return Vector((x, y, height(x, y)))

    def col(u, v, p):
        z = p.z
        n = pnoise(p * 0.4)
        if z < -0.05:
            c = Vector((0.1, 0.085, 0.05)).lerp(Vector((0.03, 0.03, 0.02)), clamp01(-z / 1.5))
        elif z < 0.15:
            c = Vector((0.06, 0.05, 0.035))
        else:
            c = Vector((0.12, 0.16, 0.06)).lerp(Vector((0.3, 0.29, 0.13)), clamp01(0.5 + n))
            if pnoise(p * 0.9 + Vector((4, 4, 4))) > 0.4:
                c = c.lerp(Vector((0.32, 0.09, 0.06)), 0.5)
        return (c.x, c.y, c.z, 0.0)

    b.grid(pos, res, res, "MarshGround", color=col)
    return place(b.finish(name), center)


def water_plane(name, center, size, mat="WaterSk", z=0.0):
    b = Builder([])
    b.grid(lambda u, v: Vector(((u - 0.5) * size, (v - 0.5) * size, z)), 1, 1, mat)
    return place(b.finish(name), center)


PROPS = {}


def prop(kind):
    """Model z marsh_props.py (budowany raz, potem kopiowany)."""
    if kind not in PROPS:
        builders = {
            "tussock": lambda: mp.tussock("Tussock", 18, 1.0, "green"),
            "tussock_red": lambda: mp.tussock("TussockRed", 19, 0.9, "red"),
            "tussock_dry": lambda: mp.tussock("TussockDry", 20, 0.8, "dry"),
            "reeds": lambda: mp.reeds("Reeds", 21, 1.0),
            "lily": lambda: mp.lily_group("Lily", 22, 4, 1),
            "blackroot": lambda: mp.blackroot("Blackroot", 12, 14.0, 0.42, 4),
            "blackroot_big": lambda: mp.blackroot("BlackrootBig", 13, 20.0, 0.52, 5),
            "weeper": lambda: mp.weeper("Weeper", 16, 11.0),
            "knees": lambda: mp.knees("Knees", 14),
            "heather": lambda: mp.heather("Heather", 25, False, 0.45),
            "heather_pink": lambda: mp.heather("HeatherPink", 26, True, 0.4),
            "honeybell": lambda: mp.honeybells("Honeybells", 24),
            "bone": lambda: mp.bone_small("BoneSmall", 29),
            "rib": lambda: mp.rib("Rib", 10.0, False, 27),
            "rib_broken": lambda: mp.rib("RibBroken", 10.0, True, 28),
            "stump": lambda: mp.stump("Stump", 30, 2.6, 0.6),
            "log": lambda: mp.marsh_log("Log", 15),
        }
        o = builders[kind]()
        o.location = (0, 0, -1000)  # wzorzec poza kadrem
        PROPS[kind] = o
    return PROPS[kind]


def dress(center, radius, height_fn, counts, seed=1, avoid=()):
    """Rozsiew roślin wokół: kępy na suchym, trzciny w płyciźnie, lilie na wodzie."""
    r = random.Random(seed)
    cx, cy = center
    for kind, n in counts.items():
        placed = 0
        for attempt in range(n * 12):
            if placed >= n:
                break
            a = r.uniform(0, math.tau)
            d = radius * math.sqrt(r.random())
            x, y = math.cos(a) * d, math.sin(a) * d
            if any(math.hypot(x - ax, y - ay) < ar for ax, ay, ar in avoid):
                continue
            h = height_fn(x, y)
            if kind.startswith("tussock") or kind in ("honeybell", "heather", "heather_pink", "bone"):
                if h < 0.08:
                    continue
                z = h - 0.03
            elif kind == "reeds":
                if not (-0.6 < h < 0.05):
                    continue
                z = 0.0
            elif kind == "lily":
                if not (-1.8 < h < -0.3):
                    continue
                z = 0.0
            else:
                z = h
            dup(prop(kind), (cx + x, cy + y, z), r.uniform(0, math.tau), r.uniform(0.75, 1.25))
            placed += 1


# ------------------------------------------------------------------ stworzenia

def chitin_col(u, v, p):
    return (0.06, 0.16, 0.18, 0.0)


def razorwing(name, flap=0.0):
    """Razorwing: obca ważka (ok. 1,2 m): metaliczny turkus z pomarańczowymi pasami ostrzegawczymi,
    wielkie oczy, cztery tęczowe skrzydła; atakuje z boku i od razu odlatuje."""
    b = Builder([])
    teal = (0.05, 0.2, 0.22, 0.0)
    orange = (0.85, 0.35, 0.06, 0.0)
    lsphere(b, Vector((0, 0, 0)), 0.11, "Chitin", scale=(1.3, 1.0, 0.95), color=const(teal[:3]))
    lsphere(b, Vector((0.17, 0, 0.01)), 0.075, "Chitin", color=const(teal[:3]))
    for sy in (-1, 1):
        lsphere(b, Vector((0.2, 0.06 * sy, 0.035)), 0.058, "RazorEye", seg=14)
    pts = [Vector((-0.08 - 0.095 * k, 0, -0.012 * k)) for k in range(10)]
    radii = [0.05 * (1 - 0.55 * k / 9) for k in range(10)]
    tube(b, pts, radii, "Chitin", seg=10, color=lambda u, v, p: orange if (int(u * 18) % 3 == 0 and 0.08 < u < 0.92) else teal)
    for x0, sy, sweep, L in ((0.03, 1, 0.18, 0.62), (0.03, -1, 0.18, 0.62), (-0.06, 1, -0.12, 0.58), (-0.06, -1, -0.12, 0.58)):
        root = Vector((x0, 0.05 * sy, 0.06))
        span = Vector((math.sin(sweep), sy * math.cos(sweep), 0.08 + flap * sy * 0.0 + flap)).normalized()
        chord = Vector((1, 0, 0))

        def pos(u, v, root=root, span=span, L=L):
            w = 0.15 * math.sin(math.pi * min(1.0, 0.1 + 0.9 * u)) ** 0.6
            return root + span * (L * u) + chord * ((v - 0.5) * w) + Vector((0, 0, 0.03 * math.sin(u * math.pi)))

        b.grid(pos, 12, 4, "Membrane")
    for i in range(3):
        for sy in (-1, 1):
            p0 = Vector((0.05 - i * 0.05, 0.03 * sy, -0.06))
            p1 = p0 + Vector((0.04, 0.09 * sy, -0.07))
            p2 = p1 + Vector((0.03, 0.03 * sy, -0.08))
            tube(b, [p0, p1, p2], [0.009, 0.007, 0.003], "Chitin", seg=4, color=const((0.04, 0.06, 0.06)))
    for sy in (-1, 1):
        tube(b, [Vector((0.23, 0.02 * sy, -0.03)), Vector((0.28, 0.035 * sy, -0.05)), Vector((0.3, 0.0, -0.065))],
             [0.013, 0.009, 0.003], "Chitin", seg=5, color=const(orange[:3]))
    return b.finish(name)


def puffer_frog(name, inflated=False):
    """Puffer Frog: brodawkowata ropucha (ok. 0,7 m); przy graczu nadyma się (świecące worki jadu, kolce)
    i pęka chmurą toksyny."""
    b = Builder([])
    R = 0.52 if inflated else 0.33
    zc = R * (0.95 if inflated else 0.7)
    center = Vector((0, 0, zc))

    def skin(u, v, p):
        q = p - center
        n = pnoise(p * 6)
        c = Vector((0.24, 0.27, 0.09)).lerp(Vector((0.1, 0.12, 0.04)), clamp01(0.5 + n))
        if pnoise(p * 3 + Vector((2, 2, 2))) > 0.3:
            c = c * 0.55
        if q.z < -R * 0.25:
            c = c.lerp(Vector((0.78, 0.65, 0.22)), clamp01((-q.z / R - 0.25) * 3))
        glow = 0.0
        if inflated and pnoise(p * 4 + Vector((5, 1, 3))) > 0.38 and q.z > -R * 0.2:
            c = Vector((0.75, 0.95, 0.25))
            glow = 1.0
        return (c.x, c.y, c.z, glow)

    def warts(p, u, v):
        return p + p.normalized() * 0.05 * max(0.0, pnoise(p * 9))

    scale = (1.0, 1.0, 0.95) if inflated else (1.2, 1.0, 0.72)
    lsphere(b, center, R, "ToxicSac" if False else "FrogSkin", scale=scale, seg=28, color=skin, deform=warts)
    if inflated:  # worki jadu świecą (osobna powłoka na plamach)
        rr = random.Random(3)
        for i in range(14):
            a = rr.uniform(0, math.tau)
            e = rr.uniform(-0.1, 0.9)
            nrm = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)))
            lsphere(b, center + nrm * R * 0.96, R * rr.uniform(0.12, 0.2), "ToxicSac", scale=(1, 1, 0.5),
                    rot=nrm.to_track_quat("Z", "Y").to_matrix(), seg=10)
        for i in range(36):
            a = rr.uniform(0, math.tau)
            e = rr.uniform(-0.2, 1.2)
            nrm = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e))).normalized()
            base = center + Vector((nrm.x, nrm.y, nrm.z * 0.95)) * R * 0.97
            cone(b, base, base + nrm * R * 0.22, R * 0.05, "Beak", const((0.85, 0.8, 0.55)), seg=6)
    ex = R * (0.55 if inflated else 0.75)
    for sy in (-1, 1):
        eye = Vector((ex, R * 0.42 * sy, zc + R * (0.6 if inflated else 0.55)))
        lsphere(b, eye, R * 0.22, "FrogSkin", color=skin)
        lsphere(b, eye + Vector((R * 0.13, R * 0.05 * sy, R * 0.04)), R * 0.12, "FrogEye", seg=12)
        lsphere(b, eye + Vector((R * 0.22, R * 0.07 * sy, R * 0.05)), R * 0.05, "Eye", scale=(0.4, 1.0, 1.0), seg=8)
    mouth = [Vector((R * 1.05 * (1 if not inflated else 0.85), R * 0.6 * s, zc - R * 0.02)) for s in (-1, -0.5, 0, 0.5, 1)]
    mouth = [Vector((m.x - abs(m.y) * 0.5, m.y, m.z)) for m in mouth]
    tube(b, mouth, [0.015] * 5, "Eye", seg=5, color=const((0.05, 0.04, 0.03)))
    if not inflated:  # złożone tylne nogi i przednie łapki
        for sy in (-1, 1):
            hip = Vector((-R * 0.6, R * 0.7 * sy, zc - R * 0.2))
            knee = Vector((R * 0.1, R * 1.1 * sy, zc - R * 0.35))
            foot = Vector((-R * 0.4, R * 1.15 * sy, 0.03))
            tube(b, [hip, knee, foot], [R * 0.32, R * 0.2, R * 0.1], "FrogSkin", seg=10, color=skin)
            for t in range(4):
                a = math.radians(-40 + t * 27) * sy
                toe = foot + Vector((math.cos(a) * R * 0.45, math.sin(a) * R * 0.45 * sy * sy, -0.02))
                tube(b, [foot, toe], [R * 0.06, R * 0.03], "FrogSkin", seg=5, color=skin)
            sh = Vector((R * 0.6, R * 0.55 * sy, zc - R * 0.3))
            tube(b, [sh, sh + Vector((R * 0.25, R * 0.15 * sy, -R * 0.3)), Vector((R * 0.95, R * 0.75 * sy, 0.03))],
                 [R * 0.14, R * 0.1, R * 0.06], "FrogSkin", seg=8, color=skin)
    else:
        for sy in (-1, 1):
            for fx in (-0.5, 0.5):
                base = Vector((R * fx, R * 0.75 * sy, zc - R * 0.65))
                tube(b, [base, base + Vector((fx * 0.15, 0.2 * sy, -0.25))], [R * 0.12, R * 0.07], "FrogSkin", seg=8, color=skin)
    return b.finish(name)


def toxic_cloud(name, center, r=1.4, seed=2):
    b = Builder([])
    rr = random.Random(seed)
    for i in range(26):
        p = center + Vector((rr.uniform(-1, 1), rr.uniform(-1, 1), rr.uniform(-0.2, 0.8))) * r
        lsphere(b, p, rr.uniform(0.18, 0.4) * r, "ToxicCloud", seg=10)
    return b.finish(name)


def shoebill(name, strike=False):
    """Stilt Shoebill: wysoki ptak (ok. 2,6 m) na szczudłach nóg, stoi nieruchomo w płyciźnie jak martwa gałąź,
    a gdy ktoś przejdzie blisko, nagle dziobie ogromnym dziobem-trzewikiem. Początek układu = poziom wody."""
    b = Builder([])
    slate = Vector((0.3, 0.35, 0.4))

    def fcol(u, v, p):
        n = pnoise(p * 7)
        c = slate * (0.8 + 0.3 * n)
        return (c.x, c.y, c.z, 0.0)

    for sy in (-1, 1):
        foot = Vector((0.0, 0.13 * sy, -0.4))
        knee = Vector((-0.1, 0.13 * sy, 0.8))
        hip = Vector((0.0, 0.1 * sy, 1.5))
        tube(b, [foot, knee], [0.035, 0.03], "BirdLeg", seg=8, color=const((0.5, 0.46, 0.44)))
        tube(b, [knee, hip], [0.035, 0.06], "BirdLeg", seg=8, color=const((0.5, 0.46, 0.44)))
        lsphere(b, knee, 0.045, "BirdLeg", color=const((0.5, 0.46, 0.44)))
        for t in range(3):
            a = math.radians(-35 + t * 35)
            tube(b, [foot, foot + Vector((math.cos(a) * 0.3, math.sin(a) * 0.3, -0.02))], [0.02, 0.008], "BirdLeg", seg=4,
                 color=const((0.5, 0.46, 0.44)))
    tilt = Matrix.Rotation(math.radians(-15), 3, "Y")
    lsphere(b, Vector((0, 0, 1.72)), 1.0, "Feather", rot=tilt, scale=(0.55, 0.33, 0.38), seg=22, color=fcol,
            deform=lambda p, u, v: p + p.normalized() * 0.05 * pnoise(p * 8))
    for sy in (-1, 1):  # złożone skrzydła: warstwy długich piór wzdłuż boków, ciemniejsze lotki
        for k in range(10):
            t = k / 9
            p0 = Vector((0.25 - 0.12 * t, 0.27 * sy, 1.88 - 0.12 * t))
            p1 = Vector((-0.5 + 0.08 * t, 0.25 * sy, 1.5 + 0.05 * t))
            ribbon(b, lambda u, p0=p0, p1=p1, sy=sy: p0.lerp(p1, u) + Vector((0, 0.04 * sy * math.sin(u * math.pi), 0)),
                   lambda u: 0.14 * (1 - 0.35 * u), Vector((0, 0, 1)), 4, "Feather",
                   lambda u, v, p, t=t: (*(slate.lerp(Vector((0.12, 0.14, 0.17)), 0.3 + 0.6 * t * u)), 0.0))
    for k in range(6):
        a = (k - 2.5) * 0.05
        p0 = Vector((-0.42, a, 1.6))
        ribbon(b, lambda u, p0=p0, a=a: p0 + Vector((-0.22 * u, a * 0.6 * u, -0.18 * u)), lambda u: 0.07 * (1 - 0.5 * u),
               Vector((0, 1, 0)), 3, "Feather", const((0.16, 0.19, 0.23)))
    if not strike:
        neck = [Vector((0.33, 0, 1.85)), Vector((0.45, 0, 2.1)), Vector((0.36, 0, 2.33)), Vector((0.42, 0, 2.52))]
        bill_dir = Vector((1, 0, -0.4)).normalized()
    else:
        neck = [Vector((0.33, 0, 1.8)), Vector((0.75, 0, 1.55)), Vector((1.15, 0, 1.0)), Vector((1.3, 0, 0.45))]
        bill_dir = Vector((0.2, 0, -1)).normalized()
    tube(b, neck, [0.09, 0.075, 0.07, 0.075], "Feather", seg=12, color=fcol)
    head = neck[-1] + (neck[-1] - neck[-2]).normalized() * 0.05
    lsphere(b, head, 0.13, "Feather", color=fcol)
    for k in range(5):  # czub z tyłu głowy
        p0 = head + Vector((-0.08, (k - 2) * 0.03, 0.06))
        ribbon(b, lambda u, p0=p0: p0 + Vector((-0.16 * u, 0, 0.05 * u - 0.04 * u * u)), lambda u: 0.04 * (1 - u), Vector((0, 1, 0)),
               3, "Feather", fcol)
    side = bill_dir.cross(Vector((0, 0, 1))).normalized() if abs(bill_dir.z) < 0.95 else Vector((0, 1, 0))
    up = side.cross(bill_dir).normalized()
    b0 = head + bill_dir * 0.08
    bpts = [b0 + bill_dir * (0.55 * k / 4) for k in range(5)]
    ellip_tube(b, bpts, [0.11, 0.12, 0.11, 0.09, 0.05], [0.1, 0.09, 0.08, 0.07, 0.04], "Beak",
               color=lambda u, v, p: (0.62, 0.6, 0.48, 0.0) if pnoise(p * 9) < 0.3 else (0.4, 0.38, 0.3, 0.0), seg=14)
    tip = bpts[-1]
    tube(b, [tip, tip + bill_dir * 0.05 - up * 0.06, tip - up * 0.12], [0.04, 0.03, 0.01], "Beak", seg=6,
         color=const((0.45, 0.4, 0.3)))
    for sy in (-1, 1):
        lsphere(b, head + bill_dir * 0.02 + side * 0.1 * sy + up * 0.03, 0.025, "EyeGlow", seg=8)
    return b.finish(name)


def basilisk(name):
    """Bog Basilisk: jaszczur (ok. 3,5 m) biegający po wodzie na płetwiastych łapach; fioletowy grzebień,
    hipnotyczne oczy (spojrzenie w oczy spowalnia gracza, więc walczy się bokiem do niego)."""
    b = Builder([])

    def scol(u, v, p):
        a = v * math.tau
        belly = clamp01(-math.sin(a) * 1.5 - 0.2)
        c = Vector((0.06, 0.2, 0.2)).lerp(Vector((0.03, 0.1, 0.12)), clamp01(0.5 + pnoise(p * 5)))
        if math.sin(u * 40) > 0.6 and belly < 0.3:
            c = c * 0.6
        c = c.lerp(Vector((0.75, 0.72, 0.55)), belly)
        return (c.x, c.y, c.z, 0.0)

    spine = [Vector((-2.4, 0, 1.0)), Vector((-1.6, 0, 0.85)), Vector((-0.8, 0, 0.8)), Vector((0.0, 0, 0.86)),
             Vector((0.7, 0, 0.96)), Vector((1.1, 0, 1.1)), Vector((1.42, 0, 1.2))]
    ellip_tube(b, spine, [0.03, 0.12, 0.3, 0.38, 0.3, 0.2, 0.18], [0.03, 0.1, 0.26, 0.33, 0.27, 0.18, 0.17], "Scale",
               color=scol, seg=20, wobble=0.04)
    head = [Vector((1.42, 0, 1.2)), Vector((1.7, 0, 1.2)), Vector((2.0, 0, 1.12)), Vector((2.12, 0, 1.08))]
    ellip_tube(b, head, [0.18, 0.15, 0.09, 0.04], [0.16, 0.13, 0.07, 0.03], "Scale", color=scol, seg=18)
    tube(b, [Vector((1.55, 0.13, 1.1)), Vector((1.85, 0.09, 1.07)), Vector((2.08, 0.03, 1.06))], [0.012] * 3, "Eye", seg=4,
         color=const((0.02, 0.02, 0.02)))
    tube(b, [Vector((1.55, -0.13, 1.1)), Vector((1.85, -0.09, 1.07)), Vector((2.08, -0.03, 1.06))], [0.012] * 3, "Eye", seg=4,
         color=const((0.02, 0.02, 0.02)))
    for sy in (-1, 1):
        e = Vector((1.62, 0.15 * sy, 1.3))
        out = Vector((0.5, sy, 0.15)).normalized()
        rot = out.to_track_quat("Z", "Y").to_matrix()
        lsphere(b, e, 0.09, "Eye", rot=rot)
        lsphere(b, e + out * 0.05, 0.075, "GazeGold", rot=rot, scale=(1, 1, 0.35), seg=14)
        lsphere(b, e + out * 0.065, 0.05, "GazeEye", rot=rot, scale=(1, 1, 0.3), seg=14)
        lsphere(b, e + out * 0.075, 0.025, "Eye", rot=rot, scale=(0.35, 1, 0.3), seg=8)
    back = Vector((1.3, 0, 1.32))  # grzebień: membrana między kolcami, półkole za głową

    def frill(u, v):
        # Plisowany wachlarz: fałdy między kolcami (w przód i w tył), brzeg wycięty w łuki między końcami kolców.
        a = math.radians(lerp(-95, 95, v))
        scallop = 1.0 - 0.1 * (1.0 - abs(math.cos(v * math.pi * 8.0)))
        r = (0.1 + 0.72 * u) * scallop
        fold = 0.07 * u * math.sin(v * math.pi * 16.0)
        return back + Vector((-0.2 * u + fold, math.sin(a) * r, math.cos(a) * r * 0.9))

    def frill_col(u, v, p):
        # Ciemna nasada, jaśniejszy brzeg, ciemne żyłki wzdłuż kolców i dwa "oczka" (pręgowane plamy).
        vein = abs(math.cos(v * math.pi * 8.0)) ** 8
        c = 0.45 + 0.75 * u
        c *= 1.0 - 0.45 * vein
        for ov in (0.25, 0.75):
            d = math.hypot((v - ov) * 3.2, u - 0.62)
            if d < 0.14:
                c = 1.6 if d < 0.06 else (0.25 if d < 0.1 else 1.3)
        return (c, c * 0.9, c, 0.0)

    b.grid(frill, 10, 48, "Frill", color=frill_col)
    for k in range(9):
        a = math.radians(lerp(-95, 95, k / 8))
        tip = back + Vector((-0.24, math.sin(a) * 0.9, math.cos(a) * 0.81))
        tube(b, [back, back.lerp(tip, 0.5) + Vector((0.02, 0, 0)), tip], [0.022, 0.014, 0.004], "Scale", seg=6,
             color=const((0.3, 0.12, 0.4)))
    for k in range(12):  # kolce na grzbiecie
        x = 0.9 - k * 0.22
        z = 0.86 + 0.33 - abs(x) * 0.05
        cone(b, Vector((x, 0, z + (0.12 if x > -0.8 else 0.0) - k * 0.012)), Vector((x - 0.06, 0, z + 0.25 - k * 0.012)), 0.05,
             "Scale", const((0.05, 0.14, 0.15)), seg=6)
    legs = [(Vector((0.6, 0.28, 0.85)), Vector((1.3, 0.55, 0.3)), True), (Vector((0.6, -0.28, 0.85)), Vector((0.25, -0.6, 0.02)), False),
            (Vector((-0.6, 0.28, 0.8)), Vector((-0.15, 0.62, 0.02)), False), (Vector((-0.6, -0.28, 0.8)), Vector((-1.3, -0.55, 0.32)), True)]
    for hip, foot, lifted in legs:
        knee = hip.lerp(foot, 0.5) + Vector((0, 0.25 * (1 if hip.y > 0 else -1), 0.25))
        tube(b, [hip, knee, foot], [0.11, 0.07, 0.05], "Scale", seg=10, color=scol)
        fwd = Vector((1, 0, 0)) if not lifted else Vector((0.7, 0, -0.5)).normalized()
        for t in range(4):  # płetwiaste palce
            a = math.radians(-45 + t * 30)
            toe = foot + Vector((math.cos(a) * 0.32, math.sin(a) * 0.32, -0.02 if not lifted else -0.1))
            tube(b, [foot, toe], [0.025, 0.01], "Scale", seg=5, color=const((0.05, 0.15, 0.16)))

        def web(u, v, foot=foot, lifted=lifted):
            a = math.radians(lerp(-45, 45, v))
            return foot + Vector((math.cos(a) * 0.3 * u, math.sin(a) * 0.3 * u, (-0.015 if not lifted else -0.09) * u))

        b.grid(web, 2, 8, "Frill", color=const((0.5, 0.5, 0.5)))
    return b.finish(name)


def splash(name, spots, seed=1):
    """Rozbryzgi i kręgi na wodzie (pod łapami, przy wynurzeniu)."""
    b = Builder([])
    rr = random.Random(seed)
    for (x, y, r) in spots:
        for k in range(3):
            R = r * (0.5 + k * 0.45)
            b.grid(lambda u, v, R=R, x=x, y=y: Vector((x + math.cos(v * math.tau) * (R + 0.06 * u), y + math.sin(v * math.tau) * (R + 0.06 * u),
                                                    0.02)), 1, 40, "Splash")
        for i in range(int(14 * r) + 6):
            a = rr.uniform(0, math.tau)
            d = rr.uniform(0, r)
            lsphere(b, Vector((x + math.cos(a) * d, y + math.sin(a) * d, rr.uniform(0.05, 0.6) * r)), rr.uniform(0.02, 0.06), "Splash", seg=6)
    return b.finish(name)


def leech(b, start, direction, L, phase=0.0, arch=0.0, around=None):
    """Pijawka (0,4-0,8 m): ciemne, pierścieniowane ciało, pomarańczowy pasek na grzbiecie (nocą się tli), przyssawki.
    `around` = (środek, promień): owinięta wokół nogi (łuk wokół osi Z)."""
    pts = []
    for k in range(12):
        t = k / 11
        if around:
            c, rad, z0 = around
            a = phase + t * L / rad
            pts.append(c + Vector((math.cos(a) * rad, math.sin(a) * rad, z0 + t * 0.12)))
        else:
            side = Vector((-direction.y, direction.x, 0))
            pts.append(start + direction * (t * L) + side * math.sin(t * math.pi * 1.6 + phase) * L * 0.1
                       + Vector((0, 0, arch * math.sin(t * math.pi))))
    radii = [L * 0.065 * (0.35 + 0.65 * math.sin(math.pi * min(1.0, t / 11 * 1.05 + 0.03))) for t in range(12)]
    radii[-1] *= 1.3

    def col(u, v, p):
        c = Vector((0.045, 0.05, 0.025)) * (0.85 + 0.15 * math.sin(u * 70))
        stripe = 1.0 - min(1.0, abs(v - 0.25) / 0.06)
        c = c.lerp(Vector((0.6, 0.22, 0.06)), max(0.0, stripe) * 0.85)
        return (c.x, c.y, c.z, 0.0)

    tube(b, pts, radii, "Leech", seg=10, color=col, cap_end=True)


def leech_bed(name, center, r=3.0, seed=4):
    """Gniazdo pijawek w płyciźnie: zmarszczki w kształcie V od płynących pijawek, bańki, wygięte grzbiety nad wodą."""
    b = Builder([])
    rr = random.Random(seed)
    for i in range(7):
        a = rr.uniform(0, math.tau)
        d = r * math.sqrt(rr.random())
        p = center + Vector((math.cos(a) * d, math.sin(a) * d, 0.0))
        heading = rr.uniform(0, math.tau)
        dirv = Vector((math.cos(heading), math.sin(heading), 0))
        side = Vector((-dirv.y, dirv.x, 0))
        for sgn in (-1, 1):  # V-kilwater: delikatne zmarszczki w kolorze wody (łapią tylko odblask)
            b.grid(lambda u, v, p=p, dirv=dirv, side=side, sgn=sgn: p - dirv * (0.9 * u) + side * sgn * (0.45 * u) + side * sgn * 0.05 * (v - 0.5)
                   + Vector((0, 0, 0.012 * math.sin(v * math.pi))), 6, 2, "Wake")
        leech(b, p - dirv * 0.2 + Vector((0, 0, -0.06)), dirv, rr.uniform(0.45, 0.75), rr.uniform(0, 3), arch=0.12)
        for k in range(3):
            lsphere(b, p + Vector((rr.uniform(-0.4, 0.4), rr.uniform(-0.4, 0.4), 0.02)), rr.uniform(0.03, 0.07), "Splash", seg=6)
    return b.finish(name)


# ------------------------------------------------------------------ Bonepicker

def bird_wing(b, shoulder, out_dir, back_dir, span, feathers=18, fold=0.0, seed=0):
    """Skrzydło sępa: krawędź natarcia od barku do końca, pióra lotki przyczepione wzdłuż niej i skierowane do tyłu
    (najdłuższe na końcu, rozdzielone jak palce)."""
    rr = random.Random(seed)
    up = Vector((0, 0, 1))
    elbow = shoulder + out_dir * span * 0.4 + up * span * 0.06 + back_dir * span * 0.08 * fold
    tip = shoulder + out_dir * span * (1.0 - 0.45 * fold) + back_dir * span * 0.35 * fold - up * span * 0.05
    tube(b, [shoulder, elbow, tip], [0.2, 0.12, 0.05], "Feather", seg=10, color=const((0.16, 0.11, 0.08)))
    for k in range(feathers):
        t = k / (feathers - 1)
        root = bez(shoulder, elbow, tip, t) if t < 1 else tip
        L = span * lerp(0.28, 0.5, t ** 1.5)
        d = (back_dir * (1 - 0.5 * t ** 2) + out_dir * 0.6 * t ** 2).normalized()
        sideways = d.cross(up).normalized()
        dark = Vector((0.13, 0.09, 0.07))
        light = Vector((0.4, 0.32, 0.24))
        ribbon(b, lambda u, root=root, d=d, L=L: root + d * (L * u) - up * (0.05 * L * u * u), lambda u: span * 0.075 * (1 - 0.35 * u),
               sideways, 4, "Feather", lambda u, v, p, dark=dark, light=light: (*(dark.lerp(light, 0.4 * u)), 0.0))
    for k in range(feathers // 2):  # pokrywy (krótsze pióra na wierzchu)
        t = k / (feathers // 2 - 1)
        root = bez(shoulder, elbow, tip, t * 0.85)
        d = back_dir.normalized()
        ribbon(b, lambda u, root=root, d=d: root + d * (span * 0.2 * u) + up * 0.04, lambda u: span * 0.1 * (1 - 0.3 * u),
               d.cross(up).normalized(), 3, "Feather", const((0.22, 0.16, 0.11)))


def bird_wing_round(b, shoulder, out_dir, back_dir, span, feathers=18, fold=0.0, seed=0,
                    dark=(0.13, 0.09, 0.07), light=(0.4, 0.32, 0.24), arm=(0.16, 0.11, 0.08), covert=(0.22, 0.16, 0.11)):
    """Jak bird_wing, ale pióra mają zaokrąglone, zwężone końce (nie kanciaste), lekko się wyginają i nachodzą
    na siebie; skrajne lotki rozchodzą się jak palce. Kolory do wyboru (sęp, czapla)."""
    rr = random.Random(seed)
    up = Vector((0, 0, 1))
    elbow = shoulder + out_dir * span * 0.4 + up * span * 0.06 + back_dir * span * 0.08 * fold
    tip = shoulder + out_dir * span * (1.0 - 0.45 * fold) + back_dir * span * 0.35 * fold - up * span * 0.05
    tube(b, [shoulder, elbow, tip], [span * 0.085, span * 0.05, span * 0.02], "Feather", seg=12, color=const(arm))
    dk, lt = Vector(dark), Vector(light)

    def width(u, W):
        # Pełna szerokość do 55% długości, potem zaokrąglony koniec.
        k = 1.0 if u < 0.55 else math.sqrt(max(0.0, 1.0 - ((u - 0.55) / 0.45) ** 2))
        return W * (1.0 - 0.25 * u) * (0.12 + 0.88 * k)

    for k in range(feathers):
        t = k / (feathers - 1)
        root = bez(shoulder, elbow, tip, t) if t < 1 else tip
        L = span * lerp(0.28, 0.52, t ** 1.5) * rr.uniform(0.95, 1.05)
        d = (back_dir * (1 - 0.5 * t ** 2) + out_dir * 0.6 * t ** 2).normalized()
        sideways = d.cross(up).normalized()
        W = span * (0.085 if t < 0.75 else 0.065)
        ribbon(b, lambda u, root=root, d=d, L=L: root + d * (L * u) - up * (0.06 * L * u * u),
               lambda u, W=W: width(u, W), sideways, 7, "Feather",
               lambda u, v, p: (*(dk.lerp(lt, 0.25 + 0.35 * u) * (0.85 if abs(v - 0.5) < 0.08 else 1.0)), 0.0))
    for row in range(2):  # pokrywy: dwa rzędy krótszych piór na wierzchu
        n = feathers // 2 + row * 2
        for k in range(n):
            t = k / (n - 1)
            root = bez(shoulder, elbow, tip, t * (0.85 - 0.25 * row)) + up * (0.03 + 0.02 * row)
            d = back_dir.normalized()
            Lc = span * (0.22 - 0.07 * row)
            ribbon(b, lambda u, root=root, d=d, Lc=Lc: root + d * (Lc * u), lambda u, row=row: width(u, span * (0.095 - 0.015 * row)),
                   d.cross(up).normalized(), 4, "Feather", const(covert))


def bonepicker(name, dive=False):
    """Bonepicker: sęp-padlinożerca (ok. 2,5 m wysokości, rozpiętość ok. 7 m): łysa różowa głowa, biała kryza,
    zakrzywiony dziób; nurkuje z kośćmi w szponach i kradnie z plecaka."""
    b = Builder([])

    def fcol(u, v, p):
        c = Vector((0.16, 0.11, 0.08)) * (0.8 + 0.4 * pnoise(p * 6))
        return (c.x, c.y, c.z, 0.0)

    def skin(u, v, p):
        c = Vector((0.75, 0.48, 0.44)) * (0.85 + 0.25 * pnoise(p * 14))
        return (c.x, c.y, c.z, 0.0)

    if not dive:
        body_c = Vector((0, 0, 1.25))
        body_rot = Matrix.Rotation(math.radians(-20), 3, "Y")
        neck = [Vector((0.15, 0, 1.75)), Vector((0.3, 0, 2.05)), Vector((0.48, 0, 2.12))]
        fwd = Vector((1, 0, 0))
    else:
        body_c = Vector((0, 0, 0))
        body_rot = Matrix.Rotation(math.radians(55), 3, "Y")
        neck = [Vector((0.45, 0, -0.35)), Vector((0.75, 0, -0.55)), Vector((0.95, 0, -0.7))]
        fwd = Vector((0.6, 0, -0.8)).normalized()
    lsphere(b, body_c, 1.0, "Feather", rot=body_rot, scale=(0.55, 0.46, 0.78), seg=22, color=fcol,
            deform=lambda p, u, v: p + p.normalized() * 0.05 * pnoise(p * 7))
    rr = random.Random(9)
    ruff_c = neck[0]
    for k in range(44):  # biała kryza
        a = k / 44 * math.tau
        d = Vector((math.cos(a) * 0.9, math.sin(a), -0.35)).normalized()
        p0 = ruff_c + Vector((math.cos(a) * 0.18, math.sin(a) * 0.2, 0))
        ribbon(b, lambda u, p0=p0, d=d: p0 + d * (0.3 * u), lambda u: 0.1 * (1 - 0.6 * u), Vector((-math.sin(a), math.cos(a), 0)), 3,
               "Feather", lambda u, v, p: (0.85 - 0.2 * u, 0.82 - 0.2 * u, 0.74 - 0.2 * u, 0.0))
    tube(b, neck, [0.11, 0.09, 0.1], "BirdSkin", seg=12, color=skin)
    head = neck[-1] + fwd * 0.08
    lsphere(b, head, 0.16, "BirdSkin", scale=(1.15, 0.95, 0.9), color=skin,
            deform=lambda p, u, v: p + p.normalized() * 0.04 * pnoise(p * 9))
    side = fwd.cross(Vector((0, 0, 1))).normalized()
    up = side.cross(fwd).normalized()
    beak = [head + fwd * 0.14, head + fwd * 0.3 - up * 0.02, head + fwd * 0.38 - up * 0.12, head + fwd * 0.33 - up * 0.2]
    tube(b, beak, [0.08, 0.06, 0.03, 0.008], "Beak", seg=10, color=const((0.75, 0.68, 0.45)))
    for sy in (-1, 1):
        lsphere(b, head + fwd * 0.06 + side * 0.13 * sy + up * 0.05, 0.03, "EyeGlow", seg=8)
    if not dive:
        for sy in (-1, 1):  # złożone skrzydła: szerokie warstwy piór przy bokach, końce lotek krzyżują się nad ogonem
            for k in range(12):
                t = k / 11
                p0 = Vector((0.22 - 0.1 * t, 0.44 * sy, 1.78 - 0.18 * t))
                end = Vector((-0.95 + 0.15 * t, 0.12 * sy, 0.75 + 0.2 * t))
                ribbon(b, lambda u, p0=p0, end=end, sy=sy: p0.lerp(end, u) + Vector((0, 0.12 * sy * math.sin(u * math.pi), 0)),
                       lambda u: 0.38 * (1 - 0.45 * u), Vector((0, 0, 1)), 5, "Feather",
                       lambda u, v, p, t=t: (0.13 + 0.14 * u * t, 0.09 + 0.11 * u * t, 0.065 + 0.08 * u * t, 0.0))
        for k in range(9):  # ogon
            a = (k - 4) * 0.05
            p0 = Vector((-0.5, a, 0.85))
            ribbon(b, lambda u, p0=p0, a=a: p0 + Vector((-0.4 * u, a * 1.2 * u, -0.35 * u)), lambda u: 0.13 * (1 - 0.3 * u),
                   Vector((0, 1, 0)), 3, "Feather", const((0.12, 0.08, 0.06)))
        for sy in (-1, 1):  # nogi i szpony na kości
            hip = Vector((0.05, 0.22 * sy, 0.75))
            ank = Vector((0.15, 0.24 * sy, 0.25))
            tube(b, [hip, ank], [0.12, 0.06], "Feather", seg=8, color=fcol)
            tube(b, [ank, Vector((0.18, 0.25 * sy, 0.08))], [0.045, 0.04], "BirdLeg", seg=6, color=const((0.4, 0.38, 0.35)))
            for t in range(4):
                a = math.radians(-50 + t * 33)
                c0 = Vector((0.18, 0.25 * sy, 0.08))
                tube(b, [c0, c0 + Vector((math.cos(a) * 0.15, math.sin(a) * 0.12, -0.02)), c0 + Vector((math.cos(a) * 0.2, math.sin(a) * 0.16, -0.1))],
                     [0.025, 0.02, 0.006], "Beak", seg=5, color=const((0.2, 0.18, 0.16)))
    else:
        for sy in (-1, 1):  # skrzydła w pół złożone do nurkowania
            sh = Vector((0.2, 0.35 * sy, 0.25))
            bird_wing(b, sh, Vector((-0.15, sy, 0.55)).normalized(), Vector((-1, 0, 0.35)).normalized(), 3.2, 18, 0.35, seed=sy + 3)
        for k in range(9):
            a = (k - 4) * 0.07
            p0 = Vector((-0.5, a, 0.45))
            ribbon(b, lambda u, p0=p0, a=a: p0 + Vector((-0.6 * u, a * 2 * u, 0.25 * u)), lambda u: 0.12 * (1 - 0.3 * u),
                   Vector((0, 1, 0)), 3, "Feather", const((0.12, 0.08, 0.06)))
        for sy in (-1, 1):  # szpony do przodu, w nich skradziony, świecący woreczek
            hip = Vector((0.2, 0.2 * sy, -0.4))
            ank = Vector((0.7, 0.15 * sy, -0.9))
            tube(b, [hip, ank], [0.12, 0.06], "Feather", seg=8, color=fcol)
            for t in range(4):
                a = math.radians(-50 + t * 33)
                tube(b, [ank, ank + Vector((0.12, math.sin(a) * 0.1, -0.1)), ank + Vector((0.12, math.sin(a) * 0.12, -0.2))],
                     [0.025, 0.02, 0.006], "Beak", seg=5, color=const((0.2, 0.18, 0.16)))
        lsphere(b, Vector((0.85, 0, -1.1)), 0.16, "StolenGlow", scale=(1, 1, 1.2))
        tube(b, [Vector((0.85, 0, -0.95)), Vector((0.8, 0.0, -0.85))], [0.05, 0.03], "Burlap", seg=6, color=const((0.5, 0.4, 0.25)))
    return b.finish(name)


def nest(name):
    """Gniazdo z gałęzi i kości na szczycie kurhanu; w środku świecą skradzione rzeczy (wracają po pokonaniu)."""
    b = Builder([])
    rr = random.Random(5)
    for k in range(60):
        a = rr.uniform(0, math.tau)
        r0 = rr.uniform(0.6, 1.3)
        p0 = Vector((math.cos(a) * r0, math.sin(a) * r0, rr.uniform(0.0, 0.45)))
        d = Vector((math.cos(a + 1.6), math.sin(a + 1.6), rr.uniform(-0.1, 0.1)))
        tube(b, [p0 - d * 0.7, p0 + d * 0.7], [0.04, 0.025], "Plank", seg=5, color=const((0.25, 0.2, 0.15) if k % 3 else (0.78, 0.74, 0.62)))
    for k, (mat, col) in enumerate((("StolenGlow", None), ("RazorEye", None), ("ToxicSac", None), ("StolenGlow", None))):
        lsphere(b, Vector((rr.uniform(-0.5, 0.5), rr.uniform(-0.5, 0.5), 0.3)), rr.uniform(0.1, 0.17), mat, seg=10)
    return b.finish(name)


def barrow_mound(name, R=14.0, H=7.0):
    def h(x, y):
        d = math.hypot(x / 1.2, y / 0.9)
        return H * max(0.0, 1 - (d / R) ** 2) ** 1.35 + 0.4 * pnoise(Vector((x * 0.15, y * 0.15, 3.0))) - 0.2

    b = Builder([])

    def pos(u, v):
        x, y = (u - 0.5) * R * 3, (v - 0.5) * R * 3
        return Vector((x, y, max(h(x, y), -0.3)))

    def col(u, v, p):
        if p.z < 0.6:
            c = Vector((0.12, 0.15, 0.06))
        else:
            c = Vector((0.36, 0.31, 0.16)).lerp(Vector((0.22, 0.13, 0.15)), clamp01(0.5 + pnoise(p * 0.3)))
        return (c.x, c.y, c.z, 0.0)

    b.grid(pos, 100, 100, "MarshGround", color=col)
    return b.finish(name), h


# ------------------------------------------------------------------ Bogmaw Elder

def bogmaw(name, mouth=0.55):
    """Bogmaw Elder: żabo-krokodyl (ok. 9 m): ogromny płaski łeb z żabią paszczą i krokodylimi zębami, oczy na czubku
    głowy (świecą bursztynem), guzowate płyty na grzbiecie, krótkie mocne łapy z błonami. Przód = +X."""
    b = Builder([])

    def skin(u, v, p):
        a = v * math.tau
        belly = clamp01(-math.sin(a) * 1.6 - 0.3)
        c = Vector((0.09, 0.1, 0.045)) * (0.8 + 0.4 * pnoise(p * 1.5))
        if pnoise(p * 3.5 + Vector((1, 2, 3))) > 0.42:
            c = c.lerp(Vector((0.26, 0.23, 0.1)), 0.75)
        c = c.lerp(Vector((0.62, 0.58, 0.32)), belly)
        return (c.x, c.y, c.z, 0.0)

    def legc(u, v, p):
        c = Vector((0.08, 0.09, 0.04)) * (0.8 + 0.4 * pnoise(p * 2.5))
        if pnoise(p * 4 + Vector((3, 1, 2))) > 0.45:
            c = c.lerp(Vector((0.24, 0.21, 0.1)), 0.7)
        return (c.x, c.y, c.z, 0.0)

    spine = [Vector((-5.2, 0, 0.5)), Vector((-4.0, 0, 0.7)), Vector((-2.6, 0, 1.0)), Vector((-1.2, 0, 1.25)), Vector((0.2, 0, 1.35)),
             Vector((1.5, 0, 1.3)), Vector((2.5, 0, 1.25))]
    ellip_tube(b, spine, [0.12, 0.45, 0.95, 1.35, 1.45, 1.3, 1.15], [0.1, 0.35, 0.72, 0.95, 1.0, 0.9, 0.8], "BogSkin",
               color=skin, seg=28, wobble=0.07, seed=2)
    UW = [1.38, 1.48, 1.22, 0.75]
    UH = [0.72, 0.6, 0.42, 0.25]
    upper = [Vector((2.3, 0, 1.42)), Vector((3.6, 0, 1.48)), Vector((4.9, 0, 1.34)), Vector((5.9, 0, 1.2))]
    ellip_tube(b, upper, UW, UH, "BogSkin", color=skin, seg=28, wobble=0.05, seed=3)
    lsphere(b, Vector((5.9, 0, 1.17)), 0.75, "BogSkin", scale=(0.45, 1.0, 0.33), color=skin)
    hinge = Vector((2.5, 0, 0.95))
    rot = Matrix.Rotation(-mouth * math.radians(48), 3, "Y")
    lower_l = [Vector((2.4, 0, 0.92)), Vector((3.6, 0, 0.78)), Vector((4.9, 0, 0.8)), Vector((5.8, 0, 0.86))]
    lower = [hinge + rot @ (p - hinge) for p in lower_l]
    ellip_tube(b, lower, [1.3, 1.38, 1.12, 0.68], [0.45, 0.36, 0.26, 0.16], "BogSkin", color=skin, seg=26, wobble=0.05, seed=4)
    lsphere(b, lower[-1], 0.68, "BogSkin", rot=rot, scale=(0.45, 1.0, 0.3), color=skin)
    # paszcza: ciemne wnętrze ze słabą pomarańczową poświatą
    mid = [upper[i].lerp(lower[i], 0.5) for i in range(4)]
    ellip_tube(b, mid, [1.25, 1.32, 1.08, 0.62], [0.05 + mouth * 0.4, 0.06 + mouth * 0.55, 0.05 + mouth * 0.5, 0.03 + mouth * 0.3],
               "MawGlow", seg=20)
    rr = random.Random(7)
    for i in range(22):  # zęby górne (w dół) i dolne (w górę), nierówne, krokodyle
        t = 0.05 + 0.9 * i / 21
        for sgn in (-1, 1):
            fi = t * 3
            k = min(int(fi), 2)
            f = fi - k
            w = lerp(UW[k], UW[k + 1], f) * 0.93
            hu = lerp(UH[k], UH[k + 1], f)
            pu = upper[k].lerp(upper[k + 1], f)
            root = pu + Vector((0, sgn * w, -hu * 0.75))
            L = rr.uniform(0.18, 0.42) * (1.2 if i in (3, 4, 15) else 1.0)
            cone(b, root, root + Vector((0.03, -sgn * 0.04, -L)), 0.07, "Tooth", const((0.85, 0.8, 0.62)), seg=7)
            pl = lower[k].lerp(lower[k + 1], f)
            wl = w * 0.95
            root2 = pl + Vector((0, sgn * wl, 0)) + rot @ Vector((0, 0, 0.25))
            cone(b, root2, root2 + rot @ Vector((0.02, -sgn * 0.04, rr.uniform(0.15, 0.35))), 0.06, "Tooth", const((0.85, 0.8, 0.62)), seg=7)
    for sy in (-1, 1):  # oczy na czubku głowy
        e = Vector((3.0, 0.82 * sy, 2.0))
        lsphere(b, e, 0.5, "BogSkin", scale=(1.0, 1.0, 0.85), color=skin)
        out = Vector((0.55, 0.65 * sy, 0.3)).normalized()
        lsphere(b, e + out * 0.36, 0.27, "BogEye", rot=out.to_track_quat("Z", "Y").to_matrix(), scale=(1, 1, 0.45), seg=16)
        lsphere(b, e + out * 0.45, 0.2, "Eye", rot=out.to_track_quat("Z", "Y").to_matrix(), scale=(0.2, 1.0, 0.35), seg=10)
        tube(b, [e + Vector((-0.45, 0, 0.3)), e + Vector((0.05, 0.2 * sy, 0.5)), e + Vector((0.5, 0.05 * sy, 0.32))], [0.13, 0.17, 0.09],
             "BogSkin", seg=10, color=skin)
        lsphere(b, Vector((5.3, 0.28 * sy, 1.36)), 0.14, "BogSkin", scale=(1, 1, 0.7), color=skin)
    for k in range(14):  # guzowate płyty na grzbiecie (dwa rzędy)
        x = 1.9 - k * 0.5
        t = k / 13
        fi = (x - spine[0].x) / (spine[-1].x - spine[0].x) * 6
        i = max(0, min(int(fi), 5))
        f = clamp01(fi - i)
        top = spine[i].lerp(spine[i + 1], f).z + lerp([0.1, 0.35, 0.72, 0.95, 1.0, 0.9, 0.8][i], [0.1, 0.35, 0.72, 0.95, 1.0, 0.9, 0.8][i + 1], f)
        for sgn in (-1, 1):
            y = sgn * lerp(0.45, 0.12, t)
            hgt = lerp(0.75, 0.2, t) * rr.uniform(0.8, 1.15)
            base = Vector((x, y, top - 0.12))
            lathe(b, [(lerp(0.42, 0.16, t), 0.0), (lerp(0.34, 0.13, t), hgt * 0.4), (lerp(0.2, 0.07, t), hgt * 0.8), (0.0, hgt)],
                  "BogSkin", Matrix.Translation(base) @ Matrix.Rotation(rr.uniform(-0.25, 0.25), 4, "X") @ Matrix.Rotation(-0.2, 4, "Y"), 10,
                  lambda u, v, p: (0.07 + 0.2 * u * u, 0.08 + 0.18 * u * u, 0.04 + 0.08 * u * u, 0.0),
                  lambda q, u, v: q + q.normalized() * 0.09 * pnoise(q * 5))
    for (sh, el, ft) in ((Vector((1.4, 1.15, 1.0)), Vector((1.9, 1.85, 0.55)), Vector((2.2, 2.0, 0.0))),
                         (Vector((-2.2, 1.15, 0.9)), Vector((-2.6, 1.95, 0.5)), Vector((-2.4, 2.15, 0.0)))):
        for sy in (-1, 1):
            m = Vector((1, sy, 1))
            s_, e_, f_ = Vector((sh.x, sh.y * sy, sh.z)), Vector((el.x, el.y * sy, el.z)), Vector((ft.x, ft.y * sy, ft.z))
            tube(b, [s_, e_, f_], [0.5, 0.36, 0.26], "BogSkin", seg=14, color=legc)
            for t in range(4):
                a = math.radians(-50 + t * 33)
                toe = f_ + Vector((math.cos(a) * 0.65, math.sin(a) * 0.65 * sy, 0.0))
                tube(b, [f_, toe], [0.12, 0.06], "BogSkin", seg=7, color=skin)
                cone(b, toe, toe + Vector((math.cos(a) * 0.15, math.sin(a) * 0.15 * sy, -0.05)), 0.05, "Tooth", const((0.3, 0.27, 0.2)), seg=6)

            def web(u, v, f_=f_, sy=sy):
                a = math.radians(lerp(-50, 49, v))
                return f_ + Vector((math.cos(a) * 0.6 * u, math.sin(a) * 0.6 * u * sy, 0.02))

            b.grid(web, 2, 8, "BogSkin", color=skin)
    return b.finish(name)


def mud_plume(name, center, r=2.5, seed=3):
    b = Builder([])
    rr = random.Random(seed)
    for i in range(110):
        a = rr.uniform(0, math.tau)
        d = rr.uniform(0.6, 1.1) * r
        z = rr.uniform(0.0, 1.0) ** 1.8 * r * 1.3
        lsphere(b, center + Vector((math.cos(a) * d * (1 + z / (r * 3)), math.sin(a) * d * (1 + z / (r * 3)), z)), rr.uniform(0.05, 0.2),
                "MudBlob", scale=(1, 1, rr.uniform(1.0, 2.5)), seg=7, deform=lambda q, u, v: q + q.normalized() * 0.3 * pnoise(q * 3))
    return b.finish(name)


def bulge_ring(name, center, r=1.6):
    """Zapowiedź wynurzenia w fazie 2: błoto wybrzusza się kręgiem pod graczem, bańki."""
    b = Builder([])
    b.grid(lambda u, v: center + Vector((math.cos(v * math.tau) * r * (0.4 + 0.6 * u), math.sin(v * math.tau) * r * (0.4 + 0.6 * u),
                                         0.25 * math.sin(u * math.pi))), 6, 40, "MudSk")
    rr = random.Random(2)
    for i in range(12):
        a = rr.uniform(0, math.tau)
        lsphere(b, center + Vector((math.cos(a) * r * 0.5, math.sin(a) * r * 0.5, 0.12)), rr.uniform(0.05, 0.12), "Splash", seg=6)
    return b.finish(name)


# ------------------------------------------------------------------ przedmioty

def waders(name):
    """Waders: gumowe spodniobuty po pierś na szelkach, wiszą na stojaku (brak spowolnienia w płyciźnie,
    pijawki się nie przysysają)."""
    b = Builder([])
    olive = (0.2, 0.26, 0.12)
    dark = (0.07, 0.08, 0.05)
    for sy in (-1, 1):
        y = 0.13 * sy
        tube(b, [Vector((0.0, y, 0.18)), Vector((0.03, y, 0.55)), Vector((0.0, y * 0.9, 0.92))], [0.105, 0.1, 0.13], "Rubber", seg=14,
             color=const(olive))
        lathe(b, [(0.0, 0.0), (0.12, 0.0), (0.13, 0.06), (0.115, 0.22), (0.0, 0.23)], "Rubber",
              Matrix.Translation((0.06, y, 0.0)) @ Matrix.Diagonal((1.7, 1.0, 1.0, 1)), 14, const(dark))
    ellip_tube(b, [Vector((0, 0, 0.85)), Vector((0, 0, 1.1)), Vector((0.01, 0, 1.36))], [0.27, 0.25, 0.22], [0.15, 0.14, 0.12], "Rubber",
               color=const(olive), seg=18)
    for sy in (-1, 1):
        for fx in (1, -1):
            tube(b, [Vector((0.11 * fx, 0.14 * sy, 1.34)), Vector((0.06 * fx, 0.12 * sy, 1.55)), Vector((0.0, 0.08 * sy, 1.66))], [0.022] * 3,
                 "Rubber", seg=5, color=const((0.4, 0.3, 0.15)))
        lsphere(b, Vector((0.12, 0.14 * sy, 1.34)), 0.03, "Metal", seg=8)
    return b.finish(name)


def stand(name, h=1.6):
    b = Builder([])
    tube(b, [Vector((0, 0, 0)), Vector((0, 0, h))], [0.04, 0.035], "Plank", seg=8, color=const((0.35, 0.25, 0.17)))
    tube(b, [Vector((0, -0.3, h)), Vector((0, 0.3, h))], [0.03, 0.03], "Plank", seg=8, color=const((0.35, 0.25, 0.17)))
    for a in range(3):
        an = a / 3 * math.tau
        tube(b, [Vector((0, 0, 0.3)), Vector((math.cos(an) * 0.35, math.sin(an) * 0.35, 0))], [0.025, 0.02], "Plank", seg=6,
             color=const((0.35, 0.25, 0.17)))
    return b.finish(name)


def bog_iron(name, film=True):
    """Złoże rudy darniowej: rdzawoczarne bryły na dnie; nad nim na wodzie tęczowy, rdzawy kożuch (po nim je znajdujesz)."""
    b = Builder([])
    rr = random.Random(8)
    for i in range(7):
        c = Vector((rr.uniform(-0.6, 0.6), rr.uniform(-0.6, 0.6), rr.uniform(-0.1, 0.15)))
        lsphere(b, c, rr.uniform(0.15, 0.32), "IronOre", scale=(1.2, 1.0, 0.7), seg=12,
                color=lambda u, v, p: (0.45, 0.2, 0.08, 0.0) if pnoise(p * 6) > 0.1 else (0.12, 0.08, 0.06, 0.0),
                deform=lambda p, u, v: p + p.normalized() * 0.2 * pnoise(p * 3))
    if film:
        b.grid(lambda u, v: Vector((math.cos(v * math.tau) * 1.3 * u * (1 + 0.25 * math.sin(v * 7 + 1)), math.sin(v * math.tau) * 1.0 * u
                                    * (1 + 0.2 * math.sin(v * 5)), 0.615)), 3, 40, "IronFilm")
    return b.finish(name)


def bone_meal(name):
    b = Builder([])

    def sack(p, u, v):
        return p + p.normalized() * 0.03 * pnoise(p * 8)

    lathe(b, [(0.0, 0.0), (0.28, 0.02), (0.32, 0.25), (0.28, 0.48), (0.12, 0.58), (0.08, 0.62), (0.14, 0.7), (0.0, 0.72)], "Burlap", Matrix(), 20,
          lambda u, v, p: (0.55, 0.45, 0.3, 0.0) if math.sin(v * 80 + u * 40) > 0 else (0.48, 0.38, 0.25, 0.0), sack)
    lathe(b, [(0.0, 0.0), (0.35, 0.0), (0.15, 0.12), (0.0, 0.16)], "Powder", Matrix.Translation((0.45, 0.1, 0)), 16)
    for k in range(3):
        tube(b, [Vector((0.35 + 0.1 * k, -0.2, 0.05)), Vector((0.55 + 0.1 * k, -0.1, 0.06))], [0.03, 0.03], "Powder", seg=6)
    return b.finish(name)


def honeybell_crop(name, stage):
    """Honeybell w bazie (3 etapy): rośnie z nasion z gniazda Bonepickera, daje miód."""
    b = Builder([])
    rr = random.Random(stage + 1)
    n = [3, 6, 9][stage]
    h = [0.25, 0.55, 0.85][stage]
    for k in range(n):
        a = rr.uniform(0, math.tau)
        p0 = Vector((math.cos(a) * 0.08, math.sin(a) * 0.08, 0))
        lean = Vector((math.cos(a), math.sin(a), 0)) * 0.15 * h
        top = p0 + Vector((0, 0, h * rr.uniform(0.7, 1.0))) + lean
        tube(b, [p0, p0 + Vector((0, 0, h * 0.6)), top], [0.012, 0.01, 0.007], "Sedge", seg=5, color=const((0.15, 0.25, 0.07)), cap_end=False)
        if stage >= 1:
            ribbon(b, lambda u, p0=p0, a=a: p0 + Vector((math.cos(a) * 0.25 * u, math.sin(a) * 0.25 * u, 0.15 * math.sin(u * 2.5))),
                   lambda u: 0.07 * (1 - u), Vector((-math.sin(a), math.cos(a), 0)), 3, "Sedge", const((0.14, 0.26, 0.07)))
        if stage == 2:
            bell = top + lean * 0.3 - Vector((0, 0, 0.07))
            lathe(b, [(0.0, 0.0), (0.025, -0.005), (0.055, -0.045), (0.065, -0.095), (0.075, -0.11), (0.06, -0.105)], "Honeybell",
                  Matrix.Translation(bell), 12, lambda u, v, p: (0.95, 0.6, 0.2, 0.2 + 0.3 * u))
    lathe(b, [(0.0, -0.02), (0.22, -0.02), (0.2, 0.03), (0.0, 0.05)], "Soil", Matrix(), 16, const((0.2, 0.14, 0.09)))
    return b.finish(name)


def rice_paddy(name):
    """Rice Paddy: grządka wodna w bazie (projekt od Bogmawa): rama z ziemi, woda, rzędy siewek ryżu."""
    b = Builder([])
    W, D = 2.0, 1.2
    for (a, c) in (((-W, -D), (W, -D)), ((W, -D), (W, D)), ((W, D), (-W, D)), ((-W, D), (-W, -D))):
        p0, p1 = Vector((a[0], a[1], 0.12)), Vector((c[0], c[1], 0.12))
        tube(b, [p0, p1], [0.15, 0.15], "Soil", seg=8, color=const((0.24, 0.17, 0.1)))
    b.grid(lambda u, v: Vector(((u - 0.5) * 2 * W, (v - 0.5) * 2 * D, 0.1)), 1, 1, "ShallowSk")
    rr = random.Random(3)
    for ix in range(9):
        for iy in range(5):
            x = -W + 0.35 + ix * (2 * W - 0.7) / 8
            y = -D + 0.3 + iy * (2 * D - 0.6) / 4
            for k in range(5):
                a = rr.uniform(0, math.tau)
                d = Vector((math.cos(a), math.sin(a), 0))
                h = rr.uniform(0.25, 0.42)
                ribbon(b, lambda u, x=x, y=y, d=d, h=h: Vector((x, y, 0.05)) + d * (0.08 * u * u) + Vector((0, 0, h * u)),
                       lambda u: 0.015 * (1 - u) + 0.003, Vector((-d.y, d.x, 0)), 3, "RiceLeaf", const((1, 1, 1)))
    return b.finish(name)


def marsh_map(name):
    b = Builder([])

    def col(u, v, p):
        c = Vector((0.82, 0.72, 0.5))
        if 0.3 < v < 0.36 or abs(math.sin(u * 9 + v * 3) * 0.15 + 0.5 - v) < 0.02:
            c = Vector((0.2, 0.3, 0.45))
        if (u - 0.7) ** 2 + (v - 0.65) ** 2 < 0.004:
            c = Vector((0.6, 0.15, 0.1))
        return (c.x, c.y, c.z, 0.0)

    b.grid(lambda u, v: Vector(((u - 0.5) * 0.6, (v - 0.5) * 0.4, 0.01 + 0.04 * max(0.0, (u - 0.85) / 0.15) ** 2)), 12, 8, "Parchment",
           color=col)
    tube(b, [Vector((0.3, -0.21, 0.06)), Vector((0.3, 0.21, 0.06))], [0.04, 0.04], "Parchment", seg=10, color=const((0.75, 0.65, 0.45)))
    return b.finish(name)


def honey_tea(name):
    b = Builder([])
    lathe(b, [(0.0, 0.0), (0.09, 0.0), (0.1, 0.02), (0.1, 0.16), (0.09, 0.16), (0.085, 0.03), (0.0, 0.03)], "Ceramic", Matrix(), 20,
          const((0.55, 0.42, 0.32)))
    b.grid(lambda u, v: Vector((math.cos(v * math.tau) * 0.085 * u, math.sin(v * math.tau) * 0.085 * u, 0.13)), 1, 20, "HoneyLiquid")
    tube(b, [Vector((0.1, 0, 0.12)), Vector((0.16, 0, 0.1)), Vector((0.1, 0, 0.05))], [0.012] * 3, "Ceramic", seg=6, color=const((0.55, 0.42, 0.32)))
    return b.finish(name)


def toxin_gland(name):
    b = Builder([])
    lsphere(b, Vector((0, 0, 0.1)), 0.1, "ToxicSac", scale=(1.3, 1.0, 0.8), seg=14)
    tube(b, [Vector((-0.12, 0, 0.1)), Vector((-0.2, 0.02, 0.05))], [0.03, 0.01], "FrogSkin", seg=6, color=const((0.3, 0.32, 0.12)))
    return b.finish(name)


# ------------------------------------------------------------------ przystań Sporekinów

def pier(name, length=10.0):
    """Pomost na palach nad wodą (deski), z pachołkami."""
    b = Builder([])
    rr = random.Random(4)
    for k in range(int(length / 0.32)):
        x = k * 0.32
        p0, p1 = Vector((x, -0.75, 0.72 + rr.uniform(-0.02, 0.02))), Vector((x, 0.75, 0.72 + rr.uniform(-0.02, 0.02)))
        tube(b, [p0, p1], [0.13, 0.13], "Plank", seg=4, color=const((0.32 + rr.uniform(-0.05, 0.05), 0.23, 0.15)))
    for k in range(int(length / 2.0) + 1):
        for sy in (-1, 1):
            p = Vector((k * 2.0, 0.8 * sy, -1.2))
            tube(b, [p, p + Vector((0, 0, 2.3))], [0.1, 0.09], "Plank", seg=8, color=const((0.2, 0.15, 0.1)))
    return b.finish(name)


def boat(name):
    b = Builder([])

    def hull(p, u, v):
        return Vector((p.x * 2.6, p.y, p.z))

    lathe(b, [(0.0, -0.35), (0.45, -0.3), (0.6, 0.0), (0.62, 0.12)], "Plank", Matrix(), 24,
          lambda u, v, p: (0.35, 0.24, 0.15, 0.0), hull)
    tube(b, [Vector((0.2, -0.6, 0.0)), Vector((0.2, 0.6, 0.0))], [0.04, 0.04], "Plank", seg=6, color=const((0.3, 0.2, 0.13)))
    tube(b, [Vector((-0.5, 0.3, 0.05)), Vector((1.8, 0.9, 0.35))], [0.025, 0.02], "Plank", seg=6, color=const((0.4, 0.3, 0.2)))
    return b.finish(name)


def net(name, a, c, drop=0.9):
    """Sieć rybacka rozwieszona między słupkami: siatka cienkich linek, zwisa pośrodku."""
    b = Builder([])

    def pt(u, v):
        return a.lerp(c, u) + Vector((0, 0, -drop * v - 0.3 * math.sin(u * math.pi) * v))

    for i in range(13):
        u = i / 12
        tube(b, [pt(u, k / 6) for k in range(7)], [0.008] * 7, "Net", seg=3, color=const((0.55, 0.5, 0.38)))
    for j in range(7):
        v = j / 6
        tube(b, [pt(k / 12, v) for k in range(13)], [0.008] * 13, "Net", seg=3, color=const((0.55, 0.5, 0.38)))
    return b.finish(name)


def lantern_post(name, h=2.0):
    b = Builder([])
    tube(b, [Vector((0, 0, -0.5)), Vector((0, 0, h)), Vector((0.35, 0, h + 0.1))], [0.05, 0.04, 0.03], "Plank", seg=6, color=const((0.25, 0.18, 0.12)))
    lsphere(b, Vector((0.38, 0, h - 0.15)), 0.12, "Lantern", scale=(1, 1, 1.3))
    return b.finish(name)


# ------------------------------------------------------------------ światło i render

def setup_render():
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = eng
            break
        except TypeError:
            pass
    try:
        scene.eevee.taa_render_samples = 16 if FAST else 48
        scene.eevee.use_raytracing = True
    except Exception:
        pass
    scene.render.resolution_x = 960 if FAST else 1800
    scene.render.resolution_y = 540 if FAST else 1000
    try:
        scene.view_settings.view_transform = "AgX"
        scene.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        pass
    w = bpy.data.worlds.new("MarshW")
    scene.world = w
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.62, 0.66, 0.54, 1)
    bg.inputs["Strength"].default_value = 0.9
    sun = bpy.data.lights.new("Key", "SUN")
    sun.energy = 3.4
    sun.color = (1.0, 0.86, 0.62)
    so = bpy.data.objects.new("Key", sun)
    scene.collection.objects.link(so)
    so.rotation_euler = (math.radians(48), 0, math.radians(-35))
    try:
        tree = bpy.data.node_groups.new("Comp", "CompositorNodeTree")
        scene.compositing_node_group = tree
        tree.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
        rl = tree.nodes.new("CompositorNodeRLayers")
        gl = tree.nodes.new("CompositorNodeGlare")
        out = tree.nodes.new("NodeGroupOutput")
        for sname, val in (("Type", "Bloom"), ("Threshold", 1.1), ("Strength", 0.35), ("Size", 0.5)):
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
    try:
        bpy.context.preferences.filepaths.file_preview_type = "NONE"
    except Exception:
        pass


shot = s1.shot
fill_light = s1.fill_light


# ------------------------------------------------------------------ arkusze (każdy w innym miejscu X)

def flat_marsh(x, y):
    """Teren arkuszy stworzeń: kępa z przodu, płycizna, głębszy kanał z tyłu."""
    h = -0.35 + 0.95 * max(0.0, 1 - math.hypot(x + 3, y + 3) / 5.5) ** 0.7 + 0.2 * pnoise(Vector((x * 0.3, y * 0.3, 1.0)))
    if y > 3:
        h -= min(1.6, (y - 3) * 0.6)
    return h


def sheet_creatures(ox):
    marsh_patch("CreatPatch", (ox, 0, 0), 34, flat_marsh)
    water_plane("CreatWater", (ox, 0, 0), 60)
    dress((0, 0), 15, flat_marsh, {"tussock": 14, "tussock_red": 5, "reeds": 9, "lily": 5, "honeybell": 3}, seed=3,
          avoid=((-1, -1, 2.5), (3, 1, 2.2), (-4, 2, 2), (6, 3, 2.5), (0, 4, 2.5)))
    dup(prop("blackroot"), (ox - 9, 9, -0.3), 0.3)
    dup(prop("knees"), (ox - 9, 9, 0), 0.0)
    dup(prop("weeper"), (ox + 10, 11, -0.3), 1.2)
    place(razorwing("Razorwing"), (ox - 3.6, 1.6, 1.9), math.radians(20), 1.6)
    place(razorwing("Razorwing2", flap=0.3), (ox - 5.2, 3.5, 2.6), math.radians(-40), 1.6)
    place(puffer_frog("PufferFrog"), (ox - 1.3, -1.0, flat_marsh(-1.3, -1.0)), math.radians(-60), 1.0)
    place(puffer_frog("PufferInflated", inflated=True), (ox + 0.6, 0.3, max(flat_marsh(0.6, 0.3), 0.0)), math.radians(-80), 1.0)
    place(toxic_cloud("ToxicDemo", Vector((0, 0, 0)), 0.9), (ox + 1.6, 1.2, 0.3))
    place(shoebill("Shoebill"), (ox + 4.2, 3.2, 0.0), math.radians(200))
    place(shoebill("ShoebillStrike", strike=True), (ox + 6.2, 1.6, 0.0), math.radians(160))
    place(basilisk("Basilisk"), (ox + 1.5, 6.5, 0.0), math.radians(200), 1.3)
    place(splash("BasSplash", [(0.3, -0.55, 0.6), (-0.15, 0.62, 0.5)]), (ox + 1.5, 6.5, 0.0), math.radians(200))
    place(leech_bed("LeechBed", Vector((0, 0, 0)), 2.2), (ox - 4.0, -2.0, 0.0))
    rig = farmer((ox - 2.2, -3.6, flat_marsh(-2.2, -3.6)), math.radians(195))
    lb = Builder([])  # pijawki przyssane do nóg i ręki farmera
    leech(lb, None, None, 0.6, 0.4, around=(Vector((ox - 2.2 + 0.1, -3.6, 0)), 0.15, flat_marsh(-2.2, -3.6) + 0.35))
    leech(lb, None, None, 0.55, 2.6, around=(Vector((ox - 2.2 - 0.1, -3.6, 0)), 0.15, flat_marsh(-2.2, -3.6) + 0.6))
    leech(lb, None, None, 0.45, 1.2, around=(Vector((ox - 2.2 + 0.32, -3.5, 0)), 0.09, flat_marsh(-2.2, -3.6) + 1.15))
    lb.finish("FarmerLeeches")
    fill_light((ox, -14, 6), (ox, 0, 1.2), 1200, 14, (1.0, 0.95, 0.85))
    shot((ox + 0.5, -11.5, 3.6), (ox + 0.8, 1.8, 1.6), 24, "marsh_stage1_1_creatures.png")
    shot((ox - 2.6, -6.4, 1.6), (ox - 3.0, -2.6, 0.6), 30, "marsh_stage1_1b_leeches.png")
    shot((ox + 7.5, -2.0, 2.2), (ox + 3.0, 5.0, 1.6), 26, "marsh_stage1_1c_shoebill_basilisk.png")


def sheet_bonepicker(ox):
    water_plane("BarrowWater", (ox, 0, 0), 120)
    mound, h = barrow_mound("Barrow")
    place(mound, (ox, 0, 0))
    spine_a, spine_b = Vector((-7, 3, 0)), Vector((6, -3, 0))
    d = (spine_b - spine_a).normalized()
    perp = Vector((-d.y, d.x, 0))
    rib_tip = None
    for k in range(7):
        t = (k + 0.5) / 7
        c = spine_a.lerp(spine_b, t)
        gz = h(c.x, c.y)
        s = lerp(1.0, 0.55, t)
        for sgn in (1, -1):
            kind = "rib_broken" if (k * 2 + (sgn > 0)) % 5 == 3 else "rib"
            o = dup(prop(kind), (ox + c.x, c.y, gz))
            # żebro z marsh_props: na zewnątrz +X, odchylenie do tyłu -Y, w górę +Z -> świat: na zewnątrz, ku ogonowi, w górę
            cols = (perp * sgn * s, -d * s, Vector((0, 0, s)))
            o.matrix_world = Matrix.Translation((ox + c.x, c.y, gz)) @ Matrix([c3[:] for c3 in cols]).transposed().to_4x4()
        if k == 0:
            rib_tip = Vector((ox + c.x, c.y, gz + 8.8))
    dress((0, 0), 16, lambda x, y: h(x, y) if h(x, y) > 0.7 else -1, {"heather": 30, "heather_pink": 18, "tussock_dry": 26, "bone": 10},
          seed=5, avoid=((0, 0, 1.5),))
    for i in range(8):  # rozrzucone kości
        a = i / 8 * math.tau
        dup(prop("bone"), (ox + math.cos(a) * 9, math.sin(a) * 7, h(math.cos(a) * 9, math.sin(a) * 7)), a, 1.4)
    place(nest("Nest"), (ox - 2.0, -6.0, h(-2.0, -6.0) - 0.1))
    place(bonepicker("BonepickerPerch"), (ox - 2.0, -6.0, h(-2.0, -6.0) + 0.1), math.radians(-70), 1.4)
    place(bonepicker("BonepickerDive", dive=True), (ox + 3.0, -11.0, 5.0), math.radians(220), 1.4)
    rig = farmer((ox + 4.0, -12.0, max(h(4.0, -12.0), 0.0)), math.radians(30))
    sh = Builder([])  # cień nurkującego sępa rośnie na ziemi (zapowiedź ataku)
    sh.grid(lambda u, v: Vector((math.cos(v * math.tau) * 1.6 * u, math.sin(v * math.tau) * 2.4 * u, 0.0)), 2, 32, "ShadowDecal")
    place(sh.finish("DiveShadow"), (ox + 3.6, -11.6, max(h(3.6, -11.6), 0.0) + 0.04), math.radians(40))
    dup(prop("blackroot_big"), (ox - 18, 6, -0.4), 0.5)
    dup(prop("weeper"), (ox + 17, 8, -0.3), 2.0)
    fill_light((ox, -24, 10), (ox, -4, 3), 2500, 20, (1.0, 0.95, 0.85))
    shot((ox + 4.0, -25.0, 6.0), (ox - 0.5, -7.0, 3.6), 26, "marsh_stage1_2_bonepicker.png")
    shot((ox + 1.5, -12.5, max(h(1.5, -12.5), 0.0) + 2.4), (ox - 2.0, -6.0, h(-2.0, -6.0) + 1.8), 32, "marsh_stage1_2b_bonepicker_close.png")


def arena_h(x, y):
    d = math.hypot(x, y)
    if d < 8:
        return -1.2 * (1 - (d / 8) ** 2) ** 0.6
    return 0.35 + 0.2 * pnoise(Vector((x * 0.3, y * 0.3, 2.0))) - max(0.0, d - 16) * 0.05


def sheet_bogmaw(ox):
    # faza 1: zasadzka z błotnego jeziora
    marsh_patch("ArenaPatch", (ox, 0, 0), 40, arena_h)
    mud = Builder([])
    mud.grid(lambda u, v: Vector((math.cos(v * math.tau) * 8.6 * u, math.sin(v * math.tau) * 8.6 * u, 0.03)), 3, 64, "MudSk")
    place(mud.finish("MudLake"), (ox, 0, 0))
    water_plane("ArenaWater", (ox, 0, 0), 80)
    for (x, y, s) in ((9, 4, 1.0), (10.5, -3, 0.7), (-9.5, 5, 1.1), (-6, -9, 0.8), (-4, -13, 1.2)):
        dup(prop("stump"), (ox + x, y, arena_h(x, y)), x, s)
    for i in range(10):
        a = i / 10 * math.tau + 0.3
        dup(prop("bone"), (ox + math.cos(a) * 10, math.sin(a) * 9, arena_h(math.cos(a) * 10, math.sin(a) * 9)), a, 0.8)
    dress((0, 0), 19, lambda x, y: arena_h(x, y) if math.hypot(x, y) > 14 else -5, {"tussock": 14, "reeds": 6}, seed=8)
    bm = bogmaw("BogmawLunge", mouth=0.8)
    bm.matrix_world = Matrix.Translation((ox - 1.5, 0.5, -1.0)) @ Matrix.Rotation(math.radians(5), 4, "Z") @ Matrix.Rotation(math.radians(-16), 4, "Y")
    place(splash("LungeSplash", [(0, 0, 3.2), (3.5, 1.0, 1.4)]), (ox - 1.5, 0.5, 0.0))
    rig = farmer((ox + 9.0, 1.5, arena_h(9.0, 1.5)), math.radians(95))
    fill_light((ox + 18, -16, 8), (ox, 0, 1.5), 3000, 18, (1.0, 0.92, 0.8))
    shot((ox + 5.0, -14.0, 4.5), (ox + 3.0, 0.5, 1.8), 26, "marsh_stage1_3_bogmaw_phase1.png")
    # widok z boku (do czytania sylwetki)
    side = bogmaw("BogmawSide", mouth=0.2)
    place(side, (ox + 60, 0, 0.0))
    marsh_patch("SidePatch", (ox + 60, 0, 0), 30, lambda x, y: 0.05 + 0.1 * pnoise(Vector((x * 0.3, y * 0.3, 1))))
    farmer((ox + 60 + 4.0, -3.5, 0.1), math.radians(170))
    fill_light((ox + 60, -16, 6), (ox + 60, 0, 1.5), 2500, 16, (1.0, 0.95, 0.88))
    shot((ox + 60 + 1.0, -17.0, 3.5), (ox + 60 + 0.5, 0.0, 1.4), 30, "marsh_stage1_3c_bogmaw_side.png")
    # faza 2: grzęzawisko, wynurzenie spod gracza, kępy jako bezpieczne wysepki
    ox2 = ox + 120
    marsh_patch("QuagPatch", (ox2, 0, 0), 40, lambda x, y: 0.35 if math.hypot(x, y) > 15 else -0.3)
    q = Builder([])
    q.grid(lambda u, v: Vector((math.cos(v * math.tau) * 15.5 * u, math.sin(v * math.tau) * 15.5 * u,
                               0.05 + 0.06 * pnoise(Vector((math.cos(v * math.tau) * u * 4, math.sin(v * math.tau) * u * 4, 1))))), 8, 80, "MudSk")
    place(q.finish("Quagmire"), (ox2, 0, 0))
    for (x, y) in ((6, -5), (-4, -7), (9, 4), (-8, 3), (2, 9), (-2, -1.5)):
        isl = Builder([])
        lathe(isl, [(0.0, 0.0), (1.3, 0.0), (1.1, 0.35), (0.6, 0.5), (0.0, 0.55)], "MarshGround", Matrix(), 18, const((0.14, 0.18, 0.07)))
        place(isl.finish("Island"), (ox2 + x, y, 0.0))
        dup(prop("tussock"), (ox2 + x, y, 0.45), x, 1.0)
    bm2 = bogmaw("BogmawErupt", mouth=0.9)
    bm2.matrix_world = Matrix.Translation((ox2 + 1.0, 1.0, -2.5)) @ Matrix.Rotation(math.radians(-63), 4, "Z") @ Matrix.Rotation(math.radians(-50), 4, "Y")
    place(mud_plume("Plume", Vector((0, 0, 0)), 3.2), (ox2 + 1.0, 1.0, 0.0))
    place(bulge_ring("Bulge", Vector((0, 0, 0)), 1.6), (ox2 + 3.0, -6.5, 0.05))
    farmer((ox2 + 6.0, -5.0, 0.5), math.radians(150))
    fill_light((ox2 + 16, -16, 8), (ox2, 0, 2), 3000, 18, (1.0, 0.92, 0.8))
    shot((ox2 + 14.0, -14.0, 5.0), (ox2 + 1.5, -0.5, 2.6), 26, "marsh_stage1_3b_bogmaw_phase2.png")


def sheet_pier(ox):
    def island(x, y):
        return 0.95 * max(0.0, 1 - math.hypot(x / 1.3, y) / 7) ** 0.7 - 0.4 + 0.15 * pnoise(Vector((x * 0.4, y * 0.4, 1.0)))

    marsh_patch("PierPatch", (ox, 0, 0), 36, island)
    water_plane("PierWater", (ox, 0, 0), 70)
    place(pier("Pier", 10.0), (ox + 3.0, -1.0, 0.0), 0.0)
    place(s1.stilt_hut("HutA", 2.4, 1.6), (ox - 2.5, 1.8, 0.0), 0.4)
    place(s1.stilt_hut("HutB", 2.0, 1.3), (ox + 9.5, 2.6, -0.6), -0.6)
    place(s1.walkway("WalkA", Vector((ox + 8.0, -0.5, 0.75)), Vector((ox + 9.5, 1.6, 1.4)), 0.2, 1.0), (0, 0, 0))
    place(boat("Boat"), (ox + 7.0, -3.0, 0.12), 0.15)
    place(boat("Boat2"), (ox + 11.5, -2.0, 0.12), -0.4)
    place(net("Net", Vector((ox + 4.0, 0.0, 1.8)), Vector((ox + 7.0, 0.0, 1.8))), (0, 0, 0))
    for (x, y) in ((ox + 3.0, -1.8), (ox + 13.0, -1.8), (ox - 0.5, -2.5)):
        place(lantern_post("Post"), (x, y, 0.75 if x > ox + 2 else island(x - ox, y)))
    kin = [s1.sporekin("Kin0", 0, 1), s1.sporekin("Kin1", 1, 2), s1.sporekin("Kin2", 2, 3), s1.sporekin("Trader", 3, 4, lantern=True)]
    for o, (x, y, z, a) in zip(kin, ((ox + 5.0, -0.6, 0.8, 200), (ox + 1.0, 0.0, island(1.0, 0.0), 160), (ox + 10.5, -0.9, 0.8, 220),
                                     (ox + 2.6, -0.5, 0.8, 190))):
        place(o, (x, y, z), math.radians(a))
    dress((0, 0), 14, island, {"tussock": 12, "reeds": 10, "lily": 6, "honeybell": 4}, seed=6,
          avoid=((3, -1, 2.0), (-2.5, 1.8, 2.0), (8, -1, 3), (11, 2, 2)))
    dup(prop("weeper"), (ox - 8.0, 6.0, island(-8.0, 6.0) - 0.2), 0.5)
    dup(prop("blackroot"), (ox + 16, 7, -0.4), 2.0)
    farmer((ox - 1.5, -3.5, island(-1.5, -3.5)), math.radians(20))
    fill_light((ox, -14, 6), (ox + 3, 0, 1.5), 1500, 14, (1.0, 0.92, 0.8))
    shot((ox + 2.0, -13.0, 3.8), (ox + 3.5, 0.5, 1.4), 26, "marsh_stage1_4_pier.png")


def sheet_items(ox):
    def ground(x, y):
        return 0.1 if y < 1.5 else -0.4

    marsh_patch("ItemPatch", (ox, 0, 0), 20, ground, res=40)
    water_plane("ItemWater", (ox, 0, 0), 30)
    farmer((ox - 3.2, -0.4, 0.1), math.radians(200))
    place(stand("Stand"), (ox - 1.8, 0.2, 0.1))
    place(waders("Waders"), (ox - 1.8, 0.05, 0.1 + 0.0), 0.2, 0.95)
    place(bog_iron("BogIronNode", film=True), (ox + 0.2, 2.6, -0.6))
    place(bog_iron("BogIronLump", film=False), (ox - 0.4, -0.6, 0.15), 0.4, 0.35)
    place(bone_meal("BoneMeal"), (ox + 0.6, -0.4, 0.1), -0.3)
    for i in range(3):
        place(honeybell_crop("Honeybell%d" % i, i), (ox + 1.8 + i * 0.7, -0.6, 0.1))
    place(rice_paddy("RicePaddy"), (ox + 4.6, 0.6, 0.0), 0.0, 0.6)
    place(marsh_map("Map"), (ox - 0.9, -1.4, 0.12), 0.3)
    place(honey_tea("Tea"), (ox + 0.1, -1.5, 0.1), 0.0, 1.4)
    place(toxin_gland("Gland"), (ox + 1.0, -1.6, 0.1), 0.5, 1.4)
    fill_light((ox, -8, 4), (ox, 0, 0.6), 900, 8, (1.0, 0.95, 0.88))
    shot((ox + 0.8, -7.0, 2.6), (ox + 0.8, 0.4, 0.5), 30, "marsh_stage1_5_items.png")


def sheet_deep(ox):
    def pool(x, y):
        d = math.hypot(x, y)
        return lerp(-2.6, 0.4, smooth_(4.0, 11.0, d)) + 0.15 * pnoise(Vector((x * 0.3, y * 0.3, 1)))

    marsh_patch("DeepPatch", (ox, 0, 0), 36, pool)
    water_plane("DeepWater", (ox, 0, 0), 60)
    place(bog_iron("Film1", film=True), (ox + 1.5, 1.0, -0.62))
    place(bog_iron("Film2", film=True), (ox - 3.0, 3.5, -0.62), 1.0, 0.8)
    rig = farmer((ox + 0.2, -0.8, -1.15), math.radians(160))
    lb = Builder([])
    for i, (dx, dy, a) in enumerate(((0.6, -1.4, 0.4), (-0.6, -0.4, 2.0), (1.2, 0.2, -0.5))):
        leech(lb, Vector((ox + dx, dy, -0.04)), Vector((math.cos(a), math.sin(a), 0)), 0.6, i, arch=0.1)
    lb.finish("PoolLeeches")
    place(leech_bed("DeepBed", Vector((0, 0, 0)), 2.0), (ox - 2.5, -2.5, 0.0))
    crate = Builder([])
    lathe(crate, [(0.0, -0.4), (0.6, -0.4), (0.6, 0.4), (0.0, 0.4)], "Metal", Matrix.Rotation(0.4, 4, "X"), 4, const((0.4, 0.42, 0.45)))
    place(crate.finish("SunkenCrate"), (ox - 4.5, -0.5, -0.15), 0.6)
    place(shoebill("ShoebillDeep"), (ox + 8.5, 5.0, 0.0), math.radians(210))
    place(razorwing("RazorDeep"), (ox + 3.0, 3.0, 2.4), math.radians(150), 1.3)
    dress((0, 0), 16, pool, {"tussock": 14, "reeds": 10, "lily": 6}, seed=9, avoid=((0, 0, 9.0),))
    dup(prop("blackroot_big"), (ox + 12, 9, -0.4), 1.0)
    dup(prop("knees"), (ox + 11, 8, 0), 0.0)
    dup(prop("weeper"), (ox - 12, 8, -0.2), 0.0)
    fill_light((ox, -12, 5), (ox, 0, 0.5), 1500, 14, (1.0, 0.92, 0.85))
    shot((ox + 1.5, -8.5, 2.4), (ox + 0.0, 1.5, 0.2), 28, "marsh_stage1_6_deep_pool.png")


def smooth_(e0, e1, x):
    t = clamp01((x - e0) / (e1 - e0))
    return t * t * (3 - 2 * t)


def main():
    setup_render()
    table = {"creatures": sheet_creatures, "bonepicker": sheet_bonepicker, "bogmaw": sheet_bogmaw, "pier": sheet_pier,
             "items": sheet_items, "deep": sheet_deep}
    for i, key in enumerate(ALL_SHEETS):
        if key in SHEETS:
            table[key](i * 400.0)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "source", "marsh_stage1_sketch.blend"))


if __name__ == "__main__":
    main()
