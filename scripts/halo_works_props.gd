# The factory map's things to be (Dec 26 2026): a stack of finished halos on a post, a shipping box with two of them in straw, a raw
# casting that hasn't been trimmed yet, and the lockers the shift hangs its wings in. Laid out as acre_props.gd; a halo's section is halo_works_things.gd's. None of them glows: a
# halo that glows is somebody's.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const Things = preload("res://scripts/halo_works_things.gd")

# id: [label, size (a round one: across, height, across), round?, its palette sections]
const SPECS := {
	"halo_stack": ["Stack of halos", Vector3(0.6, 0.55, 0.6), true, ["Factory", "Decorations"]],
	"halo_box": ["Box of halos", Vector3(0.6, 0.46, 0.435), false, ["Factory", "Decorations"]],
	"halo_blank": ["Raw halo casting", Vector3(0.8, 0.22, 0.8), true, ["Factory", "Decorations"]],
	"halo_locker": ["Factory lockers", Vector3(0.78, 1.86, 0.48), false, ["Factory", "Furniture"]],
}

const GOLD := Color(0.93, 0.7, 0.32, 0.1)
const RAW := Color(0.6, 0.41, 0.2, 1.0)
const PINE := Color(0.79, 0.62, 0.42, 1.0)
const STENCIL := Color(0.2, 0.13, 0.09, 1.0)
const STRAW := Color(0.88, 0.73, 0.42)
const ENAMEL := Color(0.4, 0.53, 0.47, 0.4)


static func has(t: String) -> bool:
	return SPECS.has(t)


static func cats(id: String) -> Array:
	return (SPECS[id][3] as Array).duplicate() if SPECS.has(id) else []


