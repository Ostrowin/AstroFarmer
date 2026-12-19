"""Szkic: hełm farmera jako nieprzezroczysta bańka, mniejsza niż dziś (kapelusz bez zmian). Do akceptacji; gry nie zmienia.
Runda 2 (2026-11-30): autor odrzucił skorupy A/B/C (arkusze helmet2_*): „taki jak jest, czyli bańka, ale nieprzezroczysta”,
inspiracja Commando z Risk of Rain 2. Bierzemy zasady (gładka kula, duży jednolity wizjer w jednym mocnym kolorze,
mało czystych detali), nie wygląd.

Uruchom (Blender 5.2, bez okna; otwiera źródło farmera, NIE zapisuje go). Od wdrożenia wariantu D (2026-12-01)
player.blend ma już nową bańkę, więc szkic odtwarza się na kopii sprzed zmiany:
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio art/source/player_before_bubble.blend -P tools/blender/helmet_sketch.py
Wynik: art/source/sketches/helmet3_body.png (cała postać z ukosa: dziś, D, E, F),
       helmet3_head.png (głowa: z ukosa, z boku, od tyłu jak kamera gry; kolumny dziś, D, E, F),
       helmet3_night.png (nocą, z ukosa). Klatki pośrednie w katalogu tymczasowym, arkusze składa ffmpeg.
Warianty: kula o promieniu 0,22 m zamiast 0,27 m (ok. 20% mniejsza), dół na kołnierzu, kapelusz na czubku; wizjer
z przodu w kształcie zaokrąglonego prostokąta, cienka linia łączenia, małe śruby po bokach, kratka na karku.
  D - ciepła biel, bursztynowy wizjer (lekko świeci),
  E - łupkowy niebieskoszary, bursztynowy wizjer,
  F - ciepła biel, ciemny lustrzany wizjer (turkusowy połysk).
"""
import bpy, bmesh, math, os, sys, shutil, subprocess, tempfile
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(__file__))
from chars import helmet as hl  # noqa: E402  (bańka, materiały, narzędzia siatek: wspólne z player_helmet.py)

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SKETCH_DIR = os.path.join(ROOT, "art", "source", "sketches")
TMP = os.path.join(tempfile.gettempdir(), "helmet_sketch")
FAST = os.environ.get("SKETCH_FAST") == "1"
scene = bpy.context.scene
rig = bpy.data.objects["PlayerRig"]
body = bpy.data.objects["Player_Mesh"]
mat = hl.mat
M = hl.materials()
M["slate"] = mat("PL_HelmetSlate", (0.33, 0.4, 0.48), 0.35)  # wariant E (odrzucony)
M["visor"] = mat("PL_Visor", (0.02, 0.1, 0.12), 0.06, 0.35)  # wariant F (odrzucony)


def head_center():
    return hl.head_center(body)


def variant_d(c):
    return [hl.bubble(c, "HelmetD", M["white"], M["amber"], M["dark"])]


def variant_e(c):
    return [hl.bubble(c, "HelmetE", M["slate"], M["amber"], M["dark"])]


def variant_f(c):
    return [hl.bubble(c, "HelmetF", M["white"], M["visor"], M["dark"])]


def parent_to_head(objs):
    rig.data.pose_position = "REST"
    bpy.context.view_layer.update()
    head = rig.matrix_world @ rig.pose.bones["head"].matrix
    for o in objs:
        o.parent = rig
        o.parent_type = "BONE"
        o.parent_bone = "head"
        o.matrix_parent_inverse = (head @ Matrix.Translation(Vector((0, rig.data.bones["head"].length, 0)))).inverted()
    rig.data.pose_position = "POSE"
    bpy.context.view_layer.update()


# ------------------------------------------------------------------ scena i render

def setup():
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = eng
            break
        except TypeError:
            pass
    try:
        scene.eevee.taa_render_samples = 16 if FAST else 64
    except Exception:
        pass
    scene.view_settings.view_transform = "AgX"
    for o in list(bpy.data.objects):
        if o.type in ("LIGHT", "CAMERA"):
            bpy.data.objects.remove(o, do_unlink=True)
    w = bpy.data.worlds.new("HelmetW")
    scene.world = w
    w.use_nodes = True
    sun = bpy.data.lights.new("Key", "SUN")
    sun.angle = math.radians(5)
    so = bpy.data.objects.new("Key", sun)
    scene.collection.objects.link(so)
    so.rotation_euler = (math.radians(55), 0, math.radians(-35))
    rim = bpy.data.lights.new("Rim", "SUN")
    ro = bpy.data.objects.new("Rim", rim)
    scene.collection.objects.link(ro)
    ro.rotation_euler = (math.radians(65), 0, math.radians(160))
    bpy.ops.mesh.primitive_plane_add(size=40)
    g = bpy.context.active_object
    gm = mat("SketchGround", (0.42, 0.47, 0.44), 0.8)
    g.data.materials.append(gm)
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    # Poza z animacji Idle (żeby nie stał w pozie spoczynkowej).
    act = bpy.data.actions.get("Idle")
    if act:
        rig.animation_data_create()
        rig.animation_data.action = act
        try:
            if act.slots:
                rig.animation_data.action_slot = act.slots[0]
        except Exception:
            pass
        for tr in rig.animation_data.nla_tracks:
            tr.mute = True
        scene.frame_set(12)
    return cam


