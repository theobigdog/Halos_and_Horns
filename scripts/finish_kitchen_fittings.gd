# The kitchen's fittings at close-up quality (Ted, Dec 23: every model, structure and prop at "the same level of finish" as
# the 52 new halos and horns): cabinets, counters, café chairs. refined_kitchen.gd's BUILDERS route here through _fitting(),
# and its _make still caches and names the meshes. Sizes, tops and openings are the old pieces': maps stand things on them.
#
# What was wrong with the old ones, so it isn't done again:
#   grey blotches on white   models.gd's grime overlay, meant for wood and stone. Every bucket here is a fine_kit one ("x_..."),
#                            and those carry the "clean" meta.
#   black smears in the door corners   P.sb(..., n = 1): a thin board whose corners were shared by all its faces, so each flat face
#                            was shaded from corner to corner like a pillow. board() gives every flat face a smoothing group of its own.
#
# Substances of its own, in fine_shaders.gd (modes 55 to 59):
#   x_stave    boards, the grain along UV.x (metres); u over 50 a sawn end; UV2.y (the seed) over 1 a worktop, cut on and stood on
#   x_lacquer  painted joinery, worn through at the edges
#   x_glaze    glazed tiles
#   x_vinyl    leathercloth over padding (alpha 0 in a seam)
# In all of these COLOR's alpha is 1 on a face and falls to 0 at its edges: that is where the wear goes.
#   x_room     the room itself: UV is (along the wall, height) in metres, and the alpha says what is there: 1 tiles,
#              0.88 plaster, 0.75 glazed trim, 0.5 paint, 0.1 kitchen paper, 0 the end of a paper roll
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const FK = preload("res://scripts/fine_kit.gd")
const FW = preload("res://scripts/fine_ware.gd")

const CREAM := Color(0.91, 0.89, 0.83)      # the wall cabinets
const PALE := Color(0.77, 0.81, 0.81)       # the base units
const SHADOW := Color(0.2, 0.19, 0.18)      # what shows in the gap round a door
const KICK := Color(0.2, 0.21, 0.23)
const COPPER := Color(0.93, 0.56, 0.34)     # (its alpha 1: polished)
const CHROME := Color(0.97, 0.98, 1.0, 0.55)   # (between brushed and polished: a true mirror goes dark out of doors)
const VINYL := Color(0.93, 0.44, 0.12)
const PIPING := Color(0.95, 0.9, 0.78)
const BLACK := Color(0.1, 0.1, 0.11)
const MAPLE := [Color(0.84, 0.6, 0.36), Color(0.76, 0.5, 0.28), Color(0.88, 0.66, 0.42), Color(0.7, 0.44, 0.24), Color(0.81, 0.55, 0.31)]
const WHITE_TILE := Color(0.93, 0.93, 0.89)
const TEAL_TILE := Color(0.16, 0.56, 0.52)


static func build(root: Node3D, id: String) -> void:
	var kitchen: GDScript = load("res://scripts/refined_kitchen.gd")
	kitchen._make(root, id, func(k: Dictionary) -> void:
		var name := id.get_slice("/", 1)
		if name.begins_with("kitchencabinet"):
			_wall_cabinet(k, name)
		elif name.begins_with("kitchencounter"):
			_counter(k, name)
		elif name == "chair_A":
			_diner_chair(k)
		elif name == "chair_B":
			_wood_chair(k)
		elif name == "chair_stool":
			_diner_stool(k)
		elif name.begins_with("table_round"):
			_round_table(k, name)
		elif name == "extractorhood":
			_hood(k)
		elif name.begins_with("door_"):
			_swing_door(k, name == "door_A")
		elif name.begins_with("stove_"):
			_cooktop(k, "single" in name)
		elif name.begins_with("wall"):
			_wall(k, name)
		elif name.begins_with("pillar"):
			_pillar(k, 0.44 if name == "pillar_A" else 0.75)
		elif name == "crate_lid":
			_crate_lid(k)
		elif name == "towelrail":
			_towel_rail(k)
		elif name.begins_with("shelf_papertowel"):
			_paper_shelf(k, name.ends_with("_decorated")))
	if id == "restaurant/wall_decorated":
		# a fitted corner of kitchen in front of it: the range under its hood, a worktop with cupboards over it
		var face := BACK + 0.1875
		for e: Array in [["stove_multi", Vector3(-0.75, 0.0, face + 0.76)], ["extractorhood", Vector3(-0.75, 1.5, face + 0.6)], ["kitchencounter_straight_decorated", Vector3(0.75, 0.0, face + 0.77)], ["kitchencabinet_half", Vector3(0.75, 2.05, face + 0.37)]]:
			kitchen._sub(root, "restaurant/" + str(e[0]), Transform3D(Basis(), e[1]))


# ---------------------------------------------------------------- shapes

static func _al(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


static func _shade(c: Color, by: float, a: float) -> Color:
	return Color(c.r * by, c.g * by, c.b * by, a)


# The turn that takes +y to `out`.
static func _aim(out: Vector3) -> Basis:
	return Basis() if out.dot(Vector3.UP) > 0.999 else (Basis(Vector3.RIGHT, PI) if out.dot(Vector3.UP) < -0.999 else Basis(Vector3.UP.cross(out).normalized(), Vector3.UP.angle_to(out)))


# A planed board, full size s, its middle at c: flat faces, each shaded by itself, and chamfered edges `b` wide. The grain (or
# the brush) runs along axis `ax`. A border `rub` wide lets the wear creep in from the edges (0: none, 44 triangles, not 92).
static func board(st: SurfaceTool, c: Vector3, s: Vector3, col: Color, ax := 0, b := 0.003, rub := 0.012, bas := Basis(), seed := -1.0) -> void:
	var h := s * 0.5
	b = minf(b, minf(h.x, minf(h.y, h.z)) * 0.6)
	if seed < 0.0:
		seed = fposmod(c.x * 3.17 + c.y * 7.31 + c.z * 5.13 + s.x * 1.9 + s.y * 2.3 + s.z * 4.1, 0.99)
	var uv := func(p: Vector3, n: int) -> Vector2:
		return Vector2(100.0 + p[(ax + 1) % 3], p[(ax + 2) % 3]) if n == ax else Vector2(p[ax], p[3 - ax - n])
	for n in 3:
		var i := (n + 1) % 3
		var j := (n + 2) % 3
		for sg: float in [-1.0, 1.0]:
			var out := Vector3.ZERO
			out[n] = sg
			var pt := func(a: float, e: float, al: float) -> Array:
				var p := Vector3.ZERO
				p[n] = sg * h[n]
				p[i] = a
				p[j] = e
				return [c + bas * p, _al(col, al), uv.call(p, n)]
			var hi: float = h[i] - b
			var hj: float = h[j] - b
			FK.grp(st, seed)
			if rub <= 0.0:
				FK.quad(st, pt.call(-hi, -hj, col.a), pt.call(hi, -hj, col.a), pt.call(hi, hj, col.a), pt.call(-hi, hj, col.a), bas * out)   # (metal: its polish)
				continue
			var ii := hi - minf(rub, hi * 0.6)
			var ij := hj - minf(rub, hj * 0.6)
			FK.quad(st, pt.call(-ii, -ij, 1.0), pt.call(ii, -ij, 1.0), pt.call(ii, ij, 1.0), pt.call(-ii, ij, 1.0), bas * out)
			for q: Array in [[-1, -1, 1, -1], [1, -1, 1, 1], [1, 1, -1, 1], [-1, 1, -1, -1]]:
				FK.quad(st, pt.call(q[0] * hi, q[1] * hj, 0.1), pt.call(q[2] * hi, q[3] * hj, 0.1), pt.call(q[2] * ii, q[3] * ij, 1.0), pt.call(q[0] * ii, q[1] * ij, 1.0), bas * out)
	FK.grp(st, seed)
	var edge := _al(col, 0.0 if rub > 0.0 else 0.6)
	for m in 3:   # (the chamfers that run along axis m, then the corners)
		var i := (m + 1) % 3
		var j := (m + 2) % 3
		for si: float in [-1.0, 1.0]:
			for sj: float in [-1.0, 1.0]:
				var q := []
				for e: Array in [[h[i], h[j] - b, -1.0], [h[i], h[j] - b, 1.0], [h[i] - b, h[j], 1.0], [h[i] - b, h[j], -1.0]]:
					var p := Vector3.ZERO
					p[i] = si * e[0]
					p[j] = sj * e[1]
					p[m] = e[2] * (h[m] - b)
					q.append([c + bas * p, edge, Vector2(p[ax], p[(ax + 1) % 3] + p[(ax + 2) % 3])])
				var out := Vector3.ZERO
				out[i] = si
				out[j] = sj
				FK.quad(st, q[0], q[1], q[2], q[3], bas * out)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var sg := Vector3(sx, sy, sz)
				var q := []
				for n in 3:
					var p := h - Vector3.ONE * b
					p[n] = h[n]
					p *= sg
					q.append([c + bas * p, edge, Vector2(p[ax], p[(ax + 1) % 3])])
				FK.tri(st, q[0], q[1], q[2], bas * sg)


# A moulding: its section prof [[z, y, alpha?, new group?, shade?], ...] run along x from x0 to x1. The outside is on the right
# of the section as traced (z across, y up): up the front, then back over the top.
static func run(st: SurfaceTool, prof: Array, x0: float, x1: float, col: Color, xf := Transform3D(), ends := true, seed := 0.0) -> void:
	var at := func(i: int, x: float, al := -1.0) -> Array:
		var p: Array = prof[i]
		return [xf * Vector3(x, p[1], p[0]), _shade(col, p[4] if p.size() > 4 else 1.0, al if al >= 0.0 else (p[2] if p.size() > 2 else 1.0))]
	FK.grp(st, seed)
	var along := 0.0
	for i in prof.size() - 1:
		if i > 0 and prof[i].size() > 3 and prof[i][3]:
			FK.grp(st, seed)
		var d := Vector2(prof[i + 1][0] - prof[i][0], prof[i + 1][1] - prof[i][1])
		var next := along + d.length()
		var q := [at.call(i, x0), at.call(i, x1), at.call(i + 1, x1), at.call(i + 1, x0)]
		for e in 4:
			q[e].append(Vector2(x0 if e == 0 or e == 3 else x1, along if e < 2 else next))
		FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * Vector3(0.0, -d.x, d.y))
		along = next
	if not ends:
		return
	var poly := PackedVector2Array()
	for p: Array in prof:
		poly.append(Vector2(p[0], p[1]))
	if poly[-1].is_equal_approx(poly[0]):   # (a section traced all the way round)
		poly.remove_at(poly.size() - 1)
	var tris := Geometry2D.triangulate_polygon(poly)
	for sg: float in [-1.0, 1.0]:
		FK.grp(st, seed)
		for t in range(0, tris.size(), 3):
			var q := []
			for e in 3:
				var v: Array = at.call(tris[t + e], x0 if sg < 0.0 else x1, 1.0)
				v.append(Vector2(100.0 + poly[tris[t + e]].x, poly[tris[t + e]].y))
				q.append(v)
			FK.tri(st, q[0], q[1], q[2], xf.basis * Vector3(sg, 0.0, 0.0))


# A section run round the inside of a frame w x h (facing +z) and mitred at its corners: prof [[how far in, z, alpha?, new
# group?, shade?], ...] from the frame inward. Returns the size of what is left open.
static func mitred(st: SurfaceTool, w: float, h: float, prof: Array, col: Color, xf := Transform3D(), seed := 0.0) -> Vector2:
	for s in 4:
		var b := Basis(Vector3.BACK, PI * 0.5 * s)
		var half := (w if s % 2 == 0 else h) * 0.5
		var down := (h if s % 2 == 0 else w) * 0.5
		FK.grp(st, seed + 0.13 * s)
		var along := 0.0
		for i in prof.size() - 1:
			if i > 0 and prof[i].size() > 3 and prof[i][3]:
				FK.grp(st, seed + 0.13 * s)
			var d := Vector2(prof[i + 1][0] - prof[i][0], prof[i + 1][1] - prof[i][1])
			var next := along + d.length()
			var q := []
			for e: Array in [[i, -1.0], [i, 1.0], [i + 1, 1.0], [i + 1, -1.0]]:
				var p: Array = prof[e[0]]
				var x: float = e[1] * (half - p[0])
				q.append([xf * (b * Vector3(x, -down + p[0], p[1])), _shade(col, p[4] if p.size() > 4 else 1.0, p[2] if p.size() > 2 else 1.0), Vector2(x, along if e[0] == i else next)])
			FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * (b * Vector3(0.0, -d.y, d.x)))
			along = next
	var last: float = prof[prof.size() - 1][0]
	return Vector2(w - last * 2.0, h - last * 2.0)


# run() along a bend: `n` lengths, each corner put where warp(p) says. The section goes all the way round.
static func bent(st: SurfaceTool, prof: Array, x0: float, x1: float, n: int, warp: Callable, col: Color, seed := 0.0) -> void:
	var m := prof.size()
	var mid := Vector2.ZERO
	for p: Array in prof:
		mid += Vector2(p[0], p[1]) / m
	var along := 0.0
	for i in m:
		var a: Array = prof[i]
		var b: Array = prof[(i + 1) % m]
		var next := along + Vector2(a[0], a[1]).distance_to(Vector2(b[0], b[1]))
		var o := Vector2(b[1] - a[1], a[0] - b[0])
		if o.dot((Vector2(a[0], a[1]) + Vector2(b[0], b[1])) * 0.5 - mid) < 0.0:
			o = -o
		if i == 0 or (a.size() > 3 and a[3]):
			FK.grp(st, seed)
		for s in n:
			var q := []
			for e: Array in [[a, s, along], [a, s + 1, along], [b, s + 1, next], [b, s, next]]:
				var x := lerpf(x0, x1, float(e[1]) / n)
				q.append([warp.call(Vector3(x, e[0][1], e[0][0])), _al(col, e[0][2]), Vector2(x, e[2])])
			var c := Vector3(lerpf(x0, x1, (s + 0.5) / n), (float(a[1]) + b[1]) * 0.5, (float(a[0]) + b[0]) * 0.5)
			FK.quad(st, q[0], q[1], q[2], q[3], (warp.call(c + Vector3(0.0, o.y, o.x).normalized() * 0.001) as Vector3) - warp.call(c))
		along = next
	for sg: float in [-1.0, 1.0]:
		FK.grp(st, seed)
		var x := x0 if sg < 0.0 else x1
		var out: Vector3 = (warp.call(Vector3(x + sg * 0.001, mid.y, mid.x)) as Vector3) - warp.call(Vector3(x, mid.y, mid.x))
		for i in m:
			var q := []
			for p: Array in [[mid.x, mid.y], prof[i], prof[(i + 1) % m]]:
				q.append([warp.call(Vector3(x, p[1], p[0])), _al(col, 0.8), Vector2(100.0 + p[0], p[1])])
			FK.tri(st, q[0], q[1], q[2], out)


# A bar's section for bent(): h high and t thick with its corners rounded by b.
static func bar_section(h: float, t: float, b: float) -> Array:
	var out := []
	for e: Array in [[1.0, -1.0], [1.0, 1.0], [-1.0, 1.0], [-1.0, -1.0]]:
		var z: float = e[0] * t * 0.5
		var y: float = e[1] * h * 0.5
		var first: bool = e[0] * e[1] < 0.0   # (the front's lower corner and the back's upper: the bottom or top face comes first)
		out.append([z - e[0] * b, y, 0.4] if first else [z, y - e[1] * b, 0.4])
		out.append([z - e[0] * b * 0.3, y - e[1] * b * 0.3, 0.0])
		out.append([z, y - e[1] * b, 0.4, true] if first else [z - e[0] * b, y, 0.4, true])
		if first:
			out.append([z, y * 0.5, 1.0])
			out.append([z, -y * 0.5, 1.0])
	return out


# Rounded rectangles one over another, joined: rings [[w, d, corner radius, y, colour, new group?], ...], traced as a lathe's
# profile is (up the outside, then in over the top). warp(p) bends the whole thing. caps: 1 closes the first ring, 2 the last.
# cut: its straight sides in that many lengths, so that they follow a bend.
static func loft(st: SurfaceTool, rings: Array, warp := Callable(), caps := 0, per := 6, seed := 0.0, cut := 1) -> void:
	var go := func(p: Vector3) -> Vector3: return warp.call(p) if warp.is_valid() else p
	var outline := []
	for r: Array in rings:
		var o: Array = P.round_rect(r[0], r[1], r[2], per)
		if cut > 1:
			var long := []
			for j in o.size():
				long.append(o[j])
				if j % (per + 1) == per:
					for e in range(1, cut):
						long.append((o[j] as Vector2).lerp(o[(j + 1) % o.size()], float(e) / cut))
			o = long
		outline.append(o)
	var n: int = outline[0].size()
	var round_ := [0.0]
	for j in n:
		round_.append(float(round_[j]) + (outline[0][j] as Vector2).distance_to(outline[0][(j + 1) % n]))
	FK.grp(st, seed)
	var along := 0.0
	for i in rings.size() - 1:
		if i > 0 and rings[i].size() > 5 and rings[i][5]:
			FK.grp(st, seed)
		var dy: float = rings[i + 1][3] - rings[i][3]
		var dr: float = (rings[i + 1][0] - rings[i][0]) * 0.5
		var next := along + Vector2(dr, dy).length()
		for j in n:
			var q := []
			for e: Array in [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]:
				var o: Vector2 = outline[e[0]][e[1] % n]
				q.append([go.call(Vector3(o.x, rings[e[0]][3], o.y)), rings[e[0]][4], Vector2(round_[e[1]], along if e[0] == i else next)])
			var a: Vector2 = outline[i][j]
			var b: Vector2 = outline[i][(j + 1) % n]
			var side := Vector2(b.y - a.y, a.x - b.x).normalized()
			if side.dot(a + b) < 0.0:
				side = -side
			var mid := Vector3((a.x + b.x) * 0.5, rings[i][3], (a.y + b.y) * 0.5)
			var out: Vector3 = Vector3(side.x * dy, -dr, side.y * dy).normalized() * 0.002
			FK.quad(st, q[0], q[1], q[2], q[3], (go.call(mid + out) as Vector3) - (go.call(mid) as Vector3))
		along = next
	for c: int in [1, 2]:
		if caps & c == 0:
			continue
		var i := 0 if c == 1 else rings.size() - 1
		var y: float = rings[i][3]
		FK.grp(st, seed)
		var up := Vector3.DOWN if c == 1 else Vector3.UP
		var out: Vector3 = (go.call(Vector3(0, y, 0) + up * 0.002) as Vector3) - (go.call(Vector3(0, y, 0)) as Vector3)
		var tris := Geometry2D.triangulate_polygon(PackedVector2Array(outline[i]))
		for t in range(0, tris.size(), 3):
			var q := []
			for e in 3:
				var o: Vector2 = outline[i][tris[t + e]]
				q.append([go.call(Vector3(o.x, y, o.y)), rings[i][4], o])
			FK.tri(st, q[0], q[1], q[2], out)


# A cord sewn round a rounded rectangle's edge, radius pr.
static func cord(st: SurfaceTool, w: float, d: float, r: float, y: float, pr: float, col: Color, warp := Callable(), seed := 0.0, cut := 1) -> void:
	var rings := []
	for j in 7:
		var a := -PI * 0.5 + TAU * j / 6.0
		var o := cos(a) * pr
		rings.append([w + o * 2.0, d + o * 2.0, r + o, y + sin(a) * pr, col])
	loft(st, rings, warp, 0, 6, seed, cut)


# The padded top of a cushion w x d with corners of radius r. top(x, z, in) -> [height, alpha, colour], `in` the distance from
# the edge. edge: the distances in at which there is a row of corners (0 first, all under r); xs, zs: those between, -1 to 1.
static func pad(st: SurfaceTool, w: float, d: float, r: float, edge: Array, xs: Array, zs: Array, top: Callable, warp := Callable(), seed := 0.0, planks := 0) -> void:
	var cuts := func(half: float, mid: Array) -> Array:
		var out := []
		for e: float in edge:
			out.append(-(half - e))
		for m: float in mid:
			out.append(m * (half - r))
		for i in range(edge.size() - 1, -1, -1):
			out.append(half - float(edge[i]))
		return out
	var h := Vector2(w, d) * 0.5
	var cx: Array = cuts.call(h.x, xs)
	var cz: Array = cuts.call(h.y, zs)
	var at := func(a: float, b: float) -> Array:
		var core := Vector2(clampf(a, -(h.x - r), h.x - r), clampf(b, -(h.y - r), h.y - r))
		var dv := Vector2(a, b) - core
		var m := maxf(absf(dv.x), absf(dv.y))
		var q := core + dv.normalized() * m
		var inside := r - m if m > 0.00001 else minf(h.x - absf(a), h.y - absf(b))
		var t: Array = top.call(q.x, q.y, inside)
		var p := Vector3(q.x, t[0], q.y)
		return [warp.call(p) if warp.is_valid() else p, _al(t[2], t[1]), q]
	var g := []
	for a: float in cx:
		var row := []
		for b: float in cz:
			row.append(at.call(a, b))
		g.append(row)
	FK.grp(st, seed)
	for i in g.size() - 1:
		for j in cz.size() - 1:
			var p := Vector3((cx[i] + cx[i + 1]) * 0.5, 0.0, (cz[j] + cz[j + 1]) * 0.5)
			var out: Vector3 = (warp.call(p + Vector3.UP * 0.01) as Vector3) - (warp.call(p) as Vector3) if warp.is_valid() else Vector3.UP
			var q := [g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]]
			if planks > 0:   # (glued up of that many boards: each its own grain and tone, all one smooth surface)
				var b := clampi(int((p.z / d + 0.5) * planks), 0, planks - 1)
				st.set_uv2(Vector2(FK._group, fposmod(seed + 0.37 * b, 0.98)))
				for e in 4:
					var c: Color = q[e][1]
					q[e] = [q[e][0], _shade(c, 1.0 + 0.07 * sin(b * 2.4 + 1.0), c.a), Vector2(q[e][2].x, q[e][2].y - d * ((b + 0.5) / planks - 0.5))]
			FK.quad(st, q[0], q[1], q[2], q[3], out)


# Stitches round a rounded rectangle, each a small ridge of thread lying on the surface: at(x, z) -> its height there.
static func stitches(st: SurfaceTool, w: float, d: float, r: float, col: Color, at: Callable, warp := Callable(), step := 0.0125) -> void:
	var line: Array = P.round_rect(w, d, r, 6)
	line.append(line[0])
	var total := 0.0
	for i in line.size() - 1:
		total += (line[i] as Vector2).distance_to(line[i + 1])
	var place := func(s: float) -> Vector2:
		for i in line.size() - 1:
			var l := (line[i] as Vector2).distance_to(line[i + 1])
			if s <= l and l > 0.0:
				return (line[i] as Vector2).lerp(line[i + 1], s / l)
			s -= l
		return line[0]
	var n := int(total / step)
	FK.grp(st)
	for i in n:
		var a: Vector2 = place.call(total * i / n)
		var b: Vector2 = place.call(total * (i + 0.62) / n)
		var side := (b - a).normalized().orthogonal() * 0.0014
		var m := (a + b) * 0.5
		var q := []
		for e: Array in [[a, 0.0], [m + side, 0.0], [b, 0.0], [m - side, 0.0], [m, 0.0017]]:
			var p := Vector3(e[0].x, float(at.call(e[0].x, e[0].y)) + e[1], e[0].y)
			q.append([warp.call(p) if warp.is_valid() else p, col, Vector2.ZERO])
		var up: Vector3 = (warp.call(Vector3(m.x, 0.01, m.y)) as Vector3) - (warp.call(Vector3(m.x, 0.0, m.y)) as Vector3) if warp.is_valid() else Vector3.UP
		for e in 4:
			FK.tri(st, q[e], q[(e + 1) % 4], q[4], up)


