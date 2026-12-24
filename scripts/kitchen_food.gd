# The food of the rebuilt kitchen set, and the crates it comes in (refined_kitchen.gd puts them into models).
# Like kitchen_parts.gd: each function writes one thing into a SurfaceTool, standing on `at`, in vertex colours.
# Food keeps strong colours: the "bite" E action only takes a bite out of strongly coloured pieces (so never the
# plate or a bone).
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const Grain = preload("res://scripts/board_grain.gd")
const P = preload("res://scripts/kitchen_parts.gd")

const CRATE := Color(0.72, 0.52, 0.32)
const BUN := Color(0.84, 0.56, 0.24)
const CRUMB := Color(0.95, 0.84, 0.6)
const BEEF := Color(0.42, 0.23, 0.13)
const RAW := Color(0.93, 0.5, 0.52)
const CHAR := Color(0.1, 0.1, 0.1)
const CHEESE := Color(0.98, 0.78, 0.2)
const LEAF := Color(0.55, 0.78, 0.2)
const TOMATO := Color(0.86, 0.14, 0.1)
const CARROT := Color(0.95, 0.5, 0.1)
const ONION := Color(0.86, 0.68, 0.45)
const POTATO := Color(0.84, 0.66, 0.34)
const BONE := Color(0.95, 0.93, 0.86)
const VEG := Color(0.74, 0.5, 0.24)


# ---------------------------------------------------------------- burgers

# The top half of a bun: a dome with a paler cut face underneath and a scatter of sesame seeds.
static func bun_top(st: SurfaceTool, at: Vector3, r := 0.265, h := 0.23) -> void:
	P.lathe(st, [[0.0, 0.0, CRUMB], [r * 0.93, 0.0], [r, h * 0.12, BUN.lightened(0.12)], [r, h * 0.3, BUN], [r * 0.9, h * 0.62], [r * 0.62, h * 0.88], [r * 0.3, h * 0.98], [0.0, h]], at)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for k in 26:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * 0.78
		# (the dome's own height at that distance: the profile above, joined by straight lines)
		var dome := [[0.0, 1.0], [0.3, 0.98], [0.62, 0.88], [0.9, 0.62], [1.0, 0.3]]
		var y := h
		for q in dome.size() - 1:
			if d >= float(dome[q][0]) and d <= float(dome[q + 1][0]):
				y = h * lerpf(dome[q][1], dome[q + 1][1], (d - float(dome[q][0])) / (float(dome[q + 1][0]) - float(dome[q][0]))) - 0.002
		P.sb(st, at + Vector3(cos(a) * d * r, y + 0.003, sin(a) * d * r), Vector3(0.022, 0.008, 0.011), 0.003, Color(0.97, 0.93, 0.78), Basis(Vector3.UP, rng.randf() * TAU), 1)


static func bun_bottom(st: SurfaceTool, at: Vector3, r := 0.26, h := 0.15) -> void:
	P.lathe(st, [[0.0, 0.0, BUN.darkened(0.15)], [r * 0.86, 0.0], [r, h * 0.3, BUN], [r, h * 0.8, BUN.lightened(0.1)], [r * 0.93, h, CRUMB], [0.0, h]], at)


