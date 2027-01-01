# The Veiled Warden angel (Dec 9, Ted's pick A60 with A48's orb and wings: "Veiled Warden A60 using #002055 or #001944
# ... for the current blue parts, and I'd like him to have a matching orb, similar to the original model, with just the
# hood (no halo)"; the wings "somewhere between where it is now, and A40"). A faceless, hooded, armoured angel on the
# men's figure (tall_figure_m.gd, M), kept apart from the Guardian Paladin (a closed gold-faced helm, ivory and gold all
# over) and the Hooded Rogue (a face, leather): this one is the faceless one, his eyes glowing in the dark of his hood.
#  - the head is veiled_warden_head.gd's: a deep white hood, darkness inside, two narrow calm eyes in his blue;
#  - a deep blue cowl round the hood's foot, draped over his collarbones and upper back in soft folds;
#  - pearl-white plate over a dark undersuit: a front and a back plate (the suit showing down his flanks), white over
#    the chest and pale steel below a gold chevron, a sculpted gold crest down the breastbone round a glowing blue gem,
#    gold trims sweeping out over the chest; two steel lames over the belly;
#  - layered pauldrons (a white cap, two lames under it, gold rims, a gold ridge and a little blue gem), vambraces with
#    gold bands, a gold ridge and a gem, flared gold cuffs over dark leather gloves with steel plates on their backs;
#  - a brown leather belt with a big gold buckle (a gem in it) and two pouches;
#  - a tabard hanging from the belt front and back, bone-driven by the Knight's helpers (knight_cape.gd's "tabard"
#    chain, no new bones): a blue panel down the middle between white ones, gold-bordered, a gold chevron at its top;
#  - a short white cape, gold-hemmed and lined in the blue, on the Knight's cape helpers (cape.l / cape.r);
#  - the legs: the dark suit, steel cuisses, white-and-gold knee cops, white greaves with a gold ridge and a glowing gem
#    on each shin, steel sabatons with white toe caps and gold bands;
#  - his orb: a deep blue glowing sphere with a lighter swirl turning inside it, carried in his cupped left hand, palm
#    up at his hip (since Dec 10: the arm held by lantern_guide_staff.gd's ArmHold; out of the way of throws), in its
#    own shaders (ORB_SHADER, GLOW_SHADER);
#  - (Dec 10, Ted: "make the Veiled Warden's pectoral muscles a bit bigger... this angel needs to be intimidating
#    looking") the front plate is a muscle cuirass: big sculpted pectorals (_pec_relief), a heavier, broader upper
#    chest, the cowl draped over them, the pauldrons a little bigger;
#  - long white wings with dark grey tips, in span sections (Arm, Forearm, Hand) for the articulated wing system;
#  - no crown of his own (CROWN ""): his matching set wears "none" (Characters.BARE_CROWN).
# THE BLUE: BLUE (#002055, the lead's pick; BLUE_ALT #001944 kept; `blue` switches it for previews).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose), skinned by K's Bag. One shader
# (SHADER) paints the body, armour, cloth and hood from rest position, part id and UVs; colours are written as seen and
# turned linear once in the shader. Godot hands a Color to a plain vec3 uniform already made linear, so every colour
# goes in through linear_to_srgb() (without it they were darkened twice: the navy read black, the steel grey-blue).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/veiled_warden_head.gd")
const Sway = preload("res://scripts/tall/knight_cape.gd")
const ST = preload("res://scripts/tall/lantern_guide_staff.gd")    # (the hand and the arm's hold)
const NAME := "VeiledWarden"
const LABEL := "Veiled Warden"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""

# Ted's two blues (A60's "current blue parts"): BLUE is the pick; `blue` is what the next material is made with.
const BLUE := "#002055"
const BLUE_ALT := "#001944"
static var blue := BLUE

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"white": "#f1f3f6", "white_dark": "#8a919d", "steel": "#b7bdc6", "steel_dark": "#555b66",
	"gold": "#eab546", "gold_light": "#ffe6a0", "gold_dark": "#8a5d1c",
	"suit": "#2b2e36", "suit_dark": "#111217", "glove": "#2e3036", "glove_dark": "#131418",
	"leather": "#6c4a31", "leather_dark": "#30201a", "cloth": "#f5f4f0", "cloth_dark": "#b9bdc7",
	"glow": "#3f86ff", "glow_hot": "#d4e8ff", "void": "#010208",
}

const P_SUIT := H.P_SUIT
const P_PLATE := H.P_PLATE
const P_GOLD := H.P_GOLD
const P_LEATHER := H.P_LEATHER
const P_CAPE := H.P_CAPE
const P_BLUE := H.P_BLUE
const P_GLOVE := H.P_GLOVE
const P_GEM := H.P_GEM
const P_HOOD := H.P_HOOD
const P_TABARD := H.P_TABARD
const P_LAME := H.P_LAME

const WHITE := Color(1, 0, 0)          # (COLOR.r: a plate's tone, 1 white enamel; COLOR.g 1 only on the cuirass)
const STEEL := Color(0, 0, 0)          # (0: pale steel)

# His crouch (the Guardian's: a touch shallower in the thighs, so the tabard rides the knees).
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

static func add(sk: Skeleton3D, slot: String, _role: String, _skin_hex: String) -> void:
	var helpers := Sway.ensure_bones(sk)    # (before the first K.put makes the skin)
	var m := material(false)
	match slot:
		"head":
			H.add(sk, material(true))
		"upper":
			K.put(sk, "Warden_Body", _body_mesh(), m)
			K.put(sk, "Warden_Armour", _armour_mesh(), m)
			K.put(sk, "Warden_Cloth", Sway.remapped(_cloth_mesh(), sk, helpers), material(true))
			var orb := K.put(sk, "Warden_Orb", _orb_mesh(), orb_material())
			orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var glow := K.put(sk, "Warden_OrbGlow", _glow_mesh(), glow_material())
			glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# (his left arm carries the orb: after the animation, before the rig's crouch)
			sk.add_child(orb_hold())
			if helpers and not sk.get_children().any(func(n: Node) -> bool: return n.get_script() == Sway):
				var sway: SkeletonModifier3D = Sway.new()
				sway.name = "WardenCloth"
				sk.add_child(sway)
		"lower":
			K.put(sk, "Warden_Legs", _legs_mesh(), m)


static func hull() -> PackedVector3Array:
	return H.hull()


# (CROWN is "": no crown of his own; whatever crown is picked sits on the hood's hull.)
static func crown(_hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "WardenCrown"
	return n


# ---------------- small helpers ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# A ring round the arm from x0 to x1, d out (rounded edges). UV: (round, across 0..1).
static func _band(b, side: float, x0: float, x1: float, d: float, segs := 20) -> void:
	var rows := []
	var uvs := []
	var prof := [[0.0, -0.003], [0.12, 0.0], [0.88, 0.0], [1.0, -0.003]]
	for k in prof.size():
		var x := lerpf(x0, x1, prof[k][0])
		var row := []
		var uvr := []
		for j in segs:
			row.append(M.arm_point(side, x, TAU * j / segs, d + float(prof[k][1])))
			uvr.append(Vector2(float(j) / segs, float(k) / 3.0))
		rows.append(row)
		uvs.append(uvr)
	var ac := Vector3((x0 + x1) * 0.5 * side, M.ARM_Y, 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(0, p.y - ac.y, p.z - ac.z), true, uvs)


# A gem set in a gold bezel on a surface: c its middle, n its face, r its radius.
static func _gem(b, c: Vector3, n: Vector3, r: float, big := false) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	H.boss(b, c, n, r * 1.35, r * 0.35, 16)
	b.group()
	b.paint(Color(1, 1.0 if big else 0.0, 1), P_GEM)
	H.boss(b, c + n * r * 0.25, n, r, r * 0.55, 14)


# ---------------- the body under the armour ----------------

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1), P_SUIT)
	M.torso(b, 40, 1.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_SUIT)
		M.arm(b, side, -1.0, 16)
		b.group()
		b.paint(Color(1, 1, 1), P_GLOVE)
		if side < 0.0:
			M.hand(b, side, GLOVE_D)
		else:
			_orb_hand(b)
	_cache["body"] = M.true_normals(b, b.commit())
	return _cache["body"]


# ---------------- the armour ----------------

static func _armour_mesh() -> ArrayMesh:
	if _cache.has("armour"):
		return _cache["armour"]
	var b := K.Bag.new()
	b.use(M.rule())
	_cuirass(b)
	_belly_lames(b)
	_belt(b)
	_crest(b)
	for side: float in [-1.0, 1.0]:
		b.use(M.rule())
		_pauldron(b, side)
		b.use(M.rule())
		_arm_plates(b, side)
		b.use(M.rule())
		_glove_plates(b, side)
	_cache["armour"] = b.commit()
	return _cache["armour"]


# The plates' top edge by the angle round him: high at his collar front and back, scooped under each arm.
static func _cui_top(a: float) -> float:
	var from_side := acos(absf(cos(a)))
	return lerpf(1.872, 1.712, smoothstep(1.3, 0.72, from_side))


# How far round from his front (or back) middle a plate reaches at height y (radians).
static func _cui_half(y: float) -> float:
	return lerpf(0.98, 1.16, smoothstep(1.44, 1.66, y))


# How far out a plate stands at (y, a): a soft keel down his front, flaring a little over the belly; the muscle
# cuirass's pectorals on the front, and over his flanks at the chest the plates stand out further (a broader chest,
# the lats behind).
static func _cui_d(y: float, a: float) -> float:
	var keel := g(wrapf(a - PI * 0.5, -PI, PI), 0.16) * smoothstep(1.45, 1.6, y)
	var d := 0.013 + 0.0045 * keel * (1.0 - 0.6 * smoothstep(1.62, 1.72, y)) + 0.004 * smoothstep(1.5, 1.43, y)
	var front := smoothstep(0.15, 0.55, sin(a))
	if front > 0.0:
		d += _pec_relief(y, M.torso_point(y, a, 1.0).x) * front
	d += BROAD * pow(absf(cos(a)), 1.5) * smoothstep(1.48, 1.64, y) * smoothstep(1.9, 1.74, y)
	return d