# A domed screw head on a face, its slot turned by `spin`.
static func screw(st: SurfaceTool, at: Vector3, out: Vector3, r: float, col: Color, spin := 0.4) -> void:
	FK.into(st, Transform3D(_aim(out) * Basis(Vector3.UP, spin), at), func(t: SurfaceTool) -> void:
		FK.turn(t, [[r, -0.001, col], [r * 0.94, r * 0.26], [r * 0.6, r * 0.44], [0.0, r * 0.5]], 10)
		FK.grp(t)
		var y := r * 0.52
		var q := []
		for e: Array in [[-0.62, -0.1], [0.62, -0.1], [0.62, 0.1], [-0.62, 0.1]]:
			q.append([Vector3(e[0] * r, y, e[1] * r), Color(0.12, 0.11, 0.1), Vector2.ZERO])
		FK.quad(t, q[0], q[1], q[2], q[3], Vector3.UP))


# ---------------------------------------------------------------- hardware

# A turned knob on its rose, on a face looking along `out`.
static func knob(st: SurfaceTool, at: Vector3, out: Vector3, r: float, col: Color) -> void:
	FK.into(st, Transform3D(_aim(out), at), func(t: SurfaceTool) -> void:
		FK.turn(t, [[r * 0.98, -0.001, col], [r, r * 0.1], [r * 0.9, r * 0.17], [r * 0.6, r * 0.2], [r * 0.36, r * 0.21]], 18)
		FK.turn(t, FK.curve([[r * 0.44, r * 0.1, col], [r * 0.36, r * 0.62], [r * 0.56, r * 0.98], [r * 0.98, r * 1.3], [r * 1.04, r * 1.62], [r * 0.7, r * 1.98], [0.0, r * 2.08]], 3), 18))


# A cup pull: half a shell, its mouth down, on a face looking along +z, with a lug and a screw at each end.
static func cup(k: Dictionary, at: Vector3, w: float, col: Color) -> void:
	var st := FK.s(k, "x_steel")
	var hh := w * 0.34
	var dd := w * 0.27
	var shell := func(i: int, j: int, thin: float) -> Vector3:
		var s := PI * (0.03 + 0.94 * i / 14.0)
		var t := PI * 0.5 * j / 5.0
		var e := pow(sin(s), 0.55)
		return at + Vector3(-cos(s) * (w * 0.5 - thin), (hh * e - thin) * cos(t), maxf((dd * e - thin) * sin(t), 0.0))
	for side in 2:
		FK.grp(st)
		for i in 14:
			for j in 5:
				var thin := 0.0022 * side
				var c := at + Vector3(0.0, 0.0, 0.0)
				var q := []
				for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					q.append([shell.call(e[0], e[1], thin), col if side == 0 else col.darkened(0.35), Vector2(e[0], e[1]) * 0.01])
				var mid: Vector3 = ((q[0][0] as Vector3) + q[2][0]) * 0.5 - c
				FK.quad(st, q[0], q[1], q[2], q[3], mid if side == 0 else -mid)
	FK.grp(st)
	for i in 14:   # its lip
		var q := []
		for e: Array in [[i, 0.0], [i + 1, 0.0], [i + 1, 0.0022], [i, 0.0022]]:
			q.append([shell.call(e[0], 5, e[1]), col, Vector2.ZERO])
		FK.quad(st, q[0], q[1], q[2], q[3], Vector3.DOWN)
	for sx: float in [-1.0, 1.0]:
		board(st, at + Vector3(sx * (w * 0.5 + 0.006), 0.008, 0.0015), Vector3(0.026, 0.02, 0.003), col, 0, 0.0012, 0.0)
		screw(st, at + Vector3(sx * (w * 0.5 + 0.011), 0.008, 0.003), Vector3.BACK, 0.0052, col, sx * 0.7)


# A butt hinge's knuckle standing on a face looking along +z, h tall.
static func hinge(st: SurfaceTool, at: Vector3, h: float, col: Color) -> void:
	var r := 0.0068
	FK.into(st, Transform3D(Basis(), at), func(t: SurfaceTool) -> void:
		for i in 3:
			var y0 := -h * 0.5 + h * i / 3.0 + 0.0008
			var y1 := -h * 0.5 + h * (i + 1) / 3.0 - 0.0008
			FK.turn(t, [[0.0, y0, col], [r * 0.86, y0], [r, y0 + 0.001], [r, y1 - 0.001], [r * 0.86, y1], [0.0, y1]], 9))
	for sy: float in [-1.0, 1.0]:
		FK.into(st, Transform3D(Basis(), at + Vector3(0.0, sy * (h * 0.5 + r * 0.7), 0.0)), func(t: SurfaceTool) -> void: FK.egg(t, Vector3(r * 0.8, r * 1.1, r * 0.8), col, 4, 7))


# ---------------------------------------------------------------- joinery

# A cupboard door or a drawer front standing on the face z = 0 of xf, its middle at the origin, t thick: stiles and rails, a
# moulding round the opening, and in it tongue-and-groove boards ("bead") or a raised panel ("field").
static func front(k: Dictionary, xf: Transform3D, w: float, h: float, col: Color, kind: String, t := 0.024, sw := 0.075, seed := 0.0) -> void:
	var st := FK.s(k, "x_lacquer")
	for s: float in [-1.0, 1.0]:
		board(st, xf * Vector3(s * (w - sw) * 0.5, 0.0, t * 0.5), Vector3(sw, h, t), col, 1, 0.0028, 0.013, xf.basis, fposmod(seed + 0.21 * s + 0.4, 0.99))
		board(st, xf * Vector3(0.0, s * (h - sw) * 0.5, t * 0.5), Vector3(w - sw * 2.0, sw, t), col, 0, 0.0028, 0.013, xf.basis, fposmod(seed + 0.33 * s + 0.55, 0.99))
	var z := t - 0.003
	var ovolo := [[0.0, z - 0.001, 0.9], [0.003, z - 0.001, 0.4], [0.006, z - 0.0025, 0.3], [0.0095, z - 0.006, 0.7], [0.0115, z - 0.0105, 0.95, true, 0.95], [0.0155, z - 0.0112, 0.95, true, 0.93], [0.0165, z - 0.0155, 1.0, true, 0.84]]
	var left := mitred(st, w - sw * 2.0, h - sw * 2.0, ovolo, col, xf, seed)
	var base := t - 0.0185
	if kind == "bead":
		var n := maxi(int(roundf(left.x / 0.085)), 2)
		var bw := left.x / n
		var prof := []
		for i in n:
			var a := -left.x * 0.5 + bw * i
			for e: Array in [[0.0, -0.004, 1.0, true, 0.62], [0.0028, 0.0, 0.75, true, 0.97], [bw - 0.0165, 0.0, 0.85, true, 0.97], [bw - 0.0145, -0.0028, 1.0, true, 0.72], [bw - 0.0125, 0.0002, 0.7, false, 0.97],
					[bw - 0.0075, 0.0018, 0.45, false, 1.0], [bw - 0.0025, 0.0002, 0.7, false, 0.97]]:
				prof.append([base + e[1], a + e[0], e[2], e[3], e[4]])
		prof.append([base - 0.004, left.x * 0.5, 1.0, true, 0.62])
		# (run() goes along x with its section in z and y: stood up, its x is our y and its y our -x; the section is
		# traced in +y there, so its outside is +z here)
		run(st, prof, -left.y * 0.5, left.y * 0.5, col, xf * Transform3D(Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK), Vector3.ZERO), false, seed)
	else:
		var bev := minf(0.034, left.y * 0.2)
		var fld := mitred(st, left.x, left.y, [[0.0, base, 1.0, false, 0.86], [0.004, base + 0.0002, 1.0, true, 0.95], [bev, base + 0.0075, 0.8, true, 1.0], [bev + 0.0015, base + 0.0105, 0.25, true, 1.0], [bev + 0.011, base + 0.0107, 1.0]], col, xf, seed + 0.3)
		FK.grp(st, seed + 0.3)
		var q := []
		for e: Array in [[-0.5, -0.5], [0.5, -0.5], [0.5, 0.5], [-0.5, 0.5]]:
			var p := Vector3(e[0] * fld.x, e[1] * fld.y, base + 0.0107)
			q.append([xf * p, _al(col, 1.0), Vector2(p.x, p.y)])
		FK.quad(st, q[0], q[1], q[2], q[3], xf.basis.z)


# The end of a cupboard: a frame 8 mm proud of the carcass, on the side sx, from z0 to z1 and y0 to y1. x: where it ends.
static func end_frame(st: SurfaceTool, sx: float, x: float, y0: float, y1: float, z0: float, z1: float, col: Color, fw := 0.08) -> void:
	var t := 0.008
	var cx := sx * (x - t * 0.5)
	for z: float in [z0 + fw * 0.5, z1 - fw * 0.5]:
		board(st, Vector3(cx, (y0 + y1) * 0.5, z), Vector3(t, y1 - y0, fw), col, 1, 0.0025, 0.012)
	for y: float in [y0 + fw * 0.5, y1 - fw * 0.5]:
		board(st, Vector3(cx, y, (z0 + z1) * 0.5), Vector3(t, fw, z1 - z0 - fw * 2.0), col, 2, 0.0025, 0.012)


# ---------------------------------------------------------------- wall cabinets

static func _wall_cabinet(k: Dictionary, name: String) -> void:
	var h := 0.75 if name.ends_with("_half") else 1.5
	if not "corner" in name:
		cupboard(k, Transform3D(), 1.5, h, CREAM)
		return
	# two cupboards meeting in the corner, one along the back wall and one down the left, and the block between them (the left one
	# is a hair lower: the tops of the two cornices cross)
	board(FK.s(k, "x_lacquer"), Vector3(-0.387, h * 0.5, -0.387), Vector3(0.72, h - 0.007, 0.72), CREAM, 1, 0.003, 0.02)
	cupboard(k, Transform3D(Basis(), Vector3(0.365, 0.0, -0.38)), 0.77, h, CREAM, 1.0)
	cupboard(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.38, 0.0, 0.365)), 0.77, h - 0.0006, CREAM, -1.0)


# A cupboard w wide and h tall on y = 0, 0.74 deep about z = 0 (its cornice and knobs a little more): a face frame, two doors
# let into it on copper hinges, a cornice over them and a bead under.
# one: a single door, hinged on that side (-1 or 1).
static func cupboard(k: Dictionary, xf: Transform3D, w: float, h: float, col: Color, one := 0.0) -> void:
	FK.place(k, xf, func(kk: Dictionary) -> void:
		var st := FK.s(kk, "x_lacquer")
		var cu := FK.s(kk, "x_steel")
		var hw := w * 0.5
		var zf := 0.36        # the face of the frame
		var y0 := 0.058       # the doors' opening
		var y1 := h - 0.15
		var fx := 0.052       # the stiles
		board(st, Vector3(0.0, h * 0.5, -0.02), Vector3(w - 0.016, h - 0.006, 0.7), col, 1, 0.003, 0.02)
		board(st, Vector3(0.0, (y0 + y1) * 0.5, 0.3315), Vector3(w - fx * 1.6, y1 - y0 + 0.02, 0.006), SHADOW, 0, 0.001, 0.0)
		for sx: float in [-1.0, 1.0]:
			board(st, Vector3(sx * (hw - fx * 0.5), h * 0.5, zf - 0.015), Vector3(fx, h - 0.006, 0.03), col, 1, 0.003, 0.014)
			end_frame(st, sx, hw, 0.003, h - 0.003, -0.37, zf - 0.0305, col)
		board(st, Vector3(0.0, y0 * 0.5 + 0.0015, zf - 0.015), Vector3(w - fx * 2.0, y0 - 0.003, 0.03), col, 0, 0.003, 0.014)
		board(st, Vector3(0.0, (y1 + h) * 0.5 - 0.0015, zf - 0.015), Vector3(w - fx * 2.0, h - y1 - 0.003, 0.03), col, 0, 0.003, 0.014)
		# the cornice: a fillet, a cove, a round nose
		var c := h - 0.092
		run(st, [[zf - 0.001, c, 1.0], [zf + 0.006, c, 0.2], [zf + 0.0085, c + 0.003, 0.2], [zf + 0.0085, c + 0.013, 0.4], [zf + 0.0065, c + 0.0155, 0.9, true, 0.9], [zf + 0.0075, c + 0.026, 1.0, true, 0.94], [zf + 0.0105, c + 0.037, 1.0, false, 0.97],
				[zf + 0.0165, c + 0.047, 1.0], [zf + 0.026, c + 0.055, 0.8], [zf + 0.029, c + 0.0555, 0.3, true], [zf + 0.031, c + 0.0595, 0.4, true], [zf + 0.036, c + 0.063, 0.15], [zf + 0.0385, c + 0.07, 0.1], [zf + 0.0385, c + 0.08, 0.1],
				[zf + 0.036, c + 0.0875, 0.1], [zf + 0.031, c + 0.091, 0.2], [zf + 0.02, c + 0.092, 1.0], [zf - 0.06, c + 0.092, 1.0, true], [zf - 0.001, c, 1.0, true]], -hw, hw, col, Transform3D(), true, 0.37)
		# a bead along the bottom
		run(st, [[zf - 0.004, 0.0, 1.0], [zf + 0.004, 0.0, 0.5], [zf + 0.0095, 0.003, 0.2], [zf + 0.0115, 0.009, 0.15], [zf + 0.0095, 0.015, 0.2], [zf + 0.004, 0.018, 0.8], [zf - 0.004, 0.0185, 1.0], [zf - 0.004, 0.0, 1.0, true]], -hw, hw, col, Transform3D(), true, 0.61)
		var gap := 0.0035
		var dw := (w - fx * 2.0 - gap * 3.0) * 0.5
		var dh := y1 - y0 - gap * 2.0
		if one != 0.0:
			dw = w - fx * 2.0 - gap * 2.0
			front(kk, Transform3D(Basis(), Vector3(0.0, (y0 + y1) * 0.5, zf - 0.0225)), dw, dh, col, "bead", 0.024, 0.078, 0.4 + 0.2 * one)
			knob(cu, Vector3(-one * (dw * 0.5 - 0.039), y0 + gap + dh * (0.4 if h > 1.0 else 0.3), zf + 0.0015), Vector3.BACK, 0.021, COPPER)
			for e: float in [0.14, 0.86]:
				hinge(cu, Vector3(one * (dw + gap) * 0.5, y0 + gap + dh * e, zf + 0.0035), 0.075, COPPER)
			return
		for sx: float in [-1.0, 1.0]:
			var mid := Vector3(sx * (dw + gap) * 0.5, (y0 + y1) * 0.5, zf - 0.0225)
			front(kk, Transform3D(Basis(), mid), dw, dh, col, "bead", 0.024, 0.078, 0.35 + 0.2 * sx)
			knob(cu, Vector3(sx * (gap * 0.5 + 0.039), y0 + gap + dh * (0.4 if h > 1.0 else 0.3), zf + 0.0015), Vector3.BACK, 0.021, COPPER)
			for e: float in [0.14, 0.86]:
				hinge(cu, Vector3(sx * (dw + gap * 1.5), y0 + gap + dh * e, zf + 0.0035), 0.075, COPPER))


# ---------------------------------------------------------------- counters

static func _counter(k: Dictionary, name: String) -> void:
	var tiled := "backsplash" in name or "decorated" in name
	if "corner" in name:
		_corner_unit(k, "outer" in name)
		if tiled:
			splash(k, Transform3D(Basis(), Vector3(0.0, 0.75, -0.7)), 1.5, 10)
			if "inner" in name:
				splash(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.7, 0.75, 0.025)), 1.45, 10)
		return
	var sink := "sink" in name
	base_unit(k, 0.65, "drawers" if "straight_A" in name or name.ends_with("straight_decorated") else "doors", sink, 1.46 if tiled or sink else 1.498)   # (a free one stands in a row seen from behind: no gaps at the floor)
	var top := Rect2(-0.75, -0.765, 1.5, 1.53)
	if sink:
		block_top(k, top, 0.7, 0.75, Rect2(-0.475, -0.23, 0.95, 0.66))
		sink_bowl(k, Vector3(0.0, 0.75, 0.1), 0.95, 0.66, 0.28)
		tap(k, Vector3(0.0, 0.75, -0.44), 0.58, 0.36)
	else:
		block_top(k, top, 0.7, 0.75, Rect2(), 0.034, not tiled)
		if not tiled:
			_paneled_back(k)
	if tiled:
		splash(k, Transform3D(Basis(), Vector3(0.0, 0.75, -0.715)), 1.5, 10)
	if "decorated" in name:
		_on_counter(k, name)


# The back of a counter that stands free, for whoever is served over it (the doors and drawers are the staff's): raised panels
# from end to end, so a row of counters reads as one front; a plinth under them, a bead under the worktop.
static func _paneled_back(k: Dictionary) -> void:
	var st := FK.s(k, "x_lacquer")
	var round_ := Basis(Vector3.UP, PI)
	board(st, Vector3(0.0, 0.42, -0.7225), Vector3(1.42, 0.54, 0.006), SHADOW, 0, 0.001, 0.0)   # (inside the carcass, which is one sheet thick: the panels' backs are open)
	for sx: float in [-1.0, 1.0]:
		front(k, Transform3D(round_, Vector3(sx * 0.3745, 0.4225, -0.727)), 0.747, 0.553, PALE, "field", 0.024, 0.07, 0.42 + 0.19 * sx)
	board(st, Vector3(0.0, 0.12, -0.7415), Vector3(1.496, 0.056, 0.035), PALE, 0, 0.004, 0.012)
	run(st, [[0.749, 0.682, 1.0], [0.7535, 0.682, 0.3], [0.7585, 0.686, 0.2], [0.7595, 0.691, 0.3], [0.7575, 0.6965, 0.5], [0.749, 0.6985, 1.0], [0.749, 0.682, 1.0, true]], -0.749, 0.749, PALE, Transform3D(round_, Vector3.ZERO), true, 0.52)


# A base unit 1.5 wide, 0.09 to 0.7 high over its toe kick, its back at z = -0.73, the face of its carcass at zc.
# open: nothing solid above 0.46 (a sink hangs in it).
static func base_unit(k: Dictionary, zc: float, fronts: String, open := false, kick := 1.46) -> void:
	var st := FK.s(k, "x_lacquer")
	var col := PALE
	var zb := -0.73
	var zf := zc + 0.028
	board(st, Vector3(0.0, 0.046, (zb + 0.02 + zc - 0.06) * 0.5), Vector3(kick, 0.092, zc - 0.08 - zb), KICK, 0, 0.003, 0.02)
	if open:
		var mz := (zb + zc) * 0.5 - 0.004
		var dz := zc - zb - 0.008
		board(st, Vector3(0.0, 0.275, mz - 0.0035), Vector3(1.455, 0.37, dz - 0.036), col, 1, 0.003, 0.0)
		for sx: float in [-1.0, 1.0]:
			board(st, Vector3(sx * 0.735, 0.395, mz), Vector3(0.014, 0.61, dz), col, 1, 0.003, 0.02)
		for z: float in [mz - dz * 0.5 + 0.007, mz + dz * 0.5 - 0.014]:
			board(st, Vector3(0.0, 0.395, z), Vector3(1.456, 0.61, 0.014), col, 1, 0.003, 0.0)
	else:
		board(st, Vector3(0.0, 0.395, (zb + zc) * 0.5 - 0.004), Vector3(1.484, 0.61, zc - zb - 0.008), col, 1, 0.003, 0.02)
	board(st, Vector3(0.0, 0.395, zc - 0.006), Vector3(1.42, 0.57, 0.006), SHADOW, 0, 0.001, 0.0)
	for sx: float in [-1.0, 1.0]:
		board(st, Vector3(sx * 0.725, 0.395, zf - 0.015), Vector3(0.05, 0.61, 0.03), col, 1, 0.003, 0.014)
		end_frame(st, sx, 0.75, 0.09, 0.7, zb, zf - 0.0305, col)
	board(st, Vector3(0.0, 0.112, zf - 0.015), Vector3(1.4, 0.044, 0.03), col, 0, 0.003, 0.014)
	board(st, Vector3(0.0, 0.682, zf - 0.015), Vector3(1.4, 0.036, 0.03), col, 0, 0.003, 0.014)
	# a scotia tucked under the worktop
	run(st, [[zf - 0.002, 0.674, 1.0], [zf + 0.004, 0.674, 0.3], [zf + 0.0055, 0.677, 0.4], [zf + 0.0065, 0.684, 1.0, true, 0.92], [zf + 0.011, 0.691, 1.0, false, 0.95], [zf + 0.019, 0.695, 0.5], [zf + 0.0205, 0.6995, 0.4, true], [zf - 0.002, 0.6995, 1.0, true]],
			-0.75, 0.75, col, Transform3D(), true, 0.44)
	var gap := 0.0035
	var put := func(x0: float, x1: float, y0: float, y1: float, kind: String, seed: float) -> void:
		front(k, Transform3D(Basis(), Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, zf - 0.0225)), x1 - x0 - gap * 2.0, y1 - y0 - gap * 2.0, col, kind, 0.024, 0.045 if kind == "field" else 0.07, seed)
	var face := zf + 0.0015
	if fronts == "drawers":
		board(st, Vector3(0.0, 0.4625, zf - 0.015), Vector3(1.4, 0.025, 0.03), col, 0, 0.003, 0.01)
		board(st, Vector3(0.0, 0.5695, zf - 0.015), Vector3(0.026, 0.189, 0.03), col, 1, 0.003, 0.01)
		for sx: float in [-1.0, 1.0]:
			put.call(minf(sx * 0.013, sx * 0.7), maxf(sx * 0.013, sx * 0.7), 0.475, 0.664, "field", 0.3 + sx * 0.17)
			cup(k, Vector3(sx * 0.3565, 0.556, face - 0.006), 0.11, COPPER)
			cup(k, Vector3(sx * 0.36, 0.287, face - 0.006), 0.11, COPPER)
		put.call(-0.7, 0.7, 0.134, 0.45, "field", 0.77)
	else:
		for sx: float in [-1.0, 1.0]:
			put.call(minf(0.0, sx * 0.7), maxf(0.0, sx * 0.7), 0.134, 0.664, "bead", 0.4 + sx * 0.23)
			knob(FK.s(k, "x_steel"), Vector3(sx * 0.037, 0.5, face), Vector3.BACK, 0.02, COPPER)
			for y: float in [0.22, 0.58]:
				hinge(FK.s(k, "x_steel"), Vector3(sx * 0.7, y, zf + 0.0035), 0.065, COPPER)


