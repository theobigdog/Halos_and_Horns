# King's crown: thirteen tall horns standing round the head on a wide leather band, tallest in front, ivory going to burnt-dark
# tips, each in an iron socket riveted to the band. Between them cut red stones in gold claws, studs, two rows of stitching.
# The band is laid round whatever head it's given like a real strap. The stones light up softly one after another.
# His horns are his court, and he is not patient (COURT, a round of 12 s from TIME): three times they drum round the band like
# fingers on a throne's arm, each stone flaring as it is passed; then the whole court bows, front to back, and stands up again.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_king"
const CROWN_LABEL := "King's crown"
const LIES_ON_HEAD := true       # (fitted over hair and shell too: Characters.crown_hull)

const HORNS := 13
const GIRTH := 0.1258          # how far out from the head's middle the band runs on a usual head; it slides down till it does
const TILT := 0.105            # the band sits this much higher in front (radians)
const HALF := 0.0198           # half the band's width
const STEPS := 66              # columns of the band
const DIRS := 48
# the parts, as the shader knows them
const LEATHER := 0.0
const HORN := 1.0
const IRON := 2.0
const GOLD := 3.0
const STONE := 4.0
const STUD := 5.0

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "KingHorns"
	var key := hash(hull)
	if not _cache.has(key):
		_cache[key] = _build(hull)
	var made: Array = _cache[key]
	n.set_meta("card_time", 5.2)
	C.put(n, "Crown", made[0], C.mat("king", COURT + SHADER, {"hide": "#6b3d20", "hide2": "#2c170d", "thread": "#d8b878", "ivory": "#e9dcb9", "amber": "#96622f", "char_": "#17110f",
			"iron": "#767b86", "iron2": "#34363d", "rust": "#7c3a18", "ruby": "#d80a16", "wine": "#3a0006", "spark": "#ff9c84"})).extra_cull_margin = 0.06
	var glow: String = C.GLOW.replace("void vertex()", COURT + "void vertex()").replace("bright = vc.g * (1.0 - breathe + breathe * sin(TIME * 1.2 + vc.r * TAU));", "bright = vc.g * lit(vc.r);")
	C.put(n, "Glow", made[1], C.mat("king_glow", glow, {"tint": "#ff2a1c", "core": "#ffb09a", "breathe": 0.0},
			"unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled")).extra_cull_margin = 0.04
	n.set_meta("card_lift", 0.2)   # (its Wardrobe card seen from lower down, to show the band and its stones: outfit_thumbs.gd card_lift)
	return n


# ---- the band's way round a head ----

