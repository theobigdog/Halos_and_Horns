# The insides of the café, the laundromat and the computer shop at close-up finish (Dec 23): the café's cloud lamps, chairs,
# tables, wainscot and the staff side of its counter; the laundromat's counter, seats, change machine, bin and horns; the
# computer shop's clouds and display shelf. The buildings keep the sizes, the places, the collision and the colours; the shapes
# come from here.
#
# As in finish_switches.gd every normal is written, none worked out: its Bag holds one surface's corners, its _press() makes most
# shapes. They all lie in one dictionary of bags under BAGS in a building's own buckets; put() adds them to its mesh.
extends RefCounted

const SW = preload("res://scripts/finish_switches.gd")
const FK = preload("res://scripts/fine_kit.gd")
const FS = preload("res://scripts/fine_shaders.gd")

const BAGS := "~b10"
const MODES := {}

const IRON := Color(0.125, 0.125, 0.135, 1.0)

static var _mats := {}
static var _heaps := {}


static func bags(k: Dictionary) -> Dictionary:
	if not k.has(BAGS):
		k[BAGS] = {}
	return k[BAGS]


static func put(mesh: ArrayMesh, all: Dictionary) -> void:
	var names := all.keys()
	names.sort()
	for m: String in names:
		var b: SW.Bag = all[m]
		if b.v.is_empty():
			continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.mesh().surface_get_arrays(0))
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(m))
		mesh.surface_set_name(mesh.get_surface_count() - 1, m)


static func material(m: String) -> Material:
	if m == "b10_cloud" and not _mats.has(m):
		var sm := ShaderMaterial.new()
		sm.shader = Shader.new()
		sm.shader.code = _cloud_code(false)
		sm.next_pass = ShaderMaterial.new()
		sm.next_pass.shader = Shader.new()
		sm.next_pass.shader.code = _cloud_code(true)
		_mats[m] = sm
	if not MODES.has(m) and not _mats.has(m):
		return load("res://scripts/bakery.gd")._mat("china") if m == "b10_china" else SW.material(m)
	if not _mats.has(m):
		var s := ShaderMaterial.new()
		s.shader = (FK.material("x_iron") as ShaderMaterial).shader   # (the shared one: nothing new to warm up)
		s.set_shader_parameter("mode", MODES[m])
		_mats[m] = s
	return _mats[m]


# A polyline with its corners rounded: each inner point becomes a curve that starts `r` before it and ends `r` after, in n steps.
static func _bend(pts: Array, r: float, n: int) -> Array:
	var out := [pts[0]]
	for i in range(1, pts.size() - 1):
		var p: Vector3 = pts[i]
		var a: Vector3 = p + ((pts[i - 1] as Vector3) - p).limit_length(minf(r, p.distance_to(pts[i - 1]) * 0.5))
		var b: Vector3 = p + ((pts[i + 1] as Vector3) - p).limit_length(minf(r, p.distance_to(pts[i + 1]) * 0.5))
		for j in n + 1:
			var t := float(j) / n
			out.append(a.lerp(p, t).lerp(p.lerp(b, t), t))
	out.append(pts[pts.size() - 1])
	return out


# ---------------------------------------------------------------- clouds

