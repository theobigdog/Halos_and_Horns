# The Cursed Djinn's crown, "horns_torch" (djinn_demon.gd): a pair of heavy iron horns, forged and welded up out of three
# lengths. The first is the thickest, hammered out of flat bar into a broad oval with a ridge beaten in for every heat it
# took; the second a thinner one, ridged closer; the last a plain faceted stub, cut off short and crooked with a torch. Two
# sharp edges wind round them from foot to cut, and the horns turn with them: out over the ears, back, up and forward.
# The cut still glows: white hot at the heart, orange round it, black scale and a ragged lip of slag at the rim, and
# the colors the heat left run back down the iron from it: straw, violet, blue. Each foot sits in an iron plate beaten to
# the shape of his skull and riveted down, with a fat bead of weld round it.
# The iron is not done cooling: every ten seconds or so a fresh heat runs up one horn and then the other, the cut flares and
# dies back to a dull red (HEAT_GLSL, from TIME). Model space, then the head bone's space.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const G = preload("res://scripts/tall/theo_demon_kit.gd")
const Q = preload("res://scripts/tall/djinn_demon_look.gd")
const H = preload("res://scripts/tall/djinn_demon_head.gd")

# His left horn (x mirrored for the right)
const PATH := [Vector3(0.064, 2.176, 0.026), Vector3(0.106, 2.226, 0.006), Vector3(0.170, 2.262, -0.020), Vector3(0.226, 2.306, -0.020),
		Vector3(0.256, 2.368, 0.018), Vector3(0.250, 2.432, 0.064), Vector3(0.262, 2.492, 0.092)]
const JOINTS := [0.42, 0.70]      # where the lengths are welded together
# each length: [from, to, how thick at each end, ridges beaten into it, how far it is turned from the last (radians)]
const LENGTHS := [[0.0, 0.42, 0.0680, 0.0465, 5, 0.0], [0.42, 0.70, 0.0400, 0.0315, 4, 0.35], [0.70, 1.0, 0.0335, 0.0205, 0, 0.6]]
const TURN := 4.3                 # how far the two edges wind round from foot to cut (radians)
const FOOT := 1.22                # where round the foot the first edge starts
const CUT := Vector3(0.34, 0.50, 0.80)      # the way the cut faces

# what the shader paints (CUSTOM0.w)
const IRON := 0.0      # UV2.x along (0 foot .. 1 cut), y meters from the cut; COLOR.r the side, g how near a weld, b rubbed bright
const BEAD := 1.0
const FACE := 2.0      # UV -1..1
const STEEL := 3.0

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "TorchHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = horn_mesh()
	mi.material_override = material()
	n.set_meta("card_time", 2.6)
	var own := _box(H.hull())
	var his := _box(hull)
	var k := clampf(float(his[1]) / float(own[1]), 0.5, 2.5) if float(own[1]) > 0.0 and float(his[1]) > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, float(his[0]) - float(own[0]) * k, 0) if not hull.is_empty() else Vector3.ZERO
	n.add_child(mi)
	return n


# [its top, its half width up where the horns stand]
static func _box(hull: PackedVector3Array) -> Array:
	var top := -INF
	var w := 0.0
	for p in hull:
		top = maxf(top, p.y)
	for p in hull:
		if p.y > top - 0.12:
			w = maxf(w, absf(p.x))
	return [top, w]


static func material() -> ShaderMaterial:
	return K.material("djinn_demon_horns", "shader_type spatial;\nrender_mode diffuse_burley;\n" + G.GLSL + Q.METAL + HEAT_GLSL + SHADER)


static func horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	for side: float in [-1.0, 1.0]:
		_horn(b, side)
	var to_bone := K.space("head")
	for i in b.v.size():
		b.v[i] = to_bone * b.v[i]
	_cache["horns"] = b.commit_rigid()
	return _cache["horns"]


# The left horn's middle at t (on past the end in a straight line).
static func _mid(fine: Array, t: float) -> Vector3:
	var n := fine.size() - 1
	if t >= 1.0:
		return (fine[n] as Vector3) + ((fine[n] as Vector3) - (fine[n - 2] as Vector3)) * (t - 1.0) * n * 0.5
	var f := maxf(t, 0.0) * n
	var k := mini(int(f), n - 1)
	return (fine[k] as Vector3).lerp(fine[k + 1], f - k)


