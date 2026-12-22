# Honeycomb: a standing ring of real six-sided cells three rows deep, its top edge broken off unevenly; some cells brim with
# amber honey, some are capped with pale wax, some are empty. Honey hangs from the bottom in long drops, and four fat
# striped bees fly slowly round it.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_honeycomb"
const CROWN_LABEL := "Honeycomb"

const R := 0.156
const N := 26                  # cells round it
const D := 0.0105              # half the comb's thickness
# the bees: [where round the ring, how far out, how high]
const BEES := [[0.75, 0.196, 0.058], [2.3, 0.2, 0.018], [3.85, 0.19, 0.075], [5.35, 0.202, 0.034]]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("HoneycombHalo", hull, 0.118, -0.16)
	C.put(h[1], "Comb", _mesh("comb"), C.mat("honeycomb", COMB, {"wax": "#d98f22", "deep": "#6e3508", "cap": "#efc375", "honey": "#ffa312", "amber": "#a84400"}))
	C.put(h[1], "Bees", _mesh("bees"), C.mat("honeycomb_bees", FLY + BEE, {"yellow": "#ffc02e", "black": "#22160f", "fuzz": "#e09a2a"})).extra_cull_margin = 0.05
	C.put(h[1], "Wings", _mesh("wings"), C.mat("honeycomb_wings", FLY + WING, {}, "blend_mix, cull_disabled, depth_draw_never")).extra_cull_margin = 0.05
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		match what:
			"comb":
				_comb(b)
			_:
				for i in BEES.size():
					_bee(b, i, what == "wings")
		_cache[what] = b.commit_rigid()
	return _cache[what]


# ---- the comb ----

static func _has(row: int, col: int) -> bool:
	if row < 0 or row > 2:
		return false
	if row == 1:
		return true
	var c := posmod(col, N)
	var h := K.hash1(c * 2.17 + row * 31.0 + 4.0)
	var run := 0.5 + 0.5 * sin(c * TAU / N * 3.0 + row * 2.0)      # (they break off in stretches, not one by one)
	return h * 0.45 + run * 0.55 > (0.44 if row == 2 else 0.16)


