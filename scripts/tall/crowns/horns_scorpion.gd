# Scorpion tails: two of them rising from the head and curling in toward each other. Eight plump armored segments with rows
# of beaded keels, pale joint skin showing between them, dark red-brown at the root clearing to glowing amber; then a round
# bulb and a long black-green stinger with a drop of venom swelling at its point. The tails flex a little, slowly.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_scorpion"
const CROWN_LABEL := "Scorpion tails"

# the tail's middle, root to bulb (his left; mirrored for his right)
const PATH := [Vector3(-0.018, -0.02, 0.0), Vector3(0.022, 0.014, 0.004), Vector3(0.07, 0.056, 0.007), Vector3(0.106, 0.114, 0.004), Vector3(0.112, 0.176, -0.004), Vector3(0.088, 0.228, -0.008), Vector3(0.046, 0.253, -0.004), Vector3(0.02, 0.254, 0.0)]
const BULB := Vector3(0.0055, 0.2505, 0.002)
const STING := [Vector3(-0.007, 0.246, 0.003), Vector3(-0.021, 0.2375, 0.004), Vector3(-0.0295, 0.2215, 0.005), Vector3(-0.03, 0.202, 0.0055), Vector3(-0.0255, 0.1865, 0.006)]
const SEGMENTS := 8
const SIDES := 16              # (every other one a keel)
# one segment, end to end: how thick it is (a share of the tail's thickness there); it lies over the next one's joint
const PLUMP := [[0.05, 0.56], [0.055, 0.7], [0.12, 0.83], [0.28, 0.97], [0.5, 1.09], [0.7, 1.13], [0.84, 1.07], [0.915, 0.97], [0.94, 0.84], [0.952, 0.58]]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n: Node3D = C.pair("ScorpionHorns", hull, Vector3(0.52, 0.85, 0.05), 0.004, _tail, C.mat("scorpion", SHADER, {
			"root": "#3a0d08", "mid": "#7d250c", "amber": "#c8600e", "light": "#ffb53c", "skin": "#c98a62", "ink": "#070d0a", "sting": "#14331b", "venom": "#7dff3c"}))
	# the drop's own light, in the air round it (it moves with the tail: the same flex, put into the kit's glow)
	var glow: ShaderMaterial = C.mat("scorpion_glow", C.GLOW.replace("void vertex() {", FLEX + "void vertex() {").replace("vc = COLOR.rgb;", "vc = COLOR.rgb; flex(VERTEX, 1.0, vc.r);"),
			{"tint": "#58e01c", "core": "#c8ff8a", "breathe": 0.3}, "unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled")
	for side: float in [1.0, -1.0]:
		var horn: MeshInstance3D = n.get_node("HornL" if side > 0.0 else "HornR")
		var g: MeshInstance3D = C.put(n, "GlowL" if side > 0.0 else "GlowR", _glow(side), glow)
		g.transform = horn.transform
		g.extra_cull_margin = 0.05
		horn.extra_cull_margin = 0.02
	return n


static func _glow(side: float) -> ArrayMesh:
	if not _cache.has(side * 2.0):
		var b = C.bag()
		var p: Vector3 = STING[-1]
		C.glow(b, Vector3(p.x * side, p.y - 0.004, p.z), 0.019, 0.0 if side > 0.0 else 0.5, 0.8)
		_cache[side * 2.0] = b.commit_rigid()
	return _cache[side * 2.0]


static func _fat(t: float) -> float:
	return lerpf(0.0285, 0.0158, pow(t, 0.85))


