"""Modele do kroku 6 etapu 1 Bagien Mgieł: Bonepicker (mini-boss Kościanego Kurhanu), jego gniazdo i nagrody
(wg zaakceptowanych szkiców marsh_stage1_2_bonepicker*.png i marsh_stage1_5_items.png, plan docs/Bagna_Mgiel_etap1.md).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/marsh_bonepicker.py

Zapisuje:
  art/models/marsh/bonepicker_fly.glb   - sęp w locie: węzły Body, WingL, WingR (początek skrzydła = bark; machanie
                                          w kodzie: obrót wokół osi Z w Godocie, czyli wzdłuż ciała), Grip (szpony:
                                          tu wisi skradziony przedmiot). Szpony 1,35 m pod początkiem układu.
  art/models/marsh/bonepicker_perch.glb - sęp na ziemi (złożone skrzydła, kryza, łysa szyja); początek układu = stopy
  art/models/marsh/bone_nest.glb        - gniazdo z gałęzi i kości (ok. 3 m), wyściółka z trawy i piór
  art/models/marsh/old_bones.glb        - znajdźka Old Bones (wiązka starych kości)
  art/models/marsh/bone_meal.glb        - worek Bone Meal (ikona, nawóz)
  art/models/marsh/honey.glb            - miód: dzwonki Honeybell z kroplami (ikona)
  art/models/plants/honeybell.glb       - uprawa Honeybell w bazie: węzły honeybell_stage0..2 (jak inne rośliny,
                                          zwykłe materiały glTF; dzwonki świecą)
Przód stworzeń = -Y w Blenderze (po eksporcie +Z w Godocie); szkice budują przodem do +X, więc obrót o -90° wokół Z.
"""
import bpy, math, os, random, sys
from mathutils import Vector, Matrix
from mathutils.noise import noise as pnoise

sys.path.insert(0, os.path.dirname(__file__))
import marsh_stage1_sketch as sk  # noqa: E402  (materiały i budowniczowie ze szkiców; main nie rusza)
import marsh_props as mp  # noqa: E402
import forest_props as fp  # noqa: E402

OUT = os.path.join(fp.ROOT, "art", "models", "marsh")
PLANTS = os.path.join(fp.ROOT, "art", "models", "plants")
Builder, tube, lathe = fp.Builder, fp.tube, fp.lathe
ribbon, const, bez = mp.ribbon, mp.const, mp.bez
TURN = Matrix.Rotation(-math.pi / 2, 4, "Z")
SCALE = 1.4  # jak w szkicu
UP = Vector((0, 0, 1))

sk.add("Twig", fp.plain("Twig", (1, 1, 1), 0.85))


def turned(obj, scale=1.0):
    m = TURN @ Matrix.Scale(scale, 4)
    obj.data.transform(m)
    obj.location = m @ obj.location
    return obj


def fcol(u, v, p):
    c = Vector((0.16, 0.11, 0.08)) * (0.8 + 0.4 * pnoise(p * 6))
    return (c.x, c.y, c.z, 0.0)


def skin(u, v, p):
    c = Vector((0.75, 0.48, 0.44)) * (0.85 + 0.25 * pnoise(p * 14))
    if pnoise(p * 30 + Vector((5, 1, 2))) > 0.35:  # zmarszczki i plamy na łysej skórze
        c *= 0.78
    return (c.x, c.y, c.z, 0.0)


# ------------------------------------------------------------------ pióra przylegające do ciała

def ellipsoid_point(center, rot, scale, th, ph):
    """Punkt i normalna elipsoidy (th = 0 u góry, ph dookoła osi Z, 0 = przód +X)."""
    local = Vector((scale[0] * math.cos(ph) * math.sin(th), scale[1] * math.sin(ph) * math.sin(th), scale[2] * math.cos(th)))
    n = Vector((math.cos(ph) * math.sin(th) / scale[0], math.sin(ph) * math.sin(th) / scale[1], math.cos(th) / scale[2]))
    return center + rot @ local, (rot @ n).normalized()


def shingles(b, center, rot, scale, th_range, ph_range, rows, cols, length, width, col, lift=0.025, seed=0):
    """Pióra jak dachówki na powierzchni elipsoidy: każde idzie w dół po powierzchni (rosnące th), nasada lekko
    uniesiona, koniec przylega; rzędy przesunięte o pół pióra i nachodzą na siebie."""
    rr = random.Random(seed)
    for r in range(rows):
        th0 = th_range[0] + (th_range[1] - th_range[0]) * r / max(1, rows - 1)
        for c in range(cols):
            ph = ph_range[0] + (ph_range[1] - ph_range[0]) * (c + 0.5 * (r % 2)) / cols + rr.uniform(-0.04, 0.04)
            L = length * rr.uniform(0.85, 1.15)
            dth = L / max(0.05, (scale[0] + scale[2]) * 0.5)
            p_a, n_a = ellipsoid_point(center, rot, scale, th0, ph)
            p_b, _ = ellipsoid_point(center, rot, scale, th0, ph + 0.05)
            side = (p_b - p_a).normalized()

            def path(u, th0=th0, ph=ph, dth=dth):
                q, nq = ellipsoid_point(center, rot, scale, th0 + dth * u, ph)
                return q + nq * (lift * (1.0 - u) + 0.008)

            ribbon(b, path, lambda u, w=width: w * math.sin(math.pi * min(1.0, 0.25 + 0.75 * u)) ** 0.5 * (1.0 - 0.25 * u),
                   side, 4, "Feather", col)


