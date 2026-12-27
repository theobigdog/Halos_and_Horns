# Horns and haloes for sale behind the two corner stores' checkouts (Ted, Dec 14: "Can we add some horns and halos
# for sale behind both corner store checkout counters? Some of the fancier looking horns/halos and some of the
# [cheap] ones too, with appropriate prices. And more variety in color than just hellfire red and whatnot.").
#   halos(kd, wall_z, panels, y0, y1)   house_shop.gd ("Manna from Heaven"): sky-blue velvet boards in gilt frames
#            on the back wall under the high shelves, three haloes on gilt pegs on each, a price tag hanging under
#            every one. Prices run on sevens and threes; the dear ones on the left, the bargain bin on the right.
#   horns(k, wall_z, x0, x1, y0, y1, velvet)   demon_store.gd: one long velvet board over the back shelves (where
#            the three trophy plaques were), eight pairs from an obsidian-and-gold crown to a single chipped horn
#            with its pair snapped off. Prices run on sixes.
# What is drawn goes in this file's own buckets ("mx_*": material(m)), except the boards, frames and plaques, which
# use the store's own ("paint", "gilt"/"ds_gilt", "wood"). Colours are written as seen (the shader turns them
# linear). UV2 carries the finish: x = which (the enum below), y = how much it glows (haloes).
# Nothing random at build time but a seeded RandomNumberGenerator (the tinsel); nothing flashes (the haloes' light
# swells along the ring at 0.14 Hz).
extends RefCounted

const DD = preload("res://scripts/demon_den.gd")

enum { NATURAL, LACQUER, METAL, GLITTER, PLASTIC, PEARL, TARNISH, GEM }

const GOLD := Color(0.95, 0.76, 0.32)
const INK_DARK := Color(0.1, 0.09, 0.12)

static var _mats := {}


# ---------------------------------------------------------------- the halo boards (the angel shop)

# [what, price, fancy tag]
const HALOS := [["double", "$333.33", true], ["seraph", "$777.77", true], ["starry", "$144.44", true],
		["classic", "$77.77", true], ["pearl", "$27.77", true], ["preloved", "$7.77", false],
		["glowstick", "$3.33", false], ["tinsel", "$1.11", false], ["boing", "$0.77", false]]


static func halos(kd: Dictionary, wall_z: float, panels: Array, y0: float, y1: float) -> void:
	var paint := DD._st(kd, "paint")
	var gilt := DD._st(kd, "gilt")
	var gc := Color(0.88, 0.7, 0.36)
	var velvet := Color(0.13, 0.2, 0.4)
	var i := 0
	for pn: Vector2 in panels:
		_board(paint, gilt, wall_z, pn.x, pn.y, y0, y1, velvet, gc)
		var front := wall_z + 0.026
		for j in 3:
			var x := lerpf(pn.x, pn.y, (j + 0.5) / 3.0)
			var c := Vector3(x, lerpf(y0, y1, 0.63), front + 0.022)
			var e: Array = HALOS[i]
			var bottom := _halo(kd, str(e[0]), c, front)
			_tag(kd, bottom, str(e[1]), bool(e[2]), [-0.06, 0.08, -0.03, 0.05, -0.07, 0.22, -0.12, 0.1, -0.09][i], false)
			i += 1


# A board on the wall: velvet over x0..x1, y0..y1, in a moulded gilt frame (strips butted, not overlapping, and
# every face at least 4 mm from the next facing the same way: the flicker check).
static func _board(paint: SurfaceTool, gilt: SurfaceTool, wall_z: float, x0: float, x1: float, y0: float, y1: float, velvet: Color, gc: Color) -> void:
	var fw := 0.035
	DD._box(paint, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, wall_z + 0.004 + 0.011), Vector3(x1 - x0 - 0.02, y1 - y0 - 0.02, 0.022), velvet)
	for e: Array in [[x0, x1, y1 - fw, y1], [x0, x1, y0, y0 + fw], [x0, x0 + fw, y0 + fw, y1 - fw], [x1 - fw, x1, y0 + fw, y1 - fw]]:
		var c := Vector3((e[0] + e[1]) * 0.5, (e[2] + e[3]) * 0.5, wall_z + 0.008 + 0.0175)
		DD._box(gilt, c, Vector3(e[1] - e[0], e[3] - e[2], 0.035), gc)


