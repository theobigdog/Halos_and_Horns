# A world-border row of medieval cottage backs (Ted, Dec 21: "basically the same thing, with more medievally structures
# instead? Just simple cottages", and "a rough neighborhood look to them, in addition to the normal one").
#
# The same kind of piece as world_border.gd's row of house backs (read its header; that one routes here): built along x,
# `len` long, `tall` up, `thick` deep, the yards on the +z side facing the map, from a seed of its kind and size, inside one
# collision box; parts() returns what world_border.gd's parts() does.
#
# Each cottage is one of: oak framing filled with lime-washed daub, fieldstone, or a stone floor with a framed one over it;
# side-on (a big roof slope toward you, one or two storeys) or gable-on; under thatch, split shakes or hand-made tiles; no two
# next to each other the same. Its back wall stands back from the piece's front so a yard fits in the box: a lean-to, a
# woodpile, a rain barrel, a washing line, a herb bed behind a wattle hurdle, an outside chimney.
#
# `rough` (GroundBlock.ROUGHS): the very same cottages (the seed is shared: ticking the box in Creative does not reshuffle the
# row) gone to ruin: the ridge sags, the thatch or tiles are holed to the battens, daub fallen off the wattle, shutters hanging
# by a hinge, boards nailed over, cobwebs, mud, weeds and a broken cart wheel. Its own dice (`r2`) decide all of that.
#
# One mesh and one shader (border_cottage_glsl.gd) for all of it, plus leaf cards that fade out far off (world_border.gd
# `_cards`) and, rough, the cobwebs. The modes below are a vertex colour's alpha; UV is metres over the surface; UV2 is
# (a number of its own, what `mode` does with it).
extends RefCounted

const WB = preload("res://scripts/world_border.gd")
const Rough = preload("res://scripts/border_rough.gd")
const Flora = preload("res://scripts/flora.gd")
const Glsl = preload("res://scripts/border_cottage_glsl.gd")
const Solids = preload("res://scripts/border_solids.gd")
const VALLEY := 0.2      # m: the level foot of a steep roof's solid beside the next house

const FIELD := 0      # field stones laid in mortar
const DAUB := 1       # lime-washed daub (UV2.y: how much has fallen off)
const OAK := 2        # a timber, UV along the grain
const THATCH := 3     # UV2.y 0 the slope, 1 a cut edge, 2 the ridge's straw
const SHAKE := 4      # split oak shingles
const TILE := 5       # hand-made clay tiles
const GLASS := 6      # leaded lights
const PLANK := 7      # boards, UV.x along them (UV2.y 1: painted)
const DRESSED := 8    # one cut stone
const IRON := 9
const CLOTH := 10     # washing (UV2.y: how much of it the wind moves)
const EARTH := 11     # (UV2.y 1: mud, wet in the middle)
const LOG_END := 12   # UV: metres from the heart
const CLAY := 13
const WATTLE := 14    # woven hazel
const DARK := 15      # what is behind a hole (UV2.y 1: water)

const LIME := [Color(0.9, 0.87, 0.79), Color(0.88, 0.8, 0.64), Color(0.86, 0.75, 0.66), Color(0.9, 0.89, 0.85), Color(0.84, 0.8, 0.68)]
const OAKS := [Color(0.33, 0.24, 0.17), Color(0.28, 0.21, 0.16), Color(0.4, 0.31, 0.23)]
const STONES := [Color(0.6, 0.57, 0.51), Color(0.64, 0.58, 0.48), Color(0.54, 0.54, 0.53)]
const STRAWS := [Color(0.72, 0.6, 0.37), Color(0.62, 0.52, 0.34), Color(0.76, 0.63, 0.36), Color(0.56, 0.5, 0.38)]
const SHAKES := [Color(0.5, 0.42, 0.33), Color(0.45, 0.4, 0.34)]
const TILES := [Color(0.6, 0.32, 0.21), Color(0.54, 0.3, 0.22), Color(0.64, 0.38, 0.25)]
const PAINTS := [Color(0.27, 0.38, 0.33), Color(0.29, 0.36, 0.47), Color(0.5, 0.2, 0.15), Color(0.42, 0.36, 0.24), Color(0.62, 0.56, 0.4)]
const HERBS := [Color(0.3, 0.44, 0.18), Color(0.4, 0.5, 0.26), Color(0.24, 0.38, 0.18), Color(0.46, 0.52, 0.38)]
const PETALS := [Color(0.62, 0.42, 0.72), Color(0.92, 0.82, 0.4), Color(0.9, 0.88, 0.84), Color(0.8, 0.4, 0.42)]
const BOARD := Color(0.56, 0.47, 0.35)      # a new-ish board nailed over something old

static var _mats := {}   # "full", "low", "full rough", "low rough" (map_cache.gd asks material() by these names)


static func material(key: String) -> ShaderMaterial:
	if not _mats.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(Glsl.SHADER.replace("//DEFINES", ("#define LOW\n" if key.begins_with("low") else "") + ("#define ROUGH\n" if key.ends_with("rough") else "")))
		if key.ends_with("rough"):
			sh.code = Rough.insides(sh.code)
		_mats[key] = ShaderMaterial.new()
		_mats[key].shader = sh
	return _mats[key]


static func c(col: Color, mode: int) -> Color:
	return Color(col.r, col.g, col.b, (float(mode) + 0.5) / 16.0)


# ---------------------------------------------------------------- the mesh being built

