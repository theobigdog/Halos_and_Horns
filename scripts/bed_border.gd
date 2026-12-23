# The border of a garden bed whose corners are round or whose side is cropped (ground_outline.gd, Dec 22): the same stones,
# timber and bones as GroundBlock lays round a square one, following the curve, and none along a cut (it meets a neighbour).
extends RefCounted

const Surfaces = preload("res://scripts/surfaces.gd")
const WoodGrain = preload("res://scripts/wood_grain.gd")

static var _wood: StandardMaterial3D


# Parts as GroundBlock._add_parts takes them. o: GroundOutline.Plan.
static func along(kind: String, o) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("border|%s|%s" % [kind, o.key])
	match kind:
		"landscaping": return _stones(_runs(o, 0.09), o.size.y, rng)
		"flowerbed": return _timber(_runs(o, 0.04), o.size.y)
		"hell_bed": return _bones(_runs(o, 0.075), o.size.y, rng)
	return []


# The whole block's outline drawn in by `into`, less what the crop took: [points, does it close], a piece each.
static func _runs(o, into: float) -> Array:
	var pts := PackedVector2Array()
	var by := {}
	for k in o.corner:
		by[k.i] = k
	for i in 4:
		if by.has(i):
			for j in by[i].n + 1:
				pts.append(by[i].pts[j] - by[i].nrm[j] * into)
		else:
			pts.append(Vector2((o.size.x * 0.5 - into) * (-1 if i == 0 or i == 3 else 1), (o.size.z * 0.5 - into) * (-1 if i < 2 else 1)))
	var out := []
	var run := PackedVector2Array()
	var cut := false
	for i in pts.size():
		var ab := _inside(pts[i], pts[(i + 1) % pts.size()], o.rect)
		if ab.is_empty():
			cut = true
			continue
		if run.is_empty() or run[-1].distance_to(ab[0]) > 0.002:
			if not run.is_empty():
				out.append(run)
				cut = true
			run = PackedVector2Array([ab[0]])
		if run[-1].distance_to(ab[1]) > 0.002:
			run.append(ab[1])
	if run.size() > 1:
		out.append(run)
	if out.size() > 1 and out[-1][-1].distance_to(out[0][0]) < 0.002:   # (the first and last are one, across the start)
		var last: PackedVector2Array = out.pop_back()
		last.append_array((out[0] as PackedVector2Array).slice(1))
		out[0] = last
	return out.filter(func(r): return r.size() > 1).map(func(r): return [r, not cut and r[0].distance_to(r[-1]) < 0.002])


static func _inside(a: Vector2, b: Vector2, r: Rect2) -> Array:
	var t0 := 0.0
	var t1 := 1.0
	var d := b - a
	for e in [[-d.x, a.x - r.position.x], [d.x, r.end.x - a.x], [-d.y, a.y - r.position.y], [d.y, r.end.y - a.y]]:
		if absf(e[0]) < 1e-9:
			if e[1] < 0.0:
				return []
		elif e[0] < 0.0:
			t0 = maxf(t0, e[1] / e[0])
		else:
			t1 = minf(t1, e[1] / e[0])
	return [a + d * t0, a + d * t1] if t1 - t0 > 0.0001 else []


static func _length(run: PackedVector2Array) -> float:
	var l := 0.0
	for i in run.size() - 1:
		l += run[i].distance_to(run[i + 1])
	return l


# The point `s` metres along a run.
static func _at(run: PackedVector2Array, s: float) -> Vector2:
	for i in run.size() - 1:
		var l := run[i].distance_to(run[i + 1])
		if s <= l or i == run.size() - 2:
			return run[i].lerp(run[i + 1], s / maxf(l, 0.0001))
		s -= l
	return run[-1]


