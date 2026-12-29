# The Oddest Cadet's flight suit (cadet_angel.gd, cadet_demon.gd), in either palette of cadet_look.gd: a padded suit cut like
# real clothing, half of it a synthesizer (the instrument itself is cadet_suit_gear.gd).
#   - upper: padded cloth pushed off the shared men's figure (tall_figure_m.gd, M) by pad(), hung as disco_angel.gd's is: a
#     quilted yoke over the shoulders down to a rounded cap on each arm, its edge piped; dark gussets from the sleeves'
#     undersides down his sides; rubber bellows at the elbows; gauntlet gloves locked on by metal rings; the neck's ring;
#   - lower: its own hips, thighs into rubber bellows round the knees with a quilted pad in front, shins into chunky boots
#     with a thick ribbed sole and a metal rim round the toe; a belt with a big knob for a buckle, a control box on his left
#     thigh, a pocket on the other, a thin light down each side.
# The neck's front is built up under the ring (_collar_push): the ring stands level, further out than his own chest.
# Model space at rest (tall_kit.gd: +Z his front, +X his left, the T-pose); one shader paints all of it.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const L = preload("res://scripts/tall/cadet_look.gd")
const G = preload("res://scripts/tall/cadet_suit_gear.gd")
const DA = preload("res://scripts/tall/disco_angel.gd")          # (how cloth hangs on this figure: its tables, the crotch)
const TK = preload("res://scripts/tall/theo_demon_kit.gd")

const TORSO_N := 36
const ARM_N := 16
const CAP := Vector2(0.372, 0.434)      # the yoke's cap ends this far out along the arm: under it, on top of it
const HEM_Y := 1.343             # where the jacket's cloth begins, behind its hem
const YOKE_Y := 1.772                   # its lower edge on the chest and the back
const BEL := Vector2(0.553, 0.707)      # the elbow's bellows, along the arm
const RIBS := 5
const WRIST := 0.888                    # the glove's ring

static var _cache := {}


static func add_upper(sk: Skeleton3D, variant: String) -> void:
	K.put(sk, "Cadet_Suit", _upper_mesh(), _mat(variant))
	K.put(sk, "Cadet_Gear", _gear_mesh(variant), _mat(variant))


static func add_lower(sk: Skeleton3D, variant: String) -> void:
	K.put(sk, "Cadet_Legs", _lower_mesh(), _mat(variant))


static func materials(variant: String) -> Array:
	return [_mat(variant)]


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# ================================================================ the upper's cloth

# How far inside the quilted yoke p is (> 0 inside), p on him at rest (SHADER has the same).
static func yoke_d(p: Vector3) -> float:
	var a := p.y - YOKE_Y
	var b := (lerpf(CAP.x, CAP.y, smoothstep(1.785, 1.885, p.y)) - absf(p.x)) * 0.94
	var h := maxf(0.05 - absf(a - b), 0.0) / 0.05
	return minf(a, b) - h * h * 0.0125


# [how far the cloth stands off him at p, how high its fold stands there (0 a hollow .. 1 a ridge)]
static func pad(p: Vector3) -> Vector2:
	var ax := absf(p.x)
	var arm := smoothstep(0.27, 0.37, ax)
	var h := 0.0
	var f := 0.0
	var quilt := 0.0032 * smoothstep(-0.002, 0.012, yoke_d(p))
	if arm < 1.0 and p.y > 1.33:
		var th := atan2(p.x - DA.HANG_C.x, p.z - DA.HANG_C.y)
		var at := absf(th)
		var sd := signf(p.x)
		var hang := 0.0
		if p.y > DA.HANG_Y0 and p.y < DA.HANG_TOP:
			hang = DA._look(DA._hang(), (p.y - DA.HANG_Y0) / (DA.HANG_TOP - DA.HANG_Y0), th / TAU) - Vector2(p.x - DA.HANG_C.x, p.z - DA.HANG_C.y).length()
			hang = maxf(hang, 0.0) * smoothstep(DA.HANG_TOP, 1.74, p.y) * smoothstep(0.31, 0.23, ax)
		# padded, bloused over the belt; soft tucks rising from it, two drags from the side of the waist up under the panel, a
		# long fold either side of the spine
		var ease := 0.0098 + 0.0115 * g(p.y - 1.434, 0.034)
		var fo := 0.0052 * g(p.y - 1.425, 0.04) * sin(at * 6.0 + 1.3 * sin(at * 2.0) + sd * 0.5) * smoothstep(0.02, 0.35, at) * smoothstep(3.1, 2.7, at)
		var dr := (p.y - 1.5) - 0.16 * (1.5 - at) + 0.01 * sd
		fo += 0.0055 * g(dr, 0.075) * smoothstep(2.0, 1.4, at) * smoothstep(0.7, 1.05, at) * sin(dr / 0.074 * PI + sd * 0.4)
		if at > 1.6:
			fo += 0.0028 * smoothstep(1.4, 1.46, p.y) * smoothstep(1.7, 1.56, p.y) * smoothstep(1.7, 2.1, at) * cos(at * 7.0)
		var on := smoothstep(1.336, 1.384, p.y)
		# (nothing inside the neck's ring)
		if p.y > 1.84:
			on *= smoothstep(0.104, 0.13, Vector2(p.x, p.z - M.neck_zc(p.y)).length())
		# (just above the hem no hollow goes deeper than another set's waistband stands)
		var low := 0.0125 * smoothstep(1.35, 1.37, p.y) * smoothstep(1.45, 1.41, p.y)
		h += (1.0 - arm) * maxf(on * (ease + hang + fo + quilt), low)
		f += (1.0 - arm) * on * fo
	if arm > 0.0:
		var c := M.arm_center(signf(p.x), ax)
		var phi := atan2(p.z - c.z, p.y - c.y)
		var ease := 0.0098 + 0.003 * smoothstep(0.36, 0.5, ax)
		var hang := (_sleeve_r(ax, phi) - Vector2(p.y - c.y, p.z - c.z).length()) * smoothstep(0.325, 0.39, ax)
		hang = maxf(hang, 0.0)
		# folds: the sleeve gathering onto the bellows' band above and below, a long one down the back of the arm, two soft
		# rolls where the forearm settles on the glove's ring
		var fo := 0.0052 * g(ax - (BEL.x - 0.03), 0.034) * sin((ax - BEL.x) / 0.04 * TAU + 0.8 * sin(phi + 0.5) + signf(p.x))
		fo += 0.0032 * smoothstep(0.4, -0.7, cos(phi)) * g(ax - 0.47, 0.06) * sin(phi * 2.0 + ax * 30.0)
		fo += 0.0052 * g(ax - (WRIST - 0.045), 0.05) * sin((ax - WRIST) / 0.052 * TAU + 0.7 * sin(phi + 0.6))
		fo += 0.004 * g(ax - (BEL.y + 0.03), 0.03) * sin((ax - BEL.y) / 0.045 * TAU + 0.9 * cos(phi))
		# (drawn in under the bands and the ring)
		var close := maxf(maxf(smoothstep(BEL.x - 0.02, BEL.x, ax) if ax < 0.63 else 0.0, smoothstep(BEL.y + 0.02, BEL.y, ax) if ax > 0.63 else 0.0), smoothstep(WRIST - 0.024, WRIST, ax))
		h += arm * ((ease + hang) * (1.0 - 0.45 * close) + fo * (1.0 - close) + quilt)
		f += arm * fo
	return Vector2(maxf(h, 0.0), clampf(0.5 + f / 0.0125, 0.0, 1.0))


# The sleeve's radius from the arm's middle, its hollows bridged (at ax along the arm, phi round it).
static func _sleeve_r(ax: float, phi: float) -> float:
	return DA._look(DA._sleeve(), (ax - DA.SLV_X0) / (DA.CUFF_X - DA.SLV_X0), phi / TAU)


# The cloth round the foot of the neck stands out to the ring all the way round, up from the chest and the shoulder blades.
static func _collar_push(p: Vector3) -> float:
	if p.y < 1.75 or p.y > 1.8965:
		return 0.0
	var q := Vector2(p.x, p.z - M.neck_zc(p.y))
	var want := 0.1312 + 0.13 * (1.893 - p.y)
	return maxf(M._smax(q.length(), want, 0.014) - q.length(), 0.0) * smoothstep(1.755, 1.85, p.y)


static func _upper_w(p: Vector3) -> Dictionary:
	var w := M.body_weights(p)
	if w.has("head"):
		# (the head turns inside the ring: only the soft neck under it goes with him)
		var k := smoothstep(0.112, 0.104, Vector2(p.x, p.z - M.neck_zc(p.y)).length())
		w["chest"] = float(w.get("chest", 0.0)) + float(w["head"]) * (1.0 - k)
		w["head"] = float(w["head"]) * k
	return w


# The finished figure mesh with its cloth (P_CLOTH) pushed out by pad() and the collar, its normals turned to match.
static func _dress(m: ArrayMesh, base: int, ys: Array) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var cu: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var push := PackedFloat32Array()
	push.resize(v.size())
	var e := 0.0016
	for i in v.size():
		if absf(cu[i * 4 + 3] - G.P_CLOTH) > 0.1:
			continue
		var p := v[i]
		var n := nr[i]
		var a := pad(p)
		var gx := Vector3(pad(p + Vector3(e, 0, 0)).x - pad(p - Vector3(e, 0, 0)).x, pad(p + Vector3(0, e, 0)).x - pad(p - Vector3(0, e, 0)).x,
				pad(p + Vector3(0, 0, e)).x - pad(p - Vector3(0, 0, e)).x) / (2.0 * e)
		gx -= n * gx.dot(n)
		if gx.length() > 1.2:
			gx = gx.normalized() * 1.2
		var q := p + n * a.x
		if col[i].a > 0.8:
			push[i] = _collar_push(q)
		else:
			# (a sleeve's root lies under the trunk's cloth beside the ring: two skins in one place would tear)
			q -= n * 0.0085 * smoothstep(0.225, 0.165, absf(p.x))
		if push[i] > 0.0:
			var u := Vector2(q.x, q.z - M.neck_zc(q.y)).normalized()
			q += Vector3(u.x, 0, u.y) * push[i]
		v[i] = q
		nr[i] = (n - gx).normalized()
		col[i].r = a.y
	# (round the built-up collar the light is the finished surface's own)
	for i in range(1, ys.size() - 1):
		for j in TORSO_N:
			var k := base + i * TORSO_N + j
			var w := smoothstep(0.0004, 0.004, maxf(push[k], maxf(push[k - TORSO_N], push[k + TORSO_N])))
			if w > 0.0:
				var da := v[base + i * TORSO_N + (j + 1) % TORSO_N] - v[base + i * TORSO_N + posmod(j - 1, TORSO_N)]
				var n := da.cross(v[k + TORSO_N] - v[k - TORSO_N]).normalized()
				if n.dot(nr[k]) < 0.0:
					n = -n
				nr[k] = nr[k].lerp(n, w).normalized()
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_COLOR] = col
	return _from(arr)


