# Sandbox toys as props (a map builder's Creative notes, Dec 10: "Add props you'd find in a sand box such as a pail,
# small plastic shovel, maybe a toy dump truck, sifter, funnel, toy excavator, etc."). Bright moulded plastic, a little
# bigger than the real toys (a seeker has to be able to find a demon in one), some with sand still in them:
#   sandbox_pail          a pail with a rolled rim, its handle fallen against the front, a star moulded on it, sand inside
#   sandbox_shovel        a spade lying on its back: a cupped blade with a moulded rib, a D grip
#   sandbox_rake          a rake lying on its teeth, two braces to the head, a grip on the end
#   sandbox_sifter        a round sieve, a lattice of bars, a few pebbles and lumps of sand caught in it
#   sandbox_funnel        a funnel upside down on its rim, a hanging ring at the side
#   sandbox_dump_truck    a toy dump truck: chunky tyres with treads, a cab with windows, a red tipper full of sand
#   sandbox_excavator     a toy digger on tracks: the house, cab, counterweight, a bent boom on a ram, a bucket of sand
#   sandbox_sandcastle    a sandcastle turned out of a mould: a keep with crenellations, four towers, walls, a gate,
#                         shells pressed into it and a paper flag on a stick
# Built like potion_props.gd (kitchen_parts' kit): buckets named "Part:material", one MeshInstance each, named the
# same on every copy. Every prop stands on its origin (the middle of its footprint, on the ground), front +z.
# The sand is its own shader (SAND_SHADER, object space: grains, mottling, a damp look where COLOR.a < 1), which the
# sandbox in log_cabin.gd uses too. No instance uniforms, no particles; colours written as seen.
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")

# id: [label, "cylinder" r h | "box" size, lying (already on its side: it only slides)]
const SPECS := {
	"sandbox_pail": ["Toy pail", "cylinder", 0.185, 0.3, false],
	"sandbox_shovel": ["Toy shovel", "box", Vector3(0.27, 0.06, 0.86), true],
	"sandbox_rake": ["Toy rake", "box", Vector3(0.36, 0.12, 0.84), true],
	"sandbox_sifter": ["Sand sifter", "cylinder", 0.24, 0.09, false],
	"sandbox_funnel": ["Toy funnel", "cylinder", 0.195, 0.305, false],
	"sandbox_dump_truck": ["Toy dump truck", "box", Vector3(0.46, 0.45, 0.88), false],
	"sandbox_excavator": ["Toy excavator", "box", Vector3(0.4, 0.5, 0.96), false],
	"sandbox_sandcastle": ["Sandcastle", "box", Vector3(0.6, 0.6, 0.6), false],
}
# Where each one's parts sit relative to its origin (built off-centre, put back in the middle of its box).
const OFFSET := {"sandbox_rake": Vector3(0, 0, 0.023), "sandbox_dump_truck": Vector3(0, 0, -0.01), "sandbox_excavator": Vector3(0, 0, -0.15)}

const RED := Color(0.9, 0.12, 0.1)
const YELLOW := Color(1.0, 0.79, 0.08)
const BLUE := Color(0.1, 0.4, 0.92)
const GREEN := Color(0.18, 0.72, 0.26)
const ORANGE := Color(1.0, 0.48, 0.07)
const PURPLE := Color(0.56, 0.26, 0.86)
const PINK := Color(1.0, 0.42, 0.66)
const TEAL := Color(0.05, 0.72, 0.76)
const TYRE := Color(0.1, 0.1, 0.11)
const DARK := Color(0.2, 0.21, 0.23)
const GREY := Color(0.6, 0.62, 0.65)
const WINDOW := Color(0.5, 0.8, 0.98)
const LAMP := Color(1.0, 0.96, 0.75)
const SAND := Color(0.88, 0.77, 0.55)
const WET := Color(0.7, 0.58, 0.4, 0.4)     # (damp sand: COLOR.a under 1)
const PEBBLE := Color(0.55, 0.52, 0.48)
const SHELL := Color(0.98, 0.9, 0.86)

static var _mats := {}
static var _cache := {}


static func has(type_name: String) -> bool:
	return SPECS.has(type_name)


# The palette's numbers for each (health, speed and weight from its size, on the model props' curve: first guesses).
static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var sp: Array = SPECS[id]
		var d := {"label": sp[0], "shape": sp[1], "cat": "Playground"}
		var dims: Vector3
		if sp[1] == "box":
			d["size"] = sp[2]
			dims = sp[2]
			if sp[3]:
				d["lying"] = true
		else:
			d["radius"] = sp[2]
			d["height"] = sp[3]
			dims = Vector3(sp[2] * 2.0, sp[3], sp[2] * 2.0)
		var k := pow(maxf(dims.x * dims.y * dims.z, 0.001), 1.0 / 3.0)
		d["hp"] = int(clampf(20.0 + 100.0 * k, 30.0, 220.0))
		d["speed"] = snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1)
		d["mass"] = snappedf(clampf(2.3 * k, 0.3, 4.0) * 0.8, 0.1)   # (hollow plastic: a little lighter)
		out[id] = d
	return out


static func make(type_name: String) -> Node3D:
	var root := Node3D.new()
	if not _cache.has(type_name):
		var k := {}
		match type_name:
			"sandbox_pail": _pail(k)
			"sandbox_shovel": _shovel(k)
			"sandbox_rake": _rake(k)
			"sandbox_sifter": _sifter(k)
			"sandbox_funnel": _funnel(k)
			"sandbox_dump_truck": _dump_truck(k)
			"sandbox_excavator": _excavator(k)
			"sandbox_sandcastle": _sandcastle(k)
		var out := []
		var names: Array = k.keys()
		names.sort()
		for n: String in names:
			out.append([n, CP._end(k[n], true)])
		_cache[type_name] = out
	var off: Vector3 = OFFSET.get(type_name, Vector3.ZERO)
	for e: Array in _cache[type_name]:
		var n: String = e[0]
		var mi := MeshInstance3D.new()
		mi.name = n.get_slice(":", 0) + n.get_slice(":", 1).capitalize().replace(" ", "")
		mi.mesh = e[1]
		mi.material_override = material(n.get_slice(":", 1))
		mi.position = off
		root.add_child(mi)
	return root