static func _stones(runs: Array, top: float, rng: RandomNumberGenerator) -> Array:
	var GB: GDScript = load("res://scripts/ground_block.gd")
	var xf := []
	var cols := []
	for e: Array in runs:
		var run: PackedVector2Array = e[0]
		var len := _length(run)
		var n := maxi(1, roundi(len / 0.2))
		for i in (n if e[1] else n + 1):
			var s := len * i / n
			var p := _at(run, s)
			var dir := _at(run, minf(s + 0.05, len)) - _at(run, maxf(s - 0.05, 0.0))
			var k := rng.randf_range(0.85, 1.1)
			var basis := Basis(Vector3.UP, atan2(-dir.y, dir.x) + rng.randf_range(-0.2, 0.2)).scaled(Vector3(0.12 * k, 0.075 * k * rng.randf_range(0.85, 1.15), 0.085 * k))
			xf.append(Transform3D(basis, Vector3(p.x, top + 0.012, p.y)))
			var g := rng.randf_range(0.42, 0.6)
			cols.append(Color(g, g * rng.randf_range(0.95, 1.0), g * rng.randf_range(0.86, 0.97)))
	return [[GB._multi(GB._rock(true), xf, cols), GB._stones_mat(), GeometryInstance3D.SHADOW_CASTING_SETTING_ON]] if not xf.is_empty() else []


# One bent board to a run: 8 cm thick, standing 10 cm over the bed, mitred where it turns.
static func _timber(runs: Array, top: float) -> Array:
	var out := []
	for e: Array in runs:
		var pts := PackedVector2Array()
		for i in e[0].size() - 1:   # (a long straight in lengths, so it can follow the land)
			var n := maxi(1, ceili(e[0][i].distance_to(e[0][i + 1]) / 1.5))
			for j in n:
				pts.append(e[0][i].lerp(e[0][i + 1], float(j) / n))
		pts.append(e[0][-1])
		var closed: bool = e[1]
		var m := pts.size()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var y0 := top - 0.06
		var y1 := top + 0.10
		var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
			var order := [[a, na, ua], [b, nb, ub], [c, nb, uc], [a, na, ua], [c, nb, uc], [d, na, ud]]
			if (b - a).cross(c - a).dot(na + nb) > 0.0:
				order = [[a, na, ua], [c, nb, uc], [b, nb, ub], [a, na, ua], [d, na, ud], [c, nb, uc]]
			for v: Array in order:
				st.set_normal(v[1])
				st.set_uv(v[2] / WoodGrain.TILE)
				st.add_vertex(v[0])
		# at each point, which way out is (halved at a turn, and as much longer as the turn needs)
		var way := PackedVector2Array()
		for i in m:
			var before := pts[i] - pts[i - 1] if i > 0 else (pts[0] - pts[m - 2] if closed else pts[1] - pts[0])
			var after := pts[i + 1] - pts[i] if i < m - 1 else (pts[1] - pts[0] if closed else pts[m - 1] - pts[m - 2])
			var b := before.normalized()
			var a := after.normalized()
			var h := (Vector2(b.y, -b.x) + Vector2(a.y, -a.x)).normalized()
			way.append(h / maxf(h.dot(Vector2(a.y, -a.x)), 0.4) * 0.04)
		var s := 0.0
		for i in m - 1:
			var l := pts[i].distance_to(pts[i + 1])
			var a := pts[i] + way[i]
			var b := pts[i + 1] + way[i + 1]
			var a2 := pts[i] - way[i]
			var b2 := pts[i + 1] - way[i + 1]
			var d := (pts[i + 1] - pts[i]).normalized()
			var flat := Vector3(d.y, 0, -d.x)
			# (smooth round a curve, sharp at a corner)
			var na := Vector3(way[i].x, 0, way[i].y).normalized()
			var nb := Vector3(way[i + 1].x, 0, way[i + 1].y).normalized()
			if na.dot(flat) < 0.94:
				na = flat
			if nb.dot(flat) < 0.94:
				nb = flat
			quad.call(Vector3(a.x, y1, a.y), Vector3(b.x, y1, b.y), Vector3(b.x, y0, b.y), Vector3(a.x, y0, a.y), na, nb,
					Vector2(0.0, s), Vector2(0.0, s + l), Vector2(0.16, s + l), Vector2(0.16, s))
			quad.call(Vector3(a2.x, y1, a2.y), Vector3(b2.x, y1, b2.y), Vector3(b2.x, y0, b2.y), Vector3(a2.x, y0, a2.y), -na, -nb,
					Vector2(0.3, s), Vector2(0.3, s + l), Vector2(0.46, s + l), Vector2(0.46, s))
			quad.call(Vector3(a.x, y1, a.y), Vector3(b.x, y1, b.y), Vector3(b2.x, y1, b2.y), Vector3(a2.x, y1, a2.y), Vector3.UP, Vector3.UP,
					Vector2(0.6, s), Vector2(0.6, s + l), Vector2(0.68, s + l), Vector2(0.68, s))
			s += l
		if not closed:
			for i in [0, m - 1]:
				var d := (pts[1] - pts[0]).normalized() * -1.0 if i == 0 else (pts[m - 1] - pts[m - 2]).normalized()
				var n := Vector3(d.x, 0, d.y)
				var a := pts[i] + way[i]
				var b := pts[i] - way[i]
				quad.call(Vector3(a.x, y1, a.y), Vector3(b.x, y1, b.y), Vector3(b.x, y0, b.y), Vector3(a.x, y0, a.y), n, n,
						Vector2(0.0, 0.0), Vector2(0.08, 0.0), Vector2(0.08, 0.16), Vector2(0.0, 0.16))
		st.generate_tangents()
		out.append([st.commit(), _wood_mat(), GeometryInstance3D.SHADOW_CASTING_SETTING_ON, Transform3D()])
	return out


