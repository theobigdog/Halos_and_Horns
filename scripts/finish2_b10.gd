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
const MODES := {"b10_shell": 140, "b10_horn": 141}
const KITCHEN := {"b10_china": "china", "b10_sheet": "steel"}   # (as the kitchens have them: bakery.gd)

const IRON := Color(0.125, 0.125, 0.135, 1.0)

static var _mats := {}
static var _heaps := {}
static var _skies := {}   # building and look -> its clouds


static func bags(k: Dictionary) -> Dictionary:
	if not k.has(BAGS):
		k[BAGS] = {}
	return k[BAGS]


# The clouds are a mesh of their own: over a rim that fades, the overlay that dirties or colours a building (Models.tint) would
# draw their hard outline. (They are lamps, or lit by them: "extra", so a chosen colour leaves them be.)
static func take_clouds(k: Dictionary, id: String) -> void:
	var own: Dictionary = bags(k)
	if own.has("b10_cloud"):
		_skies[id] = ArrayMesh.new()
		put(_skies[id], {"b10_cloud": own["b10_cloud"]})
		own.erase("b10_cloud")


static func hang_clouds(on: Node3D, id: String) -> void:
	if not _skies.has(id):
		return
	var mi := MeshInstance3D.new()
	mi.name = "Clouds"
	mi.mesh = _skies[id]
	for m: String in ["no_collide", "no_grime", "extra", "inside"]:
		mi.set_meta(m, true)
	var Perf = load("res://scripts/perf.gd")
	if Perf.enabled:
		Perf._fade(mi, Perf.INSIDE_END)   # (as all that is inside: split_inside() only sees to the building's own children)
	on.add_child(mi)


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
		sm.shader = load("res://scripts/shader_ahead.gd").of(_cloud_code(false))
		sm.next_pass = ShaderMaterial.new()
		sm.next_pass.shader = load("res://scripts/shader_ahead.gd").of(_cloud_code(true))
		_mats[m] = sm
	if not MODES.has(m) and not _mats.has(m):
		return load("res://scripts/bakery.gd")._mat(KITCHEN[m]) if KITCHEN.has(m) else SW.material(m)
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
			.replace("EDGE", "if (face + UV.x * 3.0 + 0.3 * (wool - 0.5) < 0.3) { discard; }" if inner else "ALPHA = smoothstep(0.02, 0.5, face + UV.x * 3.0 + 0.34 * (wool - 0.55));")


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
	var heap := _heap("lamp", _billows(puffs, 14, 0.056, 0.4), 0.025, 0.0515, 0.013)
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
	SW._press(foot, xf, SW._circle(0.24, 26), [[0.0, 0.0, 0.0, 0.6, 0.9], [0.0, 0.01, 0.1, 0.7, 0.3], [0.006, 0.0165, 0.6, 0.0, 0.1], [0.05, 0.0225, 0.8, 1.0, 0.7],
			[0.056, 0.034, 0.6, 0.05, 0.1], [0.135, 0.047, 0.86, 1.0, 0.1], [0.185, 0.072, 0.42, 1.0, 0.4]], IRON, {"cap": false, "seed": 0.2})
	SW._press(foot, xf, SW._circle(0.056, 11), [[0.0, 0.072, 0.35, 1.0, 0.5], [0.001, 0.08, 0.0, 0.2, 0.0], [0.004, 0.086, 0.6, 0.1, 0.1], [0.017, 0.1, 0.3, 1.0, 0.4], [0.0255, 0.32, 0.02, 1.0, 0.0], [0.028, 0.62, 0.0, 1.0, 0.0],
			[0.016, 0.64, -0.3, 0.1, 0.1], [0.016, 0.655, 0.1, 0.8, 0.1], [-0.09, 0.7, -0.7, 1.0, 0.3]], IRON, {"cap": false, "seed": 0.3})
	SW._press(SW._b(k, "x_steel"), xf, SW._circle(r, 30), [[0.03, 0.7, -1.0, 0.2, 0.0], [0.0, 0.7035, -0.3, 0.3, 0.0], [0.0, 0.7315, 0.0, 0.3, 0.0], [0.0025, 0.7355, 0.6, 0.6, 0.0], [0.007, 0.7362, 1.0, 0.4, 0.0]],
			brass, {"cap": false, "metres": true, "foot": true})
	SW._press(SW._b(k, "b10_china"), xf, SW._circle(r - 0.007, 30), [[0.0, 0.7355, 0.6, 1.0, 0.0], [0.0012, 0.737, 1.0, 1.0, 0.0]], Color(0.955, 0.945, 0.925))


# A bistro chair facing +z: a turned, painted wooden seat in an iron band, four legs on feet with a ring between them, a back bent
# from one bar, its rail and three spindles.
static func chair(k: Dictionary, xf: Transform3D, seat: Color, seed: float) -> void:
	var ir := SW._b(k, "sw_paint")
	var sy := 0.46
	var r := 0.2
	SW._press(SW._b(k, "x_lacquer"), xf, SW._circle(r, 26), [[0.012, sy - 0.03, -1.0, 1.0, 0.0], [0.0, sy - 0.021, -0.1, 1.0, 0.0], [0.0, sy - 0.006, 0.1, 0.55, 0.0], [0.004, sy + 0.004, 0.45, 0.0, 0.0], [0.014, sy + 0.01, 0.92, 0.35, 0.0],
			[0.035, sy + 0.01, 1.03, 1.0, 0.0]], seat, {"metres": true, "seed": seed, "foot": true})
	SW._press(ir, xf, SW._circle(r + 0.0055, 26), [[0.018, sy - 0.036, -0.8, 1.0, 0.5], [0.0, sy - 0.033, -0.2, 0.3, 0.2], [0.0, sy - 0.02, 0.4, 0.2, 0.0]], IRON, {"cap": false, "seed": 0.4})
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		SW._round(ir, xf, [d * (r - 0.03) + Vector3(0, sy - 0.034, 0), d * (r + 0.021) + Vector3(0, 0.198, 0), d * (r + 0.047) + Vector3(0, 0.023, 0), d * (r + 0.05)],
				[0.0115, 0.0105, 0.0098, 0.0155], 5, IRON, {"seed": 0.5, "alpha": [1.0, 1.0, 0.3, 1.0]})
	var ring := []
	for i in 24:
		ring.append(Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * (r + 0.02) + Vector3(0, 0.198, 0))
	SW._round(ir, xf, ring, 0.0068, 4, IRON, {"closed": true, "side": Vector3.UP, "seed": 0.6})
	# the back: up from the seat, round a bend, along its top and down again
	var out := func(a: float, rr: float, y: float) -> Vector3:
		return Vector3(cos(a) * rr, sy + y, -sin(a) * rr)
	var top := []
	for i in 8:
		top.append(out.call(PI * lerpf(0.21, 0.79, i / 7.0), r + 0.031, 0.402 + 0.028 * sin(PI * i / 7.0)))
	var back := _bend([out.call(PI * 0.15, r - 0.02, -0.004), out.call(PI * 0.15, r + 0.03, 0.4), top[0]], 0.075, 3)
	back.pop_back()
	back.append_array(top)
	var down := _bend([top[7], out.call(PI * 0.85, r + 0.03, 0.4), out.call(PI * 0.85, r - 0.02, -0.004)], 0.075, 3)
	back.append_array(down.slice(1))
	SW._round(ir, xf, back, 0.0112, 5, IRON, {"seed": 0.7})
	var rail := []
	for i in 8:
		rail.append(out.call(PI * lerpf(0.15, 0.85, i / 7.0), r + 0.005 + 0.016 * sin(PI * i / 7.0), 0.2))
	SW._round(ir, xf, rail, 0.0078, 4, IRON, {"seed": 0.8})
	for a: float in [PI * 0.36, PI * 0.5, PI * 0.64]:
		SW._round(ir, xf, [out.call(a, r - 0.02, 0.0), out.call(a, r + 0.021, 0.2), out.call(a, r + 0.031, 0.42)], [0.006, 0.0085, 0.006], 4, IRON, {"seed": 0.9})


# ---------------------------------------------------------------- joinery and fittings on a face

# A frame on an upright face: x to the right as one looks at it, y out of it, z down.
static func _on(at: Vector3, out: Vector3) -> Transform3D:
	var x := Vector3.UP.cross(out)
	return Transform3D(Basis(x, out, x.cross(out)), at)


static func _to(f: Transform3D, x: float, up: float, out := 0.0) -> Transform3D:
	return Transform3D(f.basis, f * Vector3(x, out, -up))


# A plain painted board, w by h, `t` thick, its middle at f: arrises rubbed.
static func _slab(k: Dictionary, bucket: String, f: Transform3D, w: float, h: float, t: float, col: Color, seed: float, bev := 0.0016) -> void:
	SW._press(SW._b(k, bucket), f, SW._rect(w, h), [[0.0, 0.0, 0.0, 1.0, 0.0], [0.0, t - bev, 0.0, 0.5, 0.0], [0.0, t - bev, 0.5, 0.0, 0.0], [bev, t, 0.5, 0.0, 0.0], [bev, t, 1.0, 0.35, 0.0], [minf(0.012, minf(w, h) * 0.3), t, 1.0, 1.0, 0.0]],
			col, {"metres": true, "seed": seed})


# A framed panel, w by h: a flat frame `rail` wide, a moulding stepping down to a sunk field (its own colour), that raised again
# in its middle if there is room for it.
static func _panel(k: Dictionary, f: Transform3D, w: float, h: float, t: float, rail: float, col: Color, field: Color, seed: float, raised := true) -> void:
	var rows := [[0.0, 0.0, 0.0, 1.0, 0.0, col], [0.0, t - 0.0016, 0.0, 0.5, 0.0], [0.0, t - 0.0016, 0.5, 0.0, 0.0], [0.0016, t, 0.5, 0.0, 0.0], [0.0016, t, 1.0, 0.35, 0.0], [0.012, t, 1.0, 1.0, 0.0], [rail - 0.008, t, 1.0, 0.7, 0.0], [rail, t, 1.0, 0.1, 0.0],
			[rail, t, 1.6, 0.1, 0.0], [rail + 0.004, t - 0.005, 1.6, 0.7, 0.0], [rail + 0.004, t - 0.005, 1.2, 0.4, 0.0], [rail + 0.012, t - 0.0075, 1.35, 1.0, 0.0], [rail + 0.015, t - 0.012, 1.8, 1.0, 0.0], [rail + 0.015, t - 0.012, 1.0, 1.0, 0.0, field]]
	if raised and minf(w, h) > rail * 2.0 + 0.16:
		var a := rail + 0.03
		rows.append_array([[a, t - 0.012, 1.0, 0.9, 0.0], [a, t - 0.012, 0.82, 0.9, 0.0], [a + 0.03, t - 0.004, 0.82, 0.3, 0.0], [a + 0.03, t - 0.004, 1.0, 0.3, 0.0], [a + 0.04, t - 0.004, 1.0, 1.0, 0.0]])
	SW._press(SW._b(k, "x_lacquer"), f, SW._rect(w, h), rows, col, {"metres": true, "seed": seed})