# One halo hung on a gilt peg, its middle at c (its plane facing +z); returns where its tag's thread is tied.
static func _halo(kd: Dictionary, kind: String, c: Vector3, board: float) -> Vector3:
	var st := DD._st(kd, "mx_halo")
	var R := 0.1
	var peg := func(top: Vector3) -> void:   # (a gilt peg out of the board, the ring resting on it)
		st.set_uv2(Vector2(METAL, 0.0))
		DD._sweep(st, [Vector3(top.x, top.y, board - 0.004), Vector3(top.x, top.y + 0.004, top.z + 0.016)], [0.006, 0.005], 6, GOLD.darkened(0.1))
	match kind:
		"seraph":   # gold, a sunburst of long and short rays, six sapphires
			st.set_uv2(Vector2(METAL, 0.45))
			DD._ring(st, c, Vector3.RIGHT, Vector3.UP, R, 0.013, GOLD, 48, 10)
			for j in 24:
				var a := TAU * (j + 0.5) / 24.0
				var dir := Vector3(cos(a), sin(a), 0)
				var ln := 0.042 if j % 2 == 0 else 0.024
				DD._point(st, c + dir * (R + 0.008), dir.cross(Vector3.BACK) * (0.009 if j % 2 == 0 else 0.006), Vector3(0, 0, 0.004), c + dir * (R + 0.008 + ln), GOLD.lightened(0.1), 4)
			st.set_uv2(Vector2(METAL, 0.45))
			for j in 6:   # (a gold collar round each stone)
				var a := TAU * j / 6.0 + PI * 0.5
				DD._ring(st, c + Vector3(cos(a), sin(a), 0) * R + Vector3(0, 0, 0.0112), Vector3.RIGHT, Vector3.UP, 0.0112, 0.0022, GOLD, 16, 5)
			st.set_uv2(Vector2(GEM, 0.35))
			for j in 6:
				var a := TAU * j / 6.0 + PI * 0.5
				_gem(st, c + Vector3(cos(a), sin(a), 0) * R + Vector3(0, 0, 0.0105), 0.0108, 0.0085, Color(0.12, 0.3, 0.95))
			peg.call(c + Vector3(0, R - 0.013, 0))
			return c - Vector3(0, R + 0.013, 0)
		"double":   # two white-gold rings, one in the other, blazing
			st.set_uv2(Vector2(METAL, 0.95))
			DD._ring(st, c, Vector3.RIGHT, Vector3.UP, R, 0.011, Color(1.0, 0.94, 0.74), 48, 10)
			DD._ring(st, c + Vector3(0, 0, 0.004), Vector3.RIGHT, Vector3.UP, R * 0.72, 0.008, Color(1.0, 0.97, 0.86), 40, 9)
			peg.call(c + Vector3(0, R - 0.011, 0))
			return c - Vector3(0, R + 0.011, 0)
		"starry":   # silver, seven pale blue stars round its top
			st.set_uv2(Vector2(METAL, 0.3))
			DD._ring(st, c, Vector3.RIGHT, Vector3.UP, R, 0.01, Color(0.86, 0.88, 0.92), 48, 10)
			st.set_uv2(Vector2(METAL, 0.6))
			for j in 7:
				var a := lerpf(PI * 0.08, PI * 0.92, j / 6.0)
				_star(st, c + Vector3(cos(a), sin(a), 0) * (R + 0.02) + Vector3(0, 0, 0.004), 0.022 if j == 3 else 0.016, Color(0.78, 0.88, 1.0), a - PI * 0.5)
			peg.call(c + Vector3(0, R - 0.01, 0))
			return c - Vector3(0, R + 0.01, 0)
		"classic":   # a plain, thick gold ring, glowing
			st.set_uv2(Vector2(METAL, 0.6))
			DD._ring(st, c, Vector3.RIGHT, Vector3.UP, R, 0.016, Color(1.0, 0.8, 0.3), 48, 12)
			peg.call(c + Vector3(0, R - 0.016, 0))
			return c - Vector3(0, R + 0.016, 0)
		"pearl":   # rose gold strung with pearls
			st.set_uv2(Vector2(METAL, 0.2))
			DD._ring(st, c, Vector3.RIGHT, Vector3.UP, R * 0.95, 0.008, Color(0.93, 0.62, 0.52), 48, 8)
			st.set_uv2(Vector2(PEARL, 0.05))
			for j in 18:
				var a := TAU * (j + 0.5) / 18.0
				DD._blob(st, c + Vector3(cos(a), sin(a), 0) * R * 0.95 + Vector3(0, 0, 0.008), Vector3.ONE * 0.0105, Color(0.96, 0.93, 0.9), {"lat": 7, "lon": 12})
			peg.call(c + Vector3(0, R * 0.95 - 0.008, 0))
			return c - Vector3(0, R * 0.95 + 0.012, 0)
		"preloved":   # tarnished brass, dented and out of round, hanging crooked
			st.set_uv2(Vector2(TARNISH, 0.06))
			var pts := []
			var radii := []
			for j in 41:
				var a := TAU * j / 40.0 + PI * 0.5
				var rr := R * (1.0 - 0.09 * exp(-pow((a - 3.6) * 3.0, 2.0)) + 0.025 * sin(a * 2.0))
				pts.append(c + Vector3(cos(a) * rr, sin(a) * rr * 0.97, 0.008 * sin(a * 3.0)))
				radii.append(0.011)
			DD._sweep(st, pts, radii, 10, Color(0.72, 0.56, 0.3), {"open": true})
			peg.call(c + Vector3(0, R - 0.011, 0))
			return c - Vector3(0, R * 0.96 + 0.011, 0)
		"glowstick":   # a neon green glow stick bent round, its ends in a white plastic joiner
			st.set_uv2(Vector2(PLASTIC, 1.0))
			var pts := []
			var radii := []
			for j in 43:
				var a := lerpf(-PI * 0.5 + 0.12, PI * 1.5 - 0.12, j / 42.0)
				pts.append(c + Vector3(cos(a), sin(a), 0) * R)
				radii.append(0.0085)
			DD._sweep(st, pts, radii, 10, Color(0.55, 1.0, 0.25))
			st.set_uv2(Vector2(PLASTIC, 0.0))
			DD._sweep(st, [c + Vector3(-0.022, -R, 0), c + Vector3(0.022, -R, 0)], [0.012, 0.012], 14, Color(0.95, 0.95, 0.92))
			peg.call(c + Vector3(0, R - 0.0085, 0))
			return c - Vector3(0, R + 0.012, 0)
		"tinsel":   # magenta tinsel on a wire ring, strands standing out all round
			st.set_uv2(Vector2(GLITTER, 0.08))
			DD._ring(st, c, Vector3.RIGHT, Vector3.UP, R, 0.007, Color(0.85, 0.2, 0.6), 28, 5)
			var rng := RandomNumberGenerator.new()
			rng.seed = 7707
			for j in 64:
				var a := TAU * j / 64.0 + rng.randf() * 0.08
				var b := rng.randf() * TAU
				var radial := Vector3(cos(a), sin(a), 0)
				var dir := (radial * cos(b) + Vector3.BACK * sin(b) + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3), 0)).normalized()
				var p := c + radial * R
				var side := dir.cross(Vector3.BACK if absf(dir.z) < 0.9 else Vector3.RIGHT).normalized()
				DD._point(st, p, side * 0.0035, side.cross(dir).normalized() * 0.0012, p + dir * rng.randf_range(0.016, 0.026),
						Color(0.95, 0.35, 0.75) if j % 3 != 0 else Color(0.85, 0.82, 0.95), 3)
			peg.call(c + Vector3(0, R - 0.007, 0))
			return c - Vector3(0, R + 0.02, 0)
		_:   # "boing": a party halo, yellow plastic on a spring off a black headband
			var hb := c + Vector3(0, -0.055, 0)
			st.set_uv2(Vector2(PLASTIC, 0.0))
			var arc := []
			var ar := []
			for j in 25:
				var a := lerpf(-0.25, PI + 0.25, j / 24.0)
				arc.append(hb + Vector3(cos(a) * 0.085, sin(a) * 0.075, 0))
				ar.append(0.006)
			DD._sweep(st, arc, ar, 9, Color(0.08, 0.08, 0.09), {"squash": Vector2(1.0, 1.6)})
			var coil := []
			var cr := []
			for j in 41:
				var t := j / 40.0
				coil.append(hb + Vector3(cos(t * TAU * 5.0) * 0.006, 0.075 + t * 0.07, sin(t * TAU * 5.0) * 0.006))
				cr.append(0.0018)
			DD._sweep(st, coil, cr, 4, Color(0.75, 0.76, 0.78))
			st.set_uv2(Vector2(PLASTIC, 0.35))
			DD._ring(st, hb + Vector3(0, 0.155, 0), Vector3.RIGHT, Vector3(0, 0.42, 0.91).normalized(), 0.07, 0.008, Color(1.0, 0.86, 0.15), 40, 9)
			peg.call(hb + Vector3(0, 0.07, 0))
			return hb + Vector3(0, -0.02, 0)


