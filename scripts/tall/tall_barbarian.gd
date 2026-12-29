# The tall Barbarian angel (round 4, Dec 6-7 night: Ted asked for the original skins rebuilt on the tall body, both
# teams, "whimsy is just as important as beauty"). The KayKit Barbarian (assets/kaykit_characters/adventurers/
# Barbarian, its extras in scripts/skin_details/barbarian.gd) reimagined on the tall men's figure (tall_figure_m.gd, MF)
# as a holy barbarian: big-hearted rather than scary, a boisterous warrior of the sky clans. What makes him the
# Barbarian, kept: the bear hood, the big silver beard, the sky-blue tunic with its white zigzag trim, the red-brown
# leather, the fur, the heavy belt with its glowing sun, the sky-blue sash, the gold arm rings and the sky-blue runes.
#   - his head (tall_barbarian_head.gd): the shared man's face in his colours, a full beard in clumped locks ending in a
#     rounded U, two braids with gold rings, a walrus moustache curling up into a grin, bushy silver brows; the bear
#     hood (bead eyes, a snout, its teeth over his brow, a gold ring in its ear, a sun on its crown, a little white wing
#     of feathers on each side); bare-headed (TallBarbarianBare, tall_barbarian_bare.gd) the original's gold circlet;
#   - a fur mantle: a thick bear-fur ruff round the base of his neck, fur pauldrons over the shoulders and a short pelt
#     down his back, all edged in white-gold fur; the bear's forepaws hang over his chest, crossed and pinned with a
#     gold sun clasp;
#   - the tunic (the figure's torso, MF's fitted cloth) with short sleeves, white zigzags above the belt and round the
#     sleeves' hems; bare, strong forearms; gold arm rings with glowing marks; rune-tooled leather bracers (sky-blue
#     runes glowing in gold-edged bands);
#   - a broad leather belt with a gold sun buckle and studs, a sky-blue sash knotted at his left hip, its tails down the
#     kilt; a kilt of bear-fur tabs that SWAY (FurSway: helper bones on the hips that follow the thighs and swing on a
#     spring as he moves, Krampus's coat panels' way); slate wool trousers cross-gartered in leather below the knee,
#     fur-topped boots with gold toe caps;
#   - feathered angel wings, white with gold streaks (tagged for wing_motion.gd).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose), skinned by K's Bag; one shader
# (SHADER) paints every part of him but his face from its rest position, part id, COLOR and UVs.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const BH = preload("res://scripts/tall/tall_barbarian_head.gd")
const WingMotion = preload("res://scripts/wing_motion.gd")

const NAME := "TallBarbarian"
const LABEL := "Barbarian"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"tunic": "#79aad6", "tunic_dark": "#46709d", "trim": "#f7f4ec",
	"leather": "#a24c30", "leather_dark": "#55231a",
	"fur": "#7d5a41", "fur_dark": "#3b281c", "fur_light": "#c99f76",
	"wfur": "#f8f1df", "wfur_shade": "#cdbd99",
	"gold": "#ffc84a", "glow": "#ffe08c", "rune": "#8fe2ff",
	"trouser": "#56617c", "boot": "#704630", "boot_dark": "#38221a",
	"claw": "#f2e8d2", "sash": "#9cd3ff",
	"beard": "#bcb4a8", "beard_dark": "#6a6259", "beard_light": "#f4efe6",
	"feather": "#fffdf6", "bead": "#171211",
}

# Part ids (CUSTOM0.w, SHADER). The head module's pieces use the same ids.
const P_SKIN := 0.0
const P_TUNIC := 1.0       # COLOR.a: 1 the body (the torso and the arms' roots), 0.5 a sleeve
const P_LEATHER := 3.0     # COLOR.a: 1 plain (the belt), 0.5 a bracer (tooled runes)
const P_FUR := 4.0         # COLOR.a: 1 fur, 0.6 a kilt tab, 0.5 a rim, 0.8 the bear's snout, 0.3 an ear
const P_WFUR := 5.0        # white-gold fur trim
const P_GOLD := 6.0        # COLOR.a: 1 plain, 0.5 an arm ring (glowing marks round it)
const P_GLOW := 7.0
const P_TROUSER := 8.0
const P_BOOT := 9.0
const P_CLAW := 10.0       # teeth and claws
const P_SASH := 11.0
const P_BEARD := 12.0
const P_FEATHER := 13.0
const P_BEAD := 14.0

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	build(sk, slot, role, skin_hex, true)


# Both looks: hooded (this script) or bare-headed (tall_barbarian_bare.gd).
static func build(sk: Skeleton3D, slot: String, role: String, skin_hex: String, hooded: bool) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(BH.PALETTE["skin"])
	var panels := FurSway.ensure_bones(sk)   # (before the first K.put makes the skin)
	var m := material(skin)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			BH.add_face(sk, role, pal, hooded)
			K.put(sk, "TB_Beard", BH.beard_mesh(), m)
			if hooded:
				K.put(sk, "TB_Hood", BH.hood_mesh(), m)
			else:
				K.put(sk, "TB_Circlet", BH.circlet_mesh(), m)
		"upper":
			K.put(sk, "TB_Body", _body_mesh(), m)
			K.put(sk, "TB_Gear", _gear_mesh(), m)
			K.put(sk, "TB_Mantle", _mantle_mesh(), m)
		"lower":
			K.put(sk, "TB_Boots", _boots_mesh(), m)
			K.put(sk, "TB_Kilt", FurSway.remapped(_kilt_mesh(), sk, panels), m)
			if panels and sk.get_node_or_null("FurSway") == null:
				var fs := FurSway.new()
				fs.name = "FurSway"
				sk.add_child(fs)


static func hull() -> PackedVector3Array:
	return BH.hull(true)


# (He wears his team's crowns: no crown of his own.)
static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


# ================================================================ small tools

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# Rings round the arm at [x, d] pairs (d out from the skin), joined into a tube.
static func _arm_rings(b, side: float, xd: Array, sides := 22) -> void:
	var rings := []
	for r: Array in xd:
		var ring := []
		for j in sides:
			ring.append(M.arm_point(side, r[0], TAU * j / sides, r[1]))
		rings.append(ring)
	b.tube(rings, false)


# Rings round the torso at [y, d] pairs, joined into a tube.
static func _torso_rings(b, yd: Array, n := 64) -> void:
	var rings := []
	for r: Array in yd:
		rings.append(M.torso_ring(r[0], n, r[1], 1.0))
	b.tube(rings, false)


# A fluffy tube of fur along a path (closed: the last point is the first again), radius r(t), tufted.
static func _fur_tube(b, path: Array, up0: Vector3, sides: int, r: Callable, tuft: float, seed: float, caps := true) -> void:
	var cnt := path.size()
	b.sweep(path, up0, sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / sides
		var rr: float = r.call(t) * (1.0 + tuft * (K.noise2(i * 0.9 + seed, j * 1.3 + seed * 0.7) - 0.45))
		return Vector2(cos(a), sin(a)) * rr, caps)


