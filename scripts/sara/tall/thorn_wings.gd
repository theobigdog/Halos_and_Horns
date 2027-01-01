# The owner-only demon's wings: a gothic bat's. Thorny black bones wound with thorny vines and scrolls, copper-tipped claws, a
# skin like fire behind stained glass (coral at the wrist, crimson, wine, violet, night blue at the torn rim) with glowing
# veins, a lace of thorns along its edge and eight hearts of light; under them a second, smaller, more tattered pair. Hearts,
# sparks and a little dark smoke drift off the edges.
#
# Shape: MAIN and LOW (each its own space: x out from her back, y up, z to her front). The skin's veins, lace, holes and torn
# outline are painted (assets/textures/wing_thorn*.png, by tools/paint_wing_skin.py from the same numbers: change both).
# Tagged for wing_motion.gd; calm_wings.gd holds the beat clear of her horns, moves and folds the second pair, and gives the
# jointed meshes their simpler versions (lean_bag.gd). All four: about 15,600 triangles near by, 6,000 and 3,000 further away.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const WM = preload("res://scripts/wing_motion.gd")
const Lean = preload("res://scripts/sara/tall/lean_bag.gd")
const Calm = preload("res://scripts/sara/tall/calm_wings.gd")
const ROOT := Vector3(0.09, 1.68, -0.135)
const LOW_AT := Vector3(-0.035, -0.075, -0.07)     # the second pair's root, from the first's
const SCALE := 0.98
const BONE := Color(0.075, 0.066, 0.09, 0.0)       # (alpha 1 = metal)
const COPPER := Color(0.86, 0.5, 0.36, 1.0)
const ROSE := Color(0.72, 0.42, 0.4, 1.0)
const BONES_COL := Color(0.0935, 0.0847, 0.1082, 0.0)      # the vines, a shade lighter

# Shoulder, elbow, wrist; each finger's [middle, tip] from the wrist; how far each panel's rim sags; the painting's lower
# left corner and width; hearts of light [panel, along, across, size]
const MAIN := {"S": Vector3.ZERO, "E": Vector3(0.375, 0.262, -0.095), "W": Vector3(0.72, 0.62, -0.085),
	"F": [[Vector3(0.29, 0.25, 0.0), Vector3(0.585, 0.43, -0.04)], [Vector3(0.385, 0.025, -0.01), Vector3(0.79, -0.075, -0.06)],
		[Vector3(0.3, -0.28, -0.01), Vector3(0.605, -0.6, -0.06)], [Vector3(0.105, -0.48, -0.01), Vector3(0.165, -1.0, -0.05)]],
	"sag": [0.24, 0.22, 0.24, -0.12], "dom": Vector3(-0.1, -0.62, 1.8),
	"hearts": [[0, 0.5, 0.5, 0.052], [0, 0.84, 0.52, 0.036], [1, 0.46, 0.45, 0.05], [1, 0.8, 0.42, 0.056], [2, 0.47, 0.52, 0.056], [2, 0.8, 0.5, 0.046],
		[3, 0.4, 0.36, 0.046], [3, 0.66, 0.6, 0.052]]}
const LOW := {"S": Vector3.ZERO, "E": Vector3(0.21, 0.03, -0.03), "W": Vector3(0.35, 0.23, -0.02),
	"F": [[Vector3(0.36, -0.13, 0.0), Vector3(0.56, -0.66, -0.03)], [Vector3(0.22, -0.25, -0.005), Vector3(0.33, -0.68, -0.03)],
		[Vector3(0.08, -0.29, -0.005), Vector3(0.1, -0.64, -0.03)], [Vector3(-0.05, -0.25, -0.005), Vector3(-0.11, -0.49, -0.02)]],
	"sag": [0.2, 0.18, 0.17, -0.02], "dom": Vector3(-0.12, -0.62, 1.12), "hearts": []}

const LOW_SHUT := {"back": 0.0, "reach": 0.8, "layer": 0.009}      # the second pair shut: inside the first (wing_fold.gd FIT)
# Measured, skinned by hand: clear of her horns and their chains by 8 cm or more in every movement. And measured in pictures:
# black bones and bright veins sweeping past flicker, so everything here is slow and soft (nothing may flash more than
# twice a second: standing, stretching and flying nothing the size of a coin does, hopping about hardly anything).
const LIMITS := {"lift": 0.35, "behind": 0.5, "under": 0.19, "fold": 0.08, "drop": 0.2, "burst": 1.1, "swing": 0.0, "push": 1.7,
	"open": 2.5, "close": 0.8, "ride": 1.0, "rush": 1.0, "stretch": 4.8, "still": 1}
