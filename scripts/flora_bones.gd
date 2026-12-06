# Real bones for the gardens (Ted, Dec 6: the hell bed's bone borders "look bad: make them look like real bones").
# The old border bone was a sausage with a ball at each end. These start from anatomy, at life size, and are drawn
# with flora.gd's kit (Bag, the "old bone" kind 20: stained, pitted joint ends, cleaner shafts), so they sit in the
# same MultiMeshes and the same material as the hell garden's plants:
#   femur      a slightly bowed shaft, its ends flaring; a ball head on an angled neck, the great and lesser
#              trochanters, two condyles at the knee with the kneecap's groove between them, a ridge down the back
#   tibia      the shin: a broad plateau on top, a crest down its front, the ankle knob, with the fibula beside it
#   humerus    the upper arm: a round head turned back, a flat flared elbow end with its two little knuckles
#   vertebra   a waisted drum, an arch behind it, a spine and two wings off it
#   phalanx    a finger bone: a hollowed base, a narrow waist, a pulley-shaped head (the grave fingers)
#   skull      the Demon Den's own skull (den_skull.gd), copied into this kit: used sparingly
# Every bone is built along +x in its own space and moved into place by `xf`. `border(variant)` meshes are what the
# hell bed lays round its edge (each lying on the ground, at rest on y = 0, BORDER_LEN[variant] long along x).
extends RefCounted

const Flora = preload("res://scripts/flora.gd")

const BONE := Color(0.84, 0.77, 0.62)
const KIND := 20
const BORDER := ["femur", "shin", "arm", "spine", "skull", "femur_old"]
# (lighter bones, for the borders: hundreds of them go round a big bed)
static var lite := false
const BORDER_LEN := {"femur": 0.45, "shin": 0.39, "arm": 0.33, "spine": 0.21, "skull": 0.19, "femur_old": 0.42}


# ---------------------------------------------------------------- building blocks

# A shaft along pts whose section is an oval: rz across (the bone's own z, kept level), ry up and down. `clean`
# at each point is the shader's UV.y (0 = a joint's stained end). caps: 1 first end, 2 last, 3 both.
static func shaft(b: Flora.Bag, pts: Array, rz: Array, ry: Array, clean: Array, col: Color, sides := 8, caps := 0, across := Vector3.BACK) -> void:
	if lite:
		sides = maxi(sides - 2, 4)
	var m := pts.size()
	var rows := []
	var side := across
	for i in m:
		var tg: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		side = (side - tg * side.dot(tg))
		if side.length() < 0.05:
			side = tg.cross(Vector3.UP if absf(tg.y) < 0.9 else Vector3.RIGHT)
		side = side.normalized()
		var up := side.cross(tg).normalized()
		var row := []
		for j in sides + 1:
			var a := TAU * j / sides
			var p: Vector3 = (pts[i] as Vector3) + side * cos(a) * float(rz[i]) + up * sin(a) * float(ry[i])
			var nn := (side * cos(a) / float(rz[i]) + up * sin(a) / float(ry[i])).normalized()
			row.append(b.put(p, nn, col, Vector2(KIND * 2.0 + float(j) / sides * 0.999, float(clean[i])), b.sway))
		rows.append(row)
	for i in m - 1:
		for j in sides:
			b.tri(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1])
			b.tri(rows[i][j], rows[i + 1][j + 1], rows[i + 1][j])
	for e in 2:
		if caps & (1 << e) == 0:
			continue
		var i := 0 if e == 0 else m - 1
		var o := 1 if e == 0 else m - 2
		var tg: Vector3 = ((pts[i] as Vector3) - (pts[o] as Vector3)).normalized()
		var mid := b.put((pts[i] as Vector3) + tg * minf(float(rz[i]), float(ry[i])) * 0.35, tg, col, Vector2(KIND * 2.0 + 0.5, float(clean[i])), b.sway)
		for j in sides:
			b.tri(rows[i][j], rows[i][j + 1], mid)


