"""Modele do kroku 7 etapu 1 Bagien Mgieł: Bogmaw Elder (boss areny) i nagrody (wg zaakceptowanych szkiców
marsh_stage1_3*_bogmaw*.png i marsh_stage1_5_items.png, plan docs/Bagna_Mgiel_etap1.md).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/marsh_bogmaw.py

Zapisuje art/models/marsh/:
  bogmaw.glb        - Bogmaw Elder (ok. 11 m): węzły Body (tułów, górna szczęka z podniebieniem, oczy na kopułach,
                      płyty, łapy, wodorosty) i Jaw (dolna szczęka z językiem i zębami; początek = zawias, otwieranie:
                      obrót wokół osi X w Godocie, dodatni kąt = paszcza w dół). Oczy (słaby punkt) w Godocie na
                      (±0,82; 2,0; 3,0), zawias na (0; 0,95; 2,5), szczyt grzbietu ok. 2,7 m nad początkiem (= stopy).
  bogmaw_tooth.glb  - znajdźka Bogmaw Tooth (wyrwany kieł z korzeniem)
  rice_paddy.glb    - Rice Paddy w bazie (1,7 m): węzeł Frame (rama z ziemi, woda, turzyca) i Rice0..Rice2 (siewki,
                      zielony ryż, złote kłosy)
  rice.glb          - ryż (pęczek kłosów; ikona i znajdźka)
Przód = -Y w Blenderze (po eksporcie +Z w Godocie); budowane przodem do +X, na koniec obrót o -90° wokół Z.
"""
import bpy, math, os, random, sys
from mathutils import Vector, Matrix
from mathutils.noise import noise as pnoise

sys.path.insert(0, os.path.dirname(__file__))
import marsh_stage1_sketch as sk  # noqa: E402
import marsh_props as mp  # noqa: E402
import forest_props as fp  # noqa: E402

OUT = os.path.join(fp.ROOT, "art", "models", "marsh")
Builder, tube, lathe = fp.Builder, fp.tube, fp.lathe
ribbon, const = mp.ribbon, mp.const
TURN = Matrix.Rotation(-math.pi / 2, 4, "Z")
UP = Vector((0, 0, 1))

sk.add("BogWeed", fp.plain("BogWeed", (1, 1, 1), 0.7))
sk.add("Tongue", fp.plain("Tongue", (1, 1, 1), 0.35))
sk.add("PaddyWater", fp.plain("PaddyWater", (1, 1, 1), 0.08))
sk.add("RiceGrain", fp.plain("RiceGrain", (1, 1, 1), 0.6))
if "Tooth" not in fp.M:
    sk.add("Tooth", fp.plain("Tooth", (1, 1, 1), 0.4))


def turned(obj, scale=1.0):
    m = TURN @ Matrix.Scale(scale, 4)
    obj.data.transform(m)
    obj.location = m @ obj.location
    return obj


def clamp01(x):
    return max(0.0, min(1.0, x))


def skin(u, v, p):
    a = v * math.tau
    belly = clamp01(-math.sin(a) * 1.6 - 0.3)
    c = Vector((0.09, 0.1, 0.045)) * (0.8 + 0.4 * pnoise(p * 1.5))
    if pnoise(p * 3.5 + Vector((1, 2, 3))) > 0.42:  # nieregularne jaśniejsze płaty
        c = c.lerp(Vector((0.26, 0.23, 0.1)), 0.75)
    if pnoise(p * 9.0 + Vector((5, 1, 2))) > 0.38:  # drobne brodawki
        c *= 0.7
    c = c.lerp(Vector((0.62, 0.58, 0.32)), belly)
    return (c.x, c.y, c.z, 0.0)


def legc(u, v, p):
    c = Vector((0.08, 0.09, 0.04)) * (0.8 + 0.4 * pnoise(p * 2.5))
    if pnoise(p * 4 + Vector((3, 1, 2))) > 0.45:
        c = c.lerp(Vector((0.24, 0.21, 0.1)), 0.7)
    return (c.x, c.y, c.z, 0.0)


def weed_col(u, v, p):
    c = Vector((0.16, 0.2, 0.07)).lerp(Vector((0.3, 0.32, 0.12)), u) * (0.8 + 0.3 * pnoise(p * 6))
    return (c.x, c.y, c.z, 0.0)


