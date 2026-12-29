# The Choir Cherub (angel; Dec 8, the pair with the Imp Bandleader). A joyful choir singer in a cherub's style: a grown
# woman, sweet and whimsical, singing from an open red songbook. Her head is choir_cherub_head.gd (fair rosy skin, round
# cheeks, sky-blue happy eyes, her mouth open mid-song, a cloud of golden curls with a small red bow); this file is
# everything else, from the concept pictures' mood (tools/previews/concepts/more/cherub_choir_*, reference only):
#   - a full white choir robe: fitted over her bust, then falling loose from just under it (no waist: a robe, not a
#     gown) to the floor in soft folds, a red trim band round the hem with a fine gold piping; wide bell sleeves hanging
#     from her forearms, red cuffs; a crisp pleated white ruff at her neck and a red satin ribbon tied under it, its two
#     tails down her front;
#   - her songbook: open in both hands in front of her, tilted up to her eyes (red leather boards tooled in gold, a gold
#     note on each, little gold page edges, pages of staves and notes, a ribbon marker hanging out of the bottom). It
#     rides her chest; HoldBook (a SkeletonModifier3D) poses her arms to hold it in every gait, the hands on its lower
#     corners, and lets go for one-off actions (a throw, a cheer: the book stays put a moment, floating, as an angel's
#     would);
#   - legs in white stockings and little red slippers (hidden by the robe until she runs);
#   - wings (wings()): soft round white wings, smaller than the others', in span sections (Arm, Forearm, Hand, as
#     lightkeeper.gd's);
#   - crown (crown()): a plain gold ring halo with three little gold musical notes perched on it, bobbing and swaying to
#     her song, and twinkling sparkles between them.
# Her figure is tall_figure.gd's (F): the robe's top IS the figure's torso (its fitted-cloth surface, painted), the
# sleeves sit on its arms by F's helpers; the skirt is a loose A-line on F.skirt_rule, and a GownModifier
# (gown_modifier.gd) shortens the legs' swing so no knee comes through. Model space at rest (tall_kit.gd: KayKit units,
# +Z her front, +X her left, the T-pose), skinned by K's Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const ThrowLayer = preload("res://scripts/throw_layer.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/choir_cherub_head.gd")
const NAME := "ChoirCherub"
const LABEL := "Choir Cherub"
const ROLE := "angel"
const CROWN := "choir_halo"
const CROWN_LABEL := "Choir halo"

# Her crouch (TallRig.crouch): a sinking curtsey, as the other floor-length gowns'. The thighs come forward only 22
# degrees, so the knees stay inside the robe; the hips drop as far as the bent legs shorten, feet flat.
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -22.0], "upperleg.r": [Vector3.RIGHT, -22.0],
		"lowerleg.l": [Vector3.RIGHT, 50.0], "lowerleg.r": [Vector3.RIGHT, 50.0],
		"foot.l": [Vector3.RIGHT, -28.0], "foot.r": [Vector3.RIGHT, -28.0],
		"spine": [Vector3.RIGHT, 14.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -14.0],
	},
	"drop": 0.095,
}

# Colours as seen (the shaders turn them linear). Her skin is her head's.
const PALETTE := {
	"skin": "#f9dccd",
	"robe": "#f3ede2", "robe_shade": "#bcae9a", "trim": "#c8233a", "trim_dark": "#7e1022",
	"gold": "#e6b84e", "gold_light": "#fff0b0", "leather": "#b81c2e", "leather_dark": "#5e0b18",
	"paper": "#fbf1d8", "ink": "#3a2a2a", "stockings": "#f6f2ec", "slipper": "#c8233a",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_ROBE := 1.0       # the robe's top (the torso, skin above the ruff) and the arms under the sleeves
const P_SLEEVE := 2.0     # the bell sleeves: UV.y along (0 shoulder .. 1 the rim); COLOR.a 0.5 the cuff's rolled lip
const P_SKIRT := 3.0
const P_RUFF := 4.0       # UV.x round, UV.y out (0 at the neck .. 1 the frilled edge); COLOR.a 0.5 the rolled edge
const P_RIBBON := 5.0
const P_COVER := 6.0      # the songbook's red leather
const P_PAGE := 7.0       # its pages: UV over the page (0..1 across from the spine, 0..1 up); COLOR.r which half
const P_GILT := 8.0       # gold
const P_STOCK := 9.0
const P_SLIPPER := 10.0

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)
	_add(sk, slot, role, skin_hex)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "Cherub_Body", _body_mesh(), material(skin, false))
			K.put(sk, "Cherub_Sleeves", _sleeve_mesh(), material(skin, true))
			K.put(sk, "Cherub_Collar", _collar_mesh(), material(skin, true))
			K.put(sk, "Cherub_Book", _book_mesh(), material(skin, true))
			# (her arms hold the book in front of her: after the animation, before the rig's crouch)
			var hold := HoldBook.new()
			hold.name = "HoldBook"
			sk.add_child(hold)
		"lower":
			K.put(sk, "Cherub_Skirt", _skirt_mesh(), material(skin, true))
			K.put(sk, "Cherub_Legs", _legs_mesh(), material(skin, false))
			# (a floor-length robe: the legs keep less than half their swing, so a knee raised by the run never comes
			# through the front of it; nobody sees the feet slide under the hem)
			var gown: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			gown.name = "Gown"
			gown.set("keep", {"upperleg.l": 0.42, "upperleg.r": 0.42, "lowerleg.l": 0.5, "lowerleg.r": 0.5})
			gown.set("crouched", {"upperleg.l": 0.06, "upperleg.r": 0.06, "lowerleg.l": 0.18, "lowerleg.r": 0.18})
			sk.add_child(gown)


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ small tools

static func _lathe(b, c: Vector3, axis: Vector3, x0: Vector3, prof: Array, segs: int, local_uv := false) -> void:
	var ax := axis.normalized()
	var xa := (x0 - ax * x0.dot(ax)).normalized()
	var ya := ax.cross(xa)
	var base: int = b.v.size()
	var m := prof.size()
	var rmax := 0.0
	for e in prof:
		rmax = maxf(rmax, float(e[0]))
	for i in m:
		for j in segs:
			var a := TAU * j / segs
			var r := float(prof[i][0])
			var uv := Vector2(cos(a), sin(a)) * r / maxf(rmax, 1e-5) if local_uv else Vector2(float(j) / segs, float(i) / (m - 1))
			b.add(c + ax * float(prof[i][1]) + (xa * cos(a) + ya * sin(a)) * r, uv)
	for i in m - 1:
		var dr := float(prof[i + 1][0]) - float(prof[i][0])
		var dh := float(prof[i + 1][1]) - float(prof[i][1])
		for j in segs:
			var j2 := (j + 1) % segs
			var a := TAU * (j + 0.5) / segs
			var o := (xa * cos(a) + ya * sin(a)) * dh - ax * dr
			b.tri(base + i * segs + j, base + i * segs + j2, base + (i + 1) * segs + j2, o)
			b.tri(base + i * segs + j, base + (i + 1) * segs + j2, base + (i + 1) * segs + j, o)


static func _torus(b, c: Vector3, nrm: Vector3, R: float, r: float, n := 12, m := 5) -> void:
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


# ================================================================ the songbook and how she holds it

const BOOK_SB := Vector3(0.0, 1.398, 0.268)   # the spine's bottom
const BOOK_TILT := 0.52       # the pages lean back from upright this far (radians): its top away from her, the pages
                              # turned up to her eyes
const BOOK_OPEN := 0.3        # each half folds toward her this far from flat
const BOOK_W := 0.162         # a half's width (the page block, from the spine)
const BOOK_H := 0.228         # the page block's height
const PAGES_T := 0.012        # the page block's thickness at its outer edge
const COVER_T := 0.0048
const COVER_LIP := 0.006      # how far the boards stand past the pages


# [U (up the spine), N (the pages' facing: toward her and up), X]
static func book_frame() -> Array:
	var U := Vector3(0.0, cos(BOOK_TILT), sin(BOOK_TILT))
	var N := Vector3(0.0, sin(BOOK_TILT), -cos(BOOK_TILT))
	return [U, N, Vector3.RIGHT]


# A half's direction out from the spine (side 1 her left) and its pages' facing.
static func book_half(side: float) -> Array:
	var f := book_frame()
	var U: Vector3 = f[0]
	var N: Vector3 = f[1]
	var hs := Vector3(side * cos(BOOK_OPEN), 0.0, 0.0) + N * sin(BOOK_OPEN)
	var nh := U.cross(hs).normalized()
	if nh.dot(N) < 0.0:
		nh = -nh
	return [hs.normalized(), nh]