# A knob of bone (an egg, a little lumpy): r its half sizes in `bas`'s axes.
static func knob(b: Flora.Bag, at: Vector3, r: Vector3, col: Color, clean := 0.1, bas := Basis(), sides := 8, rings := 5, lump := 0.0, seed := 0.0) -> void:
	if lite:
		sides = maxi(sides - 2, 5)
		rings = maxi(rings - 1, 3)
	var rows := []
	for i in rings + 1:
		var a := -PI * 0.5 + PI * float(i) / rings
		var row := []
		for j in sides + 1:
			var t := TAU * j / sides
			var d := Vector3(cos(a) * cos(t), sin(a), cos(a) * sin(t))
			var k := 1.0 + lump * sin(t * 3.0 + a * 2.0 + seed * 5.0) * cos(a) + lump * 0.6 * sin(t * 5.0 - a * 3.0 + seed * 2.0) * cos(a)
			row.append(b.put(at + bas * (d * r * k), (bas * (d / r)).normalized(), col, Vector2(KIND * 2.0 + float(j) / sides * 0.999, clean + 0.08 * sin(t * 2.0 + seed)), b.sway))
		rows.append(row)
	for i in rings:
		for j in sides:
			if i > 0:   # (the first and last rings meet at a pole: half their triangles would have no area)
				b.tri(rows[i][j], rows[i][j + 1], rows[i + 1][j + 1])
			if i < rings - 1:
				b.tri(rows[i][j], rows[i + 1][j + 1], rows[i + 1][j])


# Move what was added to the bag since `from` by xf.
static func place(b: Flora.Bag, from: int, xf: Transform3D) -> void:
	var nb := xf.basis.inverse().transposed()
	for i in range(from, b.v.size()):
		b.v[i] = xf * b.v[i]
		b.n[i] = (nb * b.n[i]).normalized()


# Lift (or lower) what was added since `from` so its lowest point is at y = 0.
static func rest(b: Flora.Bag, from: int) -> void:
	var lo := 1e9
	for i in range(from, b.v.size()):
		lo = minf(lo, b.v[i].y)
	for i in range(from, b.v.size()):
		b.v[i].y -= lo


# A shaft's profile: n points from x0 to x1, radius r0 at the ends easing to r_mid in the middle (at `waist`).
static func _profile(x0: float, x1: float, n: int, r_end0: float, r_mid: float, r_end1: float, waist := 0.5) -> Array:
	var pts := []
	var rr := []
	var cl := []
	for i in n:
		var u := float(i) / (n - 1)
		pts.append(Vector3(lerpf(x0, x1, u), 0, 0))
		var f0 := pow(clampf(1.0 - u / waist, 0.0, 1.0), 2.2)
		var f1 := pow(clampf((u - waist) / (1.0 - waist), 0.0, 1.0), 2.2)
		rr.append(r_mid + (r_end0 - r_mid) * f0 + (r_end1 - r_mid) * f1)
		cl.append(clampf(minf(u, 1.0 - u) * 3.2, 0.0, 1.0))
	return [pts, rr, cl]


# ---------------------------------------------------------------- the bones (along +x, s = scale, 1 = life size)

# A thigh bone, 45 cm at s = 1, its head end at -x, the head turned toward +z, the front of the knee toward +y.
static func femur(b: Flora.Bag, xf: Transform3D, s := 1.0, col := BONE, sides := 8) -> void:
	var from := b.v.size()
	var pr := _profile(-0.172, 0.168, 7 if lite else 9, 0.019, 0.0138, 0.026, 0.45)
	var pts: Array = pr[0]
	for i in pts.size():   # (the shaft bows forward a little)
		var u := float(i) / (pts.size() - 1)
		pts[i] = Vector3(pts[i].x, 0.006 * sin(PI * u), 0)
	var rz := []
	var ry := []
	for i in pts.size():
		var u := float(i) / (pts.size() - 1)
		var r: float = pr[1][i]
		rz.append(r * lerpf(1.0, 1.35, smoothstep(0.7, 1.0, u)))   # (the knee end spreads sideways, flattens front to back)
		ry.append(r * lerpf(0.95, 0.72, smoothstep(0.7, 1.0, u)))
	shaft(b, pts, rz, ry, pr[2], col, sides)
	# the neck, up and in from the top of the shaft to the head
	shaft(b, [Vector3(-0.16, 0.0, 0.004), Vector3(-0.185, 0.003, 0.02), Vector3(-0.2, 0.005, 0.034)], [0.0125, 0.011, 0.0125], [0.016, 0.0135, 0.014], [0.3, 0.15, 0.05], col, sides)
	knob(b, Vector3(-0.207, 0.006, 0.042), Vector3.ONE * 0.0225, col.lightened(0.04), 0.05, Basis(), sides + 2, 6)
	knob(b, Vector3(-0.188, -0.001, -0.012), Vector3(0.021, 0.019, 0.016), col.darkened(0.03), 0.05, Basis(), sides, 5, 0.12, 1.0)   # great trochanter
	if not lite:
		knob(b, Vector3(-0.142, -0.011, 0.011), Vector3(0.008, 0.008, 0.007), col.darkened(0.06), 0.1, Basis(), 6, 3)              # lesser trochanter
	# the knee: two condyles, bulging back and down, the kneecap's groove between them in front
	for e: float in [-1.0, 1.0]:
		knob(b, Vector3(0.188, -0.007, e * 0.019), Vector3(0.026, 0.022, 0.016), col.darkened(0.02), 0.0, Basis(), sides, 5, 0.06, e)
		if not lite:
			knob(b, Vector3(0.172, 0.0, e * 0.031), Vector3(0.012, 0.012, 0.007), col.darkened(0.05), 0.1, Basis(), 6, 3)   # epicondyles
	knob(b, Vector3(0.18, 0.009, 0.0), Vector3(0.018, 0.009, 0.013), col.darkened(0.1), 0.0, Basis(), 6, 3)
	# the ridge down the back of the shaft
	if not lite:
		shaft(b, [Vector3(-0.1, -0.012, 0), Vector3(0.0, -0.0115, 0), Vector3(0.1, -0.0105, 0)], [0.003, 0.004, 0.003], [0.004, 0.0055, 0.004], [0.7, 0.9, 0.7], col.darkened(0.03), 4)
	if s != 1.0:
		place(b, from, Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO))
	place(b, from, xf)


