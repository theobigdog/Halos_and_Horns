# Neon sign: two glass tubes bent into rings, pink outside and blue inside and a little higher, lit by the gas in them. Each
# has its gap, where the tube's ends turn down into black rubber boots with wires. Black clips hold them over a slim black
# ring; a small transformer sits in the pink one's gap at the back with a loose curl of cable, whose plug isn't in anything. The light
# swells slowly, and now and then one tube sinks a little and comes back.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "angel"
const CROWN := "halo_neon"
const CROWN_LABEL := "Neon sign"

# The two tubes: [ring radius, height, the glass's radius, the gas's radius, where its gap is (degrees; 90 the front, 270 the back),
#  how far each side of that it ends]
const TUBES := [[0.1610, 0.0, 0.0066, 0.0048, 270.0, 10.0], [0.1405, 0.0140, 0.0060, 0.0043, 52.0, 7.5]]
const BACK_R := 0.1495         # the black ring: its middle and height
const BACK_Y := -0.0190
const CLIPS := [90.0, 24.0, 330.0, 294.0, 234.0, 197.0, 150.0]

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var h := C.halo("NeonHalo", hull, 0.084, -0.12)
	h[0].set_meta("card_lift", 0.8)   # (its Wardrobe card seen from higher up, or the ring is a thin line: outfit_thumbs.gd card_lift)
	# (a hood that runs far back would reach the hanging plug: over such a head the sign floats a little higher)
	var inv := (h[1] as Node3D).transform.affine_inverse()
	var lift := 0.0
	for p in hull:
		var q := inv * p
		if absf(q.x) < 0.05 and q.z < -0.14 and q.z > -0.21:
			lift = maxf(lift, q.y + 0.107)
	(h[1] as Node3D).position.y += minf(lift, 0.045) * (h[1] as Node3D).scale.y
	var cols := {"deep0": "#ff0f7c", "gas0": "#ff3f9e", "pale0": "#ffb8da", "deep1": "#0a3dff", "gas1": "#148cff", "pale1": "#9fdcff"}
	C.put(h[1], "Works", _mesh("works"), C.mat("neon_works", SWELL + WORKS, cols)).extra_cull_margin = 0.02
	C.put(h[1], "Gas", _mesh("gas"), C.mat("neon_gas", SWELL + GAS, cols, "unshaded, shadows_disabled"))
	C.put(h[1], "GlowAir", _mesh("air"), C.mat("neon_air", SWELL + AIR, cols, "unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled"))
	C.put(h[1], "Glass", _mesh("glass"), C.mat("neon_glass", SWELL + GLASS, cols, "blend_mix, depth_draw_never, shadows_disabled"))
	return h[0]


static func _mesh(what: String) -> ArrayMesh:
	if not _cache.has(what):
		var b = C.bag()
		match what:
			"works": _works(b)
			"gas":
				for i in 2:
					b.group()
					b.paint(Color(i, 0, 0), 0.0)
					b.round_tube(_run(i, 0.004), Vector3.UP, 6, func(_t: float) -> float: return TUBES[i][3])
			"glass":
				for i in 2:
					b.group()
					b.paint(Color(i, 0, 0), 0.0)
					b.round_tube(_run(i, 0.0), Vector3.UP, 8, func(_t: float) -> float: return TUBES[i][2], false)
			"air":
				# the glow in the air round each tube: a wide soft sleeve that fades to nothing at its edge
				for i in 2:
					b.group()
					b.paint(Color(i, 0, 0), 0.0)
					b.round_tube(_round(i, 1.0, 40), Vector3.UP, 8, func(_t: float) -> float: return 0.025, false)
		_cache[what] = b.commit_rigid()
	return _cache[what]


# ---------------- the tubes ----------------

static func _round(i: int, over: float, n: int) -> Array:
	var q: Array = TUBES[i]
	var a0 := deg_to_rad(float(q[4]) + float(q[5]) + over)
	var a1 := deg_to_rad(float(q[4]) + 360.0 - float(q[5]) - over)
	var out := []
	for j in n + 1:
		out.append(C.radial(lerpf(a0, a1, float(j) / n)) * float(q[0]) + Vector3(0, q[1], 0))
	return out


