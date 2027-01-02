# The Cursed Djinn's head (djinn_demon.gd): a fat bald purple demon roaring behind black sunglasses, the crown of his head bright
# blue. The shared men's skull and face (man_face.gd) with jowls and a double chin on it, the jaw dropped, and:
#   - the mouth wide open: a dark hole with lips round it, gums, and two rows of pointed teeth (TEETH);
#   - a heavy scowling brow, a broad nose, the cheeks bunched up by the roar;
#   - a neck as thick as his jaw, rolls at the nape;
#   - black wraparound glasses: two deep lenses in a thick frame, broad arms back over the ears. A slide of light crosses
#     the lenses every few seconds (djinn_demon_look.gd LENS).
# Built in rest space, skinned to the head bone (the neck shared with the chest); the crown rides hull().
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const MF = preload("res://scripts/tall/man_face.gd")
const HE = preload("res://scripts/tall/human_ear.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const Q = preload("res://scripts/tall/djinn_demon_look.gd")

const MouthRig = preload("res://scripts/mouth_rig.gd")

const HEAD_C := Vector3(0.0, 2.093, 0.016)     # (tall_head_m's: crowns fit the same)
const DC := HEAD_C
const EYE := MF.EYE
const EYE_W := 0.0225
const NOSE_UP := 0.0085        # his nose sits this much higher than the figure's: bare skin between it and the lip
const NOSE_Y := MF.NOSE_Y + NOSE_UP
const FACE := {"eye": MF.EYE, "eye_w": EYE_W, "lips": 0.0, "mouth_w": 0.034, "jaw": 0.13, "nose": 1.0, "chin": 0.002}

# The open mouth, from HEAD_C: its middle, half width, half height; how deep it goes.
const MOUTH_Y := -0.0945
const MW := 0.0600
const MH := 0.0360
const DEEP := 0.066

# A big head sunk between fat shoulders: everything above is built at the figure's size and place, then made this much bigger and set down.
const SIZE := 1.13
const PIV := Vector3(0.0, 1.955, 0.0)
const OFF := Vector3(0.0, -0.016, 0.006)

static var _cache := {}


static func fit(p: Vector3) -> Vector3:
	return PIV + OFF + (p - PIV) * SIZE


static func _fit_all(b) -> void:
	for i in b.v.size():
		b.v[i] = fit(b.v[i])


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, _role: String, skin_hex: String) -> void:
	var skin := K.put(sk, "DjinnDemon_Skin", _skin_mesh(), material(skin_hex))
	# (scripts/mouth_rig.gd sets `mouth_open` on the head's own copy of its material; Jaw moves the meshes by it)
	var one := skin.material_override as ShaderMaterial
	var own := ShaderMaterial.new()
	own.shader = one.shader
	for u in one.shader.get_shader_uniform_list():
		own.set_shader_parameter(u["name"], one.get_shader_parameter(u["name"]))
	skin.material_override = own
	MouthRig.mouth_material(sk, own)
	K.put(sk, "DjinnDemon_Shades", shades_mesh(), Q.gear())
	K.put(sk, "DjinnDemon_Teeth", teeth_mesh(), Q.gear())
	var jaw := Jaw.new()
	jaw.name = "DjinnDemon_Jaw"
	sk.add_child(jaw)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	_skin_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in (_cache["skin_pts"] as PackedVector3Array):
		if p.y > 1.97:
			out.append(to_bone * p)
	_cache["hull"] = out
	return out


static func surface(dir: Vector3) -> Vector3:
	return fit(DC + _head_r(dir.normalized()))


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


# n + 1 values from lo to hi, spaced 1 / dens(value) apart.
static func _spread(n: int, lo: float, hi: float, dens: Callable) -> Array:
	var steps := 800
	var cum := [0.0]
	for k in steps:
		cum.append(float(cum[k]) + float(dens.call(lerpf(lo, hi, (k + 0.5) / steps))))
	var out := []
	var kk := 0
	for i in n + 1:
		var want := float(cum[steps]) * i / n
		while kk < steps - 1 and float(cum[kk + 1]) < want:
			kk += 1
		var f := clampf((want - float(cum[kk])) / maxf(float(cum[kk + 1]) - float(cum[kk]), 1e-9), 0.0, 1.0)
		out.append(lerpf(lo, hi, (kk + f) / steps))
	return out


# ---------------- the mouth (the same shape is in FACE_FNS) ----------------

# 1 on the mouth's edge, less inside: a wide box with round corners, its upper edge arched, its corners drawn up a little.
static func mouth(x: float, y: float) -> float:
	var dy := (y - MOUTH_Y - 0.0035 * (x / MW) * (x / MW)) / MH
	return pow(pow(absf(x) / (MW * (1.0 - 0.10 * clampf(-dy, 0.0, 1.0))), 2.8) + pow(absf(dy), 2.4), 1.0 / 2.6)


# The point on the line `m` times the mouth's size, at angle a (0 his left corner, PI/2 the top).
static func rim(a: float, m := 1.0) -> Vector2:
	var d := Vector2(cos(a) * MW, sin(a) * MH)
	var lo := 0.0
	var hi := 2.0
	for k in 14:
		var t := (lo + hi) * 0.5
		if mouth(d.x * t, MOUTH_Y + d.y * t) < m:
			lo = t
		else:
			hi = t
	return Vector2(d.x * lo, MOUTH_Y + d.y * lo)