static func _comb(b) -> void:
	var w := TAU * R / N
	var rh := w / sqrt(3.0)
	var at := func(x: float, y: float, d: float) -> Vector3: return C.radial(x / R) * (R + d) + Vector3(0, y, 0)
	for row in 3:
		for col in N:
			if not _has(row, col):
				continue
			var odd := row % 2
			var cx := (col + 0.5 * odd) * w
			var cy := (row - 1) * rh * 1.5
			var near := [[row + 1, col + odd], [row + 1, col - 1 + odd], [row, col - 1], [row - 1, col - 1 + odd], [row - 1, col + odd], [row, col + 1]]
			var hs := K.hash1(row * 17.0 + col * 5.3 + 1.0)
			var kind := 2 if hs < 0.5 else (3 if hs < 0.78 else 4)      # honey, capped, empty
			var deep: float = {2: 0.0055, 3: 0.0092, 4: 0.0008}[kind]
			var bulge: float = {2: 0.003, 3: 0.0024, 4: 0.0}[kind]
			var tone := K.hash1(row * 7.0 + col * 3.1)
			for sd: float in [1.0, -1.0]:
				var rim := []
				var wall := []
				var fill := []
				for k in 6:
					var a := deg_to_rad(30.0 + 60.0 * k)
					var o := Vector2(cos(a), sin(a)) * rh
					rim.append([at.call(cx + o.x, cy + o.y, sd * D), at.call(cx + o.x * 0.89, cy + o.y * 0.89, sd * (D + 0.0014)), at.call(cx + o.x * 0.79, cy + o.y * 0.79, sd * D * 0.96)])
					wall.append([rim[k][2], at.call(cx + o.x * 0.75, cy + o.y * 0.75, sd * deep)])
					fill.append(at.call(cx + o.x * 0.755, cy + o.y * 0.755, sd * deep))
				var mid: Vector3 = at.call(cx, cy, sd * deep)
				var out: Vector3 = C.radial(cx / R) * sd
				b.group()
				b.paint(Color(tone, 0, 0), 0.0)
				var ids := []
				for k in 6:
					ids.append([b.add(rim[k][0], Vector2(k / 6.0, 0)), b.add(rim[k][1], Vector2(k / 6.0, 0.5)), b.add(rim[k][2], Vector2(k / 6.0, 1))])
				for k in 6:
					var k2 := (k + 1) % 6
					for q in 2:
						b.tri(ids[k][q], ids[k2][q], ids[k2][q + 1], out)
						b.tri(ids[k][q], ids[k2][q + 1], ids[k][q + 1], out)
				b.paint(Color(tone, 0, 0), 1.0)
				for k in 6:
					var k2 := (k + 1) % 6
					b.group()
					var v := [b.add(wall[k][0], Vector2(0, 0)), b.add(wall[k2][0], Vector2(1, 0)), b.add(wall[k2][1], Vector2(1, 1)), b.add(wall[k][1], Vector2(0, 1))]
					var inward: Vector3 = mid - ((wall[k][1] as Vector3) + (wall[k2][1] as Vector3)) * 0.5
					b.tri(v[0], v[1], v[2], inward)
					b.tri(v[0], v[2], v[3], inward)
				b.group()
				b.paint(Color(tone, 0, 0), float(kind))
				var m: int = b.add(mid + out * bulge, Vector2(0.5, 0.0))
				var ring := []
				for k in 6:
					ring.append(b.add(fill[k], Vector2(0.5, 1.0)))
				for k in 6:
					b.tri(m, ring[k], ring[(k + 1) % 6], out)
			# where the comb ends, its edge is closed
			for k in 6:
				if _has(near[k][0], near[k][1]):
					continue
				var a := deg_to_rad(30.0 + 60.0 * k)
				var a2 := deg_to_rad(90.0 + 60.0 * k)
				var o := Vector2(cos(a), sin(a)) * rh
				var o2 := Vector2(cos(a2), sin(a2)) * rh
				b.group()
				b.paint(Color(tone, 0, 0), 0.0)
				var v := [b.add(at.call(cx + o.x, cy + o.y, D), Vector2(0, 0.2)), b.add(at.call(cx + o2.x, cy + o2.y, D), Vector2(1, 0.2)),
						b.add(at.call(cx + o2.x, cy + o2.y, -D), Vector2(1, 0.8)), b.add(at.call(cx + o.x, cy + o.y, -D), Vector2(0, 0.8))]
				var dir: Vector3 = at.call(cx + o.x + o2.x, cy + o.y + o2.y, 0.0) - at.call(cx, cy, 0.0)
				b.tri(v[0], v[1], v[2], dir)
				b.tri(v[0], v[2], v[3], dir)
	# honey running out of the bottom cells and hanging in drops
	for i in 8:
		var col := roundi(i * N / 8.0 + 1.3 * K.hash1(i * 3.3))
		if not _has(0, col):
			col += 1
		var x := (col + 0.0) * w
		var y0 := -rh * 1.5 - (rh * 0.55 if _has(0, col) else -rh * 0.4)
		var len := lerpf(0.026, 0.062, K.hash1(i * 5.7 + 2.0))
		var path := []
		for j in 15:
			var t := j / 9.0 * 0.72 if j < 9 else 0.72 + (j - 8) / 6.0 * 0.28
			path.append(at.call(x, y0 - len * t + 0.012 * (1.0 - t), D * (1.0 - 0.6 * t)))
		b.group()
		b.paint(Color(K.hash1(i * 1.9), 0, 0), 5.0)
		b.round_tube(path, C.radial(x / R), 7, func(q: float) -> float:
			var j := roundi(q * 14.0)
			var t := j / 9.0 * 0.72 if j < 9 else 0.72 + (j - 8) / 6.0 * 0.28
			# thin where it stretches, a round bead at its end (in real lengths, so short drips and long ones have the same drop)
			var y := (1.0 - t) * len
			var bead := sqrt(maxf(1.0 - pow((y - 0.0062) / 0.0063, 2.0), 0.0)) * 0.0058 if y < 0.0125 else 0.0
			var neck := lerpf(0.0064, 0.0017, smoothstep(0.0, 0.4, t)) + 0.0022 * smoothstep(0.024, 0.0105, y)
			return maxf(bead, neck if y > 0.0085 else 0.0004))