static func _s(k: Dictionary, n: String) -> SurfaceTool:
	if not k.has(n):
		k[n] = P.begin()
	return k[n]


static func material(n: String) -> Material:
	if _mats.has(n):
		return _mats[n]
	var m: Material
	match n:
		"sand":
			var sh := Shader.new()
			sh.code = SAND_SHADER
			var sm := ShaderMaterial.new()
			sm.shader = sh
			m = sm
		"plastic":
			var s := CP._vmat("glossy", 0.34)
			m = s
		"rubber": m = CP._vmat("leather", 0.88)
		"chrome": m = CP._vmat("metal", 0.22, 0.85)
		"stone": m = CP._vmat("stone", 0.8)
		"shell": m = CP._vmat("glossy", 0.35)
		"paper": m = CP._vmat("cloth", 0.85, -1.0, true)
		"wood": m = CP._vmat("wood", 0.85)
		_: m = CP._vmat("glossy", 0.4)
	_mats[n] = m
	return m


# ---------------------------------------------------------------- shapes

# A soft (rounded) box in its own smoothing group.
static func _sb(st: SurfaceTool, c: Vector3, s: Vector3, r: float, col: Color, bas := Basis()) -> void:
	P.grp(st)
	P.sb(st, c, s, r, col, bas)
	P.grp0(st)


# A soft box from a to b (its length along the line), w wide (x after the turn) and h deep.
static func _beam(st: SurfaceTool, a: Vector3, b: Vector3, w: float, h: float, r: float, col: Color, side := Vector3.RIGHT) -> void:
	var z := (b - a).normalized()
	var y := z.cross(side).normalized()
	var x := y.cross(z).normalized()
	_sb(st, (a + b) * 0.5, Vector3(w, h, (b - a).length()), r, col, Basis(x, y, z))


# A lathe made round the y axis, turned so that axis lies along `axis`, at `at`.
static func _lathe_on(st: SurfaceTool, prof: Array, at: Vector3, axis: Vector3, n := 0) -> void:
	var y := axis.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y).normalized()
	P.into(st, Transform3D(Basis(x, y, z), at), func(t: SurfaceTool) -> void: P.lathe(t, prof, Vector3.ZERO, n))


# A tube along pts, closed with a round bead at each end.
static func _rod(st: SurfaceTool, pts: Array, r: float, col: Color, n := 10) -> void:
	P.grp(st)
	P.tube(st, pts, r, col, n)   # (P.tube: the same rings as CP._tube, its ends closed flat under the beads)
	P.grp(st)
	for e: Vector3 in [pts[0], pts[pts.size() - 1]]:
		P.blob(st, e - Vector3(0, r, 0), Vector3.ONE * r, col, 0.0, 0.0, Color(-1, 0, 0), 5)
	P.grp0(st)


# Build something flat, then bend it: make() writes into a fresh SurfaceTool, fn(v) moves each corner.
static func _bent(dst: SurfaceTool, make: Callable, fn: Callable) -> void:
	var tmp := P.begin()
	make.call(tmp)
	var arr := tmp.commit_to_arrays()
	if arr[Mesh.ARRAY_VERTEX] == null:
		return
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var groups = arr[Mesh.ARRAY_TEX_UV2]
	var idx = arr[Mesh.ARRAY_INDEX]
	var order: Array = []
	if idx != null and (idx as PackedInt32Array).size() > 0:
		order = Array(idx)
	else:
		order = range(verts.size())
	for i: int in order:
		var g := int(groups[i].x) if groups != null else 0
		dst.set_smooth_group(g)
		dst.set_uv2(Vector2(g, 0))
		dst.set_color(cols[i])
		dst.add_vertex(fn.call(verts[i]))
	P.grp0(dst)


# A star's outline (x, z), its first point toward -z.
static func _star(r_out: float, r_in: float, points := 5) -> Array:
	var out := []
	for i in points * 2:
		var a := -PI * 0.5 + PI * i / points
		var r := r_out if i % 2 == 0 else r_in
		out.append(Vector2(cos(a), sin(a)) * r)
	return out


# A wheel: tyre (rubber, with tread blocks) and hub (plastic), its axle along x, outward = sign of `out`.
static func _wheel(k: Dictionary, at: Vector3, r: float, w: float, out: float, hub: Color) -> void:
	var tyre := _s(k, "Tyres:rubber")
	var axis := Vector3(out, 0, 0)
	var h := w * 0.5
	_lathe_on(tyre, [[r * 0.58, -h, TYRE], [r * 0.87, -h], [r * 0.96, -h * 0.88], [r, -h * 0.6], [r, h * 0.6], [r * 0.96, h * 0.88], [r * 0.87, h],
			[r * 0.58, h]], at, axis)
	var n := 14
	for i in n:
		var a := TAU * (i + 0.5) / n
		var dir := Vector3(0, cos(a), sin(a))
		var bas := Basis(Vector3.RIGHT, dir, Vector3.RIGHT.cross(dir))   # (x across the tyre, y out)
		P.grp(tyre)
		P.hbox(tyre, at + dir * (r + 0.002), Vector3(w * 0.8, 0.012, r * 0.24), TYRE.lightened(0.04), bas)
	var hs := _s(k, "Hubs:plastic")
	_lathe_on(hs, [[0.0, -h * 0.9, hub], [r * 0.6, -h * 0.9], [r * 0.6, h * 0.86], [r * 0.48, h * 1.02], [r * 0.2, h * 1.08], [0.0, h * 1.08]], at, axis)
	for i in 5:
		var a := TAU * i / 5.0
		var p := at + Vector3(out * h * 1.04, cos(a) * r * 0.32, sin(a) * r * 0.32)
		P.blob(hs, p - Vector3(0, r * 0.06, 0), Vector3.ONE * r * 0.06, hub.darkened(0.15), 0.0, 0.0, Color(-1, 0, 0), 4)


