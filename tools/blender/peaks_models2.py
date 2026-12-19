"""Modele etapu 2 Mroźnych Szczytów do gry (wg zaakceptowanych szkiców peaks_stage2_*, plan docs/Mrozne_Szczyty_etap2.md).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/peaks_models2.py [-- nazwy...]

Zapisuje art/models/peaks/:
  frostskater.glb      - Frostskater: Body, Detail, Sail (żagiel z drzewcami, początek u nasady masztu: gra nim łopocze)
  echoveil.glb         - Echoveil: Rotor, RotorDetail (trzy skrzydła z piastą, oś obrotu = góra, środek w początku
                         układu; gra przechyla tarczę do ofiary i ją kręci), Ribbons (wstęgi pod piastą)
  prism_warden.glb     - Prism Warden (mini-boss Doliny): Body, Detail
  golem.glb            - śpiący golem z kręgu (ten sam plan ciała, przygaszony, w kryształkach)
  songglass_tree.glb   - drzewo Songglass (6 m; gra skaluje 4-8,5 m)
  avalanche_matron.glb - Avalanche Matron: Body, Detail (tułów, nogi, ogon), Mantle (czapa śniegu z głazami i wiciami),
                         Head (tarcza-pług, oczy, paszcza; początek w karku), Sac (miech, początek w środku: gra go nadyma),
                         Throw (wić z głazem, początek u nasady: gra ją unosi przed rzutem)
  matron_pup.glb       - młode Matrony
  cornice.glb          - nawis śniegu na grani (14 m szerokości, przewieszony w stronę -Y w grze, czyli w dół stoku)
  hall_pillar.glb      - filar lodowej hali jak klepsydra (10 m; gra skaluje do wysokości sklepienia)
  icefall.glb          - lodospad na ścianie (8 m szerokości, 10 m wysokości, ściana z tyłu: +Y w Blenderze)
  boulder.glb          - głaz z czapą śniegu (rzut Matrony, osłona na stoku)
  ice_block.glb        - bryła lodu (rzut Matrony)
  songglass_shard.glb  - znajdźka: odłamek kryształu Songglass
  snowglass_petal.glb  - znajdźka / ikona: płatek Snowglass Lily
  matron_crest.glb     - trofeum: odłamany wachlarz tarczy Matrony w bryle lodu
  resonance_harp.glb   - budowla w bazie: Rezonansowa Harfa
art/models/plants/:
  snowglass_lily.glb   - uprawa Snowglass Lily: snowglass_lily_stage0..2 (kiełek, rozeta, kwiat)
"""
import bpy, math, os, sys, random
from mathutils import Vector, Matrix
from mathutils.noise import noise as pnoise

sys.path.insert(0, os.path.dirname(__file__))
import peaks_models as pm  # noqa: E402  (finish, prep, reorigin, export, export_to, _stage_node)
import peaks_stage2_sketch as s2  # noqa: E402  (budowniczowie szkiców etapu 2; main nie rusza)

al, sk, fp, ps = s2.al, s2.sk, s2.fp, s2.ps
Builder, tube, C = s2.Builder, s2.tube, s2.C
finish, prep, reorigin = pm.finish, pm.prep, pm.reorigin
Z = Vector((0, 0, 1))
X = Vector((1, 0, 0))
Y = Vector((0, 1, 0))
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
pm.GLOW |= {"PkGlowRose", "PkGlowGold"}


# ------------------------------------------------------------------ stwory

def frostskater_model():
    b, d, sail = s2.frostskater("glide", 0.0, split=True)
    out = [finish(b, "Body", 1), finish(d, "Detail")]
    out.append(reorigin(finish(sail, "Sail"), Vector((0, 0, 0.6 + 0.22))))
    return out


def echoveil_model():
    b, d, rib = s2.echoveil("listen", 0.0, split=True)
    return [finish(b, "Rotor"), finish(d, "RotorDetail"), finish(rib, "Ribbons")]


def prism_warden_model():
    objs = prep(s2.prism_warden())
    objs[0].name, objs[1].name = "Body", "Detail"
    return objs


def golem_model():
    objs = prep(s2.prism_warden(asleep=True, s=0.75))
    objs[0].name, objs[1].name = "Body", "Detail"
    return objs


def songglass_tree_model():
    objs = prep(s2.songglass_tree(6.0, 3))
    objs[0].name, objs[1].name = "Trunk", "Crown"
    return objs


