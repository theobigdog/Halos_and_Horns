# The home furniture at the finish of the crowns (Ted, Dec 23: "The same level of finish please"): picture frames with real
# little paintings in them, stuffed pillows, joined chairs... refined_furniture.gd routes here (BUILDERS "_home").
# Same sizes, footprints and standing heights as before, and the same part names (the E actions find Pillow*, Blanket*,
# Seat* and Picture by name).
#
# Built with fine_kit.gd (read its header). Its own substances are modes 80 to 84 of fine_shaders.gd, in buckets "h_*":
#   h_wood   UV in metres: u along the grain, v across. A sawn end has u - 100, a turned piece (u once round it, 100 + v
#            metres along it). alpha 0 is an edge rubbed pale. UV2.y picks the board, so no two match.
#   h_cloth  upholstery, UV in metres.   h_figured  the same with a figure woven in (alpha 1 lattice, 0 chevrons)
#   h_gilt   carved, gilded wood: u metres along the rail, v -1..1 across the ornament; alpha picks it (GILT_*)
# One SurfaceTool per bucket; "h_cloth:Seat0" is a mesh of its own named Seat0. No instance uniforms, no particles, no
# global random numbers.
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const TS = preload("res://scripts/tool_shapes.gd")
const RM = preload("res://scripts/refined_models.gd")

const MODES := {"h_wood": 80, "h_cloth": 81, "h_figured": 82, "h_pile": 83, "h_gilt": 84}

const OAK := Color(0.63, 0.41, 0.245)
const OAK_D := Color(0.5, 0.315, 0.185)
const WALNUT := Color(0.42, 0.255, 0.16)
const BLUE := Color("5f9bcd")
const ORANGE := Color("f89f49")
const CREAM := Color(0.93, 0.89, 0.79)
const BRASS := Color(0.86, 0.67, 0.33, 0.0)
const GOLD := Color(0.88, 0.67, 0.31)
const IVORY := Color(0.92, 0.875, 0.76)
const EBONY := Color(0.125, 0.105, 0.1)
const DRIFT := Color(0.64, 0.585, 0.51)
const DRIFT_D := Color(0.4, 0.355, 0.3)
const PAINTED := 2.0   # (added to a board's seed: it is painted, not waxed)
const GILT_PLAIN := 0.0
const GILT_ROPE := 0.35
const GILT_PEARL := 0.65
const GILT_LEAF := 1.0

static var _mats := {}

# What stands on the decorated ones: [the piece, where, how far round, how big].
const ON_IT := {
	"furniture/shelf_B_large_decorated": [["furniture/book_set", Vector3(-0.38, 0.045, 0.0), 0.0, 1.0], ["furniture/pictureframe_standing_A", Vector3(0.12, 0.045, 0.045), 0.0, 1.2],
			["furniture/cactus_small_A", Vector3(0.48, 0.045, 0.0), 0.0, 1.0]],
	"furniture/shelf_B_small_decorated": [["furniture/lamp_table", Vector3(-0.1, 0.045, 0.0), 0.0, 0.9], ["furniture/book_single", Vector3(0.27, 0.045, 0.0), 0.0, 0.9]],
	"furniture/cabinet_small_decorated": [["furniture/lamp_table", Vector3(0, 0.75, -0.05), 0.0, 0.6]],
	"furniture/cabinet_medium_decorated": [["furniture/lamp_table", Vector3(-0.42, 0.75, -0.08), 0.0, 0.8], ["furniture/cactus_small_B", Vector3(0.45, 0.75, 0.05), 0.0, 1.0],
			["furniture/book_set", Vector3(0.05, 0.75, -0.1), 0.15, 0.7]],
}


static func make(root: Node3D, full: String) -> void:
	var id := full.trim_suffix("_decorated")
	var parts: Array = RM._cached("home_" + id, func() -> Array:
		var k := {}
		_build(k, id)
		var out := []
		for b: String in k:
			out.append([b, FK.CP._end(k[b], true)])
		return out)
	for p: Array in parts:
		var b: String = p[0]
		var mi := RM._put(root, p[1], material(b))
		mi.name = b.get_slice(":", 1) if ":" in b else "m_" + b
		mi.set_meta("clean", true)   # (made of its own wood and cloth: no grime blotches over it)
	if FRAMES.has(id):
		(root.find_child("Picture", true, false) as MeshInstance3D).material_override = painting_material(FRAMES[id][1])
	for a: Array in ON_IT.get(full, []):
		load("res://scripts/refined_furniture.gd")._sub(root, a[0], a[1], a[2], a[3])


static func _build(k: Dictionary, id: String) -> void:
	match id.get_slice("/", 1).get_slice("_", 0):
		"pictureframe": _frame(k, id)
		"pillow": _pillow(k, id)
		"chair": _chair(k, id)
		"shelf": _shelf(k, id)
		"table": _table(k, id)
		"cabinet": _cabinet(k, id)


static func material(bucket: String) -> Material:
	var b := bucket.get_slice(":", 0)
	if not MODES.has(b):
		return FK.material(b)
	if not _mats.has(b):
		var m := ShaderMaterial.new()
		m.shader = (FK.material("x_wood") as ShaderMaterial).shader   # (the one SOLID shader, already warmed up)
		m.set_shader_parameter("mode", MODES[b])
		_mats[b] = m
	return _mats[b]


# ---------------------------------------------------------------- shapes

static func _col(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


# Build with make(tmp), then land every corner through fn(place, uv, colour) -> [place, uv, colour].
static func bent(dst: SurfaceTool, make: Callable, fn: Callable) -> void:
	var tmp := FK.begin()
	make.call(tmp)
	var arr := tmp.commit_to_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var u: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var g: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	for i in v.size():
		var q: Array = fn.call(v[i], u[i], c[i])
		dst.set_smooth_group(int(g[i].x))
		dst.set_uv2(g[i])
		dst.set_uv(q[1])
		dst.set_color(q[2])
		dst.add_vertex(q[0])


# A planed board, full size s, its middle at c, the grain along axis `grain` (0 x, 1 y, 2 z), its edges eased by r and
# rubbed pale there. The faces are dead flat, each a smoothing group of its own.
static func plank(st: SurfaceTool, c: Vector3, s: Vector3, r: float, col: Color, grain := 0, seed := 0.1, bas := Basis(), steps := 1) -> void:
	var g1 := (grain + 1) % 3
	var g2 := (grain + 2) % 3
	var e := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var b := bas * Basis(e[grain], e[g1], e[g2])
	var h := Vector3(s[grain], s[g1], s[g2]) * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.96)
	FK.grp(st, seed)
	var roll := FK._group
	for f in 6:
		var ax := f / 2
		var sg := 1.0 if f % 2 == 0 else -1.0
		var ui := 1 if ax == 0 else 0
		var wi := 1 if ax == 2 else 2
		var out := Vector3.ZERO
		out[ax] = sg
		var cuts := func(half: float) -> Array:
			var q := []
			for i in range(steps, 0, -1):
				q.append(-(half - r) - r * tan(PI * 0.25 * i / steps))
			q.append_array([-(half - r), half - r])
			for i in range(1, steps + 1):
				q.append((half - r) + r * tan(PI * 0.25 * i / steps))
			return q
		var cu: Array = cuts.call(h[ui])
		var cw: Array = cuts.call(h[wi])
		var pt := func(i: int, j: int) -> Array:
			var p := Vector3.ZERO
			p[ax] = sg * h[ax]
			p[ui] = cu[i]
			p[wi] = cw[j]
			var core := Vector3(clampf(p.x, -h.x + r, h.x - r), clampf(p.y, -h.y + r, h.y - r), clampf(p.z, -h.z + r, h.z - r))
			var d := (p - core).normalized()
			var q := core + d * r
			var top := maxf(absf(d.x), maxf(absf(d.y), absf(d.z)))
			return [c + b * q, _col(col, smoothstep(0.7, 0.98, top)), Vector2(q[ui] - 100.0, q[wi]) if ax == 0 else Vector2(q[ui], q[wi])]
		st.set_smooth_group(roll)
		st.set_uv2(Vector2(roll, seed))
		for i in cu.size() - 1:
			for j in cw.size() - 1:
				if i != steps or j != steps:
					FK.quad(st, pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1), b * out)
		FK.grp(st, seed)
		FK.quad(st, pt.call(steps, steps), pt.call(steps + 1, steps), pt.call(steps + 1, steps + 1), pt.call(steps, steps + 1), b * out)


# Turned on a lathe from `at` along `dir`: prof [[radius, height, colour?, new group?, sharp?], ...], drawn as a smooth
# curve with n2 steps a stretch.
static func turned(st: SurfaceTool, at: Vector3, dir: Vector3, prof: Array, n := 16, seed := 0.1, n2 := 2) -> void:
	var d := dir.normalized()
	var x := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.UP).normalized()
	var pf := FK.curve(prof, n2) if n2 > 1 else prof
	var run := 0.0
	for i in range(1, pf.size()):
		run += Vector2(pf[i][0], pf[i][1]).distance_to(Vector2(pf[i - 1][0], pf[i - 1][1]))
	FK.into(st, Transform3D(Basis(x, d, x.cross(d)), at), func(t: SurfaceTool) -> void:
		FK.turn(t, pf, n, seed, Callable(), Callable(), 100.0, 100.0 + run))


# An outline with its sharp corners (a turn of over `limit` radians) rounded off, e back from each (over twice sawn's rim).
static func eased(q: Array, e: float, limit := 0.6) -> Array:
	var out := []
	var m := q.size()
	for i in m:
		var a: Vector2 = q[(i - 1 + m) % m]
		var b: Vector2 = q[i]
		var c: Vector2 = q[(i + 1) % m]
		if absf((b - a).angle_to(c - b)) < limit:
			out.append(b)
			continue
		var p := b + (a - b).limit_length(minf(e, a.distance_to(b) * 0.45))
		var r := b + (c - b).limit_length(minf(e, c.distance_to(b) * 0.45))
		for j in 4:
			var t := j / 3.0
			out.append(p.lerp(b, t).lerp(b.lerp(r, t), t))
	return out


# A board sawn to an outline (counterclockwise or not), `half` thick either side of xf's xy plane, its edges eased by `rim`
# and rubbed pale there. The grain runs along x, or up y. (TS._board draws a curve through its points, and overshoots
# where they are unevenly spaced; this one keeps to them.)
static func sawn(st: SurfaceTool, xf: Transform3D, q: Array, half: float, rim: float, col: Color, seed := 0.3, up_grain := false) -> void:
	var ins := TS._inset(q, rim)
	var tris := Geometry2D.triangulate_polygon(PackedVector2Array(ins))
	if tris.is_empty():
		push_error("finish_home: a board whose outline crosses itself")
	var uv := func(p: Vector2, z: float) -> Vector2: return Vector2(p.y, p.x + z) if up_grain else Vector2(p.x, p.y + z)
	var m := q.size()
	var way := signf(TS._area(q))
	for sz: float in [1.0, -1.0]:
		FK.grp(st, seed)
		for t in range(0, tris.size(), 3):
			var c := []
			for j in 3:
				var p: Vector2 = ins[tris[t + j]]
				c.append([xf * Vector3(p.x, p.y, half * sz), _col(col, 1.0), uv.call(p, 0.0)])
			FK.tri(st, c[0], c[1], c[2], xf.basis * Vector3(0, 0, sz))
	for band: Array in [[1.0, half, 0.0, half - rim, 0.15], [0.0, half - rim, 0.0, rim - half, 0.8], [0.0, rim - half, 1.0, -half, 0.15]]:
		FK.grp(st, seed)
		for i in m:
			var j := (i + 1) % m
			var c := []
			for v: Array in [[i, band[0], band[1]], [j, band[0], band[1]], [j, band[2], band[3]], [i, band[2], band[3]]]:
				var p := (q[v[0]] as Vector2).lerp(ins[v[0]], v[1])
				c.append([xf * Vector3(p.x, p.y, v[2]), _col(col, band[4]), uv.call(p, v[2])])
			var t2: Vector2 = ((q[j] as Vector2) - q[i]).normalized()
			FK.quad(st, c[0], c[1], c[2], c[3], xf.basis * Vector3(t2.y * way, -t2.x * way, signf(float(band[1]) + float(band[3])) if band[0] != band[2] else 0.0))


# FK.sheet, turned whichever way makes its middle face `out`.
static func skin(st: SurfaceTool, rows: int, cols: int, at: Callable, out: Vector3, seed := 0.0) -> void:
	var i := rows / 2
	var a: Vector3 = at.call(i, 0)[0]
	var b: Vector3 = at.call(mini(i + 1, rows), 0)[0]
	var c: Vector3 = at.call(i, 1)[0]
	FK.sheet(st, rows, cols, at, (b - a).cross(c - a).dot(out) > 0.0, seed)


# A cord round a closed loop of places, `up` the way its top faces (never along it). UV u once round, v metres along.
static func cord(st: SurfaceTool, pts: Array, r: float, col: Color, up := Vector3.UP, n := 6, metres := false) -> void:
	var m := pts.size()
	var rings := []
	var run := 0.0
	for i in m + 1:
		if i > 0:
			run += (pts[i % m] as Vector3).distance_to(pts[i - 1])
		var t: Vector3 = ((pts[(i + 1) % m] as Vector3) - (pts[(i - 1 + m) % m] as Vector3)).normalized()
		var sd: Vector3 = t.cross(up).normalized()
		var u2: Vector3 = sd.cross(t)
		var ring := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			ring.append([(pts[i % m] as Vector3) + (sd * cos(a) + u2 * sin(a)) * r, col, Vector2(run, j * TAU * r / n) if metres else Vector2(float(j) / n, run)])
		rings.append(ring)
	FK.sheet(st, m, n, func(i: int, j: int) -> Array: return rings[i][j], true, 0.3)


# A round brass-headed nail standing out along dir.
static func nail(st: SurfaceTool, at: Vector3, dir: Vector3, r: float, col := BRASS) -> void:
	var d := dir.normalized()
	var x := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.UP).normalized()
	FK.into(st, Transform3D(Basis(x, d, x.cross(d)), at), func(t: SurfaceTool) -> void:
		FK.turn(t, [[r, -r * 0.25, col.darkened(0.2)], [r * 0.82, r * 0.42, col], [0.0, r * 0.7]], 7))


# A rounded oblong's outline, w by d, corners of radius rc: [[place, way out], ...], counterclockwise from +x.
static func outline(w: float, d: float, rc: float, per := 7, corner := 4) -> Array:
	var out := []
	if rc > minf(w, d) * 0.5 - 0.0005:   # (a round one)
		for i in 4 * (per + corner):
			var v := Vector2.from_angle(TAU * i / (4.0 * (per + corner)))
			out.append([v * rc, v])
		return out
	for q in 4:
		var c := Vector2((w * 0.5 - rc) * (1.0 if q == 0 or q == 3 else -1.0), (d * 0.5 - rc) * (1.0 if q < 2 else -1.0))
		for i in corner + 1:
			var a := PI * 0.5 * (q + float(i) / corner)
			out.append([c + Vector2(cos(a), sin(a)) * rc, Vector2(cos(a), sin(a))])
		var a2 := PI * 0.5 * (q + 1)
		var nrm := Vector2(cos(a2), sin(a2))
		var from: Vector2 = c + nrm * rc
		var to := Vector2(-c.x, c.y) + nrm * rc if q % 2 == 0 else Vector2(c.x, -c.y) + nrm * rc
		for i in range(1, per):
			out.append([from.lerp(to, float(i) / per), nrm])
	return out


