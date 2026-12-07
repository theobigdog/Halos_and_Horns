# The toolkit for hand-built characters on the tall body (scripts/tall_rig.gd; Ted, Dec 6: new skins are tall,
# stylized and built from scratch, one angel/demon pair at a time). A character script (treetopper.gd, krampus.gd...)
# builds its meshes in model space at REST (KayKit units: feet at 0, +Z its front, +X its left, the arms straight out
# to the sides in the T-pose the rig rests in) with a Bag, and the Bag skins them itself: each vertex takes the bones
# it is nearest to (auto_weights), or whatever a part's own weight function says (skirts, long hair).
#
# Every mesh carries its rest position and a part id in CUSTOM0 (VERTEX is skinned by the time a shader sees it), a
# colour in COLOR (rgb as seen; the shader turns it linear) and two free numbers in UV2 (along, around), so a
# character's one shader can paint faces, fabric and fur that stay put on the body as it moves.
extends RefCounted

const TallRig = preload("res://scripts/tall_rig.gd")

# bone -> the bone its segment runs to ("" = `TIPS` gives the far end, as an offset from the bone)
const LINKS := {
	"hips": "spine", "spine": "chest", "chest": "head", "head": "",
	"upperarm.l": "lowerarm.l", "lowerarm.l": "wrist.l", "wrist.l": "hand.l", "hand.l": "",
	"upperarm.r": "lowerarm.r", "lowerarm.r": "wrist.r", "wrist.r": "hand.r", "hand.r": "",
	"upperleg.l": "lowerleg.l", "lowerleg.l": "foot.l", "foot.l": "toes.l", "toes.l": "",
	"upperleg.r": "lowerleg.r", "lowerleg.r": "foot.r", "foot.r": "toes.r", "toes.r": "",
}
const TIPS := {
	"head": Vector3(0, 0.36, 0), "hand.l": Vector3(0.13, 0, 0), "hand.r": Vector3(-0.13, 0, 0),
	"toes.l": Vector3(0, 0, 0.09), "toes.r": Vector3(0, 0, 0.09),
}
# Bone groups a part is usually skinned to
const BODY := ["hips", "spine", "chest", "head", "upperarm.l", "upperarm.r", "upperleg.l", "upperleg.r"]
const TORSO := ["hips", "spine", "chest", "head", "upperarm.l", "upperarm.r"]
const ARM_L := ["chest", "upperarm.l", "lowerarm.l", "wrist.l", "hand.l"]
const ARM_R := ["chest", "upperarm.r", "lowerarm.r", "wrist.r", "hand.r"]
const LEG_L := ["hips", "upperleg.l", "lowerleg.l", "foot.l", "toes.l"]
const LEG_R := ["hips", "upperleg.r", "lowerleg.r", "foot.r", "toes.r"]
const HEAD := ["head"]

static var _rests := {}           # bone -> its rest transform in model space
static var _index := {}           # bone -> index in the skeleton (the Knight's, which every body is built on)
static var _mats := {}


static func _load_rests() -> void:
	if not _rests.is_empty():
		return
	var base: Node = (load("res://assets/kaykit_characters/adventurers/Knight.glb") as PackedScene).instantiate()
	TallRig.apply(base)
	var sk: Skeleton3D = base.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count():
		_rests[sk.get_bone_name(i)] = sk.get_bone_global_rest(i)
		_index[sk.get_bone_name(i)] = i
	base.free()


# Where a bone sits at rest (model space).
static func at(bone: String) -> Vector3:
	_load_rests()
	return (_rests[bone] as Transform3D).origin


static func rest(bone: String) -> Transform3D:
	_load_rests()
	return _rests[bone]


static func bone_index(bone: String) -> int:
	_load_rests()
	return _index.get(bone, 0)


# Model space -> a BoneAttachment3D's space on that bone (the skeleton's own units).
static func space(bone: String) -> Transform3D:
	return rest(bone).affine_inverse()


static func segment(bone: String) -> Array:
	var a := at(bone)
	var to: String = LINKS.get(bone, "")
	return [a, at(to) if to != "" else a + TIPS.get(bone, Vector3(0, 0.1, 0))]


static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-8), 0.0, 1.0)
	return p.distance_to(a + ab * t)


