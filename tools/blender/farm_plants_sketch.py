"""Szkic: uprawy farmy z większą ilością szczegółów (Voidberry, Crystal Bloom, Snapper). Do akceptacji, nie modele do gry.

Kierunek: obecny, miękki styl 3D, ale gęste, organiczne siatki zamiast brył z czasów low poly: grube liście
z falistym brzegiem i żyłkami (kolor wierzchołków), łodygi z przyrostami, drobne dodatki (wąsy, pąki, kryształki),
obcy klimat. Wymiary i węzły jak w dzisiejszych modelach (etapy 0..2, Snapper: Head, JawTop, JawBottom z zawiasem
z tyłu głowy, paszcza na +Y = -Z w Godocie), więc kod gry, shadery gleby i dojrzałości działają bez zmian.

Uruchom (Blender 5.2, bez okna):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/farm_plants_sketch.py -- [arkusze...]
Arkusze: compare (osobno dla każdego gatunku: dziś / propozycja, etapy 0..2), close (dojrzałe z bliska, dzień),
night (dojrzałe z bliska, noc), snapper (nowy Snapper: warianty A i B, spokój i chwyt, dzień i noc).
Bez argumentów wszystkie. SKETCH_FAST=1 = szybki podgląd.
Wynik: art/source/sketches/farm_plants_1_<gatunek>.png, farm_plants_3_close.png, farm_plants_3_close_night.png,
farm_plants_4_snapper.png, farm_plants_4_snapper_night.png, zbliżenia farm_plants_5_snapper_a.png / _b.png.
batch2 (druga partia: Boomshroom, Mistbloom, Moonpetal, Honeybell, Glade Bloom): farm_plants_1_<gatunek>.png,
farm_plants_7_close2.png, farm_plants_7_close2_night.png.
"""
import bpy, math, os, random, sys
from mathutils import Vector, Matrix
from mathutils.noise import noise as pnoise

sys.path.insert(0, os.path.dirname(__file__))
import alien_sketch as al  # noqa: E402  (scena, światło, kamera, farmer, materiały szkiców)

fp, sk = al.fp, al.sk
Builder, tube, lathe = fp.Builder, fp.tube, fp.lathe
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ALL_SHEETS = ["compare", "close", "night", "snapper", "batch2"]
SHEETS = [a for a in ARGV if a in ALL_SHEETS] or ALL_SHEETS
JAW_OPEN = 0.45  # PlantVisuals.JAW_OPEN (szczęki dzisiejszego Snappera na arkuszu porównania)

# Tryb "gra" (ustawia tools/blender/farm_plants.py przed budową): te same kształty bez wygładzania, z rzadszą siatką,
# drobinki jako ośmiościany. Cel: ok. 10-15 tys. trójkątów na dojrzałą roślinę.
GAME = False


def seg_n(n):
    return max(4, round(n * 0.6)) if GAME else n


def sph(b, c, r, mat, seg=12, **kw):
    sk.lsphere(b, c, r, mat, seg=seg_n(seg), **kw)


def speck(d, c, r, mat="FPSpeck"):
    """Jarząca się drobinka: w szkicu kulka, w grze ośmiościan (32 trójkąty)."""
    if GAME:
        lathe(d, [(0.0, -r), (r, 0.0), (0.0, r)], mat, Matrix.Translation(c), seg=4)
    else:
        sk.lsphere(d, c, r, mat, seg=6)

# ------------------------------------------------------------------ materiały (kolor w wierzchołkach)

al.add("FPLeaf", fp.plain("FPLeaf", (1, 1, 1), 0.5))
al.add("FPStem", fp.plain("FPStem", (1, 1, 1), 0.6))
al.add("FPPetal", fp.plain("FPPetal", (1, 1, 1), 0.4))
al.add("FPBerry", fp.plain("FPBerry", (1, 1, 1), 0.12))
al.add("FPShell", fp.plain("FPShell", (1, 1, 1), 0.4))
al.add("FPTooth", fp.plain("FPTooth", (0.95, 0.92, 0.84), 0.35))
al.add("FPCrystal", fp.glow("FPCrystal", (0.75, 0.95, 1.0), (0.45, 0.95, 1.0), 0.6, 5.0))
al.add("FPMouth", fp.glow("FPMouth", (0.55, 0.08, 0.2), (1.0, 0.25, 0.45), 2.5, 0.4))
al.add("FPSpeck", fp.glow("FPSpeck", (1.0, 0.5, 0.9), (1.0, 0.45, 0.95), 6.0, 6.0))
al.add("FPLure", fp.glow("FPLure", (1.0, 0.9, 0.4), (1.0, 0.85, 0.3), 7.0, 7.0))


def rgb(h):
    return Vector((int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255))


def lerp3(a, b, t):
    t = max(0.0, min(1.0, t))
    return a.lerp(b, t)


# ------------------------------------------------------------------ części


def leaf_path(base, az, el, length, droop):
    """Środek liścia: wychodzi pod kątem el nad poziom w kierunku az i opada parabolą."""
    h = Vector((math.cos(az), math.sin(az), 0))

    def c(u):
        s = u * length
        return base + h * (math.cos(el) * s) + Z * (math.sin(el) * s - droop * s * s)
    return c, h


def leaf(b, base, az, el, length, width, mat, palette, droop=0.6, thick=0.012, ruffle=0.12, cup=0.25,
         veins=9, seed=0.0, shape=None, nu=24, nv=18):
    """Gruby liść z falistym brzegiem: przekrój to spłaszczona elipsa (v dookoła), żyłki i brzeg w kolorze.
    palette = (nasada, czubek, brzeg, żyłka)."""
    if GAME:
        nu, nv = max(4, nu // 2 - 2), min(nv, 8)
    c, h = leaf_path(base, az, el, length, droop)
    side0 = Vector((-h.y, h.x, 0))
    shape = shape or (lambda u: math.sin(math.pi * min(1.0, u ** 0.7)) * (1.0 - 0.2 * u))
    base_c, tip_c, edge_c, vein_c = palette

    def frame(u):
        e = 1e-3
        t = (c(min(1.0, u + e)) - c(max(0.0, u - e))).normalized()
        s = (side0 - t * side0.dot(t)).normalized()
        n = t.cross(s).normalized()
        if n.z < 0:
            n = -n
        return t, s, n

    def pos(u, v):
        p = c(u)
        t, s, n = frame(u)
        w = width * shape(u) + 0.002
        a = v * math.tau
        ca, sa = math.cos(a), math.sin(a)
        wav = ruffle * w * math.sin(u * 23.0 + seed * 3.1) * ca * ca
        lift = cup * w * ca * ca + wav
        th = thick * (0.35 + 0.65 * math.sin(math.pi * min(1.0, u)))
        return p + s * (ca * w) + n * (sa * th + lift)

    def col(u, v, p):
        a = v * math.tau
        ac = abs(math.cos(a))
        k = lerp3(base_c, tip_c, u)
        if ac > 0.88:
            k = lerp3(k, edge_c, (ac - 0.88) / 0.12)
        rib = ac < 0.07
        side = (u * veins - ac * 2.2 + seed) % 1.0 < 0.14 and 0.1 < u < 0.92 and ac < 0.8
        if rib or side:
            k = lerp3(k, vein_c, 0.75 if rib else 0.5)
        k = k * (0.9 + 0.2 * (pnoise(p * 30.0) * 0.5 + 0.5))
        return (k.x, k.y, k.z, 0.0)

    b.grid(pos, nu, nv, mat, color=col)
    return c


def stem(b, pts, r0, r1, mat, ca, cb, bands=8.0, seg=10, wobble=0.06, seed=0):
    """Łodyga z przyrostami (jaśniejsze pierścienie) i lekkim pofałdowaniem."""
    if GAME and len(pts) > 6:
        pts = pts[::2] + ([pts[-1]] if (len(pts) - 1) % 2 else [])
    radii = [r0 + (r1 - r0) * i / (len(pts) - 1) for i in range(len(pts))]

    def col(u, v, p):
        ring = abs(math.sin(u * bands * math.pi)) > 0.93
        k = lerp3(ca, cb, u)
        if ring:
            k = k * 1.25
        return (k.x, k.y, k.z, 0.0)
    tube(b, pts, radii, mat, seg=seg_n(seg), color=col, wobble=wobble, seed=seed)


def curve(p0, p1, p2, p3, n=10):
    return [al.cubic(p0, p1, p2, p3, i / (n - 1)) for i in range(n)]


def spiral_tip(start, d, r0, turns, n=14, up=Z):
    """Zwinięty koniuszek (jak pastorał): spirala w płaszczyźnie (d, up) o malejącym promieniu."""
    pts = []
    for i in range(n):
        k = i / (n - 1)
        a = k * turns * math.tau
        r = r0 * (1 - 0.75 * k)
        pts.append(start + d * (math.sin(a) * r) + up * ((1 - math.cos(a)) * r))
    return pts


def prism(b, base, d, r, h, mat, seg=6, color=None, twist=0.0):
    """Kryształ: graniastosłup z ostrym czubkiem wzdłuż d."""
    m = Matrix.Translation(base) @ d.normalized().to_track_quat("Z", "Y").to_matrix().to_4x4() @ Matrix.Rotation(twist, 4, "Z")
    lathe(b, [(0.0, -0.01), (r, 0.0), (r * 1.05, h * 0.68), (r * 0.25, h * 0.94), (0.0, h)], mat, m, seg, color)


def fin(b, name, smooth=0):
    return al.fin(b, name, 0 if GAME else smooth)


# ------------------------------------------------------------------ Voidberry: mięsisty krzak z „pustymi” jagodami

VB = {"leaf": (rgb("1f6f6a"), rgb("4fd3bd"), rgb("b07ce8"), rgb("123f4a")),
      "leaf2": (rgb("2a5d73"), rgb("6fe0d0"), rgb("d29af2"), rgb("1b3550")),
      "stem_a": rgb("2f5d66"), "stem_b": rgb("5fb3a6")}


def berry_cluster(b, d, at, n, rng, r=0.045):
    """Kiść jagód: ciemne, błyszczące kule z jarzącymi się drobinkami (gwiazdy w „pustce”) i kielichem."""
    for i in range(n):
        a = i * 2.39996 + rng.random()
        k = math.sqrt(i / max(1, n - 1))
        c = at + Vector((math.cos(a) * k * r * 1.6, math.sin(a) * k * r * 1.6, -k * r * 1.3 - rng.random() * r * 0.4))
        rr = r * (0.75 + 0.35 * rng.random())
        dark = rgb("1a0b2e")
        sph(b, c, rr, "FPBerry", seg=10 if GAME else 14,
                   color=lambda u, v, p, dark=dark: (*(lerp3(dark, rgb("3a1a66"), 0.5 + 0.5 * pnoise(p * 60.0))), 0.0))
        for s in range(1 if GAME else 4):
            q = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.6, 1))).normalized()
            speck(d, c + q * rr * 0.97, rr * 0.11)
        for s in range(0 if GAME else 3):
            az = s * math.tau / 3 + a
            leaf(b, c + Z * rr * 0.85, az, math.radians(35), rr * 0.9, rr * 0.35, "FPLeaf", VB["leaf2"],
                 droop=4.0, thick=0.002, ruffle=0.0, cup=0.1, veins=0, nu=6, nv=8)


