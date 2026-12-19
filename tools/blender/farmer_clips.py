"""Własne klipy farmera (etap 4c planu postaci): bieg w ośmiu kierunkach, szybszy chód, start i stop biegu.

Przepisy kroku niżej (RUN, STRAFE, BACK, WALK), generator i poza: tools/blender/chars/anim.py. Start i stop: kroki zadane
na świecie i prędkość postaci z gry (player.gd: przyspieszenie 12 /s), więc stopy stoją w miejscu, gdy gra rozpędza
i hamuje farmera. Początek startu i koniec stopu: poza Idle z UAL (chars/idle_pose.json, tests/_dump_idle_pose.gd).
Uruchom (Blender 5.2, bez okna; plik modelu daje szkielet i siatkę do podglądu):
  "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b art/source/farmer_b.blend -noaudio -P tools/blender/farmer_clips.py -- [podgląd=<katalog>]
Wynik: art/models/anims/farmer_clips.glb (sam szkielet z klipami), art/source/farmer_clips.blend (akcje do podglądu i poprawek).
"""
import json, math, os, sys

import bpy
from mathutils import Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from chars import anim, skeleton as sk  # noqa: E402
from chars.anim import Curve, Pose, direction, foot_on_ground, gait, lerp, mirror, pitch, roll, smooth, yaw  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
GLB = os.path.join(ROOT, "art", "models", "anims", "farmer_clips.glb")
BLEND = os.path.join(ROOT, "art", "source", "farmer_clips.blend")
SPEED, ACCEL = 5.0, 12.0  # bieg gracza i dochodzenie do prędkości (player.gd: walk_speed, acceleration)

# ---------------------------------------------------------------- przepisy kroku
# frames: klatki cyklu (60/s); stance: część cyklu, w której stopa stoi; contact: kostka przed biodrami przy postawieniu (m);
# foot_roll: kąt stopy w podparciu (+ pięta w górze); swing: wymach (faza, wzdłuż ruchu, wysokość kostki, kąt stopy);
# lean: pochylenie [miednica, Spine, Chest, UpperChest, szyja, głowa].
RUN = {
    "frames": 40, "speed": SPEED, "stance": 0.26, "contact": 0.325, "height": 0.785, "bob": 0.036, "sway": 0.014, "width": 0.7,
    "foot_roll": [(0, -9), (0.2, 0), (0.5, 4), (0.78, 28), (1, 64)],
    "swing": [(0.2, -0.45, 0.42, 88), (0.42, -0.17, 0.53, 62), (0.6, 0.15, 0.475, 26), (0.78, 0.36, 0.33, -2), (0.91, 0.365, 0.22, -12)],
    "hip_yaw": 13.0, "chest_yaw": 17.0, "hip_drop": 4.5, "chest_roll": 3.0, "lean": [10, 14, 18, 21, 12, 5], "nod": 2.2,
    "arms": {"swing": 54, "offset": 0, "flex": 92, "flex_swing": 18, "out": 20, "turn": 18, "turn_swing": 12},
}
## Bieg w bok (wzorzec w lewo): miednica skręcona w stronę ruchu, tułów do przodu (celuje), nogi się krzyżują.
STRAFE = dict(RUN, psi=48.0, foot_turn=12.0, width=0.8, contact=0.29, stance=0.24,
              foot_roll=[(0, -5), (0.2, 0), (0.55, 5), (0.8, 24), (1, 46)],
              swing=[(0.2, -0.40, 0.35, 62), (0.42, -0.15, 0.42, 44), (0.62, 0.15, 0.36, 18), (0.8, 0.31, 0.26, 0), (0.91, 0.325, 0.21, -6)],
              hip_yaw=8.0, chest_yaw=7.0, lean=[6, 8, 10, 11, 6, 2], bank=5.0,
              arms={"swing": 28, "offset": -2, "flex": 92, "flex_swing": 10, "out": 22, "turn": 18, "turn_swing": 6})
