"""Szkielet dwunożny zgodny z kontraktem postaci (docs/Postacie_kontrakt.md, etap 3b planu postaci).

Nazwy, rodzice i osie kości pochodzą z profilu humanoida Godota (humanoid_profile.json, zrzut:
tests/_dump_humanoid_profile.gd), położenia stawów z proporcji postaci (np. FARMER_A). Każda kość ma dokładnie
obrót z pozy referencyjnej profilu (+Y wzdłuż kości, obrót wokół +X zgina jak skurcz mięśnia), więc animacje
z bibliotek (Quaternius UAL) pasują bez poprawiania osi, a kod gry (IK, patrzenie) wie, jak zgiąć staw.
Poza spoczynkowa T, przód -Y (Blender) = +Z (Godot), lewa strona +X.

Blender (x, y, z) -> glTF/Godot (x, z, -y). Eksporter glTF zostawia kościom ich lokalne osie, więc oś kości
w Godocie to ta sama oś fizyczna co w Blenderze.
"""
import json, math, os
import bpy
from mathutils import Vector

HERE = os.path.dirname(__file__)
PROFILE = json.load(open(os.path.join(HERE, "humanoid_profile.json"), encoding="utf-8"))
CONTRACT = json.load(open(os.path.join(HERE, "contract.json"), encoding="utf-8"))
PROFILE_BONES = {b["name"]: b for b in PROFILE["bones"]}
FINGERS = ("Thumb", "Index", "Middle", "Ring", "Little")
FACE = ("LeftEye", "RightEye", "Jaw")

## Proporcje farmera w wariancie A (krępy, wybrany 2026-12-06): pomiar farmera v1 ze skalami kości wariantu A
## (tools/blender/farmer_silhouette_sketch.py), metry od ziemi, x = odległość od osi ciała.
FARMER_A = {
    "hips": 0.86, "spine": 0.95, "chest": 1.07, "upper_chest": 1.19, "neck": 1.305, "head": 1.393, "head_len": 0.26,
    "shoulder": (0.05, 1.295), "arm": (0.274, 1.244),
    "upper_arm": 0.266, "lower_arm": 0.238, "hand": 0.179, "hand_width": 0.11,
    "leg_x": 0.11, "hip_joint": 0.845, "knee": 0.492, "ankle": 0.17,
    "ball": (0.13, 0.035), "toe_tip": 0.21, "heel": 0.07,
}


def to_blender(v):
    """Godot (x, y, z) -> Blender (x, -z, y)."""
    return Vector((v[0], -v[2], v[1]))


def profile_axes(name):
    """Osie X, Y, Z kości w pozie referencyjnej profilu, w osiach Blendera."""
    b = PROFILE_BONES[name]
    return to_blender(b["x"]), to_blender(b["y"]), to_blender(b["z"])


def joints(p, fingers=True, face=False):
    """Położenia stawów (głowy kości) w pozie T, w osiach Blendera, dla proporcji `p`."""
    j = {"Root": Vector((0, 0, 0)), "Hips": Vector((0, 0, p["hips"])), "Spine": Vector((0, 0, p["spine"])),
         "Chest": Vector((0, 0, p["chest"])), "UpperChest": Vector((0, 0, p["upper_chest"])),
         "Neck": Vector((0, 0, p["neck"])), "Head": Vector((0, 0, p["head"]))}
    if face:
        j["LeftEye"] = Vector((0.05, -0.12, p["head"] + p["head_len"] * 0.45))
        j["RightEye"] = Vector((-0.05, -0.12, p["head"] + p["head_len"] * 0.45))
        j["Jaw"] = Vector((0, -0.03, p["head"] + p["head_len"] * 0.15))
    hand_len = PROFILE_BONES["LeftMiddleDistal"]["origin"][0] * 2 - PROFILE_BONES["LeftMiddleIntermediate"]["origin"][0] \
        - PROFILE_BONES["LeftHand"]["origin"][0]
    s_len = p["hand"] / hand_len
    s_wid = p["hand_width"] / 0.1
    for side, sx in (("Left", 1.0), ("Right", -1.0)):
        sh_x, sh_z = p["shoulder"]
        arm_x, arm_z = p["arm"]
        j[side + "Shoulder"] = Vector((sh_x * sx, 0, sh_z))
        j[side + "UpperArm"] = Vector((arm_x * sx, 0, arm_z))
        j[side + "LowerArm"] = Vector(((arm_x + p["upper_arm"]) * sx, 0, arm_z))
        hand = Vector(((arm_x + p["upper_arm"] + p["lower_arm"]) * sx, 0, arm_z))
        j[side + "Hand"] = hand
        if fingers:
            ph = to_blender(PROFILE_BONES[side + "Hand"]["origin"])
            for f in FINGERS:
                for seg in (("Metacarpal", "Proximal", "Distal") if f == "Thumb" else ("Proximal", "Intermediate", "Distal")):
                    name = side + f + seg
                    d = to_blender(PROFILE_BONES[name]["origin"]) - ph
                    j[name] = hand + Vector((d.x * s_len, d.y * s_wid, d.z * s_wid))
        x = p["leg_x"] * sx
        j[side + "UpperLeg"] = Vector((x, 0, p["hip_joint"]))
        j[side + "LowerLeg"] = Vector((x, 0, p["knee"]))
        j[side + "Foot"] = Vector((x, 0, p["ankle"]))
        j[side + "Toes"] = Vector((x, -p["ball"][0], p["ball"][1]))
    return j


