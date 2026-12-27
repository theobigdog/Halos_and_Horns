# The Great Organ of the opera house, the stage's arch and what the whole house looks at, and the console it is played from.
# Surfaces of its own: choir_organ_shaders.gd; the rest are museum_room_shaders.gd's ("mr_...").
#
# The organ: a case each side of the stage (a tower of five pipes, a way through with steps and two rows of pipes over it, a tower of
# three great pipes with a gap at its foot), an arch between them with pipes standing on it. Every tower wears a halo, and the middle
# one has wings too. It is the same on both sides, so the right half is built once (_both). Its front is ivory and gold, its back, seen
# from the wings and the fly bridge, a walnut frame with the wind trunks on it.
# Origin bottom middle, front +z, y from the house's floor; the stage is 0.8 higher and begins behind it (z -0.9).
extends RefCounted

const FK = preload("res://scripts/fine_kit.gd")
const F = preload("res://scripts/finish_kitchen_fittings.gd")
const W = preload("res://scripts/well_done_shapes.gd")
const R = preload("res://scripts/museum_room.gd")
const ST = preload("res://scripts/museum_stair.gd")
const CS = preload("res://scripts/choir_organ_shaders.gd")

const SIZE := Vector3(26.8, 10.35, 1.8)
const KEYS := Vector3(2.6, 1.9, 1.3)      # the console with its bench; one plays it from +z

# Across the right half, as solid: opening | tower | way through | pipe | gap | pipe. (Drawn walls stand a few cm back: mouldings.)
const IN := 9.045
const WAY_IN := 10.47
const WAY_OUT := 11.93
const GAP_IN := 12.36
const GAP_OUT := 12.93
const OUT := 13.355
const FACE := 0.3        # the cases' front
const BACK := -0.71      # the back's panels; its frame stands 3 cm out from them, the trunks to -0.9
const TOWER := 9.75      # the middle of the inner tower
const GREAT := 12.645    # ...and of the outer one, over the gap
const HEAD := 3.42       # where the way through begins to round over
const LINTEL := 4.0      # the shelf over it begins
const EDGE := 0.5        # the arch's front
const STEP := 0.35       # four steps of 0.2 up to the stage, from z 0.6 back

const IVORY := Color(0.9, 0.85, 0.74, 1.0)
const PEACOCK := Color(0.045, 0.36, 0.39, 1.0)
const DEEP := Color(0.03, 0.22, 0.25, 1.0)
const NIGHT := Color(0.03, 0.25, 0.29, 0.85)
const WALNUT := Color(0.36, 0.2, 0.12, 1.0)
const WALNUT_DARK := Color(0.23, 0.125, 0.08, 1.0)
const GILT := Color(0.93, 0.7, 0.32, 0.15)
const TIN := Color(0.8, 0.82, 0.83, 1.0)
const GOLD := Color(0.93, 0.69, 0.3, 1.0)
const BLACK := Color(0.022, 0.018, 0.016, 1.0)
const GLOW := Color(1.0, 0.8, 0.42, 0.85)

# Where things that are drawn in one plane go: x and y of it, and how far out of it.
const PLAN := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)), Vector3.ZERO)      # (x, z), up
const FRONT := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)), Vector3.ZERO)     # (x, y), toward +z
const REAR := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3.ZERO)     # (x, y), toward -z

const NEAR := [0.0, 22.5, 45.0, 68.0, 92.0, 118.0, 148.0, 180.0, 212.0, 242.0, 268.0, 292.0, 315.0, 337.5]   # a pipe's corners, degrees from its mouth
const HIGH := [0.0, 22.5, 45.0, 80.0, 125.0, 235.0, 280.0, 315.0, 337.5]


static func owns(b: String) -> bool:
	return CS.owns(b)


static func material(b: String) -> Material:
	return CS.material(b)


static func materials() -> Array:
	return CS.materials()


static func dress(mi: MeshInstance3D, b: String) -> void:
	CS.dress(mi, b)


# ---------------------------------------------------------------- small parts

# make(h) builds the right half; it lands in k twice, the second time mirrored.
static func _both(k: Dictionary, make: Callable) -> void:
	var h := {}
	make.call(h)
	for b: String in h:
		var arr := (h[b] as SurfaceTool).commit_to_arrays()
		if arr[Mesh.ARRAY_VERTEX] == null:
			continue
		var dst := FK.s(k, b)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var u: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var g: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
		for sg: float in [1.0, -1.0]:
			for t in range(0, v.size(), 3):
				for e: int in ([0, 1, 2] if sg > 0.0 else [0, 2, 1]):
					var i := t + e
					dst.set_smooth_group(int(g[i].x))
					dst.set_uv2(g[i])
					dst.set_uv(u[i])
					dst.set_color(c[i])
					dst.add_vertex(Vector3(v[i].x * sg, v[i].y, v[i].z))


# The place at `at` on a face that looks along `out` (level): x to its right, y up, z out of it.
static func _on(out: Vector3, at: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP.cross(out).normalized(), Vector3.UP, out), at)


# At each corner of a line in a plane, the way that is out from it (to the left of how it runs), as long as a miter needs.
static func _miters(line: Array, loop: bool) -> Array:
	var n := line.size()
	var out := []
	for i in n:
		var a: Vector2 = line[i]
		var d0 := (a - (line[(i - 1 + n) % n] as Vector2)).normalized() if loop or i > 0 else Vector2.ZERO
		var d1 := ((line[(i + 1) % n] as Vector2) - a).normalized() if loop or i < n - 1 else Vector2.ZERO
		if d0 == Vector2.ZERO:
			d0 = d1
		if d1 == Vector2.ZERO:
			d1 = d0
		var p := Vector2(-d0.y, d0.x)
		var q := Vector2(-d1.y, d1.x)
		out.append((p + q) / (1.0 + p.dot(q)))
	return out


# A section run along a line in xf's plane of x and y, mitred at its corners: sec [[out from the line, up along xf's z, new group?], ...],
# traced up its front, then back. round: the line is a curve, shaded as one.
static func _lay(st: SurfaceTool, line: Array, sec: Array, col: Color, xf: Transform3D, round := false, loop := false, seed := 0.3) -> void:
	var n := line.size()
	var segs := n if loop else n - 1
	var off := _miters(line, loop)
	var along := [0.0]
	for i in segs:
		along.append(float(along[i]) + (line[i] as Vector2).distance_to(line[(i + 1) % n]))
	var up := [0.0]
	for j in sec.size() - 1:
		up.append(float(up[j]) + Vector2(sec[j][0], sec[j][1]).distance_to(Vector2(sec[j + 1][0], sec[j + 1][1])))
	var draw := func(i: int, j: int) -> void:
		var e := Vector2(sec[j + 1][0] - sec[j][0], sec[j + 1][1] - sec[j][1])
		var d := ((line[(i + 1) % n] as Vector2) - (line[i] as Vector2)).normalized()
		var q := []
		for c: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
			var w: int = c[0] % n
			var p: Vector2 = (line[w] as Vector2) + (off[w] as Vector2) * float(sec[c[1]][0])
			q.append([xf * Vector3(p.x, p.y, sec[c[1]][1]), col, Vector2(along[c[0]], up[c[1]])])
		FK.quad(st, q[0], q[1], q[2], q[3], xf.basis * Vector3(-d.y * e.y, d.x * e.y, -e.x))
	if round:
		for j in sec.size() - 1:
			if j == 0 or (sec[j].size() > 2 and sec[j][2]):
				FK.grp(st, seed)
			for i in segs:
				draw.call(i, j)
	else:
		for i in segs:
			for j in sec.size() - 1:
				if j == 0 or (sec[j].size() > 2 and sec[j][2]):
					FK.grp(st, seed)
				draw.call(i, j)


# A flat face inside a line in xf's plane, h out of it; up: it looks along xf's z (else the other way).
static func _lid(st: SurfaceTool, pts: Array, h: float, col: Color, xf: Transform3D, up := true, seed := 0.4) -> void:
	FK.grp(st, seed)
	var tris := Geometry2D.triangulate_polygon(PackedVector2Array(pts))
	for t in range(0, tris.size(), 3):
		var q := []
		for e in 3:
			var p: Vector2 = pts[tris[t + e]]
			q.append([xf * Vector3(p.x, p.y, h), col, p])
		FK.tri(st, q[0], q[1], q[2], xf.basis.z * (1.0 if up else -1.0))


# The front of a tower in plan: half a round of n flat sides, `app` from its middle to each.
static func _bay(cx: float, cz: float, app: float, n: int) -> Array:
	var out := []
	var big := app / cos(PI * 0.5 / n)
	for i in n + 1:
		var a := PI * (float(i) / n - 0.5)
		out.append(Vector2(cx + sin(a) * big, cz + cos(a) * big))
	return out


# An entablature along a line in plan, 0.38 high from y: gilt beads, an ivory frieze with stars, an ivory cornice 44 mm out.
static func _entab(k: Dictionary, line: Array, y: float, stars := true, ends := []) -> void:
	var g := FK.s(k, "mr_gilt")
	var iv := FK.s(k, "mr_paint")
	_lay(g, line, [[-0.002, y], [0.016, y + 0.006], [0.023, y + 0.02], [0.016, y + 0.034], [-0.002, y + 0.04]], GILT, PLAN)
	_lay(iv, line, [[0.004, y + 0.03], [0.004, y + 0.2]], IVORY, PLAN)
	_lay(g, line, [[-0.002, y + 0.184], [0.012, y + 0.19], [0.016, y + 0.202], [0.012, y + 0.216]], GILT, PLAN)
	_lay(iv, line, [[0.0, y + 0.205], [0.014, y + 0.214], [0.022, y + 0.236], [0.036, y + 0.256], [0.036, y + 0.266, true], [0.044, y + 0.272, true], [0.044, y + 0.318, true], [0.036, y + 0.326, true], [0.03, y + 0.352], [0.0, y + 0.38]], IVORY, PLAN)
	for i: int in ends:     # (0: where the line begins, -1: where it ends)
		var a: Vector2 = line[i]
		var d := (a - (line[1 if i == 0 else -2] as Vector2)).normalized()
		var o := Vector2(-d.y, d.x) * (-1.0 if i == 0 else 1.0)
		var pts := [[0.0, 0.0], [0.016, 0.006], [0.023, 0.02], [0.016, 0.034], [0.004, 0.04], [0.004, 0.186], [0.016, 0.202], [0.022, 0.236], [0.036, 0.256], [0.044, 0.272], [0.044, 0.318], [0.036, 0.326], [0.03, 0.352], [0.0, 0.38]]
		_lid(iv, pts.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1] + y)), -0.0005, IVORY.darkened(0.1), Transform3D(Basis(Vector3(o.x, 0, o.y), Vector3.UP, Vector3(d.x, 0, d.y)), Vector3(a.x, 0, a.y)))
	if not stars:
		return
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var d := (b - a).normalized()
		var n := roundi(a.distance_to(b) / 0.33)
		for j in n:
			var p := a.lerp(b, (j + 0.5) / n) + Vector2(-d.y, d.x) * 0.004
			R._star(g, _on(Vector3(-d.y, 0, d.x), Vector3(p.x, y + 0.114, p.y)), 0.052, 0.011, GILT, true)


# A long moulding across the front (line: Vector3s with z 0), 0.4 high, its face at z: ivory, two gilt beads, a shelf on top back to z 0.
static func _beam(k: Dictionary, line: Array, z: float, out := 0.085) -> void:
	var g := FK.s(k, "mr_gilt")
	var iv := FK.s(k, "mr_paint")
	ST._slide(iv, line, [[z - 0.03, 0.0], [z + 0.02, 0.0, true], [z + 0.02, 0.042, true], [z, 0.052, true], [z, 0.262]], IVORY, Vector3.BACK)
	ST._slide(g, line, [[z - 0.002, 0.046], [z + 0.024, 0.052], [z + 0.032, 0.066], [z + 0.024, 0.08], [z - 0.002, 0.086]], GILT, Vector3.BACK)
	ST._slide(g, line, [[z - 0.002, 0.244], [z + 0.014, 0.249], [z + 0.019, 0.262], [z + 0.014, 0.275], [z - 0.002, 0.28]], GILT, Vector3.BACK)
	ST._slide(iv, line, [[z, 0.27], [z + out * 0.3, 0.282], [z + out * 0.5, 0.305], [z + out, 0.33], [z + out, 0.336, true], [z + out, 0.37, true], [z + out * 0.8, 0.38, true], [z + out * 0.75, 0.4, true], [0.0, 0.4]], IVORY, Vector3.BACK)