# The muscle cuirass's chest, out from the plate's old line at (y, x across his front): two big pectorals, broad and
# heavy, fullest high on the chest; each has a crisp lower edge rising toward the armpit along the gold trim's line
# (_crest's first trim sits right under it, so the gold outlines the muscle), a valley down the breastbone (under the
# crest), and the whole upper chest a little fuller between and above them.
const PEC_D := 0.03
const BROAD := 0.009
static func _pec_relief(y: float, x: float) -> float:
	var ax := absf(x)
	var t := clampf((ax - 0.05) / 0.15, 0.0, 1.0)
	var lo := 1.6 + 0.012 * sin(PI * t) + 0.12 * pow(t, 2.2)
	var under := smoothstep(lo - 0.016, lo + 0.026, y)
	var top := smoothstep(1.92, 1.76, y)
	var across := smoothstep(0.006, 0.046, ax) * smoothstep(0.245, 0.165, ax)
	var dome := 1.0 + 0.3 * g(ax - 0.1, 0.055) * g(y - 1.685, 0.065)
	var fill := 0.008 * smoothstep(1.52, 1.66, y) * smoothstep(1.95, 1.8, y) * smoothstep(0.27, 0.14, ax)
	return PEC_D * under * top * across * dome + fill


const CUI_Y0 := 1.432


# The front (back 1) or back (-1) plate's point at (s across -1..1, t up 0..1).
static func _cui_pt(face: float, s: float, t: float, lift := 0.0) -> Vector3:
	var mid := PI * 0.5 * face
	var top := _cui_top(mid + s * _cui_half(1.7))
	var y := lerpf(CUI_Y0, top, t)
	var a := mid + s * _cui_half(y)
	return M.torso_out(y, a, _cui_d(y, a) + lift, 1.0)


static func _cuirass(b) -> void:
	var ns := 30
	var nt := 24
	for face: float in [1.0, -1.0]:
		b.group()
		# (COLOR.g 1: the cuirass: white over the chest, steel under the chevron, drawn by place)
		b.paint(Color(1, 1, 0), P_PLATE)
		var rows := []
		var uvs := []
		for i in nt:
			var t := float(i) / (nt - 1)
			var row := []
			var uvr := []
			for j in ns:
				var s := -1.0 + 2.0 * j / (ns - 1)
				row.append(_cui_pt(face, s, t))
				uvr.append(Vector2(s, t))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.005), false, uvs)
		# a gold roll all round its edge
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		var path := []
		for j in ns:
			path.append(_cui_pt(face, -1.0 + 2.0 * j / (ns - 1), 0.0, -0.001))
		for i in range(1, nt):
			path.append(_cui_pt(face, 1.0, float(i) / (nt - 1), -0.001))
		for j in range(ns - 2, -1, -1):
			path.append(_cui_pt(face, -1.0 + 2.0 * j / (ns - 1), 1.0, -0.001))
		for i in range(nt - 2, 0, -1):
			path.append(_cui_pt(face, -1.0, float(i) / (nt - 1), -0.001))
		H.loop_tube(b, path, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), 6, 0.0052)


# Two steel lames over the belly, closed round him, each lying over the one below, gold-edged at its foot.
static func _belly_lames(b) -> void:
	for k in 2:
		b.group()
		b.paint(STEEL, P_LAME)
		var top := 1.45 - 0.052 * k
		var bot := top - 0.068
		var rows := []
		var uvs := []
		for i in 5:
			var t := float(i) / 4.0
			var y := lerpf(top, bot, t)
			var row := []
			var uvr := []
			for j in 44:
				var a := TAU * j / 44.0 - PI * 0.5
				var d := 0.009 + 0.006 * k + 0.008 * t
				row.append(M.torso_out(y, a, d, 1.0))
				uvr.append(Vector2(float(j) / 44.0, t))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true, uvs)


# The belt: brown leather round a big gold buckle with a gem in it, a pouch on each hip.
const BELT_Y := 1.302
static func _belt(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_LEATHER)
	var prof := [[1.266, 0.026], [1.269, 0.032], [1.335, 0.032], [1.338, 0.026]]
	var rows := []
	var uvs := []
	for k in prof.size():
		var row := []
		var uvr := []
		for j in 44:
			var a := TAU * j / 44.0 - PI * 0.5
			row.append(M.torso_out(prof[k][0], a, prof[k][1], 1.0))
			uvr.append(Vector2(float(j) / 44.0, float(k) / 3.0))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true, uvs)
	# the buckle: a gold plate, wider than the belt, its top edge drawn up into two little horns, a rolled rim
	var bmap := func(q: Vector2, l: float) -> Vector3: return M.torso_out(q.y, M.front_a(q.y, q.x), 0.036 + l, 1.0)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	rows = []
	uvs = []
	var outline := []
	for i in 7:
		var t := float(i) / 6.0
		var row := []
		var uvr := []
		for j in 13:
			var s := -1.0 + 2.0 * j / 12.0
			var hw := 0.062 - 0.012 * t * t
			var y_top := BELT_Y + 0.048 + 0.018 * pow(absf(s), 3.0) - 0.008 * (1.0 - absf(s))
			var y := lerpf(BELT_Y - 0.044, y_top, t)
			row.append(bmap.call(Vector2(s * hw * (1.0 - 0.18 * (1.0 - t) * (1.0 - t)), y), 0.006 * (1.0 - s * s) * sin(PI * t)))
			uvr.append(Vector2(s, t))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x * 0.3, 0.0, 1.0), false, uvs)
	for j in 13:
		outline.append(rows[0][j])
	for i in range(1, 7):
		outline.append(rows[i][12])
	for j in range(11, -1, -1):
		outline.append(rows[6][j])
	for i in range(5, 0, -1):
		outline.append(rows[i][0])
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	H.loop_tube(b, outline, func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1), 6, 0.0042)
	var gc: Vector3 = bmap.call(Vector2(0.0, BELT_Y + 0.004), 0.007)
	_gem(b, gc, Vector3(0, 0.05, 1).normalized(), 0.016)
	# pouches on his hips, a little behind the sides: leather boxes with a rounded flap and a gold stud
	for side: float in [-1.0, 1.0]:
		var a := (PI * 0.5 - 1.95) if side > 0.0 else (PI * 0.5 + 1.95)
		var c := M.torso_out(BELT_Y - 0.04, a, 0.06, 1.0)
		var n := M.torso_normal(BELT_Y - 0.04, a, 1.0)
		n = Vector3(n.x, 0.0, n.z).normalized()
		var up := Vector3.UP
		var acr := up.cross(n).normalized()
		b.group()
		b.paint(Color(1, 1, 1), P_LEATHER)
		var pr := []
		for i in 9:
			var t := float(i) / 8.0
			var ring := []
			for j in 12:
				var ang := TAU * j / 12.0
				var sx := cos(ang)
				var sz := sin(ang)
				# a soft box: 5.5 wide, 3 deep, 9 tall
				var px := signf(sx) * pow(absf(sx), 0.45) * 0.03
				var pz := signf(sz) * pow(absf(sz), 0.45) * 0.017
				ring.append(c + acr * px + n * pz + up * lerpf(-0.05, 0.04, t))
			pr.append(ring)
		b.tube(pr, true)
		# its flap over the top, and a stud
		b.group()
		b.paint(Color(1, 1, 1), P_LEATHER)
		var fr := []
		var fu := []
		for i in 5:
			var t := float(i) / 4.0
			var row := []
			var uvr := []
			for j in 7:
				var s := -1.0 + 2.0 * j / 6.0
				var fy := lerpf(0.043, 0.0, t) - 0.012 * (1.0 - s * s) * t
				row.append(c + acr * s * 0.033 + n * (0.0195 + 0.002 * sin(PI * t)) + up * fy)
				uvr.append(Vector2(s, t))
			fr.append(row)
			fu.append(uvr)
		b.grid(fr, func(_p: Vector3) -> Vector3: return n, false, fu)
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		H.boss(b, c + n * 0.021 + up * 0.002, n, 0.0065, 0.004, 10)


# The chest's chart: (x across his front, y up) -> on the front plate, `l` out from it.
static func _chest_at(q: Vector2, l: float) -> Vector3:
	var a := M.front_a(q.y, q.x)
	return M.torso_out(q.y, a, _cui_d(q.y, a) + l, 1.0)


# The crest's outline: its half width at y (a V from under the collar to a point below the chest, the top drawn up into
# two horns at its corners).
const CREST_TOP := 1.81
const CREST_TIP := 1.545
static func _crest_hw(y: float) -> float:
	var t := clampf((CREST_TOP - y) / (CREST_TOP - CREST_TIP), 0.0, 1.0)
	return 0.068 * (1.0 - pow(t, 1.25)) + 0.012 * g(t - 0.28, 0.16) + 0.0008


static func _crest(b) -> void:
	# the plate: domed across, rising toward its middle, a ridge down it
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var rows := []
	var uvs := []
	var nt := 16
	var ns := 15
	for i in nt:
		var t := float(i) / (nt - 1)
		var y := lerpf(CREST_TOP, CREST_TIP, t)
		var row := []
		var uvr := []
		for j in ns:
			var s := -1.0 + 2.0 * j / (ns - 1)
			var hw := _crest_hw(y)
			var yy := y + 0.026 * pow(absf(s), 4.0) * (1.0 - t) * (1.0 - t)
			var lift := 0.004 + 0.0075 * (1.0 - s * s) + 0.002 * g(s, 0.12)
			row.append(_chest_at(Vector2(s * hw, yy), lift))
			uvr.append(Vector2(s, t))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x * 0.3, 0.0, 1.0), false, uvs)
	var outline := []
	for i in nt:
		outline.append(rows[i][ns - 1])
	for i in range(nt - 2, -1, -1):
		outline.append(rows[i][0])
	for j in range(1, ns - 1):
		outline.append(rows[0][j])
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	H.loop_tube(b, outline, func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1), 6, 0.0038)
	# the gem in its heart
	var gy := 1.705
	var gc := _chest_at(Vector2(0.0, gy), 0.012)
	var gn := M.torso_normal(gy, PI * 0.5, 1.0)
	_gem(b, gc, gn, 0.021, true)
	# gold trims sweeping out from under the crest across each side of the chest and up toward the armpit
	for side: float in [-1.0, 1.0]:
		var pts := []
		for k in 18:
			var t := float(k) / 17.0
			var x := lerpf(0.05, 0.2, t) * side
			var y := 1.6 + 0.012 * sin(PI * t) + 0.12 * pow(t, 2.2)
			pts.append(_chest_at(Vector2(x, y), 0.0025))
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		b.round_tube(pts, Vector3(0, 0, 1), 6, func(t: float) -> float: return 0.0042 * (1.0 - 0.55 * t))
		pts = []
		for k in 14:
			var t := float(k) / 13.0
			var x := lerpf(0.06, 0.17, t) * side
			var y := 1.575 + 0.006 * sin(PI * t) + 0.075 * pow(t, 2.0)
			pts.append(_chest_at(Vector2(x, y), 0.0022))
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		b.round_tube(pts, Vector3(0, 0, 1), 6, func(t: float) -> float: return 0.003 * (1.0 - 0.6 * t))