# A turned knob on its rose.
static func _knob(k: Dictionary, f: Transform3D, r: float, col: Color) -> void:
	SW._spin(SW._b(k, "x_steel"), f, [[r * 1.05, 0.0], [r * 1.05, r * 0.16], [r * 0.5, r * 0.3], [r * 0.42, r * 0.75], [r * 0.95, r * 1.25], [r, r * 1.55], [r * 0.8, r * 1.9], [0.0, r * 2.05]], 12, col, {"al": 0.7, "bev": 0.0, "metres": true, "foot": false})


# A drawer's cup pull: a hood of sheet brass on a flange, open below.
static func _cup(k: Dictionary, f: Transform3D, w: float, col: Color) -> void:
	var b := SW._b(k, "x_steel")
	SW._press(b, _to(f, 0.0, 0.004), SW._soft_rect(w + 0.014, 0.034, 0.012, 2), [[0.0, 0.0, 0.3, 0.5, 0.0], [0.0008, 0.002, 0.8, 0.5, 0.0]], col, {"metres": true})
	var n := 8
	var m := 3
	for side in 2:   # (its outside and its inside)
		var g := []
		for i in n + 1:
			var line := []
			for j in m + 1:
				var a := PI * i / n
				var e := PI * 0.5 * j / m
				var s := 1.0 if side == 0 else 0.94
				var p := Vector3(-cos(a) * w * 0.5 * cos(e) * s, (0.024 * sin(e) + 0.002) * s, -sin(a) * 0.026 * cos(e) * s + 0.006)
				var q := Vector3(-cos(a) * cos(e) / w * 0.05, sin(e), -sin(a) * cos(e)).normalized()
				line.append([p, q * (1.0 if side == 0 else -1.0), Color(col.r, col.g, col.b, 0.5) if side == 0 else Color(col.darkened(0.35), 0.1), Vector2(p.x, float(j) / m * 0.03)])
			g.append(line)
		for i in n:
			for j in m:
				b.quad(f, g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1])


# A straight bar handle between two posts, `long` along x (or up, if tall).
static func _bar(k: Dictionary, f: Transform3D, long: float, r: float, off: float, col: Color, tall := false, sides := 8) -> void:
	var b := SW._b(k, "x_steel")
	var d := Vector3(0, 0, 1) if tall else Vector3(1, 0, 0)
	var out := Vector3(0, off, 0)
	SW._round(b, f, [out - d * long * 0.5, out + d * long * 0.5], r, sides, Color(col.r, col.g, col.b, 0.35), {"uv": 1, "ends": [2, 2]})
	for s: float in [-0.38, 0.38]:
		SW._round(b, f, [d * long * s, d * long * s + Vector3(0, 0.003, 0), d * long * s + Vector3(0, 0.004, 0), d * long * s + out], [r * 1.5, r * 1.5, r * 0.75, r * 0.75], sides - 1, Color(col.r, col.g, col.b, 0.5), {"uv": 1})


# Louvres in a sunk opening, w by h, its frame standing `t` out: n slats leaning out and down.
static func _louvres(k: Dictionary, bucket: String, f: Transform3D, w: float, h: float, t: float, n: int, col: Color) -> void:
	var b := SW._b(k, bucket)
	SW._press(b, f, SW._soft_rect(w, h, 0.008, 2), [[0.0, 0.0, 0.0, 0.8, 0.0], [0.0, t - 0.001, 0.0, 0.3, 0.0], [0.001, t, 0.7, 0.0, 0.0], [0.012, t, 1.0, 1.0, 0.0], [0.0135, t - 0.001, 1.6, 0.0, 0.0], [0.0135, 0.001, 2.0, 0.8, 0.0]], col, {"cap": false, "metres": true})
	var dark := SW._b(k, "x_plastic")
	SW._press(dark, _to(f, 0, 0, 0.0004), SW._rect(w - 0.02, h - 0.02), [[0.0, 0.0006, 1.0, 0.1, 0.0]], SW.BLACK)
	var ih := h - 0.027
	for i in n:
		var y := -ih * 0.5 + ih * (i + 0.5) / n
		var s := ih / n
		var half := w * 0.5 - 0.0133
		var a := Vector3(0, 0.002, -(y + s * 0.42))
		var e := Vector3(0, t - 0.002, -(y - s * 0.36))
		var lip := e + Vector3(0, 0.0, s * 0.14)
		var nn := Vector3(0, s * 0.78, -(t - 0.004)).normalized()
		var pts := [[a, nn], [e, nn], [e, Vector3(0, 1, 0)], [lip, Vector3(0, 1, 0)], [lip, -nn], [a + Vector3(0, 0, s * 0.14), -nn]]
		for j in [0, 2, 4]:
			var q := []
			for z: Array in [[pts[j], -half], [pts[j + 1], -half], [pts[j + 1], half], [pts[j], half]]:
				q.append([(z[0][0] as Vector3) + Vector3(z[1], 0, 0), z[0][1], Color(col, 0.3 if j == 2 else 1.0) if j < 4 else Color(col.darkened(0.45), 1.0), Vector2(z[1], y)])
			b.quad(f, q[0], q[1], q[2], q[3])


# A hinge's barrel, `long` up a door's edge, its middle at f.
static func _butt(k: Dictionary, f: Transform3D, long: float, col: Color) -> void:
	SW._forge(SW._b(k, "x_steel"), f, [Vector3(0, 0, long * 0.5), Vector3(0, 0, -long * 0.5)], Vector2(0.0045, 0.0045), 0.0024, Color(col, 0.3), {"side": Vector3.RIGHT, "rub": 0.6})


static func _screw(k: Dictionary, f: Transform3D, r: float, col: Color, turn := 0.4) -> void:
	var b := SW._b(k, "x_steel")
	SW._dome(b, f, r, r * 0.45, col, 8)
	SW._press(SW._b(k, "x_plastic"), f * Transform3D(Basis(Vector3.UP, turn), Vector3(0, r * 0.452, 0)), SW._rect(r * 1.3, r * 0.26), [[0.0, 0.0002, 1.0, 0.0, 0.0]], SW.BLACK)


# ---------------------------------------------------------------- the staff side of the café's counter

