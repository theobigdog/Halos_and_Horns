# The angel school's extras (Ted's Dec 9 notes 22249, 22950, 23595, 23865, 23241), drawn into the same dressing as
# angel_school_inside.gd (whose dress() calls these) and in the same kit buckets:
#   * clock(): the school's timepiece, worthy of it: a white enamel dial with roman numerals, a minute track and a
#     sky-blue middle with a gold sunburst (all painted in the "ax_book" shader on one disc), blued hands, a gilt
#     bezel in a sunburst of rays, gilt wings either side and a little halo with a star floating over it;
#   * harp_seat(): a harpist's stool to match the gilt harp: cabriole legs, a sky-blue velvet cushion piped and
#     buttoned in gold, tassels, a winged halo on each end;
#   * holy_book(): the great book open on the lectern: leather boards with gilt corners and clasps, page blocks
#     curving down into the gutter, gilt edges, headbands, a crimson ribbon shot with gold lying in the crease and
#     hanging over the lectern's lip; the pages are written in an INVENTED book-hand (upright strokes with
#     lozenge ends, hairline joins and curls: no real alphabet, no runes) with illuminated initials of different
#     sizes in gold, blue and red, red rubrics and a vine border with gold bezants (the "ax_book" shader);
#   * halo_star(): one of the chapel's twinkling stars ("ch_star", ChapelDress' own) for the middle of a halo light;
#   * fliers(): little winged clouds and cherubs flying round the upstairs room like the Demon School's burning
#     aeroplanes: every vertex moved in the vertex shader from TIME along a looping path (no script per frame, no
#     particles, no collision), wings flapping, bobbing as they go.
# Buckets: "ax_book", "ax_fly" and "ax_cloud" (the clouds' puffs, soft-edged) are drawn with material() below (classroom.gd material() hands every "ax_*" here);
# the rest are the school's own ("ch_gilt", "ch_gold", "ch_star", "gloss", "cloth"). Places are in building space
# (classroom.gd's numbers; this file does not preload classroom.gd, which preloads the inside, which preloads this).
extends RefCounted

