# The "rough neighborhood" look of a world border's rows (GroundBlock.ROUGHS; a piece's `rough` key, a tick in Creative):
# world_border.gd's row of house backs, let go. (border_cottages.gd does its own; it uses the outline helpers here.)
#
# world_border.gd `_houses` builds the very same houses, calling in here where a run-down one differs: `roof` (sagging, slates
# gone in steps down to battens, a tarp), `window` (boarded, cracked, stuffed with card), `gutter`, `door`, `tag` (graffiti)
# and `yard` (bins, bags, a mattress, a sofa, tyres, a fence panel). All from dice of their own (`r2`), so a tick never
# reshuffles the row. The walls' own decay is #ifdef ROUGH in world_border.gd's SHADER, `material` here.
#
# Graffiti is drawn strokes (GLYPHS), ours alone and family friendly: angels tease demons and the other way about. A writer's
# hand (Ted, Dec 21: "more like traditional graffiti"): leaning, crowded letters of uneven size off a slanted cap (NIB), an
# outline thrown down to one side, a shine, paint that ran, and an arrow under it.
extends RefCounted

const WB = preload("res://scripts/world_border.gd")
const SPRAY := 13     # graffiti
const CLOTH := 14     # mattress, sofa, tarpaulin
const LAMP := 15      # a lit bulkhead that flickers (its red: a number of its own)

# strokes of a letter: [curved, x, y, x, y...] in a unit square, their ends flicked out past it
const GLYPHS := {
	"A": [[0, -0.08, -0.06, 0.54, 1.06, 1.0, -0.1], [0, -0.04, 0.27, 1.1, 0.42]],
	"B": [[0, 0.08, 1.02, 0.02, -0.04], [0, -0.12, 0.96, 0.74, 1.05, 0.86, 0.76, 0.3, 0.54, 1.0, 0.34, 0.84, 0.03, -0.1, -0.05]],
	"C": [[0, 0.98, 0.66, 1.02, 0.92, 0.6, 1.06, 0.1, 0.8, -0.03, 0.36, 0.3, -0.05, 1.04, 0.14]],
	"D": [[0, 0.1, 1.0, 0.03, 0], [0, -0.14, 0.98, 0.62, 1.04, 1.02, 0.6, 0.82, 0.12, -0.12, -0.05]],
	"E": [[0, 1.04, 1.08, 0.1, 0.92, 0.0, 0.08, 1.0, -0.05], [0, -0.08, 0.47, 0.88, 0.6]],
	"F": [[0, 1.08, 1.08, 0.08, 0.92, 0.0, -0.14], [0, -0.06, 0.44, 0.86, 0.58]],
	"G": [[0, 0.98, 0.72, 1.0, 0.94, 0.56, 1.06, 0.06, 0.76, 0.0, 0.26, 0.42, -0.06, 0.96, 0.14, 0.92, 0.5, 0.44, 0.42]],
	"H": [[0, 0.1, 1.08, 0.0, -0.12], [0, 0.94, 1.12, 0.9, -0.06], [0, -0.14, 0.42, 1.1, 0.58]],
	"I": [[0, 0.56, 1.0, 0.44, 0.0], [0, 0.1, 0.94, 0.94, 1.06], [0, 0.02, -0.06, 0.88, 0.04]],
	"J": [[0, 0.2, 0.96, 1.08, 1.06], [0, 0.74, 1.0, 0.7, 0.22, 0.36, -0.06, -0.06, 0.24]],
	"K": [[0, 0.1, 1.06, 0.02, -0.08], [0, 1.06, 1.06, 0.08, 0.46, 1.12, -0.12]],
	"L": [[0, 0.12, 1.08, 0.0, 0.04, 0.94, -0.05, 1.06, 0.2]],
	"M": [[0, -0.08, -0.1, 0.12, 1.04, 0.5, 0.38, 0.9, 1.08, 1.06, -0.12]],
	"N": [[0, -0.04, -0.12, 0.1, 1.04, 0.86, -0.02, 1.0, 1.12]],
	"O": [[0, 0.7, 1.06, 0.12, 0.84, -0.04, 0.34, 0.34, -0.06, 0.9, 0.14, 1.04, 0.66, 0.44, 1.06]],
	"P": [[0, 0.12, 1.0, 0.0, -0.14], [0, -0.12, 0.96, 0.78, 1.05, 1.02, 0.74, 0.76, 0.46, 0.02, 0.38]],
	"R": [[0, 0.1, 1.0, 0.0, -0.1], [0, -0.12, 0.96, 0.76, 1.05, 0.98, 0.76, 0.74, 0.52, 0.06, 0.44], [0, 0.38, 0.48, 1.12, -0.14]],
	"S": [[0, 1.0, 0.76, 0.98, 0.98, 0.44, 1.05, 0.04, 0.78, 0.2, 0.56, 0.88, 0.46, 0.94, 0.16, 0.46, -0.06, -0.1, 0.14]],
	"T": [[0, -0.12, 0.9, 1.14, 1.06], [0, 0.56, 1.0, 0.42, -0.14]],
	"U": [[0, 0.02, 1.08, 0.0, 0.22, 0.38, -0.06, 0.9, 0.18, 1.02, 1.12]],
	"V": [[0, -0.06, 1.06, 0.44, -0.1, 1.12, 1.12]],
	"W": [[0, -0.08, 1.06, 0.2, -0.08, 0.52, 0.64, 0.76, -0.08, 1.12, 1.12]],
	"X": [[0, -0.08, -0.08, 1.08, 1.1], [0, 0.0, 1.04, 1.08, -0.08]],
	"Y": [[0, -0.06, 1.08, 0.5, 0.46], [0, 1.1, 1.1, 0.5, 0.46, 0.38, -0.16]],
	"Z": [[0, 0, 0.92, 1.02, 1.05, -0.04, -0.02, 1.1, 0.08]],
	"2": [[0, -0.04, 0.72, 0.44, 1.06, 0.98, 0.76, -0.08, -0.03, 1.1, 0.04]],
	"4": [[0, 0.78, -0.14, 0.72, 1.08, -0.08, 0.3, 1.12, 0.38]],
}
const NIB := Vector2(0.82, 0.57)   # the slant of the cap: strokes along it come out thin, across it fat
const TAGS := [["HORNS", "RULE"], ["HALOS", "DROOL"], ["GABE", "WOZ ERE"], ["LOST", "HALO"], ["BLESS", "THIS MESS"], ["HEAVEN", "CAN WAIT"],
		["UP 2", "NO GOOD"], ["WINGS R 4", "CHICKENS"], ["BE NICE"], ["HOT", "STUFF"], ["HOLY", "MOLY"], ["SMITE", "CLUB"], ["NO ANGELS"], ["BAAAD"]]
const SPRAYS := [Color(0.96, 0.36, 0.6), Color(0.98, 0.82, 0.2), Color(0.25, 0.78, 0.8), Color(0.56, 0.82, 0.25), Color(0.98, 0.52, 0.16), Color(0.93, 0.93, 0.9), Color(0.66, 0.46, 0.9)]

