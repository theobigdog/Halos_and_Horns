# The tall Skeleton Mage (round 4, Dec 6-7 night: Ted asked for the original KayKit skins rebuilt on the tall body;
# "whimsy is just as important as beauty"). The chibi Skeleton Mage, a necromancer from the pit, drawn out on the shared
# skeleton figure (tall_skeleton.gd, SKF: the bones, skull, idle jaw and bat wings are all its). He keeps the Mage's
# identity: the huge floppy witch's hat in raspberry with its rust-leather band, spiked iron studs and the hellfire
# trident glowing in the band's front; the tattered raspberry robe over bare bones with grey frayed edges; the cord
# necklace of little bones and fangs with a skull pendant; the grimoire with its glowing eye; bandaged shins and iron
# anklets; the bone-white skull with the demons' ember eyes. And more whimsy than the chibi had room for:
#   - the hat's crown is crumpled and its tip flops over behind him; a candle stub burns on the brim, and a moth circles
#     its flame (drawn wholly in its shader: no script, no particles); a stitched patch on the crown;
#   - the robe is moth-eaten: holes (cut in the shader) and a ragged, saw-toothed hem; it hangs open down the front over
#     the ribcage and parts below the rope belt over the leg bones, so the bones show through every gap;
#   - his grimoire hangs from the belt on a little chain, its covers nibbled through, two ribbon bookmarks dangling;
#   - his staff is a crooked black stick whose top splits into three claws cradling a small skull, which chomps on the
#     glowing focus orb and has a little flame dancing on its crown.
# Model space at rest (tall_kit.gd: KayKit units, feet at 0, +Z his front, +X his left, the T-pose). Cloth is skinned
# like Krampus's coat (krampus.gd): the robe's body to the spine and chest with the arms' share ramping up slowly over
# the shoulder, the skirt below the belt to four bone-driven panels (RobePanels, below) that follow the thighs and swing
# on a spring. The staff, book and hat are rigid; the flames and the moth move in their shaders (TIME).
# tall_skeleton_mage_bare.gd is the same Mage without the hat: a glowing crack down his skull and the candle melted
# onto its crown instead.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const SKF = preload("res://scripts/tall/tall_skeleton.gd")
const NAME := "TallSkeletonMage"
const LABEL := "Skeleton Mage"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""

# The skeleton figure's options: his own hands (the staff's fist is built here, round the staff as it stands in the
# idle: SKF's fist closes round an axis across the knuckles, which the idle turns forward).
const OPTS := {"hands": false}
# Bare (no hat): his skull cracked, the cracks glowing like his eyes (the figure's own, as on KayKit's bare skulls).
const OPTS_BARE := {"hands": false, "crack": 0.9}

# His crouch (TallRig.crouch): Krampus's hunched stalk (a long robe too), knees forward through the robe's opening.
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
	"keep": {"upperleg.l": 0.88, "upperleg.r": 0.88, "lowerleg.l": 0.86, "lowerleg.r": 0.86},
	"crouched": {"upperleg.l": 0.55, "upperleg.r": 0.55, "lowerleg.l": 0.7, "lowerleg.r": 0.7},
}

# Colours as seen (the shader turns them linear). The KayKit Mage's own: raspberry cloth, rust leather, grey rags.
const PALETTE := {
	"robe": "#761b3c", "robe_dark": "#420c22", "lining": "#5e1d36",
	"rag": "#7f7873", "rag_dark": "#47413e", "sash": "#5a1022", "paint": "#b0161c",
	"band": "#b8653f", "band_dark": "#6b321f", "patch": "#a8703a",
	"iron": "#3d3330", "char": "#140e0c",
	"ember": "#ff5a14",
	"wax": "#ece2c6",
	"wood": "#3b2519",
	"leather": "#5b2e1a", "strap": "#3a2014",
	"pages": "#ddcda4",
	"rope": "#8c6c45",
	"bandage": "#b0a081",
	"ribbon_a": "#d23b2c", "ribbon_b": "#e8b23c",
}

# Part ids (CUSTOM0.w). COLOR.rgb is each vertex's colour as seen; COLOR.a what the part's shader wants of it.
const P_ROBE := 0.0       # the robe: COLOR.a how moth-eaten it is there (0 never .. 1 most)
const P_HAT := 1.0        # the hat's crown (UV: around, along; a stitched patch)
const P_BRIM := 2.0
const P_BAND := 3.0       # the hat band (UV: around, up): the hellfire trident glows in its front
const P_METAL := 4.0
const P_WAX := 5.0        # COLOR.a: how much of the flame's warmth shows through it
const P_WOOD := 6.0       # (UV2.x along the staff: the grain)
const P_LEATHER := 7.0    # COLOR.a: how nibbled (the grimoire's covers)
const P_PAGES := 8.0
const P_ROPE := 9.0
const P_GLOW := 10.0      # embers: the trident, the book's eye, the orb, the little skulls' eyes
const P_BANDAGE := 11.0
const P_RIBBON := 12.0
const P_RAG := 13.0       # grey frayed edges (and the sash)
const P_PAINT := 14.0     # war paint on the bone

# The staff in his right fist. At rest the arm points out to his right; GRIP_DIR is the direction (at rest) that the
# idle turns straight up (measured off the tall rig's hand.r for Krampus: tools/_hand_probe.gd), turned in the fist by
# STAFF_TURN (Krampus's numbers, which keep a staff out of the body in the throw: tools/_krampus_staff.gd).
const GRIP_DIR := Vector3(0.913, -0.395, -0.1)
const STAFF_TURN := Vector3(-20.0, -6.0, 12.0)
# ...then turned again (tools/_r4f_staff.gd --ends=1) so that in the idle it stands nearly upright, its foot out beside
# his right foot and its skull just outside his hat's brim (the run and the rest are StaffGuard's job, below)
const STAFF_TILT := Vector3(-15.0, 10.0, -20.0)
const STAFF_R := 0.021            # the staff's radius in his fist
const STAFF_LOW := -1.08          # where it ends below the fist (along it) ...
const STAFF_TOP := 0.84           # ... and where the claws split off the top (the skull then just under the brim)
const STAFF_SKULL_K := 1.45       # the staff's skull (1: 11 cm tall) and the necklace's pendant
const PENDANT_K := 0.55
const ZS := [0.023, 0.008, -0.007, -0.021]   # SKF's fingers across the hand (z at the knuckles, before x1.2)

# The hat: where its band sits (model space; tipped back and a little to his right), and its brim's reach.
const HAT_Y := 2.262
const HAT_TILT := Vector3(-0.1, 0.0, 0.06)
const BRIM_R := 0.372
const BAND_H := 0.088
# The candle on the brim: its angle round the hat (0 his left, PI/2 his front) and distance from the hat's middle.
const CANDLE_A := 0.62
const CANDLE_R := 0.27
const CANDLE_K := 1.2              # the candle's size (1: 4 cm across)

# The robe's body: [y, half width, half depth, centre z]: hung loose from the shoulders, well clear of the ribs,
# shoulder blades and the pelvis's crests (tall_skeleton.gd cage()).
const TORSO := [[1.31, 0.226, 0.148, -0.012], [1.36, 0.222, 0.146, -0.012], [1.45, 0.212, 0.15, -0.01],
		[1.55, 0.212, 0.16, -0.006], [1.65, 0.218, 0.168, -0.004], [1.75, 0.226, 0.17, -0.006], [1.82, 0.232, 0.16, -0.012],
		[1.87, 0.222, 0.142, -0.02], [1.905, 0.19, 0.12, -0.028], [1.93, 0.135, 0.092, -0.035], [1.95, 0.085, 0.07, -0.04]]
# The skirt below the belt (its top tucked up inside the body under the belt), out over the hip bones to mid-shin.
const SKIRT := [[1.38, 0.212, 0.138, -0.012], [1.31, 0.218, 0.143, -0.012], [1.22, 0.236, 0.156, -0.01],
		[1.12, 0.254, 0.17, -0.006], [0.95, 0.27, 0.188, 0.0], [0.75, 0.285, 0.206, 0.004], [0.55, 0.296, 0.22, 0.006],
		[0.38, 0.305, 0.228, 0.008]]
const BELT_Y := 1.328
const HEM_Y := 0.43
const ARM_Y := 1.8213
const ARM_Z := -0.008
const BOOK_A := 0.36              # the grimoire's angle round him (0 his left side, PI/2 his front)
const BOOK_Y := 1.075

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	add_body(sk, slot, role, skin_hex, true)


static func hull() -> PackedVector3Array:
	return hull_for(true)


# His body for a slot; `hat`: the witch's hat, else his bare skull with its glowing crack and candle stub.
static func add_body(sk: Skeleton3D, slot: String, role: String, skin_hex: String, hat: bool) -> void:
	var panels := RobePanels.ensure_bones(sk)   # (before SKF.add's first K.put makes the skin)
	var bone := SKF.material(skin_hex, SKF.EYE_DEMON, 1.0)
	match slot:
		"head":
			SKF.add(sk, "head", role, skin_hex, OPTS if hat else OPTS_BARE)
			K.hang(sk, "head", "SkMage_Paint", _paint_mesh(OPTS if hat else OPTS_BARE), material(false))
			if hat:
				K.hang(sk, "head", "SkMage_Hat", _hat_mesh(), material(true))
			else:
				K.hang(sk, "head", "SkMage_Candle", _bare_mesh(), material(false))
			var c: Array = _candle_frame(hat)
			var fl := K.hang(sk, "head", "SkMage_Flame", _flame_mesh(c[0] + (c[1] as Vector3) * 0.087, c[1], 0.052, 0.0135, 0.3),
					flame_material())
			_no_shadow(fl)
			var mo := K.hang(sk, "head", "SkMage_Moth", _moth_mesh(), moth_material(c[0] + (c[1] as Vector3) * 0.11, c[1]))
			_no_shadow(mo)
		"upper":
			SKF.add(sk, "upper", role, skin_hex, OPTS)
			K.put(sk, "SkMage_Bones", _bones_mesh(), bone)
			K.put(sk, "SkMage_Robe", RobePanels.remapped(_robe_mesh(), sk, panels), material(true))
			K.put(sk, "SkMage_Staff", _staff_mesh(), material(false))
			var top: Array = _staff_skull_frame()
			var basis: Basis = top[1]
			var sf := K.hang(sk, "hand.r", "SkMage_StaffFlame", _flame_mesh((top[0] as Vector3) + basis.y * 0.077 * STAFF_SKULL_K, basis.y, 0.058, 0.014, 0.7),
					flame_material())
			_no_shadow(sf)
			if sk.get_node_or_null("StaffGuard") == null:
				var sg := StaffGuard.new()
				sg.name = "StaffGuard"
				sg.hat = sk.find_child("SkMage_Hat", true, false) != null
				sk.add_child(sg)
		"lower":
			SKF.add(sk, "lower", role, skin_hex, OPTS)
			K.put(sk, "SkMage_Skirt", RobePanels.remapped(_skirt_mesh(), sk, panels), material(true))
			K.put(sk, "SkMage_Legs", _legs_mesh(), material(false))
			# (the robe shortens his stride a little, a sneak's a lot: gown_modifier.gd, before the rig's crouch)
			var swing: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			swing.name = "RobeStride"
			swing.keep = LEG_SWING["keep"]
			swing.crouched = LEG_SWING["crouched"]
			sk.add_child(swing)
			if panels and sk.get_node_or_null("RobePanels") == null:
				var rp := RobePanels.new()
				rp.name = "RobePanels"
				sk.add_child(rp)


static func _no_shadow(att: Node) -> void:
	for mi in att.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(mi as MeshInstance3D).extra_cull_margin = 2.0   # (the moth's mesh is built at the origin; its shader flies it)


# The points crowns sit on, in head-bone space. With the hat: its band and the crown's lower part (the horns grow out
# through the hat above the band, as on the KayKit Mage); bare: the skull's own.
static func hull_for(hat: bool) -> PackedVector3Array:
	if not hat:
		return SKF.hull(OPTS_BARE)
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	var xf := _hat_xf()
	var fit := _hat_fit()
	for k in 6:
		var y := lerpf(-0.004, 0.2, k / 5.0)
		var m := _cone_k(y / 0.6)
		for j in 24:
			var a := TAU * j / 24.0
			out.append(to_bone * (xf * Vector3(cos(a) * (fit.x * m + 0.008), y, sin(a) * (fit.y * m + 0.008))))
	_cache["hull"] = out
	return out


# The team's horns sit on the hull (Characters._crown): he brings no crown of his own.
static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


