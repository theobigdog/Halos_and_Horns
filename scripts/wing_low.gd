# Wings under something low (Dec 26): they ride the back, and a back that bends down to go under an opening lifts them, so
# they stood through whatever was overhead. They are laid back about the shoulders instead, just as far as they have to be
# to stay below it (character_rig.gd, after wing_motion.gd has posed them).
extends RefCounted

const MOST := 150.0      # degrees
const STEP := 10.0
const EVERY := 23        # (of the mesh's points only every so many are looked at)
const ROUND := 12        # ...and the outermost kept, this many ways round
const OFTEN := 3         # (worked out every third frame)

var back := 0.0          # how far they are laid back now (degrees)
var _to := 0.0
var _wait := 0
var _wings: Array        # (wing_motion.gd's)
var _edge := []          # per wing: [skeleton or mesh, bone (-1: none), point]


func _init(wings: Array) -> void:
	_wings = wings


# `room`: how high over `floor_y` they may reach (INF: nothing over them).
func update(room: float, floor_y: float, delta: float) -> void:
	if room == INF and back <= 0.0:
		return
	_wait -= 1
	if room == INF:
		_to = 0.0
		_wait = 0
	elif _wait <= 0:
		_wait = OFTEN
		_to = _least(room, floor_y)
	back = lerpf(back, _to, minf(1.0, delta * 12.0))
	if back < 0.1:
		back = 0.0
	var turn := Basis(Vector3.LEFT, deg_to_rad(back))
	for w: Dictionary in _wings:
		var n: Node3D = w["node"]
		n.basis = turn * n.basis


# The least turn with which they fit between the floor and the room, or fit best.
func _least(room: float, floor_y: float) -> float:
	if _edge.is_empty():
		for w: Dictionary in _wings:
			_edge.append(_outline(w))
	# each point's height as the turn goes: a + b cos + c sin
	var hs := PackedVector3Array()
	for i in _wings.size():
		var n: Node3D = _wings[i]["node"]
		if not is_instance_valid(n):
			return 0.0
		var o := n.global_position
		var ax := -(n.get_parent() as Node3D).global_basis.x.normalized()
		for e: Array in _edge[i]:
			var d := _at(e) - o
			var along := ax.y * ax.dot(d)
			hs.append(Vector3(o.y - floor_y + along, d.y - along, ax.cross(d).y))
	var best := 0.0
	var least := INF
	var was := INF
	for k in int(MOST / STEP) + 1:
		var a := deg_to_rad(k * STEP)
		var hi := -INF
		var lo := INF
		for h in hs:
			var y := h.x + h.y * cos(a) + h.z * sin(a)
			hi = maxf(hi, y)
			lo = minf(lo, y)
		var off := maxf(hi - room, 0.0) + maxf(-lo, 0.0) * 0.5
		if off <= 0.0:
			return maxf(k * STEP - (STEP * (1.0 - was / (was + room - hi + 0.001)) if was < INF else 0.0), 0.0)
		if off < least - 0.005:
			least = off
			best = k * STEP
		was = off
	return best


static func _at(e: Array) -> Vector3:
	if e[1] < 0:
		return (e[0] as Node3D).global_transform * (e[2] as Vector3)
	var sk: Skeleton3D = e[0]
	return sk.global_transform * (sk.get_bone_global_pose(e[1]) * (e[2] as Vector3))


# The outermost points of a wing, seen from its side, as it is held now.
static func _outline(w: Dictionary) -> Array:
	var all := []
	var n: Node3D = w["node"]
	var meshes := n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		meshes.append(n)
	for mi: MeshInstance3D in meshes:
		if mi.mesh == null:
			continue
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin != null else null
		var shut: bool = mi in w.get("shut", [])
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if shut and mi.mesh is ArrayMesh:
				# (a demon's are shut when it crouches: a shape on the mesh)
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
	var to_side := (n.get_parent() as Node3D).global_transform.affine_inverse()
	var out := []
	var far := []
	out.resize(ROUND)
	far.resize(ROUND)
	far.fill(-INF)
	for e: Array in all:
		var p := to_side * _at(e)
		for k in ROUND:
			var d := p.y * cos(TAU * k / ROUND) + p.z * sin(TAU * k / ROUND)
			if d > far[k]:
				far[k] = d
				out[k] = e
	return out.filter(func(e) -> bool: return e != null)