# The head as the band sees it: the plane it lies in, and how far out the head reaches there, all round, at the band's lower
# edge, middle and upper edge: `strap` pulled tight like a belt, `skin` the head itself (which may be hollow under the strap).
static func _fit(hull: PackedVector3Array) -> Dictionary:
	var h: Dictionary = C.head(hull)
	var top: float = h["top"]
	var up := Vector3(0, cos(TILT), -sin(TILT))
	var fw := Vector3(0, sin(TILT), cos(TILT))
	var out := {"up": up, "fw": fw, "u": 1.0, "o": Vector3(0, top - 0.09, h["z"]), "strap": [], "skin": []}
	if hull.is_empty():
		for l in 3:
			var ring := PackedFloat32Array()
			for i in DIRS:
				ring.append(GIRTH - 0.004 * (l - 1))
			out["strap"].append(ring)
			out["skin"].append(ring)
		return out
	# slide down from the top until the head is wide enough (a hair bun or a crest is passed over)
	var widths := []
	var most := 0.0
	var y := top - 0.05
	while y > top - 0.2:
		var x := 0.0
		var z0 := INF
		var z1 := -INF
		for p in hull:
			if absf(p.y - y - (p.z - float(h["z"])) * tan(TILT)) < 0.016:
				x = maxf(x, absf(p.x))
				z0 = minf(z0, p.z)
				z1 = maxf(z1, p.z)
		var w := (x + (z1 - z0) * 0.5) * 0.5 if z1 > z0 else 0.0
		widths.append([y, w, (z0 + z1) * 0.5])
		most = maxf(most, w)
		y -= 0.006
	var want := minf(GIRTH, most * 0.95)
	for w: Array in widths:
		if float(w[1]) >= want:
			out["o"] = Vector3(0, w[0], w[2])
			out["o"].y += (float(w[2]) - float(h["z"])) * tan(TILT)
			out["u"] = clampf(float(w[1]) / GIRTH, 0.7, 1.8)
			break
	var o: Vector3 = out["o"]
	var u: float = out["u"]
	# the head's reach in every direction, height by height, then across the band's three levels
	var near := []
	for p in hull:
		var q := p - o
		var v := q.dot(up)
		if absf(v) < 0.075 * u:
			near.append(Vector3(q.x, v, q.dot(fw)))
	var step := 0.0125 * u
	var reach := []            # [direction][height] -> the farthest point's distance that way
	var close := []            # the same, of the points right in that direction only
	for i in DIRS:
		var a := TAU * i / DIRS
		var r := PackedFloat32Array()
		r.resize(13)
		r.fill(-1.0)
		reach.append(r)
		var c := PackedFloat32Array()
		c.resize(3)
		c.fill(-1.0)
		close.append(c)
	for q: Vector3 in near:
		var b := clampi(roundi(q.y / step) + 6, 0, 12)
		for i in DIRS:
			var a := TAU * i / DIRS
			reach[i][b] = maxf(reach[i][b], q.x * sin(a) + q.z * cos(a))
		var i0 := posmod(roundi(atan2(q.x, q.z) / TAU * DIRS), DIRS)
		var rr := Vector2(q.x, q.z).length()
		for l in 3:
			if absf(q.y - (l - 1) * HALF * u) < 0.008 * u:
				for d in [-1, 0, 1]:
					var k := posmod(i0 + d, DIRS)
					close[k][l] = maxf(close[k][l], rr)
	for l in 3:
		var at := 6.0 + (l - 1) * HALF * u / step
		var sup := PackedFloat32Array()
		for i in DIRS:
			var best := -1.0
			for b0 in 13:
				if float(reach[i][b0]) < 0.0 or b0 > at:
					continue
				for b1 in range(ceili(at), 13):
					if float(reach[i][b1]) >= 0.0:
						best = maxf(best, lerpf(reach[i][b0], reach[i][b1], (at - b0) / float(b1 - b0) if b1 > b0 else 0.0))
			sup.append(best if best > 0.0 else GIRTH * u)
		var strap := PackedFloat32Array()
		var skin := PackedFloat32Array()
		for i in DIRS:
			var r := INF
			for j in range(-10, 11):
				r = minf(r, sup[posmod(i + j, DIRS)] / cos(TAU * j / DIRS))
			strap.append(r)
			skin.append(minf(r, close[i][l]) if float(close[i][l]) > r * 0.75 else r)
		out["strap"].append(strap)
		out["skin"].append(skin)
	return out


# A ring's radius at any angle (0 the front, a quarter turn his left).
static func _at(ring: PackedFloat32Array, a: float) -> float:
	var f := fposmod(a / TAU, 1.0) * DIRS
	var i := int(f)
	return lerpf(ring[i % DIRS], ring[(i + 1) % DIRS], f - i)


# ---- the crown ----

