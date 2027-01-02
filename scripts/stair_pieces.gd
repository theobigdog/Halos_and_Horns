# The pieces of the map Stairway Under Repair (Jan 1 2027), the stairway to Heaven closed for maintenance. sky_pieces.gd hands them out with its own two.
#   sr_landing   a marble landing 9 m square with a gold line round it. "With a hatch": a hole 2.6 m square in its middle, striped round, for what an
#                ember vent ten metres below throws up.
#   sr_ramp      a scaffold ramp: planks on steel tube, a rail each side. 14 m long, it climbs 2.5 m along +x.
#   sr_flight    a broken-off bit of the marble stairway: three treads climbing 0.4 m along +x, torn off underneath. Three looks.
#   sr_scaffold  a scaffold tower, 10 m: looks only but for its four poles. Nothing on it is wide enough to stand on.
#   sr_sign      a board on two posts. Its words are its look.
# Origins: the bottom middle (a landing's: of its underside). What is solid is what one sees. No particles, no random numbers, no instance uniforms.
extends RefCounted

const KINDS := {"sr_landing": "Stairway landing (marble)", "sr_ramp": "Scaffold ramp", "sr_flight": "Broken marble flight", "sr_scaffold": "Scaffold tower",
	"sr_sign": "Site sign"}
const SIZES := {"sr_landing": Vector3(9.0, 0.5, 9.0), "sr_ramp": Vector3(14.0, 3.6, 2.5), "sr_flight": Vector3(2.4, 1.4, 2.2), "sr_scaffold": Vector3(3.1, 10.0, 1.6),
	"sr_sign": Vector3(2.7, 2.0, 0.5)}
const LOOKS := {"sr_landing": ["Whole", "With a hatch"], "sr_flight": ["Broken left", "Broken right", "Broken short"],
	"sr_sign": ["Closed for repair", "Hard halo area", "Mind the gap"]}
const WORDS := [["STAIRWAY TO HEAVEN", "CLOSED FOR REPAIR"], ["HARD HALO AREA", "PAST THIS POINT"], ["MIND THE GAP", "ALL OF THEM"]]
const HELP := {"sr_landing": "A marble floor to hang in the air. With a hatch: put an ember vent 10 m under its middle.",
	"sr_ramp": "14 m long, 2.5 m up. Anybody can walk it, props too.", "sr_flight": "A stone to jump to: three treads, 0.4 m up.",
	"sr_scaffold": "10 m tall. Nobody can climb it or stand on it.", "sr_sign": "Its words are under Look."}
const HATCH := 1.3           # m: half the hatch
const RUN := 14.0            # a ramp: its length, its rise, half its width, where its rails stand
const RISE := 2.5
const HALF := 1.25
const RAIL_Z := 1.19
const STEEL := Color(0.62, 0.65, 0.69)
const COUPLER := Color(0.80, 0.52, 0.13)
const GOLD := Color(0.95, 0.70, 0.22)
const INK := Color(0.11, 0.10, 0.13)

static var _cache := {}
static var _mats := {}
static var _guard := Mutex.new()


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func materials() -> Array:
	return ["marble", "steel", "wood"].map(func(b: String) -> Material: return material(b))


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, maxi((LOOKS.get(kind, []) as Array).size() - 1, 0))
	var key := "%s#%d" % [kind, look]
	_guard.lock()
	if not _cache.has(key):
		_cache[key] = _made(kind, look)
	var got: Array = _cache[key]
	_guard.unlock()
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	for e: Array in got[0]:
		var mi := MeshInstance3D.new()
		mi.name = str(e[0]).to_pascal_case()
		mi.mesh = e[1]
		mi.material_override = material(e[0])
		for k: String in ["no_collide", "no_grime", "keep_far"]:
			mi.set_meta(k, true)
		root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	body.collision_mask = 0
	for s: Array in got[1]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	root.add_child(body)
	return root


