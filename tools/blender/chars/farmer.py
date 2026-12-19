"""Farmer v2 (etap 4 planu postaci, docs/Postacie_plan.md): części modelu na szkielecie z kontraktu, proporcje A.

Zostaje z farmera v1: bańka D z bursztynowym wizjerem, kapelusz nisko na bańce, kremowa koszula, niebieskie ogrodniczki,
czerwona chustka i wstążka, żółte guziki, oliwkowy plecak ze świecącą kapsułą nasion, rurka powietrza do kołnierza,
gadżety na nadgarstkach, jasnobrązowe rękawice, brązowe buty. Bez twarzy pod nieprzezroczystą bańką.
Materiały (6): tkanina i twarde części z kolorem w wierzchołkach (`Col`), słoma, skorupa hełmu, wizjer, blask.

Warianty detalu (szkic 4a):
  A - v1 dopracowany: napierśnik z kieszenią i ołówkiem, szelki z klamrami, łaty na kolanach, kieszeń z tyłu,
      przeszycia, mankiety, buty z podeszwą, noskami i sznurówkami, plecak z kapsułą, kieszeniami i wentylacją,
  B - polowy: A + pas z sakwami (kielnia, nasiona), nakolanniki, podwinięte rękawy (pod spodem kombinezon),
      większy plecak ze zwiniętym wężem i anteną, szelki plecaka,
  C - pionier: A + pikowane rękawy, naramienniki, dwa wskaźniki na napierśniku, plecak z dwoma zbiornikami
      i dwiema rurkami, grubsze buty ze świecącym paskiem.
Model do gry (4b): build_model() - wariant z ciałem uproszczonym do BODY_TRIS, wygładzonymi wagami i zużyciem
w kolorze, wszystko w jednej siatce; kości sprężyste: plecak, kapelusz, rurka, końce chustki (B: antena, sakwy).
Przód -Y, Z w górę, lewa strona +X (Blender), poza T (szkielet z chars/skeleton.py).
"""
import math
import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

from . import helmet, meshkit as mk, skeleton as sk, skin
from .skin import BODY

P = sk.FARMER_A
VARIANTS = ("A", "B", "C")

## Kolory (liniowe), z materiałów farmera v1 i nowe odcienie do detali.
COLORS = {
    "suit": (0.88, 0.85, 0.78), "suit_dk": (0.7, 0.66, 0.58), "under": (0.2, 0.24, 0.28),
    "overalls": (0.22, 0.38, 0.66), "overalls_dk": (0.14, 0.26, 0.48), "stitch": (0.85, 0.72, 0.35),
    "boots": (0.35, 0.22, 0.14), "boots_dk": (0.23, 0.14, 0.08), "sole": (0.1, 0.085, 0.075),
    "gloves": (0.55, 0.36, 0.2), "gloves_dk": (0.4, 0.26, 0.14),
    "red": (0.8, 0.18, 0.15), "yellow": (0.98, 0.75, 0.2),
    "olive": (0.42, 0.5, 0.24), "olive_dk": (0.27, 0.32, 0.15), "dark": (0.1, 0.1, 0.12),
    "gray": (0.45, 0.47, 0.52), "metal": (0.62, 0.64, 0.68), "pad": (0.84, 0.85, 0.87),
    "leather": (0.32, 0.2, 0.11), "wood": (0.58, 0.4, 0.22),
}


def C(name, glow=0.0):
    return (*COLORS[name], glow)


## Części z materiałem blasku: biel w wierzchołkach (kolor i emisja z materiału), alfa 1 = maska świecenia.
GLOW = (1.0, 1.0, 1.0, 1.0)


HEAD_C = Vector((0, 0, P["head"] + P["head_len"] / 2))  # środek głowy; bańka 2,5 cm niżej
NECK_BOTTOM = 1.318  # dół pierścienia bańki na kołnierzu
HAT_Z = 1.68  # rondo kapelusza: tu bańka ma promień główki kapelusza (kapelusz siedzi na bańce)


def _bezier(p0, p1, p2, n):
    p0, p1, p2 = Vector(p0), Vector(p1), Vector(p2)
    return [p0 * (1 - t) ** 2 + p1 * 2 * t * (1 - t) + p2 * t * t for t in (k / (n - 1) for k in range(n))]


## Rurka powietrza: od lewego górnego rogu plecaka łukiem do kołnierza.
HOSE = _bezier((0.11, 0.2, 1.37), (0.2, 0.15, 1.45), (0.115, 0.075, 1.325), 18)
CHAINS = {
    "Backpack": ("UpperChest", [(0, 0.2, 1.37), (0, 0.2, 1.2), (0, 0.2, 1.03)]),
    "Hat": ("Head", [(0, 0, HAT_Z), (0, 0, HAT_Z + 0.05), (0, 0, HAT_Z + 0.1)]),
    "Hose": ("Spring_Backpack_01", [tuple(HOSE[k]) for k in (0, 4, 8, 12, 17)]),
    "ScarfL": ("Neck", [(0.012, -0.152, 1.262), (0.03, -0.163, 1.198)]),
    "ScarfR": ("Neck", [(-0.01, -0.152, 1.262), (-0.028, -0.161, 1.205)]),
    "Antenna": ("Spring_Backpack_01", [(-0.11, 0.23, 1.37), (-0.115, 0.233, 1.5), (-0.12, 0.236, 1.63)]),
    "PouchL": ("Hips", [(0.19, -0.04, 0.99), (0.19, -0.04, 0.87)]),
    "PouchR": ("Hips", [(-0.19, -0.04, 0.99), (-0.19, -0.04, 0.875)]),
}


def springs(variant):
    """Łańcuchy Spring_ dla wariantu (antena i sakwy tylko w B): [(nazwa, rodzic, punkty)] dla skeleton.build."""
    names = ["Backpack", "Hat", "Hose", "ScarfL", "ScarfR"] + (["Antenna", "PouchL", "PouchR"] if variant == "B" else [])
    return [("Spring_" + n, CHAINS[n][0], CHAINS[n][1]) for n in names]