# The skeleton figure's bat wings: bone struts and the demons' own membrane (tagged for wing_motion.gd).
static func wings(skin := "") -> Node3D:
	return SKF.wings(skin, OPTS)


# ================================================================ the robe's panels: bone-driven

# (as Krampus's coat, krampus.gd CoatPanels, with the robe's own bones.) The skirt below the belt hangs from four
# panels, front and back on each side, each a helper bone added to the skeleton (children of the hips, at rest exactly
# on them, so without this node the skirt just follows the hips). Every frame, after the animation and the crouch, each
# panel turns about its hip joint after the thigh on its side: a front panel goes with the thigh as the knee comes
# forward and only a little as it swings back, a back panel the other way round (and it minds the heel kicking up
# behind), both go out with a leg swung wide. On top of that each is a loose spring: the hem trails as he sets off,
# swings on as he stops, flares as he turns and stirs while he stands about, but never in through the leg. The grimoire
# rides the front-left panel, so it bumps along on his thigh.
class RobePanels extends SkeletonModifier3D:
	const BONES := ["robe.fl", "robe.fr", "robe.bl", "robe.br"]
	# in the meshes (tall_kit's Bag only knows the Knight's bones) the panels are written as these IK helpers, which
	# nothing is skinned to, and swapped for the real panel bones (or the hips) when the robe is put on a skeleton
	const STANDINS := ["kneeIK.l", "kneeIK.r", "elbowIK.l", "elbowIK.r"]
	const STIFF := 105.0           # spring: about 1.6 swings a second (a heavy, ragged robe)
	const DAMP := 5.5              # (underdamped: a swing and a smaller one back)
	const SHOVE := 0.014           # radians of swing per m/s2 of his acceleration
	const MOST := 0.42             # the most the spring adds, radians

	var _b := []
	var _hips := -1
	var _legs := []
	var _th := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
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

	# Adds the panel bones (once; false if the skin was made already without them: the robe then follows the hips).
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

	# A mesh with its stand-in bones swapped for the panels (or for the hips).
	static func remapped(mesh: ArrayMesh, sk: Skeleton3D, panels: bool) -> ArrayMesh:
		var key := "panels" if panels else "hips"
		if mesh.has_meta(key):
			return mesh.get_meta(key)
		var swap := {}
		for i in 4:
			swap[load("res://scripts/tall/tall_kit.gd").bone_index(STANDINS[i])] = sk.find_bone(BONES[i]) if panels else load("res://scripts/tall/tall_kit.gd").bone_index("hips")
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

	# How far each panel goes with the legs (no spring): [pitch forward, roll out] for fl, fr, bl, br.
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
			var pitch := atan2(d.z, -d.y) - 0.035
			var calf := atan2(c.z, -c.y) + 0.062 - 0.03
			var roll := asin(clampf(d.x * side, -1.0, 1.0))
			var ro := maxf(roll, 0.0) * 0.9 + minf(roll, 0.0) * 0.4
			out[s] = Vector2(minf(maxf(pitch, 0.0) * 0.97, 0.85) + minf(pitch, 0.0) * 0.12, ro)
			out[s + 2] = Vector2(maxf(minf(minf(pitch, calf), 0.0) * 1.02, -0.95) + maxf(pitch, 0.0) * 0.12, ro)
		return out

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
			var stir := Vector2(0.03 * sin(_t * 1.05 + _ph + i * 1.7) + 0.012 * sin(_t * 2.1 + i), 0.022 * sin(_t * 0.85 + _ph * 1.3 + i * 2.1))
			var push := Vector2(-shove.z, -shove.x * side) * SHOVE + Vector2(0.0, absf(_spin) * 0.045)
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


# ================================================================ the staff's guard: never through the robe

# The run swings his right fist across in front of his belly, and a staff as long as he is tall then goes in through his
# robe, or past his face and through his hat's brim (tools/_r4f_staff.gd: no one turn of it in the fist keeps it clear
# in every animation). So every frame, after the animation and the crouch, this checks points along the staff against
# his robe's body and skirt (each point taken back to the rest pose of the spine bone it is level with), his skull, his
# hat and the room his wings need behind his shoulders, and if any is inside, turns the fist about the grip just as far
# as it takes (5 degree steps, at most 75), tipping the staff's top out, forward or back, whichever needs least, eased
# so it never jumps: a twist of the wrist, as anyone carrying a staff would.
class StaffGuard extends SkeletonModifier3D:
	const M = preload("res://scripts/tall/tall_skeleton_mage.gd")
	const KK = preload("res://scripts/tall/tall_kit.gd")
	const STEP := deg_to_rad(5.0)
	const MOST := 15
	const EASE := 18.0          # how fast the turn that keeps it clear follows (1/s)
	const LAG := 6.0            # how fast the staff follows the fist's own turns (1/s)
	const ALONG := [0.12, 0.22, 0.32, 0.42, 0.52, 0.62, 0.72, 0.8, 0.9, 0.99, 1.07, -0.12, -0.25, -0.4, -0.55, -0.7, -0.85]

	var hat := true
	var _hand := -1
	var _head := -1
	var _bones := []
	var _rest_h := Transform3D()
	var _rest_head := Transform3D()
	var _sd := Vector3.UP
	var _fd := Vector3.UP
	var _known := false
	var _last_w := -1
	var _ordered := false
	var _grip := Vector3.ZERO
	var _dax := Vector3.UP
	var _tabs := []
	var _hat_xf := Transform3D()

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if not _ordered:
			_ordered = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _hand < 0:
			_hand = sk.find_bone("hand.r")
			_head = sk.find_bone("head")
			for bn in ["hips", "spine", "chest"]:
				_bones.append(sk.find_bone(bn))
			if _hand < 0 or _head < 0 or _bones.has(-1):
				_hand = -2
				return
			_rest_h = sk.get_bone_global_rest(_hand)
			_rest_head = sk.get_bone_global_rest(_head)
			_grip = M._grip()
			_dax = M._dax()
			_hat_xf = M._hat_xf()
			for tab in [M.TORSO, M.SKIRT]:
				_tabs.append([M._col(tab, 1), M._col(tab, 2), M._col(tab, 3)])
		if _hand < 0:
			return
		var g := sk.get_bone_global_pose(_hand)
		var hm := g * _rest_h.affine_inverse()
		var gp := hm * _grip
		var dp := (hm.basis * _dax).normalized()
		var bodies := []
		for b in _bones:
			bodies.append((sk.get_bone_global_pose(b) * sk.get_bone_global_rest(b).affine_inverse()).affine_inverse())
		var head_m := sk.get_bone_global_pose(_head) * _rest_head.affine_inverse()
		var keep := [bodies, head_m * Vector3(0.0, 2.19, -0.01), head_m * _hat_xf, head_m * Vector3(0.0, 2.04, 0.05)]
		var chest_m: Transform3D = (bodies[2] as Transform3D).affine_inverse()
		var cb := chest_m.basis.orthonormalized()
		var dt := clampf(delta, 0.0, 0.1)
		# the staff has weight: it follows the fist's turns a little behind (as seen from his chest), so a run's quick
		# swings of the arm sway it rather than whip it round
		var dc := cb.inverse() * dp
		if not _known:
			_known = true
			_sd = dc
			_fd = dc
		_sd = _sd.slerp(dc, 1.0 - exp(-dt * LAG)).normalized()
		var want := cb * _sd
		# then clear of him: tipped out from his middle, forward, back or between, as little as will do
		var out := gp - chest_m * Vector3(0.0, 1.5, -0.01)
		out = (out - want * out.dot(want))
		out = out.normalized() if out.length() > 0.01 else cb.x
		var fwd := cb.z
		fwd = (fwd - want * fwd.dot(want) - out * fwd.dot(out)).normalized()
		var ways := [out, (out + fwd).normalized(), (out - fwd).normalized(), fwd, -fwd]
		var fin := want
		if not _clear(keep, gp, want):
			fin = Basis(want.cross(out).normalized(), STEP * MOST) * want
			for k in range(1, MOST + 1):
				var pick := -1
				for wi in ways.size():
					if _clear(keep, gp, Basis(want.cross(ways[wi]).normalized(), STEP * k) * want):
						if pick < 0 or wi == _last_w:
							pick = wi
				if pick >= 0:
					fin = Basis(want.cross(ways[pick]).normalized(), STEP * k) * want
					_last_w = pick
					break
		_fd = _fd.slerp(cb.inverse() * fin, 1.0 - exp(-dt * EASE)).normalized()
		var to := cb * _fd
		if to.dot(dp) > 0.99999:
			return
		var r := Basis(Quaternion(dp, to))
		var ng := Transform3D(r * g.basis, gp + r * (g.origin - gp))
		var local := sk.get_bone_global_pose(sk.get_bone_parent(_hand)).affine_inverse() * ng
		sk.set_bone_pose_rotation(_hand, local.basis.get_rotation_quaternion())
		sk.set_bone_pose_position(_hand, local.origin)

	# Whether every one of a few points along the staff (each with the staff's girth there: its skull is fat) is clear of
	# his robe, his skull and his hat.
	func _clear(keep: Array, gp: Vector3, d: Vector3) -> bool:
		var bodies: Array = keep[0]
		var skull: Vector3 = keep[1]
		var hx: Transform3D = keep[2]
		for s in ALONG:
			var q: Vector3 = gp + d * float(s)
			var w := 0.09 if float(s) > M.STAFF_TOP else 0.025
			if q.distance_to(skull) < 0.24 + w or q.distance_to(keep[3]) < 0.15 + w:
				return false
			if hat:
				var h := hx.affine_inverse() * q
				if h.y > -0.06 - w and h.y < 0.08 + w and Vector2(h.x, h.z).length() < M.BRIM_R + 0.03 + w:
					return false
				if h.y >= 0.08 and h.y < 0.42 and Vector2(h.x, h.z + 0.08 * smoothstep(0.2, 0.4, h.y)).length() < 0.19 + w:
					return false
			var r: Vector3 = (bodies[0] as Transform3D) * q
			var bi := 0 if r.y < 1.33 else (1 if r.y < 1.6 else 2)
			if bi > 0:
				r = (bodies[bi] as Transform3D) * q
			# (behind his shoulders is where his wings are)
			var c: Vector3 = (bodies[2] as Transform3D) * q
			if c.z < -0.14 + w and c.y > 1.55 and c.y < 2.6 and absf(c.x) < 1.0:
				return false
			if r.y < 0.45 or r.y > 2.0:
				continue
			var t: Array = _tabs[0] if r.y > 1.33 else _tabs[1]
			var hw: float = KK.curve(t[0], minf(r.y, 1.95)) + 0.015 + w
			var hd: float = KK.curve(t[1], minf(r.y, 1.95)) + 0.015 + w
			var zc: float = KK.curve(t[2], minf(r.y, 1.95))
			if Vector2(r.x / hw, (r.z - zc) / hd).length() < 1.0:
				return false
		return true


# ================================================================ weights

static func _col(table: Array, k: int) -> Array:
	return table.map(func(r): return [r[0], r[k]])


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


# The robe's body (Ted, Dec 6: no "tinker-toy" shoulders): the torso's bones, smooth, and the upper arm's share ramping
# up slowly across the shoulder (`arm_k` < 1 for things lying over it, like the collar). Only the upper arm: the sleeve
# ends above the elbow, so the forearm's bend never drags it.
static func _robe_w(p: Vector3, arm_k := 1.0) -> Dictionary:
	var u := smoothstep(0.13, 0.42, absf(p.x)) * smoothstep(1.55, 1.76, p.y) * arm_k
	var out := {}
	if u < 0.999:
		var t := K.auto_weights(p, ["hips", "spine", "chest", "head"], 4.0)
		for k in t:
			out[k] = t[k] * (1.0 - u)
	if u > 0.001:
		var arm := "upperarm.l" if p.x > 0.0 else "upperarm.r"
		out[arm] = out.get(arm, 0.0) + u
	return _top4(out)


