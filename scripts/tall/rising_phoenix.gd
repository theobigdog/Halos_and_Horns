# The Rising Phoenix angel (the Infernal Dragon / Rising Phoenix pair, Ted Dec 8: "Some kind of Dragon/Phoenix combo?";
# concepts in tools/previews/concepts/beasts/phoenix_angel_*.png, mood only). Fire and feather, to the dragon's fire and
# scale: a radiant fire-bird angel, warm and kind, with a touch of whimsy.
#   - head (rising_phoenix_head.gd): warm golden skin, bright amber eyes, copper-gold waves, glowing ember freckles, a
#     crest of fiery feathers sweeping back from above each ear;
#   - a fitted gold bodice (the figure's torso, painted: SHADER): rows of overlapping feathers over the bust, gold
#     shading to orange and ember toward their tips, a spine of ember-red chevron feathers down her front to the waist,
#     a bright rim along the sweetheart neckline; a gold choker with an ember stone; feather epaulettes over each
#     shoulder (three rows, layered like a bird's, each tip glowing); gold bracers engraved with small feathers;
#   - a gold belt with a glowing ember stone and a flame either side; under it a peplum of long feathers (two layers, gold
#     at the root through orange to crimson, the tips glowing), a long gold feather down her front;
#   - a long gown of ember red deepening to crimson, soft flutes widening to the hem, a gold front panel of feather
#     chevrons, flames licking up from the hem and a few embers drifting up it (the shader, from TIME: no particles);
#     four long feather-ribbons from the belt winding down the gown and trailing on the floor behind her;
#   - legs in gold stockings and slippers, hidden by the gown (gown_modifier.gd keeps the knees in);
#   - crown (crown()): her own halo, a ring of fire with flame tongues licking up from it, floating over her head;
#   - wings (wings()): great flame-feathered wings in span sections (Arm, Forearm, Hand) for the articulated wing system
#     (built as lightkeeper.gd's / storm_seraph.gd's), gold along the leading edge grading through orange to crimson at
#     the flight feathers' tips, each tip glowing, a gentle flicker running along them (H.FEATHER_SHADER).
# Her figure is tall_figure.gd's (F): everything on the body is placed with F's surface helpers and skinned by F.rule;
# the gown, peplum and ribbons by F.skirt_rule. Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her
# left, the T-pose), skinned by K's Bag. One shader paints the body from each vertex's rest position and part id; the
# feathers everywhere are the head's FEATHER_SHADER.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/rising_phoenix_head.gd")
const NAME := "RisingPhoenix"
const LABEL := "Rising Phoenix"
const ROLE := "angel"
const CROWN := "phoenix_halo"
const CROWN_LABEL := "Halo of fire"

# Her crouch (TallRig.crouch): a sinking curtsey (the Tree-topper's and the Storm Seraph's): the thighs come forward only
# 22 degrees, so the knees stay inside the gown; the hips drop as far as the bent legs shorten, feet flat.
const CROUCH := {
	"bends": {
		"upperleg.l": [Vector3.RIGHT, -22.0], "upperleg.r": [Vector3.RIGHT, -22.0],
		"lowerleg.l": [Vector3.RIGHT, 50.0], "lowerleg.r": [Vector3.RIGHT, 50.0],
		"foot.l": [Vector3.RIGHT, -28.0], "foot.r": [Vector3.RIGHT, -28.0],
		"spine": [Vector3.RIGHT, 14.0], "chest": [Vector3.RIGHT, 8.0], "head": [Vector3.RIGHT, -14.0],
	},
	"drop": 0.095,
}

# Colours as seen (the shaders turn them linear). Her skin is her head's (H.PALETTE).
const PALETTE := {
	"skin": "#f8dcc4", "gilt": "#ffd36a",
	"gold": "#efbc4c", "gold_dark": "#7a4610", "gold_hi": "#fff3c4",
	"orange": "#ff8a1e", "ember": "#e0461c", "crimson": "#a3151a", "deep": "#6a0c10",
	"glow": "#ff9a26", "glow_hot": "#fff0b0", "gem": "#ff4a12",
	"stockings": "#e7b45e",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_GOLD := 1.0       # gold: COLOR.a says which (A_*); UV across / along it
const P_BODICE := 2.0     # the torso: the gold bodice below the neckline, skin above
const P_GOWN := 3.0
const P_GEM := 4.0
const P_STOCK := 5.0

const A_BRACER := 0.6
const A_BELT := 0.4
const A_SLIPPER := 0.2
const A_RIM := 0.1        # rolled rims, settings, the choker

# The feather kinds (H.FEATHER_SHADER)
const FK_PRIMARY := 0.0
const FK_SECONDARY := 1.0
const FK_COVERT := 2.0
const FK_EDGE := 3.0
const FK_BODY := 4.0
const FK_RIBBON := 5.0

static var _cache := {}


# ================================================================ the pieces Characters asks for

# Her neckline: a soft sweetheart scoop (its lowest point at her middle, its half width where it rises, its shape), a
# little cleavage showing above the bodice.
const NECK_V := [1.685, 0.1, 2.2]


static func _figure() -> void:
	F.use_cup(F.CUP_C)
	F.use_open(NECK_V[0], NECK_V[1], NECK_V[2])


static func add(sk: Skeleton3D, slot: String, role: String, skin_hex: String) -> void:
	_figure()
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
			K.put(sk, "Phoenix_Body", _body_mesh(), material(skin, false))
			# (the skin above the neckline: its own piece taking no shadows, as her head's neck does (F.split_bare))
			K.put(sk, "Phoenix_Bare", _bare_mesh(), material(skin, false, true))
			K.put(sk, "Phoenix_Gold", _gold_mesh(), material(skin, true))
			K.put(sk, "Phoenix_Plumes", _plumes_mesh(), H.feather_material())
		"lower":
			K.put(sk, "Phoenix_Gown", _gown_mesh(), material(skin, true))
			K.put(sk, "Phoenix_Legs", _legs_mesh(), material(skin, false))
			K.put(sk, "Phoenix_Peplum", _peplum_mesh(), H.feather_material())
			var gown: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			gown.name = "Gown"
			sk.add_child(gown)   # (before the rig's crouch: it softens the animation's swing, not the crouch)


static func hull() -> PackedVector3Array:
	return H.hull()


# How much further back than her hull says a disc behind the head has to stand (Characters.tilt_crown), in meters: the flame
# feathers that sweep back from her temples.
static func crown_behind() -> float:
	return 0.056


# ================================================================ the body: bodice (torso), arms, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the torso, one piece: the figure's fitted-cloth surface; the shader paints the bodice and the skin above it
	b.paint(Color(PALETTE["gold"]), P_BODICE)
	F.torso(b, 48, 1.0)
	# bare arms and hands (the figure's); the arm's root painted as the torso, so the bodice carries on over the shoulder
	# under the epaulette
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(PALETTE["skin"]), P_SKIN)
		F.arm(b, side, P_BODICE)
		b.group()
		F.hand(b, side)
	var both := F.split_bare(F.true_normals(b, b.commit(), true), P_BODICE, NECK_V)
	_cache["body"] = both[0]
	_cache["bare"] = both[1]
	return _cache["body"]


static func _bare_mesh() -> ArrayMesh:
	if not _cache.has("bare"):
		_body_mesh()
	return _cache["bare"]