# What the barista stands at: the counter's back (x from -3.715 to -0.3, y 0.25 to 1) and the pastry case's (to 1.35, y to 0.78),
# both facing -z, their face at z. The boxes there stand 3 cm further in, so the doors hang in a real frame. Left to right as one
# stands at it: the case's own machinery behind louvres and two sliding doors, the bin under its flap, four drawers, a steel
# refrigerator for the milk under the machine, a cupboard with a cloth on its rail. Nothing stands on anything.
static func staff_side(k: Dictionary, z: float, c: Dictionary) -> void:
	var f := _on(Vector3(0, 0, z + 0.03), Vector3.FORWARD)
	var frame: Color = c["counter"]
	var door: Color = c["panel"]
	var fit := Color(c["brass"] as Color, 0.5)
	var hell: bool = c["hell"]
	var steel := Color(0.8, 0.81, 0.825) if not hell else Color(0.44, 0.42, 0.42)
	var put := func(x0: float, x1: float, y0: float, y1: float) -> Transform3D:   # (the middle of a stretch given as the building has it)
		return _to(f, -(x0 + x1) * 0.5, (y0 + y1) * 0.5)
	var stick := func(x0: float, x1: float, y0: float, y1: float, seed: float) -> void:
		_slab(k, "x_lacquer", put.call(x0, x1, y0, y1), x1 - x0, y1 - y0, 0.03, frame, seed)
	var hole := func(x0: float, x1: float, y0: float, y1: float) -> void:   # (dark behind the gaps round the doors)
		SW._press(SW._b(k, "x_plastic"), put.call(x0, x1, y0, y1), SW._rect(x1 - x0, y1 - y0), [[0.0, 0.0008, 1.0, 0.1, 0.0]], Color(0.05, 0.045, 0.045))
	var g := 0.003
	# the frame: long rails over and under, stiles between them
	stick.call(-3.713, -0.3, 0.957, 0.9995, 0.11)
	stick.call(-3.713, -0.3, 0.25, 0.29, 0.23)
	stick.call(-0.299, 1.35, 0.25, 0.29, 0.35)
	stick.call(-0.299, 1.35, 0.742, 0.7795, 0.47)
	for e: Array in [[-3.713, -3.668, 0.957], [-2.722, -2.672, 0.957], [-1.418, -1.368, 0.957], [-0.8, -0.752, 0.957], [-0.345, -0.3, 0.957], [-0.299, -0.255, 0.742], [0.44, 0.484, 0.742], [1.306, 1.35, 0.742]]:
		stick.call(e[0], e[1], 0.2902, float(e[2]) - 0.0002, 0.05 + absf(float(e[0])) * 0.21)
	# the cupboard: two doors on butts, a knob each; a cloth over the rail on the first
	hole.call(-3.668, -2.722, 0.29, 0.957)
	for i in 2:
		var x0 := -3.668 + g + 0.473 * i
		var x1 := x0 + 0.473 - g * 1.5
		var at: Transform3D = put.call(x0, x1, 0.29 + g, 0.957 - g)
		_panel(k, at, x1 - x0, 0.667 - g * 2.0, 0.026, 0.062, door, door.lightened(0.05), 0.31 + 0.2 * i)
		var hinge := x0 if i == 0 else x1
		for y: float in [0.4, 0.85]:
			_butt(k, _to(f, -hinge, y, 0.028), 0.06, fit)
		_knob(k, _to(f, -(x1 - 0.032 if i == 0 else x0 + 0.032), 0.7, 0.026), 0.0135, fit)
	_bar(k, _to(f, 2.96, 0.905, 0.026), 0.36, 0.006, 0.045, fit)
	_cloth(k, _to(f, 2.99, 0.905, 0.071), 0.2, 0.0075, Color(c["cloud"] as Color), Color(c["wains"] as Color) if not hell else Color("#8e2416"))
	# the refrigerator: a steel box in the counter, two doors on their gaskets, bars across them, louvres and a dial under them
	hole.call(-2.672, -1.418, 0.29, 0.957)
	for i in 2:
		var x0 := -2.672 + 0.006 + 0.6215 * i
		var x1 := x0 + 0.6215 - 0.0085
		var at: Transform3D = put.call(x0, x1, 0.4, 0.951)
		SW._press(SW._b(k, "x_ware_rubber"), at, SW._soft_rect(x1 - x0 - 0.02, 0.53, 0.012, 2), [[0.0, 0.0, 0.0, 0.0, 0.0], [0.0, 0.016, 0.0, 0.0, 0.0]], Color(0.11, 0.11, 0.115), {"cap": false})
		SW._press(SW._b(k, "b10_sheet"), at, SW._soft_rect(x1 - x0, 0.551, 0.012, 3), [[0.012, 0.016, -1.0, 1.0, 0.0], [0.0, 0.0165, -0.4, 0.4, 0.0], [0.0, 0.037, 0.0, 0.1, 0.0], [0.0012, 0.0405, 0.3, 0.5, 0.0], [0.005, 0.0425, 0.75, 0.5, 0.0], [0.011, 0.043, 1.0, 0.0, 0.0]], steel, {"seed": 0.2 + 0.4 * i, "metres": true})
		_bar(k, _to(f, -(x0 + x1) * 0.5, 0.9, 0.043), 0.42, 0.0085, 0.038, Color(0.86, 0.865, 0.88))
	_louvres(k, "b10_sheet", put.call(-2.666, -1.62, 0.295, 0.392), 1.046, 0.094, 0.034, 5, steel.darkened(0.08))
	var plate: Transform3D = put.call(-1.614, -1.424, 0.295, 0.392)
	SW._press(SW._b(k, "b10_sheet"), plate, SW._soft_rect(0.19, 0.094, 0.008, 2), [[0.0, 0.0, 0.0, 1.0, 0.0], [0.0, 0.033, 0.1, 0.4, 0.0], [0.001, 0.034, 1.0, 0.0, 0.0]], steel, {"seed": 0.7, "metres": true})
	_dial(k, _to(plate, -0.045, 0.0, 0.034), 0.027, fit)
	SW._spin(SW._b(k, "x_plastic"), _to(plate, 0.045, 0.0, 0.034), [[0.016, 0.0], [0.016, 0.002], [0.0125, 0.0035], [0.0115, 0.014], [0.0, 0.0145]], 14, SW.BLACK, {"al": 0.6, "foot": false})
	SW._press(SW._b(k, "x_plastic"), _to(plate, 0.045, 0.0055, 0.0486), SW._rect(0.0022, 0.009), [[0.0, 0.0002, 1.0, 0.3, 0.0]], Color(0.92, 0.92, 0.9))
	# the drawers: a shallow one on top, deep ones under it
	hole.call(-1.368, -0.8, 0.29, 0.957)
	var y := 0.957
	for i in 4:
		var h: float = [0.115, 0.145, 0.19, 0.217][i]
		var at: Transform3D = put.call(-1.368 + g, -0.8 - g, y - h + g * 0.5, y - g * 0.5)
		_panel(k, at, 0.568 - g * 2.0, h - g, 0.026, 0.026 if i == 0 else 0.03, door, door.lightened(0.05), 0.15 + 0.23 * i, false)
		for x: float in ([0.0] if i == 0 else [-0.14, 0.14]):
			_cup(k, _to(at, x, 0.004, 0.0145), 0.085, fit)
		y -= h
	# the bin: a steel flap one pushes in, over a door
	hole.call(-0.752, -0.345, 0.29, 0.957)
	var flap: Transform3D = put.call(-0.752 + g, -0.345 - g, 0.7, 0.957 - g)
	SW._press(SW._b(k, "b10_sheet"), flap, SW._rect(0.407 - g * 2.0, 0.254), [[0.0, 0.0, 0.0, 1.0, 0.0], [0.0, 0.0245, 0.0, 0.4, 0.0], [0.0012, 0.026, 0.5, 0.5, 0.0], [0.009, 0.026, 1.0, 0.0, 0.0], [0.05, 0.026, 1.0, 0.0, 0.0], [0.053, 0.024, 1.6, 0.5, 0.0], [0.053, 0.008, 2.0, 0.0, 0.0]], steel, {"cap": false, "seed": 0.33, "metres": true})
	SW._press(SW._b(k, "b10_sheet"), Transform3D(flap.basis * Basis(Vector3.RIGHT, 0.05), flap * Vector3(0, 0.0125, 0)), SW._soft_rect(0.286, 0.139, 0.006, 2), [[0.001, -0.004, -0.5, 0.2, 0.0], [0.0, 0.0, 0.2, 0.2, 0.0], [0.0012, 0.0012, 0.7, 0.5, 0.0], [0.006, 0.0015, 1.0, 0.0, 0.0]], steel.lightened(0.04), {"seed": 0.9, "metres": true})
	SW._round(SW._b(k, "x_steel"), flap, [Vector3(-0.146, 0.0165, -0.066), Vector3(0.146, 0.0165, -0.066)], 0.0055, 8, Color(0.8, 0.81, 0.83, 0.4), {"uv": 1, "ends": [1, 1]})
	SW._press(SW._b(k, "x_steel"), _to(flap, 0.0, -0.045, 0.0165), SW._soft_rect(0.12, 0.022, 0.01, 3), [[0.0, 0.0, 0.2, 0.3, 0.0], [0.002, 0.0015, 0.9, 0.3, 0.0], [0.005, 0.0004, 1.35, 0.3, 0.0], [0.0095, -0.0004, 1.0, 0.3, 0.0]], Color(0.7, 0.71, 0.73), {"metres": true})
	for q: Vector2 in [Vector2(-0.18, 0.105), Vector2(0.18, 0.105), Vector2(-0.18, -0.105), Vector2(0.18, -0.105)]:
		_screw(k, _to(flap, q.x, q.y, 0.026), 0.0055, Color(0.72, 0.73, 0.75, 0.4), q.x * 9.0 + q.y * 4.0)
	stick.call(-0.752, -0.345, 0.664, 0.6975, 0.61)
	var low: Transform3D = put.call(-0.752 + g, -0.345 - g, 0.29 + g, 0.664 - g)
	_panel(k, low, 0.407 - g * 2.0, 0.374 - g * 2.0, 0.026, 0.055, door, door.lightened(0.05), 0.71)
	_knob(k, _to(low, -0.172, 0.12, 0.026), 0.0135, fit)
	# the pastry case's foot: its machinery behind louvres, two doors that slide past each other
	hole.call(-0.255, 0.44, 0.29, 0.742)
	_louvres(k, "x_lacquer", put.call(-0.255 + g, 0.44 - g, 0.29 + g, 0.742 - g), 0.695 - g * 2.0, 0.452 - g * 2.0, 0.026, 12, door)
	hole.call(0.484, 1.306, 0.29, 0.742)
	for i in 2:
		var x0 := 0.484 + g + 0.4 * i
		var at: Transform3D = _to(put.call(x0, x0 + 0.415, 0.302, 0.73), 0, 0, 0.001 + 0.012 * i)
		_panel(k, at, 0.415, 0.428, 0.0125, 0.05, door, door.lightened(0.05), 0.4 + 0.3 * i, false)
		SW._press(SW._b(k, "x_steel"), _to(at, 0.182 if i == 0 else -0.182, 0.0, 0.0125), SW._circle(0.0165, 14), [[0.0, 0.0, 0.0, 0.5, 0.0], [0.0, 0.001, 0.5, 0.5, 0.0], [0.0025, 0.0014, 1.0, 0.5, 0.0], [0.0045, 0.0006, 1.6, 0.3, 0.0], [0.007, 0.0002, 1.2, 0.2, 0.0], [0.013, 0.0001, 1.0, 0.2, 0.0]], fit, {"metres": true})
	for y2: float in [0.296, 0.736]:   # (their track)
		SW._press(SW._b(k, "x_steel"), put.call(0.484, 1.306, y2 - 0.0055, y2 + 0.0055), SW._rect(0.82, 0.011), [[0.0, 0.0, 0.0, 0.2, 0.0], [0.0, 0.028, 0.0, 0.2, 0.0], [0.001, 0.029, 1.0, 0.2, 0.0]], fit, {"metres": true})
	# the end one passes by
	_panel(k, _to(_on(Vector3(1.35, 0, z + 0.34), Vector3.RIGHT), 0.0, 0.515), 0.62, 0.47, 0.014, 0.06, door, door.lightened(0.05), 0.83)


# A cloth folded over a rail (its middle at f, the rail r thick), w wide: down in front, a little less behind, two stripes woven in.
static func _cloth(k: Dictionary, f: Transform3D, w: float, r: float, col: Color, stripe: Color) -> void:
	var b := SW._b(k, "x_cloth")
	var prof := []   # (out, up, normal's angle)
	for i in 4:
		prof.append([Vector2(-r - 0.002, -0.16 + 0.16 * i / 3.0), PI])
	for i in range(1, 4):
		var a := PI - PI * i / 4.0
		prof.append([Vector2(cos(a), sin(a)) * (r + 0.002), a])
	for y: float in [0.0, -0.07, -0.15, -0.19, -0.1901, -0.215, -0.2151, -0.23, -0.2301, -0.238, -0.2381, -0.27]:
		prof.append([Vector2(r + 0.002, y), 0.0])
	for side in 2:
		var g := []
		for i in prof.size():
			var line := []
			var p: Vector2 = prof[i][0]
			var a: float = prof[i][1]
			var hang := smoothstep(0.0, -0.2, p.y)
			for j in 9:
				var u := (float(j) / 8.0 - 0.5)
				var fold := hang * (0.0045 * sin(u * 17.0 + 0.6) + 0.002 * sin(u * 29.0)) * (1.0 if a < 1.0 else 0.4)
				var slope := hang * (0.0045 * 17.0 * cos(u * 17.0 + 0.6) + 0.002 * 29.0 * cos(u * 29.0)) / w * (1.0 if a < 1.0 else 0.4)
				var n := Vector3(-slope * cos(a), cos(a), -sin(a)).normalized()
				var t := 0.0011 if side == 0 else -0.0011
				var at := Vector3(u * w * (1.0 - 0.03 * hang), p.x + fold, -p.y) + n * t
				var in_stripe := p.y < -0.19005 and p.y > -0.21505 or p.y < -0.23005 and p.y > -0.23805
				line.append([at, n * (1.0 if side == 0 else -1.0), Color(stripe if in_stripe else col, 1.0), Vector2(u * w, p.y)])
			g.append(line)
		for i in g.size() - 1:
			if absf(float(prof[i][0].y) - float(prof[i + 1][0].y)) < 0.0002 and float(prof[i][1]) == 0.0:
				continue
			for j in 8:
				b.quad(f, g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], 0.3)


