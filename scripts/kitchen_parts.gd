# The shapes the rebuilt kitchen set is made of (refined_kitchen.gd puts them together): plates, pots, jars,
# bottles, food... Each writes one thing into a SurfaceTool, standing on `at`, in vertex colours as they should
# look. Nothing here knows about models, materials or the game.
#
# Shading: meshes are smoothed afterwards (ClassicProps._end), and smoothing runs across every corner that shares a
# place and a smoothing group: so a box smoothed as one group looks inflated. grp() starts a new group (a crisp
# edge against whatever went before) and grp0() goes back to the common one. hbox() gives each face its own,
# lathe() starts one at every change of colour, slab() separates top, bottom and sides. The group also rides
# along in UV2, which is how into() carries it over to the copy.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")

const STEEL := Color(0.74, 0.76, 0.78)
const STEEL_D := Color(0.52, 0.54, 0.57)
const IRON := Color(0.16, 0.16, 0.17)
const CHINA := Color("d3dadd")     # (the dish rack's E action finds its plates by this colour)
const WHITE := Color(0.94, 0.94, 0.91)
const COPPER := Color(0.8, 0.46, 0.27)
const MAPLE := Color(0.84, 0.69, 0.47)
const OAK := Color(0.62, 0.4, 0.24)
const OAK_D := Color(0.48, 0.3, 0.17)
const VINYL := Color(0.9, 0.45, 0.14)
const MINT := Color(0.24, 0.78, 0.66)
const RED := Color(0.74, 0.13, 0.1)
const PAPER := Color(0.96, 0.95, 0.92)

static var _veh: GDScript


# ---------------------------------------------------------------- the kit

static var _group := 0


# A fresh SurfaceTool, ready for grp() (UV2 has to be there from the first vertex).
static func begin() -> SurfaceTool:
	var st := CP._begin()
	grp0(st)
	return st


static func grp(st: SurfaceTool) -> void:
	_group += 1
	st.set_smooth_group(_group)
	st.set_uv2(Vector2(_group, 0))


static func grp0(st: SurfaceTool) -> void:
	st.set_smooth_group(0)
	st.set_uv2(Vector2.ZERO)


# How many sides a round thing this big needs to look round (a facet no more than 2 mm off the curve).
static func sides(r: float) -> int:
	return clampi(int(ceil(PI / acos(clampf(1.0 - 0.002 / maxf(r, 0.004), -1.0, 1.0)))), 8, 64)


# A rounded box (vehicles.gd's soft_box): centre, full size, corner radius.
static func sb(st: SurfaceTool, c: Vector3, s: Vector3, r: float, col: Color, bas := Basis(), n := 3) -> void:
	if _veh == null:
		_veh = load("res://scripts/vehicles.gd")
	_veh.soft_box(st, c, s, r, col, bas, n)


# A box with crisp edges: each pair of faces a hair different in colour, so smoothing leaves the edges alone.
static func hbox(st: SurfaceTool, c: Vector3, s: Vector3, col: Color, bas := Basis()) -> void:
	var h := s * 0.5
	var ax := [bas.x.normalized(), bas.y.normalized(), bas.z.normalized()]
	for i in 3:
		for sg: float in [-1.0, 1.0]:
			var n: Vector3 = ax[i] * sg
			var a1: Vector3 = ax[(i + 1) % 3] * h[(i + 1) % 3]
			var a2: Vector3 = ax[(i + 2) % 3] * h[(i + 2) % 3]
			var fc: Vector3 = c + n * h[i]
			var shade := col.darkened(0.02 * i + (0.03 if sg < 0.0 else 0.0)) if i != 1 else (col if sg > 0.0 else col.darkened(0.12))
			grp(st)
			CP._quad(st, fc - a1 - a2, fc + a1 - a2, fc + a1 + a2, fc - a1 + a2, shade, n)
	grp0(st)


# Turned on a lathe round the y axis: prof = [[radius, y, colour?], ...]. The band from one point to the next
# takes the colour last given, so bands of one colour run smoothly into each other and a change of colour is
# a crisp edge. `squash` makes it oval (x and z).
static func lathe(st: SurfaceTool, prof: Array, at := Vector3.ZERO, n := 0, squash := Vector2.ONE) -> void:
	var rmax := 0.0
	for p: Array in prof:
		rmax = maxf(rmax, float(p[0]))
	if n <= 0:
		n = sides(rmax * maxf(squash.x, squash.y))
	var col := Color.WHITE
	grp(st)
	for i in prof.size() - 1:
		var p0: Array = prof[i]
		var p1: Array = prof[i + 1]
		if p0.size() > 2:
			if i > 0 and (p0[2] as Color) != col:
				grp(st)
			col = p0[2]
		var r0: float = p0[0]
		var y0: float = p0[1]
		var r1: float = p1[0]
		var y1: float = p1[1]
		for j in n:
			var a0 := TAU * j / n
			var a1 := TAU * (j + 1) / n
			var am := (a0 + a1) * 0.5
			var v00 := at + Vector3(cos(a0) * r0 * squash.x, y0, sin(a0) * r0 * squash.y)
			var v01 := at + Vector3(cos(a1) * r0 * squash.x, y0, sin(a1) * r0 * squash.y)
			var v10 := at + Vector3(cos(a0) * r1 * squash.x, y1, sin(a0) * r1 * squash.y)
			var v11 := at + Vector3(cos(a1) * r1 * squash.x, y1, sin(a1) * r1 * squash.y)
			var out := Vector3(cos(am), 0.0, sin(am)) * (y1 - y0) + Vector3.UP * -(r1 - r0)
			if out.length() < 0.00001:
				continue
			if r0 < 0.00001:
				CP._tri(st, v00, v10, v11, col, out)
			elif r1 < 0.00001:
				CP._tri(st, v00, v10, v01, col, out)
			else:
				CP._quad(st, v00, v10, v11, v01, col, out)
	grp0(st)


