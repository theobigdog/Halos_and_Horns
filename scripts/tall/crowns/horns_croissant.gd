# Croissants: two of them curving up out of the head like horns. The dough is rolled the way a baker rolls it: one long
# triangle wound round and round, its point lying on the fat middle, every wrap standing a real step over the one beneath it
# on the way to both tips. Butter gold in the hollows, toasted brown on the crests, egg wash, flakes lifting, a crumb or two.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_croissant"
const CROWN_LABEL := "Croissants"

# the middle of the dough, from the tip that sits in the head (his left; mirrored for his right)
const PATH := [Vector3(-0.012, -0.016, 0.0), Vector3(0.026, 0.012, 0.004), Vector3(0.076, 0.04, 0.007), Vector3(0.108, 0.096, 0.002), Vector3(0.097, 0.162, -0.004), Vector3(0.056, 0.206, 0.0), Vector3(0.018, 0.212, 0.008)]
const FAT := [[0.0, 0.015], [0.1, 0.0235], [0.26, 0.036], [0.42, 0.0445], [0.56, 0.043], [0.72, 0.0325], [0.86, 0.0195], [0.95, 0.0112], [0.985, 0.0066], [1.0, 0.0008]]
const WRAPS := 4.6             # wraps from the middle to a tip
const STEP := 0.27              # how far a wrap stands over the next, as a share of the thickness there
const COLS := 20
const POINT := 0.7             # which way round the triangle's point lies: toward the front, a little outside
const ACROSS := [0.0, 0.1, 0.3, 0.58, 0.84, 0.965, 1.0]      # the rows across one wrap: from under its neighbor to its own lip

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	return C.pair("CroissantHorns", hull, Vector3(0.52, 0.85, 0.05), 0.012, _horn, C.mat("croissant", SHADER,
			{"butter": "#f6cd78", "gold": "#dc8f33", "brown": "#96470f", "dark": "#4a1c06"}, "diffuse_burley, cull_disabled"))