class B:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var co := PackedColorArray()
	var uv := PackedVector2Array()
	var u2 := PackedVector2Array()
	var sd := 0.0      # the next surface's own number (its place in the grain, the noise)

	# one triangle facing `face`: a normal, a UV and a UV2 a corner
	func tri(a: Vector3, b: Vector3, d: Vector3, na: Vector3, nb: Vector3, nd: Vector3, ua: Vector2, ub: Vector2, ud: Vector2, col: Color, pa: Vector2, pb: Vector2, pd: Vector2, face: Vector3) -> void:
		v.append(a)
		n.append(na)
		uv.append(ua)
		u2.append(pa)
		if (b - a).cross(d - a).dot(face) > 0.0:
			v.append(d)
			v.append(b)
			n.append(nd)
			n.append(nb)
			uv.append(ud)
			uv.append(ub)
			u2.append(pd)
			u2.append(pb)
		else:
			v.append(b)
			v.append(d)
			n.append(nb)
			n.append(nd)
			uv.append(ub)
			uv.append(ud)
			u2.append(pb)
			u2.append(pd)
		co.append(col)
		co.append(col)
		co.append(col)

	# a flat face through `pts` (convex, in order) looking along `nrm`; UV in metres from `o` along `eu` and `ev`
	func face(pts: Array, nrm: Vector3, o: Vector3, eu: Vector3, ev: Vector3, col: Color, k := 0.0) -> void:
		var p2 := Vector2(sd, k)
		var a: Vector3 = pts[0]
		var ua := Vector2((a - o).dot(eu), (a - o).dot(ev))
		for i in range(1, pts.size() - 1):
			var b: Vector3 = pts[i]
			var d: Vector3 = pts[i + 1]
			tri(a, b, d, nrm, nrm, nrm, ua, Vector2((b - o).dot(eu), (b - o).dot(ev)), Vector2((d - o).dot(eu), (d - o).dot(ev)), col, p2, p2, p2, nrm)

	# a board or a block from `a` to `b`: `w` wide across the way it faces (`out`), `d` deep, its middle line on a-b, the grain
	# along it. `back`: the side away from `out` is drawn too
	func beam(a: Vector3, b: Vector3, w: float, d: float, out: Vector3, col: Color, k := 0.0, back := false) -> void:
		var ax := (b - a).normalized()
		var side := ax.cross(out).normalized()
		out = side.cross(ax).normalized()
		var hs := side * w * 0.5
		var ho := out * d * 0.5
		var o := a - hs
		face([a - hs + ho, b - hs + ho, b + hs + ho, a + hs + ho], out, o, ax, side, col, k)
		if back:
			face([a - hs - ho, b - hs - ho, b + hs - ho, a + hs - ho], -out, o, ax, side, col, k)
		face([a + hs - ho, b + hs - ho, b + hs + ho, a + hs + ho], side, o + hs * 2.0, ax, out, col, k)
		face([a - hs - ho, b - hs - ho, b - hs + ho, a - hs + ho], -side, o, ax, out, col, k)
		face([a - hs - ho, a + hs - ho, a + hs + ho, a - hs + ho], -ax, a, side, out, col, k)
		face([b - hs - ho, b + hs - ho, b + hs + ho, b - hs + ho], ax, b, side, out, col, k)

	# an upright block on its foot's middle, x wide, y tall, z deep; courses run level round it
	func block(foot: Vector3, s: Vector3, col: Color, k := 0.0, bottom := false) -> void:
		var h := s * 0.5
		var up := Vector3(0, s.y, 0)
		for i in 4:
			var out: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][i]
			var eu := Vector3.UP.cross(out)
			var hw := h.x if i % 2 == 0 else h.z
			var p := foot + out * (h.z if i % 2 == 0 else h.x)
			face([p - eu * hw, p + eu * hw, p + eu * hw + up, p - eu * hw + up], out, Vector3(foot.x, 0, foot.z) - eu * i * 1.7, eu, Vector3.UP, col, k)
		for t in ([1.0, 0.0] if bottom else [1.0]):
			var y: Vector3 = foot + up * t
			face([y + Vector3(-h.x, 0, -h.z), y + Vector3(h.x, 0, -h.z), y + Vector3(h.x, 0, h.z), y + Vector3(-h.x, 0, h.z)], Vector3(0, t * 2.0 - 1.0, 0), foot, Vector3.RIGHT, Vector3.BACK, col, k)

	# a round: rings [height, radius] along `ax` from `foot`, smooth
	func turned(foot: Vector3, ax: Vector3, rings: Array, sides: int, col: Color, k := 0.0) -> void:
		var e1 := ax.cross(Vector3.FORWARD if absf(ax.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
		var e2 := ax.cross(e1)
		var p2 := Vector2(sd, k)
		for j in rings.size() - 1:
			var h0 := float(rings[j][0])
			var h1 := float(rings[j + 1][0])
			var r0 := float(rings[j][1])
			var r1 := float(rings[j + 1][1])
			var rm := maxf(r0, r1)
			for i in sides:
				var a0 := TAU * i / sides
				var a1 := TAU * (i + 1) / sides
				var d0 := e1 * cos(a0) + e2 * sin(a0)
				var d1 := e1 * cos(a1) + e2 * sin(a1)
				var n0 := (d0 * (h1 - h0) - ax * (r1 - r0)).normalized()
				var n1 := (d1 * (h1 - h0) - ax * (r1 - r0)).normalized()
				var p00 := foot + ax * h0 + d0 * r0
				var p11 := foot + ax * h1 + d1 * r1
				var u00 := Vector2(h0, a0 * rm)
				var u11 := Vector2(h1 + absf(r1 - r0), a1 * rm)
				if r0 > 0.0005:
					tri(p00, foot + ax * h0 + d1 * r0, p11, n0, n1, n1, u00, Vector2(h0, a1 * rm), u11, col, p2, p2, p2, n0 + n1)
				if r1 > 0.0005:
					tri(p00, p11, foot + ax * h1 + d0 * r1, n0, n1, n0, u00, u11, Vector2(h1 + absf(r1 - r0), a0 * rm), col, p2, p2, p2, n0 + n1)

	# a flat round face
	func disc(at: Vector3, nrm: Vector3, r: float, sides: int, col: Color, k := 0.0) -> void:
		var e1 := nrm.cross(Vector3.FORWARD if absf(nrm.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
		var e2 := nrm.cross(e1)
		var pts := []
		for i in sides:
			pts.append(at + (e1 * cos(TAU * i / sides) + e2 * sin(TAU * i / sides)) * r)
		face(pts, nrm, at, e1, e2, col, k)

	func mesh() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = co
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = u2
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return out


# A wall: its lower left corner, along it (level); it faces eu x up. What is cut through it: windows and doors (Rect2, metres).
class W:
	var o: Vector3
	var eu: Vector3
	var out: Vector3
	var holes := []

	func _init(at: Vector3, along: Vector3) -> void:
		o = at
		eu = along
		out = along.cross(Vector3.UP)

	func p(x: float, y: float, d := 0.0) -> Vector3:
		return o + eu * x + Vector3(0, y, 0) + out * d


# The wall's face: its outline `pts` (Vector2, convex) less `holes`.
static func _wall(b: B, w: W, pts: PackedVector2Array, holes: Array, col: Color, k := 0.0) -> void:
	var bb := Rough.bounds(pts)
	var xs := [bb.position.x, bb.end.x]
	var ys := [bb.position.y, bb.end.y]
	for h: Rect2 in holes:
		xs += [clampf(h.position.x, bb.position.x, bb.end.x), clampf(h.end.x, bb.position.x, bb.end.x)]
		ys += [clampf(h.position.y, bb.position.y, bb.end.y), clampf(h.end.y, bb.position.y, bb.end.y)]
	xs.sort()
	ys.sort()
	for i in xs.size() - 1:
		for j in ys.size() - 1:
			if xs[i + 1] - xs[i] < 0.001 or ys[j + 1] - ys[j] < 0.001:
				continue
			var cell := Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j])
			var mid := cell.get_center()
			if holes.any(func(h: Rect2) -> bool: return h.has_point(mid)):
				continue
			for g: PackedVector2Array in Geometry2D.intersect_polygons(PackedVector2Array([cell.position, Vector2(cell.end.x, cell.position.y), cell.end, Vector2(cell.position.x, cell.end.y)]), pts):
				var f := []
				for p in g:
					f.append(w.p(p.x, p.y))
				b.face(f, w.out, w.o, w.eu, Vector3.UP, col, k)


# ---------------------------------------------------------------- roofs

# One slope of a roof: `o` the underside's corner at the eaves, `eu` along the eaves (`w` metres), `ev` up the slope (`l`
# metres), `th` thick. The covering is a grid, so it can bend: lumpy with its eaves rounded over (thatch), or flat and thin
# (shakes, tiles). `holes`: outlines (metres along and up) through it, down to rafters and battens over the dark.
static func _slope(b: B, o: Vector3, eu: Vector3, ev: Vector3, w: float, l: float, th: float, col: Color, r: RandomNumberGenerator, holes := [], rough := false, fine := true) -> void:
	var up := eu.cross(ev).normalized()
	if up.y < 0.0:
		up = -up
	var thatch := int(col.a * 16.0) == THATCH
	var top_l := l + th * tan(acos(clampf(up.y, 0.1, 1.0)))   # (how far up the top face meets the other slope's)
	var us := Rough.steps(w, 0.75 if fine else 1.6)
	var vs := Rough.steps(top_l, 0.75 if fine else 1.6)
	if thatch:
		vs.insert(1, 0.1)
	var ph := r.randf() * 20.0
	var amp := (0.035 if thatch else 0.006) * (2.2 if rough else 1.0)
	var rag := (0.12 if rough else 0.025) if thatch else 0.0
	var at := func(x: float, y: float) -> Vector3:
		var e := 1.0
		var dy := 0.0
		if thatch:
			e = 0.62 + 0.38 * sqrt(clampf(y / 0.22, 0.0, 1.0))
			if y < 0.05:   # (the eaves' edge is not a ruled line)
				dy = -rag * (0.5 + 0.5 * sin(x * 3.7 + ph * 2.0) * sin(x * 1.3 + ph)) * smoothstep(0.0, 0.25, minf(x, w - x))
		var h := th * e + amp * (sin(x * 2.1 + ph) * sin(y * 1.7 + ph * 1.7) + 0.6 * sin(x * 5.3 + ph * 0.3 + y * 2.9)) * smoothstep(0.0, 0.3, minf(x, w - x) + 0.15)
		return o + eu * x + ev * (y + dy) + up * h
	var nr := func(x: float, y: float) -> Vector3:
		if not thatch:
			return up
		var p: Vector3 = at.call(x, y + 0.06)
		var q := ((at.call(x + 0.06, y + 0.06) as Vector3) - p).cross((at.call(x, y + 0.12) as Vector3) - p).normalized()
		return q if q.dot(up) > 0.0 else -q
	for h: PackedVector2Array in holes:   # (a grid line through each hole's middle, so no hole lies wholly in one square)
		us.append(Rough.mid(h).x)
		vs.append(Rough.mid(h).y)
	us.sort()
	vs.sort()
	b.sd = r.randf() * 60.0
	var p2 := Vector2(b.sd, 0.0)
	for t: PackedVector2Array in Rough.pierced(us, vs, holes):
		b.tri(at.call(t[0].x, t[0].y), at.call(t[1].x, t[1].y), at.call(t[2].x, t[2].y), nr.call(t[0].x, t[0].y), nr.call(t[1].x, t[1].y), nr.call(t[2].x, t[2].y), t[0], t[1], t[2], col, p2, p2, p2, up)
	# the cut edges (eaves and both verges), then the boards underneath
	var edge := col if thatch else c(Color(0.3, 0.22, 0.15), OAK)
	var ek := 1.0 if thatch else 0.0
	var fd := (up * 0.3 - ev).normalized()
	var under := c(Color(0.24, 0.18, 0.12), PLANK)
	for i in us.size() - 1:
		if us[i + 1] - us[i] > 0.001:
			b.face([o + eu * us[i], o + eu * us[i + 1], at.call(us[i + 1], 0.0), at.call(us[i], 0.0)], fd, o, eu, up, edge, ek)
			b.face([o + eu * us[i], o + eu * us[i + 1], o + eu * us[i + 1] + ev * l, o + eu * us[i] + ev * l], -up, o, eu, ev, under)
	for sx: float in [0.0, w]:
		for j in vs.size() - 1:
			if vs[j + 1] - vs[j] > 0.001:
				b.face([o + eu * sx + ev * minf(vs[j], l), o + eu * sx + ev * minf(vs[j + 1], l), at.call(sx, vs[j + 1]), at.call(sx, vs[j])], -eu if sx == 0.0 else eu, o, ev, up, edge, ek)
	var bat := c(Color(0.38, 0.29, 0.2), OAK)
	for h: PackedVector2Array in holes:
		var bb := Rough.bounds(h).grow(0.05).intersection(Rect2(0.02, 0.02, w - 0.04, l - 0.04))
		var q := func(x: float, y: float, z: float) -> Vector3: return o + eu * x + ev * y + up * z
		b.face([q.call(bb.position.x, bb.position.y, 0.012), q.call(bb.end.x, bb.position.y, 0.012), q.call(bb.end.x, bb.end.y, 0.012), q.call(bb.position.x, bb.end.y, 0.012)],
				up, o, eu, ev, c(Color(0.035, 0.028, 0.024), DARK))
		var x := ceilf(bb.position.x / 0.45) * 0.45
		while x < bb.end.x - 0.04:
			b.sd = x
			b.beam(q.call(x, bb.position.y, th * 0.25), q.call(x, bb.end.y, th * 0.25), 0.08, th * 0.36, up, bat)
			x += 0.45
		var y := ceilf(bb.position.y / 0.24) * 0.24
		while y < bb.end.y - 0.03:
			if r.randf() < 0.85:
				b.sd = y
				var sl := r.randf_range(-0.05, 0.05)
				b.beam(q.call(bb.position.x, clampf(y - sl, bb.position.y, bb.end.y), th * 0.5), q.call(bb.end.x, clampf(y + sl, bb.position.y, bb.end.y), th * 0.5), 0.04, th * 0.14 + 0.012, up, bat)
			y += 0.24
		var cen := Rough.mid(h)      # the hole's own cut edge
		for i in h.size():
			var a := h[i]
			var d := h[(i + 1) % h.size()]
			var inw := cen - (a + d) * 0.5
			b.face([q.call(a.x, a.y, 0.0), q.call(d.x, d.y, 0.0), at.call(d.x, d.y), at.call(a.x, a.y)], (eu * inw.x + ev * inw.y).normalized(), o,
					(eu * (d.x - a.x) + ev * (d.y - a.y)).normalized(), up, edge.darkened(0.25) if thatch else edge, ek)


# The ridge from `a` to `z` (level): a cap of straw with a cut lower edge, or half-round clay tiles. `side`: level, across it.
static func _ridge(b: B, a: Vector3, z: Vector3, side: Vector3, pitch: float, col: Color, r: RandomNumberGenerator, rough: bool) -> void:
	var L := (z - a).length()
	var ax := (z - a) / L
	b.sd = r.randf() * 60.0
	if int(col.a * 16.0) == THATCH:
		var n := maxi(1, roundi(L / 0.84)) * 2
		for sg: float in [-1.0, 1.0]:
			var dn := side * sg * cos(pitch) + Vector3.DOWN * sin(pitch)
			var up := side * sg * sin(pitch) + Vector3.UP * cos(pitch)
			var o := a + dn * 0.6
			var t := up * 0.07
			var top := Vector3(0, 0.07 / maxf(cos(pitch), 0.3), 0)
			for i in n:
				if rough and i > 0 and i < n - 1 and r.randf() < 0.22:
					continue   # (gone in the wind)
				var p0 := a + ax * L * i / n
				var p1 := a + ax * L * (i + 1) / n
				var d0 := 0.36 if i % 2 == 0 else 0.5
				var d1 := 0.5 if i % 2 == 0 else 0.36
				if rough:
					d0 += r.randf_range(-0.1, 0.16)
					d1 += r.randf_range(-0.1, 0.16)
				b.face([p0 + top, p1 + top, p1 + dn * d1 + t, p0 + dn * d0 + t], up, o, ax, -dn, col, 2.0)
				b.face([p0 + dn * d0 + t, p1 + dn * d1 + t, p1 + dn * d1 - t, p0 + dn * d0 - t], (dn + up * 0.2).normalized(), o, ax, up, col, 1.0)
				b.face([p0 + top, p0 - top, p0 + dn * d0 - t, p0 + dn * d0 + t], -ax, o, -dn, up, col, 1.0)
				b.face([p1 + top, p1 - top, p1 + dn * d1 - t, p1 + dn * d1 + t], ax, o, -dn, up, col, 1.0)
		return
	var nt := maxi(2, int(L / 0.38))
	var cc := c(Color(col.r, col.g, col.b).darkened(0.12), CLAY)
	if int(col.a * 16.0) == SHAKE:
		cc = c(Color(0.42, 0.35, 0.27), OAK)
	for i in nt:
		if rough and r.randf() < 0.3:
			continue
		b.sd = i * 1.7
		var p0 := a + ax * L * i / nt + Vector3(0, r.randf_range(0.0, 0.03) * (2.5 if rough else 1.0), 0)
		var ln := L / nt * 0.97
		b.turned(p0, ax, [[0.0, 0.0], [0.0, 0.15], [ln, 0.135], [ln, 0.0]], 6, cc)


# ---------------------------------------------------------------- timbers and openings

static func _timber(b: B, w: W, x0: float, y0: float, x1: float, y1: float, wide: float, col: Color, r: RandomNumberGenerator, d := 0.045) -> void:
	b.sd = r.randf() * 90.0
	d += r.randf_range(0.0, 0.01)
	b.beam(w.p(x0, y0, d * 0.5 - 0.006), w.p(x1, y1, d * 0.5 - 0.006), wide * r.randf_range(0.92, 1.08), d + 0.012, w.out, col)


# The four sides of an opening `h`, `dp` deep.
static func _reveal(b: B, w: W, h: Rect2, dp: float, col: Color, sill := true) -> void:
	var x0 := h.position.x
	var x1 := h.end.x
	var y0 := h.position.y
	var y1 := h.end.y
	b.face([w.p(x0, y0), w.p(x0, y1), w.p(x0, y1, -dp), w.p(x0, y0, -dp)], w.eu, w.o, Vector3.UP, w.out, col)
	b.face([w.p(x1, y0), w.p(x1, y1), w.p(x1, y1, -dp), w.p(x1, y0, -dp)], -w.eu, w.o, Vector3.UP, w.out, col)
	b.face([w.p(x0, y1), w.p(x1, y1), w.p(x1, y1, -dp), w.p(x0, y1, -dp)], Vector3.DOWN, w.o, w.eu, w.out, col)
	if sill:
		b.face([w.p(x0, y0), w.p(x1, y0), w.p(x1, y0, -dp), w.p(x0, y0, -dp)], Vector3.UP, w.o, w.eu, w.out, col)


# A board nailed on, a little askew.
static func _nailed(b: B, w: W, x0: float, y0: float, x1: float, y1: float, d: float, r2: RandomNumberGenerator) -> void:
	b.sd = r2.randf() * 50.0
	b.beam(w.p(x0, y0, d), w.p(x1, y1, d), r2.randf_range(0.13, 0.17), 0.026, w.out, c(BOARD * r2.randf_range(0.72, 1.05), OAK), 0.0, true)


# A window in its hole: leaded glass set back, an oak frame, a mullion, a sill; shutters folded back or shut over it.
static func _window(b: B, w: W, h: Rect2, oak: Color, paint: Color, r: RandomNumberGenerator, rough: bool, r2: RandomNumberGenerator, stone: bool, webs: Array, shutters := true) -> void:
	var dp := 0.13
	var x0 := h.position.x
	var x1 := h.end.x
	var y0 := h.position.y
	var y1 := h.end.y
	var xm := (x0 + x1) * 0.5
	var ym := (y0 + y1) * 0.5
	var rev := oak if not stone else c(Color(0.62, 0.59, 0.53), DRESSED)
	_reveal(b, w, h, dp, rev)
	var lit := r.randf() < 0.25
	var dia := 1.0 if r.randf() < 0.6 else 0.0
	b.sd = r.randf() * 50.0
	var state := r2.randf() if rough else 1.0
	var back := [w.p(x0, y0, -dp), w.p(x1, y0, -dp), w.p(x1, y1, -dp), w.p(x0, y1, -dp)]
	if state < 0.3:   # (no glass left at all)
		b.face(back, w.out, w.o, w.eu, Vector3.UP, c(Color(0.03, 0.026, 0.024), DARK))
	else:
		b.face(back, w.out, w.p(xm, y0), w.eu, Vector3.UP, c(Color(0.5, 0.38, 0.2) if lit and not rough else Color(0.11, 0.135, 0.13), GLASS), dia)
	var fr := 0.055
	for sx in [x0 + fr * 0.5, x1 - fr * 0.5]:
		b.beam(w.p(sx, y0, -dp + 0.03), w.p(sx, y1, -dp + 0.03), fr, 0.06, w.out, oak)
	for sy in [y0 + fr * 0.5, y1 - fr * 0.5]:
		b.beam(w.p(x0 + fr, sy, -dp + 0.028), w.p(x1 - fr, sy, -dp + 0.028), fr, 0.055, w.out, oak)
	b.beam(w.p(xm, y0 + fr, -dp + 0.025), w.p(xm, y1 - fr, -dp + 0.025), 0.045, 0.045, w.out, oak)
	b.sd = r.randf() * 50.0
	b.beam(w.p(x0 - 0.09, y0 - 0.04, 0.03), w.p(x1 + 0.09, y0 - 0.04, 0.03), 0.07, 0.13, w.out, oak if not stone else rev, 0.0, true)
	if stone:
		b.beam(w.p(x0 - 0.16, y1 + 0.075, 0.0), w.p(x1 + 0.16, y1 + 0.075, 0.0), 0.15, 0.05, w.out, oak)
	var how := r.randf()
	if not shutters:
		how = 1.0
	var sw := (x1 - x0) * 0.5
	if how < 0.5:
		for sg: float in [-1.0, 1.0]:
			var tilt := 0.0
			var at := w.p((x0 - 0.05 - sw * 0.5) if sg < 0.0 else (x1 + 0.05 + sw * 0.5), ym, 0.078)
			if rough:
				if r2.randf() < 0.3:
					continue   # (gone)
				if r2.randf() < 0.6:   # (hanging by one hinge)
					tilt = r2.randf_range(0.12, 0.42) * (1.0 if r2.randf() < 0.5 else -1.0)
					at += Vector3(0, -0.1, 0) + w.out * 0.02
			_shutter(b, w, at, sw, y1 - y0, tilt, paint, r)
	elif how < 0.64:
		for sg: float in [-1.0, 1.0]:
			if rough and sg > 0.0 and r2.randf() < 0.6:
				_shutter(b, w, w.p(x1 + 0.04, ym - 0.12, 0.08), sw, y1 - y0, r2.randf_range(-0.5, -0.2), paint, r)
				continue
			_shutter(b, w, w.p(xm + sg * sw * 0.5, ym, 0.02), sw - 0.012, y1 - y0 - 0.02, 0.0, paint, r)
	if not rough:
		return
	if state < 0.12 or (state >= 0.3 and state < 0.62):   # boards nailed over it
		var nb := r2.randi_range(2, 3)
		for i in nb:
			var by := lerpf(y0 + 0.12, y1 - 0.12, (i + r2.randf_range(0.2, 0.8)) / nb)
			var tl := r2.randf_range(-0.12, 0.12)
			_nailed(b, w, x0 - r2.randf_range(0.08, 0.2), by - tl, x1 + r2.randf_range(0.08, 0.2), by + tl, 0.122 + i * 0.004, r2)
	elif r2.randf() < 0.6:
		var left := r2.randf() < 0.5
		webs.append([w.p(x0 if left else x1, y1, -0.03), w.eu * (1.0 if left else -1.0), Vector3.DOWN, 0.34, 0.36, w.out])


static func _shutter(b: B, w: W, at: Vector3, wide: float, tall: float, tilt: float, paint: Color, r: RandomNumberGenerator) -> void:
	var up := Vector3.UP.rotated(w.out, tilt)
	var sx := w.eu.rotated(w.out, tilt)
	b.sd = r.randf() * 50.0
	b.beam(at - up * tall * 0.5, at + up * tall * 0.5, wide, 0.03, w.out, paint, 1.0, true)
	for sy: float in [-0.3, 0.3]:
		b.beam(at + up * tall * sy - sx * wide * 0.44 + w.out * 0.024, at + up * tall * sy + sx * wide * 0.44 + w.out * 0.024, 0.075, 0.022, w.out, paint, 1.0)


# A plank door in its hole: ledges, strap hinges, a latch, an oak head, a stone step.
static func _door(b: B, w: W, h: Rect2, oak: Color, paint: Color, r: RandomNumberGenerator, rough: bool, r2: RandomNumberGenerator) -> void:
	var dp := 0.1
	var x0 := h.position.x
	var x1 := h.end.x
	var y0 := h.position.y
	var y1 := h.end.y
	var iron := c(Color(0.16, 0.15, 0.145), IRON)
	_reveal(b, w, h, dp, oak, false)
	b.sd = r.randf() * 50.0
	var pk := 1.0 if r.randf() < 0.6 else 0.0
	var dc := paint if pk > 0.0 else c(Color(0.42, 0.32, 0.22), PLANK)
	b.face([w.p(x0, y0, -dp), w.p(x1, y0, -dp), w.p(x1, y1, -dp), w.p(x0, y1, -dp)], w.out, w.p(x0, y0), Vector3.UP, w.eu, c(Color(0.03, 0.026, 0.024), DARK) if rough else dc, 0.0 if rough else pk)
	if rough:   # planks short and gaping, some rotted away at the foot, the dark behind them
		var n := 6
		var wd := (x1 - x0) / n
		for i in n:
			var cut := y0 + 0.03 + (r2.randf_range(0.15, 0.7) if r2.randf() < 0.35 else r2.randf_range(0.0, 0.05))
			var off := r2.randf_range(-0.012, 0.012)
			b.sd = r2.randf() * 50.0
			b.beam(w.p(x0 + wd * (i + 0.5) - off, cut, -dp + 0.02), w.p(x0 + wd * (i + 0.5) + off, y1 - r2.randf_range(0.0, 0.04), -dp + 0.02), wd * 0.88, 0.025, w.out, dc, pk)
	for sy in [0.22, 0.78]:
		var y := lerpf(y0, y1, sy)
		b.sd = r.randf() * 50.0
		b.beam(w.p(x0 + 0.05, y, -dp + 0.045), w.p(x1 - 0.05, y, -dp + 0.045), 0.13, 0.03, w.out, dc, pk, true)
		b.beam(w.p(x0 + 0.01, y, -dp + 0.065), w.p(lerpf(x0, x1, 0.72), y, -dp + 0.065), 0.045, 0.012, w.out, iron)
	b.beam(w.p(x1 - 0.16, y0 + 0.92, -dp + 0.05), w.p(x1 - 0.16, y0 + 1.06, -dp + 0.05), 0.05, 0.03, w.out, iron)
	b.beam(w.p(x0 - 0.12, y1 + 0.08, 0.02), w.p(x1 + 0.12, y1 + 0.08, 0.02), 0.17, 0.08, w.out, oak)
	b.block(w.p((x0 + x1) * 0.5, 0.0, 0.12), Vector3(x1 - x0 + 0.25, maxf(y0 - 0.02, 0.06), 0.56), c(Color(0.62, 0.59, 0.53), DRESSED))
	if rough and r2.randf() < 0.55:
		var y := y0 + r2.randf_range(0.7, 1.2)
		_nailed(b, w, x0 - 0.12, y - 0.12, x1 + 0.14, y + 0.1, 0.075, r2)


# The oak frame over a wall `wd` wide between heights y0 and y1: a sill, a plate, posts at the ends and beside every opening,
# rails at an opening's head and foot, a rail and a brace in the bays without one.
static func _frame(b: B, w: W, wd: float, y0: float, y1: float, oak: Color, r: RandomNumberGenerator) -> void:
	var t := 0.15
	var x0 := 0.008   # (a hair in from the corner: flush, its end would flicker against the side wall)
	for h: Rect2 in w.holes.filter(func(e: Rect2) -> bool: return e.position.y < y0 and e.end.y > y0 + t) + [Rect2(wd - 0.008, 0, 0, 0)]:   # (the sill stops at a doorway)
		_timber(b, w, x0, y0 + t * 0.5, h.position.x, y0 + t * 0.5, t, oak, r, 0.058)
		x0 = h.end.x
	_timber(b, w, 0.006, y1 - t * 0.5, wd - 0.006, y1 - t * 0.5, t, oak, r, 0.058)
	var posts := [t * 0.5 + 0.016, wd - t * 0.5 - 0.016]
	var mine := []
	for h: Rect2 in w.holes:
		if h.position.y > y1 - 0.2 or h.end.y < y0 + 0.2:
			continue
		mine.append(h)
		for x: float in [h.position.x - 0.06, h.end.x + 0.06]:
			if posts.all(func(p: float) -> bool: return absf(p - x) > 0.16):
				posts.append(x)
	posts.sort()
	for i in range(posts.size() - 1, 0, -1):   # (no bay wider than an oak panel can be)
		var m: float = (posts[i] + posts[i - 1]) * 0.5
		if posts[i] - posts[i - 1] > 1.7 and not mine.any(func(h: Rect2) -> bool: return m > h.position.x - 0.1 and m < h.end.x + 0.1):
			posts.insert(i, m)
	for x: float in posts:
		_timber(b, w, x, y0 + t, x, y1 - t, 0.13 if x > t and x < wd - t else t, oak, r, 0.046)
	for i in posts.size() - 1:
		var a: float = posts[i] + 0.065
		var z: float = posts[i + 1] - 0.065
		var hole = null
		for h: Rect2 in mine:
			if h.get_center().x > a and h.get_center().x < z:
				hole = h
		if hole != null:
			if hole.position.y > y0 + 0.45:
				_timber(b, w, a, hole.position.y - 0.13, z, hole.position.y - 0.13, 0.11, oak, r, 0.034)
			if hole.end.y < y1 - 0.4:
				_timber(b, w, a, hole.end.y + 0.06, z, hole.end.y + 0.06, 0.11, oak, r, 0.034)
			continue
		if z - a < 0.35:
			continue
		var ym := lerpf(y0, y1, 0.52)
		_timber(b, w, a, ym, z, ym, 0.11, oak, r, 0.034)
		if z - a > 0.6:   # a brace: from a post's foot up to the rail, or from the rail up to a post's head
			var lft := i == 0 or (i < posts.size() - 2 and r.randf() < 0.5)
			var run := minf(z - a, (ym - y0) * 1.1)
			if r.randf() < 0.6:
				_timber(b, w, a if lft else z, ym - 0.1, (a + run) if lft else (z - run), y0 + t + 0.02, 0.1, oak, r, 0.02)
			else:
				_timber(b, w, (a + run) if lft else (z - run), y1 - t - 0.02, a if lft else z, ym + 0.1, 0.1, oak, r, 0.02)


# ---------------------------------------------------------------- the yard

static func _woodpile(b: B, at: Vector3, wide: float, tall: float, r: RandomNumberGenerator, q: int, fallen := false) -> void:
	var sides := 5 if q == 0 else 7
	var y := 0.0
	var row := 0
	while y < tall:
		var x := -wide * 0.5 + 0.07 * (row % 2)
		while x < wide * 0.5 - 0.05:
			var rad := r.randf_range(0.055, 0.085)
			if not (fallen and y > tall * 0.45 and r.randf() < 0.55):
				var p := at + Vector3(x + rad, y + 0.075, -0.02)
				var ln := r.randf_range(0.34, 0.42)
				b.sd = r.randf() * 60.0
				b.turned(p, Vector3.BACK, [[0.0, 0.0], [0.0, rad], [ln, rad]], sides, c(Color(0.3, 0.23, 0.17), OAK))
				b.disc(p + Vector3(0, 0, ln), Vector3.BACK, rad, sides, c(Color(0.7, 0.55, 0.37), LOG_END), rad)
			x += rad * 2.0 + 0.012
		y += 0.135
		row += 1
	if fallen:
		for i in 4:
			var d := Vector3(1, 0, r.randf_range(-0.6, 0.6)).normalized()
			b.sd = r.randf() * 60.0
			b.turned(at + Vector3(r.randf_range(-0.5, 0.5) * wide, 0.07, r.randf_range(0.46, 0.6)) - d * 0.2, d, [[0.0, 0.0], [0.0, 0.07], [0.4, 0.07], [0.4, 0.0]], 6, c(Color(0.36, 0.28, 0.2), OAK))


static func _barrel(b: B, at: Vector3, r: RandomNumberGenerator, q: int, rough: bool) -> void:
	var sides := 10 if q == 0 else 16
	b.sd = r.randf() * 30.0
	b.turned(at, Vector3.UP, [[0.0, 0.24], [0.2, 0.285], [0.42, 0.3], [0.64, 0.285], [0.86, 0.245], [0.86, 0.215], [0.74, 0.22]], sides, c(Color(0.42, 0.31, 0.2), PLANK))
	for h in ([[0.1, 0.268], [0.27, 0.296], [0.6, 0.294], [0.78, 0.266]] if not rough else [[0.02, 0.262], [0.24, 0.296], [0.6, 0.294]]):
		b.turned(at + Vector3(0, h[0] - 0.02, 0), Vector3.UP, [[0.0, h[1] - 0.02], [0.0, h[1]], [0.05, h[1]], [0.05, h[1] - 0.02]], sides, c(Color(0.17, 0.16, 0.15), IRON))
	b.disc(at + Vector3(0, 0.77, 0), Vector3.UP, 0.222, sides, c(Color(0.05, 0.075, 0.075) if not rough else Color(0.1, 0.13, 0.05), DARK), 1.0)


# A line of washing from `a` to `z`, pegged between two poles.
static func _washing(b: B, a: Vector3, z: Vector3, r: RandomNumberGenerator, rough: bool) -> void:
	for p: Vector3 in [a, z]:
		b.sd = r.randf() * 30.0
		b.turned(Vector3(p.x, 0, p.z), Vector3.UP, [[0.0, 0.045], [p.y + 0.12, 0.035], [p.y + 0.12, 0.0]], 6, c(Color(0.44, 0.36, 0.27), OAK))
	var sag := 0.13 if not rough else 0.3
	var at := func(t: float) -> Vector3: return a.lerp(z, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
	for i in 8:
		b.beam(at.call(i / 8.0), at.call((i + 1) / 8.0), 0.014, 0.014, Vector3.BACK, c(Color(0.6, 0.54, 0.42), CLAY), 0.0, true)
	var cols := [Color(0.9, 0.88, 0.82), Color(0.62, 0.66, 0.72), Color(0.66, 0.42, 0.3), Color(0.86, 0.8, 0.66), Color(0.5, 0.55, 0.42)]
	var L := (z - a).length()
	var x := 0.18
	while x < L - 0.6:
		var kind := r.randi() % 3
		var wd: float = [0.62, 0.95, 0.4][kind]
		if x + wd > L - 0.12:
			break
		var hg := minf([0.78, 1.0, 0.72][kind], a.y - sag - 0.35)
		var col := c(cols[r.randi() % cols.size()], CLOTH)
		b.sd = r.randf() * 40.0
		if not (rough and r.randf() < 0.55):
			match kind:
				0:   # a shirt: its body, a sleeve each side
					_cloth(b, at, L, x + 0.12, wd - 0.24, 0.0, hg, col, r, rough)
					_cloth(b, at, L, x - 0.04, 0.155, 0.0, hg * 0.5, col, r, false)
					_cloth(b, at, L, x + wd - 0.115, 0.155, 0.0, hg * 0.5, col, r, false)
				1:
					_cloth(b, at, L, x, wd, 0.0, hg, col, r, rough)
				_:   # hose: a waist, two legs
					_cloth(b, at, L, x, wd, 0.0, hg * 0.3, col, r, false)
					_cloth(b, at, L, x, wd * 0.44, hg * 0.3, hg, col, r, rough)
					_cloth(b, at, L, x + wd * 0.56, wd * 0.44, hg * 0.3, hg, col, r, false)
		x += wd + r.randf_range(0.12, 0.3)


static func _cloth(b: B, at: Callable, L: float, x: float, wd: float, y0: float, y1: float, col: Color, r: RandomNumberGenerator, torn: bool) -> void:
	var ph := r.randf() * 6.0
	var nx := 4
	var ny := 3
	var g := []
	for j in ny + 1:
		for i in nx + 1:
			var f := float(i) / nx
			var y := lerpf(y0, y1, float(j) / ny)
			if torn and j == ny:
				y -= r.randf_range(0.0, 0.3) * (y1 - y0)
			var p: Vector3 = at.call(clampf((x + wd * f) / L, 0.0, 1.0))
			g.append([p + Vector3(0, -y, sin(f * 9.0 + ph) * 0.035 * float(j) / ny + 0.012 * sin(ph + j)), Vector2(x + wd * f, -y), Vector2(b.sd, y / maxf(y1, 0.01))])
	for j in ny:
		for i in nx:
			var e := [g[j * (nx + 1) + i], g[j * (nx + 1) + i + 1], g[(j + 1) * (nx + 1) + i + 1], g[(j + 1) * (nx + 1) + i]]
			for t in [[0, 1, 2], [0, 2, 3]]:
				var pa: Vector3 = e[t[0]][0]
				var pb: Vector3 = e[t[1]][0]
				var pd: Vector3 = e[t[2]][0]
				var nn := (pb - pa).cross(pd - pa).normalized()
				for sg: float in [1.0, -1.0]:
					b.tri(pa, pb, pd, nn * sg, nn * sg, nn * sg, e[t[0]][1], e[t[1]][1], e[t[2]][1], col, e[t[0]][2], e[t[1]][2], e[t[2]][2], nn * sg)


# A bed of herbs behind a knee-high wattle hurdle: soil, plants in rows (leaf cards), some in flower.
static func _herb_bed(b: B, at: Vector3, wide: float, deep: float, r: RandomNumberGenerator, q: int, rough: bool, leaf: Array, bloom: Array) -> void:
	var hz := deep * 0.5
	var hw := wide * 0.5
	var tl := 0.3
	b.sd = r.randf() * 20.0
	var wat := c(Color(0.5, 0.4, 0.28), WATTLE)
	for e in [[Vector3(-hw, 0, hz), Vector3(hw, 0, hz)], [Vector3(-hw, 0, -hz + 0.05), Vector3(-hw, 0, hz)], [Vector3(hw, 0, -hz + 0.05), Vector3(hw, 0, hz)]]:
		var p0: Vector3 = at + e[0]
		var p1: Vector3 = at + e[1]
		var d := (p1 - p0).normalized()
		var out := d.cross(Vector3.UP)
		if rough and r.randf() < 0.35:
			continue   # (trodden down)
		var n := maxi(1, roundi((p1 - p0).length() / 0.6))
		var o := out * 0.018
		for i in n:
			var h0 := Vector3(0, tl * (r.randf_range(0.25, 0.9) if rough else 1.0), 0)
			var h1 := Vector3(0, tl * (r.randf_range(0.25, 0.9) if rough else 1.0), 0)
			var a0 := p0.lerp(p1, float(i) / n)
			var a1 := p0.lerp(p1, float(i + 1) / n)
			for sg: float in [1.0, -1.0]:
				b.face([a0 + o * sg, a1 + o * sg, a1 + o * sg + h1, a0 + o * sg + h0], out * sg, p0, d, Vector3.UP, wat)
			b.face([a0 + o + h0, a1 + o + h1, a1 - o + h1, a0 - o + h0], Vector3.UP, p0, d, out, wat)
			b.face([a0 - o, a0 + o, a0 + o + h0, a0 - o + h0], -d, p0, out, Vector3.UP, wat)
			b.face([a1 - o, a1 + o, a1 + o + h1, a1 - o + h1], d, p0, out, Vector3.UP, wat)
		for i in n + 1:
			b.sd = r.randf() * 30.0
			b.turned(p0.lerp(p1, float(i) / n), Vector3.UP, [[0.0, 0.026], [tl + 0.09, 0.022], [tl + 0.1, 0.0]], 5, c(Color(0.34, 0.25, 0.17), OAK))
	b.sd = r.randf() * 20.0
	b.block(at, Vector3(wide - 0.05, 0.12, deep - 0.05), c(Color(0.33, 0.24, 0.17), EARTH))
	var x := -hw + 0.16
	while x < hw - 0.1:
		for z: float in [-hz * 0.45, hz * 0.45]:
			var s := r.randf_range(0.7, 1.15)
			var p := at + Vector3(x + r.randf_range(-0.04, 0.04), 0.1, z + r.randf_range(-0.05, 0.05))
			if rough and r.randf() < 0.5:
				continue
			Rough.tuft(p, s, HERBS[r.randi() % HERBS.size()] if not rough else Color(0.5, 0.45, 0.24), r, q, leaf)
			if not rough and r.randf() < 0.45:
				var pc: Color = PETALS[r.randi() % PETALS.size()]
				for i in 3:
					bloom.append([Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.26, 0.36)), p + Vector3(r.randf_range(-0.08, 0.08), 0, r.randf_range(-0.08, 0.08))), pc])
		x += 0.3


