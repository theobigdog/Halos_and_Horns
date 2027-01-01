# The Mummy Demon (demon; Dec 9: Ted wants the teams equal, "I do want 3 more demons"). His picture,
# tools/previews/concepts/dec9/mummy.png, is the brief for the look and mood, in our tall, stylized style: a big, brawny
# mummy, goofy-spooky, never gory.
#   - a build of his own (mixable since Dec 17: Characters.TALL_FIGURE "man", so his head, upper and lower go with any man's; tried on the plain men's body), shaped on the tall
#     men's figure (tall_figure_m.gd, M: its torso, arms, legs and joins, so every joint bends as theirs do) and made
#     brawny by bulk(): broad shoulders, a deep chest, heavy forearms, a thick waist, strong legs;
#   - all of him wound in linen (mummy_demon_head.gd's bands(): real bands, each lapping over the one below it, every
#     band tipped its own way, the shader doing the weave, the frayed edges, the shadow under each edge, tea stains and
#     grime low down);
#   - gold over the linen: a broad collar of turquoise, lapis and gold with drops along its edge and a jewel at its
#     front, great domed pauldrons engraved with rows of invented glyphs, bracers with a turquoise band and a glowing
#     amber gem, a belt striped in turquoise and lapis with a grinning gold skull for a buckle (its eyes glow), a gold
#     apron with a carnelian panel over a torn linen kilt, knee cops and greaves, a cuff at each ankle;
#   - clawed hands and feet: bandaged fingers and toes ending in long black claws;
#   - loose ends of bandage hanging off him (a forearm, an elbow, the belt, a thigh) that hang with gravity and swing
#     as he moves: helper bones of his own (Sway);
#   - wings: demon_wings.gd's skeleton of a wing (the rig folds and flaps it), our own materials: a wine-dark membrane,
#     moth-eaten with holes and a ragged trailing edge, its bones bandaged near the root;
#   - his head, neck, horns (crown "horns_mummy") and the one shader: mummy_demon_head.gd.
# The picture's curved sword is left out (held props fight the throw and attack animations), and so is the flame in his
# hand. Model space at rest (tall_kit.gd), skinned by the Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const MH = preload("res://scripts/tall/mummy_demon_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const WingFold = preload("res://scripts/wing_fold.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")
const DT = preload("res://scripts/tall/demon_tail.gd")

const MOUTH_ROLES := ["demon"]
const NAME := "MummyDemon"
const LABEL := "Mummy Demon"
const ROLE := "demon"
const CROWN := "horns_mummy"
const CROWN_LABEL := "Mummified Horns"
const PALETTE := MH.PALETTE

const P_WRAP := MH.P_WRAP
const P_GOLD := MH.P_GOLD
const P_ENAMEL := MH.P_ENAMEL
const P_GEM := MH.P_GEM
const P_CLOTH := MH.P_CLOTH

const WING_ROOT := Vector3(0.115, 1.73, -0.16)
const WING_SCALE := 0.86

# bandage on the body: how far off the figure each limb's starts (the arms' over the torso's at the shoulder), how
# thick a band is
const D_TORSO := 0.003
const D_ARM := 0.0065
const D_LEG := 0.004
const T_BAND := 0.0085
const BELT_Y := 1.165

static var _cache := {}
static var _zct := PackedFloat32Array()


# ---------------- the pieces Characters asks for ----------------

# Sara, Dec 13: "All demons should have tails." A bandaged tail: lapped turns of the same old linen, greying toward its end, a loose end of bandage
# hanging off the tip.
const DEMON_TAIL := {
	"pts": [Vector3(0, 1.2, -0.14), Vector3(0, 1.18, -0.26), Vector3(0.02, 1.09, -0.38), Vector3(0.05, 0.95, -0.48), Vector3(0.1, 0.82, -0.55), Vector3(0.17, 0.75, -0.59), Vector3(0.24, 0.76, -0.6), Vector3(0.29, 0.82, -0.58)],
	"r": [[0.0, 0.036], [1.0, 0.016]],
	"sides": 10,
	"n": 36,
	"part": DT.P_LINEN,
	"col": "#d2c6a6",
	"col2": "#b39d72",
	"grad": [0.3, 1.0],
	"wrap": [9, 0.4],
	"tip": ["end", 0.12, "#c4b48c", DT.P_LINEN],
}


static func add(sk: Skeleton3D, slot: String, role: String, _skin_hex: String) -> void:
	var tail := DT.Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var have := Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var m := MH.material()
	match slot:
		"head":
			var hm := m
			var mouth := role in MOUTH_ROLES
			if mouth:
				# (his own copy: the throat's glow brightens with his jaw alone)
				hm = MH.own(m)
				MouthRig.mouth_material(sk, hm)
			MH.add(sk, hm, mouth)
		"upper":
			K.put(sk, "Mummy_Upper", _upper_mesh(), m)
			K.put(sk, "Mummy_UpperEnds", Sway.remapped(_ends_mesh(true), sk, have), m)
		"lower":
			DT.put(sk, "Mummy_Tail", DEMON_TAIL, tail)
			K.put(sk, "Mummy_Lower", _lower_mesh(), m)
			K.put(sk, "Mummy_Kilt", _kilt_mesh(), m)
			K.put(sk, "Mummy_LowerEnds", Sway.remapped(_ends_mesh(false), sk, have), m)
	if have and sk.get_node_or_null("MummyDemonSway") == null:
		var s := Sway.new()
		s.name = "MummyDemonSway"
		sk.add_child(s)


static func hull() -> PackedVector3Array:
	return MH.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return MH.crown(hull_pts, MH.material())


# Demon wings in his own materials: demon_wings.gd's mesh (tagged for wing_motion), drawn a little tauter, with real
# bandage wound round its bones in three places (surface 2, his linen) and three loose strips hanging off them, swinging
# on bones of their own (Tatters).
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
		mi.mesh = _taut(side)
		mi.scale = Vector3.ONE * WING_SCALE
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		mi.set_surface_override_material(2, MH.material())
		wing.add_child(mi)
		wing.add_child(Tatters.make(side))
	return n


# demon_wings.gd's wing with its membrane pulled most of the way onto the straight line between its ribs (a shallow
# belly, a shallow scalloped edge), as the Earth Elemental's are. The bones and the joints' tags are as they come.
static func _taut(side: float) -> ArrayMesh:
	var key := "taut_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var src: ArrayMesh = DemonWings.mesh(side)
	var a := src.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var panels := 0.0
	var ends := {}
	for i in v.size():
		var pv := floorf(uv[i].y)
		panels = maxf(panels, pv)
		var fv := uv[i].y - pv
		var k := "%d_%d" % [int(pv), roundi(uv[i].x * 9.0)]
		if fv < 0.001:
			ends[k + "a"] = v[i]
		elif fv > 0.998:
			ends[k + "b"] = v[i]
	for i in v.size():
		var pv := floorf(uv[i].y)
		var fv := uv[i].y - pv
		var k := "%d_%d" % [int(pv), roundi(uv[i].x * 9.0)]
		if ends.has(k + "a") and ends.has(k + "b"):
			var straight: Vector3 = (ends[k + "a"] as Vector3).lerp(ends[k + "b"], fv)
			var keep := 0.3 if pv >= panels else 0.42
			v[i] = straight + (v[i] - straight) * keep
	var acc := {}
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var tri := idx.size() if idx.size() > 0 else v.size()
	for t in range(0, tri, 3):
		var i0 := idx[t] if idx.size() > 0 else t
		var i1 := idx[t + 1] if idx.size() > 0 else t + 1
		var i2 := idx[t + 2] if idx.size() > 0 else t + 2
		var fn := (v[i1] - v[i0]).cross(v[i2] - v[i0])
		if fn.dot(nr[i0] + nr[i1] + nr[i2]) < 0.0:
			fn = -fn
		for ii in [i0, i1, i2]:
			var pk := v[ii].snapped(Vector3.ONE * 1e-5)
			acc[pk] = (acc.get(pk, Vector3.ZERO) as Vector3) + fn
	for i in v.size():
		var s: Vector3 = acc.get(v[i].snapped(Vector3.ONE * 1e-5), nr[i])
		var nn := s.normalized()
		nr[i] = nn if nn.dot(nr[i]) >= 0.0 else -nn
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nr
	a[Mesh.ARRAY_TANGENT] = null
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	for s in range(1, src.get_surface_count()):
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(s))
	# the bandage wound round its bones (his linen: a third surface)
	var wr := _wing_wraps(side).surface_get_arrays(0)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, wr, [], {}, _CUSTOM_FMT)
	for m in src.get_meta_list():
		out.set_meta(m, src.get_meta(m))
	_cache[key] = out
	return out


# ---------------- the wings' wraps and tatters (Dec 10, Ted: "Does the Mummy Demon need wrapping, or loose wrapping
# hanging from any part of his wings?" Yes.) ----------------
# Wing space as demon_wings.gd's (x out times the side, y up, z toward his front, the root at the origin), before
# WING_SCALE. The wraps are his own bands (MH.bands, in his linen material), round the bones demon_wings.gd draws: wing_motion
# skins them onto the wing's joints with the rest. The strips hang from the wraps.

const _CUSTOM_FMT := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)

# [the bone (0 the arm, 1 the forearm, 2.. a finger), the stretch wound (fractions along it), seed, how tipped its bands are]
const WING_WRAPS := [[0, 0.56, 0.86, 0.13, 0.7], [1, 0.6, 0.83, 0.41, 0.9], [3, 0.08, 0.24, 0.67, 0.8]]
# [the wrap it hangs from, where along its bone (fraction), length, width, seed, the wing joint it rides]
const WING_STRIPS := [[0, 0.8, 0.2, 0.032, 0.29, "arm"], [1, 0.74, 0.27, 0.034, 0.58, "fore"], [2, 0.2, 0.16, 0.028, 0.84, "hand"]]


