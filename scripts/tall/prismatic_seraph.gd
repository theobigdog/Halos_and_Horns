# The Prismatic Seraph angel (the Prismatic pair, Ted's note 4, Dec 8: "a new 'prismatic' set of skins based on these
# gemini-generated images"; her picture is tools/previews/concepts/prismatic/prismatic_angel_ref.png, the brief: the
# character in the picture, in the game's tall stylized look). Her twin is the Prismatic Fiend (prismatic_fiend.gd): the
# two share one rainbow (`spectrum` in the shaders: red, orange, yellow, green, blue, violet), hers pure and pearlescent.
#   - head (prismatic_seraph_head.gd): long white hair, a calm strong face, pale grey-blue eyes;
#   - pearlescent white plate with gold edges whose surfaces shimmer with a rainbow (a thin film: the colour moves with the
#     angle you see it at, `film` in SHADER): a breastplate (the figure's torso, painted: gold-edged yoke, underbust arc,
#     abdomen lames, side plates), a high standing collar, big rounded pauldrons in three lames, vambraces, cuisses,
#     knee cops, greaves and sabatons; diamond-cut gems in gold settings at her throat, on the belt buckle, the tasset,
#     the pauldrons, the vambraces and the knee cops (their fire flashes every colour as she turns);
#   - white sleeves, pearl-white gloves, quilted silver-lilac hose under the leg plates;
#   - a brown leather belt at her waist with a gold-set diamond buckle, a pointed tasset hanging from it, a sword belt
#     slung across her hips;
#   - a long white surcoat from the belt to her shins, open down the front, gold-edged, gold runes embroidered round the
#     hem, its hems bleeding up into a watercolour rainbow; it swings on Krampus's four coat panels (krampus.gd
#     CoatPanels: the helper bones every tall skeleton already has), so her legs stride through its opening;
#   - a trailing scarf knotted at her right hip, its two long tails running from white into rainbow and stirring (the
#     vertex shader pushes them out from the coat only, never in);
#   - a crystal sword sheathed at her left hip (rigid on the hips): a pearl scabbard with a crystal window showing the
#     blade, gold locket, bands and chape, a gold cross-guard with a diamond, a crystal grip and a diamond pommel;
#   - crown (crown()): her own halo, three crossed rainbow orbits round a bright four-pointed star, colour running round
#     each ring, glints travelling along them;
#   - wings (wings()): rainbow wings in span sections (Arm, Forearm, Hand) for the articulated wing system (built as
#     storm_seraph.gd's): red and orange at the tips through yellow, green and blue to violet at the root, a white sheen
#     over them that shifts with the view.
# Her figure is tall_figure.gd's (F): everything on the body is placed with F's surface helpers and skinned by F.rule;
# the tasset by F.skirt_rule; the surcoat, the slung belt and the scarf by _coat_w (the body at the waist, the coat
# panels below). Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left, the T-pose), skinned by
# K's Bag. One shader (SHADER) paints the body from each vertex's rest position, part id, COLOR and UVs.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/prismatic_seraph_head.gd")
const KR = preload("res://scripts/tall/krampus.gd")
const NAME := "PrismaticSeraph"
const LABEL := "Prismatic Seraph"
const ROLE := "angel"
const CROWN := "prismatic_orbits"
const CROWN_LABEL := "Prismatic Orbits"

# Colours as seen (the shaders turn them linear). Her skin is her head's (H.PALETTE).
const PALETTE := {
	"skin": "#f5ded2",
	"pearl": "#f4f2f7", "pearl_shade": "#aeaac2", "pearl_hi": "#ffffff",
	"gold": "#e3b957", "gold_dark": "#7d5717", "gold_hi": "#fff0b8",
	"cloth": "#f8f6f3", "cloth_shade": "#c7c2d2",
	"sleeve": "#f1eff5", "quilt": "#b4b0c6", "quilt_dark": "#6d6982",
	"leather": "#7c5839", "leather_dark": "#3c2817",
	"glove": "#eeecf3", "crystal": "#e4f1ff",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_PLATE := 1.0       # pearl plate: COLOR.a says which piece (A_*)
const P_BODICE := 2.0      # the torso: the breastplate (and the fauld below the belt)
const P_COAT := 3.0        # the surcoat: UV.x round it from her right front edge (m), UV.y height, UV2.x the row's length
const P_GEM := 4.0         # a diamond: UV.x its facet's number
const P_SLEEVE := 5.0
const P_GOLD := 6.0
const P_QUILT := 7.0       # the hose under the leg plates
const P_LEATHER := 8.0     # COLOR.a 1 the belt, 0.5 the slung sword belt
const P_GLOVE := 9.0
const P_SCARF := 10.0      # UV.y along a tail (0 the knot .. 1 its end), UV.x across, UV2.x the tail's own seed
const P_CRYSTAL := 11.0    # the sword's grip and the blade seen through the scabbard's window

const A_CAP := 1.0         # a pauldron's cap
const A_LAME := 0.8        # a pauldron's lames
const A_VAMB := 0.6
const A_GREAVE := 0.5
const A_CUISSE := 0.45
const A_POLEYN := 0.4
const A_SABATON := 0.35
const A_TASSET := 0.3
const A_COLLAR := 0.25
const A_SCABBARD := 0.2    # (UV.x round its section from the outward face, UV.y along it from the mouth)

# Her legs keep most of their swing under the open surcoat (gown_modifier.gd, before the rig's crouch).
const LEG_SWING := {
	"keep": {"upperleg.l": 0.88, "upperleg.r": 0.88, "lowerleg.l": 0.85, "lowerleg.r": 0.85},
	"crouched": {"upperleg.l": 0.6, "upperleg.r": 0.6, "lowerleg.l": 0.7, "lowerleg.r": 0.7},
}

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	var m := material(skin, false)
	var panels: bool = KR.CoatPanels.ensure_bones(sk)    # (before the first K.put makes the skin)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "Prism_Body", _body_mesh(), m)
			K.put(sk, "Prism_Armour", _armour_mesh(), m)
		"lower":
			K.put(sk, "Prism_Legs", _legs_mesh(), m)
			K.put(sk, "Prism_Coat", KR.CoatPanels.remapped(_coat_mesh(), sk, panels), material(skin, true))
			K.hang(sk, "hips", "Prism_Sword", _sword_mesh(), m)
			if panels and sk.get_node_or_null("CoatPanels") == null:
				var cp: SkeletonModifier3D = KR.CoatPanels.new()
				cp.name = "CoatPanels"
				sk.add_child(cp)
			var swing: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			swing.name = "CoatStride"
			swing.set("keep", LEG_SWING["keep"])
			swing.set("crouched", LEG_SWING["crouched"])
			sk.add_child(swing)


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ small tools

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# A diamond-cut gem (a lozenge seen face on) at c facing n, `up` its long axis: hw / hh its half width / height at the
# girdle, `h` how high its table stands; set in a gold bezel (a lozenge frame) unless bezel is 0. Every facet its own
# smoothing group, so they flash.
static func _diamond(b, c: Vector3, n: Vector3, up: Vector3, hw: float, hh: float, h: float, bezel := 0.25) -> void:
	var nn := n.normalized()
	var uu := (up - nn * up.dot(nn)).normalized()
	var rt := uu.cross(nn).normalized()
	var corners := [c + uu * hh, c + rt * hw, c - uu * hh, c - rt * hw]
	if bezel > 0.0:
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		var outer := [c + uu * hh * (1.0 + bezel) + nn * 0.001, c + rt * hw * (1.0 + bezel * 1.4) + nn * 0.001,
				c - uu * hh * (1.0 + bezel) + nn * 0.001, c - rt * hw * (1.0 + bezel * 1.4) + nn * 0.001]
		for j in 4:
			var j2 := (j + 1) % 4
			b.group()
			var top0: Vector3 = (corners[j] as Vector3) + nn * h * 0.3
			var top1: Vector3 = (corners[j2] as Vector3) + nn * h * 0.3
			var o: Vector3 = ((outer[j] + outer[j2]) * 0.5 - c) as Vector3
			var i0: int = b.add(outer[j])
			var i1: int = b.add(outer[j2])
			var i2: int = b.add(top1)
			var i3: int = b.add(top0)
			b.tri(i0, i1, i2, o.normalized() + nn)
			b.tri(i0, i2, i3, o.normalized() + nn)
	b.paint(Color(1, 1, 1, 1), P_GEM)
	var table := []
	for p: Vector3 in corners:
		table.append(c + (p - c) * 0.45 + nn * h)
	var girdle := []
	for p: Vector3 in corners:
		girdle.append(p + nn * h * 0.3)
	for j in 4:
		var j2 := (j + 1) % 4
		var o: Vector3 = (((girdle[j] + girdle[j2]) * 0.5 - c) as Vector3).normalized() + nn
		b.group()
		var f := float(j)
		b.tri(b.add(girdle[j], Vector2(f, 0)), b.add(girdle[j2], Vector2(f, 0)), b.add(table[j2], Vector2(f, 0)), o)
		b.group()
		b.tri(b.add(girdle[j], Vector2(f + 4.0, 0)), b.add(table[j2], Vector2(f + 4.0, 0)), b.add(table[j], Vector2(f + 4.0, 0)), o)
	b.group()
	var t0: int = b.add(table[0], Vector2(8, 0))
	var t1: int = b.add(table[1], Vector2(8, 0))
	var t2: int = b.add(table[2], Vector2(8, 0))
	var t3: int = b.add(table[3], Vector2(8, 0))
	b.tri(t0, t1, t2, nn)
	b.tri(t0, t2, t3, nn)
	# (its back, sunk under the setting)
	b.group()
	var back: int = b.add(c - nn * 0.002)
	for j in 4:
		b.tri(back, b.add(girdle[j]), b.add(girdle[(j + 1) % 4]), -nn)


# A rounded gold rim along a path (closed or not).
static func _rim(b, path: Array, r: float, up := Vector3.UP, sides := 4) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	var clean := [path[0]]
	for p: Vector3 in path:
		if p.distance_to(clean[clean.size() - 1]) > 0.0015:
			clean.append(p)
	if clean.size() < 2:
		return
	b.round_tube(clean, up, sides, func(_t: float) -> float: return r, true)


# ================================================================ the body: breastplate (torso), sleeves, gloves

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the torso, one piece: the figure's fitted-cloth surface; the shader paints the breastplate on it (all of it: her
	# collar covers the neck's join)
	b.paint(Color(1, 1, 1, 1), P_BODICE)
	F.torso(b, 48, 1.0, 0.0, 1.395, F.TOP_Y)
	F.torso(b, 16, 1.0, 0.0, F.CROTCH_Y, 1.395)
	# white sleeves and pearl gloves (the figure's arms and hands); the arm's root painted as the torso, so the plate
	# carries on over the shoulder under the pauldron
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SLEEVE)
		F.arm(b, side, P_BODICE)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GLOVE)
		F.hand(b, side)
	_cache["body"] = F.true_normals(b, b.commit(), true)
	return _cache["body"]


