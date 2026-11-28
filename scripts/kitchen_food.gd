# The food of the rebuilt kitchen set, and the crates it comes in (refined_kitchen.gd puts them into models).
# Like kitchen_parts.gd: each function writes one thing into a SurfaceTool, standing on `at`, in vertex colours.
# Food keeps strong colours: the "bite" E action only takes a bite out of strongly coloured pieces (so never the
# plate or a bone).
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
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
static func patty(st: SurfaceTool, at: Vector3, r := 0.265, h := 0.15, kind := "cooked", cooked := true) -> void:
	var col: Color = {"cooked": BEEF, "raw": RAW, "trash": CHAR, "veg": VEG.darkened(0.12) if cooked else VEG.lightened(0.12)}[kind]
	var n := P.sides(r)
	# (a rough edge: the meat bulges and pinches a little all the way round)
	CP._lathe(st, [[0.0, 0.0], [r * 0.9, 0.0], [r, h * 0.3], [r, h * 0.7], [r * 0.9, h], [0.0, h]], n, func(i: int, _a: float) -> Color: return col.darkened(0.12) if i < 2 else col,
			at, func(i: int, a: float) -> float: return 1.0 + (0.03 * sin(a * 7.0 + 1.0) + 0.02 * sin(a * 13.0)) * float(i > 0 and i < 5))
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
		patty(t, Vector3(0, y, 0), 0.25, 0.09, "veg" if veg else "cooked")
		y += 0.092
		cheese_slice(t, Vector3(0, y, 0), 0.5, 0.5)
		y += 0.022
		tomato_slice(t, Vector3(0.02, y, 0.0), 0.225, 0.03)
		y += 0.031
		if veg:
			lettuce_leaf(t, Vector3(0, y - 0.005, 0), 0.27, 2.4)
			y += 0.016
		else:
			patty(t, Vector3(0, y, 0), 0.245, 0.08, "cooked")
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
	P.into(st, Transform3D(Basis(Vector3.BACK, PI * 0.5), at + Vector3(-len * 0.5 + body, r, 0.0)), func(t: SurfaceTool):
		# (lathed along what becomes -x: the fat end first)
		CP._lathe(t, [[0.0, 0.0], [r * 0.6, body * 0.04], [r * 0.95, body * 0.22], [r, body * 0.45], [r * 0.8, body * 0.72], [r * 0.42, body * 0.93], [r * 0.2, body], [0.0, body]], P.sides(r),
				func(i: int, a: float) -> Color: return col.lerp(top, clampf(-sin(a), 0.0, 1.0) * 0.7).darkened(0.1 * float(i > 5)), Vector3.ZERO,
				func(_i: int, a: float) -> float: return 1.0 + 0.03 * sin(a * 3.0)))
	if kind == "raw":   # the cut face at the fat end: paler meat, a ring of fat, the bone's end
		P.into(st, Transform3D(Basis(Vector3.BACK, PI * 0.5), at + Vector3(-len * 0.5 + body + 0.001, r, 0.0)), func(t: SurfaceTool):
			P.lathe(t, [[r * 0.5, -0.002, Color(0.98, 0.82, 0.8)], [r * 0.42, -0.003, RAW.lightened(0.2)], [r * 0.12, -0.003, BONE], [0.0, -0.003]], Vector3.ZERO, 16))
	var b0 := at + Vector3(-len * 0.5 + body - 0.04, r * 0.95, 0.0)
	var b1 := at + Vector3(len * 0.5 - 0.06, r * 0.8, 0.0)
	var bc := BONE if kind != "trash" else Color(0.45, 0.43, 0.4)
	P.tube(bone, [b0, b1], r * 0.14, bc, 10)
	for sz: float in [-1.0, 1.0]:
		P.blob(bone, b1 + Vector3(0.0, -r * 0.16, sz * r * 0.13), Vector3(r * 0.2, r * 0.16, r * 0.17), bc, 0.0, 0.0, Color(-1, 0, 0), 5)


