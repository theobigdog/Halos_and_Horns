# The Sun Priestess angel (Ted, Dec 9: "Sun Priestess S25 with H34"; his picks in
# tools/previews/concepts/batch_dec9b/S25_sun_priestess.png and H34_sunburst_halo.png, the pictures are the brief). An
# angel of the sun, serene and radiant:
#   - head (sun_priestess_head.gd): fair skin, blue-grey eyes, long wavy golden-blonde hair from a centre parting, a
#     slim gold circlet with a little rayed sun at her brow;
#   - a sculpted gold bodice (the figure's torso, painted and relief-shaded in SHADER): sweeping arcs round the bust,
#     a ridge down her breastbone, ribbed bands narrowing to her waist, a high neckline with a small V and a glowing
#     sun-stone under it; a slim gold collar; layered gold pauldrons over each shoulder (three lames, each scalloped into
#     three points, the inner over the outer); sheer white sleeves; gold cuffs engraved with rays at the wrists;
#   - a gold belt with a sun medallion; gold tassets over her hips (a long pointed plate down her front, pointed lames
#     round her hips, shorter behind);
#   - a flowing white-and-silver satin gown, soft flutes widening to the hem and a train behind, a gold underskirt
#     showing down the front between the white panels, long gold bands down the panels' edges, a gold hem of rays;
#   - pale-blue glowing ribbons of light falling at her sides from under the tassets to the floor, swaying gently, light
#     streaming down them (RIBBON_SHADER, from TIME);
#   - legs in white stockings and gold slippers, hidden by the gown (gown_modifier.gd keeps the knees in);
#   - crown (crown()): her own "sun-star" halo, a radiant star standing upright behind her head: long sharp gold rays
#     round a gold ring with a glowing rim and a dark polished centre, dark steel points between the rays, turning very
#     slowly; it stands upright where the Guardian Paladin's sunburst halo lies flat over his head;
#   - wings (wings()): great golden feather wings, spread wide, built as rising_phoenix.gd's (Arm, Forearm, Hand
#     sections for the articulated wing system), rich gold along the leading edge, pale sunlit gold at every tip.
# Her figure is tall_figure.gd's (F): everything on the body is placed with F's surface helpers and skinned by F.rule;
# the gown, tassets and ribbons by F.skirt_rule. Model space at rest (tall_kit.gd: KayKit units, +Z her front, +X her
# left, the T-pose), skinned by K's Bag. One shader paints the body from each vertex's rest position and part id; the
# feathers are FEATHER_SHADER, the ribbons RIBBON_SHADER, the halo SUNSTAR_SHADER.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/sun_priestess_head.gd")
const NAME := "SunPriestess"
const LABEL := "Sun Priestess"
const ROLE := "angel"
const CROWN := "sun_star_halo"
const CROWN_LABEL := "Sun-star halo"

# Her crouch (TallRig.crouch): a sinking curtsey (the Tree-topper's and the Phoenix's): the thighs come forward only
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
	"skin": "#f7dfcf", "gilt": "#ffd36a",
	"gold": "#e6b446", "gold_dark": "#7a4c12", "gold_hi": "#fff1c4",
	"white": "#f6f5f2", "silver": "#cdd2dc", "silver_dark": "#8e96a6",
	"sleeve": "#f4f3f6",
	"gem": "#ffa62a", "glow": "#ffc85a", "glow_hot": "#fff3c8",
	"stockings": "#ece8e2",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_GOLD := 1.0       # gold: COLOR.a says which (A_*); UV across / along it
const P_BODICE := 2.0     # the torso: the sculpted gold bodice below the neckline, skin above
const P_GOWN := 3.0
const P_GEM := 4.0
const P_STOCK := 5.0
const P_SLEEVE := 6.0     # the sheer white sleeves (the figure's arms)

const A_PLATE := 0.8      # a pauldron's or tasset's plate (UV: across -1..1, along 0..1 to its points)
const A_CUFF := 0.6
const A_BELT := 0.4
const A_SLIPPER := 0.2
const A_RIM := 0.1        # rims, settings, the collar, a medallion's rays

# The feather kinds (FEATHER_SHADER)
const FK_PRIMARY := 0.0
const FK_SECONDARY := 1.0
const FK_COVERT := 2.0
const FK_EDGE := 3.0

static var _cache := {}


# ================================================================ the pieces Characters asks for

# No open neckline: the bodice's cloth bridges right up to her collarbones (a high neckline, as in the picture); the
# shader paints the skin above its line (a small V at her middle).
static func _figure() -> void:
	F.use_cup(F.CUP_C)
	F.use_open(-1.0)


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
			K.put(sk, "Sun_Body", _body_mesh(), material(skin, false))
			K.put(sk, "Sun_Gold", _gold_mesh(), material(skin, false))
			K.put(sk, "Sun_Pauldrons", _pauldron_mesh(), material(skin, true))
		"lower":
			K.put(sk, "Sun_Gown", _gown_mesh(), material(skin, true))
			K.put(sk, "Sun_Legs", _legs_mesh(), material(skin, false))
			K.put(sk, "Sun_Tassets", _tasset_mesh(), material(skin, true))
			var rib := K.put(sk, "Sun_Ribbons", _ribbon_mesh(), ribbon_material())
			rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var gown: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			gown.name = "Gown"
			# (her heel kicked back through the train in a sprint at the usual 0.55: the knees fold less under this gown)
			gown.keep = {"upperleg.l": 0.4, "upperleg.r": 0.4, "lowerleg.l": 0.3, "lowerleg.r": 0.3}
			sk.add_child(gown)   # (before the rig's crouch: it softens the animation's swing, not the crouch)


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ the body: bodice (torso), sleeves, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the torso, one piece: the figure's fitted-cloth surface; the shader paints the bodice and the skin above it
	b.paint(Color(PALETTE["gold"]), P_BODICE)
	F.torso(b, 48, 1.0)
	# the arms in sheer sleeves, root and all (the pauldrons cover where they meet the bodice); bare hands
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(PALETTE["sleeve"]), P_SLEEVE)
		F.arm(b, side, P_SLEEVE)
		b.group()
		b.paint(Color(PALETTE["skin"]), P_SKIN)
		F.hand(b, side)
	_cache["body"] = F.true_normals(b, b.commit(), true)
	return _cache["body"]


# ================================================================ gold: cuffs, belt, medallions, collar

# A cuff's profile along the forearm: [x, off the arm]: a rolled lip at its top, slim and swelling to a flared rim over
# the wrist, rolled back in at its end.
const CUFF := [[0.8, 0.002], [0.803, 0.009], [0.809, 0.012], [0.816, 0.011], [0.87, 0.0095], [0.92, 0.0105],
		[0.945, 0.0155], [0.958, 0.021], [0.966, 0.022], [0.971, 0.016], [0.972, 0.006]]


static func _cuff(b, side: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_CUFF), P_GOLD)
	var rings := []
	var n := 18
	for e: Array in CUFF:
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
	for yg in [[-0.019, 0.006], [-0.016, 0.012], [0.014, 0.012], [0.017, 0.006]]:
		belt.append(F.torso_ring(F.WAIST_Y + float(yg[0]), segs, float(yg[1]), 1.0))
	b.tube(belt, false)


