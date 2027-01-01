# Krampus (Ted, Dec 6: the seasonal pair's demon, with the Tree-topper angel). Built from scratch on the tall body,
# from the concept Ted picked ("K5", tools/previews/concepts/demon_krampus_imp_s433.png, reference only): a long red
# coat trimmed in thick fur, a candy-cane scarf, brown shaggy fur, big curling horns, long pointed ears, glowing red
# eyes, a wide toothy grin, a long beard and clawed feet. Ted: "Maybe make the staff a little more substantial and
# 'christmas-wicked' looking": a thick, gnarled black staff wound with a candy-striped ribbon, turning into a cracked
# candy-cane hook, a birch bundle tied on with a red bow, holly, and a jingle bell hanging from the hook.
#
# Built like treetopper.gd: model space at rest (tall_kit.gd), skinned by the Bag, one shader (SHADER) painting every
# part from its rest position, part id and UVs. The staff is rigid in his right fist (K.hang on hand.r).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")
const DT = preload("res://scripts/tall/demon_tail.gd")
const MOUTH_ROLES := ["demon"]   # whose jaw drops now and then standing about (Ted, Dec 6: the demons' mouths)
const NAME := "Krampus"
const LABEL := "Krampus"
const ROLE := "demon"
const CROWN := "horns_krampus"
const CROWN_LABEL := "Krampus' Horns"

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"fur": "#4a3426", "fur_dark": "#1f150e", "fur_light": "#8f7056",
	"trim": "#a48c72", "trim_dark": "#5a4634",
	"face": "#857269", "muzzle": "#b4a398", "brows": "#e6dfd3", "nose": "#b65a58", "beard": "#6a5a50",
	"eye": "#ff2a0c", "eye_hot": "#ffd27a", "lips": "#4e1010", "teeth": "#e2d2a0", "mouth": "#260404",
	"coat": "#a8141c", "coat_dark": "#560a0e", "lining": "#34090b",
	"horn": "#55392a", "horn_tip": "#9c8064", "claw": "#1b1715",
	"candy_red": "#d0121e", "candy_white": "#f7f3ec",
	"wood": "#1d1611", "ember": "#ff3a10",
	"birch": "#e6e0d4", "birch_dark": "#2a2420",
	"ribbon": "#b80f1a", "holly": "#1c4a27", "berry": "#d01422", "gold": "#d9a640",
}

# Part ids (CUSTOM0.w)
const P_FUR := 0.0
const P_FACE := 1.0
const P_COAT := 2.0
const P_TRIM := 3.0
const P_HORN := 4.0
const P_CLAW := 5.0
const P_CANDY := 6.0
const P_EAR := 7.0
const P_WOOD := 8.0
const P_BIRCH := 9.0
const P_RIBBON := 10.0
const P_HOLLY := 11.0
const P_BERRY := 12.0
const P_GOLD := 13.0
const P_BEARD := 14.0

# His crouch (TallRig.crouch; the tall body's default bends the thighs 40 degrees): a shallower, hunched stalk, so
# the knees come forward through the coat's opening instead of hauling the skirt up with them. The hips sink as far as
# the bent legs shorten (thigh 0.567 at 30 degrees, shin 0.463 at 22: 1.03 -> 0.92), feet flat.
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -30.0], "upperleg.r": [Vector3.RIGHT, -30.0],
		"lowerleg.l": [Vector3.RIGHT, 52.0], "lowerleg.r": [Vector3.RIGHT, 52.0],
		"foot.l": [Vector3.RIGHT, -22.0], "foot.r": [Vector3.RIGHT, -22.0],
		"spine": [Vector3.RIGHT, 16.0], "chest": [Vector3.RIGHT, 9.0], "head": [Vector3.RIGHT, -18.0],
	},
	"drop": 0.11,
}

# How much of the animations' leg swing he keeps, standing and crouched (gown_modifier.gd).
const LEG_SWING := {
	"keep": {"upperleg.l": 0.86, "upperleg.r": 0.86, "lowerleg.l": 0.84, "lowerleg.r": 0.84},
	"crouched": {"upperleg.l": 0.55, "upperleg.r": 0.55, "lowerleg.l": 0.7, "lowerleg.r": 0.7},
}

const HEAD_C := Vector3(0.0, 2.135, 0.03)
const HEAD_R := Vector3(0.12, 0.15, 0.135)
const ARM_Y := 1.821
const ARM_Z := -0.005

# The staff in his right fist. At rest the arm points out to his right; GRIP_DIR is the direction (at rest) that the
# idle animation turns straight up (measured off the tall rig's hand.r: tools/_hand_probe.gd), so the staff stands
# upright beside him while he idles and swings with his arm as he walks and runs.
const GRIP := Vector3(-1.035, 1.792, 0.0)
const GRIP_DIR := Vector3(0.913, -0.395, -0.1)
# (Dec 6: in the Throw the staff's top went through his chest.) The staff turned in his fist this much (degrees, Euler
# YXZ, about the grip, at rest): it leans out about 15 degrees as he idles, and the throw's wind-up swings it past him
# instead of through him (tools/_krampus_staff.gd: the staff's depth inside him over Throw, Cheer, Interact... fell
# from about 1300 to 30, with nothing new in the idle, walk or run).
const STAFF_TURN := Vector3(-20.0, -6.0, 12.0)


static func _staff_turn() -> Basis:
	return Basis.from_euler(STAFF_TURN * PI / 180.0)
const STAFF_R := 0.038

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

# Sara, Dec 13: "All demons should have tails." A long devil's tail of the same brown shaggy fur as his legs, out through a slit in the back of his coat
# at the belt, swinging clear behind the coat's skirt, a big dark shaggy tuft on its end.
const DEMON_TAIL := {
	"pts": [Vector3(0, 1.22, -0.155), Vector3(0, 1.2, -0.27), Vector3(0.02, 1.11, -0.4), Vector3(0.06, 0.97, -0.52), Vector3(0.13, 0.85, -0.6), Vector3(0.21, 0.8, -0.64), Vector3(0.28, 0.84, -0.65), Vector3(0.32, 0.93, -0.62)],
	"r": [[0.0, 0.038], [0.15, 0.03], [0.8, 0.02], [1.0, 0.018]],
	"sides": 9,
	"n": 40,
	"part": DT.P_FUR,
	"col": "#4a3426",
	"col2": "#3a281c",
	"grad": [0.3, 1.0],
	"tip": ["tuft", 0.16, "#24180f", DT.P_FUR],
	"locks": [26, 0.08, 0.86, 0.05, "#3a281c", DT.P_FUR],
}


static func add(sk: Skeleton3D, slot: String, _role: String, _skin_hex: String) -> void:
	var tail := DT.Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var m := material(false)
	var two := material(true)
	var panels := CoatPanels.ensure_bones(sk)   # (before the first K.put makes the skin)
	match slot:
		"head":
			var face_mat := m
			var hair_mat := two
			if _role in MOUTH_ROLES:
				# standing about his jaw drops now and then (scripts/mouth_rig.gd sets `mouth_open`): his own copies of
				# the face's and the beard's materials, so no one else's mouth moves with his (the shader is shared)
				face_mat = _own(m)
				hair_mat = _own(two)
				MouthRig.mouth_material(sk, face_mat)
				MouthRig.mouth_material(sk, hair_mat)
			K.put(sk, "Krampus_Head", _head_mesh(), face_mat)
			K.put(sk, "Krampus_Hair", _hair_mesh(), hair_mat)
		"upper":
			K.put(sk, "Krampus_Body", _body_mesh(), m)
			K.put(sk, "Krampus_Coat", CoatPanels.remapped(_coat_mesh(), sk, panels), two)
			K.put(sk, "Krampus_Hands", _hands_mesh(), m)
			K.hang(sk, "hand.r", "Staff", _staff_mesh(), two)
			if panels:
				var cp := CoatPanels.new()
				cp.name = "CoatPanels"
				sk.add_child(cp)
		"lower":
			DT.put(sk, "Krampus_Tail", DEMON_TAIL, tail)
			K.put(sk, "Krampus_Legs", _legs_mesh(), two)
			# (the long coat shortens his stride a little, and a sneak's a lot: scripts/tall/gown_modifier.gd, the
			# Tree-topper's, before the rig's crouch; character_rig paces the feet with it)
			var swing: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			swing.name = "CoatStride"
			swing.keep = LEG_SWING["keep"]
			swing.crouched = LEG_SWING["crouched"]
			sk.add_child(swing)


# ---------------- the coat's panels: bone-driven ----------------