# A lean-to against the wall: open, over stacked logs, or boarded in with a little door.
static func _lean_to(b: B, w: W, x: float, wide: float, deep: float, tall: float, col: Color, oak: Color, r: RandomNumberGenerator, q: int, rough: bool, r2: RandomNumberGenerator, sol: Solids.Row) -> void:
	var lo := tall - deep * 0.42
	var ev := (w.p(0, tall) - w.p(0, lo, deep)).normalized()
	var sl := Vector2(deep, tall - lo).length()
	var from := b.v.size()
	var boarded := r.randf() < 0.5
	_slope(b, w.p(x - 0.08, lo, deep) - ev * 0.1, w.eu, ev, wide + 0.16, sl + 0.1, 0.07, col, _dice(r),
			[Rough.blob(Vector2(wide * r2.randf_range(0.35, 0.65), sl * r2.randf_range(0.45, 0.6)), Vector2(minf(wide * 0.2, 0.4), sl * 0.2), r2)] if rough else [], rough)
	if boarded:
		var wood := c(Color(0.46, 0.37, 0.27), PLANK)
		b.sd = r.randf() * 30.0
		b.face([w.p(x, 0, deep), w.p(x + wide, 0, deep), w.p(x + wide, lo, deep), w.p(x, lo, deep)], w.out, w.p(x, 0, deep), Vector3.UP, w.eu, wood)
		var fw := W.new(w.p(0, 0, deep), w.eu)
		for sx: float in [x, x + wide]:
			b.sd = r.randf() * 30.0
			b.face([w.p(sx, 0), w.p(sx, 0, deep), w.p(sx, lo, deep), w.p(sx, tall)], -w.eu if sx == x else w.eu, w.p(sx, 0), Vector3.UP, w.out, wood)
			_timber(b, fw, sx + (0.05 if sx == x else -0.05), 0.0, sx + (0.05 if sx == x else -0.05), lo - 0.03, 0.1, oak, r)
		var cx := x + wide * 0.5
		var th := minf(lo - 0.15, 1.7)
		var sk := r2.randf_range(0.05, 0.12) if rough else 0.0
		b.sd = r.randf() * 30.0
		b.beam(fw.p(cx, 0.06, 0.025), fw.p(cx + sk, th, 0.025), 0.72, 0.045, w.out, c(Color(0.36, 0.28, 0.2), PLANK))
		for sy: float in [0.25, 0.8]:
			b.beam(fw.p(cx - 0.32 + sk * sy, th * sy, 0.055), fw.p(cx + 0.32 + sk * sy, th * sy, 0.055), 0.11, 0.028, w.out, c(Color(0.33, 0.25, 0.18), OAK))
	else:
		for sx: float in [x + 0.07, x + wide - 0.07]:
			b.sd = r.randf() * 30.0
			b.beam(w.p(sx, 0, deep - 0.08), w.p(sx, lo + 0.05, deep - 0.08), 0.11, 0.11, w.out, oak, 0.0, true)
		_woodpile(b, w.p(x + wide * 0.5, 0, deep * 0.35), wide - 0.3, minf(lo - 0.35, 1.25), r, q, rough)
		var logs := w.p(x + wide * 0.5, 0, deep * 0.35)
		sol.box(logs.x - wide * 0.5 + 0.15, logs.x + wide * 0.5 - 0.15, 0.0, minf(lo - 0.35, 1.25) * (0.6 if rough else 1.0) + 0.05, w.o.z, logs.z + 0.4)
		for sx: float in [x + 0.07, x + wide - 0.07]:
			sol.box(w.o.x + sx - 0.055, w.o.x + sx + 0.055, 0.0, lo, w.o.z + deep - 0.135, w.o.z + deep - 0.025)
	var dr := 0.0
	var xc := w.p(x + wide * 0.5, 0).x
	if rough:   # (one end of it has sunk)
		dr = r2.randf_range(0.06, 0.16) * (1.0 if r2.randf() < 0.5 else -1.0)
		for i in range(from, b.v.size()):
			if b.v[i].y > 1.0:
				b.v[i].y += dr * (b.v[i].x - xc) * smoothstep(1.0, lo, b.v[i].y)
	var eave := w.p(x, lo, deep) - ev * 0.1
	var roof := func(xx: float) -> Array:      # (boarded in it is solid to the ground)
		var up := dr * (xx - xc)
		return [Vector2(w.o.z, tall + 0.08 + up), Vector2(eave.z, eave.y + 0.08 + up), Vector2(eave.z, 0.0 if boarded else eave.y + up), Vector2(w.o.z, 0.0 if boarded else tall + up)]
	sol.loft(xc - wide * 0.5 - 0.08, roof.call(xc - wide * 0.5 - 0.08), xc + wide * 0.5 + 0.08, roof.call(xc + wide * 0.5 + 0.08))