# A dial thermometer: a brass rim, a white face, ticks, a needle.
static func _dial(k: Dictionary, f: Transform3D, r: float, rim: Color) -> void:
	SW._press(SW._b(k, "x_steel"), f, SW._circle(r, 20), [[0.0, 0.0, 0.0, 0.5, 0.0], [0.0, 0.006, 0.15, 0.5, 0.0], [0.0015, 0.0085, 0.8, 0.5, 0.0], [0.0035, 0.0085, 1.3, 0.5, 0.0], [0.0045, 0.006, 1.8, 0.3, 0.0]], rim, {"cap": false, "metres": true})
	var b := SW._b(k, "x_plastic")
	SW._press(b, f, SW._circle(r - 0.004, 20), [[0.0, 0.006, 1.0, 0.7, 0.0]], Color(0.93, 0.925, 0.9))
	for i in 9:
		var a := lerpf(-2.2, 2.2, i / 8.0)
		SW._press(b, f * Transform3D(Basis(Vector3.UP, -a), Vector3(0, 0.0063, 0)) * Transform3D(Basis(), Vector3(0, 0, -(r - 0.0085))), SW._rect(0.0011, 0.0045), [[0.0, 0.0, 1.0, 0.2, 0.0]], Color(0.1, 0.1, 0.12))
	SW._press(b, f * Transform3D(Basis(Vector3.UP, 0.9), Vector3(0, 0.0068, 0)), SW._poly([Vector2(-0.0014, 0.004), Vector2(0.0014, 0.004), Vector2(0.0003, -(r - 0.009)), Vector2(-0.0003, -(r - 0.009))]), [[0.0, 0.0, 1.0, 0.2, 0.0]], Color(0.75, 0.12, 0.08))
	SW._dome(b, _to(f, 0, 0, 0.0066), 0.0028, 0.0016, Color(0.1, 0.1, 0.12, 0.5), 7)


# ---------------------------------------------------------------- a boarded wainscot

# Boards standing side by side round a room, a moulded rail on their heads and a moulded skirting at their feet. hw, hd: from the
# room's middle to the boards' faces. cuts: a building's openings for the boards, the rail and the skirting (house_kit.gd bands,
# with the 3 cm hollow_buildings.gd shell adds), y the heights [skirting's foot, its top, the rail's foot, its top].
static func wainscot(k: Dictionary, hw: float, hd: float, y: Array, cuts: Array, col: Color, rail: Color, skirt: Color) -> void:
	var b := SW._b(k, "x_lacquer")
	for side: String in ["front", "back", "left", "right"]:
		var long := hw if side == "front" or side == "back" else hd
		var far := hd if side == "front" or side == "back" else hw
		var f := _on({"front": Vector3(0, 0, far), "back": Vector3(0, 0, -far), "left": Vector3(-far, 0, 0), "right": Vector3(far, 0, 0)}[side], {"front": Vector3.FORWARD, "back": Vector3.BACK, "left": Vector3.RIGHT, "right": Vector3.LEFT}[side])
		var flip := -1.0 if side == "front" or side == "left" else 1.0   # (which way along the wall its u runs, seen from inside)
		var sets := []
		for c: Dictionary in cuts:
			var l := []
			for o: Dictionary in c.get(side, []):
				var u: float = float(o["u"]) * flip
				l.append([u - float(o["w"]) * 0.5 - 0.015, u + float(o["w"]) * 0.5 + 0.015, o["b"]])
			l.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
			sets.append(l)
		# the boards, each between two V grooves; one an opening's edge falls on is cut there
		var n := roundi(long * 2.0 / 0.142)
		var w := long * 2.0 / n
		for i in n:
			var x0 := -long + w * i
			var marks := [x0, x0 + w]
			for o: Array in sets[0]:
				for e in 2:
					if float(o[e]) > x0 + 0.002 and float(o[e]) < x0 + w - 0.002:
						marks.append(o[e])
			marks.sort()
			var sd := SW._h(i, far)
			var cc := col.darkened(0.05 * SW._h(i, far + 0.4)).lerp(col.lightened(0.04), SW._h(i, far + 0.7))
			for j in marks.size() - 1:
				var a: float = marks[j]
				var e: float = marks[j + 1]
				var top: float = float(y[2]) + 0.02
				for o: Array in sets[0]:
					if (a + e) * 0.5 > float(o[0]) and (a + e) * 0.5 < float(o[1]):
						top = minf(top, o[2])
				var y0: float = float(y[1]) - 0.02
				if top <= y0:
					continue
				var v := 0.005
				var line := [[a, -v, -0.75, 1.0], [a + v, 0.0, -0.75, 0.3], [a + v, 0.0, 0.0, 0.9], [e - v, 0.0, 0.0, 0.9], [e - v, 0.0, 0.75, 0.3], [e, -v, 0.75, 1.0]]
				for q in [0, 2, 4]:
					var p := []
					for z: Array in [[line[q], y0], [line[q], top], [line[q + 1], top], [line[q + 1], y0]]:
						var t: Array = z[0]
						p.append([Vector3(t[0], t[1], -float(z[1])), Vector3(sin(float(t[2])), cos(float(t[2])), 0), Color(cc if float(t[1]) == 0.0 else cc.darkened(0.55), t[3]), Vector2(z[1], t[0])])
					b.quad(f, p[0], p[1], p[2], p[3], sd)
				if top < float(y[2]):   # (under a window: its head shows)
					var h := [[a, 0.0], [e, 0.0], [e, -0.03], [a, -0.03]].map(func(z: Array) -> Array: return [Vector3(z[0], z[1], -top), Vector3(0, 0, -1), Color(cc, 0.8), Vector2(z[0], z[1])])
					b.quad(f, h[0], h[1], h[2], h[3], sd)
		_run(b, f, long, sets[1], float(y[2]), [[-0.03, 0.0], [0.0, 0.0], [0.004, 0.001], [0.007, 0.006], [0.0075, 0.012], [0.012, 0.0145], [0.02, 0.017], [0.0265, 0.021], [0.03, 0.026], [0.036, 0.028], [0.038, 0.034], [0.038, 0.044], [0.035, 0.051], [0.029, 0.0545], [-0.03, 0.058]],
				float(y[3]) - float(y[2]), 0.058, rail, 0.3)
		_run(b, f, long, sets[2], float(y[0]), [[0.0215, 0.0], [0.0215, 0.092], [0.019, 0.097], [0.0145, 0.099], [0.0135, 0.104], [0.013, 0.112], [0.009, 0.119], [0.004, 0.123], [-0.03, 0.125]], float(y[1]) - float(y[0]), 0.125, skirt, 0.6)


# A moulding along a wall, its profile [[out, up], ...] stretched to `h` from `tall`, mitred at the corners, stopped at the openings.
static func _run(b: SW.Bag, f: Transform3D, long: float, cuts: Array, y0: float, prof: Array, h: float, tall: float, col: Color, seed: float) -> void:
	var from := -long
	var runs := []
	for o: Array in cuts:
		if float(o[2]) < y0 + h:
			runs.append([from, o[0]])
			from = o[1]
	runs.append([from, long])
	var m := prof.size()
	var pts := []
	for p: Array in prof:
		pts.append(Vector2(p[0], y0 + float(p[1]) * h / tall))
	var ways := []
	for i in m - 1:
		var d: Vector2 = pts[i + 1] - pts[i]
		ways.append(Vector2(d.y, -d.x).normalized())
	for r: Array in runs:
		if float(r[1]) - float(r[0]) < 0.004:
			continue
		var e0 := absf(float(r[0]) + long) < 0.0001
		var e1 := absf(float(r[1]) - long) < 0.0001
		var run := 0.0
		for i in m - 1:
			var n0: Vector2 = ways[i]
			var n1: Vector2 = ways[i]
			var sharp0 := i == 0 or n0.dot(ways[i - 1]) < 0.75
			var sharp1 := i == m - 2 or n1.dot(ways[i + 1]) < 0.75
			if not sharp0:
				n0 = (n0 + ways[i - 1]).normalized()
			if not sharp1:
				n1 = (n1 + ways[i + 1]).normalized()
			var next: float = run + (pts[i] as Vector2).distance_to(pts[i + 1])
			var q := []
			for z: Array in [[pts[i], n0, 0, run], [pts[i + 1], n1, 0, next], [pts[i + 1], n1, 1, next], [pts[i], n0, 1, run]]:
				var p: Vector2 = z[0]
				var x: float = float(r[0]) + (p.x if e0 else 0.0) if z[2] == 0 else float(r[1]) - (p.x if e1 else 0.0)
				var worn := smoothstep(0.02, 0.037, p.x) * 0.75
				q.append([Vector3(x, p.x, -p.y), Vector3(0, (z[1] as Vector2).x, -(z[1] as Vector2).y), Color(col, 1.0 - worn), Vector2(x, z[3])])
			b.quad(f, q[0], q[1], q[2], q[3], seed)
			run = next
		for e in 2:   # (cut square where it meets a frame)
			if (e == 0 and e0) or (e == 1 and e1):
				continue
			var x: float = r[e]
			var flat := PackedVector2Array(pts)
			var t := Geometry2D.triangulate_polygon(flat)
			for i in range(0, t.size(), 3):
				var c := []
				for j in 3:
					var p := flat[t[i + j]]
					c.append([Vector3(x, p.x, -p.y), Vector3(-1.0 if e == 0 else 1.0, 0, 0), Color(col, 1.0), p])
				b.tri(f, c[0], c[1], c[2], seed)


# ---------------------------------------------------------------- the laundromat

# A horn along a bending path (computer_shop.gd horn()'s own, twice as fine), its colour running smoothly from root to tip.
static func horn(k: Dictionary, base: Vector3, dir: Vector3, curl: Vector3, ln: float, r: float, tip: Color, root: Color, seed := 0.2) -> void:
	var n := 15
	var p := base - dir.normalized() * 0.01
	var d := dir.normalized()
	var pts := []
	var radii := []
	var al := []
	for i in n + 1:
		var f := float(i) / n
		pts.append(p)
		radii.append(maxf(r * pow(1.0 - f, 0.9) + 0.0035 * (1.0 - f), 0.0012))
		al.append(f)
		p += d * (ln / n)
		d = (d + curl.normalized() * 0.096).normalized()
	var b := SW._b(k, "b10_horn")
	var from := b.v.size()
	SW._round(b, Transform3D(), pts, radii, 10, Color.WHITE, {"alpha": al, "uv": 1, "ends": [1, 2], "seed": seed})
	for i in range(from, b.v.size()):
		var a := b.c[i].a
		b.c[i] = Color(root.lerp(tip, smoothstep(0.02, 0.62, a)), a)