def weeds(b, anchor_fn, count, rr, length=(0.4, 1.1)):
    """Wodorosty i błotne pasma zwisające ze skóry (U = od nasady do końca: shader nimi kołysze)."""
    for _ in range(count):
        p0, out = anchor_fn(rr)
        L = rr.uniform(*length)
        sway = Vector((rr.uniform(-1, 1), rr.uniform(-1, 1), 0)) * 0.1
        ribbon(b, lambda u, p0=p0, out=out, L=L, sway=sway: p0 + out * (0.08 * u) + sway * u * u - UP * (L * u),
               lambda u: 0.06 * (1 - 0.7 * u) + 0.01, out.cross(UP).normalized() if out.cross(UP).length > 0.01 else Vector((1, 0, 0)),
               5, "BogWeed", weed_col)


def bogmaw_parts():
    body = Builder([])
    jaw = Builder([])
    rr = random.Random(7)
    spine = [Vector((-5.2, 0, 0.5)), Vector((-4.0, 0, 0.7)), Vector((-2.6, 0, 1.0)), Vector((-1.2, 0, 1.25)), Vector((0.2, 0, 1.35)),
             Vector((1.5, 0, 1.3)), Vector((2.5, 0, 1.25))]
    SW = [0.12, 0.45, 0.95, 1.35, 1.45, 1.3, 1.15]
    SH = [0.1, 0.35, 0.72, 0.95, 1.0, 0.9, 0.8]
    sk.ellip_tube(body, spine, SW, SH, "BogSkin", color=skin, seg=34, wobble=0.07, seed=2)
    UW = [1.38, 1.48, 1.22, 0.75]
    UH = [0.72, 0.6, 0.42, 0.25]
    upper = [Vector((2.3, 0, 1.42)), Vector((3.6, 0, 1.48)), Vector((4.9, 0, 1.34)), Vector((5.9, 0, 1.2))]
    sk.ellip_tube(body, upper, UW, UH, "BogSkin", color=skin, seg=34, wobble=0.05, seed=3)
    sk.lsphere(body, Vector((5.9, 0, 1.17)), 0.75, "BogSkin", scale=(0.45, 1.0, 0.33), seg=20, color=skin)
    # Podniebienie: ciemne, lekko świecące, widać je, gdy paszcza się otwiera.
    palate = [p - UP * (UH[i] * 0.55) for i, p in enumerate(upper)]
    sk.ellip_tube(body, palate, [w * 0.88 for w in UW], [0.12, 0.1, 0.08, 0.05], "MawGlow", seg=20)
    hinge = Vector((2.5, 0, 0.95))
    lower = [Vector((2.4, 0, 0.92)), Vector((3.6, 0, 0.78)), Vector((4.9, 0, 0.8)), Vector((5.8, 0, 0.86))]
    loc = [p - hinge for p in lower]
    sk.ellip_tube(jaw, loc, [1.3, 1.38, 1.12, 0.68], [0.45, 0.36, 0.26, 0.16], "BogSkin", color=skin, seg=30, wobble=0.05, seed=4)
    sk.lsphere(jaw, loc[-1], 0.68, "BogSkin", scale=(0.45, 1.0, 0.3), seg=18, color=skin)
    tongue = [p + UP * 0.2 for p in loc[:3]]
    sk.ellip_tube(jaw, tongue, [1.05, 1.1, 0.8], [0.1, 0.12, 0.06], "Tongue",
                  color=lambda u, v, p: (0.45, 0.16, 0.12, 0.0) if pnoise(p * 6) > -0.2 else (0.32, 0.1, 0.08, 0.0), seg=18)
    sk.ellip_tube(jaw, [p + UP * 0.16 for p in loc], [1.2, 1.28, 1.04, 0.6], [0.06, 0.06, 0.05, 0.03], "MawGlow", seg=18)
    for i in range(22):  # zęby górne (w dół) i dolne (w górę), nierówne, krokodyle
        t = 0.05 + 0.9 * i / 21
        for sgn in (-1, 1):
            fi = t * 3
            k = min(int(fi), 2)
            f = fi - k
            w = sk.lerp(UW[k], UW[k + 1], f) * 0.93
            hu = sk.lerp(UH[k], UH[k + 1], f)
            pu = upper[k].lerp(upper[k + 1], f)
            root = pu + Vector((0, sgn * w, -hu * 0.75))
            L = rr.uniform(0.18, 0.42) * (1.25 if i in (3, 4, 15) else 1.0)
            sk.cone(body, root, root + Vector((0.03, -sgn * 0.04, -L)), 0.07, "Tooth", const((0.85, 0.8, 0.62)), seg=8)
            pl = loc[k].lerp(loc[k + 1], f)
            root2 = pl + Vector((0, sgn * w * 0.95, 0.25))
            sk.cone(jaw, root2, root2 + Vector((0.02, -sgn * 0.04, rr.uniform(0.15, 0.35))), 0.06, "Tooth", const((0.82, 0.77, 0.58)), seg=8)
    for sy in (-1, 1):  # oczy na kopułach na czubku głowy, nozdrza
        e = Vector((3.0, 0.82 * sy, 2.0))
        sk.lsphere(body, e, 0.5, "BogSkin", scale=(1.0, 1.0, 0.85), seg=18, color=skin)
        out = Vector((0.55, 0.65 * sy, 0.3)).normalized()
        sk.lsphere(body, e + out * 0.36, 0.27, "BogEye", rot=out.to_track_quat("Z", "Y").to_matrix(), scale=(1, 1, 0.45), seg=18)
        sk.lsphere(body, e + out * 0.45, 0.2, "Eye", rot=out.to_track_quat("Z", "Y").to_matrix(), scale=(0.2, 1.0, 0.35), seg=10)
        tube(body, [e + Vector((-0.45, 0, 0.3)), e + Vector((0.05, 0.2 * sy, 0.5)), e + Vector((0.5, 0.05 * sy, 0.32))], [0.13, 0.17, 0.09],
             "BogSkin", seg=12, color=skin)
        sk.lsphere(body, Vector((5.3, 0.28 * sy, 1.36)), 0.14, "BogSkin", scale=(1, 1, 0.7), color=skin)
    for k in range(40):  # brodawki na łbie i grzbiecie
        x = rr.uniform(-3.5, 5.2)
        fi = (x - spine[0].x) / (spine[-1].x - spine[0].x) * 6 if x < 2.5 else 6
        i = max(0, min(int(fi), 5))
        f = clamp01(fi - i)
        if x < 2.5:
            top = spine[i].lerp(spine[i + 1], f).z + sk.lerp(SH[i], SH[i + 1], f)
            half = sk.lerp(SW[i], SW[i + 1], f)
        else:
            top, half = 1.42 + 0.6 * (1 - (x - 2.3) / 3.6), 1.2
        y = rr.uniform(-0.8, 0.8) * half
        sk.lsphere(body, Vector((x, y, top * (1 - 0.35 * (y / half) ** 2) - 0.03)), rr.uniform(0.06, 0.16), "BogSkin", scale=(1, 1, 0.6),
                   seg=8, color=skin)
    for k in range(14):  # guzowate płyty na grzbiecie (dwa rzędy)
        x = 1.9 - k * 0.5
        t = k / 13
        fi = (x - spine[0].x) / (spine[-1].x - spine[0].x) * 6
        i = max(0, min(int(fi), 5))
        f = clamp01(fi - i)
        top = spine[i].lerp(spine[i + 1], f).z + sk.lerp(SH[i], SH[i + 1], f)
        for sgn in (-1, 1):
            y = sgn * sk.lerp(0.45, 0.12, t)
            hgt = sk.lerp(0.75, 0.2, t) * rr.uniform(0.8, 1.15)
            base = Vector((x, y, top - 0.12))
            lathe(body, [(sk.lerp(0.42, 0.16, t), 0.0), (sk.lerp(0.34, 0.13, t), hgt * 0.4), (sk.lerp(0.2, 0.07, t), hgt * 0.8), (0.0, hgt)],
                  "BogSkin", Matrix.Translation(base) @ Matrix.Rotation(rr.uniform(-0.25, 0.25), 4, "X") @ Matrix.Rotation(-0.2, 4, "Y"), 12,
                  lambda u, v, p: (0.07 + 0.2 * u * u, 0.08 + 0.18 * u * u, 0.04 + 0.08 * u * u, 0.0),
                  lambda q, u, v: q + q.normalized() * 0.09 * pnoise(q * 5))
    for (sh, el, ft) in ((Vector((1.4, 1.15, 1.0)), Vector((1.9, 1.85, 0.55)), Vector((2.2, 2.0, 0.0))),
                         (Vector((-2.2, 1.15, 0.9)), Vector((-2.6, 1.95, 0.5)), Vector((-2.4, 2.15, 0.0)))):
        for sy in (-1, 1):
            s_, e_, f_ = Vector((sh.x, sh.y * sy, sh.z)), Vector((el.x, el.y * sy, el.z)), Vector((ft.x, ft.y * sy, ft.z))
            tube(body, [s_, e_, f_], [0.5, 0.36, 0.26], "BogSkin", seg=16, color=legc)
            for t in range(4):
                a = math.radians(-50 + t * 33)
                toe = f_ + Vector((math.cos(a) * 0.65, math.sin(a) * 0.65 * sy, 0.0))
                tube(body, [f_, toe], [0.12, 0.06], "BogSkin", seg=8, color=skin)
                sk.cone(body, toe, toe + Vector((math.cos(a) * 0.15, math.sin(a) * 0.15 * sy, -0.05)), 0.05, "Tooth", const((0.3, 0.27, 0.2)), seg=6)

            def web(u, v, f_=f_, sy=sy):
                a = math.radians(sk.lerp(-50, 49, v))
                return f_ + Vector((math.cos(a) * 0.6 * u, math.sin(a) * 0.6 * u * sy, 0.02))

            body.grid(web, 2, 10, "BogSkin", color=skin)

    def flank(rr):  # wodorosty z boków tułowia
        x = rr.uniform(-3.8, 1.8)
        fi = (x - spine[0].x) / (spine[-1].x - spine[0].x) * 6
        i = max(0, min(int(fi), 5))
        f = clamp01(fi - i)
        c = spine[i].lerp(spine[i + 1], f)
        sy = rr.choice((-1, 1))
        w = sk.lerp(SW[i], SW[i + 1], f)
        return c + Vector((0, sy * w * 0.92, -0.1)), Vector((0, sy, 0))

    weeds(body, flank, 26, rr, (0.3, 0.9))

    def chin(rr):  # pasma błota pod żuchwą
        t = rr.uniform(0.0, 1.0)
        p = loc[0].lerp(loc[2], t)
        sy = rr.uniform(-1, 1)
        return p + Vector((0, sy * 0.9, -0.3)), Vector((0, 1 if sy > 0 else -1, 0))

    weeds(jaw, chin, 12, rr, (0.25, 0.6))
    b_obj = turned(body.finish("Body"))
    j_obj = jaw.finish("Jaw")
    j_obj.location = hinge
    turned(j_obj)
    return [b_obj, j_obj]