# The pauldron: a white cap from the cowl out over the deltoid (gold-rimmed, a gold ridge along its top, a little gem on
# its outside), and two lames under its outer end, each smaller. MF's rule: it rolls over as the arm comes down.
const PAUL_X0 := 0.148
const PAUL_X1 := 0.37
const PAUL_PHI := 2.05
static func _paul_d(x: float, phi: float) -> float:
	var s := clampf((x - PAUL_X0) / (PAUL_X1 - PAUL_X0), 0.0, 1.0)
	return 0.036 + 0.026 * pow(sin(PI * minf(s * 0.85 + 0.1, 1.0)), 0.7) * (1.0 - 0.25 * pow(absf(phi) / PAUL_PHI, 2.0)) - 0.004 * s


static func _pauldron(b, side: float) -> void:
	var jc := Vector3(M.JOINT.x * side, M.JOINT.y - 0.03, 0.0)
	# the lames first (the cap lies over them)
	var lames := [[0.335, 0.405, 1.9, 0.032], [0.39, 0.455, 1.75, 0.026]]
	for e: Array in lames:
		var x0: float = e[0]
		var x1: float = e[1]
		var ph: float = e[2]
		var d0: float = e[3]
		b.group()
		b.paint(WHITE, P_LAME)
		var rows := []
		var uvs := []
		for i in 5:
			var t := float(i) / 4.0
			var x := lerpf(x0, x1, t)
			var row := []
			var uvr := []
			for j in 19:
				var s := float(j) / 18.0
				var phi := lerpf(-ph, ph, s)
				row.append(M.arm_point(side, x, phi, d0 - 0.006 * t + 0.003 * sin(PI * t) - 0.004 * pow(absf(s * 2.0 - 1.0), 6.0)))
				uvr.append(Vector2(s, t))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3: return p - jc, false, uvs)
	# the cap
	b.group()
	b.paint(WHITE, P_PLATE)
	var nx := 15
	var nphi := 24
	var rows := []
	var uvs := []
	for i in nx:
		var x := lerpf(PAUL_X0, PAUL_X1, float(i) / (nx - 1))
		var row := []
		var uvr := []
		for j in nphi:
			var phi := lerpf(-PAUL_PHI, PAUL_PHI, float(j) / (nphi - 1))
			row.append(M.arm_point(side, x, phi, _paul_d(x, phi)))
			uvr.append(Vector2(float(j) / (nphi - 1), float(i) / (nx - 1)))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - jc, false, uvs)
	# the gold rim round its front, outer end and back
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var path := []
	for k in 12:
		var x := lerpf(PAUL_X0 + 0.02, PAUL_X1, float(k) / 11.0)
		path.append(M.arm_point(side, x, -PAUL_PHI, _paul_d(x, -PAUL_PHI) + 0.001))
	for k in range(1, 23):
		var phi := lerpf(-PAUL_PHI, PAUL_PHI, float(k) / 22.0)
		path.append(M.arm_point(side, PAUL_X1, phi, _paul_d(PAUL_X1, phi) + 0.001))
	for k in range(1, 12):
		var x := lerpf(PAUL_X1, PAUL_X0 + 0.02, float(k) / 11.0)
		path.append(M.arm_point(side, x, PAUL_PHI, _paul_d(x, PAUL_PHI) + 0.001))
	b.round_tube(path, Vector3.UP, 6, func(_t: float) -> float: return 0.0055)
	# a gold ridge along its top, sweeping over from the front into a curl at its outer end
	var ridge := []
	for k in 14:
		var t := float(k) / 13.0
		var x := lerpf(PAUL_X0 + 0.035, PAUL_X1 - 0.03, t)
		var phi := -0.45 + 0.35 * t
		ridge.append(M.arm_point(side, x, phi, _paul_d(x, phi) + 0.002))
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	b.round_tube(ridge, Vector3.UP, 6, func(t: float) -> float: return 0.0048 * (0.55 + 0.45 * sin(PI * minf(t * 1.3, 1.0))))
	# a little gem on its outside, toward the front
	var gx := 0.31
	var gphi := -0.95
	var gcen := M.arm_point(side, gx, gphi, _paul_d(gx, gphi))
	var gn := (gcen - M.arm_point(side, gx, gphi, _paul_d(gx, gphi) - 0.01)).normalized()
	_gem(b, gcen, gn, 0.011)


# The arm's plates: a steel couter on the elbow, the vambrace (white, gold bands at both ends, a gold ridge along its
# outside, a gem), and a flared gold cuff over the glove.
static func _arm_plates(b, side: float) -> void:
	b.group()
	b.paint(WHITE, P_PLATE)
	var rows := []
	for i in 12:
		var x := lerpf(0.705, 0.9, float(i) / 11.0)
		var row := []
		for j in 20:
			row.append(M.arm_point(side, x, TAU * j / 20.0, 0.0095 + 0.002 * sin(PI * float(i) / 11.0)))
		rows.append(row)
	b.tube(rows, false)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	_band(b, side, 0.696, 0.718, 0.0128)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var ridge := []
	for k in 10:
		ridge.append(M.arm_point(side, lerpf(0.725, 0.88, k / 9.0), 0.0, 0.0125))
	b.round_tube(ridge, Vector3(0, 0, 1), 6, func(t: float) -> float: return 0.0034 * (1.0 - 0.3 * absf(t * 2.0 - 1.0)))
	var gc := M.arm_point(side, 0.79, -0.9, 0.0118)
	_gem(b, gc, (gc - M.arm_center(side, 0.79)).normalized(), 0.0085)
	# the cuff, flaring over the wrist
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	rows = []
	var uvs := []
	for i in 6:
		var t := float(i) / 5.0
		var x := lerpf(0.885, 0.968, t)
		var row := []
		var uvr := []
		for j in 20:
			row.append(M.arm_point(side, x, TAU * j / 20.0, 0.0115 + 0.0135 * t * t))
			uvr.append(Vector2(float(j) / 20.0, t))
		rows.append(row)
		uvs.append(uvr)
	var ac := Vector3(0.93 * side, M.ARM_Y, 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(0, p.y - ac.y, p.z - ac.z), true, uvs)
	# the couter: a round steel cup on the point of the elbow, gold-edged
	b.group()
	b.paint(STEEL, P_LAME)
	rows = []
	uvs = []
	for i in 9:
		var t := float(i) / 8.0
		var x := lerpf(M.ELBOW_X - 0.058, M.ELBOW_X + 0.055, t)
		var row := []
		var uvr := []
		for j in 13:
			var s := float(j) / 12.0
			var phi := -PI * 0.5 + lerpf(-1.3, 1.3, s)
			var e := maxf(absf(t * 2.0 - 1.0), absf(s * 2.0 - 1.0))
			row.append(M.arm_point(side, x, phi, 0.008 + 0.014 * (1.0 - e * e)))
			uvr.append(Vector2(s, 0.15 + 0.85 * pow(e, 6.0)))
		rows.append(row)
		uvs.append(uvr)
	var ec := Vector3(M.ELBOW_X * side, M.ARM_Y, 0.04)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - ec, false, uvs)
	# a leather strap round the upper arm under the pauldron's lames
	b.group()
	b.paint(Color(1, 1, 1), P_LEATHER)
	_band(b, side, 0.47, 0.495, 0.004, 18)


# Steel plates on the backs of the gloves: two lames over the back of the hand, a knuckle roll.
static func _glove_plates(b, side: float) -> void:
	var z0 := K.curve(M.ARM_ZS, 1.0) + 0.004
	var ay := M.ARM_Y
	var lames := [[0.97, 1.025, 0.0105], [1.015, 1.07, 0.009]]
	for e: Array in lames:
		b.group()
		b.paint(STEEL, P_LAME)
		var rows := []
		var uvs := []
		for i in 5:
			var t := float(i) / 4.0
			var x: float = lerpf(float(e[0]), float(e[1]), t)
			var tt := clampf((x - 0.972) / 0.114, 0.0, 1.0)
			var hw := lerpf(0.0395, 0.0445, smoothstep(0.0, 0.45, tt)) - 0.003 * smoothstep(0.85, 1.0, tt)
			var hh := lerpf(0.0285, 0.016, smoothstep(0.0, 0.7, tt))
			var row := []
			var uvr := []
			for j in 11:
				var s := float(j) / 10.0
				var a := lerpf(0.15, PI - 0.15, s)
				var off: float = float(e[2]) * (1.0 - 0.35 * pow(absf(s * 2.0 - 1.0), 6.0))
				row.append(Vector3(x * side, ay - 0.002 + sin(a) * (hh + off), z0 + cos(a) * (hw + off * 0.6)))
				uvr.append(Vector2(s, t))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(0.0, p.y - ay, p.z - z0), false, uvs)


# ---------------- the cloth: cowl, cape, tabard (the cape and tabard bone-driven: knight_cape.gd) ----------------

# The cowl: a blue mantle draped from round the foot of his neck (snug: the hood's shoulder cape covers it there) over
# his collarbones, the tops of his shoulders and his upper back, lowest in a U at his front and back, a few soft folds
# hanging in its front; the body's own rule (it lies on him). Its hem stands a touch out and rolls under.
const COWL_TOP := 1.936
static func _cowl_hem(th: float) -> float:
	var front := g(wrapf(th, -PI, PI), 0.82)
	var back := g(wrapf(th - PI, -PI, PI), 0.95)
	return 1.89 - 0.16 * front - 0.135 * back + 0.006 * sin(th * 5.0 + 0.3)