# A cart wheel leaning on the wall: hub, spokes, a rim with an iron tyre; a fifth of it broken out.
static func _wheel(b: B, at: Vector3, rad: float, lean: float, r: RandomNumberGenerator, q: int) -> void:
	var up := Vector3(0, cos(lean), -sin(lean))
	var out := Vector3(0, sin(lean), cos(lean))
	var cen := at + up * (rad - 0.05)
	var wood := c(Color(0.42, 0.33, 0.24), OAK)
	var n := 12 if q == 0 else 20
	var a0 := r.randf_range(0.3, 1.2)
	var d := func(a: float) -> Vector3: return Vector3.RIGHT * cos(a) + up * sin(a)
	for i in n:
		var a := TAU * i / n
		var e := TAU * (i + 1) / n
		if fposmod(a - a0, TAU) < 1.25:
			continue
		b.sd = floorf(i / 3.0) * 7.0
		for lay in [[rad, rad - 0.09, 0.07, wood], [rad + 0.012, rad - 0.002, 0.06, c(Color(0.2, 0.15, 0.12), IRON)]]:
			var hz: Vector3 = out * float(lay[2]) * 0.5
			var p0: Vector3 = d.call(a)
			var p1: Vector3 = d.call(e)
			var ro: float = lay[0]
			var ri: float = lay[1]
			var am := (p0 + p1).normalized()
			var al := (p1 - p0).normalized()
			for sg: float in [1.0, -1.0]:
				b.face([cen + p0 * ri + hz * sg, cen + p1 * ri + hz * sg, cen + p1 * ro + hz * sg, cen + p0 * ro + hz * sg], out * sg, cen, al, am, lay[3])
			b.face([cen + p0 * ro - hz, cen + p1 * ro - hz, cen + p1 * ro + hz, cen + p0 * ro + hz], am, cen, al, out, lay[3])
			b.face([cen + p0 * ri - hz, cen + p1 * ri - hz, cen + p1 * ri + hz, cen + p0 * ri + hz], -am, cen, al, out, lay[3])
			b.face([cen + p0 * ri - hz, cen + p0 * ro - hz, cen + p0 * ro + hz, cen + p0 * ri + hz], -al, cen, am, out, lay[3])
			b.face([cen + p1 * ri - hz, cen + p1 * ro - hz, cen + p1 * ro + hz, cen + p1 * ri + hz], al, cen, am, out, lay[3])
	for i in 10:
		var a := TAU * i / 10.0 + 0.1
		var ln := rad - 0.06
		if fposmod(a - a0, TAU) < 1.25:
			if i % 2 == 0:
				continue
			ln = rad * r.randf_range(0.35, 0.6)
		b.sd = i * 3.0
		b.beam(cen + (d.call(a) as Vector3) * 0.06, cen + (d.call(a) as Vector3) * ln, 0.045, 0.035, out, wood, 0.0, true)
	b.turned(cen - out * 0.09, out, [[0.0, 0.0], [0.0, 0.085], [0.09, 0.1], [0.18, 0.08], [0.18, 0.0]], 8, wood)


