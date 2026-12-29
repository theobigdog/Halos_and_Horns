# Jess (demon; Ted, Dec 11: "Jessica's (Jessique's) husband is nick-named boop ... Jessica is blonde and a total
# fucking smart-ass, who says weird random shit all the time. Could we make "1 more" skin set for these two? ... Jess is
# definitely the demon. She should breathe fire once in a while, if possible, maybe even shoot it out her nose"). Her
# husband's angel is Boop (boop*.gd). A NOD to a real woman through theme only, never her likeness: an ORIGINAL
# smart-ass diva of a demon. On the tall women's figure (tall_figure.gd, F):
#   - her head (jess_head.gd, on woman_face.gd): super long blonde hair down her back to the small of it, one
#     brow cocked high over a lopsided red smirk, green demon eyes, gold hoops; every 6-12 s she snorts fire out of her
#     nostrils (now and then a puff out of her mouth) and a wisp of smoke curls up after (all in the head's shader);
#   - a cropped red leather moto jacket worn open: wide lapels with silver studs at their points, a stand-up collar at
#     the back of her neck, a silver zip down its left front edge, zipped cuffs, seams across the yoke;
#   - under it a cropped black tee printed in our own wonky lettering ("I SMELL / PURPLE"; Dec 13: kept on the note-writer's "do NOT change the shirt"), a sliver of
#     her middle showing between it and her jeans;
#   - ripped skinny jeans (torn across both knees and up one thigh, black fishnet over her skin in the tears, frayed
#     white threads across them), a black belt studded in silver with a buckle;
#   - chunky black lace-up boots on thick lug soles;
#   - a glossy red devil's tail with a spade tip out of the small of her back (its own bones: Sway);
#   - crown (crown(), "horns_sass"): her own glossy candy-red devil horns, the left one's tip bent over, a little black
#     bow at the right one's foot;
#   - wings (wings()): small bat wings (demon_wings.gd's bones and membrane, scaled down) in black and red.
# The skin above the tee's neckline is its own shadowless piece (Jess_Bare, F.split_bare), as her head's neck is.
# Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her left, the T-pose), skinned by K's Bag; one shader
# (SHADER) paints the body from each vertex's rest position, part id, COLOR and UVs.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/jess_head.gd")
const DemonWings = preload("res://scripts/demon_wings.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")
const NAME := "Jess"
const LABEL := "Vintage Virago"   # (renamed, Dec 11: Street Rat, then Vintage Vixen; Dec 26: Vintage Virago, one Vixen is enough; NAME stays "Jess" so saved looks still work)
const ROLE := "demon"
const CROWN := "horns_sass"
const CROWN_LABEL := "Sass horns"

# Colours as seen (the shaders turn them linear). Her skin is her head's (H.PALETTE).
const PALETTE := {
	"skin": "#eec4a6",   # (Dec 11: a natural fair tone; her first, rosier one is the demons' "Meatsuit" skin now)
	"leather": "#b8141f", "leather_dark": "#4c060c", "leather_hi": "#ff7a6a",
	"tee": "#1a181c", "ink": "#f2ece0",
	"denim": "#4a6a99", "denim_dark": "#1f3053", "denim_light": "#a9c0dc", "thread": "#d99a3c", "fray": "#eef0f2",
	"net": "#0c0a0c", "belt": "#141214", "metal": "#d2d6de",
	"boot": "#161316", "sole": "#28252a", "lace": "#2c282e",
	"tail": "#c8162a", "tail_dark": "#5a0612",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_TOP := 1.0        # the torso: skin above the tee's neckline, the tee, the jacket over it, her middle, the jeans' top
const P_SLEEVE := 2.0     # the arms: leather sleeves, skin past the cuff
const P_EDGE := 3.0       # the jacket's leather pieces on top: COLOR.a 1 a lapel, 0.8 the zip edge, 0.6 an edge,
                          # 0.5 the collar, 0.4 the hem band, 0.3 a cuff, 0.2 the tee's hem
const P_METAL := 4.0      # studs, the buckle, zip pulls
const P_BELT := 5.0
const P_DENIM := 6.0      # the legs (UV.x round the leg, 0.5 behind)
const P_BOOT := 7.0       # COLOR.a 1 the leather, 0.5 the sole
const P_TAIL := 8.0       # UV2.x along it (0 root .. 1 the spade's point)

# Her outfit's lines (model space at rest)
const NECK_V := [1.8, 0.085, 2.0]   # the tee's scoop (as F.use_open: its bottom, half width, shape)
const BARE_X := 0.072               # how far out it bares her collarbones (F.use_bones)
const JK_TOP := 1.885      # the lapels' tops
const JK_HEM := 1.425      # the jacket's hem (cropped at her waist)
const TEE_HEM := 1.335     # the tee's hem (cropped)
const JEAN_TOP := 1.29     # the jeans' top (low on her hips)
const BELT_Y := 1.265      # the belt's middle
const BELT_H := 0.014      # its half height
const CUFF_X := 0.93       # where a sleeve's zipped cuff begins (out from her middle)
const BOOT_TOP := 0.42

static var _cache := {}


# The jacket's opening: its front edges' half width by height (wide open over the tee).
static func open_x(y: float) -> float:
	return K.curve([[1.4, 0.1], [1.5, 0.104], [1.6, 0.108], [1.7, 0.1], [1.8, 0.084], [1.89, 0.062]], y)


# How wide a lapel lies outside the opening by height (its point at 1.64, widest high on her chest).
static func lapel_w(y: float) -> float:
	return K.curve([[1.635, 0.0], [1.68, 0.018], [1.76, 0.036], [1.83, 0.04], [1.87, 0.03], [1.892, 0.02]], y)


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var tail := Sway.ensure_bones(sk)   # (before the first K.put makes the skin)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)
	F.use_bones(1.0, BARE_X)
	_add(sk, slot, role, skin_hex, tail)
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)
	F.use_bones()


static func _add(sk: Skeleton3D, slot: String, role: String, skin_hex: String, tail: bool) -> void:
	var skin := skin_hex if skin_hex != "" else str(PALETTE["skin"])
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "Jess_Body", _body_mesh(), material(skin, false))
			K.put(sk, "Jess_Bare", _bare_mesh(), material(skin, false, true))
			K.put(sk, "Jess_Jacket", _jacket_mesh(), material(skin, true))
		"lower":
			K.put(sk, "Jess_Legs", _legs_mesh(), material(skin, false))
			K.put(sk, "Jess_Tail", Sway.remapped(_tail_mesh(), sk, tail), material(skin, false))
			if tail and sk.get_node_or_null("JessSway") == null:
				var s := Sway.new()
				s.name = "JessSway"
				sk.add_child(s)


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ the body: torso, sleeves, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	b.paint(Color(1, 1, 1), P_TOP)
	F.torso(b, 64, 1.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_SLEEVE)
		F.arm(b, side, P_TOP)
		b.group()
		b.paint(Color(1, 1, 1), P_SKIN)
		F.hand(b, side)
	var both := F.split_bare(F.true_normals(b, b.commit(), true), P_TOP, NECK_V)
	_cache["body"] = both[0]
	_cache["bare"] = both[1]
	return _cache["body"]


static func _bare_mesh() -> ArrayMesh:
	_body_mesh()
	return _cache["bare"]


# ================================================================ the jacket's leather on top, the tee's hem, the belt

static func _jacket_mesh() -> ArrayMesh:
	if _cache.has("jacket"):
		return _cache["jacket"]
	var b := K.Bag.new()
	b.use(F.rule())
	_lapels(b)
	_collar(b)
	_band(b, JK_HEM, 0.011, 0.0042, Color(1, 1, 1, 0.4), true)
	_band(b, TEE_HEM, 0.005, 0.0022, Color(1, 1, 1, 0.2), false)
	for side: float in [-1.0, 1.0]:
		_cuff(b, side)
	_belt(b)
	_studs(b)
	_cache["jacket"] = b.commit()
	return _cache["jacket"]


# A band lying on her front along a line: rows along ys/xs (points ON the fitted surface), `w` wide across them (in x),
# `d` out from the surface, rounded over its edges (hell_receptionist.gd's way).
static func _strip(b, ys: Array, xs: Array, ws: Array, d: float, across := 7) -> void:
	var rows := []
	var uvs := []
	for i in ys.size():
		var row := []
		var uvr := []
		for j in across:
			var v := -1.0 + 2.0 * j / (across - 1)
			var lift := d * sqrt(maxf(1.0 - pow(absf(v), 4.0), 0.0)) + 0.0012
			row.append(F.torso_front(float(ys[i]), float(xs[i]) + v * float(ws[i]) * 0.5, lift, 1.0))
			uvr.append(Vector2(v, float(ys[i])))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.2), false, uvs)


# Each front: a lapel folded back over the chest (from the collar to its point), then the front's edge on down to the
# hem (the left one carrying the zip).
static func _lapels(b) -> void:
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1.0), P_EDGE)
		var ys := []
		var xs := []
		var ws := []
		var n := 26
		for i in n + 1:
			var y := lerpf(JK_TOP + 0.006, 1.632, float(i) / n)
			var w := lapel_w(y) + 0.008
			ys.append(y)
			xs.append(side * (open_x(y) + w * 0.5 - 0.004))
			ws.append(w)
		_strip(b, ys, xs, ws, 0.0042, 9)
		b.group()
		b.paint(Color(1, 1, 1, 0.8 if side > 0.0 else 0.6), P_EDGE)
		ys = []
		xs = []
		ws = []
		n = 18
		for i in n + 1:
			var y := lerpf(1.66, JK_HEM - 0.008, float(i) / n)
			ys.append(y)
			xs.append(side * (open_x(y) + 0.006))
			ws.append(0.014)
		_strip(b, ys, xs, ws, 0.0032)