def voidberry(stage, seed=11):
    rng = random.Random(seed)
    b = Builder([])
    d = Builder([])
    if stage == 0:
        for k in range(2):
            leaf(b, Vector((0, 0, 0.09)), k * math.pi + 0.4, math.radians(30), 0.15, 0.065, "FPLeaf", VB["leaf"],
                 droop=1.5, thick=0.008, cup=0.35, ruffle=0.08, veins=5, seed=k)
        pts = curve(Vector((0, 0, 0)), Vector((0, 0, 0.12)), Vector((0.02, 0, 0.2)), Vector((0.05, 0, 0.22)), 8)
        pts += spiral_tip(pts[-1], X, 0.04, 0.9, 10)[1:]
        stem(b, pts, 0.012, 0.004, "FPStem", VB["stem_a"], VB["stem_b"], bands=5)
        speck(d, pts[-1], 0.009)
        return [fin(b, "VB0", 1), fin(d, "VB0d")]
    big = stage == 2
    n_rosette = 9 if big else 7
    for k in range(n_rosette):
        az = k * math.tau / n_rosette + rng.uniform(-0.2, 0.2)
        leaf(b, Vector((0, 0, 0.04)), az, math.radians(rng.uniform(15, 35)), (0.5 if big else 0.34) * rng.uniform(0.85, 1.1),
             (0.15 if big else 0.11), "FPLeaf", VB["leaf"], droop=1.0, thick=0.016, cup=0.3, ruffle=0.16, veins=10, seed=k)
    # Kłącza przy ziemi.
    for k in range(5):
        az = k * math.tau / 5 + 0.3
        h = Vector((math.cos(az), math.sin(az), 0))
        pts = curve(Vector((0, 0, 0.06)), h * 0.08 + Z * 0.05, h * 0.16 + Z * 0.0, h * 0.22 - Z * 0.02, 6)
        stem(b, pts, 0.028, 0.008, "FPStem", VB["stem_a"], VB["stem_b"], bands=3, wobble=0.15, seed=k)
    n_stems = 9 if big else 5
    for k in range(n_stems):
        az = k * math.tau / n_stems + rng.uniform(-0.25, 0.25)
        h = Vector((math.cos(az), math.sin(az), 0))
        tall = (rng.uniform(0.6, 1.0) if big else rng.uniform(0.32, 0.48))
        spread = (0.5 if big else 0.24) * rng.uniform(0.75, 1.1)
        p0 = Vector((0, 0, 0.03))
        p3 = h * spread + Z * tall
        pts = curve(p0, h * 0.12 + Z * tall * 0.45, h * spread * 0.85 + Z * tall * 0.95, p3, 12)
        tip = spiral_tip(p3, h, 0.055 if big else 0.035, 0.85, 10)
        stem(b, pts + tip[1:], 0.034 if big else 0.022, 0.004, "FPStem", VB["stem_a"], VB["stem_b"], bands=10, seed=k)
        speck(d, tip[-1], 0.011)
        # Liście na łodydze, naprzemiennie.
        for j in range((4 if GAME else 5) if big else 3):
            u = 0.22 + j * 0.14
            at = al.along(pts, u)
            laz = az + (1.2 if j % 2 == 0 else -1.2) + rng.uniform(-0.25, 0.25)
            leaf(b, at, laz, math.radians(rng.uniform(10, 35)), rng.uniform(0.2, 0.3) * (1.0 if big else 0.75), 0.085,
                 "FPLeaf", VB["leaf2"], droop=1.4, thick=0.009, cup=0.32, ruffle=0.14, veins=7, seed=k * 7 + j)
        if big and k % 2 == 0:
            at = al.along(pts, 0.7)
            hang = at + h * 0.12 - Z * 0.02
            stalk = curve(at, at + h * 0.07 + Z * 0.03, hang + Z * 0.03, hang - Z * 0.07, 6)
            stem(b, stalk, 0.008, 0.004, "FPStem", VB["stem_a"], VB["stem_b"], bands=2, wobble=0.0)
            berry_cluster(b, d, stalk[-1], 7 if GAME else 9, rng, r=0.05)
        elif not big and k % 2 == 0:
            at = al.along(pts, 0.8)
            sph(b, at + h * 0.03, 0.022, "FPLeaf", seg=10,
                       color=lambda u, v, p: (*rgb("3f8f6e"), 0.0))
    return [fin(b, "VB%d" % stage, 1), fin(d, "VB%dd" % stage)]


# ------------------------------------------------------------------ Crystal Bloom: sukulent z kryształowym kwiatem

CB = {"leaf": (rgb("3c7f86"), rgb("a8e6df"), rgb("c9a6ff"), rgb("2b5c6b")),
      "petal": (rgb("ddd2ff"), rgb("a4b4ff"), rgb("7d68ff"), rgb("c4b8ff")),
      "stem_a": rgb("3a5a63"), "stem_b": rgb("8fc7c0")}


def succulent_rosette(b, d, n, size, rng, z=0.03, shards=True):
    for k in range(n):
        az = k * math.tau / n + rng.uniform(-0.15, 0.15)
        L = size * rng.uniform(0.85, 1.1)
        c = leaf(b, Vector((0, 0, z)), az, math.radians(rng.uniform(30, 55)), L, size * 0.38, "FPLeaf", CB["leaf"],
                 droop=0.8, thick=0.04, cup=0.45, ruffle=0.03, veins=0, seed=k,
                 shape=lambda u: math.sin(math.pi * min(1.0, u ** 0.6)) * (1.0 - 0.55 * u))
        if shards and k % 2 == 0:
            tip = c(0.92)
            for s in range(2):
                dd = (Vector((math.cos(az), math.sin(az), 0)) * 0.5 + Z + Vector((rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), 0))).normalized()
                prism(d, tip, dd, 0.009, rng.uniform(0.04, 0.07), "FPCrystal", twist=rng.random())


