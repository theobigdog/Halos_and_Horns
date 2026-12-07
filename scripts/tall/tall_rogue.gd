# The tall Rogue angel (Ted, Dec 6 night: "update the other, original skins for both teams, on the new tall body").
# The KayKit Rogue (scripts/skin_details/rogue.gd's extras) rebuilt by hand on the tall female figure, as a cheeky
# guardian scout: still the Rogue at a glance (emerald green and soft brown leather, a sky-blue scarf, gold trims,
# ivory wraps on her forearms, a hood, belts, pouches and blades), with the whimsy pushed (Ted: "whimsy is just as
# important as beauty"). Her head is tall_rogue_head.gd; the Hooded Rogue (tall_rogue_hooded.gd) is this same body
# with the hood up.
#   - a chaperon: a short emerald capelet over her shoulders, parting at her front below the scarf, its hem cut into
#     feather-tipped dags, each dag's quill and barbs stitched in gold thread, a gold piping round its edges; its hood
#     lying back on her shoulders in soft folds
#     (or, hooded, up over her head, her face framed by its gold-braided rim, its tip flopping back);
#   - a sky-blue scarf wound round her neck over it, knotted at her left with two tails;
#   - an emerald tunic with a gold-edged V neckline and a short skirt cut in the same feather dags, a soft brown leather waist cincher tooled all
#     over with little feathers and laced up the front in gold, a slung hip belt with a gold halo-ring buckle and two
#     pouches, a dagger in a sheath across the small of her back;
#   - ivory linen wraps spiralling round her forearms, fingerless leather gloves;
#   - chocolate leggings, soft brown boots with turned-down tooled cuffs, gold toe caps and laces; a quiver of
#     feather-fletched darts strapped to her left boot, a second dagger in her right boot's cuff (both daggers have
#     halo-ring pommels);
#   - a tuft of white and sky feathers tucked behind her right ear (on the hood's side with it up);
#   - wings (wings()): a swift's, slim and pointed, white with sky-blue tips and gold-streaked coverts, feather by
#     feather, tagged for wing_motion.gd.
# What sways is bone-driven (Sway, a SkeletonModifier3D, as krampus.gd's coat panels): the capelet's front and back
# hang from bones of their own on the chest, the scarf's tails from another, the hood (up) and the ponytail from bones on
# the head; each is a damped spring pushed by gravity and her own motion, and may only swing out from her, never in.
# Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left, the T-pose), skinned by K's Bag; the
# figure is tall_figure.gd's (F), everything over it placed with F's surface helpers and skinned by F's rule.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/tall_rogue_head.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")
const NAME := "TallRogue"
const LABEL := "Rogue"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""

# Colours as seen (the shaders turn them linear). The KayKit Rogue's emerald, leather browns, sky blue and gold.
const PALETTE := {
	"skin": "#f1c6a2",
	"green": "#1b8a55", "green_dark": "#0b3f27", "green_light": "#5cc98f",
	"lining": "#efdcaa",
	"leather": "#8c5532", "leather_dark": "#47271a", "leather_light": "#c98c5c",
	"leggings": "#a0705a",
	"gold": "#f2bd48", "gold_dark": "#8a5512",
	"steel": "#d6dde6",
	"ivory": "#f0e7cf",
	"sky": "#7cc3f3", "sky_dark": "#3b7fbf",
	"wood": "#6a4325",
	"feather": "#fbfaf5",
}

# Part ids (CUSTOM0.w), painted by SHADER
const P_SKIN := 0.0
const P_TUNIC := 1.0       # emerald cloth: the tunic and its sleeves (bare skin past the wrist)
const P_LEATHER := 2.0     # COLOR.rgb its colour; COLOR.a: 1 tooled (round her), 0.8 tooled (round a leg), 0.5 plain
const P_LEGGINGS := 3.0
const P_GOLD := 4.0        # COLOR.a: 1 plain, 0.5 braid
const P_STEEL := 5.0
const P_WRAP := 6.0        # ivory linen strip (UV.y across)
const P_SCARF := 7.0       # sky knit (UV.y along a tail; COLOR.a 1 the ring, 0.5 a tail)
const P_CAPE := 8.0        # emerald wool, cream lining inside; COLOR.a 1 the capelet (UV: dags, rows), 0.5 the hood
const P_FEATHER := 9.0     # a vane (UV.x across -1..1, UV.y along); COLOR.rgb its tip's colour
const P_WOOD := 10.0
const P_HAND := 11.0       # skin, with a fingerless leather glove over the hand
const P_SKIRT := 12.0      # the tunic's skirt (UV: dags, rows)

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	add_as(sk, slot, role, skin_hex, false)


# (the Hooded Rogue's script calls this with hooded = true)
static func add_as(sk: Skeleton3D, slot: String, role: String, skin_hex: String, hooded: bool) -> void:
	_figure()
	_add_as(sk, slot, role, skin_hex, hooded)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


# Her figure (Sara, S5): a D cup; the tunic's V neckline (NECK_V: its point, half width at the top, shape) shows a
# little cleavage between the capelet's fronts, which part below the scarf (CAPE_OPEN).
const NECK_V := [1.674, 0.074, 1.15]


static func _figure() -> void:
	F.use_cup(F.CUP_D)
	F.use_open(NECK_V[0], NECK_V[1], NECK_V[2])


static func _add_as(sk: Skeleton3D, slot: String, role: String, skin_hex: String, hooded: bool) -> void:
	var sway := Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	var one := material(skin, false)
	var two := material(skin, true)
	var remap := func(m: ArrayMesh) -> ArrayMesh: return Sway.remapped(m, sk, sway)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal, hooded, remap)
			if hooded:
				K.put(sk, "Rogue_Hood", remap.call(_hood_mesh()), two)
			else:
				K.put(sk, "Rogue_Cowl", remap.call(_cowl_mesh()), two)
			K.put(sk, "Rogue_Tuft", _tuft_mesh(hooded), two)
			if sway and sk.get_node_or_null("RogueSway") == null:
				var s := Sway.new()
				s.name = "RogueSway"
				s.hooded = hooded
				sk.add_child(s)
		"upper":
			K.put(sk, "Rogue_Body", _body_mesh(), one)
			K.put(sk, "Rogue_Cape", remap.call(_cape_mesh()), two)
			K.put(sk, "Rogue_Scarf", remap.call(_scarf_mesh(hooded)), two)
			K.put(sk, "Rogue_Trims", _trims_mesh(), one)
		"lower":
			K.put(sk, "Rogue_Skirt", _skirt_mesh(), two)
			K.put(sk, "Rogue_Legs", _legs_mesh(), one)
			K.put(sk, "Rogue_Gear", _gear_mesh(), two)


static func hull() -> PackedVector3Array:
	return hull_as(false)


static func hull_as(hooded: bool) -> PackedVector3Array:
	if not hooded:
		return H.hull()
	if _cache.has("hood_hull"):
		return _cache["hood_hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for row: Array in _hood_grid()["rows"]:
		for p: Vector3 in row:
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache["hood_hull"] = out
	return out


# She wears her team's halos (no crown of her own): the golden halo, fitted to her head (or hood).
static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return load("res://scripts/characters.gd")._crown("halo", ROLE, false, hull_pts)


# ================================================================ what sways: bones of its own

# Each swaying piece hangs from a helper bone added to the skeleton (a child of the head or chest, at rest exactly on
# it, so without Sway the piece just follows that bone). Every frame, after the animation and the crouch, Sway turns
# each about its pivot: a damped spring pushed by gravity (the piece hangs the way the world's down is, a share of it:
# it is sewn on) and by her motion (it trails behind as she sets off, swings on as she stops), with a little stir of
# its own while she stands about. Each may only swing out from her (its range), never in through her.
class Sway extends SkeletonModifier3D:
	# [bone, parent, the stand-in bone the meshes are written with, pivot (model space at rest), pitch range, roll range,
	#  stiffness, damping, share of gravity, shove (radians per m/s2), stir]
	# pitch: about her left-right axis (+ swings what hangs below the pivot back); roll: about her front-back axis (+
	# swings it toward her left).
	const BONES := [
		["rogue.hood", "head", "handIK.l", Vector3(0.0, 2.17, -0.02), Vector2(-0.22, 0.06), Vector2(-0.12, 0.12), 60.0, 4.5, 0.35, 0.012, 0.02],
		["rogue.tail", "head", "handIK.r", Vector3(0.0, 2.14, -0.15), Vector2(-0.12, 0.6), Vector2(-0.4, 0.4), 45.0, 3.2, 0.6, 0.03, 0.05],
		["rogue.cape_f", "chest", "heelIK.l", Vector3(0.0, 1.9, 0.05), Vector2(-0.3, 0.0), Vector2(-0.05, 0.05), 80.0, 5.5, 0.45, 0.012, 0.015],
		["rogue.cape_b", "chest", "heelIK.r", Vector3(0.0, 1.9, -0.07), Vector2(0.0, 0.3), Vector2(-0.05, 0.05), 80.0, 5.5, 0.45, 0.012, 0.015],
		["rogue.scarf", "chest", "IK-foot.l", Vector3(0.05, 1.87, 0.1), Vector2(-0.45, 0.0), Vector2(-0.25, 0.25), 50.0, 3.5, 0.6, 0.025, 0.04],
	]

	var hooded := false
	var _b := []                   # [bone index, parent index, pivot in the parent's rest frame]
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
			var parent := sk.find_bone(e[1])
			if parent < 0:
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
			# (after the crouch and anything else that bends her: the rig adds those after the body is built)
			_ordered = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _b.is_empty():
			for e in BONES:
				var bi := sk.find_bone(e[0])
				var pi := sk.find_bone(e[1])
				if bi < 0 or pi < 0:
					return
				_b.append([bi, pi, sk.get_bone_global_rest(pi).affine_inverse() * (e[3] as Vector3)])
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
			# her motion: the pivot's acceleration, in the same frame (smoothed: other players move in steps)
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


# Weights with a share `k` of them moved onto a helper bone (by its stand-in).
static func _with_sway(w: Dictionary, bone: String, k: float) -> Dictionary:
	if k <= 0.0:
		return w
	var out := {}
	for key in w:
		out[key] = float(w[key]) * (1.0 - k)
	out[_standin(bone)] = float(out.get(_standin(bone), 0.0)) + k
	return F._top4(out)


# ================================================================ small tools

# The figure's torso and arms (no hands, head or legs) as triangles, for laying the capelet and the scarf on her.
static func _body_tm() -> TriangleMesh:
	if _cache.has("body_tm"):
		return _cache["body_tm"]
	var tm := TriangleMesh.new()
	tm.create_from_faces(_body_faces())
	_cache["body_tm"] = tm
	return tm


static func _body_faces() -> PackedVector3Array:
	if _cache.has("body_faces"):
		return _cache["body_faces"]
	var b := K.Bag.new()
	b.use(["chest"])
	F.torso(b, 48, 1.0)
	for side: float in [-1.0, 1.0]:
		F.arm_tube(b, side, F.ARM_X0, 0.985, 0.0, 20, false)
	_cache["body_faces"] = b.faces()
	return _cache["body_faces"]


static func _tm_of(faces: PackedVector3Array) -> TriangleMesh:
	var tm := TriangleMesh.new()
	tm.create_from_faces(faces)
	return tm


# Where the segment from `from` to `to` first meets tm: [point, normal facing `from`] or [].
static func _hit(tm: TriangleMesh, from: Vector3, to: Vector3) -> Array:
	var r := tm.intersect_segment(from, to)
	if r.is_empty():
		return []
	var n: Vector3 = (r["normal"] as Vector3).normalized()
	if n.dot(from - (r["position"] as Vector3)) < 0.0:
		n = -n
	return [r["position"], n]


# A feather's tab: 0 between two dags, 1 at a dag's tip (f: 0..1 across one dag).
static func _dag(f: float) -> float:
	var u := 2.0 * fposmod(f, 1.0) - 1.0
	return pow(maxf(1.0 - u * u, 0.0), 0.55)


# One feather (a vane round its quill): from `root` along `dir`, `len` long, `wid` wide, its flat side facing `nrm`;
# curled a little back toward `nrm`. UV = (across -1..1, along 0..1); COLOR = the tip's tint.
static func _feather(b, root: Vector3, dir: Vector3, nrm: Vector3, len: float, wid: float, tint: Color) -> void:
	var d := dir.normalized()
	var side := d.cross(nrm).normalized()
	var up := side.cross(d).normalized()
	b.group()
	b.paint(tint, P_FEATHER)
	var n := 8
	var rows := []
	var uvs := []
	for i in n + 1:
		var t := float(i) / n
		var c := root + d * len * t + up * len * 0.12 * t * t
		var w := wid * (0.35 + 0.65 * smoothstep(0.0, 0.25, t)) * (1.0 - 0.15 * t)
		var row := []
		var ur := []
		for v: float in [-1.0, 0.0, 1.0]:
			row.append(c + side * w * v - up * 0.0015 * (1.0 - absf(v)))
			ur.append(Vector2(v, t))
		rows.append(row)
		uvs.append(ur)
	b.grid(rows, func(_p: Vector3) -> Vector3: return up, false, uvs)


# A ring round c in the plane facing nrm: radius R, wire r.
static func _torus(b, c: Vector3, nrm: Vector3, R: float, r: float, n := 16, m := 6) -> void:
	var nn := nrm.normalized()
	var xa := nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized()
	var ya := nn.cross(xa)
	var rows := []
	for i in n + 1:
		var a := TAU * float(i % n) / n
		var q := c + (xa * cos(a) + ya * sin(a)) * R
		var d := (q - c).normalized()
		var row := []
		for j in m:
			var bb := TAU * float(j) / m
			row.append(q + d * cos(bb) * r + nn * sin(bb) * r)
		rows.append(row)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3:
		var f := p - c
		var fp := f - nn * f.dot(nn)
		return p - (c + fp.normalized() * R), true)


