"""Szkice planu rozgrywki etapu 1 Mroźnych Szczytów (docs/Mrozne_Szczyty_etap1.md): stworzenia, Steamtusk, kocury,
przedmioty. Do akceptacji, nie modele do gry. Zasady wyglądu postaci v2 (docs/Postacie_plan.md): obcy plan ciała,
obcy ruch, obcy materiał, jedna rzecz znajoma, własny podpis świecenia.

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/peaks_stage1_sketch.py -- [arkusze...]
Arkusze: creatures, steamtusk, cats, items, gifs (bez argumentów wszystkie; `only=shard,piper,cat,tusk` wybiera GIF-y).
SKETCH_FAST=1 = szybki podgląd. Wynik: art/source/sketches/peaks_stage1_*.png i peaks_stage1_6_<stwór>.gif,
źródło art/source/peaks_stage1_sketch.blend. Korzysta z tools/blender/alien_sketch.py (scena, światło, kamera, oczy).

Stwory (przód = +X, t = faza ruchu 0..1):
  Shardskipper  - kolczasty czworościan: cztery kryształowe kolce z przeświecającego rdzenia, stoi na trzech, czwarty
                  w górę; porusza się koziołkując z kolca na kolec (skacze po półkach), trafienie odrzuca,
  Gale Piper    - pęk rur jak organy na czterech rurach-szczudłach; wciąga powietrze do błony (płuca) między rurami,
                  rury świecą i gwiżdżą coraz wyżej, potem dmucha mroźnym podmuchem (odpycha, wychładza),
  Cagefrond     - rozeta kryształowych liści pod śniegiem (widać tylko lśniące końce); nadepnięta zamyka się w klatkę,
  Driftroller   - lekki stwór-balon, który oblepia się śniegiem, żeby być ciężkim i toczyć się w dół zbocza; rozbity
                  unosi się bezbronny (świecące worki gazu, wici),
  Puffmite      - puchata kulka z trojgiem oczu na słupkach, unosi się w parze nad źródłami (nieszkodliwa),
  Steamtusk     - mini-boss źródeł: niski garb w zachodzących na siebie łuskach z trawertynu, spod łusek prześwituje
                  żar i sączy się para (przed szarżą łuski się unoszą), sześć krępych nóg, promienista paszcza z parą
                  dużych dolnych kłów i czterema mniejszymi, pod łuskowym okapem łuk oczu,
  Rimecat       - śnieżny kocur (boss: stado z matką Hoarfrost): sześcionóg z przednią parą jak ręce z hakami, głowa
                  zrośnięta z ciałem, czworo oczu (dwie pary), paszcza z trzech płatów, futro z igieł szronu, przez
                  przeświecający brzuch świeci organ ciepła (kradną ciepło), ogon z kryształowym wachlarzem.
"""
import bpy, math, os, random, sys, shutil, subprocess, tempfile
from mathutils import Vector, Matrix
from mathutils.noise import noise as pnoise

sys.path.insert(0, os.path.dirname(__file__))
import alien_sketch as al  # noqa: E402  (czyści scenę; scena, światło, kamera, materiały AlBody/AlShell/AlMembrane/glow)

sk, fp = al.sk, al.fp
Builder, tube, lathe = fp.Builder, fp.tube, fp.lathe
C, mottle, bands, smooth01, cubic, along, torus = al.C, al.mottle, al.bands, al.smooth01, al.cubic, al.along, al.torus
glow_eye, friendly_eye, done, put, label, shot, wipe = al.glow_eye, al.friendly_eye, al.done, al.put, al.label, al.shot, al.wipe
X, Y, Z = al.X, al.Y, al.Z
ROOT, SKETCH_DIR, FAST = al.ROOT, al.SKETCH_DIR, al.FAST
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ALL_SHEETS = ["creatures", "steamtusk", "cats", "items", "gifs"]
SHEETS = [a for a in ARGV if a in ALL_SHEETS] or ALL_SHEETS
ONLY = next((a.split("=", 1)[1].split(",") for a in ARGV if a.startswith("only=")), None)
FRAMES_DIR = os.path.join(tempfile.gettempdir(), "peaks_stage1_frames")
scene = bpy.context.scene

# ------------------------------------------------------------------ materiały (dodatkowe do alien_sketch)


def _translucent(name, alpha, rough):
    m = al.add(name, fp.plain(name, (1, 1, 1), rough))
    next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Alpha"].default_value = alpha
    return m


_translucent("PkIce", 0.62, 0.08)
_translucent("PkSteam", 0.28, 0.9)
al.add("PkSnow", fp.plain("PkSnow", (0.93, 0.96, 1.0), 0.6))
al.add("PkGlowIce", fp.glow("PkGlowIce", (0.6, 0.95, 1.0), (0.55, 0.95, 1.0), 5.0, 5.0))
al.add("PkGlowViolet", fp.glow("PkGlowViolet", (0.75, 0.45, 1.0), (0.7, 0.4, 1.0), 4.5, 4.5))
al.add("PkGlowOrange", fp.glow("PkGlowOrange", (1.0, 0.5, 0.15), (1.0, 0.45, 0.1), 6.0, 6.0))
al.add("PkGlowEmber", fp.glow("PkGlowEmber", (1.0, 0.3, 0.08), (1.0, 0.28, 0.06), 7.0, 7.0))


def rot_about(pivot, axis, angle):
    return Matrix.Translation(pivot) @ Matrix.Rotation(angle, 4, axis) @ Matrix.Translation(-pivot)


def place_matrix(objs, m):
    for o in objs:
        o.matrix_world = m @ o.matrix_world
    return objs


# ------------------------------------------------------------------ pomocnicze (łuski, kryształki, grudki)

def basis(n, hint):
    """Baza (t, s, n): n = normalna, t = kierunek hint rzutowany na płaszczyznę styczną, s = n x t."""
    n = n.normalized()
    t = hint - n * hint.dot(n)
    if t.length < 1e-5:
        t = n.orthogonal()
    t.normalize()
    return t, n.cross(t), n


def plate(b, c, hint, n, L, W, T, lift, cup, mat, color, nu=8, nv=12):
    """Łuska / płytka: spłaszczona soczewka (długość L wzdłuż hint, szerokość W, grubość T), wygięta w poprzek
    (cup) i uniesiona tylną krawędzią (lift rośnie z kwadratem odległości od zaczepu). Zwraca bazę (t, s, n)."""
    t, s, n = basis(n, hint)

    def pos(u, v):
        x = -math.cos(math.pi * u)
        rr = math.sin(math.pi * u)
        y, z = rr * math.cos(v * math.tau), rr * math.sin(v * math.tau)
        xf = (x + 1.0) * 0.5
        return (c + t * (x * L * 0.5) + s * (y * W * 0.5 * (0.85 + 0.25 * xf))
                + n * (z * T + lift * xf * xf - cup * y * y))
    b.grid(pos, nu, nv, mat, color=color)
    return t, s, n


def plate_edge(d, c, t, s, n, L, W, lift, cup, r, mat, color, span=75):
    """Wałek wzdłuż tylnej krawędzi łuski (białe obrzeże trawertynu jak brzeg basenu)."""
    pts = []
    for k in range(9):
        a = math.radians(-span + k * 2 * span / 8)
        x, y = math.cos(a), math.sin(a)
        xf = (x + 1.0) * 0.5
        pts.append(c + t * (x * L * 0.5) + s * (y * W * 0.5 * (0.85 + 0.25 * xf)) + n * (lift * xf * xf - cup * y * y))
    tube(d, pts, [r] * 9, mat, seg=5, color=color)


def crumbs(d, c, radius, count, rng, mat="PkSnow", size=0.02, color=None):
    """Grudki śniegu / drobinki szronu wokół punktu."""
    for _ in range(count):
        dv = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.3, 1))).normalized()
        sk.lsphere(d, c + dv * radius, size * rng.uniform(0.6, 1.3), mat, color=color, seg=6)


def spikes(d, c, n, count, length, r, rng, mat="PkIce", color=None, spread=0.9):
    """Kępka drobnych kryształków wyrastających z punktu wokół normalnej n."""
    t0, s0, n0 = basis(n, n.orthogonal())
    for k in range(count):
        a = k / count * math.tau + rng.uniform(-0.3, 0.3)
        dv = (n0 + (t0 * math.cos(a) + s0 * math.sin(a)) * spread * rng.uniform(0.5, 1.0)).normalized()
        sk.cone(d, c, c + dv * length * rng.uniform(0.6, 1.2), r, mat, color=color, seg=6)


# ------------------------------------------------------------------ Shardskipper

TETRA_UP = math.acos(-1.0 / 3.0)   # kąt między kolcami czworościanu
SH_L = 0.8                          # długość kolca


def shardskipper(t=0.0, tumble=True):
    """Kolczasty czworościan: rdzeń z przeświecającej błony z cyjanowym jądrem i żyłkami, trzy oczy pod łukami powiek,
    cztery kryształowe kolce (stoi na trzech ciemnych, zrogowaciałych grotach, czwarty w górę ze świecącym końcem).
    W każdym kolcu świecąca żyłka, opaski przyrostu, u nasady kołnierz z kępką drobnych kryształków i grudki śniegu.
    Ruch: przetacza się przez przednią krawędź na następną trójkę kolców (koziołek), w locie lekko podskakuje."""
    rng = random.Random(11)
    b, d = Builder([]), Builder([])
    L = SH_L
    core = Vector((0, 0, 0))
    dirs = [Vector((0, 0, 1))]
    for a in (60, 180, 300):
        r = math.sqrt(8.0 / 9.0)
        dirs.append(Vector((r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), -1.0 / 3.0)))
    violet, pale, deep = (0.4, 0.3, 0.62), (0.75, 0.88, 1.0), (0.45, 0.62, 0.9)

    def spike_r(s):
        return 0.07 - 0.015 * s / 0.55 if s < 0.55 else 0.055 * (1.0 - (s - 0.55) / 0.45)
    for k, dv in enumerate(dirs):
        base = core + dv * 0.13
        tip = core + dv * L
        side = dv.orthogonal().normalized()
        side2 = dv.cross(side)
        tube(b, [base, base.lerp(tip, 0.55), tip], [0.07, 0.055, 0.0], "PkIce", seg=6, color=C(*pale))
        # świecąca żyłka w środku kryształu (widać przez lód; nocą rysuje kolce)
        tube(d, [base + dv * 0.02, base.lerp(tip, 0.5), base.lerp(tip, 0.82)], [0.016, 0.011, 0.0], "PkGlowIce", seg=5)
        for j in range(3):  # opaski przyrostu
            sj = 0.22 + j * 0.17
            torus(d, base.lerp(tip, sj), side, side2, dv, spike_r(sj) + 0.003, 0.006, "AlShell", nu=12, nv=4, color=C(*deep))
        torus(d, base, side, side2, dv, 0.07, 0.022, "AlShell", nu=16, nv=6, color=C(*violet))  # kołnierz
        for j in range(7):  # kępka drobnych kryształków u nasady
            a = j / 7 * math.tau + k
            sd = side * math.cos(a) + side2 * math.sin(a)
            p = base.lerp(tip, 0.08 + 0.06 * (j % 2))
            sk.cone(d, p, p + (dv * 0.7 + sd).normalized() * (0.06 + 0.035 * (j % 3)), 0.017, "PkIce", color=C(*pale), seg=6)
        for s_ in (-1, 1):  # boczne odpryski
            p = base.lerp(tip, 0.4)
            sk.cone(d, p, p + (dv + side * s_ * 0.9).normalized() * 0.13, 0.022, "PkIce", color=C(*pale), seg=6)
            p = base.lerp(tip, 0.62)
            sk.cone(d, p, p + (dv + side2 * s_ * 0.9).normalized() * 0.08, 0.016, "PkIce", color=C(*pale), seg=6)
        sk.lsphere(d, base, 0.06, "AlShell", color=C(*violet), seg=10)
        crumbs(d, base + dv * 0.03, 0.075, 4, rng, size=0.014)
        if k == 0:
            sk.lsphere(d, tip, 0.04, "PkGlowIce", seg=10)
            for j in range(3):  # świecące drobinki szronu pod grotem
                sk.lsphere(d, tip - dv * (0.07 + 0.05 * j) + side * 0.035 * (j - 1), 0.012, "PkGlowIce", seg=6)
        else:  # stopy: ciemne, zrogowaciałe groty
            sk.cone(d, base.lerp(tip, 0.86), tip + dv * 0.012, 0.022, "AlShell", color=C(0.22, 0.16, 0.34), seg=6)
    sk.lsphere(b, core, 0.15, "AlMembrane", color=C(0.55, 0.8, 0.95), seg=20)
    sk.lsphere(d, core, 0.075, "PkGlowIce", seg=14)
    for i in range(4):  # żyłki na błonie rdzenia: łuki od kolca do kolca
        for j in range(i + 1, 4):
            pts = [dirs[i].lerp(dirs[j], s / 6).normalized() * 0.153 for s in range(7)]
            tube(d, pts, [0.006] * 7, "AlBody", seg=4, color=C(0.32, 0.24, 0.52))
    for a in (0, 120, 240):
        dv = Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0.15)).normalized()
        glow_eye(d, core + dv * 0.15, dv, 0.035, "PkGlowViolet")
        t_, s_, n_ = basis(dv, Z)
        tube(d, [core + dv * 0.158 + s_ * 0.045 + t_ * 0.022, core + dv * 0.185 + t_ * 0.045,
                 core + dv * 0.158 - s_ * 0.045 + t_ * 0.022], [0.01, 0.013, 0.01], "AlShell", seg=5, color=C(*violet))
    objs = done("Shard", b, d)
    # stoi na trzech kolcach: środek na wysokości L/3; koziołek przez przednią krawędź
    lift = Matrix.Translation((0, 0, L / 3.0))
    if tumble:
        u = smooth01(t)
        pivot = Vector((L * math.sqrt(8.0 / 9.0) * 0.5, 0, 0))
        hop = 0.12 * math.sin(math.pi * t)
        # obrót o (180 - 109,5) stopnia przez krawędź daje znów pozycję na trzech kolcach
        m = Matrix.Translation((0, 0, hop)) @ rot_about(pivot, Y, (math.pi - TETRA_UP) * u) @ lift
    else:
        m = lift
    return place_matrix(objs, m)