# ---------------- the mouth shut ----------------
# The head is made roaring. Shut, it is a grimace: the jaw comes up, his teeth clenched, the two rows one between the other,
# and the lips stay drawn back from both. Where each point of it goes then is here. His meshes stand shut and have the roar as their one blend shape, "open".
const LINE := -0.0715          # the middle of the clenched mouth
const GAP := 0.0265            # how far his lips stay apart in the middle
const CHIN_UP := 0.036
const LIP_IN := 0.0060          # the lower jaw drawn in under the upper one

# The mouth's upper and lower edge at x.
static func _edges(x: float) -> Vector2:
	var u := clampf(absf(x) / (MW * 1.07), 0.0, 1.0)
	var mid := MOUTH_Y + 0.0035 * u * u
	return Vector2(mid + MH * pow(1.0 - pow(u, 2.8), 1.0 / 2.4), mid - MH * pow(1.0 - pow(minf(u * 1.04, 1.0), 2.8), 1.0 / 2.4))


# Half of what stays open at u (0 the middle, 1 the corner): a long box, not an oval.
static func _half_gap(u: float) -> float:
	return GAP * 0.5 * sqrt(maxf(1.0 - pow(u, 5.0), 0.0))


# How far the upper lip and the lower lip move at x.
static func _lip_moves(x: float) -> Vector2:
	var u := clampf(absf(x) / MW, 0.0, 1.0)
	var e := _edges(x)
	var line := LINE - 0.0060 * u * u                      # (the corners drawn down: a scowl)
	var h := _half_gap(u)
	var s := smoothstep(0.112, 0.060, absf(x))
	return Vector2(line + h - e.x, line - h - e.y) * s


# Where the middle of the lips' roll lies, shut, at angle a; r: how thick it is there.
static func _lip_shut(a: float, q: Vector2, r: float) -> Vector2:
	var u := clampf(absf(cos(a)), 0.0, 1.0)
	var x := signf(q.x) * MW * lerpf(u, pow(u, 0.9), u) * 1.0
	var h := _half_gap(u) + r * 0.95 * sqrt(maxf(1.0 - pow(u, 6.0), 0.0))
	return Vector2(x, LINE - 0.0060 * u * u + (h if sin(a) > 0.0 else -h))


# A point from HEAD_C, shut. lip 1: it goes with the upper lip as one piece, -1 with the lower, 0: with the skin round it.
static func shut(p: Vector3, lip := 0, root := Vector3.ZERO, tall := 0.0) -> Vector3:
	if root != Vector3.ZERO:
		# a tooth: it goes with its gum, as long as there is room for it, the lower ones a little behind the upper ones
		var u := absf(root.x) / (MW * 1.07)
		var seat := LINE - 0.0060 * u * u + (_half_gap(u) + 0.0026 if lip > 0 else -_half_gap(u) - 0.0008)
		var corner := smoothstep(0.72, 0.90, u)
		var k := minf(1.0, 2.0 * _half_gap(u) * 0.86 / maxf(tall, 1e-4))
		var q := root + (p - root) * Vector3(lerpf(k, 1.0, 0.5), k, lerpf(k, 1.0, 0.5))
		return q + Vector3(-signf(root.x) * 0.0030 * corner, seat - root.y, (0.0010 if lip > 0 else -LIP_IN - 0.0025) - 0.0040 * corner)
	if lip != 0:
		# (the gums, drawn back along the lips)
		return shut(p) + Vector3(0, (0.0050 if lip > 0 else -0.0050) * smoothstep(1.0, 0.7, absf(p.x) / MW), -0.0035)
	if p.z < 0.0:
		return p
	var e := _edges(p.x)
	var m := _lip_moves(p.x)
	var dy := 0.0
	var back := LIP_IN * smoothstep(MOUTH_Y + MH * 0.4, e.y + 0.004, p.y) * smoothstep(e.y - 0.042, e.y - 0.018, p.y) * smoothstep(0.085, 0.045, absf(p.x))
	if p.y >= e.x:
		dy = m.x * smoothstep(NOSE_Y - 0.008, e.x + 0.002, p.y)
	elif p.y > e.y:
		dy = lerpf(m.y, m.x, (p.y - e.y) / maxf(e.x - e.y, 1e-4))
	else:
		dy = lerpf(m.y, CHIN_UP * smoothstep(0.120, 0.055, absf(p.x)), smoothstep(0.0, 0.042, e.y - p.y))
	# (the round ends of the open mouth fold together into a corner)
	var mm := mouth(p.x, p.y)
	var fold := 0.62 * absf(p.y - (e.x + e.y) * 0.5) * smoothstep(0.022, 0.056, absf(p.x)) * (1.0 if mm < 1.0 else g(mm - 1.0, 0.32))
	return p + Vector3(-signf(p.x) * minf(fold, 0.016), dy * smoothstep(0.0, 0.055, p.z), -back)


