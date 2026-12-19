"""Wspólne narzędzia szkiców postaci: studio (światło, tło, podłoga, kamera), dzień / noc / czarne sylwetki,
render jednego ujęcia i składanie arkuszy przez ffmpeg. Używa tools/blender/farmer_silhouette_sketch.py
(starsze szkice mają jeszcze własne kopie tego kodu)."""
import bpy, math, os, shutil, subprocess
from mathutils import Vector

FAST = os.environ.get("SKETCH_FAST") == "1"


def setup(scene, samples=64):
    """Eevee, AgX, świat, słońce i światło od tyłu, szara podłoga, kamera; usuwa światła i kamery z pliku."""
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = eng
            break
        except TypeError:
            pass
    try:
        scene.eevee.taa_render_samples = 16 if FAST else samples
    except Exception:
        pass
    for o in list(bpy.data.objects):
        if o.type in ("LIGHT", "CAMERA"):
            bpy.data.objects.remove(o, do_unlink=True)
    w = bpy.data.worlds.new("SketchW")
    scene.world = w
    w.use_nodes = True
    key = bpy.data.lights.new("Key", "SUN")
    key.angle = math.radians(5)
    ko = bpy.data.objects.new("Key", key)
    scene.collection.objects.link(ko)
    ko.rotation_euler = (math.radians(55), 0, math.radians(-35))
    rim = bpy.data.lights.new("Rim", "SUN")
    ro = bpy.data.objects.new("Rim", rim)
    scene.collection.objects.link(ro)
    ro.rotation_euler = (math.radians(65), 0, math.radians(160))
    bpy.ops.mesh.primitive_plane_add(size=40)
    ground = bpy.context.active_object
    ground.name = "SketchGround"
    gm = bpy.data.materials.new("SketchGround")
    gm.use_nodes = True
    next(n for n in gm.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = (0.42, 0.47, 0.44, 1)
    ground.data.materials.append(gm)
    sil = bpy.data.materials.new("SketchSilhouette")
    sil.use_nodes = True
    nt = sil.node_tree
    for n in list(nt.nodes):
        if n.type != "OUTPUT_MATERIAL":
            nt.nodes.remove(n)
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (0, 0, 0, 1)
    nt.links.new(em.outputs[0], next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL").inputs["Surface"])
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    return cam, ground, sil


def mood(scene, kind, ground=None, silhouette_mat=None):
    """day: neutralne studio; night: ciemno; silhouette: białe tło, wszystko czarne, bez podłogi."""
    bg = next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND")
    key, rim = bpy.data.lights["Key"], bpy.data.lights["Rim"]
    scene.view_settings.view_transform = "AgX"
    bpy.context.view_layer.material_override = None
    if ground:
        ground.hide_render = kind == "silhouette"
    if kind == "night":
        bg.inputs["Color"].default_value = (0.006, 0.008, 0.02, 1)
        bg.inputs["Strength"].default_value = 1.0
        key.energy, key.color = 0.15, (0.6, 0.65, 1.0)
        rim.energy, rim.color = 0.4, (0.55, 0.45, 1.0)
    elif kind == "silhouette":
        bg.inputs["Color"].default_value = (1, 1, 1, 1)
        bg.inputs["Strength"].default_value = 1.0
        scene.view_settings.view_transform = "Standard"
        bpy.context.view_layer.material_override = silhouette_mat
    else:
        bg.inputs["Color"].default_value = (0.55, 0.6, 0.66, 1)
        bg.inputs["Strength"].default_value = 0.5
        key.energy, key.color = 2.5, (1.0, 0.92, 0.8)
        rim.energy, rim.color = 1.0, (0.7, 0.8, 1.0)


def shot(scene, cam, path, pos, target, lens, res):
    cam.location = pos
    cam.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lens
    k = 0.5 if FAST else 1.0
    scene.render.resolution_x, scene.render.resolution_y = int(res[0] * k), int(res[1] * k)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def stack(files, out, how="h"):
    """Skleja obrazy w rząd (h) albo kolumnę (v) przez ffmpeg; bez ffmpeg zwraca False."""
    ff = shutil.which("ffmpeg")
    if not ff:
        return False
    args = [ff, "-y", "-loglevel", "error"]
    for f in files:
        args += ["-i", f]
    args += ["-filter_complex", "%sstack=inputs=%d" % (how, len(files)), out]
    subprocess.run(args, check=False)
    return True