static func _build(hull: PackedVector3Array) -> Array:
	var f := _fit(hull)
	var u: float = f["u"]
	var up: Vector3 = f["up"]
	var fw: Vector3 = f["fw"]
	var o: Vector3 = f["o"]
	var strap: Array = f["strap"]
	# a point on the band: angle, height (-1 .. 1 across it), how far proud of the strap's line
	var on := func(a: float, h: float, d: float) -> Vector3:
		# (it leans in with the head, but only half as much, as stiff leather does)
		var r := lerpf(_at(strap[1], a), _at(strap[2] if h > 0.0 else strap[0], a), absf(h) * (0.55 if h > 0.0 else 0.8))
		return o + (Vector3(1, 0, 0) * sin(a) + fw * cos(a)) * (r + d * u) + up * h * HALF * u
	# even steps round it by length
	var len := [0.0]
	for i in range(1, 361):
		len.append(float(len[-1]) + (on.call(TAU * i / 360.0, 0.0, 0.008) as Vector3).distance_to(on.call(TAU * (i - 1) / 360.0, 0.0, 0.008)))
	var round_: float = len[-1]
	var angle := func(s: float) -> float:
		var want := fposmod(s, 1.0) * round_
		var i := 0
		var j := 360
		while j - i > 1:
			var m := (i + j) / 2
			if float(len[m]) <= want:
				i = m
			else:
				j = m
		return TAU * (i + (want - float(len[i])) / maxf(float(len[j]) - float(len[i]), 1e-6)) / 360.0
	# the band's own axes at an angle: outward, along
	var axes := func(a: float) -> Array:
		var t := ((on.call(a + 0.06, 0.0, 0.008) as Vector3) - (on.call(a - 0.06, 0.0, 0.008) as Vector3)).normalized()
		return [t.cross(up).normalized() * (1.0 if t.cross(up).dot(on.call(a, 0.0, 0.008) - o) > 0.0 else -1.0), t]

	var b = C.bag()
	# the leather: tucked into the head above and below, its edges rounded over
	var rows := []
	var uvs := []
	var uv2s := []
	for st: Array in [[1.0, -0.006, 0.0], [1.02, 0.0022, 0.02], [0.985, 0.0058, 0.05], [0.88, 0.0076, 0.1], [0.5, 0.0083, 0.27], [0.0, 0.0086, 0.5], [-0.5, 0.0083, 0.73], [-0.88, 0.0076, 0.9],
			[-0.985, 0.0058, 0.95], [-1.02, 0.0022, 0.98], [-1.0, -0.006, 1.0]]:
		var row := []
		var uvr := []
		var uv2r := []
		for i in STEPS + 1:
			var s := float(i) / STEPS
			var a: float = angle.call(s) if i < STEPS else TAU
			var p: Vector3 = on.call(a, st[0], st[1])
			if float(st[1]) < 0.0:
				# (the hidden edge goes right down to the head, wherever that is under the strap)
				var l := 2 if float(st[0]) > 0.0 else 0
				var r := minf(_at(f["skin"][l], a), _at(strap[l], a)) - 0.005 * u
				p = o + (Vector3(1, 0, 0) * sin(a) + fw * cos(a)) * r + up * float(st[0]) * HALF * u * (0.8 if l == 0 else 0.62)
			row.append(p)
			uvr.append(Vector2(s, st[2]))
			uv2r.append(Vector2(s * round_ / u, float(st[0]) * HALF))
		rows.append(row)
		uvs.append(uvr)
		uv2s.append(uv2r)
	b.group()
	b.paint(Color(0, 0, 0), LEATHER)
	var base: int = b.v.size()
	for i in rows.size():
		for j in STEPS + 1:
			b.add(rows[i][j], uvs[i][j], uv2s[i][j])
	for i in rows.size() - 1:
		for j in STEPS:
			var q := base + i * (STEPS + 1) + j
			b.idx.append_array([q, q + STEPS + 2, q + STEPS + 1, q, q + 1, q + STEPS + 2])
	var g = C.bag()
	for i in HORNS:
		# ---- a horn in its socket ----
		var s := (i + 0.5) / HORNS
		var a: float = angle.call(s)
		var ax: Array = axes.call(a)
		var out: Vector3 = ax[0]
		var along: Vector3 = ax[1]
		var front := pow(0.5 + 0.5 * cos(TAU * s), 1.15)
		var h1 := K.hash1(i * 3.7 + 1.0)
		var h2 := K.hash1(i * 5.9 + 2.0)
		var tall := (lerpf(0.112, 0.2, front) + (0.022 if i % 2 == 0 else 0.0) * lerpf(1.0, 0.5, front) + 0.012 * (h1 - 0.5)) * u
		var r0 := lerpf(0.0122, 0.0153, front) * u
		var foot: Vector3 = on.call(a, -0.3, 0.0098 + r0 / u * 0.36)
		var lean := out * 0.27 + up
		var sway := along * (h2 - 0.5) * 0.1
		var pts := [foot + lean * 0.002 * u, foot + lean * 0.02 * u, foot + (up * 0.36 + out * 0.15 + sway * 0.3) * tall, foot + (up * 0.7 + out * 0.245 + sway) * tall,
				foot + (up * 1.0 + out * 0.2 + sway * 1.5) * tall]
		var rad := func(t: float) -> float: return r0 * (pow(maxf(1.0 - t, 0.0), 0.82) * 0.97 + 0.03 * (1.0 - t)) + 0.0004
		var ph := h1 * TAU
		var from: int = b.v.size()
		var path := C.stem(b, pts, 14, 7, rad, Color(h1, h2, front, tall), HORN, func(t: float, w: float) -> float:
			return 1.0 + 0.07 * cos(2.0 * w + ph) + 0.035 * sin(t * 34.0) * smoothstep(0.62, 0.1, t), out)
		for v in range(from, b.v.size()):
			b.uv2[v].y = a / TAU      # (where it stands round the band, for the court's manners; color.a how tall it is)
		_socket(b, path, r0, out, u)
		# ---- a stone between it and the next ----
		var s2 := float(i) / HORNS
		var a2: float = angle.call(s2)
		var ax2: Array = axes.call(a2)
		var big := 1.36 if i == 0 else 1.0
		var seat: Vector3 = on.call(a2, 0.0, 0.0082)
		_stone(b, seat, ax2[0], ax2[1], up, big * u, i / float(HORNS))
		C.glow(g, seat + (ax2[0] as Vector3) * 0.009 * u, 0.029 * big * u, i / float(HORNS), 0.42)
		for sg: float in [1.0, -1.0]:
			_dome(b, on.call(a2, sg * (0.0146 if i > 0 else 0.0165) / HALF, 0.0077), ax2[0], ax2[1], 0.0024 * u, STUD)
	return [b.commit_rigid(), g.commit_rigid()]