static var _mats := {}


# (named, so map_cache.gd can keep built rows: there is one, "full")
static func material(key := "full") -> ShaderMaterial:
	if not _mats.has(key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(insides(WB.SHADER.replace("global uniform float snow_cover;", "#define ROUGH\nglobal uniform float snow_cover;")))
		_mats[key] = ShaderMaterial.new()
		_mats[key].shader = sh
	return _mats[key]


# A run-down roof has holes, and gaps along its ridge: through those you see the inside of the far slope. Its back is drawn, dark (not
# drawn, the sky showed through both, and people can stand on these roofs: Dec 23). For the cottages' shader too.
static func insides(code: String) -> String:
	return code.replace("render_mode diffuse_burley;", "render_mode diffuse_burley, cull_disabled;").replace("SPECULAR = spec;",
			"SPECULAR = spec;\n	if (!FRONT_FACING) {\n		ALBEDO = vec3(0.012, 0.009, 0.007);\n		ROUGHNESS = 1.0;\n		SPECULAR = 0.0;\n	}")


# ---------------------------------------------------------------- outlines

static func steps(w: float, step: float) -> Array:
	var n := maxi(1, roundi(w / step))
	return range(n + 1).map(func(i: int) -> float: return w * i / n)


static func bounds(poly: PackedVector2Array) -> Rect2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		r = r.expand(p)
	return r


static func mid(poly: PackedVector2Array) -> Vector2:
	return bounds(poly).get_center()


# A ragged round outline.
static func blob(cen: Vector2, rad: Vector2, r: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 14:
		out.append(cen + Vector2.from_angle(TAU * i / 14.0) * rad * (r.randf_range(0.98, 1.25) if i % 2 == 0 else r.randf_range(0.72, 0.95)))
	return out


# A round outline in steps of whole slates.
static func stepped(cen: Vector2, rad: Vector2, st: Vector2, r: RandomNumberGenerator) -> PackedVector2Array:
	var right := []
	var left := []
	var n := maxi(1, roundi(rad.y / st.y))
	for i in range(-n, n):
		var t := (i + 0.5) / n
		var w := rad.x * sqrt(1.0 - t * t)
		var a := maxf(roundf(w * r.randf_range(0.75, 1.25) / st.x), 1.0) * st.x
		var b := maxf(roundf(w * r.randf_range(0.75, 1.25) / st.x), 1.0) * st.x
		var sh := st.x * 0.5 * absi(i % 2)
		right += [Vector2(cen.x + a + sh, cen.y + i * st.y), Vector2(cen.x + a + sh, cen.y + (i + 1) * st.y)]
		left += [Vector2(cen.x - b + sh, cen.y + i * st.y), Vector2(cen.x - b + sh, cen.y + (i + 1) * st.y)]
	left.reverse()
	return PackedVector2Array(right + left)


# The triangles of the grid us x vs with `holes` cut out of it (a grid line runs through each hole).
static func pierced(us: Array, vs: Array, holes: Array) -> Array:
	var out := []
	var boxes := holes.map(func(h: PackedVector2Array) -> Rect2: return bounds(h))
	for i in us.size() - 1:
		for j in vs.size() - 1:
			if us[i + 1] - us[i] < 0.0005 or vs[j + 1] - vs[j] < 0.0005:
				continue
			var a := Vector2(us[i], vs[j])
			var c := Vector2(us[i + 1], vs[j + 1])
			var cell := PackedVector2Array([a, Vector2(c.x, a.y), c, Vector2(a.x, c.y)])
			var left := [cell]
			for k in holes.size():
				if not (boxes[k] as Rect2).intersects(Rect2(a, c - a)):
					continue
				var next := []
				for p: PackedVector2Array in left:
					next += Geometry2D.clip_polygons(p, holes[k])
				left = next
			for p: PackedVector2Array in left:
				if p == cell:
					out.append(PackedVector2Array([a, cell[1], c]))
					out.append(PackedVector2Array([a, c, cell[3]]))
					continue
				var idx := Geometry2D.triangulate_polygon(p)
				for t in idx.size() / 3:
					out.append(PackedVector2Array([p[idx[t * 3]], p[idx[t * 3 + 1]], p[idx[t * 3 + 2]]]))
	return out


# A leafy tuft standing at `p`: cards out of one root, into `leaf` as [Transform3D, colour].
static func tuft(p: Vector3, s: float, col: Color, r: RandomNumberGenerator, q: int, leaf: Array) -> void:
	var n := 5 if q == 0 else 9
	for i in n:
		var a := TAU * i / n + r.randf_range(-0.3, 0.3)
		var y := Vector3(cos(a) * r.randf_range(0.25, 0.8), 1.0, sin(a) * r.randf_range(0.25, 0.8)).normalized()
		var x := y.cross(Vector3(cos(a), 0, sin(a))).normalized()
		leaf.append([Transform3D(Basis(x, y, x.cross(y)).scaled(Vector3.ONE * s * r.randf_range(0.8, 1.25)), p), WB._vary(col, r, 0.14)])


static func weed(p: Vector3, r: RandomNumberGenerator, q: int, leaf: Array) -> void:
	tuft(p, r.randf_range(1.0, 2.3), [Color(0.36, 0.42, 0.17), Color(0.45, 0.44, 0.2), Color(0.3, 0.38, 0.16)][r.randi() % 3], r, q, leaf)


# ---------------------------------------------------------------- the house

# Both slopes and the ridge, dipping in the middle of the house (by what this gives back); the back one (+z) holed, or under
# a tarpaulin.
static func roof(g: WB.G, x0: float, x1: float, eaves: float, rise: float, zm: float, hd: float, over: float, col: Color, r2: RandomNumberGenerator, q: int) -> float:
	var uw := x1 - x0
	var sag := r2.randf_range(0.16, 0.34) * clampf(uw / 5.0, 0.5, 1.2) * clampf(rise / 1.6, 0.3, 1.0)
	var dip := func(u: float) -> float: return sag * 4.0 * (u / uw) * (1.0 - u / uw)
	var th := 0.12
	for sd: float in [-1.0, 1.0]:
		var oz := over if sd > 0.0 else 0.0
		var a := Vector3(x0, eaves - rise * oz / hd, zm + sd * (hd + oz))
		var slope := Vector3(0, eaves + rise - a.y, zm - a.z)
		var L := slope.length()
		var ev := slope / L
		var up := Vector3(0, absf(ev.z), sd * ev.y)
		L += 0.06
		var at := func(u: float, v: float, h: float) -> Vector3: return a + Vector3(u, -float(dip.call(u)) * v / L, 0) + ev * v + up * h
		var put := func(p: Array, c: Color, face: Vector3) -> void:   # (UV.y: how far it has sunk, so the courses sink with it)
			var pts: Array = p.map(func(e: Vector3) -> Vector3: return at.call(e.x, e.y, e.z))
			if ((pts[1] as Vector3) - pts[0]).cross((pts[2] as Vector3) - pts[0]).dot(face) > 0.0:
				pts = [pts[0], pts[2], pts[1]]
				p = [p[0], p[2], p[1]]
			for i in 3:
				g.st.set_color(c)
				g.st.set_normal(face)
				g.st.set_uv(Vector2(0, float(dip.call(p[i].x)) * p[i].y / L))
				g.st.add_vertex(pts[i])
		var us := steps(uw, 0.7 if q > 0 else 1.3)
		var vs := steps(L, 1.4)
		var holes := []
		var tarp := sd > 0.0 and r2.randf() < 0.3
		var cen := Vector2(uw * r2.randf_range(0.32, 0.68), L * r2.randf_range(0.42, 0.6))
		var rad := Vector2(clampf(uw * 0.17, 0.4, 0.95), clampf(L * 0.17, 0.25, 0.62))
		if sd > 0.0 and not tarp:
			var st := Vector2(0.24, 0.104 / maxf(ev.y, 0.2))
			holes.append(stepped(cen, rad, st, r2))
			var small := Vector2(uw * (r2.randf_range(0.1, 0.25) if cen.x > uw * 0.5 else r2.randf_range(0.75, 0.9)), L * r2.randf_range(0.2, 0.7))
			holes.append(stepped(small, Vector2(0.3, 0.2), st, r2))
			for h: PackedVector2Array in holes:
				us.append(mid(h).x)
				vs.append(mid(h).y)
			us.sort()
			vs.sort()
		for t: PackedVector2Array in pierced(us, vs, holes):
			put.call([Vector3(t[0].x, t[0].y, th), Vector3(t[1].x, t[1].y, th), Vector3(t[2].x, t[2].y, th)], col, up)
		for i in us.size() - 1:
			for f in [[Vector3(us[i], 0, 0), Vector3(us[i + 1], 0, 0), Vector3(us[i + 1], 0, th), Vector3(us[i], 0, th), -ev], [Vector3(us[i], 0, 0), Vector3(us[i + 1], 0, 0), Vector3(us[i + 1], L, 0), Vector3(us[i], L, 0), -up]]:
				put.call([f[0], f[1], f[2]], col.darkened(0.0), f[4])
				put.call([f[0], f[2], f[3]], col, f[4])
		for u: float in [0.0, uw]:
			var f := Vector3.LEFT if u == 0.0 else Vector3.RIGHT
			put.call([Vector3(u, 0, 0), Vector3(u, L, 0), Vector3(u, L, th)], col, f)
			put.call([Vector3(u, 0, 0), Vector3(u, L, th), Vector3(u, 0, th)], col, f)
		g.st.set_uv(Vector2.ZERO)
		var bat := WB.m(Color(0.5, 0.4, 0.28), WB.CUT)
		var bs := Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up))
		for h: PackedVector2Array in holes:   # what is under it: the dark, rafters, battens (some snapped)
			var bb := bounds(h).grow(0.06).intersection(Rect2(0.02, 0.02, uw - 0.04, L - 0.1))
			var e := bb.end
			var dk := bb.grow(0.3).intersection(Rect2(0.02, 0.02, uw - 0.04, L - 0.04))   # (well past the edges: seen in under them)
			for i in 6:
				var ua := dk.position.x + dk.size.x * i / 6.0
				var ub := ua + dk.size.x / 6.0
				g.quad(at.call(ua, dk.position.y, 0.012), at.call(ub, dk.position.y, 0.012), at.call(ub, dk.end.y, 0.012), at.call(ua, dk.end.y, 0.012), WB.m(Color(0.035, 0.03, 0.028), WB.PLAIN), up)
			var u := ceilf(bb.position.x / 0.42) * 0.42
			while u < e.x:
				g.box(at.call(u, bb.get_center().y, 0.035), Vector3(0.07, 0.045, bb.size.y), bat, bs)
				u += 0.42
			var v := bb.position.y + 0.08
			while v < e.y:
				var cut := r2.randf_range(0.3, 0.6) if r2.randf() < 0.25 else 1.0
				g.box(at.call(bb.position.x + bb.size.x * cut * 0.5, v, 0.07), Vector3(bb.size.x * cut, 0.025, 0.04), bat, bs * Basis(Vector3.UP, r2.randf_range(-0.05, 0.05)))
				v += 0.2
		if tarp:
			var tc := WB.m(Color(0.2, 0.4, 0.68), CLOTH)
			var n := 5
			var rr := rad * Vector2(1.5, 1.9)
			var tp := func(i: int, j: int) -> Vector3:
				var u := clampf(cen.x + rr.x * (i * 2.0 / n - 1.0), 0.05, uw - 0.05)
				var v := clampf(cen.y + rr.y * (j * 2.0 / n - 1.0) + 0.05 * sin(i * 2.1), 0.05, L - 0.05)
				return at.call(u, v, th + 0.045 + 0.025 * sin(i * 1.9 + j * 2.3))
			for i in n:
				for j in n:
					g.quad(tp.call(i, j), tp.call(i + 1, j), tp.call(i + 1, j + 1), tp.call(i, j + 1), tc, up)
			for i in [0, n]:
				for j in [0, 2, n]:
					g.box((tp.call(i, j) as Vector3) + up * 0.04, Vector3(0.22, 0.08, 0.11), WB.m(Color(0.6, 0.3, 0.22), WB.PLAIN), bs * Basis(Vector3.UP, r2.randf() * 3.0))
		elif sd > 0.0:
			for i in 5:   # slates that slid and stopped
				var u := clampf(cen.x + r2.randf_range(-1.0, 1.0), 0.2, uw - 0.2)
				g.box(at.call(u, maxf(cen.y - rad.y - r2.randf_range(0.1, 0.9), 0.1), th + 0.015), Vector3(0.22, 0.02, 0.26), (col as Color).lightened(0.06), bs * Basis(Vector3.UP, r2.randf_range(-0.9, 0.9)))
	var n := maxi(3, roundi(uw / 0.42))
	for i in n:
		var u := uw * (i + 0.5) / n
		if i > 0 and i < n - 1 and r2.randf() < 0.28:   # (gone: the mortar it sat on)
			g.box(Vector3(x0 + u, eaves + rise + 0.07 - float(dip.call(u)), zm), Vector3(uw / n, 0.09, 0.1), WB.m(Color(0.42, 0.4, 0.37), WB.PLAIN))
			continue
		g.box(Vector3(x0 + u, eaves + rise + 0.09 - float(dip.call(u)) + r2.randf_range(-0.01, 0.03), zm), Vector3(uw / n - 0.012, 0.12, 0.2), col.darkened(0.15), Basis(Vector3.BACK, r2.randf_range(-0.05, 0.05)))
	return sag


