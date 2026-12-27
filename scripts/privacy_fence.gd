# The privacy fence (Dec 22): the ground kind "edge_privacy", an edging (ground_block.gd EDGINGS) as tall as a person, pulled
# out to any length and round straight, mitered and curved corners like the others (editor_run.gd, run_bend.gd).
#   "style": which of STYLES in which of WOODS (style * WOODS.size() + wood; Creative picks the two apart). A color takes the
#   place of the wood's own. Its size is x the run, y the top of the post caps, z how thick a post cap is.
#
# How it stands: posts at both ends and about every BAY between, spread evenly, so none is ever cut however it is pulled. Each
# bay is boards, rails and trim, every one modeled. The nice side is its +z; the rails show on the other.
# Joints: a post stands right ON each end of a piece, half of it past the end. Where two pieces meet both have one there, and
# the one at a piece's -x end is a hair smaller, so it is inside the other and never flickers against it. At a mitre the posts
# are turned to the seam, or half way between (`_corner`), so one square post makes the corner.
# On hills every post and board stays upright and the rails follow the land (`lay`, for drape.gd); the solid goes with them.
#
# Not bent by run_bend.gd's warp_parts, as every other edging is: posts and boards are stiff, and upright on a slope. Its
# section lines are used all the same, so what is drawn and what is solid turn on the same lines.
extends RefCounted

const RunBend = preload("res://scripts/run_bend.gd")
const WoodGrain = preload("res://scripts/wood_grain.gd")

const KIND := "edge_privacy"
const STYLES := ["Framed boards", "Dog-eared boards", "Shadowbox", "Horizontal slats", "Lattice top"]
const WOODS := ["cedar", "weathered gray", "dark stain", "white paint", "new pine"]
const FRAMED := 0
const EARED := 1
const SHADOW := 2
const SLATS := 3
const LATTICE := 4

# (first guesses, all of them; metres, for a fence DEFAULT.y tall and DEFAULT.z thick)
const DEFAULT := Vector3(4.8, 2.0, 0.17)
const BAY := 2.4              # between posts, about
const BAY_TURN := 50.0        # degrees: a curve has a post at least this often
const POST := 0.0625          # half a post
const RAIL := 0.056           # half the thickness of the panels, at their thickest
const CAP := 0.075            # the post's cap, up from the top of the post
const PROUD := 0.075          # how far a post stands up past the panels, to the foot of its cap
const BOARD := 0.138          # a board and its gap
const GROOVE := 0.004         # the gap
const IN := 0.003             # how far the outer boards go into the posts
const BURY := 0.02            # ...and the rails
const NEST := 0.97            # the size of the post at a -x end beside the one it may stand inside...
const NEST_LOW := 0.9996      # ...and its height: hardly less, or the slopes under its cap come level with the other's
const MOST_THICK := 0.6
const LAND_STEP := 0.2        # on hills the rails may be cut this often...
const LAND_OFF := 0.004       # ...where the land bends more than this
const DEEP := 0.14            # ...and everything goes this far into the ground

const COLORS := [Color(0.80, 0.505, 0.245), Color(0.60, 0.585, 0.555), Color(0.335, 0.205, 0.13), Color(0.93, 0.925, 0.90), Color(0.87, 0.735, 0.50)]


static func styles() -> Array:
	var out := []
	for s: String in STYLES:
		for w: String in WOODS:
			out.append("%s, %s" % [s, w])
	return out


# (Creative's chooser, editor.gd _piece_parts)
static func parts_of() -> Array:
	return [["Fence", STYLES.duplicate()], ["Wood", WOODS.map(func(w: String) -> String: return w.substr(0, 1).to_upper() + w.substr(1))]]


# (GroundBlock.fit) As thick as it makes sense to be.
static func fit(size: Vector3) -> Vector3:
	if size.x < size.z:
		return Vector3(minf(size.x, MOST_THICK), size.y, size.z)
	return Vector3(size.x, size.y, minf(size.z, MOST_THICK))


# ---- the plan: where everything goes ----

class Plan:
	var style := 0
	var wood := 0
	var length := 4.8
	var tall := 2.0
	var f := 1.0             # its thickness beside the usual
	var k := 1.0             # a low fence has thinner rails and caps
	var top := 1.85          # of the panels
	var line: RunBend.Warp   # the line it runs along
	var cuts := [0.0, 0.0]   # radians: the way its ends' seams lean
	var posts := PackedFloat32Array()
	var g := Callable()      # the land under a point (x, z) of the piece, beside that under its middle; none: flat
	var deep := 0.0
	var _cut := {}

	func at(s: float, z := 0.0) -> Vector2:
		return line.at(line.seg(s), s, z)

	func way(s: float) -> float:
		var i := line.seg(s)
		return lerpf(line.turn[i], line.turn[i + 1], clampf((s - line.s[i]) / (line.s[i + 1] - line.s[i]), 0.0, 1.0))

	# Where a beam from s0 to s1 is cut: where the line turns, and where the land does.
	func stations(s0: float, s1: float) -> Array:
		var key := Vector2(s0, s1)
		if _cut.has(key):
			return _cut[key]
		var must := [s0]
		for v in line.s:
			if v > s0 + 0.002 and v < s1 - 0.002:
				must.append(v)
		must.append(s1)
		if g.is_valid():
			var out := []
			for i in must.size() - 1:
				var n := ceili((must[i + 1] - must[i]) / LAND_STEP)
				var fine := range(n + 1).map(func(j: int) -> float: return lerpf(must[i], must[i + 1], float(j) / n))
				var high := fine.map(ground)
				var from := 0
				out.append(fine[0])
				for j in range(2, n + 1):
					for l in range(from + 1, j):
						if absf(high[l] - lerpf(high[from], high[j], float(l - from) / (j - from))) > LAND_OFF:
							from = j - 1
							out.append(fine[from])
							break
			out.append(s1)
			must = out
		_cut[key] = must
		return must

	func ground(s: float) -> float:
		if g.is_null():
			return 0.0
		var p := at(s)
		return g.call(p.x, p.y)