# A sun medallion on her front at height y: a domed gold disc, its rays standing on the cloth round it (long and short
# by turns; those that would point down into what hangs below are left out when `up_only`), a round cabochon in the
# middle. `d` how far out from the bodice's surface it sits, `s` its size.
static func _medallion(b, y: float, d: float, s: float, up_only: bool) -> void:
	var c := F.torso_front(y, 0.0, d, 1.0)
	var n := Vector3(0, 0, 1)
	var ax := Vector3.RIGHT
	var ay := Vector3.UP
	var r := 0.019 * s
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	var disc := []
	for e in [[1.04, -0.002], [1.12, 0.002], [1.06, 0.0055], [0.86, 0.0075]]:
		var ring := []
		for j in 28:
			var a := TAU * j / 28.0
			ring.append(c + (ax * cos(a) + ay * sin(a)) * r * float(e[0]) + n * float(e[1]) * s)
		disc.append(ring)
	b.tube(disc, false)
	for i in 16:
		var a := TAU * i / 16.0 + PI * 0.5
		var dv := ax * cos(a) + ay * sin(a)
		if up_only and dv.y < -0.3:
			continue
		var long := i % 2 == 0
		var r1 := r * (2.05 if long else 1.6)
		var hw := r * (0.2 if long else 0.15)
		var side := dv.cross(n).normalized()
		# (each ray a little blade lying on the cloth: two sloping faces up to a ridge, flat underneath; its root under the
		# disc's rim, on the cloth's own curve)
		var pts := [r * 0.85, r1]
		var root := F.torso_front(y + dv.y * float(pts[0]), dv.x * float(pts[0]), d - 0.001, 1.0)
		var tip := F.torso_front(y + dv.y * float(pts[1]), dv.x * float(pts[1]), d - 0.003, 1.0)
		var mid := F.torso_front(y + dv.y * (r * 1.15), dv.x * (r * 1.15), d - 0.001, 1.0)
		b.group()
		var iv := [b.add(root + side * hw, Vector2(1, 0)), b.add(root + n * 0.0026 * s, Vector2(0, 0)),
				b.add(root - side * hw, Vector2(-1, 0)), b.add(tip, Vector2(0, 1)), b.add(mid + n * 0.0024 * s, Vector2(0, 0.3)),
				b.add(root - n * 0.0015, Vector2(0, 0))]
		b.tri(iv[0], iv[1], iv[4], n + side)
		b.tri(iv[0], iv[4], iv[3], n + side)
		b.tri(iv[1], iv[2], iv[4], n - side)
		b.tri(iv[2], iv[3], iv[4], n - side)
		b.tri(iv[0], iv[3], iv[5], side - n)
		b.tri(iv[2], iv[5], iv[3], -side - n)
	# the stone: a round cabochon, lit from within
	b.group()
	b.paint(Color(PALETTE["gem"]), P_GEM)
	var st := []
	for e in [[0.7, 0.006], [0.56, 0.0095], [0.32, 0.0118], [0.0, 0.0124]]:
		var ring := []
		for j in 20:
			var a := TAU * j / 20.0
			ring.append(c + (ax * cos(a) + ay * sin(a)) * r * float(e[0]) + n * float(e[1]) * s)
		st.append(ring)
	b.tube(st, false)


# Her collar: a slim gold band round her neck where the head meets the body (it also covers that join), a tiny sun disc
# at the front.
const COLLAR_Y := 1.921


static func _neck_at(y: float) -> Vector3:
	var r := maxf(K.curve(H.NECK, y), F.neck_skin_r(y))
	return Vector3(r, F.neck_zc(y), r * 1.05)


static func _collar(b) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	var rings := []
	for e in [[-0.0105, 0.0004], [-0.0088, 0.0029], [0.0088, 0.0029], [0.0105, 0.0004]]:
		var y := COLLAR_Y + float(e[0])
		var n := _neck_at(y)
		var ring := []
		for j in 49:
			var a := TAU * j / 48.0
			ring.append(Vector3(sin(a) * (n.x + float(e[1])), y, n.y + cos(a) * (n.z + float(e[1]))))
		rings.append(ring)
	b.tube(rings, false)
	# the little sun: a disc on the band's front, a warm stone in it
	var nf := _neck_at(COLLAR_Y)
	var c := Vector3(0.0, COLLAR_Y - 0.001, nf.y + nf.z + 0.0031)
	var fwd := Vector3(0, 0, 1)
	var disc := []
	for e in [[0.0, -0.0012], [1.0, -0.0004], [1.0, 0.0012], [0.7, 0.0022]]:
		var ring := []
		for j in 16:
			var a := TAU * j / 16.0
			ring.append(c + Vector3(cos(a), sin(a), 0.0) * 0.0072 * float(e[0]) + fwd * float(e[1]))
		disc.append(ring)
	b.tube(disc, false)
	b.paint(Color(PALETTE["gem"]), P_GEM)
	var st := []
	for e in [[0.62, 0.0018], [0.45, 0.0033], [0.0, 0.0041]]:
		var ring := []
		for j in 12:
			var a := TAU * j / 12.0
			ring.append(c + Vector3(cos(a), sin(a), 0.0) * 0.0072 * float(e[0]) + fwd * float(e[1]))
		st.append(ring)
	b.tube(st, false)


# The sun-stone under the neckline's V (as in the picture: a glowing stone at the top of the breastplate).
const CHEST_GEM_Y := 1.792


static func _gold_mesh() -> ArrayMesh:
	if _cache.has("gold"):
		return _cache["gold"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		_cuff(b, side)
	_belt(b)
	_medallion(b, F.WAIST_Y, 0.0135, 1.0, true)
	_medallion(b, CHEST_GEM_Y, 0.002, 0.62, false)
	_collar(b)
	_cache["gold"] = b.commit()
	return _cache["gold"]


# ================================================================ plates: pauldrons and tassets

# One gold plate with thickness: at(u, v) -> where its outer face is (u 0 its root .. 1 its points, v -1..1 across),
# out(p) -> its outward way there; its inner face `thick` in from that, the two joined round the edge. UV (v, u);
# COLOR.a A_PLATE; UV2.x the plate's own seed. Rows close together toward the points (they curve and narrow there).
static func _plate(b, at: Callable, out: Callable, nu: int, nv: int, thick: float, seed: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_PLATE), P_GOLD)
	var outer := []
	var inner := []
	for i in nu + 1:
		var u := 1.0 - pow(1.0 - float(i) / nu, 1.25)
		var ro := []
		var ri := []
		for j in nv + 1:
			var v := -1.0 + 2.0 * j / nv
			var p: Vector3 = at.call(u, v)
			var o: Vector3 = out.call(p)
			ro.append(b.add(p, Vector2(v, u), Vector2(seed, 0.0)))
			ri.append(b.add(p - o * thick, Vector2(v, u), Vector2(seed, 1.0)))
		outer.append(ro)
		inner.append(ri)
	for i in nu:
		for j in nv:
			var o: Vector3 = out.call(b.v[outer[i][j]])
			b.tri(outer[i][j], outer[i][j + 1], outer[i + 1][j + 1], o)
			b.tri(outer[i][j], outer[i + 1][j + 1], outer[i + 1][j], o)
			b.tri(inner[i][j], inner[i][j + 1], inner[i + 1][j + 1], -o)
			b.tri(inner[i][j], inner[i + 1][j + 1], inner[i + 1][j], -o)
	# the edge round it: a band joining the faces (its own smoothing group, so the rim catches the light)
	b.group()
	var loop := []
	for j in nv + 1:
		loop.append([0, j])
	for i in range(1, nu + 1):
		loop.append([i, nv])
	for j in range(nv - 1, -1, -1):
		loop.append([nu, j])
	for i in range(nu - 1, 0, -1):
		loop.append([i, 0])
	var oi := []
	var ii := []
	for e: Array in loop:
		var po: Vector3 = b.v[outer[e[0]][e[1]]]
		var pi: Vector3 = b.v[inner[e[0]][e[1]]]
		oi.append(b.add(po, Vector2(-2.0, 0.0), Vector2(seed, 0.5)))
		ii.append(b.add(pi, Vector2(-2.0, 0.0), Vector2(seed, 0.5)))
	var cen := Vector3.ZERO
	for k in oi:
		cen += b.v[k] / oi.size()
	for k in loop.size():
		var k2 := (k + 1) % loop.size()
		var o: Vector3 = (b.v[oi[k]] + b.v[oi[k2]]) * 0.5 - cen
		b.tri(oi[k], oi[k2], ii[k2], o)
		b.tri(oi[k], ii[k2], ii[k], o)


# A plate's points along its lower edge: three (a middle one and one either side), the middle longest; `pts` how many.
static func _points(v: float, pts: float) -> float:
	return pow(0.5 + 0.5 * cos(v * PI * (pts - 1.0) / 1.0), 1.6)


