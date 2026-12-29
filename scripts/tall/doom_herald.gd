# The Doom Herald (Dec 13): an angel built to strike fear into demons, in heavy stylised plate, on the men's figure
# (tall_figure_m.gd, M; no body of his own). Original throughout; chunky fantasy plate is the genre nod. Kept apart from
# the Guardian Paladin (helmed, white enamel and gold, white tabard, a shield) and the Knight (bright steel, blue
# gambeson, ivory tabard, red cape): his steel is near-black gunmetal, his trim gold, his tabard a deep royal violet,
# and his face is bare.
# (Dec 14, Ted's note: the sword floated, he wasn't "Doom"y enough, no glasses: the sword is sheathed on a baldric, a
# war-axe crosses it, spiked pauldrons, blackened scarred plate, cold glowing runes, a tabard that covers his seat.)
#  - his head is doom_herald_head.gd's: a stern, set face, a goatee, short dark hair painted smooth;
#  - a dark slate gambeson, quilted in diamonds, under it all; his wrists and hands wrapped in pale cloth (the
#    knuckles too: a fighter's wraps), his fingers bare;
#  - a heavy cuirass with a ridge down its middle, a gold-rimmed plackart over the belly, a gold winged sword inlaid on
#    the chest with a softly glowing gem at its cross; a gorget in lames; the steel scraped bright here and there;
#  - BIG layered pauldrons: a high domed cap ridged down its top with three spikes along the ridge and a band of
#    glowing runes round it, three lames stepping down the arm under it, every edge rolled in gold, gold rivets;
#  - rerebraces, big couters, chunky vambraces with gold bands, a gold ridge and runes down their sides;
#  - a wide leather belt with a gold buckle and a gem, a fauld of three lames, layered tassets over the thighs;
#  - a violet tabard to below the knee, front and back (the back one wide over his seat), gold-bordered, a white
#    winged sword on it, bone-driven by the Knight's helpers (knight_cape.gd's "tabard" chain: no new bones);
#  - quilted hose, cuisses, big poleyns with a gold boss and a side fan, greaves with a gold ridge, sabatons;
#  - a baldric over his right shoulder, across his chest and round under his left arm, holding a greatsword sheathed
#    on his back (rigid on the chest, K.hang): the hilt over his right shoulder, gold winged guard, a gem in its
#    pommel, a black scabbard with glowing runes, gold locket, bands and chape, the chape in a frog on his belt;
#  - a war-axe crossed behind it, lashed to it where they cross, its bearded head over his left shoulder;
#  - wings battle-worn but holy: ivory, the flight feathers notched and torn here and there, their tips scorched dark,
#    gold along the leading edge and the coverts' rims (span sections, the Guardian's articulated build);
#  - his own crown, doom_herald_halo.gd's: a gold ring set with a sunburst of small swords over a slow white-gold
#    holy fire.
# His runes are an invented script of curves and dots only (no straight staves).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose), skinned by K's Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/guardian_paladin_head.gd")     # (its shape kit: loop_tube, boss)
const DH = preload("res://scripts/tall/doom_herald_head.gd")
const HALO = preload("res://scripts/tall/doom_herald_halo.gd")
const Sway = preload("res://scripts/tall/knight_cape.gd")
const NAME := "DoomHerald"
const LABEL := "Doom Herald"
const ROLE := "angel"
const CROWN := "doom_blade_halo"
const CROWN_LABEL := "Halo of blades"

# Colours as seen (sent as linear_to_srgb, the shader turns them linear once).
const PALETTE := {
	"steel": "#40454e", "steel_dark": "#0e1013", "gold": "#e6b04a", "gold_light": "#ffe3a0", "gold_dark": "#8a5e1c",
	"cloth": "#2c1b5e", "cloth_dark": "#110a24", "quilt": "#23252f", "quilt_dark": "#0f1015",
	"leather": "#4a2e1b", "leather_dark": "#22150c", "wrap": "#d9d0bb", "wrap_dark": "#968a73",
	"glow": "#fff1c4", "gem": "#8fd8ff", "sigil": "#f3efe6",
	"rune": "#a9dcff", "scab": "#1a1512", "haft": "#3a2a1f", "scratch": "#b8c0cc",
}

const P_QUILT := 0.0
const P_PLATE := 1.0
const P_GOLD := 2.0
const P_LEATHER := 3.0
const P_CLOTH := 4.0
const P_LAME := 6.0
const P_SKIN := 7.0
const P_GEM := 8.0
const P_BLADE := 9.0
const P_GRIP := 10.0
const P_SCAB := 11.0       # the scabbard's black leather (UV2.x metres down from its throat; UV.x round its section)
const P_HAFT := 12.0       # the war-axe's haft (UV2.x metres up from its butt)
const P_SABATON := 13.0
const P_AXE := 14.0        # the war-axe's head (UV: along, 0 at the socket .. 1 at the edge; UV2 the blade's own plane)
const P_STRAP := 15.0      # the baldric's straps (UV.x round the strap's box section, UV2.x metres along it)

# His crouch (the Guardian's: the tabard and tassets ride the knees).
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
	var skin: String = skin_hex if skin_hex != "" else str(DH.PALETTE["skin"])
	var helpers := Sway.ensure_bones(sk)    # (before the first K.put makes the skin)
	var m := material(skin, false)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			DH.add(sk, role, pal)
		"upper":
			K.put(sk, "Herald_Body", _body_mesh(), m)
			K.put(sk, "Herald_Armour", _armour_mesh(), m)
			K.put(sk, "Herald_Tabard", Sway.remapped(_tabard_mesh(), sk, helpers), material(skin, true))
			K.hang(sk, "chest", "Herald_Greatsword", _sword_mesh(), m)
			K.hang(sk, "chest", "Herald_WarAxe", _axe_mesh(), m)
			if helpers and not sk.get_children().any(func(n: Node) -> bool: return n.get_script() == Sway):
				var sway: SkeletonModifier3D = Sway.new()
				sway.name = "HeraldTabard"
				sk.add_child(sway)
		"lower":
			K.put(sk, "Herald_Legs", _legs_mesh(), m)


static func hull() -> PackedVector3Array:
	return DH.hull()


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	return HALO.crown(hull_pts)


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


# ---------------- the body under the armour: gambeson, wrapped wrists, hands ----------------

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1), P_QUILT)
	M.torso(b, 26, 1.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_QUILT)
		M.arm(b, side, -1.0, 12)
		b.group()
		b.paint(Color(1, 1, 1), P_SKIN)
		M.hand(b, side)
	_cache["body"] = M.true_normals(b, b.commit())
	return _cache["body"]


# ---------------- the armour ----------------

# The cuirass's top edge by the angle round him: high at the collar front and back, scooped under each arm.
static func _cuirass_top(a: float) -> float:
	var from_side := acos(absf(cos(a)))
	return lerpf(1.882, 1.708, smoothstep(1.38, 0.78, from_side))


# How far out the cuirass stands at (y, a): a ridge down the front, flared over the waist; a heavy plate.
static func _cuirass_d(y: float, a: float) -> float:
	var front := g(wrapf(a - PI * 0.5, -PI, PI), 0.12) * smoothstep(1.34, 1.5, y)
	return 0.017 + 0.0068 * front + 0.007 * smoothstep(1.36, 1.27, y)


static func _chest_at(q: Vector2, l: float) -> Vector3:
	var a := M.front_a(q.y, q.x)
	return M.torso_out(q.y, a, _cuirass_d(q.y, a) + l, 1.0)


static func _armour_mesh() -> ArrayMesh:
	if _cache.has("armour"):
		return _cache["armour"]
	var b := K.Bag.new()
	b.use(M.rule())
	_cuirass(b)
	_plackart(b)
	_fauld(b)
	_girdle(b)
	_gorget(b)
	_chest_gem(b)
	_baldric(b)
	for side: float in [-1.0, 1.0]:
		b.use(M.rule())
		_pauldron(b, side)
		b.use(M.rule())
		_arm_plates(b, side)
	_cache["armour"] = b.commit()
	return _cache["armour"]


static func _cuirass(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_PLATE)
	var segs := 40
	var ny := 20
	var y0 := 1.255
	var rows := []
	for i in ny:
		var row := []
		for j in segs:
			var a := TAU * j / segs - PI * 0.5
			var y := lerpf(y0, _cuirass_top(a), float(i) / (ny - 1))
			row.append(M.torso_out(y, a, _cuirass_d(y, a), 1.0))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.005), true)
	# a heavy gold roll round the top edge (collar and armholes)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var path := []
	for j in segs:
		var a := TAU * j / segs - PI * 0.5
		var y := _cuirass_top(a)
		path.append(M.torso_out(y, a, _cuirass_d(y, a) - 0.001, 1.0))
	H.loop_tube(b, path, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), 6, 0.0068)


# The plackart: a second plate over his belly, its top a low pointed arch, rimmed in gold. UV.y 0 its foot, 1 its top.
const PK_W := 0.165
static func _pk_top(x: float) -> float:
	var s := absf(x) / PK_W
	return 1.515 + 0.06 * (1.0 - s) - 0.035 * s * s


static func _plackart(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_PLATE)
	var rows := []
	var uvs := []
	for i in 10:
		var t := float(i) / 9.0
		var row := []
		var uvr := []
		for j in 25:
			var x := lerpf(-PK_W, PK_W, float(j) / 24.0)
			var y := lerpf(1.345, _pk_top(x), t)
			var edge := maxf(absf(x) / PK_W, t)
			row.append(_chest_at(Vector2(x, y), 0.0075 - 0.0025 * pow(edge, 6.0)))
			uvr.append(Vector2(float(j) / 24.0, t))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x * 0.4, 0.0, 1.0), false, uvs)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var path := []
	for j in 25:
		var x := lerpf(-PK_W, PK_W, float(j) / 24.0)
		path.append(_chest_at(Vector2(x, _pk_top(x)), 0.0068))
	b.round_tube(path, Vector3.UP, 6, func(_t: float) -> float: return 0.0048)
	for s: float in [-1.0, 1.0]:
		var c := _chest_at(Vector2(s * (PK_W - 0.02), 1.38), 0.0085)
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		H.boss(b, c, (c - _chest_at(Vector2(s * (PK_W - 0.02), 1.38), -0.01)).normalized(), 0.0085, 0.0045, 10)


# The fauld: three lames under the belt, each over the one below, flaring a little.
static func _fauld(b) -> void:
	for k in 3:
		b.group()
		b.paint(Color(1, 1, 1), P_LAME)
		var top := 1.27 - 0.066 * k
		var bot := top - 0.084
		var rows := []
		var uvs := []
		for i in 5:
			var t := float(i) / 4.0
			var y := lerpf(top, bot, t)
			var row := []
			var uvr := []
			for j in 36:
				var a := TAU * j / 36.0 - PI * 0.5
				var d := 0.028 + 0.008 * k + 0.012 * t + 0.004 * smoothstep(0.0, -0.9, sin(a))
				row.append(M.torso_out(y, a, d, 1.0))
				uvr.append(Vector2(float(j) / 36.0, t))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true, uvs)