# ---------------------------------------------------------------- the toys

# A pail: tapered, a rib round the foot, a rolled rim, two ears and a handle fallen against the front, a moulded
# star, sand inside heaped a little.
static func _pail(k: Dictionary) -> void:
	var st := _s(k, "Pail:plastic")
	P.lathe(st, [[0.0, 0.0, RED], [0.112, 0.0], [0.119, 0.005], [0.121, 0.016], [0.126, 0.021], [0.127, 0.032], [0.123, 0.036], [0.124, 0.042],
			[0.152, 0.254], [0.157, 0.258], [0.166, 0.262], [0.17, 0.272], [0.168, 0.283], [0.16, 0.288], [0.152, 0.286], [0.147, 0.279],
			[0.143, 0.268], [0.118, 0.032], [0.112, 0.02], [0.0, 0.02]], Vector3.ZERO, 40)
	# sand inside, heaped a little to one side
	var sand := _s(k, "Sand:sand")
	P.lathe(sand, [[0.139, 0.212, SAND], [0.115, 0.222], [0.08, 0.238], [0.045, 0.254], [0.015, 0.262], [0.0, 0.263]], Vector3.ZERO, 36)
	P.blob(sand, Vector3(-0.04, 0.24, -0.03), Vector3(0.05, 0.03, 0.045), SAND, 0.2, 1.3)
	# the ears the handle turns in
	for sx: float in [-1.0, 1.0]:
		_lathe_on(st, [[0.0, -0.012, RED], [0.017, -0.012], [0.017, 0.006], [0.012, 0.012], [0.0, 0.012]], Vector3(sx * 0.156, 0.236, 0), Vector3(sx, 0, 0), 14)
	# the handle: a half ring from ear to ear, fallen forward against the side, a thicker grip in its middle
	var hd := _s(k, "Handle:plastic")
	var tilt := deg_to_rad(100.0)
	var u := Vector3(0, cos(tilt), sin(tilt))
	var c := Vector3(0, 0.236, 0)
	var pts := []
	var radii := []
	var steps := 22
	for i in steps + 1:
		var t := PI * i / steps
		pts.append(c + Vector3(cos(t) * 0.168, 0, 0) + u * sin(t) * 0.164)
		radii.append(0.0075 + 0.0055 * smoothstep(0.28, 0.4, 0.5 - absf(float(i) / steps - 0.5)))
	P.grp(hd)
	CP._tube(hd, pts, radii, YELLOW, 10)
	for sx: float in [-1.0, 1.0]:   # (the hooked ends through the ears)
		P.blob(hd, Vector3(sx * 0.176, 0.228, 0), Vector3.ONE * 0.009, YELLOW, 0.0, 0.0, Color(-1, 0, 0), 5)
	P.grp0(hd)
	# a star moulded on the front, below where the handle lies
	var slope := atan(0.028 / 0.212)
	var n := Vector3(0, -sin(slope), cos(slope))
	var bas := Basis(Vector3.RIGHT, n, Vector3.RIGHT.cross(n))
	var star := _s(k, "Star:plastic")
	P.into(star, Transform3D(bas, Vector3(0, 0.115, 0.1335)), func(t: SurfaceTool) -> void:
		P.slab(t, _star(0.046, 0.02), -0.002, 0.0035, YELLOW))


# A spade lying on its back: a cupped blade (lowest down its middle), a rib up it, a socket, the shaft and a D grip.
static func _shovel(k: Dictionary) -> void:
	var st := _s(k, "Shovel:plastic")
	var outline := []
	var n := 14
	for i in n + 1:   # (one side, neck to tip, then back up the other)
		var z := lerpf(0.13, 0.43, float(i) / n)
		var t := (z - 0.13) / 0.3
		var w := 0.085 + 0.045 * smoothstep(0.0, 0.25, t)
		if t > 0.62:
			w *= sqrt(maxf(1.0 - pow((t - 0.62) / 0.38, 2.0), 0.0))
		outline.append(Vector2(w, z))
	var full := []
	for p: Vector2 in outline:
		full.append(p)
	for i in range(outline.size() - 2, -1, -1):
		full.append(Vector2(-outline[i].x, outline[i].y))
	full.reverse()
	var cup := func(v: Vector3) -> Vector3:
		return Vector3(v.x, v.y + 1.05 * v.x * v.x + 0.02 * smoothstep(0.3, 0.43, v.z), v.z)
	_bent(st, func(t: SurfaceTool) -> void: P.slab(t, full, 0.0, 0.007, BLUE), cup)
	# the rim round its sides (stiffening the blade), and a rib up its middle
	var rim := []
	for i in range(0, outline.size() - 1):
		var p: Vector2 = outline[i]
		rim.append(cup.call(Vector3(p.x - 0.004, 0.009, p.y)))
	_rod(st, rim, 0.005, BLUE, 6)
	var rim2 := []
	for p: Vector3 in rim:
		rim2.append(Vector3(-p.x, p.y, p.z))
	_rod(st, rim2, 0.005, BLUE, 6)
	_rod(st, [Vector3(0, 0.009, 0.14), Vector3(0, 0.008, 0.22), Vector3(0, 0.0075, 0.3)], 0.007, BLUE, 8)
	# socket and shaft (the shaft's axis 0.026 up: it lies on the ground)
	_lathe_on(st, [[0.0, 0.0, BLUE], [0.019, 0.0], [0.024, 0.03], [0.026, 0.06], [0.022, 0.085], [0.012, 0.1], [0.0, 0.102]], Vector3(0, 0.026, 0.06), Vector3.BACK, 16)
	P.grp(st)
	P.tube(st, [Vector3(0, 0.026, 0.07), Vector3(0, 0.026, -0.3)], 0.018, BLUE, 14)
	P.grp0(st)
	# the D grip
	var gp := _s(k, "Grip:plastic")
	_lathe_on(gp, [[0.0, 0.0, YELLOW], [0.021, 0.0], [0.024, 0.02], [0.02, 0.045], [0.0, 0.05]], Vector3(0, 0.026, -0.27), Vector3.FORWARD, 14)
	for sx: float in [-1.0, 1.0]:
		_rod(gp, [Vector3(0, 0.026, -0.305), Vector3(sx * 0.035, 0.026, -0.35), Vector3(sx * 0.066, 0.026, -0.4)], 0.012, YELLOW, 10)
	_rod(gp, [Vector3(-0.072, 0.026, -0.412), Vector3(0.072, 0.026, -0.412)], 0.017, YELLOW, 12)