# ------------------------------------------------------------------ Bonepicker w locie

def bonepicker_flight(span=2.4):
    """Ciało poziomo (przód +X), szyja wysunięta, głowa patrzy w dół na ziemię; nogi ze szponami zwisają do przodu.
    Skrzydła osobno (początek w barku), rozpostarte; kod macha nimi i składa je do nurkowania."""
    b = Builder([])
    body_rot = Matrix.Rotation(math.radians(-6), 3, "Y")
    sk.lsphere(b, Vector((0, 0, 0)), 1.0, "Feather", rot=body_rot, scale=(0.82, 0.46, 0.42), seg=24, color=fcol,
               deform=lambda p, u, v: p + p.normalized() * 0.02 * pnoise(p * 2.5))
    rr = random.Random(11)
    # Ciało leży poziomo: "w dół po powierzchni" = od przodu do tyłu, więc elipsoida obrócona tak, by th szło wzdłuż -X.
    lay = body_rot @ Matrix.Rotation(math.radians(90), 3, "Y")
    shingles(b, Vector((0, 0, 0)), lay, (0.42, 0.46, 0.82), (0.35, 2.5), (1.25, 5.03), 9, 14, 0.24, 0.13,
             feather_col(), lift=0.02, seed=3)  # grzbiet
    shingles(b, Vector((0, 0, 0)), lay, (0.42, 0.46, 0.82), (0.5, 2.4), (-1.2, 1.2), 7, 10, 0.2, 0.12,
             feather_col((0.2, 0.14, 0.1), (0.42, 0.32, 0.22)), lift=0.02, seed=4)  # pierś i brzuch
    ruff_c = Vector((0.62, 0, 0.12))
    for k in range(48):  # biała kryza wokół nasady szyi
        a = k / 48 * math.tau
        d = Vector((-0.55, math.cos(a), math.sin(a))).normalized()
        p0 = ruff_c + Vector((0, math.cos(a) * 0.17, math.sin(a) * 0.17))
        ribbon(b, lambda u, p0=p0, d=d: p0 + d * (0.3 * u), lambda u: 0.1 * (1 - 0.6 * u), Vector((0, -math.sin(a), math.cos(a))), 3,
               "Feather", lambda u, v, p: (0.86 - 0.2 * u, 0.83 - 0.2 * u, 0.75 - 0.2 * u, 0.0))
    neck = [Vector((0.6, 0, 0.12)), Vector((0.84, 0, 0.21)), Vector((1.02, 0, 0.17))]
    tube(b, neck, [0.11, 0.09, 0.1], "BirdSkin", seg=12, color=skin, wobble=0.012, seed=3)
    fwd = Vector((1, 0, -0.25)).normalized()
    head = neck[-1] + fwd * 0.08
    sk.lsphere(b, head, 0.16, "BirdSkin", scale=(1.15, 0.95, 0.9), color=skin,
               deform=lambda p, u, v: p + p.normalized() * 0.04 * pnoise(p * 9))
    side = fwd.cross(UP).normalized()
    up = side.cross(fwd).normalized()
    beak = [head + fwd * 0.14, head + fwd * 0.3 - up * 0.02, head + fwd * 0.38 - up * 0.12, head + fwd * 0.33 - up * 0.2]
    tube(b, beak, [0.08, 0.06, 0.03, 0.008], "Beak", seg=10, color=const((0.75, 0.68, 0.45)))
    for sy in (-1, 1):
        sk.lsphere(b, head + fwd * 0.06 + side * 0.13 * sy + up * 0.05, 0.03, "EyeGlow", seg=8)
        sk.lsphere(b, head + fwd * 0.07 + side * 0.15 * sy + up * 0.08, 0.04, "BirdSkin", scale=(1.2, 0.5, 0.35), color=skin)  # brew
    for k in range(11):  # ogon w wachlarz
        a = (k - 5) * 0.06
        p0 = Vector((-0.66, a * 0.8, 0.02))
        ribbon(b, lambda u, p0=p0, a=a: p0 + Vector((-0.62 * u, a * 1.8 * u, -0.05 * u)), lambda u: 0.13 * (1 - 0.25 * u),
               Vector((0, 1, 0)), 4, "Feather", lambda u, v, p: (0.11 + 0.08 * u, 0.08 + 0.05 * u, 0.06 + 0.03 * u, 0.0))
    for sy in (-1, 1):  # nogi: opierzone uda, szare skoki, czarne szpony zakrzywione do środka
        hip = Vector((0.08, 0.2 * sy, -0.25))
        ank = Vector((0.36, 0.17 * sy, -0.72))
        foot = Vector((0.46, 0.15 * sy, -0.86))
        tube(b, [hip, hip.lerp(ank, 0.5) + Vector((0, 0.02 * sy, 0.02)), ank], [0.13, 0.1, 0.06], "Feather", seg=9, color=fcol)
        tube(b, [ank, foot], [0.045, 0.04], "BirdLeg", seg=7, color=const((0.42, 0.4, 0.36)))
        for t in range(4):
            a = math.radians(-60 + t * 40) if t < 3 else math.radians(180)
            d = Vector((math.cos(a), math.sin(a) * sy * 0.8, 0))
            c1 = foot + d * 0.12 + Vector((0, 0, -0.03))
            c2 = c1 + d * 0.07 + Vector((0, 0, -0.08))
            c3 = c2 - d * 0.04 + Vector((0, 0, -0.04))
            tube(b, [foot, c1, c2, c3], [0.028, 0.022, 0.012, 0.003], "Beak", seg=5, color=const((0.14, 0.12, 0.11)))
    body = turned(b.finish("Body"), SCALE)
    wings = []
    for nm, sy in (("WingL", 1), ("WingR", -1)):
        w = Builder([])
        sh = Vector((0, 0, 0))
        out_dir = Vector((-0.08, sy, 0.06)).normalized()
        back = Vector((-1, 0, 0.02)).normalized()
        sk.bird_wing_round(w, sh, out_dir, back, span, 22, 0.0, seed=sy + 7)
        for k in range(10):  # pióra barkowe zakrywają nasadę skrzydła
            t = k / 9
            p0 = sh + out_dir * span * 0.25 * t + Vector((0.05, 0, 0.05))
            ribbon(w, lambda u, p0=p0: p0 + back * (0.45 * u) + Vector((0, 0, -0.02 * u)), lambda u: 0.14 * (1 - 0.3 * u),
                   Vector((0, 1, 0)), 3, "Feather", lambda u, v, p: (0.19 + 0.1 * u, 0.14 + 0.07 * u, 0.1 + 0.04 * u, 0.0))
        obj = w.finish(nm)
        obj.location = Vector((0.22, 0.36 * sy, 0.16))
        wings.append(turned(obj, SCALE))
    grip = bpy.data.objects.new("Grip", None)
    bpy.context.scene.collection.objects.link(grip)
    grip.location = TURN @ (Vector((0.48, 0, -0.98)) * SCALE)
    return [body] + wings + [grip]