# Its skin: length `li`, t along the whole horn, a round it from the first edge; `swell` how much thicker than plain there.
static func _skin(fine: Array, fr: Array, li: int, t: float, a: float, swell: float, side: float) -> Vector3:
	var q: Array = LENGTHS[li]
	var n := fine.size() - 1
	var f := clampf(t, 0.0, 1.0) * n
	var k := mini(int(f), n - 1)
	var x := (fr[k][0] as Vector3).lerp(fr[k + 1][0], f - k)
	var y := (fr[k][1] as Vector3).lerp(fr[k + 1][1], f - k)
	var w := FOOT + TURN * t + float(q[5]) + a
	# a flat oval, drawn out to an edge at each end; flatter toward the foot
	var fat := lerpf(0.74, 0.82, t)
	var e := 1.0 / sqrt(pow(cos(a) / 1.16, 2.0) + pow(sin(a) / fat, 2.0))
	e *= 1.0 + 0.13 * pow(absf(cos(a)), 9.0)
	var r := lerpf(float(q[2]), float(q[3]), clampf((t - float(q[0])) / (float(q[1]) - float(q[0])), 0.0, 1.1)) * e * swell
	r *= 1.0 + 0.055 * (K.noise2(cos(a) * 1.3 + t * 23.0, sin(a) * 1.3 + side * 3.0 + li * 9.0) - 0.5)
	return _mid(fine, t) + (x * cos(w) + y * sin(w)) * r


static func _horn(b, side: float) -> void:
	var fine := G.along(K.spline(PATH, 90), 90)
	var fr: Array = K.frames(fine, Vector3(0, 0, 1))
	var long := 0.0
	for i in 90:
		long += (fine[i] as Vector3).distance_to(fine[i + 1])
	var mx := Vector3(side, 1, 1)
	var cut := CUT.normalized()
	var tip := _mid(fine, 1.0)
	var half := 8                  # columns from one edge round to the other
	var last := []                 # the torch's ragged edge, once round
	for li in LENGTHS.size():
		var q: Array = LENGTHS[li]
		var ridges: int = q[4]
		var rows := []
		var vals := []             # [t or -1, how proud, how rubbed]
		if ridges > 0:
			# each ridge: up steeply out of its valley on the foot's side, then a long slope to the next; closer together as they go
			for i in ridges:
				var u0 := 1.0 - pow(1.0 - float(i) / ridges, 1.18)
				var u1 := 1.0 - pow(1.0 - float(i + 1) / ridges, 1.18)
				for p: Array in [[0.0, 0.90, 0.0], [0.3, 1.05, 1.0], [0.68, 1.01, 0.45]]:
					vals.append([lerpf(float(q[0]), float(q[1]), lerpf(u0, u1, p[0])), p[1], p[2]])
			vals.append([q[1], 0.95, 0.0])
			vals.append([float(q[1]) + 0.004, 0.0, 0.0])      # (its end closed, behind the next length)
		else:
			for i in 8:
				vals.append([-1.0, 0.985 + 0.03 * (i % 2), 0.25])
		for h in 2:
			rows = []
			var cols := []
			var uv2s := []
			for i in vals.size():
				var v: Array = vals[i]
				var row := []
				var cc := []
				var u2 := []
				for j in half + 1:
					var a := PI * (h + float(j) / half)
					var t: float = v[0]
					var ragged := 0.0
					if t < 0.0:
						# (the last length runs out to the cut, wherever that crosses this side of it)
						var t1 := 0.86
						var t2 := 1.3
						for it in 12:
							var m := (t1 + t2) * 0.5
							if (_skin(fine, fr, li, m, a, 1.0, side) - tip).dot(cut) > 0.0:
								t2 = m
							else:
								t1 = m
						ragged = 0.0105 * (K.noise2(cos(a) * 2.6 + side, sin(a) * 2.6 + 5.0) - 0.5) + 0.0052 * (K.hash1(float((h * half + j) % (half * 2)) + side * 31.0) - 0.5)
						t = lerpf(float(q[0]), t1 + ragged / long, pow(float(i) / (vals.size() - 1), 0.85))
					else:
						# (beaten in by hand: a ridge wanders, and dies away toward the edges)
						t += 0.0075 * sin(a * 2.0 + i / 3 * 2.3 + side) * smoothstep(0.0, 0.05, t - float(q[0])) * smoothstep(0.0, 0.05, float(q[1]) - t)
					var deep := 0.65 + 0.55 * K.noise2(cos(a) * 1.1 + li * 4.0 + float(i / 3) * 2.1, sin(a) * 1.1 + side * 6.0)
					var p := _skin(fine, fr, li, t, a, 1.0 + (float(v[1]) - 1.0) * (deep if ridges > 0 and v[1] > 0.5 else 0.6 if v[1] < 0.5 else 1.0), side)
					row.append(p * mx)
					var near := 1.0
					for w: float in JOINTS:
						near = minf(near, absf(t - w))
					cc.append(Color(0.5 + 0.5 * side, clampf(1.0 - near / 0.10, 0.0, 1.0), clampf(float(v[2]) * deep + 0.9 * pow(absf(cos(a)), 30.0), 0.0, 1.0), 1))
					u2.append(Vector2(t, maxf((1.0 - t) * long, 0.0)))
				rows.append(row)
				cols.append(cc)
				uv2s.append(u2)
			b.group()
			b.paint(Color.WHITE, IRON)
			var li_mid := _mid(fine, (float(q[0]) + float(q[1])) * 0.5)
			G.grid_c(b, rows, cols, func(p: Vector3) -> Vector3:
				var o := p * mx
				var best := li_mid
				for k in 7:
					var m := _mid(fine, lerpf(float(q[0]), float(q[1]), k / 6.0))
					if m.distance_squared_to(o) < best.distance_squared_to(o):
						best = m
				return (o - best) * mx, false, [], uv2s)
			if li == LENGTHS.size() - 1:
				for j in half:
					last.append(rows[-1][j])
	_cut(b, last, cut * mx, side)
	# the beads round the joints
	for w in JOINTS.size():
		var t: float = JOINTS[w]
		var d := (_mid(fine, t + 0.01) - _mid(fine, t - 0.01)).normalized()
		var ring := []
		for j in 15:
			var a := TAU * (j % 14) / 14.0
			ring.append((_skin(fine, fr, w, t, a, 0.955, side) + d * 0.0036 * sin(a * 2.0 + w * 2.0 + side)) * mx)
		_bead(b, ring, d * mx, [0.0078, 0.0064][w], side)
	_foot(b, fine, fr, side)