# A patty: `kind` "cooked" (grill marks), "raw", "trash" (burnt) or "veg" (flecked with vegetables).
static func patty(st: SurfaceTool, at: Vector3, r := 0.265, h := 0.15, kind := "cooked", cooked := true, crumbly := 34) -> void:
	var col: Color = {"cooked": BEEF, "raw": Color(0.76, 0.33, 0.31), "trash": CHAR, "veg": VEG.darkened(0.12) if cooked else VEG.lightened(0.12)}[kind]
	var n := P.sides(r)
	# (a rough edge: the meat bulges and pinches a little all the way round)
	CP._lathe(st, [[0.0, 0.0], [r * 0.9, 0.0], [r, h * 0.3], [r, h * 0.7], [r * 0.9, h], [0.0, h]], n, func(i: int, _a: float) -> Color: return col.darkened(0.12) if i < 2 else col,
			at, func(i: int, a: float) -> float: return 1.0 + (0.03 * sin(a * 7.0 + 1.0) + 0.02 * sin(a * 13.0)) * float(i > 0 and i < 5))
	# (Ted, Dec 1: ground meat is crumbly: little strands and crumbs standing out all over it, craggy at the rim)
	var crumb := RandomNumberGenerator.new()
	crumb.seed = 9
	for k in crumbly:
		var a := crumb.randf() * TAU
		var rim := k < 13
		var d := r * (0.97 if rim else sqrt(crumb.randf()) * 0.82)
		var y := h * crumb.randf_range(0.2, 0.8) if rim else h
		var sz := r * crumb.randf_range(0.045, 0.085)
		P.blob(st, at + Vector3(cos(a) * d, y - sz * (0.75 if not rim else 0.5), sin(a) * d), Vector3(sz * crumb.randf_range(0.8, 1.5), sz * 0.5, sz * crumb.randf_range(0.7, 1.2)),
				col.lerp(col.lightened(0.12) if crumb.randf() < 0.5 else col.darkened(0.14), 0.7), 0.1, crumb.randf() * 6.0, Color(-1, 0, 0), 4)
	if kind == "cooked" or kind == "trash" or (kind == "veg" and cooked):
		for k in 4:   # grill marks
			var x := -r * 0.6 + r * 0.4 * k
			var half := sqrt(maxf(r * r * 0.72 - x * x, 0.0))
			P.sb(st, at + Vector3(x, h + 0.001, 0.0), Vector3(0.03, 0.006, half * 2.0), 0.002, col.darkened(0.55) if kind != "trash" else Color(0.22, 0.22, 0.22), Basis(Vector3.UP, 0.35), 1)
	if kind == "veg":
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		for k in 14:
			var a := rng.randf() * TAU
			var d := sqrt(rng.randf()) * r * 0.8
			var bit: Color = [Color(0.2, 0.62, 0.2), Color(0.96, 0.6, 0.12), Color(0.98, 0.85, 0.3)][k % 3]
			P.sb(st, at + Vector3(cos(a) * d, h + 0.002, sin(a) * d), Vector3(0.035, 0.012, 0.03), 0.004, bit, Basis(Vector3.UP, rng.randf() * TAU), 1)


static func cheese_slice(st: SurfaceTool, at: Vector3, s := 0.62, turn := 0.0) -> void:
	P.into(st, Transform3D(Basis(Vector3.UP, turn), at), func(t: SurfaceTool):
		P.slab(t, P.round_rect(s, s, 0.02, 2), 0.0, 0.022, CHEESE, Vector3.ZERO, CHEESE.darkened(0.1)))


# A frilly leaf of lettuce lying flat (a burger's layer, or on its own).
static func lettuce_leaf(st: SurfaceTool, at: Vector3, r := 0.3, phase := 0.0) -> void:
	var n := 28
	var rim := []
	for k in n:
		var a := TAU * k / n
		rim.append(Vector3(cos(a), 0.0, sin(a)) * r * (1.0 + 0.1 * sin(a * 7.0 + phase)) + Vector3.UP * (0.012 + 0.012 * sin(a * 9.0 + phase * 2.0)))
	P.grp(st)
	for k in n:
		CP._tri(st, at + Vector3(0, 0.014, 0), at + rim[k], at + rim[(k + 1) % n], LEAF.lerp(Color(0.8, 0.9, 0.4), 0.3 if k % 2 == 0 else 0.0), Vector3.UP)
	P.grp(st)
	for k in n:
		CP._tri(st, at + Vector3(0, 0.004, 0), at + rim[k] - Vector3.UP * 0.008, at + rim[(k + 1) % n] - Vector3.UP * 0.008, LEAF.darkened(0.2), Vector3.DOWN)
	P.grp(st)
	for k in n:
		CP._quad(st, at + rim[k] - Vector3.UP * 0.008, at + rim[(k + 1) % n] - Vector3.UP * 0.008, at + rim[(k + 1) % n], at + rim[k], LEAF.darkened(0.1), rim[k])
	P.grp0(st)


static func tomato_slice(st: SurfaceTool, at: Vector3, r := 0.245, h := 0.035) -> void:
	P.lathe(st, [[0.0, 0.0, TOMATO.darkened(0.1)], [r * 0.94, 0.0], [r, h * 0.5, TOMATO], [r * 0.94, h, Color(0.93, 0.3, 0.2)], [0.0, h]], at)
	for k in 5:   # the seed pockets
		var a := TAU * k / 5.0 + 0.3
		P.slab(st, P.circle(r * 0.2, 0.15, k * 1.3, 8), h, h + 0.0015, Color(0.96, 0.55, 0.3), at + Vector3(cos(a), 0, sin(a)) * r * 0.5)


static func onion_ring(st: SurfaceTool, at: Vector3, r := 0.14, h := 0.035) -> void:
	P.lathe(st, [[r * 0.72, 0.0, Color(0.93, 0.86, 0.8)], [r, 0.0], [r, h, Color(0.97, 0.93, 0.9)], [r * 0.72, h], [r * 0.72, 0.0]], at)


