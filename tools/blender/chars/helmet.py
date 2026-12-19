"""Hełm farmera: nieprzezroczysta bańka z wizjerem (wybrany wariant D, 2026-12-01) i narzędzia siatek.
Używają tego: tools/blender/helmet_sketch.py (szkic wariantów) i tools/blender/player_helmet.py (model do gry).

Bańka: kula R = 0,22 m (stara szklana 0,27 m), środek 2,5 cm pod środkiem głowy (dół na kołnierzu, czubek pod
kapeluszem), wizjer z przodu (zaokrąglony prostokąt), cienka linia łączenia, śruby po bokach, linia przez tył i kratka
na karku. Przód = -Y (Blender), Z w górę; współrzędne w pozie spoczynkowej szkieletu PlayerRig.
"""
import bpy, bmesh, math
from mathutils import Vector

BUBBLE_R = 0.22
## O ile kapelusz siedzi niżej niż na starej bańce (prośba autora: „niech nachodzi na hełm trochę niżej”).
HAT_DROP = 0.05
## Materiały hełmu w siatce farmera (rozpoznawane po nazwie przy ponownym uruchomieniu skryptu).
HELMET_MATS = ("PL_HelmetShell", "PL_VisorAmber", "PL_HelmetDark")


def mat(name, color, rough=0.5, metal=0.0, alpha=1.0, emit=None, strength=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Alpha"].default_value = alpha
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1)
        b.inputs["Emission Strength"].default_value = strength
    return m


def materials():
    """Materiały wybranego wariantu D: ciepła biel, bursztynowy wizjer (lekko świeci), ciemne detale."""
    return {
        "white": mat("PL_HelmetShell", (0.93, 0.91, 0.86), 0.3),
        "amber": mat("PL_VisorAmber", (0.9, 0.36, 0.04), 0.06, 0.25, emit=(1.0, 0.45, 0.08), strength=0.35),
        "dark": mat("PL_HelmetDark", (0.1, 0.1, 0.12), 0.5),
    }


# ------------------------------------------------------------------ budowa siatek

class Mesh:
    def __init__(self):
        self.bm = bmesh.new()
        self.mats = []

    def mi(self, m):
        if m not in self.mats:
            self.mats.append(m)
        return self.mats.index(m)

    def quad_grid(self, pts, mat_fn, wrap_v=True):
        """pts[i][j] -> Vector (i: wiersze, j: kolumny); mat_fn(i, j) -> materiał ściany."""
        rows = [[self.bm.verts.new(p) for p in row] for row in pts]
        ni, nj = len(rows), len(rows[0])
        for i in range(ni - 1):
            for j in range(nj if wrap_v else nj - 1):
                j2 = (j + 1) % nj
                try:
                    f = self.bm.faces.new([rows[i][j], rows[i][j2], rows[i + 1][j2], rows[i + 1][j]])
                except ValueError:
                    continue
                f.material_index = self.mi(mat_fn(i, j))
                f.smooth = True

    def finish(self, name):
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=1e-6)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        me = bpy.data.meshes.new(name)
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(m)
        o = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(o)
        return o


def tube(mesh, pts, radius, m, seg=10, closed=False):
    n = len(pts)
    rows = []
    side = None
    for i in range(n):
        a = pts[(i - 1) % n] if closed else pts[max(i - 1, 0)]
        c = pts[(i + 1) % n] if closed else pts[min(i + 1, n - 1)]
        t = (c - a).normalized()
        side = t.orthogonal().normalized() if side is None else (side - t * side.dot(t)).normalized()
        up = t.cross(side)
        r = radius(i / max(1, n - 1)) if callable(radius) else radius
        rows.append([pts[i] + (side * math.cos(k / seg * math.tau) + up * math.sin(k / seg * math.tau)) * r for k in range(seg)])
    if closed:
        rows.append(rows[0])
    mesh.quad_grid(rows, lambda i, j: m)


def lathe(mesh, profile, center, m, seg=24, axis=Vector((0, 0, 1))):
    """Bryła obrotowa z profilu [(r, h)] wokół osi `axis` przez `center`."""
    rot = axis.to_track_quat("Z", "Y").to_matrix()
    rows = [[center + rot @ Vector((math.cos(k / seg * math.tau) * r, math.sin(k / seg * math.tau) * r, h)) for k in range(seg)]
            for r, h in profile]
    mesh.quad_grid(rows, lambda i, j: m)


