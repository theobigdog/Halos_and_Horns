# The gear on the cadet's flight suit (cadet_suit.gd): what makes it an instrument. A synthesizer's panel worn on the chest,
# following its curve, between two walnut cheeks: a wave on a small screen, knobs, sliders, a running row of 16 step lights
# and six jacks with glowing patch cables; a shallow second module on his back; the neck's locking ring; the wrist rings.
# A "board" is a flat (or curved) front that parts stand on: board(u, y) -> Transform3D: u across it as you look at it, y up
# it, its basis x across, y up, z out. Everything is skinned by where it lies (trunk_w), so it moves with the cloth under it.
# The layout's tables (KNOBS, SLIDERS, ...) also go into the shader, which prints the scales, slots and lights round them.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const TK = preload("res://scripts/tall/theo_demon_kit.gd")

# Part ids (CUSTOM0.w)
const P_CLOTH := 1.0       # COLOR.r how high its fold stands; COLOR.a: 1 the torso, 0.6 an arm, 0.3 a leg, 0.1 a pad (UV in metres)
const P_RUBBER := 2.0      # COLOR.r 0 in a groove .. 1 on a rib; COLOR.g 1 the sole (UV.x metres round it)
const P_METAL := 3.0       # COLOR.r its light
const P_PLATE := 4.0       # UV the board's u and y; UV2.x which board (0 chest, 1 back, 2 thigh)
const P_WOOD := 5.0        # UV.x along the grain, UV.y across it (metres)
const P_KNOB := 6.0        # UV2 across its top in radii, the pointer along +y; UV.y 0 foot .. 1 top; COLOR.r 1 ivory, 0.5 metal
const P_LED := 7.0         # UV -1..1; UV2.x its number, UV2.y 0 the running steps, 1 a slow lamp; COLOR.r its light (0, 0.5, 1)
const P_SCREEN := 8.0      # UV -1..1
const P_CABLE := 9.0       # UV.x round, UV2.x metres along; COLOR.r its light, COLOR.g 1 the worn one
const P_GLOVE := 10.0      # COLOR.r 1 a padded piece, 0 the glove
const P_BOOT := 11.0       # COLOR.r 1 the shell, 0.5 a strap, 0 the collar

# ---------------------------------------------------------------- the chest panel's layout (metres of the model)
const PR := 0.36                                        # the radius it bends round him with
const PL_W := 0.128                                     # half its width, between the cheeks
const PL := Vector2(1.482, 1.768)                       # its foot and its top
const PL_T := 0.011                                     # its thickness
# [board, u, y, radius, pointer's angle, kind]
const KNOBS := [
	[0, 0.036, 1.722, 0.0205, -0.9, 0.5], [0, 0.092, 1.722, 0.0205, 0.7, 0.5],
	[0, -0.1, 1.659, 0.0142, 0.4, 1.0], [0, -0.05, 1.659, 0.0142, -1.5, 1.0], [0, 0.0, 1.659, 0.0142, 1.1, 1.0], [0, 0.05, 1.659, 0.0142, -0.3, 1.0],
	[0, 0.1, 1.659, 0.0142, 1.9, 1.0],
	[0, -0.1, 1.609, 0.0142, -0.7, 1.0], [0, -0.05, 1.609, 0.0142, 0.9, 1.0], [0, 0.0, 1.609, 0.0142, -2.0, 1.0],
	[1, -0.032, 1.74, 0.016, 0.6, 1.0], [1, 0.032, 1.74, 0.016, -1.1, 1.0],
	[2, -0.0135, 0.016, 0.0105, 0.8, 1.0], [2, 0.0135, 0.016, 0.0105, -0.6, 1.0],
]
# [board, u, foot, top, where its cap stands 0..1]
const SLIDERS := [[0, 0.036, 1.588, 1.632, 0.7], [0, 0.06, 1.588, 1.632, 0.35], [0, 0.084, 1.588, 1.632, 0.85], [0, 0.108, 1.588, 1.632, 0.5]]
const JACK_Y := 1.512
const JACKS := [-0.1, -0.06, -0.02, 0.02, 0.06, 0.1]
const STEP_Y := 1.557
const STEP_P := 0.0155                                  # from one step light to the next
const SCREEN := [-0.064, 1.722, 0.055, 0.0275]          # its middle, half its width and height

