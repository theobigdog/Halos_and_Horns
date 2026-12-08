# The Fallen Paladin's horns (his crown, fallen_paladin.gd): two black horns grown up out of the twins' great helm
# (guardian_paladin_head.gd), each from a tarnished bronze collar high on the helm's side, sweeping out, then up and in
# like a crescent, their tips leaning a little forward. Ringed as they grow, glossy toward the tips, embers in the cracks
# at their roots (GP's SHADER, part P_HORN). Fitted to whatever head the hull describes (scaled to its width, set on its
# top), as the Magma Golem's are; on his own helm they rise from where they were built.
# Model space at rest, then the head bone's space (the crown rides a BoneAttachment3D on "head").
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const H = preload("res://scripts/tall/guardian_paladin_head.gd")

const ROOT_DIR := Vector3(0.6, 0.74, 0.02)       # where each horn grows from the helm, from its middle (his left)
# the horn's line from its root (his left; x mirrored for his right): out, up, in, the tip a little forward
const LINE := [Vector3(0.0, 0.0, 0.0), Vector3(0.045, 0.034, -0.006), Vector3(0.088, 0.088, -0.012), Vector3(0.107, 0.158, -0.004),
		Vector3(0.1, 0.232, 0.016), Vector3(0.074, 0.292, 0.036), Vector3(0.04, 0.326, 0.052)]
const R0 := 0.027

static var _cache := {}


static func crown(hull: PackedVector3Array, mat: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "FallenHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = horn_mesh()
	mi.material_override = mat
	var own := H.hull()
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := clampf(hs / hs0, 0.5, 2.5) if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	n.add_child(mi)
	return n


static func horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	for side: float in [-1.0, 1.0]:
		var d := Vector3(ROOT_DIR.x * side, ROOT_DIR.y, ROOT_DIR.z)
		var root := H.helm_pt(d, 0.012)
		var nrm := d.normalized()
		var pts := []
		for q: Vector3 in LINE:
			# (the first stretch leaves the helm along its own outward line, then the crescent)
			pts.append(to_bone * (root + nrm * 0.01 * minf(q.length() / 0.05, 1.0) + Vector3(q.x * side, q.y, q.z)))
		var path := K.spline(pts, 40)
		var cnt := path.size()
		b.group()
		b.paint(Color(1, 1, 1), H.P_HORN)
		b.sweep(path, to_bone.basis * Vector3.BACK, 12, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 12.0
			var ring := 1.0 + 0.06 * pow(absf(sin(t * 40.0)), 0.7) * (1.0 - t)
			var r := lerpf(R0, 0.0025, pow(t, 0.85)) * ring
			var flat := 1.0 - 0.14 * maxf(0.0, cos(a))
			return Vector2(cos(a) * r * flat, sin(a) * r), true)
		# the bronze collar it grows from
		var c := root + nrm * 0.011
		var ax: Array = H.across(nrm)
		var ring_pts := []
		for k in 20:
			var a := TAU * k / 20.0
			ring_pts.append(to_bone * (c + ((ax[0] as Vector3) * cos(a) + (ax[1] as Vector3) * sin(a)) * (R0 + 0.004)))
		var cb: Vector3 = to_bone * c
		b.group()
		b.paint(Color(1, 1, 1), H.P_GOLD)
		H.loop_tube(b, ring_pts, func(p: Vector3) -> Vector3: return p - cb, 7, 0.0065)
	_cache["horns"] = b.commit_rigid()
	return _cache["horns"]
