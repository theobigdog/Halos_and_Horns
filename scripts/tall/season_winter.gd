# Winter (angel; Dec 8 night, the Four Seasons; rebuilt Dec 13 to the picture in the Running Edits note, "Please change
# the Winter angel to be something more like this image"). A frost knight on the tall men's figure (tall_figure_m.gd, M):
#   - his head (season_winter_head.gd, its own file): a distinguished man in his sixties (v0.15), shoulder-length wavy
#     silver-white hair, a short white beard and moustache, pointed ears, ice-blue eyes;
#   - silver plate engraved with frosted swirls (scrolls drawn in the shader, an ice-blue inlay line round every plate's
#     edge, a rolled rim on every edge): a cuirass to a V over his belly with a big ice diamond on his chest, layered
#     pauldrons (a cap and two lames) with round silver bosses set with ice, vambraces with an ice diamond and two
#     leather straps, a fur ring at the elbow end; a navy stand collar and a thick fur collar round the back of his neck;
#   - navy quilted gambeson sleeves and under-layer (diamond quilting in the shader; frost embroidery on his belly), a
#     brown leather belt studded with silver round a silver star buckle set with an ice diamond, white fur at the waist;
#   - a long navy coat skirt open down the front, frost-white facing and embroidery, swaying on Krampus's four coat
#     panels (krampus.gd CoatPanels), a layered silver tasset over each hip riding the skirt; a blue front flap with a
#     white embroidered border and a pointed silver plate at its top, on the Knight's tabard chain (knight_cape.gd);
#   - dark trousers, engraved silver knee cops and greaves (an ice diamond on each), white fur at the greaves' tops,
#     armoured silver boots with leather soles and small ice crystals at the heels;
#   - his crown (crown(), "ice_spire_crown"): a silver halo ring floating over his head, tilted back, set with ice
#     stones and ringed with ice spires, the tallest at the front;
#   - wings of white frosted feathers whose outer primaries run on into translucent ice shards, crystals along the hand's
#     leading edge, icicles hanging from the trailing edge (the Pearly-gates Bouncer's span sections: Arm, Forearm,
#     Hand). Nothing bright: the ice has only a breath of its own light (WingMotion.glow_guard caps it anyway).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left, the T-pose), skinned by K's Bag; one
# shader (SHADER) paints everything but his face and his wings from the rest position, part id, COLOR and UVs.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const H = preload("res://scripts/tall/season_winter_head.gd")
const KR = preload("res://scripts/tall/krampus.gd")
const Sway = preload("res://scripts/tall/knight_cape.gd")

const NAME := "SeasonWinter"
const LABEL := "Winter"
const ROLE := "angel"
const CROWN := "ice_spire_crown"
const CROWN_LABEL := "Winter's Ice Spires"
# (his skin as drawn: another man's upper or lower under his head takes it)
const PALETTE := {
	"skin": "#eccdb8",
	"plate": "#d3dce6", "plate_dark": "#59687c", "plate_hi": "#ffffff", "engrave": "#4a6584",
	"navy": "#22335f", "navy_dark": "#121c38", "quilt_hi": "#5d74a8",
	"coat": "#2b4174", "coat_dark": "#16223f", "flap": "#3a5895", "frost": "#eef5fc", "lining": "#d6e4f2",
	"fur": "#f3efe7", "fur_shade": "#bcb8b0",
	"ice": "#c4ecff", "ice_deep": "#3b8fd4",
	"leather": "#71503a", "leather_dark": "#3d2a1d",
	"trouser": "#222839", "sole": "#2b1f17",
}

# Part ids (CUSTOM0.w, SHADER). COLOR.r on plates and quilting picks how the pattern is laid out: 0 round the torso,
# 0.5 along an arm, 1 down a leg. UV2.x on a plate: how far (m) from its nearest edge (the rim and the inlay line).
const P_SKIN := 0.0
const P_GAMB := 1.0        # navy quilted gambeson; COLOR.a 1 quilted, 0.5 the stand collar
const P_FUR := 2.0
const P_SILVER := 3.0      # COLOR.a 1 engraved plate, 0.5 plain polished (bosses, bezels, studs, crown)
const P_ICE := 4.0         # COLOR.a: 0 deep in its root .. 1 clear at its point
const P_TROUSER := 5.0
const P_LEATHER := 6.0     # COLOR.a 1 belt and straps, 0.5 the fingerless gloves (bare fingers), 0.3 a sole
const P_CLOTH := 7.0       # COLOR.a 0.8 the coat skirt (UV: round from its right front edge, m; UV2.x the row's length),
						   # 0.9 the front flap (UV (across -1..1, down from its top); UV2.x above its hem), 0.7 white edge

const LEG_SWING := {
	"keep": {"upperleg.l": 0.8, "upperleg.r": 0.8, "lowerleg.l": 0.8, "lowerleg.r": 0.8},
	"crouched": {"upperleg.l": 0.5, "upperleg.r": 0.5, "lowerleg.l": 0.65, "lowerleg.r": 0.65},
}

static var _cache := {}


# ================================================================ the pieces Characters asks for

static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	var skin: String = skin_hex if skin_hex != "" else str(H.PALETTE["skin"])
	var m := material(skin, false)
	var panels: bool = KR.CoatPanels.ensure_bones(sk)    # (before the first K.put makes the skin)
	var helpers: bool = Sway.ensure_bones(sk)
	match slot:
		"head":
			var pal := {}
			if skin_hex != "":
				pal["skin"] = skin_hex
			H.add(sk, role, pal)
		"upper":
			K.put(sk, "WT_Body", _body_mesh(), m)
			K.put(sk, "WT_Armour", _armour_mesh(), m)
			K.put(sk, "WT_Skirt", KR.CoatPanels.remapped(_skirt_mesh(), sk, panels), material(skin, true))
			K.put(sk, "WT_Flap", Sway.remapped(_flap_mesh(), sk, helpers), material(skin, true))
			if panels and not sk.get_children().any(func(n: Node) -> bool: return n.get_script() == KR.CoatPanels):
				var cp: SkeletonModifier3D = KR.CoatPanels.new()
				cp.name = "CoatPanels"
				sk.add_child(cp)
			if helpers and not sk.get_children().any(func(n: Node) -> bool: return n.get_script() == Sway):
				var sw: SkeletonModifier3D = Sway.new()
				sw.name = "WinterFlap"
				sk.add_child(sw)
			# (the long coat shortens his stride a little: gown_modifier.gd, before the rig's crouch)
			var swing: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			swing.name = "CoatStride"
			swing.keep = LEG_SWING["keep"]
			swing.crouched = LEG_SWING["crouched"]
			sk.add_child(swing)
		"lower":
			K.put(sk, "WT_Legs", _legs_mesh(), m)


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ small tools

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _smaxf(a: float, b: float, k: float) -> float:
	return 0.5 * (a + b + sqrt((a - b) * (a - b) + k * k))


# A weight rule that skins everything with the weights the body has at `root` (crystals: they ride where they grow).
static func _fixed_rule(root: Vector3) -> Callable:
	var w := M.body_weights(root)
	return func(_p: Vector3) -> Dictionary: return w


# Samples 0..1 across a plate L metres long: close together at both edges (the rolled rim), n even steps between.
static func _span(L: float, n: int) -> Array:
	var ee := [0.0, 0.003, 0.0055, 0.009]
	var out := []
	for e: float in ee:
		out.append(e / L)
	for i in range(1, n):
		out.append(lerpf(0.0125 / L, 1.0 - 0.0125 / L, float(i) / n))
	for k in range(ee.size() - 1, -1, -1):
		out.append(1.0 - float(ee[k]) / L)
	return out


# A plate's rolled rim by the distance e (m) from its edge: a bead just inside the edge, the edge itself turned under.
static func _roll(e: float) -> float:
	return 0.0021 * g(e - 0.0048, 0.0024) - 0.0042 * smoothstep(0.0028, 0.0, e)


# A lathe round `axis` through c: prof = [[r, h], ...] (bottom middle, out, up, back in at the top).
static func _lathe(b, c: Vector3, axis: Vector3, x0: Vector3, prof: Array, segs: int) -> void:
	var ax := axis.normalized()
	var xa := (x0 - ax * x0.dot(ax)).normalized()
	var ya := ax.cross(xa)
	var base: int = b.v.size()
	var m := prof.size()
	for i in m:
		for j in segs:
			var a := TAU * j / segs
			var r := float(prof[i][0])
			b.add(c + ax * float(prof[i][1]) + (xa * cos(a) + ya * sin(a)) * r, Vector2(float(j) / segs, float(i) / (m - 1)))
	for i in m - 1:
		var dr := float(prof[i + 1][0]) - float(prof[i][0])
		var dh := float(prof[i + 1][1]) - float(prof[i][1])
		for j in segs:
			var j2 := (j + 1) % segs
			var a := TAU * (j + 0.5) / segs
			var o := (xa * cos(a) + ya * sin(a)) * dh - ax * dr
			b.tri(base + i * segs + j, base + i * segs + j2, base + (i + 1) * segs + j2, o)
			b.tri(base + i * segs + j, base + (i + 1) * segs + j2, base + (i + 1) * segs + j, o)


# A round faceted ice stone at c facing n.
static func _gem(b, c: Vector3, n: Vector3, r: float, h: float, segs := 8) -> void:
	var nn := n.normalized()
	var x0 := Vector3.UP.cross(nn)
	if x0.length_squared() < 0.01:
		x0 = Vector3.RIGHT
	b.paint(Color(1, 1, 1, 0.6), P_ICE)
	b.group()
	_lathe(b, c - nn * h * 0.5, nn, x0, [[0.0, 0.0], [r * 0.7, h * 0.25], [r, h * 0.5], [r * 0.62, h * 0.9], [r * 0.001, h]], segs)


# One flat facet (its own smoothing group): a fan over pts.
static func _facet(b, pts: Array, out: Vector3) -> void:
	b.group()
	var ids := []
	for k in pts.size():
		var a := TAU * k / pts.size()
		ids.append(b.add(pts[k], Vector2(0.5 + 0.5 * cos(a), 0.5 + 0.5 * sin(a))))
	for k in range(1, pts.size() - 1):
		b.tri(ids[0], ids[k], ids[k + 1], out)


# A lozenge-cut ice diamond at c facing n, its long axis along `up` (hh half long, hw half wide, h tall), in a raised
# silver bezel.
static func _diamond(b, c: Vector3, n: Vector3, up: Vector3, hw: float, hh: float, h: float, bezel := true) -> void:
	var nn := n.normalized()
	var uu := (up - nn * up.dot(nn)).normalized()
	var ss := uu.cross(nn).normalized()
	var gir := [c + uu * hh, c + ss * hw, c - uu * hh, c - ss * hw]
	var tab := []
	for p: Vector3 in gir:
		tab.append(c + (p - c) * 0.4 + nn * h)
	var cul := c - nn * h * 0.45
	b.paint(Color(1, 1, 1, 0.6), P_ICE)
	for k in 4:
		var k2 := (k + 1) % 4
		var mid: Vector3 = ((gir[k] as Vector3) + (gir[k2] as Vector3)) * 0.5 - c
		_facet(b, [gir[k], gir[k2], tab[k2], tab[k]], nn + mid.normalized())
		_facet(b, [gir[k2], gir[k], cul], -nn + mid.normalized())
	_facet(b, tab, nn)
	if bezel:
		b.paint(Color(0, 0, 1, 0.5), P_SILVER)
		var path := []
		for k in 4:
			var p0: Vector3 = gir[k]
			var p1: Vector3 = gir[(k + 1) % 4]
			for s in 3:
				path.append(c + (p0.lerp(p1, s / 3.0) - c) * 1.14 + nn * 0.0005)
		path.append(path[0])
		b.group()
		b.round_tube(path, nn, 6, func(_t: float) -> float: return 0.0034, false)