# The folding counter's cabinet, facing -x: its front at x, from z0 to z1 and y0 to y1; the bare top over it is 4 cm deeper and
# `t` thick. Three bays: two of a wide drawer over two doors, one of three drawers between them.
static func fold_counter(k: Dictionary, x: float, deep: float, z0: float, z1: float, y0: float, y1: float, t: float, frame: Color, door: Color, metal: Color) -> void:
	var f := _on(Vector3(x, 0, 0), Vector3.LEFT)
	var m := (y0 + y1) * 0.5
	var ze := (z0 + z1) * 0.5
	# its body: a frame stands 1.6 cm before the box, the doors in it
	SW._press(SW._b(k, "x_lacquer"), _to(_on(Vector3(x + deep, 0, 0), Vector3.LEFT), ze, m), SW._rect(z1 - z0, y1 - y0), [[0.0, 0.0, 0.0, 1.0, 0.0], [0.0, deep - 0.0165, 0.0, 1.0, 0.0], [0.0, deep - 0.0165, 1.0, 1.0, 0.0]], frame, {"metres": true, "seed": 0.12, "cap": false})
	SW._press(SW._b(k, "x_plastic"), _to(f, ze, m, -0.0165), SW._rect(z1 - z0, y1 - y0), [[0.0, 0.0, 1.0, 0.1, 0.0]], Color(0.035, 0.033, 0.033))
	var stick := func(a: float, e: float, c: float, h: float, seed: float) -> void:
		_slab(k, "x_lacquer", _to(f, (a + e) * 0.5, (c + h) * 0.5, -0.0165), e - a, h - c, 0.0165, frame, seed, 0.002)
	var bay := (z1 - z0 - 0.04) / 3.0
	stick.call(z0, z1, y1 - 0.028, y1, 0.2)
	stick.call(z0, z1, y0, y0 + 0.028, 0.4)
	for i in 4:
		stick.call(z0 + bay * i, z0 + bay * i + 0.04, y0 + 0.0282, y1 - 0.0282, 0.13 + 0.21 * i)
	var g := 0.003
	var lo := y0 + 0.028 + g
	var hi := y1 - 0.028 - g
	for i in 3:
		var a := z0 + bay * i + 0.04 + g
		var e := z0 + bay * (i + 1) - g
		var c := (a + e) * 0.5
		if i == 1:
			var y := hi
			for j in 3:
				var h: float = (hi - lo - g * 2.0) * [0.27, 0.35, 0.38][j]
				_panel(k, _to(f, c, y - h * 0.5, -0.0155), e - a, h, 0.0235, 0.034, door, door.lightened(0.04), 0.17 + 0.29 * j, false)
				_bar(k, _to(f, c, y - h * 0.5, -0.004), 0.3, 0.0065, 0.036, metal, false, 6)
				y -= h + g
			continue
		var dh := (hi - lo) * 0.27
		_panel(k, _to(f, c, hi - dh * 0.5, -0.0155), e - a, dh, 0.0235, 0.034, door, door.lightened(0.04), 0.33 + 0.2 * i, false)
		_bar(k, _to(f, c, hi - dh * 0.5, -0.004), 0.3, 0.0065, 0.036, metal, false, 6)
		for s: float in [-1.0, 1.0]:
			var w := (e - a - g) * 0.5
			var h := hi - lo - dh - g
			_panel(k, _to(f, c + s * (w + g) * 0.5, lo + h * 0.5, -0.0155), w, h, 0.0235, 0.055, door, door.lightened(0.04), 0.5 + 0.17 * i + 0.09 * s)
			_bar(k, _to(f, c + s * (0.032 + g), lo + h - 0.11, 0.008), 0.13, 0.0065, 0.03, metal, true, 6)
			for q: float in [0.08, h - 0.08]:
				_butt(k, _to(f, c + s * (w + g * 1.2), lo + q, 0.0085), 0.052, metal)
	# its ends, and a grooved band of metal round the top's edge
	for s: float in [-1.0, 1.0]:
		_panel(k, _to(_on(Vector3(x + deep * 0.5, 0, z0 if s < 0.0 else z1), Vector3(0, 0, s)), 0.0, m), deep - 0.05, y1 - y0 - 0.05, 0.012, 0.06, door, door.lightened(0.04), 0.7 + 0.1 * s)
	var band := []
	for i in 4:
		var y := y1 + 0.004 + t * 0.235 * i
		band.append_array([[y, 0.0012, -0.6], [y + t * 0.05, 0.004, 0.0], [y + t * 0.12, 0.004, 0.0], [y + t * 0.17, 0.0012, 0.6]])
	var b := SW._b(k, "x_steel")
	var fx := x - 0.04
	for e: Array in [[_on(Vector3(fx, 0, ze), Vector3.LEFT), z1 - z0 + 0.04], [_on(Vector3(fx + deep * 0.5 + 0.02, 0, z0 - 0.02), Vector3.FORWARD), deep + 0.04], [_on(Vector3(fx + deep * 0.5 + 0.02, 0, z1 + 0.02), Vector3.BACK), deep + 0.04]]:
		var half := float(e[1]) * 0.5 + 0.0012
		for i in band.size() - 1:
			var q := []
			for z: Array in [[band[i], -1.0], [band[i + 1], -1.0], [band[i + 1], 1.0], [band[i], 1.0]]:
				var r: Array = z[0]
				q.append([Vector3(half * float(z[1]), r[1], -float(r[0])), Vector3(0, cos(float(r[2])), -sin(float(r[2]))), Color(metal, 0.6), Vector2(half * float(z[1]), r[0])])
			b.quad(e[0], q[0], q[1], q[2], q[3], 0.3)


# One seat of the row, moulded in one piece: from its rolled front lip under the knees, back and up to a rolled top, its sides
# turned up. at: under the middle of its beam, on the floor's level y 0; it faces -z.
static func shell_seat(k: Dictionary, at: Vector3, col: Color, metal: Color, seed: float) -> void:
	var xf := Transform3D(Basis(), at)
	var prof := [Vector2(-0.262, 0.424), Vector2(-0.2615, 0.434), Vector2(-0.2565, 0.4475), Vector2(-0.236, 0.459), Vector2(-0.15, 0.457), Vector2(-0.03, 0.4445), Vector2(0.08, 0.445), Vector2(0.145, 0.4625), Vector2(0.186, 0.506), Vector2(0.203, 0.575),
			Vector2(0.216, 0.69), Vector2(0.232, 0.79), Vector2(0.2425, 0.838), Vector2(0.249, 0.86), Vector2(0.2585, 0.8725), Vector2(0.268, 0.875), Vector2(0.276, 0.8745)]
	var m := prof.size()
	var n := 6
	var run := [0.0]
	for i in range(1, m):
		run.append(float(run[i - 1]) + (prof[i] as Vector2).distance_to(prof[i - 1]))
	var all: float = run[m - 1]
	var place := func(i: int, j: int) -> Vector3:
		var t: Vector2 = ((prof[mini(i + 1, m - 1)] as Vector2) - prof[maxi(i - 1, 0)]).normalized()
		var up := Vector2(-t.y, t.x)
		var s := float(j) / n * 2.0 - 1.0
		var r := 0.075
		var e := minf(minf(float(run[i]) + 0.001, all - float(run[i]) + 0.001), r)
		var w := 0.235 - r + sqrt(maxf(r * r - (r - e) * (r - e), 0.0))
		var lift := 0.03 * pow(absf(s), 3.0) * smoothstep(0.0, 0.09, float(run[i])) * smoothstep(0.0, 0.07, all - float(run[i]))
		var p: Vector2 = (prof[i] as Vector2) + up * lift
		# (narrower at the waist, where the seat turns into the back)
		return Vector3(s * w * (1.0 - 0.09 * exp(-pow((float(run[i]) - 0.5) / 0.1, 2.0))), p.y, p.x)
	var ps := []
	var ns := []
	for i in m:
		var a := []
		for j in n + 1:
			a.append(place.call(i, j))
		ps.append(a)
	for i in m:
		var a := []
		for j in n + 1:
			var du: Vector3 = (ps[i][mini(j + 1, n)] as Vector3) - ps[i][maxi(j - 1, 0)]
			var dv: Vector3 = (ps[mini(i + 1, m - 1)][j] as Vector3) - ps[maxi(i - 1, 0)][j]
			a.append(dv.cross(du).normalized())
		ns.append(a)
	var b := SW._b(k, "b10_shell")
	var th := 0.0065
	for side in 2:
		var g := []
		for i in m:
			var a := []
			for j in n + 1:
				var edge := i == 0 or j == 0 or i == m - 1 or j == n
				a.append([(ps[i][j] as Vector3) - (Vector3.ZERO if side == 0 else (ns[i][j] as Vector3) * th), (ns[i][j] as Vector3) * (1.0 if side == 0 else -1.0),
						Color(col if side == 0 else col.darkened(0.12), 0.8 if edge else 1.0), Vector2(run[i], (ps[i][j] as Vector3).x)])
			g.append(a)
		var step := 1 + side   # (half as fine underneath)
		for i in m - 1:
			for j in range(0, n, step):
				b.quad(xf, g[i][j], g[i + 1][j], g[i + 1][j + step], g[i][j + step], seed)
	# its edge, rounded
	var rim := []
	for j in n + 1:
		rim.append([0, j])
	for i in range(1, m):
		rim.append([i, n])
	for j in range(n - 1, -1, -1):
		rim.append([m - 1, j])
	for i in range(m - 2, 0, -1):
		rim.append([i, 0])
	var c := rim.size()
	var line := []
	for q in c:
		var i: int = rim[q][0]
		var j: int = rim[q][1]
		var w: Vector3 = ns[i][j]
		var i0: Array = rim[(q - 1 + c) % c]
		var i1: Array = rim[(q + 1) % c]
		var d: Vector3 = ((ps[i1[0]][i1[1]] as Vector3) - ps[i0[0]][i0[1]]).normalized()
		var out := d.cross(w).normalized()
		if out.dot((ps[i][j] as Vector3) - (ps[m / 2][n / 2] as Vector3)) < 0.0:
			out = -out
		var top: Vector3 = ps[i][j]
		line.append([[top, w, 0.7], [top - w * th * 0.5 + out * th * 0.55, out, 0.0], [top - w * th, -w, 0.7]])
	for q in c:
		for e in 2:
			var z := []
			for h: Array in [line[q][e], line[q][e + 1], line[(q + 1) % c][e + 1], line[(q + 1) % c][e]]:
				z.append([h[0], h[1], Color(col, h[2]), Vector2((h[0] as Vector3).z, (h[0] as Vector3).x)])
			b.quad(xf, z[0], z[1], z[2], z[3], seed)
	# the strap it is screwed to, bent up behind the back; its four screws
	var st := SW._b(k, "x_steel")
	SW._forge(st, xf, [Vector3(0, 0.434, -0.16), Vector3(0, 0.4275, 0.06), Vector3(0, 0.4425, 0.158), Vector3(0, 0.493, 0.205), Vector3(0, 0.7, 0.2305)], Vector2(0.024, 0.004), 0.0012, Color(metal.darkened(0.15), 1.0), {"side": Vector3.RIGHT})
	for q: Array in [[Vector3(-0.075, 0.4512, -0.1), Vector3(0, 1, 0.09)], [Vector3(0.075, 0.4512, -0.1), Vector3(0, 1, 0.09)], [Vector3(-0.075, 0.68, 0.2125), Vector3(0, 0.12, -1)], [Vector3(0.075, 0.68, 0.2125), Vector3(0, 0.12, -1)]]:
		SW._press(st, xf * SW._axis(q[0], q[1]), SW._circle(0.0085, 7), [[0.0, 0.0, 0.35, 0.7, 0.0], [0.0045, 0.0038, 0.9, 0.7, 0.0]], Color(metal, 0.7))