# (Ted, Dec 6: the fur trim "looks very static while everything else moves", and the trousers poked through the coat.)
# The skirt below the waist hangs from four panels, front and back on each side, each a helper bone added to the
# skeleton (children of the hips, at rest exactly on them, so without this node the coat just follows the hips as it
# always did). Every frame, after the animation and the crouch, this turns each panel about its hip joint after the
# thigh on its side: a front panel goes with the thigh fully as the knee comes forward (the knee pushes it) and only a
# little as it swings back; a back panel the other way round; both go out with a leg that swings wide. On top of that
# each panel is a loose spring: pushed forward and let go it swings on past and settles back, the hem swings back when
# he sets off and forward when he stops, out a little as he turns, and stirs gently while he stands about. The spring
# may only carry a panel further out from the leg than the leg itself puts it, never in through it. The fur trim on
# the front edges rides the front panels, so it swings with the coat and the legs.
class CoatPanels extends SkeletonModifier3D:
	const BONES := ["coat.fl", "coat.fr", "coat.bl", "coat.br"]
	# in the meshes (tall_kit's Bag only knows the Knight's bones) the panels are written as these IK helpers, which
	# nothing is skinned to, and swapped for the real panel bones (or the hips) when the coat is put on a skeleton
	const STANDINS := ["kneeIK.l", "kneeIK.r", "elbowIK.l", "elbowIK.r"]
	const STIFF := 115.0           # spring: about 1.7 swings a second
	const DAMP := 6.0              # (underdamped: a swing and a smaller one back)
	const SHOVE := 0.013           # radians of swing per m/s2 of his acceleration (the hem trails behind)
	const MOST := 0.4              # the most the spring adds, radians

	var _b := []                   # panel bone indices
	var _hips := -1
	var _legs := []                # [upperleg, lowerleg] indices, left and right
	var _th := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]   # spring angles (pitch forward, roll out)
	var _om := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var _t := 0.0
	var _ph := 0.0
	var _last := Vector3.ZERO
	var _vel := Vector3.ZERO
	var _acc := Vector3.ZERO
	var _yaw := 0.0
	var _spin := 0.0
	var _known := false
	var _ordered := false

	# Adds the panel bones (once; false if the skin was made already without them: the coat then just follows the hips).
	static func ensure_bones(sk: Skeleton3D) -> bool:
		if sk.find_bone(BONES[0]) >= 0:
			return true
		if sk.has_meta("tall_skin"):
			return false
		var hips := sk.find_bone("hips")
		if hips < 0:
			return false
		for n in BONES:
			var i := sk.add_bone(n)
			sk.set_bone_parent(i, hips)
			sk.set_bone_rest(i, Transform3D.IDENTITY)
			sk.reset_bone_pose(i)
		return true

	# The coat mesh with its stand-in bones swapped for the panels (or for the hips).
	static func remapped(mesh: ArrayMesh, sk: Skeleton3D, panels: bool) -> ArrayMesh:
		var key := "panels" if panels else "hips"
		if mesh.has_meta(key):
			return mesh.get_meta(key)
		var swap := {}
		for i in 4:
			swap[K.bone_index(STANDINS[i])] = sk.find_bone(BONES[i]) if panels else K.bone_index("hips")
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

	# How far each panel goes with the legs (no spring): [pitch forward, roll out] for fl, fr, bl, br, from the hips'
	# and legs' poses (skeleton space).
	# legs: [upperleg, lowerleg, foot] poses for each side. (A back panel also minds the heel: as the knee bends behind
	# him the calf and foot swing back past the line of the thigh, and the heel kicks the coat's back out. A front panel only lifts so far: past that the
	# knee comes on out through the coat's opening.)
	static func follow(hips_gp: Transform3D, hips_rest: Transform3D, legs: Array) -> Array:
		var hm := (hips_gp * hips_rest.affine_inverse()).basis.inverse()
		var out := []
		out.resize(4)
		for s in 2:
			var side := 1.0 if s == 0 else -1.0
			var hip: Vector3 = (legs[s][0] as Transform3D).origin
			var knee: Vector3 = (legs[s][1] as Transform3D).origin
			var d: Vector3 = (hm * (knee - hip)).normalized()
			var c: Vector3 = hm * ((legs[s][2] as Transform3D).origin - hip)
			var pitch := atan2(d.z, -d.y) - 0.035          # (the thigh leans 2 degrees forward at rest)
			var calf := atan2(c.z, -c.y) + 0.062 - 0.03   # (the heel: less its lean at rest, and a little to spare)
			var roll := asin(clampf(d.x * side, -1.0, 1.0))
			var ro := maxf(roll, 0.0) * 0.9 + minf(roll, 0.0) * 0.4
			out[s] = Vector2(minf(maxf(pitch, 0.0) * 0.97, 0.85) + minf(pitch, 0.0) * 0.12, ro)                      # front
			out[s + 2] = Vector2(maxf(minf(minf(pitch, calf), 0.0) * 1.02, -0.95) + maxf(pitch, 0.0) * 0.12, ro)     # back
		return out

	# A panel's pose (its local transform under the hips) turned [pitch, roll] about its hip joint.
	static func turn(i: int, a: Vector2, hips_rest: Transform3D, pivot: Vector3) -> Transform3D:
		var side := 1.0 if i % 2 == 0 else -1.0
		var b := Basis(Vector3.BACK, a.y * side) * Basis(Vector3.RIGHT, -a.x)
		var p := hips_rest.affine_inverse() * pivot
		return Transform3D(b, p - b * p)

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if not _ordered:
			# (after the crouch and anything else that bends the legs: the rig adds those after the body is built)
			_ordered = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _b.is_empty():
			for n in BONES:
				_b.append(sk.find_bone(n))
			_hips = sk.find_bone("hips")
			for s in ["l", "r"]:
				_legs.append([sk.find_bone("upperleg." + s), sk.find_bone("lowerleg." + s), sk.find_bone("foot." + s)])
			_ph = float(get_instance_id() % 1000) * 0.37
		if _b.has(-1) or _hips < 0 or _legs[0].has(-1) or _legs[1].has(-1):
			return
		var dt := clampf(delta, 0.0, 1.0 / 20.0)
		_t += dt
		var hips_rest := sk.get_bone_global_rest(_hips)
		var legs := []
		for l in _legs:
			legs.append([sk.get_bone_global_pose(l[0]), sk.get_bone_global_pose(l[1]), sk.get_bone_global_pose(l[2])])
		var fol := follow(sk.get_bone_global_pose(_hips), hips_rest, legs)
		# his own motion in the world, in his own frame (smoothed: other players' bodies move in steps)
		var g := sk.global_transform
		var at := g * sk.get_bone_global_pose(_hips).origin
		var yaw := g.basis.get_euler().y
		var shove := Vector3.ZERO
		if _known and dt > 0.0:
			var v := (at - _last) / dt
			var nv := _vel.lerp(v, 1.0 - exp(-dt * 10.0))
			_acc = _acc.lerp((nv - _vel) / dt, 1.0 - exp(-dt * 8.0))
			_vel = nv
			_spin = lerpf(_spin, wrapf(yaw - _yaw, -PI, PI) / dt, 1.0 - exp(-dt * 6.0))
			shove = g.basis.orthonormalized().inverse() * _acc
			if not shove.is_finite() or shove.length() > 60.0:
				shove = Vector3.ZERO
		_known = true
		_last = at
		_yaw = yaw
		for i in 4:
			var side := 1.0 if i % 2 == 0 else -1.0
			var front := i < 2
			var f: Vector2 = fol[i]
			var stir := Vector2(0.03 * sin(_t * 1.15 + _ph + i * 1.7) + 0.012 * sin(_t * 2.3 + i), 0.02 * sin(_t * 0.9 + _ph * 1.3 + i * 2.1))
			var push := Vector2(-shove.z, -shove.x * side) * SHOVE + Vector2(0.0, absf(_spin) * 0.04)
			var aim := f + (stir + push).clamp(Vector2(-MOST, -MOST), Vector2(MOST, MOST))
			var th: Vector2 = _th[i]
			var om: Vector2 = _om[i]
			om += (STIFF * (aim - th) - DAMP * om) * dt
			th += om * dt
			th = th.clamp(f - Vector2(MOST, MOST), f + Vector2(MOST, MOST))
			_th[i] = th
			_om[i] = om
			var a := Vector2(maxf(th.x, f.x) if front else minf(th.x, f.x), maxf(th.y, f.y))
			var t := turn(i, a, hips_rest, sk.get_bone_global_rest(_legs[i % 2][0]).origin)
			sk.set_bone_pose_position(_b[i], t.origin)
			sk.set_bone_pose_rotation(_b[i], t.basis.get_rotation_quaternion())