# ------------------------------------------------------------------ Bonepicker na ziemi

def feather_col(dark=(0.13, 0.09, 0.065), light=(0.36, 0.28, 0.2), edge=0.55):
    """Pióro: ciemne, jaśniejsze brzegi (V) i koniec (U)."""
    d, l = Vector(dark), Vector(light)

    def col(u, v, p):
        k = max(abs(v - 0.5) * 2.0 - 0.5, 0.0) * edge * 2.0 + 0.35 * u * u
        c = d.lerp(l, min(1.0, k)) * (0.9 + 0.15 * pnoise(p * 11))
        return (c.x, c.y, c.z, 0.0)
    return col


def bonepicker_perch():
    """Sęp na ziemi (wg szkicu marsh_stage1_2b): ciało pochylone do tyłu, łysa różowa szyja z biała kryzą, złożone
    skrzydła z warstw piór (pokrywy, lotki II i I rzędu, końce lotek krzyżują się nad ogonem), opierzone uda."""
    b = Builder([])
    tilt = Matrix.Rotation(math.radians(-20), 3, "Y")
    body_c = Vector((0, 0, 1.25))
    sk.lsphere(b, body_c, 1.0, "Feather", rot=tilt, scale=(0.55, 0.46, 0.78), seg=30, color=fcol,
               deform=lambda p, u, v: p + p.normalized() * 0.02 * pnoise(p * 2.5))
    rr = random.Random(17)
    shingles(b, body_c, tilt, (0.55, 0.46, 0.78), (0.45, 2.55), (-1.2, 1.2), 11, 12, 0.22, 0.13,
             feather_col((0.2, 0.14, 0.1), (0.42, 0.32, 0.22)), seed=5)  # pierś i brzuch
    shingles(b, body_c, tilt, (0.55, 0.46, 0.78), (0.4, 2.2), (2.0, 4.28), 9, 10, 0.24, 0.14, feather_col(), seed=6)  # grzbiet
    neck = [Vector((0.15, 0, 1.75)), Vector((0.3, 0, 2.05)), Vector((0.48, 0, 2.12))]
    for ring, (n, rad, h) in enumerate(((48, 0.2, 0.0), (36, 0.15, 0.06))):  # podwójna kryza
        for k in range(n):
            a = k / n * math.tau + ring * 0.07
            d = Vector((math.cos(a) * 0.9, math.sin(a), -0.35 + 0.15 * ring)).normalized()
            p0 = neck[0] + Vector((math.cos(a) * rad, math.sin(a) * (rad + 0.02), h))
            L = 0.3 - 0.08 * ring + 0.05 * pnoise(Vector((a, ring, 1.0)))
            ribbon(b, lambda u, p0=p0, d=d, L=L: p0 + d * (L * u) - Vector((0, 0, 0.04 * u * u)), lambda u: 0.1 * (1 - 0.6 * u),
                   Vector((-math.sin(a), math.cos(a), 0)), 4, "Feather",
                   lambda u, v, p: (0.88 - 0.22 * u, 0.85 - 0.22 * u, 0.77 - 0.22 * u, 0.0))
    tube(b, neck, [0.11, 0.09, 0.1], "BirdSkin", seg=14, color=skin, wobble=0.012, seed=5)
    fwd = Vector((1, 0, 0))
    head = neck[-1] + fwd * 0.08
    sk.lsphere(b, head, 0.16, "BirdSkin", scale=(1.15, 0.95, 0.9), seg=18, color=skin,
               deform=lambda p, u, v: p + p.normalized() * 0.025 * pnoise(p * 6))
    side = Vector((0, 1, 0))
    up = Vector((0, 0, 1))
    beak = [head + fwd * 0.14, head + fwd * 0.3 - up * 0.02, head + fwd * 0.38 - up * 0.12, head + fwd * 0.33 - up * 0.2]
    tube(b, beak, [0.08, 0.06, 0.03, 0.008], "Beak", seg=12, color=const((0.75, 0.68, 0.45)))
    tube(b, [head + fwd * 0.13 + up * 0.04, head + fwd * 0.2 + up * 0.03], [0.065, 0.05], "BirdSkin", seg=10, color=skin)  # woskówka
    for sy in (-1, 1):
        sk.lsphere(b, head + fwd * 0.06 + side * 0.13 * sy + up * 0.05, 0.03, "EyeGlow", seg=8)
        sk.lsphere(b, head + fwd * 0.07 + side * 0.15 * sy + up * 0.085, 0.045, "BirdSkin", scale=(1.3, 0.45, 0.35), color=skin)
    for sy in (-1, 1):
        # Bryła złożonego skrzydła przy boku.
        sk.lsphere(b, Vector((-0.08, 0.38 * sy, 1.3)), 1.0, "Feather", rot=tilt, scale=(0.48, 0.15, 0.5), seg=20, color=fcol)
        n_out = Vector((0, sy, 0))
        # Pokrywy: rzędy krótkich piór na zewnętrznej stronie bryły skrzydła.
        ph_c = math.pi * 0.5 * sy
        shingles(b, Vector((-0.08, 0.38 * sy, 1.3)), tilt, (0.48, 0.15, 0.5), (0.35, 1.7), (ph_c - 1.3, ph_c + 1.3), 6, 9, 0.2, 0.12,
                 feather_col((0.15, 0.1, 0.075), (0.38, 0.29, 0.21)), lift=0.02, seed=7 + sy)
        # Lotki II rzędu: długie, wzdłuż boku, końce nad udem.
        for k in range(9):
            t = k / 8
            p0 = Vector((0.05 - 0.3 * t, 0.48 * sy, 1.45 - 0.08 * t))
            end = Vector((-0.75 + 0.1 * t, 0.3 * sy, 0.72 + 0.12 * t))
            sd = (end - p0).normalized().cross(n_out).normalized()
            ribbon(b, lambda u, p0=p0, end=end: p0.lerp(end, u) + n_out * (0.07 * math.sin(u * math.pi)), lambda u: 0.17 * (1 - 0.3 * u),
                   sd, 7, "Feather", feather_col((0.11, 0.08, 0.06), (0.3, 0.24, 0.18)))
        # Lotki I rzędu: najdłuższe, końce krzyżują się nad ogonem.
        for k in range(7):
            t = k / 6
            p0 = Vector((-0.1 - 0.12 * t, 0.42 * sy, 1.2 - 0.05 * t))
            end = Vector((-1.05 + 0.06 * k, -0.1 * sy + 0.03 * k * sy, 0.62 + 0.05 * t))
            sd = (end - p0).normalized().cross(n_out).normalized()
            ribbon(b, lambda u, p0=p0, end=end: p0.lerp(end, u) + n_out * (0.05 * math.sin(u * math.pi)) + Vector((0, 0, 0.04 * math.sin(u * 2.5))),
                   lambda u: 0.12 * (1 - 0.5 * u), sd, 8, "Feather", feather_col((0.09, 0.065, 0.05), (0.24, 0.19, 0.15), 0.3))
    for k in range(11):  # ogon w wachlarz, pod końcami lotek
        a = (k - 5) * 0.045
        p0 = Vector((-0.5, a, 0.85))
        ribbon(b, lambda u, p0=p0, a=a: p0 + Vector((-0.45 * u, a * 1.5 * u, -0.38 * u)), lambda u: 0.12 * (1 - 0.25 * u),
               Vector((0, 1, 0)), 5, "Feather", feather_col((0.1, 0.07, 0.05), (0.22, 0.16, 0.12)))
    for sy in (-1, 1):  # opierzone uda ("portki"), łuskowate skoki, palce ze szponami
        hip = Vector((0.05, 0.22 * sy, 0.75))
        ank = Vector((0.15, 0.24 * sy, 0.25))
        tube(b, [hip, hip.lerp(ank, 0.5), ank], [0.13, 0.1, 0.06], "Feather", seg=10, color=fcol)
        for k in range(10):
            a = k / 10 * math.tau
            p0 = hip + Vector((math.cos(a) * 0.12, math.sin(a) * 0.12, -0.05))
            ribbon(b, lambda u, p0=p0, a=a: p0 + Vector((math.cos(a) * 0.05 * u, math.sin(a) * 0.05 * u, -0.32 * u)),
                   lambda u: 0.08 * (1 - 0.4 * u), Vector((-math.sin(a), math.cos(a), 0)), 3, "Feather", feather_col())
        foot = Vector((0.18, 0.25 * sy, 0.08))
        tube(b, [ank, foot], [0.045, 0.04], "BirdLeg", seg=8,
             color=lambda u, v, p: (0.42, 0.4, 0.36, 0.0) if math.sin(u * 40) > -0.3 else (0.3, 0.28, 0.25, 0.0))
        for t in range(4):
            a = math.radians(-50 + t * 33) if t < 3 else math.radians(180)
            d = Vector((math.cos(a), math.sin(a) * sy * 0.8, 0))
            c1 = foot + d * 0.15 + Vector((0, 0, -0.03))
            c2 = c1 + d * 0.06 + Vector((0, 0, -0.04))
            tube(b, [foot, c1], [0.03, 0.025], "BirdLeg", seg=6, color=const((0.38, 0.36, 0.32)))
            tube(b, [c1, c2, c2 + d * 0.01 + Vector((0, 0, -0.04))], [0.02, 0.012, 0.003], "Beak", seg=5, color=const((0.14, 0.12, 0.11)))
    return b.finish("BonepickerPerch")


