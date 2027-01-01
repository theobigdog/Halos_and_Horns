# What the Blessed Djinn carries (djinn_angel.gd), each thing rigid on one bone:
#   - the burning sword at his left hip: a curved blade with the outline of a torch's flame, blue-white where it leaves the guard and
#     pale gold on, a flame round it that runs off its point; brass guard, leather grip, a gold flame for a pommel; no scabbard could
#     hold it, so it hangs by a brass hook from a strap on the belt;
#   - the crossbow across his back, muzzle down, its butt over his right shoulder: a walnut stock with brass mounts, a brass-faced
#     bow bound on with cord, the string drawn to the nut, a bolt in the groove whose tip glows, a spare one clipped to its side.
# Each is built in a space of its own (y along it) and set in place by a transform. The fire is in djinn_angel_mat.gd (FIRE).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Q = preload("res://scripts/tall/theo_angel_kit.gd")
const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const Mat = preload("res://scripts/tall/djinn_angel_mat.gd")

static var _cache := {}


static func add(sk: Skeleton3D, m: Material) -> void:
	var sword := K.hang(sk, "hips", "DA_Sword", _made("sword", _sword_mesh), m)
	var fire := MeshInstance3D.new()
	fire.name = "DA_Flame"
	fire.mesh = _made("fire", _fire_mesh)
	fire.material_override = Mat.fire()
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fire.transform = K.space("hips")
	sword.add_child(fire)
	var bow := K.hang(sk, "chest", "DA_Crossbow", _made("bow", _bow_mesh), m)
	var glow := MeshInstance3D.new()
	glow.name = "DA_TipGlow"
	glow.mesh = _made("glow", _glow_mesh)
	glow.material_override = C.glow_mat("djinn_tip", "#ff9a2e", "#fff0c4", 0.16)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.extra_cull_margin = 0.1
	glow.transform = K.space("chest")
	bow.add_child(glow)


static func _made(key: String, make: Callable) -> ArrayMesh:
	if not _cache.has(key):
		_cache[key] = make.call()
	return _cache[key]


# ================================================================ the sword

const GUARD := Vector3(0.29, 1.275, 0.045)
const DOWN := Vector3(0.245, -0.79, -0.55)
const LONG := 0.72


# y down the blade, x toward its back (up and behind him), z out from his side
static func _sword_at() -> Transform3D:
	var y := DOWN.normalized()
	var z := Vector3(1.0, 0.0, 0.0)
	z = (z - y * z.dot(y)).normalized()
	return Transform3D(Basis(y.cross(z).normalized(), y, z), GUARD)


# How far the blade's middle line has bent toward its back there, and half its width.
static func _bend(t: float) -> float:
	return -0.02 * sin(PI * t) + 0.115 * t * t


const WIDE := [[0.0, 0.0155], [0.08, 0.0165], [0.2, 0.0215], [0.34, 0.0205], [0.5, 0.0285], [0.63, 0.0265], [0.76, 0.0325], [0.86, 0.025], [0.94, 0.0125], [1.0, 0.0008]]


