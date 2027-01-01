# The Snow Angel (angel; Dec 22, one of six new angels, from the picture N32_snow): a small sweet angel of fresh snow,
# bundled up for a day outdoors. An ORIGINAL design on the tall women's figure (tall_figure.gd, F), shared body only:
#   - her head (snow_angel_head.gd): a white ribbed beanie, an ice-blue bob, big blue eyes, cheeks and nose pink with cold;
#   - a puffy white quilted down coat to mid thigh, open down the front (_coat_mesh, _sleeves_mesh): cloth hanging from
#     her bust, shoulder blades and hips (_env, never her waist), and on it rows of pillows (PUFFS): each fullest below its
#     middle where the down has settled, no two quite alike, stitched across and, brick-like, down; thin where an arm
#     presses it; an ice-blue lining, a flat placket down each edge with snaps, slanted pockets, a gathered hem; sleeves
#     as puffy, swelling over ribbed knit cuffs. Below the waist it hangs on Krampus's coat panels (garment_kit.gd
#     panel_rule), so it swings off her thighs;
#   - a pale blue knitted jumper to the hips under it;
#   - a chunky scarf in white and ice blue, wound twice round her neck, both ends hanging down her front over the coat to
#     pom-poms (_scarf_mesh). It is the UPPER's: it stays under every woman's chin and lets long hair down inside it;
#   - knitted mittens (a round paddle and a thumb over the shared hand);
#   - (lower) soft light blue trousers tucked into padded white snow boots: ribbed wool cuffs, crossed laces and a bow,
#     thick blue soles;
#   - Elbows (a modifier): the walk and run carry the forearms across her waist, inside a coat this thick: her arms go
#     out just as far as the coat pushes them, and no further;
#   - Knees (a modifier) and CROUCH: her sneak in a long coat, with any lower under it: the knees lift less high, the
#     planted step untouched, so nothing comes through the coat and no foot slides;
#   - her crown (snow_angel_halo.gd, "snowflake_halo", "Snowflake Circlet") and wings (snow_angel_wings.gd).
# Kept apart from Winter (season_winter.gd: an armoured ice knight, hard and sharp): everything here is soft and round.
# Model space at rest (tall_kit.gd: +Z her front, +X her left, the T-pose), skinned by K's Bag; one shader (SHADER)
# paints everything but her head, crown and wings, from part ids, UVs and COLOR.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/snow_angel_head.gd")
const GK = preload("res://scripts/tall/garment_kit.gd")
const KR = preload("res://scripts/tall/krampus.gd")
const TH = preload("res://scripts/tall/trim_hidden.gd")
const HALO = preload("res://scripts/tall/snow_angel_halo.gd")
const WINGS = preload("res://scripts/tall/snow_angel_wings.gd")
const OverFit = preload("res://scripts/tall/over_fit.gd")

const NAME := "SnowAngel"
const LABEL := "Snow Angel"
const ROLE := "angel"
const CROWN := "snowflake_halo"
const CROWN_LABEL := "Snowflake Circlet"

# Colours as seen (sent as Vector3, so they arrive as they are; the skin as a Color, as every other skin's).
const PALETTE := {
	"skin": "#f8dfd3",
	"coat": "#dbe0e9", "coat_shade": "#a6b6cd", "lining": "#8fbfe6", "lining_shade": "#4f7fae",
	"jumper": "#b9d4ec", "jumper_shade": "#6f93b8",
	"wool": "#d8dee7", "wool_shade": "#9badc7", "blue": "#84c0ec", "blue_shade": "#3f78ae",
	"mitt": "#a9cdee", "mitt_shade": "#5a86b4",
	"trouser": "#93c3e0", "trouser_shade": "#5486ad",
	"boot": "#d9dfe8", "boot_shade": "#a3b3cb", "sole": "#5fa6d2", "sole_shade": "#2c668f", "lace": "#4f94c8",
	"snap": "#b8c4d4",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_JUMPER := 1.0     # rest position; skin above NECK_TOP
const P_COAT := 2.0       # UV: round in metres, row + place down it; UV2.x how full (0 a valley .. 1); COLOR.r the row
const P_BAND := 3.0       # the placket and pocket welts: UV.x across (0..1), UV.y down in metres
const P_LINING := 4.0
const P_WOOL := 5.0       # knitting: UV in stitches; COLOR.r white (0) .. blue (1); COLOR.g 1 ribs, 0 plain; COLOR.b shade
const P_POM := 6.0        # a pom-pom; COLOR.r as wool
const P_TROUSER := 7.0
const P_BOOT := 8.0       # UV2.x how full (its padding)
const P_SOLE := 9.0
const P_LACE := 10.0
const P_SNAP := 11.0
const P_MITT := 12.0      # as P_WOOL, the mittens' marled wool
const P_JKNIT := 13.0     # the jumper's hanging part (UV in stitches), COLOR.g 1 its ribbed hem

const NECK_TOP := 1.893

# ---- the coat
# where the quilting runs across it (the top of each row; the last two the hem band's)
const LEVELS := [1.892, 1.765, 1.63, 1.49, 1.345, 1.195, 1.045, 0.892, 0.84]
const PUFFS := [0.015, 0.024, 0.031, 0.034, 0.036, 0.036, 0.038, 0.013]     # how far each row's pillows stand out
const EASE := 0.036            # the coat's cloth off her body
const HAIR_ROOM := 0.021
const LINE_IN := 0.02         # the lining this far inside it
const CZ := 0.01               # the middle its rings are measured round (z)
const ENV_TOP := 1.76
const ENV_DY := 0.02
const ENV_N := 50
const ENV_A := 72
const POCKET := [0.66, 1.272, 0.96, 1.092]     # a pocket's slit: angle and height at its top, at its foot
# half the front's opening (x) by height
const OPEN := [[0.8, 0.105], [1.0, 0.094], [1.2, 0.08], [1.4, 0.07], [1.6, 0.066], [1.75, 0.06], [1.9, 0.052]]
# ---- the sleeves: where their quilting is along the arm (the elbow has a stitched line, so it bends there)
const S_LEVELS := [0.165, 0.305, 0.468, 0.629, 0.792, 0.946]
const S_PUFFS := [0.009, 0.019, 0.028, 0.037, 0.04]
const S_EASE := 0.027          # (from the elbow down; half that at the shoulder: the sleeve widens toward the hand)
const CUFF_X0 := 0.93
const CUFF_X1 := 0.992
# ---- the boots
const TROUSERS := {"ease_top": 0.016, "ease_knee": 0.026, "hang": 0.081, "taper": 0.86, "hem": 0.335, "stack": 0.019, "knee": 0.009, "fold_h": 0.19}
const BOOT_TOP := 0.375
const HIP_D := 0.004           # the trousers' hips off her body (under the jumper's hem, which hangs 7 mm off it)
const HIP_TOP := 1.2

# Her sneak (character_rig.gd takes it from the upper worn, with any lower): a little less deep than the usual one, so a
# lifted knee stays under what the coat's front can ride up over. The step itself is the animation's own, at full length
# (shortening it, as the gowns do, had her feet sliding).
const CROUCH := {"bends": {
	"upperleg.l": [Vector3.RIGHT, -27.0], "upperleg.r": [Vector3.RIGHT, -27.0],
	"lowerleg.l": [Vector3.RIGHT, 47.0], "lowerleg.r": [Vector3.RIGHT, 47.0],
	"foot.l": [Vector3.RIGHT, -20.0], "foot.r": [Vector3.RIGHT, -20.0],
	"spine": [Vector3.RIGHT, 13.0], "chest": [Vector3.RIGHT, 7.0], "head": [Vector3.RIGHT, -13.0]}, "drop": 0.1}

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)
	_add(sk, slot, role, skin_hex)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(PALETTE["skin"])
	var one := material(skin, false)
	var two := material(skin, true)
	var panels: bool = KR.CoatPanels.ensure_bones(sk)    # (before the first K.put makes the skin)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "Snow_Body", _body_mesh(), one)
			GK.put_paneled(sk, "Snow_Jumper", _jumper_mesh(), two, panels)
			GK.put_paneled(sk, "Snow_Coat", _coat_mesh(), two, panels)
			K.put(sk, "Snow_Sleeves", _sleeves_mesh(), one)
			K.put(sk, "Snow_Scarf", _scarf_mesh(), one)
			var el := Elbows.new()
			el.name = "Elbows"
			sk.add_child(el)
			var kn := Knees.new()
			kn.name = "Knees"
			sk.add_child(kn)
			# (over another set's gown the coat and the scarf on it are pushed out over the skirt: over_fit.gd)
			OverFit.attach(sk, ["Snow_Coat", "Snow_Scarf"], "Snow_")
		"lower":
			K.put(sk, "Snow_Legs", _legs_mesh(), one)
			K.put(sk, "Snow_Boots", _boots_mesh(), one)


static func hull() -> PackedVector3Array:
	return H.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return HALO.crown(hull_pts)


static func wings(skin := "") -> Node3D:
	return WINGS.wings(skin)


# ================================================================ her arms round the coat

