"""Szkice planu rozgrywki etapu 2 Mroźnych Szczytów „Zamieć i Lawina” (docs/Mrozne_Szczyty_etap2.md): nowe stwory,
Prism Warden (mini-boss Doliny Kryształowych Golemów), Avalanche Matron (boss), przedmioty i kadry miejsc.
Do akceptacji, nie modele do gry. Zasady wyglądu postaci v2 (docs/Postacie_plan.md).

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/peaks_stage2_sketch.py -- [arkusze...]
Arkusze: creatures, warden, matron, items, places (bez argumentów wszystkie). SKETCH_FAST=1 = szybki podgląd.
Wynik: art/source/sketches/peaks_stage2_*.png, źródło art/source/peaks_stage2_sketch.blend.
Korzysta z tools/blender/peaks_stage1_sketch.py (materiały, łuski, kryształki) i alien_sketch.py (scena, oczy).

Stwory (przód = +X):
  Frostskater     - trójnóg-ślizgacz żeglujący z wiatrem: trójpłatowy pancerz, żagiel z błony na kryształowych
                    drzewcach, oczy na słupkach, trzy nogi z płozami; na lodzie sunie pętlami i tnie płozą, na śniegu
                    brnie niezdarnie,
  Echoveil        - wirnik z zamieci: trzy wygięte skrzydła z błony wokół piasty ze spiralnym „uchem”;
                    przychodzi tylko w zamieci i odtwarza dźwięki (kroki, strzały), żeby wywabić na cienki lód,
  Avalanche pup   - młode Matrony z wielkim pługiem na głowie (faza 3 walki),
  Prism Warden    - geoda na czterech kryształowych słupach z koroną pryzmatów; kule się od niej odbijają, chyba
                    że dźwięczy (po uderzeniu w ziemię albo gdy zadźwięczą kryształowe drzewa obok),
  Avalanche Matron- boss: niski, szeroki sześcionóg z pługiem na głowie, na grzbiecie czapa ubitego śniegu z głazami
                    w koszu z wici (rzuca nimi), pod szczęką worek-miech (ryk budzi lawinę), młode pod brzuchem.
"""
import bpy, math, os, sys, random
from mathutils import Vector, Matrix
from mathutils.noise import noise as pnoise

sys.path.insert(0, os.path.dirname(__file__))
import peaks_stage1_sketch as ps  # noqa: E402  (scena, materiały, łuski, kryształki; main nie rusza)

al, sk, fp = ps.al, ps.sk, ps.fp
Builder, tube, lathe, C, torus, along, bands = ps.Builder, ps.tube, ps.lathe, ps.C, ps.torus, ps.along, ps.bands
glow_eye, done, put, label, shot, wipe = ps.glow_eye, ps.done, ps.put, ps.label, ps.shot, ps.wipe
plate, plate_edge, crumbs, spikes, basis = ps.plate, ps.plate_edge, ps.crumbs, ps.spikes, ps.basis
smooth01, place_matrix = ps.smooth01, ps.place_matrix
X, Y, Z = al.X, al.Y, al.Z
FAST, SKETCH_DIR = al.FAST, al.SKETCH_DIR
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ALL = ["creatures", "warden", "matron", "items", "places"]
SHEETS = [a for a in ARGV if a in ALL] or ALL
scene = bpy.context.scene

ps._translucent("PkCrystal", 0.5, 0.04)
al.add("PkRock", fp.plain("PkRock", (1, 1, 1), 0.9))
al.add("PkGlowRose", fp.glow("PkGlowRose", (1.0, 0.6, 0.75), (1.0, 0.45, 0.65), 4.5, 4.5))
al.add("PkGlowGold", fp.glow("PkGlowGold", (1.0, 0.82, 0.45), (1.0, 0.75, 0.3), 5.0, 5.0))

ROSE, GOLD, ROCK = (1.0, 0.72, 0.82), (1.0, 0.86, 0.55), (0.36, 0.36, 0.4)


def rock_deform(seed, amp=0.18, freq=1.6):
    return lambda p, u, v: p * (1.0 + amp * pnoise(p * freq + Vector((seed, seed * 0.7, 0))))


# ------------------------------------------------------------------ Frostskater

def frostskater(pose="glide", t=0.0, split=False):
    """Trójnóg-ślizgacz, który żegluje po lodzie z wiatrem. Pancerz: trzy płaty z grzbietami biegnącymi do nóg,
    w plamach szronu; na grzbiecie żagiel z przeświecającej błony na trzech kryształowych drzewcach (łapie wiatr,
    świecące żyłki), z przodu trzy pary oczu na krótkich słupkach. Nogi trzyczłonowe z kolcami w stawach, kolano
    wysoko, na końcach długie wygięte kryształowe płozy ze świecącym ostrzem. pose: glide, slash (przednia noga w górze)."""
    rng = random.Random(31)
    b, d = Builder([]), Builder([])
    b0, d0, sb = b, d, Builder([])  # split: żagiel osobno (łopocze w grze)
    shell, dark, frost = (0.36, 0.46, 0.6), (0.16, 0.2, 0.3), (0.82, 0.9, 1.0)
    c = Vector((0, 0, 0.6 + 0.04 * math.sin(t * math.tau)))

    def tri(p, u, v):
        a = math.atan2(p.y, p.x)
        k = 1.0 + 0.24 * math.cos(3 * a)
        ridge = 0.12 * max(0.0, math.cos(3 * a)) ** 4
        return Vector((p.x * k, p.y * k, p.z * (1.0 + ridge * 3.0)))

    def shell_col(u, v, p):
        q = p - c
        col = shell if pnoise(p * 3.0) < 0.2 else (0.44, 0.54, 0.68)
        if q.z < -0.05:
            col = dark
        if abs(pnoise(p * 7.0)) < 0.035:
            col = frost
        return (*col, 0.0)
    sk.lsphere(b, c, 0.62, "AlBody", scale=(1.0, 1.0, 0.36), seg=40, deform=tri, color=shell_col)
    for k in range(3):  # grzbiety płatów: rząd płytek do nogi
        a = k / 3 * math.tau
        dv = Vector((math.cos(a), math.sin(a), 0))
        for j in range(4):
            p0 = c + dv * (0.18 + 0.15 * j) + Z * (0.2 - 0.03 * j)
            plate(d, p0, dv, (Z * 2.0 + dv).normalized(), 0.18, 0.16, 0.02, 0.03, 0.02, "AlShell", C(0.5, 0.6, 0.74))
    # żagiel na trzech drzewcach
    if split:
        b, d = sb, sb
    mast = c + Z * 0.22
    spars = [mast + Vector((-0.15, 0, 1.45)), mast + Vector((-0.55, 0.35, 1.0)), mast + Vector((-0.55, -0.35, 1.0))]
    for sp in spars:
        tube(b, [mast, mast.lerp(sp, 0.5), sp], [0.04, 0.03, 0.012], "PkIce", seg=6, color=C(0.75, 0.9, 1.0))
        sk.lsphere(d, sp, 0.035, "PkGlowIce", seg=8)
    for a_, b_ in ((spars[0], spars[1]), (spars[0], spars[2])):
        def sail(u, v, a_=a_, b_=b_):
            p = mast.lerp(a_, u).lerp(mast.lerp(b_, u), v)
            belly = 0.12 * math.sin(math.pi * v) * math.sin(math.pi * u)
            return p + Vector((0.6 * belly, 0, 0))
        d.grid(sail, 8, 6, "AlFin", color=lambda u, v, p: (*((0.75, 0.65, 1.0) if v < 0.08 or v > 0.92 else (0.7, 0.85, 1.0)), 0.0))
        for j in range(4):  # świecące żyłki żagla
            uu = 0.2 + 0.2 * j
            tube(d, [sail(uu, vv) for vv in (0.05, 0.35, 0.65, 0.95)], [0.006] * 4, "PkGlowViolet", seg=4)
    b, d = b0, d0
    # trzy pary oczu na słupkach z przodu
    for k in range(3):
        y = (k - 1) * 0.16
        base = c + Vector((0.6, y, 0.12))
        for sd in (-1, 1):
            tip = base + Vector((0.12, sd * 0.05, 0.14 + 0.04 * (1 - abs(k - 1))))
            tube(b, [base, tip], [0.03, 0.022], "AlBody", seg=6, color=C(*dark))
            glow_eye(d, tip + Vector((0.025, 0, 0.01)), X, 0.035, "PkGlowViolet")
    # nogi
    for k in range(3):
        a = k / 3 * math.tau
        dv = Vector((math.cos(a), math.sin(a), 0))
        side = Vector((-dv.y, dv.x, 0))
        lift = 0.55 if (pose == "slash" and k == 0) else 0.0
        hip = c + dv * 0.62
        knee = c + dv * 1.0 + Z * (0.7 + lift * 0.5)
        ankle = c + dv * 1.45 + Z * (0.05 + lift * 0.7)
        foot = c + dv * 1.6 + Z * (-0.58 + lift)
        tube(b, [hip, hip.lerp(knee, 0.5) + Z * 0.06, knee], [0.11, 0.095, 0.08], "AlShell", seg=12, color=bands(shell, dark, 5))
        tube(b, [knee, ankle], [0.075, 0.06], "AlShell", seg=10, color=bands(dark, shell, 4))
        tube(b, [ankle, foot + Z * 0.06], [0.055, 0.045], "AlShell", seg=10, color=C(*dark))
        for jn in (knee, ankle):
            sk.lsphere(d, jn, 0.09, "AlShell", color=C(*dark), seg=10)
            spikes(d, jn + Z * 0.04, (Z + dv * 0.5).normalized(), 3, 0.1, 0.018, rng, color=C(*frost))
        blade = [foot + side * (0.55 * s) + Z * (0.14 * s * s) - dv * 0.08 * s * s for s in (-1.0, -0.6, -0.2, 0.2, 0.6, 1.0)]
        tube(d, blade, [0.0, 0.07, 0.085, 0.085, 0.07, 0.0], "PkIce", seg=6, color=C(0.78, 0.94, 1.0))
        tube(d, [p - Z * 0.05 for p in blade[1:5]], [0.012, 0.014, 0.014, 0.012], "PkGlowIce", seg=4)
        if pose == "glide":  # pył lodu spod płozy
            for j in range(5):
                q = foot - dv * (0.25 + 0.2 * j) + side * rng.uniform(-0.4, 0.4) + Z * (0.05 * j)
                sk.lsphere(d, q, 0.03 + 0.01 * j, "PkSnow", seg=6)
    for k in range(3):  # świecące linie szronu pod spodem
        a = k / 3 * math.tau + math.pi / 3
        dv = Vector((math.cos(a), math.sin(a), 0))
        tube(d, [c - Z * 0.2 + dv * 0.1, c - Z * 0.16 + dv * 0.55], [0.014, 0.008], "PkGlowIce", seg=4)
    crumbs(d, c + Z * 0.15, 0.45, 12, rng, size=0.025)
    if split:
        return b, d, sb
    return done("Frostskater", b, d)


# ------------------------------------------------------------------ Echoveil