# The shin bone with the fibula beside it (39 cm): knee end at -x.
static func tibia(b: Flora.Bag, xf: Transform3D, s := 1.0, col := BONE, sides := 8) -> void:
	var from := b.v.size()
	var pr := _profile(-0.17, 0.17, 8, 0.024, 0.012, 0.016, 0.6)
	var rz := []
	var ry := []
	for i in pr[0].size():
		var r: float = pr[1][i]
		rz.append(r * (1.25 if i == 0 else 1.0))
		ry.append(r * 0.95)
	shaft(b, pr[0], rz, ry, pr[2], col, sides)
	shaft(b, [Vector3(-0.15, 0.011, 0), Vector3(-0.05, 0.0125, 0), Vector3(0.08, 0.0105, 0)], [0.003, 0.0035, 0.002], [0.005, 0.006, 0.004], [0.6, 0.9, 0.8], col, 4)   # the crest
	knob(b, Vector3(-0.182, 0.0, 0.0), Vector3(0.017, 0.022, 0.038), col.darkened(0.02), 0.0, Basis(), sides + 2, 5, 0.05, 2.0)   # the plateau
	knob(b, Vector3(-0.15, 0.016, 0.0), Vector3(0.014, 0.008, 0.01), col.darkened(0.06), 0.15, Basis(), 6, 3)                   # tuberosity
	knob(b, Vector3(0.178, 0.0, 0.002), Vector3(0.014, 0.018, 0.022), col.darkened(0.03), 0.0, Basis(), sides, 4)
	knob(b, Vector3(0.19, 0.0, 0.02), Vector3(0.012, 0.01, 0.008), col.darkened(0.05), 0.0, Basis(), 6, 3)                       # inner ankle knob
	# the fibula: a thin bone a little behind, its head under the plateau's edge, its foot the outer ankle
	var fp := _profile(-0.16, 0.185, 6, 0.0075, 0.0055, 0.008, 0.5)
	var fz := []
	for i in fp[0].size():
		fp[0][i] = Vector3(fp[0][i].x, -0.004, -0.034 + 0.004 * sin(PI * float(i) / 5.0))
		fz.append(fp[1][i])
	shaft(b, fp[0], fz, fz, fp[2], col.darkened(0.04), 6)
	knob(b, Vector3(-0.165, -0.004, -0.034), Vector3(0.011, 0.01, 0.01), col.darkened(0.06), 0.0, Basis(), 6, 3)
	knob(b, Vector3(0.19, -0.004, -0.032), Vector3(0.012, 0.01, 0.009), col.darkened(0.06), 0.0, Basis(), 6, 3)
	if s != 1.0:
		place(b, from, Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO))
	place(b, from, xf)