# A stuffed, boxed cushion standing on y 0 of xf: size w x h x d to its seam, its top puffed `crown` higher. Piped round
# its seams (pipe alpha 0: none); tufts are buttons pulled into its top.
static func cushion(k: Dictionary, b: String, xf: Transform3D, size: Vector3, crown: float, col: Color, pipe: Color, tufts := [], rc := 0.045, seed := 0.2, under := true) -> void:
	var ol := outline(size.x, size.z, rc)
	var m := ol.size()
	var dip := func(p: Vector2) -> float:
		var s := 0.0
		for t: Vector2 in tufts:
			var q := p - t
			var r := q.length()
			s -= crown * 0.85 * exp(-pow(r / 0.045, 2.0))
			s -= crown * 0.13 * maxf(0.0, sin(q.angle() * 5.0 + 0.6)) * exp(-pow((r - 0.055) / 0.04, 2.0))   # (the cloth gathers in to the button)
		return s
	FK.into(FK.s(k, b), xf, func(st: SurfaceTool) -> void:
		var along := [0.0]
		for i in m:
			along.append(float(along[i]) + (ol[(i + 1) % m][0] as Vector2).distance_to(ol[i][0]))
		var rows := [0.0, 0.22, 0.5, 0.78, 1.0]
		skin(st, 4, m, func(i: int, j: int) -> Array:
			var f: float = rows[i]
			var o: Array = ol[j % m]
			var puff := size.y * 0.13 * sin(PI * f) + 0.0012 * sin(float(along[j]) * 61.0) * sin(PI * f)
			var p: Vector2 = (o[0] as Vector2) + (o[1] as Vector2) * puff
			return [Vector3(p.x, f * size.y, p.y), _col(col.darkened(0.2 * pow(absf(f * 2.0 - 1.0), 4.0)), col.a), Vector2(along[j], f * size.y)], Vector3.RIGHT, seed)
		var sc := [1.0, 0.965, 0.9, 0.78, 0.6, 0.4, 0.2, 0.0]
		skin(st, 7, m, func(i: int, j: int) -> Array:
			var f: float = sc[i]
			var o: Array = ol[j % m]
			var p: Vector2 = (o[0] as Vector2) * f
			var y := size.y + crown * pow(1.0 - pow(f, 3.2), 0.62)
			y += 0.0011 * sin(float(along[j]) * 74.0 + 1.0) * smoothstep(0.7, 0.93, f) * (1.0 - smoothstep(0.96, 1.0, f))   # (puckered along the seam)
			var dp: float = dip.call(p)
			return [Vector3(p.x, y + dp, p.y), _col(col.darkened(0.24 * smoothstep(0.9, 1.0, f) + 0.34 * clampf(-dp / maxf(crown, 0.001) - 0.1, 0.0, 1.0)), col.a), p], Vector3.UP, seed)
		if under:
			skin(st, 1, m, func(i: int, j: int) -> Array:
				var p: Vector2 = (ol[j % m][0] as Vector2) * (1.0 - i)
				return [Vector3(p.x, 0.0, p.y), _col(col.darkened(0.3), col.a), p], Vector3.DOWN, seed)
		if pipe.a > 0.0:
			for y: float in ([size.y, 0.004] if under else [size.y]):
				cord(st, ol.map(func(o: Array) -> Vector3:
					var p: Vector2 = (o[0] as Vector2) + (o[1] as Vector2) * 0.002
					return Vector3(p.x, y, p.y)), 0.0052, _col(pipe, col.a), Vector3.UP, 5, true)
		for t: Vector2 in tufts:
			var y := size.y + crown + float(dip.call(t))
			FK.into(st, Transform3D(Basis(), Vector3(t.x, y - 0.002, t.y)), func(tt: SurfaceTool) -> void:
				bent(tt, func(q: SurfaceTool) -> void: FK.turn(q, FK.curve([[0.0165, 0.0], [0.0165, 0.004], [0.0115, 0.0085], [0.0, 0.0098]], 2), 12, 0.6),
						func(p: Vector3, _u: Vector2, _c: Color) -> Array: return [p, Vector2(p.x, p.z), _col(col.darkened(0.12), col.a)])))


# ---------------------------------------------------------------- 63: pillows

# A stuffed pillow lying on y 0 of xf, w by d, h high: full in the middle, thin at its seam, its edges drawn in between
# pointed corners, creases running out to them, a corded seam, a covered button, tassels.
static func pillow(k: Dictionary, b: String, xf: Transform3D, w: float, h: float, d: float, col: Color, trim: Color, tassels := true, button := true, res := 26) -> void:
	var seam := h * 0.36
	var droop := h * 0.2   # (how far its ears hang)
	var hx := w * 0.5
	var hz := d * 0.5
	var plan := func(a: float, c: float) -> Vector2:
		return Vector2(a * hx * (1.0 - 0.075 * pow(1.0 - c * c, 1.0)), c * hz * (1.0 - 0.095 * pow(1.0 - a * a, 1.0)))
	var rise := func(a: float, c: float) -> float:   # (0 at the seam, 1 in the middle)
		return pow(maxf((1.0 - pow(absf(a), 2.9)) * (1.0 - pow(absf(c), 2.9)), 0.0), 0.6)
	var fold := func(a: float, c: float, s: float) -> float:
		var o := 0.0
		for sx: float in [-1.0, 1.0]:   # creases fanning out of each corner
			for sz: float in [-1.0, 1.0]:
				var q := Vector2((1.0 - a * sx) * hx, (1.0 - c * sz) * hz)
				var r := q.length()
				var an := atan2(q.y, q.x)
				o += 0.0085 * sin(an * 9.0 + s + sx * 0.7 + sz) * smoothstep(0.0, 0.04, r) * exp(-r / 0.075)
		var e := minf((1.0 - absf(a)) * hx, (1.0 - absf(c)) * hz)   # puckers along the seam
		var run := c * hz if (1.0 - absf(a)) * hx < (1.0 - absf(c)) * hz else a * hx
		o += 0.0034 * sin(run * 128.0 + s + 2.0 * sin(run * 31.0)) * smoothstep(0.0, 0.01, e) * exp(-e / 0.026)
		return o
	var dent := func(p: Vector2) -> float:
		if not button:
			return 0.0
		var r := p.length()
		return -h * 0.17 * exp(-pow(r / 0.036, 2.0)) - 0.0055 * maxf(0.0, cos(p.angle() * 6.0 + 0.4)) * exp(-pow((r - 0.045) / 0.032, 2.0))
	var corner := func(a: float, c: float) -> float: return pow(absf(a * c), 5.0)   # (the ears droop)
	var cut := func(i: int) -> float:   # (finer toward the seam)
		var t := 2.0 * i / res - 1.0
		return signf(t) * (1.0 - pow(1.0 - absf(t), 1.35))
	FK.into(FK.s(k, b), xf, func(st: SurfaceTool) -> void:
		var top := _measured(res, func(i: int, j: int) -> Array:
			var a: float = cut.call(i)
			var c: float = cut.call(j)
			var p: Vector2 = plan.call(a, c)
			var up: float = rise.call(a, c)
			var dn: float = dent.call(p)
			var fd: float = fold.call(a, c, 0.0)
			var y := seam - droop * float(corner.call(a, c)) + (h * 0.985 - seam) * up + fd + dn
			var shade := 0.26 * (1.0 - smoothstep(0.0, 0.5, up)) + 0.34 * clampf(-dn / (h * 0.17) - 0.15, 0.0, 1.0) + clampf(-fd * 34.0, 0.0, 0.2)
			return [Vector3(p.x, y, p.y), _col(col.darkened(shade), col.a)])
		skin(st, res, res, func(i: int, j: int) -> Array: return top[i][j], Vector3.UP, 0.2)
		var lo := res / 2
		var bot := _measured(lo, func(i: int, j: int) -> Array:
			var a: float = cut.call(i * 2)
			var c: float = cut.call(j * 2)
			var p: Vector2 = plan.call(a, c)
			var y := maxf(seam - droop * float(corner.call(a, c)) - seam * 1.35 * pow(float(rise.call(a, c)), 0.8), 0.0)
			return [Vector3(p.x, y, p.y), _col(col.darkened(0.16 + 0.3 * (1.0 - smoothstep(0.0, 0.5, y / seam))), col.a)])
		skin(st, lo, lo, func(i: int, j: int) -> Array: return bot[i][j], Vector3.DOWN, 0.5)
		if button:
			FK.into(st, Transform3D(Basis(), Vector3(0, h * 0.985 - h * 0.17 - 0.001, 0)), func(t: SurfaceTool) -> void:
				bent(t, func(q: SurfaceTool) -> void: FK.turn(q, FK.curve([[0.0165, 0.0], [0.0175, 0.004], [0.012, 0.0095], [0.0, 0.011]], 2), 14, 0.6),
						func(p: Vector3, _u: Vector2, _c: Color) -> Array: return [p, Vector2(p.x, p.z) + Vector2(0.043, 0.043), _col(col.darkened(0.06), col.a)])))
	# the cord sewn round the seam
	var loop := []
	var per := res + 2
	for side in 4:
		for i in per:
			var t := lerpf(-1.0, 1.0, float(i) / per)
			var ac: Vector2 = [Vector2(1, t), Vector2(-t, 1), Vector2(-1, -t), Vector2(t, -1)][side]
			var p: Vector2 = plan.call(ac.x, ac.y)
			loop.append(xf * Vector3(p.x, seam - droop * float(corner.call(ac.x, ac.y)), p.y))
	cord(FK.s(k, "x_rope"), loop, 0.0064, _col(trim, 0.105), xf.basis.y.normalized(), 7)
	if tassels:
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var out := Vector3(sx, 0.0, sz).normalized()
				_tassel(k, xf * Transform3D(Basis(), Vector3(sx * hx, seam - droop, sz * hz)), out, trim)


# A square grid of corners (at.call(i, j) -> [place, colour]) with UV measured along the cloth itself, out from the middle,
# so a woven figure isn't drawn out down the sides.
static func _measured(n: int, at: Callable) -> Array:
	var g := []
	for i in n + 1:
		var row := []
		for j in n + 1:
			var q: Array = at.call(i, j)
			row.append([q[0], q[1], Vector2.ZERO])
		g.append(row)
	var m := n / 2
	for i in n + 1:
		for way: int in [1, -1]:
			var u := 0.0
			var v := 0.0
			var s := m + way
			while s >= 0 and s <= n:
				u += (g[s][i][0] as Vector3).distance_to(g[s - way][i][0]) * way
				v += (g[i][s][0] as Vector3).distance_to(g[i][s - way][0]) * way
				g[s][i][2].x = u
				g[i][s][2].y = v
				s += way
	return g


# A tassel hanging off a corner and lying out along `out`: a wound knob, a waist, a skirt of threads.
static func _tassel(k: Dictionary, xf: Transform3D, out: Vector3, col: Color) -> void:
	var dir := (out + Vector3(0, -0.95, 0)).normalized()
	var x := dir.cross(Vector3.UP).normalized()
	var at := Transform3D(Basis(x, dir, x.cross(dir)), Vector3.ZERO)
	FK.into(FK.s(k, "x_bristle"), xf * at, func(st: SurfaceTool) -> void:
		bent(st, func(t: SurfaceTool) -> void:
			FK.turn(t, FK.curve([[0.0, -0.004], [0.0066, -0.002], [0.0085, 0.004], [0.006, 0.0105], [0.0045, 0.012]], 2), 12, 0.3)
			FK.turn(t, FK.curve([[0.0045, 0.012], [0.0088, 0.017], [0.0095, 0.026], [0.0108, 0.043]], 2), 24, 0.7, func(v: float, a: float) -> float: return 1.0 + 0.1 * v * cos(a * 12.0))
			FK.disc(t, 0.0105, 0.043, col.darkened(0.45), 12),
				func(p: Vector3, u: Vector2, c: Color) -> Array: return [p, Vector2(p.y, u.x * 0.05), _col(col if c == Color.WHITE else c, 0.0)]))
	FK.into(FK.s(k, "x_rope"), xf * at, func(st: SurfaceTool) -> void:   # (its waist, bound)
		var ring := []
		for i in 10:
			ring.append(Vector3(cos(TAU * i / 10.0) * 0.005, 0.0122, sin(TAU * i / 10.0) * 0.005))
		cord(st, ring, 0.0021, _col(col.darkened(0.12), 0.05), Vector3.UP, 5))


static func _pillow(k: Dictionary, id: String) -> void:
	var a := id.ends_with("_A")
	pillow(k, "h_figured", Transform3D(), 0.432, 0.149, 0.322, _col(BLUE if a else ORANGE, 1.0 if a else 0.0), Color(0.93, 0.87, 0.72) if a else Color(0.62, 0.22, 0.13))


# ---------------------------------------------------------------- 65: chairs

const NAIL_GAP := 0.034

static func _chair(k: Dictionary, id: String) -> void:
	if "stool" in id:
		_stool(k, id)
		return
	var w := FK.s(k, "h_wood")
	var wood_only := id.ends_with("_wood")
	var style := "C" if id == "furniture/chair_C" else ("B" if "chair_B" in id else "A")
	var D := 0.7 if style == "C" else 0.63
	var H := 0.9 if style == "C" else 0.94
	var seat := 0.44
	var fx := 0.23
	var fz := D * 0.5 - 0.05
	var bz := -D * 0.5 + 0.05
	var top := H - 0.001
	for sx: float in [-1.0, 1.0]:
		var x := sx * fx
		_turned_leg(w, Vector3(x, 0, fz), seat - 0.062, 0.3 + 0.2 * sx)
		plank(w, Vector3(x, seat - 0.034, fz), Vector3(0.05, 0.062, 0.05), 0.004, OAK_D, 1, 0.32 + 0.2 * sx)   # (the block its rails are let into)
		# the back posts, sawn in one piece from the floor to the crest, raked back above the seat
		var sts := [[Vector3(x, 0, bz - 0.016), 0.0165, 0.018], [Vector3(x, 0.2, bz + 0.004), 0.0205, 0.0215], [Vector3(x, seat - 0.03, bz + 0.012), 0.0225, 0.025],
				[Vector3(x, seat + 0.12, bz + 0.008), 0.0205, 0.021], [Vector3(x, 0.78, bz - 0.006), 0.0185, 0.0185], [Vector3(x, top, bz - 0.016), 0.0175, 0.0165]]
		TS._loft(w, sts, Vector3.RIGHT, _col(OAK_D, 1.0), 0.3, 3, 16, Callable(), 0.6 + 0.13 * sx)
		turned(w, Vector3(x, top - 0.002, bz - 0.016), Vector3.UP, [[0.0165, 0.0, _col(OAK_D, 0.7)], [0.0185, 0.004], [0.012, 0.0085], [0.0165, 0.02, _col(OAK, 0.5)], [0.015, 0.03], [0.0, 0.0365]], 14, 0.7)
		# the side rails, and the pegs that hold their tenons
		plank(w, Vector3(x, seat - 0.036, 0.006), Vector3(0.024, 0.056, fz - bz - 0.055), 0.003, OAK, 2, 0.15 + 0.3 * sx)
		for z: float in [bz + 0.012, fz]:
			for y: float in [seat - 0.048, seat - 0.022]:
				var px := x + sx * (0.0247 if z > 0.0 else 0.0222)
				turned(w, Vector3(px, y, z), Vector3(sx, 0, 0), [[0.0042, -0.002, _col(OAK.lightened(0.12), 0.6)], [0.0042, 0.0008], [0.0, 0.0016]], 8, 0.9, 1)
		# the side stretcher: a turned spindle, fullest in its middle
		_spindle(w, Vector3(x, 0.165, bz + 0.004), Vector3(x, 0.165, fz), 0.0125, 0.25 + 0.1 * sx)
	_spindle(w, Vector3(-fx, 0.165, 0.02), Vector3(fx, 0.165, 0.02), 0.0125, 0.45)
	# the front rail, its lower edge cut in a shallow double curve, and the plain back one
	var y0 := seat - 0.064
	var apron := []
	for i in 13:
		var t := lerpf(-1.0, 1.0, i / 12.0)
		apron.append(Vector2(t * (fx - 0.024), y0 - 0.012 * cos(t * PI * 2.0) * (1.0 - 0.55 * absf(t)) - 0.012 * exp(-pow(t / 0.16, 2.0))))
	for p: Vector2 in [Vector2(fx - 0.024, seat - 0.036), Vector2(fx - 0.024, seat - 0.0085), Vector2(0.1, seat - 0.0085), Vector2(-0.1, seat - 0.0085), Vector2(-fx + 0.024, seat - 0.0085), Vector2(-fx + 0.024, seat - 0.036)]:
		apron.append(p)
	TS._board_at(k, "h_wood", Transform3D(Basis(), Vector3(0, 0, fz + 0.008)), apron, 0.012, OAK)
	plank(w, Vector3(0, seat - 0.036, bz + 0.01), Vector3(fx * 2.0 - 0.04, 0.056, 0.024), 0.003, OAK, 0, 0.8)
	_fan(w, Vector3(0, seat - 0.04, fz + 0.0195), 0.022, OAK)
	if style == "A":
		# the crest rail: a yoke with a carved fan, and the lower rail of the back
		var crest := []
		for i in 17:
			var t := lerpf(-1.0, 1.0, i / 16.0)
			crest.append(Vector2(t * (fx - 0.012), 0.905 + 0.022 * exp(-pow(t / 0.34, 2.0)) - 0.016 * exp(-pow((absf(t) - 0.62) / 0.22, 2.0)) + 0.012 * smoothstep(0.75, 1.0, absf(t))))
		for i in 9:
			var t := lerpf(1.0, -1.0, i / 8.0)
			crest.append(Vector2(t * (fx - 0.012), 0.812 + 0.014 * (1.0 - t * t)))
		TS._board_at(k, "h_wood", Transform3D(Basis(Vector3.RIGHT, -0.05), Vector3(0, 0, bz - 0.001 + 0.05 * 0.86)) * Transform3D(Basis(), Vector3(0, 0, -0.012)), crest, 0.0135, OAK)
		_fan(w, Vector3(0, 0.872, bz + 0.0025), 0.03, OAK)
		plank(w, Vector3(0, seat + 0.108, bz + 0.007), Vector3(fx * 2.0 - 0.03, 0.036, 0.026), 0.005, OAK, 0, 0.35)
	if wood_only:
		_dished_seat(w, Vector3(0, 0.446, 0.012), Vector2(fx * 2.0 + 0.04, D - 0.075), 0.0145, 0.27)
	match style:
		"A" when wood_only:
			for i in 4:
				var x := (i - 1.5) * 0.082
				_spindle(w, Vector3(x, seat + 0.122, bz + 0.008), Vector3(x, 0.824, bz - 0.0075), 0.0115, 0.2 + 0.2 * i)
		"B":
			_ladder(k, fx, bz, seat, wood_only)
		"C":
			_hooped(k, fx, bz, seat)
	if wood_only:
		return
	var brass := FK.s(k, "x_coin")
	# the upholstery: a boxed seat over the rails, and A's padded back, both piped, held down by brass nails
	cushion(k, "h_cloth", Transform3D(Basis(), Vector3(0, seat - 0.006, 0.012)), Vector3(fx * 2.0 + 0.03, 0.034, D - 0.082), 0.029, _col(BLUE, 1.0), BLUE.darkened(0.32), [Vector2.ZERO], 0.03, 0.2)
	if style == "A":
		var pad := Vector2(fx * 2.0 - 0.052, 0.236)
		var pc := Vector3(0, seat + 0.2475, bz + 0.0)
		var lean := Basis(Vector3.RIGHT, PI * 0.5 - 0.06)
		plank(w, pc + Vector3(0, 0, -0.006), Vector3(fx * 2.0 - 0.036, 0.25, 0.012), 0.002, OAK_D, 0, 0.5, Basis(Vector3.RIGHT, -0.06))
		cushion(k, "h_cloth", Transform3D(lean, pc), Vector3(pad.x, 0.013, pad.y), 0.022, _col(BLUE, 1.0), BLUE.darkened(0.32), [Vector2(-0.085, 0.0), Vector2(0.085, 0.0)], 0.018, 0.4, false)
	# (nails along the seat's lower seam, front and sides)
	var nx := int((fx * 2.0 - 0.02) / NAIL_GAP)
	for i in nx + 1:
		nail(brass, Vector3(lerpf(-fx + 0.004, fx - 0.004, float(i) / nx), seat + 0.0058, 0.012 + (D - 0.082) * 0.5 + 0.0038), Vector3.BACK, 0.0058)
	var nz := int((D - 0.14) / NAIL_GAP)
	for i in nz + 1:
		for sx: float in [-1.0, 1.0]:
			nail(brass, Vector3(sx * (fx + 0.015 + 0.0038), seat + 0.0058, 0.012 + lerpf(-0.5, 0.5, float(i) / nz) * (D - 0.15)), Vector3(sx, 0, 0), 0.0058)