# A whole burger standing on `at` (a plate's well, say): about 0.5 across and 0.5 tall. veg: the vegetable one.
static func burger(st: SurfaceTool, at: Vector3, veg := false, k := 1.0) -> void:
	P.into(st, Transform3D(Basis.from_scale(Vector3.ONE * k), at), func(t: SurfaceTool):
		var y := 0.0
		bun_bottom(t, Vector3(0, y, 0), 0.25, 0.1)
		y += 0.1
		lettuce_leaf(t, Vector3(0, y - 0.005, 0), 0.29, 1.0)
		y += 0.018
		patty(t, Vector3(0, y, 0), 0.25, 0.09, "veg" if veg else "cooked", true, 5)
		y += 0.092
		cheese_slice(t, Vector3(0, y, 0), 0.5, 0.5)
		y += 0.022
		tomato_slice(t, Vector3(0.02, y, 0.0), 0.225, 0.03)
		y += 0.031
		if veg:
			lettuce_leaf(t, Vector3(0, y - 0.005, 0), 0.27, 2.4)
			y += 0.016
		else:
			patty(t, Vector3(0, y, 0), 0.245, 0.08, "cooked", true, 5)
			y += 0.082
			cheese_slice(t, Vector3(0, y, 0), 0.48, 1.2)
			y += 0.022
		bun_top(t, Vector3(0, y, 0), 0.255, 0.2))


# ---------------------------------------------------------------- vegetables

# A carrot, its point down at `at` and its leafy top up (the model stands like that): h tall.
static func carrot(st: SurfaceTool, at: Vector3, h := 0.7, r := 0.11) -> void:
	var prof := [[0.0, 0.0, CARROT.darkened(0.1)], [r * 0.18, h * 0.04], [r * 0.5, h * 0.3], [r * 0.82, h * 0.62], [r, h * 0.86], [r * 0.9, h * 0.96], [r * 0.4, h, CARROT.darkened(0.2)], [0.0, h * 0.99]]
	P.lathe(st, prof, at, 16)
	for k in 5:   # the growth rings round it
		var y := h * (0.2 + 0.14 * k)
		CP._ring(st, at + Vector3(0, y, 0), r * lerpf(0.36, 0.96, (y / h - 0.04) / 0.82) * 1.01, 0.004, CARROT.darkened(0.15), 14, 4)
	greens(st, at + Vector3(0, h * 0.97, 0), r * 2.2)


# A tuft of leaves (a carrot's top, a tomato's stalk): blades fanning up and out from `at`.
static func greens(st: SurfaceTool, at: Vector3, s: float, n := 6, col := Color(0.2, 0.6, 0.18)) -> void:
	for k in n:
		var a := TAU * k / n + 0.3
		var out := Vector3(cos(a), 0.0, sin(a))
		var side := out.cross(Vector3.UP)
		var tip := at + out * s * 0.75 + Vector3.UP * s * (0.9 if k % 2 == 0 else 0.6)
		var mid := at + out * s * 0.32 + Vector3.UP * s * 0.5
		for sd: float in [-1.0, 1.0]:
			# (a leaf's two faces: each its own group, or their normals cancel and the leaf goes black)
			var face := (tip - at).cross(side * sd).normalized()
			if face.y < 0.0:
				face = -face
			P.grp(st)
			CP._tri(st, at, mid + side * sd * s * 0.2, tip, col.darkened(0.12 * float(k % 2)), face)
			P.grp(st)
			CP._tri(st, at, mid + side * sd * s * 0.2, tip, col.darkened(0.3), -face)
	P.grp0(st)
	P.tube(st, [at - Vector3.UP * s * 0.05, at + Vector3.UP * s * 0.25], s * 0.07, col.darkened(0.2), 6)


# A coin of carrot lying flat.
static func carrot_coin(st: SurfaceTool, at: Vector3, r := 0.1, h := 0.05) -> void:
	P.lathe(st, [[0.0, 0.0, CARROT.darkened(0.12)], [r, 0.0, CARROT], [r, h, Color(0.98, 0.62, 0.2)], [r * 0.35, h, Color(0.99, 0.72, 0.3)], [0.0, h]], at, 14)