# A cut stone facing +z, its girdle at c: a table, a crown of flat facets.
static func _gem(st: SurfaceTool, c: Vector3, r: float, h: float, col: Color) -> void:
	DD._flat(st)
	var at := func(k: float, z: float, a: float) -> Vector3: return c + Vector3(cos(a) * r * k, sin(a) * r * k, z * h)
	for j in 8:
		var a := TAU * j / 8.0
		var m := a + TAU / 16.0
		var e := a + TAU / 8.0
		var t0: Vector3 = at.call(0.56, 1.0, a)
		var t1: Vector3 = at.call(0.56, 1.0, e)
		var g0: Vector3 = at.call(1.0, 0.2, a)
		var g1: Vector3 = at.call(1.0, 0.2, e)
		var k: Vector3 = at.call(0.86, 0.68, m)
		var o := Vector3(cos(m), sin(m), 0)
		DD._t(st, at.call(0.0, 1.0, 0.0), t0, t1, col.lightened(0.1), Vector3.BACK)
		DD._t(st, t0, t1, k, col.lightened(0.28), o + Vector3.BACK * 2.0)
		DD._t(st, t0, g0, k, col, o + Vector3.BACK)
		DD._t(st, t1, k, g1, col.darkened(0.25), o + Vector3.BACK)
		DD._t(st, g0, g1, k, col.lightened(0.12), o + Vector3.BACK * 0.5)
	DD._grp(st)


