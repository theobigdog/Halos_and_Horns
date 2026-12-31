# The kit behind the small things of the kitchen and the dungeon, at close-up quality (Ted, Dec 20, on the sheet of 28
# props that fell short: "Please rework 3 - 28"): the food, bottles, jars, pewter, candles, cutlery, coin... fine_food.gd,
# fine_ware.gd and the older files (refined_kitchen.gd, refined_dungeon.gd, armoury.gd, classic_props.gd) build with it.
#
# Buckets: k is a Dictionary, bucket name -> SurfaceTool (FK.s(k, "x_tomato")). Every bucket here starts with "x_"; a part
# named for an E action is "x_ham:Item0", as in those files, whose _make asks owns(bucket) / material(bucket) / dress().
#
# The shaders are in fine_shaders.gd: one (SOLID; LEAF is the same with both sides drawn) whose `mode` picks the substance.
# Everything it draws sits in the thing's OWN coordinates, so a crate's twelve onions each carry their skin with them:
#   UV        what the mode says (mostly x once round, y foot to top; a cut face: its middle at 0, its rim at 1)
#   UV2       x the smoothing group (kitchen_parts.gd), y a number of its own for each thing (0..1), so no two match
#   COLOR     as seen (the E actions read it: food strongly coloured, plates and bones not); its alpha is the mode's
# Metres (fine grain) come from the mesh. All of it fades out with distance. No textures but the printed one
# (PRINT, drawn by tools/make_pantry_print.gd: labels, the menu, the coin's two faces).
# No particles, no instance uniforms, no global random numbers.
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const FS = preload("res://scripts/fine_shaders.gd")

const PRINT := "res://assets/textures/pantry/print.png"
# Where each thing is in PRINT, in pixels of 2048 (tools/make_pantry_print.gd draws into these).
const SHEET := {
	"menu": Rect2(0, 0, 800, 1360),
	"wine_brown": Rect2(816, 0, 600, 480), "wine_green": Rect2(1432, 0, 600, 480),
	"jar_A": Rect2(816, 496, 600, 400), "jar_B": Rect2(1432, 496, 600, 400),
	"jar_C": Rect2(816, 912, 600, 400), "jar_D": Rect2(1432, 912, 600, 400),
	"ketchup": Rect2(0, 1376, 1000, 330), "mustard": Rect2(0, 1712, 1000, 330),
	"note_1": Rect2(1024, 1866, 135, 176), "note_2": Rect2(1170, 1866, 234, 176), "note_3": Rect2(1416, 1866, 140, 176),
	"display": Rect2(1568, 1866, 240, 80), "badge": Rect2(1568, 1956, 300, 76),
	"coin_halo": Rect2(1024, 1376, 480, 480), "coin_horns": Rect2(1520, 1376, 480, 480),
}

