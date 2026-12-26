"""Olbrzymie drzewa Bagien Mgieł (Mire Titan): bryła do szkicu (mist_marsh_sketch.py), później podstawa modelu do gry.

Pomysł autora (2026-11-25): kilka OGROMNYCH drzew, tak wielkich, że gracz chodzi po ich korzeniach i gałęziach.
Mire Titan to obcy, żywy cypryś bagienny:
  - pień 15-20 m średnicy u dołu (żłobiony przyporami), zwęża się i ginie w koronie; całość 70-95 m,
  - korzenie-mosty: 8-11 grubych korzeni wychodzi z pnia na wysokości 7-15 m, wije się łukiem nad wodą
    i wbija w bagno 35-60 m dalej (po wierzchu da się chodzić, pod łukami brodzić),
  - schody z hub: wielkie, płaskie huby (półki 4-5 m) wiją się spiralą po pniu od korzeni do pierwszego piętra konarów,
  - konary w trzech piętrach (najniższe 28-40 m nad wodą, grube jak droga, prawie poziome; wyższe krótsze i stromsze),
    korona szeroka i płaska u góry; liście w gęstych kępach (oliwkowa zieleń z rdzą),
  - z konarów zwisają długie brody mchu z miodowymi kroplami,
  - dziupla w pniu przy najniższych konarach (świeci; w planie etapu: projekt Waders),
  - wierzchy korzeni i konarów porasta zielony mech: ścieżka czyta się z daleka.
Układ: Z w górę, woda na Z = 0, `ground(x, y)` = wysokość terenu.
"""
import math, random
from mathutils import Vector, Matrix
from mathutils.noise import noise as pnoise

import forest_props as fp

SPHERE = [(0.0, -1.0), (0.5, -0.87), (0.87, -0.5), (1.0, 0.0), (0.87, 0.5), (0.5, 0.87), (0.0, 1.0)]


def clamp01(x):
    return 0.0 if x < 0 else (1.0 if x > 1 else x)


def lerp(a, b, t):
    return a + (b - a) * t


def _bark(u, v, p):
    """Żywa kora: szarobrązowa, pionowe bruzdy, porosty, zielone smugi mchu, mokry pas przy wodzie."""
    n = pnoise(Vector((p.x * 0.3, p.y * 0.3, p.z * 0.1)))
    c = Vector((0.15, 0.12, 0.095)) * (0.75 + 0.45 * n)
    furrow = pnoise(Vector((p.x * 1.4, p.y * 1.4, p.z * 0.07)))
    c *= 0.7 + 0.4 * clamp01(0.5 + furrow)
    lich = pnoise(p * 0.12 + Vector((3.0, 1.0, 2.0)))
    if lich > 0.25:
        c = c.lerp(Vector((0.36, 0.37, 0.3)), min(1.0, (lich - 0.25) * 3) * 0.45)
    moss = pnoise(Vector((p.x * 0.2, p.y * 0.2, p.z * 0.04 + 5.0)))
    if moss > 0.15:
        c = c.lerp(Vector((0.13, 0.19, 0.06)), min(1.0, (moss - 0.15) * 2.5) * 0.7)
    if p.z < 1.5:
        c = c.lerp(Vector((0.05, 0.07, 0.035)), clamp01((1.5 - p.z) / 1.5) * 0.8)
    return (c.x, c.y, c.z, 0.0)


def _sample(pts, radii, u):
    fi = u * (len(pts) - 1)
    i = min(int(fi), len(pts) - 2)
    k = fi - i
    return pts[i].lerp(pts[i + 1], k), radii[i] + (radii[i + 1] - radii[i]) * k


def moss_tops(obj, threshold=0.5, color=(0.1, 0.15, 0.045)):
    """Mech na wierzchu (wierzchołki zwrócone w górę, płynnie): ścieżki po korzeniach i konarach widać z daleka."""
    me = obj.data
    if "Col" not in me.color_attributes:
        return
    col = me.color_attributes["Col"]
    mc = Vector(color)
    for loop in me.loops:
        v = me.vertices[loop.vertex_index]
        up = v.normal.z
        if up < threshold:
            continue
        k = clamp01((up - threshold) / (1 - threshold)) ** 0.8 * 0.85
        n = pnoise(Vector(v.co) * 0.5)
        k *= 0.7 + 0.3 * clamp01(0.5 + n)
        c = col.data[loop.index].color
        base = Vector((c[0], c[1], c[2]))
        m = base.lerp(mc * (0.85 + 0.35 * clamp01(0.5 + n)), k)
        col.data[loop.index].color = (m.x, m.y, m.z, c[3])