static func _sword_mesh() -> ArrayMesh:
	var b := K.Bag.new()
	b.use(["hips"])
	var T := _sword_at()
	# ---- the guard: two arms curling, one down the blade, one back to the grip; a collar in the middle
	b.paint(Color(1, 0, 0), Mat.P_GOLD)
	for s: float in [-1.0, 1.0]:
		var path := []
		for p: Vector3 in K.spline([Vector3(0, 0.0, 0), Vector3(s * 0.035, 0.003 * s, 0), Vector3(s * 0.066, 0.017 * s, 0), Vector3(s * 0.082, 0.04 * s, 0), Vector3(s * 0.071, 0.056 * s, 0)], 10):
			path.append(T * p)
		Q.tube(b, path, func(t: float) -> float: return lerpf(0.0105, 0.0055, t), 8, 0.0, true, 0.85, T.basis.z)
		_ball(b, path[-1], 0.0088)
	var along := Transform3D(T.basis * Basis(Vector3(1, 0, 0), -PI * 0.5), T.origin)      # (its z down the blade)
	Q.lathe(b, along, [[0.012, -0.03], [0.0165, -0.022], [0.0185, -0.01], [0.021, 0.0], [0.0185, 0.01], [0.0195, 0.02], [0.0165, 0.032]], 14)
	# ---- the grip: dark leather bound in a spiral, gold wire in the hollows
	b.paint(Color(0, 0.5, 0), Mat.P_LEATHER)
	var prof := []
	for i in 13:
		var t := i / 12.0
		prof.append([0.0132 + 0.0032 * sin(PI * t) + 0.0012 * (1.0 if i % 2 == 0 else -1.0), -0.028 - 0.122 * t])
	Q.lathe(b, along, prof, 10)
	b.paint(Color(1, 0, 0), Mat.P_GOLD)
	Q.lathe(b, along, [[0.013, -0.146], [0.0175, -0.15], [0.0175, -0.158], [0.012, -0.163]], 12)
	# (its pommel: a flame of gold, leaning)
	b.group()
	b.blob(T * Vector3(0, -0.18, 0), 10, 12, func(d: Vector3) -> Vector3:
		var up := maxf(-d.y, 0.0)
		return T.basis * Vector3(d.x * 0.0205 * (1.0 - 0.5 * up * up) + 0.011 * pow(up, 4.0), d.y * (0.019 + 0.021 * pow(up, 3.0)), d.z * 0.0165 * (1.0 - 0.5 * up * up)))
	# ---- the hook it hangs by, and the strap up to the belt
	b.paint(Color(0, 1, 0), Mat.P_GOLD)
	var ring := []
	for i in 13:
		var a := TAU * (i % 12) / 12.0
		ring.append(T * Vector3(cos(a) * 0.027, 0.043, sin(a) * 0.022))
	Q.tube(b, ring, 0.0045, 5, 0.0, false)
	var top := Vector3(0.222, 1.352, 0.07)
	var low: Vector3 = T * Vector3(0.004, 0.043, -0.026)
	b.paint(Color(0, 0.5, 0), Mat.P_LEATHER)
	for k: float in [-1.0, 1.0]:
		Q.tube(b, [top + Vector3(0.002, 0.006, 0.016 * k), (top + low) * 0.5 + Vector3(0.011, 0.004, 0.014 * k), low + Vector3(0.004, 0.0, 0.003 * k)], 0.0085, 6, 0.0, true, 0.4, Vector3(0, 0, 1))
	b.paint(Color(0, 1, 0), Mat.P_GOLD)
	_ball(b, top + Vector3(0.008, 0.002, 0.016), 0.0066)
	_ball(b, top + Vector3(0.008, 0.002, -0.016), 0.0066)
	return b.commit_rigid()


static func _ball(b, c: Vector3, r: float) -> void:
	b.group()
	b.blob(c, 4, 7, func(d: Vector3) -> Vector3: return d * r)


static func _fire_mesh() -> ArrayMesh:
	var b := K.Bag.new()
	b.use(["hips"])
	var T := _sword_at()
	# the blade: two slightly raised faces
	for s: float in [-1.0, 1.0]:
		var rows := []
		var uvs := []
		for i in 14:
			var t := i / 13.0
			var w := K.curve(WIDE, t)
			var row := []
			var ur := []
			for j in 5:
				var a := j / 2.0 - 1.0
				row.append(T * Vector3(_bend(t) + a * w, 0.02 + LONG * t, s * 0.0052 * (1.0 - a * a) * (1.0 - 0.6 * t)))
				ur.append(Vector2(a, t))
			rows.append(row)
			uvs.append(ur)
		b.paint(Color(0, 0, 0), 0.0)
		b.group()
		Q.sheet(b, rows, uvs, [], [], T.basis.z * s)
	# the flame round it: one sheet in its plane, two leaning across it
	for q: Array in [[0.0, 0.078, 0.1], [1.05, 0.056, 0.45], [-1.05, 0.056, 0.8]]:
		var rows := []
		var uvs := []
		for i in 15:
			var t := i / 14.0
			var row := []
			var ur := []
			for j in 5:
				var a := j / 2.0 - 1.0
				var w: float = float(q[1]) * lerpf(0.75, 1.15, t)
				row.append(T * Vector3(_bend(t * 1.13) + a * w * cos(q[0]) + 0.01 * t, 0.012 + LONG * 1.13 * t, a * w * sin(q[0])))
				ur.append(Vector2(a, t))
			rows.append(row)
			uvs.append(ur)
		b.paint(Color(q[2], 0, 0), 1.0)
		b.group()
		Q.sheet(b, rows, uvs, [], [], T.basis.z)
	return b.commit_rigid()