# How far out from his body the cowl lies at th, v (0 its top .. 1 its hem): close at the neck, fuller lower; over the
# back a little more (the cape lies under it there).
static func _cowl_d(th: float, v: float) -> float:
	var front := g(wrapf(th, -PI, PI), 0.7)
	var back := g(wrapf(th - PI, -PI, PI), 1.0)
	var d := lerpf(0.009, 0.03, smoothstep(0.0, 0.55, v)) + 0.016 * back * smoothstep(0.2, 0.6, v)
	# draped folds across the front, hanging in shallow U's one under the other
	d += 0.006 * front * sin(v * PI * 2.6 - 0.4) * smoothstep(0.15, 0.5, v)
	# and soft upright folds toward the hem all round
	d += 0.0045 * (0.6 * sin(th * 11.0 + 0.7) + 0.4 * sin(th * 6.0 - 1.4)) * v * v
	return d


# A point of the cowl: th round him from his front toward his left, v 0 (the top, at the neck) .. 1 (its hem).
static func _cowl_pt(th: float, v: float) -> Vector3:
	var y := lerpf(COWL_TOP, _cowl_hem(th), v)
	# (lying over the muscle cuirass's chest: the same fullness under it)
	var front := smoothstep(0.15, 0.55, cos(th))
	var lift := BROAD * pow(absf(sin(th)), 1.5) * smoothstep(1.48, 1.64, y) * smoothstep(1.9, 1.74, y)
	if front > 0.0:
		var x := M.torso_th(y, th, 0.0, 1.0).x
		# (and a little more over his breastbone, so the crest's top stays under it)
		lift += (_pec_relief(y, x) + 0.011 * g(x, 0.1) * smoothstep(1.9, 1.8, y)) * front
	return M.torso_th(y, th, _cowl_d(th, v) + lift, 1.0)


static func _cowl(b) -> void:
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1), P_BLUE)
	var nth := 64
	var nv := 14
	var rows := []
	var uvs := []
	var uv2s := []
	for i in nv + 1:
		var v := minf(float(i) / (nv - 1), 1.0)
		var row := []
		var uvr := []
		var u2r := []
		for j in nth:
			var th := TAU * j / nth
			var p := _cowl_pt(th, v)
			if i == nv:
				# the hem rolling under
				p -= M.torso_normal(_cowl_hem(th), PI * 0.5 - th, 1.0) * 0.009
				p.y += 0.004
			row.append(p)
			uvr.append(Vector2(float(j) / nth, v))
			u2r.append(Vector2(v, th))
		rows.append(row)
		uvs.append(uvr)
		uv2s.append(u2r)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - Vector3(0.0, 1.55, M.neck_zc(1.9)), true, uvs, uv2s)


# The cape's skinning: MF's rule where it lies on his back, the cape's helper bones (written as their stand-ins) from
# the small of his back down, left and right halves blending across the middle (knight.gd's).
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


const CAPE_TOP := 1.84
const CAPE_HEM := 0.84
const CAPE_NX := 21
const CAPE_NY := 28
static func _cape_halfw(y: float) -> float:
	return lerpf(0.13, 0.25, smoothstep(1.84, 0.95, y))


# A point of the cape: u across (-1 his right .. 1 his left), v down (0 its top .. 1 the hem).
static func _cape_pt(u: float, v: float) -> Vector3:
	var fold := sin(u * PI * 2.25 + 0.5)
	var hem := CAPE_HEM + 0.05 * u * u + 0.01 * fold
	var y := lerpf(CAPE_TOP, hem, v)
	var x := u * _cape_halfw(y)
	# lying on his back (over the back plate), then hanging free in a gentle curve round him
	var on := M.torso_out(y, M.back_a(y, x), 0.034, 1.0)
	var free := Vector3(x, y, Sway.cape_z(y) - 0.006 + 0.07 * u * u + 0.014 * fold * smoothstep(1.45, 0.95, y))
	return on.lerp(free, smoothstep(1.62, 1.3, y))


# The tabard's flaps (guardian_paladin.gd's): the front on the "tabard" chain, the back on the cape's helpers.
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


static func _back_w(p: Vector3) -> Dictionary:
	var t := smoothstep(1.2, 1.04, p.y)
	var out := {}
	if t < 1.0:
		var w := M.body_weights(p)
		for k in w:
			out[k] = float(w[k]) * (1.0 - t)
	if t > 0.0:
		var l := smoothstep(-0.08, 0.08, p.x)
		out[Sway.STANDINS[0]] = out.get(Sway.STANDINS[0], 0.0) + t * l
		out[Sway.STANDINS[1]] = out.get(Sway.STANDINS[1], 0.0) + t * (1.0 - l)
	return M._top4(out)


const TAB_TOP := 1.276
const TAB_HEM := 0.6           # its point (the blue panel's)
const TAB_HEM_SIDE := 0.66     # its corners
const TAB_COLS := 15
const TAB_ROWS := 28


static func _tab_hem(u: float) -> float:
	var au := absf(u)
	# the blue middle panel to a shallow point, the white side panels squared off a little higher
	return lerpf(TAB_HEM, TAB_HEM + 0.03, smoothstep(0.0, 0.36, au)) + (TAB_HEM_SIDE - TAB_HEM - 0.03) * smoothstep(0.36, 1.0, au)


static func _cloth_mesh() -> ArrayMesh:
	if _cache.has("cloth"):
		return _cache["cloth"]
	var b := K.Bag.new()
	_cowl(b)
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
	# the tabard's front flap
	for back: float in [1.0, -1.0]:
		b.use(_flap_w if back > 0.0 else _back_w)
		b.group()
		b.paint(Color(1, 1, 1), P_TABARD)
		rows = []
		uvs = []
		var uv2s := []
		var z_seat := M.torso_out(1.075, -PI * 0.5, 0.064, 1.0).z
		for i in TAB_ROWS:
			var v := float(i) / (TAB_ROWS - 1)
			var row := []
			var uvr := []
			var u2r := []
			for j in TAB_COLS:
				var u := -1.0 + 2.0 * j / (TAB_COLS - 1)
				var hem := _tab_hem(u) + (0.0 if back > 0.0 else 0.02)
				var y := lerpf(TAB_TOP, hem, v)
				var w := lerpf(0.1, 0.128, smoothstep(1.27, 0.8, y)) + (0.004 if back < 0.0 else 0.0)
				var x := u * w
				var p: Vector3
				if back > 0.0:
					var on := M.torso_out(y, M.front_a(y, x), 0.056 + 0.005 * smoothstep(1.2, 1.08, y), 1.0)
					var z_free := M.torso_out(1.075, M.front_a(1.075, 0.0), 0.062, 1.0).z - 0.012 * u * u
					z_free += 0.004 * sin(u * PI * 2.0 + 0.7) * smoothstep(1.0, 0.7, y)
					p = on.lerp(Vector3(x, y, z_free), smoothstep(1.1, 1.02, y))
				else:
					var on := M.torso_out(y, -M.front_a(y, x), 0.058 + 0.005 * smoothstep(1.2, 1.08, y), 1.0)
					var z_free := minf(z_seat, Sway.cape_z(y) + 0.004) + 0.012 * u * u
					z_free -= 0.004 * sin(u * PI * 2.0 + 1.9) * smoothstep(1.0, 0.7, y)
					p = on.lerp(Vector3(x, y, z_free), smoothstep(1.12, 1.04, y))
				row.append(p)
				uvr.append(Vector2(u * back, TAB_TOP - y))
				u2r.append(Vector2(y - hem, K.hash1(j * 1.7 + 3.0 + back)))
			rows.append(row)
			uvs.append(uvr)
			uv2s.append(u2r)
		b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3(0, 0, back), false, uvs, uv2s)
	# a gold rod across each panel's top, the cloth hanging from it under the belt
	b.use(M.rule())
	for back: float in [1.0, -1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		var rod := []
		for k in 9:
			var x := lerpf(-0.108, 0.108, k / 8.0)
			rod.append(M.torso_out(TAB_TOP + 0.004, M.front_a(TAB_TOP, x) * back, 0.06, 1.0))
		b.round_tube(rod, Vector3.UP, 6, func(t: float) -> float: return 0.005 + 0.0022 * smoothstep(0.85, 1.0, absf(t * 2.0 - 1.0)))
	_cache["cloth"] = b.commit()
	return _cache["cloth"]


# ---------------- legs ----------------

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_SUIT)
		M.leg_tube(b, side, M.LEG_TOP, 0.56, 0.0, 18, true)
		_cuisse(b, side)
		_greave(b, side)
		_sabaton(b, side)
		_knee_cop(b, side)
	_cache["legs"] = b.commit()
	return _cache["legs"]


static func _cuisse_d(y: float, a: float) -> float:
	var t := clampf((1.06 - y) / 0.33, 0.0, 1.0)
	return 0.01 + 0.006 * g(a - 0.35, 0.75) * sin(PI * minf(t * 1.2, 1.0)) + 0.0026 * g(a - 0.3, 0.09)


# The cuisse: a steel plate over the front and outside of the thigh (rolled edges, a crease), a lame under it over the
# top of the knee.
static func _cuisse(b, side: float) -> void:
	b.group()
	b.paint(STEEL, P_LAME)
	var rows := []
	var uvs := []
	for i in 12:
		var t := float(i) / 11.0
		var y := lerpf(1.04, 0.745, t)
		var row := []
		var uvr := []
		for j in 17:
			var s := float(j) / 16.0
			var a := lerpf(-1.35, 2.1, s)
			var roll := 0.003 * g(t, 0.06) + 0.002 * g(t - 1.0, 0.06)
			row.append(M.leg_point(side, y, a, _cuisse_d(y, a) + roll - 0.003 * pow(absf(s * 2.0 - 1.0), 6.0)))
			uvr.append(Vector2(s, 0.15 + 0.5 * pow(maxf(absf(s * 2.0 - 1.0), g(t, 0.08)), 8.0)))
		rows.append(row)
		uvs.append(uvr)
	var lc := M.leg_center(side, 0.9)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - lc.x, 0.0, p.z - lc.z), false, uvs)
	_lame(b, side, 0.762, 0.702, -1.25, 1.9, 0.018, 0.004, STEEL)