# ------------------------------------------------------------------ Gale Piper

def galepiper(t=0.0, inflate=0.0, walk=True, split=False):
    """Pęk rur jak organy: siedem przeświecających rur z fioletowymi pierścieniami i otworami jak w piszczałce
    (rozbłyskują, gdy gwiżdże), u góry rozszerzone ustniki z soplami; między rurami błona-płuco z żyłkami (wciąga,
    nadyma się = zapowiedź podmuchu), rury spięte ścięgnami. U dołu kołnierz z wiszącymi czułkami; cztery zewnętrzne
    rury przechodzą w szczudła z kolanami, szczecinkami szronu i trzema palcami (chód parami). Opaska z pięciu oczu.
    split=True (eksport do gry, tools/blender/peaks_models.py): zwraca budowniczych (body, detail, lung, legs), gdzie
    legs = [(budowniczy, biodro)] - gra rusza nogami i nadyma płuco sama."""
    rng = random.Random(5)
    b, d = Builder([]), Builder([])
    lung_b = Builder([]) if split else d
    leg_parts = []
    sway = 0.04 * math.sin(t * math.tau * 2) if walk else 0.0
    base_z = 0.95
    shell, dark = (0.62, 0.66, 0.82), (0.3, 0.32, 0.46)
    pipes = [(0.0, 0.0, 1.75, 0.1)]
    for k in range(6):
        a = k / 6 * math.tau + 0.3
        pipes.append((math.cos(a) * 0.22, math.sin(a) * 0.22, 1.2 + 0.4 * ((k * 37) % 5) / 4.0, 0.075))
    glow = 0.4 + 0.6 * inflate
    ends = []
    for i, (px, py, top, r) in enumerate(pipes):
        lean = Vector((sway * 0.5, 0, 0))
        p0 = Vector((px, py, base_z))
        p1 = Vector((px * 1.15, py * 1.15, base_z + top)) + lean
        pm = p0.lerp(p1, 0.5) + Vector((px, py, 0)) * 0.1
        ends.append((p0, pm, p1))
        tube(b, [p0, pm, p1], [r, r * 1.05, r * 0.95], "AlShell", seg=12, color=bands(shell, dark, 7))
        lathe(d, [(r * 0.9, 0.0), (r * 1.5, 0.12), (r * 1.9, 0.2), (r * 1.6, 0.22), (r * 0.8, 0.12)], "AlShell",
              Matrix.Translation(p1), 16, C(*shell))
        sk.lsphere(d, p1 + Z * 0.08, r * 0.8, "PkGlowViolet" if inflate > 0.3 else "AlBody", scale=(1, 1, 0.25),
                   color=C(0.1, 0.08, 0.15), seg=12)
        for k in range(3):
            c = p0.lerp(p1, 0.3 + 0.25 * k)
            torus(d, c, X, Y, Z, r * 1.08, 0.012 + 0.01 * glow, "PkGlowViolet", nu=20, nv=6)
        for k in range(5):  # sople pod brzegiem ustnika
            a = k / 5 * math.tau + i
            rim = p1 + Vector((math.cos(a), math.sin(a), 0)) * r * 1.75 + Z * 0.17
            sk.cone(d, rim, rim - Z * (0.05 + 0.05 * ((k * 3 + i) % 3)), 0.012, "PkIce", color=C(0.8, 0.92, 1.0), seg=5)
        if i == 0:
            continue
        out = Vector((px, py, 0)).normalized()
        rot = out.to_track_quat("Z", "Y").to_matrix()
        for k in range(3):  # otwory jak w piszczałce, w środku fiolet (świeci przy wdechu)
            c = p0.lerp(p1, 0.45 + 0.13 * k) + out * r * 0.95
            sk.lsphere(d, c, r * 0.42, "AlBody", rot=rot, scale=(0.75, 1.0, 0.3), color=C(0.08, 0.06, 0.12), seg=10)
            sk.lsphere(d, c + out * 0.006, r * 0.22, "PkGlowViolet" if inflate > 0.2 else "AlBody", rot=rot,
                       scale=(0.7, 1.0, 0.3), color=C(0.25, 0.18, 0.35), seg=8)
    for k in range(6):  # ścięgna między sąsiednimi rurami
        (a0, am, a1), (b0, bm, b1) = ends[1 + k], ends[1 + (k + 1) % 6]
        for s_ in (0.22, 0.62):
            pa, pb = a0.lerp(a1, s_), b0.lerp(b1, s_)
            mid = pa.lerp(pb, 0.5) - Vector((pa.x + pb.x, pa.y + pb.y, 0)) * 0.12 - Z * 0.03
            tube(d, [pa, mid, pb], [0.014, 0.011, 0.014], "AlBody", seg=5, color=C(*dark))
    # błona-płuco między rurami, z żyłkami
    lung_r = 0.3 + 0.16 * inflate
    lc = Vector((0.05, 0, base_z + 0.55))
    sk.lsphere(lung_b, lc, lung_r, "AlMembrane", scale=(1.0, 1.0, 1.15), color=C(0.95, 0.6, 0.8), seg=22)
    sk.lsphere(lung_b, lc, lung_r * 0.45, "AlGlowPink", seg=14)
    for k in range(8):
        a = k / 8 * math.tau + 0.2
        pts = []
        for j in range(7):
            th = math.pi * (0.2 + 0.65 * j / 6)
            wob = 0.06 * math.sin(j * 1.7 + k)
            pts.append(lc + Vector((math.cos(a + wob) * math.sin(th) * lung_r * 1.01,
                                    math.sin(a + wob) * math.sin(th) * lung_r * 1.01, math.cos(th) * lung_r * 1.16)))
        tube(lung_b, pts, [0.007] * 7, "AlBody", seg=4, color=C(0.62, 0.2, 0.38))
    # kołnierz u nasady i wiszące czułki
    for k, (rr, zz) in enumerate(((0.36, base_z + 0.02), (0.31, base_z + 0.1), (0.27, base_z + 0.17))):
        torus(d, Vector((0, 0, zz)), X, Y, Z, rr, 0.045, "AlShell", nu=32, nv=8, color=C(*(dark if k % 2 else shell)))
    for k in range(6):
        a = k / 6 * math.tau
        dv = Vector((math.cos(a), math.sin(a), 0))
        root = Vector((0, 0, base_z - 0.02)) + dv * 0.33
        sw = Vector((0.04 * math.sin(t * math.tau + k), 0.03 * math.cos(t * math.tau + k), 0))
        pts = [root, root + dv * 0.04 - Z * 0.16 + sw * 0.5, root + dv * 0.02 - Z * (0.3 + 0.06 * (k % 2)) + sw]
        tube(d, pts, [0.016, 0.012, 0.006], "AlBody", seg=6, color=C(*dark))
        sk.lsphere(d, pts[-1], 0.018, "PkGlowViolet", seg=8)
    # szczudła: cztery zewnętrzne rury schodzą do ziemi, chód parami
    for k, a in enumerate((45, 135, 225, 315)):
        dv = Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0))
        hip = Vector((0, 0, base_z + 0.05)) + dv * 0.24
        ph = (t + (0.5 if k % 2 else 0.0)) % 1.0 if walk else 0.25
        lift = max(0.0, math.sin(ph * math.tau)) * 0.18 if walk else 0.0
        stride = (0.18 * math.cos(ph * math.tau)) if walk else 0.0
        foot = dv * 0.62 + Vector((stride, 0, lift))
        knee = hip.lerp(foot, 0.5) + dv * 0.14 + Z * 0.2
        lb, ld = (Builder([]),) * 2 if split else (b, d)
        if split:
            leg_parts.append((lb, hip))
        tube(lb, [hip, knee, foot + Z * 0.04], [0.07, 0.06, 0.05], "AlShell", seg=10, color=bands(shell, dark, 5))
        sk.lsphere(ld, knee, 0.085, "AlShell", color=C(*dark), seg=10)
        sk.lsphere(ld, foot + Z * 0.02, 0.08, "AlShell", scale=(1.2, 1.2, 0.35), color=C(*dark), seg=12)
        side = Vector((-dv.y, dv.x, 0))
        for s_ in (-1, 0, 1):  # trzy palce
            td = (dv + side * s_ * 0.7).normalized()
            sk.cone(ld, foot + Z * 0.03 + td * 0.05, foot + td * 0.17 + Z * 0.01, 0.024, "AlShell", color=C(*dark), seg=6)
        for j in range(5):  # szczecinki szronu na goleni
            p = knee.lerp(foot + Z * 0.04, 0.15 + 0.16 * j)
            sk.cone(ld, p, p + (dv * 0.7 + Z * 0.5 + side * rng.uniform(-0.3, 0.3)).normalized() * 0.06, 0.01,
                    "PkIce", color=C(0.85, 0.93, 1.0), seg=4)
    # opaska z oczami spinająca przednie rury
    eye_z = base_z + 0.95
    band = [Vector((math.cos(math.radians(a)) * 0.36, math.sin(math.radians(a)) * 0.36, eye_z)) for a in range(-62, 63, 12)]
    tube(d, band, [0.05] * len(band), "AlBody", seg=8, color=C(*dark))
    for k in range(5):
        a = math.radians(-44 + k * 22)
        dv = Vector((math.cos(a), math.sin(a), 0))
        glow_eye(d, dv * 0.41 + Z * eye_z, dv, 0.034, "PkGlowIce")
    if split:
        return b, d, lung_b, leg_parts
    return done("Piper", b, d)


def gust(objs_holder, strength=1.0):
    """Mroźny podmuch: smugi śniegu w stożku przed rurami (tylko do szkicu)."""
    d = Builder([])
    for k in range(40):
        a = (k * 2.39996) % math.tau
        r = 0.15 + 0.9 * ((k * 0.37) % 1.0)
        x = 0.8 + 4.0 * ((k * 0.61) % 1.0) * strength
        p = Vector((x, math.cos(a) * r * (0.3 + x * 0.25), 2.2 + math.sin(a) * r * (0.2 + x * 0.15) - x * 0.1))
        tube(d, [p, p + Vector((0.5, 0, -0.03))], [0.03, 0.0], "PkSnow", seg=4)
    return [d.finish("Gust")]


# ------------------------------------------------------------------ Cagefrond

