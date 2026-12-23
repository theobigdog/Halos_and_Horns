# Feather ring: thirty-four white swan feathers laid round a slim gold ring like a laurel wreath, in two rows, all swept the same
# way and curling off it at their tips; gold quills, soft down at the roots, a few barbs come apart, and every fifth feather
# gilded. They lift and settle in a slow wave that runs round the ring.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_feather"
const CROWN_LABEL := "Feather ring"

const R := 0.158
const RR := 0.0046             # half the gold ring's thickness
const N := 34                  # feathers: even ones in the lower row, odd ones in the upper
const LEN := 0.094
const W := 0.0172              # half a feather's width at its widest, for one LEN long

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("FeatherHalo", hull, 0.076, -0.2)
	h[0].set_meta("card_lift", 0.9)   # (its Wardrobe card seen from higher up, or the ring is a thin line: outfit_thumbs.gd card_lift)
	C.put(h[1], "Band", _mesh("band"), C.mat("feather_band", BAND))
	C.put(h[1], "Feathers", _mesh("feathers"), C.mat("feather", SWAY + FEATHER, {"white": "#eeebe4", "cream": "#d8cdbe", "shade": "#8f8276",
			"under": "#b9ada0"}, "diffuse_burley, cull_disabled, alpha_to_coverage")).extra_cull_margin = 0.02
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		if what == "band":
			_band(b)
		else:
			for i in N:
				_feather(b, i)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# The ring, and a collar of gold wire on it wherever a pair of quills is bound on.
static func _band(b) -> void:
	C.torus(b, R, RR, 64, 8, Color.WHITE, 0.0)
	for i in N / 2:
		var a := _angle(i * 2 + 0.5)
		var rows := []
		for q: Array in [[-1.0, 0.8], [-0.62, 1.46], [0.62, 1.46], [1.0, 0.8]]:
			var c := C.radial(a + float(q[0]) * 0.03)
			var row := []
			for j in 8:
				var g := TAU * j / 8
				row.append(c * R + (c * cos(g) + Vector3(0, sin(g), 0)) * RR * float(q[1]))
			rows.append(row)
		b.group()
		b.paint(Color.WHITE, 1.0)
		b.grid(rows, func(p: Vector3) -> Vector3: return p - C.radial(atan2(p.z, p.x)) * R, true)


static func _angle(i: float) -> float:
	return TAU * i / N


# How wide a feather is at u of its length, and where along it a row of points stands (closer together at the tip, which
# rounds off). FEATHER's shader has the same two sums.
static func _wide(u: float) -> float:
	return pow(maxf(sin(PI * clampf(0.11 + 0.89 * pow(u, 1.3), 0.0, 1.0)), 0.0), 0.6)


static func _along(u: float) -> float:
	return 1.0 - pow(1.0 - u, 1.6)


