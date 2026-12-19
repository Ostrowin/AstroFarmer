extends RefCounted
## Kosmiczna flora do szkicu farmy (tests/_farm_mood.gd): sześć gatunków z detalem i reakcją na dotyk.
## Zasada reakcji: każda roślina ma jedną liczbę 0..1 ("dotyk"), którą na procesorze liczy sprężyna (tylko dla roślin
## przy farmerze i tych, które jeszcze wracają), a resztę robi shader: zwija, składa, wciąga, rozkręca.
## Liczba siedzi w INSTANCE_CUSTOM.a, kolor rośliny w .rgb.
##
## Dane wierzchołka: COLOR.r = ciało, .g = świecący rdzeń, .b = gradient (0 nasada, 1 czubek), .a = 0 gdy część lewituje;
## UV = powierzchnia (dookoła, wzdłuż); UV2.x = kolor dodatkowy 0..1, UV2.y = numer części (kolejność ruchu);
## CUSTOM0 = punkt złożenia części (xyz) i waga (nieśmiałek: cos, sin, odległość od nasady, długość liścia).

const KINDS := ["jelly", "coil", "gyro", "plates", "pipes", "shy", "pillow"]
const NAMES := {"jelly": "Unosek", "coil": "Sprezyniec", "gyro": "Zyrokwiat", "plates": "Talerzowiec", "pipes": "Organki", "shy": "Niesmialek", "pillow": "Poduszka"}
## Ruch: [falowanie, obrót, ugięcie, podskakiwanie, numer gatunku dla shadera].
const TUNE := {"jelly": [0.035, 0.12, 0.15, 0.0, 1], "coil": [0.0, 0.0, 0.8, 0.10, 2], "gyro": [0.02, 0.7, 0.15, 0.0, 3],
	"plates": [0.02, 0.35, 0.15, 0.0, 4], "pipes": [0.0, 0.0, 0.1, 0.0, 5], "shy": [0.0, 0.0, 0.35, 0.0, 6], "pillow": [0.0, 0.0, 0.0, 0.0, 7]}
## Dotyk: [promień (m), sztywność przy dotknięciu, sztywność powrotu, tłumienie, ile dostają sąsiedzi do 1,5 m].
const TOUCH := {"jelly": [0.75, 60.0, 5.0, 4.0, 0.35], "coil": [0.65, 260.0, 190.0, 3.4, 0.0], "gyro": [0.8, 40.0, 3.0, 3.4, 0.25],
	"plates": [0.7, 70.0, 5.0, 4.5, 0.0], "pipes": [0.95, 120.0, 2.2, 3.2, 0.5], "shy": [0.75, 55.0, 2.4, 3.2, 0.0], "pillow": [0.45, 220.0, 90.0, 8.0, 0.0]}