def cagefrond(close=0.0, split=False):
    """Rozeta siedmiu kryształowych liści pod śniegiem (widać lśniące końce); nadepnięta zamyka się w klatkę-kopułę
    nad środkiem. Liście z ząbkowanymi brzegami, świecącym nerwem i kryształkami szronu; pod spodem ciemne korzenie,
    w środku świecąca bulwa w błonie z żyłkami (słaby punkt). Zamknięta zrzuca z siebie grudy śniegu.
    split=True (eksport do gry): zwraca (podstawa, [(liść, nasada, kierunek)], śnieg) w pozycji otwartej; gra zamyka
    klatkę, obracając liście wokół nasady."""
    rng = random.Random(3)
    b, d = Builder([]), Builder([])
    fronds = []
    pale, deep = (0.75, 0.92, 1.0), (0.35, 0.6, 0.85)
    n = 7
    R = 1.15
    u = smooth01(close)
    for k in range(n):
        a = k / n * math.tau
        dv = Vector((math.cos(a), math.sin(a), 0))
        side = Vector((-dv.y, dv.x, 0))

        def frond_pt(s, dv=dv):
            open_p = dv * (0.15 + R * s) + Z * (0.04 + 0.05 * math.sin(math.pi * s))
            ang = math.pi * 0.5 * s * 1.05
            closed_p = dv * (0.15 + 0.95 * math.sin(ang)) + Z * (1.9 * (1 - math.cos(ang)) * 0.98)
            return open_p.lerp(closed_p, u)

        def nrm(s, frond_pt=frond_pt, side=side):
            tg = (frond_pt(min(1.0, s + 0.02)) - frond_pt(max(0.0, s - 0.02))).normalized()
            return tg.cross(side).normalized()

        def pos(s, v, frond_pt=frond_pt, side=side):
            w = 0.24 * math.sin(math.pi * min(1.0, s * 1.1 + 0.05))
            return frond_pt(s) + side * ((v - 0.5) * w)
        fb, fd = (Builder([]),) * 2 if split else (b, d)
        if split:
            fronds.append((fb, frond_pt(0.0), dv))
        fb.grid(pos, 14, 2, "PkIce", color=lambda s, v, p: (*(pale if v > 0.45 else deep), 0.0))
        d_ = d
        d = fd
        tube(d, [frond_pt(s / 6) for s in range(7)], [0.025, 0.022, 0.02, 0.017, 0.013, 0.009, 0.004], "PkIce", seg=6,
             color=C(*deep))
        tube(d, [frond_pt(s / 8) + nrm(s / 8) * 0.014 for s in range(1, 8)], [0.006] * 7, "PkGlowIce", seg=4)  # nerw
        sk.lsphere(d, frond_pt(1.0), 0.035, "PkGlowIce", seg=8)
        for j in range(5):  # ząbki na brzegach
            s = 0.18 + j * 0.15
            p = frond_pt(s)
            hw = 0.12 * math.sin(math.pi * min(1.0, s * 1.1 + 0.05))
            ln = 0.09 + 0.04 * (j % 2)
            for sd in (-1, 1):
                q = p + side * sd * hw
                sk.cone(d, q, q + (side * sd * 0.8 + nrm(s) * 0.4 + (frond_pt(s + 0.05) - p).normalized() * 0.5).normalized() * ln,
                        0.016, "PkIce", color=C(*pale), seg=5)
        for j in range(3):  # kryształki szronu na blaszce
            s = 0.3 + 0.2 * j
            q = pos(s, 0.3 + 0.4 * ((j * 7 + k) % 3) / 2.0) + nrm(s) * 0.006
            sk.cone(d, q, q + nrm(s) * 0.045, 0.011, "PkIce", color=C(0.9, 0.97, 1.0), seg=6)
        d = d_
    # korzenie rozchodzą się pod śniegiem
    for k in range(7):
        a = (k + 0.5) / 7 * math.tau
        dv = Vector((math.cos(a), math.sin(a), 0))
        pts = [dv * (0.12 + 0.22 * j) + Vector((-dv.y, dv.x, 0)) * 0.06 * math.sin(j * 1.9 + k) + Z * 0.015 for j in range(7)]
        tube(d, pts, [0.04, 0.034, 0.028, 0.022, 0.016, 0.01, 0.004], "AlBody", seg=6, color=C(0.28, 0.34, 0.5))
    # bulwa korzenia: świecące jądro w błonie z żyłkami
    bc = Vector((0, 0, 0.08))
    sk.lsphere(d, bc, 0.14, "PkGlowIce", scale=(1, 1, 0.7), seg=16)
    sk.lsphere(d, bc, 0.22, "AlMembrane", scale=(1, 1, 0.72), color=C(0.6, 0.82, 0.98), seg=18)
    for k in range(6):
        a = k / 6 * math.tau
        pts = [bc + Vector((math.cos(a) * math.sin(th) * 0.222, math.sin(a) * math.sin(th) * 0.222, math.cos(th) * 0.16))
               for th in (0.2, 0.7, 1.2, 1.6)]
        tube(d, pts, [0.006] * 4, "AlBody", seg=4, color=C(0.25, 0.4, 0.62))
    if split:
        snow = Builder([])
        sk.lsphere(snow, Vector((0, 0, -0.05)), 1.0, "PkSnow", scale=(1.25, 1.25, 0.12), seg=24)
        return d, fronds, snow
    if close < 0.5:
        sk.lsphere(b, Vector((0, 0, -0.05)), 1.0, "PkSnow", scale=(1.25, 1.25, 0.12), seg=24)
    else:
        for k in range(12):  # rozerwana skorupa śniegu wokół
            a = k / 12 * math.tau + rng.uniform(-0.2, 0.2)
            p = Vector((math.cos(a), math.sin(a), 0)) * rng.uniform(1.0, 1.4) + Z * 0.02
            sk.lsphere(d, p, rng.uniform(0.08, 0.15), "PkSnow", scale=(1.3, 1.0, 0.45),
                       rot=Matrix.Rotation(a, 3, "Z"), seg=10)
        for k in range(8):  # grudy zrzucane z liści w locie
            a = rng.uniform(0, math.tau)
            p = Vector((math.cos(a), math.sin(a), 0)) * rng.uniform(0.7, 1.15) + Z * rng.uniform(0.25, 1.5)
            sk.lsphere(d, p, rng.uniform(0.04, 0.08), "PkSnow", seg=8)
    return done("Cage", b, d)


# ------------------------------------------------------------------ Driftroller

def driftroller(shell=True, t=0.0, props=True):
    """Lekki stwór-balon (przeświecający, z bursztynowymi workami gazu, świecącym nerwem grzbietowym, falbanami po
    bokach i rzęskami pod spodem), który oblepia się śniegiem i toczy w dół zbocza. Kula: warstwy nawiniętego
    śniegu, wbite kamyki, gałązki i bryłki lodu, wici jak szprychy, sześć oczu w szczelinie; za nią rynna w śniegu
    i odpadające grudy. Rozbity: unosi się, z resztkami śniegu, wici z haczykami zwisają."""
    rng = random.Random(13)
    b, d = Builder([]), Builder([])
    spin = t * math.tau
    rs = Matrix.Rotation(spin, 3, "Y")
    if shell:
        R = 1.2
        c = Vector((0, 0, R))

        def lump(p, u, v):
            n = pnoise(p * 1.4 + Vector((3.1, 0, 0)))
            return p * (1.0 + 0.09 * n)

        def snow_col(u, v, p):
            col = (0.95, 0.97, 1.0)
            if math.sin(u * math.pi * 24 + pnoise(p * 3.0) * 3.0) > 0.55:
                col = (0.84, 0.88, 0.96)   # warstwy nawiniętego śniegu
            if pnoise(p * 2.2) > 0.35:
                col = (0.87, 0.9, 0.97)
            if math.sin(v * math.tau * 5 + 0.7) > 0.975:
                col = (0.7, 0.7, 0.76)     # brudne smugi (widać obrót)
            return (*col, 0.0)
        # oś bryły obrotowej = Y (oś toczenia): warstwy owijają się w poprzek kierunku jazdy
        sk.lsphere(b, c, R, "PkSnow", rot=rs @ Matrix.Rotation(math.pi / 2, 3, "X"), seg=32, deform=lump, color=snow_col)

        def on_ball(rv, k=1.0):
            return c + (rs @ rv.normalized()) * R * k
        for _ in range(9):  # wbite kamyki
            rv = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))
            p = on_ball(rv, 1.0)
            sk.lsphere(d, p, rng.uniform(0.05, 0.1), "AlBody", rot=(p - c).to_track_quat("Z", "Y").to_matrix(),
                       scale=(1.2, 0.9, 0.6), color=C(0.35, 0.36, 0.42), seg=10)
        for _ in range(5):  # gałązki szronowego ostu
            rv = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))
            p0 = on_ball(rv, 0.93)
            out = ((p0 - c).normalized() + rs @ Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * 0.6).normalized()
            pts = [p0, p0 + out * 0.2, p0 + out * 0.34 + (rs @ Vector((0, 0.05, 0.04)))]
            tube(d, pts, [0.018, 0.012, 0.004], "AlBody", seg=5, color=C(0.28, 0.24, 0.22))
            for j in (-1, 1):
                q = p0 + out * 0.18
                sk.cone(d, q, q + (out + out.orthogonal().normalized() * j * 0.8).normalized() * 0.09, 0.008, "AlBody",
                        color=C(0.28, 0.24, 0.22), seg=4)
        for _ in range(6):  # bryłki lodu
            rv = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))
            sk.cone(d, on_ball(rv, 0.9), on_ball(rv, 1.1), rng.uniform(0.04, 0.07), "PkIce", color=C(0.7, 0.88, 1.0), seg=5)
        for k in range(6):  # wici wystają ze śniegu jak szprychy
            a = spin + k / 6 * math.tau
            dv = Vector((math.sin(a), 0.35 * math.cos(k * 1.7), math.cos(a))).normalized()
            p0 = c + dv * R * 0.95
            tube(d, [p0, p0 + dv * 0.25 + Z * 0.05], [0.04, 0.01], "AlBody", seg=6, color=C(0.35, 0.22, 0.5))
            sk.lsphere(d, p0 + dv * 0.27, 0.03, "AlGlowAmber", seg=8)
        front = Vector((1, 0, 0.18)).normalized()
        sk.lsphere(d, c + front * R * 0.955, 1.0, "AlBody", rot=front.to_track_quat("Z", "Y").to_matrix(),
                   scale=(0.5, 0.075, 0.12), color=C(0.22, 0.14, 0.3), seg=16)  # szczelina na oczy
        for k in range(6):  # oczy w szczelinie śniegu
            a = math.radians(-25 + k * 10)
            dv = Vector((math.cos(a), math.sin(a) * 0.9, 0.18)).normalized()
            glow_eye(d, c + dv * R * 0.98, dv, 0.045, "AlGlowAmber")
        if not props:  # eksport do gry: bez śladu i grud (to rekwizyty świata)
            return done("DriftShell", b, d)
        for k in range(5):  # grudy odpadające z tyłu
            p = Vector((-R * 0.85 - 0.28 * k, rng.uniform(-0.5, 0.5), 0.12 + rng.uniform(0.0, 0.5) * (1 - k / 5)))
            sk.lsphere(d, p, rng.uniform(0.06, 0.12), "PkSnow", seg=10, scale=(1.1, 1.0, 0.8))

        for sd in (-1, 1):  # wały śniegu po bokach śladu toczenia
            tube(d, [Vector((-0.4 - 2.6 * j / 6, sd * 0.78, 0.03)) for j in range(7)], [0.08] * 7, "PkSnow", seg=8,
                 wobble=0.35, seed=sd + 2)
        return done("DriftShell", b, d)
    # rozbity: podłużny, przeświecający pęcherz jak sterowiec, z tyłu trzy płetwy-żagle z żebrami, w środku
    # bursztynowe worki gazu i świecący nerw, z przodu rząd oczu, po bokach falbany, pod spodem rzęski i kotwiczki
    float_z = 1.7 + 0.08 * math.sin(t * math.tau)
    c = Vector((0, 0, float_z))
    sk.lsphere(b, c, 1.0, "AlMembrane", scale=(1.15, 0.62, 0.58), color=C(0.65, 0.55, 0.85), seg=28)

    def surf_y(x):
        return 0.62 * math.sqrt(max(0.0, 1.0 - (x / 1.15) ** 2))

    def surf_z(x):
        return 0.58 * math.sqrt(max(0.0, 1.0 - (x / 1.15) ** 2))
    for ox, oy, oz, r in ((0.35, 0.1, 0.05, 0.2), (-0.1, -0.12, 0.04, 0.24), (-0.5, 0.08, -0.02, 0.18), (0.68, -0.06, -0.06, 0.12)):
        sp = c + Vector((ox, oy, oz))
        sk.lsphere(d, sp, r, "AlGlowAmber", seg=14)
        for sd in (-1, 1):  # nitki mocujące worek do skóry
            tube(d, [sp + Z * r * 0.9, c + Vector((ox + 0.05 * sd, oy + 0.12 * sd, surf_z(ox) * 0.95))], [0.006, 0.004],
                 "AlBody", seg=4, color=C(0.5, 0.35, 0.6))
    tube(d, [c + Vector((x, 0, surf_z(x) * 0.72)) for x in (0.95, 0.5, 0.0, -0.5, -0.95)], [0.016] * 5, "AlGlowAmber", seg=5)
    for k in range(3):
        a0 = spin + k / 3 * math.tau
        dv = Vector((0, math.cos(a0), math.sin(a0)))

        def fin_pos(u, v, dv=dv):
            x = -1.05 - 0.45 * u
            r = 0.15 + 0.55 * math.sin(math.pi * (0.15 + 0.85 * v)) * (1 - 0.4 * u)
            return c + Vector((x, 0, 0)) + dv * r * v
        d.grid(fin_pos, 6, 6, "AlFin", color=lambda u, v, p: (*((0.85, 0.6, 1.0) if v > 0.8 else (0.7, 0.75, 0.95)), 0.0))
        for uu in (0.15, 0.5, 0.85):  # żebra płetwy
            tube(d, [fin_pos(uu, vv) for vv in (0.12, 0.4, 0.7, 0.98)], [0.011] * 4, "AlBody", seg=4, color=C(0.45, 0.3, 0.62))
    for sd in (-1, 1):  # falbany po bokach, ze świecącymi kropkami
        def frill(u, v, sd=sd):
            x = 0.85 - 1.7 * u
            return c + Vector((x, sd * (surf_y(x) * 0.97 + 0.15 * v),
                               -0.05 - 0.05 * v + 0.035 * v * math.sin(u * math.tau * 7 + spin)))
        d.grid(frill, 24, 2, "AlFin", color=C(0.78, 0.7, 0.98))
        for j in range(7):
            sk.lsphere(d, frill(0.07 + j * 0.14, 1.0), 0.017, "AlGlowAmber", seg=6)
    for k in range(18):  # rzęski pod spodem
        x = 0.8 - 1.6 * k / 17
        for sd in (-1, 1):
            base = c + Vector((x, sd * 0.15, -surf_z(x) * 0.97))
            sk.cone(d, base, base + Vector((-0.04, sd * 0.03, -0.09 - 0.025 * math.sin(spin * 2 + k))), 0.01, "AlBody",
                    color=C(0.75, 0.68, 0.92), seg=4)
    for k in range(4):  # kotwiczki z haczykami
        a0 = k / 4 * math.tau + 0.4
        root = c + Vector((0.4 - 0.3 * k, math.cos(a0) * 0.25, -0.5))
        pts = [root, root + Vector((0.05, 0, -0.25)), root + Vector((0.12, 0.03 * math.sin(spin + k), -0.45))]
        tube(d, pts, [0.035, 0.025, 0.015], "AlBody", seg=6, color=C(0.35, 0.22, 0.5))
        sk.lsphere(d, pts[-1], 0.03, "AlGlowAmber", seg=8)
        sk.cone(d, pts[-1], pts[-1] + Vector((0.07, 0, 0.05)), 0.013, "AlShell", color=C(0.85, 0.8, 0.95), seg=5)
    for k in range(6):
        a0 = math.radians(-25 + k * 10)
        dv = Vector((math.cos(a0), math.sin(a0) * 0.9, 0.1)).normalized()
        glow_eye(d, c + Vector((dv.x * 1.12, dv.y * 0.55, dv.z * 0.5)), dv, 0.045, "AlGlowAmber")
    for _ in range(5):  # resztki śniegu na grzbiecie i spadające grudki
        x = rng.uniform(-0.7, 0.7)
        sk.lsphere(d, c + Vector((x, rng.uniform(-0.2, 0.2), surf_z(x) * 0.95)), rng.uniform(0.06, 0.1), "PkSnow",
                   scale=(1.2, 1.0, 0.6), seg=10)
    for k in range(4):
        sk.lsphere(d, c + Vector((rng.uniform(-0.6, 0.6), rng.uniform(-0.3, 0.3), -0.75 - 0.3 * k)), 0.035, "PkSnow", seg=6)
    return done("DriftBare", b, d)


