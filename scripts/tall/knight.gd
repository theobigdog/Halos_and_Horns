# The tall Knight angel (round 4, Dec 6-7 night: Ted asked for the original skins rebuilt on the tall body, "whimsy is
# just as important as beauty"). The KayKit Knight (assets/kaykit_characters/adventurers/Knight) reimagined on the
# men's shared figure (tall_figure_m.gd, MF) and head (tall_head_m.gd): a gleaming but whimsical holy knight, friendly
# and heroic, keeping everything that made the little one him:
#  - the helmet (it IS his hat): a rounded steel helm, the face framed in a gold-rimmed window under a visor's brow with
#    slits in it, a crest over the top, a gold band with rivets and a ring of little gold crown points, and a small
#    feathered wing on a gold boss each side; a chin bar under the jaw. A second entry, knight_bare.gd ("Knight (no
#    helmet)"), shows his own face and hair under a gold circlet with a sun, as the KayKit Knight's bare head did;
#  - the armour: a steel breastplate over a quilted blue gambeson, a gold-rimmed gorget, big round pauldrons with gold
#    rims and a sun on each, a couter on each elbow, vambraces and flared gauntlet cuffs, steel boots with gold knee
#    cops, gold toe caps and instep bands and little gold wings at the ankles, brown leather straps at the upper arms,
#    forearms and boot tops;
#  - the ivory tabard panel down his front (gold border, a sky-blue stripe, a glowing sun medallion on his chest), a red
#    rose pinned on his right breast, a brown leather belt with a gilded, enamelled buckle;
#  - a red cape with a gold hem and a gold sun on the back, and white feathered angel wings (wing_motion.gd).
#
# Everything is built in model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, arms out in the
# T-pose) and skinned by tall_kit's Bag. The armour lies on the figure by MF's surface helpers (torso_out, arm_point,
# leg_point, at a few centimetres out) and takes MF's own skinning rule, so every plate bends exactly as the body under
# it does: nothing parts from him or pokes through in a run, a sprint, a crouch or a throw. The cape and the tabard's
# front flap are bone-driven (knight_cape.gd: helper bones that swing like cloth and keep clear of his legs).
# One shader paints the body and armour (SHADER), from each vertex's rest position, part id and UVs; the wings and the
# helmet's little wings have their own (WING_SHADER); his face is tall_head_m.gd's.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/tall_head_m.gd")
const Sway = preload("res://scripts/tall/knight_cape.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")
const NAME := "TallKnight"
const LABEL := "Knight"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"steel": "#d6dbe1", "steel_dark": "#555c68", "gold": "#f2bd48", "gold_light": "#ffe7a1",
	"ivory": "#f7f0de", "sky": "#6fb3ee", "sun": "#ffd873",
	"cape": "#c8262c", "cape_dark": "#6e1016", "leather": "#7a4a2c", "leather_dark": "#3f2516",
	"quilt": "#3d5b8c", "quilt_dark": "#1f3157", "lining": "#a47c58",
	"rose": "#d8283a", "rose_dark": "#7a0c18", "leaf": "#3f7d3a",
}

# Part ids (CUSTOM0.w)
const P_QUILT := 0.0       # the gambeson (torso, arms) and the hose (thighs)
const P_STEEL := 1.0       # plate: breastplate, gorget, pauldrons, vambraces, greaves
const P_GOLD := 2.0
const P_LEATHER := 3.0
const P_IVORY := 4.0       # the tabard (UV: across -1..1, down 0..1)
const P_CAPE := 5.0        # the cape (UV: across -1..1, down 0..1)
const P_LAME := 6.0        # plate in lames, gold-edged at UV.y 1 (fauld, pauldrons, gorget, couters)
const P_HELM := 7.0        # the helmet's shell (the visor's slits are painted on it)
const P_LINING := 8.0      # the helmet's padded inside
const P_GLOVE := 9.0       # the gauntleted hands: steel over the back, leather palm
const P_SUN := 10.0        # glowing gold
const P_ROSE := 11.0
const P_LEAF := 12.0
const P_ENAMEL := 13.0     # the buckle's enamel (UV across -1..1)
const P_BOOT := 14.0       # the sabatons: steel, a gold toe cap and instep band
const P_CREST := 15.0      # the helmet's crest: steel, gold along its top (UV.x 0.25)

# His crouch (TallRig.crouch): the tall body's default, a touch shallower in the thighs so the tabard's flap and the
# fauld ride the knees instead of being folded up between them.
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -34.0], "upperleg.r": [Vector3.RIGHT, -34.0],
		"lowerleg.l": [Vector3.RIGHT, 56.0], "lowerleg.r": [Vector3.RIGHT, 56.0],
		"foot.l": [Vector3.RIGHT, -22.0], "foot.r": [Vector3.RIGHT, -22.0],
		"spine": [Vector3.RIGHT, 14.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -14.0],
	},
	"drop": 0.12,
}

static var _cache := {}


# ---------------- the pieces Characters asks for ----------------

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	add_body(sk, slot, role, skin_hex, true)


# The Knight for a slot; `helmet` false is knight_bare.gd's (his own hair, bare).
static func add_body(sk: Skeleton3D, slot: String, role: String, skin_hex: String, helmet: bool) -> void:
	var helpers := Sway.ensure_bones(sk)    # (before the first K.put makes the skin)
	var m := material(false)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal, "none" if helmet else "crop")
			if helmet:
				K.put(sk, "Knight_Helm", _helm_mesh(), m)
				K.put(sk, "Knight_HelmWings", _plume_mesh(), wing_material())
			# (bare-headed: no circlet any more. Dec 17: the gold band read as a necklace round his head; it was never
			# meant as one, so it is gone. `_circlet_mesh()` is kept, unused.)
		"upper":
			K.put(sk, "Knight_Body", _body_mesh(), m)
			K.put(sk, "Knight_Armour", _armour_mesh(), m)
			K.put(sk, "Knight_Cloth", Sway.remapped(_cloth_mesh(), sk, helpers), material(true))
			if helpers:
				var sway: SkeletonModifier3D = Sway.new()
				sway.name = "KnightCape"
				sk.add_child(sway)
		"lower":
			K.put(sk, "Knight_Legs", _legs_mesh(), m)


# His head's points in head-bone space (halos sit on it): the helmet's hull.
static func hull() -> PackedVector3Array:
	return hull_for(true)


static func hull_for(helmet: bool) -> PackedVector3Array:
	if not helmet:
		return H.hull("crop")
	if _cache.has("hull"):
		return _cache["hull"]
	_helm_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in (_cache["helm_pts"] as PackedVector3Array):
		out.append(to_bone * p)
	_cache["hull"] = out
	return out


# (CROWN is "": the team's halos sit on the hull. Here for the contract.)
static func crown(_hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "KnightCrown"
	return n


# ---------------- small shapes ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# A section carried round a CLOSED loop (no point repeated): sec(i, j) -> Vector2 (x along the loop's side, y along
# `up_of(p)`, which is made square to the loop). The loop's own tangents wrap round, and the last ring is the first
# again, so there is no seam where it starts (a tube's open ends left a visible notch in the helmet's rims).
static func _loop_sweep(b, path: Array, up_of: Callable, sec_n: int, sec: Callable) -> void:
	var n := path.size()
	var rings := []
	for i in n + 1:
		var k := i % n
		var p: Vector3 = path[k]
		var t: Vector3 = ((path[(k + 1) % n] as Vector3) - (path[(k + n - 1) % n] as Vector3)).normalized()
		var up: Vector3 = up_of.call(p)
		up = (up - t * up.dot(t)).normalized()
		var side := t.cross(up).normalized()
		var ring := []
		for j in sec_n:
			var q: Vector2 = sec.call(k, j)
			ring.append(p + side * q.x + up * q.y)
		rings.append(ring)
	b.tube(rings, false)


static func _loop_tube(b, path: Array, up_of: Callable, sides: int, r: float) -> void:
	_loop_sweep(b, path, up_of, sides, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / sides
		return Vector2(cos(a), sin(a)) * r)


# Two directions square to n (and to each other).
static func _across(n: Vector3) -> Array:
	var t1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	return [t1, t1.cross(n).normalized()]


# A round boss on a surface: centre c, facing n, radius r, standing h proud (a shallow dome with a rolled edge).
static func _boss(b, c: Vector3, n: Vector3, r: float, h: float, segs := 16) -> void:
	var ax: Array = _across(n)
	var prof := [[0.0, 1.0], [0.3, 0.97], [0.6, 0.86], [0.82, 0.66], [0.95, 0.38], [1.0, 0.12], [1.0, -0.15]]
	var rows := []
	var uvs := []
	for k in prof.size():
		var row := []
		var uvr := []
		for j in segs:
			var a := TAU * j / segs
			var rr: float = prof[k][0] * r
			row.append(c + ((ax[0] as Vector3) * cos(a) + (ax[1] as Vector3) * sin(a)) * rr + n * (float(prof[k][1]) * h))
			uvr.append(Vector2(float(j) / segs, float(prof[k][0])))
		rows.append(row)
		uvs.append(uvr)
	var below := c - n * r
	b.grid(rows, func(p: Vector3) -> Vector3: return p - below, true, uvs)


# Rays round a centre (a sun): `count` wedges from r0 to r1 (every other one shorter), w wide at the root, raised h.
static func _rays(b, c: Vector3, n: Vector3, r0: float, r1: float, count: int, w: float, h: float) -> void:
	var ax: Array = _across(n)
	for k in count:
		var a := TAU * k / count
		var dir: Vector3 = (ax[0] as Vector3) * cos(a) + (ax[1] as Vector3) * sin(a)
		var side := n.cross(dir).normalized()
		var len := r1 if k % 2 == 0 else lerpf(r0, r1, 0.62)
		var i0: int = b.add(c + dir * r0 + side * w)
		var i1: int = b.add(c + dir * r0 - side * w)
		var i2: int = b.add(c + dir * len + n * h * 0.2)
		var i3: int = b.add(c + dir * (r0 + (len - r0) * 0.35) + n * h)
		b.tri(i0, i3, i2, n + side)
		b.tri(i1, i2, i3, n - side)
		b.tri(i0, i1, i3, n - dir)


# ---------------- the body under the armour ----------------

# The figure in his gambeson (quilted blue: it shows at the armholes, the sleeves and the thighs) and gauntlets.
static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1), P_QUILT)
	M.torso(b, 48, 1.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_QUILT)
		M.arm(b, side)
		b.group()
		b.paint(Color(1, 1, 1), P_GLOVE)
		M.hand(b, side, 0.0035)
	_cache["body"] = M.true_normals(b, b.commit())
	return _cache["body"]