# A lump: an egg-shaped blob standing on `at` (r = half its size each way), lumpy if asked, `top` its colour up top.
static func blob(st: SurfaceTool, at: Vector3, r: Vector3, col: Color, lump := 0.0, phase := 0.0, top := Color(-1, 0, 0), lat := 7) -> void:
	var lon := sides(maxf(r.x, r.z))
	if top.r < 0.0:
		top = col
	var pt := func(i: int, j: int) -> Vector3:
		var t := PI * i / lat
		var a := TAU * j / lon
		var k := 1.0 + lump * (sin(a * 3.0 + phase + t * 2.0) * 0.6 + sin(a * 5.0 - phase * 1.7 + t * 3.0) * 0.4) * sin(t)
		return at + Vector3(cos(a) * sin(t) * r.x * k, r.y - cos(t) * r.y, sin(a) * sin(t) * r.z * k)
	for i in lat:
		var c0 := col.lerp(top, float(i) / lat)
		for j in lon:
			var v00: Vector3 = pt.call(i, j)
			var v01: Vector3 = pt.call(i, j + 1)
			var v10: Vector3 = pt.call(i + 1, j)
			var v11: Vector3 = pt.call(i + 1, j + 1)
			var out := (v00 + v11) * 0.5 - (at + Vector3.UP * r.y)
			if i == 0:
				CP._tri(st, v00, v10, v11, c0, out)
			elif i == lat - 1:
				CP._tri(st, v00, v10, v01, c0, out)
			else:
				CP._quad(st, v00, v10, v11, v01, c0, out)


# A flat shape cut from a board: its outline (x, z) round its own middle, from y0 up to y1.
static func slab(st: SurfaceTool, pts: Array, y0: float, y1: float, col: Color, at := Vector3.ZERO, side := Color(-1, 0, 0)) -> void:
	var c := Vector2.ZERO
	for p: Vector2 in pts:
		c += p
	c /= pts.size()
	if side.r < 0.0:
		side = col.darkened(0.07)
	var n := pts.size()
	grp(st)
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		CP._tri(st, at + Vector3(c.x, y1, c.y), at + Vector3(a.x, y1, a.y), at + Vector3(b.x, y1, b.y), col, Vector3.UP)
	grp(st)
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		CP._tri(st, at + Vector3(c.x, y0, c.y), at + Vector3(a.x, y0, a.y), at + Vector3(b.x, y0, b.y), col.darkened(0.15), Vector3.DOWN)
	grp(st)
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var mid := (a + b) * 0.5 - c
		# (a sharp corner in the outline is a crisp edge down the side too)
		var prev: Vector2 = pts[(i + n - 1) % n]
		if (a - prev).normalized().dot((b - a).normalized()) < 0.8:
			grp(st)
		CP._quad(st, at + Vector3(a.x, y0, a.y), at + Vector3(b.x, y0, b.y), at + Vector3(b.x, y1, b.y), at + Vector3(a.x, y1, a.y), side, Vector3(mid.x, 0.0, mid.y))
	grp0(st)


# A rounded rectangle's outline (for slab): w x d, corner radius r.
static func round_rect(w: float, d: float, r: float, per := 5) -> Array:
	var out := []
	for q in 4:
		var cx := (w * 0.5 - r) * (1.0 if q == 0 or q == 3 else -1.0)
		var cz := (d * 0.5 - r) * (1.0 if q < 2 else -1.0)
		for k in per + 1:
			var a := PI * 0.5 * q + PI * 0.5 * k / per
			out.append(Vector2(cx + cos(a) * r, cz + sin(a) * r))
	return out


# A circle's outline (for slab), wobbly if asked.
static func circle(r: float, wob := 0.0, phase := 0.0, n := 0) -> Array:
	if n <= 0:
		n = sides(r)
	var out := []
	for k in n:
		var a := TAU * k / n
		out.append(Vector2(cos(a), sin(a)) * r * (1.0 + wob * sin(a * 5.0 + phase) + wob * 0.6 * sin(a * 9.0 - phase)))
	return out


# Build something somewhere else: make it at the origin, and it lands turned, scaled and moved by xf.
# groups = false for a SurfaceTool that doesn't carry the smoothing group in UV2 (one not from begin(), such as
# refined_furniture's: writing UV2 into one whose first vertex had none is an engine error per vertex).
static func into(dst: SurfaceTool, xf: Transform3D, make: Callable, groups_too := true) -> void:
	var tmp := begin()
	make.call(tmp)
	var arr := tmp.commit_to_arrays()
	if arr[Mesh.ARRAY_VERTEX] == null:
		return
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var groups = arr[Mesh.ARRAY_TEX_UV2]
	for i in verts.size():
		var g := int(groups[i].x) if groups != null else 0
		dst.set_smooth_group(g)
		if groups_too:
			dst.set_uv2(Vector2(g, 0))
		dst.set_color(cols[i])
		dst.add_vertex(xf * verts[i])
	if groups_too:
		grp0(dst)
	else:
		dst.set_smooth_group(0)


static func tube(st: SurfaceTool, pts: Array, r: float, col: Color, n := 0) -> void:
	var radii := []
	for _p in pts:
		radii.append(r)
	CP._tube(st, pts, radii, col, n if n > 0 else maxi(6, sides(r)))


# An arc of `steps` points from angle a0 to a1 (radians) in the plane spanned by u and v, round c.
static func arc(c: Vector3, u: Vector3, v: Vector3, r: float, a0: float, a1: float, steps := 8) -> Array:
	var out := []
	for k in steps + 1:
		var a := lerpf(a0, a1, float(k) / steps)
		out.append(c + u * cos(a) * r + v * sin(a) * r)
	return out