# Her arms posed round the book (as a SkeletonModifier3D after the animation): each arm's upper arm, forearm and wrist
# turned so the hand lies on the book's back board near its lower outer corner, the fingers up and in along it, the
# palm to the board; the elbow out and back a little (two-bone IK, from the skeleton's own rests, so the narrower
# women's shoulders are taken into account). The pose is set as each bone's turn from its parent, so the arms follow
# her chest wherever the animation and the crouch take it, and the book (on the chest) stays in her hands. One-off
# actions (anything that isn't standing, walking, running, sneaking or jumping) let go for their length, easing out
# and back in.
class HoldBook extends SkeletonModifier3D:
	const CHAIN := ["upperarm", "lowerarm", "wrist", "hand"]
	const HOLDS := ["Idle", "Unarmed_Idle", "Walking", "Running", "Sprint", "Sneak", "Jump"]
	const EASE := 7.0

	var _local := {}           # bone index -> its held rotation (local)
	var _w := 1.0
	var _ap: AnimationPlayer = null
	var _looked := false

	# Where the wrist joint goes, the fingers' way and the palm's facing (model space, the chest at rest), side 1 left.
	static func grip(side: float) -> Array:
		var f := (load("res://scripts/tall/choir_cherub.gd") as Script)
		var fr: Array = f.book_frame()
		var hh: Array = f.book_half(side)
		var U: Vector3 = fr[0]
		var hs: Vector3 = hh[0]
		var nh: Vector3 = hh[1]
		var sb: Vector3 = f.BOOK_SB
		var bw: float = f.BOOK_W
		var ct: float = f.COVER_T
		var g: Vector3 = sb + hs * (bw - 0.03) + U * 0.05
		var fingers := (U * 0.82 - hs * 0.5).normalized()
		fingers = (fingers - nh * fingers.dot(nh)).normalized()
		var palm := nh
		var c: Vector3 = g - nh * (ct + 0.016)
		return [c - fingers * 0.056, fingers, palm]

	# Each bone's turn (model space, the chest at rest) for the hold, from rests {bone name: global rest Transform3D}.
	static func deltas(rests: Dictionary, side: float) -> Dictionary:
		var sfx := ".l" if side > 0.0 else ".r"
		var S: Vector3 = (rests["upperarm" + sfx] as Transform3D).origin
		var E0: Vector3 = (rests["lowerarm" + sfx] as Transform3D).origin
		var W0: Vector3 = (rests["wrist" + sfx] as Transform3D).origin
		var H0: Vector3 = (rests["hand" + sfx] as Transform3D).origin
		var g := grip(side)
		var W: Vector3 = g[0]
		var fingers: Vector3 = g[1]
		var palm: Vector3 = g[2]
		var a := S.distance_to(E0)
		var bl := E0.distance_to(W0)
		var sw := W - S
		var d := clampf(sw.length(), absf(a - bl) + 0.001, a + bl - 0.001)
		var u := sw.normalized()
		var pole := Vector3(side * 0.95, -0.35, -0.5).normalized()
		var v := (pole - u * pole.dot(u)).normalized()
		var ca := (a * a + d * d - bl * bl) / (2.0 * a * d)
		var E := S + u * a * ca + v * a * sqrt(maxf(1.0 - ca * ca, 0.0))
		var du := (E - S).normalized()
		var dl := (W - E).normalized()
		var qu := Quaternion((E0 - S).normalized(), du)
		var ql := Quaternion((qu * (W0 - E0).normalized()).normalized(), dl) * qu
		# (the forearm takes most of the palm's turn, so the wrist doesn't wring)
		var pd := Vector3.DOWN
		var p0 := ql * pd
		p0 = (p0 - dl * p0.dot(dl)).normalized()
		var pt := (palm - dl * palm.dot(dl)).normalized()
		var tw := atan2(dl.dot(p0.cross(pt)), p0.dot(pt))
		ql = Quaternion(dl, tw * 0.65) * ql
		var qw := Quaternion((ql * (H0 - W0).normalized()).normalized(), fingers) * ql
		var p1 := qw * pd
		p1 = (p1 - fingers * p1.dot(fingers)).normalized()
		var pt2 := (palm - fingers * palm.dot(fingers)).normalized()
		qw = Quaternion(fingers, atan2(fingers.dot(p1.cross(pt2)), p1.dot(pt2))) * qw
		return {"upperarm" + sfx: qu, "lowerarm" + sfx: ql, "wrist" + sfx: qw, "hand" + sfx: qw}

	func _setup(sk: Skeleton3D) -> void:
		var rests := {}
		for n in ["chest", "upperarm.l", "lowerarm.l", "wrist.l", "hand.l", "upperarm.r", "lowerarm.r", "wrist.r", "hand.r"]:
			var i := sk.find_bone(n)
			if i < 0:
				return
			rests[n] = sk.get_bone_global_rest(i)
		for side: float in [1.0, -1.0]:
			var q := deltas(rests, side)
			var sfx := ".l" if side > 0.0 else ".r"
			var parent_b := (rests["chest"] as Transform3D).basis
			for c in CHAIN:
				var n: String = c + sfx
				var gb := Basis(q[n] as Quaternion) * (rests[n] as Transform3D).basis
				_local[sk.find_bone(n)] = (parent_b.inverse() * gb).get_rotation_quaternion()
				parent_b = gb

	func _holding() -> bool:
		if not _looked:
			_looked = true
			var n: Node = get_skeleton()
			while n != null and _ap == null:
				for c in n.get_children():
					if c is AnimationPlayer:
						_ap = c
				n = n.get_parent()
		if _ap == null or _ap.current_animation == "":
			return true
		var a: String = ThrowLayer.now(_ap)[0]
		for h: String in HOLDS:
			if a.begins_with(h):
				return true
		return false

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if _local.is_empty():
			_setup(sk)
		_w = move_toward(_w, 1.0 if _holding() else 0.0, clampf(delta, 0.0, 0.1) * EASE)
		if _w <= 0.001:
			return
		for bi: int in _local:
			sk.set_bone_pose_rotation(bi, sk.get_bone_pose_rotation(bi).slerp(_local[bi], _w))


# The hold's turn of a part of the arm at rest x (out from her middle), as K's rests see it: for the sleeves, so they
# hang down in the pose she actually holds.
static func _arm_turn(side: float, x: float) -> Quaternion:
	var key := "turns_%d" % int(side)
	if not _cache.has(key):
		var rests := {}
		for n in ["chest", "upperarm.l", "lowerarm.l", "wrist.l", "hand.l", "upperarm.r", "lowerarm.r", "wrist.r", "hand.r"]:
			rests[n] = K.rest(n)
		_cache[key] = HoldBook.deltas(rests, side)
	var q: Dictionary = _cache[key]
	var sfx := ".l" if side > 0.0 else ".r"
	var t := smoothstep(F.ELBOW_X - 0.05, F.ELBOW_X + 0.05, x)
	return (q["upperarm" + sfx] as Quaternion).slerp(q["lowerarm" + sfx], t)


# The angle round the arm (phi: 0 its top, PI/2 her front) that faces down in the hold, at x.
static func _phi_down(side: float, x: float) -> float:
	var d := _arm_turn(side, x).inverse() * Vector3.DOWN
	return atan2(d.z, d.y)


# ---- the book's meshes (on the chest: it is in her hands while she holds it, and floats a moment while she doesn't)

static func _book_mesh() -> ArrayMesh:
	if _cache.has("book"):
		return _cache["book"]
	var b := K.Bag.new()
	b.use(["chest"])
	var fr := book_frame()
	var U: Vector3 = fr[0]
	var N: Vector3 = fr[1]
	var SB := BOOK_SB
	for side: float in [-1.0, 1.0]:
		var hh := book_half(side)
		var hs: Vector3 = hh[0]
		var nh: Vector3 = hh[1]
		# the page block: its top surface dips into the gutter and billows a little
		var thick := func(u: float) -> float:
			return PAGES_T * (0.25 + 0.75 * smoothstep(0.0, 0.22, u)) + 0.0025 * sin(PI * u)
		var nu := 14
		var nv := 8
		var rows := []
		var uvs := []
		for i in nv + 1:
			var v := float(i) / nv
			var row := []
			var uvr := []
			for j in nu + 1:
				var u := float(j) / nu
				row.append(SB + hs * (0.004 + u * (BOOK_W - 0.004)) + U * (COVER_LIP + v * BOOK_H) + nh * float(thick.call(u)))
				uvr.append(Vector2(u, v))
			rows.append(row)
			uvs.append(uvr)
		b.group()
		b.paint(Color(0.5 + 0.5 * side, 0, 0, 1), P_PAGE)
		b.grid(rows, func(_p: Vector3) -> Vector3: return nh, false, uvs)
		# its three outer faces (gilt): the fore-edge, the top and the bottom
		b.paint(Color(1, 1, 1, 1), P_GILT)
		var edge := []
		for k in 3:
			var row := []
			var dd := float(k) / 2.0
			for i in nv + 1:
				var v := float(i) / nv
				row.append(SB + hs * BOOK_W + U * (COVER_LIP + v * BOOK_H) + nh * float(thick.call(1.0)) * dd)
			edge.append(row)
		b.group()
		b.grid(edge, func(_p: Vector3) -> Vector3: return hs, false)
		for top in [0.0, 1.0]:
			var strip := []
			for k in 3:
				var row := []
				var dd := float(k) / 2.0
				for j in nu + 1:
					var u := float(j) / nu
					row.append(SB + hs * (0.004 + u * (BOOK_W - 0.004)) + U * (COVER_LIP + top * BOOK_H) + nh * float(thick.call(u)) * dd)
				strip.append(row)
			b.group()
			b.grid(strip, func(_p: Vector3) -> Vector3: return U * (1.0 if top > 0.5 else -1.0), false)
		# the board: a thin slab under the pages, standing a little past them
		b.paint(Color(0.5 + 0.5 * side, 0, 0, 1), P_COVER)
		var box := []
		for i in 2:
			var y := -0.0005 if i == 0 else BOOK_H + 2.0 * COVER_LIP
			var ring := []
			for e in [[0.0, 0.0], [BOOK_W + COVER_LIP, 0.0], [BOOK_W + COVER_LIP, -COVER_T], [0.0, -COVER_T]]:
				ring.append(SB + hs * float(e[0]) + U * y + nh * float(e[1]))
			box.append(ring)
		b.group()
		b.tube(box, true)
	# the spine: a rounded red back where the boards meet, two gilt bands across it
	b.paint(Color(0.5, 0, 0, 1), P_COVER)
	var sp := []
	for i in 2:
		var y := -0.0005 if i == 0 else BOOK_H + 2.0 * COVER_LIP
		var ring := []
		for j in 10:
			var a := PI * float(j) / 9.0
			ring.append(SB + U * y - N * (COVER_T * 0.5) + Vector3.RIGHT * cos(a) * 0.011 - N * sin(a) * 0.0075)
		sp.append(ring)
	b.group()
	b.tube(sp, true)
	b.paint(Color(1, 1, 1, 1), P_GILT)
	for yy: float in [0.035, BOOK_H + 2.0 * COVER_LIP - 0.035]:
		var band := []
		for k in 2:
			var ring := []
			for j in 10:
				var a := PI * float(j) / 9.0
				ring.append(SB + U * (yy + (k - 0.5) * 0.006) - N * (COVER_T * 0.5) + Vector3.RIGHT * cos(a) * 0.0118 - N * sin(a) * 0.0083)
			band.append(ring)
		b.group()
		b.tube(band, false)
	# the ribbon marker: from the gutter at the top down over the page and out under the bottom, a little gold tail
	b.paint(Color(1, 1, 1, 0.5), P_RIBBON)
	var path := []
	for i in 13:
		var t := float(i) / 12.0
		var y := lerpf(BOOK_H + COVER_LIP, -0.045, t)
		var over := PAGES_T * 0.35 + 0.002 if y > 0.0 else PAGES_T * 0.2 - 0.004 * (-y / 0.045)
		path.append(SB + Vector3.RIGHT * (0.012 + 0.006 * sin(t * 5.0)) + U * y + N * over + (-N) * 0.0 + Vector3(0, 0, 0))
	b.group()
	b.sweep(path, N, 4, func(i: int, j: int) -> Vector2:
		var an := TAU * (j + 0.5) / 4.0
		return Vector2(cos(an) * 0.0045, sin(an) * 0.0008), true)
	_cache["book"] = b.commit()
	return _cache["book"]