static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var s: Vector3 = SPECS[id][1]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		out[id] = {"label": SPECS[id][0], "cat": "Decorations", "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
		out[id].merge({"shape": "cylinder", "radius": s.x * 0.5, "height": s.y} if SPECS[id][2] else {"shape": "box", "size": s})
	return out


static func make(id: String) -> Node3D:
	var root := Node3D.new()
	FK.build(root, id, func(k: Dictionary) -> void: _shape(id, k))
	return root


static func _shape(id: String, k: Dictionary) -> void:
	match id:
		"halo_stack": _stack(k)
		"halo_box": _box(k)
		"halo_blank": _blank(k)
		"halo_locker": _locker(k)


static func _rng(id: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("halo works " + id)
	return r


# Eight of them on a cast foot with a post up the middle, set down by hand. One came out a little oval.
static func _stack(k: Dictionary) -> void:
	var g := FK.s(k, "x_gilt")
	var pa := FK.s(k, "x_paint")
	var blue := Things.DEEP
	FK.turn(pa, [[0.0, 0.0, blue], [0.27, 0.0], [0.286, 0.007], [0.286, 0.03, blue, true], [0.276, 0.042], [0.09, 0.047], [0.05, 0.058], [0.03, 0.075], [0.019, 0.09], [0.017, 0.49], [0.0, 0.49]], 40)
	F.knob(g, Vector3(0, 0.487, 0), Vector3.UP, 0.03, GOLD)
	var rng := _rng("stack")
	for i in 8:
		var a := rng.randf() * TAU
		var off := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.004, 0.02)
		var tip := Vector3(sin(a * 1.7), 0, cos(a * 1.7))
		var xf := Transform3D(Basis(tip, rng.randf_range(0.002, 0.014)) * Basis(Vector3.UP, a), Vector3(0, 0.0705 + 0.0522 * i, 0) + off)
		var oval := func(_v: float, b: float) -> float: return 1.0 + (0.022 * cos(b * 2.0) - 0.018 if i == 5 else 0.0)
		FK.into(g, xf, func(t: SurfaceTool) -> void: Things.ring(t, 0.273, 0.07, 0.05, GOLD.darkened(0.05 * (i * 5 % 3)), 36, 0.1 + 0.11 * i, oval))


# A pine box without its lid, stenciled front and back; two halos leaning in it, straw round them.
static func _box(k: Dictionary) -> void:
	var wd := FK.s(k, "x_stave")
	var g := FK.s(k, "x_gilt")
	var ink := FK.s(k, "x_lacquer")
	var tone := func(i: int) -> Color: return PINE.darkened(0.07 * (i * 5 % 3))
	F.board(wd, Vector3(0, 0.008, 0), Vector3(0.57, 0.016, 0.384), tone.call(0), 0, 0.002, 0.0)
	for row in 2:
		var y := 0.077 + 0.1495 * row
		for sz: float in [-1.0, 1.0]:
			F.board(wd, Vector3(0, y, sz * 0.194), Vector3(0.6, 0.148, 0.014), tone.call(row + int(sz) + 1), 0, 0.003, 0.012, Basis(), 0.21 + 0.17 * row + 0.09 * sz)
		for sx: float in [-1.0, 1.0]:
			F.board(wd, Vector3(sx * 0.291, y, 0), Vector3(0.014, 0.148, 0.373), tone.call(row + int(sx) + 2), 2, 0.003, 0.012, Basis(), 0.55 + 0.13 * row + 0.1 * sx)
	for sz: float in [-1.0, 1.0]:
		for sx: float in [-1.0, 1.0]:
			F.board(wd, Vector3(sx * 0.27, 0.156, sz * 0.2075), Vector3(0.056, 0.31, 0.014), tone.call(1 if sx * sz > 0.0 else 2), 1, 0.003, 0.012)
			for y: float in [0.05, 0.12, 0.2, 0.27]:
				F.screw(g, Vector3(sx * 0.27 + 0.008 * sin(y * 60.0), y, sz * 0.2145), Vector3(0, 0, sz), 0.0055, GOLD, y * 9.0)
		# this side up
		var xf := Transform3D(Basis(Vector3.UP, 0.0 if sz > 0.0 else PI), Vector3(0, 0.152, sz * 0.2045))
		for x: float in [-0.175, -0.095]:
			_flat(ink, PackedVector2Array([Vector2(x - 0.011, -0.062), Vector2(x + 0.011, -0.062), Vector2(x + 0.011, 0.03), Vector2(x + 0.034, 0.03), Vector2(x, 0.088), Vector2(x - 0.034, 0.03), Vector2(x - 0.011, 0.03)]), xf)
		_flat(ink, PackedVector2Array([Vector2(-0.215, -0.094), Vector2(-0.055, -0.094), Vector2(-0.055, -0.079), Vector2(-0.215, -0.079)]), xf)
		Things._painted(ink, "THIS", xf, Vector2(0.095, 0.052), 0.0, 0.058, STENCIL, 0.25)
		Things._painted(ink, "SIDE UP", xf, Vector2(0.095, -0.045), 0.0, 0.058, STENCIL, 0.25)
	# the halos: leaning back, one against the other
	for e: Array in [[Vector3(-0.012, 0.236, -0.024), 0.1], [Vector3(0.02, 0.263, 0.02), -0.16]]:
		var xf := Transform3D(Basis(Vector3.UP, float(e[1]) * 0.35) * Basis(Vector3.RIGHT, deg_to_rad(55.0)) * Basis(Vector3.UP, e[1]), e[0])
		FK.into(g, xf, func(t: SurfaceTool) -> void: Things.ring(t, 0.237, 0.062, 0.046, GOLD, 36, 0.4 + float(e[1])))
	# the straw: a bed of it, and stalks lying every way on top
	var st := FK.s(k, "x_straw")
	var rng := _rng("box")
	var bed := func(x: float, z: float) -> float: return 0.262 + 0.016 * sin(x * 23.0 + z * 9.0) + 0.012 * sin(z * 31.0 - x * 12.0 + 1.0) - 0.02 * smoothstep(0.2, 0.284, absf(x))
	FK.sheet(st, 8, 12, func(i: int, j: int) -> Array:
		var x := lerpf(-0.2835, 0.2835, j / 12.0)
		var z := lerpf(-0.1865, 0.1865, i / 8.0)
		return [Vector3(x, bed.call(x, z), z), STRAW.darkened(0.22), Vector2(x, z)], false, 0.3)
	for i in 110:
		var at := Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.16, 0.16))
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var long := rng.randf_range(0.07, 0.17)
		var bow := rng.randf_range(0.006, 0.034)
		var wide := rng.randf_range(0.0024, 0.0042)
		var roll := rng.randf_range(-0.5, 0.5)
		var tint := STRAW.lerp(Color(0.96, 0.86, 0.58), rng.randf()).darkened(rng.randf() * 0.18)
		var across := Vector3(-d.z, roll, d.x).normalized()
		var stalk := []
		for j in 4:
			var f := j / 3.0
			var p := at + d * long * (f - 0.5)
			p.x = clampf(p.x, -0.281, 0.281)
			p.z = clampf(p.z, -0.184, 0.184)
			p.y = float(bed.call(p.x, p.z)) + 0.004 + bow * sin(f * 2.6)
			stalk.append(p)
		FK.sheet(st, 3, 1, func(r: int, c: int) -> Array: return [stalk[r] + across * (wide if c == 1 else -wide), tint, Vector2(long * r / 3.0, wide * 2.0 * c)], false, rng.randf())