static var _cache := {}


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _sq(v: float, e: float) -> float:
	return signf(v) * pow(absf(v), e)


# The trunk's share of the body's skinning: gear never follows an arm, a thigh or the head.
static func trunk_w(p: Vector3) -> Dictionary:
	var w := M.body_weights(p)
	var o := {"hips": 0.0, "spine": 0.0, "chest": 0.0}
	for k: String in w:
		if o.has(k):
			o[k] += w[k]
		else:
			o["hips" if k.begins_with("upperleg") else "chest"] += w[k]
	return o


# Drops the triangles that have come out as nothing (two corners in one place: the middles of caps built as grids).
static func tidy(b) -> void:
	var keep := PackedInt32Array()
	for t in range(0, b.idx.size(), 3):
		var i: int = b.idx[t]
		var j: int = b.idx[t + 1]
		var k: int = b.idx[t + 2]
		if b.v[i].distance_squared_to(b.v[j]) > 1e-12 and b.v[j].distance_squared_to(b.v[k]) > 1e-12 and b.v[k].distance_squared_to(b.v[i]) > 1e-12:
			keep.append_array([i, j, k])
	b.idx = keep


# Rings joined into a tube like the bag's own, but every face wound the same way round the sheet: a rim that turns back in,
# or a flat step, faces the way it lies (the bag goes by the rings' middles, which says nothing there).
static func turned(b, rings: Array, seam := false, uv2s := []) -> void:
	var base: int = b.v.size()
	var from: int = b.idx.size()
	b.tube(rings, false, uv2s, seam)
	var n: int = rings[0].size()
	var copies: int = base + rings.size() * n
	var vote := 0.0
	var quads := []
	for i in rings.size() - 1:
		var mid := Vector3.ZERO
		for j in n:
			mid += (rings[i][j] + rings[i + 1][j]) / (2.0 * n)
		for j in n:
			var q := [base + i * n + j, base + i * n + (j + 1) % n, base + (i + 1) * n + (j + 1) % n, base + (i + 1) * n + j]
			if seam and j == n - 1:
				q[1] = copies + i
				q[2] = copies + i + 1
			var m: Vector3 = (b.v[q[0]] + b.v[q[1]] + b.v[q[2]] + b.v[q[3]]) * 0.25
			vote += (b.v[q[2]] - b.v[q[0]]).cross(b.v[q[3]] - b.v[q[1]]).dot(m - mid)
			quads.append(q)
	b.idx.resize(from)
	for q: Array in quads:
		b.idx.append_array([q[0], q[2], q[1], q[0], q[3], q[2]] if vote > 0.0 else [q[0], q[1], q[2], q[0], q[2], q[3]])


# A solid of revolution: prof = [[along, radius]...] from `c` along `axis`; it may step and turn in.
static func lathe(b, c: Vector3, axis: Vector3, prof: Array, segs := 12) -> void:
	var ax := axis.normalized()
	var u := ax.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var w := u.cross(ax)
	var rings := []
	for q: Array in prof:
		var ring := []
		for j in segs:
			var a := TAU * j / segs
			ring.append(c + ax * float(q[0]) + (u * cos(a) + w * sin(a)) * float(q[1]))
		rings.append(ring)
	b.group()
	turned(b, rings)


# A padded plate (TK.plate), every face turned away from a point 5 cm under its middle: one that wraps round a limb has rims
# that look backward, and those must face out as well.
static func plate(b, at: Callable, ns: int, nt: int, d0: float, d1: float, roll := 0.12, tint := Color.WHITE) -> void:
	var from: int = b.idx.size()
	TK.plate(b, at, ns, nt, d0, d1, roll, tint)
	var mid: Vector3 = at.call(0.5, 0.5, d1)
	var up: Vector3 = ((at.call(0.5, 0.5, d1 + 0.05) as Vector3) - mid).normalized()
	var lie: Vector3 = ((at.call(0.5, 1.0, d1) as Vector3) - (at.call(0.5, 0.0, d1) as Vector3)).normalized()
	for t in range(from, b.idx.size(), 3):
		var p: Vector3 = b.v[b.idx[t]]
		var q: Vector3 = b.v[b.idx[t + 1]]
		var s: Vector3 = b.v[b.idx[t + 2]]
		var o := (p + q + s) / 3.0 - (mid - up * 0.05)
		o -= lie * o.dot(lie) * 0.7
		if (q - p).cross(s - p).dot(o) > 0.0:
			var k: int = b.idx[t + 1]
			b.idx[t + 1] = b.idx[t + 2]
			b.idx[t + 2] = k