# The iron cup a horn stands in, turned round the horn's own foot: a blunt point below, a rolled lip on top.
static func _socket(b, path: Array, r0: float, out: Vector3, u: float) -> void:
	var ax: Vector3 = ((path[2] as Vector3) - path[0]).normalized()
	var x: Vector3 = (out - ax * out.dot(ax)).normalized()
	var z := ax.cross(x)
	var foot: Vector3 = (path[0] as Vector3) - ax * 0.002 * u
	var rings := []
	var u2 := []
	for st: Array in [[-0.0175, 0.1], [-0.0158, 0.46], [-0.0105, 0.86], [-0.003, 1.12], [0.0165, 1.17], [0.0178, 1.33], [0.0208, 1.38], [0.0236, 1.27], [0.0222, 0.9]]:
		var ring := []
		for j in 10:
			var a := TAU * (j + 0.5) / 10.0
			ring.append(foot + ax * float(st[0]) * u + (x * cos(a) + z * sin(a)) * r0 * float(st[1]))
		rings.append(ring)
		u2.append(Vector2(float(st[0]) / 0.0238, 0.0))
	b.group()
	b.paint(Color(K.hash1(foot.x * 91.0), 0.0, 0.0), IRON)
	_turned(b, rings, u2)
	# the rivet that holds it
	_dome(b, foot + ax * 0.007 * u + x * r0 * 1.13, x, z, 0.0031 * u, IRON)


# Rings joined in order, bottom to top, all faces looking the same way round (so a lip may turn over and go down inside).
static func _turned(b, rings: Array, u2: Array) -> void:
	var n: int = rings[0].size()
	var base: int = b.v.size()
	for i in rings.size():
		for j in n + 1:
			b.add(rings[i][j % n], Vector2(float(j) / n, float(i) / (rings.size() - 1)), u2[i])
	for i in rings.size() - 1:
		for j in n:
			var q := base + i * (n + 1) + j
			b.idx.append_array([q, q + n + 1, q + n + 2, q, q + n + 2, q + 1])


