# The Griefer's own shapes (theo_demon*.gd): what his clothes, belts, horns and cat are put together from, on
# tall_kit.gd's Bag (so everything is skinned by the Bag's own rules): rounded plates of cloth lying on a surface, cords,
# turned solids, chains, and a skin drawn over a solid given as a distance (below 0 inside).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")


static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# ================================================================ solids and the skin over them

static func ell(p: Vector3, c: Vector3, r: Vector3) -> float:
	var e := (p - c) / r
	var k0 := e.length()
	var k1 := (e / r).length()
	return k0 * (k0 - 1.0) / maxf(k1, 1e-6)


static func cap(p: Vector3, a: Vector3, b: Vector3, ra: float, rb: float) -> float:
	var ba := b - a
	var t := clampf((p - a).dot(ba) / ba.length_squared(), 0.0, 1.0)
	return (p - a - ba * t).length() - lerpf(ra, rb, t)


static func un(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


# The surface of `sdf` inside `box` as a net of cells `h` wide, into the bag (its current paint).
static func nets(b, sdf: Callable, box: AABB, h: float) -> void:
	var nx := int(ceil(box.size.x / h)) + 1
	var ny := int(ceil(box.size.y / h)) + 1
	var nz := int(ceil(box.size.z / h)) + 1
	var o := box.position
	var val := PackedFloat32Array()
	val.resize(nx * ny * nz)
	var B := 4
	var far := h * B * 0.87 * 1.5 + h
	for bx in range(0, nx, B):
		for by in range(0, ny, B):
			for bz in range(0, nz, B):
				var d: float = sdf.call(o + Vector3(bx + 1.5, by + 1.5, bz + 1.5) * h)
				var skip := absf(d) > far
				for x in range(bx, mini(bx + B, nx)):
					for y in range(by, mini(by + B, ny)):
						for z in range(bz, mini(bz + B, nz)):
							val[(x * ny + y) * nz + z] = d if skip else sdf.call(o + Vector3(x, y, z) * h)
	var at := PackedInt32Array()
	at.resize(nx * ny * nz)
	at.fill(-1)
	var e := h * 0.3
	for x in nx - 1:
		for y in ny - 1:
			for z in nz - 1:
				var i0 := (x * ny + y) * nz + z
				var c := [val[i0], val[i0 + 1], val[i0 + nz], val[i0 + nz + 1], val[i0 + ny * nz], val[i0 + ny * nz + 1],
						val[i0 + ny * nz + nz], val[i0 + ny * nz + nz + 1]]
				var neg := 0
				for q: float in c:
					if q < 0.0:
						neg += 1
				if neg == 0 or neg == 8:
					continue
				var s := Vector3.ZERO
				var n := 0
				for k in 8:
					for bit in 3:
						var k2 := k | (1 << bit)
						if k2 == k:
							continue
						var a: float = c[k]
						var d: float = c[k2]
						if (a < 0.0) == (d < 0.0):
							continue
						s += Vector3((k >> 2) & 1, (k >> 1) & 1, k & 1).lerp(Vector3((k2 >> 2) & 1, (k2 >> 1) & 1, k2 & 1), a / (a - d))
						n += 1
				var p := o + (Vector3(x, y, z) + s / n) * h
				p -= _grad(sdf, p, e) * clampf(sdf.call(p), -h * 0.5, h * 0.5)
				at[i0] = b.add(p)
	for x in range(1, nx - 1):
		for y in range(1, ny - 1):
			for z in range(1, nz - 1):
				var i0 := (x * ny + y) * nz + z
				var a := val[i0] < 0.0
				if a != (val[i0 + ny * nz] < 0.0):
					_quad(b, at, i0, i0 - nz, i0 - nz - 1, i0 - 1, a)
				if a != (val[i0 + nz] < 0.0):
					_quad(b, at, i0, i0 - 1, i0 - ny * nz - 1, i0 - ny * nz, a)
				if a != (val[i0 + 1] < 0.0):
					_quad(b, at, i0, i0 - ny * nz, i0 - ny * nz - nz, i0 - nz, a)


static func _quad(b, at: PackedInt32Array, i: int, j: int, k: int, l: int, inside: bool) -> void:
	var q := [at[i], at[j], at[k], at[l]]
	if q[0] < 0 or q[1] < 0 or q[2] < 0 or q[3] < 0:
		return
	if inside:
		b.idx.append_array([q[0], q[3], q[2], q[0], q[2], q[1]])
	else:
		b.idx.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])