# (GroundBlock._timber_mat's wood, its grain laid along the board by the mesh's own UVs instead of straight up.)
static func _wood_mat() -> StandardMaterial3D:
	if _wood == null:
		_wood = StandardMaterial3D.new()
		_wood.albedo_color = Color(0.5, 0.33, 0.2)
		Surfaces.apply(_wood, "wood")
		_wood.uv1_triplanar = false
		_wood.uv1_scale = Vector3.ONE
	return _wood


# Old bones end to end, each lying along its stretch of the edge.
static func _bones(runs: Array, top: float, rng: RandomNumberGenerator) -> Array:
	var GB: GDScript = load("res://scripts/ground_block.gd")
	var FB: GDScript = load("res://scripts/flora_bones.gd")
	var pool := ["femur", "femur", "femur", "shin", "shin", "arm", "femur_old", "spine", "femur", "shin"]
	var per := {}
	for e: Array in runs:
		var run: PackedVector2Array = e[0]
		var len := _length(run)
		var kinds := []
		var sum := 0.0
		while sum < len and kinds.size() < 48:   # (past that, bigger bones: triangles)
			var k: String = pool[rng.randi() % pool.size()]
			kinds.append(k)
			sum += float(FB.BORDER_LEN[k]) + 0.012
		if kinds.size() > 1 and sum - len > float(FB.BORDER_LEN[kinds[-1]]) * 0.5:
			sum -= float(FB.BORDER_LEN[kinds[-1]]) + 0.012
			kinds.pop_back()
		var k_scale := clampf(len / maxf(sum, 0.01), 0.6, 2.0)
		var gap := (len - sum * k_scale) / maxf(kinds.size(), 1.0)
		var at := gap * 0.5
		for k: String in kinds:
			var l := (float(FB.BORDER_LEN[k]) + 0.012) * k_scale
			var a := _at(run, maxf(at, 0.0))
			var b := _at(run, minf(at + l, len))
			at += l + gap
			if a.distance_to(b) < 0.01:
				continue
			var d := (b - a).normalized()
			var outward := Vector3(d.y, 0, -d.x)
			var bas := Basis(Vector3.UP.cross(outward), Vector3.UP, outward)
			if rng.randf() < 0.4:
				bas = bas * Basis(Vector3.UP, PI)
			var mid := (a + b) * 0.5
			var tone := rng.randf_range(0.86, 1.04)
			if not per.has(k):
				per[k] = [[], []]
			per[k][0].append(Transform3D(bas * Basis(Vector3.UP, rng.randf_range(-0.05, 0.05)) * Basis.from_scale(Vector3.ONE * k_scale * rng.randf_range(0.95, 1.03)), Vector3(mid.x, top - 0.003, mid.y)))
			per[k][1].append(Color(tone, tone, tone * rng.randf_range(0.95, 1.0)))
	var out := []
	for k: String in per:
		out.append([GB._multi(FB.border(k), per[k][0], per[k][1]), load("res://scripts/evil_flora.gd").material(0), GeometryInstance3D.SHADOW_CASTING_SETTING_ON])
	return out