# A leaf lying on a face that looks along xf's z: a keel down its middle. 4 triangles; full: rounder, 6.
static func _leaf(st: SurfaceTool, xf: Transform3D, at: Vector2, dir: Vector2, long: float, wide: float, high: float, col: Color, full := false) -> void:
	var s := Vector2(-dir.y, dir.x) * wide * 0.5
	var m := at + dir * long * 0.45
	var top := [xf * Vector3(m.x, m.y, high), col, m]
	var rim := []
	for p: Vector2 in ([at, at + dir * long * 0.3 + s, at + dir * long * 0.68 + s * 0.8, at + dir * long, at + dir * long * 0.68 - s * 0.8, at + dir * long * 0.3 - s] if full else [at, m + s, at + dir * long, m - s]):
		rim.append([xf * Vector3(p.x, p.y, 0.0), col, p])
	for i in rim.size():
		if i % (rim.size() / 2) == 0 or not full:
			FK.grp(st, 0.3)
		FK.tri(st, top, rim[i], rim[(i + 1) % rim.size()], xf.basis.z)


# A feather, z out of xf's plane: a quill standing up along its middle, its tip round. 10 triangles, 5 more for its back.
static func _feather(st: SurfaceTool, xf: Transform3D, at: Vector2, dir: Vector2, long: float, wide: float, high: float, z: float, col: Color, back := false, bend := 0.0) -> void:
	var side := Vector2(-dir.y, dir.x)
	var on := []
	for e: Array in [[0.0, 0.42, 0.6], [0.36, 0.95, 1.0], [0.84, 0.8, 0.75], [1.0, 0.0, 0.0]]:
		on.append([at + dir * long * e[0] + side * bend * long * e[0] * e[0], wide * 0.5 * e[1], high * e[2]])
	var p := func(i: int, s: float, up: bool) -> Array:
		var v: Vector2 = (on[i][0] as Vector2) + side * float(on[i][1]) * s
		return [xf * Vector3(v.x, v.y, z + (float(on[i][2]) if up else 0.0)), col, v]
	for s: float in [-1.0, 1.0]:
		FK.grp(st, 0.2)
		for i in 2:
			FK.quad(st, p.call(i, 0.0, true), p.call(i, s, false), p.call(i + 1, s, false), p.call(i + 1, 0.0, true), xf.basis.z)
		FK.tri(st, p.call(2, 0.0, true), p.call(2, s, false), p.call(3, 0.0, false), xf.basis.z)
	if back:
		FK.grp(st, 0.2)
		for i in 2:
			FK.quad(st, p.call(i, -1.0, false), p.call(i, 1.0, false), p.call(i + 1, 1.0, false), p.call(i + 1, -1.0, false), -xf.basis.z)
		FK.tri(st, p.call(2, -1.0, false), p.call(2, 1.0, false), p.call(3, 0.0, false), -xf.basis.z)


# A wing on a face that looks along xf's z, its shoulder at the origin, `long` out along +x: three rows of feathers under an arm. n: how
# many long ones.
static func _wing(st: SurfaceTool, xf: Transform3D, long: float, high: float, n: int, col: Color, back := false) -> void:
	var arm := func(s: float) -> Vector2: return Vector2(0.5 * long * s, high * sin(s * PI * 0.66))
	var lift := maxf(long * 0.0022, 0.0018)      # (each lies a little over the one before; no two rows in one plane)
	for row in 3:
		var m := n - row
		var share: float = [1.0, 0.62, 0.34][row]
		for i in m:
			var s := lerpf(0.1, 1.0, float(i) / (m - 1))
			var a := deg_to_rad(lerpf(-84.0, 12.0 - 8.0 * row, pow(s, 1.25)))
			var l: float = long * lerpf(0.3, 0.52, pow(s, 0.8)) * share
			_feather(st, xf, arm.call(s) as Vector2, Vector2(cos(a), sin(a)), l, long * 0.98 / n * (1.0 - 0.12 * row), long * 0.012 + 0.003, lift * ((floorf(long * 0.012 / lift) + 0.34) * row + i), col, back, 0.1)
	var pts := []
	var thick := []
	for i in 5:
		var p: Vector2 = arm.call(i / 4.0)
		pts.append(xf * Vector3(p.x, p.y, long * 0.03))
		thick.append(long * lerpf(0.034, 0.02, i / 4.0))
	FK.sweep(st, pts, thick, W.al(col, 0.05), 6)


# A carved leaf that lies up a basket: prof [[how far out from c, how high], ...] from its foot to its tip, seen along yaw. room: how wide it may
# be for each meter out, so that a ring of them stays apart.
static func _lobe(st: SurfaceTool, c: Vector3, yaw: float, prof: Array, wide: float, room: float, col: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	var n := prof.size() - 1
	var p := func(i: int, s: float) -> Array:
		var share: float = [0.55, 0.9, 1.0, 0.72, 0.0][clampi(i + 4 - n, 0, 4)]
		var r: float = float(prof[i][0]) + (0.016 if s == 0.0 else -0.003) + (0.014 if i == n else 0.0)
		var w := s * minf(wide * share, float(prof[i][0]) * room) * 0.5
		return [c + b * Vector3(w, prof[i][1], r), col, Vector2(w, prof[i][1])]
	for s: float in [-1.0, 1.0]:
		FK.grp(st, 0.2)
		for i in n - 1:
			FK.quad(st, p.call(i, 0.0), p.call(i, s), p.call(i + 1, s), p.call(i + 1, 0.0), b * Vector3(s * 0.3, -0.4, 1.0))
		FK.tri(st, p.call(n - 1, 0.0), p.call(n - 1, s), p.call(n, 0.0), b * Vector3(s * 0.3, -0.4, 1.0))


# Husks hung one under another on a face, `long` down from `at`.
static func _drop(st: SurfaceTool, xf: Transform3D, at: Vector2, long: float, wide: float, n: int, col: Color, full := false) -> void:
	var each := long / (n + 0.6)
	wide = minf(wide, each * 1.05)
	var lean := minf(wide * 0.55 / (each * 1.02), 0.55)
	for i in n:
		var p := at + Vector2(0, -each * i)
		var s := lerpf(1.0, 0.62, float(i) / n)
		for sg: float in [-1.0, 1.0]:
			_leaf(st, xf, p, Vector2(sg * lean, -sqrt(1.0 - lean * lean)), each * 1.02, wide * (0.5 if full else 0.42) * s, minf(wide * 0.12, 0.013), col, full)
		_leaf(st, xf, p + Vector2(0, -each * 0.22), Vector2(0, -1), each * 1.05, wide * (0.44 if full else 0.36) * s, minf(wide * 0.18, 0.018), col, full)


# A panel w x h round xf's origin: a gilt frame, peacock marble in it, on that a star, or a star with husks under it.
static func _panel(k: Dictionary, xf: Transform3D, w: float, h: float, what := "star", size := 0.0, col := PEACOCK) -> void:
	var g := FK.s(k, "mr_gilt")
	var left := F.mitred(g, w, h, [[0.0, 0.0, 0.15], [0.005, 0.014, 0.1], [0.018, 0.019, 0.1], [0.032, 0.005, 0.15]], GILT, xf)
	R._flat(FK.s(k, "mr_lustro"), [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)].map(func(p: Vector2) -> Vector3: return xf * Vector3(p.x * left.x, p.y * left.y, 0.005)), col, xf.basis.z, fposmod(xf.origin.x * 0.37 + xf.origin.y * 0.61, 0.99))
	var on := xf * Transform3D(Basis(), Vector3(0, 0, 0.005))
	if size <= 0.0:
		size = minf(left.x, left.y) * 0.32
	if what == "star":
		R._star(g, on, size, size * 0.14, GILT)
	elif what == "drop":
		R._star(g, on * Transform3D(Basis(), Vector3(0, left.y * 0.5 - size * 1.5, 0)), size, size * 0.14, GILT)
		_drop(g, on, Vector2(0, left.y * 0.5 - size * 2.6), left.y - size * 3.4, left.x * 0.62, maxi(roundi((left.y - size * 3.4) / (0.2 if left.y > 1.0 else 0.105)), 2), GILT, true)


# A rectangle in an upright plane that looks along x (at x) or z (at z).
static func _side(st: SurfaceTool, x: float, y0: float, y1: float, z0: float, z1: float, col: Color, sg: float, up := false) -> void:
	if y1 > y0:
		R._flat(st, [Vector3(x, y0, z0), Vector3(x, y0, z1), Vector3(x, y1, z1), Vector3(x, y1, z0)], col, Vector3(sg, 0, 0), fposmod(x * 0.37 + y0 * 0.21, 0.99), up)


static func _sheet(st: SurfaceTool, x0: float, x1: float, y0: float, y1: float, z: float, col: Color, out := Vector3.BACK, up := false) -> void:
	R._flat(st, [Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z)], col, out, fposmod(x0 * 0.37 + y0 * 0.21, 0.99), up)


# A flue pipe standing on its foot at `at`, its mouth looking along `yaw`: a cone up to the lower lip (`foot` high), a slot, an upper lip
# pressed flat out of the round (a plane through a cylinder: so it ends in an arch), a body up to y `top`, a flared tip.
static func _pipe(k: Dictionary, at: Vector3, yaw: float, r: float, foot: float, top: float, near: bool, col: Color, lip: Color, seed: float, back := true) -> void:
	var st := FK.s(k, "co_pipe")
	var dark := FK.s(k, "mr_paint")
	var ang: Array = NEAR if near else HIGH
	var n := ang.size()
	var b := Basis(Vector3.UP, yaw)
	var ya := at.y + foot
	var yb := ya + r * 0.4
	var end := top - 0.03
	var high := minf(r * 2.3, (end - yb) * 0.45)
	var low := minf(r * 1.9, foot * 0.62)
	var flat := cos(PI * 0.25)
	var share := func(d: float) -> float: return maxf((cos(deg_to_rad(d)) - flat) / (1.0 - flat), 0.0)
	var mouth := func(d: float) -> bool: return d < 45.1 or d > 314.9
	var put := func(d: float, rad: float, y: float) -> Vector3: return Vector3(at.x, y, at.z) + b * Vector3(sin(deg_to_rad(d)) * rad, 0, cos(deg_to_rad(d)) * rad)
	var uv := func(d: float, y: float) -> Vector2: return Vector2(deg_to_rad(d if d <= 180.0 else d - 360.0) * r, y - ya)
	var toe := r * 0.27
	var tip := r * (1.05 if near else 1.08)
	for part in 3:
		FK.grp(st, seed)
		for j in n:
			var d0: float = ang[j]
			var d1: float = ang[(j + 1) % n]
			var e1 := d1 if d1 > d0 else 360.0
			if not back and d0 > 100.0 and e1 < 260.0:
				continue
			var front: bool = mouth.call(d0) and mouth.call(d1)
			var out := b * Vector3(sin(deg_to_rad((d0 + e1) * 0.5)), 0, cos(deg_to_rad((d0 + e1) * 0.5)))
			var q := []
			for c: Array in [[d0, 0], [e1, 0], [e1, 1], [d0, 1]]:
				var d: float = c[0]
				var y := 0.0
				var rad := r
				if part == 0:      # the foot
					y = at.y if c[1] == 0 else (ya - low * float(share.call(d)) if front else ya)
					rad = lerpf(toe, r, (y - at.y) / foot)
				elif part == 1:    # the body
					y = end if c[1] == 1 else (yb + high * float(share.call(d)) if front else ya)
				else:
					y = end if c[1] == 0 else top
					rad = r if c[1] == 0 else tip
				var m := uv.call(d, y) as Vector2
				if d >= 360.0:
					m.x = 0.0
				elif j == n - 1 or d0 >= 180.0:
					m.x = (deg_to_rad(d) - TAU) * r
				q.append([put.call(d, rad, y), W.al(col, clampf((y - ya) / (top - ya), 0.0, 1.0)), m])
			FK.quad(st, q[0], q[1], q[2], q[3], out)
	# the lips
	var over := []
	var under := []
	for d: float in [315.0, 337.5, 0.0, 22.5, 45.0]:
		var s: float = share.call(d)
		over.append(put.call(d, r, yb + high * s))
		under.append(put.call(d, lerpf(r, toe, low * s / foot), ya - low * s))
	for e: Array in [over, under]:     # (v: -0.1 at the slot to -0.9 at its point)
		FK.grp(st, fposmod(seed, 1.0))
		var to: float = high if e == over else low
		var y0 := yb if e == over else ya
		for i in range(1, 4):
			var q := []
			for p: Vector3 in [e[0], e[i], e[i + 1]]:
				q.append([p, W.al(lip, 0.5), Vector2((p - at).dot(b.x), -0.1 - 0.8 * absf(p.y - y0) / to)])
			FK.tri(st, q[0], q[1], q[2], b.z)
	# the slot between them, and the dark in the tip
	var l: Vector3 = put.call(315.0, r, ya)
	var rr: Vector3 = put.call(45.0, r, ya)
	var up := Vector3(0, yb - ya, 0)
	var into := b.z * -r * 0.4
	var inside := [[l, rr, rr + into, l + into, Vector3.UP], [l + up, rr + up, rr + up + into, l + up + into, Vector3.DOWN], [l + into, rr + into, rr + into + up, l + into + up, b.z],
			[l, l + into, l + into + up, l + up, b.x], [rr, rr + into, rr + into + up, rr + up, -b.x]]
	for q: Array in (inside if near else inside.slice(0, 3)):
		R._flat(dark, q.slice(0, 4), BLACK, q[4])
	if top < 7.0:     # (nobody ever looks down on the others)
		R._flat(dark, ang.map(func(d: float) -> Vector3: return put.call(d, tip, top)), BLACK, Vector3.UP)