## Bieg tyłem: krótsze, niższe wymachy, najpierw palce, pięta na końcu; tułów lekko do przodu, żeby nie upaść na plecy.
BACK = dict(RUN, theta=180.0, contact=0.34, stance=0.21, height=0.775, bob=0.024, width=0.95,
            foot_roll=[(0, 42), (0.22, 16), (0.45, 0), (0.8, -3), (1, -14)],
            swing=[(0.2, -0.34, 0.28, -18), (0.42, -0.13, 0.36, 6), (0.62, 0.12, 0.37, 34), (0.8, 0.325, 0.31, 50), (0.91, 0.36, 0.25, 48)],
            hip_yaw=7.0, chest_yaw=8.0, hip_drop=3.0, lean=[6, 7, 7, 7, 3, 0], nod=1.2, lift=0.3, drop=0.5,
            arms={"swing": 24, "offset": 4, "flex": 84, "flex_swing": 8, "out": 24, "turn": 12, "turn_swing": 5})
WALK = {
    "frames": 54, "speed": 1.5, "stance": 0.6, "contact": 0.305, "height": 0.826, "bob": 0.016, "sway": 0.022, "width": 0.72, "running": False,
    "foot_roll": [(0, -20), (0.14, -2), (0.2, 0), (0.5, 0), (0.72, 16), (1, 58)],
    "swing": [(0.25, -0.2, 0.285, 46), (0.5, 0.04, 0.245, 8), (0.75, 0.25, 0.215, -14), (0.9, 0.32, 0.2, -21)],
    "hip_yaw": 8.0, "chest_yaw": 8.0, "hip_drop": 4.5, "chest_roll": 2.0, "lean": [2, 3, 4, 5, 3, 1], "nod": 1.0, "retract": 0.2, "lift": 0.5, "drop": 0.2,
    "arms": {"swing": 25, "offset": -4, "flex": 34, "flex_swing": 12, "out": 14, "turn": 8, "turn_swing": 5, "wrist": 6, "curl": 24},
}


def run_direction(theta):
    """Przepis biegu w kierunku `theta` (stopnie, + = w lewo)."""
    side = 1.0 if theta > 0 else -1.0
    a = abs(theta)
    if a == 0:
        return dict(RUN)
    if a == 180:
        return dict(BACK)
    if a <= 90:  # przodem: między biegiem w przód i w bok
        g = dict(STRAFE) if a > 45 else dict(RUN, psi=24.0, foot_turn=4.0, hip_yaw=10.0, chest_yaw=10.0, bank=2.0, width=0.76, contact=0.32,
                                             lean=[8, 11, 14, 16, 9, 3], arms=dict(RUN["arms"], swing=40, out=21))
        g.update(theta=theta, psi=g["psi"] * side, foot_turn=g["foot_turn"] * side, bank=g["bank"] * side)
        return g
    # tyłem w bok: miednica skręcona w drugą stronę, więc ruch jest prawie prosto do tyłu względem niej
    return dict(BACK, theta=theta, psi=-26.0 * side, foot_turn=-4.0 * side, bank=2.0 * side)


# ---------------------------------------------------------------- start i stop

def idle_pose(body):
    d = json.load(open(os.path.join(HERE, "chars", "idle_pose.json"), encoding="utf-8"))
    pose = Pose(body)
    for n in body.names:
        rest = body.rest[n].to_quaternion()
        q = Quaternion(d["bones"].get(n, (1, 0, 0, 0)))
        p = body.parent[n]
        pose.w[n] = (pose.world(p) if p else Quaternion()) @ (rest @ q @ rest.inverted())
    pose.hips = body.rest["Hips"].to_quaternion() @ Vector(d["hips"])
    return pose