static func _horn(side: float) -> ArrayMesh:
	if _cache.has(side):
		return _cache[side]
	var b = C.bag()
	var path: Array = K.spline(PATH.map(func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z)), 90)
	var fr: Array = K.frames(path, Vector3(0, 0, 1))
	var seed := 0.0 if side > 0.0 else 4.3
	# a point on the dough: s 0..1 along it, q round it (0 outside the curl, a quarter turn the front), h how high in its wrap
	var at := func(s: float, q: float, h: float) -> Vector3:
		var f := clampf(s, 0.0, 1.0) * (path.size() - 1)
		var i := mini(int(f), path.size() - 2)
		var c := (path[i] as Vector3).lerp(path[i + 1], f - i)
		var o := (fr[i][0] as Vector3).lerp(fr[i + 1][0], f - i) * side
		var z := (fr[i][1] as Vector3).lerp(fr[i + 1][1], f - i)
		var lump := 1.0 + 0.045 * sin(q * 2.0 + s * 9.0 + seed) + 0.03 * sin(q * 3.0 - s * 23.0 + seed * 2.0)
		return c + (o * cos(q) + z * sin(q) * 0.9) * K.curve(FAT, s) * lump * (1.0 + STEP * (h - 0.6))
	# the dough: wrap 0 is the triangle's last turn, its point at a = 0; every next one comes out from under the one before
	var spot := func(half: float, k: int, u: float, a: float) -> Array:
		var tri := pow(a, 0.68)          # (how wide the triangle has grown there: a blunt point)
		var l := u * tri if k == 0 else (tri + u * (1.0 + a - tri) if k == 1 else k - 1 + u + a)
		# (the point grows out of the dough: it takes half a turn to stand its whole step over the wrap beneath)
		var dip := smoothstep(0.0, 0.55, a) if k <= 1 else 1.0
		var lip := (1.0 - u) * (a if k == 0 else 1.0)
		var h := sqrt(clampf(1.0 - pow(1.0 - minf(lip / 0.17, 1.0), 2.0), 0.0, 1.0)) * 0.6 + 0.4
		if k == 0:
			h = 1.0 - (1.0 - h) * dip
		else:
			h *= lerpf(1.0, 1.0 - 0.96 * pow(1.0 - minf(u / 0.62, 1.0), 2.0), dip)
			if u == 0.0:
				l -= 0.035 * dip         # (tucked in under the lip above it)
		if u == 1.0:
			h = lerpf(1.0, -0.12, dip) if k == 0 else -0.12
			l -= 0.012 * (a if k == 0 else 1.0)
		var q := a * TAU + POINT
		var s := 0.5 * (1.0 - pow(1.0 - minf(maxf(l, 0.0) / WRAPS, 1.0), 1.22))
		s *= 1.0 + 0.05 * sin(q * 2.0 + l * 2.6 + seed)
		return [at.call(0.5 + half * minf(s, 0.5), q, h), Vector2(l + (0.0 if half > 0.0 else 20.0), h)]
	b.group()
	for half: float in [1.0, -1.0]:
		for k in ceili(WRAPS) + 1:
			b.paint(Color(k / 8.0, 0, 0), 0.0)
			var base: int = b.v.size()
			for u: float in ACROSS:
				for j in COLS + 1:
					# (a full turn round is the next wrap's start: the same point, so the seam doesn't show)
					var p: Array = spot.call(half, k, u, float(j) / COLS) if j < COLS else spot.call(half, k + 1, u, 0.0)
					b.add(p[0], Vector2(float(j) / COLS, u), p[1])
			for i in ACROSS.size() - 1:
				for j in COLS:
					var v0 := base + i * (COLS + 1) + j
					var quad := [v0, v0 + 1, v0 + COLS + 2, v0 + COLS + 1]
					var mid := Vector3.ZERO
					for w: int in quad:
						mid += (b.v[w] as Vector3) * 0.25
					var near := INF
					var core := Vector3.ZERO
					for c: Vector3 in path:
						if c.distance_squared_to(mid) < near:
							near = c.distance_squared_to(mid)
							core = c
					for tr: Array in [[quad[0], quad[1], quad[2]], [quad[0], quad[2], quad[3]]]:
						if ((b.v[tr[1]] as Vector3) - b.v[tr[0]]).cross((b.v[tr[2]] as Vector3) - b.v[tr[0]]).length_squared() > 1e-16:
							b.tri(tr[0], tr[1], tr[2], mid - core)
	# flakes coming away at the lips
	for i in 9:
		var half := 1.0 if i % 2 == 0 else -1.0
		var a := fposmod(0.08 + i * 0.37 + seed * 0.1, 1.0)
		var k := 1 + i % 3
		var root: Vector3 = spot.call(half, k, 0.86, a)[0]
		var next: Vector3 = spot.call(half, k, 0.97, a)[0]
		var beside: Vector3 = spot.call(half, k, 0.86, a + 0.03)[0]
		var along := (next - root).normalized()
		var wide := (beside - root).normalized()
		var out := wide.cross(along).normalized()
		if out.dot(root - (at.call(0.5 + half * 0.5 * (k - 0.14 + a) / WRAPS, 0.0, -5.0) as Vector3)) < 0.0:
			out = -out
		var g := lerpf(0.8, 1.35, K.hash1(i * 3.7 + seed))
		b.paint(Color(K.hash1(i * 5.1), 0, 0), 1.0)
		C.sheet(b, 5, 3, func(u: float, v: float) -> Vector3:
			var x := (v - 0.5) * 2.0
			# (a torn scrap: broad where it still holds, its free edge ragged and never square)
			var w := 0.0066 * (1.0 - 0.42 * pow(u, 2.2)) * (0.72 + 0.5 * K.hash1(roundi(u * 5.0) * 1.7 + i + (3.0 if v > 0.5 else 0.0))) * g
			var far := 0.0105 * u * (1.0 + 0.35 * sin(x * 2.3 + i * 2.0)) * g
			return root - along * 0.003 + along * far + wide * (x * w + 0.0025 * u * sin(i * 1.9)) + out * (0.0004 + (0.0042 * u * u + 0.0012 * x * x * u + 0.0009 * sin(x * 4.0 + i) * u) * g), Color(K.hash1(i * 5.1), 0, 0), 1.0)
	# crumbs that stayed on it
	for q: Array in [[0.3, 1.2, 0.0034], [0.335, 1.75, 0.0024], [0.62, 1.35, 0.0029], [0.27, 1.55, 0.0021]]:
		var p: Vector3 = at.call(q[0], q[1], 0.9)
		b.group()
		b.paint(Color(0.3, 0, 0), 2.0)
		b.blob(p, 4, 6, func(d: Vector3) -> Vector3: return d * float(q[2]) * (0.8 + 0.4 * K.hash1(d.x * 3.0 + d.y * 7.0 + d.z * 5.0)))
	_cache[side] = b.commit_rigid()
	return _cache[side]


