# The sandcastle (a prop: sandbox_props.gd's sandbox_sandcastle) and what E does to it (Dec 25): it gives way. The towers sink, two of
# them topple, the flag goes over, clods jump off and roll, and it all runs out into a heap. E again, and the sand climbs back up into
# the same castle to the last merlon, with a glint of gold and a few embers in it: heaven and hell both like a sandcastle.
# A toggle like the grill's or the folding chairs' (town_props.gd): u from 1 (as built) to 0 (a heap), kept as it was left, the same for
# the real thing and for a demon in it. u alone says what is to be seen, so pressing E again half way turns it round where it is; only
# the glints ask which way it goes. It never changes what one bumps into (one PLACED as a heap is low: SHUT).
#   at 1   the castle as it always was, one mesh a material
#   on the way: Act_Fall, the same castle in one mesh that its shader bends (SLUMP; every bit knows what it is part of: PARTS), going
#          under in Act_Heap, which comes up; Act_Top0 and 1, the tops of two towers, that come off whole; Act_Clods
#   at 0   the heap, those two tops lying in it, the clods where they rolled, the shells and the flag on top
# No particles, no random numbers, nothing by the clock but the glints' twinkle.
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const CP = preload("res://scripts/classic_props.gd")

const ID := "sandbox_sandcastle"
# (for prop_animator.gd: the same names in every kit)
const SPECS := {ID: ["Sandcastle", Vector3(0.6, 0.6, 0.6), "c_crumble"]}
const SHUT := Vector3(0.62, 0.2, 0.62)     # what one placed as a heap takes up
const TIME := {"c_crumble": 1.25}          # s (first guess)
const VERBS := {"c_crumble": "let it crumble / build it again"}
const TOGGLES := {"c_crumble": ["standing", "a heap of sand"]}

const SAND := Color(0.88, 0.77, 0.55)
const WET := Color(0.7, 0.58, 0.4, 0.4)     # (damp sand: COLOR.a under 1)
const DARK := Color(0.42, 0.33, 0.22, 0.3)
const SHELL := Color(0.98, 0.9, 0.86)
const PINK := Color(1.0, 0.42, 0.66)
const TOWERS := [Vector3(-0.17, 0, -0.17), Vector3(0.17, 0, -0.17), Vector3(0.17, 0, 0.17), Vector3(-0.17, 0, 0.17)]
# 0 the foot, 1 the keep, 2 to 5 the towers, 6 to 9 the walls between them: [where it stands, how tall, when it goes (0..1), which way it
# leans, how far (radians)]
const PARTS := [[Vector2.ZERO, 0.065, 0.3, Vector2(0, 1), 0.0], [Vector2.ZERO, 0.375, 0.16, Vector2(0.45, 0.9), 0.55],
		[Vector2(-0.17, -0.17), 0.245, 0.1, Vector2(-0.95, -0.3), 0.8], [Vector2(0.17, -0.17), 0.245, 0.22, Vector2(0.2, -0.98), 0.5],
		[Vector2(0.17, 0.17), 0.245, 0.0, Vector2(0.72, 0.7), 0.8], [Vector2(-0.17, 0.17), 0.245, 0.15, Vector2(-0.8, 0.6), 0.5],
		[Vector2(0, -0.17), 0.21, 0.24, Vector2(0, -1), 0.5], [Vector2(0.17, 0), 0.21, 0.12, Vector2(1, 0), 0.6],
		[Vector2(0, 0.17), 0.21, 0.08, Vector2(0, 1), 0.6], [Vector2(-0.17, 0), 0.21, 0.2, Vector2(-1, 0), 0.5]]
# The two tops that come off: [which tower, when it goes, how long it takes, how far out it ends up, how far round it goes over, a twist]
const TOPS := [[2, 0.02, 0.5, 0.075, 1.95, 0.5], [0, 0.12, 0.52, 0.06, 1.7, -0.7]]
const CUT := 0.125           # they come off here
const HEAP := 0.21           # how high the heap is
const REACH := 0.35          # ...and how far it runs out
const CLODS := 34
const CLOD := 0.016

static var _made := {}
static var _mats := {}


static func has(id: String) -> bool:
	return id == ID


static func act(_id: String) -> String:
	return "c_crumble"