static func _flat(st: SurfaceTool, poly: PackedVector2Array, xf: Transform3D) -> void:
	var order := Geometry2D.triangulate_polygon(poly)
	FK.grp(st)
	for i in range(0, order.size(), 3):
		var q := []
		for j in 3:
			var p := poly[order[i + j]]
			q.append([xf * Vector3(p.x, p.y, 0.0), STENCIL, p])
		FK.tri(st, q[0], q[1], q[2], xf.basis.z)


# As it comes out of the sand: thick and lumpy, the seam of the mold still round it, three stubs where the gold was poured in. The stubs
# are sawn off at one height, SPECS' own, so that castings pile up level. (Its baked solid is a plain one: a ring
# with three square stubs. Thinned from this, as tools/bake_prop_solids.gd does by itself, the stubs lose their tops.)
static func _blank(k: Dictionary) -> void:
	var g := FK.s(k, "x_gilt")      # (matted all over; where the saw went through, bright)
	# its section: under it (dead flat, it lies on that), up the outside over the seam, across the top, down the inside over the seam again
	var prof := [[0.323, 0.0], [0.362, 0.0], [0.38, 0.018], [0.384, 0.045], [0.3835, 0.062], [0.3935, 0.069], [0.3835, 0.076], [0.379, 0.105], [0.362, 0.126], [0.323, 0.134],
			[0.284, 0.126], [0.267, 0.105], [0.2635, 0.076], [0.2535, 0.069], [0.2635, 0.062], [0.262, 0.045], [0.266, 0.018], [0.284, 0.0]]
	var m := prof.size()
	var n := 44
	var at := func(row: int, j: int) -> Array:
		var i := row % m
		var a := TAU * (j % n) / n
		var seam := i == 5 or i == 13
		var r: float = float(prof[i][0]) * (1.0 + 0.007 * sin(a * 5.0 + i * 0.5) * sin(a * 3.0 + 1.0) + 0.004 * sin(a * 9.0 + TAU * i / m))
		if seam:
			r += (0.0022 * sin(a * 7.0 + 0.4) + 0.0024 * sin(a * 17.0)) * (1.0 if i == 5 else -1.0)
		var y: float = prof[i][1]
		if y > 0.1:
			y += 0.004 * sin(a * 4.0 + 0.7) + 0.002 * sin(a * 9.0 + i)
		var col := RAW.lightened(0.1) if seam else (RAW.darkened(0.25) if y < 0.01 else RAW)
		return [Vector3(cos(a) * r, y, sin(a) * r), col, Vector2(a * 0.323, 0.03 * row)]
	for e: Vector2i in [Vector2i(14, 22), Vector2i(4, 5), Vector2i(5, 6), Vector2i(6, 12), Vector2i(12, 13), Vector2i(13, 14)]:   # (a crease at the seam)
		FK.sheet(g, e.y - e.x, n, func(i: int, j: int) -> Array: return at.call(e.x + i, j), true, 0.37)
	var top: float = SPECS["halo_blank"][1].y
	for e: Vector2 in [Vector2(0.5, 0.043), Vector2(2.55, 0.039), Vector2(4.65, 0.041)]:
		var r := e.y
		FK.into(g, Transform3D(Basis(Vector3.UP, e.x), Vector3(cos(e.x), 0, sin(e.x)) * 0.323), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.0, 0.088, RAW], [r * 1.24, 0.088], [r * 1.24, 0.118], [r * 1.15, 0.136], [r * 1.03, 0.152], [r, 0.17], [r, top]], 10, 0.2)
			FK.disc(t, r, top, al(GOLD, 0.3), 10, true, 0.2))   # (cut off square: with a beveled edge, piles slid off the thinned stubs)


