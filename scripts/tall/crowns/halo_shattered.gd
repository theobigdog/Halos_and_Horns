# Shattered halo: a heavy old gold ring, carved all round with ovals between two raised rims, that broke into fifteen pieces
# and is held together by its own light. Every break is one jagged surface used by both pieces beside it, so they would still
# fit. The break faces are bright rough crystal, cracks run from them into the gold with light in them, and chips and
# glowing dust hang in the gaps. The pieces breathe slowly apart and together round a thin circle of light.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_shattered"
const CROWN_LABEL := "Shattered halo"

const R := 0.158
const GAP := 0.0064            # half the space at a break, before the pieces drift
# how long each piece is, as shares of the ring
const LONG := [1.0, 0.62, 1.25, 0.85, 1.4, 0.55, 1.05, 0.8, 1.3, 0.7, 1.15, 0.5, 1.2, 0.9, 1.1]
# the ring's section, (out, up), from the middle of its outer face over the top to the middle of its inner one
const HALF := [Vector2(0.0128, 0.0), Vector2(0.0117, 0.0078), Vector2(0.0136, 0.0092), Vector2(0.0133, 0.0122), Vector2(0.0104, 0.0142), Vector2(0.0070, 0.0132),
		Vector2(-0.0020, 0.0124), Vector2(-0.0088, 0.0082), Vector2(-0.0114, 0.0)]
# where a new face of the section begins (an edge stays crisp there)
const CREASES := [1, 5, 11, 15]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("ShatteredHalo", hull, 0.085, -0.17)
	h[0].set_meta("card_lift", 0.85)   # (its Wardrobe card seen from higher up, or the ring is a thin line: outfit_thumbs.gd card_lift)
	var cols := {"white": "#fffaf0", "warm": "#ffc65a", "amber": "#ff8f1f", "cool": "#cfe6ff", "dark": "#3a1f07"}
	C.put(h[1], "Shards", _mesh("shards"), C.mat("shattered", _middles() + DRIFT + GOLD, cols)).extra_cull_margin = 0.03
	C.put(h[1], "Thread", _mesh("thread"), C.mat("shattered_thread", THREAD, cols, "unshaded, shadows_disabled"))
	C.put(h[1], "GlowBreaks", _mesh("breaks"), C.glow_mat("shattered_breaks", "#ffa62e", "#fff0c4", 0.16)).extra_cull_margin = 0.06
	C.put(h[1], "GlowDust", _mesh("dust"), C.mat("shattered_dust", C.GLOW.replace("mat3 inv", DUST + "\n\tmat3 inv"), {"tint": "#ffb03a", "core": "#fff3cf", "breathe": 0.35},
			"unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled")).extra_cull_margin = 0.03
	return h[0]


# The breaks' angles, one more than there are pieces (the last is the first again).
static func breaks() -> Array:
	var sum := 0.0
	for x: float in LONG:
		sum += x
	var out := [0.35]
	for x: float in LONG:
		out.append(float(out[-1]) + TAU * x / sum)
	return out


# The angle of each piece's middle, and half its length, written into the shader.
static func _middles() -> String:
	var br := breaks()
	var m := []
	var w := []
	for i in LONG.size():
		m.append("%.6f" % ((float(br[i]) + float(br[i + 1])) * 0.5))
		w.append("%.6f" % ((float(br[i + 1]) - float(br[i])) * 0.5 * R))
	return "const float MID[%d] = { %s };\nconst float LONG[%d] = { %s };\n" % [m.size(), ", ".join(m), w.size(), ", ".join(w)]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		var br := breaks()
		match what:
			"shards":
				for i in LONG.size():
					_shard(b, i, br[i], br[i + 1])
				for i in LONG.size():
					_chips(b, i, br[i])
			"thread":
				C.torus(b, R, 0.0029, 96, 6, Color.WHITE, 0.0)
			"breaks":
				for i in LONG.size():
					C.glow(b, C.radial(br[i]) * R, 0.040, K.hash1(i * 3.1), 0.42)
			"dust":
				for i in 54:
					var a: float = float(br[i % 15]) + (K.hash1(i * 1.37 + 0.2) - 0.5) * 0.5
					var far := 0.012 + 0.03 * K.hash1(i * 2.11 + 4.0)
					var g := TAU * K.hash1(i * 5.3 + 1.0)
					C.glow(b, C.radial(a) * (R + cos(g) * far) + Vector3(0, sin(g) * far, 0), 0.0032 + 0.0042 * pow(K.hash1(i * 7.7), 2.0), K.hash1(i * 4.1), 1.5)
		_cache[what] = b.commit_rigid()
	return _cache[what]


