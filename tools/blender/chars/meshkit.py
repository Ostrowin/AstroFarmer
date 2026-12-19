"""Bryły postaci z kolorem w wierzchołkach i kością (kontrakt postaci: docs/Postacie_kontrakt.md).

Kit zbiera bryły do jednej siatki: każda bryła ma materiał, kolor (atrybut `Col`, liniowy, alfa = maska świecenia)
i jedną kość (waga 1, części sztywne). Ciało z miękkimi przejściami: metaball_mesh() + skin.distance_weights().
Przód -Y, Z w górę, lewa strona postaci +X (Blender).
"""
import math
import bmesh
import bpy
from mathutils import Matrix, Vector, noise

WHITE = (1.0, 1.0, 1.0, 0.0)
## Promień powierzchni metakuli o promieniu 1 (pole sześcienne, próg 0,6, sztywność 2; pomiar w Blenderze 5.2).
MB_K = 0.575


class Kit:
    """detail: mnożnik liczby segmentów brył (1 = szkic, mniej = model do gry w budżecie trójkątów)."""

    def __init__(self, detail=1.0):
        self.detail = detail
        self.bm = bmesh.new()
        self.deform = self.bm.verts.layers.deform.verify()
        self.col = self.bm.verts.layers.float_color.new("Col")
        self.groups, self.mats = [], []

    def n(self, count, low=4):
        """Liczba segmentów po mnożniku szczegółowości."""
        return max(low, int(round(count * self.detail)))

    def _index(self, items, x):
        if x not in items:
            items.append(x)
        return items.index(x)

    def rings(self, rings, bone, m, color=WHITE, smooth=True, closed=True):
        """Pierścienie punktów tej samej długości (albo jeden punkt = biegun) łączone ścianami.
        closed=False: pierścienie otwarte (pas, nie rura)."""
        g, mi = self._index(self.groups, bone), self._index(self.mats, m)
        vs = []
        for ring in rings:
            row = [self.bm.verts.new(p) for p in ring]
            for v in row:
                v[self.deform][g] = 1.0
                v[self.col] = color
            vs.append(row)
        for a, b in zip(vs, vs[1:]):
            n = max(len(a), len(b))
            for k in range(n if closed else n - 1):
                k2 = (k + 1) % n
                if len(a) == 1:
                    face = [a[0], b[k2], b[k]]
                elif len(b) == 1:
                    face = [a[k], a[k2], b[0]]
                else:
                    face = [a[k], a[k2], b[k2], b[k]]
                try:
                    f = self.bm.faces.new(face)
                except ValueError:
                    continue
                f.material_index = mi
                f.smooth = smooth

    def blob(self, c, r, bone, m, e=1.0, seg=20, lat=12, rot=None, color=WHITE):
        """Superelipsoida o półosiach r: e = 1 elipsoida, e < 1 coraz bardziej zaokrąglony prostopadłościan."""
        def sp(w, k):
            return math.copysign(abs(w) ** k, w) if w else 0.0
        seg, lat = self.n(seg, 6), self.n(lat, 4)
        rot = rot or Matrix.Identity(3)
        c = Vector(c)
        rings = []
        for i in range(lat + 1):
            la = -math.pi / 2 + math.pi * i / lat
            if i in (0, lat):
                rings.append([c + rot @ Vector((0, 0, r[2] * (1 if i else -1)))])
                continue
            rings.append([c + rot @ Vector((r[0] * sp(math.cos(la), e) * sp(math.cos(2 * math.pi * j / seg), e),
                                            r[1] * sp(math.cos(la), e) * sp(math.sin(2 * math.pi * j / seg), e),
                                            r[2] * sp(math.sin(la), e))) for j in range(seg)])
        self.rings(rings, bone, m, color)

    def capsule(self, a, b, ra, rb, bone, m, seg=16, cap=5, color=WHITE):
        a, b = Vector(a), Vector(b)
        seg, cap = self.n(seg, 6), self.n(cap, 2)
        u = (b - a).normalized()
        v = u.orthogonal().normalized()
        w = u.cross(v)
        profile = []
        for k in range(cap + 1):
            phi = -math.pi / 2 + (math.pi / 2) * k / cap
            profile.append((a + u * ra * math.sin(phi), ra * math.cos(phi)))
        for k in range(cap + 1):
            phi = (math.pi / 2) * k / cap
            profile.append((b + u * rb * math.sin(phi), rb * math.cos(phi)))
        rings = []
        for center, rad in profile:
            rings.append([center] if rad < 1e-6 else
                         [center + (v * math.cos(2 * math.pi * j / seg) + w * math.sin(2 * math.pi * j / seg)) * rad for j in range(seg)])
        self.rings(rings, bone, m, color)

    def tube(self, pts, radius, bone, m, seg=8, color=WHITE, caps=True):
        """Rura po punktach; radius: liczba albo funkcja t (0..1) -> promień (np. żebrowany wąż)."""
        pts = [Vector(p) for p in pts]
        seg = self.n(seg, 4)
        n = len(pts)
        rings, side = [], None
        for i in range(n):
            t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
            side = t.orthogonal().normalized() if side is None else (side - t * side.dot(t)).normalized()
            up = t.cross(side)
            r = radius(i / max(1, n - 1)) if callable(radius) else radius
            rings.append([pts[i] + (side * math.cos(k / seg * math.tau) + up * math.sin(k / seg * math.tau)) * r for k in range(seg)])
        if caps:
            rings = [[pts[0]]] + rings + [[pts[-1]]]
        self.rings(rings, bone, m, color)

    def strap(self, pts, width, thick, bone, m, color=WHITE, normals=None, axis_of=None):
        """Pasek (szelki, pas) po punktach, płaską stroną do bryły. Kierunek na zewnątrz: normals (normalne
        powierzchni pod punktami, np. z farmer.snapped) albo axis_of(p) -> punkt osi, od którego się go liczy."""
        pts = [Vector(p) for p in pts]
        n = len(pts)
        rings = []
        for i in range(n):
            t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
            out = Vector(normals[i]) if normals else pts[i] - Vector(axis_of(pts[i]))
            out = (out - t * out.dot(t)).normalized()
            b = t.cross(out)
            c = pts[i]
            rings.append([c + b * width / 2 + out * thick / 2, c - b * width / 2 + out * thick / 2,
                          c - b * width / 2 - out * thick / 2, c + b * width / 2 - out * thick / 2])
        rings = [[pts[0]]] + rings + [[pts[-1]]]
        self.rings(rings, bone, m, color, smooth=False)

    def torus(self, center, axis, R, r, bone, m, seg=32, rs=8, color=WHITE, scale=(1.0, 1.0)):
        """Pierścień wokół osi `axis`; scale: spłaszczenie (elipsa) w osiach poprzecznych."""
        axis = Vector(axis).normalized()
        rot = axis.to_track_quat("Z", "Y").to_matrix()
        center = Vector(center)
        seg, rs = self.n(seg, 8), self.n(rs, 4)
        rings = []
        for k in range(seg + 1):
            a = k / seg * math.tau
            d = Vector((math.cos(a) * scale[0], math.sin(a) * scale[1], 0))
            c = d * R
            nd = Vector((math.cos(a), math.sin(a), 0))
            rings.append([center + rot @ (c + nd * math.cos(s / rs * math.tau) * r + Vector((0, 0, math.sin(s / rs * math.tau) * r)))
                          for s in range(rs)])
        self.rings(rings, bone, m, color)

    def lathe(self, profile, center, bone, m, seg=24, axis=(0, 0, 1), color=WHITE):
        """Bryła obrotowa z profilu [(r, h)] wokół osi `axis` przez `center`; r = 0 to biegun."""
        rot = Vector(axis).normalized().to_track_quat("Z", "Y").to_matrix()
        center = Vector(center)
        seg = self.n(seg, 8)
        rings = []
        for r, h in profile:
            rings.append([center + rot @ Vector((0, 0, h))] if r < 1e-6 else
                         [center + rot @ Vector((math.cos(k / seg * math.tau) * r, math.sin(k / seg * math.tau) * r, h)) for k in range(seg)])
        self.rings(rings, bone, m, color)

    def finish(self, name, rig=None):
        me = bpy.data.meshes.new(name)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(m)
        o = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(o)
        for g in self.groups:
            o.vertex_groups.new(name=g)
        if rig:
            o.parent = rig
            mod = o.modifiers.new("Armature", "ARMATURE")
            mod.object = rig
        return o


