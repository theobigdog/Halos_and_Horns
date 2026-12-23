# Chained: a pair of dark ridged horns wound from root to shoulder with heavy iron chain, real links, each a quarter turned to
# the next, spiked to the horn at both ends. A brass padlock hangs from the one on his left; from the other, on a short length
# of chain, an iron shackle that somebody has broken open. Rust sits in the crooks and the edges are rubbed bright.
extends RefCounted

const C = preload("res://scripts/tall/crowns/crown_kit.gd")
const K = preload("res://scripts/tall/tall_kit.gd")

const ROLE := "demon"
const CROWN := "horns_chained"
const CROWN_LABEL := "Chained"

const LINE := [Vector3(-0.018, -0.026, 0), Vector3(0.006, 0.006, 0.001), Vector3(0.034, 0.038, 0.002), Vector3(0.066, 0.082, -0.004), Vector3(0.089, 0.150, -0.014), Vector3(0.083, 0.220, -0.026), Vector3(0.050, 0.292, -0.034)]
# the chain: how thick its iron is (the half), and a link's middle line: half as long and half as wide as this
const WIRE := 0.0040
const HALF_L := WIRE * 4.1
const HALF_W := WIRE * 2.35
const FROM := 0.215              # where on the horn it is wound, and how many times round
const TO := 0.645
const TURNS := 2.58
const FIRST := 2.6              # where round the horn it starts (0 his outside, a quarter turn the front)

static var _cache := {}


static func crown(hull: PackedVector3Array) -> Node3D:
	var hook: Vector3 = _wound()["hook"]
	var n := C.pair("ChainedHorns", hull, Vector3(0.55, 0.83, 0.06), 0.02, _horn, C.mat("chained", LOOK, {"dark": "#15100f", "mid": "#4b382d", "tip": "#1d1513", "rust": "#70361a",
			"hook": hook, "wind": Vector4(FROM, TO, TURNS, FIRST / TAU)}))
	for h: MeshInstance3D in n.get_children():
		h.extra_cull_margin = 0.05
	return n


static func _r(t: float) -> float:
	return 0.0325 * pow(1.0 - t, 0.72) * (1.0 + 0.10 * smoothstep(0.16, 0.0, t)) + 0.0008


# its ridges: rings that swell slowly and drop off short, closer together toward the tip
static func _ridge(t: float, _a: float) -> float:
	var f := fposmod(17.0 * (t + 0.35 * t * t), 1.0)
	return 1.0 + 0.055 * smoothstep(0.0, 0.7, f) * smoothstep(1.0, 0.82, f) * smoothstep(0.92, 0.6, t)


static func _horn(side: float) -> ArrayMesh:
	if not _cache.has(side):
		var b = C.bag()
		C.stem(b, LINE, 48, 14, _r, Color.WHITE, 0.0, _ridge)
		for x: Array in _wound()["links"]:
			_link(b, x[0], x[1], 1.0)
		for x: Transform3D in _wound()["spikes"]:
			_spike(b, x)
		if side > 0.0:
			_padlock(b, _hang(b, 2))
		else:
			_shackle(b, _hang(b, 2))
		# (built for his left side, mirrored for his right)
		if side < 0.0:
			for i in b.v.size():
				b.v[i].x *= -1.0
			for i in range(0, b.idx.size(), 3):
				var q: int = b.idx[i + 1]
				b.idx[i + 1] = b.idx[i + 2]
				b.idx[i + 2] = q
		_cache[side] = b.commit_rigid()
	return _cache[side]


# ---------------- the chain ----------------