# [[material, mesh], ...], [[shape, where], ...]
static func _made(kind: String, look: int) -> Array:
	var k := {}
	var solids := []
	match kind:
		"sr_landing": _landing(k, solids, look == 1)
		"sr_ramp": _ramp(k, solids)
		"sr_flight": _flight(k, solids, look)
		"sr_scaffold": _scaffold(k, solids)
		"sr_sign": _sign(k, solids, look)
	var meshes := []
	for b: String in k:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = PackedVector3Array(k[b]["v"])
		a[Mesh.ARRAY_NORMAL] = PackedVector3Array(k[b]["n"])
		a[Mesh.ARRAY_COLOR] = PackedColorArray(k[b]["c"])
		a[Mesh.ARRAY_INDEX] = PackedInt32Array(k[b]["i"])
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		meshes.append([b, m])
	return [meshes, solids]


# ---------- drawing ----------

static func _h(a: float, b := 0.0) -> float:
	return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)


static func _s(k: Dictionary, b: String) -> Dictionary:
	if not k.has(b):
		k[b] = {"v": [], "n": [], "c": [], "i": []}
	return k[b]


# Four corners (or three), whichever way round, turned to look along `n`.
static func _face(m: Dictionary, p: Array, n: Vector3, col: Color) -> void:
	var first: int = m["v"].size()
	n = n.normalized()
	for v: Vector3 in p:
		m["v"].append(v)
		m["n"].append(n)
		m["c"].append(col)
	var turned := ((p[1] as Vector3) - (p[0] as Vector3)).cross((p[2] as Vector3) - (p[0] as Vector3)).dot(n) > 0.0   # (clockwise is the front)
	for t: Array in ([[0, 1, 2], [0, 2, 3]] if p.size() == 4 else [[0, 1, 2]]):
		m["i"].append_array([first + t[0], first + (t[2] if turned else t[1]), first + (t[1] if turned else t[2])])


static func _box(m: Dictionary, c: Vector3, s: Vector3, col: Color, turn := Basis.IDENTITY) -> void:
	for a in 3:
		for sg: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[a] = sg
			var u := Vector3.ZERO
			u[(a + 1) % 3] = 1.0
			var w := Vector3.ZERO
			w[(a + 2) % 3] = 1.0
			var p := []
			for q: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				p.append(c + turn * ((n + u * q[0] + w * q[1]) * s * 0.5))
			_face(m, p, turn * n, col)


static func _tube(m: Dictionary, a: Vector3, b: Vector3, r: float, col: Color, n := 8) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := d.cross(u)
	var first: int = m["v"].size()
	for s in n:
		var t := TAU * s / n
		var o := u * cos(t) + w * sin(t)
		for at: Vector3 in [a, b]:
			m["v"].append(at + o * r)
			m["n"].append(o)
			m["c"].append(col)
	for s in n:
		var q := first + s * 2
		var e := first + ((s + 1) % n) * 2
		m["i"].append_array([q, q + 1, e, e, q + 1, e + 1])
	for at: Vector3 in [a, b]:
		var out := -d if at == a else d
		for s in range(1, n - 1):
			_face(m, [at + (u * 1.0) * r, at + (u * cos(TAU * s / n) + w * sin(TAU * s / n)) * r, at + (u * cos(TAU * (s + 1) / n) + w * sin(TAU * (s + 1) / n)) * r], out, col)


static func _solid_box(solids: Array, c: Vector3, s: Vector3, turn := Basis.IDENTITY) -> void:
	var b := BoxShape3D.new()
	b.size = s
	solids.append([b, Transform3D(turn, c)])


static func _solid_hull(solids: Array, pts: Array) -> void:
	var h := ConvexPolygonShape3D.new()
	h.points = PackedVector3Array(pts)
	solids.append([h, Transform3D.IDENTITY])


# ---------- the pieces ----------

const WHITE := Color(0.93, 0.91, 0.88)

