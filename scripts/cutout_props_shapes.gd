# The four wooden cutouts' shapes (cutout_props.gd), drawn with the pen of coffee_props_kit.gd, in meters, looking toward +z.
# Read when the first of them is built, not before. A board sawn out along the drawing (cutout_outlines.gd) stands in its foot: old oak
# planks in a hewn plinth, held by battens and a strut behind, or a sheet of plywood on a plywood base, with a gusset and two angles.
# What cutout_props_shaders.gd reads: UV the place on the paint's sheet; COLOR r 1: it has a painted face; g its shade; b which way the grain
# runs (oak: 0 up, 0.5 across, 1 to the front) or the sheets lie (plywood: 0 front to back, 0.5 up, 1 across).
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const Outlines = preload("res://scripts/cutout_outlines.gd")
const Coffee = preload("res://scripts/coffee_props_shapes.gd")

const U := 0.0021                  # m a unit of the drawing
const OAK := 0.040                 # m thick, the old boards
const PLY := 0.0286                # ...and the plywood: eleven sheets of 2.6 mm (cutout_props_shaders.gd PITCH)
const SHEET := 0.0182              # seven sheets: the base's two layers, the gusset
const FOOT := {                    # where the drawing's ground lies (y down), half as wide as the foot, and its edge's bevel
	"cutout_angel_medieval": [630.0, 0.292, 0.005], "cutout_demon_medieval": [630.0, 0.292, 0.005],
	"cutout_angel_modern": [583.33, 0.284, 0.002], "cutout_demon_modern": [583.33, 0.284, 0.002],
}
const HALO := Vector3(0, 1.166, 0.0)          # the ring's middle
const WIRES := Vector3(0, 0.985, -0.0165)     # ...and where its wires are stapled on: it shakes about there
const RING := 0.130
const TILT := 0.27                            # (rad: its front hangs lower, so it reads as a ring from in front)

const IRON := Color(0.10, 0.095, 0.09, 1.0)
const ZINC := Color(0.66, 0.67, 0.69, 0.0)   # (alpha 0: brushed; polished it is black wherever it is in the shade)
const YELLOW := Color(0.94, 0.66, 0.08, 1.0)


static func build(id: String, p) -> void:
	var what := id.trim_prefix("cutout_")
	if what.ends_with("_medieval"):
		_old(what, p, FOOT[id][0])
	else:
		_new(what, p, FOOT[id][0])


static func _on_board(q: Vector2, ground: float) -> Vector2:
	return Vector2((q.x - 250.0) * U, (ground - q.y) * U)


# ---------------------------------------------------------------- sawing

# The board of a drawing: its loops in meters, its triangles, and where each corner lies on the sheet of paint.
static func _board(what: String, p, bucket: String, ground: float, thick: float, bevel: float) -> void:
	var s: Dictionary = Outlines.SHEET
	var cell := Outlines.ORDER.find(what)
	var corner := Vector2(cell % 2, cell / 2) * float(s["cell"]) + Vector2(s["left"], s["top"])
	var loops := []
	for l: Array in Outlines.BOARDS[what]["loops"]:
		var q := PackedVector2Array()
		for i in range(0, l.size(), 2):
			q.append(_on_board(Vector2(l[i], l[i + 1]), ground))
		loops.append(q)
	var uv := func(v: Vector2) -> Vector2:
		var d := Vector2(v.x / U + 250.0, ground - v.y / U - float(s["y0"]))
		return (corner + d * float(s["k"])) / (2.0 * float(s["cell"]))
	sawn(p, bucket, Transform3D(), loops, PackedInt32Array(Outlines.BOARDS[what]["tris"]), thick, bevel, Color(1, 0.5, 0), uv)