const SHADER := """
shader_type spatial;
render_mode cull_disabled;
#include "res://art/materials/common.gdshaderinc"
uniform int kind = 0;
uniform vec3 stem : source_color; uniform vec3 core : source_color;
uniform vec3 pal[9];
uniform float hover = 0.0; uniform float spin = 0.0; uniform float sway = 0.3; uniform float bounce = 0.0;
varying vec3 tint; varying vec3 second; varying float acc; varying float part; varying float touch; varying float seed;

mat2 rot(float a) { return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))); }

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float sc = length(MODEL_MATRIX[1].xyz);
	seed = hash(root.xz);
	float ph = seed * 6.2832;
	float slow = 1.0 / sqrt(max(sc, 1.0));
	float fl = 1.0 - COLOR.a;
	touch = INSTANCE_CUSTOM.a;
	float x = touch, xc = clamp(touch, 0.0, 1.0);
	acc = UV2.x; part = UV2.y;
	vec3 fold = CUSTOM0.xyz;

	if (kind == 1) {
		// unosek: klosz składa płaty i podskakuje, nitki wciągają się pod niego
		VERTEX = mix(VERTEX, fold, CUSTOM0.w * xc);
		if (fl > 0.5) {
			float low = smoothstep(0.62, 0.40, VERTEX.y);
			VERTEX.xz *= 1.0 - 0.42 * xc * low;
			VERTEX.y += 0.16 * x - 0.05 * xc * low;
		}
	} else if (kind == 2) {
		// sprężyniec: ściska się i rozpycha na boki
		VERTEX.y *= 1.0 - 0.68 * x;
		VERTEX.xz *= 1.0 + 0.30 * x;
	} else if (kind == 3) {
		// żyrokwiat: obręcze kładą się w jednej płaszczyźnie, rosną i przyspieszają
		if (fl > 0.5 && part > 0.5) {
			VERTEX.y = mix(VERTEX.y, 0.56 + 0.012 * (part - 2.0), 0.9 * xc);
			vec2 d = VERTEX.xz;
			VERTEX.xz = mix(d, normalize(d + vec2(0.0001)) * (0.07 + 0.062 * part) * 1.15, 0.8 * xc);
			VERTEX.xz = rot((part - 2.0 + step(2.0, part)) * 9.0 * x) * VERTEX.xz;
		} else if (fl > 0.5) { VERTEX = mix(VERTEX, vec3(0.0, 0.56, 0.0), -0.35 * xc); }
	} else if (kind == 4) {
		// talerzowiec: talerze spadają na siebie po kolei od dołu, potem wracają
		float xi = clamp(xc * 2.0 - part / 6.0, 0.0, 1.0);
		if (fl > 0.5) { VERTEX.y -= (0.05 + 0.058 * part) * xi; }
	} else if (kind == 5) {
		// organki: pióropusz chowa się do rurki, potem rurka wsuwa się w ziemię
		float xi = clamp(xc * 1.7 - part / 8.0 * 0.7, 0.0, 1.0);
		VERTEX = mix(VERTEX, fold, CUSTOM0.w * smoothstep(0.0, 0.5, xi));
		VERTEX.y *= 1.0 - 0.62 * smoothstep(0.3, 1.0, xi);
	} else if (kind == 6) {
		// nieśmiałek: liść zwija się w ślimak od czubka
		vec2 d = CUSTOM0.xy; float s = CUSTOM0.z, len = CUSTOM0.w;
		float lazy = 0.5 + 0.5 * sin(TIME * 0.7 + ph + part);
		float a0 = 0.30 - 0.22 * xc;
		float cv = mix(1.25 + 0.25 * lazy, 8.0, xc) / len * (0.35 + 0.65 * s / len);
		float a = a0 + cv * s;
		float px = (cos(a0) - cos(a)) / cv, py = (sin(a) - sin(a0)) / cv;
		vec3 out_d = vec3(d.x, 0.0, d.y), side = vec3(-d.y, 0.0, d.x);
		vec3 nn = -out_d * cos(a) + vec3(0.0, sin(a), 0.0);
		if (len > 0.0) {
			VERTEX = out_d * (0.025 + px) + vec3(0.0, 0.03 + py, 0.0) + side * VERTEX.x * (1.0 - 0.35 * xc) + nn * VERTEX.y;
			NORMAL = normalize(nn * NORMAL.y + side * NORMAL.x);
		}
	} else if (kind == 7) {
		VERTEX.y *= 1.0 - 0.5 * x;
		VERTEX.xz *= 1.0 + 0.16 * x;
	}

	float a = (TIME * spin * slow + ph) * fl;
	VERTEX.xz = rot(a) * VERTEX.xz;
	NORMAL.xz = rot(a) * NORMAL.xz;
	VERTEX.y += sin(TIME * 1.4 * slow + ph + (kind == 4 ? part * 0.8 : 0.0)) * hover * fl * (1.0 - xc);
	VERTEX.y *= 1.0 + bounce * sin(TIME * 2.6 * slow + ph) * (1.0 - xc);
	VERTEX.xz += vec2(sin(TIME * 1.1 * slow + ph), cos(TIME * 0.9 * slow + ph)) * 0.09 * VERTEX.y * VERTEX.y * sway;
	tint = INSTANCE_CUSTOM.rgb;
	second = pal[int(hash(root.zx + 7.0) * 8.99)];
	// drugi kolor zbyt podobny do pierwszego: bierz następny z palety
	if (distance(second, tint) < 0.35) { second = pal[(int(hash(root.zx + 7.0) * 8.99) + 4) % 9]; }
}

float line(float v, float w) { float d = abs(fract(v) - 0.5); return smoothstep(0.5 - w, 0.5 - w * 0.4, d); }

void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	float f = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float g = COLOR.b;
	float near = 1.0 - smoothstep(9.0, 22.0, -VERTEX.z);
	vec3 a = mix(tint, second, acc);
	vec3 lightc = mix(a, vec3(1.0), 0.55);
	vec3 deep = a * vec3(0.50, 0.38, 0.66);
	vec3 body = mix(deep, a, smoothstep(0.0, 0.7, g));
	float shine = 0.0;

	if (kind == 1 && acc < 0.5) {
		// klosz: ciemniejsze żyłki od czubka, jasny brzeg, plamki drugiego koloru
		float v = UV.y;
		float ribs = line(UV.x * 21.0 + 0.5, 0.16) * smoothstep(0.15, 0.4, v);
		float fork = line(UV.x * 42.0 + sin(v * 9.0) * 0.4, 0.12) * smoothstep(0.55, 0.8, v);
		body = mix(body, deep, max(ribs, fork) * 0.55 * near);
		body = mix(body, mix(second, vec3(1.0), 0.2), smoothstep(0.30, 0.02, v) * 0.9);
		vec2 q = vec2(UV.x * 14.0, v * 6.0); vec2 c = floor(q);
		float r = 0.12 + 0.24 * hash(c + seed * 40.0);
		body = mix(body, lightc, smoothstep(r, r - 0.08, length(fract(q) - 0.5)) * step(0.45, hash(c + 3.0)) * step(0.2, v) * 0.8);
		shine = smoothstep(0.9, 1.0, v);
	} else if (kind == 2) {
		// sprężyniec: paski wzdłuż zwoju i przejście koloru ku górze
		body = mix(body, second, smoothstep(0.35, 0.95, UV.y) * 0.75 * (1.0 - acc));
		body = mix(body, deep, line(UV.y * 64.0, 0.14) * 0.5 * near);
		body = mix(body, lightc, smoothstep(0.32, 0.22, abs(UV.x - 0.25)) * 0.35);
	} else if (kind == 3) {
		// obręcze: nacięcia jak na pokrętle
		body = mix(body, deep, line(UV.y * 24.0, 0.16) * 0.6 * near * step(0.5, part));
		body = mix(body, lightc, smoothstep(0.7, 1.0, sin(UV.x * 6.2832) * 0.5 + 0.5) * 0.4);
	} else if (kind == 4) {
		// talerze: słoje i promienie, świecąca krawędź
		float v = UV.y;
		body = mix(a, deep, 0.5 * line(v * 9.0, 0.2) * near);
		body = mix(body, second, smoothstep(0.35, 0.75, sin(UV.x * 6.2832 * 12.0 + sin(v * 8.0)) * 0.5 + 0.5) * 0.45 * step(0.5, v));
		shine = smoothstep(0.08, 0.0, abs(v - 0.47));
		body = mix(body, lightc, shine);
	} else if (kind == 5) {
		// organki: pierścienie, pory i jasny kołnierz
		body = mix(body, deep, line(UV.y * 15.0, 0.22) * 0.5 * (1.0 - acc));
		vec2 q = vec2(UV.x * 10.0, UV.y * 15.0 + 0.5); vec2 c = floor(q);
		body = mix(body, lightc, smoothstep(0.26, 0.16, length(fract(q) - 0.5)) * step(0.5, hash(c + seed * 30.0)) * 0.9 * (1.0 - acc) * near);
		body = mix(body, second, smoothstep(0.62, 0.74, UV.y) * 0.8 * (1.0 - acc));
	} else if (kind == 6) {
		// nieśmiałek: gruby nerw, żyłki na skos, barwny brzeg i oczka z rosy
		float u = abs(UV.x - 0.5) * 2.0, v = UV.y;
		body = mix(mix(deep, a, smoothstep(0.0, 0.5, v)), second, smoothstep(0.55, 1.0, v) * 0.7);
		body = mix(body, lightc, smoothstep(0.16, 0.06, u));
		body = mix(body, deep, line(v * 13.0 - u * 1.6, 0.13) * step(0.12, u) * 0.6 * near);
		body = mix(body, mix(second, vec3(1.0), 0.35), smoothstep(0.80, 0.92, u));
		shine = smoothstep(0.80, 0.92, u) * 0.5;
	} else if (kind == 7) {
		// poduszka: sześciokątne łuski z ciemną fugą i jasnym guzkiem
		vec2 q = vec2(UV.x * 16.0, UV.y * 9.0);
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 c = floor(q); float d = length((fract(q) - 0.5) * vec2(0.9, 1.0));
		float keep = smoothstep(0.98, 0.88, UV.y) * (1.0 - acc);
		body = mix(body, deep, smoothstep(0.36, 0.50, d) * 0.75 * near * keep);
		body = mix(body, mix(second, vec3(1.0), 0.25), smoothstep(0.24, 0.14, d) * step(0.35, hash(c + seed * 20.0)) * keep);
		// dotknięta: fala koloru od środka
		body = mix(body, second, smoothstep(0.25, 0.0, abs(UV.y - 1.0 + clamp(touch, 0.0, 1.0))) * step(0.05, touch) * 0.8);
	}

	// perłowy połysk na krawędzi
	vec3 ir = 0.5 + 0.5 * cos(6.2832 * (f * 0.9 + g * 0.35 + vec3(0.0, 0.33, 0.67)));
	body = mix(body, ir * 0.5 + a * 0.6, 0.22 * smoothstep(0.3, 0.95, f));
	vec3 st = stem * (0.75 + 0.8 * g);
	st = mix(st, st * 1.9 + 0.05, line(UV.y * 9.0, 0.16) * 0.5 * near);
	vec3 c = mix(st, body, COLOR.r);
	c = mix(c, core, COLOR.g);
	ALBEDO = c;
	BACKLIGHT = c * 0.45 * COLOR.r;
	ROUGHNESS = mix(0.7, 0.32, COLOR.r); SPECULAR = 0.5;
	RIM = 0.3; RIM_TINT = 0.6;
	float tc = clamp(touch, 0.0, 1.0);
	EMISSION = core * COLOR.g * (0.35 + 1.9 * night + 1.6 * tc)
		+ body * COLOR.r * (0.04 + night * (0.20 + 0.5 * f * f) + 0.16 * tc * (0.4 + f))
		+ lightc * shine * (0.15 + 0.9 * night + 0.5 * tc) * COLOR.r;
}
"""