def matron_model():
    b, d, parts = s2.avalanche_matron("idle", 0.0, split=True)
    out = [finish(b, "Body", 1), finish(d, "Detail"), finish(parts["mantle"], "Mantle")]
    out.append(reorigin(finish(parts["head"], "Head"), parts["head_pivot"]))
    out.append(reorigin(finish(parts["sac"], "Sac"), parts["sac_pivot"]))
    out.append(reorigin(finish(parts["throw"], "Throw"), parts["throw_pivot"]))
    return out


def pup_model():
    objs = prep(s2.matron_pup(1.0))
    objs[0].name, objs[1].name = "Body", "Detail"
    return objs


# ------------------------------------------------------------------ miejsca

def cornice_model():
    """Nawis: zawinięta warga ubitego śniegu nad stokiem (przód szkicu +X = w dół stoku), sople pod wargą, grudy."""
    rng = random.Random(7)
    b, d = Builder([]), Builder([])
    for k in range(11):
        y = -7.0 + k * 1.4
        q = Vector((0.0, y, 0.4 + 0.2 * math.sin(k * 1.7)))
        sk.lsphere(b, q, 1.7, "PkSnow", scale=(1.6, 0.95, 0.75), seg=14, deform=s2.rock_deform(k, 0.1, 0.8))
        sk.lsphere(b, q + Vector((1.9, 0, -0.35)), 1.0, "PkSnow", scale=(1.0, 1.05, 0.55), seg=12, deform=s2.rock_deform(k + 3, 0.12, 1.2))
        for j in range(3):
            t0 = q + Vector((2.5, rng.uniform(-0.6, 0.6), -0.6))
            sk.cone(d, t0, t0 - Z * rng.uniform(0.4, 1.1), 0.12, "PkIce", color=C(0.75, 0.9, 1.0), seg=5)
    ps.crumbs(d, Vector((1.5, 0, 0.3)), 3.0, 30, rng, size=0.12)
    return [finish(b, "Cornice"), finish(d, "Icicles")]


def pillar_model():
    """Filar hali (10 m): skała w warstwach, wcięta w pasie, lodowy naciek z jednej strony (+Y), półki z czapą śniegu."""
    b, d = Builder([]), Builder([])
    top = 10.0
    zs = [0.0, top * 0.28, top * 0.5, top * 0.72, top + 0.5]
    tube(b, [Vector((0.2 * math.sin(z), 0, z)) for z in zs], [1.3, 0.8, 0.6, 0.8, 1.5], "PkRock", seg=14, wobble=0.25, seed=2,
         color=lambda u, v, p: (*((0.4, 0.4, 0.46) if math.sin(p.z * 3.0 + pnoise(p) * 2) > 0 else (0.32, 0.33, 0.4)), 0.0))
    tube(d, [Vector((-0.3, 0.5, 0.0)), Vector((-0.25, 0.55, top * 0.25)), Vector((-0.2, 0.4, top * 0.45))], [1.0, 0.65, 0.2],
         "PkIce", seg=10, color=C(0.66, 0.84, 0.98))
    for j in range(3):
        z = top * (0.3 + 0.2 * j)
        sk.lsphere(d, Vector((0, 0.2, z)), 0.9 - 0.15 * j, "PkSnow", scale=(1.3, 1.3, 0.25), seg=10)
    sk.lsphere(d, Vector((0, 1.3, 0.2)), 1.8, "PkSnow", scale=(1.3, 1.0, 0.35), seg=12)
    return [finish(b, "Pillar"), finish(d, "Ice")]


def icefall_model():
    """Lodospad 8 × 10 m: kolumny lodu ze zgrubieniami przy ścianie (+Y), sople z górnej krawędzi, bryły u stóp."""
    rng = random.Random(11)
    b, d = Builder([]), Builder([])
    for k in range(13):
        x = -4.0 + k * 0.67 + rng.uniform(-0.15, 0.15)
        n = 6
        pts = [Vector((x + 0.1 * math.sin(k * 1.7 + j), 0.35 * (j / n) * (1 - j / n) * 2 - 0.1, 10.0 - 10.0 * j / n)) for j in range(n + 1)]
        rad = [rng.uniform(0.22, 0.45) * (0.7 + 0.6 * j / n) for j in range(n + 1)]
        tube(b, pts, rad, "PkIce", seg=8, color=C(*((0.62, 0.82, 0.98) if k % 3 else (0.72, 0.9, 1.0))))
        for j in range(2):
            q = pts[rng.randint(1, n - 1)]
            sk.lsphere(d, q - Y * 0.15, rng.uniform(0.3, 0.55), "PkIce", scale=(1.0, 0.7, 1.3), seg=8, color=C(0.68, 0.86, 1.0))
        sk.cone(d, pts[0] + Z * 0.1, pts[0] - Z * 0.9 - Y * 0.3, 0.18, "PkIce", color=C(0.8, 0.94, 1.0), seg=5)
    for k in range(7):
        q = Vector((rng.uniform(-4, 4), -rng.uniform(0.4, 1.2), 0.2))
        sk.lsphere(d, q, rng.uniform(0.3, 0.6), "PkIce", seg=8, deform=s2.rock_deform(k, 0.3), color=C(0.7, 0.88, 1.0))
    return [finish(b, "Columns"), finish(d, "Detail")]