# A low heap of mud, its edge under the ground, wet in the middle.
static func _mud(b: B, at: Vector3, rx: float, rz: float, r: RandomNumberGenerator) -> void:
	var n := 14
	var ring := []
	for i in n:
		var f := r.randf_range(0.75, 1.15)
		ring.append(Vector2(cos(TAU * i / n) * rx * f, sin(TAU * i / n) * rz * f))
	b.sd = r.randf() * 30.0
	var col := c(Color(0.3, 0.22, 0.15), EARTH)
	var hs := [[0.0, 0.028, 1.0], [0.55, 0.034, 0.75], [0.85, 0.024, 0.0], [1.0, -0.02, 0.0]]
	for j in 3:
		for i in n:
			var p := []
			for e in [[j, i], [j, (i + 1) % n], [j + 1, (i + 1) % n], [j + 1, i]]:
				var h: Array = hs[e[0]]
				var v: Vector2 = ring[e[1]] * float(h[0])
				p.append([at + Vector3(v.x, h[1], v.y), v, Vector2(b.sd, h[2])])
			for t in ([[0, 2, 3]] if j == 0 else [[0, 2, 3], [0, 1, 2]]):
				b.tri(p[t[0]][0], p[t[1]][0], p[t[2]][0], Vector3.UP, Vector3.UP, Vector3.UP, p[t[0]][1], p[t[1]][1], p[t[2]][1], col, p[t[0]][2], p[t[1]][2], p[t[2]][2], Vector3.UP)