# ---------------- the armour on the body ----------------

# The breastplate's top edge by the angle round him (a: 0 his left side, PI / 2 his front): high at the collar front and
# back, scooped low under each arm, so the arm's root (MF's shoulder join) is never under the plate.
static func _cuirass_top(a: float) -> float:
	var from_side := acos(absf(cos(a)))      # 0 at either side, PI / 2 at the front and the back
	return lerpf(1.878, 1.708, smoothstep(1.38, 0.78, from_side))


# How far out the breastplate stands from the body at (y, a): a ridge down the front, flared over the waist.
static func _cuirass_d(y: float, a: float) -> float:
	var front := g(wrapf(a - PI * 0.5, -PI, PI), 0.16) * smoothstep(1.4, 1.5, y)
	return 0.015 + 0.0045 * front + 0.007 * smoothstep(1.36, 1.27, y)


static func _armour_mesh() -> ArrayMesh:
	if _cache.has("armour"):
		return _cache["armour"]
	var b := K.Bag.new()
	b.use(M.rule())
	_cuirass(b)
	_fauld(b)
	_belt(b)
	_gorget(b)
	_tabard_front(b)
	for side: float in [-1.0, 1.0]:
		_pauldron(b, side)
		_arm_plates(b, side)
	_medallion(b)
	_rose(b)
	_cache["armour"] = b.commit()
	return _cache["armour"]


static func _cuirass(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_STEEL)
	var segs := 48
	var ny := 26
	var y0 := 1.255
	var rows := []
	for i in ny:
		var row := []
		for j in segs:
			var a := TAU * j / segs - PI * 0.5
			var t := float(i) / (ny - 1)
			var y := lerpf(y0, _cuirass_top(a), t)
			row.append(M.torso_out(y, a, _cuirass_d(y, a), 1.0))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.005), true)
	# a gold roll round the top edge (collar and armholes)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var path := []
	for j in segs:
		var a := TAU * j / segs - PI * 0.5
		var y := _cuirass_top(a)
		path.append(M.torso_out(y, a, _cuirass_d(y, a) - 0.001, 1.0))
	_loop_tube(b, path, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), 6, 0.0055)


# The fauld: three steel lames under the belt, each overlapping the one below and flaring a little.
static func _fauld(b) -> void:
	for k in 3:
		b.group()
		b.paint(Color(1, 1, 1), P_LAME)
		var top := 1.27 - 0.068 * k
		var bot := top - 0.085
		var rows := []
		var uvs := []
		for i in 5:
			var t := float(i) / 4.0
			var y := lerpf(top, bot, t)
			var row := []
			var uvr := []
			for j in 48:
				var a := TAU * j / 48.0 - PI * 0.5
				# (out over the lame above's edge, flaring to its own; deeper at the back over the seat)
				var d := 0.026 + 0.008 * k + 0.012 * t + 0.004 * smoothstep(0.0, -0.9, sin(a))
				row.append(M.torso_out(y, a, d, 1.0))
				uvr.append(Vector2(float(j) / 48.0, t))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true, uvs)


# The belt: brown leather over the plate's waist, a gilded buckle with sky-blue enamel at the front.
const BELT_Y := 1.304
static func _belt(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_LEATHER)
	var prof := [[1.271, 0.03], [1.274, 0.0345], [1.334, 0.0345], [1.337, 0.03]]
	var rows := []
	var uvs := []
	for k in prof.size():
		var row := []
		var uvr := []
		for j in 48:
			var a := TAU * j / 48.0 - PI * 0.5
			row.append(M.torso_out(prof[k][0], a, prof[k][1], 1.0))
			uvr.append(Vector2(float(j) / 48.0, float(k) / 3.0))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true, uvs)
	# the buckle: a rounded gold frame round an enamel plate
	var c := M.torso_out(BELT_Y, PI * 0.5, 0.039, 1.0)
	var n := M.torso_normal(BELT_Y, PI * 0.5, 1.0)
	var hw := 0.04
	var hh := 0.031
	var loop := []
	for k in 33:
		var a := TAU * k / 32.0
		var ca := cos(a)
		var sa := sin(a)
		# (a squircle)
		loop.append(c + Vector3(signf(ca) * pow(absf(ca), 0.45) * hw, signf(sa) * pow(absf(sa), 0.45) * hh, 0.0))
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	b.round_tube(loop, n, 8, func(_t: float) -> float: return 0.0062, false)
	b.group()
	b.paint(Color(1, 1, 1), P_ENAMEL)
	var rows2 := []
	var uvs2 := []
	for i in 4:
		var row := []
		var uvr := []
		var s := 1.0 - float(i) / 3.0
		for k in 32:
			var a := TAU * k / 32.0
			var ca := cos(a)
			var sa := sin(a)
			var q := Vector3(signf(ca) * pow(absf(ca), 0.45) * hw * s, signf(sa) * pow(absf(sa), 0.45) * hh * s, 0.0)
			row.append(c + q - n * 0.002 + n * 0.0015 * (1.0 - s))
			uvr.append(Vector2(q.x / hw, q.y / hh))
		rows2.append(row)
		uvs2.append(uvr)
	b.grid(rows2, func(_p: Vector3) -> Vector3: return n, true, uvs2)
	# the tongue's bar across the middle
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	b.round_tube([c + Vector3(0, -hh + 0.004, 0.003), c + Vector3(0, hh - 0.004, 0.003)], n, 6,
			func(t: float) -> float: return 0.0042 * (1.0 - 0.15 * sin(PI * t)))


# The gorget: a collar of plate from his shoulders up round the neck, gold-rimmed top and bottom.
static func _gorget_pt(a: float, t: float) -> Vector3:
	var yb := lerpf(1.858, 1.9, pow(absf(cos(a)), 1.4))
	var bottom := M.torso_out(yb, a, 0.03, 1.0)
	# (Dec 7: its top dips in a soft U at the front, clear of the new jaw's underside when he looks down, showing his
	# throat and Adam's apple, M._adam)
	var ty := 1.963 - 0.031 * pow(maxf(sin(a), 0.0), 4.0)
	var top := M.neck_point(ty, a)
	var zc := M.neck_zc(ty)
	top += Vector3(top.x, 0.0, top.z - zc).normalized() * 0.013
	var p := bottom.lerp(top, t)
	var out := Vector3(p.x, 0.0, p.z - zc).normalized()
	return p + out * 0.009 * sin(PI * t)


static func _gorget(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_LAME)
	var rows := []
	var uvs := []
	for i in 9:
		var t := float(i) / 8.0
		var row := []
		var uvr := []
		for j in 48:
			var a := TAU * j / 48.0 - PI * 0.5
			row.append(_gorget_pt(a, t))
			uvr.append(Vector2(float(j) / 48.0, 1.0 - t))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true, uvs)
	for t: float in [0.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		var path := []
		for j in 48:
			path.append(_gorget_pt(TAU * j / 48.0 - PI * 0.5, t))
		_loop_tube(b, path, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), 6, 0.0056 if t == 0.0 else 0.0046)


# The tabard's panel down his front, over the breastplate from his chest to the belt (the flap below the belt hangs from
# a bone: _cloth_mesh). UV: across -1..1, down from TABARD_TOP.
const TABARD_TOP := 1.8
static func _tabard_w(y: float) -> float:
	return lerpf(0.085, 0.092, smoothstep(1.8, 1.27, y))