# ================================================================ the armour: collar, pauldrons, vambraces, belt, tasset

# Her high standing collar: [y, how far out from the neck (or the torso, whichever is outside, held to the neck's
# sheath)]: it comes up out of the breastplate at the base of her neck and stands, flaring a touch, to just under her
# jaw; a gold rim rolled along its top.
const COLLAR := [[1.872, 0.0045], [1.89, 0.0055], [1.915, 0.0068], [1.935, 0.0085], [1.95, 0.0112], [1.957, 0.0135]]
const COLLAR_N := 40


static func _collar_pt(y: float, a: float, off: float) -> Vector3:
	var rd: PackedFloat32Array = _collar_round(y)
	var r := maxf(K.curve(H.NECK, y), minf(H._round_at(rd, a), F.neck_skin_r(y) + 0.006)) + off
	return Vector3(cos(a) * r, y, F.neck_zc(y) + sin(a) * r * 1.05)


static func _collar_round(y: float) -> PackedFloat32Array:
	var key := "cround_%.4f" % y
	if not _cache.has(key):
		_cache[key] = H._torso_round(y)
	return _cache[key]


static func _collar(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_COLLAR), P_PLATE)
	var rings := []
	for e: Array in COLLAR:
		var ring := []
		for j in COLLAR_N:
			var a := TAU * j / COLLAR_N
			ring.append(_collar_pt(float(e[0]), a, float(e[1])))
		rings.append(ring)
	b.tube(rings, false)
	# its inside, a hair in from the outside (so it has a thickness where it stands free of the neck)
	b.group()
	var inner := []
	for k in [COLLAR.size() - 1, COLLAR.size() - 2]:
		var e: Array = COLLAR[k]
		var ring := []
		for j in COLLAR_N:
			var a := TAU * j / COLLAR_N
			ring.append(_collar_pt(float(e[0]) - (0.0 if k == COLLAR.size() - 1 else 0.004), a, float(e[1]) - 0.0035))
		inner.append(ring)
	var base: int = b.v.size()
	for ring: Array in inner:
		for p: Vector3 in ring:
			b.add(p)
	for j in COLLAR_N:
		var j2 := (j + 1) % COLLAR_N
		var c := Vector3(0, b.v[base + j].y, F.neck_zc(b.v[base + j].y))
		var o: Vector3 = c - b.v[base + j]
		b.tri(base + j, base + j2, base + COLLAR_N + j2, o)
		b.tri(base + j, base + COLLAR_N + j2, base + COLLAR_N + j, o)
	# the gold rim along its top
	var top: Array = COLLAR[COLLAR.size() - 1]
	var path := []
	for j in COLLAR_N + 1:
		var a := TAU * j / COLLAR_N
		path.append(_collar_pt(float(top[0]) + 0.0005, a, float(top[1]) - 0.0015))
	_rim(b, path, 0.0026, Vector3.UP, 5)


# A pauldron's plates, big and rounded, in three overlapping lames: [x from, x to, off the arm at its top edge, at its
# lower edge, how far round from the top it reaches at its top and at its lower edge (radians), how far its lower edge
# comes down to a point at the crest, kind]. The cap rises steeply off the shoulder and rolls over the joint; the lames
# below tuck under the plate above and flare out beyond it. Every lower edge carries a gold rim.
const PAULDRON := [
	[0.16, 0.325, 0.007, 0.058, 1.15, 2.05, 0.02, A_CAP],
	[0.305, 0.385, 0.022, 0.058, 1.95, 1.95, 0.016, A_LAME],
	[0.37, 0.445, 0.02, 0.05, 1.85, 1.85, 0.013, A_LAME],
]
const CAP_KNEE := 0.38


static func _plate_d(r: Array, u: float, v: float) -> float:
	var o0: float = r[2]
	var o1: float = r[3]
	var along := u
	if float(r[7]) == A_CAP:
		along = 0.8 * minf(u / CAP_KNEE, 1.0) + 0.2 * maxf(u - CAP_KNEE, 0.0) / (1.0 - CAP_KNEE)
	# (a rounded section: the plate falls away softly from the crest)
	return lerpf(o0, o1, along) * (1.0 - 0.32 * v * v)


static func _plate_pt(side: float, r: Array, u: float, v: float, lift := 0.0) -> Vector3:
	var x := lerpf(float(r[0]), float(r[1]) + float(r[6]) * (1.0 - absf(v)), u)
	var reach := lerpf(float(r[4]), float(r[5]), u)
	return F.arm_point(side, x, v * reach, _plate_d(r, u, v) + lift)


static func _pauldron(b, side: float) -> void:
	var cx := Vector3(0.3 * side, F.ARM_Y, 0.0)
	for r: Array in PAULDRON:
		b.group()
		b.paint(Color(1, 1, 1, float(r[7])), P_PLATE)
		var rows := []
		var uvs := []
		var nu := 9 if float(r[7]) == A_CAP else 5
		var nv := 16
		for i in nu + 1:
			var u := float(i) / nu
			var row := []
			var uvr := []
			for j in nv + 1:
				var v := -1.0 + 2.0 * j / nv
				row.append(_plate_pt(side, r, u, v))
				uvr.append(Vector2(v, u))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3: return p - cx, false, uvs)
		# the gold rim along its lower edge and down its sides
		var u0 := 0.3 if float(r[7]) == A_CAP else 0.1
		var path := []
		for j in 7:
			path.append(_plate_pt(side, r, lerpf(u0, 1.0, float(j) / 6.0), -1.0, 0.001))
		for j in range(1, 25):
			path.append(_plate_pt(side, r, 1.0, -1.0 + 2.0 * j / 24.0, 0.001))
		for j in range(1, 7):
			path.append(_plate_pt(side, r, lerpf(1.0, u0, float(j) / 6.0), 1.0, 0.001))
		_rim(b, path, 0.0034, Vector3(0, 1, 0))
	# a diamond on the cap, over the top of the shoulder
	var cap: Array = PAULDRON[0]
	var c := _plate_pt(side, cap, 0.55, 0.0)
	var c2 := _plate_pt(side, cap, 0.56, 0.0, 0.01)
	_diamond(b, c, c2 - c, Vector3(side, 0, 0), 0.013, 0.02, 0.006)


# A vambrace's profile along the forearm: [x, off the arm]: a rolled lip at the elbow end, swelling over the forearm and
# flaring into a cuff over the wrist.
const VAMB := [[0.69, 0.002], [0.694, 0.009], [0.701, 0.012], [0.71, 0.011], [0.76, 0.011], [0.84, 0.0115], [0.91, 0.0125],
		[0.945, 0.017], [0.958, 0.023], [0.966, 0.024], [0.971, 0.018], [0.972, 0.007]]


static func _vambrace(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_VAMB), P_PLATE)
	var rings := []
	var n := 18
	for e: Array in VAMB:
		var ring := []
		for j in n:
			ring.append(F.arm_point(side, float(e[0]), TAU * j / n, float(e[1])))
		rings.append(ring)
	b.tube(rings, false)
	# gold rims round both ends
	for e: Array in [[0.703, 0.0125], [0.964, 0.0245]]:
		var path := []
		for j in n + 1:
			path.append(F.arm_point(side, float(e[0]), TAU * j / n, float(e[1])))
		_rim(b, path, 0.0028, Vector3(side, 0, 0))
	# a diamond on its back (the top of the forearm in the T-pose: the outside as the arm hangs)
	var c := F.arm_point(side, 0.83, 0.0, 0.0115)
	var c2 := F.arm_point(side, 0.83, 0.0, 0.03)
	_diamond(b, c, c2 - c, Vector3(side, 0, 0), 0.012, 0.022, 0.005)


# The diamond at her throat: on the breastplate just under the collar.
static func _throat_gem(b) -> void:
	var a := F.front_a(1.83, 0.0)
	var c := F.torso_out(1.83, a, 0.002, 1.0)
	var n := F.torso_normal(1.83, a, 1.0)
	_diamond(b, c, n, Vector3.UP, 0.015, 0.024, 0.007)


# The belt at her waist: brown leather with gold studs (the shader), a gold-set diamond buckle at the front.
const BELT_Y := 1.395


static func _belt(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), P_LEATHER)
	var belt := []
	for yg in [[-0.022, 0.006], [-0.019, 0.0115], [0.019, 0.0115], [0.022, 0.006]]:
		belt.append(F.torso_ring(BELT_Y + float(yg[0]), 64, float(yg[1]), 1.0))
	b.tube(belt, false)
	# the buckle: a gold lozenge plate, the diamond set in it
	var a := F.front_a(BELT_Y, 0.0)
	var c := F.torso_out(BELT_Y, a, 0.0135, 1.0)
	var n := F.torso_normal(BELT_Y, a, 1.0)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	var rt := Vector3.UP.cross(n).normalized()
	var pts := [c + Vector3.UP * 0.034, c + rt * 0.042, c - Vector3.UP * 0.034, c - rt * 0.042]
	var top := []
	for p: Vector3 in pts:
		top.append(b.add(p + n * 0.004))
	b.tri(top[0], top[1], top[2], n)
	b.tri(top[0], top[2], top[3], n)
	for j in 4:
		var j2 := (j + 1) % 4
		b.group()
		var i0: int = b.add(pts[j] - n * 0.002)
		var i1: int = b.add(pts[j2] - n * 0.002)
		var i2: int = b.add(pts[j2] + n * 0.004)
		var i3: int = b.add(pts[j] + n * 0.004)
		var o: Vector3 = ((pts[j] + pts[j2]) * 0.5 - c) as Vector3
		b.tri(i0, i1, i2, o)
		b.tri(i0, i2, i3, o)
	_diamond(b, c + n * 0.004, n, Vector3.UP, 0.019, 0.025, 0.008, 0.0)


# The tasset: a pointed plate hanging from the belt's front over her lap, gold-rimmed, a diamond near its top.
const TASSET_TOP := 1.372
const TASSET_TIP := 1.17
const TASSET_W := 0.072


static func _tasset_pt(y: float, x: float) -> Vector3:
	var a := F.front_a(y, x)
	var t := clampf((TASSET_TOP - y) / (TASSET_TOP - TASSET_TIP), 0.0, 1.0)
	return F.torso_out(y, a, 0.0085 + 0.004 * (1.0 - pow(x / TASSET_W, 2.0)) * sin(PI * minf(t * 1.3, 1.0)), 1.0)