# A butcher-block worktop over rect (x, z), from y0 to y1: staves of maple laid along x, their joints broken, their sawn ends
# showing at both sides, a rounded lipping along the front.
# hole: an opening for a sink (its rows line up with the opening's edges). lip 0: no lipping, staves all over. both: a lipping along
# the back too.
static func block_top(k: Dictionary, rect: Rect2, y0: float, y1: float, hole := Rect2(), lip := 0.034, both := false) -> void:
	var st := FK.s(k, "x_stave")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4217
	var x0 := rect.position.x
	var x1 := rect.end.x
	var z0 := rect.position.y + (lip if both else 0.0)
	var z1 := rect.end.y - lip
	var bands := [[z0, z1, x0, x1]] if hole.size == Vector2.ZERO else [[z0, hole.position.y, x0, x1], [hole.position.y, hole.end.y, x0, hole.position.x], [hole.position.y, hole.end.y, hole.end.x, x1], [hole.end.y, z1, x0, x1]]
	for band: Array in bands:
		var rows := maxi(int(roundf((band[1] - band[0]) / 0.062)), 1)
		var dz: float = (band[1] - band[0]) / rows
		var bx0: float = band[2]
		var bx1: float = band[3]
		var long := bx1 - bx0 > 0.6
		for r in rows:
			var za: float = band[0] + dz * r
			var x := bx0
			var first := true
			while x < bx1 - 0.001:
				var ln := rng.randf_range(0.42, 0.78) if long else bx1 - bx0
				if first and long:
					ln = rng.randf_range(0.16, 0.7)
				if bx1 - (x + ln) < 0.17:
					ln = bx1 - x
				var col := _maple(rng)
				var seed := rng.randf() * 0.98
				_stave(st, x, x + ln, za, za + dz, y1, col, seed + 1.0)
				for e: Array in [[x, -1.0, first], [x + ln, 1.0, x + ln > bx1 - 0.001]]:   # its sawn end, where the top ends
					if not e[2]:
						continue
					FK.grp(st, seed)
					var q := []
					for c: Array in [[za, y0], [za + dz, y0], [za + dz, y1 - 0.0008], [za, y1 - 0.0008]]:
						q.append([Vector3(e[0], c[1], c[0]), _al(col, 0.8), Vector2(100.0 + c[0], c[1])])
					FK.quad(st, q[0], q[1], q[2], q[3], Vector3(e[1], 0.0, 0.0))
				x += ln
				first = false
	if hole.size != Vector2.ZERO:   # the long sides of the opening
		for e: Array in [[hole.position.y, 1.0], [hole.end.y, -1.0]]:
			FK.grp(st, 0.4)
			var q := []
			for c: Array in [[hole.position.x, y0], [hole.end.x, y0], [hole.end.x, y1 - 0.0008], [hole.position.x, y1 - 0.0008]]:
				q.append([Vector3(c[0], c[1], e[0]), _al(MAPLE[3], 1.0), Vector2(c[0], c[1])])
			FK.quad(st, q[0], q[1], q[2], q[3], Vector3(0.0, 0.0, e[1]))
	if lip > 0.0:
		_lipping(st, x0, x1, z1, rect.end.y, y0, y1)
	else:
		FK.grp(st, 0.45)
		var f := []
		for c: Array in [[x0, y0], [x1, y0], [x1, y1 - 0.0008], [x0, y1 - 0.0008]]:
			f.append([Vector3(c[0], c[1], z1), _al(MAPLE[3], 1.0), Vector2(c[0], c[1])])
		FK.quad(st, f[0], f[1], f[2], f[3], Vector3.BACK)
	FK.grp(st, 0.5)
	var under := [[z0, z1, x0, x1]] if hole.size == Vector2.ZERO else bands
	for f: Array in under:
		_flat(st, [Vector3(f[2], y0, f[0]), Vector3(f[3], y0, f[0]), Vector3(f[3], y0, f[1]), Vector3(f[2], y0, f[1])], Vector3.DOWN)
	if both:
		run(st, nose(-z0, -rect.position.y, y0, y1), -x1, -x0, MAPLE[1], Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), true, 0.61)
		return
	FK.grp(st, 0.7)
	_flat(st, [Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1 - 0.0008, z0), Vector3(x0, y1 - 0.0008, z0)], Vector3.FORWARD)


static func _maple(rng: RandomNumberGenerator) -> Color:
	return (MAPLE[rng.randi() % MAPLE.size()] as Color).lerp(MAPLE[rng.randi() % MAPLE.size()], rng.randf()) * rng.randf_range(0.93, 1.05)


static func _flat(st: SurfaceTool, pts: Array, out: Vector3) -> void:
	var q := []
	for p: Vector3 in pts:
		q.append([p, _al((MAPLE[3] as Color).darkened(0.12), 1.0), Vector2(p.x, p.z + p.y)])
	FK.quad(st, q[0], q[1], q[2], q[3], out)


# The lipping along a worktop's front: one long board, its nose rounded top and bottom.
static func _lipping(st: SurfaceTool, x0: float, x1: float, z1: float, zn: float, y0: float, y1: float) -> void:
	run(st, nose(z1, zn, y0, y1), x0, x1, MAPLE[1], Transform3D(), true, 0.29)


static func nose(z1: float, zn: float, y0: float, y1: float) -> Array:
	return [[z1, y0, 0.9], [zn - 0.012, y0, 0.7], [zn - 0.0045, y0 + 0.003, 0.1], [zn - 0.0005, y0 + 0.0095, 0.3], [zn, y0 + 0.017, 1.0], [zn, y1 - 0.019, 1.0], [zn - 0.001, y1 - 0.0105, 0.25], [zn - 0.0055, y1 - 0.0035, 0.05], [zn - 0.013, y1, 0.5],
			[z1 + 0.003, y1, 0.9], [z1, y1 - 0.0008, 0.3]]


# A worktop of any convex outline (x, z), going round it either way: staves along x cut to it, and round the open part of its
# edge (`rim`, a path along the outline, in order) the same lipping, bent to it (lip 0: none). A closed rim ends where it began.
# row: how wide a board is. used: 1 a worktop, 0 a polished table.
static func block_shape(k: Dictionary, outline: Array, rim: Array, y0: float, y1: float, lip := 0.034, cols := MAPLE, seed0 := 4217, row := 0.062, used := 1.0) -> void:
	var st := FK.s(k, "x_stave")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed0
	var mid := Vector2.ZERO
	for p: Vector2 in outline:
		mid += p / outline.size()
	var norm := []   # (outward, at each point of the rim)
	var shut := (rim[0] as Vector2).is_equal_approx(rim[-1])
	for i in rim.size():
		var a: Vector2 = rim[i - 1] if i > 0 else (rim[-2] if shut else rim[0])
		var b: Vector2 = rim[i + 1] if i < rim.size() - 1 else (rim[1] if shut else rim[-1])
		var n := (b - a).normalized().orthogonal()
		norm.append(n if n.dot((rim[i] as Vector2) - mid) > 0.0 else -n)
	var inner := PackedVector2Array()
	for p: Vector2 in outline:
		var on := -1
		for i in rim.size():
			if (rim[i] as Vector2).is_equal_approx(p):
				on = i
		inner.append(p - (norm[on] as Vector2) * lip if on >= 0 else p)
	var box := Rect2(inner[0], Vector2.ZERO)
	for p in inner:
		box = box.expand(p)
	var rows := int(roundf(box.size.y / row))
	var dz := box.size.y / rows
	for r in rows:
		var x := box.position.x - rng.randf_range(0.0, 0.4)
		while x < box.end.x:
			var ln := rng.randf_range(0.42, 0.78)
			var col: Color = (cols[rng.randi() % cols.size()] as Color).lerp(cols[rng.randi() % cols.size()], rng.randf()) * rng.randf_range(0.93, 1.05)
			var seed := rng.randf() * 0.98
			var za := box.position.y + dz * r
			for poly: PackedVector2Array in Geometry2D.intersect_polygons(PackedVector2Array([Vector2(x, za), Vector2(x + ln, za), Vector2(x + ln, za + dz), Vector2(x, za + dz)]), inner):
				_cut_stave(st, poly, y1, za + dz * 0.5, col, seed + used)
			x += ln
	var prof := nose(-lip, 0.0, y0, y1) if lip > 0.0 else [[0.0, y0, 1.0], [0.0, y1 - 0.0008, 1.0]]
	FK.grp(st, 0.29)
	var along := 0.0
	for i in rim.size() - 1:
		var next := along + (rim[i] as Vector2).distance_to(rim[i + 1])
		var v := 0.0
		for j in prof.size() - 1:
			var d := Vector2(prof[j + 1][0] - prof[j][0], prof[j + 1][1] - prof[j][1])
			var q := []
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var o: Vector2 = (rim[e[0]] as Vector2) + (norm[e[0]] as Vector2) * float(prof[e[1]][0])
				q.append([Vector3(o.x, prof[e[1]][1], o.y), _al(cols[1], prof[e[1]][2]), Vector2(along if e[0] == i else next, v if e[1] == j else v + d.length())])
			var n: Vector2 = ((norm[i] as Vector2) + norm[i + 1]).normalized()
			FK.quad(st, q[0], q[1], q[2], q[3], Vector3(n.x * d.y, -d.x, n.y * d.y))
			v += d.length()
		along = next
	if not shut and lip > 0.0:
		var cut := PackedVector2Array()
		for e: Array in prof:
			cut.append(Vector2(e[0], e[1]))
		var ends := Geometry2D.triangulate_polygon(cut)
		for i: int in [0, rim.size() - 1]:
			FK.grp(st, 0.31)
			var away: Vector2 = rim[i] - (rim[1] if i == 0 else rim[i - 1])
			for t in range(0, ends.size(), 3):
				var q := []
				for e in 3:
					var c: Vector2 = cut[ends[t + e]]
					var o: Vector2 = (rim[i] as Vector2) + (norm[i] as Vector2) * c.x
					q.append([Vector3(o.x, c.y, o.y), _al(cols[1], 1.0), Vector2(100.0 + c.x, c.y)])
				FK.tri(st, q[0], q[1], q[2], Vector3(away.x, 0.0, away.y))
	FK.grp(st, 0.5)
	var tris := Geometry2D.triangulate_polygon(inner)
	for t in range(0, tris.size(), 3):
		var q := []
		for e in 3:
			var p := inner[tris[t + e]]
			q.append([Vector3(p.x, y0, p.y), _al((cols[3] as Color).darkened(0.12), 1.0), p])
		FK.tri(st, q[0], q[1], q[2], Vector3.DOWN)


# _stave() for a stave cut to a shape (convex).
static func _cut_stave(st: SurfaceTool, poly: PackedVector2Array, y: float, zm: float, col: Color, seed: float) -> void:
	var n := poly.size()
	var area := 0.0
	for i in n:
		area += poly[i].cross(poly[(i + 1) % n]) * 0.5
	if absf(area) < 0.00002:
		return
	var turn := signf(area)
	var inset := func(d: float) -> Array:
		var out := []
		for i in n:
			var n1 := (poly[i] - poly[(i + n - 1) % n]).normalized().orthogonal() * -turn
			var n2 := (poly[(i + 1) % n] - poly[i]).normalized().orthogonal() * -turn
			if n1.dot(poly[(i + 1) % n] - poly[i]) < -0.0001 or n1.dot(poly[(i + n - 2) % n] - poly[i]) < -0.0001:
				n1 = -n1
			if n2.dot(poly[(i + n - 1) % n] - poly[i]) < -0.0001 or n2.dot(poly[(i + 2) % n] - poly[i]) < -0.0001:
				n2 = -n2
			out.append(poly[i] + (n1 + n2) * d / maxf(1.0 + n1.dot(n2), 0.35))
		return out
	# (a sliver or a sharp corner has no room for the whole chamfer: a narrower one, or none, before it folds over itself)
	var rings := [[poly, 0.0008, 0.6]]
	for by: float in [1.0, 0.5, 0.25]:
		var a: Array = inset.call(0.0028 * by)
		var b: Array = inset.call(0.0088 * by)
		var flat := true
		for i in n:
			var j := (i + 1) % n
			for q: Array in [[poly[i], poly[j], a[j]], [poly[i], a[j], a[i]], [a[i], a[j], b[j]], [a[i], b[j], b[i]], [b[0], b[i], b[j]]]:
				if ((q[1] as Vector2) - q[0]).cross((q[2] as Vector2) - q[0]) * turn < -0.0000001:
					flat = false
		if flat:
			rings = [[poly, 0.0008, 0.0], [a, 0.0, 0.7], [b, 0.0, 1.0]]
			break
	var at := func(ring: Array, i: int) -> Array:
		var p: Vector2 = ring[0][i % n]
		return [Vector3(p.x, y - float(ring[1]), p.y), _al(col, ring[2]), Vector2(p.x, p.y - zm)]
	for r in rings.size() - 1:
		FK.grp(st, seed)
		for i in n:
			FK.quad(st, at.call(rings[r], i), at.call(rings[r], i + 1), at.call(rings[r + 1], i + 1), at.call(rings[r + 1], i), Vector3.UP)
	if rings.size() == 1:
		FK.grp(st, seed)
	for i in range(1, n - 1):
		FK.tri(st, at.call(rings[-1], 0), at.call(rings[-1], i), at.call(rings[-1], i + 1), Vector3.UP)


# A corner unit, 1.5 square: against two walls (inner: its other two sides plain, a run of counters butts on each), or standing
# out into the room (outer: both sides boarded, and boards bent round the corner between them, under a rounded worktop).
static func _corner_unit(k: Dictionary, outer: bool) -> void:
	var st := FK.s(k, "x_lacquer")
	var col := PALE
	if not outer:
		board(st, Vector3(-0.04, 0.046, -0.04), Vector3(1.38, 0.092, 1.38), KICK, 0, 0.003, 0.02)
		board(st, Vector3(-0.0135, 0.395, -0.0135), Vector3(1.457, 0.61, 1.457), col, 1, 0.003, 0.02)
		for f in 2:
			FK.place(k, Transform3D(Basis(Vector3.UP, -PI * 0.5 * f), Vector3.ZERO), func(kk: Dictionary) -> void:
				end_frame(FK.s(kk, "x_lacquer"), 1.0, 0.723, 0.09, 0.7, -0.742 if f == 0 else -0.715, 0.715 if f == 0 else 0.742, col, 0.09))
		block_top(k, Rect2(-0.75, -0.75, 1.5, 1.5), 0.7, 0.75, Rect2(), 0.0)
		return
	# the plan: along +z, round the corner, back along +x
	var path := func(face: float, r: float) -> Array:
		var out := [Vector2(-0.742, face)]
		for i in 13:
			var a := PI * 0.5 * (1.0 - i / 12.0)
			out.append(Vector2(face - r + cos(a) * r, face - r + sin(a) * r))
		out.append(Vector2(face, -0.742))
		return out
	_wall_round(st, path.call(0.6, 0.33), 0.0, 0.092, KICK)
	_wall_round(st, path.call(0.655, 0.385), 0.09, 0.6995, col)
	for y: Array in [[0.09, 0.15], [0.645, 0.7]]:   # the rails, proud of the boards
		_wall_round(st, path.call(0.678, 0.408), y[0], y[1] - 0.0004, col, true)
	_beads_round(st, path.call(0.6625, 0.3925), 0.149, 0.646, col)
	# a post at each end, and the two sides that go against something
	board(st, Vector3(-0.7225, 0.395, 0.6635), Vector3(0.055, 0.6096, 0.0315), col, 1, 0.003, 0.014)
	board(st, Vector3(0.6635, 0.395, -0.7225), Vector3(0.0315, 0.6096, 0.055), col, 1, 0.003, 0.014)
	board(st, Vector3(-0.735, 0.395, -0.043), Vector3(0.014, 0.609, 1.398), col, 1, 0.003, 0.02)
	board(st, Vector3(-0.0365, 0.395, -0.735), Vector3(1.385, 0.609, 0.014), col, 1, 0.003, 0.02)
	board(st, Vector3(-0.735, 0.046, -0.0715), Vector3(0.012, 0.09, 1.339), KICK, 2, 0.003, 0.0)
	board(st, Vector3(-0.0655, 0.046, -0.735), Vector3(1.328, 0.09, 0.012), KICK, 0, 0.003, 0.0)
	var edge := [Vector2(-0.75, 0.75)]
	for i in 17:
		var a := PI * 0.5 * (1.0 - i / 16.0)
		edge.append(Vector2(0.3 + cos(a) * 0.45, 0.3 + sin(a) * 0.45))
	edge.append(Vector2(0.75, -0.75))
	block_shape(k, edge + [Vector2(-0.75, -0.75)], edge, 0.7, 0.75)
	# (what the clipped lipping leaves open at its two ends, and the worktop's two straight sides)
	var wd := FK.s(k, "x_stave")
	board(wd, Vector3(-0.746, 0.7245, -0.0165), Vector3(0.0072, 0.0485, 1.467), MAPLE[3], 2, 0.0006, 0.0)
	board(wd, Vector3(-0.0135, 0.7245, -0.746), Vector3(1.46, 0.0485, 0.0072), MAPLE[3], 0, 0.0006, 0.0)


# A smooth wall standing on a path (x, z), its outside on the side away from the middle; lips: its top and bottom edges
# turned in, for a rail.
static func _wall_round(st: SurfaceTool, path: Array, y0: float, y1: float, col: Color, lips := false) -> void:
	var prof := [[0.0, y0, 1.0], [0.0, y1, 1.0]] if not lips else [[-0.02, y0, 1.0], [-0.003, y0, 0.2], [0.0, y0 + 0.003, 0.2], [0.0, y0 + 0.014, 1.0], [0.0, y1 - 0.014, 1.0], [0.0, y1 - 0.003, 0.2], [-0.003, y1, 0.2], [-0.02, y1, 1.0]]
	var norm := _outward(path)
	var along := 0.0
	FK.grp(st, 0.31)
	for j in prof.size() - 1:
		along = 0.0
		FK.grp(st, 0.31)
		for i in path.size() - 1:
			var next := along + (path[i] as Vector2).distance_to(path[i + 1])
			var d := Vector2(prof[j + 1][0] - prof[j][0], prof[j + 1][1] - prof[j][1])
			var q := []
			for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var o: Vector2 = (path[e[0]] as Vector2) + (norm[e[0]] as Vector2) * float(prof[e[1]][0])
				q.append([Vector3(o.x, prof[e[1]][1], o.y), _al(col, prof[e[1]][2]), Vector2(along if e[0] == i else next, prof[e[1]][1])])
			var n: Vector2 = ((norm[i] as Vector2) + norm[i + 1]).normalized()
			FK.quad(st, q[0], q[1], q[2], q[3], Vector3(n.x * d.y, -d.x, n.y * d.y))
			along = next


static func _outward(path: Array) -> Array:
	var out := []
	for i in path.size():
		var n: Vector2 = ((path[mini(i + 1, path.size() - 1)] as Vector2) - path[maxi(i - 1, 0)]).normalized().orthogonal()
		out.append(n if n.dot(path[i]) > 0.0 else -n)
	return out


# Tongue-and-groove boards standing along a path, from y0 to y1.
static func _beads_round(st: SurfaceTool, path: Array, y0: float, y1: float, col: Color) -> void:
	var norm := _outward(path)
	var total := 0.0
	for i in path.size() - 1:
		total += (path[i] as Vector2).distance_to(path[i + 1])
	var at := func(s: float) -> Array:
		for i in path.size() - 1:
			var l := (path[i] as Vector2).distance_to(path[i + 1])
			if s <= l or i == path.size() - 2:
				var t := clampf(s / l, 0.0, 1.0)
				return [(path[i] as Vector2).lerp(path[i + 1], t), (norm[i] as Vector2).lerp(norm[i + 1], t).normalized()]
			s -= l
		return []
	var n := int(roundf(total / 0.085))
	var bw := total / n
	var cuts := []
	for i in n:
		for e: Array in [[0.0, -0.004, 1.0, true, 0.62], [0.0028, 0.0, 0.75, true, 0.97], [bw * 0.45, 0.0, 1.0, false, 1.0], [bw - 0.0165, 0.0, 0.85, true, 0.97], [bw - 0.0145, -0.0028, 1.0, true, 0.72], [bw - 0.0125, 0.0002, 0.7, false, 0.97],
				[bw - 0.0075, 0.0018, 0.45, false, 1.0], [bw - 0.0025, 0.0002, 0.7, false, 0.97]]:
			cuts.append([bw * i + e[0], e[1], e[2], e[3], e[4]])
	cuts.append([total, -0.004, 1.0, true, 0.62])
	for i in cuts.size() - 1:
		if i == 0 or cuts[i][3]:
			FK.grp(st, fposmod(0.3 + 0.37 * floorf(float(cuts[i][0]) / bw), 0.98))
		var q := []
		var n0 := Vector2.ZERO
		for e: Array in [[i, y0], [i, y1], [i + 1, y1], [i + 1, y0]]:
			var c: Array = cuts[e[0]]
			var p: Array = at.call(c[0])
			n0 += p[1]
			var o: Vector2 = p[0] + p[1] * float(c[1])
			q.append([Vector3(o.x, e[1], o.y), _shade(col, c[4], c[2]), Vector2(e[1], c[0])])
		FK.quad(st, q[0], q[1], q[2], q[3], Vector3(n0.x, 0.0, n0.y))


# A pressed steel sink let into a top: c the middle of its opening on the top's surface, w x d, `deep`; its rim lies on the top.
static func sink_bowl(k: Dictionary, c: Vector3, w: float, d: float, deep: float) -> void:
	var st := FK.s(k, "x_steel")
	var go := func(p: Vector3) -> Vector3: return p + c
	var br := Color(0.86, 0.87, 0.89, 0.35)
	var lo := Color(0.7, 0.71, 0.73, 0.2)
	loft(st, [[w + 0.056, d + 0.056, 0.078, 0.0002, br], [w + 0.054, d + 0.054, 0.077, 0.0028, br], [w + 0.046, d + 0.046, 0.073, 0.004, br], [w + 0.012, d + 0.012, 0.058, 0.0036, br, true], [w + 0.002, d + 0.002, 0.053, 0.0004, br],
			[w - 0.006, d - 0.006, 0.05, -0.012, br], [w - 0.05, d - 0.05, 0.07, -deep + 0.045, lo], [w - 0.066, d - 0.066, 0.07, -deep + 0.016, lo], [w - 0.11, d - 0.11, 0.06, -deep + 0.004, lo], [0.16, 0.12, 0.05, -deep, lo]], go, 2, 5)
	var out := Color(0.5, 0.51, 0.53, 0.1)   # its outside, inside the cabinet
	loft(st, [[w - 0.104, d - 0.104, 0.063, -deep - 0.003, out], [w - 0.06, d - 0.06, 0.073, -deep + 0.014, out, true], [w - 0.044, d - 0.044, 0.073, -deep + 0.045, out], [w, d, 0.053, -0.012, out]], go, 1, 3)
	FK.into(st, Transform3D(Basis(), c + Vector3(0.0, -deep, 0.0)), func(t: SurfaceTool) -> void:   # the waste
		FK.turn(t, [[0.047, 0.0004, CHROME], [0.045, 0.003], [0.036, 0.0036], [0.031, 0.0012], [0.0, 0.0012]], 20)
		FK.turn(t, [[0.009, 0.001, CHROME], [0.008, 0.005], [0.0, 0.006]], 10)
		for i in 6:
			var a := TAU * i / 6.0
			FK.grp(t)
			var q := []
			for e: Array in [[0.013, -0.0035], [0.026, -0.0035], [0.026, 0.0035], [0.013, 0.0035]]:
				q.append([Basis(Vector3.UP, a) * Vector3(e[0], 0.0018, e[1]), Color(0.05, 0.05, 0.06), Vector2.ZERO])
			FK.quad(t, q[0], q[1], q[2], q[3], Vector3.UP))