# `bent`: run_bend.gd's sections, or none for a straight run.
static func plan(length: float, tall: float, thick: float, variant: int, bent: Array, g := Callable()) -> Plan:
	var p := Plan.new()
	variant = clampi(variant, 0, STYLES.size() * WOODS.size() - 1)
	p.style = variant / WOODS.size()
	p.wood = variant % WOODS.size()
	p.length = length
	p.tall = tall
	p.f = clampf(thick / DEFAULT.z, 0.3, MOST_THICK / DEFAULT.z)
	p.k = clampf(tall / DEFAULT.y, 0.12, 1.0)
	p.top = tall - (CAP + PROUD) * p.k
	var bend := 0.0
	if not bent.is_empty():
		bend = rad_to_deg(float(bent[-1][3]) - float(bent[0][3]))
		for i in 2:
			var e: Array = bent[-i]
			p.cuts[i] = atan((e[2] as Vector2).dot(Vector2(cos(e[3]), sin(e[3]))))
	p.line = RunBend.Warp.new(RunBend.sections(length, thick, bend))
	var n := maxi(1, maxi(roundi(length / BAY), ceili(absf(bend) / BAY_TURN - 0.01)))
	for i in n + 1:
		p.posts.append(-length * 0.5 + length * i / n)
	p.g = g
	p.deep = 0.0 if g.is_null() else DEEP
	return p


# How far the post at an end is turned from the run, so that the one of the piece it meets there stands just the same: square
# to the seam or half way between, whichever is nearer the run.
static func _corner(cut: float) -> float:
	return -cut if absf(rad_to_deg(cut)) < 22.6 else signf(cut) * PI * 0.25 - cut


# ---- what it is solid as ----

# The panels in one length per section of the line (shorter on hills), and a box a post: [[shape, its place], ...].
static func solids(p: Plan) -> Array:
	var out := []
	var cuts := []
	for i in p.line.s.size() - 1:
		var a := p.line.s[i]
		var b := p.line.s[i + 1]
		var n := 1 if p.g.is_null() else maxi(1, ceili((b - a) / 0.5))
		for j in n:
			cuts.append(lerpf(a, b, float(j) / n))
	cuts.append(p.line.s[p.line.last + 1])
	var h := RAIL * p.f
	for i in cuts.size() - 1:
		var pts := PackedVector3Array()
		for s: float in [cuts[i], cuts[i + 1]]:
			var y := p.ground(s)
			for z: float in [-h, h]:
				var q := p.at(s, z)
				pts.append(Vector3(q.x, y - p.deep, q.y))
				pts.append(Vector3(q.x, y + p.top, q.y))
		var c := ConvexPolygonShape3D.new()
		c.points = pts
		out.append([c, Transform3D.IDENTITY])
	var box := BoxShape3D.new()
	box.size = Vector3(POST * p.f * 2.0, p.tall - 0.03 * p.k + p.deep, POST * p.f * 2.0)
	for i in p.posts.size():
		var t := _post_at(p, i)
		out.append([box, Transform3D(t.basis.orthonormalized(), t.origin + Vector3(0, box.size.y * 0.5 - p.deep, 0))])
	return out


static func _post_at(p: Plan, i: int) -> Transform3D:
	var s := p.posts[i]
	var turn := p.way(s)
	var size := 1.0
	var high := 1.0
	if i == 0:
		turn += _corner(p.cuts[0])
		size = NEST
		high = NEST_LOW
	elif i == p.posts.size() - 1:
		turn += _corner(p.cuts[1])
	var q := p.at(s)
	return Transform3D(Basis(Vector3.UP, -turn).scaled_local(Vector3(size, high, size)), Vector3(q.x, p.ground(s), q.y))


# ---- drawing ----

# Everything drawn: [[mesh or MultiMesh, material, shadows, (a mesh) its place], ...] as ground_block.gd _add_parts takes it.
static func parts(p: Plan, color: Color, quality: int, turn := Basis()) -> Array:
	var b := timber(p)
	var mat := material("%d|%s|%s|%d" % [p.wood, (COLORS[p.wood] if color.is_equal_approx(Color.WHITE) else color).to_html(false),
			",".join(_nails(p).map(func(y: float) -> String: return "%.3f" % y)), mini(quality, 1)])
	var on := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var out := []
	for name: String in b.sets:
		var e: Array = b.sets[name]
		if not (e[1] as Array).is_empty():
			out.append([_multi(e[0], e[1], e[2], e[3], turn), mat, on])
	if not b.beams.v.is_empty():
		out.append([b.beams.mesh(), mat, on, Transform3D(turn, Vector3.ZERO)])
	return out


# Every post, board and beam of it, where it stands. (The same dice for every wood: a fence repainted is the same fence.)
static func timber(p: Plan) -> Build:
	var b := Build.new()
	b.p = p
	b.rng = RandomNumberGenerator.new()
	b.rng.seed = hash("fence|%.2f|%.2f|%d" % [p.length, p.tall, p.style])
	b.beams = Faces.new()
	_posts(b)
	for i in p.posts.size() - 1:
		var s0 := p.posts[i] + POST * p.f
		var s1 := p.posts[i + 1] - POST * p.f
		if s1 - s0 > 0.03:
			_bay(b, s0, s1)
	return b