# Where a back post stands (z) at height y.
static func _post_z(bz: float, y: float) -> float:
	var at := [[0.41, 0.012], [0.56, 0.008], [0.78, -0.006], [0.94, -0.016]]
	for i in 3:
		if y <= at[i + 1][0]:
			return bz + lerpf(at[i][1], at[i + 1][1], clampf(inverse_lerp(at[i][0], at[i + 1][0], y), 0.0, 1.0))
	return bz - 0.016


# A seat of one board, dished for sitting, its rim eased: `at` the middle of its rim's height.
static func _dished_seat(st: SurfaceTool, at: Vector3, size: Vector2, th: float, seed: float) -> void:
	var ol := outline(size.x, size.y, 0.035, 6, 4)
	var m := ol.size()
	var rows := [[0.0, -th, 1.0], [0.0, -0.0035, 0.8], [0.0012, -0.001, 0.2], [0.0045, 0.0, 0.1], [0.03, -0.0006, 0.9]]
	var place := func(j: int, off: float, y: float, f := 1.0) -> Vector3:
		var o: Array = ol[j % m]
		var p: Vector2 = ((o[0] as Vector2) - (o[1] as Vector2) * off) * f
		return at + Vector3(p.x, y, p.y)
	skin(st, 1, m, func(i: int, j: int) -> Array:
		var p: Vector3 = place.call(j, rows[i][0], rows[i][1])
		return [p, _col(OAK, rows[i][2]), Vector2(p.z, p.x + p.y)], Vector3.RIGHT, seed)
	skin(st, 8, m, func(i: int, j: int) -> Array:
		var f := 1.0
		var r: Array = rows[mini(i + 1, 4)]
		if i > 3:
			f = [0.86, 0.68, 0.46, 0.24, 0.0][i - 4]
		var q: Vector3 = place.call(j, r[0], 0.0, f)
		var side := (q.x - at.x) / size.x * 2.0
		var y: float = r[1] - (0.0085 * smoothstep(0.96, 0.55, f) * (1.0 - 0.35 * exp(-pow(side / 0.16, 2.0)) * smoothstep(-0.1, 0.25, q.z - at.z)) if i > 3 else 0.0)
		return [q + Vector3(0, y, 0), _col(OAK, r[2] if i < 4 else 0.85), Vector2(q.z, q.x)], Vector3.UP, seed)
	skin(st, 1, m, func(i: int, j: int) -> Array:
		var p: Vector3 = place.call(j, 0.0, -th, 1.0 - i)
		return [p, _col(OAK_D, 1.0), Vector2(p.z, p.x)], Vector3.DOWN, seed)


# B's back: three slats cut in a bow, each a little higher in the middle, the top one with a carved flower (or padded).
static func _ladder(k: Dictionary, fx: float, bz: float, seat: float, wood_only: bool) -> void:
	var w := FK.s(k, "h_wood")
	var hx := fx - 0.012
	for i in 3:
		var y: float = [seat + 0.138, seat + 0.262, 0.866][i]
		var h: float = [0.05, 0.05, 0.088][i]
		var q := []
		for j in 21:
			var t := lerpf(-1.0, 1.0, j / 20.0)
			q.append(Vector2(t * hx, h * 0.5 + 0.017 * (1.0 - t * t) - 0.012 * exp(-pow((absf(t) - 0.86) / 0.1, 2.0)) - (0.009 * exp(-pow(t / 0.13, 2.0)) if i < 2 else -0.004 * exp(-pow(t / 0.2, 2.0)))))
		for j in 17:
			var t := lerpf(1.0, -1.0, j / 16.0)
			q.append(Vector2(t * hx, -h * 0.5 + 0.013 * (1.0 - t * t) + (0.007 * exp(-pow(t / 0.13, 2.0)) if i < 2 else 0.0)))
		var z := _post_z(bz, y)
		sawn(w, Transform3D(Basis(Vector3.RIGHT, -0.055), Vector3(0, y - 0.006, z)), eased(q, 0.0055), 0.0105, 0.0025, OAK, 0.2 + 0.27 * i)
		if i == 2 and wood_only:
			_fan(w, Vector3(0, y - 0.002, z + 0.0103), 0.03, OAK)
	if not wood_only:
		cushion(k, "h_cloth", Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.055), Vector3(0, 0.8655, _post_z(bz, 0.866) + 0.009)), Vector3(fx * 2.0 - 0.056, 0.009, 0.082), 0.019, _col(BLUE, 1.0), BLUE.darkened(0.32), [Vector2(-0.1, 0.0), Vector2(0.0, 0.0), Vector2(0.1, 0.0)], 0.018, 0.4, false)


# C's back: two hoops of bent wood, one inside the other, round a pierced splat.
static func _hooped(k: Dictionary, fx: float, bz: float, seat: float) -> void:
	var w := FK.s(k, "h_wood")
	for ring: Array in [[fx - 0.034, 0.865, 0.0125, 0.3], [fx - 0.074, 0.822, 0.0085, 0.7]]:
		var rx: float = ring[0]
		var top: float = ring[1]
		var sts := []
		var y0 := seat - 0.004
		var spring := top - rx * 1.02
		for i in 4:
			sts.append(Vector3(-rx, lerpf(y0, spring, i / 4.0), 0))
		for i in 15:
			var a := PI * i / 14.0
			sts.append(Vector3(-cos(a) * rx, spring + sin(a) * (top - spring), 0))
		for i in range(3, -1, -1):
			sts.append(Vector3(rx, lerpf(y0, spring, i / 4.0), 0))
		var run := 0.0
		var rows := []
		for i in sts.size():
			var p: Vector3 = sts[i]
			var t: Vector3 = ((sts[mini(i + 1, sts.size() - 1)] as Vector3) - sts[maxi(i - 1, 0)]).normalized()
			var n := t.cross(Vector3.BACK)
			if i > 0:
				run += p.distance_to(sts[i - 1])
			var row := []
			for j in 11:
				var a := TAU * (j % 10) / 10.0
				row.append([p + (n * cos(a) + Vector3.BACK * sin(a)) * ring[2] + Vector3(0, 0, _post_z(bz, p.y)), _col(OAK, 0.8), Vector2(run, 0.021 * a)])
			rows.append(row)
		FK.sheet(w, rows.size() - 1, 10, func(i: int, j: int) -> Array: return rows[i][j], false, ring[3])
	plank(w, Vector3(0, seat + 0.034, _post_z(bz, seat + 0.034)), Vector3((fx - 0.034) * 2.0, 0.034, 0.02), 0.004, OAK, 0, 0.35)
	var y0 := seat + 0.045
	var y1 := 0.818
	var prof := [[0.0, 0.034], [0.06, 0.036], [0.14, 0.028], [0.22, 0.024], [0.32, 0.034], [0.44, 0.052], [0.56, 0.06], [0.68, 0.055], [0.8, 0.043], [0.9, 0.038], [1.0, 0.044]]
	var q := []
	for p: Array in prof:
		q.append(Vector2(p[1], lerpf(y0, y1, p[0])))
	for i in range(prof.size() - 1, -1, -1):
		q.append(Vector2(-prof[i][1], lerpf(y0, y1, prof[i][0])))
	var hole := []
	for i in 14:   # (a tall drop, its point up)
		var a := TAU * i / 14.0
		hole.append(Vector2(sin(a) * 0.026 * (1.0 - 0.5 * cos(a) * 0.9), lerpf(y0, y1, 0.565) + cos(a) * 0.056))
	bent(w, func(t: SurfaceTool) -> void: TS._board(t, q, hole, 0.0075, OAK),
			func(p: Vector3, u: Vector2, c: Color) -> Array: return [p + Vector3(0, 0, _post_z(bz, p.y)), Vector2(u.y, u.x), _col(c, 0.8)])


static func _stool(k: Dictionary, id: String) -> void:
	var w := FK.s(k, "h_wood")
	var h := 0.38
	# a turned seat, a pair of grooves run round it (cloth: a stuffed top over it)
	bent(w, func(t: SurfaceTool) -> void:
		FK.turn(t, [[0.0, h - 0.045, _col(OAK_D, 1.0)], [0.226, h - 0.045], [0.236, h - 0.0435, _col(OAK, 0.8)], [0.243, h - 0.037], [0.246, h - 0.032, _col(OAK, 0.4)], [0.256, h - 0.0315, _col(OAK, 0.3)], [0.2675, h - 0.028, _col(OAK, 0.8)], [0.2742, h - 0.02],
				[0.275, h - 0.0125], [0.2715, h - 0.0045, _col(OAK, 0.25)], [0.264, h - 0.0006, _col(OAK, 0.1)], [0.254, h, _col(OAK, 0.7)], [0.226, h - 0.0002], [0.224, h - 0.002, _col(OAK.darkened(0.25), 1.0)], [0.222, h - 0.0004, _col(OAK, 0.4)],
				[0.216, h - 0.0004], [0.214, h - 0.0022, _col(OAK.darkened(0.25), 1.0)], [0.212, h - 0.0006, _col(OAK, 0.7)], [0.15, h - 0.0036, _col(OAK, 1.0)], [0.0, h - 0.0048]], 44, 0.36),
			func(p: Vector3, _u: Vector2, c: Color) -> Array: return [p, Vector2(p.x, p.z + p.y * 0.5), c])
	if not id.ends_with("_wood"):
		cushion(k, "h_cloth", Transform3D(Basis(), Vector3(0, h - 0.004, 0)), Vector3(0.5, 0.0215, 0.5), 0.0315, _col(BLUE, 1.0), BLUE.darkened(0.32), [Vector2.ZERO], 0.25, 0.2, false)
		for i in 40:
			var a := TAU * i / 40.0
			nail(FK.s(k, "x_coin"), Vector3(cos(a) * 0.2524, h + 0.0062, sin(a) * 0.2524), Vector3(cos(a), 0, sin(a)), 0.0056)
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.25
		var foot := Vector3(cos(a) * 0.238, 0.0022, sin(a) * 0.238)
		var top := Vector3(cos(a) * 0.17, h - 0.044, sin(a) * 0.17)
		_table_leg(w, foot, foot.distance_to(top), 0.0225, 0.2 + 0.2 * i, true, top - foot)
	var ring := []
	for i in 40:
		ring.append(Vector3(cos(TAU * i / 40.0) * 0.2125, 0.13, sin(TAU * i / 40.0) * 0.2125))
	cord(w, ring, 0.0105, _col(OAK, 0.8), Vector3.UP, 8, true)


# A turned front leg: a ball foot, a long taper, a ring, a vase, more rings under the block.
static func _turned_leg(st: SurfaceTool, at: Vector3, h: float, seed: float) -> void:
	var d := _col(OAK_D, 1.0)
	var hi := _col(OAK_D.lightened(0.06), 0.45)
	turned(st, at, Vector3.UP, [[0.0, 0.0, d], [0.0145, 0.0], [0.0185, 0.008], [0.019, 0.02], [0.013, 0.036, hi], [0.0165, 0.042, hi], [0.0125, 0.05, d], [0.0155, h * 0.36], [0.0215, h * 0.6],
			[0.0232, h * 0.66], [0.0165, h * 0.715], [0.0235, h * 0.735, hi], [0.0235, h * 0.75, hi], [0.0155, h * 0.775, d], [0.0225, h * 0.86], [0.0245, h * 0.9], [0.0175, h * 0.952], [0.0245, h * 0.972, hi], [0.0245, h, hi]], 13, seed, 2)


# A turned stretcher between two places, fullest in the middle, a ring either side of it.
static func _spindle(st: SurfaceTool, a: Vector3, b: Vector3, r: float, seed: float) -> void:
	var l := a.distance_to(b)
	var c := _col(OAK, 1.0)
	var hi := _col(OAK.lightened(0.05), 0.5)
	turned(st, a, b - a, [[r * 0.62, 0.0, c], [r * 0.8, l * 0.2], [r * 0.95, l * 0.36], [r * 0.72, l * 0.405], [r * 1.18, l * 0.425, hi], [r * 0.8, l * 0.445, c], [r * 1.12, l * 0.5], [r * 0.8, l * 0.555], [r * 1.18, l * 0.575, hi],
			[r * 0.72, l * 0.595, c], [r * 0.95, l * 0.64], [r * 0.8, l * 0.8], [r * 0.62, l]], 8, seed, 2)


# A carved fan standing proud of a face (+z): seven ribs opening from a bead.
static func _fan(st: SurfaceTool, at: Vector3, r: float, col: Color) -> void:
	for i in 7:
		var a := lerpf(0.16, PI - 0.16, i / 6.0)
		var dir := Vector3(cos(a), sin(a), 0)
		var l := r * (0.92 + 0.08 * sin(a))
		TS._loft(st, [[at + dir * r * 0.16, r * 0.045, r * 0.05], [at + dir * l * 0.62, r * 0.15, r * 0.13], [at + dir * l * 0.9, r * 0.16, r * 0.12], [at + dir * l, r * 0.05, r * 0.03]],
				Vector3(-dir.y, dir.x, 0), _col(col.lightened(0.04), 0.7), 1.0, 1, 7, Callable(), 0.2 + 0.07 * i)
	turned(st, at - Vector3(0, 0, r * 0.05), Vector3.BACK, [[r * 0.2, 0.0, _col(col, 0.6)], [r * 0.19, r * 0.12], [0.0, r * 0.22]], 10, 0.5)


