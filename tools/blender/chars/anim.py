"""Klipy postaci dwunożnej jako przepis (etap 4c planu postaci, docs/Postacie_plan.md): poza, IK nóg, generator
kroku i zapis do akcji Blendera. Szkielet z kontraktu (chars/skeleton.py), poza T, przód -Y, lewa strona +X, Z w górę.

Poza (Pose) trzyma dla każdej kości obrót względem pozy T w osiach ŚWIATA, więc przepis mówi wprost „tułów 10° do
przodu", „ramię w dół i 40° w przód", bez znajomości osi kości. Znaki kątów:
  pitch (wokół +X): + = do przodu (tułów pochyla się, palce stopy w dół),
  roll  (wokół +Y): + = góra przechyla się w lewo (+X),
  yaw   (wokół +Z): + = obrót w lewo.

Krok (gait): stopa w podparciu jedzie po ziemi dokładnie z prędkością klipu (nie ślizga się z definicji: piętą, całą
stopą, potem nasadą palców), w wymachu idzie krzywą przez zadane punkty. Biodra, tułów i ręce mają własne fale,
przesunięte w czasie (ręce i klatka za biodrami). Kierunek ruchu `theta` i obrót miednicy `psi` robią z jednego
przepisu bieg w ośmiu kierunkach.
"""
import bisect, math
import bpy
from mathutils import Matrix, Quaternion, Vector

FPS = 60
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
SIDES = (("Left", 1.0), ("Right", -1.0))
FINGERS = ("Index", "Middle", "Ring", "Little")


def pitch(deg):
    return Quaternion(X, math.radians(deg))


def roll(deg):
    return Quaternion(Y, math.radians(deg))


def yaw(deg):
    return Quaternion(Z, math.radians(deg))


def direction(theta):
    """Poziomy kierunek ruchu: 0 = przód (-Y), 90 = w lewo (+X)."""
    return yaw(theta) @ Vector((0, -1, 0))


def lerp(a, b, t):
    return a + (b - a) * t


def smooth(t):
    t = min(max(t, 0.0), 1.0)
    return t * t * (3 - 2 * t)


class Curve:
    """Krzywa przez punkty [(t, wartość)] (Hermite, styczne jak Catmull-Rom); `ends`: styczne na końcach."""

    def __init__(self, keys, ends=(None, None)):
        self.t = [k[0] for k in keys]
        self.v = [k[1] for k in keys]
        n = len(keys)
        self.m = []
        for i in range(n):
            a, b = max(i - 1, 0), min(i + 1, n - 1)
            self.m.append((self.v[b] - self.v[a]) / (self.t[b] - self.t[a]))
        if ends[0] is not None:
            self.m[0] = ends[0]
        if ends[1] is not None:
            self.m[-1] = ends[1]

    def __call__(self, t):
        t = min(max(t, self.t[0]), self.t[-1])
        i = min(max(bisect.bisect_right(self.t, t) - 1, 0), len(self.t) - 2)
        h = self.t[i + 1] - self.t[i]
        s = (t - self.t[i]) / h
        return ((2 * s ** 3 - 3 * s ** 2 + 1) * self.v[i] + (s ** 3 - 2 * s ** 2 + s) * h * self.m[i]
                + (-2 * s ** 3 + 3 * s ** 2) * self.v[i + 1] + (s ** 3 - s ** 2) * h * self.m[i + 1])


class Body:
    """Szkielet w pozie spoczynkowej: rodzice, macierze, wymiary nogi i stopy."""

    def __init__(self, rig, profile_bones):
        self.rig = rig
        self.names = [n for n in profile_bones if n in rig.data.bones]  # rodzic zawsze przed dzieckiem
        self.parent, self.rest, self.local = {}, {}, {}
        for n in self.names:
            b = rig.data.bones[n]
            p = b.parent.name if b.parent else None
            self.parent[n] = p
            self.rest[n] = b.matrix_local.copy()
            self.local[n] = (self.rest[p].inverted() @ self.rest[n]) if p else self.rest[n].copy()
        h = lambda n: self.rest[n].translation
        self.hips_z = h("Hips").z
        self.ankle_z = h("LeftFoot").z
        self.leg_x = h("LeftUpperLeg").x
        self.thigh = (h("LeftLowerLeg") - h("LeftUpperLeg")).length
        self.shin = (h("LeftFoot") - h("LeftLowerLeg")).length
        self.ball = h("LeftToes") - h("LeftFoot")       # kostka -> nasada palców
        self.heel = Vector((0, 0.07, -self.ankle_z))    # kostka -> pięta na podeszwie