# What is being built: things there are many of, each a mesh and where they stand; and the beams, all one mesh.
class Build:
	var p: Plan
	var rng: RandomNumberGenerator
	var beams: Faces
	var sets := {}      # name -> [mesh, [Transform3D], [Color], [Color: where in the grain it starts (x, y), 1 if it is nailed, how stretched]]

	func one(name: String, make: Callable, xf: Transform3D, tone: Color, more: Color) -> void:
		if not sets.has(name):
			sets[name] = [make.call(), [], [], []]
		var e: Array = sets[name]
		e[1].append(xf)
		e[2].append(tone)
		e[3].append(more)

	# A board's own shade: most alike, one now and then much darker or paler.
	func tone() -> Color:
		var odd := rng.randf()
		var v := rng.randf_range(0.93, 1.05) * (rng.randf_range(0.76, 0.86) if odd < 0.14 else (rng.randf_range(1.05, 1.12) if odd > 0.88 else 1.0))
		var warm := rng.randf_range(-0.03, 0.03)
		return Color(v * (1.0 + warm), v, v * (1.0 - warm * 1.6))

	func grain(stretch := 1.0, nailed := false) -> Color:
		return Color(rng.randf_range(0.0, 30.0), rng.randf_range(0.0, 8.0), 1.0 if nailed else 0.0, stretch)

	# An upright board `w` wide with its middle `s` along, on a layer `z` out from the middle.
	func board(name: String, make: Callable, s: float, w: float, usual: float, z: float, tall := 1.0) -> void:
		var a := p.at(s - w * 0.5, z)
		var c := p.at(s + w * 0.5, z)
		var along := (c - a) / w
		var rise := (p.ground(s + w * 0.5) - p.ground(s - w * 0.5)) / w
		var bx := Vector3(along.x, rise, along.y) * (w / usual)
		var bz := Vector3(-along.y, 0, along.x).normalized()
		var m := (a + c) * 0.5
		one(name, make, Transform3D(Basis(bx, Vector3(0, tall, 0), bz), Vector3(m.x, p.ground(s), m.y)), tone(), grain(1.0, name != "stile"))

	# A length of timber along the run from s0 to s1; `prof` its section, Vector2(z, y).
	func beam(prof: PackedVector2Array, s0: float, s1: float, col := Color(0, 0, 0, 0)) -> void:
		var c := tone() if col.a == 0.0 else col
		c.a = 1.0
		beams.sweep(p, prof, s0, s1, c, Vector2(rng.randf_range(0.0, 30.0), rng.randf_range(0.0, 8.0)))


# Where the nails go, up from the ground: through the boards into the rails (three heights; 0: none, framed boards sit in
# their trim).
static func _nails(p: Plan) -> Array:
	return _rails(p) if p.style in [EARED, SHADOW] else [0.0, 0.0, 0.0]


static func _rails(p: Plan) -> Array:
	return [0.24 * p.k, p.top * 0.52, p.top - 0.24 * p.k]


static func _posts(b: Build) -> void:
	var p := b.p
	var flat := p.style == SLATS
	for i in p.posts.size():
		var end := i == 0 or i == p.posts.size() - 1
		# (two posts share a joint: those at the ends are all alike, so nobody can tell)
		var tone := Color(0.93, 0.9, 0.87) if end else b.tone().lerp(Color(0.93, 0.9, 0.87), 0.6)
		b.one("post", _post_mesh.bind(p.tall, p.f, p.k, flat, p.deep), _post_at(p, i), tone, Color(3.0, 1.0, 0.0, 1.0) if end else b.grain())


static func _bay(b: Build, s0: float, s1: float) -> void:
	var p := b.p
	var f := p.f
	var k := p.k
	var top := p.top
	var under := -p.deep
	var a := s0 - BURY * f
	var c := s1 + BURY * f
	match p.style:
		FRAMED, LATTICE:
			var high := top
			if p.style == LATTICE:
				high = top - minf(0.42 * k, top * 0.32)
				_lattice(b, s0, s1, high, top)
			b.beam(_section(high - 0.028 * k, high, -RAIL * f, RAIL * f, 0.005), a, c)                    # the rail on top, flat
			b.beam(_section(high - 0.122 * k, high - 0.022 * k, 0.005 * f, 0.034 * f, 0.004), a, c)       # the trim under it...
			b.beam(_section(high - 0.122 * k, high - 0.022 * k, -0.046 * f, -0.005 * f, 0.004), a, c)
			b.beam(_section(under, 0.118 * k, 0.005 * f, 0.034 * f, 0.006), a, c)                         # ...and along the foot
			b.beam(_section(under, 0.118 * k, -0.046 * f, -0.005 * f, 0.004), a, c)
			if high > 0.9:
				b.beam(_section(high * 0.52 - 0.044 * k, high * 0.52 + 0.044 * k, -0.046 * f, -0.005 * f, 0.004), a, c)   # a rail behind
			b.beam(_section(0.03 * k, high - 0.03 * k, -0.003 * f, 0.003 * f, 0.0), a, c, Color(0.3, 0.27, 0.25))         # the boards' tongues, dark in the grooves
			_boards(b, "board", s0 - IN, s1 + IN, BOARD, 0.0, 0.0195 * f, 0.03 * k + under, high - 0.012 * k, 0.0)
		EARED:
			for y: float in _rails(p):
				b.beam(_section(y - 0.044 * k, y + 0.044 * k, -RAIL * f, -0.0165 * f, 0.004), a, c)
			# the boards behind cover the gaps between the ones in front
			var n := maxi(1, roundi((s1 - s0 + 2.0 * IN - BOARD) / 0.2))
			var step := (s1 - s0 + 2.0 * IN - BOARD) / n
			for i in n:
				b.board("behind", _plate.bind(BOARD, under, top - 0.014 * k, 0.016 * f, 0.003, 0.034 * k), s0 - IN + BOARD * 0.5 + (i + 0.5) * step, BOARD, BOARD, -0.009 * f, b.rng.randf_range(0.994, 1.0))
			for i in n + 1:
				b.board("front", _plate.bind(BOARD, under, top, 0.018 * f, 0.003, 0.034 * k), s0 - IN + BOARD * 0.5 + i * step, BOARD, BOARD, 0.0095 * f + b.rng.randf_range(-0.0006, 0.0006), b.rng.randf_range(0.994, 1.0))
		SHADOW:
			for y: float in _rails(p):
				b.beam(_section(y - 0.044 * k, y + 0.044 * k, -0.017 * f, 0.017 * f, 0.004), a, c)
			b.beam(_section(top - 0.028 * k, top, -RAIL * f, RAIL * f, 0.005), a, c)
			var n := maxi(1, roundi((s1 - s0 + 2.0 * IN - BOARD) / 0.224))
			var step := (s1 - s0 + 2.0 * IN - BOARD) / n
			var make := _plate.bind(BOARD, under, top - 0.012 * k, 0.018 * f, 0.003, 0.0)
			for i in n + 1:   # (no two neighbors quite as high: on a tight curve their tops cross)
				b.board("board", make, s0 - IN + BOARD * 0.5 + i * step, BOARD, BOARD, 0.0255 * f + b.rng.randf_range(-0.0006, 0.0006), 1.0 - 0.0004 * (i % 3))
			for i in n:
				b.board("board", make, s0 - IN + BOARD * 0.5 + (i + 0.5) * step, BOARD, BOARD, -0.0255 * f + b.rng.randf_range(-0.0006, 0.0006), 0.9988 - 0.0004 * (i % 3))
		SLATS:
			b.beam(_section(top - 0.03 * k, top, -0.042 * f, 0.046 * f, 0.004), a, c)
			var n := clampi(roundi((top - 0.03 * k) / 0.15), 1, 40)
			var step := (top - 0.03 * k) / n
			for i in n:
				var z := 0.02 * f + b.rng.randf_range(-0.0008, 0.0008)
				b.beam(_section(i * step + (under if i == 0 else 0.0), (i + 1) * step - minf(0.012, step * 0.2), z - 0.01 * f, z + 0.01 * f, 0.003), a, c)
			var wide := 0.05
			var stiles := [s0 + wide * 0.5 - IN, (s0 + s1) * 0.5, s1 - wide * 0.5 + IN] if s1 - s0 > 0.6 else [(s0 + s1) * 0.5]
			for s: float in stiles:   # (what the slats are screwed to, behind)
				b.board("stile", _plate.bind(wide, under, top - 0.02 * k, 0.044 * f, 0.004, 0.0), s, wide, wide, -0.0115 * f)