# The cut: the face a little hollow, and a lip of slag round it, thick here and thin there.
static func _cut(b, last: Array, cut: Vector3, side: float) -> void:
	var n := last.size()
	var c := Vector3.ZERO
	for p: Vector3 in last:
		c += p / n
	var x := cut.cross(Vector3(0, 0, 1)).normalized()
	var y := x.cross(cut)
	var rows := []
	var uvs := []
	for i in 4:
		var k := i / 3.0
		var row := []
		var u := []
		for j in n + 1:
			var p := c.lerp(last[j % n], k)
			var v := ((last[j % n] as Vector3) - c).normalized() * k
			row.append(p - cut * 0.0042 * (1.0 - k * k))
			u.append(Vector2(v.dot(x), v.dot(y)))
		rows.append(row)
		uvs.append(u)
	b.group()
	b.paint(Color(0.5 + 0.5 * side, 0, 0.0), FACE)
	b.grid(rows, func(_p: Vector3) -> Vector3: return cut, false, uvs)
	var lip := []
	for j in n + 1:
		var p: Vector3 = last[j % n]
		lip.append(p + (c - p) * 0.05 + cut * 0.0006)
	var lb: int = b.v.size()
	G.cord(b, lip, func(t: float) -> float: return 0.0016 + 0.0074 * pow(K.noise2(cos(t * TAU) * 2.2 + side * 5.0, sin(t * TAU) * 2.2 + 9.0), 1.6), 5, false)
	for i in range(lb, b.v.size()):
		b.uv[i] = Vector2(1.15, 0.0)