class Pose:
    """Obroty kości względem pozy T w osiach świata (`w`), kości niewymienione idą za rodzicem; przesunięcie bioder."""

    def __init__(self, body):
        self.body = body
        self.w = {}
        self.hips = Vector((0, 0, 0))
        self.over = {"Left": 0.0, "Right": 0.0}  # o ile cel stopy był poza zasięgiem nogi (m)

    def world(self, name):
        n = name
        while n is not None:
            if n in self.w:
                return self.w[n]
            n = self.body.parent[n]
        return Quaternion()

    def matrices(self):
        out = {}
        for n in self.body.names:
            p = self.body.parent[n]
            at = (out[p] @ self.body.local[n]).translation if p else self.body.rest[n].translation.copy()
            if n == "Hips":
                at = at + self.hips
            out[n] = Matrix.Translation(at) @ (self.world(n) @ self.body.rest[n].to_quaternion()).to_matrix().to_4x4()
        return out

    def basis(self):
        """{kość: obrót w jej osiach spoczynkowych} (rotation_quaternion kości pozy) i położenie bioder (location)."""
        rot = {}
        for n in self.body.names:
            p = self.body.parent[n]
            rest = self.body.rest[n].to_quaternion()
            delta = (self.world(p).inverted() if p else Quaternion()) @ self.world(n)
            rot[n] = rest.inverted() @ delta @ rest
        return rot, self.body.rest["Hips"].to_quaternion().inverted() @ self.hips

    def leg(self, side, ankle, foot, pole, toes=None):
        """Noga do kostki `ankle` (świat); `foot`, `toes`: obrót stopy i palców od pozy T; `pole`: w którą stronę kolano."""
        b = self.body
        hip = self.matrices()[side + "UpperLeg"].translation
        reach = ankle - hip
        limit = (b.thigh + b.shin) * 0.9985
        self.over[side] = max(0.0, reach.length - limit)
        d = min(max(reach.length, 0.12), limit)
        line = reach.normalized()
        side_pole = (pole - line * pole.dot(line)).normalized()
        cos_a = (b.thigh ** 2 + d * d - b.shin ** 2) / (2 * b.thigh * d)
        cos_a = min(max(cos_a, -1.0), 1.0)
        knee = hip + (line * cos_a + side_pole * math.sqrt(1 - cos_a * cos_a)) * b.thigh
        end = hip + line * d
        hinge = side_pole.cross(line).normalized()  # oś kolana: w pozie T +X
        for name, a, c in (("UpperLeg", hip, knee), ("LowerLeg", knee, end)):
            down = (c - a).normalized()
            fwd = hinge.cross(-down).normalized()
            m = Matrix((hinge, -fwd, -down)).transposed()  # kolumny: dokąd idą +X, +Y (tył), +Z (góra)
            self.w[side + name] = m.to_quaternion()
        self.w[side + "Foot"] = foot
        self.w[side + "Toes"] = toes if toes is not None else foot
        return math.degrees(math.pi - math.acos(min(max((b.thigh ** 2 + b.shin ** 2 - d * d) / (2 * b.thigh * b.shin), -1), 1)))

    def arm(self, side, chest, swing, flex, out=14.0, turn=0.0, wrist=0.0, curl=34.0, shoulder=0.0):
        """Ręka: `swing` + w przód, `flex` łokieć, `out` odwiedzenie od boku, `turn` + przedramię do środka."""
        s = 1.0 if side == "Left" else -1.0
        self.w[side + "Shoulder"] = chest @ yaw(-s * shoulder)
        upper = chest @ pitch(-swing) @ roll(s * (90.0 - out)) @ pitch(-turn)
        lower = upper @ yaw(-s * flex)
        hand = lower @ roll(s * wrist)
        self.w[side + "UpperArm"], self.w[side + "LowerArm"], self.w[side + "Hand"] = upper, lower, hand
        for f in FINGERS:
            for k, seg in enumerate(("Proximal", "Intermediate", "Distal")):
                self.w[side + f + seg] = hand @ roll(s * curl * (k + 1))
        for k, seg in enumerate(("Metacarpal", "Proximal", "Distal")):
            self.w[side + "Thumb" + seg] = hand @ roll(s * curl * 0.9) @ yaw(s * (14.0 + 16.0 * k))  # na zgięte palce

    def torso(self, hips, spine, chest, upper, neck, head):
        for n, q in (("Hips", hips), ("Spine", spine), ("Chest", chest), ("UpperChest", upper), ("Neck", neck), ("Head", head)):
            self.w[n] = q

    def relative(self, name):
        """Obrót kości względem rodzica (osie świata w pozie T)."""
        p = self.body.parent[name]
        return (self.world(p).inverted() if p else Quaternion()) @ self.world(name)

    def rotate(self, name, q):
        """Obraca kość razem ze wszystkimi dziećmi o `q` (osie świata)."""
        held = {n: self.world(n) for n in self.body.names}
        for n in self.body.names:
            k = n
            while k is not None and k != name:
                k = self.body.parent[k]
            if k == name:
                self.w[n] = q @ held[n]

    @staticmethod
    def blend(a, b, t):
        """Mieszanka dwóch póz: obroty kości względem rodziców (slerp) i biodra; bez nóg z IK (ustawia je potem leg)."""
        out = Pose(a.body)
        out.hips = a.hips.lerp(b.hips, t)
        for n in a.body.names:
            qa, qb = a.relative(n), b.relative(n)
            p = a.body.parent[n]
            out.w[n] = (out.w[p] if p else Quaternion()) @ qa.slerp(qb if qa.dot(qb) >= 0 else -qb, t)
        return out