## Stan dotyku aktywnych roślin: klucz [gatunek, numer] -> Vector2(wartość, prędkość).
var active := {}
var _nodes := {}
var _pos := {}
var _size := {}
var _tint := {}
var _acc := 0.0
var _part := 0.0
var _fold := Color(0, 0, 0, 0)


# --- Sadzenie -------------------------------------------------------------------

## lists: gatunek -> Array[Transform3D], tints: gatunek -> Array[Color] (liniowe).
func plant(parent: Node3D, lists: Dictionary, tints: Dictionary, palette: Array, stem: Color, core: Color) -> void:
	var pal := PackedVector3Array()
	for c: Color in palette:
		var l := c.srgb_to_linear()
		pal.append(Vector3(l.r, l.g, l.b))
	var shader := Shader.new()
	shader.code = SHADER
	for k: String in KINDS:
		var list: Array = lists.get(k, [])
		if list.is_empty():
			continue
		var mesh := build(k)
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("pal", pal)
		mat.set_shader_parameter("stem", stem)
		mat.set_shader_parameter("core", core)
		for i in 5:
			mat.set_shader_parameter(["hover", "spin", "sway", "bounce", "kind"][i], TUNE[k][i])
		mesh.surface_set_material(0, mat)
		mesh.custom_aabb = AABB(Vector3(-0.6, -0.1, -0.6), Vector3(1.2, 1.2, 1.2))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = list.size()
		_pos[k] = PackedVector2Array()
		_size[k] = PackedFloat32Array()
		_tint[k] = tints[k]
		for i in list.size():
			var t: Transform3D = list[i]
			mm.set_instance_transform(i, t)
			var c: Color = tints[k][i]
			mm.set_instance_custom_data(i, Color(c.r, c.g, c.b, 0.0))
			(_pos[k] as PackedVector2Array).append(Vector2(t.origin.x, t.origin.z))
			(_size[k] as PackedFloat32Array).append(t.basis.y.length())
		# tablice Packed w słowniku to kopie: zapisz wynik
		var ps := PackedVector2Array()
		var ss := PackedFloat32Array()
		for t: Transform3D in list:
			ps.append(Vector2(t.origin.x, t.origin.z))
			ss.append(t.basis.y.length())
		_pos[k] = ps
		_size[k] = ss
		var node := MultiMeshInstance3D.new()
		node.name = "Flora_" + k
		node.multimesh = mm
		node.set_meta("no_outline", true)
		parent.add_child(node)
		_nodes[k] = node


