# Marble for terraced gardens (Dec 23 2026: the map Cloud Nine): what faces a terrace 1.5 m high, all of one family. Four kinds:
#   garden_wall      a retaining wall, front +z, its back (z = -0.3) against the terrace: molded foot, three framed panels with a golden line
#                    let in, a golden spray of feathers in the middle one, dentils, a rounded coping. Looks: plain; a flower trough along
#                    the coping; climbing white roses; hellish basalt with ember lines.
#   garden_steps     five steps (0.3 m up, 0.42 m deep) between two low cheek walls that roll into a scroll at the foot.
#   gilt_balustrade  a marble curb and handrail, between them a golden panel: a winged halo with vine scrolls either side, the same behind.
#   garden_pier      covers every joint: from the lower floor up past the terrace to just over the handrail, then a finial.
# How they join (heights from the lower floor; every piece's middle line, z = 0, is the same line): foot 0 to 0.24; golden bead 1.26;
# coping 1.35 to 1.52, top flat; a balustrade stands on the coping (y = 1.52): its handrail runs 2.35 to 2.47, where the pier's cap starts
# and where its groove is.
# Shapes: marble_garden_shapes.gd; what grows: marble_garden_blooms.gd. Marble, gold: cloud_houses.gd's materials (as the Pearly Gates);
# basalt and embers: fountains.gd's; plants: flora.gd's; the pier's hellish flame: flame_fx.gd's. One mesh a kind and look, shared by all copies.
extends RefCounted

const PG = preload("res://scripts/playground.gd")
const CH = preload("res://scripts/cloud_houses.gd")
const FT = preload("res://scripts/fountains.gd")
const Flora = preload("res://scripts/flora.gd")
const FlameFX = preload("res://scripts/flame_fx.gd")
const S = preload("res://scripts/marble_garden_shapes.gd")
const Blooms = preload("res://scripts/marble_garden_blooms.gd")

const KINDS := {"garden_wall": "Marble garden wall", "garden_steps": "Marble steps", "gilt_balustrade": "Golden balustrade", "garden_pier": "Marble pier with a golden finial"}
const SIZES := {"garden_wall": Vector3(3.0, 1.52, 0.6), "garden_steps": Vector3(3.4, 1.5, 2.1), "gilt_balustrade": Vector3(3.0, 0.95, 0.3), "garden_pier": Vector3(0.72, 3.1, 0.72)}   # x, y, z in metres; origin = bottom middle, front +z
const LOOKS := {"garden_wall": ["Plain panels, gold line", "Flower trough, yellow blossom", "Climbing white roses", "Hellish: basalt"], "garden_steps": ["White marble", "Rose marble", "Hellish: basalt"], "gilt_balustrade": ["Gold and marble", "Rose gold and rose marble", "Hellish: brass and basalt"], "garden_pier": ["Orb", "Flower urn", "Winged halo", "Hellish: horned flame"]}

# stone / field (inside the panels) / dark (the foot); metal; line (what is let into the stone). Basalt's alpha: 0 = its cracks glow fully.
const WHITE := {"stone": "marble", "c": Color(0.96, 0.95, 0.93), "field": Color(0.965, 0.945, 0.905), "dark": Color(0.92, 0.905, 0.88), "metal": Color(0.96, 0.8, 0.42), "line": "gilt", "lc": Color(0.96, 0.8, 0.42)}
const ROSE := {"stone": "marble", "c": Color(0.95, 0.81, 0.79), "field": Color(0.95, 0.84, 0.83), "dark": Color(0.9, 0.75, 0.74), "metal": Color(0.93, 0.7, 0.58), "line": "gilt", "lc": Color(0.93, 0.7, 0.58)}
const HELL := {"stone": "basalt", "c": Color(0.29, 0.27, 0.28, 0.8), "field": Color(0.21, 0.19, 0.2, 0.3), "dark": Color(0.2, 0.18, 0.19, 0.7), "metal": Color(0.72, 0.5, 0.24), "line": "ember", "lc": Color(1.0, 0.32, 0.08), "hell": true}

const FACE := 0.2        # the wall's face (z)
const TROUGH := 1.06     # half the flower trough's length (it hangs between the piers)
const COPE := 1.52       # the coping's top
const TOP := 2.55        # the pier's shaft, cap and all

static var _built := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func cats(_kind: String) -> Array:
	return ["Fences/pillars/walls", "Heavenly garden"]


# Every material a piece here may use (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	var out := []
	for b in ["marble", "gilt", "basalt", "ember", "plants", "flame"]:
		out.append(material(b))
	return out