# ================================================================ gold: bracers, belt, gem, choker

# A bracer's profile along the forearm: [x, off the arm]: a rolled lip at the elbow end, slimming and swelling to a
# flared cuff over the wrist, rolled back in at its end.
const BRACER := [[0.7, 0.002], [0.703, 0.009], [0.709, 0.012], [0.716, 0.011], [0.76, 0.01], [0.84, 0.0105], [0.91, 0.012],
		[0.945, 0.016], [0.958, 0.022], [0.966, 0.023], [0.971, 0.017], [0.972, 0.006]]


static func _bracer(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_BRACER), P_GOLD)
	var rings := []
	var n := 24
	for e: Array in BRACER:
		var ring := []
		for j in n:
			var phi := TAU * j / n
			ring.append(F.arm_point(side, float(e[0]), phi, float(e[1])))
		rings.append(ring)
	b.tube(rings, false)


static func _belt(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_BELT), P_GOLD)
	var belt := []
	var segs := 64
	for yg in [[-0.021, 0.006], [-0.018, 0.012], [0.016, 0.012], [0.019, 0.006]]:
		belt.append(F.torso_ring(F.WAIST_Y + float(yg[0]), segs, float(yg[1]), 1.0))
	b.tube(belt, false)


const GEM_R := 0.024


static func _gem(b) -> void:
	var c := F.torso_front(F.WAIST_Y, 0.0, 0.012, 1.0)
	var n := Vector3(0, 0, 1)
	var ax := Vector3.RIGHT
	var ay := Vector3.UP
	# the setting: a gold bezel, a flame flaring out either side of it along the belt
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	var bez := []
	for e in [[1.08, 0.0], [1.22, 0.004], [1.2, 0.008], [1.0, 0.01]]:
		var ring := []
		for j in 24:
			var a := TAU * j / 24.0
			ring.append(c + (ax * cos(a) * 0.95 + ay * sin(a) * 1.12) * GEM_R * float(e[0]) + n * float(e[1]))
		bez.append(ring)
	b.tube(bez, false)
	for s: float in [-1.0, 1.0]:
		# a little flame: a flat plate lying along the belt, licking out and up from the bezel in three tongues
		b.group()
		b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
		var pts := [Vector2(0.026, -0.013), Vector2(0.046, -0.012), Vector2(0.066, -0.004), Vector2(0.078, 0.012),
				Vector2(0.064, 0.004), Vector2(0.058, 0.014), Vector2(0.048, 0.002), Vector2(0.04, 0.016), Vector2(0.034, 0.004),
				Vector2(0.027, 0.012)]
		if s < 0.0:
			pts.reverse()
		var top := []
		var bot := []
		for q: Vector2 in pts:
			var x := q.x * s
			var p := F.torso_front(F.WAIST_Y + q.y, x, 0.0145, 1.0)
			top.append(b.add(p + n * 0.003))
			bot.append(b.add(p - n * 0.003))
		var flat := PackedVector2Array()
		for q: Vector2 in pts:
			flat.append(Vector2(q.x * s, q.y))
		var tris := Geometry2D.triangulate_polygon(flat)
		for t in tris.size() / 3:
			b.tri(top[tris[t * 3]], top[tris[t * 3 + 1]], top[tris[t * 3 + 2]], n)
		for i in pts.size():
			var i2 := (i + 1) % pts.size()
			var mid: Vector3 = (b.v[top[i]] + b.v[top[i2]]) * 0.5
			var out: Vector3 = mid - c
			b.tri(top[i], top[i2], bot[i2], out)
			b.tri(top[i], bot[i2], bot[i], out)
	# the stone: an oval cut ember, its facets each their own smoothing group (flat, so they flash)
	b.paint(Color(PALETTE["gem"]), P_GEM)
	var rim := []
	var tab := []
	var cnt := 12
	for j in cnt:
		var a := TAU * j / cnt
		var d := ax * cos(a) * 0.95 + ay * sin(a) * 1.12
		rim.append(c + d * GEM_R + n * 0.006)
		tab.append(c + d * GEM_R * 0.52 + n * 0.019)
	var tip := c + n * 0.021
	for j in cnt:
		var j2 := (j + 1) % cnt
		b.group()
		var i0: int = b.add(rim[j], Vector2(float(j) / cnt, 0.0))
		var i1: int = b.add(rim[j2], Vector2(float(j2) / cnt, 0.0))
		var i2: int = b.add(tab[j2], Vector2(float(j2) / cnt, 0.5))
		var i3: int = b.add(tab[j], Vector2(float(j) / cnt, 0.5))
		var o: Vector3 = ((rim[j] + rim[j2]) * 0.5 - c).normalized() + n
		b.tri(i0, i1, i2, o)
		b.tri(i0, i2, i3, o)
		b.group()
		b.tri(b.add(tab[j], Vector2(0, 1)), b.add(tab[j2], Vector2(0, 1)), b.add(tip, Vector2(0, 1)), n)
	b.group()
	var back: int = b.add(c - n * 0.002)
	for j in cnt:
		b.tri(back, b.add(rim[(j + 1) % cnt]), b.add(rim[j]), -n)


# Her choker: a slim gold band round her neck where the head meets the body (it also covers that join), a small ember
# stone at the front.
const CHOKER_Y := 1.921


static func _neck_at(y: float) -> Vector3:
	var r := maxf(K.curve(H.NECK, y), F.neck_skin_r(y))
	return Vector3(r, F.neck_zc(y), r * 1.05)


