# The tall Skeleton Rogue demon (round 4, Dec 6-7 night: Ted asked for the original skins rebuilt on the tall body). The
# KayKit Skeleton_Rogue (scripts/skin_details/skeleton_rogue.gd's extras: the hellish, slightly hopeless assassin) on the
# shared skeleton figure (tall_skeleton.gd, SKF), as a sneaky-goofy pirate of a rogue: still him at a glance (the
# crimson hood with its ember-stitched trim and the horned-eye brand on the brow, the throwing knife stuck in the back of
# his own hood, leather straps over bare bones, knives everywhere, the skull buckle), with the whimsy pushed (Ted:
# "whimsy is just as important as beauty"):
#   - the hood: a roomy crimson cowl over the skull, its face opening cut to a point between the eyes, a rolled trim of
#     dark leather sewn round it in ember thread, the brand glowing on the brow, a long floppy tail (a liripipe) with a
#     little gold bell on its tip (a rogue who jingles), and the knife still stuck in the back, the cloth charred round it;
#   - bare (TallSkeletonRogueBare): a crimson pirate bandana with bone-white dots, knotted at the back with two tails,
#     the brand on its front, and the same knife stuck in, pinning it to his skull;
#   - one gold tooth;
#   - a tattered smoke-grey scarf with crimson stripes wound round his neck, knotted at his right with two ragged tails;
#   - crossed bandoliers over his bare ribs, an iron boss with an ember where they cross, and a row of little throwing
#     knives held across the left one, hilts in for a cross-body draw;
#   - studded leather bracers with an ember seam, spiked leather cuffs above his ankles;
#   - a slung belt with a gold skull buckle over a crimson sash, the sash knotted at his left hip, its tails hanging;
#     a coin pouch at the front, open, one coin peeping out and another about to drop; a dagger strapped to his right
#     thigh bone.
# What sways is bone-driven (Sway, a SkeletonModifier3D, as tall_rogue.gd's): the hood's tail (or the bandana's), the
# scarf's two tails, the sash's tails and the coin pouch each hang from a helper bone of their own; each is a damped
# spring pushed by gravity and his motion, and may only swing out from him, never in (the sash also keeps outside his
# thigh as it swings out). Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose),
# skinned by K's Bag; everything is placed off SKF's own bones (its skull mesh, cage(), its landmarks), so it follows
# the figure as it changes.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const SKF = preload("res://scripts/tall/tall_skeleton.gd")
const M = preload("res://scripts/tall/tall_skeleton_minion.gd")   # the skull, its teeth and the bone colouring
const NAME := "TallSkeletonRogue"
const LABEL := "Skeleton Rogue"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""

# A little spindly: a rogue is all elbows.
const OPTS := {"bulk": 0.94}

# Colours as seen (the shader turns them linear). The KayKit rogue's raspberry-crimson cloth, dark leathers, rusty iron,
# ember glow.
const PALETTE := {
	"hood": "#8e1c34", "bandana": "#9a1d2c", "sash": "#8a1a2e",
	"trim": "#2e1a14", "leather": "#6e4026", "leather_dark": "#3f2416", "leather_light": "#9a6440", "pouch": "#7d5032",
	"scarf": "#57525c", "ember": "#ff5a16",
}

# Part ids (CUSTOM0.w), painted by SHADER
const P_CLOTH := 0.0     # the hood, the bandana: wool (COLOR.rgb its colour, COLOR.a its shade), lining inside
const P_TRIM := 1.0      # the hood's rolled trim: dark leather, ember stitches
const P_LEATHER := 2.0   # COLOR.rgb its colour; UV2.y 1 = a strap (stitched along its edges, UV2.x metres along)
const P_IRON := 3.0
const P_STEEL := 4.0
const P_GOLD := 5.0
const P_EMBER := 6.0     # COLOR.rgb its glow
const P_SCARF := 7.0     # smoke-grey wool with crimson stripes (UV2.x metres along)
const P_SASH := 8.0      # crimson wool; UV2.y 1 = a tail (gold edge stripes, UV.x across)

const LIFT := 0.009      # a strap's middle off the ribcage's outside (SKF.cage is already ~1 cm out from the ribs)

# The hood's face opening and its hem round the back of the neck: aim points (model space; only their direction from
# the head's middle counts, and how far out unless the skull is further), his left half, from the point between his
# eyes round to the back of his neck. The opening frames the whole face: the point comes down to the sockets' tops, the
# sides run down outside the cheekbones to behind the jaw's hinge, so the jaw drops freely inside it.
const HOOD_RIM := [Vector3(0.0, 2.215, 0.178), Vector3(0.03, 2.236, 0.172), Vector3(0.075, 2.27, 0.158),
		Vector3(0.118, 2.262, 0.135), Vector3(0.152, 2.2, 0.108), Vector3(0.163, 2.11, 0.082), Vector3(0.158, 2.035, 0.05),
		Vector3(0.148, 1.99, -0.005), Vector3(0.128, 1.962, -0.075), Vector3(0.074, 1.948, -0.135), Vector3(0.0, 1.944, -0.155)]
# The bandana's edge: across the brow just over the sockets, down behind the temples, low round the back of the skull.
const BANDANA_RIM := [Vector3(0.0, 2.302, 0.17), Vector3(0.06, 2.296, 0.163), Vector3(0.112, 2.272, 0.125),
		Vector3(0.148, 2.22, 0.045), Vector3(0.156, 2.17, -0.045), Vector3(0.125, 2.12, -0.14), Vector3(0.063, 2.098, -0.182),
		Vector3(0.0, 2.093, -0.192)]

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	add_as(sk, slot, role, skin_hex, false)


# (the bare variant's script calls this with bare = true)
static func add_as(sk: Skeleton3D, slot: String, role: String, skin_hex: String, bare: bool) -> void:
	var sway := Sway.ensure_bones(sk)   # (before SKF's first K.put makes the skin)
	var remap := func(m: ArrayMesh) -> ArrayMesh: return Sway.remapped(m, sk, sway)
	# the Minion's skull, jaw and teeth, and its old-bone colouring on every bone (Ted, Dec 11: all the skulls alike)
	if slot == "head":
		M.add_head(sk, role, skin_hex, OPTS)
	else:
		(SKF.add(sk, slot, role, skin_hex, OPTS)["mesh"] as MeshInstance3D).material_override = M.bone_material(skin_hex, OPTS)
	var cloth := material(true, bare)
	var gear := material(false, bare)
	match slot:
		"head":
			K.put(sk, "SkRogue_Bandana" if bare else "SkRogue_Hood", remap.call(_head_cloth(bare)), cloth)
			K.put(sk, "SkRogue_HeadGear", remap.call(_head_gear(bare)), gear)
			if sway and sk.get_node_or_null("SkRogueSway") == null:
				var s := Sway.new()
				s.name = "SkRogueSway"
				s.tail_pivot = _spots(bare)["tail_pivot"]
				sk.add_child(s)
		"upper":
			K.put(sk, "SkRogue_Scarf", remap.call(_scarf_mesh()), cloth)
			K.put(sk, "SkRogue_Straps", _straps_mesh(), gear)
		"lower":
			K.put(sk, "SkRogue_Sash", remap.call(_sash_mesh()), cloth)
			K.put(sk, "SkRogue_Belt", remap.call(_belt_mesh()), gear)


static func hull() -> PackedVector3Array:
	return hull_as(false)


# The head's points in head-bone space for the team's horns and halos: the hood's crown (horns come up through the
# cloth), or the skull with the bandana over it.
static func hull_as(bare: bool) -> PackedVector3Array:
	var key := "hull%d" % int(bare)
	if _cache.has(key):
		return _cache[key]
	var out := PackedVector3Array()
	if bare:
		out.append_array(M.hull(OPTS))
	var to_bone := K.space("head")
	var rows: Array = _cap(bare)["rows"]
	for i in rows.size():
		if float(i) / (rows.size() - 1) > 0.8:
			break
		for p: Vector3 in rows[i]:
			out.append(to_bone * p)
	_cache[key] = out
	return out


# He wears his team's horns (no crown of his own).
static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return load("res://scripts/characters.gd")._crown("horns", ROLE, false, hull_pts)


# SKF's skeletal bat wings, the demons' crimson membrane between bone struts.
static func wings(skin := "") -> Node3D:
	var n := SKF.wings(skin, OPTS)
	var bm: ShaderMaterial = M.bone_material(SKF.skin_hex(skin), OPTS)   # (the Minion's old bone, as the rest of him)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).set_surface_override_material(0, bm)
	return n


# ================================================================ what sways: bones of its own