def echoveil(pose="listen", spin=0.0, split=False):
    """Wirnik z zamieci (jak obce nasiono-śmigiełko, ok. 3,5 m): trzy długie, wygięte skrzydła z przeświecającej błony,
    każde z lodowym żebrem na przedniej krawędzi, falbanką z tyłu, świecącymi żyłkami i oczkiem na końcu; kręcą się
    wokół piasty ze spiralnym „uchem” i głębokim świecącym jądrem, z dołu zwisają szerokie wstęgi błony. Unosi się
    w zamieci, tarczą do ofiary. pose: listen (skrzydła lekko wygięte w czaszę jak ucho), wrap (skrzydła zawinięte
    ku przodowi, zamykają się wokół gracza)."""
    b, d = Builder([]), Builder([])
    b0, d0, rb = b, d, Builder([])  # split: wirnik (oś Z, środek w początku układu) i wstęgi osobno
    c = Vector((0, 0, 0.0 if split else 2.2))
    tilt = Matrix() if split else Matrix.Rotation(math.radians(62), 3, "Y")  # oś tarczy (lokalne Z) patrzy w przód (+X)

    def T(q):
        return c + tilt @ q
    curl = 1.35 if pose == "wrap" else 0.32
    L = 1.75
    for k in range(3):
        a0 = k / 3 * math.tau + spin
        dv = Vector((math.cos(a0), math.sin(a0), 0))
        side = Vector((-dv.y, dv.x, 0))

        def wing_pt(u, v, dv=dv, side=side):
            r = 0.22 + L * u * (1.0 - 0.25 * (curl - 0.32))
            sweep = side * (0.4 * u * u)                       # skrzydło wygięte do tyłu względem obrotu
            cup = Z * (curl * u ** 1.6)                        # czasza / zawinięcie ku przodowi
            w = 0.46 * math.sin(math.pi * min(1.0, 0.15 + 0.85 * u)) * (1.0 - 0.35 * u)
            return T(dv * r + sweep + cup + side * (-(v - 0.15) * w) + Z * (0.06 * math.sin(math.pi * v)))
        d.grid(wing_pt, 14, 4, "AlFin", color=lambda u, v, p: (*((0.82, 0.7, 1.0) if v > 0.85 else (0.7, 0.85, 1.0)), 0.0))
        tube(b, [wing_pt(uu, 0.0) for uu in (0.0, 0.2, 0.4, 0.6, 0.8, 1.0)], [0.075, 0.065, 0.055, 0.045, 0.032, 0.012], "PkIce",
             seg=6, color=C(0.78, 0.92, 1.0))
        for vv in (0.3, 0.55, 0.8):  # żyłki
            tube(d, [wing_pt(uu, vv) for uu in (0.08, 0.35, 0.65, 0.95)], [0.009, 0.008, 0.006, 0.004], "PkGlowViolet", seg=4)
        for j in range(7):  # falbanka tylnej krawędzi
            sk.lsphere(d, wing_pt(0.15 + 0.13 * j, 1.0), 0.04, "AlFin", color=C(0.82, 0.72, 1.0), seg=6)
        for j in range(4):  # lodowe kolce na żebrze
            q = wing_pt(0.2 + 0.2 * j, 0.0)
            sk.cone(d, q, q + (q - T(Vector())).normalized() * 0.08 + tilt @ Z * 0.1, 0.022, "PkIce", color=C(0.86, 0.96, 1.0), seg=5)
        glow_eye(d, wing_pt(1.0, 0.12), tilt @ Z, 0.055, "PkGlowViolet")
    # piasta: spiralne ucho wystające ku przodowi i jądro
    sk.lsphere(b, T(Vector()), 0.26, "AlMembrane", color=C(0.6, 0.55, 0.9), seg=16)
    for k in range(20):
        s_ = k / 19
        a = s_ * math.tau * 1.8
        r = 0.3 * (1 - s_ * 0.85)
        sk.lsphere(b, T(Vector((math.cos(a) * r, math.sin(a) * r, 0.12 + 0.3 * s_))), 0.09 * (1 - s_ * 0.6), "AlShell",
                   color=C(0.64, 0.6, 0.84), seg=10)
    sk.lsphere(d, T(Vector((0, 0, 0.18))), 0.13, "PkGlowViolet", seg=14)
    for k in range(6):  # czułki-wąsy na tyle piasty
        a = k / 6 * math.tau
        q0 = T(Vector((math.cos(a) * 0.18, math.sin(a) * 0.18, -0.2)))
        q1 = T(Vector((math.cos(a) * 0.4, math.sin(a) * 0.4, -0.7)))
        tube(d, [q0, q0.lerp(q1, 0.5) + Z * 0.05, q1], [0.02, 0.014, 0.006], "AlShell", seg=5, color=C(0.62, 0.58, 0.85))
        sk.lsphere(d, q1, 0.025, "PkGlowViolet", seg=6)
    if split:
        b, d = rb, rb
    for k in range(3):  # szerokie wstęgi pod piastą (w świecie, wiszą w dół i łopoczą)
        root = c - Z * 0.22 + Y * ((k - 1) * 0.16)

        def ribbon(u, v, root=root, k=k):
            sway = 0.22 * math.sin(u * 4.5 + k * 1.7)
            return root + Vector((-1.25 * u + 0.1 * math.sin(u * 6 + k), (v - 0.5) * 0.26 * (1 - 0.6 * u) + sway, -0.75 * u + 0.15 * math.sin(u * 5 + k)))
        d.grid(ribbon, 12, 2, "AlFin", color=lambda u, v, p: (*((0.8, 0.72, 1.0) if u > 0.85 else (0.8, 0.86, 1.0)), 0.0))
        sk.lsphere(d, ribbon(1.0, 0.5), 0.03, "PkGlowViolet", seg=6)
    if split:
        return b0, d0, rb
    return done("Echoveil", b, d)


# ------------------------------------------------------------------ Prism Warden i dolina

def prism_warden(ring=0.0, asleep=False, s=1.0):
    """Geoda na czterech wysokich kryształowych słupach: szaro-fioletowa skorupa w warstwach, rozłupana szeroką
    szczeliną przez grzbiet i przód, z której wyrasta gąszcz różowo-złotych kryształów ze świecącymi rdzeniami;
    z przodu pozioma szpara z jasnym światłem (oko), na grzbiecie korona pięciu dużych pryzmatów.
    ring 0..1: dźwięczy (fale rezonansu, kryształy jaśnieją: wtedy wrażliwy). asleep: śpiący golem z kręgu."""
    rng = random.Random(41)
    b, d = Builder([]), Builder([])
    c = Vector((0, 0, 1.65 if not asleep else 0.8)) * s
    lit = not asleep

    def shell_col(u, v, p):
        q = (p - c) / s
        band = math.sin(q.z * 9.0 + pnoise(p * 1.5) * 2.0)
        col = (0.6, 0.56, 0.64) if band > 0 else (0.5, 0.47, 0.56)
        if pnoise(p * 4.0) > 0.45:
            col = (0.75, 0.62, 0.7)  # kryształowy nalot
        if abs(q.y) < 0.28 and q.z > -0.2:
            col = (0.2, 0.17, 0.22)  # szczelina
        return (*col, 0.0)
    sk.lsphere(b, c, 1.15 * s, "PkRock", scale=(1.3, 1.0, 0.92), seg=32, deform=rock_deform(3.0, 0.14, 1.3), color=shell_col)
    # gąszcz kryształów w szczelinie (grzbiet i przód)
    for k in range(46):
        x = rng.uniform(-0.9, 1.25)
        dv = Vector((0.35 * x + rng.uniform(-0.2, 0.2), rng.uniform(-0.35, 0.35), 1.0)).normalized()
        if x > 0.9:
            dv = Vector((1.0, rng.uniform(-0.3, 0.3), rng.uniform(-0.1, 0.6))).normalized()
        base = c + Vector((x, rng.uniform(-0.18, 0.18), 0.55 + 0.35 * (1 - x * x / 1.6))) * s
        if x > 0.9:
            base = c + Vector((1.25, rng.uniform(-0.22, 0.22), rng.uniform(-0.2, 0.45))) * s
        ln = rng.uniform(0.4, 1.0) * s * (0.8 if asleep else 1.0)
        col = ROSE if k % 2 else GOLD
        tube(d, [base, base + dv * ln * 0.6, base + dv * ln], [0.12 * s, 0.1 * s, 0.0], "PkCrystal", seg=6, color=C(*col))
        if lit and k % 2 == 0:
            tube(d, [base + dv * 0.05, base + dv * ln * 0.75], [0.035 * s, 0.0], "PkGlowRose" if k % 4 else "PkGlowGold", seg=4)
    # oko: szpara z jasnym wnętrzem
    sk.lsphere(d, c + Vector((1.25, 0, -0.35)) * s, 0.55 * s, "AlBody", scale=(0.22, 1.0, 0.18), color=C(0.06, 0.05, 0.07), seg=16)
    if lit:
        sk.lsphere(d, c + Vector((1.31, 0, -0.35)) * s, 0.4 * s, "PkGlowGold", scale=(0.14, 1.0, 0.11), seg=14)
    # korona pryzmatów
    for k in range(5):
        a = (k - 2) * 0.34
        root = c + Vector((-0.35, math.sin(a) * 0.5, 0.75)) * s
        tip = root + Vector((-0.75, math.sin(a) * 0.65, 1.9 + 0.5 * (1 - abs(k - 2) / 2))) * s * (0.6 if asleep else 1.0)
        tube(b, [root, root.lerp(tip, 0.6), tip], [0.24 * s, 0.19 * s, 0.0], "PkCrystal", seg=6, color=C(*(ROSE if k % 2 else GOLD)))
        if lit:
            tube(d, [root.lerp(tip, 0.1), root.lerp(tip, 0.88)], [0.035 * s, 0.0], "PkGlowRose" if k % 2 else "PkGlowGold", seg=4)
    # cztery wysokie słupy
    for k in range(4):
        sx, sy = (1 if k < 2 else -1), (1 if k % 2 else -1)
        top = c + Vector((0.6 * sx, 0.6 * sy, -0.7)) * s
        foot = Vector((0.85 * sx, 0.95 * sy, 0.0)) * s
        if asleep:
            foot = top + Vector((0.5 * sx, 0.35 * sy, -0.6)) * s
        tube(b, [top, top.lerp(foot, 0.5), foot + Z * 0.2 * s], [0.28 * s, 0.25 * s, 0.28 * s], "PkCrystal", seg=6,
             color=C(*(GOLD if k % 2 else ROSE)))
        if lit:
            tube(d, [top - Z * 0.2 * s, foot + Z * 0.4 * s], [0.04 * s, 0.03 * s], "PkGlowGold" if k % 2 else "PkGlowRose", seg=4)
        sk.lsphere(d, foot + Z * 0.15 * s, 0.36 * s, "PkRock", scale=(1.2, 1.2, 0.6), seg=12, deform=rock_deform(k, 0.2), color=C(*ROCK))
        sk.lsphere(d, top, 0.34 * s, "PkRock", seg=12, deform=rock_deform(k + 5, 0.2), color=C(0.46, 0.43, 0.5))
    if ring > 0.0:
        for k in range(3):
            r = (1.8 + 0.7 * k) * s * (0.8 + 0.2 * ring)
            torus(d, c - Z * 0.4 * s, X, Y, Z, r, 0.025 * s, "PkGlowRose" if k % 2 else "PkGlowGold", nu=56, nv=5)
        for k in range(12):  # drgający pył kryształowy
            a = rng.uniform(0, math.tau)
            p = c + Vector((math.cos(a) * 1.6, math.sin(a) * 1.3, rng.uniform(-0.5, 1.2))) * s
            sk.lsphere(d, p, 0.03 * s, "PkGlowGold", seg=6)
    if asleep:
        for k in range(36):
            a = rng.uniform(0, math.tau)
            p = c + Vector((math.cos(a) * 1.3, math.sin(a) * 1.05, rng.uniform(-0.5, 0.6))) * s
            sk.cone(d, p, p + Vector((math.cos(a) * 0.2, math.sin(a) * 0.2, 0.28)) * s, 0.028 * s, "PkCrystal", color=C(*ROSE), seg=5)
    return done("Warden" if not asleep else "Golem", b, d)