# Anything sawn out of a flat piece: `loops` (its outline, then its holes, the other way round) in q's x and y, its middle at z 0, every edge
# taken off a little. Rounds are smooth, corners sharp.
static func sawn(p, bucket: String, q: Transform3D, loops: Array, tris: PackedInt32Array, thick: float, bevel: float, col: Color, uv := Callable()) -> void:
	var sd: float = p.num()
	var all := PackedVector2Array()
	for l: PackedVector2Array in loops:
		all.append_array(l)
	var turns := -1.0 if Geometry2D.is_polygon_clockwise(loops[0]) else 1.0
	# each corner's way out of the wood, and the face's own corners, a bevel further in
	var out := PackedVector2Array()
	for l: PackedVector2Array in loops:
		var n := l.size()
		for i in n:
			var a := (l[i] - l[(i + n - 1) % n]).normalized()
			var b := (l[(i + 1) % n] - l[i]).normalized()
			var m := (Vector2(a.y, -a.x) + Vector2(b.y, -b.x)) * turns
			m = m.normalized()
			out.append(m / clampf(m.dot(Vector2(b.y, -b.x) * turns), 0.6, 1.0))
	var by := PackedFloat32Array()
	by.resize(all.size())
	by.fill(bevel)
	var face := all.duplicate()
	for go in 20:   # (less where a point is too thin for it, or a triangle would turn over)
		var at0 := 0   # (its width changes slowly along an edge, or a short one would be twisted)
		for l: PackedVector2Array in loops:
			for k in l.size() * 4:
				var i := k % l.size() if k < l.size() * 2 else l.size() - 1 - k % l.size()
				var a := at0 + i
				var b := at0 + (i + 1) % l.size()
				var most := all[a].distance_to(all[b]) * 0.35
				by[a] = minf(by[a], by[b] + most)
				by[b] = minf(by[b], by[a] + most)
			at0 += l.size()
		for i in all.size():
			face[i] = all[i] - out[i] * by[i]
		var fine := true
		for i in range(0, tris.size(), 3):
			var was := (all[tris[i + 1]] - all[tris[i]]).cross(all[tris[i + 2]] - all[tris[i]])
			var now := (face[tris[i + 1]] - face[tris[i]]).cross(face[tris[i + 2]] - face[tris[i]])
			if now * was <= 0.0 or absf(now) < absf(was) * 0.06:
				fine = false
				for j in 3:
					by[tris[i + j]] *= 0.55
		var start := 0   # (nor may the bevel itself turn over: at the end of a narrow slit, where the edges are shorter than it is wide)
		for l: PackedVector2Array in loops:
			for i in l.size():
				var a := start + i
				var b := start + (i + 1) % l.size()
				var e := (all[b] - all[a]).orthogonal() * -turns   # (into the wood)
				var g := (face[b] - face[a]).orthogonal() * -turns
				if e.dot(g) <= 0.0 or e.dot(face[a] - all[a]) <= 0.0 or e.dot(face[b] - all[b]) <= 0.0 or g.dot(face[a] - all[a]) <= 0.0 or g.dot(face[b] - all[b]) <= 0.0:
					fine = false
					by[a] *= 0.55
					by[b] *= 0.55
			start += l.size()
		if fine:
			break
	var h := thick * 0.5
	p.draw(bucket, q, func(st: SurfaceTool) -> void:
		var at := func(v: Vector2, z: float) -> Array: return [Vector3(v.x, v.y, z), col, uv.call(v) if uv.is_valid() else v]
		for z: float in [1.0, -1.0]:
			FK.grp(st, sd)
			for i in range(0, tris.size(), 3):
				FK.tri(st, at.call(face[tris[i]], z * h), at.call(face[tris[i + 1]], z * h), at.call(face[tris[i + 2]], z * h), Vector3(0, 0, z))
		var first := 0
		for l: PackedVector2Array in loops:
			var n := l.size()
			var from := 0
			for i in n:   # (begun at a corner, or a round would show where it begins)
				if _sharp(l, i):
					from = i
					break
			FK.grp(st, sd)
			for e in n:
				var i := (from + e) % n
				var j := (i + 1) % n
				if e > 0 and _sharp(l, i):
					FK.grp(st, sd)
				var d := (l[j] - l[i]).normalized()
				var o := Vector3(d.y, -d.x, 0.0) * turns
				var a := first + i
				var b := first + j
				FK.quad(st, at.call(face[a], h), at.call(face[b], h), at.call(all[b], h - by[b]), at.call(all[a], h - by[a]), o)
				FK.quad(st, at.call(all[a], h - by[a]), at.call(all[b], h - by[b]), at.call(all[b], by[b] - h), at.call(all[a], by[a] - h), o)
				FK.quad(st, at.call(all[a], by[a] - h), at.call(all[b], by[b] - h), at.call(face[b], -h), at.call(face[a], -h), o)
			first += n)