const K = preload("res://scripts/demon_den.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const CD = preload("res://scripts/chapel_dress.gd")

const GOLD := Color("#e8b94a")
const STAR := Color(1.0, 0.92, 0.7)

# what a vertex of an "ax_*" bucket is (its colour's alpha; the shader reads floor(a * 10))
const DIAL := 0.05
const PAGE := 0.15
const EDGE := 0.25
const LEATHER := 0.35
const RIBBON := 0.45
const HEADBAND := 0.55
const CLOUD := 0.65
const SKIN := 0.75
const FEATHER := 0.85
const GLOW := 0.95

# ---------------------------------------------------------------- the clock

# The clock on a wall: `at` is the wall's face at the dial's middle, `n` the way the wall faces. About 0.98 m from
# wingtip to wingtip, from 0.3 under the middle to 0.41 over it; it stands 0.13 off the wall at most.
static func clock(k: Dictionary, at: Vector3, n: Vector3, gold := GOLD) -> void:
	n = n.normalized()
	var side := Vector3.UP.cross(n).normalized()   # (the viewer's right)
	var up := n.cross(side).normalized()
	var L := func(x: float, y: float, z: float) -> Vector3: return at + side * x + up * y + n * z
	var gilt := K._st(k, "ch_gilt")
	var lb := Basis(side, n, side.cross(n))   # (a lathe's axis along n)
	# the drum, let into the wall; its face is the dial (painted by the shader: numerals, track, the sky)
	K._lathe(K._st(k, "gloss"), [[0.2, -0.004], [0.2, 0.03]], at, 16, Color(0.95, 0.94, 0.9), lb)
	var st := K._st(k, "ax_book")
	st.set_uv2(Vector2.ZERO)
	K._flat(st)
	var m := 24
	var o: Vector3 = L.call(0.0, 0.0, 0.03)
	for i in m:
		var a0 := TAU * i / m
		var a1 := TAU * (i + 1) / m
		var p0 := Vector2(sin(a0), cos(a0)) * 0.192
		var p1 := Vector2(sin(a1), cos(a1)) * 0.192
		K._t(st, o, L.call(p0.x, p0.y, 0.03), L.call(p1.x, p1.y, 0.03), Color(1, 1, 1, DIAL), n, Vector2.ZERO, p0, p1)
	# a sunburst of rays behind the bezel, long and short by turns
	for j in 24:
		var a := TAU * j / 24.0
		var d := side * sin(a) + up * cos(a)
		var ln := 0.31 if j % 2 == 0 else 0.255
		var base: Vector3 = L.call(0.0, 0.0, 0.014) + d * 0.19
		var wide := d.cross(n).normalized() * (0.021 if j % 2 == 0 else 0.016)
		K._flat(gilt)   # (two facets with a ridge: its back is to the wall, its foot under the bezel)
		for s: float in [-1.0, 1.0]:
			K._t(gilt, base + wide * s, base + d * (ln - 0.19), base + n * 0.007, gold, n * 0.021 + wide * s * 0.3, Vector2(0, 0.3), Vector2(0, 1), Vector2(0, 0.3))
	K._ring(gilt, L.call(0.0, 0.0, 0.035), side, up, 0.205, 0.02, gold, 20, 4)
	# the hands, blued steel, at ten past ten: the hour's with a little halo near its tip, the minute's long and slim
	var blue := Color(0.08, 0.12, 0.3)
	var gloss := K._st(k, "gloss")
	var c: Vector3 = L.call(0.0, 0.0, 0.0)
	for hand: Array in [[(10.0 + 9.0 / 60.0) / 12.0 * TAU, 0.06, 0.0075, 0.037, true], [9.0 / 60.0 * TAU, 0.148, 0.005, 0.041, false]]:
		var a: float = hand[0]
		var d := side * sin(a) + up * cos(a)
		var pp := d.cross(n).normalized()
		var z: float = hand[3]
		var hl: float = hand[1]
		K._box(gloss, c + n * z + d * (hl * 0.5 - 0.012), Vector3(float(hand[2]), hl + 0.024, 0.0022), blue, Basis(pp, d, n))
		if hand[4]:
			K._ring(gloss, c + n * z + d * (hl + 0.012), pp, d, 0.0135, 0.0024, blue, 8, 3)
			K._point(gloss, c + n * z + d * (hl + 0.025), pp * 0.008, n * 0.0011, c + n * z + d * (hl + 0.045), blue, 4)
		else:
			K._point(gloss, c + n * z + d * hl, pp * 0.0065, n * 0.0011, c + n * z + d * (hl + 0.024), blue, 4)
			K._point(gloss, c + n * z - d * 0.012, pp * 0.009, n * 0.0011, c + n * z - d * 0.045, blue, 4)
	K._blob(gilt, c + n * 0.044, Vector3(0.011, 0.011, 0.005), gold, {"lat": 2, "lon": 6}, Basis(side, n, -up))
	# the wings: a fan of long feathers either side, coverts over their roots
	for s: float in [-1.0, 1.0]:
		var root: Vector3 = L.call(s * 0.2, 0.03, 0.0)
		for f: Array in [[-28.0, 0.17, 0.05, 0.02], [-6.0, 0.23, 0.05, 0.024], [16.0, 0.29, 0.052, 0.028], [36.0, 0.34, 0.052, 0.032], [54.0, 0.3, 0.048, 0.036],
				[-12.0, 0.12, 0.045, 0.046], [14.0, 0.15, 0.045, 0.05], [38.0, 0.16, 0.042, 0.054]]:
			var ang := deg_to_rad(float(f[0]))
			var d := (side * s * cos(ang) + up * sin(ang)).normalized()
			var ln: float = f[1]
			var ctr: Vector3 = root + d * (ln * 0.5 + 0.02) + n * float(f[3])
			K._blob(gilt, ctr, Vector3(float(f[2]) * 0.5, ln * 0.5, 0.004), gold.lightened(0.04 * absf(sin(ang * 3.0))), {"lat": 2, "lon": 4}, Basis(d.cross(n).normalized(), d, n))
	# a little halo over it, a star in it
	var hc: Vector3 = L.call(0.0, 0.35, 0.08)
	K._ring(gilt, hc, side, (n + up * 0.35).normalized(), 0.058, 0.0075, gold, 10, 3)
	CD._starburst(K._st(k, "ch_star"), hc, 0.032, STAR, Basis(n, 0.3))


# ---------------------------------------------------------------- the harp seat

# A harpist's stool at `at` (the floor under its middle), the sitter facing -z turned by `yaw`: 0.52 high to the
# cushion's top, 0.52 x 0.4. Gilt like the harp, a sky-blue velvet cushion.
static func harp_seat(k: Dictionary, at: Vector3, yaw: float, gold := GOLD) -> void:
	var b := Basis(Vector3.UP, yaw)
	var L := func(x: float, y: float, z: float) -> Vector3: return at + b * Vector3(x, y, z)
	var gilt := K._st(k, "ch_gilt")
	# the apron: a gilt frame under the cushion, a moulding along its foot
	K._box(gilt, L.call(0.0, 0.41, 0.0), Vector3(0.48, 0.08, 0.36), gold, b)
	K._box(K._st(k, "ch_gold"), L.call(0.0, 0.376, 0.0), Vector3(0.492, 0.014, 0.372), gold.darkened(0.08), b)
	# cabriole legs: out at the knee, in at the ankle, a pad of a foot
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var pts := [L.call(sx * 0.2, 0.43, sz * 0.14), L.call(sx * 0.238, 0.3, sz * 0.178), L.call(sx * 0.205, 0.14, sz * 0.15), L.call(sx * 0.214, -0.002, sz * 0.16)]
			K._sweep(gilt, pts, [0.024, 0.027, 0.013, 0.021], 5, gold, {"side": b * Vector3(sx, 0, sz).normalized(), "open": true})
	# the cushion, its gold cord along the foot, four buttons
	var cl := K._st(k, "cloth")
	var sky := Color("#9fc6ee")
	K._grp(cl)
	P.sb(cl, L.call(0.0, 0.487, 0.0), Vector3(0.52, 0.076, 0.4), 0.03, sky, b, 2)
	var cord := []
	for e: Array in [[-0.225, -0.198], [0.225, -0.198], [0.256, -0.167], [0.256, 0.167], [0.225, 0.198], [-0.225, 0.198], [-0.256, 0.167], [-0.256, -0.167], [-0.225, -0.198]]:
		cord.append(L.call(e[0], 0.452, e[1]))
	K._sweep(K._st(k, "ch_gold"), cord, cord.map(func(_q: Vector3) -> float: return 0.0065), 3, gold, {"open": true})
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			K._blob(K._st(k, "ch_gold"), L.call(sx * 0.12, 0.524, sz * 0.09), Vector3(0.011, 0.005, 0.011), gold, {"lat": 2, "lon": 4})
			# a tassel at each corner
			var tp: Vector3 = L.call(sx * 0.262, 0.45, sz * 0.204)
			K._sweep(K._st(k, "ch_gold"), [tp, tp + Vector3(0, -0.022, 0), tp + Vector3(0, -0.075, 0)], [0.006, 0.006, 0.014], 3, gold)
	# a winged halo on each end of the apron
	for sx: float in [-1.0, 1.0]:
		var o: Vector3 = L.call(sx * 0.253, 0.41, 0.0)
		var out := b * Vector3(sx, 0, 0)
		var along := b * Vector3.BACK
		K._ring(gilt, o, along, Vector3.UP, 0.026, 0.005, gold, 8, 3)
		for s: float in [-1.0, 1.0]:
			for f: Array in [[0.3, 0.08]]:
				var d := (along * s + Vector3.UP * float(f[0])).normalized()
				K._blob(gilt, o + d * (0.03 + float(f[1]) * 0.5) - out * 0.002, Vector3(0.011, float(f[1]) * 0.5, 0.003), gold, {"lat": 2, "lon": 4}, Basis(d.cross(out).normalized(), d, out))


# ---------------------------------------------------------------- the holy book

const BOOK_W := 0.285   # one page, gutter to fore-edge
const BOOK_D := 0.39    # head to tail
const COVER_TOP := 0.007
const PAGE_S := [0.0, 0.04, 0.1, 0.2, 0.35, 0.55, 0.78, 1.0]   # across a page, gutter to fore-edge...
const PAGE_H := [0.009, 0.0165, 0.0235, 0.028, 0.03, 0.03, 0.0285, 0.0265]   # ...and its height over the book's foot

# The great book lying open: `at` the middle of its underside, read from +z (the head of the page toward -z),
# turned `yaw` about the upright and then tilted `tilt` about its own x (a lectern's slope). The ribbon runs out
# over the tail, across the desk and over a lip `lip` high just past the book (0: it ends lying on the desk).
static func holy_book(k: Dictionary, at: Vector3, yaw := 0.0, tilt := 0.0, gold := GOLD, lip := 0.025) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
	var L := func(x: float, y: float, z: float) -> Vector3: return at + b * Vector3(x, y, z)
	var st := K._st(k, "ax_book")
	var hd := BOOK_D * 0.5
	var up := b * Vector3.UP
	st.set_uv2(Vector2.ZERO)
	# the case: red leather, a little larger than the pages (the squares), ONE piece under both halves as an open
	# book's boards and spine lie (Ted, Dec 10, T13: no slit between the boards under the gutter)
	var leather := Color(0.44, 0.08, 0.11, LEATHER)
	K._box(st, L.call(0.0, (0.001 + COVER_TOP) * 0.5, 0.0), Vector3((BOOK_W + 0.008) * 2.0 + 0.003, COVER_TOP - 0.001, BOOK_D + 0.016), leather, b)
	# the page blocks: the top curving down into the gutter (written on), gilt edges all round
	var vellum := Color(1, 1, 1, PAGE)
	var edge := Color(0.92, 0.74, 0.34, EDGE)
	for pi in 2:
		var s := -1.0 if pi == 0 else 1.0
		st.set_uv2(Vector2(pi, 0))
		K._grp(st)
		for i in PAGE_S.size() - 1:
			var xa: float = s * float(PAGE_S[i]) * BOOK_W
			var xb: float = s * float(PAGE_S[i + 1]) * BOOK_W
			var ya: float = PAGE_H[i]
			var yb: float = PAGE_H[i + 1]
			var ua := BOOK_W - absf(xa) if pi == 0 else absf(xa)
			var ub := BOOK_W - absf(xb) if pi == 0 else absf(xb)
			var a: Vector3 = L.call(xa, ya, -hd)
			var bb: Vector3 = L.call(xb, yb, -hd)
			var c: Vector3 = L.call(xb, yb, hd)
			var d: Vector3 = L.call(xa, ya, hd)
			K._t(st, a, bb, c, vellum, up, Vector2(ua, 0.0), Vector2(ub, 0.0), Vector2(ub, BOOK_D))
			K._t(st, a, c, d, vellum, up, Vector2(ua, 0.0), Vector2(ub, BOOK_D), Vector2(ua, BOOK_D))
		K._flat(st)
		# the head and the tail of the block (UV: along, height)
		for sz: float in [-1.0, 1.0]:
			for i in PAGE_S.size() - 1:
				var xa: float = s * float(PAGE_S[i]) * BOOK_W
				var xb: float = s * float(PAGE_S[i + 1]) * BOOK_W
				var ya: float = PAGE_H[i]
				var yb: float = PAGE_H[i + 1]
				var z := sz * hd
				var out := b * Vector3(0, 0, sz)
				K._t(st, L.call(xa, COVER_TOP, z), L.call(xb, COVER_TOP, z), L.call(xb, yb, z), edge, out, Vector2(xa, 0.0), Vector2(xb, 0.0), Vector2(xb, yb - COVER_TOP))
				K._t(st, L.call(xa, COVER_TOP, z), L.call(xb, yb, z), L.call(xa, ya, z), edge, out, Vector2(xa, 0.0), Vector2(xb, yb - COVER_TOP), Vector2(xa, ya - COVER_TOP))
		# the fore-edge
		var xf := s * BOOK_W
		var yf: float = PAGE_H[PAGE_H.size() - 1]
		var fo := b * Vector3(s, 0, 0)
		K._t(st, L.call(xf, COVER_TOP, -hd), L.call(xf, COVER_TOP, hd), L.call(xf, yf, hd), edge, fo, Vector2(0.0, 0.0), Vector2(BOOK_D, 0.0), Vector2(BOOK_D, yf - COVER_TOP))
		K._t(st, L.call(xf, COVER_TOP, -hd), L.call(xf, yf, hd), L.call(xf, yf, -hd), edge, fo, Vector2(0.0, 0.0), Vector2(BOOK_D, yf - COVER_TOP), Vector2(0.0, yf - COVER_TOP))
	st.set_uv2(Vector2.ZERO)
	# headbands at the head and tail of the gutter, red and gold
	for sz: float in [-1.0, 1.0]:
		var z := sz * (hd + 0.0016)
		K._sweep(st, [L.call(-0.009, 0.0078, z), L.call(0.0, 0.0094, z), L.call(0.009, 0.0078, z)], [0.0034, 0.0036, 0.0034], 4, Color(0.66, 0.1, 0.12, HEADBAND))
	# gilt corners on the boards and a clasp hanging open off each fore-edge
	var gilt := K._st(k, "ch_gilt")
	for s: float in [-1.0, 1.0]:
		var xo := s * (BOOK_W + 0.0095)
		for sz: float in [-1.0, 1.0]:
			K._box(gilt, L.call(xo - s * 0.009, 0.0045, sz * (hd + 0.008 - 0.009)), Vector3(0.022, 0.0074, 0.022), gold, b)
		K._box(gilt, L.call(xo + s * 0.016, 0.0028, 0.0), Vector3(0.036, 0.0036, 0.022), gold, b)
		K._blob(gilt, L.call(xo + s * 0.03, 0.0052, 0.0), Vector3(0.006, 0.0035, 0.006), gold.lightened(0.1), {"lat": 2, "lon": 5}, b)
	# the ribbon: crimson shot with gold, lying in the crease, out over the tail and down over the lip
	var g := b.inverse() * Vector3.DOWN   # (which way is down, in the book's own frame)
	var rib := [Vector3(0.0, 0.0124, -hd + 0.035), Vector3(0.0004, 0.0121, -0.06), Vector3(0.0008, 0.0124, hd - 0.03), Vector3(0.0014, 0.0137, hd + 0.002),
			Vector3(0.0025, 0.0086, hd + 0.0088), Vector3(0.0032, 0.0016, hd + 0.02)]   # (over the headband, off the board)
	if lip > 0.0:
		rib.append_array([Vector3(0.0038, 0.0035, hd + 0.048), Vector3(0.0042, lip + 0.0005, hd + 0.0505), Vector3(0.0046, lip + 0.0042, hd + 0.0595), Vector3(0.005, lip - 0.002, hd + 0.0705)])
		var e: Vector3 = rib[rib.size() - 1]
		rib.append_array([e + g * 0.05 + Vector3(0.002, 0, 0.002), e + g * 0.1 + Vector3(0.006, 0, 0.004), e + g * 0.15 + Vector3(0.012, 0, 0.004)])
	else:
		rib.append(Vector3(0.006, 0.0016, hd + 0.08))
	K._sweep(st, rib.map(func(v: Vector3) -> Vector3: return at + b * v), rib.map(func(_v: Vector3) -> float: return 0.0052), 4, Color(0.6, 0.05, 0.12, RIBBON),
			{"squash": Vector2(1.0, 0.13), "side": b * Vector3.RIGHT})


# ---------------------------------------------------------------- the star in a halo light

# A twinkling star of light (the chapel's own, "ch_star") at `at`, r to the tips of its side rays; with `hang`,
# a fine gilt wire runs from its top up that far over its middle (to the ceiling it hangs from).
static func halo_star(k: Dictionary, at: Vector3, r: float, hang := 0.0, gold := GOLD) -> void:
	var st := K._st(k, "ch_star")
	var bas := Basis(Vector3.UP, 0.4)
	CD._needles(st, at, r, bas)
	for ax: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:   # (ChapelDress._starburst's rays, without the bases they hide in one another)
		var x := bas * ax
		var y := bas * Vector3(ax.z, ax.x, ax.y)
		for sg: float in [-1.0, 1.0]:
			_ray(st, at, y * r * 0.2, x.cross(y) * r * 0.2, at + x * sg * r * (1.0 if ax != Vector3.UP else 1.2), 4)
	for i in 8:
		var d := bas * Vector3(1.0 if i & 4 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 1 else -1.0).normalized()
		var u := d.cross(bas.y).normalized()
		_ray(st, at, u * r * 0.2, d.cross(u) * r * 0.2, at + d * r * 0.56, 3)
	if hang > r * 1.2:
		K._sweep(K._st(k, "ch_gilt"), [at + Vector3.UP * r * 1.1, at + Vector3.UP * hang], [0.0022, 0.0022], 3, gold, {"open": true})


# One of its rays: K._point without the base.
static func _ray(st: SurfaceTool, c: Vector3, ax: Vector3, az: Vector3, tip: Vector3, sides: int) -> void:
	K._flat(st)
	for i in sides:
		var p := c + ax * cos(TAU * i / sides) + az * sin(TAU * i / sides)
		var q := c + ax * cos(TAU * (i + 1) / sides) + az * sin(TAU * (i + 1) / sides)
		K._t(st, p, q, tip, STAR, (p + q) * 0.5 - c, Vector2(0, 0.3), Vector2(0, 0.3), Vector2(0, 1))


# ---------------------------------------------------------------- the fliers

# Their flights, upstairs: [cx, cz, rx, rz, y0, hy, w, phase, wander, w2, s, rot, k, type]. theta = w t + phase; the
# loop is (rx cos theta, rz sin k theta) turned by rot round (cx, cz) (k 2: a figure of eight), a wander of radius
# `wander` on its own slower clock (w2 t + s), the height bobbing round y0. type 0 a winged cloud, 1 a cherub.
# Checked by tools/_ag_as_new_view.gd --check over an hour: clear of the walls, the halo lamps and their stars,
# the clock, the harp, players' heads, and each other.
const PATHS := [
	[1.6, -0.75, 3.2, 3.05, 6.0, 0.03, 0.2, 0.0, 0.15, 0.07, 0.0, 0.0, 1.0, 0.0],
	[1.6, -0.75, 3.2, 3.05, 5.76, 0.02, 0.2, 3.1416, 0.15, 0.08, 2.4, 0.0, 1.0, 1.0],
	[1.55, -0.85, 2.1, 1.1, 5.74, 0.025, -0.24, 2.0, 0.1, 0.09, 1.3, 0.15, 2.0, 0.0],
	[1.55, -0.85, 2.1, 1.1, 5.76, 0.02, -0.24, 3.5708, 0.1, 0.11, 3.7, 0.15, 2.0, 1.0],
]
# (two pairs: a cloud and a cherub half a lap apart round the room, high and low; a cloud and a cherub on the figure
# of eight in the middle a quarter turn apart, so they never meet at its crossing)
const CLOUD_ROOT := Vector3(0.11, 0.05, 0.03)   # a cloud's wing root (x either side)
const CHERUB_ROOT := Vector3(0.032, 0.062, 0.035)
const HEAD := Vector3(0.0, 0.095, -0.012)       # a cherub's head
const HEAD_R := 0.05


static func fliers(k: Dictionary, _look := 0) -> void:
	var st := K._st(k, "ax_fly")
	var sc := K._st(k, "ax_cloud")   # (the puffs: soft-edged, see material())
	var rng := RandomNumberGenerator.new()
	rng.seed = 4141
	for i in PATHS.size():
		var typ: float = PATHS[i][13]
		st.set_uv2(Vector2(i, typ))
		if typ < 0.5:
			sc.set_uv2(Vector2(i, typ))
			_cloud(st, sc, rng, i)
		else:
			_cherub(st, i)


# A little cloud with wings (its own frame: x right, y up, nose toward -z; the shader carries it).
static func _cloud(st: SurfaceTool, sc: SurfaceTool, rng: RandomNumberGenerator, i: int) -> void:
	for p: Array in [[Vector3(0, 0, 0), Vector3(0.15, 0.085, 0.11)], [Vector3(-0.115, -0.018, 0.012), Vector3(0.085, 0.064, 0.078)],
			[Vector3(0.105, -0.012, -0.004), Vector3(0.09, 0.07, 0.084)], [Vector3(0.015, 0.058, 0.01), Vector3(0.08, 0.06, 0.07)]]:
		_puff(sc, i, p[0], p[1], rng.randf() * 9.0)
	st.set_uv2(Vector2(i, 0.0))
	for s: float in [-1.0, 1.0]:
		_wing(st, Vector3(CLOUD_ROOT.x * s, CLOUD_ROOT.y, CLOUD_ROOT.z), s, [[Vector3(1.0, 0.18, -0.08), 0.15, 0.048], [Vector3(0.9, 0.12, 0.38), 0.13, 0.045], [Vector3(0.6, 0.06, 0.8), 0.1, 0.04]])


# One puff of a cloud: a lumpy ellipsoid, 5 rings x 9 (72 triangles), that tells the shader its own middle and
# radii (COLOR.rgb = c * 2 + 0.5, UV = r.xy, UV2.y = r.z) so the shader gives it a round normal: the facets don't
# shade and the triangles stay few. (generate_normals would only give facets back: the classroom runs it.)
static func _puff(st: SurfaceTool, i: int, c: Vector3, r: Vector3, seed: float) -> void:
	var lat := 5
	var lon := 9
	var pts := []
	for a in lat + 1:
		var t := PI * a / lat
		for j in lon:
			var b := TAU * j / lon + 0.4 * a
			var dir := Vector3(cos(b) * sin(t), cos(t), sin(b) * sin(t))
			var kk := 1.0 + 0.03 * (sin(b * 3.0 + seed + t * 2.0) * 0.6 + sin(b * 5.0 - seed * 1.7 + t * 3.0) * 0.4) * sin(t)
			pts.append(c + dir * r * kk)
	var col := Color(c.x * 2.0 + 0.5, c.y * 2.0 + 0.5, c.z * 2.0 + 0.5, CLOUD)
	var uv := Vector2(r.x, r.y)
	st.set_uv2(Vector2(i, r.z))
	K._grp(st)
	for a in lat:
		for j in lon:
			var i00 := a * lon + j
			var i01 := a * lon + (j + 1) % lon
			var i10 := i00 + lon
			var i11 := i01 + lon
			var out: Vector3 = (pts[i00] + pts[i11]) * 0.5 - c
			if a > 0:
				K._t(st, pts[i00], pts[i11], pts[i01], col, out, uv, uv, uv)
			if a < lat - 1:
				K._t(st, pts[i00], pts[i10], pts[i11], col, out, uv, uv, uv)


static func _wing(st: SurfaceTool, root: Vector3, s: float, feathers: Array) -> void:
	var d0: Vector3 = (feathers[0][0] as Vector3) * Vector3(s, 1, 1)
	var d1: Vector3 = (feathers[feathers.size() - 1][0] as Vector3) * Vector3(s, 1, 1)
	var nrm := d0.cross(d1).normalized()
	if nrm.y < 0.0:
		nrm = -nrm
	for j in feathers.size():
		var f: Array = feathers[j]
		var d := ((f[0] as Vector3) * Vector3(s, 1, 1)).normalized()
		var nn := (nrm - d * nrm.dot(d)).normalized()
		var ln: float = f[1]
		var col := Color(1.0, 0.985, 0.95, FEATHER).lerp(Color(0.98, 0.86, 0.55, FEATHER), 0.25 * j)
		K._blob(st, root + d * ln * 0.5 + nn * 0.003 * j, Vector3(float(f[2]) * 0.5, ln * 0.5, 0.004), col, {"lat": 2, "lon": 4}, Basis(d.cross(nn).normalized(), d, nn))


# A cherub: a round head with golden curls (the face and hair are the shader's), a chubby body leaning into its
# flight, little arms and legs, wings at its shoulders, a halo; the first of them blows a little gold trumpet.
static func _cherub(st: SurfaceTool, i: int) -> void:
	var skin := Color(0.98, 0.8, 0.68, SKIN)
	K._blob(st, HEAD, Vector3(0.052, HEAD_R, HEAD_R), skin, {"lat": 5, "lon": 8})
	K._blob(st, Vector3(0.0, 0.0, 0.004), Vector3(0.05, 0.066, 0.045), skin, {"lat": 4, "lon": 7}, Basis(Vector3.RIGHT, -0.35))
	var trumpet := i == 1
	var archer := i == 3   # (Ted, Dec 14: it shoots arrows at demons: a little gilt bow held out in front, the string drawn)
	for s: float in [-1.0, 1.0]:
		var hand := Vector3(s * 0.014, 0.056, -0.1) if trumpet else Vector3(s * 0.085, 0.045, -0.065)
		var elbow := Vector3(s * 0.045, 0.028, -0.055) if trumpet else Vector3(s * 0.07, 0.04, -0.03)
		if archer:
			hand = Vector3(-0.012, 0.05, -0.112) if s < 0.0 else Vector3(0.018, 0.056, -0.05)
			elbow = Vector3(s * 0.05, 0.036, -0.06) if s < 0.0 else Vector3(0.05, 0.05, -0.03)
		K._sweep(st, [Vector3(s * 0.044, 0.036, -0.008), elbow, hand], [0.015, 0.013, 0.011], 4, skin)
		K._blob(st, Vector3(s * 0.024, -0.07, 0.036), Vector3(0.021, 0.042, 0.021), skin, {"lat": 3, "lon": 5}, Basis(Vector3.RIGHT, 0.85))
		_wing(st, Vector3(CHERUB_ROOT.x * s, CHERUB_ROOT.y, CHERUB_ROOT.z), s, [[Vector3(0.7, 0.6, 0.15), 0.12, 0.042], [Vector3(0.85, 0.32, 0.45), 0.1, 0.038], [Vector3(0.6, 0.12, 0.78), 0.08, 0.034]])
	K._ring(st, Vector3(0.0, 0.168, -0.004), Vector3.RIGHT, Vector3.BACK, 0.036, 0.0055, Color(1.0, 0.88, 0.55, GLOW), 10, 3)
	if trumpet:
		K._sweep(st, [Vector3(0.0, 0.077, -0.056), Vector3(0.0, 0.064, -0.115), Vector3(0.0, 0.052, -0.17)], [0.0045, 0.0055, 0.021], 5, Color(0.92, 0.72, 0.3, GLOW))
	if archer:
		var bow := Color(0.92, 0.72, 0.3, GLOW)
		var tips := [Vector3(-0.012, 0.125, -0.092), Vector3(-0.012, -0.025, -0.092)]
		K._sweep(st, [tips[0], Vector3(-0.012, 0.1, -0.118), Vector3(-0.012, 0.05, -0.128), Vector3(-0.012, 0.0, -0.118), tips[1]], [0.0028, 0.0035, 0.004, 0.0035, 0.0028], 4, bow)
		K._sweep(st, [tips[0], Vector3(0.018, 0.056, -0.05), tips[1]], [0.0009, 0.0009, 0.0009], 3, Color(0.95, 0.9, 0.45, GLOW), {"open": true})


# Where a flier is at time t (the shader's path(), for the checks in the scratch tool).
static func path_at(i: int, t: float) -> Vector3:
	var a: Array = PATHS[i]
	var th: float = a[6] * t + a[7]
	var th2: float = a[9] * t + a[10]
	var l := Vector2(a[2] * cos(th), a[3] * sin(a[12] * th))
	var q := l.rotated(a[11])
	q += a[8] * Vector2(cos(th2), sin(th2 * 1.31 + 0.7))
	var y: float = a[4] + a[5] * sin(2.0 * th + a[10]) + 0.03 * sin(t * 1.7 + i * 2.3)
	return Vector3(a[0] + q.x, y, a[1] + q.y)


# ---------------------------------------------------------------- the surfaces of the "ax_*" buckets

static var _mats := {}
static var _code: Shader = null
static var _soft: Shader = null   # ("ax_cloud": the same shader, alpha-blended so a puff's rim fades out)


# still: the fliers drawn where they were built (for fx_warmup's tiny dots in front of the camera).
static func material(name: String, low: bool, still := false) -> Material:
	var key := "%s_%d_%d" % [name, int(low), int(still)]
	if _mats.has(key):
		return _mats[key]
	if _code == null:
		_code = load("res://scripts/shader_ahead.gd").of(shader_code())
	var sm := ShaderMaterial.new()
	sm.shader = _code
	if name == "ax_cloud":
		if _soft == null:
			_soft = load("res://scripts/shader_ahead.gd").of(shader_code().replace("render_mode diffuse_burley;", "render_mode diffuse_burley, depth_prepass_alpha;\n#define SOFT_EDGE"))
		sm.shader = _soft
	sm.set_shader_parameter("detail", not low)
	sm.set_shader_parameter("fly", name == "ax_fly" or name == "ax_cloud")
	sm.set_shader_parameter("still", still)
	_mats[key] = sm
	return sm


static func _v3(v: Vector3) -> String:
	return "vec3(%f, %f, %f)" % [v.x, v.y, v.z]


static func shader_code() -> String:
	var n := PATHS.size()
	var pa := []
	var pb := []
	var pc := []
	var pk := []
	for a: Array in PATHS:
		pa.append("vec4(%f, %f, %f, %f)" % [a[0], a[1], a[2], a[3]])
		pb.append("vec4(%f, %f, %f, %f)" % [a[4], a[5], a[6], a[7]])
		pc.append("vec4(%f, %f, %f, %f)" % [a[8], a[9], a[10], a[11]])
		pk.append("vec2(%f, %f)" % [a[12], a[13]])
	var consts := "const vec4 PA[%d] = {%s};\nconst vec4 PB[%d] = {%s};\nconst vec4 PC[%d] = {%s};\nconst vec2 PK[%d] = {%s};\n" % [
			n, ", ".join(pa), n, ", ".join(pb), n, ", ".join(pc), n, ", ".join(pk)]
	consts += "const vec3 CLOUD_ROOT = %s;\nconst vec3 CHERUB_ROOT = %s;\nconst vec3 HEAD = %s;\nconst float HEAD_R = %f;\n" % [_v3(CLOUD_ROOT), _v3(CHERUB_ROOT), _v3(HEAD), HEAD_R]
	return SHADER.replace("//CONSTS", consts)


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform bool detail = true;
uniform bool fly = false;
uniform bool still = false;
uniform float clock = -1.0;   // (a preview tool sets the time; the game leaves it at -1: TIME)
// In a game each school's watch (angel_school_fliers.gd) flies its own copy: every flier's own clock (it speeds up,
// slows, stops to hover), the wall clock for the wings and the bob, and how far each is turned to face `target` (the
// player's own demon, in the building's space) to shoot at it.
uniform bool own_clock = false;
uniform vec4 fclock = vec4(0.0);
uniform float rclock = 0.0;
uniform vec4 aim = vec4(0.0);
uniform vec3 target = vec3(0.0);
varying vec3 lp;       // where the vertex was built (a flier's own frame, for the fliers)
varying float kind;
varying float pid;
varying vec2 pg;
varying vec3 vcol;
//CONSTS
// ---- integer hashes (never the sin hash)
uint hu(uint h) {
	h ^= h >> 16u; h *= 2246822519u; h ^= h >> 13u; h *= 3266489917u; h ^= h >> 16u;
	return h;
}
float h3i(int a, int b, int c) {
	uint h = hu(uint(a) * 1597334677u ^ hu(uint(b) * 3812015801u ^ uint(c) * 2654435761u));
	return float(h & 16777215u) / 16777216.0;
}
float vn3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	ivec3 q = ivec3(i);
	float a = mix(h3i(q.x, q.y, q.z), h3i(q.x + 1, q.y, q.z), f.x);
	float b = mix(h3i(q.x, q.y + 1, q.z), h3i(q.x + 1, q.y + 1, q.z), f.x);
	float c = mix(h3i(q.x, q.y, q.z + 1), h3i(q.x + 1, q.y, q.z + 1), f.x);
	float d = mix(h3i(q.x, q.y + 1, q.z + 1), h3i(q.x + 1, q.y + 1, q.z + 1), f.x);
	return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}
