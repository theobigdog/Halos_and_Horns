# The Night-shift Guardian's coffee cup, the hand round it and the arm that holds it (night_guardian.gd; Dec 22).
#   - the cup: a red paper cup with a ribbed sleeve and a white lid with a sip hole, no words or mark on it, standing
#     along the thumb's way in his LEFT fist (the right hand throws), skinned to hand.l, so it never drifts;
#   - fist(): his palm on its side, four fingers each wrapped round it at its own width there, the thumb round the front
#     (lantern_guide_staff.gd's hand, built for the Lantern Guide's staff);
#   - CupHold: that file's ArmHold (his elbow bent, the cup before his chest, riding the chest in every gait), which here
#     never lets go (throws, cheers and hits too: he would not spill it), and then sets the cup LEVEL: after the crouch and
#     everything else that leans him, the forearm and the wrist take up whatever tilt is left;
#   - steam: two soft wisps from the sip hole, turned to face the camera, drifting slowly (no particles).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const ST = preload("res://scripts/tall/lantern_guide_staff.gd")

const GRIP_X := 1.05
const R_FOOT := 0.0435
const R_RIM := 0.058
const Z_FOOT := -0.092         # (from the middle of the hand, along the thumb's way: down, in the hold)
const Z_RIM := 0.1
const LID_H := 0.024

const HOLD_WRIST := Vector3(0.315, 1.475, 0.262)
const HOLD_FINGERS := Vector3(-0.5, 0.0, 0.87)
const HOLD_PALM := Vector3(-0.87, 0.0, -0.5)
const HOLD_POLE := Vector3(0.55, -0.7, -0.75)

static var _cache := {}


class CupHold extends ST.ArmHold:
	const MOST := 1.05             # the most it levels by (radians)
	const FORE := 0.35             # the forearm's share of it (the wrist takes the rest)
	var _last := false
	var _ids := []

	func _holding() -> bool:
		return true

	func _process_modification_with_delta(delta: float) -> void:
		if not _last:
			# (after the crouch, which the rig adds once the body is built)
			_last = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		super._process_modification_with_delta(delta)
		var sk := get_skeleton()
		if sk == null:
			return
		if _ids.is_empty():
			_ids = [sk.find_bone("lowerarm.l"), sk.find_bone("wrist.l"), sk.find_bone("hand.l")]
		if _ids.has(-1):
			return
		_level(sk, _ids[0], FORE)
		_level(sk, _ids[1], 1.0)

	# Turns `bone` so the cup's axis comes `share` of the way to upright (the skeleton's own up: he stands on level ground).
	func _level(sk: Skeleton3D, bone: int, share: float) -> void:
		var hand := sk.get_bone_global_pose(_ids[2]).basis.orthonormalized()
		var axis := (hand * (sk.get_bone_global_rest(_ids[2]).basis.orthonormalized().inverse() * Vector3.BACK)).normalized()
		var up := (sk.global_transform.basis.orthonormalized().inverse() * Vector3.UP).normalized() if sk.is_inside_tree() else Vector3.UP
		var turn := axis.cross(up)
		if turn.length_squared() < 1e-10:
			return
		var q := Quaternion(turn.normalized(), minf(axis.angle_to(up), MOST) * share)
		var par := sk.get_bone_parent(bone)
		var pb := sk.get_bone_global_pose(par).basis.orthonormalized() if par >= 0 else Basis()
		var gb := sk.get_bone_global_pose(bone).basis.orthonormalized()
		sk.set_bone_pose_rotation(bone, (pb.inverse() * Basis(q) * gb).get_rotation_quaternion())


static func hold() -> SkeletonModifier3D:
	var h := CupHold.new()
	h.name = "CupHold"
	h.side = 1.0
	h.wrist = HOLD_WRIST
	h.fingers = HOLD_FINGERS
	h.palm = HOLD_PALM
	h.pole = HOLD_POLE
	return h


# The cup's radius at z (from the middle of the hand).
static func cup_r(z: float) -> float:
	return lerpf(R_FOOT, R_RIM, clampf((z - Z_FOOT) / (Z_RIM - Z_FOOT), 0.0, 1.0))