# ------------------------------------------------------------------ gniazdo i nagrody

def bone_nest():
    """Gniazdo: misa z gałęzi ułożonych stycznie (brzeg wyżej), wplecione kości, wyściółka z trawy i piór."""
    b = Builder([])
    rr = random.Random(5)

    def twig_col(dark):
        def col(u, v, p):
            c = Vector((0.22, 0.17, 0.12)) if dark else Vector((0.36, 0.29, 0.2))
            c = c * (0.8 + 0.35 * pnoise(p * 9))
            return (c.x, c.y, c.z, 0.0)
        return col

    for k in range(170):
        a = rr.uniform(0, math.tau)
        r0 = rr.uniform(0.55, 1.5)
        rim = max(0.0, (r0 - 0.6) / 0.9)
        p0 = Vector((math.cos(a) * r0, math.sin(a) * r0, 0.04 + 0.48 * rim ** 1.4 + rr.uniform(-0.04, 0.06)))
        tan = Vector((-math.sin(a), math.cos(a), 0))
        d = (tan + Vector((math.cos(a), math.sin(a), 0)) * rr.uniform(-0.5, 0.5) + UP * rr.uniform(-0.25, 0.25)).normalized()
        L = rr.uniform(0.5, 1.15)
        bend = Vector((rr.uniform(-1, 1), rr.uniform(-1, 1), rr.uniform(0, 0.6))) * 0.06
        tube(b, [p0 - d * L / 2, p0 + bend, p0 + d * L / 2], [0.032, 0.026, 0.016], "Twig", seg=5, color=twig_col(k % 3 != 0),
             cap_end=True)
        if k % 9 == 0:  # odgałęzienie
            q = p0 + d * L * 0.2
            tube(b, [q, q + (d + UP * 0.6).normalized() * 0.25], [0.014, 0.005], "Twig", seg=4, color=twig_col(True))
    for k in range(9):  # kości wplecione w brzeg
        a = k / 9 * math.tau + rr.uniform(-0.2, 0.2)
        r0 = rr.uniform(1.0, 1.35)
        c = Vector((math.cos(a) * r0, math.sin(a) * r0, 0.35 + rr.uniform(-0.05, 0.1)))
        d = Vector((-math.sin(a), math.cos(a), rr.uniform(-0.3, 0.3))).normalized()
        L = rr.uniform(0.45, 0.8)
        col = lambda u, v, p: mp.bone_col(u, v, p + Vector((0, 0, 1.5)))
        tube(b, [c - d * L / 2, c, c + d * L / 2], [0.05, 0.035, 0.05], "Bone", seg=8, color=col)
        mp.blob(b, c - d * L / 2, 0.07, "Bone", col, seg=8, squash=0.8)
        mp.blob(b, c + d * L / 2, 0.065, "Bone", col, seg=8, squash=0.8)
    sk.lsphere(b, Vector((1.1, -0.65, 0.42)), 0.2, "Bone", scale=(1.2, 0.9, 0.85), seg=12,  # mała czaszka na brzegu
               color=lambda u, v, p: mp.bone_col(u, v, p + Vector((0, 0, 1.5))))
    for sy in (-1, 1):
        sk.lsphere(b, Vector((1.25, -0.58 + 0.08 * sy, 0.46)), 0.05, "Eye", seg=6)

    def lining(u, v):
        r = 0.78 * u
        a = v * math.tau
        return Vector((math.cos(a) * r, math.sin(a) * r, 0.06 + 0.18 * u ** 2 + 0.02 * pnoise(Vector((math.cos(a) * 3, math.sin(a) * 3, u * 2)))))

    b.grid(lining, 5, 28, "Sedge", color=lambda u, v, p: (0.42 + 0.1 * pnoise(p * 12), 0.36 + 0.08 * pnoise(p * 12), 0.2, 0.0))
    for k in range(40):  # sucha trawa w wyściółce
        a = rr.uniform(0, math.tau)
        r0 = rr.uniform(0.1, 0.8)
        p0 = Vector((math.cos(a) * r0, math.sin(a) * r0, 0.1 + 0.2 * (r0 / 0.8) ** 2))
        d = Vector((math.cos(a + 1.5), math.sin(a + 1.5), 0.15))
        ribbon(b, lambda u, p0=p0, d=d: p0 + d * (0.35 * u) + UP * (0.06 * math.sin(u * 3)), lambda u: 0.025 * (1 - 0.5 * u),
               UP, 3, "Sedge", lambda u, v, p: (0.55, 0.48, 0.28, 0.0))
    for k in range(14):  # zgubione pióra
        a = rr.uniform(0, math.tau)
        r0 = rr.uniform(0.2, 1.3)
        p0 = Vector((math.cos(a) * r0, math.sin(a) * r0, 0.15 + 0.4 * max(0.0, r0 - 0.6)))
        d = Vector((math.cos(a), math.sin(a), rr.uniform(0.1, 0.6))).normalized()
        white = k % 4 == 0
        ribbon(b, lambda u, p0=p0, d=d: p0 + d * (0.4 * u), lambda u: 0.06 * math.sin(math.pi * min(1.0, 0.15 + u)),
               d.cross(UP).normalized(), 4, "Feather",
               (lambda u, v, p: (0.8, 0.77, 0.7, 0.0)) if white else (lambda u, v, p: (0.15 + 0.1 * u, 0.1 + 0.07 * u, 0.07, 0.0)))
    return b.finish("BoneNest")