# Skin weights for a point from the bones it is nearest to (inverse distance to each bone's segment, sharpened, the
# four strongest kept): joints blend between the two bones that meet there.
static func auto_weights(p: Vector3, bones: Array, sharp := 6.0) -> Dictionary:
	var ws := []
	for b in bones:
		var s := segment(b)
		var d := maxf(_seg_dist(p, s[0], s[1]), 0.004)
		ws.append([b, pow(1.0 / d, sharp)])
	ws.sort_custom(func(x, y): return x[1] > y[1])
	var out := {}
	var sum := 0.0
	for i in mini(4, ws.size()):
		sum += ws[i][1]
	for i in mini(4, ws.size()):
		if ws[i][1] / sum > 0.01:
			out[ws[i][0]] = ws[i][1] / sum
	return out


# ---------------- curves and shapes ----------------

# A Catmull-Rom curve through the points, n + 1 samples.
static func spline(pts: Array, n: int) -> Array:
	var out := []
	for s in n + 1:
		var f := float(s) / n * (pts.size() - 1)
		var i := mini(int(f), pts.size() - 2)
		var t := f - i
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(i + 2, pts.size() - 1)]
		var t2 := t * t
		var t3 := t2 * t
		out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	return out


# Frames along a path ([side, up, tangent] each), turned as little as possible from one point to the next.
static func frames(path: Array, up0: Vector3) -> Array:
	var out := []
	var up := up0
	for i in path.size():
		var t: Vector3 = ((path[mini(i + 1, path.size() - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		up = (up - t * up.dot(t)).normalized()
		if up.length_squared() < 0.5:
			up = t.cross(Vector3.RIGHT if absf(t.x) < 0.9 else Vector3.FORWARD).normalized()
		out.append([t.cross(up).normalized(), up, t])
	return out


# A value from a table of [x, value] rows, eased between rows.
static func profile(table: Array, x: float) -> float:
	if x <= table[0][0]:
		return table[0][1]
	for i in table.size() - 1:
		if x <= table[i + 1][0]:
			var t: float = (x - table[i][0]) / (table[i + 1][0] - table[i][0])
			t = t * t * (3.0 - 2.0 * t)
			return lerpf(table[i][1], table[i + 1][1], t)
	return table[-1][1]


# A value from a table of [x, value] rows on a smooth curve through every row (cubic Hermite, slopes from the
# neighbours): no flat spot at each row, which `profile` leaves (a ridge round a lofted skirt at every row).
static func curve(table: Array, x: float) -> float:
	var n := table.size()
	if x <= table[0][0]:
		return table[0][1]
	if x >= table[-1][0]:
		return table[-1][1]
	var i := 0
	while x > table[i + 1][0]:
		i += 1
	var x0: float = table[i][0]
	var x1: float = table[i + 1][0]
	var v0: float = table[i][1]
	var v1: float = table[i + 1][1]
	var h := x1 - x0
	var m0: float = (v1 - v0) / h if i == 0 else (v1 - table[i - 1][1]) / (x1 - table[i - 1][0])
	var m1: float = (v1 - v0) / h if i + 2 >= n else (table[i + 2][1] - v0) / (table[i + 2][0] - x0)
	var t := (x - x0) / h
	var t2 := t * t
	var t3 := t2 * t
	return (2 * t3 - 3 * t2 + 1) * v0 + (t3 - 2 * t2 + t) * h * m0 + (-2 * t3 + 3 * t2) * v1 + (t3 - t2) * h * m1


static func hash1(x: float) -> float:
	return fposmod(sin(x * 12.9898 + 78.233) * 43758.5453, 1.0)


# Smooth value noise, 0..1 (for lumps and tufts in geometry: deterministic, so every screen builds the same).
static func noise2(x: float, y: float) -> float:
	var ix := floorf(x)
	var iy := floorf(y)
	var fx := x - ix
	var fy := y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var a := hash1(ix + iy * 57.0)
	var b := hash1(ix + 1.0 + iy * 57.0)
	var c := hash1(ix + (iy + 1.0) * 57.0)
	var d := hash1(ix + 1.0 + (iy + 1.0) * 57.0)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)


static func material(key: String, code: String, params := {}) -> ShaderMaterial:
	var mk := key + str(params)
	if _mats.has(mk):
		return _mats[mk]
	if not _mats.has("sh:" + key):
		var sh := Shader.new()
		sh.code = code
		_mats["sh:" + key] = sh
	var m := ShaderMaterial.new()
	m.shader = _mats["sh:" + key]
	for k in params:
		m.set_shader_parameter(k, params[k])
	_mats[mk] = m
	return m


# A skinned mesh on the skeleton.
static func put(sk: Skeleton3D, name: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.material_override = mat
	if not sk.has_meta("tall_skin"):
		var skin := sk.create_skin_from_rest_transforms()
		# (narrowed shoulders, TallRig._narrow: bound where the pieces were built, so they come in with the joints)
		for j in skin.get_bind_count():
			var bi := skin.get_bind_bone(j)
			var shift := TallRig.narrow_shift(sk, bi if bi >= 0 else sk.find_bone(skin.get_bind_name(j)))
			if shift != Vector3.ZERO:
				skin.set_bind_pose(j, skin.get_bind_pose(j) * Transform3D(Basis(), shift))
		sk.set_meta("tall_skin", skin)
	mi.skin = sk.get_meta("tall_skin")
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	return mi


# A rigid piece on one bone (built in model space at rest).
static func hang(sk: Skeleton3D, bone: String, name: String, mesh: Mesh, mat: Material) -> Node3D:
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	att.name = name + "Mount"
	sk.add_child(att)
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = space(bone)
	att.add_child(mi)
	return att


# ---------------- a bag of skinned triangles ----------------

class Bag:
	var K = load("res://scripts/tall/tall_kit.gd")   # (the outer script: loaded, not preloaded, so it isn't cyclic)
	var v := PackedVector3Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var part := PackedFloat32Array()
	var grp := PackedInt32Array()        # smoothing group (normals only average within one)
	var wfn := PackedInt32Array()        # which weight rule each vertex uses (index into rules)
	var idx := PackedInt32Array()
	var rules := []                      # [bones array] or [Callable p -> {bone: w}]
	var cur_rule := -1
	var cur_col := Color.WHITE
	var cur_part := 0.0
	var cur_grp := 0

	# The bones the next vertices are skinned to (auto weights), or a Callable(p) -> {bone: weight}.
	func use(r) -> void:
		rules.append(r)
		cur_rule = rules.size() - 1

	func paint(c: Color, p: float) -> void:
		cur_col = c
		cur_part = p

	func group() -> void:
		cur_grp += 1

	func add(p: Vector3, t := Vector2.ZERO, t2 := Vector2.ZERO) -> int:
		v.append(p)
		col.append(cur_col)
		uv.append(t)
		uv2.append(t2)
		part.append(cur_part)
		grp.append(cur_grp)
		wfn.append(cur_rule)
		return v.size() - 1

	# One triangle facing `out` (Godot's front is clockwise seen from outside).
	func tri(a: int, b: int, c: int, out: Vector3) -> void:
		if (v[b] - v[a]).cross(v[c] - v[a]).dot(out) > 0.0:
			idx.append_array([a, c, b])
		else:
			idx.append_array([a, b, c])

	# A grid of rows (all the same length). out(p) -> outward direction. wrap: join each row's ends.
	func grid(rows: Array, out: Callable, wrap := false, uvs := [], uv2s := []) -> void:
		var n: int = rows[0].size()
		var base := v.size()
		for i in rows.size():
			for j in n:
				add(rows[i][j], uvs[i][j] if i < uvs.size() else Vector2(float(j) / maxf(n - 1, 1), float(i) / maxf(rows.size() - 1, 1)),
						uv2s[i][j] if i < uv2s.size() else Vector2.ZERO)
		var cols := n if wrap else n - 1
		for i in rows.size() - 1:
			for j in cols:
				var j2 := (j + 1) % n
				var a := base + i * n + j
				var b := base + i * n + j2
				var c := base + (i + 1) * n + j2
				var d := base + (i + 1) * n + j
				var o: Vector3 = out.call((v[a] + v[b] + v[c] + v[d]) * 0.25)
				tri(a, b, c, o)
				tri(a, c, d, o)

	# Rings joined into a tube (each ring a closed loop), outward from each ring's middle; ends capped if asked.
	func tube(rings: Array, caps := true, uv2s := []) -> void:
		var n: int = rings[0].size()
		var cen := []
		for r in rings:
			var c := Vector3.ZERO
			for p in r:
				c += p / n
			cen.append(c)
		var base := v.size()
		for i in rings.size():
			for j in n:
				add(rings[i][j], Vector2(float(j) / n, float(i) / maxf(rings.size() - 1, 1)), uv2s[i] if i < uv2s.size() else Vector2(float(i) / maxf(rings.size() - 1, 1), float(j) / n))
		for i in rings.size() - 1:
			var mid: Vector3 = (cen[i] + cen[i + 1]) * 0.5
			for j in n:
				var j2 := (j + 1) % n
				var a := base + i * n + j
				var b := base + i * n + j2
				var c := base + (i + 1) * n + j2
				var d := base + (i + 1) * n + j
				var o: Vector3 = (v[a] + v[b] + v[c] + v[d]) * 0.25 - mid
				tri(a, b, c, o)
				tri(a, c, d, o)
		if caps:
			for e in [0, rings.size() - 1]:
				var o2: int = 1 if e == 0 else rings.size() - 2
				var out: Vector3 = (cen[e] as Vector3) - (cen[o2] as Vector3)
				var m := add(cen[e], Vector2(0.5, 0.5), uv2s[e] if e < uv2s.size() else Vector2(float(e) / maxf(rings.size() - 1, 1), 0.0))
				for j in n:
					tri(m, base + e * n + j, base + e * n + (j + 1) % n, out)

	# A cross-section carried along a path: sec(i, j) -> Vector2 (x along the frame's side, y along its up).
	func sweep(path: Array, up0: Vector3, sec_n: int, sec: Callable, caps := true) -> void:
		var fr: Array = K.frames(path, up0)
		var rings := []
		var u2 := []
		for i in path.size():
			var r := []
			for j in sec_n:
				var q: Vector2 = sec.call(i, j)
				r.append((path[i] as Vector3) + (fr[i][0] as Vector3) * q.x + (fr[i][1] as Vector3) * q.y)
			rings.append(r)
			u2.append(Vector2(float(i) / maxf(path.size() - 1, 1), 0.0))
		tube(rings, caps)

	# A round tube along a path with radius r(t) (t 0..1 along it).
	func round_tube(path: Array, up0: Vector3, sides: int, r: Callable, caps := true) -> void:
		sweep(path, up0, sides, func(i: int, j: int) -> Vector2:
			var a := TAU * j / sides
			var rr: float = r.call(float(i) / maxf(path.size() - 1, 1))
			return Vector2(cos(a), sin(a)) * rr, caps)

	# A surface of directions round a centre: radius(dir) -> where the surface is that way (a head, a puff, a blob).
	func blob(c: Vector3, lat: int, lon: int, surf: Callable) -> void:
		var rows := []
		for i in lat + 1:
			var th := PI * float(i) / lat
			var row := []
			for j in lon:
				var ph := TAU * float(j) / lon
				var d := Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))
				row.append(c + surf.call(d))
			rows.append(row)
		grid(rows, func(p: Vector3) -> Vector3: return p - c, true)

	func faces() -> PackedVector3Array:
		var out := PackedVector3Array()
		for i in idx:
			out.append(v[i])
		return out

	# The mesh: smooth normals within each smoothing group, skin weights, rest positions in CUSTOM0.
	func commit() -> ArrayMesh:
		var nrm := PackedVector3Array()
		nrm.resize(v.size())
		var sums := {}
		var keys := []
		for i in v.size():
			var p := v[i] * 4000.0
			keys.append([Vector3i(roundi(p.x), roundi(p.y), roundi(p.z)), grp[i]])
		for t in idx.size() / 3:
			var a := idx[t * 3]
			var b := idx[t * 3 + 1]
			var c := idx[t * 3 + 2]
			var fn := (v[c] - v[a]).cross(v[b] - v[a])
			for i in [a, b, c]:
				var k = keys[i]
				sums[k] = sums.get(k, Vector3.ZERO) + fn
		for i in v.size():
			var s: Vector3 = sums.get(keys[i], Vector3.UP)
			nrm[i] = s.normalized() if s.length_squared() > 1e-20 else Vector3.UP
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(v.size() * 4)
		weights.resize(v.size() * 4)
		for i in v.size():
			var rule = rules[wfn[i]] if wfn[i] >= 0 else ["hips"]
			var w: Dictionary = rule.call(v[i]) if rule is Callable else K.auto_weights(v[i], rule)
			var k := 0
			var sum := 0.0
			for b in w:
				sum += w[b]
			for b in w:
				if k < 4:
					bones[i * 4 + k] = K.bone_index(b)
					weights[i * 4 + k] = w[b] / sum
					k += 1
		var custom := PackedFloat32Array()
		custom.resize(v.size() * 4)
		for i in v.size():
			custom[i * 4] = v[i].x
			custom[i * 4 + 1] = v[i].y
			custom[i * 4 + 2] = v[i].z
			custom[i * 4 + 3] = part[i]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nrm
		arr[Mesh.ARRAY_COLOR] = col
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_CUSTOM0] = custom
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = weights
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		return m

	# A rigid mesh (no skin): for pieces hung on one bone.
	func commit_rigid() -> ArrayMesh:
		var m := commit()
		var arr := m.surface_get_arrays(0)
		arr[Mesh.ARRAY_BONES] = null
		arr[Mesh.ARRAY_WEIGHTS] = null
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		return out