def paint(obj, color):
    """Kolor `Col` dla całej siatki (siatki spoza Kit, np. bańka hełmu)."""
    me = obj.data
    attr = me.color_attributes.get("Col") or me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    for d in attr.data:
        d.color = color


def tris(obj):
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


def decimate(obj, target):
    """Uproszczenie siatki do ok. `target` trójkątów (zwijanie krawędzi; kolor i materiały zostają).
    Przed wagami skóry: wagi liczy się na siatce docelowej."""
    have = tris(obj)
    if have <= target:
        return obj
    mod = obj.modifiers.new("Decimate", "DECIMATE")
    mod.ratio = target / have
    me = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    obj.modifiers.remove(mod)
    old = obj.data
    obj.data = me
    me.name = old.name
    bpy.data.meshes.remove(old)
    for p in me.polygons:
        p.use_smooth = True
    return obj


def tint(obj, fn):
    """Zmiana koloru `Col` wierzchołek po wierzchołku: fn(punkt, normalna, kolor) -> kolor (zużycie, brud, kurz)."""
    attr = obj.data.color_attributes["Col"]
    mw = obj.matrix_world
    nm = mw.to_3x3()
    for v, d in zip(obj.data.vertices, attr.data):
        d.color = fn(mw @ v.co, (nm @ v.normal).normalized(), tuple(d.color))