# A row of pipes from x0 to x1, the longer ones wider: base(x) where they stand, tip(f) and foot(f) with f 0 to 1 along it.
static func _row(k: Dictionary, x0: float, x1: float, n: int, z: float, base: Callable, tip: Callable, foot: Callable, col: Color, lip: Color) -> void:
	var w := []
	var sum := 0.0
	for i in n:
		var f := (i + 0.5) / n
		w.append(pow(float(tip.call(f)) - float(base.call(lerpf(x0, x1, f))), 0.6))
		sum += w[-1]
	var x := x0
	for i in n:
		var f := (i + 0.5) / n
		var wide: float = (x1 - x0) * w[i] / sum
		_pipe(k, Vector3(x + wide * 0.5, base.call(x + wide * 0.5), z), 0.0, wide * 0.475, foot.call(f), tip.call(f), false, col, lip, fposmod(0.37 * i + x0, 0.99), false)
		x += wide


# A tower's pipes round c (in plan): n of them over n sides, the middle one the tallest. tops, feet: from the middle out.
static func _tower(k: Dictionary, c: Vector2, y: float, from: float, r: float, n: int, tops: Array, feet: Array, near: bool, col: Color, lip: Color) -> void:
	for i in n:
		var a := PI * ((i + 0.5) / n - 0.5)
		var m := absi(i - n / 2)
		_pipe(k, Vector3(c.x + sin(a) * from, y, c.y + cos(a) * from), a, r, feet[m], tops[m], near, col, lip, 1.0 + fposmod(0.31 * i + c.x, 0.99))


# A halo floating at `at`, held up by thin gilt rods from the pipes under it: feet, where they stand.
static func _halo(k: Dictionary, at: Vector3, r: float, thick: float, n: int, feet: Array) -> void:
	FK.into(FK.s(k, "co_halo"), Transform3D(Basis(), at), func(s: SurfaceTool) -> void:
		var p := []
		for i in 6:
			var a := TAU * i / 5.0 - PI * 0.5
			p.append([r + cos(a) * thick, sin(a) * thick])
		R._lathe(s, p, n, GLOW))
	for f: Vector3 in feet:
		var to := Vector3(f.x - at.x, 0, f.z - at.z).normalized() * r + at
		FK.sweep(FK.s(k, "mr_gilt"), [f, f.lerp(to, 0.5) + Vector3(0, (to.y - f.y) * 0.2, 0), to], [0.007, 0.006, 0.006], GILT, 5, 0.0, Vector3.RIGHT, false)


# ---------------------------------------------------------------- the organ

# The arch: the tips of what hangs from it, its underside, the shelf on it (x from the middle).
static func _arch(x: float) -> float:
	return 7.3 - 0.7 * pow(absf(x) / 9.0, 2.2)


static func _sofa(x: float) -> float:
	return _arch(x) + 0.24


static func _shelf(x: float) -> float:
	return _arch(x) + 0.64


static func organ(k: Dictionary) -> void:
	_both(k, func(h: Dictionary) -> void:
		_inner(h)
		_way(h)
		_great(h)
		_over(h)
		_behind(h))
	_middle(k)


# The tower beside the stage: an ivory foot of five sides with peacock panels, five pipes with gilded feathers, a halo.
static func _inner(k: Dictionary) -> void:
	var g := FK.s(k, "mr_gilt")
	var iv := FK.s(k, "mr_paint")
	var lu := FK.s(k, "mr_lustro")
	var bay := _bay(TOWER, FACE, 0.55, 5)
	var line: Array = [Vector2(IN, BACK), Vector2(IN, FACE)] + bay + [Vector2(WAY_IN, FACE), Vector2(WAY_IN, BACK)]
	_lay(lu, line, [[0.04, 0.0], [0.04, 0.13], [0.034, 0.142, true], [0.01, 0.17], [-0.002, 0.172]], DEEP, PLAN)
	_lay(iv, line, [[0.0, 0.165], [0.0, 2.16]], IVORY, PLAN)
	_entab(k, line, 2.12, true, [0, -1])
	_lid(iv, bay, 2.5, IVORY.darkened(0.15), PLAN)
	for i in 5:
		var a := PI * ((i + 0.5) / 5.0 - 0.5)
		var out := Vector3(sin(a), 0, cos(a))
		_panel(k, _on(out, Vector3(TOWER, 1.15, FACE) + out * 0.55), 0.285, 1.68, "drop", 0.09)
	# over it: ivory beside the pipes, night behind them
	var top := 8.72
	for e: Array in [[IN, 9.2], [10.3, WAY_IN]]:
		_sheet(iv, e[0], e[1], 2.49, top + 0.02, FACE, IVORY)
	_sheet(FK.s(k, "co_night"), 9.2, 10.3, 2.49, top + 0.02, FACE, NIGHT)
	for x: float in [9.2, 10.3]:
		R._bar(g, Vector3(x, (2.5 + top) * 0.5, FACE + 0.007), Vector3.BACK, Vector3.RIGHT, Vector3(0.026, top - 2.5, 0.018), GILT)
	_drop(g, FRONT * Transform3D(Basis(), Vector3(0, 0, FACE)), Vector2(10.385, 8.3), 5.4, 0.14, 18, GILT)
	_drop(g, FRONT * Transform3D(Basis(), Vector3(0, 0, FACE)), Vector2(9.123, 6.3), 3.4, 0.13, 11, GILT)
	_side(iv, IN, 2.49, _sofa(IN) + 0.02, BACK, FACE, IVORY, -1.0)
	_side(iv, IN, _sofa(IN) + 0.02, top + 0.02, 0.0, FACE, IVORY, -1.0)
	_side(iv, WAY_IN, 2.49, HEAD, BACK, FACE, IVORY, 1.0)
	_side(iv, WAY_IN, LINTEL + 0.3, top + 0.02, 0.0, FACE, IVORY, 1.0)
	_entab(k, [Vector2(IN, -0.02), Vector2(IN, FACE), Vector2(WAY_IN, FACE), Vector2(WAY_IN, -0.02)], top)
	_sheet_up(iv, IN, WAY_IN, 0.0, FACE, top + 0.38, IVORY)
	# the side toward the stage, and toward the way through
	var mid := (BACK + FACE) * 0.5
	_lay(lu, [Vector2(IN, BACK), Vector2(IN, FACE - 0.01)], [[0.03, 0.8], [0.03, 0.9], [0.022, 0.915, true], [-0.002, 0.93]], DEEP, PLAN)
	for e: Array in [[1.5, 0.96, 0.13], [3.6, 1.9, 0.2], [5.62, 1.8, 0.2]]:
		_panel(k, _on(Vector3.LEFT, Vector3(IN, e[0], mid)), 0.76, e[1], "star", e[2])
	_panel(k, _on(Vector3.RIGHT, Vector3(WAY_IN, 1.5, mid)), 0.76, 0.96, "star", 0.13)
	_panel(k, _on(Vector3.RIGHT, Vector3(WAY_IN, 2.96, mid)), 0.76, 0.66, "star", 0.13)
	# where the arch comes in: a block, a leaf up it, and a wing out along the arch's underside
	F.board(iv, Vector3(9.125, 6.99, 0.45), Vector3(0.19, 0.86, 0.33), IVORY, 1, 0.008, 0.0)
	F.board(g, Vector3(9.125, 7.45, 0.45), Vector3(0.23, 0.05, 0.37), GILT, 0, 0.014, 0.0)
	F.board(g, Vector3(9.125, 6.545, 0.45), Vector3(0.21, 0.04, 0.35), GILT, 0, 0.012, 0.0)
	_drop(g, FRONT * Transform3D(Basis(), Vector3(0, 0, 0.615)), Vector2(9.125, 7.36), 0.66, 0.15, 4, GILT)
	_wing(g, Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.BACK) * Basis(Vector3.BACK, 0.16), Vector3(9.03, 6.62, 0.535)), 1.25, 0.34, 10, GILT, true)
	# the pipes
	_tower(k, Vector2(TOWER, FACE), 2.5, 0.42, 0.124, 5, [9.78, 9.52, 9.2], [1.0, 0.9, 0.78], true, TIN, GOLD)
	_halo(k, Vector3(TOWER, 10.13, FACE + 0.2), 0.36, 0.032, 26, [Vector3(TOWER, 9.77, FACE + 0.53), Vector3(TOWER - 0.27, 9.51, FACE + 0.36), Vector3(TOWER + 0.27, 9.51, FACE + 0.36)])


static func _sheet_up(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, y: float, col: Color, up := true) -> void:
	R._flat(st, [Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)], col, Vector3.UP if up else Vector3.DOWN)


# The round head of the way through, from its left side over to its right.
static func _head() -> Array:
	var out := []
	var c := (WAY_IN + WAY_OUT) * 0.5
	for i in 13:
		var a := PI * i / 12.0
		out.append(Vector2(c - cos(a) * (WAY_OUT - WAY_IN) * 0.5, HEAD + sin(a) * 0.32))
	return out