# ================================================================ the crossbow

# y toward its muzzle, z up off the stock (away from his back), x across. The bow comes under both wings, where there is nothing behind
# him but his sash: thick enough, with the lit bolt, to be told from ten meters
static func _bow_at() -> Transform3D:
	var y := Vector3(0.2, -0.98, -0.03).normalized()
	var z := Vector3(0.0, 0.0, -1.0)
	z = (z - y * z.dot(y)).normalized()
	return Transform3D(Basis(y.cross(z).normalized(), y, z) * 1.15, Vector3(0.006, 1.64, -0.226))


# the stock: [along, half its width, its underside, its top]
const STOCK := [[-0.405, 0.0135, -0.026, 0.009], [-0.4, 0.0195, -0.05, 0.0155], [-0.35, 0.0215, -0.047, 0.0165], [-0.29, 0.0195, -0.034, 0.015], [-0.22, 0.0155, -0.0165, 0.013], [-0.15, 0.0155, -0.0145, 0.0155],
		[-0.1, 0.0195, -0.021, 0.0195], [-0.04, 0.0235, -0.0255, 0.021], [0.04, 0.0235, -0.0255, 0.021], [0.14, 0.0205, -0.022, 0.0205], [0.24, 0.0205, -0.0215, 0.0205], [0.305, 0.0205, -0.021, 0.0205], [0.325, 0.0155, -0.0155, 0.016]]
const BOW_Y := 0.272
const TIP_X := 0.285


static func _limb(x: float) -> float:
	var ax := absf(x)
	return BOW_Y + 0.012 - 1.02 * ax * ax + 0.115 * smoothstep(0.17, 0.3, ax) * ax


