# Gates for the privacy fence (Dec 23): the fence's own five styles in its own five woods, hung between two posts a gate's
# width apart. Models, so Creative lists them with the fences and their "style" is the fence's (style * WOODS.size() + wood).
#
#   yard/privacy_gate_shut   shut, latched and bolted: a shut wall
#   yard/privacy_gate_open   standing open: you walk through it
#   yard/privacy_gate_push   shut till somebody pushes against it: it swings away from them and comes back (swing_gate.gd)
#
# The leaf is a bay of the fence (privacy_fence.gd _bay) in a frame, LIFT off the ground, with two rails and a diagonal brace
# behind it. The nice side is +z, as the fence's. The first two hang by strap hinges on pins behind the leaf and swing to -z; the
# third turns on a round heel pole between a foot socket and a sprung top bracket, so it can go either way and never meets a post.
# Its posts stand on the ends of the run, as a fence's do, and are a little bigger than the fence's: where a gate and a fence
# meet, the fence's post is inside the gate's and never flickers against it (and one gate's inside the next one's).
extends RefCounted

const RM = preload("res://scripts/refined_models.gd")
const Fence = preload("res://scripts/privacy_fence.gd")
const Tent = preload("res://scripts/finish_tent.gd")
const FS = preload("res://scripts/fine_shaders.gd")
const SwingGate = preload("res://scripts/swing_gate.gd")

const SHUT := "yard/privacy_gate_shut"
const OPEN := "yard/privacy_gate_open"
const PUSH := "yard/privacy_gate_push"
const BUILDERS := {SHUT: "_gate", OPEN: "_gate", PUSH: "_gate"}

# (first guesses, all of them; metres)
const WIDE := 1.5             # from post to post, middles
const TALL := 2.0
const TOP := 1.85             # of the leaf: the fence's panels' (Fence.plan)
const LIFT := 0.05            # the leaf off the ground
const POSTS := [Vector3(1.06, 1.0008, 1.06), Vector3(1.12, 1.0014, 1.12)]   # how much bigger than the fence's: at -x, at +x
const EDGE := 0.672           # the leaf's edges, from the middle
const STILE := 0.062
const DEEP := 0.058           # half the frame's thickness
const PIN := Vector2(-0.678, -0.071)   # the hinge pins (x, z)
const OPEN_TURN := 1.71       # radians: how far the open one stands open
const HEEL := 0.058           # the push gate's pole, half
const PIVOT := -0.6155        # ...and where it stands


static func styles() -> Array:
	return Fence.styles()


# (Creative's chooser, editor.gd _style_parts)
static func parts_of() -> Array:
	var p := Fence.parts_of()
	return [["Gate", p[0][1]], p[1]]


static func _gate(root: Node3D, id: String) -> void:
	root.set_meta("stood", true)   # (its posts stand on the line of the fence, whatever sticks out: refined_models.gd _stand)
	var style := clampi(RM.style, 0, Fence.STYLES.size() * Fence.WOODS.size() - 1)
	var look := style / Fence.WOODS.size()
	var made: Array = RM._cached("gate_%s_%d" % [id, look], _draw.bind(id, look))
	var wood := material(style)
	var iron := iron_material()
	_hang(root, "Frame", made[0], wood)
	_hang(root, "Iron", made[1], iron)
	for sx: int in 2:
		var h := Fence.POST * float(POSTS[sx].x)
		_box(root, Vector3((sx * 2 - 1) * WIDE * 0.5, TALL * 0.5 - 0.01, 0), Vector3(h, TALL * 0.5 - 0.01, h), Transform3D())
	if id != PUSH:
		_box(root, Vector3(0.0, (TOP + LIFT) * 0.5, 0.0), Vector3(EDGE, (TOP - LIFT) * 0.5, DEEP), _turned(id))
		return
	var gate := SwingGate.new()
	gate.name = "Gate"
	gate.set_meta("own_look", true)   # (a color or a look is for the leaf too: models.gd _is_extra)
	root.add_child(gate)
	var leaf := StaticBody3D.new()
	leaf.name = "Leaf"
	leaf.collision_layer = 1
	leaf.collision_mask = 0
	leaf.position = Vector3(PIVOT, 0, 0)
	leaf.add_to_group(SwingGate.LEAF)
	gate.add_child(leaf)
	_hang(leaf, "LeafWood", made[2], wood)
	_hang(leaf, "LeafIron", made[3], iron)
	var c := Vector3((EDGE - PIVOT - HEEL) * 0.5, (TOP + LIFT) * 0.5, 0.0)
	var h := Vector3((EDGE - PIVOT + HEEL) * 0.5, (TOP - LIFT) * 0.5, DEEP)
	var cs := CollisionShape3D.new()
	cs.name = "Box"
	cs.shape = RM._cached("gate_leaf_shape", func() -> Array:
		var b := BoxShape3D.new()
		b.size = h * 2.0
		return [b])[0]
	cs.position = c
	leaf.add_child(cs)
	gate.leaves.append([leaf, PI * 0.5, c, h])