# A wedge of cheese: its point toward -x, its rind at +x, holes in its cut faces.
static func cheese_wedge(st: SurfaceTool, at: Vector3, len := 0.72, w := 0.52, h := 0.36) -> void:
	var a := Vector2(-len * 0.5, 0.0)
	var b := Vector2(len * 0.5, -w * 0.5)
	var c := Vector2(len * 0.5, w * 0.5)
	P.slab(st, [a, b, c], 0.0, h, CHEESE, at, CHEESE.lightened(0.08))
	P.hbox(st, at + Vector3(len * 0.5 + 0.004, h * 0.5, 0.0), Vector3(0.01, h, w), Color(0.86, 0.6, 0.12))   # the rind
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for k in 9:   # holes: dark dimples on the two cut faces and the top
		var t := rng.randf_range(0.25, 0.9)
		var sz: float = [-1.0, 1.0][k % 2]
		var p := a.lerp(b if sz < 0.0 else c, t)
		var nrm := Vector3(-w * 0.5, 0.0, len * sz).normalized() * sz * signf(len)
		nrm = Vector3(-(w * 0.5), 0.0, len * sz).normalized()
		var r := rng.randf_range(0.02, 0.045)
		P.into(st, Transform3D(Basis(Vector3.UP.cross(nrm).normalized(), PI * 0.5), at + Vector3(p.x, rng.randf_range(0.08, h - 0.08), p.y) + nrm * 0.002), func(tt: SurfaceTool):
			P.lathe(tt, [[r, 0.0, CHEESE.darkened(0.3)], [r * 0.6, -0.0005, CHEESE.darkened(0.45)], [0.0, -0.0005]], Vector3.ZERO, 8))


# An onion: a squat bulb with a papery neck. A lump of anything: potato().
static func onion(st: SurfaceTool, at: Vector3, r := 0.27, h := 0.6) -> void:
	P.lathe(st, [[0.0, 0.0, ONION.darkened(0.2)], [r * 0.25, 0.0], [r * 0.75, h * 0.12, ONION], [r, h * 0.36], [r * 0.88, h * 0.6], [r * 0.45, h * 0.8], [r * 0.16, h * 0.9, ONION.lightened(0.12)], [r * 0.1, h], [0.0, h]], at)
	for k in 5:   # root hairs
		var a := TAU * k / 5.0
		P.tube(st, [at + Vector3(0, 0.01, 0), at + Vector3(cos(a), 0.0, sin(a)) * r * 0.3 + Vector3.UP * 0.004], 0.004, ONION.darkened(0.4), 4)
	for k in 8:   # the skin's lines from root to neck
		var a := TAU * k / 8.0 + 0.2
		var pts := []
		for j in 6:
			var t := 0.1 + 0.16 * j
			var rr := r * sin(PI * clampf(t * 0.95, 0.0, 1.0)) * 1.004
			pts.append(at + Vector3(cos(a) * rr, h * t * 0.92, sin(a) * rr))
		P.tube(st, pts, 0.003, ONION.darkened(0.18), 4)


static func potato(st: SurfaceTool, at: Vector3, r := Vector3(0.22, 0.29, 0.25), seed := 1.0) -> void:
	P.blob(st, at, r, POTATO, 0.07, seed, POTATO.lightened(0.06), 8)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed * 31.0) + 3
	for k in 7:   # eyes
		var a := rng.randf() * TAU
		var t := rng.randf_range(0.25, 0.8) * PI
		var p := at + Vector3(cos(a) * sin(t) * r.x, r.y - cos(t) * r.y, sin(a) * sin(t) * r.z) * Vector3(1.01, 1.0, 1.01)
		P.blob(st, p - Vector3.UP * 0.006, Vector3.ONE * 0.012, POTATO.darkened(0.35), 0.0, 0.0, Color(-1, 0, 0), 3)


# A tomato: a slightly flattened ball with shoulders, and a green star of sepals round its stalk.
static func tomato(st: SurfaceTool, at: Vector3, r := 0.27, h := 0.47) -> void:
	P.blob(st, at, Vector3(r, h * 0.5, r), TOMATO, 0.04, 0.7, TOMATO.lightened(0.05), 8)
	greens(st, at + Vector3(0, h * 0.97, 0), r * 0.55, 5, Color(0.18, 0.5, 0.15))


# A head of lettuce: leaves wrapped round a heart, curling open at the top.
static func lettuce(st: SurfaceTool, at: Vector3, r := 0.4, h := 0.6) -> void:
	P.blob(st, at, Vector3(r * 0.8, h * 0.46, r * 0.8), LEAF.darkened(0.08), 0.06, 1.0, LEAF.lightened(0.15), 7)
	for k in 9:   # the outer leaves: cupped shells standing off the heart
		var a := TAU * k / 9.0 + 0.4 * (k % 2)
		var out := Vector3(cos(a), 0.0, sin(a))
		var side := out.cross(Vector3.UP)
		var lean := 0.2 + 0.25 * (k % 3) / 2.0
		var rows := 5
		var cols := 4
		var pt := func(i: int, j: int) -> Vector3:
			var v := float(i) / rows
			var u := float(j) / cols - 0.5
			var reach := r * (0.55 + 0.45 * sin(v * PI * 0.62)) + r * lean * v * v
			return at + out * reach * cos(u * 1.5) + side * u * r * 1.5 * (0.5 + 0.5 * sin(v * PI * 0.8)) + Vector3.UP * (h * v * (0.82 + 0.1 * (k % 3))) \
					+ Vector3.UP * 0.02 * sin(u * 9.0 + k) * v
		var leaf := LEAF.lerp(Color(0.72, 0.88, 0.3), 0.25 * (k % 3))
		P.grp(st)
		for i in rows:
			for j in cols:
				CP._quad(st, pt.call(i, j), pt.call(i, j + 1), pt.call(i + 1, j + 1), pt.call(i + 1, j), leaf.darkened(0.1 * (1.0 - float(i) / rows)), out)
		P.grp(st)
		for i in rows:
			for j in cols:
				CP._quad(st, pt.call(i, j), pt.call(i, j + 1), pt.call(i + 1, j + 1), pt.call(i + 1, j), leaf.darkened(0.25), -out)
	P.grp0(st)