# --- Dotyk ----------------------------------------------------------------------

## Jedna klatka: farmer w punkcie p (XZ) dotyka roślin w promieniu, sąsiedzi reagują słabiej, reszta wraca sprężyną.
func step_touch(p: Vector2, delta: float) -> void:
	for k: String in _nodes:
		var tune: Array = TOUCH[k]
		var pos: PackedVector2Array = _pos[k]
		var size: PackedFloat32Array = _size[k]
		var mm := (_nodes[k] as MultiMeshInstance3D).multimesh
		for i in pos.size():
			var key := [k, i]
			var big := size[i] > 2.5
			var r: float = float(tune[0]) * (1.0 if not big else size[i] * 0.30)
			var d := pos[i].distance_to(p)
			var target := 1.0 if d < r else (float(tune[4]) * (1.0 - smoothstep(r, r + 1.0, d)) if not big else 0.0)
			if target <= 0.01 and not active.has(key):
				continue
			var s: Vector2 = active.get(key, Vector2.ZERO)
			var stiff: float = tune[1] if target > s.x else tune[2]
			var damp: float = tune[3]
			if big:
				stiff *= 0.15
				damp *= 0.5
			# dwa półkroki: sztywne sprężyny nie wybuchają przy długiej klatce
			for h in 4:
				s.y += ((target - s.x) * stiff - s.y * damp) * delta * 0.25
				s.x += s.y * delta * 0.25
			s.x = clampf(s.x, -0.45, 1.25)
			if target <= 0.01 and absf(s.x) < 0.004 and absf(s.y) < 0.02:
				active.erase(key)
				s = Vector2.ZERO
			else:
				active[key] = s
			_write(mm, k, i, s.x)


## Do zdjęć: wszystkie rośliny gatunku w zadanym stanie.
func force(k: String, x: float) -> void:
	var mm := (_nodes[k] as MultiMeshInstance3D).multimesh
	for i in mm.instance_count:
		_write(mm, k, i, x)


func _write(mm: MultiMesh, k: String, i: int, x: float) -> void:
	var c: Color = _tint[k][i]
	mm.set_instance_custom_data(i, Color(c.r, c.g, c.b, x))


# --- Cegiełki siatek --------------------------------------------------------------