static func material(bucket: String) -> Material:
	match bucket:
		"basalt": return FT.mat(2)
		"ember": return FT.mat(6)
		"plants": return Flora.material()
		"flame": return FlameFX.material("hell")
	return CH.material(bucket)


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, LOOKS[kind].size() - 1)
	var key := "%s_%d" % [kind, look]
	if not _built.has(key):
		_built[key] = _build(kind, look)
	var d: Dictionary = _built[key]
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	root.set_meta("marble_garden", kind)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = d["mesh"]
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in d["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	var ns := Dusk.new()
	ns.name = "Dusk"
	root.add_child(ns)
	return root


# Tells the shared gold how dark it is, as cloud_houses.gd's NightSync does; there may be a hundred of these pieces on a map, so only one
# of them listens, and hands over to another when it goes.
class Dusk extends CH.NightSync:
	static var _on_duty: Node

	func _enter_tree() -> void:
		mats = CH.night_materials()
		add_to_group("marble_garden_dusk")
		var free := not is_instance_valid(_on_duty) or not _on_duty.is_inside_tree()
		if free:
			_on_duty = self
		set_process(free)

	func _ready() -> void:   # (the engine turns _process on just before this)
		set_process(_on_duty == self)

	func _exit_tree() -> void:
		if _on_duty != self:
			return
		_on_duty = null
		for n: Node in get_tree().get_nodes_in_group("marble_garden_dusk"):
			if n != self and not n.is_queued_for_deletion():
				_on_duty = n
				n.set_process(true)
				return


static func _build(kind: String, look: int) -> Dictionary:
	var k := PG.Kit.new()
	var b := Flora.Bag.new()
	match kind:
		"garden_wall": _wall(k, b, HELL if look == 3 else WHITE, look)
		"garden_steps": _steps(k, [WHITE, ROSE, HELL][look])
		"gilt_balustrade": _balustrade(k, [WHITE, ROSE, HELL][look])
		"garden_pier": _pier(k, b, HELL if look == 3 else WHITE, look)
	var mesh := ArrayMesh.new()
	var names: Array = k.sts.keys()
	names.sort()
	for n: String in names:
		var st: SurfaceTool = k.sts[n]
		if n != "flame":
			st.index()
			st.generate_normals()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(n))
	if not b.v.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.mesh().surface_get_arrays(0))
		mesh.surface_set_material(mesh.get_surface_count() - 1, material("plants"))
	return {"mesh": mesh, "shapes": k.shapes}


static func _solid(k, x: float, y0: float, y1: float, z0: float, z1: float) -> void:
	k.box_shape(Vector3(0, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x, y1 - y0, z1 - z0))


static func _shift(p: Vector3, bas := Basis()) -> Transform3D:
	return Transform3D(bas, p)


# ---------------------------------------------------------------- the wall

# The coping from its underside out, round its nose and onto its top, for a front that stands `z` out.
static func _nose(z: float) -> Array:
	return [[z - 0.014, 1.35, true], [z, 1.368, true], [z, 1.462], [z - 0.008, 1.493], [z - 0.028, 1.513], [z - 0.058, COPE]]


static func _foot(face: float, z: float) -> Array:
	var d := z - face
	return [[z, 0.0], [z, 0.128], [z - 0.011, 0.14, true], [z - 0.011, 0.151, true], [z - d * 0.15 - 0.006, 0.166, true], [face + d * 0.6, 0.187], [face + d * 0.32, 0.2], [face + d * 0.14, 0.218], [face + 0.009, 0.236], [face, 0.24, true]]


# A marble frame on a face and the golden line inside it, its corners scooped.
static func _panel(k, P: Dictionary, xf: Transform3D, c: Vector2, half: Vector2, scoop: float, n: int, gap := 0.036, w := 0.017, rings := [[0.0, -0.004], [0.007, 0.024], [0.027, 0.03], [0.05, -0.004]]) -> void:
	S.frame(k, k.st(P["stone"]), xf, S.rect(c, half), rings, P["c"])
	S.inlay(k, k.st(P["line"]), xf, S.rect(c, half - Vector2.ONE * (0.05 + gap), scoop, n), w, P["lc"])


static func _wall(k, b: Flora.Bag, P: Dictionary, look: int) -> void:
	var st: SurfaceTool = k.st(P["stone"])
	var g: SurfaceTool = k.st("gilt")
	var trough := look == 1
	var foot := _foot(FACE, 0.3)
	foot[0].append_array([true, P["dark"]])
	foot[4] = [foot[4][0], foot[4][1], true, P["c"]]
	foot[-1].append(P["field"])
	var back := [[-0.3, COPE, true], [-0.3, 0.0, true], [0.3, 0.0, true]]
	var plain := foot + [[FACE, 1.272, true, P["c"]], [0.222, 1.278, true], [0.222, 1.345, true]] + _nose(0.3) + back
	var runs := [[-1.5, 1.5]]
	if trough:   # between the piers the coping swells into a trough: a belly on the face, a fascia, a lip, soil behind it
		runs = [[-1.5, -TROUGH], [TROUGH, 1.5]]
		S.run(k, st, foot + [[FACE, 1.07, true, P["c"]], [0.218, 1.078, true], [0.218, 1.092, true], [0.232, 1.125], [0.275, 1.17], [0.325, 1.21], [0.352, 1.25], [0.357, 1.285],
				[0.373, 1.292, true], [0.373, 1.322, true], [0.365, 1.33, true], [0.365, 1.45, true], [0.374, 1.458, true], [0.376, 1.49], [0.368, 1.512], [0.355, COPE], [0.318, COPE, true], [0.313, 1.49, true],
				[0.19, 1.49, true], [0.19, COPE, true]] + back, -TROUGH, TROUGH, P["c"])
		S.run(k, k.st(P["line"]), [[0.361, 1.373], [0.376, 1.39], [0.361, 1.407]], -TROUGH, TROUGH, P["lc"])
		S.run(k, g, [[0.196, 1.044], [0.213, 1.054], [0.196, 1.064]], -TROUGH, TROUGH, P["metal"])
	for r: Array in runs:
		S.run(k, st, plain, r[0], r[1], P["c"])
		S.run(k, g, [[0.196, 1.248], [0.215, 1.259], [0.196, 1.27]], r[0], r[1], P["metal"])
	for i in 30:   # dentils under the coping
		var x := -1.45 + 0.1 * i
		if trough and absf(x) < TROUGH + 0.03:
			continue
		var a := Vector3(x - 0.027, 1.288, 0.268)
		var e := Vector3(x + 0.027, 1.358, 0.219)
		k.grp(st)
		S.quad(k, st, a, Vector3(e.x, a.y, a.z), Vector3(e.x, e.y, a.z), Vector3(a.x, e.y, a.z), P["c"], Vector3.BACK)
		k.grp(st)
		S.quad(k, st, a, Vector3(e.x, a.y, a.z), Vector3(e.x, a.y, e.z), Vector3(a.x, a.y, e.z), P["dark"], Vector3.DOWN)
		for x1: float in [a.x, e.x]:
			k.grp(st)
			S.quad(k, st, Vector3(x1, a.y, a.z), Vector3(x1, e.y, a.z), Vector3(x1, e.y, e.z), Vector3(x1, a.y, e.z), P["dark"], Vector3(x1 - x, 0, 0))
	var face := _shift(Vector3(0, 0, FACE))
	var cy := 0.655 if trough else 0.755
	var hy := 0.3 if trough else 0.4
	_panel(k, P, face, Vector2(0, cy), Vector2(0.5, hy), 0.075, 4)
	for s: float in [-1.0, 1.0]:
		_panel(k, P, face, Vector2(s * 0.81, cy), Vector2(0.235, hy), 0.045, 3)
	if look != 2:
		_spray(k, g, _shift(Vector3(0, cy - 0.03, FACE), Basis.from_scale(Vector3.ONE * (0.8 if trough else 1.0))), P)
		for s: float in [-1.0, 1.0]:
			_sprig(k, g, _shift(Vector3(s * 0.81, cy - 0.02, FACE), Basis.from_scale(Vector3.ONE * (1.0 if trough else 1.35))), P["metal"], P.has("hell"))
	_solid(k, 3.0, 0.0, 0.14, -0.3, 0.3)
	_solid(k, 3.0, 0.0, 1.4, -0.3, FACE)
	_solid(k, 3.0, 1.35, COPE, -0.3, 0.3)
	if trough:
		_solid(k, TROUGH * 2.0, 1.24, COPE, -0.3, 0.37)
		Blooms.trough(b, TROUGH - 0.005, 0.19, 0.365, COPE)
		Blooms.tuck(b, 0.36, FACE + 0.25)
	elif look == 2:
		Blooms.climbing(b, FACE, 0.3, 0.3, COPE)
		Blooms.tuck(b, 0.34, FACE + 0.25)


