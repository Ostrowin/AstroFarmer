"""Uprawy farmy do gry wg zaakceptowanych szkiców (art/source/sketches/farm_plants_*): Voidberry, Crystal Bloom
i Snapper w wariancie A (dzwon). Kształty biorą funkcje ze szkicu (tools/blender/farm_plants_sketch.py) w trybie GAME:
bez wygładzania, z rzadszą siatką.

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/farm_plants.py [-- voidberry crystal_bloom snapper]

Gatunki: Voidberry, Crystal Bloom, Snapper oraz Boomshroom (węzeł Cap: gra ściska go przy wybuchu), Mistbloom (węzeł Orbs:
gra obraca krople), Moonpetal (świeci tylko nocą) i Glade Bloom (wcześniej bez modelu).
Zapisuje art/models/plants/<id>.glb z węzłami <id>_stage0..2 (PlantVisuals zostawia jeden i nazywa go Stage).
Snapper, etap 2: węzeł Head (korona; gra przechyla ją w stronę gracza) i zawiasy Claw0..Claw5 w pozycji zamkniętej
(obrót tylko wokół pionu). Gra rozchyla pazury: rotation.z = PlantVisuals.CLAW_OPEN, chwyt = rotation.z do 0.
Kolory w wierzchołkach "Col" (gra włącza vertex_color_use_as_albedo dla tych upraw). Materiały świecące eksportują się
jako zwykła emisja o stałej sile (pulsowanie liczy gra). W konsoli liczba trójkątów każdego etapu.
"""
import bpy, os, sys

sys.path.insert(0, os.path.dirname(__file__))
import farm_plants_sketch as fs  # noqa: E402

fs.GAME = True
al = fs.al
OUT = os.path.join(al.ROOT, "art", "models", "plants")
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
# Siła świecenia w grze (emission_energy_multiplier); kolor bierze się z materiału szkicu.
GLOW = {"FPCrystal": 1.4, "FPMouth": 1.5, "FPSpeck": 4.0, "FPLure": 4.0, "FPCoral": 4.0,
        "FPEmber": 3.0, "FPMist": 2.5, "FPMoon": 1.8, "FPPearl": 3.0, "FPPollen": 3.0}
# Druga partia (szkice farm_plants_7_*): Honeybell zostaje przy dzisiejszym modelu (tools/blender/marsh_bonepicker.py).
BATCH2 = [s for s in fs.SPECIES2 if s[1] != "honeybell"]


def flatten_glow():
    """Materiały świecące ze szkicu mają siłę świecenia z węzłów (UV); glTF jej nie przeniesie, więc stała wartość."""
    for name, strength in GLOW.items():
        m = bpy.data.materials.get(name)
        if m is None:
            continue
        bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        sock = bsdf.inputs["Emission Strength"]
        for link in list(sock.links):
            m.node_tree.links.remove(link)
        sock.default_value = strength


def tris(objs):
    n = 0
    for o in objs:
        if o.type == "MESH":
            o.data.calc_loop_triangles()
            n += len(o.data.loop_triangles)
    return n


def crop(pid, make):
    out = []
    for k in range(3):
        objs = [o for o in (make(k, 1.0) if pid == "snapper" else make(k)) if o]
        stage = bpy.data.objects.new("%s_stage%d" % (pid, k), None)
        bpy.context.scene.collection.objects.link(stage)
        for o in objs:
            if o.parent is None:
                o.parent = stage
        print("TRIS %s stage%d: %d" % (pid, k, tris(objs)))
        out += [stage] + objs
    return out


def export(objs, filename):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = next(o for o in objs if o.type == "MESH")
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, filename), export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_vertex_color="NAME", export_vertex_color_name="Col")
    print("exported", filename)
    for o in objs:
        bpy.data.objects.remove(o, do_unlink=True)


def main():
    flatten_glow()
    for title, pid, make in fs.SPECIES + BATCH2:
        if ARGV and pid not in ARGV:
            continue
        export(crop(pid, make), pid + ".glb")


if __name__ == "__main__":
    main()