# The belt: wide dark leather, gold studs, a square-ish gold buckle with a gem.
const BELT_Y := 1.302
static func _girdle(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_LEATHER)
	var prof := [[1.262, 0.031], [1.265, 0.038], [1.339, 0.038], [1.342, 0.031]]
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
	for k in 8:
		var a := PI * 0.5 + TAU * (k + 1.5) / 10.0
		var c := M.torso_out(BELT_Y, a, 0.038, 1.0)
		var n := M.torso_normal(BELT_Y, a, 1.0)
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		H.boss(b, c, n, 0.0085, 0.004, 6)
	var c2 := M.torso_out(BELT_Y, PI * 0.5, 0.041, 1.0)
	var n2 := M.torso_normal(BELT_Y, PI * 0.5, 1.0)
	# the buckle plate: a gold rounded square standing off the belt
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var right := Vector3.UP.cross(n2).normalized()
	var rows2 := []
	var uvs2 := []
	for i in 6:
		var t := float(i) / 5.0
		var row := []
		var uvr := []
		for j in 6:
			var s := float(j) / 5.0
			var u := s * 2.0 - 1.0
			var v := t * 2.0 - 1.0
			var e := pow(pow(absf(u), 4.0) + pow(absf(v), 4.0), 0.25)
			row.append(c2 + right * u * 0.036 + Vector3.UP * v * 0.03 + n2 * (0.007 * (1.0 - e * e)))
			uvr.append(Vector2(s, t))
		rows2.append(row)
		uvs2.append(uvr)
	b.grid(rows2, func(_p: Vector3) -> Vector3: return n2, false, uvs2)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var rim := []
	for k in 28:
		var a := TAU * k / 28.0
		var ca := cos(a)
		var sa := sin(a)
		var r := pow(pow(absf(ca), 4.0) + pow(absf(sa), 4.0), -0.25)
		rim.append(c2 + right * ca * r * 0.036 + Vector3.UP * sa * r * 0.03)
	H.loop_tube(b, rim, func(p: Vector3) -> Vector3: return p - c2, 6, 0.0042)
	b.group()
	b.paint(Color(1, 1, 1), P_GEM)
	H.boss(b, c2 + n2 * 0.005, n2, 0.012, 0.0065, 14)


static func _gorget_pt(a: float, t: float) -> Vector3:
	var yb := lerpf(1.86, 1.902, pow(absf(cos(a)), 1.4))
	var bottom := M.torso_out(yb, a, 0.032, 1.0)
	var ty := 1.966 - 0.031 * pow(maxf(sin(a), 0.0), 4.0)
	var top := M.neck_point(ty, a)
	var zc := M.neck_zc(ty)
	top += Vector3(top.x, 0.0, top.z - zc).normalized() * 0.014
	var p := bottom.lerp(top, t)
	var out := Vector3(p.x, 0.0, p.z - zc).normalized()
	return p + out * 0.01 * sin(PI * t)


static func _gorget(b) -> void:
	# three lames, each a band of the gorget, the upper over the lower (UV.y 0 tucked .. 1 its gold-edged foot)
	for k in 3:
		b.group()
		b.paint(Color(1, 1, 1), P_LAME)
		var rows := []
		var uvs := []
		for i in 4:
			var t := lerpf(1.0 - k / 3.0, 1.0 - (k + 1) / 3.0 - 0.04, float(i) / 3.0)
			var row := []
			var uvr := []
			for j in 36:
				var p := _gorget_pt(TAU * j / 36.0 - PI * 0.5, clampf(t, 0.0, 1.0))
				var zc := M.neck_zc(p.y)
				row.append(p + Vector3(p.x, 0.0, p.z - zc).normalized() * 0.0035 * k)
				uvr.append(Vector2(float(j) / 36.0, float(i) / 3.0))
			rows.append(row)
			uvs.append(uvr)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true, uvs)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var path := []
	for j in 36:
		path.append(_gorget_pt(TAU * j / 36.0 - PI * 0.5, 1.0))
	H.loop_tube(b, path, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), 6, 0.0048)


# The gem at the winged sword's cross on his chest (the sword itself is inlaid: SHADER's chest_sigil).
const SIGIL_Y := 1.69
static func _chest_gem(b) -> void:
	var a := PI * 0.5
	var n := M.torso_normal(SIGIL_Y, a, 1.0)
	var c := M.torso_out(SIGIL_Y, a, _cuirass_d(SIGIL_Y, a) + 0.001, 1.0)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	H.boss(b, c, n, 0.019, 0.0075, 16)
	b.group()
	b.paint(Color(1, 1, 1), P_GEM)
	H.boss(b, c + n * 0.0055, n, 0.0115, 0.0065, 14)


# ---- the baldric (Dec 14): what holds the scabbard to him. A strap comes out from under his gorget at the right
# shoulder, runs down across his chest above the sigil's wings to under his left arm, round his side and across his
# back to the scabbard's lower band; a second strap goes from the same shoulder down his back to its upper band (the
# chape rides the belt in a frog: _sword_mesh). On the body, skinned as the cuirass is.
static func _strap_d(y: float, a: float) -> float:
	var top := _cuirass_top(a)
	return maxf(_cuirass_d(y, a) + 0.0055, 0.03 * smoothstep(top - 0.028, top - 0.004, y))


# Control points [a, y] round the torso -> dense surface points and their outward normals.
static func _strap_path(ctrl: Array) -> Array:
	var cp := []
	for c: Array in ctrl:
		cp.append(Vector3(float(c[0]), float(c[1]), 0.0))
	var pts := []
	var ns := []
	for q: Vector3 in K.spline(cp, (ctrl.size() - 1) * 4):
		pts.append(M.torso_out(q.y, q.x, _strap_d(q.y, q.x), 1.0))
		ns.append(M.torso_normal(q.y, q.x, 1.0))
	return [pts, ns]


# A strap along points (its underside on them), w its half width, th its thickness: a box section, UV2.x metres along.
static func _ribbon(b, pts: Array, ns: Array, w: float, th: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_STRAP)
	var rings := []
	var u2 := []
	var along := 0.0
	for i in pts.size():
		var p: Vector3 = pts[i]
		if i > 0:
			along += p.distance_to(pts[i - 1])
		var t: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var n: Vector3 = ns[i]
		n = (n - t * n.dot(t)).normalized()
		var s := t.cross(n).normalized()
		rings.append([p + s * w + n * th, p - s * w + n * th, p - s * w - n * 0.0006, p + s * w - n * 0.0006])
		u2.append(Vector2(along, 0.0))
	b.tube(rings, true, u2)


static func _baldric(b) -> void:
	b.use(M.rule())
	var ax := _sw_axis()
	var sd: Vector3 = ax[1]
	var fl: Vector3 = ax[2]
	var back := Vector3(0, 0, -1)
	# across his chest and round under his left arm to the lower band
	var fr := [[M.front_a(1.862, -0.106), 1.862], [M.front_a(1.83, -0.062), 1.83], [M.front_a(1.796, 0.0), 1.796],
			[M.front_a(1.768, 0.07), 1.768], [M.front_a(1.725, 0.125), 1.725], [0.45, 1.668], [0.0, 1.638], [-0.45, 1.618],
			[-M.front_a(1.61, 0.11), 1.61], [-M.front_a(1.612, 0.085), 1.612]]
	var pr := _strap_path(fr)
	var lo: float = SC_BANDS[1]
	var end := _sw_at(lo) + sd * (_sc_w(lo) + 0.001) + fl * 0.0
	(pr[0] as Array).append(end)
	(pr[1] as Array).append(back)
	_ribbon(b, pr[0], pr[1], 0.016, 0.0042)
	# down his back from the shoulder to the upper band
	var bk := [[-M.front_a(1.862, -0.106), 1.862], [-M.front_a(1.852, -0.1), 1.852]]
	var pb := _strap_path(bk)
	var hi: float = SC_BANDS[0]
	var top := _sw_at(hi) - sd * (_sc_w(hi) + 0.001)
	var a0: Vector3 = (pb[0] as Array)[-1]
	(pb[0] as Array).append(a0.lerp(top, 0.5) + back * 0.004)
	(pb[1] as Array).append(back)
	(pb[0] as Array).append(top)
	(pb[1] as Array).append(back)
	_ribbon(b, pb[0], pb[1], 0.016, 0.0042)
	# where each strap takes the band: a gold ring
	for e: Array in [[end, 1.0], [top, -1.0]]:
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		var c: Vector3 = e[0]
		var rim := []
		for k in 10:
			var a := TAU * k / 10.0
			rim.append(c + (sd * float(e[1]) * cos(a) * 0.4 + Vector3.UP * sin(a) + Vector3.ZERO) * 0.012 + fl * 0.0)
		H.loop_tube(b, rim, func(p: Vector3) -> Vector3: return p - c, 5, 0.0022)


# ---- the pauldrons: a high domed cap ridged down its top, three lames stepping down the arm under it ----
# (MF's rule: they roll over as the arm comes down; on the arm's chart, phi 0 the top, +-PI/2 front and back)
const CAP_X0 := 0.135
const CAP_X1 := 0.37
const CAP_PHI := 2.15
static func _cap_d(x: float, phi: float) -> float:
	var s := clampf((x - CAP_X0) / (CAP_X1 - CAP_X0), 0.0, 1.0)
	var dome := pow(sin(PI * (0.08 + 0.84 * s)), 0.6)
	return 0.034 + 0.034 * dome * (1.0 - 0.32 * pow(absf(phi) / CAP_PHI, 2.0)) + 0.004 * g(phi, 0.16) * smoothstep(0.0, 0.25, s)


const LAMES := [[0.338, 0.41, 1.95, 0.046], [0.39, 0.46, 1.85, 0.039], [0.44, 0.51, 1.75, 0.032]]