# Each swaying piece hangs from a helper bone added to the skeleton (a child of the head, chest or hips, at rest exactly
# on it, so without Sway the piece just follows that bone). Every frame, after the animation and the crouch, Sway turns
# each about its pivot: a damped spring pushed by gravity (a share of it: cloth sewn on, a pouch tied on) and by his
# motion (it trails as he sets off, swings on as he stops), stirring a little of its own while he stands about. Each may
# only swing out from him (its range), never in; the sash's tails also keep outside his left thigh as it swings out.
class Sway extends SkeletonModifier3D:
	# [bone, parent, the stand-in bone the meshes are written with, pivot (model space at rest; the tail's is set per
	#  variant), pitch range, roll range, stiffness, damping, share of gravity, shove (radians per m/s2), stir, the thigh
	#  it keeps outside of ("" none)]
	# pitch: about his left-right axis (+ swings what hangs below the pivot back); roll: about his front-back axis (+
	# swings it toward his left).
	const BONES := [
		["skr.tail", "head", "handIK.l", Vector3.ZERO, Vector2(-0.12, 0.65), Vector2(-0.5, 0.5), 34.0, 2.4, 0.7, 0.035, 0.06, ""],
		["skr.scarf_a", "chest", "handIK.r", Vector3(-0.066, 1.872, 0.088), Vector2(-0.75, 0.0), Vector2(-0.35, 0.35), 32.0, 2.4, 0.75, 0.032, 0.05, ""],
		["skr.scarf_b", "chest", "elbowIK.l", Vector3(-0.066, 1.872, 0.088), Vector2(-0.6, 0.0), Vector2(-0.3, 0.3), 46.0, 3.0, 0.65, 0.026, 0.045, ""],
		["skr.sash", "hips", "elbowIK.r", Vector3(0.226, 1.222, 0.052), Vector2(-0.5, 0.5), Vector2(-0.06, 0.6), 40.0, 2.8, 0.6, 0.026, 0.04, "upperleg.l"],
		["skr.pouch", "hips", "kneeIK.l", Vector3(-0.085, 1.198, 0.15), Vector2(-0.4, 0.2), Vector2(-0.3, 0.3), 60.0, 3.2, 0.75, 0.022, 0.025, ""],
	]

	var tail_pivot := Vector3(0.0, 2.33, -0.18)
	var _b := []                   # [bone index, parent index, pivot in the parent's rest frame, thigh index]
	var _th := []                  # spring angles (pitch, roll)
	var _om := []
	var _last := []                # each pivot's last place (world) and velocity
	var _vel := []
	var _acc := []
	var _t := 0.0
	var _ph := 0.0
	var _known := false
	var _ordered := false

	# Adds the helper bones (once; false if the skin was made already without them: the pieces then follow their
	# parent bones).
	static func ensure_bones(sk: Skeleton3D) -> bool:
		if sk.find_bone(BONES[0][0]) >= 0:
			return true
		if sk.has_meta("tall_skin"):
			return false
		for e in BONES:
			if sk.find_bone(e[1]) < 0:
				return false
		for e in BONES:
			var i := sk.add_bone(e[0])
			sk.set_bone_parent(i, sk.find_bone(e[1]))
			sk.set_bone_rest(i, Transform3D.IDENTITY)
			sk.reset_bone_pose(i)
		return true

	# A mesh with its stand-in bones swapped for the helper bones (or for their parents).
	static func remapped(mesh: ArrayMesh, sk: Skeleton3D, have: bool) -> ArrayMesh:
		var key := "sway" if have else "plain"
		if mesh.has_meta(key):
			return mesh.get_meta(key)
		var swap := {}
		for e in BONES:
			swap[K.bone_index(e[2])] = sk.find_bone(e[0]) if have else K.bone_index(e[1])
		var arr := mesh.surface_get_arrays(0)
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		for i in bones.size():
			if swap.has(bones[i]):
				bones[i] = swap[bones[i]]
		arr[Mesh.ARRAY_BONES] = bones
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		mesh.set_meta(key, out)
		return out

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if not _ordered:
			# (after the crouch and anything else that bends him: the rig adds those after the body is built)
			_ordered = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _b.is_empty():
			for e in BONES:
				var bi := sk.find_bone(e[0])
				var pi := sk.find_bone(e[1])
				if bi < 0 or pi < 0:
					return
				var piv: Vector3 = tail_pivot if e[0] == "skr.tail" else e[3]
				_b.append([bi, pi, sk.get_bone_global_rest(pi).affine_inverse() * piv, sk.find_bone(e[11]) if e[11] != "" else -1])
				_th.append(Vector2.ZERO)
				_om.append(Vector2.ZERO)
				_last.append(Vector3.ZERO)
				_vel.append(Vector3.ZERO)
				_acc.append(Vector3.ZERO)
			_ph = float(get_instance_id() % 1000) * 0.37
		var dt := clampf(delta, 0.0, 1.0 / 20.0)
		_t += dt
		var g := sk.global_transform
		var gb := g.basis.orthonormalized()
		var down := gb.inverse() * Vector3.DOWN
		for i in BONES.size():
			var e: Array = BONES[i]
			var bi: int = _b[i][0]
			var pi: int = _b[i][1]
			var piv: Vector3 = _b[i][2]
			var pose := sk.get_bone_global_pose(pi)
			var turn := (pose.basis * sk.get_bone_global_rest(pi).basis.inverse()).orthonormalized()
			# gravity, in the parent's own frame (as it was at rest)
			var gl := turn.inverse() * down
			var grav := Vector2(atan2(-gl.z, -gl.y), atan2(gl.x, -gl.y)) * float(e[8])
			# his motion: the pivot's acceleration, in the same frame (smoothed: other players move in steps)
			var at := g * (pose * piv)
			var push := Vector2.ZERO
			if _known and dt > 0.0:
				var v: Vector3 = (at - (_last[i] as Vector3)) / dt
				var nv: Vector3 = (_vel[i] as Vector3).lerp(v, 1.0 - exp(-dt * 10.0))
				_acc[i] = (_acc[i] as Vector3).lerp((nv - (_vel[i] as Vector3)) / dt, 1.0 - exp(-dt * 8.0))
				_vel[i] = nv
				var al: Vector3 = turn.inverse() * (gb.inverse() * (_acc[i] as Vector3))
				if al.is_finite() and al.length() < 80.0:
					push = Vector2(al.z, -al.x) * float(e[9])
			_last[i] = at
			var stir := Vector2(sin(_t * 1.3 + _ph + i * 1.9) + 0.4 * sin(_t * 2.7 + i), sin(_t * 0.9 + _ph * 1.3 + i * 2.3)) * float(e[10])
			var lo := Vector2((e[4] as Vector2).x, (e[5] as Vector2).x)
			var hi := Vector2((e[4] as Vector2).y, (e[5] as Vector2).y)
			var leg: int = _b[i][3]
			if leg >= 0:
				# the thigh's swing out to the side, in the parent's frame: the tails never come in through it
				var knee := sk.get_bone_global_pose(sk.get_bone_children(leg)[0]).origin if sk.get_bone_children(leg).size() > 0 else pose.origin
				var d := (turn.inverse() * (knee - sk.get_bone_global_pose(leg).origin)).normalized()
				var out := asin(clampf(d.x, -1.0, 1.0))
				lo.y = clampf(out * 1.1 - 0.02, lo.y, hi.y)
			var aim := (grav + push + stir).clamp(lo, hi)
			var th: Vector2 = _th[i]
			var om: Vector2 = _om[i]
			om += (float(e[6]) * (aim - th) - float(e[7]) * om) * dt
			th += om * dt
			th = th.clamp(lo, hi)
			if th.x == lo.x or th.x == hi.x:
				om.x *= -0.3
			if th.y == lo.y or th.y == hi.y:
				om.y *= -0.3
			_th[i] = th
			_om[i] = om
			var b := Basis(Vector3.BACK, th.y) * Basis(Vector3.RIGHT, th.x)
			sk.set_bone_pose_position(bi, piv - b * piv)
			sk.set_bone_pose_rotation(bi, b.get_rotation_quaternion())
		_known = true


static func _standin(bone: String) -> String:
	for e in Sway.BONES:
		if e[0] == bone:
			return e[2]
	return "chest"


static func _pivot(bone: String) -> Vector3:
	for e in Sway.BONES:
		if e[0] == bone:
			return e[3]
	return Vector3.ZERO


# ================================================================ small tools

static func _col(name: String, shade := 1.0) -> Color:
	var c := Color(PALETTE[name])
	c.a = shade
	return c


# A direction from polar angles: theta down from straight up, phi round from his front toward his left.
static func _dir(theta: float, phi: float) -> Vector3:
	return Vector3(sin(theta) * sin(phi), cos(theta), sin(theta) * cos(phi))


# The skull and its jaw (at rest) as triangles: what the hood and the bandana must clear.
static func _skull_tm() -> TriangleMesh:
	if _cache.has("skull_tm"):
		return _cache["skull_tm"]
	var faces := PackedVector3Array()
	for m: ArrayMesh in [M.skull_mesh(OPTS), M.jaw_mesh(OPTS)]:
		var arr := m.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for i in idx:
			faces.append(v[i])
	var tm := TriangleMesh.new()
	tm.create_from_faces(faces)
	_cache["skull_tm"] = tm
	return tm


# The head's middle (the cranium's box, a little above half way up), what the hood is drawn round.
static func _head_c() -> Vector3:
	if _cache.has("head_c"):
		return _cache["head_c"]
	var v: PackedVector3Array = M.skull_mesh(OPTS).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var box := AABB(v[0], Vector3.ZERO)
	for p in v:
		box = box.expand(p)
	var c := Vector3(0.0, box.position.y + box.size.y * 0.55, box.get_center().z)
	_cache["head_c"] = c
	return c


# How far from c the surface is along d (-1: it misses).
static func _reach(tm: TriangleMesh, c: Vector3, d: Vector3) -> float:
	var r := tm.intersect_ray(c + d * 0.8, -d)
	if r.is_empty():
		return -1.0
	return ((r["position"] as Vector3) - c).dot(d)


# A ray at a surface: [point, outward normal], or [] if it misses.
static func _hit(tm: TriangleMesh, from: Vector3, dir: Vector3) -> Array:
	var r := tm.intersect_ray(from, dir.normalized())
	if r.is_empty():
		return []
	var n: Vector3 = (r["normal"] as Vector3).normalized()
	if n.dot(dir) > 0.0:
		n = -n
	return [r["position"], n]


# A lathe round `axis` through c: prof = [radius, height] points traced bottom middle, out, up the outside, in to the top
# middle (so the outside is on the right going along). `hard`: every stretch its own facet (a coin's rim).
static func _lathe(b, c: Vector3, axis: Vector3, prof: Array, sides: int, hard := false) -> void:
	var ax := axis.normalized()
	var e1 := ax.cross(Vector3.FORWARD if absf(ax.z) < 0.9 else Vector3.RIGHT).normalized()
	var e2 := ax.cross(e1)
	b.group()
	var start: int = b.v.size()
	for i in prof.size() - 1:
		if hard or i == 0:
			if hard:
				b.group()
			for k in 2:
				var pr: Vector2 = prof[i + k]
				for j in sides:
					var a := TAU * j / sides
					b.add(c + (e1 * cos(a) + e2 * sin(a)) * pr.x + ax * pr.y, Vector2(float(j) / sides, float(i + k) / (prof.size() - 1)))
		else:
			var pr: Vector2 = prof[i + 1]
			for j in sides:
				var a := TAU * j / sides
				b.add(c + (e1 * cos(a) + e2 * sin(a)) * pr.x + ax * pr.y, Vector2(float(j) / sides, float(i + 1) / (prof.size() - 1)))
		var r0: int = (start + i * 2 * sides) if hard else (start + i * sides)
		var r1: int = r0 + sides
		var t: Vector2 = (prof[i + 1] as Vector2) - (prof[i] as Vector2)
		var n2 := Vector2(t.y, -t.x)
		for j in sides:
			var j2 := (j + 1) % sides
			var a := TAU * (j + 0.5) / sides
			var o := (e1 * cos(a) + e2 * sin(a)) * n2.x + ax * n2.y
			b.tri(r0 + j, r0 + j2, r1 + j2, o)
			b.tri(r0 + j, r1 + j2, r1 + j, o)


# A flat strip of cloth hanging along `spine` (points from its root), its face toward nrm (per point), `w(t)` half
# wide; its end torn into ragged tongues (seeded). UV = (across 0..1, along 0..1), UV2 = (metres along, flag).
static func _strip(b, spine: Array, nrms: Array, w: Callable, seed: float, flag := 1.0, cols := 6) -> void:
	var n := spine.size()
	var path := []
	var dist := [0.0]
	for i in n:
		path.append(spine[i])
		if i > 0:
			dist.append(float(dist[-1]) + (spine[i] as Vector3).distance_to(spine[i - 1]))
	# each column's own length: the hem in tongues and notches
	var lens := []
	for k in cols + 1:
		var u := float(k) / cols
		var tongue := 0.5 + 0.5 * cos(u * TAU * 1.5 + seed)
		lens.append(1.0 - 0.16 * (1.0 - tongue) - 0.06 * K.hash1(seed + k * 3.1))
	var rows := []
	var uvs := []
	var u2s := []
	for i in n:
		var t := float(i) / (n - 1)
		var row := []
		var urow := []
		var u2row := []
		for k in cols + 1:
			var u := float(k) / cols
			var tt: float = t * float(lens[k])
			var f := tt * (n - 1)
			var i0 := mini(int(f), n - 2)
			var fr := f - i0
			var p: Vector3 = (path[i0] as Vector3).lerp(path[i0 + 1], fr)
			var tg: Vector3 = ((path[i0 + 1] as Vector3) - (path[i0] as Vector3)).normalized()
			var nn: Vector3 = (nrms[i0] as Vector3).lerp(nrms[i0 + 1], fr).normalized()
			var sd := tg.cross(nn).normalized()
			var hw: float = w.call(tt)
			# a soft ripple across it, and a little twist down its length
			var off := (u - 0.5) * 2.0 * hw
			var bulge := 0.004 * sin(u * PI * 2.0 + tt * 9.0 + seed) * tt
			row.append(p + sd * off + nn * bulge)
			urow.append(Vector2(u, tt))
			u2row.append(Vector2(lerpf(float(dist[i0]), float(dist[i0 + 1]), fr), flag))
		rows.append(row)
		uvs.append(urow)
		u2s.append(u2row)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3:
		var best := 0
		var bd := INF
		for i in n:
			var dd := p.distance_squared_to(path[i])
			if dd < bd:
				bd = dd
				best = i
		return nrms[best], false, uvs, u2s)


