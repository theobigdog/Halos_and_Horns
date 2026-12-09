# The Zombie Demon (Dec 9: one of Ted's three new demons, so the teams have as many outfits each; his picture,
# tools/previews/concepts/dec9/zombie.png, is the brief for the look and mood, "just ideas, not necessary models"): a
# rotting green demon risen from the pit, skull for a face, his ribs showing, a torn loincloth, broken shackles, bat
# wings torn to rags. Goofy-spooky, never gory: rot is mottled green and plum skin, stitches, patches and clean bone;
# where he is torn open, hellfire glows inside instead of anything wet.
#   - his body of its own (Characters.TALL_FIGURE has no entry: his pieces only fit each other), shaped on the tall
#     men's figure (tall_figure_m.gd, M: its torso, arms, legs and joins, so every joint bends as theirs do) and made
#     gaunt by bulk(): a pinched waist and sunken belly under a full ribcage, wiry arms and legs with knobbly elbows
#     and knees, lumpy all over;
#   - his chest torn open (CAV_*: the skin pushed in behind a ragged hole), five pairs of ribs and the breastbone
#     across it, embers glowing deep inside; a little pink worm poking out between two ribs to see what's going on;
#   - the skin (the shader): sickly green, mottled, plum bruises that spread toward his hands and feet,
#     ember sores (small glowing holes, SORES), stitched seams (his left arm sewn back on at the shoulder, a seam
#     across his belly, one round his right thigh; his neck's in zombie_demon_head.gd) and sewn-on patches of greyer
#     skin (PATCHES); his left kneecap bare bone;
#   - bone spikes through his left shoulder, out of both elbows and down the small of his back; a spiked leather
#     pauldron on his right shoulder; a leather bracer on his left forearm; iron shackles on both wrists, each trailing
#     the broken end of its chain;
#   - below: ragged dark shorts, a studded leather belt with a bone skull buckle and a slack length of chain, a spiked
#     leather tasset on his right hip, and a loincloth torn into strips front and back, swinging on Krampus's coat
#     panels (krampus.gd CoatPanels: the helper bones every tall skeleton already has) so his thighs never come
#     through it; big bony feet with long clawed toes;
#   - big long-fingered hands, knobbly knuckles, long dark claws;
#   - wings: demon_wings.gd's (the rig folds and flaps them) with materials of their own: bone struts, a maroon
#     membrane rotted through with holes and a torn trailing edge, embers smouldering round every tear;
#   - his head, jaw, neck and horns: zombie_demon_head.gd.
# One shader (SHADER) paints every part from rest position, part id and UVs; no particles.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const ZH = preload("res://scripts/tall/zombie_demon_head.gd")
const KR = preload("res://scripts/tall/krampus.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

const MOUTH_ROLES := ["demon"]
const NAME := "ZombieDemon"
const LABEL := "Zombie Demon"
const ROLE := "demon"
const CROWN := "horns_zombie"
const CROWN_LABEL := "Ember-cracked horns"

# Colours as seen (the shader turns them linear once).
const PALETTE := {
	"skin": "#63784a", "skin_dark": "#28331c", "skin_light": "#9ba65e", "bruise": "#5c4a64", "rot": "#2e1a20",
	"patch": "#a3a58c", "bone": "#ddd0a0", "bone_dark": "#76653f", "cavity": "#1e0c12", "ember": "#ff6a14",
	"ember_hot": "#ffc24a", "eye": "#ff8a12", "eye_hot": "#ffd45a", "claw": "#271914", "horn": "#5a473a",
	"horn_dark": "#1f1612", "tooth": "#efe4bf", "iron": "#7b7d84", "iron_dark": "#2b2c31", "rust": "#8a4a22",
	"thread": "#2b1c14", "goo": "#9ee04c", "worm": "#e8879f", "mouth": "#2e0c16", "tongue": "#7e3040",
	"memb": "#6d3b3b", "memb_dark": "#2b1316",
}
const CLOTH := "#5f5334"         # the loincloth (vertex colour)
const SHORTS := "#3a3428"
const LEATHER := "#6b4528"
const LEATHER_DARK := "#4a2f1b"

# Part ids (CUSTOM0.w; zombie_demon_head.gd uses the same)
const P_SKIN := 0.0        # COLOR.a a tone (0.5 as is)
const P_BONE := 1.0
const P_CLOTH := 2.0       # COLOR.rgb its colour; UV metres across / down a flap, UV2.y 1 on the flaps (moth holes)
const P_LEATHER := 3.0     # COLOR.rgb
const P_IRON := 4.0
const P_CLAW := 5.0        # UV.y root 0 .. tip 1
const P_EYE := 6.0
const P_SKULL := 7.0       # COLOR.r: the face's shade (sockets and nose deep)
const P_TOOTH := 8.0
const P_HORN := 9.0        # UV.y along; COLOR.a 0 the snapped one
const P_GOO := 10.0
const P_WORM := 11.0
const P_MOUTH := 12.0      # COLOR.a > 0.7 the tongue

const WING_ROOT := Vector3(0.12, 1.72, -0.2)
const WING_SCALE := 0.88

# His chest torn open (in his own build's space, x and y): the hole's middle, its half size, how deep the skin goes in.
const CAV_C := Vector2(0.018, 1.536)
const CAV_R := Vector2(0.126, 0.13)
const CAV_D := 0.03

static var _cache := {}
static var _zct := PackedFloat32Array()


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, role: String, _skin_hex: String) -> void:
	var m := material()
	var panels: bool = KR.CoatPanels.ensure_bones(sk)    # (before the first K.put makes the skin)
	match slot:
		"head":
			var hm := m
			var mouth := role in MOUTH_ROLES
			if mouth:
				# (his own copy: the throat's glow brightens with his jaw alone)
				hm = _own(m)
				MouthRig.mouth_material(sk, hm)
			K.put(sk, "Zombie_Head", ZH.head_mesh(), hm)
			K.put(sk, "Zombie_Neck", ZH.neck_mesh(), hm)
			var jaw := K.hang(sk, "head", "ZombieJaw", ZH.jaw_mesh(), hm).get_child(0) as MeshInstance3D
			if mouth:
				MouthRig.hinge_jaw(sk, jaw, ZH.hinge(), ZH.JAW_OPEN)
		"upper":
			K.put(sk, "Zombie_Upper", _upper_mesh(), m)
		"lower":
			K.put(sk, "Zombie_Lower", _lower_mesh(), m)
			K.put(sk, "Zombie_Loincloth", KR.CoatPanels.remapped(_cloth_mesh(), sk, panels), m)
			if panels and sk.get_node_or_null("CoatPanels") == null:
				var cp: SkeletonModifier3D = KR.CoatPanels.new()
				cp.name = "CoatPanels"
				sk.add_child(cp)


static func hull() -> PackedVector3Array:
	return ZH.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return ZH.crown(hull_pts, material())


# Torn bat wings: demon_wings.gd's mesh (tagged for wing_motion), our own materials.
static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mats := _wing_materials()
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = DemonWings.mesh(side)
		mi.scale = Vector3.ONE * WING_SCALE
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		wing.add_child(mi)
		# the bat's fold: once WingMotion has jointed the wing, its fingers get bones of their own and close on the run
		var fold := WingFold.new()
		fold.name = "Fold"
		fold.side = side
		wing.add_child(fold)
	return n


# ---- the bat's fold, copied from prismatic_fiend.gd (on demon_wings.gd's bones): wing_motion.gd folds a membrane only
# at the elbow and wrist, so on the run the tucked wing stayed a broad fan and its inner panel lay over the forearm as a
# flat slab. WingFold gives each finger a bone of its own (plus a "wing_sag" bone for the inner panel) once
# WingMotion has made its "WingBones" skeleton; FoldMod closes the fingers back along the forearm as the wing tucks.