def mottle(p, scale=14.0, amount=0.05):
    """Gładka plamistość tkaniny: mnożnik koloru 1 ± amount, zależny od położenia (powtarzalny)."""
    return 1.0 + amount * noise.noise(Vector(p) * scale)


def join(objs, name):
    """Łączy siatki w jedną (`name`): jedna siatka = mniej węzłów; grupy wierzchołków, kolory i materiały zostają."""
    target = objs[0]
    with bpy.context.temp_override(active_object=target, object=target, selected_objects=objs, selected_editable_objects=objs):
        bpy.ops.object.join()
    target.name = name
    target.data.name = name
    return target


def metaball_mesh(name, elements, resolution=0.014, color=WHITE, material=None):
    """Siatka z metakul (gładkie przejścia jak tkanina na ciele). elements: (typ, punkt, wymiary, obrót):
    ("BALL", c, r), ("CAPSULE", a, b, r), ("ELLIPSOID", c, (rx, ry, rz)) w metrach powierzchni."""
    mb = bpy.data.metaballs.new(name + "MB")
    mb.resolution = mb.render_resolution = resolution
    mb.threshold = 0.6
    for el in elements:
        kind = el[0]
        e = mb.elements.new(type=kind)
        e.stiffness = 2.0
        if kind == "BALL":
            e.co, e.radius = el[1], el[2] / MB_K
        elif kind == "CAPSULE":
            a, b, r = Vector(el[1]), Vector(el[2]), el[3]
            e.co = (a + b) / 2
            e.radius = r / MB_K
            e.size_x = (b - a).length / 2
            e.rotation = Vector((1, 0, 0)).rotation_difference((b - a).normalized())
        elif kind == "ELLIPSOID":
            e.co = el[1]
            e.radius = 1.0 / MB_K
            e.size_x, e.size_y, e.size_z = el[2]
            if len(el) > 3:
                e.rotation = el[3]
    tmp = bpy.data.objects.new(name + "MB", mb)  # nazwa bez kropki: osobna rodzina metakul
    bpy.context.scene.collection.objects.link(tmp)
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(tmp)
    bpy.data.metaballs.remove(mb)
    me.name = name
    if material:
        me.materials.append(material)
    for p in me.polygons:
        p.use_smooth = True
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    paint(o, color)
    return o