static func _hang(on: Node3D, name: String, mesh: Mesh, mat: Material) -> void:
	var mi := RM._put(on, mesh, mat, false)
	mi.name = name
	mi.set_meta("clean", true)
	mi.set_meta("keep_far", true)   # (people stand behind it: perf.gd)


# (what is solid, never drawn)
static func _box(root: Node3D, c: Vector3, h: Vector3, at: Transform3D) -> void:
	var m := BoxMesh.new()
	m.size = h * 2.0
	var mi := RM._put(root, m, null, true, at * Transform3D(Basis(), c))
	mi.name = "Solid"
	mi.visible = false


# Where a fixed gate's leaf hangs, beside shut.
static func _turned(id: String) -> Transform3D:
	if id != OPEN:
		return Transform3D()
	var pin := Vector3(PIN.x, 0, PIN.y)
	return Transform3D(Basis(), pin) * Transform3D(Basis(Vector3.UP, OPEN_TURN), Vector3.ZERO) * Transform3D(Basis(), -pin)


# ---------------------------------------------------------------- meshes

# Boards and beams of the fence, put together in one mesh: what a MultiMesh gives each of them goes along in CUSTOM0.
class Bake:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var more := PackedFloat32Array()
	var idx := PackedInt32Array()

	func add(a: Array, xf: Transform3D, tone := Color.WHITE, own := Color(0, 0, 0, 0), high := false) -> void:
		var from := v.size()
		var nb := xf.basis.inverse().transposed()
		var av: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var an: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ac: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var u2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		for i in av.size():
			var at := xf * av[i]
			v.append(at)
			n.append((nb * an[i]).normalized())
			c.append(Color(ac[i].r * tone.r, ac[i].g * tone.g, ac[i].b * tone.b, ac[i].a))
			uv2.append(Vector2(at.y, u2[i].y) if high else u2[i])
			more.append_array(PackedFloat32Array([own.r, own.g, own.b, own.a]))
		uv.append_array(a[Mesh.ARRAY_TEX_UV])
		for i: int in a[Mesh.ARRAY_INDEX]:
			idx.append(from + i)

	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_CUSTOM0] = more
		a[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		return m


# Where the grain of a rod starts is drawn by lot: with a seed, every start of the game makes the same gate.
static func _maker(what: String, id: String, look: int) -> Tent.Make:
	var m := Tent.Make.new()
	m.rng.seed = hash("%s|%s|%d" % [what, id, look])
	return m


# [frame, its iron, leaf, its iron] (a fixed gate's leaf is in the first two).
static func _draw(id: String, look: int) -> Array:
	var push := id == PUSH
	var frame := Bake.new()
	var iron := _maker("iron", id, look)
	# the posts, and (fixed) a strip down each that the leaf shuts against
	var post := Fence._post_mesh(TALL, 1.0, 1.0, look == Fence.SLATS, 0.0).surface_get_arrays(0)
	for i: int in 2:
		var x := (i * 2 - 1) * WIDE * 0.5
		frame.add(post, Transform3D(Basis.from_scale(POSTS[i]), Vector3(x, 0, 0)), Color(0.93, 0.9, 0.87), Color(3.0 + 5.0 * i, 1.0, 0.0, 1.0))
		if not push:
			var strip := Fence._plate(0.05, 0.0, TOP + 0.012, 0.018, 0.003, 0.0).surface_get_arrays(0)
			frame.add(strip, Transform3D(Basis(), Vector3((i * 2 - 1) * 0.681, 0, 0.0755)), Color(0.97, 0.95, 0.93), Color(11.0 + 4.0 * i, 2.0, 0.0, 1.0))
	var leaf := Bake.new() if push else frame
	var fittings := _maker("fittings", id, look) if push else iron
	var y := _leaf(leaf, look, push, Transform3D(Basis(), Vector3(0.0, LIFT, 0.0)) if push else _turned(id) * Transform3D(Basis(), Vector3(-EDGE, LIFT, 0.0)))
	if push:
		_socket(iron)
		_pole_irons(fittings, y)
		return [frame.mesh(), iron.mesh(), leaf.mesh(), fittings.mesh()]
	_hinges(iron, y, _turned(id))
	_latch(iron, _turned(id))
	return [frame.mesh(), iron.mesh()]


# The leaf, from its heel (x = 0) to its latch edge. How high its two rails are, off its foot.
static func _leaf(out: Bake, look: int, push: bool, at: Transform3D) -> Array:
	var long := EDGE - PIVOT if push else EDGE * 2.0
	var p := Fence.plan(long, Fence.DEFAULT.y, Fence.DEFAULT.z, look * Fence.WOODS.size(), [])
	p.top = TOP - LIFT
	var b := Fence.Build.new()
	b.p = p
	b.rng = RandomNumberGenerator.new()
	b.rng.seed = hash("gate|%d" % look)
	b.beams = Fence.Faces.new()
	var half := long * 0.5
	var s0 := (0.04 if push else STILE) - half
	var s1 := half - STILE
	Fence._bay(b, s0, s1)
	# the frame: a stile at each edge (or the heel pole and one)
	var stile := Fence._plate.bind(STILE, 0.0, p.top + 0.006, DEEP * 2.0, 0.005, 0.012 if look == Fence.EARED else 0.0)
	for x: float in [half - STILE * 0.5] if push else [STILE * 0.5 - half, half - STILE * 0.5]:
		b.one("edge", stile, Transform3D(Basis(), Vector3(x, 0, 0)), b.tone().lerp(Color(0.95, 0.93, 0.9), 0.5), b.grain())
	# two rails and a brace behind, up from the foot at the hinges to the top at the latch
	var ys := [0.27, 1.53]
	var inner := -0.0095
	match look:
		Fence.EARED:
			ys = [Fence._rails(p)[0], Fence._rails(p)[2]]
			inner = -0.0185
		Fence.SHADOW:
			inner = -0.0337
		Fence.SLATS:
			inner = 0.004
		Fence.LATTICE:
			ys = [0.27, p.top - 0.42 - 0.235]
	if look != Fence.EARED:
		for y: float in ys:
			b.beam(Fence._section(y - 0.05, y + 0.05, -0.0565, inner, 0.004), s0 - Fence.BURY - 0.004, s1 + Fence.BURY + 0.004)   # (a little deeper in the stiles than the fence's own rails)
	var rail := 0.044 if look == Fence.EARED else 0.05
	var x0 := s0 - (0.0 if push else 0.015)
	var x1 := s1 + 0.015
	var lean := 0.7
	var hh := 0.0
	var y0 := 0.0
	var y1 := 0.0
	for i in 6:   # (how it leans depends on how tall it is cut, and that on how it leans)
		hh = 0.046 / cos(lean)
		y0 = float(ys[0]) + rail + hh - 0.004
		y1 = float(ys[1]) - rail - hh + 0.004
		lean = atan2(y1 - y0, x1 - x0)
	var mid := Vector2(x0 + x1, y0 + y1) * 0.5
	var shape := PackedVector2Array()
	for q: Vector2 in [Vector2(x0, y0 - hh), Vector2(x1, y1 - hh), Vector2(x1, y1 + hh), Vector2(x0, y0 + hh)]:
		shape.append((q - mid).rotated(-lean))
	var fs := Fence.Faces.new()
	fs.plate(shape, inner + 0.054, 0.004, true)
	var place := at * Transform3D(Basis(), Vector3(half, 0, 0))
	out.add(fs.mesh().surface_get_arrays(0), place * Transform3D(Basis(Vector3.BACK, lean), Vector3(mid.x, mid.y, (inner - 0.054) * 0.5)), b.tone(), b.grain(), true)
	for name: String in b.sets:
		var e: Array = b.sets[name]
		var a: Array = (e[0] as Mesh).surface_get_arrays(0)
		for i in (e[1] as Array).size():
			out.add(a, place * (e[1][i] as Transform3D), e[2][i], e[3][i])
	out.add(b.beams.mesh().surface_get_arrays(0), place)
	if push:   # the heel: a round pole the leaf turns on
		var pole := _maker("pole", PUSH, look)
		pole.turned([[0.0, 0.0], [HEEL - 0.004, 0.0], [HEEL - 0.004, 0.0], [HEEL, 0.004], [HEEL, 0.004], [HEEL, p.top], [HEEL, p.top], [HEEL - 0.004, p.top + 0.004], [HEEL - 0.004, p.top + 0.004], [0.0, p.top + 0.006]],
				Transform3D(), Color.WHITE, 20)
		for i in pole.v.size():
			pole.uv2[i] = Vector2(pole.v[i].y, 1.0 if absf(pole.n[i].y) > 0.8 else 0.0)
		out.add(pole.mesh().surface_get_arrays(0), at, Color(0.95, 0.92, 0.89), Color(21.0, 4.0, 0.0, 1.0))
	return ys


# ---- iron ----

# A flat piece of iron: an outline (x, y), once round, `thick`, its middle at z.
static func _flat(m: Tent.Make, shape: PackedVector2Array, z: float, thick: float, at: Transform3D, col := Color(0, 0, 0)) -> void:
	var fs := Fence.Faces.new()
	fs.plate(shape, thick, minf(0.0014, thick * 0.3), true)
	var from := m.v.size()
	for i in fs.v.size():
		m.put(at * (fs.v[i] + Vector3(0, 0, z)), (at.basis * fs.n[i]).normalized(), col, fs.uv[i])
	for i in fs.idx:
		m.idx.append(from + i)


# A strap from x0 to x1, round at its far end.
static func _strap(x0: float, x1: float, w0: float, w1: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(x0, w0), Vector2(x0, -w0)])
	for i in 7:
		var a := -PI * 0.5 + PI * i / 6.0
		out.append(Vector2(x1 - w1 + cos(a) * w1, sin(a) * w1))
	return out