# Pauldrons: three lames over each shoulder cap, laid like roof tiles down the arm (the inner over the outer, so they
# stand off further), each scalloped into three points: [where along the arm it roots (x out from her middle), length,
# how far round from the top it reaches either way (radians), how high it stands off the arm].
const PAULDRON := [
	[0.172, 0.102, 1.3, 0.03],
	[0.212, 0.108, 1.6, 0.021],
	[0.252, 0.112, 1.85, 0.012],
]


static func _pauldron_mesh() -> ArrayMesh:
	if _cache.has("pauldrons"):
		return _cache["pauldrons"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		for ri in PAULDRON.size():
			var r: Array = PAULDRON[ri]
			var x0: float = r[0]
			var len: float = r[1]
			var spread: float = r[2]
			var stand: float = r[3]
			var seed := K.hash1(ri * 7.1 + side * 3.3)
			_plate(b, func(u: float, v: float) -> Vector3:
				var l := len * (0.84 + 0.2 * _points(v, 3.0))
				var d := lerpf(0.0045, stand, smoothstep(0.0, 0.35, u)) + 0.013 * u * u + 0.0025 * (1.0 - v * v)
				return F.arm_point(side, x0 + l * u, v * spread * (1.0 + 0.06 * u), d),
				func(p: Vector3) -> Vector3: return (p - F.arm_center(side, absf(p.x))).normalized(), 6, 14, 0.0032, seed)
	_cache["pauldrons"] = b.commit()
	return _cache["pauldrons"]


# ================================================================ the gown: white and silver satin, a train behind

# The bell below the hips: [y, half width, half depth], flaring gently to the hem on the floor. Above it the gown is
# fitted: her own waist and hips, eased out.
const BELL := [[0.0, 0.58, 0.52], [0.12, 0.55, 0.49], [0.3, 0.49, 0.43], [0.6, 0.42, 0.36], [0.9, 0.355, 0.3],
		[1.05, 0.318, 0.263], [1.15, 0.292, 0.236], [1.25, 0.265, 0.205]]
const GOWN_TOP := 1.4
const GOWN_EASE := [[1.12, 0.032], [1.25, 0.017], [1.35, 0.009], [1.42, 0.007]]
const FLUTES := 14.0         # soft flutes round her, widening and deepening toward the hem
const TRAIN := 0.36          # how much longer the gown is behind, at the floor


# How far the flutes stand out at height y, th round from her front.
static func _flute(y: float, th: float) -> float:
	var k := smoothstep(1.12, 0.25, y)
	return 0.013 * k * (0.5 + 0.5 * cos(th * FLUTES + 0.5 * sin(th * 3.0)))


# The gown's surface at height y, `th` round from her front toward her left: fitted to her waist and hips, easing into
# a bell that falls from just under them; a train behind, lying out along the floor.
static func _gown_pt(y: float, th: float, flutes := true) -> Vector3:
	var hw := K.curve(F._col(BELL, 1), y)
	var hd := K.curve(F._col(BELL, 2), y)
	var bell := Vector3(sin(th) * hw, y, cos(th) * hd - 0.02 - 0.03 * pow(1.0 - y / 1.25, 2.0))
	if cos(th) < 0.0:
		bell.z *= 1.0 + TRAIN * pow(smoothstep(0.75, 0.0, y), 1.4) * smoothstep(0.0, -0.85, cos(th))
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
	b.paint(Color(PALETTE["white"]), P_GOWN)
	var base := b.v.size()
	b.tube(rings, false)
	# (COLOR.a: how far out on a flute, for the shader's light on them)
	for i in rings.size():
		var y: float = ys[i] if i < ys.size() else 0.03
		for j in m:
			var f := _flute(maxf(y, 0.03), TAU * j / m) / 0.013
			b.col[base + i * m + j] = Color(1, 1, 1, f)
	_cache["gown"] = b.commit()
	return _cache["gown"]


# ================================================================ the tassets: gold plates from the belt

# Where something hangs on the gown: rooted at th0 under the belt, `len` down, u along it, `w` (metres) across, `off`
# out from the gown (clear of its flutes), flaring out a little toward the tip.
const TAS_Y := 1.392


static func _tas_pt(th0: float, len: float, w: float, u: float, off: float) -> Vector3:
	var y := TAS_Y - len * u
	var c := _gown_pt(y, th0, false)
	var rad := maxf(Vector2(c.x, c.z).length(), 0.1)
	var th := th0 + w / rad
	var p := _gown_pt(y, th, false)
	var out := Vector3(p.x, 0.0, p.z).normalized()
	return p + out * (off + _flute(y, th) + 0.01 * u * u)


static func _gown_out(p: Vector3) -> Vector3:
	return Vector3(p.x, 0.0, p.z).normalized()


# The lames round her hips: [th (round from her front), length, half width at the root, stand-off]; alternate ones
# stand a little further out (they overlap their neighbours). Shorter behind (her wings hang there). Then the long
# pointed plate down her front over them all.
const TASSETS := [
	[0.62, 0.25, 0.068, 0.012], [1.1, 0.23, 0.07, 0.0165], [1.62, 0.2, 0.068, 0.012], [2.15, 0.16, 0.066, 0.0165],
	[2.7, 0.13, 0.07, 0.012],
]
const FRONT_PLATE := [0.31, 0.085, 0.022]     # length, half width at the root, stand-off


static func _tasset_mesh() -> ArrayMesh:
	if _cache.has("tassets"):
		return _cache["tassets"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
	for side: float in [-1.0, 1.0]:
		for ti in TASSETS.size():
			var t: Array = TASSETS[ti]
			var th0: float = float(t[0]) * side
			var len: float = t[1]
			var hw: float = t[2]
			var off: float = t[3]
			_plate(b, func(u: float, v: float) -> Vector3:
				# (a long leaf: full at the root, narrowing to one point, its sides curving in)
				var w := hw * (1.0 - 0.15 * u) * sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.45, 0.0) / 0.55, 1.6)))
				var uu := u * (1.0 - 0.1 * v * v)
				return _tas_pt(th0, len, w * v, uu, off + 0.003 * (1.0 - v * v)),
				_gown_out, 5, 6, 0.003, K.hash1(ti * 5.3 + side * 2.1 + 9.0))
	# the long plate down her front: a pointed shield from under the belt's medallion
	_plate(b, func(u: float, v: float) -> Vector3:
		var w: float = float(FRONT_PLATE[1]) * (1.0 - 0.25 * u) * sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.35, 0.0) / 0.65, 1.5)))
		var uu := u * (1.0 - 0.08 * v * v)
		return _tas_pt(0.0, float(FRONT_PLATE[0]), w * v, uu, float(FRONT_PLATE[2]) + 0.004 * (1.0 - v * v)),
		_gown_out, 8, 8, 0.0035, 0.77)
	_cache["tassets"] = b.commit()
	return _cache["tassets"]


# ================================================================ ribbons of light at her sides

# Glowing ribbons from under the tassets at her sides, falling down the gown a little off it and out across the floor
# behind her: [th at the top, how far round they drift toward her back by the hem, width, how far they trail on the
# floor, which way the trail curls, how long (1 to the floor)]. Behind her hands (they hang at her sides), well clear of
# the gown (the shader sways them).
const RIBBONS := [
	[1.8, 0.3, 0.1, 0.32, 1.0, 1.0], [2.25, 0.24, 0.064, 0.0, 1.0, 0.62],
	[-1.8, -0.3, 0.1, 0.32, -1.0, 1.0], [-2.25, -0.24, 0.064, 0.0, -1.0, 0.62],
]
const RIB_N := 44
const RIB_TOP := 1.33