static func make() -> Node3D:
	if _made.is_empty():
		_make_all()
	var root := Node3D.new()
	var body := _node("Body", root)
	var stand := _node("Stand", body)
	_mesh("CastleSand", _made["castle"], stand, "sand")
	_mesh("GateSand", _made["gate"], stand, "sand")
	_mesh("ShellsShell", _made["shells"], stand, "shell")
	var flag := _node("Flag", body)
	_mesh("StickWood", _made["stick"], flag, "wood")
	_mesh("FlagPaper", _made["flag"], flag, "paper")
	# (what is only there once it goes; its materials are its own from then on)
	for e: Array in [["Fall", "fall"], ["Heap", "heap"], ["Top0", "top"], ["Top1", "top"], ["Strewn", "strewn"], ["Glints", "glints"], ["Dust", "glints"]]:
		var mi := _mesh("Act_" + e[0], _made[e[1]], body, "shell" if e[0] == "Strewn" else "sand")
		mi.visible = false
		mi.set_meta("no_grime", true)
		if e[1] == "glints":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.material_override = material("glint" if e[0] == "Glints" else "dust")
			mi.custom_aabb = AABB(Vector3(-0.55, 0, -0.55), Vector3(1.1, 0.9, 1.1))
			mi.set_meta("no_collide", true)
	var clods := MultiMeshInstance3D.new()
	clods.name = "Act_Clods"
	clods.visible = false
	clods.material_override = material("sand")
	clods.set_meta("no_grime", true)
	body.add_child(clods)
	return root