# ================================================================ the body: the robe's top, arms, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1), P_ROBE)
	# (one piece, from inside the skirt up; the arms with the figure's own number of sides, so their roots meet the
	# torso cleanly: with 20 a ledge showed at the front of each shoulder)
	F.torso(b, 56, 1.0, 0.0, 1.22)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_ROBE)
		F.arm(b, side, P_ROBE)
		b.group()
		b.paint(Color(1, 1, 1), P_SKIN)
		F.hand(b, side)
	_cache["body"] = F.true_normals(b, b.commit(), true)
	return _cache["body"]


# ================================================================ the bell sleeves

const SL_X0 := 0.42           # the sleeve starts here (the shoulder seam, on the arm close to the robe)...
const SL_X1 := 0.985          # ...and opens here, at the wrist
const SL_DROP := 0.085        # how much longer it hangs on its under side (past the wrist)


# How far the sleeve stands off the arm at x, phi: close at the shoulder, loose down the upper arm, opening below the
# elbow into a wide bell that hangs deeper on the side that faces down in her hold, in soft folds.
static func _sl_under(side: float, x: float, phi: float) -> float:
	return 0.5 + 0.5 * cos(phi - _phi_down(side, x))


static func _sl_off(side: float, x: float, phi: float) -> float:
	var under := _sl_under(side, x, phi)
	var loose := -0.004 + 0.024 * smoothstep(SL_X0, 0.66, x)
	var bell := 0.08 * pow(smoothstep(0.58, SL_X1, x), 1.2) * (0.55 + 0.8 * under)
	var fold := 0.007 * sin(phi * 7.0 + 0.6 + side) * smoothstep(0.62, 0.95, x)
	return loose + bell + fold


static func _sl_pt(side: float, x: float, phi: float, extra := 0.0) -> Vector3:
	var p := F.arm_point(side, minf(x, SL_X1), phi, _sl_off(side, minf(x, SL_X1), phi) + extra)
	if x > SL_X1:
		p.x += (x - SL_X1) * side
	return p


# The sleeves follow the arm, but never the wrist or the hand (the bell hangs from the forearm).
static func _sleeve_rule() -> Callable:
	return func(p: Vector3) -> Dictionary:
		var q := p
		if absf(q.x) > 0.9:
			q.x = signf(q.x) * 0.9
		return F.body_weights(q)


static func _sleeve_mesh() -> ArrayMesh:
	if _cache.has("sleeves"):
		return _cache["sleeves"]
	var b := K.Bag.new()
	b.use(_sleeve_rule())
	var n := 26
	var nr := 20
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SLEEVE)
		var rings := []
		var uv2s := []
		for i in nr + 1:
			var t := float(i) / nr
			var ring := []
			for j in n:
				var phi := TAU * j / n
				# (the rim: longer on the side that hangs down)
				var xe := SL_X1 + 0.012 + SL_DROP * pow(_sl_under(side, SL_X1, phi), 1.5)
				var x := lerpf(SL_X0, xe, pow(t, 0.9))
				ring.append(_sl_pt(side, x, phi))
			rings.append(ring)
			uv2s.append(Vector2(t, 0.0))
		b.tube(rings, false, uv2s)
		# the cuff: a rolled lip round the opening (red)
		b.group()
		b.paint(Color(1, 1, 1, 0.5), P_SLEEVE)
		var lip := []
		for e in [[-0.03, 0.0], [-0.028, 0.0045], [-0.003, 0.005], [0.002, 0.0025], [0.001, -0.0006]]:
			var ring := []
			for j in n:
				var phi := TAU * j / n
				var xe := SL_X1 + 0.012 + SL_DROP * pow(_sl_under(side, SL_X1, phi), 1.5)
				ring.append(_sl_pt(side, xe + float(e[0]), phi, float(e[1])))
			lip.append(ring)
		b.tube(lip, false)
	_cache["sleeves"] = b.commit()
	return _cache["sleeves"]


# ================================================================ the ruff and the ribbon

const RUFF_Y := 1.906         # the ruff's inner edge, snug round her neck...
const RUFF_OUT := 0.058       # ...how far out it stands (a wide, fairly flat collar)...
const RUFF_DROP := 0.013      # ...and how far its edge falls
const RUFF_N := 22            # its folds
const RUFF_T := 0.0032        # the starched linen's half thickness


# A point of the ruff (a: round from her front toward her left; r 0 at the neck .. 1 at the edge; side +1 its top,
# -1 its underside). Figure-of-eight folds: the linen rises and falls round the collar, more toward the edge, and the
# edge is drawn in where it crosses, so from above each fold is a rounded loop.
static func _ruff_pt(a: float, r: float, side := 0.0) -> Vector3:
	var back := 0.5 - 0.5 * cos(a)
	var y0 := RUFF_Y - 0.005 * back
	var rin := F.neck_skin_r(y0) + 0.003
	var fold := sin(a * RUFF_N)
	var out := RUFF_OUT * (1.0 - 0.18 * back)
	var rr := rin + r * out - 0.009 * r * r * pow(1.0 - absf(fold), 2.0)
	var y := y0 - r * RUFF_DROP + fold * (0.0015 + 0.0055 * pow(r, 1.15)) + side * RUFF_T * (1.0 - 0.35 * r)
	var zc := F.neck_zc(y0)
	return Vector3(sin(a) * rr, y, zc + cos(a) * rr * 1.04)


const KNOT := Vector3(0.0, 1.862, 0.0)