# Where every link lies: {"links": [[its frame (x along the chain, y across the link, z out of its flat), which way is off the
# horn]], "spikes": [frames], "hook": the spot on one link's lower wire that the hanging end hooks over}.
static func _wound() -> Dictionary:
	if _cache.has("wound"):
		return _cache["wound"]
	var path: Array = K.spline(LINE, 160)
	var fr: Array = K.frames(path, Vector3.BACK)
	var acc := [0.0]
	for i in range(1, path.size()):
		acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	# [the spot `up` over the horn's surface at w along the winding (0..1), which way is off the horn there, how far it is from the middle of the horn]
	# (its last links leave the winding and run up along the horn, which is too thin there for one to lie across it)
	var at := func(w: float, up: float) -> Array:
		var u := maxf((w - 0.80) / 0.20, 0.0)
		var t := lerpf(FROM, TO, w) + 0.055 * u * u
		var i := 0
		while i < path.size() - 2 and float(acc[i + 1]) < t * float(acc[-1]):
			i += 1
		var f := (t * float(acc[-1]) - float(acc[i])) / (float(acc[i + 1]) - float(acc[i]))
		var c: Vector3 = (path[i] as Vector3).lerp(path[i + 1], f)
		var a := FIRST + TAU * TURNS * (w - 0.09 * u * u)
		var d := (fr[i][0] as Vector3).lerp(fr[i + 1][0], f).normalized() * cos(a) + (fr[i][1] as Vector3).lerp(fr[i + 1][1], f).normalized() * sin(a)
		var rr := _r(t) * 1.045 + up
		return [c + d * rr, d, rr]
	# They lie turned an eighth each way, so that all of them touch the horn; the two ends lie flatter, under their
	# spikes, and the links beside those turn over by and by. A link's middle is as high over the horn as its lower wire needs.
	var roll := func(i: int, n: int) -> float:
		return deg_to_rad([20.0, 60.0, 38.0, 48.0, 45.0, 45.0][mini(mini(i, n - 1 - i), 5)]) * (1.0 if i % 2 == 1 else -1.0)
	var high := func(a: float) -> float: return absf(sin(a)) * HALF_W + WIRE * 0.88
	var spots := []
	var ws := []
	var n_links := 1000
	for go in 2:
		# (once to count them, then again with both ends turned as they should be)
		spots = []
		ws = []
		var w := 0.0
		while w <= 1.0 if go == 0 else spots.size() < n_links:
			var here: Array = at.call(w, high.call(roll.call(spots.size(), n_links)))
			spots.append(here)
			ws.append(w)
			# the next one: pulled tight, so that end hangs in end though the chain bends round the horn
			var bend := asin(clampf(HALF_L * 0.8 / float(here[2]), 0.0, 0.8))
			var far := 2.0 * HALF_L * cos(bend) - 2.4 * WIRE
			var next: float = high.call(roll.call(spots.size(), n_links))
			var lo := w
			var hi := w + 0.2
			for k in 24:
				var m := (lo + hi) * 0.5
				if (at.call(m, next)[0] as Vector3).distance_to(here[0]) < far:
					lo = m
				else:
					hi = m
			w = hi
		n_links = spots.size()
	var links := []
	var spikes := []
	var hook := Vector3.ZERO
	var best := -1.0
	for i in spots.size():
		var a: Vector3 = spots[maxi(i - 1, 0)][0]
		var e: Vector3 = spots[mini(i + 1, spots.size() - 1)][0]
		var flat := i == 0 or i == spots.size() - 1
		var x := (e - a).normalized()
		if flat:
			# (half along the horn's own skin, half straight at its neighbor)
			var on: float = 0.03 if i == 0 else 0.0
			x = (x + ((at.call(ws[i] + on, WIRE)[0] as Vector3) - (at.call(ws[i] + on - 0.03, WIRE)[0] as Vector3)).normalized()).normalized()
		var off: Vector3 = spots[i][1]
		var n := (off - x * off.dot(x)).normalized()
		var y := n.cross(x)
		var a2: float = roll.call(i, n_links)
		var yy := y * cos(a2) + n * sin(a2)
		links.append([Transform3D(Basis(x, yy, x.cross(yy)), spots[i][0]), n])
		if flat:
			spikes.append(Transform3D(Basis(x, y, x.cross(y)), spots[i][0]))
		# the hanging end hooks over the wire that stands out and low, on his outside, halfway up
		var t := lerpf(FROM, TO, ws[i])
		var wire := yy * signf(yy.dot(n)) if not flat else Vector3.UP
		var good := n.x - absf(t - 0.47) * 3.0 - 2.0 * maxf(wire.y, 0.0)
		if good > best and not flat:
			best = good
			hook = (spots[i][0] as Vector3) + wire * HALF_W
	_cache["wound"] = {"links": links, "spikes": spikes, "hook": hook}
	return _cache["wound"]