static func _tasset(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_TASSET), P_PLATE)
	var rows := []
	var uvs := []
	var nr := 10
	var nc := 12
	for i in nr + 1:
		var t := float(i) / nr
		var y := lerpf(TASSET_TOP, TASSET_TIP, t)
		var hw := TASSET_W * pow(1.0 - t, 0.7) * (1.0 + 0.1 * sin(PI * t)) + 0.0015
		var row := []
		var uvr := []
		for j in nc + 1:
			var v := -1.0 + 2.0 * j / nc
			row.append(_tasset_pt(y, v * hw))
			uvr.append(Vector2(v * hw, y))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.1), false, uvs)
	var path := []
	for i in nr + 1:
		path.append((rows[i][0] as Vector3) + Vector3(0, 0, 0.001))
	for i in range(nr - 1, -1, -1):
		path.append((rows[i][nc] as Vector3) + Vector3(0, 0, 0.001))
	_rim(b, path, 0.0032, Vector3(0, 0, 1))
	var y := 1.315
	var c := _tasset_pt(y, 0.0)
	var n := (_tasset_pt(y, 0.0) - F.torso_out(y, F.front_a(y, 0.0), 0.0, 1.0)).normalized()
	_diamond(b, c, n, Vector3.UP, 0.014, 0.022, 0.006)


static func _armour_mesh() -> ArrayMesh:
	if _cache.has("armour"):
		return _cache["armour"]
	var b := K.Bag.new()
	b.use(F.rule())
	_collar(b)
	_throat_gem(b)
	for side: float in [-1.0, 1.0]:
		_pauldron(b, side)
		_vambrace(b, side)
	_belt(b)
	b.use(F.skirt_rule())
	_tasset(b)
	_cache["armour"] = b.commit()
	return _cache["armour"]


# ================================================================ the surcoat: on Krampus's four coat panels

# From the belt, fitted over her hips (eased out: COAT_EASE), then held and flaring a little to the hem at her shins.
# Open down the front: the opening (_gap, half of it as an angle round her) widens toward the hem, so a knee coming
# forward goes out through it rather than hauling the panel up.
const COAT_TOP := 1.378
const HEM_Y := 0.33
const COAT_EASE := [[1.12, 0.036], [1.2, 0.031], [1.3, 0.024], [1.38, 0.02]]
const COAT_FLARE := 0.3
const FRONT_FOLLOW := 0.4


static func _gap(y: float) -> float:
	return lerpf(0.2, 0.76, pow(smoothstep(COAT_TOP - 0.02, HEM_Y, y), 1.05))


# The coat at height y, `th` round from her front toward her left.
static func _coat_pt(y: float, th: float) -> Vector3:
	var yf := maxf(y, F.HIP_Y)
	var p := F.torso_th(yf, th, K.curve(COAT_EASE, yf), 1.0)
	var zc := -0.015
	if y < F.HIP_Y:
		var fl := COAT_FLARE * pow(F.HIP_Y - y, 1.15)
		p.x *= 1.0 + fl
		p.z = zc + (p.z - zc) * (1.0 + fl * 0.85)
	# soft folds, deepening toward the hem
	var fold := 1.0 + 0.022 * sin(th * 9.0 + 0.6) * smoothstep(1.15, 0.6, y) + 0.01 * sin(th * 17.0 + 1.3) * smoothstep(1.0, 0.45, y)
	return Vector3(p.x * fold, y, zc + (p.z - zc) * fold)


# The coat's skinning: the body's at the belt, the four coat panels below (front or back by the angle round her, left or
# right by the side), as Winter's skirt (season_winter.gd).
static func _coat_w(p: Vector3) -> Dictionary:
	var dz := p.z + 0.01
	var a := absf(atan2(p.x, dz))
	var h := smoothstep(1.35, 1.02, p.y)
	var fr := smoothstep(2.05, 1.05, a)
	var sl := smoothstep(-0.22, 0.22, p.x / maxf(Vector2(p.x, dz).length(), 0.001))
	var out := {}
	var base := F.body_weights(p)
	for k in base:
		out[k] = base[k] * (1.0 - h)
	var st: Array = KR.CoatPanels.STANDINS
	out[st[0]] = h * sl * fr * FRONT_FOLLOW + 0.0001
	out[st[1]] = h * (1.0 - sl) * fr * FRONT_FOLLOW + 0.0001
	out[st[2]] = h * sl * (1.0 - fr) + 0.0001
	out[st[3]] = h * (1.0 - sl) * (1.0 - fr) + 0.0001
	# (the front panels go only part of the way with her thighs, the rest stays with her hips: crouched, they no longer
	# lift out flat; her knees come out through the opening instead)
	out["hips"] = float(out.get("hips", 0.0)) + h * fr * (1.0 - FRONT_FOLLOW)
	return F._top4(out)


static func _coat_mesh() -> ArrayMesh:
	if _cache.has("coat"):
		return _cache["coat"]
	var b := K.Bag.new()
	b.use(_coat_w)
	b.paint(Color(1, 1, 1, 1), P_COAT)
	var rows := []
	var uvs := []
	var uv2s := []
	var cols := 56
	var ys := []
	for i in 6:
		ys.append(lerpf(COAT_TOP, F.HIP_Y, float(i) / 5.0))
	for i in range(1, 23):
		ys.append(lerpf(F.HIP_Y, HEM_Y, float(i) / 22.0))
	for y: float in ys:
		var gp := _gap(y)
		var row := []
		for j in cols + 1:
			# (from her right front edge round behind her to her left front edge)
			var th := -gp - (TAU - 2.0 * gp) * float(j) / cols
			var p := _coat_pt(y, th)
			if y == HEM_Y:
				p.y -= 0.005 * K.noise2(j * 0.6, 2.0)
			row.append(p)
		var arc := [0.0]
		for j in cols:
			arc.append(float(arc[j]) + (row[j + 1] as Vector3).distance_to(row[j]))
		var u := []
		var u2 := []
		for j in cols + 1:
			u.append(Vector2(arc[j], y))
			u2.append(Vector2(arc[cols], 0.0))
		rows.append(row)
		uvs.append(u)
		uv2s.append(u2)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.015), false, uvs, uv2s)
	# gold rolled edges down each front and round the hem
	for side: float in [-1.0, 1.0]:
		var pts := []
		for i in 26:
			var y := lerpf(COAT_TOP - 0.004, HEM_Y + 0.004, float(i) / 25.0)
			pts.append(_coat_pt(y, side * _gap(y)))
		_rim(b, pts, 0.0034, Vector3.BACK, 5)
	var hem := []
	for j in cols + 1:
		hem.append((rows[rows.size() - 1][j] as Vector3) + Vector3(0, 0.003, 0))
	_rim(b, hem, 0.0034, Vector3.UP, 5)
	_slung_belt(b)
	_scarf(b)
	_cache["coat"] = b.commit()
	return _cache["coat"]


# The sword belt slung across her hips over the coat: higher on her left (where the sword hangs), low on her right.
static func _slung_y(th: float) -> float:
	return 1.285 + 0.05 * sin(th)


static func _slung_belt(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_LEATHER)
	var n := 72
	var rings := []
	for e in [[-0.016, 0.004], [-0.013, 0.0075], [0.013, 0.0075], [0.016, 0.004]]:
		var ring := []
		for j in n:
			var th := TAU * j / n
			var y := _slung_y(th) + float(e[0])
			var p := _coat_pt(y, th)
			var o := Vector3(p.x, 0.0, p.z + 0.015).normalized()
			ring.append(p + o * float(e[1]))
		rings.append(ring)
	b.tube(rings, false)
	# a gold ring where it meets the sword's frog on her left hip
	var th0 := 1.62
	var c := _coat_pt(_slung_y(th0), th0)
	var o0 := Vector3(c.x, 0.0, c.z + 0.015).normalized()
	var path := []
	for j in 17:
		var a := TAU * j / 16.0
		path.append(c + o0 * 0.012 + (Vector3.UP * cos(a) + o0.cross(Vector3.UP).normalized() * sin(a)) * 0.016)
	_rim(b, path, 0.0028, o0)


# The scarf: knotted on the belt at her right hip, two long tails running down over the coat from white into rainbow.
const SCARF_TH := -1.2


static func _scarf(b) -> void:
	# the knot (rides the body: on the belt)
	var kc := F.torso_out(BELT_Y - 0.004, PI * 0.5 - SCARF_TH, 0.03, 1.0)
	b.use(F.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), P_SCARF)
	b.blob(kc, 7, 10, func(d: Vector3) -> Vector3:
		return Vector3(d.x * 0.032, d.y * 0.027, d.z * 0.02) * (1.0 + 0.12 * sin(d.x * 9.0 + d.y * 7.0)))
	b.use(_coat_w)
	for k in 2:
		var len := 0.78 if k == 0 else 0.62
		var th0 := SCARF_TH + (0.05 if k == 0 else -0.09)
		var drift := 0.2 if k == 0 else -0.12
		var hw := 0.037 if k == 0 else 0.032
		var n := 26
		var rows := []
		var uvs := []
		var uv2s := []
		var y0 := BELT_Y - 0.03
		for i in n + 1:
			var t := float(i) / n
			var y := y0 - len * t
			var th := th0 + drift * t * t
			var r := 0.009 + 0.006 * t + 0.004 * sin(t * 7.0 + k)
			var row := []
			var u := []
			var u2 := []
			# (across the tail: round the coat, so it lies on it; the end cut on a slant)
			var w := hw * (0.75 + 0.25 * smoothstep(0.0, 0.2, t))
			for j in 5:
				var v := -1.0 + 2.0 * j / 4.0
				var cy := _coat_pt(maxf(y, HEM_Y + 0.02), th)
				var rr := Vector2(cy.x, cy.z + 0.015).length()
				var q := _coat_pt(maxf(y + v * 0.02 * t, HEM_Y + 0.02), th + v * w / maxf(rr, 0.1))
				var o := Vector3(q.x, 0.0, q.z + 0.015).normalized()
				row.append(q + o * (r + 0.004 * (1.0 - v * v)))
				u.append(Vector2(v, t))
				u2.append(Vector2(float(k) + 0.37, 0.0))
			rows.append(row)
			uvs.append(u)
			uv2s.append(u2)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SCARF)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.015), false, uvs, uv2s)


# ================================================================ the legs: hose, cuisses, knee cops, greaves, sabatons

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_QUILT)
		# (the hose: thigh and knee; under the greave and the sabaton nothing is drawn: it never shows)
		F.leg_tube(b, side, F.LEG_TOP, 0.54, 0.0, 14, false)
		_cuisse(b, side)
		_poleyn(b, side)
		_greave(b, side)
		_sabaton(b, side)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# The sabaton (Ted, Dec 10: "The Prismatic Seraph's feet look weird and don't connect properly to the legs": they were