static var _cache := {}


static func wings() -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	for side: float in [-1.0, 1.0]:
		var w := Node3D.new()
		w.name = "L" if side < 0 else "R"
		w.position = Vector3(ROOT.x * side, ROOT.y, ROOT.z)
		w.set_meta("fold", LOW_SHUT)       # (wing_fold.gd asks the node a wing hangs from: this one, for the second pair)
		n.add_child(w)
		_fill(w, false, side)
		var low := Node3D.new()
		low.name = "Low"
		low.position = LOW_AT * Vector3(side, 1, 1)
		w.add_child(low)
		_fill(low, true, side)
	Calm.keep(n, LIMITS)
	return n


static func _fill(at: Node3D, low: bool, side: float) -> void:
	for m: Array in [["Membrane", _skin(low, side), _skin_mat(low)], ["Bones", _bones(low, side), K.material("thorn_bones", BONES)],
			["Lights", _lights(low, side), K.material("thorn_lights", LIGHTS)]]:
		var mi := MeshInstance3D.new()
		mi.name = m[0]
		mi.mesh = m[1]
		mi.material_override = m[2]
		if (m[1] as Mesh).has_meta("lods"):
			mi.set_meta("lods", (m[1] as Mesh).get_meta("lods"))      # (jointed, it gets a mesh without them: Calm puts them back)
		if m[0] != "Bones":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m[0] == "Lights":
			mi.extra_cull_margin = 0.5
		at.add_child(mi)


static func _desc(low: bool) -> Dictionary:
	var g: Dictionary = LOW if low else MAIN
	var f := []
	for q in g["F"]:
		f.append([(q[0] as Vector3) * SCALE, (q[1] as Vector3) * SCALE])
	return WM.membrane((g["S"] as Vector3) * SCALE, (g["E"] as Vector3) * SCALE, (g["W"] as Vector3) * SCALE, f)


static func ribs(g: Dictionary) -> Array:
	var w: Vector3 = g["W"]
	var out := []
	for q in g["F"]:
		out.append(K.spline([w, w + (q[0] as Vector3), w + (q[1] as Vector3)], 14))
	out.append(K.spline([w, g["E"], g["S"]], 14))
	return out


static func along(p: Array, u: float) -> Vector3:
	var f := clampf(u, 0.0, 1.0) * (p.size() - 1)
	var i := mini(int(f), p.size() - 2)
	return (p[i] as Vector3).lerp(p[i + 1], f - i)


static func skin_at(g: Dictionary, rb: Array, pi: int, u: float, v: float) -> Vector3:
	var a := along(rb[pi], u)
	var b := along(rb[pi + 1], u)
	var bow := sin(PI * v)
	var p := a.lerp(b, v).lerp(rb[pi][0], float(g["sag"][pi]) * bow * pow(u, 3.0))
	p.z -= 0.05 * bow * sin(PI * minf(u * 1.15, 1.0)) * (a.distance_to(b) / 0.6)
	# (a slack skin: soft folds running out from the wrist)
	p.z += 0.007 * sin(v * TAU * 2.5 + pi) * smoothstep(0.1, 0.5, u) * bow
	return p


static func _rigid(_p: Vector3) -> Dictionary:
	return {"chest": 1.0}


# UV: x along the fingers from the wrist, y the panel + across (wing_fold.gd knows a wing's skin by it). COLOR.r how far from
# the bones, g the side.
static func _skin(low: bool, side: float) -> ArrayMesh:
	var key := "skin_%s%d" % [low, int(side)]
	if _cache.has(key):
		return _cache[key]
	var g: Dictionary = LOW if low else MAIN
	var rb := ribs(g)
	var b := Lean.Bag.new()
	b.use(_rigid)
	var rows := 9 if low else 12
	var cols := 8 if low else 10
	for pi in 4:
		b.group()
		var base := b.v.size()
		for r in rows + 1:
			for c in cols + 1:
				var u := float(r) / rows
				var v := float(c) / cols
				var p := skin_at(g, rb, pi, u, v)
				b.paint(Color(sin(PI * v), 1.0 if side > 0 else 0.0, 0, 1), 0.0)
				b.add(Vector3(p.x * side, p.y, p.z) * SCALE, Vector2(u, pi + v * 0.999))
		for r in rows:
			for c in cols:
				var i := base + r * (cols + 1) + c
				b.tri(i, i + 1, i + cols + 2, Vector3.BACK)
				b.tri(i, i + cols + 2, i + cols + 1, Vector3.BACK)
		b.net(base, rows + 1, cols + 1, false, [[3, 2], [5, 2]] if low else [[2, 2], [4, 2]])
	_cache[key] = WM.tag(b.finish(0.006, 0.014), _desc(low))
	return _cache[key]