# A round silver boss (six-sided, domed) set with an ice stone.
static func _boss(b, c: Vector3, n: Vector3, r: float, h: float) -> void:
	var nn := n.normalized()
	var x0 := Vector3.UP.cross(nn)
	if x0.length_squared() < 0.01:
		x0 = Vector3.RIGHT
	b.paint(Color(0, 0, 1, 0.5), P_SILVER)
	b.group()
	_lathe(b, c - nn * 0.003, nn, x0, [[0.0, 0.0], [r, 0.0], [r, h * 0.45], [r * 0.82, h * 0.8], [r * 0.55, h], [0.0, h]], 6)
	_gem(b, c + nn * h * 0.9, nn, r * 0.46, r * 0.42, 6)


# A small silver pyramid stud.
static func _stud(b, c: Vector3, n: Vector3, up: Vector3, w: float, h: float) -> void:
	var nn := n.normalized()
	var uu := (up - nn * up.dot(nn)).normalized()
	var ss := uu.cross(nn)
	var apex := c + nn * h
	var rim := [c + uu * w, c + ss * w, c - uu * w, c - ss * w]
	b.paint(Color(0, 0, 1, 0.5), P_SILVER)
	for k in 4:
		var p0: Vector3 = rim[k]
		var p1: Vector3 = rim[(k + 1) % 4]
		_facet(b, [p0, p1, apex], nn + ((p0 + p1) * 0.5 - c).normalized())


# A six-sided ice crystal standing on `base` along `axis`: r its girth, h its height, the last `tip` of it a point.
# Each face its own smoothing group (flat facets). COLOR.a: 0 at its root, 1 at its point.
static func _crystal(b, base: Vector3, axis: Vector3, r: float, h: float, tip: float, turn: float) -> void:
	var ax := axis.normalized()
	var xa := ax.cross(Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT).normalized()
	var ya := ax.cross(xa)
	var lo := []
	var hi := []
	for k in 6:
		var a := turn + TAU * k / 6.0
		var d := xa * cos(a) + ya * sin(a)
		lo.append(base + d * r * 0.8)
		hi.append(base + ax * (h - tip) + d * r)
	var apex := base + ax * h
	for k in 6:
		var k2 := (k + 1) % 6
		var am := turn + TAU * (k + 0.5) / 6.0
		var out := xa * cos(am) + ya * sin(am)
		b.group()
		b.paint(Color(1, 1, 1, 0.0), P_ICE)
		var i0: int = b.add(lo[k], Vector2(0, 0))
		var i1: int = b.add(lo[k2], Vector2(1, 0))
		b.paint(Color(1, 1, 1, 0.75), P_ICE)
		var i2: int = b.add(hi[k2], Vector2(1, 0.8))
		var i3: int = b.add(hi[k], Vector2(0, 0.8))
		b.paint(Color(1, 1, 1, 1.0), P_ICE)
		var i4: int = b.add(apex, Vector2(0.5, 1))
		b.tri(i0, i1, i2, out)
		b.tri(i0, i2, i3, out)
		b.tri(i3, i2, i4, out + ax * 0.6)


# A fur roll along a path: clumped (the radius wobbles round it and along it), a little flatter underneath.
static func _fur_tube(b, path: Array, up0: Vector3, sides: int, r: Callable, seed: float) -> void:
	var n := path.size()
	b.sweep(path, up0, sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / maxf(n - 1, 1)
		var a := TAU * j / sides
		var rr: float = r.call(t)
		var clump := 1.0 + 0.13 * pow(K.noise2(i * 0.8 + seed, j * 1.1), 1.5) + 0.05 * sin(j * 2.3 + i * 1.9 + seed)
		var q := Vector2(cos(a), sin(a)) * rr * clump
		if q.y < 0.0:
			q.y *= 0.75
		return q, true)


# A point on max(the torso, his neck) at height y, th round from his front toward his left, `off` out.
static func _neck_base(y: float, th: float, off: float) -> Vector3:
	var a := PI * 0.5 - th
	var zc := M.neck_zc(y)
	var pt := M.torso_point(minf(y, M.TOP_Y), a, 1.0)
	var v := Vector2(pt.x, (pt.z - zc) / 1.05)
	var rt := v.length()
	var rn := M.neck_skin_r(y)
	var ex := maxf(rt * (1.0 - smoothstep(1.872, 1.9, y)) - rn, 0.0)
	var r := rn + 0.01 * (1.0 - exp(-ex / 0.01))
	return Vector3(sin(th) * (r + off), y, zc + cos(th) * (r * 1.05 + off))


# ================================================================ the body: gambeson torso and sleeves, gloved hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(M.rule())
	b.paint(Color(0, 1, 1, 1), P_GAMB)
	M.torso(b, 24, 1.0, 0.0, 1.02)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(0.5, 1, 1, 1), P_GAMB)
		M.arm(b, side, -1.0, 12)
		b.group()
		b.paint(Color(1, 1, 1, 0.5), P_LEATHER)
		M.hand(b, side)
	_cache["body"] = M.true_normals(b, b.commit())
	return _cache["body"]


# ================================================================ the armour (upper)

# The cuirass: its top edge high at the collar front and back, scooped under each arm; its foot a V over his belly.
static func _cu_top(a: float) -> float:
	var fs := acos(clampf(absf(cos(a)), 0.0, 1.0))
	return lerpf(1.878, 1.712, smoothstep(1.38, 0.78, fs))


static func _cu_bot(a: float) -> float:
	var ff := absf(wrapf(a - PI * 0.5, -PI, PI))
	var v := 1.0 - pow(1.0 - clampf(ff / 1.05, 0.0, 1.0), 1.6)
	return 1.452 + 0.075 * v - 0.04 * smoothstep(1.9, 2.9, ff)


static func _cu_d(y: float, a: float) -> float:
	var front := smoothstep(-0.2, 0.7, sin(a))
	var keel := 0.005 * g(wrapf(a - PI * 0.5, -PI, PI), 0.13) * smoothstep(1.47, 1.57, y) * smoothstep(1.86, 1.78, y)
	return 0.013 + 0.004 * front + keel + 0.005 * smoothstep(1.56, 1.46, y) * front


const BELT := Vector2(1.302, 1.356)
const CHEST_GEM_Y := 1.672


static func _armour_mesh() -> ArrayMesh:
	if _cache.has("armour"):
		return _cache["armour"]
	var b := K.Bag.new()
	b.use(M.rule())
	_cuirass(b)
	_stand_collar(b)
	_belt(b)
	_waist_fur(b)
	for side: float in [-1.0, 1.0]:
		_pauldron(b, side)
		_vambrace(b, side)
	# the fur collar round the back of his neck rides the chest (the neck turns inside it)
	b.use(["chest"])
	_fur_collar(b)
	_cache["armour"] = b.commit()
	return _cache["armour"]


static func _cuirass(b) -> void:
	b.group()
	b.paint(Color(0, 0, 1, 1), P_SILVER)
	var cols := 36
	var ts := _span(0.3, 10)
	var rows := []
	var uv2s := []
	for t: float in ts:
		var row := []
		var u2 := []
		for j in cols:
			var a := -PI * 0.5 + TAU * j / cols
			var bot := _cu_bot(a)
			var top := _cu_top(a)
			var y := lerpf(bot, top, t)
			var e := minf(t, 1.0 - t) * (top - bot)
			row.append(M.torso_out(y, a, _cu_d(y, a) + _roll(e), 1.0))
			u2.append(Vector2(e, 0.0))
		rows.append(row)
		uv2s.append(u2)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.005), true, [], uv2s)
	# the big ice diamond on his chest
	var a := PI * 0.5
	var n := M.torso_normal(CHEST_GEM_Y, a, 1.0)
	var c := M.torso_out(CHEST_GEM_Y, a, _cu_d(CHEST_GEM_Y, a) + 0.003, 1.0)
	_diamond(b, c, n, Vector3.UP, 0.027, 0.047, 0.013)
	# two small ones under his collarbones
	for s: float in [-1.0, 1.0]:
		var y := 1.79
		var a2 := M.front_a(y, 0.07 * s)
		_diamond(b, M.torso_out(y, a2, _cu_d(y, a2) + 0.002, 1.0), M.torso_normal(y, a2, 1.0), Vector3.UP, 0.009, 0.015, 0.006)


# The navy stand collar round his neck, lower at the front.
static func _stand_collar(b) -> void:
	b.group()
	b.paint(Color(0, 1, 1, 0.5), P_GAMB)
	var cols := 36
	var vs := [0.0, 0.3, 0.6, 0.85, 1.0, 1.0]
	var rows := []
	for k in vs.size():
		var v: float = vs[k]
		var row := []
		for j in cols:
			var th := TAU * j / cols
			var front := pow(0.5 + 0.5 * cos(th), 2.0)
			var top := 1.934 - 0.017 * front
			var y := lerpf(1.882, top, v)
			var off := 0.0065 + 0.003 * v if k < vs.size() - 1 else 0.002
			row.append(_neck_base(y, th, off))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - M.neck_zc(p.y)), true)


static func _fur_collar(b) -> void:
	b.paint(Color(1, 1, 1, 1), P_FUR)
	var path := []
	var n := 32
	for i in n + 1:
		var t := float(i) / n
		var th := lerpf(0.95, TAU - 0.95, t)
		var back := 0.5 - 0.5 * cos(th)
		var y := lerpf(1.878, 1.9, back)
		path.append(_neck_base(y, th, 0.026 + 0.01 * back))
	b.group()
	_fur_tube(b, path, Vector3.UP, 9, func(t: float) -> float:
		var back := 0.5 - 0.5 * cos(lerpf(0.95, TAU - 0.95, t))
		return lerpf(0.016, 0.029, back) * (0.25 + 0.75 * smoothstep(0.0, 0.18, minf(t, 1.0 - t))), 3.0)


# How far out the belt stands at angle a: over the coat skirt's top at his sides and back, over the flap's top in front.
static func _belt_d(a: float) -> float:
	var y := 1.33
	var p := M.torso_point(y, a, 1.0)
	var sp := _skirt_point(y, a)
	var dsk := Vector2(sp.x, sp.z - 0.004).length() - Vector2(p.x, p.z - 0.004).length()
	var ff := absf(wrapf(a - PI * 0.5, -PI, PI))
	return _smaxf(_smaxf(dsk + 0.007, 0.055 * g(ff, 0.5), 0.008), 0.022, 0.004)