# A lathe round `axis` through c: prof = [[r, h], ...] from the bottom middle out and up.
static func _lathe(b, c: Vector3, axis: Vector3, prof: Array, segs: int) -> void:
	var ax := axis.normalized()
	var xa := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	var ya := ax.cross(xa)
	var rings := []
	for e in prof:
		var ring := []
		for j in segs:
			var a := TAU * j / segs
			ring.append(c + ax * float(e[1]) + (xa * cos(a) + ya * sin(a)) * float(e[0]))
		rings.append(ring)
	b.group()
	b.tube(rings, true)


# A dagger with a halo-ring pommel, built along `dir` from its guard at `at` (the blade the other way), the flat of
# the blade facing `flat`. Gold guard and ring, a leather-wrapped grip, a steel blade (only if `blade`).
static func _dagger(b, at: Vector3, dir: Vector3, flat: Vector3, blade: bool, k := 1.0) -> void:
	var d := dir.normalized()
	var fl := (flat - d * flat.dot(d)).normalized()
	var sd := d.cross(fl).normalized()
	# the guard: a short bar with little curled wing-tips at its ends
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	var gp := []
	for i in 9:
		var u := float(i) / 8.0 * 2.0 - 1.0
		gp.append(at + sd * u * 0.034 * k + d * 0.006 * k * u * u * u * u)
	b.group()
	b.round_tube(gp, fl, 6, func(t: float) -> float: return 0.0055 * k * (1.0 - 0.35 * pow(absf(2.0 * t - 1.0), 3.0)))
	# the grip: leather wrapped (ridged)
	b.paint(Color(PALETTE["leather_dark"], 0.5), P_LEATHER)
	var prof := [[0.0, 0.0]]
	for j in 11:
		prof.append([(0.0075 if j % 2 == 0 else 0.0088) * k, (0.006 + 0.06 * float(j) / 10.0) * k])
	prof.append([0.0, 0.068 * k])
	_lathe(b, at, d, prof, 7)
	# the pommel: a neck, then a little halo: a gold ring standing on the grip's end, a tiny star in it
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	_lathe(b, at + d * 0.064 * k, d, [[0.0, 0.0], [0.0075 * k, 0.0], [0.0055 * k, 0.008 * k], [0.0, 0.01 * k]], 7)
	var rc := at + d * (0.085 * k)
	_torus(b, rc, sd, 0.016 * k, 0.0035 * k, 18, 6)
	b.group()
	b.blob(rc, 4, 8, func(q: Vector3) -> Vector3:
		var a := atan2(q.dot(d), q.dot(fl))
		var star := 0.45 + 0.55 * pow(0.5 + 0.5 * cos(a * 5.0), 2.0)
		return (fl * q.dot(fl) + d * q.dot(d)) * 0.009 * k * star * sqrt(maxf(1.0 - q.dot(sd) * q.dot(sd), 0.0)) + sd * q.dot(sd) * 0.0025 * k)
	if blade:
		b.paint(Color(PALETTE["steel"]), P_STEEL)
		var rows := []
		for i in 9:
			var t := float(i) / 8.0
			var hw := 0.013 * k * (1.0 - pow(t, 2.2)) + 0.0004
			var th := 0.0035 * k * (1.0 - 0.7 * t)
			var c := at - d * (0.004 + 0.14 * t) * k
			rows.append([c - sd * hw, c + fl * th, c + sd * hw, c - fl * th])
		b.group()
		b.tube(rows, true)


# ================================================================ weights

# The skirt's (and the belt's) weights, from the height and the angle round her only (lightkeeper.gd's _skirt_w): the
# trunk at the top easing onto the thighs lower down, in front nearly all of the nearer thigh (a thigh lifted by a
# stride, the run or the Throw comes straight through), a little less behind. Round her hips (side 0) left and right
# blend softly across her front and back middles, so the band and the belt stretch instead of tearing; a panel below
# the belt (side 1 her left, -1 her right) goes wholly with its own thigh a few centimetres down (the slits open).
static func _skirt_w(p: Vector3, side := 0.0) -> Dictionary:
	var th := atan2(p.x, p.z + 0.015)
	var c := cos(th)
	var y := p.y
	var hips := smoothstep(1.33, 1.2, y)
	var chest := smoothstep(1.5, 1.64, y)
	var spine := maxf(1.0 - hips - chest, 0.0)
	var leg := maxf(smoothstep(1.2, 0.35, y) * 0.6, 0.33 * smoothstep(1.2, 1.08, y))
	var front := smoothstep(-0.15, 0.6, c) * smoothstep(1.38, 1.1, y)
	leg = lerpf(leg, 0.94, front)
	leg *= lerpf(1.0, 0.8, smoothstep(-0.3, -0.8, c))
	var sl := smoothstep(-0.3, 0.3, sin(th))
	if side != 0.0:
		var yb := _belt_y(th)
		sl = lerpf(sl, 1.0 if side > 0.0 else 0.0, smoothstep(yb - 0.02, yb - 0.12, y))
	var out := {}
	if hips > 0.0:
		out["hips"] = hips * (1.0 - leg)
	if spine > 0.0:
		out["spine"] = spine * (1.0 - leg)
	if chest > 0.0:
		out["chest"] = chest * (1.0 - leg)
	if leg > 0.0:
		if sl > 0.0:
			out["upperleg.l"] = leg * sl
		if sl < 1.0:
			out["upperleg.r"] = leg * (1.0 - sl)
	return F._top4(out)


# The capelet's: the figure's own rule (so over the shoulders it moves exactly as the skin under it), the hem of its
# front and back (between the arms) handed more and more to the front and back panels' bones going down.
static func _cape_w(p: Vector3) -> Dictionary:
	var w: Dictionary = F.body_weights(p)
	var k := smoothstep(1.86, 1.7, p.y) * (1.0 - smoothstep(0.1, 0.19, absf(p.x))) * 0.85
	return _with_sway(w, "rogue.cape_f" if p.z > 0.0 else "rogue.cape_b", k)


# ================================================================ the capelet

const CAPE_C := Vector3(0.0, 1.79, -0.01)   # the centre its rays are cast from
const DAGS := 12                           # feather dags round its hem
const CAPE_COLS := 84
const CAPE_ROWS := 15
const CAPE_TOP := 1.06                     # the collar: radians up from level (round her neck)


# The hem's elevation (radians, from CAPE_C) at phi (0 her front, PI / 2 her left): down over her chest and back, up
# over her shoulders, the feather dags cut into it.
static func _cape_hem(phi: float) -> float:
	var s := absf(sin(phi))
	var side := smoothstep(0.5, 0.95, s)
	var e := lerpf(-0.56, 0.16, side) - 0.12 * smoothstep(0.0, -1.0, cos(phi))
	return e - lerpf(0.22, 0.1, side) * _dag(phi / TAU * DAGS + 0.5)


# It parts at her front below the scarf (Sara, S5: so the tunic's neckline shows): column j of row t (0 the collar, 1 the
# hem) sits at _cape_phi, from one front edge round her back to the other, the gap widening from CAPE_OPEN.x at the
# collar (under the scarf) to CAPE_OPEN.y at the hem.
const CAPE_OPEN := Vector2(0.27, 0.56)


static func _cape_open(t: float) -> float:
	return lerpf(CAPE_OPEN.x, CAPE_OPEN.y, pow(t, 0.8))


static func _cape_phi(j: float, t: float) -> float:
	var o := _cape_open(t)
	return o + (TAU - 2.0 * o) * j / CAPE_COLS


# The capelet's points: rows from the collar to the hem, CAPE_COLS + 1 columns round her (front edge to front edge), laid
# on the figure: each a ray from CAPE_C, cast in from outside onto her torso and arms, then stood off her along the
# surface's normal and smoothed (stiff wool bridges her hollows), never nearer her than CLEAR.
const CAPE_CLEAR := 0.011
static func _cape_grid() -> Dictionary:
	if _cache.has("cape_grid"):
		return _cache["cape_grid"]
	var tm := _body_tm()
	var rows := []
	var hits := []
	var nrms := []
	for i in CAPE_ROWS + 1:
		rows.append([])
		hits.append([])
		nrms.append([])
	for j in CAPE_COLS + 1:
		var lastp := Vector3.ZERO
		var lastn := Vector3.UP
		for i in CAPE_ROWS + 1:
			var t := float(i) / CAPE_ROWS
			var phi := _cape_phi(j, t)
			var e1 := _cape_hem(phi)
			var e := lerpf(CAPE_TOP, e1, pow(t, 0.9))
			var d := Vector3(sin(phi) * cos(e), sin(e), cos(phi) * cos(e))
			var h := _hit(tm, CAPE_C + d * 0.75, CAPE_C)
			var p: Vector3 = h[0] if not h.is_empty() else lastp
			var n: Vector3 = h[1] if not h.is_empty() else lastn
			lastp = p
			lastn = n
			hits[i].append(p)
			nrms[i].append(n)
			# (further off her toward the hem: it flares a little)
			var off := 0.013 + 0.008 * t + 0.014 * t * t
			rows[i].append(p + n * off)
	# smoothed (the two front edges, where it parts, each kept to its own side)
	for it in 4:
		var sm := []
		for i in rows.size():
			var row := []
			for j in CAPE_COLS + 1:
				var jl := maxi(j - 1, 0)
				var jr := mini(j + 1, CAPE_COLS)
				var q: Vector3 = rows[i][j] * 2.0 + rows[i][jl] + rows[i][jr]
				var cnt := 4.0
				if i > 0 and i < rows.size() - 1:
					q += (rows[i - 1][j] as Vector3) + (rows[i + 1][j] as Vector3)
					cnt += 2.0
				row.append(q / cnt)
			sm.append(row)
		rows = sm
	# never nearer her than CAPE_CLEAR along the surface's normal
	for i in rows.size():
		for j in CAPE_COLS + 1:
			var hp: Vector3 = hits[i][j]
			var n: Vector3 = nrms[i][j]
			var p: Vector3 = rows[i][j]
			var d := (p - hp).dot(n)
			var need := CAPE_CLEAR + 0.006 * float(i) / CAPE_ROWS
			if d < need:
				rows[i][j] = p + n * (need - d)
	_cache["cape_grid"] = {"rows": rows}
	return _cache["cape_grid"]


static func _cape_faces() -> PackedVector3Array:
	if _cache.has("cape_faces"):
		return _cache["cape_faces"]
	var rows: Array = _cape_grid()["rows"]
	var out := PackedVector3Array()
	for i in rows.size() - 1:
		for j in CAPE_COLS:
			var a: Vector3 = rows[i][j]
			var bb: Vector3 = rows[i][j + 1]
			var c: Vector3 = rows[i + 1][j + 1]
			var d: Vector3 = rows[i + 1][j]
			out.append_array([a, bb, c, a, c, d])
	_cache["cape_faces"] = out
	return out


