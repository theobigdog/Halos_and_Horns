# Ladders you can climb (Ted, Dec 6 note 12: "Working ladders: free-standing and building-attached; attached ones
# extend like stairs (continue the grade, not a floating copy)").
#
#   medieval/ladder_wall    a wooden ladder fixed to a wall on iron brackets: straight up, 3 m a piece
#   dungeon/ladder_iron     an iron rung ladder let into a wall: straight up, 3 m a piece
#   medieval/ladder_lean    a wooden ladder leaning back against something: 3 m up and 0.78 m back a piece
#   medieval/ladder_step    a stepladder that stands on its own (climb it, stand on its top)
#   medieval/ladder         (KayKit's own, free-standing: climbable from either face)
#
# The extending ones are cut so that copies stack: each starts exactly where the last one stops, rails, rungs and
# all (Models.row_step uses step()), so pulling one out in Creative makes it taller, along its own slope.
#
# What makes a ladder climbable is a Marker3D in group "ladder" (marker(), added by Models.make_structure), saying
# in the piece's own space where its rungs run (base to top), how wide, how far in front of the rungs a climber's feet
# go, whether its back can be climbed too, and how far behind the top to look for somewhere to step off.
# player.gd does the climbing (_try_ladder / _climb_step); net_game's float check lets a climber off (near()).
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const P = preload("res://scripts/kitchen_parts.gd")

const BUILDERS := {
	"medieval/ladder_wall": "_build", "dungeon/ladder_iron": "_build",
	"medieval/ladder_lean": "_build", "medieval/ladder_step": "_build",
}
# For the catalog (assets/kaykit/catalog.json)
const SIZES := {
	"medieval/ladder_wall": Vector3(0.597, 3.0, 0.3), "dungeon/ladder_iron": Vector3(0.521, 3.0, 0.22),
	"medieval/ladder_lean": Vector3(0.614, 3.0, 0.875), "medieval/ladder_step": Vector3(0.601, 2.1, 0.97),
}
const LABELS := {
	"medieval/ladder_wall": "Ladder on a wall (extends up)", "dungeon/ladder_iron": "Iron wall ladder (extends up)",
	"medieval/ladder_lean": "Leaning ladder (extends up)", "medieval/ladder_step": "Stepladder (free-standing)",
}

const RISE := 3.0       # one piece of an extending ladder
const LEAN_RUN := 0.78  # ...and how far back a leaning one goes in that
const RUNG := 0.3       # rung spacing (the first 0.15 up, so stacked pieces keep it)

# The climbing data, in the piece's space: base, top (of the line the rungs run along), half width, stand (feet
# this far in front of that line, plus the climber's radius), two (either face), exits (behind the top).
const CLIMB := {
	"medieval/ladder_wall": [Vector3(0, 0, 0.1), Vector3(0, 3.0, 0.1), 0.23, 0.07, false, [0.4, 0.65, 0.95, 1.3]],
	"dungeon/ladder_iron": [Vector3(0, 0, 0.08), Vector3(0, 3.0, 0.08), 0.2, 0.05, false, [0.4, 0.65, 0.95, 1.3]],
	"medieval/ladder_lean": [Vector3(0, 0, 0.39), Vector3(0, 3.0, -0.39), 0.24, 0.07, false, [0.3, 0.55, 0.85, 1.2]],
	"medieval/ladder_step": [Vector3(0, 0, 0.44), Vector3(0, 2.1, 0.068), 0.24, 0.075, false, [0.07, 0.16]],
}


static func is_ladder(id: String) -> bool:
	return id.get_slice("/", 1).begins_with("ladder")


# How far apart stacked copies sit (Models.row_step), or ZERO for one that doesn't stack (lay those side by side).
static func step(id: String) -> Vector3:
	match id:
		"medieval/ladder_wall", "dungeon/ladder_iron": return Vector3(0, RISE, 0)
		"medieval/ladder_lean": return Vector3(0, RISE, -LEAN_RUN)
	return Vector3.ZERO


# The climbing marker for a ladder piece: size = its catalog size (unscaled), scaled = the piece's own scale.
static func marker(id: String, size: Vector3, scaled := Vector3.ONE) -> Marker3D:
	var c: Array = CLIMB.get(id, [Vector3.ZERO, Vector3(0, size.y, 0), size.x * 0.4, size.z * 0.5 + 0.03, true, [0.35, 0.6]])
	var m := Marker3D.new()
	m.name = "Ladder"
	var exits := []
	for e: float in c[5]:
		exits.append(e * scaled.z)
	m.set_meta("ladder", {"base": (c[0] as Vector3) * scaled, "top": (c[1] as Vector3) * scaled, "half_w": float(c[2]) * scaled.x,
			"stand": float(c[3]) * scaled.z, "two": c[4], "exits": exits})
	m.add_to_group("ladder")
	return m