# One link. UV.x round its wire (0 outside, a half inside), UV.y round the link. Color: r a number of its own, g how far that
# side of the wire is turned off the horn, b how near its ends.
static func _link(b, f: Transform3D, off: Vector3, part: float, half_l := HALF_L, half_w := HALF_W) -> void:
	var rings := []
	var cols := []
	var own := K.hash1(f.origin.x * 311.0 + f.origin.y * 713.0)
	for i in 11:
		var end := 1.0 if i % 10 < 5 else -1.0
		var g := -PI * 0.5 + PI * (i % 5) / 4.0 + (0.0 if end > 0.0 else PI)
		var n := Vector3(cos(g), sin(g), 0)
		var c := Vector3(end * (half_l - half_w), 0, 0) + n * half_w
		var ring := []
		for j in 5:
			var a := TAU * j / 5.0
			var d := n * cos(a) + Vector3(0, 0, sin(a))
			ring.append(f * (c + d * WIRE))
			cols.append(Color(own, 0.5 + 0.5 * (f.basis * d).dot(off), absf(c.x) / half_l))
		rings.append(ring)
	b.group()
	b.paint(Color.WHITE, part)
	var base: int = b.v.size()
	b.tube(rings, false, [], true)
	for i in cols.size():
		b.col[base + i] = cols[i]
	for i in rings.size():
		b.col[base + cols.size() + i] = cols[i * 5]


# A hand-forged spike's head: four hammered faces and a blunt top.
static func _spike(b, f: Transform3D) -> void:
	var rows := [[-2.6 * WIRE, 0.0040], [WIRE * 0.7, 0.0040], [WIRE * 0.9, 0.0076], [WIRE * 1.6, 0.0070], [WIRE * 2.7, 0.0024], [WIRE * 2.8, 0.0]]
	for i in rows.size() - 1:
		for j in 6:
			b.group()
			b.paint(Color(0.3, 1.0, 0.0), 6.0)
			var v := []
			for q: Vector2i in [Vector2i(i, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1), Vector2i(i + 1, j)]:
				var a := TAU * q.y / 6.0
				var r: float = rows[q.x][1]
				v.append(b.add(f * Vector3(cos(a) * r, sin(a) * r, rows[q.x][0])))
			var m := TAU * (j + 0.5) / 6.0
			var out := f.basis * Vector3(cos(m), sin(m), 0.0 if i < 2 else 1.0)
			if i == 1:
				out = -f.basis.z
			b.tri(v[0], v[1], v[2], out)
			if i < rows.size() - 2:
				b.tri(v[0], v[2], v[3], out)


# The hanging end: `n` links down from the hook, a quarter turned each time. Gives back where the last one's lowest wire is.
static func _hang(b, n: int) -> Vector3:
	var hook: Vector3 = _wound()["hook"]
	var top := hook + Vector3(0, 2.0 * WIRE, 0)
	for i in n:
		var c := top - Vector3(0, HALF_L + i * (2.0 * HALF_L - 2.0 * WIRE), 0)
		var y := Vector3.RIGHT if i % 2 == 0 else Vector3.BACK
		_link(b, Transform3D(Basis(Vector3.DOWN, y, Vector3.DOWN.cross(y)), c), Vector3.RIGHT, 2.0)
	return top - Vector3(0, 2.0 * HALF_L + (n - 1) * (2.0 * HALF_L - 2.0 * WIRE), 0)


# ---------------- what hangs on it ----------------

# A bar with crisp edges: `sec` (closed, its outside on the right hand) carried through `frames` (x and y the section's own), each
# of its sides a face for itself. UV.x where across the side (0..1), UV.y along; UV2 the place in the section, in meters.
static func _bar(b, frames: Array, sec: Array, part: float, col: Color, u2 := Callable()) -> void:
	var mid := Vector2.ZERO
	for q: Vector2 in sec:
		mid += q / sec.size()
	for k in sec.size():
		var p: Vector2 = sec[k]
		var q: Vector2 = sec[(k + 1) % sec.size()]
		b.group()
		b.paint(col, part)
		var last := []
		for i in frames.size():
			var f: Transform3D = frames[i]
			var now := []
			for e: int in 2:
				var c: Vector2 = [p, q][e]
				now.append(b.add(f * Vector3(c.x, c.y, 0), Vector2(e, i / float(frames.size() - 1)), c if not u2.is_valid() else u2.call(i, c)))
			if i > 0:
				var out: Vector3 = f.basis * Vector3(q.y - p.y, p.x - q.x, 0)
				if out.dot(f.basis * Vector3((p + q).x * 0.5 - mid.x, (p + q).y * 0.5 - mid.y, 0)) < 0.0:
					out = -out
				b.tri(last[0], last[1], now[1], out)
				b.tri(last[0], now[1], now[0], out)
			last = now