static func _grad(sdf: Callable, p: Vector3, e: float) -> Vector3:
	var a: float = sdf.call(p + Vector3(e, -e, -e))
	var b: float = sdf.call(p + Vector3(-e, -e, e))
	var c: float = sdf.call(p + Vector3(-e, e, -e))
	var d: float = sdf.call(p + Vector3(e, e, e))
	return (Vector3(1, -1, -1) * a + Vector3(-1, -1, 1) * b + Vector3(-1, 1, -1) * c + Vector3(1, 1, 1) * d).normalized()


# ================================================================ shapes

# A grid with a color for every point.
static func grid_c(b, rows: Array, cols: Array, out: Callable, wrap := false, uvs := [], uv2s := []) -> void:
	var base: int = b.v.size()
	b.grid(rows, out, wrap, uvs, uv2s)
	var n: int = rows[0].size()
	for i in rows.size():
		for j in n:
			b.col[base + i * n + j] = cols[i][j]


# A rounded plate of cloth or leather lying on a surface: at(s, t, d) -> the point (s across, t along, both 0..1), d off
# the surface. Its top `d1` up, its edges rolling down to `d0` over the outer `roll` of its width. UV in metres, UV2 its
# size in metres, COLOR.r a little darker at the rolled edge (light(s, t) multiplies it, when given).
static func plate(b, at: Callable, ns: int, nt: int, d0: float, d1: float, roll := 0.12, tint := Color.WHITE, light := Callable()) -> void:
	var w := 0.0
	var l := 0.0
	for k in 8:
		w += (at.call(k / 8.0, 0.5, d1) as Vector3).distance_to(at.call((k + 1) / 8.0, 0.5, d1))
		l += (at.call(0.5, k / 8.0, d1) as Vector3).distance_to(at.call(0.5, (k + 1) / 8.0, d1))
	var rows := []
	var uvs := []
	var uv2s := []
	var cols := []
	var rt := minf(roll * w / maxf(l, 1e-4), 0.3)
	for i in nt + 1:
		var t := _edge(i, nt, rt)
		var row := []
		var u := []
		var u2 := []
		var cc := []
		for j in ns + 1:
			var s := _edge(j, ns, roll)
			var e := minf(minf(s, 1.0 - s) / roll, minf(t, 1.0 - t) / rt)
			var h := sqrt(clampf(1.0 - pow(1.0 - clampf(e, 0.0, 1.0), 2.0), 0.0, 1.0))
			row.append(at.call(s, t, lerpf(d0, d1, h)))
			u.append(Vector2(s * w, t * l))
			u2.append(Vector2(w, l))
			var li: float = light.call(s, t) if light.is_valid() else 1.0
			cc.append(Color(tint.r * lerpf(0.72, 1.0, h) * li, tint.g, tint.b, tint.a))
		rows.append(row)
		uvs.append(u)
		uv2s.append(u2)
		cols.append(cc)
	var up: Vector3 = (at.call(0.5, 0.5, d1 + 0.05) as Vector3) - at.call(0.5, 0.5, d1)
	b.group()
	grid_c(b, rows, cols, func(_p: Vector3) -> Vector3: return up, false, uvs, uv2s)


static func _edge(i: int, n: int, roll: float) -> float:
	# (0, a third of the roll, the roll, even steps .., and the same at the far end; n is at least 5)
	if i == 0:
		return 0.0
	if i == n:
		return 1.0
	if i == 1:
		return roll * 0.3
	if i == n - 1:
		return 1.0 - roll * 0.3
	return lerpf(roll, 1.0 - roll, float(i - 2) / maxf(n - 4, 1))