static func _landing(k: Dictionary, solids: Array, hatch: bool) -> void:
	var m := _s(k, "marble")
	var g := _s(k, "steel")
	var h: float = SIZES["sr_landing"].x * 0.5
	var t: float = SIZES["sr_landing"].y
	var hole := HATCH + 0.24 if hatch else 0.0     # (the stripes lie between)
	for r: Array in ([[-h, h, -h, -hole], [-h, h, hole, h], [-h, -hole, -hole, hole], [hole, h, -hole, hole]] if hatch else [[-h, h, -h, h]]):
		_face(m, [Vector3(r[0], t, r[2]), Vector3(r[1], t, r[2]), Vector3(r[1], t, r[3]), Vector3(r[0], t, r[3])], Vector3.UP, WHITE)
	# its edge, from the top down: a lip, a gold line, a hollow, the slab's underside
	var line := [[h, t], [h, t - 0.11], [h - 0.05, t - 0.13], [h - 0.05, t - 0.20], [h - 0.02, t - 0.22], [h - 0.10, 0.10], [h - 0.42, 0.0]]
	for l in line.size() - 1:
		var a: Array = line[l]
		var b: Array = line[l + 1]
		for q in 4:
			var turn := Basis(Vector3.UP, TAU * q / 4.0)
			_face(g if l == 2 else m, [turn * Vector3(-a[0], a[1], a[0]), turn * Vector3(a[0], a[1], a[0]), turn * Vector3(b[0], b[1], b[0]), turn * Vector3(-b[0], b[1], b[0])],
					turn * Vector3(0, b[0] - a[0], a[1] - b[1]), GOLD if l == 2 else WHITE)
	var low: float = h - 0.42
	for r: Array in ([[-low, low, -low, -HATCH], [-low, low, HATCH, low], [-low, -HATCH, -HATCH, HATCH], [HATCH, low, -HATCH, HATCH]] if hatch else [[-low, low, -low, low]]):
		_face(m, [Vector3(r[0], 0, r[2]), Vector3(r[1], 0, r[2]), Vector3(r[1], 0, r[3]), Vector3(r[0], 0, r[3])], Vector3.DOWN, WHITE.darkened(0.06))
	for q in 4:   # (a coffer: two gilded lines round its underside)
		var turn := Basis(Vector3.UP, TAU * q / 4.0)
		for o: float in [low - 0.35, low - 1.5]:
			_box(g, turn * Vector3(0, -0.012, o), Vector3(o * 2.0 + 0.10, 0.03, 0.10), GOLD, turn)
	if not hatch:
		_solid_box(solids, Vector3(0, t * 0.5, 0), Vector3(h * 2.0, t, h * 2.0))
		return
	var wd := _s(k, "wood")
	for q in 4:
		var turn := Basis(Vector3.UP, TAU * q / 4.0)
		_face(m, [turn * Vector3(-HATCH, t, HATCH), turn * Vector3(HATCH, t, HATCH), turn * Vector3(HATCH, 0, HATCH), turn * Vector3(-HATCH, 0, HATCH)], turn * Vector3(0, 0, -1), WHITE.darkened(0.2))
		var n := 11
		for i in n:   # (the stripes, slanted; cut straight at the corners)
			var x0 := lerpf(-HATCH, hole, float(i) / n)
			var x1 := lerpf(-HATCH, hole, float(i + 1) / n)
			var lean := 0.12
			_face(wd, [turn * Vector3(x0, t, HATCH), turn * Vector3(x1, t, HATCH), turn * Vector3(minf(x1 + lean, hole), t, hole), turn * Vector3(minf(x0 + lean * float(i > 0), hole), t, hole)],
					Vector3.UP, Color(0.90, 0.62, 0.10) if i % 2 == 0 else INK)
	for e: Array in [[0, -1, h * 2.0, h - HATCH], [0, 1, h * 2.0, h - HATCH], [-1, 0, h - HATCH, HATCH * 2.0], [1, 0, h - HATCH, HATCH * 2.0]]:
		_solid_box(solids, Vector3(e[0] * (h + HATCH) * 0.5, t * 0.5, e[1] * (h + HATCH) * 0.5), Vector3(e[2], t, e[3]))