# ---------------------------------------------------------------- the row

static func parts(len: float, tall: float, thick: float, base: Color, own: bool, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int, rough: bool) -> Array:
	var b := B.new()
	var r2 := RandomNumberGenerator.new()
	r2.seed = rng.seed + 7177
	var leaf := []      # [Transform3D, colour] of leaf cards
	var bloom := []
	var webs := []      # Cobweb.web's arguments
	var x := -len * 0.5
	var units := []
	while x < len * 0.5 - 0.01:
		var uw := rng.randf_range(4.3, 6.3)
		if len * 0.5 - (x + uw) < 3.4:
			uw = len * 0.5 - x
		units.append([x, x + uw])
		x += uw
	var last := {"gable": false, "roof": -1, "lime": -1}
	var sol := Solids.Row.new()   # (what there is to bump into and stand on)
	for u in units:
		# (dice of its own, so what is broken about one cottage never changes the next one)
		var r := RandomNumberGenerator.new()
		r.seed = rng.randi()
		_cottage(b, u[0], u[1], tall, thick, base, own, r, q, rough, r2, last, leaf, bloom, webs, sol)
	var out := []
	out.append([b.mesh(), material(("low" if q == 0 else "full") + (" rough" if rough else "")), shadow, Transform3D(turn, Vector3.ZERO)])
	if not webs.is_empty() and q > 0:
		var Cobweb = load("res://scripts/cobweb.gd")
		var kits := {}   # (a mesh per length of the row, so each fades on its own distance)
		for e: Array in webs:
			var at := floori((e[0] as Vector3).x / WB.CHUNK)
			if not kits.has(at):
				kits[at] = Webs.new()
			Cobweb.web(kits[at], e[0], e[1], e[2], e[3], e[4], e[5])
		for kit: Webs in kits.values():
			kit.s.generate_normals()
			out.append([kit.s.commit(), Cobweb.material(), GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, Transform3D(turn, Vector3.ZERO), 30.0])
	WB._cards(out, Flora.shoot(0.24), Flora.material(), shadow, leaf.map(func(e: Array) -> Transform3D: return e[0]), leaf.map(func(e: Array) -> Color: return e[1]), len, turn)
	WB._cards(out, Flora.bed_flower("daisy"), Flora.material(), shadow, bloom.map(func(e: Array) -> Transform3D: return e[0]), bloom.map(func(e: Array) -> Color: return e[1]), len, turn)
	out.append(sol.entry(turn))
	return out


class Webs:   # (what cobweb.gd draws into)
	var s := SurfaceTool.new()

	func _init() -> void:
		s.begin(Mesh.PRIMITIVE_TRIANGLES)

	func st(_bucket: String) -> SurfaceTool:
		return s

	func grp(_st: SurfaceTool) -> void:
		pass


# A set of dice of its own for one part: how much that part throws (a run-down one throws more) never changes the next.
static func _dice(r: RandomNumberGenerator) -> RandomNumberGenerator:
	var out := RandomNumberGenerator.new()
	out.seed = r.randi()
	return out


