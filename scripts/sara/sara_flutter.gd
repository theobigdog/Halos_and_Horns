# Sara's angel's fairy wings, kept alive (sara_angel.gd `wings()` puts this on the "Wings" node). character_rig.gd
# swings the L / R nodes (fold, spread, beat); this only moves what's inside them:
#   - each wing's two membranes ("Upper", "Lower") flutter about their roots all the time, a little, and faster and
#     wider the faster she goes (from how far the node moved since the last frame, like the rig itself);
#   - once, when it first enters the tree, the roots are pulled in to sit ON her back: a ray from behind at each root,
#     against the body mesh actually worn (hers, or whatever upper she has on), so the membranes never hang in the air
#     behind a slim figure or sink into a broad one.
# No physics, no particles, nothing global; the rig's own swings are left exactly as they are.
extends Node3D

const ROOT_GAP := 0.012          # how far behind the back surface the root bud's centre sits (KayKit units)
const IDLE_HZ := 0.9             # wing beats a second standing about...
const MOVE_HZ := 2.6             # ...and at a run
const IDLE_AMP := 0.07           # radians either way
const MOVE_AMP := 0.15

static var _backs := {}          # body mesh id + side -> the back's depth there (a number, measured once)

var _last := Vector3.INF
var _speed := 0.0
var _ph := 0.0


func _ready() -> void:
	_ph = float(get_instance_id() % 997) * 0.37
	_fit_to_back.call_deferred()


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var p := global_position
	if _last != Vector3.INF:
		var v := Vector2(p.x - _last.x, p.z - _last.z).length() / delta
		_speed = lerpf(_speed, minf(v, 12.0), minf(1.0, delta * 3.0))
	_last = p
	var k := smoothstep(0.3, 6.0, _speed)
	_ph += delta * TAU * lerpf(IDLE_HZ, MOVE_HZ, k)
	var amp := lerpf(IDLE_AMP, MOVE_AMP, k)
	for w in get_children():
		var side := -1.0 if w.name == "L" else 1.0
		var up := w.get_node_or_null("Upper") as Node3D
		var lo := w.get_node_or_null("Lower") as Node3D
		# (the two membranes beat a little out of step, and twist a touch as they go, as a dragonfly's do)
		if up:
			up.rotation = Vector3(0.05 * sin(_ph + 0.6) * (0.5 + k), side * amp * sin(_ph), 0.0)
		if lo:
			lo.rotation = Vector3(-0.05 * sin(_ph - 0.5) * (0.5 + k), side * amp * 0.85 * sin(_ph - 1.2), 0.0)


# Sit the roots on the back actually worn. The wings hang on the chest bone in model space (characters.gd: the
# holder undoes the chest's rest pose), so model space at rest = this node's space.
func _fit_to_back() -> void:
	var holder := get_parent() as Node3D
	var att := holder.get_parent() if holder else null
	var sk := att.get_parent() as Skeleton3D if att else null
	if sk == null or not (att is BoneAttachment3D):
		return
	var chest := sk.find_bone((att as BoneAttachment3D).bone_name)
	if chest < 0:
		return
	# skeleton space -> this node's space, at rest
	var to_here := holder.transform.affine_inverse() * sk.get_bone_global_rest(chest).affine_inverse()
	var to_sk := to_here.affine_inverse()
	var body: MeshInstance3D = null
	for ch in sk.get_children():
		if ch is MeshInstance3D and ch.mesh != null and not ch.has_meta("sara_extra") and (String(ch.name).contains("Body") or String(ch.name).contains("Torso")):
			body = ch
			break
	if body == null:
		return
	for w in get_children():
		var w3 := w as Node3D
		if w3 == null:
			continue
		var side := -1.0 if w3.name == "L" else 1.0
		var key := "%d_%d" % [body.mesh.get_instance_id(), int(side)]
		if not _backs.has(key):
			_backs[key] = _back_depth(body, to_sk, to_here, Vector3(w3.position.x, w3.position.y, 0.0))
		var z: float = _backs[key]
		if is_finite(z):
			w3.position.z = z - ROOT_GAP


# The back's z (this node's space) behind the point `at` (x, y given; z ignored), or INF if nothing is there.
static func _back_depth(body: MeshInstance3D, to_sk: Transform3D, to_here: Transform3D, at: Vector3) -> float:
	var from := to_sk * Vector3(at.x, at.y, -3.0)
	var to := to_sk * Vector3(at.x, at.y, 1.0)
	var best := INF
	var bp := Vector3.ZERO
	for s in body.mesh.get_surface_count():
		var arr := body.mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx = arr[Mesh.ARRAY_INDEX]
		var n: int = (idx as PackedInt32Array).size() if idx != null else vs.size()
		for i in range(0, n, 3):
			var a: Vector3 = body.transform * vs[idx[i] if idx != null else i]
			var b: Vector3 = body.transform * vs[idx[i + 1] if idx != null else i + 1]
			var c: Vector3 = body.transform * vs[idx[i + 2] if idx != null else i + 2]
			var r = Geometry3D.segment_intersects_triangle(from, to, a, b, c)
			if r != null and from.distance_squared_to(r) < best:
				best = from.distance_squared_to(r)
				bp = r
	if best == INF:
		return INF
	return (to_here * bp).z