static func _tabard_front(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_IVORY)
	var rows := []
	var uvs := []
	var ny := 16
	for i in ny:
		var y := lerpf(TABARD_TOP, 1.27, float(i) / (ny - 1))
		var row := []
		var uvr := []
		for j in 11:
			var u := -1.0 + 2.0 * j / 10.0
			var x := u * _tabard_w(y)
			var a := M.front_a(y, x)
			row.append(M.torso_out(y, a, _cuirass_d(y, a) + 0.0065, 1.0))
			uvr.append(Vector2(u, (TABARD_TOP - y)))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x * 0.3, 0.0, 1.0), false, uvs)


# The sun medallion on his chest, over the tabard's stripe: a glowing gold boss with rays.
const MEDAL_Y := 1.63
static func _medallion(b) -> void:
	var a := PI * 0.5
	var n := M.torso_normal(MEDAL_Y, a, 1.0)
	var c := M.torso_out(MEDAL_Y, a, _cuirass_d(MEDAL_Y, a) + 0.0075, 1.0)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	_rays(b, c, n, 0.03, 0.064, 16, 0.0072, 0.006)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	_boss(b, c, n, 0.036, 0.007, 20)
	b.group()
	b.paint(Color(1, 1, 1), P_SUN)
	_boss(b, c + n * 0.0045, n, 0.025, 0.006, 18)


# A red rose pinned on his right breast (the KayKit Knight's): three rings of cupped petals and two leaves.
static func _rose(b) -> void:
	var y := 1.742
	var x := -0.112
	var a := M.front_a(y, x)
	var n := (M.torso_normal(y, a, 1.0) + Vector3(0, 0.25, 0)).normalized()
	var c := M.torso_out(y, a, _cuirass_d(y, a) + 0.004, 1.0)
	var ax: Array = _across(n)
	var rings := [[4, 0.006, 0.014, 1.25, 0.0], [5, 0.011, 0.019, 0.85, 0.6], [6, 0.016, 0.022, 0.5, 0.3]]
	for leaf in 2:
		b.group()
		b.paint(Color(1, 1, 1), P_LEAF)
		var ld: Vector3 = ((ax[0] as Vector3) * (1.0 if leaf == 0 else -0.7) - (ax[1] as Vector3)).normalized()
		_petal(b, c + n * 0.002, ld, n, 0.034, 0.012, 0.25, 0.4)
	for r in rings.size():
		var cnt: int = rings[r][0]
		for k in cnt:
			b.group()
			b.paint(Color(0.55 + 0.45 * r / 2.0, 1, 1), P_ROSE)
			var th := TAU * k / cnt + float(rings[r][4]) + 0.4 * r
			var dir: Vector3 = (ax[0] as Vector3) * cos(th) + (ax[1] as Vector3) * sin(th)
			_petal(b, c + dir * float(rings[r][1]) * 0.4 + n * (0.016 - 0.004 * r), dir, n, float(rings[r][2]),
					float(rings[r][2]) * 0.8, float(rings[r][3]), 0.9)


# One petal (or leaf): from `root` out along `dir`, standing up toward `up` by `open` (radians), cupped, w wide.
static func _petal(b, root: Vector3, dir: Vector3, up: Vector3, len: float, w: float, open: float, cup: float) -> void:
	var side := up.cross(dir).normalized()
	var rows := []
	for i in 4:
		var s := float(i) / 3.0
		var along := dir * cos(open * (1.0 - 0.6 * s)) + up * sin(open * (1.0 - 0.6 * s))
		var row := []
		for j in 5:
			var v := -1.0 + 2.0 * j / 4.0
			var ww := w * (0.35 + 0.65 * sin(PI * clampf(s * 0.85 + 0.15, 0.0, 1.0)))
			var p := root + along * len * s + side * ww * v * 0.5
			p += (up * cos(open) - dir * sin(open)) * (-cup * ww * 0.4 * (1.0 - v * v))
			row.append(p)
		rows.append(row)
	var o := up * cos(open) - dir * sin(open)
	b.grid(rows, func(_p: Vector3) -> Vector3: return o, false)


# A pauldron over each shoulder: a big round cap from the gorget out over the deltoid and a lame under it, gold-rimmed,
# a gold sun on the cap. Laid on MF's arm surface (arm_point: its root grows out of the torso, so the cap is one
# smooth dome from the trapezius out) and skinned by MF's rule, so it rolls over as the arm comes down.
const PAUL_X0 := 0.152
const PAUL_X1 := 0.425
const PAUL_PHI := 2.05
static func _paul_d(x: float, phi: float) -> float:
	var s := clampf((x - PAUL_X0) / (PAUL_X1 - PAUL_X0), 0.0, 1.0)
	return 0.034 + 0.026 * pow(sin(PI * s), 0.7) * (1.0 - 0.25 * pow(absf(phi) / PAUL_PHI, 2.0)) - 0.004 * s


static func _pauldron(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_LAME)
	var nx := 16
	var nphi := 26
	var rows := []
	var uvs := []
	for i in nx:
		var x := lerpf(PAUL_X0, PAUL_X1, float(i) / (nx - 1))
		var row := []
		var uvr := []
		for j in nphi:
			var phi := lerpf(-PAUL_PHI, PAUL_PHI, float(j) / (nphi - 1))
			row.append(M.arm_point(side, x, phi, _paul_d(x, phi)))
			# (UV.y: 1 at the gold-edged rim: the outer end and the front and back edges)
			var e := maxf(float(i) / (nx - 1), absf(phi) / PAUL_PHI)
			uvr.append(Vector2(float(j) / (nphi - 1), pow(e, 6.0)))
		rows.append(row)
		uvs.append(uvr)
	var jc := Vector3(M.JOINT.x * side, M.JOINT.y - 0.03, 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - jc, false, uvs)
	# the lame under it
	b.group()
	b.paint(Color(1, 1, 1), P_LAME)
	rows = []
	uvs = []
	for i in 5:
		var t := float(i) / 4.0
		var x := lerpf(PAUL_X1 - 0.025, PAUL_X1 + 0.07, t)
		var row := []
		var uvr := []
		for j in 22:
			var phi := lerpf(-1.85, 1.85, float(j) / 21.0)
			row.append(M.arm_point(side, x, phi, 0.026 - 0.006 * t))
			uvr.append(Vector2(float(j) / 21.0, pow(maxf(t, absf(phi) / 1.85), 6.0)))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - jc, false, uvs)
	# gold rims: round the cap's edge (its front, outer end and back) and along its top edge by the gorget
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var path := []
	for k in 12:
		var x := lerpf(PAUL_X0 + 0.02, PAUL_X1, float(k) / 11.0)
		path.append(M.arm_point(side, x, -PAUL_PHI, _paul_d(x, -PAUL_PHI) + 0.001))
	for k in range(1, 25):
		var phi := lerpf(-PAUL_PHI, PAUL_PHI, float(k) / 24.0)
		path.append(M.arm_point(side, PAUL_X1, phi, _paul_d(PAUL_X1, phi) + 0.001))
	for k in range(1, 12):
		var x := lerpf(PAUL_X1, PAUL_X0 + 0.02, float(k) / 11.0)
		path.append(M.arm_point(side, x, PAUL_PHI, _paul_d(x, PAUL_PHI) + 0.001))
	b.round_tube(path, Vector3.UP, 6, func(_t: float) -> float: return 0.0058)
	# the sun on the cap (on top in the T-pose: facing out to his side as his arm hangs)
	var sx := 0.3
	var c := M.arm_point(side, sx, 0.0, _paul_d(sx, 0.0))
	var n := (c - M.arm_point(side, sx, 0.0, _paul_d(sx, 0.0) - 0.01)).normalized()
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	_rays(b, c, n, 0.018, 0.036, 12, 0.005, 0.004)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	_boss(b, c, n, 0.021, 0.006, 16)


# The arm's plates: a leather strap round the upper arm, a couter on the elbow, a leather cuff, the vambrace and a
# flared gauntlet cuff.
static func _arm_plates(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_LEATHER)
	_band(b, side, 0.515, 0.553, 0.011)
	b.group()
	b.paint(Color(1, 1, 1), P_LEATHER)
	_band(b, side, 0.692, 0.728, 0.014)
	# the vambrace
	b.group()
	b.paint(Color(1, 1, 1), P_STEEL)
	var rows := []
	var xs := []
	for i in 12:
		xs.append(lerpf(0.705, 0.905, float(i) / 11.0))
	for x: float in xs:
		var row := []
		for j in 20:
			row.append(M.arm_point(side, x, TAU * j / 20.0, 0.0095))
		rows.append(row)
	b.tube(rows, false)
	# the gauntlet's cuff, flaring over the wrist
	b.group()
	b.paint(Color(1, 1, 1), P_LAME)
	rows = []
	var uvs := []
	for i in 6:
		var t := float(i) / 5.0
		var x := lerpf(0.885, 0.968, t)
		var row := []
		var uvr := []
		for j in 20:
			row.append(M.arm_point(side, x, TAU * j / 20.0, 0.011 + 0.014 * t * t))
			uvr.append(Vector2(float(j) / 20.0, t))
		rows.append(row)
		uvs.append(uvr)
	var ac := Vector3(0.93 * side, M.ARM_Y, 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(0, p.y - ac.y, p.z - ac.z), true, uvs)
	# the couter: a round cup on the point of the elbow (behind him in the T-pose), gold-edged
	b.group()
	b.paint(Color(1, 1, 1), P_LAME)
	rows = []
	uvs = []
	for i in 9:
		var t := float(i) / 8.0
		var x := lerpf(M.ELBOW_X - 0.065, M.ELBOW_X + 0.06, t)
		var row := []
		var uvr := []
		for j in 13:
			var s := float(j) / 12.0
			var phi := -PI * 0.5 + lerpf(-1.35, 1.35, s)
			var e := maxf(absf(t * 2.0 - 1.0), absf(s * 2.0 - 1.0))
			row.append(M.arm_point(side, x, phi, 0.012 + 0.016 * (1.0 - e * e)))
			uvr.append(Vector2(s, pow(e, 6.0)))
		rows.append(row)
		uvs.append(uvr)
	var ec := Vector3(M.ELBOW_X * side, M.ARM_Y, 0.04)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - ec, false, uvs)