static func _node(name: String, on: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Act_" + name
	on.add_child(n)
	return n


static func _mesh(name: String, mesh: Mesh, on: Node3D, mat: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.material_override = material(mat)
	on.add_child(mi)
	return mi


# ---------------------------------------------------------------- E

static func sounds(_kind: String) -> Array:
	return []


# [when, sound (prop_anim_sounds.gd), dB]; when: 0..1 of its time
static func toggle_sounds(_kind: String, opening: bool) -> Array:
	return [[0.0, "y_sand", -15.0], [0.3, "c_glint", -15.0]] if opening else [[0.0, "y_scrape", -17.0], [0.1, "y_sand", -9.0], [0.34, "c_flump", -10.0], [0.52, "c_flump", -14.0]]


static func ease_of(_kind: String, opening: bool, x: float) -> float:
	return smoothstep(0.0, 1.0, x) if opening else x


static func pose(_id: String, acts: Dictionary, _t: float) -> void:
	toggle(ID, acts, 1.0)


static func toggle(_id: String, acts: Dictionary, u: float) -> void:
	if _made.is_empty():   # (it came off the disk: finished_pieces.gd)
		_make_all()
	var body: Node3D = acts["Body"]
	var rising: bool = u > float(body.get_meta("sand_u", 1.0))
	body.set_meta("sand_u", u)
	var t := clampf(1.0 - u, 0.0, 1.0)
	var on := t > 0.0 and t < 1.0
	(acts["Stand"] as Node3D).visible = t <= 0.0
	for n: String in ["Heap", "Top0", "Top1", "Strewn", "Clods"]:
		(acts[n] as Node3D).visible = t > 0.0
	(acts["Fall"] as Node3D).visible = on
	(acts["Glints"] as Node3D).visible = on and rising
	(acts["Dust"] as Node3D).visible = on and not rising
	var flag: Node3D = acts["Flag"]
	flag.transform = flag_at(t)
	if t <= 0.0:
		return
	_own(acts["Fall"], "fall").set_shader_parameter("fall", t)
	var up := risen(t)
	_own(acts["Heap"], "heap").set_shader_parameter("up", up)
	# (they come up as the heap does, on it: they used to come up through the floor, and hung under it for whoever looked from below. Dec 26)
	(acts["Strewn"] as Node3D).transform = Transform3D(Basis.from_scale(Vector3(0.8 + 0.2 * up, maxf(up, 0.02), 0.8 + 0.2 * up)), Vector3(0, 0.001, 0) if up < 1.0 else Vector3.ZERO)
	for i in 2:
		(acts["Top%d" % i] as Node3D).transform = top_at(i, t)
	_own(acts["Glints"], "glint").set_shader_parameter("go", 1.0 - t)
	_own(acts["Dust"], "dust").set_shader_parameter("go", t)
	var clods: MultiMeshInstance3D = acts["Clods"]
	if clods.multimesh == null:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _made["clod"]
		mm.instance_count = CLODS
		clods.multimesh = mm
		clods.custom_aabb = AABB(Vector3(-0.5, 0, -0.5), Vector3(1.0, 0.6, 1.0))
	for i in CLODS:
		clods.multimesh.set_instance_transform(i, clod_at(i, t))


# Its own copy of a material with a number that moves.
static func _own(mi: MeshInstance3D, name: String) -> ShaderMaterial:
	if not mi.has_meta("own"):
		mi.set_meta("own", true)
		mi.material_override = material(name).duplicate()
	return mi.material_override


# How far up the heap is.
static func risen(t: float) -> float:
	return smoothstep(0.04, 0.74, t)


static func _h(i: int, k: int) -> float:   # (0..1, always the same)
	var h := (i * 374761393 + k * 668265263 + 97) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float((h ^ (h >> 16)) & 0xffff) / 65535.0


# How high the finished heap is at a spot: a cone at the slope sand comes to rest at, humps in it where the towers went, a ragged foot.
static func heap_h(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var a := atan2(z, x)
	var rim := REACH + 0.022 * sin(a * 3.0 + 0.7) + 0.013 * sin(a * 7.0 + 2.1) + 0.006 * sin(a * 13.0)
	var s := clampf(1.0 - r / rim, 0.0, 1.0)
	var h := HEAP * s * (1.0 + 0.22 * (1.0 - s)) - 0.018 * exp(-pow(r / 0.055, 2.0))
	for i in 4:
		var c: Vector3 = TOWERS[i]
		h += [0.034, 0.02, 0.036, 0.024][i] * exp(-Vector2(x - c.x * 1.05, z - c.z * 1.05).length_squared() / 0.0042) * smoothstep(0.0, 0.14, s)
	h += (0.010 * sin(x * 31.0 + z * 17.0) * sin(z * 27.0 - x * 9.0 + 1.0) + 0.004 * sin(x * 71.0 - 2.0) * sin(z * 67.0)) * smoothstep(0.0, 0.2, s)
	return maxf(h, 0.0)


# The flag rides down on the keep, goes over and lies on the slope.
static func flag_at(t: float) -> Transform3D:
	if t <= 0.0:
		return Transform3D()
	var way := Vector3(0.80, 0.0, 0.60)
	var q := pow(clampf((t - 0.16) / 0.6, 0.0, 1.0), 1.7)
	var over := q + 0.05 * sin(clampf((t - 0.76) / 0.2, 0.0, 1.0) * PI * 2.0) * (1.0 - clampf((t - 0.76) / 0.24, 0.0, 1.0))
	var down := 2.02 * over         # (it ends up pointing down the slope)
	var tilt := Basis(Vector3.UP.cross(way).normalized(), down) * Basis(Vector3.UP, 0.9 * q)
	var foot := Vector3(0, 0.33, 0).lerp(Vector3(0.03, heap_h(0.03, 0.02) + 0.012, 0.02), smoothstep(0.0, 1.0, q))
	return Transform3D(tilt, foot - tilt * Vector3(0, 0.33, 0))


# The top of a tower: over the edge, down the side, and on its side in the sand.
static func top_at(i: int, t: float) -> Transform3D:
	var e: Array = TOPS[i]
	var c: Vector3 = TOWERS[e[0]]
	var way := (PARTS[2 + int(e[0])][3] as Vector2).normalized()
	var out := Vector3(way.x, 0.0, way.y)
	var s := clampf((t - float(e[1])) / float(e[2]), 0.0, 1.0)
	var q := s * s
	var mid := (CUT + 0.245) * 0.5
	var turn := Basis(Vector3.UP.cross(out).normalized(), float(e[4]) * q) * Basis(Vector3.UP, float(e[5]) * q)
	var rest := c + out * float(e[3])
	var to := Vector3(rest.x, heap_h(rest.x, rest.z) + 0.022, rest.z)
	var at := Vector3(c.x, mid, c.z).lerp(to, q)
	at += out * 0.05 * sin(PI * s) + Vector3.UP * 0.012 * sin(PI * clampf((s - 0.7) / 0.3, 0.0, 1.0)) * float(s < 1.0)
	return Transform3D(turn, at)   # (its mesh is made round its own middle)


# Clods: off a tower or the keep, a hop, a roll, still.
static func clod_at(i: int, t: float) -> Transform3D:
	var from := _h(i, 1) * TAU
	var tower := i % 5
	var c: Vector3 = Vector3.ZERO if tower == 4 else TOWERS[tower]
	var start := c + Vector3(cos(from), 0.0, sin(from)) * (0.085 if tower == 4 else 0.045)
	start.y = lerpf(0.09, 0.3 if tower == 4 else 0.2, _h(i, 2))
	var a := atan2(start.z, start.x) + (_h(i, 3) - 0.5) * 0.7
	var r := lerpf(0.2, 0.43, pow(_h(i, 4), 0.8))
	var size := lerpf(0.022, 0.0085, clampf(_h(i, 5) * 0.6 + (r - 0.2) * 1.7, 0.0, 1.0))
	var land := Vector3(cos(a), 0.0, sin(a)) * r
	land.y = heap_h(land.x, land.z) + size * 0.45
	var t0 := 0.03 + 0.4 * _h(i, 6)
	var s := clampf((t - t0) / (0.26 + 0.14 * _h(i, 7)), 0.0, 1.0)
	var flat := 1.0 - pow(1.0 - s, 1.5)
	var at := start.lerp(land, flat)
	at.y = lerpf(start.y, land.y, s * s) + 0.05 * _h(i, 8) * sin(PI * s)
	if s > 0.62:   # (a last little hop)
		at.y += 0.016 * sin(PI * (s - 0.62) / 0.38)
	var spin := Vector3(_h(i, 9) - 0.5, 0.3 * (_h(i, 10) - 0.5), _h(i, 11) - 0.5).normalized()
	var wide := Vector3(1.0 + 0.5 * _h(i, 12), 0.75 + 0.3 * _h(i, 13), 1.0 + 0.3 * _h(i, 14)) * size / CLOD * smoothstep(0.0, 0.08, s)
	return Transform3D(Basis(spin, (_h(i, 15) + flat * 1.2) * TAU) * Basis.from_scale(wide.max(Vector3.ONE * 0.0001)), at)


# ---------------------------------------------------------------- the shapes

# One part of the castle (PARTS) into st. All of them one after the other are the castle.
static func _part(st: SurfaceTool, i: int) -> void:
	if i == 0:
		P.lathe(st, [[0.0, 0.0, SAND], [0.3, 0.0], [0.29, 0.02], [0.27, 0.045], [0.24, 0.06], [0.0, 0.065]], Vector3.ZERO, 40)
	elif i == 1:
		# the keep, with mould rings and crenellations
		P.lathe(st, [[0.0, 0.05, WET], [0.118, 0.05], [0.116, 0.06], [0.113, 0.12], [0.119, 0.126], [0.115, 0.2], [0.121, 0.206], [0.117, 0.28],
				[0.112, 0.33], [0.0, 0.33]], Vector3(0, 0, 0), 32)
		_merlons(st, Vector3(0, 0.33, 0), 0.094, 8, Vector3(0.045, 0.045, 0.04))
	elif i < 6:
		var t: Vector3 = TOWERS[i - 2]
		P.lathe(st, [[0.0, 0.05, WET], [0.072, 0.05], [0.068, 0.12], [0.072, 0.126], [0.064, 0.21], [0.0, 0.21]], t, 22)
		_merlons(st, t + Vector3(0, 0.21, 0), 0.05, 6, Vector3(0.032, 0.035, 0.03))
	else:
		# a wall from one tower to the next, with its own merlons
		var a: Vector3 = TOWERS[i - 6]
		var b: Vector3 = TOWERS[(i - 5) % 4]
		var mid := (a + b) * 0.5
		var along := (b - a).normalized()
		var bas := Basis(along, Vector3.UP, along.cross(Vector3.UP))
		P.grp(st)
		P.hbox(st, mid + Vector3(0, 0.115, 0), Vector3(0.24, 0.13, 0.05), WET, bas)
		for j in 3:
			P.grp(st)
			P.hbox(st, mid + along * (j - 1) * 0.07 + Vector3(0, 0.195, 0), Vector3(0.034, 0.03, 0.05), WET, bas)
		P.grp0(st)


static func _merlons(st: SurfaceTool, at: Vector3, r: float, n: int, s: Vector3) -> void:
	for i in n:
		var a := TAU * (i + 0.5) / n
		var dir := Vector3(sin(a), 0, cos(a))
		P.grp(st)
		P.hbox(st, at + dir * r + Vector3(0, s.y * 0.5, 0), s, WET, Basis(Vector3.UP, a))
	P.grp0(st)


# A dark arched hollow pressed into the front wall (`gate`), slots pressed into the keep.
static func _hollows(st: SurfaceTool, gate: bool) -> void:
	if gate:
		P.into(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.05, 0.196)), func(t: SurfaceTool) -> void:
			var arch := []
			for i in 9:
				var a := PI * i / 8.0
				arch.append(Vector2(cos(a) * 0.03, -(0.055 + sin(a) * 0.03)))
			arch.append(Vector2(-0.03, 0.0))
			arch.append(Vector2(0.03, 0.0))
			arch.reverse()
			P.slab(t, arch, 0.0, 0.003, DARK))
		return
	for a: float in [0.0, PI * 0.5, PI, PI * 1.5]:
		var dir := Vector3(sin(a), 0, cos(a))
		P.grp(st)
		P.hbox(st, dir * 0.114 + Vector3(0, 0.24, 0), Vector3(0.018, 0.045, 0.01), DARK, Basis(Vector3.UP, a))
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
		# (its back too, hollow and a little under: seen from below there was no shell. Dec 26)
		var low := Vector3(0, -0.0012, 0)
		CP._tri(t, o + low, p0 + low, pm + low, col.darkened(0.12), Vector3.DOWN)
		CP._tri(t, o + low, pm + low, p1 + low, col.darkened(0.2), Vector3.DOWN)


# The seven shells: [bearing, color].
static func _shell_list() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2207
	var out := []
	for i in 7:
		var a := TAU * (i + rng.randf() * 0.5) / 7.0
		out.append([a, SHELL.lerp(PINK, rng.randf_range(0.0, 0.35))])
	return out


static func _make_all() -> void:
	var st := P.begin()
	for i in PARTS.size():
		_part(st, i)
	_made["castle"] = CP._end(st, true)
	st = P.begin()
	_hollows(st, true)
	_hollows(st, false)
	_made["gate"] = CP._end(st, true)
	# shells pressed in round the foot; the same ones lie on the heap
	var shells := P.begin()
	var strewn := P.begin()
	var n := 0
	for e: Array in _shell_list():
		var a: float = e[0]
		var dir := Vector3(sin(a), 0, cos(a))
		P.into(shells, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.9), dir * 0.27 + Vector3(0, 0.035, 0)), func(t: SurfaceTool) -> void: _shell(t, 0.022, e[1]))
		var at := dir * (0.2 + 0.13 * _h(n, 31))
		var y := heap_h(at.x, at.z)
		var up := Vector3(heap_h(at.x - 0.02, at.z) - heap_h(at.x + 0.02, at.z), 0.04, heap_h(at.x, at.z - 0.02) - heap_h(at.x, at.z + 0.02)).normalized()
		var fwd := (dir - up * dir.dot(up)).normalized()
		var lie := Basis(up.cross(fwd), up, fwd) * Basis(Vector3.UP, 5.0 * _h(n, 32)) * Basis(Vector3.RIGHT, 0.35 * (_h(n, 33) - 0.3))
		P.into(strewn, Transform3D(lie, at + Vector3(0, y, 0) + up * 0.003), func(t: SurfaceTool) -> void: _shell(t, 0.022, e[1]))
		n += 1
	_made["shells"] = CP._end(shells, true)
	_made["strewn"] = CP._end(strewn, true)
	# the flag: a stick from the keep's top, a pennant of paper
	var stick := P.begin()
	P.tube(stick, [Vector3(0, 0.3, 0), Vector3(0, 0.6, 0)], 0.005, Color(0.85, 0.72, 0.5), 8)
	_made["stick"] = CP._end(stick, true)
	var flag := P.begin()
	CP._tri(flag, Vector3(0, 0.595, 0), Vector3(0.11, 0.565, 0.005), Vector3(0, 0.525, 0), PINK, Vector3.BACK)
	_made["flag"] = CP._end(flag, true)
	_made["fall"] = _fall_mesh()
	_made["top"] = _top_mesh()
	_made["heap"] = _heap_mesh()
	_made["clod"] = _clod_mesh()
	_made["glints"] = _glint_mesh()