static func _from(arr: Array) -> ArrayMesh:
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# The whole upper's cloth and gloves, before what the gear covers is taken out.
static func _full_mesh() -> ArrayMesh:
	if _cache.has("full"):
		return _cache["full"]
	var b := K.Bag.new()
	b.use(_upper_w)
	b.paint(Color(0.5, 1, 1, 1), G.P_CLOTH)
	var ys: Array = M.torso_ys(HEM_Y, M.TOP_Y)
	M.torso(b, TORSO_N, 1.0, 0.0, HEM_Y)
	DA._seat(b, 0, 0.0)
	for side: float in [-1.0, 1.0]:
		b.paint(Color(0.5, 1, 1, 0.6), G.P_CLOTH)
		var up := []
		for x: float in M.arm_xs(M.ARM_X0, 0.32):
			up.append(x)
		for k in range(1, 12):
			up.append(lerpf(0.32, BEL.x + 0.004, k / 11.0))
		_sleeve_tube(b, side, up)
		var low := []
		for k in 11:
			low.append(lerpf(BEL.y - 0.004, WRIST + 0.006, k / 10.0))
		_sleeve_tube(b, side, low)
		_bellows(b, side)
		_glove(b, side)
	# the hips under the hem: plain and dark, drawn in, only there for another set's trousers to go on from
	b.paint(Color(0.3, 0, 1, 1), G.P_RUBBER)
	b.group()
	var hy := [0.955, 0.972, 0.99, 1.02, 1.06, 1.11, 1.17, 1.24, 1.3, 1.362]
	var rings := []
	for y: float in hy:
		var ring := []
		for s in 22:
			ring.append(M.torso_point(y, M._ring_a(s, 22, y, false), 1.0))
		rings.append(ring)
	var from: int = b.v.size()
	M._torso_tube(b, rings, true, hy, 22, 1.0, false)
	DA._seat(b, from, 0.0)
	for i in range(from, b.v.size()):
		b.v[i] = DA._tuck(b.v[i])
	G.tidy(b)
	var m := M.true_normals(b, b.commit())
	_cache["full"] = _dress(m, 0, ys)
	return _cache["full"]


static func _sleeve_tube(b, side: float, xs: Array) -> void:
	b.group()
	var rings := []
	M._mark(b, ["r", b.v.size(), xs, ARM_N, side])
	for x: float in xs:
		var ring := []
		for j in ARM_N:
			ring.append(M.arm_point(side, x, TAU * j / ARM_N))
		rings.append(ring)
	var base: int = b.v.size()
	b.tube(rings, false)
	for i in range(base, b.v.size()):
		var a := TAU * ((i - base) % ARM_N) / ARM_N
		b.uv[i] = Vector2(sin(a), cos(a))


# The elbow's bellows: rubber ribs between two flat bands that the sleeve is locked into.
static func _bellows(b, side: float) -> void:
	var rows := [[BEL.x - 0.006, 0.006, 0.2], [BEL.x - 0.006, 0.0165, 0.9], [BEL.x - 0.004, 0.0182, 1.0], [BEL.x + 0.007, 0.0182, 1.0], [BEL.x + 0.009, 0.0165, 0.8]]
	var x0 := BEL.x + 0.011
	var x1 := BEL.y - 0.011
	for i in RIBS:
		var w := (x1 - x0) / RIBS
		rows.append([x0 + w * i, 0.0055, 0.0])
		rows.append([x0 + w * (i + 0.28), 0.0155, 0.9])
		rows.append([x0 + w * (i + 0.72), 0.0155, 0.9])
	rows.append([x1, 0.0055, 0.0])
	rows.append_array([[BEL.y - 0.009, 0.0165, 0.8], [BEL.y - 0.007, 0.0182, 1.0], [BEL.y + 0.004, 0.0182, 1.0], [BEL.y + 0.006, 0.0165, 0.9], [BEL.y + 0.006, 0.006, 0.2]])
	_arm_rows(b, side, rows, 16, G.P_RUBBER)


# Rings round the arm from rows of [x, how far out of the bridged arm, light].
static func _arm_rows(b, side: float, rows: Array, n: int, part: float) -> void:
	var rings := []
	for e: Array in rows:
		var c := M.arm_center(side, e[0])
		var ring := []
		for j in n:
			var a := TAU * j / n
			var r := _sleeve_r(e[0], a) + float(e[1])
			ring.append(c + Vector3(0, cos(a) * r, sin(a) * r))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 0, 1, 1), part)
	var base: int = b.v.size()
	G.turned(b, rings, true)
	for i in rows.size():
		for j in n:
			b.col[base + i * n + j].r = rows[i][2]
		b.col[base + rows.size() * n + i].r = rows[i][2]


# The gauntlet: a metal ring with a dark groove locks it on; a stiff cuff narrowing to the wrist, a strap there, the hand a
# little thicker than his own, a padded guard over its back.
static func _glove(b, side: float) -> void:
	var x := WRIST
	_arm_rows(b, side, [[x - 0.004, 0.006, 0.3], [x - 0.003, 0.0165, 0.8], [x, 0.0185, 1.0], [x + 0.0085, 0.0185, 1.0], [x + 0.0095, 0.0155, 0.25], [x + 0.0125, 0.0155, 0.25],
			[x + 0.0135, 0.0185, 1.0], [x + 0.022, 0.0185, 1.0], [x + 0.0245, 0.0165, 0.8], [x + 0.025, 0.006, 0.3]], 20, G.P_METAL)
	var d := 0.0036
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var rings := []
	var shade := []
	for e: Array in [[0.0, 0.0125, 0.0, 0.4], [0.012, 0.0145, 0.0, 1.0], [0.03, 0.0125, 0.1, 1.0], [0.05, 0.0095, 0.4, 1.0], [0.068, 0.0075, 0.75, 0.8], [0.0745, 0.0068, 0.85, 0.35], [0.078, 0.0085, 0.9, 1.0],
			[0.094, 0.0085, 1.0, 1.0], [0.0975, 0.0065, 1.0, 0.35], [0.106, 0.003, 1.0, 0.5]]:
		var xx: float = x + 0.0225 + float(e[0])
		var c := M.arm_center(side, minf(xx, 1.0))
		var t := clampf((xx - 0.972) / 0.114, 0.0, 1.0)
		var hw := lerpf(0.0395, 0.0445, smoothstep(0.0, 0.45, t))
		var hh := lerpf(0.0285, 0.016, smoothstep(0.0, 0.7, t))
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			var r := _sleeve_r(minf(xx, DA.CUFF_X), a)
			var arm := c + Vector3(0, cos(a) * r, sin(a) * r)
			var palm := Vector3(xx * side, M.ARM_Y - 0.002 + cos(a) * hh, z0 + sin(a) * hw)
			var q := arm.lerp(palm, e[2])
			q.x = xx * side
			ring.append(q + Vector3(0, cos(a), sin(a)) * float(e[1]))
		rings.append(ring)
		shade.append(e[3])
	b.group()
	b.paint(Color(0, 1, 1, 1), G.P_GLOVE)
	var base: int = b.v.size()
	G.turned(b, rings)
	for i in rings.size():
		for j in 16:
			b.col[base + i * 16 + j].g = shade[i]
	b.group()
	b.paint(Color(0, 1, 1, 1), G.P_GLOVE)
	M.hand(b, side, d)
	# the guard: three padded bars across the back of the hand, a bigger one over the knuckles
	b.paint(Color(1, 1, 1, 1), G.P_GLOVE)
	var at := func(s: float, t: float, off: float) -> Vector3:
		var xx := lerpf(1.008, 1.076, t)
		var w := lerpf(-0.036, 0.036, s)
		var tt := clampf((xx - 0.972) / 0.114, 0.0, 1.0)
		var hw := lerpf(0.0395, 0.0445, smoothstep(0.0, 0.45, tt)) + d
		var hh := lerpf(0.0285, 0.016, smoothstep(0.0, 0.7, tt)) + d + 0.0025 * g(tt - 0.86, 0.1)
		var bar := 0.0028 * pow(absf(sin(PI * t * 3.0)), 0.6)
		return Vector3(xx * side, M.ARM_Y - 0.002 + sqrt(maxf(1.0 - (w / hw) * (w / hw), 0.0)) * hh + off + (bar if off > 0.002 else 0.0), z0 + w)
	G.plate(b, at, 5, 12, -0.002, 0.0042, 0.16)


static func _tm() -> TriangleMesh:
	if not _cache.has("tm"):
		_cache["tm"] = _full_mesh().generate_triangle_mesh()
	return _cache["tm"]


# What is seen of it: the cloth right under the chest panel and the module is never drawn.
static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var arr := _full_mesh().surface_get_arrays(0)
	var cu: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var hid := true
		for k in 3:
			var i := idx[t + k]
			var p := Vector3(cu[i * 4], cu[i * 4 + 1], cu[i * 4 + 2])
			var front := p.z > 0.0 and absf(p.x) < 0.118 and p.y > 1.503 and p.y < 1.752
			var back := p.z < 0.0 and absf(p.x) < 0.063 and p.y > 1.486 and p.y < 1.772
			hid = hid and (front or back)
		if not hid:
			keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
	arr[Mesh.ARRAY_INDEX] = keep
	_cache["upper"] = _from(arr)
	return _cache["upper"]


static func _gear_mesh(variant: String) -> ArrayMesh:
	var key := "gear_" + variant
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	var worn := variant == "demon"
	G.neck_ring(b)
	G.panel(b, _tm(), worn)
	G.module(b)
	G.cables(b, _tm(), worn)
	_piping(b)
	_hem(b)
	G.tidy(b)
	_cache[key] = b.commit()
	return _cache[key]


# The jacket's ribbed hem: it lies over another set's waistband and gives the cloth a clean end there. The suit's own belt
# covers it.
static func _hem(b) -> void:
	var rings := []
	var rows := [[1.3375, 0.001, 0.3], [1.338, 0.0112, 0.8], [1.3415, 0.0127, 1.0], [1.371, 0.0127, 1.0], [1.3745, 0.0112, 0.8], [1.377, 0.004, 0.3]]
	for e: Array in rows:
		rings.append(M.torso_ring(e[0], 32, e[1], 1.0))
	b.use(G.trunk_w)
	b.group()
	b.paint(Color(0.5, 1, 1, 1), G.P_BOOT)
	var base: int = b.v.size()
	G.turned(b, rings)
	for i in range(base, b.v.size()):
		b.col[i] = Color(0.5, rows[(i - base) / 32][2], 1, 1)