static func _pauldron(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_LAME)     # (COLOR.a 0.5: a band of glowing runes round the dome)
	var nx := 14
	var nphi := 22
	var rows := []
	var uvs := []
	for i in nx:
		var x := lerpf(CAP_X0, CAP_X1, float(i) / (nx - 1))
		var row := []
		var uvr := []
		for j in nphi:
			var phi := lerpf(-CAP_PHI, CAP_PHI, float(j) / (nphi - 1))
			row.append(M.arm_point(side, x, phi, _cap_d(x, phi)))
			# (UV.y: 0 inside, 1 only at the cap's rim, which the shader gilds)
			var e := maxf(float(i) / (nx - 1), absf(phi) / CAP_PHI)
			uvr.append(Vector2(float(j) / (nphi - 1), 0.2 + 0.5 * pow(e, 10.0)))
		rows.append(row)
		uvs.append(uvr)
	var jc := Vector3(M.JOINT.x * side, M.JOINT.y - 0.03, 0.0)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - jc, false, uvs)
	# the rolled gold rim round its front, outer end and back
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var path := []
	for k in 12:
		var x := lerpf(CAP_X0 + 0.02, CAP_X1, float(k) / 11.0)
		path.append(M.arm_point(side, x, -CAP_PHI, _cap_d(x, -CAP_PHI) + 0.001))
	for k in range(1, 19):
		var phi := lerpf(-CAP_PHI, CAP_PHI, float(k) / 18.0)
		path.append(M.arm_point(side, CAP_X1, phi, _cap_d(CAP_X1, phi) + 0.001))
	for k in range(1, 12):
		var x := lerpf(CAP_X1, CAP_X0 + 0.02, float(k) / 11.0)
		path.append(M.arm_point(side, x, CAP_PHI, _cap_d(x, CAP_PHI) + 0.001))
	b.round_tube(path, Vector3.UP, 6, func(_t: float) -> float: return 0.0068)
	# the ridge down its top, gold
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var ridge := []
	for k in 12:
		var x := lerpf(CAP_X0 + 0.035, CAP_X1 - 0.012, float(k) / 11.0)
		ridge.append(M.arm_point(side, x, 0.0, _cap_d(x, 0.0) + 0.001))
	b.round_tube(ridge, Vector3(0, 0, 1), 6, func(t: float) -> float: return 0.0055 * (1.0 - 0.3 * absf(t * 2.0 - 1.0)))
	# rivets along the cap's front and back edges
	for e: float in [-1.0, 1.0]:
		for k in 2:
			var x := lerpf(0.21, 0.32, k / 1.0)
			var phi := e * (CAP_PHI - 0.22)
			var c := M.arm_point(side, x, phi, _cap_d(x, phi))
			b.group()
			b.paint(Color(1, 1, 1), P_GOLD)
			H.boss(b, c, (c - M.arm_center(side, x)).normalized(), 0.0065, 0.0035, 8)
	# the lames under it, each tucked under the one above
	for l: Array in LAMES:
		b.group()
		b.paint(Color(1, 1, 1), P_LAME)
		var lrows := []
		var luvs := []
		var x0: float = l[0]
		var x1: float = l[1]
		var pm: float = l[2]
		var d0: float = l[3]
		for i in 6:
			var t := float(i) / 5.0
			var x := lerpf(x0, x1, t)
			var row := []
			var uvr := []
			for j in 22:
				var s := float(j) / 21.0
				var phi := lerpf(-pm, pm, s)
				var d := d0 + 0.004 * sin(PI * t) - 0.006 * pow(absf(s * 2.0 - 1.0), 4.0) - 0.002 * t
				row.append(M.arm_point(side, x, phi, d))
				uvr.append(Vector2(s, t))
			lrows.append(row)
			luvs.append(uvr)
		var lc := Vector3((x0 + x1) * 0.5 * side, M.ARM_Y, 0.0)
		b.grid(lrows, func(p: Vector3) -> Vector3: return Vector3(0, p.y - lc.y, p.z - lc.z), false, luvs)
	# (Dec 14) three spikes along the cap's ridge, raking out over the arm, the middle one the longest
	for e: Array in [[0.19, 0.05], [0.25, 0.066], [0.31, 0.052]]:
		var x: float = e[0]
		var c := M.arm_point(side, x, 0.0, _cap_d(x, 0.0) - 0.002)
		var n := (c - M.arm_center(side, x)).normalized()
		var dir := (n + Vector3(side * 0.55, 0.0, 0.0)).normalized()
		var l: float = e[1]
		b.group()
		b.paint(Color(1, 1, 1), P_PLATE)
		b.round_tube([c - dir * 0.004, c + dir * l * 0.45, c + dir * l], Vector3(0, 0, 1), 6,
				func(t: float) -> float: return lerpf(0.0125, 0.0007, pow(t, 0.75)))


# The arm's plates: a rerebrace under the lames, a big couter, a chunky vambrace with gold bands and a gold ridge.
static func _arm_plates(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_PLATE)
	var rows := []
	for i in 9:
		var x := lerpf(0.47, 0.575, float(i) / 8.0)
		var row := []
		for j in 20:
			row.append(M.arm_point(side, x, TAU * j / 20.0, 0.0085))
		rows.append(row)
	b.tube(rows, false)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	_band(b, side, 0.565, 0.587, 0.0118)
	# the vambrace: closed round the forearm, thickest in its middle (COLOR.a 0.5: glowing runes down its sides)
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_PLATE)
	rows = []
	for i in 12:
		var t := float(i) / 11.0
		var x := lerpf(0.685, 0.915, t)
		var row := []
		for j in 20:
			row.append(M.arm_point(side, x, TAU * j / 20.0, 0.0105 + 0.0035 * sin(PI * t)))
		rows.append(row)
	b.tube(rows, false)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	_band(b, side, 0.68, 0.704, 0.0138)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	_band(b, side, 0.895, 0.918, 0.0135)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var ridge := []
	for k in 10:
		var t := lerpf(0.06, 0.94, k / 9.0)
		ridge.append(M.arm_point(side, lerpf(0.685, 0.915, t), 0.0, 0.0125 + 0.0035 * sin(PI * t)))
	b.round_tube(ridge, Vector3(0, 0, 1), 6, func(t: float) -> float: return 0.004 * (1.0 - 0.3 * absf(t * 2.0 - 1.0)))
	# the couter: a big round cup on the point of the elbow, gold-edged, a fan out to the side
	b.group()
	b.paint(Color(1, 1, 1), P_LAME)
	rows = []
	var uvs := []
	for i in 9:
		var t := float(i) / 8.0
		var x := lerpf(M.ELBOW_X - 0.075, M.ELBOW_X + 0.07, t)
		var row := []
		var uvr := []
		for j in 13:
			var s := float(j) / 12.0
			var phi := -PI * 0.5 + lerpf(-1.45, 1.45, s)
			var e := maxf(absf(t * 2.0 - 1.0), absf(s * 2.0 - 1.0))
			row.append(M.arm_point(side, x, phi, 0.013 + 0.02 * (1.0 - e * e)))
			uvr.append(Vector2(s, 0.15 + 0.85 * pow(e, 6.0)))
		rows.append(row)
		uvs.append(uvr)
	var ec := Vector3(M.ELBOW_X * side, M.ARM_Y, 0.04)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - ec, false, uvs)
	var cc := M.arm_point(side, M.ELBOW_X, -PI * 0.5, 0.033)
	var cn := (cc - M.arm_center(side, M.ELBOW_X)).normalized()
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	H.boss(b, cc, cn, 0.015, 0.0065, 12)


# ---------------- the tabard (front and back, on the Knight's tabard and cape helpers) ----------------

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
const TAB_HEM := 0.6           # its middle (a square hem, its corners a touch lower, a notch in the middle)
const TAB_COLS := 15
const TAB_ROWS := 30


static func _tab_hem(u: float) -> float:
	return TAB_HEM - 0.018 * pow(absf(u), 3.0) + 0.045 * maxf(0.0, 1.0 - absf(u) / 0.16)


static func _tabard_mesh() -> ArrayMesh:
	if _cache.has("tabard"):
		return _cache["tabard"]
	var b := K.Bag.new()
	b.use(_flap_w)
	b.group()
	b.paint(Color(1, 1, 1), P_CLOTH)
	var rows := []
	var uvs := []
	var uv2s := []
	for i in TAB_ROWS:
		var v := float(i) / (TAB_ROWS - 1)
		var row := []
		var uvr := []
		var u2r := []
		for j in TAB_COLS:
			var u := -1.0 + 2.0 * j / (TAB_COLS - 1)
			var hem := _tab_hem(u)
			var y := lerpf(TAB_TOP, hem, v)
			var w := lerpf(0.108, 0.136, smoothstep(1.27, 0.8, y))
			var x := u * w
			var on := M.torso_out(y, M.front_a(y, x), 0.062 + 0.005 * smoothstep(1.2, 1.08, y), 1.0)
			var z_free := M.torso_out(1.075, M.front_a(1.075, 0.0), 0.068, 1.0).z - 0.012 * u * u
			z_free += 0.004 * sin(u * PI * 2.0 + 0.7) * smoothstep(1.0, 0.7, y)
			row.append(on.lerp(Vector3(x, y, z_free), smoothstep(1.1, 1.02, y)))
			uvr.append(Vector2(u, TAB_TOP - y))
			u2r.append(Vector2(y - hem, K.hash1(j * 1.7 + 3.0)))
		rows.append(row)
		uvs.append(uvr)
		uv2s.append(u2r)
	b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1), false, uvs, uv2s)
	b.use(_back_w)
	b.group()
	b.paint(Color(1, 1, 1), P_CLOTH)
	rows = []
	uvs = []
	uv2s = []
	var z_seat := M.torso_out(1.075, -PI * 0.5, 0.064, 1.0).z
	for i in TAB_ROWS:
		var v := float(i) / (TAB_ROWS - 1)
		var row := []
		var uvr := []
		var u2r := []
		for j in TAB_COLS:
			var u := -1.0 + 2.0 * j / (TAB_COLS - 1)
			var hem := _tab_hem(-u) + 0.02
			var y := lerpf(TAB_TOP, hem, v)
			# (Dec 14: wider over his seat, which showed either side of the old 0.144: it flares from under the belt to
			# past the buttocks' outsides by y 0.98 and hangs that wide)
			var w := lerpf(0.13, 0.205, smoothstep(1.22, 0.98, y))
			var x := u * w
			var on := M.torso_out(y, -M.front_a(y, x), 0.064 + 0.005 * smoothstep(1.2, 1.08, y), 1.0)
			var z_free := minf(z_seat, Sway.cape_z(y) + 0.004) + 0.014 * u * u
			z_free -= 0.004 * sin(u * PI * 2.0 + 1.9) * smoothstep(1.0, 0.7, y)
			row.append(on.lerp(Vector3(x, y, z_free), smoothstep(1.12, 1.04, y)))
			uvr.append(Vector2(-u, TAB_TOP - y))
			u2r.append(Vector2(y - hem, K.hash1(j * 2.3 + 7.0)))
		rows.append(row)
		uvs.append(uvr)
		uv2s.append(u2r)
	b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3(0, 0, -1), false, uvs, uv2s)
	# a gold rod across each panel's top, the cloth hanging from it under the belt
	b.use(M.rule())
	for back: float in [1.0, -1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		var rod := []
		for k in 9:
			var x := lerpf(-0.12, 0.12, k / 8.0) * (1.0 if back > 0.0 else 1.1)
			rod.append(M.torso_out(TAB_TOP + 0.004, M.front_a(TAB_TOP, x) * back, 0.068, 1.0))
		b.round_tube(rod, Vector3.UP, 6, func(t: float) -> float: return 0.0054 + 0.0025 * smoothstep(0.85, 1.0, absf(t * 2.0 - 1.0)))
	_cache["tabard"] = b.commit()
	return _cache["tabard"]


# ---------------- legs ----------------

static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_QUILT)
		M.leg_tube(b, side, M.LEG_TOP, 0.56, 0.0, 14, true)
		_cuisse(b, side)
		_tassets(b, side)
		_greave(b, side)
		_sabaton(b, side)
		_knee_cop(b, side)
	_cache["legs"] = b.commit()
	return _cache["legs"]


static func _cuisse_d(y: float, a: float) -> float:
	var t := clampf((1.075 - y) / 0.33, 0.0, 1.0)
	return 0.012 + 0.006 * g(a - 0.35, 0.75) * sin(PI * minf(t * 1.2, 1.0)) + 0.0028 * g(a - 0.3, 0.09)