# The same mesh made twice, shut and roaring, as one: shut, the roar its blend shape (painted by where the roar has each point).
static func _both(make: Callable) -> ArrayMesh:
	var o: Array = (make.call(false) as ArrayMesh).surface_get_arrays(0)
	var c: Array = (make.call(true) as ArrayMesh).surface_get_arrays(0)
	c[Mesh.ARRAY_CUSTOM0] = o[Mesh.ARRAY_CUSTOM0]
	var shape := []
	shape.resize(Mesh.ARRAY_MAX)
	shape[Mesh.ARRAY_VERTEX] = o[Mesh.ARRAY_VERTEX]
	shape[Mesh.ARRAY_NORMAL] = o[Mesh.ARRAY_NORMAL]
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	out.add_blend_shape("open")
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, c, [shape], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


static func _brow_y(x: float) -> float:
	var ax := absf(x)
	return EYE.y + 0.0205 + 0.10 * ax - 1.1 * maxf(ax - 0.062, 0.0)


# The head's skin, without the hole of the mouth, the way `d` points (from HEAD_C).
static func _shut(d: Vector3) -> Vector3:
	var p := MF.surface(d, FACE)
	# (the skin's lowest rows stop inside the neck instead of running on down it)
	var nz := p.z + DC.z - M.neck_zc(p.y + DC.y)
	if p.y < -0.118 and Vector2(p.x, nz).length() < 0.071:
		p *= -0.118 / p.y
	var ax := absf(p.x)
	# broad, and broader down: cheeks, jowls
	var low := smoothstep(0.045, -0.065, p.y)
	p.x *= 1.06 + 0.33 * low
	p.z += 0.012 * low * smoothstep(-0.06, 0.03, p.z)
	# the jaw dropped, a second chin under it
	p.y -= 0.037 * smoothstep(-0.066, -0.108, p.y) * smoothstep(-0.05, 0.05, p.z)
	if d.z > 0.0:
		var on := smoothstep(0.2, 0.6, d.z)
		p.y += on * NOSE_UP * g2(ax, p.y - MF.NOSE_Y + 0.002, 0.030, 0.0165)
		var y := p.y
		ax = absf(p.x)
		# the brow over the glasses, the lines between
		p.z += on * 0.0085 * smoothstep(0.0, 0.016, ax) * smoothstep(0.095, 0.07, ax) * g(y - _brow_y(p.x), 0.0105)
		p.z -= on * 0.003 * g(ax - 0.006, 0.003) * g(y - EYE.y - 0.024, 0.012)
		# the groove from the nose down to the lip, a low ridge each side
		p.z -= on * (0.0034 * g(ax, 0.0042) - 0.0020 * g(ax - 0.0088, 0.0032)) * smoothstep(NOSE_Y - 0.007, NOSE_Y - 0.012, y) * smoothstep(MOUTH_Y + MH * 0.95, MOUTH_Y + MH * 1.12, y)
		# his nostrils, let in
		p.z -= on * 0.0060 * g2(ax - 0.0128, y - NOSE_Y + 0.0072, 0.0050, 0.0036)
		# the nose spread wide
		p.x *= 1.0 + 0.30 * g2(ax, y - NOSE_Y, 0.024, 0.016) * on
		# round the mouth: pushed out like a muzzle, the cheeks bunched over the corners, the fold from the nose round them
		p.z += on * 0.0085 * g(mouth(p.x, y) - 1.06, 0.30)
		p.z += on * 0.0100 * g2(ax - 0.068, y + 0.030, 0.021, 0.016)
		var fx := 0.026 + 0.045 * smoothstep(NOSE_Y, MOUTH_Y, y)
		p.z -= on * 0.0038 * g(ax - fx - 0.006, 0.0042) * smoothstep(NOSE_Y + 0.006, NOSE_Y - 0.006, y) * smoothstep(MOUTH_Y - 0.02, MOUTH_Y, y)
		p.z -= on * 0.0030 * g(y + 0.1365, 0.005) * smoothstep(0.05, 0.02, ax)
	return p


static func _head_r(d: Vector3) -> Vector3:
	var p := _shut(d)
	if d.z > 0.2:
		var m := mouth(p.x, p.y)
		p.z -= DEEP * smoothstep(1.02, 0.80, m) + 0.0062 * g(m - 1.09, 0.11)      # (and a bed for the lips)
	return p


# ---------------- the head: skin, ears, neck ----------------

# His neck: the figure's at the collar, as thick as his jaw over it, two rolls at the nape and one under the chin.
static func _neck_k(y: float, back_t: float) -> float:
	var k := 1.0 + 0.80 * smoothstep(1.885, 1.960, y)
	k *= 1.0 + 0.06 * smoothstep(1.955, 2.035, y) * smoothstep(-0.55, 0.6, back_t)
	var b := smoothstep(0.15, 0.75, back_t)
	k += b * (0.075 * g(y - 1.986, 0.012) + 0.080 * g(y - 2.020, 0.012))
	k *= 1.0 - 0.50 * smoothstep(0.0, 0.6, -back_t) * smoothstep(1.962, 1.985, y)      # (in front, inside his jaw: clear of the open mouth)
	k *= 1.0 - 0.22 * b * smoothstep(2.030, 2.056, y)
	return k + 0.30 * smoothstep(-0.1, 0.8, -back_t) * g(y - 1.948, 0.020) * smoothstep(1.90, 1.93, y)


