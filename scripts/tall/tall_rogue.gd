# The tall Rogue angel, now the Hooded Rogue (Ted, Dec 6 night: the original skins rebuilt on the tall body; Dec 8: "We
# never made an upgrade on the Angel Hooded Rogue model, and I like her, so it would be cool if we could do something
# with her"). A sly, playful angel scout ("whimsy is just as important as beauty"), rebuilt to the finish of the later
# skins: still the Rogue at a glance (emerald and soft brown leather, gold, a hood), now properly tailored.
# Her head (face, hair, the locks escaping the hood) is rogue_angel_head.gd; her wings rogue_wings.gd. Built here:
#   head slot: the hood, up: a deep, soft emerald hood with a cream lining, its rim rolled back and edged in gold braid
#     and standing a little forward over her brow (it shades her face, never hides it), open down her throat; its short
#     gorget lying over the cape's shoulders; a halo-sun embroidered on its back and a long tail (liripipe) hanging
#     down behind with a gold bead and three little feathers at its tip (it swings on its own bone). Her chestnut braid
#     comes out from under it at her left jaw and falls over her shoulder onto her chest, tied off with a gold ring and
#     a white feather tucked in (it swings too);
#   upper: an emerald tunic (long sleeves; its gold-edged V neckline shows a little cleavage), over it a fitted leather
#     jerkin: a deeper V neck, cap sleeves, seamed panels saddle-stitched in gold thread, every edge bound in dark
#     leather, closed down her front with three buckled straps, its hem dipping to a soft point over her hips; a short
#     emerald cape over her shoulders (longer behind, open in front) with a gold-embroidered border of little feathers,
#     fastened at her collarbones by two gilt feather clasps on a fine chain; leather gauntlet gloves with flared,
#     gold-trimmed cuffs;
#   lower: the tunic's short skirt cut in feather dags (each dag's quill and barbs stitched in gold), slit front and back;
#     a slung hip belt with a gold buckle, two buckled pouches at her front hips and a small one behind, a dagger across
#     the small of her back (a halo-ring pommel); knee-high riding boots with turned-down cuffs, buckled straps, a
#     gold-stitched feather up the outside of each and real soles; a second dagger tucked in her right boot.
# What sways is bone-driven (Sway, a SkeletonModifier3D, as krampus.gd's coat panels): the cape's front and back on
# bones of their own on the chest, the hood's back and its tail on bones on the head, the braid on another on the chest
# (the helper bones, their names and their order are Characters.HELPER_BONES': keep them exactly as they are; the stand-in
# bones each is written with are listed in Sway.BONES). Each is a damped spring pushed by gravity and her own motion,
# and may only swing out from her, never in.
# Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left, the T-pose), skinned by K's Bag; the
# figure is tall_figure.gd's (F), everything over it placed with F's surface helpers and skinned by F's rule.
# The plain Rogue (TallRogue) and the Hooded Rogue (tall_rogue_hooded.gd) are the same character now: both heads are the
# hooded one (the Wardrobe lists only the Hooded Rogue's head; her upper and lower are listed as the Rogue's).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/rogue_angel_head.gd")
const WINGS = preload("res://scripts/tall/rogue_wings.gd")
const NAME := "TallRogue"
const LABEL := "Rogue"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""

# Colours as seen (the shaders turn them linear). The KayKit Rogue's emerald, leather browns, sky blue and gold.
const PALETTE := {
	"skin": "#f0c8a6",
	"green": "#1d7f4f", "green_dark": "#0a3a22", "green_light": "#5cc98f",
	"lining": "#efe2c0",
	"leather": "#8c5532", "leather_dark": "#3c2215", "leather_light": "#c08a58",
	"jerkin": "#80502d",
	"boot": "#4c2d1b",
	"leggings": "#5a4032",
	"gold": "#f2bd48", "gold_dark": "#8a5512",
	"steel": "#d6dde6",
	"sky": "#7cc3f3", "sky_dark": "#3b7fbf",
	"wood": "#6a4325",
	"feather": "#fbfaf5",
}

# Part ids (CUSTOM0.w), painted by SHADER
const P_SKIN := 0.0
const P_TUNIC := 1.0       # emerald cloth: the tunic and its sleeves
const P_LEATHER := 2.0     # COLOR.rgb its colour; COLOR.a: 1 tooled (round her), 0.8 tooled (round a leg), 0.5 plain
const P_LEGGINGS := 3.0    # (Characters.LEGS_IN_UPPER: the legs in Rogue_Body are this part)
const P_GOLD := 4.0        # COLOR.a: 1 plain, 0.5 braid
const P_STEEL := 5.0       # COLOR.a < 0.75: a sky-blue gem
const P_LINING := 6.0      # the cream wool of a lining turned out (the hood's rolled rim)
const P_CAPE := 8.0        # emerald wool, cream lining inside; COLOR.a 1 the cape (UV metres from its edges), 0.5 the hood
const P_FEATHER := 9.0     # a vane (UV.x across -1..1, UV.y along); COLOR.rgb its tip's colour
const P_WOOD := 10.0
const P_HAND := 11.0       # the gloved hand (the figure's hand, leather all over)
const P_SKIRT := 12.0      # the tunic's skirt (UV: dags, rows)
const P_JERKIN := 13.0     # COLOR.a 1 the body (UV.x metres round from its left front edge, UV.y its hem's height, UV2.x the
                           # ring's length), 0.5 a cap sleeve, 0.25 the dark binding round its edges
const P_BOOT := 14.0       # COLOR.a 1 the boot, 0.75 its cuff, 0.25 the sole

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	add_as(sk, slot, role, skin_hex, true)


# (the Hooded Rogue's script calls this with hooded = true; the plain Rogue is the same character now)
static func add_as(sk: Skeleton3D, slot: String, role: String, skin_hex: String, hooded: bool) -> void:
	_figure()
	_add_as(sk, slot, role, skin_hex, hooded)
	_unfigure()


# Her figure (Sara, S5): a D cup; the tunic's V neckline (NECK_V: its point, half width at the top, shape) shows a
# little cleavage inside the jerkin's deeper V.
const NECK_V := [1.674, 0.074, 1.15]


static func _figure() -> void:
	F.use_cup(F.CUP_D)
	F.use_open(NECK_V[0], NECK_V[1], NECK_V[2])


static func _unfigure() -> void:
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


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
			H.add(sk, role, pal)
			K.put(sk, "Rogue_Hood", remap.call(_hood_mesh()), two)
			K.put(sk, "Rogue_Braid", remap.call(_braid_mesh()), H.material(true, pal))
			if sway and sk.get_node_or_null("RogueSway") == null:
				var s := Sway.new()
				s.name = "RogueSway"
				s.hooded = hooded
				sk.add_child(s)
		"upper":
			K.put(sk, "Rogue_Body", _body_mesh(), one)
			K.put(sk, "Rogue_Bare", _bare_mesh(), material(skin, false, true))
			K.put(sk, "Rogue_Jerkin", _jerkin_mesh(), one)
			K.put(sk, "Rogue_Cape", remap.call(_cape_mesh()), two)
			K.put(sk, "Rogue_Trims", _trims_mesh(), one)
		"lower":
			K.put(sk, "Rogue_Skirt", _skirt_mesh(), two)
			K.put(sk, "Rogue_Legs", _legs_mesh(), one)
			K.put(sk, "Rogue_Gear", _gear_mesh(), two)


static func hull() -> PackedVector3Array:
	return hull_as(true)


# The hood's points above y 1.97 in head-bone space (the halo sits on the hood), drawn a fifth in toward her middle
# across: a halo is sized by the head's width, and the hood's full width made hers big, its twinkles blobs.
static func hull_as(_hooded: bool) -> PackedVector3Array:
	if _cache.has("hood_hull"):
		return _cache["hood_hull"]
	_figure()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for row: Array in _hood_grid()["rows"]:
		for p: Vector3 in row:
			if p.y > 1.97:
				out.append(to_bone * Vector3(p.x * 0.8, p.y, p.z))
	_unfigure()
	_cache["hood_hull"] = out
	return out


# She wears her team's halos (no crown of her own): the golden halo, fitted to her hood.
static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return load("res://scripts/characters.gd")._crown("halo", ROLE, false, hull_pts)


static func wings(skin := "") -> Node3D:
	return WINGS.wings(skin)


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


# ================================================================ the cape's ground: her torso and arms in the jerkin

# The figure's torso and arms a jerkin's thickness out (no hands, head or legs) as triangles, for laying the cape on her.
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
	F.torso(b, 48, 1.0, JERK_D + 0.005)
	for side: float in [-1.0, 1.0]:
		F.arm_tube(b, side, F.ARM_X0, 0.985, JERK_D + 0.004, 20, false)
	_cache["body_faces"] = b.faces()
	return _cache["body_faces"]


# Weights a share k of the way from one set to another (both normalised), the four strongest kept.
static func _blend_w(a: Dictionary, c: Dictionary, k: float) -> Dictionary:
	if k <= 0.0:
		return a
	if k >= 1.0:
		return c
	var out := {}
	for key in a:
		out[key] = float(a[key]) * (1.0 - k)
	for key in c:
		out[key] = float(out.get(key, 0.0)) + float(c[key]) * k
	return F._top4(out)


# ================================================================ the body: tunic, sleeves, gloved hands, leggings

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.group()
	b.paint(Color(1, 1, 1), P_TUNIC)
	F.torso(b, 32, 1.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_TUNIC)
		F.arm(b, side, -1.0, 18)
		b.group()
		b.paint(Color(1, 1, 1), P_HAND)
		F.hand(b, side)
		b.group()
		b.paint(Color(1, 1, 1), P_LEGGINGS)
		# (only down into the boot: the rest of the leg is never seen)
		F.leg_tube(b, side, 1.06, BOOT_TOP - 0.07, 0.0, 20, true)
	_split_bare(F.true_normals(b, b.commit(), true))
	return _cache["body"]


# Her bare skin in the tunic's V (and its stitched edge) is its own mesh, drawn with the same shader but taking no
# shadows, as her head's neck is: next to the shadowless neck the shadowed skin drew a line round the base of her
# throat. The tunic's triangles with any corner in that skin or on its edge go to it, so where the two meshes part is
# just under the edge, in the cloth.
static func _bare_mesh() -> ArrayMesh:
	if not _cache.has("bare"):
		_body_mesh()
	return _cache["bare"]