# A five-pointed star, flat with a low ridge front and back, its middle at c, turned `turn` about z.
static func _star(st: SurfaceTool, c: Vector3, r: float, col: Color, turn: float) -> void:
	var ring := []
	for k in 10:
		var a := turn + PI * 0.5 + TAU * k / 10.0
		ring.append(c + Vector3(cos(a), sin(a), 0) * (r if k % 2 == 0 else r * 0.42))
	DD._flat(st)
	for f: float in [1.0, -1.0]:
		var tip := c + Vector3(0, 0, 0.005 * f)
		for k in 10:
			var a: Vector3 = ring[k]
			var b: Vector3 = ring[(k + 1) % 10]
			DD._t(st, a, b, tip, col, ((a + b) * 0.5 - c) * 0.3 + Vector3(0, 0, f) * r)


# ---------------------------------------------------------------- the horn board (the demon store)

# [what, price, fancy tag]
const HORNS := [["crown", "$666.66", true], ["ram", "$466.66", true], ["chrome", "$266.66", true], ["frost", "$166.66", true],
		["twist", "$66.66", true], ["glitter", "$6.66", false], ["neon", "$1.66", false], ["chipped", "$0.66", false]]


static func horns(k: Dictionary, wall_z: float, x0: float, x1: float, y0: float, y1: float, velvet: Color) -> void:
	_board(DD._st(k, "paint"), DD._st(k, "ds_gilt"), wall_z, x0, x1, y0, y1, velvet, Color(0.86, 0.66, 0.26))
	var front := wall_z + 0.026
	var n := HORNS.size()
	for i in n:
		var x := lerpf(x0, x1, (i + 0.5) / n)
		var c := Vector3(x, lerpf(y0, y1, 0.4), front)
		var e: Array = HORNS[i]
		var bottom := _horn_pair(k, str(e[0]), c)
		_tag(k, bottom, str(e[1]), bool(e[2]), [0.05, -0.07, 0.04, -0.05, 0.08, -0.14, 0.12, 0.3][i], true)