# A wing in relief or in the open, spreading toward +x of `side`: the arm's three points, then its feathers from the tip in, each
# [where on the arm, angle, length, width]. Every feather is a little thicker than the next one in, so they lie over each other.
static func _wing(k, g: SurfaceTool, side: Transform3D, arm: Array, feathers: Array, M: Color, h: float, both: bool, feather: bool, segs := 5) -> void:
	S.ridge(k, g, side, arm, [0.03, 0.044, 0.03], [h + 0.006, h + 0.008, h + 0.004], M, both)
	var n := feathers.size()
	for i in n:
		var q: Array = feathers[i]
		var t: float = q[0]
		var at: Vector2 = (arm[0] as Vector2).lerp(arm[1], t * 2.0) if t < 0.5 else (arm[1] as Vector2).lerp(arm[2], t * 2.0 - 1.0)
		S.leaf(k, g, side, at, deg_to_rad(q[1]), q[2], q[3], h - 0.0014 * i, 0.42 if feather else 0.95, M, both, feather, segs)


# The middle panel's relief: a small halo, feathers sweeping away from it either side, a drop above and below. Hell: horns and tongues of flame.
static func _spray(k, g: SurfaceTool, xf: Transform3D, P: Dictionary) -> void:
	var M: Color = P["metal"]
	var hell := P.has("hell")
	S.bar(k, g, xf, S.spiral(Vector2(0, 0.03), 0.07, 0.07, 0.0, TAU * 13.0 / 14.0, 13), 0.024, 0.024, M, false, 1.0, true)
	S.ball(k, g, xf, Vector2(0, 0.03), 0.028, 0.026, M, 0.0, 4, 8)
	for s: float in [-1.0, 1.0]:
		if hell:
			var way := func(deg: float) -> float:
				return deg_to_rad(deg) if s > 0.0 else PI - deg_to_rad(deg)
			S.leaf(k, g, xf, Vector2(s * 0.085, 0.0), way.call(-28.0), 0.52, 0.085, 0.034, s * 2.1, M, false, false, 9)
			S.leaf(k, g, xf, Vector2(s * 0.07, 0.08), way.call(48.0), 0.24, 0.06, 0.026, s * 0.9, M, false, false, 5, 0.003)
			S.leaf(k, g, xf, Vector2(s * 0.05, -0.05), way.call(-62.0), 0.2, 0.05, 0.022, s * 0.8, M, false, false, 4, 0.002)
			continue
		var side := xf * Transform3D(Basis(Vector3(s, 0, 0), Vector3.UP, Vector3.BACK), Vector3.ZERO)
		_wing(k, g, side, [Vector2(0.068, 0.0), Vector2(0.13, 0.085), Vector2(0.215, 0.125)], [[1.0, 14.0, 0.18, 0.052], [0.86, -1.0, 0.2, 0.054], [0.7, -16.0, 0.2, 0.054], [0.52, -32.0, 0.185, 0.052], [0.32, -50.0, 0.16, 0.048], [0.12, -68.0, 0.12, 0.042]], M, 0.024, false, true)
	S.leaf(k, g, xf, Vector2(0, 0.118), PI * 0.5, 0.13, 0.05, 0.024, 0.0, M, false, false, 4, 0.005)
	S.leaf(k, g, xf, Vector2(0, -0.055), -PI * 0.5, 0.17, 0.05, 0.024, 0.0, M, false, false, 4, 0.005)


