# Her body, the same for both teams (the Sara set: sara_set.gd). Built on the KayKit rig like everyone else, so she
# walks, crouches and flies with the same animations; every piece here is a skinned mesh on that skeleton.
#   head  - the KayKit Rogue's head, made hers: its eye, brow and earring islands dropped, a smaller nose, the hair
#           drawn in at the back and gathered into a ponytail (a hand-built swept lock, skinned to the head, that
#           sways a little in the shader) tied with a satin ribbon bow. The face (green/grey eyes with lashes and a
#           flick of liner, brows, a closed smiling mouth, a little blush) is painted per pixel in the head's rest
#           space by SHADER, so it stays crisp at any distance and costs no triangles. As the demon, standing
#           about, her lips part a little now and then (`mouth_open`, MOUTH_ROLES).
#   upper - a lofted torso (waist, hips, a modest bust) skinned with the Rogue body's own weights, and the Rogue's
#           arms reshaped radially into slimmer bare arms; a plain fitted sleeveless top painted on (the base the team
#           pieces dress over).
#   lower - the Rogue's legs, reshaped (thigh, knee, calf, ankle), leggings and ankle boots painted on.
# Everything is in model space at rest (KayKit units, +Z her front, +X her left, feet at 0), built once and cached.
# Colours come from PALETTE, overridden per team by the team piece's palette() (sara_set.gd).
#
# For the team pieces (sara_angel.gd / sara_demon.gd), to place things on her without eyeballing:
#   surface(["head", "hair", "face", "torso", "arms", "legs", "ponytail", "ribbon"]) -> TriangleMesh (model space, rest)
#   space(bone) -> Transform3D taking model space into a BoneAttachment3D on that bone (its rest pose undone)
#   ANCHORS: named model-space points (eyes, ears, tie point, neckline, waist, wrists, ankles...)
#   hull() -> her head's points in head-bone space (for horns / crowns, like Characters.head_hull)
extends RefCounted

const GLB := "res://assets/kaykit_characters/adventurers/%s.glb"
const MouthRig = preload("res://scripts/mouth_rig.gd")
# Which of her teams' lips part now and then standing about (Ted, Dec 6: the demons' mouths; scripts/mouth_rig.gd
# sets `mouth_open` on her head's own material copy). How wide is SHADER's MOUTH_PART: a small parting, never a gape.
const MOUTH_ROLES := ["demon"]

# Colours as seen (the shader turns them linear). A team piece's palette() may replace any of them.
const PALETTE := {
	"skin": "#f2dcc8",       # (her skin, pale: Dec 17: Characters passes the outfit's skin over this)
	"hair": "#a46bd6",       # violet
	"hair_dark": "#52307f",  # in the shade and at the roots
	"hair_light": "#e2c8ff", # the shine
	"eyes": "#7f9c8a",       # green / grey
	"eyes_ring": "#33493f",
	"brows": "#4a2c63",
	"lashes": "#1e1426",
	"lips": "#c4697a",
	"blush": "#f0919b",
	"top": "#6e5d92",        # the fitted sleeveless top
	"trim": "#e6d8ff",       # its piping
	"legs": "#463f5c",       # leggings
	"boots": "#6a4f86",
	"soles": "#2c2236",
	"ribbon": "#5fc7ad",     # the bow in her hair
	"ribbon_dots": "#f7f1ff",
}

# Part ids (CUSTOM0.w): what SHADER paints.
const P_HEAD := 0.0
const P_TORSO := 1.0
const P_ARM := 2.0
const P_LEG := 3.0
const P_PONY := 4.0
const P_RIBBON := 5.0

# Where things are (model space, rest). Measured off the KayKit Rogue's meshes; the face features are painted round
# these, and the team pieces may use them.
const ANCHORS := {
	"eye_l": Vector3(0.185, 1.585, 0.43), "eye_r": Vector3(-0.185, 1.585, 0.43),
	"brow_l": Vector3(0.19, 1.705, 0.42), "brow_r": Vector3(-0.19, 1.705, 0.42),
	"mouth": Vector3(0.0, 1.37, 0.45), "nose": Vector3(0.0, 1.5, 0.47),
	"ear_l": Vector3(0.5, 1.52, -0.01), "ear_r": Vector3(-0.5, 1.52, -0.01),
	"crown": Vector3(0.0, 2.19, 0.0),
	"neckline": Vector3(0.0, 1.06, 0.29), "bust": Vector3(0.0, 0.965, 0.3), "waist": Vector3(0.0, 0.72, 0.0),
	"hips": Vector3(0.0, 0.55, 0.0), "wrist_l": Vector3(0.71, 1.107, 0.0), "wrist_r": Vector3(-0.71, 1.107, 0.0),
	"ankle_l": Vector3(0.171, 0.15, 0.0), "ankle_r": Vector3(-0.171, 0.15, 0.0),
}

static var _cache := {}


# ---------------- the KayKit sources ----------------

static func _kaykit(c: String) -> Node:
	var key := "src:" + c
	if not _cache.has(key):
		_cache[key] = (load(GLB % c) as PackedScene).instantiate()
	return _cache[key]


static func _sk(c: String) -> Skeleton3D:
	return _kaykit(c).find_children("*", "Skeleton3D", true, false)[0]


static func _part(c: String, suffix: String) -> MeshInstance3D:
	for ch in _sk(c).get_children():
		if ch is MeshInstance3D and String(ch.name).ends_with(suffix):
			return ch
	return null


# Free the kept sources (Characters.release calls this as the game closes).
static func release() -> void:
	for k in _cache.keys():
		if str(k).begins_with("src:") and is_instance_valid(_cache[k]):
			(_cache[k] as Node).free()
			_cache.erase(k)


# The bind index (in the Rogue's skins) of a bone, found from a vertex that is all that bone.
static func _bind_of(bone: String) -> int:
	var key := "bind:" + bone
	if _cache.has(key):
		return _cache[key]
	var mi := _part("Rogue", "_Head")
	var skin: Skin = mi.skin
	var sk := _sk("Rogue")
	var want := sk.find_bone(bone)
	var out := 0
	for i in skin.get_bind_count():
		if skin.get_bind_name(i) == bone or (skin.get_bind_name(i) == "" and skin.get_bind_bone(i) == want):
			out = i
	_cache[key] = out
	return out


# ---------------- building her ----------------

# Her pieces for one slot ("head", "upper", "lower"), added to the skeleton as skinned meshes.
static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var mat := material(role, skin_hex)
	var meshes := []
	match slot:
		"head":
			meshes = [["Sara_Head", head_mesh(), "_Head"], ["Sara_Ponytail", ponytail_mesh(), "_Head"],
					["Sara_Ribbon", ribbon_mesh(), "_Head"]]
		"upper":
			meshes = [["Sara_Torso", torso_mesh(), "_Body"], ["Sara_ArmLeft", arm_mesh(1.0), "_ArmLeft"],
					["Sara_ArmRight", arm_mesh(-1.0), "_ArmRight"]]
		"lower":
			meshes = [["Sara_LegLeft", leg_mesh(1.0), "_LegLeft"], ["Sara_LegRight", leg_mesh(-1.0), "_LegRight"]]
	for m in meshes:
		var mi := MeshInstance3D.new()
		mi.name = m[0]
		mi.mesh = m[1]
		mi.skin = _part("Rogue", m[2]).skin
		mi.material_override = mat
		if m[0] == "Sara_Head" and role in MOUTH_ROLES:
			# her own copy (the shared one would part every Sara's lips at once; the shader is shared, nothing to compile)
			var own := ShaderMaterial.new()
			own.shader = mat.shader
			for u in mat.shader.get_shader_uniform_list():
				own.set_shader_parameter(u["name"], mat.get_shader_parameter(u["name"]))
			mi.material_override = own
			MouthRig.mouth_material(sk, own)
		sk.add_child(mi)
		mi.skeleton = NodePath("..")


# ---------------- mesh work ----------------

# One surface's arrays, copied.
static func _arrays(c: String, suffix: String) -> Array:
	return _part(c, suffix).mesh.surface_get_arrays(0).duplicate(true)