# One horn from `root` along path(u) (an offset, u 0..1), r0 thick at the root, tapering to a point; col(u) its colour
# along it; `rings` raised growth rings (0: smooth); `bands` gilt bands at those u.
static func _horn(st: SurfaceTool, root: Vector3, path: Callable, r0: float, col: Callable, rings := 0.0, n := 14, sides := 8, bands := []) -> void:
	var pts := []
	var radii := []
	for i in n + 1:
		var u := float(i) / n
		pts.append(root + (path.call(u) as Vector3))
		radii.append(maxf(r0 * pow(1.0 - u, 0.8), 0.0012))
	var o := {"col": col}
	if rings > 0.0:
		o["sec"] = func(_a: float, u: float) -> float:
			return 1.0 + 0.1 * pow(0.5 + 0.5 * cos(TAU * u * rings), 6.0) * (1.0 - smoothstep(0.7, 0.92, u))
	DD._sweep(st, pts, radii, sides, Color.WHITE, o)
	for bu: float in bands:
		var p: Vector3 = root + (path.call(bu) as Vector3)
		var tg: Vector3 = ((path.call(bu + 0.02) as Vector3) - (path.call(bu - 0.02) as Vector3)).normalized()
		var a := tg.cross(Vector3.BACK if absf(tg.z) < 0.9 else Vector3.RIGHT).normalized()
		var keep := st   # (the bands are gold, metal: their own finish)
		keep.set_uv2(Vector2(METAL, 0.05))
		DD._ring(keep, p, a, tg.cross(a).normalized(), r0 * pow(1.0 - bu, 0.8) + 0.0015, 0.0035, GOLD, 16, 4)


static func _grad(a: Color, b: Color, from := 0.0, to := 1.0) -> Callable:
	return func(u: float) -> Color: return a.lerp(b, smoothstep(from, to, u))