static func _ribbon_path(r: Array) -> Array:
	var th0: float = r[0]
	var wind: float = r[1]
	var trail: float = r[3]
	var curl: float = r[4]
	var reach: float = r[5]
	var pts := []
	var nrm := []
	var y_end := lerpf(RIB_TOP, 0.035, reach)
	var nd := 34 if trail > 0.0 else RIB_N - 1
	for i in nd + 1:
		var t := float(i) / nd
		var y := lerpf(RIB_TOP, y_end, t)
		var th := th0 + wind * smoothstep(0.0, 1.0, t)
		var p := _gown_pt(y, th)
		var out := Vector3(p.x, 0.0, p.z).normalized()
		# (out from under the tassets, then standing further off the gown as it falls: light, not cloth lying on it)
		var off := 0.026 + 0.036 * smoothstep(1.25, 0.5, y)
		if trail > 0.0:
			off *= 1.0 - 0.75 * smoothstep(0.3, 0.06, y)
		pts.append(p + out * off)
		nrm.append(out)
	if trail > 0.0:
		var hem: Vector3 = pts[pts.size() - 1]
		var away := Vector3(hem.x, 0.0, hem.z).normalized()
		var back := (away + Vector3(0, 0, -1.4)).normalized()
		var nf := RIB_N - nd - 1
		for i in range(1, nf + 1):
			var t := float(i) / nf
			var dirn := back.rotated(Vector3.UP, curl * 0.9 * t * t)
			var p := hem + dirn * trail * t
			p.y = lerpf(hem.y, 0.012, smoothstep(0.0, 0.35, t))
			pts.append(p)
			nrm.append(away.lerp(Vector3.UP, smoothstep(0.0, 0.3, t)).normalized())
	return [pts, nrm]


static func _ribbon_mesh() -> ArrayMesh:
	if _cache.has("ribbons"):
		return _cache["ribbons"]
	var b := K.Bag.new()
	b.use(F.skirt_rule())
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
		b.paint(Color(float(ri) / RIBBONS.size(), 1.0, 1.0, 1.0), 0.0)
		var idx := []
		var along := 0.0
		for i in n:
			if i > 0:
				along += (pts[i] as Vector3).distance_to(pts[i - 1])
			var t := along / total
			var tg: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
			var nn: Vector3 = nrm[i]
			var ac := nn.cross(tg).normalized()
			# (gathered narrow under the tassets, opening out down the gown, drawn out to a point at its end)
			var w: float = float(r[2]) * (0.45 + 0.55 * smoothstep(0.0, 0.25, t)) * (1.0 - 0.9 * pow(smoothstep(0.7, 1.0, t), 1.2))
			var row := []
			for j in 5:
				var v := float(j - 2) / 2.0
				var p: Vector3 = (pts[i] as Vector3) + ac * w * 0.5 * v + nn * 0.004 * (1.0 - v * v)
				# (UV: across -1..1, along 0..1; UV2: its seed and length; NORMAL: out from the gown, for the sway)
				row.append(b.add(p, Vector2(v, t), Vector2(seed, total)))
			idx.append(row)
		for i in n - 1:
			for j in 4:
				var o: Vector3 = nrm[i]
				b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], o)
				b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], o)
	_cache["ribbons"] = b.commit()
	return _cache["ribbons"]


static func ribbon_material() -> ShaderMaterial:
	return K.material("sun_priestess_ribbon", RIBBON_SHADER, {"light_col": Color("#86c2ff"), "core_col": Color("#ffffff"),
			"deep_col": Color("#4a86e0")})


# Light, not cloth: drawn unshaded and premultiplied (it glows over whatever is behind it and covers a little), no fog
# (a premultiplied shader sits in a box of fog in a real map otherwise), no shadows. Each ribbon sways on its own clock,
# most toward its end (never as far as it stands off the gown); a bright core runs down its middle, its edges soft;
# pulses of light stream down it.
const RIBBON_SHADER := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 light_col; uniform vec3 core_col; uniform vec3 deep_col;
varying vec2 sl;
varying float rib;

void vertex() {
	sl = UV2;
	rib = COLOR.r;
	float t = UV.y;
	float s = UV2.x * 17.0;
	float k = smoothstep(0.08, 1.0, t);
	float w1 = sin(TIME * 1.15 + t * 5.5 + s);
	float w2 = sin(TIME * 0.73 - t * 3.1 + s * 1.7);
	VERTEX += NORMAL * (0.008 * w1 + 0.004 * w2) * k;
	VERTEX.y += 0.004 * w2 * k;
}

