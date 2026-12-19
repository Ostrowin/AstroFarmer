"""Hełm farmera do gry: nieprzezroczysta bańka z bursztynowym wizjerem (wariant D, wybór autora 2026-12-01) zamiast
szklanej bańki, kapelusz niżej, żeby nachodził na hełm (chars.helmet.HAT_DROP).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio art/source/player.blend -P tools/blender/player_helmet.py
  (dodaj `-- --no-export`, żeby tylko zapisać .blend bez eksportu player.glb)

Co robi (można uruchamiać wiele razy, wynik zawsze ten sam):
  * przy pierwszym uruchomieniu kopia zapasowa art/source/player_before_bubble.blend,
  * usuwa z Player_Mesh szklaną bańkę (PL_Glass) i poprzedni hełm (materiały chars.helmet.HELMET_MATS),
  * buduje bańkę (chars.helmet.bubble), przypisuje ją w całości do kości `head` i dołącza do Player_Mesh,
  * kapelusz HAT_DROP m niżej niż w oryginale (bez kumulacji przy kolejnych uruchomieniach),
  * zapisuje player.blend i eksportuje art/models/player.glb tymi samymi ustawieniami co player_locomotion.py.
"""
import bpy, bmesh, os, sys

sys.path.insert(0, os.path.dirname(__file__))
from chars import helmet as hl  # noqa: E402
import player_locomotion as pl  # noqa: E402  (tylko eksport; animacje liczy się osobno, main się tu nie uruchamia)

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BACKUP = os.path.join(ROOT, "art", "source", "player_before_bubble.blend")
body = bpy.data.objects["Player_Mesh"]


def with_body(op, selected=None):
    sel = selected or [body]
    with bpy.context.temp_override(object=body, active_object=body, selected_objects=sel, selected_editable_objects=sel):
        op()


def strip_old():
    """Usuwa szklaną bańkę i poprzedni hełm; zwraca liczbę usuniętych ścian."""
    me = body.data
    names = ("PL_Glass",) + hl.HELMET_MATS
    idx = {i for i, m in enumerate(me.materials) if m and m.name in names}
    bm = bmesh.new()
    bm.from_mesh(me)
    faces = [f for f in bm.faces if f.material_index in idx]
    bmesh.ops.delete(bm, geom=faces, context="FACES")
    bm.to_mesh(me)
    bm.free()
    with_body(bpy.ops.object.material_slot_remove_unused)
    return len(faces)


def add_bubble():
    c, size = hl.head_center(body)
    M = hl.materials()
    obj = hl.bubble(c, "HelmetBubble", M["white"], M["amber"], M["dark"])
    obj.vertex_groups.new(name="head").add(range(len(obj.data.vertices)), 1.0, "REPLACE")
    n = len(obj.data.polygons)
    with_body(bpy.ops.object.join, [body, obj])
    return c, n


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not os.path.exists(BACKUP):
        bpy.ops.wm.save_as_mainfile(filepath=BACKUP, copy=True)
        print("BACKUP", BACKUP)
    removed = strip_old()
    c, added = add_bubble()
    delta = hl.lower_hat(body, hl.HAT_DROP)
    print("HELMET usunięto ścian %d, bańka %d ścian wokół %s, kapelusz obniżony o %.3f m (razem %.3f)"
          % (removed, added, tuple(round(x, 3) for x in c), delta, hl.HAT_DROP))
    print("MATERIALS", [m.name for m in body.data.materials])
    bpy.ops.wm.save_mainfile()
    print("SAVED", bpy.data.filepath)
    if "--no-export" not in args:
        pl.export()


main()