# A rake lying on its teeth: the head, ten teeth, two braces, the shaft sloping down to the ground, a grip.
static func _rake(k: Dictionary) -> void:
	var st := _s(k, "Rake:plastic")
	var head_y := 0.085
	_sb(st, Vector3(0, head_y, 0.35), Vector3(0.35, 0.03, 0.04), 0.012, GREEN)
	for i in 10:
		var x := lerpf(-0.155, 0.155, i / 9.0)
		var top := Vector3(x, head_y - 0.01, 0.355)
		var tip := Vector3(x, 0.006, 0.372)
		P.grp(st)
		var radii := [0.008, 0.0065, 0.005]
		CP._tube(st, [top, top.lerp(tip, 0.5), tip], radii, GREEN, 8)
		P.blob(st, tip - Vector3(0, 0.005, 0), Vector3.ONE * 0.005, GREEN, 0.0, 0.0, Color(-1, 0, 0), 4)
		P.grp0(st)
	# the shaft, from the middle of the head down to the ground behind
	var a := Vector3(0, head_y + 0.004, 0.33)
	var b := Vector3(0, 0.025, -0.4)
	_rod(st, [a, b], 0.017, GREEN, 14)
	for sx: float in [-1.0, 1.0]:
		_rod(st, [Vector3(sx * 0.15, head_y, 0.34), a.lerp(b, 0.2) + Vector3(sx * 0.008, 0, 0)], 0.008, GREEN, 8)
	var gp := _s(k, "Grip:plastic")
	var dir := (b - a).normalized()
	_lathe_on(gp, [[0.0, 0.0, PURPLE], [0.021, 0.0], [0.023, 0.03], [0.023, 0.07], [0.02, 0.085], [0.0, 0.088]], b - dir * 0.065 + Vector3(0, 0.0, 0), dir, 14)


# A round sieve: a moulded rim with ribs and two finger tabs, a lattice of bars, a few pebbles and lumps caught in it.
static func _sifter(k: Dictionary) -> void:
	var st := _s(k, "Sifter:plastic")
	P.lathe(st, [[0.172, 0.0, GREEN], [0.18, 0.0], [0.19, 0.004], [0.195, 0.012], [0.196, 0.07], [0.2, 0.074], [0.2, 0.084], [0.195, 0.088],
			[0.18, 0.088], [0.176, 0.082], [0.172, 0.006], [0.172, 0.0]], Vector3.ZERO, 48)
	for i in 16:
		var a := TAU * i / 16.0
		var dir := Vector3(cos(a), 0, sin(a))
		P.hbox(st, dir * 0.197 + Vector3(0, 0.04, 0), Vector3(0.006, 0.05, 0.008), GREEN.darkened(0.04), Basis(Vector3.UP.cross(dir), Vector3.UP, dir))
	for sx: float in [-1.0, 1.0]:
		P.slab(st, P.round_rect(0.05, 0.06, 0.018), 0.07, 0.08, GREEN, Vector3(sx * 0.215, 0, 0))
	var mesh := _s(k, "Mesh:plastic")
	var pitch := 0.02
	for i in 17:
		var o := (i - 8) * pitch
		var half := sqrt(maxf(0.173 * 0.173 - o * o, 0.0))
		P.hbox(mesh, Vector3(0, 0.013, o), Vector3(half * 2.0, 0.007, 0.0045), GREEN.darkened(0.08))
		P.hbox(mesh, Vector3(o, 0.0195, 0), Vector3(0.0045, 0.006, half * 2.0), GREEN.darkened(0.08))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4401
	var stones := _s(k, "Pebbles:stone")
	for i in 5:
		var at := Vector3(rng.randf_range(-0.11, 0.11), 0.022, rng.randf_range(-0.11, 0.11))
		P.blob(stones, at, Vector3(rng.randf_range(0.011, 0.019), rng.randf_range(0.007, 0.011), rng.randf_range(0.01, 0.017)),
				PEBBLE.lightened(rng.randf_range(-0.15, 0.2)), 0.18, rng.randf() * 6.0, Color(-1, 0, 0), 5)
	var sand := _s(k, "Sand:sand")
	for i in 3:
		var at := Vector3(rng.randf_range(-0.1, 0.1), 0.021, rng.randf_range(-0.1, 0.1))
		P.blob(sand, at, Vector3(rng.randf_range(0.02, 0.035), 0.012, rng.randf_range(0.02, 0.03)), WET, 0.25, rng.randf() * 6.0)