float sd_seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

float pick(vec4 v, int i) {
	return i == 0 ? v.x : (i == 1 ? v.y : (i == 2 ? v.z : v.w));
}

// ---- the fliers' paths
vec3 path(int i, float t) {
	vec4 A = PA[i];
	vec4 B = PB[i];
	vec4 C = PC[i];
	float th = B.z * t + B.w;
	float th2 = C.y * t + C.z;
	vec2 l = vec2(A.z * cos(th), A.w * sin(PK[i].x * th));
	float cr = cos(C.w);
	float sr = sin(C.w);
	vec2 q = vec2(l.x * cr - l.y * sr, l.x * sr + l.y * cr);
	q += C.x * vec2(cos(th2), sin(th2 * 1.31 + 0.7));
	float y = B.x + B.y * sin(2.0 * th + C.z) + 0.03 * sin(t * 1.7 + float(i) * 2.3);
	return vec3(A.x + q.x, y, A.y + q.y);
}
// where a flier is at t, which way it flies (f), its right (r) and up (u), leaning a little into its turns
void frame(int i, float t, out vec3 p, out vec3 f, out vec3 r, out vec3 u) {
	float e = 0.05;
	vec3 pa = path(i, t - e);
	vec3 pb = path(i, t + e);
	p = path(i, t);
	f = normalize(vec3(pb.x - pa.x, (pb.y - pa.y) * 0.3, pb.z - pa.z));
	vec3 acc = (pa + pb - 2.0 * p) / (e * e);
	r = normalize(cross(f, vec3(0.0, 1.0, 0.0)));
	u = cross(r, f);
	float b = clamp(dot(acc, r) * (0.12 + 0.25 * PK[i].y), -0.45, 0.45) + 0.05 * sin(t * 1.3 + float(i));
	vec3 r2 = r * cos(b) - u * sin(b);
	u = u * cos(b) + r * sin(b);
	r = r2;
}