# A wing bone as demon_wings.gd draws it: [points along it, radius at each of them].
static func _wing_bone(which: int) -> Array:
	var E: Vector3 = DemonWings.E
	var W: Vector3 = DemonWings.W
	var pts: Array
	var r0: float
	var r1: float
	var kn: float
	if which == 0:
		pts = DemonWings._curve([E * 0.4, E * 0.75, E], 6)
		r0 = 0.06
		r1 = 0.042
		kn = 0.0
	elif which == 1:
		pts = DemonWings._curve([E, E.lerp(W, 0.5) + Vector3(0, 0.02, 0.01), W], 8)
		r0 = 0.048
		r1 = 0.036
		kn = 0.012
	else:
		var fg: Array = DemonWings.FINGERS[which - 2]
		pts = DemonWings._curve([W, W + (fg[0] as Vector3), W + (fg[1] as Vector3)], 10)
		r0 = 0.03
		r1 = 0.009
		kn = 0.008
	var rs := []
	for i in pts.size():
		var t := float(i) / maxf(pts.size() - 1, 1)
		rs.append(lerpf(r0, r1, t) + kn * exp(-pow((t - 0.5) * 6.0, 2.0)))
	return [pts, rs]


# A point along a wing bone, u (0..1) of the way along its length: [centre, radius, across (e1, e2: round it), along]
static func _on_bone(bone: Array, u: float) -> Array:
	var pts: Array = bone[0]
	var rs: Array = bone[1]
	var cum := [0.0]
	for i in range(1, pts.size()):
		cum.append(float(cum[-1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
	var s := clampf(u, 0.0, 1.0) * float(cum[-1])
	var i := 0
	while i < pts.size() - 2 and float(cum[i + 1]) < s:
		i += 1
	var f := clampf((s - float(cum[i])) / maxf(float(cum[i + 1]) - float(cum[i]), 1e-6), 0.0, 1.0)
	var c := (pts[i] as Vector3).lerp(pts[i + 1], f)
	var r := lerpf(rs[i], rs[i + 1], f)
	var t := ((pts[i + 1] as Vector3) - (pts[i] as Vector3)).normalized()
	var e1 := t.cross(Vector3.BACK).normalized()
	var e2 := e1.cross(t).normalized()
	return [c, r, e1, e2, t]


# The wraps, in wing space (mirrored for the side, before WING_SCALE); his linen material's channels, CUSTOM0 his model
# space at rest (for the shader's weave and grime).
static func _wing_wraps(side: float) -> ArrayMesh:
	var key := "wraps_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var m := Vector3(side, 1, 1)
	var b := K.Bag.new()
	b.use(["chest"])
	for wrp: Array in WING_WRAPS:
		var bone := _wing_bone(int(wrp[0]))
		var length := 0.0
		for i in range((bone[0] as Array).size() - 1):
			length += ((bone[0] as Array)[i + 1] as Vector3).distance_to((bone[0] as Array)[i])
		var surf := func(t: float, a: float, h: float) -> Vector3:
			var on := _on_bone(bone, t / length)
			var r: float = float(on[1]) + 0.0035 + 0.0055 * h
			return ((on[0] as Vector3) + ((on[2] as Vector3) * cos(a) + (on[3] as Vector3) * sin(a)) * r) * m
		var inside := func(t: float, _a: float) -> Vector3: return (_on_bone(bone, t / length)[0] as Vector3) * m
		MH.bands(b, surf, inside, float(wrp[1]) * length, float(wrp[2]) * length, 0.024, MH.even(8), float(wrp[3]), float(wrp[4]),
				Callable(), 0.6, MH.BAND4)
	var out := _model_rest(MH.finish(b.commit_rigid()), side, 1.0)
	_cache[key] = out
	return out


# A mesh with CUSTOM0's rest position moved from the wing's space (times `scale`) to his model space at rest.
static func _model_rest(mesh: ArrayMesh, side: float, scale: float) -> ArrayMesh:
	var arr := mesh.surface_get_arrays(0)
	var c0: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var root := Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
	for i in v.size():
		var p := root + v[i] * (WING_SCALE / scale)
		c0[i * 4] = p.x
		c0[i * 4 + 1] = p.y
		c0[i * 4 + 2] = p.z
	arr[Mesh.ARRAY_CUSTOM0] = c0
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, _CUSTOM_FMT)
	return out


# The loose strips hanging off the wings' wraps, on a little skeleton of their own under the wing node (beside the
# "Wing" mesh, in the same space: WING_SCALE baked in). Each strip is two bones (root and middle), so it bends as it
# swings. Every frame (after the rig has moved the wing) its root rides the wing joint it hangs from, once wing_motion
# has made its "WingBones" (before that, standing still in a picture, the wing's rest), and each bone turns to hang DOWN
# on a damped spring, as his other loose ends do (Sway): they trail as he moves and the wings beat, sway standing about.
class Tatters extends Skeleton3D:
	const K = preload("res://scripts/tall/tall_kit.gd")
	const MD = preload("res://scripts/tall/mummy_demon.gd")
	const MH = preload("res://scripts/tall/mummy_demon_head.gd")
	# (the rig's bones the mesh is written with, two a strip, swapped for this skeleton's own after commit)
	const STAND_IN := ["hips", "spine", "chest", "head", "upperarm.l", "upperarm.r"]

	var side := 1.0
	var _strips := []          # per strip: [joint name, pivot a, pivot b, rest dir a, rest dir b]
	var _wb: Skeleton3D = null
	var _ji := []
	var _shut := []            # per strip: where the shut wing (wing_fold.gd) has its root
	var _dir := []
	var _om := []
	var _last := {}
	var _t := 0.0
	var _ph := 0.0
	var _known := false

	static func make(s: float) -> Tatters:
		var sk := Tatters.new()
		sk.name = "Tatters"
		sk.side = s
		sk.process_priority = 50
		var made: Array = _mesh(s)
		var info: Array = made[1]
		for i in info.size():
			var e: Array = info[i]
			var a := sk.add_bone("tat%da" % i)
			sk.set_bone_rest(a, Transform3D(Basis(), e[1]))
			var b2 := sk.add_bone("tat%db" % i)
			sk.set_bone_parent(b2, a)
			sk.set_bone_rest(b2, Transform3D(Basis(), (e[2] as Vector3) - (e[1] as Vector3)))
			sk._strips.append(e)
		sk.reset_bone_poses()
		var skin := Skin.new()
		for bi in sk.get_bone_count():
			skin.add_bind(bi, Transform3D(Basis(), -sk.get_bone_global_rest(bi).origin))
		var mi := MeshInstance3D.new()
		mi.name = "Strips"
		mi.mesh = made[0]
		mi.material_override = MH.material()
		mi.skin = skin
		sk.add_child(mi)
		mi.skeleton = NodePath("..")
		return sk

	# The strips' mesh (wing-node space, mirrored, WING_SCALE baked in) and each strip's [joint, pivot a, pivot b,
	# rest dir a, rest dir b]. Cached per side.
	static func _mesh(s: float) -> Array:
		var key := "tatters_%d" % int(s)
		if MD._cache.has(key):
			return MD._cache[key]
		var m := Vector3(s, 1, 1) * MD.WING_SCALE
		var b := K.Bag.new()
		var info := []
		for i in MD.WING_STRIPS.size():
			var st: Array = MD.WING_STRIPS[i]
			var wrp: Array = MD.WING_WRAPS[int(st[0])]
			var on: Array = MD._on_bone(MD._wing_bone(int(wrp[0])), float(st[1]))
			# (from the wrap's front underside, so it hangs clear in front of the membrane, which billows back)
			var out := (-(on[3] as Vector3) * 0.55 + Vector3.BACK * 0.85).normalized()
			if out.y > 0.0:
				out.y = -out.y
			var root: Vector3 = (on[0] as Vector3) + out * (float(on[1]) + 0.008)
			var length: float = st[2]
			var p0 := root * m
			var dir := Vector3.DOWN
			var p1 := p0 + dir * length * MD.WING_SCALE * 0.5
			info.append([st[5], p0, p1, dir, dir])
			var sa: String = STAND_IN[i * 2]
			var sb: String = STAND_IN[i * 2 + 1]
			var len_m: float = length * MD.WING_SCALE
			b.use(func(p: Vector3) -> Dictionary:
				var t := clampf((p0.y - p.y) / len_m, 0.0, 1.0)
				var k := smoothstep(0.38, 0.62, t)
				return {sa: 1.0 - k, sb: k})
			var pts := []
			for k in 6:
				var t := float(k) / 5.0
				pts.append(p0 + dir * len_m * t + Vector3(0.006 * sin(t * 4.0 + float(st[4]) * 7.0) * t, 0.0, 0.0))
			MH.strip(b, pts, Vector3(0.25 * s, 0.0, 1.0).normalized(), float(st[3]) * MD.WING_SCALE, float(st[4]), 8, 1.4)
			# a knot where it leaves the wrap
			b.group()
			b.paint(Color(float(st[4]), 0.0, 1.0, 0.45), MH.P_WRAP)
			b.blob(p0 + Vector3(0, -0.003, 0), 4, 8, func(d: Vector3) -> Vector3: return d * Vector3(0.011, 0.01, 0.011) * (1.0 + 0.15 * sin(d.x * 9.0 + d.y * 5.0)))
		var mesh: ArrayMesh = MD._model_rest(MH.finish(b.commit()), s, MD.WING_SCALE)
		# the stand-in bones -> this skeleton's (bone a of strip i is 2i, its b 2i + 1)
		var arr := mesh.surface_get_arrays(0)
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var swap := {}
		for i in STAND_IN.size():
			swap[K.bone_index(STAND_IN[i])] = i
		for i in bones.size():
			bones[i] = swap.get(bones[i], 0)
		arr[Mesh.ARRAY_BONES] = bones
		var outm := ArrayMesh.new()
		outm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, MD._CUSTOM_FMT)
		MD._cache[key] = [outm, info]
		return MD._cache[key]

	func _process(delta: float) -> void:
		if _strips.is_empty() or not is_inside_tree():
			return
		if _wb == null or not is_instance_valid(_wb):
			_wb = get_parent().get_node_or_null("WingBones") as Skeleton3D
			_ji.clear()
			if _wb != null:
				for e: Array in _strips:
					_ji.append(_wb.find_bone(e[0]))
					_shut.append(MD.WingFold.carried(_wb, side, e[1]))
		if _dir.is_empty():
			for i in _strips.size() * 2:
				_dir.append(Vector3.ZERO)
				_om.append(Vector3.ZERO)
			_ph = float(get_instance_id() % 1000) * 0.37
		var dt := clampf(delta, 0.0, 1.0 / 20.0)
		_t += dt
		var gx := global_transform
		var gb := gx.basis.orthonormalized()
		var down := (gb.inverse() * Vector3.DOWN).normalized()
		for si in _strips.size():
			var e: Array = _strips[si]
			# where the joint it hangs from has carried its root (this skeleton and WingBones share the wing node's space)
			var follow := Transform3D.IDENTITY
			if _wb != null and si < _ji.size() and int(_ji[si]) >= 0:
				var j: int = _ji[si]
				follow = _wb.transform * _wb.get_bone_global_pose(j) * _wb.get_bone_global_rest(j).affine_inverse()
			var base := follow
			var k := float(_wb.get_meta("shut", 0.0)) if _wb != null else 0.0
			if k > 0.0 and si < _shut.size():
				base.origin += ((_shut[si] as Vector3) - follow * (e[1] as Vector3)) * k
			var pose_a := Transform3D.IDENTITY
			for h in 2:
				var i := si * 2 + h
				var piv: Vector3 = e[1 + h]
				var rd: Vector3 = e[3 + h]
				var pw := base * piv
				var cur := (base.basis * rd).normalized()
				var wpos := gx * pw
				var vel := Vector3.ZERO
				if _known and _last.has(i) and dt > 0.0:
					vel = (wpos - (_last[i] as Vector3)) / dt
					if not vel.is_finite() or vel.length() > 40.0:
						vel = Vector3.ZERO
				_last[i] = wpos
				var vl := gb.inverse() * vel
				var sway := Vector3(sin(_t * 1.4 + _ph + i * 0.9), 0.0, cos(_t * 1.0 + _ph * 1.3 + i * 0.6)) * 0.07
				var want := (down - vl * 0.1 + sway).normalized()
				if not _known or (_dir[i] as Vector3) == Vector3.ZERO:
					_dir[i] = want
				var d: Vector3 = _dir[i]
				var om: Vector3 = _om[i]
				om += ((22.0 if h == 0 else 26.0) * (want - d) - (3.4 if h == 0 else 3.0) * om) * dt
				d = (d + om * dt).normalized()
				_dir[i] = d
				_om[i] = om
				var q := MD.Sway._arc(cur, d)
				var swing := Transform3D(Basis(q), pw - Basis(q) * pw) * base
				var g := swing * get_bone_global_rest(i)
				var local := g if h == 0 else pose_a.affine_inverse() * g
				set_bone_pose_position(i, local.origin)
				set_bone_pose_rotation(i, local.basis.get_rotation_quaternion())
				if h == 0:
					pose_a = g
				base = swing
		_known = true


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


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


# A rule that gives every vertex the skin's weights at one point (rigid on what it sits on, never sheared by a joint).
static func _fixed(p: Vector3) -> Callable:
	var w := M.body_weights(p)
	return func(_q: Vector3) -> Dictionary: return w


# The bag's mesh with its first `count` points (all if -1) moved through bulk (his build), skinned as they were where
# the figure put them; normals from the moved shape.
static func _bulked(b, count := -1) -> ArrayMesh:
	var n: int = b.v.size() if count < 0 else count
	var m0: ArrayMesh = b.commit()
	for i in n:
		b.v[i] = bulk(b.v[i])
	var a0 := m0.surface_get_arrays(0)
	var a1 := (b.commit() as ArrayMesh).surface_get_arrays(0)
	a1[Mesh.ARRAY_BONES] = a0[Mesh.ARRAY_BONES]
	a1[Mesh.ARRAY_WEIGHTS] = a0[Mesh.ARRAY_WEIGHTS]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a1, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return MH.finish(out)


# ---------------- his build: the men's figure made brawny ----------------
# (everything on the body is built on M's surfaces, then every point is moved through bulk(); the weights stay those of
# the figure's own points, so he bends exactly as it does)
const ARM_F := [[0.17, 1.0], [0.26, 1.14], [0.34, 1.2], [0.42, 1.16], [0.52, 1.13], [0.6, 1.06], [0.66, 1.1],
		[0.74, 1.24], [0.84, 1.18], [0.93, 1.06], [0.97, 1.0], [1.2, 1.0]]
# down the leg (y): [y, out, in, front, back]
const LEG_F := [[0.0, 1.0, 1.0, 1.0, 1.0], [0.18, 1.0, 1.0, 1.0, 1.0], [0.26, 1.02, 0.98, 1.0, 1.04],
		[0.4, 1.1, 1.0, 1.0, 1.22], [0.5, 1.1, 1.0, 1.0, 1.18], [0.62, 1.06, 1.0, 1.06, 1.04], [0.75, 1.18, 1.04, 1.14, 1.14],
		[0.9, 1.22, 1.05, 1.17, 1.18], [1.05, 1.14, 1.03, 1.1, 1.14], [1.2, 1.05, 1.0, 1.04, 1.04]]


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


static func _torso_f(p: Vector3) -> Vector3:
	var y := p.y
	var zc := _zc(y)
	var dz := p.z - zc
	var top := smoothstep(1.85, 1.92, y)
	# a barrel chest and broad back, a thick waist (a mummy's, not a dancer's), solid hips
	var sx := 1.04 + 0.14 * g(y - 1.72, 0.14) + 0.04 * g(y - 1.12, 0.1) + 0.02 * g(y - 1.4, 0.1)
	var sz := (1.05 + 0.16 * g(y - 1.66, 0.12) + 0.06 * g(y - 1.3, 0.12)) if dz > 0.0 else (1.04 + 0.14 * g(y - 1.72, 0.12) + 0.03 * g(y - 1.08, 0.08))
	sx = lerpf(sx, 1.0, top)
	sz = lerpf(sz, 1.0, top)
	var q := Vector3(p.x * sx, y, zc + dz * sz)
	# the trapezius heaped up from the neck out to the shoulders (a hunched, heavy look)
	q.y += 0.02 * smoothstep(1.76, 1.88, y) * g(absf(p.x) - 0.15, 0.07) * (1.0 - top * 0.6)
	return q


static func _arm_f(p: Vector3, side: float) -> Vector3:
	var ax := absf(p.x)
	var c := M.arm_center(side, clampf(ax, M.ARM_X0, 1.12))
	var d := p - c
	d.x = 0.0
	var f := _tab(ARM_F, ax, 1)
	if d.y < 0.0:
		f = lerpf(1.0 + (f - 1.0) * 0.4, f, smoothstep(0.3, 0.48, ax))
	var q := c + d * f
	q.x = p.x
	return q


static func _leg_f(p: Vector3) -> Vector3:
	var side := 1.0 if p.x >= 0.0 else -1.0
	var c := M.leg_center(side, clampf(p.y, M.LEG_BOT, M.LEG_TOP))
	var d := p - c
	var fx := _tab(LEG_F, p.y, 1) if d.x * side > 0.0 else lerpf(1.0, _tab(LEG_F, p.y, 2), smoothstep(0.0, 0.06, absf(p.x)))
	var fz := _tab(LEG_F, p.y, 3 if d.z > 0.0 else 4)
	return Vector3(c.x + d.x * fx, p.y, c.z + d.z * fz)


# A point of the figure (rest, model space) moved to where it is on him.
static func bulk(p: Vector3) -> Vector3:
	var ax := absf(p.x)
	var q := _torso_f(p)
	if p.y > 1.45:
		var wa := smoothstep(0.17, 0.32, ax) * lerpf(smoothstep(1.6, 1.72, p.y), 1.0, smoothstep(0.3, 0.42, ax))
		if wa > 0.0:
			q = q.lerp(_arm_f(p, 1.0 if p.x >= 0.0 else -1.0), wa)
	var wl := smoothstep(1.1, 0.94, p.y)
	if wl > 0.0:
		q = q.lerp(_leg_f(p), wl)
	return q


# ---------------- plates (gold) ----------------

# A plate with thickness: f(u, v) its outer surface (u, v 0..1), standing th thick inward (toward `inside`), its edges
# closed by a rim. closed_u: u wraps round (a ring: a bracer, the belt). UV: metres along / across it (from its middle
# row and column), UV2 its size. Paint: COLOR r pattern / 8, g inlay / 4.
static func plate(b, f: Callable, inside: Callable, nu: int, nv: int, th: float, pat: int, inlay := 0, closed_u := false, tone := 0.5, inner := true) -> void:
	var pts := []
	var nrms := []
	for i in nu + 1:
		var row := []
		var nrow := []
		for j in nv + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			var p: Vector3 = f.call(u, v)
			var eu := 0.002
			var du: Vector3 = (f.call(u + eu, v) as Vector3) - (f.call(u - eu, v) as Vector3)
			var dv: Vector3 = (f.call(u, v + eu) as Vector3) - (f.call(u, v - eu) as Vector3)
			var n := du.cross(dv).normalized()
			if n.dot(p - (inside.call(u, v) as Vector3)) < 0.0:
				n = -n
			row.append(p)
			nrow.append(n)
		pts.append(row)
		nrms.append(nrow)
	# lengths for the engraving: along u at the middle v, along v at the middle u
	var lu := [0.0]
	for i in nu:
		lu.append(float(lu[i]) + (pts[i + 1][nv / 2] as Vector3).distance_to(pts[i][nv / 2]))
	var lv := [0.0]
	for j in nv:
		lv.append(float(lv[j]) + (pts[nu / 2][j + 1] as Vector3).distance_to(pts[nu / 2][j]))
	var L := Vector2(lu[nu], lv[nv])
	var col := Color(pat / 8.0, inlay / 4.0, 0.0, tone)
	for layer in (2 if inner else 1):
		var base: int = b.v.size()
		b.group()
		for i in nu + 1:
			for j in nv + 1:
				var p: Vector3 = pts[i][j]
				if layer == 1:
					p -= (nrms[i][j] as Vector3) * th
				b.paint(col, P_GOLD)
				b.add(p, Vector2(lu[i], lv[j]), L)
		for i in nu:
			for j in nv:
				var a := base + i * (nv + 1) + j
				var bb := base + (i + 1) * (nv + 1) + j
				var c := base + (i + 1) * (nv + 1) + j + 1
				var d := base + i * (nv + 1) + j + 1
				var o: Vector3 = nrms[i][j]
				if layer == 1:
					o = -o
				b.tri(a, bb, c, o)
				b.tri(a, c, d, o)
	# the rim: the edges joined outer to inner (a rounded lip: one smoothing group of its own)
	var edges := []
	if not closed_u:
		var e0 := []
		var e1 := []
		for j in nv + 1:
			e0.append([0, j])
			e1.append([nu, j])
		edges.append(e0)
		edges.append(e1)
	var e2 := []
	var e3 := []
	for i in nu + 1:
		e2.append([i, 0])
		e3.append([i, nv])
	edges.append(e2)
	edges.append(e3)
	for e in edges:
		b.group()
		var base: int = b.v.size()
		for k in e.size():
			var i: int = e[k][0]
			var j: int = e[k][1]
			var p: Vector3 = pts[i][j]
			var n: Vector3 = nrms[i][j]
			b.paint(col, P_GOLD)
			b.add(p + n * 0.0008, Vector2(lu[i], lv[j]), L)
			b.add(p - n * th, Vector2(lu[i], lv[j]), L)
		var mid: Vector3 = Vector3.ZERO
		for i in nu + 1:
			mid += pts[i][nv / 2] / (nu + 1)
		for k in e.size() - 1:
			var a: int = base + k * 2
			var o: Vector3 = (b.v[a] - mid)
			# (outward: away from the plate's own middle, along its surface)
			var p0: Vector3 = b.v[a]
			var p1: Vector3 = b.v[a + 2]
			var nn: Vector3 = nrms[e[k][0]][e[k][1]]
			var along := (p1 - p0).normalized()
			var outw := along.cross(nn).normalized()
			if outw.dot(o) < 0.0:
				outw = -outw
			b.tri(a, a + 1, a + 3, outw)
			b.tri(a, a + 3, a + 2, outw)


# ---------------- the upper body ----------------

static func _upper_mesh() -> ArrayMesh:
	if _cache.has("upper"):
		return _cache["upper"]
	var b := K.Bag.new()
	b.use(M.rule())
	# the trunk, wound from the hips to the neck
	var tsurf := func(y: float, a: float, h: float) -> Vector3: return M.torso_out(y, a, D_TORSO + T_BAND * h, 1.0)
	var tin := func(y: float, _a: float) -> Vector3: return Vector3(0.0, y, _zc(y))
	MH.bands(b, tsurf, tin, M.CROTCH_Y, 1.955, 0.06, MH.even(40, -PI * 0.5), 0.13, 1.3, Callable(), 0.8, MH.BAND4)
	_cap(b, M.CROTCH_Y, D_TORSO)
	# the arms
	for side: float in [-1.0, 1.0]:
		var asurf := func(x: float, phi: float, h: float) -> Vector3: return M.arm_point(side, x, phi, D_ARM + T_BAND * h)
		var ain := func(x: float, _phi: float) -> Vector3: return M.arm_center(side, x)
		MH.bands(b, asurf, ain, M.ARM_X0, 0.985, 0.052, MH.even(20), 0.4 + 0.27 * side, 1.3, Callable(), 0.8, MH.BAND4)
		# a band wound once round the upper arm, steeply, over the others
		var asurf2 := func(x: float, phi: float, h: float) -> Vector3: return M.arm_point(side, x, phi, D_ARM + T_BAND * h + 0.0015)
		_strap(b, asurf2, ain, func(t: float) -> Vector2: return Vector2(lerpf(0.47, 0.62, t), lerpf(-0.4, TAU + 0.6, t) * side), 30, 0.045, 0.52 + 0.1 * side, 0.4)
	# a band crossing his chest from his left shoulder down to his right hip, over the others
	_sash(b)
	_collar(b)
	for side: float in [-1.0, 1.0]:
		_pauldron(b, side)
		_bracer(b, side)
	var n: int = b.v.size()
	for side: float in [-1.0, 1.0]:
		_hand(b, side)
	_cache["upper"] = _bulked(b, n)
	return _cache["upper"]


# A fan closing the bottom of the trunk's wrap (between his legs).
static func _cap(b, y: float, d: float) -> void:
	var c := Vector3(0.0, y - 0.004, _zc(y))
	b.group()
	b.paint(Color(0.13, 0.0, 1.0, 0.5), P_WRAP)
	var m: int = b.add(c, Vector2.ZERO, Vector2(0.0, 0.0))
	var ring := []
	for j in 24:
		var a := TAU * j / 24.0
		ring.append(b.add(M.torso_out(y, a, d, 1.0), Vector2(0.01 * j, 0.0), Vector2(0.0, 0.01 * j)))
	for j in 24:
		b.tri(m, ring[j], ring[(j + 1) % 24], Vector3.DOWN)


# One more band laid over the rest, crossing his chest diagonally (from over his left collarbone down round under his
# right arm), so the wrapping doesn't read as rings alone.
static func _sash(b) -> void:
	var tsurf := func(y: float, a: float, h: float) -> Vector3: return M.torso_out(y, a, D_TORSO + T_BAND * h + 0.0015, 1.0)
	var tin := func(y: float, _a: float) -> Vector3: return Vector3(0.0, y, _zc(y))
	# from his left shoulder at the front, down across his chest to his right side, round and up his back
	_strap(b, tsurf, tin, func(t: float) -> Vector2:
		if t < 0.5:
			return Vector2(lerpf(1.79, 1.45, t * 2.0), lerpf(PI * 0.5 - 0.95, PI * 0.5 + 0.9, t * 2.0))
		return Vector2(lerpf(1.45, 1.78, (t - 0.5) * 2.0), lerpf(PI * 0.5 + 0.9, PI * 1.5 + 0.7, (t - 0.5) * 2.0)), 40, 0.062, 0.88, 0.62)
	# from his right shoulder blade down across his back and round his left side to the front of his belly
	_strap(b, tsurf, tin, func(t: float) -> Vector2: return Vector2(lerpf(1.74, 1.24, t), lerpf(PI * 1.5 - 0.85, PI * 2.5 - 0.45, t)),
			34, 0.058, 0.93, 0.3)


# A band laid over the others along path(t) -> (where along the surface, angle round), w wide (in the surface's own
# measure along), standing a little proud of the bands under it. surf(t, a, h), inside(t, a) as for MH.bands().
static func _strap(b, surf: Callable, inside: Callable, path: Callable, n: int, w: float, seed: float, tone: float) -> void:
	var base: int = b.v.size()
	var arc := 0.0
	var prev := Vector3.ZERO
	var mids := []
	b.group()
	b.paint(Color(seed, 0.0, 1.0, tone), P_WRAP)
	for i in n + 1:
		var q: Vector2 = path.call(float(i) / n)
		var mid: Vector3 = surf.call(q.x, q.y, 0.0)
		if i > 0:
			arc += mid.distance_to(prev)
		prev = mid
		mids.append(inside.call(q.x, q.y))
		for j in 4:
			var u := float(j) / 3.0 - 0.5
			# (across the band: the middle a hair proud, its edges down on the bands under it)
			var p: Vector3 = surf.call(q.x + u * w, q.y, 1.2 - 1.0 * u * u)
			b.add(p, Vector2(arc, (u + 0.5) * w), Vector2(0.06 + (u + 0.5) * 0.85, arc))
	for i in n:
		for j in 3:
			var a := base + i * 4 + j
			var o: Vector3 = (b.v[a] + b.v[a + 5]) * 0.5 - (mids[i] as Vector3)
			b.tri(a, a + 1, a + 5, o)
			b.tri(a, a + 5, a + 4, o)


# The broad collar: lying on his shoulders, chest and back round the neck, deepest at the front; rows of turquoise,
# lapis and turquoise between gold ribs; a row of drops along its outer edge; a jewel hanging at its front.
static func _collar_y(a: float, r: float) -> float:
	var s := sin(a)
	var yo := 1.86 - 0.135 * pow(maxf(s, 0.0), 1.3) - 0.08 * pow(maxf(-s, 0.0), 1.3)
	return lerpf(1.935, yo, r)


static func _collar(b) -> void:
	var nu := 72
	var f := func(u: float, v: float) -> Vector3:
		var a := TAU * u - PI * 0.5
		var y := _collar_y(a, v)
		# stands off a little more at the inner edge (it rides up on the neck's wraps)
		return M.torso_out(y, a, 0.0165 + 0.006 * (1.0 - smoothstep(0.0, 0.25, v)), 1.0)
	var inside := func(u: float, v: float) -> Vector3:
		var a := TAU * u - PI * 0.5
		var y := _collar_y(a, v)
		return Vector3(0.0, y, _zc(y))
	plate(b, f, inside, nu, 6, 0.006, 0, 1, true, 0.5, false)
	# the drops along its outer edge, gold and turquoise by turns, hanging over the chest
	for k in 32:
		var u := (float(k) + 0.5) / 32.0
		var a := TAU * u - PI * 0.5
		var y := _collar_y(a, 1.0)
		var top := M.torso_out(y + 0.004, a, 0.019, 1.0)
		var bot := M.torso_out(y - 0.024, a, 0.017, 1.0)
		var nrm := M.torso_normal(y - 0.01, a, 1.0)
		var turq := k % 2 == 0
		b.group()
		if turq:
			b.paint(Color(PALETTE["turq"]), P_ENAMEL)
		else:
			b.paint(Color(4.0 / 8.0, 0.0, 0.0, 0.55), P_GOLD)
		var c := top.lerp(bot, 0.55)
		var down := (bot - top).normalized()
		var side := down.cross(nrm).normalized()
		b.blob(c, 4, 6, func(d: Vector3) -> Vector3:
			# a teardrop: fatter at the bottom
			var w := 0.0085 * (0.75 + 0.3 * smoothstep(0.6, -0.6, d.y))
			return side * d.x * w + nrm * d.z * 0.005 - down * d.y * 0.016)
	# the jewel at its front: a gold mount and a great amber stone
	var a0 := PI * 0.5
	var yj := _collar_y(a0, 1.0) - 0.032
	var cj := M.torso_out(yj, a0, 0.022, 1.0)
	var nj := M.torso_normal(yj, a0, 1.0)
	var mount := func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 0.085 * (1.0 - 0.35 * v)
		var y := yj + 0.03 - v * 0.068
		var p := M.torso_out(y, M.front_a(y, x), 0.02 + 0.006 * sin(PI * u) * sin(PI * v), 1.0)
		return p
	plate(b, mount, func(_u: float, v: float) -> Vector3: return Vector3(0.0, yj + 0.03 - v * 0.068, _zc(yj)), 8, 8, 0.005, 3)
	b.group()
	b.paint(Color(PALETTE["gem"]), P_GEM)
	var gc := M.torso_out(yj - 0.004, a0, 0.031, 1.0)
	b.blob(gc, 6, 10, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.022, d.y * 0.026, maxf(d.z, -0.2) * 0.011))
	b.paint(Color(4.0 / 8.0, 0.0, 0.0, 0.5), P_GOLD)