const SHADER := """
uniform vec3 butter; uniform vec3 gold; uniform vec3 brown; uniform vec3 dark;
void fragment() {
	vec3 c;
	float n = n3(rp * 42.0) * 0.5 + n3(rp * 105.0) * 0.32 + n3(rp * 260.0) * 0.18;
	float glow = 0.05;
	if (pt < 0.5) {
		float u = UV.y;
		float h = UV2.y;
		float l = UV2.x;
		vec2 cs = vec2(cos(UV.x * TAU), sin(UV.x * TAU));
		// the dough was pulled round as it was rolled: long streaks that follow the wrap
		float w = fwidth(l);
		float calm = clamp(1.6 - length(fwidth(rp)) * 800.0, 0.25, 1.0);      // (from farther off the lumps broke up into squares)
		float pull = n3(vec3(cs * 2.2, l * 17.0)) * 0.6 + mix(0.5, n3(vec3(cs * 3.4, l * 43.0)), clamp(1.6 - w * 60.0, 0.0, 1.0)) * 0.4;
		// at the lip the layers show as thin leaves lying on each other
		float lip = smoothstep(0.7, 0.95, u);
		float near = clamp(1.7 - w * 45.0, 0.0, 1.0);
		float leafs = mix(0.5, smoothstep(-0.6, 0.8, sin(l * 84.0 + n3(vec3(cs * 3.0, l * 3.0)) * 9.0)), near);
		// the oven browns the outside of the curl more than the inside
		float hot = h * 1.02 + (n - 0.5) * 0.95 + (pull - 0.5) * 0.45 + 0.17 * cos(UV.x * TAU + 0.7) + 0.02;
		c = mix(butter, gold, smoothstep(0.12, 0.62, hot));
		c = mix(c, brown, smoothstep(0.62, 1.12, hot) * 0.9);
		c = mix(c, dark, smoothstep(1.02, 1.5, hot) * 0.62);
		// leaves: pale edges, dark between
		c = mix(c, brown * 0.8, 0.45 * smoothstep(0.6, 0.86, u) * smoothstep(0.2, 0.7, h));
		c = mix(c, mix(brown * 0.75, mix(butter, gold, 0.35), leafs), lip * 0.4);
		// under a lip: buttery, in shadow
		float under = smoothstep(0.2, 0.0, u) * smoothstep(0.75, 0.1, h);
		c *= 1.0 - 0.5 * under;
		if (h < 0.1 && u > 0.5) { c = mix(butter, brown, 0.6) * 0.6; }
		// blisters: small, round, browner than what is round them
		float bl = smoothstep(0.52, 0.92, n3(rp * 150.0)) * smoothstep(0.35, 0.8, h);
		c = mix(c, brown * 0.7, smoothstep(0.1, 0.7, bl) * 0.5);
		c *= 0.9 + 0.2 * n3(rp * 480.0);
		vec3 plain = NORMAL;
		NORMAL = relief(VERTEX, NORMAL, (n * 0.0024 + pull * 0.0007 + bl * 0.0016 + lip * leafs * 0.0005 * near) * calm);
		// egg wash
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, normalize(mix(plain, NORMAL, 0.55)));
		float wash = smoothstep(0.25, 0.8, h);
		c = mix(c, vec3(1.0, 0.86, 0.6), 0.42 * smoothstep(0.72, 0.97, rr.y) * wash);
		ROUGHNESS = mix(0.6, 0.27, wash);
		SPECULAR = 0.5;
	} else if (pt < 1.5) {
		// a flake: thin as paper, light through it
		c = mix(gold, brown, 0.45 + 0.5 * smoothstep(0.35, 0.7, n) - 0.15 * UV.y);
		c = mix(c, butter, 0.3 * smoothstep(0.75, 1.0, UV.y) + 0.2 * smoothstep(0.3, 0.5, abs(UV.x - 0.5)));
		if (!FRONT_FACING) { c = mix(c, butter, 0.4); }
		NORMAL = relief(VERTEX, NORMAL, n * 0.0012);
		ROUGHNESS = 0.45;
		glow = 0.12;
	} else {
		c = mix(butter, gold, 0.3 + 0.6 * n3(rp * 500.0));
		ROUGHNESS = 0.8;
	}
	ALBEDO = lin(c);
	EMISSION = lin(c) * glow;
}
"""