# A tube's path: round the ring, both ends bent down; `short` how much sooner the gas stops than the glass.
static func _run(i: int, short: float) -> Array:
	var ring := _round(i, 3.4, 52)
	var out := []
	for e: int in [0, 1]:
		var p: Vector3 = ring[0] if e == 0 else ring[-1]
		var on: Vector3 = p - (ring[1] if e == 0 else ring[-2])
		on = (on - Vector3.UP * on.y).normalized()
		var r := 0.0095
		var bend := []
		for g: float in [22.0, 45.0, 68.0, 90.0]:
			var a := deg_to_rad(g)
			bend.append(p + on * sin(a) * r - Vector3.UP * (1.0 - cos(a)) * r)
		bend.append((bend[-1] as Vector3) - Vector3.UP * (0.0125 - short))
		if e == 0:
			bend.reverse()
			out = bend + ring
		else:
			out.append_array(bend)
	return out


# Where a tube's end goes down into its boot (e 0 the first end, 1 the last).
static func _end(i: int, e: int) -> Vector3:
	var p := _run(i, 0.0)
	return p[0] if e == 0 else p[-1]


# ---------------- the black works ----------------

# kinds of black: 0 painted metal, 1 rubber, 2 the box's enamel, 3 white china, 4 bare steel, 5 the pilot lamp
static func _works(b) -> void:
	var ink := Color.BLACK
	# the ring behind it all, a slim flat bar on edge
	b.paint(ink, 0.0)
	_lathe(b, BACK_R, [Vector2(-0.0036, BACK_Y - 0.0026), Vector2(-0.0026, BACK_Y - 0.0036), Vector2(0.0026, BACK_Y - 0.0036), Vector2(0.0036, BACK_Y - 0.0026),
			Vector2(0.0036, BACK_Y + 0.0026), Vector2(0.0026, BACK_Y + 0.0036), Vector2(-0.0026, BACK_Y + 0.0036), Vector2(-0.0036, BACK_Y + 0.0026)], 50)
	for a: float in CLIPS:
		_clip(b, deg_to_rad(a))
	for i in 2:
		for e in 2:
			_boot(b, _end(i, e))
	# the blue tube's wires go down and along the ring, the pink one's straight into the transformer
	var box := C.radial(deg_to_rad(270.0)) * 0.1685 + Vector3(0, -0.0255, 0)
	for e in 2:
		var s := -1.0 if e == 0 else 1.0
		var p := _end(1, e) - Vector3(0, 0.0095, 0)
		var a := atan2(p.z, p.x)
		_wire(b, [p + Vector3(0, 0.002, 0), p - Vector3(0, 0.004, 0), C.radial(a - s * 0.05) * 0.1435 + Vector3(0, BACK_Y - 0.0050, 0), C.radial(a - s * 0.13) * 0.1495 + Vector3(0, BACK_Y - 0.0052, 0),
				C.radial(a - s * 0.24) * 0.1490 + Vector3(0, BACK_Y - 0.0046, 0), C.radial(a - s * 0.30) * 0.1490 + Vector3(0, BACK_Y - 0.0010, 0)], 0.0014, 12)
		p = _end(0, e) - Vector3(0, 0.0095, 0)
		var x := signf(p.x) * 0.0112
		_china(b, box + Vector3(x, -0.0103, 0))
		_wire(b, [p + Vector3(0, 0.002, 0), p - Vector3(0, 0.0045, 0), Vector3(lerpf(p.x, x, 0.45), box.y - 0.0205, lerpf(p.z, box.z, 0.5)), box + Vector3(x, -0.0195, 0), box + Vector3(x, -0.0150, 0)], 0.0014, 10)
	_box(b, box)
	_cable(b, box)


# Turned round the upright at radius rr: `prof` the section, closed, every side a face of its own.
static func _lathe(b, rr: float, prof: Array, segs: int) -> void:
	for i in prof.size():
		var p: Vector2 = prof[i]
		var q: Vector2 = prof[(i + 1) % prof.size()]
		b.group()
		var v := []
		for j in segs + 1:
			var d := C.radial(TAU * j / segs)
			v.append([b.add(d * (rr + p.x) + Vector3(0, p.y, 0), Vector2(float(j) / segs, 0)), b.add(d * (rr + q.x) + Vector3(0, q.y, 0), Vector2(float(j) / segs, 1))])
		for j in segs:
			var out := C.radial(TAU * (j + 0.5) / segs) * (q.y - p.y) + Vector3(0, p.x - q.x, 0)
			b.tri(v[j][0], v[j + 1][0], v[j + 1][1], out)
			b.tri(v[j][0], v[j + 1][1], v[j][1], out)