static func _bare_at(p: Vector3) -> bool:
	if p.z <= 0.0 or absf(p.x) > 0.13:
		return false
	var nl: float = NECK_V[0] + (F.NECK_Y - NECK_V[0]) * pow(minf(absf(p.x) / NECK_V[1], 1.0), NECK_V[2])
	return nl - p.y < 0.012


static func _split_bare(m: ArrayMesh) -> void:
	var arr := m.surface_get_arrays(0)
	var custom: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var bare := PackedByteArray()
	bare.resize(custom.size() / 4)
	for i in bare.size():
		var part := custom[i * 4 + 3]
		var p := Vector3(custom[i * 4], custom[i * 4 + 1], custom[i * 4 + 2])
		bare[i] = 1 if (part > 0.5 and part < 1.5 and _bare_at(p)) else 0
	var keep := PackedInt32Array()
	var skin := PackedInt32Array()
	for t in idx.size() / 3:
		var a := idx[t * 3]
		var b := idx[t * 3 + 1]
		var c := idx[t * 3 + 2]
		if bare[a] + bare[b] + bare[c] > 0:
			skin.append_array([a, b, c])
		else:
			keep.append_array([a, b, c])
	for pair: Array in [["body", keep], ["bare", skin]]:
		arr[Mesh.ARRAY_INDEX] = pair[1]
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		_cache[pair[0]] = out


# ================================================================ the jerkin

const JERK_D := 0.008           # its distance out from the tunic
const JERK_TOP := 1.906         # its top edge round the back of her neck (over the arm's root on her shoulder)
# The V neck: [y, half its opening]; below the point its fronts meet down her middle (closed by the straps).
const JERK_V := [[1.585, 0.0], [1.64, 0.02], [1.7, 0.038], [1.76, 0.054], [1.82, 0.068], [1.87, 0.08], [1.906, 0.088]]
const JERK_COLS := 48
const STRAPS := [1.535, 1.47, 1.405]


static func _jerk_open(y: float) -> float:
	if y <= float(JERK_V[0][0]):
		return 0.0
	return K.curve(JERK_V, y)


# Its hem by torso_point's angle: level round her hips, dipping to a soft point at her front middle, a touch higher
# behind.
static func _jerk_hem(a: float) -> float:
	var fr := maxf(sin(a), 0.0)
	return lerpf(1.158, 1.108, pow(fr, 8.0)) + 0.008 * maxf(-sin(a), 0.0)


# How far out from the figure: fitted over the tunic, easing out over the skirt's band below her waist.
static func _jerk_d(y: float) -> float:
	return lerpf(JERK_D, maxf(JERK_D, K.curve(SKIRT_EASE, y) + 0.009), smoothstep(1.44, 1.34, y))


# The figure's own rule, handed to the skirt's below her waist (so over the band it rides as the band does).
static func _jerk_w(p: Vector3) -> Dictionary:
	return _blend_w(F.body_weights(p), _skirt_w(p), smoothstep(1.36, 1.24, p.y))


# The jerkin's grid: rows from the hem up, columns from her left front edge round her back to her right one.
static func _jerk_grid() -> Dictionary:
	if _cache.has("jerk_grid"):
		return _cache["jerk_grid"]
	var ys_all: Array = F.torso_ys(1.3, JERK_TOP)
	# (rows at least 1.1 cm apart: the figure's are close at her bust for the neckline, which the jerkin doesn't need)
	var ys_up := [ys_all[0]]
	for k in range(1, ys_all.size()):
		if float(ys_all[k]) - float(ys_up[-1]) >= 0.011 or k == ys_all.size() - 1:
			ys_up.append(ys_all[k])
	var rows := []
	var uvs := []
	var lens := []
	var nlow := 5
	for i in nlow + ys_up.size():
		var row := []
		var y_shared: float = ys_up[i - nlow] if i >= nlow else 0.0
		for j in JERK_COLS + 1:
			var s := float(j) / JERK_COLS
			var y := y_shared
			var a: float
			if i < nlow:
				# (below 1.3 each column runs down to its own hem)
				a = lerpf(PI * 0.5, PI * 0.5 - TAU, s)
				y = lerpf(_jerk_hem(a), 1.3, float(i) / nlow)
			var xe := _jerk_open(y)
			var a0 := F.front_a(y, xe) if xe > 0.0 else PI * 0.5
			var a1 := (F.front_a(y, -xe) if xe > 0.0 else PI * 0.5) - TAU
			a = lerpf(a0, a1, s)
			var d := _jerk_d(y) - 0.003 * F._root_dip(y, a) / F.ROOT_DIP
			row.append(F.torso_out(y, a, d, 1.0))
		rows.append(row)
	for i in rows.size():
		var row: Array = rows[i]
		var acc := 0.0
		var ur := []
		for j in row.size():
			if j > 0:
				acc += (row[j] as Vector3).distance_to(row[j - 1])
			ur.append(acc)
		lens.append(acc)
		uvs.append(ur)
	_cache["jerk_grid"] = {"rows": rows, "arc": uvs, "len": lens}
	return _cache["jerk_grid"]


static func _jerkin_mesh() -> ArrayMesh:
	if _cache.has("jerkin"):
		return _cache["jerkin"]
	var g := _jerk_grid()
	var rows: Array = g["rows"]
	var b := K.Bag.new()
	b.use(_jerk_w)
	b.paint(Color(PALETTE["jerkin"], 1.0), P_JERKIN)
	var uvs := []
	var uv2s := []
	for i in rows.size():
		var ur := []
		var u2 := []
		for j in JERK_COLS + 1:
			var a := lerpf(PI * 0.5, PI * 0.5 - TAU, float(j) / JERK_COLS)
			ur.append(Vector2(float(g["arc"][i][j]), _jerk_hem(a)))
			u2.append(Vector2(float(g["len"][i]), 0.0))
		uvs.append(ur)
		uv2s.append(u2)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), false, uvs, uv2s)
	# the cap sleeves: over the shoulder to just past the joint (the figure's own arm, a jerkin's thickness out)
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(PALETTE["jerkin"], 0.5), P_JERKIN)
		F.arm_tube(b, side, F.ARM_X0, 0.36, JERK_D + 0.0006, 18, false)
	# the dark binding round every edge: the front edges (where they part), the top, the hem, the sleeves' ends
	b.paint(Color(PALETTE["leather_dark"], 0.25), P_JERKIN)
	var top: Array = rows[rows.size() - 1]
	var hem: Array = rows[0]
	b.use(_jerk_w)
	b.group()
	b.round_tube(_lift(hem, 0.0015), Vector3.UP, 4, func(_t: float) -> float: return 0.0042, true)
	b.use(F.rule())
	b.group()
	b.round_tube(_lift(top, 0.0015), Vector3.UP, 4, func(_t: float) -> float: return 0.0042, true)
	for j: int in [0, JERK_COLS]:
		var edge := []
		for i in rows.size():
			var p: Vector3 = rows[i][j]
			if _jerk_open(p.y) > 0.001 or i == rows.size() - 1:
				edge.append(p + Vector3(0, 0, 0.0015))
		if edge.size() > 1:
			edge.push_front(F.torso_out(float(JERK_V[0][0]) - 0.004, PI * 0.5, JERK_D + 0.0015, 1.0))
			b.group()
			b.round_tube(edge, Vector3.FORWARD, 4, func(_t: float) -> float: return 0.0038, true)
	for side: float in [-1.0, 1.0]:
		var ring := []
		for k in 19:
			ring.append(F.arm_point(side, 0.358, TAU * k / 18.0, JERK_D + 0.0022))
		b.group()
		b.round_tube(ring, Vector3.UP, 4, func(_t: float) -> float: return 0.0042, false)
	_cache["jerkin"] = b.commit()
	return _cache["jerkin"]


# Points moved out from her middle (in x and z) by d.
static func _lift(pts: Array, d: float) -> Array:
	var out := []
	for p: Vector3 in pts:
		out.append(p + Vector3(p.x, 0.0, p.z).normalized() * d)
	return out


# ================================================================ the trims: the jerkin's straps, the gloves' cuffs

static func _trims_mesh() -> ArrayMesh:
	if _cache.has("trims"):
		return _cache["trims"]
	var b := K.Bag.new()
	b.use(F.rule())
	# ---- three buckled straps across the jerkin's front, below the V: dark leather, a gold buckle on her left
	for y: float in STRAPS:
		var n := 11
		var rows := [[], [], [], []]
		for k in n:
			var x := lerpf(-0.036, 0.05, float(k) / (n - 1))
			for r in 4:
				var yy: float = y + float([0.0085, 0.0095, -0.0095, -0.0085][r])
				var dd := JERK_D + (0.0012 if r == 0 or r == 3 else 0.0042)
				rows[r].append(F.torso_front(yy, x, dd, 1.0))
		b.paint(Color(PALETTE["leather_dark"], 0.5), P_LEATHER)
		b.group()
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), false)
		# the buckle: a rounded gold frame and its prong
		var bc := F.torso_front(y, 0.024, JERK_D + 0.0065, 1.0)
		var bn := F.torso_normal(y, F.front_a(y, 0.024), 1.0)
		var bx := Vector3.UP.cross(bn).normalized() * -1.0
		var frame := []
		for k in 17:
			var a := TAU * k / 16.0
			var c := cos(a)
			var s := sin(a)
			frame.append(bc + bx * signf(c) * pow(absf(c), 0.6) * 0.0085 + Vector3.UP * signf(s) * pow(absf(s), 0.6) * 0.0135)
		b.paint(Color(PALETTE["gold"]), P_GOLD)
		b.group()
		b.round_tube(frame, bn, 5, func(_t: float) -> float: return 0.0017, false)
		b.group()
		b.round_tube([bc - bx * 0.0085 + bn * 0.0012, bc + bx * 0.004 + bn * 0.0022], bn, 4, func(_t: float) -> float: return 0.0012, true)
	# ---- the gloves' gauntlet cuffs: flaring from the wrist, a gold-corded rolled edge, a lip of lining inside
	for side: float in [-1.0, 1.0]:
		var rings := []
		var spec := [[0.862, 0.011], [0.86, 0.0165], [0.866, 0.0188], [0.9, 0.0145], [0.94, 0.0092], [0.972, 0.0052], [0.988, 0.0042]]
		for e in spec:
			var ring := []
			for k in 22:
				ring.append(F.arm_point(side, float(e[0]), TAU * k / 22.0, float(e[1])))
			rings.append(ring)
		b.paint(Color(PALETTE["leather"], 0.5), P_LEATHER)
		b.group()
		b.tube(rings, false)
		var cord := []
		for k in 23:
			cord.append(F.arm_point(side, 0.8635, TAU * k / 22.0, 0.0182))
		b.paint(Color(PALETTE["gold"], 0.5), P_GOLD)
		b.group()
		b.round_tube(cord, Vector3.UP, 4, func(_t: float) -> float: return 0.0019, false)
	_cache["trims"] = b.commit()
	return _cache["trims"]


