# Geode: a ring of banded chalcedony in its rough brown rind, cracked open along the top and the inside. The break shows the
# bands (cream, gray, one thin line of gold) and the hollow is packed with aquamarine: six-sided crystals of every size,
# leaning every way, deep teal at the roots, clear at the points and lit from within. A slow glint wanders over them.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_geode"
const CROWN_LABEL := "Geode"

const R := 0.158               # the ring's radius
const T := 0.036               # the stone's thickness (radius of its section)
const SEGS := 90

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("GeodeHalo", hull, 0.092, -0.2)
	C.put(h[1], "Stone", _mesh("stone"), C.mat("geode", STONE, {"rind": "#887c72", "rind_dark": "#443d3b", "rind_pale": "#bfb3a2", "cream": "#dcc79d", "gray": "#737c8b",
			"white": "#dedfdc", "smoke": "#a29a98", "teal": "#0c5968", "light": "#53dfe2"}))
	C.put(h[1], "Crystals", _mesh("crystals"), C.mat("geode_crystal", CRYSTAL, {"root": "#044457", "mid": "#1796ae", "clear": "#a4ebee", "light": "#3fe0e6"}))
	# the light in the hollow: soft lights down among the roots, so that it shines out between the crystals
	C.put(h[1], "Light", _mesh("light"), C.glow_mat("geode_light", "#2fdce4", "#c9fbff", 0.2)).extra_cull_margin = 0.05
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		if what == "stone":
			_stone(b)
		elif what == "light":
			for i in 16:
				var ph := TAU * (i + 0.5 * K.hash1(i * 3.9)) / 16.0
				C.glow(b, _p(ph, _hollow(_marks(ph), 0.5) + Vector2(-0.003, 0.013)), lerpf(0.032, 0.046, K.hash1(i * 5.1)), K.hash1(i * 2.7), 0.75)
		else:
			_crystals(b)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# ---- the stone ----

# Noise that closes round the ring: f how many lumps to about a sixth of it.
static func _wob(ph: float, f: float, seed: float) -> float:
	return K.noise2(cos(ph) * f + 40.0 + seed * 7.0, sin(ph) * f + 40.0 + seed * 3.0) - 0.5


# A few sharp bites out of the rims, where a splinter came away.
static func _bite(ph: float, seed: float) -> float:
	var x := fposmod(ph / TAU + seed, 1.0) * 13.0
	var i := floorf(x)
	var at := 0.25 + 0.5 * K.hash1(i * 3.3 + seed * 11.0)
	var w := lerpf(0.2, 0.38, K.hash1(i * 5.9 + seed))
	return maxf(0.0, 1.0 - absf(x - i - at) / w) * K.hash1(i * 7.1 + seed * 5.0)


# The section at ph as Vector2 (out from the ring's middle, up): where the outer break starts and ends, and the inner one.
static func _marks(ph: float) -> Array:
	var swell := 1.0 + 0.3 * _wob(ph, 2.6, 1.0)
	return [Vector2(0.0365 * swell, -0.0085 + 0.02 * _wob(ph, 3.4, 2.0) + 0.013 * _wob(ph, 12.0, 6.0)),
		Vector2(0.0135 + 0.007 * _wob(ph, 5.0, 3.0), 0.026 + 0.016 * _wob(ph, 3.0, 4.0) + 0.009 * _wob(ph, 10.0, 5.0) - 0.013 * _bite(ph, 0.13)),
		Vector2(-0.0245 + 0.005 * _wob(ph, 5.0, 7.0), 0.0025 + 0.01 * _wob(ph, 4.0, 8.0) - 0.006 * _bite(ph, 0.57)),
		Vector2(-0.029 * swell, -0.0165 + 0.012 * _wob(ph, 5.4, 9.0))]