def trunk_radius(t, r0):
    """Promień pnia na wysokości względnej t: szeroka, żłobiona podstawa, potem zwęża się ku koronie."""
    return r0 * (1.0 + 0.95 * math.exp(-t * 12.0)) * (1.0 - 0.72 * t ** 1.1) + 0.3


def titan(b, leaves, cx, cy, ground, height=85.0, r0=8.0, seed=1, fast=False, beards=True, special=None,
          roots=True, shelf_rise=(1.4, 1.8)):
    """Buduje jedno drzewo. b: Builder kory, mchu i hub; leaves: Builder liści.
    special: [(koniec (x, y), rodzaj)] - korzenie celowe: "channel" (most przez kanał), "tree" (do sąsiada), "arena".
    roots=False: bez korzeni (model do gry: korzenie buduje gra pod losowy teren); shelf_rise: wysokość stopnia hub.
    Zwraca słownik z geometrią do kadrów i do gry: korzenie (w tym mosty), konary, półki hub, dziupla."""
    r = random.Random(seed)
    g0 = ground(cx, cy)
    base = Vector((cx, cy, min(g0, 0.0) - 1.5))
    H = height
    lean = Vector((r.uniform(-1, 1), r.uniform(-1, 1), 0)).normalized() * H * 0.035
    flutes = r.choice((7, 8, 9))
    twist = r.uniform(0.6, 1.2)
    t_top = 0.88          # pień kończy się w koronie

    def axis(t):
        wob = Vector((math.sin(t * 7 + seed), math.cos(t * 5 + seed * 1.7), 0)) * r0 * 0.12 * t
        return base + lean * t ** 1.5 + wob + Vector((0, 0, H * t))

    def surf(t, a, lift=0.0):
        """Punkt na korze pnia (wysokość względna t, kąt a), `lift` m nad korą."""
        rr = trunk_radius(t, r0)
        flute = 0.24 * (0.35 + 0.65 * math.exp(-t * 7.0))
        rr *= 1.0 + flute * math.cos(flutes * a + twist * t * 6.0) + 0.07 * pnoise(Vector((math.cos(a) * 2, math.sin(a) * 2, t * 16 + seed)))
        return axis(t) + Vector((math.cos(a), math.sin(a), 0)) * (rr + lift)

    def trunk(u, v):
        return surf(u * t_top, v * math.tau)

    b.grid(trunk, 44 if fast else 80, 48 if fast else 96, "Blackbark", color=_bark)

    out = {"center": Vector((cx, cy)), "height": H, "r0": r0, "roots": [], "bridges": [], "limbs": [], "shelves": [], "hollow": None,
           "tips": [], "scars": []}   # końce konarów i linie blizn: z nich gra buduje liście i blizny nowego wyglądu

    # --- korzenie-mosty: długie, kręte, z pnia łukiem nad wodą w bagno. Zwykłe rozchodzą się dookoła,
    # a "celowe" (special) biegną do wskazanych miejsc: przez kanał (most), do sąsiedniego olbrzyma, na brzeg areny.
    plans = []
    n_roots = r.randint(7, 9) if roots else 0
    for k in range(n_roots):
        a = k / n_roots * math.tau + r.uniform(-0.2, 0.2)
        reach = r.uniform(45.0, 80.0)
        plans.append((Vector((cx + math.cos(a) * reach, cy + math.sin(a) * reach)), "spread"))
    for end_xy, kind in (special or [] if roots else []):
        plans.append((Vector(end_xy), kind))
    for k, (end_xy, kind) in enumerate(plans):
        pts, radii = root_path(ground, axis, base, H, r0, Vector((cx, cy)), end_xy, kind, r)
        fp.tube(b, pts, radii, "Blackbark", seg=14 if fast else 24, color=_bark, cap_end=False, wobble=0.14, seed=seed + k)
        out["roots"].append((pts, radii))
        if kind == "channel":
            out["bridges"].append((pts, radii))
        if kind in ("tree", "arena", "channel") or (pts[-1] - pts[0]).length > 70:
            _vine(b, pts, radii, r, fast)  # pnącze owinięte spiralą wokół długich korzeni
        if kind == "spread" and r.random() < 0.5:  # odnoga korzenia
            u0 = r.uniform(0.35, 0.6)
            p0, rr0 = _sample(pts, radii, u0)
            dd = (pts[-1] - pts[0]).xy.normalized()
            a2 = math.atan2(dd.y, dd.x) + r.choice((-1, 1)) * r.uniform(0.45, 0.8)
            d2 = Vector((math.cos(a2), math.sin(a2), 0))
            L2 = r.uniform(14, 28)
            fork = []
            for i in range(8):
                u = i / 7
                q = p0 + d2 * L2 * u + Vector((-d2.y, d2.x, 0)) * 3.0 * math.sin(u * math.pi * 1.5)
                z = lerp(p0.z, ground(q.x, q.y) - 1.0, u ** 1.5) + 1.2 * math.sin(u * math.pi)
                fork.append(Vector((q.x, q.y, z)))
            fp.tube(b, fork, [rr0 * (0.75 - 0.55 * i / 7) for i in range(8)], "Blackbark", seg=12, color=_bark,
                    cap_end=False, wobble=0.1, seed=seed + 50 + k)
        for i in range(r.randint(2, 6)):  # kolana korzeni wystające z wody
            u = r.uniform(0.55, 1.0)
            p, _ = _sample(pts, radii, u)
            q = p + Vector((r.uniform(-7, 7), r.uniform(-7, 7), 0))
            gz = ground(q.x, q.y)
            if gz > 0.3:
                continue
            hk = r.uniform(0.6, 2.4) - gz
            s = r.uniform(0.5, 1.1)
            fp.lathe(b, [(0.6 * s, 0.0), (0.42 * s, hk * 0.35), (0.22 * s, hk * 0.8), (0.0, hk)], "Blackbark",
                     Matrix.Translation((q.x, q.y, gz - 0.3)), 10, _bark)

    # --- bioluminescencja (prośba autora 2026-11-25): blizny w korze, w dzień ledwo widoczne, nocą żarzą się
    # purpurą (w grze pulsują). Pęknięcia biegną po pniu w górę jak błyskawice i rozgałęziają się, wzdłuż korzeni
    # ciągną się żyły po boku.
    for k in range(r.randint(7, 11)):
        a = r.uniform(0, math.tau)
        z = r.uniform(2.0, 0.42 * H)
        length = r.uniform(8.0, 26.0)
        out["scars"].append(_scar_on_trunk(b, surf, base, H, a, z, length, r, depth=0))
    for k, (pts, radii) in enumerate(out["roots"]):
        if r.random() < 0.65:
            _scar_on_root(b, pts, radii, r)

    # --- konary w trzech piętrach: dolne długie i prawie poziome (do chodzenia), wyższe krótsze i stromsze
    tiers = [(0.34, 0.44, r.randint(5, 6), (30.0, 44.0), (2.3, 3.0), (0.02, 0.12)),
             (0.5, 0.64, r.randint(5, 7), (22.0, 32.0), (1.6, 2.2), (0.15, 0.32)),
             (0.68, 0.84, r.randint(5, 7), (13.0, 22.0), (1.0, 1.5), (0.3, 0.55))]
    tips = []
    a_off = r.uniform(0, math.tau)
    for ti, (tlo, thi, count, Lr, Rr, rise_r) in enumerate(tiers):
        for k in range(count):
            a = a_off + (k + 0.5 * ti) / count * math.tau + r.uniform(-0.25, 0.25)
            d = Vector((math.cos(a), math.sin(a), 0))
            t = r.uniform(tlo, thi)
            start = axis(t) + d * trunk_radius(t, r0) * 0.5
            L = r.uniform(*Lr)
            rad0 = r.uniform(*Rr)
            rise = r.uniform(*rise_r)
            pts, radii = [], []
            for i in range(9):
                u = i / 8
                p = start + d * (L * u) + Vector((0, 0, L * (rise * u - (0.16 if ti == 0 else 0.1) * u * u)))
                p += Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-0.3, 0.3))) * (0.9 * u)
                pts.append(p)
                radii.append(rad0 * (1 - 0.75 * u) + 0.2)
            fp.tube(b, pts, radii, "Blackbark", seg=12 if fast else 20, color=_bark, cap_end=True, wobble=0.1, seed=seed + 100 + ti * 10 + k)
            if ti == 0:
                out["limbs"].append((pts, radii))
            tips.append((pts[-1], ti))
            for j in range(r.randint(2, 4)):  # odnogi
                u0 = r.uniform(0.35, 0.9)
                p0, rr0 = _sample(pts, radii, u0)
                a2 = a + r.choice((-1, 1)) * r.uniform(0.5, 1.2)
                d2 = Vector((math.cos(a2), math.sin(a2), 0))
                L2 = r.uniform(6, 14) * (1.0 if ti == 0 else 0.8)
                sub = [p0 + d2 * (L2 * s_) + Vector((0, 0, L2 * (0.35 * s_ - 0.1 * s_ * s_))) for s_ in (0, 0.33, 0.66, 1.0)]
                fp.tube(b, sub, [rr0 * 0.55, rr0 * 0.42, rr0 * 0.28, rr0 * 0.1], "Blackbark", seg=8, color=_bark, cap_end=True)
                tips.append((sub[-1], ti))
            if beards and ti < 2:  # brody mchu z miodowymi kroplami
                for i in range(r.randint(8, 14) if not fast else 5):
                    u = r.uniform(0.2, 1.0)
                    p, rr = _sample(pts, radii, u)
                    q = p - Vector((0, 0, rr * 0.8)) + Vector((r.uniform(-1, 1), r.uniform(-1, 1), 0)) * rr * 0.5
                    Lb = min(q.z - max(ground(q.x, q.y), 0.0) - 3.0, r.uniform(4.0, 14.0))
                    if Lb < 1.0:
                        continue
                    sw = Vector((r.uniform(-1, 1), r.uniform(-1, 1), 0)) * 0.08 * Lb
                    bp = [q, q + sw * 0.4 - Vector((0, 0, Lb * 0.35)), q + sw - Vector((0, 0, Lb * 0.75)), q + sw * 0.8 - Vector((0, 0, Lb))]
                    fp.tube(b, bp, [0.2, 0.15, 0.08, 0.02], "MossBeard", seg=5, cap_end=False,
                            color=lambda u_, v_, p_: (0.5 - 0.15 * u_, 0.54 - 0.12 * u_, 0.38 - 0.1 * u_, 0.15 + 0.5 * u_))
                    if r.random() < 0.6:
                        fp.lathe(b, SPHERE, "HoneyBead", Matrix.Translation(bp[-1]) @ Matrix.Scale(r.uniform(0.12, 0.2), 4), 8,
                                 lambda u_, v_, p_: (1, 1, 1, 1.0))
    # liście: kępy na końcach konarów i wokół szczytu pnia (korona szeroka, płaska u góry)
    out["tips"] = [(tp + Vector((0, 0, 0.8)), (5.0, 5.5, 5.5)[ti]) for tp, ti in tips] + [(axis(t_top) + Vector((0, 0, 2.0)), 9.0)]
    for tp, ti in tips:
        _foliage(leaves, tp + Vector((0, 0, 0.8)), (5.0, 5.5, 5.5)[ti], r, fast)
    _foliage(leaves, axis(t_top) + Vector((0, 0, 2.0)), 9.0, r, fast)

    # --- schody z hub: spirala po pniu od wierzchu korzeni do najniższych konarów
    # Spirala budowana od góry: najwyższy stopień tuż obok najniższego konara (z niego wchodzi się na konar),
    # potem w dół wokół pnia aż do wysokości korzeni.
    low_limb = min(out["limbs"], key=lambda l: l[0][0].z)
    low = low_limb[0][0].z
    ld = (low_limb[0][2] - low_limb[0][0]).xy.normalized()
    t_l = (low - base.z) / H
    z = low + low_limb[1][0] * 0.9 - 1.0
    a = math.atan2(ld.y, ld.x) - (low_limb[1][0] + 2.5) / max(trunk_radius(t_l, r0), 1.0)
    floor_z = base.z + 1.5 + 7.0
    while z > floor_z:
        t = (z - base.z) / H
        d = Vector((math.cos(a), math.sin(a), 0))
        R = r.uniform(3.8, 5.0)
        c = axis(t) + d * (trunk_radius(t, r0) * 0.9)
        fan = fp.Fan(R, r, span=math.radians(190), cup=0.05, ruffle=0.1, droop=0.03, lobe=0.07)
        mat = Matrix.Translation(c) @ fp.frame(d).to_4x4()
        fp.fan_cap(b, fan, mat, "TitanShelf", "TitanShelfGill",
                   top_color=lambda u_, v_, p_: (1.0 - 0.25 * u_, 0.95 - 0.25 * u_, 0.9 - 0.25 * u_, 0.15 * u_),
                   gill_color=lambda u_, v_, p_: (1, 1, 1, 1.0), nu=6 if fast else 8, nv=18 if fast else 28)
        out["shelves"].append((c + d * R * 0.45, R))
        z -= r.uniform(*shelf_rise)
        a -= 3.2 / max(trunk_radius(t, r0), 1.0)    # ok. 3 m po obwodzie na stopień
    # dziupla tuż nad najwyższą hubą (świeci od środka): kto wejdzie po hubach, staje przed nią
    # (w grze na tej hubie leży projekt Waders). Bez hub: przy najniższych konarach.
    if out["shelves"]:
        top_c, top_r = out["shelves"][0]
        d = (top_c - axis((top_c.z - base.z) / H)).xy.normalized().to_3d()
        t = (top_c.z + 2.0 - base.z) / H
    else:
        t = (low - 3.0 - base.z) / H
        a = r.uniform(0, math.tau)
        d = Vector((math.cos(a), math.sin(a), 0))
    hc = axis(t) + d * trunk_radius(t, r0) * 1.0
    fp.lathe(b, [(0.0, -2.4), (1.6, -2.0), (2.0, 0.0), (1.6, 2.2), (0.0, 2.8)], "HoneyBead",
             Matrix.Translation(hc) @ fp.frame(d).to_4x4() @ Matrix.Diagonal((0.25, 1.0, 1.0, 1)), 16,
             lambda u_, v_, p_: (0.3, 0.18, 0.07, 0.6))
    out["hollow"] = hc
    out["trunk"] = [(axis(i / 24 * t_top), trunk_radius(i / 24 * t_top, r0)) for i in range(25)]   # oś i promień (kolizja)
    return out


