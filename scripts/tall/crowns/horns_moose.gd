# Burnt moose: a moose's broad antlers, burned to charcoal and not quite out. Each is one skin from the head to the palm's outer
# edge: a thick beam with a knobby burr at its foot, opening into a cupped plate, with tines growing out of the plate's edge
# (some snapped off) and a small second palm in front. Cracked black char with embers down in the cracks, gray ash on
# whatever faces up, the tines' ends glowing. The embers breathe slowly and a few sparks drift up on fixed paths.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_moose"
const CROWN_LABEL := "Burnt moose"

const DIR := Vector3(0.66, 0.75, 0.04)
const WIDEST := 0.39           # no wider than this to each side as worn (m), on any head: he has to see round himself

# The great palm (his left), a fan: from the middle V it opens HALF to either side of the way A, across L; it is cupped toward A x L.
const V := Vector3(0.062, 0.034, 0.0)
const LOW := Vector3(0.93, 0.15, 0.3)          # the fan's lower outer side
const HIGH := Vector3(-0.1, 0.87, -0.4)        # and its upper inner one
# its tines: [where on the edge (-1 low .. 1 high), length, thickness, where it is snapped (1 = whole)]
const TINES_L := [[-0.97, 0.062, 1.0, 1.0], [-0.64, 0.043, 0.86, 1.0], [-0.35, 0.056, 1.0, 1.0], [-0.03, 0.05, 1.05, 0.4], [0.3, 0.066, 1.0, 1.0], [0.6, 0.046, 0.88, 1.0], [0.97, 0.074, 1.05, 1.0]]
const TINES_R := [[-0.97, 0.054, 1.0, 1.0], [-0.67, 0.05, 1.0, 0.45], [-0.32, 0.062, 1.0, 1.0], [0.02, 0.046, 0.86, 1.0], [0.29, 0.058, 0.95, 1.0], [0.64, 0.068, 1.05, 1.0], [0.97, 0.06, 1.05, 0.5]]
# the small palm in front
const BROW_L := [[-0.94, 0.03, 0.8, 1.0], [-0.3, 0.024, 0.75, 1.0], [0.32, 0.034, 0.85, 1.0], [0.95, 0.03, 0.8, 0.5]]
const BROW_R := [[-0.94, 0.03, 0.8, 0.5], [-0.34, 0.032, 0.85, 1.0], [0.28, 0.024, 0.75, 1.0], [0.95, 0.034, 0.8, 1.0]]

static var _cache := {}
static var _tips := {}         # side -> [where a glow sits, how strong]


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := C.pair("MooseHorns", hull, DIR, 0.016, _antler, C.mat("moose", SHADER, {"coal": "#1d1a1b", "sheen": "#4b474b", "brown": "#3b2a23", "ash": "#a8a29c",
			"red": "#7c1206", "ember": "#ff5410", "hot": "#ffb43a"}))
	var spark := C.GLOW.replace("vc = COLOR.rgb;", RISE).replace("* 2.0 * UV2.x", "* 2.0 * UV2.x * (1.0 - 0.45 * go)").replace("bright = vc.g", "bright = shine * vc.g") \
			.replace("float over = min(soft * bright * 0.6, 1.0);", "float hard = smoothstep(0.16, 0.5, soft);\n\tfloat over = min((hard + soft * 0.3) * bright, 1.0);") \
			.replace("ALBEDO = (lin(tint) * soft * 0.7 + lin(core) * pow(max(soft, 0.0), 5.0) * 0.6) * bright / max(over, 0.0001);", "ALBEDO = mix(lin(tint), lin(core) * 1.3, smoothstep(0.4, 0.9, soft));")
	for horn: MeshInstance3D in n.get_children():
		var side := 1.0 if horn.name == "HornL" else -1.0
		var box := horn.mesh.get_aabb()
		var reach := maxf(absf(box.position.x), absf(box.end.x))
		horn.scale = Vector3.ONE * minf(horn.scale.x, (WIDEST - absf(horn.position.x)) / reach)
		C.put(horn, "Glow", _light(side, false), C.glow_mat("moose_glow", "#ff9c30", "#ffc868", 0.25)).extra_cull_margin = 0.05
		C.put(horn, "Sparks", _light(side, true), C.mat("moose_spark", spark, {"tint": "#ff8a1c", "core": "#ffdf96", "breathe": 0.1},
				"unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled")).extra_cull_margin = 0.14
	n.set_meta("card_lift", 0.12)   # (its Wardrobe card seen from lower down, to show its face: outfit_thumbs.gd card_lift)
	return n