# ------------------------------------------------------------------ Puffmite

def puffmite(t=0.0, z=0.7, steam=True):
    """Puchata kulka: gęsty miętowy podszerstek i dłuższe jasne włoski ze świecącymi końcami, rumieńce, troje
    przyjaznych oczu na słupkach z pierścieniami, pod spodem osiem rzęsek wiosłujących w parze (unosi się na niej)."""
    rng = random.Random(9)
    b, d = Builder([]), Builder([])
    c = Vector((0, 0, z + 0.05 * math.sin(t * math.tau)))
    sk.lsphere(b, c, 0.17, "AlBody", color=C(0.62, 0.9, 0.78), seg=18)

    def fib(k, n):
        yk = 1 - 2 * (k + 0.5) / n
        rr = math.sqrt(1 - yk * yk)
        a = k * 2.39996
        return Vector((math.cos(a) * rr, math.sin(a) * rr, yk))
    for k in range(110):  # podszerstek
        dv = fib(k, 110)
        sk.cone(d, c + dv * 0.15, c + dv * 0.21, 0.017, "AlBody", color=C(0.72, 0.95, 0.85), seg=4)
    for k in range(48):  # dłuższe włoski
        dv = fib(k, 48)
        tip = c + (dv + Vector((rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), 0.1))).normalized() * 0.28
        sk.cone(d, c + dv * 0.16, tip, 0.013, "AlBody", color=C(0.9, 1.0, 0.95), seg=4)
        if k % 4 == 0:
            sk.lsphere(d, tip, 0.009, "AlGlowTeal", seg=6)
    for s in (-1, 1):  # rumieńce
        sk.lsphere(d, c + Vector((0.15, s * 0.1, 0.0)), 0.04, "AlBody", scale=(0.35, 1.0, 0.7), color=C(1.0, 0.62, 0.7), seg=10)
    for s in (-1, 0, 1):
        base = c + Vector((0.06, s * 0.08, 0.12))
        tip = base + Vector((0.04, s * 0.07, 0.13))
        tube(b, [base, tip], [0.018, 0.014], "AlBody", seg=6, color=C(0.62, 0.9, 0.78))
        for j in (0.35, 0.65):
            torus(d, base.lerp(tip, j), Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)), 0.019, 0.004, "AlBody",
                  nu=12, nv=4, color=C(0.45, 0.78, 0.66))
        friendly_eye(d, tip + Vector((0.01, 0, 0.02)), X, 0.035)
    for k in range(8):  # rzęski
        a = k / 8 * math.tau
        dv = Vector((math.cos(a), math.sin(a), 0))
        base = c + dv * 0.1 - Z * 0.12
        wave = 0.03 * math.sin(t * math.tau * 2 + k * 0.8)
        pts = [base, base + dv * 0.03 - Z * 0.06, base + dv * (0.02 + wave) - Z * 0.11]
        tube(d, pts, [0.009, 0.007, 0.003], "AlBody", seg=5, color=C(0.62, 0.9, 0.78))
    for k in range(3 if steam else 0):  # para, na której się unosi (w grze: cząsteczki)
        sk.lsphere(d, c - Z * (0.26 + 0.13 * k) + Vector((0.02 * k, 0, 0)), 0.06 + 0.03 * k, "PkSteam",
                   scale=(1, 1, 0.8), color=C(0.97, 0.97, 0.98), seg=10)
    return done("Puffmite", b, d)


# ------------------------------------------------------------------ Steamtusk

ST_X = [-1.7, -1.3, -0.75, -0.15, 0.45, 0.95, 1.3, 1.48]
ST_Z = [0.5, 0.74, 0.95, 1.04, 1.01, 0.92, 0.83, 0.78]
ST_W = [0.1, 0.55, 0.86, 0.96, 0.93, 0.8, 0.62, 0.44]
ST_H = [0.08, 0.44, 0.66, 0.74, 0.71, 0.62, 0.5, 0.38]


def _lin(arr, u):
    fi = max(0.0, min(1.0, u)) * (len(arr) - 1)
    i = min(int(fi), len(arr) - 2)
    return arr[i] + (arr[i + 1] - arr[i]) * (fi - i)


def st_surface(u, th, bob=0.0, out=0.0):
    """Punkt na ciele Steamtuska: u = 0 ogon .. 1 paszcza, th = kąt od grzbietu (dodatni w stronę -Y).
    Zwraca (punkt, normalna, kierunek do przodu)."""
    p = Vector((_lin(ST_X, u), 0, _lin(ST_Z, u) + bob))
    fa = Vector((_lin(ST_X, u + 0.01), 0, _lin(ST_Z, u + 0.01)))
    fb = Vector((_lin(ST_X, u - 0.01), 0, _lin(ST_Z, u - 0.01)))
    tan = (fa - fb).normalized()
    side = tan.cross(Z).normalized()
    up = side.cross(tan).normalized()
    w, h = _lin(ST_W, u), _lin(ST_H, u)
    n = (side * math.sin(th) / w + up * math.cos(th) / h).normalized()
    return p + side * math.sin(th) * w + up * math.cos(th) * h + n * out, n, tan


def st_patch(u, th, bob=0.0):
    """Jak st_surface, ale z prawdziwą normalną powierzchni (uwzględnia zwężanie się ciała) i kierunkiem po
    powierzchni w stronę ogona: łuski leżą na ciele, a nie zapadają się w nie tam, gdzie ciało grubieje."""
    p0, n0, _ = st_surface(u, th, bob)
    du = st_surface(u + 0.01, th, bob)[0] - st_surface(u - 0.01, th, bob)[0]
    dt = st_surface(u, th + 0.02, bob)[0] - st_surface(u, th - 0.02, bob)[0]
    n = du.cross(dt).normalized()
    if n.dot(n0) < 0:
        n = -n
    return p0, n, -du.normalized()