void fragment() {
	float v = abs(UV.x);
	float t = UV.y;
	float s = sl.x * 13.0;
	float len = sl.y;
	// soft edges, a bright core
	float body = 1.0 - smoothstep(0.55, 1.0, v);
	float core = exp(-pow(v / 0.22, 2.0));
	// light streaming down it: soft pulses, each ribbon its own pace
	float flow = 0.5 + 0.5 * sin((t * len * 9.0 - TIME * (1.4 + 0.3 * sl.x)) * 6.2832 * 0.5 + s);
	float fine = 0.5 + 0.5 * sin(t * len * 70.0 - TIME * 3.0 + v * 2.0 + s);
	float shimmer = 0.85 + 0.15 * fine;
	// it fades in out from under the tassets, and toward its point
	float ends = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.82, 1.0, t) * 0.7);
	vec3 col = mix(deep_col, light_col, body);
	col = mix(col, core_col, core * (0.65 + 0.35 * flow));
	float a = body * ends * (0.55 + 0.3 * core + 0.15 * flow) * shimmer;
	float glow = 1.25 + 0.6 * core * flow;
	vec3 c = pow(col, vec3(2.2)) * glow;
	ALBEDO = c * a;
	ALPHA = a * 0.8;
}
"""


# Legs in white stockings and gold slippers (the figure's legs and feet): hidden by the gown until she runs.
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


# ================================================================ her crown: the sun-star halo

# A radiant star standing upright behind her head (H34, Ted's pick): a gold ring with a glowing rim round a dark,
# polished, domed centre; long sharp gold rays all round it (four great ones up, down and to the sides, each flanked by
# two thin spikes, shorter ones on the diagonals, more between, and the smallest between those), dark steel points in
# the gaps under the rays. It turns very slowly and light runs out along its rays (SUNSTAR_SHADER, from TIME). Fitted
# to the head's hull (any angel's head): its middle a little under the top of the head, just behind it. In the head
# bone's space; the star in its own xy plane, facing +z.
const STAR_R := 0.086          # the ring's middle
const STAR_TILT := 0.1         # leaning back a touch, so the third-person camera behind her sees its face
# The rays: [angle from straight up (radians, toward her left), length from the middle, half width at the root, kind
# (0 great, 1 flanking spike, 2 diagonal, 3 between, 4 small)].
static func _rays() -> Array:
	var out := []
	for q in 4:
		var a := q * PI * 0.5
		var len: float = [0.27, 0.215, 0.2, 0.215][q]
		out.append([a, len, 0.017, 0])
		for s: float in [-1.0, 1.0]:
			out.append([a + s * 0.12, len * 0.68, 0.0075, 1])
		out.append([a + PI * 0.25, 0.168, 0.0135, 2])
	for i in 8:
		out.append([PI * 0.125 + i * PI * 0.25, 0.138, 0.0105, 3])
	for i in 16:
		out.append([PI * 0.0625 + i * PI * 0.125, 0.115, 0.0072, 4])
	return out


static func crown(hull: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "SunStarHalo"
	var top := -INF
	var hs := 0.0
	var zb := INF
	for p in hull:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	for p in hull:
		if p.y > top - 0.16:
			zb = minf(zb, p.z)
	var k := hs / 0.15
	var c := Vector3(0, top + 0.008 * k, zb - 0.04 * k)
	var mi := MeshInstance3D.new()
	mi.name = "Star"
	mi.mesh = _star_mesh(k)
	mi.position = c
	mi.rotation = Vector3(-STAR_TILT, 0, 0)
	mi.material_override = K.material("sun_priestess_star", SUNSTAR_SHADER, {"gold_col": Color(PALETTE["gold"]),
			"gold_hi_col": Color(PALETTE["gold_hi"]), "gold_dark_col": Color(PALETTE["gold_dark"]),
			"rim_col": Color("#ffd23c"), "dark_col": Color("#24262c"), "steel_col": Color("#4a4d55")})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	var l := OmniLight3D.new()
	l.name = "StarLight"
	l.light_color = Color(1.0, 0.82, 0.5)
	l.light_energy = 0.45
	l.omni_range = 1.2 * k
	l.light_specular = 0.0
	l.light_volumetric_fog_energy = 0.0
	l.position = c + Vector3(0, 0, 0.06 * k)
	n.add_child(l)
	return n


# The star in its own space. UV2.x: what a vertex belongs to (0 the gold ring, 1 the dark centre, 2 the glowing rim, 3 a
# ray, 4 a dark steel point), UV2.y: a ray's own seed; UV: on a ray (across -1..1, along 0 root .. 1 tip), on the ring
# (round it 0..1, round its section 0..1).
static func _star_mesh(k: float) -> ArrayMesh:
	var key := "star_%.3f" % k
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(["head"])
	b.paint(Color(1, 1, 1), 0.0)
	var R := STAR_R * k
	var segs := 44
	# the ring: a rounded section (wider across than deep) carried round; its inner face (UV.x 0.3 .. 0.7 round the
	# section) is the glowing rim
	b.group()
	var rings := []
	for s in segs + 1:
		var a := TAU * s / segs
		var out := Vector3(sin(a), cos(a), 0.0)
		var ring := []
		for j in 10:
			var ph := TAU * j / 10.0
			ring.append(out * (R + cos(ph) * 0.0135 * k) + Vector3(0, 0, sin(ph) * 0.0105 * k))
		rings.append(ring)
	var base := b.v.size()
	b.tube(rings, false)
	for i in range(base, b.v.size()):
		b.uv2[i] = Vector2(0.0, 0.0)
	# the dark centre: a lens, domed both ways
	b.group()
	base = b.v.size()
	var cr := R - 0.011 * k
	b.blob(Vector3.ZERO, 10, 28, func(d: Vector3) -> Vector3: return Vector3(d.x * cr, d.y * cr, d.z * 0.0125 * k))
	for i in range(base, b.v.size()):
		b.uv2[i] = Vector2(1.0, 0.0)
	# the dark steel points between the rays, a little behind them (both faces: they are thin solid blades)
	for i in 16:
		var a := PI * 0.0625 + i * PI * 0.125
		_blade(b, a, R - 0.004 * k, R + 0.05 * k, 0.0125 * k, 0.0035 * k, -0.002 * k, 4.0, K.hash1(i * 3.3 + 1.0), 3)
	# the rays: sharp four-sided spikes from inside the ring out to a point, the ridge on each face
	var rs := _rays()
	for i in rs.size():
		var r: Array = rs[i]
		var t := 0.0072 * k if int(r[3]) == 0 else (0.0058 * k if int(r[3]) == 2 else 0.0045 * k)
		_blade(b, float(r[0]), R - 0.002 * k, float(r[1]) * k, float(r[2]) * k, t, 0.0, 3.0, K.hash1(i * 7.7 + 0.3), 4)
	_cache[key] = b.commit_rigid()
	return _cache[key]


# A blade: from r0 to its point at r1 along the angle a (from straight up toward +x), half width hw and half thickness
# th at the root, narrowing in a gentle concave sweep to the point; four faces (two each side of the ridge, front and
# back). `z` shifts it off the star's plane; `kind` is UV2.x; n rows along it.
static func _blade(b, a: float, r0: float, r1: float, hw: float, th: float, z: float, kind: float, seed: float, n: int) -> void:
	var dv := Vector3(sin(a), cos(a), 0.0)
	var side := Vector3(cos(a), -sin(a), 0.0)
	var fwd := Vector3(0, 0, 1)
	b.group()
	var rows := []
	for i in n:
		var t := float(i) / (n - 1)
		var w := hw * pow(1.0 - t, 1.15) * (1.0 - 0.18 * sin(t * PI))
		var d := th * pow(1.0 - t, 0.9)
		var c := dv * lerpf(r0, r1, t) + fwd * z
		rows.append([c + side * w, c + fwd * d, c - side * w, c - fwd * d])
	var tip := dv * r1 + fwd * z
	var ids := []
	for i in n:
		var t := float(i) / (n - 1)
		var row := []
		for j in 4:
			var across: float = [1.0, 0.0, -1.0, 0.0][j]
			row.append(b.add(rows[i][j], Vector2(across, t), Vector2(kind, seed)))
		ids.append(row)
	var ti: int = b.add(tip, Vector2(0, 1), Vector2(kind, seed))
	for i in n - 1:
		for j in 4:
			var j2 := (j + 1) % 4
			var mid: Vector3 = (b.v[ids[i][j]] + b.v[ids[i][j2]]) * 0.5 - (dv * lerpf(r0, r1, float(i) / (n - 1)) + fwd * z)
			b.tri(ids[i][j], ids[i][j2], ids[i + 1][j2], mid)
			b.tri(ids[i][j], ids[i + 1][j2], ids[i + 1][j], mid)
	for j in 4:
		var j2 := (j + 1) % 4
		var mid: Vector3 = (b.v[ids[n - 1][j]] + b.v[ids[n - 1][j2]]) * 0.5 - tip + dv * 0.001
		b.tri(ids[n - 1][j], ids[n - 1][j2], ti, mid)


const SUNSTAR_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 gold_col; uniform vec3 gold_hi_col; uniform vec3 gold_dark_col; uniform vec3 rim_col;
uniform vec3 dark_col; uniform vec3 steel_col;
varying vec2 who;
varying vec3 lp;

void vertex() {
	who = UV2;
	lp = VERTEX;
	// (the whole star turns very slowly about its middle)
	float a = TIME * 0.045;
	mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xy = r * VERTEX.xy;
	NORMAL.xy = r * NORMAL.xy;
}

void fragment() {
	vec3 nsafe = dot(NORMAL, NORMAL) > 1e-12 ? NORMAL : vec3(0.0, 0.0, 1.0);
	NORMAL = nsafe;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(nsafe, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float env = smoothstep(-0.45, 0.75, reflect(-wv, wn).y);
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec3 gold = mix(gold_col, gold_hi_col, 0.3 * env) * (0.84 + 0.24 * env);
	vec3 c = gold;
	vec3 emit = gold_hi_col * env * 0.06;
	float rough = 0.25;
	float spec = 0.6;
	float metal = 0.55;
	float kind = who.x;
	float r = length(lp.xy);
	if (kind < 0.5) {
		// the ring: polished, fine radial grooves round its face
		float g = 0.5 + 0.5 * sin(atan(lp.x, lp.y) * 180.0);
		g = mix(g, 0.5, smoothstep(0.3, 0.8, fwidth(atan(lp.x, lp.y) * 180.0) / 6.2832));
		c *= 1.05 + 0.08 * (g - 0.5) * smoothstep(0.004, 0.009, abs(lp.z));
		float rimk = smoothstep(0.26, 0.38, UV.x) * (1.0 - smoothstep(0.62, 0.74, UV.x));
		c = mix(c, mix(rim_col, vec3(1.0, 0.97, 0.85), 0.35), rimk);
		emit += rim_col * rimk * (1.6 + 0.35 * sin(TIME * 1.3));
		metal *= 1.0 - rimk;
	} else if (kind < 1.5) {
		// the dark centre: deep polished gunmetal, the sky's light sliding over it, the glowing rim mirrored warm round its
		// edge, a faint slow swirl of light within
		float rr = r / 0.075;
		c = dark_col * (0.75 + 0.7 * env);
		float sw = 0.5 + 0.5 * sin(atan(lp.x, lp.y) * 3.0 + rr * 6.0 - TIME * 0.6);
		emit = rim_col * smoothstep(0.7, 1.0, rr) * 0.22 + rim_col * sw * 0.035 * (1.0 - rr);
		emit += vec3(0.75, 0.8, 0.9) * pow(env, 3.0) * 0.08;
		rough = 0.14; spec = 0.8; metal = 0.85;
	} else if (kind < 2.5) {
		// the rim: bright warm gold light, breathing slowly
		c = mix(rim_col, vec3(1.0, 0.97, 0.85), 0.35);
		emit = rim_col * (1.6 + 0.35 * sin(TIME * 1.3));
		metal = 0.0; rough = 0.4;
	} else if (kind < 3.5) {
		// a ray: brighter toward its point, its ridge lit, a soft pulse of light running out along it now and then
		float t = UV.y;
		float ridge = 1.0 - smoothstep(0.0, 0.35, abs(UV.x));
		c = mix(gold, gold_hi_col, 0.2 * t + 0.25 * ridge);
		c = mix(c, gold_dark_col, 0.25 * (1.0 - t) * (1.0 - ridge) * 0.5);
		float run = fract(TIME * 0.22 + who.y * 7.0);
		float pulse = exp(-pow((t - run * 1.4 + 0.2) * 7.0, 2.0));
		emit += gold_hi_col * (0.1 * t + 0.45 * pulse);
	} else {
		// a dark steel point: blued steel, a thin gold edge
		float edge = smoothstep(0.75, 0.98, abs(UV.x));
		c = mix(steel_col * (0.85 + 0.3 * env), gold, edge * 0.8);
		rough = 0.3; spec = 0.6; metal = 0.7;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	RIM = 0.15;
	RIM_TINT = 0.5;
}
"""