static func _choker(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	var rings := []
	for e in [[-0.0125, 0.0004], [-0.0105, 0.0032], [0.0105, 0.0032], [0.0125, 0.0004]]:
		var y := CHOKER_Y + float(e[0])
		var n := _neck_at(y)
		var ring := []
		for j in 49:
			var a := TAU * j / 48.0
			ring.append(Vector3(sin(a) * (n.x + float(e[1])), y, n.y + cos(a) * (n.z + float(e[1]))))
		rings.append(ring)
	b.tube(rings, false)
	# the stone: a little teardrop, point down, its facets flat
	var nf := _neck_at(CHOKER_Y)
	var c := Vector3(0.0, CHOKER_Y - 0.004, nf.y + nf.z + 0.0032)
	var fwd := Vector3(0, 0, 1)
	var corners := []
	for j in 8:
		var a := TAU * j / 8.0
		var r := 0.0068 * (1.0 + 0.55 * maxf(-cos(a), 0.0))
		corners.append(c + Vector3(sin(a) * 0.0068, -cos(a) * r, 0.0))
	var tip := c + fwd * 0.0055
	b.paint(Color(PALETTE["gem"]), P_GEM)
	for j in 8:
		var j2 := (j + 1) % 8
		var o: Vector3 = (((corners[j] + corners[j2]) * 0.5 - c) as Vector3).normalized() + fwd
		b.group()
		b.tri(b.add(corners[j2], Vector2(0, 0)), b.add(corners[j], Vector2(0, 0)), b.add(tip, Vector2(0, 1)), o)
	b.group()
	var back: int = b.add(c - fwd * 0.002)
	for j in 8:
		b.tri(back, b.add(corners[j]), b.add(corners[(j + 1) % 8]), -fwd)


static func _gold_mesh() -> ArrayMesh:
	if _cache.has("gold"):
		return _cache["gold"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		_bracer(b, side)
	_belt(b)
	_gem(b)
	_cache["gold"] = b.commit()
	return _cache["gold"]


# ================================================================ feather epaulettes over the shoulders

# Rows of feathers draping over each shoulder cap, laid like a bird's: [where along the arm they root (x out from her
# middle), length, how far round from the top they spread either way (radians), count, how high the row stands off the
# arm, heat at the root]. The inner rows lie over the outer (their tips over the next row's roots), so they stand off
# further.
const EPAULETTE := [
	[0.172, 0.104, 1.25, 7, 0.03, 0.98],
	[0.212, 0.112, 1.55, 8, 0.021, 0.85],
	[0.252, 0.118, 1.85, 9, 0.012, 0.72],
]


static func _plumes_mesh() -> ArrayMesh:
	if _cache.has("plumes"):
		return _cache["plumes"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		for ri in EPAULETTE.size():
			var r: Array = EPAULETTE[ri]
			var cnt: int = r[3]
			var spread: float = r[2]
			for i in cnt:
				var f := (float(i) + 0.5) / cnt
				var phi0 := lerpf(-spread, spread, f)
				var x0: float = r[0]
				var len: float = float(r[1]) * (1.0 - 0.18 * absf(phi0) / 1.9)
				var stand: float = r[4]
				var hw_a := spread * 2.0 / cnt * 0.62      # half width, as an angle round the arm (overlapping)
				var seed := K.hash1(i * 3.7 + ri * 13.1 + side * 5.0)
				# (each a hair off its neighbour so no two share a plane)
				var lift := 0.0006 * float(i % 2)
				H.vane(b, func(u: float, v: float) -> Vector3:
					var w := H.vane_w(u, 0)
					var d := lerpf(0.004, stand, smoothstep(0.0, 0.35, u)) + 0.012 * u * u + 0.003 * (1.0 - v * v) + lift
					return F.arm_point(side, x0 + len * u, phi0 + hw_a * w * v + 0.06 * u * u * signf(phi0), d),
						7, 2, func(p: Vector3) -> Vector3: return p - F.arm_center(side, absf(p.x)), FK_BODY, seed, len, float(r[5]), 0.75, f)
	_cache["plumes"] = b.commit()
	return _cache["plumes"]


# ================================================================ the gown: ember red, flutes widening to the hem

# The bell below the hips: [y, half width, half depth], flaring gently to the hem on the floor. Above it the gown is
# fitted: her own waist and hips, eased out.
const BELL := [[0.0, 0.56, 0.5], [0.12, 0.54, 0.48], [0.3, 0.49, 0.43], [0.6, 0.42, 0.36], [0.9, 0.355, 0.3],
		[1.05, 0.318, 0.263], [1.15, 0.292, 0.236], [1.25, 0.265, 0.205]]
const GOWN_TOP := 1.4
const GOWN_EASE := [[1.12, 0.032], [1.25, 0.017], [1.35, 0.009], [1.42, 0.007]]
const FLUTES := 14.0         # soft flutes round her, widening and deepening toward the hem


# How far the flutes stand out at height y, th round from her front.
static func _flute(y: float, th: float) -> float:
	var k := smoothstep(1.12, 0.25, y)
	return 0.012 * k * (0.5 + 0.5 * cos(th * FLUTES + 0.5 * sin(th * 3.0)))


# The gown's surface at height y, `th` round from her front toward her left: fitted to her waist and hips, easing into
# a bell that falls from just under them; a short train behind.
static func _gown_pt(y: float, th: float, flutes := true) -> Vector3:
	var hw := K.curve(F._col(BELL, 1), y)
	var hd := K.curve(F._col(BELL, 2), y)
	var bell := Vector3(sin(th) * hw, y, cos(th) * hd - 0.02 - 0.03 * pow(1.0 - y / 1.25, 2.0))
	if cos(th) < 0.0:
		bell.z *= 1.0 + 0.16 * smoothstep(0.65, 0.0, y) * smoothstep(0.0, -0.8, cos(th))   # the train
	var k := smoothstep(1.2, 1.0, y)
	var p := bell
	if k < 1.0:
		var yf := maxf(y, F.HIP_Y)
		var fit := F.torso_th(yf, th, K.curve(GOWN_EASE, yf), 1.0)
		fit.y = y
		p = fit.lerp(bell, k)
	if not flutes:
		return p
	var out := Vector3(p.x, 0.0, p.z).normalized()
	return p + out * _flute(y, th)


static func _gown_mesh() -> ArrayMesh:
	if _cache.has("gown"):
		return _cache["gown"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
	var rings := []
	var m := 72
	var ys := []
	for i in 7:
		ys.append(lerpf(GOWN_TOP, 1.15, float(i) / 6.0))
	var n_low := 29
	for i in range(1, n_low + 1):
		ys.append(lerpf(1.15, 0.03, pow(float(i) / n_low, 0.92)))
	for y: float in ys:
		var ring := []
		for j in m:
			ring.append(_gown_pt(y, TAU * j / m))
		rings.append(ring)
	# the hem rolls under onto the floor, so its edge is round, not a cut
	for e in [[0.012, 0.985], [0.004, 0.94]]:
		var ring := []
		for j in m:
			var p := _gown_pt(0.03, TAU * j / m)
			ring.append(Vector3(p.x * float(e[1]), float(e[0]), (p.z + 0.02) * float(e[1]) - 0.02))
		rings.append(ring)
	b.paint(Color(PALETTE["ember"]), P_GOWN)
	var base := b.v.size()
	b.tube(rings, false)
	# (COLOR.a: how far out on a flute, for the shader's light on them)
	for i in rings.size():
		var y: float = ys[i] if i < ys.size() else 0.03
		for j in m:
			var f := _flute(maxf(y, 0.03), TAU * j / m) / 0.012
			b.col[base + i * m + j] = Color(1, 1, 1, f)
	_cache["gown"] = b.commit()
	return _cache["gown"]


# ================================================================ the peplum: long feathers from the belt

# Two layers of long feathers hanging from under the belt over her hips and the top of the gown, shortest in front,
# longest behind: [count, how far round they start (their roots' phase), length in front, length behind, half width,
# stand-off, heat at the root]. The upper layer (second) is shorter and lies over the gaps of the one under it. Then a
# long gold feather down her front over both.
const PEPLUM := [
	[18, 0.0, 0.3, 0.5, 0.052, 0.006, 0.9],
	[16, 0.5, 0.2, 0.36, 0.05, 0.0125, 1.0],
]
const PEP_Y := 1.395


# Where a peplum feather is: rooted at th0 under the belt, hanging `len` down the gown, u along it, v across (its half
# width `hw` already applied by the caller as metres across), `off` out from the gown.
static func _pep_pt(th0: float, len: float, hwm: float, u: float, v: float, off: float) -> Vector3:
	var y := PEP_Y - len * u
	var c := _gown_pt(y, th0, false)
	var rad := maxf(Vector2(c.x, c.z).length(), 0.1)
	# (the tips sweep a little toward her back as they fall, as if she were rising)
	var th := th0 + hwm * v / rad - 0.05 * u * u * signf(sin(th0))
	var p := _gown_pt(y, th, false)
	var out := Vector3(p.x, 0.0, p.z).normalized()
	# (clear of the flutes beneath, flaring out a little toward the tip)
	return p + out * (off + _flute(y, th) + 0.012 * u * u)


static func _peplum_mesh() -> ArrayMesh:
	if _cache.has("peplum"):
		return _cache["peplum"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
	for li in PEPLUM.size():
		var r: Array = PEPLUM[li]
		var cnt: int = r[0]
		for i in cnt:
			var f := (float(i) + float(r[1])) / cnt
			var th0 := TAU * f
			if li == 1 and absf(fposmod(th0 + PI, TAU) - PI) < 0.2:
				continue        # (the front feather goes there)
			var back := 0.5 - 0.5 * cos(th0)
			var len: float = lerpf(float(r[2]), float(r[3]), back) * (0.94 + 0.12 * K.hash1(i * 2.3 + li * 9.0))
			var hw: float = r[4]
			var off: float = float(r[5]) + 0.0008 * float(i % 2)
			var seed := K.hash1(i * 4.1 + li * 17.0 + 3.0)
			H.vane(b, func(u: float, v: float) -> Vector3:
				var w := hw * H.vane_w(u, 0)
				return _pep_pt(th0, len, w, u, v, off + 0.003 * (1.0 - v * v)),
					8, 3, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), FK_BODY, seed, len, float(r[6]),
					0.85, f)
	# the long gold feather down her front
	H.vane(b, func(u: float, v: float) -> Vector3:
		var w := 0.058 * H.vane_w(u, 3)
		return _pep_pt(0.0, 0.46, w, u, v, 0.019 + 0.003 * (1.0 - v * v)),
			16, 4, Vector3(0, 0, 1), FK_BODY, 0.37, 0.46, 1.0, 0.45, 0.0)
	_ribbons_into(b)
	_cache["peplum"] = b.commit()
	return _cache["peplum"]


# ================================================================ feather-ribbons, trailing behind her

# Four long ribbons from under the belt at her sides, winding back down the gown over the peplum and trailing out on the
# floor behind her, each ending in a feather's point: [th at the belt, how far round they wind toward her back by the hem,
# width, how far they trail out behind on the floor, which way the trail curls].
const RIBBONS := [
	[1.35, 0.95, 0.044, 0.34, 1.0], [2.05, 0.6, 0.04, 0.46, -1.0],
	[-1.35, -0.95, 0.044, 0.34, -1.0], [-2.05, -0.6, 0.04, 0.46, 1.0],
]
const RIB_N := 46


static func _ribbon_path(r: Array) -> Array:
	var th0: float = r[0]
	var wind: float = r[1]
	var trail: float = r[3]
	var curl: float = r[4]
	var pts := []
	var nrm := []
	# down the gown: over the peplum's feathers where they hang, then just off the gown
	var nd := 34
	for i in nd + 1:
		var t := float(i) / nd
		var y := lerpf(PEP_Y - 0.01, 0.035, t)
		var th := th0 + wind * smoothstep(0.0, 1.0, t)
		var p := _gown_pt(y, th)
		var out := Vector3(p.x, 0.0, p.z).normalized()
		var off := lerpf(0.018, 0.036, smoothstep(PEP_Y - 0.01, 1.3, y)) if y > 1.1 else lerpf(0.036, 0.008, smoothstep(0.9, 0.75, y))
		pts.append(p + out * (off + 0.004))
		nrm.append(out)
	# out across the floor behind her: from the hem, back and round in a lazy curl
	var hem: Vector3 = pts[pts.size() - 1]
	var away := Vector3(hem.x, 0.0, hem.z).normalized()
	var back := (away + Vector3(0, 0, -1.2)).normalized()
	var nf := RIB_N - nd - 1
	for i in range(1, nf + 1):
		var t := float(i) / nf
		var dirn := back.rotated(Vector3.UP, curl * 1.1 * t * t)
		var p := hem + dirn * trail * t
		p.y = lerpf(hem.y, 0.006, smoothstep(0.0, 0.35, t))
		pts.append(p)
		nrm.append(away.lerp(Vector3.UP, smoothstep(0.0, 0.3, t)).normalized())
	return [pts, nrm]


static func _ribbons_into(b) -> void:
	for ri in RIBBONS.size():
		var r: Array = RIBBONS[ri]
		var pn := _ribbon_path(r)
		var pts: Array = pn[0]
		var nrm: Array = pn[1]
		var n := pts.size()
		var total := 0.0
		for i in range(1, n):
			total += (pts[i] as Vector3).distance_to(pts[i - 1])
		var seed := K.hash1(ri * 6.7 + 50.0)
		b.group()
		b.paint(Color(float(ri) / RIBBONS.size(), 0.95, 0.95, 1.0), FK_RIBBON)
		var idx := []
		var along := 0.0
		for i in n:
			if i > 0:
				along += (pts[i] as Vector3).distance_to(pts[i - 1])
			var t := along / total
			var tg: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
			var nn: Vector3 = nrm[i]
			var ac := nn.cross(tg).normalized()
			# (narrow at the belt, full down the gown, drawn out to a feather's point at the end; a gentle half-twist
			# where it leaves the gown for the floor)
			var w: float = float(r[2]) * (0.55 + 0.45 * smoothstep(0.0, 0.08, t)) * (1.0 - 0.92 * pow(smoothstep(0.8, 1.0, t), 1.3))
			var row := []
			for j in 3:
				var v := float(j - 1)
				var p: Vector3 = (pts[i] as Vector3) + ac * w * 0.5 * v + nn * 0.0025 * (1.0 - v * v)
				row.append(b.add(p, Vector2(v, t), Vector2(seed, total)))
			idx.append(row)
		for i in n - 1:
			for j in 2:
				var o: Vector3 = nrm[i]
				b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], o)
				b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], o)