# Down into the hollow from rim to rim: s 0 at the outer one, 1 at the inner.
static func _hollow(m: Array, s: float) -> Vector2:
	var pts := [m[1], Vector2(0.0105, 0.014), Vector2(0.004, 0.001), Vector2(-0.0065, -0.0065), Vector2(-0.0175, -0.0065), m[2]]
	var f := clampf(s, 0.0, 1.0) * 5.0
	var i := mini(int(f), 4)
	return (pts[i] as Vector2).lerp(pts[i + 1], f - i)


static func _p(ph: float, q: Vector2) -> Vector3:
	return C.radial(ph) * (R + q.x) + Vector3(0, q.y, 0)


# part 0 the rind, 1 a broken face, 2 the hollow. UV.x round the ring, UV.y across that surface.
static func _stone(b) -> void:
	var bands := [[], [], [], []]
	for j in SEGS + 1:
		var ph := TAU * (j % SEGS) / SEGS
		var m := _marks(ph)
		var m0: Vector2 = m[0]
		var m1: Vector2 = m[1]
		var m2: Vector2 = m[2]
		var m3: Vector2 = m[3]
		# the rind: from the inner break under the ring to the outer one, knobbly
		var col := []
		var a0 := atan2(m3.y, m3.x) + TAU
		var a1 := atan2(m0.y, m0.x) + TAU
		for i in 11:
			var f := i / 10.0
			var a := lerpf(a0, a1, f)
			var r := lerpf(m3.length(), m0.length(), f)
			r = lerpf(r, T * (1.0 + 0.16 * _wob(ph, 4.0, 10.0 + f * 2.0)), sin(f * PI))
			var knob := K.noise2(cos(ph) * 9.0 + 30.0 + f * 5.0, sin(ph) * 9.0 + 30.0 - f * 4.0) - 0.4
			r += sin(clampf(f * 1.15, 0.0, 1.0) * PI) * (0.0062 * knob)
			col.append(Vector2(cos(a), sin(a) * 0.95) * r)
		bands[0].append(col)
		# the outer break: a broad slope, scooped here and there as broken flint is
		col = []
		for i in 6:
			var f := i / 5.0
			var n := Vector2(m1.y - m0.y, m0.x - m1.x).normalized()
			col.append(m0.lerp(m1, f) + n * sin(f * PI) * (0.0022 + 0.007 * _wob(ph, 7.0, 14.0 + f)))
		bands[1].append(col)
		col = []
		for i in 6:
			col.append(_hollow(m, i / 5.0))
		bands[2].append(col)
		col = []
		for i in 4:
			var f := i / 3.0
			col.append(m2.lerp(m3, f) + Vector2(-0.4, 0.9) * sin(f * PI) * (0.001 + 0.004 * _wob(ph, 8.0, 17.0)))
		bands[3].append(col)
	for k in 4:
		var n: int = bands[k][0].size()
		var rows := []
		var uvs := []
		for i in n:
			var row := []
			var uvr := []
			for j in SEGS + 1:
				row.append(_p(TAU * (j % SEGS) / SEGS, bands[k][j][i]))
				var f := float(i) / (n - 1)
				uvr.append(Vector2(float(j) / SEGS, 1.0 - f if k == 3 else f))
			rows.append(row)
			uvs.append(uvr)
		b.group()
		b.paint(Color.WHITE, [0.0, 1.0, 2.0, 1.0][k])
		# (outward is away from the stone's own middle: the hollow's looks up and in)
		b.grid(rows, (func(p: Vector3) -> Vector3: return C.radial(atan2(p.z, p.x)) * -0.3 + Vector3.UP) if k == 2 or k == 3
				else (func(p: Vector3) -> Vector3: return p - _p(atan2(p.z, p.x), Vector2(-0.004, -0.004))), false, uvs)


# ---- the crystals ----