class WingFold extends Node:
	var side := 1.0

	func _process(_d: float) -> void:
		var wing := get_parent()
		var sk := wing.get_node_or_null("WingBones") as Skeleton3D if wing else null
		if sk == null:
			return
		set_process(false)
		rig(sk, side)

	# The finger bones, the skin and the re-weighted mesh (once a wing; the mesh cached per side).
	static func rig(sk: Skeleton3D, side: float) -> void:
		if sk.find_bone("finger0") >= 0:
			return
		var mi: MeshInstance3D = null
		for c in sk.get_children():
			if c is MeshInstance3D:
				mi = c
		var hand := sk.find_bone("hand")
		var hand_t := sk.find_bone("hand_t")
		if mi == null or hand < 0 or hand_t < 0 or not (mi.mesh is ArrayMesh):
			return
		var ht := sk.get_bone_rest(hand_t).origin
		var f0 := sk.get_bone_count()
		for i in 4:
			var b := sk.add_bone("finger%d" % i)
			sk.set_bone_parent(b, hand)
			sk.set_bone_rest(b, Transform3D.IDENTITY)
		for i in 4:
			var b := sk.add_bone("finger%d_t" % i)
			sk.set_bone_parent(b, f0 + i)
			sk.set_bone_rest(b, Transform3D(Basis(), ht))
		var sag := sk.add_bone("wing_sag")
		sk.set_bone_parent(sag, 0)
		sk.set_bone_rest(sag, Transform3D(Basis(), sk.get_bone_rest(sk.find_bone("fore")).origin))
		for i in 9:
			sk.reset_bone_pose(f0 + i)
		var skin := Skin.new()
		for b in sk.get_bone_count():
			skin.add_bind(b, Transform3D(Basis(), -sk.get_bone_global_rest(b).origin))
		mi.mesh = _fold_mesh(mi.mesh as ArrayMesh, side, hand, hand_t, f0)
		mi.skin = skin
		var mod := FoldMod.new()
		mod.name = "Fold"
		mod.side = side
		mod.f0 = f0
		for fg in DemonWings.FINGERS:
			mod.tip_ang.append(atan2((fg[1] as Vector3).y, (fg[1] as Vector3).x))
		sk.add_child(mod)

	static var _meshes := {}

	# The finger a point (right wing, from the wrist) lies on: {finger index: share}, and how much of the hand's hold
	# goes to the fingers at all (none on the forearm side and over the thumb, none right at the wrist).
	static func _fan(p: Vector3) -> Array:
		var r := Vector2(p.x, p.y).length()
		var a := atan2(p.y, p.x)
		var ang := []
		for fg in DemonWings.FINGERS:
			var m: Vector3 = fg[0]
			var t: Vector3 = fg[1]
			var k := clampf((r - Vector2(m.x, m.y).length()) / maxf(Vector2(t.x, t.y).length() - Vector2(m.x, m.y).length(), 0.01), 0.0, 1.0)
			ang.append(lerpf(atan2(m.y, m.x), atan2(t.y, t.x), k))
		var fa := atan2(-DemonWings.W.y + DemonWings.E.y, -DemonWings.W.x + DemonWings.E.x)      # the forearm's line, back from the wrist
		var take := smoothstep(0.03, 0.14, r) * smoothstep(float(ang[0]) + 0.3, float(ang[0]) + 0.08, a)
		# (over the forearm's line, toward the elbow spur and the leading edge: the hand keeps it)
		take *= smoothstep(fa - 0.12, fa + 0.04, a)
		var w := {}
		if a >= float(ang[0]):
			w[0] = 1.0
		elif a <= float(ang[3]):
			# the inner panel goes with the last finger all the way to the forearm (on the hand it was swung out from
			# under the forearm by the wrist's turn: the slab)
			w[3] = 1.0
		else:
			for i in 3:
				if a >= float(ang[i + 1]):
					var s := (float(ang[i]) - a) / maxf(float(ang[i]) - float(ang[i + 1]), 1e-4)
					w[i] = 1.0 - s
					w[i + 1] = s
					break
		return [w, take]

	static func _fold_mesh(src: ArrayMesh, side: float, hand: int, hand_t: int, f0: int) -> ArrayMesh:
		var key := "%d|%d" % [src.get_instance_id(), int(side)]
		if _meshes.has(key):
			return _meshes[key]
		var out := ArrayMesh.new()
		for s in src.get_surface_count():
			var arr := src.surface_get_arrays(s)
			var fmt := src.surface_get_format(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var wts: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var nb := bones.size() / maxi(verts.size(), 1)
			var uvs: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			for i in verts.size():
				var fan := _fan(Vector3(verts[i].x * side, verts[i].y, verts[i].z) - DemonWings.W)
				var on: Dictionary = fan[0]
				var take: float = fan[1]
				var w := {}
				for k in nb:
					var b := bones[i * nb + k]
					var x := wts[i * nb + k]
					if x <= 0.0:
						continue
					if (b == hand or b == hand_t) and take > 0.0:
						var base := f0 if b == hand else f0 + 4
						w[b] = w.get(b, 0.0) + x * (1.0 - take)
						for fi in on:
							w[base + int(fi)] = w.get(base + int(fi), 0.0) + x * take * float(on[fi])
					else:
						w[b] = w.get(b, 0.0) + x
				# the inner panel's sag (the skin billowing down toward his hip) goes partly onto its own bone at the
				# elbow, which draws it in as he tucks
				if s == 0 and uvs.size() == verts.size() and uvs[i].y >= 3.0:
					var sg := clampf(sin(PI * (uvs[i].y - 3.0)) * pow(uvs[i].x, 1.2) * 1.4, 0.0, 1.0)
					if sg > 0.0:
						for kk in w.keys():
							w[kk] = float(w[kk]) * (1.0 - sg)
						w[f0 + 8] = w.get(f0 + 8, 0.0) + sg
				var ks := w.keys()
				ks.sort_custom(func(a, c): return w[a] > w[c])
				var tot := 0.0
				for k in mini(nb, ks.size()):
					tot += float(w[ks[k]])
				for k in nb:
					if k < ks.size() and tot > 0.0:
						bones[i * nb + k] = int(ks[k])
						wts[i * nb + k] = float(w[ks[k]]) / tot
					else:
						bones[i * nb + k] = 0
						wts[i * nb + k] = 0.0
			arr[Mesh.ARRAY_BONES] = bones
			arr[Mesh.ARRAY_WEIGHTS] = wts
			var flags := 0
			for c in 4:
				if arr[Mesh.ARRAY_CUSTOM0 + c] != null:
					var shift: int = Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS
					flags |= ((fmt >> shift) & Mesh.ARRAY_FORMAT_CUSTOM_MASK) << shift
			out.add_surface_from_arrays(src.surface_get_primitive_type(s), arr, [], {}, flags)
			out.surface_set_material(s, src.surface_get_material(s))
		_meshes[key] = out
		return out


class FoldMod extends SkeletonModifier3D:
	var side := 1.0
	var f0 := 6
	var tip_ang := []        # each finger's direction from the wrist (rest, right wing), radians

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		if sk == null or sk.get_bone_count() < f0 + 9:
			return
		var wing := sk.get_parent() as Node3D
		if wing == null:
			return
		# how far tucked: the elbow folded and the wing swept back (the run, sprint and crouch poses; never in flight)
		var qf := sk.get_bone_pose_rotation(2)
		var elbow := 2.0 * atan2(qf.z * side, qf.w)
		var v := wing.basis * Vector3(side, 0.0, 0.0)
		var sweep := atan2(-v.z, absf(v.x))
		var k := smoothstep(0.2, 0.46, elbow) * smoothstep(0.5, 0.7, sweep)
		var qh := sk.get_bone_pose_rotation(4)
		var hw := 2.0 * atan2(qh.z * side, qh.w)
		var qt := sk.get_bone_pose_rotation(5)
		for i in 4:
			# each finger to just under the forearm's line (fore frame), the first nearest, the fan's order kept
			var want := deg_to_rad(-131.0 - 5.0 * i)
			var turn := k * (want - (float(tip_ang[i]) + hw))
			sk.set_bone_pose_rotation(f0 + i, Quaternion(Vector3.BACK, turn * side))
			sk.set_bone_pose_rotation(f0 + 4 + i, Quaternion.IDENTITY.slerp(qt, 1.0 - 0.8 * k))
			# (the fingers drawn in to about the forearm's length, so the folded hand lies along it)
			sk.set_bone_pose_scale(f0 + i, Vector3.ONE * (1.0 - 0.45 * k))
		sk.set_bone_pose_scale(0, Vector3.ONE * (1.0 - 0.18 * k))
		sk.set_bone_pose_scale(f0 + 8, Vector3.ONE * (1.0 - 0.8 * k))


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _zig(x: float) -> float:
	return 1.0 - 4.0 * absf(fposmod(x / TAU, 1.0) - 0.5)


static func _tab(t: Array, x: float, col: int) -> float:
	if x <= float(t[0][0]):
		return t[0][col]
	for i in t.size() - 1:
		var x1: float = t[i + 1][0]
		if x <= x1:
			var x0: float = t[i][0]
			var f := (x - x0) / (x1 - x0)
			f = f * f * (3.0 - 2.0 * f)
			return lerpf(t[i][col], t[i + 1][col], f)
	return t[t.size() - 1][col]


# A weight rule giving every vertex the figure's weights at one point (a spike, a stud: rigid on what it grows from).
static func _fixed(p: Vector3) -> Callable:
	var w := M.body_weights(p)
	return func(_q: Vector3) -> Dictionary: return w


# A point on the figure moved to him, and the outward normal there (from a second point further out).
static func _on(p0: Vector3, p1: Vector3) -> Array:
	var a := bulk(p0)
	var b := bulk(p1)
	return [a, (b - a).normalized()]


# ---------------- his build: the men's figure made gaunt ----------------
# (every point of the skin, and of what lies on it, is built on M's surfaces and moved through bulk(); the weights stay
# those of the figure's own points, so he bends exactly as it does)

# down the arm: [x, thickness] (heavy shoulders, thick ropy forearms)
const ARM_F := [[0.13, 1.0], [0.2, 1.3], [0.27, 1.42], [0.34, 1.3], [0.42, 1.22], [0.5, 1.2], [0.55, 1.14], [0.6, 1.14],
		[0.635, 1.2], [0.67, 1.34], [0.74, 1.48], [0.82, 1.38], [0.9, 1.16], [0.95, 1.06], [0.99, 1.0], [1.2, 1.0]]
# down the leg: [y, out, in, front, back] (heavy thighs and calves)
const LEG_F := [[0.0, 1.0, 1.0, 1.0, 1.0], [0.1, 1.0, 1.0, 1.0, 1.0], [0.17, 1.0, 0.96, 1.0, 1.0], [0.3, 1.22, 1.08, 1.04, 1.3],
		[0.42, 1.24, 1.1, 1.06, 1.3], [0.52, 1.08, 1.02, 1.04, 1.08], [0.6, 1.1, 1.04, 1.18, 1.02], [0.66, 1.14, 1.06, 1.2, 1.06],
		[0.74, 1.24, 1.1, 1.22, 1.16], [0.86, 1.24, 1.08, 1.2, 1.18], [1.0, 1.12, 1.02, 1.08, 1.08], [1.2, 1.0, 1.0, 1.0, 1.0]]


static func _zc(y: float) -> float:
	if _zct.is_empty():
		_zct.resize(121)
		for i in 121:
			var yy := clampf(0.9 + 0.01 * i, M.CROTCH_Y + 0.005, M.TOP_Y - 0.005)
			_zct[i] = 0.5 * (M.torso_point(yy, PI * 0.5).z + M.torso_point(yy, -PI * 0.5).z)
	var f := clampf((y - 0.9) / 0.01, 0.0, 119.999)
	var i := int(f)
	var zc := lerpf(_zct[i], _zct[i + 1], f - i)
	return lerpf(zc, M.neck_zc(clampf(y, 1.84, 2.04)), smoothstep(1.86, 1.95, y))


# lumps in his flesh: the same for anything at that place (so what lies on the skin stays on it)
static func _lump(p: Vector3) -> float:
	return 1.0 + 0.034 * (ZH.vn(p * 11.0 + Vector3(3.0, 1.0, 7.0)) - 0.5) + 0.016 * (ZH.vn(p * 29.0) - 0.5)


# the torso's width at y (a broad barrel chest, a little in under the ribs, a gut over the belt)
static func _sx(y: float) -> float:
	return 1.0 + 0.24 * g(y - 1.63, 0.14) - 0.02 * g(y - 1.37, 0.05) + 0.1 * g(y - 1.2, 0.08)


static func _torso_f(p: Vector3) -> Vector3:
	var y := p.y
	var zc := _zc(y)
	var dz := p.z - zc
	var keep := smoothstep(1.86, 1.95, y)
	var sx := _sx(y)
	# a deep chest, a dip under the ribs, a bit of a gut; the upper back rounded hard (a hunch)
	var sz := (1.0 + 0.32 * g(y - 1.58, 0.12) - 0.04 * g(y - 1.38, 0.05) + 0.3 * g(y - 1.2, 0.08)) if dz > 0.0 \
			else (1.0 + 0.4 * g(y - 1.66, 0.13))
	var l := lerpf(_lump(p), 1.0, keep)
	sx = lerpf(sx, 1.0, keep) * l
	sz = lerpf(sz, 1.0, keep) * l
	var q := Vector3(p.x * sx, y, zc + dz * sz)
	# the traps: heaped up high between neck and shoulder, and back
	var tr := g(absf(p.x) - 0.12, 0.06) * smoothstep(1.74, 1.9, y) * (1.0 - smoothstep(1.95, 2.02, y))
	q.y += 0.07 * tr
	q.z -= 0.02 * tr
	return q


static func _arm_f(p: Vector3, side: float) -> Vector3:
	var ax := absf(p.x)
	var c := M.arm_center(side, clampf(ax, M.ARM_X0, 1.12))
	var d := p - c
	d.x = 0.0
	var f := _tab(ARM_F, ax, 1) * _lump(p)
	# the elbow's point: a bony knob behind it
	var back := maxf(-d.z / maxf(d.length(), 1e-5), 0.0)
	f += 0.16 * g(ax - M.ELBOW_X - 0.004, 0.026) * back * back
	if d.y < 0.0:
		f = lerpf(1.0 + (f - 1.0) * 0.3, f, smoothstep(0.3, 0.48, ax))
	var q := c + d * f
	q.x = p.x
	return q


static func _leg_f(p: Vector3) -> Vector3:
	var side := 1.0 if p.x >= 0.0 else -1.0
	var c := M.leg_center(side, clampf(p.y, M.LEG_BOT, M.LEG_TOP))
	var d := p - c
	var fx := _tab(LEG_F, p.y, 1) if d.x * side > 0.0 else lerpf(1.0, _tab(LEG_F, p.y, 2), smoothstep(0.0, 0.06, absf(p.x)))
	var fz := _tab(LEG_F, p.y, 3 if d.z > 0.0 else 4)
	var l := _lump(p)
	return Vector3(c.x + d.x * fx * l, p.y, c.z + d.z * fz * l)


# A point of the figure moved to where it is on him, before his chest is torn open.
static func bulk_nc(p: Vector3) -> Vector3:
	var ax := absf(p.x)
	var q := _torso_f(p)
	if p.y > 1.45:
		var wa := smoothstep(0.17, 0.32, ax) * lerpf(smoothstep(1.6, 1.72, p.y), 1.0, smoothstep(0.3, 0.42, ax))
		if wa > 0.0:
			q = q.lerp(_arm_f(p, 1.0 if p.x >= 0.0 else -1.0), wa)
	var wl := smoothstep(1.08, 0.94, p.y)
	if wl > 0.0:
		q = q.lerp(_leg_f(p), wl)
	# his neck carried forward and down with the head (zombie_demon_head.gd HUNCH)
	return ZH.hunch(q)


# How far the torn hole's edge is at (x, y) of his build (1 on its edge; the shader draws the same line).
static func cav_r(x: float, y: float) -> float:
	var d := Vector2((x - CAV_C.x) / CAV_R.x, (y - CAV_C.y) / CAV_R.y)
	var ang := atan2(d.y, d.x)
	var e := 1.0 + 0.07 * sin(5.0 * ang + 1.0) + 0.05 * sin(11.0 * ang + 2.3) + 0.03 * _zig(17.0 * ang)
	return d.length() / e


# How far in (0 .. 1) the skin of his front is pushed there.
static func cav_k(q: Vector3) -> float:
	if q.z < 0.02 or q.y < 1.36 or q.y > 1.72:
		return 0.0
	var k := smoothstep(1.0, 0.62, cav_r(q.x, q.y))
	return k * k * (3.0 - 2.0 * k) * smoothstep(0.02, 0.06, q.z)


# A point of the figure moved to where it is on him.
static func bulk(p: Vector3) -> Vector3:
	var q := bulk_nc(p)
	q.z -= CAV_D * cav_k(q)
	return q


# The front of his chest (before it was torn open) at x, y of his build: its z.
static func _front_z(x: float, y: float) -> float:
	var sx := _sx(y)
	var xm := x / sx
	var q := Vector3.ZERO
	for it in 4:
		q = bulk_nc(M.torso_front(y, xm))
		xm += (x - q.x) / maxf(sx, 0.5)
	return q.z


# The bag's mesh with its first `count` points moved through bulk (his build), skinned as they were where the figure
# put them; normals from the moved shape.
static func _bulked(b, count: int) -> ArrayMesh:
	var m0: ArrayMesh = b.commit()
	for i in count:
		b.v[i] = bulk(b.v[i])
	var a0 := m0.surface_get_arrays(0)
	var a1 := (b.commit() as ArrayMesh).surface_get_arrays(0)
	a1[Mesh.ARRAY_BONES] = a0[Mesh.ARRAY_BONES]
	a1[Mesh.ARRAY_WEIGHTS] = a0[Mesh.ARRAY_WEIGHTS]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a1, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


static func _skin(tone := 0.5) -> Color:
	return Color(0.5, 0.5, 0.5, tone)


# ---------------- shapes ----------------

# A band round a limb or the trunk: surf(t, a, d) -> a point (t 0..1 along, a round, d out from the skin); its outside
# at d1, a lip at each end down to d0. out(p) -> the outward direction; lips facing lip0 / lip1.
static func _band(b, surf: Callable, d0: float, d1: float, nt: int, na: int, out: Callable, lip0: Vector3, lip1: Vector3) -> void:
	var rows := []
	for i in nt + 1:
		var t := float(i) / nt
		var row := []
		for j in na:
			row.append(surf.call(t, TAU * j / na, d1))
		rows.append(row)
	b.group()
	b.grid(rows, out, true)
	for e in 2:
		var t := float(e)
		var lip := [[], []]
		for j in na:
			lip[0].append(surf.call(t, TAU * j / na, d0))
			lip[1].append(surf.call(t, TAU * j / na, d1))
		var dir: Vector3 = lip0 if e == 0 else lip1
		b.group()
		b.grid(lip, func(_p: Vector3) -> Vector3: return dir, true)


# A thin plate over a patch of surface: surf(u, v, d) (u, v 0..1 across it, d out from the skin); its top at
# top(u, v), its underside at d0, a rim between. `inside` a point under it (its faces point away from there).
static func _plate(b, surf: Callable, nu: int, nv: int, d0: float, top: Callable, inside: Vector3) -> void:
	var tops := []
	var bots := []
	for i in nu + 1:
		var u := float(i) / nu
		var tr := []
		var br := []
		for j in nv + 1:
			var v := float(j) / nv
			tr.append(surf.call(u, v, top.call(u, v)))
			br.append(surf.call(u, v, d0))
		tops.append(tr)
		bots.append(br)
	b.group()
	b.grid(tops, func(p: Vector3) -> Vector3: return p - inside)
	b.group()
	b.grid(bots, func(p: Vector3) -> Vector3: return inside - p)
	var ring := []
	for j in nv + 1:
		ring.append(Vector2i(0, j))
	for i in range(1, nu + 1):
		ring.append(Vector2i(i, nv))
	for j in range(nv - 1, -1, -1):
		ring.append(Vector2i(nu, j))
	for i in range(nu - 1, 0, -1):
		ring.append(Vector2i(i, 0))
	var mid: Vector3 = tops[nu / 2][nv / 2]
	b.group()
	for m in ring.size():
		var e0: Vector2i = ring[m]
		var e1: Vector2i = ring[(m + 1) % ring.size()]
		var a: int = b.add(tops[e0.x][e0.y])
		var c: int = b.add(tops[e1.x][e1.y])
		var dd: int = b.add(bots[e1.x][e1.y])
		var f: int = b.add(bots[e0.x][e0.y])
		var o: Vector3 = ((tops[e0.x][e0.y] as Vector3) + (tops[e1.x][e1.y] as Vector3)) * 0.5 - mid
		b.tri(a, c, dd, o)
		b.tri(a, dd, f, o)


# A chain link: an oval ring of wire round c, long along `along`, its plane holding `across`.
static func _link(b, c: Vector3, along: Vector3, across: Vector3, l := 0.0125, w := 0.0075, r := 0.0026) -> void:
	var pts := []
	var n := 14
	for s in n + 1:
		var th := TAU * s / n
		pts.append(c + along.normalized() * cos(th) * l + across.normalized() * sin(th) * w)
	var nrm := along.cross(across).normalized()
	b.group()
	b.round_tube(pts, nrm, 6, func(_t: float) -> float: return r, false)


# A run of links from a to b, sagging `sag` in the middle (gravity at rest), each turned a quarter from the last.
static func _chain(b, a: Vector3, z: Vector3, sag: float, step := 0.019, l := 0.0125, w := 0.0075, r := 0.0026) -> void:
	var len := a.distance_to(z) + sag * 1.2
	var cnt := maxi(int(len / step), 1)
	var prev := a
	var side := (z - a).cross(Vector3.UP)
	if side.length_squared() < 1e-6:
		side = Vector3.RIGHT
	for i in cnt:
		var t := (float(i) + 0.5) / cnt
		var p := a.lerp(z, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		var t2 := minf(t + 0.5 / cnt, 1.0)
		var t1 := maxf(t - 0.5 / cnt, 0.0)
		var dir := (a.lerp(z, t2) + Vector3.DOWN * sag * 4.0 * t2 * (1.0 - t2)) - (a.lerp(z, t1) + Vector3.DOWN * sag * 4.0 * t1 * (1.0 - t1))
		var across := side.normalized() if i % 2 == 0 else dir.cross(side).normalized()
		_link(b, p, dir, across, l, w, r)
		prev = p


# ---------------- the upper body ----------------

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(_skin(), P_SKIN)
	M.torso(b, 64, 0.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(_skin(0.47), P_SKIN)
		M.arm(b, side, -1.0, 24)
	b.use(M.rule())
	_pauldron(b)
	_bracer(b)
	_cuffs(b)
	var n: int = b.v.size()
	for side: float in [-1.0, 1.0]:
		_hand(b, side)
	_ribs(b)
	_worm(b)
	_upper_spikes(b)
	_upper_iron(b)
	_cache["upper"] = _bulked(b, n)
	return _cache["upper"]


# The ribs across the hole in his chest: five pairs sloping down from the breastbone, just under where his skin was,
# and the breastbone down the middle; the ends buried in the skin round the hole.
static func _ribs(b) -> void:
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.5), P_BONE)
	for i in 5:
		var y0 := 1.628 - 0.0415 * i
		for side: float in [-1.0, 1.0]:
			var hw := absf(bulk_nc(M.torso_point(y0 - 0.03, 0.0)).x)
			# out to the hole's edge, then down under the skin
			var xe := 0.01
			while xe < 0.2 and cav_r(xe * side, y0 - 0.048 * pow(xe / 0.16, 1.35)) < 0.97:
				xe += 0.004
			var x1 := minf(xe + 0.016, hw * 0.86)
			var pts := []
			for s in 10:
				var x := lerpf(0.008, x1, float(s) / 9.0)
				var y := y0 - 0.048 * pow(x / 0.16, 1.35)
				var z := _front_z(x * side, y) - 0.0062 + 0.0035 * sin(PI * minf(x / maxf(xe, 0.02), 1.0)) \
						- 0.014 * smoothstep(xe - 0.012, x1, x)
				pts.append(Vector3(x * side, y, z))
			var path := K.spline(pts, 16)
			var cnt := path.size()
			b.group()
			b.sweep(path, Vector3.BACK, 8, func(k: int, j: int) -> Vector2:
				var t := float(k) / (cnt - 1)
				var a := TAU * j / 8.0
				var hh := 0.0102 * (1.0 + 0.18 * g(t, 0.12)) * (1.0 - 0.15 * t)
				return Vector2(cos(a) * hh, sin(a) * 0.0068), true)
	# the breastbone
	var sp := []
	for s in 8:
		var y := lerpf(1.672, 1.428, float(s) / 7.0)
		sp.append(Vector3(0.0, y, _front_z(0.0, y) - 0.0045))
	var spath := K.spline(sp, 14)
	var scnt := spath.size()
	b.group()
	b.sweep(spath, Vector3.BACK, 8, func(k: int, j: int) -> Vector2:
		var t := float(k) / (scnt - 1)
		var a := TAU * j / 8.0
		var w := 0.0125 * (1.0 - 0.6 * smoothstep(0.82, 1.0, t)) * (1.0 + 0.12 * sin(t * 30.0))
		return Vector2(cos(a) * w, sin(a) * 0.0062), true)


# A little pink worm poking out between two ribs on his right, curling up to look about (goofy).
static func _worm(b) -> void:
	b.use(M.rule())
	var x := -0.05
	var y := 1.516
	var fz := _front_z(x, y)
	var pts := [Vector3(x + 0.004, y, fz - 0.024), Vector3(x, y, fz - 0.004), Vector3(x - 0.008, y - 0.002, fz + 0.016),
			Vector3(x - 0.022, y + 0.012, fz + 0.03), Vector3(x - 0.028, y + 0.034, fz + 0.033), Vector3(x - 0.024, y + 0.05, fz + 0.026)]
	var path := K.spline(pts, 26)
	var cnt := path.size()
	b.paint(Color(1, 1, 1, 0.5), P_WORM)
	b.group()
	b.sweep(path, Vector3.BACK, 9, func(k: int, j: int) -> Vector2:
		var t := float(k) / (cnt - 1)
		var a := TAU * j / 9.0
		var r := 0.0062 * (1.0 + 0.09 * absf(sin(t * 44.0))) * sqrt(maxf(1.0 - pow(smoothstep(0.86, 1.0, t), 2.0), 0.05))
		return Vector2(cos(a), sin(a)) * r, true)
	# two dot eyes on its head, looking at you
	var tip: Vector3 = path[cnt - 4]
	var dir: Vector3 = ((path[cnt - 1] as Vector3) - (path[cnt - 6] as Vector3)).normalized()
	var fwd := (Vector3.BACK - dir * dir.dot(Vector3.BACK)).normalized()
	var rt := dir.cross(fwd).normalized()
	b.paint(Color(1, 1, 1, 0.5), P_CLAW)
	for s: float in [-1.0, 1.0]:
		b.group()
		b.blob(tip + fwd * 0.0052 + rt * 0.0028 * s, 3, 6, func(d: Vector3) -> Vector3: return d * 0.0017)


# Bone spikes: three through the top of his left shoulder, one out of each elbow, three down the small of his back.
static func _upper_spikes(b) -> void:
	b.paint(Color(1, 1, 1, 0.5), P_BONE)
	var list := []   # [point on the figure, a point further out, length, radius, extra direction]
	for e in [[0.2, -0.3, 0.078, 0.0155], [0.262, -0.42, 0.062, 0.0135], [0.322, -0.5, 0.046, 0.0115]]:
		list.append([M.arm_point(1.0, e[0], e[1], -0.004), M.arm_point(1.0, e[0], e[1], 0.04), e[2], e[3], Vector3(0.25, 0.45, -0.35)])
	for side: float in [-1.0, 1.0]:
		list.append([M.arm_point(side, M.ELBOW_X + 0.012, -PI * 0.5, -0.004), M.arm_point(side, M.ELBOW_X + 0.012, -PI * 0.5, 0.04),
				0.056, 0.0135, Vector3(0.6 * side, 0.12, 0.0)])
	for e in [[1.27, 0.032, 0.0105], [1.35, 0.036, 0.0115], [1.43, 0.03, 0.0105]]:
		list.append([M.torso_out(e[0], -PI * 0.5, -0.004, 0.0), M.torso_out(e[0], -PI * 0.5, 0.04, 0.0), e[1], e[2], Vector3(0.0, 0.55, 0.0)])
	for e in list:
		var on := _on(e[0], e[1])
		var root: Vector3 = on[0]
		var dir: Vector3 = ((on[1] as Vector3) + (e[4] as Vector3)).normalized()
		var len: float = e[2]
		b.use(_fixed(e[0]))
		ZH.cone(b, [root, root + dir * len * 0.5 + Vector3(0, 0.004, 0), root + dir * len + Vector3(0, 0.008, 0)], Vector3.UP, e[3], 8, 7)


# A spiked leather pauldron over his right shoulder, riveted.
static func _pauldron(b) -> void:
	# two lapped leather lames, each a dome hugging the shoulder, thin at its edges, an iron rim round its lower edge
	for e in [[0.165, 0.315, 1.55, 0.004, 0.0, LEATHER], [0.285, 0.39, 1.4, 0.013, 0.009, LEATHER_DARK]]:
		var x0: float = e[0]
		var x1: float = e[1]
		var pw: float = e[2]
		var d0: float = e[3]
		var lift: float = e[4]
		b.paint(Color(e[5]), P_LEATHER)
		var surf := func(u: float, v: float, d: float) -> Vector3:
			return M.arm_point(-1.0, lerpf(x0, x1, u), lerpf(-pw, pw, v), d)
		var top := func(u: float, v: float) -> float:
			var ph := lerpf(-pw, pw, v)
			var edge := sin(PI * v) * 0.6 + 0.4
			return d0 + 0.0055 * edge + 0.007 * sin(PI * clampf(u, 0.0, 1.0)) * maxf(cos(ph), 0.0) + lift * 0.0
		_plate(b, surf, 7, 14, d0, top, M.arm_center(-1.0, (x0 + x1) * 0.5))
		# the rim
		b.paint(Color(PALETTE["iron"]), P_IRON)
		var pts := []
		for s in 15:
			var v := lerpf(0.02, 0.98, s / 14.0)
			pts.append(surf.call(0.97, v, top.call(0.97, v) - 0.001))
		var path := K.spline(pts, 30)
		b.group()
		b.sweep(path, Vector3.RIGHT, 6, func(_k: int, j: int) -> Vector2:
			var a := TAU * j / 6.0
			return Vector2(cos(a), sin(a)) * 0.0034, true)


static func _bracer(b) -> void:
	var side := 1.0
	var out := func(p: Vector3) -> Vector3:
		var c := M.arm_center(side, absf(p.x))
		return Vector3(0.0, p.y - c.y, p.z - c.z)
	b.paint(Color(LEATHER_DARK), P_LEATHER)
	_band(b, func(t: float, a: float, d: float) -> Vector3: return M.arm_point(side, lerpf(0.715, 0.9, t), a, d),
			0.002, 0.0105, 8, 22, out, Vector3(-side, 0, 0), Vector3(side, 0, 0))
	b.paint(Color(PALETTE["iron"]), P_IRON)
	for x0: float in [0.72, 0.872]:
		_band(b, func(t: float, a: float, d: float) -> Vector3: return M.arm_point(side, lerpf(x0, x0 + 0.022, t), a, d),
				0.009, 0.0145, 1, 22, out, Vector3(-side, 0, 0), Vector3(side, 0, 0))


# Iron shackles on both wrists.
static func _cuffs(b) -> void:
	b.paint(Color(PALETTE["iron"]), P_IRON)
	for side: float in [-1.0, 1.0]:
		var out := func(p: Vector3) -> Vector3:
			var c := M.arm_center(side, absf(p.x))
			return Vector3(0.0, p.y - c.y, p.z - c.z)
		_band(b, func(t: float, a: float, d: float) -> Vector3: return M.arm_point(side, lerpf(0.912, 0.962, t), a, d),
				0.003, 0.0165 + 0.001, 3, 22, out, Vector3(-side, 0, 0), Vector3(side, 0, 0))


# Iron on the upper body: the pauldron's spike and rivets, spikes round the right shackle, the broken chains.
static func _upper_iron(b) -> void:
	b.paint(Color(PALETTE["iron"]), P_IRON)
	for e in [[0.255, -0.15, 0.082, 0.019, Vector3(-0.15, 0.6, -0.1)], [0.205, 0.75, 0.058, 0.015, Vector3(-0.1, 0.5, 0.3)]]:
		var p0 := M.arm_point(-1.0, e[0], e[1], 0.011)
		var on := _on(p0, M.arm_point(-1.0, e[0], e[1], 0.05))
		var dir: Vector3 = ((on[1] as Vector3) + (e[4] as Vector3)).normalized()
		var ln: float = e[2]
		b.use(_fixed(M.arm_point(-1.0, e[0], e[1], 0.0)))
		ZH.cone(b, [on[0], (on[0] as Vector3) + dir * ln * 0.5, (on[0] as Vector3) + dir * ln], Vector3.UP, e[3], 9, 6)
	for k in 7:
		var v := lerpf(0.1, 0.9, k / 6.0)
		var ph := lerpf(-1.4, 1.4, v)
		var dr := 0.013 + 0.0055 * (0.4 + 0.6 * sin(PI * v)) + 0.0056 * maxf(cos(ph), 0.0)
		var q0 := M.arm_point(-1.0, 0.36, ph, 0.0)
		var qo := _on(M.arm_point(-1.0, 0.36, ph, dr), M.arm_point(-1.0, 0.36, ph, 0.05))
		b.use(_fixed(q0))
		b.group()
		var c: Vector3 = qo[0]
		var n: Vector3 = qo[1]
		b.blob(c, 4, 7, func(d: Vector3) -> Vector3: return d * 0.0048 + n * maxf(d.dot(n), 0.0) * 0.001)
	# spikes round the right shackle
	for k in 4:
		var ph := TAU * k / 4.0 + 0.4
		var q0 := M.arm_point(-1.0, 0.937, ph, 0.0)
		var qo := _on(M.arm_point(-1.0, 0.937, ph, 0.015), M.arm_point(-1.0, 0.937, ph, 0.05))
		b.use(_fixed(q0))
		var r0: Vector3 = qo[0]
		var nd: Vector3 = qo[1]
		ZH.cone(b, [r0, r0 + nd * 0.012, r0 + nd * 0.024], Vector3.UP, 0.0075, 7, 4)
	# the broken chains: three links off the top of each shackle, hanging down past the back of the hand at rest
	for side: float in [-1.0, 1.0]:
		var q0 := M.arm_point(side, 0.94, 0.0, 0.0)
		b.use(_fixed(q0))
		var a := bulk(M.arm_point(side, 0.94, 0.0, 0.019))
		var z := a + Vector3(0.062 * side, 0.016, -0.012)
		var ld := (z - a).normalized()
		for i in 3:
			var c := a.lerp(z, (float(i) + 0.3) / 3.0)
			var across := Vector3.BACK if i % 2 == 0 else ld.cross(Vector3.BACK).normalized()
			_link(b, c, ld, across, 0.0125, 0.0075, 0.0027)


# A big bony hand: a long palm, four long knobbly fingers curling down, a thumb forward, long dark claws. Drawn HK
# times the figure's hand, out from the wrist.
const HK := 1.42


static func _hand(b, side: float) -> void:
	b.use(M.rule())
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var y0 := M.ARM_Y
	var w0 := Vector3(0.975, y0, z0)
	var hp := func(v: Vector3) -> Vector3: return (w0 + (v - w0) * HK) * Vector3(side, 1.0, 1.0)
	var rings := []
	for i in 9:
		var t := float(i) / 8.0
		var x := lerpf(0.95, 1.082, t)
		var hw := lerpf(0.034, 0.045, smoothstep(0.0, 0.5, t)) - 0.004 * smoothstep(0.85, 1.0, t)
		var hh := lerpf(0.028, 0.019, smoothstep(0.0, 0.75, t))
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			var up := sin(a)
			var kn := 0.004 * g(t - 0.86, 0.08) * maxf(up, 0.0) * (0.6 + 0.4 * absf(sin(cos(a) * 7.0)))
			var tendon := 0.0016 * maxf(up, 0.0) * absf(sin(cos(a) * 7.0)) * smoothstep(0.2, 0.7, t)
			ring.append(hp.call(Vector3(x, y0 + up * (hh + kn + tendon) - 0.002, z0 + cos(a) * hw)))
		rings.append(ring)
	b.group()
	b.paint(_skin(0.44), P_SKIN)
	b.tube(rings, false)
	b.group()
	var endc: Vector3 = hp.call(Vector3(1.081, y0 - 0.003, z0))
	b.blob(endc, 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.013, 0.015, 0.038) * HK)
	for f in 4:
		var z := z0 + lerpf(0.029, -0.029, f / 3.0)
		var len: float = [0.106, 0.118, 0.112, 0.09][f]
		var x0 := 1.074
		var zs := z0 + (z - z0) * 1.25
		var pts := [Vector3(x0, y0 - 0.001, z), Vector3(x0 + len * 0.36, y0 - 0.005, lerpf(z, zs, 0.5)),
				Vector3(x0 + len * 0.7, y0 - 0.02, zs), Vector3(x0 + len, y0 - 0.046, zs)]
		var hpts := []
		for p: Vector3 in pts:
			hpts.append(hp.call(p))
		_digit(b, hpts, 0.0118 * HK, 0.064)
	var thumb := [Vector3(0.982, y0 - 0.006, z0 + 0.03), Vector3(1.025, y0 - 0.014, z0 + 0.056), Vector3(1.062, y0 - 0.03, z0 + 0.068)]
	var tp := []
	for p: Vector3 in thumb:
		tp.append(hp.call(p))
	_digit(b, tp, 0.0138 * HK, 0.054)


