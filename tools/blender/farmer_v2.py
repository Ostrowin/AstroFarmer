"""Farmer v2, wariant B „polowy” (etap 4b planu postaci): model do gry na szkielecie z kontraktu.

Części: tools/blender/chars/farmer.py (build_model: ciało uproszczone do budżetu, zużycie w kolorze, wygładzone wagi,
jedna siatka, 6 materiałów), szkielet: chars/skeleton.py (proporcje A, osie z profilu, kości sprężyste plecaka,
kapelusza, rurki, chustki, anteny i sakw), gniazda z kontraktu. Kontrakt sprawdzony przed eksportem.
Uruchom (Blender 5.2, bez okna, od pustej sceny):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup -noaudio -P tools/blender/farmer_v2.py
Wynik: art/models/chars/farmer/farmer_b.glb, art/source/farmer_b.blend (poza T),
       podgląd art/source/sketches/farmer_b_views.png (z ukosa, z przodu, z boku, od tyłu) i farmer_b_close.png.
Potem w Godocie: --import, tests/_setup_char_imports.tscn, --import (kontrakt: docs/Postacie_kontrakt.md).
"""
import bpy, os, sys, tempfile

sys.path.insert(0, os.path.dirname(__file__))
from chars import contract, export, farmer, sketch, skeleton as sk  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
VARIANT = "B"
GLB = os.path.join(ROOT, "art", "models", "chars", "farmer", "farmer_b.glb")
BLEND = os.path.join(ROOT, "art", "source", "farmer_b.blend")
OUT = os.path.join(ROOT, "art", "source", "sketches")
TMP = os.path.join(tempfile.gettempdir(), "farmer_b")
VIEWS = {
    "q": ((2.6, -4.6, 1.5), (0, 0, 0.92), 60, (620, 860)),
    "front": ((0.0, -6.0, 1.0), (0, 0, 0.92), 68, (620, 860)),
    "side": ((6.0, 0.0, 1.0), (0, 0, 0.92), 68, (620, 860)),
    "back": ((-2.2, 4.8, 1.9), (0, 0, 1.0), 60, (620, 860)),
}
CLOSE = {
    "close_front": ((1.15, -1.75, 1.55), (0, -0.02, 1.25), 55, (700, 760)),
    "close_back": ((-1.1, 1.8, 1.65), (0, 0.1, 1.22), 55, (700, 760)),
    "close_legs": ((0.9, -1.6, 0.55), (0, -0.02, 0.45), 55, (700, 760)),
}


def main():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    os.makedirs(TMP, exist_ok=True)
    mats = farmer.materials()
    rig = sk.build(sk.CONTRACT["rig_object"], farmer.P, fingers=True, face=False, springs=farmer.springs(VARIANT))
    mesh = farmer.build_model(rig, VARIANT, mats)
    sockets = farmer.add_sockets(rig)
    contract.require(rig, [mesh], "farmer")
    export.export_glb(GLB, [rig, mesh] + sockets)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND)

    rig.hide_render = True
    farmer.pose_a(rig)
    scene = bpy.context.scene
    cam, ground, sil = sketch.setup(scene)
    sketch.mood(scene, "day", ground, sil)
    for name, (pos, target, lens, res) in {**VIEWS, **CLOSE}.items():
        sketch.shot(scene, cam, os.path.join(TMP, name + ".png"), pos, target, lens, res)
    sketch.stack([os.path.join(TMP, n + ".png") for n in VIEWS], os.path.join(OUT, "farmer_b_views.png"), "h")
    sketch.stack([os.path.join(TMP, n + ".png") for n in CLOSE], os.path.join(OUT, "farmer_b_close.png"), "h")
    print("PODGLĄD farmer_b_views.png, farmer_b_close.png")


main()