# Legs in gold stockings and slippers (the figure's legs and feet): hidden by the gown until she runs.
static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(PALETTE["stockings"]), P_STOCK)
		F.leg_tube(b, side, F.LEG_TOP, F.LEG_BOT, 0.0, 12, true)
		b.group()
		b.paint(Color(1, 1, 1, A_SLIPPER), P_GOLD)
		F.foot(b, side, 0.003)
	_cache["legs"] = b.commit()
	return _cache["legs"]


# ================================================================ her crown: a halo of fire

# A ring floating over her head, tipped back a little: a white-gold core, a warm glow round it, and flame tongues licking
# up from it all the way round, each flickering, swaying and stretching on its own clock (HALO_SHADER, from TIME).
# Fitted to the head's hull (any angel's head). In the head bone's space.
const HALO_TONGUES := 20
const HALO_TILT := 0.26


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "PhoenixHalo"
	var top := -INF
	var hs := 0.0
	var z0 := INF
	var z1 := -INF
	for p in hull:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	for p in hull:
		if p.y > top - 0.08:
			z0 = minf(z0, p.z)
			z1 = maxf(z1, p.z)
	var k := hs / 0.15
	var cz := (z0 + z1) * 0.5 if z1 > z0 else 0.0
	var c := Vector3(0, top + 0.07 * k, cz - 0.03 * k)
	var mi := MeshInstance3D.new()
	mi.name = "Halo"
	mi.mesh = _halo_mesh(k)
	mi.position = c
	mi.rotation = Vector3(-HALO_TILT, 0, 0)
	mi.material_override = K.material("phoenix_halo", HALO_SHADER, {"gold_col": Color(PALETTE["gilt"]),
			"flame_col": Color(PALETTE["orange"]), "red_col": Color("#d0281a"), "hot_col": Color(PALETTE["glow_hot"])})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	var l := OmniLight3D.new()
	l.name = "HaloLight"
	l.light_color = Color(1.0, 0.7, 0.4)
	l.light_energy = 0.55
	l.omni_range = 1.3 * k
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = c
	n.add_child(l)
	return n