def bogmaw_tooth():
    """Kieł Bogmawa: zakrzywiony, z pękniętym korzeniem i błotem przy nasadzie."""
    b = Builder([])
    pts = [Vector((0, 0, 0.0)), Vector((0.02, 0, 0.18)), Vector((0.08, 0, 0.36)), Vector((0.18, 0, 0.5)), Vector((0.3, 0, 0.58))]
    tube(b, pts, [0.075, 0.07, 0.055, 0.03, 0.004], "Tooth", seg=14,
         color=lambda u, v, p: (0.88 - 0.1 * u, 0.83 - 0.12 * u, 0.62 - 0.1 * u, 0.0) if u > 0.2 else (0.42, 0.33, 0.2, 0.0))
    for k in range(3):  # korzeń
        a = k / 3 * math.tau
        tube(b, [Vector((0, 0, 0.02)), Vector((math.cos(a) * 0.04, math.sin(a) * 0.04, -0.08)), Vector((math.cos(a) * 0.05, math.sin(a) * 0.05, -0.14))],
             [0.04, 0.03, 0.01], "Tooth", seg=8, color=const((0.4, 0.3, 0.18)))
    sk.lsphere(b, Vector((0.0, 0.0, 0.01)), 0.09, "MudBlob", scale=(1.1, 1.0, 0.45), seg=10)
    return b.finish("BogmawTooth")