def songglass_tree(h=5.0, seed=1):
    """Śpiewające drzewo Doliny: pień ze skręconych sześciokątnych słupów, gęste gałęzie z kryształowymi odłamkami,
    korona zwisających kryształowych dzwonków (rurki różnej długości, świecące końce), u nasady kryształowa trawa."""
    rng = random.Random(seed)
    b, d = Builder([]), Builder([])
    for k in range(4):
        a = k / 4 * math.tau
        pts = [Vector((math.cos(a + z * 0.3) * 0.28 * (1 - z / h * 0.55), math.sin(a + z * 0.3) * 0.28 * (1 - z / h * 0.55), z))
               for z in [h * i / 8 for i in range(9)]]
        tube(b, pts, [0.26 * (1 - i / 9 * 0.65) for i in range(9)], "PkCrystal", seg=6, color=C(*(ROSE if k % 2 else GOLD)))
    tube(d, [Vector((0, 0, 0.2)), Vector((0, 0, h * 0.95))], [0.06, 0.02], "PkGlowRose", seg=5)
    for k in range(16):
        z = h * (0.35 + 0.6 * k / 15)
        a = k * 2.4 + rng.uniform(-0.3, 0.3)
        dv = Vector((math.cos(a), math.sin(a), 0.45 + 0.3 * rng.random())).normalized()
        base = Vector((0, 0, z))
        ln = rng.uniform(1.2, 2.2) * (1.25 - k / 16 * 0.6)
        tip = base + dv * ln
        tube(b, [base, base.lerp(tip, 0.6), tip], [0.1, 0.07, 0.0], "PkCrystal", seg=6, color=C(*(GOLD if k % 2 else ROSE)))
        for j in range(3):  # odłamki na gałęzi
            q = base.lerp(tip, 0.3 + 0.2 * j)
            out = (dv + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0.8))).normalized()
            sk.cone(d, q, q + out * rng.uniform(0.25, 0.5), 0.05, "PkCrystal", color=C(*(ROSE if j % 2 else GOLD)), seg=5)
        for j in range(5):  # dzwonki
            q = base.lerp(tip, 0.25 + 0.16 * j)
            ll = rng.uniform(0.3, 0.75)
            tube(d, [q, q - Z * 0.06], [0.004, 0.004], "PkIce", seg=4)
            tube(d, [q - Z * 0.06, q - Z * (0.06 + ll)], [0.03, 0.024], "PkCrystal", seg=6, color=C(*(ROSE if j % 2 else GOLD)))
            sk.lsphere(d, q - Z * (0.06 + ll), 0.025, "PkGlowRose" if j % 2 else "PkGlowGold", seg=6)
    for k in range(36):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0.35, 1.8)
        p = Vector((math.cos(a) * r, math.sin(a) * r, 0))
        sk.cone(d, p, p + Vector((rng.uniform(-0.1, 0.1), rng.uniform(-0.1, 0.1), rng.uniform(0.15, 0.45))), 0.035, "PkCrystal",
                color=C(*(ROSE if k % 2 else GOLD)), seg=5)
    return done("Songglass", b, d)


# ------------------------------------------------------------------ Avalanche Matron

def matron_pup(s=1.0, t=0.0):
    """Młode Matrony (ok. 1,5 m): okrągłe, z małą tarczą-muszlą na głowie, gniazdkiem oczu pod nią, sześcioma
    krótkimi nóżkami w wachlarzach palców i kępką śniegu na grzbiecie."""
    rng = random.Random(51)
    b, d = Builder([]), Builder([])
    skin, dorsal, belly = (0.38, 0.47, 0.62), (0.28, 0.34, 0.48), (0.64, 0.7, 0.82)
    spine = [Vector((x, 0, 0.42 + 0.08 * math.sin(math.pi * (x + 0.6) / 1.3))) * s for x in (-0.6, -0.3, 0.05, 0.4, 0.62)]
    sk.ellip_tube(b, spine, [0.12 * s, 0.4 * s, 0.46 * s, 0.38 * s, 0.22 * s], [0.1 * s, 0.32 * s, 0.36 * s, 0.3 * s, 0.2 * s],
                  "AlBody", color=lambda u, v, p: (*(belly if math.sin(v * math.tau) < -0.3 else dorsal if math.sin(v * math.tau) > 0.6 else skin), 0.0),
                  seg=22)
    head = spine[-1]

    def shield(u, v):
        top = 1.0 - 0.3 * u * u
        vv = v * top
        fan = math.atan2(u * 2.0, vv + 0.35)
        return head + Vector((0.12 + 0.12 * u * u + 0.1 * vv * vv + 0.02 * abs(math.sin(fan * 6.5)), u * 0.5 * (1 - 0.2 * vv), -0.02 + 0.55 * vv)) * s
    b.grid(lambda u, v: shield(u * 2 - 1, v), 14, 6, "AlShell",
           color=lambda u, v, p: (*((0.74, 0.7, 0.64) if abs(math.sin(math.atan2((u * 2 - 1) * 2, v + 0.35) * 6.5)) < 0.25 else (0.92, 0.9, 0.85)), 0.0))
    b.grid(lambda u, v: shield(u * 2 - 1, v) - X * 0.06 * s, 14, 6, "AlShell", color=C(0.7, 0.68, 0.62), flip=True)
    for sd in (-1, 1):
        for k, (uu, vv) in enumerate(((0.16, 0.16), (0.32, 0.12), (0.26, 0.3))):
            glow_eye(d, shield(sd * uu, vv) + X * 0.02 * s, X, (0.035 - 0.006 * k) * s, "AlGlowAmber")
    sk.lsphere(d, head + Vector((0.2, 0, -0.2)) * s, 0.2 * s, "AlMembrane", scale=(1.0, 1.3, 0.8), color=C(0.62, 0.8, 0.9), seg=12)
    for k, u in enumerate((0.75, 0.5, 0.25)):
        for sd in (-1, 1):
            p0 = along(spine, u)
            hip = p0 + Vector((0, sd * 0.32, -0.1)) * s
            elbow = hip + Vector((0.05, sd * 0.28, 0.16)) * s
            foot = Vector((hip.x + 0.06 * (1 - k) * s, sd * 0.85 * s, 0.0))
            tube(b, [hip, elbow, foot + Z * 0.06 * s], [0.12 * s, 0.1 * s, 0.07 * s], "AlBody", seg=8, color=bands(skin, dorsal, 3))
            for j in range(3):
                a = math.atan2(sd, 0.0) + (j - 1) * 0.5
                dv = Vector((math.cos(a), math.sin(a), 0))
                tube(d, [foot + Z * 0.05 * s, foot + dv * 0.22 * s + Z * 0.02 * s], [0.04 * s, 0.015 * s], "AlBody", seg=6, color=C(*dorsal))
    for k in range(7):
        p = spine[1].lerp(spine[3], k / 6) + Z * 0.3 * s
        sk.lsphere(d, p + Vector((0, rng.uniform(-0.15, 0.15), 0)) * s, rng.uniform(0.14, 0.2) * s, "PkSnow", scale=(1.4, 1, 0.55), seg=10)
    for k in range(5):
        p = spine[1].lerp(spine[3], k / 4) + Vector((0, (k % 2 * 2 - 1) * 0.3, 0.15)) * s
        sk.cone(d, p, p - Z * 0.15 * s, 0.025 * s, "PkIce", color=C(0.82, 0.94, 1.0), seg=5)
    return done("Pup", b, d)