# The halo in its own space (the ring in the xz plane round the origin). UV2.x: what a vertex belongs to (0 the core,
# 0.5 the glow, 1 + i a flame tongue), UV2.y: a tongue's own seed; UV: (across -1..1, up 0..1) on a tongue, (across,
# round the ring 0..1) on the tubes.
static func _halo_mesh(k: float) -> ArrayMesh:
	var key := "halo_%.3f" % k
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(Color(1, 1, 1), 0.0)
	var R := 0.13 * k
	var segs := 56
	for layer in [[0.0055, 0.0, 5], [0.02, 0.5, 6]]:
		b.group()
		var rings := []
		var uvr := []
		for s in segs:
			var a := TAU * s / segs
			var cen := Vector3(sin(a), 0, cos(a)) * R
			var out := Vector3(sin(a), 0, cos(a))
			var ring := []
			for j in int(layer[2]):
				var ph := TAU * j / int(layer[2])
				ring.append(cen + (out * cos(ph) + Vector3.UP * sin(ph)) * float(layer[0]) * k)
			rings.append(ring)
		rings.append(rings[0])
		var base := b.v.size()
		b.tube(rings, false)
		for i in range(base, b.v.size()):
			b.uv2[i] = Vector2(float(layer[1]), 0.0)
	# the tongues: each a pair of crossed cards standing on the ring (one along it, one across), leaning out a little
	var rng := RandomNumberGenerator.new()
	rng.seed = 81307
	for i in HALO_TONGUES:
		var a := TAU * (float(i) + rng.randf_range(-0.25, 0.25)) / HALO_TONGUES
		var out := Vector3(sin(a), 0, cos(a))
		var along := Vector3(cos(a), 0, -sin(a))
		var foot := out * R
		var h := rng.randf_range(0.055, 0.095) * k
		var w := rng.randf_range(0.024, 0.032) * k
		var up := (Vector3.UP + out * 0.18).normalized()
		var seed := rng.randf()
		for across: Vector3 in [along, out]:
			b.group()
			var ids := []
			for row in 4:
				var t := float(row) / 3.0
				var r := []
				for j in 3:
					var v := float(j - 1)
					var p := foot + up * h * t + across * w * v - up * h * 0.1
					r.append(b.add(p, Vector2(v, t), Vector2(1.0 + i, seed)))
				ids.append(r)
			var o := across.cross(up)
			for row in 3:
				for j in 2:
					b.tri(ids[row][j], ids[row][j + 1], ids[row + 1][j + 1], o)
					b.tri(ids[row][j], ids[row + 1][j + 1], ids[row + 1][j], o)
	_cache[key] = b.commit_rigid()
	return _cache[key]


const HALO_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 gold_col; uniform vec3 flame_col; uniform vec3 red_col; uniform vec3 hot_col;
varying vec2 who;

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float vn(float x, float s) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h3(vec3(i, s, 3.1)), h3(vec3(i + 1.0, s, 3.1)), f); }
float n2(vec2 p, float s) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h3(vec3(i, s)), h3(vec3(i + vec2(1, 0), s)), f.x), mix(h3(vec3(i + vec2(0, 1), s)), h3(vec3(i + vec2(1, 1), s)), f.x), f.y);
}

void vertex() {
	who = UV2;
	// a tongue sways and stretches: its top swings about on its own clock, its foot held on the ring
	if (UV2.x > 0.9) {
		float id = UV2.y * 37.0;
		float t = UV.y;
		vec3 sway = vec3(vn(TIME * 1.3 + id, 1.0) - 0.5, 0.0, vn(TIME * 1.1 + id, 2.0) - 0.5);
		VERTEX += sway * 0.035 * t * t;
		VERTEX.y += (vn(TIME * 1.7 + id, 3.0) - 0.4) * 0.025 * t;
	}
}