# ---- the bees ----

static func _bee(b, i: int, wings: bool) -> void:
	var a: float = BEES[i][0]
	var c: Vector3 = C.radial(a) * float(BEES[i][1]) + Vector3(0, BEES[i][2], 0)
	var f := C.around(a)
	var s := C.radial(a)
	var u := Vector3(0, 1, 0)
	f = (f + u * 0.18).normalized()
	u = s.cross(f).normalized() * signf(s.cross(f).y)
	var k := 1.12
	var ph := i / 4.0
	var egg := func(mid: Vector3, long: float, tall: float, wide: float, part: float, lat: int, lon: int) -> void:
		b.group()
		b.paint(Color(ph, 0, 0), part)
		b.blob(mid, lat, lon, func(d: Vector3) -> Vector3: return (f * d.y * long + u * d.x * tall + s * d.z * wide) * k)
	if wings:
		for sd: float in [1.0, -1.0]:
			for hind in 2:
				var len := (0.0165 if hind else 0.025) * k
				var wd := (0.0058 if hind else 0.0085) * k
				var d := (s * sd * 0.82 + u * (0.62 if hind == 0 else 0.42) - f * (0.3 if hind == 0 else 0.75)).normalized()
				var side := (f - d * f.dot(d)).normalized()
				var root := c + (u * 0.0052 + s * sd * 0.0022 + f * (0.0035 if hind == 0 else 0.0)) * k
				b.use(["head"])
				b.paint(Color(ph, 0, 0), 0.0)
				C.sheet(b, 4, 3, func(p: float, q: float) -> Vector3:
					var w := wd * pow(sin(PI * clampf(0.05 + 0.87 * pow(p, 1.25), 0.0, 1.0)), 0.7)
					return root + d * len * p + side * (q - 0.5) * 2.0 * w, Color(ph, 0, 0), 0.0)
		return
	egg.call(c - (f * 0.0105 + u * 0.0016) * k, 0.0118, 0.0074, 0.0078, 1.0, 8, 8)
	egg.call(c + f * 0.0025 * k, 0.0068, 0.0066, 0.0068, 2.0, 5, 8)
	egg.call(c + (f * 0.0105 - u * 0.0008) * k, 0.0044, 0.0048, 0.0054, 3.0, 5, 7)
	for sd: float in [1.0, -1.0]:
		egg.call(c + (f * 0.0118 + s * sd * 0.0042) * k, 0.0027, 0.0031, 0.002, 4.0, 4, 5)
		b.group()
		b.paint(Color(ph, 0, 0), 3.0)
		var h := c + (f * 0.0138 + u * 0.003 + s * sd * 0.0016) * k
		b.round_tube([h, h + (f * 0.003 + u * 0.0038 + s * sd * 0.002) * k, h + (f * 0.0075 + u * 0.004 + s * sd * 0.0042) * k], u, 3, func(_t: float) -> float: return 0.0006)
		# three folded legs a side
		for l in 3:
			var p := c + (f * (0.0055 - 0.004 * l) - u * 0.0052 + s * sd * 0.003) * k
			b.group()
			b.paint(Color(ph, 0, 0), 3.0)
			b.round_tube([p, p + (s * sd * 0.0035 - u * 0.0022) * k, p + (s * sd * 0.003 - u * 0.0072 - f * 0.002) * k], f, 3, func(t: float) -> float: return 0.00085 - 0.0004 * t)
	b.group()
	b.paint(Color(ph, 0, 0), 3.0)
	b.round_tube([c - (f * 0.0212 + u * 0.002) * k, c - (f * 0.0262 + u * 0.0032) * k], u, 4, func(t: float) -> float: return 0.0011 * (1.0 - 0.9 * t))