static func _lame(b, side: float, y0: float, y1: float, a0: float, a1: float, d: float, bulge: float, tone: Color) -> void:
	b.group()
	b.paint(tone, P_LAME)
	var rows := []
	var uvs := []
	for i in 5:
		var t := float(i) / 4.0
		var y := lerpf(y0, y1, t)
		var row := []
		var uvr := []
		for j in 15:
			var s := float(j) / 14.0
			var a := lerpf(a0, a1, s)
			row.append(M.leg_point(side, y, a, d + bulge * sin(PI * t) * g(a - 0.2, 0.9) - 0.003 * pow(absf(s * 2.0 - 1.0), 6.0)))
			uvr.append(Vector2(s, t))
		rows.append(row)
		uvs.append(uvr)
	var c := M.leg_center(side, (y0 + y1) * 0.5)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - c.x, 0.0, p.z - c.z), false, uvs)


# The greave: closed round the calf, a keel down the shin, flared over the ankle; gold bands top and foot, a gold ridge
# down the keel parting round a glowing gem on the shin.
static func _greave_d(y: float, a: float) -> float:
	var keel := 0.006 * g(wrapf(a, -PI, PI), 0.28)
	return 0.0125 + 0.003 * g(y - 0.19, 0.05) + keel + 0.006 * smoothstep(0.17, 0.115, y)


const GEM_Y := 0.43
static func _greave(b, side: float) -> void:
	b.group()
	b.paint(WHITE, P_PLATE)
	var rows := []
	for y: float in M.leg_ys(0.6, 0.115):
		var row := []
		for j in 22:
			var a := TAU * j / 22.0
			row.append(M.leg_point(side, y, a, _greave_d(y, a)))
		rows.append(row)
	b.tube(rows, false)
	for part: Array in [[0.575, GEM_Y + 0.03], [GEM_Y - 0.03, 0.15]]:
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		var ridge := []
		for k in 8:
			var y := lerpf(float(part[0]), float(part[1]), k / 7.0)
			ridge.append(M.leg_point(side, y, 0.0, _greave_d(y, 0.0) + 0.001))
		b.round_tube(ridge, Vector3(side, 0, 0), 6, func(t: float) -> float: return 0.003)
	var gc := M.leg_point(side, GEM_Y, 0.0, _greave_d(GEM_Y, 0.0))
	_gem(b, gc, (gc - M.leg_center(side, GEM_Y)).normalized(), 0.0125)
	for e: Array in [[0.578, 0.6], [0.113, 0.13]]:
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		var brows := []
		var buvs := []
		var prof := [[0.0, -0.002], [0.15, 0.0022], [0.85, 0.0022], [1.0, -0.002]]
		for k in prof.size():
			var y := lerpf(float(e[1]), float(e[0]), prof[k][0])
			var row := []
			var uvr := []
			for j in 22:
				var a := TAU * j / 22.0
				row.append(M.leg_point(side, y, a, _greave_d(y, a) + float(prof[k][1])))
				uvr.append(Vector2(float(j) / 22.0, float(k) / 3.0))
			brows.append(row)
			buvs.append(uvr)
		var bc := M.leg_center(side, (float(e[0]) + float(e[1])) * 0.5)
		b.grid(brows, func(p: Vector3) -> Vector3: return Vector3(p.x - bc.x, 0.0, p.z - bc.z), true, buvs)


# The sabaton: a steel heel and ankle piece, lames down the instep each lying over the next, a white toe cap and a gold
# band across the instep.
static func _sabaton(b, side: float) -> void:
	var x := M.HIP_X * side
	var path := K.spline([Vector3(x, 0.054, -0.108), Vector3(x, 0.062, -0.042), Vector3(x, 0.05, 0.06), Vector3(x, 0.036, 0.145),
			Vector3(x, 0.028, 0.2)], 36)
	var n := path.size() - 1
	var parts := [[0, 16, 0.016, P_LAME, STEEL], [15, 20, 0.0175, P_GOLD, WHITE], [19, 25, 0.016, P_LAME, STEEL],
			[24, 29, 0.0148, P_LAME, STEEL], [28, 36, 0.0138, P_LAME, WHITE]]
	for e: Array in parts:
		var i0: int = e[0]
		var i1: int = e[1]
		var d: float = e[2]
		b.group()
		b.paint(e[4], float(e[3]))
		var sub := path.slice(i0, i1 + 1)
		var m := sub.size() - 1
		b.sweep(sub, Vector3.UP, 14, func(i: int, j: int) -> Vector2:
			var t := float(i0 + i * (i1 - i0) / float(m)) / n
			var w := 0.037 + 0.008 * sin(PI * clampf(t * 1.25 - 0.1, 0.0, 1.0)) - 0.018 * smoothstep(0.8, 1.0, t) + d
			var h := lerpf(0.054, 0.024, smoothstep(0.2, 1.0, t)) * lerpf(0.7, 1.0, sqrt(smoothstep(0.0, 0.16, t))) + d
			var lift := 1.0 + 0.06 * (1.0 - float(i) / m)
			var a := TAU * j / 14.0
			var yy := sin(a) * h * lift
			yy = maxf(yy, -((sub[i] as Vector3).y - 0.003))
			var round_end := (1.0 - 0.3 * smoothstep(0.9, 1.0, t)) * lerpf(0.55, 1.0, sqrt(smoothstep(0.0, 0.16, t)))
			return Vector2(cos(a) * w * round_end * lift, yy), true)


# The knee cop: a white cop with a gold rim and a gold boss, a steel lame below it over the top of the greave, and a
# small swept gold fin on its outside.
static func _knee_cop(b, side: float) -> void:
	b.group()
	b.paint(WHITE, P_LAME)
	var rows := []
	var uvs := []
	for i in 10:
		var t := float(i) / 9.0
		var y := lerpf(0.712, 0.548, t)
		var row := []
		var uvr := []
		for j in 15:
			var s := float(j) / 14.0
			var a := lerpf(-1.4, 1.4, s)
			var e := maxf(absf(t * 2.0 - 1.0) * 0.9, absf(s * 2.0 - 1.0))
			var d := 0.022 + 0.013 * (1.0 - e * e) + 0.004 * g(t - 0.5, 0.07) * g(a, 0.9)
			row.append(M.leg_point(side, y, a, d))
			uvr.append(Vector2(s, 0.15 + 0.85 * pow(e, 3.5)))
		rows.append(row)
		uvs.append(uvr)
	var c := M.leg_center(side, 0.63) - Vector3(0, 0, 0.03)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, false, uvs)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var kc := M.leg_point(side, 0.63, 0.0, 0.0385)
	H.boss(b, kc, (kc - M.leg_center(side, 0.63)).normalized(), 0.014, 0.0065)
	_lame(b, side, 0.565, 0.53, -1.2, 1.2, 0.02, 0.002, STEEL)
	# the fin: a gold blade sweeping back and up off the cop's outside
	var sd := side
	var map := func(q: Vector2, l: float) -> Vector3: return M.leg_point(sd, q.y, q.x / 0.075, 0.03 + l)
	var lout := func(p: Vector3) -> Vector3:
		var cc := M.leg_center(sd, p.y)
		return Vector3(p.x - cc.x, 0.0, p.z - cc.z)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	H.plate_feather(b, map, lout, Vector2(1.05 * 0.075, 0.6), Vector2(0.72, 0.69).normalized(), 0.085, 0.014, 0.004, 0.002,
			0.002, 1.0, 0.008, 0.0, 8, 5)


# ---------------- the orb, carried in his left hand ----------------
# (Dec 10, Ted: "Both the preview and game-play show the new Veiled Warden's glowing sphere just floating to the side of
# his left-hand. Can we fix that so he's actually carrying it?") His left arm holds it (lantern_guide_staff.gd's
# ArmHold: the elbow bent, the forearm forward, the palm up at his hip, in every gait, the jump, the crouch and the
# Wardrobe's turn; a throw or a cheer lets go and the orb goes with his hand). The orb lies in the cupped palm of his
# glove, the fingers curled up round its front (each a chord round it, never into it), the thumb round its side;
# everything rides the hand bone, so it never drifts. The glow round it is not drawn over his hand (GLOW_SHADER reads
# the depth: where something solid lies within reach of the orb, the halo isn't laid over it).
const ORB_R := 0.072
const GLOW_R := 0.112
const ORB_X := 1.04            # (along his hand at rest: under the middle of the palm)
const GLOVE_D := 0.0022        # the glove over his skin

const HOLD_WRIST := Vector3(0.345, 1.345, 0.19)
const HOLD_FINGERS := Vector3(0.12, 0.1, 1.0)
const HOLD_PALM := Vector3(-0.22, 1.0, -0.1)
const HOLD_POLE := Vector3(0.45, -0.25, -1.0)


# The orb's middle at rest: just under his palm (palm down at rest; up in the hold), resting in its cup.
static func orb_c() -> Vector3:
	return Vector3(ORB_X, ST.palm_bottom(ORB_X, GLOVE_D) + 0.0035 - ORB_R - 0.0008, ST.hand_z0())


static func orb_hold() -> SkeletonModifier3D:
	var h := ST.ArmHold.new()
	h.name = "OrbHold"
	h.side = 1.0
	h.wrist = HOLD_WRIST
	h.fingers = HOLD_FINGERS
	h.palm = HOLD_PALM
	h.pole = HOLD_POLE
	return h


# His left glove cupped round the orb (built with the body: M's rule, so it joins the cuff like his right).
static func _orb_hand(b) -> void:
	var c := orb_c()
	b.group()
	ST.palm(b, 1.0, GLOVE_D, 0.0035)
	for f in 4:
		var root := ST.finger_root(1.0, f)
		var L: float = ST.FINGER_LEN[f]
		var r: float = ST.FINGER_R[f] + GLOVE_D
		var dz := root.z - c.z
		var rs := ORB_R + r + 0.0014
		var rc := sqrt(maxf(rs * rs - dz * dz, 0.0001))
		var pts := ST.wrapped(root, [L * ST.PHALANX[0], L * ST.PHALANX[1], L * ST.PHALANX[2]], Vector3(c.x, c.y, root.z),
				Vector3(0, 0, 1), rc, -1.0, Vector3(0, 0, dz * 0.12))
		b.group()
		ST.digit(b, pts, r, Vector3(0, 0, 1))
	# the thumb: from the ball of the thumb down round the orb's side, its tip toward his fingers
	var tr := ST.thumb_root(1.0)
	var rt := ST.THUMB_R + GLOVE_D
	var rs := ORB_R + rt + 0.004
	var tl: Array = ST.THUMB_LEN
	var d1 := ((tr + Vector3(0.03, -0.03, 0.022)) - c).normalized()
	var d_end := Vector3(0.55, -0.18, 0.82).normalized()
	var ax := d1.cross(d_end).normalized()
	var a1 := float(tl[1]) / rs
	var a2 := a1 + float(tl[2]) / rs
	var tp := [tr, c + d1 * rs, c + d1.rotated(ax, a1) * rs, c + d1.rotated(ax, a2) * rs]
	b.group()
	ST.digit(b, tp, rt, (tr - c).normalized())