# A knobbly finger or toe along pts (skin), its dark claw carried on from its end, hooking down.
static func _digit(b, pts: Array, r: float, claw_len: float, tone := 0.44) -> void:
	var path := K.spline(pts, 12)
	var cnt := path.size()
	b.paint(_skin(tone), P_SKIN)
	b.group()
	b.sweep(path, Vector3.UP, 9, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / 9.0
		var rr := r * (1.0 - 0.28 * t) * (1.0 + 0.2 * g(t - 0.36, 0.06) + 0.16 * g(t - 0.7, 0.05))
		rr *= sqrt(maxf(1.0 - pow(smoothstep(0.86, 1.0, t), 2.0) * 0.7, 0.0))
		return Vector2(cos(a), sin(a)) * rr, true)
	var last: Vector3 = path[cnt - 1]
	var dir: Vector3 = (last - (path[cnt - 3] as Vector3)).normalized()
	var root := last - dir * r * 1.1
	var cpts := [root, last + dir * claw_len * 0.45 + Vector3.DOWN * claw_len * 0.08,
			last + dir * claw_len * 0.8 + Vector3.DOWN * claw_len * 0.5]
	b.paint(Color(1, 1, 1, 0.5), P_CLAW)
	ZH.cone(b, cpts, Vector3.UP, r * 0.85, 7, 7, 0.8)