def foot_on_ground(body, flat, heading, deg):
    """Stopa na ziemi: `flat` = kostka, gdyby stopa leżała płasko; `deg` > 0: pięta w górze (obrót na nasadzie palców),
    < 0: palce w górze (obrót na pięcie). Zwraca (kostka, obrót stopy, obrót palców)."""
    turn = yaw(heading)
    pivot = body.ball if deg > 0 else body.heel
    foot = turn @ pitch(deg)
    ankle = flat + turn @ pivot - foot @ pivot
    return ankle, foot, (turn if deg > 0 else foot)


def gait(body, g):
    """Klatki jednego cyklu kroku (lista Pose, ostatnia = pierwsza). `g`: słownik przepisu, patrz farmer_clips.py."""
    frames, v, beta = g["frames"], g["speed"], g["stance"]
    T = frames / FPS
    theta, psi = g.get("theta", 0.0), g.get("psi", 0.0)
    travel = direction(theta)
    heading = psi + g.get("foot_turn", 0.0)
    length = v * T * beta
    contact = g["contact"]
    roll_keys = Curve(g["foot_roll"])
    swing_s = (1 - beta) * T

    def flat_at(u, s):
        base = yaw(psi) @ Vector((body.leg_x * g.get("width", 0.8) * s, 0, 0))
        return Vector((base.x, base.y, body.ankle_z)) + travel * (contact - length * u)

    def ground(u, s):
        return foot_on_ground(body, flat_at(u, s), heading, roll_keys(u))

    # Wymach: punkty (faza, wzdłuż ruchu, wysokość kostki, kąt stopy); końce z podparcia, z prędkością ziemi.
    off, _f, _t = ground(1.0, 1.0)
    land, _f, _t = ground(0.0, 1.0)
    base1 = flat_at(0.0, 1.0) - travel * contact
    along = lambda a: (a - base1).dot(travel)
    ground_rate = -v * swing_s
    sw = g["swing"]
    kf = Curve([(0.0, along(off))] + [(k[0], k[1]) for k in sw] + [(1.0, along(land))], (ground_rate * 0.8, ground_rate * g.get("retract", 0.55)))
    kz = Curve([(0.0, off.z)] + [(k[0], k[2]) for k in sw] + [(1.0, land.z)], (g.get("lift", 0.9), -g.get("drop", 0.35)))
    kp = Curve([(0.0, roll_keys(1.0))] + [(k[0], k[3]) for k in sw] + [(1.0, roll_keys(0.0))])
    cross = (off - base1) - travel * along(off)  # stopa skręcona względem ruchu: odrobina w bok
    cross.z = 0.0
    cross_l = (land - base1) - travel * along(land)
    cross_l.z = 0.0

    poses = []
    for k in range(frames + 1):
        p = (k % frames) / frames
        c = lambda shift, n=1: math.cos(2 * math.pi * n * (p - shift))
        pose = Pose(body)
        mid = beta / 2
        bob = -g["bob"] * c(mid, 2) if g.get("running", True) else g["bob"] * c(mid, 2)
        sway = yaw(psi) @ Vector((g["sway"] * c(mid), 0, 0))
        pose.hips = Vector((0, 0, g["height"] - body.hips_z + bob)) + sway + travel * g.get("ahead", 0.0)
        tw, lag = g["hip_yaw"], g.get("lag", 0.04)
        lean = g["lean"]           # [miednica, Spine, Chest, UpperChest, szyja, głowa], stopnie do przodu
        bank = g.get("bank", 0.0)  # przechył w stronę ruchu bocznego
        hip_yaw = -tw * c(-0.03)
        chest_yaw = g["chest_yaw"] * c(lag)
        drop, tip = -g["hip_drop"] * c(mid), g.get("chest_roll", 2.0) * c(mid + lag)
        nod = g.get("nod", 1.5) * c(mid + 0.04, 2)
        side_bank = lambda f: roll(bank * f)
        hips = yaw(psi + hip_yaw) @ side_bank(0.6) @ pitch(lean[0] + nod * 0.5) @ roll(drop)
        spine = yaw(lerp(psi + hip_yaw, chest_yaw, 0.42)) @ side_bank(0.8) @ pitch(lean[1] + nod * 0.8) @ roll(lerp(drop, tip, 0.5))
        chest = yaw(lerp(psi + hip_yaw, chest_yaw, 0.75)) @ side_bank(1.0) @ pitch(lean[2] + nod) @ roll(tip)
        upper = yaw(chest_yaw) @ side_bank(1.0) @ pitch(lean[3] + nod) @ roll(tip)
        neck = yaw(chest_yaw * 0.35) @ side_bank(0.4) @ pitch(lean[4] + nod * 0.4)
        head = yaw(g.get("head_yaw", 0.0)) @ pitch(lean[5] + nod * 0.15)
        pose.torso(hips, spine, chest, upper, neck, head)
        for side, s in SIDES:
            q = p if s > 0 else (p + 0.5) % 1.0
            if q < beta:
                ankle, foot, toes = ground(q / beta, s)
            else:
                w = (q - beta) / (1 - beta)
                base = flat_at(0.0, s) - travel * contact
                drift = cross.lerp(cross_l, smooth(w))
                ankle = base + travel * kf(w) + drift
                ankle.z = kz(w)
                ankle += yaw(psi) @ Vector((g.get("swing_out", 0.0) * s * math.sin(math.pi * w), 0, 0))
                foot = yaw(heading) @ pitch(kp(w))
                # Palce: po odbiciu z nasady prostują się do stopy, a przed lądowaniem na nasadę kładą się płasko.
                bend = (smooth(w * 3.0) if roll_keys(1.0) > 0 else 1.0) * (1.0 - smooth((w - 0.75) / 0.25) if roll_keys(0.0) > 0 else 1.0)
                toes = yaw(heading) @ pitch(kp(w) * bend)
            pole = yaw(heading + g.get("knee_out", 4.0) * s) @ Vector((0, -1, 0))
            pose.leg(side, ankle, foot, pole, toes)
            arm = lambda shift: math.cos(2 * math.pi * (q - shift))
            a = g["arms"]
            fwd = -arm(0.02)  # ręka w tył, gdy noga tej strony z przodu
            pose.arm(side, upper, a["swing"] * fwd + a["offset"], a["flex"] + a["flex_swing"] * -arm(0.07), a["out"],
                     a.get("turn", 12.0) + a.get("turn_swing", 8.0) * fwd, -arm(0.14) * a.get("wrist", 8.0), a.get("curl", 34.0),
                     5.0 * fwd)
        poses.append(pose)
    return poses