# Boards edge to edge from s0 to s1, none quite as wide as the next.
static func _boards(b: Build, name: String, s0: float, s1: float, about: float, z: float, thick: float, y0: float, y1: float, ear: float) -> void:
	var n := maxi(1, roundi((s1 - s0) / about))
	var step := (s1 - s0) / n
	var make := _plate.bind(about - GROOVE, y0, y1, thick, 0.0035, ear)
	var from := s0
	for i in n:
		var to := s1 if i == n - 1 else s0 + step * (i + 1) + b.rng.randf_range(-0.05, 0.05) * step
		b.board(name, make, (from + to) * 0.5, to - from - GROOVE, about - GROOVE, z + b.rng.randf_range(-0.0008, 0.0008))
		from = to


# Crossed laths between the rail at `low` and the one at `top`.
static func _lattice(b: Build, s0: float, s1: float, low: float, top: float) -> void:
	var p := b.p
	var f := p.f
	var k := p.k
	var a := s0 - BURY * f
	var c := s1 + BURY * f
	b.beam(_section(top - 0.03 * k, top, -RAIL * f, RAIL * f, 0.005), a, c)
	for side: float in [1.0, -1.0]:   # (a strip along each edge of it, front and back)
		b.beam(_mirror(_section(top - 0.075 * k, top - 0.024 * k, 0.0085 * f, 0.03 * f, 0.004), side), a, c)
		b.beam(_mirror(_section(low - 0.008 * k, low + 0.036 * k, 0.0085 * f, 0.03 * f, 0.004), side), a, c)
	var y0 := low + 0.012 * k
	var y1 := top - 0.045 * k
	var h := y1 - y0
	if h < 0.05:
		return
	var step := 0.128
	var mid := (a + c) * 0.5
	var n := ceili((c - a + h) / step / 2.0) + 1
	for lean: float in [1.0, -1.0]:
		for i in range(-n, n + 1):
			# where its middle line crosses the panel, corner to corner at 45 degrees
			var x := mid + i * step
			var lo := 0.0
			var hi := h
			if lean > 0.0:
				lo = maxf(0.0, a - (x - h * 0.5))
				hi = minf(h, c - (x - h * 0.5))
			else:
				lo = maxf(0.0, (x + h * 0.5) - c)
				hi = minf(h, (x + h * 0.5) - a)
			if hi - lo < 0.03:
				continue
			var from := x + lean * (lo - h * 0.5)
			var to := x + lean * (hi - h * 0.5)
			var z := 0.0045 * f * lean
			var q0 := p.at(from, z)
			var q1 := p.at(to, z)
			var v0 := Vector3(q0.x, y0 + lo + p.ground(from), q0.y)
			var v1 := Vector3(q1.x, y0 + hi + p.ground(to), q1.y)
			var way := v1 - v0
			var out := Vector3(-(q1.y - q0.y) * lean, 0, (q1.x - q0.x) * lean).normalized()
			b.one("lath", _lath.bind(0.034 * maxf(k, 0.5), 0.0074 * f), Transform3D(Basis(way, out.cross(way.normalized()), out), (v0 + v1) * 0.5), b.tone(), b.grain(way.length()))


# ---- shapes ----

# A beam's section, Vector2(z, y), its corners taken off by `c`.
static func _section(y0: float, y1: float, z0: float, z1: float, c: float) -> PackedVector2Array:
	c = minf(c, minf(y1 - y0, z1 - z0) * 0.3)
	if c <= 0.0:
		return PackedVector2Array([Vector2(z0, y0), Vector2(z1, y0), Vector2(z1, y1), Vector2(z0, y1)])
	return PackedVector2Array([Vector2(z0 + c, y0), Vector2(z1 - c, y0), Vector2(z1, y0 + c), Vector2(z1, y1 - c), Vector2(z1 - c, y1), Vector2(z0 + c, y1), Vector2(z0, y1 - c), Vector2(z0, y0 + c)])


static func _mirror(prof: PackedVector2Array, side: float) -> PackedVector2Array:
	if side > 0.0:
		return prof
	var out := PackedVector2Array()
	for q in prof:
		out.append(Vector2(-q.x, q.y))
	return out