# ---------------------------------------------------------------- tableware

# A dinner plate (0.71 across is the set's size: scale `k` for the small one).
static func plate(st: SurfaceTool, at: Vector3, k := 1.0, col := WHITE) -> void:
	var rim := col.darkened(0.03)
	lathe(st, [[0.0, 0.006, col.darkened(0.1)], [0.2 * k, 0.006], [0.215 * k, 0.0], [0.25 * k, 0.0], [0.262 * k, 0.012, col.darkened(0.06)],
			[0.35 * k, 0.05 * k + 0.01], [0.355 * k, 0.058 * k + 0.01, rim], [0.35 * k, 0.064 * k + 0.01], [0.342 * k, 0.062 * k + 0.01, col],
			[0.265 * k, 0.026], [0.24 * k, 0.02, col.lightened(0.02)], [0.0, 0.02]], at)


static func bowl(st: SurfaceTool, at: Vector3, k := 1.0, col := WHITE) -> void:
	lathe(st, [[0.0, 0.01, col.darkened(0.1)], [0.14 * k, 0.01], [0.15 * k, 0.0], [0.18 * k, 0.0], [0.19 * k, 0.012, col.darkened(0.04)],
			[0.27 * k, 0.07], [0.325 * k, 0.15], [0.35 * k, 0.215], [0.355 * k, 0.225, col.darkened(0.02)], [0.348 * k, 0.23],
			[0.338 * k, 0.224, col], [0.31 * k, 0.15], [0.25 * k, 0.075], [0.16 * k, 0.034], [0.0, 0.03]], at)


# Leftovers: smears of sauce and a few crumbs, on a plate or in a bowl (its inside floor at `at`, radius r).
static func scraps(st: SurfaceTool, at: Vector3, r: float, seed := 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for k in 3:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.1, 0.55) * r
		slab(st, circle(rng.randf_range(0.18, 0.3) * r, 0.22, k * 2.1, 12), 0.0005, 0.004, Color(0.45, 0.24, 0.1).lerp(Color(0.6, 0.2, 0.08), rng.randf()),
				at + Vector3(cos(a) * d, 0.0, sin(a) * d))
	for k in 9:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.05, 0.85) * r
		var s := rng.randf_range(0.012, 0.03)
		sb(st, at + Vector3(cos(a) * d, s * 0.4, sin(a) * d), Vector3(s, s * 0.8, s * 1.2), s * 0.3, Color(0.62, 0.45, 0.25).darkened(rng.randf() * 0.35),
				Basis(Vector3.UP, rng.randf() * TAU), 1)


# Stew: thick gravy with chunks of potato, coins of carrot, peas and pieces of beef half sunk in it (in a bowl or
# pot; surface radius r). (Ted, Dec 1: "the white potato things and peas in the stew there are too shiny too. They
# should be moist, but not shiny". Only the gravy is in the wet bucket `st`; the solids go in `solid`, which the
# caller makes matt, a damp rim of gravy round each.)
static func stew(st: SurfaceTool, at: Vector3, r: float, seed := 3, solid: SurfaceTool = null) -> void:
	if solid == null:
		solid = st
	var gravy := Color(0.46, 0.2, 0.07)
	lathe(st, [[r, 0.0, gravy.lightened(0.06)], [r * 0.85, 0.003, gravy], [r * 0.5, 0.005, gravy.darkened(0.06)], [0.0, 0.006]], at)   # (traced inward: it faces up)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := 17
	for k in n:
		# (a sunflower's spacing: they jostle but do not stand in one another)
		var a := k * 2.39996 + rng.randf_range(-0.2, 0.2)
		var d := sqrt((k + 0.4) / n) * r * 0.86
		var p := at + Vector3(cos(a) * d, 0.003, sin(a) * d)
		var turn := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.35, 0.35)) * Basis(Vector3.BACK, rng.randf_range(-0.3, 0.3))
		match (k * 2 + int(k / 5) * 3 + int(k / 3)) % 5:
			0, 3:   # potato: a chunk with uneven cut faces, floury
				var s := r * rng.randf_range(0.17, 0.23)
				sb(solid, p - Vector3.UP * s * 0.08, Vector3(s * 1.2, s * 0.8, s), s * 0.16, Color(0.84, 0.71, 0.41).darkened(rng.randf() * 0.1), turn, 2)
			1:   # carrot
				into(solid, Transform3D(turn, p + Vector3.UP * 0.005), func(t: SurfaceTool): lathe(t, [[0.0, -0.013, Color(0.86, 0.42, 0.08)],
						[r * 0.115, -0.013], [r * 0.12, 0.0], [r * 0.112, 0.012, Color(0.9, 0.48, 0.12)], [r * 0.05, 0.012, Color(0.92, 0.55, 0.18)], [0.0, 0.012]], Vector3.ZERO, 12))
			2:   # beef
				var s := r * rng.randf_range(0.16, 0.22)
				sb(solid, p - Vector3.UP * s * 0.12, Vector3(s * 1.25, s * 0.75, s), s * 0.14, Color(0.3, 0.14, 0.08), turn, 2)
				for j in 3:
					sb(solid, p + turn * Vector3(0, s * 0.26, (j - 1) * s * 0.26), Vector3(s * 1.0, s * 0.05, s * 0.07), s * 0.02, Color(0.37, 0.19, 0.11), turn, 1)
			4:   # peas, in twos and threes
				for j in 3:
					blob(solid, p + Vector3(cos(j * 2.1 + k), 0.0, sin(j * 2.1 + k)) * r * 0.065 - Vector3.UP * r * 0.03, Vector3.ONE * r * 0.05, Color(0.27, 0.46, 0.13), 0.0, 0.0, Color(0.34, 0.52, 0.18), 5)
	for k in 14:   # flecks of herb
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * r * 0.85
		sb(solid, at + Vector3(cos(a) * d, 0.007, sin(a) * d), Vector3(r * 0.03, 0.001, r * 0.014), 0.0004, Color(0.2, 0.3, 0.08), Basis(Vector3.UP, rng.randf() * TAU), 1)


