"""Sprawdzenie kontraktu postaci w Blenderze, przed eksportem (docs/Postacie_kontrakt.md).

Te same reguły co walidator w Godocie (tests/test_characters.gd), liczby z contract.json, nazwy i osie kości
z humanoid_profile.json. Błąd zatrzymuje eksport: zły model nie trafia do gry.
"""
import math
import bpy
from mathutils import Vector

from . import skeleton as sk

C = sk.CONTRACT


def problems(rig, meshes, klass):
    """Lista opisów problemów (pusta = zgodny). rig: obiekt armatury, meshes: siatki postaci, klass: klasa budżetu."""
    out = []
    bones = rig.data.bones
    names = [b.name for b in bones]
    if rig.name != C["rig_object"]:
        out.append("armatura nazywa się %s, kontrakt: %s" % (rig.name, C["rig_object"]))
    for n in names:
        if n not in sk.PROFILE_BONES and not n.startswith(tuple(C["extra_prefixes"])):
            out.append("names: kość %s spoza profilu i bez przedrostka %s" % (n, C["extra_prefixes"]))
    for n in C["required_biped"]:
        if n not in names:
            out.append("required: brak kości %s" % n)
    # Osie: X i Y każdej kości z profilu jak w pozie referencyjnej (dokładność: axis_tolerance_deg).
    tol = C["axis_tolerance_deg"]
    for n in names:
        if n not in sk.PROFILE_BONES:
            continue
        px, py, _pz = sk.profile_axes(n)
        if sk.angle_deg(sk.bone_axis(rig, n, "x"), px) > tol or sk.angle_deg(sk.bone_axis(rig, n, "y"), py) > tol:
            out.append("bone_roll: osie kości %s inne niż w profilu" % n)
    # Poza T: ramię od barku do łokcia poziomo na zewnątrz.
    if all(n in names for n in ("LeftUpperArm", "LeftLowerArm", "RightUpperArm", "RightLowerArm")):
        la = (sk.head_point(rig, "LeftLowerArm") - sk.head_point(rig, "LeftUpperArm")).normalized()
        ra = (sk.head_point(rig, "RightLowerArm") - sk.head_point(rig, "RightUpperArm")).normalized()
        if la.dot(Vector((1, 0, 0))) < 0.9 or ra.dot(Vector((-1, 0, 0))) < 0.9:
            out.append("rest_pose: ramiona nie w pozie T")
    # Obiekty bez obrotu i skali (skala zawsze w siatce), armatura w początku układu.
    for o in [rig] + list(meshes):
        if any(abs(a) > 1e-4 for a in o.rotation_euler) or any(abs(s - 1) > 1e-4 for s in o.scale):
            out.append("root_transform: %s ma obrót albo skalę obiektu" % o.name)
    if rig.location.length > 1e-4:
        out.append("root_transform: armatura poza początkiem układu")
    # Siatki: dół na ziemi, każdy wierzchołek przypięty do kości, budżet.
    zmin, tris, mats = math.inf, 0, set()
    for o in meshes:
        me = o.data
        for poly in me.polygons:
            tris += len(poly.vertices) - 2
        mats.update(m.name for m in me.materials if m)
        zmin = min(zmin, min((o.matrix_world @ v.co).z for v in me.vertices))
        groups = {g.index for g in o.vertex_groups if g.name in names}
        loose = sum(1 for v in me.vertices if not any(g.group in groups and g.weight > 0 for g in v.groups))
        if loose:
            out.append("skin: %s ma %d wierzchołków bez kości" % (o.name, loose))
        if not any(m.type == "ARMATURE" and m.object == rig for m in o.modifiers):
            out.append("skin: %s bez modyfikatora Armature" % o.name)
    if abs(zmin) > C["ground_tolerance"]:
        out.append("ground: dół siatki z = %.3f" % zmin)
    budget = C["budgets"].get(klass)
    if budget is None:
        out.append("location: nieznana klasa budżetu %s" % klass)
    else:
        if tris > budget["tris"]:
            out.append("tris: %d > %d" % (tris, budget["tris"]))
        if len(mats) > budget["materials"]:
            out.append("materials: %d > %d" % (len(mats), budget["materials"]))
        if len(names) > budget["bones"]:
            out.append("bones: %d > %d" % (len(names), budget["bones"]))
    # Gniazda: nazwy z listy, przypięte do kości tej armatury.
    for o in bpy.context.scene.objects:
        if o.name.startswith(C["socket_prefix"]):
            short = o.name[len(C["socket_prefix"]):]
            if short not in C["sockets"] or o.parent != rig or o.parent_type != "BONE" or o.parent_bone not in names:
                out.append("sockets: %s" % o.name)
    return out, {"tris": tris, "materials": len(mats), "bones": len(names)}


def require(rig, meshes, klass):
    """Jak problems(), ale błąd zatrzymuje skrypt. Zwraca statystyki."""
    found, stats = problems(rig, meshes, klass)
    print("KONTRAKT %s: %d trójkątów, %d materiałów, %d kości" % (klass, stats["tris"], stats["materials"], stats["bones"]))
    if found:
        for f in found:
            print("  KONTRAKT BŁĄD", f)
        raise SystemExit("model niezgodny z kontraktem postaci (%d problemów)" % len(found))
    print("KONTRAKT OK")
    return stats