# The castle again, cut finer, each vertex with the part it belongs to (UV2.x).
static func _fall_mesh() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var w := PackedVector2Array()
	for i in PARTS.size() + 2:
		var st := P.begin()
		var id := i
		if i < PARTS.size():
			_part(st, i)
		else:
			_hollows(st, i == PARTS.size())
			id = 8 if i == PARTS.size() else 1
		var a := CP._end(st, false).surface_get_arrays(0)
		var av: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var an: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ac: PackedColorArray = a[Mesh.ARRAY_COLOR]
		for k in range(0, av.size(), 3):
			_cut([av[k], av[k + 1], av[k + 2]], [an[k], an[k + 1], an[k + 2]], [ac[k], ac[k + 1], ac[k + 2]], id, v, n, c, w)
	return _arrays(v, n, c, w)


# A triangle in pieces no longer than 5 cm: its longest side is halved till it fits (its neighbor does the same, so no cracks).
static func _cut(p: Array, q: Array, c: Array, id: int, v: PackedVector3Array, n: PackedVector3Array, col: PackedColorArray, w: PackedVector2Array) -> void:
	var most := 0
	var long := 0.0
	for i in 3:
		var l := (p[i] as Vector3).distance_to(p[(i + 1) % 3])
		if l > long + 1e-6:
			long = l
			most = i
	if long <= 0.05 or id == 0:
		for i in 3:
			v.append(p[i])
			n.append(q[i])
			col.append(c[i])
			w.append(Vector2(id, 0.0))
		return
	var a := most
	var b := (most + 1) % 3
	var o := (most + 2) % 3
	var mp: Vector3 = (p[a] + p[b]) * 0.5
	var mq: Vector3 = (q[a] + q[b]).normalized()
	var mc: Color = (c[a] as Color).lerp(c[b], 0.5)
	_cut([p[a], mp, p[o]], [q[a], mq, q[o]], [c[a], mc, c[o]], id, v, n, col, w)
	_cut([mp, p[b], p[o]], [mq, q[b], q[o]], [mc, c[b], c[o]], id, v, n, col, w)