# The same, small and upright: a halo between feathers sweeping up, a leaf standing on it. `small`: one pair of feathers (the piers).
static func _sprig(k, g: SurfaceTool, xf: Transform3D, M: Color, hell := false, small := false) -> void:
	var n := 10 if small else 12
	S.bar(k, g, xf, S.spiral(Vector2.ZERO, 0.036, 0.036, PI * 0.5, TAU * (n - 1) / n, n - 1), 0.016, 0.017, M, false, 1.0, true)
	for s: float in [-1.0, 1.0]:
		var side := xf * Transform3D(Basis(Vector3(s, 0, 0), Vector3.UP, Vector3.BACK), Vector3.ZERO)
		S.leaf(k, g, side, Vector2(0.03, 0.0), deg_to_rad(33.0), 0.135, 0.042, 0.018, 1.05, M, false, not hell, 4, 0.004)
		if not small:
			S.leaf(k, g, side, Vector2(0.024, -0.026), deg_to_rad(-12.0), 0.12, 0.036, 0.014, 1.3, M, false, not hell, 4)
	S.leaf(k, g, xf, Vector2(0, 0.032), PI * 0.5, 0.165, 0.046, 0.022, 0.0, M, false, false, 3, 0.006)
	if not small:
		S.leaf(k, g, xf, Vector2(0, -0.032), -PI * 0.5, 0.12, 0.036, 0.02, 0.0, M, false, false, 3, 0.006)


# ---------------------------------------------------------------- the steps

const STEP_UP := 0.3
const STEP_IN := 0.42
const STEP_FOOT := 1.05
const CHEEK_X := 1.55      # a cheek wall's middle; 0.3 wide


static func _steps(k, P: Dictionary) -> void:
	var st: SurfaceTool = k.st(P["stone"])
	var ln: SurfaceTool = k.st(P["line"])
	var hw := 1.425   # (5 mm into the cheeks)
	for i in 5:
		var f := STEP_FOOT - STEP_IN * i
		var y0 := STEP_UP * i
		var y := y0 + STEP_UP
		var next := -STEP_FOOT if i == 4 else f - STEP_IN - 0.025
		S.run(k, st, [[f - 0.025, y0, true, P["field"]], [f - 0.025, y - 0.056, true, P["c"]], [f - 0.01, y - 0.044, true], [f - 0.01, y - 0.034, true], [f, y - 0.026, true], [f, y - 0.012], [f - 0.006, y - 0.003], [f - 0.016, y], [f - 0.075, y, true]], -hw, hw, P["c"], false)
		S.run(k, ln, [[f - 0.075, y], [f - 0.091, y]], -hw, hw, P["lc"] if not P.has("hell") else Color(0.75, 0.2, 0.05), false)
		S.run(k, st, [[f - 0.091, y], [next, y]], -hw, hw, P["c"] if i % 2 == 0 else (P["c"] as Color).lerp(P["field"], 0.6), false)
		var riser := _shift(Vector3(0, y0 + 0.124, f - 0.025))
		S.inlay(k, ln, riser, S.rect(Vector2.ZERO, Vector2(1.27, 0.082), 0.032, 2), 0.013, P["lc"], 0.006)
		_lozenge(k, k.st("gilt"), riser, P)
		_solid(k, hw * 2.0, 0.0 if i == 0 else y0 - 0.05, y, -STEP_FOOT, f)
	k.grp(st)   # the back, against the terrace
	S.quad(k, st, Vector3(-hw, 0, -STEP_FOOT), Vector3(hw, 0, -STEP_FOOT), Vector3(hw, STEP_UP * 5.0, -STEP_FOOT), Vector3(-hw, STEP_UP * 5.0, -STEP_FOOT), P["dark"], Vector3.FORWARD)
	var line := _cheek_line()
	for s: float in [-1.0, 1.0]:
		_cheek(k, P, s, line)


