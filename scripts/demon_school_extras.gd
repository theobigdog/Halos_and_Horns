# The demon school's extras (Ted's Dec 9 notes 16743, 17013, 17606), drawn into the same dressing as
# demon_school_room.gd (its dress() calls ours):
#   * burning paper aeroplanes that fly round the upstairs room on their own: every vertex is moved in the vertex
#     shader from TIME along a looping path (no script per frame, no particles, no collision: the dressing has none);
#     a licking flame on each tail, sparks shed behind it and a thin trail of smoke;
#   * a chalk outline of a fallen angel on the ground floor's floor at the back, by the front door, defaced (horns,
#     X eyes, a moustache, a tail, a pitchfork, the halo scribbled out, "HA HA"): flat strips a few mm over the
#     boards, nothing to bump into, so it stays a walkway;
#   * a plaster angel bust on a pedestal, upstairs in the front-left corner beyond the stairwell (a dead end, out of
#     every path): horns glued on, a marker moustache, monobrow and goatee, the nose chipped, a wing snapped off (it
#     lies on the floor), a crack down the cheek, the halo slipped over a horn and a candle burning on its head.
# Buckets named "xs_*" are drawn with material() below (demon_school.gd part() hands them here); the rest are the
# school's own PARTS buckets. Places are in building space (demon_school_plan.gd).
extends RefCounted

const P = preload("res://scripts/demon_school_plan.gd")
const K = preload("res://scripts/demon_school_kit.gd")

# ---------------------------------------------------------------- where things are

const BUST := Vector3(-5.15, P.F2, 4.15)                    # the pedestal's foot (upstairs, front-left pocket)
const BUST_YAW := 2.25                                       # facing the room's middle
const OUTLINE := Vector3(-0.6, P.FLOOR, 3.0)                 # the figure's middle (ground floor, by the front door)
const OUTLINE_YAW := 0.2                                     # (its head points to -x, turned a little)
const CHALK_Y := 0.003                                       # the outline over the boards...
const DEFACE_Y := 0.006                                      # ...and the scribbles over it

# The aeroplanes' flights: [cx, cz, rx, rz, y0, hy, w, phase, wander, w2, s, rot, k]. theta = w t + phase; the
# loop is (rx cos theta, rz sin k theta) turned by rot round (cx, cz) (k 2: a figure of eight), plus a wander of
# radius `wander` on its own slower clock (w2 t + s), so no lap is quite the last; the height bobs round y0.
# Checked by tools/_ag_school_new_view.gd --check: clear of the walls, the lamps' chains and globes, the tie
# beams, the floating chair and the practice angel over an hour of flight.
const PATHS := [
	[0.3, 0.0, 4.25, 3.35, 5.47, 0.03, 0.46, 0.0, 0.45, 0.11, 0.0, 0.0, 1.0],
	[0.45, 0.05, 3.3, 2.55, 6.22, 0.03, -0.58, 2.1, 0.22, 0.13, 1.7, 0.08, 1.0],
	[0.55, 0.05, 2.7, 1.05, 5.72, 0.03, 0.42, 1.0, 0.15, 0.17, 3.1, 0.68, 2.0],
	[3.95, -2.35, 1.05, 1.5, 5.97, 0.03, -0.85, 0.7, 0.2, 0.19, 4.2, 0.0, 1.0],
	[-2.75, -2.75, 1.25, 1.05, 5.97, 0.03, 0.9, 3.3, 0.15, 0.23, 0.5, 0.0, 1.0],
	[-2.75, 2.65, 1.3, 1.0, 5.97, 0.03, -0.8, 5.0, 0.15, 0.21, 2.3, 0.0, 1.0],
]
const PAPERS := [Color(0.96, 0.95, 0.9), Color(0.95, 0.9, 0.62), Color(0.97, 0.82, 0.86), Color(0.86, 0.92, 0.96), Color(0.95, 0.95, 0.92), Color(0.93, 0.88, 0.78)]
const EMBERS := 6           # sparks shed by each aeroplane
const SMOKE := 8           # segments in its smoke trail

const PLASTER := Color(0.78, 0.76, 0.7)
const WOOD := Color(0.3, 0.19, 0.12)
const RED_PAINT := Color(0.72, 0.08, 0.05)
const MARKER := Color(0.06, 0.06, 0.07)
const CHALK := Color(0.93, 0.94, 0.92)
const CHALK_PINK := Color(1.0, 0.5, 0.66)
const CHALK_RED := Color(0.95, 0.32, 0.25)
const CHALK_YELLOW := Color(1.0, 0.9, 0.4)


# ---------------------------------------------------------------- what you bump into (the bust's pedestal only)

static func build(b, _look: int, _HB) -> void:
	b.cbox(BUST + Vector3(0, 0.75, 0), Vector3(0.42, 1.5, 0.42), Basis(Vector3.UP, BUST_YAW))


# ---------------------------------------------------------------- the dressing