static func _feather(b, i: int) -> void:
	var up := Vector3(0, 1, 0)
	var row := i % 2                                         # 0 the lower row, 1 the upper
	var h1 := K.hash1(i * 3.71 + 0.3)
	var h2 := K.hash1(i * 5.13 + 2.0)
	var h3 := K.hash1(i * 7.77 + 5.0)
	var h4 := K.hash1(i * 2.39 + 8.0)
	var a := _angle(i + 0.3 * (h1 - 0.5))
	var o := C.radial(a)
	var t := C.around(a)
	var k := lerpf(0.84, 1.16, h2) * (1.0 if row == 0 else 0.88)
	# which way it points, and which way its upper face looks: outward as much as up, so it shows from the side too
	var d: Vector3 = (t * 0.84 + o * lerpf(0.36, 0.56, h3) + up * lerpf(-0.1, 0.06, h4)).normalized() if row == 0 \
			else (t * 0.86 + o * lerpf(0.0, 0.2, h3) + up * lerpf(0.3, 0.5, h4)).normalized()
	var n: Vector3 = o * 0.62 + up * 0.78 if row == 0 else o * 0.8 + up * 0.55
	n = (n - d * n.dot(d)).normalized()
	var roll := (h1 - 0.5) * 0.5
	n = n.rotated(d, roll)
	var side := n.cross(d).normalized()
	var len := LEN * k
	var root := o * (R + (0.0035 if row == 0 else 0.001)) + up * (0.0005 if row == 0 else 0.005)
	var gilded := 1.0 if i % 5 == 2 else 0.0
	var col := Color(h2, gilded, float(row))
	var curl := lerpf(0.16, 0.3, h4)
	var hook := lerpf(-0.02, 0.1, h3)
	# a point on it: u along it, x from its quill out (-1..1), fat above it
	var on := func(u: float, x: float, fat: float) -> Vector3:
		var w := W * k * _wide(u) * (0.86 if x < 0.0 else 1.1)
		var bow := len * (curl * pow(u, 2.3) - 0.075 * sin(PI * u))
		var cup := -0.0042 * x * x * _wide(u) * k + 0.0011 * sin(u * 13.0 + h1 * 9.0 + signf(x)) * x * x
		return root + d * len * u + side * (x * w + len * hook * u * u) + n * (bow + cup + fat)
	var v0: int = b.v.size()
	C.sheet(b, 9, 6, func(u: float, v: float) -> Vector3: return on.call(_along(u), (v - 0.5) * 2.0, 0.0), col, 0.0)
	# the quill: bare at its end, where it is bound to the ring, and fine as a hair at the tip
	var path := [C.radial(a - 0.075) * (R + 0.0035 * (1 - row)) + up * (0.0045 * row + 0.0008), root + n * 0.0012]
	for j in 6:
		path.append(on.call(0.1 + 0.84 * j / 5.0, 0.0, 0.0008))
	b.group()
	b.paint(col, 1.0)
	b.round_tube(path, n, 4, func(q: float) -> float: return 0.0023 * (1.0 - 0.78 * q))
	# down: two loose tufts of fine curling wisps over the root
	for j in 14:
		var g := lerpf(-1.25, 1.25, (j % 7) / 6.0) + (K.hash1(i * 4.4 + j) - 0.5) * 0.35
		var l := len * lerpf(0.13, 0.23, K.hash1(i * 8.9 + j * 3.0)) * (1.0 - 0.25 * absf(g))
		var dd := (d * cos(g) + side * sin(g) + n * (0.12 + 0.22 * K.hash1(i * 6.1 + j * 2.0) + 0.2 * (j / 7))).normalized()
		var ds := dd.cross(n).normalized()
		var from := root + d * len * (0.03 + 0.075 * (j / 7)) + n * 0.0012
		var bend := (ds * (K.hash1(i * 9.7 + j * 1.9) - 0.5) * 1.5 + n * 0.12) * l
		b.group()
		b.paint(col, 2.0)
		var w := 0.0021
		var mid := from + dd * l * 0.5 + bend * 0.25
		var v := [b.add(from - ds * w, Vector2(0, 0)), b.add(from + ds * w, Vector2(1, 0)), b.add(mid + ds * w * 0.9, Vector2(1, 0.5)),
				b.add(mid - ds * w * 0.9, Vector2(0, 0.5)), b.add(from + dd * l + bend, Vector2(0.5, 1))]
		for f: Array in [[0, 1, 2], [0, 2, 3], [3, 2, 4]]:
			b.tri(v[f[0]], v[f[1]], v[f[2]], n)
	for q in range(v0, b.v.size()):
		b.uv2[q] = Vector2(a, k)


const BAND := """
void fragment() {
	// gold wire wound round the ring, wound closer and finer on the collars
	float x = pt < 0.5 ? UV.x * 240.0 + UV.y * 2.0 : UV.y * 6.0;
	float far = clamp(1.5 - fwidth(UV.x) * (pt < 0.5 ? 240.0 : 0.0) * 1.5, 0.0, 1.0);
	float wire = abs(fract(x) - 0.5) * 2.0;
	NORMAL = relief(VERTEX, NORMAL, (1.0 - wire * wire) * (pt < 0.5 ? 0.00045 : 0.0004) * far);
	vec3 c = gilt(mirror(INV_VIEW_MATRIX, VIEW, NORMAL));
	c *= mix(1.0, 0.62 + 0.42 * smoothstep(1.0, 0.5, wire), far);
	ALBEDO = lin(c);
	METALLIC = 0.35;
	ROUGHNESS = 0.34;
	EMISSION = lin(c) * 0.12;
}
"""

# How the feathers breathe: each bends up off the ring and settles again, a wave of it running round.
const SWAY := """
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	vec3 o = vec3(cos(UV2.x), 0.0, sin(UV2.x));
	vec3 t = vec3(-o.z, 0.0, o.x);
	vec3 n = vc.b < 0.5 ? o * 0.55 + vec3(0.0, 0.83, 0.0) : o * 0.75 + vec3(0.0, 0.62, 0.0) - t * 0.25;
	vec3 d = vc.b < 0.5 ? t * 0.87 + o * 0.48 : t * 0.88 + o * 0.1 + vec3(0.0, 0.42, 0.0);
	float s = clamp(length(rp - o * 0.158) / 0.09, 0.0, 1.3);
	float lift = 0.0085 * sin(TIME * 0.75 - UV2.x * 2.0 + vc.b * 0.9) + 0.0025 * sin(TIME * 1.3 + vc.r * 40.0);
	VERTEX += n * lift * s * s;
	NORMAL = normalize(NORMAL - d * lift * s * 22.0 * sign(dot(NORMAL, n) + 0.0001));
}
"""