# ================================================================ the hood and the bandana: a cap round the skull

# The cap's grid (hood or bandana), round the head's middle c: rows from the crown down to its edge, each row a loop of
# columns spaced evenly along the edge (so the face opening's steep sides get as many as the back). Every point clears
# the skull (and the jaw) by its own margin: roomy on top and behind for the hood, snug for the bandana. Returns
# {"rows", "shade", "dirs" (the rim's directions), "c"}.
static func _cap(bare: bool) -> Dictionary:
	var key := "cap%d" % int(bare)
	if _cache.has(key):
		return _cache[key]
	var tm := _skull_tm()
	var c := _head_c()
	var aims: Array = BANDANA_RIM if bare else HOOD_RIM
	# the rim as (phi, theta, distance) from c, from the back round his right, by the face, to the back on his left
	var ctl := []
	for k in range(aims.size() - 1, 0, -1):
		var p: Vector3 = aims[k]
		ctl.append(_polar(Vector3(-p.x, p.y, p.z) - c))
	for k in aims.size():
		ctl.append(_polar((aims[k] as Vector3) - c))
	ctl[0] = Vector3(-PI, (ctl[0] as Vector3).y, (ctl[0] as Vector3).z)
	ctl[-1] = Vector3(PI, (ctl[-1] as Vector3).y, (ctl[-1] as Vector3).z)
	var dense: Array = K.spline(ctl, 360)
	var arc := [0.0]
	for i in range(1, dense.size()):
		var a: Vector3 = dense[i - 1]
		var bb: Vector3 = dense[i]
		arc.append(float(arc[-1]) + _dir(a.y, a.x).distance_to(_dir(bb.y, bb.x)) + 0.12 * absf(bb.x - a.x))
	var total: float = arc[-1]
	var N := 64 if bare else 72
	var R := 16 if bare else 22
	var cols := []
	var at := 0
	for j in N:
		var s := total * j / N
		while at < dense.size() - 2 and float(arc[at + 1]) < s:
			at += 1
		var f := (s - float(arc[at])) / maxf(float(arc[at + 1]) - float(arc[at]), 1e-6)
		cols.append((dense[at] as Vector3).lerp(dense[at + 1], f))
	# radii: following the skull, easing into the rim's own distance toward the edge
	var clear0 := 0.0065 if bare else 0.02
	var rr := []
	var ss := []
	for i in R + 1:
		var v := float(i) / R
		var row := []
		var srow := []
		for j in N:
			var cj: Vector3 = cols[j]
			var th := cj.y * v
			var d := _dir(th, cj.x)
			var s := _reach(tm, c, d)
			var back := clampf(-cos(cj.x), 0.0, 1.0) * sin(th)
			var clr := clear0 + (0.0 if bare else 0.012 * back + 0.006 * (1.0 - v))
			# (the bandana is tied tight: its edge hugs the bone wherever the aim points were; the hood's opening stands
			# off the face where its aims put it)
			var rim_s := _reach(tm, c, _dir(cj.y, cj.x))
			var rim_d: float = maxf(cj.z, rim_s + clear0 * 0.8)
			if bare and rim_s > 0.0:
				rim_d = rim_s + clear0 * 0.8
			var follow := s + clr if s > 0.0 else -1.0
			var w := smoothstep(0.55, 1.0, v)
			var r := rim_d if follow < 0.0 else lerpf(follow, rim_d, w)
			row.append(r)
			srow.append(s)
		rr.append(row)
		ss.append(srow)
	# smooth (the sockets and sutures under the cloth don't show through it), then folds, then never inside the skull
	for pass_i in 3:
		var nxt := []
		for i in R + 1:
			var row := []
			for j in N:
				if i == 0 or i == R:
					row.append(rr[i][j])
					continue
				var sum: float = float(rr[i][j]) * 2.0 + float(rr[i][(j + 1) % N]) + float(rr[i][(j + N - 1) % N]) + float(rr[i - 1][j]) + float(rr[i + 1][j])
				row.append(sum / 6.0)
			nxt.append(row)
		rr = nxt
	var rows := []
	var shade := []
	for i in R + 1:
		var v := float(i) / R
		var row := []
		var sh := []
		for j in N:
			var cj: Vector3 = cols[j]
			var th := cj.y * v
			var back := clampf(-cos(cj.x), 0.0, 1.0)
			var fold := 0.0
			if bare:
				fold = 0.0012 * sin(cj.x * 11.0 + v * 3.0) * v
			else:
				fold = 0.0045 * sin(cj.x * 9.0 + 1.3) * smoothstep(0.3, 1.0, v) + 0.003 * sin(cj.x * 5.0 - v * 4.0) * v
				# a roomy back, bagging out behind the skull, and the crown drawn up toward the tail
				fold += 0.018 * pow(back, 1.5) * sin(PI * minf(v * 1.15, 1.0)) * sin(th)
				fold += 0.02 * back * exp(-pow((th - 0.6) / 0.32, 2.0))
			var r: float = float(rr[i][j]) + fold
			var s: float = ss[i][j]
			if s > 0.0:
				r = maxf(r, s + (0.004 if bare else 0.012))
			row.append(c + _dir(th, cj.x) * r)
			sh.append(clampf(0.82 + fold / (0.004 if bare else 0.014) * 0.18, 0.6, 1.0))
		rows.append(row)
		shade.append(sh)
	var out := {"rows": rows, "shade": shade, "c": c}
	_cache[key] = out
	return out


static func _polar(d: Vector3) -> Vector3:
	return Vector3(atan2(d.x, d.z), acos(clampf(d.y / d.length(), -1.0, 1.0)), d.length())


# The cap as triangles (to find spots on it).
static func _cap_tm(bare: bool) -> TriangleMesh:
	var key := "cap_tm%d" % int(bare)
	if _cache.has(key):
		return _cache[key]
	var rows: Array = _cap(bare)["rows"]
	var faces := PackedVector3Array()
	var n: int = rows[0].size()
	for i in rows.size() - 1:
		for j in n:
			var j2 := (j + 1) % n
			var a: Vector3 = rows[i][j]
			var b2: Vector3 = rows[i][j2]
			var cc: Vector3 = rows[i + 1][j2]
			var d: Vector3 = rows[i + 1][j]
			faces.append_array(PackedVector3Array([a, b2, cc, a, cc, d]))
	var tm := TriangleMesh.new()
	tm.create_from_faces(faces)
	_cache[key] = tm
	return tm


# Places on the cap: the brand's middle, where the knife went in (and its surface normal), the tail's (or knot's) pivot.
static func _spots(bare: bool) -> Dictionary:
	var key := "spots%d" % int(bare)
	if _cache.has(key):
		return _cache[key]
	var tm := _cap_tm(bare)
	var c := _head_c()
	var out := {}
	var sig := _hit(tm, Vector3(0.0, 2.322 if bare else 2.335, 1.0), Vector3.BACK * -1.0)
	out["sigil"] = sig[0] if not sig.is_empty() else Vector3(0.0, 2.33, 0.17)
	# the knife: in the back of the head, up and to his left (where the KayKit one went in)
	var dk := Vector3(0.45, 0.4, -1.0).normalized()
	var kh := _hit(tm, c + dk * 0.8, -dk)
	out["knife"] = kh if not kh.is_empty() else [c + dk * 0.2, dk]
	if bare:
		# the bandana's knot: low on the back of the skull, to his right
		var dn := (Vector3(-0.07, 2.112, -0.19) - c).normalized()
		var nh := _hit(tm, c + dn * 0.8, -dn)
		var p: Vector3 = nh[0] if not nh.is_empty() else c + dn * 0.2
		var nn: Vector3 = nh[1] if not nh.is_empty() else dn
		out["knot"] = [p + nn * 0.012, nn]
		out["tail_pivot"] = p + nn * 0.012
	else:
		# the hood's tail: from the top of the back of the crown
		var dt := _dir(0.62, PI)
		var th := _hit(tm, c + dt * 0.8, -dt)
		var p: Vector3 = th[0] if not th.is_empty() else c + dt * 0.25
		out["tail_root"] = [p, th[1] if not th.is_empty() else dt]
		out["tail_pivot"] = p - dt * 0.01
	_cache[key] = out
	return out


# The hood (its cloth two-sided: crimson outside, a dark lining in), its rolled trim round the opening sewn with ember
# thread, and its long floppy tail; or the bandana, its rolled edge, knot and two short tails.
static func _head_cloth(bare: bool) -> ArrayMesh:
	var key := "head_cloth%d" % int(bare)
	if _cache.has(key):
		return _cache[key]
	var cap := _cap(bare)
	var rows: Array = cap["rows"]
	var shade: Array = cap["shade"]
	var c: Vector3 = cap["c"]
	var R: int = rows.size() - 1
	var N: int = rows[0].size()
	var b := K.Bag.new()
	b.use(["head"])
	var col := Color(PALETTE["bandana" if bare else "hood"])
	b.group()
	var base: int = b.v.size()
	for i in R + 1:
		for j in N:
			b.paint(Color(col.r, col.g, col.b, shade[i][j]), P_CLOTH)
			b.add(rows[i][j], Vector2(float(j) / N, float(i) / R))
	for i in R:
		for j in N:
			var j2 := (j + 1) % N
			var a0 := base + i * N + j
			var a1 := base + i * N + j2
			var a2 := base + (i + 1) * N + j2
			var a3 := base + (i + 1) * N + j
			var o: Vector3 = (b.v[a0] + b.v[a1] + b.v[a2] + b.v[a3]) * 0.25 - c
			b.tri(a0, a1, a2, o)
			b.tri(a0, a2, a3, o)
	# the rolled edge: a tube along the rim, its outer side (UV.x 0..0.125) where the stitches run
	var rim: Array = rows[R]
	var rings := []
	var u2 := []
	var along := 0.0
	var tube_r := 0.0055 if bare else 0.0098
	for jj in N + 1:
		var j := jj % N
		var p: Vector3 = rim[j]
		var tg: Vector3 = ((rim[(j + 1) % N] as Vector3) - (rim[(j + N - 1) % N] as Vector3)).normalized()
		var out: Vector3 = (p - c).normalized()
		out = (out - tg * out.dot(tg)).normalized()
		var sd := tg.cross(out).normalized()
		var cen := p + out * (tube_r * 0.35)
		if jj > 0:
			along += p.distance_to(rim[(jj - 1) % N])
		var ring := []
		for k in 8:
			var a := TAU * k / 8.0
			ring.append(cen + (out * cos(a) + sd * sin(a)) * tube_r)
		rings.append(ring)
		u2.append(Vector2(along, 0.0))
	b.paint(_col("bandana") if bare else _col("trim"), P_CLOTH if bare else P_TRIM)
	b.group()
	b.tube(rings, false, u2)
	var sp := _spots(bare)
	if bare:
		# the knot: a squashed bundle of cloth, two short tails hanging from it (on the tail bone)
		var kp: Vector3 = sp["knot"][0]
		var kn: Vector3 = sp["knot"][1]
		b.use([_standin("skr.tail")])
		b.paint(_col("bandana", 0.85), P_CLOTH)
		SKF.knob(b, kp, Vector3(0.019, 0.015, 0.014), Basis.looking_at(-kn, Vector3.UP), 6, 9)
		for t in 2:
			var sx := -1.0 if t == 0 else 0.4
			var L := 0.19 if t == 0 else 0.145
			var spine := []
			var nrms := []
			for i in 7:
				var u := float(i) / 6.0
				spine.append(kp + Vector3(sx * 0.03 * u - 0.012 * t, -L * u, -0.035 * u + 0.012 * u * u))
				nrms.append((kn + Vector3(sx * 0.4, 0.0, 0.0)).normalized())
			b.paint(_col("bandana", 0.9), P_CLOTH)
			_strip(b, spine, nrms, func(tt: float) -> float: return lerpf(0.0135, 0.02, tt), 3.0 + t * 2.0, 0.0, 4)
	else:
		# the hood's tail: a long tapering point from the back of the crown, flopping down and curling, a gold bell on
		# its tip (on the tail bone: it swings)
		var root: Vector3 = sp["tail_root"][0]
		var rn: Vector3 = sp["tail_root"][1]
		var pts := [root - rn * 0.028, root + Vector3(0.0, 0.006, -0.045), root + Vector3(0.012, -0.035, -0.1),
				root + Vector3(0.03, -0.1, -0.128), root + Vector3(0.046, -0.158, -0.112), root + Vector3(0.052, -0.19, -0.082)]
		b.use([_standin("skr.tail")])
		b.paint(_col("hood", 0.95), P_CLOTH)
		var path: Array = K.spline(pts, 22)
		b.group()
		b.round_tube(path, Vector3.RIGHT, 10, func(t: float) -> float:
			return 0.038 * pow(1.0 - t, 0.85) + 0.0045 + 0.004 * sin(t * PI) * (1.0 - t), true)
	var m := b.commit()
	_cache[key] = m
	return m