# The way through the case: steps, a vault with stars, over it two rows of pipes one on the other.
static func _way(k: Dictionary) -> void:
	var g := FK.s(k, "mr_gilt")
	var iv := FK.s(k, "mr_paint")
	var lu := FK.s(k, "mr_lustro")
	var ni := FK.s(k, "co_night")
	var mid := (BACK + FACE) * 0.5
	var cx := (WAY_IN + WAY_OUT) * 0.5
	# the steps
	for i in 4:
		var z1 := 0.6 - STEP * i
		var z0 := z1 - STEP if i < 3 else -0.89
		var a := WAY_IN - 0.05 if i == 0 else WAY_IN - 0.006
		var b := 11.895 if i == 0 else WAY_OUT + 0.006
		F.board(lu, Vector3((a + b) * 0.5, 0.2 * i + 0.18, (z0 + z1) * 0.5 + 0.006), Vector3(b - a, 0.04, z1 - z0 + 0.03), ST.TREAD, 0, 0.007, 0.0, Basis(), fposmod(0.41 * i, 0.99))
		R._flat(lu, [Vector3(a, 0.2 * i, z1), Vector3(b, 0.2 * i, z1), Vector3(b, 0.2 * i + 0.162, z1), Vector3(a, 0.2 * i + 0.162, z1)], DEEP, Vector3.BACK, 0.2 * i)
		R._bar(g, Vector3(cx, 0.2 * i + 0.146, z1 + 0.004), Vector3.BACK, Vector3.UP, Vector3(0.014, b - a - 0.02, 0.01), GILT)
	for e: Array in [[WAY_IN - 0.05, -1.0], [11.895, 1.0]]:
		_side(lu, e[0], 0.0, 0.162, FACE - 0.02, 0.6, DEEP, e[1])
	_runner(k, cx)
	# the vault
	var head := _head()
	_lay(iv, head, [[0.0, FACE], [0.0, FACE - 0.13]], IVORY.darkened(0.06), FRONT, true)
	_lay(ni, head, [[0.0, FACE - 0.13], [0.0, BACK + 0.13]], W.al(NIGHT, 1.0), FRONT, true)
	_lay(iv, head, [[0.0, BACK + 0.13], [0.0, BACK]], IVORY.darkened(0.06), FRONT, true)
	for z: float in [FACE - 0.13, BACK + 0.13]:
		_lay(g, head, [[0.002, z + 0.016], [-0.012, z + 0.01], [-0.012, z - 0.01], [0.002, z - 0.016]], GILT, FRONT, true)
	# its front
	for i in 12:
		var a: Vector2 = head[i]
		var b: Vector2 = head[i + 1]
		R._flat(iv, [Vector3(a.x, a.y, FACE), Vector3(b.x, b.y, FACE), Vector3(b.x, LINTEL + 0.02, FACE), Vector3(a.x, LINTEL + 0.02, FACE)], IVORY, Vector3.BACK)
	_lay(g, head, [[0.085, FACE - 0.002], [0.08, FACE + 0.014], [0.062, FACE + 0.02], [0.05, FACE + 0.008], [0.02, FACE + 0.01], [0.008, FACE + 0.022], [-0.005, FACE + 0.012], [-0.005, FACE - 0.012], [0.002, FACE - 0.014]], GILT, FRONT, true)
	var on := FRONT * Transform3D(Basis(), Vector3(0, 0, FACE))
	R._star(g, Transform3D(Basis(), Vector3(cx, 3.79, FACE + 0.012)), 0.135, 0.03, GILT)
	for sg: float in [-1.0, 1.0]:
		for i in 6:
			var p := Vector2(cx + sg * (0.17 + 0.082 * i), 3.905 - 0.006 * i)
			for up: float in [-1.0, 1.0]:
				_leaf(g, on, p, Vector2(sg * 0.82, up * 0.57), 0.1 - 0.006 * i, 0.036, 0.013, GILT)
	# the first row, on a shelf over it
	_entab(k, [Vector2(WAY_IN + 0.045, FACE - 0.05), Vector2(WAY_IN + 0.045, FACE), Vector2(WAY_OUT - 0.045, FACE), Vector2(WAY_OUT - 0.045, FACE - 0.05)], LINTEL)
	var y := LINTEL + 0.38
	_sheet_up(iv, WAY_IN, WAY_OUT, 0.0, FACE, y, IVORY.darkened(0.2))
	_row(k, WAY_IN + 0.02, WAY_OUT - 0.02, 9, 0.16, func(_x: float) -> float: return y, func(f: float) -> float: return 6.5 - 0.62 * absf(f - 0.5) * 2.0, func(f: float) -> float: return 0.4 + 0.2 * absf(f - 0.5) * 2.0, TIN, GOLD)
	var beam := _sofa(9.0)
	_sheet_up(iv, WAY_IN, WAY_OUT, 0.0, 0.18, beam, IVORY.darkened(0.25), false)
	_beam(k, [Vector3(WAY_IN - 0.002, beam, 0), Vector3(WAY_OUT + 0.002, beam, 0)], 0.21, 0.075)
	for i in 9:     # leaves that hang between the tips
		var x := lerpf(WAY_IN + 0.02, WAY_OUT - 0.02, (i + 0.5) / 9.0)
		var f := absf(i - 4.0) / 4.0
		_leaf(g, on, Vector2(x, beam + 0.004), Vector2(0, -1), 0.2 + 0.36 * f, 0.15, 0.022, GILT, true)
	# the second row, a star over it
	_row(k, WAY_IN + 0.02, WAY_OUT - 0.02, 11, 0.16, func(_x: float) -> float: return beam + 0.4, func(f: float) -> float: return 8.15 + 0.75 * pow(absf(f - 0.5) * 2.0, 1.4), func(f: float) -> float: return 0.36 - 0.12 * absf(f - 0.5) * 2.0, GOLD, TIN)
	_emblem(k, Vector3(cx, 8.82, 0.2), 0.62, 8.05)
	_side(iv, WAY_OUT, LINTEL + 0.3, 7.25, 0.0, FACE, IVORY, -1.0)
	_panel(k, _on(Vector3.LEFT, Vector3(WAY_OUT, 1.5, mid)), 0.76, 0.96, "star", 0.13)
	_panel(k, _on(Vector3.LEFT, Vector3(WAY_OUT, 2.96, mid)), 0.76, 0.66, "star", 0.13)


# A strip of peacock carpet up the steps, gold along its edges.
static func _runner(k: Dictionary, cx: float) -> void:
	var st := FK.s(k, "w_velvet")
	var t := 0.008
	var path := [Vector2(0.622 + t, 0.004)]
	for i in 4:
		var z := 0.6 - STEP * i
		var y := 0.2 * (i + 1)
		path.append_array([Vector2(z + 0.021 + t, y - 0.04), Vector2(z + 0.021 + t, y - 0.004), Vector2(z + 0.012, y + t)])
		path.append(Vector2(z - STEP + 0.021 + t, y + t) if i < 3 else Vector2(-0.86, y + t))
	var gold := Color(0.8, 0.58, 0.22, 1.0)
	for s: Array in [[-0.36, -0.33, gold], [-0.33, -0.3, PEACOCK], [-0.3, -0.285, gold], [-0.285, 0.285, PEACOCK], [0.285, 0.3, gold], [0.3, 0.33, PEACOCK], [0.33, 0.36, gold]]:
		FK.grp(st, 0.4)
		var along := 0.0
		for i in path.size() - 1:
			var a: Vector2 = path[i]
			var b: Vector2 = path[i + 1]
			var next := along + a.distance_to(b)
			FK.quad(st, [Vector3(cx + s[0], a.y, a.x), s[2], Vector2(s[0], along)], [Vector3(cx + s[1], a.y, a.x), s[2], Vector2(s[1], along)], [Vector3(cx + s[1], b.y, b.x), s[2], Vector2(s[1], next)], [Vector3(cx + s[0], b.y, b.x), s[2], Vector2(s[0], next)], Vector3(0, a.x - b.x, b.y - a.y))
			along = next


# Two crossed trumpets on a pair of wings, a star where they cross, on a gilt stem from y `foot`.
static func _emblem(k: Dictionary, at: Vector3, s: float, foot: float) -> void:
	var g := FK.s(k, "mr_gilt")
	if foot < at.y:
		R._bar(g, Vector3(at.x, (foot + at.y) * 0.5, at.z - 0.03), Vector3.BACK, Vector3.RIGHT, Vector3(0.022, at.y - foot, 0.022), GILT, true)
	for sg: float in [-1.0, 1.0]:
		_wing(g, Transform3D(Basis(Vector3(sg, 0, 0), Vector3.UP, Vector3.BACK), at + Vector3(sg * 0.02, -0.02, 0)), s * 0.72, s * 0.3, 6, GILT, false)
		var dir := Vector3(sg * 0.74, 0.67, 0.0).normalized()
		var side := dir.cross(Vector3.BACK)
		FK.into(g, Transform3D(Basis(side, dir, side.cross(dir)), at + Vector3(0, 0, 0.06 + 0.012 * sg) - dir * s * 0.42), func(t: SurfaceTool) -> void:
			var c := W.al(GOLD, 0.0)
			FK.turn(t, [[0.0, 0.0, c], [0.02 * s, 0.0], [0.012 * s, 0.05 * s], [0.02 * s, 0.6 * s], [0.055 * s, 0.82 * s], [0.118 * s, 0.9 * s], [0.1 * s, 0.895 * s, W.al(GOLD.darkened(0.55), 1.0), true], [0.0, 0.76 * s]], 9))
	R._star(g, Transform3D(Basis(), at + Vector3(0, 0, 0.082)), s * 0.17, s * 0.05, GILT)
	R._star(g, Transform3D(Basis(Vector3.UP, PI), at + Vector3(0, 0, 0.04)), s * 0.17, s * 0.02, GILT)


# The outer tower: three great pipes, two on the ground with a gap between them that leads through the case, the third over it.
static func _great(k: Dictionary) -> void:
	var g := FK.s(k, "mr_gilt")
	var iv := FK.s(k, "mr_paint")
	var lu := FK.s(k, "mr_lustro")
	var wd := FK.s(k, "mr_wood")
	var ni := FK.s(k, "co_night")
	var gap := 2.3
	var foot := [[0.036, 0.0], [0.036, 0.13], [0.03, 0.142, true], [0.01, 0.17], [-0.002, 0.172]]
	_lay(lu, [Vector2(WAY_OUT, BACK), Vector2(WAY_OUT, FACE), Vector2(GAP_IN, FACE)], foot, DEEP, PLAN)
	_lay(lu, [Vector2(GAP_OUT, FACE), Vector2(OUT, FACE), Vector2(OUT, FACE - 0.03)], foot, DEEP, PLAN)
	_side(iv, WAY_OUT, 0.165, HEAD, BACK, FACE, IVORY, -1.0)
	_entab(k, [Vector2(WAY_OUT, BACK), Vector2(WAY_OUT, FACE), Vector2(WAY_OUT + 0.03, FACE)], 2.12, true, [0])
	_sheet(iv, WAY_OUT, GAP_IN, 0.165, gap, FACE, IVORY)
	_sheet(iv, GAP_OUT, OUT, 0.165, gap, FACE, IVORY)
	_sheet(ni, WAY_OUT, OUT, gap, 6.9, FACE, NIGHT)
	_entab(k, [Vector2(WAY_OUT + 0.045, FACE - 0.05), Vector2(WAY_OUT + 0.045, FACE), Vector2(OUT, FACE), Vector2(OUT, FACE - 0.03)], 6.86, false)
	_sheet_up(iv, WAY_OUT, OUT, 0.0, FACE, 7.236, IVORY)
	# through the gap: walnut, the long thin rods that open the pipes, a step
	for e: Array in [[GAP_IN, 1.0], [GAP_OUT, -1.0]]:
		_side(wd, e[0], 0.0, gap, BACK, FACE, WALNUT_DARK, e[1], true)
		for i in 6:
			R._bar(wd, Vector3(e[0] + e[1] * 0.004, 1.3, lerpf(-0.56, 0.12, i / 5.0)), Vector3(e[1], 0, 0), Vector3.BACK, Vector3(0.016, 1.96, 0.008), WALNUT.lightened(0.12))
		R._bar(g, Vector3(e[0] + e[1] * 0.004, 1.0, -0.22), Vector3(e[1], 0, 0), Vector3.UP, Vector3(0.03, 0.8, 0.014), GILT)
	_sheet_up(wd, GAP_IN, GAP_OUT, BACK, FACE, gap, WALNUT_DARK, false)
	F.board(wd, Vector3((GAP_IN + GAP_OUT) * 0.5, 0.2, -0.309), Vector3(GAP_OUT - GAP_IN + 0.01, 0.4, 1.178), WALNUT, 0, 0.008, 0.0)
	# what the two stand on
	for x: float in [12.135, 13.16]:
		FK.into(iv, Transform3D(Basis(), Vector3(x, 0, 0.6)), func(s: SurfaceTool) -> void:
			FK.turn(s, [[0.2, 0.12, IVORY], [0.2, 0.3], [0.222, 0.33, IVORY, true], [0.226, 0.37], [0.216, 0.384], [0.1, 0.4, IVORY, true], [0.0, 0.4]], 16))
		FK.into(lu, Transform3D(Basis(), Vector3(x, 0, 0.6)), func(s: SurfaceTool) -> void:
			FK.turn(s, [[0.232, 0.0, DEEP], [0.232, 0.09], [0.224, 0.104, DEEP, true], [0.2, 0.128]], 16))
		FK.into(g, Transform3D(Basis(), Vector3(x, 0, 0.6)), func(s: SurfaceTool) -> void:
			FK.turn(s, [[0.198, 0.124, GILT], [0.215, 0.139], [0.198, 0.154]], 16)
			FK.turn(s, [[0.198, 0.288, GILT], [0.214, 0.302], [0.198, 0.316]], 16)
			FK.turn(s, [[0.085, 0.398, GILT], [0.08, 0.424], [0.06, 0.43]], 12))
		for i in 7:
			var a := TAU * i / 12.0 - PI * 0.5
			var out := Vector3(sin(a), 0, cos(a))
			R._star(g, _on(out, Vector3(x, 0.22, 0.6) + out * 0.199), 0.036, 0.012, GILT, true)
		_pipe(k, Vector3(x, 0.4, 0.6), 0.0, 0.225, 0.98, 8.3, true, TIN, GOLD, 1.27 + 0.4 * (x - 12.0))
		_clasp(k, Vector3(x, 5.1, 0.6), 0.225)
	# what the third stands on
	var u := [Vector2(GREAT - 0.24, FACE - 0.01), Vector2(GREAT - 0.24, 0.62)]
	for i in range(1, 8):
		var a := PI * (i / 8.0 - 0.5)
		u.append(Vector2(GREAT + sin(a) * 0.24, 0.62 + cos(a) * 0.24))
	u.append_array([Vector2(GREAT + 0.24, 0.62), Vector2(GREAT + 0.24, FACE - 0.01)])
	_lay(iv, u, [[-0.225, 1.97], [-0.2, 1.975], [-0.17, 2.01], [-0.15, 2.07], [-0.07, 2.2], [-0.02, 2.3], [-0.008, 2.335]], PEACOCK, PLAN, true)
	var low := []
	var off := _miters(u, false)
	for i in u.size():
		low.append((u[i] as Vector2) + (off[i] as Vector2) * -0.225)
	_lid(iv, low, 1.97, PEACOCK, PLAN, false)
	_lay(iv, u, [[0.0, 2.33], [0.0, 2.45]], IVORY, PLAN, true)
	_lay(g, u, [[-0.002, 2.318], [0.014, 2.324], [0.018, 2.336], [0.014, 2.348], [-0.002, 2.354]], GILT, PLAN, true)
	_lay(iv, u, [[0.0, 2.44], [0.008, 2.45], [0.016, 2.475], [0.016, 2.51, true], [0.01, 2.52, true], [0.0, 2.54]], IVORY, PLAN, true)
	_lid(iv, u, 2.54, IVORY, PLAN)
	for i in 7:
		var a := PI * ((i + 0.5) / 7.0 - 0.5)
		var out := Vector3(sin(a), 0, cos(a))
		R._star(g, _on(out, Vector3(GREAT, 2.4, 0.62) + out * 0.238), 0.034, 0.012, GILT, true)
	for i in 6:
		_lobe(g, Vector3(GREAT, 0, 0.62), PI * ((i + 0.5) / 6.0 - 0.5), [[0.056, 1.99], [0.075, 2.012], [0.095, 2.075], [0.172, 2.2], [0.216, 2.29]], 0.098, 0.47, W.al(GILT, 0.05))
	_pipe(k, Vector3(GREAT, 2.54, 0.605), 0.0, 0.25, 0.86, 9.0, true, TIN, GOLD, 1.81)
	_clasp(k, Vector3(GREAT, 5.4, 0.605), 0.25)
	_halo(k, Vector3(GREAT, 9.42, 0.47), 0.38, 0.034, 26, [Vector3(GREAT - 0.21, 8.99, 0.52), Vector3(GREAT + 0.21, 8.99, 0.52), Vector3(GREAT, 8.99, 0.83)])
	# a strip that closes it against the wall beside it
	R._bar(iv, Vector3((OUT + 13.396) * 0.5, 5.17, 0.12), Vector3.BACK, Vector3.UP, Vector3(10.34, 13.392 - OUT, FACE + 0.02), IVORY.darkened(0.08), true)
	# its side, backstage
	_side(wd, OUT, 0.0, 7.24, BACK, FACE, WALNUT, 1.0, true)
	_side(wd, OUT, 7.24, 10.35, BACK, 0.0, WALNUT, 1.0, true)
	for e: Array in [[1.55, 1.1], [3.6, 2.6], [6.05, 1.9]]:
		_raised(k, _on(Vector3.RIGHT, Vector3(OUT, e[0], (BACK + FACE) * 0.5)), [Vector2(-0.38, -e[1] * 0.5), Vector2(0.38, -e[1] * 0.5), Vector2(0.38, e[1] * 0.5), Vector2(-0.38, e[1] * 0.5)])