static func _tail(side: float) -> ArrayMesh:
	if _cache.has(side):
		return _cache[side]
	var b = C.bag()
	var m := func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z)
	var path: Array = K.spline(PATH.map(m), 120)
	var fr: Array = K.frames(path, Vector3(0, 0, 1))
	var acc := [0.0]
	for i in range(1, path.size()):
		acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	# where the tail is at t (0 root .. 1 bulb, by length): [the spot, inward (its back), to the front, along]
	var at := func(t: float) -> Array:
		var i := 0
		while i < path.size() - 2 and float(acc[i + 1]) < t * float(acc[-1]):
			i += 1
		var f := (t * float(acc[-1]) - float(acc[i])) / (float(acc[i + 1]) - float(acc[i]))
		return [(path[i] as Vector3).lerp(path[i + 1], f), (fr[i][0] as Vector3).lerp(fr[i + 1][0], f).normalized() * -side,
				(fr[i][1] as Vector3).lerp(fr[i + 1][1], f).normalized(), (fr[i][2] as Vector3).lerp(fr[i + 1][2], f).normalized()]
	var ph := 0.0 if side > 0.0 else 0.5
	# (a ring of the tail at t; keel: how sharp its ridges are, tooth: how far the pair on its back stands up)
	var ring := func(t: float, r: float, sides: int, keel: float, tooth: float) -> Array:
		var o: Array = at.call(t)
		var out := []
		for j in sides:
			var a := TAU * j / sides
			var k := keel * (0.5 + 0.5 * cos(a * 8.0)) * (1.0 + tooth * pow(maxf(cos(absf(wrapf(a, -PI, PI)) - PI * 0.25), 0.0), 24.0))
			out.append((o[0] as Vector3) + ((o[1] as Vector3) * cos(a) + (o[2] as Vector3) * sin(a)) * r * (1.0 - 0.03 + k))
		return out
	for i in SEGMENTS:
		var t0 := pow(float(i) / SEGMENTS, 0.94)
		var t1 := pow(float(i + 1) / SEGMENTS, 0.94)
		var rings := []
		var u2 := []
		for q: Array in PLUMP:
			var t := lerpf(t0, t1, q[0])
			var bulge := smoothstep(0.02, 0.16, float(q[0])) * smoothstep(1.0, 0.93, float(q[0]))
			rings.append(ring.call(t, _fat(t) * float(q[1]), SIDES, 0.125 * bulge, 1.5 * smoothstep(0.5, 0.88, float(q[0]))))
			u2.append(Vector2(t, q[0]))
		b.group()
		b.paint(Color(ph, i / 8.0, 0), 0.0)
		b.tube(rings, false, u2, true)
		# the soft skin in the joint, in two folds
		rings = []
		u2 = []
		for q: Array in [[0.88, 0.64], [0.955, 0.74], [0.998, 0.66], [1.04, 0.74], [1.1, 0.64]]:
			var t := minf(lerpf(t0, t1, q[0]), 0.9999)
			rings.append(ring.call(t, _fat(t) * float(q[1]), 10, 0.0, 0.0))
			u2.append(Vector2(t, (float(q[0]) - 0.88) / 0.22))
		b.group()
		b.paint(Color(ph, i / 8.0, 0), 1.0)
		b.tube(rings, false, u2, true)
		# a few stiff hairs
		for h in 3 if i > 0 else 1:
			var s := i * 5.0 + h + (0.0 if side > 0.0 else 61.0)
			var t := lerpf(t0, t1, lerpf(0.35, 0.85, K.hash1(s * 1.7)))
			var o: Array = at.call(t)
			var a := lerpf(0.35, 0.95, K.hash1(s * 2.9)) * PI * (1.0 if (h + i) % 2 == 0 else -1.0)
			var d := (o[1] as Vector3) * cos(a) + (o[2] as Vector3) * sin(a)
			_hair(b, (o[0] as Vector3) + d * _fat(t) * 0.98, (d + (o[3] as Vector3) * 0.45).normalized(), lerpf(0.009, 0.016, K.hash1(s * 4.1)), t, ph)
	# the bulb: round, a little drawn out toward the stinger
	var bulb: Vector3 = m.call(BULB)
	var ax: Vector3 = ((m.call(STING[1]) as Vector3) - (m.call(PATH[-1]) as Vector3)).normalized()
	b.group()
	b.paint(Color(ph, 1, 0), 2.0)
	var from: int = b.v.size()
	b.blob(bulb, 11, 16, func(d: Vector3) -> Vector3:
		var x := d.dot(ax)
		var side_ := d - ax * x
		return ax * x * (0.0265 if x > 0.0 else 0.0205) + side_ * 0.0212 * (1.0 - 0.24 * maxf(x, 0.0) * maxf(x, 0.0)) * (1.0 + 0.05 * cos(atan2(d.z, d.dot(ax.cross(Vector3(0, 0, 1)))) * 6.0)))
	for i in range(from, b.v.size()):
		b.uv2[i] = Vector2(1.0, ((b.v[i] as Vector3) - bulb).dot(ax) / 0.021)
	for h in 5:
		var d := Vector3(cos(h * 2.4) * side, 0.35 + 0.5 * sin(h * 1.7), sin(h * 2.4)).normalized()
		_hair(b, bulb + d * 0.0205, (d + ax * 0.4).normalized(), 0.012, 1.0, ph)
	# the stinger, and its drop
	from = b.v.size()
	var sting: Array = C.stem(b, STING.map(m), 18, 9, func(t: float) -> float: return 0.0112 * pow(1.0 - t, 1.05) + 0.0007, Color(ph, 1, 0), 3.0)
	for i in range(from, b.v.size()):
		b.uv2[i] = Vector2(1.0, b.uv2[i].x)
	var tip: Vector3 = sting[-1]
	from = b.v.size()
	b.group()
	b.paint(Color(ph, 1, 0), 4.0)
	b.blob(tip + Vector3(0, -0.0032, 0), 7, 9, func(d: Vector3) -> Vector3: return d * 0.0044 * Vector3(1, 1.0 + 0.55 * maxf(d.y, 0.0), 1) * (1.0 - 0.35 * maxf(d.y, 0.0)))
	for i in range(from, b.v.size()):
		b.uv2[i] = Vector2(1.0, 0.0)
	_cache[side] = b.commit_rigid()
	return _cache[side]