# ---------------- the lower body ----------------

const HEM := 0.872             # the shorts' ragged hem (about)
const BELT := Vector2(1.133, 1.2)


static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(_skin(0.47), P_SKIN)
		M.leg_tube(b, side, M.LEG_TOP, M.LEG_BOT, 0.0, 22, true)
	# ragged shorts
	b.paint(Color(SHORTS), P_CLOTH)
	b.group()
	M.torso(b, 48, 0.0, 0.007, M.CROTCH_Y, 1.17, true)
	for side: float in [-1.0, 1.0]:
		_shorts_leg(b, side)
	# the belt
	b.paint(Color(LEATHER), P_LEATHER)
	var out := func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - _zc(p.y))
	_band(b, func(t: float, a: float, d: float) -> Vector3: return M.torso_out(lerpf(BELT.x, BELT.y, t), a, d, 0.0),
			0.005, 0.0205, 3, 48, out, Vector3.DOWN, Vector3.UP)
	_tasset(b)
	var n: int = b.v.size()
	for side: float in [-1.0, 1.0]:
		_foot(b, side)
	_knee_bone(b)
	_belt_bits(b)
	_cache["lower"] = _bulked(b, n)
	return _cache["lower"]


# A leg of the shorts from the hips down to a torn hem.
static func _shorts_leg(b, side: float) -> void:
	var na := 22
	var nr := 9
	var hem := []
	for j in na:
		var u := float(j) / na
		hem.append(HEM + 0.022 * _zig(u * TAU * 5.0 + side * 1.3) + 0.014 * sin(u * TAU * 2.0 + side) - 0.02 * g(u - 0.35, 0.08))
	var rings := []
	for i in nr + 1:
		var t := float(i) / nr
		var ring := []
		for j in na:
			var y := lerpf(M.LEG_TOP, hem[j], t)
			ring.append(M.leg_point(side, y, TAU * j / na, 0.007))
		rings.append(ring)
	b.group()
	b.tube(rings, false)
	var lip := [[], []]
	for j in na:
		lip[0].append(M.leg_point(side, hem[j], TAU * j / na, 0.007))
		lip[1].append(M.leg_point(side, hem[j] + 0.003, TAU * j / na, -0.001))
	b.group()
	b.grid(lip, func(_p: Vector3) -> Vector3: return Vector3.DOWN, true)