# His head's points in head-bone space (horns and halos sit on it).
static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for mesh in [_head_mesh(), _cap_mesh()]:
		for p: Vector3 in (mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache["hull"] = out
	return out


static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


# A closed surface round `c`, rows and columns closest together at the front (the face).
static func _shell(b, c: Vector3, lat: int, lon: int, surf: Callable) -> void:
	var rows := []
	for i in lat + 1:
		var w := -1.0 + 2.0 * i / lat
		var th := PI * 0.5 + PI * 0.5 * signf(w) * pow(absf(w), 1.25)
		var row := []
		for j in lon:
			var u := -1.0 + 2.0 * j / lon
			var ph := PI * signf(u) * pow(absf(u), 1.5)
			row.append(c + surf.call(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, true)


# A cone of shaggy fur hanging round an axis, top centre c0 to bottom centre c1, elliptical radii r0 at the top and r1
# at the bottom (x across, y front to back), its lower edge in ragged points. Painted with alpha 0.5: the shader
# lightens the fur toward UV.y = 1 (the points).
static func _fringe(b, c0: Vector3, c1: Vector3, r0: Vector2, r1: Vector2, n: int, jag: float, seed: float, a0 := 0.0, a1 := TAU) -> void:
	var whole := a1 - a0 > TAU - 0.001
	var t := (c1 - c0).normalized()
	var ax := (Vector3.RIGHT - t * t.dot(Vector3.RIGHT)).normalized()
	if ax.length_squared() < 0.5:
		ax = (Vector3.FORWARD - t * t.dot(Vector3.FORWARD)).normalized()
	var az := ax.cross(t).normalized()
	if az.dot(Vector3.BACK) < 0.0:
		az = -az
	var rings := []
	for k in 3:
		var f := float(k) / 2.0
		var ring := []
		for j in (n if whole else n + 1):
			var a := a0 + (a1 - a0) * j / n
			var r := r0.lerp(r1, f)
			var bulge := 1.0 + 0.08 * sin(PI * f)
			var p := c0.lerp(c1, f) + (ax * cos(a) * r.x + az * sin(a) * r.y) * bulge
			if k == 2:
				# points of different lengths, every other one long
				var long: float = 0.55 + 0.45 * K.hash1(seed + j * 1.37) if j % 2 == 0 else 0.1 * K.hash1(seed + j * 2.1)
				p += t * jag * long
				p += (ax * cos(a) + az * sin(a)) * jag * 0.25 * long
			ring.append(p)
		rings.append(ring)
	if whole:
		b.tube(rings, false)
	else:
		var mid := (c0 + c1) * 0.5
		b.grid(rings, func(p: Vector3) -> Vector3: return (p - mid) - t * (p - mid).dot(t), false)


# A thick fluffy tube along a path (fur trim, cuffs): radius r(t), tufted.
static func _fur_tube(b, path: Array, up0: Vector3, sides: int, r: Callable, tuft: float, seed: float, caps := true) -> void:
	var cnt := path.size()
	b.sweep(path, up0, sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / maxf(cnt - 1, 1)
		var a := TAU * j / sides
		var rr: float = r.call(t)
		var tf := tuft * (pow(K.noise2(i * 0.8 + seed, j * 1.7 + seed * 3.0), 2.0) * 1.6 + 0.25 * sin(j * 2.7 + i * 1.9 + seed))
		return Vector2(cos(a), sin(a)) * rr * (1.0 + tf), caps)


# ---------------- the head ----------------

# The lower jaw (Dec 7, note S6: the chins "look like they are missing their lower jaw"): his own, a goat-demon's,
# joined onto the face (_face_r) along each ray from HEAD_C as tall_head_m.gd's man's jaw is (read its notes): a long,
# heavy jaw squared at the angles under his ears (gonial angle 90 + JAW_MP + JAW_RT, 114 by design, about 120 measured off the side outline), drawing in
# to a broad, blunt chin that juts a little under his lower teeth (a hint of an underbite: the goat in him), bare between
# the grin and the beard, which now grows from under it (_beard_line).
const JAW_G := Vector2(-0.02, -0.1)        # the angle of the jaw in profile (z, y from HEAD_C)
const JAW_MP := 22.0
const JAW_RT := 2.0
const JAW_W := 0.1
const POG := Vector2(0.114, -0.122)        # the chin's most forward point; above it the jaw's front stands nearly
                                           # upright under the lower teeth (they are painted there, lower still as
                                           # the mouth opens: a front that leaned back hid them, seen edge-on)
const JAW_U := [[-0.06, 1.0], [-0.02, 1.0], [0.03, 0.85], [0.07, 0.62], [0.1, 0.46], [0.125, 0.36], [0.16, 0.24]]


static func _smax(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return maxf(a, b) + h * h * k * 0.25


# The jaw as a solid (< 0 inside, from HEAD_C), HEAD_C inside it, every part convex (so each ray leaves it once).
static func _jaw_sdf(q: Vector3) -> float:
	var z := q.z
	var y := q.y
	var ax := absf(q.x)
	var mp := deg_to_rad(JAW_MP)
	var rt := deg_to_rad(JAW_RT)
	var d_low := (z - JAW_G.x) * -sin(mp) + (y - JAW_G.y) * -cos(mp)
	var lo := minf(y - POG.y, 0.0)
	var d_front := _smax(z - (POG.x - 14.0 * lo * lo), z - (POG.x + 0.002 - 0.25 * (y - POG.y)), 0.016)
	var zr := JAW_G.x - (y - JAW_G.y) * tan(rt)
	var w := JAW_W * (0.93 + 0.07 * smoothstep(-0.05, -0.1, y)) * lerpf(0.7, 1.0, smoothstep(zr - 0.02, zr + 0.003, z))
	var d_lat := (ax - w * K.curve(JAW_U, z)) * 0.9
	var d := _smax(d_low, d_front, 0.03)
	d = _smax(d, d_lat, 0.012)
	return maxf(maxf(d, y - 0.012), -0.1 - z)


# The head the way `d` points (from HEAD_C): the face (_face_r) with the jaw joined on.
static func _head_r(d: Vector3) -> Vector3:
	var p := _face_r(d)
	# (the face's old receding lower part drawn in, so the jaw shapes it; and the round head's lower sides behind the
	# jaw, so its angle stands out under the ears)
	p *= 1.0 - (0.06 * smoothstep(-0.095, -0.125, p.y) + 0.12 * smoothstep(-0.11, -0.145, p.y)) * smoothstep(-0.05, 0.01, p.z)
	p.x *= 1.0 - 0.16 * smoothstep(-0.05, -0.11, p.y) * smoothstep(0.0, -0.05, p.z)
	var t0 := p.length()
	var u := p / t0
	var lo := 0.0
	var hi := 0.3
	for i in 22:
		var mid := (lo + hi) * 0.5
		if _jaw_sdf(u * mid) < 0.0:
			lo = mid
		else:
			hi = mid
	return u * _smax(t0, (lo + hi) * 0.5, 0.024)


# The face the way `d` points (from HEAD_C): a long goatish face, a heavy brow, a long hooked nose, a wide grin cut
# into a jutting muzzle, high cheeks pushed up by the grin. The eyes, brows and teeth are painted (SHADER face()).
static func _face_r(d: Vector3) -> Vector3:
	var p := Vector3(d.x * HEAD_R.x, d.y * HEAD_R.y * (0.95 if d.y < 0.0 else 1.0), d.z * HEAD_R.z)
	if d.z < 0.0:
		p.z *= 1.06
	var low := smoothstep(0.25, -1.0, d.y)
	var front := smoothstep(-0.3, 0.7, d.z)
	p.x *= 1.0 - 0.35 * low * low * (0.4 + 0.6 * front)
	if d.z > 0.0:
		var f := smoothstep(0.2, 0.75, d.z)
		var x := p.x
		var y := p.y
		var ax := absf(x)
		var z := 0.0
		z += 0.03 * smoothstep(0.1, -0.5, y) * smoothstep(0.1, 0.0, ax - 0.03)                  # the muzzle juts
		z += 0.066 * g2(x, y + 0.03, 0.015, 0.024)                                                # a long nose, hooked
		z += 0.018 * exp(-pow(x / 0.012, 2.0)) * smoothstep(0.05, 0.0, y) * smoothstep(-0.04, -0.005, y)   # its bridge
		z += 0.012 * (g2(x - 0.017, y + 0.04, 0.009, 0.008) + g2(x + 0.017, y + 0.04, 0.009, 0.008))         # nostrils
		var yb := 0.03 + 0.3 * (ax - 0.04)
		z += 0.022 * g2(ax - 0.045, y - yb, 0.035, 0.011)                                        # a heavy, scowling brow
		z -= 0.016 * g2(ax - 0.044, y - 0.01, 0.021, 0.012)                                      # deep sockets
		z += 0.004 * g2(ax - 0.044, y - 0.008, 0.013, 0.007)                                     # the eye in them
		z += 0.016 * g2(ax - 0.068, y + 0.035, 0.028, 0.024)                                     # cheeks, pushed up by the grin
		var dm := y - (-0.078 + 1.5 * x * x)
		z -= 0.008 * exp(-pow(dm / 0.013, 2.0)) * smoothstep(0.09, 0.065, ax)                   # the grin's cut
		z += 0.005 * exp(-pow((dm - 0.02) / 0.008, 2.0)) * smoothstep(0.08, 0.05, ax)           # upper lip
		# (the chin is the jaw's: _jaw_sdf)
		p.z += z * f
	return p


static func _surface(x: float, y: float) -> Vector3:
	var d := Vector3(x / HEAD_R.x, y / HEAD_R.y, 0.0)
	d.z = sqrt(maxf(0.05, 1.0 - d.x * d.x - d.y * d.y))
	return HEAD_C + _head_r(d.normalized())


static func _head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(PALETTE["face"]), P_FACE)
	_shell(b, HEAD_C, 48, 72, _head_r)
	# a thick neck, all but hidden by the beard and collar
	b.group()
	b.use(["chest", "head"])
	b.paint(Color(PALETTE["fur"]), P_FUR)
	var rings := []
	for i in 7:
		var t := float(i) / 6.0
		var y := lerpf(1.84, 2.06, t)
		var r := lerpf(0.09, 0.075, t)
		var ring := []
		for j in 18:
			var a := TAU * j / 18.0
			ring.append(Vector3(cos(a) * r, y, sin(a) * r * 1.05 + 0.01))
		rings.append(ring)
	b.tube(rings, false)
	_cache["head"] = b.commit()
	return _cache["head"]


# ---------------- hair, ears, beard ----------------

# Shaggy hair over the crown and the back of the head, down to the collar; a low, ragged hairline on the forehead.
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_r(d)
	var line := lerpf(-0.12, 0.098 - 1.2 * p.x * p.x, smoothstep(0.1, 0.6, d.z))
	line += 0.006 * sin(atan2(p.x, p.z) * 23.0) + 0.004 * sin(atan2(p.x, p.z) * 41.0)
	var m := smoothstep(line - 0.006, line + 0.012, p.y)
	var tuft := pow(K.noise2(atan2(p.x, p.z) * 6.0, p.y * 30.0), 2.0)
	var vol := (0.014 + 0.03 * tuft) * smoothstep(line, line + 0.04, p.y) + 0.006
	# (under the skin it lies 12 mm in; round the jaw a good deal deeper (Dec 7), or the jaw's turn as he opens his mouth
	# uncovers it in front of the chin)
	var sunk := -0.012 - 0.05 * smoothstep(-0.04, -0.075, p.y) * smoothstep(0.0, 0.4, d.z)
	return p + d * lerpf(sunk, vol, m)


static func _cap_mesh() -> ArrayMesh:
	if _cache.has("cap"):
		return _cache["cap"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(PALETTE["fur"], 1.0), P_FUR)
	_shell(b, HEAD_C, 40, 64, _cap_r)
	_cache["cap"] = b.commit()
	return _cache["cap"]


static func _beard_weights(p: Vector3) -> Dictionary:
	var h := smoothstep(1.9, 2.02, p.y)
	if h > 0.999:
		return {"head": 1.0}
	return {"head": h + 0.0001, "chest": 1.0 - h + 0.0001}


# (Ted, Dec 6: "His beard could use a little refinement", and again: "a real, full, volumetric Krampus beard".) A full
# beard grown from his sideburns, along the jaw and from under his lip, hanging over the collar's ruff and down his
# chest to a ragged, forked point. Three layers, each clump a rounded tapering sweep of its own (no flat cards):
#   the core:     one clumped mass down the middle (in shade: the depth between the clumps)
#   jaw clumps:   rooted on the face along the beard line (the sideburns grow out of the hair at the temples, down the
#                 jaw and into the beard; the middle ones from under the lower lip), each laid down onto the core
#   locks:        hanging over the front of the core from the chin down, the middle ones longest, two of them the fork;
#                 a few thin wisps at the bottom
# Painted as P_BEARD (vertex alpha: 1 the core, 0.8 the moustache, 0.7 clumps, 0.65 wisps): dark brown like his hair up
# by the face, grizzled grey toward the point, grey strands through it all, fine strands along the hair. The top of it
# drops with his jaw (mouth_open, in the vertex shader).
# (Dec 7: it starts under his new chin, which shows bare between the grin and the beard: it was 2.03, 0.112, in front of
# where the chin is now)
const BEARD_SPINE := [Vector3(0.0, 1.985, 0.096), Vector3(0.0, 1.962, 0.198), Vector3(0.0, 1.9, 0.26), Vector3(0.0, 1.82, 0.274),
		Vector3(0.0, 1.74, 0.262), Vector3(0.002, 1.67, 0.254), Vector3(0.008, 1.612, 0.266)]
const BEARD_CLUMPS := 14.0     # ridges round the core (7 down its front)
const BEARD_FORK := 0.03       # how far apart the fork's two prongs end (each side of the middle)


static func _beard_w(t: float) -> float:
	return K.curve([[0.0, 0.08], [0.12, 0.094], [0.35, 0.084], [0.6, 0.058], [0.85, 0.028], [1.0, 0.005]], t)


# The beard line on his face (from HEAD_C): under his chin in the middle (Dec 7), rising past the grin's corners over the
# cheeks to the sideburns, which meet his hair at the temples.
static func _beard_line(ax: float) -> float:
	var lip := -0.078 + 1.5 * ax * ax - 0.0175 * pow(maxf(1.0 - pow(ax / 0.078, 2.0), 0.0), 0.65) - 0.013
	# (Dec 7: under the chin in the middle, the chin bare above it; back on the old line from past the grin's corners)
	lip -= 0.04 * (1.0 - smoothstep(0.03, 0.075, ax))
	if ax < 0.084:
		return lip
	return lerpf(-0.078 + 1.5 * 0.084 * 0.084 - 0.013, 0.045, smoothstep(0.084, 0.112, ax))


# A point on the core: t down it (past 1 hangs on below its tip), ph round it (0 the front), lifted off it.
static func _core_at(spine: Array, t: float, ph: float, lift: float) -> Vector3:
	var tt := clampf(t, 0.0, 1.0)
	var f := tt * (spine.size() - 1)
	var i := mini(int(f), spine.size() - 2)
	var c: Vector3 = (spine[i] as Vector3).lerp(spine[i + 1], f - i)
	var p := _beard_ring(c, tt, ph, 1.3)
	var out := Vector3(p.x - c.x, 0.0, p.z - c.z)
	out = out.normalized() if out.length() > 0.001 else Vector3.BACK
	p += out * lift
	if t > 1.0:
		p += Vector3(0.0, -(t - 1.0) * 0.3, 0.015 * (t - 1.0))
	return p


static func _beard_ring(c: Vector3, t: float, ph: float, seed: float) -> Vector3:
	var w := _beard_w(t)
	var tf := K.curve([[0.0, 0.022], [0.25, 0.026], [0.6, 0.026], [1.0, 0.005]], t)
	var s := sin(ph)
	var co := cos(ph)
	var wrap := K.curve([[0.0, 0.065], [0.25, 0.04], [0.5, 0.012], [1.0, 0.0]], t)
	var lift := 0.04 * pow(1.0 - smoothstep(0.0, 0.3, t), 1.5)
	var ridge := pow(0.5 + 0.5 * cos(ph * BEARD_CLUMPS + 0.6 * sin(t * 4.0 + seed)), 2.0) - 0.4
	# clumps stand out most round the sides (a lobed, shaggy outline from the front), less down the middle
	var dr := (0.005 + 0.014 * smoothstep(0.08, 0.85, t)) * ridge * (1.0 if co > -0.2 else 0.3) * (0.8 + 0.7 * s * s)
	var x := w * s + s * dr
	var z := (tf * co if co > 0.0 else tf * 0.55 * co) + co * dr - wrap * s * s
	return c + Vector3(x + 0.006 * sin(t * 5.0 + 1.0) * t, lift * s * s, z)


static func _beard(b) -> void:
	b.use(_beard_weights)
	var spine := K.spline(BEARD_SPINE, 19)
	# the core: in shade under the clumps
	var n := 20
	var rings := []
	for i in spine.size():
		var t := float(i) / (spine.size() - 1)
		var ring := []
		for j in n:
			ring.append(_beard_ring(spine[i], t, PI + TAU * j / n, 1.3))   # (the uv seam at the back, out of sight)
		rings.append(ring)
	b.group()
	b.paint(Color(Color(PALETTE["beard"]).lerp(Color(PALETTE["fur"]), 0.3), 1.0), P_BEARD)
	b.tube(rings, true)
	# jaw clumps: rooted along the beard line, side by side from under the lip round to the sideburns, each lifted off
	# the face and laid down onto the core, overlapping its neighbours; the sideburns longest, running down the jaw
	for side: float in [-1.0, 1.0]:
		for k in 7:
			var u := (k + 0.5) / 7.0
			var sd := K.hash1(k * 3.1 + side * 7.7)
			var ax := lerpf(0.012, 0.11, pow(u, 0.9))
			var y0 := _beard_line(ax)
			var outn := Vector3.ZERO
			# down over the face first, lying on it (the sideburns down the cheek and along the jaw), then onto the core
			var pts := []
			var fall := lerpf(0.02, 0.11, u * u)
			for s in 3:
				var f := s / 2.0
				var p := _surface(ax * side * lerpf(1.0, 0.9, f), y0 - fall * f)
				var nrm := (p - HEAD_C).normalized()
				if s == 0:
					outn = Vector3(nrm.x, 0.0, nrm.z).normalized()
				pts.append(p + nrm * lerpf(-0.004, lerpf(0.02, 0.009, u), f))   # (the middle ones stand off the chin)
			var ph := side * lerpf(0.16, 1.35, u)
			var t_end := lerpf(0.6, 0.32, u) + 0.08 * (sd - 0.5)
			pts.append(_core_at(spine, (t_end + 0.1) * 0.5, ph * 0.95, 0.026))
			pts.append(_core_at(spine, t_end, ph * 0.9, 0.006))   # (its tip sinks into the mass: no loose fingers)
			var path := K.spline(pts, 12)
			var cnt := path.size()
			var wide := lerpf(0.027, 0.025, u) * (0.9 + 0.2 * sd)
			b.paint(Color(Color(PALETTE["beard"]).lerp(Color(PALETTE["fur"]), 0.25 + 0.3 * u + 0.15 * sd), 0.7), P_BEARD)
			b.group()
			b.sweep(path, outn, 7, func(i: int, j: int) -> Vector2:
				var tt := float(i) / (cnt - 1)
				var w := wide * lerpf(0.7, 1.0, smoothstep(0.0, 0.3, tt)) * (1.0 - pow(tt, 1.7) * 0.9)
				var a := TAU * j / 7.0
				return Vector2(cos(a) * w, sin(a) * w * 0.78), true)
	# short shaggy tufts over the sideburns, lying on them (they break up their outline: no smooth strap down the cheek)
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var sd := K.hash1(k * 4.3 + side * 2.1)
			var ax := 0.104 - 0.006 * k
			var p0 := _surface(ax * side, 0.005 - 0.04 * k)
			var n0 := (p0 - HEAD_C).normalized()
			var p1 := _surface((ax + 0.004) * side, -0.045 - 0.04 * k - 0.02 * sd)
			var n1 := (p1 - HEAD_C).normalized()
			var path := K.spline([p0 + n0 * 0.008, p0.lerp(p1, 0.5) + n0.lerp(n1, 0.5) * 0.017, p1 + n1 * 0.016 + Vector3(0.006 * side, 0.0, 0.0)], 7)
			var cnt := path.size()
			var tn := Vector3(n0.x, 0.0, n0.z).normalized()
			b.paint(Color(Color(PALETTE["beard"]).lerp(Color(PALETTE["fur"]), 0.55 + 0.2 * sd), 0.7), P_BEARD)
			b.group()
			b.sweep(path, tn, 6, func(i: int, j: int) -> Vector2:
				var tt := float(i) / (cnt - 1)
				var w := (0.019 + 0.004 * sd) * lerpf(0.75, 1.0, smoothstep(0.0, 0.3, tt)) * (1.0 - pow(tt, 2.0) * 0.7)
				var a := TAU * j / 6.0
				return Vector2(cos(a) * w, sin(a) * w * 0.5), true)
	# locks hanging over the front of the core from the chin down, drawing in toward the middle as they fall; the middle
	# ones longest, the two either side of the middle hanging on past the core's tip as the fork's prongs
	for k in 12:
		var u := (k + 0.5) / 12.0 * 2.0 - 1.0
		var au := absf(u)
		var sd := K.hash1(k * 5.3 + 1.0)
		var ph0 := u * 1.2
		var t0 := 0.09 + 0.14 * au + 0.05 * sd
		var t1 := lerpf(1.13, 0.68, pow(au, 1.2)) + 0.07 * (sd - 0.5)
		var pts := []
		for s in 5:
			var f := s / 4.0
			var t := lerpf(t0, t1, f)
			var p := _core_at(spine, t, ph0 * lerpf(1.0, 0.45, f), [-0.008, 0.024, 0.021, 0.016, 0.009][s])   # (root sunk in the core)
			if t > 1.0:
				p.x = lerpf(p.x, signf(u) * BEARD_FORK, smoothstep(1.0, 1.1, t))
			pts.append(p)
		var path := K.spline(pts, 13)
		var cnt := path.size()
		var wide := (0.027 + 0.009 * sd) * lerpf(1.0, 0.8, au)
		var outn := Vector3(sin(ph0), 0.0, cos(ph0))
		b.paint(Color(Color(PALETTE["beard"]).lerp(Color(PALETTE["fur"]) if k % 3 == 0 else Color(PALETTE["brows"]), 0.08 + 0.12 * sd), 0.7), P_BEARD)
		b.group()
		b.sweep(path, outn, 7, func(i: int, j: int) -> Vector2:
			var tt := float(i) / (cnt - 1)
			var w := wide * lerpf(0.6, 1.0, smoothstep(0.0, 0.22, tt)) * (1.0 - pow(tt, 1.5) * 0.93)
			var a := TAU * j / 7.0
			return Vector2(cos(a) * w, sin(a) * w * 0.75), true)
	# thin wisps at the bottom: the point is ragged, not cut
	for k in 6:
		var u := (k + 0.5) / 6.0 * 2.0 - 1.0
		var sd := K.hash1(k * 9.1 + 4.0)
		var root := _core_at(spine, 0.72 + 0.1 * sd, u * 0.8, 0.004)
		var end := _core_at(spine, 1.05 + 0.1 * (1.0 - absf(u)) + 0.05 * sd, 0.0, 0.0)
		end.x = u * 0.045 + 0.01 * (sd - 0.5)
		var curl := end + Vector3(0.012 * signf(u) * (0.4 + sd), 0.01, 0.006)
		var path := K.spline([root, root.lerp(end, 0.5) + Vector3(0.008 * u, 0.0, 0.01), end, curl], 9)
		var cnt := path.size()
		b.paint(Color(Color(PALETTE["beard"]).lerp(Color(PALETTE["brows"]), 0.15 * sd), 0.65), P_BEARD)
		b.group()
		b.sweep(path, Vector3.BACK, 5, func(i: int, j: int) -> Vector2:
			var tt := float(i) / (cnt - 1)
			var w := (0.011 + 0.004 * sd) * (1.0 - pow(tt, 1.3) * 0.92)
			var a := TAU * j / 5.0
			return Vector2(cos(a) * w, sin(a) * w * 0.7), true)
	# the moustache: from under his nose out over the grin, drooping past its corners into the beard's sides
	b.use(K.HEAD)
	for side: float in [-1.0, 1.0]:
		var m0 := _surface(0.01 * side, -0.054) + Vector3(0, 0, -0.004)
		var pts := [m0, _surface(0.04 * side, -0.06) + Vector3(0, 0.004, 0.006), _surface(0.07 * side, -0.075) + Vector3(0.006 * side, 0, 0.008),
				_surface(0.085 * side, -0.105) + Vector3(0.01 * side, 0, 0.012), _surface(0.088 * side, -0.14) + Vector3(0.008 * side, -0.01, 0.03)]
		var path := K.spline(pts, 14)
		var cnt := path.size()
		b.paint(Color(Color(PALETTE["beard"]).lerp(Color(PALETTE["fur"]), 0.2), 0.8), P_BEARD)
		b.group()
		b.sweep(path, Vector3.BACK, 8, func(i: int, j: int) -> Vector2:
			var tt := float(i) / (cnt - 1)
			var w := 0.018 * (0.75 + 0.35 * sin(PI * minf(tt * 1.8, 1.0))) * (1.0 - 0.9 * pow(smoothstep(0.35, 1.0, tt), 1.2))
			var a := TAU * j / 8.0
			return Vector2(cos(a) * w * 0.85, sin(a) * w * 0.6), true)


static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(PALETTE["fur"], 1.0), P_FUR)
	_shell(b, HEAD_C, 40, 64, _cap_r)
	# tufts of hair hanging down the back of the head onto the collar
	b.use(_beard_weights)
	b.paint(Color(PALETTE["fur"], 0.5), P_FUR)
	b.group()
	_fringe(b, HEAD_C + Vector3(0, -0.02, -0.03), HEAD_C + Vector3(0, -0.2, -0.06), Vector2(0.115, 0.125), Vector2(0.135, 0.14), 22, 0.05, 3.0,
			PI - 0.25, TAU + 0.25)
	# (the side-whiskers are the beard's own sideburn clumps now: _beard)
	# bushy white brows: many short tufts swept out and a little up over the glowing eyes
	for side: float in [-1.0, 1.0]:
		for k in 9:
			var u := float(k) / 8.0
			var s := K.hash1(k * 2.3 + side * 5.0)
			b.paint(Color(PALETTE["brows"]).darkened(0.12 * s), P_FUR)
			var root := _surface((0.02 + 0.058 * u) * side, 0.03 + 0.02 * u + 0.004 * (s - 0.5)) + Vector3(0, 0, -0.002)
			var out := Vector3(side * (0.7 + 0.25 * u), 0.3 + 0.25 * u + 0.2 * (s - 0.5), 0.45 - 0.35 * u).normalized()
			var ln := 0.022 + 0.022 * u + 0.01 * s
			var path := K.spline([root, root + out * ln * 0.5 + Vector3(0, 0, 0.004), root + out * ln], 6)
			var cnt := path.size()
			b.group()
			b.sweep(path, Vector3.BACK, 6, func(i: int, j: int) -> Vector2:
				var t := float(i) / (cnt - 1)
				var a := TAU * j / 6.0
				var w := 0.009 * (1.0 - pow(t, 1.3) * 0.88)
				return Vector2(cos(a) * w, sin(a) * w * 0.5), true)
	# long pointed ears sticking out under the horns, pink inside
	for side: float in [-1.0, 1.0]:
		b.group()
		b.use(K.HEAD)
		b.paint(Color(PALETTE["face"], 0.25 if side > 0 else 0.75), P_EAR)
		var root := _surface(0.112 * side, 0.025) + Vector3(-0.015 * side, 0, -0.02)
		var dir := Vector3(side, 0.32, -0.18).normalized()
		var path := []
		for i in 13:
			var t := float(i) / 12.0
			path.append(root + dir * 0.165 * t + Vector3(0, 0.025 * t * t, 0.0))
		var cnt := path.size()
		b.sweep(path, Vector3.UP, 10, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var w := 0.032 * pow(sin(PI * minf(t * 1.25 + 0.12, 1.0)), 0.8) * (1.0 - 0.15 * t)
			var a := TAU * j / 10.0
			var cup := -0.006 * (1.0 - pow(sin(a), 2.0)) * sin(PI * t)
			return Vector2(cos(a) * lerpf(0.009, 0.003, t) * minf(1.0, w / 0.006) + cup, sin(a) * w), true)
	# the beard and moustache (_beard)
	_beard(b)
	_cache["hair"] = b.commit()
	return _cache["hair"]


# ---------------- the body: torso, chest fur, collar ----------------

# [y, half width, half depth, centre z]: a big barrel of a body with a paunch and broad shoulders.
const TORSO := [
	[0.98, 0.2, 0.16, 0.0], [1.1, 0.215, 0.17, 0.01], [1.2, 0.225, 0.18, 0.02], [1.3, 0.228, 0.186, 0.03],
	[1.4, 0.225, 0.182, 0.03], [1.5, 0.22, 0.172, 0.02], [1.6, 0.226, 0.162, 0.01], [1.7, 0.236, 0.152, 0.0],
	[1.78, 0.25, 0.142, -0.005], [1.84, 0.24, 0.124, -0.01], [1.9, 0.12, 0.09, -0.01],
]


static func _col(table: Array, k: int) -> Array:
	return table.map(func(r): return [r[0], r[k]])


static func _torso_point(y: float, a: float) -> Vector3:
	var hw := K.curve(_col(TORSO, 1), y)
	var hd := K.curve(_col(TORSO, 2), y)
	var zc := K.curve(_col(TORSO, 3), y)
	var c := cos(a)
	var s := sin(a)
	return Vector3(signf(c) * pow(absf(c), 0.8) * hw, y, signf(s) * pow(absf(s), 0.8) * hd + zc)


# The torso's surface at height y where it reaches x (on the front).
static func _torso_front(y: float, x: float) -> Vector3:
	var hw := K.curve(_col(TORSO, 1), y)
	var c := clampf(pow(absf(x) / hw, 1.25), 0.0, 1.0) * signf(x)
	return _torso_point(y, acos(c))


# Half the width of the coat's opening down his front, from the collar to the waist.
static func _open(y: float) -> float:
	return K.curve([[1.3, 0.105], [1.5, 0.09], [1.7, 0.072], [1.88, 0.055]], y)


static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	# the torso: the coat's body (the shader paints the shaggy chest showing down the open front)
	b.use(_coat_weights)
	b.paint(Color(PALETTE["coat"]), P_COAT)
	var rings := []
	var segs := 44
	for i in 31:
		var y := lerpf(0.98, 1.9, float(i) / 30.0)
		var ring := []
		for s in segs:
			ring.append(_torso_point(y, TAU * s / segs - PI * 0.5))
		rings.append(ring)
	b.tube(rings, true)
	# coat sleeves: roomy, creased, a little belled at the cuff
	for side: float in [-1.0, 1.0]:
		b.group()
		b.use(_coat_weights)
		var sl := []
		var n := 22
		for i in n + 1:
			var x := lerpf(0.17, 0.86, float(i) / n)
			var r := K.curve([[0.17, 0.095], [0.3, 0.09], [0.55, 0.079], [0.75, 0.075], [0.86, 0.083]], x)
			var ring := []
			for j in 18:
				var a := TAU * j / 18.0
				var crease := 1.0 + 0.04 * sin(a * 5.0 + x * 23.0) * smoothstep(0.35, 0.6, x) * smoothstep(0.82, 0.62, x)
				ring.append(Vector3(x * side, ARM_Y + 0.004 + sin(a) * r * crease, ARM_Z + cos(a) * r * crease))
			sl.append(ring)
		b.tube(sl, false)
	_cache["body"] = b.commit()
	return _cache["body"]


# The coat's skirt (open at the front, flaring to the knees), its fur trim, the collar, the cuffs, the chest's shaggy
# fur and the candy-cane scarf. Two-sided (the lining shows at the opening).
# (its top tucks in under the coat's body, which is the waist: no ledge where the panels start to swing)
const SKIRT := [[0.62, 0.33, 0.275, 0.0], [0.8, 0.302, 0.252, 0.01], [1.0, 0.272, 0.226, 0.02], [1.15, 0.25, 0.206, 0.025],
		[1.24, 0.236, 0.192, 0.028], [1.32, 0.216, 0.172, 0.03]]


# Half the opening down the skirt's front (radians round him): wider toward the hem, so a knee coming forward goes out
# through it rather than hauling the panel up.
static func _gap(y: float) -> float:
	return lerpf(0.4, 0.8, pow(smoothstep(1.32, 0.62, y), 1.3))


static func _skirt_point(y: float, a: float) -> Vector3:
	var hw := K.curve(_col(SKIRT, 1), y)
	var hd := K.curve(_col(SKIRT, 2), y)
	var zc := K.curve(_col(SKIRT, 3), y)
	var c := cos(a)
	var s := sin(a)
	var p := Vector3(signf(c) * pow(absf(c), 0.8) * hw, y, signf(s) * pow(absf(s), 0.8) * hd + zc)
	var fold := 1.0 + 0.035 * sin(a * 8.0 + 1.3) * smoothstep(1.2, 0.75, y)
	return Vector3(p.x * fold, y, zc + (p.z - zc) * fold)


# The skirt hangs from the hips at the waist and from the four coat panels (CoatPanels) further down: front or back
# by the angle round him, left or right by the side (the back's two halves part like a riding coat's vent). The trim
# on an edge and the cloth under it are weighted alike (by height and angle), so they move as one.
static func _skirt_weights(p: Vector3) -> Dictionary:
	var dz := p.z - 0.02
	var a := absf(atan2(p.x, dz))
	var h := smoothstep(1.36, 1.0, p.y)
	var fr := smoothstep(2.05, 1.05, a)
	var sl := smoothstep(-0.22, 0.22, p.x / maxf(Vector2(p.x, dz).length(), 0.001))
	var out := {}
	var base := _coat_weights(p)   # (round the waist: the same as the coat's body there, so no seam opens)
	for k in base:
		out[k] = base[k] * (1.0 - h)
	var st: Array = CoatPanels.STANDINS
	out[st[0]] = h * sl * fr + 0.0001
	out[st[1]] = h * (1.0 - sl) * fr + 0.0001
	out[st[2]] = h * sl * (1.0 - fr) + 0.0001
	out[st[3]] = h * (1.0 - sl) * (1.0 - fr) + 0.0001
	return _top4(out)


# The point of a path nearest p (on the segments between its points).
static func _nearest(path: Array, p: Vector3) -> Vector3:
	var best: Vector3 = path[0]
	var bd := INF
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var ab: Vector3 = (path[i + 1] as Vector3) - a
		var q := a + ab * clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		var d := q.distance_squared_to(p)
		if d < bd:
			bd = d
			best = q
	return best


# The four strongest of some weights (a vertex carries four), summing to 1.
static func _top4(w: Dictionary) -> Dictionary:
	var ks := w.keys()
	ks.sort_custom(func(x, y): return w[x] > w[y])
	var out := {}
	var sum := 0.0
	for i in mini(4, ks.size()):
		sum += w[ks[i]]
	for i in mini(4, ks.size()):
		out[ks[i]] = w[ks[i]] / sum
	return out


# The coat's body and sleeves (Ted, Dec 6: the tall bodies looked "like tinker-toys where the shoulders and arms and
# neck and chest all meet up"): auto weights sharpened round each bone made a hard hinge at the shoulder, so the
# torso's top corner went with the arm and the sleeve kinked off it. Here the arm's share ramps up slowly across the
# shoulder (`arm_k` < 1 for things lying over it, like the collar), and the torso itself stays smooth.
static func _coat_weights(p: Vector3, arm_k := 1.0) -> Dictionary:
	var s := absf(p.x)
	var u := smoothstep(0.12, 0.44, s) * smoothstep(1.52, 1.75, p.y) * arm_k
	var out := {}
	if u < 0.999:
		var t := K.auto_weights(p, ["hips", "spine", "chest", "head"], 4.0)
		for k in t:
			out[k] = t[k] * (1.0 - u)
	if u > 0.001:
		var side := ".l" if p.x > 0.0 else ".r"
		var a := K.auto_weights(p, ["upperarm" + side, "lowerarm" + side, "wrist" + side, "hand" + side])
		for k in a:
			out[k] = out.get(k, 0.0) + a[k] * u
	return _top4(out)


static func _collar_weights(p: Vector3) -> Dictionary:
	return _coat_weights(p, 0.45)


static func _trim_weights(p: Vector3) -> Dictionary:
	return _coat_weights(p) if p.y > 1.3 else _skirt_weights(p)


static func _coat_mesh() -> ArrayMesh:
	if _cache.has("coat"):
		return _cache["coat"]
	var b := K.Bag.new()
	# the skirt
	b.use(_skirt_weights)
	b.paint(Color(PALETTE["coat"]), P_COAT)
	var rows := []
	var cols := 40
	for i in 21:
		var y := lerpf(1.32, 0.62, float(i) / 20.0)
		var g := _gap(y)
		var row := []
		for j in cols + 1:
			var a := PI * 0.5 + g + (TAU - 2.0 * g) * float(j) / cols
			var p := _skirt_point(y, a)
			if i == 20:
				p.y -= 0.012 * K.noise2(j * 0.7, 3.0)   # a worn, uneven hem
			row.append(p)
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z - 0.02), false)
	# fur trim down both front edges, from the collar to the hem
	b.paint(Color(PALETTE["trim"], 1.0), P_TRIM)
	# (one smooth line from the collar to the hem: down the torso's front, easing out onto the skirt's edge. Before,
	# its skirt half started on the other side and the two trims crossed at the waist in a lump.)
	for side: float in [-1.0, 1.0]:
		var pts := []
		for k in 25:
			var y := lerpf(1.88, 0.64, float(k) / 24.0)
			var pt := _torso_front(y, _open(maxf(y, 1.3)) * side)
			pt += Vector3(pt.x * 0.1, 0, 0.012)
			var g := _gap(y)
			var ps := _skirt_point(y, PI * 0.5 - g * side)
			ps += Vector3(ps.x, 0, ps.z - 0.02).normalized() * 0.012
			pts.append(pt.lerp(ps, smoothstep(1.46, 1.28, y)))
		var path := K.spline(pts, 44)
		# (each ring of the tube takes the weights of the line through its middle, so the tube bends with the panel
		# instead of shearing where the panel starts to swing)
		b.use(func(p: Vector3) -> Dictionary: return _trim_weights(_nearest(path, p)))
		b.group()
		_fur_tube(b, path, Vector3.BACK, 12, func(t: float) -> float: return lerpf(0.05, 0.046, t) * (1.0 + 0.12 * smoothstep(0.8, 1.0, t)), 0.32, 5.0 + side)
	# the collar: a great ruff of fur round the neck and over the shoulders
	b.use(_collar_weights)
	b.group()
	# (soft clumps all round it and its outer edge falling over the shoulders, not the jagged slabs it was)
	var ruff := []
	var n := 56
	for i in n + 1:
		var a := TAU * float(i % n) / n
		var c := Vector3(sin(a) * 0.185, 1.86 - 0.03 * cos(a), cos(a) * 0.135 - 0.01)
		var out := Vector3(sin(a), 0, cos(a))
		var clump := pow(0.5 + 0.5 * sin(a * 15.0 + 1.3 * sin(a * 4.0)), 1.5)
		var ring := []
		for j in 14:
			var s := TAU * j / 14.0
			var tf := 1.0 + 0.16 * clump + 0.14 * pow(K.noise2(i * 0.9, j * 1.3), 2.0) + 0.05 * sin(j * 2.6 + i * 1.7)
			var fall := Vector3.DOWN * 0.022 * maxf(0.0, cos(s)) * (1.0 - maxf(0.0, sin(s)))
			ring.append(c + (out * cos(s) * 0.085 + Vector3.UP * sin(s) * 0.066) * tf + fall)
		ruff.append(ring)
	b.tube(ruff, false)
	# fur cuffs
	for side: float in [-1.0, 1.0]:
		b.group()
		b.use(_coat_weights)
		var path := []
		for i in 9:
			path.append(Vector3(lerpf(0.8, 0.97, float(i) / 8.0) * side, ARM_Y + 0.002, ARM_Z))
		_fur_tube(b, path, Vector3.UP, 16, func(t: float) -> float: return lerpf(0.098, 0.092, t) * (1.0 - 0.25 * pow(absf(t - 0.5) * 2.0, 4.0)), 0.18, 9.0 + side)
	# the shaggy chest down the open front: rows of fur hanging one over the next
	b.use(_coat_weights)
	b.paint(Color(PALETTE["fur"], 0.5), P_FUR)
	for row_y: float in [1.74, 1.62, 1.5, 1.38, 1.26, 1.14]:
		var w := _open(maxf(row_y, 1.3)) + 0.012 + (0.04 if row_y < 1.3 else 0.0)
		var top := []
		var mid := []
		var bot := []
		var cn := 12
		for j in cn + 1:
			var x := lerpf(-w, w, float(j) / cn)
			var p0 := _torso_front(row_y, x) + Vector3(0, 0, 0.004)
			var y1: float = row_y - 0.15 - 0.05 * K.hash1(j * 1.9 + row_y * 13.0) * float(j % 2 == 0)
			var p2 := _torso_front(y1, x) + Vector3(0, 0, 0.022)
			top.append(p0)
			mid.append(p0.lerp(p2, 0.5) + Vector3(0, 0, 0.012))
			bot.append(p2)
		b.group()
		b.grid([top, mid, bot], func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1), false)
	# the candy-cane scarf: knotted at the throat, two striped tails hanging down his front
	b.use(_coat_weights)
	b.paint(Color(PALETTE["candy_white"]), P_CANDY)
	b.group()
	b.blob(Vector3(0.0, 1.8, 0.2), 8, 12, func(d: Vector3) -> Vector3: return d * Vector3(0.034, 0.03, 0.022))
	for side: float in [-1.0, 1.0]:
		var bottom := 1.46 if side > 0 else 1.38
		var pts := [Vector3(0.01 * side, 1.79, 0.205), Vector3(0.022 * side, 1.7, 0.21), Vector3(0.03 * side, 1.58, 0.206),
				Vector3(0.026 * side, bottom, 0.2)]
		var path := K.spline(pts, 40)
		var cnt := path.size()
		var fr: Array = K.frames(path, Vector3.BACK)
		# a twisted candy rope: three striped strands wound round each other
		for st in 3:
			var strand := []
			for i in cnt:
				var t := float(i) / (cnt - 1)
				var th := TAU * st / 3.0 + t * TAU * 7.0 * side
				var f: Array = fr[i]
				strand.append((path[i] as Vector3) + ((f[0] as Vector3) * cos(th) + (f[1] as Vector3) * sin(th)) * 0.0085)
			b.group()
			b.round_tube(strand, Vector3.BACK, 6, func(_t: float) -> float: return 0.0085, true)
		# a white tassel at its end
		var end: Vector3 = path[cnt - 1]
		b.paint(Color(PALETTE["brows"], 0.5), P_FUR)
		b.group()
		_fringe(b, end + Vector3(0, 0.012, 0), end + Vector3(0, -0.07, 0.004), Vector2(0.014, 0.012), Vector2(0.026, 0.02), 12, 0.03, 4.0 + side)
		b.paint(Color(PALETTE["candy_white"]), P_CANDY)
	_cache["coat"] = b.commit()
	return _cache["coat"]