# The padlock: a brass case with a raised plate on both faces, hanging by its steel bow from the wire at `low`.
static func _padlock(b, low: Vector3) -> void:
	var bow := 0.0034
	var arm := 0.0118
	var top := low + Vector3(0, WIRE + bow, 0)
	var turn := Basis(Vector3.UP, 0.18)
	var pts := []
	for q: Vector2 in [Vector2(-arm, -0.0290), Vector2(-arm, -0.0205), Vector2(-arm, -0.0118)]:
		pts.append(q)
	for i in range(1, 6):
		var g := PI - PI * i / 6.0
		pts.append(Vector2(cos(g) * arm, -arm + sin(g) * arm))
	for q: Vector2 in [Vector2(arm, -0.0118), Vector2(arm, -0.0205), Vector2(arm, -0.0290)]:
		pts.append(q)
	var path := []
	for q: Vector2 in pts:
		path.append(top + turn * Vector3(q.x, q.y, 0))
	b.group()
	b.paint(Color(0.6, 1.0, 0.0), 4.0)
	b.round_tube(path, turn.z, 7, func(_t: float) -> float: return bow, false)
	# two brass collars where the bow goes in
	for s: float in [-1.0, 1.0]:
		var rings := []
		for q: Array in [[-0.0215, 0.0036], [-0.0215, 0.0056], [-0.0240, 0.0060], [-0.0265, 0.0060]]:
			var ring := []
			for j in 8:
				ring.append(top + turn * Vector3(s * arm + cos(TAU * j / 8.0) * float(q[1]), q[0], sin(TAU * j / 8.0) * float(q[1])))
			rings.append(ring)
		b.group()
		b.paint(Color(0.5, 0.0, 0.0), 3.0)
		b.tube(rings, false, [Vector2(0.03, 0), Vector2(0.03, 0), Vector2(0.03, 0), Vector2(0.03, 0)])
	# the case: straight shoulders, round below
	var mid := top + turn * Vector3(0, -0.0445, 0)
	var rim := []
	for i in 20:
		var g := TAU * (i + 0.5) / 20.0
		var x := signf(cos(g)) * pow(absf(cos(g)), 0.52)
		var y := sin(g)
		y = pow(y, 0.42) if y > 0.0 else -pow(-y, 0.78)
		rim.append(Vector2(x * 0.0215 * (1.0 if y > 0.0 else 1.0 - 0.06 * y * y), y * 0.0192))
	# [how much smaller, how far out]: the plate, its step down, the border, the slanted edge, the side, and the same behind
	var prof := [[0.0, 0.0094], [0.70, 0.0094], [0.74, 0.0086], [0.74, 0.0076], [0.93, 0.0076], [1.0, 0.0058]]
	for face: float in [1.0, -1.0]:
		for i in prof.size():
			var p: Array = prof[i]
			var q: Array = prof[i + 1] if i + 1 < prof.size() else [1.0, -0.0058]
			if i == prof.size() - 1 and face < 0.0:
				break
			b.group()
			b.paint(Color(0.5, i / 8.0, 0.0), 3.0)
			var v := []
			for j in rim.size() + 1:
				var e: Vector2 = rim[j % rim.size()]
				for o: Array in [p, q]:
					var c := e * float(o[0])
					v.append(b.add(mid + turn * Vector3(c.x, c.y, float(o[1]) * face), Vector2(j / float(rim.size()), 0 if o == p else 1), c))
			for j in rim.size():
				var e: Vector2 = ((rim[j] as Vector2) + (rim[(j + 1) % rim.size()] as Vector2)) * 0.5
				var side := float(p[1]) - float(q[1])
				var slope := float(q[0]) - float(p[0])
				var out := turn * Vector3(e.x * side * 60.0, e.y * side * 60.0, slope * face + (0.0001 if i != 5 else 0.0) * face)
				if p[0] != 0.0:
					b.tri(v[j * 2], v[j * 2 + 2], v[j * 2 + 1], out)
				b.tri(v[j * 2 + 2], v[j * 2 + 3], v[j * 2 + 1], out)