static func _plate(w: float, h: float, r: float, c := Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	for e: Array in [[1, -1, -0.5], [1, 1, 0.0], [-1, 1, 0.5], [-1, -1, 1.0]]:
		for i in 4:
			var a := PI * (float(e[2]) + i / 6.0)
			out.append(c + Vector2(e[0] * (w * 0.5 - r) + cos(a) * r, e[1] * (h * 0.5 - r) + sin(a) * r))
	return out


# A round-headed bolt, standing out along `way`.
static func _bolt(m: Tent.Make, at: Vector3, way: Vector3, xf: Transform3D, r := 0.0085) -> void:
	var side := way.cross(Vector3.UP).normalized()
	m.turned([[r, -0.001], [r, 0.0012], [r * 0.8, r * 0.52], [r * 0.42, r * 0.78], [0.0, r * 0.86]], xf * Transform3D(Basis(side, way, side.cross(way)), at), Color(0, 0, 0), 10)


static func _bar(m: Tent.Make, c: Vector3, s: Vector3, xf: Transform3D, col := Color(0, 0, 0)) -> void:
	Tent._block(m, xf * c, s, xf.basis, col)


static func _rod(m: Tent.Make, x: float, z: float, y0: float, y1: float, r: float, xf: Transform3D, sides := 10) -> void:
	m.turned([[0.0, y0], [r * 0.8, y0], [r, y0 + r * 0.2], [r, y0 + r * 0.2], [r, y1 - r * 0.2], [r, y1 - r * 0.2], [r * 0.8, y1], [0.0, y1]], xf * Transform3D(Basis(), Vector3(x, 0, z)), Color(0, 0, 0), sides)


static func _hinges(m: Tent.Make, ys: Array, turn: Transform3D) -> void:
	var still := Transform3D()
	for y0: float in ys:
		var y := y0 + LIFT
		# on the post: a plate, its two knuckles and the pin
		_flat(m, _plate(0.05, 0.17, 0.009, Vector2(PIN.x - 0.031, y)), -0.0692, 0.0054, still)
		for q: Vector2 in [Vector2(-0.044, 0.064), Vector2(-0.02, 0.04), Vector2(-0.044, -0.04), Vector2(-0.02, -0.064)]:
			_bolt(m, Vector3(PIN.x + q.x, y + q.y, -0.0718), Vector3.FORWARD, still, 0.0068)
		_rod(m, PIN.x, PIN.y, y - 0.052, y - 0.0275, 0.0098, still)
		_rod(m, PIN.x, PIN.y, y + 0.0275, y + 0.052, 0.0098, still)
		m.turned([[0.0, -0.062], [0.0066, -0.058], [0.0066, 0.058], [0.0085, 0.0605], [0.0072, 0.067], [0.0, 0.0705]], Transform3D(Basis(), Vector3(PIN.x, y, PIN.y)), Color(0, 0, 0), 10)
		# on the leaf: a strap that narrows to a round end
		_rod(m, PIN.x, PIN.y, y - 0.0265, y + 0.0265, 0.0104, turn)
		_flat(m, _strap(0.0, 0.40, 0.0255, 0.0125), -0.0609, 0.0056, turn * Transform3D(Basis(), Vector3(PIN.x, y, 0)))
		m.turned([[0.027, -0.001], [0.027, 0.0056], [0.027, 0.0056], [0.022, 0.0085], [0.0, 0.0096]], turn * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(PIN.x + 0.40, y, -0.058)), Color(0, 0, 0), 16)
		for x: float in [0.036, 0.125, 0.215, 0.305]:
			_bolt(m, Vector3(PIN.x + x, y, -0.0637), Vector3.FORWARD, turn)