void vertex() {
	lp = VERTEX;
	kind = floor(COLOR.a * 10.0 + 0.02);
	pid = UV2.x;
	pg = UV;
	vcol = COLOR.rgb;
	if (fly && !still) {
		int i = int(UV2.x + 0.5);
		float t = own_clock ? pick(fclock, i) : (clock >= 0.0 ? clock : TIME);
		float wt = own_clock ? rclock : t;   // (the wings keep beating while it hovers)
		vec3 v = VERTEX;
		vec3 nn = NORMAL;
		if (kind > 5.5 && kind < 6.5) {
			// a cloud's puff: a round normal from its own middle and radii (COLOR.rgb, UV, UV2.y), eased toward
			// the normal of the whole cloud as one soft ellipsoid, so no facet shades
			vec3 c = (COLOR.rgb - 0.5) * 0.5;
			vec3 rr = max(vec3(UV, UV2.y), vec3(0.01));
			vec3 bn = normalize((v - c) / (rr * rr));
			vec3 cn = normalize(v * vec3(4.0, 10.0, 7.0));
			nn = normalize(mix(bn, cn, 0.3));
		}
		if (kind > 7.5 && kind < 8.5) {
			// a feather: the wing beats about its root, along the body
			float sd = v.x < 0.0 ? -1.0 : 1.0;
			bool cherub = UV2.y > 0.5;
			vec3 root = cherub ? CHERUB_ROOT : CLOUD_ROOT;
			float rate = cherub ? 7.5 : 3.4;
			float a = sd * ((cherub ? 0.1 : 0.05) + (cherub ? 0.6 : 0.45) * sin(wt * rate + float(i) * 1.9));
			vec2 o = vec2(root.x * sd, root.y);
			vec2 w = v.xy - o;
			v.xy = o + vec2(w.x * cos(a) - w.y * sin(a), w.x * sin(a) + w.y * cos(a));
			nn.xy = vec2(nn.x * cos(a) - nn.y * sin(a), nn.x * sin(a) + nn.y * cos(a));
		}
		vec3 p; vec3 f; vec3 r; vec3 u;
		frame(i, t, p, f, r, u);
		float ai = own_clock ? pick(aim, i) : 0.0;
		if (ai > 0.001) {
			// turned to face the demon (level-ish: never steeper than about 35 degrees), bobbing as it hovers
			vec3 to = target - p;
			float hl = length(to.xz) + 0.0001;
			vec3 ft = normalize(vec3(to.x, clamp(to.y, -0.7 * hl, 0.7 * hl), to.z));
			if (dot(ft, f) < -0.8) { ft = normalize(ft + r * 0.4); }
			f = normalize(mix(f, ft, ai));
			r = normalize(cross(f, vec3(0.0, 1.0, 0.0)));
			u = cross(r, f);
			p.y += 0.018 * sin(wt * 2.6 + float(i)) * ai;
		}
		VERTEX = p + r * v.x + u * v.y - f * v.z;
		NORMAL = normalize(r * nn.x + u * nn.y - f * nn.z);
	}
}