# The seats' frame: a square beam with end caps from x0 to x1 on two T-legs with levelling feet, a clamp under every seat.
static func seat_frame(k: Dictionary, x0: float, x1: float, y: float, floor_y: float, z: float, seats: Array, metal: Color) -> void:
	var b := SW._b(k, "x_steel")
	SW._forge(b, Transform3D(), [Vector3(x0, y, z), Vector3(x1, y, z)], Vector2(0.025, 0.025), 0.004, metal, {"side": Vector3.BACK, "rub": 0.6})
	for x: float in [x0, x1]:
		var out := Vector3.LEFT if x == x0 else Vector3.RIGHT
		SW._press(SW._b(k, "x_plastic"), _to(_on(Vector3(x, y, z), out), 0, 0), SW._soft_rect(0.052, 0.052, 0.006, 2), [[0.0, -0.004, 0.0, 0.3, 0.0], [0.0, 0.003, 0.2, 0.3, 0.0], [0.004, 0.006, 0.8, 0.3, 0.0]], SW.BLACK)
	for x: float in [x0 + 0.12, x1 - 0.12]:
		SW._round(b, Transform3D(), [Vector3(x, floor_y + 0.045, z), Vector3(x, floor_y + 0.06, z), Vector3(x, floor_y + 0.061, z), Vector3(x, y - 0.02, z)], [0.032, 0.03, 0.0215, 0.0215], 12, Color(metal, 0.2), {"uv": 1})
		SW._forge(b, Transform3D(), [Vector3(x, floor_y + 0.03, z - 0.235), Vector3(x, floor_y + 0.031, z - 0.2), Vector3(x, floor_y + 0.036, z - 0.03), Vector3(x, floor_y + 0.036, z + 0.03), Vector3(x, floor_y + 0.031, z + 0.16), Vector3(x, floor_y + 0.03, z + 0.225)],
				[Vector2(0.018, 0.007), Vector2(0.024, 0.011), Vector2(0.026, 0.0145), Vector2(0.026, 0.0145), Vector2(0.024, 0.011), Vector2(0.018, 0.007)], 0.003, metal, {"side": Vector3.RIGHT, "rub": 0.6})
		for dz: float in [-0.205, 0.195]:
			SW._press(SW._b(k, "x_plastic"), Transform3D(Basis(), Vector3(x, floor_y, z + dz)), SW._circle(0.021, 10), [[0.0, 0.0, 0.0, 0.2, 0.0], [0.0, 0.008, 0.2, 0.2, 0.0], [0.009, 0.02, 0.4, 0.2, 0.0]], SW.BLACK, {"cap": false})
	for x: float in seats:
		SW._press(b, Transform3D(Basis(), Vector3(x, y, z)), SW._rect(0.07, 0.062), [[0.0, -0.03, 0.0, 0.2, 0.0], [0.0, 0.063, 0.0, 0.2, 0.0], [0.003, 0.0655, 0.8, 0.5, 0.0]], metal.darkened(0.1), {"metres": true, "foot": true})


# The change machine's cabinet, facing +x: front at x, from z0 to z1, y0 to y1, back at x - deep. A door on three hinges in a
# rolled frame, a hooded sign, a screen, a note reader, two buttons, a cup, a lock, louvres. The words are laundromat_inside.gd's.
static func change_machine(k: Dictionary, x: float, deep: float, z0: float, z1: float, y0: float, y1: float, body: Color, face: Color, trim: Color, button: Color, kept := 0.0) -> void:
	var from := SW._b(k, "sw_paint").v.size()
	var f := _on(Vector3(x, 0, (z0 + z1) * 0.5), Vector3.RIGHT)
	var w := z1 - z0
	var h := y1 - y0
	var m := (y0 + y1) * 0.5
	var ring := SW._soft_rect(w, h, 0.022, 3)
	SW._press(SW._b(k, "sw_paint"), _to(f, 0, m, -deep), ring, [[0.0, 0.0, 0.0, 1.0, 0.6], [0.0, 0.03, 0.0, 1.0, 0.1], [0.0, deep - 0.016, 0.0, 0.7, 0.0], [0.0045, deep - 0.0045, 0.5, 0.0, 0.0], [0.014, deep, 0.95, 0.5, 0.0], [0.03, deep, 1.0, 0.8, 0.0], [0.03, deep, 1.7, 0.0, 0.0],
			[0.032, deep - 0.009, 1.9, 1.0, 0.8], [0.032, deep - 0.009, 1.0, 1.0, 1.0], [0.036, deep - 0.009, 1.0, 1.0, 1.0]], body, {"cap": false, "seed": 0.4})
	SW._press(SW._b(k, "b10_sheet"), _to(f, 0, m, -0.009), SW._soft_rect(w - 0.07, h - 0.07, 0.012, 2), [[0.0, 0.0, 0.0, 1.0, 0.0], [0.0, 0.0125, 0.1, 1.0, 0.0], [0.0012, 0.0144, 0.6, 1.0, 0.0], [0.004, 0.015, 1.0, 1.0, 0.0]], face, {"seed": 0.2})
	var on := 0.006   # (the door's face, out of x)
	var steel := SW._b(k, "x_steel")
	var black := SW._b(k, "x_plastic")
	var chrome := Color(trim, 0.6)
	# the plinth it stands on, black where shoes and mops go
	SW._press(black, _to(f, 0, y0 + 0.045, -deep + 0.01), SW._rect(w + 0.004, 0.09), [[0.0, 0.0, 0.0, 0.2, 0.0], [0.0, deep - 0.0075, 0.1, 0.2, 0.0], [0.003, deep - 0.005, 0.7, 0.2, 0.0]], SW.BLACK)
	for y: float in [0.48, 0.98, 1.5]:
		SW._round(steel, f, [Vector3(-w * 0.5 + 0.033, 0.006, -(y - 0.045)), Vector3(-w * 0.5 + 0.033, 0.006, -(y + 0.045))], 0.0075, 7, chrome, {"uv": 1, "ends": [2, 2]})
	# the sign over all, in a hooded frame
	SW._press(black, _to(f, 0, 1.525, on), SW._soft_rect(0.47, 0.17, 0.014, 2), [[0.0, 0.0, 0.0, 0.4, 0.0], [0.0, 0.013, 0.1, 0.4, 0.0], [0.003, 0.0165, 0.6, 0.4, 0.0], [0.011, 0.0165, 1.2, 0.4, 0.0], [0.0135, 0.006, 1.9, 0.2, 0.0]], SW.BLACK, {"cap": false})
	SW._press(black, _to(f, 0, 1.525, on), SW._rect(0.446, 0.146), [[0.0, 0.0062, 1.0, 0.5, 0.0]], Color(0.93, 0.92, 0.88))
	# the screen's bezel (its glow is lm_glow's)
	SW._press(black, _to(f, 0, 1.34, on), SW._soft_rect(0.27, 0.105, 0.012, 2), [[0.0, 0.0, 0.0, 0.4, 0.0], [0.0, 0.006, 0.1, 0.4, 0.0], [0.004, 0.0095, 0.8, 0.4, 0.0], [0.015, 0.0095, 1.2, 0.4, 0.0], [0.0225, 0.002, 1.5, 0.3, 0.0], [0.0225, 0.0018, 1.0, 0.8, 0.0]], SW.BLACK)
	# the note reader: a snout with a lit lip and a slot
	var read := _to(f, 0, 1.205, on)
	SW._press(black, read, SW._soft_rect(0.2, 0.105, 0.016, 3), [[0.0, 0.0, 0.0, 0.4, 0.0], [0.0, 0.01, 0.1, 0.4, 0.0], [0.004, 0.016, 0.6, 0.4, 0.0], [0.013, 0.0225, 0.7, 0.4, 0.0], [0.02, 0.0245, 1.0, 0.4, 0.0]], Color(0.16, 0.165, 0.175))
	SW._press(steel, _to(read, 0, 0.004, 0.0245), SW._soft_rect(0.142, 0.026, 0.008, 2), [[0.0, 0.0, 0.0, 0.4, 0.0], [0.0025, 0.003, 0.7, 0.6, 0.0], [0.008, 0.001, 1.6, 0.4, 0.0], [0.0085, -0.006, 2.0, 0.1, 0.0]], chrome, {"cap": false, "metres": true})
	SW._press(black, _to(read, 0, 0.004, 0.0247), SW._rect(0.128, 0.0115), [[0.0, 0.0002, 1.0, 0.0, 0.0]], Color(0.015, 0.015, 0.016))
	for i in 3:   # (this way in)
		var g := _to(read, (i - 1) * 0.034, -0.0235, 0.0247)
		SW._press(black, g, SW._poly([Vector2(-0.0065, 0.0045), Vector2(0.0065, 0.0045), Vector2(0.0, -0.0055)]), [[0.0, 0.0002, 1.0, 0.8, 0.0]], Color(0.25, 0.85, 0.4))
	# two buttons in rings
	for s: float in [-1.0, 1.0]:
		var g := _to(f, s * 0.07, 1.07, on)
		SW._press(steel, g, SW._circle(0.028, 16), [[0.0, 0.0, 0.0, 0.5, 0.0], [0.0, 0.004, 0.3, 0.6, 0.0], [0.003, 0.0065, 1.0, 0.6, 0.0], [0.0065, 0.003, 1.7, 0.3, 0.0]], chrome, {"cap": false, "metres": true})
		SW._press(black, g, SW._circle(0.021, 16), [[0.0, 0.002, 0.0, 0.9, 0.0], [0.0, 0.0085, 0.2, 0.9, 0.0], [0.003, 0.0115, 0.8, 0.9, 0.0], [0.01, 0.0122, 1.0, 0.9, 0.0]], button)
	# the cup the coins fall in: a pressed frame, a dark mouth, a scooped floor
	var cup := _to(f, 0, 0.78, on)
	SW._press(steel, cup, SW._soft_rect(0.23, 0.15, 0.022, 3), [[0.0, 0.0, 0.2, 0.4, 0.0], [0.004, 0.004, 0.9, 0.4, 0.0], [0.014, 0.005, 0.9, 0.4, 0.0], [0.018, 0.012, 0.3, 0.6, 0.0], [0.02, 0.03, 0.3, 0.6, 0.0], [0.0235, 0.033, 1.0, 0.7, 0.0], [0.027, 0.03, 1.7, 0.5, 0.0], [0.033, 0.0005, 1.9, 0.1, 0.0]], chrome, {"cap": false, "metres": true})
	SW._press(black, cup, SW._soft_rect(0.17, 0.09, 0.016, 2), [[0.0, 0.0008, 1.0, 0.1, 0.0]], Color(0.02, 0.02, 0.022))
	SW._press(steel, Transform3D(cup.basis * Basis(Vector3.RIGHT, -0.55), cup * Vector3(0, 0.0115, 0.031)), SW._soft_rect(0.158, 0.045, 0.012, 2), [[0.0, 0.0, 0.5, 0.2, 0.0], [0.002, 0.001, 1.0, 0.2, 0.0], [0.012, -0.002, 1.1, 0.2, 0.0]], Color(trim.darkened(0.2), 0.3), {"metres": true})
	# the lock, a round key's, and the pull under it
	var lock := _to(f, w * 0.5 - 0.068, 0.98, on)
	SW._press(steel, lock, SW._circle(0.0165, 14), [[0.0, 0.0, 0.0, 0.6, 0.0], [0.0, 0.006, 0.2, 0.6, 0.0], [0.002, 0.008, 0.9, 0.6, 0.0], [0.0055, 0.008, 1.0, 0.6, 0.0], [0.006, 0.004, 1.9, 0.1, 0.0], [0.0085, 0.004, 1.0, 0.1, 0.0], [0.0088, 0.0075, 0.1, 0.5, 0.0], [0.0105, 0.008, 1.0, 0.6, 0.0]], chrome, {"metres": true})
	_louvres(k, "b10_sheet", _to(f, 0, 0.4, on), 0.34, 0.12, 0.007, 5, face.darkened(0.06))
	for q: Vector2 in [Vector2(-0.2, 1.63), Vector2(0.2, 1.63), Vector2(-0.2, 0.3), Vector2(0.2, 0.3)]:
		SW._dome(steel, _to(f, q.x, q.y, on), 0.006, 0.003, chrome, 7)
	_mind(SW._b(k, "sw_paint"), from, kept)