# ================================================================ the cape

const CAPE_C := Vector3(0.0, 1.79, -0.01)   # the centre its rays are cast from
const CAPE_COLS := 64
const CAPE_ROWS := 14
const CAPE_TOP := 0.75                     # the collar: radians up from level (round her neck, under the gorget)


# The hem's elevation (radians, from CAPE_C) at phi (0 her front, PI / 2 her left): over her bust in front, over the
# shoulder and the top of the arm at the sides, down to the middle of her back behind.
static func _cape_hem(phi: float) -> float:
	var c := cos(phi)
	var s := absf(sin(phi))
	var fb := lerpf(-0.6, -1.12, smoothstep(0.3, -0.75, c))
	return lerpf(fb, 0.4, smoothstep(0.5, 0.95, s))


# It is open in front: column j of row t (0 the collar, 1 the hem) sits at _cape_phi, from one front edge round her
# back to the other, the gap widening from CAPE_OPEN.x at the collar to CAPE_OPEN.y at the hem.
const CAPE_OPEN := Vector2(0.36, 0.8)


static func _cape_open(t: float) -> float:
	return lerpf(CAPE_OPEN.x, CAPE_OPEN.y, pow(t, 0.8))


static func _cape_phi(j: float, t: float) -> float:
	var o := _cape_open(t)
	return o + (TAU - 2.0 * o) * j / CAPE_COLS


# The cape's points: rows from the collar to the hem, CAPE_COLS + 1 columns round her (front edge to front edge), laid
# on her (in the jerkin): each a ray from CAPE_C cast in from outside onto her torso and arms, then stood off her along
# the surface's normal and smoothed (stiff wool bridges her hollows), never nearer her than CAPE_CLEAR.
const CAPE_CLEAR := 0.008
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
			var e := lerpf(CAPE_TOP, e1, pow(t, 0.85))
			var d := Vector3(sin(phi) * cos(e), sin(e), cos(phi) * cos(e))
			var h := _hit(tm, CAPE_C + d * 0.75, CAPE_C)
			var p: Vector3 = h[0] if not h.is_empty() else lastp
			var n: Vector3 = h[1] if not h.is_empty() else lastn
			lastp = p
			lastn = n
			hits[i].append(p)
			nrms[i].append(n)
			# (further off her toward the hem: it hangs a little free)
			var off := 0.006 + 0.008 * t + 0.016 * t * t
			rows[i].append(p + n * off)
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
	for i in rows.size():
		for j in CAPE_COLS + 1:
			var hp: Vector3 = hits[i][j]
			var n: Vector3 = nrms[i][j]
			var p: Vector3 = rows[i][j]
			var dd := (p - hp).dot(n)
			var need := CAPE_CLEAR + 0.006 * float(i) / CAPE_ROWS
			if dd < need:
				rows[i][j] = p + n * (need - dd)
	# metres along each row from the nearer front edge, and down each column from the hem (the border's embroidery)
	var uvs := []
	for i in rows.size():
		var acc := [0.0]
		for j in range(1, CAPE_COLS + 1):
			acc.append(float(acc[j - 1]) + (rows[i][j] as Vector3).distance_to(rows[i][j - 1]))
		var total: float = acc[CAPE_COLS]
		var ur := []
		for j in CAPE_COLS + 1:
			ur.append(Vector2(minf(float(acc[j]), total - float(acc[j])), 0.0))
		uvs.append(ur)
	for j in CAPE_COLS + 1:
		var acc := 0.0
		for i in range(rows.size() - 1, -1, -1):
			if i < rows.size() - 1:
				acc += (rows[i][j] as Vector3).distance_to(rows[i + 1][j])
			uvs[i][j] = Vector2((uvs[i][j] as Vector2).x, acc)
	_cache["cape_grid"] = {"rows": rows, "uvs": uvs}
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
	var g := _cape_grid()
	var rows: Array = g["rows"]
	var b := K.Bag.new()
	b.use(_cape_w)
	b.paint(Color(1, 1, 1, 1), P_CAPE)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - CAPE_C, false, g["uvs"])
	# a soft rolled edge in the wool down each front edge and round the hem, a fine gold cord along it
	var hem := []
	for j in CAPE_COLS + 1:
		hem.append(rows[rows.size() - 1][j])
	var runs := [hem]
	for j: int in [0, CAPE_COLS]:
		var e := []
		for i in rows.size():
			e.append(rows[i][j])
		runs.append(e)
	for run: Array in runs:
		var path := []
		for p: Vector3 in run:
			path.append(p + (p - CAPE_C).normalized() * 0.0008)
		b.paint(Color(1, 1, 1, 0.75), P_CAPE)
		b.group()
		b.round_tube(path, Vector3.UP, 4, func(_t: float) -> float: return 0.0046, true)
		var cord := []
		for p: Vector3 in run:
			cord.append(p + (p - CAPE_C).normalized() * 0.0048)
		b.paint(Color(PALETTE["gold"], 0.5), P_GOLD)
		b.group()
		b.round_tube(cord, Vector3.UP, 4, func(_t: float) -> float: return 0.0017, true)
	# the clasps: a gilt feather on each front edge (pointing up and out over her collarbone), a round boss set with a
	# sky-blue stone where it is sewn on, a fine gold chain between them across her chest
	var ci := 3
	var ends := []
	for j: int in [0, CAPE_COLS]:
		var p: Vector3 = rows[ci][j]
		var n: Vector3 = (p - CAPE_C)
		n.y *= 0.3
		n = n.normalized()
		var side := signf(p.x)
		var boss := p + n * 0.006 + Vector3(-side * 0.004, 0.0, 0.0)
		b.paint(Color(PALETTE["gold"]), P_GOLD)
		_lathe(b, boss - n * 0.004, n, [[0.0, 0.0], [0.011, 0.0], [0.0115, 0.0025], [0.009, 0.0048], [0.0, 0.0056]], 12)
		b.paint(Color(PALETTE["sky"], 0.5), P_STEEL)
		b.group()
		b.blob(boss + n * 0.0052, 3, 8, func(q: Vector3) -> Vector3: return Vector3(q.x * 0.0045, q.y * 0.0045, q.z * 0.0045) + n * maxf(q.dot(n), 0.0) * 0.001)
		var fd := (Vector3(side * 0.85, 0.75, 0.0)).normalized()
		_gilt_feather(b, boss + fd * 0.008, fd, n, 0.05, 0.016)
		ends.append(boss - Vector3(side * 0.008, 0.002, 0.0) + n * 0.002)
	var a0: Vector3 = ends[0]
	var a1: Vector3 = ends[1]
	var links := 7
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	for k in links:
		var t := (float(k) + 0.5) / links
		var c := a0.lerp(a1, t) + Vector3(0.0, -0.022 * sin(PI * t), 0.006 * sin(PI * t))
		var along := (a1 - a0).normalized()
		var nn := along.cross(Vector3.UP).normalized() if k % 2 == 0 else Vector3.UP
		var lp := []
		for q in 9:
			var an := TAU * q / 8.0
			lp.append(c + along * cos(an) * 0.0055 + along.cross(nn).normalized() * sin(an) * 0.0032)
		b.group()
		b.round_tube(lp, nn, 4, func(_t: float) -> float: return 0.0011, false)
	_cache["cape"] = b.commit()
	return _cache["cape"]


# A gilt feather: a flat gold vane round a raised quill, from `root` along `dir`, its face toward `nrm`, curled a
# little toward its tip; barbs cut in it as ridges.
static func _gilt_feather(b, root: Vector3, dir: Vector3, nrm: Vector3, len: float, wid: float) -> void:
	var d := dir.normalized()
	var sd := d.cross(nrm).normalized()
	var up := sd.cross(d).normalized()
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	var rows := []
	var n := 9
	for i in n + 1:
		var t := float(i) / n
		var c := root + d * len * t + up * len * 0.1 * t * t
		var w := wid * 0.5 * sin(PI * pow(t, 0.8)) * (1.0 - 0.25 * t)
		var row := []
		for v: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			var ridge := 0.0006 * cos(v * 9.0 + t * 30.0) * (1.0 - absf(v))
			row.append(c + sd * w * v + up * (0.0022 * (1.0 - v * v) + ridge))
		rows.append(row)
	b.group()
	b.grid(rows, func(_p: Vector3) -> Vector3: return up, false)
	# its underside (a gilt plate has a back)
	var back := []
	for r: Array in rows:
		var rr := []
		for q: Vector3 in r:
			rr.append(q - up * 0.0026)
		back.append(rr)
	b.group()
	b.grid(back, func(_p: Vector3) -> Vector3: return -up, false)
	b.group()
	b.round_tube([root - d * 0.004, root + d * len * 0.92 + up * len * 0.085], up, 5, func(t: float) -> float: return 0.0016 * (1.0 - 0.6 * t), true)


# The cape's surface at angle phi and height y: [point, outward normal] (the column nearest phi, its rows searched).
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


# Whether phi (0 her front) at height y is over the cape (inside its span round her, above its hem).
static func _on_cape(phi: float, y: float) -> bool:
	var rows: Array = _cape_grid()["rows"]
	var o := _cape_open(clampf((1.9 - y) / 0.3, 0.0, 1.0))
	var f := fposmod(phi, TAU)
	if f < o or f > TAU - o:
		return false
	var at: Array = _cape_at(phi, y)
	return absf((at[0] as Vector3).y - y) < 0.01 and y > (rows[CAPE_ROWS][0] as Vector3).y - 0.5