# ================================================================ her wings: great golden feathers, spread wide

# Built as rising_phoenix.gd's (from storm_seraph.gd's and lightkeeper.gd's): three sections for the articulated wing
# system, "Arm" (from the shoulder), its child "Forearm" (pivot at the elbow) and its child "Hand" (pivot at the
# wrist), each its own "Feathers" mesh. The leading edge is one smooth curve wrapped in a soft rounded edge; coverts in
# rows like roof tiles; secondaries and tertials along the arm; ten long primaries fanned wide from the hand (the
# picture's wings spread broad, so the wrist and hand reach further out than the Phoenix's). Every feather is a cupped
# vane (_vane); FEATHER_SHADER draws them: rich gold along the leading edge, warm amber in the shade toward the trailing
# edge (COLOR.g, from where each point lies: _heat), every feather paling to sunlit champagne gold at its tip.
const WING_ROOT := Vector3(0.085, 1.70, -0.135)
const WING_SCALE := 1.38
const G_ELBOW := Vector2(0.2, 0.3)
const G_WRIST := Vector2(0.47, 0.63)
const G_HAND := Vector2(0.72, 0.57)
const T_WRIST := 2.0 / 3.0


static func wings(_skin := "") -> Node3D:
	var n := Node3D.new()
	n.name = "Wings"
	var mat := feather_material()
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
# UV2 = (seed, length), COLOR = (pos, heat, deepening toward its tip, 1), part = kind (FEATHER_SHADER).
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




static func feather_material() -> ShaderMaterial:
	return K.material("sun_priestess_feather", FEATHER_SHADER, {"amber_col": Color("#c28a34"), "gold_col": Color("#efc350"),
			"bright_col": Color("#ffdc72"), "pale_col": Color("#fff4d2"), "hot_col": Color("#fff6d8")})


# The feather look (her wings). Kinds (CUSTOM0.w): 0 a primary, 1 a secondary, 2 a covert, 3 the wing's leading edge
# (COLOR.a 1 its upper side). Its base gold by COLOR.g (the heat: 1 rich gold along the leading edge, lower toward the
# trailing edge, into warm amber); every feather paling toward its tip into sunlit champagne gold, beneath a shade
# deeper; a gold sheen (the sky's light from the reflected direction) and a faint light of their own at the tips.
const FEATHER_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 amber_col; uniform vec3 gold_col; uniform vec3 bright_col; uniform vec3 pale_col; uniform vec3 hot_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float vn(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h3(vec3(i, 1.7, 3.1)), h3(vec3(i + 1.0, 1.7, 3.1)), f); }