static func _collar_mesh() -> ArrayMesh:
	if _cache.has("collar"):
		return _cache["collar"]
	var b := K.Bag.new()
	b.use(["chest"])
	# the ruff: its top, round its edge, and its underside, one closed surface of figure-of-eight folds
	var segs := RUFF_N * 10
	var sec := []
	for i in 4:
		sec.append([float(i) / 3.0, 1.0])
	for k in range(1, 3):
		var t := PI * float(k) / 3.0
		sec.append([1.0 + 0.002 / RUFF_OUT * sin(t), cos(t)])
	for i in 3:
		sec.append([1.0 - float(i) / 2.0, -1.0])
	var rows := []
	var uvs := []
	for e in sec:
		var row := []
		var uvr := []
		for j in segs:
			var a := TAU * j / segs
			row.append(_ruff_pt(a, float(e[0]), float(e[1])))
			uvr.append(Vector2(float(j) / segs, minf(float(e[0]), 1.0) * (1.0 if float(e[1]) > -0.5 else -1.0)))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_RUFF)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var zc := F.neck_zc(RUFF_Y)
		var a := atan2(p.x, p.z - zc)
		var rh := Vector2(p.x, (p.z - zc) / 1.04).length()
		var rin := F.neck_skin_r(RUFF_Y) + 0.003
		var mid := _ruff_pt(a, clampf((rh - rin) / RUFF_OUT, 0.0, 0.97), 0.0)
		return p - mid, true, uvs)
	# the ribbon: a red satin bow under the ruff's front, its tails down her front
	var front := F.torso_th(KNOT.y, 0.0, 0.0, 1.0)
	var kc := Vector3(0.0, KNOT.y, front.z + 0.008)
	b.paint(Color(1, 1, 1, 1), P_RIBBON)
	b.group()
	b.blob(kc, 6, 10, func(q: Vector3) -> Vector3: return Vector3(q.x * 0.0085, q.y * 0.0075, q.z * 0.0062))
	for sgn: float in [-1.0, 1.0]:
		var loop := []
		for i in 25:
			var t := TAU * float(i) / 24.0
			var r := 0.026 * (0.5 - 0.5 * cos(t))
			loop.append(kc + Vector3(sgn * (r + 0.003), 0.0105 * sin(t) * (1.0 - 0.3 * (0.5 - 0.5 * cos(t))) - 0.002 * r / 0.026, 0.004 * (0.5 - 0.5 * cos(t))))
		b.group()
		b.sweep(loop, Vector3.FORWARD, 6, func(i: int, j: int) -> Vector2:
			var an := TAU * j / 6.0
			var t := float(i) / 24.0
			return Vector2(cos(an) * 0.0012, sin(an) * 0.009 * (0.7 + 0.3 * sin(PI * t))), false)
		# a tail: falling over her chest (kept just outside it), a little wave, cut in a V at its end
		var pts := []
		for i in 15:
			var t := float(i) / 14.0
			var y := lerpf(KNOT.y - 0.004, 1.6 + 0.02 * (sgn + 1.0) * 0.5, t)
			var x := sgn * (0.006 + 0.03 * t) + 0.004 * sin(t * 6.0 + sgn)
			var th := atan2(x, 0.2)
			var on := F.torso_th(y, th, 0.009, 1.0)
			var z := maxf(on.z, kc.z - 0.004 if i == 0 else -1.0)
			pts.append(Vector3(x, y, z))
		b.group()
		b.sweep(pts, Vector3.FORWARD, 6, func(i: int, j: int) -> Vector2:
			var an := TAU * j / 6.0
			return Vector2(cos(an) * 0.011, sin(an) * 0.0013), true)
	_cache["collar"] = b.commit()
	return _cache["collar"]


# ================================================================ the robe's skirt and her legs

# It falls loose from just under her bust: from SKIRT_TOP (tucked under the bust's round, a little inside the torso,
# so the bodice covers its edge) in a straight A-line to the bell at BELL_TOP, clear of her waist, hips and seat, the
# elbows beside it; then the bell to the floor ([y, half width, half depth]), a little train behind.
const SKIRT_TOP := 1.6
const BELL_TOP := 1.0
const BELL := [[0.0, 0.44, 0.37], [0.1, 0.43, 0.36], [0.3, 0.405, 0.335], [0.6, 0.37, 0.305], [0.85, 0.335, 0.275],
		[1.0, 0.315, 0.258]]
const HEM_H := 0.08           # the red band round the hem


static func _bell_pt(y: float, th: float) -> Vector3:
	var hw := K.curve(BELL.map(func(r): return [r[0], r[1]]), y)
	var hd := K.curve(BELL.map(func(r): return [r[0], r[2]]), y)
	var p := Vector3(sin(th) * hw, y, cos(th) * hd - 0.02 - 0.02 * pow(1.0 - y / BELL_TOP, 2.0))
	if cos(th) < 0.0:
		p.z *= 1.0 + 0.16 * smoothstep(0.6, 0.0, y) * smoothstep(0.0, -0.8, cos(th))   # the train
	return p


static func _skirt_pt(y: float, th: float) -> Vector3:
	var fold_k := smoothstep(1.5, 0.15, y)
	var fold := 0.034 * sin(th * 9.0 + 0.4 * sin(th * 3.0)) * fold_k + 0.012 * sin(th * 19.0 + 1.0) * fold_k * fold_k
	var p: Vector3
	if y <= BELL_TOP:
		p = _bell_pt(y, th)
	else:
		var top := F.torso_th(SKIRT_TOP, th, -0.002, 1.0)
		var bot := _bell_pt(BELL_TOP, th)
		var t := (SKIRT_TOP - y) / (SKIRT_TOP - BELL_TOP)
		# (it leaves the bust's underside gently, then runs straight)
		var s := clampf(1.0 - pow(1.0 - t, 1.25), 0.0, 1.0)
		p = top.lerp(bot, s)
		p.y = y
		# (never inside her: the waist, hips and seat under it)
		var inner := F.torso_th(maxf(y, F.CROTCH_Y + 0.05), th, 0.012 + 0.02 * smoothstep(1.35, 1.1, y), 1.0)
		var zc := K.curve(F._col(F.TORSO, 3), clampf(y, F.CROTCH_Y, F.TOP_Y))
		var pr := Vector2(p.x, p.z - zc)
		var ir := Vector2(inner.x, inner.z - zc)
		if pr.length() < ir.length():
			pr = pr.normalized() * ir.length()
			p = Vector3(pr.x, y, pr.y + zc)
	var r := Vector2(p.x, p.z + 0.02)
	var rl := r.length()
	return Vector3(r.x / rl * (rl + fold * rl * 0.9), p.y, r.y / rl * (rl + fold * rl * 0.9) - 0.02)


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
	b.paint(Color(1, 1, 1), P_SKIRT)
	var rings := []
	var m := 72
	var rows := 40
	for i in rows + 1:
		var y := lerpf(SKIRT_TOP, 0.0, pow(float(i) / rows, 0.85))
		var ring := []
		for j in m:
			var th := TAU * j / m   # 0 = front
			var p := _skirt_pt(y, th)
			if i == rows:
				p.y = 0.012 + 0.006 * sin(th * 9.0 + 0.4 * sin(th * 3.0))
			ring.append(p)
		rings.append(ring)
	# (a turned-in edge at the hem, so the robe has a thickness seen from below)
	var inner := []
	for p: Vector3 in rings[-1]:
		var d := Vector2(p.x, p.z + 0.02).normalized() * 0.008
		inner.append(Vector3(p.x - d.x, p.y + 0.02, p.z - d.y))
	rings.append(inner)
	b.tube(rings, false)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


# Legs in white stockings, little red slippers (the figure's legs and feet): hidden by the robe until she runs.
static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_STOCK)
		F.leg(b, side)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SLIPPER)
		F.foot(b, side, 0.003)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# ================================================================ her halo: a gold ring, little notes dancing on it

const HALO_R := 0.13          # the ring's radius (head-bone units, for a head of the usual width)
const HALO_UP := 0.05         # how far above the top of her curls
const HALO_TILT := 0.2        # its front lower than its back (radians)
# the notes on it: [angle round from her front toward her left, kind (0 a quaver, 1 two beamed), lean]
const NOTES := [[-0.62, 0, 0.18], [0.7, 1, -0.12], [2.5, 0, -0.2], [-2.35, 1, 0.15]]
const SPARKS := [0.0, 1.5, -1.45, 3.14]


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "ChoirHalo"
	var top := -INF
	for p in hull:
		top = maxf(top, p.y)
	var rx := 0.0
	var zs := 0.0
	var zn := 0
	for p in hull:
		if absf(p.y - (top - 0.06)) < 0.012:
			rx = maxf(rx, absf(p.x))
			zs += p.z
			zn += 1
	if hull.is_empty() or rx == 0.0:
		top = 0.38
		rx = 0.15
	var zc := zs / zn if zn > 0 else 0.0
	var k := clampf(rx / 0.15, 0.7, 1.6)
	var holder := Node3D.new()
	holder.name = "Ring"
	holder.position = Vector3(0.0, top + HALO_UP * k, zc - 0.005)
	holder.rotation.x = HALO_TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var pal := {}
	for key in PALETTE:
		pal[key + "_col"] = Color(PALETTE[key])
	var mi := MeshInstance3D.new()
	mi.name = "Gold"
	mi.mesh = _halo_mesh()
	mi.material_override = K.material("cherub_halo", HALO_SHADER.replace("$NOTE_C", _note_centres()), pal)
	holder.add_child(mi)
	var sp := MeshInstance3D.new()
	sp.name = "Sparkles"
	sp.mesh = _spark_mesh()
	sp.material_override = K.material("cherub_spark", SPARK_SHADER, {"glow_col": Color("#fff2b8")})
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(sp)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.92, 0.72)
	l.light_energy = 0.18
	l.omni_range = 0.6 * k
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = holder.position + Vector3(0, -0.03, 0.04)
	n.add_child(l)
	return n


static func _note_c(i: int) -> Vector3:
	var a: float = NOTES[i][0]
	return Vector3(sin(a) * HALO_R, 0.0, cos(a) * HALO_R)


static func _note_centres() -> String:
	var parts := []
	for i in NOTES.size():
		var c := _note_c(i)
		parts.append("vec3(%.5f, %.5f, %.5f)" % [c.x, c.y, c.z])
	return "const vec3 NOTE_C[%d] = vec3[%d](%s);" % [NOTES.size(), NOTES.size(), ", ".join(parts)]