# A bridge mixer standing on `at`, pouring toward +z: two pillars with cross heads, a bridge, a swan neck h high.
static func tap(k: Dictionary, at: Vector3, h: float, reach: float) -> void:
	var st := FK.s(k, "x_steel")
	var by := 0.1
	for sx: float in [-1.0, 1.0]:
		FK.into(st, Transform3D(Basis(), at + Vector3(sx * 0.11, 0.0, 0.0)), func(t: SurfaceTool) -> void:
			FK.turn(t, FK.curve([[0.034, 0.0, CHROME], [0.035, 0.004], [0.026, 0.01], [0.0165, 0.02], [0.015, 0.06], [0.019, by - 0.012], [0.0195, by + 0.012], [0.014, by + 0.022], [0.0115, by + 0.036], [0.0115, by + 0.05]], 2), 14)
			FK.turn(t, FK.curve([[0.016, by + 0.044, CHROME], [0.018, by + 0.052], [0.0165, by + 0.062], [0.01, by + 0.068], [0.0, by + 0.069]], 2), 14)
			FK.turn(t, [[0.0085, by + 0.0692, Color(0.72, 0.12, 0.1) if sx < 0.0 else Color(0.12, 0.3, 0.66)], [0.0075, by + 0.071], [0.0, by + 0.0715]], 10))
		for i in 4:   # a cross head
			var a := PI * 0.5 * i + 0.35 * sx
			var d := Vector3(cos(a), 0.0, sin(a))
			var o := at + Vector3(sx * 0.11, by + 0.055, 0.0)
			FK.sweep(st, [o + d * 0.012, o + d * 0.03, o + d * 0.043, o + d * 0.05], [0.0052, 0.0044, 0.0074, 0.0066], CHROME, 8)
	FK.sweep(st, [at + Vector3(-0.11, by, 0.0), at + Vector3(-0.03, by, 0.0), at + Vector3(0.0, by, 0.0), at + Vector3(0.03, by, 0.0), at + Vector3(0.11, by, 0.0)], [0.0115, 0.0115, 0.017, 0.0115, 0.0115], CHROME, 10)
	var neck := [at + Vector3(0.0, by, 0.0), at + Vector3(0.0, by + 0.09, 0.0), at + Vector3(0.0, h - reach * 0.5, 0.0)]
	neck.append_array(P.arc(at + Vector3(0.0, h - reach * 0.5, reach * 0.5), Vector3(0, 0, -1), Vector3(0, 1, 0), reach * 0.5, 0.0, PI, 12).slice(1))
	neck.append(at + Vector3(0.0, h - reach * 0.5 - 0.055, reach))
	var rr := []
	for i in neck.size():
		rr.append(0.0135)
	FK.sweep(st, neck, rr, CHROME, 12)
	for e: Array in [[Vector3(0.0, by + 0.028, 0.0), 0.0185], [Vector3(0.0, h - reach * 0.5 - 0.05, reach), 0.0175]]:
		FK.into(st, Transform3D(Basis(), at + e[0]), func(t: SurfaceTool) -> void: FK.turn(t, [[0.012, -0.013, CHROME], [e[1], -0.012], [e[1], 0.008], [0.0135, 0.013]], 14))
	FK.into(st, Transform3D(Basis(), at + Vector3(0.0, h - reach * 0.5 - 0.0625, reach)), func(t: SurfaceTool) -> void: FK.disc(t, 0.0135, 0.0, Color(0.12, 0.12, 0.13), 12, false))


# What stands on the two decorated counters, where the old ones had it.
static func _on_counter(k: Dictionary, name: String) -> void:
	var rk: GDScript = load("res://scripts/refined_kitchen.gd")
	if name.ends_with("straight_A_decorated"):
		# washing-up: the rack full of plates, the paper towels, a tea towel over the edge
		P.dish_rack(FK.s(k, "x_steel"), Vector3(0.22, 0.75, 0.05), 0.8, 0.8, 0.42, 5)
		for i in 4:
			FK.into(FK.s(k, "x_glaze"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.14), Vector3(0.22, 0.75 + 0.4, -0.21 + 0.14 * i)), func(t: SurfaceTool) -> void: plate(t, 0.327, 0.2 * i))
		FK.place(k, Transform3D(Basis(), Vector3(-0.5, 0.75, -0.4)), func(kk: Dictionary) -> void: paper_stand(kk))
		var over := [Vector2(0.52, 0.7535), Vector2(0.7, 0.7535), Vector2(0.748, 0.7535), Vector2(0.764, 0.749), Vector2(0.7695, 0.735), Vector2(0.7705, 0.71)]
		for i in 9:
			over.append(Vector2(0.771 + 0.0012 * i, 0.675 - 0.036 * i))
		cloth(k, Transform3D(Basis(), Vector3(-0.47, 0.0, 0.0)), 0.36, over, 0.71)
	else:
		# prep: a board with the knife on it, two jars and the paper towels at the back
		P.cutting_board(rk._s(k, "wood"), Vector3(0.1, 0.75, 0.18), 0.95, 0.62)
		FK.place(k, Transform3D(Basis(Vector3.UP, 0.42).scaled(Vector3.ONE * 1.45), Vector3(0.14, 0.8245, 0.16)), func(kk: Dictionary) -> void: chef_knife(kk, Transform3D()))
		FK.place(k, Transform3D(Basis(), Vector3(-0.45, 0.75, -0.45)), func(kk: Dictionary) -> void: FW.jar(kk, "A", 0.19, 0.56))
		FK.place(k, Transform3D(Basis(), Vector3(-0.02, 0.75, -0.48)), func(kk: Dictionary) -> void: FW.jar(kk, "A", 0.19, 0.49))
		FK.place(k, Transform3D(Basis(), Vector3(0.48, 0.75, -0.45)), func(kk: Dictionary) -> void: paper_stand(kk))


# A glazed plate of radius r lying on y = 0, a teal line round its rim.
static func plate(st: SurfaceTool, r: float, seed := 0.1) -> void:
	var w := Color(0.95, 0.95, 0.92)
	FK.turn(st, [[0.0, 0.007, w], [r * 0.56, 0.007], [r * 0.58, 0.0], [r * 0.66, 0.0], [r * 0.69, 0.008], [r * 0.8, 0.018], [r * 0.985, 0.05], [r, 0.0555], [r * 0.99, 0.0605], [r * 0.965, 0.0605], [r * 0.96, 0.059, TEAL_TILE], [r * 0.915, 0.0525, TEAL_TILE], [r * 0.91, 0.0515, w],
			[r * 0.78, 0.03], [r * 0.72, 0.0215], [r * 0.6, 0.0175], [0.0, 0.0165]], 40, seed)


# A cook's knife lying on its side on y = 0, its point toward -x.
static func chef_knife(k: Dictionary, xf: Transform3D) -> void:
	var st := FK.s(k, "x_steel")
	var spine := []
	var edge := []
	for i in 9:
		var t := i / 8.0
		var x := lerpf(0.0, -0.36, t)
		spine.append(Vector2(x, 0.036 - 0.03 * pow(t, 2.6)))
		edge.append(Vector2(x, -0.036 + 0.04 * pow(t, 2.4)))
	# its two cheeks, ground thin toward the edge, and the bright bevel along it
	var bright := Color(0.95, 0.96, 0.98, 0.35)
	for sg: float in [1.0, -1.0]:
		for band: Array in [[0.0, 0.86, 0.0024, 0.0012, Color(0.84, 0.85, 0.87, 0.1)], [0.86, 1.0, 0.0012, 0.0, bright]]:
			FK.grp(st, 0.2)
			for i in 8:
				var q := []
				for e: Array in [[i, band[0], band[2]], [i + 1, band[0], band[2]], [i + 1, band[1], band[3]], [i, band[1], band[3]]]:
					var o: Vector2 = (spine[e[0]] as Vector2).lerp(edge[e[0]], e[1])
					q.append([xf * Vector3(o.x, 0.004 + sg * float(e[2]), o.y), band[4], o])
				FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * Vector3(0.0, sg, 0.0))
	for f: Array in [[spine, 0.0], [[spine[0], edge[0]], 1.0]]:   # the spine, and the heel
		FK.grp(st, 0.3)
		for i in f[0].size() - 1:
			var q := []
			for e: Array in [[i, -1.0], [i + 1, -1.0], [i + 1, 1.0], [i, 1.0]]:
				var o: Vector2 = f[0][e[0]]
				var th := 0.0024 if f[1] == 0.0 or e[0] == 0 else 0.0
				q.append([xf * Vector3(o.x, 0.004 + float(e[1]) * th, o.y), bright, o])
			FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * (Vector3(0.0, 0.0, 1.0) if f[1] == 0.0 else Vector3.RIGHT))
	FK.into(st, xf * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(0.0, 0.009, 0.012)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0, -0.002, CHROME], [0.0105, -0.002], [0.012, 0.004], [0.012, 0.018], [0.0105, 0.023]], 12))
	var wd := FK.s(k, "x_plank")
	var hp := []
	var hr := []
	for e: Array in [[0.02, 0.012, 0.0085, 0.012], [0.05, 0.0125, 0.009, 0.0125], [0.09, 0.0145, 0.0098, 0.0135], [0.125, 0.0135, 0.0092, 0.015], [0.15, 0.016, 0.0096, 0.018], [0.165, 0.012, 0.007, 0.019]]:
		hp.append(xf * Vector3(e[0], 0.0098, e[3]))
		hr.append(Vector2(e[1], e[2]))
	FK.sweep(wd, hp, hr, Color(0.36, 0.2, 0.13), 12, 0.2, xf.basis.z)
	for x: float in [0.045, 0.085, 0.125]:
		screw(FK.s(k, "x_steel"), xf * Vector3(x, 0.0185, 0.0132), xf.basis.y, 0.0036, COPPER)


# A roll of kitchen paper on a turned stand, 0.69 high. (fine_ware.gd's has a printed dot that turns to speckle from a few metres.)
static func paper_stand(k: Dictionary) -> void:
	var beech := Color(0.7, 0.47, 0.27)
	var wd := FK.s(k, "x_wood")
	var r := 0.15
	FK.turn(wd, FK.curve([[0.0, 0.0, beech.darkened(0.2)], [r * 1.18, 0.0], [r * 1.26, 0.008, beech], [r * 1.26, 0.022], [r * 1.2, 0.032], [r * 1.12, 0.034], [r * 1.08, 0.041], [r * 0.95, 0.05], [r * 0.5, 0.055], [0.0, 0.055]], 2), 40, 0.1)
	FK.into(wd, Transform3D(Basis(Vector3.UP, 0.2), Vector3.ZERO), func(t: SurfaceTool) -> void: FK.turn(t, FK.curve([[0.02, 0.05, beech], [0.02, 0.615], [0.026, 0.624], [0.02, 0.632], [0.031, 0.65], [0.036, 0.666], [0.028, 0.684], [0.0, 0.69]], 2), 16, 0.6))
	paper_roll(k, Transform3D(Basis(), Vector3(0.0, 0.056, 0.0)), r, 0.554, 0.1)


# The roll itself, standing on y = 0 of xf, r thick and h long, its loose sheet hanging off at +z by `loose` (0: none).
static func paper_roll(k: Dictionary, xf: Transform3D, r: float, h: float, loose := 0.0) -> void:
	FK.into(FK.s(k, "x_room"), xf, func(st: SurfaceTool) -> void:
		var pap := Color(0.97, 0.96, 0.93, 0.1)
		var n := 44
		FK.sheet(st, 6, n, func(i: int, j: int) -> Array:
			var a := TAU * (j % n) / n
			var fy := i / 6.0
			var rr := r * (0.985 if i == 0 or i == 6 else 1.0) * (1.0 + 0.006 * sin(a * 3.0 + fy * 5.0))
			return [Vector3(cos(a) * rr, h * fy, sin(a) * rr), pap, Vector2(TAU * r * j / n, h * fy)], true)
		for e: Array in [[h, 1.0], [0.0, -1.0]]:
			FK.grp(st)
			for j in n:
				var q := []
				for v: Array in [[j, 0.045], [j + 1, 0.045], [j + 1, r * 0.985], [j, r * 0.985]]:
					var a := TAU * (int(v[0]) % n) / n
					q.append([Vector3(cos(a), 0, sin(a)) * float(v[1]) + Vector3.UP * float(e[0]), Color(pap.r, pap.g, pap.b, 0.0), Vector2(0.0, v[1])])
				FK.quad(st, q[0], q[1], q[2], q[3], Vector3.UP * float(e[1]))
		if loose > 0.0:
			for side: bool in [true, false]:
				FK.sheet(st, 6, 8, func(i: int, j: int) -> Array:
					var t := j / 8.0
					var fy := i / 6.0
					var a := PI * 0.5 - 0.28 - t * 0.55
					var rr := r + (0.0025 if j > 0 else -0.005) + 0.055 * t * t   # (it comes out of the roll)
					rr += 0.004 * sin(fy * 6.0 + t * 4.0) * t
					var p := Vector3(cos(a) * rr, lerpf(0.004, h - 0.004, fy) - 0.006 * t * t, sin(a) * rr)
					return [p + (Vector3.ZERO if side or i % 6 == 0 or j % 8 == 0 else -Vector3(cos(a), 0, sin(a)) * 0.0016), pap if side else _al(pap.darkened(0.08), 0.1), Vector2(r * 6.0 + t * loose, p.y)], not side))
	var card := Color(0.62, 0.47, 0.31)
	FK.into(FK.s(k, "x_cork"), xf, func(t: SurfaceTool) -> void: FK.turn(t, [[0.047, 0.0, card], [0.047, h + 0.001], [0.041, h + 0.001, card, true], [0.041, 0.0, null, true], [0.047, 0.0]], 24, 0.3))


# A tea towel w wide laid along `line` ([[z, y], ...] of xf) and hanging from where its y falls under `from`: cream, a teal
# stripe up each side, a hem at both ends, folds that open out as it falls.
static func cloth(k: Dictionary, xf: Transform3D, w: float, line: Array, from: float, stripe := TEAL_TILE) -> void:
	var cream := Color(0.95, 0.92, 0.84)
	var xs := [-0.5, -0.47, -0.41, -0.4085, -0.35, -0.3485, -0.325, -0.3235, -0.309, -0.3075, -0.2, -0.1, 0.0, 0.1, 0.2, 0.3075, 0.309, 0.3235, 0.325, 0.3485, 0.35, 0.4085, 0.41, 0.47, 0.5]
	var along := [0.0]
	for i in line.size() - 1:
		along.append(float(along[i]) + (line[i] as Vector2).distance_to(line[i + 1]))
	var total: float = along[-1]
	# (the hems: a row close to each end)
	FK.sheet(FK.s(k, "x_cloth"), line.size() - 1, xs.size() - 1, func(i: int, j: int) -> Array:
		var f: float = xs[j]
		var o: Vector2 = line[i]
		var fall := maxf(from - o.y, 0.0)
		var side: Vector2 = (line[mini(i + 1, line.size() - 1)] as Vector2) - line[maxi(i - 1, 0)]
		var n := Vector2(-side.y, side.x).normalized()
		if n.x < 0.0 and absf(n.x) > 0.3:
			n = -n
		var fold := (sin(f * 15.0 + 0.6) * 0.5 + sin(f * 27.0 + 2.0) * 0.22) * minf(fall * 0.075, 0.02)
		o += n * (fold + minf(fall * 0.075, 0.02) * 0.62) if fall > 0.0 else Vector2.ZERO
		var c := cream
		var af := absf(f)
		if (af > 0.35 - 0.0001 and af < 0.4086) or (af > 0.309 - 0.0001 and af < 0.3236):
			c = stripe
		if i == 0 or i == line.size() - 1:
			c = c.darkened(0.12)
		return [xf * Vector3(f * w * (1.0 - 0.06 * fall), o.y, o.x), _al(c, 0.35), Vector2(f * w, float(along[i]))], false, 0.3)


# One stave's top: its flat at y, eased 0.8 mm down into the joints round it.
static func _stave(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, y: float, col: Color, seed: float) -> void:
	var e := 0.0028
	var zm := (z0 + z1) * 0.5
	var at := func(x: float, z: float, down: float, al: float) -> Array: return [Vector3(x, y - down, z), _al(col, al), Vector2(x, z - zm)]
	FK.grp(st, seed)
	var a := [at.call(x0, z0, 0.0008, 0.0), at.call(x1, z0, 0.0008, 0.0), at.call(x1, z1, 0.0008, 0.0), at.call(x0, z1, 0.0008, 0.0)]
	var b := [at.call(x0 + e, z0 + e, 0.0, 0.7), at.call(x1 - e, z0 + e, 0.0, 0.7), at.call(x1 - e, z1 - e, 0.0, 0.7), at.call(x0 + e, z1 - e, 0.0, 0.7)]
	for i in 4:
		FK.quad(st, a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i], Vector3.UP)
	var f := e + 0.006
	var c := [at.call(x0 + f, z0 + f, 0.0, 1.0), at.call(x1 - f, z0 + f, 0.0, 1.0), at.call(x1 - f, z1 - f, 0.0, 1.0), at.call(x0 + f, z1 - f, 0.0, 1.0)]
	FK.grp(st, seed)
	for i in 4:
		FK.quad(st, b[i], b[(i + 1) % 4], c[(i + 1) % 4], c[i], Vector3.UP)
	FK.quad(st, c[0], c[1], c[2], c[3], Vector3.UP)


# A tiled upstand w wide, 0.15 high and 0.05 deep, its face on z = 0 of xf and its foot on y = 0: n white tiles, a teal
# half-round capping along the top.
static func splash(k: Dictionary, xf: Transform3D, w: float, n: int) -> void:
	var gl := FK.s(k, "x_glaze")
	board(FK.s(k, "x_lacquer"), xf * Vector3(0.0, 0.0602, -0.0275), Vector3(w, 0.1204, 0.045), Color(0.72, 0.71, 0.68), 0, 0.001, 0.0, xf.basis)   # the grout and what is behind it
	var tw := w / n
	for i in n:
		tile(gl, xf * Transform3D(Basis(), Vector3(-w * 0.5 + tw * (i + 0.5), 0.0605, 0.0)), tw - 0.004, 0.113, WHITE_TILE, fposmod(0.17 + 0.381 * i, 0.98))
	var m := int(roundf(w / 0.3))
	for i in m:
		var a := -w * 0.5 + w * i / m
		run(gl, [[-0.004, 0.1205, 0.2], [0.0, 0.1215, 0.0], [0.0025, 0.1255, 0.4], [0.0035, 0.132, 1.0], [0.002, 0.14, 1.0], [-0.0025, 0.1465, 1.0], [-0.0105, 0.15, 1.0], [-0.045, 0.15, 1.0], [-0.05, 0.1465, 0.2], [-0.05, 0.1205, 0.5], [-0.004, 0.1205, 0.2, true]],
				a + (0.0 if i == 0 else 0.0012), a + w / m - (0.0 if i == m - 1 else 0.0012), TEAL_TILE, xf, true, fposmod(0.09 + 0.43 * i, 0.98))


# One glazed tile w x h facing +z of xf, its face on z = 0, its edges rolled back into the grout.
static func tile(st: SurfaceTool, xf: Transform3D, w: float, h: float, col: Color, seed: float) -> void:
	var rings := [[0.0, -0.0065, 0.0], [0.0022, -0.0016, 0.1], [0.0065, 0.0, 0.75], [0.013, 0.0, 1.0]]
	var at := func(i: int, s: int) -> Array:
		var x := (w * 0.5 - float(rings[i][0])) * (1.0 if s == 1 or s == 2 else -1.0)
		var y := (h * 0.5 - float(rings[i][0])) * (1.0 if s > 1 else -1.0)
		return [xf * Vector3(x, y, rings[i][1]), _al(col, rings[i][2]), Vector2(x, y)]
	FK.grp(st, seed)
	for i in rings.size() - 1:
		for s in 4:
			FK.quad(st, at.call(i, s), at.call(i, (s + 1) % 4), at.call(i + 1, (s + 1) % 4), at.call(i + 1, s), xf.basis.z)
	FK.quad(st, at.call(3, 0), at.call(3, 1), at.call(3, 2), at.call(3, 3), xf.basis.z)


# ---------------------------------------------------------------- chairs