# A great domed pauldron over each shoulder, engraved with rows of glyphs, and a lame under it.
static func _pauldron(b, side: float) -> void:
	# the dome: from over his collar out past the point of the shoulder, front round over the top to the back
	var dome := func(u: float, v: float) -> Vector3:
		var x := lerpf(0.175, 0.4, u)
		var ph := lerpf(-1.85, 1.85, v)
		var d := 0.034 + 0.022 * sin(PI * clampf(u * 1.1, 0.0, 1.0)) * (0.6 + 0.4 * cos(ph * 0.7)) + 0.008 * u
		return M.arm_point(side, x, ph, d)
	var din := func(u: float, _v: float) -> Vector3: return M.arm_center(side, lerpf(0.175, 0.4, u))
	plate(b, dome, din, 12, 18, 0.007, 1)
	# a raised roll round its edge
	var rim := []
	for j in 23:
		var v := float(j) / 22.0
		rim.append(dome.call(1.0, v))
	for i in range(15, -1, -1):
		rim.append(dome.call(float(i) / 16.0, 1.0))
	b.paint(Color(0.0, 0.0, 0.0, 0.62), P_GOLD)
	MH.branch(b, rim, 44, 6, func(_t: float) -> float: return 0.0045)
	# the lame under it
	var lame := func(u: float, v: float) -> Vector3:
		var x := lerpf(0.37, 0.47, u)
		var ph := lerpf(-1.6, 1.6, v)
		return M.arm_point(side, x, ph, 0.028 + 0.004 * sin(PI * u))
	plate(b, lame, func(u: float, _v: float) -> Vector3: return M.arm_center(side, lerpf(0.37, 0.47, u)), 4, 14, 0.006, 2)