# ================================================================ the hood, up

# Fitted round her head in horizontal slices: each ring a ray cast in toward the head's axis at that height from
# outside (onto her face, hair and locks, her neck and jaw), stood off it by the hood's ease. Round her face the rings
# are open (the opening, OPEN_*), so her face is framed, never covered; the rim stands a little forward over her brow;
# above her hair they close over into a soft dome whose back is drawn out into its tail. Below the slices its gorget is
# laid down onto her shoulders (its hem up on them at the sides, so it never sticks out over her arms), its front open
# wide down her throat (the cape's clasps show).
const HOOD_Y0 := 1.97           # the lowest slice
const HOOD_COLS := 44
const OPEN_C := 2.045           # the opening's middle height
const OPEN_UP := 0.14          # its reach up (over her fringe: the rim lies on her hair at the top of her forehead)
const OPEN_DN := 0.215          # (down past her chin)
const OPEN_A := 1.24            # its half angle at the middle (radians round from her front)
const GORGET_ROWS := 6


static func _open_a(y: float) -> float:
	var u := (y - OPEN_C) / (OPEN_UP if y > OPEN_C else OPEN_DN)
	if absf(u) >= 1.0:
		return 0.0
	return OPEN_A * pow(1.0 - u * u, 0.5)


# The gorget's hem: its height at phi (0 her front): up on her shoulders at her sides, lower over her back.
static func _gorget_hem(phi: float) -> float:
	var c := cos(phi)
	var s := absf(sin(phi))
	return lerpf(lerpf(1.865, 1.835, smoothstep(0.2, -0.9, c)), 1.905, smoothstep(0.45, 0.9, s))


static func _hood_grid() -> Dictionary:
	if _cache.has("hood_grid"):
		return _cache["hood_grid"]
	var faces := H.surface_faces()
	faces.append_array(_cape_faces())
	var tm := _tm_of(faces)
	var top_y := H.crown_point().y
	var ys := []
	var y := HOOD_Y0
	while y < top_y - 0.016:
		ys.append(y)
		y += 0.0125 if y < 2.17 else 0.0105
	var cut := ys.size()
	var y_cut: float = ys[-1]
	var y_peak := top_y + 0.02
	for k in range(1, 8):
		ys.append(lerpf(y_cut, y_peak, float(k) / 7.0))
	var rows := []
	var hitr := []
	for i in ys.size():
		var yy: float = ys[i]
		var zc := H.HEAD_C.z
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
			var rim_k := exp(-pow(minf(phi, TAU - phi) - oa, 2.0) / 0.35) if oa > 0.0 else 0.0
			var ease := 0.017 + 0.02 * back * smoothstep(2.0, 2.12, yy) + 0.008 * back + 0.002 * smoothstep(2.12, 2.24, yy) 					+ 0.01 * rim_k * smoothstep(1.97, 2.03, yy)
			hr.append(r0)
			row.append(r0 + ease)
		rows.append(row)
		hitr.append(hr)
	# smoothed round and up (soft wool, not every lock of hair under it), never nearer than its least ease
	for it in 6:
		var sm := []
		for i in rows.size():
			var row := []
			for j in HOOD_COLS + 1:
				var s := float(rows[i][j]) * 2.0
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
	for i in cut:
		for j in HOOD_COLS + 1:
			var near := 0.0
			for di in range(-1, 2):
				for dj in range(-1, 2):
					var ii := clampi(i + di, 0, cut - 1)
					var jj := clampi(j + dj, 0, HOOD_COLS)
					near = maxf(near, float(hitr[ii][jj]))
			rows[i][j] = maxf(float(rows[i][j]), near + 0.011)
	# behind, the wool hangs straight down off the back of her head instead of following it in to her nape
	for i in range(cut - 2, -1, -1):
		for j in HOOD_COLS + 1:
			var phi := lerpf(_open_a(float(ys[i])), TAU - _open_a(float(ys[i])), float(j) / HOOD_COLS)
			var k := lerpf(0.85, 0.985, smoothstep(0.0, -0.8, cos(phi)))
			rows[i][j] = maxf(float(rows[i][j]), float(rows[i + 1][j]) * k)
	# into points; the dome's radii shrink to its top, which leans back; the rim stands forward over her brow
	var pts := []
	var oas := []
	var r_cut: Array = rows[cut - 1]
	for i in ys.size():
		var yy: float = ys[i]
		var s := clampf((yy - y_cut) / (y_peak - y_cut), 0.0, 1.0)
		var zc := H.HEAD_C.z - 0.045 * s * s
		var oa := _open_a(yy)
		var row := []
		for j in HOOD_COLS + 1:
			var phi := lerpf(oa, TAU - oa, float(j) / HOOD_COLS)
			var r: float = rows[i][j] if i < cut else float(r_cut[j]) * pow(maxf(1.0 - s * s, 0.0), 0.55)
			var p := Vector3(sin(phi) * r, yy, zc + cos(phi) * r)
			var near_rim := exp(-pow(minf(phi, TAU - phi) - oa, 2.0) / 0.2) if oa > 0.0 else 0.0
			p += Vector3(0.0, -0.004, 0.03) * near_rim * smoothstep(2.03, 2.14, yy)
			row.append(p)
		pts.append(row)
		oas.append(oa)
	# the dome's top drawn back into a soft point, where the tail starts
	var anchor := Vector3(0.0, y_peak - 0.03, H.HEAD_C.z - 0.08)
	var tip := anchor + Vector3(0.0, -0.006, -0.075)
	for i in pts.size():
		for j in HOOD_COLS + 1:
			var p: Vector3 = pts[i][j]
			var w := exp(-p.distance_squared_to(anchor) / (0.085 * 0.085))
			pts[i][j] = p + (tip - anchor) * w
	# the gorget: rings from the lowest slice down to its hem (each column its own height: lower behind, up on her
	# shoulders at the sides), each point a ray cast in toward the head's axis at that height onto her neck, the
	# cape and her shoulders, hanging straight (never drawn in under the ring above), the opening narrowing a little
	var gfaces := faces.duplicate()
	gfaces.append_array(_body_faces())
	var gtm := _tm_of(gfaces)
	var grows := []
	var gys := []
	var goas := []
	var prev: Array = pts[0]
	var oa0: float = oas[0]
	for g in range(1, GORGET_ROWS + 1):
		var t := float(g) / GORGET_ROWS
		var oa := lerpf(oa0, 0.95, t)
		var row := []
		var ysum := 0.0
		for j in HOOD_COLS + 1:
			var phi := lerpf(oa, TAU - oa, float(j) / HOOD_COLS)
			var yy := lerpf(HOOD_Y0, _gorget_hem(phi), t)
			var ax := Vector3(0.0, yy, H.HEAD_C.z)
			var d := Vector3(sin(phi), 0.0, cos(phi))
			var pp: Vector3 = prev[j]
			var rp := Vector2(pp.x, pp.z - H.HEAD_C.z).length()
			var r := rp
			var h := _hit(gtm, ax + d * 0.5, ax)
			if not h.is_empty():
				r = ((h[0] as Vector3) - ax).length() + 0.011 + 0.003 * t
			r = clampf(maxf(r, rp * 0.97), 0.0, lerpf(0.15, 0.19, smoothstep(0.0, -0.8, cos(phi))))
			var q := ax + d * r
			row.append(q)
			ysum += q.y
		for it in 4:
			var sm := [row[0]]
			for j in range(1, HOOD_COLS):
				sm.append((row[j - 1] as Vector3) * 0.25 + (row[j] as Vector3) * 0.5 + (row[j + 1] as Vector3) * 0.25)
			sm.append(row[HOOD_COLS])
			row = sm
		# (and after smoothing, never in under the ring above: a row tucked in under the one above showed the lining's
		# cream from outside, torn along where the cape came through it)
		for j in HOOD_COLS + 1:
			var q: Vector3 = row[j]
			var pq: Vector3 = prev[j]
			var rq := Vector2(q.x, q.z - H.HEAD_C.z)
			var need := Vector2(pq.x, pq.z - H.HEAD_C.z).length() + 0.001
			if rq.length() < need and rq.length() > 1e-5:
				rq = rq.normalized() * need
				row[j] = Vector3(rq.x, q.y, rq.y + H.HEAD_C.z)
		grows.append(row)
		gys.append(ysum / (HOOD_COLS + 1))
		goas.append(oa)
		prev = row
	grows.reverse()
	gys.reverse()
	goas.reverse()
	_cache["hood_grid"] = {"rows": grows + pts, "ys": gys + ys, "oas": goas + oas, "dome": 7}
	return _cache["hood_grid"]


# The hood's radius at height y, angle phi (0 her front) round the head's axis; -1 where it is open (or out of range).
static func _hood_r(y: float, phi: float) -> float:
	var g := _hood_grid()
	var ys: Array = g["ys"]
	var rows: Array = g["rows"]
	var oas: Array = g["oas"]
	if y < float(ys[0]) or y > float(ys[ys.size() - 1 - int(g["dome"])]):
		return -1.0
	var i := 0
	while i < ys.size() - 2 and float(ys[i + 1]) < y:
		i += 1
	var oa := maxf(float(oas[i]), float(oas[i + 1]))
	var f := fposmod(phi, TAU)
	if f < oa or f > TAU - oa:
		return -1.0
	var jf := (f - oa) / maxf(TAU - 2.0 * oa, 1e-4) * HOOD_COLS
	var j := clampi(int(jf), 0, HOOD_COLS - 1)
	var p0: Vector3 = (rows[i][j] as Vector3).lerp(rows[i][j + 1], jf - j)
	var p1: Vector3 = (rows[i + 1][j] as Vector3).lerp(rows[i + 1][j + 1], jf - j)
	var t := clampf((y - float(ys[i])) / maxf(float(ys[i + 1]) - float(ys[i]), 1e-5), 0.0, 1.0)
	var p := p0.lerp(p1, t)
	return Vector2(p.x, p.z - H.HEAD_C.z).length()