const MODES := {
	"x_moist": 0, "x_tomato": 1, "x_onion": 2, "x_potato": 3, "x_carrot": 4, "x_leaf": 5, "x_cut_tomato": 6, "x_cut_carrot": 7,
	"x_cut_onion": 8, "x_cheese": 9, "x_bun": 10, "x_patty": 11, "x_steak": 12, "x_ham": 13, "x_bone": 14, "x_wax": 15,
	"x_pewter": 16, "x_iron": 17, "x_coin": 18, "x_steel": 19, "x_stoneware": 20, "x_plastic": 21, "x_print": 22, "x_apple": 23,
	"x_snow": 24, "x_pitch": 25, "x_cork": 26, "x_stone": 27, "x_towel": 28, "x_macaron": 29, "x_meat": 30, "x_wood": 31, "x_enamel": 32, "x_corns": 33,
	"x_plank": 34, "x_paint": 35, "x_bristle": 36, "x_hot": 37, "x_leather": 38, "x_bark": 39, "x_rings": 40,   # (Dec 20: the tools)
	"x_cloth": 41, "x_straw": 42, "x_rope": 43, "x_clay": 44, "x_beam": 45,   # (Dec 21: medieval_props.gd)
	"x_ware_china": 50, "x_ware_metal": 51, "x_ware_sheet": 52, "x_ware_enamel": 53, "x_ware_rubber": 54,   # (Dec 23: finish_kitchen_ware.gd)
	"x_stave": 55, "x_lacquer": 56, "x_glaze": 57, "x_room": 58, "x_vinyl": 59,   # (finish_kitchen_fittings.gd)
	"x_oak": 60, "x_hide": 61, "x_gilt": 62,   # (finish_dungeon_furniture.gd)
	"x_blown": 170, "x_softvinyl": 171, "x_awning": 172, "x_foam": 173, "x_strap": 174,   # (Dec 24: pool_props.gd)
	"x_jungle": 175, "x_lemons": 176, "x_yarn": 177,   # (Dec 24: pool_chairs.gd)
	"x_damask": 65, "x_galloon": 66, "x_stitch": 67, "x_bullion": 68, "x_boards": 69,   # (finish_banners.gd)
	"x_sausage": 90, "x_rind": 91, "x_net": 92, "x_mince": 93, "x_gammon": 94,   # (butcher_meat.gd)
	"x_bamboo": 46,   # (Dec 24: tiki_torch.gd)
	"x_pebbled": 163,   # (Dec 29: sports_shapes.gd, a basketball's hide)
	"x_ashlar": 85,   # (outhouse_looks.gd: finish_switches.gd's dressed stone; UV.x its dirt)
}
const THIN := ["x_leaf", "x_cloth", "x_straw", "x_damask", "x_galloon", "x_stitch", "x_bullion", "x_awning", "x_strap"]   # (seen from both sides)

static var _mats := {}
static var _shaders := {}   # "mode thin" -> its shader


static func owns(bucket: String) -> bool:
	return bucket.begins_with("x_")


static func s(k: Dictionary, bucket: String) -> SurfaceTool:
	if not k.has(bucket):
		k[bucket] = begin()
	return k[bucket]


# A SurfaceTool that carries UV and UV2 from its first corner.
static func begin() -> SurfaceTool:
	var st := CP._begin()
	st.set_uv(Vector2.ZERO)
	st.set_uv2(Vector2.ZERO)
	st.set_smooth_group(0)
	return st


static var _group := 0
static func grp(st: SurfaceTool, seed := 0.0) -> void:
	_group += 1
	st.set_smooth_group(_group)
	st.set_uv2(Vector2(_group, seed))


# Build it at the origin with make(tmp), and it lands in dst turned, scaled and moved by xf, UVs and all.
static func into(dst: SurfaceTool, xf: Transform3D, make: Callable) -> void:
	var tmp := begin()
	make.call(tmp)
	var arr := tmp.commit_to_arrays()
	if arr[Mesh.ARRAY_VERTEX] != null:
		_add(dst, xf, arr)


# (the corners in arr, moved by xf)
static func _add(dst: SurfaceTool, xf: Transform3D, arr: Array) -> void:
	var v: PackedVector3Array = xf * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var u: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var g: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var last := Vector2(-1, 0)
	for i in v.size():
		if g[i] != last:   # (the same for all of one shape)
			last = g[i]
			dst.set_smooth_group(int(last.x))
			dst.set_uv2(last)
		dst.set_uv(u[i])
		dst.set_color(c[i])
		dst.add_vertex(v[i])


# into() for a whole Dictionary of buckets: make(kk) fills one of its own, and each lands in k's bucket of that name.
static func place(k: Dictionary, xf: Transform3D, make: Callable, part := "") -> void:
	var kk := {}
	make.call(kk)
	for b: String in kk:
		if b.begins_with("@") or b == "flames" or b == "flame_size":
			continue
		var tmp: SurfaceTool = kk[b]
		var arr := tmp.commit_to_arrays()
		if arr[Mesh.ARRAY_VERTEX] == null:
			continue
		_add(s(k, b if part == "" else "%s:%s" % [b, part]), xf, arr)


# ---------------------------------------------------------------- shapes

static func _v(st: SurfaceTool, c: Array) -> void:
	st.set_color(c[1])
	st.set_uv(c[2])
	st.add_vertex(c[0])