# the figure's bare foot swept a little fuller, a capsule under the greave with the hose showing between it and the heel).
# Now one armoured shoe from the heel cup to a softly pointed toe: stations heel to toe, each a section flat on the sole
# and rounded over the top; round the ankle it rises into a dome (SAB_ANK) that runs up INSIDE the greave's flared foot,
# so the greave's rim laps over it all the way round (no gap, no step, no hose showing); the instep falls from under the
# rim to the toe. Skinned by F.rule like the foot it replaces (the toe bends with the toes, the top eases onto the shin as
# the greave's foot does). The shader draws the lames across the instep, a gold sole edge and a gold toe cap.
const SAB_Z0 := -0.108        # the back of the heel
const SAB_Z1 := 0.207         # the toe's point
const SAB_ZC := -0.062        # the ankle dome's middle (over the ankle bone, F.ANKLE.z)
const SAB_ANK := Vector3(0.04, 0.045, 0.08)   # the dome's half width, its reach behind, its reach forward
const SAB_SOLE := 0.0025
# [z, half width of the foot part]: the heel, the ball, the toe drawn to a soft point
const SAB_W := [[-0.108, 0.008], [-0.102, 0.019], [-0.09, 0.028], [-0.06, 0.033], [0.0, 0.0355], [0.06, 0.0405], [0.1, 0.0405],
		[0.14, 0.0365], [0.172, 0.0295], [0.19, 0.0215], [0.2, 0.0125], [0.207, 0.004]]
# [z, the top]: the heel cup up the back of the ankle, the dome inside the greave, the instep falling to the toe
const SAB_TOP := [[-0.108, 0.132], [-0.09, 0.147], [-0.062, 0.152], [-0.035, 0.14], [-0.015, 0.121], [0.005, 0.103], [0.04, 0.082],
		[0.08, 0.065], [0.12, 0.052], [0.16, 0.042], [0.19, 0.035], [0.207, 0.029]]


static func _sab_ank(z: float) -> float:
	var q := (z - SAB_ZC) / (SAB_ANK.y if z < SAB_ZC else SAB_ANK.z)
	return SAB_ANK.x * sqrt(maxf(0.0, 1.0 - q * q))


static func _sabaton(b, side: float) -> void:
	var x0 := F.HIP_X * side
	var n_st := 30
	var n_r := 22
	var rings := []
	for i in n_st:
		# (stations closer together at the heel and the toe, where the shoe rounds off)
		var t := 0.5 - 0.5 * cos(PI * float(i) / (n_st - 1))
		var z := lerpf(SAB_Z0 + 0.0015, SAB_Z1 - 0.0015, t)
		var wf := K.curve(SAB_W, z)
		var wa := minf(wf, _sab_ank(z))
		var yt := K.curve(SAB_TOP, z)
		# (the sole curls up a little round the back of the heel, so the heel is round from the side, not a block)
		var sole := SAB_SOLE + 0.014 * pow(smoothstep(-0.084, SAB_Z0, z), 2.0)
		var mid := (yt + sole) * 0.5
		var hh := (yt - sole) * 0.5
		var ring := []
		for j in n_r:
			var a := TAU * j / n_r
			var cs := cos(a)
			var sn := sin(a)
			# a flat sole with firm edges, a rounded top
			var y := mid + signf(sn) * pow(absf(sn), 0.42 if sn < 0.0 else 0.85) * hh
			var w := lerpf(wf, wa, smoothstep(0.07, 0.11, y))
			ring.append(Vector3(x0 + signf(cs) * pow(absf(cs), 0.78) * w, y, z))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, A_SABATON), P_PLATE)
	b.tube(rings, true)


# The cuisse: a shaped plate over the front and outside of the thigh, a soft crease down its middle, a gold rim along its
# foot.
static func _cuisse_d(y: float, a: float) -> float:
	var t := clampf((1.07 - y) / 0.33, 0.0, 1.0)
	return 0.01 + 0.005 * g(a - 0.35, 0.75) * sin(PI * minf(t * 1.2, 1.0)) + 0.0022 * g(a - 0.3, 0.09)


static func _cuisse(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_CUISSE), P_PLATE)
	var rows := []
	var uvs := []
	for i in 13:
		var t := float(i) / 12.0
		var y := lerpf(1.07, 0.735, t)
		var row := []
		var uvr := []
		for j in 19:
			var s := float(j) / 18.0
			var a := lerpf(-1.35, 2.15, s)
			row.append(F.leg_point(side, y, a, _cuisse_d(y, a) - 0.003 * pow(absf(s * 2.0 - 1.0), 6.0)))
			uvr.append(Vector2(s, t))
		rows.append(row)
		uvs.append(uvr)
	var lc := F.leg_center(side, 0.9)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - lc.x, 0.0, p.z - lc.z), false, uvs)
	var path := []
	for j in 19:
		var a := lerpf(-1.35, 2.15, float(j) / 18.0)
		path.append(F.leg_point(side, 0.737, a, _cuisse_d(0.737, a) + 0.0005))
	_rim(b, path, 0.0028, Vector3.UP)


# The poleyn: a rounded knee cop, gold-rimmed, a diamond on its point; a little pointed wing plate on its outside.
static func _poleyn(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_POLEYN), P_PLATE)
	var rows := []
	var uvs := []
	for i in 10:
		var t := float(i) / 9.0
		var y := lerpf(0.705, 0.548, t)
		var row := []
		var uvr := []
		for j in 15:
			var s := float(j) / 14.0
			var a := lerpf(-1.45, 1.45, s)
			var e := maxf(absf(t * 2.0 - 1.0) * 0.9, absf(s * 2.0 - 1.0))
			row.append(F.leg_point(side, y, a, 0.021 + 0.012 * (1.0 - e * e)))
			uvr.append(Vector2(s, t))
		rows.append(row)
		uvs.append(uvr)
	var c := F.leg_center(side, 0.63) - Vector3(0, 0, 0.03)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, false, uvs)
	var path := []
	for i in 10:
		path.append(rows[i][0])
	for j in range(1, 15):
		path.append(rows[9][j])
	for i in range(8, -1, -1):
		path.append(rows[i][14])
	for j in range(13, 0, -1):
		path.append(rows[0][j])
	path.append(rows[0][0])
	_rim(b, path, 0.0028, Vector3(0, 0, 1))
	# the wing on its outside: a pointed plate sweeping back
	b.group()
	b.paint(Color(1, 1, 1, A_POLEYN), P_PLATE)
	var wrows := []
	for i in 7:
		var t := float(i) / 6.0
		var a := lerpf(1.25, 2.3, t)
		var hh := 0.04 * (1.0 - pow(t, 1.6)) + 0.003
		var row := []
		for j in 5:
			var v := -1.0 + 2.0 * j / 4.0
			var y := 0.635 + 0.012 * t + v * hh
			row.append(F.leg_point(side, y, a, 0.026 + 0.004 * (1.0 - v * v) - 0.006 * t))
		wrows.append(row)
	var wc := F.leg_center(side, 0.63)
	b.grid(wrows, func(p: Vector3) -> Vector3: return Vector3(p.x - wc.x, 0.0, p.z - wc.z), false)
	var wpath := []
	for i in 7:
		wpath.append(wrows[i][0])
	for i in range(6, -1, -1):
		wpath.append(wrows[i][4])
	_rim(b, wpath, 0.0024, Vector3(side, 0, 0))
	var kc := F.leg_point(side, 0.628, 0.0, 0.0335)
	var kn := (kc - F.leg_center(side, 0.628)).normalized()
	_diamond(b, kc, kn, Vector3.UP, 0.014, 0.021, 0.006)


# The greave: closed round the calf, a keel down the shin, flared over the ankle; gold rims top and foot, a gold ridge
# on the keel.
static func _greave_d(y: float, a: float) -> float:
	var keel := 0.006 * g(wrapf(a, -PI, PI), 0.28)
	return 0.0105 + 0.003 * g(y - 0.19, 0.05) + keel + 0.006 * smoothstep(0.17, 0.115, y)


static func _greave(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_GREAVE), P_PLATE)
	var rows := []
	for y: float in F.leg_ys(0.565, 0.115):
		var row := []
		for j in 18:
			var a := TAU * j / 18.0
			row.append(F.leg_point(side, y, a, _greave_d(y, a)))
		rows.append(row)
	b.tube(rows, false)
	var ridge := []
	for k in 14:
		var y := lerpf(0.555, 0.14, k / 13.0)
		ridge.append(F.leg_point(side, y, 0.0, _greave_d(y, 0.0) + 0.001))
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.round_tube(ridge, Vector3(side, 0, 0), 5, func(t: float) -> float: return 0.0026 * (1.0 - 0.35 * t))
	for y0: float in [0.562, 0.118]:
		var path := []
		for j in 19:
			var a := TAU * j / 18.0
			path.append(F.leg_point(side, y0, a, _greave_d(y0, a) + 0.0005))
		_rim(b, path, 0.0028, Vector3.UP)


# ================================================================ the sword at her left hip (rigid on the hips)

const SWORD_MOUTH := Vector3(0.305, 1.2, 0.055)
const SWORD_TIP := Vector3(0.338, 0.6, -0.27)