# The palette cell (8 x 4) a triangle is painted from.
static func _cell(uv: PackedVector2Array, a: int, b: int, c: int) -> Vector2i:
	var m := (uv[a] + uv[b] + uv[c]) / 3.0
	return Vector2i(int(fposmod(m.x, 1.0) * 8.0), int(fposmod(m.y, 1.0) * 4.0))


# Keep only the triangles `keep(centroid, cell)` says yes to; unused vertices go.
static func _filter(arr: Array, keep: Callable) -> Array:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var out_idx := PackedInt32Array()
	for t in idx.size() / 3:
		var a := idx[t * 3]
		var b := idx[t * 3 + 1]
		var c := idx[t * 3 + 2]
		if keep.call((v[a] + v[b] + v[c]) / 3.0, _cell(uv, a, b, c)):
			out_idx.append_array([a, b, c])
	arr[Mesh.ARRAY_INDEX] = out_idx
	return _compact(arr)


static func _compact(arr: Array) -> Array:
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var n: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var remap := PackedInt32Array()
	remap.resize(n)
	remap.fill(-1)
	var order := []
	for i in idx:
		if remap[i] < 0:
			remap[i] = order.size()
			order.append(i)
	for k in idx.size():
		idx[k] = remap[idx[k]]
	arr[Mesh.ARRAY_INDEX] = idx
	for slot in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
		if arr[slot] == null:
			continue
		var src = arr[slot]
		var dst = src.duplicate()
		dst.resize(order.size())
		for i in order.size():
			dst[i] = src[order[i]]
		arr[slot] = dst
	for slot in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		if arr[slot] == null:
			continue
		var src = arr[slot]
		var per: int = src.size() / n
		var dst = src.duplicate()
		dst.resize(order.size() * per)
		for i in order.size():
			for k in per:
				dst[i * per + k] = src[order[i] * per + k]
		arr[slot] = dst
	return arr


# Normals again after the vertices moved. Each corner averages the faces that meet at its place, are of its kind
# (kind[], e.g. hair or skin) and, before the move, faced within `crease[kind]` degrees of its own normal: smooth where
# the KayKit part was faceted only for want of triangles, still creased where it meant an edge.
static func _renormal(arr: Array, before: PackedVector3Array, kind := PackedByteArray(), crease := [50.0]) -> void:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var orig := []     # the faces' normals before the move (from the corners' own), and after
	var now := []
	var at := {}       # place -> faces there
	var keys := []
	for i in v.size():
		var p := v[i] * 2000.0
		keys.append(Vector3i(roundi(p.x), roundi(p.y), roundi(p.z)))
	for t in idx.size() / 3:
		var a := idx[t * 3]
		var b := idx[t * 3 + 1]
		var c := idx[t * 3 + 2]
		orig.append((before[a] + before[b] + before[c]).normalized())
		now.append((v[c] - v[a]).cross(v[b] - v[a]))   # (Godot's front is clockwise: this points out)
		for i in [a, b, c]:
			if not at.has(keys[i]):
				at[keys[i]] = []
			at[keys[i]].append(t)
	var nrm := PackedVector3Array()
	nrm.resize(v.size())
	for i in v.size():
		var k := kind[i] if i < kind.size() else 0
		var lim := cos(deg_to_rad(crease[mini(k, crease.size() - 1)]))
		var s := Vector3.ZERO
		for t: int in at[keys[i]]:
			var fk := kind[idx[t * 3]] if idx[t * 3] < kind.size() else 0
			if fk == k and (orig[t] as Vector3).dot(before[i]) > lim:
				s += now[t]
		nrm[i] = s.normalized() if s.length_squared() > 1e-16 else before[i]
	arr[Mesh.ARRAY_NORMAL] = nrm


# The finished mesh: rest positions and the part id in CUSTOM0 (the shader paints by them; VERTEX is skinned by then),
# `along` (0..1 down a lock of hair or a ribbon tail, how much it sways) in UV2.x.
static func _commit(arr: Array, part: float, along := PackedFloat32Array(), around := PackedFloat32Array()) -> ArrayMesh:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var custom := PackedFloat32Array()
	custom.resize(v.size() * 4)
	for i in v.size():
		custom[i * 4] = v[i].x
		custom[i * 4 + 1] = v[i].y
		custom[i * 4 + 2] = v[i].z
		custom[i * 4 + 3] = part
	arr[Mesh.ARRAY_CUSTOM0] = custom
	var uv2 := PackedVector2Array()
	uv2.resize(v.size())
	for i in v.size():
		uv2[i] = Vector2(along[i] if i < along.size() else 0.0, around[i] if i < around.size() else 0.0)
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_TANGENT] = null
	if arr[Mesh.ARRAY_TEX_UV] == null:
		var uv := PackedVector2Array()
		uv.resize(v.size())
		arr[Mesh.ARRAY_TEX_UV] = uv
	var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
	return m


# ---------------- the head ----------------

const NOSE_BASE := Vector3(0.0, 1.52, 0.39)   # the nose is scaled toward here: smaller, less of a bulb


static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var arr := _arrays("Rogue", "_Head")
	# drop the painted-on eyes (cell 2,0), the earrings (cell 3,0) and the brows: the small separate islands of hair over
	# the eyes (by island, not by place: the fringe comes down that far too)
	var small := _small_islands(arr, 90)
	arr = _filter(arr, func(p: Vector3, cell: Vector2i) -> bool:
		if cell == Vector2i(2, 0) or cell == Vector2i(3, 0):
			return false
		if cell == Vector2i(1, 0) and p.z > 0.28 and p.y > 1.64 and p.y < 1.8 and small.has(Vector3i((p * 500.0).round())):
			return false
		return true)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var before: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var hair := PackedByteArray()
	hair.resize(v.size())
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for t in idx.size() / 3:
		if _cell(uv, idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]) == Vector2i(1, 0):
			for k in 3:
				hair[idx[t * 3 + k]] = 1
	for i in v.size():
		var p := v[i]
		# the nose: a separate island in front of the face
		if absf(p.x) < 0.09 and p.y > 1.43 and p.y < 1.65 and p.z > 0.3:
			var d := p - NOSE_BASE
			p = NOSE_BASE + Vector3(d.x * 0.56, d.y * 0.62, d.z * 0.42)
		elif hair[i] == 1:
			p = _hair_shape(p)
		elif p.z > -0.15:
			# a gentler jaw: the face narrows a little toward a chin lifted a touch (the KayKit face was a full moon)
			var j := smoothstep(1.52, 1.2, p.y)
			p.x *= 1.0 - 0.13 * j
			p.y += 0.035 * j * j
		v[i] = p
	arr[Mesh.ARRAY_VERTEX] = v
	# (skin as one smooth surface: the KayKit face had flat facets catching the light; hair smoothed but keeping its locks)
	_renormal(arr, before, hair, [85.0, 62.0])
	_cache["head"] = _commit(arr, P_HEAD)
	return _cache["head"]


# The centroids (x500, rounded) of every triangle in an island of fewer than `most` triangles (islands: triangles
# joined through corners in the same place).
static func _small_islands(arr: Array, most: int) -> Dictionary:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var parent := range(v.size())
	var find := func(x: int, f: Callable) -> int:
		while parent[x] != x:
			parent[x] = parent[parent[x]]
			x = parent[x]
		return x
	var weld := {}
	for i in v.size():
		var k := Vector3i((v[i] * 5000.0).round())
		if weld.has(k):
			parent[find.call(i, find)] = find.call(weld[k], find)
		else:
			weld[k] = i
	for t in idx.size() / 3:
		var r0: int = find.call(idx[t * 3], find)
		for j in [1, 2]:
			var r: int = find.call(idx[t * 3 + j], find)
			if r != r0:
				parent[r] = r0
	var count := {}
	for t in idx.size() / 3:
		var r: int = find.call(idx[t * 3], find)
		count[r] = count.get(r, 0) + 1
	var out := {}
	for t in idx.size() / 3:
		if count[find.call(idx[t * 3], find)] < most:
			var c := (v[idx[t * 3]] + v[idx[t * 3 + 1]] + v[idx[t * 3 + 2]]) / 3.0
			out[Vector3i((c * 500.0).round())] = true
	return out