# ---------------------------------------------------------------- 61: picture frames

# [outer size, the picture (PAINTING's scene), its style, which part of the painting shows: middle and height (0..1, up)]
const FRAMES := {
	"furniture/pictureframe_large_A": [Vector2(0.76, 0.9), "angel", "gilded", Vector2(0.5, 0.5), 1.0],
	"furniture/pictureframe_large_B": [Vector2(1.5, 0.9), "hills", "walnut", Vector2(0.47, 0.655), 0.6],
	"furniture/pictureframe_medium": [Vector2(0.53, 0.68), "flowers", "cream", Vector2(0.5, 0.5), 1.0],
	"furniture/pictureframe_small_A": [Vector2(0.38, 0.45), "demon", "ebony", Vector2(0.48, 0.52), 0.96],
	"furniture/pictureframe_small_B": [Vector2(0.53, 0.33), "sea", "drift", Vector2(0.5, 0.56), 0.6],
	"furniture/pictureframe_small_C": [Vector2(0.38, 0.38), "flowers", "oak", Vector2(0.47, 0.6), 0.78],
	"furniture/pictureframe_standing_A": [Vector2(0.36, 0.44), "angel", "slim_gold", Vector2(0.5, 0.5), 1.0],
	"furniture/pictureframe_standing_B": [Vector2(0.53, 0.33), "hills", "slim_walnut", Vector2(0.47, 0.655), 0.6],
}
# Mouldings, from the sight edge out: bands [bucket, colour, alpha, [[across, up], ...]] in shares of the
# frame's width and depth, each starting where the last one ended.
const G := GOLD
const MOULDINGS := {
	"walnut": [
		["h_gilt", G, GILT_PLAIN, [[0.0, 0.36], [0.0, 0.5]]],
		["h_gilt", G, GILT_PLAIN, [[0.0, 0.5], [0.02, 0.535], [0.05, 0.54]]],
		["h_gilt", G, GILT_PEARL, [[0.05, 0.54], [0.07, 0.62], [0.11, 0.655], [0.15, 0.62], [0.17, 0.54]]],
		["h_wood", WALNUT, 0.5, [[0.17, 0.54], [0.2, 0.54]]],
		["h_wood", WALNUT, 0.35, [[0.2, 0.54], [0.2, 0.6]]],
		["h_wood", WALNUT, 1.0, [[0.2, 0.6], [0.28, 0.615], [0.38, 0.68], [0.46, 0.79], [0.51, 0.92]]],
		["h_gilt", G, GILT_ROPE, [[0.51, 0.92], [0.53, 0.975], [0.575, 1.0], [0.62, 0.975], [0.64, 0.92]]],
		["h_wood", WALNUT, 0.6, [[0.64, 0.92], [0.64, 0.87], [0.67, 0.87]]],
		["h_wood", WALNUT, 1.0, [[0.67, 0.87], [0.75, 0.86], [0.84, 0.79], [0.9, 0.66], [0.915, 0.52]]],
		["h_gilt", G, GILT_PLAIN, [[0.915, 0.52], [0.945, 0.52], [0.965, 0.49], [0.965, 0.44]]],
		["h_wood", WALNUT, 0.6, [[0.965, 0.44], [1.0, 0.42]]],
		["h_wood", WALNUT, 1.0, [[1.0, 0.42], [1.0, 0.0]]],
	],
	"gilded": [   # all gold: pearls, a deep scoop, a run of leaves, a rope
		["h_gilt", G, GILT_PLAIN, [[0.0, 0.34], [0.0, 0.46]]],
		["h_gilt", G, GILT_PEARL, [[0.0, 0.46], [0.018, 0.53], [0.05, 0.56], [0.082, 0.53], [0.1, 0.46]]],
		["h_gilt", G, GILT_PLAIN, [[0.1, 0.46], [0.13, 0.46]]],
		["h_gilt", G, GILT_PLAIN, [[0.13, 0.46], [0.2, 0.47], [0.3, 0.53], [0.4, 0.65], [0.46, 0.8]]],
		["h_gilt", G, GILT_LEAF, [[0.46, 0.8], [0.49, 0.91], [0.56, 0.985], [0.65, 1.0], [0.74, 0.96], [0.79, 0.87]]],
		["h_gilt", G, GILT_PLAIN, [[0.79, 0.87], [0.79, 0.81]]],
		["h_gilt", G, GILT_PLAIN, [[0.79, 0.81], [0.82, 0.81]]],
		["h_gilt", G, GILT_ROPE, [[0.82, 0.81], [0.838, 0.855], [0.87, 0.875], [0.902, 0.855], [0.92, 0.81]]],
		["h_gilt", G, GILT_PLAIN, [[0.92, 0.81], [0.95, 0.75], [0.965, 0.62], [0.97, 0.48]]],
		["h_gilt", G, GILT_PLAIN, [[0.97, 0.48], [1.0, 0.45]]],
		["h_gilt", G, GILT_PLAIN, [[1.0, 0.45], [1.0, 0.0]]],
	],
	"cream": [   # painted cream, its beads gilded, rubbed through at the edges
		["h_gilt", G, GILT_PLAIN, [[0.0, 0.36], [0.0, 0.5]]],
		["h_gilt", G, GILT_PLAIN, [[0.0, 0.5], [0.04, 0.53]]],
		["h_gilt", G, GILT_PEARL, [[0.04, 0.53], [0.065, 0.61], [0.11, 0.645], [0.155, 0.61], [0.18, 0.53]]],
		["h_paint", IVORY, 0.4, [[0.18, 0.53], [0.21, 0.52]]],
		["h_paint", IVORY, 1.0, [[0.21, 0.52], [0.32, 0.54], [0.44, 0.63], [0.53, 0.79], [0.57, 0.9]]],
		["h_paint", IVORY, 0.0, [[0.57, 0.9], [0.6, 0.93]]],
		["h_gilt", G, GILT_ROPE, [[0.6, 0.93], [0.625, 0.98], [0.67, 1.0], [0.715, 0.98], [0.74, 0.93]]],
		["h_paint", IVORY, 0.3, [[0.74, 0.93], [0.74, 0.87]]],
		["h_paint", IVORY, 1.0, [[0.74, 0.87], [0.82, 0.85], [0.9, 0.74], [0.93, 0.56]]],
		["h_gilt", G, GILT_PLAIN, [[0.93, 0.56], [0.96, 0.55], [0.975, 0.51], [0.97, 0.46]]],
		["h_paint", IVORY, 0.2, [[0.97, 0.46], [1.0, 0.42]]],
		["h_paint", IVORY, 1.0, [[1.0, 0.42], [1.0, 0.0]]],
	],
	"ebony": [   # black, two bands of it cut in ripples
		["h_gilt", G, GILT_PLAIN, [[0.0, 0.36], [0.0, 0.5]]],
		["h_gilt", G, GILT_PLAIN, [[0.0, 0.5], [0.035, 0.55], [0.08, 0.55]]],
		["h_wood", EBONY, 0.3, [[0.08, 0.55], [0.08, 0.6]]],
		["ripple", EBONY, 0.75, [[0.08, 0.6], [0.14, 0.655], [0.23, 0.66], [0.3, 0.62]], 0.0072],
		["h_wood", EBONY, 0.6, [[0.3, 0.62], [0.3, 0.58]]],
		["h_wood", EBONY, 1.0, [[0.3, 0.58], [0.5, 0.58]]],
		["h_wood", EBONY, 1.0, [[0.5, 0.58], [0.55, 0.64], [0.6, 0.76], [0.62, 0.88]]],
		["ripple", EBONY, 0.75, [[0.62, 0.88], [0.68, 0.96], [0.8, 0.975], [0.87, 0.9]], 0.0085],
		["h_wood", EBONY, 0.5, [[0.87, 0.9], [0.9, 0.84]]],
		["h_wood", EBONY, 1.0, [[0.9, 0.84], [0.955, 0.7], [0.97, 0.5], [0.97, 0.3]]],
		["h_wood", EBONY, 0.5, [[0.97, 0.3], [1.0, 0.26]]],
		["h_wood", EBONY, 1.0, [[1.0, 0.26], [1.0, 0.0]]],
	],
	"oak": [   # plain oak, waxed: a linen slip, one hollow and one round
		["h_paint", CREAM, 1.0, [[0.0, 0.36], [0.0, 0.46]]],
		["h_paint", CREAM, 1.0, [[0.0, 0.46], [0.12, 0.5]]],
		["h_wood", OAK, 0.4, [[0.12, 0.5], [0.12, 0.58]]],
		["h_wood", OAK, 0.4, [[0.12, 0.58], [0.16, 0.6]]],
		["h_wood", OAK, 1.0, [[0.16, 0.6], [0.28, 0.62], [0.4, 0.71], [0.47, 0.86]]],
		["h_wood", OAK, 0.3, [[0.47, 0.86], [0.5, 0.87]]],
		["h_wood", OAK, 1.0, [[0.5, 0.87], [0.53, 0.96], [0.66, 1.0], [0.82, 0.965], [0.93, 0.86], [0.985, 0.7]]],
		["h_wood", OAK, 0.5, [[0.985, 0.7], [1.0, 0.64]]],
		["h_wood", OAK, 1.0, [[1.0, 0.64], [1.0, 0.0]]],
	],
	"slip": [   # (what shows inside the driftwood boards)
		["h_wood", DRIFT_D, 0.6, [[0.0, 0.36], [0.0, 0.62]]],
		["h_wood", DRIFT_D, 0.6, [[0.0, 0.62], [0.2, 0.66]]],
	],
	"slim_gold": [
		["h_gilt", G, GILT_PLAIN, [[0.0, 0.36], [0.0, 0.55]]],
		["h_gilt", G, GILT_PEARL, [[0.0, 0.55], [0.03, 0.66], [0.09, 0.71], [0.15, 0.66], [0.18, 0.55]]],
		["h_gilt", G, GILT_PLAIN, [[0.18, 0.55], [0.28, 0.56], [0.4, 0.66], [0.5, 0.86]]],
		["h_gilt", G, GILT_ROPE, [[0.5, 0.86], [0.54, 0.97], [0.62, 1.0], [0.7, 0.97], [0.74, 0.86]]],
		["h_gilt", G, GILT_PLAIN, [[0.74, 0.86], [0.86, 0.8], [0.95, 0.62], [1.0, 0.36]]],
		["h_gilt", G, GILT_PLAIN, [[1.0, 0.36], [1.0, 0.0]]],
	],
	"slim_walnut": [
		["h_gilt", G, GILT_PLAIN, [[0.0, 0.36], [0.0, 0.58]]],
		["h_gilt", G, GILT_PLAIN, [[0.0, 0.58], [0.05, 0.66], [0.11, 0.64], [0.14, 0.58]]],
		["h_wood", WALNUT, 0.5, [[0.14, 0.58], [0.14, 0.66]]],
		["h_wood", WALNUT, 1.0, [[0.14, 0.66], [0.3, 0.68], [0.45, 0.78], [0.56, 0.93]]],
		["h_gilt", G, GILT_ROPE, [[0.56, 0.93], [0.59, 0.99], [0.65, 1.01], [0.71, 0.99], [0.74, 0.93]]],
		["h_wood", WALNUT, 0.9, [[0.74, 0.93], [0.86, 0.88], [0.95, 0.72], [1.0, 0.48]]],
		["h_wood", WALNUT, 1.0, [[1.0, 0.48], [1.0, 0.0]]],
	],
}


static func _frame(k: Dictionary, id: String) -> void:
	var spec: Array = FRAMES[id]
	var sz: Vector2 = spec[0]
	var style: String = spec[2]
	var standing := "standing" in id
	var d := 0.05 if standing else 0.1
	var fw := clampf(minf(sz.x, sz.y) * 0.13, 0.045, 0.1)
	var half := sz * 0.5 - Vector2(fw, fw)
	if standing:   # (leaning back on a strut, its foot on the ground)
		var xf := Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0, sz.y * 0.5 * cos(0.22) + 0.004, 0.03))
		FK.place(k, xf, func(kk: Dictionary) -> void:
			_framed(kk, Vector3(0, 0, -d * 0.5), half, fw, d, spec)
			var mid := Vector3(0, 0, -d * 0.5)
			for i in 4:
				if style == "slim_gold":
					_spray(kk, mid, half, fw, d, i, 1.0)
				else:
					_boss(kk, mid + Vector3((half.x + fw * 0.4) * (1.0 if i % 3 == 0 else -1.0), (half.y + fw * 0.4) * (1.0 if i < 2 else -1.0), d * 0.72), fw * 0.27, d * 0.26))
		_strut(k, xf, sz, d)
		return
	var mid := Vector3(0, sz.y * 0.5, -d * 0.5)
	_framed(k, mid, half, fw, d, spec)
	match style:
		"walnut", "gilded":
			for i in 4:
				_corner(k, mid, half, fw, d, i)
			if style == "gilded":   # (and a shell at the middle of each rail)
				for i in 4:
					var out: Vector3 = [Vector3.UP, Vector3.RIGHT, Vector3.DOWN, Vector3.LEFT][i]
					_cartouche(FK.s(k, "h_gilt"), mid + out * ((half.y if i % 2 == 0 else half.x) + fw * 0.34) + Vector3(0, 0, d * 0.6), out, fw * 0.62, d * 0.3)
		"cream":
			for i in 4:
				_spray(k, mid, half, fw, d, i, 1.35)
		"ebony":
			for i in 4:
				var s := Vector2(1.0 if i % 3 == 0 else -1.0, 1.0 if i < 2 else -1.0)
				_boss(k, mid + Vector3((half.x + fw * 0.4) * s.x, (half.y + fw * 0.4) * s.y, d * 0.57), fw * 0.3, d * 0.2)
		"oak":
			for i in 4:   # walnut keys let in across the mitres
				var s := Vector2(1.0 if i % 3 == 0 else -1.0, 1.0 if i < 2 else -1.0)
				for z: float in [0.26, 0.5]:
					var at := mid + Vector3((half.x + fw) * s.x, (half.y + fw) * s.y, d * z)
					plank(FK.s(k, "h_wood"), at + Vector3(-0.0021 * s.x, -0.011 * s.y, 0), Vector3(0.005, 0.0216, 0.0048), 0.0005, WALNUT.darkened(0.2), 1, 0.3 + z)
					plank(FK.s(k, "h_wood"), at + Vector3(-0.0135 * s.x, -0.0021 * s.y, 0), Vector3(0.0168, 0.005, 0.0048), 0.0005, WALNUT.darkened(0.2), 0, 0.3 + z)
		"drift":
			_driftwood(k, sz, fw, d)


static func _framed(k: Dictionary, mid: Vector3, half: Vector2, fw: float, d: float, spec: Array) -> void:
	var style: String = spec[2]
	_moulding(k, mid, half, fw, d, MOULDINGS["slip" if style == "drift" else style])
	_frame_back(k, mid, half, fw * (0.6 if style == "drift" else 1.0), d, {"drift": DRIFT, "oak": OAK, "slim_gold": OAK_D}.get(style, WALNUT.lightened(0.12)))
	_canvas(k, mid + Vector3(0, 0, d * 0.44), half + Vector2(0.002, 0.002), spec)