static func _skin_mat(low: bool) -> ShaderMaterial:
	var g: Dictionary = LOW if low else MAIN
	var spots := PackedVector4Array()
	var rb := ribs(g)
	for h in g["hearts"]:
		var p := skin_at(g, rb, int(h[0]), h[1], h[2])
		spots.append(Vector4(p.x, p.y, h[3], spots.size()))
	while spots.size() < 8:
		spots.append(Vector4(9, 9, 0.01, 0))
	return K.material("thorn_skin", SKIN, {"tex": load("res://assets/textures/wing_thorn%s.png" % ("_low" if low else "")), "dom": g["dom"], "sc": SCALE,
			"spots": spots, "low": 1.0 if low else 0.0})


# ---------------- bones ----------------

# A tube along `path` (the wing's own space, not mirrored yet), r(t) thick.
static func _tube(b, m: Vector3, path: Array, sides: int, r: Callable, thin: Array) -> void:
	var fr := K.frames(path, Vector3.BACK)
	var rings := []
	for i in path.size():
		var rr: float = r.call(float(i) / (path.size() - 1))
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append(((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * rr) * m)
		rings.append(ring)
	b.pipe(rings, thin)


# A thorn or a claw at `at`: `rows` rings of `sides` and a point. Further off it is a plain spike.
static func _thorn(b, m: Vector3, at: Vector3, dir: Vector3, bend: Vector3, ln: float, r: float, col := BONE, tip := BONE, rows := 2, sides := 3) -> void:
	var d := dir.normalized()
	var path := K.spline([at - d * r * 0.5, at + d * ln * 0.55 + bend * ln * 0.12, at + d * ln + bend * ln * 0.5], rows)
	var fr := K.frames(path, Vector3(0.3, 0.5, 0.8))
	var s0: int = b.v.size()
	b.paint(col, 0.0)
	var rings := []
	for i in rows:
		var rr := r * pow(1.0 - float(i) / rows, 0.8) + 0.0006
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append(((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * rr) * m)
		rings.append(ring)
	b.spike(rings, (path[rows] as Vector3) * m, [[range(0, rows, 2), 1 if sides < 5 else 2], [[0], 1 if sides < 5 else 2]])
	for i in range(s0, b.v.size()):
		b.col[i] = col.lerp(tip, smoothstep(0.1, 0.65, b.uv[i].y))


static func _bones(low: bool, side: float) -> ArrayMesh:
	var key := "bones_%s%d" % [low, int(side)]
	if _cache.has(key):
		return _cache[key]
	var g: Dictionary = LOW if low else MAIN
	var b := Lean.Bag.new()
	b.use(_rigid)
	var m := Vector3(side, 1, 1) * SCALE
	var k := 0.62 if low else 1.0
	var E: Vector3 = g["E"]
	var W: Vector3 = g["W"]
	b.paint(BONE, 0.0)
	# the arm in one sweep, from her spine to the wrist, knotted like a briar's stem
	var arm := K.spline([Vector3(-0.075, -0.05, 0.07) if not low else Vector3(-0.03, -0.01, 0.05), g["S"], E * 0.5 + Vector3(0, 0.008, 0), E, E.lerp(W, 0.5) + Vector3(0.012, -0.012, 0.0), W], 44)
	var rows := 20 if low else 30
	var path := []
	for i in rows + 1:
		path.append(along(arm, float(i) / rows))
	_tube(b, m, path, 6 if low else 8, func(t: float) -> float:
		return (lerpf(0.05, 0.027, smoothstep(0.0, 0.9, t)) * 0.8 + 0.006 * pow(0.5 + 0.5 * cos(t * TAU * 5.0), 6.0) + 0.004 * (K.noise2(t * 30.0, 3.0) - 0.5)) * k, [[3, 2], [5, 2]])
	# the fingers: two bones each, with a knuckle where they meet
	var at := [0.0, 0.06, 0.13, 0.3, 0.42, 0.455, 0.475, 0.5, 0.525, 0.545, 0.6, 0.76, 0.9, 1.0]
	for fi in 4:
		var q: Array = g["F"][fi]
		var f := K.spline([W, W + (q[0] as Vector3), W + (q[1] as Vector3)], 26)
		path = []
		for t: float in at:
			path.append(along(f, t))
		b.paint(BONE, 0.0)
		_tube(b, m, path, 5 if low else 6, func(s: float) -> float:
			var t: float = at[roundi(s * (at.size() - 1))]
			var r := lerpf(0.0165, 0.0062, t) * (k + 0.1 if low else 1.0)
			r += 0.0072 * k * (exp(-pow((t - 0.475) * 34.0, 2.0)) + exp(-pow((t - 0.525) * 34.0, 2.0)))
			r += 0.006 * k * exp(-pow((t - 0.06) * 22.0, 2.0)) + 0.0022 * k * (K.noise2(t * 26.0, fi * 5.0) - 0.4)
			return maxf(r, 0.003), [[2, 2], [4, 2]])
		# its claw
		var d := ((q[1] as Vector3) - (q[0] as Vector3)).normalized()
		_thorn(b, m, W + (q[1] as Vector3) - d * 0.012, d, Vector3(-0.25, -0.75, 0.0) if not low else Vector3(-0.5, -0.4, 0), 0.1 if not low else 0.075, 0.0095 if not low else 0.0081, BONE, ROSE, 4, 4)
	# the wrist: a cluster of knuckles, two great claws
	b.paint(BONE, 0.0)
	for o: Array in [[Vector3.ZERO, 0.036], [Vector3(0.018, 0.012, 0.004), 0.024], [Vector3(-0.012, -0.022, 0.004), 0.025], [Vector3(0.012, -0.022, -0.004), 0.022]]:
		var from := b.idx.size()
		b.group()
		b.blob((W + (o[0] as Vector3) * k) * m, 4, 6, func(d: Vector3) -> Vector3: return d * float(o[1]) * k * SCALE)
		b.keep(from, true, float(o[1]) > 0.03)
	_thorn(b, m, W + Vector3(-0.004, 0.022, 0.01) * k, Vector3(0.02, 1.0, 0.12), Vector3(-0.55, 0.0, 0.0), 0.22 * k, 0.025 * k, BONE, COPPER, 6, 6)
	_thorn(b, m, W.lerp(E, 0.16) + Vector3(-0.012, 0.018, 0.01) * k, Vector3(-0.3, 1.0, 0.1), Vector3(-0.45, 0.1, 0.0), 0.15 * k, 0.021 * k, BONE, COPPER, 6, 6)
	_vines(b, m, arm, k, low)
	if not low:
		var lead := K.spline([W, W + (g["F"][0][0] as Vector3), W + (g["F"][0][1] as Vector3)], 30)
		for i in 7:
			_thorn(b, m, along(lead, 0.12 + 0.1 * i), Vector3(-0.55, 0.85, 0.15), Vector3(0.5, 0.2, 0.0), 0.045 + 0.035 * K.hash1(i * 3.7), 0.0105, BONE, BONE, 2, 4)
	_cache[key] = WM.tag(b.finish(0.003, 0.009), _desc(low))
	return _cache[key]


# Thorny vines wound round the arm, and scrolls of them along it
static func _vines(b, m: Vector3, arm: Array, k: float, low: bool) -> void:
	var fr := K.frames(arm, Vector3.BACK)
	for vi in 3:
		var path := []
		var outs := []
		var n := 120
		for i in n + 1:
			var t := lerpf(0.03, 0.97 - 0.04 * vi, float(i) / n)
			var f := t * (arm.size() - 1)
			var j := mini(int(f), arm.size() - 2)
			var a := t * TAU * (3.4 + 0.5 * vi) * (1.0 if vi != 1 else -1.0) + vi * 2.1
			var o: Vector3 = (fr[j][0] as Vector3) * cos(a) + (fr[j][1] as Vector3) * sin(a)
			var r := (lerpf(0.05, 0.027, smoothstep(0.0, 0.9, t)) * 0.86 + 0.006 + 0.009 * K.noise2(t * 14.0, vi * 9.0)) * k
			path.append((arm[j] as Vector3).lerp(arm[j + 1], f - j) + o * r)
			outs.append(o)
		var drawn := []
		for i in range(0, n + 1, 4 if low else 3):
			drawn.append(path[i])
		b.paint(BONES_COL, 0.0)
		_tube(b, m, drawn, 3 if low else 4, func(t: float) -> float: return (0.0138 - 0.005 * t) * k * (0.8 + 0.45 * K.noise2(t * 40.0, vi)), [[2, 1], [4, 1] if vi < 2 else []])
		for i in range(4 + vi * 3, n - 3, 8 if not low else 14):
			var tg: Vector3 = ((path[i + 1] as Vector3) - path[i - 1]).normalized()
			_thorn(b, m, path[i], (outs[i] as Vector3) + tg * 0.35, tg * -0.8, (0.036 + 0.044 * K.hash1(i * 1.7 + vi)) * k, 0.0112 * k)
	# scrolls: off the arm, up and round
	for q: Array in [[0.13, 0.055, 1.0, 1.0], [0.2, 0.06, -1.0, 0.9], [0.3, 0.046, 1.0, 1.0], [0.44, 0.04, -1.0, 0.8], [0.62, 0.034, 1.0, 0.8], [0.75, 0.032, -1.0, 0.8]]:
		var c0 := along(arm, q[0])
		var tg: Vector3 = (along(arm, float(q[0]) + 0.03) - c0).normalized()
		var nn := Vector3(-tg.y, tg.x, 0.0).normalized() * float(q[2])
		var pts := []
		var rr: float = float(q[1]) * k
		var c := c0 + nn * (rr + 0.03 * k) + tg * rr * 0.4 + Vector3(0, 0, -0.012)
		var n := 12 if low else 16
		for i in n + 1:
			var t := float(i) / n
			var a := lerpf(-2.4, 4.6, t) * float(q[2])
			var r := rr * lerpf(1.25, 0.25, t)
			pts.append(c + tg * cos(a) * r + Vector3(-tg.y, tg.x, 0.0) * sin(a) * r + Vector3(0, 0, -0.012 * sin(t * PI)))
		b.paint(BONES_COL, 0.0)
		_tube(b, m, pts, 3 if low else 4, func(t: float) -> float: return lerpf(0.0128, 0.0035, t) * k, [[2, 1], [4, 1]])


# ---------------- floating hearts, sparks, smoke ----------------

# Quads turned to the eye. VERTEX where one starts, UV the corner, UV2 (its number, its size), COLOR.r the kind: 0 heart, 0.5 spark, 1 smoke; g the way out
static func _lights(low: bool, side: float) -> ArrayMesh:
	var key := "lights_%s%d" % [low, int(side)]
	if _cache.has(key):
		return _cache[key]
	var g: Dictionary = LOW if low else MAIN
	var rb := ribs(g)
	var l := []
	var h := func(i: float) -> float: return K.hash1(i * 7.31 + side * 2.7 + (50.0 if low else 0.0))
	for i in (9 if not low else 2):   # hearts: off the outer edges
		var pi := i % 4
		l.append([skin_at(g, rb, pi, 0.78 + 0.2 * h.call(i), 0.15 + 0.7 * h.call(i + 20)), (i + 0.37) / 9.0, lerpf(0.016, 0.034, h.call(i + 40)), 0.0])
	for i in (34 if not low else 10):
		var pi := i % 4
		l.append([skin_at(g, rb, pi, 0.45 + 0.52 * h.call(i + 100), 0.08 + 0.84 * h.call(i + 130)), h.call(i + 160), lerpf(0.003, 0.0062, h.call(i + 190)), 0.5])
	if not low:
		for q: Array in [[0, 0.95, 0.1], [0, 0.6, 0.0], [0, 0.9, 0.7], [1, 0.93, 0.2], [1, 0.95, 0.75], [2, 0.95, 0.3], [2, 0.95, 0.85], [0, 0.35, 0.0]]:
			l.append([skin_at(g, rb, q[0], q[1], q[2]), h.call(l.size() * 1.0), 0.12, 1.0])
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var nor := PackedVector3Array()
	var idx := PackedInt32Array()
	for q: Array in l:
		var n := v.size()
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append((q[0] as Vector3) * Vector3(side, 1, 1) * SCALE)
			uv.append(c)
			nor.append(Vector3.BACK)
			uv2.append(Vector2(q[1], q[2]))
			col.append(Color(q[3], 1.0 if side > 0 else 0.0, 0, 1))
		idx.append_array([n, n + 2, n + 1, n, n + 3, n + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var me := ArrayMesh.new()
	me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_cache[key] = WM.tag(me, _desc(low))
	return _cache[key]


# Everything turns round in 8.4 s. Slow on purpose, and never dark: nothing here may flash.
const HEART := """
float sd_heart(vec2 p) {
	p.x = abs(p.x); p.y += 0.55;
	if (p.y + p.x > 1.0) { return sqrt(dot(p - vec2(0.25, 0.75), p - vec2(0.25, 0.75))) - sqrt(2.0) / 4.0; }
	return sqrt(min(dot(p - vec2(0.0, 1.0), p - vec2(0.0, 1.0)), dot(p - 0.5 * max(p.x + p.y, 0.0), p - 0.5 * max(p.x + p.y, 0.0)))) * sign(p.x - p.y);
}
const float W = 0.7479983;   // TAU / 8.4
"""

const SKIN := "shader_type spatial;\nrender_mode cull_disabled, depth_draw_opaque, diffuse_burley;\n" + G.GLSL + HEART + """
uniform sampler2D tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 dom; uniform float sc; uniform float low; uniform vec4 spots[8];
instance uniform float rush = 0.0;   // 0 still .. 1 beating (calm_wings.gd): fine bright lines sweeping past would flicker, so they soften
varying vec2 pv; varying float mid; varying vec2 wp;
void vertex() { pv = UV; mid = COLOR.r; wp = vec2(CUSTOM0.x * (COLOR.g * 2.0 - 1.0), CUSTOM0.y) / sc; }
void fragment() {
	vec2 q = wp;
	vec4 t = texture(tex, vec2((q.x - dom.x) / dom.z, 1.0 - (q.y - dom.y) / dom.z));
	if (t.a < 0.5) { discard; }
	t.rgb = mix(t.rgb, texture(tex, vec2((q.x - dom.x) / dom.z, 1.0 - (q.y - dom.y) / dom.z), 5.0).rgb * vec3(0.8, 1.0, 0.8), min(rush, 1.0));
	float bank = 1.0 - 0.45 * rush;      // (...and the glow banks down a little: less to flash as black bones cross it)
	float u = pv.x; float across = fract(pv.y); float panel = floor(pv.y);
	float edge = smoothstep(0.98, 0.5, t.a);             // 1 at the outline .. 0 two cm in
	float big = fbm(vec3(q * 5.0, 1.0)); float fine = vn(vec3(q * 60.0, 2.0));
	float k = clamp(u + 0.22 * (big - 0.5) , 0.0, 1.0);
	// a fire behind stained glass: coral at the wrist, crimson, wine, violet, night blue at the rim
	vec3 coral = vec3(1.0, 0.29, 0.24); vec3 crim = vec3(0.8, 0.075, 0.2); vec3 wine = vec3(0.4, 0.045, 0.29); vec3 vio = vec3(0.24, 0.075, 0.46); vec3 night = vec3(0.12, 0.055, 0.4);
	vec3 c = mix(coral, crim, smoothstep(0.03, 0.2, k)); c = mix(c, wine, smoothstep(0.2, 0.5, k)); c = mix(c, vio, smoothstep(0.46, 0.76, k)); c = mix(c, night, smoothstep(0.74, 0.98, k));
	if (low > 0.5) { c = mix(vec3(0.3, 0.03, 0.12), vec3(0.62, 0.06, 0.24), smoothstep(0.1, 0.55, k)); c = mix(c, vec3(0.42, 0.16, 0.6), smoothstep(0.6, 0.92, k)); }
	// folds: long creases running out from the wrist
	float fold = vn(vec3(pv.y * 9.0, u * 1.3, 5.0)) * 0.65 + vn(vec3(pv.y * 23.0, u * 2.1, 9.0)) * 0.35;
	float crease = smoothstep(0.5, 0.16, fold) * smoothstep(0.08, 0.35, u);
	c *= mix(1.0, 0.5, crease) * (0.86 + 0.2 * fine);
	float rib = 1.0 - smoothstep(0.0, 0.34, mid);
	c *= mix(1.0, 0.34, rib * smoothstep(0.02, 0.14, u));
	c = mix(c, night * 0.45, edge * 0.75);
	// the light: a slow wave from the wrist outward, never dark, never sudden
	float wave = 0.5 + 0.5 * sin(TIME * W * 2.0 - u * 4.6 - panel * 0.35);
	float br = mix(0.72, 1.22, wave);
	vec3 vc = mix(vec3(1.0, 0.46, 0.36), vec3(0.98, 0.24, 0.4), smoothstep(0.1, 0.45, u)); vc = mix(vc, vec3(0.78, 0.3, 0.8), smoothstep(0.55, 0.95, u));
	float vn_ = smoothstep(0.3, 0.8, t.r);   // (thin and crisp)
	vec3 lace = mix(vec3(0.62, 0.16, 0.36), vec3(0.6, 0.46, 0.98), smoothstep(0.35, 0.8, u));
	c = mix(c, lace, t.b * mix(0.4, 0.7, u)); c = mix(c, vc, vn_ * 0.85);
	vec3 e = L(c) * mix(0.5, 0.05, smoothstep(0.0, 0.5, k)) * (1.0 - rib * 0.8) * (1.0 - 0.6 * crease) * br * mix(1.0, 0.35, low);
	e += L(vc) * (vn_ * 0.5 + t.g * t.g * mix(0.2, 0.09, smoothstep(0.1, 0.5, u))) * br * mix(1.0, 0.6, u);
	e += L(lace) * t.b * mix(0.06, 0.26, u) * mix(0.85, 1.15, wave);
	// hearts of light in the skin: each swells and sinks in its own time
	for (int i = 0; i < 8; i++) {
		vec4 s = spots[i];
		float d = sd_heart((q - s.xy) / s.z) * s.z; float fw = max(fwidth(d), 1e-5);
		float p = 0.5 + 0.5 * sin(TIME * W - s.w * 0.7854); p = mix(0.42, 1.0, p * p * (3.0 - 2.0 * p));
		float ins = 1.0 - smoothstep(-fw, fw, d); float rim = 1.0 - smoothstep(0.0006, 0.0016 + fw, abs(d + 0.0014));
		float halo = exp(-max(d, 0.0) / (s.z * 0.3)) * (1.0 - ins); float shine = 1.0 - smoothstep(0.0, 0.34, length((q - s.xy) / s.z - vec2(-0.2, 0.28)));
		c = mix(c, vec3(0.93, 0.24, 0.52), ins * 0.92); c = mix(c, vec3(1.0, 0.66, 0.8), rim * 0.8 + ins * shine * 0.35);
		e *= 1.0 - 0.92 * ins;
		e += (L(vec3(1.0, 0.27, 0.56)) * (ins * 0.45 + halo * 0.3) + L(vec3(1.0, 0.62, 0.78)) * (rim * 0.45 + ins * shine * 0.2)) * p;
	}
	vec3 nv = normalize(NORMAL);
	NORMAL = bump(nv, VERTEX, 0.004 * fold + 0.0004 * fine - 0.0012 * vn_ + 0.0008 * t.b, 0.7);
	ALBEDO = L(clamp(c, 0.0, 1.0)) * mix(1.0, bank, 0.6); EMISSION = e * bank; ROUGHNESS = 0.72; SPECULAR = 0.1; RIM = 0.12; RIM_TINT = 0.8;
	BACKLIGHT = L(c) * 0.5 * (1.0 - rib) * bank;
}
"""

const BONES := "shader_type spatial;\nrender_mode diffuse_burley;\n" + G.GLSL + """
varying vec3 lp; varying vec4 vc;
void vertex() { lp = CUSTOM0.xyz; vc = COLOR; }
void fragment() {
	float n = fbm(lp * 55.0); float s = vn(vec3(lp.x * 40.0 + lp.y * 40.0, lp.y * 160.0 - lp.x * 160.0, lp.z * 160.0));
	vec3 nv = normalize(NORMAL); float f = clamp(dot(nv, normalize(VIEW)), 0.0, 1.0);
	float up = 0.5 + 0.5 * dot(nv, normalize((VIEW_MATRIX * vec4(0.2, 1.0, 0.1, 0.0)).xyz));
	vec3 c = vc.rgb * (0.75 + 0.5 * n);
	c += vec3(0.075, 0.07, 0.1) * pow(up, 3.0) * (0.5 + 0.8 * s) * (1.0 - vc.a);       // black, catching a cold light from above
	c = mix(c, vc.rgb * mix(vec3(0.42, 0.34, 0.36), vec3(1.25, 1.2, 1.12), pow(up, 1.6)) * (0.8 + 0.4 * s), vc.a);
	NORMAL = bump(nv, VERTEX, 0.0013 * n + 0.0006 * s, 0.7);
	ALBEDO = L(clamp(c, 0.0, 1.0));
	ROUGHNESS = mix(0.34, 0.3, vc.a); SPECULAR = 0.62; RIM = 0.35; RIM_TINT = 0.4;
	EMISSION = L(vec3(0.45, 0.14, 0.4)) * pow(1.0 - f, 3.5) * 0.3 * (1.0 - vc.a);
}
"""

const LIGHTS := "shader_type spatial;\nrender_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;\n" + G.GLSL + HEART + """
varying vec2 u; varying float kind; varying float life; varying float num; varying float thin;
void vertex() {
	u = UV; kind = COLOR.r; num = UV2.x; float n = UV2.x; float out_ = COLOR.g * 2.0 - 1.0;
	float h1 = fract(n * 17.31); float h2 = fract(n * 41.77 + 0.3); float h3 = fract(n * 73.19 + 0.6);
	vec3 p = VERTEX; float size = UV2.y; float s = length(MODELVIEW_MATRIX[0].xyz);
	float len = kind > 0.75 ? 8.4 : (kind < 0.25 ? 8.4 : (h1 > 0.5 ? 8.4 : 4.2));
	float a = fract(TIME / len + n);
	life = smoothstep(0.0, 0.25, a) * (1.0 - smoothstep(0.55, 1.0, a));
	if (kind < 0.25) {          // hearts drift out and up, rocking
		p += vec3(out_ * (0.05 + 0.13 * h2) * a, (0.05 + 0.2 * h1) * a, (h3 - 0.5) * 0.12 * a) + vec3(0.02 * sin(a * 6.2832 + n * 30.0), 0.0, 0.0);
		size *= 0.75 + 0.35 * a; float r = 0.3 * sin(TIME * W * 2.0 + n * 40.0); u = mat2(vec2(cos(r), -sin(r)), vec2(sin(r), cos(r))) * UV;
	} else if (kind < 0.75) {
		p += vec3(out_ * (0.02 + 0.16 * h2) * a + 0.012 * sin(a * 8.0 + n * 30.0), (0.04 + 0.2 * h3) * a, (h1 - 0.6) * 0.16 * a); size *= 2.4 * (1.0 - 0.35 * a);
	} else { p += vec3(out_ * 0.05 * a, 0.1 * a, 0.0); size *= 0.8 + 0.5 * a; }
	vec4 q = MODELVIEW_MATRIX * vec4(p, 1.0);
	float px = 2.0 * -q.z / (VIEWPORT_SIZE.y * PROJECTION_MATRIX[1][1]) * 1.4;
	thin = clamp(size * s / px, 0.0, 1.0);
	q.xy += UV * max(size * s, min(px, 0.02));
	POSITION = PROJECTION_MATRIX * q;
}
void fragment() {
	float r = length(u); vec3 e = vec3(0.0);
	if (kind < 0.25) {
		float d = sd_heart(u * 1.55); float fw = max(fwidth(d), 1e-5);
		float ins = 1.0 - smoothstep(-fw, fw, d);
		e = L(vec3(1.0, 0.24, 0.5)) * ins * 0.8 + L(vec3(1.0, 0.7, 0.8)) * (1.0 - smoothstep(0.03, 0.09 + fw, abs(d + 0.06))) * 0.6;
		e += L(vec3(1.0, 0.2, 0.5)) * exp(-max(d, 0.0) * 5.0) * (1.0 - ins) * 0.45 * smoothstep(1.0, 0.7, r);
	} else if (kind < 0.75) {
		vec3 c = mix(vec3(1.0, 0.22, 0.42), vec3(0.8, 0.32, 1.0), step(0.6, fract(num * 91.7)));
		e = (L(mix(c, vec3(1.0, 0.8, 0.85), 0.35)) * (1.0 - smoothstep(0.12, 0.42, r)) * 1.1 + L(c) * pow(max(1.0 - r, 0.0), 2.5) * 0.8) * mix(0.4, 1.0, thin);
	} else {
		vec2 w = u + 0.5 * vec2(vn(vec3(u * 1.7, num * 9.0 + TIME * 0.12)) - 0.5, vn(vec3(u * 1.7 + 5.0, num * 9.0 + TIME * 0.12)) - 0.5);
		float f = 1.0 - abs(2.0 * fbm(vec3(w * vec2(2.6, 1.5), num * 30.0 + TIME * 0.1)) - 1.0);
		e = vec3(0.17, 0.045, 0.34) * pow(f, 3.6) * pow(max(1.0 - r, 0.0), 1.7) * 0.72;
	}
	vec3 lit = e * life;
	// there is as much of it as it shows: with nothing behind it, in the Wardrobe, it stood there black (the light it adds is lit, whatever ALPHA is)
	ALPHA = pow(clamp(max(lit.r, max(lit.g, lit.b)), 0.000001, 1.0), 0.227);
	ALBEDO = lit / ALPHA;
}
"""