static func _hood_w(p: Vector3) -> Dictionary:
	var w := K.auto_weights(p, ["chest", "head"])
	var k := 0.5 * smoothstep(-0.03, -0.15, p.z - H.HEAD_C.z) * smoothstep(2.02, 2.22, p.y)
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
	# (UV: metres round from the nearer side of the opening, and the height)
	var uvs := []
	for i in rows.size():
		var ur := []
		var acc := [0.0]
		for j in range(1, HOOD_COLS + 1):
			acc.append(float(acc[j - 1]) + (rows[i][j] as Vector3).distance_to(rows[i][j - 1]))
		var total: float = acc[HOOD_COLS]
		var open := float(g["oas"][i]) > 0.0
		for j in HOOD_COLS + 1:
			ur.append(Vector2(minf(float(acc[j]), total - float(acc[j])) if open else 1.0, float(ys[i])))
		uvs.append(ur)
	var hc := Vector3(0.0, 2.06, -0.01)
	# (each quad faces out by this: round the head from its middle, but on the gorget out from the neck's axis and a
	# little up: from the head's middle, the gorget's shelf over her shoulders faced down and showed its lining on top)
	var hood_out := func(p: Vector3) -> Vector3:
		if p.y > HOOD_Y0 + 0.005:
			return p - hc
		var r := Vector3(p.x, 0.0, p.z - H.HEAD_C.z)
		return r + Vector3.UP * r.length() * 0.6
	b.grid(rows, hood_out, false, uvs)
	# the rim round her face: the lining rolled back over the edge (cream), a gold braid along its outside; carried on
	# round the gorget's hem
	var rim := []
	for i in rows.size():
		if float(g["oas"][i]) > 0.0:
			rim.append(rows[i][0])
	var right := []
	for i in rows.size():
		if float(g["oas"][i]) > 0.0:
			right.append(rows[i][HOOD_COLS])
	right.reverse()
	rim.append_array(right.slice(1))
	for it in 12:
		var lam := 0.5 if it % 2 == 0 else -0.53
		var sm := [rim[0]]
		for q in range(1, rim.size() - 1):
			var p: Vector3 = rim[q]
			sm.append(p + (((rim[q - 1] as Vector3) + (rim[q + 1] as Vector3)) * 0.5 - p) * lam)
		sm.append(rim[rim.size() - 1])
		rim = sm
	var rim_path := K.spline(rim, 72)
	b.paint(Color(PALETTE["lining"]), P_LINING)
	b.group()
	b.round_tube(rim_path, Vector3.FORWARD, 6, func(_t: float) -> float: return 0.0062, true)
	var braid := []
	for p: Vector3 in rim_path:
		var o := Vector3(p.x, 0.0, p.z - H.HEAD_C.z).normalized()
		braid.append(p + o * 0.0058 + Vector3(0, 0, 0.001))
	b.paint(Color(PALETTE["gold"], 0.5), P_GOLD)
	b.group()
	b.round_tube(braid, Vector3.FORWARD, 4, func(_t: float) -> float: return 0.0024, true)
	var hem := []
	for j in HOOD_COLS + 1:
		hem.append(rows[0][j])
	b.paint(Color(1, 1, 1, 0.5), P_CAPE)
	b.group()
	b.round_tube(_lift(hem, 0.0008), Vector3.UP, 4, func(_t: float) -> float: return 0.0048, true)
	b.paint(Color(PALETTE["gold"], 0.5), P_GOLD)
	b.group()
	b.round_tube(_lift(hem, 0.005), Vector3.UP, 4, func(_t: float) -> float: return 0.0018, true)
	_hood_tail(b, rows, ys)
	_braid_tie(b)
	_cache["hood"] = b.commit()
	return _cache["hood"]


# The tail (liripipe): a soft cone growing out of the hood's point, hanging down her back (on its own bone: it swings),
# a gold bead and a little tassel of feathers at its end.
static func _hood_tail(b, rows: Array, ys: Array) -> void:
	var top_i := ys.size() - 3
	var back: Vector3 = rows[top_i][HOOD_COLS / 2]
	var root := back + Vector3(0.0, -0.01, 0.03)
	var pts := [root, back + Vector3(0.0, -0.012, -0.016), back + Vector3(0.004, -0.05, -0.034), back + Vector3(0.01, -0.11, -0.05),
			back + Vector3(0.018, -0.18, -0.055), back + Vector3(0.024, -0.25, -0.05)]
	var path := K.spline(pts, 22)
	var n := path.size()
	b.use(func(p: Vector3) -> Dictionary:
		var w := _hood_w(p)
		var k := smoothstep(2.2, 2.08, p.y)
		return _with_sway(w, "rogue.tail", k * 0.95))
	b.paint(Color(1, 1, 1, 0.5), P_CAPE)
	b.group()
	b.round_tube(path, Vector3.UP, 10, func(t: float) -> float: return lerpf(0.04, 0.008, pow(t, 0.55)) * (1.0 + 0.05 * sin(t * 11.0)), true)
	var e: Vector3 = path[n - 1]
	var tg: Vector3 = (e - (path[n - 3] as Vector3)).normalized()
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	b.group()
	b.blob(e + tg * 0.004, 4, 8, func(q: Vector3) -> Vector3: return q * 0.0095)
	var nrm := tg.cross(Vector3.RIGHT).normalized()
	for k in 3:
		var a := -0.45 + 0.45 * k
		var d := (tg + Vector3.RIGHT * sin(a) * 0.5 + Vector3.BACK * -0.1).normalized()
		_feather(b, e + tg * 0.008, d, nrm, 0.05 - 0.008 * absf(a), 0.012, Color(PALETTE["sky"]) if k == 1 else Color(PALETTE["gold"]))
	b.use(_hood_w)


# ================================================================ her braid

const BRAID_R := 0.0108         # how far each strand swings out from the braid's middle (across)


static func _braid_w(p: Vector3) -> Dictionary:
	var h := smoothstep(1.86, 1.98, p.y)
	var w := {"head": h, "chest": 1.0 - h} if h > 0.0 and h < 1.0 else ({"head": 1.0} if h >= 1.0 else {"chest": 1.0})
	return _with_sway(w, "rogue.scarf", 0.9 * smoothstep(1.86, 1.66, p.y))


# The braid's middle: out from under the hood at her left jaw, over her shoulder (outside the hood's gorget and the
# cape), down over her chest, clear of her bust.
static func _braid_path() -> Array:
	if _cache.has("braid_path"):
		return _cache["braid_path"]
	var guide := [Vector3(0.082, 1.995, 0.03), Vector3(0.1, 1.95, 0.062), Vector3(0.112, 1.89, 0.1), Vector3(0.116, 1.83, 0.14),
			Vector3(0.114, 1.76, 0.18), Vector3(0.11, 1.69, 0.2), Vector3(0.106, 1.62, 0.205), Vector3(0.103, 1.565, 0.2)]
	var path := K.spline(guide, 42)
	var thick := BRAID_R + 0.009
	for it in 3:
		for i in path.size():
			var p: Vector3 = path[i]
			var t := float(i) / (path.size() - 1)
			# (clear of her torso in the jerkin, and of the cape where it lies over it)
			p = H._clear(p, JERK_D + thick + 0.006)
			var phi := atan2(p.x, p.z)
			if p.y < 1.92 and _on_cape(phi, p.y):
				var at: Array = _cape_at(phi, p.y)
				var cp: Vector3 = at[0]
				var cn: Vector3 = at[1]
				var dd := (p - cp).dot(cn)
				if dd < thick + 0.004:
					p += cn * (thick + 0.004 - dd)
			# (and outside the hood's gorget once it leaves the opening)
			var hr := _hood_r(p.y, atan2(p.x, p.z - H.HEAD_C.z))
			if hr > 0.0 and t > 0.12:
				var v := Vector2(p.x, p.z - H.HEAD_C.z)
				if v.length() < hr + thick + 0.005:
					v = v.normalized() * (hr + thick + 0.005)
					p = Vector3(v.x, p.y, v.y + H.HEAD_C.z)
			path[i] = p
		H._smooth_path(path, 2)
	_cache["braid_path"] = path
	return path