# The shackle: two half rings of iron strap on a hinge. The upper one hangs by its eye; the lower has been broken off its bolt and
# swung open, its end torn.
static func _shackle(b, low: Vector3) -> void:
	var turn := Basis(Vector3.UP, -0.12)
	var eye := low + Vector3(0, 2.0 * WIRE - 0.0088, 0)
	_link(b, Transform3D(Basis(Vector3.DOWN, turn.x, Vector3.DOWN.cross(turn.x)), eye), Vector3.RIGHT, 2.0, 0.0088, 0.0072)
	var big := 0.0235
	var o := eye - Vector3(0, 0.0072 + big, 0)
	var half := Vector2(0.0026, 0.0092)
	var cut := 0.0011
	var sec := [Vector2(-half.x, -half.y), Vector2(half.x - cut, -half.y), Vector2(half.x, -half.y + cut), Vector2(half.x, half.y - cut), Vector2(half.x - cut, half.y), Vector2(-half.x, half.y)]
	var hinge := o + turn * Vector3(cos(3.55) * big, sin(3.55) * big, 0)
	# [from, to, how far it has swung open round the hinge]
	for q: Array in [[3.55, -0.05, 0.0], [3.70, 5.95, -0.62]]:
		var fr := []
		for i in 12:
			var a := lerpf(q[0], q[1], i / 11.0)
			var d := Vector3(cos(a), sin(a), 0)
			var rad := big
			var x := turn * d
			# (the upper strap ends in an ear bent outward, where a bolt held the two together)
			if i > 9 and float(q[2]) == 0.0:
				rad += 0.0022 if i == 10 else 0.0112
				x = turn * (d * cos(PI * 0.25 * (i - 9)) - Vector3(d.y, -d.x, 0) * sin(PI * 0.25 * (i - 9)))
			var p := o + turn * (d * rad)
			if float(q[2]) != 0.0:
				var open := Basis(turn.z, q[2])
				p = hinge + open * (p - hinge)
				x = open * x
			fr.append(Transform3D(Basis(x, turn.z, x.cross(turn.z)), p))
		var base: int = b.v.size()
		_bar(b, fr, sec, 5.0, Color(0.4, 1.0, 0.0), func(i: int, c: Vector2) -> Vector2: return Vector2(i / 11.0, c.y))
		# its end: a clean one, or a torn one that shines
		var torn := float(q[2]) != 0.0
		var ends := []
		for k in 6:
			var c: Vector2 = sec[k]
			var tear := (0.0052 * (K.hash1(k * 3.1 + 0.7) - 0.25)) if torn else 0.0
			var way := (fr[11] as Transform3D).basis.z * (1.0 if ((fr[11] as Transform3D).origin - (fr[10] as Transform3D).origin).dot((fr[11] as Transform3D).basis.z) > 0.0 else -1.0)
			var e: Vector3 = (fr[11] as Transform3D) * Vector3(c.x, c.y, 0) + way * tear
			ends.append(e)
			# (both of the strap's faces that end in this corner)
			b.v[base + k * 24 + 22] = e
			b.v[base + ((k + 5) % 6) * 24 + 23] = e
		b.group()
		b.paint(Color(0.4, 1.0, 1.0 if torn else 0.0), 5.0)
		var way2 := (fr[11] as Transform3D).origin - (fr[10] as Transform3D).origin
		var m: int = b.add((fr[11] as Transform3D).origin - way2.normalized() * (0.0012 if torn else 0.0), Vector2(0.5, 0.5), Vector2(1.0, 0.0))
		var v := []
		for e: Vector3 in ends:
			v.append(b.add(e, Vector2(0.5, 0.5), Vector2(1.0, 0.0)))
		for k in 6:
			b.tri(m, v[k], v[(k + 1) % 6], way2)
	# the hinge: a pin through three knuckles
	for q: Array in [[-0.0106, 0.0106, 0.0032], [-0.0094, -0.0036, 0.0050], [-0.0030, 0.0030, 0.0050], [0.0036, 0.0094, 0.0050]]:
		var rings := []
		for z: float in [q[0], q[1]]:
			var ring := []
			for j in 7:
				ring.append(hinge + turn * Vector3(cos(TAU * j / 7.0) * float(q[2]), sin(TAU * j / 7.0) * float(q[2]), z))
			rings.append(ring)
		b.group()
		b.paint(Color(0.7, 1.0, 0.0), 5.0)
		b.tube(rings, true, [Vector2(0.5, 0), Vector2(0.5, 0)])


# ---------------- shader ----------------