# The ring (UV2.x 0) and the notes (UV2.x = index + 1, UV2.y its phase), about the ring's middle, its plane XZ.
static func _halo_mesh() -> ArrayMesh:
	if _cache.has("halo"):
		return _cache["halo"]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(Color(1, 1, 1, 1), 0.0)
	# the ring: a round gold band, a fine twist of beading along it in the shader
	var rows := []
	var n := 72
	var m := 10
	for i in n + 1:
		var a := TAU * float(i % n) / n
		var c := Vector3(sin(a), 0.0, cos(a)) * HALO_R
		var d := c.normalized()
		var row := []
		for j in m:
			var bb := TAU * float(j) / m
			row.append(c + d * cos(bb) * 0.0075 + Vector3.UP * sin(bb) * 0.0085)
		rows.append(row)
	b.group()
	var uv2s := []
	for i in rows.size():
		var r2 := []
		for j in m:
			r2.append(Vector2(0.0, 0.0))
		uv2s.append(r2)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var f := Vector3(p.x, 0.0, p.z)
		return p - f.normalized() * HALO_R, true, [], uv2s)
	# the notes: gold, perched on the ring, each facing out a little toward her front
	for i in NOTES.size():
		var c := _note_c(i)
		var kind: int = NOTES[i][1]
		var lean: float = NOTES[i][2]
		var fwd := (Vector3(c.x, 0.0, c.z).normalized() * 0.45 + Vector3.BACK * 0.0 + Vector3(0, 0, 1) * 0.75).normalized()
		var rt := Vector3.UP.cross(fwd).normalized()
		var up := Vector3(0, 1, 0).rotated(fwd, lean)
		rt = up.cross(fwd).normalized() * -1.0
		var base := c + Vector3.UP * 0.008
		var ph := float(i) * 1.7 + 0.4
		var heads := [Vector3.ZERO] if kind == 0 else [-rt * 0.013, rt * 0.013 + up * 0.004]
		var first: int = b.v.size()
		for hk in heads.size():
			var hc: Vector3 = base + (heads[hk] as Vector3) + up * 0.007
			b.group()
			_note_part(b, i, ph)
			# the head: an oval tilted up to the right
			var ha := rt.rotated(fwd, 0.45)
			var hb := up.rotated(fwd, 0.45)
			b.blob(hc, 6, 10, func(q: Vector3) -> Vector3: return ha * q.x * 0.0105 + hb * q.y * 0.0072 + fwd * q.z * 0.0045)
			# the stem: up from the head's right side
			var s0 := hc + rt * 0.0092 + up * 0.002
			var s1 := s0 + up * 0.044
			b.group()
			_note_part(b, i, ph)
			b.round_tube([s0, s1], fwd, 6, func(_t: float) -> float: return 0.0018, true)
			if kind == 0:
				# the flag: a soft curl from the stem's top down and out
				var fl := []
				for t in 7:
					var tt := float(t) / 6.0
					fl.append(s1 + rt * (0.016 * sin(tt * 1.9)) - up * (0.026 * tt) + rt * 0.002)
				b.group()
				_note_part(b, i, ph)
				b.sweep(fl, fwd, 4, func(ii: int, jj: int) -> Vector2:
					var an := TAU * (jj + 0.5) / 4.0
					var w := 0.0042 * (1.0 - 0.7 * float(ii) / 6.0)
					return Vector2(cos(an) * 0.0012, sin(an) * w), true)
		if kind == 1:
			# the beam across the two stems' tops
			var a0: Vector3 = base + (heads[0] as Vector3) + up * 0.009 + rt * 0.0092 + up * 0.046
			var a1: Vector3 = base + (heads[1] as Vector3) + up * 0.009 + rt * 0.0092 + up * 0.046
			b.group()
			_note_part(b, i, ph)
			b.sweep([a0 - (a1 - a0) * 0.06, a1 + (a1 - a0) * 0.06], fwd, 4, func(_ii: int, jj: int) -> Vector2:
				var an := TAU * (jj + 0.5) / 4.0
				return Vector2(cos(an) * 0.0015 * 1.41, sin(an) * 0.0042 * 1.41), true)
		# (each note's vertices carry its number and its beat in UV2, for the shader's dance)
		for vi in range(first, b.v.size()):
			b.uv2[vi] = Vector2(i + 1, ph)
	_cache["halo"] = b.commit_rigid()
	return _cache["halo"]


static func _note_part(b, _i: int, _ph: float) -> void:
	b.paint(Color(1, 1, 1, 1), 1.0)


# Little four-point sparkles round the ring (additive): UV the star's own -1..1, UV2 = (its phase, 0).
static func _spark_mesh() -> ArrayMesh:
	if _cache.has("spark"):
		return _cache["spark"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := 0
	for i in SPARKS.size():
		var a: float = SPARKS[i]
		var c := Vector3(sin(a) * HALO_R * 1.1, 0.022 + 0.012 * float(i % 2), cos(a) * HALO_R * 1.1)
		var s := 0.018 if i % 2 == 0 else 0.013
		var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
		for cv: Vector2 in corners:
			st.set_uv(cv)
			st.set_uv2(Vector2(float(i) * 2.1 + 0.3, s))
			st.set_normal(Vector3.BACK)
			st.add_vertex(c + Vector3(cv.x * s, cv.y * s, 0.0))
		st.add_index(k)
		st.add_index(k + 2)
		st.add_index(k + 1)
		st.add_index(k)
		st.add_index(k + 3)
		st.add_index(k + 2)
		k += 4
	_cache["spark"] = st.commit()
	return _cache["spark"]


const HALO_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 gold_col; uniform vec3 gold_light_col;
$NOTE_C
varying float which;

void vertex() {
	which = UV2.x;
	// (it floats: the gentlest bob; each note bobs and sways to her song on its own beat)
	VERTEX.y += 0.003 * sin(TIME * 1.1);
	if (UV2.x > 0.5) {
		int i = int(UV2.x - 0.5);
		vec3 c = NOTE_C[i];
		float ph = UV2.y;
		float beat = TIME * 3.4 + ph;
		vec3 q = VERTEX - c;
		float sw = 0.22 * sin(beat * 0.5);
		float cs = cos(sw);
		float sn = sin(sw);
		q = vec3(q.x * cs - q.y * sn, q.x * sn + q.y * cs, q.z);
		VERTEX = c + q + vec3(0.0, 0.007 * max(sin(beat), 0.0), 0.0);
	}
}

void fragment() {
	float ndv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	vec3 c = mix(gold_col * 0.92, gold_light_col, pow(1.0 - ndv, 2.2) * 0.6);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	METALLIC = 0.9;
	ROUGHNESS = 0.24;
	SPECULAR = 0.6;
	EMISSION = pow(gold_col, vec3(2.2)) * (which > 0.5 ? 0.22 : 0.12);
}
"""


const SPARK_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 glow_col;
varying float ph;

void vertex() {
	ph = UV2.x;
	// (each faces the camera: billboarded about its own middle, twinkling in size)
	vec3 mid = VERTEX - vec3(UV * UV2.y, 0.0);
	mid.y += 0.003 * sin(TIME * 1.1);
	float tw = 0.6 + 0.4 * sin(TIME * 2.6 + ph * 2.0);
	float sc = length(MODEL_MATRIX[0].xyz);
	vec4 cv = MODELVIEW_MATRIX * vec4(mid, 1.0);
	cv.xy += UV * UV2.y * sc * tw * 1.6;
	POSITION = PROJECTION_MATRIX * cv;
}

void fragment() {
	vec2 p = UV;
	float tw = 0.5 + 0.5 * sin(TIME * 2.6 + ph * 2.0);
	tw = tw * tw;
	// a four-point star: two thin crossed rays and a soft core
	float ax = abs(p.x);
	float ay = abs(p.y);
	float rays = max(exp(-ax * 26.0) * (1.0 - ay), exp(-ay * 26.0) * (1.0 - ax));
	float core = exp(-dot(p, p) * 14.0);
	float a = (rays * 0.9 + core) * (0.25 + 0.75 * tw);
	vec3 lit = pow(glow_col, vec3(2.2)) * a * 1.6;
	// (still light only added, the same in the game. Its alpha follows its brightness: at 1 the Wardrobe's card, which has no
	// background, came out with a black square round each sparkle. Added light counts its alpha twice there, hence the root)
	ALPHA = sqrt(clamp(max(lit.r, max(lit.g, lit.b)), 0.0001, 1.0));
	ALBEDO = lit / ALPHA;
}
"""


# ================================================================ her wings: soft round cherub wings, in span sections

# Built as lightkeeper.gd's (read its notes): three sections for the articulated wing system, "Arm" (from the
# shoulder), its child "Forearm" (pivot at the elbow) and its child "Hand" (pivot at the wrist), each section's feathers
# its own "Feathers" mesh; the leading edge one smooth curve (_edge) wrapped in a soft rounded edge (_edge_tube); coverts
# in rows behind it, the flight feathers hanging from just behind the bones; every feather a cupped vane whose outline
# is geometry. A cherub's wing: smaller than the others' and rounder (a short hand, the primaries short and round
# tipped, the secondaries nearly as long, so the trailing edge is one round curve), fluffy coverts. Soft white, a warm
# cream toward the roots, the faintest gold at the leading edge.
# COLOR = (pos along the wing, paleness near the leading edge, depth into the wing, unused).
const WING_ROOT := Vector3(0.085, 1.71, -0.14)
const WING_SCALE := 1.02
const G_ELBOW := Vector2(0.16, 0.3)
const G_WRIST := Vector2(0.33, 0.5)
const G_HAND := Vector2(0.47, 0.44)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := K.material("cherub_wing", WING_SHADER, {"white_col": Color("#fbfaf6"), "cream_col": Color("#efe3cf"),
			"shade_col": Color("#cfd3e0"), "gold_col": Color("#f0d58a")})
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var meshes := _wing_meshes(side)
		var joints := [Vector3.ZERO, _wj(G_ELBOW, side), _wj(G_WRIST, side)]
		var parent: Node3D = wing
		var at := Vector3.ZERO
		for k in 3:
			var sec := Node3D.new()
			sec.name = ["Arm", "Forearm", "Hand"][k]
			sec.position = (joints[k] as Vector3) - at
			at = joints[k]
			parent.add_child(sec)
			var mi := MeshInstance3D.new()
			mi.name = "Feathers"
			mi.mesh = meshes[k]
			mi.material_override = mat
			mi.position = -(joints[k] as Vector3)
			sec.add_child(mi)
			parent = sec
	return n


static func _wj(q: Vector2, side: float) -> Vector3:
	return _wing_warp(Vector3(q.x * side, q.y, 0.0)) * WING_SCALE


static func _wing_warp(p: Vector3) -> Vector3:
	var out := absf(p.x)
	return Vector3(p.x, p.y, p.z - 0.14 * out * out - 0.04 * maxf(-p.y, 0.0) * out)


static func _edge(t: float) -> Vector2:
	var pts := [Vector2.ZERO, G_ELBOW, G_WRIST, G_HAND]
	var f := clampf(t, 0.0, 1.0) * 3.0
	var i := mini(int(f), 2)
	var s := f - i
	var p0: Vector2 = pts[i - 1] if i > 0 else (pts[0] as Vector2) * 2.0 - pts[1]
	var p1: Vector2 = pts[i]
	var p2: Vector2 = pts[i + 1]
	var p3: Vector2 = pts[i + 2] if i + 2 < 4 else (pts[3] as Vector2) * 2.0 - pts[2]
	return 0.5 * (2.0 * p1 + (p2 - p0) * s + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * s * s + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * s * s * s)


static func _edge_dn(t: float) -> Vector2:
	var tg := (_edge(minf(t + 0.01, 1.0)) - _edge(maxf(t - 0.01, 0.0))).normalized()
	var dn := Vector2(tg.y, -tg.x)
	return dn if dn.y <= 0.0 else -dn


static func _dir_a(t: float) -> float:
	if t < T_WRIST:
		return lerpf(-1.62, -1.4, t / T_WRIST)
	return lerpf(-1.4, -0.55, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.9))