# The upper arm bone (33 cm): shoulder end at -x, its head turned back (-y) and in (+z).
static func humerus(b: Flora.Bag, xf: Transform3D, s := 1.0, col := BONE, sides := 8) -> void:
	var from := b.v.size()
	var pr := _profile(-0.135, 0.14, 8, 0.016, 0.0108, 0.017, 0.5)
	var rz := []
	var ry := []
	for i in pr[0].size():
		var u := float(i) / float(pr[0].size() - 1)
		var r: float = pr[1][i]
		rz.append(r * lerpf(1.0, 1.7, smoothstep(0.65, 1.0, u)))
		ry.append(r * lerpf(1.0, 0.62, smoothstep(0.65, 1.0, u)))
	shaft(b, pr[0], rz, ry, pr[2], col, sides)
	knob(b, Vector3(-0.148, -0.006, 0.008), Vector3(0.022, 0.024, 0.023), col.lightened(0.04), 0.05, Basis(), sides + 2, 6)   # the head
	knob(b, Vector3(-0.14, 0.008, -0.012), Vector3(0.016, 0.013, 0.012), col.darkened(0.04), 0.1, Basis(), 6, 4, 0.1)           # greater tubercle
	# the elbow end: the pulley and the little ball beside it, a knob out each side
	knob(b, Vector3(0.152, -0.002, 0.008), Vector3(0.011, 0.011, 0.012), col.darkened(0.02), 0.0, Basis(), 7, 4)
	knob(b, Vector3(0.152, -0.002, -0.012), Vector3(0.01, 0.01, 0.009), col.darkened(0.02), 0.0, Basis(), 7, 4)
	for e: float in [-1.0, 1.0]:
		knob(b, Vector3(0.138, 0.0, e * 0.03), Vector3(0.01, 0.008, 0.008 if e > 0 else 0.006), col.darkened(0.05), 0.1, Basis(), 6, 3)
	if s != 1.0:
		place(b, from, Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO))
	place(b, from, xf)


# One vertebra (lower back), its body along x (the spine's line), its spine pointing up (+y) and back (-x).
static func vertebra(b: Flora.Bag, xf: Transform3D, s := 1.0, col := BONE, seed := 0.0) -> void:
	var from := b.v.size()
	# the body: a short waisted drum, its faces flat
	shaft(b, [Vector3(-0.013, 0, 0), Vector3(-0.007, 0, 0), Vector3(0.007, 0, 0), Vector3(0.013, 0, 0)], [0.024, 0.021, 0.021, 0.024], [0.018, 0.016, 0.016, 0.018], [0.25, 0.6, 0.6, 0.25], col, 9, 3)
	# the arch: up from each side of the body's back, over the hole for the cord
	var arch := []
	var ar := []
	for k in 7:
		var a := PI * k / 6.0
		arch.append(Vector3(0.0, 0.012 + 0.022 * sin(a), 0.018 * cos(a)))
		ar.append(0.0045 + 0.0015 * sin(a))
	shaft(b, arch, ar, ar, [0.4, 0.5, 0.6, 0.7, 0.6, 0.5, 0.4], col.darkened(0.04), 5, 0, Vector3.RIGHT)
	# the spine: a flat blade up and back with a knob on its end
	var tip := Vector3(-0.012 + 0.004 * sin(seed * 3.0), 0.062, 0)
	shaft(b, [Vector3(0, 0.032, 0), Vector3(-0.006, 0.048, 0), tip], [0.0035, 0.003, 0.0035], [0.008, 0.007, 0.006], [0.5, 0.6, 0.3], col, 5, 2)
	knob(b, tip, Vector3(0.006, 0.005, 0.005), col.darkened(0.05), 0.1, Basis(), 5, 3)
	# two wings, out to the sides, a little back and up
	for e: float in [-1.0, 1.0]:
		var w := Vector3(-0.004, 0.03, e * 0.045)
		shaft(b, [Vector3(0, 0.026, e * 0.014), Vector3(-0.002, 0.028, e * 0.03), w], [0.0045, 0.0035, 0.003], [0.004, 0.0035, 0.003], [0.5, 0.6, 0.3], col, 5, 2, Vector3.UP)
		knob(b, Vector3(0.008, 0.033, e * 0.01), Vector3(0.006, 0.004, 0.004), col.darkened(0.06), 0.2, Basis(), 5, 3)   # joints to the next
	if s != 1.0:
		place(b, from, Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO))
	place(b, from, xf)