// ---- the clock's dial: roman numerals (I = 1, V = 2, X = 3, read left to right), set round the ring
const int NUMS[12] = {311, 1, 11, 111, 1111, 2, 21, 211, 2111, 13, 3, 31};
float numeral(vec2 p, float th, float fw) {
	float hh = floor(th / (TAU / 12.0) + 0.5);
	float a = hh * TAU / 12.0;
	vec2 dv = vec2(sin(a), cos(a));
	vec2 rv = vec2(cos(a), -sin(a));
	float H = 0.029;
	vec2 q = vec2(dot(p, rv), dot(p, dv) - 0.1425) / H;
	if (abs(q.y) > 0.8) { return 0.0; }
	int c = NUMS[int(mod(hh, 12.0))];
	int g[4] = {0, 0, 0, 0};
	int n = 0;
	for (int i = 0; i < 4; i++) {
		if (c > 0) { g[i] = c % 10; c = c / 10; n++; }
	}
	float total = 0.1 * float(n - 1);
	for (int i = 0; i < 4; i++) {
		if (i < n) { total += g[i] == 1 ? 0.24 : 0.66; }
	}
	float x = -total * 0.5;
	float d = 9.0;
	for (int i = 3; i >= 0; i--) {
		if (i >= n) { continue; }
		float w = g[i] == 1 ? 0.24 : 0.66;
		vec2 u = vec2(q.x - (x + w * 0.5), q.y);
		if (g[i] == 1) {
			d = min(d, max(abs(u.x) - 0.075, abs(u.y) - 0.5));
		} else if (g[i] == 2) {
			d = min(d, sd_seg(u, vec2(-0.27, 0.5), vec2(0.0, -0.5)) - 0.07);
			d = min(d, sd_seg(u, vec2(0.27, 0.5), vec2(0.0, -0.5)) - 0.028);
		} else {
			d = min(d, sd_seg(u, vec2(-0.27, 0.5), vec2(0.27, -0.5)) - 0.07);
			d = min(d, sd_seg(u, vec2(0.27, 0.5), vec2(-0.27, -0.5)) - 0.028);
		}
		x += w + 0.1;
	}
	d = min(d, max(abs(q.x) - total * 0.5 - 0.07, abs(abs(q.y) - 0.5) - 0.032));   // (the serifs, one hairline along each end)
	float aa = fw / H * 1.2;
	return 1.0 - smoothstep(-aa, aa, d);
}

