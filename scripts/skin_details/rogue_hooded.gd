# Hooded Rogue details (head only; the body is the Rogue's). Rebuilt Dec 2 (Ted: "the front has a bunch of weird
# rectangles poking out"): the old trim was twelve gold boxes standing in an arch in front of the face, with a gold
# spike on the peak and a clasp floating under the chin. Now:
#   - a gold braid sewn along the hood's own edge (read off the mesh: where its green meets the face), lying on
#     the hood just outside the edge, with a little knot at each end;
#   - white feathers tucked under a gold binding on the hood's right side;
#   - a gold sun embroidered flat on the back of the hood.
# (The hood is part of this head's mesh, so "bare" changes nothing here.) Coordinates are model space (rogue.gd).
extends RefCounted

const R := preload("res://scripts/skin_details/rogue.gd")


# The hood's edge round the face: [points on the hood just outside its edge, their normals], from the right cheek
# over the top to the left cheek. Seen from the front, the edge is where the hood's green starts: rays are cast at
# the head going out from the face's middle, and the first one to land on a triangle painted green is on the hood.
# (A jump in depth found the eyebrows too, and the hood's sides are nearly flush with the face.)
static func rim(tm: TriangleMesh) -> Array:
	var root := (load(R.GLB % "Rogue_Hooded") as PackedScene).instantiate()
	var mi: MeshInstance3D = null
	for n in root.find_children("*", "MeshInstance3D", true, false):
		if String(n.name).ends_with("_Head_Hooded"):
			mi = n
	if mi == null:
		root.free()
		return [[], []]
	var arr := mi.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var xf := mi.transform
	var tex := (mi.mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture
	root.free()
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var faces := PackedVector3Array()
	var green := []
	for t in idx.size() / 3:
		var uv := (uvs[idx[t * 3]] + uvs[idx[t * 3 + 1]] + uvs[idx[t * 3 + 2]]) / 3.0
		var c := img.get_pixel(clampi(int(fposmod(uv.x, 1.0) * img.get_width()), 0, img.get_width() - 1),
				clampi(int(fposmod(uv.y, 1.0) * img.get_height()), 0, img.get_height() - 1))
		green.append(c.g > c.r + 0.12 and c.g > c.b)
		for e in 3:
			faces.append(xf * vs[idx[t * 3 + e]])
	var painted := TriangleMesh.new()
	painted.create_from_faces(faces)
	var yc := 1.55
	var pts := []
	var ns := []
	for i in 41:
		var t := deg_to_rad(lerpf(-128.0, 128.0, float(i) / 40))
		var d := Vector2(sin(t), cos(t))
		var r := 0.12
		while r < 0.6:
			var hit := painted.intersect_ray(Vector3(d.x * r, yc + d.y * r, 2.0), Vector3(0, 0, -1))
			if not hit.is_empty() and green[int(hit["face_index"])]:
				break
			r += 0.006
		if r >= 0.6:
			continue
		var h := R.hit(tm, Vector3(d.x * (r + 0.024), yc + d.y * (r + 0.024), 2.0), Vector3(0, 0, -1))
		if not h.is_empty():
			pts.append(h[0])
			ns.append(h[1])
	if pts.size() < 4:
		return [[], []]
	# smoothed a little along the way (low-poly zig-zags), then evened out
	var sp := pts
	for it in 3:
		var nx := []
		for i in sp.size():
			var a: Vector3 = sp[maxi(i - 1, 0)]
			var b: Vector3 = sp[mini(i + 1, sp.size() - 1)]
			nx.append((a + sp[i] * 2.0 + b) * 0.25)
		sp = nx
	# never sunk into the hood: lifted back onto it where smoothing cut a corner
	for i in sp.size():
		var n: Vector3 = ns[i]
		var h := R.hit(tm, sp[i] + n * 0.2, -n)
		if not h.is_empty() and (h[0] - sp[i]).dot(n) > 0.0:
			sp[i] = h[0]
	return R.even(sp, ns, 0.025, false)

static func head(sk: Skeleton3D, att: BoneAttachment3D, role: String, bare: bool) -> void:
	if not R._cache.has("hooded_head"):
		var kt := R.Kit.new()
		var hood := R.surface("Rogue_Hooded", ["_Head_Hooded"])
		var gold := R.k(R.GOLD, R.GILT)
		# the braid along the edge, a little knot at each end
		var rp := rim(hood)
		var pts: Array = rp[0]
		var ns: Array = rp[1]
		if pts.size() > 3:
			kt.sweep(pts, ns, R.band(0.046, 0.011), R.k(R.GOLD, R.BRAID), false, true, [], 0.05)
			for e in [0, pts.size() - 1]:
				var f := R.frame(pts[e], ns[e], Vector3.UP)
				kt.lathe(f * Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3.ZERO),
					[Vector2(0.0, -0.004), Vector2(0.026, 0.0), Vector2(0.028, 0.01), Vector2(0.018, 0.02), Vector2(0.0, 0.024)], 10, gold)
		# white feathers tucked into the hood's right side (character's right = -X)
		var centre := Vector3(0, 1.72, 0.0)
		var h := R.onto(hood, centre, Vector3(-0.9, 0.45, -0.2))
		if not h.is_empty():
			var n: Vector3 = h[1]
			var f := R.frame(h[0] - n * 0.02, n, Vector3(-0.45, 1.0, -0.3).normalized())
			var lean := Transform3D(Basis(f.basis.x, (f.basis.y * 0.85 + n * 0.35).normalized(), f.basis.z).orthonormalized(), f.origin)
			R.tuft(kt, lean, 0.95)
		# a gold sun embroidered on the back of the hood, a sky stone in the middle
		var b := R.hit(hood, Vector3(0, 1.62, -2.0), Vector3(0, 0, 1))
		if not b.is_empty():
			R.plate(kt, hood, b[0], b[1], Vector3(1, 0, 0), R.star_outline(0.1, 8, 0.6, PI / 8.0), 0.005, 0.012, gold)
			R.plate(kt, hood, b[0], b[1], Vector3(1, 0, 0), R.disc_outline(0.13, 28), 0.005, 0.003, R.k(R.GOLD, R.BRAID), 0.88, 1)
			R.gem(kt, R.frame(b[0] + b[1] * 0.015, b[1], Vector3.UP), 0.026)
		R._cache["hooded_head"] = R._commit({"head": kt})
	R.attach(sk, att, R._cache["hooded_head"])