# Two doors side by side in green enamel, slotted top and bottom for the air, a gilt halo and a name card on each. Somebody
# shut the left one on a feather.
static func _locker(k: Dictionary) -> void:
	var pa := FK.s(k, "x_paint")
	var steel := FK.s(k, "x_steel")
	var g := FK.s(k, "x_gilt")
	var ink := FK.s(k, "x_lacquer")
	var dark := al(ENAMEL.darkened(0.55), 0.1)
	var metal := Color(0.62, 0.62, 0.6, 0.3)
	F.board(pa, Vector3(0, 0.045, -0.01), Vector3(0.72, 0.09, 0.4), al(Things.IRON, 0.1), 0, 0.003, 0.0)
	F.board(pa, Vector3(0, 0.95, -0.022), Vector3(0.768, 1.74, 0.436), ENAMEL.darkened(0.08), 1, 0.006, 0.014)
	F.board(pa, Vector3(0, 1.838, 0), Vector3(0.78, 0.044, 0.48), ENAMEL, 0, 0.007, 0.012)
	F.board(pa, Vector3(0, 0.948, 0.19), Vector3(0.744, 1.7, 0.044), dark, 1, 0.002, 0.0)      # (what shows in the gaps round the doors)
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.186
		F.board(pa, Vector3(x, 0.948, 0.2105), Vector3(0.36, 1.684, 0.017), ENAMEL.lightened(0.03 if sx > 0.0 else 0.0), 1, 0.005, 0.012, Basis(), 0.3 + 0.2 * sx)
		# the slots: a dark field with five tilted slats over it
		for y0: float in [0.24, 1.53]:
			F.board(pa, Vector3(x, y0 + 0.082, 0.2205), Vector3(0.22, 0.178, 0.005), dark, 0, 0.0005, 0.0)
			for i in 5:
				F.board(pa, Vector3(x, y0 + 0.018 + 0.032 * i, 0.2254), Vector3(0.228, 0.022, 0.004), ENAMEL.lightened(0.05), 0, 0.001, 0.0, Basis(Vector3.RIGHT, -0.42))
		# a card in its brass frame, a halo over it
		F.board(g, Vector3(x, 1.235, 0.2205), Vector3(0.116, 0.056, 0.005), GOLD, 0, 0.0015, 0.0)
		F.board(ink, Vector3(x, 1.235, 0.2245), Vector3(0.1, 0.04, 0.004), Things.CREAM, 0, 0.0004, 0.0)
		F.board(ink, Vector3(x - 0.008 * sx, 1.241, 0.228), Vector3(0.062 + 0.01 * sx, 0.006, 0.0036), STENCIL, 0, 0.0003, 0.0, Basis(Vector3.BACK, 0.03 * sx))
		F.board(ink, Vector3(x - 0.012, 1.227, 0.228), Vector3(0.05, 0.004, 0.0036), STENCIL, 0, 0.0003, 0.0)
		FK.into(g, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 1.36, 0.2225)), func(t: SurfaceTool) -> void: Things.ring(t, 0.052, 0.014, 0.011, GOLD, 28, 0.3 + 0.2 * sx))
		# the catch: a plate, a lever hanging from its pin
		var hx := x - sx * 0.142
		F.board(steel, Vector3(hx, 0.98, 0.2205), Vector3(0.036, 0.15, 0.006), metal, 1, 0.002, 0.006)
		F.board(steel, Vector3(hx, 0.955, 0.2305), Vector3(0.016, 0.086, 0.009), metal.lightened(0.12), 1, 0.003, 0.004)
		F.screw(steel, Vector3(hx, 1.04, 0.2235), Vector3.BACK, 0.007, metal, 0.7 * sx)
		F.screw(steel, Vector3(hx, 0.988, 0.235), Vector3.BACK, 0.0055, metal, 1.1)
		# three hinges on the outer edge
		for y: float in [0.3, 0.95, 1.6]:
			FK.into(steel, Transform3D(Basis(), Vector3(sx * 0.3745, y - 0.04, 0.2175)), func(t: SurfaceTool) -> void:
				FK.turn(t, [[0.0, 0.0, metal], [0.0075, 0.0], [0.0085, 0.003], [0.0085, 0.077], [0.0075, 0.08], [0.0, 0.08]], 10))
	# the feather: caught between the left door and the post, its tip hanging out
	var white := Color(0.96, 0.95, 0.92)
	FK.sheet(ink, 12, 10, func(i: int, j: int) -> Array:
		var f := i / 12.0
		var a := TAU * (j % 10) / 10.0
		var wide := 0.021 * pow(maxf(sin(PI * minf(f * 0.97 + 0.03 * f * f, 1.0)), 0.0), 0.62) * (1.0 - 0.1 * float(i % 3 == 1)) if i < 12 else 0.0
		return [Vector3(-0.006 + 0.03 * f * f + cos(a) * wide, 0.66 - 0.17 * f, 0.2225 + 0.012 * sin(f * 2.2) + sin(a) * minf(0.0022, wide * 0.3)),
				white.darkened(0.12 * float(j % 5 == 2)), Vector2(cos(a) * wide, 0.17 * f)], false, 0.6)


static func al(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)