// ---- the book's hand: an INVENTED script (Ted: gothic, holy). Upright strokes with lozenge ends, one to three to a
// letter, joined by a hairline over the top or along the foot; some letters carry a curled ascender or
// descender, a dot or a hairline bar. g: x 0..1 across the letter, y 0 on the baseline, 1 at the x-height.
float glyph(vec2 g, float h) {
	float n = 1.0 + floor(h * 2.999);
	float span = n > 1.0 ? 0.6 : 0.0;
	float x0 = n > 1.0 ? 0.14 : 0.44;
	float d = 9.0;
	for (int s = 0; s < 3; s++) {
		if (float(s) >= n) { break; }
		float sx = x0 + (n > 1.0 ? span * float(s) / (n - 1.0) : 0.0);
		vec2 q = g - vec2(sx, 0.5);
		d = min(d, max(abs(q.x) - 0.1, abs(q.y + 0.3 * q.x) - 0.47));
	}
	float h2 = fract(h * 7.31);
	float h3 = fract(h * 13.71);
	float h4 = fract(h * 29.3);
	float xe = x0 + span;
	if (n > 1.0) {
		if (h2 < 0.5) { d = min(d, sd_seg(g, vec2(x0, 0.9), vec2(xe, 0.74)) - 0.04); }
		else { d = min(d, sd_seg(g, vec2(x0, 0.08), vec2(xe, 0.26)) - 0.04); }
	}
	if (h3 < 0.2) {
		d = min(d, max(abs(g.x - x0) - 0.09, abs(g.y - 1.12) - 0.55));
		vec2 c = g - vec2(x0 + 0.2, 1.6);
		d = min(d, max(abs(length(c) - 0.2) - 0.04, -c.y));
	} else if (h3 > 0.84) {
		d = min(d, max(abs(g.x - xe) - 0.09, abs(g.y + 0.25) - 0.5));
		vec2 c = g - vec2(xe - 0.2, -0.7);
		d = min(d, max(abs(length(c) - 0.2) - 0.04, c.y));
	}
	if (h4 < 0.14) { d = min(d, length(g - vec2(x0 + span * 0.5, 1.35)) - 0.11); }
	else if (h4 > 0.88) { d = min(d, sd_seg(g, vec2(x0 - 0.12, 0.48), vec2(xe + 0.12, 0.6)) - 0.035); }
	return d;
}

// An invented capital for the initials, in a -1..1 box (y up): a broad stem with a flag at its head and a curl at
// its foot, an open bowl beside it (or two, interlaced), a lozenge in the bowl.
float capital(vec2 p, float s) {
	float d = max(abs(p.x + 0.42) - 0.13, abs(p.y) - 0.68);
	d = min(d, sd_seg(p, vec2(-0.62, 0.68), vec2(-0.2, 0.84)) - 0.06);
	vec2 c = p - vec2(0.14, 0.06);
	float bowl = abs(length(c * vec2(1.0, 0.92)) - 0.44) - 0.1;
	vec2 gap = normalize(s < 0.5 ? vec2(0.75, 0.66) : vec2(0.75, -0.66));
	bowl = max(bowl, dot(normalize(c + vec2(0.0001)), gap) - 0.8);
	d = min(d, bowl);
	if (s > 0.66) {
		vec2 c2 = p - vec2(0.3, -0.38);
		d = min(d, max(abs(length(c2) - 0.26) - 0.07, -dot(normalize(c2 + vec2(0.0001)), vec2(-0.7, 0.7)) - 0.3));
	}
	vec2 f = p - vec2(-0.12, -0.68);
	d = min(d, max(abs(length(f) - 0.3) - 0.06, f.y));
	vec2 lz = abs(c);
	d = min(d, lz.x + lz.y - 0.13);
	return d;
}

const float PW = 0.285;
const float TOP = 0.032;
const float PITCH = 0.0086;
const float XH = 0.0035;
const float CELL = 0.0036;
const int LINES = 35;
// the initials: x = page * 2 + column, y = first line, z = lines tall, w = style (0 gold on a quartered blue and rose
// panel, 1 red with blue penwork, 2 blue with red penwork, 3 gold on blue)
const ivec4 INITS[9] = {ivec4(0, 0, 6, 0), ivec4(0, 15, 3, 2), ivec4(0, 27, 2, 1), ivec4(2, 0, 2, 1), ivec4(2, 10, 3, 3), ivec4(2, 24, 2, 2),
		ivec4(3, 4, 4, 0), ivec4(3, 19, 2, 1), ivec4(3, 30, 2, 3)};

// A line of the hand: ink 0..1 at uv (metres) on a line whose baseline is `base`, from xs to xe.
float text_ink(vec2 uv, int line, int cid, float base, float xs, float xe, float fwm) {
	float lx = (uv.x - xs) / CELL;
	if (lx < 0.0 || uv.x > xe) { return 0.0; }
	vec2 g = vec2(fract(lx) * 1.22 - 0.11, (base - uv.y) / XH);
	if (g.y < -1.1 || g.y > 2.0) { return 0.0; }
	int cx = int(floor(lx));
	float sp = h3i(cx, line, cid * 31 + 5);
	float prev = h3i(cx - 1, line, cid * 31 + 5);
	if (cx > 0 && sp < 0.16 && prev >= 0.16) { return 0.0; }
	float d = glyph(g, h3i(cx, line, cid * 31 + 11));
	float sharp = 1.0 - smoothstep(-fwm, fwm, d);
	float avg = 0.4 * step(0.0, g.y) * step(g.y, 1.0);
	return mix(sharp, avg, smoothstep(0.3, 0.8, fwm));
}

