"""Modele stworzeń Bagien Mgieł do gry (wg zaakceptowanych szkiców marsh_stage1_*, plan docs/Bagna_Mgiel_etap1.md).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/marsh_creatures.py

Zapisuje art/models/marsh/:
  razorwing.glb            - węzły Body, WingFL, WingFR, WingBL, WingBR (początek skrzydła = nasada;
                             machanie w kodzie: obrót wokół osi Z w Godocie, czyli wzdłuż ciała)
  puffer_frog.glb          - ropucha w spoczynku
  puffer_frog_inflated.glb - ta sama nadęta (świecące worki jadu, kolce); gra podmienia modele
  toxin_gland.glb          - znajdźka: gruczoł z toksyną (łup ze stworzeń bagna)
  leech.glb                - pijawka (0,6 m, prosta: wije się w shaderze), głowa z przodu, przyssawka z tyłu
  shoebill.glb             - Stilt Shoebill stojący (2,6 m, początek układu = poziom wody; stopy 0,4 m pod wodą): węzły
                             Body, WingL, WingR (rozpostarte skrzydła do lotu, początek w barku; gra pokazuje je przy odlocie)
  shoebill_strike.glb      - ten sam w chwili dziobnięcia (szyja i dziób wyrzucone w przód i w dół)
  basilisk.glb             - Bog Basilisk w biegu (ok. 4,5 m z ogonem; grzebień, hipnotyczne oczy)
  bog_iron.glb             - znajdźka: bryłki rudy darniowej (z dna pod tęczowym kożuchem)
  plan_scroll.glb          - znajdźka "plan": zwinięty pergamin z mapką (projekty, np. Waders w dziupli olbrzyma)
  waders.glb               - Waders: gumowe spodniobuty po pierś na szelkach (ikona, ulepszenie)
  honey_tea.glb            - kubek Honey Tea (ikona dania)
Przód modeli = -Y w Blenderze (po eksporcie glTF = +Z w Godocie). Szkice budują przodem do +X,
więc każda siatka jest na koniec obracana o -90° wokół Z.
"""
import bpy, math, os, sys
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(__file__))
import marsh_stage1_sketch as sk  # noqa: E402  (materiały i budowniczowie ze szkiców; main nie rusza)
import forest_props as fp  # noqa: E402

OUT = os.path.join(fp.ROOT, "art", "models", "marsh")
Builder, tube = fp.Builder, fp.tube
TURN = Matrix.Rotation(-math.pi / 2, 4, "Z")  # szkic: przód +X -> gra: przód -Y


def turned(obj, scale=1.0):
    """Obraca siatkę (i położenie węzła) tak, żeby przód był na -Y; opcjonalnie skaluje."""
    m = TURN @ Matrix.Scale(scale, 4)
    obj.data.transform(m)
    obj.location = m @ obj.location
    return obj


def razorwing_parts(scale=1.5):
    """Ciało (głowa, oczy, odwłok w pasy, nogi, żuwaczki) i cztery skrzydła z początkiem w nasadzie."""
    b = Builder([])
    teal = (0.05, 0.2, 0.22)
    orange = (0.85, 0.35, 0.06)
    sk.lsphere(b, Vector((0, 0, 0)), 0.11, "Chitin", scale=(1.3, 1.0, 0.95), color=sk.const(teal))
    sk.lsphere(b, Vector((0.17, 0, 0.01)), 0.075, "Chitin", color=sk.const(teal))
    for sy in (-1, 1):
        sk.lsphere(b, Vector((0.2, 0.06 * sy, 0.035)), 0.058, "RazorEye", seg=14, color=sk.const((0.2, 0.8, 0.6), 1.0))
    pts = [Vector((-0.08 - 0.095 * k, 0, -0.012 * k)) for k in range(10)]
    radii = [0.05 * (1 - 0.55 * k / 9) for k in range(10)]
    tube(b, pts, radii, "Chitin", seg=10,
         color=lambda u, v, p: (*orange, 0.0) if (int(u * 18) % 3 == 0 and 0.08 < u < 0.92) else (*teal, 0.0))
    for i in range(3):
        for sy in (-1, 1):
            p0 = Vector((0.05 - i * 0.05, 0.03 * sy, -0.06))
            p1 = p0 + Vector((0.04, 0.09 * sy, -0.07))
            p2 = p1 + Vector((0.03, 0.03 * sy, -0.08))
            tube(b, [p0, p1, p2], [0.009, 0.007, 0.003], "Chitin", seg=4, color=sk.const((0.04, 0.06, 0.06)))
    for sy in (-1, 1):
        tube(b, [Vector((0.23, 0.02 * sy, -0.03)), Vector((0.28, 0.035 * sy, -0.05)), Vector((0.3, 0.0, -0.065))],
             [0.013, 0.009, 0.003], "Chitin", seg=5, color=sk.const(orange))
    body = turned(b.finish("Body"), scale)
    wings = []
    for nm, x0, sy, sweep, L in (("WingFL", 0.03, 1, 0.18, 0.62), ("WingFR", 0.03, -1, 0.18, 0.62),
                                 ("WingBL", -0.06, 1, -0.12, 0.58), ("WingBR", -0.06, -1, -0.12, 0.58)):
        root = Vector((x0, 0.05 * sy, 0.06))
        span = Vector((math.sin(sweep), sy * math.cos(sweep), 0.08)).normalized()
        chord = Vector((1, 0, 0))
        w = Builder([])

        def pos(u, v, span=span, L=L):
            wd = 0.15 * math.sin(math.pi * min(1.0, 0.1 + 0.9 * u)) ** 0.6
            return span * (L * u) + chord * ((v - 0.5) * wd) + Vector((0, 0, 0.03 * math.sin(u * math.pi)))

        # U = od nasady do końca skrzydła: shader świeci mocniej na brzegu (żyłki w kolorze wierzchołków)
        w.grid(pos, 12, 4, "Membrane", color=lambda u, v, p: (0.75, 0.9, 0.95, 0.4 + 0.6 * u))
        obj = w.finish(nm)
        obj.location = root
        wings.append(turned(obj, scale))
    return [body] + wings