static func _cape_mesh() -> ArrayMesh:
	if _cache.has("cape"):
		return _cache["cape"]
	var rows: Array = _cape_grid()["rows"]
	var b := K.Bag.new()
	b.use(_cape_w)
	b.paint(Color(1, 1, 1, 1), P_CAPE)
	var uvs := []
	for i in rows.size():
		var ur := []
		for j in CAPE_COLS + 1:
			ur.append(Vector2(_cape_phi(j, float(i) / CAPE_ROWS) / TAU * DAGS + 0.5, float(i) / CAPE_ROWS))
		uvs.append(ur)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - CAPE_C, false, uvs)
	# gold piping round the hem and the collar, and down the two front edges
	b.paint(Color(PALETTE["gold"], 0.5), P_GOLD)
	for j: int in [0, CAPE_COLS]:
		var path := []
		for i in rows.size():
			var p: Vector3 = rows[i][j]
			path.append(p + (p - CAPE_C).normalized() * 0.0015)
		b.group()
		b.round_tube(path, Vector3.UP, 4, func(_t: float) -> float: return 0.0034, true)
	for i: int in [0, rows.size() - 1]:
		var path := []
		for j in CAPE_COLS + 1:
			var p: Vector3 = rows[i][j]
			path.append(p + (p - CAPE_C).normalized() * 0.0015)
		b.group()
		b.round_tube(path, Vector3.UP, 4, func(_t: float) -> float: return 0.0034 if i > 0 else 0.0042, true)
	_cache["cape"] = b.commit()
	return _cache["cape"]


# The capelet's surface at angle phi and height y: [point, outward normal] (the column nearest phi, its rows searched).
static func _cape_at(phi: float, y: float) -> Array:
	var rows: Array = _cape_grid()["rows"]
	var col := []
	var j0 := 0
	var j1 := 1
	for i in rows.size():
		var o := _cape_open(float(i) / CAPE_ROWS)
		var f := clampf((fposmod(phi, TAU) - o) / (TAU - 2.0 * o), 0.0, 0.99999) * CAPE_COLS
		j0 = int(f)
		j1 = j0 + 1
		col.append((rows[i][j0] as Vector3).lerp(rows[i][j1], f - floorf(f)))
	var best: Vector3 = col[0]
	var bi := 0
	for i in col.size() - 1:
		var a: Vector3 = col[i]
		var c: Vector3 = col[i + 1]
		if (a.y - y) * (c.y - y) <= 0.0 and absf(a.y - c.y) > 1e-6:
			best = a.lerp(c, (y - a.y) / (c.y - a.y))
			bi = i
			break
		if absf(c.y - y) < absf(best.y - y):
			best = c
			bi = i + 1
	var i0 := clampi(bi, 0, col.size() - 2)
	var down := ((col[i0 + 1] as Vector3) - (col[i0] as Vector3)).normalized()
	var round := ((rows[i0][j1] as Vector3) - (rows[i0][j0] as Vector3)).normalized()
	var n := round.cross(down).normalized()
	if n.dot(best - CAPE_C) < 0.0:
		n = -n
	return [best, n]


# ================================================================ the hood, up (Hooded Rogue)

# Fitted round her head in horizontal slices: each ring a ray cast in toward the head's axis at that height from
# outside (onto her face, ears and hair, her neck and the capelet's collar), stood off it by the hood's ease. Round
# her face the rings are open (the opening, OPEN_*), so her face is framed, never covered; above her hair they close
# over into a soft dome whose back is drawn out into a floppy point.
const HOOD_Y0 := 1.905
const HOOD_COLS := 56
const OPEN_C := 2.06            # the opening's middle height
const OPEN_UP := 0.185          # its reach up (over her fringe, so the rim lies on her hair, not behind it)
const OPEN_DN := 0.175          # (past the hood's bottom: it is open down the front to the scarf)
const OPEN_A := 1.28            # its half angle at the middle (radians round from her front)


static func _open_a(y: float) -> float:
	var u := (y - OPEN_C) / (OPEN_UP if y > OPEN_C else OPEN_DN)
	if absf(u) >= 1.0:
		return 0.0
	return OPEN_A * pow(1.0 - u * u, 0.5)


static func _hood_grid() -> Dictionary:
	if _cache.has("hood_grid"):
		return _cache["hood_grid"]
	var faces := H.surface_faces(true)
	faces.append_array(_cape_faces())
	var tm := _tm_of(faces)
	var top_y := H.crown_top().y
	var ys := []
	var y := HOOD_Y0
	while y < top_y - 0.012:
		ys.append(y)
		y += 0.011 if y < 2.2 else 0.009
	var cut := ys.size()
	# the dome over the top
	var y_cut: float = ys[-1]
	var y_peak := top_y + 0.04
	for k in range(1, 9):
		ys.append(lerpf(y_cut, y_peak, float(k) / 8.0))
	var rows := []
	var hitr := []
	for i in ys.size():
		var yy: float = ys[i]
		var zc := lerpf(-0.004, H.HEAD_C.z, smoothstep(1.93, 2.02, minf(yy, y_cut)))
		var ax := Vector3(0.0, minf(yy, y_cut), zc)
		var oa := _open_a(yy)
		var row := []
		var hr := []
		for j in HOOD_COLS + 1:
			var phi := lerpf(oa, TAU - oa, float(j) / HOOD_COLS)
			var d := Vector3(sin(phi), 0.0, cos(phi))
			var r0 := 0.05
			var h := _hit(tm, ax + d * 0.45, ax)
			if not h.is_empty():
				r0 = ((h[0] as Vector3) - ax).length()
			var back := smoothstep(0.2, -0.9, cos(phi))
			var ease := 0.014 + 0.01 * back * smoothstep(1.95, 2.1, yy) + 0.006 * smoothstep(2.15, 2.25, yy)
			hr.append(r0)
			row.append(r0 + ease)
		rows.append(row)
		hitr.append(hr)
	# smoothed round and up (a soft hood, not every lock of hair under it), never nearer than its least ease
	for it in 5:
		var sm := []
		for i in rows.size():
			var row := []
			for j in HOOD_COLS + 1:
				var c: float = rows[i][j]
				var s := c * 2.0
				var cnt := 2.0
				if j > 0:
					s += float(rows[i][j - 1])
					cnt += 1.0
				if j < HOOD_COLS:
					s += float(rows[i][j + 1])
					cnt += 1.0
				if i > 0 and i < cut - 1:
					s += float(rows[i - 1][j]) + float(rows[i + 1][j])
					cnt += 2.0
				row.append(s / cnt)
			sm.append(row)
		rows = sm
	# (against the nearest hits round each point too: an ear is thinner than the gap between two rays)
	for i in cut:
		for j in HOOD_COLS + 1:
			var near := 0.0
			for di in range(-1, 2):
				for dj in range(-1, 2):
					var ii := clampi(i + di, 0, cut - 1)
					var jj := clampi(j + dj, 0, HOOD_COLS)
					near = maxf(near, float(hitr[ii][jj]))
			rows[i][j] = maxf(float(rows[i][j]), near + 0.012)
	# into points; the dome's radii shrink to its peak, which leans back
	var pts := []
	var r_cut: Array = rows[cut - 1]
	for i in ys.size():
		var yy: float = ys[i]
		var s := clampf((yy - y_cut) / (y_peak - y_cut), 0.0, 1.0)
		var zc := lerpf(-0.004, H.HEAD_C.z, smoothstep(1.93, 2.02, minf(yy, y_cut))) - 0.03 * s * s
		var oa := _open_a(yy)
		var row := []
		for j in HOOD_COLS + 1:
			var phi := lerpf(oa, TAU - oa, float(j) / HOOD_COLS)
			var r: float = rows[i][j] if i < cut else float(r_cut[j]) * sqrt(maxf(1.0 - s * s, 0.0))
			row.append(Vector3(sin(phi) * r, yy, zc + cos(phi) * r))
		pts.append(row)
	# the floppy point: the back of the dome drawn out back and down, smoothly (a pull that fades with distance)
	var anchor := Vector3(0.0, y_peak - 0.035, H.HEAD_C.z - 0.095)
	var tip := anchor + Vector3(0.0, -0.02, -0.035)
	for i in pts.size():
		for j in HOOD_COLS + 1:
			var p: Vector3 = pts[i][j]
			var w := exp(-p.distance_squared_to(anchor) / (0.075 * 0.075))
			pts[i][j] = p + (tip - anchor) * w
	_cache["hood_grid"] = {"rows": pts, "ys": ys}
	return _cache["hood_grid"]


static func _hood_w(p: Vector3) -> Dictionary:
	var w := K.auto_weights(p, ["chest", "head"])
	var k := 0.6 * smoothstep(-0.02, -0.15, p.z - H.HEAD_C.z) * smoothstep(2.0, 2.22, p.y)
	k = maxf(k, smoothstep(-0.14, -0.22, p.z) * smoothstep(2.05, 2.15, p.y))   # (its floppy point)
	return _with_sway(w, "rogue.hood", clampf(k, 0.0, 1.0))


static func _hood_mesh() -> ArrayMesh:
	if _cache.has("hood"):
		return _cache["hood"]
	var g := _hood_grid()
	var rows: Array = g["rows"]
	var ys: Array = g["ys"]
	var b := K.Bag.new()
	b.use(_hood_w)
	b.paint(Color(1, 1, 1, 0.5), P_CAPE)
	var uvs := []
	for i in rows.size():
		var ur := []
		for j in HOOD_COLS + 1:
			ur.append(Vector2(float(j) / HOOD_COLS, float(ys[i])))
		uvs.append(ur)
	var hc := Vector3(0.0, 2.08, -0.01)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - hc, false, uvs)
	# the rim round her face: a rolled edge in gold braid
	var rim := []
	for i in rows.size():
		if _open_a(float(ys[i])) > 0.0:
			rim.append(rows[i][0])
	var right := []
	for i in rows.size():
		if _open_a(float(ys[i])) > 0.0:
			right.append(rows[i][HOOD_COLS])
	right.reverse()
	rim.append_array(right.slice(1))
	# (its two ends carried on down under the scarf, so they never show as loose ends)
	var e0: Vector3 = rim[0]
	var e1: Vector3 = rim[rim.size() - 1]
	rim.push_front(e0 + Vector3(0.0, -0.03, -0.004))
	rim.push_back(e1 + Vector3(0.0, -0.03, -0.004))
	# (smoothed, as Taubin does it so the turn over her brow doesn't shrink: the edge steps a little where a lock of hair
	# pushed a ring out)
	for it in 12:
		var lam := 0.5 if it % 2 == 0 else -0.53
		var sm := [rim[0]]
		for q in range(1, rim.size() - 1):
			var p: Vector3 = rim[q]
			sm.append(p + (((rim[q - 1] as Vector3) + (rim[q + 1] as Vector3)) * 0.5 - p) * lam)
		sm.append(rim[rim.size() - 1])
		rim = sm
	b.paint(Color(PALETTE["gold"], 0.5), P_GOLD)
	b.group()
	b.round_tube(K.spline(rim, 100), Vector3.FORWARD, 6, func(_t: float) -> float: return 0.0048, true)
	_hood_tip(b, rows, ys)
	_cache["hood"] = b.commit()
	return _cache["hood"]


# The hood's point: a soft cone growing out of the back of its crown, flopping back and down behind her head (on the
# hood's own bone: it swings), a gold bead and a little tassel of feathers at its end.
static func _hood_tip(b, rows: Array, ys: Array) -> void:
	# where it starts: the back of the hood, a little under its top
	var top_i := ys.size() - 4
	var back: Vector3 = rows[top_i][HOOD_COLS / 2]
	var root := back + Vector3(0.0, -0.025, 0.035)
	var pts := [root, back + Vector3(0.0, -0.006, -0.035), back + Vector3(0.006, -0.03, -0.085), back + Vector3(0.016, -0.09, -0.108),
			back + Vector3(0.026, -0.15, -0.1)]
	var path := K.spline(pts, 18)
	var n := path.size()
	b.paint(Color(1, 1, 1, 0.5), P_CAPE)
	b.group()
	b.round_tube(path, Vector3.UP, 12, func(t: float) -> float: return lerpf(0.042, 0.007, pow(t, 0.7)) * (1.0 + 0.06 * sin(t * 9.0)), true)
	var e: Vector3 = path[n - 1]
	var tg: Vector3 = (e - (path[n - 3] as Vector3)).normalized()
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	b.group()
	b.blob(e + tg * 0.004, 4, 8, func(q: Vector3) -> Vector3: return q * 0.0085)
	var nrm := tg.cross(Vector3.RIGHT).normalized()
	for k in 3:
		var a := -0.45 + 0.45 * k
		var d := (tg + Vector3.RIGHT * sin(a) * 0.5 + Vector3.BACK * -0.1).normalized()
		_feather(b, e + tg * 0.008, d, nrm, 0.05 - 0.008 * absf(a), 0.012, Color(PALETTE["sky"]) if k == 1 else Color(PALETTE["gold"]))