def avalanche_matron(pose="idle", t=0.0, split=False):
    """Boss: niski, szeroki sześcionóg (ok. 8 m). Łupkowoniebieska skóra w smugach szronu, rzędy płyt na bokach, jaśniejszy
    brzuch z turkusowymi porami. Na grzbiecie czapa ubitego śniegu z soplami na krawędzi, z głazami i bryłami lodu
    w koszu z sękatych wici (łapią głaz i miotają nim przez grzbiet). Z przodu wielka kostna tarcza-pług (wklęsła jak
    lemiesz, w bruzdach, z wyszczerbioną krawędzią), u jej dołu dwa rzędy bursztynowych oczu; pod tarczą pozioma paszcza
    z grzebieniem lodowych zębów, pod szczęką worek-miech z turkusowymi żyłkami (nadyma się przed rykiem, który budzi
    lawinę). Nogi trzyczłonowe z płytami, stopy jak wachlarze palców spiętych błoną (rakiety śnieżne).
    pose: idle, roar (głowa w górę, miech nadęty, paszcza otwarta), throw (wić z głazem uniesiona nad grzbietem)."""
    rng = random.Random(61)
    b, d = Builder([]), Builder([])
    b0, d0 = b, d
    mb, hb, sb, tb = Builder([]), Builder([]), Builder([]), Builder([])  # split: czapa, głowa, miech, wić z głazem
    root, sac = Vector(), Vector()
    skin, dorsal, belly, frost = (0.36, 0.45, 0.6), (0.26, 0.32, 0.45), (0.62, 0.68, 0.8), (0.86, 0.92, 1.0)
    tendril = (0.2, 0.2, 0.34)
    head_up = 0.55 if pose == "roar" else 0.0
    xs = [-3.8, -2.7, -1.3, 0.0, 1.3, 2.5, 3.2]
    zs = [1.0, 1.5, 1.85, 1.95, 1.85, 1.7, 1.55 + head_up]
    rw = [0.35, 1.6, 2.15, 2.25, 2.1, 1.65, 1.1]
    rh = [0.25, 0.85, 1.1, 1.15, 1.1, 0.9, 0.72]
    spine = [Vector((x, 0, z)) for x, z in zip(xs, zs)]

    def skin_col(u, v, p):
        sv = math.sin(v * math.tau)
        if sv < -0.35:
            return (*belly, 0.0)
        col = dorsal if sv > 0.55 else skin
        if abs(pnoise(Vector((p.x * 0.6, p.y * 2.5, p.z * 2.5)))) < 0.045:
            col = frost  # smugi szronu wzdłuż ciała
        return (*col, 0.0)
    sk.ellip_tube(b, spine, rw, rh, "AlBody", color=skin_col, seg=40)
    # dwa rzędy płyt na bokach
    for row in range(2):
        for k in range(8):
            u = 0.2 + 0.075 * k + 0.035 * row
            p0 = along(spine, u)
            i = min(int(u * 6), 5)
            for sd in (-1, 1):
                ang = 0.25 + 0.5 * row
                n = Vector((0, sd * math.cos(ang), math.sin(ang) * (1 if row == 0 else -0.2))).normalized()
                c0 = p0 + Vector((0, sd * rw[i] * (0.97 - 0.1 * row), rh[i] * (0.3 - 0.55 * row)))
                plate(d, c0, Vector((-1, 0, -0.3)), n, 0.8, 0.65, 0.07, 0.1, 0.06, "AlShell",
                      C(*((0.44, 0.52, 0.66) if (k + row) % 2 else (0.38, 0.46, 0.6))))
    for k in range(14):  # turkusowe pory na brzuchu
        u = 0.22 + 0.04 * k
        p0 = along(spine, u)
        i = min(int(u * 6), 5)
        for sd in (-1, 1):
            sk.lsphere(d, p0 + Vector((0, sd * rw[i] * 0.45, -rh[i] * 0.93)), 0.06, "AlGlowTeal", seg=6)
    # frędzle z igieł szronu wzdłuż boków
    for k in range(60):
        u = 0.18 + 0.64 * k / 59
        p0 = along(spine, u)
        i = min(int(u * 6), 5)
        for sd in (-1, 1):
            if (k + (sd > 0)) % 2:
                continue
            base = p0 + Vector((0, sd * rw[i] * 0.9, -rh[i] * 0.55))
            sk.cone(d, base, base + Vector((-0.1, sd * 0.12, -0.42)), 0.045, "PkIce", color=C(*frost), seg=5)
    if split:
        b, d = mb, mb
    # czapa ubitego śniegu: spłaszczone, zbite bryły, sople na krawędzi
    for k in range(30):
        u = rng.uniform(0.2, 0.76)
        p0 = along(spine, u) + Z * 0.95
        q = p0 + Vector((rng.uniform(-0.6, 0.6), rng.uniform(-1.3, 1.3), rng.uniform(0.0, 0.7)))
        sk.lsphere(b, q, rng.uniform(0.7, 1.15), "PkSnow", scale=(1.5, 1.15, 0.5), seg=14, deform=rock_deform(k, 0.16, 1.6),
                   color=lambda u_, v_, p: (*((0.92, 0.94, 1.0) if pnoise(p * 1.4) > -0.1 else (0.78, 0.83, 0.93)), 0.0))
    for k in range(22):
        u = 0.22 + 0.52 * k / 21
        p0 = along(spine, u)
        i = min(int(u * 6), 5)
        for sd in (-1, 1):
            top = p0 + Vector((rng.uniform(-0.2, 0.2), sd * rw[i] * 0.78, rh[i] * 0.72))
            sk.cone(d, top, top - Z * rng.uniform(0.25, 0.6) + Y * sd * 0.05, 0.06, "PkIce", color=C(0.8, 0.93, 1.0), seg=5)
    for k in range(7):
        u = 0.26 + 0.07 * k
        q = along(spine, u) + Vector((rng.uniform(-0.3, 0.3), rng.uniform(-1.1, 1.1), 2.05 + rng.uniform(0.0, 0.5)))
        if k % 2:
            sk.lsphere(d, q, rng.uniform(0.45, 0.7), "PkRock", seg=14, deform=rock_deform(k, 0.25), color=C(*ROCK))
            sk.lsphere(d, q + Z * 0.35, 0.4, "PkSnow", scale=(1.2, 1.0, 0.35), seg=10)
        else:
            sk.lsphere(d, q, rng.uniform(0.45, 0.65), "PkIce", seg=12, deform=rock_deform(k, 0.22), color=C(0.7, 0.88, 1.0))
    # kosz z wici: nieregularne, sękate wici z boków, wplecione w czapę, z turkusowymi końcówkami
    for k in range(5):
        u = 0.24 + 0.11 * k + rng.uniform(-0.03, 0.03)
        p0 = along(spine, u)
        i = min(int(u * 6), 5)
        for sd in (-1, 1):
            pts = []
            reach = rng.uniform(0.75, 1.0)
            for j in range(7):
                a = math.pi * 0.5 * reach * j / 6
                wob = Vector((0.18 * math.sin(j * 1.7 + k + sd), 0, 0.1 * math.sin(j * 2.3 + k)))
                pts.append(p0 + Vector((0, sd * (rw[i] * 1.02 - math.sin(a) * rw[i] * 0.75),
                                        rh[i] * 0.3 + (1 - math.cos(a)) * 0.2 + math.sin(a) * 1.9)) + wob)
            radii = [0.13, 0.11, 0.1, 0.12, 0.09, 0.07, 0.04]  # sęki
            tube(d, pts, radii, "AlBody", seg=8, color=C(*tendril))
            for j in (2, 4):
                sk.lsphere(d, pts[j], radii[j] * 1.5, "AlBody", color=C(0.26, 0.26, 0.4), seg=8)
            sk.lsphere(d, pts[-1], 0.06, "AlGlowTeal", seg=8)
    if split:
        b, d = tb, tb
    if pose == "throw" or split:  # jedna wić z głazem wysoko nad grzbietem
        root = along(spine, 0.45) + Vector((0, 0.9, 1.4))
        pts = [root, root + Vector((-0.5, 0.3, 1.5)), root + Vector((0.2, 0.15, 3.1)), root + Vector((1.4, 0.0, 3.9))]
        tube(d, pts, [0.2, 0.16, 0.12, 0.09], "AlBody", seg=10, color=C(*tendril))
        for j in range(1, 3):
            sk.lsphere(d, pts[j], 0.2, "AlBody", color=C(0.26, 0.26, 0.4), seg=8)
        sk.lsphere(d, pts[-1] + Vector((0.35, 0, 0.35)), 0.8, "PkRock", seg=16, deform=rock_deform(9, 0.25), color=C(*ROCK))
        sk.lsphere(d, pts[-1] + Vector((0.35, 0, 0.85)), 0.5, "PkSnow", scale=(1.2, 1.0, 0.4), seg=10)
        for j in range(4):
            a = j / 4 * math.tau
            tube(d, [pts[-1], pts[-1] + Vector((0.35 + math.cos(a) * 0.6, math.sin(a) * 0.6, 0.35 + math.cos(a) * 0.35))],
                 [0.07, 0.03], "AlBody", seg=6, color=C(*tendril))
    if split:
        b, d = hb, hb
    # głowa
    head = spine[-1]
    fwd = (spine[-1] - spine[-2]).normalized()
    up = Z - fwd * Z.dot(fwd)
    up.normalize()
    side = up.cross(fwd).normalized()

    def shield(u, v):  # u -1..1 w poprzek, v 0..1 w górę; wachlarz jak muszla przegrzebka, wklęsły jak lemiesz
        top = 1.0 - 0.32 * u * u
        vv = v * top
        y = u * 2.05 * (1.0 - 0.2 * vv)
        fan = math.atan2(u * 2.0, vv + 0.35)
        ridge = 0.07 * abs(math.sin(fan * 6.5))
        fw = 0.85 + 0.42 * u * u + 0.4 * vv * vv + ridge + 0.05 * pnoise(Vector((u * 3, v * 3, 1)))
        return head + fwd * fw + up * (-0.05 + 2.15 * vv) + side * y
    bone = (0.86, 0.8, 0.68)

    def shield_col(u, v, p):
        uu = u * 2 - 1
        fan = math.atan2(uu * 2.0, v + 0.35)
        rib = abs(math.sin(fan * 6.5))
        shade = 0.72 + 0.28 * v  # ciemniej u nasady, jaśniej przy krawędzi
        col = tuple(c * shade for c in bone)
        if rib < 0.35:
            col = (0.5 * shade + 0.05, 0.44 * shade + 0.04, 0.38 * shade + 0.03)  # bruzdy żeber
        if v > 0.88:
            col = (0.95, 0.93, 0.88)
        if pnoise(p * 2.5) > 0.55:
            col = (0.78, 0.84, 0.92)  # nalot szronu
        return (*col, 0.0)
    b.grid(lambda u, v: shield(u * 2 - 1, v), 26, 12, "AlShell", color=shield_col)
    b.grid(lambda u, v: shield(u * 2 - 1, v) - fwd * 0.24, 26, 12, "AlShell", color=C(0.66, 0.64, 0.6), flip=True)
    rim = [shield(-1.0, v) for v in (0.0, 0.5)] + [shield(u, 1.0) for u in (-1.0, -0.75, -0.5, -0.25, 0.0, 0.25, 0.5, 0.75, 1.0)] + \
          [shield(1.0, v) for v in (0.5, 0.0)]
    tube(b, [q - fwd * 0.12 for q in rim], [0.14] * len(rim), "AlShell", seg=8, color=C(0.86, 0.84, 0.78))
    for sd in (-1, 1):  # kły w dolnych rogach tarczy, ryją śnieg
        q0 = shield(sd * 0.95, 0.05)
        pts = [q0, q0 + fwd * 0.35 - up * 0.45 + side * sd * 0.1, q0 + fwd * 0.75 - up * 0.65 + side * sd * 0.05]
        tube(b, pts, [0.2, 0.13, 0.0], "AlShell", seg=10, color=C(0.88, 0.85, 0.78))
    for k in range(19):  # wyszczerbiona górna krawędź: odpryski i lodowe szpikulce
        u = -0.95 + 1.9 * k / 18
        q = shield(u, 1.0)
        if k % 3 == 1:
            sk.cone(d, q, q + up * rng.uniform(0.2, 0.45) + fwd * 0.15, 0.07, "PkIce", color=C(0.82, 0.94, 1.0), seg=5)
        else:
            sk.cone(d, q, q + up * rng.uniform(0.08, 0.2) + fwd * 0.1, 0.09, "AlShell", color=C(*bone), seg=5)
    crumbs(d, shield(0.0, 1.0) + up * 0.3, 1.3, 16, rng, size=0.07)
    for sd in (-1, 1):  # gniazda oczu: nieregularny łuk ciemnych zagłębień u dołu tarczy
        for k, (uu, vv, rr) in enumerate(((0.16, 0.2, 0.11), (0.3, 0.14, 0.085), (0.42, 0.24, 0.07), (0.27, 0.32, 0.06),
                                          (0.55, 0.16, 0.06))):
            q = shield(sd * uu, vv)
            n = (fwd + side * sd * uu * 0.5).normalized()
            sk.lsphere(d, q + n * 0.02, rr * 2.1, "AlBody", scale=(0.6, 1.1, 0.9), color=C(0.2, 0.12, 0.1), seg=10)
            sk.lsphere(d, q + n * 0.0, rr * 2.6, "AlShell", scale=(0.3, 1.2, 1.0), color=C(0.55, 0.48, 0.4), seg=10)  # wał kostny
            glow_eye(d, q + n * 0.06, n, rr, "AlGlowAmber")
    mouth = head + fwd * 0.95 - up * 0.38
    open_ = 0.5 if pose == "roar" else 0.08
    sk.lsphere(d, mouth, 0.62, "AlBody", scale=(0.32, 2.2, 0.25 + open_), color=C(0.08, 0.05, 0.08), seg=18)
    for k in range(17):  # grzebień lodowych zębów
        y = (k - 8) / 8 * 1.15
        for sd in (-1, 1):
            base = mouth + side * y + up * sd * (0.13 + open_ * 0.6)
            sk.cone(d, base, base - up * sd * 0.28 + fwd * 0.06, 0.045, "PkIce", color=C(0.88, 0.95, 1.0), seg=5)
    if split:
        b, d = sb, sb
    bel = 0.62 + (0.48 if pose == "roar" else 0.0)
    sac = head + fwd * 0.35 - up * (1.0 + bel * 0.35)
    sk.lsphere(d, sac, bel, "AlMembrane", scale=(1.0, 1.35, 0.85), color=C(0.62, 0.8, 0.9), seg=22)
    for k in range(5):  # kilka żyłek, nie klatka
        a = k / 5 * math.tau + 0.3
        pts = [sac + Vector((math.cos(a) * math.sin(th) * bel * 1.01, math.sin(a) * math.sin(th) * bel * 1.36,
                             math.cos(th) * bel * 0.86)) for th in (0.6, 1.2, 1.8, 2.4)]
        tube(d, pts, [0.012, 0.014, 0.012, 0.008], "AlGlowTeal", seg=4)
    b, d = b0, d0
    # sześć nóg: łokieć w górę, trzy człony z płytami, stopa-wachlarz palców z błoną
    for k, u in enumerate((0.78, 0.55, 0.32)):
        for sd in (-1, 1):
            p0 = along(spine, u)
            i = min(int(u * 6), 5)
            hip = p0 + Vector((0, sd * rw[i] * 0.85, -rh[i] * 0.3))
            elbow = hip + Vector((0.2 * (1 - k), sd * 1.05, 0.4))
            foot = Vector((hip.x + 0.35 * (1 - k), sd * (rw[i] + 1.9), 0.0))
            wrist = foot + Vector((0, -sd * 0.15, 0.6))
            sk.ellip_tube(b, [hip, hip.lerp(elbow, 0.5) + Z * 0.08, elbow], [0.6, 0.55, 0.45], [0.6, 0.55, 0.45], "AlBody",
                          color=bands(skin, dorsal, 6), seg=16)
            tube(b, [elbow, elbow.lerp(wrist, 0.5) + Vector((0, sd * 0.12, 0)), wrist], [0.42, 0.33, 0.24], "AlBody", seg=12,
                 color=bands(dorsal, skin, 5))
            tube(b, [wrist, foot + Z * 0.12], [0.24, 0.2], "AlBody", seg=10, color=C(*dorsal))
            n_up = (Z + Y * sd * 0.5).normalized()
            plate(d, hip.lerp(elbow, 0.5) + n_up * 0.5, Vector((0, sd, 0.3)), n_up, 0.95, 0.7, 0.08, 0.12, 0.08, "AlShell",
                  C(0.44, 0.52, 0.66))
            sk.lsphere(d, elbow, 0.5, "AlShell", color=C(0.46, 0.54, 0.68), seg=12)
            spikes(d, elbow + Z * 0.32, Z + Y * sd * 0.4, 4, 0.35, 0.05, rng, color=C(*frost))
            sk.lsphere(d, wrist, 0.27, "AlShell", color=C(0.46, 0.54, 0.68), seg=10)
            toes = []
            for j in range(5):  # wachlarz palców
                a = math.atan2(sd, 0.0) + (j - 2) * 0.42 + (0.2 if k == 0 else -0.2 if k == 2 else 0.0)
                dv = Vector((math.cos(a), math.sin(a), 0))
                tip = foot + dv * rng.uniform(1.0, 1.25) + Z * 0.06
                tube(b, [foot + Z * 0.12, foot + dv * 0.5 + Z * 0.1, tip], [0.15, 0.11, 0.05], "AlBody", seg=8, color=C(*dorsal))
                sk.cone(d, tip, tip + dv * 0.22 - Z * 0.05, 0.05, "PkIce", color=C(0.85, 0.95, 1.0), seg=5)
                toes.append((dv, tip))
            for j in range(4):  # błona między palcami
                (d0, t0), (d1, t1) = toes[j], toes[j + 1]

                def web(uu, vv, d0=d0, d1=d1, t0=t0, t1=t1):
                    a_ = (foot + Z * 0.1).lerp(t0, uu)
                    b_ = (foot + Z * 0.1).lerp(t1, uu)
                    return a_.lerp(b_, vv) + Z * (0.02 - 0.04 * math.sin(math.pi * vv) * uu)
                d.grid(web, 5, 3, "AlMembrane", color=C(0.66, 0.74, 0.86))
    tail = [spine[0] + Vector((-0.55 * i, 0, -0.28 * i)) for i in range(4)]
    tube(b, tail, [0.32, 0.24, 0.15, 0.05], "AlBody", seg=10, color=C(*dorsal))
    for j in range(4):
        q = tail[0].lerp(tail[-1], j / 4) + Z * (0.25 - 0.06 * j)
        sk.cone(d, q, q + Vector((-0.2, 0, 0.35 - 0.06 * j)), 0.07, "PkIce", color=C(0.8, 0.93, 1.0), seg=5)
    if split:
        return b, d, {"mantle": mb, "head": hb, "sac": sb, "throw": tb, "head_pivot": head, "sac_pivot": sac,
                      "throw_pivot": root}
    return done("Matron", b, d)