static func _sword_mesh() -> ArrayMesh:
	if _cache.has("sword"):
		return _cache["sword"]
	var b := K.Bag.new()
	b.use(["hips"])
	var d := (SWORD_TIP - SWORD_MOUTH).normalized()
	var outv := Vector3(1, 0, 0)
	outv = (outv - d * outv.dot(d)).normalized()       # (the scabbard's flat faces her outside)
	var across := d.cross(outv).normalized()           # (its width: front to back)
	var L := SWORD_MOUTH.distance_to(SWORD_TIP)
	# the scabbard: a lens section, slimming to the chape
	var path := []
	for i in 19:
		path.append(SWORD_MOUTH + d * L * float(i) / 18.0)
	var n := path.size()
	b.group()
	b.paint(Color(1, 1, 1, A_SCABBARD), P_PLATE)
	b.sweep(path, outv, 12, func(i: int, j: int) -> Vector2:
		var t := float(i) / (n - 1)
		var w := 0.027 * (1.0 - 0.42 * t) * sqrt(maxf(1.0 - pow(smoothstep(0.93, 1.0, t), 2.0) * 0.9, 0.0))
		var th := 0.0105 * (1.0 - 0.35 * t)
		var a := TAU * j / 12.0
		# (x along `across` (the frame's side), y along `outv`)
		return Vector2(sin(a) * w, cos(a) * th), true)
	# gold: the locket at its mouth, a band at a third, the chape at its point
	for e: Array in [[0.0, 0.07, 0.0016], [0.34, 0.37, 0.0014], [0.86, 1.0, 0.0016]]:
		var sub := []
		for k in 7:
			var t := lerpf(float(e[0]), float(e[1]), float(k) / 6.0)
			sub.append(SWORD_MOUTH + d * L * t)
		var m := sub.size()
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		var t0: float = e[0]
		var t1: float = e[1]
		var dd: float = e[2]
		b.sweep(sub, outv, 12, func(i: int, j: int) -> Vector2:
			var t := lerpf(t0, t1, float(i) / (m - 1))
			var w := 0.027 * (1.0 - 0.42 * t) * sqrt(maxf(1.0 - pow(smoothstep(0.93, 1.0, t), 2.0) * 0.9, 0.0)) + dd
			var th := 0.0105 * (1.0 - 0.35 * t) + dd
			var a := TAU * j / 12.0
			return Vector2(sin(a) * w, cos(a) * th), true)
	# the cross-guard: a gold bar across, flaring to rounded ends, a lozenge block in its middle with a diamond each side
	var gc := SWORD_MOUTH - d * 0.012
	var guard := []
	for k in 13:
		var s := -1.0 + 2.0 * k / 12.0
		guard.append(gc + across * s * 0.085 - d * 0.012 * s * s)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.round_tube(guard, outv, 8, func(t: float) -> float:
		var s := absf(t * 2.0 - 1.0)
		return 0.0075 + 0.006 * pow(s, 4.0) * (1.0 - smoothstep(0.96, 1.0, s) * 0.6))
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.blob(gc, 6, 8, func(dir: Vector3) -> Vector3:
		var q := Vector3(dir.dot(across), dir.dot(d), dir.dot(outv))
		var r := 1.0 / maxf(absf(q.x) / 0.022 + absf(q.y) / 0.026, 0.001)
		return dir * minf(r, 1.0 / maxf(absf(q.z) / 0.012, 0.001)))
	for s: float in [-1.0, 1.0]:
		_diamond(b, gc + outv * 0.0115 * s, outv * s, -d, 0.009, 0.014, 0.004, 0.0)
	# the grip: crystal, bound in a gold spiral; the pommel: a diamond
	var grip := []
	for k in 8:
		grip.append(gc - d * (0.012 + 0.13 * float(k) / 7.0))
	b.group()
	b.paint(Color(1, 1, 1, 1), P_CRYSTAL)
	b.round_tube(grip, outv, 8, func(t: float) -> float: return 0.0105 * (1.0 + 0.12 * sin(PI * t)))
	var spiral := []
	for k in 41:
		var t := float(k) / 40.0
		var a := t * TAU * 3.0
		spiral.append(gc - d * (0.016 + 0.122 * t) + (across * cos(a) + outv * sin(a)) * 0.0115)
	_rim(b, spiral, 0.0016, d, 4)
	var pc := gc - d * 0.165
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GEM)
	var tips := [pc - d * 0.028, pc + across * 0.016, pc + outv * 0.016, pc - across * 0.016, pc - outv * 0.016, pc + d * 0.016]
	var faces := [[0, 1, 2], [0, 2, 3], [0, 3, 4], [0, 4, 1], [5, 2, 1], [5, 3, 2], [5, 4, 3], [5, 1, 4]]
	for fi in faces.size():
		var f: Array = faces[fi]
		b.group()
		var p0: Vector3 = tips[f[0]]
		var p1: Vector3 = tips[f[1]]
		var p2: Vector3 = tips[f[2]]
		b.tri(b.add(p0, Vector2(fi, 0)), b.add(p1, Vector2(fi, 0)), b.add(p2, Vector2(fi, 0)), (p0 + p1 + p2) / 3.0 - pc)
	_cache["sword"] = b.commit_rigid()
	return _cache["sword"]


# ================================================================ her crown: crossed rainbow orbits round a star

# Three thin rings crossing round one middle over her head (an orbit flat, two tipped either way), each a bright core
# with a soft glow round it, the rainbow running round it and drifting, glints sliding along; at the middle a bright
# four-pointed star that always faces you (a billboard: its own mesh and shader), and a soft light. Fitted to the head's
# hull (any angel's head). In the head bone's space.
const ORBITS := [[0.0, 0.0, 1.0], [0.62, 0.5, 0.86], [-0.62, -0.5, 0.86]]   # [tip about x, about z, radius share]


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "PrismaticOrbits"
	var top := -INF
	var hs := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull_pts:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	for p in hull_pts:
		if p.y > top - 0.08:
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	var k := hs / 0.15
	var cz := (z0 + z1) * 0.5 if z1 > z0 else 0.0
	var c := Vector3(0, top + 0.085 * k, cz - 0.02 * k)
	var mi := MeshInstance3D.new()
	mi.name = "Orbits"
	mi.mesh = _orbit_mesh(k)
	mi.position = c
	mi.rotation = Vector3(-0.2, 0, 0)
	mi.material_override = K.material("prismatic_orbits", ORBIT_SHADER, {})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	var st := MeshInstance3D.new()
	st.name = "Star"
	st.mesh = _star_mesh(k)
	st.position = c
	st.material_override = K.material("prismatic_star", STAR_SHADER, {})
	st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(st)
	var l := OmniLight3D.new()
	l.name = "OrbitLight"
	l.light_color = Color(0.95, 0.93, 1.0)
	l.light_energy = 0.45
	l.omni_range = 1.3 * k
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = c
	n.add_child(l)
	return n


# The orbits in their own space (round the origin). UV2.x: which ring (0, 1, 2) + 0.5 for the glow; UV.x round it 0..1.
static func _orbit_mesh(k: float) -> ArrayMesh:
	var key := "orbits_%.3f" % k
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(Color(1, 1, 1), 0.0)
	var R := 0.15 * k
	var segs := 36
	for ri in ORBITS.size():
		var o: Array = ORBITS[ri]
		var bas := Basis(Vector3.RIGHT, float(o[0])) * Basis(Vector3.BACK, float(o[1]))
		var rr: float = R * float(o[2])
		for layer in [[0.0032, 0.0, 4], [0.013, 0.5, 5]]:
			b.group()
			var rings := []
			var u2 := []
			for s in segs + 1:
				var a := TAU * s / segs
				# (a little oval, as an orbit drawn in a hurry is)
				var cen := Vector3(sin(a) * rr * 1.12, 0, cos(a) * rr)
				var out := Vector3(sin(a), 0, cos(a))
				var ring := []
				for j in int(layer[2]):
					var ph := TAU * j / int(layer[2])
					ring.append(bas * (cen + (out * cos(ph) + Vector3.UP * sin(ph)) * float(layer[0]) * k))
				rings.append(ring)
				u2.append(Vector2(float(ri) + float(layer[1]), float(s) / segs))
			var base := b.v.size()
			b.tube(rings, false)
			var per := int(layer[2])
			for s in segs + 1:
				for j in per:
					b.uv2[base + s * per + j] = Vector2(float(ri) + float(layer[1]), 0.0)
					b.uv[base + s * per + j] = Vector2(float(s) / segs, float(j) / per)
	_cache[key] = b.commit_rigid()
	return _cache[key]


# The star: a flat quad (UV -1..1) the shader turns to face the camera and draws the star on.
static func _star_mesh(k: float) -> ArrayMesh:
	var key := "star_%.3f" % k
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(Color(1, 1, 1), 0.0)
	var s := 0.11 * k
	var i0: int = b.add(Vector3(-s, -s, 0), Vector2(-1, -1))
	var i1: int = b.add(Vector3(s, -s, 0), Vector2(1, -1))
	var i2: int = b.add(Vector3(s, s, 0), Vector2(1, 1))
	var i3: int = b.add(Vector3(-s, s, 0), Vector2(-1, 1))
	b.tri(i0, i1, i2, Vector3.BACK)
	b.tri(i0, i2, i3, Vector3.BACK)
	_cache[key] = b.commit_rigid()
	return _cache[key]


const ORBIT_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
varying vec2 who;

vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }

void vertex() {
	who = UV2;
}

void fragment() {
	float ring = floor(who.x);
	bool glow = fract(who.x) > 0.25;
	float u = UV.x;
	// the rainbow round the ring, drifting; each ring a third of the way round from the last
	vec3 c = mix(hue(fract(u + ring * 0.333 - TIME * 0.06)), vec3(1.0), 0.18);
	// glints sliding round it: two to a ring
	float g1 = fract(u - TIME * (0.12 + 0.03 * ring) + ring * 0.21);
	float g2 = fract(u - TIME * (0.12 + 0.03 * ring) + ring * 0.21 + 0.5);
	float glint = exp(-pow(min(min(g1, 1.0 - g1), min(g2, 1.0 - g2)) / 0.018, 2.0));
	float a;
	if (!glow) {
		a = 1.25 + 1.6 * glint;
		c = mix(c, vec3(1.0), 0.35 + 0.5 * glint);
	} else {
		float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
		a = pow(facing, 2.5) * (0.4 + 0.6 * glint);
	}
	vec3 lit = pow(max(c, vec3(0.0)), vec3(2.2)) * a;
	// (still light only added, the same in the game. Its alpha follows its brightness: at 1 the Wardrobe's card, which has no
	// background, came out with black behind the rings. Added light counts its alpha twice there, hence the root)
	ALPHA = sqrt(clamp(max(lit.r, max(lit.g, lit.b)), 0.0001, 1.0));
	ALBEDO = lit / ALPHA;
}
"""

const STAR_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }

void vertex() {
	// face the camera, keeping the node's scale
	float sc = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sc, INV_VIEW_MATRIX[1] * sc, INV_VIEW_MATRIX[2] * sc, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV;
	float r = length(p);
	float ang = atan(p.y, p.x);
	// four long rays and four short ones, breathing; a hot core; a soft rainbow ring round the core
	float beat = 0.85 + 0.15 * sin(TIME * 2.3);
	float ax = abs(p.x);
	float ay = abs(p.y);
	float ray4 = exp(-ay / (0.03 * beat)) * (1.0 - smoothstep(0.2, 1.0, ax)) + exp(-ax / (0.03 * beat)) * (1.0 - smoothstep(0.2, 1.0, ay));
	vec2 q = vec2(p.x + p.y, p.x - p.y) * 0.7071;
	float ray8 = (exp(-abs(q.y) / 0.025) * (1.0 - smoothstep(0.1, 0.55, abs(q.x))) + exp(-abs(q.x) / 0.025) * (1.0 - smoothstep(0.1, 0.55, abs(q.y)))) * 0.6;
	float core = exp(-r * r / 0.012) * 2.2 + exp(-r * r / 0.06) * 0.5;
	float rim = exp(-pow(abs((r - 0.3) / 0.05), 2.0)) * 0.25 * (1.0 - smoothstep(0.6, 1.0, r));
	vec3 c = vec3(1.0, 0.98, 0.94) * (ray4 + ray8 + core) * beat + hue(fract(ang / 6.2832 + TIME * 0.1)) * rim;
	c *= 1.0 - smoothstep(0.85, 1.0, r);
	vec3 lit = pow(max(c, vec3(0.0)), vec3(2.2)) * 1.4;
	// (its alpha: as ORBIT_SHADER's, or the card had a black square round the star)
	ALPHA = sqrt(clamp(max(lit.r, max(lit.g, lit.b)), 0.0001, 1.0));
	ALBEDO = lit / ALPHA;
}
"""


# ================================================================ her wings: the rainbow, root to tip