static func _cuisse(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_LAME)
	var rows := []
	var uvs := []
	for i in 13:
		var t := float(i) / 12.0
		var y := lerpf(1.06, 0.745, t)
		var row := []
		var uvr := []
		for j in 19:
			var s := float(j) / 18.0
			var a := lerpf(-1.5, 2.2, s)
			var roll := 0.003 * g(t, 0.06) + 0.002 * g(t - 1.0, 0.06)
			row.append(M.leg_point(side, y, a, _cuisse_d(y, a) + roll - 0.003 * pow(absf(s * 2.0 - 1.0), 6.0)))
			uvr.append(Vector2(s, 0.15 + 0.5 * pow(maxf(absf(s * 2.0 - 1.0), g(t, 0.08)), 8.0)))
		rows.append(row)
		uvs.append(uvr)
	var lc := M.leg_center(side, 0.9)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - lc.x, 0.0, p.z - lc.z), false, uvs)
	_lame(b, side, 0.762, 0.7, -1.35, 2.0, 0.02, 0.004)


# Tassets: three broad lames hanging over the front and outside of each thigh from under the fauld, the upper over the
# lower, each gold-edged along its foot.
static func _tassets(b, side: float) -> void:
	var spans := [[1.12, 1.04, 0.044], [1.065, 0.985, 0.038], [1.01, 0.925, 0.032]]
	for k in spans.size():
		var e: Array = spans[k]
		b.group()
		b.paint(Color(1, 1, 1), P_LAME)
		var rows := []
		var uvs := []
		for i in 5:
			var t := float(i) / 4.0
			var y := lerpf(float(e[0]), float(e[1]), t)
			var row := []
			var uvr := []
			for j in 13:
				var s := float(j) / 12.0
				var a := lerpf(-0.15, 2.05, s)
				var d := float(e[2]) + 0.004 * sin(PI * t) - 0.004 * pow(absf(s * 2.0 - 1.0), 5.0) + 0.006 * t
				row.append(M.leg_point(side, y, a, _cuisse_d(y, a) + d))
				uvr.append(Vector2(s, 0.1 + 0.9 * maxf(t, pow(absf(s * 2.0 - 1.0), 12.0))))
			rows.append(row)
			uvs.append(uvr)
		var c := M.leg_center(side, (float(e[0]) + float(e[1])) * 0.5)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - c.x, 0.0, p.z - c.z), false, uvs)


static func _lame(b, side: float, y0: float, y1: float, a0: float, a1: float, d: float, bulge: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_LAME)
	var rows := []
	var uvs := []
	for i in 5:
		var t := float(i) / 4.0
		var y := lerpf(y0, y1, t)
		var row := []
		var uvr := []
		for j in 17:
			var s := float(j) / 16.0
			var a := lerpf(a0, a1, s)
			row.append(M.leg_point(side, y, a, d + bulge * sin(PI * t) * g(a - 0.2, 0.9) - 0.003 * pow(absf(s * 2.0 - 1.0), 6.0)))
			uvr.append(Vector2(s, t))
		rows.append(row)
		uvs.append(uvr)
	var c := M.leg_center(side, (y0 + y1) * 0.5)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x - c.x, 0.0, p.z - c.z), false, uvs)


static func _greave_d(y: float, a: float) -> float:
	var keel := 0.007 * g(wrapf(a, -PI, PI), 0.28)
	return 0.0135 + 0.0035 * g(y - 0.19, 0.05) + keel + 0.0065 * smoothstep(0.17, 0.115, y)


static func _greave(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_PLATE)
	var rows := []
	for y: float in M.leg_ys(0.6, 0.115):
		var row := []
		for j in 18:
			var a := TAU * j / 18.0
			row.append(M.leg_point(side, y, a, _greave_d(y, a)))
		rows.append(row)
	b.tube(rows, false)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var ridge := []
	for k in 14:
		var y := lerpf(0.575, 0.15, k / 13.0)
		ridge.append(M.leg_point(side, y, 0.0, _greave_d(y, 0.0) + 0.001))
	b.round_tube(ridge, Vector3(side, 0, 0), 6, func(t: float) -> float: return 0.0034 * (1.0 - 0.35 * t))
	for e: Array in [[0.578, 0.6], [0.113, 0.13]]:
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		var brows := []
		var buvs := []
		var prof := [[0.0, -0.002], [0.15, 0.0024], [0.85, 0.0024], [1.0, -0.002]]
		for k in prof.size():
			var y := lerpf(float(e[1]), float(e[0]), prof[k][0])
			var row := []
			var uvr := []
			for j in 18:
				var a := TAU * j / 18.0
				row.append(M.leg_point(side, y, a, _greave_d(y, a) + float(prof[k][1])))
				uvr.append(Vector2(float(j) / 18.0, float(k) / 3.0))
			brows.append(row)
			buvs.append(uvr)
		var bc := M.leg_center(side, (float(e[0]) + float(e[1])) * 0.5)
		b.grid(brows, func(p: Vector3) -> Vector3: return Vector3(p.x - bc.x, 0.0, p.z - bc.z), true, buvs)


static func _sabaton(b, side: float) -> void:
	var x := M.HIP_X * side
	var path := K.spline([Vector3(x, 0.056, -0.108), Vector3(x, 0.064, -0.042), Vector3(x, 0.052, 0.06), Vector3(x, 0.037, 0.145),
			Vector3(x, 0.029, 0.2)], 40)
	var n := path.size() - 1
	var parts := [[0, 17, 0.017, P_SABATON], [16, 22, 0.0185, P_LAME], [21, 27, 0.017, P_LAME], [26, 32, 0.0155, P_LAME],
			[31, 40, 0.0145, P_GOLD]]
	for e: Array in parts:
		var i0: int = e[0]
		var i1: int = e[1]
		var d: float = e[2]
		b.group()
		b.paint(Color(1, 1, 1), float(e[3]))
		var sub := path.slice(i0, i1 + 1)
		var m := sub.size() - 1
		b.sweep(sub, Vector3.UP, 12, func(i: int, j: int) -> Vector2:
			var t := float(i0 + i * (i1 - i0) / float(m)) / n
			var w := 0.038 + 0.008 * sin(PI * clampf(t * 1.25 - 0.1, 0.0, 1.0)) - 0.018 * smoothstep(0.8, 1.0, t) + d
			var h := lerpf(0.056, 0.025, smoothstep(0.2, 1.0, t)) * lerpf(0.7, 1.0, sqrt(smoothstep(0.0, 0.16, t))) + d
			var lift := 1.0 + 0.06 * (1.0 - float(i) / m)
			var a := TAU * j / 12.0
			var yy := sin(a) * h * lift
			yy = maxf(yy, -((sub[i] as Vector3).y - 0.003))
			var round_end := (1.0 - 0.3 * smoothstep(0.9, 1.0, t)) * lerpf(0.55, 1.0, sqrt(smoothstep(0.0, 0.16, t)))
			return Vector2(cos(a) * w * round_end * lift, yy), true)


# The poleyn: a big steel knee cop, gold-rimmed, a gold boss on its point and a round fan on its outside; a lame below it.
static func _knee_cop(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1), P_LAME)
	var rows := []
	var uvs := []
	for i in 10:
		var t := float(i) / 9.0
		var y := lerpf(0.722, 0.54, t)
		var row := []
		var uvr := []
		for j in 15:
			var s := float(j) / 14.0
			var a := lerpf(-1.5, 1.5, s)
			var e := maxf(absf(t * 2.0 - 1.0) * 0.9, absf(s * 2.0 - 1.0))
			var d := 0.024 + 0.017 * (1.0 - e * e) + 0.005 * g(t - 0.5, 0.07) * g(a, 0.9)
			row.append(M.leg_point(side, y, a, d))
			uvr.append(Vector2(s, 0.15 + 0.85 * pow(e, 3.5)))
		rows.append(row)
		uvs.append(uvr)
	var c := M.leg_center(side, 0.63) - Vector3(0, 0, 0.03)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, false, uvs)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var kc := M.leg_point(side, 0.632, 0.0, 0.045)
	H.boss(b, kc, (kc - M.leg_center(side, 0.632)).normalized(), 0.017, 0.008)
	_lame(b, side, 0.556, 0.52, -1.2, 1.2, 0.021, 0.002)
	# the side fan: a round, gold-rimmed steel disc standing off the outside of the knee
	var fa := 1.42
	var fc := M.leg_point(side, 0.635, fa, 0.03)
	var fn := (fc - M.leg_center(side, 0.635)).normalized()
	b.group()
	b.paint(Color(1, 1, 1), P_PLATE)
	H.boss(b, fc, fn, 0.034, 0.009, 18)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var up := Vector3.UP
	var rt := fn.cross(up).normalized()
	var rim := []
	for k in 16:
		var a := TAU * k / 16.0
		rim.append(fc + (rt * cos(a) + up * sin(a)) * 0.0335 + fn * 0.0012)
	H.loop_tube(b, rim, func(p: Vector3) -> Vector3: return p - fc, 6, 0.0036)


# ---------------- the greatsword, sheathed on his back, and the war-axe crossed over it (rigid on the chest) ----------------
# (Dec 14, Ted: "The Doom Herald's sword is floating above his back. It should be attached. Possibly sheathed.") The
# scabbard lies against his back plate, its flat to him: the hilt over his right shoulder, the chape at his left hip,
# riding the belt in a gold frog. It crosses his spine right between his wings' roots (at y 1.71, x 0): the roots'
# edge tubes start at |x| 0.059 there, and below them the feathers hang behind z -0.172, so everything that goes down
# past the roots stays inside that gap or in front of it. A baldric holds it (the straps are in the armour mesh, on the
# body: _baldric). The war-axe crosses it the other way, behind it at the same point, lashed to it there: its head over
# his left shoulder, the blade turned out over the shoulder, kept small and low enough that the wing's leading edge
# (x 0.34 there) stays clear; its butt ends just below the crossing, still inside the gap between the wings.
const SW_TOP := Vector3(-0.142, 2.2, -0.158)    # the pommel's middle
const SW_BOT := Vector3(0.128, 1.27, -0.148)    # the chape's tip
const SW_GUARD := 0.253        # (along it, 0 the pommel .. 1 the tip)
const SC_TOP := 0.272          # the scabbard's throat
const SC_BANDS := [0.36, 0.64]  # gold bands with rings, where the baldric's straps take hold
const SC_CHAPE := 0.87


static func _sw_axis() -> Array:
	var d := (SW_BOT - SW_TOP).normalized()
	var flat := Vector3(0, 0, -1)
	var side := d.cross(flat).normalized()
	flat = side.cross(d).normalized()
	return [d, side, flat]


static func _sw_at(s: float) -> Vector3:
	return SW_TOP.lerp(SW_BOT, s)


# The scabbard's half width and half thickness at s (its flat to his back), before the chape rounds it off.
static func _sc_w(s: float) -> float:
	return lerpf(0.035, 0.027, smoothstep(SC_TOP, 1.0, s))