const LOOK := """
uniform vec3 dark; uniform vec3 mid; uniform vec3 tip; uniform vec3 rust; uniform vec3 hook; uniform vec4 wind;
varying mat3 to_view;
// how a surface tilts under fine bumps: the slope of the noise in the crown's own space (from the screen's pixels it breaks into squares)
vec3 slope(vec3 p) {
	float a = n3(p);
	return vec3(n3(p + vec3(0.4, 0.0, 0.0)) - a, n3(p + vec3(0.0, 0.4, 0.0)) - a, n3(p + vec3(0.0, 0.0, 0.4)) - a) * 2.5;
}
vec3 tilt(vec3 n, vec3 g) { return normalize(n - g + n * dot(g, n)); }
// which way a number climbs over the surface: ridges are given as slopes along this
vec3 climb(vec3 vtx, vec3 nrm, float f) {
	vec3 px = dFdx(vtx);
	vec3 py = dFdy(vtx);
	vec3 r1 = cross(py, nrm);
	vec3 r2 = cross(nrm, px);
	float det = dot(px, r1);
	return (dFdx(f) * r1 + dFdy(f) * r2) * sign(det) / max(abs(det), 1e-12);
}
vec3 turn(vec3 v, vec3 ax, float a) { return v * cos(a) + cross(ax, v) * sin(a) + ax * dot(ax, v) * (1.0 - cos(a)); }
void vertex() {
	rp = CUSTOM0.xyz;
	pt = CUSTOM0.w;
	vc = COLOR.rgb;
	to_view = mat3(MODELVIEW_MATRIX) / length(MODELVIEW_MATRIX[0].xyz);
	if (pt > 1.5 && pt < 5.5) {
		// the hanging end swings on its hook, slowly, its lower part a little behind the upper; more outward than
		// in, so that it never knocks through the chain beside it
		// (every period goes evenly into the hour after which TIME starts over)
		float sd = sign(rp.x);
		vec3 at = vec3(hook.x * sd, hook.yz);
		float low = max(at.y - rp.y, 0.0);
		float a = sd * 0.024 + 0.055 * sin(TIME * TAU / 4.0 - low * 7.0 + sd) * (0.7 + 0.3 * sin(TIME * TAU / 24.0 + sd * 2.0));
		float c = 0.055 * sin(TIME * TAU / 5.0 - low * 6.0 + sd * 2.2);
		float t = 0.16 * sin(TIME * TAU / 12.0 + sd) * smoothstep(0.0, 0.05, low);
		VERTEX = turn(turn(turn(VERTEX - at, vec3(0.0, 1.0, 0.0), t), vec3(1.0, 0.0, 0.0), c), vec3(0.0, 0.0, 1.0), a) + at;
		NORMAL = turn(turn(turn(NORMAL, vec3(0.0, 1.0, 0.0), t), vec3(1.0, 0.0, 0.0), c), vec3(0.0, 0.0, 1.0), a);
	}
}
float cut(float d, float w, float e) { e = max(e, 0.00004); return (1.0 - smoothstep(w - e * 0.5, w + e, abs(d))) * clamp(2.2 * w / e, 0.25, 1.0); }
vec3 iron(vec3 rr) { return metal(vec3(0.080, 0.082, 0.097), vec3(0.29, 0.30, 0.335), vec3(0.74, 0.77, 0.83), rr); }
void fragment() {
	float px = length(fwidth(rp));
	float near = clamp(1.6 - px / 0.0016, 0.0, 1.0);
	float n1 = n3(rp * 85.0);
	float n2 = n3(rp * 260.0 + 4.0);
	float n4 = n3(rp * 620.0 + 9.0);
	vec3 c;
	if (pt < 0.5) {
		// the horn: black in the furrows, brown on the ridges, polished black at the tip
		float t = UV2.x;
		vec2 cs = vec2(cos(UV.x * TAU), sin(UV.x * TAU));
		float fibre = n3(vec3(cs * 7.0, t * 10.0)) * 0.55 + n3(vec3(cs * 21.0, t * 26.0)) * 0.45;
		float f = fract(17.0 * (t + 0.35 * t * t));
		float rough = smoothstep(0.92, 0.62, t);
		float ridge = smoothstep(0.0, 0.7, f) * smoothstep(1.0, 0.84, f);
		float ph = t * 250.0 + n3(vec3(cs * 1.6, t * 16.0)) * 3.0;
		float fine = pow(0.5 + 0.5 * sin(ph), 1.5) * clamp(1.5 - fwidth(ph) * 0.6, 0.0, 1.0);
		c = mix(dark, mid, clamp(0.12 + 0.62 * ridge * rough + 0.45 * (fibre - 0.4), 0.0, 1.0));
		c = mix(c, dark, 0.42 * (1.0 - fine) * rough);
		c = mix(c, tip, smoothstep(0.66, 0.9, t));
		NORMAL = tilt(NORMAL, climb(VERTEX, NORMAL, t) * 0.060 * cos(ph) * rough * clamp(1.5 - fwidth(ph) * 0.6, 0.0, 1.0) + to_view * slope(rp * 60.0) * 0.16);
		// under the chain it is dark, and beside it the iron has rubbed it pale
		float w = (t - wind.x) / (wind.y - wind.x);
		float off = fract(w * wind.z + wind.w - UV.x + 0.5) - 0.5;
		float in_ = smoothstep(-0.10, 0.04, w) * smoothstep(1.10, 0.96, w);
		float d = abs(off) * (wind.y - wind.x) / wind.z * 0.375;             // meters from the chain's middle, along the horn
		c = mix(c, mid * 1.5 + 0.05, 0.42 * in_ * smoothstep(0.98, 0.84, w) * smoothstep(0.0165, 0.0125, d) * smoothstep(0.35, 0.65, n2 * 0.6 + n1 * 0.4));
		c *= 1.0 - 0.72 * in_ * smoothstep(0.98, 0.84, w) * smoothstep(0.0135, 0.0035, d);
		c *= 1.0 - 0.35 * smoothstep(0.20, 0.09, t);
		float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		c += vec3(0.10, 0.09, 0.09) * fr;
		ALBEDO = lin(c);
		ROUGHNESS = mix(0.44, 0.24, smoothstep(0.6, 0.9, t));
		SPECULAR = 0.5;
		EMISSION = lin(c) * 0.05;
	} else if (pt < 2.5 || pt > 4.5) {
		// iron: dark and pitted, bright where it is rubbed, rust in the crooks
		bool link = pt < 2.5;
		float inner = link ? 0.5 - 0.5 * cos(UV.x * TAU) : 0.0;
		float ends = vc.b;
		float crook = link ? inner * smoothstep(0.62, 0.95, ends) : 0.0;
		float pits = smoothstep(0.62, 0.75, n4 * 0.5 + n2 * 0.5);
		float h = 0.0;
		float wear = link ? smoothstep(0.55, 0.05, inner) * smoothstep(0.45, 0.95, vc.g) : 0.35;
		float broke = 0.0;
		float edge = 0.0;
		if (pt > 4.5 && pt < 5.5) {
			// the strap: its long edges worn, two grooves along it, the torn end bright and grainy
			float ey = fwidth(UV2.y);
			float gv = cut(abs(UV2.y) - 0.0056, 0.0004, ey);
			edge = smoothstep(0.0072, 0.0083, abs(UV2.y));
			broke = vc.b;
			wear = 0.2 + 0.7 * edge;
			h = gv;
		} else if (pt > 5.5) {
			wear = 0.4;
		}
		NORMAL = tilt(NORMAL, to_view * (slope(rp * 190.0) * 0.30 + slope(rp * 480.0) * 0.16) * near);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c = iron(rr) * (0.78 + 0.34 * n1);
		c = mix(c, vec3(0.80, 0.82, 0.87) * (0.72 + 0.4 * smoothstep(-0.3, 0.6, rr.y)), clamp(wear, 0.0, 1.0) * mix(0.75, 0.55, near) * smoothstep(0.25, 0.6, n2 * 0.5 + n1 * 0.5));
		float r = smoothstep(0.54, 0.76, n1 * 0.55 + n2 * 0.45 + crook * 0.42 - wear * 0.10 + (vc.r - 0.5) * 0.10);
		vec3 rc = mix(rust * 0.62, rust * 1.25 + vec3(0.04, 0.01, 0.0), n4 * 0.6 + n2 * 0.4);
		c = mix(c, rc, r * mix(0.55, 0.85, near));
		c *= 1.0 - 0.6 * h - 0.35 * pits * near;
		// shade: inside the links and on the side toward the horn
		if (link) c *= mix(1.0, 0.50, inner * 0.75) * mix(0.42, 1.0, smoothstep(0.0, 0.55, vc.g));
		c = mix(c, vec3(0.70, 0.71, 0.74) * (0.55 + 0.7 * n4), broke);
		ALBEDO = lin(c);
		METALLIC = 0.40 * (1.0 - r);
		ROUGHNESS = mix(0.36, 0.72, r);
		SPECULAR = 0.5 * (1.0 - 0.6 * r);
		EMISSION = lin(c) * 0.08;
	} else if (pt < 3.5) {
		// the brass case. vc.g which step of it (0 the plate, 3 the border, 4 the slanted edge, 5 its side)
		float k = floor(vc.g * 8.0 + 0.5);
		vec2 q = UV2;
		float gr = 0.0;
		float hole = 0.0;
		float lip = 0.0;
		float h = 0.0;
		float e = fwidth(q.x) + fwidth(q.y);
		if (k < 0.5 && q.x < 0.025) {
			// the keyhole in its raised rim
			vec2 o = q - vec2(0.0, 0.0018);
			float slot = max(abs(o.x) - mix(0.0011, 0.0019, clamp(-o.y / 0.0085, 0.0, 1.0)), max(o.y, -o.y - 0.0082));
			float d = min(length(o) - 0.0030, slot);
			hole = 1.0 - smoothstep(-e * 0.5, e * 0.5, d);
			lip = smoothstep(0.0021, 0.0013, d) * (1.0 - hole);
			h = lip * 0.0006;
			gr = cut(d - 0.0024, 0.0003, e);
			// a line of small leaves round the plate, a rivet at each corner
			float edge = 1.0 - UV.y;                                       // 0 at the plate's edge .. 1 in the middle
			float ee = fwidth(UV.y);
			gr = max(gr, max(cut(edge - 0.10, 0.018, ee), cut(edge - 0.32, 0.018, ee)));
			float a = fract(UV.x * 20.0) - 0.5;
			float leaf = smoothstep(1.0, 0.55, length(vec2(a * 2.3, (edge - 0.21) / 0.085)));
			gr = max(gr, 0.7 * near * (1.0 - leaf) * step(0.12, edge) * step(edge, 0.30));
			h += leaf * 0.0003 * near;
		} else if (k > 2.5 && k < 3.5) {
			// rivets on the border
			float a = (fract(UV.x * 10.0) - 0.5) / 10.0 * 0.118;
			float d = length(vec2(a, (UV.y - 0.5) * 0.0042));
			h = sqrt(max(1.0 - d * d / 0.0000022, 0.0)) * 0.0010 * near;
			gr = 0.7 * smoothstep(0.0010, 0.0014, d) * smoothstep(0.0024, 0.0015, d) * near;
		}
		NORMAL = relief(VERTEX, NORMAL, h - gr * 0.0002);
		NORMAL = tilt(NORMAL, to_view * slope(rp * 200.0) * 0.12 * near);
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c = metal(vec3(0.27, 0.155, 0.045), vec3(0.76, 0.52, 0.18), vec3(1.0, 0.88, 0.54), rr);
		float old = smoothstep(0.56, 0.30, n1 * 0.6 + n2 * 0.4);
		c = mix(c, vec3(0.24, 0.17, 0.07), old * 0.55);
		c = mix(c, vec3(1.0, 0.90, 0.60), (k > 3.5 && k < 4.5 ? 0.45 : 0.0) + lip * 0.45);
		c *= k > 0.5 && k < 2.5 ? 0.55 : 1.0;
		c = mix(c, vec3(0.13, 0.075, 0.02), clamp(gr, 0.0, 1.0) * 0.75);
		c = mix(c, vec3(0.012, 0.008, 0.006), hole);
		ALBEDO = lin(c);
		METALLIC = 0.36 * (1.0 - gr) * (1.0 - hole);
		ROUGHNESS = mix(0.32, 0.55, max(old, hole));
		SPECULAR = 0.5 * (1.0 - hole);
		EMISSION = lin(c) * 0.12;
	} else {
		// its steel bow
		vec3 rr = mirror(INV_VIEW_MATRIX, VIEW, NORMAL);
		c = silver(rr) * (0.80 + 0.25 * n2);
		c = mix(c, rust * 0.8, 0.5 * smoothstep(0.62, 0.75, n1 * 0.5 + n2 * 0.5));
		ALBEDO = lin(c);
		METALLIC = 0.4;
		ROUGHNESS = 0.3;
		EMISSION = lin(c) * 0.08;
	}
}
"""
