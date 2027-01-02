# How fat the Cursed Djinn is (djinn_demon*.gd): his belly, chest and back as a surface round the shared men's figure, his
# thick arms, what moves with what, and the things all his pieces are hung with (skulls, spikes, chains, torn cloth).
#
# The fat is his own; the bones are everybody's. It stays within REACH of his middle all round, the radius of the shape a shot
# is checked against (bodies.gd BODY_RADIUS: 0.35 m, 0.448 in these units at the size a tall body is drawn), so nothing
# of his trunk can be hit by eye and missed by the game.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const Q = preload("res://scripts/tall/djinn_demon_look.gd")

const REACH := 0.448

# ================================================================ the trunk
# by height: half width, how far out in front, how far out behind (from the upright axis through x 0, z 0)
const WIDE := [[0.98, 0.315], [1.04, 0.358], [1.10, 0.386], [1.18, 0.408], [1.27, 0.415], [1.36, 0.407], [1.45, 0.386], [1.54, 0.356], [1.62, 0.326],
		[1.70, 0.290], [1.78, 0.256], [1.84, 0.222], [1.88, 0.190], [1.915, 0.159], [1.945, 0.136], [1.970, 0.123], [1.988, 0.112], [1.998, 0.085]]
const FRONT := [[0.98, 0.325], [1.04, 0.386], [1.10, 0.419], [1.18, 0.438], [1.27, 0.441], [1.36, 0.424], [1.45, 0.381], [1.54, 0.322], [1.62, 0.268],
		[1.70, 0.222], [1.78, 0.184], [1.84, 0.154], [1.88, 0.131], [1.915, 0.112], [1.945, 0.093], [1.970, 0.080], [1.988, 0.072], [1.998, 0.060]]
const BACK := [[0.98, 0.215], [1.04, 0.245], [1.10, 0.262], [1.18, 0.270], [1.27, 0.268], [1.36, 0.262], [1.45, 0.256], [1.54, 0.252], [1.62, 0.246],
		[1.70, 0.234], [1.78, 0.216], [1.84, 0.194], [1.88, 0.173], [1.915, 0.152], [1.945, 0.136], [1.970, 0.126], [1.988, 0.117], [1.998, 0.090]]
const TOP := 1.998
const EXPO := 2.25


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# How far out his skin is at height y, `th` round him from his front toward his left.
static func fat_r(y: float, th: float) -> float:
	var s := sin(th)
	var c := cos(th)
	var w := K.curve(WIDE, y)
	var d := K.curve(FRONT if c > 0.0 else BACK, y)
	var r := pow(pow(absf(s) / w, EXPO) + pow(absf(c) / d, EXPO), -1.0 / EXPO)
	var ax := absf(s * r)
	if c > 0.0:
		# a heavy soft chest lying on the belly, the crease under it, the navel
		var on := smoothstep(0.0, 0.3, c)
		r += on * 0.030 * g(y - 1.605, 0.055) * g(ax - 0.125, 0.07)
		r -= on * 0.017 * g(y - 1.515 - 0.35 * maxf(ax - 0.12, 0.0), 0.013) * smoothstep(0.01, 0.07, ax) * smoothstep(0.30, 0.2, ax)
		r -= 0.030 * g(ax, 0.015) * g(y - 1.235, 0.019)
		r -= 0.005 * g(ax, 0.012) * smoothstep(1.5, 1.4, y) * smoothstep(1.06, 1.2, y)
	else:
		# rolls across his back, the groove of his spine
		var on := smoothstep(0.1, 0.6, -c)
		r -= on * (0.015 * g(y - 1.50 - 0.1 * ax, 0.015) + 0.015 * g(y - 1.33 - 0.12 * ax, 0.016) + 0.012 * g(y - 1.655 - 0.1 * ax, 0.014))
		r -= on * 0.014 * g(ax, 0.028) * smoothstep(1.8, 1.7, y)
	# the roll over each hip
	r -= 0.012 * g(y - 1.475 + 0.06 * c, 0.014) * smoothstep(0.55, 0.9, absf(s))
	return r


static func fat(y: float, th: float, d := 0.0) -> Vector3:
	var r := fat_r(y, th)
	var p := Vector3(sin(th) * r, y, cos(th) * r)
	return p if d == 0.0 else p + fat_n(y, th) * d


static func fat_n(y: float, th: float) -> Vector3:
	var e := 0.006
	var a := fat(y, th + e) - fat(y, th - e)
	var u := fat(y + e, th) - fat(y - e, th)
	var n := u.cross(a).normalized()
	return n if n.dot(Vector3(sin(th), 0, cos(th))) > 0.0 else -n


# Where his belly stops by angle: hanging low in front, tucked into the belt behind.
static func bottom(th: float) -> float:
	var c := cos(th)
	return lerpf(1.125, 1.022, smoothstep(-0.5, 0.95, c))