## Szkic buduje jeden szkielet dla wszystkich wariantów: wszystkie łańcuchy.
SPRINGS = [("Spring_" + n, parent, pts) for n, (parent, pts) in CHAINS.items()]
## Budżet ciała (trójkąty po uproszczeniu siatki z metakul) w modelu do gry.
BODY_TRIS = {"Farmer_Suit": 6200, "Farmer_Overalls": 5800, "Farmer_Gloves": 2800, "Farmer_Boots": 1900}


def vc_mat(name, rough, metal=0.0):
    """Materiał z kolorem z atrybutu `Col` (wiele kolorów w jednym materiale = mniej wywołań rysowania)."""
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    vc = next((n for n in nt.nodes if n.type == "VERTEX_COLOR"), None) or nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    nt.links.new(vc.outputs["Color"], b.inputs["Base Color"])
    return m


def materials():
    hm = helmet.materials()
    return {
        "cloth": vc_mat("PL2_Cloth", 0.85),
        "hard": vc_mat("PL2_Hard", 0.42, 0.12),
        "straw": helmet.mat("PL2_Straw", (0.93, 0.79, 0.42), 0.75),
        "shell": hm["white"],
        "visor": hm["amber"],
        "glow": helmet.mat("PL2_Glow", (0.45, 1.0, 0.35), 0.3, emit=(0.45, 1.0, 0.35), strength=3.0),
    }


class Surface:
    """Powierzchnia ciała (siatki w pozie spoczynkowej) do kładzenia detali: rzuty promieni i najbliższy punkt."""

    def __init__(self, objs):
        bm = bmesh.new()
        for o in objs:
            tmp = bmesh.new()
            tmp.from_mesh(o.data)
            tmp.transform(o.matrix_world)
            me = bpy.data.meshes.new("_tmp")
            tmp.to_mesh(me)
            tmp.free()
            bm.from_mesh(me)
            bpy.data.meshes.remove(me)
        self.tree = BVHTree.FromBMesh(bm)
        bm.free()

    def ray(self, origin, direction):
        loc, nrm, _i, _d = self.tree.ray_cast(Vector(origin), Vector(direction).normalized())
        return (loc, nrm) if loc is not None else (Vector(origin), -Vector(direction).normalized())

    def near(self, p):
        loc, nrm, _i, _d = self.tree.find_nearest(Vector(p))
        return loc, nrm


def _sp(w, k):
    return math.copysign(abs(w) ** k, w) if w else 0.0


def panel(kit, surf, center, half, thick, bone, m, color, side=-1, e=0.3, rings=5, seg=28, lift=0.0015, stitch=None):
    """Łata, kieszeń, napierśnik: zaokrąglony prostokąt (x, z) położony na ciele promieniami z przodu (side=-1)
    albo z tyłu (side=1), grubość `thick`. stitch: kolor przeszycia wzdłuż brzegu (cienka rurka)."""
    cx, cz = center
    hx, hz = half
    rings, seg = kit.n(rings, 2), kit.n(seg, 12)
    outer, inner = [], []
    for k in range(rings + 1):
        s = k / rings
        o_ring, i_ring = [], []
        for j in range(seg if k else 1):
            a = 2 * math.pi * j / seg
            x = cx + _sp(math.cos(a), e) * hx * s
            z = cz + _sp(math.sin(a), e) * hz * s
            p, n = surf.ray((x, side * 1.5, z), (0, -side, 0))
            o_ring.append(p + n * (thick + lift))
            i_ring.append(p + n * lift)
        outer.append(o_ring)
        inner.append(i_ring)
    kit.rings(outer + inner[::-1], bone, m, color)
    if stitch:
        pts = []
        for j in range(seg + 1):
            a = 2 * math.pi * j / seg
            x = cx + _sp(math.cos(a), e) * (hx - 0.008)
            z = cz + _sp(math.sin(a), e) * (hz - 0.008)
            p, n = surf.ray((x, side * 1.5, z), (0, -side, 0))
            pts.append(p + n * (thick + lift + 0.0005))
        kit.tube(pts, 0.0022, bone, m, seg=5, color=stitch, caps=False)


def decal_disc(kit, surf, origin, direction, radius, thick, bone, m, color, rings=3, seg=20, lift=0.0015):
    """Okrągła naszywka położona na ciele promieniami z punktu `origin` w kierunku `direction`."""
    d = Vector(direction).normalized()
    u = d.orthogonal().normalized()
    w = d.cross(u)
    rings, seg = kit.n(rings, 2), kit.n(seg, 10)
    outer, inner = [], []
    for k in range(rings + 1):
        o_ring, i_ring = [], []
        for j in range(seg if k else 1):
            a = 2 * math.pi * j / seg
            p, n = surf.ray(Vector(origin) + (u * math.cos(a) + w * math.sin(a)) * radius * k / rings, d)
            o_ring.append(p + n * (thick + lift))
            i_ring.append(p + n * lift)
        outer.append(o_ring)
        inner.append(i_ring)
    kit.rings(outer + inner[::-1], bone, m, color)


def snapped(surf, pts, out):
    """Punkty przeniesione na powierzchnię (najbliższy punkt) i odsunięte o `out` wzdłuż normalnej;
    zwraca (punkty, normalne)."""
    res, nrms = [], []
    for p in pts:
        loc, nrm = surf.near(p)
        res.append(loc + nrm * out)
        nrms.append(nrm)
    return res, nrms


# ---------------------------------------------------------------- ciało (metakule, wagi z odległości)

def _scale(c, k):
    return (c[0] * k, c[1] * k, c[2] * k, c[3])


def _mix(c, t, k):
    return (c[0] + (t[0] - c[0]) * k, c[1] + (t[1] - c[1]) * k, c[2] + (t[2] - c[2]) * k, c[3])


def wear_overalls(p, n, c):
    """Ogrodniczki: plamistość tkaniny, brud na dole nogawek, ciemniejsze siedzenie, wyblakłe góry fałd."""
    k = mk.mottle(p, 16, 0.05)
    if p.z < 0.38:
        k *= 1 - 0.24 * (1 - p.z / 0.38)
    if p.y > 0.07 and 0.8 < p.z < 0.97:
        k *= 0.92
    if n.z > 0.6:
        k *= 1.05
    return _scale(c, k)


def wear_suit(p, n, c):
    """Koszula: plamistość, cień pod spodem rękawów i pod pachami."""
    k = mk.mottle(p, 18, 0.035)
    if n.z < -0.4:
        k *= 0.9
    return _scale(c, k)