# ------------------------------------------------------------------ przedmioty

def resonance_harp():
    """Rezonansowa Harfa (projekt od Prism Wardena, stoi w bazie, ok. 1,5 m): kamienny cokół w kryształowym nalocie,
    z niego dwa wygięte kryształowe ramiona jak lira, spięte u góry poprzeczką z korony pryzmatów; między nimi siedem
    świecących strun różnej długości, na cokole mniejsze kryształki, wokół drgające pierścienie (gdy gra)."""
    rng = random.Random(5)
    b, d = Builder([]), Builder([])
    sk.lsphere(b, Vector((0, 0, 0.14)), 0.42, "PkRock", scale=(1.25, 0.85, 0.45), seg=16, deform=rock_deform(2, 0.15),
               color=lambda u, v, p: (*((0.75, 0.62, 0.7) if pnoise(p * 4) > 0.35 else ROCK), 0.0))
    arms = []
    for sd in (-1, 1):
        pts = [Vector((0, sd * (0.22 + 0.2 * math.sin(math.pi * k / 8) - 0.06 * k / 8), 0.3 + 1.05 * k / 8)) for k in range(9)]
        tube(b, pts, [0.07 - 0.03 * k / 8 for k in range(9)], "PkCrystal", seg=6, color=C(*(ROSE if sd < 0 else GOLD)))
        tube(d, [q + X * 0.0 for q in pts[1:8]], [0.016] * 7, "PkGlowRose" if sd < 0 else "PkGlowGold", seg=4)
        arms.append(pts)
    bar = [arms[0][-1].lerp(arms[1][-1], k / 6) + Z * 0.08 * math.sin(math.pi * k / 6) for k in range(7)]
    tube(b, bar, [0.05] * 7, "PkCrystal", seg=6, color=C(*GOLD))
    for k in range(5):  # korona pryzmatów na poprzeczce
        q = bar[k + 1]
        sk.cone(d, q, q + Vector((0, (k - 2) * 0.03, 0.18 + 0.08 * (2 - abs(k - 2)))), 0.035, "PkCrystal",
                color=C(*(ROSE if k % 2 else GOLD)), seg=6)
    for k in range(7):  # struny
        y = -0.24 + 0.48 * k / 6
        top = Vector((0, y, along(bar, (y + 0.24) / 0.48).z - 0.04))
        tube(d, [Vector((0, y, 0.34)), top], [0.007, 0.007], "PkGlowRose" if k % 2 else "PkGlowGold", seg=4)
        sk.lsphere(d, Vector((0, y, 0.34)), 0.02, "PkCrystal", color=C(*GOLD), seg=6)
    for k in range(12):  # kryształki na cokole
        a = rng.uniform(0, math.tau)
        q = Vector((math.cos(a) * 0.42, math.sin(a) * 0.3, 0.2 + rng.uniform(0, 0.08)))
        sk.cone(d, q, q + Vector((math.cos(a) * 0.08, math.sin(a) * 0.08, rng.uniform(0.1, 0.22))), 0.025, "PkCrystal",
                color=C(*(ROSE if k % 2 else GOLD)), seg=5)
    for k in range(2):
        torus(d, Vector((0, 0, 0.75 + 0.35 * k)), X, Y, Z, 0.55 + 0.15 * k, 0.006, "PkGlowRose" if k else "PkGlowGold", nu=40, nv=4)
    return done("Harp", b, d)


def snowglass(stage):
    """Snowglass Lily (nasiona, które rosną w śniegu, ok. 0,6 m): kiełek w kopczyku śniegu ze szronową obwódką,
    rozeta płaskich, przeświecających kryształowych liści z jaśniejszym grzbietem, kwiat z sześciu płatków
    z różowymi żyłkami i świecącym złotym środkiem; wokół drobne igły szronu."""
    rng = random.Random(9 + stage)
    b, d = Builder([]), Builder([])
    sk.lsphere(b, Vector((0, 0, 0)), 0.34, "PkSnow", scale=(1.2, 1.2, 0.4), seg=16, deform=rock_deform(stage, 0.1, 2.0))
    for k in range(10):
        a = rng.uniform(0, math.tau)
        q = Vector((math.cos(a) * 0.3, math.sin(a) * 0.3, 0.06))
        sk.cone(d, q, q + Vector((math.cos(a) * 0.04, math.sin(a) * 0.04, 0.07)), 0.012, "PkIce", color=C(0.85, 0.95, 1.0), seg=4)
    n = (2, 6, 8)[stage]
    ln = (0.14, 0.32, 0.42)[stage]
    for k in range(n):
        a = k / n * math.tau + rng.uniform(-0.15, 0.15)
        dv = Vector((math.cos(a), math.sin(a), 0))
        sd = Vector((-dv.y, dv.x, 0))
        rise = 1.6 if stage == 0 else 0.7

        def leaf(u, v, dv=dv, sd=sd, rise=rise):
            w = 0.07 * math.sin(math.pi * u ** 0.8) * (ln / 0.32)
            return Vector((0, 0, 0.1)) + dv * (ln * u) + Z * (ln * rise * u - 0.12 * u * u * (stage > 0)) + sd * (v - 0.5) * 2 * w \
                + Z * 0.02 * abs(v - 0.5)
        b.grid(leaf, 8, 2, "PkCrystal", color=lambda u, v, p: (*((0.86, 1.0, 0.96) if abs(v - 0.5) < 0.2 else (0.7, 0.93, 0.9)), 0.0))
        if stage > 0:
            tube(d, [leaf(uu, 0.5) + Z * 0.008 for uu in (0.05, 0.5, 0.95)], [0.006, 0.005, 0.002], "PkGlowIce", seg=4)
    if stage == 2:
        top = Vector((0, 0, 0.62))
        tube(b, [Vector((0, 0, 0.08)), Vector((0.02, 0, 0.35)), top], [0.022, 0.018, 0.014], "PkCrystal", seg=6,
             color=C(0.75, 0.95, 0.9))
        for k in range(6):
            a = k / 6 * math.tau

            def pet(u, v, a=a):
                w = 0.09 * math.sin(math.pi * u ** 0.7)
                dv = Vector((math.cos(a), math.sin(a), 0))
                return top + dv * (0.22 * u) + Z * (0.16 * u - 0.07 * u * u) + Vector((-dv.y, dv.x, 0)) * (v - 0.5) * 2 * w
            d.grid(pet, 8, 2, "PkCrystal", color=lambda u, v, p: (*((1.0, 0.88, 0.93) if u > 0.7 else ROSE), 0.0))
            tube(d, [pet(uu, 0.5) + Z * 0.006 for uu in (0.1, 0.5, 0.9)], [0.005, 0.004, 0.002], "PkGlowRose", seg=4)
        for k in range(7):  # pręciki
            a = k / 7 * math.tau
            q = top + Vector((math.cos(a) * 0.05, math.sin(a) * 0.05, 0.08))
            tube(d, [top + Z * 0.02, q], [0.005, 0.004], "PkCrystal", seg=4, color=C(*GOLD))
            sk.lsphere(d, q, 0.012, "PkGlowGold", seg=6)
        sk.lsphere(d, top + Z * 0.03, 0.045, "PkGlowGold", seg=10)
    return done("Snowglass%d" % stage, b, d)