# A gilt band round a great pipe with a star on it.
static func _clasp(k: Dictionary, at: Vector3, r: float) -> void:
	var g := FK.s(k, "mr_gilt")
	FK.into(g, Transform3D(Basis(), at), func(s: SurfaceTool) -> void:
		FK.turn(s, [[r - 0.004, -0.06, GILT], [r + 0.012, -0.05], [r + 0.007, 0.0], [r + 0.012, 0.05], [r - 0.004, 0.06]], 14))
	R._star(g, Transform3D(Basis(), at + Vector3(0, 0, r + 0.004)), 0.1, 0.03, GILT)


# The arch between the cases: coffers under it, a carved hem along its edge, laurel on its face, pipes on it, the evening behind them.
static func _over(k: Dictionary) -> void:
	var g := FK.s(k, "mr_gilt")
	var iv := FK.s(k, "mr_paint")
	var lu := FK.s(k, "mr_lustro")
	var ni := FK.s(k, "co_night")
	var xs := [0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, IN]
	var line := xs.map(func(x: float) -> Vector3: return Vector3(x, _sofa(x), 0.0))
	_beam(k, line, EDGE)
	# underneath: a coffer to every meter, a star in each
	var deep := EDGE - 0.03 - BACK
	var zc := (EDGE - 0.03 + BACK) * 0.5
	for i in 9:
		var a: Vector3 = line[i]
		var b: Vector3 = line[i + 1]
		var x := (b - a).normalized()
		var xf := Transform3D(Basis(x, Vector3.BACK, x.cross(Vector3.BACK)), (a + b) * 0.5 + Vector3(0, 0, zc))
		var left := F.mitred(iv, a.distance_to(b), deep, [[0.0, 0.0, 1.0], [0.1, 0.0, 1.0], [0.104, -0.008, 1.0, true, 0.9], [0.112, -0.085, 1.0, true, 0.72]], IVORY, xf)
		var gl := F.mitred(g, left.x, left.y, [[0.0, -0.05, 0.15], [0.02, -0.056, 0.1], [0.034, -0.085, 0.15]], GILT, xf)
		R._flat(ni, [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)].map(func(p: Vector2) -> Vector3: return xf * Vector3(p.x * (gl.x + 0.002), p.y * (gl.y + 0.002), -0.084)), W.al(NIGHT.lightened(0.04), 0.0), xf.basis.z)
		R._star(g, xf * Transform3D(Basis(), Vector3(0, 0, -0.084)), 0.3, 0.05, GILT)
	# laurel along its face, toward the middle
	for i in 45:     # (the wings lie over the rest)
		var x := 9.0 - 0.15 * (i + 0.5)
		var d := Vector2(-0.15, _sofa(x - 0.15) - _sofa(x)).normalized()
		var s := Vector2(-d.y, d.x)
		for up: float in [-1.0, 1.0]:
			R._leaf_flat(g, Vector3(x, _sofa(x) + 0.166, EDGE), (d * 0.83 + s * up * 0.56).normalized(), 0.165, 0.058, 0.018, GILT)
	_hem(k)
	# the evening, from the shelf to the top; a moulding under the ceiling
	for i in 9:
		var a: float = xs[i]
		var b: float = xs[i + 1]
		R._flat(ni, [Vector3(a, _shelf(a), 0), Vector3(b, _shelf(b), 0), Vector3(b, 10.25, 0), Vector3(a, 10.25, 0)], NIGHT, Vector3.BACK)
	_sheet(ni, IN, OUT, LINTEL + 0.3, 10.25, 0.0, NIGHT)
	var top := [Vector2(0, 0), Vector2(13.3, 0), Vector2(13.3, -0.05)]
	_lay(iv, top, [[0.0, 10.2], [0.018, 10.208], [0.03, 10.24], [0.062, 10.268], [0.062, 10.276, true], [0.075, 10.284, true], [0.075, 10.334, true], [0.064, 10.35, true], [-0.05, 10.35]], IVORY, PLAN)
	_lay(g, top, [[-0.002, 10.17], [0.014, 10.175], [0.018, 10.188], [0.014, 10.201], [-0.002, 10.206]], GILT, PLAN)
	# a small tower, and a row of pipes each side of it
	var c := Vector2(3.75, 0.4)
	_perch(k, _bay(c.x, c.y, 0.4, 5), c, 0.4, 5, _sofa(c.x))
	_tower(k, c, _sofa(c.x) + 0.44, 0.29, 0.087, 5, [9.42, 9.24, 9.02], [0.5, 0.44, 0.36], false, TIN, GOLD)
	_halo(k, Vector3(c.x, 9.72, c.y + 0.12), 0.26, 0.026, 22, [Vector3(c.x, 9.41, c.y + 0.36), Vector3(c.x - 0.18, 9.23, c.y + 0.26), Vector3(c.x + 0.18, 9.23, c.y + 0.26)])
	var z := 0.44
	_row(k, 0.81, 3.3, 15, z, _shelf, func(f: float) -> float: return lerpf(9.24, 9.02, f) - 0.52 * pow(sin(f * PI), 1.1), func(f: float) -> float: return 0.27 + 0.1 * sin(f * PI), GOLD, TIN)
	_row(k, 4.2, IN - 0.04, 26, z, _shelf, func(f: float) -> float: return lerpf(9.02, 9.3, f) - 0.95 * pow(sin(f * PI), 1.1), func(f: float) -> float: return 0.27 + 0.16 * sin(f * PI), GOLD, TIN)
	_emblem(k, Vector3(6.6, 8.98, z + 0.02), 0.95, 8.1)


# What a tower on the arch stands on, from y: a gilt basket that comes out of the arch's face, an ivory frieze, a cornice. 0.44 high.
static func _perch(k: Dictionary, bay: Array, c: Vector2, app: float, n: int, y: float) -> void:
	var g := FK.s(k, "mr_gilt")
	var iv := FK.s(k, "mr_paint")
	var from := EDGE + 0.002 - c.y - app      # (its lowest edge lies in the arch's face)
	_lay(iv, bay, [[from, y + 0.005], [from * 0.8, y + 0.012], [from * 0.42, y + 0.05], [from * 0.14, y + 0.11], [0.0, y + 0.176]], PEACOCK, PLAN)
	_lay(g, bay, [[-0.002, y + 0.168], [0.012, y + 0.176], [0.016, y + 0.19], [0.012, y + 0.202], [-0.002, y + 0.208]], GILT, PLAN)
	_lay(iv, bay, [[0.0, y + 0.2], [0.0, y + 0.335]], IVORY, PLAN)
	_lay(iv, bay, [[-0.001, y + 0.328], [0.014, y + 0.336], [0.026, y + 0.36], [0.036, y + 0.37], [0.036, y + 0.376, true], [0.036, y + 0.412, true], [0.026, y + 0.424, true], [0.0, y + 0.44]], IVORY, PLAN)
	_lid(iv, bay, y + 0.44, IVORY.darkened(0.1), PLAN)
	for i in n:
		var a := PI * ((i + 0.5) / n - 0.5)
		var out := Vector3(sin(a), 0, cos(a))
		if n / 2 != i or n < 9:
			R._star(g, _on(out, Vector3(c.x, y + 0.268, c.y) + out * app), 0.056, 0.014, GILT, true)
		var foot := app + from * 0.42 + 0.006
		if c.y + cos(a) * foot > EDGE - 0.02:
			_lobe(g, Vector3(c.x, y, c.y), a, [[app + from * 0.8, 0.014], [app + from * 0.42, 0.05], [app + from * 0.14, 0.11], [app - 0.004, 0.162]], 2.0 * app * tan(PI * 0.5 / n) * 0.86, 1.86 * tan(PI * 0.5 / n), W.al(GILT, 0.05))


# The carved hem hanging from the arch's edge: shields of peacock in gilt rims with a star, a drop between each two.
static func _hem(k: Dictionary) -> void:
	var g := FK.s(k, "mr_gilt")
	var iv := FK.s(k, "mr_paint")
	var rim := [Vector2(-0.262, 0.0), Vector2(-0.262, -0.095), Vector2(-0.225, -0.15), Vector2(-0.12, -0.178), Vector2(0.0, -0.24), Vector2(0.12, -0.178), Vector2(0.225, -0.15), Vector2(0.262, -0.095), Vector2(0.262, 0.0)]
	var z0 := EDGE - 0.03
	for i in 15:
		var cx := 0.3 + 0.6 * i
		var at := func(p: Vector2, z: float) -> Array:
			return [Vector3(cx + p.x, _sofa(cx + p.x) + p.y, z), GILT, p]
		var n := rim.size()
		var small := rim.map(func(p: Vector2) -> Vector2: return Vector2(0, -0.095) + (p - Vector2(0, -0.095)) * Vector2(0.84, 0.72))
		for j in n - 1:
			var d := (rim[j + 1] as Vector2) - (rim[j] as Vector2)
			FK.grp(g, 0.3)
			FK.quad(g, at.call(rim[j], z0), at.call(rim[j + 1], z0), at.call(rim[j + 1], EDGE + 0.004), at.call(rim[j], EDGE + 0.004), Vector3(d.y, -d.x, 0))
		for j in n:
			FK.grp(g, 0.3)
			FK.quad(g, at.call(rim[j], EDGE + 0.004), at.call(rim[(j + 1) % n], EDGE + 0.004), at.call(small[(j + 1) % n], EDGE + 0.024), at.call(small[j], EDGE + 0.024), Vector3.BACK)
		R._flat(iv, small.map(func(p: Vector2) -> Vector3: return (at.call(p, EDGE + 0.024) as Array)[0]), PEACOCK, Vector3.BACK)
		R._flat(g, rim.map(func(p: Vector2) -> Vector3: return (at.call(p, z0) as Array)[0]), W.al(GILT.darkened(0.2), 0.6), Vector3.FORWARD)
		R._star(g, Transform3D(Basis(), Vector3(cx, _sofa(cx) - 0.1, EDGE + 0.024)), 0.062, 0.014, GILT, true)
		if i > 0:
			_tassel(g, 0.6 * i)