# The Rogue's bob, drawn in at the back and the nape so it reads as gathered up into the ponytail.
static func _hair_shape(p: Vector3) -> Vector3:
	if p.z < 0.05:
		var back := smoothstep(0.12, 0.5, -p.z)                # 0 at the sides (the locks framing her face stay put) .. 1 behind
		var low := clampf((1.85 - p.y) / 0.6, 0.0, 1.0)       # 0 at the tie .. 1 at the nape
		var k := 1.0 - 0.16 * back * low * low
		p.x *= lerpf(1.0, k, back)
		p.z *= k
		p.y += 0.05 * back * low * low                        # the ends lifted off the neck
	return p


# ---------------- the ponytail and its ribbon ----------------

# Pigtails: two tails tied behind her ears, one each side, falling over the backs of
# her shoulders, a ribbon on each. false: the one ponytail tied high at the back, as before.
const PIGTAILS := true
const PIG_R := 0.74     # a pigtail's thickness against the ponytail's
static var _r_scale := 1.0


# Where it is tied: side 0 the back of her head up high (the ponytail), -1 / 1 behind her right / left ear (the
# pigtails). Found on the hair's own surface.
static func tie(side := 0) -> Array:
	var key := "tie%d" % side
	if _cache.has(key):
		return _cache[key]
	var tm := surface(["head"])
	var from := Vector3(0.0, 1.86, -2.0) if side == 0 else Vector3(side * 2.0, 1.83, -0.9)
	var r := tm.intersect_ray(from, ((Vector3(0.0, 1.62, 0.0) if side == 0 else Vector3(0.0, 1.7, -0.06)) - from).normalized())
	var at: Vector3 = r.get("position", Vector3(0.0, 1.86, -0.5) if side == 0 else Vector3(side * 0.42, 1.8, -0.3))
	var n: Vector3 = (r.get("normal", Vector3.BACK * -1.0) as Vector3).normalized()
	if side == 0 and n.z > 0.0:
		n = -n
	elif side != 0 and n.x * side < 0.0:
		n = -n
	_cache[key] = [at, n]
	return _cache[key]


static func _sides() -> Array:
	return [-1, 1] if PIGTAILS else [0]


# The ponytail's centre line, from the tie to the tip: out and a little up, then falling, then a flick at the end.
const PONY_N := 22
static func _pony_path(side := 0) -> Array:
	var key := "pony_path%d" % side
	if _cache.has(key):
		return _cache[key]
	var t: Array = tie(side)
	var pts := []
	if side == 0:
		var a: Vector3 = t[0] + Vector3(0.0, 0.0, 0.03)
		pts = [a, a + Vector3(0.0, 0.07, -0.12), a + Vector3(0.01, 0.045, -0.25), a + Vector3(0.02, -0.09, -0.36),
				a + Vector3(0.034, -0.29, -0.4), a + Vector3(0.05, -0.5, -0.37), a + Vector3(0.07, -0.66, -0.29),
				a + Vector3(0.105, -0.76, -0.19)]
	else:
		# out from behind the ear, then falling, clear of her shoulder, behind it, a flick out at the end
		var a: Vector3 = t[0] + (t[1] as Vector3) * 0.02
		var s := float(side)
		pts = [a, a + Vector3(s * 0.08, 0.035, -0.05), a + Vector3(s * 0.15, -0.02, -0.08), a + Vector3(s * 0.19, -0.15, -0.1),
				a + Vector3(s * 0.21, -0.3, -0.11), a + Vector3(s * 0.22, -0.45, -0.1), a + Vector3(s * 0.24, -0.56, -0.07),
				a + Vector3(s * 0.29, -0.62, -0.03)]
	_cache[key] = _spline(pts, PONY_N)
	return _cache[key]


# How far the locks sit out from the ponytail's middle (times its radius): gathered at the tie.
static func _lock_off(f: float) -> float:
	return lerpf(0.22, 0.58, smoothstep(0.0, 0.2, f))


# The ponytail's radius along it (f 0 at the tie .. 1 at the tip): gathered at the tie, full, tapering.
static func _pony_r(f: float) -> float:
	var r := 0.055 + 0.082 * smoothstep(0.0, 0.2, f) - 0.032 * smoothstep(0.25, 0.65, f)
	return r * (1.0 - 0.85 * smoothstep(0.62, 1.0, f)) * _r_scale


static func ponytail_mesh() -> ArrayMesh:
	if _cache.has("pony"):
		return _cache["pony"]
	var b := Bag.new(_bind_of("head"))
	for sd in _sides():
		_tail(b, sd)
	_r_scale = 1.0
	_cache["pony"] = b.commit(P_PONY)
	_cache["pony_tm"] = b.faces()
	return _cache["pony"]


# One tail (the ponytail, or one pigtail) into the bag.
static func _tail(b, sd: int) -> void:
	_r_scale = 1.0 if sd == 0 else PIG_R
	var path := _pony_path(sd)
	var frames := _frames(path, Vector3.UP)
	var n := path.size()
	# a core, mostly hidden, so no gap shows between the locks
	var rings := []
	var alongs := []
	for i in n:
		var f := float(i) / (n - 1)
		if f > 0.9:
			break
		var ring := PackedVector3Array()
		for s in 10:
			var a := TAU * s / 10
			ring.append(path[i] + (frames[i][0] * cos(a) + frames[i][1] * sin(a)) * _pony_r(f) * 0.72)
		rings.append(ring)
		alongs.append(f)
	b.tube(rings, alongs, true)
	# six locks round it, twisting a little as they fall, fanning apart toward their pointed ends
	var locks := 7
	for k in locks:
		var phi := TAU * k / locks + 0.3 * sin(k * 2.3)
		var end := 0.88 + 0.12 * fposmod(sin(k * 12.9898) * 43758.5, 1.0)
		var lr := []
		var la := []
		for i in n:
			var f := float(i) / (n - 1)
			if f > end + 0.001:
				break
			var g := f / end
			var ang := phi + 0.9 * f
			var dir: Vector3 = frames[i][0] * cos(ang) * 1.1 + frames[i][1] * sin(ang)
			var tan_dir: Vector3 = frames[i][0] * -sin(ang) * 1.1 + frames[i][1] * cos(ang)
			var rc := _pony_r(f)
			var centre: Vector3 = path[i] + dir * rc * (_lock_off(f) + 0.5 * smoothstep(0.68, 1.0, f))
			var rr := rc * 0.6 * (1.0 - 0.9 * smoothstep(0.72, 1.0, g))
			var ring := PackedVector3Array()
			for s in 6:
				var a := TAU * s / 6
				ring.append(centre + dir.normalized() * cos(a) * rr * 0.6 + tan_dir.normalized() * sin(a) * rr)
			lr.append(ring)
			la.append(f)
		b.tube(lr, la, true)


# The ribbon round the tie: a band, a bow of two loops on top with a knot, and two tails with notched ends.
static func ribbon_mesh() -> ArrayMesh:
	if _cache.has("ribbon"):
		return _cache["ribbon"]
	var b := Bag.new(_bind_of("head"))
	for sd in _sides():
		_bow(b, sd)
	_r_scale = 1.0
	_cache["ribbon"] = b.commit(P_RIBBON)
	_cache["ribbon_tm"] = b.faces()
	return _cache["ribbon"]