# A diner chair: a bent chrome tube frame, a ribbed chrome band round the seat, padding in tuck and roll with a piped edge.
static func _diner_chair(k: Dictionary) -> void:
	var s := FK.s(k, "x_steel")
	var v := FK.s(k, "x_vinyl")
	var bl := FK.s(k, "x_plastic")
	var tr := 0.0135
	var tube := func(pts: Array, r := 0.0135, n := 10) -> void:
		var rr := []
		for p in pts:
			rr.append(r)
		FK.sweep(s, pts, rr, CHROME, n)
	var collar := func(at: Vector3, along: Vector3, r := 0.0135) -> void:
		FK.into(s, Transform3D(_aim(along.normalized()), at), func(t: SurfaceTool) -> void:
			FK.turn(t, [[r * 0.9, -0.006, CHROME], [r * 1.22, -0.005], [r * 1.34, 0.0], [r * 1.22, 0.005], [r * 0.9, 0.006]], 12))
	for sx: float in [-1.0, 1.0]:
		var foot_f := Vector3(sx * 0.252, 0.02, 0.257)
		var foot_b := Vector3(sx * 0.252, 0.02, -0.274)
		var fr: Array = [foot_f, Vector3(sx * 0.226, 0.416, 0.198), Vector3(sx * 0.222, 0.416, -0.206)]
		tube.call(P.soften(fr, 0.055, 6, 0.1))
		var up: Array = [foot_b, Vector3(sx * 0.224, 0.4, -0.212), Vector3(sx * 0.214, 0.62, -0.24), Vector3(sx * 0.208, 0.845, -0.274)]
		tube.call(P.soften(up, 0.1, 5, 0.02))
		collar.call(Vector3(sx * 0.2225, 0.416, -0.198), Vector3.BACK)
		for f: Vector3 in [foot_f, foot_b]:
			var lean := (Vector3(sx * 0.225, 0.41, 0.2 * signf(f.z)) - f).normalized()
			FK.into(bl, Transform3D(_aim(lean), Vector3(f.x, 0.0, f.z)), func(t: SurfaceTool) -> void:
				FK.turn(t, [[0.0, 0.003, Color(0.13, 0.13, 0.14, 0.3)], [0.017, 0.003], [0.021, 0.006], [0.0205, 0.018], [0.0175, 0.03], [0.0135, 0.034]], 14))
			collar.call(f + lean * 0.018, lean, 0.0142)
		# the stretcher down each side
		var a := foot_f.lerp(Vector3(sx * 0.226, 0.416, 0.198), 0.44)
		var b := foot_b.lerp(Vector3(sx * 0.224, 0.4, -0.212), 0.46)
		tube.call([a, b], 0.0095, 8)
		collar.call(a + (b - a).normalized() * 0.016, b - a, 0.0095)
		collar.call(b - (b - a).normalized() * 0.016, b - a, 0.0095)
	var my := 0.1965
	tube.call([Vector3(-0.2395, my, -0.008), Vector3(0.2395, my, -0.008)], 0.0095, 8)
	for sx: float in [-1.0, 1.0]:
		collar.call(Vector3(sx * 0.224, my, -0.008), Vector3.RIGHT, 0.0095)

	# the seat: a black pan, a ribbed chrome band, the cushion
	var w := 0.47
	var d := 0.45
	var r := 0.07
	loft(bl, [[w - 0.05, d - 0.05, r - 0.02, 0.4225, BLACK], [w - 0.006, d - 0.006, r, 0.4265, BLACK], [w - 0.006, d - 0.006, r, 0.44, BLACK]], Callable(), 1, 5)
	var band := []
	for e: Array in [[-0.006, 0.427], [0.002, 0.427], [0.0042, 0.4292], [0.0042, 0.4332], [0.0012, 0.436], [0.0042, 0.4388], [0.0042, 0.4428], [0.0012, 0.4456], [0.0042, 0.4484], [0.0042, 0.4524], [0.002, 0.4545], [-0.006, 0.4545]]:
		band.append([w + e[0] * 2.0, d + e[0] * 2.0, r + e[0], e[1], CHROME])
	loft(s, band)
	loft(v, [[w - 0.008, d - 0.008, r - 0.004, 0.4535, _al(VINYL, 0.1)], [w + 0.004, d + 0.004, r + 0.002, 0.459, _al(VINYL, 0.8)], [w + 0.006, d + 0.006, r + 0.003, 0.4655, VINYL], [w, d, r, 0.473, _al(VINYL, 0.2)]], Callable(), 0, 6, 0.2)
	cord(v, w - 0.003, d - 0.003, r - 0.0015, 0.4755, 0.0058, PIPING)
	_tuft(k, w - 0.01, d - 0.01, r - 0.005, 0.476, 0.021, 5, Callable(), 0.4)

	# the back: the same, bent round the sitter, bolted to the two uprights
	var bw := 0.46
	var bh := 0.265
	var br := 0.062
	var lay := Transform3D(Basis(Vector3.RIGHT, -0.15) * Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(0.0, 0.768, -0.236))
	var bend := func(p: Vector3) -> Vector3: return lay * Vector3(p.x, p.y + 0.62 * p.x * p.x, p.z)
	loft(v, [[bw - 0.05, bh - 0.05, br - 0.025, -0.0215, VINYL], [bw - 0.016, bh - 0.016, br - 0.008, -0.0195, _al(VINYL, 0.9)], [bw - 0.002, bh - 0.002, br - 0.001, -0.0125, VINYL], [bw, bh, br, 0.0, _al(VINYL, 0.2)]], bend, 0, 6, 0.7, 5)
	pad_back(v, bw - 0.05, bh - 0.05, br - 0.025, -0.0215, bend)
	pad_back(v, bw, bh, br, 0.0, bend, true)   # (and closed under the cushion)
	cord(v, bw - 0.003, bh - 0.003, br - 0.0015, 0.002, 0.0056, PIPING, bend, 0.0, 5)
	_tuft(k, bw - 0.01, bh - 0.01, br - 0.005, 0.003, 0.019, 7, bend, 0.9)
	for sx: float in [-1.0, 1.0]:
		for y: float in [0.715, 0.805]:
			var at := Vector3(sx * 0.214, 0.62, -0.24).lerp(Vector3(sx * 0.208, 0.845, -0.274), (y - 0.62) / 0.225)
			var out := Vector3(0.0, -0.15, -1.0).normalized()
			FK.into(s, Transform3D(_aim(-out), at), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0085, 0.0, CHROME], [0.0085, 0.03]], 10))
			FK.into(s, Transform3D(_aim(out), at + out * tr * 0.8), func(t: SurfaceTool) -> void:   # an acorn nut
				FK.turn(t, FK.curve([[0.0105, 0.0, CHROME], [0.0105, 0.0035, null, false, true], [0.0082, 0.0045, null, false, true], [0.0078, 0.009], [0.0048, 0.0135], [0.0, 0.0145]], 2), 12))


# The flat back of the backrest (a few strips, so it follows the bend).
static func pad_back(st: SurfaceTool, w: float, d: float, r: float, y: float, warp: Callable, up := false) -> void:
	var line := PackedVector2Array(P.round_rect(w, d, r, 6))
	FK.grp(st, 0.7)
	var n := 8
	for i in n:
		var a := -w * 0.5 + w * i / n
		var strip := PackedVector2Array([Vector2(a, -d), Vector2(a + w / n, -d), Vector2(a + w / n, d), Vector2(a, d)])
		for poly: PackedVector2Array in Geometry2D.intersect_polygons(line, strip):
			var tris := Geometry2D.triangulate_polygon(poly)
			for t in range(0, tris.size(), 3):
				var q := []
				for e in 3:
					var p := poly[tris[t + e]]
					q.append([warp.call(Vector3(p.x, y, p.y)), VINYL, p])
				FK.tri(st, q[0], q[1], q[2], (warp.call(Vector3(0, 1 if up else -1, 0)) as Vector3) - (warp.call(Vector3.ZERO) as Vector3))


# A cushion's face in tuck and roll: a plain border, a stitched seam, and inside it `rolls` padded rolls running front to back.
static func _tuft(k: Dictionary, w: float, d: float, r: float, y: float, dome: float, rolls: int, warp: Callable, seed: float) -> void:
	var seam := r - 0.011
	var half := w * 0.5 - r
	var top := func(x: float, z: float, inside: float) -> Array:
		var swell := 1.0 - pow(1.0 - clampf(inside / 0.12, 0.0, 1.0), 2.4)
		var hh := dome * 0.62 * swell
		var al := clampf(inside / 0.006, 0.0, 1.0)
		var groove := exp(-pow((inside - seam) / 0.0042, 2.0))
		hh -= 0.0052 * groove
		al = minf(al, 1.0 - groove)
		if inside > seam:
			var f := fposmod((x + half) / (half * 2.0) * rolls, 1.0) * 2.0 - 1.0 if absf(x) < half - 0.0001 else 1.0
			var roll := sqrt(maxf(1.0 - f * f * 0.98, 0.0))
			var ease := smoothstep(0.0, 0.016, inside - seam)
			hh += (dome * 0.42 * roll - 0.002 * (1.0 - roll)) * ease
			al = minf(al, lerpf(1.0, smoothstep(0.1, 0.62, roll), ease))
		return [y + hh, al, VINYL]
	var xs := []
	for i in rolls:
		for f: float in [0.0, 0.07, 0.24, 0.5, 0.76, 0.93]:
			xs.append(-1.0 + 2.0 * (i + f) / rolls)
	xs.append(1.0)
	var zs := []
	for i in 5:
		zs.append(-1.0 + 2.0 * i / 4.0)
	var st := FK.s(k, "x_vinyl")
	pad(st, w, d, r, [0.0, 0.006, 0.018, 0.034, seam - 0.009, seam - 0.004, seam, seam + 0.004, seam + 0.0085], xs, zs, top, warp, seed)
	var lie := func(x: float, z: float) -> float:
		var q := Vector2(maxf(absf(x) - (w * 0.5 - r), 0.0), maxf(absf(z) - (d * 0.5 - r), 0.0))
		return top.call(x, z, r - q.length())[0]
	var inn := seam - 0.0085
	stitches(FK.s(k, "x_vinyl"), w - inn * 2.0, d - inn * 2.0, r - inn, PIPING, lie, warp)


# A plain wooden café chair: turned front legs, raked back posts, a dished seat, two ladder slats and an arched crest rail.
const CHERRY := Color(0.62, 0.37, 0.235)

static func _wood_chair(k: Dictionary) -> void:
	var tw := FK.s(k, "x_wood")
	var sv := FK.s(k, "x_stave")
	var dark := CHERRY.darkened(0.16)
	var fx := 0.212
	var fz := 0.205
	for sx: float in [-1.0, 1.0]:
		var out := Vector3(sx * 0.03, 1.0, -0.028).normalized()
		FK.into(tw, Transform3D(_aim(Vector3(-out.x, out.y, out.z)), Vector3(sx * (fx + 0.014), 0.0, fz + 0.012)), func(t: SurfaceTool) -> void:
			FK.turn(t, FK.curve([[0.0, 0.007, dark, false, true], [0.0125, 0.007, null, false, true], [0.0165, 0.02], [0.0195, 0.034], [0.0145, 0.046], [0.0155, 0.06], [0.0205, 0.13], [0.0245, 0.21], [0.0245, 0.245], [0.0185, 0.262], [0.0245, 0.272], [0.0245, 0.281], [0.0185, 0.291], [0.0215, 0.33], [0.0265, 0.37], [0.0265, 0.418, null, false, true], [0.0, 0.4185]], 3), 16, 0.2 + sx * 0.1))
		FK.into(FK.s(k, "x_plastic"), Transform3D(Basis(), Vector3(sx * (fx + 0.014), 0.0, fz + 0.012)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0, 0.0, BLACK], [0.0125, 0.0], [0.0135, 0.004], [0.0125, 0.009], [0.0, 0.0095]], 12))
		# the back post, floor to crest in one bent piece
		var pts := []
		var rr := []
		for i in 13:
			var t := i / 12.0
			var y := lerpf(0.006, 0.868, t)
			var z := -0.232 - 0.062 * pow(clampf((y - 0.4) / 0.47, 0.0, 1.0), 1.35) - 0.03 * pow(clampf((0.4 - y) / 0.4, 0.0, 1.0), 1.5)
			pts.append(Vector3(sx * (fx - 0.004), y, z))
			var thick := lerpf(0.0165, 0.0225, clampf(1.0 - absf(y - 0.42) / 0.42, 0.0, 1.0))
			rr.append(Vector2(thick * 0.92, thick))
		pts.append(pts[-1] + Vector3(0.0, 0.007, -0.0008))
		rr.append(Vector2(0.0115, 0.0125))
		pts.append(pts[-1] + Vector3(0.0, 0.008, -0.0009))
		rr.append(Vector2(0.0175, 0.0185))
		pts.append(pts[-1] + Vector3(0.0, 0.011, -0.0012))
		rr.append(Vector2(0.0185, 0.0195))
		pts.append(pts[-1] + Vector3(0.0, 0.009, -0.001))
		rr.append(Vector2(0.0115, 0.0125))
		FK.sweep(tw, pts, rr, dark, 14, 0.5 + sx * 0.2)
		# side stretchers, thicker in their middles
		for y: float in [0.155, 0.29]:
			FK.sweep(FK.s(k, "x_beam"), [Vector3(sx * fx, y, -0.24), Vector3(sx * fx, y, -0.12), Vector3(sx * (fx + 0.004), y, 0.0), Vector3(sx * (fx + 0.006), y, 0.11), Vector3(sx * (fx + 0.008), y, 0.21)], [0.0085, 0.0115, 0.013, 0.0115, 0.0085], dark, 10, 0.3 + y)
		board(sv, Vector3(sx * (fx - 0.002), 0.396, -0.012), Vector3(0.022, 0.05, 0.4), dark, 2, 0.003, 0.012)
	for e: Array in [[0.215, 0.212], [0.215, -0.241]]:
		FK.sweep(FK.s(k, "x_plank"), [Vector3(-fx, e[0], e[1]), Vector3(-0.1, e[0], e[1]), Vector3(0.0, e[0], e[1]), Vector3(0.1, e[0], e[1]), Vector3(fx, e[0], e[1])], [0.0085, 0.0115, 0.013, 0.0115, 0.0085], dark, 10, 0.4 + float(e[1]))
	board(sv, Vector3(0.0, 0.396, 0.203), Vector3(0.39, 0.05, 0.022), dark, 0, 0.003, 0.012)
	board(sv, Vector3(0.0, 0.396, -0.222), Vector3(0.39, 0.05, 0.022), dark, 0, 0.003, 0.012)

	# the seat: a thick board, its edge rounded over, dished for two legs
	var w := 0.53
	var d := 0.5
	var r := 0.062
	loft(sv, [[w - 0.05, d - 0.05, r - 0.022, 0.4195, _al(CHERRY.darkened(0.2), 1.0)], [w - 0.022, d - 0.022, r - 0.008, 0.4235, _al(CHERRY, 0.8)], [w - 0.003, d - 0.003, r - 0.001, 0.4355, _al(CHERRY, 0.9)], [w, d, r, 0.445, _al(CHERRY, 0.7)], [w - 0.004, d - 0.004, r - 0.002, 0.4545, _al(CHERRY, 0.15)], [w - 0.016, d - 0.016, r - 0.008, 0.4605, _al(CHERRY, 0.3)]], Callable(), 1, 6, 0.31)
	var dish := func(x: float, z: float, inside: float) -> Array:
		var hollow := 0.0
		for sx: float in [-1.0, 1.0]:
			hollow += exp(-pow((x - sx * 0.105) / 0.092, 2.0) - pow((z + 0.02) / 0.15, 2.0))
		return [0.4605 - 0.0125 * hollow * smoothstep(0.0, 0.05, inside) + 0.0012 * smoothstep(0.0, 0.02, inside), clampf(0.3 + inside / 0.02, 0.0, 1.0), CHERRY]
	var cuts := []
	for i in 15:
		cuts.append(-1.0 + 2.0 * i / 14.0)
	pad(sv, w - 0.016, d - 0.016, r - 0.008, [0.0, 0.01, 0.024, r - 0.008], cuts, cuts, dish, Callable(), 0.31, 4)

	# the slats, bent round the back
	var zb := func(y: float) -> float: return -0.232 - 0.062 * pow(clampf((y - 0.4) / 0.47, 0.0, 1.0), 1.35)
	for e: Array in [[0.575, 0.052, 0.0, 0.017], [0.69, 0.052, 0.0, 0.017], [0.8, 0.078, 0.022, 0.02]]:
		var y: float = e[0]
		var tilt := atan2(float(zb.call(y + 0.03)) - float(zb.call(y - 0.03)), 0.06)
		var warp := func(p: Vector3) -> Vector3:
			var f := p.x / fx
			var up := p.y + float(e[2]) * (1.0 - f * f) * clampf(p.y / float(e[1]) + 0.5, 0.0, 1.0)
			return Vector3(p.x, y + up, float(zb.call(y)) + up * tilt + p.z - 0.024 * (1.0 - f * f))
		bent(sv, bar_section(e[1], e[3], 0.0055), -fx + 0.008, fx - 0.008, 12, warp, CHERRY, fposmod(y * 3.1, 0.98))
		for sx: float in [-1.0, 1.0]:   # a peg through each joint
			FK.into(FK.s(k, "x_cork"), Transform3D(_aim(Vector3.BACK), Vector3(sx * (fx - 0.004), y, float(zb.call(y)) + 0.0175)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0058, -0.002, Color(0.4, 0.22, 0.13)], [0.0056, 0.0024], [0.0044, 0.0034], [0.0, 0.0038]], 10))


# The diner chair's low stool: a chrome trumpet and column, a ribbed band, a round seat pleated to a button.
static func _diner_stool(k: Dictionary) -> void:
	var s := FK.s(k, "x_steel")
	var v := FK.s(k, "x_vinyl")
	var bl := FK.s(k, "x_plastic")
	FK.turn(bl, [[0.0, 0.0, BLACK], [0.2, 0.0], [0.2115, 0.003], [0.213, 0.009], [0.208, 0.0125]], 40)
	FK.turn(s, FK.curve([[0.2085, 0.0115, CHROME], [0.209, 0.0165], [0.204, 0.021], [0.196, 0.0225, null, false, true], [0.193, 0.0255, null, false, true], [0.16, 0.034], [0.11, 0.05], [0.074, 0.074], [0.054, 0.11], [0.0475, 0.15]], 3), 40)
	FK.turn(s, FK.curve([[0.0475, 0.15, CHROME], [0.0535, 0.153], [0.0555, 0.1595], [0.0535, 0.166], [0.0445, 0.1685, null, false, true], [0.043, 0.24, null, false, true], [0.052, 0.243], [0.054, 0.25], [0.052, 0.257]], 2), 28)
	# the pan under the seat, on four gussets
	FK.turn(bl, [[0.05, 0.256, BLACK], [0.12, 0.2585], [0.225, 0.272], [0.247, 0.2775], [0.247, 0.2835]], 40)
	for i in 4:
		var b := Basis(Vector3.UP, TAU * i / 4.0 + 0.4)
		FK.sweep(s, [b * Vector3(0.05, 0.236, 0.0), b * Vector3(0.09, 0.2465, 0.0), b * Vector3(0.15, 0.2565, 0.0)], [Vector2(0.0065, 0.009), Vector2(0.0065, 0.007), Vector2(0.0065, 0.004)], CHROME, 8, 0.0, b * Vector3.BACK)
	var band := []
	for e: Array in [[-0.026, 0.281], [0.0, 0.281], [0.0042, 0.2832], [0.0042, 0.2882], [0.0008, 0.2912], [0.0042, 0.2942], [0.0042, 0.2992], [0.0008, 0.3022], [0.0042, 0.3052], [0.0042, 0.3102], [0.0, 0.3124], [-0.012, 0.3124]]:
		band.append([0.268 + float(e[0]), e[1], CHROME])
	FK.turn(s, band, 56)
	var ro := 0.27
	FK.turn(v, FK.curve([[ro - 0.008, 0.311, _al(VINYL, 0.1)], [ro + 0.004, 0.318, _al(VINYL, 0.8)], [ro + 0.0085, 0.329, VINYL], [ro + 0.006, 0.34, VINYL], [ro - 0.002, 0.3485, _al(VINYL, 0.15)]], 2), 56, 0.2)
	var tor := []
	for i in 9:
		var a := -PI * 0.75 + TAU * i / 8.0
		tor.append([ro - 0.003 + cos(a) * 0.0056, 0.3515 + sin(a) * 0.0056, PIPING])
	FK.turn(v, tor, 56)
	# the top: a plain border, a stitched seam, sixteen pleats drawn in under the button
	var pl := 16
	var per := 6
	var n := pl * per
	var rs := [ro - 0.006, ro - 0.012, ro - 0.022, ro - 0.034, ro - 0.0405, ro - 0.045, ro - 0.0495, ro - 0.056, ro - 0.072, 0.17, 0.135, 0.1, 0.066, 0.042, 0.026, 0.016]
	var seam := ro - 0.045
	var top := func(rad: float, f: float) -> Array:
		var inside := ro - 0.006 - rad
		var hh := 0.3515 + 0.021 * (1.0 - pow(1.0 - clampf(inside / 0.12, 0.0, 1.0), 2.4))
		var al := clampf(inside / 0.006, 0.0, 1.0)
		var groove := exp(-pow((rad - seam) / 0.0042, 2.0))
		hh -= 0.005 * groove
		al = minf(al, 1.0 - groove)
		if rad < seam:
			var roll := sqrt(maxf(1.0 - f * f * 0.98, 0.0))
			var ease := smoothstep(0.0, 0.016, seam - rad)
			hh += (0.0095 * roll * smoothstep(0.0, 0.11, rad) - 0.0015 * (1.0 - roll)) * ease
			hh -= 0.012 * pow(1.0 - smoothstep(0.012, 0.075, rad), 2.0)
			al = minf(al, lerpf(1.0, smoothstep(0.1, 0.62, roll), ease))
		return [hh, al]
	var fr := [0.0, 0.07, 0.25, 0.5, 0.75, 0.93]
	FK.sheet(v, rs.size() - 1, n, func(i: int, j: int) -> Array:
		var f: float = fr[j % per]
		var a := TAU * ((j % n) / per + f) / pl
		var h: Array = top.call(rs[i], f * 2.0 - 1.0)
		return [Vector3(cos(a) * float(rs[i]), h[0], sin(a) * float(rs[i])), _al(VINYL, h[1]), Vector2(cos(a), sin(a)) * float(rs[i])], true, 0.4)
	stitches(v, (seam + 0.0085) * 2.0, (seam + 0.0085) * 2.0, seam + 0.0084, PIPING, func(x: float, z: float) -> float: return top.call(Vector2(x, z).length(), 0.0)[0])
	FK.turn(v, FK.curve([[0.0195, 0.3625, _al(VINYL, 0.1)], [0.0215, 0.368, _al(VINYL, 0.6)], [0.017, 0.3745, VINYL], [0.0, 0.3775, VINYL]], 3), 20, 0.7)


# ---------------------------------------------------------------- café tables

const NUT := [Color(0.5, 0.29, 0.18), Color(0.44, 0.25, 0.155), Color(0.56, 0.34, 0.21), Color(0.4, 0.22, 0.14)]

static func _round_table(k: Dictionary, name: String) -> void:
	var small := "_small" in name
	var r := 0.56 if small else 1.125
	if "table_round_B" in name:
		_pedestal_table(k, r)
	else:
		_diner_table(k, r, small)
	if name.ends_with("_decorated"):
		(load("res://scripts/refined_kitchen.gd") as GDScript)._table_things(k, Vector3(0.0, 0.75, 0.0), small)


static func _circle(r: float, n: int) -> Array:
	var out := []
	for i in n:
		out.append(Vector2(cos(TAU * i / n), sin(TAU * i / n)) * r)
	return out