static func _arrays(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, w := PackedVector2Array(), ix := PackedInt32Array()) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	if not w.is_empty():
		a[Mesh.ARRAY_TEX_UV2] = w
	if not ix.is_empty():
		a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


# What comes off a tower whole, round its own middle; broken, not cut, underneath.
static func _top_mesh() -> ArrayMesh:
	var st := P.begin()
	var mid := (CUT + 0.245) * 0.5
	P.lathe(st, [[0.0, CUT - 0.016 - mid, WET.darkened(0.06)], [0.03, CUT - 0.011 - mid], [0.055, CUT + 0.004 - mid], [0.0715, 0.126 - mid, WET], [0.064, 0.21 - mid], [0.0, 0.21 - mid]], Vector3.ZERO, 22)
	_merlons(st, Vector3(0, 0.21 - mid, 0), 0.05, 6, Vector3(0.032, 0.035, 0.03))
	return CP._end(st, true)


static func _heap_mesh() -> ArrayMesh:
	var round := 60
	var rings := 20
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for j in rings + 1:
		for i in round:
			var a := TAU * i / round
			var rim := REACH + 0.022 * sin(a * 3.0 + 0.7) + 0.013 * sin(a * 7.0 + 2.1) + 0.006 * sin(a * 13.0)
			var r := rim * pow(float(j) / rings, 0.9)
			var x := cos(a) * r
			var z := sin(a) * r
			v.append(Vector3(x, heap_h(x, z) if j < rings else 0.0, z))
			var e := 0.007
			n.append(Vector3(heap_h(x - e, z) - heap_h(x + e, z), 2.0 * e, heap_h(x, z - e) - heap_h(x, z + e)).normalized())
			# (damp where it was the inside of a wall, dry where it ran out)
			var damp := clampf(1.0 - r / REACH * 1.15 + 0.35 * sin(x * 23.0 + 1.0) * sin(z * 19.0 + 2.0), 0.0, 1.0)
			c.append(SAND.lerp(WET, damp * 0.75))
			if j < rings:
				var o := j * round
				var k := (i + 1) % round
				ix.append_array([o + i, o + round + i, o + round + k, o + i, o + round + k, o + k] if j > 0 else [o + i, o + round + i, o + round + k])
	# what it lies on, flat, the color of the castle's own foot, which it takes over from: without it one looked right through it from below (Dec 26)
	var foot := v.size()
	for i in round:
		v.append(v[rings * round + i])
		n.append(Vector3.DOWN)
		c.append(SAND)
	v.append(Vector3.ZERO)
	n.append(Vector3.DOWN)
	c.append(SAND)
	for i in round:
		ix.append_array([foot + round, foot + (i + 1) % round, foot + i])
	return _arrays(v, n, c, PackedVector2Array(), ix)