# The collar: standing up round the back of her neck from one lapel's top to the other's, flaring a little.
static func _collar(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_EDGE)
	var p0 := F.torso_front(JK_TOP, open_x(JK_TOP) + 0.01, 0.0, 1.0)
	var th0 := atan2(p0.x, p0.z)
	var rows := []
	var uvs := []
	var segs := 40
	for e in [[1.868, 0.0025], [1.882, 0.0055], [1.9, 0.008], [1.918, 0.0115], [1.93, 0.0155], [1.934, 0.018]]:
		var row := []
		var uvr := []
		for k in segs + 1:
			var th := lerpf(th0, TAU - th0, float(k) / segs)
			var p := F.torso_th(float(e[0]), th, 0.0, 1.0)
			var outw := Vector3(p.x, 0.0, p.z).normalized()
			row.append(p + outw * float(e[1]))
			uvr.append(Vector2(float(k) / segs, float(e[0])))
		rows.append(row)
		uvs.append(uvr)
	# (and back down its outside, a leather thickness out)
	for e in [[1.934, 0.022], [1.92, 0.0195], [1.89, 0.0125], [1.872, 0.0075]]:
		var row := []
		var uvr := []
		for k in segs + 1:
			var th := lerpf(th0, TAU - th0, float(k) / segs)
			var p := F.torso_th(float(e[0]), th, 0.0, 1.0)
			var outw := Vector3(p.x, 0.0, p.z).normalized()
			row.append(p + outw * float(e[1]))
			uvr.append(Vector2(float(k) / segs, float(e[0])))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), false, uvs)


# A band round her at height y (half height h, d out): the jacket's hem (only where the jacket is: open at the front)
# or the tee's rolled hem (all round).
static func _band(b, y: float, h: float, d: float, col: Color, open: bool) -> void:
	b.group()
	b.paint(col, P_EDGE)
	var th0 := 0.0
	if open:
		var p0 := F.torso_front(y, open_x(y) + 0.012, 0.0, 1.0)
		th0 = atan2(p0.x, p0.z)
	var segs := 64
	var rows := []
	for e in [[-h - 0.002, 0.0012], [-h, d * 0.8], [-h * 0.5, d], [h * 0.5, d], [h, d * 0.85], [h + 0.002, 0.0012]]:
		var row := []
		for k in segs + (1 if open else 0):
			var th := lerpf(th0, TAU - th0, float(k) / segs) if open else TAU * k / segs
			row.append(F.torso_th(y + float(e[0]), th, float(e[1]), 1.0))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), not open)


static func _cuff(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 0.3), P_EDGE)
	var rings := []
	var n := 22
	for e in [[CUFF_X - 0.004, 0.0015], [CUFF_X, 0.0048], [CUFF_X + 0.008, 0.0056], [0.958, 0.0054], [0.966, 0.004], [0.968, 0.001]]:
		var ring := []
		for j in n:
			ring.append(F.arm_point(side, float(e[0]), TAU * j / n, float(e[1])))
		rings.append(ring)
	b.tube(rings, false)


# The belt: a black leather band round her hips over the jeans' top; a silver buckle (a frame and its prong) at the front.
static func _belt(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BELT)
	var segs := 72
	var rows := []
	for e in [[-BELT_H - 0.002, 0.0015], [-BELT_H, 0.0055], [BELT_H, 0.0055], [BELT_H + 0.002, 0.0015]]:
		var row := []
		for k in segs:
			row.append(F.torso_th(BELT_Y + float(e[0]), TAU * k / segs, float(e[1]), 1.0))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true)
	# the buckle: a rounded rectangular frame standing off the belt at her front
	b.group()
	b.paint(Color(1, 1, 1, 1), P_METAL)
	var c := F.torso_th(BELT_Y, 0.0, 0.0085, 1.0)
	var fr := []
	var nf := 28
	for k in nf + 1:
		var a := TAU * k / nf
		var q := Vector2(cos(a), sin(a))
		q = q.sign() * Vector2(pow(absf(q.x), 0.5), pow(absf(q.y), 0.5)) * Vector2(0.024, 0.017)
		fr.append(c + Vector3(q.x, q.y, 0.0))
	b.round_tube(fr, Vector3(0, 0, 1), 6, func(_t: float) -> float: return 0.0022, false)


# Silver studs: a pyramid at each lapel's point and along the belt.
static func _studs(b) -> void:
	b.paint(Color(1, 1, 1, 1), P_METAL)
	for side: float in [-1.0, 1.0]:
		for e in [[1.665, 0.01], [1.7, 0.02], [1.74, 0.028]]:
			var y: float = e[0]
			var x: float = side * (open_x(y) + float(e[1]))
			var p := F.torso_front(y, x, 0.006, 1.0)
			_pyramid(b, p, Vector3(p.x, 0.0, p.z + 0.2).normalized(), 0.0042)
	for k in 22:
		var th := PI * 0.25 + (TAU - PI * 0.5) * (k + 0.5) / 22.0
		var p := F.torso_th(BELT_Y, th, 0.0062, 1.0)
		_pyramid(b, p, Vector3(p.x, 0.0, p.z).normalized(), 0.0036)


static func _pyramid(b, c: Vector3, n: Vector3, s: float) -> void:
	b.group()
	var u := n.cross(Vector3.UP).normalized()
	if u.length() < 0.5:
		u = Vector3.RIGHT
	var v := n.cross(u).normalized()
	var top: int = b.add(c + n * s * 0.8)
	var base := []
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		base.append(b.add(c + (u * cos(a) + v * sin(a)) * s))
	for k in 4:
		b.tri(top, base[k], base[(k + 1) % 4], n + (u * cos(TAU * (k + 0.5) / 4.0 + PI * 0.25) + v * sin(TAU * (k + 0.5) / 4.0 + PI * 0.25)))


# ================================================================ the legs: ripped skinny jeans, chunky boots

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_DENIM)
		var rings := []
		var uv2s := []
		for y: float in F.leg_ys(F.LEG_TOP, BOOT_TOP - 0.05):
			var ring := []
			for j in 24:
				ring.append(F.leg_point(side, y, TAU * j / 24.0, 0.0055 + 0.002 * smoothstep(0.8, 0.5, y)))
			rings.append(ring)
			uv2s.append(Vector2(y, side))
		b.tube(rings, false, uv2s)
		# the boot's shaft: padded collar at the top, laced up the front, wide over the ankle
		b.group()
		b.paint(Color(1, 1, 1, 1), P_BOOT)
		var shaft := []
		var ys := [BOOT_TOP + 0.006, BOOT_TOP + 0.004, BOOT_TOP - 0.004, 0.37, 0.32, 0.27, 0.22, 0.17, 0.13, 0.1, 0.08]
		var dd := [0.004, 0.02, 0.024, 0.022, 0.02, 0.019, 0.019, 0.02, 0.021, 0.02, 0.019]
		for k in ys.size():
			var ring := []
			var y: float = ys[k]
			for j in 24:
				ring.append(F.leg_point(side, y, TAU * j / 24.0, float(dd[k])))
			shaft.append(ring)
		b.tube(shaft, false)
		_boot_foot(b, side)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# The boot's foot (friskers.gd's, chunkier): rings round it on a deep lug sole, a raised heel and a rounded toe cap.
const SHOE_Z0 := -0.135
const SHOE_Z1 := 0.216
const SHOE_W := [[0.0, 0.036], [0.2, 0.04], [0.45, 0.047], [0.62, 0.05], [0.78, 0.048], [0.9, 0.041], [1.0, 0.028]]
const SHOE_TOP := [[0.0, 0.125], [0.1, 0.135], [0.28, 0.136], [0.42, 0.122], [0.58, 0.094], [0.74, 0.078], [0.88, 0.07], [1.0, 0.056]]
const SOLE_TOP := [[0.0, 0.045], [0.22, 0.045], [0.3, 0.038], [0.45, 0.032], [0.6, 0.03], [1.0, 0.029]]


static func _shoe_end(t: float) -> float:
	return pow(maxf(1.0 - pow(absf(2.0 * t - 1.0), 7.0), 0.0), 0.5)


static func _boot_foot(b, side: float) -> void:
	var x0 := F.HIP_X * side
	var nr := 24
	var ns := 18
	var rings := []
	var srings := []
	for i in nr + 1:
		var t := float(i) / nr
		t = 0.5 - 0.5 * cos(t * PI)
		var z := lerpf(SHOE_Z0, SHOE_Z1, t)
		var re := _shoe_end(t)
		var w: float = K.curve(SHOE_W, t) * re + 0.0004
		var top: float = K.curve(SHOE_TOP, t)
		var bot: float = K.curve(SOLE_TOP, t) - 0.001
		var mid := (top + bot) * 0.5
		var hh := (top - bot) * 0.5 * lerpf(0.4, 1.0, re) + 0.0004
		var xin := 0.004 * smoothstep(0.5, 1.0, t)
		var ring := []
		for j in ns:
			var a := TAU * j / ns
			var cx := cos(a)
			var sy := sin(a)
			var e := 2.0 / 2.7
			var px := signf(cx) * pow(absf(cx), e) * w
			var py := signf(sy) * pow(absf(sy), e if sy > 0.0 else 0.45) * hh
			ring.append(Vector3(x0 + px - xin * side, mid + py, z))
		rings.append(ring)
		var sw: float = K.curve(SHOE_W, t) * re + 0.005 * lerpf(0.3, 1.0, re)
		var arch := smoothstep(0.24, 0.3, t) * smoothstep(0.5, 0.42, t)
		var s0 := 0.0 + 0.01 * arch
		var s1: float = K.curve(SOLE_TOP, t) + 0.0015
		var sring := []
		for j in 10:
			var corner: Vector2 = [Vector2(1, -1), Vector2(1, -0.2), Vector2(1, 0.6), Vector2(0.92, 1), Vector2(0.5, 1),
					Vector2(-0.5, 1), Vector2(-0.92, 1), Vector2(-1, 0.6), Vector2(-1, -0.2), Vector2(-1, -1)][j]
			sring.append(Vector3(x0 + corner.x * sw - xin * side, lerpf(s0, s1, corner.y * 0.5 + 0.5), z))
		srings.append(sring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BOOT)
	b.tube(rings, true)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_BOOT)
	b.tube(srings, true)