# A back window `w` x `h` round `c`, in a bad way (world_border.gd `_window`'s frame, sill and lintel round it).
static func window(g: WB.G, c: Vector3, w: float, h: float, r2: RandomNumberGenerator, paint: Color, stone: Color, brick: bool) -> void:
	var z := c.z
	var t := 0.07
	var roll := r2.randf()
	var black := WB.m(Color(0.05, 0.05, 0.055), WB.PLAIN)
	if roll < 0.3:      # boards, any old how
		g.box(Vector3(c.x, c.y, z + 0.01), Vector3(w, h, 0.02), black)
		var n := r2.randi_range(3, 4)
		for i in n:
			g.box(Vector3(c.x + r2.randf_range(-0.05, 0.05), c.y + h * ((i + 0.5) / n - 0.5) + r2.randf_range(-0.06, 0.06), z + 0.085 + i * 0.003), Vector3(w + r2.randf_range(0.12, 0.34), r2.randf_range(0.15, 0.2), 0.03),
					WB.m(Color(0.62, 0.52, 0.38) * r2.randf_range(0.7, 1.05), WB.CUT), Basis(Vector3.BACK, r2.randf_range(-0.2, 0.2)))
	elif roll < 0.48:   # one sheet of plywood, screwed over the lot
		g.box(Vector3(c.x, c.y, z + 0.085), Vector3(w + 0.14, h + 0.1, 0.025), WB.m(Color(0.72, 0.58, 0.4), WB.CUT), Basis(Vector3.BACK, r2.randf_range(-0.04, 0.04)))
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				g.box(Vector3(c.x + sx * w * 0.5, c.y + sy * h * 0.46, z + 0.1), Vector3(0.03, 0.03, 0.012), black)
	else:
		g.box(Vector3(c.x, c.y, z + 0.008), Vector3(w - t, h - t, 0.016), WB.m(Color(0.13, 0.15, 0.17), WB.GLASS))
		g.box(Vector3(c.x, c.y, z + 0.04), Vector3(0.045, h - t, 0.05), paint)
		g.box(Vector3(c.x, c.y + h * 0.08, z + 0.04), Vector3(w - t, 0.045, 0.05), paint)
		for sx: float in [-1.0, 1.0]:   # each light of it: cracked, holed, or carded over
			var pc := Vector3(c.x + sx * w * 0.24, c.y - h * 0.2, z)
			var hs := Vector2(w * 0.2, h * 0.22)
			var what := r2.randf()
			if what < 0.4:
				var hub := pc + Vector3(r2.randf_range(-0.4, 0.4) * hs.x, r2.randf_range(-0.4, 0.4) * hs.y, 0.0)
				var n := 7
				var a0 := r2.randf() * TAU
				for i in n:
					var a := a0 + TAU * (i + r2.randf_range(-0.25, 0.25)) / n
					var d := Vector2.from_angle(a)
					var far := minf((hs.x - signf(d.x) * (hub.x - pc.x)) / maxf(absf(d.x), 0.01), (hs.y - signf(d.y) * (hub.y - pc.y)) / maxf(absf(d.y), 0.01))
					g.box(Vector3(hub.x + d.x * far * 0.5, hub.y + d.y * far * 0.5, z + 0.018), Vector3(far, 0.007, 0.003), WB.m(Color(0.75, 0.78, 0.8), WB.PLAIN), Basis(Vector3.BACK, a))
				if what < 0.26:
					var star := []
					for i in 12:
						star.append(Vector3(hub.x, hub.y, z + 0.021) + Vector3(cos(a0 + TAU * i / 12.0), sin(a0 + TAU * i / 12.0), 0) * hs.x * (r2.randf_range(0.6, 0.85) if i % 2 == 0 else r2.randf_range(0.25, 0.4)))
					for i in 12:
						g.flat(Vector3(hub.x, hub.y, z + 0.021), star[i], star[(i + 1) % 12], black, Vector3.BACK)
			elif what < 0.62:
				g.box(pc + Vector3(0, 0, 0.022), Vector3(hs.x * 2.0, hs.y * 2.2, 0.01), WB.m(Color(0.6, 0.46, 0.3), CLOTH))
				g.box(pc + Vector3(0, 0, 0.029), Vector3(hs.x * 2.3, 0.05, 0.004), WB.m(Color(0.62, 0.63, 0.62), WB.PLAIN), Basis(Vector3.BACK, 0.7))
				g.box(pc + Vector3(0, 0, 0.032), Vector3(hs.x * 2.3, 0.05, 0.004), WB.m(Color(0.62, 0.63, 0.62), WB.PLAIN), Basis(Vector3.BACK, -0.7))
	for sd: float in [-1.0, 1.0]:
		g.box(Vector3(c.x + sd * (w * 0.5 - t * 0.5), c.y, z + 0.035), Vector3(t, h, 0.07), paint)
		g.box(Vector3(c.x, c.y + sd * (h * 0.5 - t * 0.5), z + 0.035), Vector3(w - t * 2.0 - 0.004, t, 0.07), paint)
	g.box(Vector3(c.x, c.y - h * 0.5 - 0.05, z + 0.06), Vector3(w + 0.16, 0.08, 0.12), stone, Basis(Vector3.BACK, r2.randf_range(-0.03, 0.03)))
	if brick:
		g.box(Vector3(c.x, c.y + h * 0.5 + 0.09, z + 0.012), Vector3(w + 0.2, 0.18, 0.024), stone)