# What the trunk's fat moves with: by height alone, in long soft blends, a little of the arms under the shoulders. (Never the
# legs: they would push his belly up.)
static func trunk_w(p: Vector3) -> Dictionary:
	var hips := smoothstep(1.46, 1.14, p.y)
	var chest := smoothstep(1.40, 1.68, p.y)
	var out := {"hips": hips * (1.0 - chest), "spine": maxf(1.0 - hips * (1.0 - chest) - chest, 0.0), "chest": chest}
	if p.y > 1.58:
		var k := minf(1.0, 0.203 / maxf(K.curve(WIDE, p.y), 0.01))
		var w := M.body_weights(Vector3(p.x * k, p.y, clampf(p.z, -0.115, 0.115)))
		var t := smoothstep(1.58, 1.72, p.y)
		var mix := {}
		for b: String in out:
			mix[b] = float(out[b]) * (1.0 - t)
		for b: String in w:
			mix[b] = float(mix.get(b, 0.0)) + float(w[b]) * t
		return M._top4(mix)
	return M._top4(out)


# ================================================================ the arms (the rest pose: straight out)
const ARM_TOP := [[0.10, 0.055], [0.2, 0.072], [0.28, 0.094], [0.36, 0.114], [0.45, 0.120], [0.54, 0.110], [0.63, 0.094], [0.70, 0.100], [0.80, 0.093], [0.9, 0.074], [0.985, 0.060]]
const ARM_LOW := [[0.10, 0.11], [0.2, 0.128], [0.3, 0.138], [0.4, 0.140], [0.5, 0.126], [0.6, 0.102], [0.7, 0.100], [0.8, 0.090], [0.9, 0.071], [0.985, 0.056]]
const ARM_DEEP := [[0.10, 0.11], [0.2, 0.128], [0.3, 0.134], [0.4, 0.134], [0.5, 0.124], [0.6, 0.107], [0.7, 0.110], [0.8, 0.101], [0.9, 0.082], [0.985, 0.067]]


static func arm_d(x: float, phi: float) -> float:
	var c := cos(phi)
	var v := K.curve(ARM_TOP if c > 0.0 else ARM_LOW, x)
	var w := K.curve(ARM_DEEP, x)
	var r := 1.0 / sqrt(pow(c / v, 2.0) + pow(sin(phi) / w, 2.0))
	# the folds at the elbow's crook and the wrist
	r -= 0.010 * g(x - 0.625, 0.012) * (0.45 + 0.55 * maxf(sin(phi), 0.0))
	r -= 0.007 * g(x - 0.945, 0.010)
	return r


static func arm(side: float, x: float, phi: float, d := 0.0) -> Vector3:
	var c := M.arm_center(side, x)
	var r := arm_d(x, phi) + d
	return c + Vector3(0, cos(phi) * r, sin(phi) * r)


# ================================================================ laying things on him

# How far p is outside him (below 0 inside): trunk and arms, roughly.
static func off(p: Vector3) -> float:
	return minf(_off_trunk(p), _off_arm(p))


static func _off_trunk(p: Vector3) -> float:
	var y := clampf(p.y, 0.98, TOP)
	var r := Vector2(p.x, p.z).length() - fat_r(y, atan2(p.x, p.z))
	return maxf(r * 0.92, p.y - TOP)


static func _off_arm(p: Vector3) -> float:
	var x := clampf(absf(p.x), 0.10, 0.985)
	var c := M.arm_center(signf(p.x) if p.x != 0.0 else 1.0, x)
	var v := Vector2(p.y - c.y, p.z - c.z)
	return maxf(v.length() - arm_d(x, atan2(v.y, v.x)), absf(p.x) - 0.985)


static func out_of(p: Vector3) -> Vector3:
	var e := 0.007
	var n := Vector3(off(p + Vector3(e, 0, 0)) - off(p - Vector3(e, 0, 0)), off(p + Vector3(0, e, 0)) - off(p - Vector3(0, e, 0)),
			off(p + Vector3(0, 0, e)) - off(p - Vector3(0, 0, e)))
	return n.normalized() if n.length_squared() > 1e-12 else Vector3(p.x, 0, p.z).normalized()


# The point `d` off his skin nearest to p, and the way out there.
static func lay(p: Vector3, d: float) -> Array:
	var n := Vector3.UP
	for i in 7:
		n = out_of(p)
		p -= n * (off(p) - d) * 0.85
	return [p, n]


# What a thing laid on him moves with: the trunk's rule or the arm's, whichever it lies on.
static func lie_w(p: Vector3) -> Dictionary:
	if p.y < 1.56:
		return trunk_w(p)
	var t := smoothstep(-0.03, 0.03, _off_trunk(p) - _off_arm(p))
	var a := trunk_w(p)
	if t <= 0.0:
		return a
	var b := M.body_weights(p)
	var mix := {}
	for k: String in a:
		mix[k] = float(a[k]) * (1.0 - t)
	for k: String in b:
		mix[k] = float(mix.get(k, 0.0)) + float(b[k]) * t
	return M._top4(mix)