# ================================================================ the hood, down (the Rogue): a cowl on her back

# The hood lying back: its opening round the back of her neck, the rest of it in a soft bag down her upper back over
# the capelet, its point flopped down at the bottom. Laid on the capelet (_cape_at) and stood off it.
static func _cowl_w(p: Vector3) -> Dictionary:
	var w: Dictionary = _cape_w(p)
	return w


static func _cowl_mesh() -> ArrayMesh:
	if _cache.has("cowl"):
		return _cache["cowl"]
	var b := K.Bag.new()
	b.use(_cowl_w)
	b.paint(Color(1, 1, 1, 0.5), P_CAPE)
	var nr := 16
	var nc := 28
	var rows := []
	var uvs := []
	for i in nr + 1:
		var v := float(i) / nr
		var row := []
		var ur := []
		for j in nc + 1:
			var u := float(j) / nc * 2.0 - 1.0
			var half := lerpf(1.32, 0.34, pow(v, 0.85))
			var phi := PI + u * half
			var yy := lerpf(1.935, 1.735, v) - 0.03 * (1.0 - u * u) * sin(PI * minf(v * 1.6, 1.0)) * (1.0 - v)
			var at := _cape_at(phi, yy)
			var bulge := 0.006 + 0.034 * sin(PI * minf(v * 1.15, 1.0)) * sqrt(maxf(1.0 - u * u, 0.0)) + 0.012 * (1.0 - v) * (1.0 - u * u)
			# a couple of soft folds running down it
			bulge += 0.004 * sin(u * 5.0 + 0.6) * sin(PI * v)
			row.append((at[0] as Vector3) + (at[1] as Vector3) * bulge)
			ur.append(Vector2(u, v))
		rows.append(row)
		uvs.append(ur)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - Vector3(0.0, 1.8, 0.05), false, uvs)
	# its rim (the face opening, now lying round her neck): gold braid
	b.paint(Color(PALETTE["gold"], 0.5), P_GOLD)
	b.group()
	var rim := []
	for p: Vector3 in rows[0]:
		rim.append(p + Vector3(0, 0.002, 0))
	b.round_tube(rim, Vector3.UP, 6, func(_t: float) -> float: return 0.0048, true)
	# down the sides, where it meets the capelet
	for j: int in [0, nc]:
		var side := []
		for i in nr + 1:
			side.append(rows[i][j])
		b.group()
		b.round_tube(side, Vector3.BACK, 5, func(_t: float) -> float: return 0.004, true)
	# the point, flopped down at the bottom, a gold feather tassel on it
	b.paint(Color(1, 1, 1, 0.5), P_CAPE)
	var bot: Vector3 = rows[nr][nc / 2]
	var bn: Vector3 = _cape_at(PI, bot.y)[1]
	var path := K.spline([bot + Vector3(0, 0.03, 0) - bn * 0.01, bot + bn * 0.006, bot + Vector3(0, -0.04, 0) + bn * 0.022, bot + Vector3(0.004, -0.075, 0) + bn * 0.024], 12)
	b.group()
	b.round_tube(path, Vector3.UP, 10, func(t: float) -> float: return lerpf(0.03, 0.004, pow(t, 0.8)), true)
	var e: Vector3 = path[path.size() - 1]
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	b.group()
	b.blob(e, 4, 8, func(q: Vector3) -> Vector3: return q * 0.0065)
	for k in 3:
		var a := -0.5 + 0.5 * k
		_feather(b, e + Vector3(0, -0.004, 0), Vector3(sin(a) * 0.4, -1.0, 0.15), bn, 0.045 - 0.006 * absf(a), 0.011, Color(PALETTE["sky"]) if k == 1 else Color(PALETTE["gold"]))
	_cache["cowl"] = b.commit()
	return _cache["cowl"]


# ================================================================ the scarf

# Wound round her neck over the capelet's collar (and over the hood's, hood up): soft knitted cloth. A flat band in two
# turns, the inner one's top edge folded over (a rolled collar), the outer lying lower in front; tied at her left in a
# knot with two little loops (a wrap of the band round the middle); two flat tails with a soft crease down them hang
# over the capelet (they sway on their own bone) and end in fringe. Every piece carries knit UVs in metres (UV.x across
# the cloth, UV.y along it) for the shader's ribs and stitches; a tail's UV2.x runs 0..1 down it (its pale stripes).
const KNOT_PHI := 0.72


static func _scarf_w(p: Vector3) -> Dictionary:
	var w := {"chest": 1.0}
	var k := smoothstep(1.86, 1.66, p.y) * smoothstep(0.0, 0.08, p.z)
	return _with_sway(w, "rogue.scarf", k)


# Rings (each a closed loop of the same size) into a tube, then its UVs set to knit metres: uvs[i][j].
static func _knit_tube(b, rings: Array, uvs: Array, uv2s: Array, caps: bool) -> void:
	var base: int = b.v.size()
	var n: int = rings[0].size()
	b.tube(rings, caps, uv2s)
	for i in rings.size():
		for j in n:
			b.uv[base + i * n + j] = uvs[i][j]


# A flat strip's section (closed, `n` points): `w` half across, `th` half thick, its middle dipping by `crease` (a soft
# fold down it). Returns [x across, y through] pairs and the across distance of each point (for the knit UV).
static func _strip_sec(n: int, w: float, th: float, crease: float) -> Array:
	var out := []
	for j in n:
		var a := TAU * j / n
		var x := cos(a) * w
		var y := sin(a) * th - crease * (1.0 - absf(cos(a)))
		out.append(Vector2(x, y))
	return out


static func _scarf_mesh(hooded: bool) -> ArrayMesh:
	var key := "scarf_%s" % hooded
	if _cache.has(key):
		return _cache[key]
	var faces := _cape_faces()
	if hooded:
		var rows: Array = _hood_grid()["rows"]
		for i in mini(rows.size() - 1, 8):
			for j in HOOD_COLS:
				faces.append_array([rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i][j], rows[i + 1][j + 1], rows[i + 1][j]])
	var tm := _tm_of(faces)
	# (the tails lie on the capelet and, below its hem, on her)
	var all := faces.duplicate()
	all.append_array(_body_faces())
	var tm2 := _tm_of(all)
	var b := K.Bag.new()
	b.use(_scarf_w)
	b.paint(Color(1, 1, 1, 1), P_SCARF)
	# ---- the band: two turns of flat cloth wrapped round her neck, each a cone from the neck (or the hood) at its top
	# edge down onto the capelet's collar at its bottom (each ring a section across the band; the last ring is the first:
	# no seam). Where it lies is found by rays in at its bottom and top edges, then eased round her (the widest nearby
	# taken, then averaged), so it never kinks where a ray found a fold.
	var nfaces := faces.duplicate()
	nfaces.append_array(H.surface_faces(hooded))
	var tmn := _tm_of(nfaces)
	var segs := 36
	var sn := 8
	var ys := []
	var rr := [[], []]     # [bottom edge radii, top edge radii] round her
	for s in segs:
		var phi := TAU * s / segs
		# (high enough in front to cover the hood's lower edge and the ends of its rim)
		var yy := 1.907 + 0.016 * cos(phi - PI)
		ys.append(yy)
		var d := Vector3(sin(phi), 0.0, cos(phi))
		for e in 2:
			var a2 := Vector3(0.0, yy + (-0.016 if e == 0 else 0.019), -0.004)
			var h := _hit(tmn, a2 + d * 0.2, a2)
			rr[e].append(((h[0] as Vector3) - a2).length() if not h.is_empty() else 0.07)
	for e in 2:
		var raw: Array = rr[e]
		var cur := []
		for s in segs:
			var m := 0.0
			for o in range(-2, 3):
				m = maxf(m, float(raw[(s + o + segs) % segs]))
			cur.append(m)
		for it in 4:
			var nx := []
			for s in segs:
				nx.append((float(cur[(s - 1 + segs) % segs]) + 2.0 * float(cur[s]) + float(cur[(s + 1) % segs])) * 0.25)
			cur = nx
		for s in segs:
			cur[s] = maxf(float(cur[s]), float(raw[s]))
		rr[e] = cur
	for turn in 2:
		var rings := []
		var uvs := []
		for s in segs + 1:
			var si := s % segs
			var phi := TAU * si / segs
			var front := 0.5 + 0.5 * cos(phi)
			var d := Vector3(sin(phi), 0.0, cos(phi))
			# the outer turn a little lower in front and further out
			var y0: float = float(ys[si]) - (0.004 * front if turn == 1 else 0.0)
			var gap := 0.0055 + 0.0105 * turn
			var rb: float = float(rr[0][si]) + gap
			# (standing up round her neck, not lying down the collar's slope: never more than 6 mm further in at the top)
			var rt: float = maxf(float(rr[1][si]), float(rr[0][si]) - 0.006) + gap
			# bunched a little round her (soft, never even)
			var bunch := 1.0 + 0.12 * sin(phi * 3.0 + 1.3 * turn) + 0.05 * sin(phi * 7.0 + turn)
			var hh := (0.02 if turn == 0 else 0.018) * bunch
			var th := 0.004
			var ring := []
			var ur := []
			for j in sn:
				var a := TAU * j / sn
				var u := sin(a)                        # -1 bottom .. 1 top edge
				var rad := lerpf(rb, rt, (u + 1.0) * 0.5) + th
				var outv := cos(a) * th * (1.0 + (0.7 if turn == 0 else 0.3) * smoothstep(0.4, 1.0, u))
				# its top edge folded over and out a little, the middle bowed out a touch
				outv += (0.0045 if turn == 0 else 0.002) * smoothstep(0.45, 1.0, u) + 0.002 * (1.0 - u * u)
				ring.append(Vector3(0.0, y0 + u * hh, -0.004) + d * (rad + outv))
				ur.append(Vector2((u + 1.0) * hh + (0.004 if cos(a) < 0.0 else 0.0), (TAU * s / segs) * (rb + 0.01)))
			rings.append(ring)
			uvs.append(ur)
		b.group()
		_knit_tube(b, rings, uvs, [], false)
	# ---- the knot, at her left front on the outer turn: the band wrapped round its middle, and two little loops
	# (sat on the outer turn's face, a little under its middle, facing out and a touch up)
	var ksi := roundi(KNOT_PHI / TAU * segs)
	var kphi := TAU * ksi / segs
	var kd := Vector3(sin(kphi), 0.0, cos(kphi))
	var ky: float = float(ys[ksi]) - 0.004 * (0.5 + 0.5 * cos(kphi)) - 0.006
	var kn := (kd + Vector3.UP * 0.2).normalized()
	var kc := Vector3(0.0, ky, -0.004) + kd * ((float(rr[0][ksi]) + float(rr[1][ksi])) * 0.5 + 0.037)
	var kup := (Vector3.UP - kn * kn.dot(Vector3.UP)).normalized()
	var ksd := kup.cross(kn).normalized()
	# the wrap: a short soft roll across, its ends rounded under the loops
	var wr := []
	var wu := []
	for q in 7:
		var f := float(q) / 6.0 * 2.0 - 1.0
		var k := sqrt(maxf(1.0 - pow(absf(f), 3.0) * 0.55, 0.0))
		var c := kc + ksd * f * 0.0135
		var ring := []
		var ur := []
		for j in 10:
			var a := TAU * j / 10.0
			var bulge := 1.0 + 0.1 * cos(a * 2.0) * (1.0 - f * f)
			ring.append(c + kup * cos(a) * 0.0165 * k * bulge + kn * sin(a) * 0.0125 * k * bulge)
			ur.append(Vector2(a * 0.015, f * 0.0135))
		wr.append(ring)
		wu.append(ur)
	b.group()
	_knit_tube(b, wr, wu, [], true)
	# the loops: a band each (seen end on: its hole faces out), out and up from the wrap to each side
	for side: float in [-1.0, 1.0]:
		var ld := (ksd * side + kup * 0.55).normalized()
		var pd := kn.cross(ld).normalized()
		var c0 := kc + ksd * side * 0.004
		var L := 0.05 if side > 0.0 else 0.046
		var W := 0.032
		var lp := []
		for q in 17:
			var th := lerpf(0.35, TAU - 0.35, float(q) / 16.0)
			var along := (1.0 - cos(th)) * 0.5
			# (standing out from the band as they go, so the one toward her side doesn't sink into its curve)
			lp.append(c0 + ld * L * along + pd * W * sin(th) * along * 0.75 + kn * (0.004 * sin(th * 0.5) + 0.016 * along))
		var fr: Array = K.frames(lp, kn)
		var rings := []
		var uvs := []
		var dist := 0.0
		for i in lp.size():
			if i > 0:
				dist += (lp[i] as Vector3).distance_to(lp[i - 1])
			var ring := []
			var ur := []
			var sec := _strip_sec(6, 0.0034, 0.0105, 0.0)
			for j in 6:
				var q2: Vector2 = sec[j]
				# (x along the frame's side is the band's thickness; y along kn its width)
				ring.append((lp[i] as Vector3) + (fr[i][0] as Vector3) * q2.x + (fr[i][1] as Vector3) * q2.y)
				ur.append(Vector2(q2.y + 0.0105, dist))
			rings.append(ring)
			uvs.append(ur)
		b.group()
		_knit_tube(b, rings, uvs, [], true)
	# ---- the tails: flat ribbons with a soft crease, from under the knot down over the capelet, fringed at the end
	for k in 2:
		# (down over her left breast, beside the tunic's V)
		var x0 := kc.x + (-0.002 if k == 0 else 0.01)
		var x1 := kc.x + (0.01 if k == 0 else 0.036)
		var y1: float = 1.64 if k == 0 else 1.685
		var pts := []
		for q in 9:
			var f := float(q) / 8.0
			var xx := lerpf(x0, x1, f) + 0.008 * sin(f * 5.0 + k)
			var yy := lerpf(kc.y - 0.016, y1, f)
			var at := _hit(tm2, Vector3(xx, yy, 0.5), Vector3(xx, yy, -0.1))
			if at.is_empty():
				at = _cape_at(atan2(xx, 0.12), yy)
			# (out over the band where it comes down across it)
			pts.append((at[0] as Vector3) + (at[1] as Vector3) * (0.012 + 0.006 * f + 0.024 * smoothstep(ky - 0.06, ky - 0.015, yy)))
		pts[0] = kc + kup * -0.012 + kn * 0.004
		var path := K.spline(pts, 16)
		var cnt := path.size()
		b.paint(Color(1, 1, 1, 0.5), P_SCARF)
		var fr: Array = K.frames(path, Vector3.FORWARD)
		var rings := []
		var uvs := []
		var u2s := []
		var dist := 0.0
		for i in cnt:
			var t := float(i) / (cnt - 1)
			if i > 0:
				dist += (path[i] as Vector3).distance_to(path[i - 1])
			var w := lerpf(0.017, 0.026, smoothstep(0.0, 0.35, t)) * (1.0 + 0.05 * sin(t * 11.0 + k * 2.0))
			var sec := _strip_sec(8, w, 0.0034, 0.0028 * smoothstep(0.05, 0.3, t))
			var ring := []
			var ur := []
			for j in 8:
				var q2: Vector2 = sec[j]
				ring.append((path[i] as Vector3) + (fr[i][0] as Vector3) * q2.x + (fr[i][1] as Vector3) * q2.y)
				ur.append(Vector2(q2.x + w, dist))
			rings.append(ring)
			uvs.append(ur)
			u2s.append(Vector2(t, 0.0))
		b.group()
		_knit_tube(b, rings, uvs, u2s, true)
		# the fringe: short soft tufts of yarn across the end, a little uneven
		var e: Vector3 = path[cnt - 1]
		var tg: Vector3 = (e - (path[cnt - 3] as Vector3)).normalized()
		var sd: Vector3 = fr[cnt - 1][0]
		var wend := 0.026
		for f in 6:
			var o := e + sd * (float(f) / 5.0 - 0.5) * wend * 1.8
			var ln := 0.02 + 0.006 * K.hash1(f * 3.1 + k)
			var tp := [o - tg * 0.003, o + tg * ln * 0.55 + sd * 0.0015 * (f - 2.5), o + tg * ln + sd * 0.003 * (f - 2.5)]
			b.group()
			b.round_tube(tp, Vector3.FORWARD, 4, func(t: float) -> float: return 0.0034 * (1.0 - 0.55 * t), true)
	_cache[key] = b.commit()
	return _cache[key]