static func _sharp(l: PackedVector2Array, i: int) -> bool:
	var n := l.size()
	return absf((l[i] - l[(i + n - 1) % n]).angle_to(l[(i + 1) % n] - l[i])) > 0.61


# How far the board reaches to the left and to the right of x at a height, all across a batten `wide` (the drawing's units).
static func _span(what: String, x: float, y: float, wide: float) -> Vector2:
	var lo := -INF
	var hi := INF
	for k in 9:
		var yy := y + wide * (k / 8.0 - 0.5)
		for l: Array in Outlines.BOARDS[what]["loops"]:
			var n := l.size() / 2
			for i in n:
				var a := Vector2(l[i * 2], l[i * 2 + 1])
				var b := Vector2(l[(i * 2 + 2) % l.size()], l[(i * 2 + 3) % l.size()])
				if (a.y > yy) == (b.y > yy):
					continue
				var c := lerpf(a.x, b.x, (yy - a.y) / (b.y - a.y))
				if c < x:
					lo = maxf(lo, c)
				else:
					hi = minf(hi, c)
	return Vector2(lo, hi)


static func _rounded(w: float, d: float, r: float, n := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	for c: Array in [[1, 1, 0.0], [-1, 1, 0.5], [-1, -1, 1.0], [1, -1, 1.5]]:
		for i in n + 1:
			var a := PI * (float(c[2]) + 0.5 * i / n)
			out.append(Vector2(c[0] * (w * 0.5 - r) + cos(a) * r, c[1] * (d * 0.5 - r) + sin(a) * r))
	return out


# ---------------------------------------------------------------- old oak

static func _old(what: String, p, ground: float) -> void:
	_board(what, p, "fx_cut_oak", ground, OAK, 0.0032)
	# the plinth: hewn out of one beam, square below, sloping in above
	var rings := []
	for r: Array in [[0.0, 0.584, 0.340, 0.005], [0.005, 0.584, 0.340, 0.0], [0.050, 0.584, 0.340, 0.0], [0.056, 0.572, 0.328, 0.0], [0.1355, 0.520, 0.196, 0.0], [0.140, 0.520, 0.196, 0.005]]:
		var w: float = r[1] * 0.5 - r[3]
		var d: float = r[2] * 0.5 - r[3]
		var c := 0.007
		rings.append([r[0], [Vector2(w, d - c), Vector2(w - c, d), Vector2(c - w, d), Vector2(-w, d - c), Vector2(-w, c - d), Vector2(c - w, -d), Vector2(w - c, -d), Vector2(w, c - d)]])
	var wood := Color(0, 0.30, 0.5)
	var sd: float = p.num()
	p.draw("fx_cut_oak", Transform3D(), func(st: SurfaceTool) -> void:
		for i in 8:
			var j := (i + 1) % 8
			for k in rings.size() - 1:
				var a: Vector2 = rings[k][1][i]
				var b: Vector2 = rings[k][1][j]
				var c: Vector2 = rings[k + 1][1][j]
				var d: Vector2 = rings[k + 1][1][i]
				var o := (a + b) * 0.5
				FK.grp(st, sd)
				FK.quad(st, [Vector3(a.x, rings[k][0], a.y), wood, a], [Vector3(b.x, rings[k][0], b.y), wood, b], [Vector3(c.x, rings[k + 1][0], c.y), wood, c],
						[Vector3(d.x, rings[k + 1][0], d.y), wood, d], Vector3(o.x, 0.02, o.y))
		for up: bool in [false, true]:
			var r: Array = rings[-1 if up else 0]
			FK.grp(st, sd)
			for i in range(1, 7):
				var t := [r[1][0], r[1][i], r[1][i + 1]].map(func(v: Vector2) -> Array: return [Vector3(v.x, r[0], v.y), wood, v])
				FK.tri(st, t[0], t[1], t[2], Vector3.UP if up else Vector3.DOWN))
	# the tongue that holds the board, let into the slope before and behind, two pegs through it
	var lean := atan2(0.066, 0.0795)
	for z: float in [1.0, -1.0]:
		var on := Transform3D(Basis(Vector3.RIGHT, -lean * z), Vector3(0, 0.0975, z * 0.1315))
		p.board("fx_cut_oak", on, Vector3(0.236, 0.092, 0.012), Color(0, 0.62, 0.5), 0.0025)
		for x: float in [-0.066, 0.066]:
			p.lathe("fx_cut_oak", on * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * z), Vector3(x, 0.004, z * 0.004)), [[0.0115, 0.0, Color(0, 0.0, 0)], [0.0115, 0.0045], [0.0095, 0.0068], [0.0, 0.0075]], 12)
	# behind: two battens across the planks, each held to every plank with two clenched nails
	var back := -OAK * 0.5
	for y: float in ([164.0, 462.0] if what.begins_with("angel") else [214.0, 438.0]):
		var s := _span(what, 250.0, y, 34.0) + Vector2(9.0, -9.0)
		var a := _on_board(Vector2(s.x, y), ground)
		var b := _on_board(Vector2(s.y, y), ground)
		p.board("fx_cut_oak", Vector3((a.x + b.x) * 0.5, a.y, back - 0.0125), Vector3(b.x - a.x, 0.062, 0.027), Color(0, 0.42, 0.5), 0.004)
		for k in range(-3, 3):   # (the planks' joints: cutout_props_shaders.gd PLANK)
			var l := maxf(k * 0.210 + 0.105, a.x) + 0.030
			var r := minf((k + 1) * 0.210 + 0.105, b.x) - 0.030
			if r < l:
				continue
			for x: float in ([l, r] if r - l > 0.05 else [(l + r) * 0.5]):
				if absf(x) < 0.040:
					x = 0.040 * signf(x + 0.001)   # (beside the strut)
				_nail(p, Vector3(x, a.y + 0.012 * sin(x * 40.0), back - 0.026))
	# the strut, from under the upper batten down into the plinth
	var top := _on_board(Vector2(250, 262 if what.begins_with("angel") else 318), ground).y
	_bar(p, Vector3(0, top, back - 0.004), Vector3(0, 0.105, -0.136), Vector2(0.052, 0.040), Color(0, 0.36, 0))
	p.board("fx_cut_oak", Vector3(0, top + 0.016, back - 0.016), Vector3(0.112, 0.056, 0.036), Color(0, 0.50, 0.5), 0.004)
	for x: float in [-0.036, 0.036]:
		_nail(p, Vector3(x, top + 0.016, back - 0.034))