# A pair of horns (or what is left of one) on its mount, the mount's middle at c on the board's face; returns where
# its tag's thread is tied.
static func _horn_pair(k: Dictionary, kind: String, c: Vector3) -> Vector3:
	var st := DD._st(k, "mx_halo")
	var wood := DD._st(k, "wood")
	var plaque := func(w: float, h: float) -> Vector3:   # a dark shield-shaped plaque, the horns' roots on its front
		DD._block(wood, c + Vector3(0, -h * 0.5, 0.012), Vector2(w * 0.36, 0.012), c + Vector3(0, h * 0.5, 0.012), Vector2(w * 0.5, 0.012),
				Color(0.17, 0.1, 0.07, 0.0), Basis(), true, 2.0)
		return c + Vector3(0, h * 0.5 - 0.035, 0.03)
	var headband := func(col: Color) -> Vector3:   # a plastic headband hung on a peg, seen from the front: an arch
		st.set_uv2(Vector2(PLASTIC, 0.0))
		var arc := []
		var ar := []
		for j in 15:
			var a := lerpf(-0.25, PI + 0.25, j / 14.0)
			arc.append(c + Vector3(cos(a) * 0.09, sin(a) * 0.08 - 0.03, 0.02))
			ar.append(0.0065)
		DD._sweep(st, arc, ar, 6, col, {"squash": Vector2(1.0, 1.6)})
		st.set_uv2(Vector2(METAL, 0.0))
		DD._sweep(st, [c + Vector3(0, 0.05, -0.004), c + Vector3(0, 0.054, 0.03)], [0.005, 0.0045], 6, Color(0.6, 0.6, 0.62))
		return c + Vector3(0, 0.05, 0.02)
	match kind:
		"crown":   # obsidian lacquer, gold tips and bands: two great horns sweeping up and two small ones before them
			var top: Vector3 = plaque.call(0.2, 0.15)
			st.set_uv2(Vector2(LACQUER, 0.0))
			for sx: float in [-1.0, 1.0]:
				_horn(st, top + Vector3(sx * 0.04, 0, 0), func(u: float) -> Vector3: return Vector3(sx * (0.05 * u + 0.035 * sin(u * 2.6)), 0.24 * u, 0.025 * sin(u * PI)),
						0.024, _grad(Color(0.05, 0.045, 0.06), Color(0.95, 0.75, 0.3), 0.72, 0.9), 0.0, 16, 9, [0.3, 0.55])
				st.set_uv2(Vector2(LACQUER, 0.0))
				_horn(st, top + Vector3(sx * 0.075, -0.035, 0.008), func(u: float) -> Vector3: return Vector3(sx * 0.07 * u, 0.09 * u - 0.02 * u * u, 0.02 * u),
						0.013, _grad(Color(0.05, 0.045, 0.06), Color(0.95, 0.75, 0.3), 0.6, 0.9), 0.0, 9, 7)
				st.set_uv2(Vector2(LACQUER, 0.0))
			return c - Vector3(0, 0.075, -0.02)
		"ram":   # ivory ram's curls, ridged, coiling out over and down each side
			var top: Vector3 = plaque.call(0.17, 0.14)
			st.set_uv2(Vector2(NATURAL, 0.0))
			for sx: float in [-1.0, 1.0]:
				var curl := func(u: float) -> Vector3:
					var rho := 0.072 * (1.0 - 0.52 * u)
					var phi := PI * 0.8 - u * PI * 1.75
					var p0 := Vector2(cos(PI * 0.8), sin(PI * 0.8)) * 0.072
					var p := Vector2(cos(phi), sin(phi)) * rho
					return Vector3(sx * (p.x - p0.x), p.y - p0.y, 0.035 * u)
				_horn(st, top + Vector3(sx * 0.03, 0, 0), curl, 0.026, _grad(Color(0.93, 0.88, 0.76), Color(0.62, 0.52, 0.4), 0.4, 1.0), 16.0, 24, 9)
			return c - Vector3(0, 0.07, -0.02)
		"chrome":   # mirror-polished devil horns
			var top: Vector3 = plaque.call(0.16, 0.13)
			st.set_uv2(Vector2(METAL, 0.0))
			for sx: float in [-1.0, 1.0]:
				_horn(st, top + Vector3(sx * 0.035, 0, 0), func(u: float) -> Vector3: return Vector3(sx * (0.045 * sin(u * PI * 0.85) + 0.01 * u), 0.19 * u, -0.012 * u),
						0.02, _grad(Color(0.86, 0.88, 0.92), Color(0.95, 0.96, 0.98)), 0.0, 14, 8)
			return c - Vector3(0, 0.065, -0.02)
		"frost":   # long and spiralled, white fading to ice blue, a cold glow at the tips
			var top: Vector3 = plaque.call(0.16, 0.13)
			st.set_uv2(Vector2(LACQUER, 0.18))
			for sx: float in [-1.0, 1.0]:
				_horn(st, top + Vector3(sx * 0.035, 0, 0), func(u: float) -> Vector3: return Vector3(sx * (0.04 * u + 0.008 * sin(u * 14.0)), 0.25 * u, 0.008 * cos(u * 14.0) + 0.02 * u),
						0.017, _grad(Color(0.96, 0.98, 1.0), Color(0.35, 0.7, 1.0), 0.25, 1.0), 9.0, 18, 8)
			return c - Vector3(0, 0.065, -0.02)
		"twist":   # bruise purple twisted into a corkscrew, hot pink at the tips
			var top: Vector3 = plaque.call(0.16, 0.13)
			st.set_uv2(Vector2(LACQUER, 0.0))
			for sx: float in [-1.0, 1.0]:
				_horn(st, top + Vector3(sx * 0.035, 0, 0), func(u: float) -> Vector3: return Vector3(sx * (0.035 * u + 0.016 * sin(u * 11.0)), 0.2 * u, 0.016 * (1.0 - cos(u * 11.0))),
						0.018, _grad(Color(0.3, 0.1, 0.42), Color(1.0, 0.35, 0.7), 0.5, 1.0), 0.0, 20, 8)
			return c - Vector3(0, 0.065, -0.02)
		"glitter":   # party horns: hot pink glitter on a black headband
			headband.call(Color(0.08, 0.08, 0.09))
			st.set_uv2(Vector2(GLITTER, 0.0))
			for sx: float in [-1.0, 1.0]:
				var root := c + Vector3(sx * 0.055, 0.032, 0.02)
				_horn(st, root, func(u: float) -> Vector3: return Vector3(sx * 0.02 * u * u, 0.075 * u, 0.0), 0.017, _grad(Color(1.0, 0.3, 0.7), Color(1.0, 0.55, 0.85)), 0.0, 8, 8)
			return c + Vector3(0, -0.055, 0.02)
		"neon":   # little neon green nubs on a white headband
			headband.call(Color(0.95, 0.95, 0.93))
			st.set_uv2(Vector2(PLASTIC, 0.35))
			for sx: float in [-1.0, 1.0]:
				var root := c + Vector3(sx * 0.055, 0.032, 0.02)
				_horn(st, root, func(u: float) -> Vector3: return Vector3(sx * 0.008 * u, 0.04 * u, 0.0), 0.016, _grad(Color(0.45, 1.0, 0.15), Color(0.7, 1.0, 0.4)), 0.0, 6, 8)
			return c + Vector3(0, -0.055, 0.02)
		_:   # "chipped": rust-brown goat horn with a chip out of it, and the stump where its pair snapped off
			var top: Vector3 = plaque.call(0.15, 0.12)
			st.set_uv2(Vector2(NATURAL, 0.0))
			_horn(st, top + Vector3(0.03, 0, 0), func(u: float) -> Vector3: return Vector3(0.05 * u, 0.15 * u + 0.02 * sin(u * PI), -0.03 * u * u),
					0.02, _grad(Color(0.55, 0.3, 0.14), Color(0.3, 0.17, 0.08)), 10.0, 14, 8)
			DD._sweep(st, [top + Vector3(-0.03, 0, 0), top + Vector3(-0.036, 0.03, 0.002)], [0.02, 0.017], 8, Color(0.5, 0.28, 0.13))
			st.set_uv2(Vector2(NATURAL, 0.0))
			DD._blob(st, top + Vector3(-0.036, 0.031, 0.002), Vector3(0.016, 0.004, 0.016), Color(0.78, 0.66, 0.5), {"lat": 3, "lon": 8})
			return c - Vector3(0, 0.06, -0.02)