func build(k: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	_acc = 0.0
	_part = 0.0
	_fold = Color(0, 0, 0, 0)
	call("_" + k, st)
	st.index()
	return st.commit()


func _grid(st: SurfaceTool, pts: Array, nrm: Array, col: Array) -> void:
	var n := pts.size() - 1
	var m := (pts[0] as Array).size() - 1
	for i in n:
		for j in m:
			for q: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				st.set_color(col[q.x][q.y])
				st.set_normal(nrm[q.x][q.y])
				st.set_uv(Vector2(float(q.y) / m, float(q.x) / n))
				st.set_uv2(Vector2(_acc, _part))
				st.set_custom(0, _fold)
				st.add_vertex(pts[q.x][q.y])


func _ball(st: SurfaceTool, at: Vector3, r: Vector3, c: Color, seg := 10, b0 := 0.2, b1 := 1.0) -> void:
	var pts := []
	var nrm := []
	var col := []
	var rows := maxi(seg / 2, 3)
	for i in rows + 1:
		var t := PI * i / rows
		pts.append([])
		nrm.append([])
		col.append([])
		for j in seg + 1:
			var a := TAU * j / seg
			var d := Vector3(sin(t) * cos(a), -cos(t), sin(t) * sin(a))
			pts[i].append(at + d * r)
			nrm[i].append((d / r).normalized())
			col[i].append(Color(c.r, c.g, lerpf(b0, b1, float(i) / rows), c.a))
	_grid(st, pts, nrm, col)


func _tube(st: SurfaceTool, path: Array, radii: Array, c: Color, sides := 7, b0 := 0.0, b1 := 1.0) -> void:
	var pts := []
	var nrm := []
	var col := []
	var n := path.size()
	for i in n:
		var axis := ((path[mini(i + 1, n - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var u := axis.cross(Vector3(0.31, 0.12, 0.94)).normalized()
		var w := axis.cross(u)
		pts.append([])
		nrm.append([])
		col.append([])
		for j in sides + 1:
			var d := u * cos(TAU * j / sides) + w * sin(TAU * j / sides)
			pts[i].append((path[i] as Vector3) + d * float(radii[i]))
			nrm[i].append(d)
			col[i].append(Color(c.r, c.g, lerpf(b0, b1, float(i) / (n - 1)), c.a))
	_grid(st, pts, nrm, col)


## Bryła obrotowa z profilu (promień, wysokość). wave/lobes: falbana narastająca ku końcowi profilu, lift: falowanie w pionie.
func _lathe(st: SurfaceTool, at: Vector3, prof: Array, c: Color, sides := 18, wave := 0.0, lobes := 6, lift := 0.0) -> void:
	var pts := []
	var nrm := []
	var col := []
	var n := prof.size()
	for i in n:
		var t: Vector2 = (prof[mini(i + 1, n - 1)] as Vector2) - (prof[maxi(i - 1, 0)] as Vector2)
		var f := float(i) / (n - 1)
		pts.append([])
		nrm.append([])
		col.append([])
		for j in sides + 1:
			var a := TAU * j / sides
			var k := 1.0 + wave * cos(a * lobes) * f
			pts[i].append(at + Vector3(cos(a) * prof[i].x * k, prof[i].y + lift * cos(a * lobes) * f * f, sin(a) * prof[i].x * k))
			nrm[i].append((Vector3(cos(a) * t.y, -t.x, sin(a) * t.y) + Vector3(-sin(a), 0, cos(a)) * sin(a * lobes) * wave * lobes * 0.35 * t.length() * f).normalized())
			col[i].append(Color(c.r, c.g, f, c.a))
	_grid(st, pts, nrm, col)


## Obręcz; teeth > 0: brzeg w ząbki.
func _hoop(st: SurfaceTool, at: Vector3, big: float, small: float, tilt: Basis, c: Color, teeth := 0, steps := 36) -> void:
	var pts := []
	var nrm := []
	var col := []
	var up := tilt * Vector3.UP
	for i in steps + 1:
		var a := TAU * i / steps
		var out := tilt * Vector3(cos(a), 0, sin(a))
		var bump := 1.0 + (0.45 * maxf(sin(a * teeth), 0.0) if teeth > 0 else 0.0)
		pts.append([])
		nrm.append([])
		col.append([])
		for j in 7:
			var b := TAU * j / 6
			var d := out * cos(b) * (bump if cos(b) > 0.0 else 1.0) + up * sin(b) * 0.65
			pts[i].append(at + out * big + d * small)
			nrm[i].append((out * cos(b) + up * sin(b)).normalized())
			col[i].append(Color(c.r, c.g, 0.75, c.a))
	_grid(st, pts, nrm, col)


## Mięsisty liść przy ziemi: rynienka z wywiniętym czubkiem.
func _leaf(st: SurfaceTool, base: Vector3, yaw: float, length: float, width: float, rise: float, c: Color) -> void:
	var d := Vector3(cos(yaw), 0, sin(yaw))
	var s := Vector3(-sin(yaw), 0, cos(yaw))
	var pts := []
	var nrm := []
	var col := []
	for i in 7:
		var f := i / 6.0
		var w := width * pow(maxf(sin(PI * clampf(f * 0.92 + 0.08, 0.0, 1.0)), 0.0), 0.7)
		var mid := base + d * length * f + Vector3(0, rise * sin(f * 2.4), 0)
		pts.append([])
		nrm.append([])
		col.append([])
		for j in 5:
			var u := j / 2.0 - 1.0
			pts[i].append(mid + s * w * u + Vector3(0, w * 0.45 * u * u, 0))
			nrm[i].append((Vector3.UP - s * u * 0.7 - d * cos(f * 2.4) * 0.4).normalized())
			col[i].append(Color(c.r, c.g, 0.15 + 0.85 * f, c.a))
	_grid(st, pts, nrm, col)


# --- Gatunki ----------------------------------------------------------------------

## Unosek: siedem płatów klosza wisi nad korzeniem; korona listków na czubku, falbana, nitki z koralikami.
func _jelly(st: SurfaceTool) -> void:
	var c := Color(1, 0, 0, 0)
	var top := Vector3(0, 0.46, 0)
	# płaty: każdy to osobny wycinek klosza ze szparą, z zadartym brzegiem
	for k in 7:
		var pts := []
		var nrm := []
		var col := []
		var prof := [Vector2(0.03, 0.155), Vector2(0.075, 0.145), Vector2(0.12, 0.118), Vector2(0.158, 0.075), Vector2(0.182, 0.028), Vector2(0.208, -0.012), Vector2(0.245, -0.030), Vector2(0.272, -0.018)]
		for i in prof.size():
			var t: Vector2 = prof[mini(i + 1, 7)] - prof[maxi(i - 1, 0)]
			var f := i / 7.0
			pts.append([])
			nrm.append([])
			col.append([])
			for j in 9:
				var u := j / 4.0 - 1.0
				var open := 1.0 - 0.10 * f - 0.55 * pow(maxf(f - 0.72, 0.0) / 0.28, 2.0)
				var a := TAU * (k + 0.5 + 0.5 * u * open) / 7.0
				var puff := 1.0 + 0.09 * (1.0 - u * u) * sin(f * PI)
				pts[i].append(top + Vector3(cos(a) * prof[i].x * puff, prof[i].y * (1.0 + 0.05 * (1.0 - u * u)), sin(a) * prof[i].x * puff))
				nrm[i].append((Vector3(cos(a) * t.y, -t.x, sin(a) * t.y) * -1.0 + Vector3(-sin(a), 0, cos(a)) * u * t.length() * 0.6).normalized())
				col[i].append(Color(1, 0, 0.25 + 0.75 * f, 0))
		_grid(st, pts, nrm, col)
		var ae := TAU * (k + 0.5) / 7.0
		_ball(st, top + Vector3(cos(ae) * 0.285, -0.012, sin(ae) * 0.285), Vector3.ONE * 0.015, Color(0, 1, 0, 0), 6)
	# falbana pod spodem w drugim kolorze i świecące serce
	_acc = 1.0
	_lathe(st, top, [Vector2(0.03, 0.07), Vector2(0.09, 0.045), Vector2(0.135, 0.0), Vector2(0.16, -0.05), Vector2(0.185, -0.075)], c, 56, 0.12, 14, 0.012)
	for k in 5:
		_leaf(st, top + Vector3(0, 0.155, 0), k * TAU / 5, 0.07, 0.018, 0.055, c)
	_ball(st, top + Vector3(0, 0.165, 0), Vector3(0.024, 0.03, 0.024), Color(0, 1, 0, 0), 8)
	_acc = 0.0
	_lathe(st, top + Vector3(0, 0.02, 0), [Vector2(0.001, -0.14), Vector2(0.028, -0.125), Vector2(0.05, -0.08), Vector2(0.056, -0.03), Vector2(0.03, 0.02)], Color(0, 1, 0, 0), 14, 0.14, 5)
	# nitki: skręcone, z koralikami coraz mniejszymi
	for i in 9:
		var a := i * TAU / 9 + 0.2
		var long := 0.22 + 0.045 * (i % 3)
		_fold = Color(cos(a) * 0.11, 0.43, sin(a) * 0.11, 0.85)
		var path := []
		var radii := []
		for j in 10:
			var f := j / 9.0
			var tw := a + 0.35 * sin(f * 7.0 + i)
			path.append(Vector3(cos(tw) * (0.15 - 0.05 * f), 0.44 - long * f, sin(tw) * (0.15 - 0.05 * f)))
			radii.append(lerpf(0.0075, 0.003, f))
		_acc = 1.0
		_tube(st, path, radii, c, 5)
		for j in [4, 6, 8]:
			_ball(st, path[j], Vector3.ONE * (0.015 - 0.001 * j), c, 6)
		_acc = 0.0
		_ball(st, path[9], Vector3(0.014, 0.019, 0.014), Color(0, 1, 0, 0), 6)
	_fold = Color(0, 0, 0, 0)
	# korzeń: miska z dwóch okółków kolczastych listków i świecące oczko
	for k in 7:
		_leaf(st, Vector3(0, 0.012, 0), k * TAU / 7, 0.13, 0.034, 0.045, Color(0, 0, 0, 1))
	_acc = 1.0
	for k in 6:
		_leaf(st, Vector3(0, 0.03, 0), k * TAU / 6 + 0.4, 0.075, 0.024, 0.07, Color(1, 0, 0, 1))
	_acc = 0.0
	_ball(st, Vector3(0, 0.055, 0), Vector3(0.036, 0.022, 0.036), Color(0, 1, 0, 1), 10)


## Sprężyniec: zwój z drugą, cieńszą nitką na grzbiecie, przyssawkami, kielichem i kulą.
func _coil(st: SurfaceTool) -> void:
	var path := []
	var radii := []
	var ridge := []
	var ridge_r := []
	var n := 76
	for i in n:
		var f := float(i) / (n - 1)
		var r := 0.145 * (1.0 - 0.70 * f) * smoothstep(0.0, 0.08, f + 0.02)
		var a := f * TAU * 3.6
		var p := Vector3(cos(a) * r, 0.015 + 0.60 * pow(f, 1.1), sin(a) * r)
		var w := lerpf(0.032, 0.012, f) * (1.0 + 0.10 * sin(f * 200.0))
		path.append(p)
		radii.append(w)
		ridge.append(p + (Vector3(cos(a), 0.9, sin(a))).normalized() * w * 0.95)
		ridge_r.append(w * 0.32)
	_tube(st, path, radii, Color(1, 0, 0, 1), 9)
	_acc = 1.0
	_tube(st, ridge, ridge_r, Color(1, 0, 0, 1), 5, 0.6, 1.0)
	# pąki na zewnątrz zwoju
	for i in range(6, n - 8, 5):
		var p: Vector3 = path[i]
		var out := Vector3(p.x, -0.15 * 0.1, p.z).normalized()
		_ball(st, p + out * float(radii[i]) * 1.15, Vector3.ONE * float(radii[i]) * 0.42, Color(1, 0, 0, 1), 6, 0.6, 1.0)
	# kielich i kula
	var tip: Vector3 = path[n - 1]
	for k in 6:
		_leaf(st, tip + Vector3(0, 0.0, 0), k * TAU / 6, 0.062, 0.018, 0.04, Color(1, 0, 0, 1))
	_acc = 0.0
	_ball(st, tip + Vector3(0, 0.048, 0), Vector3(0.038, 0.044, 0.038), Color(0, 1, 0, 1), 12)
	for k in 5:
		var a := k * TAU / 5
		var b := tip + Vector3(0, 0.07, 0)
		_tube(st, [b, b + Vector3(cos(a) * 0.02, 0.035, sin(a) * 0.02), b + Vector3(cos(a) * 0.045, 0.05, sin(a) * 0.045)], [0.004, 0.003, 0.002], Color(1, 0, 0, 1), 4, 0.5, 1.0)
		_ball(st, b + Vector3(cos(a) * 0.046, 0.052, sin(a) * 0.046), Vector3.ONE * 0.007, Color(0, 1, 0, 1), 5)
	# rozeta przy ziemi
	for k in 7:
		_leaf(st, Vector3(0, 0.005, 0), k * TAU / 7 + 0.2, 0.20 + 0.03 * (k % 2), 0.042, 0.05, Color(0, 0, 0, 1))


## Żyrokwiat: jądro z kolcami, trzy ząbkowane obręcze w dwóch kolorach, kołyska z listków.
func _gyro(st: SurfaceTool) -> void:
	_tube(st, [Vector3.ZERO, Vector3(0.028, 0.10, 0), Vector3(0.02, 0.19, 0.008), Vector3(0.005, 0.27, 0.005), Vector3(0, 0.33, 0)], [0.030, 0.019, 0.016, 0.018, 0.034], Color(0, 0, 0, 1), 9)
	for y: float in [0.10, 0.19]:
		_ball(st, Vector3(0.026 if y < 0.15 else 0.02, y, 0.0), Vector3(0.026, 0.014, 0.026), Color(0, 0, 0, 1), 8)
	_acc = 1.0
	for k in 5:
		_leaf(st, Vector3(0, 0.32, 0), k * TAU / 5, 0.15, 0.030, 0.085, Color(1, 0, 0, 1))
	_acc = 0.0
	for k in 6:
		_leaf(st, Vector3(0, 0.01, 0), k * TAU / 6, 0.21, 0.036, 0.075, Color(0, 0, 0, 1))
	for k in 3:
		var a := k * TAU / 3 + 0.5
		_leaf(st, Vector3(0.024, 0.14 + 0.03 * k, 0), a, 0.11, 0.022, 0.05, Color(0, 0, 0, 1))
	var at := Vector3(0, 0.56, 0)
	_ball(st, at, Vector3.ONE * 0.045, Color(0, 1, 0, 0), 14)
	for i in 16:
		var y := 1.0 - 2.0 * (i + 0.5) / 16.0
		var d := Vector3(cos(i * 2.4) * sqrt(1 - y * y), y, sin(i * 2.4) * sqrt(1 - y * y))
		_tube(st, [at + d * 0.04, at + d * 0.072], [0.009, 0.001], Color(0, 1, 0, 0), 4)
	var tilts := [Basis(Vector3.RIGHT, 1.1), Basis(Vector3(0.4, 0, 1).normalized(), 0.8), Basis(Vector3(1, 0, 0.5).normalized(), -0.25)]
	for i in 3:
		_part = i + 1.0
		_acc = 1.0 if i == 1 else 0.0
		var big: float = [0.105, 0.152, 0.205][i]
		_hoop(st, at, big, [0.012, 0.014, 0.017][i], tilts[i], Color(1, 0, 0, 0), [10, 14, 18][i], 54)
		_acc = 0.0 if i == 1 else 1.0
		for j in 3 + i:
			var a := j * TAU / (3 + i)
			var p: Vector3 = at + (tilts[i] as Basis) * Vector3(cos(a) * big, 0, sin(a) * big)
			_ball(st, p, Vector3.ONE * (0.018 + 0.004 * i), Color(1, 0, 0, 0), 8, 0.6, 1.0)
			_ball(st, p + (tilts[i] as Basis) * Vector3(0, 0.016 + 0.004 * i, 0), Vector3.ONE * 0.008, Color(0, 1, 0, 0), 5)


## Talerzowiec: pofałdowane talerze w dwóch kolorach, blaszki pod spodem, paciorki na brzegu, szyszka u dołu.
func _plates(st: SurfaceTool) -> void:
	for ring in 3:
		for k in 7 - ring:
			_leaf(st, Vector3(0, 0.02 + 0.035 * ring, 0), k * TAU / (7 - ring) + ring * 0.4, 0.14 - 0.035 * ring, 0.034, 0.05 + 0.012 * ring, Color(0, 0, 0, 1))
	_ball(st, Vector3(0, 0.12, 0), Vector3(0.022, 0.035, 0.022), Color(0, 1, 0, 1), 8)
	for i in 6:
		_part = i
		var f := i / 5.0
		var r := 0.19 * (0.55 + 0.75 * sin(PI * (0.25 + 0.65 * f)) - 0.35 * f)
		var off := Vector3(0.014 * sin(i * 1.7), 0.22 + 0.088 * i, 0.014 * cos(i * 2.1))
		_acc = float(i % 2)
		_lathe(st, off, [Vector2(0.001, -0.026), Vector2(r * 0.35, -0.020), Vector2(r * 0.75, -0.006), Vector2(r * 1.0, 0.010), Vector2(r * 1.03, 0.019), Vector2(r * 0.92, 0.018), Vector2(r * 0.62, 0.004), Vector2(r * 0.3, 0.002), Vector2(0.001, 0.016)], Color(1, 0, 0, 0), 40, 0.035, 8 + i % 3, 0.006)
		# blaszki pod spodem
		_acc = 1.0 - _acc
		for k in 12:
			var a := k * TAU / 12
			var d := Vector3(cos(a), 0, sin(a))
			_tube(st, [off + d * r * 0.2 + Vector3(0, -0.024, 0), off + d * r * 0.6 + Vector3(0, -0.018, 0), off + d * r * 0.92 + Vector3(0, 0.0, 0)], [0.002, 0.006, 0.002], Color(1, 0, 0, 0), 4, 0.5, 0.9)
		for k in 8 + i % 3:
			var a := k * TAU / (8 + i % 3)
			_ball(st, off + Vector3(cos(a) * r * 1.05, 0.024, sin(a) * r * 1.05), Vector3.ONE * 0.009, Color(1, 0, 0, 0), 6, 0.7, 1.0)
		_ball(st, off + Vector3(0, 0.02, 0), Vector3(0.02, 0.014, 0.02), Color(0, 1, 0, 0), 8)
		# paciorki między talerzami: widać, że trzyma je samo powietrze
		if i < 5:
			_ball(st, off + Vector3(0, 0.048, 0), Vector3.ONE * 0.006, Color(0, 1, 0, 0), 5)
	# czub
	_part = 5.0
	_acc = 1.0
	for k in 5:
		_leaf(st, Vector3(0, 0.685, 0), k * TAU / 5, 0.06, 0.014, 0.06, Color(1, 0, 0, 0))


## Organki: rurki z pierścieniami, wywiniętym kołnierzem i pióropuszem, który umie się schować.
func _pipes(st: SurfaceTool) -> void:
	for i in 8:
		_part = i
		var a := i * 2.4
		var b := Vector3(cos(a), 0, sin(a)) * 0.056 * sqrt(float(i))
		var h := 0.58 - 0.058 * i
		var r := 0.042 + 0.005 * (i % 3)
		_acc = 0.0
		var prof := [Vector2(r * 1.15, 0.0)]
		for j in 9:
			var f := (j + 1) / 10.0
			prof.append(Vector2(r * (0.72 + 0.22 * f + (0.09 if j % 2 == 0 else -0.03)), h * f))
		prof.append_array([Vector2(r * 1.45, h * 0.97), Vector2(r * 1.72, h), Vector2(r * 1.62, h + 0.012), Vector2(r * 1.2, h * 0.985), Vector2(r * 0.8, h * 0.93)])
		_lathe(st, b, prof, Color(1, 0, 0, 1), 20, 0.05, 6)
		_ball(st, b + Vector3(0, h * 0.93, 0), Vector3(r * 0.8, 0.012, r * 0.8), Color(0, 1, 0, 1), 10)
		# pióropusz
		_fold = Color(b.x, h * 0.86, b.z, 1.0)
		var plumes := 9 if i < 4 else 7
		for k in plumes:
			var pa := k * TAU / plumes + i
			var d := Vector3(cos(pa), 0, sin(pa))
			var m := b + Vector3(0, h * 0.95, 0)
			_acc = 1.0
			var p1 := m + d * r * 0.8 + Vector3(0, 0.05, 0)
			var p2 := m + d * r * 1.7 + Vector3(0, 0.075, 0)
			var p3 := m + d * r * 2.3 + Vector3(0, 0.06, 0)
			_tube(st, [m + d * r * 0.3, p1, p2, p3], [0.006, 0.006, 0.0045, 0.002], Color(1, 0, 0, 1), 4, 0.4, 1.0)
			# boczne piórka
			for q: Array in [[p1.lerp(p2, 0.3), 0.022], [p1.lerp(p2, 0.8), 0.018]]:
				for side: float in [-1.0, 1.0]:
					_tube(st, [q[0], (q[0] as Vector3) + Vector3(-d.z, 0.5, d.x).normalized() * Vector3(side, 1, side) * float(q[1])], [0.003, 0.001], Color(1, 0, 0, 1), 3, 0.7, 1.0)
			_acc = 0.0
			_ball(st, p3, Vector3.ONE * 0.007, Color(0, 1, 0, 1), 5)
		_fold = Color(0, 0, 0, 0)
	_part = 0.0
	for k in 11:
		var a := k * TAU / 11
		_ball(st, Vector3(cos(a) * (0.19 + 0.02 * (k % 3)), 0.0, sin(a) * (0.19 + 0.02 * (k % 2))), Vector3(0.045, 0.032 + 0.008 * (k % 3), 0.045), Color(0, 0, 0, 1), 8)


## Nieśmiałek: wstęgi z nerwem i ząbkowanym brzegiem. Shader rozwija je z długości, więc mogą zwinąć się w ślimaki.
func _shy(st: SurfaceTool) -> void:
	for k in 8:
		var a := k * 2.4
		var length := 0.62 - 0.035 * k
		_part = k
		var pts := []
		var rows := 26
		for i in rows + 1:
			var f := float(i) / rows
			var w := 0.062 * pow(maxf(sin(PI * clampf(0.10 + 0.86 * f, 0.0, 1.0)), 0.0), 0.65) * (1.0 + 0.10 * cos(f * rows * PI))
			pts.append([])
			for j in 7:
				var u := j / 3.0 - 1.0
				pts[i].append([u, w, f])
		for i in rows:
			for j in 6:
				for q: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
					var e: Array = pts[q.x][q.y]
					var u: float = e[0]
					st.set_color(Color(1, 0, 0.2 + 0.8 * float(e[2]), 1))
					st.set_normal(Vector3(-u * 0.75, 1.0, 0.0).normalized())
					st.set_uv(Vector2(u * 0.5 + 0.5, e[2]))
					st.set_uv2(Vector2(0, k))
					st.set_custom(0, Color(cos(a), sin(a), length * float(e[2]), length))
					# rynienka: brzegi wyżej niż nerw
					st.add_vertex(Vector3(u * float(e[1]), absf(u) * float(e[1]) * 0.35, 0))
		# krople rosy na czubku
		for q: Vector2 in [Vector2(0.97, 0.013), Vector2(0.80, 0.008), Vector2(0.62, 0.007)]:
			var sph := []
			for i in 5:
				sph.append([])
				for j in 7:
					var t := PI * i / 4
					sph[i].append(Vector3(sin(t) * cos(TAU * j / 6), -cos(t), sin(t) * sin(TAU * j / 6)))
			for i in 4:
				for j in 6:
					for z: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
						var d: Vector3 = sph[z.x][z.y]
						st.set_color(Color(0, 1, 0, 1))
						st.set_normal(Vector3(d.x, d.y, 0.0).normalized())
						st.set_uv(Vector2.ZERO)
						st.set_uv2(Vector2(0, k))
						st.set_custom(0, Color(cos(a), sin(a), length * q.x + d.z * q.y, length))
						st.add_vertex(Vector3(d.x * q.y, q.y * 0.9 + d.y * q.y, 0))
	_part = 0.0
	for k in 6:
		_ball(st, Vector3(cos(k * 1.05) * 0.05, 0.01, sin(k * 1.05) * 0.05), Vector3(0.034, 0.028, 0.034), Color(0, 0, 0, 1), 8)


## Poduszka: pęk kopułek w łuski, a z nich szpilki z kulkami.
func _pillow(st: SurfaceTool) -> void:
	var domes := [[Vector3.ZERO, 0.25, 0.17], [Vector3(0.24, 0, 0.06), 0.16, 0.12], [Vector3(-0.12, 0, 0.23), 0.14, 0.09], [Vector3(-0.20, 0, -0.10), 0.12, 0.08]]
	for q: Array in domes:
		_acc = 0.0
		_ball(st, q[0], Vector3(q[1], q[2], q[1]), Color(1, 0, 0, 1), 26, -0.8, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 16:
		var q: Array = domes[i % 3 if i > 7 else 0]
		var a := rng.randf() * TAU
		var t := rng.randf_range(0.05, 0.85)
		var d := Vector3(cos(a) * sin(t), cos(t), sin(a) * sin(t))
		var p: Vector3 = (q[0] as Vector3) + d * Vector3(q[1], q[2], q[1])
		var h := rng.randf_range(0.05, 0.11)
		var e := p + (d + Vector3(0, 0.8, 0)).normalized() * h
		_acc = 1.0
		_tube(st, [p, p.lerp(e, 0.5) + Vector3(0, 0.008, 0), e], [0.004, 0.003, 0.0025], Color(0, 0, 0, 1), 4, 0.5, 1.0)
		_ball(st, e, Vector3(0.012, 0.016, 0.012), Color(1, 0, 0, 1) if i % 3 else Color(0, 1, 0, 1), 7, 0.6, 1.0)