static func _sc_t(s: float) -> float:
	return lerpf(0.0105, 0.0085, smoothstep(SC_TOP, 1.0, s))


# One ring of the scabbard's section (a flattened eight-sided lens), `grow` out from the leather.
static func _sc_ring(s: float, w: float, t: float, grow: float) -> Array:
	var ax := _sw_axis()
	var sd: Vector3 = ax[1]
	var fl: Vector3 = ax[2]
	var c := _sw_at(s)
	var r := []
	for k in 8:
		var a := TAU * k / 8.0
		r.append(c + sd * cos(a) * (w + grow) + fl * sin(a) * (t + grow))
	return r


static func _sword_mesh() -> ArrayMesh:
	if _cache.has("sword"):
		return _cache["sword"]
	var b := K.Bag.new()
	b.use(["chest"])
	var ax := _sw_axis()
	var d: Vector3 = ax[0]
	var sd: Vector3 = ax[1]
	var fl: Vector3 = ax[2]
	var slen := SW_TOP.distance_to(SW_BOT)
	# the pommel: a gold ball, flattened across, a gem set in its back
	var pc := _sw_at(0.012)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	b.blob(pc, 5, 8, func(v: Vector3) -> Vector3:
		return sd * v.x * 0.026 + d * v.y * 0.021 + fl * v.z * 0.016)
	b.group()
	b.paint(Color(1, 1, 1), P_GEM)
	H.boss(b, pc + fl * 0.013, fl, 0.0095, 0.005, 10)
	# the grip: long enough for two hands, wrapped leather (UV.y along it, for the wrap's spiral)
	b.group()
	b.paint(Color(1, 1, 1), P_GRIP)
	var grip := [_sw_at(0.028), _sw_at(0.13), _sw_at(SW_GUARD - 0.008)]
	b.round_tube(grip, fl, 8, func(t: float) -> float: return 0.0125 + 0.0018 * sin(PI * t))
	# the guard: a central block and two quillons sweeping out and down toward the point like a pair of wings, gold
	var gc := _sw_at(SW_GUARD)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	b.blob(gc, 4, 8, func(v: Vector3) -> Vector3:
		return sd * v.x * 0.04 + d * v.y * 0.02 + fl * v.z * 0.02)
	for e: float in [-1.0, 1.0]:
		var q := [gc + sd * e * 0.02, gc + sd * e * 0.065 + d * 0.002, gc + sd * e * 0.105 - d * 0.014, gc + sd * e * 0.128 - d * 0.04,
				gc + sd * e * 0.12 - d * 0.058]
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		b.round_tube(K.spline(q, 9), fl, 6, func(t: float) -> float: return lerpf(0.0115, 0.006, t))
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		b.blob(q[4], 3, 6, func(v: Vector3) -> Vector3: return v * 0.009)
	b.group()
	b.paint(Color(1, 1, 1), P_GEM)
	H.boss(b, gc + fl * 0.019, fl, 0.0105, 0.006, 10)
	# the scabbard: black leather over wood, glowing runes down its back, a gold locket at its throat, two gold bands
	# where the baldric takes hold, a long gold chape
	b.group()
	b.paint(Color(1, 1, 1), P_SCAB)
	var rings := []
	var u2 := []
	var ss := [SC_TOP + 0.02, 0.33, 0.45, 0.55, 0.7, 0.8, SC_CHAPE + 0.012]
	for s: float in ss:
		rings.append(_sc_ring(s, _sc_w(s), _sc_t(s), 0.0))
		u2.append(Vector2((s - SC_TOP) * slen, 0.0))
	b.tube(rings, false, u2)
	# the locket: a gold sleeve over the throat, a lip round its mouth
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	rings = []
	for e: Array in [[SC_TOP, 0.0012], [SC_TOP + 0.004, 0.0028], [SC_TOP + 0.01, 0.0018], [SC_TOP + 0.042, 0.0016], [SC_TOP + 0.046, 0.0003]]:
		var s: float = e[0]
		rings.append(_sc_ring(s, _sc_w(s), _sc_t(s), float(e[1])))
	b.tube(rings, true)
	for s0: float in SC_BANDS:
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		rings = []
		for e: Array in [[s0 - 0.011, 0.0003], [s0 - 0.008, 0.0021], [s0 + 0.008, 0.0021], [s0 + 0.011, 0.0003]]:
			var s: float = e[0]
			rings.append(_sc_ring(s, _sc_w(s), _sc_t(s), float(e[1])))
		b.tube(rings, false)
	# the chape: gold, rounding to a blunt point, a ridge down each flat
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	rings = []
	for e: Array in [[SC_CHAPE, 0.0003], [SC_CHAPE + 0.006, 0.0018], [0.92, 0.0016], [0.955, 0.0014], [0.98, 0.0012], [0.995, 0.0008]]:
		var s: float = e[0]
		var k := sqrt(maxf(1.0 - pow(maxf(s - 0.9, 0.0) / 0.1, 2.0), 0.0))
		rings.append(_sc_ring(s, _sc_w(s) * maxf(k, 0.12), _sc_t(s) * maxf(sqrt(k), 0.3), float(e[1])))
	b.tube(rings, true)
	# the frog: a leather loop round the chape and a tab down to the back of his belt
	var fs := 0.95
	var fk := sqrt(1.0 - pow((fs - 0.9) / 0.1, 2.0))
	b.group()
	b.paint(Color(1, 1, 1), P_STRAP)
	rings = []
	for e: Array in [[fs - 0.014, 0.0012], [fs - 0.011, 0.0042], [fs + 0.011, 0.0042], [fs + 0.014, 0.0012]]:
		var s: float = e[0]
		rings.append(_sc_ring(s, _sc_w(s) * fk, _sc_t(s) * sqrt(fk), float(e[1])))
	b.tube(rings, false)
	var fc := _sw_at(fs)
	var f0 := fc - fl * (_sc_t(fs) * sqrt(fk) + 0.002)
	var f1 := M.torso_out(fc.y - 0.012, -M.front_a(fc.y - 0.012, fc.x), 0.036, 1.0)
	b.group()
	b.paint(Color(1, 1, 1), P_STRAP)
	b.sweep([f0, f0.lerp(f1, 0.5), f1], d, 4, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / 4.0 + PI * 0.25
		return Vector2(cos(a) * 0.017, sin(a) * 0.012), true)
	_cache["sword"] = b.commit_rigid()
	return _cache["sword"]


# The war-axe: a dark ash haft bound in gold, a leather grip at its butt; a bearded headsman's blade of blackened steel
# with a bright honed edge and a glowing rune etched in its face, a back spike, a gold socket and a spike on top.
const AX_TOP := Vector3(0.115, 2.16, -0.19)     # the head's middle on the haft
const AX_BOT := Vector3(-0.037, 1.65, -0.19)    # the butt
const AX_R := 0.0125


static func _ax_axis() -> Array:
	var d := (AX_TOP - AX_BOT).normalized()       # up the haft
	var flat := Vector3(0, 0, -1)
	var side := flat.cross(d).normalized()        # (in the back's plane, out over his left shoulder)
	if side.x < 0.0:
		side = -side
	flat = d.cross(side).normalized()
	if flat.z > 0.0:
		flat = -flat
	return [d, side, flat]


# The blade's outline in the axe's own plane: (along the haft from the head's middle, out from the haft).
static func _ax_edge(t: float) -> Vector2:
	var pts := [Vector3(0.1, 0.095, 0), Vector3(0.072, 0.134, 0), Vector3(0.017, 0.15, 0), Vector3(-0.043, 0.138, 0),
			Vector3(-0.092, 0.094, 0)]
	var sp := K.spline(pts, 40)
	var p: Vector3 = sp[clampi(int(round(t * 40.0)), 0, 40)]
	return Vector2(p.x, p.y)


static func _ax_inner(t: float) -> Vector2:
	var pts := [Vector3(0.053, 0.014, 0), Vector3(0.013, 0.014, 0), Vector3(-0.026, 0.015, 0), Vector3(-0.053, 0.043, 0)]
	var sp := K.spline(pts, 40)
	var p: Vector3 = sp[clampi(int(round(t * 40.0)), 0, 40)]
	return Vector2(p.x, p.y)