# The skirt: from the hips at the belt to the four panels further down, front or back by the angle round him, left or
# right by the side; what lies on it (the belt's tails, the grimoire's chain) takes the weights of the skirt under it.
static func _skirt_w(p: Vector3) -> Dictionary:
	var dz := p.z - 0.01
	var a := absf(atan2(p.x, dz))
	var h := smoothstep(1.38, 1.02, p.y)
	var fr := smoothstep(2.05, 1.05, a)
	var sl := smoothstep(-0.22, 0.22, p.x / maxf(Vector2(p.x, dz).length(), 0.001))
	var out := {}
	var base := _robe_w(p)
	for k in base:
		out[k] = base[k] * (1.0 - h)
	var st: Array = RobePanels.STANDINS
	out[st[0]] = h * sl * fr + 0.0001
	out[st[1]] = h * (1.0 - sl) * fr + 0.0001
	out[st[2]] = h * sl * (1.0 - fr) + 0.0001
	out[st[3]] = h * (1.0 - sl) * (1.0 - fr) + 0.0001
	return _top4(out)


# Weights blended along a strand from what holds its top (a) to what holds its bottom (b), by height.
static func _strand_w(p: Vector3, y0: float, y1: float, wa: Dictionary, wb: Dictionary) -> Dictionary:
	var t := clampf((y0 - p.y) / maxf(y0 - y1, 0.001), 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	var out := {}
	for k in wa:
		out[k] = wa[k] * (1.0 - t)
	for k in wb:
		out[k] = out.get(k, 0.0) + wb[k] * t
	return _top4(out)


# ================================================================ shapes

static func _torso_pt(y: float, a: float) -> Vector3:
	var hw := K.curve(_col(TORSO, 1), y)
	var hd := K.curve(_col(TORSO, 2), y)
	var zc := K.curve(_col(TORSO, 3), y)
	var c := cos(a)
	var s := sin(a)
	var fold := 1.0 + 0.022 * sin(a * 6.0 + 1.1) * smoothstep(1.72, 1.42, y)
	return Vector3(signf(c) * pow(absf(c), 0.8) * hw * fold, y, zc + signf(s) * pow(absf(s), 0.8) * hd * fold)


static func _skirt_pt(y: float, a: float) -> Vector3:
	var hw := K.curve(_col(SKIRT, 1), y)
	var hd := K.curve(_col(SKIRT, 2), y)
	var zc := K.curve(_col(SKIRT, 3), y)
	var c := cos(a)
	var s := sin(a)
	var fold := 1.0 + 0.04 * sin(a * 7.0 + 1.3) * smoothstep(1.22, 0.7, y) + 0.015 * sin(a * 13.0 + 0.4) * smoothstep(1.0, 0.5, y)
	return Vector3(signf(c) * pow(absf(c), 0.8) * hw * fold, y, zc + signf(s) * pow(absf(s), 0.8) * hd * fold)


# Half the robe's opening down his front (metres across), from the collar to the belt, where it closes.
static func _open(y: float) -> float:
	return K.curve([[1.31, 0.0], [1.345, 0.0], [1.42, 0.04], [1.55, 0.075], [1.7, 0.095], [1.85, 0.1], [1.95, 0.08]], y)


# Half the skirt's opening (radians round him): wider toward the hem, so a knee coming forward goes out through it.
static func _gap(y: float) -> float:
	return K.curve([[0.38, 0.8], [0.7, 0.64], [1.0, 0.44], [1.2, 0.27], [1.31, 0.15], [1.38, 0.13]], y)


# The hem's tatters at u (0..1 round the skirt): long ragged points of uneven length.
static func _tatter(u: float, teeth: float, depth: float, seed: float) -> float:
	var f := u * teeth + 0.3
	var k := floorf(f)
	var tri := 1.0 - absf((f - k) * 2.0 - 1.0)
	var d := depth * (0.35 + 0.65 * K.hash1(k * 3.1 + seed))
	return d * pow(tri, 1.3) + 0.008 * K.noise2(u * 40.0, seed)


# A sheet of rows (each the same length) with a colour per vertex: `cols[i][j]`. UV = (j, i) as fractions.
static func _sheet(b, rows: Array, cols: Array, out: Callable, wrap := false) -> void:
	var n: int = rows[0].size()
	var base: int = b.v.size()
	for i in rows.size():
		for j in n:
			b.cur_col = cols[i][j]
			b.add(rows[i][j], Vector2(float(j) / maxf(n - 1, 1), float(i) / maxf(rows.size() - 1, 1)))
	var cn := n if wrap else n - 1
	for i in rows.size() - 1:
		for j in cn:
			var j2 := (j + 1) % n
			var a := base + i * n + j
			var bb := base + i * n + j2
			var c := base + (i + 1) * n + j2
			var d := base + (i + 1) * n + j
			var o: Vector3 = out.call((b.v[a] + b.v[bb] + b.v[c] + b.v[d]) * 0.25)
			b.tri(a, bb, c, o)
			b.tri(a, c, d, o)


static func _c(key: String, a := 0.0) -> Color:
	var c := Color(PALETTE[key])
	c.a = a
	return c


static func _mix(a: Color, b: Color, t: float) -> Color:
	return a.lerp(b, clampf(t, 0.0, 1.0))


# ================================================================ the robe (upper: body, collar, sleeves, belt)

static func _robe_mesh() -> ArrayMesh:
	if _cache.has("robe"):
		return _cache["robe"]
	var b := K.Bag.new()
	b.paint(_c("robe"), P_ROBE)
	# the body: open down the front from the collar to the belt (the ribcage shows), round the back
	b.use(_robe_w)
	b.group()
	var rows := []
	var cols := []
	var cn := 44
	var edges := [[], []]
	for i in 27:
		var y := lerpf(1.31, 1.95, float(i) / 26.0)
		var hw := K.curve(_col(TORSO, 1), y)
		var o := _open(y)
		var a_e := acos(clampf(pow(maxf(o, 0.0) / hw, 1.25), 0.0, 1.0))   # (the curve dips under 0 by the belt: no power of that)
		var g := PI * 0.5 - a_e
		var row := []
		var crow := []
		for j in cn + 1:
			var a := PI * 0.5 - g - (TAU - 2.0 * g) * float(j) / cn
			var p := _torso_pt(y, a)
			row.append(p)
			var near_edge := 1.0 - minf(j, cn - j) / 2.0 if o > 0.001 else 0.0
			var col := _mix(_c("robe"), _c("robe_dark"), 0.35 * smoothstep(1.5, 1.31, y) + 0.25 * maxf(near_edge, 0.0))
			col.a = 0.12 + 0.2 * smoothstep(1.6, 1.35, y) + 0.25 * smoothstep(1.83, 1.92, y) * smoothstep(0.1, 0.2, absf(p.x))
			crow.append(col)
		rows.append(row)
		cols.append(crow)
		if o > 0.001:
			edges[0].append(row[0])
			edges[1].append(row[cn])
	_sheet(b, rows, cols, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.01), false)
	# a rolled grey edge down each side of the opening
	b.paint(_c("rag"), P_RAG)
	for e in edges:
		var path := K.spline(e, 30)
		b.use(func(p: Vector3) -> Dictionary: return _robe_w(p))
		b.group()
		b.round_tube(path, Vector3.BACK, 6, func(_t: float) -> float: return 0.0065, true)
	# the collar: a stand-up collar, ragged along its top, round the back and sides of the neck
	b.use(func(p: Vector3) -> Dictionary: return _robe_w(p, 0.3))
	b.group()
	rows = []
	cols = []
	var ccn := 30
	for i in 6:
		var t := float(i) / 5.0
		var row := []
		var crow := []
		for j in ccn + 1:
			var u := float(j) / ccn
			var a := -PI * 0.5 + lerpf(-1.75, 1.75, u)
			var hw := lerpf(0.118, 0.175, pow(t, 0.8))
			var hd := lerpf(0.098, 0.15, pow(t, 0.8))
			var zc := lerpf(-0.038, -0.058, t)
			var y := lerpf(1.922, 2.03, t) - 0.045 * pow(absf(cos(a)), 1.5) * t
			if i == 5:
				y -= _tatter(u, 9.0, 0.035, 7.0)
			row.append(Vector3(cos(a) * hw, y, zc + sin(a) * hd))
			var col := _mix(_c("robe"), _c("rag"), 0.75 * smoothstep(0.6, 1.0, t))
			col.a = 0.0
			crow.append(col)
		rows.append(row)
		cols.append(crow)
	b.paint(_c("robe"), P_ROBE)
	_sheet(b, rows, cols, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.045), false)
	# the sleeves: short and roomy, ragged above the elbow (the forearm's bones bare)
	for side: float in [-1.0, 1.0]:
		b.use(_robe_w)
		b.group()
		rows = []
		cols = []
		var n := 16
		var sn := 20
		for i in n + 1:
			var x0 := lerpf(0.14, 0.52, float(i) / n)
			var row := []
			var crow := []
			for j in sn:
				var a := TAU * j / sn
				var x := x0
				if i == n:
					x += _tatter(float(j) / sn, 5.0, 0.07, 3.0 + side)
				var r := K.curve([[0.14, 0.084], [0.25, 0.078], [0.36, 0.074], [0.46, 0.084], [0.6, 0.11]], x)
				var crease := 1.0 + 0.05 * sin(a * 5.0 + x * 23.0) * smoothstep(0.3, 0.5, x)
				crease *= 1.0 - 0.17 * sin(a) * (1.0 - smoothstep(0.35, 0.5, x))   # (snug over the shoulder, roomy below)
				# (it hangs: the cloth sags below the arm, more toward the cuff)
				var sag := 0.012 * smoothstep(0.25, 0.55, x) * (1.0 - sin(a)) * 0.5
				row.append(Vector3(x * side, ARM_Y + 0.002 + sin(a) * r * crease - sag, ARM_Z + cos(a) * r * crease))
				var col := _mix(_c("robe"), _c("rag_dark"), 0.7 * smoothstep(0.47, 0.54, x0))
				col.a = 0.15 + 0.4 * smoothstep(0.35, 0.5, x0)
				crow.append(col)
			rows.append(row)
			cols.append(crow)
		_sheet(b, rows, cols, func(p: Vector3) -> Vector3: return Vector3(0.0, p.y - ARM_Y, p.z - ARM_Z), true)
	# the rope belt: two strands twisted, knotted at his front left, its tails hanging down the skirt
	b.paint(_c("rope"), P_ROPE)
	var ring := []
	for i in 73:
		var a := TAU * float(i % 72) / 72.0
		var p := _torso_pt(BELT_Y, a)
		var zc := K.curve(_col(TORSO, 3), BELT_Y)
		ring.append(p + Vector3(p.x, 0.0, p.z - zc).normalized() * 0.011)
	var fr: Array = K.frames(ring, Vector3.UP)
	for st in 2:
		var strand := []
		for i in ring.size():
			var th := PI * st + float(i % 72) * TAU * 14.0 / 72.0
			var f: Array = fr[i]
			strand.append((ring[i] as Vector3) + ((f[0] as Vector3) * cos(th) + (f[1] as Vector3) * sin(th)) * 0.0058)
		b.use(_robe_w)
		b.group()
		b.round_tube(strand, Vector3.UP, 6, func(_t: float) -> float: return 0.0068, false)
	var ka := PI * 0.5 - 0.62
	var kp := _torso_pt(BELT_Y, ka)
	var kn := Vector3(kp.x, 0.0, kp.z + 0.012).normalized()
	b.use(_robe_w)
	b.group()
	b.blob(kp + kn * 0.022, 6, 10, func(d: Vector3) -> Vector3:
		return Vector3(d.x * 0.024, d.y * 0.02, d.z * 0.019) * (1.0 + 0.12 * sin(d.x * 9.0 + d.y * 7.0)))
	for k in 2:
		var pts := []
		var lo := 1.06 if k == 0 else 1.13
		for i in 7:
			var y := lerpf(BELT_Y - 0.012, lo, float(i) / 6.0)
			var a := ka + (0.05 if k == 0 else -0.07) * float(i) / 6.0
			var p := _skirt_pt(y, a)
			var zc := K.curve(_col(SKIRT, 3), y)
			pts.append(p + Vector3(p.x, 0.0, p.z - zc).normalized() * (0.016 + 0.006 * k))
		var path := K.spline(pts, 18)
		b.use(func(p: Vector3) -> Dictionary: return _skirt_w(_nearest(path, p)))
		b.group()
		b.paint(_c("rope"), P_ROPE)
		b.round_tube(path, Vector3.BACK, 6, func(t: float) -> float: return 0.0075 * (1.0 - 0.15 * t), true)
		# a frayed tassel at its end
		var end: Vector3 = path[path.size() - 1]
		var dn: Vector3 = (end - (path[path.size() - 3] as Vector3)).normalized()
		b.group()
		b.round_tube([end - dn * 0.004, end + dn * 0.012, end + dn * 0.035], Vector3.BACK, 7, func(t: float) -> float:
			return lerpf(0.009, 0.014, t) * (1.0 - smoothstep(0.75, 1.0, t) * 0.7), true)
	_sash(b)
	# the necklace's cord (its bones are in _bones_mesh): round his neck, dipping to the pendant on his breastbone
	b.paint(_c("strap"), P_ROPE)
	b.use(["chest"])
	b.group()
	b.round_tube(_necklace_path(), Vector3.UP, 5, func(_t: float) -> float: return 0.0038, true)
	# the little skulls' ember eyes (the pendant's)
	b.paint(_c("ember"), P_GLOW)
	b.use(["chest"])
	var pf: Array = _pendant_frame()
	_mini_skull_eyes(b, pf[0], pf[1], PENDANT_K)
	_cache["robe"] = b.commit()
	return _cache["robe"]