# ================================================================ the boards

# How far forward the chest panel's back lies at height y: just clear of the cloth over its whole width, in one easy bow.
static func _bow(tm: TriangleMesh) -> Array:
	if _cache.has("bow"):
		return _cache["bow"]
	var ys := []
	var need := []
	for i in 25:
		var y := lerpf(PL.x - 0.014, PL.y + 0.014, i / 24.0)
		var z := -1.0
		for j in 13:
			var a := lerpf(-0.148, 0.148, j / 12.0) / PR
			var hit := tm.intersect_ray(Vector3(PR * sin(a), y, 1.0), Vector3(0, 0, -1))
			if not hit.is_empty():
				z = maxf(z, (hit["position"] as Vector3).z + PR * (1.0 - cos(a)))
		ys.append(y)
		need.append(z + 0.002)
	# (straight over the hollows, then softened)
	var hull := need.duplicate()
	for i in 25:
		for a in i:
			for c in range(i + 1, 25):
				hull[i] = maxf(hull[i], lerpf(need[a], need[c], float(i - a) / (c - a)))
	var out := []
	for i in 25:
		var s := 0.0
		var w := 0.0
		for k in range(-4, 5):
			var q := 5.0 - absf(k)
			s += float(hull[clampi(i + k, 0, 24)]) * q
			w += q
		out.append([ys[i], maxf(s / w, hull[i] - 0.001)])
	_cache["bow"] = out
	return out


static func chest_board(tm: TriangleMesh) -> Callable:
	var bow := _bow(tm)
	return func(u: float, y: float) -> Transform3D:
		var a := u / PR
		var z := K.curve(bow, y)
		var slope := (K.curve(bow, y + 0.006) - K.curve(bow, y - 0.006)) / 0.012
		var n := Vector3(sin(a), -slope, cos(a)).normalized()
		var x := Vector3(cos(a), 0, -sin(a))
		x = (x - n * x.dot(n)).normalized()
		return Transform3D(Basis(x, n.cross(x), n), Vector3(PR * sin(a), y, z - PR * (1.0 - cos(a))) + n * PL_T)


const MOD_W := 0.0675
const MOD_Y := Vector2(1.468, 1.788)
const MOD_Z := [[1.46, -0.187], [1.56, -0.1935], [1.66, -0.196], [1.74, -0.195], [1.8, -0.19]]


static func back_board(u: float, y: float) -> Transform3D:
	var z := K.curve(MOD_Z, y)
	var slope := (K.curve(MOD_Z, y + 0.006) - K.curve(MOD_Z, y - 0.006)) / 0.012
	var n := Vector3(0, slope, -1).normalized()
	return Transform3D(Basis(Vector3(-1, 0, 0), n.cross(Vector3(-1, 0, 0)), n), Vector3(-u, y, z))


# ================================================================ what stands on a board

static func knob(b, t: Transform3D, r: float, turn: float, kind: float) -> void:
	var h := r * 0.95
	var rows := []
	var uvs := []
	var uv2s := []
	var n := 12 if r > 0.018 else 9
	for e: Array in [[1.06, -0.05], [1.06, 0.2], [0.9, 0.32], [0.84, 0.88], [0.72, 1.0], [0.0, 1.0]]:
		var row := []
		var uv := []
		var uv2 := []
		for j in n:
			var a := TAU * j / n
			var q := Vector2(sin(a), cos(a)) * float(e[0])
			row.append(t * Vector3(q.x * r, q.y * r, float(e[1]) * h))
			uv.append(Vector2(float(j) / n, maxf(float(e[1]), 0.0)))
			uv2.append(q.rotated(turn))
		rows.append(row)
		uvs.append(uv)
		uv2s.append(uv2)
	b.paint(Color(kind, 1, 1, 1), P_KNOB)
	b.group()
	b.grid(rows.slice(0, 5), func(p: Vector3) -> Vector3: return p - t.origin, true, uvs.slice(0, 5), uv2s.slice(0, 5))
	b.group()
	b.grid(rows.slice(4), func(_p: Vector3) -> Vector3: return t.basis.z, true, uvs.slice(4), uv2s.slice(4))