# A spiked leather tasset on his right hip, hung from the belt.
static func _tasset(b) -> void:
	b.paint(Color(LEATHER_DARK), P_LEATHER)
	var surf := func(u: float, v: float, d: float) -> Vector3:
		return M.torso_out(lerpf(1.19, 1.015, u), lerpf(PI - 0.5, PI + 0.42, v), d, 0.0)
	var top := func(u: float, v: float) -> float: return 0.029 + 0.006 * u + 0.004 * sin(PI * v)
	_plate(b, surf, 7, 8, 0.022 + 0.0, top, Vector3(-0.05, 1.1, -0.01))


# His bare left kneecap: bone showing through torn skin (the shader draws the tear round it).
static func _knee_bone(b) -> void:
	var p0 := M.leg_point(1.0, 0.618, 0.12, 0.0)
	var on := _on(p0, M.leg_point(1.0, 0.618, 0.12, 0.04))
	var n: Vector3 = on[1]
	var up := (Vector3.UP - n * n.dot(Vector3.UP)).normalized()
	var rt := up.cross(n).normalized()
	var c: Vector3 = (on[0] as Vector3) - n * 0.004
	b.use(_fixed(p0))
	b.paint(Color(1, 1, 1, 0.5), P_BONE)
	b.group()
	b.blob(c, 7, 12, func(d: Vector3) -> Vector3: return rt * d.x * 0.027 + up * d.y * 0.031 + n * d.z * 0.013)


# The belt's studs and its bone skull buckle, a slack length of chain from the buckle to his left hip, the tasset's
# studs and spike.
static func _belt_bits(b) -> void:
	var by := 0.5 * (BELT.x + BELT.y)
	b.paint(Color(PALETTE["iron"]), P_IRON)
	for k in 14:
		var a := TAU * k / 14.0 - PI * 0.5 + 0.22
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.45:
			continue
		var q0 := M.torso_out(by, a, 0.0, 0.0)
		var on := _on(M.torso_out(by, a, 0.0205, 0.0), M.torso_out(by, a, 0.06, 0.0))
		b.use(_fixed(q0))
		b.group()
		var c: Vector3 = on[0]
		var nn: Vector3 = on[1]
		b.blob(c, 4, 7, func(d: Vector3) -> Vector3: return d * Vector3(0.0062, 0.0062, 0.0062) + nn * maxf(d.dot(nn), 0.0) * 0.0015)
	# the skull buckle
	var fo := _on(M.torso_out(by, PI * 0.5, 0.0205, 0.0), M.torso_out(by, PI * 0.5, 0.06, 0.0))
	var c0: Vector3 = (fo[0] as Vector3) + (fo[1] as Vector3) * 0.008
	var nz: Vector3 = fo[1]
	var up := (Vector3.UP - nz * nz.dot(Vector3.UP)).normalized()
	var rt := up.cross(nz).normalized()
	b.use(["hips"])
	b.paint(Color(1, 1, 1, 0.5), P_BONE)
	b.group()
	b.blob(c0 + up * 0.006, 8, 12, func(d: Vector3) -> Vector3:
		var q := Vector3(d.x * 0.03, d.y * (0.029 if d.y > 0.0 else 0.022), d.z * 0.016)
		return rt * q.x + up * q.y + nz * q.z)
	b.group()
	b.blob(c0 - up * 0.021, 5, 10, func(d: Vector3) -> Vector3: return rt * d.x * 0.019 + up * d.y * 0.009 + nz * d.z * 0.011)
	b.paint(Color(1, 1, 1, 0.5), P_MOUTH)
	for sx: float in [-1.0, 1.0]:
		b.group()
		b.blob(c0 + rt * 0.0115 * sx + up * 0.002 + nz * 0.0128, 4, 8, func(d: Vector3) -> Vector3:
			return rt * d.x * 0.0085 + up * d.y * 0.0088 + nz * d.z * 0.004)
	b.group()
	b.blob(c0 - up * 0.011 + nz * 0.013, 3, 6, func(d: Vector3) -> Vector3: return rt * d.x * 0.004 + up * d.y * 0.005 + nz * d.z * 0.003)
	# the chain: from the buckle's side, slack, to the belt at his left hip
	b.paint(Color(PALETTE["iron"]), P_IRON)
	var a := c0 + rt * 0.03 - up * 0.008
	var z := bulk(M.torso_out(by - 0.01, 0.42, 0.026, 0.0))
	_chain(b, a, z, 0.05)
	# the tasset's studs and spike
	for k in 3:
		var u := 0.3
		var v := lerpf(0.2, 0.8, k / 2.0)
		var y := lerpf(1.19, 1.015, u)
		var aa := lerpf(PI - 0.5, PI + 0.42, v)
		var q0 := M.torso_out(y, aa, 0.0, 0.0)
		var on := _on(M.torso_out(y, aa, 0.0328, 0.0), M.torso_out(y, aa, 0.07, 0.0))
		b.use(_fixed(q0))
		b.group()
		var c: Vector3 = on[0]
		b.blob(c, 4, 7, func(d: Vector3) -> Vector3: return d * 0.0058)
	var sy := lerpf(1.19, 1.015, 0.62)
	var sq := M.torso_out(sy, PI - 0.02, 0.0, 0.0)
	var so := _on(M.torso_out(sy, PI - 0.02, 0.033, 0.0), M.torso_out(sy, PI - 0.02, 0.07, 0.0))
	var sd: Vector3 = ((so[1] as Vector3) + Vector3(0, -0.15, 0)).normalized()
	b.use(_fixed(sq))
	ZH.cone(b, [so[0], (so[0] as Vector3) + sd * 0.022, (so[0] as Vector3) + sd * 0.044], Vector3.UP, 0.012, 8, 5)


# A big bony foot: a long knobbly block from heel to ball, three long clawed toes splayed and a small inner one, the
# ankle bones standing out.
static func _foot(b, side: float) -> void:
	b.use(M.rule())
	var x := M.HIP_X * side
	var path := K.spline([Vector3(x, 0.06, -0.102), Vector3(x, 0.072, -0.04), Vector3(x, 0.058, 0.035), Vector3(x, 0.046, 0.092)], 12)
	var cnt := path.size()
	b.paint(_skin(0.44), P_SKIN)
	b.group()
	b.sweep(path, Vector3.UP, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var w := 0.039 + 0.013 * smoothstep(0.25, 0.9, t)
		var h := lerpf(0.062, 0.04, smoothstep(0.2, 1.0, t))
		var a := TAU * j / 14.0
		var yy := sin(a) * h
		yy = maxf(yy, -((path[i] as Vector3).y - 0.004))
		var round_end := lerpf(0.6, 1.0, sqrt(smoothstep(0.0, 0.2, t))) * lerpf(1.0, 0.86, smoothstep(0.85, 1.0, t))
		var tendon := 0.003 * maxf(sin(a), 0.0) * absf(sin(cos(a) * 5.0)) * smoothstep(0.4, 0.9, t)
		return Vector2(cos(a) * w * round_end, yy + tendon), true)
	# the ankle bones
	for e in [[0.04, 0.112, -0.058], [-0.034, 0.12, -0.06]]:
		b.group()
		var c := Vector3(x + float(e[0]) * side, e[1], e[2])
		b.blob(c, 5, 8, func(d: Vector3) -> Vector3: return d * Vector3(0.013, 0.017, 0.015))
	# toes
	for k in 4:
		var inner := k == 3
		var u := -1.5 if inner else float(k - 1)
		var spread := u * 0.26 * side
		var dir := Vector3(sin(spread), 0.0, cos(spread))
		var root := Vector3(x + u * 0.024 * side, 0.05, 0.072 if not inner else 0.02)
		var len := (0.115 - absf(u) * 0.012) if not inner else 0.05
		var pts := [root, root + dir * len * 0.4 + Vector3(0, 0.008, 0), root + dir * len * 0.78 + Vector3(0, -0.008, 0),
				root + dir * len + Vector3(0, -0.026, 0)]
		_digit(b, pts, 0.0175 if not inner else 0.012, 0.045 if not inner else 0.03, 0.42)


# ---------------- the loincloth ----------------
# A flap of torn cloth before him and one behind, tucked under the belt and hanging straight from the most forward
# (or rearward) of him, torn into strips toward the hem. Each hangs on Krampus's coat panels (the stand-in bones in
# the mesh: KR.CoatPanels.STANDINS) from a little below the belt, left and right halves on their own thigh's panel.

static func _flap_weights(front: bool) -> Callable:
	return func(p: Vector3) -> Dictionary:
		# (the back flap only part way with its thigh: heavy cloth trails, it doesn't stick out behind him)
		var h := smoothstep(1.13, 0.97, p.y) * (1.0 if front else 0.72)
		var sl := smoothstep(-0.07, 0.07, p.x)
		var st: Array = KR.CoatPanels.STANDINS
		var out := {"hips": 1.0 - h + 0.0001}
		if front:
			out[st[0]] = h * sl + 0.0001
			out[st[1]] = h * (1.0 - sl) + 0.0001
		else:
			out[st[2]] = h * sl + 0.0001
			out[st[3]] = h * (1.0 - sl) + 0.0001
		return M._top4(out)


# How far forward (front) or back he reaches at height y within |x| < half: the shorts, the legs (his build).
static func _reach(y: float, half: float, front: bool) -> float:
	var best := -INF if front else INF
	var pts := []
	if y > M.CROTCH_Y + 0.01:
		for s in 64:
			pts.append(bulk(M.torso_out(y, TAU * s / 64.0, 0.007, 0.0)))
	for side: float in [-1.0, 1.0]:
		if y < M.LEG_TOP and y > 0.2:
			for s in 40:
				pts.append(bulk(M.leg_point(side, y, TAU * s / 40.0, 0.007 if y > HEM - 0.03 else 0.0)))
	for p: Vector3 in pts:
		if absf(p.x) < half:
			best = maxf(best, p.z) if front else minf(best, p.z)
	return best


static func _cloth_mesh() -> ArrayMesh:
	if _cache.has("cloth"):
		return _cache["cloth"]
	var b := K.Bag.new()
	b.paint(Color(CLOTH), P_CLOTH)
	_flap(b, true, 0.124, 0.74, 4, 41)
	_flap(b, false, 0.13, 0.79, 4, 59)
	_cache["cloth"] = b.commit()
	return _cache["cloth"]


const THICK := 0.0085     # how thick his loincloth is (heavy felted cloth)