# ---------------------------------------------------------------- meat

# A leg of ham: the meat a fat teardrop along x, the bone sticking out of its narrow end with a knuckle.
# kind: "raw", "cooked" or "trash".
static func ham(st: SurfaceTool, bone: SurfaceTool, at: Vector3, kind := "raw", len := 1.04, r := 0.3) -> void:
	var col: Color = {"raw": RAW, "cooked": Color(0.55, 0.28, 0.14), "trash": CHAR.lightened(0.05)}[kind]
	var top: Color = {"raw": RAW.lightened(0.12), "cooked": Color(0.68, 0.38, 0.18), "trash": Color(0.2, 0.2, 0.2)}[kind]
	var body := len * 0.68
	P.into(st, Transform3D(Basis(Vector3.BACK, -PI * 0.5), at + Vector3(-len * 0.5, r, 0.0)), func(t: SurfaceTool):
		# (lathed along what becomes +x: the fat end first, the narrow one where the bone comes out. It was the
		# other way round until Dec 1, with the bone out of the fat end.)
		CP._lathe(t, [[0.0, 0.0], [r * 0.6, body * 0.04], [r * 0.95, body * 0.22], [r, body * 0.45], [r * 0.8, body * 0.72], [r * 0.42, body * 0.93], [r * 0.2, body], [0.0, body]], P.sides(r),
				func(i: int, a: float) -> Color: return col.lerp(top, clampf(-cos(a), 0.0, 1.0) * 0.7).darkened(0.1 * float(i > 5)), Vector3.ZERO,
				func(_i: int, a: float) -> float: return 1.0 + 0.03 * sin(a * 3.0)))
	# (Ted, Dec 1: a smooth coloured egg on a bone is "pretty amorphous". A ham reads by its rind: a fat cap over
	# the thick end scored in diamonds, a clove in every other one when it is cooked, and a frill of skin drawn
	# back at the hock.)
	var prof := [[0.0, 0.0], [r * 0.6, body * 0.04], [r * 0.95, body * 0.22], [r, body * 0.45], [r * 0.8, body * 0.72], [r * 0.42, body * 0.93], [r * 0.2, body]]
	var on := func(u: float, a: float) -> Vector3:   # a point on the skin: u along it from the fat end, a round it
		var y := u * body
		var rr := 0.0
		for i in prof.size() - 1:
			if y >= float(prof[i][1]) and y <= float(prof[i + 1][1]):
				rr = lerpf(prof[i][0], prof[i + 1][0], (y - float(prof[i][1])) / (float(prof[i + 1][1]) - float(prof[i][1])))
		rr *= 1.0 + 0.03 * sin((a + PI * 0.5) * 3.0)
		return at + Vector3(-len * 0.5 + y, r + sin(a) * rr, cos(a) * rr)   # (a: 0 is its +z side, PI / 2 the top)
	var line_col := col.darkened(0.42) if kind != "raw" else Color(0.98, 0.86, 0.82)
	for dir: float in [-1.0, 1.0]:
		for k in 7:
			var a0 := lerpf(0.05, PI - 0.05, k / 6.0)
			var pts := []
			for j in 6:
				var u := lerpf(0.12, 0.66, j / 5.0)
				var a := a0 + dir * (u - 0.4) * 1.7
				if a > -0.1 and a < PI + 0.1:
					var p: Vector3 = on.call(u, a)
					pts.append(p + Vector3(0, (p.y - at.y - r), (p.z - at.z)).normalized() * 0.001)
			if pts.size() > 2:
				P.tube(st, pts, r * 0.013, line_col, 5)
	if kind == "cooked":
		for k in 9:
			var p: Vector3 = on.call(0.2 + 0.11 * (k % 5), 0.5 + 0.28 * k)
			P.blob(st, p - Vector3.UP * r * 0.03, Vector3.ONE * r * 0.035, Color(0.16, 0.08, 0.04), 0.0, 0.0, Color(-1, 0, 0), 4)
	var hock: Vector3 = on.call(0.99, 0.0)
	CP._ring(st, Vector3(hock.x, at.y + r, at.z), r * 0.2, r * 0.05, col.darkened(0.18), 14, 6)
	if kind == "raw":   # the cut face at the fat end: a ring of fat, the red meat, the bone's end
		P.into(st, Transform3D(Basis(Vector3.BACK, PI * 0.5), at + Vector3(-len * 0.5, r, 0.0)), func(t: SurfaceTool):
			# (its rim carried back into the meat: the face stood open 2.6 cm off the meat's end, its back seen
			# through the gap: Dec 15 sweep)
			P.lathe(t, [[0.0, -0.03, Color(0.9, 0.76, 0.72)], [r * 0.56, -0.03, Color(0.95, 0.82, 0.78)], [r * 0.6, -0.002, Color(0.98, 0.86, 0.82)], [r * 0.5, 0.003, Color(0.74, 0.2, 0.2)], [r * 0.14, 0.004, BONE], [0.0, 0.004]], Vector3.ZERO, 16))
	var b0 := at + Vector3(-len * 0.5 + body - 0.04, r * 0.95, 0.0)
	var b1 := at + Vector3(len * 0.5 - 0.06, r * 0.8, 0.0)
	var bc := BONE if kind != "trash" else Color(0.45, 0.43, 0.4)
	P.tube(bone, [b0, b1], r * 0.14, bc, 10)
	for sz: float in [-1.0, 1.0]:
		P.blob(bone, b1 + Vector3(0.0, -r * 0.16, sz * r * 0.13), Vector3(r * 0.2, r * 0.16, r * 0.17), bc, 0.0, 0.0, Color(-1, 0, 0), 5)