def old_bones():
    """Old Bones: trzy stare kości związane trawą (znajdźka z gniazda Bonepickera)."""
    b = Builder([])
    rr = random.Random(21)
    col = lambda u, v, p: mp.bone_col(u, v, p + Vector((0, 0, 1.5)))
    for k, (ang, L, z) in enumerate(((0.3, 0.62, 0.07), (-0.45, 0.55, 0.12), (1.4, 0.48, 0.17))):
        d = Vector((math.cos(ang), math.sin(ang), 0.05 * (k - 1)))
        c = Vector((rr.uniform(-0.03, 0.03), rr.uniform(-0.03, 0.03), z))
        tube(b, [c - d * L / 2, c + Vector((0, 0, 0.01)), c + d * L / 2], [0.045, 0.032, 0.045], "Bone", seg=10, color=col)
        for e in (-1, 1):
            q = c + d * (L / 2) * e
            mp.blob(b, q + d.cross(UP).normalized() * 0.025, 0.055, "Bone", col, seg=8, squash=0.8)
            mp.blob(b, q - d.cross(UP).normalized() * 0.025, 0.05, "Bone", col, seg=8, squash=0.8)
    for k in range(3):  # wiązanie z trawy
        a = k * 0.07
        pts = [Vector((math.cos(t / 10 * math.tau) * 0.07, a - 0.07, 0.12 + math.sin(t / 10 * math.tau) * 0.09)) for t in range(11)]
        tube(b, pts, [0.012] * 11, "Sedge", seg=4, color=const((0.45, 0.4, 0.2)), cap_end=False)
    return b.finish("OldBones")