# Flat faces, every one with corners of its own. UV: metres along the grain and across it. UV2: how high up the fence, and 1 on
# sawn ends. The color's alpha: 1 in the open, less where it is tucked in.
class Faces:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()

	func corner(at: Vector3, out: Vector3, col: Color, grain: Vector2, up: float, sawn := 0.0) -> void:
		v.append(at)
		n.append(out)
		c.append(col)
		uv.append(grain)
		uv2.append(Vector2(up, sawn))

	# The last `count` corners as one flat (convex) face, seen from where it faces.
	func close(count: int) -> void:
		var o := v.size() - count
		var flip := (v[o + 1] - v[o]).cross(v[o + 2] - v[o]).dot(n[o]) > 0.0   # (front faces wind clockwise)
		for i in range(1, count - 1):
			idx.append(o)
			idx.append(o + (i + 1 if flip else i))
			idx.append(o + (i if flip else i + 1))

	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m

	# A section carried along the fence's line, cut where the line turns (and often, on hills).
	func sweep(p: Plan, prof: PackedVector2Array, s0: float, s1: float, col: Color, seed: Vector2) -> void:
		var cuts := p.stations(s0, s1)
		var count := prof.size()
		var mid := Vector2.ZERO
		var foot := INF
		for q in prof:
			mid += q / count
			foot = minf(foot, q.y)
		var at := []
		for s: float in cuts:
			var way := p.way(s)
			# (a millimetre lower at the -x end: at a corner sharper than square, two rails cross in front of the post)
			at.append([s, p.ground(s) - 0.001 * (0.5 - s / p.length), Vector3(-sin(way), 0, cos(way)), Vector3(cos(way), 0, sin(way))])
		for i in at.size():   # (the way it climbs)
			var j := maxi(i - 1, 0)
			var l := mini(i + 1, at.size() - 1)
			(at[i] as Array).append((float(at[l][1]) - float(at[j][1])) / maxf(float(at[l][0]) - float(at[j][0]), 0.001))
		var across := seed.y
		for j in count:
			var a := prof[j]
			var b := prof[(j + 1) % count]
			var out := Vector2(b.y - a.y, a.x - b.x).normalized()
			if out.dot((a + b) * 0.5 - mid) < 0.0:
				out = -out
			var shade := col
			shade.a = 0.72 if out.y < -0.5 else 1.0
			var wide := a.distance_to(b)
			for i in at.size() - 1:
				for e: Array in [[at[i], a, 0.0], [at[i], b, wide], [at[i + 1], b, wide], [at[i + 1], a, 0.0]]:
					var st: Array = e[0]
					var q: Vector2 = e[1]
					var flat := p.at(st[0], q.x)
					var nr: Vector3 = (st[2] as Vector3) * out.x + Vector3.UP * out.y
					if out.y != 0.0 and st[4] != 0.0:
						nr = (nr - (st[3] as Vector3) * float(st[4]) * out.y).normalized()
					corner(Vector3(flat.x, st[1] + q.y, flat.y), nr, shade, Vector2(st[0] + seed.x, across + e[2]), q.y)
				close(4)
			across += wide
		for e: Array in [[at[0], -1.0], [at[-1], 1.0]]:
			var st: Array = e[0]
			for q in prof:
				var flat := p.at(st[0], q.x)
				corner(Vector3(flat.x, st[1] + q.y, flat.y), (st[3] as Vector3) * float(e[1]), col, q + seed, q.y, 1.0)
			close(count)

	# A flat outline (x, y), once round, pushed out to `thick`, its edges taken off by `c`: a board, a lath. `along`: its grain runs
	# along x, not up.
	func plate(shape: PackedVector2Array, thick: float, c0: float, along := false) -> void:
		var count := shape.size()
		var mid := Vector2.ZERO
		for q in shape:
			mid += q / count
		var inner := PackedVector2Array()
		for i in count:   # (every edge moved in by c0)
			var a := shape[(i + count - 1) % count]
			var b := shape[i]
			var d := shape[(i + 1) % count]
			var e0 := (b - a).normalized()
			var e1 := (d - b).normalized()
			var n0 := Vector2(-e0.y, e0.x)
			if n0.dot(mid - b) < 0.0:
				n0 = -n0
			var n1 := Vector2(-e1.y, e1.x)
			if n1.dot(mid - b) < 0.0:
				n1 = -n1
			inner.append(b + (n0 + n1) * (c0 / (1.0 + n0.dot(n1))))
		var h := thick * 0.5
		for side: float in [1.0, -1.0]:
			for q in inner:
				corner(Vector3(q.x, q.y, h * side), Vector3(0, 0, side), Color.WHITE, _grain(q, along, 0.0 if side > 0.0 else 0.37), q.y)
			close(count)
		for i in count:
			var a := shape[i]
			var b := shape[(i + 1) % count]
			var ia := inner[i]
			var ib := inner[(i + 1) % count]
			var out := Vector2(b.y - a.y, a.x - b.x).normalized()
			if out.dot((a + b) * 0.5 - mid) < 0.0:
				out = -out
			var sawn := 1.0 if absf(out.x if along else out.y) > 0.9 else 0.0
			var dim := Color(1, 1, 1, 1.0 if out.y > 0.3 else 0.62)
			for side: float in [1.0, -1.0] if c0 > 0.0 else []:
				var nr := Vector3(out.x, out.y, side).normalized()
				for e: Array in [[ia, h], [ib, h], [b, h - c0], [a, h - c0]]:
					corner(Vector3(e[0].x, e[0].y, e[1] * side), nr, dim, _grain(e[0], along, 0.0 if side > 0.0 else 0.37), e[0].y)
				close(4)
			for e: Array in [[a, h - c0], [b, h - c0], [b, c0 - h], [a, c0 - h]]:
				corner(Vector3(e[0].x, e[0].y, e[1]), Vector3(out.x, out.y, 0), dim, _grain(e[0], along, 0.0) + (Vector2(0, h - c0 - e[1]) if sawn == 0.0 else Vector2(e[1], 0)), e[0].y, sawn)
			close(4)

	static func _grain(q: Vector2, along: bool, off: float) -> Vector2:
		return Vector2(q.x, q.y + off) if along else Vector2(q.y, q.x + off)

	# Square rings one above the other, [half its width, how high, how much of its corners is off], closed at both ends.
	func turned(rings: Array, low_shade := 1.0) -> void:
		var pts := []
		for r: Array in rings:
			var h: float = r[0]
			var c1: float = minf(r[2], h * 0.4)
			var e := h - c1
			pts.append([Vector2(e, h), Vector2(-e, h), Vector2(-h, e), Vector2(-h, -e), Vector2(-e, -h), Vector2(e, -h), Vector2(h, -e), Vector2(h, e)].map(func(q: Vector2) -> Vector3: return Vector3(q.x, r[1], q.y)))
		for i in pts.size() - 1:
			for j in 8:
				var a: Vector3 = pts[i][j]
				var b: Vector3 = pts[i][(j + 1) % 8]
				var d: Vector3 = pts[i + 1][(j + 1) % 8]
				var e: Vector3 = pts[i + 1][j]
				var nr := (b - a).cross(e - a).normalized()
				if nr.dot((a + b + d + e) - Vector3(0, a.y + b.y + d.y + e.y, 0)) < 0.0:
					nr = -nr
				var up: bool = rings[i + 1][1] - rings[i][1] > 0.1
				for q: Vector3 in [a, b, d, e]:
					var side := (q.x if j % 4 == 0 or j % 4 == 1 and q.z > 0.0 else q.z) + j * 0.17
					corner(q, nr, Color(1, 1, 1, low_shade if nr.y < -0.2 else 1.0), Vector2(q.y, side) if up else (Vector2(q.x, q.z + q.y) if j in [0, 4] else Vector2(q.z + 3.0, q.x + q.y)), q.y)
				close(4)
		for e: Array in [[pts[0], Vector3.DOWN], [pts[-1], Vector3.UP]]:
			for q: Vector3 in e[0]:
				corner(q, e[1], Color.WHITE, Vector2(q.x, q.z), q.y)
			close(8)