# A bracer round each forearm: gold, a turquoise band at the wrist, glyph rows, flared at the elbow, a glowing amber
# gem on its back.
static func _bracer(b, side: float) -> void:
	var x0 := 0.7
	var x1 := 0.93
	var f := func(u: float, v: float) -> Vector3:
		var x := lerpf(x0, x1, v)
		var ph := TAU * u
		var flare := 0.012 * smoothstep(0.35, 0.0, v)
		return M.arm_point(side, x, ph, 0.0175 + flare)
	var inside := func(_u: float, v: float) -> Vector3: return M.arm_center(side, lerpf(x0, x1, v))
	plate(b, f, inside, 28, 6, 0.006, 1, 0, true, 0.5, false)
	# the turquoise band at the wrist end
	var cuff := func(u: float, v: float) -> Vector3:
		var x := lerpf(x1 - 0.045, x1 + 0.006, v)
		return M.arm_point(side, x, TAU * u, 0.0225)
	plate(b, cuff, func(_u: float, v: float) -> Vector3: return M.arm_center(side, lerpf(x1 - 0.045, x1, v)), 28, 2, 0.004, 0, 3, true, 0.5, false)
	# the gem on its back, in a gold setting
	var gx := 0.8
	var gp := M.arm_point(side, gx, -0.35, 0.026)
	var gn := (M.arm_point(side, gx, -0.35, 0.05) - gp).normalized()
	var ax := Vector3(side, 0.0, 0.0)
	var up := gn.cross(ax).normalized()
	b.group()
	b.paint(Color(4.0 / 8.0, 0.0, 0.0, 0.6), P_GOLD)
	b.blob(gp, 5, 12, func(d: Vector3) -> Vector3: return ax * d.x * 0.03 + up * d.z * 0.021 + gn * maxf(d.y, -0.3) * 0.006)
	b.group()
	b.paint(Color(PALETTE["gem"]), P_GEM)
	b.blob(gp + gn * 0.004, 5, 10, func(d: Vector3) -> Vector3: return ax * d.x * 0.022 + up * d.z * 0.014 + gn * maxf(d.y, -0.2) * 0.009)