static func _cottage(b: B, x0: float, x1: float, tall: float, thick: float, base: Color, own: bool, r: RandomNumberGenerator, q: int, rough: bool, r2: RandomNumberGenerator, last: Dictionary, leaf: Array, bloom: Array, webs: Array, row: Solids.Row) -> void:
	var from := b.v.size()
	var sol := Solids.Row.new()   # (this one's, before it settles)
	var webs_from := webs.size()
	var uw := x1 - x0
	var xm := (x0 + x1) * 0.5
	var zf := -thick * 0.5
	var yard := 0.0
	if thick >= 3.4:
		yard = minf(r.randf_range(0.85, 1.25), thick * 0.24)
	var zb := thick * 0.5 - maxf(yard, 0.14)
	var depth := zb - zf
	# --- what it is
	var gable: bool = r.randf() < 0.42 and not last["gable"] and uw < 6.0
	last["gable"] = gable
	var rk := r.randi() % 5       # 0-2 thatch, 3 shakes, 4 tiles
	if maxi(rk, 2) == last["roof"]:
		rk = (rk + 3) % 5
	last["roof"] = maxi(rk, 2)
	var thatch := rk < 3
	var th := 0.3 if thatch else 0.08
	var rc := c(STRAWS[r.randi() % STRAWS.size()], THATCH)
	if rk == 3:
		rc = c(SHAKES[r.randi() % SHAKES.size()], SHAKE)
	elif rk == 4:
		rc = c(TILES[r.randi() % TILES.size()], TILE)
	var li := r.randi() % LIME.size()
	if li == last["lime"]:
		li = (li + 1) % LIME.size()
	last["lime"] = li
	var lime: Color = LIME[li] if own else WB._vary(base, r, 0.07)
	var oak := c(OAKS[r.randi() % OAKS.size()], OAK)
	var paint := c(PAINTS[r.randi() % PAINTS.size()], PLANK)
	var stc: Color = STONES[r.randi() % STONES.size()]
	var stone := c(stc, FIELD)
	var dress := c(stc.lightened(0.12), DRESSED)
	var wk := r.randf()           # under 0.24 all stone, under 0.55 a stone floor with a framed one over it, else framed
	# --- how high: each its own, none much over the piece's height
	var top := tall * r.randf_range(0.84, 1.02) - th * 1.3
	var span := uw if gable else depth
	var rise := minf(span * 0.5 * tan(deg_to_rad(r.randf_range(47.0, 54.0) if thatch else r.randf_range(43.0, 50.0))), maxf(top * 0.58, 0.6))
	var eaves := maxf(top - rise, 2.0 if tall > 3.4 else tall * 0.55)
	rise = maxf(top - eaves, 0.4)
	var pitch := atan(rise / (span * 0.5))
	var storeys := maxi(1, roundi((eaves - 0.35) / 2.55))
	var sh := (eaves - 0.3) / storeys
	var plinth := 0.32
	var all_stone := wk < 0.24
	var ground_stone := all_stone or (wk < 0.55 and storeys > 1)
	var wear := r.randf_range(0.0, 0.3)
	if rough:
		wear = r2.randf_range(0.75, 1.0)
	var w := W.new(Vector3(x0, 0, zb), Vector3.RIGHT)
	# --- the ground floor, bay by bay: "door", "lean" (a lean-to), "stack" (an outside chimney), "win" or nothing
	var bays := clampi(roundi(uw / 1.75), 2, 4)
	var bw := uw / bays
	var use := []
	for i in bays:
		use.append("win" if r.randf() < 0.78 else "")
	var door := r.randi() % bays if r.randf() < 0.85 else -1
	if bw < 1.1:   # (a very short row: no room for one)
		door = -1
	if door >= 0:
		use[door] = "door"
	if yard > 0.7 and not gable and r.randf() < 0.4:
		use[(maxi(door, 0) + 1 + r.randi() % (bays - 1)) % bays] = "stack"
	var stack := use.find("stack")
	if yard > 0.7 and r.randf() < 0.5:
		for i in [0, bays - 1]:
			if use[i] in ["", "win"]:
				use[i] = "lean"
				break
	# --- openings
	for s in storeys:
		var y0 := plinth + s * sh
		for i in bays:
			var cx := bw * (i + 0.5) + r.randf_range(-0.08, 0.08)
			var ww := minf(r.randf_range(0.72, 0.95), bw - 0.55)
			var wh := minf(r.randf_range(0.8, 1.0), sh * 0.42)
			var skip := r.randf() < 0.25
			if i == stack or (s == 0 and use[i] in ["lean", ""]) or (s > 0 and skip):
				continue
			if s == 0 and use[i] == "door":
				w.holes.append(Rect2(cx - 0.47, 0.16, 0.94, minf(1.95, sh - 0.15)))
			else:
				w.holes.append(Rect2(cx - ww * 0.5, y0 + sh * 0.4, ww, wh))
	if gable and rise > 1.6:      # the loft's little window
		w.holes.append(Rect2(uw * 0.5 - 0.3, eaves + rise * 0.2, 0.6, minf(0.68, rise * 0.26)))
	var kept := []                # (a low piece: nothing out through the top)
	for h: Rect2 in w.holes:
		if h.size.y > 0.3 and h.size.x > 0.3 and (h.end.y < eaves - 0.2 or h.position.y > eaves):
			kept.append(h)
	w.holes = kept
	# --- the walls
	var split := plinth
	if all_stone:
		split = eaves
	elif ground_stone:
		split = 0.3 + sh
	var daub := c(lime, DAUB)
	b.sd = r.randf() * 40.0
	_wall(b, w, PackedVector2Array([Vector2(0, 0), Vector2(uw, 0), Vector2(uw, split), Vector2(0, split)]), w.holes, stone)
	var over_col := stone if all_stone and r.randf() < 0.5 else daub
	b.sd = r.randf() * 40.0
	if gable:
		var above := PackedVector2Array([Vector2(0, split), Vector2(uw, split), Vector2(uw, eaves), Vector2(uw * 0.5, eaves + rise), Vector2(0, eaves)])
		if all_stone:
			above = PackedVector2Array([Vector2(0, eaves), Vector2(uw, eaves), Vector2(uw * 0.5, eaves + rise)])
		_wall(b, w, above, w.holes, over_col, wear)
	elif not all_stone:
		_wall(b, w, PackedVector2Array([Vector2(0, split), Vector2(uw, split), Vector2(uw, eaves), Vector2(0, eaves)]), w.holes, daub, wear)
	b.sd = r.randf() * 40.0
	var side := stone if all_stone else daub
	for sx: float in [x0, x1]:
		var pts := [Vector3(sx, 0, zf), Vector3(sx, 0, zb), Vector3(sx, eaves, zb), Vector3(sx, eaves, zf)]
		if not gable:
			pts.insert(3, Vector3(sx, eaves + rise, (zf + zb) * 0.5))
		b.face(pts, Vector3.LEFT if sx == x0 else Vector3.RIGHT, Vector3(sx, 0, zf), Vector3.BACK, Vector3.UP, side, wear)
	var fpts := [Vector3(x0, 0, zf), Vector3(x1, 0, zf), Vector3(x1, eaves, zf), Vector3(x0, eaves, zf)]
	if gable:
		fpts.insert(3, Vector3(xm, eaves + rise, zf))
	b.face(fpts, Vector3.FORWARD, Vector3(x0, 0, zf), Vector3.RIGHT, Vector3.UP, side, wear)
	# --- plinth, frame, quoins
	if not ground_stone:
		var x := 0.004
		var cuts: Array = w.holes.filter(func(h: Rect2) -> bool: return h.position.y < plinth)
		for h: Rect2 in cuts + [Rect2(uw - 0.004, 0, 0, 0)]:
			if h.position.x - x > 0.05:
				b.sd = r.randf() * 40.0
				b.beam(w.p(x, plinth * 0.5, 0.03), w.p(h.position.x, plinth * 0.5, 0.03), plinth, 0.08, w.out, stone)
			x = h.end.x
	if not all_stone:
		var floors := storeys - 1 if ground_stone else storeys
		var y := split
		for s in floors:
			var y1 := lerpf(split, eaves, float(s + 1) / floors)
			_frame(b, w, uw, y, y1 + (0.075 if s < floors - 1 else 0.0), oak, r)
			y = y1 - 0.075
	else:
		for e in [[0.006, 1.0], [uw - 0.006, -1.0]]:
			var y := 0.0
			var i := 0
			while y < eaves - 0.25:
				var qh := r.randf_range(0.24, 0.34)
				b.sd = r.randf() * 40.0
				b.beam(w.p(e[0], y + qh * 0.5, 0.004), w.p(e[0] + e[1] * (0.42 if i % 2 == 0 else 0.26), y + qh * 0.5, 0.004), qh - 0.02, 0.05, w.out, dress)
				y += qh
				i += 1
	if gable and over_col == daub:   # its own timbers: a tie beam, a collar, a king post, studs by the loft window, raking struts
		var y2 := eaves + rise * 0.55
		var hw := uw * 0.5 * 0.45
		_timber(b, w, 0.02, eaves + 0.02, uw - 0.02, eaves + 0.02, 0.18, oak, r, 0.07)
		_timber(b, w, uw * 0.5 - hw, y2, uw * 0.5 + hw, y2, 0.13, oak, r, 0.05)
		_timber(b, w, uw * 0.5, y2 + 0.06, uw * 0.5, eaves + rise - 0.2, 0.13, oak, r, 0.036)
		for sg: float in [-1.0, 1.0]:
			_timber(b, w, uw * 0.5 + sg * 0.38, eaves + 0.1, uw * 0.5 + sg * 0.38, y2 - 0.06, 0.12, oak, r, 0.036)
			_timber(b, w, uw * 0.5 + sg * uw * 0.36, eaves + 0.1, uw * 0.5 + sg * minf(0.62, hw), y2 - 0.08, 0.11, oak, r, 0.02)
	for h: Rect2 in w.holes:
		if h.position.y < 0.3:
			_door(b, w, h, oak, paint, _dice(r), rough, r2)
		else:
			_window(b, w, h, oak, paint, _dice(r), rough, r2, h.position.y < split and ground_stone, webs, h.position.y < eaves)
	# --- the roof
	var fine := q > 0
	var zm := (zf + zb) * 0.5
	var ry := eaves + rise + th / cos(pitch) * (1.0 if thatch else 0.75)
	if gable:
		var over := minf(0.4, thick * 0.5 - zb - 0.03)
		for sg: float in [-1.0, 1.0]:
			var ev := Vector3(-sg * uw * 0.5, rise, 0).normalized()
			var l := Vector2(uw * 0.5, rise).length()
			var ex := x0 if sg < 0.0 else x1
			_slope(b, Vector3(ex, eaves, zf), Vector3.BACK, ev, depth + over, l, th, rc, _dice(r), _holes(depth, l, r2, sg < 0.0) if rough else [], rough, fine)
			if not thatch:   # a bargeboard
				b.sd = r.randf() * 40.0
				b.beam(Vector3(ex, eaves + 0.02, zb + over), Vector3(xm, eaves + rise + 0.04, zb + over), 0.2, 0.05, Vector3.BACK, oak, 0.0, true)
		_ridge(b, Vector3(xm, ry, zf), Vector3(xm, ry, zb + over), Vector3.RIGHT, pitch, rc, _dice(r), rough)
		sol.block(x0, x1, eaves, zf, zb)
		var span_z := func(za: float, zc: float, lo: float, hi: float) -> Array: return [Vector2(za, lo), Vector2(za, hi), Vector2(zc, hi), Vector2(zc, lo)]
		for i in (3 if rough else 1):      # (a sagging ridge: three lengths of it)
			var za := lerpf(zf, zb, i / 3.0) if rough else zf
			var zc := lerpf(zf, zb, (i + 1) / 3.0) if rough else zb
			var high := span_z.call(za, zc, eaves - 0.02, ry + 0.04) as Array
			# (its foot is level for a hand's width: a body in the valley by the next house's wall has a floor to jump from)
			var foot := span_z.call(za, zc, eaves - 0.02, eaves + th / cos(pitch) + VALLEY * tan(pitch)) as Array
			sol.prism(x0, x0 + VALLEY, foot)
			sol.loft(x0 + VALLEY, foot, xm - 0.12, high)
			sol.prism(xm - 0.12, xm + 0.12, high)
			sol.loft(xm + 0.12, high, x1 - VALLEY, foot)
			sol.prism(x1 - VALLEY, x1, foot)
		if over > 0.05:      # what stands out over the gable
			var low := span_z.call(zb, zb + over, eaves - 0.05, eaves + th / cos(pitch)) as Array
			var high := span_z.call(zb, zb + over, eaves + rise - 0.05, ry + 0.04) as Array
			sol.loft(x0, low, xm, high)
			sol.loft(xm, high, x1, low)
	else:
		for sg: float in [1.0, -1.0]:
			var ev := Vector3(0, rise, -sg * depth * 0.5).normalized()
			var ov := 0.02
			if sg > 0.0:
				ov = minf(0.36 if thatch else 0.26, (thick * 0.5 - zb - 0.02) / cos(pitch))
			var l := Vector2(depth * 0.5, rise).length() + ov
			_slope(b, Vector3(x0, eaves, zb if sg > 0.0 else zf) - ev * ov, Vector3.RIGHT, ev, uw, l, th, rc, _dice(r), _holes(uw, l, r2, true) if rough and sg > 0.0 else [], rough, fine and sg > 0.0)
		_ridge(b, Vector3(x0, ry, zm), Vector3(x1, ry, zm), Vector3.BACK, pitch, rc, _dice(r), rough)
		var ov := minf(0.36 if thatch else 0.26, (thick * 0.5 - zb - 0.02) / cos(pitch))
		var under := Vector2(zb + ov * cos(pitch), eaves - ov * sin(pitch))
		sol.block(x0, x1, eaves, zf, zb)
		var o := Solids.roof(zf, eaves, zm, ry + 0.04, 0.12, under + Vector2(sin(pitch), cos(pitch)) * th, under)
		for i in (3 if rough else 1):
			sol.prism(lerpf(x0, x1, i / 3.0) if rough else x0, lerpf(x0, x1, (i + 1) / 3.0) if rough else x1, o)
		if not thatch and rise > 2.0 and uw > 4.0 and r.randf() < 0.55:
			var dx := x0 + uw * r.randf_range(0.35, 0.65)
			_dormer(b, dx, zb, eaves, pitch, rise, rc, th, oak, daub, paint, _dice(r), rough, r2, wear, webs)
			var dy := eaves + minf(0.45, rise * 0.2)      # (`_dormer`'s own numbers)
			var dz := zb - (dy - eaves) / tan(pitch)
			var cheek := func(h: float) -> Array: return [Vector2(dz, dy - 0.2), Vector2(dz, dy + h), Vector2(dz - minf(h / tan(pitch) + 0.1, 2.4), dy + h), Vector2(dz - 0.3, dy - 0.2)]
			sol.loft(dx - 0.575, cheek.call(0.95), dx, cheek.call(1.57))
			sol.loft(dx, cheek.call(1.57), dx + 0.575, cheek.call(0.95))
	# --- a chimney: out in the yard against the wall, or up through the ridge
	if stack >= 0:
		_breast(b, Vector3(x0 + bw * (stack + 0.5), 0, zb), eaves, eaves + rise + th + r.randf_range(0.15, 0.45), stone, dress, _dice(r), rough, r2, sol)
	elif r.randf() < 0.85:
		var at := Vector3(x0 + 0.62 if r.randf() < 0.5 else x1 - 0.62, eaves, zm)
		if gable:
			at = Vector3(xm, eaves, zf + 0.8)
		var cw := r.randf_range(0.6, 0.78)
		_stack(b, at, Vector3(cw, rise + th + r.randf_range(0.6, 1.0), cw * 0.86), stone, dress, _dice(r), rough, r2, sol)
	# --- it leans, tilts and sags (a little always, a lot when rough); not its yard, which stands on the ground
	var sag := r.randf_range(0.02, 0.07)
	var tilt := r.randf_range(-0.008, 0.008)
	var lean := 0.0
	if rough:
		sag = r2.randf_range(0.3, 0.5) * clampf(uw / 5.0, 0.5, 1.1) * clampf(rise / 2.5, 0.2, 1.0)
		tilt = r2.randf_range(0.02, 0.045) * (1.0 if r2.randf() < 0.5 else -1.0)
		lean = -r2.randf_range(0.0, 0.03)
	var settle := func(p: Vector3) -> Vector3:
		var t := clampf(((p.z - zf) / depth) if gable else ((p.x - x0) / uw), 0.0, 1.0)
		p.y += tilt * (p.x - xm) * clampf(p.y / eaves, 0.0, 1.2) - sag * 4.0 * t * (1.0 - t) * smoothstep(eaves * 0.98, eaves + rise, p.y)
		p.z += lean * maxf(p.y - 0.3, 0.0) * smoothstep(zf, zf + 0.5, p.z)
		return p
	for i in range(from, b.v.size()):
		b.v[i] = settle.call(b.v[i])
	for i in range(webs_from, webs.size()):
		webs[i][0] = settle.call(webs[i][0])
	for p: PackedVector3Array in sol.lofts:
		for i in p.size():
			p[i] = settle.call(p[i])
			if not rough:      # (its roof is one length: half way between where it lies and where it sags to)
				p[i].y -= sag * 0.5 * smoothstep(eaves * 0.98, eaves + rise, p[i].y)
		row.lofts.append(p)
	row.keep_in(x0, x1, zf, Vector2(zm, ry), eaves - 0.6)
	if yard < 0.6:
		return
	# --- the yard
	for i in bays:
		var fx := x0 + bw * (i + 0.5)
		if use[i] == "lean":
			_lean_to(b, w, bw * i + 0.1, bw - 0.2, yard - 0.1, minf(2.35, eaves - 0.2), c(SHAKES[0], SHAKE) if thatch else rc, oak, _dice(r), q, rough, r2, row)
		elif use[i] != "stack" and use[i] != "door":
			var roll := r.randf()
			if roll < 0.34:
				_herb_bed(b, Vector3(fx, 0, zb + 0.35), bw - 0.3, 0.52, _dice(r), q, rough, leaf, bloom)
				row.box(fx - bw * 0.5 + 0.17, fx + bw * 0.5 - 0.17, 0.0, 0.12, zb + 0.11, zb + 0.59)   # (its earth)
			elif roll < 0.62:
				var pw := minf(bw - 0.35, 1.3)
				var ph := r.randf_range(0.6, 0.9)
				_woodpile(b, Vector3(fx, 0, zb + 0.1), pw, ph, _dice(r), q, rough)
				row.box(fx - pw * 0.5, fx + pw * 0.5, 0.0, ph * (0.6 if rough else 1.0) + 0.05, zb, zb + 0.46)
			elif roll < 0.86:
				var bx := fx + r.randf_range(-0.3, 0.3)
				_barrel(b, Vector3(bx, 0, zb + 0.4), _dice(r), q, rough)
				row.box(bx - 0.27, bx + 0.27, 0.0, 0.86, zb, zb + 0.67)   # (back to the wall: no gap behind it to drop into)
	if use.count("lean") == 0 and stack < 0 and uw > 4.4 and r.randf() < 0.6:
		_washing(b, Vector3(x0 + 0.35, 1.95, zb + yard - 0.12), Vector3(x1 - 0.35, 1.95, zb + yard - 0.12), _dice(r), rough)
	if rough:
		if r2.randf() < 0.6:
			_wheel(b, Vector3(x0 + uw * r2.randf_range(0.25, 0.75), 0, zb + 0.55), 0.52, 0.42, r2, q)
		_mud(b, Vector3(x0 + uw * r2.randf_range(0.3, 0.7), 0, zb + yard * 0.55), uw * 0.3, yard * 0.42, r2)
		var rw := _dice(r2)   # (fewer of them on Low, and the next cottage is the same either way)
		for i in (6 if q == 0 else 12):   # weeds along the foot of the wall and in the yard
			Rough.weed(Vector3(rw.randf_range(x0 + 0.1, x1 - 0.1), -0.01, zb + (rw.randf_range(0.08, 0.2) if rw.randf() < 0.6 else rw.randf_range(0.2, yard - 0.1))), rw, q, leaf)