# Four weathered boards with rope lashed round their joints, and a shell washed up on one.
static func _driftwood(k: Dictionary, sz: Vector2, fw: float, d: float) -> void:
	var w := FK.s(k, "h_wood")
	var m := 0.0075   # (left for the rope)
	var bw := fw * 0.5 - 0.0062
	var hd := d * 0.5 - m
	var board := func(a: Vector3, b: Vector3, side: Vector3, seed: float, deep: float) -> void:
		var sts := []
		for i in 8:
			var t := i / 7.0
			var wob := 0.0022 * sin(t * 9.0 + seed * 40.0) + 0.0012 * sin(t * 23.0 + seed * 17.0)
			var end := 0.86 if i == 0 or i == 7 else 1.0
			sts.append([a.lerp(b, t) + side * wob * 0.7, (bw - 0.0015 - 0.0014 * sin(t * 13.0 + seed * 9.0)) * end, deep * (0.97 + 0.03 * sin(t * 7.0 + seed * 21.0)) * end, _col(DRIFT.lerp(DRIFT_D, 0.18 + 0.16 * sin(t * 5.0 + seed * 30.0)), 0.55)])
		TS._loft(w, sts, side, _col(DRIFT, 0.55), 0.24, 3, 16, Callable(), seed)
	for s: float in [-1.0, 1.0]:
		var y := sz.y * 0.5 + s * (sz.y * 0.5 - fw * 0.5)
		board.call(Vector3(-sz.x * 0.5 + 0.001, y, 0), Vector3(sz.x * 0.5 - 0.001, y, 0), Vector3.UP, 0.36 + 0.2 * s, hd)
		var x := s * (sz.x * 0.5 - fw * 0.5 - 0.012)
		board.call(Vector3(x, fw - 0.004, 0.0), Vector3(x, sz.y - fw + 0.004, 0.0), Vector3.RIGHT, 0.62 + 0.21 * s, hd * 0.93)
	var rope := FK.s(k, "x_rope")
	var hemp := _col(Color(0.8, 0.68, 0.47), 0.05)
	var r := 0.0036
	var hoop := func(c: Vector3, ax: Vector3, hw: float, dz: float, skew: float) -> void:   # (a turn of rope round a board: ax the way it is wide)
		var pts := []
		for q: Array in outline(hw * 2.0, dz * 2.0, 0.008, 2, 3):
			var p: Vector2 = q[0]
			pts.append(c + ax * p.x + Vector3(0, 0, p.y) + ax.cross(Vector3.BACK) * skew * p.x / hw)
		cord(rope, pts, r, hemp, ax.cross(Vector3.BACK), 5)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var x := sx * (sz.x * 0.5 - fw * 0.5 - 0.012)
			var y := sz.y * 0.5 + sy * (sz.y * 0.5 - fw * 0.5)
			for i in 3:
				hoop.call(Vector3(x, y - sy * (fw * 0.5 + 0.006 + i * r * 1.95), 0), Vector3.RIGHT, bw + r * 0.6, hd * 0.93 + r * 0.7, 0.002 * sx)
			for i in 3:
				hoop.call(Vector3(x - sx * (fw * 0.5 + 0.0055 + i * r * 1.95), y, 0), Vector3.UP, bw + r * 0.6, hd + r * 0.7, 0.002 * sy)
	# a scallop shell on the bottom board, and a smaller one leaning on it
	var sh := FK.s(k, "x_stoneware")
	_scallop(sh, Transform3D(Basis(Vector3.BACK, 0.3), Vector3(sz.x * 0.2, fw * 0.34, hd - 0.001)), 0.026, Color(0.93, 0.72, 0.6))
	_scallop(sh, Transform3D(Basis(Vector3.BACK, -0.5), Vector3(sz.x * 0.2 + 0.034, fw * 0.3, hd - 0.001)), 0.016, Color(0.94, 0.88, 0.78))


# A scallop lying on a face (+z), its hinge at the origin, opening up +y: ribbed, ringed, with its two little ears.
static func _scallop(st: SurfaceTool, xf: Transform3D, r: float, col: Color) -> void:
	FK.into(st, xf, func(t: SurfaceTool) -> void:
		skin(t, 5, 28, func(i: int, j: int) -> Array:
			var f := i / 5.0
			var a := lerpf(0.42, PI - 0.42, j / 28.0)
			var rib := 0.5 + 0.5 * cos(j * PI)
			var rr := r * f * (0.92 + 0.08 * sin(a) + 0.05 * rib * f)
			var up := r * 0.34 * sin(PI * minf(f * 0.62 + 0.2, 1.0)) * pow(sin((a - 0.42) / (PI - 0.84) * PI), 0.5) * (1.0 if f < 0.99 else 0.0)
			return [Vector3(cos(a) * rr, sin(a) * rr, up + r * 0.05 * rib * f + 0.0004), col.darkened(0.16 * (1.0 - rib) * f + 0.1 * float(i % 2)).lerp(Color.WHITE, 0.3 * (1.0 - f)), Vector2(j / 28.0, f)], Vector3.BACK, 0.4)
		for s: float in [-1.0, 1.0]:
			skin(t, 1, 1, func(i: int, j: int) -> Array:
				return [Vector3(s * r * (0.02 + 0.34 * j), r * (0.02 + 0.2 * i * (0.6 + 0.4 * j)), r * 0.12 * (1.0 - j) + 0.0004), col.lightened(0.15), Vector2(i, j)], Vector3.BACK, 0.4))


# A gilt boss: a ring of petals round a bead, on a face (+z).
static func _boss(k: Dictionary, at: Vector3, r: float, h: float) -> void:
	FK.into(FK.s(k, "h_gilt"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at), func(t: SurfaceTool) -> void:
		var low := _col(G.darkened(0.3), 0.0)
		var hi := _col(G, 0.0)
		FK.turn(t, [[r * 1.02, -h * 0.3, low], [r, h * 0.12, low], [r * 0.86, h * 0.42, hi], [r * 0.58, h * 0.36, low], [r * 0.42, h * 0.5, hi], [r * 0.36, h * 0.86], [r * 0.2, h * 1.02], [0.0, h * 1.08]], 36, 0.4,
				func(v: float, a: float) -> float: return 1.0 - 0.26 * pow(0.5 + 0.5 * cos(a * 6.0), 2.0) * smoothstep(0.75, 0.35, v)))


# A small spray of leaves over a mitre: one down each rail, one out to the corner, a bead where they meet.
static func _spray(k: Dictionary, mid: Vector3, half: Vector2, fw: float, d: float, i: int, big: float) -> void:
	var st := FK.s(k, "h_gilt")
	var sx := 1.0 if i % 3 == 0 else -1.0
	var sy := 1.0 if i < 2 else -1.0
	var c := mid + Vector3(sx * (half.x + fw * 0.44), sy * (half.y + fw * 0.44), d * 0.82)
	_leaf(st, c, Vector3(-sx, 0, 0), Vector3(0, -sy, 0), fw * 1.02 * big, fw * 0.4 * big, d * 0.15, 0.2, 10, 4)
	_leaf(st, c, Vector3(0, -sy, 0), Vector3(-sx, 0, 0), fw * 1.02 * big, fw * 0.4 * big, d * 0.15, 0.5, 10, 4)
	_leaf(st, c, Vector3(sx, sy, 0).normalized(), Vector3(sx, -sy, 0).normalized(), fw * 0.5, fw * 0.36, d * 0.1, 0.8, 8, 4)
	_leaf(st, c, Vector3(-sx, -sy, 0).normalized(), Vector3(sx, -sy, 0).normalized(), fw * 0.46, fw * 0.34, d * 0.02, 0.6, 8, 4)
	FK.into(st, Transform3D(Basis(), c + Vector3(0, 0, d * 0.07)), func(t: SurfaceTool) -> void:
		FK.egg(t, Vector3(fw * 0.1, fw * 0.1, d * 0.09), _col(G, 0.0), 5, 10, 0.6))


# A carved shell on a rail, opening along `out`, a leaf curling away on either side of it.
static func _cartouche(st: SurfaceTool, at: Vector3, out: Vector3, r: float, h: float) -> void:
	var side := out.cross(Vector3.BACK).normalized()
	for i in 9:
		var a := lerpf(-1.32, 1.32, i / 8.0)
		var dir := out * cos(a) + side * sin(a)
		var l := r * (0.84 + 0.16 * cos(a))
		var lift := func(f: float) -> Vector3: return at + dir * l * f + Vector3(0, 0, h * (0.35 + 0.65 * sin(PI * minf(f * 0.8 + 0.1, 1.0))))
		TS._loft(st, [[lift.call(0.1), r * 0.035, h * 0.22], [lift.call(0.6), r * 0.105, h * 0.3], [lift.call(0.92), r * 0.12, h * 0.26], [lift.call(1.03), r * 0.05, h * 0.1]],
				dir.cross(Vector3.BACK).normalized(), _col(G if i % 2 == 0 else G.darkened(0.12), 0.0), 1.0, 2, 7, Callable(), 0.2 + 0.07 * i)
	for s: float in [-1.0, 1.0]:
		_leaf(st, at + side * s * r * 0.3 - out * r * 0.05 + Vector3(0, 0, h * 0.35), side * s, out, r * 1.5, r * 0.55, h * 0.55, 0.3)
	FK.into(st, Transform3D(Basis(), at + Vector3(0, 0, h * 0.75)), func(t: SurfaceTool) -> void:
		FK.egg(t, Vector3(r * 0.17, r * 0.17, h * 0.42), _col(G, 0.0), 6, 12, 0.6))


# Behind a standing frame: a tapered strut on a brass hinge, a ribbon that stops it opening too far.
static func _strut(k: Dictionary, xf: Transform3D, sz: Vector2, d: float) -> void:
	var w := FK.s(k, "h_wood")
	var br := FK.s(k, "x_coin")
	var top: Vector3 = xf * Vector3(0, sz.y * 0.22, -d * 0.5 - 0.006)
	var foot := Vector3(0, 0.0, top.z - sz.y * 0.36)
	var dir := (top - foot).normalized()
	var wide := minf(0.07, sz.x * 0.2)
	var l := top.distance_to(foot)
	var back := Vector3.RIGHT.cross(dir)   # (out through the strut's front face)
	var bas := Basis(Vector3.RIGHT, dir, back)
	var cut := []   # its outline: narrow at the hinge, a waist, two feet with an arch between them
	for p: Array in [[-0.5, 0.0], [-0.44, 0.12], [-0.31, 0.4], [-0.27, 0.7], [-0.3, 0.985], [0.3, 0.985], [0.27, 0.7], [0.31, 0.4], [0.44, 0.12], [0.5, 0.0], [0.27, 0.0], [0.16, 0.055], [-0.16, 0.055], [-0.27, 0.0]]:
		cut.append(Vector2(p[0] * wide, p[1] * l))
	sawn(w, Transform3D(bas, foot + Vector3(0, 0.001, 0)), eased(cut, 0.004), 0.0052, 0.0018, WALNUT, 0.3, true)
	# the hinge: a leaf on the frame, one on the strut, the barrel between them, four screws
	var hx := wide * 0.42
	plank(br, xf * Vector3(0, sz.y * 0.22 + 0.0165, -d * 0.5 - 0.0006), Vector3(hx * 2.0, 0.021, 0.0018), 0.0005, BRASS, 0, 0.3, xf.basis)
	turned(br, top - Vector3(hx + 0.002, 0, 0) + back * -0.001, Vector3.RIGHT, [[0.0, 0.0, BRASS], [0.0036, 0.0], [0.0036, hx * 2.0 + 0.004], [0.0, hx * 2.0 + 0.004]], 10, 0.4, 1)
	plank(br, foot + dir * (l - 0.0165) + back * -0.0062, Vector3(hx * 2.0, 0.021, 0.0018), 0.0005, BRASS, 0, 0.6, bas)
	for s: float in [-1.0, 1.0]:
		nail(br, xf * Vector3(s * hx * 0.6, sz.y * 0.22 + 0.0175, -d * 0.5 - 0.0016), xf.basis * Vector3.FORWARD, 0.0032, BRASS.darkened(0.12))
		nail(br, foot + dir * (l - 0.0175) + back * -0.0072 + Vector3(s * hx * 0.6, 0, 0), -back, 0.0032, BRASS.darkened(0.12))
	# the ribbon
	var a: Vector3 = xf * Vector3(0, -sz.y * 0.26, -d * 0.5 + 0.001)
	var b := foot + dir * l * 0.34 + back * 0.004
	var rib := FK.s(k, "x_cloth")
	skin(rib, 8, 2, func(i: int, j: int) -> Array:
		var t := i / 8.0
		return [a.lerp(b, t) + Vector3((j - 1) * 0.0055, -0.012 * sin(PI * t), 0), Color(0.55, 0.13, 0.13), Vector2((j - 1) * 0.0055, t * a.distance_to(b))], Vector3.UP, 0.4)


# Everything built into `from`, corner for corner.
static func _pour(dst: SurfaceTool, from: SurfaceTool) -> void:
	var arr := from.commit_to_arrays()
	var g: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	for i in arr[Mesh.ARRAY_VERTEX].size():
		dst.set_smooth_group(int(g[i].x))
		dst.set_uv2(g[i])
		dst.set_uv(arr[Mesh.ARRAY_TEX_UV][i])
		dst.set_color(arr[Mesh.ARRAY_COLOR][i])
		dst.add_vertex(arr[Mesh.ARRAY_VERTEX][i])


# The profile swept round the opening, mitred at its corners.
static func _moulding(k: Dictionary, mid: Vector3, half: Vector2, fw: float, d: float, bands: Array) -> void:
	var outs := [Vector3.DOWN, Vector3.RIGHT, Vector3.UP, Vector3.LEFT]
	var runs := [Vector3.RIGHT, Vector3.UP, Vector3.LEFT, Vector3.DOWN]
	var corner := func(i: int, p: Vector2) -> Vector3:
		return mid + Vector3((-1.0 if i % 4 == 0 or i % 4 == 3 else 1.0) * (half.x + p.x), (-1.0 if i % 4 < 2 else 1.0) * (half.y + p.x), p.y)
	var across := 0.0
	for bi in bands.size():
		var bd: Array = bands[bi]
		var pts := []
		for q: Array in bd[3]:
			pts.append(Vector2(q[0] * fw, q[1] * d))
		if pts.size() > 3 and bd[0] != "ripple":
			pts = _curve2(pts, 3)
		var len := [0.0]
		for i in range(1, pts.size()):
			len.append(float(len[i - 1]) + (pts[i] as Vector2).distance_to(pts[i - 1]))
		var total: float = len[len.size() - 1]
		var gilt: bool = bd[0] == "h_gilt"
		var paint: bool = bd[0] == "h_paint"
		for side in 4:
			var st := FK.s(k, "h_gilt" if gilt else "h_wood")
			var sd := fposmod(0.17 + 0.23 * side, 1.0) + (PAINTED if paint else 0.0)
			if bd[0] == "ripple":   # (cut in waves along the rail, dying away at the band's edges)
				var a0: Vector3 = corner.call(side, pts[0])
				var a1: Vector3 = corner.call(side + 1, pts[0])
				var waves := int(roundf(a0.distance_to(a1) / float(bd[4])))
				var m := pts.size() - 1
				skin(st, waves * 2, m, func(i: int, j: int) -> Array:
					var t := i / float(waves * 2)
					var p: Vector3 = (corner.call(side, pts[j]) as Vector3).lerp(corner.call(side + 1, pts[j]), t)
					var hump := sin(PI * j / m)
					return [p + Vector3(0, 0, (0.0022 if i % 2 == 1 else 0.0) * hump), _col((bd[1] as Color).lightened(0.05 if i % 2 == 1 else 0.0), lerpf(1.0, bd[2], hump if i % 2 == 1 else 0.0)), Vector2((p - mid).dot(runs[side]), across + float(len[j]))], Vector3.BACK, sd)
				continue
			FK.grp(st, sd)
			for i in pts.size() - 1:
				var q := []
				for v: Array in [[side, i], [side + 1, i], [side + 1, i + 1], [side, i + 1]]:
					var p: Vector3 = corner.call(v[0], pts[v[1]])
					var al: float = (p - mid).dot(runs[side])
					var uv := Vector2(al * 0.1 / fw, lerpf(-1.0, 1.0, float(len[v[1]]) / total)) if gilt else Vector2(al, across + float(len[v[1]]))
					q.append([p, _col(bd[1], bd[2]), uv])
				var n: Vector2 = ((pts[i + 1] as Vector2) - pts[i]).orthogonal()
				n = -n if n.y < 0.0 or (is_zero_approx(n.y) and n.x < 0.0) else n
				if absf((pts[i + 1] as Vector2).x - (pts[i] as Vector2).x) < 0.12 * absf((pts[i + 1] as Vector2).y - (pts[i] as Vector2).y):   # (a step: up faces the picture, down faces out)
					n = Vector2(-1.0 if (pts[i + 1] as Vector2).y > (pts[i] as Vector2).y else 1.0, 0.0)
				FK.quad(st, q[0], q[1], q[2], q[3], (outs[side] as Vector3) * n.x + Vector3.BACK * n.y)
		across += total


static func _curve2(pts: Array, n: int) -> Array:
	var out := []
	for i in pts.size() - 1:
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var b: Vector2 = pts[mini(i + 2, pts.size() - 1)]
		for j in n:
			out.append((pts[i] as Vector2).cubic_interpolate(pts[i + 1], a, b, float(j) / n))
	out.append(pts[pts.size() - 1])
	return out


# A loop with a smooth curve through its places from q[a] to q[b], the rest left cornered.
static func _curve_loop(q: Array, a: int, b: int) -> Array:
	var out := q.slice(0, a)
	out.append_array(_curve2(q.slice(a, b + 1), 2))
	out.append_array(q.slice(b + 1))
	return out