# Paint looked after better (kept 1: not a chip) from corner `from` on.
static func _mind(b: SW.Bag, from: int, kept: float) -> void:
	for i in range(from, b.v.size()):
		b.c[i].a = lerpf(b.c[i].a, 1.0, kept)


# The bin's box, facing +x: front at x, z0 to z1, y0 to y1, back at x - deep, its lid lid thick over that and 3 cm wider. Folded
# sheet metal: a rolled bead at foot and head, a pressed border round the words, a slot with a swinging flap, a lid on a long hinge,
# a hasp with its padlock.
static func lost_box(k: Dictionary, x: float, deep: float, z0: float, z1: float, y0: float, y1: float, lid: float, body: Color, top: Color, metal: Color, kept := 0.0) -> void:
	var w := z1 - z0
	var p := SW._b(k, "sw_paint")
	var from := p.v.size()
	var mid := Vector3(x - deep * 0.5, y0, (z0 + z1) * 0.5)
	var h := y1 - y0
	SW._press(p, Transform3D(Basis(), mid), SW._soft_rect(deep, w, 0.016, 3), [[0.018, 0.0, 0.0, 1.0, 1.0], [0.018, 0.035, 0.0, 1.0, 1.0], [0.018, 0.035, -1.0, 1.0, 1.0], [0.0, 0.0355, -1.0, 0.6, 0.6], [-0.003, 0.0395, 0.0, 0.0, 0.0], [-0.003, 0.0465, 0.0, 0.0, 0.0],
			[0.0, 0.0505, 0.5, 0.6, 0.6], [0.0, 0.0515, 0.0, 1.0, 0.5], [0.0, 0.09, 0.0, 1.0, 0.0], [0.0, h - 0.002, 0.0, 1.0, 0.2]], body, {"cap": false, "seed": 0.6})
	var f := _on(Vector3(x, 0, mid.z), Vector3.RIGHT)
	SW._press(p, _to(f, 0, y0 + 0.36), SW._soft_rect(w - 0.07, 0.585, 0.04, 4), [[0.0, 0.0, 0.5, 0.9, 0.5], [0.0035, 0.0036, 0.6, 0.1, 0.0], [0.0075, 0.0036, 1.4, 0.1, 0.0], [0.011, 0.0, 1.5, 0.9, 0.5]], body, {"cap": false, "seed": 0.6})
	# the slot
	var steel := SW._b(k, "x_steel")
	var c := Color(metal, 0.45)
	var slot := _to(f, 0, 0.9)
	SW._press(steel, slot, SW._soft_rect(0.5, 0.085, 0.016, 3), [[0.0, 0.0, 0.2, 0.4, 0.0], [0.002, 0.004, 0.8, 0.5, 0.0], [0.014, 0.0055, 1.0, 0.3, 0.0], [0.0195, 0.0055, 1.4, 0.6, 0.0], [0.0225, 0.001, 1.9, 0.2, 0.0]], c, {"cap": false, "metres": true})
	SW._press(SW._b(k, "x_plastic"), slot, SW._rect(0.456, 0.041), [[0.0, 0.0009, 1.0, 0.0, 0.0]], Color(0.015, 0.014, 0.014))
	SW._press(steel, Transform3D(slot.basis * Basis(Vector3.RIGHT, -0.2), slot * Vector3(0, 0.0035, -0.004)), SW._rect(0.45, 0.024), [[0.0, 0.0, 0.0, 0.2, 0.0], [0.0, 0.0012, 0.4, 0.5, 0.0], [0.001, 0.0016, 1.0, 0.1, 0.0]], Color(metal.darkened(0.3), 0.1), {"metres": true})
	SW._round(steel, slot, [Vector3(-0.226, 0.0045, -0.0155), Vector3(0.226, 0.0045, -0.0155)], 0.003, 6, c, {"uv": 1})
	for s: float in [-1.0, 1.0]:
		SW._dome(steel, _to(slot, s * 0.2405, 0.0, 0.0052), 0.0052, 0.0026, c, 7)
	# the lid, folded down over the box
	SW._press(p, Transform3D(Basis(), Vector3(x - deep * 0.5 + 0.015, y1 + 0.001, mid.z)), SW._soft_rect(deep + 0.03, w + 0.06, 0.02, 3), [[0.03, 0.004, -1.0, 1.0, 1.0], [0.004, 0.0, -1.0, 0.6, 0.5], [0.0, 0.003, -0.3, 0.0, 0.0], [0.0, lid - 0.008, 0.0, 0.7, 0.0], [0.0024, lid - 0.0024, 0.5, 0.0, 0.0], [0.009, lid - 0.001, 1.0, 0.3, 0.0], [0.03, lid - 0.001, 1.0, 1.0, 0.0]], top, {"seed": 0.8})
	SW._round(steel, Transform3D(), [Vector3(x - deep + 0.012, y1 + lid - 0.003, z0 - 0.02), Vector3(x - deep + 0.012, y1 + lid - 0.003, z1 + 0.02)], 0.0065, 7, c, {"uv": 1, "ends": [1, 1]})
	# the hasp and its lock
	var s0 := _to(f, -0.29, 0.0)
	SW._forge(steel, s0, [Vector3(0, 0.0325, -(y1 + lid - 0.012)), Vector3(0, 0.0325, -(y1 + 0.004)), Vector3(0, 0.027, -(y1 - 0.004)), Vector3(0, 0.006, -(y1 - 0.02)), Vector3(0, 0.005, -(y1 - 0.075))], Vector2(0.0155, 0.0014), 0.0006, Color(metal.darkened(0.15), 1.0), {"side": Vector3.RIGHT})
	var eye := _to(s0, 0, y1 - 0.055)
	var bow := [Vector3(-0.0105, 0.0145, 0.028), Vector3(-0.0105, 0.0145, 0.006)]
	for i in 5:
		var a := PI - PI * (i + 1) / 6.0
		bow.append(Vector3(cos(a) * 0.0105, 0.0145, 0.002 - sin(a) * 0.012))
	bow.append_array([Vector3(0.0105, 0.0145, 0.006), Vector3(0.0105, 0.0145, 0.028)])
	SW._round(steel, eye, bow, 0.0032, 6, Color(0.8, 0.81, 0.83, 0.8), {"uv": 1})
	SW._press(steel, _to(eye, 0, -0.0425, 0.0055), SW._soft_rect(0.042, 0.034, 0.006, 2), [[0.002, 0.0, -0.6, 0.3, 0.0], [0.0, 0.002, 0.0, 0.3, 0.0], [0.0, 0.0155, 0.0, 0.3, 0.0], [0.002, 0.018, 0.6, 0.6, 0.0], [0.005, 0.0184, 1.0, 0.2, 0.0]], Color(0.76, 0.6, 0.3), {"metres": true})
	SW._press(SW._b(k, "x_plastic"), _to(eye, 0, -0.046, 0.024), SW._rect(0.0022, 0.009), [[0.0, 0.0002, 1.0, 0.0, 0.0]], SW.BLACK)
	_mind(p, from, kept)


# ---------------------------------------------------------------- the computer shop's display shelf

# An outline as it is (s 1), or turned over its x (s -1), still the same way round.
static func _cheek(pts: Array, s: float) -> Array:
	if s > 0.0:
		return pts
	var out := pts.map(func(p: Vector2) -> Vector2: return Vector2(p.x, -p.y))
	out.reverse()
	return out