static func dress(k: Dictionary, look: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9917 + look
	_aeroplanes(K.s(k, "xs_planes"), K.s(k, "xs_smoke"))
	_outline(K.s(k, "xs_chalk"), rng)
	_bust(k, rng)
	_runes(K.s(k, "xs_rune"))


# ---- the burning runes (Ted, Dec 14: "maybe a burning rune or two"): one burnt into the back wall upstairs over the
# pitchfork rack, one into the floorboards downstairs in front of the cauldron. Each is a card a few millimetres off
# its surface; UV2 is the card's own 0..1 (the shader's creeping warmth), UV its square in notes.png.
const RUNE_PICTURE := "res://assets/textures/demon_school/notes.png"
const RUNE_RECTS := [Rect2(1552, 1104, 224, 224), Rect2(1808, 1104, 224, 224)]
const RUNE_WALL := Vector3(-0.2, P.F2 + 2.3, -P.IZ + 0.017)    # its middle (clear of the plaster, as the posters); 0.62 m across
const RUNE_FLOOR := Vector3(4.55, P.FLOOR + 0.004, -2.75)      # 0.8 m across, read from the room
const RUNE_FLOOR_YAW := 0.35


static func _runes(st: SurfaceTool) -> void:
	_rune_card(st, Transform3D(Basis(), RUNE_WALL), 0.62, RUNE_RECTS[0])
	var flat := Basis(Vector3.UP, RUNE_FLOOR_YAW) * Basis(Vector3.RIGHT, -PI * 0.5)
	_rune_card(st, Transform3D(flat, RUNE_FLOOR), 0.8, RUNE_RECTS[1])


static func _rune_card(st: SurfaceTool, xf: Transform3D, size: float, r: Rect2) -> void:
	var n := (xf.basis * Vector3.BACK).normalized()
	var u0 := r.position / 2048.0
	var u1 := r.end / 2048.0
	var corner := [[-0.5, 0.5, u0.x, u0.y], [0.5, 0.5, u1.x, u0.y], [0.5, -0.5, u1.x, u1.y], [-0.5, -0.5, u0.x, u1.y]]
	for tri: Array in [[0, 1, 2], [0, 2, 3]]:
		for j: int in tri:
			var c: Array = corner[j]
			_v(st, xf * Vector3(c[0] * size, c[1] * size, 0.0), n, Color.WHITE, Vector2(c[2], c[3]), Vector2(c[0] + 0.5, 0.5 - c[1]))


# A vertex of our own buckets: UV2 carries [which aeroplane, a time or share], COLOR.a what kind of thing it is.
static func _v(st: SurfaceTool, p: Vector3, n: Vector3, col: Color, uv: Vector2, uv2: Vector2) -> void:
	st.set_color(col)
	st.set_normal(n)
	st.set_uv(uv)
	st.set_uv2(uv2)
	st.add_vertex(p)


# A triangle facing `out` (Godot's front face winds clockwise seen from the front).
static func _tri(st: SurfaceTool, a: Array, b: Array, c: Array, out: Vector3, col: Color, uv2 := Vector2.ZERO) -> void:
	# a, b, c: [position, uv]
	var n := out.normalized()
	var pa: Vector3 = a[0]
	var pb: Vector3 = b[0]
	var pc: Vector3 = c[0]
	if (pb - pa).cross(pc - pa).dot(n) > 0.0:
		var t := b
		b = c
		c = t
	_v(st, a[0], n, col, a[1], uv2)
	_v(st, b[0], n, col, b[1], uv2)
	_v(st, c[0], n, col, c[1], uv2)


# ---- the aeroplanes (positions here are in the aeroplane's own frame: x right, y up, nose toward -z; the shader
# carries them along the flight)

static func _aeroplanes(st: SurfaceTool, smoke: SurfaceTool) -> void:
	for i in PATHS.size():
		var id := Vector2(i, 0.0)
		var col: Color = PAPERS[i % PAPERS.size()]
		col.a = 1.0
		var nose := Vector3(0, 0, -0.13)
		var tail := Vector3(0, 0, 0.115)
		var keel := Vector3(0, -0.032, 0.115)
		for sx: float in [-1.0, 1.0]:
			var tip := Vector3(sx * 0.088, 0.016, 0.118)
			_tri(st, [nose, Vector2.ZERO], [tip, Vector2.ZERO], [tail, Vector2.ZERO], Vector3.UP, col, id)
		_tri(st, [nose, Vector2.ZERO], [tail, Vector2.ZERO], [keel, Vector2.ZERO], Vector3.RIGHT, col * Color(0.95, 0.95, 0.95, 1.0), id)
		# the flame on its tail: a card the shader turns to face you, base at the burning edge (UV.y 1 is the base)
		var fc := Color(1, 1, 1, 0.75)
		_quad_uv(st, fc, id)
		# sparks: each its own clock (UV2.y), its drift in COLOR.rgb
		for e in EMBERS:
			var h := float((i * 7 + e * 13) % 17) / 17.0
			var drift := Color(fposmod(h * 3.7, 1.0), fposmod(h * 5.3 + 0.3, 1.0), fposmod(h * 2.1 + 0.6, 1.0), 0.5)
			_quad_uv(st, drift, Vector2(i, float(e) / EMBERS + h * 0.13))
		# the smoke: a ribbon, UV.x across it, UV2.y how far back along the flight (0 at the tail)
		for j in SMOKE:
			var l0 := float(j) / SMOKE
			var l1 := float(j + 1) / SMOKE
			var c := Color(0.2, 0.19, 0.18, 0.25)
			_v(smoke, Vector3.ZERO, Vector3.UP, c, Vector2(0, 0), Vector2(i, l0))
			_v(smoke, Vector3.ZERO, Vector3.UP, c, Vector2(1, 0), Vector2(i, l0))
			_v(smoke, Vector3.ZERO, Vector3.UP, c, Vector2(1, 1), Vector2(i, l1))
			_v(smoke, Vector3.ZERO, Vector3.UP, c, Vector2(0, 0), Vector2(i, l0))
			_v(smoke, Vector3.ZERO, Vector3.UP, c, Vector2(1, 1), Vector2(i, l1))
			_v(smoke, Vector3.ZERO, Vector3.UP, c, Vector2(0, 1), Vector2(i, l1))


# ---- the letterbox's tongue (Ted, Dec 10, T8: "get rid of the stationary tongue, and have a snake-tongue that
# flickers out and back in, every now and then"). A snake's forked tongue, built straight out of the gape at full
# stretch; the "xs_tongue" shader slides it back into the slot and out again on its own clock (TONGUE_CODE), flicks
# its tip up and down while it is out and opens the fork. xf: the letterbox's frame (x across, y up, z out of the
# door's face), `root` where the tongue starts, just behind the gape's dark plate.
# Each vertex: UV = the tongue's axis (x, z: it is level), UV2 = (how far along the axis from the root, which tine:
# -1 / +1, 0 the body), COLOR its colour.
const TONGUE_LEN := 0.11     # root to the tines' tips
const TONGUE_FORK := 0.082   # where the fork starts
const TONGUE_COL := Color(0.3, 0.025, 0.05)

static func tongue(st: SurfaceTool, xf: Transform3D, root: Vector3) -> void:
	var ax := xf.basis.z.normalized()
	var side := xf.basis.x.normalized()
	var up := ax.cross(side).normalized()
	if up.y < 0.0:
		up = -up
	var axis_uv := Vector2(ax.x, ax.z)
	var r0 := xf * root
	# the body: round, a little flattened, tapering toward the fork
	var body := [[0.0, 0.0046], [0.015, 0.0045], [0.035, 0.0041], [0.06, 0.0035], [TONGUE_FORK, 0.0029]]
	_tube_along(st, r0, ax, side, up, body, 6, 0.0, axis_uv, 0.8, TONGUE_COL)
	# the tines: two fine points from the fork on, laid together (the shader parts them)
	for tine: float in [-1.0, 1.0]:
		var tp := [[TONGUE_FORK - 0.005, 0.0022], [TONGUE_FORK + 0.012, 0.0016], [TONGUE_LEN, 0.0003]]
		_tube_along(st, r0 + side * tine * 0.0012, ax, side, up, tp, 4, tine, axis_uv, 0.85, TONGUE_COL * 0.75)


# A tube straight along `ax` from `r0`: rings [along, radius], `n` sides (flattened by `flat` up and down), closed at
# both ends; every vertex carries the axis (UV) and how far along it is (UV2.x) with the tine (UV2.y).
static func _tube_along(st: SurfaceTool, r0: Vector3, ax: Vector3, side: Vector3, up: Vector3, rings: Array, n: int, tine: float, axis_uv: Vector2, flat: float, col: Color) -> void:
	var pt := func(i: int, j: int) -> Array:
		var a: float = rings[i][0]
		var r: float = rings[i][1]
		var ph := TAU * j / n
		var off := side * cos(ph) * r + up * sin(ph) * r * flat
		var nrm := (side * cos(ph) + up * sin(ph) / flat).normalized()
		return [r0 + ax * a + off, nrm, a]
	var put := func(p: Array) -> void:
		st.set_color(col)
		st.set_normal(p[1])
		st.set_uv(axis_uv)
		st.set_uv2(Vector2(p[2], tine))
		st.add_vertex(p[0])
	for i in rings.size() - 1:
		for j in n:
			var a: Array = pt.call(i, j)
			var b: Array = pt.call(i, (j + 1) % n)
			var c: Array = pt.call(i + 1, (j + 1) % n)
			var d: Array = pt.call(i + 1, j)
			# (clockwise seen from outside: Godot's front face)
			for q: Array in [[a, c, b], [a, d, c]]:
				var e1: Vector3 = (q[1][0] as Vector3) - (q[0][0] as Vector3)
				var e2: Vector3 = (q[2][0] as Vector3) - (q[0][0] as Vector3)
				var mid: Vector3 = ((q[0][0] as Vector3) + (q[1][0] as Vector3) + (q[2][0] as Vector3)) / 3.0
				var out := mid - (r0 + ax * ax.dot(mid - r0))
				if e1.cross(e2).dot(out) > 0.0:
					q = [q[0], q[2], q[1]]
				for v: Array in q:
					put.call(v)
	# the ends: a fan each (the root's is never seen, it is closed anyway)
	for end: int in [0, rings.size() - 1]:
		var a: float = rings[end][0]
		var cn := r0 + ax * a
		var face := -ax if end == 0 else ax
		for j in n:
			var p: Array = pt.call(end, j)
			var q: Array = pt.call(end, (j + 1) % n)
			var tri := [[cn, face, a], [p[0], face, a], [q[0], face, a]]
			if ((tri[1][0] as Vector3) - cn).cross((tri[2][0] as Vector3) - cn).dot(face) > 0.0:
				tri = [tri[0], tri[2], tri[1]]
			for v: Array in tri:
				put.call(v)


# A camera-facing card (the shader places its corners from UV).
static func _quad_uv(st: SurfaceTool, col: Color, uv2: Vector2) -> void:
	var c := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for t in [[0, 1, 2], [0, 2, 3]]:
		for j: int in t:
			_v(st, Vector3.ZERO, Vector3.BACK, col, c[j], uv2)


# Where an aeroplane is at time t (the shader's path(), for the checks in the scratch tool).
static func path_at(i: int, t: float) -> Vector3:
	var a: Array = PATHS[i]
	var th: float = a[6] * t + a[7]
	var th2: float = a[9] * t + a[10]
	var l := Vector2(a[2] * cos(th), a[3] * sin(a[12] * th))
	var q := l.rotated(a[11])
	q += a[8] * Vector2(cos(th2), sin(th2 * 1.31 + 0.7))
	var y: float = a[4] + a[5] * sin(2.0 * th + a[10]) + 0.02 * sin(th2 * 2.7)
	return Vector3(a[0] + q.x, y, a[1] + q.y)


# ---- the chalk outline. Figure space: x the figure's right, y toward its head, in metres; on the floor its y
# runs along OUTLINE_YAW's -x, its x along cross(y, up) (so it reads the right way round from above).

static func _fig(p: Vector2, lift: float) -> Vector3:
	var ay := Vector3(-cos(OUTLINE_YAW), 0, -sin(OUTLINE_YAW))
	var ax := ay.cross(Vector3.UP)
	return OUTLINE + ax * p.x + ay * p.y + Vector3(0, lift, 0)


static func _outline(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var w := 0.024
	# the body, one line round it (the head's circle closes the neck)
	var body := [Vector2(0.05, 0.6), Vector2(0.2, 0.535), Vector2(0.3, 0.6), Vector2(0.42, 0.74), Vector2(0.5, 0.87), Vector2(0.55, 0.95),
			Vector2(0.6, 0.94), Vector2(0.6, 0.88), Vector2(0.53, 0.83), Vector2(0.44, 0.67), Vector2(0.31, 0.5), Vector2(0.22, 0.42),
			Vector2(0.2, 0.3), Vector2(0.17, 0.13), Vector2(0.21, 0.0), Vector2(0.28, -0.35), Vector2(0.36, -0.7), Vector2(0.41, -0.88),
			Vector2(0.49, -0.95), Vector2(0.47, -1.0), Vector2(0.33, -0.99), Vector2(0.3, -0.86), Vector2(0.2, -0.52), Vector2(0.06, -0.12),
			Vector2(0.0, -0.08), Vector2(-0.06, -0.12), Vector2(-0.14, -0.5), Vector2(-0.18, -0.87), Vector2(-0.16, -1.0), Vector2(-0.3, -1.02),
			Vector2(-0.31, -0.95), Vector2(-0.26, -0.87), Vector2(-0.23, -0.5), Vector2(-0.22, -0.1), Vector2(-0.18, 0.12), Vector2(-0.2, 0.3),
			Vector2(-0.22, 0.42), Vector2(-0.31, 0.3), Vector2(-0.45, 0.12), Vector2(-0.51, 0.02), Vector2(-0.58, 0.0), Vector2(-0.61, 0.05),
			Vector2(-0.56, 0.1), Vector2(-0.48, 0.22), Vector2(-0.33, 0.45), Vector2(-0.2, 0.535), Vector2(-0.05, 0.6)]
	_stroke(st, body, false, w, CHALK, CHALK_Y, rng)
	_stroke(st, _ring(Vector2(0, 0.72), Vector2(0.12, 0.12), 20, -PI * 0.5 + 0.43, TAU - 0.86), false, w, CHALK, CHALK_Y, rng)
	# the halo over the head
	_stroke(st, _ring(Vector2(0, 0.93), Vector2(0.15, 0.05), 18), true, w * 0.9, CHALK, CHALK_Y, rng)
	# the wings, from behind the shoulders, their lower edges scalloped feathers
	for sx: float in [-1.0, 1.0]:
		var wing := [Vector2(0.21, 0.5), Vector2(0.45, 0.62), Vector2(0.72, 0.66), Vector2(0.98, 0.62), Vector2(1.08, 0.52), Vector2(0.98, 0.47),
				Vector2(1.0, 0.38), Vector2(0.88, 0.35), Vector2(0.86, 0.25), Vector2(0.74, 0.24), Vector2(0.68, 0.14), Vector2(0.57, 0.17),
				Vector2(0.48, 0.08), Vector2(0.4, 0.16), Vector2(0.22, 0.22)]
		if sx < 0.0:
			wing = wing.map(func(p: Vector2) -> Vector2: return Vector2(-p.x, p.y + 0.03))
		else:
			# (the right wing tucks under the arm flung up)
			wing = wing.map(func(p: Vector2) -> Vector2: return Vector2(p.x, p.y - 0.08 * smoothstep(0.2, 0.6, p.x)))
		_stroke(st, wing, false, w, CHALK, CHALK_Y, rng)
	# ---- the defacing, a layer up
	var d := 0.018
	# horns through the halo
	for sx: float in [-1.0, 1.0]:
		var horn := [Vector2(0.065, 0.82), Vector2(0.12, 0.9), Vector2(0.17, 0.97), Vector2(0.2, 1.02), Vector2(0.15, 0.92), Vector2(0.11, 0.86), Vector2(0.02, 0.838)]
		_stroke(st, horn.map(func(p: Vector2) -> Vector2: return Vector2(p.x * sx, p.y)), false, d, CHALK_RED, DEFACE_Y, rng)
	# the halo scribbled out
	var zz := []
	for j in 11:
		zz.append(Vector2(-0.16 + j * 0.032, 0.895 if j % 2 == 0 else 0.965) + Vector2(rng.randf_range(-0.008, 0.008), rng.randf_range(-0.01, 0.01)))
	_stroke(st, zz, false, d * 0.9, CHALK_YELLOW, DEFACE_Y, rng, false)
	# X eyes, a handlebar moustache
	for sx: float in [-1.0, 1.0]:
		var e := Vector2(sx * 0.045, 0.75)
		_stroke(st, [e + Vector2(-0.022, -0.022), e + Vector2(0.022, 0.022)], false, 0.012, CHALK_PINK, DEFACE_Y, rng, false)
		_stroke(st, [e + Vector2(-0.022, 0.022), e + Vector2(0.022, -0.022)], false, 0.012, CHALK_PINK, DEFACE_Y, rng, false)
		_stroke(st, [Vector2(0.0, 0.69), Vector2(sx * 0.035, 0.683), Vector2(sx * 0.07, 0.684), Vector2(sx * 0.1, 0.7), Vector2(sx * 0.1, 0.72), Vector2(sx * 0.085, 0.722)],
				false, 0.014, CHALK_PINK, DEFACE_Y, rng)
	# a tail between the legs, its spade
	_stroke(st, [Vector2(0.0, -0.1), Vector2(0.05, -0.24), Vector2(-0.03, -0.4), Vector2(0.03, -0.55), Vector2(0.0, -0.66)], false, d, CHALK_RED, DEFACE_Y, rng)
	_stroke(st, [Vector2(0.0, -0.65), Vector2(-0.055, -0.72), Vector2(0.0, -0.81), Vector2(0.055, -0.72)], true, d, CHALK_RED, DEFACE_Y, rng, false)
	# a pitchfork in the raised hand
	var dd := Vector2(0.6, 0.8)
	var pp := Vector2(-0.8, 0.6)
	var head := Vector2(0.8, 1.22)
	_stroke(st, [Vector2(0.42, 0.72), head + dd * 0.13], false, d, CHALK_RED, DEFACE_Y, rng, false)
	_stroke(st, [head - pp * 0.08, head + pp * 0.08], false, d, CHALK_RED, DEFACE_Y, rng, false)
	for s: float in [-1.0, 1.0]:
		_stroke(st, [head + pp * 0.08 * s, head + pp * 0.085 * s + dd * 0.12, head + pp * 0.06 * s + dd * 0.1], false, d, CHALK_RED, DEFACE_Y, rng, false)
	# HA HA
	var x := 0.5
	for ch in "HA HA":
		if ch != " ":
			for line: Array in _letter(ch):
				_stroke(st, line.map(func(p: Vector2) -> Vector2: return Vector2(x, -0.48) + Vector2(p.x * 0.1, p.y * 0.16)), false, 0.016, CHALK_PINK, DEFACE_Y, rng, false)
		x += 0.1 + 0.05
	var bang := Vector2(x, -0.48)
	_stroke(st, [bang + Vector2(0.02, 0.16), bang + Vector2(0.015, 0.05)], false, 0.016, CHALK_PINK, DEFACE_Y, rng, false)
	_stroke(st, _ring(bang + Vector2(0.013, 0.012), Vector2(0.008, 0.008), 6), true, 0.012, CHALK_PINK, DEFACE_Y, rng, false)


static func _letter(ch: String) -> Array:
	match ch:
		"H": return [[Vector2(0, 0), Vector2(0.02, 1)], [Vector2(0.95, 0), Vector2(1, 1)], [Vector2(0.01, 0.52), Vector2(0.97, 0.48)]]
		"A": return [[Vector2(0, 0), Vector2(0.5, 1), Vector2(1, 0)], [Vector2(0.2, 0.4), Vector2(0.8, 0.42)]]
	return []


static func _ring(c: Vector2, r: Vector2, n: int, a0 := 0.0, span := TAU) -> Array:
	var res := []
	var closed := is_equal_approx(span, TAU)
	var m := n if closed else n + 1
	for j in m:
		var a := a0 + span * j / n
		res.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return res


# A chalk line on the floor through pts (figure space): smoothed (Catmull-Rom) unless `smooth` is false, cut every
# ~3 cm with a hand's small wobble, its width a little uneven. UV.x is metres along it, UV.y 0..1 across.
static func _stroke(st: SurfaceTool, pts: Array, closed: bool, w: float, col: Color, lift: float, rng: RandomNumberGenerator, smooth := true) -> void:
	var n := pts.size()
	if n < 2:
		return
	var dense: Array[Vector2] = []
	var segs := n if closed else n - 1
	for i in segs:
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[(i + 1) % n]
		var p0: Vector2 = pts[(i - 1 + n) % n] if (closed or i > 0) else p1
		var p3: Vector2 = pts[(i + 2) % n] if (closed or i + 2 < n) else p2
		var steps := maxi(1, int(ceil(p1.distance_to(p2) / 0.06)))
		for s in steps:
			var t := float(s) / steps
			var p := p1.lerp(p2, t)
			if smooth:
				var t2 := t * t
				var t3 := t2 * t
				p = 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
			dense.append(p)
	if not closed:
		dense.append(pts[n - 1])
	# the wobble
	var m := dense.size()
	for i in m:
		dense[i] += Vector2(rng.randf_range(-0.0025, 0.0025), rng.randf_range(-0.0025, 0.0025))
	var sides: Array[Vector2] = []
	var widths: Array[float] = []
	for i in m:
		var a: Vector2 = dense[(i - 1 + m) % m] if (closed or i > 0) else dense[i]
		var b: Vector2 = dense[(i + 1) % m] if (closed or i < m - 1) else dense[i]
		var t := (b - a).normalized()
		sides.append(Vector2(-t.y, t.x))
		widths.append(w * rng.randf_range(0.8, 1.15))
	var along := 0.0
	var count := m if closed else m - 1
	for i in count:
		var j := (i + 1) % m
		var la := along
		along += dense[i].distance_to(dense[j])
		var a0 := _fig(dense[i] - sides[i] * widths[i] * 0.5, lift)
		var a1 := _fig(dense[i] + sides[i] * widths[i] * 0.5, lift)
		var b0 := _fig(dense[j] - sides[j] * widths[j] * 0.5, lift)
		var b1 := _fig(dense[j] + sides[j] * widths[j] * 0.5, lift)
		_tri(st, [a0, Vector2(la, 0)], [b0, Vector2(along, 0)], [b1, Vector2(along, 1)], Vector3.UP, col)
		_tri(st, [a0, Vector2(la, 0)], [b1, Vector2(along, 1)], [a1, Vector2(la, 1)], Vector3.UP, col)


# ---- the bust: a classical plaster bust (its own frame: on the pedestal's foot, facing +z). Plaster is the
# "xs_plaster" bucket: smooth shading, vertex alpha = grime in the creases.

const BOTTOM := 1.02                         # the bust's flat cut (on the socle)
const HEAD_C := Vector3(0.0, 1.335, 0.004)   # the head's middle
const HEAD_R := Vector3(0.073, 0.095, 0.09)
const HEAD_ELS := [-1.5708, -1.1,  -0.8, -0.66, -0.56, -0.47, -0.38, -0.29, -0.2, -0.11, -0.02, 0.07, 0.17, 0.29, 0.44, 0.62, 0.85, 1.15, 1.5708]
const HEAD_COLS := 20
# the chest's sections up from the cut: [y, half width, half depth, middle z, squareness]
const CHEST := [[0.0, 0.13, 0.07, 0.0, 3.2], [0.04, 0.152, 0.078, 0.002, 3.0], [0.08, 0.172, 0.084, 0.002, 2.8], [0.118, 0.182, 0.084, -0.002, 2.8],
		[0.145, 0.176, 0.076, -0.006, 2.6], [0.163, 0.148, 0.066, -0.008, 2.3], [0.176, 0.098, 0.055, -0.008, 2.1], [0.184, 0.052, 0.044, -0.006, 2.0],
		[0.188, 0.036, 0.034, -0.004, 2.0]]


static func _bust(k: Dictionary, _rng: RandomNumberGenerator) -> void:
	var xf := Transform3D(Basis(Vector3.UP, BUST_YAW), BUST)
	var wood := K.s(k, "wood")
	var plaster := K.s(k, "xs_plaster")
	var paint := K.s(k, "paint")
	var pl := PLASTER
	# the pedestal: a plinth, a shaft, a cap, a brass plate on the front
	K.bevel_box(wood, _at(xf, Vector3(0, 0.04, 0)), Vector3(0.42, 0.08, 0.42), 0.01, WOOD)
	K.bevel_box(wood, _at(xf, Vector3(0, 0.48, 0)), Vector3(0.3, 0.81, 0.3), 0.008, WOOD * 1.08)
	K.bevel_box(wood, _at(xf, Vector3(0, 0.91, 0)), Vector3(0.38, 0.06, 0.38), 0.01, WOOD)
	K.box(K.s(k, "brass"), _at(xf, Vector3(0, 0.76, 0.1535)), Vector3(0.16, 0.05, 0.007), Color(0.8, 0.6, 0.3))
	# the round socle (grimy where it meets the cap and the bust)
	K.lathe(plaster, [Vector2(0.1, 0.938), Vector2(0.088, 0.964), Vector2(0.062, 0.982), Vector2(0.056, 0.994), Vector2(0.07, 1.006),
			Vector2(0.106, 1.012), Vector2(0.106, BOTTOM - 0.0005)], xf, 14, pl,
			[_g(pl, 0.5), _g(pl, 0.35), _g(pl, 0.55), _g(pl, 0.4), _g(pl, 0.2), _g(pl, 0.1), _g(pl, 0.4)])
	_chest(plaster, xf, pl)
	# the neck, rising into the head
	K.lathe(plaster, [Vector2(0.066, BOTTOM + 0.152), Vector2(0.055, BOTTOM + 0.184), Vector2(0.046, BOTTOM + 0.212), Vector2(0.042, BOTTOM + 0.25), Vector2(0.0, BOTTOM + 0.29)], xf, 12, pl,
			[_g(pl, 0.5), _g(pl, 0.25), _g(pl, 0.12), _g(pl, 0.3)])
	_head(plaster, xf, pl)
	# ears (the left one chipped short)
	for sx: float in [-1.0, 1.0]:
		var s := 1.0 if sx > 0.0 else 0.62
		K.ball(plaster, _at(xf, HEAD_C + Vector3(sx * (HEAD_R.x + 0.002), -0.008, -0.006), Basis(Vector3.UP, sx * 0.25)), Vector3(0.009, 0.026 * s, 0.017 * s), _g(pl, 0.3), 3, 6)
	# wings: carved, rising behind the shoulders; the right one snapped off at a clean break, the rest on the floor
	for sx: float in [-1.0, 1.0]:
		var wx := Vector3(sx * 0.8, 0.1, -0.6).normalized()
		var wz := wx.cross(Vector3.UP).normalized()
		var wy := wz.cross(wx)
		_wing(plaster, Transform3D(xf.basis * Basis(wx, wy, wz), xf * Vector3(sx * 0.06, BOTTOM + 0.115, -0.05)), sx > 0.0, false)
	_wing(plaster, Transform3D(xf.basis * Basis(Vector3.UP, 0.9) * Basis(Vector3.RIGHT, -PI * 0.5), xf * Vector3(0.3, 0.035, 0.26)), true, true)
	# ---- the defacing
	# horns glued on and painted red
	for sx: float in [-1.0, 1.0]:
		var root := _head_at(xf, sx * 0.5, 0.62, -0.004)
		var up := xf.basis * Vector3(sx * 0.35, 1.0, 0.25).normalized()
		var out := xf.basis * Vector3(sx, 0, 0)
		K.tube(paint, [root, root + up * 0.03, root + up * 0.055 + out * 0.012, root + up * 0.072 + out * 0.03], [0.013, 0.01, 0.006, 0.0012], RED_PAINT, 6, 1)
	# the halo, slipped down and hung on the right horn
	var ring := []
	var hb := Basis(Vector3.BACK, -0.75) * Basis(Vector3.RIGHT, 0.25)
	for j in 13:
		var a := TAU * j / 12.0
		ring.append(xf * (HEAD_C + Vector3(0.055, 0.105, 0.0) + hb * Vector3(cos(a) * 0.072, 0, sin(a) * 0.072)))
	K.tube(K.s(k, "brass"), ring, 0.0055, Color(0.8, 0.6, 0.3), 4, false)
	# marker: a curled handlebar moustache under the nose, a monobrow over the brow, an X over the right eye,
	# a goatee scribbled on the chin; a crack down the left cheek
	for sx: float in [-1.0, 1.0]:
		_marker(paint, xf, [Vector2(sx * 0.02, -0.42), Vector2(sx * 0.1, -0.43), Vector2(sx * 0.19, -0.45), Vector2(sx * 0.27, -0.45), Vector2(sx * 0.33, -0.41), Vector2(sx * 0.34, -0.36), Vector2(sx * 0.3, -0.34), Vector2(sx * 0.28, -0.37)], 0.003,
				[0.0036, 0.0042, 0.0038, 0.003, 0.0023, 0.0018, 0.0015, 0.0012], 4)
	_marker(paint, xf, [Vector2(-0.52, 0.29), Vector2(-0.26, 0.33), Vector2(0.0, 0.3), Vector2(0.26, 0.33), Vector2(0.52, 0.29)], 0.002)
	_marker(paint, xf, [Vector2(0.26, 0.2), Vector2(0.54, -0.04)], 0.003)
	_marker(paint, xf, [Vector2(0.26, -0.04), Vector2(0.54, 0.2)], 0.003)
	_marker(paint, xf, [Vector2(-0.15, -0.8), Vector2(-0.08, -1.02), Vector2(0.0, -0.84), Vector2(0.08, -1.02), Vector2(0.15, -0.8)], 0.002)
	var cr := []
	for p: Vector2 in [Vector2(-0.3, 0.78), Vector2(-0.38, 0.55), Vector2(-0.33, 0.38), Vector2(-0.5, 0.15), Vector2(-0.46, -0.05), Vector2(-0.6, -0.35)]:
		cr.append(_head_at(xf, p.x, p.y, 0.0008))
	K.tube(paint, cr, 0.0011, Color(0.22, 0.2, 0.19), 3)
	# a candle burning on its head, the wax run down over the hair
	var top := HEAD_C.y + HEAD_R.y + 0.006
	var wax := Color(0.93, 0.88, 0.75)
	K.ball(K.s(k, "paper"), _at(xf, Vector3(0, top - 0.004, HEAD_C.z)), Vector3(0.032, 0.008, 0.03), wax, 3, 10)
	K.lathe(K.s(k, "paper"), [Vector2(0.019, top - 0.01), Vector2(0.018, top + 0.095), Vector2(0.013, top + 0.101), Vector2(0.0, top + 0.098)], Transform3D(xf.basis, xf * Vector3(0, 0, HEAD_C.z)), 10, wax)
	for dr: Vector2 in [Vector2(0.8, 0.75), Vector2(-2.3, 0.85), Vector2(2.6, 0.6)]:
		var run := []
		for j in 4:
			run.append(_head_at(xf, dr.x, lerpf(1.45, dr.y, j / 3.0), 0.002))
		K.tube(K.s(k, "paper"), run, [0.006, 0.0052, 0.0048, 0.0065], wax, 4)
	var cx := xf * Vector3(0, 0, HEAD_C.z)
	K.tube(K.s(k, "iron"), [cx + Vector3(0, top + 0.096, 0), cx + Vector3(0.001, top + 0.112, 0)], 0.0016, MARKER, 4)
	# (the shared flame, flame_fx.gd: Dec 14)
	load("res://scripts/flame_fx.gd").add(K.s(k, "flame"), cx + Vector3(0, top + 0.11, 0), 0.058, 0.009, {"seed": 0.45})
	K.ball(K.s(k, "glow"), Transform3D(Basis(), cx + Vector3(0, top + 0.113, 0)), Vector3.ONE * 0.004, Color(1.0, 0.5, 0.15, 0.9), 2, 4)


# The plaster colour with `g` grime (vertex alpha).
static func _g(c: Color, g: float) -> Color:
	return Color(c.r, c.g, c.b, g)


# ---- the head: an egg pushed into a face (brow, sockets, eyes, nose with its tip knocked off, lips and the mouth's
# line, chin, cheekbones, carved waves of hair), on a grid dense over the face.

static func _head_az(j: int) -> float:
	var t := -1.0 + 2.0 * float(j) / HEAD_COLS
	return PI * signf(t) * pow(absf(t), 1.6)


# Where (az round from the face, el up) lies on the head, in head space; [point, how far the face pushed it].
static func _head_local(az: float, el: float) -> Array:
	var d := Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))
	var r := HEAD_R
	var p := Vector3(r.x * d.x, r.y * d.y, r.z * d.z)
	if d.y < 0.0:
		p.x *= 1.0 - 0.22 * smoothstep(0.0, -0.85, d.y)          # the jaw narrows to the chin
		if d.z < 0.0:
			p.z *= 1.0 - 0.3 * smoothstep(0.0, -0.8, d.y)        # the nape
	var n0 := Vector3(p.x / (r.x * r.x), p.y / (r.y * r.y), p.z / (r.z * r.z)).normalized()
	var x := p.x
	var y := p.y
	var ax := absf(x)
	var sq := func(v: float) -> float: return v * v
	var face := 0.0
	# the nose: a ridge from the bridge to the tip, its tip knocked off flat
	var tn := clampf((0.018 - y) / 0.048, 0.0, 1.0)
	var pn := 0.004 + 0.02 * tn
	if y < -0.03:
		pn *= 1.0 - smoothstep(-0.03, -0.041, y)
	if y > 0.018:
		pn *= 1.0 - smoothstep(0.018, 0.034, y)
	pn = minf(pn, 0.019)
	face += pn * exp(-sq.call(x / (0.008 + 0.007 * tn)))
	face += 0.004 * exp(-sq.call((ax - 0.011) / 0.005) - sq.call((y + 0.036) / 0.005))      # its wings
	face += 0.007 * exp(-sq.call((y - 0.026) / 0.009) - pow(x / 0.046, 4.0))               # the brow
	face -= 0.011 * exp(-sq.call((ax - 0.029) / 0.014) - sq.call((y - 0.008) / 0.01))       # the sockets
	face += 0.006 * exp(-sq.call((ax - 0.029) / 0.009) - sq.call((y - 0.006) / 0.006))      # the eyes
	face += 0.003 * exp(-sq.call((ax - 0.042) / 0.014) - sq.call((y + 0.006) / 0.014))      # cheekbones
	face += 0.006 * exp(-sq.call(x / 0.02) - sq.call((y + 0.054) / 0.008))                  # lips
	face -= 0.004 * exp(-sq.call(x / 0.017) - sq.call((y + 0.055) / 0.003))                 # the mouth line
	face += 0.009 * exp(-sq.call(x / 0.022) - sq.call((y + 0.08) / 0.011))                  # the chin
	face *= smoothstep(0.25, 0.7, d.z)
	# hair: waves carved over the crown and the back, ending at the nape and the temples
	var hm := maxf(smoothstep(0.03, 0.046, y) * smoothstep(-0.2, 0.2, d.z + 0.3), smoothstep(0.1, -0.3, d.z)) * smoothstep(-0.075, -0.035, y)
	var hair := hm * (0.011 + 0.003 * sin(az * 5.0 + el * 2.0) * sin(el * 6.0 + az))
	var push := face + hair
	return [p + n0 * push, push]