# A funnel upside down on its rim (how it stands steady): a bead round the rim, the cone, a spout, a hanging ring.
static func _funnel(k: Dictionary) -> void:
	var st := _s(k, "Funnel:plastic")
	P.lathe(st, [[0.141, 0.0, ORANGE], [0.152, 0.0], [0.157, 0.006], [0.158, 0.016], [0.153, 0.022], [0.149, 0.026],
			[0.1, 0.07], [0.06, 0.12], [0.036, 0.165], [0.027, 0.182], [0.025, 0.205], [0.024, 0.3], [0.021, 0.305],
			[0.0175, 0.305], [0.0175, 0.296], [0.019, 0.2], [0.021, 0.18], [0.03, 0.16], [0.137, 0.018], [0.141, 0.0]], Vector3.ZERO, 40)
	# two moulded rings round the cone (each: its height, the cone's radius there; the cone curves in, see above)
	for ring_at: Array in [[0.06, 0.111], [0.1, 0.076]]:
		var y: float = ring_at[0]
		var r: float = ring_at[1]
		P.lathe(st, [[r + 0.001, y - 0.004, ORANGE.darkened(0.06)], [r + 0.004, y - 0.001], [r + 0.003, y + 0.004], [r - 0.01, y + 0.006]], Vector3.ZERO, 36)
	# the ring to hang it by, out from the rim
	var ring := _s(k, "Ring:plastic")
	P.lathe(ring, [[0.016, 0.0, ORANGE], [0.03, 0.0], [0.03, 0.008], [0.016, 0.008], [0.016, 0.0]], Vector3(0.168, 0.0, 0), 18)


# A toy dump truck (front +z): chassis, cab with windows and lamps, a red tipper full of sand, four chunky wheels.
static func _dump_truck(k: Dictionary) -> void:
	var body := _s(k, "Body:plastic")
	var bed := _s(k, "Bed:plastic")
	var trim := _s(k, "Trim:plastic")
	var r := 0.084   # (the tyre; its tread stands 8 mm proud, so the axle is at r + 0.008)
	for wz: float in [0.24, -0.22]:
		for sx: float in [-1.0, 1.0]:
			_wheel(k, Vector3(sx * 0.163, r + 0.008, wz), r, 0.075, sx, YELLOW)
	# chassis rails, axles, the sub-frame under the bed
	_sb(trim, Vector3(0, 0.11, 0.02), Vector3(0.22, 0.06, 0.74), 0.015, DARK)
	for wz: float in [0.24, -0.22]:
		_rod(trim, [Vector3(-0.15, r + 0.008, wz), Vector3(0.15, r + 0.008, wz)], 0.014, DARK, 10)
	_sb(trim, Vector3(0, 0.165, -0.15), Vector3(0.2, 0.05, 0.5), 0.012, DARK)
	# the cab: engine block between the front wheels, the body over them, the cabin, its windows
	_sb(body, Vector3(0, 0.16, 0.3), Vector3(0.24, 0.1, 0.24), 0.02, YELLOW)
	_sb(body, Vector3(0, 0.235, 0.285), Vector3(0.4, 0.09, 0.27), 0.03, YELLOW)
	_sb(body, Vector3(0, 0.335, 0.235), Vector3(0.36, 0.13, 0.16), 0.035, YELLOW)
	_sb(body, Vector3(0, 0.405, 0.235), Vector3(0.3, 0.016, 0.12), 0.006, ORANGE)   # (a roof lamp bar)
	var glass := _s(k, "Windows:plastic")
	_sb(glass, Vector3(0, 0.345, 0.316), Vector3(0.29, 0.075, 0.01), 0.004, WINDOW)
	_sb(glass, Vector3(0, 0.345, 0.154), Vector3(0.29, 0.075, 0.01), 0.004, WINDOW)
	for sx: float in [-1.0, 1.0]:
		_sb(glass, Vector3(sx * 0.181, 0.345, 0.235), Vector3(0.01, 0.075, 0.11), 0.004, WINDOW)
		# headlamps and the mirror
		_lathe_on(trim, [[0.0, 0.0, LAMP], [0.026, 0.0], [0.026, 0.006], [0.02, 0.012], [0.0, 0.014]], Vector3(sx * 0.14, 0.235, 0.418), Vector3.BACK, 16)
		_rod(trim, [Vector3(sx * 0.18, 0.37, 0.3), Vector3(sx * 0.215, 0.37, 0.31)], 0.006, DARK, 6)
		_sb(trim, Vector3(sx * 0.222, 0.345, 0.31), Vector3(0.016, 0.05, 0.03), 0.006, DARK)
	# grille and bumper
	for i in 4:
		P.hbox(trim, Vector3(0, 0.205 + i * 0.016, 0.42), Vector3(0.16, 0.008, 0.008), DARK)
	_sb(trim, Vector3(0, 0.125, 0.425), Vector3(0.4, 0.045, 0.04), 0.015, GREY)
	# exhaust stack and fuel tank
	var chrome := _s(k, "Chrome:chrome")
	_rod(chrome, [Vector3(0.212, 0.2, 0.17), Vector3(0.212, 0.44, 0.17)], 0.012, GREY, 12)
	_lathe_on(chrome, [[0.0, -0.05, GREY], [0.033, -0.05], [0.036, -0.045], [0.036, 0.045], [0.033, 0.05], [0.0, 0.05]], Vector3(-0.13, 0.15, 0.06), Vector3.BACK, 16)
	# the tipper: floor, sides, headboard, tailgate, hinges; sand heaped in it
	_sb(bed, Vector3(0, 0.205, -0.145), Vector3(0.4, 0.03, 0.56), 0.01, RED)
	for sx: float in [-1.0, 1.0]:
		_sb(bed, Vector3(sx * 0.185, 0.29, -0.145), Vector3(0.03, 0.15, 0.56), 0.01, RED)
		for i in 3:
			P.hbox(bed, Vector3(sx * 0.2, 0.29, -0.33 + i * 0.18), Vector3(0.006, 0.12, 0.018), RED.darkened(0.06))
		P.blob(trim, Vector3(sx * 0.1, 0.18, -0.415), Vector3(0.018, 0.018, 0.018), DARK, 0.0, 0.0, Color(-1, 0, 0), 5)
	_sb(bed, Vector3(0, 0.3, 0.12), Vector3(0.4, 0.17, 0.03), 0.01, RED)
	_sb(bed, Vector3(0, 0.38, 0.15), Vector3(0.38, 0.02, 0.06), 0.008, RED)   # (the guard over the cab's back)
	_sb(bed, Vector3(0, 0.29, -0.41), Vector3(0.4, 0.15, 0.03), 0.01, RED)
	var sand := _s(k, "Sand:sand")
	P.blob(sand, Vector3(0, 0.21, -0.14), Vector3(0.165, 0.105, 0.25), SAND, 0.12, 0.7, Color(-1, 0, 0), 9)