# The shelf's back and brackets: boards in a moulded, mitred frame under a small cornice, against the wall and facing -x, from z0
# to z1 and y0 to y1; every shelf (its top at the heights given, `deep` out, `thick`) on three scrolled brackets, a rounded metal
# nosing along its edge. x: what the boards are nailed to, `wall` the way on to the wall itself. The plate for the words over it: its middle at `sign`, w by h, t thick.
static func display_shelf(k: Dictionary, x: float, z0: float, z1: float, y0: float, y1: float, shelves: Array, sz0: float, sz1: float, deep: float, thick: float, back: Color, frame: Color, metal: Color, iron: bool,
		sign: Vector3, plate: Vector3, wall: float) -> void:
	var c := (z0 + z1) * 0.5
	var w := z1 - z0
	var h := y1 - y0
	var f := _on(Vector3(x, 0, c), Vector3.LEFT)
	var wood := SW._b(k, "x_lacquer")
	var cast := "x_iron" if iron else "sw_bronze"
	# the boards
	var n := 15
	var bw := (w - 0.1) / n
	var v := 0.0045
	for i in n:
		var a := -w * 0.5 + 0.05 + bw * i
		var e := a + bw
		var cc := back.darkened(0.06 * SW._h(i, 0.4)).lerp(back.lightened(0.05), SW._h(i, 0.8))
		var line := [[a, -v, -0.75, 1.0], [a + v, 0.0, -0.75, 0.3], [a + v, 0.0, 0.0, 0.9], [e - v, 0.0, 0.0, 0.9], [e - v, 0.0, 0.75, 0.3], [e, -v, 0.75, 1.0]]
		for q in [0, 2, 4]:
			var p := []
			for z: Array in [[line[q], y0 + 0.04], [line[q], y1 - 0.04], [line[q + 1], y1 - 0.04], [line[q + 1], y0 + 0.04]]:
				var t: Array = z[0]
				p.append([Vector3(t[0], 0.011 + float(t[1]), -float(z[1])), Vector3(sin(float(t[2])), cos(float(t[2])), 0), Color(cc if float(t[1]) == 0.0 else cc.darkened(0.55), t[3]), Vector2(z[1], t[0])])
			wood.quad(f, p[0], p[1], p[2], p[3], SW._h(i, 0.1))
	# the frame, a slip of metal inside it, the cornice
	var mid := _to(f, 0.0, (y0 + y1) * 0.5)
	SW._press(wood, mid, SW._rect(w, h), [[0.0, -wall, 0.0, 1.0, 0.0], [0.0, 0.036, 0.0, 0.6, 0.0], [0.0, 0.036, 0.4, 0.0, 0.0], [0.0025, 0.04, 0.75, 0.0, 0.0], [0.007, 0.042, 1.0, 0.5, 0.0], [0.013, 0.04, 1.35, 0.8, 0.0], [0.016, 0.035, 1.6, 1.0, 0.0], [0.016, 0.035, 1.0, 1.0, 0.0], [0.034, 0.033, 1.05, 1.0, 0.0],
			[0.038, 0.03, 1.4, 0.4, 0.0], [0.043, 0.021, 1.4, 0.8, 0.0], [0.045, 0.0105, 1.9, 1.0, 0.0]], frame, {"cap": false, "metres": true, "seed": 0.3})
	SW._press(SW._b(k, cast), mid, SW._rect(w - 0.088, h - 0.088), [[0.0, 0.0, 0.0, 0.6, 0.4], [0.0, 0.0215, 0.1, 0.4, 0.1], [0.0018, 0.0255, 0.6, 0.0, 0.0], [0.0042, 0.0265, 1.0, 0.0, 0.0], [0.0066, 0.0255, 1.4, 0.0, 0.0], [0.0085, 0.0215, 1.8, 0.5, 0.1], [0.0085, 0.01, 2.0, 1.0, 1.0]], metal, {"cap": false, "seed": 0.7})
	SW._press(wood, _to(f, 0.0, y1 + 0.018), SW._rect(w + 0.05, 0.036), [[0.0, -wall, 0.0, 1.0, 0.0], [0.0, 0.056, 0.0, 0.6, 0.0], [0.0025, 0.0605, 0.5, 0.0, 0.0], [0.006, 0.062, 1.0, 0.5, 0.0]], frame, {"metres": true, "seed": 0.5})
	SW._press(wood, _to(f, 0.0, y1 - 0.004), SW._rect(w + 0.02, 0.02), [[0.0, 0.0, 0.0, 1.0, 0.0], [0.0, 0.045, 0.1, 0.7, 0.0], [0.004, 0.05, 0.6, 0.2, 0.0]], frame, {"metres": true, "seed": 0.6})
	# the shelves' brackets and nosings
	var ring := [Vector2(0, 0), Vector2(0.27, 0), Vector2(0.272, 0.006), Vector2(0.268, 0.013), Vector2(0.255, 0.017), Vector2(0.24, 0.0165), Vector2(0.232, 0.021), Vector2(0.2, 0.026), Vector2(0.165, 0.036), Vector2(0.133, 0.052), Vector2(0.106, 0.074), Vector2(0.086, 0.1),
			Vector2(0.074, 0.123), Vector2(0.062, 0.138), Vector2(0.046, 0.147), Vector2(0.03, 0.147), Vector2(0.018, 0.14), Vector2(0.012, 0.146), Vector2(0.0, 0.148)]
	var eye := [Vector2(0.026, 0.026), Vector2(0.108, 0.026), Vector2(0.1125, 0.03), Vector2(0.11, 0.0405), Vector2(0.094, 0.056), Vector2(0.072, 0.082), Vector2(0.056, 0.11), Vector2(0.044, 0.1205), Vector2(0.032, 0.1215), Vector2(0.026, 0.1155)]
	for y: float in shelves:
		for i in 3:
			var z: float = lerpf(sz0 + 0.16, sz1 - 0.16, i / 2.0)
			for s: float in [-1.0, 1.0]:   # (both cheeks alike, a sunk leaf in each)
				var g := Transform3D(Basis(Vector3.LEFT, Vector3.FORWARD * s, Vector3.DOWN * s), Vector3(x - 0.011, y - thick - 0.0004, z))
				var b := SW._b(k, cast)
				var rows := [[0.0, 0.0, 0.0, 0.6, 0.3], [0.0, 0.0095, 0.0, 0.3, 0.1], [0.0, 0.0095, 0.5, 0.0, 0.0], [0.0018, 0.0113, 0.5, 0.0, 0.0], [0.0018, 0.0113, 1.0, 0.4, 0.0]]
				SW._press(b, g, SW._outline(_cheek(ring, s)), rows, metal, {"seed": 0.2 + 0.1 * i})
				SW._press(b, g, SW._outline(_cheek(eye, s)), [[0.0, 0.0114, 0.4, 0.6, 0.8], [0.0025, 0.0145, 0.7, 0.0, 0.0], [0.005, 0.0152, 1.0, 0.2, 0.0]], metal, {"seed": 0.5})
			SW._press(SW._b(k, cast), _to(_on(Vector3(x - 0.011, 0, z), Vector3.LEFT), 0.0, y - thick - 0.078), SW._soft_rect(0.05, 0.15, 0.012, 3), [[0.0, 0.0, 0.0, 0.8, 0.8], [0.0, 0.004, 0.2, 0.2, 0.1], [0.002, 0.0062, 0.7, 0.0, 0.0], [0.006, 0.0068, 1.0, 0.8, 0.0]], metal, {"seed": 0.4})
			for q: float in [0.02, 0.137]:
				_screw(k, _to(_on(Vector3(x - 0.0178, 0, z), Vector3.LEFT), -0.0175, y - thick - q), 0.0042, Color(metal.lightened(0.1), 0.5), 0.7 + q * 9.0)
		var nose := SW._b(k, "x_steel")
		var fx := x + 0.012 - deep
		var prof := [[0.0, 0.0], [0.004, 0.0014], [0.0062, 0.006], [0.0062, thick - 0.006], [0.004, thick - 0.0014], [0.0, thick]]
		var nn := [-1.2, -0.8, -0.1, 0.1, 0.8, 1.2]
		var along := (sz1 - sz0) * 0.5
		var g := _on(Vector3(fx + 0.0005, 0, (sz0 + sz1) * 0.5), Vector3.LEFT)
		for i in 5:
			var q := []
			for z: Array in [[i, -along], [i + 1, -along], [i + 1, along], [i, along]]:
				var p: Array = prof[z[0]]
				q.append([Vector3(z[1], p[0], -(y - thick + float(p[1]))), Vector3(0, cos(float(nn[z[0]])), -sin(float(nn[z[0]]))), Color(metal.lightened(0.0 if iron else 0.22), 0.35), Vector2(z[1], p[1])])
			nose.quad(g, q[0], q[1], q[2], q[3], 0.4)
		for s: float in [-1.0, 1.0]:
			for i in range(1, 5):
				var q := []
				for j: int in [0, i, i + 1]:
					q.append([Vector3(along * s, prof[j][0], -(y - thick + float(prof[j][1]))), Vector3(s, 0, 0), Color(metal, 0.3), Vector2(prof[j][0], prof[j][1])])
				nose.tri(g, q[0], q[1], q[2], 0.4)
	# the words' plate: a raised rim, a screw in every corner
	var pf := _on(sign, Vector3.LEFT)
	var y2 := y1 + 0.036
	var y3 := sign.y + plate.y * 0.5 - 0.012
	var far := x + wall - sign.x   # (the block it is screwed to stands on the cornice)
	SW._press(wood, _to(pf, 0.0, (y2 + y3) * 0.5 - sign.y, -far), SW._rect(plate.x - 0.05, y3 - y2), [[0.0, 0.0, 0.0, 1.0, 0.0], [0.0, far - plate.z + 0.001, 0.0, 1.0, 0.0]], frame, {"metres": true, "seed": 0.8})
	SW._press(SW._b(k, "x_steel" if not iron else "x_iron"), _to(pf, 0, 0, -plate.z), SW._soft_rect(plate.x, plate.y, 0.014, 3), [[0.0, 0.0, 0.0, 0.5, 0.0], [0.0, plate.z + 0.0035, 0.1, 0.5, 0.0], [0.002, plate.z + 0.0055, 0.7, 0.6, 0.0], [0.007, plate.z + 0.0055, 1.2, 0.6, 0.0], [0.0105, plate.z, 1.5, 0.3, 0.0]], metal, {"metres": true, "foot": true, "cap": false})
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			_screw(k, _to(pf, s * (plate.x * 0.5 - 0.028), t * (plate.y * 0.5 - 0.028)), 0.0075, Color(metal.lightened(0.12), 0.6), s + t * 0.6)