def honey_bells():
    """Miód: trzy dzwonki Honeybell na uciętej łodyżce, z dzwonków kapie miód (ikona miodu)."""
    b = Builder([])
    stem = [Vector((0, 0, 0)), Vector((0.02, 0, 0.18)), Vector((0.06, 0, 0.3))]
    tube(b, stem, [0.012, 0.01, 0.008], "Sedge", seg=6, color=const((0.15, 0.25, 0.07)))
    for k, (dx, dy, dz) in enumerate(((0.16, 0.05, 0.27), (0.0, -0.12, 0.22), (-0.13, 0.08, 0.19))):
        top = stem[-1]
        bell = Vector((dx, dy, dz + 0.04))
        tube(b, [top, top.lerp(bell, 0.5) + Vector((0, 0, 0.05)), bell + Vector((0, 0, 0.01))], [0.007, 0.006, 0.005], "Sedge", seg=5,
             color=const((0.15, 0.25, 0.07)))
        prof = [(0.0, 0.0), (0.035, -0.008), (0.075, -0.06), (0.088, -0.125), (0.102, -0.148), (0.082, -0.14)]
        lathe(b, prof, "Honeybell", Matrix.Translation(bell), 16, lambda u, v, p: (0.95, 0.6, 0.2, 0.4 + 0.6 * u),
              lambda p, u, v: p + Vector((0, 0, 0.006 * math.sin(v * math.tau * 5) * u)))
        sk.lsphere(b, bell - Vector((0, 0, 0.165)), 0.022, "HoneyLiquid", scale=(1, 1, 1.5), seg=10)
        tube(b, [bell - Vector((0, 0, 0.13)), bell - Vector((0, 0, 0.15))], [0.01, 0.014], "HoneyLiquid", seg=6)
    lathe(b, [(0.0, 0.0), (0.12, 0.0), (0.16, 0.012), (0.1, 0.022), (0.0, 0.025)], "HoneyLiquid", Matrix.Translation((0.05, -0.02, -0.02)), 20)
    return b.finish("Honey")