def steamtusk(t=0.0, vent=0.2, wave=False, split=False, steam=True):
    """Mini-boss Parujących Źródeł. Niski, szeroki garb pokryty zachodzącymi na siebie łuskami z trawertynu (kremowe,
    z pomarańczowymi i rdzawymi pierścieniami przyrostu i białym obrzeżem jak brzegi tarasów); na łuskach maty
    ciepłolubnych glonów, z dolnych brzegów kapie woda. Spod łusek prześwituje żar i sączy się para. vent 0..1:
    łuski unoszą się, żar i para buchają mocniej (zapowiedź szarży); wave: fala unoszenia od paszczy do ogona
    (oddech, GIF). Sześć krępych nóg z naciekami trawertynu i łuską na kolanie. Z przodu promienista paszcza
    z żarzącym się gardłem i wieńcem ząbków, para dużych dolnych kłów (rzecz znajoma: dzik) i cztery mniejsze,
    czułki z kroplami; pod łuskowym okapem łuk czterech oczu, po bokach dwa małe. Krótki ogon z trzema kolcami."""
    rng = random.Random(7)
    b, d, sc = Builder([]), Builder([]), Builder([])
    legs = []
    cream, orange, rust = (0.92, 0.88, 0.78), (0.86, 0.55, 0.26), (0.62, 0.3, 0.16)
    ivory, skin, lip = (0.96, 0.92, 0.82), (0.27, 0.15, 0.11), (0.5, 0.24, 0.18)
    rim_c = C(0.98, 0.95, 0.88)
    bob = 0.025 * math.sin(t * math.tau * 2)
    spine = [Vector((x, 0, z + bob)) for x, z in zip(ST_X, ST_Z)]
    sk.ellip_tube(b, spine, ST_W, ST_H, "AlBody", color=mottle(skin, (0.42, 0.22, 0.15), 3.0, 0.2), seg=32)

    def scale_col(tint):
        def f(u, v, p):
            xf = (1.0 - math.cos(math.pi * u)) * 0.5
            if xf > 0.9:
                col = rust
            elif xf > 0.78:
                col = orange
            elif math.sin(xf * 34.0) > 0.82:
                col = (0.88, 0.7, 0.48)   # pierścienie przyrostu
            else:
                col = cream
            if pnoise(p * 7.0) > 0.58:
                col = (0.98, 0.96, 0.91)  # biały nalot
            return (col[0] * tint, col[1] * tint, col[2] * tint, 0.0)
        return f

    rows = 14

    def lift_of(r):
        if not wave:
            return vent
        ph = (t - (rows - 1 - r) / rows * 0.5) % 1.0
        return vent * math.sin(math.pi * ph / 0.5) ** 2 if ph < 0.5 else 0.0
    for r in range(rows):
        u = 0.1 + 0.74 * r / 11 if r < 12 else 0.84 + 0.055 * (r - 11)
        w, h = _lin(ST_W, u), _lin(ST_H, u)
        arc = math.tau * math.sqrt((w * w + h * h) * 0.5) * 264.0 / 360.0
        size = 0.55 + 0.45 * math.sin(math.pi * min(1.0, u * 1.08)) if r < 12 else 0.78
        W = 0.62 * size
        n_sc = max(3, round(arc / (W * 0.6)))
        la = lift_of(r)
        for j in range(n_sc):
            f = (j + (0.25 if r % 2 else 0.75)) / n_sc
            th = math.radians(-132.0 + 264.0 * f)
            if r >= 12 and abs(th) < math.radians(48):
                continue   # przód grzbietu kryje łuskowy okap
            anchor, nrm, tdir = st_patch(u, th, bob)
            anchor = anchor + nrm * 0.02
            L = 0.56 * size * rng.uniform(0.92, 1.08)
            lift = (0.025 + 0.12 * la) * size + 0.01 * rng.random()
            cup = 0.03 * size
            tdir = (tdir - nrm * tdir.dot(nrm)).normalized()
            c = anchor + tdir * (L * 0.5)
            tt, ss, nn = plate(sc, c, tdir, nrm, L, W, 0.035 * size, lift, cup, "AlShell", scale_col(rng.uniform(0.93, 1.03)))
            plate_edge(d, c, tt, ss, nn, L, W, lift, cup, 0.008 * size, "AlShell", rim_c, span=58)
            frame_m = Matrix((tt, ss, nn)).transposed()
            # żar pod tylną krawędzią (widać go, gdy łuska się unosi)
            sk.lsphere(d, c + tt * (L * (0.3 + 0.12 * la)) + nn * (lift * 0.4 - 0.01), 1.0, "PkGlowEmber", rot=frame_m,
                       scale=((0.08 + 0.06 * la) * size, W * 0.4, 0.02), seg=10)
            # para sączy się spod brzegu
            if abs(th) < math.radians(115) and rng.random() < 0.1 + 0.45 * la and steam:
                start = c + tt * (L * 0.5) + nn * (lift + 0.01)
                drift = (nn * 0.45 + Z * 1.0 + tt * 0.35).normalized()
                curl = tt.cross(Z).normalized() * (0.05 if j % 2 else -0.05)
                for k in range(6):
                    rr = (0.022 + 0.011 * k) * (0.75 + 0.6 * la)
                    sk.lsphere(d, start + drift * (0.03 + 0.065 * k) * (0.8 + 0.6 * la) + curl * k * k * 0.12, rr, "PkSteam",
                               rot=drift.to_track_quat("Z", "Y").to_matrix(), scale=(1, 1, 1.6), color=C(0.97, 0.97, 0.98), seg=10)
            roll = rng.random()
            if roll < 0.08:  # maty ciepłolubnych glonów (miętowe i pomarańczowe jak w basenach), nieregularne kępki
                col = (0.62, 0.78, 0.66) if roll < 0.045 else (0.9, 0.66, 0.42)
                mp = c + tt * (L * 0.1) + ss * rng.uniform(-0.1, 0.1) * size + nn * (0.035 * size + lift * 0.2)
                for _ in range(4):
                    sk.lsphere(d, mp + tt * rng.uniform(-0.05, 0.05) + ss * rng.uniform(-0.05, 0.05), rng.uniform(0.02, 0.04),
                               "AlBody", rot=frame_m, scale=(1.4, 1.0, 0.2), color=C(*col), seg=8)
            if abs(th) > math.radians(95):  # krople na dolnych brzegach
                dp = c + tt * (L * 0.48) + nn * lift - Z * 0.03
                sk.lsphere(d, dp, 0.017, "PkIce", scale=(1, 1, 1.5), color=C(0.8, 0.92, 1.0), seg=8)
                if rng.random() < 0.3:
                    sk.lsphere(d, dp - Z * rng.uniform(0.12, 0.35), 0.014, "PkIce", scale=(1, 1, 1.6), color=C(0.8, 0.92, 1.0), seg=8)
    # łuskowy okap nad oczami (nachodzi do przodu)
    for a in (-34, 0, 34):
        anchor, nrm, tan = st_surface(0.8, math.radians(a), bob, 0.05)
        fdir = (tan - nrm * tan.dot(nrm)).normalized()
        L, W = 0.52, 0.5
        c = anchor + fdir * (L * 0.5)
        tt, ss, nn = plate(sc, c, fdir, nrm, L, W, 0.04, 0.02, 0.05, "AlShell", scale_col(1.0))
        plate_edge(d, c, tt, ss, nn, L, W, 0.02, 0.05, 0.013, "AlShell", rim_c)
    for a in (-36, -12, 12, 36):  # łuk czterech oczu
        p, nrm, tan = st_surface(0.9, math.radians(a), bob, 0.03)
        glow_eye(d, p, (nrm * 0.35 + X).normalized(), 0.06, "PkGlowOrange")
    for sd in (-1, 1):  # dwa małe oczy po bokach
        p, nrm, tan = st_surface(0.86, math.radians(78) * sd, bob, 0.02)
        glow_eye(d, p, (nrm + X * 0.5).normalized(), 0.035, "PkGlowOrange")
    # sześć krępych nóg z naciekami trawertynu
    for k, ul in enumerate((0.76, 0.5, 0.25)):
        for sd in (-1, 1):
            hip, nh, _ = st_surface(ul, math.radians(108) * sd, bob, -0.1)
            outv = Vector((0, nh.y, 0)).normalized()
            ph = (t + 0.5 * ((k + (sd > 0)) % 2)) % 1.0
            lf = 0.0 if wave else max(0.0, math.sin(ph * math.tau)) * 0.1
            stride = 0.0 if wave else 0.12 * math.cos(ph * math.tau)
            knee = hip + outv * 0.34 + Vector((0.04, 0, -0.08))
            foot = Vector((hip.x + stride, 0, lf)) + outv * (abs(hip.y) + 0.46)
            ankle = foot + Z * 0.24 - outv * 0.03
            if split:  # eksport do gry: każda noga osobno (początek w biodrze), gra rusza nimi
                lg = Builder([])
                legs.append((lg, hip))
                b_, d_, sc_ = b, d, sc
                b = d = sc = lg
            sk.ellip_tube(b, [hip, knee], [0.2, 0.17], [0.2, 0.17], "AlBody", color=C(*skin), seg=14)
            crust = (lambda u, v, p: (*((0.9, 0.85, 0.72) if p.z < 0.3 + 0.06 * pnoise(p * 6.0) else skin), 0.0))
            tube(b, [knee, knee.lerp(ankle, 0.5) + outv * 0.03, ankle], [0.16, 0.14, 0.13], "AlBody", seg=12, color=crust)
            tube(b, [ankle, foot + Z * 0.06], [0.13, 0.15], "AlBody", seg=12, color=C(0.9, 0.85, 0.72))
            sk.lsphere(d, foot + Z * 0.05, 0.2, "AlShell", scale=(1.35, 1.2, 0.4), color=C(*cream), seg=14)
            for k3 in (-1, 0, 1):  # trzy tępe pazury
                td = (outv + X * (0.4 + 0.5 * k3)).normalized()
                sk.cone(d, foot + td * 0.2 + Z * 0.06, foot + td * 0.34 + Z * 0.02, 0.045, "AlShell", color=C(*ivory), seg=8)
            for _ in range(5):  # nacieki na łydce
                a = rng.uniform(0, math.tau)
                p = ankle.lerp(knee, rng.uniform(0.0, 0.4)) + Vector((math.cos(a), math.sin(a), 0)) * 0.14
                sk.lsphere(d, p, rng.uniform(0.03, 0.05), "AlShell", scale=(1, 1, 0.7), color=C(0.95, 0.92, 0.84), seg=8)
            plate(sc, knee + Z * 0.14 + outv * 0.04, outv - Z * 0.4, Z + outv * 0.6, 0.32, 0.3, 0.03, 0.02, 0.04,
                  "AlShell", scale_col(1.0))
            if split:
                b, d, sc = b_, d_, sc_
    # paszcza: warga, ciemne gardło z żarem, wieniec ząbków
    mc = Vector((ST_X[-1] + 0.02, 0, ST_Z[-1] + bob))
    torus(d, mc, Y, Z, X, 0.4, 0.075, "AlBody", nu=32, nv=10, color=C(*lip))
    sk.lsphere(d, mc - X * 0.03, 0.4, "AlBody", scale=(0.22, 1.0, 0.92), color=C(0.07, 0.03, 0.03), seg=20)
    sk.lsphere(d, mc, 0.13, "PkGlowEmber", scale=(0.5, 1, 1), seg=14)
    torus(d, mc + X * 0.05, Y, Z, X, 0.22, 0.013, "PkGlowEmber", nu=28, nv=5)
    for k in range(14):
        a = k / 14 * math.tau
        dv = Vector((0, math.cos(a), math.sin(a)))
        sk.cone(d, mc + X * 0.07 + dv * 0.33, mc + X * 0.15 + dv * 0.2, 0.03, "AlShell", color=C(*ivory), seg=6)

    def tusk_col(u, v, p):
        col = (0.92, 0.8, 0.6) if u < 0.12 else (ivory if int(u * 9) % 2 else (0.88, 0.82, 0.7))
        return (*col, 0.0)
    for sd in (-1, 1):  # para dużych dolnych kłów
        kl = 1.0 if sd > 0 else 0.92
        base = mc + Vector((0.04, 0.27 * sd, -0.2))
        pts = [base, base + Vector((0.3, 0.1 * sd, -0.08)) * kl, base + Vector((0.62, 0.22 * sd, 0.02)) * kl,
               base + Vector((0.8, 0.27 * sd, 0.3)) * kl]
        tube(d, pts, [0.1, 0.085, 0.055, 0.0], "AlShell", seg=12, color=tusk_col)
        for _ in range(4):  # naciek u nasady
            sk.lsphere(d, base + Vector((rng.uniform(-0.02, 0.08), rng.uniform(-0.09, 0.09), rng.uniform(-0.09, 0.09))),
                       rng.uniform(0.03, 0.05), "AlShell", color=C(0.95, 0.92, 0.84), seg=8)
    for a in (60, 120, 0, 180):  # cztery mniejsze kły dookoła
        ar = math.radians(a)
        dv = Vector((0, math.cos(ar), math.sin(ar)))
        base = mc + dv * 0.38 + X * 0.03
        bend = -Z * 0.08 if dv.z > 0.1 else Z * 0.04
        tube(d, [base, base + X * 0.22 + dv * 0.06, base + X * 0.4 + dv * 0.03 + bend], [0.055, 0.04, 0.0], "AlShell",
             seg=10, color=tusk_col)
    for k in range(4):  # czułki pod wargą, z kroplami
        root = mc + Vector((0.06, (k - 1.5) * 0.12, -0.36))
        sw = 0.02 * math.sin(t * math.tau + k)
        pts = [root, root + Vector((0.07, sw, -0.12)), root + Vector((0.1, sw * 2, -0.24))]
        tube(d, pts, [0.024, 0.017, 0.01], "AlBody", seg=6, color=C(0.62, 0.34, 0.28))
        sk.lsphere(d, pts[-1] - Z * 0.02, 0.02, "PkIce", scale=(1, 1, 1.4), color=C(0.8, 0.92, 1.0), seg=8)
    # krótki ogon z trzema kolcami
    tail = [Vector((-1.68, 0, 0.52 + bob)), Vector((-1.88, 0, 0.42 + bob)), Vector((-2.02, 0, 0.36 + bob))]
    tube(b, tail, [0.14, 0.1, 0.06], "AlBody", seg=12, color=C(*skin))
    for dv in (Vector((-1, 0.45, 0.2)), Vector((-1, -0.45, 0.2)), Vector((-1, 0, 0.5))):
        sk.cone(d, tail[-1], tail[-1] + dv.normalized() * 0.2, 0.05, "AlShell", color=C(*cream), seg=8)
    if split:
        return b, d, sc, legs
    objs = done("Steamtusk", b, d)
    scales = al.fin(sc, "SteamtuskScales", 1)
    return objs + ([scales] if scales else [])