def matron_crest():
    """Trofeum (w bazie, ok. 0,9 m): odłamany wachlarz tarczy Matrony z żebrami muszli i wyszczerbioną krawędzią,
    osadzony w bryle lodu na kamiennym cokole, w gnieździe oka słaby bursztynowy żar."""
    rng = random.Random(13)
    b, d = Builder([]), Builder([])
    sk.lsphere(b, Vector((0, 0, 0.1)), 0.34, "PkRock", scale=(1.3, 1.0, 0.4), seg=14, deform=rock_deform(4, 0.15), color=C(*ROCK))
    sk.lsphere(b, Vector((0, 0, 0.28)), 0.24, "PkIce", scale=(1.3, 0.9, 0.6), seg=12, deform=rock_deform(6, 0.2), color=C(0.7, 0.88, 1.0))

    def frag(u, v):  # u -1..1, v 0..1
        top = 1.0 - 0.3 * u * u - 0.25 * max(0.0, u) * (1 + math.sin(u * 9))  # wyłamany prawy górny róg
        vv = v * top
        fan = math.atan2(u * 2.0, vv + 0.35)
        return Vector((0.1 * u * u + 0.08 * vv * vv + 0.02 * abs(math.sin(fan * 6.5)), u * 0.42, 0.3 + 0.62 * vv))
    b.grid(lambda u, v: frag(u * 2 - 1, v), 16, 8, "AlShell",
           color=lambda u, v, p: (*((0.72, 0.68, 0.62) if abs(math.sin(math.atan2((u * 2 - 1) * 2, v + 0.35) * 6.5)) < 0.25 else (0.92, 0.9, 0.85)), 0.0))
    b.grid(lambda u, v: frag(u * 2 - 1, v) - X * 0.05, 16, 8, "AlShell", color=C(0.68, 0.66, 0.6), flip=True)
    for k in range(9):
        u = -0.9 + 1.8 * k / 8
        q = frag(u, 1.0)
        sk.cone(d, q, q + Z * rng.uniform(0.03, 0.07) + X * 0.02, 0.025, "AlShell", color=C(0.9, 0.88, 0.82), seg=5)
    q = frag(-0.25, 0.25)
    sk.lsphere(d, q + X * 0.01, 0.06, "AlBody", scale=(0.6, 1.0, 0.85), color=C(0.16, 0.12, 0.12), seg=10)
    glow_eye(d, q + X * 0.03, X, 0.035, "AlGlowAmber")
    for k in range(8):
        a = rng.uniform(0, math.tau)
        p0 = Vector((math.cos(a) * 0.3, math.sin(a) * 0.22, 0.3))
        sk.cone(d, p0, p0 + Vector((math.cos(a) * 0.05, math.sin(a) * 0.05, rng.uniform(0.08, 0.16))), 0.02, "PkIce",
                color=C(0.85, 0.95, 1.0), seg=5)
    return done("Crest", b, d)


# ------------------------------------------------------------------ arkusze

def sheet_creatures():
    g = ps.snow_ground()
    al.farmer((0, 0, 0))
    label("Farmer\n1,9 m", (0, -2.4, 0.3), 0.15)
    items = [("Frostskater\nsunie po lodzie", lambda: frostskater("glide", 0.2), 2.6, -0.5),
             ("Frostskater\ncięcie płozą", lambda: frostskater("slash"), 5.6, -0.5),
             ("Echoveil\nnasłuchuje", lambda: echoveil("listen"), 9.0, -1.05),
             ("Echoveil\nowija", lambda: echoveil("wrap", 0.5), 12.4, -0.35),
             ("Avalanche pup\n(młode Matrony)", lambda: matron_pup(1.0), 15.4, -0.6)]
    for text, make, x, yaw in items:
        put(make(), (x, 0, 0), yaw)
        label(text, (x, -2.4, 0.3), 0.15)
    for kind in ("day", "night"):
        al.mood(kind)
        shot("peaks_stage2_1_creatures_%s.png" % kind, (7.8, -16.5, 3.6), (7.8, 0, 1.3), 32, res=(2200, 1000))
    wipe()
    bpy.data.objects.remove(g, do_unlink=True)


def hollow_mood():
    """Światło Doliny: różowo-złote, ciepłe, nisko."""
    bg = next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.62, 0.45, 0.48, 1)
    bg.inputs["Strength"].default_value = 0.9
    key, rim = bpy.data.lights["Key"], bpy.data.lights["Rim"]
    key.energy, key.color = 3.0, (1.0, 0.78, 0.55)
    rim.energy, rim.color = 1.4, (1.0, 0.6, 0.8)


def sheet_warden():
    g = al.ground((0.5, 0.42, 0.46), (0.44, 0.37, 0.42), 0.8, 1.0)
    al.farmer((-2.0, -1.2, 0), 0.5)
    label("Farmer", (-2.0, -3.4, 0.25), 0.17)
    put(prism_warden(), (1.6, 0, 0), -0.4)
    label("Prism Warden\nkule się odbijają", (1.6, -3.4, 0.25), 0.17)
    put(prism_warden(ring=1.0), (6.6, 0, 0), -0.4)
    label("Prism Warden dźwięczy\nwtedy jest wrażliwy", (6.6, -3.4, 0.25), 0.17)
    put(prism_warden(asleep=True, s=0.8), (11.0, 0.5, 0), 0.6)
    label("Śpiący golem\nz kręgu", (11.0, -3.4, 0.25), 0.17)
    put(songglass_tree(5.5, 3), (14.4, 1.5, 0), 0.0)
    label("Songglass\nśpiewające drzewo", (14.4, -3.4, 0.25), 0.17)
    for kind in ("hollow", "night"):
        al.mood("day" if kind == "hollow" else "night")
        if kind == "hollow":
            hollow_mood()
        shot("peaks_stage2_2_warden_%s.png" % kind, (6.2, -19.5, 4.4), (6.2, 0, 2.0), 32, res=(2200, 1000))
    wipe()
    bpy.data.objects.remove(g, do_unlink=True)


def sheet_matron():
    g = ps.snow_ground()
    al.farmer((-6.4, -4.0, 0), 0.4)
    label("Farmer", (-6.4, -7.2, 0.6), 0.5)
    put(avalanche_matron("idle"), (0.0, 0, 0), -1.0)
    for k, (x, y) in enumerate(((-3.5, -4.2), (4.6, -3.2), (2.2, -5.6))):
        put(matron_pup(1.0), (x, y, 0), 0.3 * k - 0.4)
    label("Avalanche Matron\nz młodymi", (0.0, -7.2, 1.0), 0.5)
    put(avalanche_matron("roar"), (12.5, 0, 0), -1.0)
    label("Ryk: miech nadęty\nbudzi lawinę", (12.5, -7.2, 1.0), 0.5)
    put(avalanche_matron("throw"), (25.0, 0, 0), -1.0)
    label("Rzut głazem\nwić nad grzbietem", (25.0, -7.2, 1.0), 0.5)
    for kind in ("day", "night"):
        al.mood(kind)
        shot("peaks_stage2_3_matron_%s.png" % kind, (11.0, -36.0, 8.0), (11.0, 0, 2.4), 33, res=(2400, 1000))
    wipe()
    bpy.data.objects.remove(g, do_unlink=True)


def sheet_items():
    g = ps.snow_ground()
    al.farmer((-1.2, 0.6, 0), 0.4)
    label("Farmer", (-1.2, -1.0, 0.22), 0.11)
    rows = [("Resonance Harp\n(projekt, w bazie)", resonance_harp, 0.2, -1.2), ("Snowglass Lily\nkiełek", lambda: snowglass(0), 1.5, -0.4),
            ("Snowglass Lily\nrozeta", lambda: snowglass(1), 2.4, -0.4), ("Snowglass Lily\nkwiat", lambda: snowglass(2), 3.3, -0.4),
            ("Matron Crest\n(trofeum)", matron_crest, 4.5, -1.1)]
    for text, make, x, yaw in rows:
        put(make(), (x, 0, 0), yaw)
        label(text, (x, -1.0, 0.22), 0.11)
    for kind in ("day", "night"):
        al.mood(kind)
        shot("peaks_stage2_4_items_%s.png" % kind, (1.7, -8.6, 2.1), (1.7, 0, 0.6), 36, res=(1800, 900))
    wipe()
    bpy.data.objects.remove(g, do_unlink=True)


# ------------------------------------------------------------------ kadry miejsc

def terrain_patch(name, size, res, height, mat="PkSnow", color=None, x0=0.0, y0=0.0):
    b = Builder([])

    def pos(u, v):
        x = x0 + (u - 0.5) * size
        y = y0 + (v - 0.5) * size
        return Vector((x, y, height(x, y)))
    b.grid(pos, res, res, mat, color=color or (lambda u, v, p: (*((0.93, 0.95, 1.0) if pnoise(p * 0.3) > -0.2 else (0.86, 0.89, 0.96)), 0.0)))
    o = b.finish(name)
    al.track([o])
    return o


def face_label(text, pos, size, cam):
    """Podpis zwrócony do kamery (label() domyślnie patrzy w -Y)."""
    o = label(text, pos, size)
    o.rotation_euler.z = math.atan2(cam[1] - pos[1], cam[0] - pos[0]) + math.pi / 2
    return o


def snow_lumps(name, centers, rng, size=(0.3, 0.9), mat="PkSnow", color=None):
    bb = Builder([])
    for q in centers:
        sk.lsphere(bb, q, rng.uniform(*size), mat, scale=(1.3, 1.1, 0.75), seg=10, deform=rock_deform(rng.uniform(0, 9), 0.2, 1.5),
                   color=color)
    al.track([bb.finish(name)])