void fragment() {
	vec3 v = normalize(VIEW);
	float a = 0.0;
	vec3 c = flame_col;
	if (who.x < 0.25) {
		// the core: white-gold, a soft flicker along it
		float f = 0.85 + 0.15 * vn(UV.x * 30.0 + TIME * 5.0, 4.0);
		c = mix(gold_col, hot_col, 0.6);
		a = 1.5 * f;
	} else if (who.x < 0.75) {
		// the glow: strongest seen face-on to the tube, fading at its edges, breathing a little
		float facing = abs(dot(normalize(NORMAL), v));
		a = pow(facing, 2.5) * (0.45 + 0.12 * sin(TIME * 2.6 + UV.y * 25.0));
		c = mix(flame_col, gold_col, 0.4);
	} else {
		// a flame tongue: a teardrop narrowing to a wavering point, licked upward by noise; a hot gold heart, orange
		// round it, red at its edges and tip
		float s = who.y * 61.0;
		float y = UV.y;
		float x = UV.x;
		x += (n2(vec2(y * 3.0 - TIME * 3.2, s), 5.0) - 0.5) * 0.7 * y;
		float w = 0.85 * pow(max(1.0 - y, 0.0), 0.75) * smoothstep(-0.05, 0.25, y);
		float tear = n2(vec2(x * 3.0, y * 5.0 - TIME * 4.5 + s), 6.0);
		float d = abs(x) / max(w, 1e-3) + 0.35 * (tear - 0.5) * y;
		float body = 1.0 - smoothstep(0.55, 1.0, d);
		float heart = 1.0 - smoothstep(0.0, 0.55, d + y * 0.6);
		// (blended over the sky, not added to it, so they keep their fire colours as her wing tips do: added onto a pale
		// blue sky they washed out pinkish-white)
		c = mix(red_col, flame_col, smoothstep(0.1, 0.75, body) * (1.0 - smoothstep(0.35, 0.85, y)));
		c = mix(c, mix(gold_col, hot_col, 0.55), heart);
		a = smoothstep(0.0, 0.35, body) * (0.85 + 0.15 * vn(TIME * 6.0 + s, 7.0)) * (1.0 - 0.3 * smoothstep(0.7, 1.0, y));
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * (who.x < 0.75 ? 1.0 : 1.12);
	ALPHA = clamp(a, 0.0, 1.0);
}
"""


# ================================================================ her wings: flame feathers, glowing at the tips

# Built as storm_seraph.gd's (from lightkeeper.gd's; copied here, a little grander still): three sections for the
# articulated wing system, "Arm" (from the shoulder), its child "Forearm" (pivot at the elbow) and its child "Hand"
# (pivot at the wrist), each its own "Feathers" mesh. The leading edge is one smooth curve wrapped in a soft rounded edge;
# coverts in rows like roof tiles; secondaries and tertials along the arm; ten primaries fanned from the hand, a little
# longer than an ordinary angel's (a fire-bird's). Every feather is a cupped vane (_vane); H.FEATHER_SHADER draws them:
# gold along the leading edge, through orange to crimson toward the trailing edge and the tips (COLOR.g, the heat, from
# where each point lies: _heat), every flight feather's tip glowing, a gentle flicker running along them.
const WING_ROOT := Vector3(0.085, 1.70, -0.135)
const WING_SCALE := 1.38
const G_ELBOW := Vector2(0.2, 0.3)
const G_WRIST := Vector2(0.44, 0.66)
const G_HAND := Vector2(0.67, 0.6)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := H.feather_material()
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
	# (Ted, Dec 8). The whole thickness of the wing moves together, so the feathers keep their layers; and as far out
	# as back (WING_OUT), or the shoulder's sweep (wing_motion.gd: 0.82 running) swung the moved feathers in across
	# her spine into the other wing.)
	var w := Vector3(WING_ROOT.x * side, WING_ROOT.y, WING_ROOT.z) + Vector3(p.x, p.y, z) * WING_SCALE
	var push := _gown_push(w.x, w.y, w.z) / WING_SCALE
	return Vector3(p.x + side * WING_OUT * push, p.y, p.z + z - push)


# How far a point of the wing's sheet at (x, y, z) (model space) must move back to be WING_CLEAR behind the gown:
# a soft ramp (no crease where the push begins), from a grid of the gown's back made once.
const WING_CLEAR := 0.035
const WING_OUT := 0.75
const CLEAR_SOFT := 0.025


static func _gown_push(x: float, y: float, z: float) -> float:
	if y > 1.44 or y < 0.9:
		return 0.0
	# (x -0.45..0.45 every 2 cm, y 0.9..1.44 every 2 cm: the wing never reaches lower)
	if not _cache.has("gown_back"):
		var g := PackedFloat32Array()
		for i in 46:
			for j in 28:
				g.append(_gown_back(-0.45 + 0.02 * i, 0.9 + 0.02 * j))
		_cache["gown_back"] = g
	var gb: PackedFloat32Array = _cache["gown_back"]
	var fx := clampf((x + 0.45) / 0.02, 0.0, 44.999)
	var fy := clampf((y - 0.9) / 0.02, 0.0, 26.999)
	var i0 := int(fx)
	var j0 := int(fy)
	var tx := fx - i0
	var ty := fy - j0
	var b := lerpf(lerpf(gb[i0 * 28 + j0], gb[i0 * 28 + j0 + 1], ty), lerpf(gb[(i0 + 1) * 28 + j0], gb[(i0 + 1) * 28 + j0 + 1], ty), tx)
	var s := z - (b - WING_CLEAR)
	if s <= -CLEAR_SOFT:
		return 0.0
	if s >= CLEAR_SOFT:
		return s
	return (s + CLEAR_SOFT) * (s + CLEAR_SOFT) / (4.0 * CLEAR_SOFT)


# The gown's back surface (z) behind the point (x, y); 1 (nothing to clear) where x is beyond its side.
static func _gown_back(x: float, y: float) -> float:
	var sd := 1.0 if x >= 0.0 else -1.0
	var lo := PI      # (x 0)
	var hi := PI - sd * PI * 0.5   # (her side)
	if absf(_gown_pt(y, hi).x) < absf(x):
		return 1.0
	for k in 12:
		var m := (lo + hi) * 0.5
		if absf(_gown_pt(y, m).x) < absf(x):
			lo = m
		else:
			hi = m
	return _gown_pt(y, (lo + hi) * 0.5).z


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


# The heat at q in the wing's plane: 1 gold along the leading edge (and near her back), through orange in the middle
# of the wing to crimson toward the trailing edge and the primaries' tips.
static func _heat(q: Vector2) -> float:
	if _edge_pts.is_empty():
		for i in 61:
			_edge_pts.append(_edge(float(i) / 60.0))
	var d := INF
	for i in 60:
		var a := _edge_pts[i]
		var ab := _edge_pts[i + 1] - a
		var h := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		d = minf(d, q.distance_to(a + ab * h))
	return clampf(1.0 - 0.85 * smoothstep(0.0, 0.62, d) + 0.1 * smoothstep(0.12, 0.0, q.x) * smoothstep(-0.3, 0.1, q.y), 0.0, 1.0)


# One feather: a vane from `root` along `dir`, `len` long, `hw` its half width (the leading vane `outer` times that),
# rows at `us` along it, columns at `vs` across. shape: 0 a primary (tapering to a rounded point, emarginated when
# `em` > 0), 1 a secondary (blunt, rounded), 2 a covert (short, round). z: its depth; cup lifts its middle, drop
# lowers its tip (toward `face`'s underside), curve bends it back along its length. UV = (across -1..1, along 0..1),
# UV2 = (seed, length), COLOR = (pos, heat, deepening toward its tip, 1), part = kind (H.FEATHER_SHADER).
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
			b.paint(Color(pos, _heat(q), 0.25 if kind < 1.5 else 0.1, 1.0), kind)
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
		var len := lerpf(0.58, 0.96, s) - 0.07 * pow(s, 5.0)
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
				b.paint(Color(t, _heat(q), 0.0, smoothstep(0.35, -0.35, sin(ph))), FK_EDGE)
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


# ================================================================ the body's material and shader

static func material(skin_hex: String, two_sided: bool, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		params["skin_col"] = Color(skin_hex)
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "",
			", shadows_disabled" if no_shadows else ""]
	return K.material("rising_phoenix" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + SHADER.replace("$NECKLINE", _neckline_code()), params)


# The bodice's neckline for the shader (the figure's line for NECK_V, whatever is set when this is asked).
static func _neckline_code() -> String:
	var was := [F._oy, F._ow, F._op]
	F.use_open(NECK_V[0], NECK_V[1], NECK_V[2])
	var code := F.neckline_code()
	F.use_open(was[0], was[1], was[2])
	return code


const SHADER := """
uniform vec3 skin_col; uniform vec3 gilt_col;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col;
uniform vec3 orange_col; uniform vec3 ember_col; uniform vec3 crimson_col; uniform vec3 deep_col;
uniform vec3 glow_col; uniform vec3 glow_hot_col; uniform vec3 gem_col;
uniform vec3 stockings_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
$NECKLINE

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	// the gown sways a little: slow swells running round it, strongest low down and on the flutes
	if (part > 2.5 && part < 3.5) {
		float k = smoothstep(1.15, 0.15, rp.y);
		float a = atan(rp.x, rp.z);
		float w = 0.6 * sin(TIME * 0.8 + rp.y * 8.0 + a * 2.0) + 0.4 * sin(TIME * 1.23 - rp.y * 11.0 + a * 3.0 + 1.3);
		VERTEX += NORMAL * w * 0.005 * k * (0.4 + 0.6 * COLOR.a);
	}
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float vn(float x, float s) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h3(vec3(i, s, 3.1)), h3(vec3(i + 1.0, s, 3.1)), f); }
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

vec3 ramp(float h) {
	h = clamp(h, 0.0, 1.0);
	vec3 c = mix(deep_col, crimson_col, smoothstep(0.0, 0.25, h));
	c = mix(c, ember_col, smoothstep(0.2, 0.45, h));
	c = mix(c, orange_col, smoothstep(0.42, 0.68, h));
	return mix(c, gold_col, smoothstep(0.66, 0.98, h));
}