# Behind: the rails' raw backs, a board let in between them, held by turned brass clips; a cord to hang it by.
static func _frame_back(k: Dictionary, mid: Vector3, half: Vector2, fw: float, d: float, wood: Color) -> void:
	var st := FK.s(k, "h_wood")
	var raw := _col(wood, 1.0)
	var at := func(h: Vector2, z: float) -> Array:
		return [mid + Vector3(-h.x, -h.y, z), mid + Vector3(h.x, -h.y, z), mid + Vector3(h.x, h.y, z), mid + Vector3(-h.x, h.y, z)]
	var lap := half + Vector2(0.012, 0.012)
	var ro: Array = at.call(half + Vector2(fw, fw), 0.0)
	var ri: Array = at.call(lap, 0.0)
	var rb: Array = at.call(lap, d * 0.2)
	for i in 4:
		var j := (i + 1) % 4
		var uv := func(p: Vector3) -> Vector2: return Vector2(p.x, p.y) if i % 2 == 0 else Vector2(p.y, p.x)
		FK.grp(st, 0.1 + 0.2 * i)
		FK.quad(st, [ro[i], raw, uv.call(ro[i])], [ro[j], raw, uv.call(ro[j])], [ri[j], raw, uv.call(ri[j])], [ri[i], raw, uv.call(ri[i])], Vector3.FORWARD)
		FK.grp(st, 0.1 + 0.2 * i)
		var inward: Vector3 = mid - ((ri[i] as Vector3) + (ri[j] as Vector3)) * 0.5
		FK.quad(st, [ri[i], raw, uv.call(ri[i])], [ri[j], raw, uv.call(ri[j])], [rb[j], raw, uv.call(rb[j])], [rb[i], raw, uv.call(rb[i])], Vector3(inward.x, inward.y, 0))
	FK.grp(st, 0.77)
	var bc := _col(OAK.darkened(0.15), 1.0)
	FK.quad(st, [rb[0], bc, _xy(rb[0])], [rb[1], bc, _xy(rb[1])], [rb[2], bc, _xy(rb[2])], [rb[3], bc, _xy(rb[3])], Vector3.FORWARD)


static func _xy(p: Vector3) -> Vector2:
	return Vector2(p.x, p.y)


# The canvas: one flat quad named Picture. Its UV is the place in the painting (u across, v up).
static func _canvas(k: Dictionary, c: Vector3, half: Vector2, spec: Array, bas := Basis()) -> void:
	var st := FK.s(k, "h_cloth:Picture")
	var mid: Vector2 = spec[3]
	var hv: float = spec[4] * 0.5
	var hu := hv * half.x / half.y * (1.2 if spec[1] == "angel" else 1.0)   # (her portrait is 5 wide to 6 high, the rest square)
	if hu > 0.5:
		hv *= 0.5 / hu
		hu = 0.5
	mid = Vector2(clampf(mid.x, hu, 1.0 - hu), clampf(mid.y, hv, 1.0 - hv))
	FK.grp(st)
	var q := []
	for p: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		q.append([c + bas * Vector3(p.x * half.x, p.y * half.y, 0), Color(0.6, 0.62, 0.5), mid + p * Vector2(hu, hv)])
	FK.quad(st, q[0], q[1], q[2], q[3], bas.z)


# Carved leaves over a mitred corner: a flower on the joint, a long leaf and a short one curling off it down each rail.
static func _corner(k: Dictionary, mid: Vector3, half: Vector2, fw: float, d: float, i: int) -> void:
	var st := FK.s(k, "h_gilt")
	var sx := -1.0 if i == 0 or i == 3 else 1.0
	var sy := -1.0 if i < 2 else 1.0
	var c := mid + Vector3(sx * (half.x + fw * 0.52), sy * (half.y + fw * 0.52), d * 0.845)
	for way: Vector3 in [Vector3(-sx, 0, 0), Vector3(0, -sy, 0)]:
		var other := Vector3(0, -sy, 0) if way.x != 0.0 else Vector3(-sx, 0, 0)
		_leaf(st, c + way * fw * 0.18, way, other, fw * 1.7, fw * 0.62, d * 0.15, 0.2)
		_leaf(st, c + way * fw * 0.16 + other * fw * 0.1, (way + other * 0.34).normalized(), other, fw * 0.78, fw * 0.36, d * 0.15, 0.5)
		_leaf(st, c + way * fw * 0.16 - other * fw * 0.1, (way - other * 0.34).normalized(), other, fw * 0.78, fw * 0.36, d * 0.14, 0.7)
	for j in 6:   # the flower
		var a := TAU * j / 6.0 + 0.26
		var dir := Vector3(cos(a), sin(a), 0)
		_leaf(st, c + dir * fw * 0.05 + Vector3(0, 0, d * 0.05), dir, Vector3(-dir.y, dir.x, 0), fw * 0.32, fw * 0.24, d * 0.13, 0.3)
	FK.into(st, Transform3D(Basis(), c + Vector3(0, 0, d * 0.1)), func(t: SurfaceTool) -> void:
		FK.egg(t, Vector3(fw * 0.095, fw * 0.095, d * 0.075), _col(G, 0.0), 5, 10, 0.6))


# One carved leaf lying on a face (+z), from `at` along `way`: lobed edges, a deep midrib, its tip curling up.
static func _leaf(st: SurfaceTool, at: Vector3, way: Vector3, side: Vector3, l: float, wd: float, h: float, seed: float, rows := 14, cols := 6) -> void:
	var s := way.cross(Vector3.BACK).normalized()
	if s.dot(side) < 0.0:
		s = -s
	var hand := way.cross(s).z > 0.0
	FK.sheet(st, rows, cols, func(i: int, j: int) -> Array:
		var t := float(i) / rows
		var x := 2.0 * j / cols - 1.0
		var lobe := 0.7 + 0.3 * pow(absf(sin(t * PI * 3.5)), 0.7)
		var hw := wd * 0.5 * pow(sin(PI * pow(clampf(t * 0.94 + 0.06, 0.0, 1.0), 0.72)), 0.8) * lobe
		var bow := l * 0.05 * sin(t * PI * 1.3)
		var z := h * (0.62 * sin(PI * minf(t * 0.8 + 0.18, 1.0)) + 0.75 * pow(t, 5.0)) * (1.0 - 0.85 * x * x) - h * 0.2 * exp(-pow(x / 0.2, 2.0)) * (1.0 - t)
		var low := absf(x) * 0.35 + 0.3 * exp(-pow(x / 0.2, 2.0)) * (1.0 - t)
		return [at + way * l * t + s * (x * hw + bow) + Vector3(0, 0, z - h * 0.12), _col(G.darkened(0.55 * low), 0.0), Vector2(l * t, x)], hand, seed)


# ---------------------------------------------------------------- 62: wall shelves

# A top of boards laid side by side along x, a groove between them, under one moulded edge: `at` the middle of its top face,
# size x by z. edge: bands [[[in from the edge, down from the top], ...], ...], each a smooth curve, from the top's rim to
# its underside. ends: how wide the boards across its two ends are (0: none, so the edge there is sawn ends).
static func top_board(st: SurfaceTool, at: Vector3, size: Vector2, edge: Array, boards: int, col: Color, seed := 0.1, ends := 0.0) -> void:
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var rim: float = edge[0][0][0]
	var g := 0.0016
	var laid := []   # [x0, x1, z0, z1, along x, seed, neighbours at -x, +x, -z, +z]
	var bx := hx - (ends if ends > 0.0 else rim)
	for i in boards:
		var z0 := lerpf(-hz, hz, float(i) / boards) if i > 0 else -hz + rim
		var z1 := lerpf(-hz, hz, float(i + 1) / boards) if i < boards - 1 else hz - rim
		laid.append([-bx, bx, z0, z1, true, fposmod(seed + i * 0.377, 1.0), ends > 0.0, ends > 0.0, i > 0, i < boards - 1])
	if ends > 0.0:
		laid.append([-hx + rim, -bx, -hz + rim, hz - rim, false, fposmod(seed + 0.51, 1.0), false, true, false, false])
		laid.append([bx, hx - rim, -hz + rim, hz - rim, false, fposmod(seed + 0.83, 1.0), true, false, false, false])
	for b: Array in laid:
		var c := func(x: float, z: float, dn: float, al: float) -> Array:
			return [at + Vector3(x, -dn, z), _col(col if dn == 0.0 else col.darkened(0.35), al), Vector2(x, z) if b[4] else Vector2(z, x)]
		var x0: float = b[0] + (g if b[6] else 0.0)
		var x1: float = b[1] - (g if b[7] else 0.0)
		var z0: float = b[2] + (g if b[8] else 0.0)
		var z1: float = b[3] - (g if b[9] else 0.0)
		FK.grp(st, b[5])
		FK.quad(st, c.call(x0, z0, 0.0, 1.0), c.call(x1, z0, 0.0, 1.0), c.call(x1, z1, 0.0, 1.0), c.call(x0, z1, 0.0, 1.0), Vector3.UP)
		for e: Array in [[b[6], Vector2(x0, z0), Vector2(x0, z1), Vector2(-g, 0), Vector3(-1, 0.6, 0)], [b[7], Vector2(x1, z0), Vector2(x1, z1), Vector2(g, 0), Vector3(1, 0.6, 0)],
				[b[8], Vector2(x0, z0), Vector2(x1, z0), Vector2(0, -g), Vector3(0, 0.6, -1)], [b[9], Vector2(x0, z1), Vector2(x1, z1), Vector2(0, g), Vector3(0, 0.6, 1)]]:
			if e[0]:
				var p: Vector2 = e[1]
				var q: Vector2 = e[2]
				var o: Vector2 = e[3]
				FK.grp(st, b[5])
				FK.quad(st, c.call(p.x, p.y, 0.0, 0.3), c.call(q.x, q.y, 0.0, 0.3), c.call(q.x + o.x, q.y + o.y, g * 1.5, 1.0), c.call(p.x + o.x, p.y + o.y, g * 1.5, 1.0), e[4])
	# the edge, mitred round the corners
	var run := 0.0
	var low := Vector2.ZERO
	for bi in edge.size():
		var pts := []
		for q: Array in edge[bi]:
			pts.append(Vector2(q[0], q[1]))
		if pts.size() > 2:
			pts = _curve2(pts, 2)
		for side in 4:
			var ln := hx if side % 2 == 0 else hz
			var other := hz if side % 2 == 0 else hx
			var way: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][side]
			var al: Vector3 = [Vector3.RIGHT, Vector3.BACK, Vector3.RIGHT, Vector3.BACK][side]
			var cuts := [[-1.0, 1.0, side % 2 == 1 and ends == 0.0, fposmod(seed + (boards - 1) * 0.377 * (1.0 if side == 0 else 0.0), 1.0)]]
			if ends > 0.0 and side % 2 == 0:   # (long grain between the end boards, their sawn ends either side)
				var f := (hx - ends) / hx
				cuts = [[-1.0, -f, true, fposmod(seed + 0.51, 1.0)], [-f, f, false, cuts[0][3]], [f, 1.0, true, fposmod(seed + 0.83, 1.0)]]
			for ct: Array in cuts:
				FK.grp(st, ct[3])
				var r := run
				for i in pts.size() - 1:
					var a: Vector2 = pts[i]
					var b: Vector2 = pts[i + 1]
					var r2 := r + a.distance_to(b)
					var c := func(t: float, p: Vector2, v: float) -> Array:
						var s := t * ln
						if absf(t) > 0.999:
							s = signf(t) * (ln - p.x)
						return [at + al * s + way * (other - p.x) + Vector3(0, -p.y, 0), _col(col, 0.35 if i == 0 and bi == 0 else (0.7 if pts.size() > 2 else 1.0)), Vector2(v - 100.0, s) if ct[2] else Vector2(s, v)]
					var n := Vector2(b.y - a.y, b.x - a.x)   # (out, up: down the face it looks out; going in, it looks down; coming out, up)
					var out := way * n.x + Vector3(0, -n.y, 0)
					FK.quad(st, c.call(ct[0], a, r), c.call(ct[1], a, r), c.call(ct[1], b, r2), c.call(ct[0], b, r2), out)
					r = r2
		for i in pts.size() - 1:
			run += (pts[i] as Vector2).distance_to(pts[i + 1])
		low = pts[pts.size() - 1]
	FK.grp(st, seed)
	var u := _col(col.darkened(0.12), 1.0)
	var x := hx - low.x
	var z := hz - low.x
	FK.quad(st, [at + Vector3(-x, -low.y, -z), u, Vector2(-x, -z)], [at + Vector3(x, -low.y, -z), u, Vector2(x, -z)], [at + Vector3(x, -low.y, z), u, Vector2(x, z)], [at + Vector3(-x, -low.y, z), u, Vector2(-x, z)], Vector3.DOWN)


# An eased top edge over a hollow, th thick.
static func ogee(th: float) -> Array:
	return [[[0.0045, 0.0], [0.0012, 0.0012], [0.0, 0.0045]], [[0.0, 0.0045], [0.0, th * 0.42]], [[0.0, th * 0.42], [th * 0.09, th * 0.42]],
			[[th * 0.09, th * 0.42], [th * 0.12, th * 0.6], [th * 0.26, th * 0.76], [th * 0.46, th * 0.82]], [[th * 0.46, th * 0.82], [th * 0.5, th * 0.86], [th * 0.5, th]]]


static func _shelf(k: Dictionary, id: String) -> void:
	var W := 1.5 if "big" in id or "large" in id else 0.75
	var D := 0.38
	var w := FK.s(k, "h_wood")
	if "shelf_A" in id:   # a moulded board on two forged brackets
		top_board(w, Vector3(0, 0.3, 0), Vector2(W, D), ogee(0.045), 2, OAK, 0.2 if W > 1.0 else 0.6)
		for s: float in [-1.0, 1.0]:
			_bracket(k, s * (W * 0.5 - 0.16), D)
		return
	# a ledge housed between two shaped ends, its tenons wedged through them, and a shaped back
	top_board(w, Vector3(0, 0.045, -0.001), Vector2(W - 0.06, D - 0.006), ogee(0.045), 2, OAK, 0.35 if W > 1.0 else 0.75)
	var cut := []
	for p: Array in [[0.0, -0.19], [0.0, 0.19], [0.03, 0.19], [0.07, 0.19], [0.1, 0.186], [0.128, 0.172], [0.152, 0.15], [0.178, 0.131], [0.208, 0.123], [0.24, 0.125],
			[0.268, 0.129], [0.294, 0.122], [0.314, 0.1], [0.324, 0.07], [0.3215, 0.035], [0.312, 0.0], [0.304, -0.05], [0.3, -0.1], [0.3, -0.19]]:
		cut.append(Vector2(p[0], p[1]))
	for s: float in [-1.0, 1.0]:
		var x := s * (W * 0.5 - 0.0205)
		sawn(w, Transform3D(Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT), Vector3(x, 0, 0)), eased(_curve_loop(cut, 6, 16), 0.007), 0.0195, 0.0032, OAK_D, 0.35 + 0.2 * s)
		for z: float in [-0.1, 0.1]:   # the tenons, sawn off flush, a wedge driven in each
			plank(w, Vector3(s * (W * 0.5 - 0.005), 0.0235, z), Vector3(0.01, 0.024, 0.07), 0.0012, OAK.lightened(0.05), 0, 0.4 + z + 0.2 * s)
			plank(w, Vector3(s * (W * 0.5 - 0.0045), 0.0235, z), Vector3(0.0098, 0.0225, 0.0042), 0.0006, WALNUT, 0, 0.7 + z)
		# (a rosette carved in the roll of the end, on both its faces)
		for o: float in [-1.0, 1.0]:
			_round_carving(w, Vector3(x + o * 0.0192, 0.284, 0.083), Vector3(o, 0, 0), 0.027, OAK_D)
	var back := []
	var hx := W * 0.5 - 0.038
	for i in 21:
		var t := lerpf(-1.0, 1.0, i / 20.0)
		back.append(Vector2(t * (hx - 0.004), 0.098 + 0.034 * exp(-pow(t / 0.2, 2.0)) + 0.02 * smoothstep(0.72, 1.0, absf(t)) - 0.008 * exp(-pow((absf(t) - 0.42) / 0.16, 2.0))))
	back.append_array([Vector2(hx, 0.044), Vector2(-hx, 0.044)])
	sawn(w, Transform3D(Basis(), Vector3(0, 0, -D * 0.5 + 0.0145)), eased(back, 0.007), 0.0125, 0.003, OAK, 0.55)
	_fan(w, Vector3(0, 0.083, -D * 0.5 + 0.0265), 0.036, OAK)