# A cloud, billow on billow, its rim fading into the air. UV.x how deep in a fold; COLOR.a * 4 the lamp in it: 0 warm, 1 amber,
# 2 ember, 3 cool, 4 none. Lit through where it is thin: underneath. Steady, under the glow threshold.
const CLOUD := """
shader_type spatial;
render_mode PASS, diffuse_lambert_wrap, specular_disabled;
varying vec3 lp;
varying vec3 ln;
NOISE
vec4 puffs(vec3 p) {   // scattered round bumps melting into each other: x 1 on a bump's top, 0 in a fold; yzw which way it climbs
	vec3 i = floor(p - 0.5);
	float d = 0.0001;
	vec3 g = vec3(0.0);
	for (int k = 0; k < 8; k++) {
		vec3 c = i + vec3(float(k & 1), float((k >> 1) & 1), float(k >> 2));
		vec3 q = c + 0.5 + (vec3(h3(c), h3(c + vec3(37.0, 5.0, 71.0)), h3(c + vec3(3.0, 83.0, 19.0))) - 0.5) * 0.7 - p;
		float e = exp(-dot(q, q) * 9.0);
		d += e;
		g += q * e;
	}
	return vec4(clamp(1.0 + log(d) / 9.0, 0.0, 1.0), 2.0 * g / d);
}
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	float w = length(fwidth(lp)) + 1e-6;
	vec3 p = lp + (vec3(n3(lp * 16.0), n3(lp * 16.0 + 7.0), n3(lp * 16.0 + 13.0)) - 0.5) * 0.03;
	vec4 b1 = puffs(p * 11.0);
	vec4 b2 = puffs(p * 27.0 + 5.0);
	float c1 = 1.0 - smoothstep(0.4, 1.3, w * 11.0);
	float c2 = 1.0 - smoothstep(0.4, 1.3, w * 27.0);
	vec3 n = normalize(ln);
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	if (INNER) { n = -n; }
	float on = COLOR.a > 0.9 ? 0.0 : 1.0;
	vec3 climb = (b1.yzw * 0.42 * c1 + b2.yzw * 0.2 * c2) * mix(0.6, 1.0, on);
	vec3 m = normalize(n + climb - n * dot(climb, n));
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * m, 0.0)).xyz);
	float fold = clamp(UV.x * 0.8 + (1.0 - smoothstep(0.45, 1.0, b1.x)) * 0.35 * c1 + (1.0 - smoothstep(0.45, 1.0, b2.x)) * 0.16 * c2, 0.0, 1.0);
	if (INNER) { fold = 0.6; }
	float under = smoothstep(0.5, -0.8, (MODEL_NORMAL_MATRIX * mix(n, m, 0.4)).y);
	int lamp = int(floor(COLOR.a * 4.0 + 0.5));
	vec3 lit = vec3(1.0, 0.9, 0.7);
	vec3 dim = vec3(0.8, 0.84, 0.93);
	if (lamp == 1) { lit = vec3(1.0, 0.7, 0.36); dim = vec3(0.9, 0.76, 0.6); }
	else if (lamp == 2) { lit = vec3(0.6, 0.125, 0.03) * (0.35 + 0.65 * under); dim = vec3(0.45, 0.38, 0.4); }
	else if (lamp == 3) { lit = vec3(0.78, 0.89, 1.0); dim = vec3(0.74, 0.84, 0.97); }
	vec3 base = pow(clamp(COLOR.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
	base *= mix(vec3(1.0), dim * dim, clamp(0.6 * fold + 0.35 * under * (1.0 - on), 0.0, 1.0));
	ALBEDO = base * (1.0 - 0.72 * under * on);
	EMISSION = lit * (0.06 + 0.42 * under * (1.0 - 0.5 * fold)) * on + base * mix(0.2, 0.06, on);
	ROUGHNESS = 0.9;
	float wool = n3(lp * 34.0) * 0.6 + n3(lp * 90.0) * 0.4;
	EDGE
}
"""


# Its skin, or what is seen through a billow's faded rim: the cloud's far side from within (solid, so it is drawn first).
static func _cloud_code(inner: bool) -> String:
	return CLOUD.replace("NOISE", FS.NOISE).replace("PASS", "cull_front" if inner else "blend_mix, depth_prepass_alpha, cull_back").replace("INNER", "true" if inner else "false") \
			.replace("EDGE", "if (face + 0.3 * (wool - 0.5) < 0.34) { discard; }" if inner else "ALPHA = smoothstep(0.02, 0.5, face + 0.34 * (wool - 0.55));")