# A bandaged hand, palm down, four long fingers curling down and a thumb forward, each ending in a long black claw.
static func _hand(b, side: float) -> void:
	b.use(M.rule())
	var z0 := K.curve(M.ARM_ZS, 1.0)
	var y0 := M.ARM_Y
	# the palm: a wrapped block from inside the wrist's wraps to the knuckles
	var psurf := func(x: float, a: float, h: float) -> Vector3:
		var t := clampf((x - 0.95) / 0.12, 0.0, 1.0)
		var hw := lerpf(0.036, 0.046, smoothstep(0.0, 0.55, t)) - 0.004 * smoothstep(0.85, 1.0, t)
		var hh := lerpf(0.03, 0.02, smoothstep(0.0, 0.8, t))
		var e := 0.8
		var cx := signf(cos(a)) * pow(absf(cos(a)), e)
		var sy := signf(sin(a)) * pow(absf(sin(a)), e)
		var r := 0.004 + T_BAND * 0.7 * h
		return Vector3(x * side, y0 + sy * (hh + r) - 0.002, z0 + cx * (hw + r))
	var pin := func(x: float, _a: float) -> Vector3: return Vector3(x * side, y0, z0)
	MH.bands(b, psurf, pin, 0.95, 1.075, 0.038, MH.even(14), 0.55 + 0.2 * side, 0.6, Callable(), 0.0, MH.BAND4)
	# the knuckles' end closed
	b.group()
	b.paint(Color(0.55, 0.0, 1.0, 0.5), P_WRAP)
	b.blob(Vector3(1.074 * side, y0 - 0.002, z0), 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.012, 0.022, 0.047))
	# fingers: long, knuckled, curling down; wound in narrow bands; claws carrying on from their tips
	for f in 4:
		var z := z0 + lerpf(0.034, -0.034, f / 3.0)
		var len: float = [0.12, 0.135, 0.128, 0.105][f]
		var x0 := 1.068
		var zs := z0 + (z - z0) * 1.25
		var pts := [Vector3(x0 * side, y0 - 0.001, z), Vector3((x0 + len * 0.4) * side, y0 - 0.006, lerpf(z, zs, 0.5)),
				Vector3((x0 + len * 0.75) * side, y0 - 0.022, zs), Vector3((x0 + len) * side, y0 - 0.044, zs)]
		_finger(b, pts, 0.0128, 0.058, Vector3(0, -1, 0), f * 0.13 + 0.2 + side * 0.05)
	var thumb := [Vector3(0.985 * side, y0 - 0.006, z0 + 0.035), Vector3(1.025 * side, y0 - 0.014, z0 + 0.062),
			Vector3(1.058 * side, y0 - 0.03, z0 + 0.078)]
	_finger(b, thumb, 0.0125, 0.04, Vector3(0, -0.4, -1), 0.83 + side * 0.05)


