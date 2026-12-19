"""Modele Mroźnych Szczytów do gry (wg zaakceptowanych szkiców peaks_stage1_*, plan docs/Mrozne_Szczyty_etap1.md).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/peaks_models.py [-- nazwy...]

Zapisuje art/models/peaks/:
  thermal_pepper_bush.glb - dziki krzak Thermal Peppera (Parujące Źródła): węzły Bush (łodygi, liście) i Pods (strąki;
                            gra chowa je po zerwaniu)
  thermal_pepper.glb      - znajdźka / ikona: strąk z żarzącymi się nasionami
  warm_bulb.glb           - znajdźka / ikona: bulwa Heater Blooma (plon, do Ember Stew)
  ice_pick.glb            - ikona: czekan z kryształowym ostrzem (ulepszenie z warsztatu)
  frost_core.glb          - znajdźka: sześciokątny kryształ z płatkiem świecącym w środku (łup, żyły w szczelinach)
  shardskipper.glb        - Shardskipper stojący na trzech kolcach (środek na wysokości L/3, przód = krawędź przednich
                            kolców; koziołkowanie liczy gra)
  gale_piper.glb          - Gale Piper: węzły Body, Detail, Lung (początek w środku płuca: gra je nadyma), Leg0..Leg3
                            (początek w biodrze: gra rusza nogami parami)
  cagefrond.glb           - Cagefrond otwarty: Base (bulwa, korzenie), Frond0..Frond6 (początek w nasadzie liścia, liść
                            leży płasko na zewnątrz; gra zamyka klatkę obrotem wokół nasady), Snow (skorupa śniegu)
  driftroller_shell.glb   - Driftroller w śnieżnej kuli (kula R 1,2 m, środek na wysokości 1,2 m)
  driftroller_bare.glb    - Driftroller rozbity: pęcherz jak sterowiec, płetwy, worki gazu, kotwiczki (środek na 1,7 m)
  steamtusk.glb           - Steamtusk spokojny: Body, Detail, Scales, Leg0..Leg5 (początek w biodrze; gra rusza nogami)
  steamtusk_vent.glb      - te same łuski i szczegóły uniesione (DetailVent, ScalesVent): gra podmienia przed szarżą
  puffmite.glb            - Puffmite (środek kulki w początku układu; parę robi gra)
  rimecat.glb             - Rimecat przyczajony: Body, Detail, Leg0..3 (biodro), Arm0..1 (bark), Tail (nasada ogona)
  hoarfrost.glb           - Hoarfrost (matka, skala 1,65, korona): jak Rimecat + Armor (lodowy pancerz, gra go pokazuje)
  rimecat_pelt.glb        - znajdźka: płat futra z igieł szronu (trofeum z bossa)
art/models/plants/:
  heater_bloom.glb        - uprawa Heater Bloom: heater_bloom_stage0..2 (kiełek, rozeta, rozeta z żarzącą się bulwą)
  thermal_pepper.glb      - uprawa Thermal Pepper: thermal_pepper_stage0..2 (kiełek, krzak, krzak ze strąkami)

Materiały to nazwy ze szkiców (AlBody, AlShell, PkGlowEmber...): w grze PeaksProps.apply podmienia je na shader
Szczytów. Świecenie w grze bierze maskę z alfy koloru wierzchołków, więc powierzchniom świecących materiałów
ustawiamy alfę 1 (szkic świeci samym materiałem). Przód = -Y w Blenderze (+Z w Godocie).
"""
import bpy, math, os, sys
from mathutils import Vector, Matrix

sys.path.insert(0, os.path.dirname(__file__))
import peaks_stage1_sketch as ps  # noqa: E402  (budowniczowie i materiały ze szkiców; main nie rusza)

al, sk, fp = ps.al, ps.sk, ps.fp
Builder, tube, C, along = ps.Builder, ps.tube, ps.C, ps.along
Z = Vector((0, 0, 1))
OUT = os.path.join(al.ROOT, "art", "models", "peaks")
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
TURN = Matrix.Rotation(-math.pi / 2, 4, "Z")  # szkic: przód +X -> gra: przód -Y
GLOW = {"PkGlowEmber", "PkGlowOrange", "PkGlowIce", "PkGlowViolet", "AlGlowAmber", "AlGlowPink", "AlGlowTeal",
        "AlGlowLime", "AlGlowYellow", "EyeGlow"}


def finish(b, name, smooth=0, scale=1.0):
    """Siatka z budowniczego: obrót przodem na -Y, skala, alfa koloru = maska świecenia."""
    obj = b.finish(name)
    obj.data.transform(TURN @ Matrix.Scale(scale, 4))
    _glow_alpha(obj)
    if smooth:
        md = obj.modifiers.new("Smooth", "SUBSURF")
        md.levels = smooth
        md.render_levels = smooth
    return obj