# ================================================================ the feather tuft behind her ear

static func _tuft_mesh(hooded: bool) -> ArrayMesh:
	var key := "tuft_%s" % hooded
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var root := H.ear(-1.0) + Vector3(-0.012, 0.06, -0.035)
	var out := Vector3(-1.0, 0.15, -0.35).normalized()
	if hooded:
		# on the hood's right side, tucked under a gold band
		# (the ring nearest 2.12 m, its column nearest round to her right and a little back)
		var g := _hood_grid()
		var ys: Array = g["ys"]
		var i := 0
		for k in ys.size():
			if absf(float(ys[k]) - 2.12) < absf(float(ys[i]) - 2.12):
				i = k
		var oa := _open_a(float(ys[i]))
		var j := clampi(roundi((TAU - 2.05 - oa) / (TAU - 2.0 * oa) * HOOD_COLS), 0, HOOD_COLS)
		var p: Vector3 = g["rows"][i][j]
		var ax := Vector3(0.0, p.y, H.HEAD_C.z)
		out = (p - ax).normalized()
		root = p - out * 0.004
	var up := Vector3(-0.35, 1.0, -0.3).normalized()
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	_lathe(b, root, up, [[0.0, -0.012], [0.008, -0.01], [0.0095, 0.0], [0.008, 0.012], [0.0, 0.014]], 10)
	var tints := [Color(PALETTE["feather"]), Color(PALETTE["sky"]), Color(PALETTE["feather"])]
	var dirs := [up, (up + Vector3(0.1, -0.05, -0.4)).normalized(), (up + Vector3(-0.25, -0.2, 0.15)).normalized()]
	var lens := [0.105, 0.085, 0.07]
	for k in 3:
		_feather(b, root + (dirs[k] as Vector3) * 0.008, dirs[k], out, lens[k], 0.019 - 0.002 * k, tints[k])
	_cache[key] = b.commit()
	return _cache[key]


# ================================================================ the body: tunic, sleeves, gloved hands, leggings

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.group()
	b.paint(Color(1, 1, 1), P_TUNIC)
	F.torso(b, 40, 1.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_TUNIC)
		F.arm(b, side)
		b.group()
		b.paint(Color(1, 1, 1), P_HAND)
		F.hand(b, side)
		b.group()
		b.paint(Color(1, 1, 1), P_LEGGINGS)
		# (only down into the boot: the rest of the leg is never seen)
		F.leg_tube(b, side, 1.06, BOOT_TOP - 0.07, 0.0, 20, true)
	_cache["body"] = F.true_normals(b, b.commit())
	return _cache["body"]


# ================================================================ the trims: wraps, the waist cincher and its laces

const CINCH_D := 0.009
const CINCH_GAP := 0.011       # half the lacing gap down her front


static func _cinch_y0(a: float) -> float:
	# its bottom edge: a soft point at her front either side of the lacing, higher at her sides
	var f := smoothstep(0.2, 1.0, sin(a))
	return lerpf(1.315, 1.285, f)


static func _cinch_y1(a: float) -> float:
	# its top: under her bust in front, a little higher behind
	return lerpf(1.6, 1.555, smoothstep(-0.3, 1.0, sin(a)))


static func _trims_mesh() -> ArrayMesh:
	if _cache.has("trims"):
		return _cache["trims"]
	var b := K.Bag.new()
	b.use(F.rule())
	# ---- ivory wraps spiralling round her forearms, each turn lying a little over the last
	for side: float in [-1.0, 1.0]:
		var x0 := 0.7
		var x1 := 0.94
		var turns := 5.5
		var n := 84
		var rows := []
		var uvs := []
		for v: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			rows.append([])
			uvs.append([])
		for s in n + 1:
			var t := float(s) / n
			var phi := t * turns * TAU * side
			for k in 5:
				var v: float = [-1.0, -0.5, 0.0, 0.5, 1.0][k]
				var x := lerpf(x0, x1, t) + v * 0.0235
				var d := 0.0032 + 0.0018 * (1.0 - v * v) + 0.0014 * t + 0.0016 * (v * 0.5 + 0.5)
				rows[k].append(F.arm_point(side, clampf(x, F.ARM_JOIN, 0.97), phi, d))
				uvs[k].append(Vector2(t * turns, v * 0.5 + 0.5))
		b.group()
		b.paint(Color(PALETTE["ivory"]), P_WRAP)
		b.grid(rows, func(p: Vector3) -> Vector3: return p - F.arm_center(side, absf(p.x)), false, uvs)
	# ---- the waist cincher: tooled leather from under her bust to her hips, laced in gold up the front
	b.paint(Color(PALETTE["leather"], 1.0), P_LEATHER)
	var cols := 64
	var nr := 10
	var grid := []
	for i in nr + 1:
		grid.append([])
	for j in cols + 1:
		var s := float(j) / cols
		var a_mid := lerpf(PI * 0.5, PI * 2.5, s)
		var y0 := _cinch_y0(a_mid)
		var y1 := _cinch_y1(a_mid)
		for i in nr + 1:
			var y := lerpf(y0, y1, float(i) / nr)
			var a := lerpf(F.front_a(y, -CINCH_GAP), F.front_a(y, CINCH_GAP) + TAU, s)
			# (boned: it nips her waist a touch and stands off her hips)
			grid[i].append(F.torso_out(y, a, CINCH_D + 0.003 * smoothstep(1.4, 1.3, y), 1.0))
	b.group()
	b.grid(grid, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), false)
	# its edges: darker rolled piping top and bottom, and down the two front edges
	b.paint(Color(PALETTE["leather_dark"], 0.5), P_LEATHER)
	for i: int in [0, nr]:
		b.group()
		b.round_tube(grid[i], Vector3.UP, 5, func(_t: float) -> float: return 0.0032, true)
	for j: int in [0, cols]:
		var edge := []
		for i in nr + 1:
			edge.append(grid[i][j])
		b.group()
		b.round_tube(edge, Vector3.FORWARD, 4, func(_t: float) -> float: return 0.0034, true)
	# gold eyelets and the criss-cross lacing, a bow at the top
	var ls := 7
	var holes := []
	for k in ls:
		var y := lerpf(1.315, 1.565, float(k) / (ls - 1))
		var pair := []
		for s: float in [-1.0, 1.0]:
			var a := F.front_a(y, s * (CINCH_GAP + 0.008))
			var p := F.torso_out(y, a, CINCH_D + 0.003, 1.0)
			var nn := F.torso_normal(y, a, 1.0)
			_torus(b, p, nn, 0.0042, 0.0013, 6, 4)
			pair.append(p + nn * 0.002)
		holes.append(pair)
	b.paint(Color(PALETTE["gold"], 0.5), P_GOLD)
	for k in ls - 1:
		for s in 2:
			var a: Vector3 = holes[k][s]
			var c: Vector3 = holes[k + 1][1 - s]
			var mid := (a + c) * 0.5 + Vector3(0, 0, 0.004 + 0.002 * s)
			b.group()
			b.round_tube(K.spline([a, mid, c], 6), Vector3.FORWARD, 4, func(_t: float) -> float: return 0.0019, true)
	var top: Array = holes[ls - 1]
	var bc := ((top[0] as Vector3) + (top[1] as Vector3)) * 0.5 + Vector3(0, 0.004, 0.006)
	for s: float in [-1.0, 1.0]:
		var loop := []
		for q in 11:
			var a := TAU * q / 10.0
			loop.append(bc + Vector3(s * (0.013 + 0.011 * cos(a + PI)), 0.007 * sin(a) + 0.002, 0.002 * (1.0 - cos(a))))
		b.group()
		b.round_tube(loop, Vector3.FORWARD, 4, func(_t: float) -> float: return 0.0019, false)
		b.group()
		b.round_tube(K.spline([bc, bc + Vector3(s * 0.008, -0.02, 0.004), bc + Vector3(s * 0.012, -0.04, 0.003)], 6), Vector3.FORWARD, 4,
				func(t: float) -> float: return 0.0019 * (1.0 - 0.3 * t), true)
	_cache["trims"] = b.commit()
	return _cache["trims"]


# ================================================================ the skirt

