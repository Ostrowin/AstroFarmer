"""Szkic nowego farmera (etap 4a planu postaci): trzy warianty detalu na szkielecie z kontraktu, proporcje A.

Części: tools/blender/chars/farmer.py (warianty A v1 dopracowany, B polowy, C pionier). Poza A do arkusza
(ręce w dół, lekko zgięte łokcie i palce); w modelu do gry szkielet zostaje w pozie T.
Uruchom (Blender 5.2, bez okna, od pustej sceny):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup -noaudio -P tools/blender/farmer_v2_sketch.py
Wynik: art/source/sketches/farmer2_1_views.png (wiersze: z ukosa, z przodu, z boku, od tyłu; kolumny: A, B, C),
       farmer2_2_close.png (góra z ukosa z przodu i z tyłu), w konsoli trójkąty i materiały wariantów,
       art/source/farmer_v2_sketch.blend (ostatni wariant).
Szybki podgląd: FAST=1 (mniej próbek).
"""
import bpy, os, sys, tempfile

sys.path.insert(0, os.path.dirname(__file__))
from chars import farmer, sketch, skeleton as sk  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "art", "source", "sketches")
TMP = os.path.join(tempfile.gettempdir(), "farmer_v2_sketch")
FAST = os.environ.get("FAST") == "1"
VIEWS = {
    "q": ((2.6, -4.6, 1.5), (0, 0, 0.92), 60, (560, 820)),
    "front": ((0.0, -6.0, 1.0), (0, 0, 0.92), 68, (560, 820)),
    "side": ((6.0, 0.0, 1.0), (0, 0, 0.92), 68, (560, 820)),
    "back": ((-2.2, 4.8, 1.9), (0, 0, 1.0), 60, (560, 820)),
}
CLOSE = {
    "close_front": ((1.15, -1.75, 1.55), (0, -0.02, 1.25), 55, (560, 620)),
    "close_back": ((-1.1, 1.8, 1.65), (0, 0.1, 1.22), 55, (560, 620)),
}


def main():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    os.makedirs(TMP, exist_ok=True)
    mats = farmer.materials()
    rig = sk.build(sk.CONTRACT["rig_object"], farmer.P, fingers=True, face=False, springs=farmer.SPRINGS)
    rig.data.display_type = "STICK"
    rig.hide_render = True
    farmer.pose_a(rig)
    scene = bpy.context.scene
    cam, ground, sil = sketch.setup(scene, samples=16 if FAST else 64)
    sketch.mood(scene, "day", ground, sil)
    for v in farmer.VARIANTS:
        objs = farmer.build(rig, v, mats)
        tris, names = farmer.stats(objs)
        print("WARIANT %s: %d trójkątów, %d materiałów %s" % (v, tris, len(names), names))
        for name, (pos, target, lens, res) in {**VIEWS, **CLOSE}.items():
            sketch.shot(scene, cam, os.path.join(TMP, "%s_%s.png" % (name, v)), pos, target, lens, res)
        if v != farmer.VARIANTS[-1]:
            for o in objs:
                bpy.data.objects.remove(o)
    rows = []
    for name in VIEWS:
        out = os.path.join(TMP, "row_%s.png" % name)
        sketch.stack([os.path.join(TMP, "%s_%s.png" % (name, v)) for v in farmer.VARIANTS], out, "h")
        rows.append(out)
    sketch.stack(rows, os.path.join(OUT, "farmer2_1_views.png"), "v")
    rows = []
    for name in CLOSE:
        out = os.path.join(TMP, "row_%s.png" % name)
        sketch.stack([os.path.join(TMP, "%s_%s.png" % (name, v)) for v in farmer.VARIANTS], out, "h")
        rows.append(out)
    sketch.stack(rows, os.path.join(OUT, "farmer2_2_close.png"), "v")
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "source", "farmer_v2_sketch.blend"))
    print("arkusze: farmer2_1_views.png, farmer2_2_close.png")


main()