static func _flap(b, front: bool, half: float, hem: float, strips: int, seed: int) -> void:
	b.use(_flap_weights(front))
	var sgn := 1.0 if front else -1.0
	var top := 1.172
	var split := 0.94
	# the hanging line: z at each height, from the belt down (never in closer than what is above it)
	var ys := []
	var zs := []
	var n_rows := 26
	var hang := -INF
	for i in n_rows + 1:
		var y := lerpf(top, hem - 0.06, float(i) / n_rows)
		var r := _reach(y, half + 0.02, front) * sgn
		var clr := lerpf(0.016, 0.026, smoothstep(top, top - 0.08, y))
		hang = maxf(hang, r + clr) if i > 2 else r + clr
		ys.append(y)
		zs.append(hang * sgn)
	var zat := func(y: float) -> float:
		var f := clampf((top - y) / (top - (hem - 0.06)) * n_rows, 0.0, n_rows - 0.001)
		var i := int(f)
		return lerpf(zs[i], zs[i + 1], f - i)
	var pt := func(u: float, y: float, off: float) -> Vector3:
		var x := lerpf(-half, half, u)
		# (the outer edges drawn in round him a little; the hem stirred by a slight wave)
		var z: float = zat.call(y) - sgn * (0.38 * x * x) + sgn * off
		return Vector3(x, y, z + sgn * 0.004 * sin(u * 9.0 + y * 20.0) * smoothstep(split, hem, y))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	# the whole cloth down to `split`
	var nu := strips * 3
	var rows_u := 8
	for face in 2:
		var off := 0.0 if face == 0 else -THICK
		var rows := []
		var uvs := []
		for i in rows_u + 1:
			var y := lerpf(top, split, float(i) / rows_u)
			var row := []
			var urow := []
			for j in nu + 1:
				var u := float(j) / nu
				row.append(pt.call(u, y, off))
				urow.append(Vector2(u * half * 2.0, top - y))
			rows.append(row)
			uvs.append(urow)
		var o := Vector3(0, 0, sgn) * (1.0 if face == 0 else -1.0)
		b.group()
		b.grid(rows, func(_p: Vector3) -> Vector3: return o, false, uvs, _flag_rows(rows))
	# its two side edges closed (thick, felted cloth)
	for u: float in [0.0, 1.0]:
		var rows := []
		for i in rows_u + 1:
			var y := lerpf(top, split, float(i) / rows_u)
			rows.append([pt.call(u, y, 0.0), pt.call(u, y, -THICK)])
		var o := Vector3(-1.0 if u == 0.0 else 1.0, 0.0, 0.0)
		b.group()
		b.grid(rows, func(_p: Vector3) -> Vector3: return o)
	# the tatters: a few heavy strips, each torn to its own length with a jagged end, a little apart toward their ends;
	# each a closed band (front, back and edges), so they read thick, never as cards
	var cols := 6
	for s in strips:
		var u0 := float(s) / strips
		var u1 := float(s + 1) / strips
		var len := hem - rng.randf_range(0.0, 0.07) - (0.035 if s % 2 == 1 else 0.0)
		var ends := []
		for j in cols:
			# (the end torn ragged: every column ends at its own length, in teeth)
			ends.append(len + rng.randf_range(-0.03, 0.03) + (0.022 if j % 2 == 1 else -0.006))
		var rows_s := 7
		var rings := []
		var uv2 := []
		for i in rows_s + 1:
			var t := float(i) / rows_s
			var shrink := 0.1 * t * t
			var fr := []
			for j in cols:
				var c := float(j) / (cols - 1)
				var y := lerpf(split, ends[j], t)
				var u := lerpf(lerpf(u0, u1, shrink * 0.5 + 0.015), lerpf(u0, u1, 1.0 - shrink * 0.5 - 0.015), c)
				fr.append([u, y])
			var ring := []
			for j in cols:
				ring.append(pt.call(fr[j][0], fr[j][1], 0.0))
			for j in range(cols - 1, -1, -1):
				ring.append(pt.call(fr[j][0], fr[j][1], -THICK * (1.0 - 0.3 * t)))
			rings.append(ring)
			uv2.append(Vector2.ZERO)
		b.group()
		b.tube(rings, true, uv2)


static func _flag_rows(rows: Array) -> Array:
	var out := []
	for r in rows:
		var row := []
		for _p in r:
			row.append(Vector2(0.0, 1.0))
		out.append(row)
	return out


# ---------------- the materials ----------------

static func _own(shared: ShaderMaterial) -> ShaderMaterial:
	var own := ShaderMaterial.new()
	own.shader = shared.shader
	for u in shared.shader.get_shader_uniform_list():
		own.set_shader_parameter(u["name"], shared.get_shader_parameter(u["name"]))
	return own


# (colours go to vec3 uniforms as plain vectors: a Color reaches the shader already made linear)
static func _params() -> Dictionary:
	var params := {}
	for k in PALETTE:
		var c := Color(PALETTE[k])
		params[k + "_col"] = Vector3(c.r, c.g, c.b)
	return params


static func material() -> ShaderMaterial:
	return K.material("zombie_demon", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), _params())


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _v4(v: Vector3, w: float) -> String:
	return "vec4(%.5f, %.5f, %.5f, %.4f)" % [v.x, v.y, v.z, w]


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	# the sores: [point on the figure, radius]
	var sores := [[M.torso_out(1.745, PI * 0.5 + 0.62, 0.0, 0.0), 0.021], [M.torso_out(1.29, 0.62, 0.0, 0.0), 0.017],
			[M.arm_point(-1.0, 0.775, 0.7, 0.0), 0.019], [M.leg_point(1.0, 0.75, 1.15, 0.0), 0.019],
			[M.leg_point(-1.0, 0.4, PI - 0.5, 0.0), 0.017], [M.torso_out(1.56, -PI * 0.5 + 0.5, 0.0, 0.0), 0.023],
			[M.arm_point(1.0, 0.5, -2.1, 0.0), 0.016]]
	var so := []
	for e in sores:
		so.append(_v4(bulk(e[0]), e[1]))
	var knee := bulk(M.leg_point(1.0, 0.618, 0.12, 0.0))
	# the patches: [centre on the figure, half size]
	var patches := [[M.arm_point(-1.0, 0.5, -0.35, 0.0), Vector3(0.042, 0.034, 0.04)],
			[M.torso_out(1.31, -PI * 0.5 + 0.38, 0.0, 0.0), Vector3(0.05, 0.045, 0.07)],
			[M.leg_point(1.0, 0.42, 0.35, 0.0), Vector3(0.032, 0.05, 0.05)]]
	var pc := []
	var ph := []
	for e in patches:
		pc.append(_v3(bulk(e[0])))
		ph.append(_v3(e[1]))
	var ba := bulk(M.torso_out(1.41, PI * 0.5 + 0.62, 0.0, 0.0))
	var bb := bulk(M.torso_out(1.215, PI * 0.5 - 0.5, 0.0, 0.0))
	var lc := M.leg_center(-1.0, 0.79)
	var nz := M.neck_zc(1.95)
	var hc := ZH.centre()
	var code := SHADER.replace("$SORES", ", ".join(so)).replace("$KNEE", _v3(knee)) \
			.replace("$PC", ", ".join(pc)).replace("$PH", ", ".join(ph)) \
			.replace("$CAVC", "vec2(%.4f, %.4f)" % [CAV_C.x, CAV_C.y]).replace("$CAVR", "vec2(%.4f, %.4f)" % [CAV_R.x, CAV_R.y]) \
			.replace("$BA", "vec2(%.4f, %.4f)" % [ba.x, ba.y]).replace("$BB", "vec2(%.4f, %.4f)" % [bb.x, bb.y]) \
			.replace("$LC", "vec2(%.4f, %.4f)" % [lc.x, lc.z]).replace("$NZ", "%.4f" % nz).replace("$HU", _v3(ZH.HUNCH)).replace("$ARMY", "%.4f" % M.ARM_Y) \
			.replace("$HC", _v3(hc)).replace("$MY", "%.4f" % ZH.xf(Vector3(0.0, ZH.TEETH_Y, 0.0)).y).replace("$ML", "%.4f" % ZH._gape(ZH.xf(Vector3(0.0, 2.004, 0.1 + ZH.ZC))).y).replace("$EYEL", _v3(ZH.eye_c(1.0))).replace("$EYER", _v3(ZH.eye_c(-1.0))) \
			+ NOISE + FRAG
	_cache["code"] = code
	return code


static func _wing_materials() -> Array:
	if not _cache.has("wing_mats"):
		var out := []
		for code in [WING_SKIN + NOISE + WING_SKIN_FRAG, WING_BONE + NOISE + WING_BONE_FRAG]:
			var sh := Shader.new()
			sh.code = code
			var m := ShaderMaterial.new()
			m.shader = sh
			var p := _params()
			for k in p:
				m.set_shader_parameter(k, p[k])
			out.append(m)
		_cache["wing_mats"] = out
	return _cache["wing_mats"]


const SHADER := """
uniform vec3 skin_col; uniform vec3 skin_dark_col; uniform vec3 skin_light_col; uniform vec3 bruise_col; uniform vec3 rot_col;
uniform vec3 patch_col; uniform vec3 bone_col; uniform vec3 bone_dark_col; uniform vec3 cavity_col; uniform vec3 ember_col;
uniform vec3 ember_hot_col; uniform vec3 eye_col; uniform vec3 eye_hot_col; uniform vec3 claw_col; uniform vec3 horn_col;
uniform vec3 horn_dark_col; uniform vec3 tooth_col; uniform vec3 iron_col; uniform vec3 iron_dark_col; uniform vec3 rust_col;
uniform vec3 thread_col; uniform vec3 goo_col; uniform vec3 worm_col; uniform vec3 mouth_col; uniform vec3 tongue_col;
uniform float mouth_open = 0.0;   // (0 shut .. 1 his jaw dropped its widest: scripts/mouth_rig.gd, on his own copy)
varying vec3 rp;
varying float part;
varying vec4 vc;

const vec4 SORES[7] = vec4[7]($SORES);
const vec3 KNEE = $KNEE;
const vec3 PATCH_C[3] = vec3[3]($PC);
const vec3 PATCH_H[3] = vec3[3]($PH);
const vec2 CAV_C = $CAVC;
const vec2 CAV_R = $CAVR;
const vec2 BELLY_A = $BA;
const vec2 BELLY_B = $BB;
const vec2 LEG_RC = $LC;
const float NECK_Z = $NZ;
const vec3 HUNCH = $HU;
// a point of his neck put back where it was before he slouched (the head and neck are carried forward and down)
vec3 unhunch(vec3 p) {
	float s = smoothstep(1.84, 2.0, p.y - HUNCH.y * smoothstep(1.84, 2.0, p.y));
	return p - HUNCH * s;
}
const float ARM_Y = $ARMY;
const vec3 HEAD_C = $HC;
const float MOUTH_Y = $MY;
const float MAW_LO = $ML;
const vec3 EYE_L = $EYEL;
const vec3 EYE_R = $EYER;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vc = COLOR;
}
"""

# Integer-hash noise (never the sin hash), and Voronoi cracks.
const NOISE := """
uint hu(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
float hi(ivec3 c) { return float(hu(uvec3(c)) & 16777215u) / 16777215.0; }
vec3 hv(ivec3 c) {
	uint h = hu(uvec3(c));
	return vec3(float(h & 1023u), float((h >> 10u) & 1023u), float((h >> 20u) & 1023u)) / 1023.0;
}
float n3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hi(i), hi(i + ivec3(1, 0, 0)), f.x), mix(hi(i + ivec3(0, 1, 0)), hi(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(hi(i + ivec3(0, 0, 1)), hi(i + ivec3(1, 0, 1)), f.x), mix(hi(i + ivec3(0, 1, 1)), hi(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
vec2 cracks(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				ivec3 c = ivec3(x, y, z);
				vec3 r = vec3(c) + hv(i + c) - f;
				float d = dot(r, r);
				if (d < d1) { d2 = d1; d1 = d; id = hi(i + c + ivec3(17, 5, 3)); } else if (d < d2) { d2 = d; }
			}
		}
	}
	return vec2(sqrt(d2) - sqrt(d1), id);
}
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
"""