# A ladder marker's climbing line in the world: base, top, a (unit, up the rungs), len, n (level, out of its climbing
# face), right, half_w, stand, two, exits.
static func geo(m: Node3D) -> Dictionary:
	var d: Dictionary = m.get_meta("ladder")
	var xf := m.global_transform
	var base: Vector3 = xf * (d["base"] as Vector3)
	var top: Vector3 = xf * (d["top"] as Vector3)
	var n := xf.basis * Vector3.BACK
	n.y = 0.0
	n = n.normalized() if n.length() > 0.01 else Vector3.BACK
	var right := Vector3.UP.cross(n)
	return {"base": base, "top": top, "a": (top - base).normalized(), "len": base.distance_to(top), "n": n, "right": right,
			"half_w": d["half_w"], "stand": d["stand"], "two": d["two"], "exits": d["exits"], "node": m}


# Somebody at pos is on (or right by) a ladder: the host's floating check lets them off.
static func near(tree: SceneTree, pos: Vector3, reach := 1.3) -> bool:
	if tree == null:
		return false
	for m in tree.get_nodes_in_group("ladder"):
		if not m is Node3D or (m as Node3D).global_position.distance_to(pos) > 30.0:
			continue
		var g := geo(m)
		var a: Vector3 = g["a"]
		if a.y < 0.3:
			continue
		var s := (pos.y - (g["base"] as Vector3).y) / a.y
		if s < -0.6 or s > float(g["len"]) + 2.2:
			continue
		var on: Vector3 = g["base"] + a * clampf(s, 0.0, g["len"])
		if Vector2(pos.x - on.x, pos.z - on.z).length() <= reach + float(g["half_w"]):
			return true
	return false


# ---------------------------------------------------------------- the builds

static var _masonry: GDScript


static func _m() -> GDScript:
	if _masonry == null:
		_masonry = load("res://scripts/refined_masonry.gd")
	return _masonry


static func _build(root: Node3D, id: String) -> void:
	var M := _m()
	var made: Array = RM._cached("ladder:" + id, func() -> Array:
		var k := {}
		match id:
			"medieval/ladder_wall": _wall(k)
			"dungeon/ladder_iron": _iron(k)
			"medieval/ladder_lean": _lean(k)
			"medieval/ladder_step": _stepladder(k)
		var out := []
		for mat: String in k:
			var mesh := CP._end(k[mat], true)
			if mesh.get_surface_count() > 0:
				out.append([mat, mesh])
		return out)
	for e: Array in made:
		var mi := RM._put(root, e[1], M._mat(e[0]))
		mi.name = "m_" + str(e[0])


# A post whose level cross-section is the rectangle (x0..x1, zc +- dz) at both ends, from y0 (centre zc0) to y1
# (centre zc1): a box, sheared along a slope. Its ends are level, so a copy stacked on top meets it face to face.
static func _post(st: SurfaceTool, x0: float, x1: float, dz: float, y0: float, zc0: float, y1: float, zc1: float, col: Color) -> void:
	var c := []
	for y: float in [y0, y1]:
		var z := zc0 if y == y0 else zc1
		c.append([Vector3(x0, y, z - dz), Vector3(x1, y, z - dz), Vector3(x1, y, z + dz), Vector3(x0, y, z + dz)])
	var lo: Array = c[0]
	var hi: Array = c[1]
	var slope := Vector3(0, y1 - y0, zc1 - zc0).normalized()
	for i in 4:
		var j := (i + 1) % 4
		var mid := ((lo[i] as Vector3) + (lo[j] as Vector3)) * 0.5 - Vector3((x0 + x1) * 0.5, y0, zc0)
		var out := mid - slope * mid.dot(slope)
		P.grp(st)
		CP._quad(st, lo[i], lo[j], hi[j], hi[i], col.darkened(0.03 * (i % 2)), out)
	P.grp(st)
	CP._quad(st, lo[0], lo[1], lo[2], lo[3], col.darkened(0.15), Vector3.DOWN)
	P.grp(st)
	CP._quad(st, hi[0], hi[1], hi[2], hi[3], col.darkened(0.1), Vector3.UP)
	P.grp0(st)


# A round rung through both rails at height y, its line at z, the end grain showing a hair proud of each rail.
static func _rung(st: SurfaceTool, half: float, y: float, z: float, r: float, col: Color) -> void:
	rod(st, Vector3(-half, y, z), Vector3(half, y, z), r, col)
	for sx: float in [-1.0, 1.0]:   # (a wedge driven into each end)
		P.hbox(st, Vector3(sx * (half + 0.0004), y, z), Vector3(0.002, r * 1.5, 0.004), col.darkened(0.5))