# ---------------- hands ----------------

static func _hands_mesh() -> ArrayMesh:
	if _cache.has("hands"):
		return _cache["hands"]
	var b := K.Bag.new()
	# his left: an open, clawed hand, fingers hooked
	b.group()
	b.use(["wrist.l", "hand.l"])
	b.paint(Color(PALETTE["fur"]), P_FUR)
	b.blob(Vector3(1.0, ARM_Y - 0.006, ARM_Z), 8, 12, func(d: Vector3) -> Vector3: return d * Vector3(0.055, 0.032, 0.046))
	for f in 4:
		var z := ARM_Z + lerpf(0.03, -0.028, f / 3.0)
		var len: float = [0.06, 0.068, 0.064, 0.05][f]
		_finger(b, [Vector3(1.04, ARM_Y - 0.008, z), Vector3(1.04 + len * 0.6, ARM_Y - 0.016, z),
				Vector3(1.04 + len, ARM_Y - 0.045, z * 1.05)], 0.0125)
	_finger(b, [Vector3(0.99, ARM_Y - 0.01, ARM_Z + 0.042), Vector3(1.02, ARM_Y - 0.022, ARM_Z + 0.064),
			Vector3(1.045, ARM_Y - 0.045, ARM_Z + 0.068)], 0.013)
	# his right: a fist round the staff (fingers stacked along it, each wrapped round it, claws showing)
	b.group()
	b.use(["wrist.r", "hand.r"])
	b.paint(Color(PALETTE["fur"]), P_FUR)
	b.blob(Vector3(-1.0, ARM_Y - 0.004, ARM_Z), 8, 12, func(d: Vector3) -> Vector3: return d * Vector3(0.05, 0.034, 0.046))
	var dax := _staff_turn() * GRIP_DIR.normalized()
	var palm := Vector3(-1.0, ARM_Y + 0.01, ARM_Z)
	var d0 := (palm - GRIP) - dax * (palm - GRIP).dot(dax)
	d0 = d0.normalized()
	var d1 := dax.cross(d0)
	for f in 4:
		var c := GRIP + dax * (-0.036 + 0.024 * f)
		var pts := []
		for k in 8:
			var th := lerpf(0.0, 4.9, float(k) / 7.0)
			pts.append(c + (d0 * cos(th) + d1 * sin(th)) * (STAFF_R + 0.012))
		_finger(b, pts, 0.0135)
	var tc := GRIP + dax * 0.062
	var tp := []
	for k in 6:
		var th := lerpf(0.4, -2.6, float(k) / 5.0)
		tp.append(tc + (d0 * cos(th) + d1 * sin(th)) * (STAFF_R + 0.012))
	_finger(b, tp, 0.014)
	_cache["hands"] = b.commit()
	return _cache["hands"]


