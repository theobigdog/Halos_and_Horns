# The demon cadet's crown, "horns_patch" (cadet_demon.gd): two swept horns wound out of patch cable, one black and one plum
# lead side by side round a core of light, thick at the root and finer toward the point. The light shines out between the turns,
# magenta below and orange above, and a slow swell climbs it. Each horn stands in a chrome socket and ends in a jack plug; one
# loose lead hangs from the left horn to the right.
# A horn is built with its root at the origin, for his left side (x mirrored for the right), as big as his helmet wants it;
# crown_kit.gd finds where it goes on any other head, and it is scaled to that head's width.
# UV2.x: how far along the horn (0 socket .. 1 point). CUSTOM0.w is the part: 0 black lead, 1 plum lead, 2 the light inside,
# 3 chrome, 4 insulation, 5 the loose lead, 6 knurled grip, 7 the lit ring in the socket.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const L = preload("res://scripts/tall/cadet_look.gd")

const DIR := Vector3(0.66, 0.74, 0.1)          # where on the head the left one stands
const HELMET_K := 1.17                          # crown_kit's measure of his helmet: horns are drawn at that size
# the wound part's middle: out and up, back a little, then in again
const PATH := [Vector3(-0.004, -0.004, 0.0), Vector3(0.042, 0.046, 0.007), Vector3(0.09, 0.103, 0.007), Vector3(0.128, 0.175, -0.01),
		Vector3(0.135, 0.25, -0.044), Vector3(0.105, 0.31, -0.09)]
const FAT := [[0.0, 0.05], [0.12, 0.0495], [0.35, 0.044], [0.6, 0.0355], [0.8, 0.0275], [1.0, 0.0205]]      # outside the turns
const LEAD := 0.4                               # a lead's own radius, as a share of that
const GAP := 1.3                                # from one turn to the next, in lead widths: the light shows between
const PLUG := 0.128                             # the plug's length past the last turn
const LOOSE := [0.6, 0.34]                      # where on the left and the right horn the loose lead is plugged in

static var _cache := {}


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "HornsPatch"
	n.set_meta("card_lift", 0.2)
	var mat: Material = materials()[0]
	var h := C.head(hull_pts)
	# (a small head gets horns a little big for it, a wide one a little small)
	var s := clampf(pow(float(h["k"]) / HELMET_K, 0.75), 0.62, 1.35)
	var at := {}
	for side: float in [1.0, -1.0]:
		var mi := C.put(n, "Cadet_HornL" if side > 0.0 else "Cadet_HornR", _horn(side), mat, true)
		var p := C.root(hull_pts, DIR, side, 0.0)
		# (on a narrow or pointed head the two sockets would run into each other: a little further down its sides)
		var tight := maxf(0.07 * s - absf(p.x), 0.0)
		mi.position = p + Vector3(side, -0.75, 0.0) * tight
		mi.scale = Vector3.ONE * s
		at[side] = mi.position
	# the loose lead, from horn to horn, clear of whatever is on top of the head between them
	var ends := []
	for q: Array in [[1.0, LOOSE[0]], [-1.0, LOOSE[1]]]:
		var side: float = q[0]
		var l := _line(side)
		var m := _on(l, float(q[1]))
		var inward := Vector3(-side, 0.1, -0.35)
		inward = (inward - (m[3] as Vector3) * inward.dot(m[3])).normalized()
		ends.append([(at[side] as Vector3) + ((m[0] as Vector3) + inward * K.curve(FAT, q[1]) * 0.72) * s, inward])
	var top := -INF
	for p in hull_pts:
		if absf(p.x) < 0.12 and p.z < (float(h["z"]) + 0.05):
			top = maxf(top, p.y)
	var cable := C.put(n, "Cadet_HornLead", _loose(ends, top + 0.022 if top > -INF else -INF, s), mat)
	cable.extra_cull_margin = 0.02
	return n


static func materials() -> Array:
	return [K.material("cadet_horns_patch", "shader_type spatial;\nrender_mode diffuse_burley;\n" + L.UNIFORMS + C.LIB + C.VARY + SHADER, L.params("demon"))]