# ================================================================ the belly's give: two blend shapes, "bob" (up) and "sway" (to his
# left), for every mesh that lies on it (djinn_demon.gd Heft moves them)
const GIVE := 0.030

static func soft(p: Vector3) -> float:
	var r := Vector2(p.x, p.z).length()
	if r < 0.05 or absf(p.x) > 0.44:
		return 0.0
	return smoothstep(-0.35, 0.75, p.z / r) * smoothstep(1.62, 1.34, p.y) * lerpf(0.55, 1.0, smoothstep(1.0, 1.16, p.y)) * smoothstep(0.10, 0.28, r)


static func with_give(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var shapes := []
	for s: Array in [["bob", Vector3(0, 1, 0)], ["sway", Vector3(1, 0, 0)]]:
		out.add_blend_shape(s[0])
		var d := PackedVector3Array()
		d.resize(v.size())
		for i in v.size():
			d[i] = v[i] + (s[1] as Vector3) * GIVE * soft(v[i])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = d
		a[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_NORMAL]
		shapes.append(a)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, shapes, {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# ================================================================ skulls
# One skull, looked at from all sides once and then copied: x across, y up, z the way it looks; 1 is its height.
# COLOR.r light in its hollows; UV its own x and y, UV2.x its z, UV2.y its number.
const EYE := Vector3(0.150, -0.005, 0.33)
static var _skulls := {}


static func _skull_sdf(p: Vector3) -> float:
	var q := Vector3(absf(p.x), p.y, p.z)
	var d := G.ell(q, Vector3(0, 0.16, -0.06), Vector3(0.355, 0.335, 0.42))
	d = G.un(d, G.ell(q, Vector3(0.0, 0.03, 0.10), Vector3(0.30, 0.20, 0.26)), 0.10)
	d = G.un(d, G.cap(q, Vector3(0.235, -0.115, 0.24), Vector3(0.31, -0.06, 0.02), 0.062, 0.045), 0.06)     # cheekbone
	d = G.un(d, G.ell(q, Vector3(0, -0.215, 0.19), Vector3(0.185, 0.16, 0.185)), 0.08)                        # the upper jaw
	d = G.un(d, G.cap(q, Vector3(0.0, -0.415, 0.235), Vector3(0.20, -0.33, 0.02), 0.085, 0.07), 0.05)          # the lower one
	d = G.un(d, G.cap(q, Vector3(0.05, 0.055, 0.345), Vector3(0.27, 0.135, 0.205), 0.055, 0.045), 0.05)       # a scowling brow
	# sockets, slanted down to the nose; the hole of the nose
	var e := q - EYE
	e = Vector3(e.x * 0.94 + e.y * 0.34, -e.x * 0.34 + e.y * 0.94, e.z)
	d = -G.un(-d, G.ell(e, Vector3(0, -0.01, 0.06), Vector3(0.108, 0.082, 0.17)), 0.035)
	d = -G.un(-d, G.ell(q, Vector3(0.022, -0.145, 0.42), Vector3(0.038, 0.072, 0.12)), 0.03)
	# under the cheekbone
	d = -G.un(-d, G.ell(q, Vector3(0.30, -0.25, 0.16), Vector3(0.11, 0.10, 0.20)), 0.07)
	return d


# [points, colors, faces, rows, columns]
static func _skull(lat: int, lon: int) -> Array:
	var key := lat * 100 + lon
	if _skulls.has(key):
		return _skulls[key]
	var pts := PackedVector3Array()
	var cols := PackedColorArray()
	for i in lat + 1:
		var v := float(i) / lat
		var el := lerpf(-PI * 0.5, PI * 0.5, lerpf(v, smoothstep(0.0, 1.0, v) * 0.3 + v * 0.7, 0.0))
		el += 0.22 * sin(v * TAU) * 0.5           # (more rows through the face)
		for j in lon:
			var u := float(j) / lon * 2.0 - 1.0
			var az := PI * signf(u) * pow(absf(u), 1.45)
			var dir := Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))
			var t := 0.75
			for k in 26:
				var d := _skull_sdf(Vector3(0, -0.02, 0.0) + dir * t)
				t -= d * 0.75
				if absf(d) < 0.0015:
					break
			t = clampf(t, 0.08, 0.75)
			var p := Vector3(0, -0.02, 0.0) + dir * t
			pts.append(p)
			# how deep it lies under its neighbours' level: what is a hollow
			var deep := 0.0
			for o: Vector3 in [Vector3(0.09, 0, 0), Vector3(-0.09, 0, 0), Vector3(0, 0.09, 0), Vector3(0, -0.09, 0)]:
				deep += clampf(-_skull_sdf(p + dir * 0.06 + o) / 0.06, 0.0, 1.0) * 0.25
			cols.append(Color(1.0 - 0.75 * deep, 0, 0))
	_skulls[key] = [pts, cols, lat, lon]
	return _skulls[key]