static func _latch(m: Tent.Make, turn: Transform3D) -> void:
	var y := 1.03
	var x := EDGE - 0.031
	var still := Transform3D()
	# behind: a bar on a pivot, through a staple, down into a hook on the post
	_flat(m, _plate(0.05, 0.12, 0.012, Vector2(x, y)), -0.0605, 0.005, turn)
	_flat(m, PackedVector2Array([Vector2(x - 0.085, y - 0.011), Vector2(EDGE + 0.05, y - 0.008), Vector2(EDGE + 0.056, y - 0.002), Vector2(EDGE + 0.056, y + 0.006), Vector2(EDGE + 0.05, y + 0.009), Vector2(x - 0.085, y + 0.012), Vector2(x - 0.095, y + 0.004), Vector2(x - 0.095, y - 0.004)]), -0.078, 0.006, turn)
	m.turned([[0.0, 0.0], [0.007, 0.0], [0.007, 0.024], [0.0115, 0.0245], [0.0115, 0.028], [0.007, 0.031], [0.0, 0.032]], turn * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x - 0.08, y, -0.055)), Color(0, 0, 0), 10)
	for dy: float in [-0.022, 0.026]:
		_bar(m, Vector3(x + 0.004, y + dy, -0.075), Vector3(0.013, 0.007, 0.027), turn)
	_bar(m, Vector3(x + 0.004, y + 0.002, -0.0875), Vector3(0.013, 0.055, 0.005), turn)
	_flat(m, _plate(0.036, 0.10, 0.009, Vector2(0.713, y)), -0.0722, 0.0052, still)
	_bar(m, Vector3(0.713, y - 0.0165, -0.0825), Vector3(0.02, 0.011, 0.024), still)
	_bar(m, Vector3(0.713, y - 0.006, -0.092), Vector3(0.02, 0.032, 0.006), still)
	for dy: float in [-0.038, 0.038]:
		_bolt(m, Vector3(0.713, y + dy, -0.0747), Vector3.FORWARD, still, 0.0062)
	# in front: a handle, and the thumb piece that lifts the bar
	_flat(m, _plate(0.044, 0.25, 0.018, Vector2(x, y - 0.01)), 0.0606, 0.0054, turn)
	var grip := []
	for i in 13:
		var a := PI * i / 12.0
		grip.append(turn * Vector3(x, y - 0.045 - cos(a) * 0.066, 0.06 + pow(sin(a), 0.55) * 0.045))
	m.tube(grip, grip.map(func(_q: Vector3) -> float: return 0.0072), Color(0.7, 0.6, 1.0, 0.0), 8)
	_flat(m, _strap(0.0, 0.05, 0.0065, 0.014), 0.0, 0.0045, turn * Transform3D(Basis(Vector3(0, -0.18, 1).normalized(), Vector3.RIGHT, Vector3(0, -0.18, 1).normalized().cross(Vector3.RIGHT)), Vector3(x, y + 0.052, 0.058)), Color(0.8, 0, 0))
	for dy: float in [-0.118, 0.098]:
		_bolt(m, Vector3(x, y + dy, 0.0633), Vector3.BACK, turn, 0.0062)
	# at the foot, behind: a drop bolt into the ground
	var bx := EDGE - 0.036
	_rod(m, bx, -0.0705, 0.002, 0.43, 0.0072, turn)
	m.tube([turn * Vector3(bx, 0.424, -0.0705), turn * Vector3(bx - 0.03, 0.426, -0.075), turn * Vector3(bx - 0.066, 0.418, -0.082)], 0.0062, Color(0.5, 0.6, 1.0, 0.0), 8)
	for by: float in [0.15, 0.34]:
		_flat(m, _plate(0.05, 0.03, 0.005, Vector2(bx, by)), -0.0603, 0.0046, turn)
		_bar(m, Vector3(bx, by, -0.0785), Vector3(0.026, 0.018, 0.005), turn)
		for sx: float in [-1.0, 1.0]:
			_bar(m, Vector3(bx + sx * 0.0115, by, -0.0695), Vector3(0.005, 0.018, 0.019), turn)