# A finger bone from a to c, r its waist: a hollowed, flared base, a narrow waist, a head with a pulley's two lips.
static func phalanx(b: Flora.Bag, a: Vector3, c: Vector3, r: float, col := BONE, sides := 7, last := false) -> void:
	var d := (c - a)
	var len := d.length()
	d = d.normalized()
	var side := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
	var up := side.cross(d)
	var pts := []
	var rz := []
	var ry := []
	var cl := []
	var prof := [[0.0, 1.45], [0.1, 1.35], [0.3, 1.0], [0.55, 0.92], [0.8, 1.02], [0.93, 1.12] if not last else [0.9, 0.85]]
	for q: Array in prof:
		pts.append(a + d * len * float(q[0]))
		rz.append(r * float(q[1]) * 1.12)
		ry.append(r * float(q[1]) * 0.88)
		cl.append(clampf(minf(float(q[0]), 1.0 - float(q[0])) * 3.0, 0.0, 1.0))
	shaft(b, pts, rz, ry, cl, col, sides, 1, side)
	if last:   # the fingertip: a little spade-shaped tuft
		knob(b, a + d * len * 0.95, Vector3(r * 0.9, len * 0.12, r * 0.75), col.darkened(0.05), 0.1, Basis(side, d, up), sides, 3)
	else:
		for e: float in [-1.0, 1.0]:
			knob(b, a + d * len * 0.95 + side * e * r * 0.55, Vector3(r * 0.62, r * 0.75, r * 0.8), col.darkened(0.04), 0.05, Basis(side, d, up), 6, 3)


# The Den's skull, copied into a bag (kind 20 bone, the teeth a little paler). xf: its middle, face along +z.
static func skull(b: Flora.Bag, xf: Transform3D, s := 1.0, variant := 0) -> void:
	var DenSkull = load("res://scripts/den_skull.gd")
	var k := {}
	DenSkull.skull(k, Transform3D(), 1.0, variant)
	var from := b.v.size()
	for bucket: String in k:
		var st: SurfaceTool = k[bucket]
		st.index()
		st.generate_normals()
		var arr := st.commit_to_arrays()
		var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var cc: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var uu: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var base := b.v.size()
		for i in vv.size():
			var col: Color = (cc[i] if cc.size() > i else BONE) * Color(0.95, 0.91, 0.84)   # (a shade older than the Den's)
			var clean := 0.5 if bucket != "tooth" else 0.85
			if uu.size() > i:
				clean = clampf(uu[i].y * 1.4, 0.05, 1.0)
			b.put(vv[i], nn[i], col, Vector2(KIND * 2.0 + 0.5, clean), b.sway)
		# (the Den's triangles wind as Godot's front faces do, clockwise: Bag.tri would re-wind them by their normals)
		for i in range(0, ii.size(), 3):
			b.ix.append_array([base + ii[i], base + ii[i + 1], base + ii[i + 2]])
	if s != 1.0:
		place(b, from, Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3.ZERO))
	place(b, from, xf)


# ---------------------------------------------------------------- the hell bed's border pieces

# One piece of a border, lying at rest on y = 0, centred on x = 0 along x, BORDER_LEN[kind] long.
static func border(kind: String) -> ArrayMesh:
	return Flora.cached("bones_" + kind, func(b: Flora.Bag) -> void:
		lite = true
		match kind:
			"femur":
				femur(b, Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3.ZERO))
			"femur_old":   # an older one, darker, smaller, the other way round
				femur(b, Transform3D(Basis(Vector3.RIGHT, -0.3) * Basis(Vector3.UP, PI), Vector3.ZERO), 0.93, BONE.darkened(0.12), 7)
			"shin":
				tibia(b, Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3.ZERO))
			"arm":
				humerus(b, Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0, 0, 0.0)))
			"spine":   # four vertebrae still in a row, lying on their sides a little
				for i in 4:
					var a := 0.15 * sin(i * 1.7)
					vertebra(b, Transform3D(Basis(Vector3.RIGHT, -1.25 + a) * Basis(Vector3.UP, 0.08 * sin(i * 2.3)), Vector3(-0.075 + i * 0.05, 0.0, 0.006 * sin(i * 3.1))), 1.08, BONE.darkened(0.04 * (i % 2)), i)
			"skull":   # lying on its side a little, looking out of the bed (+z)
				skull(b, Transform3D(Basis(Vector3.BACK, 0.12) * Basis(Vector3.UP, 0.25), Vector3.ZERO), 1.0, 2)
		lite = false
		rest(b, 0))