# A closed bead of weld along a ring of points (the last the first again), laid round the way `d`.
static func _bead(b, ring: Array, d: Vector3, r: float, side: float) -> void:
	var c := Vector3.ZERO
	for i in ring.size() - 1:
		c += (ring[i] as Vector3) / (ring.size() - 1)
	var rows := []
	var uvs := []
	var uv2s := []
	var at := 0.0
	var round_ := 0.0
	for i in ring.size() - 1:
		round_ += (ring[i] as Vector3).distance_to(ring[i + 1])
	var coins_ := roundf(round_ / (r * 1.35))
	for i in ring.size():
		if i > 0:
			at += (ring[i] as Vector3).distance_to(ring[i - 1])
		var p: Vector3 = ring[i]
		var o := p - c
		o = (o - d * o.dot(d)).normalized()
		var rr := r * (0.78 + 0.5 * K.noise2(cos(at / round_ * TAU) * 1.9 + r * 900.0, sin(at / round_ * TAU) * 1.9 + side * 4.0))
		var row := []
		var u := []
		var u2 := []
		for j in 6:
			var e := TAU * j / 5.0
			# (laid on wide and low)
			row.append(p + o * cos(e) * rr * 0.62 + d * sin(e) * rr * 1.25)
			u.append(Vector2(j / 5.0 + 0.25, 0))
			u2.append(Vector2(at / round_ * coins_, 0))
		rows.append(row)
		uvs.append(u)
		uv2s.append(u2)
	b.group()
	b.paint(Color(0.5 + 0.5 * side, 1, 0), BEAD)
	b.grid(rows, func(q: Vector3) -> Vector3:
		var near: Vector3 = ring[0]
		for p: Vector3 in ring:
			if p.distance_squared_to(q) < near.distance_squared_to(q):
				near = p
		return q - near, false, uvs, uv2s)


# The foot: a plate beaten to his skull, its edge ground and a little crooked, five rivets in it, a fat bead up to the horn.
static func _foot(b, fine: Array, fr: Array, side: float) -> void:
	var mx := Vector3(side, 1, 1)
	var skull := func(p: Vector3, d: float) -> Vector3:
		var q := H.surface(p * mx - H.DC) * mx
		return q + (q - Vector3(0, 2.06, 0.01)).normalized() * d
	# where the horn comes out of his skull, all round it
	var n := 20
	var line := []
	for j in n + 1:
		var a := TAU * (j % n) / n
		var t1 := 0.0
		var t2 := 0.35
		for it in 9:
			var m := (t1 + t2) * 0.5
			var p := _skin(fine, fr, 0, m, a, 1.0, side)
			if (p - H.DC).length() > ((skull.call(p, 0.006) as Vector3) - H.DC).length():
				t2 = m
			else:
				t1 = m
		line.append(_skin(fine, fr, 0, t1, a, 1.0, side))
	var c := Vector3.ZERO
	for j in n:
		c += (line[j] as Vector3) / n
	var rows := []
	var cols := []
	for q: Array in [[1.50, -0.014], [1.48, 0.0005], [1.42, 0.0052], [1.2, 0.0068], [0.97, 0.0068]]:
		var row := []
		var cc := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			var k: float = q[0]
			if k > 1.3:
				k += 0.05 * sin(a * 5.0 + 0.6 + side) + 0.03 * sin(a * 3.0 + 2.0)
			row.append((skull.call(c + ((line[j] as Vector3) - c) * k, q[1]) as Vector3) * mx)
			cc.append(Color(0.5 + 0.5 * side, lerpf(0.9, 0.15, clampf((k - 1.0) / 0.45, 0.0, 1.0)), 1.0 if absf(k - 1.42) < 0.09 else 0.1, 1))
		rows.append(row)
		cols.append(cc)
	b.group()
	b.paint(Color.WHITE, IRON)
	var uv2s := []
	for r in rows:
		var u2 := []
		for p in r:
			u2.append(Vector2(0.0, 0.4))
		uv2s.append(u2)
	G.grid_c(b, rows, cols, func(p: Vector3) -> Vector3: return p - H.DC, false, [], uv2s)
	var ring := []
	for j in n + 1:
		ring.append((c + ((line[j] as Vector3) - c) * 1.02) * mx)
	_bead(b, ring, ((_mid(fine, 0.12) - _mid(fine, 0.0)).normalized()) * mx, 0.0084, side)
	for k in 5:
		var j := (k * 4 + 2) % n
		var p: Vector3 = skull.call(c + ((line[j] as Vector3) - c) * 1.27, 0.0062)
		var up := (p - Vector3(0, 2.06, 0.01)).normalized()
		b.paint(Color(0.5 + 0.5 * side, 0, 0), STEEL)
		G.lathe(b, p * mx, up * mx, [[-0.002, 0.0078], [0.0022, 0.0074], [0.0048, 0.0046], [0.0056, 0.0004]], 7, false)