# What sits on the head that isn't cloth: the knife stuck in the back (through the hood, or pinning the bandana to his
# skull), his gold tooth, and the hood tail's bell.
static func _head_gear(bare: bool) -> ArrayMesh:
	var key := "head_gear%d" % int(bare)
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(["head"])
	var sp := _spots(bare)
	var kp: Vector3 = sp["knife"][0]
	var kn: Vector3 = sp["knife"][1]
	var out := (kn + Vector3(0.1, 0.22, 0.0)).normalized()
	_knife(b, kp + out * 0.095, -out, Vector3.UP.cross(out).normalized(), 0.055, 0.068, 1.35)
	# the gold tooth: a cap over his upper right lateral incisor (the Minion's teeth, M.upper_tooth)
	var k: float = SKF.SKULL_K * float(OPTS.get("skull_k", 1.0))
	var xf := Transform3D(Basis().scaled(Vector3.ONE * k), SKF.SKULL_BASE - SKF.SKULL_BASE * k)
	var gt: Array = M.upper_tooth(1, -1.0, OPTS)
	var gb: Basis = gt[1]
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	SKF.knob(b, gt[0], Vector3(gb.x.length() * 1.16, gb.y.length() * 1.04, gb.z.length() * 1.22), gb.orthonormalized(), 4, 6, 0.55)
	if bare:
		_eye_patch(b, xf, k)
	if not bare:
		# the bell on the hood tail's tip
		var root: Vector3 = sp["tail_root"][0]
		var tip := root + Vector3(0.052, -0.19, -0.082)
		b.use([_standin("skr.tail")])
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		var bell_top := tip + Vector3(0.002, -0.004, 0.0)
		_lathe(b, bell_top + Vector3(0, -0.03, 0), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.0165, 0.001), Vector2(0.015, 0.006),
				Vector2(0.0115, 0.014), Vector2(0.0098, 0.022), Vector2(0.0064, 0.028), Vector2(0.0, 0.031)], 12)
		# a slot round its waist and a little clapper peeping out of its mouth
		b.paint(Color(0.15, 0.06, 0.02, 1), P_IRON)
		SKF.knob(b, bell_top + Vector3(0, -0.033, 0), Vector3(0.0042, 0.0042, 0.0042), Basis(), 4, 6)
	var m := b.commit()
	_cache[key] = m
	return m


# The bandana's pirate: a leather patch over his left socket (its ember hidden under it), ringed with ember stitching,
# its strap running up across his brow and back round his temple, both ends tucked under the bandana. Everything is laid
# on the skull by casting at it, so it follows whatever shape the shared skull has.
static func _eye_patch(b, xf: Transform3D, k: float) -> void:
	var tm := _skull_tm()
	var c := _head_c()
	var sc: Vector3 = xf * Vector3(M.ORB.x, M.ORB.y, 0.0)   # (the Minion's skull's left orbit: a rounded square, so a little wider)
	var rr: float = (M.ORB_H as Vector2).length() * k * 1.12
	# its edge lies on the bone all round the socket (each point cast from in front), the middle domes over the hole
	var NA := 24
	var rim := []
	var ns := Vector3.ZERO
	var cen := Vector3.ZERO
	for i in NA:
		var a := TAU * i / NA
		var q := sc + Vector3(cos(a) * rr, sin(a) * rr * 1.08, 0.0)
		var h := _hit(tm, Vector3(q.x, q.y, 1.0), Vector3.FORWARD)
		if h.is_empty():
			return
		rim.append((h[0] as Vector3) + (h[1] as Vector3) * 0.0028)
		ns += h[1] as Vector3
		cen += h[0] as Vector3
	var nrm := (ns / NA).normalized()
	cen = cen / NA + nrm * 0.004
	var e1 := Vector3.UP.cross(nrm).normalized()
	var e2 := nrm.cross(e1)
	var pc := cen
	b.paint(_col("leather_dark", 0.8), P_LEATHER)
	b.group()
	var base: int = b.v.size()
	# (each point kept just proud of whatever bone is in front of it: the Minion's skull falls away steeply at the
	# temple, so a plain dome sank behind the brow and the nose's bridge)
	var proud := func(p: Vector3) -> Vector3:
		var hh := _hit(tm, Vector3(p.x, p.y, 1.0), Vector3.FORWARD)
		if not hh.is_empty() and (hh[0] as Vector3).z + 0.0042 > p.z:
			p.z = (hh[0] as Vector3).z + 0.0042
		return p
	b.add(proud.call(cen + nrm * 0.006))
	var NR := 7
	for ri in range(1, NR + 1):
		var f := float(ri) / NR
		for i in NA:
			b.add(proud.call(cen.lerp(rim[i], f) + nrm * 0.006 * (1.0 - f * f)))
	for i in NA:
		var i2 := (i + 1) % NA
		b.tri(base, base + 1 + i, base + 1 + i2, nrm)
		for ri in NR - 1:
			var r0 := base + 1 + ri * NA
			var r1 := r0 + NA
			b.tri(r0 + i, r1 + i, r1 + i2, nrm)
			b.tri(r0 + i, r1 + i2, r0 + i2, nrm)
	# its rolled edge, with ember stitching just inside it
	var edge := []
	var sew := []
	for i in NA + 1:
		edge.append(rim[i % NA])
		var f := 0.86
		sew.append(cen.lerp(rim[i % NA], f) + nrm * (0.006 * (1.0 - f * f) + 0.0007))
	b.group()
	b.sweep(edge, nrm, 5, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / 5.0
		return Vector2(cos(a), sin(a)) * 0.0022, false)
	b.paint(_col("ember"), P_EMBER)
	b.group()
	b.sweep(sew, nrm, 4, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / 4.0
		return Vector2(cos(a), sin(a)) * 0.0011, false)
	# the strap: two runs laid on the skull (cast from the head's middle), into the bandana's shadow
	var lay := func(p: Vector3) -> Vector3:
		var d := (p - c).normalized()
		var s := _reach(tm, c, d)
		return c + d * ((s if s > 0.0 else (p - c).length()) + 0.0028)
	b.paint(_col("leather_dark", 0.7), P_LEATHER)
	for run: Array in [[pc + e1 * rr * 0.75 + e2 * rr * 0.55, Vector3(0.0, 2.25, 0.2), Vector3(-0.05, 2.3, 0.2), Vector3(-0.08, 2.34, 0.18)],
			[pc + e1 * rr * 0.98 + e2 * rr * 0.1, Vector3(0.14, 2.19, 0.06), Vector3(0.16, 2.22, -0.01), Vector3(0.15, 2.27, -0.07)]]:
		var path := []
		for p: Vector3 in K.spline(run, 14):
			path.append(lay.call(p))
		path[0] = run[0]
		var up0: Vector3 = ((path[1] as Vector3) - c).normalized()
		SKF.shaft(b, path, up0, func(_t: float) -> float: return 0.0058, 6, 0.32, 14)


# A little knife: butt at p, pointing along `axis`, its flat facing n; a blade bl long (0: none, sheathed), a grip gl
# long, everything `k` times. An ember bead for a pommel, a leather-wrapped grip, an iron guard, a faceted steel leaf.
static func _knife(b, p: Vector3, axis: Vector3, n: Vector3, bl: float, gl: float, k: float, grip := "leather_dark") -> void:
	axis = axis.normalized()
	n = (n - axis * n.dot(axis)).normalized()
	var s := axis.cross(n).normalized()
	b.paint(_col("ember"), P_EMBER)
	SKF.knob(b, p - axis * 0.003 * k, Vector3(0.0085, 0.009, 0.0085) * k, Basis(s, axis, n), 4, 7)
	b.paint(_col(grip), P_LEATHER)
	SKF.shaft(b, [p + axis * 0.004 * k, p + axis * gl * 0.5, p + axis * (gl - 0.002 * k)], n, func(t: float) -> float:
		return (0.0065 + 0.0009 * sin(t * PI * 7.0)) * k, 6, 1.0, 8)
	var g := p + axis * gl
	b.paint(Color(1, 1, 1, 1), P_IRON)
	SKF.shaft(b, [g - s * 0.019 * k + axis * 0.004 * k, g, g + s * 0.019 * k + axis * 0.004 * k], n, func(t: float) -> float:
		return (0.0042 + 0.0016 * pow(absf(t * 2.0 - 1.0), 4.0)) * k, 6, 1.0, 6)
	if bl <= 0.0:
		return
	# the blade: a leaf, a flat middle and a bevel to each edge (six facets, each its own group so the edges stay crisp)
	b.paint(Color(1, 1, 1, 1), P_STEEL)
	var steps := 6
	var rings := []
	for i in steps + 1:
		var t := float(i) / steps
		var w := 0.0115 * k * (1.0 + 0.35 * sin(PI * minf(t * 1.15, 1.0) * 0.8)) * (1.0 - pow(t, 2.2))
		var th := 0.0028 * k * (1.0 - t * 0.7)
		var cc := g + axis * (0.003 * k + bl * k * t)
		rings.append([cc + s * w, cc + s * w * 0.5 + n * th, cc - s * w * 0.5 + n * th, cc - s * w, cc - s * w * 0.5 - n * th, cc + s * w * 0.5 - n * th])
	for f in 6:
		var f2 := (f + 1) % 6
		b.group()
		var st: int = b.v.size()
		for i in steps + 1:
			b.add(rings[i][f])
			b.add(rings[i][f2])
		var mid: Vector3 = ((rings[1][f] as Vector3) + (rings[1][f2] as Vector3)) * 0.5 - (g + axis * bl * k * 0.15)
		for i in steps:
			b.tri(st + i * 2, st + i * 2 + 1, st + i * 2 + 3, mid)
			b.tri(st + i * 2, st + i * 2 + 3, st + i * 2 + 2, mid)


