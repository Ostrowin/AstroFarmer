"""Eksport postaci do gry: GLB z ustawieniami z kontraktu (docs/Postacie_kontrakt.md, Pliki i eksport)."""
import os
import bpy


def export_glb(path, objects, animations=False):
    """Zapisuje `objects` (armatura, siatki, gniazda) do `path` (.glb). Y w górę, kolor wierzchołków,
    animacje ze ścieżek NLA tylko na życzenie (postacie na animacjach z bibliotek eksportują sam model)."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    for o in bpy.context.scene.objects:
        o.select_set(o in objects)
    bpy.context.view_layer.objects.active = next(o for o in objects if o.type == "ARMATURE")
    kw = dict(filepath=path, export_format="GLB", use_selection=True, export_yup=True, export_animations=animations)
    if animations:
        kw.update(export_animation_mode="NLA_TRACKS", export_anim_slide_to_zero=True)
    bpy.ops.export_scene.gltf(**kw)
    print("EXPORTED", path)