static func cutting_board(st: SurfaceTool, at: Vector3, w := 1.12, d := 0.75, t := 0.07) -> void:
	slab(st, round_rect(w, d, 0.05), 0.012, t, MAPLE, at, MAPLE.darkened(0.12))
	# the juice groove, the end-grain strips and four little feet
	var g := round_rect(w - 0.12, d - 0.12, 0.04)
	for i in g.size():
		var a: Vector2 = g[i]
		var b: Vector2 = g[(i + 1) % g.size()]
		tube(st, [at + Vector3(a.x, t - 0.004, a.y), at + Vector3(b.x, t - 0.004, b.y)], 0.008, MAPLE.darkened(0.3), 5)
	for k in 5:
		var x := -w * 0.5 + w * (k + 1) / 6.0
		hbox(st, at + Vector3(x, t + 0.0004, 0), Vector3(0.004, 0.0008, d - 0.16), MAPLE.darkened(0.18))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			lathe(st, [[0.0, 0.0, IRON], [0.022, 0.0], [0.025, 0.012], [0.0, 0.012]], at + Vector3(sx * (w * 0.5 - 0.09), 0.0, sz * (d * 0.5 - 0.09)), 10)


# A chef's knife lying flat is no use to the game (the model stands on its handle, blade up): point up.
static func knife(st: SurfaceTool, bs: SurfaceTool, at: Vector3, h := 0.86) -> void:   # (st: the wooden handle; bs: the steel)
	var hh := h * 0.33
	# the handle: dark wood scales with three brass rivets and a steel butt
	sb(st, at + Vector3(0.0, hh * 0.5 + 0.01, 0.0), Vector3(0.062, hh - 0.02, 0.04), 0.014, Color(0.2, 0.13, 0.09), Basis(), 3)
	lathe(bs, [[0.0, 0.0, STEEL_D], [0.026, 0.0], [0.03, 0.012], [0.028, 0.024], [0.0, 0.024]], at, 12, Vector2(1.0, 0.72))
	for k in 3:
		for sz: float in [-1.0, 1.0]:
			into(bs, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * sz), at + Vector3(0.0, hh * (0.25 + 0.25 * k), 0.0205 * sz)), func(t: SurfaceTool):
				lathe(t, [[0.0, 0.0, Color(0.85, 0.68, 0.32)], [0.007, 0.0], [0.006, 0.002], [0.0, 0.003]], Vector3.ZERO, 8))
	# the bolster and the blade: a straight spine, a curved belly up to the point, ground thin toward the edge
	sb(bs, at + Vector3(0.008, hh + 0.012, 0.0), Vector3(0.078, 0.03, 0.03), 0.008, STEEL_D, Basis(), 2)
	var spine := -0.028
	var pts := [Vector2(spine, hh + 0.02)]
	for k in 11:
		var t := float(k) / 10.0
		pts.append(Vector2(lerpf(0.155, 0.02, pow(t, 2.2)) * (1.0 - 0.05 * t), lerpf(hh + 0.02, h, t)))
	pts.append(Vector2(spine + 0.012, h - 0.01))
	var c := Vector2(0.03, (hh + h) * 0.5)
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		for sz: float in [-1.0, 1.0]:
			bs.set_smooth_group(900001 if sz > 0.0 else 900002)
			bs.set_uv2(Vector2(900001 if sz > 0.0 else 900002, 0))
			# (thick at the spine, a sliver at the edge: each face slopes in toward the belly)
			var za := 0.007 * sz * clampf(1.0 - (a.x - spine) / 0.18, 0.08, 1.0)
			var zb := 0.007 * sz * clampf(1.0 - (b.x - spine) / 0.18, 0.08, 1.0)
			CP._tri(bs, at + Vector3(c.x, c.y, 0.0045 * sz), at + Vector3(a.x, a.y, za), at + Vector3(b.x, b.y, zb), STEEL.lightened(0.08) if sz > 0.0 else STEEL, Vector3(0, 0, sz))
		bs.set_smooth_group(900003)
		bs.set_uv2(Vector2(900003, 0))
		CP._quad(bs, at + Vector3(a.x, a.y, -0.007 * clampf(1.0 - (a.x - spine) / 0.18, 0.08, 1.0)), at + Vector3(b.x, b.y, -0.007 * clampf(1.0 - (b.x - spine) / 0.18, 0.08, 1.0)),
				at + Vector3(b.x, b.y, 0.007 * clampf(1.0 - (b.x - spine) / 0.18, 0.08, 1.0)), at + Vector3(a.x, a.y, 0.007 * clampf(1.0 - (a.x - spine) / 0.18, 0.08, 1.0)),
				STEEL_D, Vector3((a + b).x * 0.5 - c.x, (a + b).y * 0.5 - c.y, 0.0))
	grp0(bs)


# ---------------------------------------------------------------- pots, pans and lids