# _v() for three corners (written out: one map can need a million triangles of these).
static func _vvv(st: SurfaceTool, a: Array, b: Array, c: Array) -> void:
	st.set_color(a[1])
	st.set_uv(a[2])
	st.add_vertex(a[0])
	st.set_color(b[1])
	st.set_uv(b[2])
	st.add_vertex(b[0])
	st.set_color(c[1])
	st.set_uv(c[2])
	st.add_vertex(c[0])


# A corner is [place, colour, uv]. A triangle facing `out`.
static func tri(st: SurfaceTool, a: Array, b: Array, c: Array, out: Vector3) -> void:
	var pa: Vector3 = a[0]
	var pb: Vector3 = b[0]
	var pc: Vector3 = c[0]
	if (pb - pa).cross(pc - pa).dot(out) > 0.0:
		_vvv(st, a, c, b)
	else:
		_vvv(st, a, b, c)


static func quad(st: SurfaceTool, a: Array, b: Array, c: Array, d: Array, out: Vector3) -> void:
	tri(st, a, b, c, out)
	tri(st, a, c, d, out)


# A sheet of corners rows x cols (at.call(i, j) -> [place, colour, uv]), one smooth surface, all of it facing one side:
# clockwise from row to next row to next column, or the other way with `flip`. A row or column drawn together to a
# point is fine.
static func sheet(st: SurfaceTool, rows: int, cols: int, at: Callable, flip := false, seed := 0.0) -> void:
	grp(st, seed)
	var g := []
	for i in rows + 1:
		var row := []
		for j in cols + 1:
			row.append(at.call(i, j))
		g.append(row)
	for i in rows:
		var above: Array = g[i]
		var row: Array = g[i + 1]
		var a: Array = above[0]
		var b: Array = row[0]
		var pa: Vector3 = a[0]
		var pb: Vector3 = b[0]
		for j in range(1, cols + 1):
			var c: Array = row[j]
			var d: Array = above[j]
			var pc: Vector3 = c[0]
			var pd: Vector3 = d[0]
			if not pa.is_equal_approx(pb) and not pb.is_equal_approx(pc):
				if flip:
					_vvv(st, a, c, b)
				else:
					_vvv(st, a, b, c)
			if not pc.is_equal_approx(pd) and not pa.is_equal_approx(pd):
				if flip:
					_vvv(st, a, d, c)
				else:
					_vvv(st, a, c, d)
			a = d
			b = c
			pa = pd
			pb = pc


# Points round a smooth curve through prof ([[radius, height, colour?, new group?, sharp?], ...]); `n` steps a stretch.
static func curve(prof: Array, n := 4) -> Array:
	var out := []
	var m := prof.size()
	for i in m - 1:
		var p1 := Vector2(prof[i][0], prof[i][1])
		var p2 := Vector2(prof[i + 1][0], prof[i + 1][1])
		var sharp1: bool = prof[i].size() > 4 and prof[i][4]
		var sharp2: bool = prof[i + 1].size() > 4 and prof[i + 1][4]
		var p0 := Vector2(prof[i - 1][0], prof[i - 1][1]) if i > 0 and not sharp1 else p1 * 2.0 - p2
		var p3 := Vector2(prof[i + 2][0], prof[i + 2][1]) if i < m - 2 and not sharp2 else p2 * 2.0 - p1
		# (no overshoot: a point's neighbours pull no further than the stretch is long)
		p0 = p1 + (p0 - p1).limit_length(p1.distance_to(p2) * 1.2)
		p3 = p2 + (p3 - p2).limit_length(p1.distance_to(p2) * 1.2)
		for j in n:
			var p := p1.cubic_interpolate(p2, p0, p3, float(j) / n)
			var e := [maxf(p.x, 0.0), p.y]
			if j == 0 and prof[i].size() > 2:
				e.append_array(prof[i].slice(2))
			out.append(e)
	out.append(prof[m - 1])
	return out