static func _axe_mesh() -> ArrayMesh:
	if _cache.has("axe"):
		return _cache["axe"]
	var b := K.Bag.new()
	b.use(["chest"])
	var ax := _ax_axis()
	var d: Vector3 = ax[0]
	var sd: Vector3 = ax[1]
	var fl: Vector3 = ax[2]
	var hl := AX_BOT.distance_to(AX_TOP)
	# the haft (UV2.x metres from the butt: the shader's grain and the grip's wrap)
	b.group()
	b.paint(Color(1, 1, 1), P_HAFT)
	var rings := []
	var u2 := []
	for k in 7:
		var t := float(k) / 6.0 * (hl + 0.05)
		var c := AX_BOT + d * t
		var r := AX_R * (1.0 + 0.08 * smoothstep(0.3, 0.0, t))
		var ring := []
		for j in 8:
			var a := TAU * j / 8.0
			ring.append(c + (sd * cos(a) + fl * sin(a)) * r)
		rings.append(ring)
		u2.append(Vector2(t, 0.0))
	b.tube(rings, false, u2)
	# gold: a cap and spike at the butt, two bands, the socket round the head
	for e: Array in [[0.0, 0.018, 0.0022], [0.2, 0.012, 0.0018], [hl - 0.16, 0.012, 0.0018], [hl - 0.075, 0.15, 0.0026]]:
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		var t0: float = e[0]
		var w: float = e[1]
		var g: float = e[2]
		var rr := []
		for q: Array in [[t0 - 0.002, 0.0002], [t0, g], [t0 + w, g], [t0 + w + 0.002, 0.0002]]:
			var c := AX_BOT + d * float(q[0])
			var ring := []
			for j in 8:
				var a := TAU * j / 8.0
				ring.append(c + (sd * cos(a) + fl * sin(a)) * (AX_R + float(q[1])))
			rr.append(ring)
		b.tube(rr, t0 < 0.01)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	b.round_tube([AX_BOT + d * 0.0, AX_BOT - d * 0.02, AX_BOT - d * 0.034], fl, 6, func(t: float) -> float: return lerpf(0.009, 0.0008, t))
	var top := AX_TOP + d * 0.075
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	b.round_tube([top - d * 0.004, top + d * 0.03, top + d * 0.058], fl, 6, func(t: float) -> float: return lerpf(0.011, 0.0008, pow(t, 0.8)))
	# the blade: a flat plate in the axe's plane, thick at the socket, thin to its honed edge (UV.y 0 socket .. 1 edge)
	b.group()
	b.paint(Color(1, 1, 1), P_AXE)
	var nt := 10
	var nw := 4
	var faces := []
	for face: float in [1.0, -1.0]:
		var ids := []
		for i in nt + 1:
			var t := float(i) / nt
			var ii := _ax_inner(t)
			var ee := _ax_edge(t)
			var row := []
			for j in nw + 1:
				var w := float(j) / nw
				var q := ii.lerp(ee, w)
				var th := 0.0068 * pow(1.0 - w, 0.7) + 0.0007
				var p := AX_TOP + d * q.x + sd * q.y + fl * th * face
				row.append(b.add(p, Vector2(t, w), Vector2(q.x, q.y)))
			ids.append(row)
		for i in nt:
			for j in nw:
				b.tri(ids[i][j], ids[i][j + 1], ids[i + 1][j + 1], fl * face)
				b.tri(ids[i][j], ids[i + 1][j + 1], ids[i + 1][j], fl * face)
		faces.append(ids)
	# (its rims: the edge, the top, the beard's inner side)
	var f0: Array = faces[0]
	var f1: Array = faces[1]
	for i in nt:
		var o := sd * 1.0
		b.tri(f0[i][nw], f1[i][nw], f1[i + 1][nw], o)
		b.tri(f0[i][nw], f1[i + 1][nw], f0[i + 1][nw], o)
	for e: int in [0, nt]:
		var o2 := d if e == 0 else -d
		for j in nw:
			b.tri(f0[e][j], f1[e][j], f1[e][j + 1], o2)
			b.tri(f0[e][j], f1[e][j + 1], f0[e][j + 1], o2)
	# the back spike: a four-sided point out the other side of the socket, in toward his head
	b.group()
	b.paint(Color(1, 1, 1), P_AXE)
	var sc := AX_TOP + d * 0.01 - sd * 0.016
	b.sweep([sc, sc - sd * 0.035 + d * 0.004, sc - sd * 0.068 + d * 0.012], d, 4, func(i: int, j: int) -> Vector2:
		var a := TAU * j / 4.0 + PI * 0.25
		var r: float = [0.014, 0.008, 0.0007][i]
		return Vector2(cos(a), sin(a)) * r, true)
	# the lashing: a leather tie round the haft where it crosses the scabbard, and a tab from it to the scabbard's back
	var tc := AX_BOT + d * ((1.71 - AX_BOT.y) / d.y)
	b.group()
	b.paint(Color(1, 1, 1), P_STRAP)
	var lr := []
	for q: Array in [[-0.016, 0.0003], [-0.013, 0.0024], [0.013, 0.0024], [0.016, 0.0003]]:
		var c := tc + d * float(q[0])
		var ring := []
		for j in 8:
			var a := TAU * j / 8.0
			ring.append(c + (sd * cos(a) + fl * sin(a)) * (AX_R + float(q[1])))
		lr.append(ring)
	b.tube(lr, false)
	var sw := _sw_axis()
	var sl := SW_TOP.distance_to(SW_BOT)
	var s_at := clampf((tc - SW_TOP).dot(sw[0]) / sl, 0.0, 1.0)
	var on_sc := _sw_at(s_at) + (sw[2] as Vector3) * (_sc_t(s_at) - 0.002)
	b.group()
	b.paint(Color(1, 1, 1), P_STRAP)
	var t0 := tc - fl * (AX_R - 0.002)
	b.sweep([t0, t0.lerp(on_sc, 0.5), on_sc], d, 4, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / 4.0 + PI * 0.25
		return Vector2(cos(a) * 0.016, sin(a) * 0.0045), false)
	_cache["axe"] = b.commit_rigid()
	return _cache["axe"]


# ---------------- wings: ivory, battle-worn (notched, scorched tips), gold edges; span sections ----------------

const WING_ROOT := Vector3(0.09, 1.71, -0.172)
const WING_SCALE := 1.4
const G_ELBOW := Vector2(0.2, 0.3)
const G_WRIST := Vector2(0.44, 0.63)
const G_HAND := Vector2(0.66, 0.58)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := K.material("herald_wing", WING_SHADER, {"white_col": Color("#f2efe7").linear_to_srgb(),
			"shade_col": Color("#c9c2b4").linear_to_srgb(), "under_col": Color("#ddd7cb").linear_to_srgb(),
			"soot_col": Color("#3a3330").linear_to_srgb(), "gold_col": Color(PALETTE["gold"]).linear_to_srgb(),
			"gold_light_col": Color(PALETTE["gold_light"]).linear_to_srgb()})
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
		return lerpf(-1.56, -1.34, t / T_WRIST)
	return lerpf(-1.36, -0.56, pow((t - T_WRIST) / (1.0 - T_WRIST), 0.95))


static func _sec(t: float) -> int:
	return 0 if t < 1.0 / 3.0 else (1 if t < T_WRIST else 2)


static func _thick(t: float) -> float:
	return 0.62 * lerpf(1.0, 0.5, smoothstep(0.5, 1.0, t))


static func _stagger(t: float, face: float) -> float:
	return (-0.006 + 0.008 * t) * face