# The diner's: a butcher-block top in a ribbed chrome band, on a fluted column and a stepped chrome foot.
static func _diner_table(k: Dictionary, r: float, small: bool) -> void:
	var s := FK.s(k, "x_steel")
	var bl := FK.s(k, "x_plastic")
	var n := 48 if small else 72
	var ring := _circle(r - 0.0085, n)
	block_shape(k, ring, ring + [ring[0]], 0.697, 0.75, 0.0, MAPLE, 4217, 0.062 if small else 0.075)
	var band := []
	for e: Array in [[-0.03, 0.6985], [-0.03, 0.6925], [-0.004, 0.6925], [0.0, 0.695], [0.0, 0.7035], [-0.0036, 0.7075], [0.0, 0.7115], [0.0, 0.7195], [-0.0036, 0.7235], [0.0, 0.7275], [0.0, 0.7365], [-0.0025, 0.742], [-0.0075, 0.7455], [-0.0115, 0.7462], [-0.0115, 0.74]]:
		band.append([r + float(e[0]), e[1], CHROME])
	FK.turn(s, band, n)
	# the spider under the top, bolted up into it
	for i in 4:
		var b := Basis(Vector3.UP, TAU * i / 4.0 + PI * 0.25)
		var reach := r * 0.62
		FK.sweep(s, [b * Vector3(0.05, 0.655, 0.0), b * Vector3(reach * 0.45, 0.672, 0.0), b * Vector3(reach, 0.688, 0.0)], [Vector2(0.022, 0.017), Vector2(0.018, 0.012), Vector2(0.013, 0.006)], CHROME, 10, 0.0, b * Vector3.BACK)
	var f := r * 0.52
	FK.turn(bl, [[0.0, 0.0, BLACK], [f - 0.012, 0.0], [f + 0.0015, 0.004], [f + 0.0035, 0.011], [f - 0.003, 0.0155]], n)
	# the foot: a chrome rim, then terraces of black enamel (in steel, one that wide only showed the floor's own color)
	var m := 40 if small else 56
	FK.turn(s, FK.curve([[f - 0.003, 0.0145, CHROME], [f - 0.002, 0.021], [f - 0.009, 0.0285], [f - 0.024, 0.032], [f - 0.032, 0.03]], 2), m)
	var ink := Color(0.15, 0.155, 0.165, 0.9)
	var prof := [[f - 0.026, 0.0305, ink]]
	var steps := 2 if small else 3
	for i in steps:
		var x := lerpf(f - 0.03, 0.13, (i + 1.0) / (steps + 0.7))
		var y := 0.0325 + 0.0135 * (i + 1)
		prof.append_array([[x + 0.012, y - 0.0085, ink], [x + 0.003, y - 0.0065, ink, true], [x, y + 0.0015, ink], [x - 0.006, y + 0.0035, ink, true]])
	prof.append_array([[0.125, 0.0325 + 0.0135 * steps + 0.014, ink], [0.094, 0.108, ink], [0.078, 0.14, ink], [0.0715, 0.16, ink]])
	FK.turn(FK.s(k, "x_enamel"), prof, m)
	# the column: a collar at each end, flutes between them
	FK.turn(s, FK.curve([[0.0715, 0.16, CHROME], [0.078, 0.164], [0.0805, 0.172], [0.078, 0.18], [0.067, 0.184], [0.055, 0.1855]], 2), 32)
	FK.turn(s, [[0.062, 0.18, CHROME], [0.062, 0.598]], 60, 0.0, func(_v: float, a: float) -> float: return 1.0 - 0.055 * pow(absf(cos(a * 7.5)), 0.7))
	FK.turn(s, FK.curve([[0.055, 0.5925, CHROME], [0.067, 0.594], [0.078, 0.598], [0.0805, 0.606], [0.078, 0.614], [0.071, 0.618], [0.074, 0.635], [0.092, 0.658], [0.128, 0.676], [0.15, 0.682], [0.15, 0.6965]], 1), 32)
	for i in 8:   # bolts in the foot
		var a := TAU * i / 8.0
		var at := Vector3(cos(a), 0.0, sin(a)) * (f - 0.045)
		screw(s, at + Vector3.UP * 0.0382, Vector3.UP, 0.0085, CHROME, a * 1.7)


# The old room's: walnut boards in a moulded rim, on a turned post and four carved feet.
static func _pedestal_table(k: Dictionary, r: float) -> void:
	var n := 72
	var tw := FK.s(k, "x_wood")
	var ring := _circle(r - 0.052, n)
	block_shape(k, ring, ring + [ring[0]], 0.7, 0.7494, 0.0, NUT, 91, 0.145, 0.0)
	# the rim: bent boards end to end, an ogee under a bead
	var sv := FK.s(k, "x_stave")
	var prof := [[-0.0525, 0.75, 0.2], [-0.05, 0.75, 0.9], [-0.03, 0.75, 1.0], [-0.0115, 0.75, 0.6], [-0.0045, 0.7475, 0.1], [0.0, 0.741, 0.1], [0.0, 0.734, 0.4], [-0.005, 0.7275, 0.3], [-0.0105, 0.7255, 0.9, true], [-0.0115, 0.718, 1.0], [-0.0165, 0.7095, 1.0], [-0.026, 0.703, 0.9],
			[-0.035, 0.6985, 0.3], [-0.0385, 0.692, 0.3], [-0.045, 0.6885, 0.8], [-0.09, 0.6885, 1.0, true], [-0.09, 0.702, 1.0, true]]
	var col: Color = NUT[1]
	for part in 6:
		var along := 0.0
		FK.grp(sv, 0.13 * part + 0.05)
		var c := col.lerp(NUT[(part * 3) % 4], 0.5)
		for i in prof.size() - 1:
			if prof[i].size() > 3:
				FK.grp(sv, 0.13 * part + 0.05)
			var d := Vector2(prof[i + 1][0] - prof[i][0], prof[i + 1][1] - prof[i][1])
			for j in n / 6:
				var q := []
				for e: Array in [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]:
					var a: float = TAU * (part * n / 6 + e[1]) / n
					var rr := r + float(prof[e[0]][0])
					q.append([Vector3(cos(a) * rr, prof[e[0]][1], sin(a) * rr), _al(c, prof[e[0]][2]), Vector2(a * r, along if e[0] == i else along + d.length())])
				var m := TAU * (part * n / 6 + j + 0.5) / n
				FK.quad(sv, q[0], q[1], q[2], q[3], Vector3(cos(m) * -d.y, d.x, sin(m) * -d.y))
			along += d.length()
	var dk := (NUT[1] as Color)
	# the post: vase, rings and a spreading head
	FK.turn(tw, FK.curve([[0.0, 0.118, dk], [0.062, 0.12], [0.068, 0.132], [0.058, 0.146, null, false, true], [0.1, 0.152, null, false, true], [0.112, 0.168], [0.112, 0.238], [0.1, 0.254, null, false, true], [0.076, 0.258, null, false, true], [0.083, 0.27], [0.076, 0.282], [0.062, 0.29], [0.066, 0.32], [0.094, 0.385], [0.102, 0.43], [0.09, 0.478],
			[0.062, 0.52], [0.055, 0.545], [0.07, 0.553], [0.075, 0.564], [0.07, 0.575], [0.057, 0.583], [0.07, 0.612], [0.115, 0.642], [0.16, 0.654, null, false, true], [0.162, 0.67, null, false, true], [0.2, 0.674, null, false, true], [0.206, 0.69]], 3), 36, 0.2)
	for i in 4:   # two bearers' ends under the top, and the feet
		var b := Basis(Vector3.UP, TAU * i / 4.0 + PI * 0.25)
		var pts := []
		var rr := []
		for e: Array in [[0.085, 0.205, 0.03, 0.036], [0.16, 0.222, 0.03, 0.037], [0.26, 0.206, 0.028, 0.034], [0.37, 0.155, 0.026, 0.028], [0.47, 0.092, 0.0245, 0.0235], [0.55, 0.05, 0.026, 0.0215], [0.6, 0.0385, 0.029, 0.0235], [0.636, 0.0385, 0.029, 0.0245], [0.658, 0.043, 0.021, 0.018]]:
			pts.append(b * Vector3(e[0] * r / 1.125, e[1], 0.0))
			rr.append(Vector2(e[2], e[3]))
		var sm := []
		var sr := []
		for j in pts.size() - 1:
			for h in 3:
				var t := h / 3.0
				sm.append((pts[j] as Vector3).cubic_interpolate(pts[j + 1], pts[maxi(j - 1, 0)], pts[mini(j + 2, pts.size() - 1)], t))
				sr.append((rr[j] as Vector2).lerp(rr[j + 1], t))
		sm.append(pts[-1])
		sr.append(rr[-1])
		FK.sweep(tw, sm, sr, dk.lightened(0.03), 14, 0.2 * i, b * Vector3.BACK)
		# a brass cup and castor pad under each toe
		FK.into(FK.s(k, "x_steel"), Transform3D(Basis(), b * Vector3(0.61 * r / 1.125, 0.0, 0.0)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0, 0.0, COPPER], [0.021, 0.0], [0.0245, 0.004], [0.0235, 0.012], [0.017, 0.018], [0.015, 0.024]], 16))


# ---------------------------------------------------------------- the range hood, the hobs

const SHEET := Color(0.78, 0.79, 0.81, 0.0)   # (brushed steel sheet)

# A box's four sides and the flare over them: rings [[x half, z front, z back, y, colour, new group?], ...], each side a face of its own.
static func _flared(st: SurfaceTool, rings: Array, seed := 0.0) -> void:
	for side in 4:
		FK.grp(st, seed + side * 0.21)
		var along := 0.0
		for i in rings.size() - 1:
			if i > 0 and rings[i].size() > 5:
				FK.grp(st, seed + side * 0.21)
			var q := []
			var mid := Vector3.ZERO
			for e: Array in [[i, 0], [i, 1], [i + 1, 1], [i + 1, 0]]:
				var g: Array = rings[e[0]]
				var c := [Vector3(-g[0], g[3], g[1]), Vector3(g[0], g[3], g[1]), Vector3(g[0], g[3], g[2]), Vector3(-g[0], g[3], g[2])]
				var p: Vector3 = c[(side + e[1]) % 4]
				q.append([p, g[4], Vector2(p.x if side % 2 == 0 else p.z, along)])
				mid += p * 0.25
			var a: Vector3 = q[0][0]
			var away: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][side]
			var up := (q[3][0] as Vector3) - a
			if side == 2 and up.y < 0.0:   # (the back is one flat sheet: a lip turned under there would lie in its plane)
				continue
			var n := away * up.y - Vector3.UP * up.dot(away)   # (the outside is on the right of the section as traced: a lip turned under faces down)
			for e in 4:   # (the brush runs round the hood; v up it)
				q[e][2].y = (q[e][0] as Vector3).distance_to(a if e < 1 else (q[0][0] if e < 2 else q[1][0])) + along if e > 1 else along
			FK.quad(st, q[0], q[1], q[2], q[3], n)
			along += ((q[3][0] as Vector3) + q[2][0]).distance_to((q[0][0] as Vector3) + q[1][0]) * 0.5


# A hood in brushed steel sheet: a swept chimney breast strapped and riveted in copper, a rolled lip, filters and lamps under it.
static func _hood(k: Dictionary) -> void:
	var s := FK.s(k, "x_steel")
	var steps := 9
	var z0 := -0.6
	var at := func(t: float) -> Array:   # the breast at t, 0 the canopy, 1 the duct: [half width, front]
		var f := pow(1.0 - t, 1.75)
		return [lerpf(0.305, 0.738, f), lerpf(-0.045, 0.585, f), lerpf(0.236, 0.9, t)]
	# the canopy: a band with a rolled lip under and over
	_flared(s, [[0.728, 0.578, z0, 0.012, SHEET], [0.742, 0.592, z0, 0.003, SHEET], [0.75, 0.6, z0, 0.012, SHEET], [0.75, 0.6, z0, 0.03, SHEET], [0.744, 0.594, z0, 0.037, SHEET, true], [0.744, 0.594, z0, 0.186, SHEET, true], [0.75, 0.6, z0, 0.193, SHEET, true], [0.75, 0.6, z0, 0.214, SHEET],
			[0.746, 0.595, z0, 0.224, SHEET], [0.738, 0.585, z0, 0.2285, SHEET], [0.7, 0.55, z0, 0.2285, SHEET, true]], 0.1)
	var rings := []
	for i in steps + 1:
		var e: Array = at.call(float(i) / steps)
		rings.append([e[0], e[1], z0, e[2] - (0.012 if i == 0 else 0.0), SHEET])
	_flared(s, rings, 0.3)
	# copper straps down its two front edges and the middle, riveted
	var strap := func(side: float, w: float) -> void:
		FK.grp(s, 0.4)
		for i in steps:
			var q := []
			for e: Array in [[i, -1.0], [i, 1.0], [i + 1, 1.0], [i + 1, -1.0]]:
				var o: Array = at.call(float(e[0]) / steps)
				var x: float = side * float(o[0]) + (e[1] * w * 0.5 if side == 0.0 else -side * (w * 0.5 + e[1] * side * w * 0.5))
				if side != 0.0 and e[1] * side < 0.0:   # (its outer edge, out to the side strap's face)
					x += side * 0.0032
				q.append([Vector3(x, float(o[2]) + (0.0022 if e[0] > 0 else -0.012), float(o[1]) + 0.0032), _al(COPPER, 0.4), Vector2(float(e[0]) * 0.1, e[1] * w * 0.5)])
			FK.quad(s, q[0], q[1], q[2], q[3], Vector3(0.0, 0.4, 1.0))
			for g: Array in [[0, 3, -1.0], [1, 2, 1.0]]:   # its edges
				var lo: Vector3 = q[g[0]][0]
				var hi: Vector3 = q[g[1]][0]
				var way: float = signf(lo.x - ((q[0][0] as Vector3).x + (q[1][0] as Vector3).x) * 0.5)
				if side != 0.0 and way == side:
					continue
				var under := Vector3(0.0, -0.003, -0.0045)
				FK.grp(s, 0.42)
				FK.quad(s, [lo, _al(COPPER, 0.4), Vector2(0.0, 0.0)], [hi, _al(COPPER, 0.4), Vector2(0.1, 0.0)], [hi + under, _al(COPPER, 0.4), Vector2(0.1, 0.005)], [lo + under, _al(COPPER, 0.4), Vector2(0.0, 0.005)], Vector3(way, 0.0, 0.0))
			FK.grp(s, 0.4)
		for i in steps:
			var t := (i + 0.5) / steps
			var a: Array = at.call(t - 0.02)
			var b: Array = at.call(t + 0.02)
			var o: Array = at.call(t)
			var out := Vector3(0.0, float(a[1]) - b[1], float(b[2]) - a[2]).normalized()
			var x := side * float(o[0]) - side * w * 0.5
			FK.into(s, Transform3D(_aim(out), Vector3(x, float(o[2]) + 0.002, float(o[1]) + 0.003)), func(t2: SurfaceTool) -> void: FK.turn(t2, [[0.0085, -0.002, COPPER], [0.0078, 0.0028], [0.0045, 0.0052], [0.0, 0.006]], 9))
	for side: float in [-1.0, 0.0, 1.0]:
		strap.call(side, 0.034)
	for sx: float in [-1.0, 1.0]:   # (the corner straps' other half, on the sides)
		FK.grp(s, 0.45)
		for i in steps:
			var q := []
			for e: Array in [[i, 0.0], [i, 1.0], [i + 1, 1.0], [i + 1, 0.0]]:
				var o: Array = at.call(float(e[0]) / steps)
				q.append([Vector3(sx * (float(o[0]) + 0.0032), float(o[2]) + (0.0022 if e[0] > 0 else -0.012), float(o[1]) + 0.0032 - 0.034 * e[1]), _al(COPPER, 0.4), Vector2(float(e[0]) * 0.1, e[1] * 0.034)])
			FK.quad(s, q[0], q[1], q[2], q[3], Vector3(sx, 0.4, 0.0))
			var under := Vector3(-sx * 0.0045, -0.003, 0.0)   # (its back edge, turned down to the steel)
			FK.quad(s, q[1], q[2], [(q[2][0] as Vector3) + under, q[2][1], q[2][2]], [(q[1][0] as Vector3) + under, q[1][1], q[1][2]], Vector3.FORWARD)
	# copper bands round the canopy and round the foot of the duct
	for e: Array in [[0.744, 0.594, 0.17, 0.182], [0.744, 0.594, 0.041, 0.053]]:
		_flared(s, [[e[0], e[1], z0, e[2], _al(COPPER, 0.6)], [e[0] + 0.0034, e[1] + 0.0034, z0 - 0.0002, e[2] + 0.002, _al(COPPER, 0.6)], [e[0] + 0.0034, e[1] + 0.0034, z0 - 0.0002, e[3] - 0.002, _al(COPPER, 0.6)], [e[0], e[1], z0, e[3], _al(COPPER, 0.6)]], 0.6)
	# the duct: two lengths, a copper collar, a seam
	_flared(s, [[0.3, -0.05, z0, 0.885, SHEET], [0.3, -0.05, z0, 1.215, SHEET, true], [0.304, -0.046, z0, 1.219, SHEET, true], [0.304, -0.046, z0, 1.5, SHEET]], 0.5)
	_flared(s, [[0.303, -0.047, z0, 0.893, _al(COPPER, 0.6)], [0.318, -0.032, z0, 0.897, _al(COPPER, 0.6)], [0.3215, -0.0285, z0, 0.905, _al(COPPER, 0.6)], [0.318, -0.032, z0, 0.913, _al(COPPER, 0.6)], [0.312, -0.038, z0, 0.9155, _al(COPPER, 0.6), true], [0.3115, -0.0385, z0, 0.934, _al(COPPER, 0.6)], [0.3, -0.05, z0, 0.9365, _al(COPPER, 0.6)]], 0.7)
	_flared(s, [[0.304, -0.046, z0, 1.468, SHEET], [0.316, -0.034, z0, 1.472, SHEET], [0.316, -0.034, z0, 1.4995, SHEET]], 0.2)
	FK.grp(s, 0.2)
	FK.quad(s, [Vector3(-0.316, 1.4995, -0.034), SHEET, Vector2(-0.3, 0)], [Vector3(0.316, 1.4995, -0.034), SHEET, Vector2(0.3, 0)], [Vector3(0.316, 1.4995, z0), SHEET, Vector2(0.3, 0.5)], [Vector3(-0.316, 1.4995, z0), SHEET, Vector2(-0.3, 0.5)], Vector3.UP)
	for x: float in [-0.2, 0.0, 0.2]:
		screw(s, Vector3(x, 1.232, -0.046), Vector3.BACK, 0.0065, CHROME, x * 9.0)
	# under it: a tray, three baffle filters with a pull each, two lamps
	var dark := Color(0.5, 0.51, 0.53, 0.0)
	FK.grp(s, 0.2)
	FK.quad(s, [Vector3(-0.735, 0.03, 0.585), dark, Vector2(-0.7, 0)], [Vector3(0.735, 0.03, 0.585), dark, Vector2(0.7, 0)], [Vector3(0.735, 0.03, z0 + 0.001), dark, Vector2(0.7, 1.2)], [Vector3(-0.735, 0.03, z0 + 0.001), dark, Vector2(-0.7, 1.2)], Vector3.DOWN)
	for sx: float in [-1.0, 1.0]:   # (the lip's inner side)
		board(s, Vector3(sx * 0.7345, 0.021, -0.005), Vector3(0.012, 0.022, 1.18), SHEET, 2, 0.002, 0.0)
	board(s, Vector3(0.0, 0.021, 0.5845), Vector3(1.45, 0.022, 0.012), SHEET, 0, 0.002, 0.0)
	board(s, Vector3(0.0, 0.0175, z0 + 0.0065), Vector3(1.46, 0.029, 0.012), SHEET, 0, 0.002, 0.0)
	for i in 3:
		var x := -0.47 + 0.47 * i
		for sx: float in [-1.0, 1.0]:
			board(s, Vector3(x + sx * 0.2175, 0.0205, -0.1), Vector3(0.025, 0.018, 0.92), SHEET, 2, 0.002, 0.0)
		for sz: float in [-1.0, 1.0]:
			board(s, Vector3(x, 0.0205, -0.1 + sz * 0.4475), Vector3(0.409, 0.018, 0.025), SHEET, 0, 0.002, 0.0)
		for j in 10:
			board(s, Vector3(x - 0.185 + 0.0411 * j, 0.0225, -0.1), Vector3(0.026, 0.003, 0.872), SHEET, 2, 0.001, 0.0, Basis(Vector3.BACK, 0.42))
		FK.sweep(s, P.soften([Vector3(x - 0.04, 0.012, 0.35), Vector3(x - 0.04, 0.0025, 0.35), Vector3(x + 0.04, 0.0025, 0.35), Vector3(x + 0.04, 0.012, 0.35)], 0.008, 3), _same(0.003, 10), CHROME, 6)
	for sx: float in [-1.0, 1.0]:
		FK.into(s, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(sx * 0.4, 0.03, 0.47)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.062, 0.0, CHROME], [0.062, 0.01], [0.056, 0.014], [0.048, 0.0135], [0.046, 0.008]], 24))
		FK.into(FK.s(k, "x_wax"), Transform3D(Basis(Vector3.RIGHT, PI), Vector3(sx * 0.4, 0.03, 0.47)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.047, 0.007, Color(1.0, 0.94, 0.78, 1.0)], [0.03, 0.0115], [0.0, 0.013]], 20))
	# on the band: a makers' plate, three buttons and a dial
	board(s, Vector3(0.0, 0.112, 0.596), Vector3(0.24, 0.062, 0.006), _al(COPPER, 0.5), 0, 0.002, 0.0)
	for sx: float in [-1.0, 1.0]:
		screw(s, Vector3(sx * 0.108, 0.112, 0.599), Vector3.BACK, 0.0045, CHROME, 0.5 + sx)
	for i in 3:   # (three lines of raised metal where a name would be)
		board(s, Vector3(0.0, 0.112 + 0.013 * (i - 1), 0.5995), Vector3([0.13, 0.17, 0.09][i], 0.0045, 0.002), COPPER, 0, 0.0008, 0.0)
	for i in 3:
		var c: Color = [Color(0.75, 0.16, 0.1, 0.9), Color(0.93, 0.9, 0.82, 0.9), Color(0.93, 0.9, 0.82, 0.9)][i]
		FK.into(s, Transform3D(_aim(Vector3.BACK), Vector3(0.36 + 0.062 * i, 0.112, 0.594)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0225, 0.0, CHROME], [0.0225, 0.004], [0.0195, 0.006], [0.0165, 0.005]], 18))
		FK.into(FK.s(k, "x_plastic"), Transform3D(_aim(Vector3.BACK), Vector3(0.36 + 0.062 * i, 0.112, 0.594)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.016, 0.002, c], [0.016, 0.0085], [0.0135, 0.0105], [0.0, 0.0112]], 18))
	FK.dial(s, Vector3(0.61, 0.112, 0.594), Vector3.BACK, 0.03, Color(0.13, 0.13, 0.14))


static func _same(r: float, n: int) -> Array:
	var out := []
	for i in n:
		out.append(r)
	return out


