# Wings under something low (Dec 26): they ride the back, and a back that bends down to go under an opening lifts them, so
# they stood through whatever was overhead. A little too high, and they lean back about the shoulders. More than that, and
# an angel's come down flat along the bent back in a low V, half folded, the tips behind (Ted, Dec 26: leaned further back,
# "Amari looks like he is carrying his wings at his sides, and that they are not actually attached": the feathers next to
# the body went right through it and hung out under the chest). character_rig.gd calls this after wing_motion.gd has posed
# them; a demon's are shut flat down its back already and only lean.
#   Wings whose "Wings" node says so (meta "hangs", the Moon Priestess's) lean all the way instead and hang behind the
# back, the whole bow of the wing in sight; the feathers that would come through the chest are drawn up as they lean, so
# they end at the back. "hangs": how far below the shoulder those may still reach (m, in the wing's own space).
extends RefCounted

const WingFold = preload("res://scripts/wing_fold.gd")

const LEAN := 25.0       # the most an angel's lean back (degrees), before they lie down
const MOST := 150.0      # ...and a demon's
const STEP := 10.0
# lying down: the shoulder's sweep and lift, the elbow (wing_motion.gd's P_*; the more sweep, the steeper the V)
const LAID := [0.25, -0.4, 0.3]
const WRIST := [1.3, 1.0, 0.7, 0.4]   # ...and the wrist, folded as far as keeps the hand's feathers off the neck
const TIPS := Vector2(5.0, 95.0)   # how far the tips are lifted off the back then (degrees): as little as fits
const WIDE := 0.55       # no wider than this to a side (m, on a body of 1.7: an opening is 1.1 wide): drawn in, the feathers over each other...
const DRAWN := 0.72      # ...but no smaller than this
const HANG_MOST := 106.0  # ...and of wings that hang (any further and their long tips come forward under the arms)
const DRAWN_UP := 40.0   # wings that hang: leaned back so far (degrees), the inner feathers are all the way up
const EVERY := 23        # (of the mesh's points only every so many are looked at)
const ROUND := 12        # ...and the outermost kept, this many ways round
const OFTEN := 3         # (worked out every third frame)

var back := 0.0          # how far they lean back now (degrees)
var laid := 0.0          # how far they lie down now (0..1)
var tips := TIPS.x       # ...and their tips' lift (degrees)
var _to := 0.0
var _laid_to := 0.0
var _tips_to := TIPS.x
var _wait := 0
var _wm                  # wing_motion.gd
var _wings: Array        # (its)
var _edge := []          # per wing: [skeleton or mesh, bone (-1: none), point], the outermost as it stands
var _hangs := 0.0        # (0: they don't)
var _drawn: Array[MeshInstance3D] = []   # ...the meshes whose inner feathers draw up
var _flat := []          # per wing, lying down: {"turn": the wing node's basis, "at": the outermost points about the shoulder}


func _init(wm) -> void:
	_wm = wm
	_wings = wm._wings
	if not _wings.is_empty():
		_hangs = ((_wings[0]["node"] as Node3D).get_parent() as Node).get_meta("hangs", 0.0)


# `room`: how high over `floor_y` they may reach (INF: nothing over them).
func update(room: float, floor_y: float, delta: float) -> void:
	if room == INF and back <= 0.0 and laid <= 0.0:
		return
	_wait -= 1
	if room == INF:
		_to = 0.0
		_laid_to = 0.0
		_wait = 0
	elif _wait <= 0:
		_wait = OFTEN
		if _edge.is_empty():
			_know()
		if _laid_to == 0.0:
			_to = minf(_least(_standing(), room, floor_y, 0.0, MOST), MOST if _hangs == 0.0 else HANG_MOST)
			if _to > LEAN and _hangs == 0.0 and not _wm._demon():
				_laid_to = 1.0
				_to = LEAN
		if _laid_to > 0.0:
			_tips_to = _least(_lying(), room, floor_y, TIPS.x, TIPS.y)
			if laid <= 0.0:
				tips = _tips_to
	var quick := minf(1.0, delta * 12.0)
	back = lerpf(back, _to, quick)
	laid = lerpf(laid, _laid_to, quick)
	tips = lerpf(tips, _tips_to, quick)
	if back < 0.1:
		back = 0.0
	if laid < 0.002:
		laid = 0.0
	var turn := Basis(Vector3.LEFT, deg_to_rad(back))
	for i in _wings.size():
		var n: Node3D = _wings[i]["node"]
		n.basis = turn * n.basis
		if laid > 0.0:
			_lay(i, n)
	for mi in _drawn:
		mi.set_blend_shape_value(0, minf(back / DRAWN_UP, 1.0))