# ---------------- the horn's own line ----------------

static func _line(side: float) -> Dictionary:
	var key := "line%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var path: Array = K.spline(PATH.map(func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z)), 120)
	var acc := [0.0]
	for i in range(1, path.size()):
		acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	_cache[key] = {"path": path, "fr": K.frames(path, Vector3(0, 0, 1)), "acc": acc, "long": acc[-1]}
	return _cache[key]


# [middle, side, up, along] at t (0..1, by length).
static func _on(l: Dictionary, t: float) -> Array:
	var acc: Array = l["acc"]
	var want := clampf(t, 0.0, 1.0) * float(acc[-1])
	var i := clampi(acc.bsearch(want) - 1, 0, acc.size() - 2)
	var f := clampf((want - float(acc[i])) / maxf(float(acc[i + 1]) - float(acc[i]), 1e-6), 0.0, 1.0)
	var fr: Array = l["fr"]
	return [(l["path"][i] as Vector3).lerp(l["path"][i + 1], f), (fr[i][0] as Vector3).lerp(fr[i + 1][0], f).normalized(),
			(fr[i][1] as Vector3).lerp(fr[i + 1][1], f).normalized(), (fr[i][2] as Vector3).lerp(fr[i + 1][2], f).normalized()]


# ---------------- the meshes ----------------

static func _horn(side: float) -> ArrayMesh:
	var key := "horn%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var b = C.bag()
	var l := _line(side)
	var share := float(l["long"]) / (float(l["long"]) + PLUG)       # (UV2.x runs on over the plug)
	# the light inside
	var rings := []
	var uv2s := []
	for i in 13:
		var t := i / 12.0
		var m := _on(l, t)
		var r := K.curve(FAT, t) * (1.0 - 1.35 * LEAD)
		var ring := []
		for j in 7:
			var a := TAU * j / 7.0
			ring.append((m[0] as Vector3) + ((m[1] as Vector3) * cos(a) + (m[2] as Vector3) * sin(a)) * r)
		rings.append(ring)
		uv2s.append(Vector2(t * share, 0))
	b.group()
	b.paint(Color.WHITE, 2.0)
	b.tube(rings, false, uv2s)
	# the two leads, wound side by side (each turn as far from the last as they are thick there)
	for strand in 2:
		var t := 0.03
		var a := PI * strand
		var run := 0.0
		var rows := []
		while t < 1.005:
			var fat := K.curve(FAT, minf(t, 1.0))
			var c := fat * LEAD
			var m := _on(l, t)
			var rad := (m[1] as Vector3) * cos(a) * side + (m[2] as Vector3) * sin(a)      # (the right horn wound the other way)
			rows.append([(m[0] as Vector3) + rad * (fat - c), rad, m[3], c, t, run])
			var da := TAU / lerpf(12.0, 10.0, t)
			var dt := da / TAU * 2.0 * (2.0 * c * GAP) / float(l["long"])
			run += da * (fat - c) / c
			a += da
			t += dt
		_lead(b, rows, float(strand), share)
	# the socket it stands in, and the plug it ends in
	var m0 := _on(l, 0.0)
	_turned(b, Vector3.ZERO, Vector3(DIR.x * side, DIR.y, DIR.z).lerp(m0[3], 0.4), 14, 0.0, [
		[4.0, [[-0.06, 0.048], [-0.014, 0.0665], [-0.004, 0.0675], [0.0005, 0.0655]]],
		[3.0, [[0.0, 0.0675], [0.003, 0.0708], [0.0085, 0.0698], [0.0115, 0.0645], [0.012, 0.0605]]],
		[7.0, [[0.0115, 0.0608], [0.0165, 0.0598]]],
		[6.0, [[0.0155, 0.0605], [0.0175, 0.0642], [0.031, 0.0618], [0.033, 0.058]]],
		[3.0, [[0.0325, 0.0592], [0.035, 0.0618], [0.0405, 0.0605], [0.043, 0.0565], [0.0415, 0.05]]]])
	var m1 := _on(l, 1.0)
	var end := (m1[0] as Vector3) - (m1[3] as Vector3) * 0.006
	_turned(b, end, m1[3], 10, share, [
		[3.0, [[0.0, 0.0165], [0.0015, 0.0238], [0.006, 0.0245], [0.0085, 0.0225]]],
		[6.0, [[0.0085, 0.0215], [0.034, 0.0185], [0.037, 0.0165]]],
		[3.0, [[0.0365, 0.0185], [0.0385, 0.0196], [0.0425, 0.019], [0.044, 0.014], [0.045, 0.0128], [0.0665, 0.0123]]],
		[4.0, [[0.0662, 0.0134], [0.0712, 0.0133]]],
		[3.0, [[0.071, 0.0119], [0.0845, 0.0115]]],
		[4.0, [[0.0842, 0.0126], [0.0892, 0.0124]]],
		[3.0, [[0.089, 0.0098], [0.0925, 0.0098], [0.099, 0.0129], [0.107, 0.0125], [0.12, 0.0078], [0.129, 0.0034], [0.1325, 0.0004]]]])
	_cache[key] = b.commit_rigid()
	return _cache[key]