# A board standing on the ground: `w` wide, from y0 to y1, its top corners cut off by `ear`.
static func _plate(w: float, y0: float, y1: float, thick: float, c: float, ear: float) -> ArrayMesh:
	var h := w * 0.5
	var shape := PackedVector2Array([Vector2(-h, y0), Vector2(h, y0), Vector2(h, y1), Vector2(-h, y1)])
	if ear > 0.0:
		shape = PackedVector2Array([Vector2(-h, y0), Vector2(h, y0), Vector2(h, y1 - ear), Vector2(h - ear, y1), Vector2(ear - h, y1), Vector2(-h, y1 - ear)])
	var fs := Faces.new()
	fs.plate(shape, thick, c)
	return fs.mesh()


# A lath a metre long, to be stretched.
static func _lath(w: float, thick: float) -> ArrayMesh:
	var fs := Faces.new()
	fs.plate(PackedVector2Array([Vector2(-0.5, -w * 0.5), Vector2(0.5, -w * 0.5), Vector2(0.5, w * 0.5), Vector2(-0.5, w * 0.5)]), thick, 0.0, true)
	for i in fs.uv2.size():
		fs.uv2[i].x = 9.0   # (up by the top rail: no splashes and chips from the ground)
	return fs.mesh()


# A post with its cap: a collar, a slab with a lip and a low hip to shed the rain; or (`flat`) a plain slab.
static func _post_mesh(tall: float, f: float, k: float, flat: bool, deep: float) -> ArrayMesh:
	var fs := Faces.new()
	var y := tall - CAP * k
	fs.turned([[POST * f, -deep, 0.007 * f], [POST * f, y + 0.012 * k, 0.007 * f]])
	if flat:
		fs.turned([[0.069 * f, tall - 0.052 * k, 0.003], [0.075 * f, tall - 0.046 * k, 0.003], [0.075 * f, tall - 0.012 * k, 0.003], [0.067 * f, tall - 0.004 * k, 0.003], [0.03 * f, tall, 0.003]], 0.6)
		return fs.mesh()
	fs.turned([[0.0655 * f, y - 0.03 * k, 0.005], [0.071 * f, y - 0.022 * k, 0.004], [0.071 * f, y - 0.004 * k, 0.004], [0.066 * f, y + 0.008 * k, 0.004]], 0.6)
	fs.turned([[0.074 * f, y, 0.004], [0.085 * f, y + 0.011 * k, 0.003], [0.085 * f, y + 0.029 * k, 0.003], [0.079 * f, y + 0.036 * k, 0.003], [0.012 * f, y + CAP * k, 0.002]], 0.55)
	return fs.mesh()


static func _multi(mesh: Mesh, xf: Array, cols: Array, more: Array, turn: Basis) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = mesh
	m.instance_count = xf.size()
	var buf := PackedFloat32Array()
	for i in xf.size():
		var t: Transform3D = Transform3D(turn, Vector3.ZERO) * (xf[i] as Transform3D)
		var c: Color = cols[i]
		var d: Color = more[i]
		buf.append_array(PackedFloat32Array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y,
				t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z, c.r, c.g, c.b, 1.0, d.r, d.g, d.b, d.a]))
	m.buffer = buf
	return m


# ---- the wood ----