# A strap round the arm from x0 to x1, d out (rounded edges).
static func _band(b, side: float, x0: float, x1: float, d: float) -> void:
	var rows := []
	var uvs := []
	var prof := [[0.0, -0.003], [0.12, 0.0], [0.88, 0.0], [1.0, -0.003]]
	for k in prof.size():
		var x := lerpf(x0, x1, prof[k][0])
		var row := []
		var uvr := []
		for j in 20:
			row.append(M.arm_point(side, x, TAU * j / 20.0, d + float(prof[k][1])))
			uvr.append(Vector2(float(j) / 20.0, float(k) / 3.0))
		rows.append(row)
		uvs.append(uvr)
	var ac := Vector3((x0 + x1) * 0.5 * side, M.ARM_Y, 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(0, p.y - ac.y, p.z - ac.z), true, uvs)


# ---------------- legs and boots ----------------

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		# the hose (quilted, as the gambeson) down into the boots
		b.group()
		b.paint(Color(1, 1, 1), P_QUILT)
		M.leg_tube(b, side, M.LEG_TOP, 0.56, 0.0, 20, true)
		# the cuisse: a plate over the front and outside of the thigh, from under the fauld to above the knee
		b.group()
		b.paint(Color(1, 1, 1), P_LAME)
		var crow := []
		var cuv := []
		for i in 12:
			var t := float(i) / 11.0
			var y := lerpf(1.075, 0.705, t)
			var row := []
			var uvr := []
			for j in 17:
				var s := float(j) / 16.0
				var a := lerpf(-1.55, 2.25, s)
				row.append(M.leg_point(side, y, a, 0.012 + 0.004 * sin(PI * s) * sin(PI * t)))
				var e := maxf(t, absf(s * 2.0 - 1.0))
				uvr.append(Vector2(s, pow(e, 8.0) * smoothstep(0.0, 0.15, t)))
			crow.append(row)
			cuv.append(uvr)
		var lc := M.leg_center(side, 0.9)
		b.grid(crow, func(p: Vector3) -> Vector3: return Vector3(p.x - lc.x, 0.0, p.z - lc.z), false, cuv)
		# the boot's leather top
		b.group()
		b.paint(Color(1, 1, 1), P_LEATHER)
		_leg_band(b, side, 0.598, 0.66, 0.02)
		# the greave
		b.group()
		b.paint(Color(1, 1, 1), P_STEEL)
		var rows := []
		for y: float in M.leg_ys(0.615, 0.11):
			var row := []
			for j in 20:
				var a := TAU * j / 20.0
				row.append(M.leg_point(side, y, a, 0.0135 + 0.003 * g(y - 0.19, 0.05)))
			rows.append(row)
		b.tube(rows, false)
		# the sabaton
		b.group()
		b.paint(Color(1, 1, 1), P_BOOT)
		M.foot(b, side, 0.015)
		_knee_cop(b, side)
		_boot_wings(b, side)
	_cache["legs"] = b.commit()
	return _cache["legs"]


static func _leg_band(b, side: float, y0: float, y1: float, d: float) -> void:
	var rows := []
	var uvs := []
	var prof := [[0.0, -0.003], [0.12, 0.0], [0.88, 0.0], [1.0, -0.003]]
	for k in prof.size():
		var y := lerpf(y1, y0, prof[k][0])
		var row := []
		var uvr := []
		for j in 20:
			row.append(M.leg_point(side, y, TAU * j / 20.0, d + float(prof[k][1])))
			uvr.append(Vector2(float(j) / 20.0, float(k) / 3.0))
		rows.append(row)
		uvs.append(uvr)
	var c := M.leg_center(side, (y0 + y1) * 0.5)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - c.x, 0.0, p.z - c.z), true, uvs)


# A gold knee cop: a rounded shield over the knee with a flared wing each side (the KayKit Knight's gold knees).
static func _knee_cop(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var rows := []
	var uvs := []
	for i in 10:
		var t := float(i) / 9.0
		var y := lerpf(0.715, 0.545, t)
		var row := []
		var uvr := []
		for j in 15:
			var s := float(j) / 14.0
			var a := lerpf(-1.5, 1.5, s)
			var e := maxf(absf(t * 2.0 - 1.0) * 0.9, absf(s * 2.0 - 1.0))
			var d := 0.026 + 0.017 * (1.0 - e * e) + 0.006 * g(t - 0.5, 0.18) * g(a, 0.5)
			row.append(M.leg_point(side, y, a, d))
			uvr.append(Vector2(s, pow(e, 6.0)))
		rows.append(row)
		uvs.append(uvr)
	var c := M.leg_center(side, 0.63) - Vector3(0, 0, 0.03)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, false, uvs)


# Little gold wings at each ankle's outside (whimsy): three feathers fanning back and up.
static func _boot_wings(b, side: float) -> void:
	var root := M.leg_point(side, 0.175, PI * 0.5, 0.024) + Vector3(0, 0, -0.012)
	var out := Vector3(side, 0, 0)
	for k in 3:
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		var ang := lerpf(0.55, 1.25, k / 2.0)
		var dir := Vector3(0.0, sin(ang), -cos(ang)).normalized()
		var len: float = [0.075, 0.066, 0.05][k]
		var path := K.spline([root, root + dir * len * 0.5 + out * 0.006, root + dir * len + Vector3(0, 0.012, -0.01) + out * 0.004], 7)
		b.sweep(path, out, 8, func(i: int, j: int) -> Vector2:
			var t := float(i) / 7.0
			var w := 0.0105 * sin(PI * clampf(t * 0.9 + 0.1, 0.0, 1.0)) * (1.0 - 0.3 * t) + 0.001
			var a := TAU * j / 8.0
			return Vector2(cos(a) * w, sin(a) * 0.0028), true)


# ---------------- the cape and the tabard's flap (bone-driven: knight_cape.gd) ----------------

# The cape's skinning: MF's rule where it lies on his back, the cape's helper bones (written as their stand-ins) from
# the small of his back down, left and right halves blending across the middle.
static func _cape_w(p: Vector3) -> Dictionary:
	var t := smoothstep(1.6, 1.3, p.y)
	var out := {}
	if t < 1.0:
		var w := M.body_weights(p)
		for k in w:
			out[k] = float(w[k]) * (1.0 - t)
	if t > 0.0:
		var l := smoothstep(-0.1, 0.1, p.x)
		out[Sway.STANDINS[0]] = out.get(Sway.STANDINS[0], 0.0) + t * l
		out[Sway.STANDINS[1]] = out.get(Sway.STANDINS[1], 0.0) + t * (1.0 - l)
	return M._top4(out)


# The flap's skinning: the body under the belt, then each piece of the chain's bone (Sway.TABARD_FOLDS), with a short
# blend at each fold so it bends there like cloth, not a hinge.
static func _flap_w(p: Vector3) -> Dictionary:
	var t := smoothstep(1.17, 1.05, p.y)
	var f1: float = Sway.TABARD_FOLDS[1].y
	var f2: float = Sway.TABARD_FOLDS[2].y
	var mid := smoothstep(f1 + 0.03, f1 - 0.03, p.y)
	var lo := smoothstep(f2 + 0.03, f2 - 0.03, p.y)
	var out := {}
	if t < 1.0:
		var w := M.body_weights(p)
		for k in w:
			out[k] = float(w[k]) * (1.0 - t)
	if t > 0.0:
		var sw := [t * (1.0 - mid), t * mid * (1.0 - lo), t * lo]
		for c in 3:
			if sw[c] > 0.0:
				var n: String = Sway.STANDINS[Sway.TABARD_BONE + c]
				out[n] = out.get(n, 0.0) + sw[c]
	return M._top4(out)


const CAPE_NX := 23
const CAPE_NY := 34
static func _cape_halfw(y: float) -> float:
	return lerpf(0.118, 0.275, smoothstep(1.86, 0.75, y))