def rice_frame(H=0.85):
    """Rama poletka: wał z ziemi, woda z odbiciem, kępki turzycy w rogach."""
    b = Builder([])
    rr = random.Random(3)
    corners = [Vector((-H, -H, 0.1)), Vector((H, -H, 0.1)), Vector((H, H, 0.1)), Vector((-H, H, 0.1))]
    for i in range(4):
        a, c = corners[i], corners[(i + 1) % 4]
        pts = [a.lerp(c, t / 6) + Vector((0, 0, 0.02 * pnoise(a.lerp(c, t / 6) * 3))) for t in range(7)]
        tube(b, pts, [0.085] * 7, "Soil", seg=10, wobble=0.18, seed=i,
             color=lambda u, v, p: (0.2 + 0.05 * pnoise(p * 8), 0.15 + 0.04 * max(0.0, p.z - 0.15) * 10, 0.08, 0.0))
    b.grid(lambda u, v: Vector(((u - 0.5) * 2 * H, (v - 0.5) * 2 * H, 0.06)), 4, 4, "PaddyWater",
           color=lambda u, v, p: (0.13, 0.15, 0.09, 0.0))
    for c in corners:
        for k in range(5):
            a = rr.uniform(0, math.tau)
            d = Vector((math.cos(a), math.sin(a), 0))
            h = rr.uniform(0.18, 0.3)
            ribbon(b, lambda u, c=c, d=d, h=h: c + Vector((0, 0, 0.1)) + d * (0.06 * u) + UP * (h * u), lambda u: 0.02 * (1 - u) + 0.003,
                   Vector((-d.y, d.x, 0)), 3, "Sedge", const((0.2, 0.26, 0.09)))
    return b.finish("Frame")


