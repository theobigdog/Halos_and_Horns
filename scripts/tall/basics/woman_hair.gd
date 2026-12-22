# The loose parts of the basic women's hair (woman_head.gd's hair on top of its one smooth surface): shapes only, given a
# path in design units from DC; where they go is woman_head.gd's business. All of it goes into a K.Bag painted by the family's
# one shader, told apart by COLOR.a:
#   LOCK 0.45   leaf(): a soft tapered lock, thick in the middle, thin at its edges, ending in a point
#               (UV.x across it 0..1, UV.y along it 0..1, UV2.x its shade 0 deep .. 1 in the light, UV2.y its length in metres)
#   COIL 0.6    coil(): a real corkscrew curl wound round its path: a curved ribbon (a ringlet) or a soft rope (a loose curl)
#               (UV.x across the ribbon or round the rope, UV.y metres along it, UV2.x its shade, UV2.y 0 root .. 1 end)
#   BAND 0.75   band(): the ponytail's tie
# COLOR.r is each one's own random number (its strands, its shade).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")

const LOCK := 0.45
const COIL := 0.6
const BAND := 0.75


# A lock along `path`, its flat face toward outs[i] (one per point). wid(t), thk(t): half width and half thickness.
# shade(t): 0..1. `ridge`: soft furrows along it (how deep, in its own thickness).
static func leaf(b, path: Array, outs: Array, wid: Callable, thk: Callable, shade: Callable, rnd: float, part: float, sides := 8, ridge := 0.0) -> void:
	b.group()
	b.paint(Color(rnd, 1.0, 0.0, LOCK), part)
	var n := path.size()
	var base: int = b.v.size()
	var length := 0.0
	for i in range(1, n):
		length += (path[i] as Vector3).distance_to(path[i - 1])
	for i in n:
		var t := float(i) / (n - 1)
		var tan := ((path[mini(i + 1, n - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var o: Vector3 = outs[i]
		o = (o - tan * o.dot(tan)).normalized()
		var s := tan.cross(o)
		var w: float = wid.call(t)
		var h: float = thk.call(t)
		var sh: float = shade.call(t)
		for j in sides:
			var a := TAU * j / sides
			var ca := cos(a)
			var sa := sin(a)
			var hh := h * (1.0 + ridge * cos(ca * 7.0 + rnd * 6.0)) * sa
			# (a little hollow behind, round in front; its edges in the shade of the next lock)
			b.add((path[i] as Vector3) + s * ca * w + o * (hh if sa > 0.0 else hh * 0.5),
					Vector2(0.5 + 0.5 * ca, t), Vector2(sh * (1.0 - 0.3 * pow(absf(ca), 3.0)) * (1.0 if sa > -0.1 else 0.55), length))
	for i in n - 1:
		var mid: Vector3 = ((path[i] as Vector3) + (path[i + 1] as Vector3)) * 0.5
		for j in sides:
			var j2 := (j + 1) % sides
			var p := base + i * sides + j
			var q := base + i * sides + j2
			var r := base + (i + 1) * sides + j2
			var u := base + (i + 1) * sides + j
			var out: Vector3 = (b.v[p] + b.v[q] + b.v[r] + b.v[u]) * 0.25 - mid
			b.tri(p, q, r, out)
			b.tri(p, r, u, out)


# A corkscrew round `path` (points evenly spaced along it). opts:
#   r (the coil's radius), w (the ribbon's or rope's half width), pitch (metres a turn), segs (steps a turn)
#   rope: 0 a curved ribbon (4 triangles a step), or how many sides a soft rope has
#   phase, rnd; hand +1 / -1 (which way it winds); taper (how thin the end gets, 0..1)
# shade: Callable(point) -> 0..1. Returns the triangles made.
static func coil(b, path: Array, opts: Dictionary, shade: Callable, part: float) -> int:
	var length := 0.0
	var cum := [0.0]
	for i in range(1, path.size()):
		length += (path[i] as Vector3).distance_to(path[i - 1])
		cum.append(length)
	var turns := length / float(opts["pitch"])
	var steps := maxi(int(round(turns * int(opts["segs"]))), 6)
	var axis := []
	var k := 0
	for i in steps + 1:
		var want := length * i / steps
		while k < path.size() - 2 and float(cum[k + 1]) < want:
			k += 1
		axis.append((path[k] as Vector3).lerp(path[k + 1], clampf((want - float(cum[k])) / maxf(float(cum[k + 1]) - float(cum[k]), 1e-6), 0.0, 1.0)))
	var fr: Array = K.frames(axis, Vector3.UP if absf(((axis[1] as Vector3) - (axis[0] as Vector3)).normalized().y) < 0.8 else Vector3.BACK)
	var prof := []     # [out from the coil's axis, along it, u] in half widths
	var rope: int = opts["rope"]
	if rope == 0:
		prof = [[-0.42, -1.0, 0.0], [0.0, 0.0, 0.5], [-0.42, 1.0, 1.0]]
	else:
		for j in rope + 1:
			var a := PI + TAU * j / rope
			prof.append([cos(a) * 0.85, sin(a), float(j) / rope])
	var m := prof.size()
	b.group()
	b.paint(Color(float(opts["rnd"]), 1.0, 0.0, COIL), part)
	var base: int = b.v.size()
	var mids := []
	var tp: float = opts["taper"]
	for i in steps + 1:
		var t := float(i) / steps
		var th := float(opts["hand"]) * (TAU * turns * t + float(opts["phase"]))
		var dirv := (fr[i][0] as Vector3) * cos(th) + (fr[i][1] as Vector3) * sin(th)
		var tan := ((axis[mini(i + 1, steps)] as Vector3) - (axis[maxi(i - 1, 0)] as Vector3)).normalized()
		var rr := float(opts["r"]) * lerpf(0.55, 1.0, smoothstep(0.0, 0.3, t)) * lerpf(1.0, 0.62, smoothstep(0.6, 1.0, t))
		var ww := float(opts["w"]) * lerpf(0.5, 1.0, smoothstep(0.0, 0.2, t)) * lerpf(1.0, 1.0 - tp, pow(smoothstep(0.55, 1.0, t), 1.5))
		var c := (axis[i] as Vector3) + dirv * rr
		mids.append(c if rope > 0 else axis[i])
		for q in prof:
			var p := c + dirv * float(q[0]) * ww + tan * float(q[1]) * ww
			var sh: float = shade.call(p)
			b.add(p, Vector2(q[2], length * t * 2.6), Vector2(sh * (1.0 if rope == 0 else lerpf(0.55, 1.0, 0.5 + 0.5 * float(q[0]) / 0.85)), t))
	for i in steps:
		var mid: Vector3 = ((mids[i] as Vector3) + (mids[i + 1] as Vector3)) * 0.5
		for j in m - 1:
			var p := base + i * m + j
			var out: Vector3 = (b.v[p] + b.v[p + 1] + b.v[p + m] + b.v[p + m + 1]) * 0.25 - mid
			b.tri(p, p + 1, p + m + 1, out)
			b.tri(p, p + m + 1, p + m, out)
	return steps * (m - 1) * 2


# A soft fabric tie round a ponytail's root.
static func band(b, c: Vector3, d: Vector3, r: float, thick: float, part: float) -> void:
	var u := d.cross(Vector3.RIGHT).normalized()
	var w := d.cross(u).normalized()
	b.group()
	b.paint(Color(0.5, 1.0, 0.0, BAND), part)
	var rings := []
	for i in 21:
		var a := TAU * i / 20.0
		var o := u * cos(a) + w * sin(a)
		var ring := []
		for j in 8:
			var e := TAU * j / 8.0
			var k := 1.0 + 0.16 * sin(a * 9.0 + 0.8 * sin(e))
			ring.append(c + o * (r + cos(e) * thick * k) + d * sin(e) * thick * 1.5 * k)
		rings.append(ring)
	b.tube(rings, false)