# A clod, CLOD to its side: a ball with its corners knocked about.
static func _clod_mesh() -> ArrayMesh:
	var st := P.begin()
	P.blob(st, Vector3(0, -CLOD, 0), Vector3.ONE * CLOD, SAND.lerp(WET, 0.45), 0.3, 1.3, Color(-1, 0, 0), 4)
	return CP._end(st, true)


# Little squares the shader puts where they go: UV its corner, UV2 and COLOR numbers of its own.
static func _glint_mesh() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var w := PackedVector2Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for i in 44:
		var o := v.size()
		for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(Vector3(0, 0.3, 0))
			u.append(k)
			w.append(Vector2(_h(i, 41), _h(i, 42)))
			c.append(Color(_h(i, 43), _h(i, 44), (i + 0.5) / 44.0))
		ix.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_TEX_UV2] = w
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


# ---------------------------------------------------------------- the materials

static func material(n: String) -> Material:
	if not _mats.has(n):
		var B: GDScript = load("res://scripts/sandbox_props.gd")
		if not n in ["fall", "heap", "glint", "dust"]:
			return B.material(n)
		var code := _lf(B.SAND_SHADER)
		match n:
			"fall": code = code.replace(_lf(STILL), "").replace(FIRST, slump_code() + FIRST).replace(LAST, _lf(CRUMBLING) + LAST)
			"heap": code = code.replace(_lf(STILL), COMING_UP)
			"glint": code = GLINT
			"dust": code = DUST
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = code
		if n == "dust":
			m.render_priority = 1
		_mats[n] = m
	return _mats[n]