# The cord sewn into the yoke's edge: from under the chest panel out over the front of the arm, round the cap and back to
# the module, found by walking along yoke_d's 0 line on the figure and lying on the cloth there.
static func _piping(b) -> void:
	var bm := K.Bag.new()
	bm.use(M.rule())
	M.torso(bm, TORSO_N, 1.0, 0.0, 1.5)
	M.arm(bm, 1.0)
	var tm: TriangleMesh = bm.commit().generate_triangle_mesh()
	var p := Vector3(0.12, YOKE_Y, 0.12)
	var hit := tm.intersect_ray(Vector3(p.x, p.y, 1.0), Vector3(0, 0, -1))
	p = hit["position"]
	var n: Vector3 = hit["normal"]
	if n.z < 0.0:
		n = -n
	var path := []
	var last := Vector3(1, 0, 0)
	for step in 90:
		path.append([p, n])
		var e := 0.002
		var gr := Vector3(yoke_d(p + Vector3(e, 0, 0)) - yoke_d(p - Vector3(e, 0, 0)), yoke_d(p + Vector3(0, e, 0)) - yoke_d(p - Vector3(0, e, 0)), 0.0) / (2.0 * e)
		gr -= n * gr.dot(n)
		var t := n.cross(gr).normalized()
		if t.dot(last) < 0.0:
			t = -t
		last = t
		var q := p + t * 0.0165 - gr * yoke_d(p) / maxf(gr.length_squared(), 0.05)
		hit = tm.intersect_ray(q + n * 0.06, -n)
		if hit.is_empty():
			break
		var n2: Vector3 = hit["normal"]
		if n2.dot(n) < 0.0:
			n2 = -n2
		n = n.lerp(n2, 0.55).normalized()
		p = hit["position"]
		if p.z < 0.0 and p.x < 0.075:
			break
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		var pts := []
		for e: Array in path:
			var q := Vector3((e[0] as Vector3).x * side, (e[0] as Vector3).y, (e[0] as Vector3).z)
			var nn := Vector3((e[1] as Vector3).x * side, (e[1] as Vector3).y, (e[1] as Vector3).z)
			pts.append(q + nn * (pad(q).x + 0.0012))
		b.group()
		b.paint(Color(0.75, 0, 1, 1), G.P_RUBBER)
		b.round_tube(pts, Vector3(0, 0, 1), 4, func(_t: float) -> float: return 0.0038, false)


# ================================================================ the trousers

const LEG_N := 28
const SEAM_B := 23                       # column 0 .. SEAM_B from the fly round the outside to the seat's seam, on to LEG_N inside
const SPLIT_Y := 0.95                    # the crotch
const KNEE_B := Vector2(0.522, 0.718)    # the knee's bellows, up the leg
const SHIN_Y := 0.32
const SOLE := 0.052


# A point of his left leg's trousers at height y, a round it from the front toward the outside: [point, how high its fold
# stands].
static func _leg_pt(y: float, a: float) -> Array:
	var ease := lerpf(0.0125, 0.0105, smoothstep(0.86, 0.74, y))
	var p := M.leg_point(1.0, y, a, ease)
	var c := M.leg_center(1.0, y)
	var o := Vector3(p.x - c.x, 0, p.z - c.z).normalized()
	# a broad drag across the thigh from the crotch, two rolls where the cloth settles on the knee's band
	var f := 0.0022 * g(y - 0.88, 0.07) * smoothstep(0.6, -0.6, sin(a)) * sin((y + 0.05 * absf(wrapf(a + 1.2, -PI, PI))) / 0.13 * TAU)
	f += 0.0046 * g(y - 0.768, 0.04) * sin((y - 0.718) / 0.05 * TAU + 0.9 * sin(a + 0.7))
	f += 0.0042 * g(y - 0.47, 0.05) * sin((y - 0.522) / 0.05 * TAU + 0.8 * cos(a))
	var close := maxf(smoothstep(KNEE_B.y + 0.022, KNEE_B.y, y), smoothstep(KNEE_B.x - 0.02, KNEE_B.x, y) if y < 0.62 else 0.0)
	return [p + o * (f * (1.0 - close) - 0.0045 * close), clampf(0.5 + f / 0.0095, 0.0, 1.0)]


# A point of the trousers over the thighs, a round the leg: disco_angel.gd's _hip_pt (the thigh and the hips in one soft
# surface, cut at the middle; under the crotch it lets go of the hips), on this suit's own leg.
static func _hip_pt(side: float, y: float, a: float, seam: bool, inner: bool) -> Array:
	var c3 := M.leg_center(1.0, minf(y, M.LEG_TOP))
	var c := Vector2(c3.x, c3.z)
	var dir := Vector2(sin(a), cos(a))
	var f := 0.5
	var rl := 0.0
	if y < M.LEG_TOP:
		var q := _leg_pt(y, a)
		var o := Vector2((q[0] as Vector3).x, (q[0] as Vector3).z) - c
		rl = o.length()
		f = q[1]
		if not seam:
			dir = o / maxf(rl, 1e-6)
		rl *= lerpf(1.0, 0.85, smoothstep(1.06, 1.18, y))
	var own := DA._hip_reach(maxf(y, DA.HIP_Y0), c, dir)
	var mid := 1.0 if (inner or seam) else 1.0 - smoothstep(0.0, 0.085, c.x + dir.x * own)
	var from := lerpf(1.06, DA.HIP_Y0, mid)
	var rh := maxf(own, DA._hip_reach(from, c, dir)) if from > y else own
	var wall := c.x / maxf(-dir.x, 1e-4) if dir.x < 0.0 else 9.0
	if seam:
		rh = minf(rh, wall)
	var k := lerpf(0.04, 0.06, smoothstep(0.2, -0.5, dir.y))
	var h := maxf(k - absf(rl - rh), 0.0) / k
	var r := minf(maxf(rl, rh) + h * h * k * 0.25 * (0.0 if seam else 1.0), wall)
	var let := lerpf(smoothstep(0.8, 1.05, y), 1.0 if y >= SPLIT_Y else smoothstep(0.905, SPLIT_Y, y), mid)
	r = lerpf(maxf(rl, minf(own, wall) if y >= DA.HIP_Y0 else 0.0), r, let)
	return [Vector3((c.x + dir.x * r) * side, y, c.y + dir.y * r), lerpf(0.5, f, smoothstep(1.0, 0.85, y))]


static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()                                 # (one group: the halves share their normals along the seams)
	var ys := [1.35, 1.32, 1.29, 1.255, 1.22, 1.185, 1.15, 1.12, 1.095, 1.073, 1.054, 1.037, 1.021, 1.006, 0.992, 0.978, 0.964, 0.95, 0.941, 0.929, 0.913, 0.893, 0.868, 0.838,
			0.806, 0.783, 0.762, 0.742, 0.727, 0.712]
	for side: float in [-1.0, 1.0]:
		var ids := []
		for y: float in ys:
			# where the seams are, seen from the leg's middle
			var yh := maxf(y, DA.HIP_Y0)
			var c := M.leg_center(1.0, minf(yh, M.LEG_TOP))
			var u := (yh - DA.HIP_Y0) / (DA.HIP_Y1 - DA.HIP_Y0)
			var fz := DA._look(DA._hips(), u, 0.0) + DA.HIP_D + DA.HANG_C.y
			var bz := -DA._look(DA._hips(), u, 0.5) - DA.HIP_D + DA.HANG_C.y
			var k := smoothstep(0.7, SPLIT_Y, y)
			var af := lerpf(deg_to_rad(-62.0), atan2(-c.x, fz - c.z), k)
			var ab := lerpf(deg_to_rad(242.0), TAU + atan2(-c.x, bz - c.z), k)
			var row := []
			for j in LEG_N + 1:
				var jt := float(j) / SEAM_B
				jt -= 0.62 * smoothstep(0.84, 0.95, y) * sin(TAU * jt) / TAU
				var a := lerpf(af, ab, jt) if j <= SEAM_B else lerpf(ab, af + TAU, float(j - SEAM_B) / (LEG_N - SEAM_B))
				var q: Array
				if y > 0.8:
					q = _hip_pt(side, y, a, j == 0 or j == SEAM_B or j == LEG_N, j > SEAM_B and j < LEG_N)
				else:
					q = _leg_pt(y, a)
					q[0].x *= side
				if y == SPLIT_Y and (j == 0 or j >= SEAM_B):
					q[0].x = 0.0
				b.paint(Color(q[1], 1, 1, 0.3), G.P_CLOTH)
				row.append(b.add(q[0], Vector2(a / TAU, y)))
			ids.append(row)
		for i in ids.size() - 1:
			for j in LEG_N:
				if j >= SEAM_B and float(ys[i + 1]) >= SPLIT_Y:
					continue
				var m: Vector3 = (b.v[ids[i][j]] + b.v[ids[i + 1][j + 1]]) * 0.5
				var c := M.leg_center(side, clampf(m.y, 0.1, M.LEG_TOP))
				var o := Vector3(m.x - c.x, 0, m.z - c.z)
				if j >= SEAM_B and m.y > 0.9:
					o.y = -0.2
				b.tri(ids[i][j], ids[i][j + 1], ids[i + 1][j + 1], o)
				b.tri(ids[i][j], ids[i + 1][j + 1], ids[i + 1][j], o)
	DA._soften_crotch(b)
	for side: float in [-1.0, 1.0]:
		_shin(b, side)
		_knee(b, side)
	_belt(b)
	_thigh_box(b)
	_pocket(b)
	b.use(DA._boot_w)
	for side: float in [-1.0, 1.0]:
		_boot(b, side)
	G.tidy(b)
	_cache["lower"] = b.commit()
	return _cache["lower"]


static func _shin(b, side: float) -> void:
	var rings := []
	var folds := []
	for y: float in [0.532, 0.515, 0.495, 0.473, 0.45, 0.42, 0.38, SHIN_Y]:
		var ring := []
		for j in 18:
			var q := _leg_pt(y, TAU * j / 18.0)
			ring.append(Vector3(q[0].x * side, y, q[0].z))
			folds.append(q[1])
		rings.append(ring)
	b.group()
	b.paint(Color(0.5, 1, 1, 0.3), G.P_CLOTH)
	var base: int = b.v.size()
	b.tube(rings, false, [], true)
	for i in folds.size():
		b.col[base + i].r = folds[i]
	for i in rings.size():
		b.col[base + folds.size() + i].r = folds[i * 18]


# The knee: rubber bellows all round between two bands, a quilted pad over the front.
static func _knee(b, side: float) -> void:
	var y1 := KNEE_B.y
	var y0 := KNEE_B.x
	var rows := [[y1 + 0.006, 0.004, 0.2], [y1 + 0.006, 0.0145, 0.9], [y1 + 0.004, 0.0162, 1.0], [y1 - 0.009, 0.0162, 1.0], [y1 - 0.011, 0.0145, 0.8]]
	var a1 := y1 - 0.014
	var a0 := y0 + 0.014
	for i in 5:
		var w := (a0 - a1) / 5.0
		rows.append([a1 + w * i, 0.004, 0.0])
		rows.append([a1 + w * (i + 0.27), 0.0128, 0.85])
		rows.append([a1 + w * (i + 0.73), 0.0128, 0.85])
	rows.append([a0, 0.004, 0.0])
	rows.append_array([[y0 + 0.011, 0.0145, 0.8], [y0 + 0.009, 0.0162, 1.0], [y0 - 0.004, 0.0162, 1.0], [y0 - 0.006, 0.0145, 0.9], [y0 - 0.006, 0.004, 0.2]])
	var rings := []
	for e: Array in rows:
		var ring := []
		for j in 16:
			ring.append(M.leg_point(side, e[0], TAU * j / 16.0, e[1]))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 0, 1, 1), G.P_RUBBER)
	var base: int = b.v.size()
	G.turned(b, rings)
	for i in rows.size():
		for j in 16:
			b.col[base + i * 16 + j].r = rows[i][2]
	var at := func(s: float, t: float, d: float) -> Vector3:
		var y := lerpf(0.541, 0.699, t)
		# (rounded: its corners drawn in)
		var w := 1.02 * (1.0 - 0.3 * pow(absf(2.0 * t - 1.0), 3.0))
		var a := lerpf(-w, w, s)
		var dome := 0.007 * (1.0 - pow(absf(2.0 * s - 1.0), 2.0)) * (1.0 - pow(absf(2.0 * t - 1.0), 2.0))
		var puff := 0.0032 * pow(absf(sin(PI * t * 4.0)), 0.6)
		# (its edge goes down into the rubber: from behind no gap shows)
		return M.leg_point(side, y, a, lerpf(0.001, 0.0118 + d, smoothstep(0.0, 0.005, d)) + ((dome + puff) if d > 0.004 else 0.0))
	b.paint(Color(1, 1, 1, 0.1), G.P_CLOTH)
	G.plate(b, at, 7, 11, 0.0, 0.0125, 0.12, Color(1, 1, 1, 0.1))