# Turned round the y axis: prof [[radius, height, colour?, new group?], ...] bottom to top up the outside (and back down
# the inside). UV x once round, y how far along the profile (v0 to v1). Colours blend from one entry to the next.
# rad(v, a) bends the radius, lift(v, a) the height.
static func turn(st: SurfaceTool, prof: Array, n: int, seed := 0.0, rad := Callable(), lift := Callable(), v0 := 0.0, v1 := 1.0) -> void:
	var m := prof.size()
	var along := [0.0]
	for i in range(1, m):
		along.append(float(along[i - 1]) + Vector2(prof[i][0], prof[i][1]).distance_to(Vector2(prof[i - 1][0], prof[i - 1][1])))
	var total: float = maxf(along[m - 1], 0.00001)
	var col := Color.WHITE
	var rings := []
	for i in m:
		if prof[i].size() > 2 and prof[i][2] != null:
			col = prof[i][2]
		var v := lerpf(v0, v1, float(along[i]) / total)
		var ring := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			var r: float = float(prof[i][0]) * (float(rad.call(v, a)) if rad.is_valid() else 1.0)
			var y: float = float(prof[i][1]) + (float(lift.call(v, a)) if lift.is_valid() else 0.0)
			ring.append([Vector3(cos(a) * r, y, sin(a) * r), col, Vector2(float(j) / n, v)])
		rings.append(ring)
	grp(st, seed)
	for i in m - 1:
		if i > 0 and prof[i].size() > 3 and prof[i][3]:
			grp(st, seed)
		var p0: bool = float(prof[i][0]) < 0.00001
		var p1: bool = float(prof[i + 1][0]) < 0.00001
		for j in n:
			var a: Array = rings[i][j]
			var b: Array = rings[i + 1][j]
			var c: Array = rings[i + 1][j + 1]
			var d: Array = rings[i][j + 1]
			if not p1:
				_vvv(st, a, c, b)
			if not p0:
				_vvv(st, a, d, c)


# A flat round face of radius r at height y facing up (or down): UV its middle at 0, its rim 1 away.
static func disc(st: SurfaceTool, r: float, y: float, col: Color, n: int, up := true, seed := 0.0, rad := Callable(), dome := 0.0, rim := Color(-1, 0, 0)) -> void:
	grp(st, seed)
	var c := [Vector3(0, y + dome, 0), col, Vector2.ZERO]
	for j in n:
		var q := []
		for jj: int in [j, (j + 1) % n]:
			var a := TAU * jj / n
			var rr: float = r * (float(rad.call(1.0, a)) if rad.is_valid() else 1.0)
			q.append([Vector3(cos(a) * rr, y, sin(a) * rr), rim if rim.r >= 0.0 else col, Vector2(cos(a), sin(a))])
		tri(st, c, q[0], q[1], Vector3.UP if up else Vector3.DOWN)