def wear_gloves(p, n, c):
    """Rękawice: ciemniejsze wnętrze dłoni (w pozie T dłoń w dół), wytarte grzbiety palców."""
    k = mk.mottle(p, 30, 0.06)
    if n.z < -0.3:
        k *= 0.82
    elif n.z > 0.5:
        k *= 1.08
    return _scale(c, k)


def wear_boots(p, n, c):
    """Buty: kurz przy podeszwie, przetarte noski."""
    c = _scale(c, mk.mottle(p, 24, 0.06))
    if p.z < 0.07:
        c = _mix(c, (0.52, 0.44, 0.36), 0.32 * (1 - p.z / 0.07))
    if p.y < -0.12 and n.z > 0.3:
        c = _scale(c, 1.15)
    return c


def body(rig, J, v, mats, fine=False):
    arms = {s: (J[s + "UpperArm"], J[s + "LowerArm"], J[s + "Hand"]) for s in ("Left", "Right")}
    suit = [("ELLIPSOID", (0, 0.005, 1.215), (0.228, 0.135, 0.105)),
            ("ELLIPSOID", (0, -0.005, 1.105), (0.2, 0.136, 0.12))]
    for s, sx in (("Left", 1), ("Right", -1)):
        sh, el, wr = arms[s]
        end = wr - Vector((0.03 * sx, 0, 0))
        suit += [("BALL", sh, 0.088), ("CAPSULE", sh, el, 0.078), ("BALL", sh.lerp(el, 0.5), 0.086),
                 ("BALL", el, 0.071), ("CAPSULE", el, end, 0.064), ("BALL", el.lerp(end, 0.4), 0.069),
                 ("BALL", el + Vector((0, -0.042, -0.006)), 0.04),  # fałda w zgięciu łokcia
                 ("ELLIPSOID", (0.2 * sx, 0.0, 1.16), (0.06, 0.095, 0.075))]  # pacha: łagodne przejście ramienia w tułów
    suit_o = mk.metaball_mesh("Farmer_Suit", suit, color=C("suit"), material=mats["cloth"])
    if v == "B":  # podwinięte rękawy: od łokcia kombinezon spod koszuli
        attr = suit_o.data.color_attributes["Col"]
        for vert, d in zip(suit_o.data.vertices, attr.data):
            if abs(vert.co.x) > abs(arms["Left"][1].x) + 0.035:
                d.color = C("under")
    arm_bones = [s + n for s in ("Left", "Right") for n in ("Shoulder", "UpperArm", "LowerArm", "Hand")]
    _finish_body(suit_o, rig, ["Spine", "Chest", "UpperChest", "Neck"] + arm_bones, wear_suit, fine,
                 fix=lambda o: _armpit_weights(o, J))

    over = [("ELLIPSOID", (0, 0.008, 0.89), (0.2, 0.15, 0.13)),
            ("ELLIPSOID", (0, -0.008, 1.0), (0.186, 0.142, 0.11))]
    for s in ("Left", "Right"):
        hip, knee = J[s + "UpperLeg"], J[s + "LowerLeg"]
        bottom = Vector((hip.x, 0, 0.225))
        # Owalny przekrój (węższy w bok, głębszy przód-tył, jak udo farmera v1). Przy x nogi 0,11 szersza nogawka
        # łączyła uda błoną (pola metakul obu nóg sumują się pośrodku: przy 0,096 ok. 0,36 + miednica > próg 0,6);
        # błona rwała się w rozkroku (odwrócone ściany = dziury). Przy 0,085 pole pośrodku ok. 0,18: przerwa.
        for t in (0.0, 0.25, 0.5, 0.75):
            over.append(("ELLIPSOID", hip.lerp(knee, t), (0.086 - 0.006 * t, 0.115 - 0.01 * t, 0.11)))
        for t in (0.0, 0.33, 0.66, 1.0):
            over.append(("ELLIPSOID", knee.lerp(bottom, t), (0.077, 0.098, 0.1)))
        # Zebrana nogawka nad mankietem. (Fałda pod kolanem odpadła: w zgiętym kolanie cienka fałda zapadała się
        # i przebijała siatkę, widać było dziury.)
        over += [("ELLIPSOID", (hip.x, 0, 0.3), (0.08, 0.104, 0.03)), ("ELLIPSOID", (hip.x, 0, 0.36), (0.079, 0.101, 0.03))]
    over_o = mk.metaball_mesh("Farmer_Overalls", over, color=C("overalls"), material=mats["cloth"])
    leg_bones = [s + n for s in ("Left", "Right") for n in ("UpperLeg", "LowerLeg")]
    _finish_body(over_o, rig, ["Hips", "Spine", "Chest"] + leg_bones, wear_overalls, fine)

    gl = []
    for s, sx in (("Left", 1), ("Right", -1)):
        hand = J[s + "Hand"]
        gl += [("BALL", hand, 0.05), ("ELLIPSOID", hand + Vector((0.05 * sx, 0, -0.004)), (0.055, 0.058, 0.03))]
        for f in sk.FINGERS:
            segs = ("Metacarpal", "Proximal", "Distal") if f == "Thumb" else ("Proximal", "Intermediate", "Distal")
            pts = [J[s + f + q] for q in segs]
            pts.append(pts[2] + (pts[2] - pts[1]).normalized() * 0.02)
            r = 0.0195 if f == "Thumb" else 0.0172
            for k in range(3):
                gl.append(("CAPSULE", pts[k], pts[k + 1], r * (1 - 0.06 * k)))
    gl_o = mk.metaball_mesh("Farmer_Gloves", gl, resolution=0.008, color=C("gloves"), material=mats["cloth"])
    finger_bones = [s + f + q for s in ("Left", "Right") for f in sk.FINGERS
                    for q in (("Metacarpal", "Proximal", "Distal") if f == "Thumb" else ("Proximal", "Intermediate", "Distal"))]
    _finish_body(gl_o, rig, [s + n for s in ("Left", "Right") for n in ("LowerArm", "Hand")] + finger_bones, wear_gloves, fine,
                 keep=2, power=6, smooth=1)

    bt = []
    chunky = 1.08 if v == "C" else 1.0
    for s in ("Left", "Right"):
        x = J[s + "Foot"].x
        bt += [("BALL", (x, 0, 0.165), 0.083), ("BALL", (x, 0.045, 0.075), 0.075 * chunky),
               ("ELLIPSOID", (x, -0.06, 0.072), (0.08 * chunky, 0.15, 0.072)), ("BALL", (x, -0.165, 0.064), 0.068 * chunky)]
    bt_o = mk.metaball_mesh("Farmer_Boots", bt, color=C("boots"), material=mats["cloth"])
    _finish_body(bt_o, rig, [s + n for s in ("Left", "Right") for n in ("LowerLeg", "Foot", "Toes")], wear_boots, fine, keep=2)
    return [suit_o, over_o, gl_o, bt_o]