def place_slope():
    """Kadr: stok lawinowy pod nawisem na grani. Pęknięcie pod nawisem rośnie z hałasem (strzały, wybuchy), lawina
    schodzi żlebem, skały są osłoną, stare zwały lawiny zmieniają trasę, z prawej skalna ściana z lodospadem i farmer
    na czekanie (Ice Pick), u dołu szczelina z cienkim lodem i Frostskatery."""
    rng = random.Random(71)

    def h(x, y):
        z = 0.55 * max(0.0, y + 2.0)
        z = min(z, 14.0 + 0.1 * (y - 23.0))
        if x > 10.0:  # skalna ściana po prawej
            z += 9.0 * smooth01((x - 10.0) / 1.2)
        if -4.5 < y < -2.0:  # szczelina w poprzek u dołu
            z -= 3.5 * math.sin(math.pi * (y + 4.5) / 2.5)
        z += 0.12 * math.sin(x * 1.3 + 2.0 * pnoise(Vector((x * 0.1, y * 0.1, 3))))  # zastrugi
        return z + 0.35 * pnoise(Vector((x * 0.18, y * 0.18, 0)))

    def ground_col(u, v, p):
        if p.x > 10.4 and p.z > h(9.0, p.y) + 0.6:
            band = math.sin(p.z * 2.2 + pnoise(p * 0.5) * 2)
            col = (0.42, 0.43, 0.5) if band > -0.2 else (0.34, 0.35, 0.42)
            if abs(band) < 0.12:
                col = (0.88, 0.91, 0.98)  # półki śniegu
            return (*col, 0.0)
        return (*((0.93, 0.95, 1.0) if pnoise(p * 0.3) > -0.2 else (0.85, 0.88, 0.96)), 0.0)
    terrain_patch("Slope", 64, 170, h, y0=10.0, color=ground_col)
    cam = (-24.0, -11.0, 7.5)
    # nawis: zawinięta warga śniegu nad stokiem, sople pod wargą
    for k in range(24):
        x = -22 + k * 1.4
        if x > 10:
            break
        q = Vector((x, 25.0, h(x, 25.0) + 0.4))
        cb = Builder([])
        sk.lsphere(cb, q, 1.8, "PkSnow", scale=(1.0, 1.7, 0.75), seg=12, deform=rock_deform(k, 0.1, 0.8))
        sk.lsphere(cb, q + Vector((0, -2.1, -0.4)), 1.05, "PkSnow", scale=(1.0, 1.0, 0.55), seg=10)
        for j in range(3):
            t0 = q + Vector((rng.uniform(-0.6, 0.6), -2.6, -0.7))
            sk.cone(cb, t0, t0 - Z * rng.uniform(0.4, 1.0), 0.12, "PkIce", color=C(0.75, 0.9, 1.0), seg=5)
        al.track([cb.finish("Cornice")])
    crack = Builder([])
    tube(crack, [Vector((-20 + 2.0 * k, 21.6 + 0.35 * math.sin(k * 1.3), h(-20 + 2.0 * k, 21.6) + 0.08)) for k in range(16)],
         [0.14] * 16, "AlBody", seg=5, color=C(0.28, 0.36, 0.52))
    al.track([crack.finish("Crack")])
    # lawina schodząca żlebem: czoło z brył, pióropusz pyłu
    wave = []
    for k in range(110):
        y = rng.uniform(11.5, 21.0)
        x = rng.uniform(-3.0, 5.0) * (0.6 + 0.4 * (y - 11.5) / 9.5)
        wave.append(Vector((x, y, h(x, y) + rng.uniform(0.2, 1.4) * (1.2 - (y - 13) / 10))))
    snow_lumps("AvaWave", wave, rng, (0.35, 1.0))
    powder = [Vector((rng.uniform(-4, 6), rng.uniform(12.5, 20), 0)) for _ in range(26)]
    for q in powder:
        q.z = h(q.x, q.y) + rng.uniform(1.0, 3.5)
    snow_lumps("AvaPowder", powder, rng, (0.9, 1.8), color=C(0.97, 0.98, 1.0))
    # stare zwały lawiny: nowa przeszkoda na trasie
    debris = [Vector((rng.uniform(-19, -12), rng.uniform(1.5, 7.0), 0)) for _ in range(32)]
    for q in debris:
        q.z = h(q.x, q.y) + rng.uniform(0.0, 0.6)
    snow_lumps("OldDebris", debris, rng, (0.3, 0.8), color=C(0.86, 0.89, 0.96))
    for k in range(6):  # skały-osłony
        x, y = (-12.0, -6.0, 0.5, 5.5, -15.0, -2.5)[k], (8.0, 13.0, 9.0, 11.0, 15.5, 5.0)[k]
        rb = Builder([])
        sk.lsphere(rb, Vector((x, y, h(x, y) + 0.8)), rng.uniform(1.4, 2.0), "PkRock", scale=(1.3, 1.0, 1.1), seg=14,
                   deform=rock_deform(k, 0.25), color=lambda u, v, p: (*((0.42, 0.42, 0.47) if pnoise(p * 1.5) > 0 else ROCK), 0.0))
        sk.lsphere(rb, Vector((x, y + 0.4, h(x, y) + 2.0)), 1.1, "PkSnow", scale=(1.2, 1.0, 0.4), seg=10)
        al.track([rb.finish("Cover")])
    for k in range(40):  # drobne kamienie i bryłki
        x, y = rng.uniform(-24, 9), rng.uniform(-1, 22)
        rb = Builder([])
        sk.lsphere(rb, Vector((x, y, h(x, y) + 0.05)), rng.uniform(0.12, 0.4), "PkRock", seg=8, deform=rock_deform(k, 0.3),
                   color=C(*ROCK))
        al.track([rb.finish("Pebble")])
    al.farmer((-6.0, 11.4, h(-6.0, 11.4)), 0.3)  # schowany za skałą (skała od strony grani)
    # cienki lód nad szczeliną: ciemny, popękany; Frostskatery na lodzie
    ib = Builder([])
    ib.grid(lambda u, v: Vector((-26.0 + 36.0 * u, -4.6 + 2.8 * v, 0.35 + 0.03 * pnoise(Vector((u * 9, v * 3, 0))))), 36, 4, "PkIce",
            color=lambda u, v, p: (*((0.2, 0.34, 0.58) if pnoise(p * 0.7) > -0.1 else (0.3, 0.48, 0.72)), 0.0))
    for k in range(26):
        c0 = Vector((rng.uniform(-24, 8), rng.uniform(-4.3, -2.3), 0.4))
        a = rng.uniform(0, math.tau)
        pts = [c0]
        for j in range(3):
            a += rng.uniform(-0.6, 0.6)
            pts.append(pts[-1] + Vector((math.cos(a), math.sin(a), 0)) * rng.uniform(0.3, 0.8))
        tube(ib, pts, [0.025, 0.02, 0.012, 0.004], "PkSnow", seg=4)
    al.track([ib.finish("ThinIce")])
    put(frostskater("glide", 0.2), (-10.0, -3.4, 0.38), 0.3)
    put(frostskater("slash"), (-3.5, -3.3, 0.38), 2.6)
    # skalna ściana z lodospadem i farmer na czekanie
    wb = Builder([])
    for k in range(22):
        y = 1.0 + k * 0.7 + rng.uniform(-0.2, 0.2)
        top = h(11.6, y) + 0.4
        bottom = h(9.6, y)
        n = 6
        pts = [Vector((10.45 - 0.35 * j / n * (1 - j / n) * 2 + 0.12 * math.sin(k * 1.7 + j), y + 0.1 * math.sin(j + k), top + (bottom - top) * j / n))
               for j in range(n + 1)]
        rad = [rng.uniform(0.22, 0.5) * (0.7 + 0.6 * j / n) for j in range(n + 1)]
        tube(wb, pts, rad, "PkIce", seg=8, color=C(*((0.62, 0.82, 0.98) if k % 3 else (0.72, 0.9, 1.0))))
        for j in range(2):  # zgrubienia
            q = pts[rng.randint(1, n - 1)]
            sk.lsphere(wb, q - X * 0.15, rng.uniform(0.35, 0.6), "PkIce", scale=(0.7, 1.0, 1.3), seg=8, color=C(0.68, 0.86, 1.0))
        sk.cone(wb, pts[0] + Z * 0.1, pts[0] - Z * 0.9 - X * 0.3, 0.18, "PkIce", color=C(0.8, 0.94, 1.0), seg=5)
    al.track([wb.finish("IceFall")])
    fz = h(9.6, 8.0) + 3.6
    al.farmer((9.55, 8.0, fz), -math.pi / 2)
    pb = Builder([])
    tube(pb, [Vector((9.8, 8.15, fz + 1.7)), Vector((10.0, 8.15, fz + 2.4))], [0.03, 0.025], "AlShell", seg=6, color=C(0.35, 0.4, 0.45))
    tube(pb, [Vector((10.0, 8.15, fz + 2.4)), Vector((10.3, 8.2, fz + 2.2))], [0.035, 0.0], "PkIce", seg=6, color=C(0.7, 0.9, 1.0))
    crumbs(pb, Vector((10.2, 8.1, fz + 2.1)), 0.25, 8, rng, mat="PkIce", size=0.04)
    al.track([pb.finish("Pick")])
    for text, pos in (("nawis", (-15.0, 26.5, 18.2)), ("pęknięcie: śnieg napięty od hałasu", (-4.0, 20.5, 16.0)),
                      ("lawina", (-1.0, 14.0, 14.5)), ("skała = osłona", (-8.0, 10.5, 9.5)),
                      ("stare zwały lawiny\n= nowa przeszkoda", (-14.0, 4.0, 5.2)), ("lodospad: wejście z Ice Pick", (8.5, 8.0, 15.5)),
                      ("cienki lód nad szczeliną\npęka po 1,5 s", (-7.0, -4.0, 4.6))):
        face_label(text, pos, 0.9 if text == "lawina" else 0.7, cam)
    al.mood("day")
    shot("peaks_stage2_5a_slope.png", cam, (1.0, 10.0, 6.0), 22, res=(2000, 1100))