static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


static func _thick(t: float) -> float:
	return 0.7 * lerpf(1.0, 0.55, smoothstep(0.5, 1.0, t))


static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


static var _edge_pts := PackedVector2Array()


# [paleness near the leading edge, depth into the wing] at q.
static func _fields(q: Vector2) -> Vector2:
	if _edge_pts.is_empty():
		for i in 61:
			_edge_pts.append(_edge(float(i) / 60.0))
	var d := INF
	for i in 60:
		var a := _edge_pts[i]
		var ab := _edge_pts[i + 1] - a
		var h := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		d = minf(d, q.distance_to(a + ab * h))
	return Vector2(1.0 - smoothstep(0.015, 0.14, d), smoothstep(0.06, 0.36, d))


# One feather (as lightkeeper.gd's _vane).
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0) -> void:
	b.group()
	var perp := Vector2(-dir.y, dir.x)
	var idx := []
	for u: float in us:
		var w: float
		if shape == 0:
			# (a cherub's primary: broad, its tip round)
			w = hw * (0.55 + 0.45 * smoothstep(0.0, 0.16, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.62, 0.0) / 0.38, 2.0)))
		elif shape == 1:
			w = hw * (0.55 + 0.45 * smoothstep(0.0, 0.14, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.7, 0.0) / 0.3, 2.0)))
		else:
			w = hw * (0.62 + 0.38 * smoothstep(0.0, 0.3, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.45, 0.0) / 0.55, 2.0)))
		var c := root + dir * len * u - perp * len * curve * u * u
		var row := []
		for v: float in vs:
			var q: Vector2 = c + perp * w * v * (outer if v > 0.0 else 1.0)
			var zz := z - cup * len * (1.0 - v * v) + drop * pow(u, 1.5)
			var f := _fields(q)
			b.paint(Color(pos, f.x, f.y, 1.0), kind)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz)) * WING_SCALE, Vector2(v, u), Vector2(seed, len * WING_SCALE)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


const US_PRIMARY := [0.0, 0.14, 0.32, 0.5, 0.64, 0.76, 0.86, 0.93, 0.98, 1.0]
const US_SECONDARY := [0.0, 0.22, 0.44, 0.64, 0.78, 0.88, 0.95, 1.0]
const US_COVERT := [0.0, 0.5, 0.82, 1.0]
const VS_FLIGHT := [-1.0, -0.3, 0.3, 1.0]
const VS_COVERT := [-1.0, 0.0, 1.0]


static func _wing_meshes(side: float) -> Array:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags:
		bg.use(["chest"])
	# ---- primaries: nine, short and round, fanned from the hand
	for i in 9:
		var s := float(i) / 8.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.02
		var a := lerpf(-1.45, -0.55, pow(s, 0.95))
		var len := lerpf(0.4, 0.46, s) - 0.05 * pow(s, 4.0)
		var z := (0.001 + 0.007 * s) * _thick(t) + 0.0028 * float(i % 2)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.05, 0.6, z, 0, 0.0, _wh(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.009, 0.035 * len * _thick(t), 0.03)
	# ---- secondaries and tertials: along the forearm and arm, nearly as long (one round trailing edge)
	for i in 15:
		var f := float(i) / 14.0
		var t := lerpf(T_WRIST - 0.015, 0.03, f)
		var root := _edge(t) + _edge_dn(t) * 0.04
		var a := _dir_a(t)
		var len := lerpf(0.43, 0.36, smoothstep(0.0, 0.7, f)) + 0.02 * smoothstep(0.8, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t) + 0.0028 * float(i % 2)
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.054, 0.8, z, 1, 1.0, _wh(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.007, 0.03 * len * out, 0.015)
	# ---- coverts, above (face 1) and beneath (face -1): [row, offset behind the edge, length, half width, count, t from,
	# t to, layer depth]: big soft rows (a fluffy wing)
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.09, 0.2, 0.045, 14, 0.01, T_WRIST - 0.01, 0.013],
			["primary", 0.04, 0.17, 0.035, 7, T_WRIST + 0.005, 0.97, 0.016],
			["median", 0.06, 0.13, 0.04, 13, 0.0, T_WRIST - 0.02, 0.021],
			["lesser", 0.032, 0.085, 0.034, 13, 0.0, T_WRIST - 0.02, 0.029],
			["marginal", 0.012, 0.06, 0.028, 18, 0.0, 0.975, 0.037],
		]
		for r: Array in rows:
			if face < 0.0 and r[0] == "median":
				continue
			var cnt: int = r[4]
			for i in cnt:
				var t := lerpf(float(r[5]), float(r[6]), (float(i) + 0.5) / cnt)
				var dn := _edge_dn(t)
				var root := _edge(t) + dn * float(r[1])
				var a := _dir_a(t) + (0.12 if r[0] == "marginal" else 0.0)
				var len: float = float(r[2]) * lerpf(1.0, 0.82, smoothstep(T_WRIST, 1.0, t))
				var z := (-float(r[7]) * face + _stagger(t, face)) * _thick(t) - 0.0026 * float(i % 2) * face
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.9, z, 2, 2.0,
						_wh(i * 7.3 + float(r[1]) * 131.0 + face), t, US_COVERT, VS_COVERT, 0.009 * face, 0.002 * face)
		for i in 3:
			var t := T_WRIST + 0.01
			var a := -0.18 - 0.12 * i
			_vane(bags[2], side, _edge(t) + _edge_dn(t) * (0.006 + 0.006 * i), Vector2(cos(a), sin(a)), 0.07 - 0.01 * i, 0.017,
					0.6, (-0.05 * face - 0.002 * i * face) * _thick(t), 2, 2.0, _wh(i + 40.0 + face), t, US_COVERT, VS_COVERT,
					0.01 * face, 0.002 * face)
	_edge_tube(bags, side)
	var out := []
	for bg in bags:
		out.append(bg.commit_rigid())
	_cache[key] = out
	return out


# A seed 0..1 from an integer hash (no sine).
static func _wh(x: float) -> float:
	var h := int(x * 1000.0) * 374761393 + 668265263
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float((h ^ (h >> 16)) & 0xffff) / 65535.0


# The leading edge: a soft rounded edge over the bones, one per section, slimmer toward the tip.
static func _edge_tube(bags: Array, side: float) -> void:
	var sides := 8
	var n := 8
	for k in 3:
		var b = bags[k]
		b.group()
		var ids := []
		var cens := []
		for i in n:
			var t := (float(k) + float(i) / (n - 1)) / 3.0
			var e := _edge(t)
			var dn := _edge_dn(t)
			var endk := sqrt(1.0 - smoothstep(0.9, 1.0, t))
			var aw := 0.022 * lerpf(1.0, 0.6, smoothstep(0.5, 1.0, t)) * endk
			var az := 0.05 * _thick(t) * endk
			var cen := e + dn * 0.012
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				b.paint(Color(t, 1.0, 0.0, 1.0), 3.0)
				row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, az * sin(ph))) * WING_SCALE, Vector2(float(j) / sides, t),
						Vector2(0.37 + 0.1 * k, 0.1)))
			ids.append(row)
			cens.append(_wing_warp(Vector3(cen.x * side, cen.y, 0.0)) * WING_SCALE)
		for i in n - 1:
			for j in sides:
				var j2 := (j + 1) % sides
				var o: Vector3 = (b.v[ids[i][j]] as Vector3) - (cens[i] as Vector3)
				b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
				b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)