# A pot: body radius r, height h, two riveted loop handles out along x. `fill` > 0: full of stew to that share.
static func pot(st: SurfaceTool, at: Vector3, r: float, h: float, col: Color, fill := 0.0) -> void:
	var dark := col.darkened(0.25)
	var wall := maxf(r * 0.035, 0.008)
	lathe(st, [[0.0, 0.0, dark], [r * 0.9, 0.0], [r * 0.97, r * 0.03, col], [r, r * 0.08], [r, h - wall * 1.5], [r + wall * 0.9, h - wall * 0.6, col.lightened(0.06)],
			[r + wall * 0.7, h], [r - wall, h, col.darkened(0.12)], [r - wall, r * 0.1], [r * 0.86, wall * 1.2, col.darkened(0.2)], [0.0, wall * 1.2]], at)
	for sx: float in [-1.0, 1.0]:
		var c := at + Vector3(sx * (r + wall * 0.5), h - r * 0.2, 0.0)
		tube(st, arc(c, Vector3(sx, 0, 0), Vector3(0, 0, 1), r * 0.3, -PI * 0.5, PI * 0.5, 8), maxf(r * 0.045, 0.008), dark, 8)
		for sz: float in [-1.0, 1.0]:
			sb(st, c + Vector3(0.0, 0.0, sz * r * 0.3), Vector3(r * 0.1, r * 0.13, r * 0.12), r * 0.025, dark, Basis(), 2)
	if fill > 0.0:
		stew(st, at + Vector3.UP * h * fill, r - wall * 1.2)


# A frying pan (or, deeper, a saucepan): radius r, height h, a long handle out along +z.
static func pan(st: SurfaceTool, at: Vector3, r: float, h: float, handle: float, col: Color) -> void:
	var wall := maxf(r * 0.03, 0.007)
	var flare := r * (0.82 if h < r * 0.6 else 0.94)
	lathe(st, [[0.0, 0.0, col.darkened(0.3)], [flare * 0.94, 0.0], [flare, h * 0.12, col], [r, h - wall], [r + wall * 0.5, h, col.lightened(0.05)], [r - wall, h, col.darkened(0.15)],
			[flare - wall, wall * 1.6 + h * 0.1], [flare * 0.9, wall * 1.2, col.darkened(0.3)], [0.0, wall * 1.2]], at)
	# the handle: a steel neck riveted on, then a long grip with a hanging hole
	var root := at + Vector3(0.0, h - wall * 2.0, r - wall)
	sb(st, root + Vector3(0.0, 0.0, 0.03), Vector3(r * 0.2, wall * 2.4, 0.08), wall * 0.8, STEEL_D, Basis(), 2)
	var grip := Basis(Vector3.RIGHT, -0.16)
	var gl := handle - 0.06
	sb(st, root + Vector3(0.0, 0.0, 0.06) + grip * Vector3(0.0, 0.0, gl * 0.5), Vector3(r * 0.16, r * 0.075, gl), r * 0.035, Color(0.13, 0.13, 0.14), grip, 3)
	into(st, Transform3D(grip, root + Vector3(0.0, 0.0, 0.06) + grip * Vector3(0.0, 0.0, gl - 0.035)), func(t: SurfaceTool):
		CP._ring(t, Vector3(0.0, r * 0.039, 0.0), r * 0.04, 0.004, STEEL, 10, 4))


# A lid: a low dome with a rolled rim, a steam vent and a knob.
static func lid(st: SurfaceTool, at: Vector3, r: float, h: float, col: Color, squash := Vector2.ONE) -> void:
	lathe(st, [[r * 0.94, 0.0, col.darkened(0.2)], [r, 0.0, col.lightened(0.04)], [r, 0.012], [r * 0.96, 0.022, col], [r * 0.7, h * 0.36], [r * 0.3, h * 0.52], [0.0, h * 0.56]], at, 0, squash)
	lathe(st, [[0.0, h * 0.5, IRON], [r * 0.07, h * 0.5], [r * 0.055, h * 0.72], [r * 0.14, h * 0.8], [r * 0.15, h * 0.93], [r * 0.09, h], [0.0, h]], at, 14)
	lathe(st, [[0.0, 0.0, IRON], [0.006, 0.0], [0.006, 0.003], [0.0, 0.003]], at + Vector3(r * 0.45 * squash.x, h * 0.47, 0.0), 6)


# ---------------------------------------------------------------- jars and bottles

# A storage jar (kinds A to D of the set): r its radius, h its height, `label` a paper label on the front.
static func jar(st: SurfaceTool, at: Vector3, kind: String, r: float, h: float, label := false) -> void:
	var body := {"A": Color(0.93, 0.94, 0.95), "B": Color(0.36, 0.39, 0.42), "C": Color(0.9, 0.78, 0.6), "D": Color(0.86, 0.6, 0.12)}[kind] as Color
	var cap := {"A": Color(0.45, 0.7, 0.9), "B": Color(0.25, 0.27, 0.3), "C": Color(0.62, 0.4, 0.26), "D": Color(0.42, 0.36, 0.33)}[kind] as Color
	var neck := r * 0.8
	var sh := h * 0.72    # where the shoulder starts
	var top := h * 0.82   # the top of the glass: the lid sits over it
	if kind == "C":   # a stoneware crock: a glazed band at the top, a cork bung
		lathe(st, [[0.0, 0.0, body.darkened(0.2)], [r * 0.9, 0.0], [r * 0.97, 0.02, body], [r, h * 0.3], [r * 0.98, sh], [r * 0.9, top - 0.01, Color(0.5, 0.33, 0.22)],
				[r * 0.86, top], [r * 0.9, top + 0.012], [r * 0.9, top + 0.03], [r * 0.78, top + 0.03, Color(0.4, 0.27, 0.18)], [r * 0.78, top], [0.0, top]], at)
		lathe(st, [[0.0, top, cap], [r * 0.76, top], [r * 0.8, h - 0.02], [r * 0.74, h, cap.lightened(0.08)], [0.0, h]], at)
	else:
		lathe(st, [[0.0, 0.0, body.darkened(0.25)], [r * 0.88, 0.0], [r * 0.97, 0.015, body], [r, 0.05], [r, sh - 0.03], [r * 0.96, sh], [neck, top - 0.02],
				[neck, top, body.darkened(0.1)], [0.0, top]], at)
		# a screw lid with a knurled edge
		var nk := sides(r)
		for j in nk:
			var a := TAU * j / nk
			hbox(st, at + Vector3(cos(a) * (neck + 0.02), (top + h) * 0.5 - 0.012, sin(a) * (neck + 0.02)), Vector3(0.006, h - top - 0.012, TAU * neck / nk * 0.5), cap.darkened(0.12), Basis(Vector3.UP, -a))
		lathe(st, [[neck + 0.018, top - 0.03, cap.darkened(0.1)], [neck + 0.02, top - 0.03, cap], [neck + 0.02, h - 0.012], [neck + 0.012, h, cap.lightened(0.06)], [0.0, h]], at)
	if label:
		var lw := 0.62   # radians either side of the front
		var steps := 8
		grp(st)
		for k in steps:
			var a0 := PI * 0.5 - lw + 2.0 * lw * k / steps
			var a1 := PI * 0.5 - lw + 2.0 * lw * (k + 1) / steps
			var rr := r + 0.0025
			CP._quad(st, at + Vector3(cos(a0) * rr, h * 0.2, sin(a0) * rr), at + Vector3(cos(a1) * rr, h * 0.2, sin(a1) * rr), at + Vector3(cos(a1) * rr, h * 0.56, sin(a1) * rr),
					at + Vector3(cos(a0) * rr, h * 0.56, sin(a0) * rr), PAPER, Vector3(cos((a0 + a1) * 0.5), 0.0, sin((a0 + a1) * 0.5)))
		grp0(st)
		for k in 3:   # (three ruled lines of "writing")
			hbox(st, at + Vector3(0.0, h * (0.28 + 0.09 * k), r + 0.003), Vector3(r * (0.7 - 0.15 * (k % 2)), 0.008, 0.002), Color(0.3, 0.3, 0.34))