const SKIRT_TOP := 1.33          # (its top tucked under the cincher)
const SKIRT_EASE := [[1.0, 0.034], [1.12, 0.03], [1.25, 0.015], [1.36, 0.009], [1.45, 0.006]]
const SKIRT_SLIT := 0.014       # half the slits front and back (radians round her)
const SKIRT_FLARE := [[0.8, 0.07], [0.9, 0.048], [1.0, 0.026], [1.08, 0.01], [1.14, 0.0]]
const SKIRT_DAGS := 14


static func _flared(y: float, th: float, out: float, flare: float) -> Vector3:
	var yf := maxf(y, F.HIP_Y)
	var p := F.torso_th(yf, th, K.curve(SKIRT_EASE, yf) + out, 1.0)
	if y < F.HIP_Y:
		p.y = y
	if flare != 0.0:
		var d := Vector2(p.x, p.z + 0.015).normalized()
		p.x += d.x * flare
		p.z += d.y * flare
	return p


static func _skirt_surf(y: float, th: float, out := 0.0) -> Vector3:
	var fold := 0.005 * sin(th * 9.0 + 0.7 * sin(th * 2.0)) * smoothstep(1.12, 0.9, y)
	return _flared(y, th, out, K.curve(SKIRT_FLARE, y) + fold)


# The hem by th: a little shorter in front, the feather dags cut into it.
static func _skirt_hem(th: float) -> float:
	# (a slit, front and back, falls between two dags)
	return 0.885 + 0.02 * cos(th) - 0.04 * _dag(th / TAU * SKIRT_DAGS)


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.paint(Color(1, 1, 1), P_SKIRT)
	# the band round her hips, from under the cincher to the belt's middle (one piece)
	b.use(_skirt_w)
	var cols := 112
	var up := []
	var upv := []
	for i in 4:
		up.append([])
		upv.append([])
	for j in cols + 1:
		var th := TAU * j / cols
		var y1 := _belt_y(th)
		for i in 4:
			var t := float(i) / 3.0
			up[i].append(_skirt_surf(lerpf(SKIRT_TOP, y1, t), th))
			upv[i].append(Vector2(th / TAU * SKIRT_DAGS, 0.0))
	b.group()
	b.grid(up, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.015), false, upv)
	# below the belt, two panels, slit front and back (a riding tunic's): each rides its own thigh, so a stride, the run
	# or the Throw opens a slit instead of stretching the cloth across from one leg to the other
	var nr := 10
	for side: float in [1.0, -1.0]:
		var th0 := SKIRT_SLIT if side > 0.0 else PI + SKIRT_SLIT
		var th1 := PI - SKIRT_SLIT if side > 0.0 else TAU - SKIRT_SLIT
		b.use(func(p: Vector3) -> Dictionary: return _skirt_w(p, side))
		b.paint(Color(1, 1, 1), P_SKIRT)
		var pc := cols / 2
		var rows := []
		var uvs := []
		for i in nr + 1:
			rows.append([])
			uvs.append([])
		for j in pc + 1:
			var th := lerpf(th0, th1, float(j) / pc)
			var hem := _skirt_hem(th)
			var y0 := _belt_y(th)
			for i in nr + 1:
				var t := float(i) / nr
				var y := lerpf(y0, hem, pow(t, 1.3))
				rows[i].append(_skirt_surf(y, th))
				uvs[i].append(Vector2(th / TAU * SKIRT_DAGS, lerpf(0.2, 1.0, t)))
		b.group()
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.015), false, uvs)
		# gold piping down the slit's edges and round the dagged hem, in one run
		var path := []
		for i in range(0, nr + 1):
			path.append(rows[i][0])
		for j in range(1, pc + 1):
			path.append(rows[nr][j])
		for i in range(nr - 1, -1, -1):
			path.append(rows[i][pc])
		b.paint(Color(PALETTE["gold"], 0.5), P_GOLD)
		b.group()
		b.round_tube(path, Vector3.UP, 4, func(_t: float) -> float: return 0.0032, true)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]

# ================================================================ legs: boots

const BOOT_TOP := 0.585


static func _boot_pt(side: float, y: float, a: float, d: float) -> Vector3:
	# (soft leather: a slouch of wrinkles round the ankle)
	var wr := 0.0025 * sin(y * 120.0 + a * 2.0) * smoothstep(0.14, 0.2, y) * smoothstep(0.34, 0.24, y)
	return F.leg_point(side, y, a, d + wr)


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		# the shaft, from under the cuff to the ankle, over the leggings (the shin's alone from mid-shin up: its top, near
		# the knee, was pulled out behind it as the knee bent)
		var shin := "lowerleg.l" if side > 0.0 else "lowerleg.r"
		b.use(func(p: Vector3) -> Dictionary:
			var k := smoothstep(0.3, 0.42, p.y)
			if k <= 0.0:
				return F.body_weights(p)
			var w := {}
			var bw: Dictionary = F.body_weights(p)
			for key in bw:
				w[key] = float(bw[key]) * (1.0 - k)
			w[shin] = float(w.get(shin, 0.0)) + k
			return F._top4(w))
		b.paint(Color(PALETTE["leather"], 0.6), P_LEATHER)
		var rings := []
		for y: float in F.leg_ys(BOOT_TOP - 0.02, 0.12):
			var ring := []
			for j in 22:
				ring.append(_boot_pt(side, y, TAU * j / 22.0, 0.011))
			rings.append(ring)
		b.group()
		b.tube(rings, false)
		# the foot
		b.group()
		F.foot(b, side, 0.014)
		# the turned-down cuff, tooled: from a rolled fold at the top down and out over the shaft (rigid on the shin: on
		# the figure's own rule its rim, this near the knee, was drawn out into a sheet as the knee bent)
		b.use(["lowerleg.l" if side > 0.0 else "lowerleg.r"])
		b.paint(Color(PALETTE["leather_light"], 0.8), P_LEATHER)
		var cr := []
		for e in [[BOOT_TOP - 0.035, 0.0105], [BOOT_TOP - 0.004, 0.0125], [BOOT_TOP + 0.006, 0.016], [BOOT_TOP + 0.005, 0.021],
				[BOOT_TOP - 0.006, 0.024], [BOOT_TOP - 0.05, 0.026], [BOOT_TOP - 0.092, 0.029], [BOOT_TOP - 0.1, 0.024]]:
			var ring := []
			for j in 26:
				var a := TAU * j / 26.0
				# (its lower edge in soft scallops)
				var yy := float(e[0]) - (0.012 * (0.5 + 0.5 * cos(a * 6.0)) if float(e[0]) < BOOT_TOP - 0.08 else 0.0)
				ring.append(F.leg_point(side, yy, a, float(e[1])))
			cr.append(ring)
		b.group()
		b.tube(cr, false)
		b.use(F.rule())
	_cache["legs"] = b.commit()
	return _cache["legs"]


# ================================================================ gear: belt, pouches, daggers, the dart quiver

const BELT_W := 0.038


static func _belt_y(th: float) -> float:
	# slung: lower over her right hip, higher over her left
	return 1.205 - 0.022 * sin(th + 0.3)


static func _gear_mesh() -> ArrayMesh:
	if _cache.has("gear"):
		return _cache["gear"]
	var b := K.Bag.new()
	# ---- the hip belt over the skirt (the skirt's own weights, so it rides it)
	b.use(_skirt_w)
	b.paint(Color(PALETTE["leather_dark"], 0.5), P_LEATHER)
	var segs := 96
	var top := []
	var bot := []
	for s in segs + 1:
		var th := TAU * s / segs
		var yc := _belt_y(th)
		top.append(_skirt_surf(yc + BELT_W * 0.5, th, 0.007))
		bot.append(_skirt_surf(yc - BELT_W * 0.5, th, 0.009))
	var rows := [top, bot]
	b.group()
	var thick := []
	for p: Vector3 in top:
		thick.append(p - Vector3(p.x, 0.0, p.z + 0.015).normalized() * 0.004)
	b.grid([thick, top, bot, bot.map(func(p: Vector3) -> Vector3: return p - Vector3(p.x, 0.0, p.z + 0.015).normalized() * 0.004)],
			func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.015), false)
	# the buckle: a gold halo ring at her front, a little left of middle, a gold star stud either side
	var bth := 0.18
	var bp := _skirt_surf(_belt_y(bth), bth, 0.016)
	var bn := Vector3(bp.x, 0.0, bp.z + 0.015).normalized()
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	_torus(b, bp, bn, 0.025, 0.0055, 24, 7)
	b.group()
	b.round_tube([bp - Vector3(0, 0.02, 0) + bn * 0.004, bp + Vector3(0, 0.02, 0) + bn * 0.004], bn, 6, func(_t: float) -> float: return 0.003, true)
	# ---- two small pouches at her front hips, flapped, a gold stud on each
	for side: float in [-1.0, 1.0]:
		var th := side * 0.95
		var yc := _belt_y(th) - 0.05
		var c := _skirt_surf(yc, th, 0.03)
		var n := Vector3(c.x, 0.0, c.z + 0.015).normalized()
		var sd := Vector3.UP.cross(n).normalized()
		b.paint(Color(PALETTE["leather"], 0.5), P_LEATHER)
		b.group()
		b.blob(c, 6, 10, func(q: Vector3) -> Vector3:
			var sq := Vector3(signf(q.x) * pow(absf(q.x), 0.55), signf(q.y) * pow(absf(q.y), 0.55), signf(q.z) * pow(absf(q.z), 0.55))
			return sd * sq.dot(sd) * 0.036 + Vector3.UP * sq.y * 0.034 + n * sq.dot(n) * 0.017)
		# the flap over its top
		var flap := []
		for q in 7:
			var f := float(q) / 6.0
			var row := []
			for v: float in [-1.0, 0.0, 1.0]:
				var curve := sin(PI * f * 0.5)
				row.append(c + sd * v * 0.039 * (1.0 - 0.25 * f * f) + Vector3.UP * (0.036 - 0.042 * f) + n * (0.006 + 0.016 * curve) + n * 0.003 * (1.0 - v * v))
			flap.append(row)
		b.paint(Color(PALETTE["leather_dark"], 0.5), P_LEATHER)
		b.group()
		b.grid(flap, func(_p: Vector3) -> Vector3: return n + Vector3.UP * 0.3, false)
		b.paint(Color(PALETTE["gold"]), P_GOLD)
		var st: Vector3 = (flap[5][1] as Vector3) + n * 0.004
		b.group()
		b.blob(st, 4, 8, func(q: Vector3) -> Vector3: return q * 0.0055)
	# ---- the dagger across the small of her back, in its sheath, hilt out to her right (rigid on the hips)
	b.use(["hips"])
	var dth := PI + 0.0
	var dc := _skirt_surf(_belt_y(dth) + 0.002, dth, 0.034)
	var dn := Vector3(0, 0, -1)
	var along := Vector3(-1.0, 0.12, 0.0).normalized()
	var guard_at := dc + along * 0.075
	_dagger(b, guard_at, along, dn, false, 0.95)
	# the sheath: leather over the blade, a gold chape
	b.paint(Color(PALETTE["leather"], 0.5), P_LEATHER)
	var sh := []
	for i in 8:
		var t := float(i) / 7.0
		var c := guard_at - along * (0.004 + 0.15 * t)
		var hw := 0.019 * (1.0 - 0.45 * pow(t, 1.6))
		var ht := 0.009 * (1.0 - 0.3 * t)
		var ring := []
		for j in 8:
			var a := TAU * j / 8.0
			ring.append(c + Vector3.UP.cross(along).normalized().cross(along) * 0.0 + (Vector3.UP - along * Vector3.UP.dot(along)).normalized() * cos(a) * hw + dn * sin(a) * ht)
		sh.append(ring)
	b.group()
	b.tube(sh, true)
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	var tipc := guard_at - along * 0.155
	_lathe(b, tipc, -along, [[0.0, -0.004], [0.011, 0.0], [0.007, 0.016], [0.0, 0.022]], 8)
	# ---- the right boot: a second dagger tucked in its cuff, outside (rigid on the shin)
	b.use(["lowerleg.r"])
	var bc := F.leg_point(-1.0, BOOT_TOP - 0.055, PI * 0.55, 0.0185)
	var bo := (bc - F.leg_center(-1.0, BOOT_TOP - 0.055)).normalized()
	_dagger(b, bc, Vector3(0.0, 1.0, 0.0), bo, false, 0.72)
	# ---- the left boot: a quiver of feather-fletched darts strapped on its outside (rigid on the shin)
	b.use(["lowerleg.l"])
	var qa := PI * 0.5 + 0.25
	var q0 := F.leg_point(1.0, 0.22, qa, 0.036)
	var q1 := F.leg_point(1.0, 0.45, qa, 0.04)
	var qd := (q1 - q0).normalized()
	b.paint(Color(PALETTE["leather"], 0.8), P_LEATHER)
	_lathe(b, q0, qd, [[0.0, -0.004], [0.017, -0.002], [0.021, 0.02], [0.022, 0.2], [0.024, 0.232], [0.02, 0.234]], 12)
	# two straps round it and the boot
	b.paint(Color(PALETTE["leather_dark"], 0.5), P_LEATHER)
	for yy: float in [0.27, 0.41]:
		var ring := []
		for j in 24:
			var a := TAU * j / 24.0
			ring.append(F.leg_point(1.0, yy, a, 0.0155))
		var qc := q0 + qd * ((yy - q0.y) / qd.y)
		for j in 24:
			var p: Vector3 = ring[j]
			var w := pow(maxf(cos(TAU * j / 24.0 - qa), 0.0), 3.0)
			ring[j] = p.lerp(qc + (p - qc).normalized() * 0.026, w)
		ring.append(ring[0])
		b.group()
		b.round_tube(ring, Vector3.UP, 4, func(_t: float) -> float: return 0.0045, false)
	# the darts: slim shafts out of its mouth, each with three feather vanes and a gold nock
	var mouth := q0 + qd * 0.232
	var dsd := qd.cross(Vector3.BACK).normalized()
	for k in 4:
		var off := dsd * (float(k) - 1.5) * 0.0085 + Vector3.BACK.cross(dsd).normalized() * 0.004 * sin(k * 2.1)
		var lean := (qd + dsd * (float(k) - 1.5) * 0.06).normalized()
		var base := mouth + off - lean * 0.06
		var end := mouth + off + lean * (0.075 + 0.008 * (k % 2))
		b.paint(Color(PALETTE["wood"]), P_WOOD)
		b.group()
		b.round_tube([base, end], Vector3.FORWARD, 5, func(_t: float) -> float: return 0.0028, true)
		b.paint(Color(PALETTE["gold"]), P_GOLD)
		b.group()
		b.round_tube([end, end + lean * 0.006], Vector3.FORWARD, 5, func(_t: float) -> float: return 0.0033, true)
		for v in 3:
			var a := TAU * v / 3.0 + k
			var nrm := (dsd * cos(a) + Vector3.BACK.cross(dsd).normalized() * sin(a)).normalized()
			var fsd := lean.cross(nrm).normalized()
			_feather(b, end - lean * 0.052 + nrm * 0.002, lean, fsd, 0.05, 0.0085, Color(PALETTE["sky"]) if (v + k) % 3 == 0 else Color(PALETTE["feather"]))
	_cache["gear"] = b.commit()
	return _cache["gear"]


