# Twin serpents: two emerald snakes with black-edged gold bands, coiled once on the head and rising out of it in an S to face
# each other at the top. Keeled scales with a sheen, pale gold plates down the belly, slit gold eyes under a hard brow, fangs.
# The coil lies on whatever head it's given. They are alive, all of it worked out from TIME in the shader (ACT, a play of 24 s):
# they look about, slide up out of their coils and back, peek down at who wears them, and then one notices the other: a sniff,
# a fright, a staring match with rattling tails, a boop on the nose, a moment brow to brow, and both look away as if nothing was.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_serpent"
const CROWN_LABEL := "Twin Serpents"

const DIR := Vector3(0.53, 0.85, 0.04)
# the coil: [degrees round (0 outside, 90 the front), how wide], from the tail's tip lying in front, back round and to the front
const COIL := [[-296.0, 1.62], [-274.0, 1.6], [-248.0, 1.42], [-215.0, 1.12], [-180.0, 1.0], [-135.0, 1.0], [-90.0, 1.0], [-45.0, 1.0], [0.0, 1.0], [42.0, 1.0], [80.0, 1.02]]
# the rising neck: [where, which way its back faces]
const RISE := [
	[Vector3(-0.012, 0.027, 0.032), Vector3(0.75, 0.6, -0.2)], [Vector3(-0.016, 0.054, 0.024), Vector3(0.9, 0.1, -0.4)], [Vector3(0.013, 0.086, 0.009), Vector3(0.75, -0.45, -0.5)],
	[Vector3(0.05, 0.116, 0.0), Vector3(0.8, -0.3, -0.45)], [Vector3(0.061, 0.15, -0.003), Vector3(0.9, 0.05, -0.42)], [Vector3(0.04, 0.183, 0.0), Vector3(0.85, 0.35, -0.38)],
	[Vector3(0.03, 0.212, 0.002), Vector3(0.9, 0.0, -0.4)], [Vector3(0.051, 0.243, 0.0), Vector3(0.85, -0.25, -0.35)], [Vector3(0.0605, 0.27, 0.002), Vector3(0.95, 0.2, -0.25)],
	[Vector3(0.0495, 0.2905, 0.007), Vector3(0.5, 0.85, -0.1)],
]
# how thick it is at each of those points, tail to neck
const THICK := [0.0008, 0.0034, 0.006, 0.0089, 0.0113, 0.0136, 0.0156, 0.0172, 0.0184, 0.0192, 0.0198, 0.0202, 0.0205, 0.0204, 0.0199, 0.0189, 0.0174, 0.0156, 0.014, 0.0129, 0.0124]
const RINGS := 112
const SIDES := 13
const SCALE := 0.44            # a scale's length, as a share of the body's thickness there

# the head: its neck end, which way it looks, its length
const HEAD := Vector3(0.0295, 0.2945, 0.013)
const LOOK := Vector3(-0.945, -0.13, 0.3)
const LONG := 0.057
const OPEN := 0.42             # the jaw, radians
const WIDE := [[0.0, 0.0122], [0.14, 0.0146], [0.32, 0.0214], [0.44, 0.0218], [0.6, 0.0178], [0.78, 0.013], [0.92, 0.0097], [0.98, 0.0067], [1.0, 0.003]]
const TOP := [[0.0, 0.012], [0.18, 0.013], [0.38, 0.0149], [0.54, 0.0144], [0.68, 0.0111], [0.84, 0.0079], [0.95, 0.0056], [1.0, 0.0018]]
# where the raised neck bends (points of RISE), and there from which point of the whole snake to which it takes up the turn
static var JOINTS := PackedVector4Array([Vector4(-0.012, 0.027, 0.032, 11.0), Vector4(0.05, 0.116, 0.0, 13.2), Vector4(0.04, 0.183, 0.0, 15.2),
		Vector4(0.051, 0.243, 0.0, 17.2), Vector4(0.0545, 0.281, 0.004, 19.0)])