static func _bow_mesh() -> ArrayMesh:
	var b := K.Bag.new()
	b.use(["chest"])
	var T := _bow_at()
	# ---- the stock
	b.paint(Color(0, 0, 0), Mat.P_WOOD)
	var cols := [[], [], []]
	for r: Array in STOCK:
		for k in 3:
			(cols[k] as Array).append([r[0], r[k + 1]])
	var rows := []
	var uvs := []
	var uv2s := []
	for i in 20:
		var y := lerpf(-0.405, 0.325, i / 19.0)
		if i == 1:
			y = -0.4
		var w := K.curve(cols[0], y)
		var z0 := K.curve(cols[1], y)
		var z1 := K.curve(cols[2], y)
		rows.append(_ring(T, y, w, z0, z1, 12, 0.5))
		var ur := []
		var u2 := []
		for j in 13:
			ur.append(Vector2(j / 12.0, i / 19.0))
			u2.append(Vector2(y, 0))
		uvs.append(ur)
		uv2s.append(u2)
	b.group()
	Q.sheet(b, rows, uvs, uv2s, [], (rows[10][6] as Vector3) - (rows[10][0] as Vector3))
	_cap(b, rows[0], -T.basis.y)
	_cap(b, rows[-1], T.basis.y)
	# ---- brass: the butt's plate, a band at the muzzle, the lock's plates, the groove the bolt lies in
	b.paint(Color(0, 1, 0), Mat.P_GOLD)
	_band(b, T, cols, -0.398, -0.378, 0.0024)
	_band(b, T, cols, 0.298, 0.318, 0.0028)
	_band(b, T, cols, 0.13, 0.142, 0.002)
	_band(b, T, cols, -0.165, -0.153, 0.002)
	for s: float in [-1.0, 1.0]:
		var S := T * Transform3D(Basis(Vector3(0, 0, -s), Vector3(0, 1, 0), Vector3(s, 0, 0)), Vector3(s * 0.0232, -0.005, -0.002))
		Q.plate(b, func(u: float, v: float, h: float) -> Vector3:
			var yy := (v - 0.5) * 0.15
			var w := 0.0155 * pow(maxf(1.0 - pow(absf(v - 0.5) * 2.0, 3.0), 0.0), 0.5) + 0.0008
			return S * Vector3((u - 0.5) * 2.0 * w, yy, 0.0008 + h), 2, 8, {"thick": 0.004, "rim": 0.0012, "rw": 0.0026, "g": 1.0})
		for yy: float in [-0.052, 0.045]:
			_ball(b, S * Vector3(0, yy, 0.002), 0.0034)
	Q.box(b, T * Transform3D(Basis(), Vector3(0, 0.165, 0.0208)), Vector3(0.0165, 0.29, 0.005), 0.0016)
	# the nut that holds the string, and its trigger
	b.paint(Color(0, 0, 0), Mat.P_STEEL)
	var from: int = b.v.size()
	Q.lathe(b, T * Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(0, -0.002, 0.017)), [[0.0, -0.0125], [0.013, -0.0125], [0.015, -0.01], [0.015, 0.01], [0.013, 0.0125], [0.0, 0.0125]], 14)
	Q.tube(b, [T * Vector3(0, -0.06, 0.017), T * Vector3(0, -0.085, 0.03), T * Vector3(0, -0.125, 0.034), T * Vector3(0, -0.15, 0.027)], 0.0042, 6)
	# a stirrup at the muzzle to draw it by
	Q.tube(b, K.spline([T * Vector3(-0.0195, 0.3, -0.004), T * Vector3(-0.036, 0.335, -0.004), T * Vector3(-0.034, 0.386, -0.004), T * Vector3(0.0, 0.405, -0.004), T * Vector3(0.034, 0.386, -0.004), T * Vector3(0.036, 0.335, -0.004), T * Vector3(0.0195, 0.3, -0.004)], 12), 0.0056, 5, 0.0, true, 1.0, T.basis.z)
	_plain(b, from)
	# ---- the bow: one bar of beaten brass over steel, thick in the middle, its tips turned forward again into small flames
	b.paint(Color(0, 0.35, 0), Mat.P_GOLD)
	var limbs := []
	var luv := []
	var luv2 := []
	for i in 19:
		var x := lerpf(-TIP_X - 0.012, TIP_X + 0.012, i / 18.0)
		var k := minf(absf(x) / TIP_X, 1.0)
		var hz := lerpf(0.027, 0.011, pow(k, 1.2))
		var th := lerpf(0.0185, 0.0095, k)
		var row := []
		var ur := []
		var u2 := []
		for j in 9:
			var a := TAU * (j % 8) / 8.0
			row.append(T * Vector3(x, _limb(x) + th * signf(sin(a)) * pow(absf(sin(a)), 0.7), hz * signf(cos(a)) * pow(absf(cos(a)), 0.7) + 0.001))
			ur.append(Vector2(0.0, (1.0 - k) * 0.06 + 0.001))
			u2.append(Vector2(0.034, 0.5))
		limbs.append(row)
		luv.append(ur)
		luv2.append(u2)
	b.group()
	Q.sheet(b, limbs, luv, luv2, [], (limbs[9][4] as Vector3) - (limbs[9][0] as Vector3))
	b.paint(Color(0, 0, 0), Mat.P_GOLD)
	for s: float in [-1.0, 1.0]:
		var tip := Vector3(s * TIP_X, _limb(TIP_X), 0.001)
		Q.tube(b, [T * (tip + Vector3(-s * 0.03, -0.006, 0)), T * (tip + Vector3(s * 0.006, 0.0, 0)), T * (tip + Vector3(s * 0.024, 0.018, 0)), T * (tip + Vector3(s * 0.02, 0.05, 0))], func(t: float) -> float: return 0.0175 * pow(maxf(1.0 - t, 0.0), 0.6) + 0.0015, 6)
	# (bound to the stock with cord, crossing over it)
	b.paint(Color(0, 0, 0), Mat.P_CORD)
	for k in 4:
		var s := 1.0 if k % 2 == 0 else -1.0
		var yy := BOW_Y + (k - 1.5) * 0.0055
		var path := []
		for i in 11:
			var a := TAU * (i % 10) / 10.0
			path.append(T * Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.5) * 0.0245, yy + s * 0.019 * cos(a), -0.0005 + signf(sin(a)) * pow(absf(sin(a)), 0.5) * 0.0255))
		Q.tube(b, path, 0.0042, 4, 0.0, false)
	# ---- the string, drawn back to the nut
	var tip_y := _limb(TIP_X)
	for s: float in [-1.0, 1.0]:
		Q.tube(b, [T * Vector3(s * TIP_X, tip_y + 0.002, 0.004), T * Vector3(s * 0.016, 0.006, 0.0262), T * Vector3(0.0, 0.003, 0.0272)], 0.0036, 4)
	# ---- the bolt in the groove, a spare one clipped along the stock's side
	_bolt(b, T * Transform3D(Basis(), Vector3(0, 0.012, 0.0335)), 0.352)
	var side := T * Transform3D(Basis(Vector3(0, 1, 0), PI * 0.5), Vector3(0.0315, 0.0, 0.0))
	_bolt(b, side * Transform3D(Basis(), Vector3(0.0, -0.06, 0.0005)), 0.26, false)
	b.paint(Color(0, 1, 0), Mat.P_GOLD)
	for yy: float in [0.065, 0.118]:
		Q.box(b, T * Transform3D(Basis(Vector3(0, 1, 0), PI * 0.5), Vector3(0.0305, yy, 0.0)), Vector3(0.036, 0.009, 0.0165), 0.002)
	return b.commit_rigid()