# A point of the cape: u across (-1 his right .. 1 his left), v down (0 its top .. 1 the hem).
static func _cape_pt(u: float, v: float) -> Vector3:
	var fold := sin(u * PI * 2.25 + 0.5)
	var hem := Sway.CAPE_HEM + 0.035 * u * u + 0.012 * fold
	var y := lerpf(Sway.CAPE_TOP, hem, v)
	var x := u * _cape_halfw(y)
	# lying on his back (over the breastplate), then hanging free in a gentle curve round him
	var on := M.torso_out(y, M.back_a(y, x), 0.031, 1.0)
	var free := Vector3(x, y, Sway.cape_z(y) + 0.075 * u * u + 0.016 * fold * smoothstep(1.45, 0.75, y))
	return on.lerp(free, smoothstep(1.62, 1.3, y))


static func _cloth_mesh() -> ArrayMesh:
	if _cache.has("cloth"):
		return _cache["cloth"]
	var b := K.Bag.new()
	# the cape
	b.use(_cape_w)
	b.group()
	b.paint(Color(1, 1, 1), P_CAPE)
	var rows := []
	var uvs := []
	for i in CAPE_NY:
		var v := pow(float(i) / (CAPE_NY - 1), 0.9)
		var row := []
		var uvr := []
		for j in CAPE_NX:
			var u := -1.0 + 2.0 * j / (CAPE_NX - 1)
			row.append(_cape_pt(u, v))
			uvr.append(Vector2(u, v))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3(0, 0, -1), false, uvs)
	# gold clasps at its top corners
	for s: float in [-1.0, 1.0]:
		var c := _cape_pt(s * 0.93, 0.02)
		var n := (c - Vector3(c.x * 0.5, c.y, 0.0)).normalized()
		b.use(M.rule())
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		_boss(b, c + n * 0.002, n, 0.017, 0.007, 14)
		b.use(_cape_w)
	# the tabard's flap: from under the belt over the fauld, then hanging free to a point
	b.use(_flap_w)
	b.group()
	b.paint(Color(1, 1, 1), P_IVORY)
	rows = []
	uvs = []
	var ny := 20
	for i in ny:
		var v := float(i) / (ny - 1)
		var row := []
		var uvr := []
		for j in 11:
			var u := -1.0 + 2.0 * j / 10.0
			var y_hem := Sway.TABARD_HEM - 0.045 * (1.0 - absf(u))
			var y := lerpf(1.29, y_hem, v)
			var w := lerpf(0.088, 0.112, smoothstep(1.29, 0.8, y))
			var x := u * w
			var on := M.torso_out(y, M.front_a(y, x), 0.062 + 0.004 * smoothstep(1.2, 1.08, y), 1.0)
			var z_free := M.torso_out(1.075, M.front_a(1.075, 0.0), 0.066, 1.0).z - 0.012 * u * u
			var free := Vector3(x, y, z_free)
			row.append(on.lerp(free, smoothstep(1.1, 1.02, y)))
			uvr.append(Vector2(u, TABARD_TOP - 1.27 + (1.29 - y)))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1), false, uvs)
	_cache["cloth"] = b.commit()
	return _cache["cloth"]


# ---------------- the helmet ----------------

# Its outer surface is a direction function round HC (a rounded, slightly boxy dome, the jaw guards and chin bar
# standing clear of his jaw), with one opening for the face (a window from the visor's brow to the chin bar) and one for
# the neck. The shell is a grid of columns, each running from the face window's edge over the helmet to the neck's
# edge by way of a loop round the helmet (_helm_mid) that keeps the two apart; an inner sheet (the padded lining) and a
# rolled rim round each opening give it thickness.
const HC := Vector3(0.0, 2.11, 0.008)
const HRX := 0.158
const HRY_UP := 0.198
const HRY_LO := 0.195
const HRZ_F := 0.19
const HRZ_B := 0.17
const HEXP := 2.3
const HTHICK := 0.0105
const HELM_COLS := 56
const BAND_Y := 2.222            # the gold band round the dome (above the visor's slits)
const WIN_C := Vector2(0.0, 2.062)


static func _helm_base(d: Vector3) -> float:
	var ry := HRY_UP if d.y > 0.0 else HRY_LO
	var rz := HRZ_F if d.z > 0.0 else HRZ_B
	if d.z > 0.0 and d.y < 0.0:
		rz += 0.024 * smoothstep(0.0, 0.75, -d.y)
	# (narrowing toward the jaw and the nape, so it reads as a helm, not a round bowl; peaked a little on top)
	var rx := HRX * (1.0 - 0.12 * smoothstep(0.0, 0.85, -d.y))
	var s := pow(absf(d.x) / rx, HEXP) + pow(absf(d.y) / ry, HEXP) + pow(absf(d.z) / rz, HEXP)
	return pow(s, -1.0 / HEXP) + 0.008 * g(d.x, 0.12) * smoothstep(0.15, 0.75, d.y) + 0.012 * pow(maxf(d.y, 0.0), 5.0)


# The visor's brow over the face window at x: a V down to the bridge of his nose (stern brows, a friendly face).
static func _brow(x: float) -> float:
	return 2.134 + 0.032 * smoothstep(0.0, 0.075, absf(x))


# (There was a raised visor band over the brow here: its V-shaped edges ran across the shell's rows and came out as a
# crumpled ripple in every face render. The visor reads from the slits and the gold rim alone.)
static func _helm_r(d: Vector3) -> float:
	return _helm_base(d)


static func _helm_pt(d: Vector3, inset := 0.0) -> Vector3:
	var dn := d.normalized()
	return HC + dn * (_helm_r(dn) - inset)


static func _smax(a: float, b2: float, k: float) -> float:
	var h := maxf(k - absf(a - b2), 0.0) / k
	return maxf(a, b2) + h * h * k * 0.25


# The face window (as seen from in front): < 0 inside.
static func _win(x: float, y: float) -> float:
	var side := absf(x) - (0.09 - 0.024 * smoothstep(2.09, 1.99, y))
	var top := y - _brow(x)
	var bottom := (1.979 + 0.016 * smoothstep(0.01, 0.065, absf(x))) - y
	return _smax(_smax(side, top, 0.02), bottom, 0.026)


# The neck opening's edge height by the direction round him (cf: 1 his front, -1 his back): low under the chin bar,
# lower at the jaw guards than behind.
static func _neck_y(cf: float) -> float:
	return 1.975 - 0.021 * maxf(cf, 0.0) + 0.026 * maxf(-cf, 0.0)


# Where the surface is in the horizontal direction h at height y (bisection).
static func _helm_at_y(h: Vector3, y: float) -> Vector3:
	var lo := 0.0
	var hi := 0.4
	for k in 40:
		var mid := (lo + hi) * 0.5
		var p := Vector3(HC.x + h.x * mid, y, HC.z + h.z * mid)
		if (p - HC).length() < _helm_r((p - HC).normalized()):
			lo = mid
		else:
			hi = mid
	return Vector3(HC.x + h.x * lo, y, HC.z + h.z * lo)


# The face window's edge along ray psi (0 up, PI / 2 his left) from its middle, on the helmet's surface.
static func _face_edge(psi: float) -> Vector3:
	var dir := Vector2(sin(psi), cos(psi))
	var lo := 0.0
	var hi := 0.3
	for k in 40:
		var mid := (lo + hi) * 0.5
		var q := WIN_C + dir * mid
		if _win(q.x, q.y) < 0.0:
			lo = mid
		else:
			hi = mid
	var q2 := WIN_C + dir * lo
	var zl := HC.z
	var zh := HC.z + 0.4
	for k in 40:
		var zm := (zl + zh) * 0.5
		var p := Vector3(q2.x, q2.y, zm)
		if (p - HC).length() < _helm_r((p - HC).normalized()):
			zl = zm
		else:
			zh = zm
	return Vector3(q2.x, q2.y, zl)


# The neck opening's edge on the column psi (0 behind him, PI / 2 his left, PI in front).
static func _neck_edge(psi: float) -> Vector3:
	var h := Vector3(sin(psi), 0.0, -cos(psi))
	return _helm_at_y(h, _neck_y(-cos(psi)))


# The loop between the openings on column psi: over the dome behind his crown, round past his ears, along the chin bar.
static func _helm_mid(psi: float) -> Vector3:
	var u := Vector3(0.0, 0.67, -0.74).normalized()
	return u * cos(psi) + Vector3(sin(psi), 0.0, 0.0)


static func _slerp(a: Vector3, b2: Vector3, t: float) -> Vector3:
	return a.slerp(b2, t)


# The direction of the shell at column psi, t from the face window's edge (0) over the helmet to the neck's (1).
static func _helm_dir(f: Vector3, m: Vector3, n: Vector3, t: float) -> Vector3:
	if t < 0.55:
		return _slerp(f, m, t / 0.55)
	return _slerp(m, n, (t - 0.55) / 0.45)