# A toy digger on tracks (the arm forward, +z).
static func _excavator(k: Dictionary) -> void:
	var body := _s(k, "Body:plastic")
	var trim := _s(k, "Trim:plastic")
	var tracks := _s(k, "Tracks:rubber")
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.13
		# the track: a loop seen from the side (outline in z, y), as wide as the track
		var bas := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))   # (outline x -> z, z -> y; thickness along x)
		P.into(tracks, Transform3D(bas, Vector3(x - 0.05, 0.055, -0.02)), func(t: SurfaceTool) -> void:
			P.slab(t, P.round_rect(0.5, 0.1, 0.048, 7), 0.0, 0.1, TYRE))
		for i in 12:   # (grousers along the top and bottom runs)
			var z := -0.22 + i * 0.04
			P.hbox(tracks, Vector3(x, 0.108, z), Vector3(0.1, 0.008, 0.014), TYRE.lightened(0.05))
			P.hbox(tracks, Vector3(x, 0.003, z), Vector3(0.1, 0.006, 0.014), TYRE.lightened(0.05))
		# road wheels and the idlers at the ends, on the outside face
		var ox := x + sx * 0.052
		for wz: float in [-0.13, -0.045, 0.04, 0.125]:
			_lathe_on(trim, [[0.0, 0.0, YELLOW], [0.026, 0.0], [0.026, 0.005], [0.018, 0.008], [0.0, 0.009]], Vector3(ox, 0.04, wz - 0.02), Vector3(sx, 0, 0), 16)
		for wz: float in [-0.202, 0.202]:
			_lathe_on(trim, [[0.0, 0.0, YELLOW], [0.038, 0.0], [0.038, 0.006], [0.03, 0.01], [0.0, 0.011]], Vector3(ox, 0.055, wz - 0.02), Vector3(sx, 0, 0), 18)
	_sb(trim, Vector3(0, 0.07, -0.02), Vector3(0.16, 0.06, 0.36), 0.015, DARK)
	P.lathe(trim, [[0.0, 0.1, DARK], [0.13, 0.1], [0.13, 0.13], [0.0, 0.13]], Vector3(0, 0, -0.04), 32)
	# the house: deck, counterweight, cab on the left, engine cover with vents on the right
	_sb(body, Vector3(0, 0.19, -0.06), Vector3(0.32, 0.12, 0.42), 0.025, YELLOW)
	_sb(body, Vector3(0, 0.2, -0.29), Vector3(0.32, 0.11, 0.09), 0.035, YELLOW.darkened(0.08))
	_sb(body, Vector3(-0.08, 0.335, 0.06), Vector3(0.15, 0.17, 0.16), 0.025, YELLOW)
	_sb(body, Vector3(-0.08, 0.425, 0.065), Vector3(0.165, 0.016, 0.18), 0.006, YELLOW.darkened(0.05))
	var glass := _s(k, "Windows:plastic")
	_sb(glass, Vector3(-0.08, 0.35, 0.141), Vector3(0.12, 0.1, 0.008), 0.004, WINDOW)
	_sb(glass, Vector3(-0.156, 0.35, 0.06), Vector3(0.008, 0.1, 0.12), 0.004, WINDOW)
	_sb(glass, Vector3(-0.004, 0.36, 0.06), Vector3(0.008, 0.08, 0.12), 0.004, WINDOW)
	_sb(body, Vector3(0.08, 0.27, -0.15), Vector3(0.14, 0.05, 0.2), 0.015, YELLOW)
	for i in 5:
		P.hbox(trim, Vector3(0.08, 0.296, -0.22 + i * 0.03), Vector3(0.1, 0.004, 0.01), DARK)
	var chrome := _s(k, "Chrome:chrome")
	_rod(chrome, [Vector3(0.12, 0.29, -0.06), Vector3(0.12, 0.39, -0.06)], 0.011, GREY, 12)
	# the arm: a bent boom from the house front, the stick down to the bucket, a ram under the boom
	var pivot := Vector3(0.07, 0.24, 0.13)
	var knee := Vector3(0.07, 0.43, 0.26)
	var elbow := Vector3(0.07, 0.46, 0.34)
	var wrist := Vector3(0.07, 0.17, 0.46)
	_beam(body, pivot, knee, 0.065, 0.07, 0.02, YELLOW)
	_beam(body, knee + (knee - pivot).normalized() * -0.02, elbow + Vector3(0, 0, 0.02), 0.065, 0.065, 0.02, YELLOW)
	_beam(body, elbow, wrist, 0.055, 0.06, 0.018, YELLOW)
	for pin: Vector3 in [pivot, knee, elbow, wrist]:
		_lathe_on(trim, [[0.0, -0.04, DARK], [0.016, -0.04], [0.016, 0.04], [0.0, 0.04]], pin, Vector3.RIGHT, 12)
	var ram_a := Vector3(0.07, 0.2, 0.16)
	var ram_b := Vector3(0.07, 0.355, 0.3)
	P.grp(trim)
	P.tube(trim, [ram_a, ram_a.lerp(ram_b, 0.55)], 0.017, DARK, 12)
	P.grp0(trim)
	_rod(chrome, [ram_a.lerp(ram_b, 0.5), ram_b], 0.009, GREY, 10)
	var off := Vector3(0, 0.38, 0.92) * 0.05   # (the bucket's ram rides on the stick's upper side)
	var sd := (wrist - elbow).normalized()
	P.grp(trim)
	P.tube(trim, [elbow + off + sd * 0.02, elbow.lerp(wrist, 0.5) + off], 0.013, DARK, 12)
	P.grp0(trim)
	_rod(chrome, [elbow.lerp(wrist, 0.45) + off, wrist + off * 0.6], 0.007, GREY, 8)
	# the bucket: two side plates and the curved back, teeth at the lip, a scoop of sand in it
	var bk := _s(k, "Bucket:plastic")
	var c := Vector2(0.52, 0.095)   # (its curve's middle, in z and y)
	var br := 0.09
	var curve := []
	for i in 13:
		var a := deg_to_rad(lerpf(135.0, 330.0, i / 12.0))
		curve.append(Vector2(c.x + cos(a) * br, c.y + sin(a) * br))
	var side_pts := []
	for p: Vector2 in curve:
		side_pts.append(Vector2(p.x, p.y))
	for sx: float in [-1.0, 1.0]:
		var xx := 0.07 + sx * 0.062
		# a side plate: the outline in (z, y), made flat in (x, z) and stood up
		var bas := Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
		P.into(bk, Transform3D(bas, Vector3(xx - 0.003, 0, 0)), func(t: SurfaceTool) -> void:
			P.slab(t, side_pts, 0.0, 0.006, YELLOW.darkened(0.03)))
	P.grp(bk)
	for i in curve.size() - 1:
		var p0: Vector2 = curve[i]
		var p1: Vector2 = curve[i + 1]
		var n0 := (p0 - c).normalized()
		var n1 := (p1 - c).normalized()
		for layer: float in [1.0, -1.0]:   # (outside face, then the inside one, 5 mm in)
			var q0 := p0 + n0 * (0.0 if layer > 0.0 else -0.005)
			var q1 := p1 + n1 * (0.0 if layer > 0.0 else -0.005)
			var out := Vector3(0, (n0.y + n1.y), (n0.x + n1.x)) * layer
			CP._quad(bk, Vector3(0.008, q0.y, q0.x), Vector3(0.132, q0.y, q0.x), Vector3(0.132, q1.y, q1.x), Vector3(0.008, q1.y, q1.x), YELLOW, out)
	P.grp0(bk)
	var lip: Vector2 = curve[curve.size() - 1]
	var lip_dir := Vector3(0, -0.35, 1.0).normalized()
	for i in 4:
		var x := lerpf(0.02, 0.12, i / 3.0)
		P.grp(trim)
		var tooth := [Vector3(x, lip.y, lip.x), Vector3(x, lip.y, lip.x) + lip_dir * 0.03]
		CP._tube(trim, tooth, [0.009, 0.003], DARK, 6)
		# both ends closed flat, on CP._tube's own end rings (a straight tooth: one frame for both)
		var side := (Vector3.RIGHT - lip_dir * Vector3.RIGHT.dot(lip_dir)).normalized()
		var up := lip_dir.cross(side)
		for e: Array in [[tooth[0], 0.009, -1.0], [tooth[1], 0.003, 1.0]]:
			P.grp(trim)
			for j in 6:
				var a0 := TAU * j / 6
				var a1 := TAU * (j + 1) / 6
				CP._tri(trim, e[0], (e[0] as Vector3) + (side * cos(a0) + up * sin(a0)) * float(e[1]), (e[0] as Vector3) + (side * cos(a1) + up * sin(a1)) * float(e[1]), DARK, lip_dir * float(e[2]))
		P.grp0(trim)
	var sand := _s(k, "Sand:sand")
	P.blob(sand, Vector3(0.07, 0.03, 0.535), Vector3(0.055, 0.045, 0.06), SAND, 0.2, 2.1)