# A point on the head (bust frame xf), off out of its surface.
static func _head_at(xf: Transform3D, az: float, el: float, off: float) -> Vector3:
	var e := 0.01
	var p: Vector3 = _head_local(az, el)[0]
	var da: Vector3 = _head_local(az + e, el)[0] - _head_local(az - e, el)[0]
	var de: Vector3 = _head_local(az, el + e)[0] - _head_local(az, el - e)[0]
	var n := de.cross(da).normalized()
	if n.dot(p) < 0.0:
		n = -n
	return xf * (HEAD_C + p + n * off)


static func _head(st: SurfaceTool, xf: Transform3D, col: Color) -> void:
	var rows := HEAD_ELS.size()
	var pts := []
	var push := []
	for i in rows:
		var rp := []
		var rq := []
		for j in HEAD_COLS:
			var hp: Array = _head_local(_head_az(j), HEAD_ELS[i])
			rp.append(hp[0])
			rq.append(hp[1])
		pts.append(rp)
		push.append(rq)
	# grime where the surface dips below its neighbours (sockets, mouth, round the nose, between the waves)
	var cols := []
	for i in rows:
		var rc := []
		for j in HEAD_COLS:
			var g := 0.0
			if i > 0 and i < rows - 1:
				var avg: float = (push[i - 1][j] + push[i + 1][j] + push[i][(j + 1) % HEAD_COLS] + push[i][(j - 1 + HEAD_COLS) % HEAD_COLS]) * 0.25
				g = clampf((avg - float(push[i][j])) * 260.0, 0.0, 0.8)
			var under := smoothstep(-0.6, -1.3, float(HEAD_ELS[i])) * 0.35   # under the chin and the skull
			rc.append(_g(col, clampf(g + under, 0.0, 0.85)))
		cols.append(rc)
	_grid(st, xf, HEAD_C, pts, cols, true)