// Overlapping feathers in rows, tips pointing down, each row lying over the one below: p in cell units (x across, y
// DOWN). Returns (how far inside the outline, in cells; s 0 root .. 1 tip; across -1..1; which feather). Where no
// feather covers (a sliver between two), the first is -1.
vec4 plumage(vec2 p) {
	float r0 = floor(p.y);
	vec4 best = vec4(-1.0, 0.0, 0.0, 0.0);
	for (int k = 0; k < 2; k++) {
		float r = r0 - float(k);
		float off = mod(r, 2.0) * 0.5;
		float s = (p.y - r) / 1.7;
		if (s > 1.0) { continue; }
		float cx = floor(p.x - off + 0.5) + off;
		float x = p.x - cx;
		float w = 0.64 * pow(max(1.0 - s, 0.0), 0.62);
		float d = w - abs(x);
		if (d > 0.0) { best = vec4(d, s, x / max(w, 1e-4), r * 7.13 + cx); }
	}
	return best;
}

// Plumage painted: each feather its root heat through to its tip, an outline, a darker sliver between, a glow at the tip
// (returns colour; emit added).
vec3 paint_plumes(vec2 p, float heat0, float deepen, inout vec3 emit, float glow_k) {
	vec4 pl = plumage(p);
	if (pl.x < 0.0) { return ramp(heat0 - deepen) * 0.7; }
	float hz = h3(vec3(pl.w, 3.0, 1.0));
	vec3 c = ramp(heat0 - deepen * pl.z * 0.0 - deepen * smoothstep(0.1, 1.0, pl.y) + 0.06 * (hz - 0.5));
	// a rachis down its middle, barbs angled from it
	float rach = band(pl.z, 0.06) * smoothstep(0.95, 0.4, pl.y);
	float bph = (pl.y * 1.7 - abs(pl.z) * 0.35) * 26.0;
	float barbs = 0.5 + 0.5 * sin(bph);
	barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(bph) / 6.2832));
	c *= 0.92 + 0.1 * barbs;
	c = mix(c, gold_hi_col, rach * 0.35);
	// shaded where the feather above lies over its root, a fine gold outline round it
	c *= 0.86 + 0.14 * smoothstep(0.0, 0.45, pl.y);
	float edge = 1.0 - smoothstep(0.0, 0.035 + min(fwidth(pl.x), 0.04) * 1.5, pl.x);
	c = mix(c, gold_col * 1.05, edge * 0.7);
	float tip = smoothstep(0.75, 1.0, pl.y) * (1.0 - smoothstep(0.02, 0.1, pl.x) * 0.5);
	emit += glow_col * tip * glow_k * (0.75 + 0.25 * sin(TIME * 2.0 + hz * 30.0));
	return c;
}