static func _orb_mesh() -> ArrayMesh:
	if _cache.has("orb"):
		return _cache["orb"]
	var b := K.Bag.new()
	b.use(["hand.l"])
	b.group()
	b.paint(Color(1, 1, 1), 0.0)
	b.blob(orb_c(), 14, 24, func(d: Vector3) -> Vector3: return d * ORB_R)
	_cache["orb"] = b.commit()
	return _cache["orb"]


static func _glow_mesh() -> ArrayMesh:
	if _cache.has("glow"):
		return _cache["glow"]
	var b := K.Bag.new()
	b.use(["hand.l"])
	b.group()
	b.paint(Color(1, 1, 1), 1.0)
	b.blob(orb_c(), 10, 18, func(d: Vector3) -> Vector3: return d * GLOW_R)
	_cache["glow"] = b.commit()
	return _cache["glow"]


static func _orb_params() -> Dictionary:
	return {"blue_col": Color(blue).linear_to_srgb(), "glow_col": Color(PALETTE["glow"]).linear_to_srgb(),
			"hot_col": Color(PALETTE["glow_hot"]).linear_to_srgb(), "centre": orb_c(), "radius": ORB_R}


static func orb_material() -> ShaderMaterial:
	return K.material("warden_orb", ORB_SHADER, _orb_params())


static func glow_material() -> ShaderMaterial:
	var p := _orb_params()
	p["radius"] = GLOW_R
	p["orb_r"] = ORB_R
	return K.material("warden_orb_glow", GLOW_SHADER, p)


const ORB_COMMON := """
varying vec3 rp;
uniform vec3 blue_col; uniform vec3 glow_col; uniform vec3 hot_col; uniform vec3 centre; uniform float radius;
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
// the swirl inside it: bands winding round its upright, turning, twisting with height (q on the unit sphere)
float swirl(vec3 q, float t) {
	float a = atan(q.z, q.x);
	float h = q.y;
	float s1 = sin(3.0 * a + 5.0 * h - t * 1.7 + 1.6 * sin(t * 0.6 + h * 3.0));
	float s2 = sin(-2.0 * a + 7.0 * h + t * 1.1 + 2.0);
	return 0.5 + 0.35 * s1 + 0.15 * s2;
}
"""

const ORB_SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
""" + ORB_COMMON + """
void vertex() {
	rp = CUSTOM0.xyz;
}
void fragment() {
	vec3 q = normalize(rp - centre);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	// the swirl seen at two depths (the inner one smaller and turning the other way): a glassy sphere with light in it
	float s_out = swirl(q, TIME);
	vec3 qi = vec3(q.x * cos(0.8) - q.z * sin(0.8), q.y, q.x * sin(0.8) + q.z * cos(0.8));
	float s_in = swirl(qi * 1.3, -TIME * 0.8 + 3.0);
	float band = smoothstep(0.62, 0.95, s_out) * 0.8 + smoothstep(0.7, 1.0, s_in) * 0.6 * facing;
	float core = pow(facing, 2.5);
	vec3 lighter = mix(blue_col, glow_col, 0.55);
	vec3 c = mix(blue_col, lighter, band * 0.8);
	c = mix(c, hot_col, core * 0.35 + band * core * 0.3);
	ALBEDO = L(blue_col) * 0.4;
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	METALLIC = 0.0;
	float pulse = 0.85 + 0.15 * sin(TIME * 2.1);
	EMISSION = L(c) * (1.4 + 2.2 * core + 1.6 * band) * pulse + L(glow_col) * pow(1.0 - facing, 3.0) * 1.2;
}
"""

const GLOW_SHADER := """
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_back, fog_disabled, shadows_disabled;
""" + ORB_COMMON + """
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float orb_r;
varying vec3 cv;
varying float rv;
void vertex() {
	rp = CUSTOM0.xyz;
	// the orb's middle and radius in view space (the shell is a sphere: in from each point along its normal)
	vec3 nv = (MODELVIEW_MATRIX * vec4(normalize(NORMAL), 0.0)).xyz;
	cv = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - nv * radius;
	rv = orb_r * length(nv);
}
void fragment() {
	// a soft halo round the orb: brightest just outside its edge, fading out to the shell's rim, wisps turning in it
	vec3 q = normalize(rp - centre);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float inner = orb_r / radius;
	float r = sqrt(max(1.0 - facing * facing, 0.0));    // how far out from the middle this point looks, 0..1
	float halo = smoothstep(1.0, inner, r) * smoothstep(inner * 0.75, inner * 1.05, r);
	float w = swirl(q, TIME * 0.7 + 5.0);
	halo *= 0.65 + 0.5 * smoothstep(0.55, 0.95, w);
	// only over what lies well behind the orb (the sky, the ground, his far side): never over the hand holding it
	vec4 sp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
	float behind = cv.z - sp.z / sp.w;
	halo *= smoothstep(rv * 1.1, rv * 1.7, behind);
	vec3 lit = L(glow_col) * halo * 0.55 * (0.85 + 0.15 * sin(TIME * 2.1));
	// there is as much of it as it shows: with nothing behind it, in the Wardrobe, it stood there black (the light it adds is lit, whatever ALPHA is)
	ALPHA = pow(clamp(max(lit.r, max(lit.g, lit.b)), 0.000001, 1.0), 0.227);
	ALBEDO = lit / ALPHA;
}
"""


# ---------------- wings: long, white, dark grey tips, in span sections (guardian_paladin.gd's articulated build) ----------------

const WING_ROOT := Vector3(0.085, 1.715, -0.178)
const WING_SCALE := 1.46
const G_ELBOW := Vector2(0.2, 0.31)
const G_WRIST := Vector2(0.45, 0.66)
const G_HAND := Vector2(0.69, 0.62)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := K.material("warden_wing", WING_SHADER, {"white_col": Color("#fbfbfa").linear_to_srgb(),
			"shade_col": Color("#d6d8dc").linear_to_srgb(), "under_col": Color("#e8e9eb").linear_to_srgb(),
			"tip_col": Color("#1e2128").linear_to_srgb(), "tip_light_col": Color("#4f545e").linear_to_srgb()})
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
	return Vector3(p.x, p.y, p.z - 0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out)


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
		return lerpf(-1.56, -1.36, t / T_WRIST)
	return lerpf(-1.38, -0.6, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.95))


static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


static func _thick(t: float) -> float:
	return 0.62 * lerpf(1.0, 0.5, smoothstep(0.5, 1.0, t))


static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


# One feather: UV = (across -1..1, along 0..1), UV2 = (seed, length), COLOR.r = where along the wing it is, part = kind
# (0 primary, 1 secondary, 2 covert (2.25 a primary covert, whose tip greys a little), 3 the leading edge).
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0, em := 0.0) -> void:
	b.group()
	b.paint(Color(pos, 0.0, 0.0, 1.0), kind)
	var perp := Vector2(-dir.y, dir.x)
	var idx := []
	for u: float in us:
		var w: float
		if shape == 0:
			w = hw * (0.5 + 0.5 * smoothstep(0.0, 0.16, u)) * (1.0 - 0.32 * em * smoothstep(0.42, 0.72, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.7, 0.0) / 0.3, 2.0)))
		elif shape == 1:
			w = hw * (0.55 + 0.45 * smoothstep(0.0, 0.14, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.8, 0.0) / 0.2, 2.0)))
		else:
			w = hw * (0.62 + 0.38 * smoothstep(0.0, 0.3, u))
			w *= sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.5, 0.0) / 0.5, 2.0)))
		var c := root + dir * len * u - perp * len * curve * u * u
		var row := []
		for v: float in vs:
			var q: Vector2 = c + perp * w * v * (outer if v > 0.0 else 1.0)
			var zz := z - cup * len * (1.0 - v * v) + drop * pow(u, 1.5)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz)) * WING_SCALE, Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


const US_PRIMARY := [0.0, 0.2, 0.4, 0.58, 0.74, 0.88, 0.97, 1.0]
const US_SECONDARY := [0.0, 0.22, 0.44, 0.64, 0.8, 0.92, 1.0]
const US_COVERT := [0.0, 0.55, 0.86, 1.0]
const VS_FLIGHT := [-1.0, -0.3, 0.3, 1.0]
const VS_COVERT := [-1.0, 0.0, 1.0]


static func _wing_meshes(side: float) -> Array:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags:
		bg.use(["chest"])
	# primaries: eleven, long, from the hand, fanned and separate at their tips
	for i in 11:
		var s := float(i) / 10.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.42, -0.6, pow(s, 0.95))
		var len := lerpf(0.58, 0.95, s) - 0.08 * pow(s, 5.0)
		var z := (0.001 + 0.007 * s) * _thick(t)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.041, 0.5, z, 0, 0.0, K.hash1(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, 0.045 * len * _thick(t), 0.03, smoothstep(0.6, 1.0, s))
	# secondaries and tertials, hanging from the forearm and arm
	for i in 21:
		var f := float(i) / 20.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := lerpf(0.58, 0.5, smoothstep(0.0, 0.6, f)) + 0.05 * smoothstep(0.75, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t)
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.045, 0.78, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, 0.015)
	# coverts above (face 1) and beneath (face -1): [row, offset behind the edge, length, half width, count, t from, t to,
	# layer depth]
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.1, 0.22, 0.035, 21, 0.01, T_WRIST - 0.01, 0.013],
			["primary", 0.045, 0.21, 0.027, 10, T_WRIST + 0.005, 0.97, 0.016],
			["median", 0.068, 0.14, 0.031, 16, 0.0, T_WRIST - 0.02, 0.021],
			["lesser", 0.036, 0.09, 0.028, 14, 0.0, T_WRIST - 0.02, 0.029],
			["marginal", 0.012, 0.062, 0.022, 18, 0.0, 0.975, 0.037],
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
				var len: float = float(r[2]) * lerpf(1.0, 0.8, smoothstep(T_WRIST, 1.0, t))
				var z := (-float(r[7]) * face + _stagger(t, face)) * _thick(t)
				var kind := 2.0 + (0.25 if r[0] == "primary" else 0.0)
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.9, z, 2, kind,
						K.hash1(i * 7.3 + float(r[1]) * 131.0 + face), t, US_COVERT, VS_COVERT, 0.008 * face, 0.002 * face)
		for i in 3:
			var t := T_WRIST + 0.01
			var a := -0.18 - 0.12 * i
			_vane(bags[2], side, _edge(t) + _edge_dn(t) * (0.006 + 0.006 * i), Vector2(cos(a), sin(a)), 0.078 - 0.012 * i, 0.015,
					0.6, (-0.05 * face - 0.002 * i * face) * _thick(t), 2, 2.0, K.hash1(i + 40.0 + face), t, US_COVERT, VS_COVERT,
					0.01 * face, 0.002 * face)
	_edge_tube(bags, side)
	var out := []
	for bg in bags:
		out.append(bg.commit_rigid())
	_cache[key] = out
	return out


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
			var az := 0.048 * _thick(t) * endk
			var cen := e + dn * 0.012
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				b.paint(Color(t, 0.0, 0.0, 1.0), 3.0)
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
uniform vec3 white_col; uniform vec3 shade_col; uniform vec3 under_col; uniform vec3 tip_col; uniform vec3 tip_light_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
}

uint hu(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h1(float n) { return float(hu(uint(n * 4096.0 + 77.0)) & 65535u) / 65535.0; }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	bool dorsal = FRONT_FACING;
	vec3 col = dorsal ? white_col : under_col;
	float grey = 0.0;
	if (kind > 2.9) {
		// the leading edge: small scalloped feathers, white
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(sp.x));
		col *= mix(0.95 + 0.06 * smoothstep(0.15, 0.5, sc), 0.98, scf);
	} else {
		float av = abs(v);
		float jit = (h1(seed * 13.0) - 0.5) * 0.08;
		if (kind < 0.5) {
			// primaries: the outer ones dark grey over more of their length (A48's dark tips), a soft edge to the white
			float from = mix(0.62, 0.36, vc.r) + jit;
			grey = smoothstep(from, from + 0.2, u + av * 0.06);
		} else if (kind < 1.5) {
			// secondaries: grey tips, shorter toward his body
			float from = mix(0.7, 0.84, vc.r) + jit;
			grey = smoothstep(from, from + 0.14, u + av * 0.04) * mix(0.95, 0.55, vc.r);
		} else if (kind > 2.1 && kind < 2.9) {
			// the primary coverts: a pale grey tip
			grey = smoothstep(0.62, 0.98, u) * 0.35;
		}
		col = mix(col, shade_col, smoothstep(0.75, 1.0, u) * 0.2);
		vec3 tc = mix(tip_light_col, tip_col, smoothstep(0.0, 0.7, grey));
		col = mix(col, tc, grey);
		float ph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(ph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.965 + 0.05 * barbs;
		float rw = mix(0.05, 0.012, u);
		float rl = (1.0 - smoothstep(rw, rw + 1.5 * fwidth(v), av)) * (1.0 - smoothstep(0.8, 0.97, u));
		// the rachis: a fine pale line (darker in the grey)
		col = mix(col, mix(vec3(0.9, 0.9, 0.88), tip_light_col * 0.8, grey), rl * 0.55);
		col *= 1.0 - 0.13 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.7 : 1.0);
		col *= 1.0 - 0.06 * smoothstep(0.7, 1.0, av);
		col *= 0.975 + 0.045 * h1(seed * 29.0);
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.8, 0.6, grey);
	SPECULAR = 0.3;
	BACKLIGHT = vec3(0.12, 0.12, 0.12) * (1.0 - grey * 0.8);
}
"""


