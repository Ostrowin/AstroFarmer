"""Manekin testowy farmera (etap 3b planu postaci): szkielet z kontraktu w proporcjach A i bryły manekina.

Do sprawdzania szkieletu, animacji z bibliotek (Quaternius UAL), stóp na terenie, patrzenia i kości sprężystych
w grze, zanim powstanie nowy farmer (etap 4). Nie jest postacią w grze, tylko przyrządem testowym:
gładkie bryły jak drewniany manekin malarski, każda sztywno na jednej kości; pomarańczowe stawy, płytka
wizjera z przodu (widać, gdzie przód), plecak, kapelusz i rurka na łańcuchach Spring_ (sprężyste kości w grze).

Uruchom (Blender 5.2, bez okna, od pustej sceny):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup -noaudio -P tools/blender/mannequin.py
Wynik: art/models/chars/farmer/mannequin_a.glb (sprawdzony kontraktem przed eksportem), art/source/mannequin_a.blend,
       podgląd art/source/sketches/mannequin_a_views.png (z przodu, z boku, z ukosa, od tyłu).
"""
import bpy, bmesh, math, os, sys, tempfile
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(__file__))
from chars import skeleton as sk, contract, export, sketch  # noqa: E402
from chars.helmet import mat  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GLB = os.path.join(ROOT, "art", "models", "chars", "farmer", "mannequin_a.glb")
BLEND = os.path.join(ROOT, "art", "source", "mannequin_a.blend")
PREVIEW = os.path.join(ROOT, "art", "source", "sketches", "mannequin_a_views.png")
TMP = os.path.join(tempfile.gettempdir(), "mannequin_a")
P = sk.FARMER_A

## Łańcuchy sprężyste: (nazwa, rodzic, punkty w osiach Blendera). Plecak wisi od góry, kapelusz od ronda w górę,
## rurka z dołu plecaka w dół.
SPRINGS = [
    ("Spring_Backpack", "UpperChest", [(0, 0.19, 1.33), (0, 0.19, 1.155), (0, 0.19, 0.98)]),
    ("Spring_Hat", "Head", [(0, 0, 1.69), (0, 0, 1.76), (0, 0, 1.83)]),
    ("Spring_Hose", "Spring_Backpack_02", [(-0.13, 0.2, 1.02), (-0.17, 0.17, 0.95), (-0.19, 0.13, 0.88),
                                           (-0.2, 0.09, 0.81), (-0.2, 0.06, 0.74)]),
]


class Body:
    """Siatka z brył; każda bryła cała na jednej kości (grupa wierzchołków z wagą 1)."""

    def __init__(self):
        self.bm = bmesh.new()
        self.deform = self.bm.verts.layers.deform.verify()
        self.groups, self.mats = [], []

    def _index(self, items, x):
        if x not in items:
            items.append(x)
        return items.index(x)

    def rings(self, rings, bone, m, smooth=True):
        """rings: lista pierścieni (listy punktów tej samej długości albo jeden punkt = biegun)."""
        g, mi = self._index(self.groups, bone), self._index(self.mats, m)
        vs = []
        for ring in rings:
            row = [self.bm.verts.new(p) for p in ring]
            for v in row:
                v[self.deform][g] = 1.0
            vs.append(row)
        for a, b in zip(vs, vs[1:]):
            n = max(len(a), len(b))
            for k in range(n):
                if len(a) == 1:
                    face = [a[0], b[(k + 1) % n], b[k]]
                elif len(b) == 1:
                    face = [a[k], a[(k + 1) % n], b[0]]
                else:
                    face = [a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]]
                f = self.bm.faces.new(face)
                f.material_index = mi
                f.smooth = smooth

    def blob(self, c, r, bone, m, e=1.0, seg=20, lat=12, rot=None):
        """Superelipsoida: e = 1 elipsoida, e < 1 coraz bardziej zaokrąglony prostopadłościan."""
        def sp(w, k):
            s = math.copysign(abs(w) ** k, w) if w else 0.0
            return s
        rot = rot or Matrix.Identity(3)
        rings = []
        for i in range(lat + 1):
            la = -math.pi / 2 + math.pi * i / lat
            if i in (0, lat):
                rings.append([Vector(c) + rot @ Vector((0, 0, r[2] * (1 if i else -1)))])
                continue
            ring = []
            for j in range(seg):
                lo = 2 * math.pi * j / seg
                p = Vector((r[0] * sp(math.cos(la), e) * sp(math.cos(lo), e),
                            r[1] * sp(math.cos(la), e) * sp(math.sin(lo), e),
                            r[2] * sp(math.sin(la), e)))
                ring.append(Vector(c) + rot @ p)
            rings.append(ring)
        self.rings(rings, bone, m)

    def capsule(self, a, b, ra, rb, bone, m, seg=16, cap=5):
        a, b = Vector(a), Vector(b)
        u = (b - a).normalized()
        v = u.orthogonal().normalized()
        w = u.cross(v)
        profile = []
        for k in range(cap + 1):
            phi = -math.pi / 2 + (math.pi / 2) * k / cap
            profile.append((a + u * ra * math.sin(phi), ra * math.cos(phi)))
        for k in range(cap + 1):
            phi = (math.pi / 2) * k / cap
            profile.append((b + u * rb * math.sin(phi), rb * math.cos(phi)))
        rings = []
        for center, rad in profile:
            if rad < 1e-6:
                rings.append([center])
            else:
                rings.append([center + (v * math.cos(2 * math.pi * j / seg) + w * math.sin(2 * math.pi * j / seg)) * rad
                              for j in range(seg)])
        self.rings(rings, bone, m)

    def finish(self, name, rig):
        me = bpy.data.meshes.new(name)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(m)
        o = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(o)
        for g in self.groups:
            o.vertex_groups.new(name=g)
        o.parent = rig
        mod = o.modifiers.new("Armature", "ARMATURE")
        mod.object = rig
        return o