def mirror(pose):
    """Lustrzane odbicie pozy (lewa <-> prawa)."""
    out = Pose(pose.body)
    out.hips = Vector((-pose.hips.x, pose.hips.y, pose.hips.z))
    for n in pose.body.names:
        q = pose.world(n)
        other = n.replace("Left", "@").replace("Right", "Left").replace("@", "Right")
        out.w[other] = Quaternion((q.w, q.x, -q.y, -q.z))
    return out


def bake(body, name, poses):
    """Akcja `name` z póz (klatka po klatce, FPS) na ścieżce NLA (eksport: NLA_TRACKS)."""
    rig = body.rig
    scene = bpy.context.scene
    scene.render.fps = FPS
    ad = rig.animation_data or rig.animation_data_create()
    act = bpy.data.actions.new(name)
    ad.action = act
    last = {}
    for k, pose in enumerate(poses):
        rot, loc = pose.basis()
        for n in body.names:
            pb = rig.pose.bones[n]
            q = rot[n]
            if n in last and last[n].dot(q) < 0:
                q = -q
            last[n] = q
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = q
            pb.keyframe_insert("rotation_quaternion", frame=k)
        rig.pose.bones["Hips"].location = loc
        rig.pose.bones["Hips"].keyframe_insert("location", frame=k)
    slot = ad.action_slot
    ad.action = None
    track = ad.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, 0, act)
    if hasattr(strip, "action_slot") and slot is not None:
        strip.action_slot = slot
    track.mute = True
    return act