# The push gate's foot socket and top bracket: they stay with the post.
static func _socket(m: Tent.Make) -> void:
	var x := PIVOT
	m.turned([[0.0, 0.002], [0.05, 0.002], [0.052, 0.006], [0.052, 0.012], [0.042, 0.018], [0.036, 0.036], [0.031, 0.04], [0.0, 0.04]], Transform3D(Basis(), Vector3(x, 0, 0)), Color(0, 0, 0), 18)
	_bar(m, Vector3((x - 0.70) * 0.5, 0.0085, 0.0), Vector3(absf(x + 0.70), 0.012, 0.05), Transform3D())
	_rod(m, x, 0.0, 0.036, 0.056, 0.012, Transform3D())
	var y := TOP + 0.042
	var lie := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, y, 0))
	var arm := PackedVector2Array([Vector2(-0.70, -0.022), Vector2(-0.70, 0.022)])
	for i in 9:
		var a := PI * 0.5 - PI * i / 8.0
		arm.append(Vector2(x + cos(a) * 0.024, sin(a) * 0.022))
	_flat(m, arm, 0.0, 0.007, lie)
	_flat(m, _plate(0.05, 0.10, 0.008, Vector2(0, y - 0.03)), 0.0, 0.005, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.683, 0, 0)))
	m.turned([[0.0, -0.036], [0.0085, -0.036], [0.0085, 0.004], [0.014, 0.0042], [0.014, 0.009], [0.009, 0.0135], [0.0, 0.0145]], Transform3D(Basis(), Vector3(x, y, 0)), Color(0, 0, 0), 12)