# A sweep along pts, radii[i] a number or Vector2(half width along `side`, half depth); domed ends. UV x once round, y along.
static func sweep(st: SurfaceTool, pts: Array, radii: Array, col, n := 8, seed := 0.0, side := Vector3.RIGHT, caps := true) -> void:
	var m := pts.size()
	var rings := []
	var sd := side
	for i in m:
		var t := ((pts[mini(i + 1, m - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		sd = sd - t * sd.dot(t)
		if sd.length() < 0.01:
			sd = t.cross(Vector3.FORWARD if absf(t.z) < 0.9 else Vector3.RIGHT)
		sd = sd.normalized()
		var up := t.cross(sd)
		var r: Vector2 = radii[i] if radii[i] is Vector2 else Vector2(radii[i], radii[i])
		var c: Color = col[i] if col is Array else col
		var ring := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			ring.append([(pts[i] as Vector3) + sd * cos(a) * r.x + up * sin(a) * r.y, c, Vector2(float(j) / n, float(i) / (m - 1))])
		rings.append(ring)
	grp(st, seed)
	for i in m - 1:
		for j in n:
			var a: Array = rings[i][j]
			var b: Array = rings[i + 1][j]
			var c: Array = rings[i + 1][j + 1]
			var d: Array = rings[i][j + 1]
			var out := ((a[0] as Vector3) - (pts[i] as Vector3)) + ((c[0] as Vector3) - (pts[i + 1] as Vector3))
			quad(st, a, b, c, d, out)
	if caps:
		for e: int in [0, m - 1]:
			var t := (pts[0] as Vector3) - (pts[1] as Vector3) if e == 0 else (pts[m - 1] as Vector3) - (pts[m - 2] as Vector3)
			t = t.normalized()
			var r2: float = radii[e].y if radii[e] is Vector2 else radii[e]
			var c2: Color = col[e] if col is Array else col
			var tip := [(pts[e] as Vector3) + t * r2 * 0.45, c2, Vector2(0.5, 0.0 if e == 0 else 1.0)]
			for j in n:
				tri(st, tip, rings[e][j], rings[e][j + 1], t)


# An egg: half sizes r, its middle at the origin. lump(d) -> how much further out in direction d, col a Color or col(d).
# UV x round, y foot to top.
static func egg(st: SurfaceTool, r: Vector3, col, lat: int, lon: int, seed := 0.0, lump := Callable()) -> void:
	sheet(st, lat, lon, func(i: int, j: int) -> Array:
		var th := PI * i / lat
		var a := TAU * (j % lon) / lon
		var d := Vector3(cos(a) * sin(th), -cos(th), sin(a) * sin(th))
		var p := d * r * (1.0 + (float(lump.call(d)) if lump.is_valid() else 0.0))
		return [p, col.call(d) if col is Callable else col, Vector2(float(j) / lon, float(i) / lat)], true, seed)


# A soft-cornered box, full size `size`, its middle at c, turned by bas: six domed-edge faces, each with UV -1..1 across
# it. col(face) or a Color. Corners rounded by r, more finely with n over 2.
static func chunk(st: SurfaceTool, c: Vector3, size: Vector3, r: float, col, bas := Basis(), seed := 0.0, n := 3, wob := 0.0) -> void:
	var h := size * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.98)
	grp(st, seed)
	for f in 6:
		var ax := f / 2
		var sg := 1.0 if f % 2 == 0 else -1.0
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		var cuts := func(half: float) -> Array:
			var e := r / half
			return [-1.0, -1.0 + e * 0.42, -1.0 + e, 1.0 - e, 1.0 - e * 0.42, 1.0] if n > 2 else [-1.0, -1.0 + e * 0.7, 1.0 - e * 0.7, 1.0]
		var cu: Array = cuts.call(h[u])
		var cw: Array = cuts.call(h[w])
		var pt := func(a: float, b: float) -> Array:
			var p := Vector3.ZERO
			p[ax] = sg * h[ax]
			p[u] = a * h[u]
			p[w] = b * h[w]
			var core := Vector3(clampf(p.x, -h.x + r, h.x - r), clampf(p.y, -h.y + r, h.y - r), clampf(p.z, -h.z + r, h.z - r))
			var q := core + (p - core).normalized() * r
			if wob > 0.0:
				q *= 1.0 + wob * (sin(q.x * 47.0 + seed * 20.0) * cos(q.z * 39.0) + 0.6 * sin(q.y * 61.0 + seed * 9.0))
			return [c + bas * q, col.call(p) if col is Callable else col, Vector2(a, b)]
		var out := Vector3.ZERO
		out[ax] = sg
		for i in cu.size() - 1:
			for j in cu.size() - 1:
				quad(st, pt.call(cu[i], cw[j]), pt.call(cu[i + 1], cw[j]), pt.call(cu[i + 1], cw[j + 1]), pt.call(cu[i], cw[j + 1]), bas * out)


# A housing of pressed sheet: a box, full size s, its middle at c, its edges rolled to radius r, its faces dead flat (each a
# smoothing group of its own, so no edge's shading creeps over them). UVs in metres. hole: an opening in its front (+z face),
# its middle at hole_c on that face.
static func casing(st: SurfaceTool, c: Vector3, s: Vector3, r: float, col: Color, bas := Basis(), hole := Vector2.ZERO, hole_c := Vector2.ZERO, steps := 3) -> void:
	var h := s * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.96)
	var lip := minf(r * 0.12, 0.004)   # (a hair of the flat goes with the roll, so the two meet at one angle)
	grp(st)
	var roll := _group
	for f in 6:
		var ax := f / 2
		var sg := 1.0 if f % 2 == 0 else -1.0
		var ui := (ax + 1) % 3 if ax != 2 else 0
		var wi := (ax + 2) % 3 if ax != 2 else 1
		var out := Vector3.ZERO
		out[ax] = sg
		var cuts := func(half: float) -> Array:
			var q := []
			for i in range(steps, 0, -1):
				q.append(-(half - r) - r * tan(PI * 0.25 * i / steps))
			q.append_array([-(half - r), -(half - r) + minf(lip, (half - r) * 0.5), (half - r) - minf(lip, (half - r) * 0.5), half - r])
			for i in range(1, steps + 1):
				q.append((half - r) + r * tan(PI * 0.25 * i / steps))
			return q
		var cu: Array = cuts.call(h[ui])
		var cw: Array = cuts.call(h[wi])
		var pt := func(a: float, b: float) -> Array:
			var p := Vector3.ZERO
			p[ax] = sg * h[ax]
			p[ui] = a
			p[wi] = b
			var core := Vector3(clampf(p.x, -h.x + r, h.x - r), clampf(p.y, -h.y + r, h.y - r), clampf(p.z, -h.z + r, h.z - r))
			var d := p - core
			return [c + bas * (core + d.normalized() * r), col, Vector2(a, b)]
		var mid := steps + 1
		st.set_smooth_group(roll)
		st.set_uv2(Vector2(roll, 0.0))
		for i in cu.size() - 1:
			for j in cw.size() - 1:
				if i == mid and j == mid:
					continue
				quad(st, pt.call(cu[i], cw[j]), pt.call(cu[i + 1], cw[j]), pt.call(cu[i + 1], cw[j + 1]), pt.call(cu[i], cw[j + 1]), bas * out)
		grp(st)
		var x0: float = cu[mid]
		var x1: float = cu[mid + 1]
		var y0: float = cw[mid]
		var y1: float = cw[mid + 1]
		if hole == Vector2.ZERO or f != 4:
			quad(st, pt.call(x0, y0), pt.call(x1, y0), pt.call(x1, y1), pt.call(x0, y1), bas * out)
			continue
		var hx0 := hole_c.x - hole.x * 0.5
		var hx1 := hole_c.x + hole.x * 0.5
		var hy0 := hole_c.y - hole.y * 0.5
		var hy1 := hole_c.y + hole.y * 0.5
		for q: Array in [[x0, y0, x0, y1, hx0, hy1, hx0, hy0], [x1, y0, x1, y1, hx1, hy1, hx1, hy0], [x0, y0, x1, y0, hx1, hy0, hx0, hy0], [x0, y1, x1, y1, hx1, hy1, hx0, hy1]]:
			quad(st, pt.call(q[0], q[1]), pt.call(q[2], q[3]), pt.call(q[4], q[5]), pt.call(q[6], q[7]), bas * out)


# A flat card facing bas.z, a hair thick to nothing (it lies on something), its middle at c: `what` from PRINT, or plain.
static func card(st: SurfaceTool, c: Vector3, s: Vector2, what := "", bas := Basis(), col := Color.WHITE) -> void:
	grp(st)
	var q := []
	for p: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		q.append([c + bas * Vector3((p.x - 0.5) * s.x, (p.y - 0.5) * s.y, 0.0), col, rect_uv(what, p.x, p.y) if what != "" else (p - Vector2(0.5, 0.5)) * s])
	quad(st, q[0], q[1], q[2], q[3], bas.z)


# A cooker's knob on a face at `at`, standing out along `out`: a skirt, a gripped dial, a white line on it.
static func dial(st: SurfaceTool, at: Vector3, out: Vector3, r: float, col: Color) -> void:
	var b := Basis(Vector3.UP.cross(out).normalized(), Vector3.UP.angle_to(out)) if absf(out.dot(Vector3.UP)) < 0.99 else Basis()
	var rim := Color(0.8, 0.81, 0.83)
	into(st, Transform3D(b, at), func(t: SurfaceTool) -> void:
		turn(t, [[r * 1.12, 0.0, rim], [r * 1.12, r * 0.1], [r * 1.02, r * 0.18], [r * 0.9, r * 0.18]], 20)
		turn(t, [[r * 0.92, r * 0.16, col.darkened(0.2)], [r * 0.9, r * 0.9, col], [r * 0.86, r * 1.1], [r * 0.74, r * 1.18, col.lightened(0.05)], [0.0, r * 1.2]], 24, 0.0, func(v: float, a: float) -> float: return 1.0 - 0.07 * smoothstep(0.8, 1.0, cos(a * 12.0)) * (1.0 if v < 0.55 else 0.0))
		P.hbox(t, Vector3(0.0, r * 1.2, -r * 0.42), Vector3(r * 0.13, r * 0.04, r * 0.72), Color(0.95, 0.95, 0.94)))


# A printed slip wrapped on a round body: radius(y) gives the body's, from y0 to y1, `half` radians either side of +z. UVs
# into PRINT. Its edges turn in, so it is closed.
static func wrap(st: SurfaceTool, radius: Callable, y0: float, y1: float, half: float, what: String, col := Color.WHITE, rows := 3, cols := 12, lift := 0.0018) -> void:
	var pt := func(i: int, j: int, over: float) -> Array:
		var fy := float(i) / rows
		var fx := float(j) / cols
		var a := PI * 0.5 + half - 2.0 * half * fx
		var y := lerpf(y0, y1, fy)
		var r: float = float(radius.call(y)) + over
		return [Vector3(cos(a) * r, y, sin(a) * r), col, rect_uv(what, fx, fy)]
	sheet(st, rows, cols, func(i: int, j: int) -> Array: return pt.call(i, j, lift), false)
	grp(st)
	for j in cols:
		for i: int in [0, rows]:
			quad(st, pt.call(i, j, lift), pt.call(i, j + 1, lift), pt.call(i, j + 1, -0.004), pt.call(i, j, -0.004), Vector3.DOWN if i == 0 else Vector3.UP)
	for i in rows:
		for j: int in [0, cols]:
			quad(st, pt.call(i, j, lift), pt.call(i + 1, j, lift), pt.call(i + 1, j, -0.004), pt.call(i, j, -0.004), Vector3.LEFT if j == 0 else Vector3.RIGHT)


# Where (fx, fy) of a thing (0..1 from its left and its foot) is in PRINT.
static func rect_uv(what: String, fx: float, fy: float) -> Vector2:
	var rc: Rect2 = SHEET[what]
	return (rc.position + Vector2(fx, 1.0 - fy) * rc.size) / 2048.0


# ---------------------------------------------------------------- materials

# By name alone, whoever asks and whatever has been built: map_cache.gd brings a mesh back without running its builder. So a new
# substance goes in MODES above, never into _mats by the file that builds with it; a name MODES hasn't got stops a debug run.
static func material(bucket: String) -> Material:
	var b := bucket.get_slice(":", 0)
	if _mats.has(b):
		return _mats[b]
	var m := ShaderMaterial.new()
	if b == "x_glass" or b == "x_brew":
		m.shader = load("res://scripts/shader_ahead.gd").of((FS.GLASS if b == "x_glass" else FS.BREW).replace("NOISE", FS.NOISE))
		if b == "x_glass":
			m.render_priority = 1   # (after what is in it)
	else:
		assert(MODES.has(b), "fine_kit: no substance is called '%s' (MODES)" % b)
		m.shader = shader(MODES.get(b, 0), b in THIN)
		m.set_shader_parameter("mode", MODES.get(b, 0))
		if b == "x_print" or b == "x_coin":
			m.set_shader_parameter("sheet", load(PRINT))
	_mats[b] = m
	return m


# The shader that draws this mode of fine_shaders.gd's SOLID, and only this one (`two`: both sides). A file with substances of its own asks
# here with its own number. Never lend a material another one's shader: since `slim` its part isn't in there, and it draws as bare
# vertex color without a word (a rug all white, wood without its grain).
static func shader(mode: int, two := false) -> Shader:
	var sk := "%d %s" % [mode, two]
	if not _shaders.has(sk):
		_shaders[sk] = load("res://scripts/shader_ahead.gd").of(slim(FS.SOLID.replace("NOISE", FS.NOISE).replace("CULL", "cull_disabled" if two else "cull_back"), mode))
	return _shaders[sk]


# SOLID with only what this mode runs: every "if (mode == ...)" of the fragment shader's own level that isn't about it left out, and the
# functions nothing calls any more. The same sums for the same substance. (Dec 25: all 140 of them in one shader made 270,000 characters
# that took the main thread a second to put on the graphics card, twice, on every start, shader cache or not: a frozen menu.)
static func slim(code: String, mode: int) -> String:
	code = code.replace("\r", "")
	var at := code.find("\nvoid fragment()")
	var body := code.substr(at)
	var out := PackedStringArray()
	var from := 0
	while true:
		var a := body.find("\n\tif (mode ", from)
		if a < 0:
			break
		out.append(body.substr(from, a - from))
		var end := body.find("\n\t}\n", a)   # (the end of the whole chain)
		var kept := PackedStringArray()
		for branch in body.substr(a, end - a).split("\n\t} else "):
			var cond := branch.strip_edges().get_slice("\n", 0).get_slice(" {", 0)
			if ("mode == %d)" % mode) in cond or ("mode == %d " % mode) in cond or not "mode ==" in cond:
				kept.append(branch.strip_edges(true, false))
		if not kept.is_empty():
			out.append("\n\t" + "\n\t} else ".join(kept) + "\n\t}")
		from = end + 3
	out.append(body.substr(from))
	body = "".join(out)
	# the functions: each starts at the line's beginning and ends with the next "}" there
	var parts := code.left(at).split("\n}\n")
	var used := body
	var keep := []
	for i in range(parts.size() - 1, -1, -1):   # (one may only call those above it)
		var f: String = parts[i]
		var ms := _fn.search_all(f)   # (the last: what stands before it, a table or a function of one line, stays)
		if i < parts.size() - 1:
			if not ms.is_empty() and ms[-1].get_string(1) != "vertex" and not (ms[-1].get_string(1) + "(") in used:
				f = f.left(ms[-1].get_start())
			else:
				f += "\n}\n"
		used += f
		keep.push_front(f)
	return "".join(keep) + body

# (the first line of a function of more than one)
static var _fn := RegEx.create_from_string("(?m)^\\w+ (\\w+)\\([^;{]*\\) ?\\{(?!.*\\}[ \\t]*(//.*)?$)")


# What each mesh needs beside its material: no dirt overlay (it is made for wood and stone: on food and glass it was grey
# smudges and cracks); snow still settles, except on glass.
static func dress(mi: MeshInstance3D, bucket: String) -> void:
	var b := bucket.get_slice(":", 0)
	if b == "x_glass" or b == "x_brew":
		mi.set_meta("no_grime", true)
		if b == "x_glass":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		mi.set_meta("clean", true)   # (models.gd _add_grime: the "clean" look)


# A whole little prop, put under root: make(k) fills the buckets, once.
static var _built := {}
static func build(root: Node3D, key: String, make: Callable) -> void:
	if not _built.has(key):
		var k := {}
		make.call(k)
		var out := []
		for b: String in k:
			out.append([b, CP._end(k[b], true)])
		_built[key] = out
	for e: Array in _built[key]:
		var mi := MeshInstance3D.new()
		mi.name = "m_" + str(e[0])
		mi.mesh = e[1]
		mi.material_override = material(e[0])
		dress(mi, e[0])
		root.add_child(mi)


# For fx_warmup.gd: one of each shader.
static func materials() -> Array:
	return [material("x_tomato"), material("x_leaf"), material("x_glass"), material("x_brew"), material("x_print")]