class Shell:
    """Bańka: kula wokół `center`, od dołu otwarta otworem na szyję o promieniu `neck_r`, który schodzi krótkim
    pierścieniem do kołnierza (`bottom`). Punkt na bańce: azymut a (0 = przód, -Y; dodatni w lewo postaci, +X) i wysokość z."""

    def __init__(self, center, R, bottom=1.395, neck_r=0.152):
        self.c, self.R = center, R
        e0 = -math.acos(neck_r / R)
        prof = []
        for k in range(17):
            e = e0 + (math.pi / 2 - e0) * k / 16
            prof.append((max(1e-4, R * math.cos(e)), center.z + R * math.sin(e)))
        self.profile = [(neck_r, bottom)] + prof

    def radius_at(self, z):
        p = self.profile
        if z <= p[0][1]:
            return p[0][0]
        for (r0, z0), (r1, z1) in zip(p, p[1:]):
            if z0 <= z <= z1:
                return r0 + (r1 - r0) * (z - z0) / max(1e-6, z1 - z0)
        return p[-1][0]

    def point(self, a, z, out=0.0):
        r = self.radius_at(z) + out
        return Vector((self.c.x + math.sin(a) * r, self.c.y - math.cos(a) * r, z))

    def build(self, mesh, mat_fn, seg=48):
        rows = [[self.point(k / seg * math.tau, z) for k in range(seg)] for _, z in self.profile]
        zs = [z for _, z in self.profile]

        def face_mat(i, j):
            a = ((j + 0.5) / seg) * math.tau
            if a > math.pi:
                a -= math.tau
            return mat_fn(a, (zs[i] + zs[i + 1]) / 2)

        mesh.quad_grid(rows, face_mat)

    def visor_line(self, mesh, aw, zc, zh, m, radius=0.0055, out=0.002, n=72, p=4.0):
        """Cienka linia łączenia wokół wizjera (zaokrąglony prostokąt, superelipsa stopnia p)."""
        pts = []
        for t in range(n):
            th = t / n * math.tau
            ca, sa = math.cos(th), math.sin(th)
            pts.append(self.point(aw * math.copysign(abs(ca) ** (2 / p), ca), zc + zh * math.copysign(abs(sa) ** (2 / p), sa), out))
        tube(mesh, pts, radius, m, 6, closed=True)


def in_visor(a, z, aw, zc, zh, p=4.0):
    return abs(a / aw) ** p + abs((z - zc) / zh) ** p < 1.0


# ------------------------------------------------------------------ farmer

def head_center(body):
    """Środek i rozmiar głowy farmera (skóra i włosy powyżej szyi) w pozie spoczynkowej."""
    pts = []
    for p in body.data.polygons:
        name = body.data.materials[p.material_index].name
        if name in ("PL_Skin", "PL_Hair"):
            for vi in p.vertices:
                v = body.matrix_world @ body.data.vertices[vi].co
                if v.z > 1.47:
                    pts.append(v)
    lo = Vector((min(v.x for v in pts), min(v.y for v in pts), min(v.z for v in pts)))
    hi = Vector((max(v.x for v in pts), max(v.y for v in pts), max(v.z for v in pts)))
    return (lo + hi) / 2, hi - lo


def bubble(c, name, shell_mat, visor_mat, dark_mat, bottom=1.395):
    """Bańka wokół głowy o środku `c`; zwraca nowy obiekt (osobna siatka). bottom: wysokość dolnej krawędzi
    pierścienia na szyi (domyślnie farmer v1; nowy szkielet podaje swoją)."""
    s = Shell(Vector((c.x, c.y, c.z - 0.025)), BUBBLE_R, bottom)
    m = Mesh()
    aw, zc, zh = math.radians(68), c.z - 0.012, 0.1
    s.build(m, lambda a, z: visor_mat if in_visor(a, z, aw, zc, zh) else shell_mat, 64)
    s.visor_line(m, aw, zc, zh, dark_mat)
    tube(m, [s.point(math.pi, c.z - 0.06 + 0.27 * k / 12, 0.002) for k in range(13)], 0.004, dark_mat, 6)
    for side in (-1, 1):  # śruby mocujące wizjer, po bokach
        p = s.point(side * math.radians(96), c.z - 0.01)
        nrm = (p - Vector((c.x, c.y, c.z - 0.025))).normalized()
        lathe(m, [(0.0, 0.0), (0.032, 0.0), (0.034, 0.008), (0.028, 0.016), (0.0, 0.018)], p - nrm * 0.003, dark_mat, 18, nrm)
    for k in range(3):  # kratka na karku
        z = c.z - 0.13 + k * 0.022
        tube(m, [s.point(math.pi + math.radians(-16 + 32 * t / 8), z, 0.003) for t in range(9)], 0.005, dark_mat, 6)
    return m.finish(name)


def hat_vertices(mesh):
    """Wierzchołki kapelusza: słoma i wstążka powyżej 1,65 m (ten sam czerwony materiał ma chustka na szyi)."""
    out = set()
    for p in mesh.polygons:
        name = mesh.materials[p.material_index].name
        if name == "PL_Straw" or (name == "PL_HatBand" and min(mesh.vertices[v].co.z for v in p.vertices) > 1.65):
            out.update(p.vertices)
    return sorted(out)


def lower_hat(body, drop):
    """Kapelusz `drop` m niżej niż w oryginale; ile już obniżono, zapisane we właściwości obiektu (bez kumulacji)."""
    done = float(body.get("hat_drop", 0.0))
    delta = drop - done
    if abs(delta) > 1e-6:
        for vi in hat_vertices(body.data):
            body.data.vertices[vi].co.z -= delta
    body["hat_drop"] = drop
    return delta