static func neck_skin(y: float) -> float:
	return maxf(K.curve(M.NECK, minf(y, 2.04)) * _neck_k(y, -1.0), M.neck_base_r(y) if y < 1.94 else 0.0)


static func _skin_mesh() -> ArrayMesh:
	if not _cache.has("skin"):
		_cache["skin"] = _both(_skin_made)
	return _cache["skin"]


static func _skin_made(closed: bool) -> ArrayMesh:
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 0, 1), Q.P_SKIN)
	# rows closest through the face (and closer still at the mouth and the brow), columns closest at the front
	var ths := _spread(46, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.2 * smoothstep(0.25, 0.5, th) * smoothstep(2.25, 1.95, th) + 2.0 * g(th - 0.90, 0.24) + 1.4 * g(th - 1.82, 0.13))
	var phs := _spread(50, -PI, PI, func(ph: float) -> float:
		return 1.0 + 2.6 * g(ph, 0.85) + 1.0 * g(absf(ph) - 0.42, 0.14))
	var rows := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		for j in 50:
			var ph: float = phs[j]
			var d := Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))
			row.append(DC + _head_r(d))
			pts.append(fit(DC + _shut(d)))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC - Vector3(0, 0, -0.02), true)
	_cache["skin_pts"] = pts
	for s: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 0.35, 1, 1), Q.P_SKIN)
		HE.man(b, DC, s, _shut, {"tip": 0.10, "flare": 0.42})
	# the lips, a soft roll round the hole (painted by where it lies: FACE_GLSL)
	b.group()
	b.paint(Color(1, 0, 1, 1), Q.P_SKIN)
	var lips_from: int = b.v.size()
	var lips := []
	for i in 37:
		var a := TAU * i / 36.0
		var q := rim(a, 1.035 + 0.060 * absf(sin(a)))
		var mid := DC + Vector3(q.x, q.y, _front(q.x, q.y) + 0.0002 + 0.0034 * pow(absf(q.x) / MW, 3.0))
		# (thin at the corners, full in the middle, the lower one fuller; the upper one dips under the nose)
		var up := maxf(sin(a), 0.0)
		var full := pow(absf(q.x) / MW, 2.0)
		var r := lerpf(0.0060, 0.0020, smoothstep(0.02, 0.85, full)) + 0.0012 * maxf(-sin(a), 0.0) * (1.0 - full) + 0.0008 * up * g(absf(q.x) - 0.012, 0.008)
		mid.y -= 0.0012 * up * g(q.x, 0.005)
		var ring := []
		for j in 9:
			var e := TAU * j / 8.0
			ring.append(mid + Vector3(cos(a), sin(a), 0) * cos(e) * r * 1.15 + Vector3(0, 0, sin(e) * r))
		if closed:
			var was := mid - DC
			var to := _lip_shut(a, q, r)
			var in_z := _front(to.x, to.y + 0.0) if absf(to.x) > MW * 0.8 else was.z
			var by := Vector3(to.x - was.x, to.y - was.y, minf(in_z - was.z, 0.0) - LIP_IN * smoothstep(0.0, 0.5, -sin(a)))
			for j in 9:
				ring[j] += by
		lips.append(ring)
	var mids := lips.map(func(ring: Array) -> Vector3: return ((ring[0] as Vector3) + ring[4]) * 0.5)
	b.grid(lips, func(p: Vector3) -> Vector3:
		var m: Vector3 = mids[0]
		for o: Vector3 in mids:
			if o.distance_squared_to(p) < m.distance_squared_to(p):
				m = o
		return p - m)
	if closed:
		for i in lips_from:
			b.v[i] = DC + shut(b.v[i] - DC)
	_fit_all(b)
	# the neck, down into the torso's sheath
	b.group()
	b.use(M.rule())
	b.paint(Color(1, 0, 1, 0.5), Q.P_SKIN)
	var ys := []
	var y := 1.84
	while y < 2.056:
		ys.append(y)
		y += lerpf(0.02, 0.0062, smoothstep(1.90, 1.93, y))
	var rings := []
	for yy: float in ys:
		var ring := []
		for j in 24:
			var a := TAU * j / 24.0
			var k := _neck_k(yy, -sin(a))
			var q := M.neck_point(minf(yy, 2.04), a)
			var zc := M.neck_zc(yy)
			ring.append(Vector3(q.x * k, yy, zc + (q.z - M.neck_zc(minf(yy, 2.04))) * k))
		rings.append(ring)
	var base: int = b.v.size()
	b.tube(rings, false)
	for i in range(base, b.v.size()):
		# (the jaw's shade on his throat, the creases between the rolls)
		var p: Vector3 = b.v[i]
		var back := smoothstep(0.02, -0.05, p.z)
		var li := lerpf(1.0 - 0.28 * smoothstep(1.955, 1.985, p.y) * smoothstep(0.0, 0.05, p.z), 1.0, back)
		li *= 1.0 - 0.45 * back * (g(p.y - 2.003, 0.006) + 0.8 * g(p.y - 1.967, 0.006) + g(p.y - 2.038, 0.007))
		b.col[i] = Color(li, 0, 1, 0.5)
	return b.commit()