def root_path(ground, axis, base, H, r0, center, end_xy, kind, r):
    """Krzywa korzenia od pnia do `end_xy`: wije się na boki (fale), z pnia schodzi łagodnie w dół, nad lądem
    biegnie nisko (1-2,5 m nad ziemią), nad głęboką wodą wznosi się łukiem w most (4-6 m), na końcu wbija się w bagno."""
    h0 = r.uniform(7.0, 14.0)
    t0 = (h0 - base.z) / H
    R_at = trunk_radius(t0, r0)
    d0 = (end_xy - center)
    L = d0.length
    dirv = d0.normalized()
    side = Vector((-dirv.y, dirv.x))
    p_start = center + dirv * R_at * 0.55
    n = max(16, int(L / 3.5))
    waves = r.uniform(1.2, 2.6) if kind != "channel" else r.uniform(0.8, 1.4)
    amp = min(L * 0.12, r.uniform(5.0, 12.0))
    phase = r.uniform(0, math.tau)
    cruise = r.uniform(1.0, 2.2)
    rad0 = r.uniform(2.4, 3.2)
    xy = []
    for i in range(n):
        u = i / (n - 1)
        env = math.sin(min(1.0, u * 1.1) * math.pi) ** 0.8
        q = p_start.lerp(end_xy, u) + side * (amp * env * math.sin(u * math.pi * waves + phase))
        xy.append(q)
    zs = []
    for i, q in enumerate(xy):
        u = i / (n - 1)
        dist = u * L
        gz = ground(q.x, q.y)
        z = max(gz, 0.0) + cruise
        if gz < -0.9:                                     # głębia/kanał: most łukiem nad wodą
            z = max(z, 4.0 + 2.0 * clamp01((-gz - 0.9) / 1.5))
        k = clamp01(dist / 30.0)                          # przy pniu: z wysokości h0 łagodnie w dół
        z = lerp(base.z + 1.5 + h0, z, k * k * (3 - 2 * k))
        zs.append(z)
    for _ in range(3):                                    # wygładzenie profilu (bez schodków)
        zs = [zs[0]] + [(zs[i - 1] + 2 * zs[i] + zs[i + 1]) / 4 for i in range(1, n - 1)] + [zs[-1]]
    pts, radii = [], []
    for i, q in enumerate(xy):
        u = i / (n - 1)
        rad = rad0 * (1 - 0.62 * u ** 0.8) + 0.55
        z = zs[i]
        tail = clamp01((u * L - (L - 9.0)) / 9.0)          # ostatnie 9 m: wbija się w bagno
        if tail > 0:
            z = lerp(z, ground(q.x, q.y) - 1.2, tail ** 1.3)
        else:
            z = max(z, ground(q.x, q.y) + rad * 0.5)
        pts.append(Vector((q.x, q.y, z)))
        radii.append(rad)
    return pts, radii


