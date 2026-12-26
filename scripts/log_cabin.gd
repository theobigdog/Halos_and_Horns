# Stackable cabin logs (a map builder's Creative notes, Dec 10: "Add lumber that is stackable, like you would use to
# build a log cabin... Give several wood type options"), and a sandbox framed with them (her picture was a log sandbox).
# Map pieces of type "building" (placed, turned and moved in Creative like the playground pieces):
#   cabin_log_1 .. cabin_log_6   a round, peeled log with a saddle notch cut into its underside near each end. The
#                                number is the span between the two notches in metres (1, 2, 3, 4, 6); each end runs
#                                OVERHANG (0.35 m) past its notch, so a log is span + 0.7 m long.
#   sandbox                      a 2 m sandbox: four walls of cabin_log_2, two courses each, the first buried half
#                                its depth, filled with sand (heaped, with a dug hole and a little hill)
# "look" (0..7) is the wood (WOODS): pine, oak, cedar, birch with its bark on, weathered grey, dark stained, rustic
# pine with its bark on, charred. Not scalable (stretching one would stretch its notches off the grid).
#
# HOW THEY STACK (the numbers Creative's snapping needs). Every log is D = 0.30 m across; its origin is the middle of
# its underside (the bottom of the round, not the notch), its length along its own x, the notches' middles at
# x = -span/2 and +span/2, each notch half the log deep (the top half of a crossing log fits it exactly).
#   - Logs in one wall: one course above the next is PITCH = 0.30 m (they touch along a line, like the real thing).
#   - A log turned a quarter turn and laid across another, its notch over the one below: CROSS = 0.15 m higher.
#   - So a log cabin's corner goes 0, 0.15, 0.30, 0.45 ... (the walls along x on the even steps, along z on the odd),
#     with the crossing walls' centre lines span apart: on a 0.5 m grid every length meets every other one.
# Collision is one box per log (the log's length by D by D, from its origin up): standing on a log you stand on
# its top, and the boxes of crossing logs overlap at the corners (static: no harm).
#
# The mesh is built once per span and shared by every look (the look is only the material: one shader, one material
# per wood, no instance uniforms). Normals are written, not generated, so a notch's edge is crisp: the notch floor is
# exactly the top of the crossing log (a cylinder of the same radius across it), its edges the saddle curve where the
# two cylinders meet. COLOR.r says which surface a vertex is on: 0 the log's side, 0.5 inside a notch, 1 a sawn end.
# The shader works in the log's own space (axis along x at y = R): grain along it, knots, drying checks, end grain
# rings round the pith; each log's knots and checks are seeded from where it stands (MODEL_MATRIX), so a stack of
# the same log doesn't repeat. Colours are written as seen and turned linear once at the end.
extends RefCounted

const SandboxProps = preload("res://scripts/sandbox_props.gd")
const Finish = preload("res://scripts/finish_switches.gd")   # (the wood: Dec 23)

const D := 0.30
const R := 0.15
const PITCH := 0.30       # one course to the next in the same wall
const CROSS := 0.15       # a log laid across another sits this much higher
const OVERHANG := 0.35    # a notch's middle to the log's end
const CHAMFER := 0.008    # the eased arris round a sawn end
const SIDES := 24         # round the log (a multiple of 4: columns land on the notch's corners). 1.2 mm off the curve
const NOTCH_STEPS := 12   # along a notch's floor (half a turn of the crossing log at the bottom)

const KINDS := {
	"cabin_log_1": "Cabin log (1 m between notches)",
	"cabin_log_2": "Cabin log (2 m between notches)",
	"cabin_log_3": "Cabin log (3 m between notches)",
	"cabin_log_4": "Cabin log (4 m between notches)",
	"cabin_log_6": "Cabin log (6 m between notches)",
	"sandbox": "Sandbox (log frame, sand)",
}
const SPANS := {"cabin_log_1": 1.0, "cabin_log_2": 2.0, "cabin_log_3": 3.0, "cabin_log_4": 4.0, "cabin_log_6": 6.0}
const WOODS := ["Pine (peeled)", "Oak", "Cedar", "Birch (bark on)", "Weathered grey", "Dark stained", "Rustic pine (bark on)", "Charred"]

# The sandbox: walls 2 m apart (cabin_log_2), courses from the bottom: [along x?, height of the log's origin].
const BOX_SPAN := 2.0
const BOX_COURSES := [[true, -0.15], [false, 0.0], [true, 0.15], [false, 0.30]]
const SAND_Y := 0.27      # the sand's mean level (the fill's collision top)
const SAND_HALF := 0.94   # the sand mesh runs this far out (under the logs' inner faces at 0.85)