# The middle of a riser: a stud between two leaves lying level.
static func _lozenge(k, g: SurfaceTool, xf: Transform3D, P: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		S.leaf(k, g, xf, Vector2(s * 0.03, 0), 0.0 if s > 0.0 else PI, 0.2, 0.05, 0.014, 0.0, P["metal"], false, not P.has("hell"), 4)
	S.ball(k, g, xf, Vector2.ZERO, 0.024, 0.02, P["metal"], 0.0, 3, 6)


const ROLL := Vector2(0.76, 0.29)   # the scroll's middle (z, y)
const ROLL_R := 0.29
const CHEEK_TOP := 1.72


# A cheek wall's top from the terrace down (z, y), and which way is up at each point: level, the slope of the steps, round the scroll.
static func _cheek_line() -> Array:
	var m := STEP_UP / STEP_IN
	var tilt := atan(m)
	var up := Vector2(sin(tilt), cos(tilt))
	var t := ROLL + up * ROLL_R
	var zi := t.x - (CHEEK_TOP - t.y) / m
	var r := 0.5
	var cut := r * tan(tilt * 0.5)
	var out := [[Vector2(-STEP_FOOT, CHEEK_TOP), Vector2(0, 1)]]
	var c := Vector2(zi - cut, CHEEK_TOP - r)
	for i in 5:
		var a := tilt * i / 4.0
		var n := Vector2(sin(a), cos(a))
		out.append([c + n * r, n])
	for i in 11:
		var a := lerpf(tilt, PI, i / 10.0)
		var n := Vector2(sin(a), cos(a))
		out.append([ROLL + n * ROLL_R, n])
	return out


static func _cheek(k, P: Dictionary, s: float, line: Array) -> void:
	var st: SurfaceTool = k.st(P["stone"])
	var x0 := s * CHEEK_X
	# the coping: [across, up from the line, crisp]
	var prof := [[-0.127, -0.075], [-0.142, -0.066], [-0.15, -0.05, true], [-0.15, -0.024], [-0.14, -0.007], [-0.118, 0.0], [0.118, 0.0, true], [0.14, -0.007, true], [0.15, -0.024], [0.15, -0.05], [0.142, -0.066, true], [0.127, -0.075]]
	var at := func(i: int, j: int) -> Vector3:
		var p: Vector2 = line[i][0]
		var n: Vector2 = line[i][1]
		var h: float = prof[j][1]
		return Vector3(x0 + float(prof[j][0]), maxf(p.y + n.y * h, 0.0), p.x + n.x * h)
	k.grp(st)
	for j in prof.size() - 1:
		if prof[j].size() > 2:
			k.grp(st)
		var e := Vector2(float(prof[j + 1][0]) - float(prof[j][0]), float(prof[j + 1][1]) - float(prof[j][1]))
		for i in line.size() - 1:
			var n: Vector2 = ((line[i][1] as Vector2) + (line[i + 1][1] as Vector2)).normalized()
			S.quad(k, st, at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1), P["c"], Vector3(-e.y, n.y * e.x, n.x * e.x))
	var ln: SurfaceTool = k.st(P["line"])
	for x: float in [x0 - 0.088, x0 + 0.088]:   # two golden lines let into it
		for sx: float in [-1.0, 1.0]:
			k.grp(ln)
			for i in line.size() - 1:
				var q := []
				for j in [i, i + 1]:
					var p: Vector2 = line[j][0]
					var n: Vector2 = line[j][1]
					for e: Vector2 in [Vector2(sx * 0.008, -0.004), Vector2(0.0, 0.006)]:
						q.append(Vector3(x + e.x, p.y + n.y * e.y, p.x + n.x * e.y))
				var up: Vector2 = line[i][1]
				S.quad(k, ln, q[0], q[2], q[3], q[1], P["lc"], Vector3(sx, up.y, up.x))
	for e: Array in [[0, Vector3.FORWARD], [line.size() - 1, Vector3.FORWARD]]:
		k.grp(st)
		for j in range(1, prof.size() - 1):
			S.tri(k, st, at.call(e[0], 0), at.call(e[0], j), at.call(e[0], j + 1), P["c"], e[1])
	# the wall under it
	var side := PackedVector2Array()
	for q: Array in line:
		side.append((q[0] as Vector2) - (q[1] as Vector2) * 0.05)
	side[0].x = -STEP_FOOT + 0.006
	side.append(Vector2(ROLL.x, 0.0))
	side.append(Vector2(-STEP_FOOT + 0.006, 0.0))
	var idx := Geometry2D.triangulate_polygon(side)
	for sx: float in [-1.0, 1.0]:
		var x := x0 + sx * 0.13
		k.grp(st)
		for t in range(0, idx.size(), 3):
			S.tri(k, st, Vector3(x, side[idx[t]].y, side[idx[t]].x), Vector3(x, side[idx[t + 1]].y, side[idx[t + 1]].x), Vector3(x, side[idx[t + 2]].y, side[idx[t + 2]].x), P["field"], Vector3(sx, 0, 0))
		# the scroll on it, golden, winding in to a boss; two leaves springing from it up the slope
		var xf := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(sx, 0, 0)), Vector3(x, 0, 0))
		var g: SurfaceTool = k.st("gilt")
		S.bar(k, g, xf, S.spiral(ROLL, 0.186, 0.07, deg_to_rad(150.0), -TAU * 1.42, 22, 0.9), 0.036, 0.016, P["metal"], false, 0.7)
		S.ball(k, g, xf, ROLL, 0.045, 0.02, P["metal"], 0.0, 4, 9)
		if sx == s:
			S.leaf(k, g, xf, ROLL + Vector2(-0.18, 0.13), PI - 0.75, 0.36, 0.085, 0.0185, 0.25, P["metal"], false, not P.has("hell"), 6, 0.002)
			S.leaf(k, g, xf, ROLL + Vector2(-0.2, 0.05), PI - 0.2, 0.3, 0.075, 0.018, -0.35, P["metal"], false, not P.has("hell"), 5)
			S.leaf(k, g, xf, ROLL + Vector2(-0.17, -0.08), PI + 0.3, 0.24, 0.06, 0.016, -0.3, P["metal"], false, not P.has("hell"), 5, 0.003)
			var plate := [Vector2(-0.44, 0.3), Vector2(0.14, 0.3), Vector2(0.14, 0.62), Vector2(-0.44, 1.034)]
			if s * sx < 0.0:
				plate.reverse()
			S.frame(k, st, xf, plate, [[0.0, -0.004], [0.007, 0.018], [0.024, 0.022], [0.04, -0.004]], P["c"])
			S.inlay(k, k.st(P["line"]), xf, S.inset(plate, 0.07), 0.015, P["lc"])
	k.grp(st)
	var zb := -STEP_FOOT + 0.006
	S.quad(k, st, Vector3(x0 - 0.13, 0, zb), Vector3(x0 + 0.13, 0, zb), Vector3(x0 + 0.13, CHEEK_TOP - 0.05, zb), Vector3(x0 - 0.13, CHEEK_TOP - 0.05, zb), P["dark"], Vector3.FORWARD)
	var pts := PackedVector3Array()
	for q: Array in line + [[Vector2(-STEP_FOOT, 0.0)]]:
		for x: float in [x0 - 0.15, x0 + 0.15]:
			pts.append(Vector3(x, (q[0] as Vector2).y, (q[0] as Vector2).x))
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	k.shapes.append([sh, Transform3D()])


# ---------------------------------------------------------------- the balustrade