def place_hollow():
    """Kadr: Dolina Kryształowych Golemów: w kotlince nie pada śnieg (ciepło od kryształów), kryształowa trawa i kamyki,
    unoszące się złote drobiny, śpiewające drzewa, krąg śpiących golemów, w środku Prism Warden; dookoła białe zbocza,
    kryształowe skały na krawędzi i zamieć."""
    rng = random.Random(81)

    def h(x, y):
        r = math.hypot(x, y)
        return 7.0 * smooth01((r - 15.0) / 13.0) + 0.3 * pnoise(Vector((x * 0.25, y * 0.25, 0)))

    def col(u, v, p):
        r = math.hypot(p.x, p.y)
        k = smooth01((r - 13.5) / 3.5 + 0.5 * pnoise(p * 0.25))
        warm = (0.58, 0.44, 0.48) if pnoise(p * 0.4) > 0 else (0.66, 0.5, 0.5)
        snow = (0.92, 0.94, 1.0)
        return (*[warm[i] * (1 - k) + snow[i] * k for i in range(3)], 0.0)
    terrain_patch("Hollow", 76, 150, h, mat="AlBody", color=col)
    grass = Builder([])
    for k in range(900):
        a = rng.uniform(0, math.tau)
        r = 15.5 * math.sqrt(rng.random())
        p = Vector((math.cos(a) * r, math.sin(a) * r, 0))
        p.z = h(p.x, p.y)
        sk.cone(grass, p, p + Vector((rng.uniform(-0.1, 0.1), rng.uniform(-0.1, 0.1), rng.uniform(0.15, 0.5))), 0.04, "PkCrystal",
                color=C(*(ROSE if k % 2 else GOLD)), seg=4)
    for k in range(120):  # kryształowe kamyki
        a = rng.uniform(0, math.tau)
        r = 15.0 * math.sqrt(rng.random())
        p = Vector((math.cos(a) * r, math.sin(a) * r, 0))
        p.z = h(p.x, p.y) + 0.05
        sk.lsphere(grass, p, rng.uniform(0.08, 0.2), "PkCrystal", seg=6, deform=rock_deform(k, 0.3), color=C(*(ROSE if k % 3 else GOLD)))
    al.track([grass.finish("Grass")])
    for k in range(16):  # kryształowe skały na krawędzi kotliny
        a = k / 16 * math.tau + rng.uniform(-0.1, 0.1)
        r = rng.uniform(15.5, 17.5)
        x, y = math.cos(a) * r, math.sin(a) * r
        rb = Builder([])
        sk.lsphere(rb, Vector((x, y, h(x, y) + 0.4)), rng.uniform(0.9, 1.6), "PkRock", scale=(1.2, 1.0, 0.9), seg=12,
                   deform=rock_deform(k, 0.25), color=C(0.5, 0.46, 0.52))
        for j in range(4):
            q = Vector((x, y, h(x, y) + 1.0)) + Vector((rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), 0))
            sk.cone(rb, q, q + Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), rng.uniform(0.6, 1.3))), 0.14, "PkCrystal",
                    color=C(*(ROSE if j % 2 else GOLD)), seg=6)
        sk.lsphere(rb, Vector((x, y, h(x, y) + 1.3)) + Vector((math.cos(a), math.sin(a), 0)) * 0.5, 0.7, "PkSnow",
                   scale=(1.2, 1.0, 0.35), seg=10)
        al.track([rb.finish("RimRock")])
    motes = Builder([])
    for k in range(90):  # złote drobiny w ciepłym powietrzu
        a = rng.uniform(0, math.tau)
        r = 14.0 * math.sqrt(rng.random())
        sk.lsphere(motes, Vector((math.cos(a) * r, math.sin(a) * r, rng.uniform(0.6, 5.0))), rng.uniform(0.025, 0.05),
                   "PkGlowGold" if k % 3 else "PkGlowRose", seg=6)
    for k in range(260):  # śnieg tylko poza kotliną
        a = rng.uniform(0, math.tau)
        r = rng.uniform(18.0, 34.0)
        x, y = math.cos(a) * r, math.sin(a) * r
        if math.hypot(x + 8.0, y + 27.0) < 6.0:
            continue
        sk.lsphere(motes, Vector((x, y, h(x, y) + rng.uniform(0.5, 8.0))), 0.05, "PkSnow", seg=5)
    al.track([motes.finish("Motes")])
    for k in range(7):
        a = k / 7 * math.tau
        p = (math.cos(a) * 7.5, math.sin(a) * 7.5, h(math.cos(a) * 7.5, math.sin(a) * 7.5) - 0.1)
        put(prism_warden(asleep=True, s=0.75), p, a + math.pi)
    put(prism_warden(ring=0.6), (0, 0, h(0, 0)), -1.4)
    for k in range(11):
        a = k / 11 * math.tau + 0.3
        r = rng.uniform(10.5, 14.0)
        x, y = math.cos(a) * r, math.sin(a) * r
        put(songglass_tree(rng.uniform(4.0, 8.5), k), (x, y, h(x, y)), rng.uniform(0, 6))
    al.farmer((-3.0, -12.0, h(-3.0, -12.0)), 0.6)
    cam = (-8.0, -27.0, h(-8.0, -27.0) + 4.5)
    al.mood("day")
    hollow_mood()
    shot("peaks_stage2_5b_hollow.png", cam, (0, 0, 2.5), 26, res=(2000, 1100))
    al.mood("night")
    shot("peaks_stage2_5b_hollow_night.png", cam, (0, 0, 2.5), 26, res=(2000, 1100))


def place_cave():
    """Kadr: lodowa hala Matrony: sklepienie z soplami (spadają przy jej uderzeniach, cień na ziemi ostrzega), skalne
    filary jak klepsydry (osłona przed lawiną z wylotu), zaspy, jasny wylot jaskini, przez który po ryku wpada lawina;
    Matrona z młodymi, farmer za filarem."""
    rng = random.Random(91)
    cb = Builder([])
    RX, RY, H = 24.0, 19.2, 11.0

    def top_at(x, y):
        return H * math.sqrt(max(0.02, 1 - (x / RX) ** 2 - (y / RY) ** 2))

    def dome(u, v):  # sklepienie: wycinek elipsoidy bez ściany od strony wylotu (+Y)
        a = math.pi * 0.65 + v * math.pi * 1.7
        el = u * math.pi * 0.5
        r = 1.0 + 0.06 * pnoise(Vector((a * 2, el * 3, 0)))
        return Vector((math.cos(a) * math.cos(el) * RX * r, math.sin(a) * math.cos(el) * RY * r, math.sin(el) * H))
    cb.grid(dome, 24, 48, "PkIce", color=lambda u, v, p: (*((0.45, 0.62, 0.8) if pnoise(p * 0.3) > 0 else (0.32, 0.48, 0.68)), 0.0),
            flip=True)
    al.track([cb.finish("Dome")])
    terrain_patch("Floor", 60, 70, lambda x, y: 0.3 * pnoise(Vector((x * 0.2, y * 0.2, 0))))
    for k in range(90):  # sople
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0.1, 0.85)
        x, y = math.cos(a) * r * RX, math.sin(a) * r * RY
        if y > 12:
            continue
        top = top_at(x, y)
        ib = Builder([])
        sk.cone(ib, Vector((x, y, top + 0.5)), Vector((x, y, top - rng.uniform(1.2, 4.0))), rng.uniform(0.25, 0.6), "PkIce",
                color=C(0.72, 0.88, 1.0), seg=6)
        al.track([ib.finish("Icicle")])
    for k, (x, y, z) in enumerate(((-4.0, 0.5, 6.5), (5.5, -1.5, 7.5), (1.0, 3.5, 4.5))):  # spadające sople i cienie-ostrzeżenia
        ib = Builder([])
        sk.cone(ib, Vector((x, y, z + 2.2)), Vector((x, y, z)), 0.45, "PkIce", color=C(0.78, 0.92, 1.0), seg=6)
        for j in range(5):
            sk.lsphere(ib, Vector((x + rng.uniform(-0.3, 0.3), y + rng.uniform(-0.3, 0.3), z + 2.6 + j * 0.4)), 0.05, "PkSnow", seg=5)
        sk.lsphere(ib, Vector((x, y, 0.33)), 1.1, "AlBody", scale=(1.0, 1.0, 0.02), color=C(0.12, 0.18, 0.3), seg=16)
        torus(ib, Vector((x, y, 0.36)), X, Y, Z, 1.15, 0.03, "PkGlowIce", nu=36, nv=4)
        al.track([ib.finish("FallingIcicle")])
    for k, (x, y) in enumerate(((-9.0, 8.0), (-2.0, 9.5), (5.0, 8.5), (11.0, 5.5), (-13.0, -6.0), (13.0, -6.5))):  # filary
        top = top_at(x, y)
        pb = Builder([])
        zs = [0.0, top * 0.28, top * 0.5, top * 0.72, top + 0.5]
        tube(pb, [Vector((x + 0.2 * math.sin(z + k), y, z)) for z in zs], [1.3, 0.8, 0.6, 0.8, 1.5], "PkRock", seg=14,
             wobble=0.25, seed=k, color=lambda u, v, p: (*((0.4, 0.4, 0.46) if math.sin(p.z * 3.0 + pnoise(p) * 2) > 0 else (0.32, 0.33, 0.4)), 0.0))
        tube(pb, [Vector((x - 0.3, y + 0.5, 0.0)), Vector((x - 0.25, y + 0.55, top * 0.25)), Vector((x - 0.2, y + 0.4, top * 0.45))],
             [1.0, 0.65, 0.2], "PkIce", seg=10, color=C(0.66, 0.84, 0.98))  # lodowy naciek od strony wylotu
        for j in range(3):  # półki z czapą śniegu
            z = top * (0.3 + 0.2 * j)
            sk.lsphere(pb, Vector((x, y + 0.2, z)), 0.9 - 0.15 * j, "PkSnow", scale=(1.3, 1.3, 0.25), seg=10)
        sk.lsphere(pb, Vector((x, y + 1.3, 0.2)), 1.8, "PkSnow", scale=(1.3, 1.0, 0.35), seg=12)  # zaspa przy filarze
        al.track([pb.finish("Pillar")])
    for k in range(10):
        db = Builder([])
        x, y = rng.uniform(-18, 18), rng.uniform(-14, 10)
        sk.lsphere(db, Vector((x, y, 0)), rng.uniform(1.5, 3.0), "PkSnow", scale=(1.6, 1.2, 0.35), seg=12)
        al.track([db.finish("Drift")])
    # lawina wpadająca przez wylot
    wave = [Vector((rng.uniform(-8, 8), rng.uniform(12.5, 20.0), 0)) for _ in range(60)]
    for q in wave:
        q.z = rng.uniform(0.2, 1.0) + max(0.0, (q.y - 12.5)) * 0.35
    snow_lumps("CaveWave", wave, rng, (0.5, 1.3))
    powder = [Vector((rng.uniform(-8, 8), rng.uniform(12.0, 19.0), rng.uniform(2.0, 6.0))) for _ in range(20)]
    snow_lumps("CavePowder", powder, rng, (1.0, 2.0), color=C(0.97, 0.98, 1.0))
    put(avalanche_matron("roar"), (2.5, -9.0, 0.0), 2.2)
    for k in range(3):
        put(matron_pup(1.0), (-4.5 + 3.2 * k, -1.0 - 0.6 * k, 0), math.pi / 2 + 0.3 * (k - 1))
    al.farmer((5.4, 6.8, 0.2), -2.2)
    cam = (-14.0, -2.0, 6.0)
    for text, pos in (("wylot: po ryku wpada lawina", (-7.0, 5.5, 6.5)), ("farmer za filarem", (4.0, 5.0, 3.0)),
                      ("sopel spada, cień ostrzega", (-4.0, 0.5, 8.0))):
        face_label(text, pos, 0.5, cam)
    al.mood("day")
    bg = next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.75, 0.82, 0.9, 1)
    bg.inputs["Strength"].default_value = 0.6
    key = bpy.data.lights["Key"]
    key.energy = 0.6
    lamp = bpy.data.lights.new("Mouth", "AREA")
    lamp.energy = 60000.0
    lamp.size = 18.0
    lamp.color = (0.85, 0.92, 1.0)
    lo = bpy.data.objects.new("Mouth", lamp)
    scene.collection.objects.link(lo)
    lo.location = (0, 22, 6)
    lo.rotation_euler = (math.radians(-80), 0, 0)
    al.track([lo])
    glow = bpy.data.lights.new("IceGlow", "POINT")
    glow.energy = 4000.0
    glow.color = (0.4, 0.75, 1.0)
    go = bpy.data.objects.new("IceGlow", glow)
    scene.collection.objects.link(go)
    go.location = (-6, -10, 8)
    al.track([go])
    shot("peaks_stage2_5c_cave.png", cam, (4.0, 1.0, 3.0), 16, res=(2000, 1100))


def sheet_places():
    for fn in (place_slope, place_hollow, place_cave):
        fn()
        wipe()


def main():
    al.setup()
    if "creatures" in SHEETS:
        sheet_creatures()
    if "warden" in SHEETS:
        sheet_warden()
    if "matron" in SHEETS:
        sheet_matron()
    if "items" in SHEETS:
        sheet_items()
    if "places" in SHEETS:
        sheet_places()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(al.ROOT, "art", "source", "peaks_stage2_sketch.blend"))


if __name__ == "__main__":
    main()