const FRAG := """
vec3 bump_n(vec3 n, vec3 pos, float h, float k) {
	vec3 dpx = dFdx(pos);
	vec3 dpy = dFdy(pos);
	float hx = dFdx(h);
	float hy = dFdy(h);
	vec3 r1 = cross(dpy, n);
	vec3 r2 = cross(n, dpx);
	float det = dot(dpx, r1);
	vec3 gr = sign(det) * (hx * r1 + hy * r2);
	return normalize(abs(det) * n - k * gr);
}

float zig(float x) { return 1.0 - 4.0 * abs(fract(x / 6.2831853) - 0.5); }

// the torn hole in his chest: 1 on its edge (zombie_demon.gd cav_r draws the same line in the geometry)
float cav_r(vec2 p) {
	vec2 d = (p - CAV_C) / CAV_R;
	float ang = atan(d.y, d.x);
	float e = 1.0 + 0.07 * sin(5.0 * ang + 1.0) + 0.05 * sin(11.0 * ang + 2.3) + 0.03 * zig(17.0 * ang);
	return length(d) / e;
}

// stitches across a seam: d metres across it, s metres along it
float stitches(float d, float s) {
	float sp = 0.0135;
	float aa = clamp(fwidth(s) / sp * 1.6, 0.0, 1.0);
	float k = abs(fract(s / sp) - 0.5) * 2.0;
	float bar = (1.0 - smoothstep(0.2, 0.36, k)) * (1.0 - smoothstep(0.0055, 0.007, abs(d)));
	float cut = 1.0 - smoothstep(0.0007, 0.0018, abs(d));
	return mix(max(bar, cut * 0.7), 0.3 * (1.0 - smoothstep(0.004, 0.008, abs(d))), aa);
}

// bone: old ivory, yellowed and grimy
vec3 bone_at(vec3 p, out float h) {
	float m = 0.6 * n3(p * 26.0) + 0.4 * n3(p * 71.0);
	vec3 c = mix(bone_dark_col, bone_col, 0.62 + 0.38 * smoothstep(0.2, 0.8, m));
	float st = smoothstep(0.55, 0.85, n3(p * 11.0 + vec3(4.0, 1.0, 2.0)));
	c = mix(c, mix(bone_dark_col, skin_dark_col, 0.35), st * 0.3);
	h = m * 0.6;
	return c;
}

// his skin: dark olive to sickly green, blotched; purple-grey bruises (more toward his hands and feet), darker rot in
// their middles. (Kept lean: this is inlined twice, and a bigger skin_at crashed Godot's shader compiler under SSAO.)
vec3 skin_at(vec3 p, float tone, out float h, out float rough) {
	float m1 = n3(p * 6.0);
	float m2 = n3(p * 17.0 + vec3(3.0));
	float m3 = n3(p * 48.0 + vec3(7.0));
	// olive (dark) to a sicklier, yellower green in broad blotches
	vec3 c = mix(skin_dark_col, skin_col, smoothstep(0.22, 0.78, 0.55 * m1 + 0.3 * m2 + 0.15 * m3));
	c = mix(c, skin_light_col * vec3(1.0, 1.0, 0.78), smoothstep(0.62, 0.9, 0.75 * m1 + 0.25 * m3) * 0.4);
	c = mix(c, skin_dark_col * 0.8, smoothstep(0.62, 0.9, m2 * 0.5 + m3 * 0.5) * 0.35);
	float ext = max(smoothstep(0.6, 1.0, abs(p.x)) * step(1.55, p.y), smoothstep(0.6, 0.12, p.y));
	float bn = n3(p * 3.6 + vec3(5.0, 1.0, 2.0));
	float br = smoothstep(0.5, 0.74, bn * 0.8 + 0.2 * m2 + 0.2 * ext);
	c = mix(c, bruise_col * (0.78 + 0.35 * m3), br * 0.82);
	c = mix(c, rot_col, smoothstep(0.5, 0.75, m2 * 0.6 + m1 * 0.4) * br * 0.6);
	c *= 0.82 + 0.3 * tone;
	h = 0.5 * m2 + 0.4 * m3 + 0.1 * m1;
	rough = 0.74 - 0.14 * br;
	return c;
}

// here and there on his skin, a hairline crack with hellfire glowing in it: 0..1
float skin_ember(vec3 p) {
	float patchy = smoothstep(0.77, 0.88, n3(p * 3.4 + vec3(11.0, 4.0, 1.0))) * (1.0 - smoothstep(0.86, 0.92, abs(p.x)));
	if (patchy <= 0.0) {
		return 0.0;
	}
	vec2 cr = cracks(p * 24.0);
	return (1.0 - smoothstep(0.025, 0.065, cr.x)) * patchy * step(0.45, cr.y);
}

void fragment() {
	vec3 c = vc.rgb;
	float rough = 0.7;
	float spec = 0.4;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	float h = 0.5;
	float bk = 0.0;
	float pulse = 0.72 + 0.28 * sin(TIME * 1.7 + rp.y * 3.0 + 4.0 * n3(rp * 3.0));
	if (part < 0.5) {
		// skin
		float em = skin_ember(rp);
		c = skin_at(rp, vc.a, h, rough);
		h -= 0.4 * em;
		c = mix(c, mix(ember_col, ember_hot_col, em * em * 0.5), em * 0.85);
		emit += lin(mix(ember_col, ember_hot_col, em * em * 0.5)) * em * 1.6 * pulse;
		bk = 0.0009;
		float thread = 0.0;
		float pucker = 0.0;
		// sewn-on patches of greyer skin, stitched round
		for (int i = 0; i < 3; i++) {
			vec3 dq = abs(rp - PATCH_C[i]) - PATCH_H[i];
			float ins = max(dq.x, max(dq.y, dq.z));
			if (ins < 0.012) {
				float pm = 1.0 - smoothstep(-0.001, 0.001, ins);
				c = mix(c, patch_col * (0.75 + 0.35 * n3(rp * 40.0)) * mix(vec3(1.0), skin_light_col / max(skin_col, vec3(0.01)), 0.15), pm * 0.85);
				float s = (dq.x > dq.y && dq.x > dq.z) ? rp.y + rp.z : ((dq.y > dq.z) ? rp.x + rp.z : rp.x + rp.y);
				thread = max(thread, stitches(ins + 0.0045, s));
				pucker = max(pucker, 1.0 - smoothstep(0.0, 0.01, abs(ins)));
			}
		}
		// his left arm sewn back on at the shoulder
		if (rp.x > 0.3 && abs(rp.y - ARM_Y) < 0.13) {
			float an = atan(rp.z + 0.01, rp.y - ARM_Y);
			float d = rp.x - 0.405 - 0.007 * sin(an * 2.0 + 0.5);
			thread = max(thread, stitches(d, an * 0.058));
			pucker = max(pucker, 1.0 - smoothstep(0.0, 0.014, abs(d)));
		}
		// a seam across his belly
		if (rp.z > 0.02 && rp.y > 1.15 && rp.y < 1.47) {
			vec2 ab = BELLY_B - BELLY_A;
			float L = length(ab);
			vec2 tn = ab / L;
			vec2 nr = vec2(-tn.y, tn.x);
			vec2 q = rp.xy - BELLY_A;
			float s = dot(q, tn);
			float d = dot(q, nr) - 0.014 * sin(3.14159 * clamp(s / L, 0.0, 1.0));
			float on = smoothstep(-0.01, 0.0, s) * smoothstep(L + 0.01, L, s);
			thread = max(thread, stitches(d, s) * on);
			pucker = max(pucker, (1.0 - smoothstep(0.0, 0.014, abs(d))) * on);
		}
		// round his right thigh
		if (rp.x < -0.03 && rp.y > 0.68 && rp.y < 0.9) {
			float an = atan(rp.x - LEG_RC.x, rp.z - LEG_RC.y);
			float d = rp.y - 0.79 - 0.012 * sin(an + 0.8);
			thread = max(thread, stitches(d, an * 0.07));
			pucker = max(pucker, 1.0 - smoothstep(0.0, 0.014, abs(d)));
		}
		// his neck (his head was sewn back on)
		vec3 nq = unhunch(rp);
		if (nq.y > 1.9 && nq.y < 2.01 && length(vec2(nq.x, nq.z - NECK_Z)) < 0.11) {
			float an = atan(nq.x, nq.z - NECK_Z);
			float d = nq.y - 1.957 - 0.005 * sin(an * 3.0);
			thread = max(thread, stitches(d, an * 0.082));
			pucker = max(pucker, 1.0 - smoothstep(0.0, 0.012, abs(d)));
		}
		c = mix(c, c * mix(vec3(1.0), bruise_col / max(skin_col, vec3(0.01)), 0.5) * 0.85, pucker * 0.6);
		// ember sores: small torn holes, crusted round, hellfire glowing in them
		for (int i = 0; i < 7; i++) {
			vec3 dv = rp - SORES[i].xyz;
			float dd = length(dv) / SORES[i].w;
			if (dd < 1.6) {
				dd *= 1.0 + 0.3 * (n3(rp * 140.0 + vec3(float(i) * 7.0)) - 0.5);
				float ins = 1.0 - smoothstep(0.62, 0.8, dd);
				float rim = exp(-pow((dd - 0.86) / 0.2, 2.0));
				c = mix(c, rot_col * 0.7, rim * 0.85);
				float fl = n3(rp * 180.0 + vec3(0.0, -TIME * 0.6, float(i)));
				vec3 fire = mix(ember_col, ember_hot_col, smoothstep(0.45, 0.85, fl));
				c = mix(c, cavity_col, ins);
				emit += lin(fire) * ins * (0.9 + 1.4 * fl) * pulse;
				h -= ins * 0.5;
			}
		}
		// his bare kneecap: the skin torn back round it
		{
			float dd = length(rp - KNEE) / 0.036;
			dd *= 1.0 + 0.28 * (n3(rp * 120.0) - 0.5);
			float rim = exp(-pow((dd - 0.92) / 0.16, 2.0));
			c = mix(c, rot_col * 0.75, rim * 0.85);
		}
		// the hole in his chest: a ragged edge, the skin peeling back round it, dark inside, embers deep down
		if (rp.z > 0.02 && rp.y > 1.36 && rp.y < 1.72) {
			float cr = cav_r(rp.xy) * (1.0 + 0.05 * (n3(rp * 160.0) - 0.5));
			float dep = smoothstep(1.0, 0.62, cr);
			float lip = smoothstep(1.1, 1.0, cr) * smoothstep(0.92, 0.99, cr);
			c = mix(c, skin_light_col * 0.85, lip * 0.45);
			float rim = exp(-pow((cr - 0.96) / 0.03, 2.0));
			c = mix(c, rot_col * 0.6, rim * 0.9);
			float inn = 1.0 - smoothstep(0.9, 0.97, cr);
			vec3 wall = mix(rot_col * 0.75, cavity_col, smoothstep(0.15, 0.7, dep));
			c = mix(c, wall, inn);
			float fl = n3(rp * 30.0 + vec3(0.0, -TIME * 0.3, TIME * 0.1));
			float low = 0.25 + 0.75 * smoothstep(CAV_C.y + 0.06, CAV_C.y - 0.09, rp.y);
			float glow = inn * smoothstep(0.5, 1.0, dep) * smoothstep(0.35, 0.8, fl) * low;
			emit += lin(mix(ember_col, ember_hot_col, fl * 0.5)) * glow * pulse * 1.1;
			h -= inn * 0.3;
		}
		c = mix(c, thread_col, thread);
		h -= thread * 0.4;
		// his neck where it shows between his jaw and skull: inside his mouth, so the dark of the maw
		float maw = smoothstep(MAW_LO - 0.004, MAW_LO + 0.006, rp.y) * smoothstep(0.0, 0.025, unhunch(rp).z - NECK_Z) * step(1.96, unhunch(rp).y);
		c = mix(c, mouth_col * 0.45, maw);
		rough = mix(rough, 1.0, maw);
		spec = mix(spec, 0.05, maw);
		emit += lin(ember_col) * (0.02 + 0.18 * mouth_open) * pulse * maw * smoothstep(MAW_LO + 0.03, MAW_LO + 0.002, rp.y);
	} else if (part < 1.5) {
		c = bone_at(rp, h);
		bk = 0.0008;
		rough = 0.55;
		// lit from below by the embers in his chest
		float cr = cav_r(rp.xy);
		emit += lin(ember_col) * 0.05 * (1.0 - smoothstep(0.7, 1.1, cr)) * step(1.36, rp.y) * step(rp.y, 1.72) * pulse;
	} else if (part < 2.5) {
		// cloth: coarse weave, stained, darker and frayed toward the hem; moth holes in the flaps
		float w = 0.5 + 0.5 * sin(rp.x * 1500.0 + 1.3 * sin(rp.y * 300.0)) * sin(rp.y * 1500.0 + rp.z * 900.0);
		float aa = clamp(fwidth(rp.y * 1500.0) * 0.3, 0.0, 1.0);
		w = mix(w, 0.5, aa);
		float st = n3(rp * 9.0 + vec3(1.0, 2.0, 3.0)) * 0.6 + n3(rp * 31.0) * 0.4;
		c = vc.rgb * (0.7 + 0.45 * st) * (0.9 + 0.16 * w);
		c = mix(c, rot_col * 0.6, smoothstep(0.62, 0.85, n3(rp * 6.0 + vec3(9.0))) * 0.4);
		if (UV2.y > 0.5) {
			c = mix(c, vc.rgb * 0.45, smoothstep(0.3, 0.46, UV.y) * 0.6);
			float hole = n3(vec3(UV * 40.0, 3.0)) * 0.8 + n3(vec3(UV * 120.0, 7.0)) * 0.2;
			if (hole > 0.79 && UV.y > 0.08) { discard; }
			c = mix(c, vc.rgb * 0.4, smoothstep(0.72, 0.79, hole));
		} else {
			c = mix(c, vc.rgb * 0.5, smoothstep(0.93, 0.7, rp.y) * 0.55);
		}
		h = w * 0.4 + st * 0.6;
		bk = 0.0012;
		rough = 0.9;
		spec = 0.2;
	} else if (part < 3.5) {
		// leather: scuffed, darker in the creases
		float m = n3(rp * 24.0) * 0.6 + n3(rp * 80.0) * 0.4;
		c = vc.rgb * (0.7 + 0.5 * m);
		float scuff = smoothstep(0.74, 0.86, n3(rp * 60.0 + vec3(5.0)));
		c = mix(c, vc.rgb * 1.6, scuff * 0.3);
		h = m;
		bk = 0.001;
		rough = 0.62;
		spec = 0.35;
	} else if (part < 4.5) {
		// iron: dark, worn bright on the edges, rusting
		float m = n3(rp * 40.0);
		float r = smoothstep(0.55, 0.8, n3(rp * 18.0 + vec3(2.0)) * 0.7 + n3(rp * 70.0) * 0.3);
		c = mix(iron_dark_col, iron_col, 0.35 + 0.5 * m);
		c = mix(c, rust_col * (0.7 + 0.4 * m), r * 0.75);
		metal = mix(0.75, 0.1, r);
		rough = mix(0.38, 0.85, r);
		spec = 0.5;
		h = r;
		bk = 0.0008;
	} else if (part < 5.5) {
		// claws: dark horn, glossy, paler to the point
		float t = UV.y;
		c = claw_col * (0.8 + 0.4 * n3(rp * 90.0));
		c = mix(c, bone_dark_col * 0.9, smoothstep(0.55, 1.0, t) * 0.6);
		rough = 0.28;
		spec = 0.6;
	} else if (part < 6.5) {
		// the eyes: embers, hot in the middle
		float f = smoothstep(0.55, 0.98, dot(NORMAL, VIEW));
		c = mix(eye_col, eye_hot_col, f * f);
		emit = lin(c) * (1.5 + 0.4 * pulse);
		c *= 0.4;
		rough = 0.2;
	} else if (part < 7.5) {
		// the head: a bone face on a rotting green head; the line between them ragged, crusted
		vec3 q = rp - HEAD_C;
		float yaw = abs(atan(q.x, q.z));
		float edge = 1.02 + 0.07 * sin(q.y * 70.0 + 1.3) + 0.06 * zig(q.y * 160.0) + 0.1 * (n3(rp * 35.0) - 0.5)
				+ 0.5 * smoothstep(0.02, -0.12, q.y);
		float bm = 1.0 - smoothstep(edge - 0.015, edge + 0.015, yaw);
		float hs;
		float rs;
		vec3 sk = skin_at(rp, 0.5, hs, rs);
		float hb;
		vec3 bn = bone_at(rp, hb);
		float shade = vc.r;
		bn *= mix(0.12, 1.0, smoothstep(0.08, 0.95, shade));
		c = mix(sk, bn, bm);
		float rim = exp(-pow((yaw - edge - 0.03) / 0.03, 2.0));
		c = mix(c, rot_col * 0.7, rim * 0.8);
		h = mix(hs, hb, bm);
		bk = 0.0012;
		rough = mix(rs, 0.5, bm);
		// below the upper teeth (only ever seen inside his open mouth): the dark of the maw
		float maw = smoothstep(MOUTH_Y - 0.002, MOUTH_Y - 0.008, rp.y) * smoothstep(-0.02, 0.03, q.z);
		c = mix(c, mouth_col, maw);
		emit += lin(ember_col) * (0.02 + 0.18 * mouth_open) * pulse * maw * smoothstep(MAW_LO + 0.03, MAW_LO + 0.002, rp.y);
		// the eyes' glow in their sockets
		float de = min(length((rp - EYE_L).xy), length((rp - EYE_R).xy));
		emit += lin(eye_col) * 0.55 * (1.0 - smoothstep(0.012, 0.05, de)) * step(0.0, q.z) * (1.0 - shade) * pulse;
	} else if (part < 8.5) {
		// teeth: yellowed toward their roots
		float t = UV.y;
		c = mix(bone_dark_col, tooth_col, smoothstep(0.0, 0.6, t)) * (0.85 + 0.2 * n3(rp * 120.0));
		rough = 0.4;
		spec = 0.5;
	} else if (part < 9.5) {
		// horns: ringed as they grew, embers glowing in the cracks between the rings, pale toward the tips
		bool snapped = vc.a < 0.25;
		float t = UV.y * (snapped ? 0.74 : 1.0);
		float s = abs(sin(t * 46.0));
		float groove = 1.0 - smoothstep(0.0, 0.22, s);
		float m = n3(rp * 40.0) * 0.6 + n3(rp * 120.0) * 0.4;
		c = mix(horn_dark_col, horn_col, 0.4 + 0.6 * smoothstep(0.2, 0.8, s * 0.6 + m * 0.4));
		c = mix(c, bone_col * 0.85, smoothstep(0.62, 1.0, t) * 0.8);
		vec2 k = cracks(rp * 30.0);
		float fw = max(fwidth(k.x), 1e-4);
		float cr = (1.0 - smoothstep(0.03 - fw, 0.03 + fw, k.x)) * step(0.55, k.y) * smoothstep(0.75, 0.25, t);
		float fire = max(groove * (0.45 + 0.55 * n3(rp * 25.0 + vec3(0.0, -TIME * 0.4, 0.0))) * smoothstep(0.9, 0.3, t), cr);
		if (snapped) {
			fire = max(fire, smoothstep(0.96, 1.0, UV.y));
		}
		c = mix(c, ember_col * 0.4, fire * 0.7);
		emit += lin(mix(ember_col, ember_hot_col, 0.3)) * fire * 1.6 * pulse;
		h = m - groove * 0.6;
		bk = 0.001;
		rough = 0.5;
		spec = 0.5;
	} else if (part < 10.5) {
		// green drool: glossy goo, faintly glowing
		c = goo_col * (0.85 + 0.25 * n3(rp * 200.0));
		emit = lin(goo_col) * 0.18;
		rough = 0.08;
		spec = 0.8;
	} else if (part < 11.5) {
		// the worm: pink, ringed
		float r = 0.5 + 0.5 * cos(UV.y * 140.0);
		c = worm_col * (0.8 + 0.25 * r);
		rough = 0.35;
		spec = 0.55;
	} else {
		// the inside of his mouth, his tongue: dark, lit from his throat as the jaw drops
		c = vc.a > 0.7 ? tongue_col * (0.85 + 0.2 * n3(rp * 150.0)) : mouth_col;
		emit = lin(ember_col) * (0.04 + 0.5 * mouth_open) * pulse * (vc.a > 0.7 ? 0.25 : 1.0);
		rough = 0.5;
	}
	if (bk > 0.0) {
		NORMAL = bump_n(NORMAL, VERTEX, h, bk * 6.0);
	}
	ALBEDO = lin(c);
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = emit;
	RIM = 0.08;
	RIM_TINT = 0.6;
}
"""