# A box between two corners in the frame f.
static func _block(b, f: Transform3D, p: Vector3, q: Vector3) -> void:
	for ax in 3:
		for s in 2:
			var o := Vector3.ZERO
			o[ax] = 1.0 if s == 1 else -1.0
			var c := []
			for uv: Array in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var w := Vector3.ZERO
				w[ax] = q[ax] if s == 1 else p[ax]
				w[(ax + 1) % 3] = [p, q][uv[0]][(ax + 1) % 3]
				w[(ax + 2) % 3] = [p, q][uv[1]][(ax + 2) % 3]
				c.append(w)
			b.group()
			var v := []
			for k in 4:
				v.append(b.add(f * (c[k] as Vector3), [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)][k]))
			b.tri(v[0], v[1], v[2], f.basis * o)
			b.tri(v[0], v[2], v[3], f.basis * o)


# One of the holders: a foot on the ring, a bar across, and an arm up to each tube ending in a spring clip round the glass.
static func _clip(b, a: float) -> void:
	var f := Transform3D(Basis(C.radial(a), Vector3.UP, -C.around(a)), Vector3.ZERO)
	b.paint(Color.BLACK, 0.0)
	var y := BACK_Y + 0.0036
	_block(b, f, Vector3(BACK_R - 0.0050, BACK_Y - 0.0046, -0.0034), Vector3(BACK_R + 0.0050, y + 0.0010, 0.0034))
	_block(b, f, Vector3(BACK_R - 0.0021, y + 0.0008, -0.0019), Vector3(BACK_R + 0.0021, y + 0.0044, 0.0019))
	var x0: float = float(TUBES[1][0]) - 0.0017
	var x1: float = float(TUBES[0][0]) + 0.0017
	_block(b, f, Vector3(x0, y + 0.0042, -0.0023), Vector3(x1, y + 0.0070, 0.0023))
	for i in 2:
		var q: Array = TUBES[i]
		var g: float = q[2]
		var top: float = float(q[1]) - g
		if top > y + 0.0075:
			_block(b, f, Vector3(float(q[0]) - 0.0017, y + 0.0068, -0.0017), Vector3(float(q[0]) + 0.0017, top - 0.0006, 0.0017))
		# the clip: a strap round the under side of the tube, its two ends turned out a little
		var pts := []
		for k in 9:
			var w := lerpf(-218.0, 38.0, k / 8.0)
			var r := g + (0.0007 if k > 0 and k < 8 else 0.0018)
			pts.append(Vector2(cos(deg_to_rad(w)), sin(deg_to_rad(w))) * r + Vector2(q[0], q[1]))
		for k in 8:
			var p: Vector2 = pts[k]
			var n: Vector2 = pts[k + 1]
			var c := Vector2(q[0], q[1])
			var p2 := p + (p - c).normalized() * 0.0011
			var n2 := n + (n - c).normalized() * 0.0011
			var mid := ((p + n) * 0.5 - c).normalized()
			for s: Array in [[p2, n2, 0.0027, -0.0027, p2, n2, Vector3(mid.x, mid.y, 0)], [p2, n2, 0.0027, 0.0027, p, n, Vector3(0, 0, 1)], [p2, n2, -0.0027, -0.0027, p, n, Vector3(0, 0, -1)],
					[p, n, 0.0027, -0.0027, p, n, Vector3(-mid.x, -mid.y, 0)]]:
				if absf((s[6] as Vector3).z) < 0.5 and s[0] == p and k > 1 and k < 6:
					continue                                           # (the inner side lies against the glass)
				b.group()
				var e := [b.add(f * Vector3(s[0].x, s[0].y, s[2])), b.add(f * Vector3(s[1].x, s[1].y, s[2])), b.add(f * Vector3(s[5].x, s[5].y, s[3])), b.add(f * Vector3(s[4].x, s[4].y, s[3]))]
				b.tri(e[0], e[1], e[2], f.basis * (s[6] as Vector3))
				b.tri(e[0], e[2], e[3], f.basis * (s[6] as Vector3))


# Something turned about the upright through p: rows of [radius, height].
static func _post(b, p: Vector3, prof: Array, sides: int) -> void:
	var rings := []
	for q: Array in prof:
		var ring := []
		for j in sides:
			ring.append(p + C.radial(TAU * j / sides) * float(q[0]) + Vector3(0, q[1], 0))
		rings.append(ring)
	b.group()
	b.tube(rings, true)