def bloom(b, d, top, open_k, rng):
    """Kwiat: dwa piętra płatków wokół kępy kryształów. open_k 0 = zamknięty pąk, 1 = rozwinięty."""
    for layer, (n, L, el0, w) in enumerate(((9, 0.34, 5, 0.14), (7, 0.25, 30, 0.11), (5, 0.16, 55, 0.08))):
        for k in range(n):
            az = k * math.tau / n + layer * 0.45
            el = math.radians(el0 + (1 - open_k) * (80 - el0))
            leaf(b, top, az, el, L * (0.55 + 0.45 * open_k), w, "FPPetal", CB["petal"],
                 droop=(1.3, 0.8, 0.4)[layer] * open_k, thick=0.006, cup=0.45, ruffle=0.2 * open_k, veins=6, seed=k + layer * 9)
    if open_k > 0.5:
        prism(d, top, Z, 0.038, 0.36, "FPCrystal", twist=0.3)
        for k in range(7):
            az = k * math.tau / 7 + 0.2
            dd = (Vector((math.cos(az), math.sin(az), 0)) * 0.55 + Z).normalized()
            prism(d, top + dd * 0.01, dd, rng.uniform(0.02, 0.028), rng.uniform(0.16, 0.26), "FPCrystal", twist=rng.random())
    else:
        prism(d, top + Z * 0.1, Z, 0.02, 0.14, "FPCrystal")


def lotus_pad(b, az, L, rng):
    """Okrągły liść na ogonku przy ziemi (masa u dołu rośliny)."""
    h = Vector((math.cos(az), math.sin(az), 0))
    pts = curve(Vector((0, 0, 0.02)), h * 0.08 + Z * 0.1, h * 0.16 + Z * 0.12, h * 0.2 + Z * 0.1, 6)
    stem(b, pts, 0.012, 0.008, "FPStem", CB["stem_a"], CB["stem_b"], bands=3)
    leaf(b, pts[-1] - h * 0.02, az, math.radians(8), L, L * 0.5, "FPLeaf", CB["leaf"], droop=0.6, thick=0.01, cup=0.18,
         ruffle=0.12, veins=11, seed=az * 3.0, shape=lambda u: math.sqrt(max(0.0, 1.0 - (2.0 * u - 1.0) ** 2)))


def crystal_bloom(stage, seed=5):
    rng = random.Random(seed)
    b = Builder([])
    d = Builder([])
    if stage == 0:
        succulent_rosette(b, d, 3, 0.11, rng, shards=False)
        prism(d, Vector((0, 0, 0.02)), Z, 0.012, 0.1, "FPCrystal")
        return [fin(b, "CB0", 1), fin(d, "CB0d")]
    big = stage == 2
    succulent_rosette(b, d, 9 if big else 7, 0.42 if big else 0.3, rng)
    for k in range(3 if big else 2):
        lotus_pad(b, k * math.tau / 3 + 0.9, (0.34 if big else 0.24) * rng.uniform(0.9, 1.1), rng)
    height = 1.08 if big else 0.7
    pts = curve(Vector((0, 0, 0.02)), Vector((0.05, 0, height * 0.35)), Vector((-0.05, 0.02, height * 0.7)), Vector((0, 0, height)), 14)
    stem(b, pts, 0.038 if big else 0.028, 0.022 if big else 0.016, "FPStem", CB["stem_a"], CB["stem_b"], bands=7, wobble=0.05)
    # Węzły łodygi: pierścienie i listki.
    for j, u in enumerate((0.3, 0.5, 0.7) if big else (0.4, 0.65)):
        at = al.along(pts, u)
        al.torus(b, at, X, Y, Z, 0.036 if big else 0.027, 0.01, "FPStem", nu=seg_n(18), nv=6, color=lambda u_, v_, p: (*CB["stem_b"], 0.0))
        az = j * 2.2
        leaf(b, at, az, math.radians(30), 0.22 if big else 0.15, 0.07 if big else 0.05, "FPLeaf", CB["leaf"],
             droop=1.2, thick=0.008, cup=0.35, ruffle=0.1, veins=6, seed=j)
    bloom(b, d, pts[-1], 1.0 if big else 0.0, rng)
    if big:
        for k in range(5):
            az = k * 1.3 + 0.5
            at = Vector((math.cos(az) * 0.33, math.sin(az) * 0.33, 0.0))
            prism(d, at, (Z + Vector((math.cos(az), math.sin(az), 0)) * 0.4).normalized(), 0.018, rng.uniform(0.08, 0.14), "FPCrystal")
    return [fin(b, "CB%d" % stage, 1), fin(d, "CB%dd" % stage)]


# ------------------------------------------------------------------ Snapper (nowy, do wyboru): bez oczu i bez paszczy
# Wariant A „dzwon”: łodyga w pastorał, z końca zwisa korona pazurów z wabikiem; chwyt = pazury zamykają się w klatkę.
# Wariant B „wnyk”: płaska gwiazda kolczastych liści przy ziemi, wabik w środku, nad nią czułki; chwyt = liście
# wystrzeliwują w górę w kolczasty stożek. Ruchome części są na osobnych zawiasach (pose 0 = spokój, 1 = chwyt).

al.add("FPCoral", fp.glow("FPCoral", (1.0, 0.5, 0.45), (1.0, 0.42, 0.38), 6.0, 6.0))

SNA = {"stalk_a": rgb("4a1631"), "stalk_b": rgb("b0506f"), "claw_a": rgb("f0e6d2"), "claw_b": rgb("c4a184"),
       "leaf": (rgb("4a1631"), rgb("9c4062"), rgb("ff8f7f"), rgb("2c0d1d")), "web": rgb("e07a96")}
SNB = {"leaf": (rgb("5b3a16"), rgb("d0923d"), rgb("b8323c"), rgb("3a230c")), "inner": rgb("f2c56b"),
       "spine": rgb("f6ead2"), "stalk_a": rgb("3a2a14"), "stalk_b": rgb("a8803f")}


def root_bulb(b, h, r, ca, cb, ribs=8):
    """Żebrowana bulwa korzeniowa."""
    def deform(p, u, v):
        a = v * math.tau
        k = 1 + 0.08 * math.cos(a * ribs)
        return Vector((p.x * k, p.y * k, p.z))

    def col(u, v, p):
        k = lerp3(ca, cb, u * 0.8)
        if math.cos(v * math.tau * ribs) > 0.8:
            k = k * 0.72
        return (k.x, k.y, k.z, 0.0)
    lathe(b, [(0.0, 0.0), (r * 0.9, 0.02), (r, h * 0.35), (r * 0.7, h * 0.8), (r * 0.25, h)], "FPShell", seg=seg_n(28), color=col, deform=deform)


def hinge(name, parent, loc, az, lift):
    """Zawias części ruchomej: obrót az wokół pionu, potem lift wokół lokalnej osi Y (część leży wzdłuż +X)."""
    piv = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(piv)
    if parent:
        piv.parent = parent
    piv.location = loc
    piv.rotation_euler = (0.0, lift, az)
    return piv


def attach(objs, piv, out):
    for o in objs:
        if o:
            o.parent = piv
            out.append(o)


def bell_claw(rng):
    """Pazur dzwonu w układzie zawiasu: wychodzi wzdłuż +X, schodzi w dół, koniec zawija się do osi (-X)."""
    b, d = Builder([]), Builder([])
    pts = curve(Vector((0, 0, 0)), Vector((0.2, 0, 0.02)), Vector((0.25, 0, -0.44)), Vector((0.03, 0, -0.5)), 14)

    def col(u, v, p):
        k = lerp3(SNA["claw_a"], SNA["claw_b"], u)
        if abs(math.sin(u * 7 * math.pi)) > 0.94:
            k = k * 0.8
        return (k.x, k.y, k.z, 0.0)
    if GAME:
        pts = pts[::2] + [pts[-1]]
    tube(b, pts, [0.02 - 0.015 * i / (len(pts) - 1) for i in range(len(pts))], "FPShell", seg=seg_n(10), color=col, wobble=0.05)
    for i in range(3, 13, 2):
        p = al.along(pts, i / 13)
        inward = (Vector((-1, 0, -0.35)) + Vector((0, rng.uniform(-0.3, 0.3), 0))).normalized()
        sk.cone(b, p, p + inward * rng.uniform(0.035, 0.05), 0.007, "FPTooth", seg=seg_n(6))
    speck(d, pts[-1], 0.014, "FPCoral")
    return [fin(b, "ClawMesh", 1), fin(d, "ClawGlow")]


