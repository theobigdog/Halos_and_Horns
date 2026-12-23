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
# Substances of its own, in fine_shaders.gd (modes 55 to 59); fine_kit.gd doesn't know their names, so _mats() puts them in its cache:
#   x_stave    boards, the grain along UV.x (metres); u over 50 a sawn end; UV2.y (the seed) over 1 a worktop, cut on and stood on
#   x_lacquer  painted joinery, worn through at the edges
#   x_glaze    glazed tiles
#   x_vinyl    leathercloth over padding (alpha 0 in a seam)
# In all of them COLOR's alpha is 1 on a face and falls to 0 at its edges: that is where the wear goes.
extends RefCounted

const P = preload("res://scripts/kitchen_parts.gd")
const FK = preload("res://scripts/fine_kit.gd")

const MODES := {"x_stave": 55, "x_lacquer": 56, "x_glaze": 57, "x_vinyl": 59}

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


static func _mats() -> void:
	if FK._mats.has("x_stave"):
		return
	var solid: Shader = (FK.material("x_tomato") as ShaderMaterial).shader
	for b: String in MODES:
		var m := ShaderMaterial.new()
		m.shader = solid
		m.set_shader_parameter("mode", MODES[b])
		FK._mats[b] = m


static func build(root: Node3D, id: String) -> void:
	_mats()
	var kitchen: GDScript = load("res://scripts/refined_kitchen.gd")
	kitchen._make(root, id, func(k: Dictionary) -> void:
		var name := id.get_slice("/", 1)
		if name.begins_with("kitchencabinet"):
			_wall_cabinet(k, name)
		elif name.begins_with("kitchencounter"):
			_counter(k, name)
		elif name == "chair_A":
			_diner_chair(k))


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
				FK.quad(st, pt.call(-hi, -hj, 1.0), pt.call(hi, -hj, 1.0), pt.call(hi, hj, 1.0), pt.call(-hi, hj, 1.0), bas * out)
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


# Rounded rectangles one over another, joined: rings [[w, d, corner radius, y, colour, new group?], ...], traced as a lathe's
# profile is (up the outside, then in over the top). warp(p) bends the whole thing. caps: 1 closes the first ring, 2 the last.
static func loft(st: SurfaceTool, rings: Array, warp := Callable(), caps := 0, per := 6, seed := 0.0) -> void:
	var go := func(p: Vector3) -> Vector3: return warp.call(p) if warp.is_valid() else p
	var outline := []
	for r: Array in rings:
		outline.append(P.round_rect(r[0], r[1], r[2], per))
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
static func cord(st: SurfaceTool, w: float, d: float, r: float, y: float, pr: float, col: Color, warp := Callable(), seed := 0.0) -> void:
	var rings := []
	for j in 7:
		var a := -PI * 0.5 + TAU * j / 6.0
		var o := cos(a) * pr
		rings.append([w + o * 2.0, d + o * 2.0, r + o, y + sin(a) * pr, col])
	loft(st, rings, warp, 0, 6, seed)


# The padded top of a cushion w x d with corners of radius r. top(x, z, in) -> [height, alpha, colour], `in` the distance from
# the edge. edge: the distances in at which there is a row of corners (0 first, all under r); xs, zs: those between, -1 to 1.
static func pad(st: SurfaceTool, w: float, d: float, r: float, edge: Array, xs: Array, zs: Array, top: Callable, warp := Callable(), seed := 0.0) -> void:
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
			FK.quad(st, g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], out)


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
		FK.turn(t, [[r * 0.98, -0.001, col], [r, r * 0.1], [r * 0.9, r * 0.17], [r * 0.6, r * 0.2]], 18)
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
	cupboard(k, Transform3D(), 1.5, h, CREAM)