def prep(objs, scale=1.0, smooth=None):
    """Gotowe obiekty ze szkicu (done): przenosi ich transformację do siatki, obraca przodem na -Y, skaluje,
    ustawia maskę świecenia w alfie koloru. smooth: nadpisuje poziom podziału (None = jak w szkicu)."""
    for obj in objs:
        obj.data.transform(obj.matrix_world)
        obj.matrix_world = Matrix()
        obj.data.transform(TURN @ Matrix.Scale(scale, 4))
        _glow_alpha(obj)
        if smooth is not None:
            for md in list(obj.modifiers):
                obj.modifiers.remove(md)
            if smooth:
                md = obj.modifiers.new("Smooth", "SUBSURF")
                md.levels = smooth
                md.render_levels = smooth
    return objs


def _glow_alpha(obj):
    me = obj.data
    col = me.color_attributes.get("Col")
    if col is None:
        return
    glow_mats = {i for i, m in enumerate(me.materials) if m and m.name.split(".")[0] in GLOW}
    for poly in me.polygons:
        a = 1.0 if poly.material_index in glow_mats else 0.0
        for li in poly.loop_indices:
            c = col.data[li].color
            col.data[li].color = (c[0], c[1], c[2], a)


def reorigin(obj, pivot_sketch, scale=1.0):
    """Początek węzła w punkcie szkicu (np. biodro nogi): siatka przesunięta, węzeł w tym miejscu."""
    pv = (TURN @ Matrix.Scale(scale, 4)) @ pivot_sketch
    obj.data.transform(Matrix.Translation(-pv))
    obj.location = pv
    return obj


def export(objs, filename):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, filename), export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_vertex_color="NAME", export_vertex_color_name="Col")
    print("exported", filename)
    for o in objs:
        bpy.data.objects.remove(o, do_unlink=True)


# ------------------------------------------------------------------ Thermal Pepper

def pepper_bush(scale=2.3):
    """Krzak jak w szkicu (siedem łodyg, po dwa strąki), gęstszy: listki u nasady, oszronione kolanka, drobne
    pędy. Strąki osobno (Pods), żeby gra mogła je schować po zerwaniu."""
    b, pods = Builder([]), Builder([])
    leaf, stem = (0.22, 0.38, 0.3), (0.25, 0.4, 0.3)
    for k in range(7):
        a = k / 7 * math.tau + 0.2 * math.sin(k * 2.3)
        dv = Vector((math.cos(a), math.sin(a), 0))
        h = 0.32 + 0.06 * ((k * 3) % 4) / 3.0
        pts = [Vector((0, 0, 0)), dv * 0.13 + Z * h * 0.7, dv * 0.28 + Z * h]
        tube(b, pts, [0.03, 0.024, 0.014], "AlBody", seg=6, color=C(*stem))
        sk.lsphere(b, pts[1], 0.022, "PkSnow", scale=(1, 1, 0.6), seg=6)  # oszronione kolanko
        for j in range(2):
            p = pts[-1] + dv * 0.04 * j
            pod = [p, p + dv * 0.05 - Z * 0.08, p + dv * 0.02 - Z * 0.18 + Vector((0, 0.03, 0))]
            tube(pods, pod, [0.045, 0.04, 0.0], "PkGlowEmber" if j == 0 else "AlShell", seg=8, color=C(0.85, 0.2, 0.08))
            tube(pods, [p + Z * 0.01, p - Z * 0.02], [0.014, 0.01], "AlBody", seg=5, color=C(*stem))  # szypułka
        for s in (-1, 1):  # listki przy łodydze
            side = Vector((-dv.y, dv.x, 0)) * s
            base = pts[0].lerp(pts[1], 0.45)

            def lp(u, v, base=base, side=side, dv=dv):
                w = 0.035 * math.sin(math.pi * u)
                return base + (side * 0.6 + dv * 0.4 + Z * 0.35).normalized() * (0.13 * u) + Z * (0.02 * math.sin(math.pi * u)) \
                    + Vector((-side.y, side.x, 0)) * (v - 0.5) * 2 * w
            b.grid(lp, 6, 2, "AlBody", color=C(*leaf))
    for k in range(5):  # drobne pędy przy ziemi
        a = k / 5 * math.tau + 0.6
        dv = Vector((math.cos(a), math.sin(a), 0))
        tube(b, [dv * 0.03, dv * 0.1 + Z * 0.08, dv * 0.14 + Z * 0.1], [0.012, 0.008, 0.0], "AlBody", seg=5, color=C(*leaf))
    sk.lsphere(b, Vector((0, 0, 0.0)), 0.07, "AlBody", scale=(1, 1, 0.45), color=C(0.2, 0.3, 0.25), seg=10)
    return [finish(b, "Bush", 0, scale), finish(pods, "Pods", 0, scale)]