static func _belt(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, 1), P_LEATHER)
	var prof := [[BELT.x, -0.003], [BELT.x + 0.003, 0.0], [BELT.y - 0.003, 0.0], [BELT.y, -0.003]]
	var rows := []
	var cols := 48
	for e: Array in prof:
		var row := []
		for j in cols:
			var a := -PI * 0.5 + TAU * j / cols
			row.append(M.torso_out(float(e[0]), a, _belt_d(a) + float(e[1]), 1.0))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), true)
	# silver studs round it
	var ym := (BELT.x + BELT.y) * 0.5
	for k in 14:
		var a := PI * 0.5 + TAU * (k + 0.5) / 14.0
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.45:
			continue
		_stud(b, M.torso_out(ym, a, _belt_d(a) + 0.0005, 1.0), M.torso_normal(ym, a, 1.0), Vector3.UP, 0.0085, 0.0055)
	# the buckle: a silver star of eight points set with an ice diamond
	var bc := M.torso_out(ym, PI * 0.5, _belt_d(PI * 0.5) + 0.002, 1.0)
	var bn := M.torso_normal(ym, PI * 0.5, 1.0)
	_star(b, bc, bn, Vector3.UP, 0.05, 0.032, 0.017, 0.012)
	_diamond(b, bc + bn * 0.008, bn, Vector3.UP, 0.012, 0.019, 0.008, false)


# An eight-pointed silver star at c facing n: four long points (up, down, out each side) and four short, its faces
# rising to a ridge down each point, a short wall round its edge.
static func _star(b, c: Vector3, n: Vector3, up: Vector3, r_long: float, r_short: float, r_in: float, h: float) -> void:
	var nn := n.normalized()
	var uu := (up - nn * up.dot(nn)).normalized()
	var ss := uu.cross(nn)
	var rim := []
	for k in 16:
		var ang := TAU * k / 16.0
		var r := r_long if k % 4 == 0 else (r_short if k % 2 == 0 else r_in)
		rim.append(c + (uu * cos(ang) + ss * sin(ang)) * r)
	var top := c + nn * h
	b.paint(Color(0, 0, 1, 0.5), P_SILVER)
	for k in 16:
		var p0: Vector3 = rim[k]
		var p1: Vector3 = rim[(k + 1) % 16]
		_facet(b, [top, p0, p1], nn * 0.6 + ((p0 + p1) * 0.5 - c).normalized())
		_facet(b, [p0, p1, p1 - nn * 0.005, p0 - nn * 0.005], ((p0 + p1) * 0.5 - c).normalized())


# White fur round his waist over the belt's top, at his sides and back.
static func _waist_fur(b) -> void:
	b.paint(Color(1, 1, 1, 1), P_FUR)
	var path := []
	var n := 34
	for i in n + 1:
		var th := lerpf(1.22, TAU - 1.22, float(i) / n)
		var a := PI * 0.5 - th
		path.append(M.torso_out(1.364, a, _belt_d(a) - 0.002, 1.0))
	b.group()
	_fur_tube(b, path, Vector3.UP, 9, func(t: float) -> float:
		return 0.0195 * (0.55 + 0.45 * smoothstep(0.0, 0.06, minf(t, 1.0 - t))), 9.0)


# A plate over the arm from x0 to x1, phi0 round either way from the top, d(x, phi) out (with its rolled rim).
static func _arm_plate(b, side: float, x0: float, x1: float, phi0: float, nx: int, nphi: int, d: Callable) -> void:
	b.group()
	b.paint(Color(0.5, 0, 1, 1), P_SILVER)
	var tx := _span(x1 - x0, nx)
	var arc := 2.0 * phi0 * 0.09
	var tp := _span(arc, nphi)
	var rows := []
	var uv2s := []
	for t: float in tx:
		var x := lerpf(x0, x1, t)
		var ex := minf(t, 1.0 - t) * (x1 - x0)
		var row := []
		var u2 := []
		for s: float in tp:
			var phi := lerpf(-phi0, phi0, s)
			var e := minf(ex, minf(s, 1.0 - s) * arc)
			row.append(M.arm_point(side, x, phi, float(d.call(x, phi)) + _roll(e)))
			u2.append(Vector2(e, 0.0))
		rows.append(row)
		uv2s.append(u2)
	var sd := side
	b.grid(rows, func(p: Vector3) -> Vector3: return p - M.arm_center(sd, clampf(absf(p.x), 0.25, 1.0)), false, [], uv2s)


# The pauldron: a domed cap over the shoulder and two lames below it down the arm, each tucked under the one above; a
# silver boss with an ice stone on the cap's front. (On rule(): it rolls over as the arm comes down.)
static func _pauldron(b, side: float) -> void:
	_arm_plate(b, side, 0.372, 0.445, 2.25, 2, 9, func(x: float, _phi: float) -> float:
		return 0.0165 + 0.0025 * sin(PI * clampf((x - 0.372) / 0.073, 0.0, 1.0)))
	_arm_plate(b, side, 0.318, 0.392, 2.2, 2, 9, func(x: float, _phi: float) -> float:
		return 0.0215 + 0.003 * sin(PI * clampf((x - 0.318) / 0.074, 0.0, 1.0)))
	_arm_plate(b, side, 0.15, 0.345, 2.1, 6, 11, func(x: float, phi: float) -> float:
		var s := clampf((x - 0.15) / 0.195, 0.0, 1.0)
		return 0.034 + 0.02 * pow(sin(PI * s), 0.7) * (1.0 - 0.25 * pow(phi / 2.1, 2.0)))
	var bx := 0.262
	var bphi := 0.62
	var s0 := (bx - 0.15) / 0.195
	var dd := 0.034 + 0.02 * pow(sin(PI * s0), 0.7) * (1.0 - 0.25 * pow(bphi / 2.1, 2.0))
	var c := M.arm_point(side, bx, bphi, dd + 0.0015)
	var n := (c - M.arm_point(side, bx, bphi, dd - 0.01)).normalized()
	_boss(b, c, n, 0.021, 0.011)


# The vambrace over the forearm (a ridge down its outside, flared over the wrist), an ice diamond on its outside, two
# leather straps, and white fur round its elbow end.
const VAM := Vector2(0.705, 0.93)


static func _vam_d(x: float, phi: float) -> float:
	return 0.0105 + 0.006 * smoothstep(0.86, 0.93, x) + 0.003 * g(wrapf(phi, -PI, PI), 0.32)


static func _vambrace(b, side: float) -> void:
	b.group()
	b.paint(Color(0.5, 0, 1, 1), P_SILVER)
	var L := VAM.y - VAM.x
	var rings := []
	var uv2s := []
	for t: float in _span(L, 6):
		var x := lerpf(VAM.x, VAM.y, t)
		var e := minf(t, 1.0 - t) * L
		var ring := []
		for j in 18:
			var phi := TAU * j / 18.0
			ring.append(M.arm_point(side, x, phi, _vam_d(x, phi) + _roll(e)))
		rings.append(ring)
		uv2s.append(Vector2(e, 0.0))
	b.tube(rings, false, uv2s)
	# the straps
	for xs: float in [0.738, 0.892]:
		b.group()
		b.paint(Color(1, 1, 1, 1), P_LEATHER)
		var srings := []
		for e: Array in [[-0.0075, 0.0], [-0.0065, 0.003], [0.0065, 0.003], [0.0075, 0.0]]:
			var x: float = xs + float(e[0])
			var ring := []
			for j in 18:
				var phi := TAU * j / 18.0
				ring.append(M.arm_point(side, x, phi, _vam_d(x, phi) + 0.0015 + float(e[1])))
			srings.append(ring)
		b.tube(srings, false)
	# the diamond
	var xm := 0.815
	var c := M.arm_point(side, xm, 0.0, _vam_d(xm, 0.0) + 0.002)
	var n := (c - M.arm_center(side, xm)).normalized()
	_diamond(b, c, n, Vector3(side, 0, 0), 0.014, 0.03, 0.008)
	# fur round the elbow end
	b.group()
	b.paint(Color(1, 1, 1, 1), P_FUR)
	var frings := []
	var xs2 := [0.676, 0.683, 0.694, 0.706, 0.716, 0.72]
	var ds := [0.004, 0.014, 0.021, 0.02, 0.013, 0.006]
	for k in xs2.size():
		var x: float = xs2[k]
		var ring := []
		for j in 18:
			var phi := TAU * j / 18.0
			var tuft := 1.0 + 0.3 * K.noise2(j * 0.9 + side * 5.0, k * 1.3)
			ring.append(M.arm_point(side, x, phi, float(ds[k]) * tuft))
		frings.append(ring)
	b.tube(frings, false)


# ================================================================ the coat skirt: on Krampus's four coat panels

const SKIRT_TOP := 1.345
const HEM_Y := 0.42
# [y, half width, half depth, centre z]: from the waist (inside the belt there) flaring to the hem; it hangs straighter
# behind than at the sides (the wings fold down his back).
const SKIRT := [[0.4, 0.336, 0.245, -0.006], [0.45, 0.33, 0.24, -0.005], [0.62, 0.305, 0.222, -0.004], [0.8, 0.282, 0.205, -0.002],
		[0.98, 0.258, 0.186, 0.0], [1.1, 0.24, 0.168, -0.003], [1.2, 0.226, 0.152, -0.004], [1.29, 0.213, 0.137, -0.002],
		[1.37, 0.203, 0.128, 0.004]]


static func _skirt_col(k: int) -> Array:
	var key := "skirt_col_%d" % k
	if not _cache.has(key):
		_cache[key] = SKIRT.map(func(r): return [r[0], r[k]])
	return _cache[key]


# Half the opening down the skirt's front (radians round him): wide, so the front flap and his legs show down the
# middle (the coat's front edges reach his outer thighs at the hem).
static func _gap(y: float) -> float:
	return lerpf(0.42, 0.98, smoothstep(SKIRT_TOP, HEM_Y, y))


static func _skirt_point(y: float, a: float) -> Vector3:
	var hw := K.curve(_skirt_col(1), y)
	var hd := K.curve(_skirt_col(2), y)
	var zc := K.curve(_skirt_col(3), y)
	var c := cos(a)
	var s := sin(a)
	var p := Vector3(signf(c) * pow(absf(c), 0.85) * hw, y, signf(s) * pow(absf(s), 0.85) * hd + zc)
	# soft folds, deepening toward the hem
	var fold := 1.0 + 0.03 * sin(a * 7.0 + 1.1) * smoothstep(1.25, 0.6, y) + 0.012 * sin(a * 13.0 + 0.4) * smoothstep(1.1, 0.5, y)
	return Vector3(p.x * fold, y, zc + (p.z - zc) * fold)