# A cupboard w wide and h tall on y = 0, 0.74 deep about z = 0 (its cornice and knobs a little more): a face frame, two doors
# let into it on copper hinges, a cornice over them and a bead under.
static func cupboard(k: Dictionary, xf: Transform3D, w: float, h: float, col: Color) -> void:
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
				[zf + 0.036, c + 0.0875, 0.1], [zf + 0.031, c + 0.091, 0.2], [zf + 0.02, c + 0.092, 1.0], [zf - 0.06, c + 0.092, 1.0, true]], -hw, hw, col, Transform3D(), true, 0.37)
		# a bead along the bottom
		run(st, [[zf - 0.004, 0.0, 1.0], [zf + 0.004, 0.0, 0.5], [zf + 0.0095, 0.003, 0.2], [zf + 0.0115, 0.009, 0.15], [zf + 0.0095, 0.015, 0.2], [zf + 0.004, 0.018, 0.8], [zf - 0.004, 0.0185, 1.0]], -hw, hw, col, Transform3D(), true, 0.61)
		var gap := 0.0035
		var dw := (w - fx * 2.0 - gap * 3.0) * 0.5
		var dh := y1 - y0 - gap * 2.0
		for sx: float in [-1.0, 1.0]:
			var mid := Vector3(sx * (dw + gap) * 0.5, (y0 + y1) * 0.5, zf - 0.0225)
			front(kk, Transform3D(Basis(), mid), dw, dh, col, "bead", 0.024, 0.078, 0.35 + 0.2 * sx)
			knob(cu, Vector3(sx * (gap * 0.5 + 0.039), y0 + gap + dh * (0.4 if h > 1.0 else 0.3), zf + 0.0015), Vector3.BACK, 0.021, COPPER)
			for e: float in [0.14, 0.86]:
				hinge(cu, Vector3(sx * (dw + gap * 1.5), y0 + gap + dh * e, zf + 0.0035), 0.075, COPPER))


# ---------------------------------------------------------------- counters

static func _counter(k: Dictionary, name: String) -> void:
	base_unit(k, 0.65, "drawers" if "straight_A" in name or name.ends_with("straight_decorated") else "doors")
	block_top(k, Rect2(-0.75, -0.765, 1.5, 1.53), 0.7, 0.75)
	if "backsplash" in name or "decorated" in name:
		splash(k, Transform3D(Basis(), Vector3(0.0, 0.75, -0.715)), 1.5, 10)