const BELT_Y := 1.352


# A wide webbing belt; its buckle is the master knob: a big metal dial in a ring.
static func _belt(b) -> void:
	var rows := [[-0.0285, 0.003, 0.3], [-0.028, 0.0132, 0.9], [-0.025, 0.0158, 1.0], [0.0, 0.0164, 1.0], [0.026, 0.0162, 1.0], [0.0295, 0.0142, 0.9], [0.03, 0.003, 0.3]]
	var rings := []
	for e: Array in rows:
		rings.append(M.torso_ring(BELT_Y + float(e[0]), 32, float(e[1]), 1.0))
	b.use(G.trunk_w)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), G.P_BOOT)
	var base: int = b.v.size()
	G.turned(b, rings)
	for i in range(base, b.v.size()):
		b.col[i] = Color(0.5, rows[(i - base) / 32][2], 1, 1)
		b.uv[i] = Vector2(b.v[i].x, b.v[i].y - BELT_Y)
	var o := M.torso_front(BELT_Y, 0.0, 0.0157, 1.0)
	var n := M.torso_normal(BELT_Y, PI * 0.5, 1.0)
	b.paint(Color(1, 1, 1, 1), G.P_METAL)
	G.lathe(b, o, n, [[-0.006, 0.037], [0.004, 0.0375], [0.0068, 0.0355], [0.0068, 0.0318], [0.0035, 0.0295], [0.0035, 0.0]], 24)
	var t := Transform3D(Basis(Vector3(1, 0, 0), n.cross(Vector3(1, 0, 0)), n), o + n * 0.0035)
	G.knob(b, t, 0.0255, -0.7, 0.5)


# A small control box strapped to the outside of his left thigh: two knobs, a lamp, a cable up to the belt.
const BOX := Vector3(0.036, 0.05, 0.011)        # (flat: coats hang over it)


static func _thigh_box(b) -> void:
	var y := 0.905
	var a := 1.22
	var p := _thigh(1.0, y, a, 0.0)
	var c := M.leg_center(1.0, y)
	var n := Vector3(p.x - c.x, 0.0, p.z - c.z).normalized()
	var along := (_thigh(1.0, y + 0.03, a, 0.0) - _thigh(1.0, y - 0.03, a, 0.0)).normalized()
	n = (n - along * n.dot(along)).normalized()
	var t := Transform3D(Basis(along.cross(n), along, n), p + n * 0.0045)
	var w := M.body_weights(p)
	b.use(func(_q: Vector3) -> Dictionary: return w)
	var rows := []
	var uvs := []
	var uv2s := []
	for e: Array in [[1.0, -1.1], [1.0, 0.6], [0.955, 0.9], [0.86, 1.0], [0.0, 1.0]]:
		var row := []
		var uv := []
		var uv2 := []
		for j in 16:
			var an := TAU * (j + 0.5) / 16.0
			var q := Vector2(G._sq(cos(an), 0.35) * BOX.x, G._sq(sin(an), 0.35) * BOX.y)
			q -= q.normalized() * BOX.x * (1.0 - float(e[0]))
			if float(e[0]) == 0.0:
				q = Vector2.ZERO
			row.append(t * Vector3(q.x, q.y, BOX.z * float(e[1])))
			uv.append(q)
			uv2.append(Vector2(2, 0))
		rows.append(row)
		uvs.append(uv)
		uv2s.append(uv2)
	b.group()
	b.paint(Color(1, 1, 1, 1), G.P_PLATE)
	b.grid(rows, func(q: Vector3) -> Vector3: return (q - t.origin) + n * 0.004, true, uvs, uv2s)
	var face := t * Transform3D(Basis(), Vector3(0, 0, BOX.z))
	for e: Array in G.KNOBS:
		if e[0] == 2:
			G.knob(b, face * Transform3D(Basis(), Vector3(e[1], e[2], 0)), e[3], e[4], e[5])
	G.lens(b, face * Transform3D(Basis(), Vector3(0, -0.021, 0)), 0.017, 0.0068, 0.004, 5, 1.0, 0.0, 10)
	# its strap round the thigh
	b.use(M.rule())
	var rings := []
	for e: Array in [[-0.0135, -0.004], [-0.013, 0.0038], [0.013, 0.0038], [0.0135, -0.004]]:
		var ring := []
		for j in 20:
			ring.append(_thigh(1.0, y + float(e[0]), TAU * j / 20.0, e[1]))
		rings.append(ring)
	b.group()
	b.paint(Color(0.5, 1, 1, 1), G.P_BOOT)
	var base: int = b.v.size()
	G.turned(b, rings)
	for i in range(base, b.v.size()):
		b.uv[i] = Vector2(b.v[i].z, b.v[i].y - y)
	# the cable: out of the box's top, up over his hip and in behind the belt
	var pts := [t * Vector3(0, BOX.y - 0.004, 0.004), t * Vector3(0, BOX.y + 0.02, 0.005)]
	for q: Vector2 in [Vector2(1.02, 1.24), Vector2(1.1, 1.17), Vector2(1.19, 1.1), Vector2(1.28, 1.07)]:
		pts.append(_out_hip(q.x, q.y, 0.0085))
	pts.append(_out_hip(1.312, 1.07, 0.004))
	pts.append(_out_hip(1.335, 1.07, -0.006))
	pts.append(_out_hip(1.35, 1.07, -0.012))
	G.cable(b, pts, 1.0)
	G.plug(b, pts[0], along)


# On the trousers' thigh at height y, a round it, `d` off the cloth.
static func _thigh(side: float, y: float, a: float, d: float) -> Vector3:
	var p: Vector3 = (_hip_pt(1.0, y, a, false, false) if y > 0.8 else _leg_pt(y, a))[0]
	var c := M.leg_center(1.0, y)
	p += Vector3(p.x - c.x, 0.0, p.z - c.z).normalized() * d
	return Vector3(p.x * side, p.y, p.z)


# On the trousers' hips at height y, th round from the front toward his left, `d` off them.
static func _out_hip(y: float, th: float, d: float) -> Vector3:
	var r := DA._look(DA._hips(), (y - DA.HIP_Y0) / (DA.HIP_Y1 - DA.HIP_Y0), th / TAU) + DA.HIP_D
	var q := Vector2(sin(th), cos(th)) * r + DA.HANG_C
	if y < 1.15:
		# (the outside of the thigh, where that stands further out)
		var a := lerpf(1.22, th, smoothstep(0.95, 1.1, y))
		var p: Vector3 = _hip_pt(1.0, y, a, false, false)[0]
		q = Vector2(p.x, p.z)
	return Vector3(q.x + sin(th) * d, y, q.y + cos(th) * d)


# A padded pocket on the outside of his right thigh, its flap buttoned over.
static func _pocket(b) -> void:
	b.use(M.rule())
	var at := func(s: float, t: float, d: float) -> Vector3:
		var a := lerpf(0.72, 1.92, s)
		var bulge := 0.009 * sin(PI * clampf(s, 0.0, 1.0)) * (1.0 - 0.75 * t) if d > 0.004 else 0.0
		return _thigh(-1.0, lerpf(0.815, 0.945, t), a, d + bulge - 0.001)
	G.plate(b, at, 8, 7, 0.0, 0.0085, 0.1, Color(0.6, 1, 1, 0.1))
	var flap := func(s: float, t: float, d: float) -> Vector3:
		var a := lerpf(0.69, 1.95, s)
		var y := lerpf(0.905 - 0.014 * (1.0 - absf(2.0 * s - 1.0)), 0.96, t)
		var bulge := 0.009 * sin(PI * clampf(s, 0.0, 1.0)) * (0.55 - 0.35 * t) + 0.0065 * (1.0 - t)
		return _thigh(-1.0, y, a, d + bulge)
	G.plate(b, flap, 8, 5, 0.0, 0.0062, 0.1, Color(1, 1, 1, 0.1))
	var o: Vector3 = flap.call(0.5, 0.2, 0.006)
	var n := (o - M.leg_center(-1.0, o.y)) * Vector3(1, 0, 1)
	b.paint(Color(1, 1, 1, 1), G.P_METAL)
	G.lathe(b, o, n, [[-0.002, 0.0078], [0.002, 0.0078], [0.0035, 0.0058], [0.0042, 0.0]], 10)


# ================================================================ the boots

# [y, back, front (z), half width at the heel, at the ball]
const BOOT := [[0.046, -0.137, 0.233, 0.0505, 0.0595], [0.066, -0.14, 0.237, 0.052, 0.061], [0.083, -0.14, 0.232, 0.0525, 0.06], [0.0965, -0.139, 0.22, 0.0525, 0.058], [0.107, -0.138, 0.201, 0.0525, 0.0555],
		[0.115, -0.137, 0.178, 0.0525, 0.054], [0.122, -0.136, 0.152, 0.0525, 0.0535], [0.13, -0.135, 0.122, 0.0525, 0.053], [0.14, -0.134, 0.093, 0.0525, 0.053], [0.154, -0.133, 0.066, 0.0525, 0.0525],
		[0.172, -0.1315, 0.045, 0.053, 0.053], [0.195, -0.1305, 0.032, 0.0545, 0.0545], [0.225, -0.13, 0.028, 0.058, 0.058], [0.262, -0.1295, 0.033, 0.0625, 0.0625], [0.3, -0.128, 0.042, 0.0665, 0.0665],
		[0.33, -0.1265, 0.0495, 0.0695, 0.0695]]


static func _boot_row(y: float) -> Array:
	for i in BOOT.size() - 1:
		if y <= float(BOOT[i + 1][0]) or i == BOOT.size() - 2:
			var t := clampf((y - float(BOOT[i][0])) / (float(BOOT[i + 1][0]) - float(BOOT[i][0])), 0.0, 1.0)
			var out := []
			for k in 5:
				out.append(lerpf(BOOT[i][k], BOOT[i + 1][k], t))
			return out
	return BOOT[-1]


# A point of the boot at one of its rows, a round it from the toe toward the outside, `d` further out.
static func _boot_pt(side: float, e: Array, a: float, d := 0.0) -> Vector3:
	var y: float = e[0]
	var half := (float(e[2]) - float(e[1])) * 0.5
	var mid := (float(e[2]) + float(e[1])) * 0.5
	var foot := smoothstep(0.17, 0.11, y)
	var z := G._sq(cos(a), lerpf(1.0, 0.8, foot))
	var w := lerpf(e[3], e[4], smoothstep(-0.7, 0.3, z)) + d
	# (the toe's inner side runs straighter than its outer)
	var x := G._sq(sin(a), lerpf(0.95, 0.6, foot)) * w
	return Vector3((M.HIP_X + x + 0.005 * foot * smoothstep(0.2, 1.0, z) * -1.0) * side, y, mid + z * (half + d))