void fragment() {
	vec3 col = vcol;
	float rough = 0.6;
	float metal = 0.0;
	float spec = 0.4;
	vec3 back = vec3(0.0);
	vec3 em = vec3(0.0);
	float ek = 0.0;
	float alb = 1.0;
	float alpha = 1.0;
	vec3 gold = vec3(0.94, 0.75, 0.33);
	int kd = int(kind + 0.5);
	if (kd == 0) {
		// the clock's dial: white enamel, a sky-blue middle with a gold sunburst and halo, the numerals and the
		// minute track, rings of gilt
		vec2 p = pg;
		float r = length(p);
		float fw = max(fwidth(r), 1e-5);
		float th = atan(p.x, p.y);
		vec3 ink = vec3(0.07, 0.09, 0.22);
		col = vec3(0.97, 0.955, 0.92);
		rough = 0.16;
		spec = 0.6;
		float g = 0.0;
		float inner = 1.0 - smoothstep(0.104 - fw, 0.104 + fw, r);
		vec3 sky = mix(vec3(0.7, 0.85, 0.98), vec3(0.3, 0.52, 0.86), smoothstep(0.0, 0.105, r));
		col = mix(col, sky, inner);
		float sec = th / TAU * 16.0;
		float idx = floor(sec + 0.5);
		float m = abs(sec - idx);
		float len = mod(idx, 2.0) < 0.5 ? 0.095 : 0.072;
		float tt = clamp((r - 0.02) / (len - 0.02), 0.0, 1.0);
		float rw = 0.2 * (1.0 - tt);
		g = max(g, (1.0 - smoothstep(rw - 0.025, rw, m)) * step(0.02, r) * step(r, len) * inner);
		g = max(g, 1.0 - smoothstep(0.0025, 0.0025 + fw, abs(r - 0.03)));
		g = max(g, 1.0 - smoothstep(0.003, 0.003 + fw, abs(r - 0.1075)));
		g = max(g, 1.0 - smoothstep(0.0008, 0.0008 + fw, abs(r - 0.1655)));
		g = max(g, 1.0 - smoothstep(0.0008, 0.0008 + fw, abs(r - 0.1815)));
		float mt = th / TAU * 60.0;
		float mi = floor(mt + 0.5);
		float arc = abs(mt - mi) * TAU / 60.0 * r;
		float band = step(0.167, r) * step(r, 0.18);
		float five = step(mod(mi + 0.25, 5.0), 0.5);
		col = mix(col, ink, (1.0 - smoothstep(0.0005, 0.0005 + fw, arc)) * band * (1.0 - five));
		g = max(g, (1.0 - smoothstep(1.0, 1.0 + fw * 400.0, arc / 0.0026 + abs(r - 0.1735) / 0.0058)) * five);
		if (detail) { col = mix(col, ink, numeral(p, th, fw)); }
		col = mix(col, gold, g);
		metal = 0.75 * g;
		rough = mix(0.16, 0.1, g);
		em = gold;
		ek = 0.18 * g;
	} else if (kd == 1) {
		// a page of the holy book (pg: metres from its top left as the reader sees it; pid: 0 left, 1 right)
		vec2 uv = pg;
		int pi = int(pid + 0.5);
		float fwm = max(max(fwidth(uv.y), fwidth(uv.x)) / XH, 0.02);
		float fwu = fwm * XH;
		vec3 vellum = vec3(0.955, 0.925, 0.84);
		if (detail) { vellum *= 0.965 + 0.05 * vn3(vec3(uv * 90.0, pid * 3.0)) + 0.02 * vn3(vec3(uv * 420.0, 1.0)); }
		float gut = pi == 0 ? PW - uv.x : uv.x;
		col = vellum * (0.8 + 0.2 * smoothstep(0.0, 0.035, gut));
		rough = 0.85;
		spec = 0.25;
		vec3 inkc = vec3(0.09, 0.065, 0.05);
		vec3 red = vec3(0.74, 0.13, 0.08);
		vec3 blue = vec3(0.13, 0.27, 0.68);
		vec3 rose = vec3(0.8, 0.36, 0.45);
		float gl = 0.0;
		float x0 = 0.044;
		float x1 = 0.262;
		int ci = 0;
		if (pi == 1) {
			if (uv.x < 0.135) { x0 = 0.024; x1 = 0.128; } else { x0 = 0.142; x1 = 0.246; ci = 1; }
		}
		int cid = pi * 2 + ci;
		float ly = (uv.y - TOP) / PITCH;
		int li = int(floor(ly));
		float xs = x0;
		bool rubric = false;
		bool short_line = li == LINES - 1;
		bool in_initial = false;
		for (int j = 0; j < 9; j++) {
			ivec4 it = INITS[j];
			if (it.x != cid) { continue; }
			if (li == it.y - 1) { rubric = true; }
			if (li == it.y - 2) { short_line = true; }
			float top = TOP + (float(it.y) + 0.75) * PITCH - XH * 1.2;
			float bot = TOP + (float(it.y + it.z - 1) + 0.75) * PITCH;
			float side = bot - top;
			if (li >= it.y && li < it.y + it.z) { xs = x0 + side + 0.0035; }
			vec2 b = (uv - vec2(x0 + side * 0.5, (top + bot) * 0.5)) / (side * 0.5);
			b.y = -b.y;
			float fb = fwu / (side * 0.5);
			if (abs(b.x) < 1.0 && abs(b.y) < 1.0) {
				in_initial = true;
				float s = h3i(j, cid, 3);
				if (it.w == 0 || it.w == 3) {
					vec3 bg = it.w == 0 ? (b.x * b.y > 0.0 ? blue : rose) : blue;
					col = bg;
					if (detail) {   // white penwork: rings and dots on the ground
						vec2 cc = fract(b * 3.0) - 0.5;
						col = mix(col, vec3(0.96), 0.85 * (1.0 - smoothstep(0.0, fb * 3.0, abs(length(cc) - 0.3) - 0.025)));
					}
					float d = capital(b * 1.18, s);
					float lt = 1.0 - smoothstep(-fb, fb, d);
					col = mix(col, inkc, 1.0 - smoothstep(0.0, fb * 1.5, abs(d) - 0.035));
					col = mix(col, gold, lt);
					gl = max(gl, lt);
					float fr = 1.0 - smoothstep(0.86 - fb, 0.86, max(abs(b.x), abs(b.y)));
					col = mix(gold, col, fr);
					gl = max(gl, 1.0 - fr);
					col = mix(col, inkc, 1.0 - smoothstep(0.0, fb * 1.5, abs(max(abs(b.x), abs(b.y)) - 0.86) - 0.012));
				} else {
					float d = capital(b, s);
					vec3 lc = it.w == 1 ? red : blue;
					vec3 pen = it.w == 1 ? blue : red;
					col = mix(col, pen, 1.0 - smoothstep(0.0, fb * 1.5, abs(d - 0.16) - 0.022));
					col = mix(col, lc, 1.0 - smoothstep(-fb, fb, d));
				}
			} else if ((it.w == 1 || it.w == 2) && uv.x < x0 - 0.0015 && uv.x > x0 - 0.012) {
				// the penwork trailing down the margin from a small initial
				float yb = (uv.y - top) / side;
				if (yb > 0.0 && yb < 2.6) {
					float wx = x0 - 0.0045 - 0.0018 * sin(yb * 9.0);
					float ln = 1.0 - smoothstep(0.00025, 0.00025 + fwu, abs(uv.x - wx));
					col = mix(col, it.w == 1 ? blue : red, ln * (1.0 - smoothstep(2.0, 2.6, yb)));
				}
			}
		}
		if (!in_initial) {
			float xe = x1;
			if (short_line) { xe = x0 + (x1 - x0) * (0.3 + 0.55 * h3i(li, cid, 9)); }
			xe = xs + floor((xe - xs) / CELL) * CELL;
			float ink = 0.0;
			if (li >= 0 && li < LINES) {
				ink = text_ink(uv, li, cid, TOP + (float(li) + 0.75) * PITCH, xs, xe, fwm);
			}
			// the running head, in red over the text
			float mid = (x0 + (pi == 1 ? 0.246 : x1)) * 0.5;
			if (pi == 1) { mid = 0.135; }
			float hd = text_ink(uv, 90 + pi, 7, TOP - 0.0085, mid - 0.032, mid + 0.032, fwm);
			col = mix(col, rubric ? red : inkc, ink * (detail ? 1.0 : 0.6));
			col = mix(col, red, hd);
		}
		// the vine down the left page's outer margin, gold bezants and leaves on it
		if (pi == 0 && uv.x < 0.038 && uv.y > TOP && uv.y < TOP + float(LINES) * PITCH) {
			float vx = 0.022 + 0.0055 * sin(uv.y * 70.0);
			col = mix(col, vec3(0.2, 0.42, 0.34), 1.0 - smoothstep(0.0004, 0.0004 + fwu, abs(uv.x - vx)));
			float kk = floor(uv.y / 0.016);
			float yk = (kk + 0.5) * 0.016;
			float sd = mod(kk, 2.0) < 0.5 ? 1.0 : -1.0;
			vec2 c = uv - vec2(0.022 + 0.0055 * sin(yk * 70.0) + sd * 0.0072, yk);
			if (mod(kk, 3.0) < 0.5) {
				float d = length(c) - 0.0022;
				col = mix(col, inkc, 1.0 - smoothstep(0.0, fwu, abs(d) - 0.0002));
				float gb = 1.0 - smoothstep(-fwu, fwu, d);
				col = mix(col, gold, gb);
				gl = max(gl, gb);
			} else {
				vec2 q = vec2(c.x * 0.8 + c.y * 0.6 * sd, c.y * 0.8 - c.x * 0.6 * sd);
				float d = length(q / vec2(0.0018, 0.0042)) - 1.0;
				col = mix(col, mod(kk, 3.0) < 1.5 ? red : blue, 1.0 - smoothstep(-0.1, 0.1 + fwu * 300.0, d));
			}
		}
		metal = 0.8 * gl;
		rough = mix(rough, 0.25, gl);
		spec = mix(spec, 0.6, gl);
		em = gold;
		ek = 0.15 * gl;
	} else if (kd == 2) {
		// the gilt edges of the leaves: fine lines of the pages under the gold
		float lines = 0.5 + 0.5 * sin(pg.y * TAU / 0.0006);
		float fade = 1.0 - smoothstep(0.0002, 0.0006, fwidth(pg.y));
		col = vec3(0.92, 0.74, 0.34) * (0.9 + 0.12 * lines * fade);
		metal = 0.8;
		rough = 0.3;
		spec = 0.6;
		em = col;
		ek = 0.12;
	} else if (kd == 3) {
		// the boards' leather: pebbled, a little sheen
		col = vcol * (0.86 + 0.22 * vn3(lp * 260.0));
		rough = 0.55;
		spec = 0.35;
	} else if (kd == 4) {
		// the ribbon: crimson silk, gold threads along both edges and the middle
		float across = abs(fract(pg.x * 2.0) - 0.5) * 2.0;
		float th = max(1.0 - smoothstep(0.05, 0.1, abs(across - 0.7)), 1.0 - smoothstep(0.05, 0.1, across));
		col = mix(vcol, gold, th);
		metal = 0.7 * th;
		rough = 0.35;
		spec = 0.55;
		em = gold;
		ek = 0.12 * th;
	} else if (kd == 5) {
		float st = step(0.5, fract(pg.y * 7.0));
		col = mix(vcol, gold, st);
		metal = 0.6 * st;
		rough = 0.45;
	} else if (kd == 6) {
		// a cloud: soft and bright. Its normals are round (each puff's own, eased toward the whole cloud's in
		// vertex()), the light wraps (a share of it is its own glow, brighter on top), the edges are lit through
		// like a silver lining, a little noise in them; cool blue underneath.
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float top = 0.5 + 0.5 * wn.y;
		float n = vn3(lp * 22.0 + pid * 3.7) * 0.65 + vn3(lp * 60.0 + 9.0) * 0.35;
		// the rim fades out softly (the "ax_cloud" variant is alpha-blended), its width breathing with a little
		// noise fixed to the cloud: no straight polygon edge to see
		float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float bill = vn3(lp * 18.0 + pid * 5.1);
		alpha = smoothstep(0.0, 0.5 + 0.2 * bill, ndv);
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0) * (0.55 + 0.45 * n);
		col = mix(vec3(0.78, 0.84, 0.95), vec3(1.0), clamp(0.3 + 0.55 * top + 0.15 * n, 0.0, 1.0));
		alb = 0.72;
		rough = 1.0;
		spec = 0.0;
		back = vec3(0.35);
		em = col;
		ek = 0.1 + 0.14 * top + 0.32 * rim;
	} else if (kd == 7) {
		// a cherub's skin; its head: golden curls over the top and back, eyes shut in happy arcs, rosy cheeks, a smile
		vec3 e = lp - HEAD;
		rough = 0.6;
		back = vec3(0.12, 0.05, 0.04);
		if (length(e) < HEAD_R * 1.3 && lp.y > 0.052) {
			vec3 d = normalize(e);
			float hair = smoothstep(0.12, 0.3, d.y + d.z * 0.6);
			float curl = abs(fract(vn3(lp * 150.0) * 3.0) - 0.5);
			vec3 hc = mix(vec3(0.97, 0.8, 0.4), vec3(0.76, 0.52, 0.18), smoothstep(0.08, 0.42, curl));
			if (detail && d.z < -0.2) {
				vec2 f = vec2(d.x, d.y);
				float eye = 9.0;
				for (int s = 0; s < 2; s++) {
					vec2 q = f - vec2(s == 0 ? -0.33 : 0.33, 0.02);
					eye = min(eye, max(abs(length(q) - 0.11) - 0.022, -q.y));
				}
				float cheek = min(length(f - vec2(-0.45, -0.15)), length(f - vec2(0.45, -0.15)));
				col = mix(col, vec3(0.98, 0.58, 0.58), 0.45 * (1.0 - smoothstep(0.04, 0.17, cheek)));
				vec2 mq = f - vec2(0.0, -0.1);
				float mouth = max(abs(length(mq) - 0.11) - 0.02, mq.y + 0.03);
				col = mix(col, vec3(0.72, 0.28, 0.3), 1.0 - smoothstep(0.0, 0.02, mouth));
				col = mix(col, vec3(0.3, 0.17, 0.12), 1.0 - smoothstep(0.0, 0.02, eye));
			}
			col = mix(col, hc, hair);
		} else if (length(lp.xz) < 0.07 && lp.y < 0.06 && lp.y > -0.08) {
			// a white wrap round its middle and a sash over the shoulder, edged in gold
			float sash = abs(lp.y - 0.01 + lp.x * 0.75) - 0.014;
			float wrap = max(lp.y + 0.03, -lp.y - 0.072);
			float cl = min(sash, wrap);
			col = mix(col, vec3(0.98, 0.97, 0.94), 1.0 - smoothstep(-0.001, 0.0, cl));
			col = mix(col, gold, 1.0 - smoothstep(0.0, 0.002, abs(cl + 0.001) - 0.0012));
		}
	} else if (kd == 8) {
		// a feather: white going to pale gold, the light through it
		col = vcol * (0.93 + 0.08 * vn3(lp * 320.0));
		rough = 0.75;
		back = vec3(0.35);
		em = col;
		ek = 0.05;
	} else {
		// gold that glows: a halo (blue over 0.5), a trumpet (dimmer)
		col = vcol;
		metal = 0.6;
		rough = 0.25;
		spec = 0.7;
		em = vcol;
		ek = vcol.b > 0.5 ? 1.5 : 0.18;
	}
	ALBEDO = pow(clamp(col, vec3(0.0), vec3(1.0)), vec3(2.2)) * alb;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = spec;
	BACKLIGHT = back;
	EMISSION = pow(max(em, vec3(0.0)), vec3(2.2)) * ek;
#ifdef SOFT_EDGE
	ALPHA = alpha;
#endif
}
"""