static func _skirt_weights(p: Vector3) -> Dictionary:
	var dz := p.z - 0.02
	var a := absf(atan2(p.x, dz))
	var h := smoothstep(1.35, 1.02, p.y)
	var fr := smoothstep(2.05, 1.05, a)
	var sl := smoothstep(-0.22, 0.22, p.x / maxf(Vector2(p.x, dz).length(), 0.001))
	var out := {}
	var base := M.body_weights(p)
	for k in base:
		out[k] = base[k] * (1.0 - h)
	var st: Array = KR.CoatPanels.STANDINS
	out[st[0]] = h * sl * fr + 0.0001
	out[st[1]] = h * (1.0 - sl) * fr + 0.0001
	out[st[2]] = h * sl * (1.0 - fr) + 0.0001
	out[st[3]] = h * (1.0 - sl) * (1.0 - fr) + 0.0001
	return M._top4(out)


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.use(_skirt_weights)
	b.paint(Color(1, 1, 1, 0.8), P_CLOTH)
	var rows := []
	var uvs := []
	var uv2s := []
	var cols := 40
	var nr := 22
	for i in nr + 1:
		var t := float(i) / nr
		var y := lerpf(SKIRT_TOP, HEM_Y, t)
		var gp := _gap(y)
		var row := []
		for j in cols + 1:
			var a := PI * 0.5 - gp - (TAU - 2.0 * gp) * float(j) / cols
			var p := _skirt_point(y, a)
			if i == nr:
				p.y -= 0.006 * K.noise2(j * 0.6, 2.0) + 0.03 * smoothstep(0.3, -1.0, sin(a))   # (longer behind)
			row.append(p)
		# arc length round the row, from his right front edge (UV.x, metres) and the row's whole length (UV2.x)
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
	# (the rows run his left edge to his right going round behind him: reversed, so UV.x starts at his right front edge)
	for i in rows.size():
		rows[i].reverse()
		var L: float = (uv2s[i][0] as Vector2).x
		var u: Array = uvs[i]
		u.reverse()
		for j in u.size():
			u[j] = Vector2(L - (u[j] as Vector2).x, (u[j] as Vector2).y)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - 0.02), false, uvs, uv2s)
	# a rolled white edge down each front
	b.paint(Color(1, 1, 1, 0.7), P_CLOTH)
	for side: float in [-1.0, 1.0]:
		var pts := []
		for i in 21:
			var y := lerpf(SKIRT_TOP - 0.01, HEM_Y + 0.004, float(i) / 20.0)
			pts.append(_skirt_point(y, PI * 0.5 - _gap(y) * side))
		b.group()
		b.round_tube(pts, Vector3.BACK, 6, func(_t: float) -> float: return 0.0034)
	# a layered silver tasset over each hip, lying on the skirt (riding it)
	for side: float in [-1.0, 1.0]:
		for k in [1, 0]:
			var ac: float = PI * 0.5 - side * [0.95, 0.99][k]
			var span: float = [0.42, 0.4][k]
			var y0: float = [1.338, 1.215][k]
			var y1: float = [1.195, 1.075][k]
			var d0: float = [0.011, 0.0055][k]
			_tasset(b, ac, span, y0, y1, d0)
	_cache["skirt"] = b.commit()
	return _cache["skirt"]


static func _tasset(b, ac: float, span: float, y0: float, y1: float, d0: float) -> void:
	b.group()
	b.paint(Color(0, 0, 1, 1), P_SILVER)
	var arc := 2.0 * span * 0.24
	var rows := []
	var uv2s := []
	for t: float in _span(y0 - y1, 4):
		var row := []
		var u2 := []
		for s: float in _span(arc, 5):
			var a := ac + lerpf(-span, span, s)
			var yb := y1 + 0.018 * pow(s * 2.0 - 1.0, 2.0)
			var y := lerpf(y0, yb, t)
			var e := minf(minf(t, 1.0 - t) * (y0 - yb), minf(s, 1.0 - s) * arc)
			var p := _skirt_point(y, a)
			var zc := K.curve(_skirt_col(3), y)
			var nrm := Vector3(p.x, 0.0, p.z - zc).normalized()
			row.append(p + nrm * (d0 + 0.003 * sin(PI * s) + _roll(e)))
			u2.append(Vector2(e, 0.0))
		rows.append(row)
		uv2s.append(u2)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), false, [], uv2s)


# ================================================================ the front flap: on the Knight's tabard chain

const TAB_TOP := 1.318
const TAB_HEM := 0.64          # its point
const TAB_HEM_SIDE := 0.705    # its corners
const FLAP_D := 0.044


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
				var nm: String = Sway.STANDINS[Sway.TABARD_BONE + c]
				out[nm] = out.get(nm, 0.0) + sw[c]
	return M._top4(out)


static func _flap_wid(y: float) -> float:
	return lerpf(0.086, 0.112, smoothstep(1.27, 0.8, y))


static func _flap_pt(u: float, y: float) -> Vector3:
	var x := u * _flap_wid(y)
	var on := M.torso_out(y, M.front_a(y, x), FLAP_D + 0.005 * smoothstep(1.2, 1.08, y), 1.0)
	var z_free := M.torso_out(1.075, M.front_a(1.075, 0.0), FLAP_D + 0.007, 1.0).z - 0.012 * u * u
	z_free += 0.004 * sin(u * PI * 2.0 + 0.7) * smoothstep(1.0, 0.7, y)
	return on.lerp(Vector3(x, y, z_free), smoothstep(1.1, 1.02, y))


static func _flap_mesh() -> ArrayMesh:
	if _cache.has("flap"):
		return _cache["flap"]
	var b := K.Bag.new()
	b.use(_flap_w)
	b.group()
	b.paint(Color(1, 1, 1, 0.9), P_CLOTH)
	var rows := []
	var uvs := []
	var uv2s := []
	var ncol := 13
	var nrow := 28
	for i in nrow:
		var v := float(i) / (nrow - 1)
		var row := []
		var uvr := []
		var u2r := []
		for j in ncol:
			var u := -1.0 + 2.0 * j / (ncol - 1)
			var hem := lerpf(TAB_HEM, TAB_HEM_SIDE, absf(u))
			var y := lerpf(TAB_TOP, hem, v)
			row.append(_flap_pt(u, y))
			uvr.append(Vector2(u, TAB_TOP - y))
			u2r.append(Vector2(y - hem, _flap_wid(y)))
		rows.append(row)
		uvs.append(uvr)
		uv2s.append(u2r)
	b.grid(rows, func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1), false, uvs, uv2s)
	# the pointed silver plate at its top, under the buckle
	b.group()
	b.paint(Color(0, 0, 1, 1), P_SILVER)
	var y0 := 1.312
	var y1 := 1.165
	var prow := []
	var pu2 := []
	for t: float in _span(y0 - y1, 8):
		var y := lerpf(y0, y1, t)
		var hw := 0.074 * pow(clampf((y - y1) / (y0 - y1), 0.0, 1.0), 0.75) + 0.0005
		var row := []
		var u2 := []
		for s: float in _span(0.14, 6):
			var x := (s * 2.0 - 1.0) * hw
			var e := minf(y0 - y, (hw - absf(x)) * 0.9)
			var p := _flap_pt(x / _flap_wid(y), y)
			row.append(p + Vector3(0, 0, 0.004 + 0.004 * (1.0 - pow(s * 2.0 - 1.0, 2.0)) + _roll(e)))
			u2.append(Vector2(e, 0.0))
		prow.append(row)
		pu2.append(u2)
	b.grid(prow, func(_p: Vector3) -> Vector3: return Vector3(0, 0, 1), false, [], pu2)
	var gy := 1.245
	var gc := _flap_pt(0.0, gy) + Vector3(0, 0, 0.0115)
	_diamond(b, gc, Vector3(0, 0.15, 1), Vector3.UP, 0.011, 0.02, 0.007)
	_cache["flap"] = b.commit()
	return _cache["flap"]


# ================================================================ trousers, knee cops, greaves, boots

static func _greave_d(y: float, a: float) -> float:
	var keel := 0.0055 * g(wrapf(a, -PI, PI), 0.28)
	return 0.0125 + 0.003 * g(y - 0.19, 0.05) + keel + 0.006 * smoothstep(0.17, 0.115, y)


const GREAVE := Vector2(0.115, 0.565)


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(M.rule())
	for side: float in [-1.0, 1.0]:
		# the trousers, down inside the greaves
		b.group()
		b.paint(Color(1, 1, 1, 1), P_TROUSER)
		var rings := []
		for y: float in M.leg_ys(M.LEG_TOP, GREAVE.y - 0.04):
			var ring := []
			for j in 16:
				ring.append(M.leg_point(side, y, TAU * j / 16.0, 0.007 + 0.003 * smoothstep(0.9, 0.7, y)))
			rings.append(ring)
		b.tube(rings, false)
		_greave(b, side)
		_knee_cop(b, side)
		_boot_foot(b, side)
		# fur round the greave's top, under the knee cop
		b.group()
		b.paint(Color(1, 1, 1, 1), P_FUR)
		var frings := []
		var ys := [0.567, 0.558, 0.547, 0.533, 0.52, 0.512]
		var ds := [0.011, 0.021, 0.029, 0.03, 0.023, 0.014]
		for k in ys.size():
			var ring := []
			for j in 18:
				var a := TAU * j / 18.0
				var tuft := 1.0 + 0.28 * K.noise2(j * 0.9 + side * 7.0, k * 1.3 + 4.0)
				ring.append(M.leg_point(side, float(ys[k]), a, float(ds[k]) * tuft))
			frings.append(ring)
		b.tube(frings, false)
		# small ice crystals rising from the back and outside of each heel
		var spikes := [[2.25, 0.14, 0.062, 0.0085], [1.8, 0.118, 0.046, 0.007], [2.7, 0.162, 0.04, 0.0065]]
		for k in spikes.size():
			var e: Array = spikes[k]
			var a: float = e[0]
			var y: float = e[1]
			var root := M.leg_point(side, y, a, _greave_d(y, a) - 0.004)
			var outv := root - M.leg_center(side, y)
			outv.y = 0.0
			outv = outv.normalized()
			b.use(_fixed_rule(M.leg_point(side, y, a, 0.0)))
			_crystal(b, root, outv * 0.62 + Vector3.UP * 0.72 + Vector3(0, 0, -0.22), float(e[3]), float(e[2]), float(e[3]) * 2.4,
					0.4 * k + side)
			b.use(M.rule())
	_cache["legs"] = b.commit()
	return _cache["legs"]


static func _greave(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 0, 1, 1), P_SILVER)
	var L := GREAVE.y - GREAVE.x
	var rings := []
	var uv2s := []
	for t: float in _span(L, 9):
		var y := lerpf(GREAVE.y, GREAVE.x, t)
		var e := minf(t, 1.0 - t) * L
		var ring := []
		for j in 18:
			var a := TAU * j / 18.0
			ring.append(M.leg_point(side, y, a, _greave_d(y, a) + _roll(e)))
		rings.append(ring)
		uv2s.append(Vector2(e, 0.0))
	b.tube(rings, false, uv2s)
	var y := 0.37
	var c := M.leg_point(side, y, 0.0, _greave_d(y, 0.0) + 0.002)
	var n := c - M.leg_center(side, y)
	n.y = 0.0
	_diamond(b, c, n, Vector3.UP, 0.012, 0.028, 0.007)