# A sandcastle turned out of a mould (damp sand): a keep with mould rings and crenellations, four towers, walls
# between them with a gate, shells pressed into it, a paper flag on a stick.
static func _sandcastle(k: Dictionary) -> void:
	var st := _s(k, "Castle:sand")
	P.lathe(st, [[0.0, 0.0, SAND], [0.3, 0.0], [0.29, 0.02], [0.27, 0.045], [0.24, 0.06], [0.0, 0.065]], Vector3.ZERO, 40)
	# the keep
	P.lathe(st, [[0.0, 0.05, WET], [0.118, 0.05], [0.116, 0.06], [0.113, 0.12], [0.119, 0.126], [0.115, 0.2], [0.121, 0.206], [0.117, 0.28],
			[0.112, 0.33], [0.0, 0.33]], Vector3(0, 0, 0), 32)
	_merlons(st, Vector3(0, 0.33, 0), 0.094, 8, Vector3(0.045, 0.045, 0.04))
	# four towers at the corners, walls between with their own merlons
	var towers := [Vector3(-0.17, 0, -0.17), Vector3(0.17, 0, -0.17), Vector3(0.17, 0, 0.17), Vector3(-0.17, 0, 0.17)]
	for t: Vector3 in towers:
		P.lathe(st, [[0.0, 0.05, WET], [0.072, 0.05], [0.068, 0.12], [0.072, 0.126], [0.064, 0.21], [0.0, 0.21]], t, 22)
		_merlons(st, t + Vector3(0, 0.21, 0), 0.05, 6, Vector3(0.032, 0.035, 0.03))
	for i in 4:
		var a: Vector3 = towers[i]
		var b: Vector3 = towers[(i + 1) % 4]
		var mid := (a + b) * 0.5
		var along := (b - a).normalized()
		var bas := Basis(along, Vector3.UP, along.cross(Vector3.UP))
		P.grp(st)
		P.hbox(st, mid + Vector3(0, 0.115, 0), Vector3(0.24, 0.13, 0.05), WET, bas)
		for j in 3:
			P.grp(st)
			P.hbox(st, mid + along * (j - 1) * 0.07 + Vector3(0, 0.195, 0), Vector3(0.034, 0.03, 0.05), WET, bas)
		P.grp0(st)
	# the gate: a dark arched hollow pressed into the front wall
	var gate := _s(k, "Gate:sand")
	P.into(gate, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.05, 0.196)), func(t: SurfaceTool) -> void:
		var arch := []
		for i in 9:
			var a := PI * i / 8.0
			arch.append(Vector2(cos(a) * 0.03, -(0.055 + sin(a) * 0.03)))
		arch.append(Vector2(-0.03, 0.0))
		arch.append(Vector2(0.03, 0.0))
		arch.reverse()
		P.slab(t, arch, 0.0, 0.003, Color(0.42, 0.33, 0.22, 0.3)))
	# windows: slots pressed into the keep
	for a: float in [0.0, PI * 0.5, PI, PI * 1.5]:
		var dir := Vector3(sin(a), 0, cos(a))
		P.grp(gate)
		P.hbox(gate, dir * 0.114 + Vector3(0, 0.24, 0), Vector3(0.018, 0.045, 0.01), Color(0.42, 0.33, 0.22, 0.3), Basis(Vector3.UP, a))
		P.grp0(gate)
	# shells pressed in round the base and on the walls
	var shells := _s(k, "Shells:shell")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2207
	for i in 7:
		var a := TAU * (i + rng.randf() * 0.5) / 7.0
		var dir := Vector3(sin(a), 0, cos(a))
		var at := dir * 0.27 + Vector3(0, 0.035, 0)
		var col := SHELL.lerp(PINK, rng.randf_range(0.0, 0.35))
		P.into(shells, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.9), at), func(t: SurfaceTool) -> void:
			_shell(t, 0.022, col))
	# the flag: a stick from the keep's top, a pennant of paper
	var stick := _s(k, "Stick:wood")
	P.tube(stick, [Vector3(0, 0.3, 0), Vector3(0, 0.6, 0)], 0.005, Color(0.85, 0.72, 0.5), 8)
	var flag := _s(k, "Flag:paper")
	var fl := [Vector3(0, 0.595, 0), Vector3(0.11, 0.565, 0.005), Vector3(0, 0.525, 0)]
	CP._tri(flag, fl[0], fl[1], fl[2], PINK, Vector3.BACK)