# ---------------- the material ----------------

static func material(two_sided: bool) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()
	params["blue_col"] = Color(blue).linear_to_srgb()
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")
	return K.material("warden" + ("2" if two_sided else ""), head + SHADER.replace("$CONSTS", H.shader_consts()), params)


const SHADER := """
uniform vec3 white_col; uniform vec3 white_dark_col; uniform vec3 steel_col; uniform vec3 steel_dark_col;
uniform vec3 gold_col; uniform vec3 gold_light_col; uniform vec3 gold_dark_col;
uniform vec3 suit_col; uniform vec3 suit_dark_col; uniform vec3 glove_col; uniform vec3 glove_dark_col;
uniform vec3 leather_col; uniform vec3 leather_dark_col; uniform vec3 cloth_col; uniform vec3 cloth_dark_col;
uniform vec3 glow_col; uniform vec3 glow_hot_col; uniform vec3 void_col; uniform vec3 blue_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying vec2 uvb;

$CONSTS

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	uvb = UV2;
}

// integer-hash noise (never the sin hash for lattice noise)
uint hu(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v.x ^= v.x >> 16u; v.y ^= v.y >> 16u; v.z ^= v.z >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v.x ^ v.y ^ v.z;
}
float hi(ivec3 c) { return float(hu(uvec3(c)) & 16777215u) / 16777215.0; }
float n3(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hi(i), hi(i + ivec3(1, 0, 0)), f.x), mix(hi(i + ivec3(0, 1, 0)), hi(i + ivec3(1, 1, 0)), f.x), f.y),
			mix(mix(hi(i + ivec3(0, 0, 1)), hi(i + ivec3(1, 0, 1)), f.x), mix(hi(i + ivec3(0, 1, 1)), hi(i + ivec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return 0.5 * n3(p) + 0.3 * n3(p * 2.1 + 3.1) + 0.2 * n3(p * 4.3 + 7.7); }
bool is(float id) { return abs(part - id) < 0.5; }
vec3 L(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
// 1 where d < w, antialiased
float lin(float d, float w) { float f = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - f, w + f, d); }

// a woven cloth's fine grain (rest position)
float weave(vec3 p) {
	return n3(vec3((p.x + p.z) * 650.0, p.y * 150.0, 1.0)) * 0.5 + n3(vec3((p.x - p.z) * 150.0, p.y * 650.0, 2.0)) * 0.5;
}

// the blue wool: deep, a soft velvet sheen at grazing angles, the fold valleys darker
vec3 blue_wool(vec3 p, float facing, float grain) {
	// (the blue exactly as given: #002055 navy where the light falls on it)
	vec3 navy = blue_col;
	vec3 c = navy * (0.9 + 0.2 * fbm(p * 18.0)) * (0.95 + 0.08 * grain);
	vec3 sheen = mix(navy * 2.6, vec3(0.36, 0.48, 0.8), 0.25);
	return mix(c, sheen, pow(max(1.0 - facing, 0.0), 2.5) * 0.45);
}

void fragment() {
	vec3 col = white_col;
	float rough = 0.5;
	float metal = 0.0;
	float spec = 0.45;
	float shine = 0.0;
	vec3 emit = vec3(0.0);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float gold = is(2.0) ? 1.0 : 0.0;
	float engrave = 0.0;
	bool plate = is(1.0) || is(10.0);
	vec3 backlight = vec3(0.0);

	if (is(0.0)) {
		// the undersuit: dark charcoal twill
		float tw = n3(vec3((rp.x + rp.y + rp.z) * 420.0, (rp.x - rp.y) * 60.0, 3.0));
		col = mix(suit_dark_col, suit_col, 0.65 + 0.3 * tw) * (0.9 + 0.15 * fbm(rp * 20.0));
		rough = 0.82;
		spec = 0.3;
	} else if (is(3.0)) {
		col = leather_col * (0.82 + 0.22 * fbm(vec3(UV.x * 60.0, UV.y * 6.0, rp.z * 30.0)));
		col = mix(col, leather_dark_col, smoothstep(0.75, 1.0, abs(UV.y * 2.0 - 1.0)) * 0.6);
		rough = 0.62;
		spec = 0.32;
	} else if (is(6.0)) {
		// gloves: dark leather, a soft shine on the knuckles
		col = mix(glove_dark_col, glove_col, 0.55 + 0.35 * fbm(rp * 180.0));
		rough = 0.55;
		spec = 0.4;
	} else if (is(7.0)) {
		// a gem: deep blue crystal with light inside; the chest's big one shows a glowing glyph (a blade of light with
		// a crossbar) in its middle
		vec2 q = UV - 0.5;
		float d = length(q) * 2.0;
		float facet = 0.5 + 0.5 * sin(atan(q.y, q.x) * 6.0);
		vec3 c = mix(glow_col, blue_col * 2.0, smoothstep(0.1, 0.95, d));
		c = mix(c, glow_hot_col, (1.0 - smoothstep(0.0, 0.45, d)) * 0.55);
		c *= 0.85 + 0.25 * facet * smoothstep(0.3, 0.9, d);
		float glyph = 0.0;
		if (vcol.g > 0.5) {
			float blade = lin(abs(q.x), 0.03 * (1.0 - smoothstep(0.0, 0.36, abs(q.y)))) * step(abs(q.y), 0.36);
			float bar = lin(abs(q.y - 0.1), 0.022) * step(abs(q.x), 0.15);
			glyph = max(blade, bar);
			c = mix(c, glow_hot_col, glyph);
		}
		col = c;
		float pulse = 0.88 + 0.12 * sin(TIME * 1.9 + rp.y * 4.0);
		emit = L(c) * (1.3 + 1.6 * glyph) * pulse;
		rough = 0.12;
		spec = 0.75;
		shine = 0.3;
	} else if (is(5.0)) {
		// ---- the cowl: blue wool, its lip's crest and the folds' ridges catching a little light
		float gr = weave(rp);
		col = blue_wool(rp, facing, gr);
		col *= 0.92 + 0.12 * smoothstep(-0.5, 0.7, wn.y);
		if (!FRONT_FACING) { col *= 0.55; }
		rough = 0.88;
		spec = 0.25;
	} else if (is(4.0)) {
		// ---- the cape: white wool, a gold border down its sides and along its hem, lined in the blue
		float gr = weave(rp);
		float u = UV.x;
		float v = UV.y;
		if (FRONT_FACING) {
			col = cloth_col * (0.92 + 0.08 * gr) * (0.94 + 0.07 * fbm(rp * 12.0));
			col = mix(col, cloth_dark_col, 0.25 * (1.0 - smoothstep(-0.6, 0.4, wn.y)));
			float border = max(smoothstep(0.915, 0.93, abs(u)), smoothstep(0.955, 0.965, v));
			float fine = max(lin(abs(abs(u) - 0.88), 0.005) * step(v, 0.94), lin(abs(v - 0.925), 0.0045) * step(abs(u), 0.885));
			float g2 = max(border, fine * 0.9);
			col = mix(col, gold_col * (0.9 + 0.12 * gr), g2);
			metal = g2 * 0.5;
			rough = mix(0.85, 0.35, g2);
			shine = g2 * 0.3;
			backlight = L(cloth_col) * 0.18;
		} else {
			col = blue_wool(rp, facing, gr) * 0.85;
			rough = 0.85;
		}
		spec = 0.28;
	} else if (is(9.0)) {
		// ---- the tabard (UV: across -1..1, down from its top in metres; UV2.x height over the hem): a blue panel down
		// the middle between white ones, gold borders, a gold chevron at the top of the blue
		float u = UV.x;
		float ax = abs(u);
		float gr = weave(rp);
		vec3 white = cloth_col * (0.92 + 0.08 * gr) * (0.94 + 0.07 * fbm(rp * 12.0));
		vec3 blu = blue_wool(rp, facing, gr);
		float mid = 1.0 - smoothstep(0.355, 0.37, ax);
		col = mix(white, blu, mid);
		float border = max(smoothstep(0.88, 0.9, ax), lin(uvb.x, 0.02));
		border = max(border, lin(UV.y, 0.014));
		float seam = lin(abs(ax - 0.37), 0.022);
		float fine = lin(abs(ax - 0.8), 0.008) * step(0.03, UV.y) * step(0.04, uvb.x);
		float fine2 = lin(abs(uvb.x - 0.045), 0.0035) * step(0.37, ax) * step(ax, 0.8);
		// the chevron: a gold V across the blue under its top, and a fine line down its middle ending in a diamond
		float yv = UV.y - 0.045 - ax * 0.11;
		float chev = lin(abs(yv), 0.007) * step(ax, 0.37);
		float stem = lin(ax, 0.012) * step(0.09, UV.y) * step(0.1, uvb.x);
		vec2 dq = vec2(ax * 0.11, uvb.x - 0.11);
		float dia = lin(abs(dq.x) / 0.022 + abs(dq.y) / 0.03, 1.0);
		float g2 = max(max(max(border, seam), max(fine, fine2) * 0.9), max(chev, max(stem * 0.8, dia)));
		col = mix(col, gold_col * (0.92 + 0.1 * gr), g2);
		if (!FRONT_FACING) { col = mix(white, blu, mid) * 0.5; g2 = 0.0; }
		metal = g2 * 0.5;
		rough = mix(0.86, 0.35, g2);
		shine = g2 * 0.3;
		spec = 0.28;
		backlight = L(cloth_col) * 0.15 * (1.0 - mid);
	} else if (is(8.0)) {
		// ---- the hood: crisp white wool, a stitched seam up the back over the top, gold piping round the lip; inside,
		// darkness and the eyes
		float gr = weave(rp);
		col = cloth_col * (0.92 + 0.08 * gr) * (0.95 + 0.06 * fbm(rp * 14.0));
		col = mix(col, cloth_dark_col, 0.22 * (1.0 - smoothstep(-0.5, 0.5, wn.y)));
		rough = 0.86;
		spec = 0.28;
		backlight = L(cloth_col) * 0.12;
		if (rp.y > HC.y - 0.02 && rp.z < HC.z + 0.1 && vcol.r <= 0.0) {
			float sx = abs(rp.x);
			col *= 0.8 + 0.2 * smoothstep(0.001, 0.0028, sx);
			float st = step(0.5, fract((rp.y - rp.z) / 0.011)) * lin(abs(sx - 0.0042), 0.0011);
			col = mix(col, cloth_dark_col, st * 0.6);
		}
		float ins = UV.x;
		// gold piping on the outside, a little back from the lip's roll
		float pipe = lin(abs(ins + 0.112), 0.011) * smoothstep(-0.3, 0.2, rp.z - HC.z);
		col = mix(col, gold_col * (0.92 + 0.1 * gr), pipe);
		metal = pipe * 0.5;
		shine = pipe * 0.3;
		rough = mix(rough, 0.35, pipe);
		if (vcol.g > 0.5) {
			// the capelet: a gold band just above its hem (UV2.y 0 at the hood .. 1 the hem), a fine line above it
			float band = lin(abs(uvb.y - 0.93), 0.022) + lin(abs(uvb.y - 0.86), 0.006) * 0.9;
			band = clamp(band, 0.0, 1.0) * step(uvb.y, 1.0);
			col = mix(col, gold_col * (0.92 + 0.1 * gr), band);
			metal = max(metal, band * 0.5);
			shine = max(shine, band * 0.3);
			rough = mix(rough, 0.35, band);
		}
		float m = vcol.r > 0.0 ? smoothstep(0.0, 0.16, ins) : 0.0;
		if (m > 0.0) {
			// the lip rolled back on itself, a faint blue light on it from inside; then into the dark
			float dk = smoothstep(0.08, 0.42, m);
			col = mix(col, void_col, dk);
			emit += L(glow_col) * 0.012 * smoothstep(0.15, 0.4, m) * (1.0 - smoothstep(0.55, 0.9, m));
			backlight *= 1.0 - dk;
			rough = mix(rough, 1.0, dk);
			spec = mix(spec, 0.0, dk);
			if (m > 0.55) {
				vec2 f = vec2(rp.x - HC.x, rp.y - HC.y);
				// the eyes: narrow almonds, the inner end a touch lower; a slow blink now and then
				vec2 q = vec2(abs(f.x) - EYE.x, f.y - EYE.y);
				q = vec2(q.x * cos(EYE_TILT) + q.y * sin(EYE_TILT), -q.x * sin(EYE_TILT) + q.y * cos(EYE_TILT));
				float bt = fract(TIME * 0.11 + 0.37);
				float blink = smoothstep(0.0, 0.012, abs(bt - 0.5));
				q.y /= max(blink, 0.08);
				float R = (EYE_L * EYE_L + EYE_H * EYE_H) / (2.0 * EYE_H);
				float off = R - EYE_H;
				float de = max(length(q - vec2(0.0, -off)) - R, length(q + vec2(0.0, -off)) - R);
				de *= max(blink, 0.08);
				float eye_in = 1.0 - smoothstep(-0.0012, 0.0008, de);
				float eye_hot = 1.0 - smoothstep(-0.0045, -0.001, de);
				float halo = exp(-max(de, 0.0) / 0.0075) * (1.0 - eye_in);
				float breathe = 0.9 + 0.1 * sin(TIME * 1.3);
				col = mix(col, mix(glow_col, glow_hot_col, eye_hot), eye_in);
				emit += (L(glow_col) * (eye_in * 1.7 + halo * 0.3) + L(glow_hot_col) * eye_hot * 1.0) * breathe * 0.5;
			}
		}
		if (!FRONT_FACING && m <= 0.0) { col *= 0.35; }
	}

	if (plate) {
		// plate: pearl-white enamel or pale steel by its tone (COLOR.r), shaded toward its turning edges and undersides,
		// a faint cool sheen at grazing angles
		float tone = vcol.r;
		if (is(1.0) && vcol.g > 0.5 && rp.y > 1.4 && rp.y < 1.9) {
			// the cuirass: white enamel all over, a gold line along a chevron across the belly
			float cy = 1.545 + 0.55 * abs(rp.x) * step(0.0, rp.z) + (rp.z < 0.0 ? 0.04 : 0.0);
			tone = 1.0;
			gold = max(gold, lin(abs(rp.y - cy - 0.012), 0.0032));
			engrave = max(engrave, lin(abs(rp.y - cy + 0.006), 0.0012) * 0.5);
		}
		vec3 base = mix(steel_col, white_col, tone);
		vec3 dark = mix(steel_dark_col, white_dark_col, tone);
		col = base * (0.96 + 0.06 * fbm(rp * 40.0));
		col = mix(dark, col, 0.4 + 0.6 * pow(facing, 0.55));
		col *= 0.84 + 0.16 * smoothstep(-0.7, 0.6, wn.y);
		col += vec3(0.02, 0.03, 0.05) * pow(1.0 - facing, 2.0);
		rough = mix(0.3, 0.26, tone);
		metal = mix(0.45, 0.0, tone);
		spec = 0.45;
		shine = mix(0.3, 0.12, tone);
		if (is(10.0)) {
			// lames: gold along their foot (UV.y near 1), an engraved line just inside it, shaded where each tucks under
			gold = max(gold, smoothstep(0.84, 0.9, UV.y));
			engrave = max(engrave, lin(abs(UV.y - 0.76), 0.03) * 0.5);
			col *= 1.0 - 0.28 * (1.0 - smoothstep(0.0, 0.12, UV.y));
		}
	}

	if (gold > 0.0) {
		vec3 gc = gold_col * (0.92 + 0.1 * fbm(rp * 60.0));
		gc = mix(gc, gold_light_col, pow(facing, 4.0) * 0.25);
		gc = mix(gc, gold_dark_col * 0.7, engrave);
		col = mix(col, gc, gold);
		rough = mix(rough, 0.27, gold);
		metal = mix(metal, 0.55, gold);
		shine = mix(shine, 0.55, gold);
		spec = mix(spec, 0.5, gold);
		emit += L(gc) * gold * 0.04;
	} else {
		col = mix(col, col * 0.7, engrave * 0.5);
	}

	// the fake mirror: what a polished surface would show of a bright sky above and the ground below
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sky = smoothstep(-0.2, 0.5, r.y);
	vec3 env = mix(vec3(0.3, 0.29, 0.28), vec3(0.95, 0.97, 1.0), sky);
	env += vec3(1.0, 0.98, 0.92) * 0.5 * exp(-pow(abs((r.y - 0.08) / 0.07), 2.0));
	ALBEDO = L(col);
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = emit + L(col * env) * shine * 0.2;
	BACKLIGHT = backlight;
}
"""