# After the animation: a forearm that would cross in front of her inside the coat turns out about its own upper arm, then
# the whole arm goes out from the shoulder until the elbow, forearm and hand clear the coat (coat_r, in the chest's
# space). Both only as far as this pose needs, both smooth in the pose, so nothing jumps; arms already clear (a throw, a
# cheer) are left alone.
class Elbows extends SkeletonModifier3D:
	const SA = "res://scripts/tall/snow_angel.gd"
	const TURN := 0.75             # the most a forearm turns out (radians)
	const OUT := 0.42              # the most an arm goes out
	const ROOM := [0.05, 0.062, 0.062, 0.05]     # what the sleeve needs at the elbow, mid forearm, cuff, mitten
	var _b := []
	var _chest := -1
	var _me: Script

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if _b.is_empty():
			_me = load(SA)
			_chest = sk.find_bone("chest")
			for s in ["l", "r"]:
				_b.append([sk.find_bone("upperarm." + s), sk.find_bone("lowerarm." + s), sk.find_bone("wrist." + s), sk.find_bone("hand." + s)])
		if _chest < 0 or _b[0].has(-1) or _b[1].has(-1):
			return
		var ct := sk.get_bone_global_pose(_chest) * sk.get_bone_global_rest(_chest).affine_inverse()
		var inv := ct.affine_inverse()
		for i in 2:
			var side := 1.0 if i == 0 else -1.0
			var ua := inv * sk.get_bone_global_pose(_b[i][0])
			var s0 := ua.origin
			var e: Vector3 = (inv * sk.get_bone_global_pose(_b[i][1])).origin
			var w: Vector3 = (inv * sk.get_bone_global_pose(_b[i][2])).origin
			var h: Vector3 = (inv * sk.get_bone_global_pose(_b[i][3])).origin
			h += (h - w) * 0.6
			# the forearm turned out about the upper arm, in proportion to how far it points inward
			var fa := w - e
			var inward := smoothstep(0.0, 0.16, -fa.x * side) * smoothstep(0.0, 0.12, fa.z)
			var turn := Basis.IDENTITY
			if inward > 0.0:
				var ax := (e - s0).normalized()
				# (which way round takes the forearm outward)
				var sgn := signf(ax.cross(fa).x * side)
				turn = Basis(ax, sgn * TURN * inward * _room(e + fa * 0.7, 0.16))
				w = e + turn * (w - e)
				h = e + turn * (h - e)
			# the whole arm out from the shoulder, as far as its tightest point needs
			var out := 0.0
			var pts := [e, (e + w) * 0.5, w, h]
			for k in 4:
				out = maxf(out, _need(s0, pts[k], side, ROOM[k]))
			if out <= 0.0 and inward <= 0.0:
				continue
			var r := Basis(Vector3.BACK, side * out) * turn
			var now := Transform3D(r * ua.basis, s0)
			var par := sk.get_bone_parent(_b[i][0])
			var loc := (sk.get_bone_global_pose(par).affine_inverse() * ct * now)
			sk.set_bone_pose_rotation(_b[i][0], loc.basis.get_rotation_quaternion())

	# 1 where p is inside the coat or near it, easing to 0 at `far` outside.
	func _room(p: Vector3, far: float) -> float:
		return 1.0 - smoothstep(0.02, far, _gap(p))

	func _gap(p: Vector3) -> float:
		var q := Vector2(p.x, p.z - _me.CZ)
		return q.length() - _me.coat_r(p.y, atan2(p.x, p.z - _me.CZ))

	# How far (radians) the arm must go out for p to clear the coat by `room`.
	func _need(s0: Vector3, p: Vector3, side: float, room: float) -> float:
		if _gap(p) >= room:
			return 0.0
		var lo := 0.0
		var hi := OUT
		for k in 7:
			var m := (lo + hi) * 0.5
			if _gap(s0 + Basis(Vector3.BACK, side * m) * (p - s0)) < room:
				lo = m
			else:
				hi = m
		return hi


# The sneak lifts each knee to her waist: in a long coat it came out over the coat's front, boot and all. A thigh going
# forward past FROM (radians from straight down) keeps only SHARE of the rest, as far as its foot is off the ground: the
# planted part of the step, and so its length and pace, stays the animation's own. Runs right after the crouch and before
# the coat's panels, which follow the thighs.
class Knees extends SkeletonModifier3D:
	const FROM := 0.7
	const SHARE := 0.1
	const LIFTED := Vector2(0.06, 0.34)   # the ankle this far over where it stands: from none of that to all of it

	var _legs := []
	var _hips := -1
	var _placed := false

	func _place() -> void:
		for m in get_parent().get_children():
			if m is SkeletonModifier3D and m.get("bends") != null and m.get_index() > get_index():
				get_parent().move_child(self, m.get_index())
				return

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if not _placed:
			_placed = true
			_place.call_deferred()
			_hips = sk.find_bone("hips")
			for s in ["l", "r"]:
				_legs.append([sk.find_bone("upperleg." + s), sk.find_bone("lowerleg." + s), sk.find_bone("foot." + s)])
		if _hips < 0 or _legs.any(func(l: Array) -> bool: return l.has(-1)):
			return
		var hm := (sk.get_bone_global_pose(_hips) * sk.get_bone_global_rest(_hips).affine_inverse()).basis.orthonormalized()
		for l: Array in _legs:
			var up := sk.get_bone_global_pose(l[0])
			var d := hm.inverse() * (sk.get_bone_global_pose(l[1]).origin - up.origin)
			var pitch := atan2(d.z, -d.y)
			if pitch < -1.8:
				pitch += TAU
			if pitch <= FROM:
				continue
			var over := pitch - FROM
			# (eased in, so the knee slows into its height instead of stopping)
			var kept := SHARE * over + (1.0 - SHARE) * 0.15 * (1.0 - exp(-over / 0.15))
			var lift := sk.get_bone_global_pose(l[2]).origin.y - sk.get_bone_global_rest(l[2]).origin.y
			var b := Basis(hm.x.normalized(), (over - kept) * smoothstep(LIFTED.x, LIFTED.y, lift)) * up.basis
			var par := sk.get_bone_global_pose(sk.get_bone_parent(l[0])).basis
			sk.set_bone_pose_rotation(l[0], (par.inverse() * b).get_rotation_quaternion())


# How far out the coat's pillows reach at height y, ang round from her front toward her left (her front's opening filled).
static func coat_r(y: float, ang: float) -> float:
	return _env(clampf(y, 0.8, ENV_TOP), ang) + 0.028 * smoothstep(1.7, 1.5, y)


# ================================================================ small tools

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# The torso's point at height y at the plain angle ang round her (atan2(x, z - CZ)), `d` off it: from a table of her
# surface and its outward way (heights every 2 cm, ENV_A angles), made once.
const B_Y0 := 1.06
const B_DY := 0.02
const B_N := 44


static func _body_table() -> Array:
	if _cache.has("btab"):
		return _cache["btab"]
	var ps := PackedVector3Array()
	var ns := PackedVector3Array()
	var m := 96
	for i in B_N:
		var y := B_Y0 + B_DY * i
		var pp := []
		var aa := []
		var qq := []
		for k in m + 1:
			var t := TAU * k / m
			var p := F.torso_th(y, t, 0.0, 1.0)
			pp.append(p)
			qq.append(F.torso_th(y, t, 0.02, 1.0))
			var a := atan2(p.x, p.z - CZ)
			if k > 0:
				a = float(aa[k - 1]) + wrapf(a - float(aa[k - 1]), -PI, PI)
			aa.append(a)
		var at := 0
		for j in ENV_A:
			var want := TAU * j / ENV_A
			while at < m - 1 and float(aa[at + 1]) < want:
				at += 1
			var f := clampf((want - float(aa[at])) / maxf(float(aa[at + 1]) - float(aa[at]), 1e-6), 0.0, 1.0)
			var p0: Vector3 = (pp[at] as Vector3).lerp(pp[at + 1], f)
			ps.append(p0)
			ns.append((((qq[at] as Vector3).lerp(qq[at + 1], f)) - p0) / 0.02)
	_cache["btab"] = [ps, ns]
	return _cache["btab"]


static func _at_angle(y: float, ang: float, d: float) -> Vector3:
	var tab := _body_table()
	var ps: PackedVector3Array = tab[0]
	var ns: PackedVector3Array = tab[1]
	var fy := clampf((y - B_Y0) / B_DY, 0.0, B_N - 1.001)
	var fa := fposmod(ang, TAU) / TAU * ENV_A
	var i := int(fy) * ENV_A
	var j := int(fa) % ENV_A
	var j2 := (j + 1) % ENV_A
	var ty := fy - int(fy)
	var ta := fa - floorf(fa)
	var p := ps[i + j].lerp(ps[i + j2], ta).lerp(ps[i + ENV_A + j].lerp(ps[i + ENV_A + j2], ta), ty)
	return p + ns[i + j].lerp(ns[i + j2], ta).lerp(ns[i + ENV_A + j].lerp(ns[i + ENV_A + j2], ta), ty) * d


# The coat's cloth without its pillows: a table of radii (ENV_N heights down from ENV_TOP, ENV_A angles). It hangs: from
# each height down it comes in no faster than `slope`, whatever her waist does, and spreads a little below the hips.
# The cloth's room over her at height y, `ang` round her: close on her shoulders, easy below; over her chest there is
# always room for the long hair of any other head, whose front locks lie down inside the coat.
static func _ease(y: float, ang: float) -> float:
	var chest := smoothstep(0.1, 0.55, cos(ang)) * smoothstep(1.8, 1.72, y)
	return lerpf(EASE, 0.016, smoothstep(1.46, 1.68, y) * (1.0 - chest)) + HAIR_ROOM * chest * smoothstep(1.22, 1.36, y) * smoothstep(1.78, 1.7, y)


static func _env_table() -> PackedFloat32Array:
	if _cache.has("env"):
		return _cache["env"]
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)
	var t := PackedFloat32Array()
	t.resize(ENV_N * ENV_A)
	for j in ENV_A:
		var ang := TAU * j / ENV_A
		var fr := 0.5 + 0.5 * cos(ang)
		# (down her back it lies in closer: long hair falls outside it)
		var slope := lerpf(0.3, 0.42, fr * fr) + 0.2 * smoothstep(0.2, -0.75, cos(ang))
		var flare := lerpf(0.15, 0.09, fr)
		var r := 0.0
		for i in ENV_N:
			var y := ENV_TOP - ENV_DY * i
			var body := 0.0
			if y >= 1.08:
				var p := _at_angle(y, ang, 0.0)
				body = Vector2(p.x, p.z - CZ).length() + _ease(y, ang)
			if y < 1.12:
				r += flare * ENV_DY
			else:
				r -= slope * ENV_DY
			r = maxf(r, body)
			t[i * ENV_A + j] = r
	# (smoothed: cloth bridges the valley between her breasts and every small hollow)
	for pass_i in 5:
		var s := t.duplicate()
		for i in ENV_N:
			for j in ENV_A:
				var acc := 0.0
				for q: Array in [[-1, 0, 1.0], [1, 0, 1.0], [0, -1, 1.5], [0, 1, 1.5], [0, 0, 1.5]]:
					acc += float(q[2]) * s[clampi(i + int(q[0]), 0, ENV_N - 1) * ENV_A + (j + int(q[1]) + ENV_A) % ENV_A]
				t[i * ENV_A + j] = maxf(acc / 6.5, s[i * ENV_A + j] - 0.0015)
	_cache["env"] = t
	return t