# ------------------------------------------------------------------ uprawa Honeybell (zwykłe materiały glTF)

def hb_mat(name, color, rough=0.6, emit=None, strength=0.0):
    if name in fp.M:
        return fp.M[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = rough
    if emit:
        bsdf.inputs["Emission Color"].default_value = (*emit, 1)
        bsdf.inputs["Emission Strength"].default_value = strength
    fp.M[name] = m
    return m


hb_mat("HB_Stem", (0.07, 0.14, 0.025), 0.7)
hb_mat("HB_Leaf", (0.05, 0.13, 0.02), 0.65)
hb_mat("HB_Leaf2", (0.09, 0.19, 0.03), 0.65)
hb_mat("HB_Bud", (0.26, 0.24, 0.035), 0.55, (0.9, 0.4, 0.05), 0.2)
hb_mat("HB_Bell", (0.85, 0.3, 0.035), 0.45, (1.0, 0.42, 0.06), 0.9)
hb_mat("HB_Honey", (0.9, 0.4, 0.03), 0.15, (1.0, 0.5, 0.08), 1.6)


def honeybell_stage(stage):
    """Etap 0: kiełek (dwa liście i pączek). Etap 1: kępa liści, łodyżki z zamkniętymi pączkami. Etap 2: łodyżki
    wygięte w laskę, na końcach świecące bursztynowe dzwonki, z każdego zwisa kropla miodu."""
    b = Builder([])
    rr = random.Random(40 + stage)
    leaves = [3, 8, 11][stage]
    for k in range(leaves):  # długie, łukowate liście u nasady
        a = k / leaves * math.tau + rr.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        L = [0.1, 0.26, 0.34][stage] * rr.uniform(0.75, 1.15)
        H = L * rr.uniform(0.4, 0.7)
        p0 = d * 0.02
        ribbon(b, lambda u, p0=p0, d=d, L=L, H=H: p0 + d * (L * u) + UP * (H * math.sin(u * 2.3)),
               lambda u, L=L: L * 0.16 * (1 - u) ** 0.7 + 0.004, Vector((-d.y, d.x, 0)), 6, "HB_Leaf" if k % 2 else "HB_Leaf2", None)
    stems = [1, 5, 8][stage]
    for k in range(stems):
        a = k / stems * math.tau + rr.uniform(-0.4, 0.4)
        lean_d = Vector((math.cos(a), math.sin(a), 0))
        h = [0.12, 0.38, 0.62][stage] * rr.uniform(0.8, 1.1)
        lean = lean_d * h * rr.uniform(0.12, 0.25)
        p0 = lean_d * 0.03
        if stage < 2:
            pts = [p0, p0 + UP * h * 0.55 + lean * 0.3, p0 + UP * h + lean]
            tube(b, pts, [0.009, 0.007, 0.005], "HB_Stem", seg=6)
            bud = pts[-1] + UP * 0.012
            lathe(b, [(0.0, -0.01), (0.014, 0.0), (0.02, 0.02), (0.012, 0.04), (0.0, 0.05)], "HB_Bud",
                  Matrix.Translation(bud) @ Matrix.Rotation(0.25, 4, Vector((-lean_d.y, lean_d.x, 0))), 10)
        else:
            top = p0 + UP * h + lean
            hook = top + lean_d * 0.07 + UP * 0.015
            bell = hook + lean_d * 0.025 - UP * 0.045
            pts = [p0, p0 + UP * h * 0.5 + lean * 0.25, p0 + UP * h * 0.85 + lean * 0.8, top, hook, bell + UP * 0.012]
            tube(b, pts, [0.01, 0.008, 0.007, 0.006, 0.005, 0.004], "HB_Stem", seg=6)
            s = rr.uniform(1.15, 1.4)
            prof = [(0.0, 0.0), (0.026 * s, -0.006 * s), (0.056 * s, -0.045 * s), (0.066 * s, -0.095 * s), (0.077 * s, -0.112 * s),
                    (0.062 * s, -0.107 * s)]
            tilt = Matrix.Rotation(rr.uniform(0.1, 0.3), 4, Vector((-lean_d.y, lean_d.x, 0)))
            lathe(b, prof, "HB_Bell", Matrix.Translation(bell) @ tilt, 16, None,
                  lambda p, u, v: p + Vector((0, 0, 0.006 * math.sin(v * math.tau * 5) * u)))
            tube(b, [bell - UP * 0.02, bell - UP * 0.1 * s], [0.004, 0.003], "HB_Honey", seg=5)  # słupek
            sk.lsphere(b, bell - UP * (0.125 * s + 0.01), 0.014 * s, "HB_Honey", scale=(1, 1, 1.45), seg=10)
            for j in range(2):  # listek na łodydze
                q = p0 + UP * h * (0.3 + 0.25 * j) + lean * (0.2 + 0.2 * j)
                ld = Vector((math.cos(a + 1.8 + j * 2.5), math.sin(a + 1.8 + j * 2.5), 0))
                ribbon(b, lambda u, q=q, ld=ld: q + ld * (0.09 * u) + UP * (0.04 * math.sin(u * 2.5)), lambda u: 0.018 * (1 - u) + 0.002,
                       Vector((-ld.y, ld.x, 0)), 4, "HB_Leaf2", None)
    if stage == 2:
        for k in range(2):  # dwa pączki, które jeszcze się nie otworzyły
            a = rr.uniform(0, math.tau)
            d = Vector((math.cos(a), math.sin(a), 0))
            top = d * 0.06 + UP * 0.32
            tube(b, [d * 0.02, d * 0.04 + UP * 0.18, top], [0.007, 0.006, 0.004], "HB_Stem", seg=5)
            lathe(b, [(0.0, -0.01), (0.014, 0.0), (0.02, 0.02), (0.012, 0.04), (0.0, 0.05)], "HB_Bud", Matrix.Translation(top), 10)
    obj = b.finish("honeybell_s%d_body" % stage)
    holder = bpy.data.objects.new("honeybell_stage%d" % stage, None)
    bpy.context.scene.collection.objects.link(holder)
    obj.parent = holder
    return [holder, obj]


def export(objs, path, vertex_colors=True):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = next(o for o in objs if o.type == "MESH")
    kw = dict(filepath=path, export_format="GLB", use_selection=True, export_apply=True, export_yup=True)
    if vertex_colors:
        kw.update(export_vertex_color="NAME", export_vertex_color_name="Col")
    else:
        try:
            bpy.ops.export_scene.gltf(**kw, export_vertex_color="NONE")
            print("exported", path)
            return
        except TypeError:
            kw.update(export_vertex_color="MATERIAL")
    bpy.ops.export_scene.gltf(**kw)
    print("exported", path)


def main():
    os.makedirs(OUT, exist_ok=True)
    export(bonepicker_flight(), os.path.join(OUT, "bonepicker_fly.glb"))
    export([turned(bonepicker_perch(), SCALE)], os.path.join(OUT, "bonepicker_perch.glb"))
    export([bone_nest()], os.path.join(OUT, "bone_nest.glb"))
    export([turned(old_bones(), 1.0)], os.path.join(OUT, "old_bones.glb"))
    export([turned(sk.bone_meal("BoneMeal"), 0.75)], os.path.join(OUT, "bone_meal.glb"))
    export([turned(honey_bells(), 1.8)], os.path.join(OUT, "honey.glb"))
    crop = []
    for s in range(3):  # wszystkie etapy w początku układu (gra zostawia jeden węzeł etapu)
        crop += honeybell_stage(s)
    export(crop, os.path.join(PLANTS, "honeybell.glb"), vertex_colors=False)
    bpy.context.preferences.filepaths.file_preview_type = "NONE"
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(fp.ROOT, "art", "source", "marsh_bonepicker.blend"))


if __name__ == "__main__":
    main()