# A base unit 1.5 wide, 0.09 to 0.7 high over its toe kick, its back at z = -0.73, the face of its carcass at zc.
static func base_unit(k: Dictionary, zc: float, fronts: String) -> void:
	var st := FK.s(k, "x_lacquer")
	var col := PALE
	var zb := -0.73
	var zf := zc + 0.028
	board(st, Vector3(0.0, 0.046, (zb + 0.02 + zc - 0.06) * 0.5), Vector3(1.46, 0.092, zc - 0.08 - zb), KICK, 0, 0.003, 0.02)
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
static func block_top(k: Dictionary, rect: Rect2, y0: float, y1: float) -> void:
	var st := FK.s(k, "x_stave")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4217
	var lip := 0.034
	var x0 := rect.position.x
	var x1 := rect.end.x
	var z0 := rect.position.y
	var z1 := rect.end.y - lip
	var rows := int(roundf((z1 - z0) / 0.062))
	var dz := (z1 - z0) / rows
	for r in rows:
		var za := z0 + dz * r
		var x := x0
		var first := true
		while x < x1 - 0.001:
			var ln := rng.randf_range(0.42, 0.78)
			if first:
				ln = rng.randf_range(0.16, 0.7)
			if x1 - (x + ln) < 0.17:
				ln = x1 - x
			var col: Color = (MAPLE[rng.randi() % MAPLE.size()] as Color).lerp(MAPLE[rng.randi() % MAPLE.size()], rng.randf()) * rng.randf_range(0.93, 1.05)
			var seed := rng.randf() * 0.98
			_stave(st, x, x + ln, za, za + dz, y1, col, seed + 1.0)
			for e: Array in [[x, -1.0, first], [x + ln, 1.0, x + ln > x1 - 0.001]]:   # its sawn end, where the top ends
				if not e[2]:
					continue
				FK.grp(st, seed)
				var q := []
				for c: Array in [[za, y0], [za + dz, y0], [za + dz, y1 - 0.0008], [za, y1 - 0.0008]]:
					q.append([Vector3(e[0], c[1], c[0]), _al(col, 0.8), Vector2(100.0 + c[0], c[1])])
				FK.quad(st, q[0], q[1], q[2], q[3], Vector3(e[1], 0.0, 0.0))
			x += ln
			first = false
	# the lipping: one long board, its nose rounded top and bottom
	var zn := rect.end.y
	var col: Color = MAPLE[1]
	run(st, [[z1, y0, 0.9], [zn - 0.012, y0, 0.7], [zn - 0.0045, y0 + 0.003, 0.1], [zn - 0.0005, y0 + 0.0095, 0.3], [zn, y0 + 0.017, 1.0], [zn, y1 - 0.019, 1.0], [zn - 0.001, y1 - 0.0105, 0.25], [zn - 0.0055, y1 - 0.0035, 0.05], [zn - 0.013, y1, 0.5],
			[z1 + 0.003, y1, 0.9], [z1, y1 - 0.0008, 0.3]], x0, x1, col, Transform3D(), true, 0.29)
	FK.grp(st, 0.5)
	for f: Array in [[Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1), Vector3.DOWN], [Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1 - 0.0008, z0), Vector3(x0, y1 - 0.0008, z0), Vector3.FORWARD]]:
		var q := []
		for i in 4:
			var p: Vector3 = f[i]
			q.append([p, _al((MAPLE[3] as Color).darkened(0.12), 1.0), Vector2(p.x, p.z + p.y)])
		FK.quad(st, q[0], q[1], q[2], q[3], f[4])
		FK.grp(st, 0.7)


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
		run(gl, [[-0.004, 0.1205, 0.2], [0.0, 0.1215, 0.0], [0.0025, 0.1255, 0.4], [0.0035, 0.132, 1.0], [0.002, 0.14, 1.0], [-0.0025, 0.1465, 1.0], [-0.0105, 0.15, 1.0], [-0.045, 0.15, 1.0], [-0.05, 0.1465, 0.2], [-0.05, 0.1205, 0.5]],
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
	loft(v, [[bw - 0.05, bh - 0.05, br - 0.025, -0.0215, VINYL], [bw - 0.016, bh - 0.016, br - 0.008, -0.0195, _al(VINYL, 0.9)], [bw - 0.002, bh - 0.002, br - 0.001, -0.0125, VINYL], [bw, bh, br, 0.0, _al(VINYL, 0.2)]], bend, 0, 6, 0.7)
	pad_back(v, bw - 0.05, bh - 0.05, br - 0.025, -0.0215, bend)
	cord(v, bw - 0.003, bh - 0.003, br - 0.0015, 0.002, 0.0056, PIPING, bend)
	_tuft(k, bw - 0.01, bh - 0.01, br - 0.005, 0.003, 0.019, 7, bend, 0.9)
	for sx: float in [-1.0, 1.0]:
		for y: float in [0.715, 0.805]:
			var at := Vector3(sx * 0.214, 0.62, -0.24).lerp(Vector3(sx * 0.208, 0.845, -0.274), (y - 0.62) / 0.225)
			var out := Vector3(0.0, -0.15, -1.0).normalized()
			FK.into(s, Transform3D(_aim(-out), at), func(t: SurfaceTool) -> void: FK.turn(t, [[0.0085, 0.0, CHROME], [0.0085, 0.03]], 10))
			FK.into(s, Transform3D(_aim(out), at + out * tr * 0.8), func(t: SurfaceTool) -> void:   # an acorn nut
				FK.turn(t, FK.curve([[0.0105, 0.0, CHROME], [0.0105, 0.0035, null, false, true], [0.0082, 0.0045, null, false, true], [0.0078, 0.009], [0.0048, 0.0135], [0.0, 0.0145]], 2), 12))


# The flat back of the backrest (a few strips, so it follows the bend).
static func pad_back(st: SurfaceTool, w: float, d: float, r: float, y: float, warp: Callable) -> void:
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
				FK.tri(st, q[0], q[1], q[2], (warp.call(Vector3(0, -1, 0)) as Vector3) - (warp.call(Vector3.ZERO) as Vector3))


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