const UNDER := [[0.0, 0.012], [0.12, 0.0118], [0.26, 0.0099], [0.36, 0.0044], [0.46, 0.0018], [1.0, 0.0014]]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "SerpentHorns"
	n.set_meta("card_time", 17.0)      # (brow to brow)
	var look := LOOK.normalized()
	var left := Vector3.UP.cross(look).normalized()
	var mat: ShaderMaterial = C.mat("serpent", SHADER, {"green": "#0a8a42", "deep": "#03361b", "lime": "#3fbf55", "gold": "#f2a81f", "belly": "#ead7a2", "ink": "#0a0d0b", "flesh": "#c65a62",
			"red": "#d3202c", "bone": "#f6eed8", "h0": HEAD, "hd": look, "hs": left, "hu": look.cross(left).normalized(), "long_": LONG,
			"joints": JOINTS, "meet": _meet(hull)}, "diffuse_burley, cull_disabled")
	for side: float in [1.0, -1.0]:
		var mi: MeshInstance3D = C.put(n, "HornL" if side > 0.0 else "HornR", _snake(side, _coil(hull, side)), mat)
		mi.position = C.root(hull, DIR, side, 0.0)
		mi.scale = Vector3.ONE * C.head(hull)["k"] * C.HORNS
		mi.extra_cull_margin = 0.12      # (as far as a neck leans out)
	return n


# How far each has to lean in on this head for their noses to touch (a horn's own measures).
static func _meet(hull: PackedVector3Array) -> float:
	var u: float = C.head(hull)["k"] * C.HORNS
	var apart := (C.root(hull, DIR, 1.0, 0.0).x - C.root(hull, DIR, -1.0, 0.0).x) / u * 0.5
	return snappedf(clampf(apart + HEAD.x + LOOK.normalized().x * LONG, 0.0, 0.07), 0.002)


# Where the head's surface lies under the coil, on this head: its points, and which way is out there (a horn's own measures,
# from the root). Kept near the usual dome, so a hair bun or a hat's peak doesn't throw it about.
static func _coil(hull: PackedVector3Array, side: float) -> Array:
	var h: Dictionary = C.head(hull)
	var u: float = h["k"] * C.HORNS
	var root: Vector3 = C.root(hull, DIR, side, 0.0)
	var pts := []
	var outs := []
	for q: Array in COIL:
		var a := deg_to_rad(q[0])
		var x := 0.007 + cos(a) * 0.0285 * float(q[1])
		var z := -0.005 + sin(a) * 0.0365 * float(q[1])
		var y := -7.0 * (pow(x + 0.048, 2.0) - 0.0023) - 4.5 * (pow(z + 0.03, 2.0) - 0.0009)
		var p := Vector3(x * side, y, z)
		var d := (root + p * u - (h["centre"] as Vector3)).normalized()
		if not hull.is_empty():
			var on: Vector3 = (C.root(hull, d, 1.0, 0.0) - root) / u
			p = p.lerp(on, clampf(0.013 / maxf(p.distance_to(on), 0.0001), 0.0, 1.0))
		pts.append(p)
		outs.append(Vector3(14.0 * (x + 0.048) * side, 1.0, 9.0 * (z + 0.03)).normalized())
	var even := [pts[0]]
	for i in range(1, pts.size() - 1):
		even.append((pts[i] as Vector3) * 0.5 + ((pts[i - 1] as Vector3) + pts[i + 1]) * 0.25)
	even.append(pts[-1])
	for i in pts.size():      # (its height evened out, its place round the coil kept)
		pts[i] = Vector3((pts[i] as Vector3).x, (even[i] as Vector3).y, (pts[i] as Vector3).z)
	return [pts, outs]