# ================================================================ the upper body

# The ribcage's outside at (x, y) on his front (face 1) or back (-1): z. (SKF.cage(y) is its width, front and back;
# its cross-section taken as a rounded box.)
static func _cage_z(x: float, y: float, face: float) -> float:
	var cg := SKF.cage(clampf(y, 1.45, 1.88))
	var w: float = cg[0]
	var zf: float = cg[1]
	var zb: float = cg[2]
	var u := clampf(absf(x) / w, 0.0, 1.0)
	var z := (zf + zb) * 0.5 + face * (zf - zb) * 0.5 * pow(1.0 - pow(u, 2.4), 1.0 / 2.4)
	if face < 0.0:
		# the shoulder blades stand out of the cage behind
		for sx: float in [-1.0, 1.0]:
			var q := Vector2((x - 0.124 * sx) / 0.085, (y - 1.752) / 0.085)
			if q.length() < 1.0:
				z = minf(z, -0.142 + 0.02 * q.length_squared())
	return z


static func _cage_mid(y: float) -> float:
	var cg := SKF.cage(clampf(y, 1.45, 1.88))
	return (float(cg[1]) + float(cg[2])) * 0.5


# Strap weights by height: on the chest above the lower ribs, easing onto the spine bone down the cage (its lower ribs
# ride the spine), and onto the hips by the belt.
static func _torso_w(p: Vector3) -> Dictionary:
	var c := smoothstep(1.52, 1.74, p.y)
	var h := 1.0 - smoothstep(1.24, 1.36, p.y)
	var out := {}
	if c > 0.001:
		out["chest"] = c
	var s := (1.0 - c) * (1.0 - h)
	if s > 0.001:
		out["spine"] = s
	if h * (1.0 - c) > 0.001:
		out["hips"] = h * (1.0 - c)
	return out


# One fixed set of weights (those at p) for everything after: a rigid piece riding a strap.
static func _w_at(p: Vector3) -> Callable:
	var w := _torso_w(p)
	return func(_q: Vector3) -> Dictionary: return w


# A bandolier's centre line: from under the belt behind one hip, up across his back, over the opposite shoulder (inside
# the point of it), and down across his ribs to the belt in front of the first hip. side +1: over his left shoulder.
# Returns [points, outward normals].
static func _bandolier(side: float, lift: float) -> Array:
	var ctl := []
	ctl.append(Vector3(-0.202, 1.255, -0.075))
	ctl.append(Vector3(-0.178, 1.36, -0.09))
	for q: Vector2 in [Vector2(-0.132, 1.47), Vector2(-0.078, 1.56), Vector2(-0.02, 1.645), Vector2(0.04, 1.72), Vector2(0.09, 1.79)]:
		ctl.append(Vector3(q.x, q.y, _cage_z(q.x, q.y, -1.0) - lift))
	ctl.append(Vector3(0.118, 1.852, -0.098 - lift * 0.5))
	ctl.append(Vector3(0.13, 1.887 + lift * 0.4, -0.02))
	ctl.append(Vector3(0.127, 1.873 + lift * 0.4, 0.055))
	for q: Vector2 in [Vector2(0.108, 1.808), Vector2(0.064, 1.735), Vector2(0.0, 1.655), Vector2(-0.06, 1.58), Vector2(-0.108, 1.505)]:
		ctl.append(Vector3(q.x, q.y, _cage_z(q.x, q.y, 1.0) + lift))
	ctl.append(Vector3(-0.165, 1.4, 0.064))
	ctl.append(Vector3(-0.198, 1.262, 0.088))
	var pts := []
	var nrms := []
	for p: Vector3 in K.spline(ctl, 90):
		var q := p
		var face := signf(q.z - _cage_mid(q.y))
		if q.y > 1.46 and q.y < 1.84:
			var zs := _cage_z(q.x, q.y, face) + face * lift
			if face > 0.0:
				q.z = maxf(q.z, zs)
			else:
				q.z = minf(q.z, zs)
		var nn: Vector3
		if q.y > 1.82:
			nn = (q - Vector3(q.x * 0.4, 1.79, -0.015)).normalized()
		elif q.y > 1.46:
			nn = Vector3(q.x * 0.7, 0.0, q.z - _cage_mid(q.y)).normalized()
		else:
			nn = Vector3(q.x, 0.0, q.z + 0.01).normalized()
		pts.append(q * Vector3(side, 1, 1))
		nrms.append(nn * Vector3(side, 1, 1))
	return [pts, nrms]


# A leather strap along pts, lying flat on the surface (outward normals nrms): hw half wide, ht half thick. UV.x round
# its section (0.125..0.25 is its top face), UV2 = (metres along, 1) for the shader's stitching.
static func _strap(b, pts: Array, nrms: Array, hw: float, ht: float) -> void:
	var n := pts.size()
	var rings := []
	var u2 := []
	var dist := 0.0
	var sec := [Vector2(1, 0.55), Vector2(0.78, 1), Vector2(-0.78, 1), Vector2(-1, 0.55), Vector2(-1, -0.55), Vector2(-0.78, -1),
			Vector2(0.78, -1), Vector2(1, -0.55)]
	for i in n:
		var p: Vector3 = pts[i]
		var t: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var nn: Vector3 = nrms[i]
		nn = (nn - t * nn.dot(t)).normalized()
		var sd := t.cross(nn).normalized()
		if i > 0:
			dist += p.distance_to(pts[i - 1])
		var ring := []
		for q: Vector2 in sec:
			ring.append(p + sd * q.x * hw + nn * q.y * ht)
		rings.append(ring)
		u2.append(Vector2(dist, 1.0))
	b.group()
	b.tube(rings, true, u2)


static func _straps_mesh() -> ArrayMesh:
	if _cache.has("straps"):
		return _cache["straps"]
	var b := K.Bag.new()
	b.use(_torso_w)
	# the two bandoliers, crossing on his breastbone (the one over his right shoulder on top)
	var a: Array = _bandolier(1.0, LIFT)
	var bb: Array = _bandolier(-1.0, LIFT + 0.0085)
	b.paint(_col("leather"), P_LEATHER)
	_strap(b, a[0], a[1], 0.019, 0.0042)
	b.paint(_col("leather", 0.92), P_LEATHER)
	_strap(b, bb[0], bb[1], 0.019, 0.0042)
	# the iron boss where they cross, an ember set in it, six studs round it
	var best := 0
	for i in (bb[0] as Array).size():
		var p: Vector3 = bb[0][i]
		var q: Vector3 = bb[0][best]
		if p.z > 0.0 and (q.z <= 0.0 or absf(p.x) < absf(q.x)):
			best = i
	var bc: Vector3 = bb[0][best]
	var bn: Vector3 = bb[1][best]
	bc += bn * 0.004
	b.use(_w_at(bc))
	b.paint(Color(1, 1, 1, 1), P_IRON)
	_lathe(b, bc, bn, [Vector2(0.0, -0.002), Vector2(0.027, -0.002), Vector2(0.029, 0.003), Vector2(0.025, 0.009), Vector2(0.015, 0.012),
			Vector2(0.0, 0.0125)], 16)
	var e1 := bn.cross(Vector3.UP).normalized()
	var e2 := bn.cross(e1)
	for k in 6:
		var ang := TAU * k / 6.0 + 0.5
		SKF.knob(b, bc + (e1 * cos(ang) + e2 * sin(ang)) * 0.0205 + bn * 0.006, Vector3(0.0034, 0.0034, 0.0034), Basis(), 3, 5)
	b.paint(_col("ember"), P_EMBER)
	_lathe(b, bc + bn * 0.009, bn, [Vector2(0.0, 0.0), Vector2(0.0105, 0.0), Vector2(0.0085, 0.0055), Vector2(0.0, 0.0078)], 10)
	# a buckle on each, between the boss and the shoulder
	for st in [a, bb]:
		var pts: Array = st[0]
		var nrms: Array = st[1]
		for i in pts.size():
			var p: Vector3 = pts[i]
			if p.z > 0.0 and p.y < 1.79 and p.y > 1.76:
				var t: Vector3 = ((pts[i + 1] as Vector3) - (pts[i - 1] as Vector3)).normalized()
				_buckle(b, p, nrms[i], t)
				break
	# the throwing knives across the left bandolier, each through a leather loop and lying flat on the strap: hilts
	# poking up over its top edge, blades hanging down across it toward his left side (a row, like a bandolier's
	# cartridges)
	var pts_a: Array = a[0]
	var n_a: Array = a[1]
	var spots := []
	for i in pts_a.size():
		var p: Vector3 = pts_a[i]
		if p.z > 0.0 and p.y > 1.665 and p.y < 1.83:
			spots.append(i)
	var nk := 5
	for k in nk:
		var i: int = spots[int(round(float(k) / (nk - 1) * (spots.size() - 1)))]
		var p: Vector3 = pts_a[i]
		var nn: Vector3 = n_a[i]
		var t: Vector3 = ((pts_a[mini(i + 1, pts_a.size() - 1)] as Vector3) - (pts_a[i - 1] as Vector3)).normalized()
		nn = (nn - t * nn.dot(t)).normalized()
		var across := t.cross(nn).normalized()
		if across.y > 0.0:
			across = -across
		# hang them a little nearer plumb than square to the strap (gravity has a say), still flat on it
		across = (across + Vector3.DOWN * 0.35)
		across = (across - nn * across.dot(nn)).normalized()
		var top := p + nn * 0.0098
		b.use(_w_at(p))
		# each in a little sheath of its own on the strap; the middle one is empty (that knife is in the back of his
		# own hood)
		var g := top - across * 0.006
		b.paint(_col("leather_dark", 1.25), P_LEATHER)
		SKF.shaft(b, [g - across * 0.003, g + across * 0.024, g + across * 0.05], nn, func(tt: float) -> float:
			return 0.0118 * (1.0 - 0.45 * tt * tt), 8, 0.42, 6)
		b.paint(Color(1, 1, 1, 1), P_IRON)
		SKF.shaft(b, [g + across * 0.041, g + across * 0.053], nn, func(_tt: float) -> float: return 0.0072, 8, 0.5, 2)
		if k != 2:
			_knife(b, g - across * 0.031, across, nn, 0.0, 0.028, 1.05, "leather_light")
		# the loop over the grip
		b.paint(_col("leather_dark"), P_LEATHER)
		var side := across.cross(nn).normalized()
		var lp := []
		for m in 7:
			var u := float(m) / 6.0
			lp.append(top - across * 0.02 + side * (u - 0.5) * 0.026 + nn * (sin(u * PI) * 0.0072 - 0.0035))
		SKF.shaft(b, lp, across, func(_tt: float) -> float: return 0.0028, 5, 2.2, 8)
	# studded bracers with an ember seam, on each forearm
	for side: float in [-1.0, 1.0]:
		_bracer(b, side)
	var m := b.commit()
	_cache["straps"] = m
	return m