# A steak: a T-bone lying flat, a rim of fat down its back, the T of bone, deep red lean either side of it and
# marbling wandering through. (Ted, Dec 1: it was a pink disc with a white dot.)
static func steak(st: SurfaceTool, at: Vector3, w := 0.78, d := 0.66, h := 0.14) -> void:
	var outline := []
	for k in 30:
		var a := TAU * k / 30.0
		var rr := 1.0 + 0.12 * sin(a * 2.0 + 0.6) + 0.06 * sin(a * 3.0)
		outline.append(Vector2(cos(a) * w * 0.5 * rr / 1.15, sin(a) * d * 0.5 * rr / 1.15))
	var lean := Color(0.68, 0.15, 0.15)
	var fat := Color(0.97, 0.87, 0.77)
	P.slab(st, outline, 0.0, h, fat, at, fat.darkened(0.05))
	var inner := []
	for i in outline.size():   # (the fat is thick along the back, hardly there round the front)
		var p: Vector2 = outline[i]
		inner.append(p * lerpf(0.95, 0.8, smoothstep(-0.2, 1.0, -p.normalized().y)))
	P.slab(st, inner, h, h + 0.004, lean, at, lean.darkened(0.1))
	P.slab(st, inner, -0.001, 0.0, lean.darkened(0.1), at)
	# the lean shows down the side too, between the fat above and below
	var band := []
	for p: Vector2 in outline:
		band.append(p * 1.004)
	P.slab(st, band, h * 0.2, h * 0.82, lean.darkened(0.12), at, lean.darkened(0.16))
	var t0 := at + Vector3(0.0, h + 0.004, 0.0)
	var bone := Color(0.93, 0.89, 0.78)
	P.slab(st, [Vector2(-w * 0.2, -d * 0.36), Vector2(w * 0.2, -d * 0.38), Vector2(w * 0.17, -d * 0.28), Vector2(w * 0.06, -d * 0.25), Vector2(w * 0.035, d * 0.2), Vector2(0.0, d * 0.26),
			Vector2(-w * 0.035, d * 0.2), Vector2(-w * 0.055, -d * 0.24), Vector2(-w * 0.17, -d * 0.27)], 0.0, 0.006, bone, t0, bone.darkened(0.15))
	P.slab(st, P.circle(w * 0.02, 0.2, 0.4, 8), 0.006, 0.0075, Color(0.62, 0.32, 0.26), t0 + Vector3(0, 0, -d * 0.3))
	P.slab(st, P.circle(w * 0.05, 0.25, 1.7, 10), 0.0, 0.003, fat, t0 + Vector3(w * 0.1, 0, d * 0.16))
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for k in 16:   # marbling
		var sx := -1.0 if k % 2 == 0 else 1.0
		var p := Vector2(sx * rng.randf_range(0.1, 0.34) * w, rng.randf_range(-0.18, 0.28) * d)
		if p.length() > w * 0.37:
			continue
		var dirn := Vector2.from_angle(rng.randf_range(-0.5, 0.5) + 0.6 * sx)
		for j in 3:
			var q := p + dirn * w * 0.035
			var wd := Vector2(-dirn.y, dirn.x) * w * rng.randf_range(0.003, 0.007)
			P.grp(st)
			CP._quad(st, t0 + Vector3(p.x, 0.001, p.y), t0 + Vector3((p.x + q.x) * 0.5 + wd.x, 0.001, (p.y + q.y) * 0.5 + wd.y), t0 + Vector3(q.x, 0.001, q.y),
					t0 + Vector3((p.x + q.x) * 0.5 - wd.x, 0.001, (p.y + q.y) * 0.5 - wd.y), fat.lerp(lean, 0.3), Vector3.UP)
			p = q
			dirn = dirn.rotated(rng.randf_range(-0.6, 0.6))
	P.grp0(st)