def pepper_pod(scale=1.7):
    """Zakręcony strąk z prześwitującymi, żarzącymi się nasionami (szkic), z szypułką i kielichem."""
    b = Builder([])
    pts = [Vector((0.0, 0, 0.32)), Vector((0.05, 0, 0.2)), Vector((0.02, 0.03, 0.08)), Vector((-0.05, 0.02, 0.0))]
    tube(b, pts, [0.07, 0.075, 0.05, 0.0], "AlShell", seg=14, color=C(0.95, 0.35, 0.12))
    for k in range(5):
        sk.lsphere(b, along(pts, 0.2 + k * 0.15) + Vector((0.035, -0.035, 0)), 0.024, "PkGlowEmber", seg=8)
    tube(b, [pts[0], pts[0] + Vector((-0.04, 0, 0.08))], [0.015, 0.01], "AlBody", seg=6, color=C(0.25, 0.4, 0.3))
    for k in range(4):  # kielich
        a = k / 4 * math.tau
        dv = Vector((math.cos(a), math.sin(a), 0))
        sk.cone(b, pts[0] + Z * 0.01, pts[0] + dv * 0.07 - Z * 0.03, 0.02, "AlBody", color=C(0.25, 0.4, 0.3), seg=5)
    obj = finish(b, "Pepper", 0, scale)
    obj.data.transform(Matrix.Translation((0, 0, 0.05 * scale)))
    return [obj]


def frost_core(scale=1.5):
    objs = prep(ps.frost_core(), scale)
    objs[0].name, objs[1].name = "Core", "CoreGlow"
    return objs


def warm_bulb(scale=1.6):
    objs = prep(ps.heater_bulb(), scale)
    objs[0].name = "Bulb"
    return objs


def ice_pick():
    objs = prep(ps.ice_pick())
    objs[0].name = "Pick"
    return objs


# ------------------------------------------------------------------ stwory

def shardskipper():
    """Stojący Shardskipper (jak w szkicu: środek na L/3, trzy kolce na ziemi, czwarty w górę ze świecącym grotem)."""
    objs = prep(ps.shardskipper(0.0, tumble=False))
    objs[0].name, objs[1].name = "Body", "Detail"
    return objs


def gale_piper():
    """Gale Piper w pozycji spoczynkowej: tułów z rurami i szczegółami, płuco osobno, cztery nogi osobno."""
    b, d, lung, legs = ps.galepiper(0.0, 0.0, walk=False, split=True)
    out = [finish(b, "Body", 1), finish(d, "Detail")]
    lo = finish(lung, "Lung")
    out.append(reorigin(lo, Vector((0.05, 0, 0.95 + 0.55))))
    for k, (lb, hip) in enumerate(legs):
        out.append(reorigin(finish(lb, "Leg%d" % k), hip))
    return out


def cagefrond_model():
    base, fronds, snow = ps.cagefrond(0.0, split=True)
    out = [finish(base, "Base"), finish(snow, "Snow")]
    for k, (fb, root, _dv) in enumerate(fronds):
        out.append(reorigin(finish(fb, "Frond%d" % k), root))
    return out


def driftroller_shell():
    objs = prep(ps.driftroller(True, 0.0, props=False))
    objs[0].name, objs[1].name = "Shell", "ShellDetail"
    return objs


def driftroller_bare():
    objs = prep(ps.driftroller(False, 0.0))
    objs[0].name, objs[1].name = "Bladder", "BladderDetail"
    return objs


def steamtusk_model():
    b, d, sc, legs = ps.steamtusk(0.0, 0.12, split=True, steam=False)
    out = [finish(b, "Body", 1), finish(d, "Detail"), finish(sc, "Scales", 1)]
    for k, (lb, hip) in enumerate(legs):
        out.append(reorigin(finish(lb, "Leg%d" % k), hip))
    return out


def steamtusk_vent():
    b, d, sc, legs = ps.steamtusk(0.0, 1.0, split=True, steam=False)
    return [finish(d, "DetailVent"), finish(sc, "ScalesVent", 1)]


def puffmite_model():
    objs = prep(ps.puffmite(0.0, 0.0, steam=False))
    objs[0].name, objs[1].name = "Body", "Fur"
    return objs


def _stage_node(name, objs):
    """Pusty węzeł etapu uprawy z modelami w środku (PlantVisuals zostawia węzeł <id>_stage<k>)."""
    root = bpy.data.objects.new(name, None)
    al.scene.collection.objects.link(root) if hasattr(al, "scene") else bpy.context.scene.collection.objects.link(root)
    for o in objs:
        o.parent = root
    return [root] + objs