# Each wood: [side, cut wood, latewood ring, heartwood, knot, heartwood amount, rings across the radius, bark kind
# (0 peeled, 1 birch, 2 pine bark, 3 charred), weathering, roughness of the side, of the cut wood]. Colours as seen.
const WOOD := [
	[Color(0.86, 0.68, 0.44), Color(0.93, 0.8, 0.58), Color(0.74, 0.52, 0.3), Color(0.84, 0.6, 0.36), Color(0.42, 0.25, 0.12), 0.35, 14.0, 0, 0.0, 0.74, 0.86],
	[Color(0.64, 0.48, 0.31), Color(0.76, 0.6, 0.41), Color(0.52, 0.36, 0.21), Color(0.6, 0.42, 0.25), Color(0.3, 0.19, 0.1), 0.55, 22.0, 0, 0.0, 0.72, 0.86],
	[Color(0.76, 0.47, 0.32), Color(0.9, 0.76, 0.58), Color(0.58, 0.29, 0.17), Color(0.74, 0.41, 0.26), Color(0.34, 0.15, 0.08), 0.6, 16.0, 0, 0.0, 0.72, 0.86],
	[Color(0.9, 0.88, 0.83), Color(0.93, 0.86, 0.71), Color(0.8, 0.68, 0.5), Color(0.86, 0.75, 0.58), Color(0.36, 0.26, 0.17), 0.2, 12.0, 1, 0.0, 0.66, 0.86],
	[Color(0.6, 0.59, 0.55), Color(0.64, 0.6, 0.54), Color(0.45, 0.42, 0.38), Color(0.6, 0.56, 0.5), Color(0.24, 0.22, 0.2), 0.2, 14.0, 0, 1.0, 0.9, 0.9],
	[Color(0.31, 0.19, 0.11), Color(0.3, 0.18, 0.1), Color(0.17, 0.1, 0.05), Color(0.24, 0.13, 0.07), Color(0.1, 0.06, 0.03), 0.4, 14.0, 0, 0.0, 0.56, 0.7],
	[Color(0.42, 0.31, 0.21), Color(0.93, 0.8, 0.58), Color(0.74, 0.52, 0.3), Color(0.84, 0.6, 0.36), Color(0.42, 0.25, 0.12), 0.35, 14.0, 2, 0.0, 0.93, 0.86],
	[Color(0.075, 0.068, 0.062), Color(0.26, 0.15, 0.085), Color(0.12, 0.07, 0.04), Color(0.2, 0.11, 0.06), Color(0.03, 0.03, 0.03), 0.3, 14.0, 3, 0.0, 0.84, 0.86],
]

static var _meshes := {}
static var _mats := {}
static var _shader: Shader
static var _sand_mesh: ArrayMesh


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String, _look := 0) -> Vector3:
	if kind == "sandbox":
		return Vector3(BOX_SPAN + 2.0 * OVERHANG, float(BOX_COURSES[BOX_COURSES.size() - 1][1]) + D, BOX_SPAN + 2.0 * OVERHANG)   # (the top course's top: 0.6)
	return Vector3(float(SPANS.get(kind, 2.0)) + 2.0 * OVERHANG, D, D)


static func looks(_kind: String) -> Array:
	return WOODS


# Where a log's notches are (along its own x).
static func notches(kind: String) -> Array:
	var s: float = SPANS.get(kind, 2.0)
	return [-s * 0.5, s * 0.5]


static func make(kind: String, look := 0) -> Node3D:
	if not KINDS.has(kind):
		kind = "cabin_log_2"
	look = clampi(look, 0, WOODS.size() - 1)
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	if kind == "sandbox":
		var m := log_mesh(BOX_SPAN)
		var n := 0
		for c: Array in BOX_COURSES:
			for side: float in [-1.0, 1.0]:
				var xf: Transform3D
				if c[0]:
					xf = Transform3D(Basis(), Vector3(0.0, c[1], side * BOX_SPAN * 0.5))
				else:
					xf = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(side * BOX_SPAN * 0.5, c[1], 0.0))
				var mi := MeshInstance3D.new()
				mi.name = "Log%d" % n
				n += 1
				mi.mesh = m
				mi.material_override = material(look)
				mi.transform = xf
				root.add_child(mi)
				_log_box(body, xf, BOX_SPAN)
		var sand := MeshInstance3D.new()
		sand.name = "Sand"
		sand.mesh = sand_mesh()
		sand.material_override = SandboxProps.material("sand")
		root.add_child(sand)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.0 * (BOX_SPAN * 0.5 - R), SAND_Y, 2.0 * (BOX_SPAN * 0.5 - R))
		cs.shape = bs
		cs.position = Vector3(0.0, SAND_Y * 0.5, 0.0)
		body.add_child(cs)
	else:
		var span: float = SPANS[kind]
		var mi := MeshInstance3D.new()
		mi.name = "Log"
		mi.mesh = log_mesh(span)
		mi.material_override = material(look)
		root.add_child(mi)
		_log_box(body, Transform3D.IDENTITY, span)
	root.add_child(body)
	return root