# A steak: a thick cut with a rim of fat and a bone in it, lying flat.
static func steak(st: SurfaceTool, at: Vector3, w := 0.78, d := 0.66, h := 0.14) -> void:
	var outline := []
	for k in 22:
		var a := TAU * k / 22.0
		var rr := 1.0 + 0.12 * sin(a * 2.0 + 0.6) + 0.06 * sin(a * 3.0)
		outline.append(Vector2(cos(a) * w * 0.5 * rr / 1.15, sin(a) * d * 0.5 * rr / 1.15))
	P.slab(st, outline, 0.0, h, Color(0.99, 0.9, 0.85), at)                       # the fat, right round
	var inner := []
	for p: Vector2 in outline:
		inner.append(p * 0.86)
	P.slab(st, inner, h, h + 0.004, RAW, at, RAW.darkened(0.1))                      # the lean on top
	P.slab(st, P.circle(w * 0.085, 0.1, 0.4, 10), h + 0.004, h + 0.008, BONE, at + Vector3(w * 0.12, 0.0, d * 0.05))
	for k in 3:   # marbling
		P.hbox(st, at + Vector3(-w * 0.12 + 0.07 * k, h + 0.0045, -d * 0.12 + 0.05 * k), Vector3(w * 0.22, 0.001, 0.008), Color(0.98, 0.8, 0.78), Basis(Vector3.UP, 0.5 + 0.3 * k))


# Diced steak: a little heap of cubes over a patch `r` across (raw, or `seared`).
static func steak_cubes(st: SurfaceTool, at: Vector3, r := 0.2, n := 8, seared := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + n
	for k in n:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * r * (0.9 if k < n - 2 else 0.3)
		var s := rng.randf_range(0.1, 0.14) * (r / 0.2)
		var col := (BEEF if seared else RAW).darkened(rng.randf() * 0.12)
		P.sb(st, at + Vector3(cos(a) * d, s * 0.5 + (s * 0.9 if k >= n - 2 else 0.0), sin(a) * d), Vector3(s, s, s), s * 0.14, col,
				Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2) * float(k >= n - 2)), 2)


# ---------------------------------------------------------------- crates

# A slatted produce crate: w x d, h tall, open on top; its floor is at at.y + 0.05.
static func crate(st: SurfaceTool, at: Vector3, w := 1.5, d := 1.5, h := 0.6) -> void:
	var t := 0.035
	var post := 0.07
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			P.sb(st, at + Vector3(sx * (w * 0.5 - post * 0.5 - t), h * 0.5, sz * (d * 0.5 - post * 0.5 - t)), Vector3(post, h, post), 0.01, CRATE.darkened(0.18), Basis(), 1)
	var rows := 3
	var bh := (h - 0.05) / rows - 0.03
	for i in rows:
		var y := 0.05 + bh * 0.5 + (bh + 0.03) * i
		for sz: float in [-1.0, 1.0]:
			P.boards(st, at + Vector3(0.0, y, sz * (d * 0.5 - t * 0.5)), w, bh, t, 1, CRATE, Basis(), i * 4 + int(sz) + 1)
		for sx: float in [-1.0, 1.0]:
			P.boards(st, at + Vector3(sx * (w * 0.5 - t * 0.5), y, 0.0), d - t * 2.0, bh, t, 1, CRATE, Basis(Vector3.UP, PI * 0.5), i * 4 + int(sx) + 9)
	P.boards(st, at + Vector3(0.0, 0.03, 0.0), w - t * 2.0, 0.03, d - t * 2.0, 7, CRATE.darkened(0.1), Basis(), 30)
	# nail heads at the corners of every board
	for i in rows:
		var y := 0.05 + bh * 0.5 + (bh + 0.03) * i
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				P.into(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * sz), at + Vector3(sx * (w * 0.5 - 0.07), y, sz * (d * 0.5 + 0.0005))), func(tt: SurfaceTool):
					P.lathe(tt, [[0.0, 0.0, Color(0.3, 0.3, 0.32)], [0.012, 0.0], [0.01, 0.003], [0.0, 0.004]], Vector3.ZERO, 8))