def mood(night):
    bg = next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND")
    key, rim = bpy.data.lights["Key"], bpy.data.lights["Rim"]
    if night:
        bg.inputs["Color"].default_value = (0.006, 0.008, 0.02, 1)
        key.energy, key.color = 0.15, (0.6, 0.65, 1.0)
        rim.energy, rim.color = 0.4, (0.55, 0.45, 1.0)
    else:
        bg.inputs["Color"].default_value = (0.55, 0.6, 0.66, 1)
        bg.inputs["Strength"].default_value = 0.5
        key.energy, key.color = 2.5, (1.0, 0.92, 0.8)
        rim.energy, rim.color = 1.0, (0.7, 0.8, 1.0)


def shot(cam, path, pos, target, lens, res):
    cam.location = pos
    cam.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lens
    k = 0.5 if FAST else 1.0
    scene.render.resolution_x, scene.render.resolution_y = int(res[0] * k), int(res[1] * k)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    os.makedirs(TMP, exist_ok=True)
    cam = setup()
    c, size = head_center()
    print("głowa: środek", tuple(round(x, 3) for x in c), "rozmiar", tuple(round(x, 3) for x in size))
    orig = body.data
    no_glass = orig.copy()
    bm = bmesh.new()
    bm.from_mesh(no_glass)
    gi = [i for i, m in enumerate(no_glass.materials) if m and m.name == "PL_Glass"]
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index in gi], context="FACES")
    bm.to_mesh(no_glass)
    bm.free()
    variants = [("now", None), ("D", variant_d), ("E", variant_e), ("F", variant_f)]
    built = {}
    for key, fn in variants:
        if fn:
            built[key] = fn(c)
            parent_to_head(built[key])
            for o in built[key]:
                o.hide_render = True
    hc = c + Vector((0, 0, 0.05))
    views = {
        "body": ((1.6, -2.9, 1.5), (0, 0, 0.98), 50, (600, 900)),
        "q": ((0.8, -1.45, 1.95), hc + Vector((0, 0, 0.03)), 70, (600, 600)),
        "side": ((1.55, 0.0, 1.78), hc + Vector((0, 0, 0.03)), 70, (600, 600)),
        "back": ((0.0, 1.9, 2.35), hc - Vector((0, 0, 0.1)), 70, (600, 600)),
    }
    for night in (False, True):
        mood(night)
        for key, fn in variants:
            body.data = orig if key == "now" else no_glass
            for k2, objs in built.items():
                for o in objs:
                    o.hide_render = k2 != key
            for vname, (pos, target, lens, res) in views.items():
                if night and vname != "q":
                    continue
                shot(cam, os.path.join(TMP, "%s_%s_%s.png" % ("n" if night else "d", vname, key)), pos, target, lens, res)
    ff = shutil.which("ffmpeg")
    if ff:
        def row(prefix, vname):
            return [os.path.join(TMP, "%s_%s_%s.png" % (prefix, vname, k)) for k, _ in variants]

        def stack(files, out, how):
            args = [ff, "-y", "-loglevel", "error"]
            for f in files:
                args += ["-i", f]
            args += ["-filter_complex", "%sstack=inputs=%d" % (how, len(files)), out]
            subprocess.run(args, check=False)

        stack(row("d", "body"), os.path.join(SKETCH_DIR, "helmet3_body.png"), "h")
        rows = []
        for vname in ("q", "side", "back"):
            out = os.path.join(TMP, "row_%s.png" % vname)
            stack(row("d", vname), out, "h")
            rows.append(out)
        stack(rows, os.path.join(SKETCH_DIR, "helmet3_head.png"), "v")
        stack(row("n", "q"), os.path.join(SKETCH_DIR, "helmet3_night.png"), "h")
        print("arkusze: helmet3_body.png, helmet3_head.png, helmet3_night.png")
    else:
        print("brak ffmpeg, klatki w", TMP)
    body.data = orig
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "source", "helmet_sketch.blend"), copy=True)


main()