# The knee cop: a domed plate over the knee with a ridge across its point, an ice diamond on it.
static func _knee_cop(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 0, 1, 1), P_SILVER)
	var y0 := 0.712
	var y1 := 0.548
	var a0 := 1.45
	var arc := 2.0 * a0 * 0.075
	var rows := []
	var uv2s := []
	for t: float in _span(y0 - y1, 5):
		var y := lerpf(y0, y1, t)
		var row := []
		var u2 := []
		for s: float in _span(arc, 6):
			var a := lerpf(-a0, a0, s)
			var ee := maxf(absf(t * 2.0 - 1.0) * 0.9, absf(s * 2.0 - 1.0))
			var e := minf(minf(t, 1.0 - t) * (y0 - y1), minf(s, 1.0 - s) * arc)
			var d := 0.022 + 0.013 * (1.0 - ee * ee) + 0.004 * g(t - 0.5, 0.07) * g(a, 0.9)
			row.append(M.leg_point(side, y, a, d + _roll(e)))
			u2.append(Vector2(e, 0.0))
		rows.append(row)
		uv2s.append(u2)
	var c0 := M.leg_center(side, 0.63) - Vector3(0, 0, 0.03)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c0, false, [], uv2s)
	var kc := M.leg_point(side, 0.655, 0.0, 0.0365)
	_diamond(b, kc, (kc - M.leg_center(side, 0.655)) * Vector3(1, 0.3, 1), Vector3.UP, 0.011, 0.019, 0.007)


# The boot's foot (the Pearly-gates Bouncer's shoe, a touch fuller), plated silver: rings round it, a leather sole under
# it with a raised heel and a gap under the arch.
const SHOE_Z0 := -0.13
const SHOE_Z1 := 0.226
const SHOE_W := [[0.0, 0.037], [0.2, 0.041], [0.45, 0.049], [0.62, 0.052], [0.78, 0.049], [0.9, 0.041], [1.0, 0.028]]
const SHOE_TOP := [[0.0, 0.112], [0.1, 0.122], [0.28, 0.124], [0.42, 0.112], [0.58, 0.084], [0.74, 0.066], [0.88, 0.057], [1.0, 0.044]]
const SOLE_TOP := [[0.0, 0.03], [0.22, 0.03], [0.3, 0.022], [0.45, 0.017], [0.6, 0.014], [1.0, 0.013]]


static func _shoe_end(t: float) -> float:
	return pow(maxf(1.0 - pow(absf(2.0 * t - 1.0), 7.0), 0.0), 0.5)


static func _boot_foot(b, side: float) -> void:
	var x0 := M.HIP_X * side
	var nr := 20
	var ns := 14
	var rings := []
	var srings := []
	for i in nr + 1:
		var t := float(i) / nr
		t = 0.5 - 0.5 * cos(t * PI)
		var z := lerpf(SHOE_Z0, SHOE_Z1, t)
		var re := _shoe_end(t)
		var w := K.curve(SHOE_W, t) * re + 0.0004
		var top := K.curve(SHOE_TOP, t)
		var bot := K.curve(SOLE_TOP, t) - 0.001
		var mid := (top + bot) * 0.5
		var hh := (top - bot) * 0.5 * lerpf(0.4, 1.0, re) + 0.0004
		var xin := 0.004 * smoothstep(0.5, 1.0, t)
		var ring := []
		for j in ns:
			var a := TAU * j / ns
			var cx := cos(a)
			var sy := sin(a)
			var ex := 2.0 / 2.7
			var px := signf(cx) * pow(absf(cx), ex) * w
			var py := signf(sy) * pow(absf(sy), ex if sy > 0.0 else 0.45) * hh
			ring.append(Vector3(x0 + px - xin * side, mid + py, z))
		rings.append(ring)
		var sw := K.curve(SHOE_W, t) * re + 0.0034 * lerpf(0.3, 1.0, re)
		var arch := smoothstep(0.24, 0.3, t) * smoothstep(0.5, 0.42, t)
		var s0 := 0.012 * arch
		var s1 := K.curve(SOLE_TOP, t) + 0.0015
		var sring := []
		for j in 10:
			var corner: Vector2 = [Vector2(1, -1), Vector2(1, -0.2), Vector2(1, 0.6), Vector2(0.92, 1), Vector2(0.5, 1),
					Vector2(-0.5, 1), Vector2(-0.92, 1), Vector2(-1, 0.6), Vector2(-1, -0.2), Vector2(-1, -1)][j]
			sring.append(Vector3(x0 + corner.x * sw - xin * side, lerpf(s0, s1, corner.y * 0.5 + 0.5), z))
		srings.append(sring)
	b.group()
	b.paint(Color(1, 0, 1, 1), P_SILVER)
	var u2 := []
	for i in nr + 1:
		u2.append(Vector2(0.03, 0.0))
	b.tube(rings, true, u2)
	b.group()
	b.paint(Color(1, 1, 1, 0.3), P_LEATHER)
	b.tube(srings, true)


# ================================================================ his crown: a silver halo ring of ice spires

const HALO_R := 0.112
const HALO_CLEAR := 0.05       # its middle over the top of his head (head-bone units)
const HALO_TILT := -0.26       # (radians: its front higher, leaning back)


static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "IceCrown"
	var top := -INF
	var rx := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull_pts:
		top = maxf(top, p.y)
	for p in hull_pts:
		if p.y > top - 0.08:
			rx = maxf(rx, absf(p.x))
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	if hull_pts.is_empty() or rx == 0.0:
		top = 0.38
		rx = 0.12
		z0 = 0.0
		z1 = 0.0
	var k := clampf(rx / 0.115, 0.6, 2.2)
	var holder := Node3D.new()
	holder.name = "Halo"
	holder.position = Vector3(0, top + HALO_CLEAR * k, (z0 + z1) * 0.5 - 0.01 * k)
	holder.rotation.x = HALO_TILT
	holder.scale = Vector3.ONE * k
	n.add_child(holder)
	var mi := MeshInstance3D.new()
	mi.name = "Ice"
	mi.mesh = _crown_mesh()
	mi.material_override = material(str(H.PALETTE["skin"]), false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)
	return n


# The ring in its own frame (round the origin in the xz plane, +z his front): a rolled silver band with a fine wire
# inside it, ice stones set round it, and ice spires standing out of it fanned like a sunburst, the tallest at the
# front between two leaning ones; little silver points between the spires.
static func _crown_mesh() -> ArrayMesh:
	if _cache.has("crown"):
		return _cache["crown"]
	var b := K.Bag.new()
	b.use(["head"])
	var segs := 40
	b.paint(Color(0, 0, 0.4, 0.5), P_SILVER)
	for ring in 2:
		var R := HALO_R if ring == 0 else HALO_R * 0.9
		var rr := Vector2(0.0074, 0.0056) if ring == 0 else Vector2(0.0024, 0.0024)
		var rows := []
		var sides := 6 if ring == 0 else 4
		for i in sides + 1:
			var a := TAU * i / sides
			var row := []
			for j in segs:
				var ph := TAU * j / segs
				var radial := Vector3(sin(ph), 0.0, cos(ph))
				row.append(radial * (R + cos(a) * rr.x) + Vector3(0, sin(a) * rr.y, 0))
			rows.append(row)
		b.group()
		var RR := R
		b.grid(rows, func(p: Vector3) -> Vector3: return p - Vector3(p.x, 0.0, p.z).normalized() * RR, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41213
	var n := 14
	for i in n:
		var a := TAU * float(i) / n
		var back := smoothstep(0.0, PI, absf(wrapf(a, -PI, PI)))
		var d := Vector3(sin(a), 0, cos(a))
		var h := lerpf(0.07, 0.03, pow(back, 0.6)) * (1.0 + 0.12 * rng.randf_range(-1.0, 1.0))
		var r := lerpf(0.0085, 0.006, back)
		if i == 0:
			h = 0.125
			r = 0.0115
		var axis := (Vector3.UP + d * 0.42 + Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05))).normalized()
		_crystal(b, d * (HALO_R + 0.002) - Vector3(0, 0.003, 0), axis, r, h, r * 2.3, rng.randf() * TAU)
		# a shorter one and a silver point between this and the next
		var a2 := a + TAU * 0.5 / n
		var back2 := smoothstep(0.0, PI, absf(wrapf(a2, -PI, PI)))
		var d2 := Vector3(sin(a2), 0, cos(a2))
		var axis2 := (Vector3.UP + d2 * 0.6 + Vector3(rng.randf_range(-0.06, 0.06), 0, 0)).normalized()
		_crystal(b, d2 * (HALO_R + 0.002), axis2, 0.005, lerpf(0.04, 0.02, back2) * (1.0 + 0.15 * rng.randf_range(-1.0, 1.0)),
				0.012, rng.randf() * TAU)
		# an ice stone on the band under each spire
		_diamond(b, d * (HALO_R + 0.005), d, Vector3.UP, 0.0038, 0.0052, 0.003, false)
	# two crystals leaning out either side of the tallest
	for s: float in [-1.0, 1.0]:
		var a := 0.13 * s
		var d := Vector3(sin(a), 0, cos(a))
		_crystal(b, d * (HALO_R + 0.002), (Vector3.UP + d * 0.35 + Vector3(0.45 * s, 0, 0)).normalized(), 0.0072, 0.07, 0.016, 0.4 * s)
	_cache["crown"] = b.commit_rigid()
	return _cache["crown"]


# ================================================================ his wings: frosted feathers running on into ice

const WING_ROOT := Vector3(0.09, 1.72, -0.148)
const WING_SCALE := 1.36
const G_ELBOW := Vector2(0.2, 0.32)
const G_WRIST := Vector2(0.44, 0.68)
const G_HAND := Vector2(0.68, 0.64)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := K.material("season_winter_wing_b", WING_SHADER, {"white_col": _c("#fbfdff"), "frost_col": _c("#d4e6f6"),
			"shade_col": _c("#b9cadb"), "ice_col": _c(PALETTE["ice"]), "ice_deep_col": _c(PALETTE["ice_deep"]),
			"silver_col": _c(PALETTE["plate"])})
	var ice := K.material("season_winter_ice_b", ICE_SHADER, {"ice_col": _c(PALETTE["ice"]), "ice_deep_col": _c(PALETTE["ice_deep"])})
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
			if meshes[k + 3] != null:
				var im := MeshInstance3D.new()
				im.name = "IceShards"
				im.mesh = meshes[k + 3]
				im.material_override = ice
				im.position = -(joints[k] as Vector3)
				im.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				sec.add_child(im)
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


static var _edge_pts := PackedVector2Array()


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
	return Vector2(0.75 * (1.0 - smoothstep(0.015, 0.13, d)) + 0.12 * smoothstep(0.1, 0.0, q.x) * smoothstep(-0.2, 0.1, q.y),
			smoothstep(0.08, 0.38, d))


# One feather (the Pearly-gates Bouncer's vane): UV = (across -1..1, along 0..1), UV2 = (seed, length),
# COLOR = (pos, paleness above, depth in the wing, 1), part = kind (0 primary, 1 secondary, 2 covert).
static func _vane(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, outer: float, z: float, shape: int,
		kind: float, seed: float, pos: float, us: Array, vs: Array, cup: float, drop: float, curve := 0.0, em := 0.0) -> void:
	b.group()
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
			var f := _fields(q)
			b.paint(Color(pos, f.x, f.y, 1.0), kind)
			row.append(b.add(_wing_warp(Vector3(q.x * side, q.y, zz)) * WING_SCALE, Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in us.size() - 1:
		for j in vs.size() - 1:
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], Vector3.FORWARD)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], Vector3.FORWARD)