# The game's one grain (wood_grain.gd) along every board, each from its own place in it; and over it what makes boards out of
# grain: broad paler and redder streaks, arches where the saw went through the rings, small knots with the grain dark round them.
# Then what it is: planed cedar, bare gray wood years out in the rain, a dark stain, paint (chipped at the foot), new pine.
const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
global uniform float snow_cover;
uniform int wood = 0;
uniform vec3 base = vec3(0.8, 0.5, 0.25);
uniform vec3 nails = vec3(0.0);   // how high up the boards are nailed
uniform bool plain = false;       // Low graphics: no relief
varying flat vec4 own;            // where in the grain it starts, 1 if it is nailed on, how stretched it is
varying vec3 wn;
varying vec3 wp;
""" + WoodGrain.GLSL + """
float ripple(vec2 p) { return wg_n(p) * 0.65 + wg_n(p * 2.1 + 5.3) * 0.35; }
void vertex() {
	own = INSTANCE_CUSTOM;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float up = UV2.x;
	vec2 g = vec2(UV.x * (own.w > 0.0 ? own.w : 1.0), UV.y) + own.xy;
	float px = length(fwidth(g)) + 1e-5;
	float py = fwidth(g.y);                                // (lines finer than a pixel fade out, or they make patterns of their own)
	float fine = 1.0 - smoothstep(0.0025, 0.012, px);
	float mid = 1.0 - smoothstep(0.004, 0.015, py);
	float wide = 1.0 - smoothstep(0.02, 0.06, py);
	float age = wood == 1 ? 0.95 : (wood == 2 ? 0.4 : (wood == 3 ? 0.5 : 0.22));
	vec3 own_tone = mix(vec3(1.0), COLOR.rgb, wood == 3 ? 0.35 : (wood == 2 ? 0.75 : 1.0));   // (paint covers most of it)
	vec3 col = base * own_tone;
	float shade; float h; float rough;
	float knot = 0.0;
	if (UV2.y > 0.5) {                                     // a sawn end: rings, and it drinks the rain
		float r = length(UV * vec2(1.0, 1.6) + vec2(0.03, 0.05) + own.xy * 0.01);
		float ring = 0.5 + 0.5 * sin(r * 900.0 + wg_n(UV * 60.0) * 4.0);
		shade = 0.62 + 0.16 * ring * fine;
		h = 0.0;
		rough = 0.95;
	} else {
		vec3 wg = wood_grain(g, age);
		// (its long knots are taken out again: on a board they look like slots, and round ones are put in below)
		vec2 lc = vec2(g.x, g.y * 6.0);
		vec2 li = floor(lc);
		vec2 la = 0.5 + (vec2(wg_h(li + 3.1), wg_h(li + 8.7)) - 0.5) * 0.6;
		float long_knot = (1.0 - smoothstep(0.05, 0.12, length(fract(lc) - la))) * step(0.86, wg_h(li));
		wg.x /= 1.0 - long_knot * 0.5;
		wg.y += long_knot * 0.001;
		shade = mix(0.955, wg.x, 0.2 + (wood == 1 ? 0.8 : 0.5) * mid);
		h = wg.y;
		rough = wg.z;
		// streaks a hand wide and metres long
		float st = ripple(vec2(g.x * 0.35, g.y * 11.0));
		float thin = ripple(vec2(g.x * 0.9 + 4.0, g.y * 46.0));
		st = mix(0.5, st, wide);
		shade *= 0.9 + 0.2 * smoothstep(0.2, 0.8, st);
		shade *= 1.0 + (thin - 0.5) * 0.22 * mid;
		col = mix(col, col * vec3(1.05, 0.88, 0.74), smoothstep(0.5, 0.18, st) * 0.4);
		// arches: a long hill of the wood's rings, sawn flat
		float cell = floor(g.x / 2.7);
		vec2 q = vec2(fract(g.x / 2.7) * 2.7 - 0.5, fract(g.y / 0.138 + wg_h(vec2(cell, 3.0)) * 0.3) - 0.5);
		float hill = q.x * 5.5 - q.y * q.y * 34.0 + ripple(vec2(g.x * 1.6, g.y * 16.0)) * 1.8;
		float arch = pow(0.5 + 0.5 * sin(hill * 6.28318), 3.0) * step(0.5, wg_h(vec2(cell, 9.0)));
		arch *= smoothstep(0.5, 0.36, abs(q.y)) * smoothstep(-0.5, -0.1, q.x) * smoothstep(2.2, 1.6, q.x);   // (it dies away into straight grain)
		arch = mix(0.3, arch, 1.0 - smoothstep(0.18, 0.5, fwidth(hill)));
		shade *= 1.0 - arch * 0.13;
		// knots
		vec2 kc = vec2(g.x / 0.62, g.y / 0.115);
		vec2 ki = floor(kc);
		if (wg_h(ki + 21.0) > 0.84) {
			vec2 kd = (fract(kc) - 0.3 - 0.4 * vec2(wg_h(ki + 2.0), wg_h(ki + 5.0))) * vec2(0.62, 0.115);
			float size = 0.0055 + 0.0085 * wg_h(ki + 7.0);
			float d = length(kd * vec2(0.8, 1.0)) / size;
			knot = 1.0 - smoothstep(0.75, 1.1, d);
			float halo = (1.0 - smoothstep(0.8, 3.4, length(kd * vec2(0.42, 1.0)) / size)) * (1.0 - knot);
			shade *= 1.0 - halo * 0.2 * wide - knot * (0.4 + 0.08 * sin(d * 9.0) * fine) * (0.4 + 0.6 * wide);
			h -= knot * 0.0006;
		}
	}
	float wet = wg_n(wp.xz * 5.0);
	float foot = smoothstep(0.34, 0.0, up + (wet - 0.5) * 0.22);   // rain splashes the foot of it
	float tuck = COLOR.a;
	float spec = 0.35;
	if (wood == 1) {                                       // years of rain and sun
		shade = 0.4 + 0.72 * shade;
		float worn = ripple(g * vec2(0.7, 7.0) + 11.0);
		col = mix(col, vec3(0.52, 0.45, 0.37) * own_tone, smoothstep(0.5, 0.8, worn) * 0.55);   // the brown it was
		col = mix(col, col * 1.13, smoothstep(0.55, 0.25, worn) * 0.6);
		float lichen = smoothstep(0.62, 0.72, ripple(g * vec2(9.0, 26.0) + 17.0)) * smoothstep(0.5, 0.75, wg_n(g * vec2(1.3, 3.0) + 4.0));
		col = mix(col, vec3(0.6, 0.63, 0.5), lichen * 0.35 * wide);
		col = mix(col, vec3(0.32, 0.34, 0.24), foot * 0.5);
		rough = 0.95;
	} else if (wood == 2) {
		shade = 0.42 + 0.6 * shade;
		col = mix(col, vec3(0.3, 0.25, 0.2), foot * 0.35);
		rough = 0.58 + 0.1 * (1.0 - shade);
		spec = 0.45;
	} else if (wood == 3) {
		float grain = shade;
		float brush = wg_n(vec2(g.x * 2.5, g.y * 210.0));
		shade = 0.965 + 0.035 * grain;
		h = h * 0.3 + brush * 0.00012;
		shade *= 1.0 - 0.03 * brush * fine;
		// flaked off here and there, most at the foot and at the sawn ends: gray wood under it
		float flake = ripple(g * vec2(9.0, 42.0)) * 0.6 + ripple(g * vec2(33.0, 90.0) + 3.0) * 0.4;
		float bare = smoothstep(0.0, 0.015, flake - (0.83 - 0.17 * smoothstep(0.22, 0.0, up) - 0.1 * UV2.y));
		col = mix(col * vec3(1.0, 1.0, 1.0), vec3(0.5, 0.46, 0.4) * (0.6 + 0.5 * grain), bare * 0.85 * (0.3 + 0.7 * wide));
		h -= bare * 0.00025;
		col = mix(col, vec3(0.6, 0.6, 0.52), foot * 0.28);
		rough = mix(0.48, 0.9, bare);
		spec = 0.45;
	} else {
		col = mix(col, vec3(0.42, 0.33, 0.23), foot * (wood == 0 ? 0.4 : 0.3));
		rough = 0.7 + 0.12 * (1.0 - shade);
	}
	col *= shade * mix(0.42, 1.0, tuck);
	// two nails a board at every rail
	if (own.z > 0.5 && nails.x > 0.0 && UV2.y < 0.5 && abs(abs(UV.y) - 0.042) < 0.012) {
		vec3 dy = abs(vec3(up) - nails);
		float d = length(vec2(abs(UV.y) - 0.042, min(dy.x, min(dy.y, dy.z))));
		float head = (1.0 - smoothstep(0.0032, 0.0032 + max(px, 0.0008), d)) * (1.0 - smoothstep(0.004, 0.02, px));
		col = mix(col, wood == 3 ? col * 0.86 : vec3(0.23, 0.2, 0.18), head * 0.85);
		h -= (1.0 - smoothstep(0.003, 0.006, d)) * 0.0006;
	}
	float up_side = normalize(wn).y;
	float sn = smoothstep(0.55, 0.85, up_side + (wg_n(wp.xz * 2.5) - 0.5) * 0.3 - (1.0 - snow_cover) * 0.4) * clamp(snow_cover * 1.4, 0.0, 1.0);
	col = mix(col, vec3(0.93, 0.95, 0.98), sn);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(rough, 0.9, sn);
	SPECULAR = spec;
	// (the slopes are taken outside the if: a pixel whose neighbour skipped it gets a wrong one, a stray dark dot)
	vec3 dx = dFdx(VERTEX);
	vec3 dy2 = dFdy(VERTEX);
	vec2 dh = vec2(dFdx(h), dFdy(h));
	if (!plain && fine > 0.0) {
		vec3 r1 = cross(dy2, NORMAL);
		vec3 r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		if (abs(det) > 1e-14) {
			NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dh.x * r1 + dh.y * r2) * fine * (1.0 - sn));
		}
	}
}
"""

static var _shader: Shader
static var _mats := {}      # name -> its material (map_cache.gd MATERIALS)


# "wood|color|three nail heights|quality".
static func material(name: String) -> ShaderMaterial:
	if not _mats.has(name):
		if _shader == null:
			_shader = load("res://scripts/shader_ahead.gd").of(SHADER)
		var bits := name.split("|")
		var y := bits[2].split_floats(",")
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("wood", int(bits[0]))
		var c := Color(bits[1])
		m.set_shader_parameter("base", Vector3(c.r, c.g, c.b))   # (as seen: a vector is left as it is)
		m.set_shader_parameter("nails", Vector3(y[0], y[1], y[2]))
		m.set_shader_parameter("plain", int(bits[3]) == 0)
		_mats[name] = m
	return _mats[name]


# ---- a piece (ground_block.gd _make_edging) ----

const EDGES_KEPT := 200

static var _cache := {}


# Its parts and what it is solid as, put on `root` and `body`.
static func build(root: Node3D, body: StaticBody3D, size: Vector3, color: Color, variant: int, bent: Array, g := Callable()) -> void:
	var GroundBlock = load("res://scripts/ground_block.gd")
	var along_x := not bent.is_empty() or size.x >= size.z
	var turn := Basis() if along_x else Basis(Vector3.UP, PI / 2.0)      # (built along x, then turned if the long side is z)
	var length := size.x if along_x else size.z
	var thick := size.z if along_x else size.x
	var land := g if g.is_null() or along_x else func(x: float, z: float) -> float: return g.call(z, -x)
	var p := plan(length, size.y, thick, variant, bent, land)
	var q: int = GroundBlock._quality()
	var made: Array
	if g.is_null():
		var key := "%s|%s|%d|%s|%d" % [size, color.to_html(false), variant, bent, q]
		if not _cache.has(key):
			while _cache.size() >= EDGES_KEPT:
				_cache.erase(_cache.keys()[0])
			_cache[key] = parts(p, color, q, turn)
		made = _cache[key]
	else:
		made = parts(p, color, q, turn)
	GroundBlock._add_parts(root, made)
	for c in root.get_children():
		if c is GeometryInstance3D:
			c.set_meta("keep_far", true)   # (perf.gd: people stand behind it, so no part of it ever fades out)
	for e: Array in solids(p):
		var cs := CollisionShape3D.new()
		cs.shape = e[0]
		cs.transform = Transform3D(turn, Vector3.ZERO) * (e[1] as Transform3D)
		body.add_child(cs)
	root.set_meta("privacy", [size, color, variant, bent])


# On hills (drape.gd): built standing on them, in place of the level one if there is one. `g`: the land under a point (x, z) of the
# piece, beside that under its middle.
static func lay(root: Node3D, g: Callable) -> void:
	var how: Array = root.get_meta("privacy")
	var body: StaticBody3D = root.get_node("Body")
	for c in root.get_children() + body.get_children():
		if c is GeometryInstance3D or c is CollisionShape3D:
			c.free()
	build(root, body, how[0], how[1], how[2], how[3], g)