const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 white_col; uniform vec3 cream_col; uniform vec3 shade_col; uniform vec3 gold_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;
varying flat int seedv;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
	seedv = int(floor(UV2.x * 4096.0 + 0.5));
}

uvec3 pcg3(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v;
}
vec3 hi3(int a, int b, int c) { return vec3(pcg3(uvec3(ivec3(a, b, c)))) / 4294967295.0; }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float len = sl.y;
	float pos = vc.r;
	float pale = vc.g;
	float deep = vc.b;
	vec3 h = hi3(seedv, int(kind + 0.5), 3);
	vec3 col;
	if (kind > 2.5) {
		// the leading edge: soft white, the faintest gold where it catches the light; tiny feathers over it
		col = mix(white_col, gold_col, 0.18);
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(sp.x));
		col *= mix(0.95 + 0.06 * smoothstep(0.15, 0.5, sc), 0.98, scf);
	} else {
		// white feathers, a warm cream toward each one's covered root and deeper in the wing; coverts fluffier
		col = mix(white_col, cream_col, (1.0 - smoothstep(0.0, 0.55, u)) * 0.6);
		col = mix(col, cream_col, deep * 0.25);
		col = mix(col, mix(white_col, gold_col, 0.25), pale * 0.25);
		if (!FRONT_FACING) { col = mix(col, shade_col, 0.18); }
		float av = abs(v);
		// barbs sweep out from the rachis toward the tip (fading out where they would shimmer)
		float ph = (u * len - av * 0.025) * 600.0;
		float barbs = 0.5 + 0.5 * sin(ph + h.x * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.965 + 0.05 * barbs;
		// the rachis: a fine pale line, gone before the tip
		float rw = mix(0.05, 0.012, u);
		float rl = (1.0 - smoothstep(rw, rw + 1.5 * fwidth(v), av)) * (1.0 - smoothstep(0.75, 0.95, u));
		col = mix(col, cream_col * 0.92, rl * 0.5);
		// soft shading: the edge of each vane a touch darker so neighbours read, each feather a hair different
		col *= 1.0 - 0.1 * smoothstep(0.65, 1.0, av) * (kind > 1.5 ? 1.2 : 1.0);
		col *= 1.0 - 0.1 * (1.0 - smoothstep(0.0, 0.4, u)) * (kind > 1.5 ? 0.8 : 1.0);
		col *= 0.975 + 0.04 * h.y;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
	BACKLIGHT = vec3(0.16, 0.15, 0.14);
}
"""


# ================================================================ the materials

static func material(skin_hex: String, two_sided: bool) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	return K.material("choir_cherub" + ("2" if two_sided else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + _code(), params)


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var fr := book_frame()
	var U: Vector3 = fr[0]
	var N: Vector3 = fr[1]
	var v3 := func(v: Vector3) -> String: return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]
	var code := SHADER.replace("$HEM_H", "%.4f" % HEM_H).replace("$SKIRT_TOP", "%.4f" % SKIRT_TOP) \
			.replace("$BOOK_SB", v3.call(BOOK_SB)).replace("$BOOK_U", v3.call(U)).replace("$BOOK_N", v3.call(N)) \
			.replace("$BOOK_W", "%.4f" % BOOK_W).replace("$BOOK_H", "%.4f" % BOOK_H).replace("$BOOK_OPEN", "%.4f" % BOOK_OPEN) \
			.replace("$COVER_LIP", "%.4f" % COVER_LIP).replace("$RUFF_N", str(RUFF_N))
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 robe_col; uniform vec3 robe_shade_col; uniform vec3 trim_col; uniform vec3 trim_dark_col;
uniform vec3 gold_col; uniform vec3 gold_light_col; uniform vec3 leather_col; uniform vec3 leather_dark_col;
uniform vec3 paper_col; uniform vec3 ink_col; uniform vec3 stockings_col; uniform vec3 slipper_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying vec2 uv2v;

const float HEM_H = $HEM_H;
const float SKIRT_TOP = $SKIRT_TOP;
const vec3 BOOK_SB = $BOOK_SB;
const vec3 BOOK_U = $BOOK_U;
const vec3 BOOK_N = $BOOK_N;
const float BOOK_W = $BOOK_W;
const float BOOK_H = $BOOK_H;
const float BOOK_OPEN = $BOOK_OPEN;
const float COVER_LIP = $COVER_LIP;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	uv2v = UV2;
}

uvec3 pcg3(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v;
}
vec3 hash3i(ivec3 c, int salt) { return vec3(pcg3(uvec3(c + ivec3(salt * 7919, salt * 15401, salt * 31337)))) / 4294967295.0; }
float h3(vec3 p) { return hash3i(ivec3(floor(p)), 1).x; }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }

vec3 gold_metal(vec3 nrm, vec3 view) {
	float ndv = clamp(abs(dot(nrm, view)), 0.0, 1.0);
	return mix(gold_col * 0.9, gold_light_col, pow(1.0 - ndv, 2.5) * 0.55);
}

// White cloth: a fine weave, a faint warm off-white; a warm shade where it turns from the view and on every
// underside (wn: the world normal), so it reads as cloth in full sun, never a flat white.
vec3 cloth(vec3 p, vec3 nrm, vec3 view, vec3 wn) {
	float w = n3(p * vec3(420.0, 160.0, 420.0));
	vec3 c = robe_col * (0.955 + 0.05 * w);
	float ndv = clamp(abs(dot(nrm, view)), 0.0, 1.0);
	c = mix(c, robe_shade_col, pow(1.0 - ndv, 2.0) * 0.32);
	c = mix(c, robe_shade_col * 0.92, 0.55 * smoothstep(0.2, -0.8, wn.y));
	return c;
}

// A red trim band, with a fine gold piping along its edge `e` (distance into the band from that edge, metres).
vec3 trim(float e, float w, vec3 nrm, vec3 view, inout float rough, inout float metal) {
	vec3 c = mix(trim_col, trim_dark_col, 0.15);
	float piping = band(e - 0.0035, 0.0018);
	c = mix(c, gold_metal(nrm, view), piping);
	metal = mix(0.0, 0.85, piping);
	rough = mix(0.6, 0.3, piping);
	return c;
}

// The music on a page: staves of five lines with notes dancing along them. q over the page (0..1 across, 0..1 up).
float music(vec2 q, float half_seed) {
	float ink = 0.0;
	float fw = max(fwidth(q.y), 1e-5);
	// a title line at the top
	if (q.y > 0.86 && q.y < 0.9 && q.x > 0.18 && q.x < 0.82) {
		float sq = floor(q.x * 34.0);
		ink = max(ink, step(0.35, hash3i(ivec3(int(sq), int(half_seed * 9.0), 2), 4).x) * 0.55);
	}
	for (int s = 0; s < 3; s++) {
		float y0 = 0.12 + float(s) * 0.25;
		float ls = 0.024;
		float yy = q.y - y0;
		if (yy > -0.03 && yy < 4.0 * ls + 0.04 && q.x > 0.08 && q.x < 0.94) {
			for (int l = 0; l < 5; l++) {
				ink = max(ink, band(yy - float(l) * ls, 0.0016) * 0.8);
			}
			// the notes: each beat a note head on a line or a space, its stem up
			float bx = (q.x - 0.14) / 0.095;
			float bi = floor(bx);
			if (bi >= 0.0 && bi < 8.0) {
				vec3 h = hash3i(ivec3(int(bi), s, int(half_seed * 7.0)), 6);
				float step_y = floor(h.x * 8.0) * ls * 0.5;
				vec2 c = vec2(0.14 + (bi + 0.5) * 0.095, y0 + step_y);
				vec2 d = (q - c) / vec2(0.019, 0.0135);
				d = vec2(d.x * 0.92 + d.y * 0.38, -d.x * 0.38 + d.y * 0.92);
				ink = max(ink, inside(length(d) - 1.0));
				float sx = c.x + 0.016;
				ink = max(ink, inside(abs(q.x - sx) - 0.0025) * step(c.y, q.y) * step(q.y, c.y + 0.085));
				if (h.y < 0.4) {
					// a little flag
					vec2 fq = q - vec2(sx, c.y + 0.085);
					ink = max(ink, inside(abs(fq.x - 0.022 * sin(clamp(-fq.y / 0.05, 0.0, 1.0) * 2.0)) - 0.003) * step(-0.05, fq.y) * step(fq.y, 0.0));
				}
			}
			// bar lines
			float bar = abs(fract((q.x - 0.14) / 0.38) - 0.0) * 0.38;
			ink = max(ink, inside(bar - 0.0015) * step(0.0, yy) * step(yy, 4.0 * ls) * 0.8);
		}
	}
	return ink;
}

// A little musical note (a quaver) in gold, for the boards: p in its own units.
float note_mark(vec2 p) {
	vec2 d = (p - vec2(0.0, 0.0)) / vec2(1.0, 0.72);
	d = vec2(d.x * 0.9 + d.y * 0.44, -d.x * 0.44 + d.y * 0.9);
	float m = inside(length(d) - 1.0);
	m = max(m, inside(abs(p.x - 0.86) - 0.14) * step(0.0, p.y) * step(p.y, 3.6));
	vec2 fq = p - vec2(0.86, 3.6);
	float fx = 0.9 * sin(clamp(-fq.y / 1.9, 0.0, 1.0) * 2.2);
	m = max(m, inside(abs(fq.x - fx) - 0.2) * step(-1.9, fq.y) * step(fq.y, 0.0));
	return m;
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.85;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.0;
	vec3 nv = NORMAL;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (part < 0.5) {
		// hands
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		// (up her chest and neck the skin's fill eases to her face's, so face, neck and chest share one shade tone:
		// Ted, Dec 9, "in shade the base of the neck and upper chest go dark/mauve")
		back = mix(skin_col * vec3(0.55, 0.22, 0.16) * 0.4, vec3(0.66, 0.52, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
		rough = 0.55;
		spec = 0.4;
	} else if (part < 1.5) {
		// the robe's top (skin above the ruff, up the neck)
		if (rp.y > 1.905 && abs(rp.x) < 0.12) {
			c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
			// (the same warm shade as the head's neck: the two overlap here and must match)
			float w = max(0.5, smoothstep(0.35, -0.25, dot(wn, normalize(vec3(0.3, 0.9, 0.35)))));
			c = mix(c, c * vec3(1.04, 0.84, 0.76), 0.6 * w);
			emit = pow(skin_col * vec3(1.0, 0.62, 0.5), vec3(2.2)) * 0.13 * w;
			back = mix(skin_col * vec3(0.55, 0.22, 0.16) * 0.4, vec3(0.66, 0.52, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
			rough = 0.55;
			spec = 0.4;
		} else {
			c = cloth(rp, nv, VIEW, wn);
			rim = 0.15;
			back = robe_col * 0.12;
		}
	} else if (part < 2.5) {
		// the bell sleeves: white outside, a shade cooler inside; the cuff red with gold piping
		c = cloth(rp, nv, VIEW, wn);
		rim = 0.15;
		back = robe_col * 0.12;
		float along = uv2v.x;
		if (vcol.a < 0.75 || along > 0.93) {
			c = trim(vcol.a < 0.75 ? 0.02 : (along - 0.93) * 0.6, 0.04, nv, VIEW, rough, metal);
			rim = 0.0;
		}
		if (!FRONT_FACING) { c *= 0.86; }
	} else if (part < 3.5) {
		// the skirt: white, soft pleats gathered under the bust fading into the folds; the red hem band, gold piping
		c = cloth(rp, nv, VIEW, wn);
		float th = at2(rp.x, rp.z + 0.02);
		float pl = 0.5 + 0.5 * sin(th * 46.0);
		// (the folds falling from under her bust: soft shade in each hollow, the mesh's own folds)
		float tf = UV.x * 6.28318;
		float fk = smoothstep(1.5, 0.15, rp.y);
		float fold = sin(tf * 9.0 + 0.4 * sin(tf * 3.0)) + 0.35 * sin(tf * 19.0 + 1.0) * fk;
		c = mix(c, robe_shade_col, 0.3 * fk * smoothstep(0.1, -1.0, fold));
		// (and fine gathers just under the bust, easing out into the folds)
		float gather = smoothstep(SKIRT_TOP - 0.16, SKIRT_TOP - 0.01, rp.y);
		c *= 1.0 - 0.07 * gather * pl * (1.0 - smoothstep(0.2, 0.8, fwidth(th * 46.0)));
		// (a fine stitched seam where the skirt meets the bodice)
		c *= 1.0 - 0.12 * band(rp.y - SKIRT_TOP + 0.006, 0.0012);
		rim = 0.15;
		back = robe_col * 0.12;
		if (rp.y < HEM_H) {
			float tk = 1.0 - smoothstep(HEM_H - 0.0015, HEM_H, rp.y);
			float r2 = rough;
			float m2 = metal;
			vec3 tc = trim(HEM_H - rp.y, HEM_H, nv, VIEW, r2, m2);
			// (and a second gold line low on the band)
			float lo = band(rp.y - 0.02, 0.0014);
			tc = mix(tc, gold_metal(nv, VIEW), lo);
			m2 = max(m2, lo * 0.85);
			c = mix(c, tc, tk);
			rough = mix(rough, r2, tk);
			metal = mix(metal, m2, tk);
			rim *= 1.0 - tk;
		}
		if (!FRONT_FACING) { c *= 0.6; }
	} else if (part < 4.5) {
		// the ruff: crisp starched white, a faint cool-warm shadow deep in each fold (UV.y: out, + its top, - under)
		float a = UV.x * 6.28318 * float($RUFF_N);
		float r = abs(UV.y);
		float fold = sin(a);
		// (a fine crease where each loop turns into the next, the loops themselves round: light on their crowns)
		float deep = pow(abs(1.0 - abs(fold)), 4.0) * smoothstep(0.05, 0.7, r);
		c = robe_col * mix(0.92, 1.03, sqrt(abs(fold)));
		c = mix(c, robe_shade_col, 0.4 * deep + 0.1 * (1.0 - r));
		if (UV.y < 0.0) { c = mix(c, robe_shade_col, 0.25); }
		rough = 0.55;
		spec = 0.35;
		rim = 0.2;
		back = robe_col * 0.25;
		if (!FRONT_FACING) { c *= 0.85; }
	} else if (part < 5.5) {
		// red satin ribbon (COLOR.a 0.5: the book's gold marker)
		float ndv = clamp(abs(dot(nv, VIEW)), 0.0, 1.0);
		if (vcol.a < 0.75) {
			c = gold_metal(nv, VIEW) * 0.95;
			metal = 0.5;
			rough = 0.35;
		} else {
			c = mix(trim_dark_col, trim_col * 1.05, 0.4 + 0.6 * ndv);
			c = mix(c, vec3(1.0, 0.78, 0.8), pow(1.0 - ndv, 3.0) * 0.22);
			rough = 0.3;
			spec = 0.55;
			back = trim_col * 0.2;
		}
	} else if (part < 6.5) {
		// the songbook's red leather boards: a fine grain, a gold tooled border, a gold note on each board
		vec3 lp = rp - BOOK_SB;
		float yl = dot(lp, BOOK_U);
		float sd = lp.x < 0.0 ? -1.0 : 1.0;
		vec3 hs = normalize(vec3(sd * cos(BOOK_OPEN), 0.0, 0.0) + BOOK_N * sin(BOOK_OPEN));
		vec3 nh = normalize(cross(BOOK_U, hs));
		if (dot(nh, BOOK_N) < 0.0) { nh = -nh; }
		float xl = dot(lp, hs);
		float grain = n3(rp * 900.0);
		c = mix(leather_dark_col, leather_col, 0.75 + 0.25 * grain);
		rough = 0.5;
		spec = 0.4;
		// (only the boards' outer faces carry the tooling)
		float facing = step(dot(lp, nh), -0.0042);
		if (abs(lp.x) > 0.012) {
			float wb = BOOK_W + COVER_LIP;
			float hb = BOOK_H + 2.0 * COVER_LIP;
			float bd = min(min(xl - 0.016, wb - 0.008 - xl), min(yl - 0.008, hb - 0.008 - yl));
			float frame = band(bd, 0.0016) + band(bd - 0.006, 0.0009);
			vec2 np = (vec2(xl - wb * 0.52, yl - hb * 0.4)) / 0.011;
			float mark = note_mark(np);
			float g = clamp(frame + mark, 0.0, 1.0) * facing;
			c = mix(c, gold_metal(nv, VIEW), g);
			metal = g * 0.85;
			rough = mix(rough, 0.3, g);
		} else {
			// the spine's raised bands
			c *= 0.9;
		}
	} else if (part < 7.5) {
		// the pages: warm paper, staves and notes, a soft shade into the gutter
		// (read from her left to her right: the left page from its outer edge in, the right one from the spine out)
		vec2 q = vec2(vcol.r > 0.5 ? 1.0 - UV.x : UV.x, UV.y);
		c = paper_col * (0.97 + 0.04 * n3(rp * 600.0));
		float ink = music(q, vcol.r);
		c = mix(c, ink_col, ink * 0.85);
		c *= 1.0 - 0.22 * (1.0 - smoothstep(0.0, 0.18, UV.x));
		rough = 0.8;
		spec = 0.25;
		back = paper_col * 0.25;
		if (!FRONT_FACING) { c *= 0.8; }
	} else if (part < 8.5) {
		c = gold_metal(nv, VIEW) * (0.94 + 0.08 * n3(rp * 500.0));
		emit = pow(gold_col, vec3(2.2)) * 0.05;
		metal = 0.9;
		rough = 0.28;
		spec = 0.6;
	} else if (part < 9.5) {
		// white stockings: a fine knit
		float rib = 0.5 + 0.5 * sin(at2(rp.x - sign(rp.x) * 0.145, rp.z) * 40.0);
		c = stockings_col * (0.93 + 0.07 * rib);
		rough = 0.75;
		spec = 0.3;
	} else {
		// little red slippers
		c = slipper_col * (0.92 + 0.08 * n3(rp * 300.0));
		rough = 0.45;
		spec = 0.45;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	METALLIC = metal;
	EMISSION = emit;
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.3;
}
"""