# Diced steak: a little heap of chunks over a patch `r` across (raw, or `seared`). (Ted, Dec 1: "refine the weird
# 'meatballs'... the object is pretty amorphous/unidentifiable". They were smooth pink dice. Each is a chunk cut
# off a steak now: deep red lean, a slab of creamy fat down one side, fine streaks of marbling on every cut face;
# seared ones browned on top and bottom with grill bars, pink-brown at the sides.)
static func steak_cubes(st: SurfaceTool, at: Vector3, r := 0.2, n := 8, seared := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + n
	var k0 := r / 0.2
	var spots := []
	var low := n - 2
	for k in n:
		# (a ring of them, one in the middle, and the last two leaning on top: laid out, not scattered, so none is
		# sunk in another)
		var a := TAU * k / maxf(low - 1, 1.0) + 0.35
		var p := Vector3(cos(a) * r * 0.7, 0.0, sin(a) * r * 0.7)
		if k == low - 1:
			p = Vector3.ZERO
		elif k >= low:
			p = Vector3(cos(k * 2.3) * r * 0.32, 0.074 * k0, sin(k * 2.3) * r * 0.32)
		spots.append(p)
	for k in n:
		var size := Vector3(rng.randf_range(0.1, 0.13), rng.randf_range(0.075, 0.09), rng.randf_range(0.085, 0.11)) * k0
		var bas := Basis(Vector3.UP, rng.randf() * TAU)
		if k >= low:
			bas = bas * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)) * Basis(Vector3.BACK, rng.randf_range(-0.2, 0.2))
		meat_chunk(st, at + spots[k] + Vector3.UP * size.y * 0.5, size, bas, seared, rng)


# One chunk of steak, its middle at c.
static func meat_chunk(st: SurfaceTool, c: Vector3, size: Vector3, bas: Basis, seared: bool, rng: RandomNumberGenerator) -> void:
	var lean: Color = (Color(0.5, 0.25, 0.17) if seared else Color(0.66, 0.13, 0.13)).darkened(rng.randf() * 0.12)
	var fat: Color = Color(0.83, 0.64, 0.4) if seared else Color(0.96, 0.84, 0.74)
	# the lean is a block with its corners knocked off unevenly; the fat a strip along its -x side, a hair bigger
	var fw := size.x * rng.randf_range(0.14, 0.24)
	P.sb(st, c + bas * Vector3(fw * 0.5, 0, 0), Vector3(size.x - fw, size.y, size.z), size.y * 0.13, lean, bas, 2)
	P.sb(st, c + bas * Vector3(-size.x * 0.5 + fw * 0.55, 0, 0), Vector3(fw * 1.15, size.y * 0.97, size.z * 0.985), fw * 0.35, fat, bas, 2)
	if seared:   # browned crusts and two grill bars
		for sy: float in [-1.0, 1.0]:
			P.sb(st, c + bas * Vector3(fw * 0.5, sy * (size.y * 0.5 - 0.001), 0), Vector3(size.x - fw * 1.6, 0.006, size.z * 0.84), 0.002, Color(0.27, 0.13, 0.07), bas, 1)
		for j in 2:
			P.hbox(st, c + bas * Vector3(fw * 0.5, size.y * 0.5 + 0.003, (j - 0.5) * size.z * 0.4), Vector3(size.x - fw * 1.9, 0.004, size.z * 0.1), Color(0.1, 0.05, 0.03), bas)
	# marbling: thin pale veins, broken and wandering, on the top, two sides and the cut end
	var vein := fat.lerp(lean, 0.25)
	var hx := (size.x - fw) * 0.5
	for face: Array in [[Vector3.UP, Vector3.RIGHT, Vector3.BACK, size.y * 0.5, hx, size.z * 0.5], [Vector3.BACK, Vector3.RIGHT, Vector3.UP, size.z * 0.5, hx, size.y * 0.5],
			[Vector3.FORWARD, Vector3.RIGHT, Vector3.UP, size.z * 0.5, hx, size.y * 0.5], [Vector3.RIGHT, Vector3.BACK, Vector3.UP, size.x * 0.5, size.z * 0.5, size.y * 0.5]]:
		if seared and face[0] == Vector3.UP:
			continue
		var nrm: Vector3 = bas * (face[0] as Vector3)
		var ux: Vector3 = bas * (face[1] as Vector3)
		var uy: Vector3 = bas * (face[2] as Vector3)
		var o := c + (nrm * float(face[3]) if face[0] == Vector3.RIGHT else bas * Vector3(fw * 0.5, 0, 0) + nrm * float(face[3])) + nrm * 0.0008
		for j in 3:
			var p := Vector2(rng.randf_range(-0.6, 0.1) * float(face[4]), lerpf(-0.6, 0.6, (j + rng.randf_range(0.2, 0.8)) / 3.0) * float(face[5]))
			for q in 2:
				var d := Vector2(float(face[4]) * rng.randf_range(0.22, 0.42), float(face[5]) * rng.randf_range(-0.22, 0.22))
				var w := size.y * rng.randf_range(0.018, 0.04)
				var e := p + d
				var up := Vector2(0, w)
				P.grp(st)
				CP._quad(st, o + ux * p.x + uy * p.y, o + ux * (p.x + d.x * 0.5) + uy * (p.y + d.y * 0.5 - up.y), o + ux * e.x + uy * e.y,
						o + ux * (p.x + d.x * 0.5) + uy * (p.y + d.y * 0.5 + up.y), vein, nrm)
				p = e + Vector2(float(face[4]) * 0.06, 0)
	P.grp0(st)