# What turns with the pole: a collar and strap at each rail, the spring that brings it back, and a plate to push on each side.
static func _pole_irons(m: Tent.Make, ys: Array) -> void:
	for y0: float in ys:
		var y := y0 + LIFT
		m.turned([[HEEL - 0.001, -0.025], [HEEL + 0.0028, -0.025], [HEEL + 0.004, -0.0235], [HEEL + 0.004, 0.0235], [HEEL + 0.0028, 0.025], [HEEL - 0.001, 0.025]], Transform3D(Basis(), Vector3(0, y, 0)), Color(0, 0, 0), 24)
		_flat(m, _strap(0.0, 0.40, 0.024, 0.0125), -0.0592, 0.0056, Transform3D(Basis(), Vector3(0, y, 0)))
		m.turned([[0.027, -0.001], [0.027, 0.0056], [0.027, 0.0056], [0.022, 0.0085], [0.0, 0.0096]], Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.40, y, -0.0563)), Color(0, 0, 0), 16)
		for x: float in [0.085, 0.165, 0.245, 0.325]:
			_bolt(m, Vector3(x, y, -0.062), Vector3.FORWARD, Transform3D())
	var pts := []
	for i in 45:
		var a := TAU * 4.0 * i / 44.0
		pts.append(Vector3(cos(a) * 0.027, TOP + 0.010 + 0.024 * i / 44.0, sin(a) * 0.027))
	m.tube(pts, 0.0028, Color(0.6, 0.6, 1.0, 0.0), 5)
	var x := EDGE - PIVOT - STILE * 0.5
	for side: float in [1.0, -1.0]:
		var at := Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(x, 1.08, side * DEEP))
		_flat(m, _plate(0.052, 0.34, 0.012), 0.0018, 0.0046, at, Color(1, 0, 0))
		for dy: float in [-0.152, 0.152]:
			_bolt(m, Vector3(0, dy, 0.004), Vector3.BACK, at, 0.0055)