# A small lens: a low rounded pad, half sizes hx, hy, standing h out.
static func lens(b, t: Transform3D, hx: float, hy: float, h: float, num: float, kind: float, light := 0.0, n := 8) -> void:
	var rows := []
	var uvs := []
	var uv2s := []
	for e: Array in [[1.0, -0.2], [0.86, 0.85], [0.0, 1.0]]:
		var row := []
		var uv := []
		var uv2 := []
		for j in n:
			var a := TAU * (j + 0.5) / n
			var q := Vector2(_sq(cos(a), 0.55), _sq(sin(a), 0.55)) * float(e[0])
			row.append(t * Vector3(q.x * hx, q.y * hy, h * float(e[1])))
			uv.append(q)
			uv2.append(Vector2(num, kind))
		rows.append(row)
		uvs.append(uv)
		uv2s.append(uv2)
	b.group()
	b.paint(Color(light, 1, 1, 1), P_LED)
	b.grid(rows, func(p: Vector3) -> Vector3: return (p - t.origin) + t.basis.z * 0.002, true, uvs, uv2s)


# A nut and a plug standing in it, its sleeve in the cable's color; the cable starts at jack_end().
static func jack(b, t: Transform3D, light: float) -> void:
	var o := t.origin
	var n := t.basis.z
	b.paint(Color(0.9, 1, 1, 1), P_METAL)
	lathe(b, o, n, [[-0.001, 0.0118], [0.0038, 0.0118], [0.0052, 0.0096], [0.0052, 0.005]], 8)
	plug(b, o, n)
	b.paint(Color(light, 0, 1, 1), P_CABLE)
	lathe(b, o, n, [[0.0105, 0.008], [0.0108, 0.0099], [0.0142, 0.0099], [0.0145, 0.008]], 8)


# A plug's dark body, standing in its socket at o along n; the cable comes out of its end.
static func plug(b, o: Vector3, n: Vector3) -> void:
	b.paint(Color(0.8, 0, 1, 1), P_RUBBER)
	lathe(b, o, n, [[0.003, 0.0088], [0.0185, 0.0088], [0.0215, 0.0077], [0.028, 0.0072], [0.028, 0.004]], 7)


static func jack_end(t: Transform3D) -> Array:
	return [t * Vector3(0, 0, 0.024), t * Vector3(0, 0, 0.034)]


# A cable through the points (it runs on their curve), round, UV2.x metres along it.
static func cable(b, pts: Array, light: float, worn := 0.0, r := 0.0066, sides := 6) -> void:
	var len := 0.0
	for i in pts.size() - 1:
		len += (pts[i] as Vector3).distance_to(pts[i + 1])
	var n := maxi(int(len / 0.0155), 8)
	var path := TK.along(K.spline(pts, n * 3), n)
	# (no kinks: a cable is stiff)
	for step in 3:
		var was := path.duplicate()
		for i in range(2, n - 1):
			path[i] = (was[i - 1] as Vector3) * 0.27 + (was[i] as Vector3) * 0.46 + (was[i + 1] as Vector3) * 0.27
	var fr := K.frames(path, Vector3(0.3, 0.2, 0.93))
	var rings := []
	var uv2s := []
	var run := 0.0
	for i in path.size():
		if i > 0:
			run += (path[i] as Vector3).distance_to(path[i - 1])
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * r)
		rings.append(ring)
		uv2s.append(Vector2(run, len))
	b.group()
	b.paint(Color(light, worn, 1, 1), P_CABLE)
	b.tube(rings, false, uv2s, true)