def _finish_body(obj, rig, bones, wear, fine, keep=3, power=4.0, smooth=2, fix=None):
    """Część ciała: w modelu do gry uproszczona do budżetu; zużycie w kolorze; wagi z odległości (fix: poprawka
    wag po obszarach), wygładzone."""
    if fine:
        mk.decimate(obj, BODY_TRIS[obj.name])
    mk.tint(obj, wear)
    skin.distance_weights(obj, rig, bones, keep=keep, power=power)
    if fix:
        fix(obj)
    if fine and smooth:
        skin.smooth_weights(obj, smooth)


def _armpit_weights(obj, J):
    """Bok tułowia pod pachą bez wagi ramienia (przechodzi na klatkę): przy opuszczonej ręce koszula nie wybrzusza
    się na zewnątrz i nie przebija szelki plecaka (4b: ząbki koszuli pod lewą pachą)."""
    def smooth(a, b, x):
        t = min(max((x - a) / (b - a), 0.0), 1.0)
        return t * t * (3 - 2 * t)
    for s in ("Left", "Right"):
        sh = J[s + "UpperArm"]
        sx = 1 if sh.x > 0 else -1
        def region(p, sh=sh, sx=sx):
            if p.x * sx < 0:
                return 0.0
            return smooth(sh.z - 0.02, sh.z - 0.1, p.z) * smooth(abs(sh.x) + 0.03, abs(sh.x) - 0.03, abs(p.x))
        skin.move_weights(obj, region, [s + "UpperArm", s + "Shoulder"], "UpperChest")


# ---------------------------------------------------------------- ubranie i wyposażenie (części sztywne)