# The cup's middle line at rest: beside the palm (under it, palm down).
static func axis_c() -> Vector3:
	return Vector3(GRIP_X, ST.palm_bottom(GRIP_X) - cup_r(0.0) - 0.0036, ST.hand_z0())


static func fist(b) -> void:
	b.group()
	ST.palm(b, 1.0, 0.0, 0.003)
	var c := axis_c()
	var ax := Vector3(0, 0, 1)
	for f in 4:
		var root := ST.finger_root(1.0, f)
		var L: float = ST.FINGER_LEN[f]
		var r: float = ST.FINGER_R[f]
		var pts := ST.wrapped(root, [L * ST.PHALANX[0], L * ST.PHALANX[1], L * ST.PHALANX[2]], c, ax,
				cup_r(root.z - c.z) + 0.0034 + r + 0.001, -1.0, Vector3(0, 0, lerpf(0.003, -0.003, f / 3.0)))
		b.group()
		ST.digit(b, pts, r, ax)
	var tr := ST.thumb_root(1.0)
	var rt := ST.THUMB_R
	var tz := c.z + 0.05
	var pts := ST.wrapped(tr, ST.THUMB_LEN, c, ax, cup_r(0.05) + 0.0034 + rt + 0.001, 1.0)
	for i in pts.size():
		var p: Vector3 = pts[i]
		p.z = lerpf(tr.z, tz, smoothstep(0.0, 0.6, float(i) / (pts.size() - 1)))
		pts[i] = p
	b.group()
	ST.digit(b, pts, rt, ax)


# prof: [[radius, z, part, shade]...] round the cup's axis; a new smoothing group wherever `part` changes.
static func _turned(b, c: Vector3, prof: Array, segs := 28) -> void:
	for k in prof.size() - 1:
		var p0: Array = prof[k]
		var p1: Array = prof[k + 1]
		b.group()
		b.paint(Color(p0[3], 1, 1, 1), p0[2])
		var rows := []
		var uvs := []
		for q: Array in [p0, p1]:
			var row := []
			var u := []
			for j in segs + 1:
				var a := TAU * j / segs
				row.append(c + Vector3(cos(a) * float(q[0]), sin(a) * float(q[0]), float(q[1])))
				u.append(Vector2(float(j) / segs, (float(q[1]) - Z_FOOT) / (Z_RIM - Z_FOOT)))
			rows.append(row)
			uvs.append(u)
		var dr := float(p1[0]) - float(p0[0])
		var dz := float(p1[1]) - float(p0[1])
		b.grid(rows, func(p: Vector3) -> Vector3:
			var h := Vector3(p.x - c.x, p.y - c.y, 0.0).normalized()
			return h * dz + Vector3(0, 0, -dr), false, uvs)


static func mesh(part_red: float, part_lid: float) -> ArrayMesh:
	if _cache.has("cup"):
		return _cache["cup"]
	var b := K.Bag.new()
	b.use(["hand.l"])
	var c := axis_c()
	var z0 := -0.05
	var z1 := 0.052
	# (each profile runs so that its outside faces out: up the side, or inward over a top)
	_turned(b, c, [[0.0, Z_FOOT + 0.004, part_red, 0.5], [R_FOOT - 0.004, Z_FOOT + 0.004, part_red, 0.5], [R_FOOT - 0.003, Z_FOOT, part_red, 0.8],
			[R_FOOT, Z_FOOT + 0.001, part_red, 1.0], [cup_r(z0), z0, part_red, 1.0]])
	# the ribbed sleeve round its middle (COLOR.r 0.7: darker, ribbed)
	_turned(b, c, [[cup_r(z0), z0, part_red, 0.7], [cup_r(z0) + 0.0028, z0 + 0.0006, part_red, 0.7], [cup_r(z1) + 0.0028, z1, part_red, 0.7],
			[cup_r(z1), z1 + 0.0006, part_red, 0.7]])
	_turned(b, c, [[cup_r(z1), z1, part_red, 1.0], [R_RIM, Z_RIM, part_red, 1.0]])
	var r := R_RIM
	_turned(b, c, [[r, Z_RIM - 0.006, part_lid, 1.0], [r + 0.0042, Z_RIM - 0.004, part_lid, 1.0], [r + 0.005, Z_RIM + 0.001, part_lid, 1.0],
			[r + 0.0034, Z_RIM + 0.006, part_lid, 1.0], [r - 0.002, Z_RIM + 0.0075, part_lid, 1.0], [r - 0.0055, Z_RIM + LID_H - 0.004, part_lid, 1.0],
			[r - 0.0085, Z_RIM + LID_H, part_lid, 1.0], [r - 0.0125, Z_RIM + LID_H - 0.0008, part_lid, 1.0],
			[r - 0.0155, Z_RIM + LID_H - 0.0055, part_lid, 1.0], [0.0, Z_RIM + LID_H - 0.0055, part_lid, 1.0]])
	# the sip hole: a small dark slot near the rim, on his side of the lid
	var h := sip()
	b.group()
	b.paint(Color(0.0, 1, 1, 1), part_lid)
	b.blob(h, 5, 10, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.0052, d.y * 0.0085, d.z * 0.0012))
	_cache["cup"] = b.commit()
	return _cache["cup"]