static func _antler(side: float) -> ArrayMesh:
	if _cache.has(side):
		return _cache[side]
	var b = C.bag()
	_tips[side] = []
	var m := func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z)
	_palm(b, m, side, 0.0, [Vector3(-0.004, -0.004, 0), Vector3(0.016, 0.009, 0.001), Vector3(0.04, 0.019, 0.003)], V, LOW, HIGH, 0.166, 0.0145, 0.0185, TINES_L if side > 0.0 else TINES_R, 40)
	_palm(b, m, side, 40.0, [Vector3(0.026, 0.014, 0.0), Vector3(0.031, 0.02, 0.018)], Vector3(0.034, 0.023, 0.028), Vector3(0.7, 0.34, 0.63), Vector3(-0.36, 0.8, 0.48), 0.07, 0.0088, 0.0105,
			BROW_L if side > 0.0 else BROW_R, 24)
	_cache[side] = b.commit_rigid()
	return _cache[side]


# A beam through `from`, opening at `v` into a fan between the ways lo and hi, big from v to its edge; r0 the beam's radius where they
# meet, r1 at its foot.
static func _palm(b, m: Callable, side: float, seed: float, from: Array, v: Vector3, lo: Vector3, hi: Vector3, big: float, r0: float, r1: float, tines: Array, sides: int) -> void:
	seed += 0.0 if side > 0.0 else 17.0
	lo = lo.normalized()
	hi = hi.normalized()
	var a := (lo + hi).normalized()
	var l := (hi - lo).normalized()
	var up := lo.cross(hi).normalized()                          # the side it is cupped to: forward, up and in
	var half := lo.angle_to(hi) * 0.5
	var start := r0 / sin(half)
	# how far out the edge lies: out at every tine, scooped between them
	var edge := func(x: float) -> float:
		var near := 1.0
		for t: Array in tines:
			near = minf(near, absf(x - float(t[0])) / 0.17)
		var scoop := (0.21 if big > 0.1 else 0.13) * sin(minf(near, 1.0) * PI * 0.5)
		return (1.0 - scoop) * (1.0 + 0.16 * (K.noise2(x * 1.7 + 9.0, seed) - 0.5) + 0.07 * x - 0.05 * x * x)
	var at := func(x: float, s: float) -> Vector3:
		var th := x * half
		var r := lerpf(start, big * float(edge.call(x)), s)
		var across := r * sin(th) / big
		var out := r * cos(th) / big
		var wave := (K.noise2(x * 2.6 + 4.0, s * 2.4 + seed) - 0.5) * 0.013 * s
		return v + (a * cos(th) + l * sin(th)) * r + up * (big * (0.42 * across * across + 0.16 * out * out * s) + wave)
	var thick := func(x: float, s: float) -> float:
		# thickest at its foot; a low rib runs out to every tine
		var rib := 0.0
		for t: Array in tines:
			rib = maxf(rib, exp(-pow((x - float(t[0])) / 0.075, 2.0)))
		return lerpf(r0, big * 0.034, smoothstep(0.0, 0.5, s)) * (1.0 + 0.45 * rib * smoothstep(0.55, 1.0, s))
	var rings := []
	var uvs := []
	var uv2s := []
	# the beam, with its burr
	var path: Array = K.spline(from + [v + a * start * cos(half * 0.5), v + a * (start + 0.02)], 10)
	path = path.slice(0, 8)
	for i in path.size():
		var t := i / 7.0
		var tan: Vector3 = ((path[mini(i + 1, 7)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var sd := (l - tan * l.dot(tan)).normalized()
		var nn := (up - tan * up.dot(tan) - sd * up.dot(sd)).normalized()
		var ring := []
		var uvr := []
		var uv2r := []
		for j in sides:
			var an := TAU * j / sides
			var burr := exp(-pow((t - 0.2) / 0.1, 2.0)) * (0.24 + 0.16 * sin(an * 9.0 + seed) + 0.1 * sin(an * 4.0 + 1.0)) if seed < 30.0 else 0.0
			var r := lerpf(r1, r0, smoothstep(0.0, 0.7, t)) * (1.0 + burr + 0.06 * sin(an * 5.0 + t * 7.0 + seed))
			ring.append((path[i] as Vector3) + (sd * cos(an) + nn * sin(an)) * r)
			uvr.append(Vector2(cos(an), t - 1.0))
			uv2r.append(Vector2(0.0, 0.0))
		rings.append(ring)
		uvs.append(uvr)
		uv2s.append(uv2r)
	# the palm: front and back of the plate, its rim rounded over
	for q: Array in [[0.13, 1.0], [0.28, 1.0], [0.44, 1.0], [0.6, 1.0], [0.74, 1.0], [0.86, 1.0], [0.94, 0.97], [0.982, 0.76], [1.0, 0.38], [1.003, 0.0]]:
		var s: float = q[0]
		var ring := []
		var uvr := []
		var uv2r := []
		var flat := smoothstep(0.0, 0.35, s)
		for j in sides:
			var an := TAU * j / sides
			var f := float(j) / sides * 2.0
			var x := lerpf(cos(an), 1.0 - 2.0 * f if f <= 1.0 else 2.0 * f - 3.0, 0.8 * flat)
			var z := signf(sin(an) + 1e-9) * pow(maxf(1.0 - pow(absf(x), lerpf(2.0, 7.0, flat)), 0.0), 0.5)
			var p: Vector3 = at.call(x, s)
			var h: float = float(thick.call(x, s)) * z * float(q[1])
			# (the plate's own upright here, so that its thickness stays even where it curves)
			var e := 0.02
			var du: Vector3 = (at.call(x + e, s) as Vector3) - (at.call(x - e, s) as Vector3)
			var dv: Vector3 = (at.call(x, s + e) as Vector3) - (at.call(x, s - e) as Vector3)
			ring.append(p + dv.cross(du).normalized() * h)
			uvr.append(Vector2(x, s))
			uv2r.append(Vector2(maxf(smoothstep(0.55, 1.0, s), smoothstep(0.8, 1.0, absf(x)) * smoothstep(0.1, 0.5, s)), 0.0))
		rings.append(ring)
		uvs.append(uvr)
		uv2s.append(uv2r)
	b.group()
	b.paint(Color(fposmod(seed * 0.137, 1.0), 0, 0), 0.0)
	_skin(b, m, rings, uvs, uv2s)
	# the tines
	for i in tines.size():
		var t: Array = tines[i]
		var x: float = t[0]
		var th := x * half
		var d := a * cos(th) + l * sin(th)
		var root: Vector3 = at.call(clampf(x, -0.92, 0.92), 0.74)
		var h1 := K.hash1(seed + i * 3.7 + 1.0)
		var h2 := K.hash1(seed + i * 5.3 + 2.0)
		var len := float(t[1])
		var side_way := (l * cos(th) - a * sin(th)) * (h1 - 0.5) * 0.4
		# (up through the plate, leaving it the way the plate itself is going, then curling up)
		var xe := clampf(x, -0.93, 0.93)
		var rim: Vector3 = at.call(xe, 1.0)
		var on := (rim - (at.call(xe, 0.9) as Vector3)).normalized()
		var lift := up * lerpf(0.1, 0.4, h2) + Vector3(0, 0.34, 0)
		var pts := [root, at.call(xe, 0.9), rim + on * len * 0.12, rim + (on + side_way * 0.6 + lift * 0.4).normalized() * len * 0.56, rim + (on + side_way + lift).normalized() * len]
		_tine(b, m, side, pts, up, (0.0125 if big > 0.1 else 0.0086) * float(t[2]), 0.0078 if big > 0.1 else 0.0056, float(t[3]), seed + i)


# A tine along `pts`, broad where it leaves the plate and round toward its point; snapped off at `cut` of its length if that is under 1.
static func _tine(b, m: Callable, side: float, pts: Array, up: Vector3, wide: float, deep: float, cut: float, seed: float) -> void:
	var path: Array = K.spline(pts, 9)
	var fr: Array = K.frames(path, up)
	var whole := cut >= 1.0
	var sides := 8
	var rings := []
	var uvs := []
	var uv2s := []
	var n := 8 if whole else 5
	for i in n + 1:
		var t := float(i) / n * minf(cut, 1.0)
		var f := t * 9.0
		var k := mini(int(f), 8)
		var c: Vector3 = (path[k] as Vector3).lerp(path[k + 1], f - k)
		var tan: Vector3 = fr[k][2]
		# (it starts thinner than the plate, inside it, and swells as the plate ends)
		var w := wide * (pow(1.0 - t, 0.8) * 1.05 + 0.03) * (0.7 + 0.3 * smoothstep(0.0, 0.25, t))
		var h := minf(deep * (pow(1.0 - t, 0.7) * 1.2 + 0.03) * (0.4 + 0.6 * smoothstep(0.0, 0.32, t)), w)
		var ring := []
		var uvr := []
		var uv2r := []
		for j in sides:
			var an := TAU * j / sides
			var knob := 1.0 + 0.1 * sin(an * 3.0 + t * 9.0 + seed)
			var p := c + ((fr[k][0] as Vector3) * cos(an) * w + (fr[k][1] as Vector3) * sin(an) * h) * knob
			# (a snapped one ends in splinters)
			if not whole and i == n:
				p += tan * (K.hash1(seed * 2.3 + j * 7.1) - 0.35) * wide * 1.3
			ring.append(p)
			uvr.append(Vector2(float(j) / sides, t))
			uv2r.append(Vector2(1.0, t if whole else t * 0.85))
		rings.append(ring)
		uvs.append(uvr)
		uv2s.append(uv2r)
	b.group()
	b.paint(Color(fposmod(seed * 0.271, 1.0), 0, 0), 1.0)
	_skin(b, m, rings, uvs, uv2s)
	var end: Vector3 = m.call(path[9] if whole else (path[int(cut * 9.0)] as Vector3))
	if not whole:
		# the break: a hollow, splintered face, still burning
		var last: Array = rings[-1]
		var mid := Vector3.ZERO
		for p: Vector3 in last:
			mid += p / sides
		mid -= (fr[n - 1][2] as Vector3) * wide * 0.35
		for j in sides:
			b.group()
			b.paint(Color(K.hash1(seed + j * 1.9), 0, 0), 2.0)
			var q := [m.call(mid), m.call(last[j]), m.call(last[(j + 1) % sides])]
			b.tri(b.add(q[0], Vector2(0.5, 0)), b.add(q[1], Vector2(0, 1)), b.add(q[2], Vector2(1, 1)), m.call(fr[n - 1][2]))
	(_tips[side] as Array).append([end, 1.0 if whole else 0.7])


# A closed skin over rings of points, its last ring drawn together to a line or a point. (Bag.tube takes outward from each ring's middle,
# which is wrong inside a cupped plate: here the sign of the whole's volume says which way is out.)
static func _skin(b, m: Callable, rings: Array, uvs: Array, uv2s: Array) -> void:
	var n: int = rings[0].size()
	var base: int = b.v.size()
	for i in rings.size():
		for j in n:
			b.add(m.call(rings[i][j]), uvs[i][j], uv2s[i][j])
	var tris := []
	var vol := 0.0
	var o: Vector3 = b.v[base]
	for i in rings.size() - 1:
		for j in n:
			var a := base + i * n + j
			var c := base + i * n + (j + 1) % n
			var d := c + n
			var e := a + n
			for t: Array in [[a, c, d], [a, d, e]]:
				var x: Vector3 = b.v[t[0]] - o
				var y: Vector3 = b.v[t[1]] - o
				var z: Vector3 = b.v[t[2]] - o
				if (y - x).cross(z - x).length_squared() < 1e-18:
					continue
				vol += x.dot(y.cross(z))
				tris.append(t)
	for t: Array in tris:
		b.idx.append_array(t if vol < 0.0 else [t[0], t[2], t[1]])


# The soft lights at the tines' ends, or the sparks.
static func _light(side: float, sparks: bool) -> ArrayMesh:
	var key := [side, sparks]
	if _cache.has(key):
		return _cache[key]
	var b = C.bag()
	var tips: Array = _tips[side]
	if sparks:
		for i in 11:
			var from: Array = tips[(i * 5 + (0 if side > 0.0 else 3)) % tips.size()]
			var h1 := K.hash1(i * 3.3 + side)
			var h2 := K.hash1(i * 7.9 + side * 2.0)
			C.glow(b, (from[0] as Vector3) - Vector3(0, 0.012, 0), lerpf(0.0055, 0.0085, h2), h1, 1.0)
			for q in 4:
				b.col[-1 - q].b = h2
	else:
		for i in tips.size():
			C.glow(b, tips[i][0], 0.02 if i < 7 else 0.014, K.hash1(i * 2.7 + side), 0.48 * float(tips[i][1]))
	_cache[key] = b.commit_rigid()
	return _cache[key]


# A spark's way up from its tine: it sways, shrinks and goes out, then starts again (a whole number of trips in an hour, since the
# shader's clock starts over then).
const RISE := """vc = COLOR.rgb;
	float go = fract(TIME * floor(400.0 + vc.b * 180.0) / 3600.0 + vc.r);
	float turn = vc.r * TAU;
	VERTEX += vec3(0.02 * sin(go * 5.0 + turn) - 0.02 * sin(turn), go * (0.085 + 0.05 * vc.b), 0.018 * sin(go * 4.0 + turn * 2.0) - 0.018 * sin(turn * 2.0));
	float shine = smoothstep(0.0, 0.14, go) * smoothstep(1.0, 0.45, go);"""

# part 0 the beam and palm (UV.x across, UV.y -1 the foot .. 0 .. 1 the edge; UV2.x how near the rim), 1 a tine (UV2.y along it), 2 a break
const SHADER := """
const float HOUR = 6.2831853 / 3600.0;       // (the clock starts over every hour: every movement fits it a whole number of times)
uniform vec3 coal; uniform vec3 sheen; uniform vec3 brown; uniform vec3 ash; uniform vec3 red; uniform vec3 ember; uniform vec3 hot;
varying mat3 to_view;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	to_view = mat3(MODELVIEW_MATRIX);
}
// blocks of char: how far p is from the crack between the two nearest ones, which way that crack lies, and the block's own number
float blocks(vec3 p, out vec3 way, out float who) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	vec3 r1 = vec3(0.0);
	vec3 r2 = vec3(1.0);
	uint own = 0u;
	for (int z = -1; z <= 1; z++) { for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) {
		uint h = _hu(uvec3(i + ivec3(x, y, z)));
		vec3 r = vec3(float(x), float(y), float(z)) + 0.12 + 0.76 * vec3(float(h & 1023u), float((h >> 10u) & 1023u), float((h >> 20u) & 1023u)) / 1023.0 - f;
		float d = dot(r, r);
		if (d < d1) { d2 = d1; r2 = r1; d1 = d; r1 = r; own = h; }
		else if (d < d2) { d2 = d; r2 = r; }
	} } }
	way = normalize(r2 - r1 + vec3(1e-5));
	who = float((own >> 4u) & 255u) / 255.0;
	return dot(0.5 * (r1 + r2), way);
}
// the small roughness on every block (m)
float rough_(vec3 p) { return n3(p * 150.0) * 0.0011 + n3(p * 330.0) * 0.0005; }
void fragment() {
	float px = fwidth(rp.x) + fwidth(rp.y) + fwidth(rp.z);
	vec3 up_w = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float heat = pt < 0.5 ? 0.0 : UV2.y;
	float grain = n3(rp * 60.0);
	float fine = n3(rp * 330.0);
	float grit = n3(rp * 800.0);
	// charcoal splits into blocks, finer ones toward the edge and the tines
	float size = pt < 0.5 ? 74.0 : 96.0;
	vec3 way;
	float who;
	float d = blocks((rp + 0.003 * vec3(grain, n3(rp * 60.0 + 7.0), n3(rp * 60.0 + 13.0))) * size, way, who);
	float calm = clamp(1.5 - px * size * 0.9, 0.0, 1.0);
	// (some cracks are only half open, so the blocks come in all sizes)
	float open_ = smoothstep(0.28, 0.6, n3(rp * 41.0 + 17.0));
	float w = 0.13 + 0.13 * grain;
	float k = clamp(d / w, 0.0, 1.0);
	float high = k * k * (3.0 - 2.0 * k);
	float slope = 6.0 * k * (1.0 - k) / w;
	// the way down into the crack, worked out in the antler's own space and turned to the view
	float st = 0.0009;
	float r0 = rough_(rp);
	vec3 small = (vec3(rough_(rp + vec3(st, 0.0, 0.0)), rough_(rp + vec3(0.0, st, 0.0)), rough_(rp + vec3(0.0, 0.0, st))) - r0) / st * calm;
	vec3 climb = to_view * (small - way * slope * 0.00074 * size * calm * (0.3 + 0.7 * open_)) / length(to_view[0]);
	NORMAL = normalize(NORMAL - climb + NORMAL * dot(climb, NORMAL));
	// where it still burns, breathing slowly
	float field = n3(rp * 26.0 + vc.r * 3.0) * 0.65 + n3(rp * 62.0 + 5.0) * 0.35;
	float breath = 0.78 + 0.22 * sin(TIME * 401.0 * HOUR + field * 9.0 + vc.r * TAU);
	float live = smoothstep(0.55, 0.78, field + 0.13 * UV2.x * step(pt, 0.5) + (pt > 0.5 ? 0.12 + heat * 0.55 : 0.0) + 0.08 * (breath - 0.78));
	float crack = smoothstep(0.55, 0.0, k) * (0.25 + 0.75 * open_);
	float deep = smoothstep(0.26, 0.0, k) * open_;
	// the char itself: black, a silky gray where it catches the light, brown where the horn is not quite burned through
	vec3 c = mix(coal * 0.8, coal * 1.35, who);
	c = mix(c, brown, 0.55 * smoothstep(0.5, 0.75, n3(rp * 34.0 + 21.0)) * (1.0 - heat));
	c = mix(c, sheen, 0.45 * smoothstep(0.45, 0.8, fine) * high);
	c *= mix(1.0, 0.3 + 0.7 * high, calm * (0.35 + 0.65 * open_));
	// ash: on top of everything that faces up, thickest along the rim, gone from the cracks
	float lie = up_w.y * 0.8 + 0.34 * UV2.x * step(pt, 0.5) + (n3(rp * 38.0 + 2.0) - 0.5) * 0.9 + (fine - 0.5) * 0.5;
	float gray = smoothstep(0.32, 0.78, lie) * mix(1.0, high, calm * 0.8) * smoothstep(0.75, 0.35, heat);
	gray *= pt < 0.5 ? 0.45 + 0.55 * smoothstep(-0.2, 0.4, UV.y) : 1.0;
	c = mix(c, ash * (0.72 + 0.4 * grit), gray * 0.88);
	// embers in the cracks
	vec3 fire = mix(red, ember, smoothstep(0.0, 0.5, crack));
	fire = mix(fire, hot, deep * smoothstep(0.55, 1.0, live) * 0.8);
	float burn = crack * live * breath * mix(0.7, 1.0, calm);
	vec3 lit = lin(fire) * burn * 1.7;
	// (and a dull red shine on the blocks beside the hottest ones)
	lit += lin(red) * smoothstep(0.35, 1.0, live) * 0.3 * breath * (1.0 - crack);
	c = mix(c, fire * 0.6, burn * 0.7);
	// the tines: dull red, then orange, then yellow at the point, blocks of black still clinging to them
	if (pt > 0.5 && pt < 1.5) {
		float g = heat + (grain - 0.5) * 0.3 + (who - 0.5) * 0.22 * calm;
		float on = smoothstep(0.38, 0.78, g);
		vec3 t = mix(red, ember, smoothstep(0.35, 0.66, g));
		t = mix(t, hot, smoothstep(0.68, 1.05, g));
		t *= mix(1.0, 0.72 + 0.5 * (1.0 - high), calm);
		c = mix(c, t * 0.75, on);
		lit = mix(lit, lin(t) * mix(0.75, 1.25, smoothstep(0.5, 1.0, g)) * (0.75 + 0.25 * breath), on);
		// a skin of ash on them, thin and broken
		float flake = smoothstep(0.6, 0.78, n3(rp * 210.0 + 3.0)) * high * smoothstep(1.02, 0.7, g) * calm;
		c = mix(c, ash * 0.8, flake * on * 0.6);
		lit *= 1.0 - 0.75 * flake * on;
	} else if (pt > 1.5) {
		float g = 1.0 - UV.y * 0.75 + (fine - 0.5) * 0.7;
		vec3 t = mix(coal, ember, smoothstep(0.25, 0.7, g));
		t = mix(t, hot, smoothstep(0.75, 1.2, g));
		c = t * 0.7;
		lit = lin(t) * 1.1 * breath * smoothstep(0.2, 0.7, g);
	}
	ALBEDO = lin(c);
	EMISSION = lit + lin(c) * 0.05;
	ROUGHNESS = mix(0.5, 0.95, gray);
	SPECULAR = 0.42 * (1.0 - gray);
}
"""