static func _braid_mesh() -> ArrayMesh:
	if _cache.has("braid"):
		return _cache["braid"]
	_figure()
	var path := _braid_path()
	var n := path.size()
	var fr: Array = K.frames(path, Vector3(0.6, 0.0, 1.0).normalized())
	var b := K.Bag.new()
	b.use(_braid_w)
	var tie_t := 0.86
	# (the length of the path, for the plait's rhythm)
	var lens := [0.0]
	for i in range(1, n):
		lens.append(float(lens[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	# a soft core down its middle (shade between the strands' crossings)
	var core := []
	for i in n:
		if float(i) / (n - 1) > tie_t + 0.01:
			break
		core.append(path[i])
	var cn := core.size()
	b.group()
	b.paint(Color(0.15, 0, 0, 1.0), H.P_FALL)
	b.round_tube(core, Vector3(0.6, 0.0, 1.0).normalized(), 6, func(t: float) -> float: return lerpf(0.0085, 0.0062, t), true)
	# the plait: three strands crossing over the middle in turn, seen as rounded lobes, left and right by turns, each a
	# soft ellipsoid lying slantwise down and in toward the middle, its ends tucked under its neighbours
	var pitch := 0.0125
	var at := 0.02
	var m := 0
	while true:
		var i := 0
		while i < n - 1 and float(lens[i + 1]) < at:
			i += 1
		if i >= n - 1:
			break
		var t := float(i) / (n - 1)
		if t > tie_t - 0.01:
			break
		var f := clampf((at - float(lens[i])) / maxf(float(lens[i + 1]) - float(lens[i]), 1e-5), 0.0, 1.0)
		var c0: Vector3 = (path[i] as Vector3).lerp(path[i + 1], f)
		var tg := ((path[i + 1] as Vector3) - (path[i] as Vector3)).normalized()
		var sd: Vector3 = fr[i][0]
		var up: Vector3 = fr[i][1]
		var sg := 1.0 if m % 2 == 0 else -1.0
		var k := smoothstep(0.0, 0.1, t) * 0.35 + 0.65
		k *= lerpf(1.0, 0.74, smoothstep(0.45, tie_t, t))
		var c := c0 + sd * sg * 0.0052 * k + up * 0.0036 * k
		var ax := (tg * 0.83 - sd * sg * 0.56).normalized()
		var across := up.cross(ax).normalized()
		var nrm := ax.cross(across).normalized()
		if nrm.dot(up) < 0.0:
			nrm = -nrm
		var la := 0.0122 * k
		var lb := 0.0066 * k
		var ln := 0.0056 * k
		b.group()
		b.paint(Color([0.2, 0.45, 0.6][m % 3], 0, 0, 1.0), H.P_FALL)
		b.blob(c, 5, 6, func(q: Vector3) -> Vector3:
			return ax * q.y * la + across * q.x * lb + nrm * (q.z * ln - 0.0035 * k * q.y * q.y))
		at += pitch
		m += 1
	# the root, gathered from under the hood: one soft round lock filling the plait's top
	var root := []
	for i in n:
		if float(i) / (n - 1) > 0.14:
			break
		root.append(path[i])
	b.group()
	b.paint(Color(0.55, 0, 0, 1.0), H.P_FALL)
	b.round_tube(root, Vector3(0.6, 0.0, 1.0).normalized(), 9, func(t: float) -> float: return lerpf(0.019, 0.011, t), true)
	# the end below the tie: a short brush of hair spreading a little, tapering to soft points
	var i0 := int(tie_t * (n - 1))
	var e0: Vector3 = path[i0]
	var dn: Vector3 = ((path[n - 1] as Vector3) - (path[i0 - 2] as Vector3)).normalized()
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		var off: Vector3 = (fr[i0][0] as Vector3) * cos(a) + (fr[i0][1] as Vector3) * sin(a) * 0.6
		var tuft := K.spline([e0 + off * 0.003, e0 + dn * 0.02 + off * 0.006, e0 + dn * 0.045 + off * 0.009 + Vector3(0.002 * cos(a), 0, 0)], 8)
		b.group()
		b.paint(Color(0.3 + 0.15 * k, 0, 0, 1.0), H.P_FALL)
		b.round_tube(tuft, Vector3(0.6, 0.0, 1.0).normalized(), 6, func(t: float) -> float: return 0.0072 * (1.0 - 0.9 * pow(t, 1.4)), true)
	_unfigure()
	_cache["braid"] = H._renormal(b.commit())
	return _cache["braid"]


# The braid's tie (in the hood's mesh: the outfit's gold): a gold ring round it, a small white feather tucked in.
static func _braid_tie(b) -> void:
	var path := _braid_path()
	var n := path.size()
	var i0 := int(0.86 * (n - 1))
	var c: Vector3 = path[i0]
	var tg: Vector3 = ((path[i0 + 1] as Vector3) - (path[i0 - 1] as Vector3)).normalized()
	b.use(_braid_w)
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	_torus(b, c, tg, 0.0115, 0.0034, 14, 6)
	_torus(b, c - tg * 0.008, tg, 0.0108, 0.0024, 14, 5)
	var out := Vector3(c.x, 0.0, c.z).normalized()
	var fd := (-tg * 0.4 + Vector3.UP * 0.8 + Vector3(0.35, 0.0, 0.0)).normalized()
	_feather(b, c + out * 0.008 - tg * 0.004, fd, out, 0.06, 0.014, Color(PALETTE["sky"]))
	b.use(_hood_w)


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
	var cols := 72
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


# ================================================================ legs: riding boots

const BOOT_TOP := 0.6            # the shaft's top (folded down into the cuff)


static func _boot_pt(side: float, y: float, a: float, d: float) -> Vector3:
	# (soft leather: a slouch of wrinkles round the ankle)
	var wr := 0.0022 * sin(y * 120.0 + a * 2.0) * smoothstep(0.14, 0.2, y) * smoothstep(0.32, 0.24, y)
	return F.leg_point(side, y, a, d + wr)


# The boot's shaft rule: the figure's, the shin's alone from mid-shin up (its top, near the knee, was pulled out behind
# it as the knee bent).
static func _shaft_rule(side: float) -> Callable:
	var shin := "lowerleg.l" if side > 0.0 else "lowerleg.r"
	return func(p: Vector3) -> Dictionary:
		var k := smoothstep(0.3, 0.42, p.y)
		if k <= 0.0:
			return F.body_weights(p)
		var w := {}
		var bw: Dictionary = F.body_weights(p)
		for key in bw:
			w[key] = float(bw[key]) * (1.0 - k)
		w[shin] = float(w.get(shin, 0.0)) + k
		return F._top4(w)


# The sole's outline at height y (a closed loop round the foot, a little wider than the boot).
static func _sole_loop(side: float, y: float, grow: float) -> Array:
	var x := F.HIP_X * side
	var n := 14
	var right := []
	var left := []
	for i in n + 1:
		var t := float(i) / n
		var z := lerpf(-0.112 - grow, 0.206 + grow, t)
		var w := 0.033 + 0.007 * sin(PI * clampf(t * 1.25 - 0.1, 0.0, 1.0)) - 0.016 * smoothstep(0.8, 1.0, t) + 0.017 + grow
		w *= sqrt(maxf(1.0 - pow(absf(2.0 * t - 1.0), 7.0), 0.0))
		right.append(Vector3(x + w, y, z))
		left.append(Vector3(x - w, y, z))
	left.reverse()
	return right + left.slice(1, left.size() - 1)


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	for side: float in [-1.0, 1.0]:
		b.use(_shaft_rule(side))
		# the shaft, from under the cuff to the ankle, over the leggings
		b.paint(Color(PALETTE["boot"], 1.0), P_BOOT)
		var rings := []
		for y: float in F.leg_ys(BOOT_TOP - 0.004, 0.12):
			var ring := []
			for j in 18:
				ring.append(_boot_pt(side, y, TAU * j / 18.0, 0.0095))
			rings.append(ring)
		b.group()
		b.tube(rings, false)
		# the foot (the figure's own, fuller), on a real sole with a low heel
		b.use(F.rule())
		b.group()
		F.foot(b, side, 0.013)
		b.paint(Color(PALETTE["leather_dark"], 0.25), P_BOOT)
		b.group()
		b.tube([_sole_loop(side, 0.0, 0.0), _sole_loop(side, 0.0065, 0.0012), _sole_loop(side, 0.013, 0.0)], true)
		var heel := []
		for yy: float in [0.0, 0.016]:
			var loop := []
			for j in 12:
				var a := TAU * j / 12.0
				loop.append(Vector3(F.HIP_X * side + cos(a) * 0.036, yy, -0.078 + sin(a) * 0.03))
			heel.append(loop)
		b.group()
		b.tube(heel, true)
		# two buckled straps: over the instep at the ankle, and round the calf, buckled outside
		b.use(_shaft_rule(side))
		for e in [[0.2, 0.0125], [0.43, 0.0122]]:
			var yy: float = e[0]
			var ring := []
			for j in 29:
				ring.append(_boot_pt(side, yy, TAU * j / 28.0, float(e[1])))
			b.paint(Color(PALETTE["leather_dark"], 0.5), P_LEATHER)
			b.group()
			b.round_tube(ring, Vector3.UP, 5, func(_t: float) -> float: return 0.0034, false)
			var bc := F.leg_point(side, yy, PI * 0.5, float(e[1]) + 0.0045)
			var bn := (bc - F.leg_center(side, yy))
			bn.y = 0.0
			bn = bn.normalized()
			var bx := Vector3(0.0, 0.0, 1.0)
			var frame := []
			for k in 17:
				var a := TAU * k / 16.0
				var c := cos(a)
				var s := sin(a)
				frame.append(bc + bx * signf(c) * pow(absf(c), 0.6) * 0.008 + Vector3.UP * signf(s) * pow(absf(s), 0.6) * 0.0095)
			b.paint(Color(PALETTE["gold"]), P_GOLD)
			b.group()
			b.round_tube(frame, bn, 5, func(_t: float) -> float: return 0.0016, false)
		# the turned-down cuff, its edge stitched (rigid on the shin: on the figure's own rule its rim, this near the
		# knee, was drawn out into a sheet as the knee bent)
		b.use(["lowerleg.l" if side > 0.0 else "lowerleg.r"])
		b.paint(Color(PALETTE["boot"], 0.75), P_BOOT)
		var cr := []
		for e in [[BOOT_TOP - 0.035, 0.0102], [BOOT_TOP - 0.004, 0.0122], [BOOT_TOP + 0.006, 0.016], [BOOT_TOP + 0.005, 0.021],
				[BOOT_TOP - 0.006, 0.0238], [BOOT_TOP - 0.05, 0.0255], [BOOT_TOP - 0.084, 0.0275], [BOOT_TOP - 0.09, 0.0235]]:
			var ring := []
			for j in 20:
				var a := TAU * j / 20.0
				# (cut a little higher at the front, lower behind)
				var yy := float(e[0]) - (0.012 * (0.5 - 0.5 * cos(a)) if float(e[0]) < BOOT_TOP - 0.07 else 0.0)
				ring.append(F.leg_point(side, yy, a, float(e[1])))
			cr.append(ring)
		b.group()
		b.tube(cr, false)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# ================================================================ gear: belt, pouches, daggers

const BELT_W := 0.036


static func _belt_y(th: float) -> float:
	# slung: lower over her right hip, higher over her left
	return 1.205 - 0.022 * sin(th + 0.3)


# A buckled pouch hung from the belt at th: a soft leather bag, a flap over its top, a gold stud.
static func _pouch(b, th: float, k: float) -> void:
	var yc := _belt_y(th) - 0.05 * k
	var c := _skirt_surf(yc, th, 0.036 + 0.02 * (k - 1.0))
	var n := Vector3(c.x, 0.0, c.z + 0.015).normalized()
	var sd := Vector3.UP.cross(n).normalized()
	b.paint(Color(PALETTE["leather"], 0.5), P_LEATHER)
	b.group()
	b.blob(c, 6, 10, func(q: Vector3) -> Vector3:
		var sq := Vector3(signf(q.x) * pow(absf(q.x), 0.55), signf(q.y) * pow(absf(q.y), 0.55), signf(q.z) * pow(absf(q.z), 0.55))
		return (sd * sq.dot(sd) * 0.036 + Vector3.UP * sq.y * 0.034 + n * sq.dot(n) * 0.017) * k)
	var flap := []
	for q in 7:
		var f := float(q) / 6.0
		var row := []
		for v: float in [-1.0, 0.0, 1.0]:
			var curve := sin(PI * f * 0.5)
			row.append(c + (sd * v * 0.039 * (1.0 - 0.25 * f * f) + Vector3.UP * (0.036 - 0.042 * f) + n * (0.006 + 0.016 * curve) + n * 0.003 * (1.0 - v * v)) * k)
		flap.append(row)
	b.paint(Color(PALETTE["leather_dark"], 0.5), P_LEATHER)
	b.group()
	b.grid(flap, func(_p: Vector3) -> Vector3: return n + Vector3.UP * 0.3, false)
	# (its underside: the flap is leather, not a sheet of nothing)
	var under := []
	for row: Array in flap:
		var r2 := []
		for p: Vector3 in row:
			r2.append(p - n * 0.002)
		under.append(r2)
	b.group()
	b.grid(under, func(_p: Vector3) -> Vector3: return -n, false)
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	var st: Vector3 = (flap[5][1] as Vector3) + n * 0.004
	b.group()
	b.blob(st, 4, 8, func(q: Vector3) -> Vector3: return q * 0.0055 * k)


static func _gear_mesh() -> ArrayMesh:
	if _cache.has("gear"):
		return _cache["gear"]
	var b := K.Bag.new()
	# ---- the hip belt over the jerkin's skirts (the skirt's own weights, so it rides as they do)
	b.use(_skirt_w)
	b.paint(Color(PALETTE["leather_dark"], 0.5), P_LEATHER)
	var segs := 96
	var top := []
	var bot := []
	for s in segs + 1:
		var th := TAU * s / segs
		var yc := _belt_y(th)
		top.append(_skirt_surf(yc + BELT_W * 0.5, th, 0.0135))
		bot.append(_skirt_surf(yc - BELT_W * 0.5, th, 0.0155))
	b.group()
	var thick := []
	for p: Vector3 in top:
		thick.append(p - Vector3(p.x, 0.0, p.z + 0.015).normalized() * 0.004)
	b.grid([thick, top, bot, bot.map(func(p: Vector3) -> Vector3: return p - Vector3(p.x, 0.0, p.z + 0.015).normalized() * 0.004)],
			func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.015), false)
	# the buckle: a gold halo ring at her front, a little left of middle, its tongue across it
	var bth := 0.18
	var bp := _skirt_surf(_belt_y(bth), bth, 0.022)
	var bn := Vector3(bp.x, 0.0, bp.z + 0.015).normalized()
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	_torus(b, bp, bn, 0.025, 0.0055, 24, 7)
	b.group()
	b.round_tube([bp - Vector3(0, 0.02, 0) + bn * 0.004, bp + Vector3(0, 0.02, 0) + bn * 0.004], bn, 6, func(_t: float) -> float: return 0.003, true)
	# ---- pouches: one at each front hip, a small one behind on her left
	for th: float in [0.95, -0.95]:
		_pouch(b, th, 1.0)
	_pouch(b, 2.35, 0.8)
	# ---- the dagger across the small of her back, in its sheath, hilt out to her right (rigid on the hips)
	b.use(["hips"])
	var dth := PI
	var dc := _skirt_surf(_belt_y(dth) + 0.002, dth, 0.04)
	var dn := Vector3(0, 0, -1)
	var along := Vector3(-1.0, 0.12, 0.0).normalized()
	var guard_at := dc + along * 0.075
	_dagger(b, guard_at, along, dn, false, 0.95)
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
			ring.append(c + (Vector3.UP - along * Vector3.UP.dot(along)).normalized() * cos(a) * hw + dn * sin(a) * ht)
		sh.append(ring)
	b.group()
	b.tube(sh, true)
	b.paint(Color(PALETTE["gold"]), P_GOLD)
	var tipc := guard_at - along * 0.155
	_lathe(b, tipc, -along, [[0.0, -0.004], [0.011, 0.0], [0.007, 0.016], [0.0, 0.022]], 8)
	# ---- the right boot: a second dagger tucked in its cuff, outside (rigid on the shin)
	b.use(["lowerleg.r"])
	var bc := F.leg_point(-1.0, BOOT_TOP - 0.05, PI * 0.55, 0.0175)
	var bo := (bc - F.leg_center(-1.0, BOOT_TOP - 0.05)).normalized()
	_dagger(b, bc, Vector3(0.0, 1.0, 0.0), bo, false, 0.72)
	_cache["gear"] = b.commit()
	return _cache["gear"]


# ================================================================ the material

static func material(skin_hex: String, two_sided: bool, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	return K.material("tall_rogue" + ("2" if two_sided else "") + ("n" if no_shadows else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "",
			", shadows_disabled" if no_shadows else ""]) + SHADER.replace("$NECKLINE", F.neckline_code())
					.replace("$BOOT_TOP", "%.4f" % BOOT_TOP), params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 green_col; uniform vec3 green_dark_col; uniform vec3 green_light_col; uniform vec3 lining_col;
uniform vec3 leather_col; uniform vec3 leather_dark_col; uniform vec3 leather_light_col; uniform vec3 jerkin_col;
uniform vec3 boot_col; uniform vec3 leggings_col; uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 steel_col;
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

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

// A line of saddle stitches: d metres across the line (0 on it), s metres along it.
float stitches(float d, float s, float pitch) {
	float on = band(d, 0.0007);
	float dash = smoothstep(0.15, 0.25, fract(s / pitch)) * smoothstep(0.85, 0.75, fract(s / pitch));
	float far = smoothstep(0.3, 0.8, fwidth(s / pitch));
	return on * mix(dash, 0.5, far);
}

// A feather's outline at q (metres: x across, y along from its root), len long, wid wide: [outline, quill+barbs, inside].
vec3 feather_mark(vec2 q, float len, float wid) {
	float t = q.y / len;
	float hw = wid * 0.5 * sin(3.1416 * clamp(pow(max(t, 0.0), 0.8), 0.0, 1.0));
	float e = abs(q.x) - hw;
	float in_f = step(0.0, t) * step(t, 1.0) * inside(e);
	float outline = band(e, 0.0006) * step(0.0, t) * step(t, 1.0);
	float quill = band(q.x, 0.0006) * step(-0.08, t) * step(t, 0.95);
	float barbs = band(fract((q.y - abs(q.x) * 1.3) / (len * 0.12)) - 0.5, 0.07) * in_f * smoothstep(0.0008, 0.0016, abs(q.x));
	return vec3(outline, max(quill, barbs * 0.6), in_f);
}

// Little feathers pressed into leather, in staggered rows (p in cells): how deep the tooling is here (0..1).
float tooled(vec2 p) {
	vec2 q = p;
	float row = floor(q.y);
	q.x += 0.5 * mod(row, 2.0);
	vec2 cell = floor(q);
	vec2 f = fract(q) - 0.5;
	float tilt = (mod(cell.x + row, 2.0) < 1.0 ? 0.45 : -0.45);
	vec2 r = vec2(f.x * cos(tilt) - f.y * sin(tilt), f.x * sin(tilt) + f.y * cos(tilt));
	float e = length(r / vec2(0.2, 0.46)) - 1.0 + 0.25 * smoothstep(0.1, 0.46, r.y);
	float outline = band(e, 0.09);
	float vane = inside(e);
	float quill = band(r.x, 0.025) * smoothstep(-0.5, 0.2, r.y) * vane;
	float barbs = band(fract((r.y - abs(r.x) * 1.4) * 7.0) - 0.5, 0.11) * vane * smoothstep(0.03, 0.06, abs(r.x));
	float far = smoothstep(0.15, 0.4, fwidth(p.x));
	return mix(max(outline, max(quill * 0.9, barbs * 0.45)), 0.15, far);
}

vec3 leather(vec3 base, float grain) {
	return base * (0.9 + 0.12 * n3(rp * 260.0)) * (0.95 + 0.08 * n3(rp * 30.0)) * (1.0 - 0.05 * grain);
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.7;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	float k = vcol.a;
	vec3 skin = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cleave_ao(rp);
	// (her skin's fill: as the other women's, easing up her chest and neck to her face's, so face, neck and chest share one
	// shade tone: Ted, Dec 9, "in shade the base of the neck and upper chest go dark/mauve")
	vec3 skin_bk = mix(skin_col * vec3(0.55, 0.22, 0.16) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
	vec3 bk = vec3(0.0);
	if (part < 0.5) {
		c = skin;
		bk = skin_bk;
		rough = 0.55;
	} else if (part < 1.5 || (part > 11.5 && part < 12.5)) {
		// emerald cloth: a fine twill, the odd slub
		float tw = 0.5 + 0.5 * sin((rp.y * 1.0 + (rp.x + rp.z) * 0.7) * 1300.0);
		tw = mix(tw, 0.5, smoothstep(0.3, 0.9, fwidth(rp.y * 1300.0)));
		c = mix(green_dark_col, green_col, 0.82 + 0.18 * tw) * (0.94 + 0.1 * n3(rp * vec3(40.0, 300.0, 40.0)));
		rough = 0.85;
		spec = 0.2;
		// (the sleeve's end, inside the glove's cuff: the glove)
		if (part < 1.5 && abs(rp.x) > 0.9) { c = leather(leather_col, 0.0) * 0.85; rough = 0.6; }
		// the tunic's V neckline (the figure's own line: skin above it), a gold-stitched edge and a darker facing
		if (part < 1.5 && rp.z > 0.02 && abs(rp.x) < 0.12) {
			float nd = neck_d(rp);
			c = mix(c, green_dark_col * 0.9, (1.0 - smoothstep(0.006, 0.007, nd)) * 0.5);
			c = mix(c, gold_col * 0.95, max(band(nd - 0.0013, 0.0011), band(nd - 0.0062, 0.0006)));
			c *= fold_ao(rp);
			if (nd < 0.0) { c = skin; rough = 0.55; spec = 0.4; bk = skin_bk; }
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
			c = mix(c, gold_col * 0.9, max(q, bb * 0.8) * 0.85);
			if (!FRONT_FACING) {
				c = mix(green_dark_col, green_col, 0.7) * (0.94 + 0.1 * n3(rp * vec3(40.0, 300.0, 40.0)));
				emit = c * 0.72;
			}
		}
	} else if (part < 2.5) {
		// soft leather: its own colour, a grain; tooled with little feathers round her (COLOR.a 1), or plain
		c = leather(vcol.rgb, 0.0);
		rough = 0.6;
		spec = 0.35;
		if (k > 0.9) {
			vec2 tp = vec2(atan(rp.x, rp.z + 0.01) * 0.16, rp.y) / vec2(0.04, 0.062);
			float tl = tooled(tp);
			c = mix(c, leather_dark_col * 0.9, tl * 0.55);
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
		if (k < 0.75) {
			// a sky-blue stone: deep, a bright facet glint
			float fac = n3(floor(rp * 900.0));
			c = mix(sky_dark_col, sky_col, 0.4 + 0.6 * fac);
			emit = sky_col * 0.12;
			rough = 0.08;
			spec = 0.8;
		} else {
			c = steel_col;
			metal = 0.7;
			rough = 0.22;
		}
	} else if (part < 6.5) {
		// cream wool (the hood's rim, the lining rolled out over it)
		c = lining_col * (0.9 + 0.1 * n3(rp * 420.0));
		rough = 0.92;
		spec = 0.15;
	} else if (part < 8.5) {
		// emerald wool outside, cream lining in
		float wool = n3(rp * 420.0) * 0.6 + n3(rp * 90.0) * 0.4;
		if (FRONT_FACING) {
			c = mix(green_dark_col, green_col, 0.78 + 0.25 * wool);
			if (k > 0.9) {
				// the cape's border: a band of little gold feathers along the front edges and the hem, between two lines
				// of stitching (UV.x metres from the nearer front edge, UV.y metres up from the hem)
				bool hem = UV.y < UV.x;
				float across = hem ? UV.y : UV.x;
				float along = hem ? UV.x : UV.y;
				float g = max(stitches(across - 0.008, along, 0.0045), stitches(across - 0.04, along, 0.0045));
				float cell = along / 0.026;
				float cx = (fract(cell) - 0.5) * 0.026;
				vec3 fm = feather_mark(vec2(cx, across - 0.012) * vec2(1.0, 1.0), 0.023, 0.014);
				float inb = step(across, 0.045);
				g = max(g, max(fm.x, fm.y) * inb);
				c = mix(c, green_dark_col * 0.85, fm.z * inb * 0.35);
				c = mix(c, gold_col * 0.95, g * 0.9);
				// a soft shade toward the collar, under the hood's gorget
				c *= mix(1.0, 0.82, smoothstep(1.83, 1.87, rp.y));
			} else if (k > 0.6) {
				// (its rolled edge: plain wool)
			} else {
				// the hood: a band of gold stitching round the opening (UV.x metres from it), her sun on its back
				float g = max(stitches(UV.x - 0.012, rp.y + rp.z, 0.0045), stitches(UV.x - 0.03, rp.y + rp.z, 0.0045));
				vec2 sp = vec2(UV.x - 0.021, rp.y + abs(rp.x) * 0.3);
				float dots = inside(length(vec2(sp.x, (fract(sp.y / 0.018) - 0.5) * 0.018)) - 0.0018);
				g = max(g, dots * step(UV.x, 0.04));
				vec3 q = rp - vec3(0.0, 2.12, 0.0);
				if (q.z < -0.08) {
					float r = length(q.xy);
					float a = atan(q.y, q.x);
					float ray = smoothstep(0.7, 0.95, cos(a * 8.0)) * step(0.03, r) * (1.0 - smoothstep(0.042, 0.047, r + 0.007 * (1.0 - cos(a * 8.0))));
					float sun = max(inside(r - 0.019), band(r - 0.025, 0.0015));
					g = max(g, max(sun, ray));
				}
				c = mix(c, gold_col * 0.95, g * 0.9);
				// soft folds falling back from the opening and down the gorget
				float fa = atan(rp.x, rp.z - 0.014);
				float fold = 0.5 + 0.5 * sin(fa * 7.0 + rp.y * 9.0 + 0.8 * sin(fa * 3.0));
				c *= 0.86 + 0.14 * fold;
				// the seam down the middle of its crown, from her brow to its point: a groove, stitched either side
				if (rp.y > 2.1) {
					float sm = abs(rp.x);
					c *= 1.0 - 0.3 * band(sm, 0.0011);
					c = mix(c, gold_col * 0.9, stitches(sm - 0.0042, rp.y - rp.z, 0.0045) * 0.85);
				}
			}
		} else {
			c = lining_col * (0.82 + 0.12 * wool);
			// (inside the hood: in its own shadow away from the rim)
			if (k < 0.6) { c *= mix(1.0, 0.5, smoothstep(0.01, 0.07, UV.x)); }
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
	} else if (part < 11.5) {
		// her gloved hands: soft brown leather, a seam over the back of the hand, a fine gold feather stitched on it
		float ax = abs(rp.x);
		c = leather(leather_col, 0.0) * 0.88;
		rough = 0.55;
		spec = 0.35;
		float back = step(1.8215, rp.y);
		float g = stitches(rp.z + 0.003, ax, 0.004) * back * step(ax, 1.06);
		vec3 fm = feather_mark(vec2(rp.z + 0.003, ax - 0.99), 0.05, 0.016);
		g = max(g, max(fm.x, fm.y * 0.7) * back);
		c = mix(c, gold_col * 0.9, g * 0.85);
		c *= 1.0 - 0.15 * band(ax - 1.068, 0.002);
	} else if (part < 13.5) {
		// the jerkin: supple brown leather, seamed in panels and saddle-stitched in gold thread, bound in dark leather
		if (k < 0.4) {
			c = leather(leather_dark_col, 0.0);
			rough = 0.45;
			spec = 0.45;
		} else {
			c = leather(vcol.rgb, 0.0);
			rough = 0.55;
			spec = 0.38;
			float g = 0.0;
			if (k > 0.9) {
				float ring = UV2.x;
				float e = min(UV.x, ring - UV.x);
				float hem = rp.y - UV.y;
				g = max(g, stitches(e - 0.009, rp.y, 0.005) * step(hem, 0.6));
				g = max(g, stitches(hem - 0.009, UV.x, 0.005));
				// panel seams: two either side of her front (princess seams), two behind; each a groove with a line of
				// stitches either side
				float a = atan(rp.x, rp.z);
				float rr = length(rp.xz);
				for (int i = 0; i < 4; i++) {
					float sa = (i < 2) ? 0.62 : 2.35;
					float sgn = (i % 2 == 0) ? 1.0 : -1.0;
					float sa2 = sa * sgn + 0.06 * sgn * sin((rp.y - 1.4) * 6.0);
					float dm = (a - sa2) * rr;
					float groove = band(dm, 0.0012);
					c *= 1.0 - 0.3 * groove;
					g = max(g, max(stitches(dm - 0.0035, rp.y, 0.005), stitches(dm + 0.0035, rp.y, 0.005)));
				}
				// the back panel tooled with little feathers, between the back seams, below the shoulder blades
				if (abs(a) > 2.4 && rp.y < 1.7 && hem > 0.03) {
					vec2 tp = vec2(a * 0.16, rp.y) / vec2(0.04, 0.062);
					c = mix(c, leather_dark_col * 0.9, tooled(tp) * 0.45);
				}
				// darker where it's worn round the edges
				c *= mix(0.82, 1.0, smoothstep(0.0, 0.02, min(e, hem)));
			} else {
				// a cap sleeve: a row of stitches round its end
				g = stitches(abs(rp.x) - 0.345, rp.y + rp.z, 0.005);
				c *= mix(1.0, 0.85, smoothstep(0.33, 0.36, abs(rp.x)));
			}
			c = mix(c, gold_col * 0.9, g * 0.85);
		}
	} else {
		// the boots: dark polished leather, a back seam, a gold-stitched feather up each outside; the turned-down cuff
		// stitched round its edge; a dark sole
		float sx = rp.x > 0.0 ? 1.0 : -1.0;
		float zc = mix(-0.0637, 0.0197, clamp((rp.y - 0.15) / 0.464, 0.0, 1.0));
		float a = atan((rp.x - sx * 0.1453) * sx, rp.z - zc);
		float wr = 0.5 + 0.5 * sin(rp.y * 120.0 + a * 2.0);
		c = leather(boot_col, 0.0);
		rough = 0.42;
		spec = 0.5;
		if (k < 0.4) {
			c = leather_dark_col * 0.45 * (0.9 + 0.1 * n3(rp * 300.0));
			rough = 0.8;
		} else if (k < 0.9) {
			// the cuff: its stitched lower edge, a little lighter (the leather's flesh side, folded out)
			c = leather(mix(boot_col, leather_col, 0.35), 0.0);
			float lo = $BOOT_TOP - 0.084 - 0.012 * (0.5 - 0.5 * cos(a));
			float g = stitches(rp.y - lo - 0.006, a * 0.05, 0.004);
			c = mix(c, gold_col * 0.9, g * 0.85);
			rough = 0.5;
		} else {
			// (ankle creases)
			c *= 1.0 - 0.12 * wr * smoothstep(0.14, 0.2, rp.y) * smoothstep(0.32, 0.24, rp.y);
			float g = 0.0;
			if (rp.y > 0.12) {
				float back = (abs(a) - 3.1416) * 0.05;
				g = max(stitches(back - 0.002, rp.y, 0.005), stitches(back + 0.002, rp.y, 0.005));
				vec3 fm = feather_mark(vec2((a - 1.5708) * 0.05, rp.y - 0.25), 0.21, 0.04);
				g = max(g, max(fm.x, fm.y * 0.8));
				c = mix(c, boot_col * 0.75, fm.z * 0.3);
			}
			// the toe: polished brighter
			c *= 1.0 + 0.18 * smoothstep(0.1, 0.19, rp.z) * step(rp.y, 0.08);
			c = mix(c, gold_col * 0.9, g * 0.85);
		}
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(clamp(emit, 0.0, 4.0), vec3(2.2));
	BACKLIGHT = pow(clamp(bk, 0.0, 1.0), vec3(2.2));
}
"""