def clothes(kit, surf, J, v, mats):
    cloth, hard, glow = mats["cloth"], mats["hard"], mats["glow"]
    # Napierśnik ogrodniczek z kieszenią (A: ołówek), przeszycia, guziki.
    # Napierśnik nisko: nad nim bańka hełmu zwisa nad barki (przy z = 1,40 promień ok. 0,20), a pod nią kołnierz
    # i chustka; wyżej szelki i guziki byłyby zasłonięte.
    panel(kit, surf, (0, 1.14), (0.125, 0.105), 0.012, BODY, cloth, C("overalls"), stitch=C("stitch"))
    panel(kit, surf, (0, 1.125), (0.062, 0.048), 0.02, BODY, cloth, C("overalls_dk"), stitch=C("stitch"))
    if v == "A":
        kit.capsule((0.032, -0.19, 1.14), (0.04, -0.188, 1.212), 0.006, 0.006, BODY, hard, seg=8, cap=2, color=C("yellow"))
        kit.capsule((0.04, -0.188, 1.212), (0.041, -0.188, 1.222), 0.006, 0.0015, BODY, hard, seg=8, cap=2, color=C("dark"))
    for sx in (1, -1):
        p, n = surf.ray((0.1 * sx, -1.5, 1.225), (0, 1, 0))
        kit.blob(p + n * 0.016, (0.021, 0.021, 0.021), BODY, hard, e=0.5, seg=14, lat=8, color=C("yellow"))
        # Szelki: od rogu napierśnika pionowo po klatce, przez zewnętrzną część barku, na plecach na krzyż.
        pts = [(0.1, -0.165, 1.23), (0.125, -0.155, 1.26), (0.155, -0.125, 1.285), (0.185, -0.07, 1.3), (0.195, 0.0, 1.306),
               (0.185, 0.075, 1.29), (0.15, 0.125, 1.25), (0.08, 0.15, 1.17), (-0.01, 0.155, 1.09), (-0.075, 0.153, 1.035)]
        pts, nrms = snapped(surf, [Vector((x * sx, y, z)) for x, y, z in pts], 0.0065)
        kit.strap(pts, 0.046, 0.01, BODY, cloth, C("overalls"), normals=nrms)
        kit.tube([q + nn * 0.0058 for q, nn in zip(pts, nrms)], 0.0022, BODY, cloth, seg=5, color=C("stitch"), caps=False)
    # Mankiety rękawów i rękawic, kołnierz, chustka.
    for s, sx in (("Left", 1), ("Right", -1)):
        hand = J[s + "Hand"]
        if v != "B":
            kit.torus(hand - Vector((0.05 * sx, 0, 0)), (1, 0, 0), 0.066, 0.016, BODY, cloth, 28, 7, C("suit_dk"))
        else:
            el = J[s + "LowerArm"]
            kit.torus(el + Vector((0.02 * sx, 0, 0)), (1, 0, 0), 0.077, 0.026, BODY, cloth, 28, 8, C("suit"))
        kit.torus(hand - Vector((0.016 * sx, 0, 0)), (1, 0, 0), 0.06, 0.016, BODY, cloth, 28, 7, C("gloves_dk"), scale=(1.0, 1.08))
    kit.torus((0, 0, NECK_BOTTOM - 0.006), (0, 0, 1), 0.14, 0.022, "Neck", hard, 40, 8, C("gray"))
    kit.torus((0, -0.004, 1.288), (0, 0, 1), 0.118, 0.03, "Neck", cloth, 40, 8, C("red"))
    kit.blob((0, -0.148, 1.272), (0.024, 0.018, 0.021), "Neck", cloth, seg=16, lat=10, color=C("red"))
    for sx, ang, bone in ((1, 0.32, "Spring_ScarfL_01"), (-1, -0.22, "Spring_ScarfR_01")):  # końce chustki
        kit.blob((0.02 * sx, -0.158, 1.232), (0.016, 0.0065, 0.036), bone, cloth, e=0.7,
                 rot=Matrix.Rotation(ang, 3, "Y"), color=C("red"))
    # Nogi: podwinięte nogawki, łaty na kolanach (A, C) albo nakolanniki (B), kieszeń z tyłu.
    for s in ("Left", "Right"):
        x = J[s + "UpperLeg"].x
        kit.torus((x, 0, 0.24), (0, 0, 1), 1.0, 0.02, BODY, cloth, 32, 8, C("overalls_dk"), scale=(0.08, 0.1))
        if v == "B":
            kit.blob((x, -0.112, 0.5), (0.064, 0.026, 0.072), BODY, hard, e=0.4, color=C("dark"))
            kit.torus((x, 0.004, 0.47), (0, 0, 1), 1.0, 0.007, BODY, hard, 32, 6, C("dark"), scale=(0.086, 0.105))
        else:
            panel(kit, surf, (x, 0.5), (0.058, 0.07), 0.006, BODY, cloth, C("overalls_dk"), stitch=C("stitch"))
    panel(kit, surf, (-0.095, 0.905), (0.055, 0.05), 0.01, BODY, cloth, C("overalls_dk"), side=1, stitch=C("stitch"))
    # Nity przy kieszeniach, guziki po bokach, szwy boczne nogawek.
    for (x, y, z), out, bone in [((0.056, -1, 1.168), 0.021, BODY), ((-0.056, -1, 1.168), 0.021, BODY),
                                 ((-0.047, 1, 0.948), 0.011, BODY), ((-0.143, 1, 0.948), 0.011, BODY)]:
        p, n = surf.ray((x, 1.5 * y, z), (0, -y, 0))
        kit.blob(p + n * out, (0.0055, 0.0055, 0.0055), bone, hard, seg=8, lat=5, color=C("metal"))
    for s, sx in (("Left", 1), ("Right", -1)):
        p, n = surf.near((0.24 * sx, -0.01, 1.02))
        kit.blob(p + n * 0.006, (0.016, 0.016, 0.016), BODY, hard, e=0.5, seg=12, lat=6, color=C("yellow"))
        x = J[s + "UpperLeg"].x
        line, _n = snapped(surf, [Vector((x + 0.25 * sx, 0.0, 0.27 + k * 0.045)) for k in range(13)], 0.0012)
        kit.tube(line, 0.0021, BODY, cloth, seg=5, color=C("stitch"), caps=False)
    # Naszywka na lewym ramieniu (jak u astronautów): granatowe pole, czerwony brzeg, liść i nasiono.
    sh, el = J["LeftUpperArm"], J["LeftLowerArm"]
    c = sh.lerp(el, 0.32)
    decal_disc(kit, surf, c + Vector((0, 0, 0.3)), (0, 0, -1), 0.036, 0.004, BODY, cloth, C("overalls_dk"))
    top, tn = surf.ray(c + Vector((0, 0, 0.3)), (0, 0, -1))
    kit.torus(top + tn * 0.006, tn, 0.034, 0.003, BODY, cloth, 28, 5, C("red"))
    kit.blob(top + tn * 0.007 + Vector((0.004, -0.004, 0)), (0.015, 0.008, 0.002), BODY, cloth, e=0.8,
             rot=Matrix.Rotation(0.6, 3, "Z"), color=C("olive"))
    kit.blob(top + tn * 0.008 + Vector((-0.011, 0.009, 0)), (0.006, 0.006, 0.002), BODY, cloth, color=C("yellow"))
    # Buty: podeszwa, nosek, cholewka, sznurówki.
    sole = (0.095, 0.17, 0.016) if v == "C" else (0.085, 0.158, 0.013)
    for s in ("Left", "Right"):
        x = J[s + "Foot"].x
        kit.blob((x, -0.065, sole[2] - 0.001), sole, BODY, hard, e=0.35, color=C("sole"))
        kit.blob((x, -0.168, 0.062), (0.068, 0.052, 0.05), BODY, cloth, e=0.8, color=C("boots_dk"))
        kit.torus((x, 0, 0.2), (0, 0, 1), 0.088, 0.013, BODY, cloth, 32, 6, C("boots_dk"))
        kit.torus((x, -0.065, 0.03), (0, 0, 1), 1.0, 0.0024, BODY, cloth, 40, 4, C("stitch"), scale=(0.081, 0.155))
        for k in range(3):
            y, z = -0.05 - k * 0.022, 0.15 - k * 0.018
            p, n = surf.near((x, y, z + 0.05))
            ends = [p + n * 0.003 + Vector((-0.028, 0, 0)), p + n * 0.003 + Vector((0.028, 0, 0))]
            kit.tube([ends[0], p + n * 0.006, ends[1]], 0.0045, BODY, hard, seg=6, color=C("dark"))
            for e in ends:  # oczka sznurówek
                kit.blob(e, (0.0055, 0.0055, 0.0055), BODY, hard, seg=8, lat=4, color=C("metal"))
        if v == "C":
            for sx in (1, -1):
                kit.blob((x + sx * sole[0], -0.065, sole[2]), (0.003, 0.12, 0.004), BODY, glow, e=0.4, color=GLOW)