# (a script's own line ends are the checkout's)
static func _lf(code: String) -> String:
	return code.replace("\r", "")


# (fx_warmup.gd draws each once behind the menus)
static func materials() -> Array:
	return ["sand", "fall", "heap", "glint", "dust"].map(func(n: String) -> Material: return material(n))


# The places in sandbox_props.gd's SAND_SHADER where something else goes (once each: tests/test_sandcastle.gd).
const STILL := """void vertex() {
	obj = VERTEX;
}
"""
const FIRST := "void fragment() {\n"
const LAST := "	bump(h, n, VERTEX);\n"


static func slump_code() -> String:
	var a := PackedStringArray()
	var b := PackedStringArray()
	for e: Array in PARTS:
		a.append("vec4(%.3f, %.3f, %.3f, %.3f)" % [e[0].x, e[0].y, (e[3] as Vector2).normalized().x, (e[3] as Vector2).normalized().y])
		b.append("vec3(%.3f, %.3f, %.3f)" % [e[1], e[2], e[4]])
	var cut := []
	for e: Array in TOPS:
		cut.append("id == %d" % (int(e[0]) + 2))
	return SLUMP % [PARTS.size(), PARTS.size(), ", ".join(a), PARTS.size(), PARTS.size(), ", ".join(b), " || ".join(cut), CUT]

const SLUMP := """
uniform float fall = 0.0;    // 0 as it was built .. 1 gone under in the heap
varying float going;         // how far this part has got
varying flat float off;      // (its top has come off: Act_Top)
const vec4 PLACE[%d] = vec4[%d](%s);   // where a part stands, which way it leans
const vec3 WAY[%d] = vec3[%d](%s);     // how tall, when it goes, how far it leans
void vertex() {
	obj = VERTEX;
	int id = int(UV2.x + 0.5);
	vec4 a = PLACE[id];
	vec3 b = WAY[id];
	going = clamp((fall - b.y) / (0.86 - b.y), 0.0, 1.0);
	off = (%s) ? 1.0 : 0.0;
	if (off > 0.5 && fall > 0.0) {
		VERTEX.y = min(VERTEX.y, %.3f);
	}
	if (id == 0) {
		VERTEX.y *= 1.0 - going;
		VERTEX.xz *= 1.0 - 0.12 * going;
	} else {
		float q = going * going * (1.6 - 0.6 * going);     // slowly, then all at once
		vec3 foot = vec3(a.x, 0.05, a.y);
		vec3 r = VERTEX - foot;
		float f = clamp(r.y / b.x, 0.0, 1.0);
		// it goes soft: its top runs down its sides and what it was is a cone, wide at the foot; lumps of it slide a little apart
		vec3 lump = vec3(n3(obj * 15.0 + 3.0), n3(obj * 15.0 + 41.0), n3(obj * 15.0 + 83.0)) - 0.5;
		r.xz *= 1.0 + q * mix(0.85, -0.80, pow(f, 0.65));
		r.y *= 1.0 - 0.62 * q;
		float w = b.z * q * (0.3 + 0.7 * f);
		float along = dot(r.xz, a.zw);
		vec2 side = r.xz - a.zw * along;
		float up = r.y;
		r.xz = side + a.zw * (along * cos(w) + up * sin(w));
		r.y = up * cos(w) - along * sin(w) * 0.6;
		r += lump * 0.052 * smoothstep(0.0, 0.3, going);
		COLOR = mix(COLOR, vec4(0.88, 0.77, 0.55, 1.0), 0.75 * q);     // (dry sand, from inside)
		VERTEX = foot + r;
		VERTEX.y -= 0.16 * smoothstep(0.62, 1.0, going);
	}
	VERTEX.y = max(VERTEX.y, 0.001);
}
"""