# ---------------- the lips, the gums, the teeth, the tongue ----------------

# Where the skin is at (x, y) from HEAD_C, in front.
static func _front(x: float, y: float) -> float:
	var z := 0.1
	for k in 9:
		var p := _shut(Vector3(x, y, z).normalized())
		z = clampf(z + (p.z - z) * 0.9 + 0.0, 0.03, 0.22)
		# (the ray's point drifts off x, y as it stretches: pull it back along itself)
		var q := Vector3(x, y, z)
		if absf(p.length() - q.length()) < 0.0004:
			break
		z = clampf(z * p.length() / maxf(q.length(), 1e-4), 0.03, 0.22)
	return z


# [angle round the mouth, length, thickness] upper row, then the lower one
const TEETH := [
	[0.15, 0.0089, 0.0036], [0.37, 0.0096, 0.0038], [0.59, 0.0107, 0.0040], [0.81, 0.0190, 0.0052], [1.02, 0.0133, 0.0045], [1.24, 0.0144, 0.0047], [1.46, 0.0149, 0.0048], [1.68, 0.0149, 0.0048], [1.90, 0.0144, 0.0047], [2.12, 0.0133, 0.0045], [2.34, 0.0190, 0.0052], [2.55, 0.0107, 0.0040], [2.77, 0.0096, 0.0038], [2.99, 0.0089, 0.0036],
	[-0.180, 0.0082, 0.0036], [-0.440, 0.0090, 0.0038], [-0.690, 0.0112, 0.0042], [-0.915, 0.0158, 0.0050], [-1.130, 0.0120, 0.0045], [-1.352, 0.0132, 0.0048], [-1.571, 0.0136, 0.0049], [-1.790, 0.0132, 0.0048], [-2.012, 0.0120, 0.0045], [-2.227, 0.0158, 0.0050], [-2.452, 0.0112, 0.0042], [-2.702, 0.0090, 0.0038], [-2.962, 0.0082, 0.0036],
]


static func teeth_mesh() -> ArrayMesh:
	if not _cache.has("teeth"):
		_cache["teeth"] = _both(_teeth_made)
	return _cache["teeth"]


static func _teeth_made(closed: bool) -> ArrayMesh:
	# (each part of it goes with the lip it belongs to)
	var go := func(b, from: int, lip: int, root: Vector3, tall: float) -> void:
		if closed:
			for i in range(from, b.v.size()):
				b.v[i] = DC + shut(b.v[i] - DC, lip, root, tall)
	var base := 0
	var b := K.Bag.new()
	b.use(K.HEAD)
	# the gums: a wet ridge just inside the lips
	for half: Array in [[0.05, PI - 0.05], [-PI + 0.05, -0.05]]:
		var path := []
		for i in 21:
			var q := rim(lerpf(half[0], half[1], i / 20.0), 0.91)
			path.append(DC + Vector3(q.x, q.y, _front(q.x, q.y) - 0.0135))
		b.group()
		b.paint(Color(0.42, 0, 0), Q.GUM)
		base = b.v.size()
		b.round_tube(path, Vector3(0, 0, 1), 7, func(_t: float) -> float: return 0.0068)
		go.call(b, base, 1 if float(half[0]) > 0.0 else -1, Vector3.ZERO, 0.0)
	# the inside of his mouth: a dark cup, open to the front, its back flat
	var deep := DC.z + _front(0.0, MOUTH_Y) - 0.060
	var cup := []
	for e: Array in [[1.03, 0.007, 0.0], [0.98, 0.010, 0.0], [0.95, 0.0, 0.45], [0.86, 0.0, 0.85], [0.60, 0.0, 1.0], [0.02, 0.0, 1.0]]:
		var ring := []
		for i in 25:
			var q := rim(TAU * i / 24.0, e[0])
			ring.append(DC + Vector3(q.x, q.y, lerpf(_front(q.x, q.y) - maxf(float(e[1]), 0.010 if float(e[2]) > 0.0 else 0.0), deep - DC.z, e[2])))
		cup.append(ring)
	b.group()
	b.paint(Color(0.05, 0, 0), Q.GUM)
	base = b.v.size()
	b.grid(cup, func(p: Vector3) -> Vector3: return DC + Vector3(0, MOUTH_Y, 0.16) - p)
	go.call(b, base, 0, Vector3.ZERO, 0.0)
	for q: Array in TEETH:
		var at := rim(q[0], 0.90)
		var p := DC + Vector3(at.x, at.y, _front(at.x, at.y) - 0.0095)
		var s := signf(sin(q[0]))
		var dir := Vector3(-at.x * 2.2, -s, 0.10).normalized()
		var l: float = float(q[1]) * 1.28
		var r: float = float(q[2]) * 1.18
		var side := Vector3(1, 0, 0)
		side = (side - dir * side.dot(dir)).normalized()
		var fw := dir.cross(side)
		var rings := []
		for e: Array in [[-0.10, 0.80], [0.12, 1.0], [0.42, 0.80], [0.72, 0.44], [1.0, 0.03]]:
			var ring := []
			for j in 7:
				var a := TAU * j / 7.0
				ring.append(p + dir * l * float(e[0]) + side * cos(a) * r * float(e[1]) + fw * (sin(a) * r * 0.72 * float(e[1])) - Vector3(0, 0, 0.006) * float(e[0]) * float(e[0]))
			rings.append(ring)
		b.group()
		b.paint(Color(1, 0, 0), Q.TOOTH)
		base = b.v.size()
		b.tube(rings, false)
		go.call(b, base, 1 if s > 0.0 else -1, p - DC, l)
	b.group()
	base = b.v.size()
	b.paint(Color(0.75, 0, 0), Q.GUM)
	var z := _front(0.0, MOUTH_Y)
	b.blob(DC + Vector3(0, MOUTH_Y - 0.021, z - 0.034), 8, 12, func(d: Vector3) -> Vector3:
		return Vector3(d.x * 0.032, d.y * 0.0125 - 0.004 * exp(-pow(d.x / 0.3, 2.0)) + 0.0150 * smoothstep(-0.2, 1.0, d.z), d.z * 0.026))
	var top := _front(0.0, MOUTH_Y + MH)
	# the thin folds of skin that tie the tongue to the floor of his mouth, and his upper lip to the gum
	for fold: Array in [[Vector3(0, MOUTH_Y - 0.0140, z - 0.0150), Vector3(0, MOUTH_Y - 0.0245, z - 0.0165), Vector3(0, MOUTH_Y - 0.0350, z - 0.0100), 0.0020, 0.0042],
			[Vector3(0, MOUTH_Y + MH * 0.72, top - 0.0075), Vector3(0, MOUTH_Y + MH * 0.86, top - 0.0045), Vector3(0, MOUTH_Y + MH * 1.04, top - 0.0005), 0.0012, 0.0032]]:
		b.group()
		b.paint(Color(0.95, 0, 0), Q.GUM)
		b.round_tube([DC + (fold[0] as Vector3), DC + (fold[1] as Vector3), DC + (fold[2] as Vector3)], Vector3(0, 0, 1), 6, func(t: float) -> float: return lerpf(fold[3], fold[4], t))
	go.call(b, base, 0, Vector3.ZERO, 0.0)
	_fit_all(b)
	return b.commit()