def gear(kit, surf, J, v, mats):
    hard, cloth, glow = mats["hard"], mats["cloth"], mats["glow"]
    # Gadżety na nadgarstkach: lewy z ekranem, prawy z lampką.
    for s, sx in (("Left", 1), ("Right", -1)):
        el, wr = J[s + "LowerArm"], J[s + "Hand"]
        p = el.lerp(wr, 0.62)
        kit.torus(p, (1, 0, 0), 0.067, 0.009, s + "LowerArm", hard, 28, 6, C("dark"))
        if s == "Left":
            kit.blob(p + Vector((0, 0, 0.064)), (0.048, 0.042, 0.016), s + "LowerArm", hard, e=0.3, color=C("dark"))
            kit.blob(p + Vector((0, 0, 0.08)), (0.032, 0.028, 0.004), s + "LowerArm", glow, e=0.3, color=GLOW)
            kit.blob(p + Vector((0.04 * sx, -0.03, 0.07)), (0.008, 0.008, 0.008), s + "LowerArm", hard, color=C("yellow"))
        else:
            kit.blob(p + Vector((0, 0, 0.064)), (0.03, 0.03, 0.014), s + "LowerArm", hard, e=0.4, color=C("yellow"))
            kit.blob(p + Vector((0, 0, 0.077)), (0.012, 0.012, 0.006), s + "LowerArm", glow, color=GLOW)
    # Przeszycia na grzbiecie rękawic (od nadgarstka do kłykci).
    for s, sx in (("Left", 1), ("Right", -1)):
        for f in ("Index", "Middle", "Ring"):
            a, b = J[s + "Hand"] + Vector((0.012 * sx, 0, 0)), J[s + f + "Proximal"]
            line, _n = snapped(surf, [a.lerp(b, t) + Vector((0, 0, 0.05)) for t in (0.1, 0.4, 0.7, 0.95)], 0.0008)
            kit.tube(line, 0.0016, BODY, cloth, seg=4, color=C("gloves_dk"), caps=False)
    # Plecak (cały na kości Spring_Backpack_01: kołysze się wokół górnego mocowania).
    big = 1.1 if v == "B" else 1.0
    if v == "C":
        for sx in (1, -1):
            kit.capsule((0.07 * sx, 0.235, 1.07), (0.07 * sx, 0.235, 1.33), 0.066, 0.066, "Spring_Backpack_01", hard, 20, 6, C("olive"))
            kit.blob((0.07 * sx, 0.3, 1.2), (0.013, 0.006, 0.095), "Spring_Backpack_01", glow, e=0.4, color=GLOW)
            for z in (1.1, 1.3):
                kit.torus((0.07 * sx, 0.235, z), (0, 0, 1), 0.067, 0.008, "Spring_Backpack_01", hard, 28, 6, C("dark"))
        kit.blob((0, 0.2, 1.2), (0.035, 0.05, 0.16), "Spring_Backpack_01", hard, e=0.35, color=C("dark"))
    else:
        kit.blob((0, 0.215, 1.2), (0.15 * big, 0.072 * big, 0.165 * big), "Spring_Backpack_01", hard, e=0.32, seg=24, lat=14, color=C("olive"))
        kit.blob((0, 0.215, 1.2 + 0.165 * big - 0.008), (0.153 * big, 0.076 * big, 0.02), "Spring_Backpack_01", hard, e=0.3, color=C("olive_dk"))
        for sx in (1, -1):
            kit.blob((0.158 * big * sx, 0.215, 1.15), (0.022, 0.055, 0.07), "Spring_Backpack_01", hard, e=0.35, color=C("olive_dk"))
            for k in range(3):
                kit.capsule((0.12 * sx, 0.288 * big, 1.31 - k * 0.022), (0.075 * sx, 0.288 * big, 1.31 - k * 0.022), 0.0045, 0.0045,
                            "Spring_Backpack_01", hard, 6, 2, C("dark"))
        y = 0.215 + 0.072 * big
        kit.blob((0, y + 0.002, 1.18), (0.055, 0.012, 0.11), "Spring_Backpack_01", hard, e=0.25, color=C("dark"))
        kit.capsule((0, y + 0.012, 1.1), (0, y + 0.012, 1.26), 0.034, 0.034, "Spring_Backpack_01", glow, 18, 5, GLOW)
        for z in (1.09, 1.27):
            kit.blob((0, y + 0.012, z), (0.042, 0.042, 0.013), "Spring_Backpack_01", hard, e=0.6, color=C("metal"))
        # Lamówka wokół tylnej ściany i uchwyt na wieku.
        hx, hz = 0.142 * big, 0.155 * big
        loop = [Vector((_sp(math.cos(a), 0.35) * hx, y + 0.003, 1.2 + _sp(math.sin(a), 0.35) * hz))
                for a in [k / 40 * math.tau for k in range(41)]]
        kit.tube(loop, 0.0045, "Spring_Backpack_01", hard, seg=5, color=C("olive_dk"), caps=False)
        top = 1.2 + 0.165 * big + 0.012
        kit.tube([Vector((0.05 * math.cos(a), 0.215, top + 0.035 * math.sin(a))) for a in [k / 10 * math.pi for k in range(11)]],
                 0.0075, "Spring_Backpack_01", hard, seg=6, color=C("dark"))
    # Szelki plecaka (B, C) i pas z sakwami (B).
    if v in ("B", "C"):
        for sx in (1, -1):
            pts = [(0.1, 0.15, 1.33), (0.15, 0.06, 1.33), (0.165, -0.06, 1.27), (0.16, -0.12, 1.18), (0.17, -0.1, 1.08),
                   (0.18, 0.02, 1.04), (0.15, 0.14, 1.05)]
            pts, nrms = snapped(surf, [Vector((x * sx, y, z)) for x, y, z in pts], 0.018)
            kit.strap(pts, 0.04, 0.01, BODY, cloth, C("olive_dk"), normals=nrms)
        (a, b), _n = snapped(surf, [Vector((0.12, -0.2, 1.2)), Vector((-0.12, -0.2, 1.2))], 0.03)
        kit.strap([a, (a + b) / 2 + Vector((0, -0.012, 0)), b], 0.03, 0.008, BODY, cloth, C("olive_dk"),
                  axis_of=lambda q: (0, 0, q.z))
        kit.blob((a + b) / 2 + Vector((0, -0.015, 0)), (0.024, 0.008, 0.02), BODY, hard, e=0.4, color=C("yellow"))
    if v == "C":
        for sx in (1, -1):  # wskaźniki na napierśniku
            p, n = surf.ray((0.055 * sx, -1.5, 1.185), (0, 1, 0))
            c = p + n * 0.02
            kit.lathe([(0, 0.0), (0.026, 0.0), (0.027, 0.01), (0.022, 0.013), (0, 0.012)], c, BODY, hard, 20, n, C("dark"))
            kit.torus(c + n * 0.012, n, 0.021, 0.0035, BODY, glow, 24, 5, GLOW)
            kit.capsule(c + n * 0.014, c + n * 0.014 + Vector((0.012 * sx, 0, 0.01)), 0.002, 0.0015, BODY, hard, 5, 1, C("red"))
            # naramienniki
            kit.blob((0.25 * sx, 0.0, 1.318), (0.088, 0.09, 0.03), BODY,
                     hard, e=0.5, rot=Matrix.Rotation(-0.35 * sx, 3, "Y"), color=C("pad"))
        # pikowanie rękawów
        for s in ("Left", "Right"):
            sh, el, wr = J[s + "UpperArm"], J[s + "LowerArm"], J[s + "Hand"]
            for a0, b0, bone, n in ((sh, el, s + "UpperArm", 4), (el, wr, s + "LowerArm", 3)):
                for k in range(1, n + 1):
                    c = a0.lerp(b0, k / (n + 1))
                    top, _ = surf.ray(c + Vector((0, 0, 0.3)), (0, 0, -1))
                    kit.torus(c, (1, 0, 0), top.z - c.z, 0.008, BODY, mats["cloth"], 28, 6, C("suit_dk"))
    if v == "B":
        belt, nrms = snapped(surf, [Vector((0.2 * math.cos(a), 0.16 * math.sin(a), 0.985)) for a in
                                    [k / 24 * math.tau for k in range(25)]], 0.01)
        kit.strap(belt, 0.045, 0.012, BODY, cloth, C("leather"), normals=nrms)
        kit.blob((0, -0.172, 0.985), (0.03, 0.01, 0.026), BODY, hard, e=0.4, color=C("yellow"))
        # Sakwy kołyszą się na kościach Spring_PouchL / Spring_PouchR.
        kit.blob((0.19, -0.04, 0.93), (0.03, 0.058, 0.066), "Spring_PouchL_01", cloth, e=0.4, color=C("leather"))
        kit.blob((0.19, -0.04, 0.99), (0.033, 0.061, 0.012), "Spring_PouchL_01", cloth, e=0.5, color=C("boots_dk"))
        kit.capsule((0.195, -0.05, 0.99), (0.205, -0.065, 1.075), 0.011, 0.012, "Spring_PouchL_01", hard, 10, 3, C("wood"))
        kit.torus((0.196, -0.052, 0.995), (0.12, -0.17, 1.0), 0.013, 0.004, "Spring_PouchL_01", hard, 14, 5, C("metal"))
        kit.blob((-0.19, -0.04, 0.935), (0.032, 0.055, 0.06), "Spring_PouchR_01", cloth, e=0.45, color=C("olive_dk"))
        kit.blob((-0.19, -0.075, 0.95), (0.012, 0.004, 0.016), "Spring_PouchR_01", hard, e=0.5, color=C("yellow"))
        for k in range(3):
            kit.blob((-0.19, -0.065 + k * 0.024, 0.998 + 0.006 * (k % 2)), (0.012, 0.012, 0.012), "Spring_PouchR_01", glow,
                     color=GLOW)
        for k in range(3):  # zwinięty wąż na boku plecaka
            kit.torus((-0.18, 0.215, 1.12 + k * 0.03), (1, 0, 0), 0.045, 0.012, "Spring_Backpack_01", hard, 24, 6, C("dark"))
        ant = CHAINS["Antenna"][1]
        kit.capsule(ant[0], ant[1], 0.005, 0.0045, "Spring_Antenna_01", hard, 6, 2, C("metal"))
        kit.capsule(ant[1], ant[2], 0.0045, 0.004, "Spring_Antenna_02", hard, 6, 2, C("metal"))
        kit.blob(Vector(ant[2]) + Vector((0, 0, 0.01)), (0.014, 0.014, 0.014), "Spring_Antenna_02", glow, color=GLOW)