static func _env(y: float, ang: float) -> float:
	var t := _env_table()
	var fy := clampf((ENV_TOP - y) / ENV_DY, 0.0, ENV_N - 1.001)
	var fa := fposmod(ang, TAU) / TAU * ENV_A
	var i := int(fy)
	var j := int(fa) % ENV_A
	var j2 := (j + 1) % ENV_A
	var ty := fy - i
	var ta := fa - floorf(fa)
	return lerpf(lerpf(t[i * ENV_A + j], t[i * ENV_A + j2], ta), lerpf(t[(i + 1) * ENV_A + j], t[(i + 1) * ENV_A + j2], ta), ty)


# A point on the coat's cloth, `d` out from it: hanging below the shoulders, lying along them above.
static func coat_pt(y: float, ang: float, d: float) -> Vector3:
	var k := smoothstep(1.63, 1.75, y)
	var lo := Vector3.ZERO
	var hi := Vector3.ZERO
	if k < 1.0:
		var r := _env(y, ang) + d
		lo = Vector3(sin(ang) * r, y, CZ + cos(ang) * r)
	if k > 0.0:
		hi = _at_angle(y, ang, _ease(y, ang) + d)
	return lo.lerp(hi, k) if k < 1.0 else hi


# The angle where the front's edge is at height y (the same each side).
static func _edge_ang(y: float) -> float:
	var x := K.curve(OPEN, y)
	var a := 0.3
	for i in 6:
		var p := coat_pt(y, a, 0.0)
		a = atan2(x, p.z - CZ)
	return a


# A row's level at ang: the stitching wanders a little.
static func _level(k: int, ang: float) -> float:
	var w := 0.0 if k == 0 else (0.35 if k >= LEVELS.size() - 2 else 1.0)
	return LEVELS[k] + w * (0.007 * sin(ang * 2.0 + k * 1.7) + 0.004 * sin(ang * 5.0 + k * 2.9))


# A pillow's height (0..1) at t down its row: round, fullest a little below the middle (the down settles).
static func _pillow(t: float, skew := 1.3) -> float:
	return pow(maxf(sin(PI * pow(clampf(t, 0.0, 1.0), skew)), 0.0), 0.47)


# How full the coat is at row k, ang, t down it, before the row's own size: the stitched columns, the arms, the edges.
static func _full(k: int, ang: float, t: float, edge: float) -> float:
	var a := wrapf(ang, -PI, PI)
	var ab := absf(a)
	var f := 1.0
	# the seams down her sides, and stitches down the rows between, a row's never under the last row's
	var cols := [1.72, 2.62, 0.98] if k % 2 == 0 else [1.72, 2.2, PI, 0.72]
	for c: float in cols:
		var jig := 0.05 * (K.hash1(k * 3.1 + c * 7.0 + (0.5 if a > 0.0 else 0.0)) - 0.5) if c != 1.72 and c != PI else 0.0
		f *= 1.0 - (0.56 if c == 1.72 else 0.5) * g(ab - c - jig, 0.045)
	# each pillow its own fullness, and soft slumps in the down
	f *= 0.86 + 0.26 * K.noise2(a * 1.6 + k * 5.3 + 20.0, k * 2.1) + 0.07 * sin(a * 6.0 + k * 2.3 + t * 2.0)
	# pressed thin under her arms and where her wings grow
	f *= 1.0 - 0.72 * g(ab - 1.5, 0.55) * smoothstep(1.48, 1.62, LEVELS[k])
	f *= 1.0 - 0.3 * smoothstep(2.3, 2.9, ab) * smoothstep(1.4, 1.6, LEVELS[k])
	# easing down to the placket
	f *= sqrt(smoothstep(0.034, 0.075, (ab - edge) * 0.2))
	# and flat along the pockets' slits
	var s := (POCKET[1] - lerpf(LEVELS[k], LEVELS[k + 1], t)) / (POCKET[1] - POCKET[3])
	if s > -0.3 and s < 1.3:
		f *= 1.0 - 0.8 * g((ab - lerpf(POCKET[0], POCKET[2], s)) * 0.28, 0.034) * smoothstep(-0.2, 0.05, s) * smoothstep(1.2, 0.95, s)
	return f


# ================================================================ under the coat: the jumper, the arms' ends

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1, 1), P_JUMPER)
	F.torso(b, 24, 1.0, 0.0, F.CROTCH_Y, F.TOP_Y)
	var m := F.true_normals(b, b.commit(), true)
	# (only her front between the coat's edges, her seat and her neck are ever seen: the rest is not drawn)
	_cache["body"] = TH.cull(m, func(_c: Vector3, _p: float, cs: Array) -> bool:
		return cs.all(func(p: Vector3) -> bool: return p.y > 1.13 and p.y < 1.86 and (p.z < 0.0 or absf(p.x) > 0.12 or p.y < 1.56)))
	return _cache["body"]


# The jumper's lower half, hanging from under her bust to a ribbed hem at her hips, over whatever lower she wears.
static func _jumper_mesh() -> ArrayMesh:
	if _cache.has("jumper"):
		return _cache["jumper"]
	var b := K.Bag.new()
	b.use(GK.panel_rule(F.rule(), 1.2, 1.0, 0.0, true, 0.5))
	b.paint(Color(1, 0, 1, 1), P_JKNIT)
	var rows := []
	var uvs := []
	var n := 44
	var top := 1.6
	var hem := 1.05
	for i in 20:
		var t := i / 19.0
		var y := lerpf(top, hem, t)
		var row := []
		var uvr := []
		for j in n + 1:
			var ang := lerpf(-1.25, 1.25, float(j) / n)
			var d := 0.0025 + 0.009 * smoothstep(0.0, 0.3, t) - 0.004 * smoothstep(0.9, 0.93, t) + 0.0025 * sin(ang * 7.0 + y * 6.0) * smoothstep(0.1, 0.5, t)
			var p: Vector3
			if y > 1.1:
				p = _at_angle(y, ang, d)
			else:
				var q := _at_angle(1.1, ang, d)
				p = Vector3(q.x, y, q.z + 0.03 * (1.1 - y))
			row.append(p)
			uvr.append(Vector2(p.x / 0.0125, y / 0.0095))
		rows.append(row)
		uvs.append(uvr)
	var last: Array = rows[-1]
	var lip := []
	for p: Vector3 in last:
		lip.append(p + Vector3(0, 0.006, -0.007))
	rows.append(lip)
	uvs.append(uvs[-1])
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.02), false, uvs)
	_cache["jumper"] = TH.cull(b.commit(), _unseen)
	return _cache["jumper"]


# ================================================================ the coat

# Its panels: parted at her front's opening; behind her the two sides share the cloth across a wide middle, so a leg
# swinging back lifts the hem in one curve, not in a step.
static func _coat_rule() -> Callable:
	var fore: Callable = GK.panel_rule(F.rule(), 1.22, 1.0, 0.0, false, 0.2)
	var aft: Callable = GK.panel_rule(F.rule(), 1.22, 1.0, 0.0, false, 0.8)
	return func(p: Vector3) -> Dictionary: return fore.call(p) if p.z > 0.02 else aft.call(p)


# Cloth no pose shows: the lining away from the front's edges and well above the hem, the jumper past them.
static func _unseen(_c: Vector3, part: float, cs: Array) -> bool:
	if absf(part - P_LINING) < 0.1:
		# (behind her it stops lower, at her seat: the panels' fold there pushed it out through the coat as she ran)
		return cs.all(func(p: Vector3) -> bool:
			var an := absf(wrapf(atan2(p.x, p.z - CZ), -PI, PI))
			return (p.y > 1.16 and an > _edge_ang_c(p.y) + 0.45) or (p.y > 0.98 and an > 1.85))
	if absf(part - P_JKNIT) < 0.1:
		return cs.all(func(p: Vector3) -> bool: return absf(p.x) > (0.13 if p.y > 1.14 else 0.19))
	return false