# ------------------------------------------------------------------ Rimecat

def rimecat(t=0.0, pose="stalk", s=1.0, armor=0.0, crown=False, split=False):
    """Śnieżny kocur: czworonóg na nogach ze stawami (kolano w przód, pięta w tył, trzy palce z pazurami)
    z przednią parą złożonych ramion z hakami (sześć kończyn), głowa zrośnięta z ciałem pod kostną przyłbicą,
    czworo oczu w dwóch parach (lodowy cyjan, pionowe źrenice, ciemne smugi pod oczami), paszcza z trzech płatów
    otwierana promieniście, świecące wąsy-nici, grzywa z dużych igieł szronu ze świecącymi krawędziami (między nimi
    mniejsze) na płytkach grzbietowych, na bokach igiełki, plamy i pęknięcia szronu na skórze, kryształki na
    stawach, przez przeświecający brzuch widać żebra i organ ciepła z żyłkami (kradną ciepło), ogon w pierścieniach
    z kolcami i kryształowym wachlarzem z błoną (drga przed skokiem), oddech paruje. Matka (crown): korona,
    sopelkowa broda, połamane igły, szron na barkach. pose: stalk (przyczajony), pounce (skok), alert (czujny)."""
    rng = random.Random(21 + int(s * 10))
    parts = []  # split=True (eksport do gry): [(nazwa, budowniczy, punkt obrotu)] - nogi, ramiona, ogon, pancerz
    b, d = Builder([]), Builder([])
    body_c, stripe_c, belly_c, fur_c = (0.62, 0.62, 0.78), (0.4, 0.4, 0.58), (0.8, 0.84, 0.94), (0.8, 0.92, 1.0)
    blade_c = (0.62, 0.82, 1.0)
    hip_h = {"stalk": 0.5, "pounce": 0.85, "alert": 0.78}[pose]
    lift = {"stalk": 0.0, "pounce": 0.55, "alert": 0.0}[pose]
    pitch = {"stalk": 0.05, "pounce": -0.1, "alert": 0.32}[pose]
    stretch = 1.12 if pose == "pounce" else 1.0
    breathe = 0.02 * math.sin(t * math.tau)
    spine = []
    for k in range(7):
        u = k / 6
        x = (-0.95 + 1.9 * u) * stretch
        z = hip_h + 0.08 * math.sin(math.pi * u) + lift + pitch * (u * 1.9) + breathe * u
        spine.append(Vector((x, 0, z)))
    rw = [0.11, 0.26, 0.32, 0.32, 0.3, 0.26, 0.16]
    rh = [0.09, 0.22, 0.27, 0.27, 0.26, 0.23, 0.15]

    def body_col(u, v, p):
        if math.sin(v * math.tau) < -0.35:
            return (*belly_c, 0.0)
        col = stripe_c if math.sin(v * math.tau) > 0.62 + 0.12 * pnoise(p * 3.0) else body_c   # ciemniejsze siodło
        if abs(pnoise(p * 9.0)) < 0.035:
            col = fur_c   # jasne pęknięcia szronu
        return (*col, 0.0)
    sk.ellip_tube(b, spine, rw, rh, "AlBody", color=body_col, seg=28)
    head = spine[-1]
    fwd = (spine[-1] - spine[-2]).normalized()
    side_v = Vector((0, 1, 0))
    up = fwd.cross(side_v).normalized()
    sk.lsphere(d, head + up * 0.1 + fwd * 0.02, 0.22, "AlShell", rot=fwd.to_track_quat("X", "Z").to_matrix(),
               scale=(0.6, 1.0, 0.35), color=C(0.86, 0.88, 0.96), seg=16)   # kostna przyłbica
    for dz, gap, r in ((0.05, 0.13, 0.06), (-0.06, 0.09, 0.045)):   # czworo oczu (dwie pary)
        for sd in (-1, 1):
            glow_eye(d, head + fwd * 0.12 + up * dz + side_v * sd * gap, fwd, r, "PkGlowIce")
    for sd in (-1, 1):   # ciemne smugi pod oczami
        dv = (-up - fwd * 0.35).normalized()
        sk.lsphere(d, head + fwd * 0.1 + side_v * sd * 0.115 - up * 0.13, 0.075, "AlBody",
                   rot=dv.to_track_quat("Z", "Y").to_matrix(), scale=(0.22, 0.22, 1.0), color=C(0.2, 0.18, 0.3), seg=8)
    open_ = 0.75 if pose == "pounce" else 0.15
    mouth = head + fwd * 0.16 - up * 0.14
    sk.lsphere(d, mouth, 0.09, "AlBody", color=C(0.12, 0.08, 0.15), seg=12)
    for k in range(3):   # paszcza z trzech płatów
        a = k / 3 * math.tau - math.pi / 2
        dv = side_v * math.cos(a) + up * math.sin(a)
        base = mouth + dv * 0.07
        tip = base + fwd * 0.2 + dv * (0.05 + 0.16 * open_)
        tube(d, [base, base.lerp(tip, 0.5) + dv * 0.03, tip], [0.07, 0.05, 0.0], "AlShell", seg=8, color=C(0.88, 0.86, 0.94))
    for sd in (-1, 1):   # świecące wąsy-nici
        for j in range(3):
            root = mouth + side_v * sd * 0.08 + up * (0.03 - 0.03 * j)
            wv = 0.02 * math.sin(t * math.tau * 2 + j + sd)
            pts = [root, root + side_v * sd * 0.15 - fwd * 0.08 + up * (0.02 - 0.03 * j),
                   root + side_v * sd * 0.27 - fwd * 0.26 - up * (0.06 + 0.04 * j) + Z * wv]
            tube(d, pts, [0.006, 0.004, 0.002], "PkGlowIce", seg=4)
    # płytki grzbietowe pod grzywą
    for k in range(9):
        u = 0.15 + 0.72 * k / 8
        i = min(int(u * 6), 5)
        p0 = along(spine, u) + up * rh[i] * 0.9
        plate(d, p0, -fwd, up, 0.26, 0.3, 0.025, 0.03, 0.05, "AlShell", C(0.5, 0.5, 0.68))
    # grzywa z igieł szronu: duże ostrza ze świecącymi krawędziami, między nimi mniejsze
    for k in range(22):
        u = 0.12 + 0.82 * k / 21
        p0 = along(spine, u)
        i = min(int(u * 6), 5)
        h = (0.3 + 0.18 * math.sin(math.pi * u)) * (1.25 if crown else 1.0) * rng.uniform(0.82, 1.15)
        broken = crown and k % 5 == 2
        if broken:
            h *= 0.5
        base = p0 + up * rh[i] * 0.85
        tip = base + (up * 1.0 - fwd * 0.75 + side_v * rng.uniform(-0.15, 0.15)).normalized() * h
        tube(d, [base, base.lerp(tip, 0.5), tip], [0.045, 0.03, 0.012 if broken else 0.0], "AlShell", seg=6, color=C(*blade_c))
        tube(d, [base.lerp(tip, 0.2) + fwd * 0.026, base.lerp(tip, 0.85) + fwd * 0.01], [0.007, 0.002], "PkGlowIce", seg=4)
        if broken:
            spikes(d, tip, (tip - base).normalized(), 3, 0.05, 0.012, rng)
        if k < 21:
            uu = u + 0.41 / 21
            q0 = along(spine, uu) + up * rh[min(int(uu * 6), 5)] * 0.85 + side_v * rng.uniform(-0.07, 0.07)
            sk.cone(d, q0, q0 + (up - fwd * 0.6).normalized() * h * 0.45, 0.025, "AlShell", color=C(0.7, 0.86, 1.0), seg=6)
    for sd in (-1, 1):   # świecąca linia boczna: rząd kropek wzdłuż boku (nocą zdradza kocura w zamieci)
        for k in range(9):
            u = 0.22 + 0.62 * k / 8
            i = min(int(u * 6), 5)
            sk.lsphere(d, along(spine, u) + side_v * sd * rw[i] * 0.97 - up * rh[i] * 0.1, 0.018, "PkGlowIce", seg=6)
    for k in range(50):   # igiełki na bokach
        u = 0.15 + 0.75 * ((k * 0.618) % 1.0)
        ang = math.radians(25 + 50 * ((k * 0.381) % 1.0)) * (1 if k % 2 else -1)
        p0 = along(spine, u)
        i = min(int(u * 6), 5)
        sd = Vector((0, math.sin(ang), math.cos(ang)))
        base = p0 + Vector((0, sd.y * rw[i] * 0.95, sd.z * rh[i] * 0.95))
        sk.cone(d, base, base + (sd - fwd * 0.9).normalized() * 0.15, 0.022, "PkIce", color=C(*fur_c), seg=4)
    # przeświecający brzuch: żebra, organ ciepła z żyłkami
    belly_p = spine[3] - up * 0.2
    sk.lsphere(d, belly_p, 0.3, "AlMembrane", scale=(1.4, 0.8, 0.45), color=C(0.92, 0.86, 0.96), seg=18)
    sk.lsphere(d, belly_p, 0.13, "PkGlowOrange", scale=(1.3, 1, 0.8), seg=14)
    for j in range(4):
        x = -0.27 + 0.18 * j
        pts = [belly_p + fwd * x + side_v * sv * 0.2 + up * (0.06 - 0.07 * (1 - sv * sv)) for sv in (-1, -0.5, 0, 0.5, 1)]
        tube(d, pts, [0.012] * 5, "AlBody", seg=5, color=C(0.5, 0.46, 0.62))
    for k in range(6):
        a = k / 6 * math.tau + 0.3
        end = belly_p + fwd * math.cos(a) * 0.36 + side_v * math.sin(a) * 0.19 - up * 0.02
        tube(d, [belly_p + fwd * math.cos(a) * 0.1 + side_v * math.sin(a) * 0.08, belly_p.lerp(end, 0.6) + up * 0.02, end],
             [0.008, 0.005, 0.002], "PkGlowOrange", seg=4)
    # kryształowe grzebienie jak uszy (u matki korona)
    crests = [(-1, 0.8), (1, 0.8)] if not crown else [(-1, 0.85), (-0.5, 1.05), (0, 1.15), (0.5, 1.05), (1, 0.85)]
    for sd, h in crests:
        base = head - fwd * 0.1 + side_v * sd * 0.13 + up * 0.18
        tip = base - fwd * (0.42 * h) + side_v * sd * 0.14 + up * 0.38 * h
        tube(d, [base, base.lerp(tip, 0.5) + up * 0.05, tip], [0.06, 0.04, 0.0], "AlShell", seg=6, color=C(*blade_c))
        tube(d, [base.lerp(tip, 0.15) + up * 0.03, base.lerp(tip, 0.8) + up * 0.012], [0.007, 0.002], "PkGlowIce", seg=4)
    if crown:   # sopelkowa broda i szron na barkach
        for k in range(7):
            root = mouth - up * 0.08 + side_v * (k - 3) * 0.035 - fwd * 0.04 * abs(k - 3)
            sk.cone(d, root, root - Z * (0.1 + 0.09 * (1 - abs(k - 3) / 3.0)), 0.018, "PkIce", color=C(0.8, 0.92, 1.0), seg=6)
        crumbs(d, along(spine, 0.75) + up * 0.22, 0.2, 14, rng, size=0.026)
    # cztery nogi ze stawami (kolano w przód, pięta w tył), trzy palce z pazurami
    for j, x in enumerate((0.35, -0.6)):
        for sd in (-1, 1):
            hip = along(spine, (x / stretch + 0.95) / 1.9) + side_v * sd * 0.2 - up * 0.08
            if split:
                pb = Builder([])
                parts.append(("Leg%d" % len([q for q in parts if q[0].startswith("Leg")]), pb, hip))
                bs, ds = b, d
                b = d = pb
            ph = (t + 0.5 * ((j + (sd > 0)) % 2)) % 1.0
            step = 0.12 * math.cos(ph * math.tau) if pose == "stalk" else 0.0
            raise_ = max(0.0, math.sin(ph * math.tau)) * 0.1 if pose == "stalk" else 0.0
            if pose == "pounce":
                foot = hip - fwd * 0.75 + side_v * sd * 0.12 - Z * 0.35
                knee = hip - fwd * 0.2 - Z * 0.25 + side_v * sd * 0.08
                heel = foot + fwd * 0.18 + Z * 0.15
                fd = -fwd
            else:
                foot = Vector((hip.x + step + 0.05, sd * 0.42, raise_))
                knee = Vector((hip.x + 0.22, sd * 0.36, hip.z * 0.55 + raise_ * 0.5))
                heel = Vector((hip.x - 0.12 + step, sd * 0.42, 0.16 + raise_))
                fd = Vector((1, 0, 0))
            sk.ellip_tube(b, [hip, knee], [0.15, 0.1], [0.15, 0.1], "AlBody", color=C(*body_c), seg=12)
            tube(b, [knee, heel], [0.075, 0.055], "AlBody", seg=10, color=C(*stripe_c))
            tube(b, [heel, foot + Z * 0.03], [0.05, 0.04], "AlBody", seg=8, color=C(*stripe_c))
            sk.lsphere(d, knee, 0.085, "AlShell", color=C(*stripe_c), seg=10)
            spikes(d, knee + (fd + Z).normalized() * 0.07, (fd + Z * 1.2).normalized(), 3, 0.08, 0.015, rng)
            sk.lsphere(d, foot + Z * 0.03, 0.06, "AlShell", scale=(1.3, 1.0, 0.45), color=C(*stripe_c), seg=10)
            for k3 in (-1, 0, 1):
                td = (fd + side_v * k3 * 0.45).normalized()
                tube(d, [foot + Z * 0.03, foot + td * 0.1 + Z * 0.03, foot + td * 0.15 + Z * 0.015], [0.026, 0.02, 0.012],
                     "AlBody", seg=6, color=C(*stripe_c))
                sk.cone(d, foot + td * 0.14 + Z * 0.015, foot + td * 0.2 - Z * 0.015, 0.012, "AlShell", color=C(0.9, 0.92, 0.98), seg=5)
            if split:
                b, d = bs, ds
    # przednia para: złożone ramiona z hakami (w skoku wyrzucone w przód)
    for sd in (-1, 1):
        sh = head - fwd * 0.45 + side_v * sd * 0.24 - up * 0.1
        if split:
            pb = Builder([])
            parts.append(("Arm%d" % (0 if sd < 0 else 1), pb, sh))
            bs, ds = b, d
            b = d = pb
        if pose == "pounce":
            elbow = sh + fwd * 0.45 + side_v * sd * 0.18
            wrist = elbow + fwd * 0.45 + up * 0.05
        elif pose == "alert":
            elbow = sh - up * 0.35 + fwd * 0.15 + side_v * sd * 0.12
            wrist = elbow + up * 0.4 + fwd * 0.12
        else:
            elbow = sh - up * 0.28 + fwd * 0.25 + side_v * sd * 0.14
            wrist = elbow + up * 0.22 + fwd * 0.2
        sk.ellip_tube(b, [sh, elbow], [0.1, 0.08], [0.1, 0.08], "AlBody", color=C(*body_c), seg=10)
        tube(b, [elbow, wrist], [0.07, 0.05], "AlBody", seg=10, color=C(*body_c))
        sk.lsphere(d, elbow, 0.07, "AlShell", color=C(*stripe_c), seg=10)
        spikes(d, elbow - fwd * 0.05, (-fwd + side_v * sd * 0.5 - up * 0.3).normalized(), 3, 0.07, 0.013, rng)
        for k in range(3):
            hd = (fwd + side_v * sd * (k - 1) * 0.3 - up * 0.4).normalized()
            pts = [wrist, wrist + hd * 0.13, wrist + hd * 0.2 - up * 0.08 - fwd * 0.02]
            tube(d, pts, [0.03, 0.02, 0.0], "AlShell", seg=6, color=C(0.9, 0.92, 0.98))
        if split:
            b, d = bs, ds
    # ogon w pierścieniach, z kolcami i kryształowym wachlarzem z błoną
    if split:
        pb = Builder([])
        parts.append(("Tail", pb, spine[0]))
        bs, ds = b, d
        b = d = pb
    tail_up = {"stalk": 0.75, "pounce": 0.15, "alert": 0.45}[pose]
    flick = 0.16 * math.sin(t * math.tau * 3)
    tail = [spine[0] + Vector((-0.24 * i, flick * i / 6, tail_up * (i / 6) ** 1.5)) for i in range(7)]
    tr = [0.09, 0.08, 0.07, 0.06, 0.05, 0.04, 0.03]
    tube(b, tail, tr, "AlBody", seg=10, color=bands(body_c, stripe_c, 8))
    for i in range(1, 6):
        dt = (tail[i + 1] - tail[i - 1]).normalized()
        ex = dt.orthogonal().normalized()
        torus(d, tail[i], ex, dt.cross(ex), dt, tr[i] + 0.004, 0.011, "AlShell", nu=14, nv=5, color=C(*stripe_c))
        tz = (Z - dt * Z.dot(dt)).normalized()
        sk.cone(d, tail[i] + tz * tr[i] * 0.8, tail[i] + tz * (tr[i] + 0.07) - dt * 0.04, 0.02, "PkIce", color=C(*fur_c), seg=5)
    fan_c = tail[-1]
    fdir = (tail[-1] - tail[-2]).normalized()
    spokes = [(fdir + Y * (k - 2) * 0.32 + Z * 0.15).normalized() for k in range(5)]
    for k, dv in enumerate(spokes):
        sk.cone(d, fan_c, fan_c + dv * (0.36 - 0.04 * abs(k - 2)), 0.05, "PkIce", color=C(*fur_c), seg=6)
    for k in range(4):
        a_, b_ = spokes[k], spokes[k + 1]
        d.grid(lambda u, v, a_=a_, b_=b_: fan_c + a_.lerp(b_, v).normalized() * (0.05 + 0.24 * u), 3, 3, "AlFin",
               color=C(0.75, 0.9, 1.0))
    sk.lsphere(d, fan_c, 0.045, "PkGlowIce", seg=8)
    if split:
        b, d = bs, ds
        if armor > 0:
            pb = Builder([])
            parts.append(("Armor", pb, None))
            bs, ds = b, d
            d = pb
    if armor > 0:  # lodowy pancerz matki (faza 3): płyty lodu z kolcami na grzbiecie i bokach, brzuch zakryty
        for k in range(16):
            u = 0.12 + 0.76 * ((k * 0.618) % 1.0)
            p0 = along(spine, u)
            ang = math.radians(-70 + 140 * ((k * 0.41) % 1.0))
            sd = Vector((0, math.sin(ang), math.cos(ang)))
            sk.lsphere(d, p0 + sd * 0.3, 0.28 * armor, "PkIce", rot=sd.to_track_quat("Z", "Y").to_matrix(),
                       scale=(1.25, 0.85, 0.35), color=C(0.7, 0.88, 1.0), seg=10)
            if k % 2 == 0:
                sk.cone(d, p0 + sd * 0.36, p0 + sd * (0.36 + 0.2 * armor) - fwd * 0.06, 0.04, "PkIce", color=C(0.8, 0.94, 1.0), seg=6)
        sk.lsphere(d, belly_p - up * 0.05, 0.36 * armor, "PkIce", scale=(1.5, 0.9, 0.4), color=C(0.7, 0.88, 1.0), seg=12)
    if split:
        if armor > 0:
            d = ds
        return b, d, parts
    objs = done("Rimecat", b, d)
    return place_matrix(objs, Matrix.Diagonal((s, s, s, 1.0)))