def build_body(rig, body, accent):
    J = {b.name: sk.head_point(rig, b.name) for b in rig.data.bones}
    B = Body()
    # Tułów: cztery bryły (biodra, brzuch, klatka, barki), szeroki w barkach jak wariant A.
    B.blob((0, 0.005, 0.885), (0.185, 0.125, 0.11), "Hips", body, e=0.6)
    B.blob((0, 0.0, 1.0), (0.165, 0.11, 0.085), "Spine", body, e=0.7)
    B.blob((0, -0.005, 1.11), (0.185, 0.12, 0.09), "Chest", body, e=0.7)
    B.blob((0, 0.0, 1.215), (0.215, 0.13, 0.1), "UpperChest", body, e=0.6)
    B.capsule((0, 0, 1.27), (0, 0, 1.4), 0.058, 0.052, "Neck", body)
    # Głowa wielkości bańki hełmu (R 0,2), płytka wizjera z przodu.
    B.blob((0, 0, 1.51), (0.2, 0.2, 0.2), "Head", body, seg=28, lat=16)
    B.blob((0, -0.172, 1.53), (0.13, 0.045, 0.075), "Head", accent, e=0.45)
    for side, sx in (("Left", 1.0), ("Right", -1.0)):
        def S(n):
            return side + n
        B.capsule((0.05 * sx, 0, 1.27), J[S("UpperArm")], 0.065, 0.07, S("Shoulder"), body)
        B.blob(J[S("UpperArm")], (0.082, 0.082, 0.082), S("UpperArm"), accent, seg=16, lat=10)
        B.capsule(J[S("UpperArm")], J[S("LowerArm")], 0.075, 0.064, S("UpperArm"), body)
        B.blob(J[S("LowerArm")], (0.067, 0.067, 0.067), S("LowerArm"), accent, seg=16, lat=10)
        B.capsule(J[S("LowerArm")], J[S("Hand")], 0.062, 0.05, S("LowerArm"), body)
        hand = J[S("Hand")]
        B.blob(hand + Vector((0.045 * sx, 0, -0.004)), (0.052, 0.056, 0.026), S("Hand"), body, e=0.5, seg=16, lat=10)
        for f in sk.FINGERS:
            segs = ("Metacarpal", "Proximal", "Distal") if f == "Thumb" else ("Proximal", "Intermediate", "Distal")
            pts = [J[S(f + s)] for s in segs]
            pts.append(pts[2] + (pts[2] - pts[1]).normalized() * 0.022)
            r = 0.019 if f == "Thumb" else 0.016
            for k in range(3):
                B.capsule(pts[k], pts[k + 1], r * (1 - 0.08 * k), r * (1 - 0.08 * (k + 1)), S(f + segs[k]), body, seg=10, cap=3)
        x = P["leg_x"] * sx
        B.blob(J[S("UpperLeg")], (0.1, 0.1, 0.1), S("UpperLeg"), accent, seg=16, lat=10)
        B.capsule(J[S("UpperLeg")], J[S("LowerLeg")], 0.1, 0.082, S("UpperLeg"), body)
        B.blob(J[S("LowerLeg")], (0.08, 0.08, 0.08), S("LowerLeg"), accent, seg=16, lat=10)
        B.capsule(J[S("LowerLeg")], J[S("Foot")] + Vector((0, 0, 0.03)), 0.077, 0.056, S("LowerLeg"), body)
        # But od pięty do nasady palców i czubek na kości palców; podeszwa na ziemi.
        heel, ball = P["heel"], P["ball"][0]
        B.blob((x, (heel - ball) / 2, 0.088), (0.062, (heel + ball) / 2 + 0.01, 0.088), S("Foot"), body, e=0.45)
        B.blob((x, -(ball + P["toe_tip"]) / 2, 0.036), (0.057, (P["toe_tip"] - ball) / 2 + 0.012, 0.036), S("Toes"), accent, e=0.5)
    # Plecak (dwie części na łańcuchu), kapelusz (rondo i główka), rurka.
    B.blob((0, 0.19, 1.24), (0.15, 0.072, 0.088), "Spring_Backpack_01", body, e=0.35)
    B.blob((0, 0.19, 1.07), (0.15, 0.072, 0.088), "Spring_Backpack_02", body, e=0.35)
    B.blob((0, 0, 1.695), (0.27, 0.27, 0.018), "Spring_Hat_01", accent, e=0.8, seg=32, lat=8)
    B.blob((0, 0, 1.755), (0.12, 0.12, 0.065), "Spring_Hat_02", accent, e=0.6, seg=24, lat=10)
    hose = SPRINGS[2][2]
    for k in range(len(hose) - 1):
        B.capsule(hose[k], hose[k + 1], 0.02, 0.02, "Spring_Hose_%02d" % (k + 1), accent, seg=10, cap=3)
    return B.finish("Mannequin_Mesh", rig)