# A rivet's or stud's round head.
static func _dome(b, p: Vector3, n: Vector3, along: Vector3, r: float, part: float) -> void:
	var x := (along - n * along.dot(n)).normalized()
	var y := n.cross(x)
	var rings := []
	for st: Array in [[-0.2, 1.0], [0.42, 0.88]]:
		var ring := []
		for j in 6:
			var a := TAU * j / 6.0
			ring.append(p + n * float(st[0]) * r + (x * cos(a) + y * sin(a)) * r * float(st[1]))
		rings.append(ring)
	b.group()
	b.paint(Color(0.5, 0.5, 0), part)
	b.tube(rings, false)
	var m: int = b.add(p + n * r * 0.9, Vector2(0.5, 1.0))
	var base: int = m - 6
	for j in 6:
		b.tri(m, base + j, base + (j + 1) % 6, n)


# A cut stone, flat facets round a flat top, in a gold collar with four claws bent over it.
static func _stone(b, seat: Vector3, out: Vector3, along: Vector3, up: Vector3, k: float, id: float) -> void:
	var q := func(a: float, r: float, d: float) -> Vector3:
		return seat + (along * cos(a) * 0.0075 + up * sin(a) * 0.0088) * r * k + out * d * k
	var rows := [[1.0, 0.0024], [1.0, 0.0038], [0.8, 0.0064], [0.5, 0.0076]]
	for i in 3:
		for j in 8:
			# (every facet by itself; its UV says how near its edge a point is)
			var a0 := TAU * j / 8.0
			var a1 := TAU * (j + 1) / 8.0
			var p := [q.call(a0, rows[i][0], rows[i][1]), q.call(a1, rows[i][0], rows[i][1]), q.call(a1, rows[i + 1][0], rows[i + 1][1]), q.call(a0, rows[i + 1][0], rows[i + 1][1])]
			b.group()
			b.paint(Color(id, K.hash1(i * 9.0 + j * 2.3), i / 3.0), STONE)
			var v := [b.add(p[0], Vector2(0, 0)), b.add(p[1], Vector2(1, 0)), b.add(p[2], Vector2(1, 1)), b.add(p[3], Vector2(0, 1))]
			var o2: Vector3 = ((p[0] as Vector3) + p[2]) * 0.5 - seat
			b.tri(v[0], v[1], v[2], o2)
			b.tri(v[0], v[2], v[3], o2)
	b.group()
	b.paint(Color(id, 0.5, 1.0), STONE)
	var m: int = b.add(q.call(0.0, 0.0, 0.0076), Vector2(0.5, 0.5))
	for j in 8:
		b.add(q.call(TAU * j / 8.0, 0.5, 0.0076), Vector2(0.5 + 0.5 * cos(TAU * j / 8.0), 0.5 + 0.5 * sin(TAU * j / 8.0)))
	for j in 8:
		b.tri(m, m + 1 + j, m + 1 + (j + 1) % 8, out)
	# the collar
	var rings := []
	for st: Array in [[1.35, -0.001], [1.28, 0.003], [1.08, 0.0038], [0.98, 0.002]]:
		var ring := []
		for j in 10:
			ring.append(q.call(TAU * j / 10.0, st[0], st[1]))
		rings.append(ring)
	b.group()
	b.paint(Color(id, 0.0, 0.0), GOLD)
	var base: int = b.v.size()
	for r: Array in rings:
		for p: Vector3 in r:
			b.add(p)
	for i in rings.size() - 1:
		for j in 10:
			var j2 := (j + 1) % 10
			var c := [base + i * 10 + j, base + i * 10 + j2, base + (i + 1) * 10 + j2, base + (i + 1) * 10 + j]
			var o3: Vector3 = (((b.v[c[0]] as Vector3) + b.v[c[2]]) * 0.5 - seat).normalized() * (1.0 if i < 1 else -0.3) + out
			b.tri(c[0], c[1], c[2], o3)
			b.tri(c[0], c[2], c[3], o3)
	for j in 4:
		var a := TAU * (j + 0.5) / 4.0
		b.group()
		b.paint(Color(id, 1.0, 0.0), GOLD)
		b.round_tube([q.call(a, 1.22, 0.001), q.call(a, 1.1, 0.0058), q.call(a, 0.76, 0.0078)], along, 4, func(t: float) -> float: return k * 0.0014 * (1.0 - 0.4 * t), false)