def head_gear(rig, mats, detail=1.0):
    """Bańka hełmu (osobna siatka z helmet.py, cała na kości głowy) i kapelusz na łańcuchu Spring_Hat."""
    hb = helmet.bubble(HEAD_C, "Farmer_Helmet", mats["shell"], mats["visor"], mats["hard"], bottom=NECK_BOTTOM)
    # Kolor w wierzchołkach mnoży kolor materiału: skorupa i wizjer białe (własny kolor), detale z „twardego” ciemne.
    mk.paint(hb, mk.WHITE)
    hard_index = list(hb.data.materials).index(mats["hard"])
    attr = hb.data.color_attributes["Col"]
    for poly in hb.data.polygons:
        if poly.material_index == hard_index:
            for vi in poly.vertices:
                attr.data[vi].color = C("dark")
    g = hb.vertex_groups.new(name="Head")
    g.add(list(range(len(hb.data.vertices))), 1.0, "REPLACE")
    hb.parent = rig
    hb.modifiers.new("Armature", "ARMATURE").object = rig
    kit = mk.Kit(detail)
    c = Vector((0, 0, HAT_Z))
    kit.lathe([(0.0, 0.0), (0.125, 0.0), (0.2, -0.005), (0.27, 0.003), (0.293, 0.016), (0.29, 0.028), (0.24, 0.018),
               (0.18, 0.012), (0.134, 0.016), (0.131, 0.06), (0.126, 0.1), (0.118, 0.118), (0.085, 0.124), (0.05, 0.112),
               (0.0, 0.114)], c, "Spring_Hat_01", mats["straw"], seg=40)
    for r in (0.165, 0.205, 0.245):  # sploty słomy na rondzie
        kit.torus(c + Vector((0, 0, 0.0115 + (r - 0.165) * 0.1)), (0, 0, 1), r, 0.0032, "Spring_Hat_01", mats["straw"], 48, 5)
    kit.lathe([(0.131, 0.012), (0.1345, 0.016), (0.1335, 0.036), (0.13, 0.04)], c, "Spring_Hat_01", mats["cloth"], seg=40, color=C("red"))
    for dy in (-0.02, 0.02):  # kokarda z boku
        kit.blob(c + Vector((-0.136, dy, 0.026)), (0.008, 0.02, 0.012), "Spring_Hat_01", mats["cloth"], seg=12, lat=8, color=C("red"))
    kit.blob(c + Vector((-0.138, 0, 0.026)), (0.009, 0.009, 0.01), "Spring_Hat_01", mats["cloth"], seg=10, lat=6, color=C("red"))
    return [hb, kit.finish("Farmer_Hat", rig)]