# One wing on its way down onto the back.
func _lay(i: int, n: Node3D) -> void:
	var w: Dictionary = _wings[i]
	var to: Basis = Basis(Vector3.RIGHT, deg_to_rad(tips)) * (_flat[i]["turn"] as Basis)
	var size := n.basis.get_scale().lerp(to.get_scale(), laid)
	n.basis = Basis(n.basis.get_rotation_quaternion().slerp(to.get_rotation_quaternion(), laid)).scaled_local(size)
	_joints(w, _flat[i]["wrist"], laid)


func _joints(w: Dictionary, wrist: float, much: float) -> void:
	var p: PackedFloat32Array = _wm._pose_of(LAID[0], LAID[1], 0.0, LAID[2], wrist, 0.0, _wm._pose[6])
	var on: Array = []
	if w["sk"] != null:
		on = range(1, 6).map(func(b: int) -> Quaternion: return (w["sk"] as Skeleton3D).get_bone_pose_rotation(b))
		_wm._set_joints(w["sk"], w["side"], _wm._joint_quats(w["axes"], p, _wm._shoulder(p), _wm._lags(), false))
		for b in range(1, 6):
			(w["sk"] as Skeleton3D).set_bone_pose_rotation(b, (on[b - 1] as Quaternion).slerp((w["sk"] as Skeleton3D).get_bone_pose_rotation(b), much))
	elif w.has("chain"):
		var ch: Dictionary = w["chain"]
		on = ch["nodes"].map(func(s: Node3D) -> Basis: return s.basis)
		_wm._turn_sections(ch, w["side"], _wm._joint_quats(ch["axes"], p, _wm._shoulder(p), _wm._lags(), false))
		for k in 3:
			(ch["nodes"][k] as Node3D).basis = (on[k] as Basis).slerp((ch["nodes"][k] as Node3D).basis, much)


# The outermost points of the wings, as they stand and lying down.
func _know() -> void:
	var p: PackedFloat32Array = _wm._pose_of(LAID[0], LAID[1], 0.0, 0.0, 0.0)
	var least := 1.0
	for w: Dictionary in _wings:
		if _hangs > 0.0 and w.has("chain"):
			# (only the arm's feathers reach below the shoulder: the elbow turns the forearm's outward)
			for mi: Node in (w["chain"]["nodes"][0] as Node3D).get_children():
				if mi is MeshInstance3D and (mi as MeshInstance3D).mesh is ArrayMesh:
					(mi as MeshInstance3D).mesh = drawn_up((mi as MeshInstance3D).mesh, _hangs)
					_drawn.append(mi)
		var all := _points(w)
		_edge.append(_outermost(w, all))
		if _wm._demon() or _hangs > 0.0:
			_flat.append({})
			continue
		var n: Node3D = w["node"]
		var was := n.basis
		var turns := []
		if w["sk"] != null:
			turns = range(1, 6).map(func(b: int) -> Quaternion: return (w["sk"] as Skeleton3D).get_bone_pose_rotation(b))
		elif w.has("chain"):
			turns = w["chain"]["nodes"].map(func(s: Node3D) -> Basis: return s.basis)
		n.basis = _wm._mirror_basis(_wm._shoulder(p), w["side"]) * (w["basis0"] as Basis)
		var up := (n.get_parent() as Node3D).global_transform.affine_inverse()
		var wrist := 0.0
		for fold: float in WRIST:
			wrist = fold
			_joints(w, wrist, 1.0)
			if not all.any(func(e: Array) -> bool: var v: Vector3 = up * _at(e); return v.x * w["side"] < 0.03 and v.y > n.position.y + 0.12):
				break
		var at := PackedVector3Array()
		var far := 0.0
		for e: Array in _outermost(w, all):
			at.append(up * _at(e) - n.position)
			far = maxf(far, absf((up * _at(e)).x))
		# (its shoulder stays where it is, so what is drawn in is what is out from there)
		var s := (n.get_parent() as Node3D).global_basis.get_scale().x
		var wide: float = WIDE * _wm.rig.global_basis.get_scale().x / s
		least = minf(least, clampf((wide - absf(n.position.x)) / maxf(far - absf(n.position.x), 0.01), DRAWN, 1.0))
		_flat.append({"turn": n.basis, "at": at, "wrist": wrist})
		n.basis = was
		if w["sk"] != null:
			for b in range(1, 6):
				(w["sk"] as Skeleton3D).set_bone_pose_rotation(b, turns[b - 1])
		elif w.has("chain"):
			for k in 3:
				(w["chain"]["nodes"][k] as Node3D).basis = turns[k]
	for f: Dictionary in _flat:   # (both alike)
		if not f.is_empty():
			f["turn"] = (f["turn"] as Basis).scaled(Vector3.ONE * least)
			f["at"] = Transform3D(Basis().scaled(Vector3.ONE * least), Vector3.ZERO) * (f["at"] as PackedVector3Array)