static func _coat_mesh() -> ArrayMesh:
	if _cache.has("coat"):
		return _cache["coat"]
	var b := K.Bag.new()
	b.use(_coat_rule())
	var cols := 68
	# ---- the quilted outside, from her left front edge round her back to her right front edge
	var rows := []
	var uvs := []
	var uv2 := []
	var nk := LEVELS.size() - 1
	for k in nk:
		var ts: Array = [0.0, 0.06, 0.2, 0.41, 0.63, 0.83, 0.95] if k < nk - 1 else [0.0, 0.15, 0.6, 1.0]
		for t: float in ts:
			var row := []
			var uvr := []
			var u2 := []
			for j in cols + 1:
				var s := float(j) / cols
				# (closer columns at the front edges, where the pillows round down to the placket)
				s = s + 0.055 * sin(TAU * s) * -1.0 * 0.6
				var y0 := lerpf(LEVELS[k], LEVELS[k + 1], t)
				var e := _edge_ang_c(y0)
				var ang := lerpf(e, TAU - e, s)
				var y := lerpf(_level(k, ang), _level(k + 1, ang), t)
				var full := _full(k, ang, t, e)
				var pil := _pillow(t) if k < nk - 1 else pow(sin(PI * clampf(t * 0.8 + 0.1, 0.0, 1.0)), 0.7)
				var amp: float = PUFFS[k] * full
				# (the pillows sag: their fullest part hangs a little over the stitching below)
				var p := coat_pt(y, ang, 0.003 + amp * pil)
				if k > 0:
					p.y -= 0.011 * pil * full * smoothstep(0.3, 0.75, t)
				if k == nk - 1:
					# the hem band: gathered on its cord in small soft pleats
					p += Vector3(sin(ang), 0.0, cos(ang)) * 0.0035 * sin(ang * 46.0) * sin(PI * clampf(t, 0.08, 0.92))
				row.append(p)
				uvr.append(Vector2(ang * 0.27, k + t))
				u2.append(Vector2(clampf(pil * lerpf(0.35, 1.0, clampf(full, 0.0, 1.0)), 0.0, 1.0), K.hash1(k + 3.0)))
			rows.append(row)
			uvs.append(uvr)
			uv2.append(u2)
	# the hem turned in to the lining
	var row_in := []
	var y_hem: float = LEVELS[-1]
	for j in cols + 1:
		var s := float(j) / cols
		s = s - 0.033 * sin(TAU * s)
		var e := _edge_ang_c(y_hem)
		var ang := lerpf(e, TAU - e, s)
		row_in.append(coat_pt(y_hem + 0.004, ang, -LINE_IN))
	rows.append(row_in)
	uvs.append(uvs[-1])
	uv2.append(uv2[-1])
	b.paint(Color(0, 1, 1, 1), P_COAT)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.12 if p.y > 1.8 else 0.0, p.z - CZ), false, uvs, uv2)
	# ---- the lining: a smooth inside, seen past the front's edges and up under the hem
	b.group()
	b.paint(Color(1, 1, 1, 1), P_LINING)
	rows = []
	var lc := 36
	for i in 15:
		var y := lerpf(1.88, LEVELS[-1] + 0.004, i / 14.0)
		var e := _edge_ang_c(y)
		var row := []
		for j in lc + 1:
			# (deeper between the hem and her hips, where the panels bend the two layers most)
			row.append(coat_pt(y, lerpf(e, TAU - e, float(j) / lc), -LINE_IN - 0.008 * smoothstep(0.85, 0.9, y) * smoothstep(1.25, 1.1, y)))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(-p.x, 0.0, CZ - p.z), false)
	# ---- a placket down each front edge: a flat padded band, thick enough to close the coat's edge
	for side: float in [1.0, -1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_BAND)
		rows = []
		uvs = []
		var ny := 30
		for i in ny + 1:
			var y := lerpf(1.886, LEVELS[-1] - 0.002, float(i) / ny)
			var e := _edge_ang_c(y)
			var x := K.curve(OPEN, y)
			var row := []
			var uvr := []
			# round its section: [across from the edge (metres, + away from her middle), off the cloth, u]
			for q: Array in [[0.03, -LINE_IN - 0.001, -0.3], [0.004, -LINE_IN - 0.002, -0.1], [-0.005, -0.006, 0.0], [-0.0055, 0.006, 0.03], [-0.001, 0.0175, 0.1], [0.01, 0.0225, 0.27],
					[0.024, 0.0235, 0.55], [0.035, 0.022, 0.85], [0.041, 0.0165, 0.97], [0.0435, 0.002, 1.05]]:
				var a := e + float(q[0]) / maxf(_ring_r(y, e), 0.05)
				row.append(coat_pt(y, side * a, float(q[1])))
				uvr.append(Vector2(q[2], y))
			rows.append(row)
			uvs.append(uvr)
		var mid := func(p: Vector3) -> Vector3:
			var e := _edge_ang_c(p.y)
			return p - coat_pt(p.y, side * (e + 0.02 / maxf(_ring_r(p.y, e), 0.05)), 0.0)
		b.grid(rows, mid, false, uvs)
		# snaps down her left band, with a small raised rim
		b.paint(Color(1, 1, 1, 1), P_SNAP)
		for y: float in ([1.62, 1.49, 1.36, 1.225, 1.085, 0.945] if side > 0.0 else []):
			var e := _edge_ang_c(y)
			var a := side * (e + 0.0215 / _ring_r(y, e))
			var c := coat_pt(y, a, 0.0232)
			var nrm := (coat_pt(y, a, 0.03) - c).normalized()
			var up := (Vector3.UP - nrm * nrm.y).normalized()
			var rt := up.cross(nrm)
			var disc := []
			for q: Array in [[0.0098, -0.001], [0.0092, 0.003], [0.006, 0.003], [0.0, 0.0038]]:
				var ring := []
				for m in 10:
					var aa := TAU * m / 10.0
					ring.append(c + (rt * cos(aa) + up * sin(aa)) * float(q[0]) + nrm * float(q[1]))
				disc.append(ring)
			b.group()
			b.grid(disc, func(p: Vector3) -> Vector3: return (p - c) + nrm * 0.004, true)
	# ---- slanted pockets on her hips: a padded welt each, across the pillows
	for side: float in [1.0, -1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 0.5), P_BAND)
		rows = []
		uvs = []
		var np := 15
		for i in np + 1:
			var t := float(i) / np
			var y := lerpf(POCKET[1], POCKET[3], t)
			var a := side * (lerpf(POCKET[0], POCKET[2], t))
			var top := _coat_off(y, a)
			var end := sqrt(maxf(1.0 - pow(absf(t * 2.0 - 1.0), 8.0), 0.0))
			var row := []
			var uvr := []
			for q: Array in [[-0.0135, -0.016, 0.0], [-0.0125, 0.003, 0.15], [-0.007, 0.0065, 0.35], [0.004, 0.0065, 0.6], [0.0095, 0.003, 0.85], [0.0105, -0.016, 1.0]]:
				var aa := a + side * float(q[0]) / 0.28
				row.append(coat_pt(y, aa, top + float(q[1]) * end - 0.01 * (1.0 - end)))
				uvr.append(Vector2(q[2], y))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - CZ), false, uvs)
	_cache["coat"] = TH.cull(b.commit(), _unseen)
	return _cache["coat"]


# How far the pillows stand off the cloth at (y, ang), softened (for what lies on them: the pocket welts, the scarf).
static func _coat_off(y: float, ang: float) -> float:
	var best := 0.0
	for dy: float in [-0.02, 0.0, 0.02]:
		for k in LEVELS.size() - 2:
			var y0 := _level(k, ang)
			var y1 := _level(k + 1, ang)
			if y + dy <= y0 and y + dy >= y1:
				var t := (y0 - y - dy) / (y0 - y1)
				best = maxf(best, 0.003 + PUFFS[k] * _full(k, ang, t, _edge_ang_c(y)) * _pillow(t))
	return best


static func _ring_r(y: float, ang: float) -> float:
	var p := coat_pt(y, ang, 0.0)
	return Vector2(p.x, p.z - CZ).length()


# _edge_ang from a small table.
static func _edge_ang_c(y: float) -> float:
	if not _cache.has("edge"):
		var t := PackedFloat32Array()
		for i in 60:
			t.append(_edge_ang(0.8 + 0.02 * i))
		_cache["edge"] = t
	var e: PackedFloat32Array = _cache["edge"]
	var f := clampf((y - 0.8) / 0.02, 0.0, 54.999)
	return lerpf(e[int(f)], e[int(f) + 1], f - int(f))


# ================================================================ the sleeves, their cuffs, the mittens

static func _sleeves_mesh() -> ArrayMesh:
	if _cache.has("sleeves"):
		return _cache["sleeves"]
	var b := K.Bag.new()
	b.use(F.rule())
	var n := 20
	for side: float in [1.0, -1.0]:
		var rows := []
		var uvs := []
		var uv2 := []
		var nk := S_LEVELS.size() - 1
		for k in nk:
			for t: float in [0.0, 0.07, 0.22, 0.43, 0.65, 0.85, 0.96]:
				if k == 0 and t < 0.05:
					continue
				var row := []
				var uvr := []
				var u2 := []
				for j in n + 1:
					var phi := TAU * (j % n) / n
					# (the stitching runs round the arm a little unevenly; hanging, the down settles toward the hand)
					var wob := 0.005 * sin(phi * 2.0 + k * 1.9 + side) + 0.003 * sin(phi * 3.0 + k)
					var w0 := wob if k > 0 else 0.0
					var w1 := (0.005 * sin(phi * 2.0 + (k + 1) * 1.9 + side) + 0.003 * sin(phi * 3.0 + k + 1)) if k + 1 < nk else 0.0
					var x := lerpf(S_LEVELS[k] + w0, S_LEVELS[k + 1] + w1, t)
					var under := 0.5 - 0.5 * cos(phi)              # (0 her arm's outside .. 1 the side against her)
					var crook := smoothstep(0.2, 1.0, sin(phi)) * g(x - F.ELBOW_X, 0.07)
					var full := 0.88 + 0.24 * K.noise2(phi * 1.1 + k * 4.1 + (30.0 if side > 0.0 else 60.0), k * 1.7) if j < n else 0.0
					if j == n:
						full = 0.88 + 0.24 * K.noise2(k * 4.1 + (30.0 if side > 0.0 else 60.0), k * 1.7)
					full = lerpf(full, 1.0, smoothstep(5.2, TAU, phi) + smoothstep(0.6, 0.0, phi))
					full *= 1.0 - under * lerpf(0.86, 0.4, smoothstep(0.3, 0.62, x))
					full *= 1.0 - 0.5 * crook
					# (stitched down in places round each row, never in line with the last)
					for q in 3:
						full *= 1.0 - 0.42 * g(wrapf(phi - (0.5 + q * TAU / 3.0 + (k % 2) * TAU / 6.0 + 0.3 * sin(k * 2.7 + q)), -PI, PI), 0.17)
					var pil := _pillow(t, 1.35)
					var d: float = S_EASE * lerpf(0.42, 1.0, smoothstep(0.2, 0.62, x)) * (1.0 - 0.6 * under * smoothstep(0.6, 0.35, x)) + (S_PUFFS[k] as float) * full * pil
					# (gathered into the cuff at the end)
					d = lerpf(d, 0.012, smoothstep(0.93, S_LEVELS[-1], x) * (1.0 - pil))
					row.append(F.arm_point(side, x + 0.010 * pil * full * smoothstep(0.3, 0.8, t), phi, d))
					uvr.append(Vector2(float(j) / n * 0.44, 20.0 + k + t))
					u2.append(Vector2(clampf(pil * lerpf(0.6, 1.0, clampf(full, 0.0, 1.0)), 0.0, 1.0), K.hash1(k + 11.0)))
				rows.append(row)
				uvs.append(uvr)
				uv2.append(u2)
		var last := []
		for j in n + 1:
			last.append(F.arm_point(side, S_LEVELS[-1] - 0.004, TAU * (j % n) / n, 0.006))
		rows.append(last)
		uvs.append(uvs[-1])
		uv2.append(uv2[-1])
		b.group()
		b.paint(Color(0.5, 1, 1, 1), P_COAT)
		var out := func(p: Vector3) -> Vector3:
			var c := F.arm_center(side, absf(p.x))
			return Vector3(side * 0.02 if absf(p.x) > S_LEVELS[-1] - 0.02 else 0.0, p.y - c.y, p.z - c.z)
		b.grid(rows, out, false, uvs, uv2)
		# the knitted cuff, hugging her wrist
		b.group()
		b.paint(Color(0, 1, 1, 1), P_WOOL)
		rows = []
		uvs = []
		var ribs := 16
		var m := ribs * 2
		for e: Array in [[CUFF_X0, 0.006, 0.0], [0.95, 0.0138, 1.0], [0.97, 0.0148, 1.0], [0.986, 0.0135, 1.0], [CUFF_X1, 0.0095, 0.4], [CUFF_X1 - 0.003, 0.003, 0.0]]:
			var row := []
			var uvr := []
			for j in m + 1:
				var phi := TAU * (j % m) / m
				row.append(F.arm_point(side, minf(float(e[0]), 0.985), phi, float(e[1]) + 0.0018 * cos(phi * ribs) * float(e[2])) + Vector3(side * maxf(float(e[0]) - 0.985, 0.0), 0, 0))
				uvr.append(Vector2(float(j) / m * ribs, float(e[0]) / 0.0085))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3:
			var c := F.arm_center(side, absf(p.x))
			return Vector3(0.0, p.y - c.y, p.z - c.z), false, uvs)
		_mitten(b, side)
	_cache["sleeves"] = b.commit()
	return _cache["sleeves"]