static func _crystals(b) -> void:
	# the great ones stand in clumps, medium ones round them, small ones everywhere, a crust of points along both rims
	for i in 48:
		var clump := i % 8
		var ph := TAU * (clump + 0.55 * (K.hash1(clump * 3.7) - 0.5)) / 8.0 + (K.hash1(i * 5.3 + 0.2) - 0.5) * 0.42
		var big := 1.0 if i < 8 else lerpf(0.5, 0.82, K.hash1(i * 2.1 + 0.6))
		var l := (lerpf(0.05, 0.062, K.hash1(clump * 1.3 + 0.4)) + 0.024 * float(clump % 3 == 0)) * big
		_grow(b, ph, lerpf(0.26, 0.7, K.hash1(i * 7.7 + 0.1)), l, l * lerpf(0.13, 0.175, K.hash1(i * 4.9)), 0.42, i)
	for i in 110:
		var ph := TAU * (i + 0.8 * K.hash1(i * 1.9 + 0.5)) / 110.0
		var l := lerpf(0.02, 0.04, pow(K.hash1(i * 3.1 + 0.8), 1.4))
		_grow(b, ph, lerpf(0.16, 0.9, fposmod(i * 0.618 + 0.1 * K.hash1(i * 6.7), 1.0)), l, l * lerpf(0.17, 0.25, K.hash1(i * 8.3)), 0.5, 100 + i)
	for i in 150:
		var ph := TAU * (i + 0.7 * K.hash1(i * 2.7 + 0.3)) / 150.0
		var l := lerpf(0.009, 0.017, K.hash1(i * 4.3 + 0.9))
		var s := lerpf(0.03, 0.17, K.hash1(i * 9.1)) if i % 2 == 0 else lerpf(0.86, 0.98, K.hash1(i * 9.7))
		_grow(b, ph, s, l, l * 0.3, 0.45, 300 + i, true)


# One crystal: rooted in the hollow at s (rim to rim), l long, r thick; a six-sided prism whose point leans to one side, or
# (point) only the point of one. Every face lies flat by itself. UV across the face and up it; UV2.x 0 root .. 1 tip, UV2.y
# 1 on a three-cornered face; its color: the face's own number, the crystal's, how big it is.
static func _grow(b, ph: float, s: float, l: float, r: float, stray: float, id: int, point := false) -> void:
	var m := _marks(ph)
	var q := _hollow(m, s)
	var d2 := (_hollow(m, s + 0.06) - _hollow(m, s - 0.06)).normalized()
	var n := Vector2(d2.y, -d2.x)                # out of the hollow's wall
	if n.dot(Vector2(-0.35, 0.94)) < 0.0:
		n = -n
	n = n.lerp(Vector2(-0.3, 0.95), 0.5).normalized()
	var h1 := K.hash1(id * 3.17 + 0.31) - 0.5
	var h2 := K.hash1(id * 5.71 + 0.77) - 0.5
	var dir := (C.radial(ph) * (n.x + h1 * stray) + Vector3(0, n.y, 0) + C.around(ph) * h2 * 2.0 * stray).normalized()
	var root := _p(ph, q) - dir * minf(l * 0.12, 0.004)
	var u := dir.cross(C.around(ph + h1)).normalized()
	var w := dir.cross(u).normalized()
	var turn := K.hash1(id * 7.3) * TAU
	var tip := root + dir * l + (u * h1 + w * h2) * r * 0.9
	var lo := []
	var hi := []
	for j in 6:
		var a := turn + TAU * j / 6.0
		# (a real one's sides aren't all the same width, and its shoulders sit at different heights)
		var side := u * cos(a) * 1.12 + w * sin(a) * 0.9
		lo.append(root + side * r * 0.86)
		hi.append(root + side * r + dir * l * lerpf(0.62, 0.8, K.hash1(id * 1.7 + j * 2.9)))
	var cn := K.hash1(id * 11.3 + 0.2)
	var big := clampf(l / 0.05, 0.0, 1.0)
	var mid := root + dir * l * 0.4
	for j in 6:
		var k := (j + 1) % 6
		b.group()
		b.paint(Color(K.hash1(id * 13.0 + j * 1.7), cn, big), 0.0)
		if point:
			b.tri(b.add(lo[j], Vector2(0, 0), Vector2(0.45, 1)), b.add(lo[k], Vector2(1, 0), Vector2(0.45, 1)), b.add(tip, Vector2(0.5, 1), Vector2(1, 1)),
					(lo[j] as Vector3) + lo[k] - root * 2.0)
			continue
		var out: Vector3 = (lo[j] as Vector3) + lo[k] + hi[j] + hi[k] - mid * 4.0
		var t0 := ((hi[j] as Vector3) - root).dot(dir) / l
		var t1 := ((hi[k] as Vector3) - root).dot(dir) / l
		var v := [b.add(lo[j], Vector2(0, 0), Vector2(0, 0)), b.add(lo[k], Vector2(1, 0), Vector2(0, 0)), b.add(hi[k], Vector2(1, 1), Vector2(t1, 0)), b.add(hi[j], Vector2(0, 1), Vector2(t0, 0))]
		b.tri(v[0], v[1], v[2], out)
		b.tri(v[0], v[2], v[3], out)
		b.group()
		b.paint(Color(K.hash1(id * 17.0 + j * 2.3 + 0.5), cn, big), 0.0)
		b.tri(b.add(hi[j], Vector2(0, 0), Vector2(t0, 1)), b.add(hi[k], Vector2(1, 0), Vector2(t1, 1)), b.add(tip, Vector2(0.5, 1), Vector2(1, 1)), out)