void fragment() {
	vec3 c = vcol.rgb;
	float rough = 0.6;
	float spec = 0.35;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.0);
	// polished gold: the sky's light from the reflected direction (so it reads as gold indoors too)
	float env = smoothstep(-0.45, 0.75, reflect(-wv, wn).y);
	vec3 gold = mix(gold_col, gold_hi_col, 0.28 * env) * (0.84 + 0.2 * env) * (0.97 + 0.05 * n3(rp * vec3(40.0, 700.0, 40.0)));
	bool is_gold = false;
	if (part < 0.5) {
		// skin (her head's: rising_phoenix_head.gd draws it the same), a warm golden glow at its edges
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		// (up her chest and neck the skin's fill eases to her face's, so face, neck and chest share one shade tone:
		// Ted, Dec 9, "in shade the base of the neck and upper chest go dark/mauve")
		back = mix(skin_col * vec3(0.55, 0.25, 0.12) * 0.45, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
		c = mix(c, gilt_col, fres * 0.14);
		emit += gilt_col * fres * 0.06;
		rough = 0.5;
		spec = 0.4;
	} else if (part < 1.5) {
		is_gold = true;
		c = gold;
		float kind = vcol.a;
		if (kind > 0.5) {
			// a bracer: rows of small feathers down the forearm toward the wrist, a polished ring near each end
			float ax = abs(rp.x);
			vec2 p = vec2(UV.x * 16.0, (ax - 0.722) / 0.03);
			if (p.y > 0.0 && ax < 0.94) {
				vec3 pc = paint_plumes(p, 1.0, 0.25, emit, 0.35);
				c = mix(c, pc * mix(1.0, 0.9 + 0.2 * env, 0.6), 0.85);
			}
			float rings = band(ax - 0.716, 0.0012) + band(ax - 0.948, 0.0012);
			c = mix(c, gold_hi_col, clamp(rings, 0.0, 1.0) * 0.6);
		} else if (kind > 0.3) {
			// the belt: a run of little flames engraved all the way round, inlaid with glowing ember
			float s = atan(rp.x, rp.z) * 0.2;
			float f = fract(s / 0.024);
			float tongue = abs(f - 0.5) * 2.0;
			float top = 1.404 + 0.011 * (1.0 - tongue * tongue);
			float in_fl = inside(rp.y - top) * inside(1.403 - rp.y) * inside(abs(f - 0.5) - 0.42);
			float line = band(rp.y - top, 0.0009) * inside(abs(f - 0.5) - 0.45);
			c = mix(c, gold_dark_col, line * 0.7);
			c = mix(c, mix(ember_col, orange_col, 0.5), in_fl * 0.8);
			emit += glow_col * in_fl * (0.5 + 0.2 * sin(TIME * 2.0 + s * 40.0));
			c = mix(c, gold_hi_col, (band(rp.y - 1.4215, 0.0012) + band(rp.y - 1.398, 0.0012)) * 0.5);
		} else if (kind > 0.15) {
			// the slippers: plain gold
		} else {
			// rims, settings, the choker: brighter, more polished
			c = mix(gold, gold_hi_col, 0.25);
		}
		rough = kind > 0.15 ? 0.3 : 0.22;
		spec = 0.6;
	} else if (part < 2.5) {
		// the bodice: gold below the neckline (the figure's line: NECK_V), skin above it
		float ax = abs(rp.x);
		float front = smoothstep(-0.01, 0.03, rp.z);
		float neck = mix(mix(1.765, min(neck_line(ax), 1.895), front), 1.895, smoothstep(0.085, 0.1, ax));
		float dn = rp.y - neck;
		if (dn > 0.0) {
			c = skin_col * (0.98 + 0.03 * n3(rp * 140.0)) * cleave_ao(rp);
			back = mix(skin_col * vec3(0.55, 0.25, 0.12) * 0.45, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
			c = mix(c, gilt_col, fres * 0.14);
			emit += gilt_col * fres * 0.06;
			rough = 0.5;
			spec = 0.4;
		} else {
			is_gold = true;
			c = gold;
			float a = atan(rp.x, rp.z);
			float fr = smoothstep(-0.05, 0.05, rp.z);
			// over the bust and round to her back: rows of overlapping feathers from the neckline down to the underbust,
			// gold above warming to orange and ember toward the lowest row
			if (rp.y > 1.548) {
				vec2 p = vec2(a / 6.2832 * 26.0, (1.875 - rp.y) / 0.036);
				float row = clamp((1.86 - rp.y) / 0.3, 0.0, 1.0);
				vec3 pc = paint_plumes(p, mix(1.0, 0.72, row), 0.22, emit, 0.45);
				c = mix(c, pc * (0.86 + 0.24 * env), 0.92 * smoothstep(1.548, 1.556, rp.y));
			} else {
				// below: gold, a spine of ember-red chevron feathers down her front (narrowing to the waist), fine engraved
				// feather lines either side; the same spine down her back
				float cw = mix(0.05, 0.022, smoothstep(1.548, 1.4, rp.y));
				float sx = ax / cw;
				float chev = fract((rp.y + ax * 0.9) / 0.021);
				float in_spine = inside(sx - 1.0);
				vec3 sp = ramp(mix(0.5, 0.25, smoothstep(0.2, 1.0, chev))) * (0.85 + 0.15 * env);
				sp = mix(sp, gold_col, band(chev - 0.02, 0.06) * 0.8);
				c = mix(c, sp, in_spine);
				emit += glow_col * in_spine * smoothstep(0.75, 1.0, chev) * 0.25 * (1.0 - sx);
				c = mix(c, gold_hi_col, band(sx - 1.0, 0.08) * 0.6);
				float lines = band(fract((rp.y - ax * 1.1) / 0.03) - 0.5, 0.04) * step(1.0, sx) * smoothstep(0.17, 0.12, ax);
				c = mix(c, gold_dark_col, lines * 0.35);
			}
			// the rim along the neckline: raised and bright, a dark line under it
			float rim = band(dn + 0.0055, 0.0038);
			float under = band(dn + 0.011, 0.0007);
			c = mix(c, mix(gold, gold_hi_col, 0.5), rim * 0.85);
			c = mix(c, gold_dark_col, under * 0.7);
			rough = 0.32;
			spec = 0.6;
			float fold = fold_ao(rp);
			c *= fold;
			emit *= fold;
		}
	} else if (part < 3.5) {
		// the gown: ember red at her hips deepening to crimson low down, its flutes lit on their crowns; a gold front
		// panel of feather chevrons widening to the hem; flames licking up from the hem; a few embers drifting up
		float fl = vcol.a;
		float a = atan(rp.x, rp.z);
		float hgt = clamp((rp.y - 0.02) / 1.15, 0.0, 1.0);
		vec3 base = mix(deep_col, crimson_col, smoothstep(0.0, 0.35, hgt));
		base = mix(base, ember_col, smoothstep(0.45, 0.95, hgt));
		// faint feathers woven over it, darker red
		vec2 fp = vec2(a / 6.2832 * 34.0, (1.2 - rp.y) / 0.09);
		vec4 pl = plumage(fp);
		float woven = pl.x < 0.0 ? 0.0 : (1.0 - smoothstep(0.0, 0.03 + min(fwidth(pl.x), 0.04) * 1.5, pl.x));
		base *= 1.0 - 0.18 * woven - 0.06 * (1.0 - smoothstep(0.0, 0.5, pl.y)) * step(0.0, pl.x);
		c = base * mix(0.82, 1.08, smoothstep(0.1, 0.9, fl));
		// the gold front panel
		float pw = mix(0.2, 0.1, smoothstep(0.0, 1.0, hgt));
		float aa = abs(a);
		float panel = inside(aa - pw);
		if (panel > 0.0) {
			float chev = fract((rp.y + aa * 0.5) / 0.05);
			vec3 g = mix(gold_col, orange_col, smoothstep(0.3, 1.0, chev) * 0.5 + (1.0 - hgt) * 0.25) * (0.86 + 0.22 * env);
			g = mix(g, gold_hi_col, band(aa, 0.008) * 0.5);
			g *= 0.92 + 0.08 * smoothstep(0.0, 0.2, chev);
			c = mix(c, g, panel);
			is_gold = panel > 0.5;
		}
		c = mix(c, gold_hi_col, band(aa - pw, 0.006) * 0.8);
		rough = mix(0.72, 0.35, panel);
		spec = mix(0.25, 0.55, panel);
		back = c * 0.25;
		// the hem's flames: tongues all the way round, each its own height, flickering and licking upward
		float s = a / 6.2832 * 46.0;
		float ci = floor(s);
		float fx = fract(s) - 0.5;
		float ht = 0.07 + 0.11 * h3(vec3(ci, 1.0, 9.0)) + 0.035 * (vn(TIME * 1.6 + ci * 3.7, 2.0) - 0.5);
		float y = rp.y - 0.01;
		float wob = (vn(y * 22.0 - TIME * 3.5 + ci * 5.0, 4.0) - 0.5) * 0.5 * clamp(y / ht, 0.0, 1.0);
		float w = 0.55 * pow(max(1.0 - y / ht, 0.0), 0.8);
		float fd = abs(fx + wob) - w;
		float flame = inside(fd) * step(0.0, y);
		float heart = inside(abs(fx + wob) - w * 0.45) * step(0.0, y) * (1.0 - smoothstep(0.3, 0.8, y / ht));
		float flick = 0.75 + 0.25 * vn(TIME * 7.0 + ci * 9.0, 6.0);
		vec3 fc = mix(ember_col * 1.1, orange_col, smoothstep(1.0, 0.3, y / ht));
		fc = mix(fc, mix(gold_col, glow_hot_col, 0.4), heart);
		c = mix(c, fc, flame);
		emit += (fc * flame * 1.6 + glow_col * exp(-max(y, 0.0) / 0.05) * 0.5) * flick;
		// embers: a few sparks drifting up the gown, winking out as they rise
		vec2 ep = vec2(a * 0.45 / 0.04, (rp.y - TIME * 0.06) / 0.05);
		vec2 ec = floor(ep);
		float eh = h3(vec3(ec, 11.0));
		vec2 eo = vec2(h3(vec3(ec, 12.0)), h3(vec3(ec, 13.0))) * 0.6 + 0.2;
		float spark = (1.0 - smoothstep(0.05, 0.12, length(fract(ep) - eo))) * step(0.82, eh) * smoothstep(0.6, 0.1, rp.y);
		c = mix(c, glow_hot_col, spark);
		emit += mix(glow_col, glow_hot_col, 0.5) * spark * 2.0;
		if (!FRONT_FACING) { c *= 0.6; emit *= 0.3; }
	} else if (part < 4.5) {
		// an ember stone: deep fire, lit from within, its facets flashing as she turns
		float f = pow(max(dot(normalize(NORMAL), normalize(VIEW)), 0.0), 4.0);
		float beat = 0.5 + 0.5 * sin(TIME * 2.2);
		c = mix(gem_col * 0.75, glow_hot_col, f * 0.45);
		emit = gem_col * (0.35 + 0.25 * beat) + glow_col * f * 0.3;
		rough = 0.06;
		spec = 0.9;
	} else {
		// gold stockings, a soft sheen
		c = stockings_col * (0.96 + 0.04 * n3(rp * 200.0));
		rough = 0.4;
		spec = 0.5;
		c = mix(c, gold_hi_col, fres * 0.25);
	}
	if (is_gold) {
		c *= 1.12;
		metal = 0.3 * (1.0 - 0.6 * smoothstep(0.3, 0.7, max(max(emit.r, emit.g), emit.b)));
		emit += gold_hi_col * env * 0.05;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = is_gold ? 0.15 : 0.2;
	RIM_TINT = 0.5;
}
"""