static func sip() -> Vector3:
	return axis_c() + Vector3(-0.034, 0.0, Z_RIM + LID_H - 0.0052)


# The steam: strips of points on a line up from the sip hole; the shader opens each strip sideways, facing the camera.
# UV (across -1..1, up 0..1), COLOR.r its phase. NORMAL carries the cup's up.
static func steam_mesh() -> ArrayMesh:
	if _cache.has("steam"):
		return _cache["steam"]
	var b := K.Bag.new()
	b.use(["hand.l"])
	var h := sip()
	for s in 2:
		b.group()
		b.paint(Color(0.37 * s + 0.1, 1, 1, 1), 0.0)
		var ids := []
		for i in 13:
			var t := float(i) / 12.0
			var p := h + Vector3(0.006 * s, 0.01 * (s - 0.5), 0.004 + (0.15 - 0.03 * s) * t)
			ids.append([b.add(p, Vector2(-1.0, t)), b.add(p, Vector2(1.0, t))])
		for i in 12:
			b.idx.append_array([ids[i][0], ids[i][1], ids[i + 1][1], ids[i][0], ids[i + 1][1], ids[i + 1][0]])
	var m: ArrayMesh = b.commit()
	var arr := m.surface_get_arrays(0)
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in n.size():
		n[i] = Vector3.BACK
	arr[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_cache["steam"] = out
	return out


static func steam_material() -> ShaderMaterial:
	return K.material("night_guardian_steam", STEAM, {})


const STEAM := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
varying float ph;
void vertex() {
	ph = COLOR.r;
	float t = UV.y;
	vec3 up = normalize(NORMAL);
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 sd = cross(up, cam - VERTEX);
	sd = dot(sd, sd) > 1e-12 ? normalize(sd) : vec3(1.0, 0.0, 0.0);
	// a slow curl, wider as it rises
	float sway = (0.013 * sin(t * 5.0 - TIME * 0.9 + ph * 20.0) + 0.007 * sin(t * 9.0 - TIME * 1.3 + ph * 41.0)) * t;
	VERTEX += sd * (UV.x * mix(0.007, 0.024, t) + sway);
}
uint hu(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h2(ivec2 c) { return float(hu(uint(c.x + 4096) * 73856093u ^ uint(c.y + 4096) * 19349663u) & 65535u) / 65535.0; }
float n2(vec2 p) {
	ivec2 i = ivec2(floor(p)); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + ivec2(1, 0)), f.x), mix(h2(i + ivec2(0, 1)), h2(i + ivec2(1, 1)), f.x), f.y);
}
void fragment() {
	float t = UV.y;
	float tm = mod(TIME, 2000.0);
	float n = n2(vec2(UV.x * 1.1 + ph * 9.0, t * 3.6 - tm * 0.55 + ph * 30.0));
	float body = smoothstep(1.0, 0.15, abs(UV.x)) * smoothstep(0.0, 0.1, t) * smoothstep(1.0, 0.35, t);
	ALBEDO = vec3(0.82, 0.84, 0.88);
	ALPHA = clamp(body * smoothstep(0.2, 0.85, n) * 0.5, 0.0, 0.42);
}
"""