static func _balustrade(k, P: Dictionary) -> void:
	var st: SurfaceTool = k.st(P["stone"])
	var g: SurfaceTool = k.st("gilt")
	var M: Color = P["metal"]
	var hell := P.has("hell")
	S.run(k, st, _both([[0.15, 0.0, true, P["dark"]], [0.15, 0.066, true], [0.141, 0.076, true, P["c"]], [0.141, 0.086, true], [0.128, 0.112], [0.114, 0.128], [0.111, 0.142], [0.111, 0.15, true], [0.103, 0.16, true]]), -1.5, 1.5, P["c"])
	S.run(k, st, [[-0.064, 0.83], [0.064, 0.83, true]] + _both([[0.078, 0.84, true], [0.078, 0.85, true], [0.096, 0.862, true], [0.108, 0.88], [0.108, 0.908], [0.098, 0.932], [0.08, 0.945], [0.056, 0.95]]) + [[-0.064, 0.83, true]], -1.5, 1.5, P["c"])
	S.run(k, g, [[0.036, 0.154], [0.028, 0.18, true], [0.016, 0.187, true], [-0.016, 0.187, true], [-0.028, 0.18, true], [-0.036, 0.154, true]], -1.495, 1.495, M)
	S.run(k, g, [[-0.036, 0.836], [-0.028, 0.81, true], [-0.016, 0.803, true], [0.016, 0.803, true], [0.028, 0.81, true], [0.036, 0.836, true]], -1.495, 1.495, M)
	var xf := Transform3D()
	# the middle: a halo on a stem, a star in it
	var H := Vector2(0, 0.52)
	S.bar(k, g, xf, S.spiral(H, 0.128, 0.128, 0.0, TAU * 21.0 / 22.0, 21), 0.034, 0.021, M, true, 1.0, true)
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector2(cos(a), sin(a))
		var long := 0.117 if i % 2 == 0 else 0.07
		S.ridge(k, g, xf, [H + d * 0.012, H + d * long], [0.036 if i % 2 == 0 else 0.028, 0.004 if i % 2 == 0 else 0.0], [0.0145, 0.003], M, true)
	S.leaf(k, g, xf, Vector2(0, 0.806), -PI * 0.5, 0.162, 0.055, 0.013, 0.0, M, true, false, 4)
	S.leaf(k, g, xf, Vector2(0, 0.182), PI * 0.5, 0.222, 0.07, 0.016, 0.0, M, true, false, 4)
	for s: float in [-1.0, 1.0]:
		var side := Transform3D(Basis(Vector3(s, 0, 0), Vector3.UP, Vector3(0, 0, 1)), Vector3.ZERO)
		if hell:   # horns rising from the halo, a wing of hooked blades
			S.leaf(k, g, side, Vector2(0.07, 0.63), deg_to_rad(20.0), 0.25, 0.05, 0.0225, 1.6, M, true, false, 6)
			_wing(k, g, side, [Vector2(0.12, 0.5), Vector2(0.21, 0.58), Vector2(0.33, 0.62)], [[1.0, -2.0, 0.27, 0.06], [0.8, -20.0, 0.29, 0.066], [0.6, -38.0, 0.29, 0.066], [0.36, -56.0, 0.25, 0.06], [0.1, -76.0, 0.18, 0.05]], M, 0.0175, true, false)
		else:
			_wing(k, g, side, [Vector2(0.115, 0.5), Vector2(0.2, 0.61), Vector2(0.325, 0.67)], [[1.0, 12.0, 0.27, 0.07], [0.86, -3.0, 0.29, 0.074], [0.7, -18.0, 0.29, 0.074], [0.52, -34.0, 0.26, 0.07], [0.32, -52.0, 0.21, 0.064], [0.1, -70.0, 0.15, 0.054]], M, 0.0175, true, true)
		# the vine: out along the foot from under the halo, round and into a big scroll; up from its side and over into a smaller one
		var A := Vector2(0.74, 0.392)
		var B := Vector2(1.0, 0.632)
		var vine := []
		for i in 7:
			var x := lerpf(0.03, 0.62, i / 6.0)
			vine.append(Vector2(x, 0.215 + 0.017 * sin(x * 9.0 - 0.3) * (1.0 - x)))
		vine.append_array(S.spiral(A, 0.19, 0.055, -PI * 0.5, TAU * 1.36, 23))
		S.bar(k, g, side, vine, 0.034, 0.018, M, true, 0.62)
		S.ball(k, g, side, vine[-1], 0.03, 0.026, M, 0.0, 3, 6)
		var up := [Vector2(0.905, 0.31), Vector2(0.897, 0.41), Vector2(0.877, 0.52)]
		up.append_array(S.spiral(B, 0.13, 0.045, PI, -TAU * 1.25, 18))
		S.bar(k, g, side, up, 0.03, 0.0155, M, true, 0.62)
		S.ball(k, g, side, up[-1], 0.025, 0.022, M, 0.0, 3, 6)
		S.ball(k, g, side, Vector2(1.0, 0.784), 0.03, 0.021, M, 0.0, 3, 6)
		# leaves: each springs from inside the vine and fills a corner the scrolls leave
		for q: Array in [[0.345, 0.2, 74.0, 0.16, 0.052, 0.9, 0.0125], [0.52, 0.197, 62.0, 0.235, 0.064, 0.75, 0.0135], [0.668, 0.488, 122.0, 0.2, 0.062, -0.7, 0.0135], [0.735, 0.522, 94.0, 0.255, 0.07, -0.45, 0.0115], [0.884, 0.5, 124.0, 0.24, 0.062, -0.5, 0.0145],
				[0.897, 0.32, -50.0, 0.18, 0.056, 0.75, 0.0125], [0.893, 0.36, 4.0, 0.24, 0.066, -0.6, 0.0135], [1.055, 0.567, -58.0, 0.19, 0.05, 0.9, 0.0115]]:
			S.leaf(k, g, side, Vector2(q[0], q[1]), deg_to_rad(q[2]), q[3], q[4], q[6], q[5], M, true, not hell, 3)
		for x: float in [1.155, 1.32, 1.484]:   # upright bars; a pier hides all but the first
			S.bar(k, g, side, [Vector2(x, 0.182), Vector2(x, 0.808)], 0.032, 0.0165, M, true)
	_solid(k, 3.0, 0.0, 0.16, -0.15, 0.15)
	_solid(k, 3.0, 0.1, 0.9, -0.03, 0.03)
	_solid(k, 3.0, 0.835, 0.95, -0.1, 0.1)