# Out of the small of her back between her cropped tee and her jeans, down behind her in a lazy S and curling up beside
# her right hip, a spade on the tip. Skinned to three bones in a chain (Sway), so it swishes as one supple whip.
const TAIL := [Vector3(0.0, 1.31, -0.096), Vector3(0.0, 1.283, -0.166), Vector3(-0.022, 1.198, -0.243), Vector3(-0.06, 1.058, -0.293),
		Vector3(-0.11, 0.933, -0.308), Vector3(-0.17, 0.863, -0.29), Vector3(-0.218, 0.878, -0.256), Vector3(-0.24, 0.948, -0.233)]
const TAIL_SPLIT := [0.3, 0.62]     # where along it the second and third bones take over
const SPADE_K := 1.35     # the spade's size (Ted, Dec 11: "about 25%, or whatever might look good with the horn-size increase")


static func _tail_path() -> Array:
	if _cache.has("tail_path"):
		return _cache["tail_path"]
	var path := K.spline(TAIL, 36)
	_cache["tail_path"] = path
	return path


static func _tail_weights(t: float) -> Dictionary:
	var a := smoothstep(TAIL_SPLIT[0] - 0.07, TAIL_SPLIT[0] + 0.07, t)
	var c := smoothstep(TAIL_SPLIT[1] - 0.07, TAIL_SPLIT[1] + 0.07, t)
	var w := {}
	var w0 := 1.0 - a
	var w1 := a - c
	if w0 > 0.001:
		w[Sway.BONES[0][2]] = w0
	if w1 > 0.001:
		w[Sway.BONES[1][2]] = w1
	if c > 0.001:
		w[Sway.BONES[2][2]] = c
	return w


static func _tail_mesh() -> ArrayMesh:
	if _cache.has("tail"):
		return _cache["tail"]
	var b := K.Bag.new()
	var path := _tail_path()
	var cnt := path.size()
	var total := 0.0
	for i in range(1, cnt):
		total += (path[i] as Vector3).distance_to(path[i - 1])
	# (the spade's length on top, for the along coordinate)
	var spade_len := 0.075 * SPADE_K
	var full := total + spade_len
	var along := []
	var acc := 0.0
	for i in cnt:
		if i > 0:
			acc += (path[i] as Vector3).distance_to(path[i - 1])
		along.append(acc / full)
	b.use(["hips"])
	b.group()
	b.paint(Color(1, 1, 1, 1), P_TAIL)
	var fr: Array = K.frames(path, Vector3(1.0, 0.0, 0.0))
	var sides := 10
	var rings := []
	var u2 := []
	for i in cnt:
		var t := float(i) / (cnt - 1)
		var r := lerpf(0.0175, 0.0066, pow(t, 0.75))
		var ring := []
		for j in sides:
			var an := TAU * j / sides
			ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(an) + (fr[i][1] as Vector3) * sin(an)) * r)
		rings.append(ring)
		u2.append(Vector2(float(along[i]), 0.0))
	b.tube(rings, false, u2)
	# the spade: a flat heart-shaped arrowhead (two rounded barbs, then straight to a point), set on along its last
	# direction, its flat side facing out to her right
	var tip: Vector3 = path[cnt - 1]
	var dir: Vector3 = (tip - (path[cnt - 3] as Vector3)).normalized()
	var flat := dir.cross(Vector3(0.0, 0.0, 1.0)).normalized()
	var spn := 16
	var sp := []
	for s in spn + 1:
		sp.append(tip + dir * (-0.006 + spade_len * s / spn))
	b.group()
	var srings := []
	var su2 := []
	for i in sp.size():
		var t := float(i) / spn
		var w := (0.006 + 0.032 * sin(PI * clampf(t / 0.42, 0.0, 1.0) * 0.5) * (1.0 - smoothstep(0.3, 1.0, t))) * SPADE_K
		w = maxf(w * (1.0 - pow(smoothstep(0.55, 1.0, t), 0.8)), 0.0005)
		# (the barbs: rounded lobes either side near its base)
		w += 0.008 * SPADE_K * exp(-pow((t - 0.28) / 0.12, 2.0))
		var th := (0.0062 * (1.0 - 0.75 * t) + 0.0008) * lerpf(1.0, SPADE_K, 0.6)
		var ring := []
		for j in sides:
			var an := TAU * j / sides
			ring.append((sp[i] as Vector3) + flat.cross(dir).normalized() * cos(an) * th + flat * sin(an) * w * (1.0 - 0.25 * pow(absf(sin(an)), 6.0)))
		srings.append(ring)
		su2.append(Vector2((total + spade_len * t) / full, 1.0))
	b.tube(srings, true, su2)
	var m := _commit_tail(b)
	_cache["tail"] = m
	return m


# The Bag's commit, then each vertex's weights from its along value (UV2.x) instead of its position.
static func _commit_tail(b) -> ArrayMesh:
	var mesh: ArrayMesh = b.commit()
	var arr := mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var u2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	for i in u2.size():
		var w := _tail_weights(u2[i].x)
		var k := 0
		var sum := 0.0
		for key in w:
			sum += float(w[key])
		for q in 4:
			bones[i * 4 + q] = 0
			weights[i * 4 + q] = 0.0
		for key in w:
			bones[i * 4 + k] = K.bone_index(key)
			weights[i * 4 + k] = float(w[key]) / sum
			k += 1
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = weights
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# What swings: the tail, on three helper bones in a chain off her hips (each at rest exactly on the hips, so without
# Sway the tail just follows them). Every frame, after the animation and the crouch, Sway turns each about its pivot:
# a lazy swish side to side that runs down the tail (each bone a little behind the one above), a damped spring pushed
# by her motion (it trails as she sets off and streams back and up as she runs, swings on as she stops), never in
# through her legs (its range).
class Sway extends SkeletonModifier3D:
	# [bone, parent, the stand-in bone the mesh is written with, pivot (model space at rest), yaw range, pitch range,
	#  stiffness, damping, swish amplitude (radians), swish phase lag]
	const BONES := [
		["jess.tail0", "hips", "IK-toe.l", Vector3(0.0, 1.31, -0.096), Vector2(-0.45, 0.45), Vector2(-0.15, 0.85), 40.0, 5.0, 0.16, 0.0],
		["jess.tail1", "jess.tail0", "IK-toe.r", Vector3(-0.04, 1.148, -0.27), Vector2(-0.5, 0.5), Vector2(-0.3, 0.6), 30.0, 4.0, 0.2, 0.9],
		["jess.tail2", "jess.tail1", "control-toe-roll.l", Vector3(-0.12, 0.923, -0.306), Vector2(-0.6, 0.6), Vector2(-0.4, 0.5), 24.0, 3.2, 0.26, 1.8],
	]

	var _b := []                   # [bone index, pivot in the parent's rest frame]
	var _th := []                  # spring angles (yaw, pitch)
	var _om := []
	var _last := Vector3.ZERO      # the hips' last place (world) and smoothed velocity
	var _vel := Vector3.ZERO
	var _acc := Vector3.ZERO
	var _t := 0.0
	var _ph := 0.0
	var _known := false
	var _ordered := false

	# Adds the helper bones (once; false if the skin was made already without them: the tail then follows the hips).
	static func ensure_bones(sk: Skeleton3D) -> bool:
		if sk.find_bone(BONES[0][0]) >= 0:
			return true
		if sk.has_meta("tall_skin"):
			return false
		if sk.find_bone("hips") < 0:
			return false
		for e in BONES:
			var i := sk.add_bone(e[0])
			sk.set_bone_parent(i, sk.find_bone(e[1]))
			sk.set_bone_rest(i, Transform3D.IDENTITY)
			sk.reset_bone_pose(i)
		return true

	# A mesh with its stand-in bones swapped for the helper bones (or for the hips).
	static func remapped(mesh: ArrayMesh, sk: Skeleton3D, have: bool) -> ArrayMesh:
		var key := "sway" if have else "plain"
		if mesh.has_meta(key):
			return mesh.get_meta(key)
		var swap := {}
		for e in BONES:
			swap[K.bone_index(e[2])] = sk.find_bone(e[0]) if have else K.bone_index("hips")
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
				_b.append([bi, sk.get_bone_global_rest(pi).affine_inverse() * (e[3] as Vector3)])
				_th.append(Vector2.ZERO)
				_om.append(Vector2.ZERO)
			_ph = float(get_instance_id() % 1000) * 0.37
		var dt := clampf(delta, 0.0, 1.0 / 20.0)
		_t += dt
		var g := sk.global_transform
		var gb := g.basis.orthonormalized()
		var hips := sk.find_bone("hips")
		var hp := sk.get_bone_global_pose(hips)
		var turn := (hp.basis * sk.get_bone_global_rest(hips).basis.inverse()).orthonormalized()
		# her motion in the hips' own frame: velocity (it streams back as she runs) and acceleration (it trails, swings on)
		var at := g * hp.origin
		var vl := Vector3.ZERO
		var al := Vector3.ZERO
		if _known and dt > 0.0:
			var v := (at - _last) / dt
			var nv := _vel.lerp(v, 1.0 - exp(-dt * 6.0))
			_acc = _acc.lerp((nv - _vel) / dt, 1.0 - exp(-dt * 6.0))
			_vel = nv
			vl = turn.inverse() * (gb.inverse() * _vel)
			al = turn.inverse() * (gb.inverse() * _acc)
			if not vl.is_finite() or vl.length() > 40.0:
				vl = Vector3.ZERO
			if not al.is_finite() or al.length() > 80.0:
				al = Vector3.ZERO
		_last = at
		var speed := Vector2(vl.x, vl.z).length() / maxf(g.basis.get_scale().x, 0.01)
		var run := clampf(speed / 7.0, 0.0, 1.0)
		for i in BONES.size():
			var e: Array = BONES[i]
			var bi: int = _b[i][0]
			var piv: Vector3 = _b[i][1]
			# the swish: lazy, a beat down the tail behind the one above; smaller as she runs (it streams instead)
			var sw := float(e[8]) * (1.0 - 0.5 * run) * (sin(_t * 1.7 + _ph - float(e[9])) + 0.3 * sin(_t * 0.73 + _ph * 1.7 - float(e[9])))
			var lift := (0.5 if i == 0 else 0.22) * run
			var push := Vector2(-al.x * 0.012, al.z * 0.01) * (1.0 + i * 0.4)
			var lo := Vector2((e[4] as Vector2).x, (e[5] as Vector2).x)
			var hi := Vector2((e[4] as Vector2).y, (e[5] as Vector2).y)
			var aim := (Vector2(sw, lift) + push).clamp(lo, hi)
			var th: Vector2 = _th[i]
			var om: Vector2 = _om[i]
			om += (float(e[6]) * (aim - th) - float(e[7]) * om) * dt
			th += om * dt
			th = th.clamp(lo, hi)
			_th[i] = th
			_om[i] = om
			var b := Basis(Vector3.UP, th.x) * Basis(Vector3.RIGHT, th.y)
			sk.set_bone_pose_position(bi, piv - b * piv)
			sk.set_bone_pose_rotation(bi, b.get_rotation_quaternion())
		_known = true