# ---------------- shaders ----------------

const STONE := """
uniform vec3 rind; uniform vec3 rind_dark; uniform vec3 rind_pale; uniform vec3 cream; uniform vec3 gray; uniform vec3 white; uniform vec3 smoke; uniform vec3 teal; uniform vec3 light;
// the stone's layers: d 0 at the rind .. 1 at the hollow
vec3 bands(float d) {
	vec3 c = mix(rind * 0.9, cream, smoothstep(0.015, 0.075, d));
	c = mix(c, smoke, smoothstep(0.14, 0.2, d));
	c = mix(c, white, smoothstep(0.24, 0.27, d));
	c = mix(c, gray, smoothstep(0.31, 0.37, d) * 0.9);
	c = mix(c, cream, smoothstep(0.455, 0.48, d));
	c = mix(c, white, smoothstep(0.56, 0.62, d));
	c = mix(c, gray * 0.95, smoothstep(0.7, 0.735, d) * smoothstep(0.8, 0.77, d));
	c = mix(c, mix(white, light, 0.45), smoothstep(0.83, 0.97, d));
	return c;
}
varying mat3 to_view;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	to_view = mat3(MODELVIEW_MATRIX);
}
// the rind's lumps and pits (m)
float knobs(vec3 p, float calm) { return n3(p * 70.0) * 0.0022 + (n3(p * 190.0 + 3.0) * 0.0009 - smoothstep(0.32, 0.14, n3(p * 240.0 + 11.0)) * 0.0007) * calm; }
void fragment() {
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float px = fwidth(rp.x) + fwidth(rp.y) + fwidth(rp.z);
	vec3 c;
	float glow = 0.05;
	float rough = 0.8;
	float spec = 0.3;
	vec3 more = vec3(0.0);
	if (pt < 0.5) {
		// the rind: knobbly, pitted, dust in the hollows and worn pale on the knobs
		float a = n3(rp * 70.0);
		float g = n3(rp * 190.0 + 3.0);
		float f = n3(rp * 460.0);
		float pit = smoothstep(0.3, 0.16, n3(rp * 240.0 + 11.0));
		float calm = clamp(1.4 - px * 260.0, 0.0, 1.0);
		float h = a * 0.55 + g * 0.3 + f * 0.15;
		c = mix(rind_dark, rind, smoothstep(0.24, 0.5, h));
		c = mix(c, rind_pale, smoothstep(0.5, 0.74, h) * 0.85);
		c = mix(c, rind_dark, pit * 0.75 * calm);
		c = mix(c, vec3(0.5, 0.37, 0.26), 0.32 * smoothstep(0.5, 0.75, n3(rp * 38.0 + 9.0)));
		// where it has flaked away the layers show through, running on round the ring (never ring inside ring, which made eyes, and no
		// hard edge, which made signs)
		float bare = n3(rp * vec3(15.0, 26.0, 15.0) + 2.0) * 0.78 + n3(rp * 62.0 + 8.0) * 0.22;
		float on = smoothstep(0.52, 0.63, bare);
		float lay = UV.y * 1.7 + n3(rp * 20.0 + 5.0) * 0.8 + n3(rp * 60.0) * 0.12;
		lay = 0.1 + 0.68 * abs(fract(lay) * 2.0 - 1.0);
		vec3 b = bands(lay);
		b = mix(b, cream, 0.45) * (0.84 + 0.16 * g);
		c = mix(c, b, on * 0.9);
		rough = mix(0.8, 0.42, on);
		// (measured in the stone itself: taken from the screen's pixels it broke up into little squares)
		float k0 = knobs(rp, calm);
		float st = 0.0006;
		vec3 climb = vec3(knobs(rp + vec3(st, 0.0, 0.0), calm), knobs(rp + vec3(0.0, st, 0.0), calm), knobs(rp + vec3(0.0, 0.0, st), calm)) - k0;
		climb = to_view * climb / (st * length(to_view[0])) * (1.0 - 0.85 * on);
		NORMAL = normalize(NORMAL - climb + NORMAL * dot(climb, NORMAL));
		glow = 0.09;
		// near the break it thins and pales
		c = mix(c, cream * 0.86, 0.6 * smoothstep(0.93, 1.0, UV.y + (g - 0.5) * 0.06));
	} else if (pt < 1.5) {
		// a broken face: the bands, laid down one inside the other, wavering together
		float warp = (n3(rp * 24.0) - 0.5) * 0.2 + (n3(rp * 75.0 + 4.0) - 0.5) * 0.07;
		float d = clamp(UV.y + warp * smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.85, UV.y), 0.0, 1.0);
		float e = fwidth(d) + 0.002;
		c = bands(d);
		// hair-fine lines inside every band
		float ln = 0.5 + 0.5 * sin(d * 175.0 + n3(rp * 30.0) * 5.0);
		c *= 1.0 - 0.13 * ln * clamp(1.6 - e * 90.0, 0.0, 1.0);
		c *= 0.93 + 0.1 * n3(rp * 130.0);
		// clearer and cloudier stretches, going right across them
		c *= 0.84 + 0.26 * n3(vec3(UV.x * 90.0, UV.y * 1.6, 3.0));
		// the one thin line of gold
		float au = smoothstep(0.027 + e * 0.5, 0.027 - e * 0.5, abs(d - 0.415));
		NORMAL = relief(VERTEX, NORMAL, n3(rp * 46.0) * 0.0016 + n3(rp * 150.0) * 0.0003);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c = mix(c, vec3(0.97), 0.28 * smoothstep(0.78, 0.94, rr.y));
		rough = 0.42;
		spec = 0.4;
		c *= 0.9;
		// the light in the hollow comes through the last of it
		more = lin(light) * 0.3 * smoothstep(0.72, 1.0, d);
		if (au > 0.0) {
			c = mix(c, gilt(rr), au);
			more += lin(gilt(rr)) * 0.16 * au;
		}
		glow = 0.07;
	} else {
		// the hollow between the roots: deep teal, small sparkling points
		float k = n3(rp * 330.0);
		c = mix(teal * 0.6, light, 0.55 * smoothstep(0.45, 0.85, k));
		NORMAL = relief(VERTEX, NORMAL, k * 0.0012);
		rough = 0.25;
		glow = 0.45;
	}
	ALBEDO = lin(c) * 0.74;
	EMISSION = lin(c) * glow + more;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
"""