# One skin over a heap of puffs [middle, radius], flat below `foot` as fair-weather clouds are: the surface a hair outside where
# the puffs melt together (within `soft`), its corners `cell` apart. Kept: the shape is asked for more than once.
# Back: [places, normals, how deep in a fold (0..1), quads of four numbers].
static func _heap(id: String, puffs: Array, foot: float, cell: float, soft: float) -> Array:
	if _heaps.has(id):
		return _heaps[id]
	var lo := Vector3(1e9, foot, 1e9)
	var hi := Vector3(-1e9, -1e9, -1e9)
	for p: Array in puffs:
		var r := Vector3.ONE * (float(p[1]) + soft)
		lo = lo.min((p[0] as Vector3) - r)
		hi = hi.max((p[0] as Vector3) + r)
	lo.y = foot - cell * 1.4
	lo -= Vector3(cell, 0, cell) * 0.7
	var n := Vector3i(((hi - lo) / cell).ceil()) + Vector3i.ONE * 2
	var d := PackedFloat32Array()
	d.resize(n.x * n.y * n.z)
	d.fill(1.0)
	var reach := soft * 6.0 + cell * 2.0
	# (only which side of the skin a corner lies on counts, and how far off when it is near)
	var sums := PackedFloat32Array()
	sums.resize(d.size())
	for p: Array in puffs:
		var c: Vector3 = (p[0] as Vector3) - lo
		var r: float = p[1]
		var a := Vector3i(((c - Vector3.ONE * (r + reach)) / cell).floor()).clamp(Vector3i.ZERO, n - Vector3i.ONE)
		var b := Vector3i(((c + Vector3.ONE * (r + reach)) / cell).ceil()).clamp(Vector3i.ZERO, n - Vector3i.ONE)
		for x in range(a.x, b.x + 1):
			for y in range(a.y, b.y + 1):
				var i := (x * n.y + y) * n.z
				for z in range(a.z, b.z + 1):
					var e := Vector3(x, y, z).distance_to(c / cell) * cell - r
					if e < reach:
						sums[i + z] += exp(maxf(-e / soft, -60.0))
	for y in n.y:
		var under := foot - lo.y - y * cell
		for x in n.x:
			var i := (x * n.y + y) * n.z
			for z in n.z:
				if sums[i + z] > 0.0:
					d[i + z] = _flat(-soft * log(sums[i + z]), under, soft).x
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var fs := PackedFloat32Array()
	var at := {}
	var quads := []
	for x in n.x - 1:
		for y in n.y - 1:
			for z in n.z - 1:
				var base := (x * n.y + y) * n.z + z
				var mid := Vector3.ZERO
				var cuts := 0
				for e: Array in [[0, 1], [0, 2], [0, 4], [1, 3], [1, 5], [2, 3], [2, 6], [3, 7], [4, 5], [4, 6], [5, 7], [6, 7]]:
					var a: int = e[0]
					var b: int = e[1]
					var da := d[base + (a & 1) + ((a >> 1) & 1) * n.z + (a >> 2) * n.z * n.y]
					var db := d[base + (b & 1) + ((b >> 1) & 1) * n.z + (b >> 2) * n.z * n.y]
					if (da < 0.0) != (db < 0.0):
						mid += Vector3(a >> 2, (a >> 1) & 1, a & 1).lerp(Vector3(b >> 2, (b >> 1) & 1, b & 1), da / (da - db))
						cuts += 1
				if cuts == 0:
					continue
				var p := lo + (Vector3(x, y, z) + mid / cuts) * cell
				var g := []
				for q in 3:   # (onto the skin itself)
					g = _depth(p, puffs, foot, soft)
					p -= (g[1] as Vector3) * float(g[0])
				at[base] = vs.size()
				vs.append(p)
				ns.append(g[1])
				fs.append(g[2])
	for x in range(1, n.x - 1):
		for y in range(1, n.y - 1):
			for z in range(1, n.z - 1):
				var i := (x * n.y + y) * n.z + z
				var X := n.y * n.z
				for e: Array in [[X, n.z, 1], [n.z, 1, X], [1, X, n.z]]:
					if (d[i] < 0.0) != (d[i + int(e[0])] < 0.0):
						var s: int = e[1]
						var t: int = e[2]
						quads.append([at[i], at[i - s], at[i - s - t], at[i - t]])
	_heaps[id] = [vs, ns, fs, quads]
	return _heaps[id]


# How far a place is outside the heap (less than 0: in it), which way is out, how deep it lies in a fold.
static func _depth(p: Vector3, puffs: Array, foot: float, soft: float) -> Array:
	var sum := 0.0
	var near := 1e9
	var way := Vector3.ZERO
	for q: Array in puffs:
		var v: Vector3 = p - (q[0] as Vector3)
		var l := v.length()
		var e := l - float(q[1])
		near = minf(near, e)
		if e < near + soft * 6.0:
			var w := exp(-e / soft)
			sum += w
			way += v * (w / maxf(l, 0.0001))
	var s := near if sum < 1e-30 else -soft * log(sum)
	var fold := clampf((near - s) / (soft * 1.1), 0.0, 1.0)
	way = way.normalized() if way.length_squared() > 1e-24 else Vector3.UP
	var f := _flat(s, foot - p.y, soft)
	return [f.x, (Vector3.DOWN.lerp(way, f.y)).normalized(), fold * f.y]