def snapper_bell(pose=0.0, seed=3):
    """Wariant A: dzwon na pastorale. Zwraca obiekty; Head = korona (gra może ją obracać do celu)."""
    rng = random.Random(seed)
    b, d = Builder([]), Builder([])
    root_bulb(b, 0.18, 0.15, SNA["stalk_a"], SNA["stalk_b"])
    for k in range(5):
        az = k * math.tau / 5 + 0.3
        leaf(b, Vector((0, 0, 0.06)), az, math.radians(rng.uniform(12, 25)), 0.42 * rng.uniform(0.85, 1.1), 0.07, "FPLeaf",
             SNA["leaf"], droop=1.3, thick=0.01, cup=0.2, ruffle=0.25, veins=11, seed=k,
             shape=lambda u: 0.55 + 0.45 * math.sin(math.pi * u) - 0.5 * u ** 4)
    up = curve(Vector((0, 0, 0.15)), Vector((0.02, 0, 0.6)), Vector((-0.02, 0.0, 1.05)), Vector((0, 0.06, 1.32)), 12)
    over = curve(up[-1], Vector((0, 0.14, 1.42)), Vector((0, 0.3, 1.38)), Vector((0, 0.36, 1.2)), 10)
    stem(b, up + over[1:], 0.04, 0.022, "FPStem", SNA["stalk_a"], SNA["stalk_b"], bands=14, wobble=0.07)
    objs = [fin(b, "SnapperBody", 1), fin(d, "SnapperBodyGlow")]
    head = bpy.data.objects.new("Head", None)
    bpy.context.scene.collection.objects.link(head)
    head.location = (0, 0.36, 1.18)
    # Kielich nad koroną i krótka błona między nasadami pazurów (podpowiada kształt dzwonu).
    hb, hd = Builder([]), Builder([])
    lathe(hb, [(0.0, 0.07), (0.05, 0.06), (0.075, 0.02), (0.07, -0.01)], "FPShell", seg=seg_n(24),
          color=lambda u, v, p: (*lerp3(SNA["stalk_b"], SNA["stalk_a"], u), 0.0))
    lathe(hb, [(0.07, -0.01), (0.1, -0.05), (0.14, -0.1)], "AlMembrane", seg=seg_n(24), color=lambda u, v, p: (*SNA["web"], 0.0))
    # Wabik: nitka z koralikami i świecąca kula.
    thread = curve(Vector((0, 0, -0.01)), Vector((0, 0, -0.08)), Vector((0, 0.01, -0.16)), Vector((0, 0.01, -0.24)), 6)
    tube(hb, thread, [0.003] * 6, "FPMouth", seg=seg_n(5))
    for zz in (-0.09, -0.15):
        speck(hd, Vector((0, 0.005, zz)), 0.009, "FPLure")
    sph(hd, thread[-1], 0.04, "FPLure", seg=12)
    attach([fin(hb, "Crown", 1), fin(hd, "CrownGlow")], head, objs)
    for k in range(6):
        # Spokój: korona rozchylona jak odwrócony kwiat; chwyt: pazury schodzą się w klatkę wokół wabika.
        piv = hinge("Claw%d" % k, head, (0, 0, -0.01), k * math.tau / 6 + 0.25, -0.62 * (1.0 - pose))
        attach(bell_claw(rng), piv, objs)
        objs.append(piv)
    objs.append(head)
    return objs


def ground_leaf(rng, k):
    """Liść wnyku w układzie zawiasu: leży wzdłuż +X, kolce na brzegach patrzą w górę i na zewnątrz."""
    b, d = Builder([]), Builder([])
    L, W = 0.46, 0.17
    shape = lambda u: math.sin(math.pi * min(1.0, u ** 0.75)) * (1.0 - 0.25 * u)
    c = leaf(b, Vector((0, 0, 0)), 0.0, math.radians(4), L, W, "FPLeaf", SNB["leaf"], droop=0.25, thick=0.016, cup=0.35,
             ruffle=0.08, veins=8, seed=k, shape=shape)
    for i in range(1, 12):
        u = i / 12
        p = c(u)
        w = W * shape(u)
        for side in (-1, 1):
            e = p + Y * side * w + Z * (0.35 * w)
            out = (Y * side * 0.8 + Z * 0.9 + X * 0.2).normalized()
            sk.cone(b, e, e + out * (0.03 + 0.03 * math.sin(math.pi * u)), 0.006, "FPTooth", seg=5)
    # Świecący pas żyłki środkowej (z bliska widać, że to część wabika).
    for i in range(2, 10):
        sk.lsphere(d, c(i / 11) + Z * 0.012, 0.007, "FPCoral", seg=6)
    return [fin(b, "Trap", 1), fin(d, "TrapGlow")]


def snapper_ground(pose=0.0, seed=4):
    """Wariant B: wnyk w ziemi. Leaf0..6 = zawiasy liści (chwyt podnosi je w stożek), Feelers = czułki."""
    rng = random.Random(seed)
    b, d = Builder([]), Builder([])
    lathe(b, [(0.0, 0.0), (0.12, 0.0), (0.1, 0.05), (0.04, 0.08), (0.0, 0.085)], "FPShell", seg=24,
          color=lambda u, v, p: (*lerp3(SNB["stalk_a"], SNB["inner"], u), 0.0))
    # Wabik: kępka świecących bulw na krótkich nóżkach i wieniec włosków.
    for k in range(6):
        a = k * math.tau / 6 + 0.4
        r = 0.025 if k % 2 else 0.045
        base = Vector((math.cos(a) * r, math.sin(a) * r, 0.07))
        top = base + Vector((math.cos(a) * 0.01, math.sin(a) * 0.01, 0.06 + 0.03 * (k % 2)))
        tube(b, [base, top], [0.006, 0.004], "FPStem", seg=6, color=lambda u, v, p: (*SNB["inner"], 0.0))
        sk.lsphere(d, top, 0.018, "FPLure", seg=10)
    for k in range(24):
        a = k * math.tau / 24
        p0 = Vector((math.cos(a) * 0.08, math.sin(a) * 0.08, 0.05))
        tube(b, [p0, p0 + Vector((math.cos(a) * 0.03, math.sin(a) * 0.03, 0.05))], [0.002, 0.001], "FPMouth", seg=4, cap_end=False)
    # Czułki-czujniki: cienkie, wygięte, z jarzącymi się końcami i drobnymi falbankami.
    for k in range(3):
        a = k * math.tau / 3 + 0.9
        h = Vector((math.cos(a), math.sin(a), 0))
        tall = (0.62, 0.74, 0.55)[k]
        pts = curve(Vector((0, 0, 0.06)) + h * 0.03, h * 0.08 + Z * tall * 0.5, h * 0.02 + Z * tall * 0.9, h * 0.12 + Z * tall, 12)
        stem(b, pts, 0.008, 0.003, "FPStem", SNB["stalk_a"], SNB["stalk_b"], bands=9, wobble=0.0)
        for u in (0.55, 0.75):
            at = al.along(pts, u)
            al.torus(b, at, X, Y, Z, 0.012, 0.003, "FPStem", nu=12, nv=4, color=lambda u_, v_, p: (*SNB["stalk_b"], 0.0))
        sk.lsphere(d, pts[-1], 0.016, "FPCoral", seg=8)
    objs = [fin(b, "SnapperBody", 1), fin(d, "SnapperBodyGlow")]
    for k in range(7):
        az = k * math.tau / 7
        piv = hinge("Leaf%d" % k, None, (math.cos(az) * 0.08, math.sin(az) * 0.08, 0.03), az, -1.2 * pose)
        attach(ground_leaf(rng, k), piv, objs)
        objs.append(piv)
    return objs


def snapper_a(stage, pose=0.0, seed=3):
    """Snapper (wybrany wariant A, dzwon) dla etapów 0..2. Etap 0: kiełek zgięty w mały pastorał z pąkiem.
    Etap 1: pastorał z zamkniętą, zwisającą koroną (pazury złożone jak pąk). Etap 2: dzwon (pose 0 = spokój, 1 = chwyt;
    do gry eksport w chwycie, gra sama rozchyla pazury)."""
    if stage == 2:
        return snapper_bell(pose, seed)
    rng = random.Random(seed + stage)
    b, d = Builder([]), Builder([])
    k = 0.45 if stage == 0 else 1.0
    root_bulb(b, 0.12 * k, 0.11 * k, SNA["stalk_a"], SNA["stalk_b"])
    for i in range(2 if stage == 0 else 4):
        az = i * math.tau / (2 if stage == 0 else 4) + 0.5
        leaf(b, Vector((0, 0, 0.04 * k)), az, math.radians(rng.uniform(15, 28)), (0.15 if stage == 0 else 0.32) * rng.uniform(0.9, 1.1),
             0.045 if stage == 0 else 0.06, "FPLeaf", SNA["leaf"], droop=1.6, thick=0.008, cup=0.2, ruffle=0.2, veins=8, seed=i,
             shape=lambda u: 0.55 + 0.45 * math.sin(math.pi * u) - 0.5 * u ** 4)
    top = 0.26 if stage == 0 else 0.86
    reach = 0.07 if stage == 0 else 0.2
    up = curve(Vector((0, 0, 0.1 * k)), Vector((0.01, 0, top * 0.45)), Vector((-0.01, 0, top * 0.8)), Vector((0, reach * 0.2, top)), 10)
    over = curve(up[-1], Vector((0, reach * 0.45, top * 1.07)), Vector((0, reach * 0.9, top * 1.04)), Vector((0, reach, top * 0.92)), 8)
    stem(b, up + over[1:], 0.014 if stage == 0 else 0.03, 0.008 if stage == 0 else 0.018, "FPStem", SNA["stalk_a"], SNA["stalk_b"],
         bands=8 if stage == 0 else 12, wobble=0.06)
    hang = Vector((0, reach, top * 0.92))
    if stage == 0:
        sph(b, hang - Z * 0.03, 0.028, "FPShell", scale=(0.9, 0.9, 1.3), seg=12,
            color=lambda u, v, p: (*lerp3(SNA["claw_b"], SNA["stalk_b"], u), 0.0))
        return [fin(b, "SN0", 1), fin(d, "SN0d")]
    # Pąk: kielich i sześć złożonych pazurów, jasne końce zebrane w szpic.
    lathe(b, [(0.0, 0.05), (0.035, 0.04), (0.05, 0.01), (0.045, -0.01)], "FPShell", Matrix.Translation(hang), seg=seg_n(20),
          color=lambda u, v, p: (*lerp3(SNA["stalk_b"], SNA["stalk_a"], u), 0.0))

    def bud(u, v):
        a = v * math.tau
        r = 0.055 * math.sin(math.pi * min(1.0, 0.15 + u * 0.95)) * (1.0 + 0.12 * math.cos(a * 6))
        return hang + Vector((math.cos(a) * r, math.sin(a) * r, -0.01 - u * 0.26))

    def bcol(u, v, p):
        kk = lerp3(SNA["claw_a"], SNA["claw_b"], u)
        if math.cos(v * math.tau * 6) > 0.85:
            kk = kk * 0.7
        return (kk.x, kk.y, kk.z, 0.0)
    b.grid(bud, 10 if GAME else 18, seg_n(36), "FPShell", color=bcol)
    speck(d, hang - Z * 0.275, 0.012, "FPCoral")
    return [fin(b, "SN1", 1), fin(d, "SN1d")]