# One wound lead: only the side of it that shows (its back lies against the light). UV.x across that side (0.5 its outside),
# UV.y along it in its own radii.
static func _lead(b, rows: Array, part: float, share: float) -> void:
	var sides := 5
	b.group()
	b.paint(Color.WHITE, part)
	var base: int = b.v.size()
	for q: Array in rows:
		for j in sides:
			var f := lerpf(-1.95, 1.95, j / float(sides - 1))
			var d := (q[1] as Vector3) * cos(f) + (q[2] as Vector3) * sin(f)
			b.add((q[0] as Vector3) + d * float(q[3]), Vector2(j / float(sides - 1), q[5]), Vector2(float(q[4]) * share, 0))
	for i in rows.size() - 1:
		var mid: Vector3 = ((rows[i][0] as Vector3) + (rows[i + 1][0] as Vector3)) * 0.5
		for j in sides - 1:
			var p := base + i * sides + j
			var out: Vector3 = (b.v[p] + b.v[p + 1] + b.v[p + sides] + b.v[p + sides + 1]) * 0.25 - mid
			b.tri(p, p + 1, p + sides + 1, out)
			b.tri(p, p + sides + 1, p + sides, out)


# A turned piece from `c` along `axis`: strips of [part, [[along, radius]..]], each smooth in itself with a hard edge to the next.
# Its outside lies to the right of the way a strip runs (up a rim, in over its top). UV.x round it, UV.y along the strip; UV2
# (where on the horn, along in model units). flute: every other of its corners drawn in by this share (a knob's grip).
static func _turned(b, c: Vector3, axis: Vector3, segs: int, t0: float, strips: Array, flute := 0.0) -> void:
	var ax := axis.normalized()
	var sd := ax.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var up := sd.cross(ax)
	for s: Array in strips:
		b.group()
		b.paint(Color.WHITE, s[0])
		var prof: Array = s[1]
		var fl := flute if s.size() > 2 else 0.0
		var base: int = b.v.size()
		for i in prof.size():
			var h: float = prof[i][0]
			for j in segs + 1:
				var a := TAU * (j % segs) / segs
				var r: float = float(prof[i][1]) * (1.0 - fl * float((j % segs) % 2))
				b.add(c + ax * h + (sd * cos(a) + up * sin(a)) * r, Vector2(float(j) / segs, float(i) / (prof.size() - 1)),
						Vector2(t0 + (h / PLUG * (1.0 - t0) if t0 > 0.0 else 0.0), h))
		for i in prof.size() - 1:
			var dh := float(prof[i + 1][0]) - float(prof[i][0])
			var dr := float(prof[i + 1][1]) - float(prof[i][1])
			for j in segs:
				var a := TAU * (j + 0.5) / segs
				var out := (sd * cos(a) + up * sin(a)) * dh - ax * dr
				var p := base + i * (segs + 1) + j
				b.tri(p, p + 1, p + segs + 2, out)
				b.tri(p, p + segs + 2, p + segs + 1, out)