def feet_of(pose):
    """{strona: (kostka, obrót stopy, obrót palców)} pozy."""
    m = pose.matrices()
    return {s: (m[s + "Foot"].translation.copy(), pose.world(s + "Foot"), pose.world(s + "Toes")) for s in ("Left", "Right")}


def lean_body(pose, deg, hands=0.0):
    """Tułów o `deg` stopni do przodu (+) albo do tyłu, narastająco od miednicy; głowa zostaje prawie prosto."""
    for name, share in (("Hips", 0.4), ("Spine", 0.25), ("Chest", 0.2), ("UpperChest", 0.15), ("Neck", -0.5), ("Head", -0.3)):
        pose.rotate(name, pitch(deg * share))
    for side in ("Left", "Right"):  # ręce wiszą, nie idą za tułowiem w całości
        pose.rotate(side + "UpperArm", pitch(-deg * 0.5 + hands))


def start_clip(body, idle, run):
    """Start biegu (prawa noga odbija, lewa robi pierwszy krok): od Idle do fazy cyklu biegu (zwracana)."""
    contact, total, leave = 0.2, 0.4, 0.12  # s: lewa stopa na ziemi; koniec klipu; prawa odrywa się od ziemi
    n = int(round(total * anim.FPS))
    cycle = len(run) - 1
    T = cycle / anim.FPS
    x = lambda t: SPEED * t - SPEED / ACCEL * (1 - math.exp(-ACCEL * t))  # droga postaci od ruszenia
    fwd = direction(0)
    feet = feet_of(idle)
    land = run[0].matrices()["LeftFoot"].translation
    out = []
    for k in range(n + 1):
        t = k / anim.FPS
        target = run[int(round((((t - contact) / T) % 1.0) * cycle)) % cycle]
        w = smooth(t / contact)
        push = math.sin(math.pi * min(t / total, 1.0))
        pose = Pose.blend(idle, target, w)
        # Odbicie: przysiad i mocne pochylenie, które schodzi do pochylenia biegu.
        pose.hips += Vector((0, 0, -0.06 * math.sin(math.pi * min(t / (contact * 1.1), 1.0)))) + fwd * (0.06 * push)
        lean_body(pose, 13 * push)
        for side, sx in SIDES_SX:  # zamach rąk przeciwny do kroku: prawa w przód z lewą nogą
            pose.rotate(side + "UpperArm", pitch(18 * sx * math.sin(math.pi * min(t / (contact * 1.7), 1.0))))
        m = target.matrices()
        for side in ("Left", "Right"):
            a0, f0, t0 = feet[side]
            at, ft, tt = m[side + "Foot"].translation, target.world(side + "Foot"), target.world(side + "Toes")
            if side == "Right":
                if t < leave:
                    ankle, foot, toes = foot_on_ground(body, a0 - fwd * x(t), 0.0, 60 * smooth(t / leave) + 0.01)
                else:
                    j = smooth((t - leave) / (total - leave - 0.06))
                    la, lf, lt = foot_on_ground(body, a0 - fwd * x(leave), 0.0, 60)
                    ankle = la.lerp(at, j) + Vector((0, 0, 0.05 * math.sin(math.pi * j)))
                    foot, toes = lf.slerp(ft, j), lt.slerp(tt, j)
            elif t < contact:  # pierwszy krok: kolano w górę i do przodu
                j = t / contact
                ankle = a0.lerp(land, smooth(j)) + Vector((0, 0, 0.16 * math.sin(math.pi * j)))
                foot = f0.slerp(run[0].world("LeftFoot"), smooth(j)) @ pitch(30 * math.sin(math.pi * j) * (1 - j))
                toes = foot
            else:
                ankle, foot, toes = at, ft, tt
            pose.leg(side, ankle, foot, fwd, toes)
        out.append(pose)
    return out, ((total - contact) / T) % 1.0