const HEAT_GLSL := """
// how hot the cut is: a low breath, and on each horn in turn a flare that comes up fast and dies back slowly
float heat(float left, float time) {
	float t = mod(time - 5.2 * left, 10.4);
	float flare = smoothstep(0.0, 1.3, t) * (1.0 - smoothstep(1.6, 6.5, t));
	return 0.62 + 0.05 * sin(time * 0.9 + left * 2.0) + 0.38 * flare;
}
// the heat on its way up the horn just before the flare: where it is now (0 foot .. 1 cut), and how strong
vec2 rising(float left, float time) {
	float t = mod(time - 5.2 * left, 10.4);
	float u = (t - 7.6) / 2.8;
	return vec2(u * 1.15 - 0.05, smoothstep(0.0, 0.15, u));
}
vec3 glowing(float k) {
	vec3 c = mix(vec3(0.10, 0.02, 0.03), vec3(0.62, 0.07, 0.03), smoothstep(0.0, 0.3, k));
	c = mix(c, vec3(1.0, 0.40, 0.05), smoothstep(0.28, 0.6, k));
	c = mix(c, vec3(1.0, 0.78, 0.30), smoothstep(0.6, 0.85, k));
	return mix(c, vec3(1.0, 0.96, 0.80), smoothstep(0.85, 1.05, k));
}
"""