static func _boot(b, side: float) -> void:
	var n := 20
	var rings := []
	for e: Array in BOOT:
		var ring := []
		for j in n:
			ring.append(_boot_pt(side, e, TAU * j / n))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), G.P_BOOT)
	b.tube(rings, false)
	# the padded collar round its top, rolled in to the shin
	var top: Array = BOOT[-1]
	rings = []
	for q: Vector2 in [Vector2(0.0, -0.012), Vector2(0.0055, -0.008), Vector2(0.009, 0.006), Vector2(0.0065, 0.019), Vector2(-0.002, 0.025), Vector2(-0.013, 0.021), Vector2(-0.017, 0.004)]:
		var ring := []
		for j in 16:
			var p := _boot_pt(side, top, TAU * j / 16.0, q.x)
			p.y += q.y
			ring.append(p)
		rings.append(ring)
	b.group()
	b.paint(Color(0.8, 0, 1, 1), G.P_RUBBER)
	G.turned(b, rings)
	# the sole: a thick slab, cut up under the arch, lifted a little at the toe
	rings = []
	var foot: Array = BOOT[0]
	for q: Vector2 in [Vector2(-0.05, 0.0), Vector2(-0.004, 0.0), Vector2(0.004, 0.1), Vector2(0.0075, 0.28), Vector2(0.0075, 0.8), Vector2(0.005, 0.96), Vector2(-0.006, 1.0)]:
		var ring := []
		for j in 26:
			var p := _boot_pt(side, foot, TAU * j / 26.0, q.x)
			if q.x < -0.02:
				p.x = M.HIP_X * side        # (its underside closes along the middle)
			var low := 0.0135 * smoothstep(-0.045, -0.025, p.z) * smoothstep(0.045, 0.02, p.z) + 0.011 * smoothstep(0.15, 0.24, p.z)
			p.y = lerpf(low, SOLE + 0.009 * smoothstep(0.17, 0.235, p.z), q.y)
			ring.append(p)
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), G.P_RUBBER)
	var base: int = b.v.size()
	G.turned(b, rings, true)
	var run := 0.0
	var at := []
	for j in 27:
		if j > 0:
			run += (rings[4][j % 26] as Vector3).distance_to(rings[4][j - 1])
		at.append(run)
	for i in rings.size():
		for j in 26:
			b.uv[base + i * 26 + j] = Vector2(at[j], [0.0, 0.0, 0.1, 0.28, 0.8, 0.96, 1.0][i])
		b.uv[base + rings.size() * 26 + i] = Vector2(at[26], [0.0, 0.0, 0.1, 0.28, 0.8, 0.96, 1.0][i])
	# the metal rim round the toe, standing on the sole
	var path := []
	var ups := []
	for i in 15:
		var a := lerpf(-1.42, 1.42, i / 14.0)
		var p := _boot_pt(side, _boot_row(0.0665), a, -0.0008)
		p.y -= 0.026 * smoothstep(0.9, 1.45, absf(a))        # (its ends run down into the sole)
		p.y += 0.009 * smoothstep(0.17, 0.235, p.z)
		path.append(p)
		var c := Vector3(M.HIP_X * side, p.y, 0.13)
		ups.append((p - c).normalized())
	b.group()
	b.paint(Color(1, 1, 1, 1), G.P_METAL)
	_strip(b, path, ups, 0.0115, 0.0042)
	# two straps: over the instep, round the ankle, each with a square metal buckle on the outside
	for e: Array in [[[0.062, 0.088, 0.112], [0.142, 0.05, 0.0], 1.0], [[0.0, 0.0, 0.0], [0.24, 0.0, 0.0], 0.0]]:
		_boot_strap(b, side, e[2] > 0.5)


static func _boot_strap(b, side: float, instep: bool) -> void:
	var path := []
	var ups := []
	var buck := 0
	if instep:
		# from the sole up over the instep and down the other side, leaning back
		for i in 13:
			var t := i / 12.0 * 2.0 - 1.0
			var y := lerpf(0.137, 0.068, pow(absf(t), 1.7))
			var e := _boot_row(y)
			var z := lerpf(0.088, 0.052, pow(absf(t), 1.4))
			# (the angle on that row where z is that)
			var lo := 0.0
			var hi := PI
			for k in 16:
				var m := (lo + hi) * 0.5
				if _boot_pt(side, e, m).z > z:
					lo = m
				else:
					hi = m
			var a := lo * signf(t)
			var p := _boot_pt(side, e, a)
			var da := _boot_pt(side, e, a + 0.12) - _boot_pt(side, e, a - 0.12)
			var dy := _boot_pt(side, _boot_row(y + 0.008), a) - _boot_pt(side, _boot_row(y - 0.008), a)
			var n := da.cross(dy).normalized()
			if n.dot(p - Vector3(M.HIP_X * side, 0.06, 0.03)) < 0.0:
				n = -n
			path.append(p + n * 0.0045)
			ups.append(n)
		buck = 9
	else:
		for i in 19:
			var a := TAU * (i % 18) / 18.0
			var y := 0.236 + 0.01 * cos(a)
			var p := _boot_pt(side, _boot_row(y), a, 0.0025)
			path.append(p)
			ups.append((p - Vector3(M.HIP_X * side, y, -0.05)).normalized())
		buck = 4
	b.group()
	b.paint(Color(0.5, 1, 1, 1), G.P_BOOT)
	var base: int = b.v.size()
	_strip(b, path, ups, 0.0125, 0.0036)
	for i in range(base, b.v.size()):
		b.uv[i] = Vector2(b.uv2[i].x, 0.0)
	var o: Vector3 = path[buck]
	var n: Vector3 = ups[buck]
	var x := ((path[buck + 1] as Vector3) - (path[buck - 1] as Vector3)).normalized()
	n = (n - x * n.dot(x)).normalized()
	G.block(b, Transform3D(Basis(x, n.cross(x), n), o + n * 0.003), Vector3(0.0105, 0.0155, 0.0042))