# ================================================================ her crown: glossy devil horns, one bent, a little bow

# Two stout candy-red devil horns up through her hair, curving up and in to points; her left one's tip bent over
# sideways (she's had it a while); a little black satin bow at the foot of her right one. Fitted to the head's hull (any
# demon's). In the head bone's space.
static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "SassHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = _horn_mesh()
	mi.material_override = K.material("jess_horn", HORN_SHADER, {"red_col": Color("#d0182a"), "dark_col": Color("#5a0410"),
			"hi_col": Color("#ffb0a8"), "bow_col": Color("#121014")})
	var own := hull()
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull_pts:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := hs / hs0 if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	n.add_child(mi)
	return n


const HORN_LEN := 1.22     # (Dec 11: longer ...)
const HORN_THICK := 1.16   # (... and a little thicker; the look, colour and bend as they were)


static func _horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(["head"])
	var roots := H.horn_roots()
	for s in 2:
		var side := -1.0 if s == 0 else 1.0
		var root: Vector3 = roots[s][0]
		var d: Vector3 = roots[s][1]
		var outv := Vector3(side, 0.0, 0.0)
		var inv := -outv
		var pts: Array
		if side > 0.0:
			# (bent: up and out, then the top third folded over sideways and down)
			pts = [root - d * 0.012, root + d * 0.01, root + d * 0.028 + outv * 0.004, root + d * 0.042 + outv * 0.006,
					root + d * 0.05 + outv * 0.012 + Vector3(0, 0.002, 0), root + d * 0.052 + outv * 0.026 + Vector3(0, -0.004, 0.002),
					root + d * 0.05 + outv * 0.036 + Vector3(0, -0.013, 0.004)]
		else:
			pts = [root - d * 0.012, root + d * 0.01, root + d * 0.03 + outv * 0.005, root + d * 0.048 + outv * 0.004,
					root + d * 0.062 + inv * 0.002, root + d * 0.07 + inv * 0.009]
		# (Ted, Dec 11: "a tiny bit thicker and a bit longer": the same line drawn HORN_LEN longer from its root)
		for i in pts.size():
			pts[i] = root + ((pts[i] as Vector3) - root) * HORN_LEN
		var path := K.spline(pts, 22)
		var cnt := path.size()
		var acc := []
		var tot := 0.0
		for i in cnt:
			if i > 0:
				tot += (path[i] as Vector3).distance_to(path[i - 1])
			acc.append(tot)
		var fr: Array = K.frames(path, Vector3(0, 0, -1))
		var rings := []
		var u2 := []
		for i in cnt:
			var t := float(acc[i]) / tot
			var r := 0.0165 * HORN_THICK * pow(1.0 - t, 0.72) + 0.0006
			var ring := []
			for j in 14:
				var an := TAU * j / 14.0
				ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(an) + (fr[i][1] as Vector3) * sin(an) * 0.92) * r)
			rings.append(ring)
			u2.append(Vector2(t, side))
		b.group()
		b.paint(Color(1, 1, 1), 0.0)
		b.tube(rings, true, u2)
		if side < 0.0:
			_bow(b, root + d * 0.006 + outv * 0.004, d, outv)
	var to_bone := K.space("head")
	for i in b.v.size():
		b.v[i] = to_bone * b.v[i]
	_cache["horns"] = b.commit_rigid()
	return _cache["horns"]


# A little satin bow round the horn's foot: a knot and two loops out to the sides, two short tails hanging.
static func _bow(b, c: Vector3, up: Vector3, outv: Vector3) -> void:
	var fwd := outv.cross(up).normalized()
	var side := up.cross(fwd).normalized()
	var at := c + fwd * 0.016 * HORN_THICK
	b.paint(Color(0, 0, 0), 0.0)
	b.group()
	b.blob(at, 6, 8, func(d: Vector3) -> Vector3: return side * d.x * 0.0045 + up * d.y * 0.004 + fwd * d.z * 0.0035)
	for s: float in [-1.0, 1.0]:
		b.group()
		var lc := at + side * s * 0.0085 + up * 0.0015
		b.blob(lc, 6, 10, func(d: Vector3) -> Vector3:
			var pinch := 1.0 - 0.5 * smoothstep(0.2, 1.0, -d.x * s)
			return side * d.x * 0.0075 + up * d.y * 0.0055 * pinch + fwd * d.z * 0.0025)
		b.group()
		var tp := [at, at + side * s * 0.004 - up * 0.008 + fwd * 0.002, at + side * s * 0.007 - up * 0.014 + fwd * 0.003]
		b.round_tube(tp, fwd, 6, func(t: float) -> float: return lerpf(0.0022, 0.0012, t))