static func _section() -> Array:
	var out := HALF.duplicate()
	for i in range(HALF.size() - 2, 0, -1):
		out.append((HALF[i] as Vector2) * Vector2(1, -1))
	return out


# How far along the ring the surface of break k stands at the section's point i (i 0..15 its rim, 20..27 halfway in, 30 the middle):
# a slanting plane, cracked into lumps.
static func _jag(k: int, i: int, q: Vector2) -> float:
	k = k % LONG.size()
	var tilt := Vector2(K.hash1(k * 3.7 + 0.3) - 0.5, K.hash1(k * 5.9 + 1.1) - 0.5) * 0.75
	var lump := K.hash1(k * 17.3 + i * 2.9 + 0.7) - 0.5
	return q.dot(tilt) + lump * (0.0062 if i < 16 else 0.0105)


# One piece, between the breaks at a0 and a1. Color: r which piece, g a facet's own shade. UV.x how far round the whole ring,
# UV.y round its section; UV2.x how far (in meters) the nearest break is, UV2.y the kind of face.
static func _shard(b, id: int, a0: float, a1: float) -> void:
	var sec := _section()
	var n := sec.size()
	var len_ := (a1 - a0) * R
	var steps := maxi(int(round(len_ / 0.0135)), 3)
	var rows := []
	for s in steps + 1:
		var row := []
		for i in n:
			var q: Vector2 = sec[i]
			var lo := GAP + _jag(id, i, q)
			var hi := len_ - GAP + _jag(id + 1, i, q)
			var t := float(s) / steps
			# (rows crowd toward the breaks, where the edge is ragged)
			t = t + 0.09 * sin(t * TAU) * -1.0
			var x := lerpf(lo, hi, t)
			row.append([_at(a0 + x / R, q), a0 + x / R, minf(x - lo, hi - x)])
		rows.append(row)
	for c in CREASES.size():
		var i0: int = CREASES[c]
		var i1: int = CREASES[(c + 1) % CREASES.size()]
		if i1 <= i0:
			i1 += n
		b.group()
		b.paint(Color(id / 32.0, 0, 0), 0.0)
		var v := []
		for s in steps + 1:
			var vr := []
			for i in range(i0, i1 + 1):
				var e: Array = rows[s][i % n]
				vr.append(b.add(e[0], Vector2(float(e[1]) / TAU, float(i) / n), Vector2(e[2], c)))
			v.append(vr)
		for s in steps:
			for i in i1 - i0:
				var m: Vector2 = (sec[(i0 + i + 1) % n] as Vector2) - (sec[(i0 + i) % n] as Vector2)
				var am: float = (float(rows[s][0][1]) + float(rows[s + 1][0][1])) * 0.5
				var out := C.radial(am) * m.y - Vector3(0, m.x, 0)
				b.tri(v[s][i], v[s][i + 1], v[s + 1][i + 1], out)
				b.tri(v[s][i], v[s + 1][i + 1], v[s + 1][i], out)
	# the two break faces: flat facets between the ragged rim, eight points halfway in and one in the middle
	for e in 2:
		var k := id + e
		var base := 0.0 if e == 0 else len_
		var gap := GAP if e == 0 else -GAP
		var a := a1 if e == 1 else a0
		var rim := []
		for i in n:
			rim.append(rows[0 if e == 0 else steps][i][0])
		var mid := []
		for i in 8:
			var q := ((sec[i * 2] as Vector2) * 0.35 + (sec[i * 2 + 1] as Vector2) * 0.25) * (0.75 + 0.5 * K.hash1(k % 15 * 7.0 + i))
			mid.append(_at(a0 + (base + gap + _jag(k, 20 + i, q)) / R, q))
		var mq := Vector2(K.hash1(k % 15 * 2.3) - 0.5, K.hash1(k % 15 * 4.3) - 0.5) * 0.005
		var heart := _at(a0 + (base + gap + _jag(k, 30, mq)) / R, mq)
		var out := C.around(a) * (1.0 if e == 1 else -1.0)
		var facet := 0
		for i in 8:
			var i2 := (i + 1) % 8
			for t: Array in [[rim[i * 2], rim[i * 2 + 1], mid[i]], [rim[i * 2 + 1], rim[i2 * 2], mid[i]], [rim[i2 * 2], mid[i2], mid[i]], [mid[i], mid[i2], heart]]:
				facet += 1
				b.group()
				b.paint(Color(id / 32.0, K.hash1(facet * 1.9 + k * 13.0), 0), 1.0)
				var ip := []
				for p: Vector3 in t:
					var d := Vector2(Vector2(p.x, p.z).length() - R, p.y)
					ip.append(b.add(p, [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)][ip.size()], Vector2(d.length(), 0)))
				b.tri(ip[0], ip[1], ip[2], out)