def _length(name, j, p):
    """Długość kości w Blenderze (tylko do podglądu i końca łańcucha): do kości-końca albo umowna."""
    b = PROFILE_BONES[name]
    kids = [n for n in j if PROFILE_BONES.get(n, {}).get("parent") == name]
    if b["tail"] in j:
        kids = [b["tail"]]
    _x, y, _z = profile_axes(name)
    along = [(j[k] - j[name]).dot(y) for k in kids]
    along = [a for a in along if a > 0.01]
    if along:
        return sum(along) / len(along)
    if name.endswith("Toes"):
        return p["toe_tip"] - p["ball"][0]
    if name == "Head":
        return p["head_len"]
    if name.endswith("Distal"):
        return 0.022
    return 0.08


def build(name, p, fingers=True, face=False, springs=(), location=(0, 0, 0)):
    """Armatura `name` (obiekt Blendera) z kośćmi profilu i łańcuchami sprężystymi.
    springs: [(nazwa, rodzic z profilu, [punkty łańcucha w osiach Blendera])] -> kości <nazwa>_01.._NN
    (oś Y od punktu do następnego). Zwraca obiekt armatury."""
    j = joints(p, fingers, face)
    arm = bpy.data.armatures.new(name + "_Data")
    rig = bpy.data.objects.new(name, arm)
    bpy.context.scene.collection.objects.link(rig)
    rig.location = location
    bpy.context.view_layer.objects.active = rig
    for o in bpy.context.selected_objects:
        o.select_set(False)
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    order = [b["name"] for b in PROFILE["bones"] if b["name"] in j]  # rodzic zawsze przed dzieckiem
    for bname in order:
        x, y, z = profile_axes(bname)
        eb = arm.edit_bones.new(bname)
        eb.head = j[bname]
        eb.tail = j[bname] + y * _length(bname, j, p)
        eb.align_roll(z)
        parent = PROFILE_BONES[bname]["parent"]
        if parent:
            eb.parent = arm.edit_bones[parent]
        eb.use_deform = bname != "Root"
    for chain, parent, points in springs:
        prev = arm.edit_bones[parent]
        for i in range(len(points) - 1):
            eb = arm.edit_bones.new("%s_%02d" % (chain, i + 1))
            eb.head, eb.tail = Vector(points[i]), Vector(points[i + 1])
            eb.roll = 0.0
            eb.parent = prev
            eb.use_connect = i > 0
            prev = eb
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def add_socket(rig, socket, bone, position):
    """Gniazdo Socket_<socket>: pusty obiekt przypięty do kości, w punkcie `position` (osie Blendera, poza T)."""
    assert socket in CONTRACT["sockets"], socket
    e = bpy.data.objects.new(CONTRACT["socket_prefix"] + socket, None)
    e.empty_display_type = "ARROWS"
    e.empty_display_size = 0.06
    bpy.context.scene.collection.objects.link(e)
    e.parent = rig
    e.parent_type = "BONE"
    e.parent_bone = bone
    bpy.context.view_layer.update()
    e.matrix_world = rig.matrix_world.copy() @ _translation(position)
    return e


def _translation(v):
    from mathutils import Matrix
    return Matrix.Translation(Vector(v))


def head_point(rig, bone):
    """Głowa kości w świecie (poza spoczynkowa)."""
    return rig.matrix_world @ rig.data.bones[bone].head_local


def bone_axis(rig, bone, axis="y"):
    m = rig.data.bones[bone].matrix_local
    col = {"x": 0, "y": 1, "z": 2}[axis]
    return (rig.matrix_world.to_3x3() @ Vector((m[0][col], m[1][col], m[2][col]))).normalized()


def angle_deg(a, b):
    return math.degrees(a.angle(b))