static func _boot(b, p: Vector3) -> void:
	b.paint(Color.BLACK, 1.0)
	_post(b, p, [[0.0070, 0.0082], [0.0082, 0.0074], [0.0082, 0.0052], [0.0070, 0.0044], [0.0081, 0.0030], [0.0081, 0.0010], [0.0068, 0.0002], [0.0078, -0.0012], [0.0072, -0.0044], [0.0036, -0.0080], [0.0026, -0.0098]], 9)


static func _china(b, p: Vector3) -> void:
	b.paint(Color.WHITE, 3.0)
	_post(b, p, [[0.0046, 0.0004], [0.0046, -0.0010], [0.0030, -0.0016], [0.0040, -0.0026], [0.0028, -0.0036], [0.0033, -0.0046], [0.0018, -0.0056]], 8)


static func _wire(b, pts: Array, r: float, n: int, sides := 5) -> void:
	b.group()
	b.paint(Color.BLACK, 1.0)
	b.round_tube(K.spline(pts, n), Vector3(0.3, 0.1, 1.0).normalized(), sides, func(_t: float) -> float: return r)


# The transformer: a small enamel box with its edges cut, two straps up to the ring, cooling fins, a pilot lamp.
static func _box(b, c: Vector3) -> void:
	var half := Vector3(0.0170, 0.0105, 0.0100)
	var cut := 0.0022
	b.paint(Color.BLACK, 2.0)
	# six faces, twelve cut edges, eight corners
	for ax in 3:
		for s: float in [1.0, -1.0]:
			var u := (ax + 1) % 3
			var w := (ax + 2) % 3
			var p := []
			for k: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var q := Vector3.ZERO
				q[ax] = half[ax] * s
				q[u] = (half[u] - cut) * k[0]
				q[w] = (half[w] - cut) * k[1]
				p.append(q)
			_face(b, c, p)
		for s1: float in [1.0, -1.0]:
			for s2: float in [1.0, -1.0]:
				var u := (ax + 1) % 3
				var w := (ax + 2) % 3
				var p := []
				for k: Array in [[-1, 0], [1, 0], [1, 1], [-1, 1]]:
					var q := Vector3.ZERO
					q[ax] = (half[ax] - cut) * k[0]
					q[u] = (half[u] - (cut if k[1] == 0 else 0.0)) * s1
					q[w] = (half[w] - (0.0 if k[1] == 0 else cut)) * s2
					p.append(q)
				_face(b, c, p)
	for k in 8:
		var s := Vector3(1 if k & 1 else -1, 1 if k & 2 else -1, 1 if k & 4 else -1)
		_face(b, c, [s * (half - Vector3(0, cut, cut)), s * (half - Vector3(cut, 0, cut)), s * (half - Vector3(cut, cut, 0))])
	var at := Transform3D(Basis(), c)
	# the two straps that hold it to the ring
	b.paint(Color.BLACK, 0.0)
	for s: float in [-1.0, 1.0]:
		var x := s * 0.0105
		_block(b, at, Vector3(x - 0.0024, half.y - 0.0008, -0.0060), Vector3(x + 0.0024, half.y + 0.0012, 0.0226))
	# fins on the side away from the head
	b.paint(Color.BLACK, 2.0)
	for k in 5:
		var x := -0.0118 + k * 0.0042
		_block(b, at, Vector3(x - 0.0008, -0.0070, -half.z - 0.0028), Vector3(x + 0.0008, 0.0066, -half.z + 0.0004))
	b.paint(Color.WHITE, 5.0)
	b.group()
	b.blob(c + Vector3(0.0116, 0.0030, -half.z), 4, 8, func(d: Vector3) -> Vector3: return d * Vector3(0.0024, 0.0024, 0.0020))


static func _face(b, c: Vector3, p: Array) -> void:
	b.group()
	var m := Vector3.ZERO
	for q: Vector3 in p:
		m += q / p.size()
	var v := []
	for q: Vector3 in p:
		v.append(b.add(c + q, Vector2(q.x, q.y) * 40.0))
	for k in range(1, v.size() - 1):
		b.tri(v[0], v[k], v[k + 1], m)


