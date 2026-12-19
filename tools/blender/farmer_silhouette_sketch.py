"""Szkic: warianty sylwetki farmera (etap 2 planu postaci). Studium proporcji: skalowanie kości obecnego modelu
w pozie spoczynkowej (poza A), bez nowego modelowania; hełm D, kapelusz, ogrodniczki i plecak bez zmian.
Detal (anatomia, fałdy ubrania) przychodzi dopiero z nowym modelem (etap 4).

Uruchom (Blender 5.2, bez okna; otwiera źródło farmera, NIE zapisuje go):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio art/source/player.blend -P tools/blender/farmer_silhouette_sketch.py
Wynik: art/source/sketches/farmer_sil_1_views.png (wiersze: z ukosa, z przodu, z boku, od tyłu jak kamera gry;
       kolumny: dziś, A, B, C), farmer_sil_2_black.png (czarne sylwetki z przodu i z boku), wzrost każdego w konsoli.
Warianty (skala kości: X i Z = grubość, Y = długość):
  A - krępy: krótsze nogi, szersze barki i tułów, grubsze ręce i nogi, duże dłonie i buty (bohater z kreskówki),
  B - smukły: dłuższe nogi, węższy tułów, cieńsze ręce i nogi,
  C - uroczy: niski i przysadzisty, bardzo duże dłonie i buty, krótka szyja (bańka z kapeluszem względnie większa).
"""
import bpy, os, sys, tempfile
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
from chars import sketch as sk  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SKETCH_DIR = os.path.join(ROOT, "art", "source", "sketches")
TMP = os.path.join(tempfile.gettempdir(), "farmer_silhouette")
scene = bpy.context.scene
rig = bpy.data.objects["PlayerRig"]
body = bpy.data.objects["Player_Mesh"]

T = (1.0, 1.0, 1.0)
VARIANTS = [
    ("now", {}),
    ("A", {"hips": (1.15, 1.0, 1.12), "spine": (1.18, 1.0, 1.12), "chest": (1.24, 1.0, 1.15), "neck": (1.0, 0.8, 1.0),
           "clavicle": (1.0, 1.28, 1.0), "upper_arm": (1.25, 0.95, 1.25), "forearm": (1.25, 0.95, 1.25), "hand": (1.38, 1.38, 1.38),
           "thigh": (1.18, 0.84, 1.18), "shin": (1.18, 0.84, 1.18), "foot": (1.38, 1.38, 1.38)}),
    ("B", {"hips": (0.88, 1.0, 0.88), "spine": (0.86, 1.06, 0.86), "chest": (0.88, 1.04, 0.88), "clavicle": (1.0, 0.88, 1.0),
           "upper_arm": (0.82, 1.04, 0.82), "forearm": (0.82, 1.04, 0.82), "hand": (0.9, 0.9, 0.9),
           "thigh": (0.84, 1.12, 0.84), "shin": (0.84, 1.12, 0.84), "foot": (0.92, 0.92, 0.92)}),
    ("C", {"hips": (1.2, 0.92, 1.15), "spine": (1.14, 0.8, 1.1), "chest": (1.16, 0.84, 1.12), "neck": (1.0, 0.6, 1.0),
           "upper_arm": (1.28, 0.8, 1.28), "forearm": (1.28, 0.8, 1.28), "hand": (1.55, 1.55, 1.55),
           "thigh": (1.24, 0.7, 1.24), "shin": (1.24, 0.7, 1.24), "foot": (1.55, 1.55, 1.55)}),
]
VIEWS = {
    "q": ((2.6, -4.6, 1.5), (0, 0, 0.95), 60, (500, 800)),
    "front": ((0.0, -6.2, 1.0), (0, 0, 0.95), 70, (500, 800)),
    "side": ((6.2, 0.0, 1.0), (0, 0, 0.95), 70, (500, 800)),
    "back": ((0.0, 4.5, 2.2), (0, 0, 1.0), 58, (500, 800)),
}


def rest_pose():
    """Poza spoczynkowa (A) bez animacji; kości nie dziedziczą skali rodzica (skala długości bez ścinania brył)."""
    ad = rig.animation_data
    if ad:
        ad.action = None
        for tr in ad.nla_tracks:
            tr.mute = True
    for b in rig.data.bones:
        b.inherit_scale = "NONE"
    for pb in rig.pose.bones:
        pb.location = (0, 0, 0)
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.scale = T


def apply_variant(scales):
    for pb in rig.pose.bones:
        base = pb.name.split(".")[0]
        pb.scale = scales.get(base, T)
    rig.location = (0, 0, 0)
    bpy.context.view_layer.update()
    ev = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
    me = ev.to_mesh()
    zs = [(ev.matrix_world @ v.co).z for v in me.vertices]
    ev.to_mesh_clear()
    lo, hi = min(zs), max(zs)
    rig.location = (0, 0, -lo)  # stopy na podłodze
    bpy.context.view_layer.update()
    return hi - lo


def main():
    os.makedirs(TMP, exist_ok=True)
    cam, ground, sil = sk.setup(scene)
    rest_pose()
    heights = {}
    for key, scales in VARIANTS:
        heights[key] = apply_variant(scales)
        print("WARIANT %s: wzrost z kapeluszem %.2f m" % (key, heights[key]))
        sk.mood(scene, "day", ground, sil)
        for vname, (pos, target, lens, res) in VIEWS.items():
            sk.shot(scene, cam, os.path.join(TMP, "d_%s_%s.png" % (vname, key)), pos, target, lens, res)
        sk.mood(scene, "silhouette", ground, sil)
        for vname in ("front", "side"):
            pos, target, lens, res = VIEWS[vname]
            sk.shot(scene, cam, os.path.join(TMP, "s_%s_%s.png" % (vname, key)), pos, target, lens, res)
    keys = [k for k, _ in VARIANTS]
    rows = []
    for vname in VIEWS:
        out = os.path.join(TMP, "row_d_%s.png" % vname)
        sk.stack([os.path.join(TMP, "d_%s_%s.png" % (vname, k)) for k in keys], out, "h")
        rows.append(out)
    sk.stack(rows, os.path.join(SKETCH_DIR, "farmer_sil_1_views.png"), "v")
    rows = []
    for vname in ("front", "side"):
        out = os.path.join(TMP, "row_s_%s.png" % vname)
        sk.stack([os.path.join(TMP, "s_%s_%s.png" % (vname, k)) for k in keys], out, "h")
        rows.append(out)
    sk.stack(rows, os.path.join(SKETCH_DIR, "farmer_sil_2_black.png"), "v")
    print("arkusze: farmer_sil_1_views.png, farmer_sil_2_black.png")
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "source", "farmer_silhouette_sketch.blend"), copy=True)


main()