# A furry finger along the points, its last stretch a black claw.
static func _finger(b, pts: Array, r: float) -> void:
	var path := K.spline(pts, 10)
	var cnt := path.size()
	b.group()
	b.paint(Color(PALETTE["fur"]), P_FUR)
	b.round_tube(path, Vector3.UP, 8, func(t: float) -> float: return r * (1.0 - 0.2 * t))
	var last: Vector3 = path[cnt - 1]
	var dir: Vector3 = (last - (path[cnt - 2] as Vector3)).normalized()
	var bend := dir.cross(Vector3.UP).cross(dir).normalized() * -1.0
	if bend.length_squared() < 0.5:
		bend = Vector3.DOWN
	var claw := K.spline([last - dir * r * 0.5, last + dir * r * 1.6, last + dir * r * 2.8 + bend * r * 1.4], 8)
	b.group()
	b.paint(Color(PALETTE["claw"]), P_CLAW)
	b.round_tube(claw, Vector3.UP, 8, func(t: float) -> float: return r * 0.75 * (1.0 - t * 0.95))


# ---------------- legs and feet ----------------

# Shaggy goat legs: a fur core hung with layer on layer of ragged fur, clawed feet with three long talons; fur
# breeches round his hips.
static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(["hips", "spine"])
	b.paint(Color(PALETTE["fur"], 0.5), P_FUR)
	b.group()
	# (only round the front, where the coat's opening shows it, and kept well inside the skirt: Ted, Dec 6, his
	# trousers poked out through the coat as he idled. The thighs' fur under the coat is trimmed close for the same.)
	_fringe(b, Vector3(0, 1.24, 0.03), Vector3(0, 0.98, 0.03), Vector2(0.2, 0.165), Vector2(0.21, 0.175), 22, 0.06, 1.0, PI * 0.5 - 1.35, PI * 0.5 + 1.35)
	for side: float in [-1.0, 1.0]:
		var leg := K.LEG_L if side > 0 else K.LEG_R
		var hip := K.at("upperleg.l") * Vector3(side, 1, 1)
		var knee := K.at("lowerleg.l") * Vector3(side, 1, 1)
		var ankle := K.at("foot.l") * Vector3(side, 1, 1)
		var path := K.spline([Vector3(0.12 * side, 1.16, 0.01), hip.lerp(knee, 0.5), knee + Vector3(0, 0, 0.01), knee.lerp(ankle, 0.5),
				ankle + Vector3(0, 0.03, 0)], 18)
		var rad := func(t: float) -> float:
			return K.curve([[0.0, 0.088], [0.3, 0.078], [0.48, 0.06], [0.6, 0.058], [0.8, 0.048], [1.0, 0.045]], t)
		b.group()
		b.use(leg)
		b.paint(Color(PALETTE["fur"], 1.0), P_FUR)
		b.round_tube(path, Vector3.FORWARD, 12, rad)
		# ragged layers down the leg
		b.paint(Color(PALETTE["fur"], 0.5), P_FUR)
		var cnt := path.size()
		for L in 6:
			var t0 := float(L) / 6.0
			var i0 := int(t0 * (cnt - 1))
			var i1 := mini(i0 + 5, cnt - 1)
			var r0: float = rad.call(t0) + 0.004
			var r1: float = rad.call(float(i1) / (cnt - 1)) + [0.016, 0.02, 0.034, 0.04, 0.04, 0.06][L]
			b.group()
			_fringe(b, path[i0], (path[i1] as Vector3) + Vector3(0, -0.03, 0), Vector2(r0, r0), Vector2(r1, r1), 18, 0.045 if L < 2 else 0.07, L * 7.0 + side)
		# the foot: a furry pad, three long black talons and a dewclaw
		b.group()
		b.paint(Color(PALETTE["fur_dark"], 1.0), P_FUR)
		b.blob(Vector3(0.145 * side, 0.065, 0.05), 8, 12, func(d: Vector3) -> Vector3: return d * Vector3(0.068, 0.058, 0.115))
		for t in 3:
			var x := 0.145 * side + (t - 1) * 0.04
			var p0 := Vector3(x, 0.05, 0.13 - absf(t - 1) * 0.02)
			var talon := K.spline([p0, p0 + Vector3((t - 1) * 0.012, 0.0, 0.06), p0 + Vector3((t - 1) * 0.02, -0.04, 0.09)], 8)
			b.group()
			b.paint(Color(PALETTE["claw"]), P_CLAW)
			b.round_tube(talon, Vector3.UP, 8, func(tt: float) -> float: return 0.017 * (1.0 - tt * 0.94))
		var dew := K.spline([Vector3(0.145 * side, 0.06, -0.05), Vector3(0.145 * side, 0.03, -0.085), Vector3(0.145 * side, 0.005, -0.09)], 6)
		b.group()
		b.round_tube(dew, Vector3.UP, 6, func(tt: float) -> float: return 0.012 * (1.0 - tt * 0.9))
	_cache["legs"] = b.commit()
	return _cache["legs"]