# A rounded-box ring across the stock at y.
static func _ring(T: Transform3D, y: float, w: float, z0: float, z1: float, n: int, e: float) -> Array:
	var out := []
	for j in n + 1:
		var a := TAU * (j % n) / n
		out.append(T * Vector3(signf(cos(a)) * pow(absf(cos(a)), e) * w, y, (z0 + z1) * 0.5 + signf(sin(a)) * pow(absf(sin(a)), e) * (z1 - z0) * 0.5))
	return out


static func _band(b, T: Transform3D, cols: Array, y0: float, y1: float, fat: float) -> void:
	var rows := []
	for q: Array in [[0.0, -0.0006], [0.0, 1.0], [0.5, 1.25], [1.0, 1.0], [1.0, -0.0006]]:
		var y := lerpf(y0, y1, q[0])
		var f := fat * float(q[1])
		rows.append(_ring(T, y, K.curve(cols[0], y) + f, K.curve(cols[1], y) - f, K.curve(cols[2], y) + f, 14, 0.5))
	b.group()
	Q.sheet(b, rows, [], [], [], (rows[2][7] as Vector3) - (rows[2][0] as Vector3))


static func _cap(b, ring: Array, out: Vector3) -> void:
	b.group()
	var base: int = b.v.size()
	for p: Vector3 in ring:
		b.add(p)
	for j in range(1, ring.size() - 2):
		b.tri(base, base + j, base + j + 1, out)