# One tie's ribbon into the bag.
static func _bow(b, sd_tail: int) -> void:
	_r_scale = 1.0 if sd_tail == 0 else PIG_R
	var path := _pony_path(sd_tail)
	var frames := _frames(path, Vector3.UP)
	var i0 := 2
	var f0 := float(i0) / (path.size() - 1)
	var c0: Vector3 = path[i0]
	var d0: Vector3 = frames[i0][2]
	var side: Vector3 = frames[i0][0]
	var up: Vector3 = frames[i0][1]
	var rb := _pony_r(f0) * (_lock_off(f0) + 0.6 * 0.8) + 0.01
	# the band
	var circ := []
	var ups := []
	for s in 16:
		var a := TAU * s / 16
		var o := side * cos(a) + up * sin(a)
		circ.append(c0 + o * rb)
		ups.append(o)
	b.sweep(circ, ups, d0, _strip(0.042, 0.012), true, [], 0.0)
	# the knot, on top
	var k := c0 + up * (rb + 0.008)
	var kc := []
	var ku := []
	for s in 12:
		var a := TAU * s / 12
		var o := up * cos(a) + d0 * sin(a) * 1.15
		kc.append(k + o * 0.024)
		ku.append(o)
	b.sweep(kc, ku, side, _strip(0.04, 0.011), true, [], 0.0)
	# the loops, either side: flattened bands lying out sideways, their satin faces to the back (the ribbon's width
	# upright), flaring toward their ends, rising a little as they go out
	for sd in [-1.0, 1.0]:
		var lp := []
		var lu := []
		var lw := []
		var la := []
		var m := 22
		for s in m + 1:
			var th := TAU * s / m
			var x := 0.16 * (1.0 - cos(th)) * 0.5
			var y := 0.032 * sin(th) * pow(clampf(x / 0.16, 0.0, 1.0), 0.45)
			lp.append(k + side * sd * (x + 0.014) + d0 * (y + 0.012) + up * (0.32 * x - 0.004))
			lw.append(lerpf(0.55, 1.3, pow(clampf(x / 0.16, 0.0, 1.0), 0.8)))
			la.append(0.12)
		for s in lp.size():
			var tng: Vector3 = ((lp[(s + 1) % lp.size()] as Vector3) - (lp[(s - 1 + lp.size()) % lp.size()] as Vector3)).normalized()
			var mid: Vector3 = k + side * sd * 0.085 + d0 * 0.012 + up * 0.027
			var out: Vector3 = (lp[s] as Vector3) - mid
			lu.append((out - tng * out.dot(tng)).normalized())
		b.sweep(lp, lu, up, _strip(0.066, 0.01), false, la, 0.0, lw)	# the tails: down and back over the ponytail, kept just clear of its surface, ends cut in a V
	for sd in [-1.0, 1.0]:
		var ctrl := [k + side * sd * 0.014, k + side * sd * 0.06 + Vector3(0, -0.06, -0.05), k + side * sd * 0.09 + Vector3(0, -0.15, -0.09),
				k + side * sd * 0.1 + Vector3(0, -0.25, -0.1), k + side * sd * 0.11 + Vector3(0, -0.33, -0.09)]
		var tp := _spline(ctrl, 10)
		var tu := []
		var ta := []
		for s in tp.size():
			# nearest point of the ponytail's centre line: stay outside it
			var best := 0
			for j in path.size():
				if (path[j] as Vector3).distance_to(tp[s]) < (path[best] as Vector3).distance_to(tp[s]):
					best = j
			var out: Vector3 = (tp[s] as Vector3) - (path[best] as Vector3)
			var need := _pony_r(float(best) / (path.size() - 1)) + 0.012
			if out.length() < need:
				tp[s] = (path[best] as Vector3) + out.normalized() * need
			tu.append(out.normalized())
			ta.append(0.15 + 0.6 * float(s) / (tp.size() - 1))
		b.sweep(tp, tu, Vector3.ZERO, _strip(0.058, 0.009), false, ta, 0.03)


# A Catmull-Rom curve through the points, `n` samples.
static func _spline(pts: Array, n: int) -> Array:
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


# A ribbon's cross-section: x across its width, y through it (a touch domed).
static func _strip(w: float, t: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-w / 2, -t / 2), Vector2(-w / 2, t / 2), Vector2(0, t / 2 + t * 0.4), Vector2(w / 2, t / 2),
			Vector2(w / 2, -t / 2), Vector2(0, -t / 2)])