# Broken faces on it once it moves, and grains running off its edges.
const CRUMBLING := """	if (going > 0.0) {
		vec3 broken = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		broken *= sign(dot(broken, VIEW)) + 0.001;
		n = normalize(mix(n, broken, smoothstep(0.0, 0.2, going) * 0.38));
		if (h3(p * 110.0) < smoothstep(0.7, 1.0, going) * 0.8) {
			discard;
		}
	}
"""

const COMING_UP := """
uniform float up = 1.0;      // how far up it has come
void vertex() {
	obj = VERTEX + vec3(0.0, (1.0 - up) * 0.3, 0.0);   // (its grains run down it as it comes)
	VERTEX.y *= up;
	VERTEX.xz *= 0.8 + 0.2 * up;
	NORMAL = normalize(vec3(NORMAL.x * up, NORMAL.y, NORMAL.z * up));
}
"""

# Sparks of gold, one in four an ember, that run up round it as it is put back together.
const GLINT := """
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform float go = 0.0;      // 0 a heap .. 1 standing
varying vec3 tint;
varying float lit;
void vertex() {
	float t = clamp((go - 0.5 * COLOR.r) / 0.5, 0.0, 1.0);
	float a = UV2.x * 6.2832 + t * (2.2 + 2.6 * UV2.y);
	float r = mix(0.36, 0.05 + 0.24 * COLOR.g, smoothstep(0.0, 1.0, t));
	vec3 at = vec3(cos(a) * r, mix(0.02, 0.16 + 0.5 * UV2.y, t * t * (3.0 - 2.0 * t)), sin(a) * r);
	lit = sin(3.14159 * t) * (0.55 + 0.45 * sin(TIME * 23.0 + COLOR.b * 97.0));
	tint = COLOR.b > 0.75 ? vec3(1.0, 0.16, 0.03) : mix(vec3(1.0, 0.62, 0.14), vec3(1.0, 0.86, 0.46), COLOR.g);
	float size = mix(0.016, 0.034, COLOR.g) * length(MODEL_MATRIX[0].xyz) * step(0.001, t) * step(t, 0.999);
	vec4 eye = MODELVIEW_MATRIX * vec4(at, 1.0);
	eye.xy += (UV * 2.0 - 1.0) * size;
	POSITION = PROJECTION_MATRIX * eye;
}
void fragment() {
	vec2 q = abs(UV * 2.0 - 1.0);
	float d = length(q);
	float star = exp(-d * d * 22.0) * 1.4 + max(0.0, 1.0 - d) * (exp(-q.x * 26.0) + exp(-q.y * 26.0)) * 0.55;
	ALBEDO = tint * star * lit * 1.5;
}
"""

# A little dust at its foot as it goes down.
const DUST := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float go = 0.0;      // 0 standing .. 1 a heap
varying float thick;
varying flat float seed;
void vertex() {
	float t = clamp((go - 0.12 - 0.3 * COLOR.r) / 0.55, 0.0, 1.0);
	float a = UV2.x * 6.2832;
	vec3 at = vec3(cos(a), 0.0, sin(a)) * mix(0.16, 0.34 + 0.12 * UV2.y, sqrt(t));
	at.y = 0.04 + 0.09 * t * COLOR.g;
	thick = sin(3.14159 * sqrt(t)) * 0.3;
	seed = COLOR.b * 40.0;
	float size = COLOR.b < 0.42 ? mix(0.05, 0.15, sqrt(t)) * length(MODEL_MATRIX[0].xyz) * step(0.001, t) * step(t, 0.999) : 0.0;
	vec4 eye = MODELVIEW_MATRIX * vec4(at, 1.0);
	eye.xy += (UV * 2.0 - 1.0) * size;
	POSITION = PROJECTION_MATRIX * eye;
	NORMAL = normalize(mat3(MODELVIEW_MATRIX) * vec3(0.0, 1.0, 0.0));
}
float h2(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + 32768);
	uint h = q.x * 1597334677u ^ q.y * 3812015801u;
	h = (h ^ (h >> 16u)) * 2246822519u;
	return float(h ^ (h >> 13u)) / 4294967295.0;
}
float n2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float puff = smoothstep(1.0, 0.1, length(q) + (n2(UV * 4.0 + seed) - 0.5) * 0.9) * smoothstep(1.0, 0.7, length(q));
	ALBEDO = vec3(0.68, 0.53, 0.29);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = puff * thick;
}
"""