# A strap's iron buckle: a rounded frame across the strap and its tongue.
static func _buckle(b, p: Vector3, n: Vector3, t: Vector3) -> void:
	n = (n - t * n.dot(t)).normalized()
	var s := t.cross(n).normalized()
	var c := p + n * 0.006
	b.use(_w_at(c))
	b.paint(Color(1, 1, 1, 1), P_IRON)
	var loop := []
	for i in 17:
		var a := TAU * i / 16.0
		var q := Vector2(cos(a), sin(a))
		q = Vector2(signf(q.x) * pow(absf(q.x), 0.45), signf(q.y) * pow(absf(q.y), 0.45))
		loop.append(c + s * q.x * 0.025 + t * q.y * 0.012)
	var path: Array = loop
	b.group()
	b.sweep(path, n, 5, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / 5.0
		return Vector2(cos(a), sin(a)) * 0.0028, false)
	SKF.shaft(b, [c - t * 0.012, c, c + t * 0.011], n, func(_tt: float) -> float: return 0.0022, 5, 1.0, 3)


# A bracer on one forearm (rigid on it): a leather cuff round both forearm bones, flaring a little to the wrist, rolled
# lips at both ends, three iron studs along its back, an ember seam near the wrist.
static func _bracer(b, side: float) -> void:
	var m := Vector3(side, 1, 1)
	b.use(["lowerarm.l" if side > 0.0 else "lowerarm.r"])
	var cy := SKF.WRIST.y
	var cz := -0.006
	var x0 := 0.752
	var x1 := 0.936
	var rings := []
	var n := 7
	for i in n + 1:
		var t := float(i) / n
		var x := lerpf(x0, x1, t)
		var ry := lerpf(0.0255, 0.0285, t)
		var rz := lerpf(0.0355, 0.039, t)
		var ring := []
		for j in 14:
			var a := TAU * j / 14.0
			ring.append(Vector3(x, cy + sin(a) * ry, cz + cos(a) * rz) * m)
		rings.append(ring)
	b.paint(_col("leather"), P_LEATHER)
	b.group()
	b.tube(rings, false)
	for e in 2:
		var x := x0 if e == 0 else x1
		var ry := 0.0255 if e == 0 else 0.0285
		var rz := 0.0355 if e == 0 else 0.039
		b.paint(_col("leather_dark"), P_LEATHER)
		var loop := []
		for j in 25:
			var a := TAU * j / 24.0
			loop.append(Vector3(x, cy + sin(a) * ry, cz + cos(a) * rz) * m)
		b.group()
		b.sweep(loop, Vector3.RIGHT * side, 6, func(_i: int, j: int) -> Vector2:
			var a := TAU * j / 6.0
			return Vector2(cos(a), sin(a)) * 0.0042, false)
	# the ember seam, a hand's breadth from the wrist
	var seam := []
	for j in 25:
		var a := TAU * j / 24.0
		seam.append(Vector3(0.905, cy + sin(a) * 0.0285, cz + cos(a) * 0.0385) * m)
	b.paint(_col("ember"), P_EMBER)
	b.group()
	b.sweep(seam, Vector3.RIGHT * side, 5, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / 5.0
		return Vector2(cos(a), sin(a)) * 0.0022, false)
	b.paint(Color(1, 1, 1, 1), P_IRON)
	for k in 3:
		var x := lerpf(0.78, 0.875, float(k) / 2.0)
		var ry := lerpf(0.0255, 0.0285, (x - x0) / (x1 - x0))
		_lathe(b, Vector3(x, cy + ry - 0.001, cz) * m, Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.0058, 0.0), Vector2(0.0045, 0.004),
				Vector2(0.0, 0.0068)], 7)


# The scarf: wound twice round his neck on his collarbones, knotted at his right, two ragged tails hanging down his
# chest (each on a sway bone of its own). Smoke grey, crimson stripes.
static func _scarf_mesh() -> ArrayMesh:
	if _cache.has("scarf"):
		return _cache["scarf"]
	var b := K.Bag.new()
	b.use(["chest"])
	for wrap in 2:
		var path := []
		var n := 48
		for i in n + 1:
			var a := TAU * i / n + wrap * 0.7
			var front := cos(a)
			var x := sin(a) * (0.08 - 0.006 * wrap)
			var z := -0.025 + (0.088 if front > 0.0 else 0.104) * front - 0.004 * wrap
			var y := 1.893 + 0.018 * wrap - 0.017 * maxf(front, 0.0) + 0.012 * maxf(-front, 0.0) * (1 - wrap)
			path.append(Vector3(x, y, z))
		b.paint(_col("scarf", 0.92 - 0.08 * wrap), P_SCARF)
		b.group()
		# a band of cloth, not a rope: taller than thick, bunched in soft folds along its way round
		b.sweep(path, Vector3.UP, 12, func(i: int, j: int) -> Vector2:
			var a := TAU * j / 12.0
			var bunch := 1.0 + 0.14 * sin(i * 0.9 + wrap * 2.0) + 0.07 * sin(i * 2.3)
			var fold := 1.0 + 0.12 * sin(a * 3.0 + i * 0.7) * (0.6 + 0.4 * sin(i * 1.7))
			var hgt := (0.026 - 0.004 * wrap) * bunch
			var thk := (0.0125 - 0.001 * wrap) * fold
			return Vector2(cos(a) * thk, sin(a) * hgt), false)
	# the knot
	var knot: Vector3 = _pivot("skr.scarf_a")
	b.paint(_col("scarf", 0.85), P_SCARF)
	# (a knot, not a ball: a squashed bundle, the cloth pinched in on each side of it where the ends come out)
	SKF.knob(b, knot + Vector3(0.0, 0.002, 0.004), Vector3(0.019, 0.016, 0.015), Basis(Vector3.BACK, 0.4), 6, 10, 0.8)
	SKF.knob(b, knot + Vector3(0.014, 0.008, 0.0), Vector3(0.013, 0.01, 0.012), Basis(Vector3.BACK, 0.9), 5, 8)
	SKF.knob(b, knot + Vector3(-0.011, -0.01, 0.002), Vector3(0.012, 0.011, 0.012), Basis(Vector3.BACK, -0.5), 5, 8)
	# the tails: down his chest from the knot, clear of the bandolier and the boss, their ends torn
	for t in 2:
		b.use([_standin("skr.scarf_a" if t == 0 else "skr.scarf_b")])
		var spine := []
		var nrms := []
		var L := 0.31 if t == 0 else 0.22
		var x_end := -0.098 if t == 0 else -0.038
		for i in 11:
			var u := float(i) / 10.0
			var x := lerpf(knot.x - 0.004 * (1 - t) + 0.006 * t, x_end, u) + 0.008 * sin(u * 5.0 + t)
			var y := knot.y - 0.015 - L * u
			var z := maxf(_cage_z(x, y, 1.0) + LIFT + 0.026, knot.z + 0.006 - 0.02 * u) if y > 1.46 else knot.z
			if y <= 1.46:
				z = _cage_z(x, 1.46, 1.0) + LIFT + 0.026
			spine.append(Vector3(x, y, z + 0.006 * t))
			nrms.append(Vector3(x * 0.6, 0.12, 1.0).normalized())
		b.paint(_col("scarf", 0.95), P_SCARF)
		_strip(b, spine, nrms, func(tt: float) -> float: return lerpf(0.026, 0.034 - 0.005 * t, tt), 1.7 + t * 2.3, 1.0)
	var m := b.commit()
	_cache["scarf"] = m
	return m


# ================================================================ the lower body

# The belt's line round his pelvis (angle a round from his front toward his left): slung low in front and on his
# right, outside the iliac crests. [point, outward normal].
static func _belt_at(a: float, out := 0.0, dy := 0.0) -> Array:
	var front := cos(a)
	var rx := 0.218 + out
	var rz := (0.148 if front > 0.0 else 0.126) + out
	var p := Vector3(sin(a) * rx, 1.25 - 0.02 * front + 0.012 * sin(a) + dy, -0.02 + front * rz)
	var n := Vector3(sin(a) / rx, 0.0, front / rz).normalized()
	return [p, n]


# The middle of his right thigh bone at height y (SKF._leg's femur line, mirrored).
static func _femur_r(y: float) -> Vector3:
	var fem := [Vector3(0.19, 1.15, -0.004), Vector3(0.18, 1.0, 0.004), Vector3(0.163, 0.82, 0.012), Vector3(0.149, 0.66, 0.017)]
	for i in fem.size() - 1:
		var a: Vector3 = fem[i]
		var c: Vector3 = fem[i + 1]
		if y >= c.y or i == fem.size() - 2:
			var p := a.lerp(c, (a.y - y) / (a.y - c.y))
			return p * Vector3(-1, 1, 1)
	return Vector3.ZERO