SPECIES = [
    ("Voidberry", "voidberry", voidberry),
    ("Crystal Bloom", "crystal_bloom", crystal_bloom),
    ("Snapper", "snapper", snapper_a),
]

# ------------------------------------------------------------------ druga partia upraw (szkice): Boomshroom, Mistbloom,
# Moonpetal, Honeybell, Glade Bloom. Bez twarzy; ruchome węzły jak dziś: Boomshroom "Cap" (gra ściska go przy wybuchu),
# Mistbloom "Orbs" (gra obraca krople wokół pęcherza). Moonpetal i Honeybell świecą tylko nocą (PlantData.night_glow).

al.add("FPEmber", fp.glow("FPEmber", (1.0, 0.55, 0.2), (1.0, 0.45, 0.12), 4.5, 4.5))
al.add("FPMist", fp.glow("FPMist", (0.7, 0.92, 1.0), (0.55, 0.9, 1.0), 3.5, 3.5))
al.add("FPMoon", fp.glow("FPMoon", (0.86, 0.8, 1.0), (0.78, 0.66, 1.0), 2.5, 1.2))
al.add("FPPearl", fp.glow("FPPearl", (1.0, 0.98, 0.94), (0.95, 0.92, 1.0), 4.0, 4.0))
al.add("FPHoney", fp.glow("FPHoney", (1.0, 0.62, 0.15), (1.0, 0.58, 0.12), 3.0, 1.0))
al.add("FPPollen", fp.glow("FPPollen", (1.0, 0.85, 0.3), (1.0, 0.8, 0.25), 5.0, 5.0))
_sac = al.add("FPSac", fp.plain("FPSac", (1, 1, 1), 0.15))
next(n for n in _sac.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Alpha"].default_value = 0.45

BS = {"cap_a": rgb("efe0c2"), "cap_b": rgb("e69a5a"), "seam": rgb("8a4a26"), "stem_a": rgb("d9ccb4"), "stem_b": rgb("f4ecdd"),
      "volva": rgb("a8865e")}
MB = {"leaf": (rgb("2f5f7a"), rgb("8cc6e0"), rgb("d8f2ff"), rgb("1f4258")), "stem_a": rgb("2e536a"), "stem_b": rgb("9fd0e4"),
      "sac": rgb("bfe8ff"), "rib": rgb("e6f7ff")}
MP = {"leaf": (rgb("12302c"), rgb("1f5a50"), rgb("6c6aa8"), rgb("b9c3d8")), "stem_a": rgb("1d3b36"), "stem_b": rgb("4f7f74"),
      "petal": (rgb("e6dcff"), rgb("c7b4ff"), rgb("9a86e8"), rgb("f3eeff"))}
HB = {"leaf": (rgb("2c4f17"), rgb("7fb03a"), rgb("c9d96a"), rgb("1e3810")), "leaf2": (rgb("3a5e1a"), rgb("9cc24a"), rgb("e0c36a"), rgb("27420f")),
      "stem_a": rgb("3d5a1c"), "stem_b": rgb("a8b85a"), "bell_a": rgb("ffb347"), "bell_b": rgb("c86a12")}
GB = {"leaf": (rgb("2f7a2a"), rgb("8fd65a"), rgb("e7f08a"), rgb("1f5a1c")), "stem_a": rgb("3f6a24"), "stem_b": rgb("a6c95a"),
      "core": rgb("ff9a2a")}


# ---- Boomshroom: pękata purchawka pod ciśnieniem

def bs_cap(b, d, rr, rng, lobes=8):
    """Kapelusz w układzie węzła Cap (podstawa kapelusza w 0): płaty, jarzące się szwy, otwory na czubku, spód z blaszkami."""
    H = rr * 1.05

    def deform(p, u, v):
        a = v * math.tau
        k = 1 + 0.1 * math.cos(a * lobes)
        return Vector((p.x * k, p.y * k, p.z))

    def col(u, v, p):
        a = v * math.tau
        seam = (1 - math.cos(a * lobes)) * 0.5
        kk = lerp3(BS["cap_a"], BS["cap_b"], seam * 0.8 + 0.2 * (1 - u))
        kk = kk * (0.92 + 0.16 * (pnoise(p * 25.0) * 0.5 + 0.5))
        return (kk.x, kk.y, kk.z, 0.0)
    lathe(b, [(rr * 0.25, 0.0), (rr * 0.85, H * 0.12), (rr, H * 0.42), (rr * 0.85, H * 0.78), (rr * 0.45, H * 0.97), (0.0, H)],
          "FPShell", seg=seg_n(48), color=col, deform=deform)
    # Spód: blaszki pod kapeluszem (jasne promienie).
    lathe(b, [(rr * 0.25, 0.0), (rr * 0.6, -0.01), (rr * 0.84, H * 0.1)], "FPShell", seg=seg_n(48),
          color=lambda u, v, p: (*(BS["seam"] if math.cos(v * math.tau * 40) > 0.3 else BS["cap_a"] * 0.8), 0.0), flip=True)
    # Szwy: jarzące się żyłki między płatami, od dołu do czubka.
    for k in range(lobes):
        a = (k + 0.5) * math.tau / lobes
        pts = []
        for i in range(9):
            t = i / 8
            r = rr * (0.85 + 0.15 * math.sin(math.pi * min(1.0, t * 1.2))) * (1.0 - 0.55 * t ** 2) * 0.9 + 0.004
            z = H * (0.12 + 0.82 * t)
            pts.append(Vector((math.cos(a) * r, math.sin(a) * r, z)))
        tube(d, pts, [0.008] * len(pts), "FPEmber", seg=seg_n(6), cap_end=False)
    # Otwory na czubku: wałeczki ze świecącym środkiem.
    for k in range(5):
        a = k * math.tau / 5 + 0.3
        c = Vector((math.cos(a) * rr * 0.32, math.sin(a) * rr * 0.32, H * 0.93))
        al.torus(b, c, X, Y, (c - Vector((0, 0, H * 0.3))).normalized(), 0.022, 0.008, "FPShell", nu=seg_n(14), nv=6,
                 color=lambda u, v, p: (*BS["cap_b"], 0.0))
        speck(d, c, 0.014, "FPEmber")


def boomshroom(stage, seed=21):
    rng = random.Random(seed)
    b, d = Builder([]), Builder([])
    if stage == 0:
        lathe(b, [(0.0, 0.0), (0.03, 0.01), (0.028, 0.07)], "FPStem", seg=seg_n(16), color=lambda u, v, p: (*BS["stem_a"], 0.0))
        cb, cd = Builder([]), Builder([])
        bs_cap(cb, cd, 0.055, rng, lobes=6)
        caps = [o for o in (fin(cb, "BS0cap", 1), fin(cd, "BS0capd")) if o]
        for o in caps:
            o.location = (0, 0, 0.06)
        return [fin(b, "BS0", 1)] + caps
    big = stage == 2
    s = 1.15 if big else 0.65
    # Pochwa (volva) z postrzępionym brzegiem.

    def jag(p, u, v):
        a = v * math.tau
        return Vector((p.x, p.y, p.z + u * 0.03 * s * math.sin(a * 9 + 1.3) * (1 if u > 0.8 else 0)))
    lathe(b, [(0.0, 0.0), (0.16 * s, 0.01), (0.19 * s, 0.07 * s), (0.17 * s, 0.13 * s)], "FPShell", seg=seg_n(32),
          color=lambda u, v, p: (*(BS["volva"] * (0.85 + 0.25 * u)), 0.0), deform=jag)
    stem_top = 0.6 * s if big else 0.32

    def scales(u, v, p):
        kk = lerp3(BS["stem_a"], BS["stem_b"], u)
        if (u * 9 + math.sin(v * math.tau * 3) * 0.3) % 1.0 < 0.12:
            kk = kk * 0.8
        return (kk.x, kk.y, kk.z, 0.0)
    lathe(b, [(0.11 * s, 0.05 * s), (0.1 * s, stem_top * 0.4), (0.08 * s, stem_top * 0.8), (0.085 * s, stem_top)], "FPStem",
          seg=seg_n(24), color=scales)
    if big:
        # Pierścień (annulus) z opadającą falbaną.
        lathe(b, [(0.085, stem_top * 0.75), (0.14, stem_top * 0.72), (0.16, stem_top * 0.62)], "FPShell", seg=seg_n(32),
              color=lambda u, v, p: (*BS["stem_b"], 0.0),
              deform=lambda p, u, v: Vector((p.x, p.y, p.z - u * 0.012 * math.sin(v * math.tau * 11))))
        for k in range(3):
            a = k * 2.1 + 0.4
            c = Vector((math.cos(a) * 0.36, math.sin(a) * 0.36, 0.05))
            sph(b, c, 0.05 + 0.015 * k, "FPShell", scale=(1, 1, 0.85), seg=14,
                color=lambda u, v, p: (*lerp3(BS["cap_a"], BS["cap_b"], (1 - math.cos(v * math.tau * 6)) * 0.4), 0.0))
    objs = [fin(b, "BS%d" % stage, 1), fin(d, "BS%dd" % stage)]
    cap = bpy.data.objects.new("Cap", None)
    bpy.context.scene.collection.objects.link(cap)
    cap.location = (0, 0, stem_top - 0.01)
    cb, cd = Builder([]), Builder([])
    if big:
        bs_cap(cb, cd, 0.44, rng)
    else:
        # Zamknięte jajo kapelusza, szwy ledwo widoczne.
        bs_cap(cb, cd, 0.17, rng, lobes=7)
    attach([fin(cb, "CapMesh", 1), fin(cd, "CapGlow")], cap, objs)
    objs.append(cap)
    return objs


# ---- Mistbloom: pęcherz mgły z owocem, krążące krople

def mist_sac(b, d, top, r, h, fruit=True):
    """Przezroczysty pęcherz z żebrami zwisający pod top; w środku świecący owoc."""
    c0 = top - Z * 0.02
    lathe(b, [(0.0, 0.0), (r * 0.55, -h * 0.08), (r, -h * 0.4), (r * 0.85, -h * 0.75), (r * 0.3, -h * 0.97), (0.0, -h)], "FPSac",
          Matrix.Translation(c0), seg=seg_n(28), color=lambda u, v, p: (*MB["sac"], 0.0))
    for k in range(6):
        a = k * math.tau / 6
        pts = []
        for i in range(9):
            t = i / 8
            rr = r * (math.sin(math.pi * min(1.0, 0.05 + t * 0.98)) * 1.02) + 0.003
            pts.append(c0 + Vector((math.cos(a) * rr, math.sin(a) * rr, -h * t)))
        tube(b, pts, [0.004] * len(pts), "FPStem", seg=seg_n(5), cap_end=False, color=lambda u, v, p: (*MB["rib"], 0.0))
    lathe(b, [(0.0, 0.02), (r * 0.5, 0.0), (r * 0.6, -0.02)], "FPStem", Matrix.Translation(c0), seg=seg_n(16),
          color=lambda u, v, p: (*MB["stem_a"], 0.0))
    if fruit:
        sph(d, c0 - Z * h * 0.5, r * 0.45, "FPMist", seg=14)
    return c0 - Z * h * 0.5


def mistbloom(stage, seed=31):
    rng = random.Random(seed)
    b, d = Builder([]), Builder([])
    if stage == 0:
        for k in range(2):
            leaf(b, Vector((0, 0, 0.02)), k * math.pi + 0.3, math.radians(55), 0.2, 0.03, "FPLeaf", MB["leaf"], droop=2.2,
                 thick=0.006, cup=0.2, ruffle=0.3, veins=0, seed=k)
        speck(d, Vector((0, 0, 0.16)), 0.02, "FPMist")
        return [fin(b, "MB0", 1), fin(d, "MB0d")]
    big = stage == 2
    for k in range(12 if big else 7):
        az = k * math.tau / (12 if big else 7) + rng.uniform(-0.2, 0.2)
        leaf(b, Vector((0, 0, 0.02)), az, math.radians(rng.uniform(45, 70)), (0.7 if big else 0.4) * rng.uniform(0.8, 1.1),
             0.055, "FPLeaf", MB["leaf"], droop=1.3, thick=0.007, cup=0.25, ruffle=0.3, veins=0, seed=k,
             shape=lambda u: 0.7 + 0.3 * math.sin(math.pi * u) - 0.6 * u ** 3)
    top = 1.15 if big else 0.6
    pts = curve(Vector((0, 0, 0.02)), Vector((0.05, 0, top * 0.4)), Vector((-0.04, 0.02, top * 0.8)), Vector((0.02, 0.0, top)), 14)
    stem(b, pts, 0.02 if big else 0.014, 0.012, "FPStem", MB["stem_a"], MB["stem_b"], bands=9, wobble=0.04)
    for j, u in enumerate((0.35, 0.6) if big else (0.5,)):
        at = al.along(pts, u)
        leaf(b, at, j * 2.5 + 0.5, math.radians(40), 0.18, 0.03, "FPLeaf", MB["leaf"], droop=1.8, thick=0.005, cup=0.2,
             ruffle=0.25, veins=0, seed=j)
    hook = pts[-1] + Vector((0.06, 0, 0.04))
    stem(b, [pts[-1], pts[-1] + Vector((0.04, 0, 0.05)), hook, hook + Vector((0.02, 0, -0.03))], 0.012, 0.008, "FPStem",
         MB["stem_a"], MB["stem_b"], bands=2)
    center = mist_sac(b, d, hook + Vector((0.02, 0, -0.03)), 0.16 if big else 0.08, 0.38 if big else 0.18, fruit=big)
    if big:
        # Dwa mniejsze pęcherze na bocznych pędach (jeszcze bez owocu).
        for k, az in enumerate((2.2, 4.0)):
            h = Vector((math.cos(az), math.sin(az), 0))
            side_top = h * 0.2 + Z * (0.62 + 0.1 * k)
            sp = curve(al.along(pts, 0.3 + 0.1 * k), h * 0.1 + Z * 0.5, h * 0.18 + Z * (0.66 + 0.1 * k), side_top, 8)
            stem(b, sp, 0.01, 0.007, "FPStem", MB["stem_a"], MB["stem_b"], bands=5)
            mist_sac(b, d, side_top + h * 0.03, 0.07, 0.16, fruit=False)
            speck(d, side_top + h * 0.03 - Z * 0.09, 0.018, "FPMist")
    objs = [fin(b, "MB%d" % stage, 1), fin(d, "MB%dd" % stage)]
    if big:
        # Krążące krople w węźle Orbs (gra obraca go wokół pionu).
        orbs = bpy.data.objects.new("Orbs", None)
        bpy.context.scene.collection.objects.link(orbs)
        orbs.location = center
        ob = Builder([])
        for k in range(6):
            a = k * math.tau / 6
            sph(ob, Vector((math.cos(a) * 0.26, math.sin(a) * 0.26, 0.06 * math.sin(a * 2))), 0.022, "FPMist", scale=(1, 1, 1.25), seg=10)
        attach([fin(ob, "OrbsMesh", 1)], orbs, objs)
        objs.append(orbs)
    return objs


# ---- Moonpetal: liście-serca i kwiaty z płatków-sierpów

def heart(u):
    return math.sin(math.pi * min(1.0, u ** 0.55)) * (1.0 + 0.35 * math.exp(-((u - 0.18) / 0.12) ** 2)) * (1 - 0.15 * u)


def crescent(b, c, R, az, t0, t1, width, mat, palette, thick=0.006):
    """Sierp: łuk wokół środka c w pionowej płaszczyźnie kierunku az (kąty t0..t1 od poziomu), najszerszy w połowie."""
    h = Vector((math.cos(az), math.sin(az), 0))
    side = h.cross(Z)
    base_c, tip_c, edge_c, vein_c = palette

    def pos(u, v):
        t = t0 + (t1 - t0) * u
        rad = h * math.cos(t) + Z * math.sin(t)
        w = width * math.sin(math.pi * u) ** 0.8 + 0.002
        a = v * math.tau
        return c + rad * (R + math.sin(a) * thick - abs(math.cos(a)) * w * 0.35) + side * (math.cos(a) * w)

    def col(u, v, p):
        ac = abs(math.cos(v * math.tau))
        k = lerp3(base_c, tip_c, abs(u - 0.5) * 2)
        if ac > 0.85:
            k = lerp3(k, edge_c, (ac - 0.85) / 0.15)
        return (k.x, k.y, k.z, 0.0)
    b.grid(pos, 6 if GAME else 16, 8 if GAME else 14, mat, color=col)


def moon_flower(b, d, c, up, n=3, size=1.0, open_k=1.0, rng=None):
    """Kwiat-księżyc: świecąca perła objęta trzema sierpami; zamknięty (open_k 0) = sierpy ciasno wokół perły."""
    R = (0.07 + 0.03 * open_k) * size
    for k in range(n):
        az = k * math.tau / n + 0.3
        crescent(b, c, R, az, math.radians(-70), math.radians(95 - 20 * open_k), 0.05 * size, "FPMoon", MP["petal"])
    sph(d, c, 0.04 * size, "FPPearl", seg=14)
    sph(b, c - Z * R * 1.05, 0.016 * size, "FPStem", seg=8, color=lambda u, v, p: (*MP["stem_b"], 0.0))
    for k in range(5 if open_k > 0.5 else 0):
        a = k * math.tau / 5
        speck(d, c + Vector((math.cos(a) * R * 1.5, math.sin(a) * R * 1.5, R * 0.9 + 0.02 * (k % 2))), 0.006, "FPPearl")


def moonpetal(stage, seed=41):
    rng = random.Random(seed)
    b, d = Builder([]), Builder([])
    if stage == 0:
        for k in range(2):
            leaf(b, Vector((0, 0, 0.02)), k * math.pi + 0.7, math.radians(25), 0.13, 0.06, "FPLeaf", MP["leaf"], droop=1.5,
                 thick=0.006, cup=0.3, veins=6, seed=k, shape=heart)
        sph(d, Vector((0, 0, 0.06)), 0.015, "FPPearl", seg=10)
        return [fin(b, "MP0", 1), fin(d, "MP0d")]
    big = stage == 2
    for k in range(8 if big else 6):
        az = k * math.tau / (8 if big else 6) + rng.uniform(-0.2, 0.2)
        leaf(b, Vector((0, 0, 0.03)), az, math.radians(rng.uniform(15, 30)), (0.36 if big else 0.26) * rng.uniform(0.85, 1.1),
             0.15 if big else 0.11, "FPLeaf", MP["leaf"], droop=1.0, thick=0.012, cup=0.35, ruffle=0.06, veins=9, seed=k, shape=heart)
    for k in range(3 if big else 2):
        az = k * math.tau / 3 + 0.8
        h = Vector((math.cos(az), math.sin(az), 0))
        tall = (rng.uniform(0.9, 1.25) if big else rng.uniform(0.5, 0.65))
        p3 = h * 0.22 + Z * tall
        pts = curve(Vector((0, 0, 0.03)), h * 0.02 + Z * tall * 0.5, h * 0.1 + Z * tall * 1.02, p3, 12)
        stem(b, pts, 0.014, 0.008, "FPStem", MP["stem_a"], MP["stem_b"], bands=7, wobble=0.03)
        leaf(b, al.along(pts, 0.45), az + 1.6, math.radians(30), 0.14, 0.05, "FPLeaf", MP["leaf"], droop=1.4, thick=0.006,
             cup=0.3, veins=5, seed=k, shape=heart)
        moon_flower(b, d, p3 + Z * 0.1, Z, size=1.0 if big else 0.75, open_k=1.0 if big else 0.0, rng=rng)
    return [fin(b, "MP%d" % stage, 1), fin(d, "MP%dd" % stage)]


# ---- Honeybell: kępa źdźbeł, łodygi-laski z bursztynowymi dzwonkami i kroplą miodu

def honey_bell(b, d, at, d_out, s=1.0):
    prof = [(0.0, 0.0), (0.02 * s, -0.008 * s), (0.045 * s, -0.04 * s), (0.055 * s, -0.08 * s), (0.068 * s, -0.1 * s), (0.056 * s, -0.096 * s)]
    tilt = Matrix.Rotation(0.2, 4, Vector((-d_out.y, d_out.x, 0)))

    def col(u, v, p):
        kk = lerp3(HB["bell_a"], HB["bell_b"], u)
        if math.cos(v * math.tau * 6) > 0.7:
            kk = kk * 0.82
        return (kk.x, kk.y, kk.z, 0.0)
    lathe(b, prof, "FPShell", Matrix.Translation(at) @ tilt, seg_n(18), col,
          lambda p, u, v: p + Vector((0, 0, 0.007 * s * math.sin(v * math.tau * 6) * u)))
    lathe(d, [(0.0, -0.004 * s), (0.04 * s, -0.04 * s), (0.05 * s, -0.085 * s)], "FPHoney", Matrix.Translation(at) @ tilt, seg_n(14))
    tube(b, [at - Z * 0.02 * s, at - Z * 0.09 * s], [0.004, 0.003], "FPHoney", seg=seg_n(5))
    sph(d, at - Z * (0.115 * s), 0.013 * s, "FPHoney", scale=(1, 1, 1.45), seg=10)


def honeybell(stage, seed=51):
    rng = random.Random(seed)
    b, d = Builder([]), Builder([])
    n_grass = (4, 12, 18)[stage]
    for k in range(n_grass):
        az = k * math.tau / n_grass + rng.uniform(-0.25, 0.25)
        L = (0.16, 0.36, 0.5)[stage] * rng.uniform(0.8, 1.15)
        leaf(b, Vector((0, 0, 0.01)), az, math.radians(rng.uniform(55, 75)), L, 0.028 if stage else 0.016, "FPLeaf",
             HB["leaf"] if k % 2 else HB["leaf2"], droop=0.65 / max(L, 0.1), thick=0.004, cup=0.35, ruffle=0.05, veins=0, seed=k,
             shape=lambda u: 0.8 * (1 - u) ** 0.6 + 0.2)
    if stage == 0:
        stem(b, [Vector((0, 0, 0)), Vector((0.01, 0, 0.08)), Vector((0.02, 0, 0.12))], 0.006, 0.004, "FPStem", HB["stem_a"], HB["stem_b"], bands=2)
        sph(b, Vector((0.02, 0, 0.13)), 0.015, "FPShell", scale=(1, 1, 1.3), seg=10, color=lambda u, v, p: (*HB["bell_a"], 0.0))
        return [fin(b, "HB0", 1), fin(d, "HB0d")]
    big = stage == 2
    for k in range(7 if big else 4):
        az = k * math.tau / (7 if big else 4) + rng.uniform(-0.3, 0.3)
        h = Vector((math.cos(az), math.sin(az), 0))
        tall = (rng.uniform(0.6, 0.85) if big else rng.uniform(0.34, 0.46))
        top = h * 0.16 + Z * tall
        hook = top + h * 0.08 + Z * 0.02
        pts = curve(h * 0.02, h * 0.03 + Z * tall * 0.6, top - h * 0.02, top, 8) + [hook, hook + h * 0.02 - Z * 0.035]
        stem(b, pts, 0.008, 0.005, "FPStem", HB["stem_a"], HB["stem_b"], bands=5, wobble=0.0)
        if big:
            honey_bell(b, d, pts[-1], h, s=rng.uniform(1.1, 1.35))
        else:
            sph(b, pts[-1] - Z * 0.02, 0.022, "FPShell", scale=(1, 1, 1.35), seg=10,
                color=lambda u, v, p: (*lerp3(HB["bell_a"], HB["stem_b"], 0.4), 0.0))
    return [fin(b, "HB%d" % stage, 1), fin(d, "HB%dd" % stage)]


# ---- Glade Bloom: wachlarzowate liście, złote pompony pyłku

def fan_shape(u):
    return min(1.0, 0.15 + 1.6 * u ** 1.4) * (0.85 + 0.15 * math.sin(u * 30.0))


def pompom(b, d, c, r, n, rng):
    sph(b, c, r * 0.4, "FPShell", seg=12, color=lambda u, v, p: (*(GB["core"] * (0.8 + 0.4 * (pnoise(p * 80.0) * 0.5 + 0.5))), 0.0))
    for k in range(n):
        q = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.5, 1.0))).normalized()
        tip = c + q * r * rng.uniform(0.85, 1.05)
        tube(b, [c + q * r * 0.3, tip], [0.004, 0.002], "FPStem", seg=4, cap_end=False,
             color=lambda u, v, p: (*lerp3(GB["core"], rgb("ffcf4a"), u), 0.0))
        speck(d, tip, 0.008, "FPPollen")