const HORN_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 red_col; uniform vec3 dark_col; uniform vec3 hi_col; uniform vec3 bow_col;
varying vec2 hv;
varying float bowv;
void vertex() { hv = UV2; bowv = COLOR.r < 0.5 ? 1.0 : 0.0; }
void fragment() {
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);
	if (bowv > 0.5) {
		// black satin, a soft sheen along it
		ALBEDO = pow(bow_col + vec3(0.25) * fres, vec3(2.2));
		ROUGHNESS = 0.32;
		SPECULAR = 0.55;
	} else {
		// glossy candy red, deepening toward the point, faint growth rings low down
		float t = hv.x;
		vec3 c = mix(red_col, dark_col, smoothstep(0.45, 1.0, t) * 0.75);
		float rings = 0.5 + 0.5 * sin(t * 70.0);
		rings = mix(rings, 0.5, smoothstep(0.4, 1.0, fwidth(t * 70.0 / 6.2832)));
		c *= 0.92 + 0.1 * rings * (1.0 - smoothstep(0.2, 0.6, t));
		c = mix(c, hi_col * 0.7, fres * 0.3);
		ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
		ROUGHNESS = 0.14;
		SPECULAR = 0.7;
		CLEARCOAT = 0.6;
		CLEARCOAT_ROUGHNESS = 0.1;
	}
	RIM = 0.2;
	RIM_TINT = 0.6;
}
"""


# ================================================================ her wings: small bat wings in black and red

# demon_wings.gd's mesh (tagged for wing_motion), scaled down; hell_receptionist.gd's wing shaders in her own colours:
# a near-black membrane glowing red where the light comes through, red bones, black claws.
const WING_ROOT := Vector3(0.075, 1.705, -0.135)
const WING_SCALE := 0.44


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var R = load("res://scripts/tall/hell_receptionist.gd")
	# (Dec 11, Ted: "more bad-ass ... Maybe they just kinda cinder and smoke a little? And they have meaner claws": the
	# membrane's trailing edge charred and eaten ragged with a live ember line along it (WING_SKIN_SHADER), wisps of smoke
	# curling up off it (WISP_SHADER), a big hooked thumb, an elbow spur, forearm spines and long talons (_wing_mesh))
	var mats := [K.material("jess_wing_skin", WING_SKIN_SHADER, {"skin_col": Color("#2a0c12"), "edge_col": Color("#0c0306"),
			"vein_col": Color("#5a0a16"), "through_col": Color("#ff3a2a"), "ember_col": Color("#ff6a1c")}),
			K.material("jess_wing_bone", R.WING_BONE_SHADER, {"bone_col": Color("#a8182a"), "bone_dark_col": Color("#4a0610"), "claw_col": Color("#0c0a0c")}),
			K.material("jess_wing_wisp", WISP_SHADER, {"smoke_col": Color("#3a3436"), "ember_col": Color("#ff6a1c")})]
	for side: float in [-1.0, 1.0]:
		var wing := Node3D.new()
		wing.name = "L" if side < 0 else "R"
		wing.position = Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z)
		n.add_child(wing)
		var mi := MeshInstance3D.new()
		mi.name = "Wing"
		mi.mesh = _wing_mesh(side)
		mi.scale = Vector3.ONE * WING_SCALE
		mi.set_surface_override_material(0, mats[0])
		mi.set_surface_override_material(1, mats[1])
		mi.set_surface_override_material(2, mats[2])
		wing.add_child(mi)
	return n


# demon_wings.gd's wing (its skin, its bones) with meaner claws added to the bones and a third surface of smoke wisps, tagged
# the same way for wing_motion (the claws and wisps ride the nearest bone line like the rest). Wing space: x out (times
# side), y up, z to the front.
const WISPS := 7          # smoke wisps along each wing's trailing edge
const WISP_ROWS := 8      # rows along a wisp (the shader lays them out)


static func _wing_mesh(side: float) -> ArrayMesh:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var src: ArrayMesh = DemonWings.mesh(side)
	var out := ArrayMesh.new()
	var skin := src.surface_get_arrays(0)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, skin)
	# the bones, and the claws added to them (a claw is vertex colour r > 0.4 in the bone shader)
	var bone := src.surface_get_arrays(1)
	var bv: PackedVector3Array = bone[Mesh.ARRAY_VERTEX]
	var bn: PackedVector3Array = bone[Mesh.ARRAY_NORMAL]
	var bc: PackedColorArray = bone[Mesh.ARRAY_COLOR]
	var m := Vector3(side, 1.0, 1.0)
	var S: Vector3 = DemonWings.S
	var E: Vector3 = DemonWings.E
	var W: Vector3 = DemonWings.W
	var claw := Color(0.8, 0.7, 0.6)
	# a big hooked thumb at the wrist, curling forward and down like a meat hook
	_claw(bv, bn, bc, [W + Vector3(0.0, 0.02, 0.015), W + Vector3(0.015, 0.12, 0.06), W + Vector3(0.07, 0.21, 0.07),
			W + Vector3(0.14, 0.23, 0.04), W + Vector3(0.18, 0.19, 0.01)], 0.04, claw, m)
	# a spur out of the back of the elbow (away from the fold), raking back toward the shoulder
	var out_e := -((S - E).normalized() + (W - E).normalized()).normalized()
	_claw(bv, bn, bc, [E - out_e * 0.01, E + out_e * 0.06, E + out_e * 0.12 + Vector3(-0.04, 0.0, -0.01),
			E + out_e * 0.15 + Vector3(-0.11, -0.01, -0.02)], 0.034, claw, m)
	# spines along the top of the forearm, leaning toward the wrist
	for k in 3:
		var t := 0.3 + 0.2 * k
		var at := E.lerp(W, t) + Vector3(0, 0.025, 0)
		var lean := (W - E).normalized()
		_claw(bv, bn, bc, [at - Vector3(0, 0.02, 0), at + Vector3(0, 0.05, 0) + lean * 0.02, at + Vector3(0, 0.085, 0) + lean * 0.07],
				0.016 - 0.003 * k, claw, m)
	# long talons hooking down off each finger tip
	for f in DemonWings.FINGERS:
		var tip: Vector3 = W + f[1]
		var dir: Vector3 = (f[1] - f[0]).normalized()
		_claw(bv, bn, bc, [tip - dir * 0.015, tip + dir * 0.05, tip + dir * 0.09 + Vector3(0, -0.025, -0.01),
				tip + dir * 0.1 + Vector3(0, -0.07, -0.02)], 0.017, claw, m)
	bone[Mesh.ARRAY_VERTEX] = bv
	bone[Mesh.ARRAY_NORMAL] = bn
	bone[Mesh.ARRAY_COLOR] = bc
	for k in Mesh.ARRAY_MAX:
		if k != Mesh.ARRAY_VERTEX and k != Mesh.ARRAY_NORMAL and k != Mesh.ARRAY_COLOR:
			bone[k] = null   # (whatever else rode on the bones, tangents, is not grown with the claws: dropped)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bone)
	# the smoke: each wisp a ribbon whose every corner sits on one point of the membrane's trailing edge (UV.x 1); the
	# shader stands it up from there (UV: across -1..1, along 0..1; UV2: its seed, its phase)
	var sv: PackedVector3Array = skin[Mesh.ARRAY_VERTEX]
	var su: PackedVector2Array = skin[Mesh.ARRAY_TEX_UV]
	var edge := []
	for i in sv.size():
		if su[i].x > 0.985 and (sv[i] * m).distance_to(S) > 0.25:
			edge.append(sv[i])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311 + int(side)
	var picks := []
	for tries in 400:
		if picks.size() >= WISPS or edge.is_empty():
			break
		var p: Vector3 = edge[rng.randi() % edge.size()]
		var ok := true
		for q: Vector3 in picks:
			if q.distance_to(p) < 0.17:
				ok = false
		if ok:
			picks.append(p)
	var wv := PackedVector3Array()
	var wn := PackedVector3Array()
	var wu := PackedVector2Array()
	var wu2 := PackedVector2Array()
	var wi := PackedInt32Array()
	for k in picks.size():
		var base := wv.size()
		var sd := rng.randf()
		var ph := rng.randf()
		for r in WISP_ROWS:
			for s: float in [-1.0, 1.0]:
				wv.append(picks[k])
				wn.append(Vector3.UP)
				wu.append(Vector2(s, float(r) / (WISP_ROWS - 1)))
				wu2.append(Vector2(sd, ph))
		for r in WISP_ROWS - 1:
			var a := base + r * 2
			wi.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	var wa := []
	wa.resize(Mesh.ARRAY_MAX)
	wa[Mesh.ARRAY_VERTEX] = wv
	wa[Mesh.ARRAY_NORMAL] = wn
	wa[Mesh.ARRAY_TEX_UV] = wu
	wa[Mesh.ARRAY_TEX_UV2] = wu2
	wa[Mesh.ARRAY_INDEX] = wi
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, wa)
	WingMotion.tag(out, src.get_meta(WingMotion.META))
	_cache[key] = out
	return out


# A claw: a tapering, curving horn of rings along `pts` (wing space, right wing; `m` mirrors it), its root `r0` thick,
# closed to a point, appended as plain triangles with smooth normals.
static func _claw(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, pts: Array, r0: float, col: Color, m: Vector3) -> void:
	var path := K.spline(pts, 5)
	var cnt := path.size()
	var sides := 8
	var rings := []
	var norms := []
	var fr: Array = K.frames(path, Vector3(0, 0, 1))
	for i in cnt:
		var t := float(i) / (cnt - 1)
		var r := r0 * pow(1.0 - t, 0.85)
		var ring := []
		var nr := []
		for j in sides + 1:
			var an := TAU * j / sides
			var d: Vector3 = (fr[i][0] as Vector3) * cos(an) + (fr[i][1] as Vector3) * sin(an)
			ring.append(((path[i] as Vector3) + d * r) * m)
			nr.append((d * m).normalized())
		rings.append(ring)
		norms.append(nr)
	for i in cnt - 1:
		for j in sides:
			var q := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var pa: Vector3 = rings[q[tri[0]][0]][q[tri[0]][1]]
				var pb: Vector3 = rings[q[tri[1]][0]][q[tri[1]][1]]
				var pc: Vector3 = rings[q[tri[2]][0]][q[tri[2]][1]]
				var nn: Vector3 = norms[q[tri[0]][0]][q[tri[0]][1]]
				var order := [tri[0], tri[1], tri[2]]
				# (Godot's front faces wind clockwise: the cross product of a front face points in)
				if (pb - pa).cross(pc - pa).dot(nn) > 0.0:
					order = [tri[0], tri[2], tri[1]]
				for o in order:
					v.append(rings[q[o][0]][q[o][1]])
					n.append(norms[q[o][0]][q[o][1]])
					c.append(col)


# The membrane: hell_receptionist.gd's WING_SKIN_SHADER, plus the smoulder. Toward the trailing edge (pv.x -> 1) the skin
# chars black, the very edge is eaten away in a ragged burnt line (discard), and along that line a live ember glows and
# crawls; a few cinders glow in the char. All from the membrane's own coordinates and TIME (looks only).
const WING_SKIN_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley;
uniform vec3 skin_col; uniform vec3 edge_col; uniform vec3 vein_col; uniform vec3 through_col; uniform vec3 ember_col;
varying vec2 pv;     // x: along the fingers (0 at the wrist, 1 at the edge), y: panel + across (0..1)
varying float thin;  // 1 in the middle of a panel, 0 at the bones
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h3(vec3(i, 1.0)), h3(vec3(i + vec2(1, 0), 1.0)), f.x), mix(h3(vec3(i + vec2(0, 1), 1.0)), h3(vec3(i + vec2(1, 1), 1.0)), f.x), f.y);
}
void vertex() {
	pv = UV;
	thin = COLOR.r;
}
void fragment() {
	float across = fract(pv.y);
	float panel = floor(pv.y);
	float n = floor(2.0 + pv.x * 4.0);
	float w = across * n + (n2(vec2(pv.x * 6.0, panel * 3.1 + across * 2.0)) - 0.5) * 0.9;
	float vein = 1.0 - smoothstep(0.0, 0.07 + 0.05 * (1.0 - pv.x), abs(fract(w) - 0.5) * 2.0);
	vein *= smoothstep(0.02, 0.15, pv.x) * smoothstep(0.0, 0.12, thin);
	float wr = sin(pv.x * 90.0 + n2(vec2(across * 9.0, panel)) * 6.0) * 0.5 + 0.5;
	float mott = n2(vec2(pv.x * 18.0, across * 14.0 + panel * 7.0));
	vec3 c = skin_col * (0.8 + 0.3 * mott) * (0.92 + 0.08 * wr);
	c = mix(c, edge_col, (1.0 - smoothstep(0.0, 0.35, thin)) * 0.7);
	c = mix(c, edge_col, smoothstep(0.88, 1.0, pv.x) * 0.65);
	c = mix(c, vein_col, vein * 0.6);
	// the burn: how far in from the edge, wandering along it (two scales of noise across the panel)
	float u = across * 7.0 + panel * 5.3;
	float wob = (n2(vec2(u, 0.5)) - 0.5) * 0.09 + (n2(vec2(u * 4.3, 3.5)) - 0.5) * 0.035;
	float bx = pv.x + wob;
	if (bx > 0.985 && thin > 0.02) { discard; }
	float charred = smoothstep(0.8, 0.95, bx);
	c = mix(c, vec3(0.018, 0.012, 0.012), charred * 0.85);
	// the ember along the burnt line, crawling and breathing; cinders glowing in the char behind it
	float flick = 0.55 + 0.45 * n2(vec2(u * 3.0 - TIME * 0.9, TIME * 1.7));
	float line = smoothstep(0.935, 0.975, bx) * (1.0 - smoothstep(0.975, 0.985, bx));
	vec3 cell = floor(vec3(across * 70.0 + panel * 13.0, pv.x * 55.0, panel));
	float cind = step(0.9, h3(cell)) * smoothstep(0.82, 0.92, bx) * (1.0 - line);
	cind *= 0.5 + 0.5 * sin(TIME * (1.5 + 2.0 * h3(cell + 7.0)) + h3(cell + 3.0) * 6.2832);
	float hot = line * flick * 2.2 + cind * 1.3;
	hot *= smoothstep(0.02, 0.1, thin);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.5 + 0.25 * wr, 0.9, charred);
	SPECULAR = 0.4 * (1.0 - charred);
	EMISSION = pow(ember_col, vec3(2.2)) * hot;
	BACKLIGHT = pow(through_col, vec3(2.2)) * thin * (1.0 - vein * 0.8) * 0.8 * (1.0 - charred);
}
"""


