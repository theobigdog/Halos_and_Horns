# The Master Crafter's halo (theo_angel.gd's CROWN "circuit_halo", "Circuit halo"): two fine lit red wires plaited round each other in a
# ring, cut stones on it, a few loose grains floating by. The light runs round it with his other lines (theo_angel_mat.gd). Any head
# can wear it: it is fitted to the head's hull like the other crowns. ring() also makes his cat's small one.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Q = preload("res://scripts/tall/theo_angel_kit.gd")
const Mat = preload("res://scripts/tall/theo_angel_mat.gd")

const R := 0.142               # its radius over a head as wide as his (head-bone units, before the holder's scale)
const CLEAR := 0.105           # its middle over the top of the head
const TILT := 0.3              # leaning forward, so it shows as a ring from in front

static var _cache := {}


# Work in progress: three tries at a new one, none chosen yet. "now" is today's; "snake", "reboot" and "plug" are the tries.
const TRY := "now"
const TRIES := {"snake": "res://scripts/tall/crowns/circuit_snake.gd", "reboot": "res://scripts/tall/crowns/circuit_reboot.gd", "plug": "res://scripts/tall/crowns/circuit_plug.gd"}


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return look(TRY, hull_pts)


static func look(which: String, hull_pts: PackedVector3Array) -> Node3D:
	if TRIES.has(which):
		return load(TRIES[which]).crown(hull_pts)
	var n := Node3D.new()
	n.name = "CircuitHalo"
	var top := -INF
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull_pts:
		top = maxf(top, p.y)
	for p in hull_pts:
		if p.y > top - 0.08:
			rx = maxf(rx, absf(p.x))
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	if hull_pts.is_empty() or rx == 0.0:
		top = 0.38
		rx = 0.12
		z0 = 0.0
		z1 = 0.0
	var k := clampf(rx / 0.13, 0.75, 1.8)
	var holder := Node3D.new()
	holder.name = "Ring"
	holder.position = Vector3(0, top + CLEAR * k, (z0 + z1) * 0.5)
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var mi := MeshInstance3D.new()
	mi.name = "Halo"
	if not _cache.has("ring"):
		var b := K.Bag.new()
		b.use(["head"])
		ring(b, Vector3.ZERO, R, 0.0029, 8, 0.0115, TILT, 48, 4, Mat.P_GLOW)
		_cache["ring"] = b.commit_rigid()
	mi.mesh = _cache["ring"]
	mi.material_override = Mat.main("#ecd0bb")
	holder.add_child(mi)
	return n


# A ring of light round c: wire its wires' radius, n stones on it, stone half a small one's size; segs and sides of each wire.
static func ring(g, c: Vector3, r: float, wire: float, n: int, stone: float, tilt: float, segs: int, sides: int, part: float) -> void:
	var B := Basis(Vector3.RIGHT, tilt)
	var k := 0.95 / (TAU * r) * (2.0 if r > 0.1 else 1.0)          # (whole pulses round it)
	for w in 2:
		var path := []
		for i in segs + 1:
			var a := TAU * (i % segs) / segs
			var rr := r + (0.05 * r if w == 0 else -0.05 * r) * cos(a * n * 0.5 + 0.3)
			path.append(c + B * Vector3(sin(a) * rr, (0.045 * r if w == 0 else -0.045 * r) * sin(a * n * 0.5 + 0.3), cos(a) * rr))
		var from: int = g.v.size()
		g.paint(Color(0, 0, 0), part)
		Q.tube(g, path, wire, sides, 0.0, false)
		for i in range(from, g.v.size()):
			g.uv2[i] = Vector2(g.uv2[i].x * k, 0)
	for i in n:
		var a := TAU * i / n
		var p := c + B * Vector3(sin(a) * r, 0, cos(a) * r)
		var from: int = g.v.size()
		g.paint(Color(1, 0, 0), part)
		var T := Q.frame(p, Vector3(sin(a), 0.5, cos(a)))
		T.basis = T.basis.rotated(T.basis.z.normalized(), 0.6 + i)
		var size := stone * (2.0 if i % 2 == 0 else 1.5)
		if segs > 40:
			Q.box(g, T, Vector3.ONE * size, stone * 0.4, true)
		else:
			Q.cube(g, T, size * 0.9)
		for j in range(from, g.v.size()):
			g.uv2[j] = Vector2(a * r * k, 0)
	for i in n + 3:
		var a := TAU * K.hash1(i * 5.3 + n)
		var rr := r * (0.95 + 0.45 * K.hash1(i * 2.9))
		var p := c + B * Vector3(sin(a) * rr, r * (0.55 * K.hash1(i * 7.1) - 0.05), cos(a) * rr)
		g.paint(Color(0.3, 0, 0), part)
		Q.cube(g, Transform3D(Basis(Vector3(1, 1, 0).normalized(), i * 1.1), p), stone * (0.35 + 0.35 * K.hash1(i * 3.7)))