def heater_bloom_crop():
    out = []
    for k, (n, ln, bulb) in enumerate(((3, 0.14, 0.0), (6, 0.28, 0.08), (9, 0.42, 0.15))):
        b = Builder([])
        for i in range(n):
            a = i / n * math.tau + 0.3 * k
            dv = Vector((math.cos(a), math.sin(a), 0))
            def lp(u, v, dv=dv, ln=ln):
                w = ln * 0.32 * math.sin(math.pi * min(1.0, u * 1.05))
                return dv * (ln * u) + Z * (ln * 0.55 * math.sin(math.pi * u * 0.7)) + Vector((-dv.y, dv.x, 0)) * (v - 0.5) * 2 * w
            b.grid(lp, 8, 2, "AlBody", color=lambda u, v, p: (*((0.3, 0.42, 0.36) if v > 0.5 else (0.22, 0.34, 0.3)), 0.0))
        if bulb > 0.0:
            ps.lathe(b, [(0.0, 0.0), (bulb * 0.6, bulb * 0.2), (bulb, bulb * 0.8), (bulb * 0.85, bulb * 1.5), (bulb * 0.3, bulb * 2.0), (0.0, bulb * 2.1)],
                     "AlShell", Matrix.Translation((0, 0, ln * 0.2)), 16,
                     lambda u, v, p: (*((1.0, 0.55, 0.18) if math.sin(v * math.tau * 7) > 0.5 else (0.6, 0.15, 0.08)), 0.0))
            sk.lsphere(b, Vector((0, 0, ln * 0.2 + bulb)), bulb * 0.65, "PkGlowOrange", seg=10)
        out += _stage_node("heater_bloom_stage%d" % k, [finish(b, "Leaves%d" % k)])
    return out


def thermal_pepper_crop():
    s0 = Builder([])
    for sd in (-1, 1):
        def lp(u, v, sd=sd):
            w = 0.035 * math.sin(math.pi * u)
            return Vector((0.09 * u * sd, 0, 0.06 + 0.05 * math.sin(math.pi * u))) + Vector((0, (v - 0.5) * 2 * w, 0))
        s0.grid(lp, 6, 2, "AlBody", color=C(0.25, 0.42, 0.3))
    tube(s0, [Vector((0, 0, 0)), Vector((0, 0, 0.08))], [0.012, 0.008], "AlBody", seg=5, color=C(0.25, 0.4, 0.3))
    out = _stage_node("thermal_pepper_stage0", [finish(s0, "Sprout")])
    bush1, pods1 = pepper_bush(1.0)
    bpy.data.objects.remove(pods1, do_unlink=True)
    out += _stage_node("thermal_pepper_stage1", [bush1])
    bush2, pods2 = pepper_bush(1.5)
    out += _stage_node("thermal_pepper_stage2", [bush2, pods2])
    return out


def _cat(s, crown, armor):
    b, d, parts = ps.rimecat(0.0, "stalk", 1.0, armor, crown, split=True)
    out = [finish(b, "Body", 1, s), finish(d, "Detail", 0, s)]
    for name, pb, pivot in parts:
        o = finish(pb, name, 0, s)
        if pivot is not None:
            reorigin(o, pivot, s)
        out.append(o)
    return out


def rimecat_model():
    return _cat(1.0, False, 0.0)


def hoarfrost_model():
    return _cat(1.65, True, 1.0)


def rimecat_pelt_model():
    objs = prep(ps.rimecat_pelt(), 1.6)
    objs[0].name, objs[1].name = "Pelt", "Spines"
    return objs


def export_to(objs, folder, filename):
    global OUT
    keep = OUT
    OUT = os.path.join(al.ROOT, "art", "models", folder)
    export(objs, filename)
    OUT = keep


MODELS = {
    "thermal_pepper_bush": pepper_bush,
    "thermal_pepper": pepper_pod,
    "frost_core": frost_core,
    "warm_bulb": warm_bulb,
    "ice_pick": ice_pick,
    "shardskipper": shardskipper,
    "gale_piper": gale_piper,
    "cagefrond": cagefrond_model,
    "driftroller_shell": driftroller_shell,
    "driftroller_bare": driftroller_bare,
    "steamtusk": steamtusk_model,
    "steamtusk_vent": steamtusk_vent,
    "puffmite": puffmite_model,
    "rimecat": rimecat_model,
    "hoarfrost": hoarfrost_model,
    "rimecat_pelt": rimecat_pelt_model,
}
## Uprawy (art/models/plants).
CROPS = {
    "heater_bloom": heater_bloom_crop,
    "thermal_pepper_crop": thermal_pepper_crop,
}


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, make in MODELS.items():
        if ARGV and name not in ARGV:
            continue
        export(make(), name + ".glb")
    for name, make in CROPS.items():
        if ARGV and name not in ARGV:
            continue
        export_to(make(), "plants", name.replace("_crop", "") + ".glb")


if __name__ == "__main__":
    main()