def boulder_model():
    b = Builder([])
    sk.lsphere(b, Vector((0, 0, 0)), 0.8, "PkRock", seg=16, deform=s2.rock_deform(9, 0.25), color=C(*s2.ROCK))
    sk.lsphere(b, Vector((0, 0, 0.5)), 0.5, "PkSnow", scale=(1.2, 1.0, 0.4), seg=10)
    return [finish(b, "Boulder")]


def ice_block_model():
    b = Builder([])
    sk.lsphere(b, Vector((0, 0, 0)), 0.7, "PkIce", seg=12, deform=s2.rock_deform(4, 0.3, 1.3), color=C(0.7, 0.88, 1.0))
    return [finish(b, "Block")]


# ------------------------------------------------------------------ przedmioty

def shard_model():
    """Odłamek Songglass: pęczek trzech różowo-złotych kryształów ze świecącym rdzeniem."""
    b, d = Builder([]), Builder([])
    for k, (a, ln, col) in enumerate(((0.0, 0.32, s2.ROSE), (2.1, 0.24, s2.GOLD), (4.2, 0.2, s2.ROSE))):
        dv = Vector((math.cos(a) * 0.35, math.sin(a) * 0.35, 1.0)).normalized()
        tube(b, [Vector(), dv * ln * 0.6, dv * ln], [0.05, 0.045, 0.0], "PkCrystal", seg=6, color=C(*col))
        tube(d, [dv * 0.02, dv * ln * 0.75], [0.012, 0.0], "PkGlowRose" if k % 2 == 0 else "PkGlowGold", seg=4)
    return [finish(b, "Shard"), finish(d, "Glow")]


def petal_model():
    b, d = Builder([]), Builder([])

    def pet(u, v):
        w = 0.07 * math.sin(math.pi * u ** 0.7)
        return Vector((0.2 * u, (v - 0.5) * 2 * w, 0.05 * math.sin(math.pi * u)))
    b.grid(pet, 8, 2, "PkCrystal", color=lambda u, v, p: (*((1.0, 0.88, 0.93) if u > 0.7 else s2.ROSE), 0.0))
    tube(d, [pet(uu, 0.5) + Z * 0.006 for uu in (0.1, 0.5, 0.9)], [0.006, 0.005, 0.002], "PkGlowRose", seg=4)
    return [finish(b, "Petal", 0, 1.6), finish(d, "Veins", 0, 1.6)]


def crest_model():
    objs = prep(s2.matron_crest())
    objs[0].name, objs[1].name = "Crest", "Detail"
    return objs


def harp_model():
    objs = prep(s2.resonance_harp())
    objs[0].name, objs[1].name = "Harp", "Strings"
    return objs


def lily_crop():
    out = []
    for k in range(3):
        objs = prep(s2.snowglass(k))
        objs[0].name, objs[1].name = "Lily%d" % k, "LilyDetail%d" % k
        out += pm._stage_node("snowglass_lily_stage%d" % k, objs)
    return out


MODELS = {
    "frostskater": frostskater_model,
    "echoveil": echoveil_model,
    "prism_warden": prism_warden_model,
    "golem": golem_model,
    "songglass_tree": songglass_tree_model,
    "avalanche_matron": matron_model,
    "matron_pup": pup_model,
    "cornice": cornice_model,
    "hall_pillar": pillar_model,
    "icefall": icefall_model,
    "boulder": boulder_model,
    "ice_block": ice_block_model,
    "songglass_shard": shard_model,
    "snowglass_petal": petal_model,
    "matron_crest": crest_model,
    "resonance_harp": harp_model,
}
CROPS = {"snowglass_lily": lily_crop}


def main():
    al.setup()
    for name, make in MODELS.items():
        if ARGV and name not in ARGV:
            continue
        pm.export(make(), name + ".glb")
    for name, make in CROPS.items():
        if ARGV and name not in ARGV:
            continue
        pm.export_to(make(), "plants", name + ".glb")


if __name__ == "__main__":
    main()