# A flat strip with rounded edges along a path lying on something: half width w, half thickness h, ups[i] the surface's
# normal there. UV2.x metres along.
static func _strip(b, path: Array, ups: Array, w: float, h: float) -> void:
	var rings := []
	var uv2s := []
	var run := 0.0
	var n := path.size()
	for i in n:
		if i > 0:
			run += (path[i] as Vector3).distance_to(path[i - 1])
		var t := ((path[mini(i + 1, n - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var up: Vector3 = ups[i]
		up = (up - t * up.dot(t)).normalized()
		var sd := t.cross(up).normalized()
		var ring := []
		for q: Vector2 in [Vector2(-1, -0.6), Vector2(-1, 0.5), Vector2(-0.8, 1), Vector2(0.8, 1), Vector2(1, 0.5), Vector2(1, -0.6)]:
			ring.append((path[i] as Vector3) + sd * q.x * w + up * q.y * h)
		rings.append(ring)
		uv2s.append(Vector2(run, 0.0))
	b.tube(rings, true, uv2s)


# ================================================================ the material

static func _mat(variant: String) -> ShaderMaterial:
	var p := L.params(variant)
	var worn := variant == "demon"
	p["worn"] = 1.0 if worn else 0.0
	p["shape"] = 2.0 if worn else 0.0
	p["quilt_col"] = Color("#432f4c" if worn else "#dccbaa").linear_to_srgb()
	p["gusset_col"] = Color("#1f1c25" if worn else "#54535c").linear_to_srgb()
	p["glove_col"] = Color("#211d27" if worn else "#3c3b43").linear_to_srgb()
	return K.material("cadet_suit", "shader_type spatial;\nrender_mode diffuse_burley;\n" + L.UNIFORMS + L.WAVE + G.glsl() + _fill(SHADER), p)


static func _fill(code: String) -> String:
	for e: Array in [["$PL_W", G.PL_W], ["$PL_Y0", G.PL.x], ["$PL_Y1", G.PL.y], ["$STEP_Y", G.STEP_Y], ["$STEP_P", G.STEP_P], ["$JACK_Y", G.JACK_Y], ["$SCR_X", G.SCREEN[0]], ["$SCR_Y", G.SCREEN[1]],
			["$SCR_W", G.SCREEN[2]], ["$SCR_H", G.SCREEN[3]], ["$MOD_W", G.MOD_W], ["$MOD_Y0", G.MOD_Y.x], ["$MOD_Y1", G.MOD_Y.y], ["$YOKE_Y", YOKE_Y], ["$CAP0", CAP.x], ["$CAP1", CAP.y],
			["$BEL0", BEL.x], ["$BEL1", BEL.y], ["$WRIST", WRIST], ["$BOX_X", BOX.x], ["$BOX_Y", BOX.y]]:
		code = code.replace(e[0], "%.5f" % e[1])
	return code


const SHADER := """
uniform float worn;            // 1 the overdriven one: scuffs, chipped edges, a cracked screen
uniform float shape;           // the wave on the screen (cad_wave)
uniform vec3 quilt_col; uniform vec3 gusset_col; uniform vec3 glove_col;
varying vec3 rp;
varying flat float part;
varying flat float board;
varying vec4 vc;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	board = UV2.x;
	vc = COLOR;
}

float hi(ivec3 c) { return cad_hash(vec2(ivec2(c.x + c.z * 57, c.y + c.z * 131))); }
float n3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hi(i), hi(i + ivec3(1, 0, 0)), f.x), mix(hi(i + ivec3(0, 1, 0)), hi(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(hi(i + ivec3(0, 0, 1)), hi(i + ivec3(1, 0, 1)), f.x), mix(hi(i + ivec3(0, 1, 1)), hi(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
// a line `w` half wide where d is 0, fading out as it nears a pixel
float lin(float d, float w) { float fw = max(fwidth(d), 1e-5); return (1.0 - smoothstep(w - fw, w + fw, abs(d))) * clamp(w * 2.5 / fw, 0.0, 1.0); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return smoothstep(-fw, fw, d); }
float ga(float x, float s) { return exp(-(x / s) * (x / s)); }
float box(vec2 p, vec2 h, float r) { vec2 q = abs(p) - h + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
// a height h (metres) pressed into the normal
vec3 bump(vec3 n, vec3 pos, float h) {
	vec3 px = dFdx(pos); vec3 py = dFdy(pos);
	vec3 r1 = cross(py, n); vec3 r2 = cross(n, px);
	float det = dot(px, r1);
	vec3 gr = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	vec3 r = abs(det) * n - gr;
	return dot(r, r) > 1e-34 ? normalize(r) : n;
}
// yoke_d() of cadet_suit.gd, line for line
float yoke_d(vec3 p) {
	float a = p.y - $YOKE_Y;
	float b = (mix($CAP0, $CAP1, smoothstep(1.785, 1.885, p.y)) - abs(p.x)) * 0.94;
	float h = max(0.05 - abs(a - b), 0.0) / 0.05;
	return min(a, b) - h * h * 0.0125;
}
// metal: a made-up sky and ground in it
vec3 metal(vec3 n, vec3 v, float lit) {
	vec3 r = reflect(-v, n);
	vec3 c = mix(metal_dark_col * 0.75, metal_dark_col, smoothstep(-0.8, -0.1, r.y));
	c = mix(c, metal_col, smoothstep(-0.08, 0.3, r.y));
	c = mix(c, min(metal_col * 1.22, vec3(1.0)), smoothstep(0.55, 0.85, r.y));
	return c * mix(0.35, 1.0, lit);
}
vec3 light_of(float k) { return k < 0.25 ? light_col : (k < 0.75 ? light2_col : light3_col); }

void fragment() {
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float ax = abs(rp.x);
	float px = length(fwidth(rp));
	float near = 1.0 - smoothstep(0.0012, 0.0035, px);
	vec3 c = suit_col;
	vec3 emit = vec3(0.0);        // a light's color, as seen, and how strong it burns
	float burn = 0.0;
	float rough = 0.6;
	float spec = 0.4;
	float met = 0.0;
	float h = 0.0;                // what is pressed into the surface (metres)
	float cloud = n3(rp * 23.0) * 0.6 + n3(rp * 61.0) * 0.4;
	float grit = n3(rp * 240.0);
	// (worn: a few short scuffs here and there, all lying one way so they never cross; round the neck's ring they run with it)
	float sa = rp.y > 1.88 ? atan(rp.x, rp.z + 0.0015) * 0.137 : rp.x + rp.z;
	float scuff = worn * smoothstep(0.74, 0.86, n3(vec3((sa + 0.3 * rp.y) * 75.0, (rp.y - 0.3 * sa) * 620.0, 1.0))) * smoothstep(0.52, 0.66, n3(rp * 17.0 + 5.0)) * (1.0 - smoothstep(0.0015, 0.005, px));

	if (part < 1.5) {
		// ================ cloth
		rough = 0.74;
		spec = 0.28;
		float quilted = 0.0;       // inside a quilted piece
		float stitch = 0.0;        // its sewn lines
		float puff = 0.0;
		float gus = 0.0;           // a dark gusset
		float seam = 0.0;
		float strip = 0.0;         // the thin light, and the dark tape it runs on
		float tape = 0.0;
		float shade = 0.0;
		float ang = atan(rp.x, rp.z + 0.006);
		float phi = atan(UV.x, UV.y);     // (on a sleeve: round it from its top)
		vec2 q;
		if (vc.a > 0.45) {
			float yd = yoke_d(rp);
			quilted = inside(yd);
			// diamonds, running over the shoulder from the chest to the back
			float s = atan(rp.z, rp.y - 1.80) * mix(0.125, 0.077, smoothstep(0.15, 0.32, ax));
			q = vec2(ax + s, ax - s) / 0.056;
			// the gusset: up his side and along the underside of the sleeve
			float e_t = 0.05 + 0.024 * smoothstep(1.45, 1.7, rp.y) - abs(abs(ang) - 1.6) * 0.17;
			float e_a = 0.034 - abs(3.14159 - abs(phi)) * 0.058;
			float e = vc.a > 0.8 ? e_t : mix(e_t, e_a, smoothstep(0.2, 0.27, ax));
			gus = inside(e) * (1.0 - quilted);
			seam = max(lin(e, 0.0016), lin(e + 0.0065, 0.0006) * 0.6) * (1.0 - quilted);
			shade = max(0.55 * exp(-max(-yd, 0.0) / 0.011) * step(yd, 0.0), 0.4 * exp(-max(yd, 0.0) / 0.006) * step(0.0, yd));
			if (vc.a > 0.8) {
				// his front's zip under a flap, the hem at the belt, the shade of what lies on him
				float zip = step(0.0, rp.z) * step(rp.y, 1.5);
				seam = max(seam, zip * max(lin(ax - 0.0135, 0.0009), lin(rp.x, 0.0012) * 0.7));
				shade = max(shade, 0.5 * ga(max(rp.y - 1.384, 0.0), 0.014));
				shade = max(shade, 0.5 * exp(-max(length(max(abs(vec2(rp.x, rp.y - 1.625)) - vec2(0.137, 0.150), vec2(0.0))), 0.0) / 0.011) * step(0.0, rp.z));
				shade = max(shade, 0.5 * exp(-max(length(max(abs(vec2(rp.x, rp.y - 1.628)) - vec2(0.078, 0.160), vec2(0.0))), 0.0) / 0.011) * step(rp.z, 0.0));
				// under the ring it is the neck's soft rubber
				float r = length(vec2(rp.x, rp.z + 0.0015));
				if (rp.y > 1.8965 && r < 0.128) { gus = 1.0; quilted = 0.0; }
				shade = max(shade, 0.62 * ga(max(1.8925 - rp.y, 0.0), 0.0075) * step(1.85, rp.y) * smoothstep(0.165, 0.15, r));
			} else {
				float along = ax > 0.63 ? step($BEL1 + 0.012, ax) * step(ax, $WRIST - 0.012) : step(ax, $BEL0 - 0.012);
				tape = (1.0 - smoothstep(0.0098, 0.0098 + max(fwidth(phi), 1e-5) * 0.05, abs(phi) * 0.058)) * along * (1.0 - quilted);
				strip = lin(phi * 0.058, 0.0026) * along * (1.0 - quilted);
				shade = max(shade, 0.5 * max(ga(ax - $BEL0 + 0.006, 0.012), max(ga(ax - $BEL1 - 0.006, 0.012), ga(ax - $WRIST + 0.004, 0.012))));
			}
		} else if (vc.a > 0.2) {
			// a leg: UV.x round it (0 the front, 0.25 the outside), a dark tape with the light down the outside, a gusset inside
			float r = mix(0.075, 0.108, smoothstep(0.7, 1.0, rp.y)) * 6.2832;
			float o = (UV.x - 0.25) * r;
			float low = smoothstep(1.03, 0.99, rp.y);
			if (rp.y < 0.6) { r = 0.42; o = (UV.x - 0.25) * r; low = 1.0; }
			float e = 0.019 + 0.016 * smoothstep(0.8, 0.93, rp.y) - abs(fract(UV.x - 0.25) - 0.5) * r * 0.6;
			gus = inside(e) * low;
			seam = lin(e, 0.0016) * low;
			tape = 1.0 - smoothstep(0.0125, 0.0125 + max(fwidth(o), 1e-5), abs(o));
			strip = lin(o, 0.0028);
			seam = max(seam, lin(abs(o) - 0.0175, 0.0007) * 0.7);
			// a quilted guard over the outside of the thigh, its edge bound
			vec2 gp = vec2((UV.x - 0.215) * r, rp.y - 0.965);
			float yd = -box(gp, vec2(0.112, 0.235), 0.085);
			quilted = inside(yd) * step(0.6, rp.y);
			seam = max(seam * (1.0 - quilted), lin(yd, 0.0026) * step(0.6, rp.y));
			shade = 0.4 * exp(-abs(yd) / 0.006) * step(0.6, rp.y);
			gus *= 1.0 - quilted;
			q = vec2(gp.x + gp.y, gp.x - gp.y) / 0.056;
			// in front the fly and two slanted pockets, behind two welts
			float fr = step(0.98, rp.y) * step(0.0, rp.z);
			float bk = step(0.98, rp.y) * step(rp.z, 0.0);
			vec2 pa = vec2(ax, rp.y) - vec2(0.115, 1.325), ba = vec2(0.06, -0.12);
			float pt = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
			seam = max(seam, fr * lin(length(pa - ba * pt), 0.0014));
			seam = max(seam, fr * lin(rp.x + 0.024 - 0.024 * smoothstep(1.12, 1.03, rp.y), 0.0009) * step(1.03, rp.y));
			seam = max(seam, lin(rp.x, 0.0011) * step(0.9, rp.y) * mix(step(rp.y, 1.045), step(rp.y, 1.32), step(rp.z, 0.0)) * 0.8);
			seam = max(seam, bk * lin(rp.y - 1.262 + 0.1 * abs(ax - 0.08), 0.0013) * step(0.03, ax) * step(ax, 0.15));
			shade = max(shade, 0.5 * ga(max(1.323 - rp.y, 0.0), 0.014) * step(0.98, rp.y));
			// the cloth's drag from the crotch up toward the hips, front and back; a sewn crease down the front of the thigh
			float drag = 0.0;
			for (int i = 0; i < 3; i++) {
				float k = float(i);
				vec2 a = vec2(0.036 + 0.004 * k, 0.957 + 0.031 * k);
				vec2 ba = vec2(0.072 - 0.008 * k, 0.026 + 0.024 * k);
				float t = clamp(dot(vec2(ax, rp.y) - a, ba) / dot(ba, ba), 0.0, 1.0);
				drag = max(drag, ga(length(vec2(ax, rp.y) - a - ba * t), 0.0095) * smoothstep(0.0, 0.25, t) * smoothstep(1.0, 0.45, t) * (1.0 - 0.2 * k));
			}
			h -= 0.0024 * drag * (1.0 - quilted);
			shade = max(shade, 0.13 * drag * (1.0 - quilted));
			float cr = (fract(UV.x + 0.5) - 0.5 - 0.022) * r;
			seam = max(seam, 0.75 * max(lin(cr, 0.0008), 0.6 * lin(abs(cr) - 0.0045, 0.0005)) * (1.0 - quilted) * smoothstep(1.03, 1.0, rp.y));
			shade = max(shade, 0.45 * max(ga(max(rp.y - 0.722, 0.0), 0.012) * step(0.7, rp.y), ga(max(0.518 - rp.y, 0.0), 0.012) * step(rp.y, 0.6)));
			shade = max(shade, 0.5 * ga(max(rp.y - 0.352, 0.0), 0.014) * step(rp.y, 0.6));
		} else {
			// a pad or a pocket (UV in metres, UV2 its size): its edge bound, channels sewn across the knee's
			quilted = 1.0;
			vec2 e = min(UV, UV2 - UV);
			shade = 0.45 * (1.0 - vc.r);
			stitch = lin(min(e.x, e.y) - 0.009, 0.0008) * 0.8;
			gus = 1.0 - smoothstep(0.0045, 0.0045 + max(fwidth(min(e.x, e.y)), 1e-5), min(e.x, e.y));
			q = vec2(0.5);
		}
		if (vc.a > 0.2) {
			vec2 d = 0.5 - abs(fract(q) - 0.5);
			vec2 fw = max(fwidth(q), vec2(1e-4));
			vec2 l = (1.0 - smoothstep(vec2(0.02), vec2(0.02) + fw * 1.5, d)) * clamp(0.06 / fw, 0.0, 1.0);
			stitch = max(l.x, l.y) * quilted;
			vec2 pf = 1.0 - pow(clamp(1.0 - 2.0 * d, 0.0, 1.0), vec2(2.6));
			puff = pf.x * pf.y * quilted * clamp(0.16 / max(fw.x, fw.y), 0.0, 1.0);
		}
		h += puff * 0.0052 + 0.0011 * tape + 0.0011 * seam * near;
		// the weave, close up
		float w = sin((rp.x + rp.y) * 1900.0) * sin((rp.y - rp.x + rp.z) * 1900.0);
		h += 0.00012 * w * (1.0 - smoothstep(0.25, 0.9, fwidth((rp.x + rp.y) * 1900.0)));
		vec3 deep = suit_shade_col;
		c = mix(suit_col, quilt_col, quilted);
		deep = mix(deep, quilt_col * 0.62, quilted);
		c = mix(c, deep, (1.0 - (0.22 + 0.78 * smoothstep(0.08, 0.7, vc.r))) * (1.0 - quilted) * (vc.a > 0.2 ? 1.0 : 0.0));
		c = mix(c, deep, 0.42 * pow(1.0 - face, 1.7));
		c *= 0.955 + 0.075 * cloud;
		c = mix(c, deep * 0.9, 0.62 * stitch);
		c = mix(c, min(c * 1.07, vec3(0.97)), puff * 0.5);
		vec3 dark = mix(gusset_col * (0.92 + 0.14 * cloud), gusset_col * 1.5, 0.25 * pow(1.0 - face, 2.0));
		c = mix(c, dark, max(gus, tape));
		c = mix(c, gusset_col * 0.75, 0.8 * seam * (1.0 - gus));
		c = mix(c, deep * 0.62, shade);
		c = mix(c, deep * 0.8, 0.3 * worn * smoothstep(0.5, 0.85, n3(rp * vec3(9.0, 5.0, 9.0) + 2.0)));     // (faded, long worn)
		if (strip > 0.0) {
			float run = vc.a > 0.45 ? ax : 1.6 - rp.y;
			float pu = exp(-pow(abs((fract(run * 0.8 - TIME * 0.16) - 0.5) / 0.15), 2.0));
			emit = light_col;
			burn = strip * (0.42 + 0.6 * pu);
			c = mix(c, light_col * 0.7, strip);
		}
	} else if (part < 2.5) {
		// ================ rubber: ribs, bands, sleeves, soles
		rough = 0.52;
		spec = 0.45;
		c = mix(rubber_col * 0.42, rubber_col, smoothstep(0.0, 0.85, vc.r));
		c = mix(c, min(rubber_col * 1.75 + 0.03, vec3(1.0)), 0.45 * pow(1.0 - face, 2.2) * vc.r + 0.16 * smoothstep(0.2, 0.9, nw.y) * vc.r);
		c *= 0.92 + 0.14 * cloud;
		if (vc.g > 0.5) {
			// the sole: upright ribs round it between two smooth lines, a thin light groove above them
			float fr = UV.x / 0.0132;
			float rib = 1.0 - pow(abs(fract(fr) * 2.0 - 1.0), 3.0);
			float mid = smoothstep(0.1, 0.16, UV.y) * (1.0 - smoothstep(0.66, 0.72, UV.y));
			float fine = clamp(0.45 / max(fwidth(fr), 1e-4), 0.0, 1.0);
			rib = mix(0.7, rib, fine);
			h = 0.0032 * rib * mid;
			c *= mix(1.0, 0.5 + 0.6 * rib, mid);
			c = mix(c, rubber_col * 1.5, 0.35 * smoothstep(0.76, 0.82, UV.y) * (1.0 - smoothstep(0.92, 0.97, UV.y)));
			c = mix(c, c * 1.25 + 0.03, 0.4 * (1.0 - smoothstep(0.0, 0.25, UV.y)) * cloud);
		}
		c = mix(c, rubber_col * 1.9 + 0.04, 0.35 * scuff);
	} else if (part < 3.5) {
		// ================ metal
		c = metal(nw, vw, vc.r);
		c *= 0.94 + 0.1 * n3(rp * vec3(90.0, 500.0, 90.0));
		c = mix(c, metal_dark_col * 0.85, worn * 0.45 * smoothstep(0.42, 0.8, cloud));
		c = mix(c, metal_col * 1.15, 0.5 * scuff);
		rough = 0.3 + 0.2 * worn;
		spec = 0.5;
		met = 0.35;
	} else if (part < 4.5) {
		// ================ a panel's painted metal and everything printed on it
		rough = 0.46;
		spec = 0.45;
		vec2 p = UV;
		int bd = int(board + 0.5);
		float up = smoothstep(-0.2, 1.0, nw.y);
		c = mix(panel_col, panel_hi_col, 0.16 + 0.3 * up + 0.35 * pow(1.0 - face, 3.0));
		c *= 0.94 + 0.09 * n3(vec3(rp.x * 40.0, rp.y * 900.0, 1.0)) * near + 0.05 * cloud;
		vec2 mid = bd == 0 ? vec2(0.0, 0.5 * ($PL_Y0 + $PL_Y1)) : (bd == 1 ? vec2(0.0, 0.5 * ($MOD_Y0 + $MOD_Y1)) : vec2(0.0));
		vec2 hs = bd == 0 ? vec2($PL_W, 0.5 * ($PL_Y1 - $PL_Y0)) : (bd == 1 ? vec2($MOD_W, 0.5 * ($MOD_Y1 - $MOD_Y0)) : vec2($BOX_X, $BOX_Y));
		float ed = -box(p - mid, hs, bd == 2 ? 0.012 : 0.002);
		float ink = lin(ed - 0.0052, 0.0006) * (bd == 1 ? step(0.5, -nw.z) : 1.0);
		float glow = 0.0;          // light thrown on it: a lamp's own color, and the screen's
		float scr_g = 0.0;
		vec3 gl = light_col;
		float shade = 0.0;
		// round each knob: its shade, and a scale of ticks over three quarters of a turn
		for (int i = 0; i < KN.length(); i++) {
			vec2 d = p - KN[i].yz;
			float r = length(d) / KN[i].w;
			float on = abs(KN[i].x - board) < 0.5 ? 1.0 : 0.0;
			shade = max(shade, on * 0.7 * exp(-max(length(d + vec2(0.0, 0.0025)) / KN[i].w - 1.0, 0.0) / 0.2));
			float a = atan(d.x, d.y);
			float t = a / 0.5236;
			float w = abs(fract(t + 0.5) - 0.5) * 0.5236 * r * KN[i].w;
			ink = max(ink, on * step(abs(a), 2.75) * step(1.2, r) * (1.0 - step(1.42, r)) * (1.0 - smoothstep(0.0006, 0.0012, w)));
		}
		float slot = 0.0;
		for (int i = 0; i < SL.length(); i++) {
			float on = abs(SL[i].x - board) < 0.5 ? 1.0 : 0.0;
			vec2 d = p - vec2(SL[i].y, 0.5 * (SL[i].z + SL[i].w));
			float half_l = 0.5 * (SL[i].w - SL[i].z);
			slot = max(slot, on * (1.0 - smoothstep(0.0, 0.0008, box(d, vec2(0.0017, half_l), 0.0016))));
			float tk = abs(fract((d.y / (half_l * 2.0)) * 5.0) - 0.5) / 5.0 * half_l * 2.0;
			ink = max(ink, on * step(abs(d.y), half_l) * step(0.0062, abs(d.x)) * step(abs(d.x), 0.0092) * (1.0 - smoothstep(0.0005, 0.0011, tk)) * 0.8);
		}
		if (bd == 0) {
			// the running steps throw their light on the plate; thin lines part it into its sections
			float at = clamp(floor(p.x / $STEP_P + 8.0), 0.0, 15.0);
			float lit = cad_step(at, 16.0, TIME);
			vec2 d = p - vec2((at - 7.5) * $STEP_P, $STEP_Y);
			float far = length(max(abs(d) - vec2(0.0058, 0.0088), vec2(0.0)));
			glow = lit * exp(-far / 0.0045) * 0.55;
			gl = mod(at, 4.0) < 0.5 ? light2_col : light_col;
			shade = max(shade, 0.65 * exp(-far / 0.002));
			ink = max(ink, 0.75 * lin(p.y - 1.5795, 0.0006) * step(abs(p.x), 0.118));
			ink = max(ink, 0.75 * lin(p.y - 1.5345, 0.0006) * step(abs(p.x), 0.118));
			ink = max(ink, 0.75 * lin(p.x - 0.0185, 0.0006) * step(1.584, p.y) * step(p.y, 1.636));
			// rings round the jacks
			float j = clamp(floor(p.x / 0.04 + 3.0), 0.0, 5.0);
			float jr = length(p - vec2((j - 2.5) * 0.04, $JACK_Y));
			ink = max(ink, lin(jr - 0.0132, 0.0007));
			shade = max(shade, 0.6 * exp(-max(jr - 0.0098, 0.0) / 0.0025));
			// the screen's glow on its frame's surroundings
			float sd = box(p - vec2($SCR_X, $SCR_Y), vec2($SCR_W, $SCR_H) + 0.006, 0.006);
			scr_g = 0.16 * exp(-max(sd, 0.0) / 0.009);
			shade = max(shade, 0.5 * exp(-max(sd, 0.0) / 0.003));
			// a screw in each corner
			vec2 sc = abs(p - mid) - (hs - vec2(0.0115, 0.0115));
			float sr = length(sc);
			float hd = 1.0 - smoothstep(0.0038, 0.0044, sr);
			c = mix(c, metal(nw, vw, 1.0) * mix(1.0, 0.4, lin(sc.x * 0.8 + sc.y * 0.6, 0.0008)), hd);
			ink *= 1.0 - hd;
		} else if (bd == 1) {
			// the back: a vent of slots, a printed frame round it, the lamps' shade (its top and foot are plain)
			float bk = step(nw.z, 0.5) * step(0.004, ed);
			vec2 d = p - vec2(0.0, 1.622);
			float sl = (d.y + 0.066) / 0.0165;
			float sd = box(vec2(d.x, (fract(sl) - 0.5) * 0.0165), vec2(0.047, 0.0036), 0.0034);
			float hole = bk * step(abs(d.y), 0.066) * (1.0 - smoothstep(-0.0008, 0.0008, sd));
			slot = max(slot, hole);
			h = -0.0025 * hole;
			ink = max(ink, bk * 0.8 * lin(box(d, vec2(0.0555, 0.0745), 0.005), 0.0006));
			float lx = clamp(floor(p.x / 0.034 + 1.5), 0.0, 2.0);
			float lr = length(p - vec2((lx - 1.0) * 0.034, 1.512));
			gl = light_of(lx * 0.5);
			glow = bk * 0.3 * exp(-max(lr - 0.0085, 0.0) / 0.005) * step(1.49, p.y);
			ink = max(ink, bk * lin(lr - 0.0125, 0.0007));
		} else {
			float sd = box(p - vec2(0.0, -0.021), vec2(0.017, 0.0068), 0.004);
			glow = 0.35 * exp(-max(sd, 0.0) / 0.004);
		}
		// (what is printed fades out far off, where it would only shimmer)
		ink *= clamp(0.0016 / max(length(fwidth(p)), 1e-5), 0.0, 1.0);
		c = mix(c, knob_col * 0.8, 0.62 * ink * (1.0 - scuff));
		c *= 1.0 - shade;
		c = mix(c, panel_col * 0.18, slot);
		// chipped along its edges, scratched across
		float chip = worn * smoothstep(0.007, 0.0, ed) * smoothstep(0.52, 0.62, n3(rp * 95.0) * 0.45 + n3(rp * 310.0) * 0.35 + n3(rp * 700.0) * 0.2);
		c = mix(c, metal_dark_col * 1.25, max(chip * 0.6, scuff * 0.55));
		emit = (gl * glow + light_col * scr_g) / max(glow + scr_g, 1e-4);
		burn = glow + scr_g;
		c += emit * burn * 0.12;
	} else if (part < 5.5) {
		// ================ walnut, oiled
		float along = UV.x;
		vec3 g3 = vec3(rp.x * 70.0, along * 9.0, rp.z * 70.0);
		float ring = n3(g3 + 3.0 * n3(g3 * 0.4));
		float fig = 0.5 + 0.5 * sin((ring * 5.0 + rp.x * 130.0 + rp.z * 60.0) * 2.0);
		float pore = smoothstep(0.62, 0.8, n3(vec3(rp.x * 900.0, along * 60.0, rp.z * 900.0))) * near;
		c = mix(wood_dark_col, wood_col, 0.25 + 0.6 * fig * 0.6 + 0.35 * ring);
		c = mix(c, wood_col * 1.35, 0.3 * smoothstep(0.55, 0.95, ring));
		c = mix(c, wood_dark_col * 0.7, 0.55 * pore);
		c = mix(c, min(wood_col * 1.7 + 0.05, vec3(1.0)), 0.3 * pow(1.0 - face, 2.5) + 0.14 * smoothstep(0.3, 0.95, nw.y));
		c = mix(c, wood_dark_col * 0.6, 0.6 * scuff);
		rough = 0.36;
		spec = 0.5;
	} else if (part < 6.5) {
		// ================ knobs and slider caps: fluted sides, a pointer from the rim up over the edge
		vec2 q = UV2;
		float r = length(q);
		float a = atan(q.x, q.y);
		vec3 body = vc.r > 0.75 ? knob_col : (vc.r > 0.25 ? metal(nw, vw, 1.0) : knob_col);
		float side = 1.0 - smoothstep(0.7, 0.76, r);
		float skirt = 1.0 - smoothstep(0.22, 0.3, UV.y);
		float flute = 0.5 + 0.5 * cos(a * 14.0);
		flute = mix(0.6, flute, clamp(0.5 / max(fwidth(a * 14.0) * 0.16, 1e-4), 0.0, 1.0));
		rough = 0.34;
		spec = 0.5;
		c = body;
		if (vc.r > 0.2) {
			c = mix(c * mix(0.62, 1.0, flute), c, side);
			c = mix(c, panel_col * 0.8 + panel_hi_col * 0.35 * pow(1.0 - face, 2.0), skirt * (1.0 - side));
			c = mix(c, c * 0.8, side * lin(r - 0.6, 0.03));
			float ptr = 1.0 - smoothstep(0.085, 0.085 + max(fwidth(q.x), 1e-4), abs(q.x));
			ptr *= step(0.18, q.y) * step(0.12, UV.y);
			c = mix(c, vc.r > 0.75 ? panel_col * 0.6 : light_col, ptr);
			emit = light_col;
			burn = vc.r > 0.75 ? 0.0 : 0.5 * ptr;
			met = vc.r > 0.75 ? 0.0 : 0.3;
			c *= 0.96 + 0.08 * cloud;
		} else {
			c = knob_col * (0.75 + 0.25 * smoothstep(0.2, 1.0, face));
		}
		c = mix(c, c * 0.55, 0.6 * scuff);
	} else if (part < 7.5) {
		// ================ lamps under a lens
		vec3 lc = light_of(vc.r);
		float lit = UV2.y < 0.5 ? cad_step(UV2.x, 16.0, TIME) : 0.55 + 0.45 * sin(TIME * 0.9 + UV2.x * 2.1);
		float core = 1.0 - 0.45 * smoothstep(0.2, 1.0, length(UV));
		c = lc * (0.34 + 0.3 * lit) * core + 0.12 * pow(1.0 - face, 2.0);
		emit = mix(lc, vec3(1.0, 0.97, 0.92), 0.25 * lit * core);
		burn = core * (0.16 + 1.15 * lit);
		rough = 0.2;
		spec = 0.5;
	} else if (part < 8.5) {
		// ================ the screen: a slow wave with its soft trail, over a faint grid
		vec2 p = UV;
		float cut = 0.0;
		if (worn > 0.5) {
			// (cracked: the picture slips along a break that runs across one corner)
			float d1 = p.x * 0.8 + p.y * 0.6 - 0.62 + 0.05 * sin(p.y * 9.0);
			float d2 = p.x * 0.35 - p.y * 0.94 - 0.28;
			float d3 = p.x * 0.95 - p.y * 0.3 - 0.5;
			cut = max(lin(d1, 0.014), max(lin(d2, 0.01) * step(0.0, d1), lin(d3, 0.01) * step(0.0, d1) * step(d2, 0.0)));
			p += step(0.0, d1) * vec2(0.05, 0.11) * (d2 > 0.0 ? 1.0 : -0.6);
		}
		// (the clipped wave: more turns and lower, and its line never runs on past its own corners, so it is always a wave)
		float turns = shape > 1.5 ? 1.8 : 1.25;
		float x = p.x * turns - TIME * 0.13;
		float amp = (0.52 + 0.1 * sin(TIME * 0.5)) * (shape > 1.5 ? 0.78 : 1.0);
		float w = cad_wave(x, shape) * amp;
		float sl = (cad_wave(x + 0.004, shape) - cad_wave(x - 0.004, shape)) * amp / 0.008 * turns * 0.5;
		float d = max(abs(p.y - w) / sqrt(1.0 + sl * sl), abs(p.y) - amp);
		float wide = max(0.05, length(fwidth(UV)) * 0.8);
		float line = 1.0 - smoothstep(wide * 0.45, wide, d);
		float halo = exp(-d / 0.17);
		vec2 gr = abs(fract(p * vec2(4.0, 2.0) + 0.5) - 0.5) / vec2(4.0, 2.0);
		float grid = max(1.0 - smoothstep(0.004, 0.016, gr.x), 1.0 - smoothstep(0.006, 0.02, gr.y)) * near;
		float vig = 1.0 - 0.5 * smoothstep(0.5, 1.25, length(UV * vec2(0.9, 0.95)));
		c = mix(glass_col, light_col * 0.3, 0.5 * vig) + light_col * 0.08 * grid;
		c = mix(c, light_col, line * 0.8);
		c += 0.16 * smoothstep(0.55, 0.95, reflect(-vw, nw).y);
		emit = light_col;
		burn = vig * (0.14 + 0.08 * grid + 0.3 * halo + 1.0 * line);
		c = mix(c, knob_col * 0.75, cut * 0.8);
		burn *= 1.0 - 0.8 * cut;
		rough = 0.16;
		spec = 0.5;
	} else if (part < 9.5) {
		// ================ a patch cable: a clear sheath lit from inside, brighter pulses traveling slowly along it
		vec3 lc = light_of(vc.r);
		float s = UV2.x;
		float pu = exp(-pow(abs((fract(s * 1.7 - TIME * 0.2 + vc.r * 0.7) - 0.5) / 0.15), 2.0));
		float core = 0.62 + 0.38 * smoothstep(0.1, 0.9, face);
		float bare = 1.0;
		// (the overdriven ones are braided; one has worn through)
		vec2 b = vec2(UV.x * 3.0 + s * 90.0, UV.x * 3.0 - s * 90.0);
		vec2 bd = abs(fract(b) - 0.5) * 2.0;
		float open = smoothstep(0.25, 0.6, min(bd.x, bd.y));
		open = mix(open, 0.55, smoothstep(0.35, 1.0, length(fwidth(b))));
		float gap = vc.g * smoothstep(0.035, 0.02, abs(s - 0.27) + 0.012 * (grit - 0.5));
		bare = mix(1.0, mix(0.3 + 0.7 * open, 1.0, gap), worn);
		c = lc * (0.3 + 0.35 * core) * mix(0.45, 1.0, bare);
		c += 0.1 * smoothstep(0.6, 0.95, reflect(-vw, nw).y);
		emit = mix(lc, vec3(1.0, 0.96, 0.92), 0.18 * pu * core);
		burn = core * bare * (0.4 + 0.75 * pu + 0.3 * gap);
		rough = 0.28;
		spec = 0.5;
	} else if (part < 10.5) {
		// ================ gloves: a tough dark hide, padded pieces in the suit's own cloth
		float pebble = n3(rp * 420.0) * 0.6 + n3(rp * 820.0) * 0.4;
		h = 0.0005 * pebble * near;
		c = mix(glove_col * 0.8, glove_col * 1.12, cloud);
		c *= mix(0.55, 1.0, vc.g);
		c = mix(c, glove_col * 1.9 + 0.03, 0.4 * pow(1.0 - face, 2.4) + 0.18 * smoothstep(0.2, 0.95, nw.y));
		rough = 0.56;
		spec = 0.45;
		if (vc.r > 0.5) {
			c = mix(quilt_col, suit_col, 0.35) * mix(0.6, 1.0, smoothstep(0.7, 1.0, vc.r)) * (0.95 + 0.08 * cloud);
			c = mix(c, quilt_col * 0.6, 0.4 * pow(1.0 - face, 1.8));
			rough = 0.66;
		}
		c = mix(c, c * 1.5 + 0.03, 0.35 * scuff);
	} else {
		// ================ the boots' shell, their straps and the belt
		float pebble = n3(rp * 300.0) * 0.6 + n3(rp * 640.0) * 0.4;
		rough = 0.5;
		spec = 0.45;
		if (vc.r > 0.75) {
			h = 0.0005 * pebble * near;
			float x = (rp.x - sign(rp.x) * 0.1453) * sign(rp.x);
			// a pale shell over the toes and up the back of the heel, dark between them
			float toe = 0.13 - 0.16 * max(rp.y - 0.05, 0.0) - 3.0 * x * x;
			float e1 = min(rp.z - toe, 0.16 - rp.y);
			float e2 = -0.098 - rp.z + 0.12 * smoothstep(0.13, 0.05, rp.y) * 0.3 - 0.4 * max(rp.y - 0.17, 0.0);
			float pale = max(inside(e1), inside(e2));
			float seam = max(lin(e1, 0.0014), lin(e2, 0.0014));
			float st = max(lin(e1 - 0.006, 0.0007), lin(e2 - 0.006, 0.0007));
			c = mix(glove_col * 1.05, mix(quilt_col, suit_col, 0.5), pale) * (0.93 + 0.12 * cloud);
			c = mix(c, c * 0.45, max(seam, 0.6 * st));
			h += -0.0012 * seam + 0.0012 * pale;
			c = mix(c, c * 1.5 + 0.04, (0.35 * pow(1.0 - face, 2.4) + 0.16 * smoothstep(0.2, 0.95, nw.y)) * (1.0 - pale));
			c = mix(c, c * 0.55, 0.55 * exp(-max(rp.y - 0.052, 0.0) / 0.009));
			c = mix(c, c * 0.6, 0.4 * pale * smoothstep(0.55, 0.8, cloud) * smoothstep(0.12, 0.06, rp.y) * (0.4 + 0.6 * worn));
		} else {
			// webbing: fine ribs along it, a line of stitches at each edge
			float rib = sin(rp.y * 1500.0);
			rib *= 1.0 - smoothstep(0.3, 1.0, fwidth(rp.y * 1500.0));
			c = gusset_col * (0.85 + 0.12 * rib + 0.1 * cloud) * mix(0.4, 1.0, vc.g);
			c = mix(c, gusset_col * 1.8 + 0.03, 0.3 * pow(1.0 - face, 2.2) + 0.12 * smoothstep(0.2, 0.95, nw.y));
			rough = 0.7;
			spec = 0.3;
		}
		c = mix(c, metal_dark_col, 0.3 * scuff);
	}
	NORMAL = bump(NORMAL, VERTEX, h);
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	EMISSION = pow(clamp(emit, 0.0, 1.0), vec3(2.2)) * min(burn, 1.5);
	ROUGHNESS = rough;
	METALLIC = met;
	SPECULAR = spec;
}
"""