# A skull at c, looking along n, `up` its top; h its height; fine 0 small, 1 the big ones. Moves as one thing with `w`.
static func skull(b, c: Vector3, n: Vector3, up: Vector3, h: float, seed: float, w: Dictionary, fine := 0, whole := false) -> void:
	var s: Array = _skull([9, 16, 20][fine], [13, 22, 28][fine])
	n = n.normalized()
	up = (up - n * up.dot(n)).normalized()
	var x := up.cross(n)
	b.use(func(_p: Vector3) -> Dictionary: return w)
	b.group()
	b.paint(Color.WHITE, Q.BONE)
	var base: int = b.v.size()
	var pts: PackedVector3Array = s[0]
	var lat: int = s[2]
	var lon: int = s[3]
	for i in pts.size():
		var p := pts[i]
		b.cur_col = s[1][i]
		b.add(c + (x * p.x + up * p.y + n * p.z) * h, Vector2(p.x, p.y), Vector2(p.z, seed))
	var mid := c + n * h * 0.0 - up * h * 0.02
	for i in lat:
		for j in lon:
			var j2 := (j + 1) % lon
			var q := [base + i * lon + j, base + i * lon + j2, base + (i + 1) * lon + j2, base + (i + 1) * lon + j]
			# (its back lies on him: never seen)
			if not whole and pts[i * lon + j].z + pts[(i + 1) * lon + j2].z < -0.44:
				continue
			var o: Vector3 = (b.v[q[0]] + b.v[q[1]] + b.v[q[2]] + b.v[q[3]]) * 0.25 - mid
			if i > 0:
				b.tri(q[0], q[1], q[2], o)
			if i < lat - 1:
				b.tri(q[0], q[2], q[3], o)
			elif i == lat - 1:
				b.tri(q[0], q[1], q[3], o)


# ================================================================ spikes, chains, cloth

# A spike standing on p along n, l long, r thick at its foot, a collar round it; `bend` leans its tip.
static func spike(b, p: Vector3, n: Vector3, l: float, r: float, part := Q.IRON, bend := Vector3.ZERO, sides := 5) -> void:
	n = n.normalized()
	var s := n.cross(Vector3(0.31, 0.72, 0.63)).normalized()
	var u := n.cross(s)
	b.group()
	b.paint(Color(0.55, 0, 0), part)
	var rings := []
	for q: Array in [[-0.10, 1.15], [0.12, 1.0], [0.55, 0.45], [1.0, 0.02]]:
		var t: float = q[0]
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append(p + n * l * t + bend * l * maxf(t, 0.0) * maxf(t, 0.0) + (s * cos(a) + u * sin(a)) * r * float(q[1]))
		rings.append(ring)
	var base: int = b.v.size()
	b.tube(rings, false)
	for i in range(base, b.v.size()):
		b.col[i].r = lerpf(0.5, 1.15, float((i - base) / sides) / 3.0)


# A chain along a path (model space), moving with what it lies on.
static func chain(b, path: Array, link := 0.060, r := 0.0078, rule := Callable()) -> void:
	b.use(rule if rule.is_valid() else lie_w)
	b.paint(Color(0.95, 0, 0), Q.IRON)
	G.chain(b, path, link, r)


# A piece of torn cloth: at(s, t) -> the point (s across -1..1, t down 0..1). `wide`, `long` in metres (the shader tears its end and, when
# `wide` is over 0, its sides).
static func cloth(b, at: Callable, ns: int, nt: int, wide: float, long: float, part: float, seed: float, out: Callable, shade := Callable(), sides := true) -> void:
	b.group()
	b.paint(Color(1, seed, 0), part)
	var rows := []
	var uvs := []
	var uv2s := []
	var cols := []
	for i in nt + 1:
		var row := []
		var u := []
		var u2 := []
		var cc := []
		for j in ns + 1:
			var s := float(j) / ns * 2.0 - 1.0
			var t := float(i) / nt
			row.append(at.call(s, t))
			u.append(Vector2((s * 0.5 + 0.5) * wide, t))
			u2.append(Vector2(wide if sides else 0.0, long))
			cc.append(Color(float(shade.call(s, t)) if shade.is_valid() else 1.0, seed, 0))
		rows.append(row)
		uvs.append(u)
		uv2s.append(u2)
		cols.append(cc)
	G.grid_c(b, rows, cols, out, false, uvs, uv2s)


static func rise(p: Vector3) -> Vector3:
	return Vector3(p.x, 0.0, p.z)