# A wrapped finger (or toe) along pts, radius r, narrow bands lapping toward its tip; a claw carried on from its end.
static func _finger(b, pts: Array, r: float, claw_len: float, curl: Vector3, seed: float) -> void:
	var path := K.spline(pts, 8)
	var cnt := path.size()
	var fr := K.frames(path, Vector3.UP if absf(((path[cnt - 1] as Vector3) - (path[0] as Vector3)).normalized().y) < 0.9 else Vector3.FORWARD)
	var total := 0.0
	for i in cnt - 1:
		total += (path[i + 1] as Vector3).distance_to(path[i])
	var w := 0.026
	var rings := []
	var sides := 6
	var base: int = b.v.size()
	var along := 0.0
	b.group()
	for i in cnt:
		if i > 0:
			along += (path[i] as Vector3).distance_to(path[i - 1])
		var t := along / total
		var s := along / w
		var f := s - floorf(s)
		var hb := MH._band_h(f)
		var rr := r * (1.0 - 0.25 * t) * (1.0 + 0.12 * g(t - 0.45, 0.08)) + T_BAND * 0.55 * hb
		rr *= sqrt(maxf(1.0 - pow(smoothstep(0.86, 1.0, t), 2.0) * 0.75, 0.0))
		var arc := 0.0
		for j in sides + 1:
			var a := TAU * j / sides
			var p: Vector3 = (path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * rr
			arc = TAU * rr * j / sides
			b.paint(Color(seed, 0.0, 1.0, 0.4 + 0.25 * MH._ih(floori(s), int(seed * 100.0), 3)), P_WRAP)
			b.add(p, Vector2(arc, along), Vector2(s, arc))
	for i in cnt - 1:
		var mid := ((path[i] as Vector3) + (path[i + 1] as Vector3)) * 0.5
		for j in sides:
			var a := base + i * (sides + 1) + j
			var bb := base + i * (sides + 1) + j + 1
			var c := base + (i + 1) * (sides + 1) + j + 1
			var d := base + (i + 1) * (sides + 1) + j
			b.tri(a, bb, c, (b.v[a] + b.v[c]) * 0.5 - mid)
			b.tri(a, c, d, (b.v[a] + b.v[c]) * 0.5 - mid)
	var last: Vector3 = path[cnt - 1]
	var dir: Vector3 = (last - (path[cnt - 2] as Vector3)).normalized()
	b.group()
	MH.claw(b, last - dir * r * 1.2, dir, curl, claw_len, r * 0.82)


# ---------------- the lower body ----------------

static func _lower_mesh() -> ArrayMesh:
	if _cache.has("lower"):
		return _cache["lower"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		var lsurf := func(y: float, a: float, h: float) -> Vector3: return M.leg_point(side, y, a, D_LEG + T_BAND * h)
		var lin := func(y: float, _a: float) -> Vector3: return M.leg_center(side, y)
		MH.bands(b, lsurf, lin, 0.115, M.LEG_TOP, 0.056, MH.even(20), 0.21 + 0.31 * side, 1.3, Callable(), 0.6, MH.BAND4)
		# a band wound down round the thigh, over the others
		var lsurf2 := func(y: float, a: float, h: float) -> Vector3: return M.leg_point(side, y, a, D_LEG + T_BAND * h + 0.0015)
		_strap(b, lsurf2, lin, func(t: float) -> Vector2: return Vector2(lerpf(1.02, 0.76, t), lerpf(-1.3 + 0.3 * side, 2.7, t)), 30, 0.05, 0.66 + 0.1 * side, 0.7)
		_greave(b, side)
	_belt(b)
	var n: int = b.v.size()
	for side: float in [-1.0, 1.0]:
		_foot(b, side)
	_cache["lower"] = _bulked(b, n)
	return _cache["lower"]


# A knee cop over each knee (pointed above and below) and a greave down each shin, gold over the wraps; a gold cuff
# with a turquoise band round each ankle.
static func _greave(b, side: float) -> void:
	var shin := func(u: float, v: float) -> Vector3:
		var y := lerpf(0.2, 0.5, v)
		var a := lerpf(-1.75, 1.75, u)
		return M.leg_point(side, y, a, 0.02 + 0.004 * cos(a))
	plate(b, shin, func(_u: float, v: float) -> Vector3: return M.leg_center(side, lerpf(0.2, 0.5, v)), 14, 8, 0.006, 2, 0, false, 0.5, false)
	var knee := func(u: float, v: float) -> Vector3:
		var y := lerpf(0.53, 0.71, v)
		var w := 1.25 * (1.0 - 0.55 * pow(absf(v * 2.0 - 1.0), 1.6))
		var a := lerpf(-w, w, u)
		var bulge := 0.009 * sin(PI * v) * cos(a * 1.1)
		return M.leg_point(side, y, a, 0.021 + bulge)
	plate(b, knee, func(_u: float, v: float) -> Vector3: return M.leg_center(side, lerpf(0.53, 0.71, v)), 8, 10, 0.006, 3, 0, false, 0.5, false)
	# a boss on the knee cop
	var kp := M.leg_point(side, 0.62, 0.0, 0.034)
	b.group()
	b.paint(Color(PALETTE["turq"]), P_ENAMEL)
	b.blob(kp, 5, 8, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.014, d.y * 0.018, maxf(d.z, -0.3) * 0.007))
	var cuff := func(u: float, v: float) -> Vector3:
		var y := lerpf(0.135, 0.185, v)
		return M.leg_point(side, y, TAU * u, 0.016)
	plate(b, cuff, func(_u: float, v: float) -> Vector3: return M.leg_center(side, lerpf(0.135, 0.185, v)), 24, 2, 0.005, 0, 3, true, 0.5, false)


# The belt: gold, a stripe of lapis between two of turquoise; a grinning gold skull for its buckle, eyes glowing.
static func _belt(b) -> void:
	var y0 := BELT_Y - 0.045
	var y1 := BELT_Y + 0.045
	var f := func(u: float, v: float) -> Vector3:
		var a := TAU * u - PI * 0.5
		return M.torso_out(lerpf(y0, y1, v), a, 0.017 + 0.002 * sin(PI * v), 1.0)
	plate(b, f, func(_u: float, v: float) -> Vector3: var y := lerpf(y0, y1, v); return Vector3(0.0, y, _zc(y)), 56, 4, 0.006, 0, 2, true, 0.5, false)
	_buckle(b)


# The buckle: a little gold skull grinning out of the belt's front, two red-amber eyes glowing in it.
static func _buckle(b) -> void:
	var c := M.torso_out(BELT_Y + 0.004, PI * 0.5, 0.045, 1.0)
	var vb: int = b.v.size()
	b.use(_fixed(M.torso_out(BELT_Y, PI * 0.5, 0.0, 1.0)))
	b.group()
	b.paint(Color(0.0, 0.0, 0.0, 0.6), P_GOLD)
	# the cranium and cheeks, a narrower muzzle under them
	b.blob(c + Vector3(0, 0.008, 0), 9, 14, func(d: Vector3) -> Vector3:
		var w := 0.03 * (1.0 - 0.22 * smoothstep(0.0, -0.8, d.y))
		var dz := 0.016 if d.z > 0.0 else 0.01
		var p := Vector3(d.x * w, d.y * 0.034, d.z * dz)
		# sockets pressed in
		var ex := absf(d.x) - 0.42
		p.z -= 0.009 * exp(-(ex * ex + pow(d.y - 0.12, 2.0)) / 0.05) * smoothstep(0.2, 0.7, d.z)
		return p)
	# the jaw with its teeth
	b.blob(c + Vector3(0, -0.026, 0.002), 5, 12, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.02, d.y * 0.01, d.z * 0.014))
	for k in 6:
		var x := (k - 2.5) * 0.0062
		b.group()
		b.blob(c + Vector3(x, -0.018, 0.0125), 3, 5, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.0026, d.y * 0.005, d.z * 0.0022))
	for s: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(PALETTE["carnelian"]), P_GEM)
		b.blob(c + Vector3(0.0122 * s, 0.0105, 0.0105), 4, 8, func(d: Vector3) -> Vector3: return d * Vector3(0.0095, 0.0085, 0.0055))
	# (drawn a size up: it is the brightest thing on his middle)
	var vv: PackedVector3Array = b.v
	for i in range(vb, vv.size()):
		vv[i] = c + (vv[i] - c) * 1.45
	b.v = vv
	b.use(M.rule())


# A wrapped foot: a heel-to-ball block wound in bands, four toes splayed forward, each with a long black claw.
static func _foot(b, side: float) -> void:
	b.use(M.rule())
	var x := M.HIP_X * side
	var fsurf := func(t: float, a: float, h: float) -> Vector3:
		# t: 0 the heel .. 1 the ball; a round it (0 the outside)
		var z := lerpf(-0.105, 0.085, t)
		var w := 0.041 + 0.014 * smoothstep(0.25, 0.9, t)
		var hh := lerpf(0.06, 0.04, smoothstep(0.2, 1.0, t)) + 0.035 * g(t - 0.2, 0.22)
		var yc := 0.055 + 0.03 * g(t - 0.2, 0.25)
		var rr := lerpf(0.65, 1.0, sqrt(smoothstep(0.0, 0.18, t))) * lerpf(1.0, 0.9, smoothstep(0.85, 1.0, t))
		var cx := signf(cos(a)) * pow(absf(cos(a)), 0.7)
		var sy := signf(sin(a)) * pow(absf(sin(a)), 0.7)
		var r := 0.003 + T_BAND * 0.8 * h
		var y := yc + sy * (hh * 0.5 + r)
		y = maxf(y, 0.003)
		return Vector3(x + side * cx * (w + r) * rr, y, z)
	var fin := func(t: float, _a: float) -> Vector3: return Vector3(x, 0.06, lerpf(-0.105, 0.085, t))
	MH.bands(b, fsurf, fin, 0.0, 1.0, 0.24, MH.even(16), 0.71 + 0.1 * side, 0.6, Callable(), 0.0, MH.BAND4)
	b.group()
	b.paint(Color(0.71, 0.0, 1.0, 0.5), P_WRAP)
	b.blob(Vector3(x, 0.048, -0.104), 5, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.034, 0.035, 0.012))
	for k in 4:
		var u := float(k) / 3.0 - 0.5
		var spread := u * 0.55 * side
		var dir := Vector3(sin(spread), 0.0, cos(spread))
		var root := Vector3(x + u * 0.07 * side, 0.042, 0.07)
		var len := 0.085 - absf(u) * 0.03
		var pts := [root, root + dir * len * 0.4 + Vector3(0, 0.008, 0), root + dir * len * 0.8 + Vector3(0, -0.006, 0),
				root + dir * len + Vector3(0, -0.02, 0)]
		_finger(b, pts, 0.0145, 0.045, Vector3(0, -1, 0.2), 0.4 + 0.11 * k)


# ---------------- the kilt and the apron ----------------

# Skinned to his hips at the top, easing onto both thighs lower down, so they ride his legs in a run and a crouch (the
# Prismatic Fiend's loincloth's rule).
static func _loin_weights(p: Vector3) -> Dictionary:
	var t := smoothstep(1.1, 0.84, p.y)
	var s := 0.5 + 0.24 * clampf(p.x / 0.1, -1.0, 1.0)
	return {"hips": 1.0 - t, "upperleg.l": t * s, "upperleg.r": t * (1.0 - s)}


# [front?, bottom y, top half width, bottom half width, out over the one under it, seed]
const KILT := [[true, 0.74, 0.155, 0.17, 0.0, 0.17], [false, 0.76, 0.18, 0.2, 0.0, 0.53]]


static func _kilt_mesh() -> ArrayMesh:
	if _cache.has("kilt"):
		return _cache["kilt"]
	var b := K.Bag.new()
	b.use(_loin_weights)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7717
	for e: Array in KILT:
		var front: bool = e[0]
		var sg := 1.0 if front else -1.0
		var y1: float = e[1]
		var top := BELT_Y - 0.03
		var nr := 12
		var nc := 16
		# the hem: torn into tongues of different lengths
		var hem := []
		for j in nc + 1:
			var u := float(j) / nc
			var tongue := 0.5 + 0.5 * cos(u * PI * 9.0 + float(e[5]) * 10.0)
			hem.append(y1 - 0.05 * tongue * rng.randf_range(0.4, 1.1) + 0.035 * rng.randf_range(0.0, 1.0) * (1.0 - tongue))
		var rows := []
		var uvs := []
		for i in nr + 1:
			var t := float(i) / nr
			var fr := []
			var bk := []
			var urow := []
			for j in nc + 1:
				var u := float(j) / nc * 2.0 - 1.0
				var y := lerpf(top, hem[j], t)
				var w := lerpf(float(e[2]), float(e[3]), t)
				var x := u * w
				var z := -INF
				if y > M.CROTCH_Y + 0.01:
					var a := M.front_a(y, x) if front else M.back_a(y, x)
					z = bulk(M.torso_out(y, a, 0.0, 1.0)).z + lerpf(0.0135, 0.02, smoothstep(1.13, 1.08, y)) * sg
				else:
					z = bulk(M.torso_out(M.CROTCH_Y + 0.01, PI * 0.5 * sg, 0.0, 1.0)).z + 0.02 * sg
				for side: float in [-1.0, 1.0]:
					var lp := bulk(M.leg_point(side, clampf(y, M.LEG_BOT, M.LEG_TOP), 0.0 if front else PI, 0.0))
					z = maxf(z * sg, (lp.z + 0.05 * sg) * sg) * sg
				# soft folds, the sides curling back toward him
				z += sg * 0.004 * sin(u * 7.0 + 1.3 * t + float(e[5]) * 9.0) * smoothstep(0.1, 0.5, t)
				z -= sg * 0.9 * x * x
				fr.append(Vector3(x, y, z))
				bk.append(Vector3(x, y, z - 0.004 * sg))
				urow.append(Vector2((u + 1.0) * w, (y - top) * -1.0))
			var both := fr.duplicate()
			var bk_r := bk.duplicate()
			bk_r.reverse()
			rows.append(both + bk_r)
			var ub := urow.duplicate()
			var ubr := urow.duplicate()
			ubr.reverse()
			uvs.append(ub + ubr)
		b.group()
		b.paint(Color(float(e[5]), 0.0, 1.0, 0.5), P_CLOTH)
		var base: int = b.v.size()
		b.tube(rows, false)
		var w2: int = (rows[0] as Array).size()
		var bu: PackedVector2Array = b.uv
		var bu2: PackedVector2Array = b.uv2
		for i in rows.size():
			for j in w2:
				bu[base + i * w2 + j] = uvs[i][j]
				bu2[base + i * w2 + j] = Vector2(0.0, top - y1 + 0.05)
		b.uv = bu
		b.uv2 = bu2
	_apron(b)
	_cache["kilt"] = MH.finish(b.commit())
	return _cache["kilt"]