SCAR_COL = lambda u, v, p: (1.0, 1.0, 1.0, 0.35 + 0.65 * math.sin(math.pi * u) ** 0.5)   # świeci mocniej w środku blizny


def _scar_on_trunk(b, surf, base, H, a, z, length, r, depth):
    """Świecące pęknięcie kory na pniu: wije się w górę (zygzak), rozgałęzia się."""
    n = max(6, int(length / 1.2))
    pts = []
    drift = r.uniform(-0.04, 0.04)
    for i in range(n):
        zz = z + length * i / (n - 1)
        a += drift + r.uniform(-0.035, 0.035)
        t = (zz - base.z) / H
        pts.append(surf(t, a, 0.05))
    w = (0.32 if depth == 0 else 0.2) * r.uniform(0.8, 1.2)
    fp.tube(b, pts, [w * (0.4 + 0.6 * math.sin(math.pi * (i + 0.5) / n)) for i in range(n)], "TitanScar", seg=6, color=SCAR_COL)
    if depth < 2:
        for j in range(r.randint(1, 3) if depth == 0 else r.randint(0, 1)):
            i0 = r.randint(1, n - 2)
            t0 = (pts[i0].z - base.z) / H
            ax = (surf(t0, 0.0) + surf(t0, math.pi)) * 0.5          # środek pnia na tej wysokości
            ang = math.atan2(pts[i0].y - ax.y, pts[i0].x - ax.x)
            _scar_on_trunk(b, surf, base, H, ang + r.choice((-1, 1)) * r.uniform(0.05, 0.12), pts[i0].z,
                           length * r.uniform(0.3, 0.55), r, depth + 1)
    return pts