# A slab along y with rounded edges (a walnut cheek): c(y) -> Transform3D of its middle, half thickness hw, from d0 to d1
# out of the board.
static func cheek(b, at: Callable, y0: float, y1: float, hw: float, d0: float, d1: float) -> void:
	var rings := []
	var uvs := []
	var ends := [[0.0, 0.55], [0.0035, 0.86], [0.009, 1.0]]
	var ys := []
	for e: Array in ends:
		ys.append([y0 + float(e[0]), e[1]])
	for i in range(1, 3):
		ys.append([lerpf(y0, y1, i / 3.0), 1.0])
	for i in range(2, -1, -1):
		ys.append([y1 - float(ends[i][0]), ends[i][1]])
	for e: Array in ys:
		var t: Transform3D = at.call(e[0])
		var ring := []
		for j in 8:
			var a := TAU * (j + 0.5) / 8.0
			var q := Vector2(_sq(cos(a), 0.45), _sq(sin(a), 0.45))
			ring.append(t * Vector3(q.x * hw * float(e[1]), 0.0, lerpf(d0, lerpf(d0, d1, lerpf(0.75, 1.0, e[1])), q.y * 0.5 + 0.5)))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_WOOD)
	var base: int = b.v.size()
	b.tube(rings, true)
	for i in rings.size():
		for j in 8:
			b.uv[base + i * 8 + j] = Vector2(ys[i][0], j * 0.008)


# ================================================================ the chest panel

static func panel(b, tm: TriangleMesh, bent: bool) -> void:
	var board := chest_board(tm)
	var at := board
	if bent:
		# (a knock has lifted its upper corner)
		at = func(u: float, y: float) -> Transform3D:
			var t: Transform3D = board.call(u, y)
			var k := maxf((-u - 0.075) / 0.053, 0.0) * smoothstep(1.735, 1.768, y)
			t.origin += t.basis.z * 0.011 * k * k
			return t
	b.use(trunk_w)
	# the faceplate: its top and foot turned back to the cloth
	var rows := []
	var uvs := []
	var ys := [[PL.x, -0.022], [PL.x, -0.0025], [PL.x + 0.0025, 0.0]]
	for i in range(1, 8):
		ys.append([lerpf(PL.x, PL.y, i / 8.0), 0.0])
	ys.append_array([[PL.y - 0.0025, 0.0], [PL.y, -0.0025], [PL.y, -0.022]])
	for e: Array in ys:
		var row := []
		var uv := []
		for j in 11:
			var u := lerpf(-PL_W, PL_W, j / 10.0)
			row.append((at.call(u, e[0]) as Transform3D) * Vector3(0, 0, e[1]))
			uv.append(Vector2(u, e[0]))
		rows.append(row)
		uvs.append(uv)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_PLATE)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x * 1.5, (p.y - 1.625) * (4.0 if absf(p.y - 1.625) > 0.1425 else 0.05), 0.15), false, uvs)
	for side: float in [-1.0, 1.0]:
		cheek(b, func(y: float) -> Transform3D: return board.call(side * (PL_W + 0.009), y), PL.x - 0.012, PL.y + 0.012, 0.0102, -0.03, 0.0085)
	# the screen: a glass a little domed in a dark frame
	var gl := []
	var guv := []
	for i in 4:
		var row := []
		var uv := []
		for j in 7:
			var q := Vector2(j / 3.0 - 1.0, i / 1.5 - 1.0)
			row.append((at.call(SCREEN[0] + q.x * SCREEN[2], SCREEN[1] + q.y * SCREEN[3]) as Transform3D) * Vector3(0, 0, 0.0012 + 0.002 * (1.0 - q.x * q.x) * (1.0 - q.y * q.y)))
			uv.append(q)
		gl.append(row)
		guv.append(uv)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SCREEN)
	b.grid(gl, func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1), false, guv)
	var fr := []
	for i in 21:
		var a := TAU * (i % 20) / 20.0
		var q := Vector2(_sq(cos(a), 0.3) * (SCREEN[2] + 0.0028), _sq(sin(a), 0.3) * (SCREEN[3] + 0.0028))
		var t: Transform3D = at.call(SCREEN[0] + q.x, SCREEN[1] + q.y)
		var out := Vector3(cos(a) * 0.6, sin(a), 0).normalized()
		var ring := []
		for e: Vector2 in [Vector2(-0.0042, -0.001), Vector2(-0.0032, 0.0042), Vector2(0.0018, 0.005), Vector2(0.0042, -0.001)]:
			ring.append(t * (out * e.x + Vector3(0, 0, e.y)))
		fr.append(ring)
	b.group()
	b.paint(Color(0.35, 0, 1, 1), P_RUBBER)
	b.tube(fr, false)
	for e: Array in KNOBS:
		if e[0] == 0:
			knob(b, at.call(e[1], e[2]), e[3], e[4], e[5])
	for e: Array in SLIDERS:
		_slider(b, at.call(e[1], lerpf(float(e[2]) + 0.005, float(e[3]) - 0.005, e[4])))
	for i in 16:
		lens(b, at.call((i - 7.5) * STEP_P, STEP_Y), 0.0058, 0.0088, 0.0042, i, 0.0, 0.5 if i % 4 == 0 else 0.0)
	for i in 6:
		jack(b, at.call(JACKS[i], JACK_Y), CABLE_OF[i] * 0.5)