# The heap melted into its flat underneath: [how far out, how much of the heap is in it].
static func _flat(s: float, under: float, soft: float) -> Vector2:
	var k := soft * 1.6
	var h := clampf(0.5 + 0.5 * (s - under) / k, 0.0, 1.0)
	return Vector2(lerpf(under, s, h) + k * h * (1.0 - h), h)


# Smaller puffs scattered over a heap's own, half sunk in them, so it billows all over.
static func _billows(puffs: Array, many: int, big: float, seed: float) -> Array:
	var out := puffs.duplicate()
	for i in many:
		var q: Array = puffs[int(SW._h(i, seed) * puffs.size()) % puffs.size()]
		var y := lerpf(-0.2, 1.0, SW._h(i, seed + 0.31))
		var a := TAU * SW._h(i, seed + 0.62)
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var r := big * lerpf(0.75, 1.2, SW._h(i, seed + 0.87))
		out.append([(q[0] as Vector3) + d * (float(q[1]) - r * 0.45), r])
	return out


# A heap in a colour (its alpha: which lamp glows in it / 4, 1 none); mirrored: left for right.
static func _cloud(k: Dictionary, xf: Transform3D, heap: Array, col: Color, mirrored := false, hidden := Callable()) -> void:
	var m := Vector3(-1.0 if mirrored else 1.0, 1.0, 1.0)
	var b := SW._b(k, "b10_cloud")
	var vs: PackedVector3Array = heap[0]
	var ns: PackedVector3Array = heap[1]
	var fs: PackedFloat32Array = heap[2]
	for q: Array in heap[3]:
		if hidden.is_valid() and q.all(func(i: int) -> bool: return hidden.call(vs[i])):
			continue
		var c := []
		for i: int in q:
			c.append([vs[i] * m, ns[i] * m, col, Vector2(fs[i], 0.0)])
		if vs[q[0]].distance_squared_to(vs[q[2]]) <= vs[q[1]].distance_squared_to(vs[q[3]]):
			b.quad(xf, c[0], c[1], c[2], c[3])
		else:
			b.quad(xf, c[1], c[2], c[3], c[0])


# The café's pendant: a cumulus as wide as its box (1 by 0.64, half as high), its flat underside at y 0; where its cord goes in.
const LAMP_IN := Vector3(0.0, 0.37, 0.0)


static func cloud_lamp(k: Dictionary, at: Vector3, which: int, col: Color) -> Vector3:
	var puffs := [[Vector3(0.0, 0.16, 0.0), 0.165], [Vector3(-0.2, 0.14, 0.02), 0.13], [Vector3(0.21, 0.135, -0.02), 0.135], [Vector3(-0.355, 0.105, -0.01), 0.09], [Vector3(0.365, 0.1, 0.02), 0.088],
			[Vector3(0.05, 0.27, -0.01), 0.135], [Vector3(-0.115, 0.245, 0.03), 0.11], [Vector3(0.19, 0.225, 0.03), 0.095], [Vector3(-0.06, 0.12, 0.16), 0.115], [Vector3(0.13, 0.115, 0.165), 0.095],
			[Vector3(-0.235, 0.1, 0.14), 0.085], [Vector3(0.28, 0.09, 0.13), 0.075], [Vector3(0.03, 0.12, -0.165), 0.11], [Vector3(-0.17, 0.11, -0.15), 0.1], [Vector3(0.21, 0.11, -0.15), 0.09]]
	var heap := _heap("lamp", _billows(puffs, 14, 0.056, 0.4), 0.025, 0.047, 0.013)
	var xf := Transform3D(Basis(Vector3.UP, PI if which % 2 == 1 else 0.0), at)
	_cloud(k, xf, heap, col, which % 3 == 2)
	return xf * LAMP_IN