# ---------------- the staff ----------------

# Gnarled black wood as thick as his fist, wound with a candy-striped ribbon; above his hand it turns into a candy
# cane whose hook has broken off ragged. A bundle of birch switches is tied on under the hook with a red bow and a
# sprig of holly, and a jingle bell hangs from the broken end. Built at rest round GRIP_DIR (up while he idles), then
# turned in his fist by STAFF_TURN.
static func _staff_mesh() -> ArrayMesh:
	if _cache.has("staff"):
		return _cache["staff"]
	var b := K.Bag.new()
	b.use(["hand.r"])
	var U := GRIP_DIR.normalized()
	var E1 := U.cross(Vector3.BACK).normalized()
	var E2 := U.cross(E1).normalized()
	var at := func(s: float) -> Vector3: return GRIP + U * s
	# the shaft: from the floor (in the idle) to the binding, wandering, knotted
	var shaft := []
	for i in 41:
		var s := lerpf(-0.98, 0.82, float(i) / 40.0)
		var calm := smoothstep(0.0, 0.14, absf(s))   # (straight through the fist)
		var w := (E1 * (K.noise2(s * 4.0, 1.0) - 0.5) + E2 * (K.noise2(s * 4.0, 7.0) - 0.5)) * 0.03 * calm
		shaft.append(at.call(s) + w)
	b.group()
	b.paint(Color(PALETTE["wood"]), P_WOOD)
	var sc := shaft.size()
	b.sweep(shaft, E2, 12, func(i: int, j: int) -> Vector2:
		var t := float(i) / (sc - 1)
		var a := TAU * j / 12.0
		var knots := 0.3 * exp(-pow((t - 0.18) / 0.03, 2.0)) + 0.22 * exp(-pow((t - 0.72) / 0.025, 2.0)) + 0.18 * exp(-pow((t - 0.36) / 0.02, 2.0))
		var r := STAFF_R * (lerpf(0.82, 1.0, smoothstep(0.0, 0.3, t)) + knots * (0.6 + 0.4 * sin(a * 2.0 + t * 9.0)))
		r *= 1.0 + 0.07 * sin(a * 3.0 + t * 40.0)   # twisted ridges
		return Vector2(cos(a), sin(a)) * r, true)
	# the candy-striped ribbon wound round the wood above and below his fist
	for part in [[-0.7, -0.14, 9.0], [0.12, 0.72, 7.0]]:
		var rib := []
		var s0: float = part[0]
		var s1: float = part[1]
		var turns: float = part[2]
		for i in 90:
			var f := float(i) / 89.0
			var s := lerpf(s0, s1, f)
			var th := f * turns * TAU * (s1 - s0) / 0.6
			rib.append(at.call(s) + (E1 * cos(th) + E2 * sin(th)) * (STAFF_R * 1.12 + 0.002))
		var rc := rib.size()
		b.group()
		b.paint(Color(PALETTE["candy_white"]), P_CANDY)
		b.sweep(rib, U, 4, func(i: int, j: int) -> Vector2:
			var a := TAU * j / 4.0 + PI * 0.25
			return Vector2(cos(a) * 0.0028, sin(a) * 0.009), false)
	# the candy cane: a thick striped stick up out of the binding, a hook, broken off ragged
	var cane := []
	for i in 8:
		cane.append(at.call(lerpf(0.76, 1.12, float(i) / 7.0)))
	var hr := 0.1
	var hc: Vector3 = at.call(1.12) + E1 * hr
	for i in range(1, 22):
		var ph := PI * float(i) / 21.0 * 1.2
		cane.append(hc - E1 * hr * cos(ph) + U * hr * sin(ph))
	var cc := cane.size()
	b.group()
	b.paint(Color(PALETTE["candy_white"]), P_CANDY)
	var cut := []
	for j in 12:
		cut.append(0.006 * (K.hash1(j * 3.3) - 0.3) * (1.0 if j % 2 == 0 else -0.6))
	b.sweep(cane, E2, 12, func(i: int, j: int) -> Vector2:
		var a := TAU * j / 12.0
		var r := 0.036
		if i == cc - 1:
			r *= 0.85
		return Vector2(cos(a), sin(a)) * r, false)
	# its broken end: a jagged cap
	var endc: Vector3 = cane[cc - 1]
	var endt: Vector3 = ((cane[cc - 1] as Vector3) - (cane[cc - 2] as Vector3)).normalized()
	var fr: Array = K.frames(cane, E2)[cc - 1]
	var ring := []
	for j in 12:
		var a := TAU * j / 12.0
		ring.append(endc + ((fr[0] as Vector3) * cos(a) + (fr[1] as Vector3) * sin(a)) * 0.036 * 0.85)
	var mid := b.add(endc + endt * 0.004)
	var ids := []
	for j in 12:
		ids.append(b.add((ring[j] as Vector3) + endt * float(cut[j]) * 2.0))
	b.group()
	for j in 12:
		b.tri(mid, ids[j], ids[(j + 1) % 12], endt)
	# a crack across the hook (a dark notch painted by the shader: P_CANDY with alpha 0 is the break)
	# the binding: turns of red ribbon, a bow with two tails
	b.paint(Color(PALETTE["ribbon"]), P_RIBBON)
	for k in 3:
		var c: Vector3 = at.call(0.75 + 0.022 * k)
		var tor := []
		for i in 25:
			var a := TAU * float(i % 24) / 24.0
			tor.append(c + (E1 * cos(a) + E2 * sin(a)) * (STAFF_R * 1.25 + 0.002))
		b.group()
		b.round_tube(tor, U, 6, func(_t: float) -> float: return 0.0065, false)
	var knot: Vector3 = at.call(0.772) + E2 * (STAFF_R + 0.014)
	b.group()
	b.blob(knot, 6, 8, func(d: Vector3) -> Vector3: return d * 0.012)
	for side: float in [-1.0, 1.0]:
		var loop := []
		for i in 13:
			var a := TAU * float(i) / 12.0
			loop.append(knot + E1 * side * (0.03 + 0.028 * cos(a + PI)) + U * 0.02 * sin(a) + E2 * 0.006 * sin(a * 0.5))
		b.group()
		b.sweep(loop, E2, 6, func(i: int, j: int) -> Vector2:
			var a := TAU * j / 6.0
			return Vector2(cos(a) * 0.003, sin(a) * 0.009), false)
		var tail := K.spline([knot, knot + E1 * side * 0.012 - U * 0.04 + E2 * 0.01, knot + E1 * side * 0.03 - U * 0.09 + E2 * 0.014], 10)
		b.group()
		b.sweep(tail, E2, 6, func(i: int, j: int) -> Vector2:
			var a := TAU * j / 6.0
			return Vector2(cos(a) * 0.003, sin(a) * 0.009), true)
	# birch switches: a bundle tied on with the ribbon, fanning up past the hook
	b.paint(Color(PALETTE["birch"]), P_BIRCH)
	for k in 14:
		var ph := TAU * k / 14.0 + 0.3 * K.hash1(k * 1.3)
		var out := E1 * cos(ph) + E2 * sin(ph)
		var len := 0.3 + 0.2 * K.hash1(k * 2.7)
		var spread := 0.05 + 0.11 * K.hash1(k * 5.1)
		var p0: Vector3 = at.call(0.64) + out * (STAFF_R + 0.008)
		var p1: Vector3 = at.call(0.78) + out * (STAFF_R + 0.01)
		var p2: Vector3 = at.call(0.78 + len * 0.55) + out * (STAFF_R + spread * 0.45) + E2 * 0.01 * sin(k * 2.0)
		var p3: Vector3 = at.call(0.78 + len) + out * (STAFF_R + spread)
		var tw := K.spline([p0, p1, p2, p3], 12)
		b.group()
		b.round_tube(tw, U, 5, func(t: float) -> float: return lerpf(0.0075, 0.0022, t))
		if k % 2 == 0:
			var q0: Vector3 = p1.lerp(p2, 0.7)
			var tw2 := K.spline([q0, q0 + U * 0.04 + out * 0.03, q0 + U * 0.07 + out * 0.055], 6)
			b.group()
			b.round_tube(tw2, U, 4, func(t: float) -> float: return lerpf(0.0032, 0.0012, t))
	# holly: three spiky leaves and berries on the bow
	b.paint(Color(PALETTE["holly"]), P_HOLLY)
	for k in 3:
		var dir := (E1 * cos(k * 2.1 - 0.6) + U * sin(k * 2.1 - 0.6)).normalized()
		var across := dir.cross(E2).normalized()
		var base := knot + E2 * 0.004
		var rws := []
		for i in 9:
			var u := float(i) / 8.0
			var hw := 0.017 * pow(sin(PI * u), 0.7) * (1.0 + 0.4 * absf(sin(u * PI * 4.0)))
			var c := base + dir * 0.075 * u + E2 * 0.006 * sin(PI * u)
			rws.append([c - across * hw, c + E2 * 0.003, c + across * hw])
		b.group()
		b.grid(rws, func(_p: Vector3) -> Vector3: return E2, false)
	b.paint(Color(PALETTE["berry"]), P_BERRY)
	for k in 4:
		var bp := knot + E2 * 0.016 + E1 * (k - 1.5) * 0.012 + U * (0.008 * sin(k * 2.0))
		b.group()
		b.blob(bp, 5, 8, func(d: Vector3) -> Vector3: return d * 0.0095)
	# the jingle bell, hanging on a red cord from the hook's broken end
	var hang: Vector3 = endc - U * 0.02
	var bell := hang - U * 0.09
	b.paint(Color(PALETTE["ribbon"]), P_RIBBON)
	b.group()
	b.round_tube([endc - U * 0.01, bell + U * 0.02], E1, 5, func(_t: float) -> float: return 0.0025)
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	b.group()
	b.blob(bell, 10, 14, func(d: Vector3) -> Vector3: return d * 0.036)
	b.group()
	b.round_tube([bell + U * 0.03, bell + U * 0.041], E1, 6, func(_t: float) -> float: return 0.008)
	var turn := _staff_turn()
	for i in b.v.size():
		b.v[i] = GRIP + turn * (b.v[i] - GRIP)
	_cache["staff"] = b.commit_rigid()
	return _cache["staff"]


