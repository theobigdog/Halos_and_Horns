# Solids that are quick to bump into (Ted, Dec 26: "Cloud Nine ... jittery for all guests", and the jitter round cars and
# the hydrant). The physics asks "may I go there?" 10 to 20 times for every step of a body that touches something, and
# what one answer costs goes with the square of a hull's corners. Measured (one answer, a body touching it): a box 0.02 ms,
# a hull of 20 corners 0.05, of 32 corners 0.09, of 48 corners 0.7, of 62 corners 1.2, of 180 corners 2.3. The clouds of
# Cloud Nine were hulls of 62 and 90 corners, the Tree of Life's foot one of 616: a step beside them took longer than the
# 1/60 s it stands for, and the game stood still. So no hull keeps more than MOST corners: those that hold its shape best.
# Worked out once for each shape as it is first built (every copy shares it), from its corners alone: the same on every
# computer and every graphics setting. The model lists' structures, solid as drawn, have their own: assets/model_solids.res.
# tests/test_light_solids.gd keeps an eye on both.
extends RefCounted

const MOST := 32       # corners
const LEVEL := 48      # ways looked along, level all round (towers, round roofs)...
const ROUND := 90      # ...and all over

static var _light := {}   # a hull -> the one used instead (itself, if it is light enough)
static var _ways := PackedVector3Array()
static var _turn := Mutex.new()   # (a piece may be made ready off the main thread)


# Everything under `root` that is solid by a hull with too many corners gets its light one. Gives back `root`.
static func on(root: Node) -> Node:
	if root == null:
		return root
	for cs: CollisionShape3D in root.find_children("*", "CollisionShape3D", true, false):
		if cs.shape is ConvexPolygonShape3D:
			var s := of(cs.shape)
			if s != cs.shape:
				cs.shape = s
	return root


static func of(s: ConvexPolygonShape3D) -> ConvexPolygonShape3D:
	var p := s.points
	if p.size() <= MOST:
		return s
	_turn.lock()
	if not _light.has(s):
		var few := ConvexPolygonShape3D.new()
		few.points = fewer(p)
		few.margin = s.margin
		_light[s] = few
	var out: ConvexPolygonShape3D = _light[s]
	_turn.unlock()
	return out


# The MOST corners of a hull that hold its shape best: again and again the one that stands out furthest from what the
# chosen ones make. What is still lost (a slice off every rounding) is shared out: half of it back outward, level only, so
# a floor or a flat top stays exactly as high as it was.
static func fewer(p: PackedVector3Array) -> PackedVector3Array:
	if p.size() <= MOST:
		return p
	if _ways.is_empty():
		for i in LEVEL:
			_ways.append(Vector3(cos(TAU * i / LEVEL), 0.0, sin(TAU * i / LEVEL)))
		for k in ROUND:
			var y := 1.0 - 2.0 * (k + 0.5) / ROUND
			_ways.append(Vector3(cos(k * 2.399963) * sqrt(1.0 - y * y), y, sin(k * 2.399963) * sqrt(1.0 - y * y)))
		_ways.append_array([Vector3.UP, Vector3.DOWN])
	var n := _ways.size()
	var far := PackedFloat32Array()    # how far the whole hull goes each way, and which corner does
	var who := PackedInt32Array()
	var got := PackedFloat32Array()    # ...and how far the chosen corners do
	far.resize(n)
	who.resize(n)
	got.resize(n)
	got.fill(-INF)
	for w in n:
		var d := _ways[w]
		var best := -INF
		for i in p.size():
			var k := d.dot(p[i])
			if k > best + 0.0001:
				best = k
				who[w] = i
		far[w] = best
	var out := PackedVector3Array()
	var next := who[n - 1]   # (the lowest first)
	while out.size() < MOST:
		var c := p[next]
		out.append(c)
		var most := 0.004   # m: nothing stands out further than this: it is the same shape
		next = -1
		for w in n:
			got[w] = maxf(got[w], _ways[w].dot(c))
			if far[w] - got[w] > most:
				most = far[w] - got[w]
				next = who[w]
		if next < 0:
			break
	var mid := Vector3.ZERO
	for c in out:
		mid += c / out.size()
	for i in out.size():
		var flat := Vector3(out[i].x - mid.x, 0.0, out[i].z - mid.z)
		if flat.length() < 0.01:
			continue
		flat = flat.normalized()
		var lost := 0.0     # (the most lost of any level way beside this corner's own)
		for w in LEVEL:
			if _ways[w].dot(flat) > 0.92:
				lost = maxf(lost, far[w] - got[w])
		out[i] += flat * lost * 0.5
	return out


# How far the light one lies off the whole one: [the most it falls short, the most it stands out], in meters.
static func off(p: PackedVector3Array, q: PackedVector3Array) -> Vector2:
	var out := Vector2.ZERO
	for k in 400:
		var y := 1.0 - 2.0 * (k + 0.5) / 400
		var d := Vector3(cos(k * 2.399963) * sqrt(1.0 - y * y), y, sin(k * 2.399963) * sqrt(1.0 - y * y))
		var a := -INF
		var b := -INF
		for v in p:
			a = maxf(a, d.dot(v))
		for v in q:
			b = maxf(b, d.dot(v))
		out = Vector2(maxf(out.x, a - b), maxf(out.y, b - a))
	return out