# A flower carved in a round, standing just proud of a face that looks along `out`.
static func _round_carving(st: SurfaceTool, at: Vector3, out: Vector3, r: float, col: Color) -> void:
	var d := out.normalized()
	var x := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.UP).normalized()
	FK.into(st, Transform3D(Basis(x, d, x.cross(d)), at), func(t: SurfaceTool) -> void:
		bent(t, func(q: SurfaceTool) -> void:
			FK.turn(q, [[r, -0.0006, _col(col, 0.7)], [r * 0.97, 0.0022, _col(col, 0.2)], [r * 0.86, 0.0024, _col(col, 0.2)], [r * 0.8, 0.0006, _col(col.darkened(0.3), 1.0)]], 24, 0.3)
			FK.turn(q, [[r * 0.8, 0.0006, _col(col.darkened(0.35), 1.0)], [r * 0.7, 0.0024, _col(col, 0.4)], [r * 0.4, 0.0032, _col(col, 0.6)], [r * 0.22, 0.0012, _col(col.darkened(0.3), 1.0)], [r * 0.2, 0.0034, _col(col, 0.4)], [0.0, 0.0044]], 36, 0.6,
					func(v: float, a: float) -> float: return 1.0 - 0.2 * pow(0.5 + 0.5 * cos(a * 6.0), 1.5) * smoothstep(0.75, 0.2, v) * smoothstep(0.0, 0.1, v + 0.05)),
				func(p: Vector3, _u: Vector2, c: Color) -> Array: return [p, Vector2(p.x, p.z), c]))


# A forged bracket under a shelf whose underside is at y 0.255: a bar up the wall with a leaf for a foot, an arm, and
# between them one long scroll rolled up tight at both ends, bound to them with collars.
static func _bracket(k: Dictionary, x: float, D: float) -> void:
	var st := FK.s(k, "x_iron")
	var c := Color(0.21, 0.205, 0.21, 0.35)
	var hi := Color(0.26, 0.255, 0.26, 0.0)
	var zb := -D * 0.5
	var bar := []
	for p: Array in [[0.0, 0.02], [0.006, 0.029], [0.0125, 0.043], [0.0135, 0.055], [0.009, 0.066], [0.0062, 0.074], [0.0095, 0.082], [0.0118, 0.092], [0.012, 0.14], [0.012, 0.2], [0.012, 0.249], [0.0085, 0.2535],
			[-0.0085, 0.2535], [-0.012, 0.249], [-0.012, 0.2], [-0.012, 0.14], [-0.0118, 0.092], [-0.0095, 0.082], [-0.0062, 0.074], [-0.009, 0.066], [-0.0135, 0.055], [-0.0125, 0.043], [-0.006, 0.029]]:
		bar.append(Vector2(p[0], p[1]))
	sawn(st, Transform3D(Basis(), Vector3(x, 0, zb + 0.0045)), bar, 0.0042, 0.0014, c, 0.2)
	# (the arm, drawn out thin at its end)
	TS._loft(st, [[Vector3(x, 0.2505, zb + 0.004), 0.0105, 0.0042], [Vector3(x, 0.2505, 0.05), 0.0105, 0.0042], [Vector3(x, 0.2505, 0.145), 0.0085, 0.0038], [Vector3(x, 0.2495, 0.168), 0.004, 0.0028]], Vector3.RIGHT, c, 0.24, 2, 12, Callable(), 0.4)
	var pts := []
	var rad := []
	var a0 := Vector2(zb + 0.05, 0.128)
	var a1 := Vector2(0.092, 0.2075)
	var r := 0.0375
	for i in 19:   # unrolling from the wall...
		var t := i / 18.0
		var a := PI - TAU * 1.2 * (1.0 - t)
		var rr := lerpf(0.0085, r, pow(t, 1.15))
		pts.append(Vector3(x, a0.y + sin(a) * rr, a0.x + cos(a) * rr))
		rad.append(Vector2(0.0085, lerpf(0.0022, 0.0036, t)))
	var p0 := a0 + Vector2(-r, 0)
	var p1 := a1 + Vector2(r, 0)
	for i in range(1, 12):   # ...down, out and up to the arm...
		var q := p0.bezier_interpolate(p0 + Vector2(0, -0.085), p1 + Vector2(0, -0.13), p1, i / 12.0)
		pts.append(Vector3(x, q.y, q.x))
		rad.append(Vector2(0.0095, 0.004))
	for i in 19:   # ...and rolled up again
		var t := i / 18.0
		var a := TAU * 1.2 * t
		var rr := lerpf(r, 0.0085, pow(t, 0.87))
		pts.append(Vector3(x, a1.y + sin(a) * rr, a1.x + cos(a) * rr))
		rad.append(Vector2(0.0085, lerpf(0.0036, 0.0022, t)))
	FK.sweep(st, pts, rad, c, 8, 0.3, Vector3.RIGHT)
	for a: Vector2 in [a0, a1]:   # (a stud in the eye of each roll)
		turned(st, Vector3(x - 0.0095, a.y, a.x), Vector3.RIGHT, [[0.0, 0.0, hi], [0.0045, 0.0008], [0.0066, 0.0045], [0.0066, 0.0145], [0.0045, 0.0182], [0.0, 0.019]], 10, 0.5, 1)
	# a tendril off the scroll into the corner
	var tp := []
	var tr := []
	for i in 15:
		var t := i / 14.0
		var a := lerpf(-0.75, TAU * 0.92, t)
		var rr := lerpf(0.032, 0.0075, t)
		tp.append(Vector3(x, 0.2 + sin(a) * rr, -0.052 + cos(a) * rr))
		tr.append(Vector2(0.0062, lerpf(0.003, 0.002, t)))
	tp.push_front(Vector3(x, 0.1225, -0.046))
	tr.push_front(Vector2(0.0062, 0.003))
	tp.push_front(Vector3(x, 0.083, -0.082))
	tr.push_front(Vector2(0.0062, 0.003))
	FK.sweep(st, tp, tr, c, 7, 0.6, Vector3.RIGHT)
	# collars, and the screws in the wall
	plank(st, Vector3(x, a0.y - 0.004, zb + 0.0085), Vector3(0.0275, 0.012, 0.0172), 0.0022, hi, 0, 0.5)
	plank(st, Vector3(x, 0.2488, a1.x), Vector3(0.0235, 0.0115, 0.012), 0.0022, hi, 2, 0.5)
	for y: float in [0.05, 0.16, 0.222]:
		nail(st, Vector3(x, y, zb + 0.0087), Vector3.BACK, 0.0056, hi)


# ---------------------------------------------------------------- 64: tables

# A panel facing +z of xf, w by h: rings of one board stepping in and up or down, steps [[in from the edge, height, how
# worn there (alpha)?], ...], the last one's middle filled.
static func panel(st: SurfaceTool, xf: Transform3D, w: float, h: float, steps: Array, col: Color, seed := 0.3, up_grain := false) -> void:
	var c := func(s: Array, i: int, al: float) -> Array:
		var p := Vector2((w * 0.5 - s[0]) * (1.0 if i == 1 or i == 2 else -1.0), (h * 0.5 - s[0]) * (1.0 if i > 1 else -1.0))
		return [xf * Vector3(p.x, p.y, s[1]), _col(col, al), (Vector2(p.y, p.x + s[1]) if up_grain else Vector2(p.x, p.y + s[1]))]
	for n in steps.size() - 1:
		var a: Array = steps[n]
		var b: Array = steps[n + 1]
		var din: float = b[0] - a[0]
		var up: float = b[1] - a[1]
		for i in 4:
			var j := (i + 1) % 4
			var way: Vector3 = [Vector3.DOWN, Vector3.RIGHT, Vector3.UP, Vector3.LEFT][i]
			FK.grp(st, seed)
			FK.quad(st, c.call(a, i, a[2] if a.size() > 2 else 1.0), c.call(a, j, a[2] if a.size() > 2 else 1.0), c.call(b, j, b[2] if b.size() > 2 else 1.0), c.call(b, i, b[2] if b.size() > 2 else 1.0), xf.basis * (way * up + Vector3.BACK * din))
	var e: Array = steps[steps.size() - 1]
	FK.grp(st, seed)
	FK.quad(st, c.call(e, 0, 1.0), c.call(e, 1, 1.0), c.call(e, 2, 1.0), c.call(e, 3, 1.0), xf.basis.z)


# A turned brass knob on a rosette, standing out of a face (+z).
static func knob(k: Dictionary, at: Vector3, r := 0.02) -> void:
	turned(FK.s(k, "x_coin"), at, Vector3.BACK, [[r * 1.15, -0.001, BRASS.darkened(0.2)], [r * 1.12, r * 0.12, BRASS], [r * 0.86, r * 0.2], [r * 0.5, r * 0.26, BRASS.darkened(0.25)], [r * 0.38, r * 0.6], [r * 0.5, r * 0.82, BRASS],
			[r * 0.94, r * 1.12], [r, r * 1.45], [r * 0.78, r * 1.78], [r * 0.4, r * 1.9], [0.0, r * 1.93]], 14, 0.4)


# A drawer front let into a face whose plane is z at c, a shadow round it, a sunk frame and a raised field; knobs at kx,
# a keyhole plate between them.
static func drawer(k: Dictionary, c: Vector3, w: float, h: float, kx: Array, r: float, out := 0.02, key := true) -> void:
	var st := FK.s(k, "h_wood")
	var f := minf(h * 0.13, 0.03)
	var seed := fposmod(c.x * 3.1 + c.y * 7.7 + 0.21, 1.0)
	plank(st, c + Vector3(0, 0, 0.0004), Vector3(w + 0.007, h + 0.007, 0.0016), 0.0002, OAK_D.darkened(0.72), 0, 0.5)
	panel(st, Transform3D(Basis(), c), w, h, [[0.0, 0.0], [0.0, out - 0.003], [0.003, out, 0.1], [f * 0.55, out, 0.9], [f * 0.55 + 0.0015, out - 0.003, 0.2], [f * 0.8, out - 0.0035, 1.0], [f, out - 0.0045], [f * 2.0, out + 0.0015, 0.3], [f * 2.0 + 0.002, out + 0.0022, 0.2]],
			OAK.lightened(0.03), seed)
	for x: float in kx:
		knob(k, c + Vector3(x, 0, out + 0.002), r)
	if key:
		var br := FK.s(k, "x_coin")
		var at := c + Vector3(0, h * 0.02, out + 0.0022)
		FK.into(br, Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(1.0, 1.55, 1.0)), at), func(t: SurfaceTool) -> void:
			FK.turn(t, [[0.0105, 0.0, BRASS.darkened(0.2)], [0.0102, 0.0014, BRASS], [0.0085, 0.0022], [0.0072, 0.0016, BRASS.darkened(0.2)], [0.0, 0.0016, BRASS]], 20, 0.6))
		var dark := FK.s(k, "x_iron")
		turned(dark, at + Vector3(0, 0.0032, 0.0014), Vector3.BACK, [[0.0027, 0.0, Color(0.05, 0.04, 0.04, 1.0)], [0.0027, 0.0005], [0.0, 0.0005]], 10, 0.4, 1)
		plank(dark, at + Vector3(0, -0.002, 0.0016), Vector3(0.0026, 0.0095, 0.0006), 0.0001, Color(0.05, 0.04, 0.04, 1.0), 1)


# A table's leg between two heights: a ball foot (or a plain ring), a long taper, a bulb between rings.
static func _table_leg(st: SurfaceTool, at: Vector3, h: float, r: float, seed: float, foot := true, dir := Vector3.UP) -> void:
	var d := _col(OAK_D, 1.0)
	var hi := _col(OAK_D.lightened(0.06), 0.4)
	var prof := [[0.0, 0.0, d], [r * 0.5, 0.0], [r * 0.7, 0.012], [r * 0.72, 0.032], [r * 0.48, 0.054, hi], [r * 0.64, 0.063, hi], [r * 0.46, 0.074, d]] if foot else [[r, 0.0, hi], [r, h * 0.06, hi], [r * 0.62, h * 0.12, d]]
	if h > 0.2:
		prof.append_array([[r * 0.56, h * 0.34], [r * 0.76, h * 0.58]])
	prof.append_array([[r * 0.9, h * 0.68], [r * 0.6, h * 0.76], [r * 0.94, h * 0.79, hi], [r * 0.94, h * 0.81, hi], [r * 0.58, h * 0.84, d], [r * 0.84, h * 0.9], [r * 0.66, h * 0.95], [r, h * 0.975, hi], [r, h, hi]])
	turned(st, at, dir, prof, 16, seed, 2)


# A rail under a table's top, l long and h deep, facing +z of xf (the middle of its upper edge at xf's origin): its lower
# edge cut up in a long curve between two brackets, a drop in the middle with a fan carved on it.
static func _apron(st: SurfaceTool, xf: Transform3D, l: float, h: float, seed: float, fan: bool) -> void:
	var q := [Vector2(l * 0.5, 0), Vector2(-l * 0.5, 0)]
	for i in 29:
		var t := lerpf(-1.0, 1.0, i / 28.0)
		var e := (1.0 - absf(t)) * l * 0.5
		var deep := 0.6 + 0.4 * (1.0 - smoothstep(0.02, 0.11, e)) + 0.05 * exp(-pow((e - 0.13) / 0.02, 2.0))
		if fan:
			deep += 0.4 * exp(-pow(t * l * 0.5 / 0.052, 2.0)) - 0.06 * exp(-pow((absf(t) * l * 0.5 - 0.1) / 0.03, 2.0))
		q.append(Vector2(t * l * 0.5, -h * deep))
	sawn(st, xf, q, 0.0115, 0.0025, OAK, seed)
	if fan:
		FK.into(st, xf, func(t: SurfaceTool) -> void: _fan(t, Vector3(0, -h * 0.72, 0.0112), h * 0.36, OAK))


static func _table(k: Dictionary, id: String) -> void:
	var w := FK.s(k, "h_wood")
	var kind := id.trim_prefix("furniture/table_")
	var sz: Vector3 = {"low": Vector3(1.8, 0.38, 1.12), "medium": Vector3(1.5, 0.75, 1.5), "medium_long": Vector3(2.25, 0.75, 1.5), "small": Vector3(0.75, 0.75, 0.75)}[kind]
	var low := kind == "low"
	var tt := 0.05 if low else 0.06
	var boards: int = {"low": 5, "medium": 7, "medium_long": 7, "small": 4}[kind]
	top_board(w, Vector3(0, sz.y, 0), Vector2(sz.x, sz.z), ogee(tt), boards, OAK, 0.13, {"medium": 0.135, "medium_long": 0.16}.get(kind, 0.0))
	var lx := sz.x * 0.5 - (0.1 if low else 0.08)
	var lz := sz.z * 0.5 - (0.1 if low else 0.08)
	var y := sz.y - tt   # (the underside of its top)
	var r := 0.044 if low else 0.036
	var bh := 0.085 if low else 0.115   # (the square block its rails are let into)
	for sx: float in [-1.0, 1.0]:
		for sz2: float in [-1.0, 1.0]:
			var at := Vector3(sx * lx, 0, sz2 * lz)
			var seed := 0.5 + 0.2 * sx + 0.11 * sz2
			plank(w, at + Vector3(0, y - bh * 0.5 + 0.001, 0), Vector3(r * 2.0, bh, r * 2.0), 0.0045, OAK_D, 1, seed)
			if low:
				plank(w, at + Vector3(0, 0.1, 0), Vector3(r * 1.9, 0.062, r * 1.9), 0.0045, OAK_D, 1, seed)
				turned(w, at, Vector3.UP, [[0.0, 0.0, _col(OAK_D, 1.0)], [r * 0.55, 0.0], [r * 0.86, 0.014], [r * 0.9, 0.034], [r * 0.6, 0.058], [r * 0.9, 0.07, _col(OAK_D, 0.4)]], 16, seed, 2)
				_table_leg(w, at + Vector3(0, 0.131, 0), y - bh - 0.131, r, seed, false)
			else:
				_table_leg(w, at, y - bh, r, seed)
			for o: Vector3 in [Vector3(sx, 0, 0), Vector3(0, 0, sz2)]:   # pegs through the tenons
				for dy: float in [0.03, bh - 0.03]:
					var side := Vector3(o.z, 0, o.x) * r * 0.34
					turned(w, at + Vector3(0, y - dy, 0) + o * (r - 0.0004) + side, o, [[0.0052, -0.002, _col(OAK.lightened(0.12), 0.6)], [0.0052, 0.001], [0.0, 0.002]], 8, 0.9, 1)
	for s: float in [-1.0, 1.0]:
		if not (kind == "small" and s > 0.0):
			_apron(w, Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(0, y, s * (lz + r * 0.35))), (lx - r) * 2.0 + 0.008, bh - 0.012, 0.33 + 0.2 * s, true)
		_apron(w, Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * (lx + r * 0.35), y, 0)), (lz - r) * 2.0 + 0.008, bh - 0.012, 0.61 + 0.2 * s, kind == "medium" or kind == "medium_long")
	if kind == "small":   # (a drawer in its front)
		var fz := lz + r * 0.35
		plank(w, Vector3(0, y - 0.0515, fz), Vector3((lx - r) * 2.0 + 0.008, 0.103, 0.023), 0.0025, OAK, 0, 0.4)
		drawer(k, Vector3(0, y - 0.0515, fz + 0.0113), 0.4, 0.074, [0.0], 0.0125, 0.011, false)
	if low:   # a slatted shelf on rails between the legs, walnut keys across the seams of its top
		for s: float in [-1.0, 1.0]:
			plank(w, Vector3(s * lx, 0.092, 0), Vector3(0.03, 0.04, (lz - r) * 2.0 + 0.01), 0.003, OAK_D, 2, 0.3 + 0.1 * s)
			plank(w, Vector3(0, 0.092, s * lz), Vector3((lx - r) * 2.0 + 0.01, 0.04, 0.03), 0.003, OAK_D, 0, 0.6 + 0.1 * s)
		for i in 6:
			plank(w, Vector3(0, 0.1085, (i - 2.5) * 0.135), Vector3(lx * 2.0 + 0.045, 0.013, 0.121), 0.0025, OAK, 0, fposmod(0.17 + i * 0.31, 1.0))
		var key := []
		for p: Vector2 in [Vector2(-0.034, -0.017), Vector2(0.0, -0.0075), Vector2(0.034, -0.017), Vector2(0.034, 0.017), Vector2(0.0, 0.0075), Vector2(-0.034, 0.017)]:
			key.append(Vector2(p.y, p.x))
		for i in range(1, boards):
			for x: float in ([-0.62, 0.62] if i % 2 == 1 else [0.0]):
				sawn(w, Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(x, sz.y - 0.0011, lerpf(-sz.z * 0.5, sz.z * 0.5, float(i) / boards))), key, 0.0016, 0.0005, WALNUT.darkened(0.1), 0.2 + 0.1 * i, true)
	else:
		for s: float in [-1.0, 1.0]:
			_spindle(w, Vector3(-lx, 0.14, s * lz), Vector3(lx, 0.14, s * lz), 0.0165, 0.4 + 0.2 * s)
		_spindle(w, Vector3(0, 0.14, -lz), Vector3(0, 0.14, lz), 0.0165, 0.8)