static func _at(a: float, q: Vector2) -> Vector3:
	return C.radial(a) * (R + q.x) + Vector3(0, q.y, 0)


# The splinters that broke off at break k: eight-sided bits, gold on what was the outside and crystal inside. UV and UV2.x say
# where a chip's middle is, for the shader to turn it about.
static func _chips(b, k: int, a: float) -> void:
	for j in 2 + (1 if k % 3 == 0 else 0):
		var s := k * 11.0 + j * 5.0
		var g := TAU * (K.hash1(s + 0.3) * 0.5 + 0.5 * j)
		var far := 0.0195 + 0.012 * K.hash1(s + 1.7)
		var c := _at(a + (K.hash1(s + 2.9) - 0.5) * 0.16, Vector2(cos(g), sin(g)) * far)
		var size := 0.0034 + 0.0042 * pow(K.hash1(s + 4.1), 1.5)
		var ax := Vector3(K.hash1(s + 5.0) - 0.5, K.hash1(s + 6.0) - 0.5, K.hash1(s + 7.0) - 0.5).normalized()
		var u := ax.cross(Vector3(0.3, 1.0, 0.2)).normalized()
		var w := ax.cross(u)
		var p := [c + ax * size * 1.5, c - ax * size * (0.7 + 0.5 * K.hash1(s + 8.0))]
		for q in 4:
			var ga := TAU * (q + 0.5 * K.hash1(s + 9.0 + q)) / 4.0
			p.append(c + (u * cos(ga) + w * sin(ga) * 0.7) * size * (0.7 + 0.5 * K.hash1(s + 14.0 + q)))
		for q in 8:
			var f := [p[q / 4], p[2 + q % 4], p[2 + (q + 1) % 4]]
			b.group()
			b.paint(Color((k * 3 + j) / 64.0, K.hash1(s + 20.0 + q), 0), 3.0 if q in [0, 1, 4, 5] else 2.0)
			var v := []
			for e: Vector3 in f:
				v.append(b.add(e, Vector2(c.x, c.y), Vector2(c.z, 0)))
			b.tri(v[0], v[1], v[2], (f[0] as Vector3) + f[1] + f[2] - c * 3.0)


# ---------------- shaders ----------------