def leech_model(L=0.6):
    """Pijawka: ciemne, pierścieniowane ciało, pomarańczowy pasek na grzbiecie (alfa 1 = tli się nocą), większa
    przyssawka z tyłu. Prosta (wicie robi shader `wriggle`), głowa w początku układu, ciało do tyłu (-X w szkicu)."""
    b = Builder([])
    pts = [Vector((-t / 11 * L, 0, 0.0)) for t in range(12)]
    radii = [L * 0.065 * (0.35 + 0.65 * math.sin(math.pi * min(1.0, t / 11 * 1.05 + 0.03))) for t in range(12)]
    radii[-1] *= 1.3

    def col(u, v, p):
        c = Vector((0.045, 0.05, 0.025)) * (0.85 + 0.15 * math.sin(u * 70))
        stripe = max(0.0, 1.0 - min(1.0, abs(v - 0.25) / 0.06))
        c = c.lerp(Vector((0.6, 0.22, 0.06)), stripe * 0.85)
        return (c.x, c.y, c.z, stripe)

    tube(b, pts, radii, "Leech", seg=10, color=col, cap_end=True)
    return b.finish("Leech")


def shoebill_parts():
    """Stilt Shoebill stojący (Body) i rozpostarte skrzydła do lotu (WingL, WingR; początek w barku, w grze ukryte,
    dopóki ptak nie odlatuje): łupkowoszare, ciemniejsze lotki."""
    body = turned(sk.shoebill("Body"))
    wings = []
    for nm, sy in (("WingL", 1), ("WingR", -1)):
        w = Builder([])
        out_dir = Vector((-0.05, sy, 0.08)).normalized()
        sk.bird_wing_round(w, Vector((0, 0, 0)), out_dir, Vector((-1, 0, 0.05)).normalized(), 1.25, 16, 0.0, seed=sy + 21,
                           dark=(0.12, 0.14, 0.17), light=(0.34, 0.38, 0.43), arm=(0.28, 0.32, 0.37), covert=(0.32, 0.36, 0.41))
        obj = w.finish(nm)
        obj.location = Vector((0.12, 0.3 * sy, 1.86))
        wings.append(turned(obj))
    return [body] + wings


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
    export(razorwing_parts(), "razorwing.glb")
    export([turned(sk.puffer_frog("PufferFrog"), 1.15)], "puffer_frog.glb")
    export([turned(sk.puffer_frog("PufferFrogInflated", inflated=True), 1.15)], "puffer_frog_inflated.glb")
    export([turned(sk.toxin_gland("ToxinGland"), 1.6)], "toxin_gland.glb")
    export([turned(leech_model())], "leech.glb")
    export(shoebill_parts(), "shoebill.glb")
    export([turned(sk.shoebill("ShoebillStrike", strike=True))], "shoebill_strike.glb")
    export([turned(sk.basilisk("Basilisk"), 1.3)], "basilisk.glb")
    export([turned(sk.bog_iron("BogIron", film=False), 0.42)], "bog_iron.glb")
    export([turned(sk.marsh_map("PlanScroll"), 1.6)], "plan_scroll.glb")
    export([turned(sk.waders("Waders"))], "waders.glb")
    export([turned(sk.honey_tea("HoneyTea"), 2.0)], "honey_tea.glb")
    bpy.context.preferences.filepaths.file_preview_type = "NONE"
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(fp.ROOT, "art", "source", "marsh_creatures.blend"))


main()