# The cable: out of the box's bottom, one loose curl, and a plug on it that is plugged into nothing.
static func _cable(b, c: Vector3) -> void:
	var at := []
	for p: Vector3 in [Vector3(0, -0.0115, 0), Vector3(0.0005, -0.0175, -0.0005), Vector3(0.0065, -0.0275, -0.0030), Vector3(0.0170, -0.0315, -0.0060), Vector3(0.0245, -0.0245, -0.0095),
			Vector3(0.0175, -0.0155, -0.0125), Vector3(0.0060, -0.0215, -0.0145), Vector3(0.0035, -0.0350, -0.0145), Vector3(0.0065, -0.0480, -0.0140)]:
		at.append(c + p)
	_wire(b, at, 0.0023, 38, 6)
	# where it leaves the box
	_post(b, c - Vector3(0, 0.0105, 0), [[0.0052, 0.0006], [0.0052, -0.0026], [0.0040, -0.0032], [0.0040, -0.0052], [0.0030, -0.0070]], 8)
	# the plug: a grip with ridges, a flat head, two steel pins
	var p: Vector3 = at[-1]
	var on := (p - (at[-2] as Vector3)).normalized()
	var u := on.cross(Vector3(0, 0, 1)).normalized()
	var w := on.cross(u)
	var rings := []
	for q: Array in [[-0.0060, 0.0027, 0.0027], [-0.0050, 0.0040, 0.0038], [-0.0036, 0.0033, 0.0032], [-0.0022, 0.0044, 0.0040], [-0.0008, 0.0036, 0.0034], [0.0008, 0.0056, 0.0042], [0.0024, 0.0088, 0.0050], [0.0088, 0.0088, 0.0050], [0.0096, 0.0080, 0.0043]]:
		var ring := []
		for j in 10:
			var a := TAU * j / 10.0
			ring.append(p + on * float(q[0]) + u * cos(a) * float(q[1]) + w * sin(a) * float(q[2]))
		rings.append(ring)
	b.group()
	b.tube(rings, true)
	b.paint(Color.WHITE, 4.0)
	for s: float in [-1.0, 1.0]:
		_block(b, Transform3D(Basis(u, on, u.cross(on)), p), Vector3(s * 0.0042 - 0.0009, 0.0090, -0.0021), Vector3(s * 0.0042 + 0.0009, 0.0190, 0.0021))


# ---------------- shaders ----------------

# How bright each tube is now (0 the pink one, 1 the blue): a slow swell, and every half minute or so one of them sinks for a few
# seconds. Every period divides an hour, when TIME starts over.
const SWELL := """
uniform vec3 deep0; uniform vec3 gas0; uniform vec3 pale0; uniform vec3 deep1; uniform vec3 gas1; uniform vec3 pale1;
float swell(float which) {
	float s = 0.95 + 0.05 * sin(TIME * TAU / (which < 0.5 ? 9.0 : 7.5) + which * 2.0);
	float dip = pow(0.5 + 0.5 * cos(TIME * TAU / (which < 0.5 ? 36.0 : 30.0) + (which < 0.5 ? 2.6 : 4.4)), 22.0);
	return s * (1.0 - 0.55 * dip);
}
"""

const GAS := """
void fragment() {
	float i = vc.r;
	vec3 deep = i < 0.5 ? deep0 : deep1;
	vec3 gas = i < 0.5 ? gas0 : gas1;
	vec3 pale = i < 0.5 ? pale0 : pale1;
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	// deep color at the edge, brightest along the middle; faint clouds of it drift along the tube
	float drift = n3(rp * 60.0 + vec3(TIME * 0.35, 0.0, TIME * 0.2)) * 0.6 + n3(rp * 140.0 - vec3(0.0, TIME * 0.4, 0.0)) * 0.4;
	vec3 c = mix(deep, gas, smoothstep(0.1, 0.62, face));
	c = mix(c, pale, smoothstep(0.62, 1.0, face) * (0.62 + 0.25 * drift));
	// the ends, by the electrodes, glow deeper
	float s = swell(i);
	float low = 1.0 - smoothstep(0.35, 1.0, s);
	c = mix(c, deep, low * 0.55);
	ALBEDO = lin(c) * (1.4 + 0.16 * drift) * mix(0.55, 1.0, s);
}
"""

const AIR := """
void fragment() {
	float i = vc.r;
	float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float s = swell(i);
	vec3 c = i < 0.5 ? mix(deep0, gas0, 0.35) : mix(deep1, gas1, 0.55);
	float soft = pow(face, 4.2) * smoothstep(0.0, 0.045, min(UV.y, 1.0 - UV.y));
	ALBEDO = lin(c) * 1.15;
	ALPHA = soft * 0.44 * s * s;
}
"""