# A closed grid of rows of points (each row a ring), smooth: normals from the neighbours, outward from `mid`'s axis
# (or from mid itself when `from_point`). Drawn into st through xf.
static func _grid(st: SurfaceTool, xf: Transform3D, mid: Vector3, pts: Array, cols: Array, from_point: bool) -> void:
	var rows := pts.size()
	var n := (pts[0] as Array).size()
	var norms := []
	for i in rows:
		var rn := []
		for j in n:
			var p: Vector3 = pts[i][j]
			var u: Vector3 = pts[i][(j + 1) % n] - pts[i][(j - 1 + n) % n]
			var v: Vector3 = pts[mini(i + 1, rows - 1)][j] - pts[maxi(i - 1, 0)][j]
			var nn := v.cross(u)
			var outward := p if from_point else Vector3(p.x, 0.0, p.z - mid.z)
			if nn.length() < 1e-9:
				nn = Vector3.UP * signf(p.y) if from_point else outward
			if nn.dot(outward) < 0.0:
				nn = -nn
			rn.append(xf.basis * nn.normalized())
		norms.append(rn)
	var off := mid if from_point else Vector3.ZERO
	for i in rows - 1:
		for j in n:
			var j1 := (j + 1) % n
			var a: Vector3 = xf * (off + pts[i][j])
			var b: Vector3 = xf * (off + pts[i + 1][j])
			var c: Vector3 = xf * (off + pts[i + 1][j1])
			var d: Vector3 = xf * (off + pts[i][j1])
			if b.distance_to(c) > 1e-6:
				K.tri_n(st, a, b, c, norms[i][j], norms[i + 1][j], norms[i + 1][j1], cols[i][j], Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, cols[i + 1][j], cols[i + 1][j1])
			if a.distance_to(d) > 1e-6:
				K.tri_n(st, a, c, d, norms[i][j], norms[i + 1][j1], norms[i][j1], cols[i][j], Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, cols[i + 1][j1], cols[i][j1])