def glade_bloom(stage, seed=61):
    rng = random.Random(seed)
    b, d = Builder([]), Builder([])
    n_fans = (2, 5, 7)[stage]
    for k in range(n_fans):
        az = k * math.tau / n_fans + rng.uniform(-0.2, 0.2)
        h = Vector((math.cos(az), math.sin(az), 0))
        L = (0.16, 0.36, 0.5)[stage] * rng.uniform(0.85, 1.1)
        pet = curve(Vector((0, 0, 0.02)), h * L * 0.2 + Z * L * 0.35, h * L * 0.45 + Z * L * 0.4, h * L * 0.55 + Z * L * 0.3, 6)
        stem(b, pet, 0.008, 0.005, "FPStem", GB["stem_a"], GB["stem_b"], bands=2)
        leaf(b, pet[-1], az, math.radians(10), L * 0.7, L * 0.42, "FPLeaf", GB["leaf"], droop=0.9, thick=0.006, cup=0.3,
             ruffle=0.12, veins=12, seed=k, shape=fan_shape)
    if stage == 0:
        return [fin(b, "GB0", 1), fin(d, "GB0d")]
    big = stage == 2
    for k in range(3 if big else 2):
        az = k * math.tau / 3 + 0.4
        h = Vector((math.cos(az), math.sin(az), 0))
        tall = (rng.uniform(0.85, 1.1) if big else rng.uniform(0.45, 0.55))
        p3 = h * 0.18 + Z * tall
        pts = curve(Vector((0, 0, 0.02)), h * 0.12 + Z * tall * 0.3, -h * 0.05 + Z * tall * 0.75, p3, 14)
        stem(b, pts, 0.012, 0.007, "FPStem", GB["stem_a"], GB["stem_b"], bands=6, wobble=0.04)
        # Zwinięta wąsik-spirala w połowie łodygi.
        at = al.along(pts, 0.5)
        tip = spiral_tip(at, h.cross(Z), 0.04, 1.3, 12)
        stem(b, [at] + tip, 0.004, 0.002, "FPStem", GB["stem_a"], GB["stem_b"], bands=3, wobble=0.0)
        if big:
            pompom(b, d, p3 + Z * 0.1, 0.17, 24 if GAME else 56, rng)
            for m in range(6):
                q = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(0.2, 1.2)))
                speck(d, p3 + Z * 0.1 + q * 0.3, 0.008, "FPPollen")
        else:
            sph(b, p3 + Z * 0.03, 0.035, "FPLeaf", scale=(1, 1, 1.2), seg=12, color=lambda u, v, p: (*GB["stem_b"], 0.0))
            for m in range(4):
                a = m * math.tau / 4
                leaf(b, p3, a, math.radians(60), 0.05, 0.02, "FPLeaf", GB["leaf"], droop=0.5, thick=0.003, cup=0.3, veins=0, seed=m)
    return [fin(b, "GB%d" % stage, 1), fin(d, "GB%dd" % stage)]