# A mitten over the shared hand (F.hand: palm down, its fingers to x 1.165, the thumb forward): a round knitted paddle,
# fuller over the knuckles, its end closing in a soft round and curling down with her fingers; the thumb its own tube,
# rooted inside it.
static func _mitten(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 0, 1, 1), P_MITT)
	var z0 := K.curve(F.ARM_ZS, 1.0) + 0.004
	var n := 18
	var rows := []
	var uvs := []
	# [x, half width (z), half height (y), middle's drop, middle's z]
	for e: Array in [[0.966, 0.034, 0.028, 0.0, 0.0], [0.985, 0.0385, 0.0315, 0.0, 0.0], [1.005, 0.0425, 0.033, -0.001, 0.001], [1.03, 0.0465, 0.0335, -0.002, 0.002],
			[1.055, 0.0485, 0.0325, -0.004, 0.002], [1.08, 0.0485, 0.0315, -0.007, 0.001], [1.105, 0.0465, 0.030, -0.0105, 0.0], [1.128, 0.0425, 0.0275, -0.0145, -0.001],
			[1.148, 0.036, 0.024, -0.0185, -0.001], [1.164, 0.027, 0.019, -0.022, -0.001], [1.174, 0.0165, 0.012, -0.0245, -0.001], [1.179, 0.004, 0.003, -0.026, -0.001]]:
		var row := []
		var uvr := []
		for j in n + 1:
			var a := TAU * (j % n) / n
			var cy := cos(a)
			var sz := sin(a)
			row.append(Vector3(float(e[0]) * side, F.ARM_Y - 0.002 + float(e[3]) + cy * float(e[2]), z0 + float(e[4]) + signf(sz) * pow(absf(sz), 0.9) * float(e[1])))
			uvr.append(Vector2(float(j) / n * 24.0, float(e[0]) / 0.0092))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3((absf(p.x) - 1.12) * side * smoothstep(1.13, 1.17, absf(p.x)), p.y - F.ARM_Y + 0.004 + 0.02 * smoothstep(1.08, 1.17, absf(p.x)), p.z - z0), false, uvs)
	b.group()
	var path := K.spline([Vector3(1.0 * side, F.ARM_Y - 0.007, z0 + 0.018), Vector3(1.022 * side, F.ARM_Y - 0.011, z0 + 0.046), Vector3(1.05 * side, F.ARM_Y - 0.017, z0 + 0.064),
			Vector3(1.082 * side, F.ARM_Y - 0.024, z0 + 0.07)], 10)
	var fr: Array = K.frames(path, Vector3.UP)
	rows = []
	uvs = []
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		var r := lerpf(0.0205, 0.0178, t) * sqrt(maxf(1.0 - pow(smoothstep(0.62, 1.0, t), 2.4) * 0.985, 0.0))
		var row := []
		var uvr := []
		for j in 13:
			var a := TAU * (j % 12) / 12.0
			row.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * r)
			uvr.append(Vector2(float(j), t * 9.0))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var best := path[0] as Vector3
		for q: Vector3 in path:
			if q.distance_to(p) < best.distance_to(p):
				best = q
		return p - best, false, uvs)


# ================================================================ the scarf

const BLOCK := 0.2912          # one block of white and one of ice blue along it (26 rows of stitches)


# Two turns of it, each a soft ring: [middle, outward way, half width, half thickness] at the angle a round her neck
# (from her front toward her left). The first is snug, right under her chin; the second lies lower and wider over the
# coat's shoulders, drooping in front.
static func _wrap(which: int, a: float) -> Array:
	var c := cos(a)
	var fr := pow(0.5 + 0.5 * c, 1.7)
	var front := smoothstep(-0.4, 0.7, c)
	if which == 0:
		return [Vector3(sin(a) * (0.113 + 0.004 * sin(a * 3.0 + 1.0)), lerpf(1.972, 1.927, fr) + 0.005 * sin(a * 2.0 + 0.6), c * lerpf(0.103, 0.137, front)),
				Vector3(sin(a), 0.12 + 0.2 * fr, c), 0.046, 0.0265 + 0.003 * sin(a * 3.0)]
	return [Vector3(sin(a) * (0.147 + 0.005 * sin(a * 3.0)), lerpf(1.934, 1.861, fr) + 0.011 * sin(a + 0.4), c * lerpf(0.13, 0.192, front)),
			Vector3(sin(a), 0.42, c), 0.052 + 0.004 * sin(a * 2.0 + 2.0), 0.031 + 0.003 * sin(a * 4.0 + 1.0)]


# Its two ends, each [middle, outward way, half width, half thickness] from the top down: the long one comes up behind the
# second turn, over it and down her front; the short one drops out from under it.
static func _ends(which: int) -> Array:
	var out := []
	var x0 := 0.037
	var y0 := 1.775
	var y1 := 1.29
	var x1 := 0.05
	if which == 0:
		out = [[Vector3(0.03, 1.872, 0.152), Vector3(0, 0.3, -1), 0.034, 0.014], [Vector3(0.031, 1.913, 0.163), Vector3(0, 0.8, -0.6), 0.036, 0.0165],
				[Vector3(0.033, 1.927, 0.194), Vector3(0, 1, 0.35), 0.038, 0.018], [Vector3(0.035, 1.899, 0.227), Vector3(0, 0.6, 0.8), 0.038, 0.018],
				[Vector3(0.036, 1.845, 0.247), Vector3(0, 0.15, 1), 0.037, 0.017]]
	else:
		x0 = -0.036
		x1 = -0.046
		y1 = 1.5
		out = [[Vector3(-0.03, 1.86, 0.178), Vector3(0, 0.42, 1), 0.031, 0.01], [Vector3(-0.032, 1.828, 0.174), Vector3(0, 0.42, 1), 0.032, 0.01]]
	var n := 12 if which == 0 else 7
	for i in n:
		var t := float(i) / (n - 1)
		var y := lerpf(y0, y1, t)
		var x := lerpf(x0, x1, t) + 0.003 * sin(t * 7.0 + which)
		out.append([Vector3(x, y, _front_z(x, y) + (0.02 if which == 0 else 0.017)), Vector3(x * 0.8, 0.0, 1.0).normalized(), 0.036, 0.0155])
	return out


# What the scarf's ends lie on at (x, y): the hanging line of the coat's edges and her jumper (z).
static func _front_z(x: float, y: float) -> float:
	var ang := atan2(x, 0.2)
	var yy := minf(y, 1.74)
	var z := CZ + cos(ang) * _env(yy, ang)
	return z + 0.021


static func _scarf_mesh() -> ArrayMesh:
	if _cache.has("scarf"):
		return _cache["scarf"]
	var b := K.Bag.new()
	b.use(func(p: Vector3) -> Dictionary:
		# round her neck it rides the chest, its top going a little with her chin; the ends hang on her chest and waist
		if p.y > 1.8:
			var h := 0.32 * smoothstep(1.86, 1.96, p.y)
			return {"chest": 1.0 - h, "head": h}
		var sp := smoothstep(1.5, 1.32, p.y) * 0.75
		var hp := smoothstep(1.36, 1.2, p.y) * 0.5
		return {"chest": 1.0 - sp, "spine": sp * (1.0 - hp), "hips": sp * hp})
	b.paint(Color(0, 0, 1, 1), P_WOOL)
	for w in 2:
		var ring := []
		for i in 49:
			ring.append(_wrap(w, TAU * (i % 48) / 48.0))
		_strip(b, ring, true, 0.05 + 0.17 * w)
	for w in 2:
		b.paint(Color(0, 0, 1, 1), P_WOOL)
		var ctl := _ends(w)
		var ps := []
		for c: Array in ctl:
			ps.append(c[0])
		var m := (ps.size() - 1) * 3
		var fine := K.spline(ps, m)
		var list := []
		for i in m + 1:
			var i0 := mini(i / 3, ctl.size() - 2)
			var t := i / 3.0 - i0
			list.append([fine[i], (ctl[i0][1] as Vector3).lerp(ctl[i0 + 1][1], t), lerpf(ctl[i0][2], ctl[i0 + 1][2], t), lerpf(ctl[i0][3], ctl[i0 + 1][3], t)])
		_strip(b, list, false, 0.12 + 0.1 * w)
		_pom(b, (fine[m] as Vector3) + Vector3(0, -0.03, 0.01), 0.037, 1.0, w + 1.0)
	_cache["scarf"] = b.commit()
	return _cache["scarf"]


