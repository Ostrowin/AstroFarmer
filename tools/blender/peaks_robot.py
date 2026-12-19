"""Zamarznięty robot Mroźnych Szczytów do gry: ta sama bryła co w zaakceptowanym szkicu (frost_peaks_sketch.robot()),
postawiona w początku układu, twarzą w -Y Blendera (w Godocie +Z).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/peaks_robot.py

Wynik: art/models/peaks/robot.glb (węzły Robot, RobotIce, RobotIcicles, RobotDrifts; materiały po nazwie:
RobotPaint, RobotDark, RobotVisor, RobotGlow, RobotLamp, Ice, Snow; kolor wierzchołków "Col"), źródło
art/source/peaks_robot.blend. Siedzi na y = 0 (półka), w siadzie ok. 36 m.
"""
import bpy, os, sys
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import frost_peaks_sketch as sk  # noqa: E402  (czyści scenę, materiały szkicu; main() się nie uruchamia)

OUT = os.path.join(sk.ROOT, "art", "models", "peaks")


def main():
    sk.ROBOT = Vector((0.0, 0.0))
    sk.PAD = Vector((0.0, -100.0))     # twarz w -Y Blendera = +Z w Godocie
    sk.SHELF_Z = 1.0                   # robot() stawia bryłę na SHELF_Z - 1 = 0
    sk.robot()
    names = ("Robot", "RobotIce", "RobotIcicles", "RobotDrifts")
    objs = [bpy.data.objects[n] for n in names if n in bpy.data.objects]
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    path = os.path.join(OUT, "robot.glb")
    kwargs = dict(filepath=path, export_format="GLB", use_selection=True, export_apply=True, export_yup=True)
    for extra in ({"export_vertex_color": "NAME", "export_vertex_color_name": "Col"}, {"export_vertex_color": "ACTIVE"}, {}):
        try:
            bpy.ops.export_scene.gltf(**kwargs, **extra)
            break
        except TypeError:
            continue
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs)
    for o in objs:
        lo = [min((o.matrix_world @ v.co)[i] for v in o.data.vertices) for i in range(3)]
        hi = [max((o.matrix_world @ v.co)[i] for v in o.data.vertices) for i in range(3)]
        print(o.name, "bbox", [round(x, 1) for x in lo], [round(x, 1) for x in hi])
    print("exported", path, "triangles", tris)
    try:
        bpy.context.preferences.filepaths.file_preview_type = "NONE"
    except Exception as e:
        print("preview", e)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(sk.ROOT, "art", "source", "peaks_robot.blend"))


main()