# The loose lead between two places [where, the way it comes out], hanging no lower than `low`, with a small plug at each end.
static func _loose(ends: Array, low: float, s: float) -> ArrayMesh:
	var a: Vector3 = ends[0][0]
	var z: Vector3 = ends[1][0]
	var key := "lead%s%s%.3f%.3f" % [a.snappedf(0.001), z.snappedf(0.001), low, s]
	if _cache.has(key):
		return _cache[key]
	var b = C.bag()
	var da: Vector3 = ends[0][1]
	var dz: Vector3 = ends[1][1]
	var a1 := a + da * 0.036 * s
	var z1 := z + dz * 0.036 * s
	# (hung between them by its own weight, but never into the head)
	var span := a1.distance_to(z1)
	var drop := minf(0.105 * s, maxf((a1.y + z1.y) * 0.5 - low, 0.012) * 1.25)
	var p1 := a1 + da * span * 0.24 + Vector3(0, -drop * 1.25, 0)
	var p2 := z1 + dz * span * 0.24 + Vector3(0, -drop * 1.25, 0)
	var path := []
	for i in 27:
		path.append(a1.bezier_interpolate(p1, p2, z1, i / 26.0))
	b.group()
	b.paint(Color.WHITE, 5.0)
	b.round_tube(path, Vector3(0, 0, 1), 6, func(_t: float) -> float: return 0.0082 * s, false)
	for e: Array in [[a, da], [z, dz]]:
		_turned(b, e[0], e[1], 8, 0.0, [
			[3.0, [[-0.004 * s, 0.0118 * s], [0.004 * s, 0.0128 * s], [0.007 * s, 0.0122 * s]]],
			[6.0, [[0.0068 * s, 0.0132 * s], [0.024 * s, 0.0124 * s], [0.031 * s, 0.0098 * s], [0.04 * s, 0.0084 * s]]]])
	_cache[key] = b.commit_rigid()
	return _cache[key]