# ---------------------------------------------------------------- the materials

static var _shader: Shader
static var _mats := {}


# The fence's wood, where each board's own numbers come with the mesh.
static func material(style: int) -> ShaderMaterial:
	var look := style / Fence.WOODS.size()
	var wood := style % Fence.WOODS.size()
	var nailed := look in [Fence.EARED, Fence.SHADOW]
	var plain: bool = load("res://scripts/ground_block.gd")._quality() == 0
	var key := "%d|%s|%s" % [wood, nailed, plain]
	if not _mats.has(key):
		if _shader == null:
			_shader = load("res://scripts/shader_ahead.gd").of(Fence.SHADER.replace("own = INSTANCE_CUSTOM;", "own = CUSTOM0;"))
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("wood", wood)
		var c: Color = Fence.COLORS[wood]
		m.set_shader_parameter("base", Vector3(c.r, c.g, c.b))
		var top := TOP - LIFT
		m.set_shader_parameter("nails", Vector3(0.24, top * 0.52, top - 0.24) if nailed else Vector3.ZERO)
		m.set_shader_parameter("plain", plain)
		_mats[key] = m
	return _mats[key]


# Black iron from the forge: hammered, rubbed bright along its edges and where hands go (COLOR.r), a little rust.
const IRON := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 lp;
""" + FS.NOISE + """
vec3 bump(vec3 nn, vec3 v, float h) {
	vec3 dx = dFdx(v); vec3 dy = dFdy(v);
	vec3 r1 = cross(dy, nn); vec3 r2 = cross(nn, dx);
	float det = dot(dx, r1);
	return normalize(abs(det) * nn - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
}
void vertex() { lp = VERTEX; }
void fragment() {
	float px = length(fwidth(lp));
	float fine = 1.0 - smoothstep(0.002, 0.010, px);
	float n = fb(lp * 70.0);
	float dent = n3(lp * 95.0);
	vec3 col = vec3(0.150, 0.146, 0.150) * (0.72 + 0.6 * n);
	float rust = smoothstep(0.60, 0.74, fb(lp * 27.0 + 5.0)) * (1.0 - COLOR.r);
	col = mix(col, vec3(0.34, 0.185, 0.105) * (0.7 + 0.5 * n), rust * 0.62);
	float rub = COLOR.r * smoothstep(0.25, 0.7, n3(lp * vec3(150.0, 14.0, 150.0)) * 0.5 + 0.5 * fb(lp * 12.0));
	col = mix(col, vec3(0.50, 0.485, 0.46), rub * 0.85);
	vec3 rv = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz);
	col *= 0.8 + 0.55 * smoothstep(-0.2, 0.8, rv.y);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	METALLIC = 0.35 * (1.0 - rust);
	ROUGHNESS = mix(0.46 + 0.2 * n, 0.85, rust) - 0.12 * rub;
	SPECULAR = 0.55;
	NORMAL = bump(NORMAL, VERTEX, (dent * 0.0007 + n * 0.0004 + rust * 0.0002) * fine);
}
"""
static var _iron: ShaderMaterial


static func iron_material() -> ShaderMaterial:
	if _iron == null:
		var s: Shader = load("res://scripts/shader_ahead.gd").of(IRON)
		_iron = ShaderMaterial.new()
		_iron.shader = s
	return _iron