# ---------------- the glasses ----------------
# One wraparound sheet, columns by the angle round his head, each from the lower edge to the upper; its distance from his
# face smoothed along it, so it never touches brow, nose or cheek. Two deep lenses that sweep up to the temples.
const SHADE_AZ := 1.24
const COLS := 25
const ROWS := 5
const THICK := 0.0026


static func _az(i: int) -> float:
	var u := float(i) / (COLS - 1) * 2.0 - 1.0
	return SHADE_AZ * signf(u) * pow(absf(u), 1.3)


static func _top(az: float) -> float:
	var t := absf(az) / SHADE_AZ
	return EYE.y + 0.0155 + 0.0045 * t - 0.002 * exp(-pow(az / 0.07, 2.0))


static func _bot(az: float) -> float:
	var t := absf(az) / SHADE_AZ
	var bx := absf(sin(az)) * 0.15
	var notch := exp(-pow(bx / 0.0105, 2.0))
	var deep := smoothstep(0.012, 0.03, bx)
	return EYE.y - 0.0095 - 0.0145 * deep * (1.0 - smoothstep(0.3, 1.0, t)) + 0.0155 * notch + 0.0075 * smoothstep(0.45, 1.0, t)


static func _face_rh(az: float, y: float) -> float:
	var dir := Vector3(sin(az), 0.0, cos(az))
	var lo := -1.2
	var hi := 1.2
	for k in 16:
		var mid := (lo + hi) * 0.5
		if _shut(dir * cos(mid) + Vector3.UP * sin(mid)).y < y:
			lo = mid
		else:
			hi = mid
	var e := (lo + hi) * 0.5
	var p := _shut(dir * cos(e) + Vector3.UP * sin(e))
	return Vector2(p.x, p.z).length()


static func _radii() -> Array:
	if _cache.has("radii"):
		return _cache["radii"]
	var need := []
	for i in COLS:
		var az := _az(i)
		var m := 0.0
		for k in 6:
			m = maxf(m, _face_rh(az, lerpf(_bot(az) - 0.003, _top(az) + 0.002, k / 5.0)))
		need.append(m + THICK + lerpf(0.0016, 0.0062, smoothstep(0.06, 0.5, absf(az) / SHADE_AZ)))
	var r := need.duplicate()
	for pass_i in 5:
		for it in 7:
			var nr := r.duplicate()
			for i in range(1, COLS - 1):
				nr[i] = 0.25 * float(r[i - 1]) + 0.5 * float(r[i]) + 0.25 * float(r[i + 1])
			r = nr
		for i in COLS:
			r[i] = maxf(float(r[i]), float(need[i]))
	_cache["radii"] = r
	return r


static func _shade(i: int, v: float, inner: float) -> Vector3:
	var az := _az(i)
	var y := lerpf(_bot(az), _top(az), v)
	var rr := float(_radii()[i]) - 0.004 * (1.0 - v) + 0.0016 * sin(PI * v) - inner
	return DC + Vector3(sin(az) * rr, y, cos(az) * rr)