# A soft folded band of knitting along `list` ([middle, outward way, half width, half thickness]): a squarish oval with
# two lengthwise folds wandering along its outside. An open band is drawn in at its far end (to its pom-pom). `run0` where
# along the scarf's colours it starts (metres).
static func _strip(b, list: Array, closed: bool, run0: float) -> void:
	b.group()
	var sides := 14
	var n := list.size()
	var rows := []
	var uvs := []
	var len := 0.0
	for i in range(1, n):
		len += (list[i][0] as Vector3).distance_to(list[i - 1][0])
	# (a whole number of colour blocks round a closed ring: no seam)
	var k := 1.0
	if closed:
		k = roundf(len / BLOCK) * BLOCK / len
	var run := 0.0
	for i in n:
		var c: Vector3 = list[i][0]
		if i > 0:
			run += c.distance_to(list[i - 1][0])
		var prev: Vector3 = list[i - 1][0] if i > 0 else (list[n - 2][0] if closed else c)
		var next: Vector3 = list[i + 1][0] if i < n - 1 else (list[1][0] if closed else c)
		var tg := (next - prev).normalized()
		var o: Vector3 = list[i][1]
		o = (o - tg * o.dot(tg)).normalized()
		var w := tg.cross(o).normalized()
		var narrow := 1.0
		if not closed:
			var end := float(n - 1 - i)
			narrow = lerpf(0.42, 1.0, smoothstep(0.0, 3.5, end))
		# (the folds close up on themselves round a ring)
		var f := TAU * run / len if closed else run * 9.0
		var row := []
		var uvr := []
		for j in sides + 1:
			var a := TAU * (j % sides) / sides
			var ca := cos(a)
			var sa := sin(a)
			var x := signf(ca) * pow(absf(ca), 0.8)
			var fold := 1.0 + (0.26 * sin(x * 2.6 + (3.0 * f if closed else f) + 1.0) + 0.1 * sin((7.0 * f if closed else f * 2.3) + x)) * maxf(sa, 0.0)
			row.append(c + w * x * float(list[i][2]) * narrow + o * signf(sa) * pow(absf(sa), 0.75) * float(list[i][3]) * fold * lerpf(0.75, 1.0, narrow))
			uvr.append(Vector2(float(j) / sides * 18.0, (run0 + run * k) / 0.0112))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var best := 1e9
		var c := Vector3.ZERO
		for q: Array in list:
			var dd := (q[0] as Vector3).distance_squared_to(p)
			if dd < best:
				best = dd
				c = q[0]
		return p - c, false, uvs)


# A yarn pom-pom: a ball of cut ends, a little uneven.
static func _pom(b, c: Vector3, r: float, blue: float, seed: float) -> void:
	b.group()
	b.paint(Color(blue, 0, 1, 1), P_POM)
	b.blob(c, 11, 16, func(d: Vector3) -> Vector3:
		var k := 0.93 + 0.1 * K.noise2(atan2(d.x, d.z) * 3.2 + seed * 7.0 + 40.0, d.y * 6.0 + 9.0) + 0.05 * sin(d.x * 19.0 + seed) * sin(d.y * 17.0) * sin(d.z * 18.0 + 1.0)
		return d * r * k)


# ================================================================ trousers and boots

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	# (their hips, just off her body: another set's top brings its own underneath, which came through the cloth)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_TROUSER)
	F.torso(b, 30, 1.0, HIP_D, F.CROTCH_Y, HIP_TOP, false)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_TROUSER)
		GK.trouser_leg(b, F, side, F.LEG_TOP, TROUSERS.merged({"phase": 0.5 if side > 0.0 else 2.1}), 18)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# The boot's shaft: its middle and radius at height y.
const SHAFT := [[0.1, 0.06], [0.15, 0.0635], [0.2, 0.065], [0.26, 0.0685], [0.32, 0.0725], [BOOT_TOP, 0.0745]]
const SHAFT_ROWS := [0.385, 0.275, 0.17, 0.09]       # its padding's stitched lines


static func _shaft_pt(side: float, y: float, a: float, extra := 0.0) -> Vector3:
	var c := F.leg_center(side, maxf(y, 0.15))
	c.y = y
	c.z += 0.004
	var pil := 0.0
	for k in SHAFT_ROWS.size() - 1:
		if y <= SHAFT_ROWS[k] and y >= SHAFT_ROWS[k + 1]:
			pil = _pillow((SHAFT_ROWS[k] - y) / (SHAFT_ROWS[k] - SHAFT_ROWS[k + 1]), 1.15)
	# (flat down the front, where the tongue and laces are)
	var fl := smoothstep(0.55, 0.9, cos(a))
	var r := K.curve(SHAFT, y) + 0.0115 * pil * (1.0 - fl) + 0.004 * fl + extra
	return c + Vector3(sin(a) * r * side, 0.0, cos(a) * r)


# The boot's foot along z: [z, half width, top].
const VAMP := [[-0.142, 0.012, 0.055], [-0.137, 0.028, 0.085], [-0.122, 0.041, 0.125], [-0.095, 0.0475, 0.15], [-0.06, 0.05, 0.165], [-0.02, 0.0515, 0.163], [0.02, 0.054, 0.146],
		[0.06, 0.0575, 0.122], [0.1, 0.06, 0.106], [0.14, 0.0595, 0.096], [0.17, 0.0545, 0.086], [0.192, 0.0445, 0.074], [0.206, 0.03, 0.06], [0.212, 0.012, 0.048]]
const SOLE_H := 0.034


static func _boots_mesh() -> ArrayMesh:
	if _cache.has("boots"):
		return _cache["boots"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		var hx: float = F.HIP_X * side
		# ---- the foot: rounded over, padded, its toe a big soft round
		b.group()
		b.paint(Color(1, 1, 1, 1), P_BOOT)
		var rows := []
		var uv2 := []
		var n := 15
		for e: Array in [[-0.1425, 0.001, 0.045]] + VAMP + [[0.2125, 0.001, 0.045]]:
			var row := []
			var u2 := []
			for j in n:
				var a := lerpf(-0.12, PI + 0.12, float(j) / (n - 1))
				var h: float = float(e[2]) - SOLE_H + 0.006
				var cy := pow(maxf(sin(a), 0.0), 0.82)
				var cx := signf(cos(a)) * pow(absf(cos(a)), 0.72)
				# (rounded in at its foot, over the sole)
				var w: float = float(e[1]) * (1.0 - 0.1 * smoothstep(0.35, 0.0, cy))
				row.append(Vector3(hx + cx * w, SOLE_H - 0.006 + cy * h, e[0]))
				u2.append(Vector2(0.4 + 0.6 * smoothstep(0.0, 0.6, cy), 0.0))
			rows.append(row)
			uv2.append(u2)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - hx, p.y - 0.05, (p.z - 0.03) * 0.35), false, [], uv2)
		# ---- the padded shaft
		b.group()
		rows = []
		uv2 = []
		var m := 18
		for i in 14:
			var y := lerpf(BOOT_TOP, 0.085, i / 13.0)
			var row := []
			var u2 := []
			for j in m + 1:
				var a := TAU * (j % m) / m
				var p := _shaft_pt(side, y, a)
				row.append(p)
				var c := _shaft_pt(side, y, a, -K.curve(SHAFT, y))
				u2.append(Vector2(clampf((Vector2(p.x - c.x, p.z - c.z).length()) / 0.0115, 0.0, 1.0), 1.0))
			rows.append(row)
			uv2.append(u2)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - hx, 0.0, p.z - F.leg_center(side, maxf(p.y, 0.15)).z), false, [], uv2)
		# ---- the sole: a thick block round the foot's outline, a rounded edge, deep treads
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SOLE)
		var ring0 := []
		var seg := 36
		for j in seg:
			ring0.append(_outline(hx, TAU * j / seg))
		rows = []
		var uvs := []
		for e: Array in [[0.004, 0.0], [0.004, 0.9], [0.0025, 0.965], [0.007, 1.0], [0.0155, 1.0], [0.018, 0.985], [0.0205, 1.0], [0.0315, 1.005], [0.036, 0.985], [0.0375, 0.9], [0.0375, 0.0]]:
			var row := []
			var uvr := []
			for j in seg + 1:
				var q: Vector2 = ring0[j % seg]
				var c := Vector2(hx, clampf(q.y, -0.09, 0.15))
				var tread := 0.0
				if float(e[0]) < 0.01:
					tread = 0.004 * step_wave(j)
				var qq := c + (q - c) * float(e[1]) - (q - c).normalized() * tread
				row.append(Vector3(qq.x, e[0], qq.y))
				uvr.append(Vector2(float(j) / seg, e[0]))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3:
			var c := Vector2(hx, clampf(p.z, -0.09, 0.15))
			return Vector3(p.x - c.x, (p.y - 0.018) * 1.5, p.z - c.y), false, uvs)
		# ---- the wool cuff, a fat ribbed roll round the top
		b.group()
		b.paint(Color(0, 1, 1, 1), P_WOOL)
		var ribs := 22
		var rm := ribs * 2
		rows = []
		uvs = []
		for e: Array in [[0.352, 0.0, 0.0], [0.348, 0.008, 0.4], [0.354, 0.0175, 0.9], [0.375, 0.023, 1.0], [0.399, 0.0218, 1.0], [0.413, 0.0165, 0.9], [0.42, 0.0075, 0.6], [0.418, -0.0015, 0.2], [0.4, -0.006, 0.0]]:
			var row := []
			var uvr := []
			for j in rm + 1:
				var a := TAU * (j % rm) / rm
				var p := _shaft_pt(side, BOOT_TOP, a, float(e[1]) + 0.0026 * cos(a * ribs) * float(e[2]) - 0.004 * smoothstep(0.55, 0.9, cos(a)))
				p.y = float(e[0]) + 0.003 * sin(a * 2.0 + 1.0)
				row.append(p)
				uvr.append(Vector2(float(j) / rm * ribs, float(e[0]) / 0.0095))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3:
			var c := F.leg_center(side, 0.38)
			var o := Vector3(p.x - c.x, 0.0, p.z - c.z - 0.004)
			var rr := o.length()
			return o / rr * (rr - 0.079) + Vector3(0, p.y - 0.384, 0), false, uvs)
		_laces(b, side)
	_cache["boots"] = b.commit()
	return _cache["boots"]


static func step_wave(j: int) -> float:
	return 1.0 if j % 4 < 2 else 0.0


# The sole's outline round the foot (x, z) at the turn a: the vamp's widths, a little out.
static func _outline(hx: float, a: float) -> Vector2:
	var z := 0.036 + cos(a) * 0.186
	var w := K.curve(VAMP, z)
	var sx := sin(a)
	# (rounded at both ends)
	var e := absf(cos(a))
	w = minf(w + 0.006, 0.0665 * pow(maxf(1.0 - pow(e, 3.2), 0.0), 0.5) + 0.002)
	return Vector2(hx + signf(sx) * w if absf(sx) > 1e-4 else hx, z)