# The gutter come away at one end, the downpipe in two.
static func gutter(g: WB.G, x0: float, x1: float, gy: float, gz: float, zb: float, dx: float, iron: Color, r2: RandomNumberGenerator) -> void:
	var left := r2.randf() < 0.5
	var L := x1 - x0 - 0.02
	var keep := L * r2.randf_range(0.42, 0.62)
	var a := r2.randf_range(0.14, 0.27)
	var dirx := 1.0 if left else -1.0
	var from := (x0 if left else x1) + dirx * 0.01
	g.box(Vector3(from + dirx * keep * 0.5, gy, gz), Vector3(keep, 0.1, 0.11), iron)
	var rest := L - keep - 0.05
	g.box(Vector3(from + dirx * (keep + 0.03 + cos(a) * rest * 0.5), gy - 0.03 - sin(a) * rest * 0.5, gz), Vector3(rest, 0.1, 0.11), iron, Basis(Vector3.BACK, -dirx * a))
	var cut := gy * r2.randf_range(0.3, 0.45)
	g.box(Vector3(dx, (gy + cut) * 0.5, zb + 0.06), Vector3(0.075, gy - cut, 0.075), iron)
	g.box(Vector3(dx + 0.12 * dirx, cut * 0.48, zb + 0.12), Vector3(0.075, cut, 0.075), iron, Basis(Vector3.BACK, dirx * -0.2))


# Over a back door at `x`: planks nailed across, a bulkhead light on its last legs beside it.
static func door(g: WB.G, x: float, zb: float, r2: RandomNumberGenerator) -> void:
	if r2.randf() < 0.6:
		for i in 2:
			g.box(Vector3(x, 0.75 + i * 0.75, zb + 0.085 + i * 0.006), Vector3(1.32, 0.17, 0.03), WB.m(Color(0.62, 0.52, 0.38) * r2.randf_range(0.75, 1.0), WB.CUT), Basis(Vector3.BACK, r2.randf_range(0.12, 0.3) * (1.0 if i == 0 else -1.0)))
	lamp(g, Vector3(x - 0.86, 1.95, zb), r2)