# A molding's front and, mirrored, its back: one line up and over.
static func _both(front: Array) -> Array:
	var out := front.duplicate(true)
	for i in range(front.size() - 1, -1, -1):
		out.append([-float(front[i][0]), front[i][1], true])
	return out


# ---------------------------------------------------------------- the pier

static func _pier(k, b: Flora.Bag, P: Dictionary, look: int) -> void:
	var st: SurfaceTool = k.st(P["stone"])
	var g: SurfaceTool = k.st("gilt")
	var M: Color = P["metal"]
	var up := 0.28
	var prof := _foot(0.3, 0.36)
	prof[0].append_array([true, P["dark"]])
	prof[4] = [prof[4][0], prof[4][1], true, P["c"]]
	prof[-1].append(P["field"])
	prof.append_array([[0.3, 1.272, true, P["c"]], [0.314, 1.278, true], [0.314, 1.345, true]])
	prof.append_array(_nose(0.36))
	prof.append_array([[0.294, COPE, true], [0.294, 1.553, true], [up, 1.57, true, P["field"]], [up, 2.345, true, P["c"]], [0.295, 2.352, true], [0.295, 2.364, true], [0.306, 2.386], [0.33, 2.402], [0.346, 2.406, true], [0.36, 2.42, true], [0.36, 2.462, true],
			[0.35, 2.47, true], [0.35, 2.479, true], [0.36, 2.487, true], [0.36, 2.515, true], [0.35, 2.54], [0.325, TOP], [0.0, TOP, true]])
	S.square(k, st, prof, P["c"])
	S.square(k, g, [[0.296, 1.248], [0.314, 1.259, true], [0.296, 1.27, true]], M)
	S.square(k, g, [[up - 0.004, 2.319], [up + 0.013, 2.33, true], [up - 0.004, 2.341, true]], M)
	for f in 4:
		var bas := Basis(Vector3.UP, f * PI * 0.5)
		var rings := [[0.0, -0.004], [0.012, 0.027], [0.046, -0.004]]
		_panel(k, P, _shift(bas.z * 0.3, bas), Vector2(0, 0.755), Vector2(0.2, 0.4), 0.026 if f % 2 == 0 else 0.0, 1, 0.026, 0.014, rings)
		_panel(k, P, _shift(bas.z * up, bas), Vector2(0, 1.945), Vector2(0.18, 0.31), 0.026, 1, 0.024, 0.013, rings)
		_sprig(k, g, _shift(bas.z * up + Vector3(0, 1.88, 0), bas), M, P.has("hell"), true)
		if f % 2 == 0:
			_sprig(k, g, _shift(bas.z * 0.3 + Vector3(0, 0.71, 0), bas * Basis.from_scale(Vector3.ONE * 1.12)), M, P.has("hell"), true)
	k.box_shape(Vector3(0, 0.07, 0), Vector3(0.72, 0.14, 0.72))
	k.box_shape(Vector3(0, 0.7, 0), Vector3(0.6, 1.4, 0.6))
	k.box_shape(Vector3(0, 1.435, 0), Vector3(0.72, 0.17, 0.72))
	k.box_shape(Vector3(0, 1.95, 0), Vector3(up * 2.0, 0.95, up * 2.0))
	k.box_shape(Vector3(0, 2.48, 0), Vector3(0.72, 0.14, 0.72))
	match look:
		1: _urn(k, b, P)
		2: _winged_halo(k, g, M)
		3: _horned_flame(k, P)
		_: _orb(k, g, M)


# A golden ball on a turned socle, a halo lying round it, a drop on top.
static func _orb(k, g: SurfaceTool, M: Color) -> void:
	k.lathe(g, [[0.19, -0.003, M], [0.19, 0.018, null, true], [0.165, 0.03, null, true], [0.1, 0.05], [0.07, 0.09], [0.098, 0.1, null, true], [0.098, 0.113, null, true], [0.07, 0.125, null, true]], 14, Vector3(0, TOP, 0))
	k.lathe(g, [[0.07, 0.118, M], [0.14, 0.17], [0.173, 0.262], [0.158, 0.34], [0.112, 0.398], [0.02, 0.434]], 20, Vector3(0, TOP, 0))
	k.lathe(g, [[0.026, 0.426, M], [0.031, 0.45], [0.018, 0.482], [0.0, 0.528]], 7, Vector3(0, TOP, 0))
	k.torus(g, Vector3(0, TOP + 0.262, 0), Vector3(0.16, 1.0, 0.1), 0.196, 0.014, M.lightened(0.15), 16, 4)
	for i in 3:   # (three pins hold the halo)
		var d := Vector3(cos(TAU * i / 3.0 + 0.5), 0, sin(TAU * i / 3.0 + 0.5))
		d = Basis(Quaternion(Vector3.UP, Vector3(0.16, 1.0, 0.1).normalized())) * d
		FT._taper(k, g, [Vector3(0, TOP + 0.262, 0) + d * 0.15, Vector3(0, TOP + 0.262, 0) + d * 0.196], [0.009, 0.007], M, 4)
	k.cyl_shape(Vector3(0, TOP + 0.21, 0), 0.17, 0.42)