# A cord along a path (r: its radius, or a Callable of t).
static func cord(b, path: Array, r, sides := 5, caps := true) -> void:
	b.group()
	var up := Vector3.UP
	var d: Vector3 = ((path[1] as Vector3) - (path[0] as Vector3)).normalized()
	if absf(d.y) > 0.8:
		up = Vector3(0, 0, 1)
	b.round_tube(path, up, sides, r if r is Callable else func(_t: float) -> float: return r, caps)


# A solid of revolution: prof = [[along, radius]...] from `c` along `axis`.
static func lathe(b, c: Vector3, axis: Vector3, prof: Array, segs := 12, caps := true) -> void:
	var ax := axis.normalized()
	var s := ax.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var u := s.cross(ax)
	var rings := []
	for q: Array in prof:
		var ring := []
		for j in segs:
			var a := TAU * j / segs
			ring.append(c + ax * float(q[0]) + (s * cos(a) + u * sin(a)) * float(q[1]))
		rings.append(ring)
	b.group()
	b.tube(rings, caps)


static func torus(b, c: Vector3, axis: Vector3, R: float, r: float, n := 14, m := 5) -> void:
	var ax := axis.normalized()
	var s := ax.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var u := s.cross(ax)
	var rows := []
	for i in n + 1:
		var a := TAU * (i % n) / n
		var d := s * cos(a) + u * sin(a)
		var row := []
		for j in m:
			var e := TAU * j / m
			row.append(c + d * (R + cos(e) * r) + ax * sin(e) * r)
		rows.append(row)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3:
		var q := p - c
		q -= ax * q.dot(ax)
		return p - (c + q.normalized() * R), true)


# A chain of links along a path, every other link turned a quarter round. (Each link a loop of 6 by 3.)
static func chain(b, path: Array, link: float, r: float) -> void:
	var len := 0.0
	for i in path.size() - 1:
		len += (path[i] as Vector3).distance_to(path[i + 1])
	var n := maxi(int(len / (link * 0.76)), 2)
	var pts := along(path, n)
	for i in n:
		var a: Vector3 = pts[i]
		var c: Vector3 = pts[i + 1]
		var d := (c - a).normalized()
		var side := d.cross(Vector3(0, 0, 1) if absf(d.z) < 0.8 else Vector3.UP).normalized()
		# (not quite flat and not quite on edge: a hung chain's links lie at a slant)
		side = side.rotated(d, 0.35 if i % 2 == 0 else 0.35 + PI * 0.5)
		_link(b, (a + c) * 0.5, d, side, link * 0.5, link * 0.31, r)


static func _link(b, c: Vector3, d: Vector3, s: Vector3, hl: float, hw: float, r: float) -> void:
	var up := d.cross(s)
	var rows := []
	for i in 7:
		var a := TAU * (i % 6) / 6.0
		var m := d * cos(a) * hl + s * sin(a) * hw
		var o := m.normalized()
		var row := []
		for j in 3:
			var e := TAU * j / 3.0
			row.append(c + m + o * cos(e) * r + up * sin(e) * r)
		rows.append(row)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3:
		var q := p - c
		var qp := q - up * q.dot(up)
		var a := atan2(qp.dot(s) / hw, qp.dot(d) / hl)
		return p - (c + d * cos(a) * hl + s * sin(a) * hw), true)


# n + 1 points evenly along a path.
static func along(path: Array, n: int) -> Array:
	var cum := [0.0]
	for i in path.size() - 1:
		cum.append(float(cum[i]) + (path[i] as Vector3).distance_to(path[i + 1]))
	var out := []
	var k := 0
	for i in n + 1:
		var want := float(cum[-1]) * i / n
		while k < path.size() - 2 and float(cum[k + 1]) < want:
			k += 1
		out.append((path[k] as Vector3).lerp(path[k + 1], clampf((want - float(cum[k])) / maxf(float(cum[k + 1]) - float(cum[k]), 1e-6), 0.0, 1.0)))
	return out