# ================================================================ her wings: a swift's, slim and pointed

const WING_ROOT := Vector3(0.085, 1.7, -0.17)
const WING_SCALE := 1.22
# the wing's bones in its own plane (x out from her back, y up): shoulder, elbow, wrist (its highest point), hand
const W_ELBOW := Vector2(0.15, 0.3)
const W_WRIST := Vector2(0.33, 0.56)
const W_HAND := Vector2(0.52, 0.48)


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	for side in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Feathers"
		mi.mesh = _wing_mesh(side)
		mi.material_override = K.material("rogue_wing", WING_SHADER, {"main_col": Color("#fffefa"), "tip_col": Color(PALETTE["sky"]),
				"shade_col": Color("#e3e6ea"), "gold_col": Color(PALETTE["gold"])})
		wing.add_child(mi)
	return n


# One wing feather: a vane round a quill from `root` along `dir` in the wing's plane. UV = (across -1..1, along 0..1);
# UV2 = (seed, length); part = its kind (0 primary, 1 secondary, 2 covert, 3 small).
static func _wfeather(b, side: float, root: Vector2, dir: Vector2, len: float, wid: float, z: float, kind: float, seed: float, outer := 1.0) -> void:
	b.group()
	b.paint(Color(1, 1, 1), kind)
	var perp := Vector2(-dir.y, dir.x)
	var n := 7 if len > 0.4 else 5   # (the short coverts and edge feathers need fewer steps along)
	var idx := []
	for i in n:
		var u := pow(float(i) / (n - 1), 0.75)
		var c := root + dir * len * u + perp * len * 0.05 * u * u
		var w := wid * (0.45 + 0.55 * smoothstep(0.0, 0.25, u)) * lerpf(1.0, 0.8, smoothstep(0.6, 1.0, u))
		var row := []
		for v in [-1.0, 0.0, 1.0]:
			var ww: float = w * (outer if v > 0.0 else 1.0)
			var q: Vector2 = c + perp * ww * v
			var cup := 0.004 * len * (1.0 - absf(v))
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, z - cup)) * WING_SCALE, Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in n - 1:
		for j in 2:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


# The wing sweeps back toward its tip and its outer edge.
static func _wing_warp(p: Vector3) -> Vector3:
	var out := absf(p.x)
	return Vector3(p.x, p.y, p.z - 0.14 * out * out - 0.04 * maxf(-p.y, 0.0) * out)


static func _edge(t: float) -> Vector2:
	var pts := [Vector2.ZERO, W_ELBOW, W_WRIST, W_HAND]
	var f := t * 3.0
	var i := mini(int(f), 2)
	return (pts[i] as Vector2).lerp(pts[i + 1], f - i)


static func _wing_mesh(side: float) -> ArrayMesh:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(["chest"])
	# primaries: ten long, slim flight feathers from the hand, swept back to a point (a swift's), the outer ones longest
	for i in 10:
		var t := float(i) / 9.0
		var root := W_WRIST.lerp(W_HAND, t)
		var a := lerpf(-1.45, -0.72, pow(t, 0.8))
		_wfeather(b, side, root, Vector2(cos(a), sin(a)), lerpf(0.82, 1.08, t) - 0.1 * t * t, 0.078, 0.004 * i, 0.0, K.hash1(i + 0.5), 0.6)
	# secondaries: eleven from the arm, shorter toward her back
	for i in 11:
		var t := float(i) / 10.0
		var root := W_WRIST.lerp(Vector2(0.02, 0.05), t)
		var a := lerpf(-1.48, -1.64, t)
		_wfeather(b, side, root, Vector2(cos(a), sin(a)), lerpf(0.8, 0.5, t), 0.095, -0.006 - 0.002 * i, 1.0, K.hash1(i + 20.5), 0.85)
	# coverts: three rows over the roots, front and back, gold-streaked
	for face in [-1.0, 1.0]:
		var crow := [[0.36, 0.075, 15, 0.24], [0.22, 0.07, 14, 0.13], [0.12, 0.058, 13, 0.05]]
		# (under the wing, two rows: the third is never seen)
		for r in (crow.size() if face > 0.0 else 2):
			var len: float = crow[r][0]
			var wid: float = crow[r][1]
			var cnt: int = crow[r][2]
			var down: float = crow[r][3]
			for i in cnt:
				var t := (float(i) + 0.5 * (r % 2)) / cnt
				var e := _edge(t * 0.98 + 0.02)
				var root := e + Vector2(0, -down * 0.6 - 0.01)
				var a := lerpf(-1.6, -1.15, t)
				var z: float = -(0.018 + 0.012 * r + 0.0008 * i) * face
				_wfeather(b, side, root, Vector2(cos(a), sin(a)), len * lerpf(0.85, 1.0, t), wid, z, 2.0, K.hash1(i * 7.3 + r * 31.0 + face), 0.9)
	# the leading edge: soft small feathers along the wing's bones
	for face in [-1.0, 1.0]:
		for i in 9:
			var t := float(i) / 8.0
			var e := _edge(t)
			var a := lerpf(-1.75, -1.1, t) + 0.25
			_wfeather(b, side, e + Vector2(0, 0.02), Vector2(cos(a), sin(a)), 0.09, 0.045, -0.045 * face, 3.0, K.hash1(i * 3.7 + face * 9.0), 1.0)
	var k := WING_SCALE
	_cache[key] = WingMotion.tag(b.commit_rigid(), WingMotion.feathered(Vector3.ZERO, Vector3(W_ELBOW.x, W_ELBOW.y, 0) * k,
			Vector3(W_WRIST.x, W_WRIST.y, 0) * k, Vector3(W_HAND.x, W_HAND.y, 0) * k))
	return _cache[key]


const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 main_col; uniform vec3 tip_col; uniform vec3 shade_col; uniform vec3 gold_col;
varying float kind;
varying vec2 sl;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
}

