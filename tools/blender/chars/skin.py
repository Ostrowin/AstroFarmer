"""Wagi skóry postaci (kontrakt postaci: docs/Postacie_kontrakt.md).

distance_weights(): każdy wierzchołek dostaje kilka najbliższych kości z podanej listy (odległość od odcinka kości),
waga maleje z potęgą odległości. Lista kości ogranicza część ciała (np. nogawka tylko z kośćmi bioder i nogi),
więc ręka nie ciągnie boku tułowia. Szybkie, przewidywalne, bez operatorów Blendera.
"""
from mathutils import Vector
from mathutils.geometry import intersect_point_line
from mathutils.kdtree import KDTree

## Grupa wierzchołków części leżących na ciele (szelki, łaty, guziki, szwy): ich wagi przenosi transfer_weights.
BODY = "@body"


def _segment_distance(p, a, b):
    closest, t = intersect_point_line(p, a, b)
    if t < 0.0:
        closest = a
    elif t > 1.0:
        closest = b
    return (p - closest).length


def distance_weights(obj, rig, bones, keep=3, power=4.0, floor=0.006, side_split=0.015):
    """Wagi `obj` (siatka w pozie spoczynkowej) od kości `bones` armatury `rig`; dopina modyfikator Armature.
    side_split: wierzchołek dalej niż tyle od osi ciała nie dostaje kości drugiej strony (lewa nogawka bez prawej nogi)."""
    segs = []
    for name in bones:
        b = rig.data.bones[name]
        segs.append((name, rig.matrix_world @ b.head_local, rig.matrix_world @ b.tail_local))
    groups = {name: (obj.vertex_groups.get(name) or obj.vertex_groups.new(name=name)) for name in bones}
    mw = obj.matrix_world
    for v in obj.data.vertices:
        p = mw @ v.co
        other = "Right" if p.x > side_split else ("Left" if p.x < -side_split else None)
        scored = sorted(((max(_segment_distance(p, a, b), floor) ** -power, name) for name, a, b in segs
                         if not (other and name.startswith(other))), reverse=True)[:keep]
        total = sum(w for w, _ in scored)
        for w, name in scored:
            if w / total > 0.02:
                groups[name].add([v.index], w / total, "REPLACE")
    obj.parent = rig
    if not any(m.type == "ARMATURE" for m in obj.modifiers):
        obj.modifiers.new("Armature", "ARMATURE").object = rig
    return obj


def move_weights(obj, region, src_bones, dst_bone):
    """W obszarze region(punkt w świecie) -> 0..1 wagi kości `src_bones` przechodzą w tej części na `dst_bone`.
    Np. bok tułowia pod pachą bez wagi ramienia: przy opuszczonej ręce mieszanie pozycji (skinning liniowy)
    wypycha taki wierzchołek na zewnątrz i koszula przebija szelkę; bez wagi ramienia zostaje z klatką,
    a ramię chowa się w tułowiu."""
    groups = {g.name: g for g in obj.vertex_groups}
    dst = groups.get(dst_bone) or obj.vertex_groups.new(name=dst_bone)
    src = [groups[b] for b in src_bones if b in groups]
    mw = obj.matrix_world
    for v in obj.data.vertices:
        k = region(mw @ v.co)
        if k <= 0.0:
            continue
        have = {g.group: g.weight for g in v.groups}
        moved = 0.0
        for g in src:
            w = have.get(g.index, 0.0)
            if w > 0.0:
                g.add([v.index], w * (1.0 - k), "REPLACE")
                moved += w * k
        if moved > 0.0:
            dst.add([v.index], have.get(dst.index, 0.0) + moved, "REPLACE")
    return obj


def transfer_weights(target, sources, group=BODY):
    """Części na ciele dostają wagi najbliższego wierzchołka ciała (jak przenoszenie danych w Blenderze), więc
    ruszają się razem z tkaniną pod spodem: sztywna łata na stawie chowałaby się pod rękawem albo odstawała."""
    gi = target.vertex_groups.get(group)
    if gi is None:
        return target
    pts, data = [], []
    for s in sources:
        names = {g.index: g.name for g in s.vertex_groups}
        mw = s.matrix_world
        for v in s.data.vertices:
            pts.append(mw @ v.co)
            data.append([(names[g.group], g.weight) for g in v.groups])
    kd = KDTree(len(pts))
    for i, p in enumerate(pts):
        kd.insert(p, i)
    kd.balance()
    tw = target.matrix_world
    for v in target.data.vertices:
        if not any(g.group == gi.index and g.weight > 0 for g in v.groups):
            continue
        _co, i, _d = kd.find(tw @ v.co)
        for name, w in data[i]:
            g = target.vertex_groups.get(name) or target.vertex_groups.new(name=name)
            g.add([v.index], w, "REPLACE")
    target.vertex_groups.remove(gi)
    return target


def smooth_weights(obj, iterations=2, factor=0.5):
    """Wygładza wagi po sąsiednich wierzchołkach (łagodniejsze przejścia w stawach); wagi znormalizowane."""
    me = obj.data
    n = len(me.vertices)
    nbrs = [[] for _ in range(n)]
    for e in me.edges:
        a, b = e.vertices
        nbrs[a].append(b)
        nbrs[b].append(a)
    w = [{g.group: g.weight for g in v.groups} for v in me.vertices]
    for _ in range(iterations):
        new = []
        for i in range(n):
            acc = {}
            for j in nbrs[i]:
                for gi, gw in w[j].items():
                    acc[gi] = acc.get(gi, 0.0) + gw
            k = len(nbrs[i]) or 1
            mixed = {gi: w[i].get(gi, 0.0) * (1 - factor) + acc.get(gi, 0.0) / k * factor for gi in set(w[i]) | set(acc)}
            top = sorted(mixed.items(), key=lambda kv: -kv[1])[:4]
            total = sum(x for _, x in top) or 1.0
            new.append({gi: x / total for gi, x in top if x / total > 0.01})
        w = new
    for i, v in enumerate(me.vertices):
        for g in list(v.groups):
            obj.vertex_groups[g.group].remove([i])
        for gi, gw in w[i].items():
            obj.vertex_groups[gi].add([i], gw, "REPLACE")
    return obj


def side_bones(side, *names):
    """["LeftUpperArm", ...] dla strony i nazw bez strony."""
    return [side + n for n in names]