def _scar_on_root(b, pts, radii, r):
    """Świecąca żyła wzdłuż boku korzenia (od pnia w stronę wody), z krótkimi pęknięciami w poprzek."""
    side = r.choice((-1, 1))
    u0, u1 = r.uniform(0.02, 0.15), r.uniform(0.35, 0.7)
    m = 40
    vp, vr = [], []
    up = Vector((0, 0, 1))
    ang0 = side * r.uniform(0.6, 1.2)
    for i in range(m):
        u = lerp(u0, u1, i / (m - 1))
        c, rad = _sample(pts, radii, u)
        c2, _ = _sample(pts, radii, min(1.0, u + 0.01))
        t = (c2 - c).normalized()
        nx = (up - t * up.dot(t)).normalized()
        ny = t.cross(nx)
        ang = ang0 + 0.25 * math.sin(i * 0.5 + side) + 0.1 * math.sin(i * 1.7)
        vp.append(c + (nx * math.cos(ang) + ny * math.sin(ang)) * (rad + 0.04))
        vr.append(0.16 + 0.1 * math.sin(math.pi * i / (m - 1)))
    fp.tube(b, vp, vr, "TitanScar", seg=5, color=SCAR_COL)
    for i in range(r.randint(2, 5)):  # pęknięcia w poprzek
        u = lerp(u0, u1, r.random())
        c, rad = _sample(pts, radii, u)
        c2, _ = _sample(pts, radii, min(1.0, u + 0.01))
        t = (c2 - c).normalized()
        nx = (up - t * up.dot(t)).normalized()
        ny = t.cross(nx)
        a1 = ang0 + r.uniform(-0.2, 0.2)
        arc = [c + (nx * math.cos(a1 - side * 0.9 * q) + ny * math.sin(a1 - side * 0.9 * q)) * (rad + 0.04) + t * 0.6 * math.sin(q * 3) for q in (0, 0.33, 0.66, 1.0)]
        fp.tube(b, arc, [0.12, 0.1, 0.07, 0.03], "TitanScar", seg=5, color=SCAR_COL)