float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float hv(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hv(i), hv(i + vec2(1, 0)), f.x), mix(hv(i + vec2(0, 1)), hv(i + vec2(1, 1)), f.x), f.y); }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	// a pointed-round tip (the mesh ends square: cut per pixel)
	float tip = pow(max(0.0, 1.0 - pow(max(u - 0.62, 0.0) / 0.38, 2.0)), 0.75);
	float av = abs(v) / max(tip, 0.001);
	float edge = 0.95 - 0.06 * vn(vec2(u * 24.0 * len + seed * 50.0, sign(v) * 3.0));
	if (av > edge) { discard; }
	float barbs = 0.5 + 0.5 * sin((u * len - av * 0.03) * 700.0);
	barbs = mix(barbs, 0.5, smoothstep(0.15, 0.6, fwidth(u * len * 700.0) / 6.2832));
	vec3 col = main_col;
	// sky-blue tips: the flight feathers dipped in her scarf's colour, softly
	float dip = smoothstep(0.62, 0.95, u) * (kind < 1.5 ? 1.0 : 0.0) * (kind < 0.5 ? 1.0 : 0.6);
	col = mix(col, tip_col, dip * 0.85);
	col *= 0.96 + 0.04 * barbs;
	col = mix(col, shade_col, (1.0 - smoothstep(0.0, 0.35, u)) * 0.45);
	col = mix(col, shade_col, smoothstep(0.55, 0.9, av) * 0.25);
	col = mix(col, shade_col * 0.9, smoothstep(0.8, 0.95, av) * 0.35);
	col *= 0.97 + 0.05 * h1(seed * 29.0);
	float quill = 1.0 - smoothstep(0.02, 0.06 * (1.0 - u * 0.7), av);
	col = mix(col, vec3(0.96, 0.92, 0.82), quill * 0.8);
	float gold = 0.0;
	if (kind > 1.5 && kind < 2.5 && h1(seed * 17.0) > 0.35) {
		gold = (1.0 - smoothstep(0.04, 0.14 + 0.08 * h1(seed * 3.0), av)) * smoothstep(0.1, 0.3, u) * (1.0 - smoothstep(0.75, 0.95, u));
	}
	float glit = step(0.72, hv(floor(vec2(u * len * 320.0, v * 14.0)) + seed * 91.0));
	gold = gold * (0.55 + 0.45 * glit);
	col = mix(col, gold_col * (0.85 + 0.4 * glit), gold * 0.9);
	ALBEDO = pow(col, vec3(2.2));
	ROUGHNESS = mix(0.85, 0.3, gold);
	METALLIC = gold * 0.55;
	SPECULAR = 0.3;
	EMISSION = pow(gold_col, vec3(2.2)) * gold * glit * 0.35;
	BACKLIGHT = vec3(0.3, 0.29, 0.27);
}
"""


# ================================================================ the material

static func material(skin_hex: String, two_sided: bool) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	return K.material("tall_rogue" + ("2" if two_sided else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + SHADER.replace("$NECKLINE", F.neckline_code()), params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 green_col; uniform vec3 green_dark_col; uniform vec3 green_light_col; uniform vec3 lining_col;
uniform vec3 leather_col; uniform vec3 leather_dark_col; uniform vec3 leather_light_col;
uniform vec3 leggings_col; uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 steel_col; uniform vec3 ivory_col;
uniform vec3 sky_col; uniform vec3 sky_dark_col; uniform vec3 wood_col; uniform vec3 feather_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
$NECKLINE

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
}

float pw(float x, float y) { return pow(abs(x), y); }
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

// Little feathers pressed into leather, in staggered rows (p in cells): how deep the tooling is here (0..1).
float tooled(vec2 p) {
	vec2 q = p;
	float row = floor(q.y);
	q.x += 0.5 * mod(row, 2.0);
	vec2 cell = floor(q);
	vec2 f = fract(q) - 0.5;
	float tilt = (mod(cell.x + row, 2.0) < 1.0 ? 0.45 : -0.45);
	vec2 r = vec2(f.x * cos(tilt) - f.y * sin(tilt), f.x * sin(tilt) + f.y * cos(tilt));
	// the vane: a pointed oval; its outline, the quill and the barbs are grooves
	float e = length(r / vec2(0.2, 0.46)) - 1.0 + 0.25 * smoothstep(0.1, 0.46, r.y);
	float outline = band(e, 0.09);
	float vane = inside(e);
	float quill = band(r.x, 0.025) * smoothstep(-0.5, 0.2, r.y) * vane;
	float barbs = band(fract((r.y - abs(r.x) * 1.4) * 7.0) - 0.5, 0.11) * vane * smoothstep(0.03, 0.06, abs(r.x));
	float far = smoothstep(0.15, 0.4, fwidth(p.x));
	return mix(max(outline, max(quill * 0.9, barbs * 0.45)), 0.15, far);
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.7;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	float k = vcol.a;
	if (part < 0.5) {
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cleave_ao(rp);
		rough = 0.55;
	} else if (part < 1.5 || (part > 11.5 && part < 12.5)) {
		// emerald cloth: a fine twill, the odd slub
		float tw = 0.5 + 0.5 * sin((rp.y * 1.0 + (rp.x + rp.z) * 0.7) * 1300.0);
		tw = mix(tw, 0.5, smoothstep(0.3, 0.9, fwidth(rp.y * 1300.0)));
		c = mix(green_dark_col, green_col, 0.82 + 0.18 * tw) * (0.94 + 0.1 * n3(rp * vec3(40.0, 300.0, 40.0)));
		rough = 0.85;
		spec = 0.2;
		if (part < 1.5 && abs(rp.x) > 0.935) { c = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cleave_ao(rp); rough = 0.55; }
		// the tunic's V neckline (the figure's own line: skin above it), a gold-stitched edge and a darker facing
		if (part < 1.5 && rp.z > 0.02 && abs(rp.x) < 0.12) {
			float nd = neck_d(rp);
			c = mix(c, green_dark_col * 0.9, (1.0 - smoothstep(0.006, 0.007, nd)) * 0.5);
			c = mix(c, gold_col * 0.95, max(band(nd - 0.0013, 0.0011), band(nd - 0.0062, 0.0006)));
			c *= fold_ao(rp);
			if (nd < 0.0) { c = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cleave_ao(rp); rough = 0.55; spec = 0.4; }
		}
		// (the figure's hips under the skirt are her leggings: where a lifted thigh's legging meets them, one colour)
		if (part < 1.5 && rp.y < 1.13) { c = leggings_col * 0.95; }
		if (part > 11.5) {
			// the skirt: each dag a feather, its quill and barbs stitched in gold thread toward the hem
			float f = fract(UV.x) - 0.5;
			float t = UV.y;
			float low = smoothstep(0.55, 0.8, t);
			float q = band(f, 0.012) * low;
			float bb = band(fract((t * 9.0 - abs(f) * 5.0)) - 0.5, 0.06) * low * smoothstep(0.03, 0.06, abs(f)) * (1.0 - smoothstep(0.32, 0.42, abs(f)));
			float g = max(q, bb * 0.8);
			c = mix(c, gold_col * 0.9, g * 0.85);
			// (inside: the same green a shade darker, with a little light of its own so a flipped panel isn't a hole)
			if (!FRONT_FACING) {
				c = mix(green_dark_col, green_col, 0.7) * (0.94 + 0.1 * n3(rp * vec3(40.0, 300.0, 40.0)));
				emit = c * 0.72;
			}
		}
	} else if (part < 2.5) {
		// soft leather: its own colour, a grain, darker worn edges; tooled with little feathers (round her, or round a
		// leg), or plain with stitches
		c = vcol.rgb * (0.9 + 0.14 * n3(rp * 260.0)) * (0.95 + 0.08 * n3(rp * 30.0));
		rough = 0.6;
		spec = 0.35;
		if (k > 0.9) {
			vec2 tp = vec2(atan(rp.x, rp.z + 0.01) * 0.16, rp.y) / vec2(0.04, 0.062);
			float tl = tooled(tp);
			c = mix(c, leather_dark_col * 0.9, tl * 0.55);
			c += leather_light_col * 0.08 * (1.0 - tl);
		} else if (k > 0.7) {
			float sx = rp.x > 0.0 ? 1.0 : -1.0;
			float zc = mix(-0.0637, 0.0197, clamp((rp.y - 0.15) / 0.464, 0.0, 1.0));
			vec2 tp = vec2(atan((rp.x - sx * 0.1453) * sx, rp.z - zc) * 0.075, rp.y) / vec2(0.024, 0.036);
			float tl = tooled(tp);
			c = mix(c, leather_dark_col, tl * 0.5);
		} else if (k > 0.55) {
			// the boot: laced up its front in ivory, criss-cross; a gold toe cap; a dark sole
			float sx = rp.x > 0.0 ? 1.0 : -1.0;
			float zc = mix(-0.0637, 0.0197, clamp((rp.y - 0.15) / 0.464, 0.0, 1.0));
			float a = atan((rp.x - sx * 0.1453) * sx, rp.z - zc);
			float ly = rp.y;
			if (ly > 0.13 && ly < 0.5 && abs(a) < 0.5) {
				float ph = fract(ly / 0.034);
				float x1 = (ph - 0.5) * 0.8;
				float lace = max(band(a - x1, 0.06), band(a + x1, 0.06));
				float hole = inside(length(vec2((abs(a) - 0.42) * 3.0, (ph - 0.5) * 1.0)) - 0.12);
				c = mix(c, leather_dark_col * 0.6, smoothstep(0.38, 0.3, abs(a)) * 0.35);
				c = mix(c, ivory_col, lace * 0.9);
				c = mix(c, gold_col, hole);
			}
			if (rp.y < 0.075 && rp.z > 0.125) { c = gold_col * (0.9 + 0.15 * n3(rp * 200.0)); metal = 0.6; rough = 0.3; }
			if (rp.y < 0.012) { c = leather_dark_col * 0.5; }
		}
	} else if (part < 3.5) {
		// chocolate leggings: a fine knit rib running down them
		float a = atan(rp.x - (rp.x > 0.0 ? 0.14 : -0.14), rp.z);
		float rib = 0.5 + 0.5 * sin(a * 60.0);
		rib = mix(rib, 0.5, smoothstep(0.3, 0.9, fwidth(a * 60.0)));
		c = leggings_col * (0.9 + 0.14 * rib);
		rough = 0.9;
		spec = 0.15;
	} else if (part < 4.5) {
		// gold (braid: twisted)
		c = gold_col * (0.85 + 0.2 * n3(rp * 220.0));
		if (k < 0.75) {
			float tw = 0.5 + 0.5 * sin((UV.x * 6.0 + UV.y * 60.0) * 6.2832);
			c *= 0.75 + 0.35 * tw;
		}
		metal = 0.65;
		rough = 0.3;
		spec = 0.5;
		emit = gold_col * 0.06;
	} else if (part < 5.5) {
		c = steel_col;
		metal = 0.7;
		rough = 0.22;
	} else if (part < 6.5) {
		// ivory linen wraps: a plain weave, shaded where each turn lies under the next
		float wv = 0.5 + 0.25 * (sin(rp.x * 2400.0) + sin((rp.y + rp.z) * 2400.0));
		wv = mix(wv, 0.5, smoothstep(0.3, 0.9, fwidth(rp.x * 2400.0)));
		c = ivory_col * (0.9 + 0.1 * wv) * mix(0.72, 1.0, smoothstep(0.0, 0.25, UV.y)) * mix(1.0, 0.92, smoothstep(0.85, 1.0, UV.y));
		rough = 0.9;
	} else if (part < 7.5) {
		// the scarf: soft sky-blue knit. UV is metres (x across the cloth, y along it): broad soft ribs across, and in
		// them columns of stitches, each row a little vee; paler stripes near the tails' ends (UV2.x down a tail)
		vec2 kp = vec2(UV.x / 0.0052, UV.y / 0.0044);
		float col = fract(kp.x) - 0.5;
		float vv = abs(col) * 2.0;
		float row = fract(kp.y + vv * 0.45);
		float st = smoothstep(0.0, 0.4, row) * smoothstep(1.0, 0.6, row) * (1.0 - smoothstep(0.65, 1.0, vv));
		float near = 1.0 - smoothstep(0.35, 0.9, max(fwidth(kp.x), fwidth(kp.y)));
		float knit = mix(0.55, st, near);
		float rib = 0.5 + 0.5 * cos(UV.x / 0.0104 * 6.2832);
		rib = mix(rib, 0.5, smoothstep(0.4, 0.9, fwidth(UV.x / 0.0104)));
		c = mix(sky_dark_col, sky_col, 0.55 + 0.25 * knit + 0.2 * rib);
		if (k < 0.75) {
			float t = UV2.x;
			float s = max(band(t - 0.74, 0.03), band(t - 0.86, 0.03));
			c = mix(c, mix(c, vec3(0.97, 0.98, 1.0), 0.75), s * 0.85);
		}
		rough = 0.95;
		spec = 0.15;
	} else if (part < 8.5) {
		// emerald wool outside, cream lining in; the capelet's dags are feathers, stitched in gold thread
		float wool = n3(rp * 420.0) * 0.6 + n3(rp * 90.0) * 0.4;
		if (FRONT_FACING) {
			c = mix(green_dark_col, green_col, 0.78 + 0.25 * wool);
			if (k > 0.75) {
				float f = fract(UV.x) - 0.5;
				float t = UV.y;
				float low = smoothstep(0.55, 0.85, t);
				float q = band(f, 0.014) * low;
				float bb = band(fract((t * 8.0 - abs(f) * 5.0)) - 0.5, 0.045) * low * smoothstep(0.035, 0.07, abs(f)) * (1.0 - smoothstep(0.34, 0.44, abs(f)));
				c = mix(c, gold_col * 0.95, max(q, bb * 0.8) * 0.9);
				// a soft shade toward the collar, where the scarf lies
				c *= mix(0.86, 1.0, smoothstep(0.0, 0.2, t));
			} else {
				// the hood: her sun on its back in gold thread (the KayKit hood carries a gold sun there)
				vec3 q = rp - vec3(0.0, 2.11, 0.0);
				if (q.z < -0.07) {
					float r = length(q.xy);
					float a = atan(q.y, q.x);
					float ray = smoothstep(0.7, 0.95, cos(a * 8.0)) * step(0.025, r) * (1.0 - smoothstep(0.034, 0.038, r + 0.006 * (1.0 - cos(a * 8.0))));
					float sun = max(inside(r - 0.016), band(r - 0.0205, 0.0014));
					c = mix(c, gold_col * 0.95, max(sun, ray) * 0.9);
				}
			}
		} else {
			c = lining_col * (0.88 + 0.12 * wool);
		}
		rough = 0.9;
		spec = 0.2;
	} else if (part < 9.5) {
		// a feather: white, tinted toward its tip, a quill, fine barbs; cut round at the end
		float v = UV.x;
		float u = UV.y;
		float tip = sqrt(max(0.0, 1.0 - pow(max(u - 0.65, 0.0) / 0.35, 2.0)));
		if (abs(v) > tip * 0.98) { discard; }
		float barbs = 0.5 + 0.5 * sin((u * 3.0 - abs(v) * 0.4) * 90.0);
		c = mix(feather_col, vcol.rgb, smoothstep(0.35, 0.95, u) * 0.85);
		c *= 0.92 + 0.08 * barbs;
		c = mix(c, vec3(0.95, 0.9, 0.8), (1.0 - smoothstep(0.03, 0.09, abs(v))) * 0.7);
		rough = 0.85;
	} else if (part < 10.5) {
		c = wood_col * (0.85 + 0.2 * n3(rp * vec3(40.0, 900.0, 40.0)));
		rough = 0.6;
	} else {
		// her hands: a fingerless glove of soft brown leather over the hand, the fingers and thumb's tip bare
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cleave_ao(rp);
		rough = 0.55;
		float ax = abs(rp.x);
		if (ax < 1.066 && !(ax > 1.045 && rp.z > 0.035)) {
			c = leather_col * 0.85 * (0.9 + 0.14 * n3(rp * 260.0));
			c = mix(c, gold_col, band(ax - 0.985, 0.0025) * 0.8);
			rough = 0.6;
		}
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(clamp(emit, 0.0, 4.0), vec3(2.2));
}
"""