def stop_clip(body, idle, run):
    """Stop biegu: lewa noga hamuje daleko z przodu, prawa się dostawia, ciało odchyla się do tyłu, ugina i wraca do Idle."""
    total = 0.7
    n = int(round(total * anim.FPS))
    x = lambda t: SPEED / ACCEL * (1 - math.exp(-ACCEL * t))  # droga hamowania (razem 0,42 m)
    fwd = direction(0)
    ends = feet_of(idle)
    first = run[int((len(run) - 1) * 0.9)]    # lewa noga wyciągnięta do przodu, tuż przed postawieniem
    starts = feet_of(first)
    plant, step, settle = 0.07, 0.36, (0.4, 0.62)  # s: lewa na ziemi; prawa dostawiona; lewa przechodzi na miejsce z Idle
    brake = Vector((body.leg_x, 0, body.ankle_z)) + fwd * 0.36
    lean = Curve([(0, 2), (0.06, -5), (0.17, -23), (0.32, -15), (0.48, 6), (0.6, 3), (total, 0)])
    sink = Curve([(0, 0), (0.07, -0.03), (0.19, -0.095), (0.34, -0.06), (0.5, -0.012), (total, 0)])
    out = []
    for k in range(n + 1):
        t = k / anim.FPS
        pose = Pose.blend(first, idle, smooth(t / 0.42))
        pose.hips += Vector((0, 0, sink(t))) - fwd * (0.06 * math.sin(math.pi * smooth(t / 0.5)))
        lean_body(pose, lean(t))
        spread = math.sin(math.pi * smooth((t - 0.02) / 0.52))
        for side, sx in SIDES_SX:  # ręce rozłożone dla równowagi, potem opadają
            pose.rotate(side + "UpperArm", roll(-sx * 22 * spread) @ pitch(-12 * spread))
        a0, f0, t0 = starts["Left"]
        ai, fi, ti = ends["Left"]
        strike = pitch(-13)
        if t < plant:
            j = smooth(t / plant)
            ankle, foot, toes = a0.lerp(brake, j), f0.slerp(strike, j), t0.slerp(strike, j)
        elif t < settle[0]:
            ankle, foot, toes = foot_on_ground(body, brake - fwd * (x(t) - x(plant)), 0.0, -13 * (1 - smooth((t - plant) / 0.09)))
        else:
            j = smooth((t - settle[0]) / (settle[1] - settle[0]))
            here = brake - fwd * (x(settle[0]) - x(plant))
            ankle = here.lerp(ai, j) + Vector((0, 0, 0.05 * math.sin(math.pi * j)))
            foot, toes = Quaternion().slerp(fi, j), Quaternion().slerp(ti, j)
        pose.leg("Left", ankle, foot, yaw(6) @ fwd, toes)
        a0, f0, t0 = starts["Right"]
        ai, fi, ti = ends["Right"]
        if t < step:
            j = smooth(t / step)
            ankle = a0.lerp(ai + fwd * (x(9) - x(step)), j) + Vector((0, 0, 0.05 * math.sin(math.pi * j)))
            foot, toes = f0.slerp(fi, j), t0.slerp(ti, j)
        else:
            ankle, foot, toes = ai + fwd * (x(9) - x(t)), fi, ti
        pose.leg("Right", ankle, foot, yaw(-6) @ fwd, toes)
        out.append(pose)
    for k in range(6):  # ostatnie klatki dokładnie w Idle
        out[n - 5 + k] = Pose.blend(out[n - 5 + k], idle, smooth((k + 1) / 6))
    return out


SIDES_SX = (("Left", 1), ("Right", -1))


# ---------------------------------------------------------------- całość

NAMES = {0: "Run", 45: "Run_FL", -45: "Run_FR", 90: "Run_L", -90: "Run_R", 135: "Run_BL", -135: "Run_BR", 180: "Run_B"}