static func _helm_mesh() -> ArrayMesh:
	if _cache.has("helm"):
		return _cache["helm"]
	var b := K.Bag.new()
	b.use(["head"])
	var pts := PackedVector3Array()
	var fs := []
	var ms := []
	var ns := []
	for j in HELM_COLS:
		var psi := TAU * j / HELM_COLS
		fs.append((_face_edge(psi) - HC).normalized())
		ms.append(_helm_mid(psi))
		ns.append((_neck_edge(psi) - HC).normalized())
	var nrow := 29
	var dirs := []
	for i in nrow:
		var t := float(i) / (nrow - 1)
		var row := []
		for j in HELM_COLS:
			row.append(_helm_dir(fs[j], ms[j], ns[j], t))
		dirs.append(row)
	# the outer shell
	b.group()
	b.paint(Color(1, 1, 1), P_HELM)
	var rows := []
	for row in dirs:
		var r := []
		for d: Vector3 in row:
			var p := _helm_pt(d)
			r.append(p)
			pts.append(p)
		rows.append(r)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - HC, true)
	# the lining
	b.group()
	b.paint(Color(1, 1, 1), P_LINING)
	# (every other row: it is only seen past his cheeks)
	rows = []
	for i in range(0, nrow, 2):
		var r := []
		for d: Vector3 in dirs[i]:
			r.append(_helm_pt(d, HTHICK))
		rows.append(r)
	b.grid(rows, func(p: Vector3) -> Vector3: return HC - p, true)
	# the rims: gold round the face, steel round the neck
	for e in 2:
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD if e == 0 else P_STEEL)
		var path := []
		for j in HELM_COLS:
			var d: Vector3 = (fs if e == 0 else ns)[j]
			path.append(_helm_pt(d, HTHICK * 0.5))
		_loop_tube(b, path, func(p: Vector3) -> Vector3: return p - HC, 7, HTHICK * 0.72 + (0.0012 if e == 0 else 0.0))
	# the crest: a fin from the band over the top to the back, gold along its edge
	b.group()
	b.paint(Color(1, 1, 1), P_CREST)
	var crest := []
	var c0 := asin(clampf((BAND_Y + 0.006 - HC.y) / 0.2, -1.0, 1.0))
	for k in 24:
		var th := lerpf(c0, 2.55, float(k) / 23.0)
		crest.append(_helm_pt(Vector3(0.0, sin(th), cos(th)), 0.003))
	b.sweep(crest, Vector3(0.0, sin(c0), cos(c0)), 10, func(i: int, j: int) -> Vector2:
		var s := float(i) / 23.0
		var h := 0.004 + 0.03 * pow(sin(PI * clampf(s * 1.08, 0.0, 1.0)), 0.6) * (1.0 - 0.35 * s)
		var a := TAU * j / 10.0
		var up := 0.5 + 0.5 * sin(a)
		return Vector2(cos(a) * lerpf(0.0068, 0.0032, up), up * h), true)
	for p: Vector3 in crest:
		pts.append(p + (p - HC).normalized() * 0.03)
	# the gold band round the dome, with rivets
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var band := []
	for k in 56:
		var ph := TAU * k / 56.0
		band.append(_helm_at_y(Vector3(sin(ph), 0.0, cos(ph)), BAND_Y))
	_loop_sweep(b, band, func(p: Vector3) -> Vector3: return p - HC, 8, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / 8.0
		return Vector2(cos(a) * 0.0085, sin(a) * 0.0024 + 0.0026))
	for k in 14:
		var ph := TAU * (k + 0.5) / 14.0
		var p := _helm_at_y(Vector3(sin(ph), 0.0, cos(ph)), BAND_Y)
		var n := (p - HC).normalized()
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		b.blob(p + n * 0.0062, 4, 8, func(d: Vector3) -> Vector3: return d * 0.0034)
	# the little gold crown points standing up off the band
	for k in 6:
		var ph: float = [0.62, 1.5, 2.4, -0.62, -1.5, -2.4][k]
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		_crown_point(b, ph, pts)
	# the bosses the little wings stand on
	for s: float in [-1.0, 1.0]:
		var d := Vector3(s, 0.1, -0.06).normalized()
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		_boss(b, _helm_pt(d), d, 0.022, 0.009, 16)
	_cache["helm_pts"] = pts
	_cache["helm"] = b.commit()
	return _cache["helm"]


# One crown point: a gold leaf-shaped spike rising from the band at angle ph round him, leaning out a little.
static func _crown_point(b, ph: float, pts: PackedVector3Array) -> void:
	var h := Vector3(sin(ph), 0.0, cos(ph))
	var base := _helm_at_y(h, BAND_Y + 0.008)
	var n := (base - HC).normalized()
	var up := (Vector3.UP - n * n.y).normalized()
	var side := n.cross(up).normalized()
	var outline := [[-1.0, 0.0], [-0.95, 0.35], [-0.45, 0.7], [0.0, 1.0], [0.45, 0.7], [0.95, 0.35], [1.0, 0.0]]
	var hw := 0.0125
	var ht := 0.042
	var front := []
	var back := []
	for o in outline:
		var t: float = o[1]
		var p: Vector3 = base + side * float(o[0]) * hw * (1.0 - 0.15 * t) + up * t * ht + n * (0.004 + 0.012 * t * t)
		front.append(b.add(p + n * 0.0025))
		back.append(b.add(p - n * 0.0025))
		pts.append(p)
	var c: int = b.add(base + up * ht * 0.4 + n * 0.0085)
	for k in front.size() - 1:
		b.tri(c, front[k], front[k + 1], n)
		b.tri(front[k], back[k], back[k + 1], (b.v[front[k]] + b.v[front[k + 1]]) * 0.5 - (base + up * ht * 0.4))
		b.tri(front[k], back[k + 1], front[k + 1], (b.v[front[k]] + b.v[front[k + 1]]) * 0.5 - (base + up * ht * 0.4))


# The helmet's little wings: five feathers each side, fanning up and back from the gold bosses.
static func _plume_mesh() -> ArrayMesh:
	if _cache.has("plume"):
		return _cache["plume"]
	var b := K.Bag.new()
	b.use(["head"])
	for s: float in [-1.0, 1.0]:
		var d := Vector3(s, 0.1, -0.06).normalized()
		var c := _helm_pt(d) + d * 0.006
		for k in 5:
			var ang := lerpf(0.18, 1.35, k / 4.0)
			var dir := (Vector3(0.0, cos(ang), -sin(ang)) + d * 0.38).normalized()
			var len: float = [0.115, 0.135, 0.14, 0.125, 0.095][k]
			_feather(b, c + d * 0.0025 * k, dir, d, len, 0.03, 2.0, K.hash1(k * 3.3 + s * 7.0),
					func(p: Vector3) -> Vector3: return p)
	_cache["plume"] = b.commit()
	return _cache["plume"]


# ---------------- the bare head's circlet (knight_bare.gd) ----------------

static func _circlet_pt(ph: float) -> Vector3:
	var want := lerpf(2.168, 2.128, (1.0 - cos(ph)) * 0.5)
	var lo := -0.4
	var hi := 1.2
	var p := Vector3.ZERO
	for k in 30:
		var e := (lo + hi) * 0.5
		var q := Vector3(sin(ph) * cos(e), sin(e), cos(ph) * cos(e))
		p = H._over(q, 0.0035)
		if p.y < want:
			lo = e
		else:
			hi = e
	return p


static func _circlet_mesh() -> ArrayMesh:
	if _cache.has("circlet"):
		return _cache["circlet"]
	var b := K.Bag.new()
	b.use(["head"])
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var path := []
	for k in 48:
		path.append(_circlet_pt(TAU * k / 48.0))
	_loop_tube(b, path, func(p: Vector3) -> Vector3: return p - H.HEAD_C, 8, 0.0042)
	var c := _circlet_pt(0.0)
	var n := (c - H.HEAD_C).normalized()
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	_rays(b, c + n * 0.002, n, 0.011, 0.024, 12, 0.0042, 0.0035)
	b.group()
	b.paint(Color(1, 1, 1), P_SUN)
	_boss(b, c + n * 0.002, n, 0.0125, 0.0055, 16)
	_cache["circlet"] = b.commit()
	return _cache["circlet"]


# ---------------- wings ----------------

const WING_ROOT := Vector3(0.085, 1.71, -0.17)
const WING_SCALE := 1.22
# the wing's bones in its own plane (x out from his back, y up): shoulder, elbow, wrist (its highest point), hand
const W_ELBOW := Vector2(0.17, 0.3)
const W_WRIST := Vector2(0.36, 0.57)
const W_HAND := Vector2(0.53, 0.47)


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
		mi.material_override = wing_material()
		wing.add_child(mi)
	return n


static func wing_material() -> ShaderMaterial:
	return K.material("knight_wing", WING_SHADER, {"main_col": Color("#fffefa"), "tip_col": Color("#f3e3b8"),
			"shade_col": Color("#e3dccf"), "gold_col": Color(PALETTE["gold"])})