# A smooth closed loop through the points (Catmull-Rom, wrapping round), n samples a span; the first point repeated
# at the end.
static func _loop(pts: Array, n: int) -> Array:
	var out := []
	var c := pts.size()
	for i in c:
		var p0: Vector3 = pts[(i - 1 + c) % c]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[(i + 1) % c]
		var p3: Vector3 = pts[(i + 2) % c]
		for s in n:
			var t := float(s) / n
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(out[0])
	return out


# ================================================================ the body: tunic, arms, hands, trousers

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1, 1), P_TUNIC)
	M.torso(b, 48, 1.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		M.arm(b, side, P_TUNIC)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_SKIN)
		M.hand(b, side)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_TROUSER)
		M.leg_tube(b, side, M.LEG_TOP, 0.34, 0.0, 20, true)
	_cache["body"] = M.true_normals(b, b.commit())
	return _cache["body"]


# ================================================================ sleeves, arm rings, bracers, belt

static func _gear_mesh() -> ArrayMesh:
	if _cache.has("gear"):
		return _cache["gear"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		# the short sleeve, a rolled hem (its zigzag is painted)
		b.group()
		b.paint(Color(1, 1, 1, 0.5), P_TUNIC)
		var xd := [[0.27, 0.003], [0.29, 0.007]]
		for k in 5:
			xd.append([0.31 + 0.027 * k, 0.008])
		xd.append_array([[0.437, 0.0115], [0.444, 0.011], [0.448, 0.005], [0.449, 0.0005]])
		_arm_rings(b, side, xd)
		# a gold arm ring round the biceps, marks glowing round it
		b.group()
		b.paint(Color(1, 1, 1, 0.5), P_GOLD)
		_arm_rings(b, side, [[0.49, 0.0005], [0.494, 0.0062], [0.502, 0.0074], [0.512, 0.0076], [0.522, 0.0074], [0.53, 0.0062], [0.534, 0.0005]])
		# the bracer: tooled leather from below the elbow to the wrist, rolled edges
		b.group()
		b.paint(Color(1, 1, 1, 0.5), P_LEATHER)
		var bx := [[0.705, 0.002], [0.709, 0.0105], [0.716, 0.0118], [0.724, 0.0098]]
		for k in 4:
			bx.append([0.745 + 0.0583 * k, 0.0092])
		bx.append_array([[0.94, 0.0098], [0.948, 0.0118], [0.955, 0.0105], [0.959, 0.002]])
		_arm_rings(b, side, bx)
	# the belt: broad leather, its edges rolled
	b.group()
	b.paint(Color(1, 1, 1, 1), P_LEATHER)
	_torso_rings(b, [[1.096, 0.004], [1.1, 0.0185], [1.108, 0.0205], [1.14, 0.0215], [1.172, 0.0205], [1.18, 0.0185], [1.184, 0.004]], 52)
	# its buckle: a gold sun in a ring (the original's glowing sun), and studs round it
	var fa := PI * 0.5
	var bp := M.torso_out(1.14, fa, 0.0215, 1.0)
	var bn := M.torso_normal(1.14, fa, 1.0)
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.group()
	BH._torus(b, bp + bn * 0.006, bn, 0.046, 0.0065, 24, 7)
	BH._sun(b, bp + bn * 0.003, bn, 0.04)
	for a: float in [fa - 0.62, fa + 0.62, fa - 1.25, fa + 1.25, -fa - 0.5, -fa + 0.5, -fa]:
		var sp := M.torso_out(1.14, a, 0.0215, 1.0)
		var sn := M.torso_normal(1.14, a, 1.0)
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		b.group()
		BH._ellipsoid(b, sp + sn * 0.002, Basis(sn.cross(Vector3.UP).normalized(), Vector3.UP, sn), Vector3(0.013, 0.013, 0.007), 5, 10)
	_cache["gear"] = b.commit()
	return _cache["gear"]


# ================================================================ the mantle: ruff, pauldrons, pelt, paws

const PAULDRON_PHI := 1.75          # how far round the shoulder a pauldron reaches, front and back (radians from its top)


# The ruff's line round the base of his neck: [centre, radius] at th (from his front toward his left).
static func _ruff_at(th: float) -> Array:
	var c := cos(th)
	var s2 := sin(th) * sin(th)
	var y := lerpf(1.862 if c > 0.0 else 1.882, 1.9, s2)
	var r := lerpf(0.036 if c > 0.0 else 0.05, 0.047, s2)
	var p := M.torso_th(y, th, 0.0, 1.0)
	var n := M.torso_normal(y, PI * 0.5 - th, 1.0)
	return [p + n * r * 0.72, r]


static func _mantle_mesh() -> ArrayMesh:
	if _cache.has("mantle"):
		return _cache["mantle"]
	var b := K.Bag.new()
	b.use(M.rule())
	# the ruff: thick, tufted bear fur round the base of his neck
	var ring := []
	var radii := []
	for k in 40:
		var r := _ruff_at(TAU * k / 40.0)
		ring.append(r[0])
		radii.append(r[1])
	ring.append(ring[0])
	radii.append(radii[0])
	b.paint(Color(1, 1, 1, 1), P_FUR)
	b.group()
	_fur_tube(b, ring, Vector3.UP, 10, func(t: float) -> float:
		var f := t * 40.0
		var i := mini(int(f), 39)
		return lerpf(radii[i], radii[i + 1], f - i), 0.22, 3.0, false)
	# the pauldrons: fur lying over each shoulder cap, a scalloped hem, edged all round in white-gold fur
	for side: float in [-1.0, 1.0]:
		var nx := 10
		var nphi := 18
		var rows := []
		for i in nx + 1:
			var v := float(i) / nx
			var row := []
			for j in nphi + 1:
				var u := -1.0 + 2.0 * j / nphi
				var x := lerpf(0.15, _pauldron_hem(u), v)
				var d := 0.026 * (1.0 - 0.3 * v) * (1.0 - 0.35 * u * u) + 0.006
				row.append(M.arm_point(side, x, u * PAULDRON_PHI, d))
			rows.append(row)
		var jc := M.JOINT * Vector3(side, 1, 1) + Vector3(-0.05 * side, -0.05, 0.0)
		b.paint(Color(1, 1, 1, 1), P_FUR)
		b.group()
		b.grid(rows, func(p: Vector3) -> Vector3: return p - jc)
		# its edge: up the front, round the hem, up the back and back across the top under the ruff
		var edge := []
		for j in nphi + 1:
			edge.append(rows[nx][j])
		for i in range(nx - 1, -1, -1):
			edge.append(rows[i][nphi])
		for j in range(nphi - 1, -1, -1):
			edge.append(rows[0][j])
		for i in range(1, nx):
			edge.append(rows[i][0])
		var eloop := []
		for k in edge.size():
			eloop.append((edge[k] as Vector3) + ((edge[k] as Vector3) - jc).normalized() * 0.004)
		eloop.append(eloop[0])
		b.paint(Color(1, 1, 1, 1), P_WFUR)
		b.group()
		_fur_tube(b, eloop, Vector3.UP, 5, func(_t: float) -> float: return 0.0125, 0.35, 5.0 + side, false)
	# the pelt down his back, from under the ruff to a scalloped hem between his shoulder blades
	var prows := []
	var nu := 16
	var nv := 10
	for i in nv + 1:
		var v := float(i) / nv
		var row := []
		for j in nu + 1:
			var u := -1.0 + 2.0 * j / nu
			var hem := 1.655 - 0.035 * (1.0 - u * u) - 0.014 * (0.5 - 0.5 * cos(u * PI * 5.0))
			var y := lerpf(1.9, hem, v)
			row.append(M.torso_out(y, -PI * 0.5 + u * 0.95, 0.021 - 0.004 * v, 1.0))
		prows.append(row)
	b.paint(Color(1, 1, 1, 1), P_FUR)
	b.group()
	b.grid(prows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.01))
	var pedge := []
	for i in range(0, nv + 1):
		pedge.append(prows[i][0])
	for j in range(1, nu + 1):
		pedge.append(prows[nv][j])
	for i in range(nv - 1, -1, -1):
		pedge.append(prows[i][nu])
	var pl := []
	for p: Vector3 in pedge:
		pl.append(p + Vector3(p.x, 0.0, p.z).normalized() * 0.003)
	b.paint(Color(1, 1, 1, 1), P_WFUR)
	b.group()
	_fur_tube(b, pl, Vector3.BACK, 6, func(_t: float) -> float: return 0.0125, 0.35, 11.0, true)
	# the bear's forepaws over his chest, crossed and pinned with a gold sun
	for side: float in [1.0, -1.0]:
		var lift := 0.0065 if side > 0 else 0.0
		var pts := []
		for q: Vector2 in [Vector2(0.15, 1.86), Vector2(0.118, 1.79), Vector2(0.07, 1.705), Vector2(0.012, 1.632), Vector2(-0.03, 1.596)]:
			pts.append(M.torso_front(q.y, q.x * side, 0.018 + lift, 1.0))
		var path := K.spline(pts, 16)
		var cnt := path.size()
		var nrm := M.torso_normal(1.7, M.front_a(1.7, 0.07 * side), 1.0)
		b.paint(Color(1, 1, 1, 1), P_FUR)
		b.group()
		b.sweep(path, nrm, 10, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 10.0
			var w := lerpf(0.03, 0.023, t) * (1.0 + 0.08 * sin(t * 19.0 + j))
			return Vector2(cos(a) * w, sin(a) * 0.0075), true)
		# the paw: a pad, four toes, ivory claws curling down
		var end: Vector3 = path[-1]
		var tg: Vector3 = ((path[-1] as Vector3) - (path[-3] as Vector3)).normalized()
		var pn := M.torso_normal(1.6, M.front_a(1.6, -0.03 * side), 1.0)
		var across := tg.cross(pn).normalized()
		var pc := end + tg * 0.012 + pn * 0.004
		b.paint(Color(1, 1, 1, 1), P_FUR)
		b.group()
		BH._ellipsoid(b, pc, Basis(across, tg, pn), Vector3(0.03, 0.027, 0.012), 6, 12)
		for k in 4:
			var f := (k - 1.5) / 1.5
			var toe := pc + tg * (0.024 - 0.004 * f * f) + across * f * 0.019
			b.paint(Color(1, 1, 1, 1), P_FUR)
			b.group()
			BH._ellipsoid(b, toe, Basis(across, tg, pn), Vector3(0.0095, 0.0105, 0.0095), 5, 8)
			var cpath := K.spline([toe + tg * 0.006 + pn * 0.003, toe + tg * 0.017 + pn * 0.002, toe + tg * 0.025 - pn * 0.004], 5)
			b.paint(Color(1, 1, 1, 1), P_CLAW)
			b.group()
			b.sweep(cpath, pn, 6, func(i: int, j: int) -> Vector2:
				var t := float(i) / 5.0
				var a := TAU * j / 6.0
				var w := 0.0042 * (1.0 - 0.9 * pow(t, 1.3))
				return Vector2(cos(a) * w, sin(a) * w), true)
	var cp := M.torso_front(1.64, 0.0, 0.036, 1.0)
	var cn := M.torso_normal(1.64, PI * 0.5, 1.0)
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.group()
	BH._torus(b, cp + cn * 0.004, cn, 0.034, 0.0055, 22, 7)
	BH._sun(b, cp, cn, 0.03)
	_cache["mantle"] = b.commit()
	return _cache["mantle"]