# One feather: UV = (across -1..1, along 0..1), UV2 = (seed, length), COLOR.r = where along the wing, part = kind
# (0 primary, 1 secondary, 2 covert, 3 the leading edge).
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
	for i in 11:
		var s := float(i) / 10.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.4, -0.56, pow(s, 0.95))
		var len := lerpf(0.52, 0.86, s) - 0.07 * pow(s, 5.0)
		var z := (0.001 + 0.007 * s) * _thick(t)
		_vane(bags[2], side, root, Vector2(cos(a), sin(a)), len, 0.042, 0.5, z, 0, 0.0, K.hash1(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, 0.045 * len * _thick(t), 0.03, smoothstep(0.6, 1.0, s))
	for i in 21:
		var f := float(i) / 20.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := lerpf(0.54, 0.47, smoothstep(0.0, 0.6, f)) + 0.05 * smoothstep(0.75, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t)
		_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, 0.045, 0.78, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, 0.015)
	for face: float in [1.0, -1.0]:
		var rows := [
			["greater", 0.1, 0.21, 0.035, 21, 0.01, T_WRIST - 0.01, 0.013],
			["primary", 0.045, 0.2, 0.027, 10, T_WRIST + 0.005, 0.97, 0.016],
			["median", 0.068, 0.135, 0.031, 16, 0.0, T_WRIST - 0.02, 0.021],
			["lesser", 0.036, 0.088, 0.028, 14, 0.0, T_WRIST - 0.02, 0.029],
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
				var kind := 2.0 + (0.25 if (r[0] == "greater" or r[0] == "primary") and face > 0.0 else 0.0)
				_vane(bags[_sec(t)], side, root, Vector2(cos(a), sin(a)), len, float(r[3]), 0.9, z, 2, kind,
						K.hash1(i * 7.3 + float(r[1]) * 131.0 + face), t, US_COVERT, VS_COVERT, 0.008 * face, 0.002 * face)
		for i in 3:
			var t := T_WRIST + 0.01
			var a := -0.18 - 0.12 * i
			_vane(bags[2], side, _edge(t) + _edge_dn(t) * (0.006 + 0.006 * i), Vector2(cos(a), sin(a)), 0.078 - 0.012 * i, 0.015,
					0.6, (-0.05 * face - 0.002 * i * face) * _thick(t), 2, 2.0, K.hash1(i + 40.0 + face), t, US_COVERT, VS_COVERT,
					0.01 * face, 0.002 * face)
	_edge_tube(bags, side)
	var outs := []
	for bg in bags:
		outs.append(bg.commit_rigid())
	_cache[key] = outs
	return outs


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
				b.paint(Color(t, 0.0, 0.0, smoothstep(0.35, -0.35, sin(ph))), 3.0)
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
uniform vec3 white_col; uniform vec3 shade_col; uniform vec3 under_col; uniform vec3 soot_col;
uniform vec3 gold_col; uniform vec3 gold_light_col;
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
float vn(float x, float seed) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(h1(i * 0.37 + seed), h1((i + 1.0) * 0.37 + seed), f);
}

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	bool dorsal = FRONT_FACING;
	vec3 col = dorsal ? white_col : under_col;
	float gold = 0.0;
	if (kind > 2.9) {
		// the leading edge: small scalloped feathers, gold along its top
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(sp.x));
		col *= mix(0.95 + 0.06 * smoothstep(0.15, 0.5, sc), 0.98, scf);
		gold = vc.a * 0.55 * (1.0 - scf * 0.5);
	} else {
		float av = abs(v);
		if (kind < 1.5) {
			// flight feathers, battle-worn: a few torn notches in the vanes (one side, part way along), the tips
			// scorched dark with a ragged burn line, a glint of gold where the burn meets the white
			float worn = h1(seed * 13.1);
			if (worn > 0.45) {
				float un = 0.5 + 0.38 * h1(seed * 5.3);
				float sgn = h1(seed * 2.9) > 0.5 ? 1.0 : -1.0;
				float wn = 0.035 + 0.04 * h1(seed * 7.7);
				float depth = 0.45 + 0.4 * h1(seed * 3.1);
				float cut = depth * max(0.0, 1.0 - abs(u - un) / wn);
				if (v * sgn > 1.0 - cut) { discard; }
			}
			// (about half the feathers scorched, by different amounts: the others only smoke-stained at the tip)
			float hs = h1(seed * 17.0);
			float burn = 0.86 + 0.06 * vn(v * 6.0, seed * 3.0) - 0.08 * (kind < 0.5 ? 1.0 : 0.0) + 0.14 * hs;
			float sc = smoothstep(burn - 0.025, burn + 0.04, u) * (hs < 0.55 ? 0.9 : 0.35);
			col = mix(col, shade_col, smoothstep(0.6, 1.0, u) * 0.3);
			gold = 0.5 * exp(-pow(abs((u - burn + 0.03) / 0.018), 2.0)) * step(hs, 0.55);
			col = mix(col, soot_col * (0.9 + 0.35 * h1(seed * 9.0)), sc);
		} else {
			// coverts: gilded round their edges, the greater coverts more
			float e = max(av, smoothstep(0.55, 1.0, u));
			gold = smoothstep(0.72, 0.98, e) * (step(2.1, kind) > 0.5 ? 0.7 : 0.5);
		}
		float ph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(ph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.97 + 0.045 * barbs;
		float rw = mix(0.05, 0.012, u);
		float rl = (1.0 - smoothstep(rw, rw + 1.5 * fwidth(v), av)) * (1.0 - smoothstep(0.8, 0.97, u));
		col = mix(col, vec3(0.93, 0.85, 0.62), rl * 0.65);
		col *= 1.0 - 0.13 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.7 : 1.0);
		col *= 1.0 - 0.06 * smoothstep(0.7, 1.0, av);
		col *= 0.975 + 0.045 * h1(seed * 29.0);
		float glint = 0.5 + 0.5 * sin(ph * 0.5 + seed * 9.0);
		col = mix(col, mix(gold_col, gold_light_col, 0.35 * glint), gold);
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = mix(0.8, 0.3, gold);
	METALLIC = gold * 0.5;
	SPECULAR = 0.3;
	EMISSION = pow(gold_col, vec3(2.2)) * gold * 0.1;
	BACKLIGHT = vec3(0.12, 0.12, 0.11) * (1.0 - gold);
}
"""


# ---------------- the material ----------------

static func material(skin: String, two_sided: bool) -> ShaderMaterial:
	var params := {"skin_col": Color(skin).linear_to_srgb()}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k]).linear_to_srgb()
	return K.material("doom_herald" + ("2" if two_sided else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + SHADER, params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 steel_col; uniform vec3 steel_dark_col; uniform vec3 gold_col; uniform vec3 gold_light_col; uniform vec3 gold_dark_col;
uniform vec3 cloth_col; uniform vec3 cloth_dark_col; uniform vec3 quilt_col; uniform vec3 quilt_dark_col;
uniform vec3 leather_col; uniform vec3 leather_dark_col; uniform vec3 wrap_col; uniform vec3 wrap_dark_col;
uniform vec3 glow_col; uniform vec3 gem_col; uniform vec3 sigil_col;
uniform vec3 rune_col; uniform vec3 scab_col; uniform vec3 haft_col; uniform vec3 scratch_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying vec2 uvb;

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
float lin(float d, float w) { float f = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - f, w + f, d); }

// a feather drawn flat: centre c, pointing along angle a, half length l, half width w
float feather2(vec2 p, vec2 c, float a, float l, float w) {
	vec2 q = p - c;
	q = vec2(dot(q, vec2(cos(a), sin(a))), dot(q, vec2(-sin(a), cos(a))));
	return lin(length(q / vec2(l, w)), 1.0);
}

// (Dec 14) his invented holy script, all curves (no straight staves, so nothing in it can read as a real rune): each
// glyph an open ring at a hashed turn, sometimes a smaller arc inside it opening the other way, and a dot. g is the
// cell's own -1..1 square; h its hash.
float hglyph(vec2 g, float h) {
	float a0 = h * 6.2832;
	float r = 0.62 + 0.16 * fract(h * 7.31);
	vec2 c = vec2(0.0, 0.12 * (fract(h * 3.7) - 0.5));
	float ang = atan(g.y - c.y, g.x - c.x);
	float gap = abs(mod(ang - a0 + 3.1416, 6.2832) - 3.1416);
	float f = lin(abs(length(g - c) - r), 0.13) * smoothstep(0.55, 0.75, gap);
	float gap2 = abs(mod(ang - a0, 6.2832) - 3.1416);
	f = max(f, lin(abs(length(g - c) - r * 0.42), 0.11) * smoothstep(1.9, 1.6, gap2) * step(0.35, fract(h * 5.3)));
	f = max(f, lin(length(g - c + vec2(cos(a0), sin(a0)) * r * 0.05), 0.15) * step(fract(h * 11.7), 0.6));
	return f;
}

// (Dec 14) battle damage: short straight scrapes, at most one per 4 cm cell, on the plane the plate mostly faces (rn its
// rest-space normal); they fade to nothing before they could shimmer
float scrapes(vec3 p, vec3 rn) {
	vec3 an = abs(rn);
	vec2 q = an.x > max(an.y, an.z) ? p.zy : (an.y > an.z ? p.xz : p.xy);
	q /= 0.04;
	float far = smoothstep(0.04, 0.14, length(fwidth(q)));
	ivec2 c = ivec2(floor(q));
	vec2 f = fract(q) - 0.5;
	if (hi(ivec3(c.x + 311, c.y + 97, 13)) < 0.5 || far > 0.99) { return 0.0; }
	float a = hi(ivec3(c.x, c.y, 29)) * 3.1416;
	vec2 dir = vec2(cos(a), sin(a));
	vec2 o = (vec2(hi(ivec3(c.x, c.y, 41)), hi(ivec3(c.x, c.y, 53))) - 0.5) * 0.35;
	float l = 0.14 + 0.22 * hi(ivec3(c.x, c.y, 67));
	vec2 r = f - o;
	float along = dot(r, dir);
	float across = abs(dot(r, vec2(-dir.y, dir.x)));
	float w = 0.016 * (1.0 - abs(along) / l);
	float fw = max(fwidth(across), 1e-5);
	return (1.0 - smoothstep(w - fw, w + fw, across)) * step(abs(along), l) * (1.0 - far);
}

// a row of glyphs: cell coordinates (x across -1..1, y along in cells), `on` where the row is; returns [ink, far glow]
vec2 rune_row(float x, float y, float seed) {
	float cell = floor(y);
	vec2 g = vec2(x, fract(y) * 2.0 - 1.0) * 1.12;
	float far = smoothstep(0.3, 0.8, fwidth(y));
	float ink = hglyph(g, hi(ivec3(int(cell), int(seed), 71))) * (1.0 - far);
	return vec2(ink, far * 0.3 * (1.0 - smoothstep(0.7, 1.0, abs(x))));
}

// a winged sword pointing down: centred on the cross at c, s its size (1 inside); `line` gets an engraved outline
float winged_sword(vec2 p, vec2 c, float s, out float line) {
	vec2 q = (p - c) / s;
	float ax = abs(q.x);
	// the blade (down), its point; the grip and pommel (up); the guard across
	float bw = 0.08 * (1.0 - 0.25 * clamp(-q.y / 1.6, 0.0, 1.0)) * clamp((1.75 + q.y) / 0.25, 0.0, 1.0);
	float blade = max(ax - bw, max(q.y, -1.75 - q.y));
	float grip = max(ax - 0.045, max(-q.y, q.y - 0.36));
	float pom = length(q - vec2(0.0, 0.43)) - 0.075;
	float guard = max(abs(q.y) - 0.05 - 0.02 * ax, ax - 0.34);
	float sd = min(min(blade, grip), min(pom, guard));
	float f = lin(sd, 0.0);
	line = lin(abs(sd + 0.02), 0.008);
	// the wings: an arm sweeping out and up from the guard each side, five long feathers hanging from it out and down
	vec2 aq = vec2(ax, q.y);
	vec2 a0 = vec2(0.1, 0.06);
	vec2 a1 = vec2(0.78, 0.42);
	vec2 ab = a1 - a0;
	float th = clamp(dot(aq - a0, ab) / dot(ab, ab), 0.0, 1.0);
	f = max(f, lin(length(aq - a0 - ab * th) - mix(0.06, 0.03, th), 0.0));
	for (int k = 0; k < 5; k++) {
		float fk = float(k) / 4.0;
		vec2 root = a0 + ab * (0.12 + 0.88 * fk);
		float a = mix(-1.35, -0.25, fk);
		float l = mix(0.16, 0.26, fk);
		vec2 dir = vec2(cos(a), sin(a));
		f = max(f, feather2(aq, root + dir * l * 0.9, a, l, 0.055));
	}
	return f;
}

void fragment() {
	vec3 col = steel_col;
	float rough = 0.5;
	float metal = 0.0;
	float spec = 0.45;
	float shine = 0.0;
	vec3 emit = vec3(0.0);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	bool plate = is(1.0) || is(6.0) || is(13.0);
	float gold = is(2.0) ? 1.0 : 0.0;
	float engrave = 0.0;

	if (is(0.0)) {
		// the gambeson: dark slate cloth quilted in diamonds (stitch lines sunk, the pads between them puffed)
		float ax = abs(rp.x);
		vec2 q = vec2((ax + rp.z * 0.6) * 38.0, rp.y * 38.0);
		vec2 dq = vec2(q.x + q.y, q.x - q.y);
		vec2 fq = abs(fract(dq) - 0.5);
		float stitch = 1.0 - smoothstep(0.0, 0.08, min(fq.x, fq.y));
		float far = smoothstep(0.25, 0.8, fwidth(dq.x));
		float pad = mix(smoothstep(0.0, 0.5, min(fq.x, fq.y)), 0.5, far);
		col = mix(quilt_dark_col, quilt_col, 0.45 + 0.55 * pad) * (0.92 + 0.1 * n3(rp * 300.0));
		col = mix(col, quilt_dark_col * 0.8, stitch * (1.0 - far) * 0.6);
		rough = 0.85;
		spec = 0.2;
		// the wrists: wrapped in pale cloth from the vambrace's foot to the hand (diagonal turns)
		if (ax > 0.912 && abs(rp.y - 1.82) < 0.2) {
			float turn = fract((ax * 1.0 + rp.y * 0.6 + rp.z * 0.6) * 62.0);
			float band = smoothstep(0.0, 0.12, turn) * (1.0 - smoothstep(0.85, 1.0, turn));
			col = mix(wrap_dark_col, wrap_col, 0.55 + 0.45 * band) * (0.94 + 0.08 * n3(rp * 600.0));
			rough = 0.9;
		}
	} else if (is(7.0)) {
		// the hands: bare skin, wrapped from the wrist over the palm and the knuckles (the thumb's root too)
		col = skin_col * (0.97 + 0.05 * n3(rp * 140.0));
		rough = 0.5;
		spec = 0.4;
		float ax = abs(rp.x);
		float lim = 1.068 - 0.045 * smoothstep(0.03, 0.05, rp.z - 0.0);
		if (ax < lim) {
			float turn = fract((ax * 1.0 - rp.y * 0.5 + rp.z * 0.7) * 60.0);
			float band = smoothstep(0.0, 0.12, turn) * (1.0 - smoothstep(0.85, 1.0, turn));
			float edge = smoothstep(lim - 0.003, lim, ax);
			col = mix(mix(wrap_dark_col, wrap_col, 0.55 + 0.45 * band) * (0.94 + 0.08 * n3(rp * 600.0)), col, edge);
			rough = 0.9;
			spec = 0.25;
		}
	} else if (is(3.0)) {
		col = leather_col * (0.85 + 0.2 * fbm(vec3(UV.x * 60.0, UV.y * 6.0, rp.z * 30.0)));
		col = mix(col, leather_dark_col, smoothstep(0.7, 1.0, abs(UV.y * 2.0 - 1.0)) * 0.7);
		rough = 0.6;
		spec = 0.3;
	} else if (is(10.0)) {
		// the greatsword's grip: dark leather bound in a spiral, a gold wire between the turns
		float t = UV.y * 18.0 + UV.x;
		float f = fract(t);
		float ridge = smoothstep(0.0, 0.3, f) * (1.0 - smoothstep(0.7, 1.0, f));
		col = mix(leather_dark_col, leather_col, 0.3 + 0.7 * ridge);
		gold = max(gold, lin(abs(f - 0.0), 0.06) * 0.8);
		rough = 0.65;
		spec = 0.3;
	} else if (is(8.0)) {
		// a gem: clear sky blue, lit softly from within (steady)
		vec3 rr = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		col = mix(gem_col * 0.55, gem_col, 0.4 + 0.6 * pow(facing, 2.0));
		col += vec3(0.6) * pow(max(rr.y, 0.0), 8.0);
		emit = L(gem_col) * 0.45 + L(glow_col) * 0.25 * pow(facing, 4.0);
		rough = 0.12;
		spec = 0.8;
	} else if (is(9.0)) {
		// the blade: polished steel, the fuller a dark groove down its flat with faint holy letters glowing in it
		float across = abs(UV.x);
		float flatv = abs(uvb.x);
		vec3 rr = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float sky = smoothstep(-0.3, 0.6, rr.y);
		col = mix(steel_dark_col * 1.3, vec3(0.86, 0.9, 0.95), 0.25 + 0.75 * sky);
		col = mix(col, vec3(0.95, 0.97, 1.0), (1.0 - smoothstep(0.0, 0.25, 1.0 - across)) * 0.6);
		metal = 0.7;
		rough = 0.2;
		spec = 0.6;
		float s = UV.y;
		float fuller = (1.0 - smoothstep(0.3, 0.42, across)) * step(0.02, s) * (1.0 - smoothstep(0.62, 0.7, s)) * step(0.7, flatv);
		col = mix(col, steel_dark_col, fuller * 0.6);
		// the letters: a row of small invented glyphs down the fuller
		float gy = s * 46.0;
		float cell = floor(gy);
		vec2 gq = vec2(UV.x / 0.22, fract(gy) * 2.0 - 1.0);
		float hh = hi(ivec3(int(cell), 7, 3));
		float glyph = lin(abs(gq.x), 0.12) * lin(abs(gq.y), 0.7);
		glyph = max(glyph, lin(abs(gq.y - (hh - 0.5) * 1.2), 0.12) * lin(abs(gq.x), 0.6));
		glyph = max(glyph, lin(abs(gq.x + gq.y * (hh > 0.5 ? 1.0 : -1.0)), 0.12) * lin(abs(gq.y), 0.5) * step(0.3, fract(hh * 7.0)));
		float far = smoothstep(0.35, 0.9, fwidth(gy));
		glyph *= fuller * (1.0 - far) * step(0.08, s);
		col = mix(col, glow_col, glyph * 0.8);
		emit += L(glow_col) * glyph * 0.35;
	} else if (is(11.0)) {
		// the scabbard: black leather over wood, a tooled line down each edge, his script glowing down its back
		col = scab_col * (0.85 + 0.25 * fbm(vec3(uvb.x * 90.0, UV.x * 20.0, 1.0)));
		float ac = (UV.x - 0.25) / 0.105;
		col = mix(col, scab_col * 0.55, lin(abs(abs(ac) - 0.86), 0.05));
		vec2 rr = rune_row(ac * 1.25, uvb.x / 0.034, 3.0);
		float on = step(0.03, uvb.x) * (1.0 - step(0.6, uvb.x));
		col = mix(col, rune_col, rr.x * on);
		emit += L(rune_col) * (rr.x * 0.9 + rr.y) * on;
		rough = 0.55;
		spec = 0.35;
		shine = 0.05;
	} else if (is(12.0)) {
		// the axe's haft: dark ash, grain running along it; a leather grip spiralled round its butt
		float gr = n3(vec3(UV.x * 24.0, uvb.x * 9.0, 2.0)) * 0.6 + n3(vec3(UV.x * 60.0, uvb.x * 3.0, 5.0)) * 0.4;
		col = haft_col * (0.75 + 0.45 * gr);
		rough = 0.6;
		spec = 0.3;
		if (uvb.x < 0.2) {
			float f = fract(uvb.x * 70.0 + UV.x);
			float ridge = smoothstep(0.0, 0.3, f) * (1.0 - smoothstep(0.7, 1.0, f));
			col = mix(leather_dark_col, leather_col, 0.25 + 0.6 * ridge);
		}
	} else if (is(14.0)) {
		// the axe's head: blackened forged steel, the bright honed edge, one glowing sign in its face
		vec3 rr = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
		float sky = smoothstep(-0.3, 0.6, rr.y);
		col = steel_dark_col * (1.1 + 0.5 * fbm(rp * 90.0));
		float hone = smoothstep(0.72, 0.86, UV.y);
		col = mix(col, mix(vec3(0.45, 0.48, 0.52), vec3(0.9, 0.92, 0.95), sky), hone);
		col *= 1.0 - 0.15 * (1.0 - smoothstep(0.0, 0.15, UV.y));
		metal = mix(0.4, 0.75, hone);
		rough = mix(0.55, 0.2, hone);
		spec = 0.5;
		vec2 g = (uvb - vec2(0.004, 0.072)) / 0.03;
		float ink = hglyph(g, 0.37) * (1.0 - smoothstep(0.3, 0.8, length(fwidth(g)) * 0.1));
		col = mix(col, rune_col, ink);
		emit += L(rune_col) * ink * 0.9;
		emit += L(rune_col) * 0.05 * smoothstep(1.6, 0.6, length(g));
	} else if (is(15.0)) {
		// the baldric's straps: oiled dark leather, a stitch line in from each edge
		col = leather_col * 0.75 * (0.85 + 0.25 * fbm(rp * 120.0));
		float ac = abs(fract(UV.x * 4.0) * 2.0 - 1.0);
		float st = lin(abs(ac - 0.72), 0.045) * step(0.5, fract(uvb.x * 160.0)) * step(UV.x, 0.25);
		col = mix(col, leather_dark_col * 0.6, smoothstep(0.85, 1.0, ac) * 0.6);
		col = mix(col, wrap_dark_col * 0.8, st * 0.7);
		rough = 0.55;
		spec = 0.35;
	} else if (is(4.0)) {
		// ---- the tabard (UV: across -1..1, down from its top in metres; UV2.x: how far above the hem)
		float u = UV.x;
		float ax = abs(u);
		float weave = n3(vec3(rp.x * 700.0, rp.y * 160.0, 1.0)) * 0.5 + n3(vec3(rp.x * 160.0, rp.y * 700.0, 2.0)) * 0.5;
		col = cloth_col * (0.93 + 0.08 * weave) * (0.94 + 0.08 * fbm(rp * 14.0));
		vec2 p = vec2(u * 0.112, -UV.y);
		float line;
		float sig = winged_sword(p, vec2(0.0, -0.13), 0.06, line);
		col = mix(col, sigil_col * (0.95 + 0.05 * weave), sig * (1.0 - line));
		float g = line * sig;
		float border = max(smoothstep(0.84, 0.87, ax), lin(uvb.x, 0.026));
		border = max(border, lin(UV.y, 0.016));
		float fine = max(lin(abs(ax - 0.75), 0.011) * step(0.04, UV.y) * step(0.07, uvb.x), lin(abs(uvb.x - 0.045), 0.003) * step(ax, 0.76));
		g = max(g, max(border, fine * 0.9));
		col = mix(col, gold_col * (0.92 + 0.1 * weave), g);
		vec3 inside = cloth_dark_col * (0.95 + 0.08 * weave);
		col = FRONT_FACING ? col : inside;
		g *= FRONT_FACING ? 1.0 : 0.0;
		metal = g * 0.5;
		rough = mix(0.82, 0.35, g);
		shine = g * 0.3;
		spec = 0.3;
	}

	if (plate) {
		// dark gunmetal steel: a brushed grain, darker in its hollows and toward its turning edges, a cool sheen
		vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		col = steel_col * (0.92 + 0.12 * fbm(rp * 40.0));
		col = mix(steel_dark_col, col, 0.3 + 0.7 * pow(facing, 0.5));
		col *= 0.85 + 0.15 * smoothstep(-0.7, 0.6, wn.y);
		col *= 0.97 + 0.04 * n3(vec3(rp.x * 900.0, rp.y * 30.0, rp.z * 900.0));
		rough = 0.36;
		metal = 0.55;
		spec = 0.5;
		shine = 0.22;
		// battle damage: bright scrapes through the blackening, and a few dents' darker smudges
		vec3 rn = normalize(rp - vec3(sign(rp.x) * min(abs(rp.x), 0.12), clamp(rp.y, 0.9, 1.9), 0.0));
		float scr = scrapes(rp, rn) + scrapes(rp + 0.019, rn) * 0.6;
		col = mix(col, steel_dark_col * 0.8, smoothstep(0.7, 0.85, n3(rp * 60.0 + 11.0)) * 0.12);
		col = mix(col, scratch_col, clamp(scr, 0.0, 1.0) * 0.55);
		bool runes = vcol.a < 0.75;
		if (runes && is(6.0)) {
			// the pauldron's rune band, round the dome near its outer end
			float ax = abs(rp.x);
			float band = (ax - 0.29) / 0.019;
			if (abs(band) < 1.0 && abs(UV.x - 0.5) > 0.06) {
				vec2 rr = rune_row(band, UV.x * 13.0, 5.0);
				col = mix(col, rune_col, rr.x);
				emit += L(rune_col) * (rr.x * 0.9 + rr.y);
			}
			col = mix(col, gold_dark_col, lin(abs(abs(band) - 1.25), 0.1) * 0.8);
		} else if (runes && is(1.0)) {
			// the vambraces' runes, a column down each side
			for (int k = 0; k < 2; k++) {
				float ac = (UV.x - (k == 0 ? 0.25 : 0.75)) / 0.045;
				if (abs(ac) < 1.0 && UV.y > 0.1 && UV.y < 0.9) {
					vec2 rr = rune_row(ac, UV.y * 8.0, float(7 + k));
					col = mix(col, rune_col, rr.x);
					emit += L(rune_col) * (rr.x * 0.9 + rr.y);
				}
			}
		}
		if (is(1.0) && !runes) {
			// the cuirass: an engraved line under its top edge; on the chest a gold winged sword inlaid
			if (rp.z > 0.0 && rp.y > 1.45 && abs(rp.x) < 0.2) {
				float line;
				float sw = winged_sword(vec2(rp.x, rp.y), vec2(0.0, 1.69), 0.105, line);
				gold = max(gold, sw * (1.0 - line * 0.0));
				engrave = max(engrave, line * sw);
			}
			// the plackart's foot tucks under nothing: a little shade under the plackart's gold rim on the cuirass
		} else if (is(6.0)) {
			// lames and cops: gold along their edges (UV.y near 1), an engraved line inside it, a shadow where each
			// tucks under the one before
			gold = max(gold, smoothstep(0.84, 0.92, UV.y));
			engrave = max(engrave, lin(abs(UV.y - 0.76), 0.028) * 0.6);
			col *= 1.0 - 0.32 * (1.0 - smoothstep(0.0, 0.12, UV.y));
		} else if (is(13.0)) {
			gold = max(gold, smoothstep(0.128, 0.14, rp.z));
		}
	}

	if (gold > 0.0) {
		vec3 gc = gold_col * (0.92 + 0.1 * fbm(rp * 60.0));
		gc = mix(gc, gold_light_col, pow(facing, 4.0) * 0.25);
		gc = mix(gc, gold_dark_col * 0.7, engrave);
		col = mix(col, gc, gold);
		rough = mix(rough, 0.28, gold);
		metal = mix(metal, 0.55, gold);
		shine = mix(shine, 0.5 * (1.0 - engrave * 0.6), gold);
		spec = mix(spec, 0.5, gold);
	} else {
		col = mix(col, col * 0.6, engrave * 0.6);
	}

	// the fake mirror: what a polished surface would show of a bright sky above and the ground below
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sky = smoothstep(-0.2, 0.5, r.y);
	vec3 env = mix(vec3(0.25, 0.24, 0.23), vec3(0.92, 0.93, 0.95), sky);
	env += vec3(1.0, 0.98, 0.9) * 0.45 * exp(-pow(abs((r.y - 0.08) / 0.07), 2.0));
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = emit + pow(clamp(col * env, 0.0, 1.0), vec3(2.2)) * shine * 0.2;
	BACKLIGHT = is(4.0) ? L(cloth_col) * 0.25 : vec3(0.0);
}
"""