static func lamp(g: WB.G, at: Vector3, r2: RandomNumberGenerator) -> void:
	g.box(at + Vector3(0, 0, 0.03), Vector3(0.34, 0.21, 0.06), WB.m(Color(0.14, 0.14, 0.15), WB.IRON), Basis(Vector3.BACK, 0.18))
	g.box(at + Vector3(0, 0, 0.075), Vector3(0.24, 0.12, 0.05), WB.m(Color(r2.randf(), 0.8, 0.5), LAMP), Basis(Vector3.BACK, 0.18))
	for i in 2:
		g.box(at + Vector3(-0.045 + i * 0.09, 0, 0.104), Vector3(0.014, 0.17, 0.014), WB.m(Color(0.14, 0.14, 0.15), WB.IRON), Basis(Vector3.BACK, 0.18))


# ---------------------------------------------------------------- graffiti

# A sprayed line through `pts` (metres on the wall round `o`), about `w` wide, `d` off the wall: fat and thin with the way
# it runs, its ends cut on the slant. `grow`: that much more all round (the outline under it).
static func _spray(g: WB.G, o: Vector3, pts: PackedVector2Array, w: float, d: float, col: Color, grow := 0.0) -> void:
	var n := pts.size()
	var side := []
	for i in n:
		var a := (pts[i] - pts[maxi(i - 1, 0)]).normalized()
		var b := (pts[mini(i + 1, n - 1)] - pts[i]).normalized()
		if i == 0:
			a = b
		if i == n - 1:
			b = a
		var s := (a.orthogonal() + b.orthogonal()).normalized()
		if s == Vector2.ZERO:
			s = a.orthogonal()
		var fat := 0.5 + 0.35 * (absf(a.cross(NIB)) + absf(b.cross(NIB)))
		side.append(s * (w * 0.5 * fat + grow) / maxf(s.dot(a.orthogonal()), 0.55))
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in n:
		left.append(pts[i] + side[i])
		right.append(pts[i] - side[i])
	var back := (pts[0] - pts[1]).normalized()
	var on := (pts[n - 1] - pts[n - 2]).normalized()
	left[0] += back * (grow + w * 0.5)
	right[0] += back * grow
	left[n - 1] += on * grow
	right[n - 1] += on * (grow + w * 0.5)
	var at := func(p: Vector2) -> Vector3: return o + Vector3(p.x, p.y, d)
	for i in n - 1:
		g.quad(at.call(right[i]), at.call(right[i + 1]), at.call(left[i + 1]), at.call(left[i]), col, Vector3.BACK)


static func _curve(p: PackedVector2Array, sub: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in p.size() - 1:
		for k in sub:
			out.append(p[i].cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, p.size() - 1)], float(k) / sub))
	out.append(p[p.size() - 1])
	return out


# The tags of one row, shuffled: no two houses in a row say the same.
static func deck(r2: RandomNumberGenerator) -> Array:
	var out := TAGS.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := r2.randi_range(0, i)
		var t: Array = out[i]
		out[i] = out[j]
		out[j] = t
	return out


# What is sprayed on house ui's back wall between xa and xb: words in the blank band round the first floor (`y`), or, where
# it is narrow or the dice say so, a doodle.
static func tag(g: WB.G, xa: float, xb: float, zb: float, y: float, ui: int, tags: Array, r2: RandomNumberGenerator, q: int) -> void:
	var c := Vector3((xa + xb) * 0.5, y + 0.08, zb)
	var fill: Color = SPRAYS[r2.randi() % SPRAYS.size()]
	var room := Vector2(xb - xa - 0.7, 1.12)
	if room.x < 2.6 or r2.randf() < 0.22:
		doodle(g, c + Vector3(r2.randf_range(-0.2, 0.2) * maxf(room.x, 0.0), 0, 0), minf(0.46, room.x * 0.5), r2.randi() % 5, fill, q)
		return
	letters(g, c, room, tags[ui % tags.size()], fill, Color(0.1, 0.09, 0.14), r2, q)


# Lines of outlined letters round `c` on the wall, inside `room` (metres).
static func letters(g: WB.G, c: Vector3, room: Vector2, lines: Array, fill: Color, edge: Color, r2: RandomNumberGenerator, q: int) -> void:
	var wide := 0.0
	for s: String in lines:
		wide = maxf(wide, _width(s))
	var h := minf(room.x / (wide + 0.35), room.y / (lines.size() * 1.27 + 0.22))
	var tilt := r2.randf_range(-0.02, 0.09)
	var shine := fill.lerp(Color.WHITE, 0.7)
	var ink := WB.m(edge, SPRAY)
	var low := 0.0
	var far := 0.0
	for li in lines.size():
		var s: String = lines[li]
		var x := -_width(s) * 0.5 * h
		var y := ((lines.size() - 1) * 0.5 - li) * h * 1.27 - h * 0.4
		low = y
		far = -x
		for i in s.length():
			var gw := _glyph_w(s[i])
			if GLYPHS.has(s[i]):
				# (the first letter big, the rest up and down; each over the one before it)
				var big := 1.15 if i == 0 else r2.randf_range(0.92, 1.1)
				var lift := r2.randf_range(-0.07, 0.07) * h
				var mid_ := Vector2(x + gw * h * 0.5, y + h * 0.5 + lift).rotated(tilt)
				var lean := Transform2D(tilt + r2.randf_range(-0.08, 0.08), mid_)
				var d := 0.01 + i * 0.006
				var strokes := []
				for st: Array in GLYPHS[s[i]]:
					var p := PackedVector2Array()
					for k in range(1, st.size(), 2):
						var u := Vector2(float(st[k]) - 0.5, float(st[k + 1]) - 0.5)
						p.append(lean * (Vector2(u.x * (gw - 0.12) + u.y * 0.16, u.y * 0.86) * h * big))
					strokes.append(_curve(p, 2 if q == 0 else 4) if st[0] == 1 else p)
				var w := 0.2 * h
				for p: PackedVector2Array in strokes:
					if q > 0:   # (the outline thrown down to one side)
						_spray(g, c + Vector3(0.075 * h, -0.075 * h, 0), p, w, 0.006, ink, 0.055 * h)
					_spray(g, c, p, w, d, ink, 0.055 * h)
				for p: PackedVector2Array in strokes:
					_spray(g, c, p, w, d + 0.003, WB.m(fill, SPRAY))
				if q > 0:
					var p: PackedVector2Array = strokes[0]
					var a := p[0].lerp(p[1], 0.12)
					_spray(g, c + Vector3(-0.03 * h, 0.02 * h, 0), PackedVector2Array([a, p[0].lerp(p[1], 0.5)]), 0.045 * h, d + 0.005, WB.m(shine, SPRAY))
				var runs := r2.randf()
				var drip := r2.randf_range(0.25, 0.6) * h
				if runs < 0.3:   # paint that ran
					var foot: Vector2 = strokes[0][0]
					for p: PackedVector2Array in strokes:
						for e in [p[0], p[p.size() - 1]]:
							if e.y < foot.y:
								foot = e
					_spray(g, c, PackedVector2Array([foot, foot - Vector2(0, drip)]), 0.05 * h, d + 0.002, WB.m(fill, SPRAY))
			x += gw * h
	# an arrow under the lot
	if r2.randf() < 0.6:
		var y := low - 0.24 * h
		var e := Vector2(far + 0.12 * h, y + 0.1 * h).rotated(tilt)
		var line := _curve(PackedVector2Array([Vector2(-far, y - 0.02 * h).rotated(tilt), Vector2(-far * 0.2, y + 0.07 * h).rotated(tilt), Vector2(far * 0.4, y - 0.04 * h).rotated(tilt), e]), 2 if q == 0 else 4)
		var head := PackedVector2Array([e + Vector2(-0.3, 0.2) * h, e, e + Vector2(-0.2, -0.24) * h])
		for p: PackedVector2Array in [line, head]:
			_spray(g, c, p, 0.12 * h, 0.008, ink, 0.035 * h)
			_spray(g, c, p, 0.12 * h, 0.011, WB.m(fill, SPRAY))