# ---------------------------------------------------------------- price tags

static func _text_width(V, txt: String) -> float:
	if not V._glyphs.has(txt):
		var tmp := SurfaceTool.new()
		tmp.begin(Mesh.PRIMITIVE_TRIANGLES)
		V._text(tmp, [Vector3.ZERO, Vector3.RIGHT, Vector3.UP, Vector3.BACK], Vector2.ZERO, txt, 1.0, 0.0, Color.WHITE, 0.0, 0.0)
	var g: PackedVector2Array = V._glyphs[txt]
	var lo := INF
	var hi := -INF
	for p in g:
		lo = minf(lo, p.x)
		hi = maxf(hi, p.x)
	return hi - lo if hi > lo else 1.0


# A price tag hanging on a thread from `tie`: a card turned a little (`tilt`), the price cut from the game's font on
# its face. Fancy: an ivory (angels) or parchment (demons) card edged in gold, dark ink. Cheap: a fluorescent card.
static func _tag(k: Dictionary, tie: Vector3, price: String, fancy: bool, tilt: float, demon: bool) -> void:
	var V = load("res://scripts/vehicles.gd")
	var th := 0.034
	var w := _text_width(V, price) * th + 0.034
	var h := th + 0.03
	var bas := Basis(Vector3.BACK, tilt)
	var top := tie + Vector3(0, -0.03, 0.004)
	var cc := top - bas.y * (h * 0.5 + 0.006)
	var card := DD._st(k, "mx_tag")
	var cheap := [Color(1.0, 0.92, 0.2), Color(1.0, 0.55, 0.2), Color(0.6, 1.0, 0.35), Color(1.0, 0.45, 0.7)]
	var col: Color = (Color(0.93, 0.86, 0.68) if demon else Color(0.98, 0.97, 0.93)) if fancy else cheap[(price.length() + int(tie.x * 10.0)) % 4]
	DD._box(card, cc, Vector3(w, h, 0.003), col, bas)
	if fancy:   # the gold edge: a slightly bigger card behind
		var gold := DD._st(k, "mx_halo")
		gold.set_uv2(Vector2(METAL, 0.0))
		DD._box(gold, cc + Vector3(0, 0, -0.0045), Vector3(w + 0.008, h + 0.008, 0.003), GOLD)
	# the thread, from the tie down to a hole at the card's top
	DD._sweep(card, [tie, top], [0.0012, 0.0012], 3, Color(0.92, 0.9, 0.85) if not demon else Color(0.5, 0.08, 0.06))
	var ink := DD._st(k, "mx_ink")
	var ink_col: Color = (Color(0.45, 0.05, 0.05) if demon else Color(0.1, 0.16, 0.38)) if fancy else INK_DARK
	V._text(ink, [cc + Vector3(0, 0, 0.0015), bas.x, bas.y, Vector3.BACK], Vector2(0, -0.003), price, th, 0.0012, ink_col, 0.0, 0.0)


# ---------------------------------------------------------------- the material