def add_sockets(rig):
    J = {b.name: sk.head_point(rig, b.name) for b in rig.data.bones}
    for side, sx, sock in (("Right", -1.0, "HandR"), ("Left", 1.0, "HandL")):
        sk.add_socket(rig, sock, side + "Hand", J[side + "Hand"] + Vector((0.05 * sx, 0, -0.035)))
    sk.add_socket(rig, "Head", "Head", (0, 0, 1.86))
    sk.add_socket(rig, "Lamp", "Head", (0, -0.2, 1.62))
    sk.add_socket(rig, "Back", "UpperChest", (0, 0.27, 1.15))


def preview(objs):
    os.makedirs(TMP, exist_ok=True)
    scene = bpy.context.scene
    cam, ground, sil = sketch.setup(scene)
    sketch.mood(scene, "day", ground, sil)
    views = [("front", (0, -6.2, 1.0), (0, 0, 0.95), 62), ("side", (6.2, 0, 1.0), (0, 0, 0.95), 62),
             ("q", (3.2, -4.4, 1.7), (0, 0, 0.95), 58), ("back", (-1.8, 5.2, 1.9), (0, 0, 1.0), 58)]
    files = []
    for name, pos, target, lens in views:
        f = os.path.join(TMP, name + ".png")
        sketch.shot(scene, cam, f, pos, target, lens, (620, 760))
        files.append(f)
    sketch.stack(files, PREVIEW, "h")
    print("PREVIEW", PREVIEW)


def main():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    body = mat("MQ_Body", (0.56, 0.6, 0.66), 0.55)
    accent = mat("MQ_Accent", (0.95, 0.42, 0.1), 0.45)
    rig = sk.build(sk.CONTRACT["rig_object"], P, fingers=True, face=False, springs=SPRINGS)
    mesh = build_body(rig, body, accent)
    add_sockets(rig)
    contract.require(rig, [mesh], "farmer")
    sockets = [o for o in bpy.data.objects if o.name.startswith(sk.CONTRACT["socket_prefix"])]
    export.export_glb(GLB, [rig, mesh] + sockets)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND)
    preview([rig, mesh])


main()