static func shades_mesh() -> ArrayMesh:
	if _cache.has("shades"):
		return _cache["shades"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	for side in 2:
		var rows := []
		for i in COLS:
			var row := []
			for k in ROWS:
				row.append(_shade(i, float(k) / (ROWS - 1), 0.0 if side == 0 else THICK))
			rows.append(row)
		b.group()
		b.paint(Color(1, 1, 1, 1.0 if side == 0 else 0.5), Q.LENS)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - DC.z) * (1.0 if side == 0 else -1.0))
	# the frame: a thick bar along the top, a thinner one under the lenses, closed at the temples
	b.paint(Color(1, 1, 1, 1), Q.FRAME)
	var loop := []
	for i in COLS:
		loop.append(_shade(i, 1.0, THICK * 0.5))
	var low := []
	for i in COLS:
		low.append(_shade(COLS - 1 - i, 0.0, THICK * 0.5))
	b.group()
	b.sweep(loop, Vector3.UP, 8, func(_i: int, j: int) -> Vector2:
		var a := TAU * (j + 0.5) / 8.0
		return Vector2(cos(a) * 0.0032, sin(a) * 0.0042))
	b.group()
	b.round_tube(low, Vector3.UP, 6, func(_t: float) -> float: return 0.0023)
	for s: float in [-1.0, 1.0]:
		var i0 := COLS - 1 if s > 0.0 else 0
		# the end piece, its steel hinge, and the arm back over the ear
		b.paint(Color(1, 1, 1, 1), Q.FRAME)
		b.group()
		b.sweep([_shade(i0, -0.08, THICK * 0.5), _shade(i0, 0.5, THICK * 0.5), _shade(i0, 1.1, THICK * 0.5)], Vector3(s, 0, 0), 6, func(_i: int, j: int) -> Vector2:
			return Vector2(cos(TAU * j / 6.0), sin(TAU * j / 6.0)) * 0.0038)
		var a0 := _shade(i0, 0.66, THICK * 0.4)
		var pts := [a0]
		for e: Array in [[1.36, 0.0165, 0.0052], [1.52, 0.0145, 0.005], [1.68, 0.0125, 0.0045], [1.83, 0.008, 0.0065], [1.97, -0.006, 0.0065], [2.06, -0.022, 0.0055]]:
			var az: float = float(e[0]) * s
			var rh := _face_rh(az, e[1]) + float(e[2])
			pts.append(DC + Vector3(sin(az) * rh, e[1], cos(az) * rh))
		var path := K.spline(pts, 20)
		b.group()
		b.sweep(path, Vector3.UP, 8, func(ii: int, j: int) -> Vector2:
			var t := float(ii) / 20.0
			var a := TAU * (j + 0.5) / 8.0
			return Vector2(cos(a) * 0.0017, sin(a) * lerpf(0.0078, 0.0038, smoothstep(0.1, 0.9, t))))
	_fit_all(b)
	_cache["shades"] = b.commit()
	return _cache["shades"]


# ---------------- the paint ----------------

static func material(skin_hex: String) -> ShaderMaterial:
	var c := "const vec3 DC = vec3(%.5f, %.5f, %.5f);\nconst vec2 EYE = vec2(%.5f, %.5f);\nconst float NOSE_Y = %.5f;\nconst float MOUTH_Y = %.5f;\nconst float MW = %.5f;\nconst float MH = %.5f;\nconst vec3 PIV = vec3(%.5f, %.5f, %.5f);\nconst vec3 OFF = vec3(%.5f, %.5f, %.5f);\nconst float SIZE = %.5f;\n" \
			% [DC.x, DC.y, DC.z, EYE.x, EYE.y, NOSE_Y, MOUTH_Y, MW, MH, PIV.x, PIV.y, PIV.z, OFF.x, OFF.y, OFF.z, SIZE]
	return Q.skin("head", skin_hex, c + FACE_FNS, FACE_GLSL)


const FACE_FNS := """
uniform float mouth_open = 0.0;      // (mouth_rig.gd; read by Jaw)
float mouth(vec2 p) {
	float dy = (p.y - MOUTH_Y - 0.0035 * (p.x / MW) * (p.x / MW)) / MH;
	return pow(pow(abs(p.x) / (MW * (1.0 - 0.10 * clamp(-dy, 0.0, 1.0))), 2.8) + pow(abs(dy), 2.4), 1.0 / 2.6);
}
float brow_y(float x) {
	float ax = abs(x);
	return EYE.y + 0.0205 + 0.10 * ax - 1.1 * max(ax - 0.062, 0.0);
}
"""