# ---------------- his horns: the crown slot ----------------

# Huge ridged horns sweeping out and up from the top of his head, the tips curling back in. Any demon can wear them:
# built for his head and fitted to whatever head the hull describes (scaled to its width, set on its top).
static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "KrampusHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = _horn_mesh()
	mi.material_override = material(false)
	var own := hull()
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
	var k := hs / hs0 if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	n.add_child(mi)
	return n


static func _horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(PALETTE["horn"]), P_HORN)
	var to_bone := K.space("head")
	for side: float in [-1.0, 1.0]:
		var rel := [Vector3(0.05, 0.1, -0.005), Vector3(0.11, 0.165, -0.035), Vector3(0.19, 0.21, -0.065), Vector3(0.27, 0.25, -0.07),
				Vector3(0.32, 0.32, -0.05), Vector3(0.335, 0.4, -0.015), Vector3(0.305, 0.46, 0.015), Vector3(0.25, 0.485, 0.03),
				Vector3(0.205, 0.465, 0.035)]
		var pts := []
		for q: Vector3 in rel:
			pts.append(to_bone * (HEAD_C + Vector3(q.x * side, q.y, q.z)))
		var path := K.spline(pts, 52)
		var cnt := path.size()
		b.group()
		b.sweep(path, to_bone.basis * Vector3.BACK, 12, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 12.0
			var r := lerpf(0.056, 0.006, pow(t, 0.85)) * (1.0 + 0.1 * pow(absf(sin(t * 55.0)), 0.5) * (1.0 - t * 0.8))
			# (flattened on its inner face, as ram's horns are)
			var flat := 1.0 - 0.18 * maxf(0.0, cos(a))
			return Vector2(cos(a) * r * flat, sin(a) * r), true)
	_cache["horns"] = b.commit_rigid()
	return _cache["horns"]


# ---------------- wings ----------------

# Demons fly: the game's leathery demon wings, grown from the back of his coat (the rig folds, flaps and tucks them).
static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mats := DemonWings.materials()
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(0.1 * side, 1.66, -0.2)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = DemonWings.mesh(side)
		mi.scale = Vector3.ONE * 0.92
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
	return n


# ---------------- the material ----------------

# A material of one body's own, the same shader and values (set one by one: duplicate() lost Sara's colours).
static func _own(shared: ShaderMaterial) -> ShaderMaterial:
	var own := ShaderMaterial.new()
	own.shader = shared.shader
	for u in shared.shader.get_shader_uniform_list():
		own.set_shader_parameter(u["name"], shared.get_shader_parameter(u["name"]))
	return own