# A round rod from a to b with both ends capped (P.tube leaves its ends open).
static func rod(st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color, n := 0) -> void:
	if n <= 0:
		n = maxi(6, P.sides(r))
	var t := (b - a).normalized()
	var s := Vector3.RIGHT - t * Vector3.RIGHT.dot(t)
	if s.length() < 0.01:
		s = t.cross(Vector3.FORWARD)
	s = s.normalized()
	var u := t.cross(s)
	P.grp(st)
	for j in n:
		var d0 := s * cos(TAU * j / n) + u * sin(TAU * j / n)
		var d1 := s * cos(TAU * (j + 1) / n) + u * sin(TAU * (j + 1) / n)
		CP._quad(st, a + d0 * r, b + d0 * r, b + d1 * r, a + d1 * r, col, d0 + d1)
	for e: Array in [[a, -t], [b, t]]:
		P.grp(st)
		for j in n:
			var d0 := s * cos(TAU * j / n) + u * sin(TAU * j / n)
			var d1 := s * cos(TAU * (j + 1) / n) + u * sin(TAU * (j + 1) / n)
			CP._tri(st, e[0], (e[0] as Vector3) + d0 * r, (e[0] as Vector3) + d1 * r, col.darkened(0.12), e[1])
	P.grp0(st)


static func _wall(k: Dictionary) -> void:
	var M := _m()
	var wood: SurfaceTool = M._s(k, "wood")
	var iron: SurfaceTool = M._s(k, "iron")
	var oak: Color = Color(0.5, 0.36, 0.22)
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.26
		_post(wood, x - 0.0325, x + 0.0325, 0.05, 0.0, 0.1, RISE, 0.1, oak.darkened(0.04 if sx > 0.0 else 0.0))
		for y: float in [0.75, 2.25]:   # brackets back to the wall: a flat bar on edge, a plate on the wall, bolts
			P.hbox(iron, Vector3(x, y, -0.045), Vector3(0.012, 0.05, 0.19), M.IRON)
			P.sb(iron, Vector3(x, y, -0.145), Vector3(0.08, 0.13, 0.01), 0.0, M.IRON.darkened(0.1), Basis(), 1)
			for dy: float in [-0.042, 0.042]:
				P.sb(iron, Vector3(x, y + dy, -0.137), Vector3(0.018, 0.018, 0.008), 0.0, M.IRON.lightened(0.12), Basis(), 1)
			for f: float in [-1.0, 1.0]:   # (the bolt through the rail)
				P.sb(iron, Vector3(x + f * 0.0335, y, 0.08), Vector3(0.006, 0.022, 0.022), 0.0, M.IRON.lightened(0.1), Basis(), 1)
	var rung := oak.lightened(0.08)
	for i in int(RISE / RUNG):
		_rung(wood, 0.2935, RUNG * 0.5 + i * RUNG, 0.1, 0.02, rung.darkened(0.04 * (i % 3)))


static func _iron(k: Dictionary) -> void:
	var M := _m()
	var iron: SurfaceTool = M._s(k, "iron")
	var ir: Color = Color(0.2, 0.18, 0.17)
	var rust := Color(0.3, 0.19, 0.12)
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.227
		_post(iron, x - 0.007, x + 0.007, 0.03, 0.0, 0.08, RISE, 0.08, ir)
		for y: float in [0.75, 2.25]:   # stays back to the wall, leaded into the stone
			P.hbox(iron, Vector3(x, y, -0.02), Vector3(0.012, 0.04, 0.16), ir.darkened(0.05))   # (into the plate: it stopped 26 mm short of it)
			P.sb(iron, Vector3(x, y, -0.103), Vector3(0.07, 0.09, 0.014), 0.0, Color(0.55, 0.55, 0.53), Basis(), 1)
	for i in int(RISE / RUNG):
		var y := RUNG * 0.5 + i * RUNG
		# each rung rusty at its ends and worn bright in the middle, where hands and feet go
		rod(iron, Vector3(-0.236, y, 0.08), Vector3(-0.1, y, 0.08), 0.0145, rust.lerp(ir, 0.3 * (i % 2)), 10)
		rod(iron, Vector3(-0.1, y, 0.08), Vector3(0.1, y, 0.08), 0.0145, Color(0.42, 0.41, 0.4), 10)
		rod(iron, Vector3(0.1, y, 0.08), Vector3(0.236, y, 0.08), 0.0145, rust.lerp(ir, 0.3 * ((i + 1) % 2)), 10)