# Built as storm_seraph.gd's (copied here; that one is lightkeeper.gd's a little grander): three sections for the
# articulated wing system, "Arm" (from the shoulder), its child "Forearm" (pivot at the elbow) and its child "Hand"
# (pivot at the wrist), each its own "Feathers" mesh. The leading edge is one smooth curve wrapped in a soft rounded
# edge; coverts in rows like roof tiles; secondaries and tertials along the arm; ten primaries fanned from the hand.
# Every feather is a cupped vane (_vane); WING_SHADER draws them: the rainbow by how far out from her shoulder each
# point is (COLOR.b: violet at the root through blue, green and yellow to orange and red at the tips), each feather a
# touch warmer toward its own tip, white along the leading edge, a pearly white sheen over it all that shifts with the
# view (the same thin film as her armour), the tips glinting softly.
const WING_ROOT := Vector3(0.085, 1.70, -0.135)
const WING_SCALE := 1.32
const G_ELBOW := Vector2(0.2, 0.3)
const G_WRIST := Vector2(0.44, 0.66)
const G_HAND := Vector2(0.67, 0.6)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := K.material("prismatic_wing", WING_SHADER, {"white_col": Color("#fbfaff"), "edge_col": Color("#fff6dc")})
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


# A joint of the wing (its plane's point) in the wing node's space.
static func _wj(q: Vector2, side: float) -> Vector3:
	return _wing_warp(Vector3(q.x * side, q.y, 0.0), side) * WING_SCALE


static func _wing_warp(p: Vector3, side: float) -> Vector3:
	var out := absf(p.x)
	var z := -0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out
	# (the wing rides the chest, the gown the hips and thighs: where the long inner feathers hang down past her waist
	# they lie back over the gown, WING_CLEAR behind it, never in it, or they slid in and out of its back as she ran
	# (Ted, Dec 8). Measured with the wing folded back as wing_motion.gd holds it (WING_FOLD: between standing, 0.55, and
	# running, 0.82) and moved straight back from there, so the fold never swings the moved feathers in across her spine
	# into the other wing. The whole thickness of the wing moves together, so the feathers keep their layers.)
	var root := Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
	var folded := root + Basis(Vector3.UP, side * WING_FOLD) * (Vector3(p.x, p.y, z) * WING_SCALE)
	var push := _coat_push(folded.x, folded.y, folded.z) / WING_SCALE
	return Vector3(p.x + side * sin(WING_FOLD) * push, p.y, p.z + z - cos(WING_FOLD) * push)


# How far a point of the wing's sheet at (x, y, z) (model space) must move back to be WING_CLEAR behind the gown:
# a soft ramp (no crease where the push begins), from a grid of the gown's back made once.
const WING_CLEAR := 0.035
const WING_FOLD := 0.7
const CLEAR_SOFT := 0.025


static func _coat_push(x: float, y: float, z: float) -> float:
	if y > 1.44 or y < 0.9:
		return 0.0
	# (x -0.45..0.45 every 2 cm, y 0.9..1.44 every 2 cm: the wing never reaches lower)
	if not _cache.has("coat_back"):
		var g := PackedFloat32Array()
		for i in 46:
			for j in 28:
				g.append(_coat_back(-0.45 + 0.02 * i, 0.9 + 0.02 * j))
		_cache["coat_back"] = g
	var gb: PackedFloat32Array = _cache["coat_back"]
	var fx := clampf((x + 0.45) / 0.02, 0.0, 44.999)
	var fy := clampf((y - 0.9) / 0.02, 0.0, 26.999)
	var i0 := int(fx)
	var j0 := int(fy)
	var tx := fx - i0
	var ty := fy - j0
	var b := lerpf(lerpf(gb[i0 * 28 + j0], gb[i0 * 28 + j0 + 1], ty), lerpf(gb[(i0 + 1) * 28 + j0], gb[(i0 + 1) * 28 + j0 + 1], ty), tx)
	# (and a little more low down, where the coat's back panels swing back with a stride)
	var s := z - (b - WING_CLEAR - 0.03 * smoothstep(1.34, 1.12, y))
	if s <= -CLEAR_SOFT:
		return 0.0
	if s >= CLEAR_SOFT:
		return s
	return (s + CLEAR_SOFT) * (s + CLEAR_SOFT) / (4.0 * CLEAR_SOFT)


# The gown's back surface (z) behind the point (x, y); 1 (nothing to clear) where x is beyond its side.
static func _coat_back(x: float, y: float) -> float:
	var sd := 1.0 if x >= 0.0 else -1.0
	var lo := PI      # (x 0)
	var hi := PI - sd * PI * 0.5   # (her side)
	if absf(_coat_pt(y, hi).x) < absf(x):
		return 1.0
	for k in 12:
		var m := (lo + hi) * 0.5
		if absf(_coat_pt(y, m).x) < absf(x):
			lo = m
		else:
			hi = m
	return _coat_pt(y, (lo + hi) * 0.5).z


# The leading edge at t (0 the shoulder, 1/3 the elbow, 2/3 the wrist, 1 the hand's tip): one smooth curve.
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


# Across the wing at t: in its plane, square to the leading edge, toward the trailing edge.
static func _edge_dn(t: float) -> Vector2:
	var tg := (_edge(minf(t + 0.01, 1.0)) - _edge(maxf(t - 0.01, 0.0))).normalized()
	var dn := Vector2(tg.y, -tg.x)
	return dn if dn.y <= 0.0 else -dn


# The way a feather rooted at t points (angle in the wing's plane, 0 straight out, -PI/2 straight down): the
# secondaries hang down and a little in toward her, the primaries fan out from the wrist toward the tip.
static func _dir_a(t: float) -> float:
	if t < T_WRIST:
		return lerpf(-1.56, -1.34, t / T_WRIST)
	return lerpf(-1.36, -0.56, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.95))


# The section a feather rooted at edge fraction t belongs to.
static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


# How deep the wing's layers are at t (thick over the arm, thinner over the hand).
static func _thick(t: float) -> float:
	return 0.62 * lerpf(1.0, 0.5, smoothstep(0.5, 1.0, t))


# A layer's own small step at t (each feather a hair deeper than the one before it toward the tip, so neighbours in
# a row never share a plane). `face` 1 above, -1 beneath.
static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


static var _edge_pts := PackedVector2Array()


# The colour fields at q: [paleness above (white toward the leading edge), the rainbow's place (0 the root .. 1 the tips)].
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
	# (paleness: white toward the leading edge; the rainbow by how far out from her shoulder: violet at the root, red at
	# the tips)
	return Vector2(0.75 * (1.0 - smoothstep(0.015, 0.13, d)) + 0.12 * smoothstep(0.1, 0.0, q.x) * smoothstep(-0.2, 0.1, q.y),
			smoothstep(0.1, 1.28, q.length()))


# One feather: a vane from `root` along `dir`, `len` long, `hw` its half width (the leading vane `outer` times that),
# rows at `us` along it, columns at `vs` across. shape: 0 a primary (tapering to a rounded point, emarginated when
# `em` > 0), 1 a secondary (blunt, rounded), 2 a covert (short, round). z: its depth; cup lifts its middle, drop
# lowers its tip (toward `face`'s underside), curve bends it back along its length. UV = (across -1..1, along 0..1),
# UV2 = (seed, length), COLOR = (pos, paleness above, greyness beneath, 1), part = kind.
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0, em := 0.0) -> void:
	b.group()
	var perp := Vector2(-dir.y, dir.x)      # (toward the wing's tip / leading edge: the narrow outer vane's side)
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
			var f := _fields(q)
			b.paint(Color(pos, f.x, f.y, 1.0), kind)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz), side) * WING_SCALE, Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


const US_PRIMARY := [0.0, 0.12, 0.28, 0.44, 0.58, 0.7, 0.8, 0.88, 0.94, 0.98, 1.0]
const US_SECONDARY := [0.0, 0.22, 0.44, 0.64, 0.8, 0.9, 0.96, 1.0]
const US_COVERT := [0.0, 0.55, 0.86, 1.0]
const VS_FLIGHT := [-1.0, -0.3, 0.3, 1.0]
const VS_COVERT := [-1.0, 0.0, 1.0]


static func _wing_meshes(side: float) -> Array:
	var key := "swing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags:
		bg.use(["chest"])
	# ---- primaries: ten, from the hand, fanned and separate at their tips, the outer ones longest
	for i in 10:
		var s := float(i) / 9.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.38, -0.56, pow(s, 0.95))
		var len := lerpf(0.56, 0.9, s) - 0.07 * pow(s, 5.0)
		var z := (0.001 + 0.007 * s) * _thick(t)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.036, 0.5, z, 0, 0.0, K.hash1(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, 0.045 * len * _thick(t), 0.03, smoothstep(0.6, 1.0, s))
	# ---- secondaries and tertials: along the forearm and arm, hanging to a white trailing edge
	for i in 21:
		var f := float(i) / 20.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)       # from the wrist in toward her
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := lerpf(0.5, 0.45, smoothstep(0.0, 0.6, f)) + 0.05 * smoothstep(0.75, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)       # (the innermost ones hang straight, clear of her back)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t)
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.042, 0.78, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, 0.015)
	# ---- coverts, above (face 1) and beneath (face -1): rows of [kind of row, offset behind the edge, length, half
	# width, count, t from, t to, layer depth]
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.1, 0.2, 0.034, 21, 0.01, T_WRIST - 0.01, 0.013],
			["primary", 0.045, 0.19, 0.026, 10, T_WRIST + 0.005, 0.97, 0.016],
			["median", 0.068, 0.13, 0.03, 19, 0.0, T_WRIST - 0.02, 0.021],
			["lesser", 0.036, 0.085, 0.027, 18, 0.0, T_WRIST - 0.02, 0.029],
			["marginal", 0.012, 0.06, 0.021, 26, 0.0, 0.975, 0.037],
		]
		for r: Array in rows:
			if face < 0.0 and r[0] == "median":
				continue        # (beneath: greater, lesser and marginal underwing coverts)
			var cnt: int = r[4]
			for i in cnt:
				var t := lerpf(float(r[5]), float(r[6]), (float(i) + 0.5) / cnt)
				var dn := _edge_dn(t)
				var root := _edge(t) + dn * float(r[1])
				var a := _dir_a(t) + (0.12 if r[0] == "marginal" else 0.0)
				var len: float = float(r[2]) * lerpf(1.0, 0.8, smoothstep(T_WRIST, 1.0, t))
				var z := (-float(r[7]) * face + _stagger(t, face)) * _thick(t)
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.9, z, 2, 2.0,
						K.hash1(i * 7.3 + float(r[1]) * 131.0 + face), t, US_COVERT, VS_COVERT, 0.008 * face, 0.002 * face)
		# the alula: three small stiff feathers at the wrist, lying along the hand's leading edge
		for i in 3:
			var t := T_WRIST + 0.01
			var a := -0.18 - 0.12 * i
			_vane(bags[2], side, _edge(t) + _edge_dn(t) * (0.006 + 0.006 * i), Vector2(cos(a), sin(a)), 0.075 - 0.012 * i, 0.014,
					0.6, (-0.05 * face - 0.002 * i * face) * _thick(t), 2, 2.0, K.hash1(i + 40.0 + face), t, US_COVERT, VS_COVERT,
					0.01 * face, 0.002 * face)
	_edge_tube(bags, side)
	var out := []
	for bg in bags:
		out.append(bg.commit_rigid())
	_cache[key] = out
	return out