# [the shoulder, the axis they lean back about, the outermost points from the shoulder], each wing, over the world.
func _standing() -> Array:
	var out := []
	for i in _wings.size():
		var n: Node3D = _wings[i]["node"]
		var at := PackedVector3Array()
		for e: Array in _edge[i]:
			at.append(_at(e) - n.global_position)
		out.append([n.global_position, -(n.get_parent() as Node3D).global_basis.x.normalized(), at])
	return out


func _lying() -> Array:
	var out := []
	for i in _wings.size():
		var n: Node3D = _wings[i]["node"]
		var up: Basis = (n.get_parent() as Node3D).global_basis
		var at := PackedVector3Array()
		for p: Vector3 in _flat[i]["at"]:
			at.append(up * p)
		out.append([n.global_position, up.x.normalized(), at])
	return out


# The least turn (degrees, `from` .. `most`) with which they fit between the floor and the room, or fit best.
func _least(wings: Array, room: float, floor_y: float, from: float, most: float) -> float:
	# each point's height as the turn goes: a + b cos + c sin
	var hs := PackedVector3Array()
	for w: Array in wings:
		var ax: Vector3 = w[1]
		for d: Vector3 in w[2]:
			var along := ax.y * ax.dot(d)
			hs.append(Vector3((w[0] as Vector3).y - floor_y + along, d.y - along, ax.cross(d).y))
	var best := from
	var least := INF
	var was := INF
	for k in int((most - from) / STEP) + 1:
		var a := deg_to_rad(from + k * STEP)
		var hi := -INF
		var lo := INF
		for h in hs:
			var y := h.x + h.y * cos(a) + h.z * sin(a)
			hi = maxf(hi, y)
			lo = minf(lo, y)
		var off := maxf(hi - room, 0.0) + maxf(-lo, 0.0) * 0.5
		if off <= 0.0:
			return maxf(from + k * STEP - (STEP * (1.0 - was / (was + room - hi + 0.001)) if was < INF else 0.0), from)
		if off < least - 0.005:
			least = off
			best = from + k * STEP
		was = off
	return best


static func _at(e: Array) -> Vector3:
	if e[1] < 0:
		return (e[0] as Node3D).global_transform * (e[2] as Vector3)
	var sk: Skeleton3D = e[0]
	return sk.global_transform * (sk.get_bone_global_pose(e[1]) * (e[2] as Vector3))