static func _log_box(body: StaticBody3D, xf: Transform3D, span: float) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(span + 2.0 * OVERHANG, D, D)
	cs.shape = bs
	cs.transform = xf * Transform3D(Basis(), Vector3(0.0, R, 0.0))
	body.add_child(cs)


# ---------------------------------------------------------------- the log

# One log: its axis along x at y = R, its underside at y = 0, notches cut up into the underside at x = +-span/2.
static func log_mesh(span: float) -> ArrayMesh:
	var key := snappedf(span, 0.001)
	if _meshes.has(key):
		return _meshes[key]
	var half := span * 0.5 + OVERHANG
	var cols := []   # per column round the log: [[position, normal, part], ...] along its length, the same count each
	for j in SIDES + 1:
		var a := TAU * float(j % SIDES) / SIDES   # (0 = straight down; +90 degrees = +z)
		var y := R - R * cos(a)
		var z := R * sin(a)
		var radial := Vector3(0.0, -cos(a), sin(a))
		var col := []
		# the sawn end's eased arris, then the side
		col.append([Vector3(-half, R + (y - R) * (1.0 - CHAMFER / R), z * (1.0 - CHAMFER / R)), (radial - Vector3.RIGHT).normalized(), 0.0])
		col.append([Vector3(-half + CHAMFER, y, z), radial, 0.0])
		for xn: float in [-span * 0.5, span * 0.5]:
			var dx := sqrt(maxf(R * R - y * y, 0.0)) if y < R else 0.0   # (how far either side of its middle the notch reaches here)
			col.append([Vector3(xn - dx, y, z), radial, 0.0])
			for k in NOTCH_STEPS + 1:
				var t := PI * float(k) / NOTCH_STEPS
				var x := xn - dx * cos(t)
				var yc := sqrt(maxf(R * R - (x - xn) * (x - xn), 0.0))
				if dx <= 0.0:
					yc = y
				var nn := Vector3(xn - x, -yc, 0.0).normalized() if dx > 0.0 else Vector3.DOWN
				col.append([Vector3(x, yc, z), nn, 0.5])
			col.append([Vector3(xn + dx, y, z), radial, 0.0])
		col.append([Vector3(half - CHAMFER, y, z), radial, 0.0])
		col.append([Vector3(half, R + (y - R) * (1.0 - CHAMFER / R), z * (1.0 - CHAMFER / R)), (radial + Vector3.RIGHT).normalized(), 0.0])
		cols.append(col)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in SIDES:
		var c0: Array = cols[j]
		var c1: Array = cols[j + 1]
		for k in c0.size() - 1:
			var a0: Array = c0[k]
			var a1: Array = c0[k + 1]
			var b0: Array = c1[k]
			var b1: Array = c1[k + 1]
			if (a0[0] as Vector3).is_equal_approx(a1[0]) and (b0[0] as Vector3).is_equal_approx(b1[0]):
				continue   # (the zero-width step between a notch's edge and its floor: a crease, not a face)
			_tri(st, a0, b0, b1)
			_tri(st, a0, b1, a1)
	# the sawn ends
	for e: float in [-1.0, 1.0]:
		var c := Vector3(e * half, R, 0.0)
		for j in SIDES:
			var p0: Vector3 = cols[j][0 if e < 0.0 else cols[j].size() - 1][0]
			var p1: Vector3 = cols[j + 1][0 if e < 0.0 else cols[j + 1].size() - 1][0]
			var n := Vector3(e, 0.0, 0.0)
			_tri(st, [c, n, 1.0], [p0, n, 1.0], [p1, n, 1.0])
	var m := st.commit()
	_meshes[key] = m
	return m


# A triangle facing the way its corners' normals do (Godot's front faces wind clockwise seen from the front).
static func _tri(st: SurfaceTool, a: Array, b: Array, c: Array) -> void:
	var pa: Vector3 = a[0]
	var pb: Vector3 = b[0]
	var pc: Vector3 = c[0]
	var cr := (pb - pa).cross(pc - pa)
	if cr.length_squared() < 1e-14:
		return
	if cr.dot((a[1] as Vector3) + b[1] + c[1]) > 0.0:
		var t := b
		b = c
		c = t
	for v: Array in [a, b, c]:
		st.set_color(Color(float(v[2]), 0.0, 0.0, 1.0))
		st.set_normal(v[1])
		st.add_vertex(v[0])


# ---------------------------------------------------------------- the sand in the sandbox