# The apron: a long gold plate hanging from the buckle over the kilt, narrowing to a point, a carnelian panel in it.
static func _apron(b) -> void:
	var top := BELT_Y - 0.05
	var bot := 0.84
	var f := func(u: float, v: float) -> Vector3:
		var y := lerpf(top, bot, v)
		var hw := lerpf(0.062, 0.05, v) * (1.0 - smoothstep(0.78, 1.0, v) * 0.85)
		var x := (u - 0.5) * 2.0 * hw
		var z := -INF
		if y > M.CROTCH_Y + 0.01:
			z = bulk(M.torso_out(y, M.front_a(y, x), 0.0, 1.0)).z + 0.032
		for side: float in [-1.0, 1.0]:
			var lp := bulk(M.leg_point(side, clampf(y, M.LEG_BOT, M.LEG_TOP), 0.0, 0.0))
			z = maxf(z, lp.z + 0.062)
		z -= 0.6 * x * x
		return Vector3(x, y, z)
	plate(b, f, func(u: float, v: float) -> Vector3: var p: Vector3 = f.call(u, v); return p - Vector3(0, 0, 0.05), 6, 16, 0.006, 2, 4)


# ---------------- the loose ends (helper bones of their own: Sway) ----------------

# [helper bone index in Sway.BONES (root), the point it hangs from, the way it hangs at rest, length, width, seed]
# Each end is two bones (root and tip), so it bends as it swings.
static func _ends(upper: bool) -> Array:
	var out := []
	for e in Sway.ENDS:
		if bool(e[6]) == upper:
			out.append(e)
	return out


static func _ends_mesh(upper: bool) -> ArrayMesh:
	var key := "ends_%s" % upper
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	for e in _ends(upper):
		var root_i: int = e[0]
		var p0: Vector3 = Sway.BONES[root_i][3]
		var dir: Vector3 = (e[2] as Vector3).normalized()
		var len: float = e[3]
		var w: float = e[4]
		var face: Vector3 = e[5]
		var mid := p0 + dir * len * 0.5
		var s1: String = Sway.BONES[root_i][2]
		var s2: String = Sway.BONES[root_i + 1][2]
		b.use(func(p: Vector3) -> Dictionary:
			var t := clampf((p - p0).dot(dir) / len, 0.0, 1.0)
			var k := smoothstep(0.38, 0.62, t)
			return {s1: 1.0 - k, s2: k})
		var pts := []
		for i in 6:
			var t := float(i) / 5.0
			# (a little twist and flutter in it, as cloth hangs)
			pts.append(p0 + dir * len * t + face.cross(dir).normalized() * 0.008 * sin(t * 4.0 + float(e[7]) * 7.0) * t)
		MH.strip(b, pts, face, w, float(e[7]), 10, 1.9)
		# a knot where it leaves the body (low down, on the belt's own weights: it rides the belt with no gap)
		if not upper:
			b.use(_fixed(p0))
		b.group()
		b.paint(Color(float(e[7]), 0.0, 1.0, 0.45), P_WRAP)
		b.blob(p0 + dir * 0.004, 4, 8, func(d: Vector3) -> Vector3: return d * Vector3(0.012, 0.011, 0.012) * (1.0 + 0.15 * sin(d.x * 9.0 + d.y * 5.0)))
		mid = mid
	_cache[key] = MH.finish(b.commit())
	return _cache[key]


# What swings: the loose ends, two bones each (each bone at rest exactly on the bone it hangs from, so without Sway an
# end just follows that). Every frame, after the animation and the crouch, Sway turns each so it hangs DOWN (whatever
# the arm or leg it hangs from is doing), on a damped spring: it trails behind as he runs, swings on as he stops, and
# sways a little standing about. (prismatic_fiend.gd's Sway, made to hang by gravity.)
class Sway extends SkeletonModifier3D:
	const K = preload("res://scripts/tall/tall_kit.gd")
	# [bone, parent, the stand-in bone the mesh is written with, pivot (model space at rest), stiffness, damping]
	const BONES := [
		["mummy.end0a", "upperarm.l", "kneeIK.l", Vector3(0.55, 1.873, -0.063), 26.0, 4.0],
		["mummy.end0b", "mummy.end0a", "kneeIK.r", Vector3(0.63, 1.867, -0.035), 30.0, 3.4],
		["mummy.end1a", "upperarm.r", "heelIK.l", Vector3(-0.5, 1.8756, -0.0632), 26.0, 4.0],
		["mummy.end1b", "mummy.end1a", "heelIK.r", Vector3(-0.553, 1.872, -0.0491), 30.0, 3.4],
		["mummy.end2a", "hips", "IK-foot.l", Vector3(-0.263, 1.124, 0.022), 22.0, 3.6],
		["mummy.end2b", "mummy.end2a", "IK-foot.r", Vector3(-0.2747, 0.9945, 0.022), 26.0, 3.0],
		["mummy.end3a", "hips", "control-foot-roll.l", Vector3(0.262, 1.124, -0.03), 22.0, 3.6],
		["mummy.end3b", "mummy.end3a", "control-foot-roll.r", Vector3(0.2732, 0.9995, -0.03), 26.0, 3.0],
		["mummy.end4a", "upperleg.l", "control-heel-roll.l", Vector3(0.245, 0.9, 0.0), 26.0, 4.0],
		["mummy.end4b", "mummy.end4a", "control-heel-roll.r", Vector3(0.25, 0.82, 0.0), 30.0, 3.4],
	]
	# [root bone (index in BONES), -, the way it hangs at rest, length, width, which way its face looks, upper?, seed]
	const ENDS := [
		[0, 0, Vector3(0.941, -0.072, 0.33), 0.17, 0.044, Vector3(0, 0.776, -0.631), true, 0.23],
		[2, 0, Vector3(-0.964, -0.066, 0.256), 0.11, 0.04, Vector3(0, 0.776, -0.631), true, 0.61],
		[4, 0, Vector3(-0.09, -1.0, 0.0), 0.26, 0.05, Vector3(-1, 0, 0.25), false, 0.37],
		[6, 0, Vector3(0.09, -1.0, 0.0), 0.25, 0.046, Vector3(1, 0, -0.2), false, 0.79],
		[8, 0, Vector3(0.05, -1.0, 0.0), 0.15, 0.04, Vector3(1, 0, 0.2), false, 0.48],
	]
	# The two hanging from his belt at his hips (Dec 10, Ted: they floated above his hips): tucked under the belt's lower edge
	# at his sides, a knot on the belt over each, and leaning a little out (in his hips' frame) so they hang down the outside
	# of his thighs instead of into them. [bone index] -> the lean
	const LEAN := {4: Vector3(-0.1, 0.0, 0.0), 5: Vector3(-0.1, 0.0, 0.0), 6: Vector3(0.1, 0.0, 0.0), 7: Vector3(0.1, 0.0, 0.0)}

	var _b := []                   # [bone index, parent index (-1: a helper above it in the chain), pivot, rest dir]
	var _dir := []                 # each bone's hanging direction now (skeleton space), and its rate of change
	var _om := []
	var _last := {}
	var _t := 0.0
	var _ph := 0.0
	var _known := false
	var _ordered := false

	# Adds the helper bones (once; false if the skin was made already without them: the ends then follow their bones).
	static func ensure_bones(sk: Skeleton3D) -> bool:
		if sk.find_bone(BONES[0][0]) >= 0:
			return true
		if sk.has_meta("tall_skin"):
			return false
		for e in BONES:
			if not str(e[1]).begins_with("mummy.") and sk.find_bone(e[1]) < 0:   # (a helper's parent may be the helper before it)
				return false
		for e in BONES:
			var i := sk.add_bone(e[0])
			sk.set_bone_parent(i, sk.find_bone(e[1]))
			sk.set_bone_rest(i, Transform3D.IDENTITY)
			sk.reset_bone_pose(i)
		return true

	# A mesh with its stand-in bones swapped for the helper bones (or, without them, for the bone each hangs from).
	static func remapped(mesh: ArrayMesh, sk: Skeleton3D, have: bool) -> ArrayMesh:
		var key := "sway" if have else "plain"
		if mesh.has_meta(key):
			return mesh.get_meta(key)
		var swap := {}
		for e in BONES:
			var real: String = e[1]
			while real.begins_with("mummy."):
				for f in BONES:
					if f[0] == real:
						real = f[1]
						break
			swap[K.bone_index(e[2])] = sk.find_bone(e[0]) if have else K.bone_index(real)
		var arr := mesh.surface_get_arrays(0)
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		for i in bones.size():
			if swap.has(bones[i]):
				bones[i] = swap[bones[i]]
		arr[Mesh.ARRAY_BONES] = bones
		var out := ArrayMesh.new()
		var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
		mesh.set_meta(key, out)
		return out

	# Each bone's rest direction: down its length to the next joint (or the end's own way for the tip).
	static func _rest_dir(i: int) -> Vector3:
		if i % 2 == 0:
			return ((BONES[i + 1][3] as Vector3) - (BONES[i][3] as Vector3)).normalized()
		for e in ENDS:
			if int(e[0]) == i - 1:
				return (e[2] as Vector3).normalized()
		return Vector3.DOWN

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if not _ordered:
			_ordered = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _b.is_empty():
			for i in BONES.size():
				var e: Array = BONES[i]
				var bi := sk.find_bone(e[0])
				var pi := sk.find_bone(e[1])
				if bi < 0 or pi < 0:
					_b.clear()
					return
				_b.append([bi, pi, e[3], _rest_dir(i)])
				_dir.append(Vector3.ZERO)
				_om.append(Vector3.ZERO)
			_ph = float(get_instance_id() % 1000) * 0.37
		var dt := clampf(delta, 0.0, 1.0 / 20.0)
		_t += dt
		var gx := sk.global_transform
		var gb := gx.basis.orthonormalized()
		var down := (gb.inverse() * Vector3.DOWN).normalized()
		var chain_pose := {}
		for i in _b.size():
			var bi: int = _b[i][0]
			var pi: int = _b[i][1]
			var piv: Vector3 = _b[i][2]
			var rd: Vector3 = _b[i][3]
			var rest := sk.get_bone_global_rest(pi)
			var gp: Transform3D = chain_pose[pi] if chain_pose.has(pi) else sk.get_bone_global_pose(pi)
			var skin := gp * rest.affine_inverse()
			var pw := skin * piv
			var cur := (skin.basis * rd).normalized()
			# where it is going (world): it trails behind as he moves
			var wpos := gx * pw
			var vel := Vector3.ZERO
			if _known and _last.has(i) and dt > 0.0:
				vel = (wpos - (_last[i] as Vector3)) / dt
				if not vel.is_finite() or vel.length() > 40.0:
					vel = Vector3.ZERO
			_last[i] = wpos
			var vl := gb.inverse() * vel
			var sway := Vector3(sin(_t * 1.3 + _ph + i * 0.7), 0.0, cos(_t * 0.9 + _ph * 1.3 + i * 0.5)) * 0.06
			var want := (down + skin.basis * (LEAN.get(i, Vector3.ZERO) as Vector3) - vl * 0.11 + sway).normalized()
			if not _known or (_dir[i] as Vector3) == Vector3.ZERO:
				_dir[i] = want
			var d: Vector3 = _dir[i]
			var om: Vector3 = _om[i]
			om += (float(BONES[i][4]) * (want - d) - float(BONES[i][5]) * om) * dt
			d = (d + om * dt).normalized()
			_dir[i] = d
			_om[i] = om
			var q := _arc(cur, d)
			var swing := Transform3D(Basis(q), pw - Basis(q) * pw)
			var s := swing * skin
			var local := gp.affine_inverse() * s * rest
			sk.set_bone_pose_position(bi, local.origin)
			sk.set_bone_pose_rotation(bi, local.basis.get_rotation_quaternion())
			chain_pose[bi] = gp * local
		_known = true

	static func _arc(a: Vector3, b: Vector3) -> Quaternion:
		var c := a.dot(b)
		if c > 0.99999:
			return Quaternion.IDENTITY
		if c < -0.9999:
			var ax := a.cross(Vector3.RIGHT if absf(a.x) < 0.9 else Vector3.UP).normalized()
			return Quaternion(ax, PI)
		return Quaternion(a.cross(b).normalized(), acos(clampf(c, -1.0, 1.0)))