# (letters crowd each other: a little less than they are wide)
static func _glyph_w(ch: String) -> float:
	return {" ": 0.42, "I": 0.5, "M": 0.98, "W": 1.0}.get(ch, 0.78)


static func _width(s: String) -> float:
	var w := 0.0
	for ch in s:
		w += _glyph_w(ch)
	return w


# A quick picture `r` in radius: a smiley with a halo or with horns, a pitchfork, a crown, a heart with horns.
static func doodle(g: WB.G, c: Vector3, r: float, which: int, col: Color, q: int) -> void:
	var sub := 2 if q == 0 else 3
	var line := func(p: Array, curved: bool, w := 0.13, k: Color = col) -> void:
		var v := PackedVector2Array()
		for i in range(0, p.size(), 2):
			v.append(Vector2(p[i], p[i + 1]) * r)
		_spray(g, c, _curve(v, sub) if curved else v, w * r, 0.008, WB.m(k, SPRAY))
	var ring := func(cx: float, cy: float, rx: float, ry: float) -> Array:
		var v := []
		for i in 9:
			v += [cx + cos(TAU * i / 8.0 + 0.4) * rx, cy + sin(TAU * i / 8.0 + 0.4) * ry]
		return v
	match which % 5:
		0, 1:
			line.call(ring.call(0, 0, 0.75, 0.72), true)
			line.call([-0.27, 0.12, -0.27, 0.3], false, 0.16)
			line.call([0.27, 0.12, 0.27, 0.3], false, 0.16)
			line.call([-0.42, -0.18, 0.0, -0.45, 0.42, -0.18], true)
			if which % 5 == 0:
				line.call(ring.call(0, 1.02, 0.52, 0.15), true, 0.11, Color(0.98, 0.84, 0.25))
			else:
				line.call([-0.62, 0.45, -0.72, 1.0, -0.22, 0.72], false)
				line.call([0.62, 0.45, 0.72, 1.0, 0.22, 0.72], false)
				line.call([0.16, -0.4, 0.2, -0.62], false, 0.24, Color(0.95, 0.35, 0.45))
		2:
			line.call([0, -1.0, 0, 0.95], false)
			line.call([-0.5, 0.95, -0.46, 0.3, 0, 0.12, 0.46, 0.3, 0.5, 0.95], true)
			for x: float in [-0.5, 0.0, 0.5]:
				line.call([x - 0.14, 0.74, x, 1.0, x + 0.14, 0.74], false, 0.1)
		3:
			line.call([-0.8, -0.45, -0.85, 0.5, -0.4, 0.05, 0.0, 0.7, 0.4, 0.05, 0.85, 0.5, 0.8, -0.45, -0.8, -0.45], false)
			for x: float in [-0.4, 0.0, 0.4]:
				line.call([x, -0.22, x + 0.01, -0.2], false, 0.17)
		_:
			line.call([0, -0.8, -0.75, 0.0, -0.62, 0.52, -0.2, 0.55, 0, 0.25, 0.2, 0.55, 0.62, 0.52, 0.75, 0.0, 0, -0.8], true)
			line.call([-0.55, 0.62, -0.7, 1.0, -0.3, 0.7], false, 0.11)
			line.call([0.55, 0.62, 0.7, 1.0, 0.3, 0.7], false, 0.11)


# ---------------------------------------------------------------- rubbish

# A box with soft edges `rad` round, turned by `b`; `lump`: how uneven.
static func soft(g: WB.G, c: Vector3, s: Vector3, rad: float, col: Color, b := Basis(), lump := 0.0, seed_ := 0.0, sub := 1) -> void:
	var h := s * 0.5
	rad = minf(rad, minf(h.x, minf(h.y, h.z)))
	var at := func(p: Vector3) -> Array:
		var core := p.clamp(-(h - Vector3.ONE * rad), h - Vector3.ONE * rad)
		var n := (p - core).normalized()
		var o := core + n * rad
		if lump > 0.0:
			o += n * lump * (sin(o.x * 13.0 + seed_) * sin(o.y * 11.0 + seed_ * 2.0) + sin(o.z * 14.0 + seed_ * 3.0) * 0.7)
		return [c + b * o, b * n]
	for ax in 3:
		var iu := (ax + 1) % 3
		var iv := (ax + 2) % 3
		var ts := []
		for i in [iu, iv]:
			var e: float = h[i]
			var row := [-e]
			for k in sub + 1:
				row.append(lerpf(-(e - rad), e - rad, float(k) / sub))
			row.append(e)
			ts.append(row)
		for sg: float in [-1.0, 1.0]:
			var f := Vector3.ZERO
			f[ax] = sg
			for i in ts[0].size() - 1:
				for j in ts[1].size() - 1:
					if ts[0][i + 1] - ts[0][i] < 0.0005 or ts[1][j + 1] - ts[1][j] < 0.0005:
						continue
					var v := []
					for e in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
						var p := f * h[ax]
						p[iu] = ts[0][e[0]]
						p[iv] = ts[1][e[1]]
						v.append(at.call(p))
					g.tri(v[0][0], v[1][0], v[2][0], v[0][1], v[1][1], v[2][1], col, col, col, b * f)
					g.tri(v[0][0], v[2][0], v[3][0], v[0][1], v[2][1], v[3][1], col, col, col, b * f)


static func _bag(g: WB.G, at: Vector3, s: float, r2: RandomNumberGenerator) -> void:
	var col := WB.m([Color(0.1, 0.1, 0.11), Color(0.1, 0.1, 0.11), Color(0.16, 0.24, 0.18), Color(0.8, 0.8, 0.77)][r2.randi() % 4], WB.PLAIN)
	soft(g, at + Vector3(0, s * 0.36, 0), Vector3(s, s * 0.76, s * 0.9), s * 0.36, col, Basis(Vector3.UP, r2.randf() * TAU), s * 0.05, r2.randf() * 9.0, 2)
	g.cyl(at + Vector3(0, s * 0.68, 0), at + Vector3(s * 0.05, s * 0.92, 0), s * 0.07, s * 0.16, 6, col, true)