static func _ramp(k: Dictionary, solids: Array) -> void:
	var wd := _s(k, "wood")
	var st := _s(k, "steel")
	var hx := RUN * 0.5
	var along := Vector3(RUN, RISE, 0).normalized()
	var up := Vector3(-along.y, along.x, 0)
	var turn := Basis(along, up, Vector3.BACK)
	var at := func(x: float, over: float, z: float) -> Vector3: return Vector3(x, (x + hx) / RUN * RISE, z) + Vector3.UP * over
	# five boards side by side, each of three lengths end to end
	for b in 5:
		var z := (b - 2) * 0.47
		for j in 3:
			var x0: float = -hx + RUN / 3.0 * j + 0.012
			var x1: float = -hx + RUN / 3.0 * (j + 1) - 0.012
			var tone := Color(0.72, 0.54, 0.34).lerp(Color(0.52, 0.38, 0.25), _h(b + 0.3, j + 0.7))
			var p := []
			for e: Array in [[x0, 0.0], [x1, 0.0], [x1, -0.07], [x0, -0.07]]:
				p.append(at.call(e[0], e[1], 0.0))
			var s := Vector3(0, 0, 0.228)
			var o := Vector3(0, 0, z)
			_face(wd, [p[0] + o - s, p[1] + o - s, p[1] + o + s, p[0] + o + s], up, tone)
			_face(wd, [p[3] + o - s, p[2] + o - s, p[2] + o + s, p[3] + o + s], -up, tone.darkened(0.35))
			for sg: float in [-1.0, 1.0]:
				_face(wd, [p[0] + o + s * sg, p[1] + o + s * sg, p[2] + o + s * sg, p[3] + o + s * sg], Vector3(0, 0, sg), tone.darkened(0.2))
			_face(wd, [p[0] + o - s, p[0] + o + s, p[3] + o + s, p[3] + o - s], -along, tone.darkened(0.1))
			_face(wd, [p[1] + o - s, p[1] + o + s, p[2] + o + s, p[2] + o - s], along, tone.darkened(0.1))
	for i in 27:   # (a batten every half metre, for the feet)
		_box(wd, at.call(-hx + 0.5 + i * 0.5, 0.008, 0.0), Vector3(0.05, 0.022, 2.2), Color(0.45, 0.33, 0.22), turn)
	for sg: float in [-1.0, 1.0]:
		var z := sg * RAIL_Z
		_tube(st, at.call(-hx, -0.13, sg * 0.95), at.call(hx, -0.13, sg * 0.95), 0.05, STEEL.darkened(0.15))
		for over: float in [0.52, 1.02]:
			_tube(st, at.call(-hx, over, z), at.call(hx, over, z), 0.026, STEEL)
			_solid_box(solids, at.call(0.0, over, z), Vector3(Vector2(RUN, RISE).length(), 0.05, 0.05), turn)
		for i in 8:
			var x := -hx + 0.1 + (RUN - 0.2) / 7.0 * i
			_tube(st, at.call(x, -0.18, z), at.call(x, 1.06, z), 0.028, STEEL)
			_solid_box(solids, at.call(x, 0.44, z), Vector3(0.05, 1.24, 0.05))
			for over: float in [0.52, 1.02]:
				_box(st, at.call(x, over, z), Vector3(0.085, 0.085, 0.085), COUPLER, turn)
	for i in 8:
		var x := -hx + 0.1 + (RUN - 0.2) / 7.0 * i
		_tube(st, at.call(x, -0.13 - 0.07, -1.22), at.call(x, -0.13 - 0.07, 1.22), 0.026, STEEL.darkened(0.1))
	var hull := []
	for x: float in [-hx, hx]:
		for z: float in [-HALF, HALF]:
			hull.append_array([at.call(x, 0.01 if x > 0.0 else 0.0, z), at.call(x, -0.16, z)])
		hull.append(Vector3(hx + 0.12, RISE - 0.03, x / hx * HALF))   # (a lip over the joint at its top: a flat-footed workbench caught on it, both being level)
	_solid_hull(solids, hull)