# ---- the chest: shoulders and a draped chest lofted through CHEST, cut flat underneath; folds of drapery
# across it from the left shoulder.

static func _chest_at(s: Array, phi: float) -> Vector3:
	var c := cos(phi)
	var sn := sin(phi)
	var e: float = 2.0 / float(s[4])
	return Vector3(float(s[1]) * signf(c) * pow(absf(c), e), BOTTOM + float(s[0]), float(s[3]) + float(s[2]) * signf(sn) * pow(absf(sn), e))


static func _chest(st: SurfaceTool, xf: Transform3D, col: Color) -> void:
	var n := 18
	var pts := []
	var cols := []
	for s: Array in CHEST:
		var rp := []
		var rc := []
		for j in n:
			rp.append(_chest_at(s, TAU * j / n))
			rc.append(_g(col, 0.12 + 0.35 * smoothstep(0.15, 0.182, float(s[0])) + 0.25 * smoothstep(0.02, 0.0, float(s[0]))))
		pts.append(rp)
		cols.append(rc)
	_grid(st, xf, Vector3.ZERO, pts, cols, false)
	# the flat cut underneath and the (hidden) top
	for e in [0]:
		var s: Array = CHEST[e]
		var mid := xf * Vector3(0, BOTTOM + float(s[0]), float(s[3]))
		var nn := xf.basis * (Vector3.DOWN if e == 0 else Vector3.UP)
		for j in n:
			K.tri(st, mid, xf * _chest_at(s, TAU * j / n), xf * _chest_at(s, TAU * (j + 1) / n), nn, _g(col, 0.5))
	# drapery: a cloak thrown over the left shoulder, three folds running down across the chest
	for f in 3:
		var fold := []
		var rad := []
		for j in 7:
			var t := j / 6.0
			var y := lerpf(0.166 - f * 0.026, 0.016 + f * 0.034, t)
			var phi := lerpf(2.55 - f * 0.12, 0.5 + f * 0.26, t)
			var s := _section_at(y)
			var p := _chest_at(s, phi)
			var outward := Vector3(p.x, 0.0, p.z - float(s[3])).normalized()
			fold.append(xf * (p + outward * -0.002))
			rad.append([0.004, 0.007, 0.009, 0.01, 0.009, 0.007, 0.004][j])
		K.tube(st, fold, rad, _g(col, 0.3), 4, false)