# The sash (the KayKit Mage's): dark crimson, from his left shoulder across the open front to his right hip and round
# the back, its ember sigils glowing on the front. It lies on the robe's body (and across the gap over the ribs, clear of
# them), skinned as the robe under it.
static func _sash_pt(a: float) -> Array:
	var y := 1.6
	var p := Vector3.ZERO
	for it in 3:
		p = _torso_pt(y, a)
		y = 1.6 + 1.05 * p.x
	var zc := K.curve(_col(TORSO, 3), y)
	var n := Vector3(p.x, 0.0, p.z - zc).normalized()
	return [p + n * 0.014, n]


static func _sash(b) -> void:
	var loop := []
	var cn := 64
	for i in cn + 1:
		var a := PI * 0.5 + TAU * float(i % cn) / cn
		loop.append(_sash_pt(a)[0])
	b.paint(_c("sash"), P_RAG)
	b.use(_robe_w)
	b.group()
	var w := 0.03
	b.sweep(loop, Vector3.BACK, 8, func(_i: int, j: int) -> Vector2:
		var q: Array = [Vector2(w, 0.0), Vector2(w - 0.003, 0.003), Vector2(0.0, 0.0038), Vector2(-w + 0.003, 0.003),
				Vector2(-w, 0.0), Vector2(-w + 0.003, -0.003), Vector2(0.0, -0.0035), Vector2(w - 0.003, -0.003)]
		return q[j], false)
	# the sigils: little glowing crescents and rings along its front
	b.paint(_c("ember"), P_GLOW)
	for k in 3:
		var a: float = PI * 0.5 + [-0.62, -0.05, 0.5][k]
		var s0: Array = _sash_pt(a)
		var s1: Array = _sash_pt(a + 0.02)
		var c: Vector3 = (s0[0] as Vector3) + (s0[1] as Vector3) * 0.004
		var n: Vector3 = s0[1]
		var t := ((s1[0] as Vector3) - (s0[0] as Vector3)).normalized()
		var u := n.cross(t).normalized()
		var arc := []
		var span := TAU * (0.72 if k != 1 else 1.0)
		var m := 14
		for i in m + 1:
			var th := 1.1 + span * float(i) / m
			arc.append(c + (t * cos(th) + u * sin(th)) * (0.0125 if k != 1 else 0.009))
		b.group()
		b.round_tube(arc, n, 4, func(_t: float) -> float: return 0.0019, true)
		if k == 1:
			b.group()
			b.blob(c + n * 0.001, 3, 6, func(d: Vector3) -> Vector3: return d * 0.0035)


# The point of a path nearest p.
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


# ================================================================ the skirt (lower: skirt, grimoire)

static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.paint(_c("robe"), P_ROBE)
	b.use(_skirt_w)
	b.group()
	var cn := 56
	var hem := []
	for j in cn + 1:
		hem.append(HEM_Y - _tatter(float(j) / cn, 11.0, 0.11, 1.0))
	var rows := []
	var cols := []
	var nr := 24
	for i in nr + 1:
		var t := float(i) / nr
		var row := []
		var crow := []
		for j in cn + 1:
			var y := lerpf(1.38, hem[j], t)
			var g := _gap(y)
			var a := PI * 0.5 - g - (TAU - 2.0 * g) * float(j) / cn
			var p := _skirt_pt(y, a)
			row.append(p)
			var up := y - float(hem[j])
			var col := _mix(_c("robe"), _c("robe_dark"), 0.2 * smoothstep(1.2, 0.8, y))
			col = _mix(col, _c("rag_dark"), 0.65 * smoothstep(0.1, 0.0, up))
			col = _mix(col, _c("robe_dark"), 0.3 * (1.0 - minf(j, cn - j) / 2.0))
			col.a = 0.15 + 0.55 * smoothstep(1.0, 0.55, y)
			crow.append(col)
		rows.append(row)
		cols.append(crow)
	_sheet(b, rows, cols, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), false)
	# rolled grey edges down the opening, from the belt to the hem's first points
	b.paint(_c("rag"), P_RAG)
	for e in [0, cn]:
		var pts := []
		for i in range(0, nr + 1, 2):
			pts.append(rows[i][e])
		var path := K.spline(pts, 26)
		b.use(func(p: Vector3) -> Dictionary: return _skirt_w(_nearest(path, p)))
		b.group()
		b.round_tube(path, Vector3.BACK, 6, func(_t: float) -> float: return 0.0065, true)
	_grimoire(b)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# The grimoire's frame on his left hip: [centre, its basis: x along the cover (toward his front), y up, z out from him].
static func _book_frame() -> Array:
	var a := BOOK_A
	var p := _skirt_pt(BOOK_Y, a)
	var zc := K.curve(_col(SKIRT, 3), BOOK_Y)
	var n := Vector3(p.x, 0.0, p.z - zc).normalized()
	var bz := n
	var by := Vector3.UP
	var bx := by.cross(bz).normalized()
	var basis := Basis(bx, by, bz).rotated(bz, -0.1)
	return [p + n * 0.036, basis]


# The moth-eaten grimoire chained to the belt: nibbled leather covers, a page block, iron corners, the glowing eye on
# its front, two ribbon bookmarks hanging out of the bottom. Rigid on the front-left panel (it bumps along on the thigh).
static func _grimoire(b) -> void:
	var fr: Array = _book_frame()
	var c: Vector3 = fr[0]
	var bs: Basis = fr[1]
	var W := 0.065
	var H := 0.085
	var T := 0.026
	var panel: String = RobePanels.STANDINS[0]
	b.use([panel])
	b.paint(_c("leather", 0.7), P_LEATHER)
	for sz: float in [-1.0, 1.0]:
		SKF.knob(b, c + bs.z * sz * (T - 0.004), Vector3(W, H, 0.0055), bs, 4, 12, 0.22)
	# the spine: rounded, along the cover's back edge
	b.group()
	var sp := []
	for i in 5:
		sp.append(c - bs.x * (W - 0.002) + bs.y * lerpf(-H, H, float(i) / 4.0))
	b.sweep(sp, bs.x, 8, func(_i: int, j: int) -> Vector2:
		var a := PI * 0.5 + PI * float(j) / 7.0
		return Vector2(cos(a) * 0.012, sin(a) * T), true)
	b.paint(_c("pages"), P_PAGES)
	SKF.knob(b, c + bs.x * 0.002, Vector3(W - 0.006, H - 0.006, T - 0.008), bs, 4, 10, 0.2)
	# iron corners on the front cover, a strap and buckle across the fore-edge
	b.paint(_c("iron"), P_METAL)
	for cx: float in [-1.0, 1.0]:
		for cy: float in [-1.0, 1.0]:
			SKF.knob(b, c + bs.x * cx * (W - 0.008) + bs.y * cy * (H - 0.008) + bs.z * (T + 0.002), Vector3(0.011, 0.011, 0.003), bs, 3, 6, 0.4)
	b.paint(_c("strap"), P_LEATHER)
	SKF.knob(b, c + bs.x * (W - 0.004) + bs.y * 0.005, Vector3(0.012, 0.011, T + 0.006), bs, 3, 8, 0.3)
	b.paint(_c("iron"), P_METAL)
	SKF.knob(b, c + bs.x * (W - 0.012) + bs.y * 0.005 + bs.z * (T + 0.007), Vector3(0.006, 0.008, 0.003), bs, 3, 6, 0.5)
	# the eye: a glowing almond on the front cover, a slit pupil across it
	b.paint(_c("ember"), P_GLOW)
	SKF.knob(b, c + bs.y * 0.01 + bs.z * (T + 0.0035), Vector3(0.024, 0.012, 0.0025), bs, 4, 10)
	b.paint(_c("char"), P_METAL)
	SKF.knob(b, c + bs.y * 0.01 + bs.z * (T + 0.0058), Vector3(0.0028, 0.0095, 0.0012), bs, 3, 6)
	# ribbon bookmarks: out of the bottom of the pages, swallowtailed
	for k in 2:
		b.paint(_c("ribbon_a" if k == 0 else "ribbon_b"), P_RIBBON)
		var x0 := -0.02 + 0.032 * k
		var rl := 0.075 if k == 0 else 0.055
		var pts := [c + bs.x * x0 + bs.y * (-H + 0.02), c + bs.x * (x0 + 0.002) + bs.y * (-H - rl * 0.4) + bs.z * 0.003,
				c + bs.x * (x0 - 0.004 + 0.008 * k) + bs.y * (-H - rl) + bs.z * 0.006]
		var path := K.spline(pts, 8)
		var cnt := path.size()
		b.group()
		b.sweep(path, bs.z, 4, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var w := 0.0055 * (1.0 - 0.5 * smoothstep(0.85, 1.0, t))
			var a := TAU * (j + 0.5) / 4.0
			return Vector2(signf(cos(a)) * w, signf(sin(a)) * 0.0011), true)
	# the chain from the belt to the book's top corner: little iron links, each turned to the last
	b.paint(_c("iron"), P_METAL)
	var top := c - bs.x * (W - 0.012) + bs.y * (H + 0.004)
	var bp := _skirt_pt(BELT_Y - 0.01, BOOK_A + 0.12)
	var zc := K.curve(_col(SKIRT, 3), BELT_Y)
	bp += Vector3(bp.x, 0.0, bp.z - zc).normalized() * 0.022
	var wa := _robe_w(bp)
	var wb := {panel: 1.0}
	b.use(func(p: Vector3) -> Dictionary: return _strand_w(p, bp.y, top.y, wa, wb))
	var nl := 6
	for i in nl:
		var p0 := bp.lerp(top, (float(i) + 0.5) / nl)
		p0 += Vector3(p0.x, 0, p0.z).normalized() * 0.006 * sin(PI * (float(i) + 0.5) / nl)
		var ax := (top - bp).normalized()
		var wide := ax.cross(Vector3.UP).normalized() if i % 2 == 0 else ax.cross(ax.cross(Vector3.UP)).normalized()
		_link(b, p0, ax, wide, 0.02, 0.011, 0.0022)


# A chain link centred at c, its long way along `ax`, lying in the plane of ax and `wide`.
static func _link(b, c: Vector3, ax: Vector3, wide: Vector3, l: float, w: float, r: float) -> void:
	var loop := []
	for i in 13:
		var t := TAU * float(i % 12) / 12.0
		var x := cos(t)
		var y := sin(t)
		loop.append(c + ax * x * (l * 0.5 - w * 0.5 + w * 0.5 * absf(x)) + wide * y * w * 0.5)
	b.group()
	b.round_tube(loop, ax.cross(wide), 5, func(_t: float) -> float: return r, false)