# (pasted into djinn_demon_look.gd's skin shader: c the skin's color so far, rough, spec, h)
const FACE_GLSL := """
	vec3 hp = (rp - PIV - OFF) / SIZE + PIV;
	vec2 f = hp.xy - DC.xy;
	float fx = abs(f.x);
	float on_face = step(0.75, vc.a) * smoothstep(0.0, 0.03, hp.z - DC.z);
	if (vc.a > 0.75) {
		// the crown of his head: bright blue running down into the puhple, blotched where they meet
		float up = f.y + 0.030 * (n - 0.5) + 0.014 * (vn(hp * 60.0) - 0.5) + 0.10 * min(hp.z - DC.z, 0.0);
		float blue = smoothstep(0.030, 0.088, up);
		vec3 top = mix(vec3(0.07, 0.36, 0.86), vec3(0.22, 0.78, 1.0), smoothstep(0.06, 0.125, up)) * (0.82 + 0.34 * n);
		c = mix(c, top, blue * 0.95);
	}
	if (on_face > 0.0) {
		c = mix(c, c * vec3(1.28, 1.2, 1.12), on_face * clamp(0.6 * gs(f.x, 0.010) * gs(f.y - NOSE_Y - 0.004, 0.009) + 0.5 * gs(fx - 0.070, 0.02) * gs(f.y + 0.022, 0.011) + 0.4 * gs(f.x, 0.022) * gs(f.y + 0.142, 0.009), 0.0, 1.0));
		// the nose: the nostrils, the creases round its wings
		vec2 nq = vec2(fx, f.y) - vec2(0.0158, NOSE_Y - 0.0068);
		nq = vec2(nq.x * 0.94 + nq.y * 0.34, -nq.x * 0.34 + nq.y * 0.94);
		c = mix(c, deep * 0.16, on_face * smoothstep(0.25, -0.2, length(nq / vec2(0.0078, 0.0043)) - 1.0) * 0.95);
		float wing = length((vec2(fx, f.y) - vec2(0.0235, NOSE_Y - 0.0032)) / vec2(0.0112, 0.0082));
		c = mix(c, deep, on_face * 0.55 * gs(wing - 1.08, 0.17) * smoothstep(0.026, 0.032, fx) * smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.004, f.y));
		// the groove between the nose and the lip, a pale ridge each side of it
		float phil = on_face * smoothstep(NOSE_Y - 0.008, NOSE_Y - 0.013, f.y) * smoothstep(1.16, 1.24, mouth(f)) * step(MOUTH_Y, f.y);
		c = mix(c, deep * 0.9, phil * 0.60 * gs(f.x, 0.0036));
		c *= 1.0 + 0.22 * phil * gs(fx - 0.0086, 0.0028);
		// the fold from the nose round the mouth, the scowl's lines, the dark under the brow and behind the glasses
		float fold = fx - 0.032 - 0.045 * smoothstep(NOSE_Y, MOUTH_Y, f.y);
		c = mix(c, deep * 0.8, on_face * 0.7 * gs(fold, 0.0028) * smoothstep(NOSE_Y + 0.006, NOSE_Y - 0.006, f.y) * smoothstep(MOUTH_Y - 0.022, MOUTH_Y, f.y));
		c = mix(c, deep * 0.7, on_face * 0.7 * gs(fx - 0.006, 0.0017) * gs(f.y - EYE.y - 0.025, 0.012));
		for (int k = 0; k < 2; k++) {
			c = mix(c, deep, on_face * 0.40 * gs(f.y - brow_y(f.x) - 0.019 - 0.013 * float(k) - 0.1 * fx, 0.0016) * smoothstep(0.066, 0.04, fx));
		}
		c = mix(c, deep * 0.6, on_face * 0.8 * smoothstep(-0.027, -0.012, f.y) * smoothstep(0.022, 0.013, f.y) * smoothstep(0.012, 0.022, fx));
		// the mouth: a dark lip round it, black and dark red inside
		float m = mouth(f);
		float lip = smoothstep(1.26, 1.13, m) * on_face;
		c = mix(c, skin_col * vec3(1.12, 0.60, 0.68), lip * 0.80);
		c = mix(c, skin_col * vec3(1.26, 0.76, 0.80), on_face * gs(m - 1.12, 0.06) * 0.40);
		float in_ = smoothstep(1.02, 0.96, m) * on_face;
		c = mix(c, mix(vec3(0.05, 0.008, 0.02), vec3(0.26, 0.03, 0.07), smoothstep(0.70, 1.0, m)), in_);
		shade = mix(shade, 1.0, in_);
		rough = mix(rough, 0.3, max(lip, in_) * 0.8);
	}
"""


# Opens his mouth as far as mouth_rig.gd says: shut on the move, now and then a roar standing about.
class Jaw extends SkeletonModifier3D:
	var _m := []

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if _m.is_empty():
			for n in ["DjinnDemon_Skin", "DjinnDemon_Teeth"]:
				var mi := sk.get_node_or_null(n) as MeshInstance3D
				if mi == null or mi.get_blend_shape_count() < 1:
					return
				_m.append(mi)
		if not is_instance_valid(_m[0]) or not is_instance_valid(_m[1]):
			return
		var mat := (_m[0] as MeshInstance3D).material_override as ShaderMaterial
		var v = mat.get_shader_parameter("mouth_open") if mat != null else null
		var to := float(v) if v != null else 0.0
		if absf((_m[0] as MeshInstance3D).get_blend_shape_value(0) - to) > 0.001:
			for mi: MeshInstance3D in _m:
				mi.set_blend_shape_value(0, to)