def hose(rig, mats, variant, detail=1.0):
    """Rurka powietrza (żebrowana) od plecaka do kołnierza; C: dwie, po obu stronach."""
    kit = mk.Kit(detail)
    ribbed = lambda t: 0.016 + 0.0035 * abs(math.sin(t * 46))
    kit.tube(HOSE, ribbed, "Spring_Hose_01", mats["hard"], seg=10, color=C("dark"))
    if variant == "C":
        kit.tube([Vector((-p.x, p.y, p.z)) for p in HOSE], ribbed, "Spring_Hose_01", mats["hard"], seg=10, color=C("dark"))
    o = kit.finish("Farmer_Hose", None)
    o.vertex_groups.clear()
    skin.distance_weights(o, rig, ["Spring_Hose_%02d" % k for k in range(1, 5)] + ["Spring_Backpack_01", "Neck"], keep=2)
    return o


## Części ubrania dla gry (kontrakt, „Części w UV2”): drugi kanał UV „Parts” (w Godocie UV2), x = numer części.
## Gra po nim przemalowuje część ubrania bez osobnego materiału, np. woderki z Bagien Mgieł (gumowe ogrodniczki
## i buty, Player.set_waders). 0 = reszta. Detale na ubraniu liczą się do części po kolorze z Kit.
PART_OVERALLS, PART_BOOTS = 1, 2
PART_BODIES = {"Farmer_Overalls": PART_OVERALLS, "Farmer_Boots": PART_BOOTS}
PART_COLORS = {PART_OVERALLS: ("overalls", "overalls_dk"), PART_BOOTS: ("boots", "boots_dk")}


def part_mask(objs, cloth):
    """Kanał UV „Parts” (drugi po „UVMap”) na każdej siatce: ciała ogrodniczek i butów w całości, detale tkaniny
    w kolorze ogrodniczek albo butów z Kit; reszta 0. Każda siatka ma te same dwa kanały, więc po złączeniu
    i w glTF „Parts” jest zawsze TEXCOORD_1."""
    keys = {pid: [COLORS[n] for n in names] for pid, names in PART_COLORS.items()}
    for o in objs:
        me = o.data
        for layer in [l.name for l in me.uv_layers if l.name not in ("UVMap", "Parts")]:
            me.uv_layers.remove(me.uv_layers[layer])
        if "UVMap" not in me.uv_layers:
            me.uv_layers.new(name="UVMap")
        if "Parts" not in me.uv_layers:
            me.uv_layers.new(name="Parts")
        uv = me.uv_layers["Parts"].data
        whole = PART_BODIES.get(o.name, 0)
        col = me.color_attributes.get("Col")
        point = col is not None and col.domain == "POINT"
        cloth_slots = {i for i, m in enumerate(me.materials) if m == cloth}
        for poly in me.polygons:
            part = whole
            if not part and col is not None and poly.material_index in cloth_slots:
                c = col.data[poly.vertices[0] if point else poly.loop_indices[0]].color
                for pid, colors in keys.items():
                    if any(max(abs(c[i] - k[i]) for i in range(3)) < 0.01 for k in colors):
                        part = pid
            for li in poly.loop_indices:
                uv[li].uv = (float(part), 0.0)


def build(rig, variant, mats, detail=1.0, fine=False):
    """Wszystkie części wariantu (lista obiektów: ciało, ubranie i wyposażenie, hełm, kapelusz, rurka).
    fine: model do gry (ciało uproszczone do BODY_TRIS, wygładzone wagi); detail: mnożnik segmentów części."""
    J = {b.name: sk.head_point(rig, b.name) for b in rig.data.bones}
    bodies = body(rig, J, variant, mats, fine)
    surf = Surface(bodies)
    kit = mk.Kit(detail)
    clothes(kit, surf, J, variant, mats)
    gear(kit, surf, J, variant, mats)
    parts = kit.finish("Farmer_Parts", rig)
    skin.transfer_weights(parts, bodies)
    objs = bodies + [parts] + head_gear(rig, mats, detail) + [hose(rig, mats, variant, detail)]
    part_mask(objs, mats["cloth"])
    return objs


def build_model(rig, variant, mats, detail=0.7):
    """Model do gry: części wariantu połączone w jedną siatkę Farmer_Mesh (jedna powierzchnia na materiał)."""
    return mk.join(build(rig, variant, mats, detail, fine=True), "Farmer_Mesh")


def add_sockets(rig):
    """Gniazda z kontraktu: chwyt w dłoniach, czubek kapelusza, lampa nad wizjerem, plecy."""
    J = {b.name: sk.head_point(rig, b.name) for b in rig.data.bones}
    out = [sk.add_socket(rig, "HandR", "RightHand", J["RightHand"] + Vector((-0.05, 0, -0.035))),
           sk.add_socket(rig, "HandL", "LeftHand", J["LeftHand"] + Vector((0.05, 0, -0.035))),
           sk.add_socket(rig, "Head", "Head", (0, 0, HAT_Z + 0.125)),
           sk.add_socket(rig, "Lamp", "Head", (0, -0.185, 1.62)),
           sk.add_socket(rig, "Back", "UpperChest", (0, 0.31, 1.2))]
    return out


def pose_a(rig):
    """Poza do arkuszy (model w pliku zostaje w pozie T): ramiona 56° w dół (obrót +X kości ramienia = w dół,
    osie z profilu), łokcie, dłonie i palce lekko zgięte."""
    pb = rig.pose.bones
    for side in ("Left", "Right"):
        for name, deg in (("UpperArm", 56), ("LowerArm", 14), ("Hand", 6)):
            b = pb[side + name]
            b.rotation_mode = "XYZ"
            b.rotation_euler = (math.radians(deg), 0, 0)
        for f in sk.FINGERS:
            segs = ("Metacarpal", "Proximal", "Distal") if f == "Thumb" else ("Proximal", "Intermediate", "Distal")
            for k, q in enumerate(segs):
                b = pb[side + f + q]
                b.rotation_mode = "XYZ"
                b.rotation_euler = (math.radians(8 if f == "Thumb" else 10 + 6 * k), 0, 0)
    bpy.context.view_layer.update()


def rest_pose(rig):
    for b in rig.pose.bones:
        b.rotation_mode = "XYZ"
        b.rotation_euler = (0, 0, 0)
        b.location = (0, 0, 0)
    bpy.context.view_layer.update()


def stats(objs):
    tris = sum(len(p.vertices) - 2 for o in objs if o.type == "MESH" for p in o.data.polygons)
    mats = {m.name for o in objs if o.type == "MESH" for m in o.data.materials if m}
    return tris, sorted(mats)