static func _flight(k: Dictionary, solids: Array, look: int) -> void:
	var m := _s(k, "marble")
	var g := _s(k, "steel")
	var deep: float = SIZES["sr_flight"].y - 0.4      # (the lowest tread's top)
	for i in 3:
		var x0 := -1.2 + 0.8 * i
		var x1 := x0 + 0.8
		var y := deep + 0.2 * i
		# how far each tread still reaches to its two sides
		var l := 1.08 - (0.34 * _h(i + 1.0, look + 0.2) if look != 1 else 0.05 * _h(i, 3.0))
		var r := 1.08 - (0.34 * _h(i + 4.0, look + 0.6) if look != 0 else 0.05 * _h(i, 5.0))
		var l1 := l - 0.10 * _h(i, look + 9.0)
		var r1 := r - 0.10 * _h(i, look + 8.0)
		var top := [Vector3(x0, y, -l), Vector3(x1, y, -l1), Vector3(x1, y, r1), Vector3(x0, y, r)]
		_face(m, top, Vector3.UP, WHITE)
		var mid := Vector3((x0 + x1) * 0.5, 0, 0)
		var low := []
		for c: Vector3 in top:   # (going in below, more so toward the middle of the whole: torn off)
			low.append(Vector3(lerpf(c.x, mid.x, 0.10), y - 0.42 - 0.10 * _h(c.x * 3.0, c.z + look), c.z * 0.80))
		for q in 4:
			var a: Vector3 = top[q]
			var b: Vector3 = top[(q + 1) % 4]
			var n := (b - a).cross(Vector3.UP)
			n = n if n.dot((a + b) * 0.5 - mid - Vector3.UP * y) > 0.0 else -n
			_face(m, [a, b, low[(q + 1) % 4], low[q]], n.normalized() + Vector3.DOWN * 0.3, WHITE.darkened(0.04 + 0.10 * _h(q, i)))
		# its broken underside comes to a point
		var tip := Vector3(mid.x * 0.55, 0.05 + 0.28 * absf(i - 1.0) + 0.1 * _h(i, look), 0.25 * (_h(i + 2.0, look) - 0.5))
		for q in 4:
			var a: Vector3 = low[q]
			var b: Vector3 = low[(q + 1) % 4]
			var n := (b - a).cross(tip - a)
			_face(m, [a, b, tip], n if n.dot((a + b) * 0.5 - mid - Vector3.UP * (y - 0.2)) > 0.0 else -n, WHITE.darkened(0.16 + 0.10 * _h(q + 5.0, i)))
		# a gold line let into the front of every tread
		_box(g, Vector3(x0 - 0.004, y - 0.05, (r - l) * 0.5), Vector3(0.02, 0.035, (l + r) * 0.92), GOLD)
		var pts := top.duplicate()
		pts.append_array(low)
		_solid_hull(solids, pts)
	_solid_hull(solids, [Vector3(-0.8, deep - 0.4, -0.7), Vector3(0.8, deep - 0.1, -0.7), Vector3(0.8, deep - 0.1, 0.7), Vector3(-0.8, deep - 0.4, 0.7), Vector3(0, 0.1, 0)])


static func _scaffold(k: Dictionary, solids: Array) -> void:
	var st := _s(k, "steel")
	var tall: float = SIZES["sr_scaffold"].y
	for x: float in [-1.5, 1.5]:
		for z: float in [-0.75, 0.75]:
			_tube(st, Vector3(x, 0, z), Vector3(x, tall, z), 0.032, STEEL)
			_solid_box(solids, Vector3(x, tall * 0.5, z), Vector3(0.06, tall, 0.06))
	for i in 4:
		var y := 1.2 + 2.5 * i
		for z: float in [-0.75, 0.75]:
			_tube(st, Vector3(-1.55, y, z * 1.07), Vector3(1.55, y, z * 1.07), 0.026, STEEL.darkened(0.08), 6)
			var a := -1.5 if i % 2 == 0 else 1.5
			if i < 3:
				_tube(st, Vector3(a, y + 0.1, z * 1.13), Vector3(-a, y + 2.4, z * 1.13), 0.024, STEEL.darkened(0.2), 6)
			for x: float in [-1.5, 1.5]:
				_box(st, Vector3(x, y, z * 1.035), Vector3(0.10, 0.10, 0.12), COUPLER)
		for x: float in [-1.5, 1.5]:
			_tube(st, Vector3(x * 1.035, y + 0.09, -0.8), Vector3(x * 1.035, y + 0.09, 0.8), 0.026, STEEL.darkened(0.08), 6)