const FEATHER := """
uniform vec3 white; uniform vec3 cream; uniform vec3 shade; uniform vec3 under;
void fragment() {
	vec3 c;
	float gold = vc.g;
	float glow = 0.1;
	float tex = 0.0;                 // the relief of it, 0..1
	int id = int(vc.r * 255.0 + 0.5);
	ROUGHNESS = 0.7;
	SPECULAR = 0.25;
	if (pt > 0.5 && pt < 1.5) {
		// the quill: gold, on every one of them
		gold = 1.0;
		tex = 0.5;
		c = white;
	} else if (pt > 1.5) {
		// down: wisps, darkest where they come out of the quill
		c = mix(shade, white, 0.4 + 0.6 * UV.y);
		tex = 0.5;
		gold *= 0.75;
	} else {
		float u = 1.0 - pow(1.0 - clamp(UV.y, 0.0, 1.0), 1.6);
		float x = (UV.x - 0.5) * 2.0;
		float wide = pow(max(sin(PI * clamp(0.11 + 0.89 * pow(u, 1.3), 0.0, 1.0)), 0.0), 0.6) * (x < 0.0 ? 0.86 : 1.1);
		float ax = abs(x) * wide;                   // out from the quill, in half-widths
		int sd = x > 0.0 ? 1 : 0;
		// along the feather, following the slant of its barbs
		float s = u * 5.5 - ax * 0.95 + 0.16 * ax * ax;
		float fine = s * 15.0;
		float far = clamp(1.4 - fwidth(fine) * 1.6, 0.0, 1.0);        // (from a distance the barbs run together)
		float strand = 1.0 - abs(fract(fine) - 0.5) * 2.0;
		float r1 = rnd(ivec3(int(floor(fine)) + 90, sd + id * 2, 5));
		float lock_ = n3(vec3(s * 3.2, float(sd) * 7.0 + 0.5, float(id) * 1.7));      // barbs cling together in locks
		// a few places where they have come apart (how far this spot is from the nearest gap, and from the edge, in pixels)
		float px = max(fwidth(s), 0.0001);
		float keep = 9.0;
		for (int k = 0; k < 4; k++) {
			float at = 1.0 + 1.0 * float(k) + 0.9 * rnd(ivec3(id, k, 21));
			float on = rnd(ivec3(id, k, 33)) > 0.5 ? 1.0 : 0.0;
			float start = 0.3 + 0.32 * rnd(ivec3(id, k, 41));
			float open = (ax - start) * (0.1 + 0.26 * rnd(ivec3(id, k, 55)));
			if (on == float(sd) && open > 0.0) { keep = min(keep, (abs(s - at + 0.3 * (ax - start)) - open * 0.5) / px + clamp(1.0 - open / px, 0.0, 1.0)); }
		}
		float ragged = 0.16 * smoothstep(0.5, 0.95, lock_) + smoothstep(0.24, 0.03, u) * 0.4 * n3(vec3(s * 9.0, float(sd), float(id)));
		keep = min(keep, (1.0 - ragged - abs(x)) / max(fwidth(x), 0.0001) + 1.0);
		ALPHA = clamp(keep + 0.5, 0.0, 1.0);
		float body = smoothstep(0.0, 0.45, u);
		c = mix(cream, white, 0.2 + 0.8 * smoothstep(0.2, 0.7, lock_));
		c = mix(c, shade, 0.62 * (1.0 - body) + 0.42 * smoothstep(0.24, 0.02, ax) * (1.0 - 0.5 * u));
		// fine lines of shade between the barbs, broader ones between the locks
		float seam = abs(fract(s * 2.6 + 0.4 * lock_) - 0.5) * 2.0;
		c = mix(c, shade, 0.4 * smoothstep(0.8, 1.0, seam) * smoothstep(0.1, 0.5, ax));
		c *= mix(0.94, 0.78 + 0.26 * strand, far);
		tex = mix(0.5, strand, far) * 0.4 + lock_ * 0.9;
		if (!FRONT_FACING) {
			c = mix(c, under, 0.6) * 0.84;
			if (gold > 0.5) { c *= 0.9; }
		}
		BACKLIGHT = vec3(0.16, 0.14, 0.12) * (1.0 - gold);
	}
	// (soft cut-out edges; these three count for the solid parts too, which come out half see-through without them)
	if (pt > 0.5) { ALPHA = 1.0; }
	ALPHA_SCISSOR_THRESHOLD = 0.02;
	ALPHA_ANTIALIASING_EDGE = 0.5;
	ALPHA_TEXTURE_COORDINATE = UV * 0.001;
	NORMAL = relief(VERTEX, NORMAL, tex * mix(0.00034, 0.0004, gold));
	if (gold > 0.5) {
		vec3 g = gilt(mirror(INV_VIEW_MATRIX, VIEW, NORMAL));
		g = pt < 0.5 ? g * (0.62 + 0.32 * tex) : mix(g, vec3(0.74, 0.49, 0.13), 0.55);
		if (!FRONT_FACING) { g = mix(g, vec3(0.8, 0.55, 0.19), 0.45); }
		// the leaf is rubbed off here and there
		c = mix(g, mix(c, vec3(0.62, 0.34, 0.16), 0.5), pt < 0.5 && FRONT_FACING ? 0.4 * smoothstep(0.72, 0.82, n3(rp * 130.0)) : 0.0);
		METALLIC = 0.35;
		ROUGHNESS = 0.5;
		SPECULAR = 0.35;
		glow = 0.13;
	}
	ALBEDO = lin(c);
	EMISSION = lin(c) * glow;
}
"""