# ---------------- the wings' materials ----------------

static func _wing_materials() -> Array:
	if not _cache.has("wing_mats"):
		var out := []
		var params := {}
		for k in PALETTE:
			params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()   # (a Color reaches a vec3 uniform darker: undo that, so lin() gets it as seen)
		for code in [WING_SKIN + MH.NOISE + WING_SKIN_FRAG, WING_BONE + MH.NOISE + WING_BONE_FRAG]:
			var sh := Shader.new()
			sh.code = code
			var m := ShaderMaterial.new()
			m.shader = sh
			for k in params:
				m.set_shader_parameter(k, params[k])
			out.append(m)
		_cache["wing_mats"] = out
	return _cache["wing_mats"]


# The membrane (demon_wings.gd's mesh: UV.x along the fingers, UV.y panel + across, COLOR.r 1 mid-panel): old, thin,
# dried leather the colour of his wrappings gone old (Dec 10, Ted: the wine red didn't go with his outfit): umber at the
# bones, dusty tan out in the panels, faded to old linen at the edge, darker veins; moth-eaten: holes here and there and
# a ragged, notched trailing edge (cut away), the light coming through it a dull amber.
const WING_SKIN := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;
uniform vec3 horn_col; uniform vec3 horn_dark_col; uniform vec3 linen_col; uniform vec3 linen_old_col; uniform vec3 stain_col;
uniform vec3 wing_col; uniform vec3 wing_deep_col; uniform vec3 wing_vein_col; uniform vec3 wing_bone_dark_col;
varying vec2 pv;
varying float thin;
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
"""

const WING_SKIN_FRAG := """
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float n2(vec2 p) { return n3(vec3(p, 0.5)); }
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	// ragged trailing edge: notches bitten out of it, deeper in places
	float rag = 0.86 + 0.07 * n2(vec2(across * 9.0 + panel * 3.0, 2.0)) + 0.05 * n2(vec2(across * 31.0 + panel * 7.0, 5.0));
	rag -= 0.12 * smoothstep(0.75, 0.9, n2(vec2(across * 5.0 + panel * 1.7, 9.0)));
	if (pv.x > rag && thin > 0.05) { discard; }
	// holes: a few ragged ones out in the panels, never at the bones
	float hn = n2(vec2(pv.x * 4.5 + panel * 2.3, across * 3.5 + panel * 4.1)) * 0.75 + n2(vec2(pv.x * 23.0, across * 17.0 + panel * 3.0)) * 0.25;
	float hole = hn - 0.8 * smoothstep(0.25, 0.6, thin) * smoothstep(0.25, 0.4, pv.x);
	if (hole < -0.06 + 0.0 && thin > 0.3 && pv.x > 0.3 && hn < 0.24) { discard; }
	// veins out along the fingers, branching
	float n = floor(2.0 + pv.x * 4.0);
	float w = across * n + (n2(vec2(pv.x * 6.0, panel * 3.1 + across * 2.0)) - 0.5) * 0.9;
	float vein = (1.0 - smoothstep(0.0, 0.06 + 0.05 * (1.0 - pv.x), abs(fract(w) - 0.5) * 2.0)) * smoothstep(0.02, 0.15, pv.x);
	float mott = n2(vec2(pv.x * 11.0, across * 7.0 + panel * 5.0));
	vec3 deep = wing_deep_col;
	vec3 dusty = wing_col;
	vec3 c = mix(deep, dusty, smoothstep(0.2, 1.0, pv.x + 0.3 * (mott - 0.5)));
	c = mix(c, linen_old_col * 0.92, smoothstep(0.7, 1.0, pv.x + 0.2 * (mott - 0.5)) * 0.45);
	c *= 0.8 + 0.3 * n2(vec2(pv.x * 60.0, across * 40.0 + panel * 13.0));
	// wrinkles across the stretch
	float wr = sin(pv.x * 80.0 + n2(vec2(across * 9.0, panel)) * 6.0) * 0.5 + 0.5;
	c *= 0.92 + 0.1 * wr;
	c = mix(c, wing_vein_col, vein * 0.75);
	// dark and thick at the bones, darker round every hole and along the torn edge
	c = mix(c, wing_bone_dark_col * 1.5, (1.0 - smoothstep(0.0, 0.3, thin)) * 0.6);
	c = mix(c, wing_vein_col * 0.8, smoothstep(-0.02, -0.12, -hole) * 0.0 + smoothstep(0.08, 0.0, rag - pv.x) * 0.6);
	c = mix(c, wing_vein_col, smoothstep(0.32, 0.24, hn) * smoothstep(0.25, 0.6, thin) * step(0.3, pv.x) * 0.7);
	ALBEDO = lin(c);
	ROUGHNESS = 0.62 + 0.2 * wr;
	SPECULAR = 0.35;
	BACKLIGHT = lin(vec3(0.55, 0.36, 0.17)) * thin * (1.0 - vein * 0.8);
}
"""

const WING_BONE := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 horn_col; uniform vec3 horn_dark_col; uniform vec3 claw_col; uniform vec3 linen_col; uniform vec3 linen_old_col;
uniform vec3 stain_col;
uniform vec3 wing_bone_col; uniform vec3 wing_bone_dark_col;
varying vec3 lp;
varying vec4 vc;
void vertex() {
	lp = VERTEX;
	vc = COLOR;
}
"""

# The wings' bones: dark umber leather over the bone, and bound in old linen near the root (bands round the bone, each
# with a shadowed edge; the wraps further out are real bands, _wing_wraps); the claws near black.
const WING_BONE_FRAG := """
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
void fragment() {
	vec3 c;
	float rough;
	if (vc.r > 0.4) {
		c = claw_col * (0.85 + 0.3 * n3(lp * 60.0));
		rough = 0.28;
	} else {
		c = mix(wing_bone_dark_col * 1.2, wing_bone_col, n3(lp * 9.0)) * (0.8 + 0.3 * n3(lp * 70.0));
		c *= 0.75 + 1.2 * (vc.r - 0.13);
		rough = 0.6;
		// the bandage: wound round the bones near the shoulder, out to about a third of the arm
		float r = length(lp.xz * vec2(1.0, 1.0));
		float wrap = smoothstep(0.2, 0.15, length(lp));
		float bandc = lp.x * 26.0 + lp.y * 9.0;
		float f = fract(bandc);
		vec3 lc = mix(linen_col, linen_old_col, n3(vec3(floor(bandc), 1.0, 2.0))) * (0.85 + 0.2 * n3(lp * 400.0));
		lc *= mix(1.0, 0.55, smoothstep(0.65, 1.0, f));
		lc = mix(lc, lc * stain_col * 1.6, smoothstep(0.6, 0.75, n3(lp * 14.0)) * 0.5);
		c = mix(c, lc, wrap);
		rough = mix(rough, 0.92, wrap);
	}
	ALBEDO = lin(c);
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
"""