# A square bar from a to b, its ends cut off square, as thick as `s` across and front to back.
static func _bar(p, a: Vector3, b: Vector3, s: Vector2, col: Color) -> void:
	var y := (a - b).normalized()
	var x := Vector3.RIGHT
	p.board("fx_cut_oak", Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5), Vector3(s.x, a.distance_to(b), s.y), col, 0.004, 1)


# A nail's head, hammered flat, on something that faces back.
static func _nail(p, at: Vector3) -> void:
	p.lathe("x_iron", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.UP, at.x * 90.0), at), [[0.0092, 0.0, IRON], [0.0098, 0.0014], [0.0066, 0.0040], [0.0, 0.0050]], 7)


# ---------------------------------------------------------------- new plywood

static func _new(what: String, p, ground: float) -> void:
	_board(what, p, "fx_cut_ply", ground, PLY, 0.0016)
	var ply := func(q: Transform3D, o: PackedVector2Array, thick: float, col: Color) -> void:
		sawn(p, "fx_cut_ply", q, [o], Geometry2D.triangulate_polygon(o), thick, 0.0016, col)
	# the base, two sheets glued
	var flat := Basis(Vector3.RIGHT, -PI * 0.5)
	ply.call(Transform3D(flat, Vector3(0, SHEET * 0.5, 0)), _rounded(0.568, 0.300, 0.030), SHEET, Color(0, 0.42, 0.5))
	ply.call(Transform3D(flat, Vector3(0, SHEET * 1.5, 0)), _rounded(0.520, 0.250, 0.024), SHEET, Color(0, 0.56, 0.5))
	# the gusset: x is front to back here, y up
	var back := -PLY * 0.5
	var foot := SHEET * 2.0
	var o := PackedVector2Array([Vector2(back + 0.001, foot), Vector2(back + 0.001, foot + 0.262), Vector2(back - 0.024, foot + 0.262)])
	for i in 9:   # (hollowed out)
		var a := PI * 0.5 * i / 8.0
		o.append(Vector2(back - 0.024 - 0.066 * (1.0 - cos(a)), foot + 0.238 - 0.200 * sin(a)))
	o.append_array([Vector2(back - 0.098, foot + 0.030), Vector2(back - 0.098, foot)])
	ply.call(Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), Vector3.ZERO), o, SHEET, Color(0, 0.50, 1))
	# two steel angles, three screws each (`block`, not `board`, which polishes every face: black in the shade)
	for x: float in [-0.112, 0.112]:
		p.block("x_steel", Vector3(x, foot + 0.036, back - 0.0012), Vector3(0.036, 0.072, 0.0026), 0.0008, ZINC, 1)
		p.block("x_steel", Vector3(x, foot + 0.0012, back - 0.034), Vector3(0.036, 0.0026, 0.068), 0.0008, ZINC, 1)
		_screw(p, Coffee._lay(Vector3(0, 0, -1), Vector3(x, foot + 0.054, back - 0.0024)))
		_screw(p, Coffee._lay(Vector3(0, 0, -1), Vector3(x, foot + 0.026, back - 0.0024)))
		_screw(p, Transform3D(Basis(), Vector3(x, foot + 0.0024, back - 0.050)))
	if what.begins_with("angel"):
		_halo(p)