# ================================================================ legs: bandaged shins, iron anklets

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	for side: float in [-1.0, 1.0]:
		var s := ".l" if side > 0 else ".r"
		var m := Vector3(side, 1, 1)
		b.use(["lowerleg" + s])
		# the bandage: wound round both shin bones in slanting turns, snug, a gap here and there where the bones peep
		# through, a loose end hanging from the top turn
		b.paint(_c("bandage"), P_BANDAGE)
		var wraps := [[0.222, 0.2, 0.0], [0.248, -0.18, 0.004], [0.276, 0.16, 0.0], [0.322, -0.2, 0.0], [0.348, 0.17, 0.005],
				[0.395, -0.14, 0.0]]
		var top := Vector3.ZERO
		for k in wraps.size():
			var wy: float = wraps[k][0]
			var tilt: float = wraps[k][1]
			var bulge: float = wraps[k][2]
			var rings := []
			var hw := 0.0125
			for q in [[-hw, 0.0], [-hw + 0.003, 0.0032 + bulge], [hw - 0.003, 0.0032 + bulge], [hw, 0.0]]:
				var ring := []
				for j in 16:
					var a := TAU * j / 16.0
					var y: float = wy + q[0] + tilt * 0.06 * sin(a + 0.4 * k)
					var cz := K.curve([[0.18, -0.062], [0.3, -0.04], [0.45, -0.012]], y)
					var rx := 0.039 + float(q[1]) + 0.0025 * sin(a * 3.0 + k)
					var rz := 0.027 + float(q[1])
					ring.append(Vector3(0.158 + cos(a) * rx, y, cz + sin(a) * rz) * m)
				rings.append(ring)
			b.group()
			b.tube(rings, false)
			if k == wraps.size() - 1:
				top = rings[2][3]
		# the loose end, hanging from the top turn
		var e := top
		var tail := [e, e + Vector3(0.008 * side, -0.035, 0.01), e + Vector3(0.002 * side, -0.075, 0.012)]
		var tp := K.spline(tail, 8)
		var tc := tp.size()
		b.group()
		b.sweep(tp, Vector3.BACK, 4, func(i: int, j: int) -> Vector2:
			var t := float(i) / (tc - 1)
			var a := TAU * (j + 0.5) / 4.0
			return Vector2(signf(cos(a)) * 0.011 * (1.0 - 0.4 * t), signf(sin(a)) * 0.0018), true)
		# the anklet: an iron ring round the bottom of the shin, a broken chain link hanging off it
		b.paint(_c("iron"), P_METAL)
		var ring := []
		var ac := Vector3(0.148, 0.196, -0.06) * m
		for i in 21:
			var a := TAU * float(i % 20) / 20.0
			ring.append(ac + Vector3(cos(a) * 0.052, 0.0, sin(a) * 0.042))
		b.group()
		b.round_tube(ring, Vector3.UP, 6, func(_t: float) -> float: return 0.0075, false)
		var lc := ac + Vector3(0.052 * side * 0.7, -0.02, 0.03)
		_link(b, lc, Vector3.DOWN, Vector3(0, 0, 1), 0.026, 0.014, 0.0032)
		_link(b, lc + Vector3(0, -0.022, 0.0), Vector3.DOWN, Vector3(1, 0, 0), 0.026, 0.014, 0.0032)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# ================================================================ bones: fist, left hand, necklace, little skulls

# The staff's line at rest: its axis and the grip's middle (the fist closes round it, just under the knuckles).
static func _dax() -> Vector3:
	return (Basis.from_euler(STAFF_TILT * PI / 180.0) * Basis.from_euler(STAFF_TURN * PI / 180.0) * GRIP_DIR).normalized()


static func _knuckle(f: int) -> Vector3:
	return Vector3(-(SKF.KNUCKLES_X - 0.002), 1.8205, float(ZS[f]) * 1.2)


static func _grip() -> Vector3:
	var kc := Vector3.ZERO
	for f in 4:
		kc += _knuckle(f) / 4.0
	var d := _dax()
	var n := (Vector3.DOWN - d * Vector3.DOWN.dot(d)).normalized()
	return kc + n * (STAFF_R + 0.0075 + 0.003)