# How a piece floats: out and in with all the others, each a little out of line and tilting its own way.
const DRIFT := """
uniform vec3 white; uniform vec3 warm; uniform vec3 amber; uniform vec3 cool; uniform vec3 dark;
vec3 turn(vec3 v, vec3 ax, float a) { return v * cos(a) + cross(ax, v) * sin(a) + ax * dot(ax, v) * (1.0 - cos(a)); }
"""

const DUST := """
	float f = vc.r * TAU;
	VERTEX += vec3(sin(TIME * TAU / 12.0 + f * 3.0), 1.4 * sin(TIME * TAU / 9.0 + f), cos(TIME * TAU / 12.0 + f * 3.0)) * 0.0032;
"""

const THREAD := """
uniform vec3 white; uniform vec3 warm;
void fragment() {
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float run = 0.9 + 0.1 * sin(UV.x * TAU * 4.0 - TIME * TAU / 8.0);
	ALBEDO = lin(mix(warm, white, smoothstep(0.2, 0.75, face))) * 1.35 * run;
}
"""

const GOLD := """
varying vec3 along;
varying vec3 upward;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	along = vec3(0.0);
	upward = vec3(0.0);
	if (pt < 1.5) {
		int id = int(vc.r * 32.0 + 0.5);
		float mid = MID[id];
		vec3 r = vec3(cos(mid), 0.0, sin(mid));
		vec3 t = vec3(-sin(mid), 0.0, cos(mid));
		vec3 c = r * 0.158;
		float o1 = rnd(ivec3(id, 3, 1));
		float o2 = rnd(ivec3(id, 7, 2));
		float o3 = rnd(ivec3(id, 5, 9));
		// one slow breath for all (ten seconds), with a little of their own in it
		float breath = 0.5 + 0.5 * sin(TIME * TAU / 10.0 + o1 * 1.1);
		float own = sin(TIME * TAU / 14.4 + o2 * TAU);
		float most = 0.55 + 0.45 * breath;
		vec3 v = VERTEX - c;
		vec3 n = NORMAL;
		float a1 = (o1 - 0.5) * 0.52 * most + 0.03 * own;            // rolled about the ring's own line
		float a2 = (o3 - 0.5) * 0.0090 / LONG[id] * most + 0.012 * own;           // one end up, the other down
		float a3 = (o1 - 0.5) * 0.10 * most;                         // one end out
		v = turn(turn(turn(v, t, a1), r, a2), vec3(0.0, 1.0, 0.0), a3);
		n = turn(turn(turn(n, t, a1), r, a2), vec3(0.0, 1.0, 0.0), a3);
		VERTEX = c + v + r * (0.0010 + 0.0040 * o3 * breath + 0.0012 * breath) + vec3(0.0, (o2 - 0.5) * 0.0155 * most + 0.0012 * own, 0.0);
		NORMAL = n;
		// (which way the ring and its height run on this piece now, for the carving)
		vec3 s = normalize(vec3(-rp.z, 0.0, rp.x));
		along = MODELVIEW_NORMAL_MATRIX * turn(turn(turn(s, t, a1), r, a2), vec3(0.0, 1.0, 0.0), a3);
		upward = MODELVIEW_NORMAL_MATRIX * turn(turn(turn(vec3(0.0, 1.0, 0.0), t, a1), r, a2), vec3(0.0, 1.0, 0.0), a3);
	} else {
		float o = rnd(ivec3(int(vc.r * 64.0 + 0.5), 4, 4));
		float o2 = rnd(ivec3(int(vc.r * 64.0 + 0.5), 9, 1));
		vec3 c = vec3(UV, UV2.x);
		vec3 ax = normalize(vec3(o - 0.5, 0.6, o2 - 0.5));
		float a = TIME * TAU / (o > 0.5 ? 12.0 : -16.0) + o2 * 6.0;
		VERTEX = c + turn(VERTEX - c, ax, a) + vec3(0.0, 0.0035 * sin(TIME * TAU / 10.0 + o * TAU), 0.0) + normalize(vec3(c.x, 0.0, c.z)) * 0.0025 * sin(TIME * TAU / 10.0);
		NORMAL = turn(NORMAL, ax, a);
	}
}
// cracks: how far p is from the line between two cells of broken ground
float crack(vec2 p) {
	vec2 i = floor(p);
	float a = 9.0;
	float b = 9.0;
	for (int y = -1; y < 2; y++) { for (int x = -1; x < 2; x++) {
		vec2 g = i + vec2(float(x), float(y));
		ivec3 s = ivec3(int(g.x), int(g.y), 5);
		float d = length(g + 0.15 + 0.7 * vec2(rnd(s), rnd(s + ivec3(0, 0, 3))) - p);
		if (d < a) { b = a; a = d; } else { b = min(b, d); }
	} }
	return b - a;
}
// the carving: s along the ring from an oval's middle, y up. x its height, y how high on an oval, z on a rib or dart, w down between them
vec4 carve(float s, float y) {
	float e = length(vec2(s / 0.0050, y / 0.0063));
	float egg = pow(max(1.0 - e * e, 0.0), 0.7);
	float rib = smoothstep(0.32, 0.0, abs(e - 1.36));
	float dart = smoothstep(0.0012, 0.0002, abs(abs(s) - 0.0086 + abs(y) * 0.12)) * smoothstep(0.0072, 0.0058, abs(y)) * step(1.62, e);
	return vec4(egg * 0.0022 + rib * 0.0007 + dart * 0.0007, egg, max(rib, dart), smoothstep(0.80, 1.0, e) * smoothstep(1.24, 1.05, e) + smoothstep(1.5, 1.7, e) * (1.0 - dart) * 0.75);
}
void fragment() {
	float px = length(fwidth(rp)) * 0.7;
	vec3 base = NORMAL;
	vec3 c;
	vec3 glow;
	if (pt < 0.5) {
		float near = max(UV2.x, 0.0);                                // to the break (below zero, read off a piece seen edge on, its glow was endless)
		float side = floor(UV2.y + 0.5);                             // 0 the upper rim, 1 the inside, 2 the lower rim, 3 the outer face
		float arc = UV.x * TAU * 0.158;
		float y = rp.y;
		float gr = 0.0;
		float h = 0.0;
		float hi = 0.0;
		if (side > 2.5) {
			// ovals with a rib round each and a dart between two, all the way round and across every break
			float s = (fract(UV.x * 62.0) - 0.5) * TAU * 0.17 / 62.0;
			float far = clamp(1.7 - px / 0.0009, 0.0, 1.0);
			vec4 q = carve(s, y);
			gr = q.w * mix(0.55, 1.0, far);
			hi = (q.y * 0.3 + q.z * 0.35) * far;
			// (its slopes worked out, not taken from the pixels beside: those show as little squares)
			float d = max(0.00025, px * 0.6);
			float gs = (carve(s + d, y).x - carve(s - d, y).x) / (2.0 * d);
			float gy = (carve(s, y + d).x - carve(s, y - d).x) / (2.0 * d);
			base = normalize(NORMAL - (normalize(along) * gs + normalize(upward) * gy) * far * 0.9);
		} else if (side < 0.5 || (side > 1.5 && side < 2.5)) {
			hi = 0.25;
		} else {
			// inside: two fine lines and a hammered hollow between
			float g = n3(vec3(arc * 210.0, UV.y * 34.0, 2.0));
			h = g * 0.0005 * clamp(1.5 - px / 0.0012, 0.0, 1.0);
			float ey = max(fwidth(y), 0.00004);
			gr = (1.0 - smoothstep(0.0003, 0.0003 + ey, min(abs(abs(y) - 0.0089), abs(abs(y) - 0.0101)))) * clamp(0.0007 / ey, 0.25, 1.0) * 0.8;
		}
		// hairline scratches, dents, and thin places where the gold is rubbed
		float old = n3(rp * 40.0) * 0.55 + n3(rp * 120.0) * 0.45;
		float dent = smoothstep(0.68, 0.84, n3(rp * 95.0 + 7.0));
		h -= dent * 0.0006;
		float scr = n3(vec3(arc * 60.0 + y * 700.0, y * 90.0 - arc * 30.0, rp.x * 20.0));
		// cracks running in from the breaks
		vec2 cp = vec2(arc * 105.0, UV.y * 9.0);
		cp += (vec2(n3(rp * 260.0), n3(rp * 260.0 + 9.0)) - 0.5) * 0.5;
		float reach = 0.0030 + 0.0125 * n3(vec3(arc * 26.0, UV.y * 7.0, 1.0));
		float in_ = smoothstep(reach, reach * 0.35, near);
		float ew = max(length(fwidth(cp)), 0.02);
		float ck = crack(cp);
		float line = (1.0 - smoothstep(0.035 * in_, 0.035 * in_ + ew, ck)) * step(0.02, in_) * clamp(0.14 / ew, 0.3, 1.0) * smoothstep(0.0, 0.3, in_);
		float lip = smoothstep(0.0016, 0.0003, near);                // the raw edge itself
		h -= line * 0.0005;
		NORMAL = relief(VERTEX, base, h);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c = gilt(rr);
		c = mix(c, vec3(0.50, 0.27, 0.07), smoothstep(0.56, 0.3, old) * 0.5);
		c = mix(c, vec3(1.0, 0.95, 0.72), hi * smoothstep(-0.3, 0.6, rr.y) + 0.35 * smoothstep(0.74, 0.8, scr) * smoothstep(0.0, 0.5, rr.y));
		c = mix(c, dark, gr * 0.75);
		c = mix(c, vec3(1.0, 0.93, 0.7), lip * 0.7);
		glow = lin(c) * 0.12;
		glow += lin(mix(amber, warm, 0.6)) * exp(-near / 0.0045) * 0.28 * (1.0 - gr * 0.4);
		glow += lin(mix(warm, white, 0.55)) * line * 0.95 * (0.88 + 0.12 * sin(TIME * TAU / 10.0));
		METALLIC = 0.38 * (1.0 - gr) * (1.0 - line);
		ROUGHNESS = mix(0.28, 0.46, smoothstep(0.55, 0.3, old));
	} else if (pt < 2.5) {
		// the break: rough crystal, every facet its own shade, with veins and bright edges, hottest toward the heart
		float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		float grain = n3(rp * 420.0) * 0.6 + n3(rp * 1100.0) * 0.4;
		float hot = pt < 1.5 ? smoothstep(0.0145, 0.003, UV2.x) : 0.5;
		c = mix(warm, white, clamp(0.05 + 0.6 * vc.g + 0.35 * hot, 0.0, 1.0));
		c = mix(c, cool, 0.3 * smoothstep(0.7, 0.95, vc.g));
		c = mix(c, amber, 0.6 * smoothstep(0.55, 0.0, vc.g) * (1.0 - 0.7 * hot));
		c *= 0.72 + 0.4 * grain;
		c = mix(c, vec3(1.0), 0.6 * smoothstep(0.7, 0.9, rr.y));
		float edge = min(min(UV.x, UV.y), 1.0 - UV.x - UV.y);
		if (pt < 1.5) { c = mix(c, white, 0.7 * smoothstep(0.05, 0.0, edge)); }
		glow = lin(mix(c, warm, 0.25)) * (0.40 + 0.42 * hot) * (0.92 + 0.08 * sin(TIME * TAU / 10.0));
		c *= 0.62;
		METALLIC = 0.0;
		ROUGHNESS = 0.22;
	} else {
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c = gilt(rr);
		c = mix(c, vec3(0.5, 0.28, 0.08), 0.4 * smoothstep(0.5, 0.2, vc.g));
		glow = lin(c) * 0.2;
		METALLIC = 0.35;
		ROUGHNESS = 0.3;
	}
	ALBEDO = lin(c);
	EMISSION = glow;
}
"""