# A frame (side, up) along a path: perpendicular to it, turned as little as possible from one point to the next.
static func _frames(path: Array, up0: Vector3) -> Array:
	var out := []
	var up := up0
	for i in path.size():
		var t: Vector3 = ((path[mini(i + 1, path.size() - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		up = (up - t * up.dot(t)).normalized()
		var side := t.cross(up).normalized()
		out.append([side, up, t])
	return out


# ---------------- the torso ----------------

# [y, half width, half depth] up the body (KayKit units), hips to neck; a rounded-box section (SQUARE) between.
const TORSO := [
	[0.392, 0.16, 0.13], [0.405, 0.25, 0.2], [0.43, 0.315, 0.245], [0.47, 0.345, 0.268], [0.53, 0.358, 0.28],
	[0.6, 0.352, 0.276], [0.66, 0.332, 0.265], [0.71, 0.31, 0.255], [0.76, 0.302, 0.25], [0.81, 0.308, 0.252],
	[0.86, 0.322, 0.256], [0.9, 0.333, 0.258], [0.94, 0.341, 0.258], [0.98, 0.346, 0.257], [1.02, 0.348, 0.255],
	[1.06, 0.346, 0.25], [1.1, 0.338, 0.244], [1.135, 0.326, 0.236], [1.17, 0.304, 0.222], [1.2, 0.27, 0.2],
	[1.225, 0.215, 0.168], [1.245, 0.15, 0.126], [1.265, 0.112, 0.104], [1.32, 0.104, 0.098], [1.35, 0.07, 0.065],
]
const SQUARE := 2.6
const BUST := 0.074


static func _torso_point(y: float, a: float, hw: float, hd: float) -> Vector3:
	var c := cos(a)
	var s := sin(a)
	var x := signf(c) * pow(absf(c), 2.0 / SQUARE) * hw
	var z := signf(s) * pow(absf(s), 2.0 / SQUARE) * hd
	if z > 0.0:
		# the bust: two soft rounds, joined in the middle (a fitted top over them), fuller below than above
		var by := 0.965
		var vy := exp(-pow((y - by) / (0.09 if y > by else 0.05), 2.0))
		var lobe := maxf(exp(-pow((x - 0.14) / 0.1, 2.0)), exp(-pow((x + 0.14) / 0.1, 2.0)))
		var bridge := 0.66 * exp(-pow(x / 0.13, 2.0))
		z += BUST * vy * maxf(lobe, bridge) * smoothstep(0.0, 0.6, s)
		z += 0.008 * exp(-pow((y - 0.5) / 0.08, 2.0))          # a little belly below the waist, soft
	else:
		z -= 0.03 * exp(-pow((y - 0.5) / 0.075, 2.0)) * smoothstep(0.0, -0.7, s) * (1.0 - smoothstep(0.1, 0.3, absf(x)) * 0.5)
		z += 0.018 * exp(-pow((y - 0.78) / 0.1, 2.0)) * smoothstep(0.0, -0.7, s)    # the small of the back
	return Vector3(x, y, z)


static func torso_mesh() -> ArrayMesh:
	if _cache.has("torso"):
		return _cache["torso"]
	var b := Bag.new(-1)
	var segs := 36
	var rings := []
	var alongs := []
	for row in TORSO:
		var ring := PackedVector3Array()
		for s in segs:
			var a := TAU * s / segs - PI * 0.5   # (the seam at the back)
			ring.append(_torso_point(row[0], a, row[1], row[2]))
		rings.append(ring)
		alongs.append(0.0)
	b.tube(rings, alongs, true)
	# skin weights: each vertex takes the Rogue body's nearest vertex's
	b.weights_from(_arrays("Rogue", "_Body"))
	_cache["torso"] = b.commit(P_TORSO)
	_cache["torso_tm"] = b.faces()
	return _cache["torso"]


# ---------------- arms and legs: the Rogue's, reshaped ----------------

# Radius along the arm (x from the body out to the fingertips, KayKit units): bare, slimmer, a soft elbow.
const ARM := [[0.0, 0.135], [0.2, 0.13], [0.3, 0.122], [0.4, 0.112], [0.47, 0.104], [0.55, 0.1], [0.63, 0.088],
		[0.69, 0.078], [0.74, 0.085], [0.8, 0.1], [0.9, 0.1], [1.0, 0.09]]


static func _profile(table: Array, x: float) -> float:
	if x <= table[0][0]:
		return table[0][1]
	for i in table.size() - 1:
		if x <= table[i + 1][0]:
			var t: float = (x - table[i][0]) / (table[i + 1][0] - table[i][0])
			t = t * t * (3.0 - 2.0 * t)
			return lerpf(table[i][1], table[i + 1][1], t)
	return table[-1][1]


static func arm_mesh(side: float) -> ArrayMesh:
	var key := "arm%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var arr := _arrays("Rogue", "_ArmLeft" if side > 0.0 else "_ArmRight")
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var before: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	# its own radius now (the widest vertex in each slice along it): every vertex is scaled to the new one
	var own := _slices(v, func(p: Vector3) -> float: return absf(p.x), func(p: Vector3) -> float: return Vector2(p.y - 1.107, p.z).length(), 0.0, 1.0, 40)
	for i in v.size():
		var p := v[i]
		var x := absf(p.x)
		var r0: float = _sample(own, x, 0.0, 1.0)
		var k := _profile(ARM, x) / maxf(r0, 0.01)
		if x > 0.74:
			k = lerpf(k, 0.86, smoothstep(0.74, 0.8, x))   # (the hand keeps its own shape, a size smaller)
		# (inside the body the arm's root is squeezed small, round the shoulder joint: as the arm hangs down, whatever
		# is inboard of the joint swings up, and the Rogue's poked out of the shoulders)
		var nx := p.x if x < 0.8 else signf(p.x) * (0.8 + (x - 0.8) * 0.9)
		if x < 0.2:
			k *= lerpf(0.55, 1.0, smoothstep(0.12, 0.2, x))
			nx = signf(p.x) * lerpf(0.17, 0.2, smoothstep(0.09, 0.2, x))
		var o := Vector2(p.y - 1.107, p.z) * k
		v[i] = Vector3(nx, 1.107 + o.x, o.y)
	arr[Mesh.ARRAY_VERTEX] = v
	_renormal(arr, before)
	_cache[key] = _commit(arr, P_ARM)
	return _cache[key]


# Radius up the leg (y, KayKit units): thigh, knee, calf, ankle; the foot a little neater.
const LEG := [[0.0, 0.1], [0.08, 0.1], [0.13, 0.08], [0.2, 0.088], [0.25, 0.094], [0.3, 0.088], [0.35, 0.098],
		[0.42, 0.116], [0.53, 0.128]]


static func leg_mesh(side: float) -> ArrayMesh:
	var key := "leg%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var arr := _arrays("Rogue", "_LegLeft" if side > 0.0 else "_LegRight")
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var before: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var cx := 0.171 * side
	var own := _slices(v, func(p: Vector3) -> float: return p.y, func(p: Vector3) -> float: return Vector2(p.x - cx, p.z).length(), 0.0, 0.55, 30)
	for i in v.size():
		var p := v[i]
		if p.y < 0.12:   # the foot: a little narrower, the same length
			v[i] = Vector3(cx + (p.x - cx) * 0.9, p.y, p.z * 0.95)
			continue
		var r0: float = _sample(own, p.y, 0.0, 0.55)
		var k := _profile(LEG, p.y) / maxf(r0, 0.01)
		k = lerpf(0.92, k, smoothstep(0.12, 0.16, p.y))
		v[i] = Vector3(cx + (p.x - cx) * k, p.y, p.z * k)
	arr[Mesh.ARRAY_VERTEX] = v
	_renormal(arr, before)
	_cache[key] = _commit(arr, P_LEG)
	return _cache[key]


# The largest `rad(p)` in each of n slices of `along(p)` from a to b, gaps filled from the neighbours.
static func _slices(v: PackedVector3Array, along: Callable, rad: Callable, a: float, b: float, n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	for p in v:
		var i := clampi(int((along.call(p) - a) / (b - a) * n), 0, n - 1)
		out[i] = maxf(out[i], rad.call(p))
	for i in n:
		if out[i] <= 0.0:
			out[i] = out[i - 1] if i > 0 else 0.1
	return out


static func _sample(s: PackedFloat32Array, x: float, a: float, b: float) -> float:
	var f := clampf((x - a) / (b - a) * s.size() - 0.5, 0.0, s.size() - 1.0)
	var i := mini(int(f), s.size() - 2)
	return lerpf(s[i], s[i + 1], f - i)


# ---------------- for the team pieces ----------------

# Her meshes as one TriangleMesh in model space (rest), for casting rays at.
static func surface(parts: Array) -> TriangleMesh:
	var key := "tm:" + ",".join(parts)
	if _cache.has(key):
		return _cache[key]
	var faces := PackedVector3Array()
	for p in parts:
		match p:
			"head", "hair", "face":
				var m := head_mesh()
				var a := m.surface_get_arrays(0)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
				var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				for t in idx.size() / 3:
					var is_hair := _cell(uv, idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]) == Vector2i(1, 0)
					if p == "head" or (p == "hair") == is_hair:
						for k in 3:
							faces.append(v[idx[t * 3 + k]])
			"torso":
				torso_mesh()
				faces.append_array(_cache["torso_tm"])
			"ponytail":
				ponytail_mesh()
				faces.append_array(_cache["pony_tm"])
			"ribbon":
				ribbon_mesh()
				faces.append_array(_cache["ribbon_tm"])
			"arms":
				faces.append_array(arm_mesh(1.0).get_faces())
				faces.append_array(arm_mesh(-1.0).get_faces())
			"legs":
				faces.append_array(leg_mesh(1.0).get_faces())
				faces.append_array(leg_mesh(-1.0).get_faces())
	var tm := TriangleMesh.new()
	tm.create_from_faces(faces)
	_cache[key] = tm
	return tm


# Model space into a BoneAttachment3D on `bone` (in the skeleton's own units: the character's scale is above it).
static func space(bone: String) -> Transform3D:
	var sk := _sk("Rogue")
	return sk.get_bone_global_rest(sk.find_bone(bone)).affine_inverse()


# Her head's points in head-bone space (Characters.head_hull's job for the KayKit heads): horns and crowns root here.
static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := space("head")
	var a := head_mesh().surface_get_arrays(0)
	for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
		out.append(to_bone * p)
	_cache["hull"] = out
	return out


# ---------------- a bag of skinned triangles ----------------

class Bag:
	var v := PackedVector3Array()
	var along := PackedFloat32Array()
	var around := PackedFloat32Array()   # (0..1 round a tube: the shader's strands run along it)
	var idx := PackedInt32Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var bone := 0

	func _init(b: int) -> void:
		bone = b

	func add(p: Vector3, f: float, a := 0.0) -> int:
		v.append(p)
		along.append(f)
		around.append(a)
		bones.append_array([maxi(bone, 0), 0, 0, 0])
		weights.append_array([1.0, 0.0, 0.0, 0.0])
		return v.size() - 1

	# One triangle facing `out` (Godot's front is clockwise seen from outside).
	func tri(a: int, b: int, c: int, out: Vector3) -> void:
		if (v[b] - v[a]).cross(v[c] - v[a]).dot(out) > 0.0:
			idx.append_array([a, c, b])
		else:
			idx.append_array([a, b, c])

	# Rings (all the same count) joined round and along; capped at both ends (the last ring to a point if `point`).
	func tube(rings: Array, alongs: Array, caps: bool) -> void:
		var n: int = (rings[0] as PackedVector3Array).size()
		var base := v.size()
		var cen := []
		for i in rings.size():
			var c := Vector3.ZERO
			for p in rings[i]:
				c += p / n
			cen.append(c)
			for j in n:
				add(rings[i][j], alongs[i], float(j) / n)
		for i in rings.size() - 1:
			for j in n:
				var j2 := (j + 1) % n
				var a := base + i * n + j
				var b := base + i * n + j2
				var c := base + (i + 1) * n + j2
				var d := base + (i + 1) * n + j
				var out: Vector3 = (v[a] + v[b] + v[c] + v[d]) * 0.25 - (cen[i] + cen[i + 1]) * 0.5
				tri(a, b, c, out)
				tri(a, c, d, out)
		if caps:
			for e in [0, rings.size() - 1]:
				var o: int = 1 if e == 0 else rings.size() - 2
				var out: Vector3 = cen[e] - cen[o]
				var m := add(cen[e], alongs[e])
				for j in n:
					tri(m, base + e * n + j, base + e * n + (j + 1) % n, out)

	# A cross-section carried along a path. sec: x across (along `across`, or path tangent x ups[i] if that is zero),
	# y along ups[i] (the surface's outward normal there). closed: round a loop. notch > 0 cuts the far end in a V.
	func sweep(path: Array, ups: Array, across: Vector3, sec: PackedVector2Array, closed: bool, alongs: Array, notch: float, widths: Array = []) -> void:
		var rings := []
		var al := []
		var m := path.size()
		var w := 0.0
		for q in sec:
			w = maxf(w, absf(q.x))
		for i in m:
			var p: Vector3 = path[i]
			var nx: Vector3 = path[(i + 1) % m] if closed or i < m - 1 else p
			var pv: Vector3 = path[(i - 1 + m) % m] if closed or i > 0 else p
			var t := (nx - pv).normalized()
			var up: Vector3 = ups[i]
			up = (up - t * up.dot(t)).normalized()
			var x := across - t * across.dot(t) - up * across.dot(up) if across != Vector3.ZERO else t.cross(up)
			x = x.normalized()
			var r := PackedVector3Array()
			for q in sec:
				var wk: float = widths[i] if i < widths.size() else 1.0
				var pt: Vector3 = p + x * q.x * wk + up * q.y
				if notch > 0.0 and not closed and i == m - 1:
					pt -= t * notch * (1.0 - absf(q.x) / w)
				r.append(pt)
			rings.append(r)
			al.append(alongs[i] if i < alongs.size() else 0.0)
		if closed:
			rings.append(rings[0])
			al.append(al[0])
		tube(rings, al, not closed)

	# Skin weights from the nearest vertex of a KayKit part (arrays): the torso moves as the Rogue's body did.
	func weights_from(arr: Array) -> void:
		var sv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var sb: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var sw: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per: int = sb.size() / sv.size()
		for i in v.size():
			var best := 0
			var bd := INF
			for j in sv.size():
				var d := v[i].distance_squared_to(sv[j])
				if d < bd:
					bd = d
					best = j
			for k in 4:
				bones[i * 4 + k] = sb[best * per + k] if k < per else 0
				weights[i * 4 + k] = sw[best * per + k] if k < per else 0.0

	func faces() -> PackedVector3Array:
		var out := PackedVector3Array()
		for i in idx:
			out.append(v[i])
		return out

	# Smooth normals (corners in one place share theirs), then the mesh.
	func commit(part: float) -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_INDEX] = idx
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = weights
		var nrm := PackedVector3Array()
		nrm.resize(v.size())
		var sums := {}
		var keys := []
		for i in v.size():
			var p := v[i] * 4000.0
			keys.append(Vector3i(roundi(p.x), roundi(p.y), roundi(p.z)))
		for t in idx.size() / 3:
			var a := idx[t * 3]
			var b := idx[t * 3 + 1]
			var c := idx[t * 3 + 2]
			var fn := (v[c] - v[a]).cross(v[b] - v[a])
			for i in [a, b, c]:
				sums[keys[i]] = sums.get(keys[i], Vector3.ZERO) + fn
		for i in v.size():
			nrm[i] = (sums[keys[i]] as Vector3).normalized()
		arr[Mesh.ARRAY_NORMAL] = nrm
		return load("res://scripts/sara/sara_body.gd")._commit(arr, part, along, around)


# ---------------- her material ----------------

static func material(role: String, skin_hex: String) -> ShaderMaterial:
	var pal := PALETTE.duplicate()
	var team = load("res://scripts/sara/sara_set.gd").palette(role)
	for k in team:
		pal[k] = team[k]
	if skin_hex != "":
		pal["skin"] = skin_hex
	var key := "mat:%s:%s" % [role, str(pal)]
	if _cache.has(key):
		return _cache[key]
	if not _cache.has("shader"):
		var sh := Shader.new()
		sh.code = SHADER
		_cache["shader"] = sh
	var m := ShaderMaterial.new()
	m.shader = _cache["shader"]
	for k in pal:
		var c = pal[k]
		m.set_shader_parameter(k + "_col", c if c is Color else Color.from_string(str(c), Color.MAGENTA))
	m.set_shader_parameter("demon", role == "demon")
	m.set_shader_parameter("tie_pos", tie(1)[0] if PIGTAILS else tie()[0])
	m.set_shader_parameter("pigtails", PIGTAILS)
	_cache[key] = m
	return m


const SHADER := """
shader_type spatial;
render_mode diffuse_burley;
// colours as seen (turned linear at the end)
uniform vec3 skin_col;
uniform vec3 hair_col;
uniform vec3 hair_dark_col;
uniform vec3 hair_light_col;
uniform vec3 eyes_col;
uniform vec3 eyes_ring_col;
uniform vec3 brows_col;
uniform vec3 lashes_col;
uniform vec3 lips_col;
uniform vec3 blush_col;
uniform vec3 top_col;
uniform vec3 trim_col;
uniform vec3 legs_col;
uniform vec3 boots_col;
uniform vec3 soles_col;
uniform vec3 ribbon_col;
uniform vec3 ribbon_dots_col;
uniform bool demon = false;
uniform vec3 tie_pos = vec3(0.0, 1.86, -0.5);
uniform float mouth_open = 0.0;   // (0 shut .. 1 her lips parted their widest: scripts/mouth_rig.gd)
const float MOUTH_PART = 0.016;   // (how far apart her lips are at the middle at their widest; the mouth is 0.116 across)
uniform bool pigtails = false;   // (the back's strands run to the nearer of two ties at the sides, parted down the middle)
varying vec3 rp;
varying float part;
varying float along;
varying float around;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	along = UV2.x;
	around = UV2.y;
	// the ponytail and the ribbon's tails sway a little (more toward the tip), each body on its own beat
	if (part > 3.5) {
		float ph = dot(MODEL_MATRIX[3].xyz, vec3(1.7, 0.0, 2.3));
		float w = along * along;
		float t = TIME + ph;
		VERTEX.x += w * (0.035 * sin(t * 1.9) + 0.012 * sin(t * 3.7 + 1.0));
		VERTEX.z += w * 0.018 * sin(t * 1.5 + 0.6);
		VERTEX.y += w * 0.008 * sin(t * 3.8);
	}
}

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
// coverage of a band |d| < w, smoothed over a pixel
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }

// One eye. q: face-space offset from its middle, x toward the OUTER corner. Returns colour in rgb, coverage in a;
// gloss: how wet it looks; glint: the catchlights. An almond, its outer corner lifted, the upper lid a little lowered
// over the iris (a confident look), the lash line running on into a flick of liner.
float lid_up(float t) { float tl = 0.003 + 0.011 * t; return tl + 0.056 * sqrt(max(1.0 - t * t, 0.0)) * (1.0 - 0.2 * t); }
float lid_lo(float t) { float tl = 0.003 + 0.011 * t; return tl - 0.034 * pow(max(1.0 - t * t, 0.0), 0.7) * (1.0 + 0.2 * t); }
vec4 eye(vec2 q, out float gloss, out float glint) {
	gloss = 0.0; glint = 0.0;
	float W = 0.08;
	float t = clamp(q.x / W, -1.0, 1.0);
	float up = lid_up(t);
	float lo = lid_lo(t);
	float in_x = abs(q.x) / W;
	float din = max(max(q.y - up, lo - q.y), (in_x - 1.0) * 0.05);
	vec3 col = vec3(0.0);
	float cov = 0.0;
	if (din < 0.02) {
		// the white, warm, shaded under the upper lid and toward the corners
		vec3 white = vec3(0.96, 0.94, 0.92) * (1.0 - 0.25 * smoothstep(0.45, 1.0, in_x)) * (1.0 - 0.4 * smoothstep(-0.026, 0.0, q.y - up));
		// the iris: green-grey, a darker ring at its rim, a warm ring round the pupil, fine streaks
		vec2 ic = vec2(-0.006, 0.0);
		float ri = 0.044;
		vec2 iq = q - ic;
		float r = length(iq) / ri;
		float ang = atan(iq.y, iq.x);
		float streak = 0.5 + 0.5 * sin(ang * 23.0 + sin(ang * 7.0) * 2.0);
		vec3 iris = mix(eyes_col * 1.22, eyes_col * 0.7, smoothstep(0.35, 0.95, r));
		iris = mix(iris, vec3(0.74, 0.68, 0.42), (1.0 - smoothstep(0.34, 0.52, r)) * 0.5);
		iris *= 0.84 + 0.28 * streak * smoothstep(0.3, 0.6, r);
		iris = mix(iris, eyes_ring_col, smoothstep(0.8, 0.97, r));
		float pupil = 1.0 - smoothstep(0.34, 0.38, r);
		iris = mix(iris, vec3(0.03, 0.03, 0.04), pupil);
		iris *= 1.0 - 0.5 * smoothstep(-0.03, 0.0, q.y - up);         // the lid's shadow across its top
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		gloss = 1.0;
		// catchlights
		float c1 = inside(length(q - ic - vec2(-0.015, 0.017)) - 0.0095);
		float c2 = inside(length(q - ic - vec2(0.014, -0.014)) - 0.0045);
		glint = max(c1, c2 * 0.8);
		col = mix(col, vec3(1.0), glint);
		cov = inside(din);
	}
	// the upper lash line: thicker toward the outer corner, then on into the flick (it starts where the line ends)
	float lw = mix(0.003, 0.0085, smoothstep(-0.7, 1.0, t));
	float lash = band(q.y - up - lw * 0.55, lw) * (1.0 - smoothstep(W * 0.99, W * 1.01, abs(q.x)));
	vec2 wa = vec2(W * 0.9, lid_up(0.9) + 0.004);
	vec2 wb = vec2(W + 0.03, lid_up(1.0) + 0.026);
	float hw = clamp(dot(q - wa, wb - wa) / dot(wb - wa, wb - wa), 0.0, 1.0);
	lash = max(lash, inside(seg_d(q, wa, wb) - mix(0.0075, 0.0007, pow(hw, 0.8))));
	// a few lashes off the outer half
	for (int k = 0; k < 3; k++) {
		float tk = 0.3 + 0.2 * float(k);
		vec2 a = vec2(tk * W, lid_up(tk) + 0.006);
		vec2 b = a + vec2(0.01 + 0.006 * float(k), 0.012 - 0.002 * float(k));
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		lash = max(lash, inside(seg_d(q, a, b) - mix(0.0024, 0.0005, hk)));
	}
	// a fine line under the eye, from the middle out, meeting the flick
	float low_line = band(q.y - lo + 0.0018, 0.0014) * smoothstep(-0.1, 0.6, t) * (1.0 - smoothstep(W * 0.97, W * 1.02, abs(q.x))) * 0.75;
	// the crease of the lid, faint
	float crease = band(q.y - up - 0.02 + 0.005 * t * t, 0.0014) * (1.0 - smoothstep(0.5, 0.95, abs(t + 0.05))) * 0.3;
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	col = mix(col, mix(skin_col, lashes_col, 0.55), low_line * (1.0 - lash));
	cov = max(cov, low_line);
	col = mix(col, skin_col * 0.74, crease * (1.0 - cov));
	cov = max(cov, crease);
	return vec4(col, cov);
}

// A brow: low and straight at the inner end, arching at two thirds and tapering out (a little defiant).
float brow(vec2 q) {
	float W = 0.09;
	float t = q.x / W;
	float y = 0.019 * (1.0 - pow(abs((t - 0.38) / 1.38), 2.0) * 1.7) + 0.002 * t;
	float w = mix(0.0092, 0.0017, smoothstep(-0.85, 1.0, t));
	return band(q.y - y, w) * (1.0 - smoothstep(0.9, 1.02, abs(t))) * smoothstep(-1.04, -0.92, t);
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.55;
	float spec = 0.4;
	float rim = 0.2;
	float sss = 0.0;
	vec3 emit = vec3(0.0);
	float n1 = n3(rp * 23.0);
	float n2 = n3(rp * 97.0);
	vec2 cell = floor(fract(UV) * vec2(8.0, 4.0));
	bool hair = (part < 0.5 && distance(cell, vec2(1.0, 0.0)) < 0.5) || (part > 3.5 && part < 4.5);
	if (hair) {
		// violet hair: darker underneath and toward the nape, a soft shine band, fine strands
		float lift = smoothstep(1.2, 2.15, rp.y);
		vec3 hc = mix(hair_dark_col, hair_col, 0.45 + 0.55 * lift);
		float strand;
		if (part > 3.5) {
			// strands running down each lock (around: 0..1 round it), broken up a little
			float au = around * 7.0 + n3(rp * 9.0) * 0.6;     // seven locks round it, each its own tone
			float lid = floor(au);
			float lf = fract(au);
			float tone = 0.78 + 0.44 * h3(vec3(lid, 3.0, 7.0));
			float groove = 1.0 - (1.0 - smoothstep(0.0, 0.14, min(lf, 1.0 - lf))) * 0.35;
			float fa = around * 6.2832 * 34.0 + n3(rp * 28.0) * 2.5;   // fine hairs in each lock
			float fine = (0.5 + 0.5 * sin(fa)) * (0.75 + 0.5 * h3(vec3(floor(fa / 6.2832), lid, 1.0)));
			fine = mix(fine, 0.6, smoothstep(0.6, 2.2, fwidth(fa)));
			strand = tone * groove * (0.55 + 0.45 * fine);
			strand = mix(strand, n3(vec3(around * 40.0, along * 9.0, 0.0)), 0.2);
			hc = mix(hc, hair_dark_col, 0.35 * (1.0 - along) * 0.4);
		} else {
			// fine strands: at the back they run to the tie, on top and at the sides out and down from the crown
			float a_back = pigtails ? atan(abs(rp.x) - tie_pos.x, rp.y - tie_pos.y) * 110.0 : atan(rp.x, rp.y - tie_pos.y) * 110.0;
			float a_top = atan(rp.x, rp.z - 0.05) * 110.0;
			float wb = smoothstep(0.05, -0.3, rp.z) * smoothstep(2.15, 1.95, rp.y);
			float a = mix(a_top, a_back, wb) + n3(rp * 22.0) * 1.6;
			// locks (about four strands wide, each its own tone, a shaded groove between them), then fine single hairs
			float la = a / 25.13 + n3(rp * 7.0) * 0.5;
			float lid = floor(la);
			float lf = fract(la);
			float lfw = fwidth(la);
			float tone = mix(0.78 + 0.44 * h3(vec3(lid, 11.0, 5.0)), 1.0, smoothstep(0.25, 0.8, lfw));
			float groove = 1.0 - (1.0 - smoothstep(0.0, 0.12, min(lf, 1.0 - lf))) * 0.3 * (1.0 - smoothstep(0.08, 0.3, lfw));
			float s = 0.5 + 0.5 * sin(a) * (0.6 + 0.4 * n3(rp * 40.0));
			float fa = a * 2.6;
			float fine = (0.5 + 0.5 * sin(fa)) * (0.7 + 0.6 * h3(vec3(floor(fa / 6.2832), lid, 2.0)));
			fine = mix(fine, 0.62, smoothstep(0.6, 2.2, fwidth(fa)));
			s = mix(s, 0.5, smoothstep(0.5, 2.0, fwidth(a)));
			strand = (0.2 + 0.32 * s + 0.28 * fine + 0.2 * n3(rp * vec3(70.0, 10.0, 70.0))) * tone * groove;
		}
		hc *= 0.7 + 0.45 * strand;
		vec3 vn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float shine = smoothstep(0.35, 0.75, vn.y) * (1.0 - smoothstep(0.75, 0.98, vn.y));
		hc = mix(hc, hair_light_col, shine * (0.35 + 0.3 * strand));
		c = hc;
		rough = 0.5;
		spec = 0.35;
		rim = 0.3;
	} else if (part > 4.5) {
		// satin ribbon with little dots
		float dots = inside(length(fract(rp * 62.0) - 0.5) - 0.16);
		c = mix(ribbon_col, ribbon_dots_col, dots * 0.85);
		rough = 0.25;
		spec = 0.7;
		rim = 0.4;
	} else if (part < 0.5) {
		// skin of the head: the face is painted on (front only)
		c = skin_col * (0.97 + 0.05 * n1);
		sss = 1.0;
		// a soft shade under the fringe and toward the sides of the face, so it isn't a flat plate
		c *= 1.0 - 0.13 * smoothstep(1.7, 1.83, rp.y) * step(0.2, rp.z) - 0.1 * smoothstep(0.3, 0.46, abs(rp.x)) * step(0.0, rp.z);
		if (rp.z > 0.2 && rp.y < 1.82 && rp.y > 1.2) {
			vec2 f = rp.xy;
			float side = sign(f.x);
			vec2 e = vec2(abs(f.x) - 0.185, f.y - 1.585);
			// blush, soft, on the apples of the cheeks
			float bl = exp(-pow(abs((abs(f.x) - 0.235) / 0.068), 2.0) - pow(abs((f.y - 1.47) / 0.04), 2.0));
			c = mix(c, blush_col, bl * 0.42);
			// nose tip, a touch rosier
			c = mix(c, blush_col, exp(-pow(abs(f.x / 0.04), 2.0) - pow(abs((f.y - 1.47) / 0.03), 2.0)) * 0.18 * step(0.46, rp.z));
			float gl;
			float gi;
			// lids: a soft wash of shadow, deepest at the outer corner
			float lid_t = clamp(e.x / 0.086, -1.0, 1.0);
			float lid_y = e.y / 1.07 - lid_up(lid_t);
			float shadow = smoothstep(0.028, 0.0, lid_y) * step(0.0, lid_y) * smoothstep(1.15, 0.6, abs(e.x / 0.086 - 0.15)) * (0.55 + 0.45 * smoothstep(-0.5, 0.9, lid_t));
			c = mix(c, mix(c, brows_col * 1.35, 0.55), shadow * 0.55);
			vec4 ey = eye(e / 1.07, gl, gi);
			c = mix(c, ey.rgb, ey.a);
			rough = mix(rough, 0.12, gl * ey.a);
			spec = mix(spec, 0.8, gl * ey.a);
			emit += ey.rgb * gi * 0.12;
			sss *= 1.0 - ey.a;
			float bw = brow(vec2(abs(f.x) - 0.19, f.y - 1.705));
			c = mix(c, brows_col, bw * 0.92);
			// the mouth: a closed, smiling curve, its corners turned up, a soft lower lip under it
			float mx = f.x / 0.058;
			float my = f.y - 1.368;
			float curve = 0.0135 * mx * mx - 0.002;
			float lw = mix(0.0042, 0.0019, smoothstep(0.15, 1.0, abs(mx)));
			// (the demon's lips part a little now and then: mouth_open, from scripts/mouth_rig.gd. Widest in the middle,
			// shut at the corners, the lower lip going most of the way; shut, this is the closed smile as it was)
			float hgt = mouth_open * MOUTH_PART * pow(max(1.0 - mx * mx, 0.0), 0.75);
			float top = curve + 0.3 * hgt;
			float bot = curve - 0.7 * hgt;
			float gd = max(my - top, bot - my);   // (inside the parting below 0; shut, the distance from the line)
			float line = band(gd, lw) * (1.0 - smoothstep(0.98, 1.08, abs(mx)));
			float tick = inside(seg_d(vec2(abs(f.x), f.y), vec2(0.058, 1.3796), vec2(0.066, 1.3855)) - 0.0012);   // the corners' little curl
			float lower = exp(-pow(abs(f.x / 0.036), 2.0) - pow(abs((my - bot + 0.012) / 0.008), 2.0));
			c = mix(c, mix(c, lips_col * 1.08, 0.7), lower * 0.55);
			if (mouth_open > 0.0) {
				// a soft dark rose inside, the edge of her top teeth just showing in the middle
				vec3 deep = lips_col * vec3(0.34, 0.15, 0.2);
				float teeth = smoothstep(top - 0.5 * hgt, top - 0.38 * hgt, my) * (1.0 - smoothstep(0.3, 0.55, abs(mx)));
				deep = mix(deep, vec3(0.95, 0.91, 0.9), teeth * 0.85);
				c = mix(c, deep, inside(gd) * (1.0 - smoothstep(0.95, 1.05, abs(mx))));
			}
			c = mix(c, lips_col * 0.55, max(line, tick));
			emit += vec3(0.0);
		}
		if (abs(rp.x) > 0.4) {
			c = mix(c, blush_col, 0.12);   // the ears, warmer
		}
	} else if (part < 1.5) {
		// the torso: a fitted sleeveless top, scoop neck, piping round the neck and the hem of the shoulders
		float neck = 1.115 - 0.065 * exp(-pow(abs(rp.x / 0.17), 2.0)) * step(0.0, rp.z) + 0.02 * step(rp.z, 0.0);
		float top = inside(rp.y - neck);
		float hips = inside(rp.y - 0.56);
		vec3 knit = top_col * (0.93 + 0.1 * n2);
		float rib = 0.5 + 0.5 * sin(rp.x * 260.0 + rp.z * 260.0);
		knit *= 0.97 + 0.05 * rib;
		vec3 legs = legs_col * (0.95 + 0.08 * n2);
		c = mix(skin_col, knit, top);
		c = mix(c, legs, hips);
		float pipe = band(rp.y - neck + 0.004, 0.006);
		float hem = band(rp.y - 0.56, 0.005);
		c = mix(c, trim_col, max(pipe, hem));
		rough = mix(0.55, 0.82, top);
		spec = mix(0.4, 0.3, top);
		sss = 1.0 - top;
	} else if (part < 2.5) {
		// bare arms; fingers grooved on the hands
		c = skin_col * (0.97 + 0.05 * n1);
		sss = 1.0;
		float hx = abs(rp.x);
		if (hx > 0.8) {
			float gz = abs(fract(rp.z / 0.042 + 0.5) - 0.5) * 0.042;
			float lane = step(abs(rp.z), 0.075) * smoothstep(0.84, 0.88, hx);
			c *= 1.0 - 0.25 * (1.0 - smoothstep(0.002, 0.006, gz)) * lane;
			c = mix(c, blush_col, 0.08);
		}
	} else if (part < 3.5) {
		// leggings, ankle boots
		float boot = inside(rp.y - 0.2 - 0.02 * sin(rp.z * 20.0 + rp.x * 9.0));
		vec3 legs = legs_col * (0.95 + 0.08 * n2);
		vec3 bt = boots_col * (0.9 + 0.15 * n3(rp * 160.0));
		c = mix(legs, bt, boot);
		c = mix(c, soles_col, inside(rp.y - 0.028));
		float cuff = band(rp.y - 0.2 - 0.02 * sin(rp.z * 20.0 + rp.x * 9.0), 0.006);
		c = mix(c, trim_col * 0.8, cuff);
		rough = mix(0.8, 0.45, boot);
		spec = mix(0.3, 0.5, boot);
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	RIM = rim;
	RIM_TINT = 0.6;
	if (sss > 0.0) {
		BACKLIGHT = pow(max(skin_col * vec3(1.0, 0.55, 0.45), vec3(0.0)), vec3(2.2)) * 0.25 * sss;
	}
}
"""