static func _slider(b, t: Transform3D) -> void:
	var rows := []
	for e: Array in [[1.0, -0.001], [1.0, 0.0085], [0.72, 0.0105], [0.0, 0.0102]]:
		var row := []
		for j in 8:
			var a := TAU * (j + 0.5) / 8.0
			row.append(t * Vector3(_sq(cos(a), 0.5) * 0.0084 * float(e[0]), _sq(sin(a), 0.5) * 0.0048 * float(e[0]), e[1]))
		rows.append(row)
	b.group()
	b.paint(Color(0.0, 1, 1, 1), P_KNOB)
	b.grid(rows, func(p: Vector3) -> Vector3: return (p - t.origin) + t.basis.z * 0.002, true)


# ================================================================ the cables

const CABLE_OF := [1, 0, 2, 0, 2, 2]        # the light each jack's cable carries (cadet_look.gd CABLES)


# The cloth's surface out of him the way p lies from the trunk's axis, `d` off it.
static func _on(tm: TriangleMesh, p: Vector3, d: float) -> Vector3:
	var c := Vector3(clampf(p.x, -0.09, 0.09), p.y, clampf(p.z, -0.02, 0.02))
	if p.y > 1.78:
		c.y = 1.76
	var w := (p - c).normalized()
	var hit := tm.intersect_ray(c + w * 0.5, -w)
	return p if hit.is_empty() else (hit["position"] as Vector3) + w * d