# Where a rough roof is through: one big hole in the middle of it, a small one low down.
static func _holes(w: float, l: float, r2: RandomNumberGenerator, big: bool) -> Array:
	var out := []
	if big:
		out.append(Rough.blob(Vector2(w * r2.randf_range(0.3, 0.7), l * r2.randf_range(0.45, 0.6)), Vector2(clampf(w * 0.17, 0.3, 0.95), clampf(l * 0.16, 0.25, 0.7)), r2))
	var s := Vector2(clampf(w * 0.08, 0.2, 0.42), clampf(l * 0.07, 0.18, 0.34))
	var p := Vector2(w * r2.randf_range(0.12, 0.88), l * r2.randf_range(0.18, 0.3)).clamp(s * 1.5, (Vector2(w, l) - s * 1.5).max(s * 1.5))
	if out.is_empty() or not Rough.bounds(out[0]).grow(0.3).intersects(Rect2(p - s * 1.3, s * 2.6)):
		out.append(Rough.blob(p, s, r2))
	return out


static func _dormer(b: B, x: float, zb: float, eaves: float, pitch: float, rise: float, rc: Color, th: float, oak: Color, daub: Color, paint: Color, r: RandomNumberGenerator, rough: bool, r2: RandomNumberGenerator, wear: float, webs: Array) -> void:
	var dw := 1.15
	var wh := 0.85
	var rs := 0.62
	var y0 := eaves + minf(0.45, rise * 0.2)
	var w := W.new(Vector3(x - dw * 0.5, y0, zb - (y0 - eaves) / tan(pitch)), Vector3.RIGHT)
	w.holes = [Rect2(dw * 0.5 - 0.31, 0.2, 0.62, 0.56)]
	b.sd = r.randf() * 40.0
	_wall(b, w, PackedVector2Array([Vector2(0, 0), Vector2(dw, 0), Vector2(dw, wh), Vector2(dw * 0.5, wh + rs), Vector2(0, wh)]), w.holes, daub, wear)
	for sx: float in [0.0, dw]:
		_timber(b, w, absf(sx - 0.05), 0.0, absf(sx - 0.05), wh, 0.12, oak, r)
		b.face([w.p(sx, 0.0), w.p(sx, wh), w.p(sx, wh, -wh / tan(pitch) - 0.1), w.p(sx, 0.0, -0.1)], Vector3.LEFT if sx == 0.0 else Vector3.RIGHT, w.o, Vector3.BACK, Vector3.UP, daub, wear)
	_timber(b, w, 0.0, wh + 0.02, dw, wh + 0.02, 0.12, oak, r, 0.058)
	_timber(b, w, 0.0, 0.05, dw, 0.05, 0.12, oak, r, 0.058)
	_window(b, w, w.holes[0], oak, paint, r, rough, r2, false, webs, false)
	var hw := dw * 0.5 + 0.16
	var drop := 0.16 * rs / (dw * 0.5)
	var back := minf((wh + rs) / tan(pitch) + 0.15, 2.4)
	for sg: float in [-1.0, 1.0]:
		var ev := Vector3(-sg * hw, rs + drop, 0).normalized()
		_slope(b, Vector3(x + sg * hw, y0 + wh - drop, w.o.z - back), Vector3.BACK, ev, back + 0.2, Vector2(hw, rs + drop).length(), th * 0.8, rc, _dice(r), [], rough)
	var rt := Vector3(x, y0 + wh + rs + th * 1.1, w.o.z - back)
	_ridge(b, rt, rt + Vector3(0, 0, back + 0.2), Vector3.RIGHT, atan(rs / (dw * 0.5)), rc, r, rough)


static func _pot(b: B, at: Vector3) -> void:
	b.turned(at, Vector3.UP, [[0.0, 0.13], [0.06, 0.11], [0.3, 0.095], [0.32, 0.12], [0.36, 0.12], [0.36, 0.08], [0.2, 0.075], [0.2, 0.0]], 9, c(Color(0.62, 0.36, 0.24), CLAY))


# A chimney's shaft `s` big on `at`: field stone, a dressed cap, a clay pot; rough, its head has fallen in and it leans.
static func _stack(b: B, at: Vector3, s: Vector3, stone: Color, dress: Color, r: RandomNumberGenerator, rough: bool, r2: RandomNumberGenerator, sol: Solids.Row) -> void:
	b.sd = r.randf() * 40.0
	if not rough:
		b.block(at, s, stone)
		b.block(at + Vector3(0, s.y, 0), Vector3(s.x + 0.12, 0.09, s.z + 0.12), dress, 0.0, true)
		_pot(b, at + Vector3(0, s.y + 0.09, 0))
		sol.box(at.x - s.x * 0.5 - 0.04, at.x + s.x * 0.5 + 0.04, at.y, at.y + s.y + 0.09, at.z - s.z * 0.5 - 0.04, at.z + s.z * 0.5 + 0.04)
		return
	var from := b.v.size()
	var base := s.y - r2.randf_range(0.45, 0.75)
	b.block(at, Vector3(s.x, base, s.z), stone)
	for i in 4:   # (four corners, broken off at four heights)
		var hh := r2.randf_range(-0.12, 0.72)
		if hh > 0.1:
			b.block(at + Vector3(s.x * (0.25 if i % 2 == 0 else -0.25), base, s.z * (0.25 if i < 2 else -0.25)), Vector3(s.x * 0.5, hh, s.z * 0.5), stone)
	var lx := r2.randf_range(0.03, 0.07) * (1.0 if r2.randf() < 0.5 else -1.0)
	for i in range(from, b.v.size()):
		b.v[i].x += lx * maxf(b.v[i].y - at.y, 0.0)
	sol.box(at.x - s.x * 0.5, at.x + s.x * 0.5, at.y, at.y + base + 0.1, at.z - s.z * 0.5, at.z + s.z * 0.5)
	var p: PackedVector3Array = sol.lofts[-1]
	for i in p.size():
		p[i].x += lx * (p[i].y - at.y)
	sol.lofts[-1] = p


# An outside chimney: a broad breast on the back wall, stepping in at the shoulders, up past the eaves to over the ridge.
static func _breast(b: B, foot: Vector3, eaves: float, y1: float, stone: Color, dress: Color, r: RandomNumberGenerator, rough: bool, r2: RandomNumberGenerator, sol: Solids.Row) -> void:
	var w0 := r.randf_range(1.2, 1.4) * 0.5
	var w1 := 0.34
	var d0 := 0.56
	var ys := minf(eaves * 0.62, 2.3)
	var yt := ys + 0.55
	var z1 := foot.z + d0
	b.sd = r.randf() * 40.0
	b.block(foot + Vector3(0, 0, d0 * 0.5 - 0.05), Vector3(w0 * 2.0, ys, d0 + 0.1), stone)
	b.face([Vector3(foot.x - w0, ys, z1), Vector3(foot.x + w0, ys, z1), Vector3(foot.x + w1, yt, z1), Vector3(foot.x - w1, yt, z1)], Vector3.BACK, Vector3(foot.x, 0, z1), Vector3.RIGHT, Vector3.UP, stone)
	for sg: float in [-1.0, 1.0]:
		var a := Vector3(foot.x + sg * w0, ys, z1)
		var d := Vector3(foot.x + sg * w1, yt, z1)
		var bk := Vector3(0, 0, -d0 - 0.1)
		b.face([a, d, d + bk, a + bk], Vector3(sg * (yt - ys), w0 - w1, 0).normalized(), a, Vector3.BACK, (d - a).normalized(), dress)
	_stack(b, foot + Vector3(0, yt - 0.02, d0 * 0.5 - 0.05), Vector3(w1 * 2.0, y1 - yt, d0 + 0.1), stone, dress, r, rough, r2, sol)
	var at := func(h: float) -> Array: return [Vector2(foot.z, 0), Vector2(foot.z, h), Vector2(z1, h), Vector2(z1, 0)]
	sol.loft(foot.x - w0, at.call(ys), foot.x - w1, at.call(yt))
	sol.prism(foot.x - w1, foot.x + w1, at.call(yt))
	sol.loft(foot.x + w1, at.call(yt), foot.x + w0, at.call(ys))