# A square buckle: a frame and its tongue. n: out of the strap; up: across it.
static func buckle(b, c: Vector3, n: Vector3, up: Vector3, hh: float, hw: float, r: float) -> void:
	var s := up.cross(n).normalized()
	var u := n.cross(s).normalized()
	var path := []
	for i in 17:
		var a := TAU * (i % 16) / 16.0
		path.append(c + s * signf(cos(a)) * pow(absf(cos(a)), 0.35) * hw + u * signf(sin(a)) * pow(absf(sin(a)), 0.35) * hh)
	b.group()
	b.sweep(path, n, 5, func(_i: int, j: int) -> Vector2: return Vector2(cos(TAU * j / 5.0), sin(TAU * j / 5.0)) * r, false)
	cord(b, [c - s * hw, c + n * r * 1.2, c + s * hw * 1.05 + n * r * 0.6], r * 0.75, 4)


# Folded cloth: broad soft ridges with narrow creases between them (-1 in the crease .. 1), one every 1 of x.
static func crease(x: float) -> float:
	return pow(absf(sin(PI * x)), 0.55) * 1.7 - 1.0


# Ragged edge: 0..1, long torn points with small nicks between them.
static func torn(x: float, sd: float) -> float:
	var f := x + 0.55 * K.noise2(x * 0.8, sd)
	var a := 1.0 - absf(fposmod(f, 1.0) * 2.0 - 1.0)
	var big := pow(a, 1.4) * (0.35 + 0.65 * K.noise2(floorf(f) * 3.7, sd + 5.0))
	var f2 := x * 3.3 + 0.4 * K.noise2(x * 2.0, sd + 9.0)
	var small := (1.0 - absf(fposmod(f2, 1.0) * 2.0 - 1.0)) * K.noise2(floorf(f2) * 2.1, sd + 13.0)
	return clampf(big * 0.78 + small * 0.3, 0.0, 1.0)


# The same points mirrored to a side (+1 his left, -1 his right).
static func mir(pts: Array, side: float) -> Array:
	return pts.map(func(p): return Vector3(p.x * side, p.y, p.z))


# ================================================================ what all his shaders share

const GLSL := """
uint _h(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
float hr(ivec3 c) { return float(_h(uvec3(c + ivec3(4096))) & 16777215u) / 16777215.0; }
float vn(vec3 p) {
	ivec3 i = ivec3(floor(p)); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hr(i), hr(i + ivec3(1, 0, 0)), f.x), mix(hr(i + ivec3(0, 1, 0)), hr(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(hr(i + ivec3(0, 0, 1)), hr(i + ivec3(1, 0, 1)), f.x), mix(hr(i + ivec3(0, 1, 1)), hr(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return vn(p) * 0.6 + vn(p * 2.03 + 7.0) * 0.4; }
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
// the distance to the nearest edge between jittered cells (straight cracks), and the cell's own number
vec2 cracks(vec2 p, int seed) {
	ivec2 ip = ivec2(floor(p)); vec2 fp = fract(p);
	float d1 = 9.0; float d2 = 9.0; float id = 0.0;
	for (int j = -1; j <= 1; j++) { for (int i = -1; i <= 1; i++) {
		ivec3 c = ivec3(ip + ivec2(i, j), seed);
		vec2 r = vec2(float(i), float(j)) + vec2(hr(c), hr(c + ivec3(0, 0, 57))) - fp;
		float d = dot(r, r);
		if (d < d1) { d2 = d1; d1 = d; id = hr(c + ivec3(0, 0, 91)); } else if (d < d2) { d2 = d; }
	} }
	return vec2(sqrt(d2) - sqrt(d1), id);
}
// a height painted on the surface (metres), as a bend of its normal. Never call it inside an `if` on the height: the
// slopes come from the pixels next door, and where those skip the branch the normal turns to NaN.
vec3 bump(vec3 n, vec3 pos, float h, float k) {
	vec3 px = dFdx(pos); vec3 py = dFdy(pos);
	vec3 r1 = cross(py, n); vec3 r2 = cross(n, px);
	float det = dot(px, r1);
	vec3 gr = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	vec3 r = abs(det) * n - k * gr;
	return dot(r, r) > 1e-34 ? normalize(r) : n;
}
"""