static func _tassel(g: SurfaceTool, x: float) -> void:
	FK.into(g, Transform3D(Basis(), Vector3(x, _sofa(x), EDGE - 0.008)), func(s: SurfaceTool) -> void:
		FK.turn(s, [[0.0, -0.205, GILT], [0.027, -0.165], [0.012, -0.1], [0.007, 0.0]], 6))


# The middle tower of the arch: nine pipes, a halo over them, wings out along the arch each side.
static func _middle(k: Dictionary) -> void:
	var g := FK.s(k, "mr_gilt")
	var c := Vector2(0.0, 0.1)
	var y := _sofa(0.0)
	_perch(k, _bay(c.x, c.y, 0.74, 9), c, 0.74, 9, y)
	R._star(g, Transform3D(Basis(), Vector3(0, y + 0.24, 0.848)), 0.17, 0.045, GILT)
	_tower(k, c, y + 0.44, 0.61, 0.101, 9, [10.02, 9.9, 9.74, 9.55, 9.34], [0.62, 0.58, 0.52, 0.45, 0.38], false, TIN, GOLD)
	_halo(k, Vector3(0, 10.28, c.y + 0.3), 0.46, 0.036, 32, [Vector3(0, 10.01, 0.78), Vector3(-0.38, 9.73, 0.57), Vector3(0.38, 9.73, 0.57)])
	for sg: float in [-1.0, 1.0]:
		_wing(g, Transform3D(Basis(Vector3(sg, 0, 0), Vector3.UP, Vector3.BACK), Vector3(sg * 0.7, y + 0.24, EDGE + 0.09)), 1.95, 0.42, 12, GILT)
	_tassel(g, 0.0)
	F.board(FK.s(k, "mr_wood"), Vector3(0, 8.44, -0.818), Vector3(0.12, 0.36, 0.162), WALNUT_DARK, 0, 0.006, 0.0)


# A raised panel on a walnut frame, any shape with no corner turned in (against the clock).
static func _raised(k: Dictionary, xf: Transform3D, pts: Array) -> void:
	var wd := FK.s(k, "mr_wood")
	_lay(wd, pts, [[0.075, 0.022], [0.066, 0.022, true], [0.012, 0.006, true], [0.0, 0.0]], WALNUT.lightened(0.05), xf, false, true, 0.55)
	var off := _miters(pts, true)
	var top := []
	for i in pts.size():
		top.append((pts[i] as Vector2) + (off[i] as Vector2) * 0.075)
	_lid(wd, top, 0.022, WALNUT.lightened(0.08), xf, true, fposmod(xf.origin.y * 0.7 + pts[0].x * 0.31, 0.99))


# The back: walnut, framed and paneled, trunks that bring the wind, small pipes that take it from them.
static func _behind(k: Dictionary) -> void:
	var wd := FK.s(k, "mr_wood")
	var tin := FK.s(k, "co_pipe")
	var out := Vector3.FORWARD
	# the panels' ground
	var xs := [0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, IN]
	for i in 9:
		var a: float = xs[i]
		var b: float = xs[i + 1]
		R._flat(wd, [Vector3(a, _sofa(a), BACK), Vector3(b, _sofa(b), BACK), Vector3(b, 10.35, BACK), Vector3(a, 10.35, BACK)], WALNUT, out, 0.4, true)
	_sheet(wd, IN, WAY_IN, 0.0, 10.35, BACK, WALNUT, out, true)
	_sheet(wd, WAY_OUT, GAP_IN, 0.0, 10.35, BACK, WALNUT, out, true)
	_sheet(wd, GAP_IN, GAP_OUT, 2.3, 10.35, BACK, WALNUT, out, true)
	_sheet(wd, GAP_OUT, OUT, 0.0, 10.35, BACK, WALNUT, out, true)
	var head := _head()
	for i in 12:
		var a: Vector2 = head[i]
		var b: Vector2 = head[i + 1]
		R._flat(wd, [Vector3(a.x, a.y, BACK), Vector3(b.x, b.y, BACK), Vector3(b.x, 10.35, BACK), Vector3(a.x, 10.35, BACK)], WALNUT, out, 0.7, true)
	# its frame: what runs up stands 3 cm out, what runs across a hair less
	var post := func(x: float, w: float, y0: float, y1: float) -> void:
		R._bar(wd, Vector3(x, (y0 + y1) * 0.5, BACK - 0.0157), Vector3.FORWARD, Vector3.RIGHT, Vector3(w, y1 - y0, 0.0305), WALNUT)
	var rail := func(x0: float, x1: float, y: float, h: float) -> void:
		R._bar(wd, Vector3((x0 + x1) * 0.5, y, BACK - 0.0137), Vector3.FORWARD, Vector3.UP, Vector3(h, x1 - x0 - 0.008, 0.0265), WALNUT)
	var posts := [0.0, 1.5, 3.0, 4.5, 6.0, 7.5]
	for x: float in posts.slice(1):
		post.call(x, 0.15, _sofa(x) + 0.12, 10.344)
	post.call(0.04, 0.08, _sofa(0.0) + 0.12, 10.344)
	post.call(IN + 0.075, 0.15, 0.9, 10.344)
	post.call(WAY_IN - 0.08, 0.16, 0.9, 10.344)
	post.call(WAY_OUT + 0.08, 0.16, 0.9, 10.344)
	post.call(OUT - 0.075, 0.15, 0.9, 10.344)
	rail.call(0.002, OUT, 10.27, 0.16)
	rail.call(0.002, OUT, 8.72, 0.14)
	ST._slide(wd, xs.map(func(x: float) -> Vector3: return Vector3(x, _sofa(x), 0.0)), [[-BACK, 0.0], [0.741, 0.0], [0.745, 0.006, true], [0.745, 0.17], [0.739, 0.18, true], [-BACK, 0.18]], WALNUT, out)
	for y: float in [2.42, 5.6]:
		rail.call(IN, WAY_IN, y, 0.14)
	for y: float in [4.1, 6.5]:
		rail.call(WAY_IN - 0.02, WAY_OUT + 0.02, y, 0.14)
	rail.call(WAY_OUT, OUT, 2.42, 0.2)
	rail.call(WAY_OUT, OUT, 5.6, 0.14)
	# panels: two rows over the arch, two or three in the cases
	for i in 6:
		var a: float = [0.08, 1.575, 3.075, 4.575, 6.075, 7.575][i]
		var b: float = [1.425, 2.925, 4.425, 5.925, 7.425, IN][i]
		var g := 0.05
		_raised(k, REAR * Transform3D(Basis(), Vector3(0, 0, -BACK)), [Vector2(a + g, _sofa(a) + 0.18 + g), Vector2(b - g, _sofa(b) + 0.18 + g), Vector2(b - g, 8.2), Vector2(a + g, 8.2)])
		_raised(k, REAR * Transform3D(Basis(), Vector3(0, 0, -BACK)), [Vector2(a + g, 8.84), Vector2(b - g, 8.84), Vector2(b - g, 10.14), Vector2(a + g, 10.14)])
	for e: Array in [[IN + 0.15, 9.5, 1.0, 2.3], [9.98, WAY_IN - 0.16, 1.0, 2.3], [IN + 0.15, 9.5, 2.54, 5.48], [9.98, WAY_IN - 0.16, 2.54, 5.48], [IN + 0.15, 9.5, 5.72, 8.2], [9.98, WAY_IN - 0.16, 5.72, 8.2],
			[WAY_IN, WAY_OUT, 4.22, 6.38], [WAY_IN, WAY_OUT, 6.62, 8.2], [WAY_IN, WAY_OUT, 8.84, 10.14], [IN + 0.15, WAY_IN - 0.16, 8.84, 10.14], [WAY_OUT + 0.16, OUT - 0.15, 8.84, 10.14],
			[WAY_OUT + 0.16, 12.42, 2.57, 5.48], [12.88, OUT - 0.15, 2.57, 5.48], [WAY_OUT + 0.16, 12.42, 5.72, 8.2], [12.88, OUT - 0.15, 5.72, 8.2]]:
		_raised(k, REAR * Transform3D(Basis(), Vector3(0, 0, -BACK)), [Vector2(e[0] + 0.04, e[2]), Vector2(e[1] - 0.04, e[2]), Vector2(e[1] - 0.04, e[3]), Vector2(e[0] + 0.04, e[3])])
	# round the two ways through
	_lay(wd, head, [[0.14, -BACK], [0.14, 0.738, true], [0.13, 0.747, true], [0.0, 0.747, true], [0.0, -BACK]], WALNUT, REAR, true)
	for x: float in [WAY_IN - 0.077, WAY_OUT + 0.077]:
		R._bar(wd, Vector3(x, HEAD - 0.02, BACK - 0.024), Vector3.FORWARD, Vector3.UP, Vector3(0.07, 0.15, 0.046), WALNUT_DARK)
	for x: float in [GAP_IN - 0.06, GAP_OUT + 0.06]:
		post.call(x, 0.12, 0.9, 2.33)
	# a foot to it, where the stage begins
	for e: Array in [[9.0, 10.5], [11.9, 12.365], [12.925, 13.4]]:
		F.board(wd, Vector3((e[0] + e[1]) * 0.5, 0.465, -0.803), Vector3(e[1] - e[0], 0.93, 0.194), WALNUT_DARK, 0, 0.01, 0.0)
	# the trunks, a strap of leather over each joint
	F.board(wd, Vector3(6.55, 8.44, -0.816), Vector3(13.1, 0.32, 0.148), WALNUT.lightened(0.14), 0, 0.006, 0.0)
	for x: float in [2.2, 4.4, 6.6, 8.8, 11.1, 13.0]:
		R._bar(wd, Vector3(x, 8.44, -0.82), Vector3.FORWARD, Vector3.RIGHT, Vector3(0.09, 0.35, 0.158), WALNUT_DARK)
	for e: Array in [[9.74, 0.92, 0.36], [GREAT, 2.72, 0.36]]:
		F.board(wd, Vector3(e[0], (e[1] + 8.285) * 0.5, -0.808), Vector3(e[2], 8.285 - e[1], 0.134), WALNUT.lightened(0.14), 1, 0.006, 0.0)
		for y: float in [3.3, 5.05, 6.8]:
			R._bar(wd, Vector3(e[0], y, -0.812), Vector3.FORWARD, Vector3.UP, Vector3(0.09, float(e[2]) + 0.03, 0.146), WALNUT_DARK)
		F.board(wd, Vector3(e[0], e[1] + 0.03, -0.812), Vector3(float(e[2]) + 0.05, 0.08, 0.15), WALNUT_DARK, 0, 0.006, 0.0)
	for x: float in [0.75, 2.6, 3.4, 5.25, 6.15, 7.2, 10.95, 11.45]:
		FK.sweep(tin, [Vector3(x, 8.58, -0.815), Vector3(x, 9.22, -0.815), Vector3(x, 9.34, -0.8), Vector3(x, 9.41, -0.765), Vector3(x, 9.44, -0.7)], [0.042, 0.042, 0.042, 0.042, 0.042], TIN.darkened(0.12), 8, 0.4, Vector3.RIGHT, false)
		FK.into(FK.s(k, "mr_brass"), Transform3D(Basis(), Vector3(x, 8.6, -0.815)), func(s: SurfaceTool) -> void:
			FK.turn(s, [[0.066, -0.004, R.BRASS], [0.064, 0.014], [0.042, 0.03]], 8))