# ------------------------------------------------------------------ przedmioty

def thermal_pepper_bush():
    b, d = Builder([]), Builder([])
    for k in range(7):
        a = k / 7 * math.tau
        dv = Vector((math.cos(a), math.sin(a), 0))
        pts = [Vector((0, 0, 0)), dv * 0.15 + Z * 0.25, dv * 0.3 + Z * 0.35]
        tube(b, pts, [0.03, 0.025, 0.015], "AlBody", seg=6, color=C(0.25, 0.4, 0.3))
        for j in range(2):
            p = pts[-1] + dv * 0.04 * j
            pod = [p, p + dv * 0.05 - Z * 0.08, p + dv * 0.02 - Z * 0.18 + Vector((0, 0.03, 0))]
            tube(d, pod, [0.045, 0.04, 0.0], "PkGlowEmber" if j == 0 else "AlShell", seg=8, color=C(0.85, 0.2, 0.08))
    return done("Pepper", b, d)


def thermal_pepper():
    """Zakręcony strąk z prześwitującymi żarzącymi się nasionami."""
    b, d = Builder([]), Builder([])
    pts = [Vector((0.0, 0, 0.32)), Vector((0.05, 0, 0.2)), Vector((0.02, 0.03, 0.08)), Vector((-0.05, 0.02, 0.0))]
    tube(b, pts, [0.07, 0.075, 0.05, 0.0], "AlMembrane", seg=14, color=C(0.95, 0.35, 0.12))
    for k in range(5):
        sk.lsphere(d, along(pts, 0.2 + k * 0.15), 0.025, "PkGlowEmber", seg=8)
    tube(d, [pts[0], pts[0] + Vector((-0.04, 0, 0.08))], [0.015, 0.01], "AlBody", seg=6, color=C(0.25, 0.4, 0.3))
    return done("PepperPod", b, d, (0, 0, 0.05))


def frost_core():
    """Sześciokątny kryształ z płatkiem świecącym w środku."""
    b, d = Builder([]), Builder([])
    tube(b, [Vector((0, 0, 0.0)), Vector((0, 0, 0.2)), Vector((0, 0, 0.42))], [0.13, 0.14, 0.0], "PkIce", seg=6, color=C(0.7, 0.9, 1.0))
    tube(b, [Vector((0, 0, 0.0)), Vector((0, 0, -0.12))], [0.13, 0.0], "PkIce", seg=6, color=C(0.7, 0.9, 1.0))
    for k in range(6):
        a = k / 6 * math.tau
        tube(d, [Vector((0, 0, 0.18)), Vector((math.cos(a) * 0.08, math.sin(a) * 0.08, 0.18))], [0.012, 0.004], "PkGlowIce", seg=4)
    sk.lsphere(d, Vector((0, 0, 0.18)), 0.035, "PkGlowIce", seg=10)
    return done("FrostCore", b, d, (0, 0, 0.14))


def rimecat_pelt():
    """Płat futra z igieł szronu na miękkiej skórze (trofeum)."""
    b, d = Builder([]), Builder([])
    sk.lsphere(b, Vector((0, 0, 0.02)), 1.0, "AlBody", scale=(0.4, 0.28, 0.03), color=C(0.6, 0.62, 0.76), seg=20)
    for k in range(40):
        x = -0.32 + 0.64 * ((k * 0.618) % 1.0)
        y = -0.2 + 0.4 * ((k * 0.381) % 1.0)
        if (x / 0.36) ** 2 + (y / 0.25) ** 2 > 1:
            continue
        base = Vector((x, y, 0.04))
        sk.cone(d, base, base + Vector((-0.08, 0, 0.1)), 0.018, "PkIce", color=C(0.82, 0.92, 1.0), seg=4)
    return done("Pelt", b, d)