# The wing's leading edge: a soft rounded edge over the bones, one per section, from just in front of the edge line
# back over the marginal coverts' roots (above and beneath), slimmer toward the tip. COLOR.a: 1 its upper side.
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
			var endk := sqrt(1.0 - smoothstep(0.9, 1.0, t))       # (closing to a point at the very tip)
			var aw := 0.021 * lerpf(1.0, 0.6, smoothstep(0.5, 1.0, t)) * endk
			var az := 0.047 * _thick(t) * endk
			var cen := e + dn * 0.012
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				var f := _fields(q)
				b.paint(Color(t, f.x, f.y, smoothstep(0.35, -0.35, sin(ph))), 3.0)
				row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, az * sin(ph)), side) * WING_SCALE, Vector2(float(j) / sides, t),
						Vector2(0.37 + 0.1 * k, 0.1)))
			ids.append(row)
			cens.append(_wing_warp(Vector3(cen.x * side, cen.y, 0.0), side) * WING_SCALE)
		for i in n - 1:
			for j in sides:
				var j2 := (j + 1) % sides
				var o: Vector3 = (b.v[ids[i][j]] as Vector3) - (cens[i] as Vector3)
				b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], o)
				b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], o)



const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 white_col; uniform vec3 edge_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
// the rainbow the Prismatic pair share: t 0 red, through orange, yellow, green and blue, to 1 violet
vec3 spectrum(float t) { return hue(clamp(t, 0.0, 1.0) * 0.8); }

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	float pale = vc.g;
	float sp = vc.b;
	bool dorsal = FRONT_FACING;
	float av = abs(v);
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	// the rainbow by how far out from her shoulder (violet at the root, red at the tips), each flight feather a touch
	// warmer toward its own tip; softened a little toward white so the pearl sheen reads over it
	float t = clamp(sp + (kind < 1.5 ? 0.07 * (u - 0.5) : 0.025 * (u - 0.5)), 0.0, 1.0);
	vec3 rb = spectrum(1.0 - t);
	vec3 col = mix(rb, white_col, 0.2);
	col = mix(col, white_col, pale * 0.72);
	// (the coverts by her arm whiter and pearlier, the rainbow coming up through them as they go out: pearlescent, not neon)
	if (kind > 1.5 && kind < 2.5) { col = mix(col, white_col, 0.28 + 0.3 * (1.0 - smoothstep(0.15, 0.7, sp))); }
	else if (kind < 1.5) { col = mix(col, white_col, 0.12 * (1.0 - smoothstep(0.2, 0.6, sp))); }
	if (!dorsal) { col = mix(col, white_col, 0.3); }
	float glow = 0.0;
	if (kind > 2.5) {
		// the leading edge: pearl white touched with gold, tiny scalloped feathers over it
		col = mix(white_col, edge_col, 0.45 * vc.a);
		vec2 spp = vec2(UV.y * 150.0, UV.x * 14.0);
		spp.x += 0.5 * floor(spp.y);
		float sc = length(vec2(fract(spp.x) - 0.5, (fract(spp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(spp.x));
		col *= mix(0.94 + 0.07 * smoothstep(0.15, 0.5, sc), 0.98, scf);
	} else {
		if (kind < 1.5) {
			// flight feathers: the tip a little brighter and glinting
			glow = smoothstep(0.84, 0.98, u) * (1.0 - av * 0.5);
			col = mix(col, mix(rb, white_col, 0.45), glow * 0.5);
		}
		// barbs sweep out from the rachis toward the tip (fading out where they would shimmer)
		float ph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(ph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.96 + 0.06 * barbs;
		// the rachis: a fine white line down the middle, tapering
		float rw = mix(0.05, 0.012, u);
		float rl = (1.0 - smoothstep(rw, rw + 1.5 * fwidth(v), av)) * (1.0 - smoothstep(0.85, 0.98, u));
		col = mix(col, white_col, rl * 0.55);
		// soft shading: the covered root darker, each feather's edge a touch darker, each a hair different
		col *= 1.0 - 0.13 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.7 : 1.0);
		col *= 1.0 - 0.07 * smoothstep(0.7, 1.0, av);
		col *= 0.975 + 0.045 * h3(vec3(seed * 29.0, 1.0, 1.0));
	}
	// the pearly sheen over everything: a white film breaking into colour at a glancing angle (her armour's)
	vec3 fl = hue(fract(0.15 + 1.3 * ndv + seed * 0.21));
	float fk = pow(1.0 - ndv, 2.0);
	col = mix(col, white_col * (0.72 + 0.36 * fl), fk * 0.5);
	// now and then a glint runs out along a flight feather to its tip
	float tick = floor(TIME * 0.6 + seed * 13.0);
	float run = fract(TIME * 0.6 + seed * 13.0);
	float spark = step(0.86, h3(vec3(seed * 71.0, tick, 3.0))) * exp(-pow(abs((u - run) / 0.05), 2.0)) * (kind < 1.5 ? 1.0 : 0.0) * (1.0 - smoothstep(0.1, 0.4, av));
	vec3 lin = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ALBEDO = lin;
	ROUGHNESS = 0.55;
	SPECULAR = 0.42;
	EMISSION = lin * (0.07 + 0.25 * glow) + vec3(1.0) * spark * 0.6;
	BACKLIGHT = lin * 0.3;
}
"""


# ================================================================ the body's material and shader

static func material(skin_hex: String, two_sided: bool) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")
	return K.material("prismatic_seraph" + ("2" if two_sided else ""), head + SHADER.replace("$HEM", "%.4f" % HEM_Y), params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 pearl_col; uniform vec3 pearl_shade_col; uniform vec3 pearl_hi_col;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col;
uniform vec3 cloth_col; uniform vec3 cloth_shade_col; uniform vec3 sleeve_col;
uniform vec3 quilt_col; uniform vec3 quilt_dark_col; uniform vec3 leather_col; uniform vec3 leather_dark_col;
uniform vec3 glove_col; uniform vec3 crystal_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying vec2 uvb;

const float HEM_Y = $HEM;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	uvb = UV2;
	if (part > 2.5 && part < 3.5) {
		// the surcoat's lower half stirs, only ever out from her (never in through her legs)
		float k = smoothstep(0.95, HEM_Y, rp.y);
		float a = atan(rp.x, rp.z + 0.015);
		VERTEX += NORMAL * (0.5 + 0.5 * sin(TIME * 1.5 + a * 4.0 + rp.y * 7.0)) * 0.007 * k;
	} else if (part > 9.5 && part < 10.5 && UV2.x > 0.1) {
		// the scarf's tails stir, more toward their ends, outward only
		float t = UV.y;
		float w = 0.5 + 0.5 * sin(TIME * 2.6 - t * 8.0 + UV2.x * 3.0);
		VERTEX += NORMAL * w * 0.022 * t * t;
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
vec3 hue(float h) { return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
// the rainbow the Prismatic pair share: t 0 red, through orange, yellow, green and blue, to 1 violet
vec3 spectrum(float t) { return hue(clamp(t, 0.0, 1.0) * 0.8); }
// the thin film on her plate: its colour by the angle it is seen at (and a slow drift over the surface)
vec3 film(float ndv, vec3 p) { return hue(fract(0.12 + 1.45 * ndv + 0.35 * n3(p * 6.0) + 0.02 * TIME)); }

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.6;
	float spec = 0.35;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	vec3 nv = normalize(NORMAL);
	vec3 vv = normalize(VIEW);
	float ndv = clamp(dot(nv, vv), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	// polished: the sky's light from the reflected direction (so it reads as polished indoors too)
	float env = smoothstep(-0.45, 0.75, reflect(-wv, wn).y);
	vec3 pearl = mix(pearl_col, pearl_hi_col, 0.3 * env) * (0.86 + 0.15 * env);
	vec3 fl = film(ndv, rp);
	float fk = 0.2 + 0.6 * pow(1.0 - ndv, 1.4);
	vec3 pearl_f = pearl * mix(vec3(1.0), 0.48 + 0.64 * fl, fk);
	vec3 gold = mix(gold_col, gold_hi_col, 0.4 * env) * (0.72 + 0.38 * env);
	float plate = 0.0;     // how much of this is pearl plate
	float gl = 0.0;        // how much is gold
	float ax = abs(rp.x);
	if (part < 0.5) {
		c = skin_col;
		rough = 0.5;
		spec = 0.4;
		// (up her chest and neck the skin's fill eases to her face's, so face, neck and chest share one shade tone:
		// Ted, Dec 9, "in shade the base of the neck and upper chest go dark/mauve")
		back = mix(skin_col * vec3(0.5, 0.2, 0.15) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
	} else if (part < 1.5) {
		// the plates (COLOR.a says which)
		plate = 1.0;
		c = pearl_f;
		float kind = vcol.a;
		if (kind > 0.9) {
			// a pauldron's cap: a gold line down its crest, another following its lower edge
			gl = band(UV.x, 0.012) * step(0.3, UV.y) * step(UV.y, 0.9) + band(UV.y - 0.84, 0.012);
		} else if (kind > 0.7) {
			gl = band(UV.y - 0.72, 0.02);
		} else if (kind > 0.55) {
			// a vambrace: a fine engraved rainbow line round it at its middle
			float rbl = band(UV.y - 0.55, 0.012);
			c = mix(c, mix(spectrum(fract(UV.x * 2.0 + TIME * 0.05)), vec3(1.0), 0.3), rbl);
			emit += spectrum(fract(UV.x * 2.0 + TIME * 0.05)) * rbl * 0.3;
		} else if (kind > 0.47) {
			// a greave: plain, polished
		} else if (kind > 0.42) {
			// a cuisse: a gold line down its crease
			gl = band(UV.x - 0.47, 0.01) * step(0.05, UV.y);
		} else if (kind > 0.37) {
			// a knee cop
		} else if (kind > 0.32) {
			// a sabaton: lames across the instep, a gold toe cap, a fine gold edge round the sole
			float lz = (rp.z - 0.02) / 0.038;
			gl = band(fract(lz) - 0.5, 0.05) * step(0.0, lz) * step(rp.z, 0.16) * step(0.011, rp.y) * 0.8;
			gl = max(gl, smoothstep(0.172, 0.176, rp.z));
			gl = max(gl, band(rp.y - 0.0085, 0.0013));
		} else if (kind > 0.27) {
			// the tasset: a gold chevron over the diamond, a fine line down its middle below it
			gl = band(UV.y - (1.352 - 0.6 * abs(UV.x)), 0.0016) + band(UV.x, 0.0013) * step(UV.y, 1.29);
		} else if (kind > 0.22) {
			// the collar: a gold line round its foot
			gl = band(rp.y - 1.902, 0.0015);
		} else {
			// the scabbard: a crystal window down its outer face, the blade seen through it
			float w = abs(fract(UV.x + 0.5) - 0.5);
			float win = (1.0 - smoothstep(0.07, 0.085, w)) * step(0.1, UV.y) * step(UV.y, 0.84);
			gl = band(w - 0.095, 0.008) * step(0.08, UV.y) * step(UV.y, 0.86);
			vec3 cr = mix(crystal_col, 0.45 + 0.65 * fl, 0.5);
			c = mix(c, cr, win);
			emit += cr * win * 0.25;
			plate = 1.0 - win;
		}
	} else if (part < 2.5) {
		// the breastplate (the torso): pearl plate, gold inlay lines
		plate = 1.0;
		c = pearl_f;
		float y = rp.y;
		if (y > 1.39) {
			if (rp.z > 0.0) {
				// the yoke: a V from her shoulders to a point under the throat's diamond
				float yv = 1.787 + 0.6 * ax;
				gl += band(y - yv, 0.0022);
				gl += band(y - yv + 0.009, 0.0009) * 0.7;
				// under the bust: an arc each side meeting at her middle
				float yu = 1.552 + 2.0 * pow(max(ax - 0.07, 0.0), 2.0) + 0.012 * (1.0 - smoothstep(0.0, 0.07, ax));
				gl += band(y - yu, 0.002) * step(ax, 0.16);
				// a ridge down her middle, from the yoke to the waist
				float keel = band(rp.x, 0.0011) * step(y, yv) * step(1.41, y);
				c = mix(c, pearl_shade_col, keel * 0.45);
				// the abdomen's lames
				for (int i = 0; i < 3; i++) {
					float ly = 1.437 + 0.034 * float(i) + 0.008 * (1.0 - smoothstep(0.0, 0.14, ax));
					gl += band(y - ly, 0.0013) * step(ax, 0.13) * 0.85;
				}
				// the side plates: a gold-edged plate over each flank, a shade darker (the film shows more there)
				float sx = 0.112 + 0.12 * (y - 1.42);
				gl += band(ax - sx, 0.0016) * step(y, yu + 0.004) * step(1.41, y);
				c = mix(c, c * mix(vec3(0.93), 0.75 + 0.35 * fl, 0.5), smoothstep(sx, sx + 0.004, ax) * step(y, yu + 0.004) * 0.6);
			} else {
				// her back: a yoke over the shoulder blades, a seam down the spine, lames at the waist
				gl += band(y - (1.745 - 0.3 * ax), 0.002);
				c = mix(c, pearl_shade_col, band(rp.x, 0.0012) * step(y, 1.74) * 0.4);
				gl += (band(y - 1.44, 0.0013) + band(y - 1.475, 0.0013)) * 0.8;
			}
		} else {
			// below the belt: the fauld's lames, each lying over the next
			float f = (1.373 - y) / 0.04;
			gl += band(y - (1.373 - 0.04 * floor(f + 0.5)), 0.0014) * step(0.3, f);
			c *= 0.9 + 0.1 * (1.0 - fract(f));
		}
		c *= 1.0 - 0.06 * (1.0 - smoothstep(-0.2, 0.4, nv.y + 0.2));
	} else if (part < 3.5) {
		// the surcoat: white, softly folded; a watercolour rainbow bleeding up from the hem (its top wandering) and a
		// little up the front edges; gold bands and runes round the hem, a gold border down the fronts
		float L = max(uvb.x, 0.01);
		float s = UV.x;
		float hh = rp.y - HEM_Y;
		float fe = min(s, L - s);
		vec3 cl = cloth_col * (0.94 + 0.06 * n3(vec3(s * 9.0, rp.y * 2.5, 1.0)));
		float top = 0.2 + 0.09 * n3(vec3(s * 5.0, 3.0, 0.0)) + 0.035 * sin(s * 11.0);
		float bleed = 1.0 - smoothstep(top - 0.15, top, hh);
		bleed = max(bleed, (1.0 - smoothstep(0.0, 0.075, fe)) * 0.5 * smoothstep(1.25, 0.6, rp.y));
		float wash = n3(vec3(s * 3.0, rp.y * 4.0, 7.0));
		vec3 rb = mix(hue(fract(s * 0.5 + rp.y * 0.4 + wash * 0.3 + TIME * 0.015)), vec3(1.0), 0.3);
		cl = mix(cl, rb * 0.92 + 0.06, bleed * 0.82);
		float g = band(hh - 0.03, 0.0055) + band(hh - 0.047, 0.0014) + band(hh - 0.158, 0.0014);
		// runes: a ring with a lozenge in it every 12 cm round, between the lines
		vec2 rq = vec2((fract(s / 0.12) - 0.5) * 0.12, hh - 0.102);
		float rr = length(rq);
		float rune = band(rr - 0.03, 0.0014) + band(rr - 0.024, 0.0008) * 0.7;
		rune += band((abs(rq.x) / 0.013 + abs(rq.y) / 0.02 - 1.0) * 0.009, 0.0012);
		rune += band(rq.x, 0.0009) * step(rr, 0.03) * step(0.02, abs(rq.y));
		g += rune * step(rr, 0.033);
		g += (band(fe - 0.017, 0.0018) + band(fe - 0.024, 0.0008) * 0.7) * step(HEM_Y + 0.05, rp.y);
		gl = clamp(g, 0.0, 1.0);
		c = cl;
		c *= 1.0 - 0.08 * (1.0 - smoothstep(-0.3, 0.3, nv.y + 0.1));
		// (its lining: plain pearl-white silk, a soft sheen, no hem colour: it shows when a panel lifts)
		if (!FRONT_FACING) { c = mix(cloth_col * 0.93, pearl_hi_col, 0.25 * fres) * (0.96 + 0.04 * n3(vec3(s * 9.0, rp.y * 3.0, 2.0))); gl = 0.0; }
		rough = 0.85;
		spec = 0.2;
		back = cl * 0.25;
	} else if (part < 4.5) {
		// a diamond: clear, each facet flashing its own colour as she turns, fire in it
		float f = h3(vec3(UV.x * 7.13 + 0.5, floor(rp.y * 40.0), 1.0));
		vec3 fire = hue(fract(f + ndv * 1.7 + TIME * 0.04));
		c = mix(vec3(0.93, 0.95, 1.0), fire, 0.55);
		emit = fire * (0.25 + 0.55 * pow(ndv, 3.0)) + vec3(0.6) * pow(ndv, 12.0);
		rough = 0.05;
		spec = 0.9;
		metal = 0.15;
	} else if (part < 5.5) {
		// white sleeves: a fine weave, a soft sheen
		c = sleeve_col * (0.95 + 0.05 * n3(rp * 320.0));
		c *= 1.0 - 0.05 * (1.0 - smoothstep(-0.3, 0.5, nv.y));
		c = mix(c, vec3(1.0), fres * 0.15);
		rough = 0.75;
		spec = 0.25;
		back = c * 0.2;
	} else if (part < 6.5) {
		gl = 1.0;
	} else if (part < 7.5) {
		// the hose: quilted in diamonds, silver-lilac
		float qa = (rp.y + (rp.x + rp.z) * 0.85) / 0.028;
		float qb = (rp.y - (rp.x - rp.z) * 0.85) / 0.028;
		float seam = max(band(fract(qa) - 0.5, 0.04), band(fract(qb) - 0.5, 0.04));
		float puff = sin(fract(qa) * 3.1416) * sin(fract(qb) * 3.1416);
		c = quilt_col * (0.86 + 0.16 * puff);
		c = mix(c, quilt_dark_col, seam * 0.55);
		c = mix(c, c * (0.7 + 0.45 * fl), fres * 0.4);
		rough = 0.6;
		spec = 0.35;
	} else if (part < 8.5) {
		// leather: the belt studded with gold, the sword belt stitched
		c = leather_col * (0.88 + 0.14 * n3(rp * 180.0));
		c = mix(c, leather_dark_col, band(UV.y - 0.0, 0.08) + band(UV.y - 1.0, 0.08));
		if (vcol.a > 0.75) {
			vec2 q = vec2(fract(UV.x * 32.0) - 0.5, (UV.y - 0.5) * 1.6);
			gl = inside(length(q) - 0.2);
		} else {
			float st = band(abs(UV.y - 0.5) - 0.24, 0.025) * step(0.45, fract(UV.x * 90.0));
			c = mix(c, gold_dark_col * 1.3, st * 0.8);
		}
		rough = 0.55;
		spec = 0.3;
	} else if (part < 9.5) {
		// pearl-white gloves
		c = glove_col * (0.96 + 0.04 * n3(rp * 260.0));
		c = mix(c, c * (0.7 + 0.45 * fl), fres * 0.35);
		rough = 0.45;
		spec = 0.4;
	} else if (part < 10.5) {
		// the scarf: sheer white running into a rainbow toward its ends, a gold edge at the very end
		float along = uvb.x < 0.1 ? 0.0 : UV.y;
		float bl = smoothstep(0.22, 0.95, along + 0.1 * (n3(vec3(UV.x * 2.0, along * 6.0, uvb.x * 9.0)) - 0.5));
		vec3 rb = mix(hue(fract(along * 0.85 + uvb.x * 0.27 + TIME * 0.03)), vec3(1.0), 0.25);
		c = mix(cloth_col, rb, bl * 0.85);
		gl = band(along - 0.985, 0.008) * step(0.1, uvb.x);
		if (!FRONT_FACING) { c *= 0.88; }
		rough = 0.6;
		spec = 0.3;
		back = c * 0.5;
	} else {
		// crystal: clear and pale, the film strong in it, a little light of its own
		c = mix(crystal_col, 0.45 + 0.65 * fl, 0.45);
		emit = c * 0.25 + vec3(0.5) * pow(ndv, 10.0);
		rough = 0.08;
		spec = 0.8;
	}
	gl = clamp(gl, 0.0, 1.0);
	if (plate > 0.0) {
		// pearl plate: satin-polished, a little of its own light where the film shows (so it reads in shade too)
		rough = mix(rough, 0.24, plate);
		spec = mix(spec, 0.62, plate);
		metal = mix(metal, 0.16, plate);
		emit += (fl * fres * 0.1 + pearl_hi_col * env * 0.05) * plate;
	}
	if (gl > 0.0) {
		c = mix(c, gold, gl);
		rough = mix(rough, 0.28, gl);
		spec = mix(spec, 0.6, gl);
		metal = mix(metal, 0.55, gl);
		emit = mix(emit, gold_col * 0.09, gl);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = 0.18;
	RIM_TINT = 0.5;
}
"""