# A point on the boot's front, q 0 (over the toes' root) .. 1 (under the cuff), x across, d off it.
static func _tongue(side: float, q: float, x: float, d: float) -> Vector3:
	var yz := K.spline([Vector3(0, 0.127, 0.062), Vector3(0, 0.149, 0.032), Vector3(0, 0.182, 0.0145), Vector3(0, 0.23, 0.022), Vector3(0, 0.29, 0.0395), Vector3(0, 0.345, 0.0545)], 30)
	var f := clampf(q, 0.0, 1.0) * 30.0
	var i := mini(int(f), 29)
	var p: Vector3 = (yz[i] as Vector3).lerp(yz[i + 1], f - i)
	var t: Vector3 = ((yz[i + 1] as Vector3) - (yz[i] as Vector3)).normalized()
	var nrm := Vector3(0, -t.z, t.y)
	if nrm.z < 0.0:
		nrm = -nrm
	return Vector3(F.HIP_X * side + x, p.y, p.z - 9.0 * x * x) + nrm * d


# Laces: a padded tongue, eyelets down both sides, the lace crossing between them, a bow at the top.
static func _laces(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BOOT)
	var rows := []
	var uv2 := []
	for i in 13:
		var q := i / 12.0
		var row := []
		var u2 := []
		for e: Array in [[-0.031, -0.008], [-0.027, 0.0035], [-0.016, 0.0075], [0.0, 0.0088], [0.016, 0.0075], [0.027, 0.0035], [0.031, -0.008]]:
			row.append(_tongue(side, q, float(e[0]) * lerpf(1.0, 0.92, q), float(e[1]) - 0.006 * smoothstep(0.1, 0.0, q)))
			u2.append(Vector2(0.55 + 0.4 * (1.0 - absf(float(e[0])) / 0.031), 0.5))
		rows.append(row)
		uv2.append(u2)
	b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3(0, 0.5, 1.0), false, [], uv2)
	var holes := 5
	b.paint(Color(1, 1, 1, 1), P_LACE)
	var sides := 5
	for k in holes:
		var q0 := lerpf(0.12, 0.9, float(k) / (holes - 1))
		var q1 := lerpf(0.12, 0.9, float(k + 1) / (holes - 1))
		for s: float in [-1.0, 1.0]:
			if k < holes - 1:
				# (one strand rides over the other where they cross)
				var over := 0.0045 if (s > 0.0) == (k % 2 == 0) else 0.0
				var path := []
				for i in 7:
					var t := i / 6.0
					var x := lerpf(-0.0235, 0.0235, t) * s
					path.append(_tongue(side, lerpf(q0, q1, t), x, 0.0095 + (0.0025 + over) * sin(PI * t) - 0.004 * pow(absf(t * 2.0 - 1.0), 6.0)))
				b.group()
				b.round_tube(path, Vector3.UP, sides, func(_t: float) -> float: return 0.0042)
	# the bar across the first eyelets, and the bow over the last
	var bar := []
	for i in 5:
		bar.append(_tongue(side, 0.12, lerpf(-0.0235, 0.0235, i / 4.0), 0.0115))
	b.group()
	b.round_tube(bar, Vector3.UP, sides, func(_t: float) -> float: return 0.0042)
	var kn := _tongue(side, 0.9, 0.0, 0.017)
	b.group()
	b.blob(kn, 6, 8, func(d: Vector3) -> Vector3: return d * Vector3(0.0085, 0.0065, 0.0065))
	for s: float in [-1.0, 1.0]:
		var loop := K.spline([kn, kn + Vector3(0.02 * s, 0.011, 0.007), kn + Vector3(0.041 * s, 0.003, 0.004), kn + Vector3(0.036 * s, -0.013, 0.006), kn + Vector3(0.017 * s, -0.007, 0.009), kn], 12)
		b.group()
		b.round_tube(loop, Vector3.FORWARD, sides, func(_t: float) -> float: return 0.0038)
		var end := K.spline([kn, kn + Vector3(0.01 * s, -0.016, 0.008), kn + Vector3(0.017 * s, -0.036, 0.002), kn + Vector3(0.021 * s, -0.052, -0.006)], 6)
		b.group()
		b.round_tube(end, Vector3.FORWARD, sides, func(t: float) -> float: return 0.0036 + 0.0012 * smoothstep(0.85, 0.95, t))
	b.paint(Color(1, 1, 1, 1), P_SNAP)
	for k in holes:
		var q0 := lerpf(0.12, 0.9, float(k) / (holes - 1))
		for s: float in [-1.0, 1.0]:
			var c := _tongue(side, q0, 0.0245 * s, 0.0065)
			b.group()
			b.blob(c, 4, 6, func(d: Vector3) -> Vector3: return d * Vector3(0.0058, 0.0058, 0.0044))


# ================================================================ the material