static func organ_solids() -> Array:
	var out := []
	var hull := func(pts: Array) -> Array:
		var c := ConvexPolygonShape3D.new()
		c.points = PackedVector3Array(pts)
		return [c, Vector3.ZERO, false]
	var post := func(x: float, z: float, r: float, y0: float, y1: float) -> Array:
		var c := CylinderShape3D.new()
		c.radius = r
		c.height = y1 - y0
		return [c, Vector3(x, (y0 + y1) * 0.5, z), false]
	var back := BACK - 0.03
	for sg: float in [-1.0, 1.0]:
		var box := func(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> Array:
			return R._solid(minf(x0 * sg, x1 * sg), maxf(x0 * sg, x1 * sg), y0, y1, z0, z1)
		# the inner tower, its foot and its pipes
		out.append(box.call(9.0, 10.5, 0.0, 9.1, back, FACE))
		out.append(box.call(9.0, 10.5, 0.0, 0.93, -0.9, back))
		for e: Array in [[0.59, 0.0, 2.5], [0.545, 2.5, 9.8]]:
			var pts := []
			for p: Vector2 in _bay(TOWER, FACE, e[0], 5):
				for y: float in [e[1], e[2]]:
					pts.append(Vector3(p.x * sg, y, p.y))
			out.append(hull.call(pts))
		# the way through: one slope over the steps, smooth to walk, from the floor a step before the first; what is over it
		var way := []
		for x: float in [10.5, 11.9]:
			for p: Vector2 in [Vector2(0.95, 0.0), Vector2(-0.45, 0.8), Vector2(-0.9, 0.8), Vector2(-0.9, 0.0)]:
				way.append(Vector3(x * sg, p.y, p.x))
		out.append(hull.call(way))
		out.append(box.call(10.5, 11.9, HEAD + 0.02, 9.1, back, FACE))
		# the outer tower: two legs, the gap between them with its step, what is over it, the pipes
		for e: Array in [[11.9, 12.37], [12.92, 13.4]]:
			out.append(box.call(e[0], e[1], 0.0, 2.3, back, FACE))
			out.append(box.call(e[0], e[1], 0.0, 0.93, -0.9, back))
		out.append(box.call(12.37, 12.92, 0.0, 0.4, -0.9, 0.28))
		out.append(box.call(11.9, 13.4, 2.3, 7.24, back, FACE))
		out.append(post.call(12.135 * sg, 0.6, 0.235, 0.0, 8.3))
		out.append(post.call(13.16 * sg, 0.6, 0.235, 0.0, 8.3))
		out.append(post.call(GREAT * sg, 0.62, 0.25, 1.98, 9.0))
		out.append(box.call(9.0, 13.4, 7.24, 10.35, back, 0.0))
		# the arch, in three lengths
		for i in 3:
			var pts := []
			for x: float in [3.0 * i, 3.0 * (i + 1)]:
				for z: float in [back, EDGE + 0.08]:
					pts.append_array([Vector3(x * sg, _sofa(x), z), Vector3(x * sg, _shelf(x), z)])
			out.append(hull.call(pts))
			out.append(box.call(3.0 * i, 3.0 * (i + 1), _shelf(3.0 * (i + 1)) - 0.05, 10.35, back, 0.0))
	return out


# ---------------------------------------------------------------- the console

const DESK_Z := -0.45      # the front of what stands behind the keys
const POST_Z := 0.09       # the front of the two posts beside them: a button goes on the right one, at x 1.12, y 0.9


# The jamb the stops stand in, in plan: a hollow curve from beside the keys out to the post.
static func _jamb() -> Array:
	var out := []
	for i in 11:
		var a := deg_to_rad(lerpf(14.0, 85.0, i / 10.0))
		out.append(Vector2(0.36 + 0.595 * sin(a), 0.13 - 0.595 * cos(a)))
	return out


static func keys(k: Dictionary) -> void:
	_both(k, _cheek)
	var wd := FK.s(k, "mr_wood")
	var iv := FK.s(k, "mr_paint")
	var g := FK.s(k, "mr_gilt")
	# behind the keys
	F.board(wd, Vector3(0, 0.616, -0.533), Vector3(1.94, 1.232, 0.17), WALNUT, 0, 0.004, 0.0)
	F.board(wd, Vector3(0, 0.05, -0.545), Vector3(1.96, 0.1, 0.2), WALNUT_DARK, 0, 0.006, 0.0)
	F.board(wd, Vector3(0, 1.128, -0.43), Vector3(1.06, 0.25, 0.06), WALNUT, 0, 0.004, 0.0)
	F.board(iv, Vector3(0, 1.268, -0.52), Vector3(1.1, 0.03, 0.27), IVORY, 0, 0.007, 0.0)
	for sg: float in [-1.0, 1.0]:
		_wing(g, Transform3D(Basis(Vector3(sg, 0, 0), Vector3.UP, Vector3.BACK), Vector3(sg * 0.055, 1.13, -0.4)), 0.4, 0.07, 8, GILT)
	FK.into(FK.s(k, "co_halo"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.14, -0.394)), func(s: SurfaceTool) -> void:
		var p := []
		for i in 7:
			var a := TAU * i / 6.0 - PI * 0.5
			p.append([0.05 + cos(a) * 0.007, sin(a) * 0.007])
		R._lathe(s, p, 17, GLOW))
	R._star(g, Transform3D(Basis(), Vector3(0, 1.14, -0.4)), 0.036, 0.012, GILT)
	# the back: three panels
	for i in 3:
		_panel(k, _on(Vector3.FORWARD, Vector3((i - 1) * 0.63, 0.67, -0.618)), 0.55, 0.98, "drop" if i != 1 else "star", 0.09 if i != 1 else 0.17)
	# the desk the keyboards stand on
	var edge := _jamb().filter(func(p: Vector2) -> bool: return p.y < 0.03).map(func(p: Vector2) -> Vector2: return p + Vector2(0.012, -0.008))
	var plan := [Vector2(-0.957, 0.045), Vector2(0.957, 0.045)]
	plan.append_array(_rev(edge))
	plan.append_array([Vector2(edge[0].x, DESK_Z - 0.02), Vector2(-edge[0].x, DESK_Z - 0.02)])
	plan.append_array(edge.map(func(p: Vector2) -> Vector2: return Vector2(-p.x, p.y)))
	_lid(wd, plan, 0.738, WALNUT, PLAN)
	_lid(wd, plan, 0.69, WALNUT_DARK, PLAN, false)
	F.run(wd, [[0.045, 0.69, 0.6], [0.058, 0.698, 0.6], [0.058, 0.73, 0.6], [0.045, 0.738, 0.6]], -0.957, 0.957, WALNUT, Transform3D(), false)
	_manuals(k)
	_score(k)
	_below(k)
	_bench(k)


static func _rev(a: Array) -> Array:
	var b := a.duplicate()
	b.reverse()
	return b


# The right side of it: the jamb with its stops, the post beside it.
static func _cheek(k: Dictionary) -> void:
	var wd := FK.s(k, "mr_wood")
	var iv := FK.s(k, "mr_paint")
	var g := FK.s(k, "mr_gilt")
	var lu := FK.s(k, "mr_lustro")
	var jamb := _jamb()
	_lay(wd, jamb, [[0.0, 0.0], [0.0, 1.2]], WALNUT, PLAN, true)
	_lay(wd, jamb, [[0.016, 0.0], [0.016, 0.09], [0.0, 0.1]], WALNUT_DARK, PLAN, true)
	_lay(g, jamb, [[-0.001, 1.165], [0.008, 1.168], [0.011, 1.176], [0.008, 1.184], [-0.001, 1.187]], GILT, PLAN, true)
	_lay(g, jamb, [[-0.001, 0.775], [0.006, 0.778], [0.008, 0.784], [0.006, 0.79], [-0.001, 0.793]], GILT, PLAN, true)
	_lay(iv, jamb, [[0.0, 1.195], [0.018, 1.205], [0.022, 1.225, true], [0.016, 1.238, true], [0.0, 1.24]], IVORY, PLAN, true)
	var over := jamb.duplicate()
	over.append_array([Vector2(0.957, 0.05), Vector2(0.957, -0.449)])
	_lid(wd, over, 1.237, WALNUT, PLAN)
	# the stops: five rows of five, some of them drawn
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	for i in 5:
		var a := deg_to_rad(24.0 + 12.4 * i)
		var out := Vector3(-sin(a), 0, cos(a))
		for j in 5:
			var pulled := 0.022 if rng.randf() < 0.3 else 0.0
			var at := Vector3(0.36 + 0.595 * sin(a), 0.838 + 0.074 * j + (0.012 if i % 2 == 1 else 0.0), 0.13 - 0.595 * cos(a))
			FK.into(iv, Transform3D(Basis(out.cross(Vector3.UP), out, Vector3.UP), at), func(s: SurfaceTool) -> void:
				var face: Color = [IVORY.lightened(0.25), IVORY.lightened(0.25), Color(0.1, 0.5, 0.52, 1.0), IVORY.lightened(0.25), IVORY.lightened(0.25)][j]
				var h := 0.02 + pulled
				FK.turn(s, [[0.0085, -0.003, WALNUT_DARK], [0.0085, h], [0.0185, h + 0.001, WALNUT_DARK, true], [0.021, h + 0.009], [0.018, h + 0.016], [0.0, h + 0.019, face, true]], 9))
	# the post
	F.board(wd, Vector3(1.1125, 0.62, -0.265), Vector3(0.325, 1.24, 0.71), WALNUT, 1, 0.005, 0.0)
	F.board(lu, Vector3(1.12, 0.045, -0.27), Vector3(0.352, 0.09, 0.756), DEEP, 0, 0.007, 0.0)
	F.board(iv, Vector3(1.118, 1.268, -0.27), Vector3(0.36, 0.056, 0.756), IVORY, 0, 0.012, 0.0)
	F.board(g, Vector3(1.118, 1.228, -0.27), Vector3(0.346, 0.022, 0.736), GILT, 0, 0.008, 0.0)
	var f := Vector3(1.12, 0.0, POST_Z)
	F.mitred(g, 0.284, 0.284, [[0.0, -0.001, 0.15], [0.003, 0.005, 0.1], [0.009, 0.005, 0.1], [0.012, -0.001, 0.15]], GILT, _on(Vector3.BACK, f + Vector3(0, 0.9, 0)))
	_panel(k, _on(Vector3.BACK, f + Vector3(0, 0.42, 0)), 0.27, 0.56, "drop", 0.055)
	_leaf(g, _on(Vector3.BACK, f), Vector2(0, 1.135), Vector2(1, 0), 0.12, 0.034, 0.01, GILT)
	_leaf(g, _on(Vector3.BACK, f), Vector2(0, 1.135), Vector2(-1, 0), 0.12, 0.034, 0.01, GILT)
	R._star(g, _on(Vector3.BACK, f + Vector3(0, 1.135, 0.003)), 0.042, 0.012, GILT, true)
	_panel(k, _on(Vector3.RIGHT, Vector3(1.275, 0.66, -0.27)), 0.6, 0.98, "star", 0.13)
	# a lamp on it
	FK.into(FK.s(k, "mr_brass"), Transform3D(Basis(), Vector3(1.12, 1.294, -0.12)), func(s: SurfaceTool) -> void:
		FK.turn(s, [[0.055, 0.0, R.BRASS], [0.055, 0.008], [0.03, 0.02], [0.011, 0.035], [0.014, 0.06], [0.009, 0.08], [0.009, 0.15], [0.03, 0.166], [0.04, 0.186], [0.034, 0.19, R.BRASS, true], [0.0, 0.18]], 12))
	FK.into(FK.s(k, "w_lit"), Transform3D(Basis(), Vector3(1.12, 1.536, -0.12)), func(s: SurfaceTool) -> void:
		FK.egg(s, Vector3(0.062, 0.062, 0.062), Color(1.0, 0.84, 0.58, 0.62), 7, 12))
	FK.into(FK.s(k, "co_halo"), Transform3D(Basis(Vector3.BACK, -0.16), Vector3(1.12, 1.632, -0.12)), func(s: SurfaceTool) -> void:
		var p := []
		for i in 6:
			var a := TAU * i / 5.0 - PI * 0.5
			p.append([0.052 + cos(a) * 0.0065, sin(a) * 0.0065])
		R._lathe(s, p, 15, GLOW))