# A squeeze bottle (ketchup, mustard): a waisted body, a shoulder, a ribbed cap and a nozzle (its tip is the top).
static func squeeze_bottle(st: SurfaceTool, at: Vector3, col: Color, r := 0.108, h := 0.58) -> void:
	var cap := col.darkened(0.18)
	lathe(st, [[0.0, 0.0, col.darkened(0.25)], [r * 0.85, 0.0], [r * 0.98, 0.012, col], [r, 0.05], [r * 0.93, h * 0.3], [r, h * 0.52], [r * 0.9, h * 0.62], [r * 0.5, h * 0.72],
			[r * 0.45, h * 0.74, cap], [r * 0.52, h * 0.745], [r * 0.52, h * 0.8], [r * 0.4, h * 0.82, cap.lightened(0.05)], [r * 0.22, h * 0.9], [r * 0.11, h * 0.985], [r * 0.07, h], [0.0, h]], at)
	# a paper band
	lathe(st, [[r * 0.975, h * 0.13, PAPER], [r * 0.94, h * 0.3], [r * 0.975, h * 0.44]], at + Vector3(0, 0, 0), 0, Vector2(1.012, 1.012))
	hbox(st, at + Vector3(0.0, h * 0.3, r * 0.955), Vector3(r * 0.8, h * 0.06, 0.004), col.darkened(0.1))


# A paper towel roll on its stand: a turned wooden base, a dowel with a knob, the roll with its quilting.
static func paper_towel(st: SurfaceTool, at: Vector3, r := 0.15, h := 0.69) -> void:
	lathe(st, [[0.0, 0.0, OAK_D], [r * 1.2, 0.0], [r * 1.26, 0.012, OAK], [r * 1.26, 0.03], [r * 1.15, 0.045], [r * 0.5, 0.055], [0.0, 0.055]], at)
	lathe(st, [[0.0, 0.05, OAK], [0.022, 0.05], [0.022, h - 0.06], [0.034, h - 0.045], [0.036, h - 0.02], [0.02, h], [0.0, h]], at, 12)
	var roll_top := h - 0.08
	var n := sides(r)
	var prof := [[0.035, 0.058, PAPER.darkened(0.1)], [r, 0.058, PAPER]]
	for k in 7:   # (a faint waist at every perforation)
		var y := lerpf(0.058, roll_top, (k + 1) / 7.0)
		prof.append([r, y - 0.006])
		prof.append([r * 0.985, y - 0.003])
		prof.append([r, y])
	prof.append([0.035, roll_top, PAPER.darkened(0.1)])
	prof.append([0.035, 0.058])
	lathe(st, prof, at, n)
	# the loose end of the sheet
	hbox(st, at + Vector3(r * 0.5, (0.058 + roll_top) * 0.5, r * 0.9), Vector3(0.004, roll_top - 0.07, r * 0.5), PAPER.darkened(0.03), Basis(Vector3.UP, 0.5))


# A menu in its holder: a weighted base, a clear stand, and the page with its printing (the page faces +z).
static func menu(st: SurfaceTool, at: Vector3, w := 0.36, h := 0.6) -> void:
	sb(st, at + Vector3(0.0, 0.025, 0.0), Vector3(w, 0.05, 0.2), 0.016, Color(0.2, 0.2, 0.22), Basis(), 3)
	var lean := Basis(Vector3.RIGHT, -0.18)
	var mid := at + Vector3(0.0, 0.05 + (h - 0.06) * 0.5, -0.02)
	hbox(st, mid, Vector3(w - 0.03, h - 0.06, 0.012), Color(0.62, 0.72, 0.78), lean)                       # the stand's back
	hbox(st, mid + lean * Vector3(0.0, -0.01, 0.009), Vector3(w - 0.07, h - 0.11, 0.003), PAPER, lean)     # the page
	hbox(st, mid + lean * Vector3(0.0, (h - 0.11) * 0.5 - 0.05, 0.0112), Vector3(w * 0.5, 0.03, 0.001), Color(0.7, 0.16, 0.12), lean)   # a red heading
	for k in 6:
		hbox(st, mid + lean * Vector3(-0.02 if k % 2 == 0 else 0.0, (h - 0.11) * 0.5 - 0.13 - 0.055 * k, 0.0112), Vector3(w * (0.6 if k % 2 == 0 else 0.66), 0.012, 0.001),
				Color(0.32, 0.32, 0.36), lean)