static func material(skin: String, two_sided: bool) -> ShaderMaterial:
	var params := {"skin_col": Color(skin)}
	for k in PALETTE:
		if k != "skin":
			var c := Color(PALETTE[k])
			params[k + "_col"] = Vector3(c.r, c.g, c.b)
	return K.material("snow_angel" + ("2" if two_sided else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + SHADER.replace("$KNIT", H.KNIT)
			.replace("$NECK_TOP", "%.4f" % NECK_TOP), params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 coat_col; uniform vec3 coat_shade_col; uniform vec3 lining_col; uniform vec3 lining_shade_col;
uniform vec3 jumper_col; uniform vec3 jumper_shade_col;
uniform vec3 wool_col; uniform vec3 wool_shade_col; uniform vec3 blue_col; uniform vec3 blue_shade_col;
uniform vec3 mitt_col; uniform vec3 mitt_shade_col;
uniform vec3 trouser_col; uniform vec3 trouser_shade_col;
uniform vec3 boot_col; uniform vec3 boot_shade_col; uniform vec3 sole_col; uniform vec3 sole_shade_col; uniform vec3 lace_col;
uniform vec3 snap_col;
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
$KNIT

// cloth: toward its shade where it turns away and underneath, so white keeps its shape
vec3 shade(vec3 c, vec3 dark, vec3 n, vec3 view, mat4 ivm, float k) {
	float facing = clamp(dot(n, view), 0.0, 1.0);
	float up = (ivm * vec4(n, 0.0)).y;
	c = mix(dark, c, 1.0 - k + k * pow(facing, 0.6));
	return mix(c * mix(dark, vec3(1.0), 0.55), c, smoothstep(-0.75, 0.35, up));
}

// The puckers a stitched line pulls into thin cloth: short creases running away from it, no two alike (a height, metres).
// u along the line (m), t the place between two lines (0..1).
// Soft gathers in thin cloth (a height, metres): smooth, long the way `k` is small.
float crumple(vec3 p, vec3 k, float amp) {
	return (n3(p * k) * 0.7 + n3(p * k * 2.1 + 5.0) * 0.3) * amp;
}

float puckers(float u, float t, float seed) {
	float e = min(t, 1.0 - t);
	float near = exp(-e * e / 0.022);
	float line = t < 0.5 ? seed : seed + 1.0;
	float w = u * 210.0 + 2.6 * sin(u * 31.0 + line * 2.7) + 1.3 * sin(u * 83.0 + line * 5.1);
	float a = 0.45 + 0.55 * sin(u * 47.0 + line * 3.3) * sin(u * 19.0 + line);
	return near * a * (0.5 + 0.5 * sin(w)) * 0.0021;
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.85;
	float spec = 0.25;
	vec3 back = vec3(0.0);
	float rim = 0.15;
	vec3 nv = normalize(NORMAL);
	vec3 vw = normalize(VIEW);
	if (part < 0.5 || (part < 1.5 && rp.y > $NECK_TOP)) {
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		back = vec3(0.63, 0.55, 0.5);
		rough = 0.55;
		spec = 0.4;
	} else if (part < 1.5 && rp.y < 1.085) {
		// (her hips under the jumper: her trousers' cotton, deep in the coat's shade)
		c = shade(trouser_shade_col, trouser_shade_col * 0.7, nv, vw, INV_VIEW_MATRIX, 0.5);
		rough = 0.9;
		spec = 0.15;
	} else if (part < 1.5 || part > 12.5) {
		// the jumper: plain knitting, two cables up its front, a ribbed hem
		vec2 s = part < 1.5 ? vec2(rp.x / 0.0125, rp.y / 0.0095) : UV;
		float ribbed = part > 12.5 ? smoothstep(1.096, 1.092, rp.y) : 0.0;
		vec2 sx = s + dFdx(s);
		vec2 sy = s + dFdy(s);
		float far = sa_far(s);
		float h = mix(sa_stitch(s), sa_ribs(vec2(s.x * 0.6, s.y)), ribbed);
		float hx = mix(sa_stitch(sx), sa_ribs(vec2(sx.x * 0.6, sx.y)), ribbed) - h;
		float hy = mix(sa_stitch(sy), sa_ribs(vec2(sy.x * 0.6, sy.y)), ribbed) - h;
		nv = sa_bump(nv, VERTEX, hx * 0.0016 * far, hy * 0.0016 * far);
		h = mix(0.6, h, far);
		c = mix(jumper_shade_col, jumper_col, 0.25 + 0.75 * smoothstep(0.0, 0.8, h));
		// (in the coat's shade at its sides)
		c = mix(c, jumper_shade_col * 0.8, smoothstep(0.045, 0.1, abs(rp.x)) * 0.55);
		c = shade(c, jumper_shade_col, nv, vw, INV_VIEW_MATRIX, 0.35);
		rough = 0.95;
		spec = 0.1;
	} else if (part < 2.5) {
		// the down coat: matt silky nylon over the pillows, blue-grey in the stitched valleys, puckered along them
		float t = fract(UV.y);
		float row = floor(UV.y);
		float full = clamp(UV2.x, 0.0, 1.0);
		vec2 ux = dFdx(UV);
		vec2 uy = dFdy(UV);
		float far = 1.0 - smoothstep(0.004, 0.011, max(abs(ux.x), abs(uy.x)));
		float p0 = puckers(UV.x, t, row);
		float px = puckers(UV.x + ux.x, clamp(t + ux.y, 0.0, 1.0), row) - p0;
		float py = puckers(UV.x + uy.x, clamp(t + uy.y, 0.0, 1.0), row) - p0;
		vec3 ck = vec3(30.0, 8.0, 30.0);
		float c0 = crumple(rp, ck, 0.0042);
		px = px * far * 1.35 + crumple(rp + dFdx(rp), ck, 0.0042) - c0;
		py = py * far * 1.35 + crumple(rp + dFdy(rp), ck, 0.0042) - c0;
		nv = sa_bump(nv, VERTEX, px, py);
		float deep = 1.0 - smoothstep(0.0, 0.8, full);
		c = mix(coat_col, coat_shade_col, deep * 0.62);
		// (the thread itself, a fine line in the valley's foot)
		float e = min(t, 1.0 - t);
		float w = max(fwidth(UV.y), 1e-4);
		c = mix(c, coat_shade_col * 0.72, (1.0 - smoothstep(0.012, 0.012 + w * 1.5, e)) * 0.75);
		c *= 1.0 - 22.0 * p0 * far;
		// (cool sky in its upper faces' shine, a soft blue where it turns under)
		c = shade(c, coat_shade_col, nv, vw, INV_VIEW_MATRIX, 0.42);
		c *= 0.985 + 0.03 * n3(rp * 26.0);
		if (!FRONT_FACING) { c = lining_shade_col; }
		rough = 0.52;
		spec = 0.32;
		back = coat_shade_col * 0.2;
		rim = 0.2;
	} else if (part < 3.5) {
		// the placket and the pocket welts: the same cloth laid flat, a stitched line in from each edge
		float across = UV.x;
		float e = min(abs(across - 0.16), abs(across - 0.86));
		float w = max(fwidth(across), 1e-4);
		float along = UV.y / 0.0075;
		float dash = mix(smoothstep(0.1, 0.25, fract(along)) * smoothstep(0.9, 0.75, fract(along)), 0.6, smoothstep(0.25, 0.6, fwidth(along)));
		c = coat_col * 0.985;
		c = mix(c, coat_shade_col, (1.0 - smoothstep(0.02, 0.02 + w * 1.5, e)) * (0.25 + 0.45 * dash));
		c = mix(c, coat_shade_col, smoothstep(0.9, 1.04, across) * 0.7);
		c = mix(c, lining_col, smoothstep(0.02, -0.06, across));
		if (vcol.a < 0.75) { c = mix(coat_col, coat_shade_col, 0.16 + 0.4 * smoothstep(0.3, 0.0, across) + 0.3 * smoothstep(0.75, 1.0, across)); }
		c = shade(c, coat_shade_col, nv, vw, INV_VIEW_MATRIX, 0.4);
		rough = 0.55;
		spec = 0.3;
	} else if (part < 4.5) {
		c = mix(lining_col, lining_shade_col, 0.35 + 0.35 * smoothstep(1.3, 1.7, rp.y));
		c *= 0.96 + 0.05 * n3(rp * 60.0);
		c = shade(c, lining_shade_col, nv, vw, INV_VIEW_MATRIX, 0.4);
		rough = 0.45;
		spec = 0.3;
	} else if (part < 5.5 || part > 11.5) {
		// knitting: the scarf (plain stitches, blocks of white and ice blue), the cuffs (ribs), the mittens (marled blue)
		vec2 s = UV;
		bool ribs = vcol.g > 0.5;
		vec2 sx = s + dFdx(s);
		vec2 sy = s + dFdy(s);
		float far = sa_far(s);
		float h = ribs ? sa_ribs(s) : sa_stitch(s);
		float hx = (ribs ? sa_ribs(sx) : sa_stitch(sx)) - h;
		float hy = (ribs ? sa_ribs(sy) : sa_stitch(sy)) - h;
		float amp = ribs ? 0.0022 : (part > 11.5 ? 0.0022 : 0.0034);
		nv = sa_bump(nv, VERTEX, hx * amp * far, hy * amp * far);
		h = mix(0.62, h, far);
		vec3 lo = wool_shade_col;
		vec3 hi = wool_col;
		if (part > 11.5) {
			// (two yarns twisted together: ice blue flecked with white)
			lo = mitt_shade_col;
			float fl = h3(vec3(floor(s.x * 2.0), floor(s.y), 3.0));
			hi = mix(mitt_col, wool_col, step(0.68, fl) * 0.55 * far + 0.16 * (1.0 - far));
			float palm = smoothstep(103.0, 105.0, s.y);
			hi = mix(hi, mitt_col, 0.0 * palm);
		} else if (!ribs) {
			float run = s.y / 26.0;
			float fw = max(fwidth(run), 1e-4);
			// (the colours meet in two rows of alternate stitches, as knitting changes yarn)
			float st = mod(floor(s.x), 2.0) * 2.0 - 1.0;
			float tri = abs(fract(run + st * 0.019 * far) - 0.5) * 2.0;
			float bl = smoothstep(0.56 - fw * 2.0, 0.56 + fw * 2.0, tri);
			lo = mix(lo, blue_shade_col, bl);
			hi = mix(hi, blue_col, bl);
		}
		c = mix(lo, hi, smoothstep(-0.05, 0.78, h));
		c *= 0.95 + 0.08 * n3(rp * 800.0);
		c = shade(c, lo, nv, vw, INV_VIEW_MATRIX, 0.45);
		rough = 0.96;
		spec = 0.1;
		back = lo * 0.12;
		rim = 0.3;
	} else if (part < 6.5) {
		// a pom-pom: a thousand cut ends, paler at the tips
		float f = n3(rp * 420.0);
		float f2 = n3(rp * 190.0 + 7.0);
		float far = 1.0 - smoothstep(0.002, 0.006, length(fwidth(rp)));
		float k = mix(0.55, 0.3 + 0.75 * f * (0.55 + 0.6 * f2), far);
		c = mix(blue_shade_col, mix(blue_col, wool_col, 0.35), clamp(k + 0.18, 0.0, 1.0));
		c = shade(c, blue_shade_col, nv, vw, INV_VIEW_MATRIX, 0.4);
		rough = 1.0;
		spec = 0.05;
		rim = 0.45;
	} else if (part < 7.5) {
		// soft brushed cotton trousers: a fine twill, a seam down the outside
		float tw = 0.5 + 0.5 * sin((rp.y * 0.8 + UV.x * 0.42) * 2600.0);
		tw = mix(tw, 0.5, smoothstep(0.3, 1.0, fwidth(rp.y) * 2600.0 / 3.0));
		// (drag lines slanting round the leg, gathering at the knee and over the boots)
		vec3 tp = vec3(rp.x, rp.y + abs(rp.x) * 0.55 + rp.z * 0.5, rp.z);
		vec3 tx = dFdx(tp);
		vec3 ty = dFdy(tp);
		vec3 tk = vec3(7.0, 24.0, 7.0);
		float ta = 0.0035 + 0.006 * exp(-pow(abs((rp.y - 0.6) / 0.09), 2.0)) + 0.007 * smoothstep(0.5, 0.38, rp.y);
		float c0 = crumple(tp, tk, ta);
		nv = sa_bump(nv, VERTEX, crumple(tp + tx, tk, ta) - c0, crumple(tp + ty, tk, ta) - c0);
		c = trouser_col * (0.965 + 0.045 * tw + 0.05 * (n3(rp * 34.0) - 0.5));
		float sd = abs(UV.x - 0.25);
		c = mix(c, trouser_shade_col, (1.0 - smoothstep(0.003, 0.007, sd)) * 0.3);
		// (deep in the coat's shade at the top)
		c = mix(c, trouser_shade_col, smoothstep(0.82, 1.02, rp.y) * 0.5);
		c = shade(c, trouser_shade_col, nv, vw, INV_VIEW_MATRIX, 0.5);
		rough = 0.88;
		spec = 0.18;
		back = trouser_col * 0.08;
	} else if (part < 8.5) {
		// the boots: white waxed leather, padded; blue-grey in the stitched lines; a rubber rand over the toe and heel
		float full = clamp(UV2.x, 0.0, 1.0);
		c = mix(boot_shade_col, boot_col, 0.35 + 0.65 * smoothstep(0.0, 0.7, full));
		if (UV2.y < 0.25) {
			float line = 0.062 + 0.02 * smoothstep(0.13, 0.19, rp.z) - 0.004 * smoothstep(0.0, 0.06, rp.z);
			float fw = max(fwidth(rp.y), 1e-5);
			float rand_ = 1.0 - smoothstep(line - fw, line + fw, rp.y);
			c = mix(c, mix(boot_shade_col, sole_col, 0.35), rand_ * 0.75);
			c = mix(c, boot_shade_col * 0.8, exp(-pow(abs((rp.y - line) / 0.0016), 2.0)) * 0.7);
		}
		c *= 0.985 + 0.03 * n3(rp * 90.0);
		c = shade(c, boot_shade_col, nv, vw, INV_VIEW_MATRIX, 0.42);
		rough = 0.5;
		spec = 0.32;
	} else if (part < 9.5) {
		c = mix(sole_shade_col, sole_col, smoothstep(0.0, 0.02, rp.y) * 0.6 + 0.4);
		c = mix(c, sole_shade_col * 0.8, exp(-pow(abs((rp.y - 0.018) / 0.0018), 2.0)) * 0.7);
		c = shade(c, sole_shade_col, nv, vw, INV_VIEW_MATRIX, 0.4);
		rough = 0.75;
		spec = 0.25;
	} else if (part < 10.5) {
		c = shade(lace_col, blue_shade_col * 0.8, nv, vw, INV_VIEW_MATRIX, 0.5);
		rough = 0.8;
		spec = 0.2;
	} else {
		// snaps and eyelets: brushed steel, the sky painted in
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-vw, nv), 0.0)).xyz;
		c = mix(snap_col * 0.55, snap_col * 1.12, smoothstep(-0.5, 0.8, rv.y));
		rough = 0.4;
		spec = 0.5;
	}
	NORMAL = nv;
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	// (a breath of light of its own in the white cloth, wool and boots: snow-white on the side away from the sun too)
	if ((part > 1.5 && part < 6.5) || (part > 7.5 && part < 8.5)) { EMISSION = ALBEDO * vec3(1.0, 0.96, 0.9) * 0.055; }
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