# What the court does. `at`: where round the band, 0 the front .. 1. A stone's light: a slow one going round the crown, once in
# 24 seconds, and a flare as the drumming passes.
const COURT := """
float drum(float at) {
	float x = fract(at + 0.5);                        // from his right ear round the front to his left
	float d = 0.0;
	for (int i = 0; i < 3; i++) {
		float t = mod(TIME, 12.0) - 0.8 - 1.25 * float(i) - x * 0.95;
		d += smoothstep(0.0, 0.1, t) * exp(-max(t - 0.1, 0.0) * 5.0) * cos(max(t - 0.1, 0.0) * 9.0);
	}
	return d;
}
float bow(float at) {
	float x = abs(fract(at + 0.5) - 0.5) * 2.0;       // 0 the front .. 1 the back
	float t = mod(TIME, 12.0) - 5.6 - 0.8 * x;
	return smoothstep(0.0, 0.7, t) * (1.0 - smoothstep(1.9, 2.5, t)) - 0.16 * smoothstep(2.1, 2.55, t) * (1.0 - smoothstep(2.6, 3.4, t));
}
float lit(float id) { return max(drum(id), 0.0) * 0.9 + 0.35 * max(bow(id), 0.0) + 0.22 + 0.78 * pow(0.5 + 0.5 * cos(TAU * (id - TIME / 24.0)), 7.0) + 0.3 * pow(0.5 + 0.5 * cos(TAU * (id - TIME / 24.0 + 0.5)), 9.0); }
"""