# A bolt along y from the origin: a pale shaft, two vanes, a steel socket and the point; `lit`: the point glows.
static func _bolt(b, T: Transform3D, len: float, lit := true) -> void:
	b.paint(Color(0, 0, 0), Mat.P_WOOD)
	var fat := 0.0105 if lit else 0.0047
	if lit:
		# (its front half is hot already, more the nearer its head)
		b.paint(Color(0, 0, 0), Mat.P_TIP)
		var rows := []
		var cs := []
		for i in 7:
			var row := []
			var cr := []
			for j in 8:
				var a := TAU * (j % 7) / 7.0
				row.append(T * Vector3(cos(a) * fat, len * i / 6.0, sin(a) * fat))
				cr.append(Color(lerpf(0.3, 0.84, smoothstep(0.1, 1.0, i / 6.0)), 0, 0))
			rows.append(row)
			cs.append(cr)
		b.group()
		Q.sheet(b, rows, [], [], cs, (rows[3][3] as Vector3) - (rows[3][0] as Vector3))
	else:
		Q.tube(b, [T * Vector3(0, 0, 0), T * Vector3(0, len * 0.5, 0), T * Vector3(0, len, 0)], fat, 7)
	b.paint(Color(0, 0, 0), Mat.P_SASH)
	for a: float in [0.5, PI - 0.5]:
		var dir := T.basis * Vector3(cos(a), 0, sin(a))
		var side := (T.basis * Vector3(-sin(a), 0, cos(a)))
		for s: float in [-1.0, 1.0]:
			b.group()
			var p0: Vector3 = T * Vector3(0, 0.008, 0) + side * 0.0005 * s
			var ids := []
			for q: Vector2 in ([Vector2(0.0, 0.0), Vector2(-0.012, 0.026), Vector2(0.03, 0.025), Vector2(0.1, 0.0)] if lit else [Vector2(0.0, 0.0), Vector2(0.006, 0.0145), Vector2(0.03, 0.0155), Vector2(0.066, 0.0)]):
				ids.append(b.add(p0 + T.basis.y * q.x + dir * (0.0035 + q.y), Vector2(q.x, q.y)))
			b.tri(ids[0], ids[1], ids[2], side * s)
			b.tri(ids[0], ids[2], ids[3], side * s)
	b.paint(Color(0, 0, 0), Mat.P_STEEL)
	var from: int = b.v.size()
	var along := Transform3D(T.basis * Basis(Vector3(1, 0, 0), -PI * 0.5), T.origin)
	Q.lathe(b, along, [[fat, len - 0.022], [fat + 0.0024, len - 0.018], [fat + 0.0024, len], [fat, len + 0.004]], 8)
	if not lit:
		Q.lathe(b, along, [[0.0052, len + 0.003], [0.0088, len + 0.01], [0.0, len + 0.046]], 4, true, PI * 0.25)
		_plain(b, from)
		return
	_plain(b, from)
	# (four-sided, white-hot at its point)
	b.group()
	for q: Array in [[[0.011, 0.003, 0.6], [0.026, 0.016, 0.76]], [[0.026, 0.016, 0.76], [0.015, 0.052, 0.92]], [[0.015, 0.052, 0.92], [0.0004, 0.092, 1.0]]]:
		var row := []
		var cs := []
		for k in 2:
			var r := []
			var cr := []
			for j in 9:
				var a := TAU * (j % 8) / 8.0
				var sq: float = float(q[k][0]) * (1.0 if j % 2 == 0 else 0.76)
				r.append(along * Vector3(cos(a) * sq, sin(a) * sq, len + float(q[k][1])))
				cr.append(Color(q[k][2], 0, 0))
			row.append(r)
			cs.append(cr)
		b.paint(Color(1, 0, 0), Mat.P_TIP)
		Q.sheet(b, row, [], [], cs, (row[0][4] as Vector3) - (row[0][0] as Vector3))


# Steel with no edge to be tempered from (tubes and turned pieces): the paint reads metres from an edge in UV / UV2.
static func _plain(b, from: int) -> void:
	for i in range(from, b.v.size()):
		b.uv[i] = Vector2(0.0, 0.5)
		b.uv2[i] = Vector2(0.5, 1.0)


static func _glow_mesh() -> ArrayMesh:
	var b = C.bag()
	C.glow(b, _bow_at() * Vector3(0, 0.012 + 0.352 + 0.045, 0.036), 0.19, 0.2, 1.0)
	C.glow(b, _bow_at() * Vector3(0, 0.27, 0.038), 0.12, 0.5, 0.6)
	return b.commit_rigid()