static func _hair(b, p: Vector3, d: Vector3, len: float, t: float, ph: float) -> void:
	var s := d.cross(Vector3(0, 0, 1) if absf(d.z) < 0.8 else Vector3(1, 0, 0)).normalized()
	var w := d.cross(s)
	b.group()
	b.paint(Color(ph, 0, 0), 5.0)
	var v := []
	for j in 3:
		v.append(b.add(p + (s * cos(TAU * j / 3.0) + w * sin(TAU * j / 3.0)) * 0.0009, Vector2.ZERO, Vector2(t, 0)))
	var tip: int = b.add(p + d * len, Vector2(0, 1), Vector2(t, 1))
	for j in 3:
		b.tri(v[j], v[(j + 1) % 3], tip, (b.v[v[j]] as Vector3) + b.v[v[(j + 1) % 3]] - p * 2.0)


# the whole tail leaning a little this way and that, more toward its end (w 0 root .. 1 bulb; ph 0 the left one, 0.5 the right)
const FLEX := """
void flex(inout vec3 v, float w, float ph) {
	float sd = ph < 0.25 ? 1.0 : -1.0;
	float a = ph * 5.0;
	v += w * w * vec3(0.0042 * sd * sin(TIME * 0.62 + a), 0.0022 * sin(TIME * 0.62 + a + 0.9), 0.006 * sin(TIME * 0.43 + a * 1.7));
}
"""