SPECIES2 = [
    ("Boomshroom", "boomshroom", boomshroom),
    ("Mistbloom", "mistbloom", mistbloom),
    ("Moonpetal", "moonpetal", moonpetal),
    ("Honeybell", "honeybell", honeybell),
    ("Glade Bloom", "glade_bloom", glade_bloom),
]

# ------------------------------------------------------------------ arkusze


def import_old_stages(pid, base_x, y, gap, yaw=0.0):
    """Dzisiejszy model: trzy etapy obok siebie (węzły <id>_stage0..2); paszcza Snappera otwarta jak w grze."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(al.ROOT, "art", "models", "plants", pid + ".glb"))
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        n = o.name.split(".")[0]
        if n.startswith(pid + "_stage"):
            k = int(n[-1])
            o.location = (base_x + k * gap, y, 0)
            o.rotation_euler.z = yaw
        elif n in ("JawTop", "JawBottom"):
            o.rotation_euler.x = JAW_OPEN if n == "JawTop" else -JAW_OPEN
    al.track(new)


def place_new(make, stage, loc, yaw=0.0):
    objs = [o for o in make(stage) if o]
    roots = [o for o in objs if o.parent is None]
    al.put(roots, loc, yaw)
    al.track([o for o in objs if o not in roots])


def sheet_compare(species):
    """Osobny kadr na gatunek, jeden rząd: farmer dla skali, dzisiejsze etapy 0..2 (jeśli gatunek ma model), potem propozycja."""
    gap, shift = 1.05, 3.6
    for title, pid, make in species:
        g = al.ground(color_a=(0.36, 0.42, 0.3), color_b=(0.33, 0.39, 0.28))
        yaw = math.pi + 0.5 if pid == "snapper" else 0.5
        al.farmer((-1.3, 0.3, 0), -0.4)
        has_old = os.path.exists(os.path.join(al.ROOT, "art", "models", "plants", pid + ".glb"))
        if has_old:
            import_old_stages(pid, 0.0, 0.0, gap, yaw)
        for k in range(3):
            place_new(make, k, (shift + k * gap, 0.0, 0), yaw)
        al.label("dziś" if has_old else "dziś: bez modelu (bryły w grze)", (gap, -1.0, 0.02), 0.2 if has_old else 0.14)
        al.label("propozycja", (shift + gap, -1.0, 0.02), 0.2)
        al.label(title, (2.3, -1.0, 1.75), 0.22)
        al.mood("day")
        al.shot("farm_plants_1_%s.png" % pid, (2.3, -6.4, 2.3), (2.3, 0.2, 0.55), 27, res=(2200, 1100))
        al.wipe()
        bpy.data.objects.remove(g, do_unlink=True)


def sheet_close(kinds, species, name="farm_plants_3_close"):
    g = al.ground(color_a=(0.36, 0.42, 0.3), color_b=(0.33, 0.39, 0.28))
    al.farmer((-1.3, 0.6, 0), -0.5)
    for i, (title, pid, make) in enumerate(species):
        place_new(make, 2, (i * 1.35, 0, 0), 0.6 if pid != "snapper" else math.pi + 0.35)
    mid = (len(species) - 1) * 1.35 / 2 - 0.3
    dist = 2.6 + 0.8 * len(species)
    lens = 40 if len(species) <= 3 else 30
    for kind in kinds:
        al.mood(kind)
        al.shot("%s%s.png" % (name, "" if kind == "day" else "_night"), (mid, -dist, 2.0), (mid, 0, 0.6), lens, res=(2200, 1200))
    al.wipe()
    bpy.data.objects.remove(g, do_unlink=True)


def sheet_snapper(kinds):
    """Nowy Snapper do wyboru: wariant A (dzwon) i B (wnyk), każdy w spokoju i w chwycie, farmer dla skali."""
    g = al.ground(color_a=(0.36, 0.42, 0.3), color_b=(0.33, 0.39, 0.28))
    al.farmer((-1.4, 0.3, 0), -0.4)
    for make, pose, x, yaw in ((snapper_bell, 0.0, -0.1, -math.pi / 2), (snapper_bell, 1.0, 1.25, -math.pi / 2),
                               (snapper_ground, 0.0, 3.2, 0.3), (snapper_ground, 1.0, 4.55, 0.3)):
        place_new(lambda _k, make=make, pose=pose: make(pose), 2, (x, 0.0, 0), yaw)
    al.label("A: dzwon", (0.75, -1.0, 1.75), 0.2)
    al.label("B: wnyk w ziemi", (3.9, -1.0, 1.75), 0.2)
    for text, x in (("spokój", 0.2), ("chwyt", 1.55), ("spokój", 3.2), ("chwyt", 4.55)):
        al.label(text, (x, -1.0, 0.02), 0.16)
    for kind in kinds:
        al.mood(kind)
        al.shot("farm_plants_4_snapper%s.png" % ("" if kind == "day" else "_night"), (2.0, -6.2, 2.1), (2.0, 0.2, 0.6), 27,
                res=(2200, 1100))
    al.mood("day")
    al.shot("farm_plants_5_snapper_a.png", (0.9, -2.9, 1.5), (0.75, 0.0, 0.95), 40, res=(1800, 1200))
    al.shot("farm_plants_5_snapper_b.png", (3.85, -2.2, 1.15), (3.85, 0.0, 0.2), 40, res=(1800, 1200))
    al.wipe()
    bpy.data.objects.remove(g, do_unlink=True)


def main():
    al.setup()
    if "compare" in SHEETS:
        sheet_compare(SPECIES)
    kinds = [k for k in ("day", "night") if ("close" in SHEETS and k == "day") or (k in SHEETS)]
    if kinds:
        sheet_close(kinds, SPECIES)
    if "batch2" in SHEETS:
        sheet_compare(SPECIES2)
        sheet_close(["day", "night"], SPECIES2, "farm_plants_7_close2")
    if "snapper" in SHEETS:
        sheet_snapper(["day", "night"])
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(al.ROOT, "art", "source", "farm_plants_sketch.blend"))


if __name__ == "__main__":
    main()