# The wings' membrane (demon_wings.gd's mesh: UV.x along the fingers 0 .. 1 the trailing edge, UV.y panel + across,
# COLOR.r 1 mid-panel): maroon leather rotted through with holes and torn at the trailing edge, embers smouldering
# round every tear, dark veins, mottled green rot near the bones.
const WING_SKIN := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;
uniform vec3 memb_col; uniform vec3 memb_dark_col; uniform vec3 rot_col; uniform vec3 skin_dark_col;
uniform vec3 ember_col; uniform vec3 ember_hot_col; uniform vec3 bruise_col;
varying vec2 pv;
varying float thin;
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
"""

const WING_SKIN_FRAG := """
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	// the torn trailing edge and the holes rotted through (none against the bones)
	float tn = n3(vec3(across * 6.0 + panel * 3.0, panel * 1.7, 0.5));
	float cut = 0.84 + 0.12 * tn + 0.04 * n3(vec3(across * 25.0, panel * 5.0, 1.0));
	float hn = n3(vec3(pv.x * 5.5, across * 4.2 + panel * 3.7, panel * 1.3 + 7.0)) * 0.8 + n3(vec3(pv.x * 17.0, across * 13.0, panel)) * 0.2;
	float hm = smoothstep(0.12, 0.38, thin) * smoothstep(0.22, 0.4, pv.x);
	float hv = hn * hm;
	if (pv.x > cut || hv > 0.6) {
		discard;
	}
	float near = max(smoothstep(cut - 0.045, cut, pv.x), smoothstep(0.53, 0.6, hv));
	// veins out along the fingers
	float n = floor(2.0 + pv.x * 4.0);
	float w = across * n + (n3(vec3(pv.x * 6.0, panel * 3.1 + across * 2.0, 0.3)) - 0.5) * 0.9;
	float vein = 1.0 - smoothstep(0.0, 0.07 + 0.05 * (1.0 - pv.x), abs(fract(w) - 0.5) * 2.0);
	vein *= smoothstep(0.02, 0.15, pv.x) * smoothstep(0.0, 0.12, thin);
	float mott = n3(vec3(pv.x * 16.0, across * 12.0 + panel * 7.0, 2.0));
	vec3 c = memb_col * (0.72 + 0.4 * mott);
	c = mix(c, bruise_col * 0.8, smoothstep(0.55, 0.8, n3(vec3(pv.x * 5.0, across * 3.0 + panel * 2.0, 4.0))) * 0.45);
	c = mix(c, mix(skin_dark_col, rot_col, 0.4), (1.0 - smoothstep(0.0, 0.3, thin)) * 0.65);
	c = mix(c, memb_dark_col, vein * 0.6);
	c = mix(c, memb_dark_col * 0.6, near * 0.8);
	float pulse = 0.65 + 0.35 * sin(TIME * 1.5 - pv.x * 6.0 + panel * 1.3);
	float fl = n3(vec3(pv.x * 40.0, across * 30.0 + panel * 9.0, TIME * 0.4));
	ALBEDO = lin(c);
	ROUGHNESS = 0.75;
	SPECULAR = 0.35;
	EMISSION = lin(mix(ember_col, ember_hot_col, fl * 0.7)) * near * near * (1.2 + 1.2 * fl) * pulse;
	BACKLIGHT = lin(memb_col) * thin * (1.0 - vein * 0.8) * 0.8;
}
"""

const WING_BONE := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 bone_col; uniform vec3 bone_dark_col; uniform vec3 skin_dark_col; uniform vec3 claw_col;
varying vec3 lp;
varying vec4 vco;
void vertex() {
	lp = VERTEX;
	vco = COLOR;
}
"""

# The wings' bones: ivory, stained greenish toward the root; the claws (the mesh's pale ones) dark horn.
const WING_BONE_FRAG := """
void fragment() {
	vec3 c;
	float rough;
	if (vco.r > 0.4) {
		c = claw_col * (0.85 + 0.3 * n3(lp * 60.0));
		rough = 0.25;
	} else {
		float m = 0.55 * n3(lp * 22.0) + 0.45 * n3(lp * 70.0);
		c = mix(bone_dark_col, bone_col, 0.45 + 0.55 * smoothstep(0.2, 0.75, m));
		c = mix(c, mix(skin_dark_col, bone_dark_col, 0.5), smoothstep(0.55, 0.8, n3(lp * 9.0 + vec3(3.0))) * 0.5);
		c *= 0.75 + 1.5 * (vco.r - 0.13);
		rough = 0.6;
	}
	ALBEDO = lin(c);
	ROUGHNESS = rough;
	SPECULAR = 0.4;
}
"""