# The chest's section at height y over the cut (between two of CHEST's).
static func _section_at(y: float) -> Array:
	for i in CHEST.size() - 1:
		var a: Array = CHEST[i]
		var b: Array = CHEST[i + 1]
		if y <= float(b[0]):
			var t := clampf((y - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
			var res := []
			for q in 5:
				res.append(lerpf(float(a[q]), float(b[q]), t))
			return res
	return CHEST[CHEST.size() - 1]


# ---- a carved wing: three layers of feathers (coverts in front, secondaries, primaries at the back), each with
# its scalloped lower edge, thick enough to read as stone. In xf's x (out) / y (up), stacked along its z.
# broken: snapped at a clean break near the root; piece: the part that broke off instead.

static func _wing_layer(d0: float, d1: float, nf: int, notch: float, t0: float) -> PackedVector2Array:
	var edge := func(t: float) -> Vector2: return Vector2(0.2 * t, 0.29 * (1.0 - (1.0 - t) * (1.0 - t)))
	var low := func(t: float) -> Vector2: return edge.call(t) + Vector2(0.035 * t, -lerpf(d0, d1, t))
	var poly := PackedVector2Array()
	for j in 6:
		poly.append(edge.call(lerpf(t0, 1.0, j / 5.0)))
	var span := (1.0 - t0) / nf
	# the scalloped lower edge, tip to root: each feather a rounded lobe between two notches
	for f in range(nf - 1, -1, -1):
		var tb := t0 + span * (f + 1)
		for s: float in [0.0, 0.3, 0.7]:
			var t := tb - span * s
			poly.append(low.call(t) + Vector2(0, notch * (1.0 - sin(PI * s))))
	poly.append(low.call(t0) + Vector2(0, notch))
	return poly


# One row of feathers as a carved slab: back face flat at z0, front face thick at the top and thinning toward the
# scalloped edge (so the rows step like stone, not cards), smooth across, sides flat.
static func _wing_slab(st: SurfaceTool, poly: PackedVector2Array, xf: Transform3D, z0: float, th: float, col: Color, side: Color) -> void:
	var idx := Geometry2D.triangulate_polygon(poly)
	if idx.is_empty():
		poly.reverse()
		idx = Geometry2D.triangulate_polygon(poly)
	if idx.is_empty():
		return
	var y0 := INF
	var y1 := -INF
	for p in poly:
		y0 = minf(y0, p.y)
		y1 = maxf(y1, p.y)
	var hy := maxf(y1 - y0, 0.01)
	var zf := func(p: Vector2) -> float: return z0 + th * (0.3 + 0.7 * sqrt(clampf((p.y - y0) / hy, 0.04, 1.0)))
	var nf := func(p: Vector2) -> Vector3:
		var s := clampf((p.y - y0) / hy, 0.04, 1.0)
		return (xf.basis * Vector3(0, -th * 0.35 / sqrt(s) / hy, 1.0)).normalized()
	var back := (xf.basis * Vector3.FORWARD).normalized()
	for k in range(0, idx.size(), 3):
		var a := poly[idx[k]]
		var b := poly[idx[k + 1]]
		var c := poly[idx[k + 2]]
		K.tri_n(st, xf * Vector3(a.x, a.y, zf.call(a)), xf * Vector3(b.x, b.y, zf.call(b)), xf * Vector3(c.x, c.y, zf.call(c)), nf.call(a), nf.call(b), nf.call(c), col)
		K.tri(st, xf * Vector3(a.x, a.y, z0), xf * Vector3(b.x, b.y, z0), xf * Vector3(c.x, c.y, z0), back, side)
	var n := poly.size()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		var e := b - a
		var o2 := Vector2(e.y, -e.x).normalized()
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + o2 * 0.0005, poly):
			o2 = -o2
		var on := (xf.basis * Vector3(o2.x, o2.y, 0)).normalized()
		K.quad(st, xf * Vector3(a.x, a.y, z0), xf * Vector3(b.x, b.y, z0), xf * Vector3(b.x, b.y, zf.call(b)), xf * Vector3(a.x, a.y, zf.call(a)), on, side)


static func _wing(st: SurfaceTool, xf: Transform3D, broken: bool, piece: bool) -> void:
	# [outline, back face z, thickness, grime]: primaries at the back, secondaries, coverts in front
	var layers := [[_wing_layer(0.17, 0.21, 3, 0.04, 0.3), -0.034, 0.024, 0.4], [_wing_layer(0.1, 0.13, 4, 0.03, 0.0), -0.01, 0.024, 0.25],
			[_wing_layer(0.05, 0.065, 4, 0.02, 0.0), 0.014, 0.022, 0.1]]
	var cutter := PackedVector2Array([Vector2(-1, -1), Vector2(0.085, -1), Vector2(0.06, 1), Vector2(-1, 1)])
	for l: Array in layers:
		var polys: Array = [l[0]]
		if broken:
			polys = Geometry2D.clip_polygons(l[0], cutter) if piece else Geometry2D.intersect_polygons(l[0], cutter)
		for poly: PackedVector2Array in polys:
			if poly.size() >= 3:
				_wing_slab(st, poly, xf, float(l[1]), float(l[2]), _g(PLASTER, float(l[3])), _g(PLASTER, float(l[3]) + 0.3))


static func _at(xf: Transform3D, p: Vector3, b := Basis()) -> Transform3D:
	return Transform3D(xf.basis * b, xf * p)


# A marker line drawn on the head through [az, el] points.
static func _marker(st: SurfaceTool, xf: Transform3D, pts: Array, off: float, r = 0.0021, sides := 3) -> void:
	var w := []
	for p: Vector2 in pts:
		w.append(_head_at(xf, p.x, p.y, off))
	K.tube(st, w, r, MARKER, sides)


# ---------------------------------------------------------------- the chase (Ted, Dec 14)
# "When an angel runs into the upstairs demon school, can the air planes start to circle them?" Looks only, and each
# screen its own: demon_school_swarm.gd watches this screen's own player and, while an angel is upstairs, sets these
# on the aeroplanes' and smoke's shared materials; the shaders fly each aeroplane from its flight onto a ring over
# the angel's head (CHASE_IN seconds, one after another CHASE_STAGGER apart), round and round, and back the same way
# (CHASE_OUT) once chase_len is up. The shader checks the angel stands in its own school (a map with two of them).
const CHASE_IN := 3.0         # (first guesses, all three)
const CHASE_OUT := 4.0
const CHASE_STAGGER := 0.3


# t: seconds into the chase (below -100: none), at: the angel's feet in the world, upto: when they go back.
static func set_chase(t: float, at: Vector3, upto: float) -> void:
	for key: String in _mats:
		if (key.begins_with("xs_planes_") or key.begins_with("xs_smoke_")) and key.ends_with("_0"):
			var sm: ShaderMaterial = _mats[key]
			sm.set_shader_parameter("chase_t", t)
			sm.set_shader_parameter("chase_at", at)
			sm.set_shader_parameter("chase_len", upto)


# How long after the chase starts every aeroplane is back on its own flight (sparks and smoke trail behind).
static func chase_done(upto: float) -> float:
	return upto + CHASE_OUT + CHASE_STAGGER * (PATHS.size() - 1) + 1.0


# ---------------------------------------------------------------- the surfaces of the "xs_*" buckets

static var _mats := {}


# still: the shader draws everything where it was built (for fx_warmup's tiny dots in front of the camera).
static func material(name: String, low: bool, still := false) -> Material:
	if name == "xs_rune":
		return _rune_material(low, still)
	var key := "%s_%d_%d" % [name, int(low), int(still)]
	if _mats.has(key):
		return _mats[key]
	var sm := ShaderMaterial.new()
	match name:
		"xs_planes": sm.shader = _shader("planes", _planes_code())
		"xs_smoke": sm.shader = _shader("smoke", _smoke_code())
		"xs_plaster": sm.shader = _shader("plaster", PLASTER_SHADER)
		"xs_tongue": sm.shader = _shader("tongue", _tongue_code())
		_: sm.shader = _shader("chalk", CHALK_SHADER)
	sm.set_shader_parameter("detail", not low)
	if name == "xs_planes" or name == "xs_smoke" or name == "xs_tongue":
		sm.set_shader_parameter("still", still)
	_mats[key] = sm
	return sm


# The runes' surface: a decal over the wall or the floor, its picture in notes.png (R the glyph's burning core, G its
# glow, B the scorch round it; tools/make_demon_school_textures.py).
static func _rune_material(low: bool, still: bool) -> Material:
	var key := "xs_rune_%d_%d" % [int(low), int(still)]
	if not _mats.has(key):
		var sm := ShaderMaterial.new()
		sm.shader = _shader("rune", RUNE_SHADER)
		sm.set_shader_parameter("detail", not low)
		sm.set_shader_parameter("still", still)
		sm.set_shader_parameter("tex", load(RUNE_PICTURE))
		_mats[key] = sm
	return _mats[key]


static func _shader(key: String, code: String) -> Shader:
	if not _mats.has("sh_" + key):
		var sh: Shader = load("res://scripts/shader_ahead.gd").of(code)
		_mats["sh_" + key] = sh
	return _mats["sh_" + key]


const HASH := """
float h21(vec2 p) {
	ivec2 i = ivec2(floor(p));
	uint h = uint(i.x) * 1597334677u ^ uint(i.y) * 3812015801u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	h ^= h >> 13u;
	return float(h & 16777215u) / 16777216.0;
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}
"""

# The flights as shader constants (one line per aeroplane) and the path, frame and clock every kind shares.
static func _flight_code() -> String:
	var n := PATHS.size()
	var pa := []
	var pb := []
	var pc := []
	var pk := []
	for a: Array in PATHS:
		pa.append("vec4(%f, %f, %f, %f)" % [a[0], a[1], a[2], a[3]])
		pb.append("vec4(%f, %f, %f, %f)" % [a[4], a[5], a[6], a[7]])
		pc.append("vec4(%f, %f, %f, %f)" % [a[8], a[9], a[10], a[11]])
		pk.append("%f" % a[12])
	var code := "const vec4 PA[%d] = {%s};\nconst vec4 PB[%d] = {%s};\nconst vec4 PC[%d] = {%s};\nconst float PK[%d] = {%s};\n" % [
			n, ", ".join(pa), n, ", ".join(pb), n, ", ".join(pc), n, ", ".join(pk)]
	code += "const vec3 BOX_LO = vec3(%f, %f, %f);\nconst vec3 BOX_HI = vec3(%f, %f, %f);\n" % [
			-P.IX, P.F2 - 0.4, -P.IZ, P.IX, P.CEIL, P.IZ]
	code += "const float CHASE_IN = %f;\nconst float CHASE_OUT = %f;\nconst float CHASE_STAGGER = %f;\n" % [CHASE_IN, CHASE_OUT, CHASE_STAGGER]
	return code + """
// The chase (Ted, Dec 14: an angel upstairs gets mobbed): demon_school_swarm.gd sets these on this screen only.
uniform vec3 chase_at = vec3(0.0);       // the angel's feet, in the world
uniform float chase_t = -1000.0;         // seconds into the chase (idle: far below nothing)
uniform float chase_len = 14.0;          // when they break off and go back to their flights
vec3 path(int i, float t) {
	vec4 A = PA[i];
	vec4 B = PB[i];
	vec4 C = PC[i];
	float th = B.z * t + B.w;
	float th2 = C.y * t + C.z;
	vec2 l = vec2(A.z * cos(th), A.w * sin(PK[i] * th));
	float cr = cos(C.w);
	float sr = sin(C.w);
	vec2 q = vec2(l.x * cr - l.y * sr, l.x * sr + l.y * cr);
	q += C.x * vec2(cos(th2), sin(th2 * 1.31 + 0.7));
	float y = B.x + B.y * sin(2.0 * th + C.z) + 0.02 * sin(th2 * 2.7);
	return vec3(A.x + q.x, y, A.y + q.y);
}
// How far aeroplane i has gone over to the chase at chase time ct: in one after another, out the same way.
float chase_w(int i, float ct) {
	float s = ct - float(i) * CHASE_STAGGER;
	return smoothstep(0.0, CHASE_IN, s) * (1.0 - smoothstep(chase_len, chase_len + CHASE_OUT, s));
}
// Round and round over the angel's head (c: its feet in the model's space), each on its own ring and height, kept
// clear of the walls and under the tie beams.
vec3 orbit(int i, float t, vec3 c) {
	float fi = float(i);
	float rad = 0.8 + 0.11 * fi;
	float a = -(1.45 - 0.07 * fi) * t + fi * 1.047;
	float y = clamp(c.y + 1.2 + 0.16 * fi + 0.07 * sin(t * 1.9 + fi * 2.3), BOX_LO.y + 1.1, BOX_HI.y - 0.42);
	vec2 m = clamp(c.xz, BOX_LO.xz + rad + 0.25, BOX_HI.xz - rad - 0.25);
	return vec3(m.x + rad * cos(a), y, m.y + rad * sin(a));
}
// The aeroplane's place at t: its flight, or (part way) the chase. ch: the angel in the model's space (xyz) and
// chase time minus now (w: the chase time of a moment t is t + ch.w).
vec3 fly(int i, float t, vec4 ch) {
	vec3 p = path(i, t);
	if (ch.w < -100000.0) {
		return p;
	}
	float w = chase_w(i, t + ch.w);
	return w > 0.0 ? mix(p, orbit(i, t, ch.xyz), w) : p;
}
// chase_at in the model's space, and the offset fly() wants (idle, or the angel not in this school: far below
// anything TIME can make it, so no chase)
vec4 chase_here(mat4 model, float now) {
	if (chase_t < -100.0) {
		return vec4(0.0, 0.0, 0.0, -1000000.0);
	}
	vec3 c = (inverse(model) * vec4(chase_at, 1.0)).xyz;
	bool inside = all(greaterThan(c, BOX_LO)) && all(lessThan(c, BOX_HI));
	return vec4(c, (chase_t > -100.0 && inside) ? chase_t - now : -1000000.0);
}
// where the aeroplane is at t, which way it flies (f), its right (r) and up (u), banked into its turns
void frame(int i, float t, vec4 ch, out vec3 p, out vec3 f, out vec3 r, out vec3 u) {
	float e = 0.05;
	vec3 pa = fly(i, t - e, ch);
	vec3 pb = fly(i, t + e, ch);
	p = fly(i, t, ch);
	f = normalize(pb - pa);
	vec3 acc = (pa + pb - 2.0 * p) / (e * e);
	r = normalize(cross(f, vec3(0.0, 1.0, 0.0)));
	u = cross(r, f);
	float b = clamp(dot(acc, r) * 0.45, -0.9, 0.9) + 0.07 * sin(t * 3.3 + float(i) * 1.7);
	vec3 r2 = r * cos(b) - u * sin(b);
	u = u * cos(b) + r * sin(b);
	r = r2;
}
"""


static func _planes_code() -> String:
	return """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform bool detail = true;
uniform bool still = false;
uniform float clock = -1.0;   // (a preview tool sets the time; the game leaves it at -1: TIME)
varying vec3 loc;
varying float kind;
varying float life;
varying float pid;
""" + HASH + _flight_code() + """
void vertex() {
	kind = COLOR.a;
	loc = VERTEX;
	pid = UV2.x;
	life = 0.0;
	if (!still) {
		int i = int(UV2.x + 0.5);
		float t = clock >= 0.0 ? clock : TIME;
		vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
		vec4 ch = chase_here(MODEL_MATRIX, t);
		vec3 p; vec3 f; vec3 r; vec3 u;
		if (kind > 0.9) {
			// the paper: its own frame carried along the flight (nose toward -z)
			frame(i, t, ch, p, f, r, u);
			VERTEX = p + r * loc.x + u * loc.y - f * loc.z;
			NORMAL = normalize(r * NORMAL.x + u * NORMAL.y - f * NORMAL.z);
		} else if (kind > 0.6) {
			// the flame: a card standing up and trailing back off the burning tail, turned to face you
			frame(i, t, ch, p, f, r, u);
			vec3 c = p - f * 0.1 + u * 0.004;
			vec3 a = normalize(-f * 0.9 + vec3(0.0, 1.0, 0.0));
			vec3 view = normalize(cam - c);
			vec3 b = normalize(cross(a, view) + vec3(0.0001));
			float h = 0.082 * (1.0 + 0.12 * sin(t * 9.0 + float(i) * 2.0));
			VERTEX = c + b * (UV.x - 0.5) * 0.058 + a * ((1.0 - UV.y) * h - 0.012);
			NORMAL = view;
		} else {
			// a spark: let go from the tail a moment ago (where the aeroplane was then), drifting and dying
			life = fract(t * 1.15 + UV2.y);
			float lag = life * 0.85;
			frame(i, t - lag, ch, p, f, r, u);
			vec3 drift = (COLOR.rgb - 0.5) * vec3(0.3, 0.12, 0.3) + vec3(0.0, -0.12, 0.0) * life;
			vec3 c = p - f * 0.11 + drift * life;
			vec3 view = normalize(cam - c);
			vec3 bx = normalize(cross(vec3(0.0, 1.0, 0.0), view));
			vec3 by = cross(view, bx);
			float s = 0.014 * (1.0 - life * 0.75);
			VERTEX = c + (bx * (UV.x - 0.5) + by * (0.5 - UV.y)) * s;
			NORMAL = view;
		}
	}
}
void fragment() {
	vec3 col = vec3(0.0);
	vec3 emit = vec3(0.0);
	float rough = 0.95;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	if (kind > 0.9) {
		// paper: ruled lines, a margin, browned then charred toward the tail and eaten away behind a glowing edge
		vec3 seen = COLOR.rgb;
		float d = 0.07 + 0.014 * vn(vec2(loc.x * 55.0 + pid * 7.0, loc.y * 40.0)) + 0.006 * sin(TIME * 2.0 + pid) - loc.z;
		if (d < 0.0) { discard; }
		col = seen;
		if (detail) {
			float rule = 1.0 - smoothstep(0.0, 0.0009, abs(fract(loc.x / 0.008 + 0.5) - 0.5) * 0.008);
			col = mix(col, vec3(0.55, 0.68, 0.9), rule * 0.45 * step(0.003, abs(loc.x)));
			float margin = 1.0 - smoothstep(0.0, 0.0012, abs(abs(loc.x) - 0.055));
			col = mix(col, vec3(0.9, 0.35, 0.35), margin * 0.5);
		}
		col = mix(col, vec3(0.45, 0.28, 0.12), smoothstep(0.045, 0.018, d) * 0.8);
		col = mix(col, vec3(0.04, 0.03, 0.03), smoothstep(0.02, 0.008, d));
		float glow = smoothstep(0.007, 0.0, d) * (0.8 + 0.2 * sin(TIME * 13.0 + loc.x * 90.0));
		emit = vec3(1.0, 0.38, 0.08) * glow * 3.0;
		col = mix(col, vec3(1.0, 0.45, 0.1), glow);
	} else if (kind > 0.6) {
		// a little flame (u across, v down), licking and swaying
		float y = 1.0 - UV.y;
		float x = (UV.x - 0.5) * 2.0;
		float sway = sin(TIME * 8.0 + pid * 3.1) * 0.14 * y + sin(TIME * 14.0 + pid * 1.3) * 0.06 * y;
		x -= sway;
		float wid = sqrt(max(y, 0.0)) * pow(max(1.0 - y, 0.0), 0.8) * 1.5;
		float fl = 1.0 - smoothstep(wid * 0.75, wid, abs(x));
		fl *= smoothstep(0.0, 0.06, y);
		if (fl < 0.25) { discard; }
		float core = (1.0 - smoothstep(wid * 0.1, wid * 0.55, abs(x))) * (1.0 - smoothstep(0.15, 0.7, y));
		col = mix(vec3(1.0, 0.3, 0.05), vec3(1.0, 0.88, 0.45), core);
		emit = col * 2.2;
		rough = 1.0;
	} else {
		// a spark: a hot dot, fading
		float r = length(UV - 0.5) * 2.0;
		if (r > 1.0 - life * 0.3) { discard; }
		col = mix(vec3(1.0, 0.85, 0.4), vec3(1.0, 0.3, 0.05), life);
		emit = col * 3.0 * (1.0 - life * 0.8);
		rough = 1.0;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.2;
}
"""


static func _smoke_code() -> String:
	return """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;
uniform bool detail = true;
uniform bool still = false;
uniform float clock = -1.0;   // (a preview tool sets the time; the game leaves it at -1: TIME)
varying float back;
varying float when;
""" + HASH + _flight_code() + """
void vertex() {
	back = UV2.y;
	when = TIME;
	if (!still) {
		int i = int(UV2.x + 0.5);
		float lag = back * 0.9;
		float now = clock >= 0.0 ? clock : TIME;
		when = now - lag;
		vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
		vec3 p; vec3 f; vec3 r; vec3 u;
		frame(i, when, chase_here(MODEL_MATRIX, now), p, f, r, u);
		vec3 c = p - f * 0.115 + vec3(0.0, 0.2 * lag + 0.03, 0.0);
		vec3 view = normalize(cam - c);
		vec3 side = normalize(cross(f, view) + vec3(0.0001));
		float w = 0.016 + 0.09 * back;
		VERTEX = c + side * (UV.x - 0.5) * w;
		NORMAL = view;
	}
}
void fragment() {
	float across = abs(UV.x - 0.5) * 2.0;
	float puff = 0.55 + 0.45 * vn(vec2(when * 4.0, UV.x * 2.5));
	float a = pow(max(1.0 - back, 0.0), 1.4) * (1.0 - across * across) * puff * smoothstep(0.0, 0.08, back);
	ALBEDO = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	ALPHA = clamp(a * 0.85, 0.0, 1.0);
	ROUGHNESS = 1.0;
}
"""


# The letterbox's tongue: in the slot most of the time; now and then (a slot of TONGUE_SLOT seconds, about half of
# them) it darts out, flickers its tip up and down with the fork spread, slips back in, and often does it twice. The
# clock is TIME (no network traffic: nothing depends on it), offset by where the building stands so two schools don't
# flick together. Retracted, every point slides back along the axis and stops in the root's plane, behind the gape.
const TONGUE_SLOT := 4.3

static func _tongue_code() -> String:
	return ("""
shader_type spatial;
render_mode diffuse_burley, cull_back;
uniform bool detail = true;
uniform bool still = false;
uniform float clock = -1.0;   // (a preview tool sets the time; the game leaves it at -1: TIME)
const float LEN = %f;
const float FORK = %f;
const float SLOT = %f;
varying float along;
uint ih(uint h) { h = (h ^ (h >> 16u)) * 2246822519u; h = (h ^ (h >> 13u)) * 3266489917u; return h ^ (h >> 16u); }
float hf(uint h) { return float(ih(h) & 16777215u) / 16777216.0; }
""" % [TONGUE_LEN, TONGUE_FORK, TONGUE_SLOT]) + """
void vertex() {
	along = UV2.x;
	if (!still) {
		vec3 ax = normalize(vec3(UV.x, 0.0, UV.y));
		vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), ax));
		float a = UV2.x;
		float tine = UV2.y;
		// this building's own offset on the clock (a whole-number hash of where it stands)
		vec3 w = MODEL_MATRIX[3].xyz;
		uint seed = uint(int(floor(w.x * 4.0)) * 73856093) ^ uint(int(floor(w.z * 4.0)) * 19349663);
		float t = (clock >= 0.0 ? clock : TIME) + hf(seed) * 97.0;
		float n = floor(t / SLOT);
		float f = t - n * SLOT;                                  // seconds into this slot
		uint hn = uint(int(n)) * 2654435761u ^ seed;
		float go = step(0.45, hf(hn));                           // about half the slots
		float twice = step(0.35, hf(hn + 17u));
		float e1 = smoothstep(0.0, 0.07, f) * (1.0 - smoothstep(0.38, 0.46, f));
		float e2 = twice * smoothstep(0.6, 0.67, f) * (1.0 - smoothstep(0.95, 1.03, f));
		float e = go * max(e1, e2);                              // 0 in the slot, 1 all the way out
		float held = go * max(smoothstep(0.05, 0.1, f) * (1.0 - smoothstep(0.34, 0.4, f)), e2 * smoothstep(0.66, 0.72, f) * (1.0 - smoothstep(0.92, 0.97, f)));
		// slide back along the axis, stopping in the root's plane (behind the gape)
		float an = max(a - LEN * (1.0 - e), 0.0);
		vec3 p = VERTEX + ax * (an - a);
		// the flicker: the far part of the tongue whips up and down while it is held out
		float u = clamp(an / LEN, 0.0, 1.0);
		float wave = sin(f * 62.0 - u * 2.5) * 0.65 + sin(f * 41.0 + 1.3) * 0.35;
		p.y += held * wave * 0.011 * u * u;
		// the fork parts while it flickers, closes to go in and out
		float fork = max(an - FORK, 0.0);
		p += side * tine * fork * (0.08 + 0.36 * held);
		VERTEX = p;
	}
}
void fragment() {
	// wet and dark red, darkening along the tines to near black at the tips
	vec3 col = COLOR.rgb * mix(1.0, 0.55, smoothstep(FORK, LEN, along));
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.28;
	SPECULAR = 0.55;
}
"""


# Chalk on the floorboards: dusty, broken by the boards' grain, heavier down the middle of a stroke.
# The burning runes (Ted, Dec 14): the glyph's core glows like a coal, a softer glow round it, a scorched patch under
# both. It breathes slowly (about one swell every 7 s, never under 55%) and a faint warmth creeps along the strokes,
# slower still: nothing flashes. Its own place shifts its breath, so two runes don't swell together.
const RUNE_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_lambert, specular_disabled, shadows_disabled;
uniform bool detail = true;
uniform bool still = false;
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
varying vec3 wp;
""" + HASH + """
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec4 m = texture(tex, UV);
	float t = still ? 0.0 : TIME;
	float breath = 0.775 + 0.225 * sin(t * 0.9 + dot(wp, vec3(1.3, 0.7, 2.1)));
	float crawl = detail ? 0.82 + 0.18 * vn(UV2 * 7.0 + vec2(t * 0.25, -t * 0.18)) : 0.9;
	float heat = m.r * breath * crawl;
	vec3 hot = mix(vec3(0.85, 0.16, 0.03), vec3(1.0, 0.78, 0.36), smoothstep(0.35, 0.95, heat));
	vec3 soot = vec3(0.045, 0.03, 0.025);
	vec3 col = mix(soot, hot, m.r);
	vec3 emit = hot * heat * 2.6 + vec3(1.0, 0.3, 0.06) * m.g * m.g * breath * 0.9;
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	// (the scorch fades out well inside the card, so its square never shows)
	vec2 e2 = min(UV2, 1.0 - UV2);
	float inside = smoothstep(0.0, 0.2, min(e2.x, e2.y)) * (1.0 - smoothstep(0.42, 0.5, length(UV2 - 0.5)));
	ALPHA = clamp(max(m.b * 0.8 * inside, max(m.r, m.g * 0.7)), 0.0, 1.0);
	ROUGHNESS = 1.0;
}
"""

const CHALK_SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_back;
uniform bool detail = true;
varying vec3 wp;
""" + HASH + """
void vertex() { wp = VERTEX; }
void fragment() {
	float across = abs(UV.y * 2.0 - 1.0);
	float press = vn(vec2(UV.x * 9.0, wp.x * 3.0 + wp.z * 5.0));
	float grain = vn(wp.xz * vec2(70.0, 260.0));
	float tooth = vn(wp.xz * 400.0);
	float px = fwidth(wp.x * 400.0) + fwidth(wp.z * 400.0);
	tooth = mix(tooth, 0.5, clamp(px * 0.5, 0.0, 1.0));
	float cover = (1.0 - across * across * across) * (0.6 + 0.5 * press);
	float keep = detail ? cover - 0.32 - 0.25 * tooth - 0.2 * grain : cover - 0.3;
	if (keep < 0.0) { discard; }
	vec3 col = COLOR.rgb * (0.82 + 0.18 * smoothstep(0.0, 0.35, keep));
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
}
"""


# The bust's plaster: smooth, matt with a little sheen, a faint even grain (no blotches), grime (vertex alpha)
# settled in the creases and dust lying on whatever faces up.
const PLASTER_SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_back;
uniform bool detail = true;
varying vec3 lp;
""" + HASH + """
void vertex() { lp = VERTEX; }
void fragment() {
	vec3 col = COLOR.rgb;
	float grime = COLOR.a;
	if (detail) {
		float grain = vn(lp.xz * 140.0 + lp.y * 90.0) * 0.5 + vn(lp.xy * 33.0 + lp.z * 21.0) * 0.5;
		col *= 0.975 + 0.05 * grain;
		grime *= 0.8 + 0.4 * vn(lp.xy * 60.0 + lp.z * 40.0);
	}
	col = mix(col, col * vec3(0.5, 0.46, 0.41), clamp(grime, 0.0, 1.0) * 0.8);
	float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	col *= mix(0.62, 1.0, smoothstep(-0.85, 0.35, up));     // light comes from above: what faces down is in shade
	col = mix(col, vec3(0.78, 0.76, 0.72), smoothstep(0.55, 0.95, up) * 0.35);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.78;
	SPECULAR = 0.3;
}
"""