def rice_stage(stage, H=0.85):
    """Ryż w rzędach: 0 = siewki, 1 = zielone źdźbła, 2 = wysokie z opadającymi złotymi kłosami."""
    b = Builder([])
    rr = random.Random(10 + stage)
    rows = 4
    for ix in range(rows):
        for iy in range(rows):
            x = -H + 0.25 + ix * (2 * H - 0.5) / (rows - 1)
            y = -H + 0.25 + iy * (2 * H - 0.5) / (rows - 1)
            n = [5, 9, 9][stage]
            for k in range(n):
                a = rr.uniform(0, math.tau)
                d = Vector((math.cos(a), math.sin(a), 0))
                h = [0.16, 0.42, 0.6][stage] * rr.uniform(0.8, 1.1)
                lean = [0.05, 0.12, 0.18][stage]
                green = Vector((0.26, 0.48, 0.13)) if stage < 2 else Vector((0.45, 0.48, 0.16))
                ribbon(b, lambda u, x=x, y=y, d=d, h=h, lean=lean: Vector((x, y, 0.05)) + d * (lean * h * u * u) + UP * (h * u),
                       lambda u: 0.016 * (1 - u) + 0.003, Vector((-d.y, d.x, 0)), 4, "RiceLeaf",
                       lambda u, v, p, g=green: (*(g * (0.75 + 0.35 * u)), 0.0))
            if stage == 2:
                for k in range(3):  # kłosy: łodyżka wygięta w dół, ziarna jak koraliki
                    a = rr.uniform(0, math.tau)
                    d = Vector((math.cos(a), math.sin(a), 0))
                    top = Vector((x, y, 0.05)) + UP * rr.uniform(0.55, 0.68) + d * 0.08
                    tip = top + d * 0.16 - UP * 0.14
                    tube(b, [Vector((x, y, 0.05)), top, tip], [0.006, 0.005, 0.003], "RiceLeaf", seg=4, color=const((0.5, 0.48, 0.18)))
                    for g in range(11):
                        t = g / 10
                        q = top.lerp(tip, t) + Vector((0.008 * math.sin(g * 2.1), 0.008 * math.cos(g * 2.1), 0))
                        sk.lsphere(b, q, 0.0105, "RiceGrain", scale=(1.0, 1.0, 1.7), seg=6,
                                   color=const((0.9, 0.74, 0.36)))
    return b.finish("Rice%d" % stage)


def rice_bundle():
    """Ryż: pęczek kłosów związany źdźbłem (ikona, znajdźka)."""
    b = Builder([])
    rr = random.Random(5)
    for k in range(9):
        a = rr.uniform(-0.35, 0.35)
        base = Vector((rr.uniform(-0.02, 0.02), rr.uniform(-0.02, 0.02), 0))
        top = base + Vector((math.sin(a) * 0.12, math.cos(a) * 0.04, 0.32))
        tip = top + Vector((0.12 * (1 if a > 0 else -1), 0, -0.1))
        tube(b, [base, top, tip], [0.006, 0.005, 0.003], "RiceLeaf", seg=4, color=const((0.55, 0.5, 0.2)))
        for g in range(8):
            q = top.lerp(tip, g / 7)
            sk.lsphere(b, q, 0.017, "RiceGrain", scale=(1, 1, 1.6), seg=6, color=const((0.94, 0.74, 0.3)))
    tube(b, [Vector((math.cos(t / 10 * math.tau) * 0.035, math.sin(t / 10 * math.tau) * 0.035, 0.1)) for t in range(11)],
         [0.008] * 11, "RiceLeaf", seg=4, color=const((0.4, 0.36, 0.14)), cap_end=False)
    return b.finish("Rice")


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
    export(bogmaw_parts(), "bogmaw.glb")
    export([turned(bogmaw_tooth(), 1.0)], "bogmaw_tooth.glb")
    export([rice_frame()] + [rice_stage(s) for s in range(3)], "rice_paddy.glb")
    export([turned(rice_bundle(), 1.4)], "rice.glb")
    bpy.context.preferences.filepaths.file_preview_type = "NONE"
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(fp.ROOT, "art", "source", "marsh_bogmaw.blend"))


if __name__ == "__main__":
    main()