const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform int mode = 0;      // 0 the goods (UV2.x their finish, UV2.y their glow), 1 a tag's card, 2 its ink
uniform bool detail = true;
varying vec3 lp;
void vertex() { lp = VERTEX; }
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	vec3 col = COLOR.rgb;
	vec3 emit = vec3(0.0);
	float rough = 0.5;
	float metal = 0.0;
	float spec = 0.5;
	float height = 0.0;
	float g = n3(lp * 60.0);
	float g2 = n3(lp * 230.0);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	if (mode == 0) {
		int fin = int(UV2.x + 0.5);
		float u = UV.y;
		if (fin == 0) {
			// horn: growth rings, fine streaks along it, satin, a little glossier toward the tip
			float ring = 0.5 + 0.5 * cos(6.28318 * u * 18.0 + g * 2.0);
			float streak = n3(vec3(UV.x * 48.0, u * 5.0, 0.0));
			col *= (0.8 + 0.3 * streak) * (0.86 + 0.14 * ring);
			rough = 0.5 - 0.2 * u;
			spec = 0.45;
			height = ring * 0.0015 + streak * 0.001;
		} else if (fin == 1) {
			// lacquer: deep gloss over a faint mottle
			col *= 0.9 + 0.14 * g;
			rough = 0.1;
			spec = 0.8;
		} else if (fin == 2) {
			// metal: polished, faintly brushed
			metal = 0.92;
			rough = 0.16 + 0.1 * g2;
			spec = 0.6;
			col *= 0.94 + 0.1 * g;
		} else if (fin == 3) {
			// glitter: flecks that catch the light by their own tilt (by the angle seen from: it twinkles as you
			// walk past, never by itself)
			vec3 cell = floor(lp * 650.0);
			vec3 fn = normalize(vec3(h3(cell + 1.3), h3(cell + 2.7), h3(cell + 4.1)) - 0.5);
			float on = step(0.55, h3(cell + 7.7));
			float sp = on * pow(abs(dot(fn, normalize(VIEW + NORMAL))), 10.0);
			col = mix(col * 0.85, vec3(1.0, 0.95, 1.0), sp * 0.7);
			emit += col * sp * 0.25;
			rough = 0.3;
			spec = 0.7;
		} else if (fin == 4) {
			// cheap moulded plastic: smooth and shiny
			rough = 0.26;
			spec = 0.55;
		} else if (fin == 5) {
			// pearl: a soft sheen, a faint rainbow at the edges
			col = mix(col, col * vec3(0.93, 1.0, 1.1) + vec3(0.06, 0.03, 0.09), fres);
			rough = 0.22;
			spec = 0.65;
		} else if (fin == 6) {
			// tarnished brass: dull, brown-green in patches, bright only where it is rubbed
			float tarn = smoothstep(0.3, 0.75, n3(lp * 28.0) * 0.7 + g2 * 0.3);
			col = mix(col, col * vec3(0.42, 0.48, 0.34), tarn);
			metal = 0.7;
			rough = 0.4 + 0.35 * tarn;
		} else {
			// a gem: glassy, deep, bright facets
			col *= 0.75 + 0.5 * pow(g2, 2.0);
			rough = 0.05;
			spec = 0.9;
			emit += col * 0.12;
		}
		// the glow (haloes): lit from within, the light swelling slowly along the ring (0.14 Hz: never a flash)
		emit += col * UV2.y * (1.0 + 0.12 * sin(TIME * 0.9 + (lp.x + lp.y) * 9.0));
	} else if (mode == 1) {
		col *= 0.93 + 0.09 * g2;
		rough = 0.85;
		spec = 0.25;
	} else {
		rough = 0.55;
		spec = 0.3;
	}
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2)) * 1.3;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	// (every pixel takes its slopes, the flat ones too: taken only where the height was not 0 they were rubbish along
	// the edge of every line, which broke up into dashes)
	if (detail) {
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		float hx = dFdx(height);
		float hy = dFdy(height);
		vec3 r1 = cross(dpy, NORMAL);
		vec3 r2 = cross(NORMAL, dpx);
		float det = dot(dpx, r1);
		vec3 bent = abs(det) * NORMAL - sign(det) * (hx * r1 + hy * r2);
		NORMAL = dot(bent, bent) > 0.0 ? normalize(bent) : NORMAL;
	}
}
"""


# The material for one of this file's buckets: "mx_halo" (the goods), "mx_tag", "mx_ink".
static func material(m: String, low := false) -> ShaderMaterial:
	var key := "%s_%d" % [m, int(low)]
	if not _mats.has(key):
		if not _mats.has("sh"):
			var sh: Shader = load("res://scripts/shader_ahead.gd").of(SHADER)
			_mats["sh"] = sh
		var sm := ShaderMaterial.new()
		sm.shader = _mats["sh"]
		sm.set_shader_parameter("mode", {"mx_halo": 0, "mx_tag": 1, "mx_ink": 2}.get(m, 0))
		sm.set_shader_parameter("detail", not low)
		_mats[key] = sm
	return _mats[key]