static func _belt_mesh() -> ArrayMesh:
	if _cache.has("belt"):
		return _cache["belt"]
	var b := K.Bag.new()
	b.use(["hips"])
	# the belt
	var rings := []
	var u2 := []
	var n := 56
	var along := 0.0
	var last := Vector3.ZERO
	for i in n + 1:
		var a := TAU * i / n
		var e := _belt_at(a)
		var p: Vector3 = e[0]
		var nn: Vector3 = e[1]
		var ring := []
		for q: Vector2 in [Vector2(0.55, 1), Vector2(1, 0.78), Vector2(1, -0.78), Vector2(0.55, -1), Vector2(-0.55, -1), Vector2(-1, -0.78),
				Vector2(-1, 0.78), Vector2(-0.55, 1)]:
			ring.append(p + nn * q.x * 0.0055 + Vector3.UP * q.y * 0.024)
		if i > 0:
			along += p.distance_to(last)
		last = p
		rings.append(ring)
		u2.append(Vector2(along, 0.0))
	b.paint(_col("leather_dark"), P_LEATHER)
	b.group()
	b.tube(rings, false, u2)
	# iron studs round it, but in front
	b.paint(Color(1, 1, 1, 1), P_IRON)
	for k in 14:
		var a := TAU * (k + 0.5) / 14.0
		if absf(wrapf(a, -PI, PI)) < 0.55:
			continue
		var e := _belt_at(a, 0.0056)
		_lathe(b, e[0], e[1], [Vector2(0.0, 0.0), Vector2(0.0052, 0.0), Vector2(0.004, 0.0032), Vector2(0.0, 0.0052)], 6)
	# the gold skull buckle
	var fb := _belt_at(0.0, 0.006)
	_skull_buckle(b, fb[0] + Vector3(0, 0.002, 0.006), 0.062)
	# the coin pouch, hanging at the front from a cord through the belt (on its own sway bone), open: one coin peeping
	# out of its mouth and another over the lip, about to drop
	var top: Vector3 = _pivot("skr.pouch")
	b.use([_standin("skr.pouch")])
	var pk := 1.3
	var pc := top + Vector3(0.0, -0.13, 0.01)
	b.paint(_col("pouch"), P_LEATHER)
	var prof := [Vector2(0.0, 0.0), Vector2(0.02, 0.003), Vector2(0.032, 0.016), Vector2(0.036, 0.036), Vector2(0.031, 0.058),
			Vector2(0.019, 0.074), Vector2(0.0155, 0.08), Vector2(0.021, 0.088), Vector2(0.028, 0.094), Vector2(0.023, 0.093),
			Vector2(0.0, 0.086)]
	_lathe(b, pc, Vector3.UP, prof.map(func(q: Vector2) -> Vector2: return q * pk), 16)
	b.paint(_col("leather_dark", 0.4), P_LEATHER)
	_lathe(b, pc + Vector3(0, 0.0865 * pk, 0), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.0215 * pk, 0.0), Vector2(0.0, 0.0015)], 12)
	# the drawstring round its neck, and the cord up to the belt
	b.paint(_col("leather_light"), P_LEATHER)
	var cord := []
	for j in 17:
		var a := TAU * j / 16.0
		cord.append(pc + Vector3(sin(a) * 0.0175 * pk, 0.078 * pk + 0.0015 * sin(a * 3.0), cos(a) * 0.0175 * pk))
	b.group()
	b.sweep(cord, Vector3.UP, 5, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / 5.0
		return Vector2(cos(a), sin(a)) * 0.0028, false)
	SKF.shaft(b, [pc + Vector3(0.016, 0.08 * pk, 0.014), top + Vector3(0.006, -0.012, 0.004), top + Vector3(0.0, 0.004, -0.006)], Vector3.RIGHT,
			func(_tt: float) -> float: return 0.0026, 5, 1.0, 6)
	# the drawstring's two loose ends with a bead each
	for e: float in [-1.0, 1.0]:
		var r0 := pc + Vector3(0.012 * e, 0.078 * pk, 0.019 * pk)
		var r1 := r0 + Vector3(0.008 * e, -0.03, 0.012)
		SKF.shaft(b, [r0, r0.lerp(r1, 0.5) + Vector3(0, 0, 0.004), r1], Vector3.RIGHT, func(_tt: float) -> float: return 0.0022, 5, 1.0, 5)
		b.paint(_col("ember"), P_EMBER)
		SKF.knob(b, r1, Vector3(0.0045, 0.0045, 0.0045), Basis(), 4, 6)
		b.paint(_col("leather_light"), P_LEATHER)
	# the coins: one standing up in its mouth, one tipping out over the lip
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	var coin := func(c: Vector3, nrm: Vector3) -> void:
		_lathe(b, c - nrm.normalized() * 0.0016, nrm, [Vector2(0.0, 0.0), Vector2(0.0155, 0.0), Vector2(0.0155, 0.0032), Vector2(0.0, 0.0032)], 16, true)
	coin.call(pc + Vector3(0.004, 0.098 * pk + 0.004, -0.002), Vector3(0.2, 0.2, 1.0))
	coin.call(pc + Vector3(-0.016, 0.094 * pk, 0.027 * pk), Vector3(-0.45, 0.5, 0.75))
	# the dagger strapped to the outside of his right thigh bone (rigid on it): a sheath with an iron chape, two straps
	# round bone and sheath, the hilt up by his hip
	# (on the front-outside of the bone, its flat facing out that way, so it reads from the front and the side alike)
	b.use(["upperleg.r"])
	var o := Vector3(-0.45, 0.0, 0.89).normalized()
	var fem_r := 0.021 * float(OPTS["bulk"])
	var st := _femur_r(1.06) + o * (fem_r + 0.0135)
	var sb := _femur_r(0.835) + o * (fem_r + 0.0115)
	var down := (sb - st).normalized()
	b.paint(_col("leather"), P_LEATHER)
	var sh_r := func(t: float) -> float: return 0.021 * (1.0 - 0.5 * pow(t, 1.8))
	SKF.shaft(b, [st, st.lerp(sb, 0.5), sb], o, sh_r, 10, 0.42, 10)
	b.paint(Color(1, 1, 1, 1), P_IRON)
	SKF.shaft(b, [st - down * 0.004, st + down * 0.018], o, func(_t: float) -> float: return 0.0225, 10, 0.46, 2)
	SKF.shaft(b, [sb - down * 0.038, sb + down * 0.004], o, func(t: float) -> float: return 0.0122 * (1.0 - t * 0.75) + 0.0015, 10, 0.48, 4)
	SKF.knob(b, sb + down * 0.004, Vector3(0.0048, 0.0048, 0.0048), Basis(), 4, 6)
	_knife(b, st - down * (0.058 + 0.004), down, o, 0.0, 0.058, 1.3)
	# two straps round bone and sheath together (the hull of the two, a hand's width apart)
	var sd := down.cross(o).normalized()
	for yy: float in [1.0, 0.905]:
		var sc := st.lerp(sb, (st.y - yy) / (st.y - sb.y))
		var fc := _femur_r(yy)
		var loop := []
		for j in 33:
			var d := Vector3(cos(TAU * j / 32.0), 0.0, sin(TAU * j / 32.0))
			# the support of each (the bone a circle, the sheath a flat ellipse) in direction d: the farther one
			var pf := fc + d * (fem_r + 0.0032)
			var ra := 0.021 * (1.0 - 0.5 * pow((st.y - yy) / (st.y - sb.y), 1.8)) + 0.0032
			var rb := ra * 0.42 + 0.0012
			var ds := d.dot(sd)
			var dn := d.dot(o)
			var den := sqrt(ra * ra * ds * ds + rb * rb * dn * dn) + 1e-6
			var ps := sc + (sd * ra * ra * ds + o * rb * rb * dn) / den
			loop.append(pf if pf.dot(d) > ps.dot(d) else ps)
		b.paint(_col("leather_dark"), P_LEATHER)
		b.group()
		b.sweep(loop, Vector3.UP, 6, func(_i: int, j: int) -> Vector2:
			var a := TAU * j / 6.0
			return Vector2(cos(a) * 0.0024, sin(a) * 0.0075), false)
		b.paint(Color(1, 1, 1, 1), P_IRON)
		SKF.knob(b, sc + o * (0.021 * 0.42 + 0.005) + Vector3(0, 0, 0), Vector3(0.0052, 0.0085, 0.0035), Basis(Vector3.UP, atan2(o.x, o.z)), 4, 6)
	# spiked leather cuffs above his ankles (rigid on the shins), an ember seam round each
	for side: float in [-1.0, 1.0]:
		var m := Vector3(side, 1, 1)
		b.use(["lowerleg.l" if side > 0.0 else "lowerleg.r"])
		var cen := Vector3(0.154, 0.0, -0.057)
		var cr := []
		for i in 4:
			var y := lerpf(0.19, 0.262, float(i) / 3.0)
			var ring := []
			var k := 1.0 + 0.06 * float(i) / 3.0
			for j in 14:
				var a := TAU * j / 14.0
				ring.append((cen + Vector3(sin(a) * 0.04 * k, y, cos(a) * 0.036 * k)) * m)
			cr.append(ring)
		b.paint(_col("leather"), P_LEATHER)
		b.group()
		b.tube(cr, false)
		for e in 2:
			var y := 0.19 if e == 0 else 0.262
			var k := 1.0 if e == 0 else 1.06
			var loop := []
			for j in 25:
				var a := TAU * j / 24.0
				loop.append((cen + Vector3(sin(a) * 0.04 * k, y, cos(a) * 0.036 * k)) * m)
			b.paint(_col("leather_dark") if e == 0 else _col("ember"), P_LEATHER if e == 0 else P_EMBER)
			b.group()
			b.sweep(loop, Vector3.UP, 6, func(_i: int, j: int) -> Vector2:
				var a := TAU * j / 6.0
				return Vector2(cos(a), sin(a)) * (0.0042 if e == 0 else 0.0026), false)
		b.paint(Color(1, 1, 1, 1), P_IRON)
		for k in 3:
			var a := (0.5 + k * 0.5) * PI * 0.5 + (0.0 if side > 0.0 else 0.0)
			var d := Vector3(sin(a), 0.0, cos(a))
			var root := cen + Vector3(sin(a) * 0.041, 0.226, cos(a) * 0.037)
			SKF.shaft(b, [root * m, (root + d * 0.016 + Vector3(0, -0.004, 0)) * m, (root + d * 0.028 + Vector3(0, -0.012, 0)) * m],
					Vector3.UP, func(t: float) -> float: return 0.0068 * (1.0 - t) + 0.0006, 6, 1.0, 5)
	var mm := b.commit()
	_cache["belt"] = mm
	return mm


# The belt's buckle: a little gold skull, embers in its sockets, at c facing his front, s across.
static func _skull_buckle(b, c: Vector3, s: float) -> void:
	# a flattened skull (a buckle is a plate, not a ball), cheekbones, a squared jaw, two little horns
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	SKF.knob(b, c, Vector3(0.5, 0.46, 0.2) * s, Basis(), 7, 12)
	for sx: float in [-1.0, 1.0]:
		SKF.knob(b, c + Vector3(sx * 0.27, -0.2, 0.04) * s, Vector3(0.17, 0.13, 0.15) * s, Basis(), 4, 6)
	SKF.knob(b, c + Vector3(0, -0.4, 0.02) * s, Vector3(0.3, 0.17, 0.15) * s, Basis(), 5, 9, 0.6)
	for sx: float in [-1.0, 1.0]:
		var r0 := c + Vector3(sx * 0.36, 0.22, -0.02) * s
		SKF.shaft(b, [r0, r0 + Vector3(sx * 0.2, 0.18, 0.02) * s, r0 + Vector3(sx * 0.2, 0.44, 0.03) * s], Vector3.BACK,
				func(t: float) -> float: return 0.1 * s * (1.0 - t) + 0.01 * s, 6, 1.0, 6)
	# the sockets: ember eyes set in soot, a dark nose, a row of teeth cut into the jaw
	b.paint(Color(0.1, 0.04, 0.02, 1), P_IRON)
	for sx: float in [-1.0, 1.0]:
		SKF.knob(b, c + Vector3(sx * 0.19, -0.03, 0.16) * s, Vector3(0.15, 0.14, 0.06) * s, Basis(), 4, 7)
	SKF.knob(b, c + Vector3(0, -0.22, 0.17) * s, Vector3(0.06, 0.07, 0.04) * s, Basis(), 3, 5)
	SKF.knob(b, c + Vector3(0, -0.4, 0.16) * s, Vector3(0.2, 0.022, 0.03) * s, Basis(), 3, 6)
	b.paint(_col("ember"), P_EMBER)
	for sx: float in [-1.0, 1.0]:
		SKF.knob(b, c + Vector3(sx * 0.19, -0.03, 0.2) * s, Vector3(0.085, 0.085, 0.05) * s, Basis(), 4, 6)