# A hob to drop into a worktop: a pressed steel tray with a rolled rim and a dished well under each burner, tinted by the heat;
# an enamel cap, a brass flame ring and a cast grate on each; its dials along the front.
static func _cooktop(k: Dictionary, single: bool) -> void:
	var s := FK.s(k, "x_steel")
	var w := 1.31
	var y := 0.052
	# the rim: under, out, over a round nose and down into the tray
	loft(s, [[w - 0.05, w - 0.05, 0.04, 0.0005, SHEET], [w - 0.012, w - 0.012, 0.055, 0.0005, SHEET], [w - 0.002, w - 0.002, 0.06, 0.006, SHEET], [w, w, 0.061, 0.016, SHEET], [w, w, 0.061, 0.044, SHEET], [w - 0.004, w - 0.004, 0.06, 0.054, SHEET], [w - 0.014, w - 0.014, 0.055, 0.0595, SHEET], [w - 0.03, w - 0.03, 0.048, 0.06, SHEET],
			[w - 0.044, w - 0.044, 0.042, 0.0572, SHEET], [w - 0.056, w - 0.056, 0.036, y - 0.004, SHEET]], Callable(), 1, 6)   # (its foot under the tray: edge to edge they let specks through)
	var rings: Array = [[0.0, -0.08, 0.4]] if single else [[-0.32, -0.34, 0.18], [0.32, -0.34, 0.22], [-0.32, 0.2, 0.22], [0.32, 0.2, 0.18]]
	# the tray itself, cut into cells with a round well in each
	var h := (w - 0.0475) * 0.5
	var zs: Array = [-h, 0.455] if single else [-h, -0.07, 0.455]
	var xs: Array = [-h, h] if single else [-h, 0.0, h]
	var cells := []
	for j in zs.size() - 1:
		for i in xs.size() - 1:
			cells.append(Rect2(xs[i], zs[j], xs[i + 1] - xs[i], zs[j + 1] - zs[j]))
	var seg := 48 if single else 36
	for c in cells.size():
		var b: Array = rings[c]
		var well: float = b[2] + 0.045
		var box: Rect2 = cells[c]
		FK.grp(s, 0.3)
		var mid := Vector2(b[0], b[1])
		var rays := []
		var corners := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
		for i in seg:
			rays.append(TAU * i / seg)
		for e: Vector2 in corners:
			rays.append(fposmod((e - mid).angle(), TAU))
		rays.sort()
		for i in rays.size():
			var q := []
			for e: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 1]]:
				var a: float = rays[e[0] % rays.size()]
				var d := Vector2(cos(a), sin(a))
				var p := mid + d * well
				if e[1] == 1:
					var tx := INF if absf(d.x) < 0.00001 else ((box.end.x if d.x > 0.0 else box.position.x) - mid.x) / d.x
					var tz := INF if absf(d.y) < 0.00001 else ((box.end.y if d.y > 0.0 else box.position.y) - mid.y) / d.y
					p = mid + d * minf(tx, tz)
				# (the tray is a rounded rectangle: its corners pulled in)
				var core := Vector2(clampf(p.x, -h + 0.037, h - 0.037), clampf(p.y, -h + 0.037, h - 0.037))
				if (p - core).length() > 0.037:
					p = core + (p - core).normalized() * 0.037
				q.append([Vector3(p.x, y, p.y), SHEET, p])
			FK.quad(s, q[0], q[1], q[2], q[3], Vector3.UP)
	# the strip in front, for the dials
	FK.grp(s, 0.3)
	var strip := []
	for e: Array in [[-h, 0.455], [-h, h - 0.037], [-h + 0.011, h - 0.011], [-h + 0.037, h], [h - 0.037, h], [h - 0.011, h - 0.011], [h, h - 0.037], [h, 0.455]]:
		strip.append([Vector3(e[0], y, e[1]), SHEET, Vector2(e[0], e[1])])
	for i in range(1, strip.size() - 1):
		FK.tri(s, strip[0], strip[i], strip[i + 1], Vector3.UP)
	for c in rings.size():
		var b: Array = rings[c]
		burner(k, Vector3(b[0], y, b[1]), b[2], 0.3 + 0.19 * c)
	for i in rings.size() + 1:
		var x := lerpf(-0.4, 0.4, float(i) / rings.size())
		FK.into(s, Transform3D(Basis(), Vector3(x, y, 0.55)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.052, -0.0005, SHEET], [0.051, 0.003], [0.047, 0.0045], [0.04, 0.0045]], 24))
		FK.dial(s, Vector3(x, y + 0.004, 0.55), Vector3.UP, 0.038, Color(0.13, 0.13, 0.14))
		var mark := FK.s(k, "x_plastic")   # an enameled dot beside it: red for off
		FK.into(mark, Transform3D(Basis(), Vector3(x, y, 0.487)), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0062, 0.0, Color(0.75, 0.16, 0.1, 0.9)], [0.0055, 0.0012], [0.0, 0.0016]], 10))


# One burner let into a tray at `at`, its grate r across from the middle.
static func burner(k: Dictionary, at: Vector3, r: float, seed := 0.3) -> void:
	var s := FK.s(k, "x_steel")
	var well := r + 0.045
	var straw := Color(0.86, 0.72, 0.5, 0.25)
	var blue := Color(0.5, 0.55, 0.72, 0.35)
	FK.into(s, Transform3D(Basis(), at), func(t: SurfaceTool) -> void:
		FK.turn(t, FK.curve([[well + 0.004, -0.0008, SHEET], [well - 0.0005, 0.0004, SHEET], [well - 0.004, 0.0022, SHEET], [well - 0.012, 0.0022, SHEET], [well - 0.02, -0.004, SHEET], [well - 0.034, -0.011, SHEET], [r * 0.66, -0.0135, SHEET], [r * 0.52, -0.013, straw], [r * 0.44, -0.012, blue], [r * 0.385, -0.0115, blue]], 2), 44, seed)
		# the flame ring: brass, its ports cut round it
		var brass := Color(0.86, 0.66, 0.34, 0.35)
		FK.turn(t, [[r * 0.4, -0.0125, brass], [r * 0.4, -0.004], [r * 0.375, -0.001, null, true], [r * 0.36, 0.0], [r * 0.3, 0.0002]], 44, seed)
		FK.turn(t, [[r * 0.36, 0.0, brass], [r * 0.36, 0.0125]], 80, seed, func(_v: float, a: float) -> float: return 1.0 if cos(a * 20.0) > 0.2 else 0.93)
		FK.turn(t, [[r * 0.3, 0.0124, brass], [r * 0.365, 0.0125], [r * 0.372, 0.014], [r * 0.372, 0.0175], [r * 0.3, 0.0192]], 44, seed))
	FK.into(FK.s(k, "x_enamel"), Transform3D(Basis(), at), func(t: SurfaceTool) -> void:
		var red := Color(0.62, 0.13, 0.09, 1.0)
		FK.turn(t, FK.curve([[r * 0.325, 0.0185, red], [r * 0.34, 0.0215, red], [r * 0.335, 0.0265, red], [r * 0.29, 0.0305, red], [r * 0.2, 0.0318, red], [0.0, 0.0322, red]], 2), 36, seed))
	# the grate: a ring on four feet, six fingers reaching in over the cap
	var ir := FK.s(k, "x_iron")
	var ink := Color(0.17, 0.17, 0.18, 0.75)
	FK.into(ir, Transform3D(Basis(), at), func(t: SurfaceTool) -> void:
		FK.turn(t, FK.curve([[r - 0.011, 0.031, ink], [r - 0.009, 0.0215, ink], [r, 0.019, ink], [r + 0.0095, 0.0215, ink], [r + 0.0105, 0.031, ink], [r + 0.006, 0.0385, _al(ink, 0.45)], [r - 0.006, 0.0385, _al(ink, 0.45)], [r - 0.011, 0.031, ink]], 1), 44, seed))
	for i in 6:
		var b := Basis(Vector3.UP, -TAU * i / 6.0)
		var top := 0.0545   # (what a pot stands on: the old grate's height)
		FK.sweep(ir, [at + b * Vector3(r + 0.002, 0.03, 0.0), at + b * Vector3(r * 0.93, 0.043, 0.0), at + b * Vector3(r * 0.8, top - 0.01, 0.0), at + b * Vector3(r * 0.5, top - 0.01, 0.0), at + b * Vector3(r * 0.27, top - 0.0105, 0.0)],
				[Vector2(0.0095, 0.011), Vector2(0.0092, 0.0105), Vector2(0.0085, 0.01), Vector2(0.0078, 0.0095), Vector2(0.0055, 0.0075)], ink, 8, seed, b * Vector3.BACK)
	for i in 4:
		var b := Basis(Vector3.UP, TAU * (i + 0.5) / 4.0)
		FK.sweep(ir, [at + b * Vector3(r - 0.002, 0.026, 0.0), at + b * Vector3(r + 0.006, 0.012, 0.0), at + b * Vector3(r + 0.012, 0.001, 0.0)], [0.0085, 0.0085, 0.0105], ink, 8, seed)


# ---------------------------------------------------------------- swing doors

# A kitchen's swing door, 1.2 x 2.1 x 0.1: a round porthole you see through, a push bar, a kick plate, the same on both sides.
# steel: painted teal with steel on it; if not, varnished boards and copper.
static func _swing_door(k: Dictionary, steel: bool) -> void:
	var met := SHEET if steel else _al(COPPER, 0.25)
	var shine := CHROME if steel else _al(COPPER, 0.75)
	var s := FK.s(k, "x_steel")
	var body := FK.s(k, "x_lacquer" if steel else "x_stave")
	var col := Color(0.17, 0.57, 0.5) if steel else Color(0.6, 0.35, 0.22)
	var deep := Color(0.13, 0.49, 0.43) if steel else Color(0.5, 0.28, 0.175)
	var pc := Vector2(0.0, 1.52)
	var pr := 0.235
	# stiles and rails, 0.1 thick; between them a panel 0.076 thick
	var sw := 0.15
	for sx: float in [-1.0, 1.0]:
		board(body, Vector3(sx * (0.6 - sw * 0.5), 1.05, 0.0), Vector3(sw, 2.1, 0.092), deep, 1, 0.004, 0.02, Basis(), 0.3 + 0.2 * sx)
	for e: Array in [[2.025, 0.15], [0.94, 0.2], [0.11, 0.22]]:
		board(body, Vector3(0.0, e[0], 0.0), Vector3(1.2 - sw * 2.0, e[1], 0.092), deep, 0, 0.004, 0.02, Basis(), fposmod(float(e[0]) * 0.7, 0.9))
	for sg: float in [-1.0, 1.0]:
		var face := Transform3D(Basis() if sg > 0.0 else Basis(Vector3.UP, PI), Vector3.ZERO)
		# the panel under the bar, tongue and groove; the one over it, flat, with the porthole in it
		for e: Array in [[0.53, 0.62, true], [1.495, 0.91, false]]:
			var lay := face * Transform3D(Basis(), Vector3(0.0, e[0], 0.0))
			var ovolo := [[0.0, 0.0405, 0.3], [0.002, 0.045, 0.3, true], [0.004, 0.045, 0.3], [0.009, 0.043, 0.3], [0.0135, 0.0385, 0.6], [0.0155, 0.034, 0.95, true, 0.9]]
			var left := mitred(body, 1.2 - sw * 2.0, e[1], ovolo, deep, lay, 0.2)
			if e[2]:
				var n := 9
				var bw := left.x / n
				var prof := []
				for i in n:
					var a := -left.x * 0.5 + bw * i
					for g: Array in [[0.0, -0.004, 1.0, true, 0.62], [0.0028, 0.0, 0.75, true, 1.0], [bw - 0.0165, 0.0, 0.85, true, 1.0], [bw - 0.0145, -0.0028, 1.0, true, 0.72], [bw - 0.0125, 0.0002, 0.7, false, 1.0], [bw - 0.0075, 0.0018, 0.45, false, 1.0], [bw - 0.0025, 0.0002, 0.7, false, 1.0]]:
						prof.append([0.034 + float(g[1]), a + float(g[0]), g[2], g[3], g[4]])
				prof.append([0.03, left.x * 0.5, 1.0, true, 0.62])
				run(body, prof, -left.y * 0.5, left.y * 0.5, col, lay * Transform3D(Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK), Vector3.ZERO), false, 0.5)
				continue
			_holed_panel(body, lay, left, Vector2(pc.x, pc.y - float(e[0])), pr, 0.034, col)
		# the porthole's ring, its screws, and the glass
		var ring := face * Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, PI / 56.0), Vector3(pc.x, pc.y, 0.034))   # (turned half a facet: a corner straight up is a seam the see-through check slips through)
		FK.into(s, ring, func(t: SurfaceTool) -> void:
			FK.turn(t, FK.curve([[pr + 0.052, -0.001, shine], [pr + 0.052, 0.005, shine], [pr + 0.046, 0.0085, shine], [pr + 0.03, 0.0095, shine], [pr + 0.012, 0.0125, shine], [pr + 0.002, 0.0165, shine], [pr - 0.008, 0.0165, shine], [pr - 0.014, 0.012, shine], [pr - 0.014, -0.03, shine]], 2), 56, 0.2))
		for i in 8:
			var a := TAU * (i + 0.5) / 8.0
			screw(s, face * Vector3(pc.x + cos(a) * (pr + 0.034), pc.y + sin(a) * (pr + 0.034), 0.0425), face.basis.z, 0.0072, shine, a * 2.3)
		FK.into(FK.s(k, "x_plastic"), ring, func(t: SurfaceTool) -> void: FK.turn(t, [[pr - 0.0135, -0.024, BLACK], [pr - 0.019, -0.0225], [pr - 0.021, -0.028], [pr - 0.021, -0.031]], 48))
		FK.into(FK.s(k, "x_glass"), face * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(pc.x, pc.y, 0.0035)), func(t: SurfaceTool) -> void: FK.disc(t, pr - 0.0205, 0.0, Color(0.74, 0.86, 0.88, 0.05), 40))
		# the kick plate, screwed on all round
		board(s, face * Vector3(0.0, 0.205, 0.0485), Vector3(1.14, 0.35, 0.006), met, 0, 0.0025, 0.0, face.basis)
		for sx: float in [-1.0, 1.0]:
			for i in 3:
				screw(s, face * Vector3(sx * 0.55, 0.05 + 0.155 * i, 0.0515), face.basis.z, 0.0062, shine, i * 1.3 + sx)
		for i in 4:
			for y: float in [0.05, 0.36]:
				screw(s, face * Vector3(-0.33 + 0.22 * i, y, 0.0515), face.basis.z, 0.0062, shine, i * 0.9 + y * 5.0)
		# the push bar: a plate at each end, a bracket, the bar through both
		for sx: float in [-1.0, 1.0]:
			board(s, face * Vector3(sx * 0.5, 1.02, 0.0485), Vector3(0.085, 0.15, 0.006), met, 1, 0.0025, 0.0, face.basis)
			for sy: float in [-1.0, 1.0]:
				screw(s, face * Vector3(sx * 0.5, 1.02 + sy * 0.057, 0.0515), face.basis.z, 0.0062, shine, sy + sx * 2.0)
			FK.into(s, face * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sx * 0.5, 1.02, 0.051)), func(t: SurfaceTool) -> void: FK.turn(t, FK.curve([[0.034, 0.0, shine], [0.034, 0.005, shine], [0.024, 0.01, shine], [0.0165, 0.03, shine], [0.0155, 0.12, shine], [0.02, 0.166, shine]], 2), 18))
			FK.into(s, face * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(sx * 0.5, 1.02, 0.2)), func(t: SurfaceTool) -> void: FK.turn(t, FK.curve([[0.022, -0.03, shine], [0.0285, -0.026, shine], [0.031, 0.0, shine], [0.0285, 0.026, shine], [0.022, 0.03, shine]], 2), 20))
			FK.into(s, face * Transform3D(Basis(Vector3.BACK, -sx * PI * 0.5), Vector3(sx * 0.545, 1.02, 0.2)), func(t: SurfaceTool) -> void: FK.turn(t, FK.curve([[0.0215, -0.02, shine], [0.0265, -0.004, shine], [0.0265, 0.006, shine], [0.018, 0.014, shine], [0.0, 0.017, shine]], 2), 18))
		FK.sweep(s, [face * Vector3(-0.545, 1.02, 0.2), face * Vector3(0.545, 1.02, 0.2)], [0.0215, 0.0215], met, 16)
	# pivots at the hinge side, top and bottom
	for y: float in [0.0, 2.1]:
		board(s, Vector3(-0.53, 0.004 if y == 0.0 else 2.096, 0.0), Vector3(0.12, 0.0085, 0.05), met, 0, 0.002, 0.0)


# A flat panel w x h on z of xf with a round hole of radius r at c, its front only.
static func _holed_panel(st: SurfaceTool, xf: Transform3D, size: Vector2, c: Vector2, r: float, z: float, col: Color) -> void:
	var h := size * 0.5
	var rays := []
	for i in 40:
		rays.append(TAU * i / 40.0)
	for e: Vector2 in [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)]:
		rays.append(fposmod((e - c).angle(), TAU))
	rays.sort()
	FK.grp(st, 0.55)
	for i in rays.size():
		var q := []
		for e: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 1]]:
			var a: float = rays[e[0] % rays.size()]
			var d := Vector2(cos(a), sin(a))
			var p := c + d * r
			if e[1] == 1:
				var tx := INF if absf(d.x) < 0.00001 else ((h.x if d.x > 0.0 else -h.x) - c.x) / d.x
				var ty := INF if absf(d.y) < 0.00001 else ((h.y if d.y > 0.0 else -h.y) - c.y) / d.y
				p = c + d * minf(tx, ty)
			q.append([xf * Vector3(p.x, p.y, z), _al(col, 1.0), Vector2(p.y, p.x)])
		FK.quad(st, q[0], q[1], q[2], q[3], xf.basis.z)


# ---------------------------------------------------------------- walls and pillars

# The room itself. A wall is laid by the dozen, so one mesh and at most 110 triangles: big flat faces, and x_room draws tiles,
# grout and plaster on them from the UVs (along the wall, height), so the bond runs on from one wall into the next.
const WT := 0.1875       # half a wall's thickness
const BACK := -0.9       # where wall_decorated's wall stands
const TEAL := Color(0.17, 0.62, 0.55)
const DEEP := Color(0.1, 0.38, 0.35, 0.75)
const LIME := Color(0.95, 0.9, 0.79, 0.88)

# The skirting and the dado rail, [[z proud of the wall, y], ...] bottom to top.
const SKIRTING := [[0.015, 0.0], [0.015, 0.094], [0.0125, 0.107], [0.004, 0.119], [-0.004, 0.121]]
const RAIL := [[-0.004, 1.193], [0.007, 1.195], [0.0135, 1.201], [0.015, 1.212], [0.0135, 1.227], [0.007, 1.238], [-0.004, 1.246]]


# A length of moulding along a wall from x0 to x1 on side sg. (Its color changes at the dado: the shader reads it.)
static func _trim(st: SurfaceTool, prof: Array, x0: float, x1: float, sg: float, z0: float, seed: float) -> void:
	FK.grp(st, seed)
	for i in prof.size() - 1:
		var q := []
		for e: Array in [[i, x0], [i, x1], [i + 1, x1], [i + 1, x0]]:
			var p: Array = prof[e[0]]
			q.append([Vector3(e[1], p[1], z0 + sg * (WT + float(p[0]))), DEEP, Vector2(e[1], p[1])])
		FK.quad(st, q[0], q[1], q[2], q[3], Vector3(0.0, float(prof[i][0]) - prof[i + 1][0], sg * (float(prof[i + 1][1]) - prof[i][1])))
	for x: float in [x0, x1]:   # its ends
		FK.grp(st, seed)
		var out := Vector3.LEFT if x == x0 else Vector3.RIGHT
		for i in range(1, prof.size() - 1):
			var q := []
			for j: int in [0, i, i + 1]:
				q.append([Vector3(x, prof[j][1], z0 + sg * (WT + maxf(prof[j][0], 0.0))), DEEP, Vector2(x, prof[j][1])])   # (no further in than the wall's face: its end is in this plane)
			FK.tri(st, q[0], q[1], q[2], out)


# A wall `width` wide and 3 high about z0, with an opening from hole.position to hole.end (x, y), if it has one.
static func _wall_slab(st: SurfaceTool, width: float, z0 := 0.0, hole := Rect2()) -> void:
	var h := width * 0.5
	var holed := hole.size != Vector2.ZERO
	# below and above the dado are faces of their own: tiles teal, plaster cream (the alpha tells the shader, not the height: at the
	# edge of a face it is asked about points a little way outside it)
	var xs := [-h, h] if not holed else [-h, hole.position.x, hole.end.x, h]
	var ys := [0.0, 1.2, 3.0] if not holed else [0.0, 1.2, hole.end.y, 3.0]
	if holed and hole.position.y > 0.01:
		ys = [0.0, hole.position.y, 1.2, hole.end.y, 3.0]
	for sg: float in [-1.0, 1.0]:
		for part in 2:
			FK.grp(st)
			for i in xs.size() - 1:
				for j in ys.size() - 1:
					if (float(ys[j]) > 1.19) != (part == 1):
						continue
					if holed and i == 1 and float(ys[j]) > hole.position.y - 0.001 and float(ys[j + 1]) < hole.end.y + 0.001:
						continue
					var q := []
					for e: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
						q.append([Vector3(xs[e[0]], ys[e[1]], z0 + sg * WT), LIME if part == 1 else TEAL, Vector2(xs[e[0]], ys[e[1]])])
					FK.quad(st, q[0], q[1], q[2], q[3], Vector3(0.0, 0.0, sg))
	# its ends, its top and bottom, the sides of the opening
	var flat := func(x: float, y0: float, y1: float, out: Vector3) -> void:
		for part in 2:
			var a := maxf(y0, 1.2) if part == 1 else y0
			var b := y1 if part == 1 else minf(y1, 1.2)
			if b - a < 0.001:
				continue
			FK.grp(st)
			var q := []
			for e: Array in [[-WT, a], [WT, a], [WT, b], [-WT, b]]:
				q.append([Vector3(x, e[1], z0 + e[0]), LIME if part == 1 else TEAL, Vector2(x + e[0], e[1])])
			FK.quad(st, q[0], q[1], q[2], q[3], out)
	flat.call(-h, 0.0, 3.0, Vector3.LEFT)
	flat.call(h, 0.0, 3.0, Vector3.RIGHT)
	var level := func(x0: float, x1: float, y: float, out: Vector3) -> void:
		FK.grp(st)
		var q := []
		for e: Array in [[x0, -WT], [x1, -WT], [x1, WT], [x0, WT]]:
			q.append([Vector3(e[0], y, z0 + e[1]), LIME, Vector2(e[0], 2.0 + e[1])])
		FK.quad(st, q[0], q[1], q[2], q[3], out)
	level.call(-h, h, 3.0, Vector3.UP)
	if holed:
		flat.call(hole.position.x, hole.position.y, hole.end.y, Vector3.RIGHT)
		flat.call(hole.end.x, hole.position.y, hole.end.y, Vector3.LEFT)
		level.call(hole.position.x, hole.end.x, hole.end.y, Vector3.DOWN)
	if not holed or hole.position.y > 0.01:
		level.call(-h, h, 0.0, Vector3.DOWN)
		if holed:
			level.call(hole.position.x, hole.end.x, hole.position.y, Vector3.UP)
	else:
		level.call(-h, hole.position.x, 0.0, Vector3.DOWN)
		level.call(hole.end.x, h, 0.0, Vector3.DOWN)
	for sg: float in [-1.0, 1.0]:
		var door := holed and hole.position.y < 0.01
		if door:
			_trim(st, SKIRTING, -h, hole.position.x - 0.05, sg, z0, 0.2)
			_trim(st, SKIRTING, hole.end.x + 0.05, h, sg, z0, 0.2)
		else:
			_trim(st, SKIRTING, -h, h, sg, z0, 0.2)
		if holed:
			_trim(st, RAIL, -h, hole.position.x - 0.05, sg, z0, 0.6)
			_trim(st, RAIL, hole.end.x + 0.05, h, sg, z0, 0.6)
		else:
			_trim(st, RAIL, -h, h, sg, z0, 0.6)