static func _bin(g: WB.G, at: Vector3, r2: RandomNumberGenerator) -> void:
	var col := WB.m([Color(0.17, 0.27, 0.2), Color(0.16, 0.2, 0.32), Color(0.2, 0.2, 0.21)][r2.randi() % 3], WB.PLAIN)
	var b := Basis(Vector3.UP, r2.randf_range(-0.35, 0.35))
	var p := func(x: float, y: float, z: float) -> Vector3: return at + b * Vector3(x, y, z)
	var lo := Vector2(0.2, 0.22)
	var hi := Vector2(0.27, 0.32)
	for e in [[Vector2(-1, 1), Vector2(1, 1)], [Vector2(1, 1), Vector2(1, -1)], [Vector2(1, -1), Vector2(-1, -1)], [Vector2(-1, -1), Vector2(-1, 1)]]:
		var a: Vector2 = e[0]
		var c: Vector2 = e[1]
		var m := (a + c) * 0.5
		g.quad(p.call(a.x * lo.x, 0.06, a.y * lo.y), p.call(c.x * lo.x, 0.06, c.y * lo.y), p.call(c.x * hi.x, 0.95, c.y * hi.y), p.call(a.x * hi.x, 0.95, a.y * hi.y), col, b * Vector3(m.x, -0.07, m.y))
	for e in [[Vector3(0, 0.96, 0.33), Vector3(0.6, 0.06, 0.04)], [Vector3(0, 0.96, -0.33), Vector3(0.6, 0.06, 0.04)], [Vector3(0.28, 0.96, 0), Vector3(0.04, 0.06, 0.64)], [Vector3(-0.28, 0.96, 0), Vector3(0.04, 0.06, 0.64)]]:
		g.box(p.call(e[0].x, e[0].y, e[0].z), e[1], col, b)
	g.quad(p.call(-0.27, 0.88, -0.31), p.call(0.27, 0.88, -0.31), p.call(0.27, 0.88, 0.31), p.call(-0.27, 0.88, 0.31), WB.m(Color(0.05, 0.05, 0.05), WB.PLAIN), Vector3.UP)
	# its lid flung back on what is heaped in it
	g.box(p.call(0, 1.24, -0.32), Vector3(0.58, 0.04, 0.62), col.lightened(0.05), b * Basis(Vector3.RIGHT, -1.15))
	for sx: float in [-0.24, 0.24]:
		for e: float in [-0.03, 0.03]:   # (a cap each way)
			g.cyl(p.call(sx, 0.1, -0.24), p.call(sx + e, 0.1, -0.24), 0.1, 0.1, 8, WB.m(Color(0.08, 0.08, 0.08), WB.PLAIN), true)
	_bag(g, p.call(-0.06, 0.86, 0.06), 0.46, r2)
	_bag(g, p.call(0.12, 0.92, -0.08), 0.36, r2)
	g.box(p.call(0.12, 1.06, 0.2), Vector3(0.3, 0.24, 0.05), WB.m(Color(0.68, 0.53, 0.35), CLOTH), b * Basis(Vector3(1, 0.4, 0.2).normalized(), 0.6))


# An old mattress stood against the wall, buckling.
static func _mattress(g: WB.G, at: Vector3, r2: RandomNumberGenerator) -> void:
	var col := WB.m(Color(0.86, 0.82, 0.72), CLOTH)
	var lean := Basis(Vector3.BACK, r2.randf_range(-0.12, 0.12)) * Basis(Vector3.RIGHT, -0.2)
	var n := 5
	for i in n:   # (five pads, the middle ones bellied out)
		var y := (i + 0.5) * 1.8 / n
		soft(g, at + lean * Vector3(0, y, 0.2 + 0.09 * sin(PI * (i + 0.5) / n)), Vector3(1.3, 1.8 / n + 0.03, 0.2), 0.06, col, lean, 0.006, i * 2.0)
	for sg: float in [-1.0, 1.0]:
		for i in n:
			g.box(at + lean * Vector3(sg * 0.32, (i + 0.5) * 1.8 / n, 0.3 + 0.09 * sin(PI * (i + 0.5) / n)), Vector3(0.05, 1.8 / n, 0.012), WB.m(Color(0.42, 0.5, 0.66), CLOTH), lean)


static func _sofa(g: WB.G, at: Vector3, r2: RandomNumberGenerator) -> void:
	var col := WB.m([Color(0.56, 0.32, 0.2), Color(0.36, 0.44, 0.34), Color(0.5, 0.3, 0.42), Color(0.62, 0.5, 0.24)][r2.randi() % 4], CLOTH)
	var b := Basis(Vector3.UP, r2.randf_range(-0.12, 0.12)) * Basis(Vector3.BACK, r2.randf_range(0.03, 0.08))
	var p := func(x: float, y: float, z: float) -> Vector3: return at + b * Vector3(x, y, z)
	soft(g, p.call(0, 0.24, 0), Vector3(1.75, 0.3, 0.72), 0.05, col, b)
	soft(g, p.call(0, 0.58, -0.27), Vector3(1.75, 0.62, 0.22), 0.09, col, b * Basis(Vector3.RIGHT, -0.12), 0.006, 1.0, 2)
	for sx: float in [-1.0, 1.0]:
		soft(g, p.call(sx * 0.82, 0.4, 0), Vector3(0.22, 0.52, 0.76), 0.1, col, b)
	soft(g, p.call(-0.34, 0.45, 0.06), Vector3(0.68, 0.17, 0.58), 0.07, WB.m(Color(col.r, col.g, col.b).lightened(0.07), CLOTH), b * Basis(Vector3.BACK, 0.05), 0.006, 4.0, 2)
	soft(g, p.call(0.42, 0.52, 0.16), Vector3(0.66, 0.17, 0.58), 0.07, WB.m(Color(col.r, col.g, col.b).lightened(0.04), CLOTH), b * Basis(Vector3(0.3, 0.6, 1).normalized(), -0.38), 0.006, 7.0, 2)
	soft(g, p.call(0.3, 0.41, 0.3), Vector3(0.34, 0.07, 0.2), 0.034, WB.m(Color(0.88, 0.82, 0.62), CLOTH), b, 0.012, 3.0, 2)   # (stuffing)