# The crimson sash under the belt (showing below it), knotted at his left hip, two tails hanging outside his thigh (on
# their own sway bone), gold stripes down their edges.
static func _sash_mesh() -> ArrayMesh:
	if _cache.has("sash"):
		return _cache["sash"]
	var b := K.Bag.new()
	b.use(["hips"])
	var path := []
	var n := 56
	for i in n + 1:
		var a := TAU * i / n
		var e := _belt_at(a, -0.0015, -0.016)
		path.append(e[0])
	b.paint(_col("sash", 0.9), P_SASH)
	b.group()
	b.sweep(path, Vector3.UP, 8, func(i: int, j: int) -> Vector2:
		var a := TAU * (j + 0.5) / 8.0
		var ripple := 1.0 + 0.12 * sin(i * 1.3)
		var q := Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.4) * 0.0062, signf(sin(a)) * pow(absf(sin(a)), 0.4) * 0.03 * ripple)
		return q, false)
	var knot: Vector3 = _pivot("skr.sash")
	b.paint(_col("sash", 0.85), P_SASH)
	SKF.knob(b, knot, Vector3(0.017, 0.02, 0.022), Basis(Vector3.FORWARD, 0.3), 6, 9)
	for t in 2:
		b.use([_standin("skr.sash")])
		var spine := []
		var nrms := []
		var L := 0.3 if t == 0 else 0.22
		for i in 9:
			var u := float(i) / 8.0
			spine.append(knot + Vector3(0.008 + 0.014 * u + 0.004 * t, -0.012 - L * u, (0.014 if t == 0 else -0.016) - 0.018 * u + 0.006 * sin(u * 4.0 + t)))
			nrms.append(Vector3(1.0, 0.0, 0.15 - 0.3 * t).normalized())
		b.paint(_col("sash", 0.95), P_SASH)
		_strip(b, spine, nrms, func(tt: float) -> float: return lerpf(0.02, 0.027, tt), 5.1 + t * 1.9, 1.0, 5)
	var m := b.commit()
	_cache["sash"] = m
	return m


# ================================================================ the material

static func material(two_sided: bool, bare: bool) -> ShaderMaterial:
	var sp := _spots(bare)
	var params := {"sigil_c": sp["sigil"], "sigil_k": 0.8 if bare else 1.0, "knife_at": sp["knife"][0], "dots": 1.0 if bare else 0.0}
	return K.material("skrogue2" if two_sided else "skrogue1",
			"shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "") + SHADER, params)


const SHADER := """
uniform vec3 sigil_c = vec3(0.0, 2.33, 0.17);   // the brand's middle on the hood's brow (rest space)
uniform float sigil_k = 1.0;
uniform vec3 knife_at = vec3(0.0, -9.0, 0.0);  // where the knife went in (the cloth charred round it)
uniform float dots = 0.0;                      // the bandana's bone-white dots
varying vec3 rp;
varying float part;
varying vec4 vcol;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 lin(vec3 c) { return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(0.04045, c)); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a; vec2 ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }

// The rogue's brand (skin_details/skeleton_rogue.gd _sigil): a ring, an almond eye, two horns curling up off the ring.
// q in metres on the cloth (x to the viewer's right, y up): the distance to its lines.
float sigil_d(vec2 q) {
	float d = abs(length(q) - 0.026);
	float ex = clamp(q.x, -0.018, 0.018);
	float lid = 0.0105 * (1.0 - (ex * ex) / (0.018 * 0.018));
	float de = abs(q.x) > 0.018 ? length(vec2(abs(q.x) - 0.018, q.y)) : abs(abs(q.y) - lid);
	d = min(d, de);
	for (int s = 0; s < 2; s++) {
		float sd = s == 0 ? -1.0 : 1.0;
		vec2 a = vec2(sd * 0.017, 0.0197);
		vec2 b = vec2(sd * 0.03, 0.035);
		vec2 c = vec2(sd * 0.032, 0.052);
		vec2 e = vec2(sd * 0.023, 0.063);
		d = min(d, min(seg(q, a, b), min(seg(q, b, c), seg(q, c, e))));
	}
	return d;
}

void fragment() {
	vec3 col = lin(vcol.rgb);
	float shade = vcol.a;
	float rough = 0.8;
	float spec = 0.35;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	float fine = n3(rp * 700.0);
	float mid = n3(rp * 160.0);
	float big = n3(rp * 30.0);
	vec3 ember = lin(vec3(1.0, 0.33, 0.07));
	if (part < 0.5 || abs(part - 7.0) < 0.5 || abs(part - 8.0) < 0.5) {
		// wool: a fine twill and a soft mottle
		float twill = 0.5 + 0.5 * sin((rp.x + rp.z) * 1300.0 + rp.y * 1300.0 + fine * 3.0);
		if (abs(part - 7.0) < 0.5) {
			// the scarf: crimson stripes across it
			float s = fract(UV2.x * 5.5);
			float stripe = smoothstep(0.0, 0.03, s) * (1.0 - smoothstep(0.24, 0.27, s));
			col = mix(col, lin(vec3(0.55, 0.1, 0.16)), stripe * 0.9);
		}
		if (abs(part - 8.0) < 0.5 && UV2.y > 0.5) {
			// the sash's tails: gold stripes down their edges
			float e = abs(UV.x * 2.0 - 1.0);
			float g = smoothstep(0.66, 0.7, e) * (1.0 - smoothstep(0.78, 0.82, e));
			col = mix(col, lin(vec3(0.85, 0.62, 0.22)), g);
		}
		col *= 0.8 + 0.16 * mid + 0.1 * twill + 0.08 * big;
		rough = 0.92;
		spec = 0.25;
		if (!FRONT_FACING) {
			col *= 0.45;
			if (part < 0.5) {
				col = lin(vec3(0.17, 0.04, 0.06)) * (0.8 + 0.3 * mid);
			}
		}
		if (part < 0.5 && FRONT_FACING) {
			if (dots > 0.5) {
				// polka dots, each nudged off its cell's middle and some cells left bare, so no rows show
				vec3 g = rp * 44.0;
				vec3 cell = floor(g);
				vec3 f = fract(g) - 0.5 - (vec3(h3(cell), h3(cell + 7.1), h3(cell + 3.3)) - 0.5) * 0.45;
				float r = length(f) - 0.15 - 0.06 * h3(cell + 1.7) + step(h3(cell + 11.0), 0.3);
				col = mix(col, lin(vec3(0.93, 0.88, 0.76)) * (0.85 + 0.15 * mid), 1.0 - smoothstep(-0.03, 0.03, r));
			}
			if (dots < 0.5 && rp.z < -0.02 && rp.y > 1.98) {
				// the hood's back: a seam up its middle, and a patch sewn over a tear low on his right with ember thread
				float sx = abs(rp.x);
				float seam = 1.0 - smoothstep(0.0008, 0.0022, sx);
				col *= 1.0 - 0.35 * seam;
				col *= 1.0 - 0.18 * (1.0 - smoothstep(0.0, 0.006, sx));
				vec2 pq = rp.xy - vec2(-0.072, 2.085);
				pq = mat2(vec2(0.96, 0.28), vec2(-0.28, 0.96)) * pq;
				vec2 pd = abs(pq) - vec2(0.032, 0.026);
				float box = max(pd.x, pd.y);
				if (box < 0.0) {
					col = lin(vec3(0.36, 0.2, 0.14)) * (0.8 + 0.25 * mid + 0.1 * fine);
				}
				float edge = abs(box + 0.0035);
				float along = abs(pd.x) < abs(pd.y) ? pq.y : pq.x;
				float stitch = (1.0 - smoothstep(0.0007, 0.0014, edge)) * step(fract(along * 160.0), 0.55);
				col = mix(col, lin(vec3(1.0, 0.62, 0.3)), stitch);
				emit += ember * stitch * 1.8;
				col *= 1.0 - 0.4 * (1.0 - smoothstep(0.0, 0.0015, abs(box)));
			}
			if (rp.z > sigil_c.z - 0.06) {
				vec2 q = (rp.xy - sigil_c.xy) / sigil_k;
				float d = sigil_d(q);
				float fw = max(fwidth(d), 1e-5);
				float line = 1.0 - smoothstep(0.0019 - fw, 0.0019 + fw, d);
				float pupil = step(abs(q.x), 0.0024 * (1.0 - min(1.0, (q.y / 0.0095) * (q.y / 0.0095)))) * step(abs(q.y), 0.0095);
				line = max(line, pupil);
				float soot = 1.0 - smoothstep(0.002, 0.0065, d);
				col = mix(col, col * 0.22, soot * 0.85);
				col = mix(col, lin(vec3(1.0, 0.62, 0.25)), line);
				emit += ember * line * (2.4 + 0.5 * sin(TIME * 2.3 + rp.y * 70.0));
			}
		}
		if (part < 0.5) {
			// the knife's hole: charred cloth round where it went in, its edge smouldering
			vec3 kv = rp - knife_at;
			float kd = length(kv);
			float jag = 0.015 * (1.0 + 0.6 * (n3(normalize(kv + vec3(1e-5)) * 4.0) - 0.5));
			float hole = 1.0 - smoothstep(jag - 0.0012, jag + 0.0012, kd);
			col = mix(col, col * 0.25, (1.0 - smoothstep(jag, jag * 2.2, kd)) * 0.8);
			col = mix(col, vec3(0.01, 0.006, 0.006), hole);
			emit += ember * exp(-pow(abs((kd - jag) / 0.0016), 2.0)) * (1.4 + 0.4 * sin(TIME * 3.1 + kd * 700.0));
		}
	} else if (part < 1.5) {
		// the hood's rolled trim: dark leather, sewn on with ember thread (the stitches on its outer side)
		col *= 0.8 + 0.25 * mid;
		rough = 0.6;
		spec = 0.4;
		float st = step(fract(UV2.x * 55.0), 0.55) * step(0.025, UV.x) * step(UV.x, 0.1);
		col = mix(col, lin(vec3(1.0, 0.62, 0.3)), st);
		emit += ember * st * 2.0;
	} else if (part < 2.5) {
		// leather: grain, scuffs; a strap's top stitched along both edges
		col *= 0.78 + 0.3 * mid + 0.08 * fine;
		col *= 0.88 + 0.12 * smoothstep(0.3, 0.7, big);
		rough = 0.62;
		spec = 0.38;
		if (UV2.y > 0.5) {
			float acr = (UV.x - 0.125) / 0.125;
			float on_top = step(0.0, acr) * step(acr, 1.0);
			float line = (1.0 - smoothstep(0.035, 0.07, abs(acr - 0.17))) + (1.0 - smoothstep(0.035, 0.07, abs(acr - 0.83)));
			float dash = step(fract(UV2.x * 70.0), 0.6);
			col = mix(col, lin(vec3(0.82, 0.7, 0.5)), on_top * line * dash);
		}
	} else if (part < 3.5) {
		// rusty iron
		col = lin(vec3(0.25, 0.21, 0.2)) * col * (0.8 + 0.4 * mid);
		float rust = smoothstep(0.5, 0.78, n3(rp * 90.0) * 0.7 + fine * 0.3);
		col = mix(col, lin(vec3(0.42, 0.2, 0.09)), rust * 0.75);
		metal = 0.55 * (1.0 - rust);
		rough = mix(0.42, 0.9, rust);
		spec = 0.5;
	} else if (part < 4.5) {
		// bright steel
		col = lin(vec3(0.8, 0.82, 0.86)) * (0.86 + 0.14 * mid);
		metal = 0.72;
		rough = 0.2 + 0.12 * fine;
		spec = 0.6;
	} else if (part < 5.5) {
		// gold
		col = lin(vec3(0.92, 0.66, 0.24)) * (0.86 + 0.2 * mid);
		metal = 0.5;
		rough = 0.27;
		spec = 0.6;
		emit += col * 0.05;
	} else {
		// embers: hot, the fire moving in them
		float fl = n3(rp * 120.0 + vec3(0.0, -TIME * 1.4, TIME * 0.5));
		vec3 e = col * (0.75 + 0.45 * fl);
		col = e * 0.3;
		emit += e * (2.6 + 0.6 * sin(TIME * 3.0 + rp.y * 60.0));
		rough = 0.4;
	}
	ALBEDO = col * shade;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = emit;
}
"""