static func _bones_mesh() -> ArrayMesh:
	if _cache.has("bones"):
		return _cache["bones"]
	var b := K.Bag.new()
	b.paint(Color(1, 1, 1, 0), SKF.P_BONE)
	SKF._hand(b, 1.0)
	_fist(b)
	# the necklace: little bones and fangs threaded on the cord, a skull pendant on his breastbone
	b.use(["chest"])
	var path := _necklace_path()
	var cnt := path.size()
	for k in 9:
		var t := lerpf(0.2, 0.8, float(k) / 8.0)
		if absf(t - 0.5) < 0.04:
			continue
		var i := int(t * (cnt - 1))
		var p: Vector3 = path[i]
		var tg: Vector3 = ((path[mini(i + 1, cnt - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var out := Vector3(p.x * 0.3, 0.0, 1.0).normalized()
		b.paint(Color(1, 1, 1, 0), SKF.P_BONE)
		if k % 2 == 0:
			# a little bone along the cord, knobbed at both ends
			SKF.shaft(b, [p - tg * 0.016, p + tg * 0.016], out, func(_t: float) -> float: return 0.0042, 5, 1.0, 2)
			for e: float in [-1.0, 1.0]:
				for q: float in [-1.0, 1.0]:
					SKF.knob(b, p + tg * 0.017 * e + tg.cross(out).normalized() * 0.0035 * q, Vector3(0.004, 0.004, 0.004), Basis(), 3, 5)
		else:
			# a fang hanging from the cord, curving a little
			var dn := (Vector3.DOWN - out * out.dot(Vector3.DOWN)).normalized()
			SKF.shaft(b, [p, p + dn * 0.016 + out * 0.003, p + dn * 0.03 + out * 0.006 + tg * 0.004], out, func(t2: float) -> float:
				return 0.0058 * (1.0 - t2 * 0.85), 6, 1.0, 5)
	var pf: Array = _pendant_frame()
	_mini_skull(b, pf[0], pf[1], PENDANT_K, false)
	# the skull on the staff, between the claws, chomping on the focus
	b.use(["hand.r"])
	var sf: Array = _staff_skull_frame()
	_mini_skull(b, sf[0], sf[1], STAFF_SKULL_K, true)
	_cache["bones"] = b.commit()
	return _cache["bones"]


# The right hand closed round the staff: carpals and palm bones as the figure's (on the wrist), each finger from its
# knuckle round the staff (on the hand bone, as the staff is, so the hand's curl in the animations carries both), the
# fingers side by side along it, the thumb round the other way over them.
static func _fist(b) -> void:
	var m := Vector3(-1, 1, 1)
	b.use(SKF.rigid("wrist.r"))
	SKF.knob(b, Vector3(0.992, 1.8213, -0.002) * m, Vector3(0.019, 0.0135, 0.03), Basis(), 5, 8, 0.8)
	for f in 4:
		var z0: float = ZS[f] * 0.75
		var z1: float = ZS[f] * 1.18
		SKF.shaft(b, [Vector3(1.0, 1.822, z0) * m, Vector3(1.04, 1.8225, (z0 + z1) * 0.5) * m, Vector3(1.072, 1.8205, z1) * m], Vector3.UP,
				SKF.long_r(0.0068, 0.0052, 0.0078), 5, 0.9, 4)
	var tb := Vector3(-1.073, 1.815, 0.038)
	SKF.shaft(b, [Vector3(-0.995, 1.817, 0.026), Vector3(-1.035, 1.816, 0.034), tb], Vector3.UP, SKF.long_r(0.0075, 0.006, 0.0072), 5, 0.9, 4)
	b.use(SKF.rigid("hand.r"))
	var d := _dax()
	var g := _grip()
	var rr := STAFF_R + 0.0075
	var alongs := []
	var mid := 0.0
	for f in 4:
		var al := (_knuckle(f) - g).dot(d)
		alongs.append([al, f])
		mid += al / 4.0
	alongs.sort_custom(func(x, y): return x[0] < y[0])
	var at := {}
	for rank in 4:
		at[alongs[rank][1]] = mid + (rank - 1.5) * 0.0148
	for f in 4:
		var kn := _knuckle(f)
		var c := g + d * float(at[f])
		var d0 := (kn - c) - d * (kn - c).dot(d)
		d0 = d0.normalized()
		var d1 := d.cross(d0)
		if d1.y > 0.0:
			d1 = -d1
		var pts := [kn]
		for k in 7:
			var th := lerpf(0.35, 4.3, float(k) / 6.0)
			pts.append(c + (d0 * cos(th) + d1 * sin(th)) * rr)
		SKF._finger(b, pts, 0.0068 - f * 0.0003, [0.0, 0.3, 0.62], 12)
	# the thumb: from its palm bone's end (at the knuckles' hinge, so the curl doesn't part them) the other way round
	var t_at := (tb - g).dot(d)
	var first: float = at[0]
	t_at = first + signf(first - mid) * 0.012 if absf(t_at - first) < 0.012 else t_at
	var tc := g + d * t_at
	var e0 := ((tb - tc) - d * (tb - tc).dot(d)).normalized()
	var e1 := d.cross(e0)
	if e1.y < 0.0:
		e1 = -e1
	var tp := [tb]
	for k in 5:
		var th := lerpf(0.5, 2.5, float(k) / 4.0)
		tp.append(tc + (e0 * cos(th) + e1 * sin(th)) * (rr + 0.002))
	SKF._finger(b, tp, 0.0072, [0.0, 0.4, 0.75], 10)


static func _necklace_path() -> Array:
	if _cache.has("neck_path"):
		return _cache["neck_path"]
	var pts := []
	for i in 25:
		var a := lerpf(-1.62, 1.62, float(i) / 24.0)
		var f := (1.0 + cos(a)) * 0.5
		pts.append(Vector3(sin(a) * 0.106, 1.9 - 0.13 * f * f, -0.038 + cos(a) * (0.1 + 0.058 * f)))
	var out := K.spline(pts, 40)
	_cache["neck_path"] = out
	return out


static func _pendant_frame() -> Array:
	var p: Vector3 = _necklace_path()[20]
	var bs := Basis(Vector3.RIGHT, -0.2)
	return [p + Vector3(0, -0.026, 0.014), bs]


# The staff's skull: [centre, basis (x its left, y up the staff, z its face: forward in the idle)].
static func _staff_skull_frame() -> Array:
	var d := _dax()
	var fz := (Vector3.BACK - d * Vector3.BACK.dot(d)).normalized()
	var fx := d.cross(fz).normalized()
	return [_grip() + d * (STAFF_TOP + 0.15), Basis(fx, d, fz)]


# A little skull (the pendant's and the staff's): a rounded cranium narrowing to the upper jaw, deep sockets and an
# upside-down-heart nose (in shadow: COLOR.r is how lit it is, as the figure's own bones), square teeth and an open jaw.
# `k` its size (1: 11 cm tall), `jaw` with its lower jaw (open, for the staff's orb) else teeth only.
static func _mini_skull(b, c: Vector3, bs: Basis, k: float, jaw: bool) -> void:
	var socks := [Vector3(0.4, 0.05, 0.92).normalized(), Vector3(-0.4, 0.05, 0.92).normalized()]
	var nose := Vector3(0.0, -0.32, 0.95).normalized()
	var base: int = b.v.size()
	b.paint(Color(1, 1, 1, 0), SKF.P_BONE)
	b.group()
	b.blob(c + bs.y * 0.006 * k, 9, 14, func(dd: Vector3) -> Vector3:
		var l := Vector3(dd.x * 0.046, dd.y * 0.05, dd.z * 0.054)
		if dd.y < -0.1:
			l.x *= lerpf(1.0, 0.78, smoothstep(-0.1, -0.7, dd.y) * smoothstep(-0.3, 0.6, dd.z))
		l.z *= 1.0 - 0.12 * smoothstep(-0.2, -0.9, dd.y)
		var dent := 0.0
		for sd: Vector3 in socks:
			dent = maxf(dent, smoothstep(0.9, 0.97, dd.dot(sd)))
		dent = maxf(dent, 0.7 * smoothstep(0.965, 0.99, dd.dot(nose)))
		l *= 1.0 - 0.26 * dent
		return bs * (l * k))
	var ctr := c + bs.y * 0.006 * k
	for i in range(base, b.v.size()):
		var dd: Vector3 = (bs.inverse() * (b.v[i] - ctr)).normalized()
		var lit := 1.0
		for sd: Vector3 in socks:
			lit = minf(lit, 1.0 - 0.85 * smoothstep(0.88, 0.95, dd.dot(sd)))
		lit = minf(lit, 1.0 - 0.8 * smoothstep(0.96, 0.985, dd.dot(nose)))
		b.col[i] = Color(lit, 1, 1, 0)
	if k < 0.6:
		return
	# upper teeth along the front of the upper jaw
	for i in 6:
		var x := (i - 2.5) * 0.0088
		var z := 0.04 - x * x * 5.0
		b.paint(Color(0.97, 1, 1, 0), SKF.P_BONE)
		SKF.knob(b, c + bs * (Vector3(x, -0.037, z) * k), Vector3(0.0041, 0.0058, 0.0038) * k, bs * Basis(Vector3.UP, atan(-10.0 * x)), 3, 5, 0.55)
	if not jaw:
		return
	# the lower jaw, dropped open round its hinge
	var hinge := Vector3(0.0, -0.022, -0.012)
	var open := Basis(Vector3.RIGHT, 0.36)
	var half := [Vector3(0.036, -0.024, -0.014), Vector3(0.036, -0.044, 0.004), Vector3(0.027, -0.053, 0.026), Vector3(0.0, -0.056, 0.036)]
	var pts := []
	for p: Vector3 in half:
		pts.append(p)
	for i in range(half.size() - 2, -1, -1):
		var p: Vector3 = half[i]
		pts.append(Vector3(-p.x, p.y, p.z))
	var wp := []
	for p: Vector3 in pts:
		wp.append(c + bs * ((hinge + open * (p - hinge)) * k))
	b.paint(Color(1, 1, 1, 0), SKF.P_BONE)
	SKF.shaft(b, wp, bs * Vector3.BACK, func(t: float) -> float: return lerpf(0.0062, 0.0075, 1.0 - absf(t * 2.0 - 1.0)) * k, 6, 1.4, 14)
	for i in 5:
		var x := (i - 2.0) * 0.0088
		var z := 0.033 - x * x * 5.0
		var tp := hinge + open * (Vector3(x, -0.047, z) - hinge)
		b.paint(Color(0.97, 1, 1, 0), SKF.P_BONE)
		SKF.knob(b, c + bs * (tp * k), Vector3(0.004, 0.0052, 0.0036) * k, bs * open * Basis(Vector3.UP, atan(-10.0 * x)), 3, 5, 0.55)


# The little skulls' ember eyes, deep in their sockets (in the robe's or the staff's material: they glow).
static func _mini_skull_eyes(b, c: Vector3, bs: Basis, k: float) -> void:
	for sx: float in [-1.0, 1.0]:
		var e := Vector3(0.4 * sx, 0.05, 0.92).normalized()
		var at := c + bs.y * 0.006 * k + bs * (Vector3(e.x * 0.046, e.y * 0.05, e.z * 0.054) * 0.78 * k)
		SKF.knob(b, at, Vector3(0.0085, 0.009, 0.005) * k, bs, 4, 6)


# ================================================================ the staff

static func _staff_mesh() -> ArrayMesh:
	if _cache.has("staff"):
		return _cache["staff"]
	var b := K.Bag.new()
	b.use(["hand.r"])
	var U := _dax()
	var g := _grip()
	var E1 := U.cross(Vector3.BACK).normalized()
	var E2 := U.cross(E1).normalized()
	var at := func(s: float) -> Vector3: return g + U * s
	# the shaft: crooked and knotted, straight through the fist
	var shaft := []
	for i in 45:
		var s := lerpf(STAFF_LOW, STAFF_TOP + 0.02, float(i) / 44.0)
		var calm := smoothstep(0.08, 0.2, absf(s))
		var w := (E1 * (K.noise2(s * 3.5, 1.0) - 0.5) + E2 * (K.noise2(s * 3.5, 7.0) - 0.5)) * 0.045 * calm
		shaft.append(at.call(s) + w)
	b.paint(_c("wood"), P_WOOD)
	b.group()
	var sc := shaft.size()
	b.sweep(shaft, E2, 10, func(i: int, j: int) -> Vector2:
		var t := float(i) / (sc - 1)
		var a := TAU * j / 10.0
		var knots := 0.32 * exp(-pow((t - 0.22) / 0.025, 2.0)) + 0.25 * exp(-pow((t - 0.74) / 0.022, 2.0)) + 0.2 * exp(-pow((t - 0.86) / 0.02, 2.0))
		var r := STAFF_R * lerpf(0.78, 1.0, smoothstep(0.0, 0.35, t)) * (1.0 + 0.35 * smoothstep(0.9, 1.0, t))
		r *= 1.0 + knots * (0.6 + 0.4 * sin(a * 2.0 + t * 9.0))
		r *= 1.0 + 0.08 * sin(a * 3.0 + t * 46.0)
		return Vector2(cos(a), sin(a)) * r, true)
	# an iron ferrule at its foot
	b.paint(_c("iron"), P_METAL)
	b.group()
	b.round_tube([at.call(STAFF_LOW - 0.012), at.call(STAFF_LOW + 0.03)], E2, 10, func(t: float) -> float:
		return lerpf(0.0125, 0.0185, smoothstep(0.0, 0.3, t)), true)
	# leather wound round it above and below his fist
	b.paint(_c("strap"), P_LEATHER)
	for part in [[0.045, 0.19, 5.0], [-0.17, -0.045, 4.0]]:
		var rib := []
		var s0: float = part[0]
		var s1: float = part[1]
		for i in 60:
			var f := float(i) / 59.0
			var s := lerpf(s0, s1, f)
			var th := f * TAU * float(part[2])
			rib.append(at.call(s) + (E1 * cos(th) + E2 * sin(th)) * (STAFF_R + 0.002))
		var rc := rib.size()
		b.group()
		b.sweep(rib, U, 4, func(i: int, j: int) -> Vector2:
			var a := TAU * (j + 0.5) / 4.0
			var t := float(i) / (rc - 1)
			var w := 0.0085 * (1.0 - 0.6 * (smoothstep(0.92, 1.0, t) + smoothstep(0.08, 0.0, t)))
			return Vector2(signf(cos(a)) * 0.0022, signf(sin(a)) * w), true)
	# the top: three claws splitting off the shaft, curling round the skull
	var sf: Array = _staff_skull_frame()
	var sc0: Vector3 = sf[0]
	b.paint(_c("wood"), P_WOOD)
	for k in 3:
		var ph := TAU * k / 3.0 + 1.28   # (one claw behind the skull, two either side of its face)
		var pts := []
		var prof := [[STAFF_TOP - 0.02, 0.012], [STAFF_TOP + 0.04, 0.052], [STAFF_TOP + 0.1, 0.09], [STAFF_TOP + 0.16, 0.094],
				[STAFF_TOP + 0.22, 0.072], [STAFF_TOP + 0.26, 0.036], [STAFF_TOP + 0.272, 0.014]]
		for q in prof:
			var s: float = q[0]
			var r: float = q[1]
			var ang := ph + (s - STAFF_TOP) * 2.2
			pts.append(at.call(s) + (E1 * cos(ang) + E2 * sin(ang)) * r)
		var path := K.spline(pts, 16)
		var cnt := path.size()
		b.group()
		b.sweep(path, U, 6, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 6.0
			var r := lerpf(0.0135, 0.003, pow(t, 1.2)) * (1.0 + 0.25 * exp(-pow((t - 0.45) / 0.06, 2.0)))
			return Vector2(cos(a), sin(a)) * r, true)
	# the focus: a glowing orb in the skull's jaws, and the skull's ember eyes
	b.paint(_c("ember"), P_GLOW)
	var bs: Basis = sf[1]
	b.group()
	b.blob(sc0 + bs * (Vector3(0.0, -0.047, 0.034) * STAFF_SKULL_K), 6, 10, func(d: Vector3) -> Vector3: return d * 0.0175 * STAFF_SKULL_K)
	_mini_skull_eyes(b, sc0, bs, STAFF_SKULL_K)
	_cache["staff"] = b.commit()
	return _cache["staff"]


# ================================================================ the hat

static func _hat_xf() -> Transform3D:
	var fit := _hat_fit()
	return Transform3D(Basis.from_euler(HAT_TILT), Vector3(0.0, HAT_Y, fit.z))


# The hat band's fit round the skull: Vector3(half width, half depth, centre z (model)), from the skull's own points
# (SKF.hull) where they reach the band's height, with a finger's room.
static func _hat_fit() -> Vector3:
	if _cache.has("fit"):
		return _cache["fit"]
	var tilt := Transform3D(Basis.from_euler(HAT_TILT), Vector3(0.0, HAT_Y, 0.0))
	var to_model := K.rest("head")
	var pts := []
	var zlo := INF
	var zhi := -INF
	for p: Vector3 in SKF.hull(OPTS):
		var q := tilt.affine_inverse() * (to_model * p)
		if q.y > -0.03 and q.y < 0.11:
			pts.append(q)
			zlo = minf(zlo, q.z)
			zhi = maxf(zhi, q.z)
	var cz := (zlo + zhi) * 0.5
	var rx := 0.0
	var rz := 0.0
	for q: Vector3 in pts:
		rx = maxf(rx, absf(q.x))
		rz = maxf(rz, absf(q.z - cz))
	var out := Vector3(maxf(rx, 0.15) + 0.016, maxf(rz, 0.16) + 0.016, cz)
	_cache["fit"] = out
	return out


# The crown's size along it (t 0 the band .. 1 the tip), times the band's.
static func _cone_k(t: float) -> float:
	return K.curve([[0.0, 1.0], [0.14, 0.985], [0.26, 0.86], [0.4, 0.64], [0.55, 0.45], [0.7, 0.3], [0.85, 0.18], [1.0, 0.05]], t)


# The brim: how far it reaches at angle a round the hat, and how far its edge droops there.
static func _brim_r(a: float) -> float:
	return BRIM_R + 0.018 * sin(3.0 * a + 0.6) + 0.012 * sin(5.0 * a + 2.1) + 0.016 * cos(a - 2.4)


static func _brim_h(a: float, u: float) -> float:
	var droop := 0.05 + 0.024 * sin(2.0 * a + 0.4) + 0.014 * sin(3.0 * a + 1.1)
	return 0.004 + 0.016 * u * (1.0 - u) - droop * pow(u, 1.7)


static func _hat_mesh() -> ArrayMesh:
	if _cache.has("hat"):
		return _cache["hat"]
	var fit := _hat_fit()
	var rx := fit.x
	var rz := fit.y
	var b := K.Bag.new()
	b.use(["head"])
	# the brim: a soft, wavy disc drooping at the edge, its underside darker, a grey stitched rim
	b.paint(_c("robe"), P_BRIM)
	var secs := []
	var ns := 52
	var kk := 6
	for s in ns + 1:
		var a := TAU * float(s % ns) / ns
		var R := _brim_r(a)
		var r_in := 0.15
		var loop := []
		for k in kk + 1:
			var u := float(k) / kk
			var r := lerpf(r_in, R, u)
			loop.append(Vector3(cos(a) * r, _brim_h(a, u) + lerpf(0.0065, 0.0035, u), sin(a) * r))
		loop.append(Vector3(cos(a) * (R + 0.004), _brim_h(a, 1.0), sin(a) * (R + 0.004)))
		for k in range(kk, -1, -1):
			var u := float(k) / kk
			var r := lerpf(r_in, R, u)
			loop.append(Vector3(cos(a) * r, _brim_h(a, u) - lerpf(0.0065, 0.0035, u), sin(a) * r))
		secs.append(loop)
	var base: int = b.v.size()
	b.group()
	b.tube(secs, false)
	var ln: int = (secs[0] as Array).size()
	for i in range(base, b.v.size()):
		var j := (i - base) % ln
		var u := float(j) / (kk + 1) if j <= kk + 1 else float(ln - 1 - j) / (kk + 1)
		var col := _mix(_c("robe"), _c("rag"), 0.8 * smoothstep(0.86, 0.98, u))
		if j > kk + 1:
			col = _mix(col, _c("robe_dark"), 0.3)
			col.a = 1.0
		else:
			col.a = 0.0
		b.col[i] = col
	# the crown: up from the band, crumpled, its tip flopping over behind him
	b.paint(_c("robe"), P_HAT)
	var path := K.spline([Vector3(0, -0.006, 0), Vector3(0, 0.09, 0.0), Vector3(0, 0.19, -0.012), Vector3(0.006, 0.27, -0.036),
			Vector3(0.014, 0.33, -0.08), Vector3(0.022, 0.36, -0.14), Vector3(0.027, 0.345, -0.19), Vector3(0.024, 0.305, -0.222),
			Vector3(0.018, 0.262, -0.236)], 34)
	var cnt := path.size()
	b.group()
	b.sweep(path, Vector3.BACK, 22, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 22.0
		var k := _cone_k(t) * (1.0 - 0.07 * exp(-pow((t - 0.4) / 0.035, 2.0)) - 0.06 * exp(-pow((t - 0.61) / 0.03, 2.0)))
		k *= 1.0 + (0.03 * sin(3.0 * a + t * 9.0) + 0.02 * sin(5.0 * a - t * 6.0)) * smoothstep(0.12, 0.25, t)
		return Vector2(cos(a) * rx * k, sin(a) * rz * k), true)
	# the band: rust leather, its edges rolled (the trident glows in its front: the shader)
	b.paint(_c("band"), P_BAND)
	var prof := [[-0.006, 0.0], [-0.002, 0.006], [0.006, 0.0085], [BAND_H - 0.006, 0.0085], [BAND_H + 0.002, 0.006], [BAND_H + 0.006, 0.0]]
	var rings := []
	var bn := 48
	for q in prof:
		var y: float = q[0]
		var o: float = q[1]
		var ring := []
		for j in bn:
			var a := TAU * j / bn
			ring.append(Vector3(cos(a) * (rx + o), y, sin(a) * (rz + o)))
		rings.append(ring)
	b.group()
	b.tube(rings, false)
	# spiked iron studs round the band (not at the front, where the trident is, nor under the candle)
	b.paint(_c("iron"), P_METAL)
	for k in 9:
		var a := TAU * (k + 0.5) / 9.0
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.55 or absf(wrapf(a - CANDLE_A, -PI, PI)) < 0.3:
			continue
		var p := Vector3(cos(a) * (rx + 0.008), BAND_H * 0.5, sin(a) * (rz + 0.008))
		var n := Vector3(cos(a) / rx, 0.0, sin(a) / rz).normalized()
		b.group()
		b.round_tube([p - n * 0.003, p + n * 0.008, p + n * 0.022], Vector3.UP, 6, func(t: float) -> float:
			return 0.0105 * (1.0 - t) + 0.0008, true)
	# the candle stub on the brim, in its own puddle of wax
	_candle(b, _brim_top(CANDLE_A, CANDLE_R), Vector3.UP)
	var xf := _hat_xf()
	for i in b.v.size():
		b.v[i] = xf * b.v[i]
	_cache["hat"] = b.commit_rigid()
	return _cache["hat"]


# The brim's top surface at angle a, distance r from the hat's middle (hat space).
static func _brim_top(a: float, r: float) -> Vector3:
	var u := clampf((r - 0.15) / (_brim_r(a) - 0.15), 0.0, 1.0)
	return Vector3(cos(a) * r, _brim_h(a, u) + lerpf(0.0065, 0.0035, u), sin(a) * r)


# A candle stub standing at `p` along `up`: melted lopsided at the top round a crater, wax running down its side, a
# puddle round its foot, a black wick. (Its flame is _flame_mesh, in its own material.)
static func _candle(b, p: Vector3, up: Vector3) -> void:
	var e1 := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var e2 := up.cross(e1).normalized()
	var at := func(x: float, y: float, z: float) -> Vector3: return p + (e1 * x + up * y + e2 * z) * CANDLE_K
	b.paint(_c("wax", 0.1), P_WAX)
	var prof := [[-0.004, 0.02, 0.0], [0.03, 0.0195, 0.2], [0.055, 0.0192, 0.6], [0.066, 0.019, 0.9], [0.069, 0.0155, 1.0],
			[0.063, 0.011, 1.0], [0.06, 0.0, 1.0]]
	var rings := []
	var n := 14
	for q in prof:
		var ring := []
		for j in n:
			var a := TAU * j / n
			var y: float = q[0]
			var r: float = q[1]
			if y > 0.05:
				y += 0.009 * sin(a + 0.8) + 0.004 * sin(a * 3.0)
			r *= 1.0 + 0.04 * sin(a * 2.0 + y * 30.0)
			ring.append(at.call(cos(a) * r, y, sin(a) * r))
		rings.append(ring)
	var base: int = b.v.size()
	b.group()
	b.tube(rings, true)
	for i in range(base, b.v.size()):
		var h: float = (b.v[i] - p).dot(up) / CANDLE_K
		b.col[i] = _c("wax", smoothstep(0.02, 0.068, h))
	# drips down its side, a puddle round the foot
	for k in 3:
		var a := 0.9 + k * 2.1
		var dl: float = [0.034, 0.022, 0.045][k]
		b.paint(_c("wax", 0.4), P_WAX)
		SKF.knob(b, at.call(cos(a) * 0.0195, 0.064 - dl * 0.5, sin(a) * 0.0195), Vector3(0.0055, dl * 0.5, 0.0055),
				Basis(e1, up, e2), 4, 6)
		SKF.knob(b, at.call(cos(a) * 0.0205, 0.064 - dl, sin(a) * 0.0205), Vector3(0.0065, 0.0065, 0.0065), Basis(), 3, 6)
	b.paint(_c("wax", 0.05), P_WAX)
	SKF.knob(b, at.call(0.004, 0.0, 0.002), Vector3(0.036, 0.0055, 0.031), Basis(e1, up, e2), 4, 12)
	b.paint(_c("char"), P_METAL)
	b.group()
	b.round_tube([at.call(0, 0.058, 0), at.call(0.001, 0.068, 0.0), at.call(0.003, 0.074, 0.001)], up, 4, func(_t: float) -> float: return 0.0016, true)


# Where the candle stands (model space at rest): [its foot, its up]. On the hat's brim, or melted onto the bare skull.
static func _candle_frame(hat: bool) -> Array:
	if hat:
		var xf := _hat_xf()
		return [xf * _brim_top(CANDLE_A, CANDLE_R), (xf.basis * Vector3.UP).normalized()]
	var sp: Array = SKF.skull_surface(-0.22, 2.36, OPTS_BARE)
	var up := ((sp[1] as Vector3) + Vector3.UP * 1.5).normalized()
	return [(sp[0] as Vector3) - up * 0.006, up]


# ================================================================ on the skull: war paint, the bare skull's candle

# His war paint (the KayKit Mage's): a red slash over each eye, slanting down toward the nose (a scowl, which his grin
# undoes), painted on the bone (on the skull's own surface: SKF.skull_surface). Under the hat's brim, or bare.
static func _paint_mesh(opts: Dictionary) -> ArrayMesh:
	var key := "paint" + str(opts)
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(_c("paint"), P_PAINT)
	for sx: float in [-1.0, 1.0]:
		var n := 9
		var base: int = b.v.size()
		var line := []
		for i in n:
			var t := float(i) / (n - 1)
			var yaw := sx * lerpf(0.085, 0.5, t)
			var y := lerpf(2.203, 2.228, t) + 0.004 * sin(t * PI)
			line.append(SKF.skull_surface(yaw, y, opts))
		for i in n:
			var p: Vector3 = line[i][0]
			var nn: Vector3 = line[i][1]
			var q: Vector3 = line[mini(i + 1, n - 1)][0]
			var o: Vector3 = line[maxi(i - 1, 0)][0]
			var tg := (q - o).normalized()
			var side := nn.cross(tg).normalized()
			var t := float(i) / (n - 1)
			var w := lerpf(0.0105, 0.0035, pow(t, 1.3)) * (1.0 - 0.6 * smoothstep(0.85, 1.0, t))
			b.add(p + nn * 0.0012 + side * w)
			b.add(p + nn * 0.0022)
			b.add(p + nn * 0.0012 - side * w)
		for i in n - 1:
			for k in 2:
				var a0 := base + i * 3 + k
				var on: Vector3 = line[i][1]
				b.tri(a0, a0 + 1, a0 + 4, on)
				b.tri(a0, a0 + 4, a0 + 3, on)
	_cache[key] = b.commit_rigid()
	return _cache[key]


# The bare skull's candle stub, melted onto the top of his crown (between where horns grow; the figure's long crack runs
# down the left).
static func _bare_mesh() -> ArrayMesh:
	if _cache.has("bare"):
		return _cache["bare"]
	var b := K.Bag.new()
	b.use(["head"])
	var cf: Array = _candle_frame(false)
	_candle(b, cf[0], cf[1])
	_cache["bare"] = b.commit_rigid()
	return _cache["bare"]


# ================================================================ flames and the moth

# A small flame standing at `p` along `up`: a teardrop, `h` tall, `r` wide (UV.y how far up it; COLOR its axis and a
# phase for the flicker, which is all in FLAME_SHADER).
static func _flame_mesh(p: Vector3, up: Vector3, h: float, r: float, phase: float) -> ArrayMesh:
	var key := "flame%s%s%f" % [p, up, phase]
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(["head"])
	var u := up.normalized()
	b.paint(Color(u.x * 0.5 + 0.5, u.y * 0.5 + 0.5, u.z * 0.5 + 0.5, phase), 0.0)
	var e1 := u.cross(Vector3.BACK if absf(u.z) < 0.9 else Vector3.RIGHT).normalized()
	var e2 := u.cross(e1).normalized()
	var rings := []
	var n := 9
	for i in n + 1:
		var t := float(i) / n
		var rr := r * pow(sin(PI * pow(t, 0.62)), 0.85)
		if i == n:
			rr = 0.0003
		var ring := []
		for j in 10:
			var a := TAU * j / 10.0
			ring.append(p + u * (h * t - 0.002) + (e1 * cos(a) + e2 * sin(a)) * rr)
		rings.append(ring)
	b.group()
	b.tube(rings, true)
	_cache[key] = b.commit_rigid()
	return _cache[key]


# A moth, built at the origin (its body along +z, wings out along x, flat in y = 0): MOTH_SHADER flies it.
static func _moth_mesh() -> ArrayMesh:
	if _cache.has("moth"):
		return _cache["moth"]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(Color(0.45, 0.35, 0.26), 0.0)
	b.group()
	b.blob(Vector3(0, 0, -0.001), 4, 6, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.0026, d.y * 0.0026, d.z * 0.0085))
	b.paint(Color(0.86, 0.78, 0.62), 1.0)
	for side: float in [-1.0, 1.0]:
		for wing in [[Vector2(0.0015, 0.003), Vector2(0.009, 0.0085), Vector2(0.019, 0.0055), Vector2(0.0205, 0.0), Vector2(0.012, -0.002)],
				[Vector2(0.0015, -0.001), Vector2(0.011, -0.004), Vector2(0.012, -0.009), Vector2(0.006, -0.012), Vector2(0.0015, -0.006)]]:
			var base: int = b.v.size()
			b.group()
			var root := b.add(Vector3(0.0015 * side, 0.0, 0.0), Vector2(0.0, 0.5))
			for q: Vector2 in wing:
				b.add(Vector3(q.x * side, 0.0, q.y), Vector2(q.x / 0.0205, q.y / 0.012 * 0.5 + 0.5))
			for k in wing.size() - 1:
				b.tri(root, base + 1 + k, base + 2 + k, Vector3.UP)
	_cache["moth"] = b.commit_rigid()
	return _cache["moth"]


# ================================================================ materials

static func material(two_sided: bool) -> ShaderMaterial:
	var params := {}
	for k in ["robe", "robe_dark", "lining", "rag", "band", "band_dark", "patch", "ember"]:
		params[k + "_col"] = Color(PALETTE[k])
	params["trident_at"] = _hat_xf() * Vector3(0.0, BAND_H * 0.5, _hat_fit().y + 0.0085)
	return K.material("skmage" + ("2" if two_sided else ""), ("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + SHADER, params)


static func flame_material() -> ShaderMaterial:
	return K.material("skmage_flame", FLAME_SHADER)


static func moth_material(centre: Vector3, axis: Vector3) -> ShaderMaterial:
	return K.material("skmage_moth", MOTH_SHADER, {"centre": centre, "axis": axis.normalized(), "radius": 0.048})


const SHADER := """
uniform vec3 robe_col : source_color; uniform vec3 robe_dark_col : source_color; uniform vec3 lining_col : source_color;
uniform vec3 rag_col : source_color; uniform vec3 band_col : source_color; uniform vec3 band_dark_col : source_color;
uniform vec3 patch_col : source_color; uniform vec3 ember_col : source_color;
uniform vec3 trident_at;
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
vec3 to_linear(vec3 c) { return mix(c / 12.92, pow(max((c + 0.055) / 1.055, vec3(0.0)), vec3(2.4)), step(0.04045, c)); }
// the nearest of a scatter of points (one a cell), and that cell's own number
vec2 cells(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p);
	float best = 9.0; float id = 0.0;
	for (int x = -1; x <= 1; x++) { for (int y = -1; y <= 1; y++) { for (int z = -1; z <= 1; z++) {
		vec3 g = vec3(float(x), float(y), float(z));
		vec3 o = vec3(h3(i + g), h3(i + g + 17.3), h3(i + g + 41.7));
		float d = length(g + o - f);
		if (d < best) { best = d; id = h3(i + g + 7.1); }
	} } }
	return vec2(best, id);
}
float seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a; vec2 ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
// the hellfire trident (the KayKit Mage's band inlay), q in metres from its middle: < 0 inside
float trident(vec2 q) {
	float d = seg(q, vec2(0.0, -0.032), vec2(0.0, 0.03)) - mix(0.0034, 0.0024, smoothstep(-0.03, 0.03, q.y));
	d = min(d, seg(q, vec2(-0.016, 0.004), vec2(0.016, 0.004)) - 0.0028);
	d = min(d, seg(q, vec2(-0.0165, 0.004), vec2(-0.019, 0.024)) - mix(0.0028, 0.0012, smoothstep(0.004, 0.024, q.y)));
	d = min(d, seg(q, vec2(0.0165, 0.004), vec2(0.019, 0.024)) - mix(0.0028, 0.0012, smoothstep(0.004, 0.024, q.y)));
	d = min(d, seg(q, vec2(-0.004, 0.022), vec2(0.0, 0.03)) - 0.0016);
	d = min(d, seg(q, vec2(0.004, 0.022), vec2(0.0, 0.03)) - 0.0016);
	d = min(d, seg(q, vec2(0.0, -0.032), vec2(-0.006, -0.026)) - 0.0018);
	d = min(d, seg(q, vec2(0.0, -0.032), vec2(0.006, -0.026)) - 0.0018);
	return d;
}
// a patch sewn on: inside a box (2D coordinates in metres), stitched round its edge
vec2 patch_at(vec2 p, vec2 lo, vec2 hi) {
	vec2 c = (lo + hi) * 0.5; vec2 hs = (hi - lo) * 0.5;
	vec2 q = abs(p - c) - hs;
	float inside = step(max(q.x, q.y), 0.0);
	float edge = smoothstep(0.006, 0.0, abs(max(q.x, q.y) + 0.005)) * inside;
	float along = (abs(q.x) > abs(q.y)) ? p.x : p.y;
	float stitch = edge * step(0.5, fract((p.x + p.y) * 120.0));
	return vec2(inside, stitch);
}

void fragment() {
	vec3 col = to_linear(vcol.rgb);
	float m1 = n3(rp * 14.0);
	float m2 = n3(rp * 70.0);
	float rough = 0.8;
	float spec = 0.35;
	float metal = 0.0;
	float rim = 0.0;
	vec3 emit = vec3(0.0);
	float near = 1.0 - smoothstep(0.004, 0.02, length(fwidth(rp)));
	vec3 ember = to_linear(ember_col);
	float pulse = 0.85 + 0.15 * sin(TIME * 2.3 + rp.y * 13.0) + 0.05 * sin(TIME * 7.1 + rp.x * 30.0);
	if (part < 2.5 || abs(part - 13.0) < 0.5) {
		// cloth: a coarse weave, worn and dusty in patches; the robe moth-eaten through (cut out), frayed round each hole
		float weave = sin(rp.y * 1400.0 + 1.5 * sin(rp.x * 300.0)) * sin((rp.x + rp.z) * 1300.0);
		col *= 0.86 + 0.2 * m1 + 0.06 * (m2 - 0.5) + 0.05 * weave * near;
		col = mix(col, col * vec3(0.8, 0.76, 0.72) + vec3(0.02), 0.35 * smoothstep(0.55, 0.85, n3(rp * 4.0 + 7.0)));
		rough = 0.86;
		spec = 0.3;
		rim = 0.25;
		vec2 pt = vec2(0.0);
		if (abs(part - 1.0) < 0.5) {
			pt = patch_at(UV * vec2(1.1, 0.7), vec2(0.88, 0.16), vec2(1.02, 0.26));
		}
		if (pt.x > 0.5) {
			col = to_linear(patch_col) * (0.8 + 0.3 * m1) * (0.9 + 0.1 * sin(rp.x * 900.0) * sin(rp.y * 900.0));
			col = mix(col, to_linear(rag_col) * 0.4, pt.y);
		} else if (vcol.a > 0.01 && part < 0.5) {
			// (few and round-ish, a frayed, darker ring of thinned cloth round each)
			vec3 cp = rp * 10.0 + vec3(0.0, n3(rp * 30.0) * 0.25, 0.0);
			vec2 c = cells(cp);
			float r = 0.16 * (0.6 + 0.4 * fract(c.y * 7.3)) * (0.85 + 0.3 * n3(rp * 90.0));
			if (c.y < vcol.a * vcol.a * 0.22) {
				if (c.x < r) { discard; }
				col *= mix(0.45, 1.0, smoothstep(r, r + 0.12, c.x));
			}
		}
		if (!FRONT_FACING) {
			// the lining: in the robe's own shade it would go black, so a little of the light coming in through it
			col = to_linear(lining_col) * (0.75 + 0.35 * m1);
			emit += col * 0.55;
		}
		if (abs(part - 2.0) < 0.5) {
			// (the brim's underside, the same: lit from below by the ground)
			emit += col * 0.3 * vcol.a;
		}
	} else if (abs(part - 3.0) < 0.5) {
		// the band: rust leather, and the trident set into its front, glowing
		col *= 0.8 + 0.3 * m1 + 0.1 * (m2 - 0.5);
		rough = 0.6;
		spec = 0.4;
		vec2 q = (rp.xy - trident_at.xy) / 1.4;
		float d = rp.z > trident_at.z - 0.06 ? trident(q) : 1.0;
		float fw = max(fwidth(d), 1e-5);
		float bed = 1.0 - smoothstep(-fw, fw, d - 0.0022);
		float hot = 1.0 - smoothstep(-fw, fw, d);
		col = mix(col, vec3(0.02, 0.015, 0.015), bed);
		col = mix(col, ember * 0.3, hot);
		emit += ember * hot * 2.6 * pulse + ember * 0.15 * exp(-max(d, 0.0) / 0.004) * (1.0 - hot);
	} else if (abs(part - 4.0) < 0.5) {
		col *= 0.75 + 0.4 * m1;
		col = mix(col, col * vec3(1.4, 0.8, 0.5), 0.4 * smoothstep(0.6, 0.85, n3(rp * 60.0)));
		rough = 0.45;
		spec = 0.5;
		metal = 0.6;
	} else if (abs(part - 5.0) < 0.5) {
		// wax: soft, a little translucent, warmed by the flame toward the top
		col *= 0.92 + 0.1 * m2;
		rough = 0.35;
		spec = 0.45;
		emit += ember * 0.12 * vcol.a * pulse;
		rim = 0.4;
	} else if (abs(part - 6.0) < 0.5) {
		// old black wood: grain along the staff, darker in the cracks
		float g = fract(UV2.x * 70.0 + n3(rp * 40.0) * 2.5);
		col *= 0.7 + 0.45 * smoothstep(0.1, 0.5, g) * (1.0 - smoothstep(0.6, 0.95, g)) + 0.15 * m1;
		rough = 0.7;
		spec = 0.35;
	} else if (abs(part - 7.0) < 0.5) {
		// leather (the grimoire nibbled through: its pages show)
		col *= 0.78 + 0.35 * m1 + 0.12 * (m2 - 0.5);
		rough = 0.6;
		spec = 0.4;
		if (vcol.a > 0.01) {
			vec2 c = cells(rp * 40.0);
			if (c.y < vcol.a * 0.35) {
				float r = 0.18;
				if (c.x < r) { col = to_linear(vec3(0.86, 0.8, 0.64)) * 0.6; rough = 0.9; }
				else { col *= mix(0.45, 1.0, smoothstep(r, r + 0.1, c.x)); }
			}
		}
	} else if (abs(part - 8.0) < 0.5) {
		float lines = 0.85 + 0.15 * sin(dot(rp, vec3(0.0, 1.0, 0.0)) * 3000.0);
		col *= lines * (0.85 + 0.2 * m2);
		col = mix(col, col * 0.3, smoothstep(0.72, 0.8, n3(rp * 160.0)));
		rough = 0.9;
	} else if (abs(part - 9.0) < 0.5) {
		col *= 0.75 + 0.4 * m2;
		rough = 0.85;
	} else if (abs(part - 10.0) < 0.5) {
		col = ember * 0.25;
		emit += ember * 2.8 * pulse;
		rough = 0.4;
	} else if (abs(part - 11.0) < 0.5) {
		col *= 0.82 + 0.15 * sin(rp.y * 2200.0) * near + 0.15 * m1;
		col = mix(col, col * vec3(0.55, 0.45, 0.35), 0.5 * smoothstep(0.6, 0.8, n3(rp * 22.0)));
		rough = 0.9;
	} else if (abs(part - 14.0) < 0.5) {
		// war paint: matt, brushed on, a little worn
		col *= 0.8 + 0.25 * m2 + 0.12 * sin(rp.y * 900.0 + rp.x * 300.0);
		rough = 0.75;
		spec = 0.25;
		emit += col * 0.08;
	} else if (abs(part - 12.0) < 0.5) {
		col *= 0.9 + 0.15 * m1;
		rough = 0.32;
		spec = 0.6;
		rim = 0.2;
	}
	ALBEDO = col;
	EMISSION = emit;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	RIM = rim;
	RIM_TINT = 0.5;
}
"""

# A small candle flame, flickering and swaying (no particles). COLOR: its axis (0..1) and a phase; UV.y how far up it.
const FLAME_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying float t;
void vertex() {
	t = UV.y;
	vec3 ax = normalize(COLOR.rgb * 2.0 - 1.0);
	float ph = COLOR.a * 6.28;
	vec3 sw = normalize(cross(ax, vec3(0.31, 0.12, 0.94)));
	vec3 sw2 = cross(ax, sw);
	float k = t * t;
	VERTEX += sw * k * 0.006 * sin(TIME * 9.0 + ph) + sw2 * k * 0.004 * sin(TIME * 6.3 + ph * 1.7)
			+ ax * t * 0.006 * sin(TIME * 13.0 + ph * 2.3);
}
void fragment() {
	float core = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.4);
	vec3 hot = vec3(1.0, 0.93, 0.7);
	vec3 mid = vec3(1.0, 0.55, 0.12);
	vec3 edge = vec3(0.9, 0.2, 0.03);
	vec3 c = mix(edge, mid, smoothstep(0.0, 0.6, core));
	c = mix(c, hot, smoothstep(0.5, 0.95, core) * (1.0 - smoothstep(0.55, 1.0, t)));
	c = mix(c, edge * 0.8, smoothstep(0.7, 1.0, t) * (1.0 - core));
	c = mix(c, vec3(0.25, 0.35, 1.0), (1.0 - smoothstep(0.0, 0.18, t)) * (1.0 - core) * 0.6);
	ALBEDO = c * 2.2;
}
"""

# The moth: it circles the candle's flame (centre, axis: model space at rest), wobbling in and out and up and down,
# its wings beating. Dusty cream wings with a dark band and an eye spot each, a brown body.
const MOTH_SHADER := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform vec3 centre;
uniform vec3 axis = vec3(0.0, 1.0, 0.0);
uniform float radius = 0.05;
varying vec2 wuv;
varying float wing;
void vertex() {
	wuv = UV;
	wing = COLOR.a;
	vec3 v = VERTEX;
	float ax = abs(v.x);
	float flap = sin(TIME * 24.0) * 0.85 + 0.2;
	if (ax > 0.0016) {
		v = vec3(sign(v.x) * (0.0016 + (ax - 0.0016) * cos(flap)), v.y + (ax - 0.0016) * sin(flap), v.z);
	}
	float th = TIME * 2.4 + 0.5 * sin(TIME * 1.3);
	vec3 up = normalize(axis);
	vec3 e1 = normalize(cross(up, abs(up.z) < 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0)));
	vec3 e2 = cross(up, e1);
	float r = radius * (1.0 + 0.3 * sin(TIME * 3.7) * sin(TIME * 1.1));
	vec3 pos = centre + (e1 * cos(th) + e2 * sin(th)) * r + up * (0.014 * sin(TIME * 2.9) + 0.005 * sin(TIME * 7.3));
	vec3 fwd = -e1 * sin(th) + e2 * cos(th);
	vec3 rt = cross(up, fwd);
	VERTEX = pos + rt * v.x + up * v.y + fwd * v.z;
	NORMAL = normalize(rt * NORMAL.x + up * NORMAL.y + fwd * NORMAL.z);
}
void fragment() {
	vec3 c = COLOR.rgb;
	if (wing > 0.5) {
		float band = smoothstep(0.04, 0.0, abs(wuv.x - 0.55 - 0.1 * (wuv.y - 0.5)));
		float spot = smoothstep(0.12, 0.06, length((wuv - vec2(0.62, 0.7)) * vec2(1.0, 1.6)));
		c *= 1.0 - 0.45 * band;
		c = mix(c, vec3(0.25, 0.16, 0.1), spot);
		c *= 0.85 + 0.25 * wuv.x;
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	BACKLIGHT = vec3(0.35, 0.25, 0.15);
}
"""