# A wire dish rack on a drip tray: w x d, with `slots` upright hoops to stand plates between.
static func dish_rack(st: SurfaceTool, at: Vector3, w := 0.9, d := 0.9, h := 0.45, slots := 6) -> void:
	var wire := 0.012
	sb(st, at + Vector3(0.0, 0.012, 0.0), Vector3(w, 0.024, d), 0.01, Color(0.3, 0.32, 0.35), Basis(), 2)   # the tray
	var x := w * 0.5 - 0.05
	var z := d * 0.5 - 0.05
	for y: float in [0.06, h * 0.55]:   # two rails all the way round
		var loop := [Vector3(-x, y, -z), Vector3(x, y, -z), Vector3(x, y, z), Vector3(-x, y, z), Vector3(-x, y, -z)]
		for i in 4:
			tube(st, [at + loop[i], at + loop[i + 1]], wire, STEEL, 6)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			tube(st, [at + Vector3(sx * x, 0.024, sz * z), at + Vector3(sx * x, h * 0.55, sz * z)], wire, STEEL, 6)
		# a carrying handle each side
		tube(st, arc(at + Vector3(sx * x, h * 0.55, 0.0), Vector3(0, 0, 1), Vector3(0, 1, 0), d * 0.2, 0.0, PI, 8), wire, STEEL, 6)
	for k in slots:   # the hoops plates lean against
		var zz := lerpf(-z + 0.08, z - 0.08, float(k) / maxf(slots - 1, 1))
		tube(st, [at + Vector3(-x * 0.7, 0.06, zz), at + Vector3(-x * 0.7, h, zz), at + Vector3(x * 0.7, h, zz), at + Vector3(x * 0.7, 0.06, zz)], wire * 0.8, STEEL, 6)
		tube(st, [at + Vector3(-x, 0.06, zz), at + Vector3(x, 0.06, zz)], wire * 0.8, STEEL, 6)


# ---------------------------------------------------------------- fittings

# A round knob sticking out of a face along `out` (a drawer pull, a cooker knob with a pointer line).
static func knob(st: SurfaceTool, at: Vector3, out: Vector3, r := 0.03, col := STEEL, pointer := false) -> void:
	var b := Basis(Vector3.UP.cross(out).normalized(), Vector3.UP.angle_to(out)) if absf(out.dot(Vector3.UP)) < 0.99 else Basis()
	into(st, Transform3D(b, at), func(t: SurfaceTool):
		lathe(t, [[0.0, 0.0, col.darkened(0.2)], [r * 0.5, 0.0], [r * 0.45, r * 0.5], [r, r * 0.7, col], [r, r * 1.3], [r * 0.85, r * 1.5, col.lightened(0.06)], [0.0, r * 1.5]], Vector3.ZERO, 12)
		if pointer:
			hbox(t, Vector3(0.0, r * 1.52, -r * 0.45), Vector3(r * 0.16, 0.002, r * 0.9), Color(0.95, 0.95, 0.95)))


# A bar handle from a to b, standing `off` out from the face.
static func bar_handle(st: SurfaceTool, a: Vector3, b: Vector3, out: Vector3, off := 0.05, r := 0.012, col := STEEL) -> void:
	tube(st, [a, a + out * off, b + out * off, b], r, col, 8)


# A sink's bowl let into a top: `c` the middle of its opening (at the top's surface), w x d, `deep`.
static func basin(st: SurfaceTool, c: Vector3, w: float, d: float, deep: float, col := STEEL_D) -> void:
	var lo := 0.82   # (its floor is a little smaller than its mouth)
	var top := [Vector3(-w, 0, -d) * 0.5, Vector3(w, 0, -d) * 0.5, Vector3(w, 0, d) * 0.5, Vector3(-w, 0, d) * 0.5]
	var bot := []
	for p: Vector3 in top:
		bot.append(Vector3(p.x * lo, -deep, p.z * lo))
	for i in 4:
		var a: Vector3 = top[i]
		var b: Vector3 = top[(i + 1) % 4]
		grp(st)
		CP._quad(st, c + a, c + b, c + bot[(i + 1) % 4], c + bot[i], col.darkened(0.04 * i), -(a + b))
	grp(st)
	CP._quad(st, c + bot[0], c + bot[1], c + bot[2], c + bot[3], col.darkened(0.22), Vector3.UP)
	grp0(st)
	lathe(st, [[0.045, 0.0, col.lightened(0.15)], [0.04, 0.004], [0.02, 0.004, IRON], [0.0, 0.001]], c + Vector3(0.0, -deep + 0.0005, 0.0), 12)


# A top with a hole in it for a basin: four strips round the opening. `c` the top's middle, s its size.
static func holed_top(st: SurfaceTool, c: Vector3, s: Vector3, hole_c: Vector2, hole: Vector2, col: Color) -> void:
	var x0 := -s.x * 0.5
	var x1 := s.x * 0.5
	var z0 := -s.z * 0.5
	var z1 := s.z * 0.5
	var hx0 := hole_c.x - hole.x * 0.5
	var hx1 := hole_c.x + hole.x * 0.5
	var hz0 := hole_c.y - hole.y * 0.5
	var hz1 := hole_c.y + hole.y * 0.5
	for strip: Array in [[x0, x1, z0, hz0], [x0, x1, hz1, z1], [x0, hx0, hz0, hz1], [hx1, x1, hz0, hz1]]:
		var w: float = strip[1] - strip[0]
		var d: float = strip[3] - strip[2]
		if w > 0.001 and d > 0.001:
			hbox(st, c + Vector3((strip[0] + strip[1]) * 0.5, 0.0, (strip[2] + strip[3]) * 0.5), Vector3(w, s.y, d), col)