const SHADER := """
// hammer marks: shallow round dents running softly into each other (x how deep here 0..1, y the dent's own number)
vec2 dents(vec3 p) {
	p = vec3(p.x * 0.62 + p.y * 0.55 + p.z * 0.56, -p.x * 0.71 + p.y * 0.70 + p.z * 0.10, -p.x * 0.34 - p.y * 0.46 + p.z * 0.82) - 0.5;
	ivec3 ip = ivec3(floor(p)); vec3 f = fract(p);
	float sum = 0.0; float id = 0.0; float all = 0.0;
	for (int k = 0; k < 8; k++) {
		ivec3 o = ivec3(k & 1, (k >> 1) & 1, k >> 2);
		float a = hr(ip + o);
		vec3 r = vec3(o) + (vec3(a, fract(a * 61.0), fract(a * 977.0)) - 0.5) * 0.7 - f;
		float e = dot(r, r);
		sum += exp(-9.0 * e);
		id += fract(a * 313.0) * exp(-16.0 * e); all += exp(-16.0 * e);
	}
	return vec2(1.0 + log(sum + 1e-4) / 9.0 * 1.4, id / max(all, 1e-5));
}
varying vec3 lp;
varying float part;
varying vec4 vc;
void vertex() { lp = CUSTOM0.xyz; part = CUSTOM0.w; vc = COLOR; }
void fragment() {
	vec3 c; float h = 0.0; float shine = 0.9; vec3 tint = vec3(0.7, 0.8, 1.0); float rough = 0.42;
	vec3 emit = vec3(0.0);
	float left = step(0.5, vc.r);
	float hot = heat(left, TIME);
	vec2 up = rising(left, TIME);
	float px = length(fwidth(VERTEX));
	float m = fbm(lp * 32.0);
	float along = UV2.x;
	vec2 dn = dents(lp * 44.0);
	if (part < 0.5) {
		float pit = smoothstep(0.35, 0.85, fbm(lp * 52.0 + 8.0));
		// the colors a torch leaves: a long run back from the cut (straw, violet, blue), a short one either side of a weld
		float from = UV2.y + 0.030 * (m - 0.5) + 0.012 * (dn.y - 0.5);
		float end = pow(clamp(1.0 - from / 0.215, 0.0, 1.0), 0.85);
		float t = clamp(max(vc.g * 0.9 - 0.06 + 0.3 * (m - 0.5), end), 0.0, 0.94);
		c = temper(t) * (0.46 + 0.42 * m);
		c *= mix(vec3(1.0), vec3(1.5, 1.42, 1.5), smoothstep(0.2, 0.6, t));
		c *= 1.0 - 0.45 * smoothstep(0.45, 0.75, fbm(lp * vec3(70.0, 38.0, 70.0) + 20.0));
		c = mix(c, vec3(0.060, 0.056, 0.068), pit * 0.6 * (1.0 - 0.6 * end));
		// bare and bright where it is rubbed: the two edges, the tops of the ridges; soot in the valleys
		float rub = smoothstep(0.35, 1.0, vc.b + 0.5 * (m - 0.5));
		c = mix(c, c * 1.3 + vec3(0.11, 0.115, 0.135), rub * 0.7);
		c *= mix(0.30, 1.0, smoothstep(0.0, 0.45, vc.b + step(0.70, along)));
		c *= 0.90 + 0.2 * dn.y;
		// scale and the torch's drag lines at the very end
		float drag = 0.5 + 0.5 * sin(atan(lp.z - 0.09, abs(lp.x) - 0.26) * 46.0 + 5.0 * m);
		float burnt = smoothstep(0.016, 0.004, from);
		c = mix(c, vec3(0.06, 0.05, 0.055), burnt * (0.55 + 0.4 * drag));
		h = 0.0006 * m - 0.0013 * dn.x + 0.0006 * burnt * drag;
		shine = 0.9 * (1.0 - 0.35 * pit) * (1.0 - 0.7 * burnt);
		tint = mix(tint, c * 2.0, 0.6);
		// red heat still in the last of it
		float red = smoothstep(0.042, 0.0, from) * hot;
		emit = L(glowing(red * 0.66)) * red * 0.9;
		float wave = exp(-pow(abs(along - up.x) / 0.13, 2.0)) * up.y;
		emit += L(glowing(0.22 + 0.16 * wave)) * wave * (0.2 + 0.6 * m) * 0.35;
	} else if (part < 1.5) {
		float k = mix(coins(UV2.x + 0.9 * vn(lp * 46.0), UV.x), 0.6, smoothstep(0.35, 1.2, fwidth(UV2.x)));
		k *= 0.6 + 0.6 * vn(lp * 70.0 + 5.0);
		c = mix(vec3(0.12, 0.10, 0.13), vec3(0.34, 0.33, 0.38), k);
		c = mix(c, vec3(0.27, 0.19, 0.38), 0.55 * vn(lp * 50.0));
		h = 0.0020 * k;
		shine = 0.65 * k;
		tint = vec3(0.95, 0.93, 1.0);
		rough = 0.36;
	} else if (part < 2.5) {
		// the cut: hottest at the heart, the torch's scores across it, scale cracking over the rim as it cools
		float r = length(UV);
		float score = 0.5 + 0.5 * sin((UV.y + 0.16 * UV.x * UV.x + 0.06 * vn(lp * 90.0)) * 34.0);
		score = mix(score, 0.5, smoothstep(0.3, 1.0, fwidth(UV.y) * 6.0));
		float k = hot * (1.12 - 0.50 * r * r) + 0.13 * (score - 0.5) + 0.20 * (vn(lp * 75.0 + vec3(0.0, TIME * 0.25, 0.0)) - 0.5);
		float scale = smoothstep(0.50, 0.74, vn(lp * 64.0 + 3.0) + 0.55 * smoothstep(0.55, 1.1, r) - 0.25 * hot);
		k *= 1.0 - 0.72 * scale;
		if (r > 1.1) { k = hot * 0.48 * vn(lp * 60.0) ; }
		c = glowing(k) * 0.6;
		c = mix(c, vec3(0.06, 0.05, 0.055), scale * 0.8);
		emit = L(glowing(k)) * (0.55 + 1.15 * k);
		h = 0.0012 * score + 0.0015 * scale;
		shine = 0.0; rough = 0.7;
	} else {
		c = vec3(0.50, 0.52, 0.57) * (0.7 + 0.35 * m);
		tint = vec3(0.92, 0.96, 1.0); rough = 0.3;
	}
	NORMAL = bump(normalize(NORMAL), VERTEX, h, 1.0 - 0.65 * smoothstep(0.0015, 0.006, px));
	vec3 nn = normalize(NORMAL);
	float r_ = seen(mirror(INV_VIEW_MATRIX, normalize(VIEW), nn));
	vec3 lin = L(clamp(c, 0.0, 1.0));
	lin = mix(lin, L(clamp(c * (0.35 + 1.15 * r_), 0.0, 1.0)) + L(tint) * pow(max(r_, 0.0), 3.0) * 0.16, shine);
	ALBEDO = lin;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	RIM = 0.15;
	RIM_TINT = 0.5;
	EMISSION = emit;
}
"""