static func _snake(side: float, coil: Array) -> ArrayMesh:
	var key := "%s %s" % [side, coil[0]]
	if _cache.has(key):
		return _cache[key]
	var b = C.bag()
	var m := func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z)
	var ph := 0.0 if side > 0.0 else 0.5
	var pts := []
	var ups := []
	for i in COIL.size():
		# lying on the head, pressed into it a little; the last stretch climbs over the tail
		pts.append((coil[0][i] as Vector3) + (coil[1][i] as Vector3) * (THICK[i] * 0.66 + 0.004 * smoothstep(8.0, 10.0, i)))
		ups.append(coil[1][i])
	for q: Array in RISE:
		pts.append(m.call(q[0]))
		ups.append(m.call((q[1] as Vector3).normalized()))
	var look: Vector3 = m.call(LOOK.normalized())
	pts.append((m.call(HEAD) as Vector3) + look * 0.002)
	ups.append(Vector3.UP)
	var path: Array = K.spline(pts, RINGS)
	var back: Array = K.spline(ups, RINGS)
	var thick: Array = K.spline((THICK + [0.0122]).map(func(r: float) -> Vector3: return Vector3(r, 0, 0)), RINGS)
	var rings := []
	var u2 := []
	var rows := 0.0
	for i in path.size():
		var r: float = (thick[i] as Vector3).x
		if i > 0:
			rows += (path[i] as Vector3).distance_to(path[i - 1]) / (SCALE * maxf(r, 0.002))
		var t: Vector3 = ((path[mini(i + 1, path.size() - 1)] as Vector3) - path[maxi(i - 1, 0)]).normalized()
		var up: Vector3 = back[i]
		up = (up - t * up.dot(t)).normalized()
		var sd := t.cross(up) * side
		var ring := []
		for j in SIDES:
			# from the middle of the belly round; flat below, a little keeled along the back
			var a := TAU * j / SIDES
			ring.append((path[i] as Vector3) + (up * -cos(a) * (0.9 if cos(a) > 0.0 else 1.04) + sd * sin(a)) * r)
		rings.append(ring)
		u2.append(Vector2(rows, float(i) / RINGS * (pts.size() - 1)))      # (scales passed since the tail, which point of the snake)
	b.group()
	b.paint(Color(ph, 0, 0), 0.0)
	b.tube(rings, true, u2, true)
	_head(b, side, ph)
	_cache[key] = b.commit_rigid()
	return _cache[key]


static func _head(b, side: float, ph: float) -> void:
	var look := LOOK.normalized()
	var left := Vector3.UP.cross(look).normalized()
	var up := look.cross(left).normalized()
	# a point of the head: u 0 neck .. 1 nose, out to its left, up
	var at := func(u: float, out: float, y: float) -> Vector3:
		var p := HEAD + look * u * LONG + left * out + up * y
		return Vector3(p.x * side, p.y, p.z)
	var one := func(from: int) -> void:
		for i in range(from, b.v.size()):
			b.uv2[i] = Vector2(b.uv[i].y, 21.0)
	# skull and upper jaw: a wedge, a hard brow over each eye, hollow cheeks before it
	var rings := []
	for i in 19:
		var u := pow(i / 18.0, 0.92)
		var w := K.curve(WIDE, u)
		var hi := K.curve(TOP, u)
		var lo := K.curve(UNDER, u)
		var ring := []
		for j in 18:
			var a := TAU * j / 18.0
			var c := cos(a)
			var s := sin(a)
			var brow := exp(-pow((u - 0.62) / 0.13, 2.0)) * pow(maxf(cos(minf(absf(a - 0.72), absf(a - PI + 0.72)) * 1.6), 0.0), 3.0)
			var socket := exp(-pow((u - 0.66) / 0.09, 2.0)) * pow(maxf(cos(minf(absf(wrapf(a - 0.12, -PI, PI)), absf(a - PI + 0.12)) * 1.7), 0.0), 2.0)
			var square := lerpf(1.0, 0.82, smoothstep(0.0, 0.3, u))      # (round where it meets the neck)
			var x := signf(c) * pow(absf(c), square) * w * (1.0 + 0.17 * brow - 0.16 * socket)
			var y := (pow(s, lerpf(1.0, 0.86, smoothstep(0.0, 0.3, u))) * hi * (1.0 + 0.2 * brow) if s > 0.0 else -pow(-s, square) * lo)
			ring.append(at.call(u, x, y))
		rings.append(ring)
	var from: int = b.v.size()
	b.group()
	b.paint(Color(ph, 0, 0), 1.0)
	b.tube(rings, true, [], true)
	one.call(from)
	# lower jaw, hung from behind the eye
	rings = []
	for i in 11:
		var u := i / 10.0
		var x := lerpf(0.2, 0.93, u)
		var w := K.curve(WIDE, x + 0.05 * u) * lerpf(0.8, 0.94, minf(u * 3.0, 1.0)) * (1.0 if u < 1.0 else 0.5)
		var d := lerpf(0.0079, 0.0031, pow(u, 0.8)) * (1.0 if u < 1.0 else 0.4)
		var run := (x - 0.26) * LONG
		var ring := []
		for j in 14:
			var a := TAU * j / 14.0
			var y := -0.0012 + (sin(a) * d if sin(a) < 0.0 else -0.0014 * sin(a) * (1.0 - u * 0.5))
			ring.append(at.call(0.26 + (run * cos(OPEN) + y * sin(OPEN)) / LONG, signf(cos(a)) * pow(absf(cos(a)), 0.85) * w, -run * sin(OPEN) + y * cos(OPEN) - 0.0008))
		rings.append(ring)
	from = b.v.size()
	b.group()
	b.paint(Color(ph, 0, 0), 2.0)
	b.tube(rings, true, [], true)
	one.call(from)
	for sg: float in [1.0, -1.0]:
		from = b.v.size()
		b.group()
		b.paint(Color(ph, 0, 0), 3.0)
		b.blob(at.call(0.655, sg * 0.0131, 0.0051), 8, 10, func(d: Vector3) -> Vector3: return d * 0.005)
		one.call(from)
		# fangs, curved back
		from = b.v.size()
		b.group()
		b.paint(Color(ph, 0, 0), 4.0)
		b.round_tube([at.call(0.84, sg * 0.0072, -0.0004), at.call(0.85, sg * 0.0074, -0.0052), at.call(0.825, sg * 0.0072, -0.0108)], look, 6, func(t: float) -> float: return 0.0019 * pow(1.0 - t, 0.7) + 0.0002)
		one.call(from)
	# the tongue, forked: drawn in by the shader
	var slide := Color(ph, 0, 0)
	var root: Vector3 = at.call(0.3, 0.0, -0.0036)
	var fork: Vector3 = at.call(1.12, 0.0, -0.0062)
	from = b.v.size()
	b.group()
	b.paint(slide, 5.0)
	b.round_tube([root, root.lerp(fork, 0.5) + Vector3(0, 0.0012, 0), fork], Vector3.UP, 6, func(t: float) -> float: return lerpf(0.0019, 0.0012, t))
	one.call(from)
	for sg: float in [1.0, -1.0]:
		from = b.v.size()
		b.group()
		b.paint(slide, 5.5)
		b.round_tube([fork - look * Vector3(side, 1, 1) * 0.001, at.call(1.21, sg * 0.0022, -0.0066), at.call(1.29, sg * 0.0058, -0.0054)], Vector3.UP, 5, func(t: float) -> float: return 0.0011 * (1.0 - 0.75 * t))
		one.call(from)