# Four keyboards, each a step up and back.
static func _manuals(k: Dictionary) -> void:
	var wd := FK.s(k, "mr_wood")
	var iv := FK.s(k, "mr_paint")
	var g := FK.s(k, "mr_brass")
	var black := Color(0.05, 0.035, 0.03, 1.0)
	var each := 0.0236
	var x0 := -each * 18.0
	for m in 4:
		var y := 0.8 + 0.072 * m
		var z := 0.03 - 0.1 * m
		var end := z - 0.14
		F.board(wd, Vector3(0, y - 0.043, (z - 0.004 + end) * 0.5), Vector3(0.95, 0.042, z - 0.004 - end), WALNUT, 0, 0.003, 0.0)
		R._flat(iv, [Vector3(x0, y - 0.0195, z - 0.002), Vector3(-x0, y - 0.0195, z - 0.002), Vector3(-x0, y - 0.0195, end), Vector3(x0, y - 0.0195, end)], BLACK, Vector3.UP)
		for i in 36:
			var a := x0 + each * i + 0.0007
			var b := a + each - 0.0014
			var c := IVORY.lightened(0.35 - 0.1 * fposmod(i * 0.37 + m * 0.21, 1.0))
			FK.grp(iv, 0.2)
			FK.quad(iv, [Vector3(a, y, z), c, Vector2(0, 0)], [Vector3(b, y, z), c, Vector2(0, each)], [Vector3(b, y, end), c, Vector2(0.14, each)], [Vector3(a, y, end), c, Vector2(0.14, 0)], Vector3.UP)
			FK.grp(iv, 0.2)
			FK.quad(iv, [Vector3(a, y - 0.0195, z), c, Vector2(0, 0)], [Vector3(b, y - 0.0195, z), c, Vector2(0, each)], [Vector3(b, y, z), c, Vector2(0.02, each)], [Vector3(a, y, z), c, Vector2(0.02, 0)], Vector3.BACK)
			if i < 35 and i % 7 in [0, 1, 3, 4, 5]:
				R._bar(iv, Vector3(x0 + each * (i + 1), y + 0.0055, (z - 0.05 + end) * 0.5), Vector3.UP, Vector3.RIGHT, Vector3(0.0118, z - 0.05 - end, 0.011), black)
		for sg: float in [-1.0, 1.0]:
			F.board(wd, Vector3(sg * 0.4535, y - 0.004, (z + 0.004 + end) * 0.5), Vector3(0.055, 0.05, z + 0.004 - end), WALNUT_DARK, 2, 0.007, 0.0)
		for i in 7:
			if i == 3:
				continue
			FK.into(g, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3((i - 3) * 0.055, y - 0.041, z - 0.004)), func(s: SurfaceTool) -> void:
				FK.turn(s, [[0.0085, -0.001, R.BRASS], [0.0085, 0.003], [0.006, 0.004, IVORY.lightened(0.2), true], [0.0, 0.006]], 7))


# The music desk: walnut, a gilt lattice, on its ledge a score lying open; wings and a star over it.
static func _score(k: Dictionary) -> void:
	var wd := FK.s(k, "mr_wood")
	var g := FK.s(k, "mr_gilt")
	var lean := Basis(Vector3.RIGHT, -0.3)
	var at := Transform3D(lean, Vector3(0, 1.294, -0.44))      # (its foot's middle, its face's z)
	F.board(wd, at * Vector3(0, 0.215, -0.01), Vector3(0.92, 0.43, 0.02), WALNUT, 0, 0.004, 0.0, lean)
	F.board(wd, at * Vector3(0, 0.0, 0.024), Vector3(0.94, 0.02, 0.07), WALNUT, 0, 0.004, 0.0, lean)
	F.board(g, at * Vector3(0, 0.017, 0.054), Vector3(0.9, 0.016, 0.008), GILT, 0, 0.003, 0.0, lean)
	F.mitred(g, 0.9, 0.4, [[0.0, 0.0, 0.15], [0.004, 0.006, 0.1], [0.012, 0.006, 0.1], [0.016, 0.0, 0.15]], GILT, at * Transform3D(Basis(), Vector3(0, 0.222, 0)))
	for sg: float in [-1.0, 1.0]:
		R._star(g, at * Transform3D(Basis(), Vector3(sg * 0.35, 0.23, 0.0)), 0.062, 0.012, GILT)
		_leaf(g, at, Vector2(sg * 0.35, 0.315), Vector2(0, 1), 0.075, 0.034, 0.008, GILT)
		_leaf(g, at, Vector2(sg * 0.35, 0.145), Vector2(0, -1), 0.075, 0.034, 0.008, GILT)
		_panel(k, at * _on(Vector3.FORWARD, Vector3(sg * 0.22, 0.215, -0.02)), 0.36, 0.34, "star", 0.07)
		# a page, bowed up from the fold
		var page := func(u: float, v: float, up: float) -> Vector3:
			var x := sg * u * 0.235
			return at * Vector3(x, 0.03 + v * 0.315, 0.007 + 0.024 * sin(pow(u, 0.6) * PI) * (1.0 - 0.25 * u) + 0.006 * (1.0 - u) + up)
		FK.sheet(FK.s(k, "co_score"), 6, 1, func(i: int, j: int) -> Array:
			var u := i / 6.0
			return [page.call(u, j, 0.0), Color(0.93, 0.9, 0.8, 1.0), Vector2(u if sg > 0.0 else 1.0 - u, j)], sg > 0.0, 0.31 + 0.3 * sg)
		for j in 2:     # the leaves' edges
			FK.grp(FK.s(k, "co_score"), 0.3)
			for i in 6:
				var q := []
				for e: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 1]]:
					var p: Vector3 = page.call(e[0] / 6.0, j, 0.0)
					if e[1] == 1:
						p = at * Vector3((at.affine_inverse() * p).x, 0.03 + j * 0.315, -0.001)
					q.append([p, Color(0.8, 0.74, 0.6, 0.0), Vector2(e[0] / 6.0, 0.0)])
				FK.quad(FK.s(k, "co_score"), q[0], q[1], q[2], q[3], at.basis.y * (1.0 if j == 1 else -1.0))
		var rim := []
		for e: Array in [[0.0, 0.0], [1.0, 0.0], [1.0, 1.0], [0.0, 1.0]]:
			var p: Vector3 = page.call(1.0, e[0], 0.0)
			rim.append(p if e[1] == 0.0 else at * Vector3((at.affine_inverse() * p).x, 0.03 + float(e[0]) * 0.315, -0.001))
		R._flat(FK.s(k, "co_score"), rim, Color(0.8, 0.74, 0.6, 0.0), at.basis.x * sg)
		_wing(g, at * Transform3D(Basis(Vector3(sg, 0, 0), Vector3.UP, Vector3.BACK), Vector3(sg * 0.03, 0.475, -0.006)), 0.3, 0.075, 7, GILT, true)
	F.board(g, at * Vector3(0, 0.437, -0.01), Vector3(0.93, 0.016, 0.03), GILT, 0, 0.005, 0.0, lean)
	F.board(g, at * Vector3(0, 0.46, -0.012), Vector3(0.03, 0.05, 0.014), GILT, 1, 0.004, 0.0, lean)
	R._star(g, at * Transform3D(Basis(), Vector3(0, 0.505, 0.006)), 0.055, 0.016, GILT)
	R._star(g, at * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0.505, -0.006)), 0.055, 0.012, GILT)
	F.board(wd, Vector3(0, 1.38, -0.56), Vector3(0.07, 0.2, 0.026), WALNUT_DARK, 1, 0.004, 0.0)


# For the feet: the pedalboard, three shoes that open the swell, brass studs over them.
static func _below(k: Dictionary) -> void:
	var wd := FK.s(k, "mr_wood")
	var ir := FK.s(k, "mr_paint")
	F.board(wd, Vector3(0, 0.02, 0.1), Vector3(1.44, 0.04, 0.74), WALNUT_DARK, 0, 0.005, 0.0)
	F.board(wd, Vector3(0, 0.055, 0.455), Vector3(1.46, 0.11, 0.035), WALNUT, 0, 0.006, 0.0)
	for sg: float in [-1.0, 1.0]:
		F.board(wd, Vector3(sg * 0.715, 0.055, 0.1), Vector3(0.03, 0.11, 0.675), WALNUT, 2, 0.006, 0.0)
	F.board(wd, Vector3(0, 0.055, -0.255), Vector3(1.46, 0.11, 0.035), WALNUT, 0, 0.006, 0.0)
	var each := 1.37 / 18.0
	for i in 18:
		var x := -0.685 + each * (i + 0.5)
		R._bar(wd, Vector3(x, 0.066, 0.1), Vector3.UP, Vector3.RIGHT, Vector3(0.026, 0.672, 0.032), Color(0.62, 0.45, 0.27, 1.0))
		if i < 17 and i % 7 in [0, 1, 3, 4, 5]:
			R._bar(wd, Vector3(x + each * 0.5, 0.083, -0.115), Vector3.UP, Vector3.RIGHT, Vector3(0.024, 0.24, 0.066), Color(0.09, 0.06, 0.05, 1.0))
	for i in 3:
		F.board(ir, Vector3((i - 1) * 0.13, 0.25, -0.385), Vector3(0.1, 0.25, 0.022), Color(0.1, 0.09, 0.09, 1.0), 1, 0.005, 0.0, Basis(Vector3.RIGHT, -0.42))
		F.board(FK.s(k, "mr_brass"), Vector3((i - 1) * 0.13, 0.12, -0.41), Vector3(0.03, 0.05, 0.09), R.BRASS, 2, 0.004, 0.0)
	for sg: float in [-1.0, 1.0]:
		for i in 4:
			FK.into(FK.s(k, "mr_brass"), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sg * (0.25 + 0.06 * i), 0.3 + 0.02 * (i % 2), DESK_Z)), func(s: SurfaceTool) -> void:
				FK.turn(s, [[0.012, -0.002, R.BRASS], [0.012, 0.022], [0.018, 0.026], [0.018, 0.034], [0.0, 0.038]], 8))
	R._bar(FK.s(k, "mr_gilt"), Vector3(0, 0.44, DESK_Z + 0.003), Vector3.BACK, Vector3.UP, Vector3(0.012, 0.96, 0.01), GILT)


# The bench: two carved ends, a seat with a cushion of peacock velvet.
static func _bench(k: Dictionary) -> void:
	var wd := FK.s(k, "mr_wood")
	var g := FK.s(k, "mr_gilt")
	var z := 0.495
	for sg: float in [-1.0, 1.0]:
		F.board(wd, Vector3(sg * 0.765, 0.255, z), Vector3(0.036, 0.43, 0.24), WALNUT, 1, 0.006, 0.0)
		F.board(wd, Vector3(sg * 0.765, 0.02, z), Vector3(0.06, 0.04, 0.3), WALNUT_DARK, 2, 0.008, 0.0)
		_panel(k, _on(Vector3(sg, 0, 0), Vector3(sg * 0.783, 0.265, z)), 0.18, 0.34, "star", 0.055)
	F.board(wd, Vector3(0, 0.38, z), Vector3(1.5, 0.09, 0.028), WALNUT, 0, 0.005, 0.0)
	R._bar(g, Vector3(0, 0.38, z + 0.015), Vector3.BACK, Vector3.UP, Vector3(0.012, 1.4, 0.008), GILT)
	F.board(wd, Vector3(0, 0.485, z), Vector3(1.6, 0.034, 0.306), WALNUT, 0, 0.009, 0.0)
	var c := PEACOCK
	FK.into(FK.s(k, "w_velvet"), Transform3D(Basis(), Vector3(0, 0, z)), func(s: SurfaceTool) -> void:
		F.loft(s, [[1.48, 0.25, 0.03, 0.501, c], [1.52, 0.284, 0.045, 0.516, c], [1.52, 0.284, 0.045, 0.538, c], [1.49, 0.256, 0.04, 0.556, c], [1.38, 0.17, 0.03, 0.566, c]], Callable(), 2, 3))
	FK.into(g, Transform3D(Basis(), Vector3(0, 0, z)), func(s: SurfaceTool) -> void:
		F.cord(s, 1.522, 0.286, 0.045, 0.527, 0.0065, GILT))


static func keys_solids() -> Array:
	var out := [R._solid(-0.96, 0.96, 0.0, 1.28, -0.65, DESK_Z), R._solid(-0.5, 0.5, 0.69, 0.86, DESK_Z, 0.055), R._solid(-0.5, 0.5, 0.86, 1.02, DESK_Z, -0.1),
			R._solid(-0.47, 0.47, 1.28, 1.8, -0.64, -0.42), R._solid(-0.72, 0.72, 0.0, 0.1, -0.27, 0.47), R._solid(-0.8, 0.8, 0.0, 0.56, 0.345, 0.65)]
	for sg: float in [-1.0, 1.0]:
		out.append(R._solid(minf(0.95 * sg, 1.3 * sg), maxf(0.95 * sg, 1.3 * sg), 0.0, 1.3, -0.65, 0.11))
		# the jamb: the corner behind it, cut into three upright wedges
		var jamb := _jamb()
		for i in [0, 3, 6]:
			var a: Vector2 = jamb[i]
			var b: Vector2 = jamb[mini(i + 4, 10)] if i == 6 else jamb[i + 3]
			var c := ConvexPolygonShape3D.new()
			var pts := PackedVector3Array()
			for y: float in [0.0, 1.24]:
				for p: Vector2 in [a, b, Vector2(b.x, DESK_Z), Vector2(a.x, DESK_Z)]:
					pts.append(Vector3(p.x * sg, y, p.y))
			c.points = pts
			out.append([c, Vector3.ZERO, false])
	return out