const SHADER := """
uniform vec3 root; uniform vec3 mid; uniform vec3 amber; uniform vec3 light; uniform vec3 skin; uniform vec3 ink; uniform vec3 sting; uniform vec3 venom;
""" + FLEX + """
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	flex(VERTEX, UV2.x, vc.r);
	// the drop fills, and draws back
	if (pt > 3.5 && pt < 4.5) { VERTEX += NORMAL * 0.0007 * sin(TIME * 0.9 + vc.r * 4.0); }
}
void fragment() {
	float t = UV2.x;
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// the color of the shell along the tail, and how clear it has become
	float n = n3(rp * 70.0) * 0.6 + n3(rp * 190.0) * 0.4;
	float tt = t + (n - 0.5) * 0.1;
	vec3 shell = mix(root, mid, smoothstep(0.02, 0.5, tt));
	shell = mix(shell, amber, smoothstep(0.42, 0.95, tt));
	float clear = smoothstep(0.38, 1.0, tt);
	vec3 c = shell;
	vec3 lit = vec3(0.0);
	ROUGHNESS = 0.28;
	SPECULAR = 0.5;
	if (pt < 0.5 || (pt > 1.5 && pt < 2.5)) {
		float v = pt < 0.5 ? UV2.y : 0.5;
		// the keels: sharp ridges, a little toothed, worn paler; the shell between them smooth, marked where it grew
		float k = abs(fract(UV.x * 8.0 + 0.5) - 0.5);
		float near = clamp(1.5 - fwidth(UV.x) * 26.0, 0.0, 1.0);
		float ridge = pt < 0.5 ? smoothstep(0.13, 0.02, k) * smoothstep(0.08, 0.25, v) * smoothstep(0.94, 0.88, v) : 0.0;
		float bead = ridge * (0.5 + 0.5 * cos(v * 58.0)) * smoothstep(0.07, 0.02, k);
		float grew = pt < 0.5 ? 0.5 + 0.5 * sin(v * 34.0 + n * 5.0) : 0.5;
		float cloud = n3(rp * vec3(40.0, 40.0, 40.0) + 7.0);
		c *= 0.78 + 0.42 * cloud;
		c *= 0.93 + 0.1 * grew;
		c = mix(c, mix(shell * 1.45 + 0.03, light, 0.2 * clear + 0.05), (0.24 * ridge + 0.05 * bead) * near);
		c *= 1.0 - 0.22 * smoothstep(0.1, 0.2, k) * smoothstep(0.34, 0.22, k) * near * step(pt, 0.5);
		// a dark band at each end, where the plates meet
		float band = pt < 0.5 ? max(smoothstep(0.81, 0.93, v + (n - 0.5) * 0.05), smoothstep(0.12, 0.05, v)) : 0.0;
		c = mix(c, root * 0.45, band * 0.85);
		NORMAL = relief(VERTEX, NORMAL, (ridge * 0.0006 + bead * 0.0001) * near + grew * 0.0002 + n3(rp * 60.0) * 0.0007 + (pt > 1.5 ? smoothstep(0.45, 1.0, n3(rp * 300.0)) * 0.0004 * near : 0.0));
		face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		// light coming through: strongest where the shell is seen edge on, and in the bulb
		float thin = pow(1.0 - face, 1.5);
		float bulb = pt > 1.5 ? 1.0 : 0.0;
		c = mix(c, mix(mid, amber, 0.35), clear * pow(face, 2.0) * 0.5);
		c = mix(c, light, clear * thin * 0.75 * (1.0 - band));
		lit = mix(amber, light, thin) * clear * (0.14 + 1.15 * thin + 0.1 * bulb) * (1.0 - 0.75 * band);
		// the venom gland, dark in the middle of the bulb
		if (bulb > 0.5) {
			float gland = smoothstep(0.4, 0.95, face + (n - 0.5) * 0.25) * smoothstep(-1.0, 0.2, UV2.y);
			c = mix(c, mix(mid, sting, 0.55) * 0.75, gland * 0.75);
			lit *= 1.0 - 0.55 * gland;
			c = mix(c, ink, 0.8 * smoothstep(0.68, 0.98, UV2.y));
			lit *= 1.0 - smoothstep(0.6, 0.9, UV2.y);
		}
		c += (vec3(0.17, 0.14, 0.13) + shell * 0.25) * smoothstep(0.5, 0.9, rr.y);
		c = mix(c, vec3(1.0, 0.95, 0.88), 0.5 * smoothstep(0.9, 0.975, rr.y));
		c += vec3(0.1, 0.12, 0.17) * smoothstep(0.35, 0.0, abs(rr.y - 0.1)) * pow(1.0 - face, 2.0) * (1.0 - clear);
		ROUGHNESS = 0.2 + 0.12 * n + 0.2 * band;
	} else if (pt < 1.5) {
		// joint skin: pale and soft, gathered in uneven folds
		float crease = n3(vec3(cos(UV.x * TAU) * 2.5, sin(UV.x * TAU) * 2.5, UV2.y * 5.0));
		c = mix(skin * mix(vec3(0.72, 0.5, 0.42), vec3(1.0), smoothstep(0.0, 0.6, t)), light, clear * 0.55);
		c *= 0.72 + 0.4 * crease;
		c *= 0.55 + 0.45 * smoothstep(0.0, 0.28, UV2.y) * smoothstep(1.0, 0.72, UV2.y);
		NORMAL = relief(VERTEX, NORMAL, crease * 0.0007);
		lit = light * clear * 0.4;
		ROUGHNESS = 0.45;
	} else if (pt < 3.5) {
		// the stinger: green deep down, black toward its point, a long shine
		float s = UV2.y;
		c = mix(sting, ink, smoothstep(0.1, 0.7, s + 0.15 * (n - 0.5)));
		c = mix(c, ink, 0.7 * smoothstep(0.22, 0.02, s));
		float fine = n3(vec3(rp.x * 300.0, rp.y * 120.0, rp.z * 300.0));
		c *= 0.8 + 0.4 * fine;
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c += vec3(0.3, 0.45, 0.33) * smoothstep(0.55, 0.95, rr.y) * 0.45 + sting * pow(1.0 - face, 2.0) * 0.8;
		ROUGHNESS = 0.14;
		lit = venom * 0.25 * smoothstep(0.86, 1.0, s);
	} else if (pt < 4.5) {
		float soft = 0.85 + 0.15 * sin(TIME * 0.9 + vc.r * 4.0);
		c = mix(venom, vec3(0.9, 1.0, 0.75), 0.35 * pow(face, 3.0));
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c = mix(c, vec3(1.0), 0.8 * smoothstep(0.8, 0.95, rr.y));
		lit = mix(venom, vec3(0.85, 1.0, 0.6), 0.3) * soft;
		ROUGHNESS = 0.05;
	} else {
		c = mix(root, amber, 0.25 + 0.5 * t) * (0.8 + 0.5 * UV2.y);
	}
	ALBEDO = lin(c);
	EMISSION = lin(c) * 0.05 + lin(lit) * 1.0;
}
"""