# How far out along the arm a pauldron reaches at u (-1 its back edge .. 1 its front): a rounded flap, scalloped.
static func _pauldron_hem(u: float) -> float:
	return 0.41 - 0.05 * u * u - 0.012 * (0.5 - 0.5 * cos(u * PI * 4.0))


# ================================================================ boots

static func _boots_mesh() -> ArrayMesh:
	if _cache.has("boots"):
		return _cache["boots"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		var rings := []
		for r: Array in [[0.43, 0.004], [0.426, 0.0135], [0.41, 0.0145], [0.37, 0.0135], [0.31, 0.0128], [0.25, 0.0128], [0.19, 0.013], [0.14, 0.0135], [0.1, 0.014], [0.08, 0.0145]]:
			var ring := []
			for j in 20:
				ring.append(M.leg_point(side, r[0], TAU * j / 20.0, r[1]))
			rings.append(ring)
		b.paint(Color(1, 1, 1, 1), P_BOOT)
		b.group()
		b.tube(rings, true)
		b.group()
		M.foot(b, side, 0.0135)
		# the fur cuff round its top
		var loop := []
		for j in 24:
			loop.append(M.leg_point(side, 0.428, TAU * j / 24.0, 0.024))
		loop.append(loop[0])
		b.paint(Color(1, 1, 1, 1), P_WFUR)
		b.group()
		_fur_tube(b, loop, Vector3.UP, 9, func(_t: float) -> float: return 0.02, 0.35, 21.0 + side, false)
	_cache["boots"] = b.commit()
	return _cache["boots"]


# ================================================================ the kilt: bear-fur tabs that sway

const KILT_TABS := 10
const KILT_TOP := 1.135
# the kilt's surface below the hips (superellipse, centred on his middle): half width, front, back by height
const KILT_RX := [[1.13, 0.222], [1.05, 0.245], [0.95, 0.262], [0.85, 0.276], [0.76, 0.284]]
const KILT_RZF := [[1.13, 0.11], [1.05, 0.136], [0.95, 0.158], [0.85, 0.174], [0.76, 0.182]]
const KILT_RZB := [[1.13, 0.152], [1.05, 0.17], [0.95, 0.181], [0.85, 0.19], [0.76, 0.196]]


# A point on the kilt at height y, th round from his front toward his left, `out` over it. At the top it eases onto
# the torso (under the belt).
static func _kilt_pt(y: float, th: float, out: float) -> Vector3:
	var s := sin(th)
	var c := cos(th)
	var e := 2.3
	var rx := K.curve(KILT_RX, y) + out
	var rz := K.curve(KILT_RZF if c > 0.0 else KILT_RZB, y) + out
	var p := Vector3(signf(s) * pow(absf(s), 2.0 / e) * rx, y, signf(c) * pow(absf(c), 2.0 / e) * rz)
	var top := smoothstep(1.0, 1.125, y)
	if top > 0.0:
		p = p.lerp(M.torso_th(y, th, 0.006 + out, 1.0), top)
	return p


# The kilt's weights: the hips at the top, then the four panels (FurSway's stand-ins) by the angle round him, front or
# back, left or right, blended across the sides and the middles.
static func _kilt_weights(p: Vector3) -> Dictionary:
	var h := smoothstep(1.02, 1.12, p.y)
	var fr := smoothstep(-0.3, 0.3, p.z / maxf(Vector2(p.x, p.z).length(), 0.01))
	var lf := smoothstep(-0.05, 0.05, p.x)
	var rest := 1.0 - h
	var st: Array = FurSway.STANDINS
	var out := {"hips": h + 0.0001}
	out[st[0]] = rest * fr * lf + 0.0001
	out[st[1]] = rest * fr * (1.0 - lf) + 0.0001
	out[st[2]] = rest * (1.0 - fr) * lf + 0.0001
	out[st[3]] = rest * (1.0 - fr) * (1.0 - lf) + 0.0001
	return M._top4(out)


static func _kilt_mesh() -> ArrayMesh:
	if _cache.has("kilt"):
		return _cache["kilt"]
	var b := K.Bag.new()
	b.use(_kilt_weights)
	var half := TAU / KILT_TABS * 0.62
	for k in KILT_TABS:
		var thc := TAU * k / KILT_TABS
		var layer := 0.0085 if k % 2 == 1 else 0.0
		var hem := 0.825 + 0.03 * cos(thc) + 0.01 * (K.hash1(k * 3.7) - 0.5)
		var rings := []
		var nu := 7
		for i in 10:
			var v := float(i) / 9.0
			var ring := []
			for side in 2:
				for jj in nu:
					var j := jj if side == 0 else nu - 1 - jj
					var u := -1.0 + 2.0 * j / (nu - 1)
					var y := lerpf(KILT_TOP, hem - 0.05 * (1.0 - u * u) * (1.0 - 0.3 * absf(u)), v)
					var t := (0.0045 * sqrt(maxf(1.0 - u * u, 0.0)) + 0.0012) * (1.0 if side == 0 else -1.0)
					ring.append(_kilt_pt(y, thc + u * half, layer + t + 0.0045))
			rings.append(ring)
		b.paint(Color(1, 1, 1, 0.6), P_FUR)
		b.group()
		b.tube(rings, true)
	# the sash's knot at his left hip and its two tails down the kilt (they ride the front-left panel)
	var kth := 0.95
	var kp := _kilt_pt(1.1, kth, 0.03)
	var kn := Vector3(kp.x, 0.0, kp.z).normalized()
	b.paint(Color(1, 1, 1, 1), P_SASH)
	b.group()
	BH._ellipsoid(b, kp, Basis(kn.cross(Vector3.UP).normalized(), Vector3.UP, kn), Vector3(0.03, 0.026, 0.017), 7, 12)
	for t in 2:
		var dth := -0.12 + 0.22 * t
		var bottom := 0.86 - 0.05 * t
		var pts := []
		for s in 6:
			var f := s / 5.0
			var y := lerpf(1.09, bottom, f)
			pts.append(_kilt_pt(y, kth + dth * f + 0.03 * sin(f * 5.0 + t), 0.021 + 0.004 * f))
		var path := K.spline(pts, 14)
		var cnt := path.size()
		b.group()
		b.sweep(path, kn, 8, func(i: int, j: int) -> Vector2:
			var tt := float(i) / (cnt - 1)
			var a := TAU * j / 8.0
			var w := lerpf(0.016, 0.022, tt)
			return Vector2(cos(a) * w, sin(a) * 0.0032), true)
	_cache["kilt"] = b.commit()
	return _cache["kilt"]


# ================================================================ the kilt's sway: bone-driven

# The kilt hangs from four panels, front and back on each side, each a helper bone added to the skeleton (children of
# the hips, at rest exactly on them, so without this node the kilt just follows the hips). Every frame, after the
# animation and the crouch, this turns each panel about its hip joint after the thigh on its side: a front panel goes
# with the thigh as the knee comes forward (the tabs lie on it: a short kilt never lets the knee through), a back panel
# as the leg swings back; both go out with a leg that swings wide. On top of that each panel is a loose spring: the fur
# swings on past and settles back, trails when he sets off, flies forward when he stops, out a little as he turns, and
# stirs while he stands about. The spring only ever carries a panel further out from the leg than the leg puts it.
# (Krampus's coat panels, krampus.gd CoatPanels, with the kilt's own bones and a fuller follow.)
class FurSway extends SkeletonModifier3D:
	const BONES := ["kilt.fl", "kilt.fr", "kilt.bl", "kilt.br"]
	# the meshes are written with these IK helpers (nothing is skinned to them), swapped for the panel bones
	const STANDINS := ["kneeIK.l", "kneeIK.r", "elbowIK.l", "elbowIK.r"]
	const STIFF := 95.0            # spring: about 1.5 swings a second (fur is livelier than a coat)
	const DAMP := 5.0
	const SHOVE := 0.016           # radians of swing per m/s2 of his acceleration
	const MOST := 0.45

	var _b := []
	var _hips := -1
	var _legs := []
	var _th := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var _om := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var _t := 0.0
	var _ph := 0.0
	var _last := Vector3.ZERO
	var _vel := Vector3.ZERO
	var _acc := Vector3.ZERO
	var _yaw := 0.0
	var _spin := 0.0
	var _known := false
	var _ordered := false

	static func ensure_bones(sk: Skeleton3D) -> bool:
		if sk.find_bone(BONES[0]) >= 0:
			return true
		if sk.has_meta("tall_skin"):
			return false
		var hips := sk.find_bone("hips")
		if hips < 0:
			return false
		for n in BONES:
			var i := sk.add_bone(n)
			sk.set_bone_parent(i, hips)
			sk.set_bone_rest(i, Transform3D.IDENTITY)
			sk.reset_bone_pose(i)
		return true

	static func remapped(mesh: ArrayMesh, sk: Skeleton3D, panels: bool) -> ArrayMesh:
		var key := "panels" if panels else "hips"
		if mesh.has_meta(key):
			return mesh.get_meta(key)
		var swap := {}
		for i in 4:
			swap[K.bone_index(STANDINS[i])] = sk.find_bone(BONES[i]) if panels else K.bone_index("hips")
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

	# How far each panel goes with the legs: [pitch forward, roll out] for fl, fr, bl, br.
	static func follow(hips_gp: Transform3D, hips_rest: Transform3D, legs: Array) -> Array:
		var hm := (hips_gp * hips_rest.affine_inverse()).basis.inverse()
		var out := []
		out.resize(4)
		for s in 2:
			var side := 1.0 if s == 0 else -1.0
			var hip: Vector3 = (legs[s][0] as Transform3D).origin
			var knee: Vector3 = (legs[s][1] as Transform3D).origin
			var d: Vector3 = (hm * (knee - hip)).normalized()
			var c: Vector3 = hm * ((legs[s][2] as Transform3D).origin - hip)
			var pitch := atan2(d.z, -d.y) - 0.035
			var calf := atan2(c.z, -c.y) + 0.062 - 0.03
			var roll := asin(clampf(d.x * side, -1.0, 1.0))
			var ro := maxf(roll, 0.0) * 0.95 + minf(roll, 0.0) * 0.4
			out[s] = Vector2(minf(maxf(pitch, 0.0), 1.5) + minf(pitch, 0.0) * 0.15, ro)
			out[s + 2] = Vector2(maxf(minf(minf(pitch, calf), 0.0) * 1.02, -1.1) + maxf(pitch, 0.0) * 0.15, ro)
		return out

	static func turn(i: int, a: Vector2, hips_rest: Transform3D, pivot: Vector3) -> Transform3D:
		var side := 1.0 if i % 2 == 0 else -1.0
		var b := Basis(Vector3.BACK, a.y * side) * Basis(Vector3.RIGHT, -a.x)
		var p := hips_rest.affine_inverse() * pivot
		return Transform3D(b, p - b * p)

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if not _ordered:
			_ordered = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _b.is_empty():
			for n in BONES:
				_b.append(sk.find_bone(n))
			_hips = sk.find_bone("hips")
			for s in ["l", "r"]:
				_legs.append([sk.find_bone("upperleg." + s), sk.find_bone("lowerleg." + s), sk.find_bone("foot." + s)])
			_ph = float(get_instance_id() % 1000) * 0.37
		if _b.has(-1) or _hips < 0 or _legs[0].has(-1) or _legs[1].has(-1):
			return
		var dt := clampf(delta, 0.0, 1.0 / 20.0)
		_t += dt
		var hips_rest := sk.get_bone_global_rest(_hips)
		var legs := []
		for l in _legs:
			legs.append([sk.get_bone_global_pose(l[0]), sk.get_bone_global_pose(l[1]), sk.get_bone_global_pose(l[2])])
		var fol := follow(sk.get_bone_global_pose(_hips), hips_rest, legs)
		var g := sk.global_transform
		var at := g * sk.get_bone_global_pose(_hips).origin
		var yaw := g.basis.get_euler().y
		var shove := Vector3.ZERO
		if _known and dt > 0.0:
			var v := (at - _last) / dt
			var nv := _vel.lerp(v, 1.0 - exp(-dt * 10.0))
			_acc = _acc.lerp((nv - _vel) / dt, 1.0 - exp(-dt * 8.0))
			_vel = nv
			_spin = lerpf(_spin, wrapf(yaw - _yaw, -PI, PI) / dt, 1.0 - exp(-dt * 6.0))
			shove = g.basis.orthonormalized().inverse() * _acc
			if not shove.is_finite() or shove.length() > 60.0:
				shove = Vector3.ZERO
		_known = true
		_last = at
		_yaw = yaw
		for i in 4:
			var side := 1.0 if i % 2 == 0 else -1.0
			var front := i < 2
			var f: Vector2 = fol[i]
			var stir := Vector2(0.035 * sin(_t * 1.3 + _ph + i * 1.7) + 0.014 * sin(_t * 2.6 + i), 0.025 * sin(_t * 1.0 + _ph * 1.3 + i * 2.1))
			var push := Vector2(-shove.z, -shove.x * side) * SHOVE + Vector2(0.0, absf(_spin) * 0.05)
			var aim := f + (stir + push).clamp(Vector2(-MOST, -MOST), Vector2(MOST, MOST))
			var th: Vector2 = _th[i]
			var om: Vector2 = _om[i]
			om += (STIFF * (aim - th) - DAMP * om) * dt
			th += om * dt
			th = th.clamp(f - Vector2(MOST, MOST), f + Vector2(MOST, MOST))
			_th[i] = th
			_om[i] = om
			var a := Vector2(maxf(th.x, f.x) if front else minf(th.x, f.x), maxf(th.y, f.y))
			var t := turn(i, a, hips_rest, sk.get_bone_global_rest(_legs[i % 2][0]).origin)
			sk.set_bone_pose_position(_b[i], t.origin)
			sk.set_bone_pose_rotation(_b[i], t.basis.get_rotation_quaternion())


# ================================================================ wings: white, feather by feather, streaked with gold

const WING_ROOT := Vector3(0.095, 1.72, -0.19)
const WING_SCALE := 1.36
# the wing's bones in its own plane (x out from his back, y up): shoulder, elbow, wrist (its highest point), hand
const W_ELBOW := Vector2(0.16, 0.32)
const W_WRIST := Vector2(0.35, 0.6)
const W_HAND := Vector2(0.52, 0.5)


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
		mi.material_override = K.material("tall_barbarian_wing", WING_SHADER, {"main_col": Color("#fffdf8"), "tip_col": Color("#f4e7c4"),
				"shade_col": Color("#e2dacb"), "gold_col": Color(PALETTE["gold"]), "sky_col": Color(PALETTE["rune"])})
		wing.add_child(mi)
	return n


# One feather: a vane round a quill from `root` along `dir` (in the wing's plane), cupped a little; WING_SHADER rounds
# its tip. UV = (across -1..1, along 0..1); UV2 = (seed, length); part = its kind (0 primary, 1 secondary, 2 covert,
# 3 small).
static func _feather(b, side: float, root: Vector2, dir: Vector2, len: float, wid: float, z: float, kind: float, seed: float, outer := 1.0) -> void:
	b.group()
	b.paint(Color(1, 1, 1), kind)
	var perp := Vector2(-dir.y, dir.x)
	# rows by length: the short ones need few to stay smooth (the triangle budget)
	var n := 9 if len > 0.5 else (7 if len > 0.2 else 5)
	var idx := []
	for i in n:
		var u := pow(float(i) / (n - 1), 0.75)
		var c := root + dir * len * u + perp * len * 0.05 * u * u
		var w := wid * (0.45 + 0.55 * smoothstep(0.0, 0.25, u)) * lerpf(1.0, 0.85, smoothstep(0.7, 1.0, u))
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


# The wing curls back toward its tip and its outer edge.
static func _wing_warp(p: Vector3) -> Vector3:
	var out := absf(p.x)
	return Vector3(p.x, p.y, p.z - 0.12 * out * out - 0.04 * maxf(-p.y, 0.0) * out)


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
	# primaries: ten long flight feathers from the hand, fanning down and out
	for i in 10:
		var t := float(i) / 9.0
		var root := W_WRIST.lerp(W_HAND, t)
		var a := lerpf(-1.5, -0.98, t)
		_feather(b, side, root, Vector2(cos(a), sin(a)), lerpf(1.0, 1.15, t) - 0.12 * t * t, 0.1, 0.004 * i, 0.0, K.hash1(i + 0.5), 0.6)
	# secondaries: twelve from the arm, shorter toward the body
	for i in 12:
		var t := float(i) / 11.0
		var root := W_WRIST.lerp(Vector2(0.02, 0.05), t)
		var a := lerpf(-1.5, -1.66, t)
		_feather(b, side, root, Vector2(cos(a), sin(a)), lerpf(0.98, 0.62, t), 0.11, -0.006 - 0.002 * i, 1.0, K.hash1(i + 20.5), 0.85)
	# coverts: three rows over the roots, front and back, gold-streaked
	for face in [-1.0, 1.0]:
		var rows := [[0.42, 0.085, 14, 0.26], [0.26, 0.08, 13, 0.14], [0.14, 0.065, 12, 0.05]]
		for r in rows.size():
			var len: float = rows[r][0]
			var wid: float = rows[r][1]
			var cnt: int = rows[r][2]
			var down: float = rows[r][3]
			for i in cnt:
				var t := (float(i) + 0.5 * (r % 2)) / cnt
				var e := _edge(t * 0.98 + 0.02)
				var root := e + Vector2(0, -down * 0.6 - 0.01)
				var a := lerpf(-1.62, -1.3, t)
				var z: float = -(0.018 + 0.012 * r + 0.0008 * i) * face
				_feather(b, side, root, Vector2(cos(a), sin(a)), len * lerpf(0.85, 1.0, t), wid, z, 2.0, K.hash1(i * 7.3 + r * 31.0 + face), 0.9)
	# the leading edge: soft small feathers along the wing's bones
	for face in [-1.0, 1.0]:
		for i in 12:
			var t := float(i) / 11.0
			var e := _edge(t)
			var a := lerpf(-1.75, -1.2, t) + 0.25
			_feather(b, side, e + Vector2(0, 0.02), Vector2(cos(a), sin(a)), 0.1, 0.05, -0.045 * face, 3.0, K.hash1(i * 3.7 + face * 9.0), 1.0)
	var k := WING_SCALE
	_cache[key] = WingMotion.tag(b.commit_rigid(), WingMotion.feathered(Vector3.ZERO, Vector3(W_ELBOW.x, W_ELBOW.y, 0) * k,
			Vector3(W_WRIST.x, W_WRIST.y, 0) * k, Vector3(W_HAND.x, W_HAND.y, 0) * k))
	return _cache[key]


# (Tree-topper's feather shader, his colours: a breath of sky blue in the shade, gold streaks down the coverts.)
const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 main_col; uniform vec3 tip_col; uniform vec3 shade_col; uniform vec3 gold_col; uniform vec3 sky_col;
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
	float tip = sqrt(max(0.0, 1.0 - pow(max(u - 0.72, 0.0) / 0.28, 2.0)));
	float av = abs(v) / max(tip, 0.001);
	float edge = 0.95 - 0.06 * vn(vec2(u * 24.0 * len + seed * 50.0, sign(v) * 3.0));
	if (av > edge) { discard; }
	float barbs = 0.5 + 0.5 * sin((u * len - av * 0.03) * 700.0);
	barbs = mix(barbs, 0.5, smoothstep(0.15, 0.6, fwidth(u * len * 700.0) / 6.2832));
	vec3 col = mix(main_col, tip_col, smoothstep(0.55, 1.0, u) * 0.6);
	col *= 0.96 + 0.04 * barbs;
	vec3 shade = mix(shade_col, shade_col * sky_col * 1.15, 0.25);
	col = mix(col, shade, (1.0 - smoothstep(0.0, 0.35, u)) * 0.45);
	col = mix(col, shade, smoothstep(0.55, 0.9, av) * 0.25);
	col = mix(col, shade * 0.9, smoothstep(0.8, 0.95, av) * 0.35);
	col *= 0.97 + 0.05 * h1(seed * 29.0);
	float quill = 1.0 - smoothstep(0.02, 0.06 * (1.0 - u * 0.7), av);
	col = mix(col, vec3(0.97, 0.9, 0.74), quill * 0.8);
	float gold = 0.0;
	if (kind > 1.5 && kind < 2.5 && h1(seed * 17.0) > 0.3) {
		gold = (1.0 - smoothstep(0.04, 0.14 + 0.08 * h1(seed * 3.0), av)) * smoothstep(0.1, 0.3, u) * (1.0 - smoothstep(0.75, 0.95, u));
	} else if (kind > 0.5 && kind < 1.5 && h1(seed * 5.0) > 0.5) {
		gold = (1.0 - smoothstep(0.03, 0.09, av)) * smoothstep(0.1, 0.3, u) * (1.0 - smoothstep(0.45, 0.65, u));
	}
	float glit = step(0.72, hv(floor(vec2(u * len * 320.0, v * 14.0)) + seed * 91.0));
	gold = max(gold * (0.55 + 0.45 * glit), (kind > 1.5 && kind < 2.5 ? 1.0 : 0.0) * step(0.993, hv(floor(vec2(u * len * 200.0, v * 10.0)) + seed * 17.0)));
	col = mix(col, gold_col * (0.85 + 0.4 * glit), gold * 0.9);
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.85, 0.3, gold);
	METALLIC = gold * 0.5;
	SPECULAR = 0.3;
	EMISSION = pow(gold_col, vec3(2.2)) * gold * glit * 0.35;
	BACKLIGHT = vec3(0.3, 0.29, 0.27);
}
"""


# ================================================================ the material

static func material(skin: String) -> ShaderMaterial:
	var params := {"skin_col": Color(skin)}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	return K.material("tall_barbarian", "shader_type spatial;\nrender_mode diffuse_burley;\n" + SHADER, params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 tunic_col; uniform vec3 tunic_dark_col; uniform vec3 trim_col;
uniform vec3 leather_col; uniform vec3 leather_dark_col;
uniform vec3 fur_col; uniform vec3 fur_dark_col; uniform vec3 fur_light_col;
uniform vec3 wfur_col; uniform vec3 wfur_shade_col;
uniform vec3 gold_col; uniform vec3 glow_col; uniform vec3 rune_col;
uniform vec3 trouser_col; uniform vec3 boot_col; uniform vec3 boot_dark_col;
uniform vec3 claw_col; uniform vec3 sash_col;
uniform vec3 beard_col; uniform vec3 beard_dark_col; uniform vec3 beard_light_col;
uniform vec3 feather_col; uniform vec3 bead_col;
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
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float tri(float x) { return abs(fract(x) - 0.5) * 2.0; }   // 1 at whole numbers, 0 halfway

// hanging fur: strands running down, clumped, dark at the roots, `tip` lightening it
vec3 fur(vec3 base, vec3 dark, vec3 light, vec3 p, float tip) {
	float clump = n3(vec3(p.x * 70.0, p.y * 12.0, p.z * 70.0));
	float strand = n3(vec3(p.x * 420.0, p.y * 34.0, p.z * 420.0));
	strand = mix(strand, 0.5, smoothstep(0.3, 1.0, fwidth(p.x * 420.0 + p.z * 420.0)));
	vec3 c = mix(dark, base, 0.5 + 0.5 * clump);
	c *= 0.84 + 0.28 * strand;
	c = mix(c, light, clamp(tip * (0.4 + 0.35 * strand), 0.0, 1.0));
	return c;
}

// polished gold: the room's light faked from the reflected view (so it never mirrors the flat preview sky brown)
vec3 goldc(vec3 n, vec3 view, mat4 ivm, out float metal) {
	vec3 rv = (ivm * vec4(reflect(-view, n), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	metal = 0.45;
	return gold_col * (0.55 + 0.55 * sky);
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.8;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.12;
	vec3 nv = normalize(NORMAL);
	if (part < 0.5) {
		// skin: sun-warmed, a little ruddier over the knuckles
		c = skin_col * (0.97 + 0.05 * n3(rp * 120.0));
		float knuck = smoothstep(1.06, 1.09, abs(rp.x)) * step(rp.y, 1.83);
		c = mix(c, c * vec3(1.03, 0.9, 0.86), knuck * 0.5);
		rough = 0.55;
		spec = 0.4;
		back = skin_col * vec3(0.55, 0.22, 0.16) * 0.3;
		rim = 0.15;
	} else if (part < 1.5) {
		// the tunic: sky-blue wool, a fine weave, white zigzag mountains rising from the belt and round the sleeves' hems
		float wool = n3(rp * 320.0);
		float blot = n3(rp * 18.0);
		float weave = 0.5 + 0.5 * sin(rp.y * 1400.0) * sin((rp.x + rp.z) * 1400.0);
		weave = mix(weave, 0.5, smoothstep(0.3, 1.0, fwidth(rp.y * 1400.0)));
		c = mix(tunic_dark_col, tunic_col, 0.68 + 0.32 * blot) * (0.93 + 0.07 * wool + 0.04 * weave);
		float zig = 0.0;
		if (vcol.a > 0.75) {
			float ang = atan(rp.x, rp.z + 0.01);
			float h = rp.y - 1.183;
			float peak = 0.008 + 0.03 * (1.0 - tri(ang * 18.0 / 6.2832));
			zig = inside(h - peak) * step(0.0, h);
			zig = max(zig, band(h - peak - 0.008, 0.0022) * 0.9);   // a second line above
			if (rp.y > 1.905) { c = skin_col; }
			if (rp.y < 1.1) { c = trouser_col * 0.8; }
		} else {
			float h = 0.4475 - abs(rp.x);
			float peak = 0.006 + 0.024 * (1.0 - tri(UV.x * 9.0));
			zig = inside(h - peak) * step(-0.01, h);
			zig = max(zig, band(h - peak - 0.007, 0.0018) * 0.9);
		}
		c = mix(c, trim_col * (0.95 + 0.05 * wool), zig);
		rough = 0.9;
		spec = 0.22;
		back = tunic_col * 0.08;
	} else if (part < 3.5) {
		// leather: red-brown, grained and worn paler at the edges; bracers tooled with runes that glow sky blue in
		// gold-edged bands
		float grain = n3(rp * 520.0);
		float wear = n3(rp * 30.0);
		c = mix(leather_dark_col, leather_col, 0.62 + 0.38 * wear) * (0.88 + 0.14 * grain);
		rough = 0.55;
		spec = 0.35;
		if (vcol.a < 0.75) {
			float v = clamp((abs(rp.x) - 0.705) / 0.254, 0.0, 1.0);
			float u = UV.x;
			float rim_g = 1.0 - smoothstep(0.075, 0.095, min(v, 1.0 - v));
			float lines = band(min(v, 1.0 - v) - 0.13, 0.006);
			// a zigzag running round each band
			float zz = band(v - 0.18 - 0.028 * tri(u * 22.0), 0.0045) + band(v - 0.82 + 0.028 * tri(u * 22.0), 0.0045);
			// a rune in each of six panels round it: a diamond with a stroke through it, and a sun, in turn
			float k = floor(u * 6.0);
			vec2 q = vec2((fract(u * 6.0) - 0.5) * 1.6, (v - 0.5) / 0.24);
			float rune;
			if (mod(k, 2.0) < 0.5) {
				rune = max(band(abs(q.x) + abs(q.y) * 0.62 - 0.5, 0.07), band(q.x, 0.06) * step(abs(q.y), 0.95));
			} else {
				float r = length(q);
				float ray = band(fract(atan(q.y, q.x) / 6.2832 * 8.0) - 0.5, 0.12) * smoothstep(0.42, 0.5, r) * (1.0 - smoothstep(0.78, 0.86, r));
				rune = max(band(r - 0.3, 0.07), ray);
			}
			rune *= step(0.22, v) * step(v, 0.78);
			c = mix(c, c * 0.5, max(rune, zz) * 0.9);
			emit += rune_col * rune * 0.9;
			float gm = 0.0;
			vec3 gc = goldc(nv, VIEW, INV_VIEW_MATRIX, gm);
			float gold = max(rim_g, max(lines, zz));
			c = mix(c, gc, gold);
			metal = gm * gold;
			rough = mix(rough, 0.3, gold);
			spec = mix(spec, 0.6, gold);
		} else {
			// stitching along the belt's edges
			float st = band(abs(rp.y - 1.14) - 0.031, 0.0018) * step(0.4, fract(atan(rp.x, rp.z) * 60.0));
			c = mix(c, vec3(0.92, 0.86, 0.7), st * 0.8);
		}
	} else if (part < 4.5) {
		// bear fur: rich brown, paling at the tips; the kilt's tabs lighter toward their ends, the snout tan, the ears'
		// insides soft and pale
		float tip = 0.12;
		vec3 base = fur_col;
		if (vcol.a > 0.55 && vcol.a < 0.65) { tip = 0.15 + 0.6 * smoothstep(0.45, 1.0, UV.y); }
		if (vcol.a > 0.75 && vcol.a < 0.85) { base = mix(fur_col, fur_light_col, 0.55); tip = 0.3; }
		if (vcol.a > 0.45 && vcol.a < 0.55) { base = fur_col * 0.85; }
		c = fur(base, fur_dark_col, fur_light_col, rp, tip);
		if (vcol.a > 0.25 && vcol.a < 0.35) {
			float dz = sin(3.14159 * UV.y) * cos(6.28318 * UV.x);
			float inner = smoothstep(0.55, 0.85, dz);
			c = mix(c, mix(fur_light_col, vec3(0.86, 0.66, 0.58), 0.45), inner);
		}
		rough = 0.93;
		spec = 0.14;
		back = c * 0.12;
		rim = 0.25;
	} else if (part < 5.5) {
		// white-gold fur: creamy white, gold glinting at the tips
		float g = n3(rp * 260.0);
		c = fur(wfur_col, wfur_shade_col, vec3(1.0), rp, 0.35);
		float glint = step(0.86, n3(rp * 520.0 + 3.0));
		c = mix(c, gold_col * 1.05, glint * 0.55 + 0.12 * g);
		emit += gold_col * glint * 0.08;
		rough = 0.88;
		spec = 0.2;
		back = c * 0.15;
		rim = 0.3;
	} else if (part < 6.5) {
		float gm = 0.0;
		c = goldc(nv, VIEW, INV_VIEW_MATRIX, gm);
		metal = gm;
		rough = 0.3;
		spec = 0.6;
		emit += gold_col * 0.05;
		if (vcol.a < 0.75) {
			// an arm ring: little glowing marks round it (spiral, flame, spiral, circle...)
			float k = floor(UV.x * 8.0);
			vec2 q = vec2((fract(UV.x * 8.0) - 0.5) * 2.2, (UV.y - 0.5) * 2.4);
			float r = length(q);
			float mark = mod(k, 2.0) < 0.5 ? band(r - 0.42, 0.1) : band(abs(q.x) + abs(q.y) - 0.5, 0.11);
			c = mix(c, rune_col, mark);
			emit += rune_col * mark * 0.8;
		}
	} else if (part < 7.5) {
		// a glowing sun's heart
		c = glow_col;
		emit += glow_col * 1.4;
		rough = 0.4;
	} else if (part < 8.5) {
		// slate wool trousers, cross-gartered in leather from the boots to below the knee
		float wool = n3(rp * 300.0);
		c = trouser_col * (0.9 + 0.1 * wool + 0.06 * n3(rp * 25.0));
		if (rp.y > 0.42 && rp.y < 0.6) {
			float cx = sign(rp.x) * 0.142;
			float ang = atan(rp.x - cx, rp.z - 0.012) / 6.28318;
			float y = (rp.y - 0.42) * 5.2;
			float s1 = band(fract(ang + y) - 0.5, 0.1);
			float s2 = band(fract(-ang + y) - 0.5, 0.1);
			float strap = max(s1, s2) * smoothstep(0.42, 0.435, rp.y) * (1.0 - smoothstep(0.585, 0.6, rp.y));
			c = mix(c, leather_col * (0.85 + 0.2 * wool), strap);
			rough = mix(0.9, 0.55, strap);
		} else {
			rough = 0.9;
		}
		spec = 0.25;
	} else if (part < 9.5) {
		// boots: soft brown leather, a dark sole, gold toe caps
		float grain = n3(rp * 450.0);
		c = mix(boot_dark_col, boot_col, 0.75 + 0.25 * n3(rp * 25.0)) * (0.9 + 0.12 * grain);
		c = mix(c, boot_dark_col * 0.7, smoothstep(0.016, 0.008, rp.y));
		rough = 0.6;
		spec = 0.3;
		float cap = smoothstep(0.128, 0.136, rp.z) * step(0.01, rp.y);
		float gm = 0.0;
		vec3 gc = goldc(nv, VIEW, INV_VIEW_MATRIX, gm);
		c = mix(c, gc, cap);
		metal = gm * cap;
		rough = mix(rough, 0.3, cap);
	} else if (part < 10.5) {
		// teeth and claws: ivory, darker at the root
		c = claw_col * (0.82 + 0.18 * smoothstep(0.0, 0.7, UV.y));
		rough = 0.35;
		spec = 0.55;
	} else if (part < 11.5) {
		// the sash: sky-blue satin, sheen along its folds
		float fres = pow(abs(1.0 - abs(dot(nv, VIEW))), 2.0);
		c = sash_col * (0.78 + 0.35 * fres) * (0.95 + 0.05 * n3(rp * 200.0));
		rough = 0.35;
		spec = 0.6;
	} else if (part < 12.5) {
		// the beard (COLOR.a: 1 the core, 0.85 the short under-layer, 0.8 the moustache, 0.7 clumps and locks, 0.6 the braids, 0.5 the brows; COLOR.r
		// each piece's own shade): ash-silver, paler toward the ends, fine strands along the hair, each clump darker
		// where it turns into the crease against its neighbours
		float layer = vcol.a;
		float strand = n3(vec3(rp.x * 650.0, rp.y * 40.0, rp.z * 650.0));
		strand = mix(strand, 0.5, smoothstep(0.3, 1.0, fwidth(rp.x * 650.0 + rp.z * 650.0)));
		float lock = n3(vec3(rp.x * 200.0, rp.y * 14.0, rp.z * 200.0 + 7.0));
		lock = mix(lock, 0.5, smoothstep(0.3, 1.0, fwidth(rp.x * 200.0 + rp.z * 200.0)));
		float down = smoothstep(2.0, 1.72, rp.y);
		c = mix(beard_col * 0.92, beard_light_col, clamp(0.12 + 0.3 * vcol.r + 0.25 * down, 0.0, 1.0));
		c = mix(c, beard_dark_col, 0.18 * (1.0 - vcol.r));
		c *= 0.76 + 0.2 * strand + 0.18 * lock;
		if (layer > 0.9) {
			float ridge = pow(0.5 + 0.5 * cos(UV.x * 6.2832 * 12.0 + 0.6 * sin(UV.y * 4.0 + 1.3)), 1.6);
			c *= 0.58 + 0.25 * ridge;
		} else if (layer > 0.55 && layer < 0.65) {
			// a braid's lobe: rounder in the middle, tucked in at its ends
			c *= 0.72 + 0.32 * sin(3.14159 * UV.y);
		} else if (layer > 0.65 && layer < 0.75) {
			c *= mix(0.7, 1.0, smoothstep(0.0, 0.3, UV.y));
		} else if (layer > 0.8 && layer < 0.9) {
			// the short beard under it all: fine strands running down, a little darker, fading into the skin at its top
			float sh = n3(vec3(rp.x * 900.0, rp.y * 60.0, rp.z * 900.0));
			sh = mix(sh, 0.5, smoothstep(0.3, 1.0, fwidth(rp.x * 900.0 + rp.z * 900.0)));
			c *= 0.72 + 0.28 * sh;
		}
		if (layer < 0.95) { c *= mix(0.6, 1.0, smoothstep(0.05, 0.6, abs(dot(nv, VIEW)))); }
		rough = 0.66;
		spec = 0.34;
		back = c * 0.15;
		rim = 0.3;
	} else if (part < 13.5) {
		// a white feather: a gold quill, the barbs drawn along it, a touch of gold at the tip
		float across = abs(cos(UV.x * 6.28318));
		float barbs = 0.5 + 0.5 * sin(UV.y * 90.0 - across * 6.0);
		barbs = mix(barbs, 0.5, smoothstep(0.3, 1.0, fwidth(UV.y * 90.0)));
		c = feather_col * (0.92 + 0.06 * barbs) * (0.96 + 0.04 * vcol.a);
		c = mix(c, c * vec3(0.9, 0.92, 0.97), smoothstep(0.6, 1.0, across) * 0.4);
		float quill = (1.0 - smoothstep(0.1, 0.2, across)) * (1.0 - smoothstep(0.75, 0.9, UV.y));
		c = mix(c, gold_col, max(quill * 0.85, smoothstep(0.88, 1.0, UV.y) * 0.5));
		rough = 0.75;
		spec = 0.3;
		back = vec3(0.3, 0.29, 0.27);
		rim = 0.3;
	} else {
		// glossy black beads: the bear's eyes and nose
		c = bead_col;
		rough = 0.12;
		spec = 0.8;
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(max(back, vec3(0.0)), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.6;
}
"""
