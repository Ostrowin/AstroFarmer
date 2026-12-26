"""Modele olbrzymów Mire Titan do gry (wg zaakceptowanego szkicu, docs/Bagna_Mgiel_szkic.md, sekcja Mire Titan).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/marsh_titan_models.py

Zapisuje art/models/marsh/:
  titan_0..2.glb  - pień z bliznami, konary, huby-schody, dziupla, brody mchu (węzeł Titan) i liście (węzeł Leaves),
                    bez korzeni: korzenie buduje gra (scripts/fx/marsh_titans.gd) pod losowy teren, żeby przechodziły
                    nad kanałami, sięgały sąsiednich olbrzymów i areny,
  titan_0..2.json - dane do kolizji w układzie Godota (Y w górę): oś i promień pnia, najniższe konary (łańcuchy
                    punktów z promieniami), środki i promienie hub, dziupla, końce konarów (`tips`) i linie blizn (`scars`)
                    dla liści i blizn nowego wyglądu (MarshFlora._k_m_titan).
Same dane, bez modeli: dopisz na końcu polecenia `-- data`.
Model stoi na poziomie wody (Y = 0); pień zaczyna się 1,5 m pod wodą.
"""
import bpy, json, math, os, sys
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import forest_props as fp  # noqa: E402  (czyści scenę; Builder, materiały)
import marsh_titans as mt  # noqa: E402

OUT = os.path.join(fp.ROOT, "art", "models", "marsh")
# wariant: (wysokość, promień pnia, ziarno)
VARIANTS = [(88.0, 8.5, 1), (92.0, 9.0, 3), (80.0, 8.0, 5)]

# Materiały to w grze tylko nazwy (MarshProps podmienia je na shader bagna).
for name in ("Blackbark", "MossBeard", "HoneyBead", "TitanLeaf", "TitanShelf", "TitanShelfGill", "TitanScar"):
    fp.M[name] = fp.plain(name, (1, 1, 1), 0.6)


def godot(v):
    """Blender (X, Y, Z w górę) -> Godot (X, Y w górę, Z = -Y)."""
    return [round(v.x, 3), round(v.z, 3), round(-v.y, 3)]


def export(objs, filename):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, filename), export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_vertex_color="NAME", export_vertex_color_name="Col")
    print("exported", filename)


def main():
    os.makedirs(OUT, exist_ok=True)
    for i, (h, r0, seed) in enumerate(VARIANTS):
        b = fp.Builder([])
        lv = fp.Builder([])
        data = mt.titan(b, lv, 0.0, 0.0, lambda x, y: 0.0, height=h, r0=r0, seed=seed, fast=True, roots=False,
                        shelf_rise=(1.0, 1.2))
        trunk = b.finish("Titan")
        mt.moss_tops(trunk)
        leaves = lv.finish("Leaves")
        print("variant", i, "faces", len(trunk.data.polygons), "+ leaves", len(leaves.data.polygons))
        if "data" not in sys.argv:
            export([trunk, leaves], "titan_%d.glb" % i)
        info = {
            "height": h, "r0": r0,
            "trunk": [{"p": godot(p), "r": round(r, 3)} for p, r in data["trunk"]],
            "limbs": [[{"p": godot(p), "r": round(r, 3)} for p, r in zip(pts, radii)] for pts, radii in data["limbs"]],
            "shelves": [{"p": godot(c), "r": round(R, 3)} for c, R in data["shelves"]],
            "hollow": godot(data["hollow"]),
            "tips": [{"p": godot(p), "r": R} for p, R in data["tips"]],
            "scars": [[godot(p) for p in line] for line in data["scars"]],
        }
        with open(os.path.join(OUT, "titan_%d.json" % i), "w", encoding="utf-8") as f:
            json.dump(info, f)
        for o in (trunk, leaves):
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.context.preferences.filepaths.file_preview_type = "NONE"


main()