const COMB := """
uniform vec3 wax; uniform vec3 deep; uniform vec3 cap; uniform vec3 honey; uniform vec3 amber;
void fragment() {
	float n = n3(rp * 90.0) * 0.6 + n3(rp * 260.0) * 0.4;
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c;
	float glow = 0.1;
	if (pt < 0.5) {
		c = mix(wax, cap, 0.35 * vc.r + 0.3 * smoothstep(0.3, 0.7, 0.5 - abs(UV.y - 0.5)));
		c = mix(c, deep, 0.6 * smoothstep(0.16, 0.0, UV.y) + 0.25 * smoothstep(0.75, 1.0, UV.y));
		NORMAL = relief(VERTEX, NORMAL, n * 0.0014);
		ROUGHNESS = 0.48;
		SPECULAR = 0.4;
	} else if (pt < 1.5) {
		c = mix(wax, deep, 0.25 + 0.65 * UV.y);
		ROUGHNESS = 0.5;
	} else if (pt < 2.5 || pt > 4.5) {
		// honey: lit through at its edges, darker in the thick of it
		c = mix(amber, honey, clamp(pow(1.0 - face, 0.8) * 0.7 + 0.35 * vc.r + 0.1 + 0.35 * (1.0 - UV.y) * step(pt, 2.5), 0.0, 1.0));
		if (pt > 4.5) { c = mix(c, honey, 0.4); }
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c = mix(c, vec3(1.0, 0.95, 0.74), 0.55 * smoothstep(0.72, 0.9, rr.y));
		ROUGHNESS = 0.08;
		SPECULAR = 0.7;
		glow = 0.34;
	} else if (pt < 3.5) {
		c = mix(cap, wax, 0.3 * n + 0.45 * UV.y);
		NORMAL = relief(VERTEX, NORMAL, n * 0.0022);
		ROUGHNESS = 0.6;
	} else {
		c = deep * (0.55 + 0.3 * n);
		ROUGHNESS = 0.7;
		glow = 0.04;
	}
	c *= 0.9 + 0.2 * n;
	ALBEDO = lin(c);
	EMISSION = lin(c) * glow;
}
"""

# How a bee flies: round the ring, bobbing, drifting in and out. The body and the wings both use it.
const FLY := """
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	float ph = vc.r * TAU;
	VERTEX.xz *= 1.0 + 0.035 * sin(TIME * 0.8 + ph * 2.0);
	VERTEX.y += 0.007 * sin(TIME * 1.5 + ph * 3.0) + 0.004 * sin(TIME * 0.6 + ph);
	spin(VERTEX, NORMAL, TIME * 0.28);
}
"""

const BEE := """
uniform vec3 yellow; uniform vec3 black; uniform vec3 fuzz;
void fragment() {
	vec3 c = black;
	float n = n3(rp * 900.0);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ROUGHNESS = 0.38;
	if (pt < 1.5) {
		float s = UV.y * 3.6 + 0.2;
		float band = smoothstep(0.42, 0.5, abs(fract(s) - 0.5) + 0.22);
		c = mix(black, yellow, band * smoothstep(0.08, 0.16, UV.y));
	} else if (pt < 2.5) {
		c = mix(fuzz, yellow, n);
		c = mix(c, black, 0.6 * smoothstep(0.42, 0.62, UV.y) * smoothstep(0.85, 0.7, UV.y));
		c += f * 0.25;
		ROUGHNESS = 0.9;
		NORMAL = relief(VERTEX, NORMAL, n * 0.0009);
	} else if (pt > 3.5) {
		c = vec3(0.05, 0.03, 0.04);
		ROUGHNESS = 0.08;
		SPECULAR = 0.8;
	}
	ALBEDO = lin(c);
	EMISSION = lin(c) * 0.12;
}
"""

const WING := """
void fragment() {
	// clear wings with darker veins
	float v = UV.x;
	float vein = max(smoothstep(0.09, 0.02, abs(v - 0.3)), smoothstep(0.08, 0.02, abs(v - 0.62 + 0.18 * UV.y)));
	vein = max(vein, smoothstep(0.12, 0.02, min(v, 1.0 - v)));
	vein = max(vein, smoothstep(0.05, 0.01, abs(UV.y - 0.62)) * 0.8);
	ALBEDO = lin(mix(vec3(0.92, 0.96, 1.0), vec3(0.45, 0.36, 0.26), vein));
	EMISSION = ALBEDO * 0.25;
	ALPHA = mix(0.42, 0.85, vein);
	ROUGHNESS = 0.15;
	SPECULAR = 0.6;
}
"""