# A bank of cloud along the foot of the computer shop's big screen, x0 to x1, its middle at y, the wall at z: it climbs both corners.
static func cloud_bank(k: Dictionary, x0: float, x1: float, y: float, z: float, col: Color) -> void:
	var puffs := []
	var n := 16
	for i in n:
		var t := float(i) / (n - 1)
		var end := pow(absf(t * 2.0 - 1.0), 3.0)
		var r := lerpf(0.115, 0.165, SW._h(i, 0.6)) * lerpf(0.85, 1.05, end)
		var x := lerpf(x0, x1, t) + 0.04 * (SW._h(i, 0.2) - 0.5)
		puffs.append([Vector3(x, y - 0.02 + 0.05 * SW._h(i, 0.4), z + 0.05 + 0.04 * SW._h(i, 0.8)), r])
		if i % 3 != 1 or end > 0.5:
			puffs.append([Vector3(x + 0.07 * (SW._h(i, 0.3) - 0.5), y + r * lerpf(0.6, 0.85, SW._h(i, 0.1)) + 0.1 * end, z + 0.055), r * lerpf(0.6, 0.78, SW._h(i, 0.9))])
	for q: Array in [[x0 - 0.02, 0.27, 0.085], [x0 + 0.09, 0.24, 0.07], [x1 + 0.03, 0.3, 0.09], [x1 - 0.07, 0.25, 0.075], [x1 + 0.0, 0.4, 0.065]]:
		puffs.append([Vector3(q[0], y + float(q[1]), z + 0.055), q[2]])
	_cloud(k, Transform3D(), _heap("bank", _billows(puffs, 26, 0.05, 0.7), y - 0.13, 0.036, 0.014), col, false, func(p: Vector3) -> bool: return p.z < z + 0.004)


# The cloud the heavenly servers live in: heaped on their surround (x0..x1, z0..z1), whose top is at y.
static func cloud_heap(k: Dictionary, x0: float, x1: float, z0: float, z1: float, y: float, col: Color) -> void:
	var m := Vector3((x0 + x1) * 0.5, y, (z0 + z1) * 0.5)
	var puffs := []
	for p: Array in [[-0.53, 0.09, 0.05, 0.19], [-0.3, 0.13, 0.2, 0.2], [-0.02, 0.12, 0.26, 0.2], [0.27, 0.12, 0.2, 0.2], [0.54, 0.08, 0.1, 0.18], [-0.45, 0.1, -0.22, 0.19], [-0.14, 0.14, -0.24, 0.2], [0.18, 0.14, -0.24, 0.2],
			[0.46, 0.1, -0.2, 0.19], [-0.28, 0.33, 0.0, 0.2], [0.04, 0.37, 0.04, 0.23], [0.32, 0.31, -0.03, 0.18], [-0.1, 0.5, -0.06, 0.16], [0.14, 0.5, -0.02, 0.14]]:
		puffs.append([m + Vector3(p[0], p[1], p[2]), p[3]])
	_cloud(k, Transform3D(), _heap("servers", _billows(puffs, 18, 0.085, 0.25), y - 0.09, 0.046, 0.02), col, false, func(q: Vector3) -> bool: return q.y < y - 0.004)


# ---------------------------------------------------------------- the café's chairs and tables

# A bistro table: a marble top in a brass band, on a fluted-foot cast column. Its sizes are the old one's.
static func table(k: Dictionary, xf: Transform3D, brass: Color, r := 0.32) -> void:
	var foot := SW._b(k, "sw_paint")
	SW._press(foot, xf, SW._circle(0.24, 26), [[0.0, 0.0, 0.0, 0.6, 0.9], [0.0, 0.01, 0.1, 0.7, 0.3], [0.006, 0.0165, 0.6, 0.0, 0.1], [0.05, 0.0225, 0.95, 1.0, 0.7],
			[0.053, 0.031, 0.35, 0.8, 0.4], [0.06, 0.035, 0.8, 0.05, 0.1], [0.135, 0.047, 0.86, 1.0, 0.1], [0.185, 0.072, 0.42, 1.0, 0.4]], IRON, {"cap": false, "seed": 0.2})
	SW._press(foot, xf, SW._circle(0.056, 11), [[0.0, 0.072, 0.35, 1.0, 0.5], [0.001, 0.08, 0.0, 0.2, 0.0], [0.004, 0.086, 0.6, 0.1, 0.1], [0.017, 0.1, 0.3, 1.0, 0.4], [0.0255, 0.32, 0.02, 1.0, 0.0], [0.028, 0.62, 0.0, 1.0, 0.0],
			[0.016, 0.64, -0.3, 0.1, 0.1], [0.016, 0.655, 0.1, 0.8, 0.1], [-0.09, 0.7, -0.7, 1.0, 0.3]], IRON, {"cap": false, "seed": 0.3})
	SW._press(SW._b(k, "x_steel"), xf, SW._circle(r, 30), [[0.03, 0.7, -1.0, 0.2, 0.0], [0.004, 0.7, -0.8, 0.2, 0.0], [0.0, 0.705, 0.0, 0.3, 0.0], [0.0, 0.7315, 0.0, 0.3, 0.0], [0.0025, 0.7355, 0.6, 0.6, 0.0], [0.007, 0.7362, 1.0, 0.4, 0.0]],
			brass, {"cap": false, "metres": true})
	SW._press(SW._b(k, "b10_china"), xf, SW._circle(r - 0.007, 30), [[0.0, 0.7355, 0.6, 1.0, 0.0], [0.0012, 0.737, 1.0, 1.0, 0.0]], Color(0.955, 0.945, 0.925))