def ice_pick():
    """Czekan: trzonek z rdzawego metalu robota (?), ostrze z kryształu, owijka."""
    b, d = Builder([]), Builder([])
    tube(b, [Vector((0, 0, 0)), Vector((0, 0, 0.75))], [0.025, 0.022], "AlShell", seg=8, color=C(0.35, 0.4, 0.45))
    tube(d, [Vector((0, 0, 0.1)), Vector((0, 0, 0.3))], [0.032, 0.032], "AlBody", seg=8, color=C(0.55, 0.2, 0.15))
    tube(d, [Vector((-0.05, 0, 0.75)), Vector((0.12, 0, 0.72)), Vector((0.3, 0, 0.6))], [0.035, 0.025, 0.0], "PkIce", seg=6,
         color=C(0.7, 0.9, 1.0))
    tube(d, [Vector((0.05, 0, 0.75)), Vector((-0.14, 0, 0.78))], [0.03, 0.01], "AlShell", seg=6, color=C(0.35, 0.4, 0.45))
    return done("IcePick", b, d, (0, 0, 0), (0, math.radians(20), 0))


def heater_bulb():
    """Bulwa Heater Blooma (plon do Ember Stew): cebulka ze świecącymi szczelinami."""
    b, d = Builder([]), Builder([])
    lathe(b, [(0.0, 0.0), (0.09, 0.03), (0.15, 0.12), (0.13, 0.22), (0.05, 0.3), (0.0, 0.33)], "AlShell", Matrix(), 16,
          lambda u, v, p: (*((1.0, 0.55, 0.18) if math.sin(v * math.tau * 7) > 0.5 else (0.6, 0.15, 0.08)), 0.0))
    sk.lsphere(d, Vector((0, 0, 0.15)), 0.1, "PkGlowOrange", seg=10)
    return done("Bulb", b, d)


# ------------------------------------------------------------------ arkusze

def snow_ground():
    return al.ground((0.9, 0.93, 0.98), (0.83, 0.87, 0.94), 0.65, 2.0)


def sheet_creatures():
    """Dwa kadry: (a) stwory reżysera (Shardskipper, Gale Piper), (b) pułapka, elita i drobny przyjaciel."""
    groups = [
        ("a", [("Shardskipper", lambda: shardskipper(0.0, tumble=False), 1.6, -0.6),
               ("Shardskipper\nkoziołek", lambda: shardskipper(0.5), 3.0, -0.6),
               ("Gale Piper", lambda: galepiper(0.2, 0.0), 5.0, -0.9),
               ("Gale Piper\nwciąga powietrze", lambda: galepiper(0.0, 1.0, walk=False), 7.2, -0.9)],
         (3.8, -10.5, 2.6), (3.8, 0, 1.0), []),
        ("b", [("Cagefrond\nczeka pod śniegiem", lambda: cagefrond(0.0), 1.8, 0.0),
               ("Cagefrond\nzamknięta", lambda: cagefrond(1.0), 4.6, 0.0),
               ("Driftroller\nw śniegu", lambda: driftroller(True, 0.1), 7.8, -0.5),
               ("Driftroller\nrozbity", lambda: driftroller(False, 0.2), 10.8, -0.5),
               ("Puffmite", lambda: puffmite(0.0), 12.8, -1.0)],
         (6.6, -14.5, 3.2), (6.6, 0, 1.2), [(4.6, -0.6)]),
    ]
    for tag, items, cam, target, extra in groups:
        g = snow_ground()
        al.farmer((0, 0, 0))
        label("Farmer\n1,9 m", (0, -2.4, 0.3), 0.15)
        for text, make, x, yaw in items:
            put(make(), (x, 0, 0), yaw)
            label(text, (x, -2.4, 0.3), 0.15)
        for x, yaw in extra:
            al.farmer((x, 0, 0), yaw)  # farmer w zamkniętej klatce (skala pułapki)
        if tag == "b":  # młoda rozeta obok dorosłej (rozsiewają się przy szlaku)
            put(place_matrix(cagefrond(0.0), Matrix.Diagonal((0.4, 0.4, 0.4, 1.0))), (3.0, 1.1, 0), 0.4)
        for kind in ("day", "night"):
            al.mood(kind)
            shot("peaks_stage1_1%s_creatures_%s.png" % (tag, kind), cam, target, 32, res=(2200, 1000))
        wipe()
        bpy.data.objects.remove(g, do_unlink=True)


def sheet_steamtusk():
    g = al.ground((0.86, 0.8, 0.7), (0.8, 0.72, 0.6), 0.6, 1.0)
    al.farmer((-2.4, -1.4, 0), 0.6)
    label("Farmer", (-2.4, -3.2, 0.25), 0.17)
    put(steamtusk(0.3, 0.12), (0.6, 0.3, 0.0), -0.7)
    label("Steamtusk\nspokojny", (0.6, -3.2, 0.25), 0.17)
    put(steamtusk(0.55, 1.0), (5.4, 0.5, 0.0), -0.45)
    label("Steamtusk przed szarżą\nłuski w górę, żar i para", (5.4, -3.2, 0.25), 0.17)
    put(puffmite(0.3, 2.3), (5.17, 0.72, 0.0), -0.4)   # Puffmite w parze nad grzbietem
    put(puffmite(0.7, 1.4), (-1.0, 1.8, 0.0), -0.4)
    for kind in ("day", "night"):
        al.mood(kind)
        shot("peaks_stage1_2_steamtusk_%s.png" % kind, (3.0, -11.5, 3.4), (2.4, 0, 1.1), 30, res=(2200, 1050))
        shot("peaks_stage1_2b_steamtusk_close_%s.png" % kind, (2.75, -3.35, 1.85), (1.0, -0.2, 0.95), 38, res=(1800, 1100))
    wipe()
    bpy.data.objects.remove(g, do_unlink=True)


def sheet_cats():
    g = snow_ground()
    al.farmer((-1.2, -1.5, 0), 0.3)
    label("Farmer", (-1.2, -3.0, 0.25), 0.17)
    cats = [
        ("Rimecat\nprzyczajony", lambda: rimecat(0.2, "stalk"), 1.6, -0.5),
        ("Rimecat\nskok", lambda: rimecat(0.0, "pounce"), 4.4, -0.5),
        ("Rimecat\nczujny", lambda: rimecat(0.0, "alert"), 7.2, -0.9),
        ("Hoarfrost\nmatka stada", lambda: rimecat(0.3, "stalk", 1.65, 0.0, True), 11.0, -0.8),
        ("Hoarfrost\nlodowy pancerz", lambda: rimecat(0.0, "stalk", 1.65, 1.0, True), 15.8, -0.8),
    ]
    for text, make, x, yaw in cats:
        put(make(), (x, 0, 0), yaw)
        label(text, (x, -3.0, 0.25), 0.17)
    for kind in ("day", "night"):
        al.mood(kind)
        shot("peaks_stage1_3_rimecats_%s.png" % kind, (8.0, -20.5, 4.2), (8.0, 0, 1.2), 30, res=(2400, 1000))
    wipe()
    bpy.data.objects.remove(g, do_unlink=True)


def sheet_items():
    g = snow_ground()
    rows = [
        ("Thermal Pepper\n(dziki krzak)", thermal_pepper_bush, 0.0),
        ("Thermal Pepper", thermal_pepper, 1.0),
        ("Heater Bloom\nbulwa", heater_bulb, 1.9),
        ("Frost Core", frost_core, 2.8),
        ("Ice Pick", ice_pick, 3.7),
        ("Rimecat Pelt", rimecat_pelt, 4.8),
    ]
    for text, make, x in rows:
        put(make(), (x, 0, 0), -0.4)
        label(text, (x, -0.9, 0.17), 0.09)
    for kind in ("day", "night"):
        al.mood(kind)
        shot("peaks_stage1_4_items_%s.png" % kind, (2.4, -6.6, 1.9), (2.4, 0, 0.25), 34, res=(1800, 900))
    wipe()
    bpy.data.objects.remove(g, do_unlink=True)


GIFS = {
    # nazwa: (budowniczy t -> obiekty, droga na pętlę (t -> x), kamera, cel, ogniskowa)
    # koziołek przesuwa stwora o 0,94 kolca; cofamy go o tyle, ile przesuwa się podłoże (zostaje w kadrze, pętla bez skoku)
    "shard": (lambda t: place_matrix(shardskipper(t), Matrix.Translation((-SH_L * math.sqrt(8.0 / 9.0) * smooth01(t), 0, 0))),
              lambda t: SH_L * math.sqrt(8.0 / 9.0) * smooth01(t), (1.6, -2.0, 1.0), (0.2, 0, 0.3), 46),
    "piper": (None, lambda t: 0.0, (4.4, -5.4, 2.4), (1.2, 0, 1.4), 36),
    "cat": (None, lambda t: 0.0, (3.4, -5.2, 1.8), (0.6, 0, 0.7), 36),
    "tusk": (None, lambda t: 0.0, (3.6, -5.8, 2.5), (0.1, 0, 0.95), 32),
}


def piper_frame(t):
    """Wciąga (błona rośnie, rury świecą), dmucha (podmuch), wraca."""
    if t < 0.55:
        inf = smooth01(t / 0.55)
        return galepiper(t, inf, walk=False)
    objs = galepiper(t, max(0.0, 1.0 - (t - 0.55) / 0.15), walk=False)
    if t < 0.85:
        objs += gust(None, smooth01((t - 0.55) / 0.3))
    return objs


def cat_frame(t):
    """Przyczajony, ogon drga, skok w przód, lądowanie."""
    if t < 0.5:
        objs = rimecat(t * 2, "stalk")
        return objs
    if t < 0.75:
        u = (t - 0.5) / 0.25
        objs = rimecat(0.0, "pounce")
        return place_matrix(objs, Matrix.Translation((2.0 * u, 0, 0.5 * math.sin(math.pi * u))))
    u = (t - 0.75) / 0.25
    objs = rimecat(0.0, "alert")
    return place_matrix(objs, Matrix.Translation((2.0 - 2.0 * smooth01(u), 0, 0)))


def tusk_frame(t):
    """Oddech: fala unoszenia łusek od paszczy do ogona, spod łusek bucha żar i para."""
    return steamtusk(t, 1.0, wave=True)


def sheet_gifs():
    al.mood("day")
    try:
        scene.eevee.taa_render_samples = 8 if FAST else 24
    except Exception:
        pass
    n = 12 if FAST else 24
    os.makedirs(FRAMES_DIR, exist_ok=True)
    ffmpeg = shutil.which("ffmpeg")
    for name, (make, dist, cam, target, lens) in GIFS.items():
        if ONLY and name not in ONLY:
            continue
        maker = make or {"piper": piper_frame, "cat": cat_frame, "tusk": tusk_frame}[name]
        total = dist(1.0)
        period = 1.0 if total <= 0.0 else total / max(1, round(total / 1.0))
        colors = ((0.86, 0.8, 0.7), (0.8, 0.72, 0.6)) if name == "tusk" else ((0.9, 0.93, 0.98), (0.83, 0.87, 0.94))
        g = al.ground(*colors, 0.65, squares=2.0 / period)
        for k in range(n):
            t = k / n
            put(maker(t), (0, 0, 0))
            g.location.x = -(dist(t) % period) if total > 0 else 0.0
            shot(os.path.join(FRAMES_DIR, "%s_%03d.png" % (name, k)), cam, target, lens, res=(720, 480))
            wipe()
        bpy.data.objects.remove(g, do_unlink=True)
        out = os.path.join(SKETCH_DIR, "peaks_stage1_6_%s.gif" % name)
        if ffmpeg:
            subprocess.run([ffmpeg, "-y", "-loglevel", "error", "-framerate", str(n // 2), "-i",
                            os.path.join(FRAMES_DIR, name + "_%03d.png"),
                            "-vf", "split[s0][s1];[s0]palettegen=max_colors=160[p];[s1][p]paletteuse=dither=bayer:bayer_scale=4", out],
                           check=False)
            print("gif", out)


def main():
    al.setup()
    if "creatures" in SHEETS:
        sheet_creatures()
    if "steamtusk" in SHEETS:
        sheet_steamtusk()
    if "cats" in SHEETS:
        sheet_cats()
    if "items" in SHEETS:
        sheet_items()
    if "gifs" in SHEETS:
        sheet_gifs()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "art", "source", "peaks_stage1_sketch.blend"))


if __name__ == "__main__":
    main()