const CRYSTAL := """
uniform vec3 root; uniform vec3 mid; uniform vec3 clear; uniform vec3 light;
varying vec3 eye;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX;
}
void fragment() {
	float t = UV2.x;
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// what each face throws back: a piece of sky or of the dark, its own
	float room = n3(rr * 2.2 + vc.r * 19.0);
	float lit = room * 0.7 + 0.3 * smoothstep(-0.6, 0.9, rr.y);
	// deep at the root, clear at the point; the big ones stay deep for longer
	float up = clamp(t * 1.12 - 0.1 + (lit - 0.5) * 0.42 + (vc.g - 0.5) * 0.16, 0.0, 1.0);
	vec3 c = mix(root, mid, smoothstep(0.1, 0.66, up));
	c = mix(c, clear, smoothstep(0.62, 1.05, up));
	// inside it: veils and cracks, seen at a depth (they slide against the faces as you walk by)
	vec3 in_ = rp - normalize(eye) * 0.006 * (0.6 + vc.b);
	float v1 = n3(in_ * vec3(150.0, 110.0, 150.0) + vc.g * 40.0);
	float veil = pow(max(1.0 - abs(2.0 * v1 - 1.0), 0.0), 7.0);
	float cloud = n3(in_ * 95.0 + vc.g * 9.0 + 5.0);
	float near = clamp(1.5 - fwidth(rp.x * 150.0) - fwidth(rp.y * 150.0) - fwidth(rp.z * 150.0), 0.0, 1.0);
	c = mix(c, clear, veil * 0.4 * near * (0.35 + 0.65 * vc.b));
	c *= 0.86 + 0.28 * cloud;
	// the faces' edges catch the light
	bool three = UV2.y > 0.5;
	float across = three ? min(UV.x - UV.y * 0.5, 1.0 - UV.y * 0.5 - UV.x) : min(UV.x, 1.0 - UV.x);
	float ew = fwidth(UV.x);
	float edge = smoothstep(0.1 + ew * 0.4, 0.02, across) * clamp(1.4 - ew * 2.2, 0.0, 1.0);
	float shoulder = (three ? smoothstep(0.1, 0.0, UV.y) : smoothstep(0.93, 1.0, UV.y)) * clamp(1.4 - ew * 2.2, 0.0, 1.0);
	c = mix(c, mix(clear, vec3(1.0), 0.4), max(edge, shoulder * 0.7) * mix(0.2, 0.52, t));
	// whole faces flash white when they find the sky
	float flash = smoothstep(0.66, 0.8, lit);
	c = mix(c, vec3(0.94, 1.0, 1.0), flash * 0.42);
	c = mix(c, light, 0.3 * pow(1.0 - face, 2.5));
	// the glint: three slow lights going round, each crystal answering in its own time
	float ph = atan(rp.z, rp.x);
	float w = pow(0.5 + 0.5 * cos(ph * 3.0 - TIME * 0.42), 5.0);
	float own = pow(0.5 + 0.5 * sin(TIME * 0.65 + vc.g * 41.0), 5.0);
	float glint = w * own * (0.35 + 0.65 * smoothstep(0.35, 0.8, fract(vc.r * 5.3 + vc.g * 3.1)));
	ALBEDO = lin(c) * 0.52;
	// lit from within: strongest low down where the light sits among the roots
	float inner = smoothstep(0.0, 0.22, t) * smoothstep(0.95, 0.3, t);
	EMISSION = lin(c) * 0.26 + lin(light) * (0.05 + 0.3 * inner * (0.6 + 0.6 * cloud)) + vec3(0.8, 1.0, 1.0) * glint * 0.95;
	// (a glossier face throws the whole sun back at once)
	ROUGHNESS = 0.26;
	SPECULAR = 0.45;
}
"""