# An icicle hanging from `root` (the wing's plane) along `dir`: a six-sided cone, wobbling a little (UV.y along it).
static func _icicle(b, side: float, root: Vector2, dir: Vector2, len: float, r: float, z: float) -> void:
	var path := []
	for k in 4:
		var t := float(k) / 3.0
		var q := root + dir * len * t
		path.append(_wing_warp(Vector3(q.x * side, q.y, z)) * WING_SCALE)
	b.paint(Color(0, 0, 0, 1), 4.0)
	b.group()
	b.round_tube(path, Vector3.BACK, 5, func(t: float) -> float: return r * WING_SCALE * (1.0 - t * 0.94) * (1.0 + 0.18 * sin(t * 17.0)))


# A flat ice shard in the wing's plane from `root` along `dir`: a lozenge section (hw half wide, th half thick) widest
# a third of the way, coming to a point; every face flat (UV.y along it).
static func _shard(b, side: float, root: Vector2, dir: Vector2, len: float, hw: float, th: float, z: float) -> void:
	var perp := Vector2(-dir.y, dir.x)
	var secs := [[0.0, 0.55], [0.35, 1.0], [1.0, 0.0]]
	var pts := []
	for e: Array in secs:
		var c := root + dir * len * float(e[0])
		var w := hw * float(e[1])
		var ring := []
		for k in 4:
			var q: Vector2 = c + perp * w * [1.0, 0.0, -1.0, 0.0][k]
			var zz: float = z + th * float(e[1]) * float([0.0, 1.0, 0.0, -1.0][k])
			ring.append(_wing_warp(Vector3(q.x * side, q.y, zz)) * WING_SCALE)
		pts.append(ring)
	b.paint(Color(0, 0, 0, 1), 4.0)
	for s in 2:
		for k in 4:
			var k2 := (k + 1) % 4
			var p0: Vector3 = pts[s][k]
			var p1: Vector3 = pts[s][k2]
			var p2: Vector3 = pts[s + 1][k2]
			var p3: Vector3 = pts[s + 1][k]
			var cen: Vector3 = ((pts[s][0] as Vector3) + (pts[s][2] as Vector3) + (pts[s + 1][0] as Vector3) + (pts[s + 1][2] as Vector3)) * 0.25
			var out := (p0 + p1 + p2 + p3) * 0.25 - cen
			b.group()
			var u0 := float(secs[s][0])
			var u1 := float(secs[s + 1][0])
			var i0: int = b.add(p0, Vector2(0.0, u0), Vector2(0.3, len))
			var i1: int = b.add(p1, Vector2(1.0, u0), Vector2(0.3, len))
			var i2: int = b.add(p2, Vector2(1.0, u1), Vector2(0.3, len))
			var i3: int = b.add(p3, Vector2(0.0, u1), Vector2(0.3, len))
			b.tri(i0, i1, i2, out)
			b.tri(i0, i2, i3, out)


const US_PRIMARY := [0.0, 0.12, 0.28, 0.44, 0.58, 0.7, 0.8, 0.88, 0.94, 0.98, 1.0]
const US_SECONDARY := [0.0, 0.22, 0.44, 0.64, 0.8, 0.9, 0.96, 1.0]
const US_COVERT := [0.0, 0.55, 0.86, 1.0]
const VS_FLIGHT := [-1.0, -0.3, 0.3, 1.0]
const VS_COVERT := [-1.0, 0.0, 1.0]


# [Arm, Forearm, Hand feathers, Arm, Forearm, Hand ice (null where there is none)]
static func _wing_meshes(side: float) -> Array:
	var key := "wing_%d" % int(side)
	if _cache.has(key):
		return _cache[key]
	var bags := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	var ices := [K.Bag.new(), K.Bag.new(), K.Bag.new()]
	for bg in bags + ices:
		bg.use(["chest"])
	# ---- primaries: ten, from the hand, fanned, the outer ones longest; the outer seven run on into ice shards
	for i in 10:
		var s := float(i) / 9.0
		var t := lerpf(T_WRIST + 0.01, 0.985, s)
		var root := _edge(t) + _edge_dn(t) * 0.022
		var a := lerpf(-1.38, -0.56, pow(s, 0.95))
		var len := lerpf(0.52, 0.84, s) - 0.07 * pow(s, 5.0)
		var z := (0.001 + 0.007 * s) * _thick(t)
		var dir := Vector2(cos(a), sin(a))
		_vane(bags[2], side, root, dir, len, 0.045, 0.5, z, 0, 0.0, K.hash1(i + 0.5), s, US_PRIMARY, VS_FLIGHT,
				0.008, 0.045 * len * _thick(t), 0.03, smoothstep(0.6, 1.0, s))
		var tip_z := z + 0.045 * len * _thick(t) * 0.85
		var perp := Vector2(-dir.y, dir.x)
		if i >= 3:
			var sl := len * lerpf(0.3, 0.42, s)
			var at := root + dir * len * 0.74 - perp * len * 0.03 * 0.55
			var bend := (dir - perp * 0.06).normalized()
			_shard(ices[2], side, at, bend, sl, 0.024 + 0.006 * s, 0.006, tip_z)
			if i % 2 == 0:
				# a shorter shard splitting off beside it
				_shard(ices[2], side, at + dir * sl * 0.25, (dir + perp * 0.32).normalized(), sl * 0.5, 0.013, 0.004, tip_z + 0.002)
		if i in [1, 3, 5]:
			# an icicle hanging from its trailing edge
			var hang := root + dir * len * 0.62 - perp * 0.02
			_icicle(ices[2], side, hang, Vector2(0.0, -1.0), 0.07 + 0.03 * K.hash1(i * 5.3), 0.0062, tip_z)
	# ---- crystals along the hand's leading edge
	for k in 4:
		var t := lerpf(T_WRIST + 0.02, 0.9, float(k) / 3.0)
		var up := -_edge_dn(t)
		var tg := (_edge(minf(t + 0.01, 1.0)) - _edge(maxf(t - 0.01, 0.0))).normalized()
		_shard(ices[2], side, _edge(t) + up * 0.01, (up * 0.8 + tg * 0.6).normalized(), [0.08, 0.11, 0.09, 0.065][k], 0.016, 0.006, 0.0)
	# ---- secondaries and tertials, an icicle hanging from every other one's tip
	for i in 21:
		var f := float(i) / 20.0
		var t := lerpf(T_WRIST - 0.015, 0.025, f)
		var root := _edge(t) + _edge_dn(t) * 0.045
		var a := _dir_a(t)
		var len := lerpf(0.5, 0.45, smoothstep(0.0, 0.6, f)) + 0.05 * smoothstep(0.75, 1.0, f)
		var out := smoothstep(0.06, 0.3, root.x)
		var z := (-0.002 + _stagger(t, 1.0)) * _thick(t)
		var dir := Vector2(cos(a), sin(a))
		_vane(bags[_sec(t)], side, root, dir, len, 0.05, 0.78, z, 1, 1.0, K.hash1(i + 20.5), f, US_SECONDARY,
				VS_FLIGHT, 0.006, 0.035 * len * out, 0.015)
		if i % 2 == 1 and i < 18:
			var perp := Vector2(-dir.y, dir.x)
			var tip := root + dir * len * 0.93 - perp * len * 0.015 * 0.86
			_icicle(ices[_sec(t)], side, tip, (dir + Vector2(0, -0.6)).normalized(), 0.05 + 0.05 * K.hash1(i * 3.1),
					0.0058, z + 0.035 * len * out * 0.9)
	# ---- coverts, above (face 1) and beneath (face -1)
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
				continue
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
	for bg in ices:
		out.append(bg.commit_rigid() if bg.idx.size() > 0 else null)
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
			var aw := 0.021 * lerpf(1.0, 0.6, smoothstep(0.5, 1.0, t)) * endk
			var az := 0.047 * _thick(t) * endk
			var cen := e + dn * 0.012
			var row := []
			for j in sides:
				var ph := TAU * j / sides
				var q := cen + dn * aw * cos(ph)
				var f := _fields(q)
				b.paint(Color(t, f.x, f.y, smoothstep(0.35, -0.35, sin(ph))), 3.0)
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


# A colour written as seen, for a vec3 uniform (Godot linearises a Color sent to one; the shaders convert once).
static func _c(hex) -> Color:
	return Color(str(hex)).linear_to_srgb()


# Frosted white feathers going ice blue toward their ends, the primaries' last stretch frozen clear (their shards are
# ICE_SHADER's), rime along the vanes' edges. No glints of their own light: nothing on a beating wing may flash.
const WING_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 white_col; uniform vec3 frost_col; uniform vec3 shade_col; uniform vec3 ice_col; uniform vec3 ice_deep_col;
uniform vec3 silver_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
}

float hu(int a, int b) {
	uint h = uint(a + 65536) * 73856093u ^ uint(b + 65536) * 19349663u;
	h ^= h >> 13u; h *= 1540483477u; h ^= h >> 15u;
	return float(h & 16777215u) / 16777215.0;
}
float h1(float n) { return hu(int(floor(n)), 17); }