# ---------------------------------------------------------------- 68: cabinets

static func _cabinet(k: Dictionary, id: String) -> void:
	var small := "small" in id
	var w := FK.s(k, "h_wood")
	var W := 0.75 if small else 1.5
	var D := 0.75
	var H := 0.75
	top_board(w, Vector3(0, H, 0), Vector2(W, D), ogee(0.05), 4, OAK, 0.24)
	# a plinth cut into bracket feet, a bead along it
	for i in 4:
		var l := (W - 0.05) if i % 2 == 0 else (D - 0.07)
		var off := (D - 0.07) * 0.5 if i % 2 == 0 else (W - 0.05) * 0.5
		var q := [Vector2(-l * 0.5, 0.0), Vector2(-l * 0.5 + 0.075, 0.0)]
		for j in 7:
			q.append(Vector2(-l * 0.5 + 0.078 + 0.062 * j / 6.0, 0.012 + 0.036 * smoothstep(0.0, 1.0, j / 6.0) - 0.007 * sin(PI * j / 6.0)))
		for j in 7:
			q.append(Vector2(l * 0.5 - 0.14 + 0.062 * j / 6.0, 0.048 - 0.036 * smoothstep(0.0, 1.0, j / 6.0) - 0.007 * sin(PI * j / 6.0)))
		q.append_array([Vector2(l * 0.5 - 0.075, 0.0), Vector2(l * 0.5, 0.0), Vector2(l * 0.5, 0.078), Vector2(-l * 0.5, 0.078)])
		var b := Basis(Vector3.UP, PI * 0.5 * i)
		sawn(w, Transform3D(b, b * Vector3(0, 0, off - 0.0125 - (0.0004 if i % 2 == 1 else 0.0)) + Vector3(0, 0, -0.008)), q, 0.012, 0.0022, OAK_D, 0.2 + 0.2 * i)
	plank(w, Vector3(0, 0.085, -0.008), Vector3(W - 0.036, 0.016, D - 0.056), 0.006, OAK_D, 0, 0.7, Basis(), 2)
	# the carcass: posts and rails round sunk panels
	var hw := W * 0.5 - 0.022
	var z0 := -D * 0.5 + 0.022
	var z1 := 0.336
	var y0 := 0.092
	var y1 := H - 0.049
	var hy := y1 - y0
	plank(w, Vector3(0, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(hw * 2.0 - 0.034, hy, z1 - z0 - 0.034), 0.002, OAK_D.darkened(0.45), 1, 0.4)
	for sx: float in [-1.0, 1.0]:
		for z: float in [z0 + 0.0275, z1 - 0.0275]:
			plank(w, Vector3(sx * (hw - 0.0275), (y0 + y1) * 0.5, z), Vector3(0.055, hy, 0.055), 0.004, OAK, 1, 0.3 + 0.17 * sx + z * 0.3)
		var xf := Transform3D(Basis(Vector3.UP, sx * PI * 0.5), Vector3(sx * (hw - 0.0165), (y0 + y1) * 0.5, (z0 + z1) * 0.5))
		var pw := z1 - z0 - 0.11
		for e: float in [-1.0, 1.0]:
			plank(w, Vector3(sx * (hw - 0.0135), (y0 + y1) * 0.5 + e * (hy * 0.5 - 0.034), (z0 + z1) * 0.5), Vector3(0.022, 0.068, pw + 0.004), 0.003, OAK, 2, 0.55 + 0.2 * e)
		panel(w, xf, pw, hy - 0.136, [[0.0, 0.0125], [0.0, 0.003], [0.01, 0.0015], [0.052, 0.0095, 0.4], [0.0545, 0.0108, 0.2]], OAK, 0.45 + 0.3 * sx, true)
	plank(w, Vector3(0, y0 + 0.0125, z1 - 0.0145), Vector3(hw * 2.0 - 0.108, 0.025, 0.025), 0.0025, OAK, 0, 0.25)
	plank(w, Vector3(0, y1 - 0.024, z1 - 0.0145), Vector3(hw * 2.0 - 0.108, 0.048, 0.025), 0.0025, OAK, 0, 0.45)
	plank(w, Vector3(0, 0.09 + (H - 0.17) * 0.5, z1 - 0.0145), Vector3(hw * 2.0 - 0.108, 0.026, 0.025), 0.0025, OAK, 0, 0.75)
	var nb := 4 if small else 7   # (its back: boards, bevelled where they meet)
	for i in nb:
		var bw := (hw * 2.0 - 0.108) / nb
		plank(w, Vector3((i - (nb - 1) * 0.5) * bw, (y0 + y1) * 0.5, z0 + 0.012), Vector3(bw, hy, 0.02), 0.0025, OAK_D, 1, fposmod(0.1 + i * 0.37, 1.0))
	var cols := 1 if small else 2
	var fw := (W - 0.1) / cols
	var fh := (H - 0.17) * 0.5
	if cols == 2:
		plank(w, Vector3(0, (y0 + y1) * 0.5, z1 - 0.0145), Vector3(0.026, hy, 0.0252), 0.0025, OAK, 1, 0.9)
	for c in cols:
		for r in 2:
			drawer(k, Vector3(-(W - 0.1) * 0.5 + fw * (c + 0.5), 0.09 + fh * (r + 0.5), z1 - 0.0022), fw - 0.03, fh - 0.03, [-fw * 0.25, fw * 0.25], 0.0205, 0.028)


# ---------------------------------------------------------------- the paintings in them

# A frame's own painting, alive: the paintings made for this game (assets/textures/paintings, and the angel's portrait),
# with light, water, leaves and eyes moving in the painted places. UV: the place in the painting, u left to right, v
# bottom to top. Scenes keep their numbers: 0 hills, 1 the harbor, 2 flowers, 3 the angel, 4 the imp.
const PAINTING := """
shader_type spatial;
uniform int scene = 0;
uniform sampler2D art : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec2 metres;
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
vec3 tex(vec2 p) { return texture(art, vec2(p.x, 1.0 - p.y)).rgb; }
// paint carried slowly along `dir`, for ever: two copies a half step apart, each fading out before it starts over
vec3 carried(vec2 p, vec2 dir, float t) {
	float a = fract(t);
	float b = fract(t + 0.5);
	return mix(tex(p + dir * (0.5 - a)), tex(p + dir * (0.5 - b)), abs(2.0 * a - 1.0));
}
void vertex() { metres = VERTEX.xy; }
void fragment() {
	vec2 uv = UV;
	float t = TIME;
	vec3 c = tex(uv);
	vec3 st = c;
	float glow = 0.0;
	if (scene == 0) {
		float cloud = smoothstep(0.77, 0.83, uv.y) * smoothstep(0.02, 0.14, st.b - st.g * 0.62);
		c = mix(c, carried(uv, vec2(0.05, 0.006), t * 0.03), cloud);
		float river = (1.0 - smoothstep(0.47, 0.53, uv.y)) * smoothstep(0.0, 0.1, st.b - st.g * 0.74);
		vec2 rip = vec2(0.004 * sin(uv.y * 150.0 + t * 1.6 + 3.0 * n2(uv * 9.0)), 0.0);
		c = mix(c, carried(uv + rip, vec2(-0.012, -0.03), t * 0.12), river);
		c += river * vec3(0.5, 0.46, 0.34) * smoothstep(0.8, 0.95, n2(vec2(uv.x * 46.0 + t * 0.4, uv.y * 130.0 - t * 1.2)));
		float leaf = (1.0 - cloud) * (1.0 - river) * smoothstep(0.02, 0.12, st.g - st.b);
		vec2 wind = vec2(0.0032, 0.0016) * sin(t * 1.3 + uv.x * 11.0 + uv.y * 7.0 + 5.0 * n2(uv * 8.0 + t * 0.12));
		c = mix(c, tex(uv + wind * smoothstep(0.1, 0.7, uv.y)), leaf);
		c *= 1.0 + 0.09 * leaf * sin(uv.x * 7.0 + uv.y * 4.0 - t * 0.5);   // (cloud shadows going over the fields)
	} else if (scene == 1) {
		float sea = 1.0 - smoothstep(0.34, 0.41, uv.y);
		float bob = smoothstep(0.62, 0.5, uv.y) * smoothstep(0.2, 0.36, uv.y);
		c = tex(uv + vec2(0.0, 0.0035 * sin(t * 1.1 + uv.x * 8.0)) * bob);
		vec2 rip = vec2(0.011 * sin(uv.y * 95.0 + t * 1.5 + 4.0 * n2(uv * vec2(6.0, 14.0) + t * 0.2)), 0.004 * sin(uv.x * 30.0 + t)) * smoothstep(0.42, 0.1, uv.y);
		c = mix(c, tex(uv + rip), sea);
		c += sea * vec3(0.55, 0.5, 0.36) * smoothstep(0.82, 0.96, n2(vec2(uv.x * 40.0 - t * 0.5, uv.y * 140.0 + t)));
	} else if (scene == 2) {
		float up = smoothstep(0.3, 0.95, uv.y);
		vec2 nod = vec2(0.0075 * sin(t * 0.8 + uv.x * 5.0), 0.004 * sin(t * 1.1 + uv.x * 9.0 + uv.y * 4.0)) * up;
		c = tex(uv + nod);
		c *= 0.96 + 0.09 * n2(vec2(uv.x * 3.0 - t * 0.12, uv.y * 3.0));
		for (int i = 0; i < 2; i++) {   // petals let go and drift down
			float fi = float(i);
			float f = fract(t * 0.05 + fi * 0.53);
			vec2 q = uv - vec2(0.64 - 0.42 * fi + 0.05 * sin(f * 9.0 + fi), 0.44 - f * 0.42);
			float a = f * 11.0 + fi * 2.0;
			q = vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a));
			float e = length(q * vec2(1.0, 1.9 + 0.7 * sin(f * 14.0)));
			c = mix(c, vec3(0.96, 0.74, 0.82) * (0.8 + 9.0 * e), (1.0 - smoothstep(0.016, 0.02, e)) * smoothstep(0.0, 0.06, f) * smoothstep(1.0, 0.92, f));
		}
	} else if (scene == 3) {
		// (morning light moving over the canvas; her halo shimmers)
		float ray = n2(vec2(atan(uv.x - 0.5, uv.y - 0.8) * 5.0 + t * 0.12, t * 0.07));
		c *= 0.95 + 0.1 * ray;
		vec2 hv = vec2(uv.x - 0.5, (uv.y - 0.863) * 3.6);
		float hd = abs(length(hv) - 0.135);
		float shim = 0.5 + 0.5 * sin(t * 1.7 + atan(hv.y, hv.x) * 3.0);
		c += vec3(1.0, 0.86, 0.45) * 0.14 * smoothstep(0.16, 0.0, hd) * shim;
		glow = 0.45 * smoothstep(0.25, 0.5, c.r - c.b) * smoothstep(0.05, 0.02, hd) * (0.6 + 0.4 * shim);
	} else {
		// (his ears twitch, his eyes wander and blink)
		float tw = pow(max(sin(t * 0.9), 0.0), 24.0) * sin(t * 26.0);
		vec2 ear = vec2(0.0, 0.007 * tw) * smoothstep(0.6, 0.8, uv.y) * smoothstep(0.2, 0.34, abs(uv.x - 0.48));
		float look = 0.0085 * (smoothstep(0.1, 0.16, fract(t * 0.09)) - smoothstep(0.5, 0.56, fract(t * 0.09)) - smoothstep(0.62, 0.66, fract(t * 0.09)) + smoothstep(0.9, 0.95, fract(t * 0.09)));
		vec2 at = uv + ear;
		float lid = 0.0;
		for (int i = 0; i < 2; i++) {
			vec2 e = uv - (i == 0 ? vec2(0.337, 0.573) : vec2(0.622, 0.567));
			float in_eye = exp(-dot(e, e) / 0.0011);
			at.x -= look * in_eye;
			lid = max(lid, 1.0 - smoothstep(0.85, 1.0, length(e / vec2(0.056, 0.05))));
			glow = max(glow, 0.3 * (1.0 - smoothstep(0.02, 0.05, length(e))) * smoothstep(0.1, 0.35, st.r - st.b));
		}
		c = tex(at);
		float bl = max(step(0.972, fract(t * 0.21)), step(0.975, fract(t * 0.21 + 0.36)) * step(0.5, fract(t * 0.05)));
		vec3 skin = tex(uv + vec2(0.0, 0.085)) * (0.8 + 0.25 * smoothstep(0.52, 0.6, uv.y));
		c = mix(c, skin, lid * bl);
		glow *= 1.0 - bl;
	}
	// the strokes stand up off the canvas, the weave shows between them, a coat of varnish over all
	float w = fwidth(metres.x) * 700.0;
	float wv = (sin(metres.x * 1900.0) * 0.5 + 0.5) * (sin(metres.y * 1900.0) * 0.5 + 0.5) * (1.0 - smoothstep(0.35, 1.1, w));
	float ht = dot(c, vec3(0.4, 0.45, 0.15)) * 0.0011 + wv * 0.00012;
	vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(ht) * r1 + dFdy(ht) * r2));
	c *= 0.97 + 0.05 * wv;
	c = pow(max(c, vec3(0.0)), vec3(2.2));
	ALBEDO = c;
	EMISSION = c * glow;
	ROUGHNESS = 0.42;
	SPECULAR = 0.45;
}
"""
# scene -> [its number, the painting]
const SCENES := {
	"hills": [0, "res://assets/textures/paintings/hills.jpg"], "sea": [1, "res://assets/textures/paintings/harbour.jpg"],
	"flowers": [2, "res://assets/textures/paintings/peonies.jpg"], "angel": [3, "res://assets/textures/furniture/angel_portrait.png"],
	"demon": [4, "res://assets/textures/paintings/imp.jpg"],
}
static var _painting: Shader
static var _paintings := {}


static func painting_material(scene: String) -> ShaderMaterial:
	if not _paintings.has(scene):
		if _painting == null:
			_painting = Shader.new()
			_painting.code = PAINTING
		var sm := ShaderMaterial.new()
		sm.shader = _painting
		sm.set_shader_parameter("scene", SCENES[scene][0])
		sm.set_shader_parameter("art", load(SCENES[scene][1]))
		_paintings[scene] = sm
	return _paintings[scene]