const SHADER := """
void vertex() { rp = CUSTOM0.xyz; pt = CUSTOM0.w; vc = COLOR.rgb; }
void fragment() {
	float t = UV2.x;
	float px = length(fwidth(rp));
	float calm = clamp(1.35 - px * 95.0, 0.0, 1.0);            // 1 up close .. 0 where a turn is only a few pixels
	// the light inside: magenta at the head, orange at the point, a slow swell climbing it
	vec3 hot = mix(light_col, light2_col, smoothstep(0.12, 0.8, t));
	float p = fract(t * 1.1 - TIME * 0.2);
	float swell = smoothstep(0.0, 0.42, p) * (1.0 - smoothstep(0.42, 1.0, p));
	float power = 0.6 + 0.45 * swell;
	// braid: two sets of threads crossing over and under
	vec2 q = vec2(UV.x * 3.9 + UV.y, UV.x * 3.9 - UV.y) * (pt > 4.5 ? 0.0 : 1.15);
	if (pt > 4.5 && pt < 5.5) { q = vec2(UV.x * 10.0 + UV2.x * 120.0, UV.x * 10.0 - UV2.x * 120.0); }
	vec2 f = fract(q) - 0.5;
	float over = mod(floor(q.x) + floor(q.y), 2.0);
	float th = 1.0 - 3.6 * (over < 0.5 ? f.x * f.x : f.y * f.y);
	float fine = clamp(1.6 - length(fwidth(q)) * 1.6, 0.0, 1.0);
	float wear = n3(rp * 60.0) * 0.6 + n3(rp * 170.0) * 0.4;
	// knurling on the grips
	float kn = UV.x * 26.0;
	float kfine = clamp(1.6 - fwidth(kn) * 2.0, 0.0, 1.0);
	float ridge = 0.5 + 0.5 * cos(kn * 6.2831853);
	float hgt = 0.0;
	if (pt < 1.5 || (pt > 4.5 && pt < 5.5)) { hgt = th * 0.00085 * fine; }
	else if (pt > 5.5 && pt < 6.5) { hgt = ridge * 0.0011 * kfine; }
	else if (pt > 2.5 && pt < 3.5) { hgt = wear * 0.00022 * calm; }
	NORMAL = relief(VERTEX, normalize(NORMAL), hgt);
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	vec3 c = rubber_col;
	vec3 e = vec3(0.0);
	float rough = 0.6;
	float metalness = 0.0;
	if (pt < 1.5) {
		// the wound leads: black, and plum, scuffed on their outside; the light only reaches the flanks that face the next turn
		c = pt < 0.5 ? rubber_col * 1.2 : mix(wood_col, panel_hi_col, 0.4) * 1.12;
		c *= mix(0.95, 0.58 + 0.55 * th, fine);
		c = mix(c, c * 1.6 + 0.06, 0.55 * smoothstep(0.58, 0.78, wear) * smoothstep(0.45, 0.2, abs(UV.x - 0.5)));
		c = mix(c, panel_hi_col * 1.3, 0.3 * smoothstep(0.1, 0.8, rr.y) * smoothstep(0.42, 0.1, abs(UV.x - 0.5)));
		float flank = smoothstep(0.52, 1.0, abs(UV.x * 2.0 - 1.0));
		e = lin(hot) * mix(0.16, flank * flank * 0.95, calm) * power;
		rough = 0.52;
	} else if (pt < 2.5) {
		c = hot * 0.4;
		vec3 core = mix(hot, vec3(1.0, 0.92, 0.86), 0.3 + 0.25 * swell);
		e = lin(core) * power * mix(1.1, 1.45, calm);
	} else if (pt < 3.5) {
		c = metal(metal_dark_col * 0.75, metal_col * 1.08, vec3(0.92, 0.89, 0.97), rr);
		// (never black on its shaded side; a bright band slides round it as you pass)
		c = mix(c, metal_col * (0.7 + 0.32 * smoothstep(-0.6, 0.8, rr.y)), 0.45);
		c = mix(c, vec3(0.95, 0.92, 1.0), 0.4 * smoothstep(0.35, 0.95, sin(5.0 * (rr.x * 0.62 + rr.z * 0.78) + 0.8)));
		c = mix(c, metal_dark_col, 0.18 * smoothstep(0.55, 0.3, wear) * calm);
		// (the horn's own light on the chrome beside it)
		e = lin(c) * 0.2 + lin(hot) * 0.05 * power * clamp(-rr.y * 0.6 + 0.2, 0.0, 1.0) * smoothstep(0.9, 0.78, t);
		// (a little light of its own on the plugs, more toward their outline: from behind they stand against the sky)
		float out_ = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		e += lin(metal_col) * (0.1 + 0.3 * out_ * out_) * smoothstep(0.86, 0.93, t);
		rough = 0.27 + 0.1 * smoothstep(0.55, 0.3, wear);
		metalness = 0.12;
	} else if (pt < 4.5) {
		c = rubber_col * 0.7;
		rough = 0.4;
	} else if (pt < 5.5) {
		// the loose lead: hot magenta rubber with a little light running along it
		float g = fract(UV2.x * 1.0 - TIME * 0.15);
		float run = smoothstep(0.0, 0.3, g) * (1.0 - smoothstep(0.3, 0.75, g));
		c = mix(light_col, light2_col, 0.12) * mix(0.8, 0.6 + 0.32 * th, fine);
		e = lin(light_col) * (0.08 + 0.34 * run);
		rough = 0.5;
	} else if (pt < 6.5) {
		c = panel_hi_col * mix(0.72, 0.42 + 0.5 * ridge, kfine);
		c = mix(c, metal_col, 0.35 * smoothstep(0.62, 0.8, wear) * calm + 0.18 * smoothstep(0.2, 0.8, rr.y));
		rough = 0.45;
	} else {
		c = hot * 0.5;
		e = lin(mix(hot, vec3(1.0, 0.9, 0.9), 0.25)) * power * 1.15;
	}
	ALBEDO = lin(clamp(c, 0.0, 1.0));
	EMISSION = e;
	ROUGHNESS = rough;
	METALLIC = metalness;
	SPECULAR = 0.5;
	RIM = pt < 1.5 ? 0.25 : 0.0;
	RIM_TINT = 0.7;
}
"""