static func cables(b, tm: TriangleMesh, worn: bool) -> void:
	var at := chest_board(tm)
	b.use(trunk_w)
	var end := func(i: int) -> Array: return jack_end(at.call(JACKS[i], JACK_Y))
	# two short ones from jack to jack, hanging in front of his belly, one a little outside the other
	for e: Array in [[1, 3, 0.055, 0.0, 0.0], [2, 4, 0.079, 0.0095, 1.0]]:
		var a: Array = end.call(e[0])
		var c: Array = end.call(e[1])
		var out := []
		out.append_array(a)
		var m: Vector3 = ((a[1] as Vector3) + c[1]) * 0.5
		for q: Array in [[-0.94, 0.42], [-0.62, 0.86], [0.0, 1.06], [0.62, 0.86], [0.94, 0.42]]:
			var p := m + Vector3(float(q[0]) * 0.041, -float(e[2]) * float(q[1]), 0.006 - 0.016 * float(q[1]) + float(e[3]))
			var on := _on(tm, p, 0.0095)
			p.z = maxf(p.z, on.z + float(e[3]))
			out.append(p)
		out.append(c[1])
		out.append(c[0])
		cable(b, out, float(CABLE_OF[e[0]]) * 0.5)
	# out of the lowest jack on his right, round his ribs under the arm into the module's side
	var a0: Array = end.call(0)
	var rib := [a0[0], a0[1]]
	rib.append((a0[1] as Vector3) + Vector3(-0.014, -0.021, 0.0))
	for q: Vector3 in [Vector3(-0.142, 1.452, 0.13), Vector3(-0.19, 1.446, 0.07), Vector3(-0.215, 1.452, 0.0), Vector3(-0.19, 1.468, -0.075), Vector3(-0.14, 1.488, -0.13)]:
		rib.append(_on(tm, q, 0.0085))
	rib.append(Vector3(-0.107, 1.504, -0.157))
	rib.append(Vector3(-0.078, 1.51, -0.158))
	cable(b, rib, 0.5, 1.0 if worn else 0.0)
	# out of the lowest jack on his left, down into a small junction box over his hip (the trousers' own cable goes on from there)
	var a5: Array = end.call(5)
	var hip := hip_box(tm)
	var down := [a5[0], a5[1], (a5[1] as Vector3) + Vector3(0.011, -0.013, 0.002), hip * Vector3(-0.026, 0.083, 0.034), hip * Vector3(-0.006, 0.077, 0.018), hip * Vector3(0, 0.055, 0.007),
			hip * Vector3(0, 0.036, 0.006)]
	cable(b, down, 1.0)
	plug(b, hip * Vector3(0, 0.0135, 0.006), hip.basis.y)
	b.paint(Color(0.75, 1, 1, 1), P_METAL)
	block(b, hip, Vector3(0.0215, 0.0155, 0.0145), 0.55)
	lens(b, hip * Transform3D(Basis(), Vector3(0, 0, 0.0145)), 0.0085, 0.0045, 0.0028, 2, 1.0, 1.0)
	# out of the panel's top on his left, over the shoulder beside the neck ring, down into the module's top
	var top: Transform3D = at.call(0.094, PL.y)
	var up := Vector3(top.basis.y)
	var o := top * Vector3(0, 0, -0.007)
	b.paint(Color(0.55, 0, 1, 1), P_RUBBER)
	lathe(b, o, up, [[-0.004, 0.0105], [0.0035, 0.0105], [0.0045, 0.008]], 8)
	plug(b, o, up)
	var over := [o + up * 0.024, o + up * 0.036]
	for q: Vector3 in [Vector3(0.121, 1.85, 0.115), Vector3(0.151, 1.89, 0.07), Vector3(0.163, 1.91, 0.012), Vector3(0.151, 1.895, -0.055), Vector3(0.112, 1.86, -0.125)]:
		over.append(_on(tm, q, 0.0085))
	over.append(Vector3(0.066, 1.846, -0.162))
	over.append(Vector3(0.037, 1.83, -0.166))
	over.append(Vector3(0.034, 1.806, -0.166))
	cable(b, over, 0.0)
	plug(b, Vector3(0.034, 1.784, -0.166), Vector3.UP)


# The junction box over his left hip, on the jacket just above the belt.
static func hip_box(tm: TriangleMesh) -> Transform3D:
	var p := _on(tm, Vector3(0.168, 1.412, 0.075), 0.0)
	var n := Vector3(0.62, 0.0, 0.785)
	var x := Vector3.UP.cross(n).normalized()
	return Transform3D(Basis(x, n.cross(x), n), p)


# ================================================================ the module on his back

static func module(b) -> void:
	b.use(trunk_w)
	var rings := []
	var uvs := []
	for e: Array in [[MOD_Y.x, 0.93], [MOD_Y.x + 0.003, 0.98], [MOD_Y.x + 0.009, 1.0], [1.54, 1.0], [1.61, 1.0], [1.68, 1.0], [1.735, 1.0], [MOD_Y.y - 0.009, 1.0],
			[MOD_Y.y - 0.003, 0.98], [MOD_Y.y, 0.93]]:
		var y: float = e[0]
		var k: float = e[1]
		var zf := lerpf(-0.13, K.curve(MOD_Z, y), k)
		var w := MOD_W * lerpf(0.75, 1.0, k)
		var ring := []
		var uv := []
		for q: Vector3 in [Vector3(-1, -0.095, 0), Vector3(-1, zf, 1), Vector3(-0.5, zf, 0), Vector3(0, zf, 0), Vector3(0.5, zf, 0), Vector3(1, zf, 1), Vector3(1, -0.095, 0)]:
			ring.append(Vector3(q.x * w, y, q.y + 0.003 * q.z))
			uv.append(Vector2(-q.x * w, y))
		rings.append(ring)
		uvs.append(uv)
	var base: int = b.v.size()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_PLATE)
	b.tube(rings, true)
	for i in rings.size():
		for j in 7:
			b.uv[base + i * 7 + j] = uvs[i][j]
	for i in range(base, b.v.size()):
		b.uv2[i] = Vector2(1, 0)
	for i in range(base + rings.size() * 7, b.v.size()):
		b.uv[i] = Vector2(0, b.v[i].y)
	for side: float in [-1.0, 1.0]:
		cheek(b, func(y: float) -> Transform3D: return back_board(side * (MOD_W + 0.0075), y), MOD_Y.x - 0.004, MOD_Y.y + 0.004, 0.0088, -0.092, 0.0065)
	for e: Array in KNOBS:
		if e[0] == 1:
			knob(b, back_board(e[1], e[2]), e[3], e[4], e[5])
	for i in 3:
		lens(b, back_board((i - 1) * 0.034, 1.512), 0.0085, 0.0085, 0.0052, i, 1.0, i * 0.5, 10)