# A wing section's mesh with a second shape: every feather that reaches further than `below` under the wing's shoulder is
# pushed in along its own quill until it doesn't (its width stays, and so does the light on it).
static func drawn_up(mesh: ArrayMesh, below: float) -> ArrayMesh:
	if mesh.has_meta("drawn_up"):
		return mesh.get_meta("drawn_up")
	var out := ArrayMesh.new()
	out.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	out.add_blend_shape("drawn_up")
	for sf in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(sf)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]    # (y: 0 at a feather's root, 1 at its tip)
		var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]       # (g: 1 on the rib under the leading edge)
		var to := v.duplicate()
		var from := 0
		while from < v.size():
			var end := from + 1
			var low := v[from].y
			while end < v.size() and uv[end].y >= uv[end - 1].y:
				low = minf(low, v[end].y)
				end += 1
			if low < -below and col[from].g < 0.5:
				# the quill, row by row: [first point, last, the row's middle]
				var rows := []
				var i := from
				while i < end:
					var k := i
					var mid := Vector3.ZERO
					while k < end and uv[k].y == uv[i].y:
						mid += v[k]
						k += 1
					rows.append([i, k, mid / (k - i)])
					i = k
				var root: Vector3 = rows[0][2]
				var much := clampf((maxf(root.y, 0.0) + below) / maxf(root.y - low, 0.001), 0.0, 1.0)
				for r: Array in rows:
					var up: Vector3 = (root - (r[2] as Vector3)) * (1.0 - much)
					for k in range(r[0], r[1]):
						to[k] = v[k] + up
			from = end
		var shape := []
		shape.resize(Mesh.ARRAY_MAX)
		shape[Mesh.ARRAY_VERTEX] = to
		shape[Mesh.ARRAY_NORMAL] = arr[Mesh.ARRAY_NORMAL]
		if arr[Mesh.ARRAY_TANGENT] != null:
			shape[Mesh.ARRAY_TANGENT] = arr[Mesh.ARRAY_TANGENT]
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(sf), arr, [shape], {}, WingFold.custom_flags(mesh, sf, arr))
		out.surface_set_material(sf, mesh.surface_get_material(sf))
	mesh.set_meta("drawn_up", out)
	return out


# Some of a wing's points: [skeleton or mesh, bone (-1: none), point].
func _points(w: Dictionary) -> Array:
	var all := []
	var n: Node3D = w["node"]
	var meshes := n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		meshes.append(n)
	for mi: MeshInstance3D in meshes:
		if mi.mesh == null:
			continue
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin != null else null
		var shut: bool = mi in w.get("shut", []) or mi in _drawn
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if shut and mi.mesh is ArrayMesh:
				# (a demon's are shut when it crouches, those that hang have their inner feathers up: a shape on the mesh)
				var to: PackedVector3Array = mi.mesh.surface_get_blend_shape_arrays(s)[0][Mesh.ARRAY_VERTEX]
				if (mi.mesh as ArrayMesh).blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED:
					vs = to
				else:
					for i in range(0, vs.size(), EVERY):
						vs[i] += to[i]
			var per := 0
			if sk != null and a[Mesh.ARRAY_BONES] != null:
				per = (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / vs.size()
			for i in range(0, vs.size(), EVERY):
				if per == 0:
					all.append([mi, -1, vs[i]])
					continue
				var most := i * per
				for k in range(i * per, i * per + per):
					if a[Mesh.ARRAY_WEIGHTS][k] > a[Mesh.ARRAY_WEIGHTS][most]:
						most = k
				var bind: int = a[Mesh.ARRAY_BONES][most]
				var b := mi.skin.get_bind_bone(bind)
				if b < 0:
					b = sk.find_bone(mi.skin.get_bind_name(bind))
				all.append([sk, b, mi.skin.get_bind_pose(bind) * vs[i]])
	return all


# The outermost of them as the wing is held now: seen from its side, and the furthest out.
static func _outermost(w: Dictionary, all: Array) -> Array:
	var to_side := ((w["node"] as Node3D).get_parent() as Node3D).global_transform.affine_inverse()
	var ways := []
	for k in ROUND:
		ways.append(Vector3(0.0, cos(TAU * k / ROUND), sin(TAU * k / ROUND)))
	ways.append(Vector3(w["side"], 0.0, 0.0))
	var out := []
	var far := []
	out.resize(ways.size())
	far.resize(ways.size())
	far.fill(-INF)
	for e: Array in all:
		var p := to_side * _at(e)
		for k in ways.size():
			var d := p.dot(ways[k])
			if d > far[k]:
				far[k] = d
				out[k] = e
	return out.filter(func(e) -> bool: return e != null)