def apply(body, pose):
    """Poza na armaturze (podgląd, render)."""
    rot, loc = pose.basis()
    for n in body.names:
        pb = body.rig.pose.bones[n]
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = rot[n]
    body.rig.pose.bones["Hips"].location = loc
    bpy.context.view_layer.update()


def report(body, name, poses, speed=None, theta=0.0):
    """Pomiar klipu: zasięg nóg, odstęp kostek, zgięcie kolana, szarpnięcia; dla cyklu ślizganie opartej stopy."""
    mats = [p.matrices() for p in poses]
    over = max(max(p.over.values()) for p in poses)
    gap = min(((m["LeftFoot"].translation - m["RightFoot"].translation) * 1.0).length for m in mats)
    low = min(min(m[s + "Toes"].translation.z, m[s + "Foot"].translation.z - 0.135) for m in mats for s in ("Left", "Right"))
    jump = 0.0
    worst = ""
    for a, b in zip(poses, poses[1:]):
        ra, rb = a.basis()[0], b.basis()[0]
        for n in body.names:
            d = math.degrees(2 * math.acos(min(1.0, abs(ra[n].dot(rb[n])))))
            if d > jump:
                jump, worst = d, n
    slide = ""
    if speed:
        travel = direction(theta)
        errs = []
        for a, b in zip(mats, mats[1:]):
            for s in ("Left", "Right"):
                pa, pb = a[s + "Toes"].translation, b[s + "Toes"].translation
                if pa.z < 0.05 and pb.z < 0.05:
                    vel = (pb - pa) * FPS
                    vel.z = 0
                    errs.append((vel + travel * speed).length)
        slide = " | ślizganie nasady palców %.2f m/s (%d próbek)" % (sum(errs) / max(len(errs), 1), len(errs))
    print("KLIP %-10s %.2f s | poza zasięgiem nogi %.1f cm | kostki najbliżej %.2f m | dół stopy %.3f | największy skok kości %.1f° (%s)%s"
          % (name, (len(poses) - 1) / FPS, over * 100, gap, low, jump, worst, slide))