# ---------------------------------------------------------------- crates

# A slatted produce crate: w x d, h tall, open on top; its floor is at at.y + 0.05. (worn: its boards' edges eased and rubbed, 1,532
# triangles more; a heap of crates does without.)
static func crate(st: SurfaceTool, at: Vector3, w := 1.5, d := 1.5, h := 0.6, worn := true) -> void:
	var t := 0.035
	var post := 0.07
	w -= 0.007   # (as big as it always came out, now that its boards are drawn at full size)
	d -= 0.007
	var slats := func(c: Vector3, bw: float, th: float, bd: float, n: int, col: Color, bas: Basis, seed: int, hide: int) -> void:
		if worn:
			Grain.boards(st, c, bw, th, bd, n, col, bas, seed, hide)
		else:
			P.boards(st, c, bw, th, bd, n, col, bas, seed)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var foot := at + Vector3(sx * (w * 0.5 - post * 0.5 - t), h * 0.5, sz * (d * 0.5 - post * 0.5 - t))
			if worn:
				Grain.board(st, foot, Vector3(post, h - 0.0085, post), 0.005, CRATE.darkened(0.18), Basis(), 0, 0.012)
			else:
				P.sb(st, foot, Vector3(post, h - 0.0085, post), 0.0, CRATE.darkened(0.18), Basis(), 1)
	var rows := 3
	var bh := (h - 0.05) / rows - 0.03
	for i in rows:
		var y := 0.05 + bh * 0.5 + (bh + 0.03) * i
		var low := 0.015 if i == 0 else 0.0   # (the lowest boards reach down past the floor's top: they carry it)
		y -= low * 0.5
		for sz: float in [-1.0, 1.0]:
			slats.call(at + Vector3(0.0, y, sz * (d * 0.5 - t * 0.5)), w, bh + low, t, 1, CRATE, Basis(), i * 4 + int(sz) + 1, 0)
		for sx: float in [-1.0, 1.0]:
			slats.call(at + Vector3(sx * (w * 0.5 - t * 0.5), y, 0.0), d - t * 2.0, bh + low, t, 1, CRATE, Basis(Vector3.UP, PI * 0.5), i * 4 + int(sx) + 9, 0)
	slats.call(at + Vector3(0.0, 0.03, 0.0), w - t * 2.0, 0.03, d - t * 2.0 + 0.01, 7, CRATE.darkened(0.1), Basis(), 30, 16 | 32)
	# nail heads at the corners of every board
	for i in rows:
		var y := 0.05 + bh * 0.5 + (bh + 0.03) * i
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				P.into(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * sz), at + Vector3(sx * (w * 0.5 - 0.07), y, sz * (d * 0.5 - 0.0005))), func(tt: SurfaceTool):
					P.lathe(tt, [[0.0, 0.0, Color(0.3, 0.3, 0.32)], [0.012, 0.0], [0.01, 0.003], [0.0, 0.004]], Vector3.ZERO, 8))