static func _merlons(st: SurfaceTool, at: Vector3, r: float, n: int, s: Vector3) -> void:
	for i in n:
		var a := TAU * (i + 0.5) / n
		var dir := Vector3(sin(a), 0, cos(a))
		P.grp(st)
		P.hbox(st, at + dir * r + Vector3(0, s.y * 0.5, 0), s, WET, Basis(Vector3.UP, a))
	P.grp0(st)


# A scallop shell (ribs fanning out), lying in its own x-z plane, its hinge at the origin.
static func _shell(t: SurfaceTool, r: float, col: Color) -> void:
	var ribs := 9
	for i in ribs:
		var a0 := lerpf(-1.1, 1.1, float(i) / ribs)
		var a1 := lerpf(-1.1, 1.1, float(i + 1) / ribs)
		var am := (a0 + a1) * 0.5
		var p0 := Vector3(sin(a0) * r, 0.0, cos(a0) * r)
		var p1 := Vector3(sin(a1) * r, 0.0, cos(a1) * r)
		var pm := Vector3(sin(am) * r * 1.04, 0.006, cos(am) * r * 1.04)
		var o := Vector3(0, 0.002, 0)
		CP._tri(t, o, p0, pm, col, Vector3.UP)
		CP._tri(t, o, pm, p1, col.darkened(0.08), Vector3.UP)


const SAND_SHADER := """
shader_type spatial;
varying vec3 obj;

void vertex() {
	obj = VERTEX;
}

float h3(vec3 p) {
	uvec3 q = uvec3(ivec3(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u ^ q.z * 2798796415u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}
void bump(float height, inout vec3 normal, vec3 vertex) {
	vec3 dpx = dFdx(vertex);
	vec3 dpy = dFdy(vertex);
	vec3 r1 = cross(dpy, normal);
	vec3 r2 = cross(normal, dpx);
	float det = dot(dpx, r1);
	vec3 grad = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	normal = normalize(abs(det) * normal - grad);
}

void fragment() {
	vec3 p = obj;
	float damp = 1.0 - COLOR.a;
	float mott = n3(p * 7.0) * 0.6 + n3(p * 21.0) * 0.4;
	float g = h3(p * 300.0);
	vec3 col = COLOR.rgb * (0.9 + 0.16 * mott) * (0.9 + 0.18 * g);
	col = mix(col, vec3(0.33, 0.28, 0.23), step(0.982, g) * 0.7);                       // dark grains
	col = mix(col, vec3(1.0, 0.97, 0.9), step(0.992, h3(p * 300.0 + 7.0)) * 0.5);         // and bright quartz
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.96, 0.7, damp);
	float h = n3(p * 120.0) * 0.0006 + mott * 0.0022 + g * 0.0002;
	vec3 n = NORMAL;
	bump(h, n, VERTEX);
	NORMAL = n;
}
"""