static func _screw(p, at: Transform3D) -> void:
	p.lathe("x_steel", at, [[0.0062, 0.0, ZINC], [0.0058, 0.0016], [0.0036, 0.0030], [0.0, 0.0034]], 14)
	for a: float in [0.3, 0.3 + PI * 0.5]:
		p.board("x_plastic", at * Transform3D(Basis(Vector3.UP, a), Vector3(0, 0.0031, 0)), Vector3(0.0056, 0.0012, 0.0012), Color(0.05, 0.05, 0.055, 0.3), 0.0002)


# The halo: a ring of yellow tube on two bent wires, a part of its own that goes on shaking. (Its axes: WIRES, upright.)
static func _halo(p) -> void:
	for x: float in [-1.0, 1.0]:   # (the staples that hold the wires stay on the board)
		for y: float in [-0.022, 0.030]:
			p.tube("x_steel", p.bend([Vector3(x * 0.084 - 0.007, WIRES.y + y, -0.0135), Vector3(x * 0.084 - 0.006, WIRES.y + y, -0.0195), Vector3(x * 0.084 + 0.006, WIRES.y + y, -0.0195), Vector3(x * 0.084 + 0.007, WIRES.y + y, -0.0135)], 3), 0.0011, ZINC, 6, false)
	p.on("Halo", WIRES)
	var ring := Transform3D(Basis(Vector3.RIGHT, TILT), HALO - WIRES)
	p.hoop("x_ware_enamel", ring, RING, 0.0116, YELLOW, 44, 12)
	for x: float in [-1.0, 1.0]:
		var on: Vector3 = ring * Vector3(x * 0.084, 0, -sqrt(RING * RING - 0.084 * 0.084))
		p.tube("x_steel", p.bend([Vector3(x * 0.084, -0.045, 0), Vector3(x * 0.084, 0.0, 0), Vector3(x * 0.084, 0.070, -0.002), Vector3(x * 0.084, 0.120, -0.030), on], 5), 0.0021, ZINC, 7)
		var along := (ring.basis * Vector3(sqrt(RING * RING - 0.084 * 0.084), 0, x * 0.084)).normalized() * 0.010
		p.tube("x_steel", [on - along, on + along], 0.0134, ZINC, 12)   # (twisted round the ring)
	p.on("")
