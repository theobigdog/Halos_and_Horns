# The low box hedge (ground_block.gd's "edge_hedge" edging), rebuilt (a map builder's note, Dec 13: "Please increase
# the granularity and definition of the leaves on the hedges and the hedge base structure. Please make sure the
# leaves are attached. Right now they just float above it."). It was a smooth dark loaf with big single leaf cards
# standing out off it on end, so from most angles the leaves hung in a fuzz a few centimetres off the green.
# Now:
#   the base is a clipped hedge's shape (flat top, steep sides, rounded shoulders) with lumps where the shears missed,
#     drawn with the leafy clump shader (ClassicProps.clump_mat, solid: little leaves in light and shade, the gaps
#     dark), so the body itself reads as packed small leaves at any distance;
#   over it, small leafy shoots (flora.gd's shoot: a twig with nine leaves, ~8 cm) rooted 1.5-3 cm INSIDE the body
#     and lying close along its surface, outward a little, so each one visibly grows out of the hedge.
# parts() gives ground_block's edging entries ([mesh, material, shadow, Transform3D] / [MultiMesh, material, shadow]),
# placed from the block's own seeded rng as before (the same hedge on every screen).
extends RefCounted

const Flora = preload("res://scripts/flora.gd")

static var _cache := {}


# `len` along x, `tall` up, `thick` across (z), turned by `turn`; `base` its green; q = graphics quality.
static func parts(len: float, tall: float, thick: float, base: Color, rng: RandomNumberGenerator, q: int, turn: Basis, shadow: int) -> Array:
	var out := []
	var CP: GDScript = load("res://scripts/classic_props.gd")
	var body := _body(len, tall, thick, base.darkened(0.2), rng)
	out.append([body[0], CP.clump_mat(0.17, true), shadow, Transform3D(turn, Vector3.ZERO)])
	var surf: Array = body[1]   # [point, normal] on the body, about every 2-3 cm
	var greens := [base, base.lightened(0.18), base.darkened(0.18), base.lerp(Color(0.5, 0.62, 0.2), 0.4), base.lerp(Color(0.12, 0.3, 0.1), 0.4)]
	var area := len * (tall * 2.0 + thick) + thick * tall * 2.0
	var n := mini(int(area * (190.0 if q == 0 else 560.0)), 11000)   # (a 12 m block must stay under the 40k structure budget)
	var xf := []
	var cols := []
	for i in n:
		var s: Array = surf[rng.randi() % surf.size()]
		var nrm: Vector3 = s[1]
		var at: Vector3 = s[0] + Vector3(rng.randf_range(-0.012, 0.012), rng.randf_range(-0.012, 0.012), rng.randf_range(-0.012, 0.012))
		# a direction along the surface, mostly upward on the sides (shoots grow up and out), any way on the top
		var tang := nrm.cross(Vector3.UP if absf(nrm.y) < 0.7 else Vector3.RIGHT).normalized().rotated(nrm, rng.randf_range(-1.2, 1.2) if absf(nrm.y) < 0.7 else rng.randf() * TAU)
		if absf(nrm.y) < 0.7 and tang.y < 0.0:
			tang = -tang
		var lift := rng.randf_range(0.18, 0.5)   # how far it stands off the surface (0 flat on it)
		var yax := (tang + nrm * lift).normalized()
		var zax := (nrm - tang * lift).normalized()   # (its face looks out)
		var xax := yax.cross(zax).normalized()
		var sc := rng.randf_range(0.8, 1.2)
		var b := Basis(xax, yax, xax.cross(yax)).scaled(Vector3(sc, sc, sc))
		xf.append(Transform3D(turn * b, turn * (at - nrm * rng.randf_range(0.015, 0.03))))
		var c: Color = greens[rng.randi() % greens.size()]
		cols.append(c.darkened(rng.randf_range(0.0, 0.15)).lightened(0.1 * maxf(nrm.y, 0.0)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Flora.shoot(0.085)
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cols[i])
	out.append([mm, Flora.material(), shadow])
	return out


# The hedge's body: rings every ~6 cm along x round a clipped profile, pushed in and out by lumps; and spots on it to
# root shoots on. Its ends are closed by the same profile, rounded off.
static func _body(len: float, tall: float, thick: float, col: Color, rng: RandomNumberGenerator) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# the profile (across z, up y), from the foot on one side over the top to the other foot
	var prof := [Vector2(-0.47, 0.0), Vector2(-0.5, 0.3), Vector2(-0.5, 0.62), Vector2(-0.47, 0.82), Vector2(-0.38, 0.95),
			Vector2(-0.2, 1.0), Vector2(0.0, 1.0), Vector2(0.2, 1.0), Vector2(0.38, 0.95), Vector2(0.47, 0.82), Vector2(0.5, 0.62),
			Vector2(0.5, 0.3), Vector2(0.47, 0.0)]
	var np := prof.size()
	var rings := maxi(3, int(ceil(len / 0.06)) + 1)
	var ph := rng.randf() * 100.0
	var lump := func(x: float, k: int) -> float:   # (in metres, outward)
		return 0.014 * sin(x * 23.0 + k * 1.7 + ph) * sin(x * 9.0 - k * 2.3) + 0.008 * sin(x * 51.0 + k * 3.1 + ph * 2.0)
	var pos := []
	var nrm := []
	var surf := []
	for r in rings:
		var x := -len / 2.0 + len * float(r) / float(rings - 1)
		var end := absf(x) / (len / 2.0)
		var pinch := 1.0 - 0.12 * pow(end, 8.0)   # (the ends rounded in a little)
		for k in np:
			var p: Vector2 = prof[k]
			var pn := Vector2(p.x * 2.0, (p.y - 0.55) * 1.4).normalized() if k > 0 and k < np - 1 else Vector2(signf(p.x), 0.0)
			var off: float = lump.call(x, k) if k > 0 and k < np - 1 else 0.0
			var v := Vector3(x, p.y * tall * (1.0 - 0.06 * pow(end, 8.0)) + pn.y * off, p.x * thick * pinch + pn.x * off)
			pos.append(v)
			nrm.append(Vector3(0.0, pn.y, pn.x).normalized())
			if k > 0 and k < np - 1:
				surf.append([v, (nrm[nrm.size() - 1] as Vector3)])
	for r in rings - 1:
		for k in np - 1:
			var a := r * np + k
			_quad(st, pos, nrm, [a, a + 1, a + np + 1, a + np], col)
	# the underside, foot to foot (it was open: seen into wherever a hedge stands higher than you)
	for r in rings - 1:
		var a := r * np
		_tri(st, [pos[a], pos[a + np - 1], pos[a + np * 2 - 1]], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], col, Vector3.DOWN)
		_tri(st, [pos[a], pos[a + np * 2 - 1], pos[a + np]], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], col, Vector3.DOWN)
	# the two ends: a fan from the middle of the profile, its normal out along x, and shoots rooted on them too. All the way
	# round, the last one along the ground from foot to foot: without it a pointed hole stood open in every end (Dec 22)
	for r in [0, rings - 1]:
		var sx := -1.0 if r == 0 else 1.0
		var mid := Vector3(sx * len / 2.0 + sx * 0.02, tall * 0.5, 0.0)
		for k in np:
			var a: int = r * np + k
			var b: int = r * np + (k + 1) % np
			var tri := [pos[a], pos[b], mid]
			var nn := [(nrm[a] + Vector3(sx, 0, 0)).normalized(), (nrm[b] + Vector3(sx, 0, 0)).normalized(), Vector3(sx, 0, 0)]
			_tri(st, tri, nn, col, Vector3(sx, 0, 0))
		for i in int(thick * tall * 260.0):
			var u := rng.randf_range(-0.45, 0.45)
			var h := rng.randf_range(0.05, 0.92)
			surf.append([Vector3(sx * len / 2.0, h * tall, u * thick), Vector3(sx, 0.2, u).normalized()])
	return [st.commit(), surf]


static func _quad(st: SurfaceTool, pos: Array, nrm: Array, ix: Array, col: Color) -> void:
	var out: Vector3 = (nrm[ix[0]] as Vector3) + (nrm[ix[2]] as Vector3)
	_tri(st, [pos[ix[0]], pos[ix[1]], pos[ix[2]]], [nrm[ix[0]], nrm[ix[1]], nrm[ix[2]]], col, out)
	_tri(st, [pos[ix[0]], pos[ix[2]], pos[ix[3]]], [nrm[ix[0]], nrm[ix[2]], nrm[ix[3]]], col, out)


# One triangle facing along `n` (Godot: clockwise = front).
static func _tri(st: SurfaceTool, p: Array, nr: Array, col: Color, n: Vector3) -> void:
	var order := [0, 1, 2]
	if ((p[1] as Vector3) - (p[0] as Vector3)).cross((p[2] as Vector3) - (p[0] as Vector3)).dot(n) > 0.0:
		order = [0, 2, 1]
	for i in order:
		st.set_normal(nr[i])
		st.set_color(col)
		st.add_vertex(p[i])