const SHADER := """
uniform vec3 hide; uniform vec3 hide2; uniform vec3 thread; uniform vec3 ivory; uniform vec3 amber; uniform vec3 char_; uniform vec3 iron; uniform vec3 iron2; uniform vec3 rust;
uniform vec3 ruby; uniform vec3 wine; uniform vec3 spark;
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	if (pt > 0.5 && pt < 1.5) {
		// a horn: tapped down into its cup, or bowing outward from it; its foot stays where it is
		float a = UV2.y * TAU;
		vec3 up = vec3(0.0, 0.994493, -0.104807);
		vec3 out_ = vec3(sin(a), up.z * -cos(a), up.y * cos(a));
		float far = UV2.x * COLOR.a;
		float b = 0.95 * bow(UV2.y);
		VERTEX += (out_ * 0.2 + up) * far * -0.62 * drum(UV2.y);
		VERTEX += out_ * far * sin(b) * (0.55 + 0.45 * UV2.x) - up * far * (1.0 - cos(b)) * (0.55 + 0.45 * UV2.x);
		NORMAL = normalize(NORMAL + (out_ * dot(NORMAL, up) - up * dot(NORMAL, out_)) * -sin(b));
	}
}
void fragment() {
	vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c;
	float glow = 0.06;
	if (pt < 0.5) {
		// leather: a fine grain, darker in the middle, rubbed pale along both edges, two rows of waxed stitches in a groove
		float x = UV2.x;
		float y = UV2.y;
		float edge = clamp(abs(y) / 0.0198, 0.0, 1.05);
		float big = n3(rp * 46.0);
		float mid = n3(rp * 130.0 + 7.0);
		float near = clamp(1.6 - fwidth(x) * 900.0, 0.0, 1.0);
		float grain = n3(vec3(x, y, 0.0) * 620.0) * 0.6 + n3(vec3(x * 1.3, y, 3.0) * 1250.0) * 0.4;
		c = mix(hide, hide2, 0.25 + 0.5 * smoothstep(0.35, 0.7, big) + 0.2 * mid);
		c *= 0.86 + 0.28 * mix(0.5, grain, near);
		float worn = smoothstep(0.83, 1.0, edge + 0.16 * (mid - 0.5));
		c = mix(c, vec3(0.74, 0.5, 0.29), worn * 0.62);
		// scratches, and creases across it where it bends
		float crease = smoothstep(0.06, 0.0, abs(n3(vec3(x * 120.0, y * 26.0, 1.0)) - 0.5)) * smoothstep(0.45, 0.62, n3(rp * 60.0 + 4.0)) * step(edge, 0.97);
		c *= 1.0 - 0.45 * crease;
		float row = abs(abs(y) - 0.0174);
		float groove = smoothstep(0.0017, 0.0007, row);
		float p = x / 0.0056 + (y > 0.0 ? 0.0 : 0.5);
		float st = abs(fract(p) - 0.5) * 0.0056;
		float px = max(fwidth(x), fwidth(y));
		float stitch = smoothstep(0.0021 + px * 0.5, 0.0019 - px * 0.5, st + 0.35 * row) * smoothstep(0.00105 + px * 0.5, 0.0007 - px * 0.4, row);
		float hole = smoothstep(0.0011, 0.0005, length(vec2(abs(st - 0.0026), row)));
		c = mix(c, hide2 * 0.5, max(groove * 0.62, hole));
		c = mix(c, thread * (0.72 + 0.3 * smoothstep(0.0008, 0.0, row)) * (0.85 + 0.3 * mid), stitch);
		float h = grain * 0.00016 * near - crease * 0.0004 - groove * 0.0005 + stitch * 0.0009 * smoothstep(0.0012, 0.0, row);
		NORMAL = relief(VERTEX, NORMAL, h * clamp(1.5 - px * 700.0, 0.0, 1.0));
		ROUGHNESS = mix(0.52, 0.7, max(worn, stitch));
		SPECULAR = 0.4;
		rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c += vec3(0.16, 0.12, 0.09) * smoothstep(0.55, 0.95, rr.y) * (1.0 - stitch) * 0.7;
	} else if (pt < 1.5) {
		// horn: ivory with long grain and growth rings, honey brown farther up, burnt black at the tip with fine cracks in the char
		float t = UV2.x;
		float a = UV.x;
		float wob = n3(vec3(cos(a * TAU) * 2.0, sin(a * TAU) * 2.0, t * 7.0 + vc.r * 40.0));
		float fib = n3(vec3(a * 34.0, t * 5.0, vc.r * 50.0)) * 0.6 + n3(vec3(a * 78.0, t * 11.0, vc.g * 50.0)) * 0.4;
		float near = clamp(1.7 - fwidth(a) * 26.0, 0.0, 1.0);
		float k = t + 0.2 * (wob - 0.5) + 0.06 * (fib - 0.5);
		c = mix(ivory, amber, smoothstep(0.26, 0.6, k));
		c = mix(c, char_, smoothstep(0.5, 0.8, k));
		c *= 0.8 + 0.3 * mix(0.5, fib, near);
		float ring_ = 0.5 + 0.5 * sin(t * (62.0 + 16.0 * vc.g) + 2.4 * wob);
		float low = smoothstep(0.55, 0.12, t);
		c = mix(c, amber * 0.8, low * smoothstep(0.45, 0.0, ring_) * 0.5);
		c = mix(c, amber * 0.42, smoothstep(0.17, 0.09, t));                 // (grime down in the socket)
		float cw = fwidth(a) * 7.0;
		float crack = smoothstep(0.05 + cw, 0.0, abs(n3(vec3(a * 15.0, t * 3.2, vc.r * 30.0 + 9.0)) - 0.5)) * 0.05 / (0.05 + cw * 0.5) * smoothstep(0.42, 0.62, n3(vec3(a * 5.0, t * 6.0, vc.g * 40.0))) * near;
		c = mix(c, amber * 0.34, crack * 0.62);
		float burnt = smoothstep(0.55, 0.8, k);
		float flake = smoothstep(0.1, 0.0, abs(n3(rp * vec3(260.0, 120.0, 260.0)) - 0.5)) * burnt * clamp(1.6 - fwidth(rp.y) * 900.0, 0.0, 1.0);
		c = mix(c, vec3(0.33, 0.27, 0.24), flake * 0.45);
		NORMAL = relief(VERTEX, NORMAL, (ring_ * low * 0.00055 + fib * 0.00028 * near - flake * 0.0002));
		rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		ROUGHNESS = mix(0.36, 0.5, burnt);
		SPECULAR = 0.45;
		c += mix(vec3(0.1, 0.09, 0.06), vec3(0.12, 0.13, 0.16), burnt) * smoothstep(0.55, 0.95, rr.y);
		c *= 1.0 - 0.22 * pow(1.0 - face, 2.0);
		glow = 0.07;
	} else if (pt < 2.5 || pt > 4.5) {
		// iron: forged, hammer dents, bright where it is rubbed, rust in the low places; the studs are the same, polished
		float dent = n3(rp * 210.0);
		float fine = n3(rp * 620.0);
		float near = clamp(1.6 - length(fwidth(rp)) * 420.0, 0.0, 1.0);
		NORMAL = relief(VERTEX, NORMAL, (dent * 0.0009 + fine * 0.00012) * near);
		rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		float stud = step(4.5, pt);
		c = metal(iron2, iron * mix(0.8, 1.15, stud), vec3(0.86, 0.88, 0.92), rr);
		float lip = pt < 2.5 && vc.g < 0.5 ? smoothstep(0.7, 0.86, UV2.x) * smoothstep(1.02, 0.94, UV2.x) : 0.0;
		c = mix(c, vec3(0.75, 0.77, 0.8), lip * 0.35 * (0.5 + dent));
		float r = smoothstep(0.52, 0.78, n3(rp * 90.0 + 3.0) + 0.25 * (fine - 0.5)) * (1.0 - lip) * (1.0 - stud);
		c = mix(c, rust * (0.6 + 0.7 * fine), r * 0.55);
		if (pt < 2.5 && vc.g < 0.4) {
			// two lines cut round the cup
			float ln = min(abs(UV2.x - 0.5), abs(UV2.x - 0.39));
			c *= 1.0 - 0.6 * smoothstep(0.035 + fwidth(UV2.x) * 0.5, 0.015, ln);
		}
		c *= 1.0 - 0.5 * (pt < 2.5 && vc.g < 0.5 ? smoothstep(-0.2, -0.6, UV2.x) : 0.0);
		METALLIC = 0.3;
		ROUGHNESS = mix(0.46, 0.75, r);
		glow = 0.09;
	} else if (pt < 3.5) {
		// old gold, dark in its corners
		float n = n3(rp * 240.0);
		c = gilt(rr) * (0.8 + 0.25 * n);
		c = mix(c, vec3(0.28, 0.15, 0.04), 0.4 * smoothstep(0.5, 0.75, n3(rp * 120.0 + 5.0)));
		METALLIC = 0.35;
		ROUGHNESS = 0.36;
		glow = 0.12;
	} else {
		// a cut stone: each facet throws back its own tone, the depths are wine dark, a spark along the edges
		float on = lit(vc.r);
		vec2 e = min(UV, 1.0 - UV);
		float w = max(fwidth(UV.x), fwidth(UV.y));
		bool table = vc.b > 0.9 && vc.g > 0.49 && vc.g < 0.51;
		float rim = table ? smoothstep(0.42, 0.5, length(UV - 0.5)) : smoothstep(0.1 + w, 0.02, min(e.x, e.y));
		float tone = fract(vc.g * 7.13 + 0.35 * rr.x + 0.25 * rr.y);
		c = mix(wine, ruby, clamp(0.05 + 0.75 * tone * tone + 0.3 * on, 0.0, 1.0));
		if (table) {
			// the back facets, seen through the flat top
			vec2 q = (UV - 0.5) * 2.0 + vec2(rr.x, rr.y) * 0.25;
			float an = atan(q.y, q.x) / TAU * 8.0;
			float cell = rnd(ivec3(int(floor(an + 8.0)), length(q) > 0.5 ? 1 : 0, 3));
			c = mix(wine, ruby, 0.12 + 0.6 * cell + 0.25 * on);
		}
		c = mix(c, spark, rim * 0.13 + 0.6 * smoothstep(0.78, 0.97, rr.y));
		ROUGHNESS = 0.16;
		SPECULAR = 0.6;
		glow = 0.16 + 0.95 * on;
	}
	ALBEDO = lin(c);
	EMISSION = lin(c) * glow;
}
"""