static func _sign(k: Dictionary, solids: Array, look: int) -> void:
	var wd := _s(k, "wood")
	var st := _s(k, "steel")
	for x: float in [-1.15, 1.15]:
		_box(wd, Vector3(x, 1.0, 0), Vector3(0.10, 2.0, 0.10), Color(0.58, 0.43, 0.28))
		_box(wd, Vector3(x, 0.045, 0), Vector3(0.14, 0.09, 0.5), Color(0.48, 0.35, 0.23))
		_solid_box(solids, Vector3(x, 1.0, 0), Vector3(0.10, 2.0, 0.10))
	_box(st, Vector3(0, 1.34, 0.085), Vector3(2.7, 1.06, 0.05), GOLD.darkened(0.1))
	_box(wd, Vector3(0, 1.34, 0.115), Vector3(2.58, 0.94, 0.03), Color(0.95, 0.93, 0.87))
	_solid_box(solids, Vector3(0, 1.34, 0.095), Vector3(2.7, 1.06, 0.08))
	for i in 12:   # (a striped foot to the board)
		_face(wd, [Vector3(-1.26 + 0.21 * i, 0.90, 0.1315), Vector3(-1.05 + 0.21 * i, 0.90, 0.1315), Vector3(-1.05 + 0.21 * i, 1.00, 0.1315), Vector3(-1.26 + 0.21 * i, 1.00, 0.1315)],
				Vector3.BACK, Color(0.90, 0.62, 0.10) if i % 2 == 0 else INK)
	var Letters: GDScript = load("res://scripts/halo_works_things.gd")
	for row in 2:
		var pts: PackedVector2Array = Letters._letters(WORDS[look][row], [0.20, 0.155][row], 2.36)
		for i in range(0, pts.size(), 3):
			var p := []
			for q in 3:
				p.append(Vector3(pts[i + q].x, [1.50, 1.18][row] + pts[i + q].y, 0.1325))
			_face(wd, p, Vector3.BACK, [INK, Color(0.70, 0.13, 0.08)][row])


# ---------- surfaces ----------

# White marble: soft grey veins, laid in slabs of 1.5 m where it faces up. Places are the world's, so no two landings have the same veins.
const MARBLE := """
shader_type spatial;
varying vec3 w;
varying vec3 own;
varying vec3 wn;
float h3(vec3 p) {
	uvec3 u = uvec3(ivec3(p) + ivec3(4096));
	uint h = u.x * 374761393u + u.y * 668265263u + u.z * 2147483647u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}
float soft(vec3 p) {
	vec3 i = floor(p);
	vec3 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	own = VERTEX;
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}
void fragment() {
	vec3 p = w;
	vec2 slab = floor(own.xz / 1.5 + 0.5);
	float top = step(0.9, wn.y);
	p += top * vec3(h3(vec3(slab, 3.0)), h3(vec3(slab, 7.0)), 0.0) * 9.0;
	float bend = soft(p * 0.9) + 0.5 * soft(p * 2.3);
	float vein = 1.0 - abs(2.0 * fract((p.x + p.z * 0.6 + p.y * 0.8) * 0.33 + bend * 0.9) - 1.0);
	float thin = pow(vein, 9.0) * smoothstep(0.35, 0.8, soft(p * 0.6 + 11.0));
	float cloudy = soft(p * 1.4 + 5.0);
	vec3 col = COLOR.rgb * mix(vec3(0.93, 0.93, 0.96), vec3(1.0, 0.985, 0.95), cloudy);
	col = mix(col, vec3(0.58, 0.58, 0.64), thin * 0.55);
	col *= 1.0 - top * 0.05 * h3(vec3(slab, 1.0));
	vec2 e = abs(fract(own.xz / 1.5) - 0.5) * 1.5;      // (m from the nearest joint)
	float wide = max(fwidth(own.x) + fwidth(own.z), 0.0001);
	float joint = (1.0 - smoothstep(0.006, 0.006 + wide, min(e.x, e.y))) * clamp(0.016 / wide, 0.0, 1.0) * top;
	ALBEDO = pow(mix(col, vec3(0.50, 0.46, 0.42), joint * 0.45), vec3(2.2));
	EMISSION = ALBEDO * vec3(0.30, 0.29, 0.33) * smoothstep(0.1, -0.7, wn.y);   // (light from below: one sees these from underneath most of the time)
	ROUGHNESS = mix(0.28, 0.45, cloudy) + 0.3 * joint;
}
"""


static func material(b: String) -> Material:
	_guard.lock()
	if not _mats.has(b):
		if b == "marble":
			var m := ShaderMaterial.new()
			m.shader = load("res://scripts/shader_ahead.gd").of(MARBLE)
			_mats[b] = m
		else:
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.roughness = 0.38 if b == "steel" else 0.85
			m.metallic = 0.55 if b == "steel" else 0.0
			_mats[b] = m
	var out: Material = _mats[b]
	_guard.unlock()
	return out