# One feather: a vane round a quill from `root` along `dir`, its face toward `nrm`, rounded at the tip by the shader,
# cupped a little. UV = (across -1..1, along 0..1); UV2 = (seed, length); part = its kind (0 primary, 1 secondary,
# 2 covert, 3 small). `warp` places each point (the wing's curl and scale).
static func _feather(b, root: Vector3, dir: Vector3, nrm: Vector3, len: float, wid: float, kind: float, seed: float, warp: Callable, outer := 1.0) -> void:
	b.group()
	b.paint(Color(1, 1, 1), kind)
	var perp := nrm.cross(dir).normalized()
	var n := 9
	var idx := []
	for i in n:
		var u := pow(float(i) / (n - 1), 0.75)
		var c := root + dir * len * u + perp * len * 0.05 * u * u
		var w := wid * (0.45 + 0.55 * smoothstep(0.0, 0.25, u)) * lerpf(1.0, 0.85, smoothstep(0.7, 1.0, u))
		var row := []
		for v in [-1.0, 0.0, 1.0]:
			var ww: float = w * (outer if v > 0.0 else 1.0)
			var cup := 0.004 * len * (1.0 - absf(v))
			row.append(b.add(warp.call(c + perp * ww * v - nrm * cup), Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in n - 1:
		for j in 2:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], nrm)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], nrm)


# The wing curls back toward its tip and its outer edge.
static func _wing_warp(p: Vector3) -> Vector3:
	var out := absf(p.x)
	return Vector3(p.x, p.y, p.z - 0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out) * WING_SCALE


static func _edge(t: float) -> Vector2:
	var pts := [Vector2.ZERO, W_ELBOW, W_WRIST, W_HAND]
	var f := t * 3.0
	var i := mini(int(f), 2)
	return (pts[i] as Vector2).lerp(pts[i + 1], f - i)


static func _wfeather(b, side: float, root: Vector2, a: float, len: float, wid: float, z: float, kind: float, seed: float, outer := 1.0) -> void:
	_feather(b, Vector3(root.x * side, root.y, z), Vector3(cos(a) * side, sin(a), 0.0), Vector3(0, 0, 1), len, wid, kind, seed,
			_wing_warp, outer)


static func _wing_mesh(side: float) -> ArrayMesh:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(["chest"])
	# primaries: nine long flight feathers from the hand, fanning down and out
	for i in 9:
		var t := float(i) / 8.0
		_wfeather(b, side, W_WRIST.lerp(W_HAND, t), lerpf(-1.5, -0.98, t), lerpf(0.96, 1.1, t) - 0.12 * t * t, 0.105, 0.004 * i, 0.0,
				K.hash1(i + 0.5), 0.6)
	# secondaries: ten from the arm, shorter toward his back
	for i in 10:
		var t := float(i) / 9.0
		_wfeather(b, side, W_WRIST.lerp(Vector2(0.02, 0.05), t), lerpf(-1.5, -1.66, t), lerpf(0.94, 0.6, t), 0.115,
				-0.006 - 0.002 * i, 1.0, K.hash1(i + 20.5), 0.85)
	# coverts: three scalloped rows over the roots, front and back, gold-streaked
	for face in [-1.0, 1.0]:
		var rows := [[0.42, 0.095, 12, 0.26], [0.26, 0.09, 11, 0.14], [0.14, 0.075, 10, 0.05]]
		for r in rows.size():
			var cnt: int = rows[r][2]
			for i in cnt:
				var t := (float(i) + 0.5 * (r % 2)) / cnt
				var e := _edge(t * 0.98 + 0.02)
				_wfeather(b, side, e + Vector2(0, -float(rows[r][3]) * 0.6 - 0.01), lerpf(-1.62, -1.3, t), float(rows[r][0]) * lerpf(0.85, 1.0, t),
						rows[r][1], -(0.018 + 0.012 * r + 0.0008 * i) * face, 2.0, K.hash1(i * 7.3 + r * 31.0 + face), 0.9)
	# the leading edge: small soft feathers along the wing's bones
	for face in [-1.0, 1.0]:
		for i in 14:
			var t := float(i) / 13.0
			_wfeather(b, side, _edge(t) + Vector2(0, 0.02), lerpf(-1.75, -1.2, t) + 0.25, 0.1, 0.05, -0.045 * face, 3.0,
					K.hash1(i * 3.7 + face * 9.0), 1.0)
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
	// the round tip (the mesh ends square)
	float tip = sqrt(max(0.0, 1.0 - pow(max(u - 0.72, 0.0) / 0.28, 2.0)));
	float av = abs(v) / max(tip, 0.001);
	float edge = 0.95 - 0.06 * vn(vec2(u * 24.0 * len + seed * 50.0, sign(v) * 3.0));
	if (av > edge) { discard; }
	float barbs = 0.5 + 0.5 * sin((u * len - av * 0.03) * 700.0);
	barbs = mix(barbs, 0.5, smoothstep(0.15, 0.6, fwidth(u * len * 700.0) / 6.2832));
	vec3 col = mix(main_col, tip_col, smoothstep(0.6, 1.0, u) * 0.5);
	col *= 0.96 + 0.04 * barbs;
	col = mix(col, shade_col, (1.0 - smoothstep(0.0, 0.35, u)) * 0.45);
	col = mix(col, shade_col, smoothstep(0.55, 0.9, av) * 0.25);
	col = mix(col, shade_col * 0.9, smoothstep(0.8, 0.95, av) * 0.35);
	col *= 0.97 + 0.05 * h1(seed * 29.0);
	float quill = 1.0 - smoothstep(0.02, 0.06 * (1.0 - u * 0.7), av);
	col = mix(col, vec3(0.97, 0.93, 0.82), quill * 0.8);
	// gold: a gilded edge round each covert's tip (heraldic, a holy knight's), streaks down some secondaries
	float gold = 0.0;
	if (kind > 1.5 && kind < 2.5) {
		gold = smoothstep(0.62, 0.86, av) * smoothstep(0.45, 0.8, u) * step(0.25, h1(seed * 17.0));
	} else if (kind > 0.5 && kind < 1.5 && h1(seed * 5.0) > 0.45) {
		gold = (1.0 - smoothstep(0.03, 0.09, av)) * smoothstep(0.1, 0.3, u) * (1.0 - smoothstep(0.45, 0.65, u));
	}
	float glit = step(0.72, hv(floor(vec2(u * len * 320.0, v * 14.0)) + seed * 91.0));
	col = mix(col, gold_col * (0.85 + 0.4 * glit), gold * 0.85);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.85, 0.32, gold);
	METALLIC = gold * 0.5;
	SPECULAR = 0.3;
	EMISSION = pow(gold_col, vec3(2.2)) * gold * glit * 0.3;
	BACKLIGHT = vec3(0.3, 0.29, 0.27);
}
"""


# ---------------- the material ----------------

static func material(two_sided: bool) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	return K.material("tall_knight" + ("2" if two_sided else ""), ("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + SHADER, params)


const SHADER := """
uniform vec3 steel_col; uniform vec3 steel_dark_col; uniform vec3 gold_col; uniform vec3 gold_light_col;
uniform vec3 ivory_col; uniform vec3 sky_col; uniform vec3 sun_col;
uniform vec3 cape_col; uniform vec3 cape_dark_col; uniform vec3 leather_col; uniform vec3 leather_dark_col;
uniform vec3 quilt_col; uniform vec3 quilt_dark_col; uniform vec3 lining_col;
uniform vec3 rose_col; uniform vec3 rose_dark_col; uniform vec3 leaf_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
}