# The smoke off the smouldering edge: each wisp's corners all sit on one point of the edge (the skinned position, so it
# goes wherever the wing goes); here they are stood up into a thin ribbon rising in WORLD up, turned to the camera,
# curling as it climbs and widening, born again every few seconds on its own phase. Faint, dark grey, a hot ember tint
# at its foot. Premultiplied alpha (fog_disabled), no shadows.
const WISP_SHADER := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 smoke_col; uniform vec3 ember_col;
varying float va;
varying float vx;
varying float vlife;
varying float vseed;
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h3(vec3(i, 2.0)), h3(vec3(i + vec2(1, 0), 2.0)), f.x), mix(h3(vec3(i + vec2(0, 1), 2.0)), h3(vec3(i + vec2(1, 1), 2.0)), f.x), f.y);
}
void vertex() {
	float sd = UV2.x;
	float life = fract(TIME / (2.6 + 1.4 * sd) + UV2.y);
	float a = UV.y;
	float sc = length(MODEL_MATRIX[0].xyz);           // metres a wing unit
	float len = (0.2 + 0.12 * sd) * sc * (0.45 + 0.8 * life);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 side = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 fwd = normalize(cross(side, vec3(0.0, 1.0, 0.0)));
	float t = TIME * (1.1 + 0.6 * sd);
	float curl = (sin(a * 5.0 - t + sd * 6.2832) * 0.45 + sin(a * 9.0 - t * 1.7 + sd * 3.0) * 0.2) * a * len;
	float wide = (0.02 + 0.08 * a) * sc * (0.7 + 0.6 * life);
	wp += vec3(0.0, 1.0, 0.0) * a * len + side * (curl + UV.x * wide) + fwd * cos(a * 4.0 - t) * 0.25 * a * len;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	va = a;
	vx = UV.x;
	vlife = life;
	vseed = sd;
}
void fragment() {
	float edge = 1.0 - smoothstep(0.25, 1.0, abs(vx));
	float puff = n2(vec2(vx * 1.6 + vseed * 9.0, va * 3.5 - TIME * 0.7 + vseed * 5.0));
	float a = edge * smoothstep(0.0, 0.12, va) * (1.0 - smoothstep(0.45, 1.0, va)) * sin(3.1416 * vlife);
	a *= 0.3 + 0.7 * puff;
	a = clamp(a * 0.6, 0.0, 1.0);
	vec3 col = mix(ember_col * 1.2, smoke_col, smoothstep(0.0, 0.22, va));
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2)) * a;
	ALPHA = a;
}
"""


# ================================================================ the body's material and shader

static func material(skin_hex: String, two_sided: bool, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "",
			", shadows_disabled" if no_shadows else ""]
	if not _cache.has("code"):
		var ox := []
		for y in [1.4, 1.5, 1.6, 1.7, 1.8, 1.89]:
			ox.append("%.4f" % open_x(y))
		_cache["code"] = F.bone_code() + SHADER.replace("$OX", ", ".join(ox)).replace("$NL_Y0", "%.4f" % NECK_V[0]) \
				.replace("$NL_W", "%.4f" % NECK_V[1]).replace("$NL_P", "%.4f" % NECK_V[2]).replace("$NECK_Y", "%.4f" % F.NECK_Y) \
				.replace("$JK_HEM", "%.4f" % JK_HEM).replace("$TEE_HEM", "%.4f" % TEE_HEM).replace("$JEAN_TOP", "%.4f" % JEAN_TOP) \
				.replace("$CUFF_X", "%.4f" % CUFF_X).replace("$BOOT_TOP", "%.4f" % BOOT_TOP)
	return K.material("jess" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + _cache["code"], params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 leather_col; uniform vec3 leather_dark_col; uniform vec3 leather_hi_col;
uniform vec3 tee_col; uniform vec3 ink_col;
uniform vec3 denim_col; uniform vec3 denim_dark_col; uniform vec3 denim_light_col; uniform vec3 thread_col; uniform vec3 fray_col;
uniform vec3 net_col; uniform vec3 belt_col; uniform vec3 metal_col;
uniform vec3 boot_col; uniform vec3 sole_col; uniform vec3 lace_col;
uniform vec3 tail_col; uniform vec3 tail_dark_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

const float OX[6] = float[6]($OX);
const float NL_Y0 = $NL_Y0;
const float NL_W = $NL_W;
const float NL_P = $NL_P;
const float NECK_Y = $NECK_Y;
const float JK_HEM = $JK_HEM;
const float TEE_HEM = $TEE_HEM;
const float JEAN_TOP = $JEAN_TOP;
const float CUFF_X = $CUFF_X;
const float BOOT_TOP = $BOOT_TOP;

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
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }

// the jacket's opening (jess.gd open_x: a smooth curve through the same rows)
float open_x(float y) {
	float t = clamp((y - 1.4) / 0.1, 0.0, 4.9);
	int i = int(floor(t));
	float f = t - float(i);
	f = f * f * (3.0 - 2.0 * f);
	return mix(OX[i], OX[min(i + 1, 5)], f);
}
float neck_line(float x) { return NL_Y0 + (NECK_Y - NL_Y0) * pow(min(abs(x) / NL_W, 1.0), NL_P); }

// Our own wonky capitals in a cell 0.6 wide, 1 high (p from its lower left): the distance to the strokes.
// 0 I, 1 S, 2 M, 3 E, 4 L, 5 P, 6 U, 7 R, 8 O, 9 H, 10 C, 11 B, 12 F, 13 K, 14 !
// (an O and a C: a wobbly oval drawn as a run of strokes, from angle a0 to a1)
float oval_d(vec2 p, float a0, float a1) {
	float d = 1e9;
	vec2 prev = vec2(0.3 + 0.3 * cos(a0), 0.5 + 0.5 * sin(a0));
	for (int k = 1; k <= 14; k++) {
		float a = mix(a0, a1, float(k) / 14.0);
		vec2 q = vec2(0.3 + (0.3 + 0.015 * sin(a * 3.0)) * cos(a), 0.5 + 0.5 * sin(a));
		d = min(d, seg_d(p, prev, q));
		prev = q;
	}
	return d;
}

float glyph(vec2 p, int ch) {
	float d = 1e9;
	if (ch == 0) {
		d = min(d, seg_d(p, vec2(0.3, 0.0), vec2(0.28, 1.0)));
		d = min(d, seg_d(p, vec2(0.08, 0.0), vec2(0.5, 0.02)));
		d = min(d, seg_d(p, vec2(0.06, 1.0), vec2(0.5, 0.98)));
	} else if (ch == 1) {
		d = min(d, seg_d(p, vec2(0.56, 0.88), vec2(0.4, 1.0)));
		d = min(d, seg_d(p, vec2(0.4, 1.0), vec2(0.14, 0.98)));
		d = min(d, seg_d(p, vec2(0.14, 0.98), vec2(0.02, 0.8)));
		d = min(d, seg_d(p, vec2(0.02, 0.8), vec2(0.1, 0.6)));
		d = min(d, seg_d(p, vec2(0.1, 0.6), vec2(0.5, 0.42)));
		d = min(d, seg_d(p, vec2(0.5, 0.42), vec2(0.6, 0.2)));
		d = min(d, seg_d(p, vec2(0.6, 0.2), vec2(0.46, 0.0)));
		d = min(d, seg_d(p, vec2(0.46, 0.0), vec2(0.14, 0.02)));
		d = min(d, seg_d(p, vec2(0.14, 0.02), vec2(0.0, 0.14)));
	} else if (ch == 2) {
		d = min(d, seg_d(p, vec2(0.0, 0.0), vec2(0.04, 1.0)));
		d = min(d, seg_d(p, vec2(0.04, 1.0), vec2(0.3, 0.4)));
		d = min(d, seg_d(p, vec2(0.3, 0.4), vec2(0.58, 1.0)));
		d = min(d, seg_d(p, vec2(0.58, 1.0), vec2(0.62, 0.0)));
	} else if (ch == 3) {
		d = min(d, seg_d(p, vec2(0.58, 0.02), vec2(0.02, 0.0)));
		d = min(d, seg_d(p, vec2(0.02, 0.0), vec2(0.0, 1.0)));
		d = min(d, seg_d(p, vec2(0.0, 1.0), vec2(0.56, 1.02)));
		d = min(d, seg_d(p, vec2(0.01, 0.52), vec2(0.42, 0.5)));
	} else if (ch == 4) {
		d = min(d, seg_d(p, vec2(0.02, 1.0), vec2(0.0, 0.0)));
		d = min(d, seg_d(p, vec2(0.0, 0.0), vec2(0.56, 0.04)));
	} else if (ch == 5 || ch == 7) {
		d = min(d, seg_d(p, vec2(0.0, 0.0), vec2(0.02, 1.0)));
		d = min(d, seg_d(p, vec2(0.02, 1.0), vec2(0.42, 1.0)));
		d = min(d, seg_d(p, vec2(0.42, 1.0), vec2(0.58, 0.86)));
		d = min(d, seg_d(p, vec2(0.58, 0.86), vec2(0.56, 0.62)));
		d = min(d, seg_d(p, vec2(0.56, 0.62), vec2(0.4, 0.5)));
		d = min(d, seg_d(p, vec2(0.4, 0.5), vec2(0.01, 0.5)));
		if (ch == 7) { d = min(d, seg_d(p, vec2(0.3, 0.5), vec2(0.62, 0.0))); }
	} else if (ch == 8) {
		d = oval_d(p, 0.0, 6.2832);
	} else if (ch == 9) {
		d = min(d, seg_d(p, vec2(0.02, 0.0), vec2(0.0, 1.0)));
		d = min(d, seg_d(p, vec2(0.58, 0.0), vec2(0.6, 1.0)));
		d = min(d, seg_d(p, vec2(0.01, 0.48), vec2(0.59, 0.53)));
	} else if (ch == 10) {
		d = oval_d(p, 0.75, 5.6);
	} else if (ch == 11) {
		d = min(d, seg_d(p, vec2(0.0, 0.0), vec2(0.02, 1.0)));
		d = min(d, seg_d(p, vec2(0.02, 1.0), vec2(0.4, 1.0)));
		d = min(d, seg_d(p, vec2(0.4, 1.0), vec2(0.54, 0.88)));
		d = min(d, seg_d(p, vec2(0.54, 0.88), vec2(0.52, 0.64)));
		d = min(d, seg_d(p, vec2(0.52, 0.64), vec2(0.38, 0.53)));
		d = min(d, seg_d(p, vec2(0.38, 0.53), vec2(0.01, 0.52)));
		d = min(d, seg_d(p, vec2(0.38, 0.53), vec2(0.58, 0.4)));
		d = min(d, seg_d(p, vec2(0.58, 0.4), vec2(0.6, 0.14)));
		d = min(d, seg_d(p, vec2(0.6, 0.14), vec2(0.44, 0.0)));
		d = min(d, seg_d(p, vec2(0.44, 0.0), vec2(0.0, 0.0)));
	} else if (ch == 12) {
		d = min(d, seg_d(p, vec2(0.02, 0.0), vec2(0.0, 1.0)));
		d = min(d, seg_d(p, vec2(0.0, 1.0), vec2(0.58, 1.02)));
		d = min(d, seg_d(p, vec2(0.01, 0.52), vec2(0.44, 0.54)));
	} else if (ch == 13) {
		d = min(d, seg_d(p, vec2(0.02, 0.0), vec2(0.0, 1.0)));
		d = min(d, seg_d(p, vec2(0.58, 1.0), vec2(0.02, 0.4)));
		d = min(d, seg_d(p, vec2(0.22, 0.6), vec2(0.62, 0.0)));
	} else if (ch == 14) {
		d = min(d, seg_d(p, vec2(0.3, 1.0), vec2(0.27, 0.32)));
		d = min(d, length(p - vec2(0.26, 0.05)) - 0.04);
	} else {
		d = min(d, seg_d(p, vec2(0.0, 1.0), vec2(0.0, 0.26)));
		d = min(d, seg_d(p, vec2(0.0, 0.26), vec2(0.12, 0.04)));
		d = min(d, seg_d(p, vec2(0.12, 0.04), vec2(0.3, 0.0)));
		d = min(d, seg_d(p, vec2(0.3, 0.0), vec2(0.48, 0.04)));
		d = min(d, seg_d(p, vec2(0.48, 0.04), vec2(0.6, 0.26)));
		d = min(d, seg_d(p, vec2(0.6, 0.26), vec2(0.62, 1.0)));
	}
	return d;
}

// The print: "I SMELL" over "PURPLE", each letter a little off its line and tilted, the ink cracked and worn.
// (Dec 13: "Oh scribbleforks!" was asked for, then called off: "Please do NOT change the vintage vixen's shirt".
// The extra letters 8-14 stay in glyph() unused.)
float print_ink(vec2 q) {
	float h = 0.0175;
	float pitch = 0.0172;
	float ink = 0.0;
	int l1[7] = int[7](0, -1, 1, 2, 3, 4, 4);
	int l2[6] = int[6](5, 6, 7, 5, 4, 3);
	for (int row = 0; row < 2; row++) {
		int n = row == 0 ? 7 : 6;
		float y0 = row == 0 ? 1.766 : 1.738;
		for (int i = 0; i < 7; i++) {
			if (i >= n) { break; }
			int ch = row == 0 ? l1[i] : l2[i];
			if (ch < 0) { continue; }
			float seed = float(row * 7 + i);
			float x0 = (float(i) - float(n) * 0.5) * pitch + 0.0025;
			float tilt = (h3(vec3(seed, 3.0, 1.0)) - 0.5) * 0.22;
			float bob = (h3(vec3(seed, 5.0, 2.0)) - 0.5) * 0.0028;
			vec2 p = (q - vec2(x0, y0 + bob)) / h;
			p = mat2(vec2(cos(tilt), sin(tilt)), vec2(-sin(tilt), cos(tilt))) * p;
			ink = max(ink, inside(glyph(p, ch) - 0.085));
		}
	}
	float worn = smoothstep(0.25, 0.5, n3(vec3(q * 900.0, 4.0))) * (0.75 + 0.25 * n3(vec3(q * 3000.0, 9.0)));
	return ink * mix(0.55, 1.0, worn);
}

// Leather: a pebbled grain, soft creases, glossy with a hot rim of light.
vec3 leather(vec3 p, float fres, inout float rough, inout float spec) {
	float g = n3(p * 1400.0) * 0.6 + n3(p * 3200.0) * 0.4;
	float crease = n3(vec3(p.x * 60.0, p.y * 240.0, p.z * 60.0));
	vec3 c = mix(leather_dark_col, leather_col, 0.86 + 0.14 * g) * (0.94 + 0.1 * crease);
	c = mix(c, leather_hi_col, pow(max(fres, 0.0), 2.5) * 0.4);
	rough = 0.3 + 0.18 * g;
	spec = 0.6;
	return c;
}

// Skin (her head's: jess_head.gd draws it the same)
vec3 skin(vec3 p, inout vec3 back, inout float rough, inout float spec) {
	back = mix(skin_col * vec3(0.55, 0.25, 0.2) * 0.4, vec3(0.42, 0.3, 0.3), smoothstep(1.7, 1.9, p.y) * (1.0 - smoothstep(0.14, 0.22, abs(p.x))));
	rough = 0.48;
	spec = 0.4;
	return skin_col * (0.98 + 0.03 * n3(p * 140.0)) * bone_ao(p);
}

// Denim: a twill (diagonal ribs), faded down the front of each thigh and across the knees, darker in the creases;
// torn across both knees and up her left thigh: black fishnet over her skin in the tears, frayed white threads.
vec3 denim(vec3 p, float side, float ang, float fres, inout vec3 back, inout float rough, inout float spec) {
	float tw = fract((p.y * 1.0 + ang * 0.02) / 0.0016 + n3(p * 700.0) * 0.3);
	float rib = smoothstep(0.2, 0.5, tw) * (1.0 - smoothstep(0.6, 0.9, tw));
	rib = mix(rib, 0.5, smoothstep(0.3, 1.0, fwidth(p.y / 0.0016)));
	float fade = smoothstep(0.55, 0.95, cos(ang)) * (0.5 + 0.5 * smoothstep(0.5, 1.0, p.y)) + 0.6 * exp(-pow(abs((p.y - 0.62) / 0.06), 2.0)) * smoothstep(0.2, 0.9, cos(ang));
	vec3 c = mix(denim_dark_col, denim_col, 0.6 + 0.4 * rib);
	c = mix(c, denim_light_col, clamp(fade, 0.0, 1.0) * 0.5 * (0.8 + 0.4 * n3(p * 90.0)));
	// whiskers at the hip crease and behind the knee
	float wh = smoothstep(0.6, 0.95, n3(vec3(p.x * 30.0, p.y * 400.0, side)));
	c *= 1.0 - 0.18 * wh * (exp(-pow(abs((p.y - 0.98) / 0.05), 2.0)) + exp(-pow(abs((p.y - 0.6) / 0.04), 2.0)) * smoothstep(0.0, -0.8, cos(ang)));
	// the outer seam: gold topstitching down her outside
	float seam = band(ang - 1.5708, 0.035);
	c = mix(c, thread_col, seam * 0.75 * smoothstep(0.3, 0.6, fract(p.y / 0.006)));
	rough = 0.88;
	spec = 0.18;
	// the tears: long horizontal slits, frayed
	float tear = 0.0;
	float threads = 0.0;
	vec2 t1 = vec2(ang, p.y - 0.62);
	float r1 = length(t1 / vec2(0.72, 0.026)) + 0.25 * (n3(vec3(ang * 12.0, p.y * 200.0, side)) - 0.5);
	float r2 = side > 0.0 ? length(vec2(ang + 0.15, p.y - 0.9) / vec2(0.55, 0.018)) + 0.25 * (n3(vec3(ang * 14.0, p.y * 260.0, 3.0)) - 0.5) : 9.0;
	float r3 = side > 0.0 ? length(vec2(ang - 0.25, p.y - 0.8) / vec2(0.4, 0.012)) + 0.3 * (n3(vec3(ang * 14.0, p.y * 260.0, 8.0)) - 0.5) : 9.0;
	float r = min(r1, min(r2, r3));
	tear = inside(r - 1.0);
	if (tear > 0.0) {
		// fishnet over skin: a diamond mesh of fine black cords
		vec3 sk = skin(p, back, rough, spec);
		vec2 m = vec2(ang * 0.05 + p.y, ang * 0.05 - p.y) / 0.0075;
		float cord = max(band(fract(m.x) - 0.5, 0.08), band(fract(m.y) - 0.5, 0.08));
		cord = mix(cord, 0.35, smoothstep(0.3, 0.8, fwidth(m.x)));
		vec3 under = mix(sk * 0.9, net_col, cord * 0.9);
		// the frayed white weft threads left across it
		float th = band(fract(p.y / 0.0045 + n3(vec3(ang * 4.0, p.y * 30.0, 1.0)) * 0.5) - 0.5, 0.11) * step(0.45, n3(vec3(ang * 30.0, p.y * 220.0, 5.0)));
		under = mix(under, fray_col * 0.92, th);
		c = mix(c, under, tear);
		if (th < 0.5 && cord < 0.5) { rough = 0.48; spec = 0.4; }
	}
	// the torn edges: a pale fuzz round each slit
	c = mix(c, fray_col * 0.85, (1.0 - tear) * (1.0 - smoothstep(1.0, 1.18, r)) * 0.8);
	return c;
}

void fragment() {
	vec3 c = vcol.rgb;
	float rough = 0.7;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.15;
	vec3 n = normalize(NORMAL);
	float ndv = clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	float ax = abs(rp.x);
	if (part < 0.5) {
		c = skin(rp, back, rough, spec);
		rim = 0.2;
	} else if (part < 1.5) {
		// the torso: skin above the tee's scoop; the jacket (back, sides, the fronts outside the opening, down to its
		// hem); the tee below that and in the opening; her middle bare between the tee's hem and the jeans; the jeans'
		// top under the belt
		float bare_y = rp.z > 0.0 ? neck_line(rp.x) : 1.897;
		bool in_open = rp.z > 0.0 && ax < open_x(rp.y);
		if (rp.y > bare_y) {
			c = skin(rp, back, rough, spec);
			rim = 0.2;
		} else if (rp.y > JK_HEM && !in_open) {
			c = leather(rp, fres, rough, spec);
			// seams: across the back's yoke, down each side panel, round the armholes' fronts; a shade under the collar
			float yoke = band(rp.y - 1.79 - 0.02 * abs(rp.x) * 4.0, 0.0012) * step(rp.z, 0.0);
			float side_s = band(abs(atan(rp.x, rp.z)) - 2.1, 0.012);
			float front_s = band(ax - open_x(rp.y) - 0.055, 0.0011) * step(0.0, rp.z) * step(rp.y, 1.62);
			c = mix(c, leather_dark_col * 0.7, clamp(yoke + side_s + front_s, 0.0, 1.0) * 0.6);
			c *= 1.0 - 0.15 * smoothstep(1.85, 1.89, rp.y);
			back = leather_col * 0.15;
			rim = 0.3;
		} else if (rp.y > TEE_HEM) {
			// the tee: soft black jersey, its print on her chest
			c = tee_col * (0.95 + 0.1 * n3(rp * 1100.0));
			c = mix(c, tee_col * 2.2 + vec3(0.03), fres * 0.25);
			// (the shade the jacket's fronts cast on it)
			c *= 1.0 - 0.3 * smoothstep(open_x(rp.y) - 0.014, open_x(rp.y), ax) * step(JK_HEM, rp.y);
			c *= 1.0 - 0.2 * smoothstep(JK_HEM - 0.012, JK_HEM, rp.y);
			if (rp.z > 0.0) {
				float ink = print_ink(rp.xy);
				c = mix(c, ink_col * (0.92 + 0.08 * n3(rp * 2000.0)), ink);
			}
			rough = 0.9;
			spec = 0.15;
			back = tee_col * 0.3;
		} else if (rp.y > JEAN_TOP) {
			c = skin(rp, back, rough, spec);
			// (a navel, a little left of nowhere)
			c *= 1.0 - 0.35 * inside(length((rp.xy - vec2(0.0, 1.312)) / vec2(0.0028, 0.004)) - 1.0) * step(0.0, rp.z);
			rim = 0.2;
		} else {
			float sd0 = sign(rp.x);
			float cx0 = sd0 * (0.1453 - 0.016 * smoothstep(0.72, 1.08, rp.y));
			c = denim(rp, sd0, atan((rp.x - cx0) * sd0, rp.z), fres, back, rough, spec);
			// the cloth drawn into the seat's cleft, and its centre seam (Ted, Dec 13; Dec 14 finer: "the (too) thick seam")
			float bk = smoothstep(-0.01, -0.035, rp.z) * step(rp.y, 1.3);
			float drawn = (1.0 - smoothstep(0.0, 0.008, abs(rp.x))) * smoothstep(1.19, 1.06, rp.y);
			c *= 1.0 - 0.12 * drawn * bk;
			c = mix(c, c * 0.7, band(rp.x, 0.0005) * bk);
			// belt loops, a button fly up her middle with a copper rivet at its top
			float fly = band(rp.x + 0.012, 0.0008) * step(0.0, rp.z) * step(1.05, rp.y);
			c = mix(c, thread_col, fly * 0.7);
		}
	} else if (part < 2.5) {
		// a sleeve: leather to the cuff, her skin past it; the elbow's creases
		if (ax > CUFF_X + 0.03) {
			c = skin(rp, back, rough, spec);
		} else {
			c = leather(rp, fres, rough, spec);
			float elbow = exp(-pow(abs((ax - 0.63) / 0.03), 2.0));
			c *= 1.0 - 0.25 * elbow * smoothstep(0.3, 0.7, n3(vec3(ax * 260.0, rp.y * 40.0, rp.z * 40.0)));
			// a seam down the back of the arm
			c = mix(c, leather_dark_col * 0.7, band(rp.z + 0.032, 0.0011) * step(0.3, ax) * 0.6);
			back = leather_col * 0.15;
			rim = 0.3;
		}
	} else if (part < 3.5) {
		float a = vcol.a;
		c = leather(rp, fres, rough, spec);
		rim = 0.3;
		back = leather_col * 0.15;
		// (the leather's cut edge: a dark line round each piece, stitching just inside it)
		float edge = a > 0.55 ? 1.0 - smoothstep(0.7, 0.95, abs(UV.x)) : 1.0;
		c *= mix(0.65, 1.0, edge);
		if (a > 0.9) {
			c = mix(c, leather_dark_col, band(abs(UV.x) - 0.78, 0.04) * step(0.3, fract(UV.y / 0.005)) * 0.6);
		} else if (a > 0.7) {
			// the zip: silver teeth down the edge, a pull at the top
			float teeth = band(UV.x + 0.55, 0.18) * step(0.5, fract(UV.y / 0.0032));
			c = mix(c, metal_col * 0.9, teeth);
			if (teeth > 0.5) { metal = 0.8; rough = 0.3; }
		} else if (a > 0.45 && a < 0.55) {
			c *= 1.0 - 0.15 * smoothstep(1.9, 1.87, UV.y);
		} else if (a > 0.15 && a < 0.25) {
			// the tee's rolled hem
			c = tee_col * (0.9 + 0.1 * n3(rp * 1100.0));
			rough = 0.9;
			spec = 0.15;
			back = tee_col * 0.3;
		}
	} else if (part < 4.5) {
		c = metal_col * (0.7 + 0.5 * fres);
		metal = 0.85;
		rough = 0.22;
		spec = 0.7;
	} else if (part < 5.5) {
		// the belt: black leather, a stitched line along each edge
		c = belt_col * (0.9 + 0.15 * n3(rp * 1500.0));
		c = mix(c, belt_col * 3.0, fres * 0.3);
		c = mix(c, vec3(0.35), (band(rp.y - 1.265 - 0.0105, 0.0005) + band(rp.y - 1.265 + 0.0105, 0.0005)) * step(0.5, fract(atan(rp.x, rp.z) * 90.0)) * 0.6);
		rough = 0.4;
		spec = 0.5;
	} else if (part < 6.5) {
		float sd = sign(rp.x);
		float cz = rp.y > 0.614 ? mix(0.0197, 0.0, clamp((rp.y - 0.614) / 0.567, 0.0, 1.0)) : mix(-0.0637, 0.0197, clamp((rp.y - 0.15) / 0.464, 0.0, 1.0));
		float cx = sd * (0.1453 - 0.016 * smoothstep(0.72, 1.08, rp.y));
		c = denim(rp, sd, atan((rp.x - cx) * sd, rp.z - cz), fres, back, rough, spec);
	} else if (part < 7.5) {
		if (vcol.a < 0.75) {
			// the lug sole: deep rubber, cleated round its edge
			c = sole_col * (0.85 + 0.2 * n3(rp * 600.0));
			c *= 1.0 - 0.3 * step(0.5, fract(rp.z / 0.014)) * step(rp.y, 0.02);
			rough = 0.85;
			spec = 0.2;
		} else {
			// black leather boots: polished toe caps, the laces crossing up the front, a padded collar
			c = boot_col * (0.9 + 0.15 * n3(rp * 1300.0));
			c = mix(c, vec3(0.55, 0.5, 0.56), pow(fres, 2.0) * 0.25);
			float front = atan(rp.x - sign(rp.x) * 0.145, rp.z + 0.06);
			if (rp.y > 0.12 && rp.y < BOOT_TOP - 0.01 && abs(front) < 0.5) {
				float k = fract(rp.y / 0.022);
				float lace = band(abs(front) - abs(k - 0.5) * 0.7, 0.06);
				c = mix(c, lace_col * 1.6, lace);
				c = mix(c, metal_col * 0.6, inside(length(vec2((abs(front) - 0.36) * 0.04, (k - 0.5) * 0.022)) - 0.0022));
			}
			rough = 0.3;
			spec = 0.55;
		}
	} else {
		// the tail: glossy red, deepening toward the spade
		float t = UV2.x;
		c = mix(tail_col, tail_dark_col, smoothstep(0.5, 1.0, t) * 0.6) * (0.95 + 0.08 * n3(rp * 600.0));
		c = mix(c, vec3(1.0, 0.7, 0.68), pow(fres, 2.5) * 0.3);
		rough = 0.2;
		spec = 0.65;
		rim = 0.25;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