# A marble urn with golden bands, full of blossom.
static func _urn(k, b: Flora.Bag, P: Dictionary) -> void:
	var st: SurfaceTool = k.st(P["stone"])
	var g: SurfaceTool = k.st("gilt")
	var at := Vector3(0, TOP, 0)
	k.lathe(st, [[0.15, -0.003, P["dark"]], [0.15, 0.028, null, true], [0.14, 0.036, P["c"], true], [0.085, 0.055], [0.058, 0.09], [0.066, 0.112, null, true], [0.11, 0.132], [0.168, 0.182], [0.196, 0.25], [0.198, 0.292], [0.186, 0.315], [0.178, 0.335, null, true],
			[0.205, 0.352, null, true], [0.222, 0.365], [0.222, 0.38], [0.21, 0.388], [0.18, 0.386, null, true], [0.165, 0.34, null, true], [0.0, 0.345, Color(0.3, 0.33, 0.16), true]], 14, at)
	k.torus(g, at + Vector3(0, 0.103, 0), Vector3.UP, 0.066, 0.012, P["metal"], 10, 3)
	k.torus(g, at + Vector3(0, 0.324, 0), Vector3.UP, 0.183, 0.011, P["metal"], 14, 3)
	for i in 8:   # golden leaves cupping the bowl
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x)
		var row := [[0.1, 0.122, 0.05], [0.176, 0.18, 0.075], [0.203, 0.245, 0.05], [0.203, 0.285, 0.0]]
		for q in 3:
			var p0: Vector3 = at + d * float(row[q][0]) + Vector3.UP * float(row[q][1])
			var p1: Vector3 = at + d * float(row[q + 1][0]) + Vector3.UP * float(row[q + 1][1])
			for e: float in [-1.0, 1.0]:
				k.grp(g)
				S.quad(k, g, p0 - d * 0.012 + side * e * float(row[q][2]) * 0.5, p1 - d * 0.012 + side * e * float(row[q + 1][2]) * 0.5, p1 + d * 0.006, p0 + d * 0.006, P["metal"], d + side * e * 0.5 - Vector3.UP * 0.3 * (1 - q))
	k.cyl_shape(at + Vector3(0, 0.193, 0), 0.215, 0.386)
	Blooms.urn(b, TOP + 0.385, 0.17)


# A halo held up between two wings, on a small socle; the wings reach along x.
static func _winged_halo(k, g: SurfaceTool, M: Color) -> void:
	k.lathe(g, [[0.17, -0.003, M], [0.17, 0.02, null, true], [0.148, 0.032, null, true], [0.09, 0.05], [0.04, 0.11], [0.058, 0.165], [0.058, 0.185], [0.0, 0.212]], 9, Vector3(0, TOP, 0))
	var xf := _shift(Vector3(0, TOP, 0))
	S.bar(k, g, xf, S.spiral(Vector2(0, 0.35), 0.128, 0.128, 0.0, TAU * 15.0 / 16.0, 15), 0.036, 0.02, M.lightened(0.1), true, 1.0, true)
	for s: float in [-1.0, 1.0]:
		var side := Transform3D(Basis(Vector3(s, 0, 0), Vector3.UP, Vector3(0, 0, 1)), Vector3(0, TOP, 0))
		var i := 0
		for q: Array in [[0.03, 0.17, 2.0, 0.2, 0.05, 0.35], [0.05, 0.18, 14.0, 0.27, 0.06, 0.45], [0.07, 0.2, 27.0, 0.31, 0.064, 0.5], [0.09, 0.225, 40.0, 0.32, 0.066, 0.5], [0.108, 0.262, 54.0, 0.29, 0.06, 0.42]]:
			S.leaf(k, g, side, Vector2(q[0], q[1]), deg_to_rad(q[2]), q[3], q[4], 0.0105 + 0.002 * i, q[5], M, true, true, 4 if i < 4 else 5)
			i += 1
	k.cyl_shape(Vector3(0, TOP + 0.1, 0), 0.15, 0.2)
	k.box_shape(Vector3(0, TOP + 0.33, 0), Vector3(0.5, 0.3, 0.05))


# A brass bowl of coals between two horns, a flame standing in it.
static func _horned_flame(k, P: Dictionary) -> void:
	var g: SurfaceTool = k.st("gilt")
	var M: Color = P["metal"]
	var at := Vector3(0, TOP, 0)
	k.lathe(g, [[0.17, -0.003, M], [0.17, 0.022, null, true], [0.14, 0.034, null, true], [0.07, 0.055], [0.052, 0.09], [0.075, 0.108, null, true], [0.14, 0.135], [0.18, 0.18], [0.186, 0.212, null, true], [0.2, 0.22, null, true], [0.2, 0.236, null, true], [0.165, 0.238, null, true], [0.14, 0.205, null, true]], 13, at)
	k.lathe(k.st("ember"), [[0.145, 0.208, Color(0.8, 0.2, 0.05)], [0.08, 0.232], [0.0, 0.226]], 9, at)
	for s: float in [-1.0, 1.0]:
		var pts := []
		var radii := []
		for i in 9:
			var t := i / 8.0
			var a := lerpf(-0.45, 1.75, t)
			pts.append(at + Vector3(s * (0.115 + 0.19 * cos(a) - 0.02), 0.3 + 0.24 * sin(a), 0))
			radii.append(0.042 * pow(1.0 - t, 0.75) * (1.0 if i % 2 == 0 else 0.86) + 0.001)
		pts[0] = at + Vector3(s * 0.15, 0.17, 0)
		FT._taper(k, k.st("basalt"), pts, radii, Color(0.2, 0.17, 0.16, 0.85), 7)
	FlameFX.add(k.st("flame"), at + Vector3(0, 0.215, 0), 0.34, 0.085, {"seed": 0.31, "wild": 0.45, "embers": 0.4})
	k.cyl_shape(at + Vector3(0, 0.12, 0), 0.19, 0.24)
	k.box_shape(at + Vector3(0, 0.36, 0), Vector3(0.56, 0.3, 0.07))