float hv(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hv(i), hv(i + vec2(1, 0)), f.x), mix(hv(i + vec2(0, 1)), hv(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return 0.5 * vn(p) + 0.3 * vn(p * 2.1 + 3.1) + 0.2 * vn(p * 4.3 + 7.7); }
bool is(float id) { return abs(part - id) < 0.5; }

// a sun: a disc and rays round c (in some flat 2D frame), r the disc's radius; 1 inside
float sun(vec2 q, float r) {
	float d = length(q);
	float a = atan(q.y, q.x);
	float rays = r * (1.45 + 0.55 * step(0.5, fract(a * 16.0 / 6.2832 + 0.25)));
	float ray = 1.0 - smoothstep(0.0, 0.004, d - mix(r, rays, pow(abs(cos(a * 8.0)), 6.0)));
	return max(1.0 - smoothstep(r - 0.002, r + 0.002, d), ray * step(r * 0.9, d));
}

// a little four-pointed star at q (size s)
float star4(vec2 q, float s) {
	q = abs(q) / s;
	return 1.0 - smoothstep(0.0, 0.08, q.x * q.y * 6.0 + max(q.x, q.y) * 0.35 - 0.3);
}

void fragment() {
	vec3 col = steel_col;
	float rough = 0.6;
	float metal = 0.0;
	float spec = 0.4;
	float shine = 0.0;            // the fake mirror (polished metal, so it gleams under any sky)
	vec3 emit = vec3(0.0);
	vec3 n_off = vec3(0.0);       // a bump, in view space
	bool steel = is(1.0) || is(6.0) || is(7.0) || is(15.0) || is(14.0);

	if (is(0.0)) {
		// the gambeson: quilted diamonds, stitched, padded between the seams
		vec2 q = vec2(rp.x + rp.y, rp.y - rp.x) / 0.042;
		vec2 f = abs(fract(q) - 0.5);
		float seam = 1.0 - smoothstep(0.0, 0.06, min(f.x, f.y));
		float pad = smoothstep(0.5, 0.0, max(f.x, f.y));
		col = mix(quilt_dark_col, quilt_col, 0.55 + 0.45 * pad);
		col = mix(col, quilt_dark_col * 0.8, seam * 0.7);
		float stitch = seam * step(0.5, fract((q.x + q.y) * 3.0));
		col = mix(col, vec3(0.85, 0.72, 0.45), stitch * 0.35);
		col *= 0.94 + 0.08 * fbm(rp.xy * 90.0);
		rough = 0.85;
		spec = 0.25;
	} else if (is(2.0)) {
		col = gold_col * (0.92 + 0.1 * fbm(rp.xy * 60.0 + rp.z * 30.0));
		rough = 0.28;
		metal = 0.55;
		shine = 0.55;
	} else if (is(3.0)) {
		// leather: grain, darker edges, a row of stitches along each edge
		col = leather_col * (0.85 + 0.2 * fbm(vec2(UV.x * 60.0, UV.y * 6.0)));
		col = mix(col, leather_dark_col, smoothstep(0.75, 1.0, abs(UV.y * 2.0 - 1.0)) * 0.6);
		float st = step(0.55, fract(UV.x * 90.0)) * (1.0 - smoothstep(0.0, 0.07, abs(abs(UV.y * 2.0 - 1.0) - 0.62)));
		col = mix(col, vec3(0.86, 0.75, 0.55), st * 0.6);
		rough = 0.62;
		spec = 0.32;
	} else if (is(4.0)) {
		// the tabard: ivory linen, a gold border, a sky-blue stripe down the middle
		float u = UV.x;
		col = ivory_col * (0.95 + 0.05 * vn(vec2(u * 40.0, UV.y * 200.0)));
		float stripe = 1.0 - smoothstep(0.24, 0.27, abs(u));
		col = mix(col, sky_col, stripe);
		float border = smoothstep(0.8, 0.84, abs(u));
		// (the flap's pointed hem, knight_cape.gd TABARD_HEM 0.76, 4.5 cm lower in the middle)
		float hem = (1.0 - smoothstep(0.785, 0.795, rp.y + 0.045 * (1.0 - abs(u)))) * step(rp.y, 1.25);
		float b2 = max(border, hem);
		col = mix(col, gold_col, b2);
		// a fine gold line inside the border
		col = mix(col, gold_col, (1.0 - smoothstep(0.0, 0.012, abs(abs(u) - 0.72))) * 0.8);
		metal = b2 * 0.5;
		rough = mix(0.78, 0.3, b2);
		shine = b2 * 0.4;
		spec = 0.3;
	} else if (is(5.0)) {
		// the cape: red wool, a gold border down its sides and round its hem, a gold sun on its back and a few stars
		float u = UV.x;
		float weave = vn(vec2(rp.x * 700.0, rp.y * 160.0)) * 0.5 + vn(vec2(rp.x * 160.0, rp.y * 700.0)) * 0.5;
		col = cape_col * (0.9 + 0.12 * weave) * (0.92 + 0.1 * fbm(rp.xy * 14.0));
		float border = max(smoothstep(0.9, 0.93, abs(u)), smoothstep(0.935, 0.955, UV.y));
		float line = (1.0 - smoothstep(0.0, 0.006, abs(abs(u) - 0.86))) * step(UV.y, 0.92);
		line = max(line, (1.0 - smoothstep(0.0, 0.004, abs(UV.y - 0.905))) * step(abs(u), 0.86));
		vec2 q = vec2(rp.x, rp.y - 1.2);
		float s = sun(q, 0.05);
		float stars = 0.0;
		for (int k = 0; k < 6; k++) {
			float fk = float(k);
			vec2 c = vec2(sin(fk * 2.4 + 0.6) * 0.15, 1.2 + cos(fk * 1.7) * 0.28 - 0.04 * fk);
			stars = max(stars, star4(q + vec2(0.0, 1.2) - c, 0.02));
		}
		float gold = max(max(border, line * 0.9), max(s, stars * 0.9));
		vec3 inside = cape_dark_col * (0.95 + 0.1 * weave);
		col = FRONT_FACING ? col : inside;
		gold *= FRONT_FACING ? 1.0 : border;
		col = mix(col, gold_col * (0.9 + 0.1 * weave), gold);
		rough = mix(0.88, 0.35, gold);
		metal = gold * 0.5;
		shine = gold * 0.35;
		spec = 0.25;
	} else if (is(8.0)) {
		// the helmet's padded lining
		vec2 q = vec2(atan(rp.x, rp.z - 0.0) * 6.0, rp.y * 40.0);
		float pad = smoothstep(0.5, 0.0, abs(fract(q.x) - 0.5));
		col = lining_col * (0.6 + 0.4 * pad);
		rough = 0.9;
		spec = 0.15;
	} else if (is(9.0)) {
		// gauntleted hands: steel plates over the back (lames across it), leather palm and finger fronts
		float top = smoothstep(1.8195, 1.8235, rp.y);
		float lames = smoothstep(0.0, 0.002, abs(fract(abs(rp.x) / 0.019) - 0.5) - 0.44);
		vec3 st = mix(steel_dark_col, steel_col, 0.35 + 0.65 * lames);
		col = mix(leather_col * (0.8 + 0.2 * fbm(rp.xz * 200.0)), st, top);
		rough = mix(0.6, 0.3, top);
		metal = top * 0.55;
		shine = top * 0.4;
	} else if (is(10.0)) {
		col = sun_col;
		emit = sun_col * 1.6;
		metal = 0.3;
		rough = 0.3;
	} else if (is(11.0)) {
		float base = 1.0 - vcol.r;
		col = mix(rose_col, rose_dark_col, 0.25 + 0.5 * base) * (0.92 + 0.1 * vn(rp.xy * 900.0));
		rough = 0.55;
		spec = 0.35;
	} else if (is(12.0)) {
		col = leaf_col * (0.85 + 0.2 * vn(rp.xy * 600.0));
		rough = 0.55;
	} else if (is(13.0)) {
		// the buckle's enamel: sky blue, a white stripe down the middle, a gold star
		col = mix(sky_col, vec3(0.97, 0.96, 0.92), 1.0 - smoothstep(0.17, 0.21, abs(UV.x)));
		col = mix(col, gold_col, star4(UV * vec2(0.04, 0.031), 0.013));
		rough = 0.18;
		spec = 0.6;
		shine = 0.2;
	}
	if (steel) {
		// polished plate: a cool blue-white, a soft sheen across each plate, darker where plates lap
		col = steel_col * (0.92 + 0.08 * fbm(rp.xy * 40.0 + rp.z * 20.0));
		// a polished curve: bright where it faces you, falling to blue-grey round its turn (so plate reads as plate)
		float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		col = mix(steel_dark_col, col, 0.35 + 0.65 * pow(facing, 0.6));
		rough = 0.24;
		metal = 0.62;
		shine = 0.75;
		if (is(6.0)) {
			// lames: gold along their edges (UV.y near 1), a shadow line just inside it
			float rim = smoothstep(0.82, 0.9, UV.y);
			col = mix(col, steel_dark_col, (1.0 - smoothstep(0.0, 0.05, abs(UV.y - 0.76))) * 0.5);
			col = mix(col, gold_col, rim);
		}
		if (is(15.0)) {
			col = mix(col, gold_col, 1.0 - smoothstep(0.1, 0.16, abs(UV.x - 0.25)));
		}
		if (is(14.0)) {
			// sabatons: a gold toe cap and a gold instep band
			float toe = smoothstep(0.128, 0.14, rp.z);
			float band = (1.0 - smoothstep(0.016, 0.022, abs(rp.z - 0.035))) * step(0.045, rp.y);
			col = mix(col, gold_col, max(toe, band));
		}
		if (is(7.0)) {
			// the visor's slits: four up the brow each side of the middle (dark, a lit lower lip)
			float bx = abs(rp.x);
			float by = 2.134 + 0.032 * smoothstep(0.0, 0.075, bx);
			float slot = 0.0;
			for (int k = 0; k < 3; k++) {
				float sx = 0.022 + 0.026 * float(k);
				float y0 = by + 0.016;
				float y1 = y0 + 0.042 - 0.008 * float(k);
				float d = max(abs(bx - sx) - 0.0034, max(y0 - rp.y, rp.y - y1));
				slot = max(slot, 1.0 - smoothstep(-0.0004, 0.0008, d));
			}
			slot *= step(0.1, rp.z);
			col = mix(col, vec3(0.05, 0.06, 0.08), slot);
			shine *= 1.0 - slot;
			// a fine engraved line just inside the band and round the face
		}
	}
	// the fake mirror: what a polished surface would show of a bright sky above and the ground below
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sky = smoothstep(-0.2, 0.5, r.y);
	vec3 env = mix(vec3(0.3, 0.28, 0.26), vec3(0.95, 0.97, 1.0), sky);
	env += vec3(1.0, 0.98, 0.9) * 0.5 * exp(-pow(abs((r.y - 0.08) / 0.07), 2.0));
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = pow(emit, vec3(2.2)) + pow(max(col * env, vec3(0.0)), vec3(2.2)) * shine * 0.22;
	BACKLIGHT = is(5.0) || is(4.0) ? vec3(0.25, 0.08, 0.06) : vec3(0.0);
}
"""