# A mixer tap: a flange, a tall swan neck, and a lever each side. It stands on `at` and pours toward +z.
static func faucet(st: SurfaceTool, at: Vector3, h := 0.55, reach := 0.3) -> void:
	lathe(st, [[0.0, 0.0, STEEL_D], [0.06, 0.0], [0.065, 0.012, STEEL], [0.04, 0.03], [0.03, 0.06], [0.0, 0.06]], at, 14)
	var neck := [at + Vector3(0, 0.05, 0), at + Vector3(0, h - reach * 0.5, 0)]
	neck.append_array(arc(at + Vector3(0, h - reach * 0.5, reach * 0.5), Vector3(0, 0, -1), Vector3(0, 1, 0), reach * 0.5, 0.0, PI, 10).slice(1))
	neck.append(at + Vector3(0, h - reach * 0.5 - 0.07, reach))
	tube(st, neck, 0.024, STEEL, 10)
	lathe(st, [[0.028, 0.0, STEEL_D], [0.03, 0.0], [0.03, 0.03, STEEL], [0.026, 0.035]], at + Vector3(0, h - reach * 0.5 - 0.1, reach), 10)
	for sx: float in [-1.0, 1.0]:
		lathe(st, [[0.0, 0.0, STEEL_D], [0.035, 0.0], [0.035, 0.035, STEEL], [0.02, 0.05], [0.0, 0.05]], at + Vector3(sx * 0.16, 0.0, 0.0), 12)
		tube(st, [at + Vector3(sx * 0.16, 0.05, 0.0), at + Vector3(sx * 0.16, 0.075, 0.0), at + Vector3(sx * 0.24, 0.09, 0.03)], 0.011, STEEL, 6)


# A gas burner on a hob at `at`: a flat dark-red enamel cap (what the E action lights: st_cap), and over it a cast
# iron trivet, a ring with fingers reaching in (st_iron).
static func burner(st_cap: SurfaceTool, st_iron: SurfaceTool, at: Vector3, r: float) -> void:
	lathe(st_cap, [[r * 0.8, 0.0, Color(0.62, 0.16, 0.12)], [r * 0.8, 0.008], [r * 0.74, 0.014], [0.0, 0.014]], at)
	lathe(st_iron, [[r * 0.26, 0.014, IRON], [r * 0.26, 0.03], [r * 0.2, 0.036, IRON.lightened(0.06)], [0.0, 0.036]], at, 14)
	CP._ring(st_iron, at + Vector3(0.0, 0.03, 0.0), r, 0.012, IRON, sides(r), 6)
	for k in 6:
		var a := TAU * k / 6.0
		var d := Vector3(cos(a), 0.0, sin(a))
		sb(st_iron, at + d * r * 0.66 + Vector3(0.0, 0.034, 0.0), Vector3(r * 0.7, 0.02, 0.022), 0.006, IRON.lightened(0.04), Basis(Vector3.UP, -a), 2)


# A cupboard door or drawer front on a face looking along +z: a frame standing proud round a sunk panel.
# `c` its middle, on the face.
static func shaker(st: SurfaceTool, c: Vector3, w: float, h: float, col: Color, t := 0.022) -> void:
	var f := minf(0.07, minf(w, h) * 0.22)
	hbox(st, c + Vector3(0.0, 0.0, t * 0.3), Vector3(w - f * 2.0 + 0.004, h - f * 2.0 + 0.004, t * 0.6), col.darkened(0.03))
	for sy: float in [-1.0, 1.0]:
		sb(st, c + Vector3(0.0, sy * (h - f) * 0.5, t * 0.5), Vector3(w, f, t), 0.004, col, Basis(), 1)
	for sx: float in [-1.0, 1.0]:
		sb(st, c + Vector3(sx * (w - f) * 0.5, 0.0, t * 0.5), Vector3(f, h - f * 2.0 + 0.002, t), 0.004, col.darkened(0.012), Basis(), 1)


# A slatted wooden lid or crate side: boards side by side along x (`n` of them), filling w x d, t thick.
static func boards(st: SurfaceTool, c: Vector3, w: float, t: float, d: float, n: int, col: Color, bas := Basis(), seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + seed
	var bw := w / n
	for i in n:
		var shade := col.darkened(rng.randf_range(0.0, 0.12)).lightened(rng.randf_range(0.0, 0.05))
		sb(st, c + bas * Vector3(-w * 0.5 + bw * (i + 0.5), 0.0, 0.0), Vector3(bw - 0.012, t, d), minf(t * 0.3, 0.008), shade, bas, 1)


# A folded cloth hanging over a rail at `at` (the rail runs along x): w wide, hanging `drop` each side.
static func hung_towel(st: SurfaceTool, at: Vector3, w: float, drop: float, col: Color) -> void:
	for sz: float in [-1.0, 1.0]:
		sb(st, at + Vector3(0.0, -drop * (0.5 if sz > 0.0 else 0.38), sz * 0.022), Vector3(w, drop * (1.0 if sz > 0.0 else 0.76), 0.014), 0.006, col, Basis(), 2)
	tube(st, [at + Vector3(-w * 0.5, 0.0, 0.0), at + Vector3(w * 0.5, 0.0, 0.0)], 0.028, col.lightened(0.04), 8)
	for sx: float in [-0.3, 0.3]:   # two stripes down the front
		hbox(st, at + Vector3(sx * w, -drop * 0.5, 0.0298), Vector3(w * 0.06, drop * 0.96, 0.001), col.darkened(0.3))
