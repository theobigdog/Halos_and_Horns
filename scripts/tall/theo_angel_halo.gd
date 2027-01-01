# The Master Crafter's halo (theo_angel.gd's CROWN "circuit_halo", "Complete Circuit"): two fine lit red wires plaited round each other in a
# ring, cut stones on it, a few loose grains floating by. A current runs round it in soft waves, from its deep red through orange to
# a pale gold on their crests, each stone taking it in and passing it on (theo_angel_mat.gd CURRENT; how strong: its ENERGY). Any head
# can wear it: it is fitted to the head's hull like the other crowns. ring() also makes his cat's small one, with the same current.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const Q = preload("res://scripts/tall/theo_angel_kit.gd")
const Mat = preload("res://scripts/tall/theo_angel_mat.gd")

const R := 0.142               # its radius over a head as wide as his (head-bone units, before the holder's scale)
const CLEAR := 0.105           # its middle over the top of the head
const TILT := 0.3              # leaning forward, so it shows as a ring from in front

static var _cache := {}


static func crown(hull_pts: PackedVector3Array) -> Node3D:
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
		ring(b, Vector3.ZERO, R, 0.0029, 8, 0.0115, TILT, 96, 5, Mat.P_GLOW)
		_cache["ring"] = b.commit_rigid()
		var g := K.Bag.new()
		g.use(["head"])
		_sheath(g, 0.024)
		_cache["glow"] = g.commit_rigid()
	mi.mesh = _cache["ring"]
	mi.material_override = Mat.halo(R, TILT)
	mi.extra_cull_margin = 0.05      # (its grains drift round)
	holder.add_child(mi)
	var gl := MeshInstance3D.new()
	gl.name = "HaloLight"
	gl.mesh = _cache["glow"]
	gl.material_override = Mat.halo_glow(R, TILT)
	gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gl.extra_cull_margin = 0.05
	holder.add_child(gl)
	return n


# The soft light round the wires: a ring as thick as the light reaches where a wave is.
static func _sheath(g, thick: float) -> void:
	var B := Basis(Vector3.RIGHT, TILT)
	var rings := []
	var at := []
	for i in 81:
		var a := TAU * (i % 80) / 80
		var o := Vector3(sin(a), 0, cos(a))
		var row := []
		for j in 10:
			row.append(B * (o * R + (o * cos(TAU * j / 10) + Vector3.UP * sin(TAU * j / 10)) * thick))
		rings.append(row)
		at.append(Vector2(i / 80.0, 0))
	g.paint(Color(0, 0, 0), Mat.P_GLOW)
	g.tube(rings, false, at)


# A ring of light round c: wire its wires' radius, n stones on it, stone half a small one's size; segs and sides of each wire.
# (what its points tell the shader: theo_angel_mat.gd CURRENT)
static func ring(g, c: Vector3, r: float, wire: float, n: int, stone: float, tilt: float, segs: int, sides: int, part: float) -> void:
	var B := Basis(Vector3.RIGHT, tilt)
	for w in 2:
		var path := []
		for i in segs + 1:
			var a := TAU * (i % segs) / segs
			var rr := r + (0.05 * r if w == 0 else -0.05 * r) * cos(a * n * 0.5 + 0.3)
			path.append(c + B * Vector3(sin(a) * rr, (0.045 * r if w == 0 else -0.045 * r) * sin(a * n * 0.5 + 0.3), cos(a) * rr))
		var from: int = g.v.size()
		g.paint(Color(0, w, 0), part)
		Q.tube(g, path, wire, sides, 0.0, false)
		for i in range(from, g.v.size()):
			g.uv2[i] = Vector2(g.uv2[i].y, 0)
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
			g.uv[j] = Vector2(size * (0.5 if segs > 40 else 0.45), 0)
			g.uv2[j] = Vector2(float(i) / n, 0)
	for i in n + 3:
		var a := TAU * K.hash1(i * 5.3 + n)
		var rr := r * (0.95 + 0.45 * K.hash1(i * 2.9))
		var p := c + B * Vector3(sin(a) * rr, r * (0.55 * K.hash1(i * 7.1) - 0.05), cos(a) * rr)
		var from: int = g.v.size()
		g.paint(Color(0.3, 0, 0), part)
		Q.cube(g, Transform3D(Basis(Vector3(1, 1, 0).normalized(), i * 1.1), p), stone * (0.35 + 0.35 * K.hash1(i * 3.7)))
		for j in range(from, g.v.size()):
			g.uv[j] = Vector2(K.hash1(i * 4.3 + 0.7), 0)
			g.uv2[j] = Vector2(a / TAU, 0)