vec3 icec(vec3 n, vec3 v, mat4 ivm, float depth) {
	vec3 rv = (ivm * vec4(reflect(-v, n), 0.0)).xyz;
	float sky = smoothstep(-0.2, 0.9, rv.y);
	float fres = pow(1.0 - clamp(abs(dot(n, v)), 0.0, 1.0), 2.0);
	vec3 c = mix(ice_deep_col, ice_col, 0.45 + 0.35 * sky - 0.25 * depth);
	return mix(c, vec3(1.0), fres * 0.55);
}

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float seed = sl.x;
	float len = sl.y;
	float deep = vc.b;
	bool top = FRONT_FACING;
	vec3 nv = normalize(NORMAL);
	vec3 col;
	float ice = 0.0;
	if (kind > 2.5) {
		// the leading edge: soft white, tiny feathers over it in offset scallops
		col = mix(white_col, frost_col, 0.15);
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(sp.x));
		col *= mix(0.95 + 0.06 * smoothstep(0.15, 0.5, sc), 0.98, scf);
	} else {
		float av = abs(v);
		// white at the root to a cold blue toward the end; flight feathers bluer
		float cool = smoothstep(0.25, 1.0, u) * (kind < 1.5 ? 0.75 : 0.35) + 0.25 * deep;
		col = mix(white_col, frost_col, clamp(cool, 0.0, 1.0));
		if (!top) { col = mix(col, shade_col, 0.2 + 0.25 * deep); }
		float ph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(ph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.97 + 0.04 * barbs;
		// the quill: a fine silver line
		float rw = mix(0.03, 0.008, u);
		float rl = (1.0 - smoothstep(rw, rw + 2.0 * fwidth(v), av)) * (1.0 - smoothstep(0.75, 0.95, u));
		col = mix(col, silver_col * 0.92, rl * 0.55);
		// rime along the vane's edge
		float rime = smoothstep(0.72, 0.98, av) * (0.5 + 0.5 * smoothstep(0.3, 0.8, u));
		col = mix(col, vec3(1.0), rime * 0.45);
		col *= 1.0 - 0.12 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.7 : 1.0);
		col *= 0.975 + 0.04 * h1(seed * 2900.0);
		if (kind < 0.5) {
			// a primary's last stretch frozen: clear ice, its edge ragged
			float edge = 0.76 - 0.04 * h1(seed * 1300.0) + 0.025 * sin(av * 9.0 + seed * 20.0);
			ice = smoothstep(edge - 0.02, edge + 0.02, u);
			float line = exp(-pow(abs((u - edge) / 0.018), 2.0));
			col = mix(col, vec3(1.0), line * 0.5);
			vec3 ic = icec(nv, VIEW, INV_VIEW_MATRIX, 0.5 - 0.5 * av);
			float fc = h1(floor(u * 18.0 + v * 2.5) + seed * 6100.0);
			ic *= 0.9 + 0.18 * fc;
			col = mix(col, ic, ice);
		} else if (kind < 1.5) {
			// a secondary's tip frosted blue
			col = mix(col, mix(frost_col, ice_col, 0.5), smoothstep(0.86, 0.98, u) * 0.6);
		}
	}
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = mix(0.82, 0.12, ice);
	SPECULAR = mix(0.3, 0.7, ice);
	METALLIC = 0.0;
	BACKLIGHT = mix(vec3(0.3, 0.31, 0.33), pow(ice_col, vec3(2.2)) * 0.5, ice);
	RIM = 0.25;
	RIM_TINT = 0.5;
}
"""


# The wings' shards and icicles: see-through ice, bluer in its heart and root, whiter at its rims (by the view), only a
# breath of its own light.
const ICE_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, diffuse_burley;
uniform vec3 ice_col; uniform vec3 ice_deep_col;
varying float along;

void vertex() {
	along = UV.y;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float facing = clamp(abs(dot(n, VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - facing, 2.0);
	vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
	float sky = smoothstep(-0.2, 0.9, rv.y);
	vec3 c = mix(ice_deep_col, ice_col, clamp(0.3 + 0.4 * sky + 0.3 * along, 0.0, 1.0));
	c = mix(c, vec3(0.96, 0.99, 1.0), fres * 0.6);
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ALPHA = clamp(0.42 + 0.42 * fres + 0.12 * (1.0 - along), 0.0, 0.9);
	ROUGHNESS = 0.1;
	SPECULAR = 0.6;
	METALLIC = 0.0;
	EMISSION = pow(ice_col, vec3(2.2)) * 0.05;
	BACKLIGHT = pow(ice_col, vec3(2.2)) * 0.35;
	RIM = 0.2;
}
"""


# ================================================================ the material

static func material(skin: String, two_sided: bool) -> ShaderMaterial:
	var params := {"skin_col": _c(skin)}
	for k in PALETTE:
		if k != "skin":
			params[k + "_col"] = _c(PALETTE[k])
	return K.material("season_winter_b" + ("2" if two_sided else ""),
			("shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")) + SHADER, params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 plate_col; uniform vec3 plate_dark_col; uniform vec3 plate_hi_col; uniform vec3 engrave_col;
uniform vec3 navy_col; uniform vec3 navy_dark_col; uniform vec3 quilt_hi_col;
uniform vec3 coat_col; uniform vec3 coat_dark_col; uniform vec3 flap_col; uniform vec3 frost_col; uniform vec3 lining_col;
uniform vec3 fur_col; uniform vec3 fur_shade_col;
uniform vec3 ice_col; uniform vec3 ice_deep_col;
uniform vec3 leather_col; uniform vec3 leather_dark_col;
uniform vec3 trouser_col; uniform vec3 sole_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying vec2 uv2v;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	uv2v = UV2;
}

// whole-number lattice hashes (never the sin hash)
float hu(ivec3 p) {
	uvec3 q = uvec3(p + ivec3(65536));
	uint h = q.x * 73856093u ^ q.y * 19349663u ^ q.z * 83492791u;
	h ^= h >> 13u; h *= 1540483477u; h ^= h >> 15u;
	return float(h & 16777215u) / 16777215.0;
}
float h3(vec3 p) { return hu(ivec3(floor(p))); }
float h2(vec2 p) { return hu(ivec3(ivec2(floor(p)), 5)); }
float h1(float n) { return hu(ivec3(int(floor(n)), 3, 11)); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
// a thread line d metres from its middle, w its half width: fades to a faint average where it would shimmer
float thread(float d, float w) {
	float fw = max(fwidth(d), 1e-5);
	float l = 1.0 - smoothstep(w - fw, w + fw, d);
	return mix(l, 0.25 * (1.0 - smoothstep(0.0, w * 30.0, d)), smoothstep(w * 0.8, w * 3.0, fw));
}

// polished silver: the room's light faked from the reflected view (no mirror of the flat preview sky)
vec3 silverc(vec3 n, vec3 view, mat4 ivm) {
	vec3 rv = (ivm * vec4(reflect(-view, n), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.8, rv.y);
	float fres = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	vec3 c = mix(plate_dark_col, plate_col, 0.3 + 0.7 * sky);
	return mix(c, plate_hi_col, fres * 0.35 + 0.16 * pow(sky, 6.0));
}

vec3 icec(vec3 n, vec3 v, mat4 ivm, float depth) {
	vec3 rv = (ivm * vec4(reflect(-v, n), 0.0)).xyz;
	float sky = smoothstep(-0.2, 0.9, rv.y);
	float fres = pow(1.0 - clamp(abs(dot(n, v)), 0.0, 1.0), 2.0);
	vec3 c = mix(ice_deep_col, ice_col, 0.45 + 0.35 * sky - 0.3 * depth);
	return mix(c, vec3(1.0), fres * 0.6);
}

// where a pattern is laid out on the body: round the torso, along an arm, down a leg (COLOR.r 0 / 0.5 / 1), in metres
vec2 lay(vec3 p, float kind) {
	if (kind < 0.25) { return vec2(atan(abs(p.x), p.z) * 0.17, p.y); }
	if (kind < 0.75) { return vec2(abs(p.x), atan(p.z, p.y - 1.821) * 0.075); }
	return vec2(atan(abs(p.x) - 0.145, p.z) * 0.065, p.y);
}

// frosted swirl engraving: C-scrolls (log spirals, open-tailed) scattered over a warped grid of cells ~5 cm across;
// the distance (m) from q to the nearest scroll's line
float scroll_d(vec2 q) {
	vec2 s = q * 20.0;
	s += (vec2(n2(s * 0.3), n2(s * 0.3 + 17.0)) - 0.5) * 1.6;
	vec2 c = floor(s);
	float d = 9.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 cell = c + vec2(float(i), float(j));
			float h = h2(cell);
			vec2 o = cell + 0.5 + (vec2(h2(cell + vec2(31.0, 7.0)), h2(cell + vec2(5.0, 57.0))) - 0.5) * 0.6;
			vec2 p = s - o;
			float dir = h > 0.5 ? 1.0 : -1.0;
			float a0 = h * 6.2832;
			float th = dir * atan(p.y, p.x) - a0;
			float r = max(length(p), 1e-4);
			float phi0 = log(r / 0.1) / 0.24;
			float k = floor((phi0 - th) / 6.2832 + 0.5);
			float phi = clamp(th + k * 6.2832, 0.0, 7.0);
			float ang = dir * (phi + a0);
			vec2 sp = 0.1 * exp(0.24 * phi) * vec2(cos(ang), sin(ang));
			d = min(d, length(p - sp));
		}
	}
	return d / 20.0;
}

// frost ferns growing out of a line: q.x out from it (>= 0), q.y along it; `reach` the fronds' length
float fern_d(vec2 q, float per, float reach) {
	float d = 1.0;
	float cell = floor(q.y / per);
	for (int k = 0; k < 3; k++) {
		float ck = cell - float(k);
		float hs = h1(ck * 3.0 + 11.0);
		float L = reach * (0.55 + 0.45 * hs);
		vec2 o = vec2(0.0, ck * per + per * 0.3 * h1(ck * 7.0 + 2.0));
		vec2 dir = normalize(vec2(1.0, 0.55 + 0.35 * h1(ck * 5.0 + 4.0)));
		vec2 nrm = vec2(-dir.y, dir.x);
		d = min(d, seg_d(q, o, o + dir * L));
		for (int j = 1; j <= 3; j++) {
			float t = float(j) * 0.24;
			vec2 at = o + dir * L * t;
			float tl = L * 0.32 * (1.0 - t * 0.7);
			d = min(d, seg_d(q, at, at + normalize(dir + nrm * 1.1) * tl));
			d = min(d, seg_d(q, at, at + normalize(dir - nrm * 1.1) * tl * 0.8));
		}
	}
	return d;
}

// a six-armed snowflake: the distance from q (metres from its middle) to its lines; r its reach
float flake_d(vec2 q, float r) {
	float seg = 3.14159265 / 3.0;
	float ang = atan(q.y, q.x);
	ang = mod(ang + seg * 0.5, seg) - seg * 0.5;
	float len = length(q);
	vec2 p = vec2(cos(ang), abs(sin(ang))) * len;
	float d = seg_d(p, vec2(0.0), vec2(r, 0.0));
	d = min(d, seg_d(p, vec2(r * 0.42, 0.0), vec2(r * 0.66, r * 0.2)));
	d = min(d, seg_d(p, vec2(r * 0.68, 0.0), vec2(r * 0.84, r * 0.12)));
	return d;
}

// fine wool, a twill on the diagonal (faded where it would shimmer)
vec3 wool(vec3 base, vec3 p) {
	float tw = 0.5 + 0.5 * sin((p.y * 0.7 + (p.x + p.z) * 0.7) * 2400.0);
	tw = mix(tw, 0.5, smoothstep(0.3, 1.0, fwidth(p.y * 1700.0)));
	float blot = n3(p * 26.0);
	return base * (0.955 + 0.03 * tw + 0.03 * blot);
}

// navy quilting: puffed diamonds between stitched lines on both diagonals
vec3 quilt(vec2 q) {
	float per = 0.026;
	vec2 dq = vec2(q.x + q.y, q.x - q.y) / per;
	vec2 f = abs(fract(dq) - 0.5);
	float edge = min(0.5 - f.x, 0.5 - f.y) * per;
	float fade = smoothstep(0.25, 0.8, fwidth(dq.x));
	float puff = smoothstep(0.0, 0.008, edge);
	vec3 c = mix(navy_dark_col, navy_col, 0.45 + 0.55 * puff);
	float along = (0.5 - f.x < 0.5 - f.y) ? dq.y : dq.x;
	float stitch = thread(edge, 0.0006) * step(0.45, fract(along * 7.0));
	c = mix(c, quilt_hi_col, stitch * 0.7);
	return mix(c, mix(navy_dark_col, navy_col, 0.8), fade);
}