const SHADER := """
uniform vec3 green; uniform vec3 deep; uniform vec3 lime; uniform vec3 gold; uniform vec3 belly; uniform vec3 ink; uniform vec3 flesh; uniform vec3 red; uniform vec3 bone;
uniform vec3 h0; uniform vec3 hd; uniform vec3 hs; uniform vec3 hu; uniform float long_; uniform vec4 joints[5]; uniform float meet;
varying vec3 on;
varying vec3 mood;      // how far the body has slid out of its coil (rows of scales), how wide its pupils are, how alarmed it is
// up from 0 at a to 1 at b, held till c, back to 0 at d
float beat(float t, float a, float b, float c, float d) { return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t)); }
// a flick of the tongue, begun at a
float lick(float t, float a) { return beat(t, a, a + 0.1, a + 0.75, a + 0.95); }
// v and n turned about p: nodding (z), tilting (x), then round the upright (y)
void bend(inout vec3 v, inout vec3 n, vec3 p, vec3 a) {
	vec3 c = cos(a);
	vec3 s = sin(a);
	mat3 m = mat3(vec3(c.y, 0.0, -s.y), vec3(0.0, 1.0, 0.0), vec3(s.y, 0.0, c.y)) * mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c.x, s.x), vec3(0.0, -s.x, c.x))
			* mat3(vec3(c.z, s.z, 0.0), vec3(-s.z, c.z, 0.0), vec3(0.0, 0.0, 1.0));
	v = m * (v - p) + p;
	n = m * n;
}
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	on = NORMAL;
	float sd = vc.r < 0.25 ? 1.0 : -1.0;
	bool left = sd > 0.0;
	float s = UV2.y;          // which point of the snake: 0 its tail, 11 where it leaves the head, 21 its head
	// ACT. Both are worked out as if they were the left one: the other is toward -x, the face toward +z.
	float t = mod(TIME, 24.0);
	float slow = TIME * TAU / 24.0;
	float fright = beat(t, 8.5, 8.72, 9.7, 11.0);          // the one is sniffed at, whips round, and both rear back
	float stare = beat(t, 10.0, 10.6, 12.6, 13.3);         // swaying before each other, tails rattling
	float boop = beat(t, 13.4, 14.25, 14.38, 14.62);
	float fond = beat(t, 15.7, 16.6, 17.6, 18.0);          // brow to brow
	float away = beat(t, 18.0, 18.35, 20.6, 22.4);         // nothing happened
	float sniff = 0.0;
	float peek = 0.0;
	float yawn = 0.0;
	float turn_ = 1.1;        // where the head looks: 0 at the other, 1.2 ahead, 2.1 away
	float tongue;
	float high = beat(t, 8.5, 8.8, 12.7, 13.8);            // how far it has slid up out of its coil
	if (left) {
		sniff = beat(t, 6.9, 8.0, 8.42, 8.6);
		yawn = beat(t, 21.2, 22.0, 22.7, 23.3);
		turn_ = mix(turn_, 2.05, smoothstep(1.9, 2.3, t));
		turn_ = mix(turn_, 0.75, smoothstep(4.3, 4.8, t));
		turn_ = mix(turn_, 0.0, smoothstep(6.2, 6.6, t));
		high += 0.8 * beat(t, 1.6, 3.0, 4.4, 6.0) - 0.7 * sniff;
		tongue = lick(t, 2.9) + lick(t, 5.2) + lick(t, 7.6) + lick(t, 12.0) + lick(t, 14.9) + lick(t, 19.3);
	} else {
		peek = beat(t, 2.2, 3.3, 5.0, 5.9);
		turn_ = mix(turn_, 1.35, smoothstep(2.0, 2.8, t));
		turn_ = mix(turn_, 2.15, smoothstep(5.9, 6.3, t));
		turn_ = mix(turn_, 0.0, smoothstep(8.48, 8.66, t));
		high += -0.5 * peek + 0.5 * beat(t, 6.0, 7.0, 8.0, 8.5);
		tongue = lick(t, 1.0) + lick(t, 4.0) + lick(t, 7.0) + lick(t, 11.3) + lick(t, 15.1) + lick(t, 20.4);
	}
	turn_ = mix(turn_, left ? 2.1 : 1.95, smoothstep(17.9, 18.25, t));
	turn_ = mix(turn_, 1.1, smoothstep(20.8, left ? 21.6 : 22.4, t));
	high -= 0.6 * away + 0.25 * fond;
	float hiss = left ? beat(t, 8.72, 8.85, 9.4, 9.9) : beat(t, 8.52, 8.66, 9.7, 10.2);
	float jaw = clamp(0.13 + 0.62 * hiss + 0.8 * yawn + 0.05 * tongue, 0.0, 0.95);
	float meet_ = meet / 0.2085;      // (leaning in by so much, their noses touch)
	float lean = 0.02 * sin(slow * 5.0 + vc.r * 5.0) + (meet_ + 0.1) * sniff - 0.27 * fright + meet_ * boop - 0.1 * beat(t, 14.42, 14.62, 14.9, 15.6) + (meet_ + 0.1) * fond - 0.1 * away - 0.07 * stare;
	lean += 0.13 * stare * sd * sin(TAU * t / 1.3);
	float ahead = 0.03 * sin(slow * 4.0 + 0.6 + vc.r * 6.0) + 0.5 * peek + 0.06 * stare * sin(TAU * t / 2.6);
	float nod = 0.08 * sin(slow * 7.0 + vc.r * 9.0) + 0.8 * lean - 0.55 * peek - 0.45 * fond + 0.16 * fright + 0.3 * yawn + 0.22 * away
			+ (left ? 0.3 * beat(t, 2.0, 2.6, 3.9, 4.5) : 0.0);
	float tilt = 0.4 * beat(t, 14.7, 15.0, 15.5, 16.0) * sd + 0.2 * stare * sd * sin(TAU * t / 1.3 + 0.6);
	mood = vec3(8.0 * high * (1.0 - smoothstep(10.5, 20.5, s)), mix(0.17, 0.52, max(max(stare, boop), max(fond, sniff))), max(fright, stare));

	vec3 v = vec3(VERTEX.x * sd, VERTEX.yz);
	vec3 n = vec3(NORMAL.x * sd, NORMAL.yz);
	vec3 q = v - h0;
	if (pt > 1.5 && pt < 2.5 || pt > 3.9 && pt < 4.5) {
		// the lower jaw on its hinge; the fangs fold back against the roof as it shuts
		bool fang = pt > 3.0;
		float a = fang ? -1.25 * (1.0 - smoothstep(0.1, 0.42, jaw)) : 0.42 - jaw;
		vec2 hinge = fang ? vec2(0.84 * long_, -0.0004) : vec2(0.26 * long_, -0.0008);
		vec2 o = vec2(dot(q, hd), dot(q, hu)) - hinge;
		vec2 m = vec2(dot(n, hd), dot(n, hu));
		vec2 to = vec2(o.x * cos(a) - o.y * sin(a), o.x * sin(a) + o.y * cos(a)) - o;
		v += hd * to.x + hu * to.y;
		n += hd * (m.x * cos(a) - m.y * sin(a) - m.x) + hu * (m.x * sin(a) + m.y * cos(a) - m.y);
	}
	if (pt > 4.7) {
		// the tongue: in, or out and fluttering
		float far = clamp(dot(q, hd) / long_ - 0.3, 0.0, 1.0);
		v += hd * long_ * mix(-0.42, 0.34, tongue) - hu * long_ * 0.12 * tongue * far * far;
		v += hu * 0.0075 * far * far * sin(TIME * TAU * 5.0) * tongue;
	}
	// the coil breathes, and swells where the body slides through it
	float coil = 1.0 - smoothstep(9.0, 12.0, s);
	v += n * coil * smoothstep(0.0, 3.0, s) * (0.0007 * sin(slow * 6.0 - s * 0.8) + 0.0009 * high * sin(s * 2.2 - TIME * 3.0));
	// the tail's tip curls and, when they are roused, rattles
	float tip = 1.0 - clamp(s / 3.2, 0.0, 1.0);
	tip *= tip;
	v += tip * vec3(0.012 * sin(slow * 9.0 + vc.r * 7.0) + 0.006 * mood.z * sin(TIME * TAU * 8.0), 0.012 + 0.01 * sin(slow * 7.0 + vc.r * 4.0) + 0.012 * mood.z, 0.0);
	// the neck, joint by joint from the head down: every bend carries what is above it
	float bow = -0.3 * high;
	for (int j = 4; j >= 0; j--) {
		float w = smoothstep(joints[j].w, joints[j].w + 2.0, s);
		if (w <= 0.0) {
			continue;
		}
		vec3 a = vec3(0.0, 0.0, 0.035 * sin(slow * 8.0 - float(j) * 1.1 + vc.r * 8.0));
		if (j == 4) {
			a += vec3(tilt - 0.6 * ahead, 0.5 * turn_, -nod);
		} else if (j == 3) {
			a += vec3(-0.2 * ahead, 0.3 * turn_, 1.2 * bow);
		} else if (j == 2) {
			a += vec3(0.4 * ahead, 0.2 * turn_, -2.0 * bow + 0.2 * lean);
		} else if (j == 1) {
			a += vec3(0.4 * ahead, 0.0, 2.0 * bow + 0.3 * lean);
		} else {
			a += vec3(0.35 * ahead, 0.0, -bow + 0.5 * lean);
		}
		bend(v, n, joints[j].xyz, a * w);
	}
	v.y += 0.02 * high * smoothstep(11.0, 21.0, s);
	VERTEX = vec3(v.x * sd, v.yz);
	NORMAL = normalize(vec3(n.x * sd, n.yz));
}
// scales laid like tiles on their points: xy which scale, z how far up its own slope (0 tucked in .. 1 its free point), w its edge
vec4 scales(vec2 p) {
	float a = p.x + p.y;
	float b = p.x - p.y;
	vec2 f = vec2(fract(a), fract(b));
	float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	return vec4(floor(a), floor(b), (1.0 - f.x + f.y) * 0.5, e);
}
void fragment() {
	vec3 c;
	float glow = 0.07;
	float wet = 0.0;
	ROUGHNESS = 0.3;
	SPECULAR = 0.5;
	float sd = vc.r < 0.25 ? 1.0 : -1.0;
	vec3 q = vec3(rp.x * sd, rp.yz) - h0;
	vec3 l = vec3(dot(q, hs), dot(q, hu), dot(q, hd) / long_);      // on the head: to its left, up, neck to nose
	float mott = n3(rp * 60.0);
	if (pt < 0.5) {
		float row = UV2.x - mood.x;
		float around = abs(fract(UV.x + 0.5) - 0.5) * 2.0;             // 0 the belly .. 1 the back
		float near = clamp(1.5 - fwidth(row) * 2.4, 0.0, 1.0);
		vec4 s = scales(vec2(UV.x * 24.0, row));
		// a scale is one color all over, so the bands end in points the way a snake's do
		float r = (s.x - s.y) * 0.5;
		float seat = mix(row, r, near);
		float m = mod(seat + 1.0, 8.0);
		float band = smoothstep(0.2, 0.3, m) * smoothstep(3.3, 3.2, m);
		float rim = (1.0 - band) * (smoothstep(3.8, 3.7, m) + smoothstep(7.7, 7.8, m));
		float tone = rnd(ivec3(int(s.x), int(s.y), 3));
		vec3 g = mix(green, deep, 0.15 + 0.5 * (1.0 - around) + 0.25 * mott);
		g = mix(g, lime, 0.3 * tone * near);
		c = mix(g, ink, clamp(rim, 0.0, 1.0) * 0.92);
		c = mix(c, gold * (0.86 + 0.22 * tone), band);
		float keel = smoothstep(0.16, 0.02, abs(fract(UV.x * 24.0 + row) + fract(UV.x * 24.0 - row) - 1.0)) * smoothstep(0.1, 0.3, s.w);
		float edge = smoothstep(0.0, 0.13, s.w);
		c *= mix(1.0, (0.42 + 0.58 * edge) * (0.8 + 0.36 * s.z), near);
		c = mix(c, c * 1.5 + 0.03, keel * 0.45 * near);
		float h = (s.z * 0.8 + keel * 0.35) * edge;
		// the belly: one broad plate after another
		float bl = smoothstep(0.32, 0.285, around);
		float pl = fract(row * 0.5 + 0.18 * around);
		vec3 pc = mix(belly, gold, 0.06 + 0.22 * mott + 0.34 * smoothstep(0.08, 0.3, around)) * (0.8 + 0.14 * pl);
		pc *= mix(0.9, 0.5 + 0.5 * smoothstep(0.0, 0.14, pl), clamp(1.5 - fwidth(row) * 1.2, 0.0, 1.0));
		c = mix(c, pc, bl);
		h = mix(h, pl * 1.4 * smoothstep(1.0, 0.93, pl), bl);
		NORMAL = relief(VERTEX, NORMAL, h * 0.00062 * clamp(1.4 - fwidth(row) * 3.2, 0.0, 1.0));
		wet = 1.0 - 0.6 * bl;
		ROUGHNESS = mix(0.3, 0.42, bl);
	} else if (pt < 2.5) {
		float a = UV.x * TAU;
		bool roof = pt < 1.5 ? (sin(a) < -0.12 && l.z > 0.36) : (sin(a) > 0.12 && UV2.x > 0.08);
		if (roof) {
			// inside the mouth: wet, ridged
			c = mix(flesh, flesh * 0.45, smoothstep(0.75, 0.3, l.z));
			c *= 0.94 + 0.06 * sin(l.z * 90.0);
			ROUGHNESS = 0.2;
		} else {
			// shields on top of the head, small scales on the cheeks, a row of plates along the lips
			float near = clamp(1.5 - fwidth(l.z) * 34.0, 0.0, 1.0);
			vec2 p = vec2(l.x, l.z * long_) / 0.0062;
			float top = smoothstep(0.55, 0.75, sin(a)) * (pt < 1.5 ? 1.0 : 0.0);
			vec3 hx = hexes(top > 0.5 ? p : vec2(l.y - 0.0006, l.z * long_) / 0.0037 + 40.0);
			float edge = smoothstep(0.02, 0.13, hx.z);
			float tone = rnd(ivec3(int(round(hx.x * 2.0)) + 90, int(round(hx.y * 2.0)) + 90, 5));
			c = mix(green, deep, 0.2 + 0.3 * mott);
			c = mix(c, lime, 0.12 + 0.28 * tone);
			float lip = pt < 1.5 ? smoothstep(0.0028, 0.0014, l.y) * step(0.36, l.z) * step(-0.5, sin(a)) : 1.0;
			if (pt > 1.5) {
				lip = smoothstep(-0.95, -0.55, sin(a));
				c = mix(mix(belly, gold, 0.3), c, lip * 0.15);
			}
			float plate = smoothstep(0.03, 0.14, abs(fract(l.z * 13.0) - 0.5));
			vec3 lc = mix(belly, gold, 0.35);
			c = mix(c, lc, lip * 0.8);
			edge = mix(edge, plate, lip);
			// a black streak from the eye back to the corner of the mouth, gold above it, and a gold chevron on the crown
			float line_ = l.y - 0.0036 - 0.004 * (l.z - 0.66);
			float behind = smoothstep(0.7, 0.62, l.z) * smoothstep(0.12, 0.2, l.z) * step(0.0, 1.5 - pt);
			c = mix(c, ink, smoothstep(0.0019, 0.0012, abs(line_)) * behind);
			c = mix(c, gold, smoothstep(0.0011, 0.0006, abs(line_ - 0.0028)) * behind);
			float chev = l.z - 0.3 + abs(l.x) / long_ * 0.95;
			float on_top = smoothstep(0.35, 0.55, sin(a)) * step(0.0, 1.5 - pt);
			c = mix(c, ink, smoothstep(0.062, 0.05, abs(chev)) * on_top);
			c = mix(c, gold, smoothstep(0.036, 0.026, abs(chev)) * on_top);
			// nostrils
			vec2 nos = vec2(abs(l.x) - 0.0052, (l.z - 0.915) * long_);
			c = mix(c, ink, smoothstep(0.0013, 0.0008, length(nos * vec2(1.0, 0.8))) * step(0.0008, l.y) * step(0.0, 1.5 - pt));
			c *= mix(1.0, 0.5 + 0.5 * edge, near);
			NORMAL = relief(VERTEX, NORMAL, edge * 0.00035 * near);
			wet = 1.0;
		}
	} else if (pt < 3.5) {
		// a gold eye, slit from top to bottom
		float sg = l.x > 0.0 ? 1.0 : -1.0;
		vec3 n = normalize(vec3(on.x * sd, on.yz));
		vec3 f = normalize(hs * sg * 0.86 + hd * 0.42 + hu * 0.14);
		vec3 h = normalize(cross(hu, f));
		vec2 e = vec2(dot(n, h), dot(n, normalize(cross(f, h))));
		float d = length(e) + (dot(n, f) < 0.0 ? 2.0 : 0.0);
		c = mix(vec3(1.0, 0.86, 0.25), vec3(0.93, 0.45, 0.05), smoothstep(0.2, 0.8, d + 0.12 * sin(atan(e.y, e.x) * 24.0)));
		c = mix(c, ink, smoothstep(0.76, 0.86, d));
		c = mix(c, ink * 0.4, smoothstep(0.03, -0.03, abs(e.x) - mood.y * (1.0 - pow(min(abs(e.y) / 0.8, 1.0), 2.0))) * step(d, 0.9));
		glow = 0.55;
		ROUGHNESS = 0.05;
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c = mix(c, vec3(1.0), 0.8 * smoothstep(0.86, 0.95, rr.y));
	} else if (pt < 4.5) {
		c = bone;
		ROUGHNESS = 0.2;
		glow = 0.12;
	} else {
		c = mix(red, red * 0.45, pt > 5.2 ? UV2.x * 0.7 : 0.0);
		glow = 0.15;
	}
	if (wet > 0.0) {
		// the sheen: sky on the scales, a blue-green gleam where they turn away
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
		c += (vec3(0.17, 0.23, 0.18) + c * 0.35) * smoothstep(0.6, 0.97, rr.y) * wet;
		c += vec3(0.02, 0.17, 0.15) * f * wet;
	}
	ALBEDO = lin(c);
	EMISSION = lin(c) * glow;
}
"""