# The lining of an opening: one moulding from the wall's front, round into the opening, out to its back, mitred at the corners.
# The clear opening is 0.15 smaller all round (no sill to a doorway), as it always was.
static func _lining(k: Dictionary, hole: Rect2) -> void:
	var st := FK.s(k, "x_lacquer")
	var col := Color(0.8, 0.83, 0.83)
	var half := [[-0.056, 0.183, 1.0], [-0.056, 0.2, 0.3], [-0.0535, 0.203, 0.2], [-0.03, 0.203, 1.0], [-0.0275, 0.2035, 0.3], [-0.024, 0.2055, 0.2], [-0.012, 0.2055, 0.3], [-0.006, 0.202, 0.3], [0.0, 0.189, 0.8], [0.0025, 0.187, 0.4], [0.004, 0.184, 0.4], [0.004, 0.13, 1.0, true],
			[0.012, 0.127, 0.9, true], [0.02, 0.124, 0.4], [0.03, 0.121, 1.0], [0.1385, 0.12, 1.0], [0.1465, 0.1185, 0.15], [0.15, 0.114, 0.15], [0.15, 0.1, 1.0, true]]
	var prof := half.duplicate()
	for i in range(half.size() - 1, -1, -1):
		var e: Array = [half[i][0], -float(half[i][1]), half[i][2]]
		if i < half.size() - 1 and half[i + 1].size() > 3:
			e.append(true)
		prof.append(e)
	var door := hole.position.y < 0.01
	for side in (3 if door else 4):   # left, top, right, sill
		FK.grp(st, 0.17 + 0.2 * side)
		var along := 0.0
		for i in prof.size() - 1:
			if prof[i].size() > 3:
				FK.grp(st, 0.17 + 0.2 * side)
			var q := []
			var d := Vector2(prof[i + 1][0] - prof[i][0], prof[i + 1][1] - prof[i][1])
			for e: Array in [[i, 0], [i, 1], [i + 1, 1], [i + 1, 0]]:
				var n: float = prof[e[0]][0]
				var lo := 0.0 if door else hole.position.y + n
				var c := [Vector2(hole.position.x + n, lo), Vector2(hole.position.x + n, hole.end.y - n), Vector2(hole.end.x - n, hole.end.y - n), Vector2(hole.end.x - n, lo)]
				var p: Vector2 = c[(side + e[1]) % 4]
				q.append([Vector3(p.x, p.y, prof[e[0]][1]), _al(col, prof[e[0]][2]), Vector2(p.y if side % 2 == 0 else p.x, along if e[0] == i else along + d.length())])
			var into: Vector3 = [Vector3.RIGHT, Vector3.DOWN, Vector3.LEFT, Vector3.UP][side]
			FK.quad(st, q[0], q[1], q[2], q[3], into * -d.y + Vector3.BACK * d.x)
			along += d.length()


static func _wall(k: Dictionary, name: String) -> void:
	var st := FK.s(k, "x_room")
	match name:
		"wall": _wall_slab(st, 3.0)
		"wall_decorated": _wall_slab(st, 3.0, BACK)
		"wall_half": _wall_slab(st, 1.5)
		"wall_doorway":
			var hole := Rect2(-0.75, 0.0, 1.5, 2.25)
			_wall_slab(st, 3.0, 0.0, hole)
			_lining(k, hole)
		"wall_window_open", "wall_window_closed":
			var hole := Rect2(-0.75, 0.75, 1.5, 1.5)
			_wall_slab(st, 3.0, 0.0, hole)
			_lining(k, hole)
			if name.ends_with("_closed"):
				_sash(k)
		"wall_orderwindow", "wall_orderwindow_decorated":
			var hole := Rect2(-1.1, 0.75, 2.2, 1.5)
			_wall_slab(st, 3.0, 0.0, hole)
			_lining(k, hole)
			# the ledge through it, its corners rounded, its top at 0.96
			var ring := []
			for q in 4:
				var c := Vector2(1.08 - 0.05, 0.34 - 0.05) * Vector2(1.0 if q == 0 or q == 3 else -1.0, 1.0 if q < 2 else -1.0)
				for i in 5:
					var a := PI * 0.5 * (q + i / 4.0)
					ring.append(c + Vector2(cos(a), sin(a)) * 0.05)
			block_shape(k, ring, ring + [ring[0]], 0.9012, 0.96, 0.032)
			var wd := FK.s(k, "x_stave")
			for x: float in [-0.7, 0.7]:   # a bracket under it each side of the wall
				for sg: float in [-1.0, 1.0]:
					var pts := []
					for e: Array in [[0.0, 0.0], [0.108, 0.0], [0.106, -0.018], [0.085, -0.03], [0.05, -0.052], [0.03, -0.09], [0.026, -0.12], [0.0, -0.13]]:
						pts.append(Vector2(e[0], e[1]))
					FW.plate_cut(wd, pts, 0.017, Transform3D(Basis(Vector3.BACK * sg, Vector3.UP, Vector3.RIGHT * -sg), Vector3(x, 0.9008, sg * 0.2)), _al(MAPLE[1], 1.0), _al(MAPLE[3], 0.7), 0.3)
			if name.ends_with("_decorated"):
				FK.place(k, Transform3D(Basis(), Vector3(-0.7, 0.96, 0.2)), func(kk: Dictionary) -> void: FW.squeeze_bottle(kk, "ketchup"))
				FK.place(k, Transform3D(Basis(), Vector3(-0.52, 0.96, 0.24)), func(kk: Dictionary) -> void: FW.squeeze_bottle(kk, "mustard"))
				FK.place(k, Transform3D(Basis(Vector3.UP, -0.3), Vector3(0.62, 0.96, 0.2)), func(kk: Dictionary) -> void: FW.menu(kk))
				_bell(k, Vector3(0.1, 0.96, 0.22))


# Two sashes in a window 1.2 x 1.2 (its middle at 1.5): a frame, a cross of glazing bars, one pane you see through.
static func _sash(k: Dictionary) -> void:
	var st := FK.s(k, "x_lacquer")
	var col := Color(0.86, 0.88, 0.87)
	var mid := Vector3(0.0, 1.5, 0.0)
	for sg: float in [-1.0, 1.0]:
		board(st, mid + Vector3(sg * 0.581, 0.0, 0.0), Vector3(0.036, 1.198, 0.058), col, 1, 0.003, 0.01)
		board(st, mid + Vector3(0.0, sg * 0.581, 0.0), Vector3(1.126, 0.036, 0.058), col, 0, 0.003, 0.01)
		var lay := Transform3D(Basis() if sg > 0.0 else Basis(Vector3.UP, PI), mid)
		# a bar each way, moulded: a flat with a bevel each side
		var bar := [[0.004, -0.021, 1.0], [0.012, -0.0205, 0.6], [0.0225, -0.0085, 0.8, true], [0.025, -0.0065, 0.2], [0.0255, 0.0, 1.0], [0.025, 0.0065, 0.2], [0.0225, 0.0085, 0.8], [0.012, 0.0205, 0.6, true], [0.004, 0.021, 1.0]]
		run(st, bar, -0.563, 0.563, col, lay, false, 0.3)
		var up := bar.duplicate(true)
		for e: Array in up:
			e[0] = float(e[0]) - 0.0004
		run(st, up, -0.563, 0.563, col, lay * Transform3D(Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK), Vector3.ZERO), false, 0.6)
		var gl := FK.s(k, "x_glass")
		FK.card(gl, lay * Vector3(0.0, 0.0, 0.0035), Vector2(1.13, 1.13), "", lay.basis, Color(0.74, 0.86, 0.88, 0.05))
	# a catch on the middle bar
	var cu := FK.s(k, "x_steel")
	board(cu, mid + Vector3(0.0, -0.545, 0.034), Vector3(0.05, 0.02, 0.012), _al(COPPER, 0.6), 0, 0.002, 0.0)
	FK.sweep(cu, [mid + Vector3(0.0, -0.545, 0.04), mid + Vector3(0.0, -0.543, 0.052), mid + Vector3(0.035, -0.528, 0.055)], [0.006, 0.0055, 0.0065], _al(COPPER, 0.8), 8)


# A counter bell.
static func _bell(k: Dictionary, at: Vector3) -> void:
	FK.into(FK.s(k, "x_plastic"), Transform3D(Basis(), at), func(t: SurfaceTool) -> void: FK.turn(t, FK.curve([[0.0, 0.0005, BLACK], [0.094, 0.0005], [0.1, 0.005], [0.1, 0.014], [0.092, 0.02], [0.08, 0.022], [0.0, 0.0225]], 2), 32))
	FK.into(FK.s(k, "x_steel"), Transform3D(Basis(), at), func(t: SurfaceTool) -> void:
		FK.turn(t, FK.curve([[0.0865, 0.026, CHROME], [0.0885, 0.0275, CHROME], [0.088, 0.032, CHROME], [0.0835, 0.052, CHROME], [0.07, 0.08, CHROME], [0.045, 0.1, CHROME], [0.014, 0.108, CHROME], [0.0, 0.109, CHROME]], 3), 32)
		FK.turn(t, FK.curve([[0.013, 0.106, _al(COPPER, 0.8)], [0.014, 0.111], [0.008, 0.114], [0.007, 0.121], [0.0135, 0.1255], [0.015, 0.131], [0.0115, 0.138], [0.0, 0.14]], 2), 16))


# A pillar w across, square: the wall's tiles, trims and plaster, its own cap and a bead down each corner.
static func _pillar(k: Dictionary, w: float) -> void:
	var st := FK.s(k, "x_room")
	var h := w * 0.5
	var c := 0.007
	var u := 0.375 if w < 0.6 else 0.75   # (as wide as a face counts for: whole tiles, so the bond closes round it)
	var stack := [[0.015, 0.0, DEEP], [0.015, 0.094, DEEP], [0.0125, 0.107, DEEP], [0.004, 0.119, DEEP], [0.0, 0.121, DEEP], [0.0, 0.121, TEAL, true], [0.0, 1.195, TEAL], [0.0, 1.195, DEEP, true], [0.007, 1.196, DEEP], [0.0135, 1.201, DEEP], [0.015, 1.212, DEEP], [0.0135, 1.227, DEEP],
			[0.007, 1.238, DEEP], [0.0, 1.244, DEEP], [0.0, 1.244, LIME, true], [0.0, 2.93, LIME, true], [0.009, 2.933, LIME, true], [0.011, 2.944, LIME], [0.009, 2.955, LIME], [0.001, 2.96, LIME, true], [0.003, 2.982, LIME], [0.0085, 2.996, LIME], [0.0165, 3.0, LIME, true], [0.0165, 3.07, LIME], [0.012, 3.075, LIME, true], [-h, 3.075, LIME, true]]
	for side in 4:
		var b := Basis(Vector3.UP, PI * 0.5 * side)
		for corner in 2:   # (the face, then the narrow bead at its right-hand corner)
			FK.grp(st, 0.1 * side)
			for i in stack.size() - 1:
				if stack[i].size() > 3:
					FK.grp(st, 0.1 * side)
				if stack[i][1] == stack[i + 1][1] and stack[i][0] == stack[i + 1][0]:
					continue
				var q := []
				for e: Array in [[i, 0], [i, 1], [i + 1, 1], [i + 1, 0]]:
					var g: Array = stack[e[0]]
					var o := h + float(g[0])
					var cc := minf(c, o)
					var p := Vector3(-(o - cc) if e[1] == 0 else o - cc, g[1], o)
					var uu := (-0.5 if e[1] == 0 else 0.5) * u + u * side
					if corner == 1:
						p = Vector3(o - cc, g[1], o) if e[1] == 0 else Vector3(o, g[1], o - cc)
						uu = 0.5 * u + u * side
					var col: Color = stack[i][2]
					q.append([b * p, col, Vector2(uu, g[1])])
				var d := Vector2(float(stack[i + 1][0]) - stack[i][0], float(stack[i + 1][1]) - stack[i][1])
				var out := Vector3(0.0, -d.x, d.y) if corner == 0 else Vector3(d.y, -d.x * 1.4, d.y)
				FK.quad(st, q[0], q[1], q[2], q[3], b * out)
	FK.grp(st)
	FK.quad(st, [Vector3(-h, 0.0, -h), LIME, Vector2(0, 2)], [Vector3(h, 0.0, -h), LIME, Vector2(1, 2)], [Vector3(h, 0.0, h), LIME, Vector2(1, 3)], [Vector3(-h, 0.0, h), LIME, Vector2(0, 3)], Vector3.DOWN)


# ---------------------------------------------------------------- the crate's lid, the towel rail, the paper shelf

const CRATE := Color(0.74, 0.54, 0.33)

# Six sawn boards on two battens, nailed: the boards not quite alike, their ends not quite level.
# (The battens are let 3 mm into the boards. They used to stop half a millimeter short, 15 mm in the lid before this one: at life size
# nobody saw it, but a lid resized to 6 or 10 times came apart. Dec 23, tests/test_resized.gd)
static func _crate_lid(k: Dictionary) -> void:
	var st := FK.s(k, "x_stave")
	var nail := FK.s(k, "x_iron")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var n := 6
	var bw := 1.5 / n
	for i in n:
		var c := CRATE.lerp(MAPLE[rng.randi() % 5], 0.35 * rng.randf()) * rng.randf_range(0.88, 1.06)
		var x := -0.75 + bw * (i + 0.5)
		var len := 1.5 - (0.0 if i == 0 or i == 3 else rng.randf_range(0.0, 0.022))
		board(st, Vector3(x, 0.1275 + rng.randf_range(-0.0015, 0.0), rng.randf_range(-0.5, 0.5) * (1.5 - len)), Vector3(bw - (0.006 if i % 2 == 0 else 0.0075), 0.045, len), c, 2, 0.0045, 0.022, Basis(), rng.randf() * 0.98)
		for z: float in [-0.5, 0.5]:
			for sx: float in [-1.0, 1.0]:
				var at := Vector3(x + sx * bw * 0.27 + rng.randf_range(-0.008, 0.008), 0.149, z + rng.randf_range(-0.014, 0.014))
				FK.into(nail, Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12)), at), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0115, -0.003, Color(0.25, 0.24, 0.23, 0.6)], [0.0108, 0.0016], [0.007, 0.0028], [0.0, 0.0031]], 9))
	for z: float in [-0.5, 0.5]:
		board(st, Vector3(0.0, 0.05425, z), Vector3(1.4, 0.1075, 0.11), CRATE.darkened(0.12), 0, 0.005, 0.02, Basis(), 0.4 + z * 0.3)


# A rail on two turned brackets, a tea towel over it.
static func _towel_rail(k: Dictionary) -> void:
	var s := FK.s(k, "x_steel")
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.55
		FK.into(s, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.4, -0.174)), func(t: SurfaceTool) -> void:
			FK.turn(t, FK.curve([[0.0, 0.0005, CHROME, false, true], [0.049, 0.0005, null, false, true], [0.05, 0.007], [0.044, 0.0115], [0.03, 0.014, null, false, true], [0.026, 0.02], [0.0165, 0.034], [0.0125, 0.09], [0.0125, 0.21], [0.016, 0.252], [0.022, 0.268, null, false, true], [0.0, 0.27]], 2), 26))
		for i in 3:
			var a := TAU * i / 3.0 + 0.5
			screw(s, Vector3(x + cos(a) * 0.0375, 0.4 + sin(a) * 0.0375, -0.1615), Vector3.BACK, 0.0052, CHROME, a)
		FK.into(s, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, 0.4, 0.12)), func(t: SurfaceTool) -> void:
			FK.turn(t, FK.curve([[0.0155, -0.026, CHROME], [0.022, -0.0225], [0.0265, 0.0], [0.022, 0.0225], [0.0155, 0.026]], 3), 20))
		FK.into(s, Transform3D(Basis(Vector3.BACK, -sx * PI * 0.5), Vector3(sx * 0.58, 0.4, 0.12)), func(t: SurfaceTool) -> void:
			FK.turn(t, FK.curve([[0.0142, -0.004, _al(COPPER, 0.8)], [0.019, 0.0], [0.0205, 0.006], [0.0165, 0.0155], [0.0, 0.0205]], 2), 16))
	FK.sweep(s, [Vector3(-0.585, 0.4, 0.12), Vector3(0.0, 0.4, 0.12), Vector3(0.585, 0.4, 0.12)], [0.014, 0.014, 0.014], CHROME, 14)
	var over := []
	for i in 9:   # up the back, over, down the front
		over.append(Vector2(0.103 - 0.0006 * (8 - i), 0.4 - 0.029 * (8 - i)))
	for i in 7:
		var a := PI * (1.0 - (i + 1) / 8.0)
		over.append(Vector2(0.12 + cos(a) * 0.017, 0.4 + sin(a) * 0.017))
	for i in 11:
		over.append(Vector2(0.137 + 0.0005 * i, 0.4 - 0.036 * i))
	cloth(k, Transform3D(Basis(), Vector3(0.18, 0.0, 0.0)), 0.36, over, 0.39)


# A shelf on two sawn brackets, a roll of kitchen paper on a rod under it.
static func _paper_shelf(k: Dictionary, full: bool) -> void:
	var st := FK.s(k, "x_stave")
	# the board: a moulded front edge, returned plain at the ends
	var wood: Color = NUT[2]
	board(st, Vector3(0.0, 0.775, -0.0125), Vector3(1.5, 0.05, 0.395), wood, 0, 0.004, 0.018, Basis(), 0.62)
	run(st, [[0.184, 0.752, 1.0], [0.19, 0.752, 0.3], [0.194, 0.7545, 0.2], [0.1945, 0.762, 0.7], [0.1985, 0.766, 0.8], [0.206, 0.7685, 0.4], [0.2095, 0.773, 0.1], [0.21, 0.781, 0.3], [0.2085, 0.791, 0.1], [0.203, 0.7975, 0.1], [0.194, 0.7994, 0.5], [0.184, 0.7994, 1.0], [0.184, 0.752, 1.0, true]], -0.7495, 0.7495, wood, Transform3D(), true, 0.62)
	for sx: float in [-1.0, 1.0]:
		# a sawn bracket: a scroll cut from one thick board
		var pts := []
		for e: Array in [[-0.206, 0.7495], [0.15, 0.7495], [0.158, 0.738], [0.15, 0.722], [0.128, 0.716], [0.105, 0.72], [0.07, 0.712], [0.03, 0.69], [-0.01, 0.655], [-0.045, 0.61], [-0.075, 0.565], [-0.1, 0.535], [-0.108, 0.512], [-0.098, 0.492], [-0.104, 0.472], [-0.125, 0.46], [-0.15, 0.462], [-0.168, 0.448], [-0.206, 0.445]]:
			pts.append(Vector2(e[0], e[1]))
		FW.plate_cut(st, pts, 0.02, Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(sx * 0.66, 0.0, 0.0)), _al((NUT[0] as Color).lightened(0.05), 1.0), _al(NUT[1], 0.75), 0.35 + 0.2 * sx)
		board(st, Vector3(sx * 0.66, 0.6, -0.2), Vector3(0.075, 0.33, 0.016), NUT[1], 1, 0.003, 0.012)
		for y: float in [0.47, 0.73]:
			screw(FK.s(k, "x_steel"), Vector3(sx * 0.66 + 0.028, y, -0.192), Vector3.BACK, 0.0055, COPPER, y * 7.0)
			screw(FK.s(k, "x_steel"), Vector3(sx * 0.66 - 0.028, y, -0.192), Vector3.BACK, 0.0055, COPPER, y * 5.0)
	# the rod, hung from the shelf by two straps
	var s := FK.s(k, "x_steel")
	for sx: float in [-1.0, 1.0]:
		board(s, Vector3(sx * 0.55, 0.632, 0.05), Vector3(0.006, 0.236, 0.026), CHROME, 1, 0.0015, 0.0)
		board(s, Vector3(sx * 0.565, 0.7475, 0.05), Vector3(0.05, 0.0045, 0.026), CHROME, 0, 0.0015, 0.0)
		FK.into(s, Transform3D(Basis(Vector3.BACK, -sx * PI * 0.5), Vector3(sx * 0.55, 0.52, 0.05)), func(t: SurfaceTool) -> void: FK.turn(t, FK.curve([[0.0, -0.012, CHROME, false, true], [0.022, -0.012, null, false, true], [0.024, 0.0], [0.022, 0.012, null, false, true], [0.0142, 0.013, null, false, true], [0.0142, 0.04], [0.02, 0.043], [0.0215, 0.05], [0.017, 0.058], [0.0, 0.061]], 2), 18))
	FK.sweep(s, [Vector3(-0.56, 0.52, 0.05), Vector3(0.56, 0.52, 0.05)], [0.0135, 0.0135], CHROME, 12)
	paper_roll(k, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.34, 0.52, 0.05)), 0.14, 0.68)
	var pap := Color(0.97, 0.96, 0.93, 0.1)
	for side: bool in [true, false]:   # the loose end, hanging down the front
		FK.sheet(FK.s(k, "x_room"), 14, 8, func(i: int, j: int) -> Array:
			var t := i / 14.0
			var a := PI * 0.5 * (1.0 - minf(t * 3.0, 1.0))
			var down := maxf(t * 1.5 - 0.5, 0.0)
			var fx := j / 8.0
			var rr := 0.1425 if i > 0 else 0.135   # (it comes out of the roll)
			var tear := 0.0035 * sin(fx * 71.0) * float(i == 14)
			var p := Vector2(0.52 + sin(a) * rr, 0.05 + cos(a) * rr) + Vector2(-0.235 * down + tear, 0.016 * sin(down * 2.6) + 0.007 * sin(fx * 9.0 + 1.0) * down)
			if not side and i % 14 != 0 and j % 8 != 0:
				p -= Vector2(sin(a), cos(a)) * 0.0015
			return [Vector3((fx - 0.5) * 0.676, p.x, p.y), pap if side else _al(pap.darkened(0.1), 0.1), Vector2(t * 0.42, fx * 0.68)], side)
	if full:
		FK.place(k, Transform3D(Basis(), Vector3(-0.52, 0.8, 0.0)), func(kk: Dictionary) -> void: FW.jar(kk, "B", 0.19, 0.49))
		FK.place(k, Transform3D(Basis(), Vector3(-0.08, 0.8, 0.0)), func(kk: Dictionary) -> void: FW.jar(kk, "C", 0.19, 0.41))
		FK.place(k, Transform3D(Basis(), Vector3(0.45, 0.8, 0.0)), func(kk: Dictionary) -> void: FW.jar(kk, "A", 0.19, 0.49))