// fur: soft clumps, strands running down it, bright at its edges
vec3 furc(vec3 p, vec3 wn, float facing) {
	float clump = 0.6 * n3(p * vec3(160.0, 90.0, 160.0)) + 0.4 * n3(p * vec3(45.0, 30.0, 45.0));
	float sp = 600.0;
	float strands = n3(vec3(p.x * sp, p.y * 110.0, p.z * sp));
	strands = mix(strands, 0.5, smoothstep(0.3, 1.0, fwidth(p.x * sp)));
	vec3 c = mix(fur_shade_col, fur_col, 0.68 + 0.32 * smoothstep(0.25, 0.75, clump)) * (0.9 + 0.13 * strands);
	c = mix(c, vec3(1.0), pow(max(1.0 - facing, 0.0), 1.6) * 0.4);
	return c * (0.85 + 0.15 * smoothstep(-0.6, 0.6, wn.y));
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.8;
	float spec = 0.3;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.1;
	vec3 nv = normalize(NORMAL);
	vec3 wn = (INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz;
	float a = vcol.a;
	float facing = clamp(dot(nv, VIEW), 0.0, 1.0);
	float fres = pow(1.0 - facing, 2.0);
	if (part < 0.5) {
		c = skin_col * (0.97 + 0.05 * n3(rp * 120.0));
		rough = 0.55;
		spec = 0.4;
		back = skin_col * vec3(0.55, 0.22, 0.16) * 0.3;
		rim = 0.15;
	} else if (part < 1.5) {
		// the gambeson
		if (a < 0.75) {
			// the stand collar: plain navy wool, a frost-white thread round its top
			c = wool(navy_col, rp) * (0.9 + 0.1 * pow(facing, 0.5));
			float top = 1.934 - 0.017 * pow(clamp(0.5 + 0.5 * rp.z / 0.09, 0.0, 1.0), 2.0);
			c = mix(c, frost_col, thread(abs(rp.y - (top - 0.006)), 0.0009));
		} else if (vcol.r < 0.25 && rp.y < 1.3) {
			// below the belt: his trousers' top
			c = wool(trouser_col, rp);
		} else {
			c = quilt(lay(rp, vcol.r));
			if (vcol.r < 0.25 && rp.z > 0.03 && rp.y > 1.33 && rp.y < 1.5) {
				// frost embroidery on his belly, ferns growing out of a line down his middle
				float px = abs(rp.x);
				float emb = thread(px, 0.0009);
				emb = max(emb, thread(fern_d(vec2(px - 0.003, rp.y), 0.02, 0.045), 0.0007));
				emb = max(emb, thread(flake_d(vec2(rp.x, rp.y - 1.4), 0.024), 0.0008));
				c = mix(wool(navy_col, rp), frost_col, emb * 0.9);
			}
			c *= 0.9 + 0.1 * pow(facing, 0.5);
		}
		rough = 0.85;
		back = vec3(0.1);
	} else if (part < 2.5) {
		c = furc(rp, wn, facing);
		rough = 0.95;
		spec = 0.15;
		back = fur_col * 0.3;
		rim = 0.45;
	} else if (part < 3.5) {
		c = silverc(nv, VIEW, INV_VIEW_MATRIX);
		metal = 0.6;
		rough = 0.3;
		spec = 0.6;
		if (vcol.b < 0.6) {
			// the halo's band: frosted bright silver (seen edge-on it mirrored the dark ground)
			c = mix(c, plate_hi_col * 0.92, 0.45);
			metal = 0.35;
			rough = 0.4;
		}
		if (a > 0.75) {
			float e = uv2v.x;
			// the rolled rim polished bright; an ice-blue inlay line round inside it; swirls engraved and frosted inside that
			float bead = exp(-pow(abs((e - 0.0048) / 0.0032), 2.0));
			float inlay = thread(abs(e - 0.0125), 0.0011);
			vec2 q = lay(rp, vcol.r);
			float sd = scroll_d(q);
			float fw = fwidth(q.x * 20.0) + fwidth(q.y * 20.0);
			float far_ = smoothstep(0.35, 1.1, fw);
			float groove = thread(sd, 0.0011) * smoothstep(0.016, 0.02, e);
			float frost = exp(-sd / 0.0045) * smoothstep(0.016, 0.022, e);
			groove = mix(groove, 0.12 * smoothstep(0.016, 0.02, e), far_);
			frost = mix(frost, 0.25 * smoothstep(0.016, 0.022, e), far_);
			c = mix(c, mix(c, vec3(0.93, 0.97, 1.0), 0.55), frost * 0.5 * (1.0 - bead));
			rough = mix(rough, 0.5, frost * 0.6);
			c = mix(c, engrave_col * (0.55 + 0.45 * facing), groove * 0.8);
			c = mix(c, icec(nv, VIEW, INV_VIEW_MATRIX, 0.4), inlay * (1.0 - far_ * 0.5));
			metal *= 1.0 - 0.6 * max(groove, inlay);
			emit += ice_col * inlay * 0.06;
			c = mix(c, silverc(nv, VIEW, INV_VIEW_MATRIX) * 1.05, bead * 0.6);
			rough = mix(rough, 0.16, bead);
		}
		if (vcol.r > 0.75 && rp.y < 0.13 && rp.z > 0.03 && rp.z < 0.19) {
			// the boot's lames across the instep: a dark joint, the next lame's edge bright behind it
			float lz = (rp.z - 0.035) / 0.05;
			float d = abs(fract(lz + 0.5) - 0.5) * 0.05;
			c = mix(c, plate_dark_col * 0.55, thread(d, 0.0008) * 0.85);
			c = mix(c, plate_hi_col, exp(-pow(abs((fract(lz) - 0.1) / 0.06), 2.0)) * 0.25);
		}
	} else if (part < 4.5) {
		// ice: deep blue in its heart, clear toward its points and white at its rims, a few flaws inside
		c = icec(nv, VIEW, INV_VIEW_MATRIX, 1.0 - a);
		float fl = n3(rp * 160.0);
		c += vec3(0.07, 0.09, 0.11) * smoothstep(0.62, 0.8, fl);
		emit = ice_col * (0.08 + 0.07 * a);
		rough = 0.06;
		spec = 0.85;
		back = ice_col * 0.5;
		rim = 0.3;
	} else if (part < 5.5) {
		c = wool(trouser_col, rp) * (0.85 + 0.15 * smoothstep(-0.6, 0.6, wn.y));
		c = mix(trouser_col * 0.7, c, 0.6 + 0.4 * pow(facing, 0.5));
		rough = 0.85;
		back = vec3(0.12);
	} else if (part < 6.5) {
		if (a > 0.4 && a < 0.6 && abs(rp.x) > 1.088) {
			// the fingerless gloves leave his fingers bare
			c = skin_col * (0.97 + 0.05 * n3(rp * 120.0));
			rough = 0.55;
			spec = 0.4;
			back = skin_col * vec3(0.55, 0.22, 0.16) * 0.3;
		} else if (a < 0.4) {
			c = mix(sole_col, leather_dark_col, 0.3) * (0.9 + 0.1 * n3(rp * 200.0));
			rough = 0.7;
		} else {
			// brown leather: a pebbled grain, darker in its creases, a little sheen
			float grain = n3(rp * 420.0) * 0.6 + n3(rp * 90.0) * 0.4;
			c = mix(leather_dark_col, leather_col, 0.55 + 0.45 * grain);
			c = mix(c, c * 1.35, fres * 0.4);
			rough = 0.55;
			spec = 0.35;
		}
	} else {
		if (!FRONT_FACING) {
			// the lining: pale ice-blue satin quilted in small diamonds
			vec2 dq = vec2(rp.x + rp.y, rp.x - rp.y) * 55.0 + vec2(rp.z * 55.0);
			float qq = min(abs(fract(dq.x) - 0.5), abs(fract(dq.y) - 0.5));
			qq = mix(smoothstep(0.0, 0.08, qq), 1.0, smoothstep(0.2, 0.8, fwidth(dq.x)));
			c = lining_col * (0.8 + 0.12 * qq + 0.2 * fres);
			rough = 0.42;
			spec = 0.45;
			back = vec3(0.15);
		} else {
			float emb = 0.0;
			float face_w = 0.0;
			if (a > 0.85) {
				// the front flap: blue wool, a frost-white border, a thread inside it, ferns down its middle, a snowflake
				c = wool(flap_col, rp);
				float ex = (1.0 - abs(UV.x)) * uv2v.y;
				float ey = uv2v.x;
				float m = min(ex, ey);
				face_w = inside(m - 0.011);
				emb = max(emb, thread(abs(m - 0.016), 0.0009));
				float down = UV.y;
				emb = max(emb, thread(fern_d(vec2(abs(UV.x) * uv2v.y, down), 0.03, 0.05), 0.0008) * step(0.17, down) * step(0.03, m));
				emb = max(emb, thread(abs(UV.x) * uv2v.y, 0.0008) * step(0.17, down) * step(0.03, m));
				emb = max(emb, thread(flake_d(vec2(UV.x * uv2v.y, down - 0.1), 0.036), 0.001));
			} else if (a > 0.75) {
				// the coat skirt: frost-white facing down its front edges and round its hem; ferns creep out of it, a row
				// of snowflakes over the hem; frost gathering toward the hem
				c = wool(coat_col, rp);
				c = mix(coat_dark_col, c, 0.6 + 0.4 * pow(facing, 0.5));
				float frostn = smoothstep(0.62, 0.42, rp.y) * (0.5 + 0.5 * n3(rp * vec3(40.0, 14.0, 40.0)));
				c = mix(c, mix(c, frost_col, 0.45), frostn * 0.6);
				float L = UV2.x;
				float e = min(UV.x, L - UV.x);
				float hh = rp.y - 0.42;
				float m = min(e - 0.045, hh - 0.06);
				face_w = inside(m);
				emb = max(emb, thread(abs(m - 0.004), 0.0011));
				float reach_f = mix(0.03, 0.075, smoothstep(1.25, 0.55, rp.y));
				emb = max(emb, thread(fern_d(vec2(e - 0.05, rp.y), 0.026, reach_f), 0.0008) * step(0.048, e) * step(0.06, hh));
				emb = max(emb, thread(fern_d(vec2(hh - 0.065, UV.x), 0.03, 0.08), 0.0008) * step(0.06, hh) * step(0.045, e));
				float sp = 0.13;
				float fx = UV.x - sp * (floor(UV.x / sp) + 0.5);
				float fd = flake_d(vec2(fx, hh - 0.2), 0.028);
				float fx2 = UV.x + sp * 0.5 - sp * (floor((UV.x + sp * 0.5) / sp) + 0.5);
				fd = min(fd, flake_d(vec2(fx2, hh - 0.31), 0.016));
				emb = max(emb, thread(fd, 0.0011) * step(0.1, e));
				c *= 1.0 - 0.06 * smoothstep(0.3, 1.0, sin(UV.x * 40.0 + 1.3)) * smoothstep(1.3, 0.7, rp.y);
			} else {
				face_w = 1.0;
			}
			vec3 fw = wool(frost_col, rp * 1.3);
			fw = mix(fw * vec3(0.84, 0.89, 0.96), fw, 0.5 + 0.5 * pow(facing, 0.5));
			c = mix(c, fw, face_w);
			c = mix(c, frost_col * (0.9 + 0.1 * facing), emb * 0.9);
			rough = mix(0.86, 0.55, emb);
			spec = mix(0.28, 0.45, emb);
			back = vec3(0.14);
			rim = 0.15;
		}
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(max(back, vec3(0.0)), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.6;
}
"""