# Its height at (x, z): a little uneven, a heap by one corner, a dug hole by another, banked up against the walls.
static func sand_height(x: float, z: float) -> float:
	var h := SAND_Y
	h += 0.012 * sin(x * 7.1 + 0.4) * sin(z * 6.3 + 1.1) + 0.008 * sin(x * 13.0 - z * 11.0)
	h += 0.1 * exp(-(pow(x - 0.36, 2.0) + pow(z + 0.3, 2.0)) / 0.06)      # (a heap someone made)
	var dh := sqrt(pow(x + 0.4, 2.0) + pow(z - 0.36, 2.0))
	h -= 0.08 * exp(-dh * dh / 0.018)                                       # (and the hole they dug it from)
	var edge := maxf(absf(x), absf(z))
	h += 0.035 * smoothstep(0.62, 0.86, edge)                               # (banked against the logs)
	return h


static func sand_mesh() -> ArrayMesh:
	if _sand_mesh != null:
		return _sand_mesh
	var n := 28
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pt := func(i: int, k: int) -> Vector3:
		var x := -SAND_HALF + 2.0 * SAND_HALF * i / n
		var z := -SAND_HALF + 2.0 * SAND_HALF * k / n
		return Vector3(x, sand_height(x, z), z)
	var nrm := func(p: Vector3) -> Vector3:
		var e := 0.01
		return Vector3(sand_height(p.x - e, p.z) - sand_height(p.x + e, p.z), 2.0 * e, sand_height(p.x, p.z - e) - sand_height(p.x, p.z + e)).normalized()
	var col := Color(0.88, 0.77, 0.55)
	for i in n:
		for k in n:
			var q := [pt.call(i, k), pt.call(i + 1, k), pt.call(i + 1, k + 1), pt.call(i, k + 1)]
			for tri in [[0, 1, 2], [0, 2, 3]]:   # (clockwise seen from above: Godot's front)
				for v: int in tri:
					var p: Vector3 = q[v]
					st.set_color(col)
					st.set_normal(nrm.call(p))
					st.add_vertex(p)
	# skirts down to the ground and a floor, so the fill is closed (it hides inside the logs)
	var down := 0.0
	for side in 4:
		for i in n:
			var p0: Vector3
			var p1: Vector3
			var out: Vector3
			match side:
				0:
					p0 = pt.call(i, 0)
					p1 = pt.call(i + 1, 0)
					out = Vector3.FORWARD
				1:
					p0 = pt.call(n, i)
					p1 = pt.call(n, i + 1)
					out = Vector3.RIGHT
				2:
					p0 = pt.call(i, n)
					p1 = pt.call(i + 1, n)
					out = Vector3.BACK
				_:
					p0 = pt.call(0, i)
					p1 = pt.call(0, i + 1)
					out = Vector3.LEFT
			var b0 := Vector3(p0.x, down, p0.z)
			var b1 := Vector3(p1.x, down, p1.z)
			_tri(st, [p0, out, 0.0], [p1, out, 0.0], [b1, out, 0.0])
			_tri(st, [p0, out, 0.0], [b1, out, 0.0], [b0, out, 0.0])
	var c := [Vector3(-SAND_HALF, down, -SAND_HALF), Vector3(SAND_HALF, down, -SAND_HALF), Vector3(SAND_HALF, down, SAND_HALF), Vector3(-SAND_HALF, down, SAND_HALF)]
	_tri(st, [c[0], Vector3.DOWN, 0.0], [c[1], Vector3.DOWN, 0.0], [c[2], Vector3.DOWN, 0.0])
	_tri(st, [c[0], Vector3.DOWN, 0.0], [c[2], Vector3.DOWN, 0.0], [c[3], Vector3.DOWN, 0.0])
	_sand_mesh = st.commit()
	return _sand_mesh


# ---------------------------------------------------------------- the wood

static func material(look: int) -> ShaderMaterial:
	look = clampi(look, 0, WOOD.size() - 1)
	if _mats.has(look):
		return _mats[look]
	if _shader == null:
		_shader = load("res://scripts/shader_ahead.gd").of(Finish.log_shader())
	var w: Array = WOOD[look]
	var sm := ShaderMaterial.new()
	sm.shader = _shader
	var names := ["side_col", "cut_col", "ring_col", "heart_col", "knot_col"]
	for i in names.size():
		var c: Color = w[i]
		sm.set_shader_parameter(names[i], Vector3(c.r, c.g, c.b))   # (as seen: the shader turns them linear)
	sm.set_shader_parameter("heart_amt", w[5])
	sm.set_shader_parameter("rings", w[6])
	sm.set_shader_parameter("bark", w[7])
	sm.set_shader_parameter("weather", w[8])
	sm.set_shader_parameter("rough_side", w[9])
	sm.set_shader_parameter("rough_cut", w[10])
	sm.set_shader_parameter("left", Finish.BARK_LEFT[look])
	_mats[look] = sm
	return sm