def clips(body):
    out = {}
    for theta, name in NAMES.items():
        g = run_direction(theta)
        out[name] = (gait(body, g), g["speed"], theta)
    out["Walk"] = (gait(body, WALK), WALK["speed"], 0)
    idle = idle_pose(body)
    start, phase = start_clip(body, idle, out["Run"][0])
    out["Run_Start"] = (start, None, 0)
    stop = stop_clip(body, idle, out["Run"][0])
    out["Run_Stop_L"] = (stop, None, 0)
    out["Run_Stop_R"] = ([mirror(p) for p in stop], None, 0)
    print("START kończy się w fazie %.3f cyklu Run" % phase)
    return out


def preview(body, data, out):
    """Arkusz kadrów: wiersz na klip, 8 póz, z boku i z przodu."""
    from chars import sketch
    os.makedirs(out, exist_ok=True)
    scene = bpy.context.scene
    body.rig.hide_render = True
    cam, ground, sil = sketch.setup(scene, 16)
    sketch.mood(scene, "day", ground, sil)
    only = [a.split("=")[1].split(",") for a in sys.argv if a.startswith("only=")]
    for name, (poses, _v, _th) in data.items():
        if only and name not in only[0]:
            continue
        cyclic = name.startswith("Run") and not name.startswith(("Run_St",)) or name == "Walk"
        files = {"side": [], "front": []}
        for k in range(8):
            i = int(round(k * (len(poses) - 1) / (8 if cyclic else 7)))
            anim.apply(body, poses[i])
            for view, pos in (("side", (5.2, -0.9, 1.15)), ("front", (1.6, -5.0, 1.3))):
                f = os.path.join(out, "%s_%s_%d.png" % (name, view, k))
                sketch.shot(scene, cam, f, pos, (0, 0, 0.86), 72, (240, 330))
                files[view].append(f)
        rows = []
        for view in files:
            r = os.path.join(out, "%s_%s.png" % (name, view))
            sketch.stack(files[view], r, "h")
            rows.append(r)
        sketch.stack(rows, os.path.join(out, "sheet_%s.png" % name), "v")


def proxy_mesh(rig):
    """Maleńka siatka przypięta do wszystkich kości: bez niej glTF nie zapisałby szkieletu jako szkieletu."""
    me = bpy.data.meshes.new("ClipProxy")
    verts, faces = [], []
    for i, b in enumerate(rig.data.bones):
        p = b.head_local
        verts += [p, p + Vector((0.001, 0, 0)), p + Vector((0, 0.001, 0))]
        faces.append((i * 3, i * 3 + 1, i * 3 + 2))
    me.from_pydata([tuple(v) for v in verts], [], faces)
    o = bpy.data.objects.new("ClipProxy", me)
    bpy.context.scene.collection.objects.link(o)
    for i, b in enumerate(rig.data.bones):
        o.vertex_groups.new(name=b.name).add([i * 3, i * 3 + 1, i * 3 + 2], 1.0, "REPLACE")
    o.parent = rig
    o.modifiers.new("Armature", "ARMATURE").object = rig
    return o


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    rig = bpy.data.objects[sk.CONTRACT["rig_object"]]
    if rig.animation_data:
        rig.animation_data_clear()
    body = anim.Body(rig, [b["name"] for b in sk.PROFILE["bones"]])
    data = clips(body)
    for name, (poses, speed, theta) in data.items():
        anim.report(body, name, poses, speed, theta)
    look = [a.split("=", 1)[1] for a in args if a.startswith("podgląd=") or a.startswith("podglad=")]
    if look:
        preview(body, data, look[0])
        return
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    for name, (poses, _v, _th) in data.items():
        anim.bake(body, name, poses)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND)
    from chars import export
    for o in [o for o in bpy.data.objects if o is not rig]:
        bpy.data.objects.remove(o, do_unlink=True)
    for t in rig.animation_data.nla_tracks:
        t.mute = False
    export.export_glb(GLB, [rig, proxy_mesh(rig)], animations=True)


main()