def _vine(b, pts, radii, r, fast):
    """Pnącze owinięte spiralą wokół korzenia (korzeń wygląda na zawinięty, splątany)."""
    turns = r.uniform(4, 9)
    u0, u1 = r.uniform(0.1, 0.3), r.uniform(0.6, 0.95)
    ph = r.uniform(0, math.tau)
    m = 60 if not fast else 30
    vp, vr = [], []
    up = Vector((0, 0, 1))
    for i in range(m):
        u = lerp(u0, u1, i / (m - 1))
        c, rad = _sample(pts, radii, u)
        c2, _ = _sample(pts, radii, min(1.0, u + 0.01))
        t = (c2 - c).normalized()
        nx = (up - t * up.dot(t)).normalized()
        ny = t.cross(nx)
        a = ph + turns * math.tau * (i / (m - 1))
        vp.append(c + (nx * math.cos(a) + ny * math.sin(a)) * rad * 1.02)
        vr.append(0.35 + 0.15 * math.sin(i * 0.7))
    fp.tube(b, vp, vr, "Blackbark", seg=8, color=_bark, cap_end=True, wobble=0.1)


def _foliage(b, c, R, r, fast):
    """Kępa liści: kilkanaście poszarpanych, spłaszczonych kul w różnych odcieniach oliwki i rdzy,
    ułożonych w płaską chmurę (jak u cyprysa), z frędzlami pierzastych gałązek pod spodem."""
    n = r.randint(12, 18) if not fast else r.randint(5, 7)
    for j in range(n):
        ang = r.uniform(0, math.tau)
        dist = R * math.sqrt(r.random()) * 0.85
        off = Vector((math.cos(ang) * dist, math.sin(ang) * dist, r.uniform(-0.25, 0.45) * R * 0.4))
        rr = R * (r.uniform(0.2, 0.34) if not fast else r.uniform(0.26, 0.4))
        cc = c + off
        tint = r.random()

        def col(u, v, p, cc=cc, rr=rr, tint=tint):
            n_ = pnoise(p * 0.7)
            g = Vector((0.13, 0.2, 0.06)).lerp(Vector((0.3, 0.28, 0.08)), clamp01(tint * 0.8 + 0.4 * n_))
            if pnoise(p * 0.35 + Vector((7, 1, 3))) > 0.35:
                g = g.lerp(Vector((0.42, 0.24, 0.08)), 0.55)          # rdzawe plamy (jesienny cypryś)
            g *= 0.6 + 0.55 * clamp01((p.z - cc.z) / rr + 0.5)          # spód ciemniejszy
            return (g.x, g.y, g.z, 0.0)

        def deform(p, u, v, cc=cc, rr=rr):
            q = p - cc
            return p + q.normalized() * rr * (0.3 * pnoise(p * (2.5 / rr)) + 0.18 * pnoise(p * (7.0 / rr)) + 0.08 * pnoise(p * (16.0 / rr)))

        fp.lathe(b, SPHERE, "TitanLeaf", Matrix.Translation(cc) @ Matrix.Diagonal((rr, rr, rr * 0.6, 1)),
                 9 if fast else 22, col, deform)
    for i in range(6 if fast else 30):  # frędzle zwisające ze spodu
        ang = r.uniform(0, math.tau)
        d = Vector((math.cos(ang), math.sin(ang), 0))
        p0 = c + d * R * r.uniform(0.3, 0.95) - Vector((0, 0, R * 0.15))
        L = r.uniform(1.2, 3.0)
        side = Vector((-d.y, d.x, 0))
        p2 = p0 + d * L * 0.3 - Vector((0, 0, L))
        b.grid(lambda u, v, p0=p0, p2=p2, side=side, d=d: p0.lerp(p2, u) + d * 0.4 * math.sin(u * math.pi) + side * ((v - 0.5) * 0.8 * (1 - 0.6 * u)),
               4, 1, "TitanLeaf", color=lambda u, v, p: (0.18 + 0.1 * u, 0.24 + 0.02 * u, 0.07, 0.0))