static func _tyres(g: WB.G, at: Vector3, r2: RandomNumberGenerator, q: int) -> int:   # (how many)
	var col := WB.m(Color(0.1, 0.1, 0.1), WB.PLAIN)
	var n := r2.randi_range(2, 3)
	var sides := 10 if q == 0 else 16
	for k in n:
		var c := at + Vector3(r2.randf_range(-0.06, 0.06), 0.1 + k * 0.2, r2.randf_range(-0.05, 0.05))
		var prof := [Vector2(0.17, -0.08), Vector2(0.27, -0.1), Vector2(0.33, -0.05), Vector2(0.33, 0.05), Vector2(0.27, 0.1), Vector2(0.17, 0.08), Vector2(0.17, -0.08)]
		for i in sides:
			var a := Vector3(cos(TAU * i / sides), 0, sin(TAU * i / sides))
			var e := Vector3(cos(TAU * (i + 1) / sides), 0, sin(TAU * (i + 1) / sides))
			for j in prof.size() - 1:
				var u: Vector2 = prof[j]
				var v: Vector2 = prof[j + 1]
				var nn := Vector2(v.y - u.y, u.x - v.x).normalized()
				g.quad(c + a * u.x + Vector3(0, u.y, 0), c + e * u.x + Vector3(0, u.y, 0), c + e * v.x + Vector3(0, v.y, 0), c + a * v.x + Vector3(0, v.y, 0), col, (a + e).normalized() * nn.x + Vector3(0, nn.y, 0))
	return n


# A fence panel `w` wide along the front: slats gone, one end down.
static func _fence(g: WB.G, at: Vector3, w: float, r2: RandomNumberGenerator) -> void:
	var tilt := r2.randf_range(0.07, 0.16) * (1.0 if r2.randf() < 0.5 else -1.0)
	var b := Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, -r2.randf_range(0.05, 0.14))
	var o := at + Vector3(0, absf(tilt) * w * 0.35, 0)
	var n := roundi(w / 0.17)
	for i in n:
		if r2.randf() < 0.24:
			continue
		var h := 1.5 * (r2.randf_range(0.35, 0.8) if r2.randf() < 0.22 else 1.0)
		g.box(o + b * Vector3(w * ((i + 0.5) / n - 0.5), h * 0.5, 0.02), Vector3(0.14, h, 0.018), WB.m(Color(0.5, 0.4, 0.29) * r2.randf_range(0.75, 1.1), WB.CUT), b * Basis(Vector3.BACK, r2.randf_range(-0.03, 0.03)))
	for y: float in [0.3, 1.15]:
		g.box(o + b * Vector3(0, y, -0.02), Vector3(w, 0.08, 0.045), WB.m(Color(0.42, 0.33, 0.24), WB.CUT), b)
	for sx: float in [-1.0, 1.0]:
		g.box(at + Vector3(sx * (w * 0.5 + 0.06), 0.8, -0.05), Vector3(0.1, 1.6, 0.1), WB.m(Color(0.4, 0.33, 0.26), WB.CUT), Basis(Vector3.BACK, r2.randf_range(-0.05, 0.05)))


static func _boxes(g: WB.G, at: Vector3, r2: RandomNumberGenerator) -> float:   # (how high)
	var y := 0.0
	for i in 2:
		var s := Vector3(r2.randf_range(0.45, 0.6), r2.randf_range(0.3, 0.4), 0.42) * (1.0 - i * 0.2)
		var b := Basis(Vector3.UP, r2.randf_range(-0.5, 0.5))
		g.box(at + Vector3(0, y + s.y * 0.5, 0), s, WB.m(Color(0.62, 0.48, 0.31), CLOTH), b)
		y += s.y
		if i == 1:
			for sx: float in [-1.0, 1.0]:
				g.box(at + Vector3(0, y, 0) + b * Vector3(sx * (s.x * 0.5 + 0.07), 0.02, 0), Vector3(0.2, 0.012, s.z), WB.m(Color(0.66, 0.52, 0.34), CLOTH), b * Basis(Vector3.BACK, -sx * 0.5))
	return y


# What has piled up behind the house, from `xa` to `xb` along the wall at `zb`, out to `zf`; clear of the back door at `door`
# (its x, or INF). `sol`: border_solids.gd's Row, told how much room each thing takes up.
static func yard(g: WB.G, xa: float, xb: float, zb: float, zf: float, door_x: float, r2: RandomNumberGenerator, q: int, leaf: Array, sol) -> void:
	var deep := zf - zb
	if deep > 0.8:
		var deck := ["bin", "sofa", "mattress", "tyres", "bags", "boxes", "bin", "fence"]
		for i in range(deck.size() - 1, 0, -1):
			var j := r2.randi_range(0, i)
			var t: String = deck[i]
			deck[i] = deck[j]
			deck[j] = t
		var wide := {"bin": 0.75, "sofa": 1.95, "mattress": 1.5, "tyres": 0.8, "bags": 1.1, "boxes": 0.75, "fence": 1.9}
		var x := xa + 0.3
		for what: String in deck:
			var w: float = wide[what]
			if door_x < INF and x + w > door_x - 0.6 and x < door_x + 0.6:
				x = door_x + 0.65
			if x + w > xb - 0.15:
				continue
			var at := Vector3(x + w * 0.5, 0, zb + minf(deep * 0.5, 0.52))
			match what:
				"bin":
					_bin(g, at, r2)
					sol.box(at.x - 0.28, at.x + 0.28, 0.0, 1.0, zb, at.z + 0.33)   # (all of it back to the wall: no gap behind to drop into)
				"sofa":
					_sofa(g, at, r2)
					sol.box(at.x - 0.9, at.x + 0.9, 0.0, 0.52, at.z - 0.15, at.z + 0.37)
					sol.box(at.x - 0.9, at.x + 0.9, 0.0, 0.88, zb, at.z - 0.15)
				"mattress":
					_mattress(g, Vector3(at.x, 0, zb + 0.24), r2)
					sol.prism(at.x - 0.65, at.x + 0.65, [Vector2(zb, 0), Vector2(zb, 1.75), Vector2(zb + 0.17, 1.79), Vector2(zb + 0.6, 0)])
				"tyres":
					sol.box(at.x - 0.3, at.x + 0.3, 0.0, 0.2 * _tyres(g, at, r2, q), zb, at.z + 0.3)
				"fence":
					_fence(g, Vector3(at.x, 0, zf - 0.15), w - 0.2, r2)
					sol.box(at.x - w * 0.5, at.x + w * 0.5, 0.0, 1.45, zf - 0.24, zf - 0.12)
				"boxes":
					sol.box(at.x - 0.27, at.x + 0.27, 0.0, _boxes(g, at, r2), zb, at.z + 0.22)
				_:
					for i in 3:
						_bag(g, at + Vector3(-0.3 + i * 0.3, 0.0 if i != 1 else 0.02, r2.randf_range(-0.14, 0.2)), r2.randf_range(0.42, 0.58), r2)
					sol.box(at.x - 0.5, at.x + 0.5, 0.0, 0.38, zb, at.z + 0.28)
			x += w + r2.randf_range(0.05, 0.3)
	var rw := RandomNumberGenerator.new()   # (fewer weeds on Low, and the next house is the same either way)
	rw.seed = r2.randi()
	for i in int((xb - xa) * (1.4 if q == 0 else 2.6)):
		weed(Vector3(rw.randf_range(xa + 0.1, xb - 0.1), -0.01, zb + (rw.randf_range(0.04, 0.14) if rw.randf() < 0.55 or deep < 0.3 else rw.randf_range(0.1, deep - 0.05))), rw, q, leaf)