# Clear glass: nearly nothing where you look straight through it, a pale rim, and the sky's shine along its top.
const GLASS := """
void fragment() {
	float i = vc.r;
	vec3 gas = i < 0.5 ? gas0 : gas1;
	vec3 n = normalize(NORMAL);
	float face = clamp(dot(n, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - face, 2.0);
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, n);
	float shine = smoothstep(0.72, 0.9, rr.y) + 0.35 * smoothstep(0.1, 0.0, abs(rr.y - 0.2)) * step(face, 0.75);
	float s = swell(i);
	vec3 c = mix(gas, vec3(1.0), 0.28 + 0.6 * clamp(shine, 0.0, 1.0));
	ALBEDO = lin(c) * 0.5;
	EMISSION = lin(c) * (0.34 * s + 0.3 * shine);
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	ALPHA = clamp(0.05 + 0.5 * rim + 0.5 * shine, 0.0, 0.85) * smoothstep(0.0, 0.22, face);
}
"""

const WORKS := """
varying vec3 ln;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	ln = NORMAL;
	// the loose cable swings a little, more the lower it hangs
	float w = smoothstep(-0.040, -0.095, rp.y) * step(rp.z, -0.1);
	VERTEX.x += w * (0.0050 * sin(TIME * 1.1) + 0.0015 * sin(TIME * 1.9 + 1.0));
	VERTEX.z += w * 0.0030 * sin(TIME * 0.83 + 2.0);
}
// what a glowing ring of radius r at height y throws on this spot
float lit(float r, float y, vec3 n) {
	vec3 to = vec3(normalize(rp.xz) * r, y).xzy - rp;
	float d = max(length(to) - 0.0055, 0.0);
	return (0.3 + 0.7 * max(dot(n, normalize(to)), 0.0)) / (1.0 + pow(d / 0.0085, 2.0));
}
void fragment() {
	float h = 0.0;
	vec3 c;
	float rough = 0.4;
	float spec = 0.5;
	float met = 0.0;
	vec3 glow = vec3(0.0);
	float far = clamp(1.6 - length(fwidth(rp)) / 0.0011, 0.0, 1.0);
	if (pt > 1.5 && pt < 2.5) {
		// hammered enamel: small round dimples
		h = (n3(rp * 620.0) * 0.6 + n3(rp * 1300.0) * 0.4) * 0.0002 * far;
	}
	NORMAL = relief(VERTEX, NORMAL, h);
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	float sky = smoothstep(0.0, 0.9, rr.y);
	float old = n3(rp * 70.0) * 0.6 + n3(rp * 230.0) * 0.4;
	if (pt < 0.5) {
		c = mix(vec3(0.075, 0.075, 0.09), vec3(0.36, 0.38, 0.44), sky * sky);
		c = mix(c, vec3(0.45, 0.43, 0.42), 0.2 * smoothstep(0.62, 0.85, old));
		rough = 0.34; met = 0.25;
	} else if (pt < 1.5) {
		c = mix(vec3(0.06, 0.06, 0.068), vec3(0.2, 0.2, 0.23), sky);
		c *= 0.85 + 0.3 * old;
		rough = 0.62;
	} else if (pt < 2.5) {
		c = mix(vec3(0.13, 0.15, 0.19), vec3(0.42, 0.47, 0.56), sky * 0.8);
		c = mix(c, vec3(0.1, 0.1, 0.12), 0.4 * smoothstep(0.55, 0.3, old));
		rough = 0.45; met = 0.1;
	} else if (pt < 3.5) {
		c = mix(vec3(0.62, 0.6, 0.58), vec3(0.98, 0.97, 0.94), smoothstep(-0.6, 0.5, rr.y));
		c = mix(c, vec3(1.0), 0.8 * smoothstep(0.82, 0.93, rr.y));
		rough = 0.15;
	} else if (pt < 4.5) {
		c = silver(rr);
		rough = 0.25; met = 0.4;
	} else {
		c = vec3(1.0, 0.42, 0.08);
		glow = lin(mix(vec3(1.0, 0.3, 0.04), vec3(1.0, 0.8, 0.4), smoothstep(0.5, 1.0, dot(NORMAL, VIEW)))) * (0.85 + 0.15 * sin(TIME * TAU / 6.0));
		rough = 0.2;
	}
	vec3 n = normalize(ln);
	float a = lit(0.1610, 0.0, n) * swell(0.0);
	float b = lit(0.1405, 0.0140, n) * swell(1.0);
	float take = pt < 1.5 ? 0.13 : 0.3;
	glow += (lin(mix(deep0, gas0, 0.5)) * a + lin(mix(deep1, gas1, 0.5)) * b) * take;
	ALBEDO = lin(c);
	METALLIC = met;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = lin(c) * 0.06 + glow;
}
"""