# A bistro chair facing +z: a turned, painted wooden seat in an iron band, four legs on feet with a ring between them, a back bent
# from one bar, its rail and three spindles.
static func chair(k: Dictionary, xf: Transform3D, seat: Color, seed: float) -> void:
	var ir := SW._b(k, "sw_paint")
	var sy := 0.46
	var r := 0.2
	SW._press(SW._b(k, "x_lacquer"), xf, SW._circle(r, 26), [[0.012, sy - 0.03, -1.0, 1.0, 0.0], [0.0, sy - 0.021, -0.1, 1.0, 0.0], [0.0, sy - 0.006, 0.1, 0.55, 0.0], [0.004, sy + 0.004, 0.45, 0.0, 0.0], [0.014, sy + 0.01, 0.92, 0.35, 0.0],
			[0.035, sy + 0.01, 1.03, 1.0, 0.0]], seat, {"metres": true, "seed": seed})
	SW._press(ir, xf, SW._circle(r + 0.0055, 26), [[0.018, sy - 0.036, -0.8, 1.0, 0.5], [0.0, sy - 0.033, -0.2, 0.3, 0.2], [0.0, sy - 0.02, 0.4, 0.2, 0.0]], IRON, {"cap": false, "seed": 0.4})
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		SW._round(ir, xf, [d * (r - 0.03) + Vector3(0, sy - 0.034, 0), d * (r + 0.021) + Vector3(0, 0.198, 0), d * (r + 0.047) + Vector3(0, 0.024, 0), d * (r + 0.048) + Vector3(0, 0.019, 0), d * (r + 0.05)],
				[0.0115, 0.0105, 0.0095, 0.0145, 0.0155], 5, IRON, {"seed": 0.5, "alpha": [1.0, 1.0, 1.0, 0.2, 1.0]})
	var ring := []
	for i in 24:
		ring.append(Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * (r + 0.02) + Vector3(0, 0.198, 0))
	SW._round(ir, xf, ring, 0.0068, 4, IRON, {"closed": true, "side": Vector3.UP, "seed": 0.6})
	# the back: up from the seat, round a bend, along its top and down again
	var out := func(a: float, rr: float, y: float) -> Vector3:
		return Vector3(cos(a) * rr, sy + y, -sin(a) * rr)
	var top := []
	for i in 9:
		top.append(out.call(PI * lerpf(0.21, 0.79, i / 8.0), r + 0.031, 0.402 + 0.028 * sin(PI * i / 8.0)))
	var back := _bend([out.call(PI * 0.15, r - 0.02, -0.004), out.call(PI * 0.15, r + 0.03, 0.4), top[0]], 0.075, 4)
	back.pop_back()
	back.append_array(top)
	var down := _bend([top[8], out.call(PI * 0.85, r + 0.03, 0.4), out.call(PI * 0.85, r - 0.02, -0.004)], 0.075, 4)
	back.append_array(down.slice(1))
	SW._round(ir, xf, back, 0.0112, 5, IRON, {"seed": 0.7})
	var rail := []
	for i in 9:
		rail.append(out.call(PI * lerpf(0.15, 0.85, i / 8.0), r + 0.005 + 0.016 * sin(PI * i / 8.0), 0.2))
	SW._round(ir, xf, rail, 0.0078, 4, IRON, {"seed": 0.8})
	for a: float in [PI * 0.36, PI * 0.5, PI * 0.64]:
		SW._round(ir, xf, [out.call(a, r - 0.02, 0.0), out.call(a, r + 0.021, 0.2), out.call(a, r + 0.031, 0.42)], [0.006, 0.0085, 0.006], 4, IRON, {"seed": 0.9})