# ================================================================ rings round the neck and the wrists

const NECK_C := 1.915


static func neck_ring(b) -> void:
	var zc := M.neck_zc(NECK_C)
	var n := 36
	var rows := [[0.1285, 1.8915, 0.5], [0.1365, 1.8945, 0.8], [0.1372, 1.9075, 1.0], [0.1335, 1.9095, 0.3], [0.1335, 1.9135, 0.3], [0.1372, 1.9155, 1.0], [0.1368, 1.9295, 1.0], [0.1325, 1.935, 1.0],
			[0.118, 1.935, 0.9], [0.1135, 1.93, 0.6], [0.1135, 1.896, 0.35]]
	var rings := []
	for e: Array in rows:
		var ring := []
		for j in n:
			var a := TAU * j / n
			ring.append(Vector3(sin(a) * float(e[0]), e[1], cos(a) * float(e[0]) + zc))
		rings.append(ring)
	b.use(func(_p: Vector3) -> Dictionary: return {"chest": 1.0})
	b.group()
	b.paint(Color(1, 1, 1, 1), P_METAL)
	var base: int = b.v.size()
	turned(b, rings)
	for i in rows.size():
		for j in n:
			b.col[base + i * n + j] = Color(rows[i][2], 1, 1, 1)
	# two latches that lock it, and a small lamp between them in front
	for side: float in [-1.0, 1.0]:
		var a := 0.72 * side
		var o := Vector3(sin(a) * 0.1368, 1.9125, cos(a) * 0.1368 + zc)
		var z := Vector3(sin(a), 0, cos(a))
		block(b, Transform3D(Basis(Vector3(cos(a), 0, -sin(a)), Vector3.UP, z), o), Vector3(0.0155, 0.0105, 0.0058))
	lens(b, Transform3D(Basis(), Vector3(0, 1.9225, 0.1368 + zc)), 0.0085, 0.0042, 0.0026, 4, 1.0, 0.0, 8)


# A small metal block with soft edges: half sizes h, standing on its frame's xy plane.
static func block(b, t: Transform3D, h: Vector3, shade := 1.0) -> void:
	var rows := []
	for e: Array in [[1.0, -0.3], [1.0, 0.7], [0.82, 1.0], [0.0, 1.0]]:
		var row := []
		for j in 8:
			var a := TAU * (j + 0.5) / 8.0
			row.append(t * Vector3(_sq(cos(a), 0.4) * h.x * float(e[0]), _sq(sin(a), 0.4) * h.y * float(e[0]), h.z * float(e[1])))
		rows.append(row)
	b.group()
	b.paint(Color(shade, 1, 1, 1), P_METAL)
	b.grid(rows, func(p: Vector3) -> Vector3: return (p - t.origin) + t.basis.z * 0.001, true)


# ================================================================ the layout for the shader

static func glsl() -> String:
	var kn := []
	for e: Array in KNOBS:
		kn.append("vec4(%.1f, %.4f, %.4f, %.4f)" % [e[0], e[1], e[2], e[3]])
	var sl := []
	for e: Array in SLIDERS:
		sl.append("vec4(%.1f, %.4f, %.4f, %.4f)" % [e[0], e[1], e[2], e[3]])
	return "const vec4 KN[%d] = { %s };\nconst vec4 SL[%d] = { %s };\n" % [kn.size(), ", ".join(kn), sl.size(), ", ".join(sl)]