vec3 ramp(float h) {
	h = clamp(h, 0.0, 1.0);
	vec3 c = mix(amber_col, gold_col, smoothstep(0.0, 0.5, h));
	return mix(c, bright_col, smoothstep(0.55, 1.0, h));
}

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float av = abs(v);
	float seed = sl.x;
	float len = sl.y;
	float pos = vc.r;
	float heat = 0.35 + 0.65 * vc.g;
	bool top = FRONT_FACING;
	vec3 nsafe = dot(NORMAL, NORMAL) > 1e-12 ? NORMAL : vec3(0.0, 0.0, 1.0);
	NORMAL = nsafe;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(nsafe, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float env = smoothstep(-0.4, 0.8, reflect(-wv, wn).y);
	vec3 col;
	float glow = 0.0;
	if (kind > 2.5 && kind < 3.5) {
		// the leading edge: rich gold, tiny scalloped feathers over it
		col = mix(ramp(0.75), bright_col, vc.a * 0.6);
		vec2 sp = vec2(UV.y * 150.0, UV.x * 14.0);
		sp.x += 0.5 * floor(sp.y);
		float sc = length(vec2(fract(sp.x) - 0.5, (fract(sp.y) - 0.15) * 0.6));
		float scf = smoothstep(0.25, 0.9, fwidth(sp.x));
		col *= mix(0.92 + 0.1 * smoothstep(0.15, 0.5, sc), 0.98, scf);
	} else {
		// a feather: its base gold, paling to champagne toward the tip (more on the flight feathers), beneath a shade deeper
		float covert = (kind > 1.5 && kind < 2.5) ? 1.0 : 0.0;
		col = ramp(top ? heat : heat - 0.15) * (top ? 1.0 : 0.84);
		float pale = smoothstep(mix(0.45, 0.55, covert), 1.0, u) * mix(0.85, 0.55, covert);
		col = mix(col, pale_col, pale * (top ? 1.0 : 0.7));
		glow = smoothstep(0.82, 1.0, u) * (1.0 - covert * 0.6);
		// barbs sweep out from the rachis toward the tip (fading out where they would shimmer)
		float ph = (u * len - av * 0.025) * 650.0;
		float barbs = 0.5 + 0.5 * sin(ph + seed * 40.0);
		barbs = mix(barbs, 0.5, smoothstep(0.2, 0.7, fwidth(ph) / 6.2832));
		col *= 0.94 + 0.09 * barbs;
		// the rachis: a fine bright line down the middle, tapering
		float rw = mix(0.05, 0.012, u);
		float rl = (1.0 - smoothstep(rw, rw + 1.5 * fwidth(v), av)) * (1.0 - smoothstep(0.85, 0.98, u));
		col = mix(col, mix(bright_col, hot_col, 0.4), rl * 0.5);
		// soft shading: the covered root darker, each feather's edge a touch darker, each a hair different
		col *= 1.0 - 0.16 * (1.0 - smoothstep(0.0, 0.45, u)) * (kind > 1.5 ? 0.7 : 1.0);
		col *= 1.0 - 0.07 * smoothstep(0.7, 1.0, av);
		col *= 0.96 + 0.08 * h3(vec3(seed * 29.0, 1.0, 1.0));
	}
	// (a gold sheen: brighter where it mirrors the sky)
	col *= 0.9 + 0.18 * env;
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = 0.5;
	SPECULAR = 0.45;
	METALLIC = 0.22;
	float sun = 0.85 + 0.15 * vn(TIME * 0.8 - pos * 5.0 + seed * 3.0);
	EMISSION = pow(col, vec3(2.2)) * 0.07 + pow(hot_col, vec3(2.2)) * glow * 0.18 * sun;
	BACKLIGHT = pow(clamp(col, 0.0, 1.0), vec3(2.2)) * 0.35;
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
	return K.material("sun_priestess" + ("2" if two_sided else ""), head + SHADER, params)


const SHADER := """
uniform vec3 skin_col; uniform vec3 gilt_col;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col;
uniform vec3 white_col; uniform vec3 silver_col; uniform vec3 silver_dark_col; uniform vec3 sleeve_col;
uniform vec3 gem_col; uniform vec3 glow_col; uniform vec3 glow_hot_col;
uniform vec3 stockings_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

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
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
// (a soft ridge of half width w: 1 on its line, falling smoothly to 0; for relief, where a hard band would alias)
float ridge(float d, float w) { return exp(-pow(d / w, 2.0)); }

// Relief from a height field h (model units) on the surface: the normal tipped by h's slope across the screen
// (screen-space bump), faded out where it would shimmer.
vec3 bump(vec3 n, vec3 pos, float h, float k) {
	vec3 dpx = dFdx(pos);
	vec3 dpy = dFdy(pos);
	float hx = dFdx(h) * k;
	float hy = dFdy(h) * k;
	vec3 r1 = cross(dpy, n);
	vec3 r2 = cross(n, dpx);
	float det = dot(dpx, r1);
	vec3 g = sign(det) * (hx * r1 + hy * r2);
	vec3 nn = abs(det) * n - g;
	return length(nn) > 1e-12 ? normalize(nn) : n;
}

// The bodice's sculpted relief and its engraved lines at (ax, y) on her front (fr 1) or back: returns (height, groove).
vec2 bodice_relief(float ax, float y, float fr) {
	float h = 0.0;
	float groove = 0.0;
	// a ridge down her breastbone, from under the sun-stone to her waist
	h += 0.0016 * ridge(ax, 0.0055) * smoothstep(1.43, 1.47, y) * (1.0 - smoothstep(1.74, 1.77, y)) * fr;
	// a sculpted arc round each breast: from beside the breastbone, under the fullest and up to the armpit
	vec2 bq = vec2(ax - 0.079, (y - 1.648) * 1.12);
	float bd = length(bq);
	float arc = smoothstep(0.03, -0.04, bq.y + 0.4 * bq.x) * smoothstep(0.005, 0.02, ax);
	h += 0.0019 * ridge(bd - 0.074, 0.0042) * arc * fr;
	groove += ridge(bd - 0.083, 0.0016) * arc * fr;
	// sweeping lines up over her upper chest toward the shoulders, like the strokes of rays
	if (y > 1.66) {
		for (int i = 0; i < 3; i++) {
			float y0 = 1.722 + 0.03 * float(i);
			float l = y - (y0 + 0.62 * ax - 0.9 * ax * ax);
			float on = smoothstep(0.02, 0.035, ax) * (1.0 - smoothstep(0.16, 0.2, ax)) * smoothstep(1.68, 1.7, y);
			h += 0.0011 * ridge(l, 0.0035) * on * fr;
			groove += ridge(l + 0.006, 0.0013) * on * fr;
		}
	}
	// ribbed bands under the bust, dipping to a point at her middle, narrowing to the waist
	for (int i = 0; i < 4; i++) {
		float y0 = 1.552 - 0.031 * float(i);
		float l = y - (y0 + mix(0.42, 0.22, float(i) / 3.0) * min(ax, 0.12));
		h += 0.0013 * ridge(l, 0.0042) * smoothstep(1.43, 1.445, y);
		groove += ridge(l - 0.0078, 0.0013) * smoothstep(1.43, 1.445, y);
	}
	return vec2(h, clamp(groove, 0.0, 1.0));
}

void fragment() {
	vec3 c = vcol.rgb;
	float rough = 0.6;
	float spec = 0.35;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	vec3 nv = normalize(NORMAL);
	vec3 nsafe = dot(NORMAL, NORMAL) > 1e-12 ? NORMAL : vec3(0.0, 0.0, 1.0);
	NORMAL = nsafe;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(nsafe, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float ndv = clamp(dot(nv, normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	// polished gold: the sky's light from the reflected direction (so it reads as gold indoors too)
	float env = smoothstep(-0.45, 0.75, reflect(-wv, wn).y);
	vec3 gold = mix(gold_col, gold_hi_col, 0.3 * env) * (0.84 + 0.22 * env) * (0.97 + 0.05 * n3(rp * vec3(40.0, 700.0, 40.0)));
	bool is_gold = false;
	if (part < 0.5) {
		// skin (her hands; her head draws its own the same), a faint sunlit warmth at its edges
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		// (up her chest and neck the skin's fill eases to her face's, so face, neck and chest share one shade tone:
		// Ted, Dec 9, "in shade the base of the neck and upper chest go dark/mauve")
		back = mix(skin_col * vec3(0.55, 0.3, 0.18) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
		c = mix(c, gilt_col, fres * 0.1);
		rough = 0.5;
		spec = 0.4;
	} else if (part < 1.5) {
		is_gold = true;
		c = gold;
		float kind = vcol.a;
		if (kind > 0.7) {
			// a plate (pauldron, tasset): polished, a raised rim round it, an engraved line just inside the rim, fine rays
			// fanning down it to its points; its inside a shade darker
			float inner = step(0.75, UV2.y);
			float rimband = UV.x < -1.5 ? 1.0 : 0.0;
			float ins = min(1.0 - abs(UV.x), (1.0 - UV.y) * 1.6);
			float line = band(ins - 0.13, 0.012) * (1.0 - rimband);
			float edge = (1.0 - smoothstep(0.0, 0.08, ins)) * (1.0 - rimband);
			float rays = band(fract(UV.x * 2.0 + 0.5) - 0.5, 0.025) * smoothstep(0.25, 0.5, UV.y) * step(0.2, ins);
			float h = 0.0012 * (1.0 - smoothstep(0.0, 0.1, ins)) - 0.0006 * ridge(ins - 0.13, 0.012);
			NORMAL = bump(NORMAL, VERTEX, h, 1.0 - smoothstep(0.002, 0.006, length(fwidth(rp))));
			c = mix(c, gold_hi_col, edge * 0.35 + rimband * 0.3);
			c = mix(c, gold_dark_col, line * 0.55 + rays * 0.25);
			c *= mix(1.0, 0.72, inner);
			c *= 0.97 + 0.06 * h3(vec3(UV2.x * 31.0, 2.0, 2.0));
		} else if (kind > 0.5) {
			// a cuff: rays engraved round it, pointing down toward her hand, a polished ring near each end
			float ax = abs(rp.x);
			float s = fract(UV.x * 18.0);
			float tri = abs(s - 0.5) * 2.0;
			float pt = (ax - 0.83) / 0.11;
			float ray = inside(tri - (1.0 - pt) * 0.9) * step(0.0, pt) * step(pt, 1.0);
			c = mix(c, gold_hi_col, ray * 0.28);
			c = mix(c, gold_dark_col, band(tri - (1.0 - pt) * 0.9, 0.03) * step(0.0, pt) * step(pt, 1.0) * 0.5);
			float rings = band(ax - 0.816, 0.0012) + band(ax - 0.948, 0.0012);
			c = mix(c, gold_hi_col, clamp(rings, 0.0, 1.0) * 0.6);
		} else if (kind > 0.3) {
			// the belt: a run of small engraved rays all the way round, bright edges
			float s = atan(rp.x, rp.z) * 0.2;
			float f = fract(s / 0.016);
			float yy = (rp.y - 1.395) / 0.026;
			float tri = abs(f - 0.5) * 2.0;
			c = mix(c, gold_dark_col, band(tri - yy, 0.035) * step(0.0, yy) * step(yy, 1.0) * 0.5);
			c = mix(c, gold_hi_col, (band(rp.y - 1.4245, 0.0012) + band(rp.y - 1.3935, 0.0012)) * 0.5);
		} else if (kind > 0.15) {
			// the slippers: plain gold
		} else {
			// rims, settings, the collar, a medallion's rays: brighter, more polished
			c = mix(gold, gold_hi_col, 0.22);
			emit += gold_hi_col * 0.03;
		}
		rough = kind > 0.15 ? 0.28 : 0.22;
		spec = 0.6;
	} else if (part < 2.5) {
		// the bodice: sculpted gold below the neckline, skin above it. The neckline: round the base of her neck, just
		// outside where the head's own neck comes up out of the body (r_n), dipping to a small V at her front.
		float ax = abs(rp.x);
		float front = smoothstep(-0.01, 0.03, rp.z);
		float r_n = length(vec2(rp.x, (rp.z - 0.006) / 1.05));
		float v_y = 1.842 + 0.03 * min(ax / 0.03, 1.0);
		float skin_here = max(step(1.872, rp.y) * (1.0 - smoothstep(0.092, 0.095, r_n)), step(v_y, rp.y) * front * step(ax, 0.03));
		float dn = rp.y - mix(1.872, v_y, front * step(ax, 0.035));
		if (skin_here > 0.5) {
			c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
			back = mix(skin_col * vec3(0.55, 0.3, 0.18) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, rp.y) * (1.0 - smoothstep(0.14, 0.22, abs(rp.x))));
			c = mix(c, gilt_col, fres * 0.1);
			rough = 0.5;
			spec = 0.4;
		} else {
			is_gold = true;
			float fr = smoothstep(-0.04, 0.04, rp.z);
			vec2 rel = bodice_relief(ax, rp.y, fr);
			// (a raised rim just under the neckline)
			float rim_d = min(abs(dn + 0.005), max(r_n - 0.098, 0.0) + abs(rp.y - 1.866) * 2.0);
			float rimh = ridge(rim_d, 0.0035) * (1.0 - step(1.0, rp.y - 1.9 + (r_n - 0.11) * 4.0));
			float h = rel.x + 0.0016 * ridge(dn + 0.005, 0.0032) * step(r_n, 0.13);
			NORMAL = bump(NORMAL, VERTEX, h, 1.0 - smoothstep(0.002, 0.006, length(fwidth(rp))));
			vec3 wn2 = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
			float env2 = smoothstep(-0.45, 0.75, reflect(-wv, wn2).y);
			c = mix(gold_col, gold_hi_col, 0.3 * env2) * (0.84 + 0.22 * env2) * (0.97 + 0.05 * n3(rp * vec3(40.0, 700.0, 40.0)));
			c = mix(c, gold_dark_col, rel.y * 0.5);
			c = mix(c, gold_hi_col, smoothstep(0.0006, 0.0016, h) * 0.18);
			// (her back: plain polished gold with the ribs, under her hair and wings)
			rough = 0.26;
			spec = 0.6;
		}
	} else if (part < 3.5) {
		// the gown: white satin, silvery in the folds and lit on the flutes' crowns, a soft sheen at grazing angles; a gold
		// underskirt showing down her front between the white panels; long gold bands down the panels' edges; a gold hem
		// of rays; now and then a tiny glint of sunlight in the satin
		float fl = vcol.a;
		float a = atan(rp.x, rp.z);
		float aa = abs(a);
		float hgt = clamp((rp.y - 0.02) / 1.15, 0.0, 1.0);
		vec3 base = mix(silver_col, white_col, smoothstep(0.1, 0.9, fl) * 0.7 + 0.3);
		base = mix(base, silver_dark_col, (1.0 - smoothstep(0.0, 0.35, fl)) * 0.35 * smoothstep(1.1, 0.4, rp.y));
		c = base * (0.95 + 0.05 * n3(vec3(a * 30.0, rp.y * 3.0, 1.0)));
		c = mix(c, vec3(1.0), fres * 0.25);
		float sheen = pow(clamp(1.0 - abs(dot(wn, wv)), 0.0, 1.0), 3.0);
		c += silver_col * sheen * 0.12;
		// the gold underskirt down her front (opening wider toward the hem), the white panels' edges over it
		float pw = mix(0.32, 0.12, smoothstep(0.05, 1.0, hgt));
		float panel = inside(aa - pw);
		vec3 g = mix(gold_col, gold_hi_col, 0.25 * env) * (0.86 + 0.22 * env);
		// (fine vertical pleats in it, a lattice of small diamonds)
		float pl = 0.5 + 0.5 * sin(a * 240.0);
		pl = mix(pl, 0.5, smoothstep(0.3, 0.8, fwidth(a * 240.0) / 6.2832));
		g *= 0.95 + 0.06 * pl;
		vec2 dq = vec2(a * 0.45 / 0.03, rp.y / 0.045);
		float dia = abs(fract(dq.x + dq.y) - 0.5) + abs(fract(dq.x - dq.y) - 0.5);
		g = mix(g, gold_dark_col, band(dia - 0.5, 0.02) * 0.12 * (1.0 - smoothstep(0.004, 0.012, length(fwidth(rp)))));
		c = mix(c, g, panel);
		// (the panels' edges: a gold band each, a soft shade on the underskirt beside it)
		float pe = band(aa - pw - 0.012, 0.011);
		c = mix(c, g * 1.08, pe);
		c *= 1.0 - 0.18 * panel * (1.0 - smoothstep(0.0, 0.06, pw - aa));
		// long gold bands down the white panels
		float lb = band(aa - (pw + 0.55 + 0.1 * (1.0 - hgt)), 0.008) * smoothstep(0.02, 0.1, rp.y);
		c = mix(c, g, lb * 0.9);
		// the hem: a gold band, rays rising from it
		float hb = inside(rp.y - 0.055);
		float s = fract(a * 0.3 / 0.035);
		float tri = abs(s - 0.5) * 2.0;
		float rayh = 0.055 + 0.06 * (1.0 - tri) * (0.6 + 0.4 * step(0.5, fract(a * 0.3 / 0.07)));
		float hr = inside(rp.y - rayh) * inside(tri - 0.85 + (rp.y - 0.055) * 4.0) * (1.0 - hb);
		c = mix(c, g, max(hb, hr * 0.85));
		c = mix(c, gold_hi_col, band(rp.y - 0.055, 0.0015) * 0.6);
		is_gold = panel > 0.5 || hb > 0.5;
		// a tiny glint of sunlight here and there in the satin, each on its own clock
		vec2 ep = vec2(a * 0.45 / 0.03, rp.y / 0.04);
		vec2 ec = floor(ep);
		float eh = h3(vec3(ec, 11.0));
		vec2 eo = vec2(h3(vec3(ec, 12.0)), h3(vec3(ec, 13.0))) * 0.6 + 0.2;
		float tw = pow(0.5 + 0.5 * sin(TIME * (0.7 + eh) + eh * 40.0), 12.0);
		float glint = (1.0 - smoothstep(0.03, 0.09, length(fract(ep) - eo))) * step(0.9, eh) * tw * (1.0 - panel);
		emit += glow_hot_col * glint * 0.7;
		rough = mix(0.42, 0.32, panel);
		spec = mix(0.45, 0.6, panel);
		back = c * 0.3;
		if (!FRONT_FACING) { c *= 0.62; emit *= 0.3; }
	} else if (part < 4.5) {
		// a sun-stone: warm amber fire, lit from within, its surface flashing as she turns
		float f = pow(ndv, 4.0);
		float beat = 0.5 + 0.5 * sin(TIME * 1.8);
		c = mix(gem_col * 0.8, glow_hot_col, f * 0.45);
		emit = gem_col * (0.35 + 0.2 * beat) + glow_col * f * 0.3;
		rough = 0.06;
		spec = 0.9;
	} else if (part < 5.5) {
		// white stockings, a soft sheen
		c = stockings_col * (0.96 + 0.04 * n3(rp * 200.0));
		rough = 0.45;
		spec = 0.4;
		c = mix(c, vec3(1.0), fres * 0.2);
	} else {
		// sheer white sleeves: her arm's warmth showing faintly through, more opaque toward the edges (seen through more
		// cloth there), soft folds along the arm, a silvery sheen
		float ang = atan(rp.z, rp.y - 1.82);
		float ax = abs(rp.x);
		float folds = 0.5 + 0.5 * sin(ang * 7.0 + ax * 22.0 + 0.6 * sin(ax * 40.0));
		vec3 sk = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		float cover = mix(0.62, 0.95, fres) + 0.1 * folds;
		c = mix(sk, sleeve_col, clamp(cover, 0.0, 1.0));
		c *= 0.93 + 0.07 * folds;
		c += silver_col * pow(clamp(1.0 - ndv, 0.0, 1.0), 3.0) * 0.12;
		back = mix(skin_col, sleeve_col, 0.5) * 0.35;
		rough = 0.55;
		spec = 0.35;
	}
	if (is_gold) {
		c *= 1.1;
		metal = 0.55 * (1.0 - 0.6 * smoothstep(0.3, 0.7, max(max(emit.r, emit.g), emit.b)));
		emit += gold_hi_col * env * 0.05;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = is_gold ? 0.12 : 0.2;
	RIM_TINT = 0.5;
}
"""