static func _lean(k: Dictionary) -> void:
	var M := _m()
	var wood: SurfaceTool = M._s(k, "wood")
	var oak: Color = Color(0.56, 0.42, 0.27)
	var z_at := func(y: float) -> float: return LEAN_RUN * 0.5 - LEAN_RUN * y / RISE
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.27
		_post(wood, x - 0.035, x + 0.035, 0.0475, 0.0, z_at.call(0.0), RISE, z_at.call(RISE), oak.darkened(0.05 if sx > 0.0 else 0.0))
	for i in int(RISE / RUNG):
		var y := RUNG * 0.5 + i * RUNG
		_rung(wood, 0.3055, y, z_at.call(y), 0.021, oak.lightened(0.06).darkened(0.04 * (i % 3)))


# A stepladder: two raking rails with flat treads, a top cap, rear legs braced across, iron spreaders and hinges.
static func _stepladder(k: Dictionary) -> void:
	var M := _m()
	var wood: SurfaceTool = M._s(k, "wood")
	var iron: SurfaceTool = M._s(k, "iron")
	var pine := Color(0.66, 0.5, 0.32)
	var top := 2.06
	var fz := func(y: float) -> float: return lerpf(0.44, 0.08, y / top)   # (the front rails' middle)
	var rz := func(y: float) -> float: return lerpf(-0.455, -0.08, y / top)
	for sx: float in [-1.0, 1.0]:
		_post(wood, sx * 0.27 - 0.0175, sx * 0.27 + 0.0175, 0.045, 0.0, fz.call(0.0), top, fz.call(top), pine.darkened(0.04))
		_post(wood, sx * 0.235 - 0.0175, sx * 0.235 + 0.0175, 0.03, 0.0, rz.call(0.0), top - 0.005, rz.call(top - 0.005), pine.darkened(0.1))
	for y: float in [0.42, 0.84, 1.26, 1.68]:   # treads: the top of each at y, housed into the rails
		var z: float = fz.call(y - 0.015)
		P.sb(wood, Vector3(0, y - 0.015, z), Vector3(0.515, 0.03, 0.11), 0.0, pine.lightened(0.05), Basis(), 1)
		for sx: float in [-1.0, 1.0]:   # (a nail head each end)
			P.sb(iron, Vector3(sx * 0.2885, y - 0.015, z), Vector3(0.004, 0.012, 0.012), 0.0, M.IRON.lightened(0.15), Basis(), 1)
	for y: float in [0.45, 1.25]:   # rear cross rails
		P.sb(wood, Vector3(0, y, rz.call(y) - 0.034), Vector3(0.501, 0.07, 0.022), 0.0, pine.darkened(0.06), Basis(), 1)
	var d0 := Vector3(-0.2, 0.5, rz.call(0.5) - 0.034)
	var d1 := Vector3(0.2, 1.2, rz.call(1.2) - 0.034)
	var dd := d1 - d0
	P.sb(wood, (d0 + d1) * 0.5, Vector3(dd.length(), 0.05, 0.018), 0.0, pine.darkened(0.1), Basis(Vector3.BACK, atan2(dd.y, dd.x)) * Basis(Vector3.RIGHT, -atan2(dd.z, Vector2(dd.x, dd.y).length())), 1)
	# the top cap, overhanging, and the hinge straps that hold the rear legs to it
	P.sb(wood, Vector3(0, 2.08, 0.0), Vector3(0.6, 0.04, 0.34), 0.008, pine.lightened(0.02), Basis(), 2)
	for sx: float in [-1.0, 1.0]:
		P.hbox(iron, Vector3(sx * 0.235, top - 0.04, rz.call(top - 0.04) - 0.031), Vector3(0.03, 0.1, 0.004), M.IRON)
		rod(iron, Vector3(sx * 0.235 - 0.016, top - 0.005, -0.12), Vector3(sx * 0.235 + 0.016, top - 0.005, -0.12), 0.008, M.IRON.lightened(0.1), 8)
		# a spreader each side: two flat links from front rail to rear leg, bent at a knuckle, a bolt at each end
		var a := Vector3(sx * 0.2925, 1.0, fz.call(1.0))
		var b := Vector3(sx * 0.2575, 1.0, rz.call(1.0))
		var mid := (a + b) * 0.5 + Vector3(sx * 0.012, -0.06, 0)
		for seg: Array in [[a, mid], [mid, b]]:
			var p0: Vector3 = seg[0]
			var p1: Vector3 = seg[1]
			var v := p1 - p0
			var bas := Basis.looking_at(v.normalized(), Vector3.UP if absf(v.normalized().y) < 0.95 else Vector3.RIGHT)
			P.hbox(iron, (p0 + p1) * 0.5, Vector3(0.004, 0.022, v.length() + 0.02), M.IRON.lightened(0.05), bas)
		for p: Vector3 in [a, mid, b]:
			rod(iron, p - Vector3(0.008, 0, 0), p + Vector3(0.008, 0, 0), 0.009, M.IRON.lightened(0.15), 8)