static func material(two_sided: bool) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	return K.material("krampus" + ("2" if two_sided else ""), ("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + SHADER, params)


const SHADER := """
uniform vec3 fur_col; uniform vec3 fur_dark_col; uniform vec3 fur_light_col;
uniform vec3 trim_col; uniform vec3 trim_dark_col;
uniform vec3 face_col; uniform vec3 muzzle_col; uniform vec3 brows_col; uniform vec3 nose_col;
uniform vec3 eye_col; uniform vec3 eye_hot_col; uniform vec3 lips_col; uniform vec3 teeth_col; uniform vec3 mouth_col;
uniform vec3 coat_col; uniform vec3 coat_dark_col; uniform vec3 lining_col;
uniform vec3 horn_col; uniform vec3 horn_tip_col; uniform vec3 claw_col;
uniform vec3 candy_red_col; uniform vec3 candy_white_col;
uniform vec3 wood_col; uniform vec3 ember_col;
uniform vec3 birch_col; uniform vec3 birch_dark_col;
uniform vec3 ribbon_col; uniform vec3 holly_col; uniform vec3 berry_col; uniform vec3 gold_col;
uniform float mouth_open = 0.0;   // (0 shut .. 1 his jaw dropped its widest: scripts/mouth_rig.gd, on his own copies)
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying float jaw_dy;             // how far this point has dropped with the jaw (rest units)

const vec3 HEAD_C = vec3(0.0, 2.135, 0.03);
const float JAW_TURN = 0.15;                       // radians at mouth_open 1
const vec3 JAW_PIVOT = vec3(0.0, -0.035, -0.03);   // the hinge (from HEAD_C), below his ears

// the grin's middle line and half-height (from HEAD_C; the head's grin cut in _head_r follows the same curve)
float grin_y(float x) { return -0.078 + 1.5 * x * x; }
float grin_h(float x) { return 0.0175 * pow(max(1.0 - (x / 0.078) * (x / 0.078), 0.0), 0.65); }
// how much of the jaw's turn a point of his face takes: all of it below the grin's middle line, none above, fading out
// past the corners and round the sides
float face_jaw(vec3 q) {
	return smoothstep(0.002, -0.012, q.y - grin_y(q.x)) * smoothstep(0.113, 0.073, abs(q.x)) * smoothstep(-0.02, 0.05, q.z);
}
// ... and of the beard: its top goes with the chin, the sideburns and the hanging length stay
float beard_jaw(vec3 q) {
	// (Dec 7: all of the turn from just under the grin's middle line, as the face's own lower lip, and on down under the
	// new chin; it lagged behind the lip before and its top showed in the open mouth)
	return smoothstep(0.0, -0.016, q.y - grin_y(q.x)) * smoothstep(-0.4, -0.2, q.y) * smoothstep(0.115, 0.07, abs(q.x));
}
// where a point (from HEAD_C) moves, turned with the jaw by `w` of its turn
vec3 jaw_move(vec3 q, float w) {
	float a = JAW_TURN * mouth_open * w;
	vec3 r = q - JAW_PIVOT;
	float ca = cos(a);
	float sa = sin(a);
	return vec3(0.0, r.y * ca - r.z * sa - r.y, r.y * sa + r.z * ca - r.z);
}

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	jaw_dy = 0.0;
	if (mouth_open > 0.001) {
		// his jaw drops (in the head's rest frame; standing about, that is near enough his model's own)
		vec3 q = rp - HEAD_C;
		float w = 0.0;
		if (abs(part - 1.0) < 0.5) {
			w = face_jaw(q);
		} else if (abs(part - 14.0) < 0.5 && abs(COLOR.a - 0.8) > 0.05) {
			w = beard_jaw(q);
		}
		if (w > 0.0) {
			vec3 d = jaw_move(q, w);
			VERTEX += d;
			jaw_dy = -d.y;
		}
	}
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

// hanging fur: strands running down, clumped, dark at the roots
vec3 fur(vec3 base, vec3 dark, vec3 light, vec3 p, float tip) {
	float clump = n3(vec3(p.x * 70.0, p.y * 9.0, p.z * 70.0));
	float strand = n3(vec3(p.x * 420.0, p.y * 30.0, p.z * 420.0));
	strand = mix(strand, 0.5, smoothstep(0.3, 1.0, fwidth(p.x * 420.0 + p.z * 420.0)));
	vec3 c = mix(dark, base, 0.45 + 0.55 * clump);
	c *= 0.82 + 0.3 * strand;
	c = mix(c, light, tip * (0.35 + 0.3 * strand));
	return c;
}

// his face: sooty sockets with eyes glowing like coals under a scowling white brow, a red-tipped hooked nose, and a
// wide grin full of yellowed teeth with an ember's glow in the back of his throat
vec3 face(vec3 c, vec3 p, inout float rough, inout float spec, inout vec3 emit) {
	vec3 q = p - HEAD_C;
	float x = q.x;
	float y = q.y;
	float ax = abs(x);
	float muz = smoothstep(0.08, 0.035, length(vec2(x * 0.75, y + 0.065)));
	c = mix(c, muzzle_col, muz * 0.75);
	vec2 e = vec2(ax - 0.044, y - 0.011);
	float sock = smoothstep(0.032, 0.012, length(e * vec2(0.85, 1.35)));
	c = mix(c, c * 0.3, sock * 0.85);
	// the eye: an almond under a lid that slants down toward the nose
	float ell = length(e / vec2(0.0165, 0.0088));
	float lid = 0.0032 + 0.24 * e.x;
	float eye = inside(ell - 1.0) * inside(e.y - lid);
	vec3 glow = mix(eye_hot_col, eye_col, smoothstep(0.0, 0.85, length(e / vec2(0.011, 0.0085))));
	float slit = band(e.x, 0.0012) * step(abs(e.y), 0.006);
	glow = mix(glow, vec3(0.12, 0.0, 0.0), slit * 0.85);
	c = mix(c, glow, eye);
	emit += glow * eye * (2.4 - 1.6 * slit);
	if (eye > 0.5) { rough = 0.2; spec = 0.6; }
	// bushy white brows, rising toward the temples
	float by = y - (0.03 + 0.32 * (ax - 0.04));
	float bxf = (ax - 0.045) / 0.035;
	float brow = band(by, 0.007) * (1.0 - smoothstep(0.85, 1.25, abs(bxf)));
	brow *= 0.5 + 0.3 * n3(vec3(x * 900.0, y * 140.0, 1.0));
	c = mix(c, brows_col, clamp(brow, 0.0, 1.0));
	// the nose's reddened tip and nostrils
	float tip = smoothstep(0.024, 0.006, length(vec2(x, y + 0.03) * vec2(1.0, 0.9)));
	c = mix(c, nose_col, tip * 0.8);
	float nos = inside(length((vec2(ax - 0.015, y + 0.043)) / vec2(0.0055, 0.0035)) - 1.0);
	c = mix(c, vec3(0.08, 0.02, 0.02), nos * 0.85);
	// the grin. Standing about his jaw drops now and then (mouth_open: the vertex shader turns everything below the
	// grin's middle line down about JAW_PIVOT): painted where the skin really is (y less the drop, so the stretched
	// skin across the parting shows the inside of his mouth, not stretched teeth), the upper lip and teeth stay, the
	// lower lip and teeth go down with the jaw, the dark between them glowing hotter the wider it opens. His teeth are
	// pointed, the canines long, and longer as he gapes.
	float W = 0.078;
	if (ax < W + 0.006) {
		float yc = grin_y(x);
		float hh = grin_h(x);
		float ya = y - jaw_dy;
		float low = -jaw_move(vec3(x, yc - hh, q.z), face_jaw(vec3(x, yc - hh, q.z))).y;
		float top = yc + hh;
		float bot = yc - hh - low;
		float mid = 0.5 * (top + bot);
		float half_h = 0.5 * (top - bot);
		float d = ya - mid;
		float lip = inside(abs(d) - half_h - 0.0035) * step(ax, W + 0.004);
		c = mix(c, lips_col, lip);
		float m = inside(abs(d) - half_h) * step(ax, W);
		if (m > 0.0) {
			float gape = smoothstep(0.0, 0.02, low);
			float throat = smoothstep(half_h * 0.8, 0.0, abs(d)) * smoothstep(W * 0.6, 0.0, ax);
			vec3 mc = mouth_col * (1.0 - 0.6 * gape * (1.0 - throat));   // (a black maw round the edges as it opens)
			emit += ember_col * mix(0.25 * smoothstep(half_h, 0.0, abs(d)) * smoothstep(W, 0.0, ax), 0.42 * throat * throat, gape) * m;
			// teeth: a row along each lip, pointed (more as he gapes), the canines long
			float fr = 1.0 - abs(fract(x / 0.0105 + 0.5) - 0.5) * 2.0;   // 0 a tooth's middle .. 1 the gap (x = k * 0.0105)
			float point = 0.25 + 0.45 * gape;
			float canine = exp(-pow(abs((ax - 0.031) / 0.006), 2.0)) * (0.004 + 0.007 * gape);
			float up_len = (0.012 + canine) * (1.0 - point * fr);
			float lo_len = (0.0095 + 0.6 * canine) * (1.0 - point * fr);
			float up = step(top - up_len, ya);
			float lo = step(ya, bot + lo_len);
			float gap = band(fr - 1.0, 0.18) * (1.0 - point);
			float teeth = max(up, lo) * (1.0 - gap * 0.8);
			float edge = up > 0.5 ? top - ya : ya - bot;
			vec3 tc = teeth_col * (0.85 + 0.2 * n3(vec3(x * 300.0, ya * 300.0, 2.0))) * (1.0 - 0.35 * smoothstep(0.0, 0.012, edge));
			tc += ember_col * 0.25 * gape * smoothstep(0.004, 0.012, edge);   // (lit from the glow behind them)
			mc = mix(mc, tc, teeth);
			c = mix(c, mc, m);
			if (teeth > 0.5) { rough = 0.35; spec = 0.5; }
		}
	}
	return c;
}

void fragment() {
	vec3 c = vcol.rgb;
	float rough = 0.8;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	bool fringe = vcol.a > 0.4 && vcol.a < 0.6;
	float tip = fringe ? smoothstep(0.2, 1.0, UV.y) : 0.0;
	if (part < 0.5) {
		// fur
		vec3 base = vcol.rgb;
		c = fur(base, mix(fur_dark_col, base * 0.4, 0.3), fur_light_col, rp, tip);
		if (!FRONT_FACING) { c *= 0.55; }
		rough = 0.92;
		spec = 0.15;
		back = c * 0.15;
	} else if (part < 1.5) {
		// the face: short grey-brown fur, painted features
		c = fur(face_col, face_col * 0.55, muzzle_col, rp, 0.0);
		rough = 0.85;
		if (rp.y > 1.96 && rp.z > HEAD_C.z + 0.03) {
			c = face(c, rp, rough, spec, emit);
		}
	} else if (part < 2.5) {
		// the coat: red wool, worn and shadowed in its folds; the shaggy chest down its open front
		float ow = 0.055 + 0.05 * smoothstep(1.88, 1.3, rp.y) + 0.12 * smoothstep(1.3, 1.05, rp.y);
		float open = (1.0 - smoothstep(ow - 0.004, ow + 0.004, abs(rp.x))) * smoothstep(0.0, 0.04, rp.z - 0.02);
		float wool = n3(rp * 260.0);
		float blot = n3(rp * 18.0);
		c = mix(coat_dark_col, coat_col, 0.62 + 0.38 * blot) * (0.92 + 0.1 * wool);
		c = mix(c, coat_dark_col, 0.35 * (1.0 - smoothstep(-0.4, 0.6, NORMAL.y)) * 0.0);
		c *= 1.0 - 0.25 * smoothstep(0.75, 0.62, rp.y) * step(rp.y, 1.0);   // the hem, grubby
		if (!FRONT_FACING) { c = lining_col * (0.8 + 0.2 * wool); }
		rough = 0.88;
		spec = 0.25;
		if (open > 0.0 && FRONT_FACING) {
			c = mix(c, fur(fur_col, fur_dark_col, fur_light_col, rp, 0.0), open);
			rough = mix(rough, 0.92, open);
		}
	} else if (part < 3.5) {
		// fur trim: long tan-grey fur
		c = fur(trim_col, trim_dark_col, mix(trim_col, vec3(0.95, 0.9, 0.82), 0.5), rp, 0.25 + 0.4 * n3(rp * 90.0));
		if (!FRONT_FACING) { c *= 0.6; }
		rough = 0.95;
		spec = 0.12;
	} else if (part < 4.5) {
		// horn: dark at the root, paling to the tip, ringed with ridges
		float t = UV.y;
		float ridge = 0.5 + 0.5 * sin(t * 160.0 + n3(rp * 40.0) * 2.0);
		c = mix(horn_col, horn_tip_col, smoothstep(0.35, 1.0, t));
		c *= 0.78 + 0.3 * ridge * (1.0 - t * 0.6);
		c *= 0.9 + 0.15 * n3(vec3(UV.x * 30.0, t * 300.0, 1.0));
		rough = 0.68 - 0.15 * t;
		spec = 0.45;
	} else if (part < 5.5) {
		// claws: glossy black, pale at the points
		c = mix(claw_col, vec3(0.55, 0.5, 0.42), smoothstep(0.55, 1.0, UV.y) * 0.6);
		rough = 0.25;
		spec = 0.6;
	} else if (part < 6.5) {
		// candy: red and white stripes spiralling round it, glossy (the ribbon on the staff: stripes across it)
		float s = fract(UV.x * 2.0 + UV.y * 14.0);
		if (part > 5.5 && length(rp - vec3(0.0, 1.8, 0.2)) < 0.05) { s = fract((rp.x * 3.0 + rp.y) * 40.0); }
		float red = band(s - 0.5, 0.22);
		float pin = band(s - 0.15, 0.035);
		c = mix(candy_white_col, candy_red_col, max(red, pin * 0.8));
		rough = 0.22;
		spec = 0.65;
		if (!FRONT_FACING) { c *= 0.7; }
	} else if (part < 7.5) {
		// ears: furry outside, pink and bare inside
		float cs = cos(UV.x * 6.2832) * (vcol.a < 0.5 ? 1.0 : -1.0);
		float pink = smoothstep(-0.1, 0.5, cs) * (1.0 - smoothstep(0.75, 1.0, UV.y));
		c = mix(fur(face_col, face_col * 0.55, muzzle_col, rp, 0.3), vec3(0.78, 0.47, 0.48) * (0.85 + 0.15 * n3(rp * 300.0)), pink);
		rough = mix(0.85, 0.55, pink);
		back = vec3(0.6, 0.2, 0.15) * 0.4 * pink;
	} else if (part < 8.5) {
		// gnarled black wood, twisted grain, a sullen red glow deep in its cracks
		float g = n3(vec3(UV.x * 18.0 + UV.y * 26.0, UV.y * 240.0, 3.0));
		float crack = smoothstep(0.78, 0.92, n3(vec3(UV.x * 9.0 + UV.y * 13.0, UV.y * 70.0, 9.0)));
		c = wood_col * (0.75 + 0.5 * g);
		c = mix(c, vec3(0.02, 0.01, 0.01), crack * 0.8);
		emit += ember_col * crack * 0.22;
		rough = 0.75;
		spec = 0.3;
	} else if (part < 9.5) {
		// birch switches: pale bark, dark marks across it, darker at the tips
		float mark = step(0.82, n3(vec3(UV.y * 90.0, UV.x * 2.0, 1.0)));
		c = mix(birch_col, birch_dark_col, max(mark * 0.8, smoothstep(0.7, 1.0, UV.y) * 0.7));
		rough = 0.7;
	} else if (part < 10.5) {
		// red satin ribbon
		c = ribbon_col * (0.85 + 0.25 * pow(1.0 - min(abs(dot(NORMAL, VIEW)), 1.0), 2.0));
		rough = 0.3;
		spec = 0.6;
	} else if (part < 11.5) {
		// holly: glossy dark green, a pale vein
		c = mix(holly_col, holly_col * 2.2, band(UV.x - 0.5, 0.04));
		rough = 0.2;
		spec = 0.7;
	} else if (part < 12.5) {
		c = berry_col;
		rough = 0.15;
		spec = 0.8;
	} else if (part < 13.5) {
		// the jingle bell: gold
		c = gold_col;
		metal = 0.6;
		rough = 0.3;
		spec = 0.6;
		emit += gold_col * 0.08;
	} else {
		// the beard (vertex alpha: 1 the core, 0.8 the moustache, 0.7 clumps, 0.65 wisps): dark brown like his hair up by
		// the face, grizzled grey toward the point (by height, so every clump agrees, and a little along each clump), grey
		// strands through it all; fine strands along the hair (drawn from rest positions: no seams); the core in shade
		// under the clumps, its own clumps (BEARD_CLUMPS ridges) shaded in their grooves; each clump a touch darker where
		// it grows out from under its neighbours
		float layer = vcol.a;
		float t = clamp(0.3 * UV.y + 0.85 * smoothstep(2.1, 1.58, rp.y), 0.0, 1.0);
		float grizzle = n3(vec3(rp.x * 240.0, rp.y * 20.0, rp.z * 240.0));
		grizzle = mix(grizzle, 0.5, smoothstep(0.3, 1.0, fwidth(rp.x * 240.0 + rp.z * 240.0)));
		float strand = n3(vec3(rp.x * 650.0, rp.y * 40.0, rp.z * 650.0));
		strand = mix(strand, 0.5, smoothstep(0.3, 1.0, fwidth(rp.x * 650.0 + rp.z * 650.0)));
		float lock = n3(vec3(rp.x * 200.0, rp.y * 14.0, rp.z * 200.0 + 7.0));
		lock = mix(lock, 0.5, smoothstep(0.3, 1.0, fwidth(rp.x * 200.0 + rp.z * 200.0)));
		vec3 dark = mix(fur_light_col, vcol.rgb, 0.45) * 0.82;
		vec3 grey = mix(vcol.rgb * 1.12, brows_col, 0.38);
		c = mix(dark, grey, smoothstep(0.1, 0.92, t + 0.26 * (grizzle - 0.5)));
		c *= 0.74 + 0.22 * strand + 0.2 * lock;
		if (layer > 0.9) {
			float ridge = pow(0.5 + 0.5 * cos(UV.x * 6.2832 * 14.0 + 0.6 * sin(UV.y * 4.0 + 1.3)), 1.6);
			c *= 0.55 + 0.25 * ridge;
		} else if (layer < 0.75) {
			c *= mix(0.68, 1.0, smoothstep(0.0, 0.3, UV.y));
		}
		// each clump darkens where it turns away from you, into the crease against its neighbours
		if (layer < 0.95) { c *= mix(0.55, 1.0, smoothstep(0.05, 0.6, abs(dot(NORMAL, VIEW)))); }
		if (!FRONT_FACING) { c *= 0.6; }
		rough = 0.7;
		spec = 0.32;
		back = c * 0.15;
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(max(back, vec3(0.0)), vec3(2.2));
	RIM = 0.12;
	RIM_TINT = 0.6;
}
"""
