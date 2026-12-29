# The Sun Priestess angel (Ted, Dec 9: "Sun Priestess S25 with H34"; Dec 10, T27: "I was hoping for a bit more of a sexy
# angel": her outfit redone as a glamorous priestess of the sun, still an angel, still elegant). sun_priestess_head.gd
# is her face and hair (fair skin, long wavy golden-blonde hair, a slim gold circlet with a little rayed sun); this is
# everything else:
#   - a gold bodice with a sweetheart top (the figure's D cup, a little cleavage above the sweetheart's point), a sun
#     rising at its pointed lower edge with its rays fanning up over both cups, gold piping along its edges, a sun-stone
#     at the sweetheart's point; a halter strap from each cup up over her shoulders, joined behind her neck (Dec 17:
#     _halter); a bare midriff;
#   - bare shoulders, arms and back; gold armlets on the upper arms (two rolled bands, a little sun on the outside) and
#     long gold cuffs engraved with rays at the wrists; a slim gold collar with a tiny sun at the base of her neck;
#   - a jewelled gold belt with sun discs, festoons of fine gold chain over the skirt and sun-disc pendants hanging;
#   - a flowing skirt of white silk deepening to saffron toward a gold hem of rays, saffron-lined, in two wrap halves
#     (her left over her right at her front), each riding its own thigh below the hips, so it follows her legs; high
#     slits (gold-edged) show her legs; a saffron silk under-slip under it all;
#   - bare legs in gold sandals: soles, a T-strap and a toe strap, and gold straps laced criss-cross up each calf to a
#     band under the knee;
#   - glowing ribbons of light at her sides behind the slits, from under the belt to trails on the floor (RIBBON_SHADER);
#   - crown (crown()): her own "sun-star" halo, a radiant star standing upright behind her head;
#   - wings (wings()): great golden feather wings, spread wide (Arm, Forearm, Hand sections).
# Her figure is tall_figure.gd's (F): everything on the body is placed with F's surface helpers and skinned by F.rule;
# the skirt, the chains and the ribbons by _skirt_w (each half of the skirt its own thigh). Model space at rest
# (tall_kit.gd: KayKit units, +Z her front, +X her left, the T-pose). One shader paints the body from each vertex's rest
# position and part id (the bodice, skin, the under-slip and the midriff are all paint on the figure's torso).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const H = preload("res://scripts/tall/sun_priestess_head.gd")
const NAME := "SunPriestess"
const LABEL := "Sun Priestess"
const ROLE := "angel"
const CROWN := "sun_star_halo"
const CROWN_LABEL := "Sun-star halo"

# Her crouch (TallRig.crouch): a sinking curtsey: the thighs come forward only 22 degrees; the hips drop as far as the
# bent legs shorten, feet flat.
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
	"white": "#fbf8f1", "silk_shade": "#e6d8c6", "saffron": "#f5a93c", "saffron_deep": "#d8701e",
	"gem": "#ffa62a", "glow": "#ffc85a", "glow_hot": "#fff3c8",
}

# Her look (Dec 10: two were mocked up for Ted; this "halter" one was picked over a strapless top with a sheer saffron
# midriff, the belt at her waist, one slit and a broad sun collar): a halter top (gold straps from the cups up to her
# collar), a bare midriff, the belt slung low on her hips dipping in front, a high slit over the front of each thigh.
const BELT_F := 1.282     # the belt's middle at her front
const BELT_S := 1.318     # and at her sides and back
const SLIT_U := 0.62      # each slit's place in its half (radians round from her front)
const SLIT_TOP := 1.07
const OV := 0.32          # how far each half runs past her front middle
const BACK_Y := 1.6       # the bodice's top behind

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_GOLD := 1.0       # gold: COLOR.a says which (A_*); UV across / along it
const P_BODICE := 2.0     # the torso: the bodice, skin above it, her midriff, the under-slip below the belt
const P_GOWN := 3.0
const P_GEM := 4.0
const P_LEG := 5.0        # bare legs, the under-slip over the tops of the thighs
const P_FOOT := 6.0       # bare feet in sandals (sole, T-strap, toe strap painted)

const A_CUFF := 0.6
const A_BELT := 0.4
const A_CHAIN := 0.25     # fine chain and laced straps (UV.y along it, UV2.x its length)
const A_RIM := 0.1        # rims, settings, piping, discs and their rays

# The feather kinds (FEATHER_SHADER)
const FK_PRIMARY := 0.0
const FK_SECONDARY := 1.0
const FK_COVERT := 2.0
const FK_EDGE := 3.0

static var _cache := {}


# ================================================================ the pieces Characters asks for

# A D cup; the bodice's cloth (bridge 1) spans her bust and opens above the sweetheart's point to a soft cleavage line.
static func _figure() -> void:
	F.use_cup(F.CUP_D)
	F.use_open(NL_MID, 0.15, 1.0, _front_line, SPAN)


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
			# (the skin above her neckline: its own piece taking no shadows, as her head's neck does (Dec 10: without the
			# collar, a shadowless neck over a chest in its own shadow met in a line when the sun was behind her))
			K.put(sk, "Sun_Bare", _bare_mesh(), material(skin, false, true))
			K.put(sk, "Sun_Gold", _gold_mesh(), material(skin, false))
		"lower":
			K.put(sk, "Sun_Skirt", _skirt_mesh(), material(skin, true))
			K.put(sk, "Sun_Legs", _legs_mesh(), material(skin, false))
			K.put(sk, "Sun_Belt", _belt_mesh(), material(skin, false))
			var rib := K.put(sk, "Sun_Ribbons", _ribbon_mesh(), ribbon_material())
			rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var gown: SkeletonModifier3D = load("res://scripts/tall/gown_modifier.gd").new()
			gown.name = "Gown"
			# (the long skirt rides the thighs; the knees fold a little less, so a heel never kicks back through it)
			# (Dec 11: the thighs keep a little less of the run's swing, so the silk over them sways rather than kicks out)
			gown.keep = {"upperleg.l": 0.5, "upperleg.r": 0.5, "lowerleg.l": 0.4, "lowerleg.r": 0.4}
			sk.add_child(gown)   # (before the rig's crouch: it softens the animation's swing, not the crouch)


static func hull() -> PackedVector3Array:
	return H.hull()


# ================================================================ the bodice's lines

# The sweetheart: its point at her middle (NL_MID), round over each cup to NL_TOP, easing down under her arms; behind,
# straight across at BACK_Y. SHADER draws the same lines (_shader_consts).
const NL_MID := 1.668
const NL_TOP := 1.716
const SPAN := 0.03


static func _neck_line(x: float, z: float) -> float:
	var ax := absf(x)
	var front := smoothstep(-0.03, 0.05, z)
	var nf: float
	if ax < 0.085:
		var t := ax / 0.085
		nf = NL_MID + (NL_TOP - NL_MID) * sqrt(maxf(1.0 - (1.0 - t) * (1.0 - t), 0.0))
	else:
		nf = NL_TOP - 0.014 * smoothstep(0.085, 0.17, ax)
	return lerpf(BACK_Y, nf, front)


static func _front_line(ax: float) -> float:
	return _neck_line(ax, 0.1)


# The bodice's lower edge: a point at her middle (where its sun rises), level under the cups (low enough to hold them:
# the fitted cloth drapes off the bust to about 1.47), a little higher round her sides and back.
static func _bodice_lo(x: float, z: float) -> float:
	var ax := absf(x)
	var front := smoothstep(-0.03, 0.05, z)
	var lf := 1.452 + 0.02 * smoothstep(0.0, 0.05, ax) + 0.012 * smoothstep(0.12, 0.2, ax)
	return lerpf(1.49, lf, front)


# The belt's middle at th (round from her front toward her left): slung on her hips and dipping in front.
static func _belt_y(th: float) -> float:
	var f := pow(maxf(cos(th), 0.0), 1.5)
	return lerpf(BELT_S, BELT_F, f)


# A loop round her torso along a line (y_of(x, z)), `d` out from the fitted cloth (from her left, round by the front).
static func _line_loop(y_of: Callable, y_guess: float, d: float, n := 128) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		var p0 := F.torso_point(y_guess, a, 1.0)
		var y: float = y_of.call(p0.x, p0.z)
		var p1 := F.torso_point(y, a, 1.0)
		y = y_of.call(p1.x, p1.z)
		out.append(F.torso_out(y, a, d, 1.0))
	return out


# ================================================================ the body: torso, bare arms, hands

static func _body_mesh() -> ArrayMesh:
	if _cache.has("body"):
		return _cache["body"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the torso, one piece: the shader paints the bodice, the skin above it, her midriff and the under-slip
	b.paint(Color(PALETTE["gold"]), P_BODICE)
	F.torso(b, 40, 1.0)
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(PALETTE["skin"]), P_SKIN)
		F.arm(b, side, P_BODICE, 18)    # (its root is the torso's: the bodice's side under the arm, skin over the shoulder)
		b.group()
		F.hand(b, side)
	var both := _split_bare(F.true_normals(b, b.commit(), true))
	_cache["body"] = both[0]
	_cache["bare"] = both[1]
	return _cache["body"]


static func _bare_mesh() -> ArrayMesh:
	if not _cache.has("bare"):
		_body_mesh()
	return _cache["bare"]


# F.split_bare for her own sweetheart line (_neck_line): the torso's skin above 1.897 all round, or on her front above
# the sweetheart less 5 mm (so the two meshes part under the line the shader paints). Returns [the rest, the bare skin].
static func _split_bare(m: ArrayMesh) -> Array:
	var arr := m.surface_get_arrays(0)
	var custom: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var bare := PackedByteArray()
	bare.resize(custom.size() / 4)
	for i in bare.size():
		var p := Vector3(custom[i * 4], custom[i * 4 + 1], custom[i * 4 + 2])
		var front := p.z > 0.04 and _neck_line(p.x, p.z) - p.y < 0.005
		bare[i] = 1 if absf(custom[i * 4 + 3] - P_BODICE) < 0.5 and (p.y > 1.897 or front) else 0
	var keep := PackedInt32Array()
	var skin := PackedInt32Array()
	for t in idx.size() / 3:
		var tri := PackedInt32Array([idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]])
		if bare[tri[0]] + bare[tri[1]] + bare[tri[2]] > 0:
			skin.append_array(tri)
		else:
			keep.append_array(tri)
	var out := []
	for list: PackedInt32Array in [keep, skin]:
		arr[Mesh.ARRAY_INDEX] = list
		var mm := ArrayMesh.new()
		mm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.append(mm)
	return out


# ================================================================ gold on the body

# A cuff's profile along the forearm: [x, off the arm]: a rolled lip at its top, slim and swelling to a flared rim over
# the wrist, rolled back in at its end.
const CUFF := [[0.8, 0.002], [0.803, 0.009], [0.809, 0.012], [0.816, 0.011], [0.87, 0.0095], [0.92, 0.0105],
		[0.945, 0.0155], [0.958, 0.021], [0.966, 0.022], [0.971, 0.016], [0.972, 0.006]]
# An armlet round the upper arm: two rolled bands with a flat band between.
const ARMLET := [[0.383, 0.0012], [0.385, 0.0052], [0.39, 0.0068], [0.395, 0.0052], [0.398, 0.0042], [0.42, 0.0042],
		[0.423, 0.0052], [0.428, 0.0068], [0.433, 0.0052], [0.435, 0.0012]]


static func _arm_ring(b, side: float, prof: Array, kind: float, n := 20) -> void:
	b.group()
	b.paint(Color(1, 1, 1, kind), P_GOLD)
	var rings := []
	for e: Array in prof:
		var ring := []
		for j in n:
			ring.append(F.arm_point(side, float(e[0]), TAU * j / n, float(e[1])))
		rings.append(ring)
	b.tube(rings, false)


# A little sun: a domed gold disc of radius r at c facing n (ay its up), `nr` rays round it (long and short by turns)
# lying just behind its rim, a round cabochon in its middle when `gem`.
static func _sun(b, c: Vector3, n: Vector3, ay: Vector3, r: float, nr: int, gem: bool, ray_k := 1.0, segs := 20) -> void:
	n = n.normalized()
	var ax := ay.cross(n).normalized()
	ay = n.cross(ax).normalized()
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	var disc := []
	var prof := [[0.0, -0.18], [1.08, -0.08], [0.98, 0.2], [0.72, 0.3]]
	if not gem:
		prof += [[0.4, 0.36], [0.0, 0.38]]
	for e in prof:
		var ring := []
		for j in segs:
			var a := TAU * j / segs
			ring.append(c + (ax * cos(a) + ay * sin(a)) * r * float(e[0]) + n * float(e[1]) * r)
		disc.append(ring)
	b.tube(disc, false)
	for i in nr:
		var a := TAU * i / nr + PI * 0.5
		var dv := ax * cos(a) + ay * sin(a)
		var long := i % 2 == 0
		var r1 := r * (2.0 if long else 1.6) * ray_k
		var hw := r * (0.24 if long else 0.18)
		var sd := dv.cross(n).normalized()
		var root := c + dv * r * 0.85 - n * 0.05 * r
		var tip := c + dv * r1 - n * 0.12 * r
		var mid := c + dv * r * 1.2 + n * 0.08 * r
		b.group()
		var iv := [b.add(root + sd * hw), b.add(root + n * 0.14 * r), b.add(root - sd * hw), b.add(tip), b.add(mid),
				b.add(root - n * 0.16 * r)]
		b.tri(iv[0], iv[1], iv[4], n + sd)
		b.tri(iv[0], iv[4], iv[3], n + sd)
		b.tri(iv[1], iv[2], iv[4], n - sd)
		b.tri(iv[2], iv[3], iv[4], n - sd)
		b.tri(iv[0], iv[3], iv[5], sd - n)
		b.tri(iv[2], iv[5], iv[3], -sd - n)
	if gem:
		b.group()
		b.paint(Color(PALETTE["gem"]), P_GEM)
		var st := []
		for e in [[0.6, 0.29], [0.36, 0.47], [0.0, 0.53]]:
			var ring := []
			for j in segs:
				var a := TAU * j / segs
				ring.append(c + (ax * cos(a) + ay * sin(a)) * r * float(e[0]) + n * float(e[1]) * r)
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
	var nf := _neck_at(COLLAR_Y)
	_sun(b, Vector3(0.0, COLLAR_Y - 0.001, nf.y + nf.z + 0.0034), Vector3(0, 0, 1), Vector3.UP, 0.0068, 0, true, 1.0, 14)


# Her halter (Dec 17, Ted: the painted straps looked like "two rectangles pieced together in front", and they were
# not joined behind: her own head's neck painted their back half, so with any other head they just ended): one gold
# strap, a real band lying on her, from the top of her left cup up and out a little toward her shoulder, over the
# top of the shoulder beside her neck, down round behind to the middle of her back under her neck, and on the same
# way round to her right cup. HALTER_PATH: [th (round from her front toward her side), y] along one side, front to
# back; each end tucks under the sweetheart's piping.
const HALTER_PATH := [[0.351, 1.709], [0.4, 1.745], [0.47, 1.78], [0.56, 1.812], [0.68, 1.842], [0.86, 1.868],
		[1.1, 1.888], [1.38, 1.898], [1.66, 1.9], [1.95, 1.896], [2.25, 1.889], [2.55, 1.881], [2.85, 1.876], [PI, 1.874]]
const HALTER_W := 0.0058   # half its width
const HALTER_T := 0.0015   # its thickness


static func _halter(b) -> void:
	# the path: Catmull-Rom through HALTER_PATH (th, y), her left side front to back then her right back to front
	var ctl := []
	for e: Array in HALTER_PATH:
		ctl.append(Vector2(float(e[0]), float(e[1])))
	var one := []
	for i in ctl.size() - 1:
		var p0: Vector2 = ctl[maxi(i - 1, 0)]
		var p1: Vector2 = ctl[i]
		var p2: Vector2 = ctl[i + 1]
		var p3: Vector2 = ctl[mini(i + 2, ctl.size() - 1)]
		for k in 6:
			var t := k / 6.0
			one.append(0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t
					+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t))
	one.append(ctl[ctl.size() - 1])
	var tys := []
	for q: Vector2 in one:
		tys.append(q)
	for i in range(one.size() - 2, -1, -1):
		var q: Vector2 = one[i]
		tys.append(Vector2(TAU - q.x, q.y))    # (her right: round past her back)
	var pts := []
	var nrm := []
	for q: Vector2 in tys:
		var a := PI * 0.5 - q.x
		pts.append(F.torso_out(q.y, a, 0.0004, 1.0))
		nrm.append(F.torso_normal(q.y, a, 1.0))
	# its section: a flat band, edges rolled; UV.x across it (-1 .. 1: the laced strap's bright edges and stitching)
	var prof := [Vector2(-1.0, 0.45), Vector2(-0.82, 1.0), Vector2(-0.3, 1.08), Vector2(0.3, 1.08), Vector2(0.82, 1.0),
			Vector2(1.0, 0.45), Vector2(0.8, 0.0), Vector2(-0.8, 0.0)]
	var n := prof.size()
	b.group()
	b.paint(Color(1, 1, 1, A_CHAIN), P_GOLD)
	var base: int = b.v.size()
	var m := pts.size()
	var cen := []
	for i in m:
		var t: Vector3 = ((pts[mini(i + 1, m - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var nn: Vector3 = nrm[i]
		nn = (nn - t * nn.dot(t)).normalized()
		var w := t.cross(nn).normalized()
		# (narrowing a touch behind her neck)
		var hw := HALTER_W * lerpf(1.0, 0.86, smoothstep(1.2, 2.4, minf(tys[i].x, TAU - tys[i].x)))
		var p: Vector3 = pts[i]
		cen.append(p + nn * HALTER_T * 0.5)
		for pr: Vector2 in prof:
			b.add(p + w * pr.x * hw + nn * pr.y * HALTER_T, Vector2(pr.x, float(i) / (m - 1)), Vector2.ZERO)
	for i in m - 1:
		for j in n:
			var j2 := (j + 1) % n
			var a := base + i * n + j
			var bb := base + i * n + j2
			var c := base + (i + 1) * n + j2
			var d := base + (i + 1) * n + j
			var out: Vector3 = b.v[a] - (cen[i] as Vector3)
			b.tri(a, bb, c, out)
			b.tri(a, c, d, out)
	# (its ends: closed, tucked under the piping)
	for e: int in [0, m - 1]:
		var cc: int = b.add(cen[e], Vector2(0.0, float(e) / (m - 1)), Vector2.ZERO)
		var dirn: Vector3 = ((pts[e] as Vector3) - (pts[1 if e == 0 else m - 2] as Vector3)).normalized()
		for j in n:
			b.tri(cc, base + e * n + j, base + e * n + (j + 1) % n, dirn)


# Gold piping along a loop round her: a little round rope `r` thick.
static func _piping(b, loop: Array, r: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
	loop.append(loop[0])
	b.sweep(loop, Vector3.UP, 5, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / 5.0
		return Vector2(cos(a), sin(a)) * r, false)


static func _gold_mesh() -> ArrayMesh:
	if _cache.has("gold"):
		return _cache["gold"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		_arm_ring(b, side, CUFF, A_CUFF, 18)
		_arm_ring(b, side, ARMLET, A_BELT, 16)
		# (the armlet's little sun on the outside of her arm: the top of it at rest)
		var c := F.arm_point(side, 0.409, 0.0, 0.0072)
		var nn := (c - F.arm_center(side, 0.409)).normalized()
		_sun(b, c, nn, Vector3(side, 0, 0), 0.0085, 10, true, 1.0, 14)
	# (no collar: Ted, Dec 10, note 3: a band at the neck reads as a grey bar in the Wardrobe)
	_halter(b)
	_piping(b, _line_loop(_neck_line, 1.7, 0.0026, 72), 0.0028)
	_piping(b, _line_loop(_bodice_lo, 1.47, 0.0026, 56), 0.0028)
	# the sun-stone at the sweetheart's point; the sun rising at the bodice's lower point
	_sun(b, F.torso_front(NL_MID - 0.006, 0.0, 0.006, 1.0), Vector3(0, 0.15, 1), Vector3.UP, 0.0075, 0, true, 1.0, 16)
	_sun(b, F.torso_front(1.462, 0.0, 0.007, 1.0), Vector3(0, 0.05, 1), Vector3.UP, 0.0135, 14, true, 1.15, 20)
	var m := b.commit()
	_cache["gold"] = m
	return m


# ================================================================ the skirt: white silk to saffron, in two wrap halves

# The silk below the hips: [y, half width, half depth], falling softly, flaring a little to the floor. Above it the
# skirt is fitted: her own hips, eased out.
const BELL := [[0.0, 0.37, 0.34], [0.15, 0.35, 0.32], [0.4, 0.318, 0.288], [0.7, 0.3, 0.266], [0.95, 0.295, 0.256],
		[1.1, 0.284, 0.24], [1.2, 0.272, 0.222], [1.3, 0.262, 0.205]]
const EASE := [[1.12, 0.03], [1.25, 0.014], [1.35, 0.008], [1.42, 0.007]]
# the front's half depth by height (the bell's in front): close over her thighs, a soft flare only near the hem
const FRONT_D := [[0.0, 0.25], [0.15, 0.225], [0.4, 0.2], [0.7, 0.185], [0.95, 0.18], [1.1, 0.19], [1.2, 0.205],
		[1.3, 0.205]]
const FLUTES := 11.0
const TRAIN := 0.12


static func _flute(y: float, th: float) -> float:
	var k := smoothstep(1.15, 0.2, y)
	return 0.012 * k * (0.5 + 0.5 * cos(th * FLUTES + 0.6 * sin(th * 3.0)))


# The skirt's surface at height y, `th` round from her front toward her left: fitted to her hips, easing into the
# silk's fall below them, sweeping back a little along the floor behind. (_gown_pt: the wings and ribbons keep clear of it.)
static func _gown_pt(y: float, th: float, flutes := true) -> Vector3:
	var hw := K.curve(F._col(BELL, 1), y)
	var hd := K.curve(F._col(BELL, 2), y)
	# (Dec 11, Ted: the front "sticks out, firmly, like it's been starched": in front the silk hangs from her hips
	# nearly straight down over her thighs, easing out only toward the hem; the sides and back keep their fall)
	if cos(th) > 0.0:
		hd = lerpf(hd, K.curve(FRONT_D, y), pow(cos(th), 1.5))
	var bell := Vector3(sin(th) * hw, y, cos(th) * hd - 0.02 - 0.02 * pow(maxf(1.0 - y / 1.25, 0.0), 2.0))
	if cos(th) < 0.0:
		bell.z *= 1.0 + TRAIN * pow(smoothstep(0.6, 0.0, y), 1.4) * smoothstep(0.0, -0.85, cos(th))
	var k := smoothstep(1.2, 1.0, y)
	var p := bell
	if k < 1.0:
		var yf := maxf(y, F.HIP_Y)
		var fit := F.torso_th(yf, th, K.curve(EASE, yf), 1.0)
		fit.y = y
		p = fit.lerp(bell, k)
	if not flutes:
		return p
	var out := Vector3(p.x, 0.0, p.z).normalized()
	return p + out * _flute(y, th)


static func _skirt_top(th: float) -> float:
	return _belt_y(th) - 0.006


# The hem: at her ankles in front (her sandals show), to the floor behind.
static func _hem_y(th: float) -> float:
	return lerpf(0.03, 0.115, pow(maxf(cos(th), 0.0), 1.5))


# A slit's half opening (radians round her) at height y: closed at its top, opening toward the hem.
const SLIT_OPEN := 0.36
static func _gap(y: float) -> float:
	var top := SLIT_TOP
	return SLIT_OPEN * pow(clampf((top - y) / (top - 0.05), 0.0, 1.0), 0.42)


# The halves: each from OV past her front middle (u, her own way round) round her side to OVB past her back middle; her
# left half lies over her right where they overlap. Below the hips each rides its own thigh (_skirt_w).
const OVB := 0.2
const SLIT_Y := 1.25      # where the halves start to ride the thighs


# The skirt's weights by half (side +1 her left): the hips above SLIT_Y, below it nearly all its own thigh; the part of
# a half that runs over the other half's side follows that thigh halfway.
static func _skirt_w(p: Vector3, side: float) -> Dictionary:
	var ov := OV
	var t := 0.88 * smoothstep(SLIT_Y, SLIT_Y - 0.09, p.y)
	var out := {}
	var u := side * atan2(p.x, p.z)
	if u < -PI * 0.5:
		u += TAU
	var own := minf(lerpf(0.5, 1.0, smoothstep(-ov, ov * 0.6, u)), lerpf(0.5, 1.0, smoothstep(-OVB, OVB * 0.6, PI - u)))
	# (Dec 11: the front panel between the slits hangs: at her front middle it follows both thighs equally and her hips
	# for nearly half, so a stride doesn't swing it out like a board; toward each slit it follows its own thigh)
	# (only the strip between her thighs: over a thigh the silk must go where the knee goes, or the knee comes through)
	var front := 1.0 - smoothstep(0.04, 0.26, absf(atan2(p.x, p.z)))
	own = lerpf(own, 0.5, front)
	t *= lerpf(1.0, 0.7, front)
	if t * own > 0.0005:
		out["upperleg.l" if side > 0.0 else "upperleg.r"] = t * own
	if t * (1.0 - own) > 0.0005:
		out["upperleg.r" if side > 0.0 else "upperleg.l"] = t * (1.0 - own)
	var hips := smoothstep(1.36, 1.24, p.y)
	var chest := smoothstep(1.5, 1.64, p.y)
	var spine := maxf(1.0 - hips - chest, 0.0)
	for k in [["hips", hips], ["spine", spine], ["chest", chest]]:
		if float(k[1]) * (1.0 - t) > 0.0005:
			out[k[0]] = float(k[1]) * (1.0 - t)
	return out



# Things over the skirt's middle (the chains): halfway between the halves at her middle, each half's own off it.
static func _deco_w(p: Vector3) -> Dictionary:
	var s := smoothstep(-0.04, 0.04, p.x)
	var a := _skirt_w(p, 1.0)
	var c := _skirt_w(p, -1.0)
	var out := {}
	for k in a:
		out[k] = out.get(k, 0.0) + a[k] * s
	for k in c:
		out[k] = out.get(k, 0.0) + c[k] * (1.0 - s)
	var all := []
	for k in out:
		all.append([k, out[k]])
	all.sort_custom(func(x, y): return x[1] > y[1])
	var top := {}
	for i in mini(4, all.size()):
		top[all[i][0]] = all[i][1]
	return top


const SK_ROWS := 30
const SK_COLS := 36


static func _skirt_mesh() -> ArrayMesh:
	if _cache.has("skirt"):
		return _cache["skirt"]
	var b := K.Bag.new()
	b.paint(Color(PALETTE["white"]), P_GOWN)
	var ov := OV
	# the right half first (it is under), then the left
	for side: float in [-1.0, 1.0]:
		b.use(_skirt_w.bind(side))
		# (two pieces: in front of the slit, and round her side to her back; one above the slit's top)
		var n1 := int(round(SK_COLS * (SLIT_U + ov) / (PI + OVB + ov)))
		_skirt_piece(b, side, -ov, SLIT_U, 0, 1, n1, ov)
		_skirt_piece(b, side, SLIT_U, PI + OVB, -1, 0, SK_COLS - n1, ov)
	var m := b.commit()
	_cache["skirt"] = m
	return m


# One piece of a half: u from u0 to u1 (its own way round); a slit at its start (s0 -1) or end (s1 1) opens by _gap
# below the slit's top. COLOR.a how far out on a flute (the shader's light on them); UV.x how far (m) from an open edge
# (the slits, the wrap's edge), UV.y how far above the hem.
static func _skirt_piece(b, side: float, u0: float, u1: float, s0: int, s1: int, nc: int, ov: float) -> void:
	var grid := []
	var uvs := []
	var fl := []
	for i in SK_ROWS + 1:
		var v := pow(float(i) / SK_ROWS, 0.9)
		var row := []
		var urow := []
		var frow := []
		for j in nc + 1:
			var f := float(j) / nc
			var un := lerpf(u0, u1, f)
			var y := lerpf(_skirt_top(side * un), _hem_y(side * un), v)
			var g := _gap(y)
			var a := u0 + (g if s0 != 0 else 0.0)
			var e := u1 - (g if s1 != 0 else 0.0)
			var u := lerpf(a, e, f)
			var th := side * u
			y = lerpf(_skirt_top(th), _hem_y(th), v)
			var at := absf(wrapf(th, -PI, PI))
			var lay := maxf(1.0 - smoothstep(ov, ov + 0.35, at), smoothstep(PI - OVB - 0.3, PI - OVB, at))
			var p := _gown_pt(y, th)
			var out := Vector3(p.x, 0.0, p.z).normalized()
			p += out * side * 0.0035 * lay * smoothstep(0.0, 0.03, v)
			var r := Vector2(p.x, p.z).length()
			var d_edge := 10.0
			var open_top := SLIT_TOP - 0.01
			if s0 != 0 and y < open_top:
				d_edge = minf(d_edge, (u - a) * r)
			if s1 != 0 and y < open_top:
				d_edge = minf(d_edge, (e - u) * r)
			# (the wrap's edges: the left half's front edge lies on top, gold-edged; the right half's is under it)
			if s0 == 0:
				d_edge = minf(d_edge, (u - a) * r + (0.0 if side > 0.0 else 0.03))
			if s1 == 0:
				d_edge = minf(d_edge, (e - u) * r + (0.0 if side > 0.0 else 0.03))
			row.append(p)
			urow.append(Vector2(d_edge, y - _hem_y(th)))
			frow.append(_flute(maxf(y, 0.03), th) / 0.012)
		grid.append(row)
		uvs.append(urow)
		fl.append(frow)
	var base: int = b.v.size()
	b.grid(grid, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - 0.01), false, uvs)
	for i in SK_ROWS + 1:
		for j in nc + 1:
			b.col[base + i * (nc + 1) + j] = Color(1, 1, 1, fl[i][j])


# ================================================================ the belt, its chains and sun discs

static func _belt_pt(th: float, dy: float, d: float) -> Vector3:
	var y := _belt_y(th) + dy
	return F.torso_th(y, th, K.curve(EASE, maxf(y, F.HIP_Y)) + d, 1.0)


# The skirt's surface `d` out from it at (y, th).
static func _on_skirt(y: float, th: float, d: float) -> Vector3:
	var p := _gown_pt(y, th)
	return p + Vector3(p.x, 0.0, p.z).normalized() * d


# The discs on the belt: [th, radius]; a big one at her front.
const DISCS := [[0.0, 0.026], [0.55, 0.013], [-0.55, 0.013], [1.1, 0.012], [-1.1, 0.012]]


static func _belt_mesh() -> ArrayMesh:
	if _cache.has("belt"):
		return _cache["belt"]
	var b := K.Bag.new()
	b.use(F.rule())
	# the band: a slim gold belt, rolled edges
	b.group()
	b.paint(Color(1, 1, 1, A_BELT), P_GOLD)
	var rings := []
	for e in [[-0.016, 0.003], [-0.0135, 0.0075], [0.0135, 0.0075], [0.016, 0.003]]:
		var ring := []
		for j in 56:
			ring.append(_belt_pt(TAU * j / 56.0, float(e[0]), float(e[1])))
		rings.append(ring)
	b.tube(rings, false)
	# its sun discs
	for dsc: Array in DISCS:
		var th: float = dsc[0]
		var r: float = dsc[1]
		var c := _belt_pt(th, 0.0, 0.0105)
		var nn := Vector3(sin(th), 0.0, cos(th))
		_sun(b, c, nn, Vector3.UP, r, 16 if r > 0.02 else 10, true, 1.0 if r > 0.02 else 0.85, 18 if r > 0.02 else 12)
	# festoons of fine chain between the discs, over the skirt, and a pendant from each
	b.use(_deco_w)
	var ths := [0.0, 0.55, 1.1]
	for row in [[0.06, 0.0065]]:
		var sag: float = row[0]
		for k in 2:
			for s: float in [-1.0, 1.0]:
				var t0: float = ths[k] * s
				var t1: float = ths[k + 1] * s
				var pts := []
				for i in 9:
					var f := float(i) / 8.0
					var th := lerpf(t0, t1, f)
					var y := lerpf(_belt_y(t0), _belt_y(t1), f) - 0.012 - sag * sin(f * PI) * (1.0 - 0.2 * k)
					pts.append(_on_skirt(y, th, float(row[1]) + 0.004))
				_chain(b, pts, 0.0021)
	# pendants: a chain straight down from each disc to a little sun; a long one at her front
	for dsc: Array in DISCS:
		var th: float = dsc[0]
		var long := absf(th) < 0.01
		var drop := 0.15 if long else (0.07 if absf(th) < 0.6 else 0.05)
		var y0 := _belt_y(th) - (0.03 if long else 0.014)
		var y1 := y0 - drop
		var pts := []
		for i in 6:
			pts.append(_on_skirt(lerpf(y0, y1, float(i) / 5.0), th, 0.008))
		_chain(b, pts, 0.0021)
		var pr := 0.017 if long else 0.008
		var c := _on_skirt(y1 - pr * 1.1, th, 0.009)
		_sun(b, c, Vector3(sin(th), 0.0, cos(th)), Vector3.UP, pr, 12 if long else 8, true, 0.9, 14 if long else 10)
	var m := b.commit()
	_cache["belt"] = m
	return m


# A fine chain along a path (a thin round strand; the shader draws its links).
static func _chain(b, pts: Array, r: float) -> void:
	b.group()
	b.paint(Color(1, 1, 1, A_CHAIN), P_GOLD)
	var path := K.spline(pts, maxi(pts.size() * 2, 8))
	var total := 0.0
	for i in range(1, path.size()):
		total += (path[i] as Vector3).distance_to(path[i - 1])
	var base: int = b.v.size()
	b.round_tube(path, Vector3.FORWARD, 3, func(_t: float) -> float: return r, false)
	for i in range(base, b.v.size()):
		b.uv2[i] = Vector2(total, 0.0)


# ================================================================ legs and sandals

# Laced straps: two gold straps wound criss-cross up each calf from the ankle band to a band under her knee.
const LACE_Y := [0.158, 0.5]
const LACE_TURNS := 2.0


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	b.use(F.rule())
	for side: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(PALETTE["skin"]), P_LEG)
		F.leg_tube(b, side, F.LEG_TOP, F.LEG_BOT, 0.0, 16, true)
		b.group()
		b.paint(Color(PALETTE["skin"]), P_FOOT)
		F.foot(b, side, 0.0)
		# the ankle band and the band under her knee
		for yb: float in LACE_Y:
			b.group()
			b.paint(Color(1, 1, 1, A_RIM), P_GOLD)
			var rings := []
			for e in [[-0.007, 0.0012], [-0.005, 0.0042], [0.005, 0.0042], [0.007, 0.0012]]:
				var ring := []
				for j in 14:
					ring.append(F.leg_point(side, yb + float(e[0]), TAU * j / 14.0, float(e[1])))
				rings.append(ring)
			b.tube(rings, false)
		# the laces: flat straps lying on the leg
		for dir: float in [-1.0, 1.0]:
			b.group()
			b.paint(Color(1, 1, 1, A_CHAIN), P_GOLD)
			var n := 28
			var ids := []
			for i in n + 1:
				var t := float(i) / n
				var y := lerpf(LACE_Y[0] + 0.004, LACE_Y[1] - 0.004, t)
				var a := dir * LACE_TURNS * TAU * t
				var hw := 0.0042
				var row := [b.add(F.leg_point(side, y - hw, a, 0.0022), Vector2(-1, t), Vector2(-1.0, 0.0)),
						b.add(F.leg_point(side, y, a, 0.0034), Vector2(0, t), Vector2(-1.0, 0.0)),
						b.add(F.leg_point(side, y + hw, a, 0.0022), Vector2(1, t), Vector2(-1.0, 0.0))]
				ids.append(row)
			for i in n:
				for j in 2:
					var o: Vector3 = b.v[ids[i][1]] - F.leg_center(side, b.v[ids[i][1]].y)
					b.tri(ids[i][j], ids[i][j + 1], ids[i + 1][j + 1], o)
					b.tri(ids[i][j], ids[i + 1][j + 1], ids[i + 1][j], o)
		# a little sun on the outside of the band under her knee, where the laces tie
		var kc := F.leg_point(side, LACE_Y[1], PI * 0.5, 0.006)
		_sun(b, kc, kc - F.leg_center(side, LACE_Y[1]), Vector3.UP, 0.0075, 8, true, 0.9, 12)
	var m := b.commit()
	_cache["legs"] = m
	return m


# ================================================================ ribbons of light at her sides

# Glowing ribbons from under the belt behind her hips, falling down the skirt a little off it (behind the slits) and
# out across the floor behind her: [th at the top, how far round they drift toward her back by the hem, width, how far
# they trail on the floor, which way the trail curls, how long (1 to the floor)]. They ride the skirt's halves.
const RIBBONS := [
	[2.15, 0.3, 0.095, 0.32, 1.0, 1.0], [2.6, 0.2, 0.06, 0.0, 1.0, 0.62],
	[-2.15, -0.3, 0.095, 0.32, -1.0, 1.0], [-2.6, -0.2, 0.06, 0.0, -1.0, 0.62],
]
const RIB_N := 38


static func _ribbon_path(r: Array) -> Array:
	var th0: float = r[0]
	var wind: float = r[1]
	var trail: float = r[3]
	var curl: float = r[4]
	var reach: float = r[5]
	var pts := []
	var nrm := []
	var top := _belt_y(th0) - 0.022
	var y_end := lerpf(top, 0.035, reach)
	var nd := 29 if trail > 0.0 else RIB_N - 1
	for i in nd + 1:
		var t := float(i) / nd
		var y := lerpf(top, y_end, t)
		var th := th0 + wind * smoothstep(0.0, 1.0, t)
		var p := _gown_pt(y, th)
		var out := Vector3(p.x, 0.0, p.z).normalized()
		var off := 0.022 + 0.034 * smoothstep(1.2, 0.5, y)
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
	for ri in RIBBONS.size():
		var r: Array = RIBBONS[ri]
		b.use(_skirt_w.bind(signf(float(r[0]))))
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
			var w: float = float(r[2]) * (0.45 + 0.55 * smoothstep(0.0, 0.25, t)) * (1.0 - 0.9 * pow(smoothstep(0.7, 1.0, t), 1.2))
			var row := []
			for j in 5:
				var v := float(j - 2) / 2.0
				var p: Vector3 = (pts[i] as Vector3) + ac * w * 0.5 * v + nn * 0.004 * (1.0 - v * v)
				row.append(b.add(p, Vector2(v, t), Vector2(seed, total)))
			idx.append(row)
		for i in n - 1:
			for j in 4:
				var o: Vector3 = nrm[i]
				b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], o)
				b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], o)
	var m := b.commit()
	_cache["ribbons"] = m
	return m


static func ribbon_material() -> ShaderMaterial:
	return K.material("sun_priestess_ribbon", RIBBON_SHADER, {"light_col": Color("#ffd27a"), "core_col": Color("#fffaf0"),
			"deep_col": Color("#f0902a")})


# Light, not cloth: drawn unshaded and premultiplied (it glows over whatever is behind it and covers a little), no fog,
# no shadows. Each ribbon sways on its own clock, most toward its end; a bright core runs down its middle, its edges
# soft; pulses of light stream down it.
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
	float body = 1.0 - smoothstep(0.55, 1.0, v);
	float core = exp(-pow(v / 0.22, 2.0));
	float flow = 0.5 + 0.5 * sin((t * len * 9.0 - TIME * (1.4 + 0.3 * sl.x)) * 6.2832 * 0.5 + s);
	float fine = 0.5 + 0.5 * sin(t * len * 70.0 - TIME * 3.0 + v * 2.0 + s);
	float shimmer = 0.85 + 0.15 * fine;
	float ends = smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.82, 1.0, t) * 0.7);
	vec3 col = mix(deep_col, light_col, body);
	col = mix(col, core_col, core * (0.65 + 0.35 * flow));
	float a = body * ends * (0.55 + 0.3 * core + 0.15 * flow) * shimmer;
	float glow = 1.25 + 0.6 * core * flow;
	vec3 c = pow(max(col, vec3(0.0)), vec3(2.2)) * glow;
	ALBEDO = c * a;
	ALPHA = a * 0.8;
}
"""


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
		float pulse = exp(-pow(abs((t - run * 1.4 + 0.2) * 7.0), 2.0));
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
	EMISSION = pow(max(col, vec3(0.0)), vec3(2.2)) * 0.07 + pow(hot_col, vec3(2.2)) * glow * 0.18 * sun;
	BACKLIGHT = pow(clamp(col, 0.0, 1.0), vec3(2.2)) * 0.35;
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
	return K.material("sun_priestess" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + _shader_consts() + F.neckline_code() + SHADER.replace("$HALTER", H.HALTER_GLSL),
			params)


# The lines the shader paints by (the same as the geometry's: _neck_line, _bodice_lo, _belt_y).
static func _shader_consts() -> String:
	return "const float NL_MID = %.4f;\nconst float NL_TOP = %.4f;\nconst float NL_BACK = %.4f;\nconst float BELT_F = %.4f;\nconst float BELT_S = %.4f;\n" % [
			NL_MID, NL_TOP, BACK_Y, BELT_F, BELT_S]


const SHADER := """
uniform vec3 skin_col; uniform vec3 gilt_col;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col;
uniform vec3 white_col; uniform vec3 silk_shade_col; uniform vec3 saffron_col; uniform vec3 saffron_deep_col;
uniform vec3 gem_col; uniform vec3 glow_col; uniform vec3 glow_hot_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	// the silk sways a little: slow swells running round it, strongest low down and on the flutes
	if (part > 2.5 && part < 3.5) {
		float k = smoothstep(1.1, 0.15, rp.y);
		float a = atan(rp.x, rp.z);
		float w = 0.6 * sin(TIME * 0.8 + rp.y * 8.0 + a * 2.0) + 0.4 * sin(TIME * 1.23 - rp.y * 11.0 + a * 3.0 + 1.3);
		VERTEX += NORMAL * w * 0.004 * k * (0.4 + 0.6 * COLOR.a);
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
$HALTER
float ridge(float d, float w) { return exp(-pow(abs(d / w), 2.0)); }

// Relief from a height field h (model units) on the surface: the normal tipped by h's slope across the screen.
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

// the bodice's lines (as _neck_line, _bodice_lo, _belt_y)
float sp_neck(vec3 p) {
	float ax = abs(p.x);
	float front = smoothstep(-0.03, 0.05, p.z);
	float nf;
	if (ax < 0.085) {
		float t = ax / 0.085;
		nf = NL_MID + (NL_TOP - NL_MID) * sqrt(max(1.0 - (1.0 - t) * (1.0 - t), 0.0));
	} else {
		nf = NL_TOP - 0.014 * smoothstep(0.085, 0.17, ax);
	}
	return mix(NL_BACK, nf, front);
}
float sp_lo(vec3 p) {
	float ax = abs(p.x);
	float front = smoothstep(-0.03, 0.05, p.z);
	float lf = 1.452 + 0.02 * smoothstep(0.0, 0.05, ax) + 0.012 * smoothstep(0.12, 0.2, ax);
	return mix(1.49, lf, front);
}
float sp_belt(vec3 p) {
	float th = atan(p.x, p.z);
	return mix(BELT_S, BELT_F, pow(max(cos(th), 0.0), 1.5));
}

// The bodice's relief at (ax, y) on her front (fr 1) or back: returns (height, groove). A sun rising at its lower
// point: its rays fanning up over both cups (long and short by turns, tapering), a sculpted seam round each cup.
vec2 bodice_relief(float ax, float y, float fr) {
	float h = 0.0;
	float groove = 0.0;
	vec2 q = vec2(ax, y - 1.462);
	float d = length(q);
	float ang = atan(q.x, q.y);                 // 0 straight up, PI/2 across
	float k = ang / 1.5708 * 8.0;               // eight rays a side up to level
	float ri = floor(k + 0.5);
	float off = (k - ri) * 1.5708 / 8.0 * d;    // across the ray (model units)
	float longr = mod(ri, 2.0) < 0.5 ? 1.0 : 0.0;
	float reach = mix(0.15, 0.24, longr);
	float t = clamp(d / reach, 0.0, 1.0);
	float w = mix(0.0075, 0.0012, t);
	float on = smoothstep(0.022, 0.03, d) * (1.0 - smoothstep(0.85, 1.0, t)) * fr;
	h += 0.0013 * ridge(off, w) * on;
	groove += (ridge(abs(off) - w * 1.1, 0.0011)) * on;
	// the seam round each cup, under it and up its outer side
	vec2 bq = vec2(ax - 0.087, (y - 1.634) * 1.1);
	float bd = length(bq);
	float arc = smoothstep(0.03, -0.04, bq.y + 0.4 * bq.x) * smoothstep(0.004, 0.02, ax);
	h += 0.0012 * ridge(bd - 0.1, 0.004) * arc * fr;
	groove += ridge(bd - 0.108, 0.0015) * arc * fr;
	// behind: ribs across her back
	float back = 1.0 - fr;
	float rib = fract((y - 1.49) / 0.028);
	h += 0.0008 * ridge(rib - 0.5, 0.12) * back;
	return vec2(h, clamp(groove, 0.0, 1.0));
}

vec3 skin_shade(vec3 p) {
	return mix(skin_col * vec3(0.55, 0.3, 0.18) * 0.4, vec3(0.63, 0.55, 0.5), smoothstep(1.7, 1.9, p.y) * (1.0 - smoothstep(0.14, 0.22, abs(p.x))));
}

// Her brief's silk (Dec 11): the skirt's white, soft folds, a faint woven ray pattern in saffron, deepening to saffron
// (`dawn` 0..1) toward its edges as the skirt does toward its hem.
vec3 brief_silk(float a, float y, float dawn) {
	float f = 0.5 + 0.5 * sin(a * 12.0 + 2.5 * sin(y * 11.0));
	vec3 c = mix(silk_shade_col, white_col, 0.72 + 0.28 * f);
	float ray = band(fract(a * 3.8 + y * 9.0) - 0.5, 0.06) * band(fract(a * 3.8 - y * 9.0) - 0.5, 0.18);
	c = mix(c, saffron_col, 0.16 * ray);
	return mix(c, mix(saffron_col, saffron_deep_col, 0.35), dawn * 0.8);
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
	float env = smoothstep(-0.45, 0.75, reflect(-wv, wn).y);
	vec3 gold = mix(gold_col, gold_hi_col, 0.3 * env) * (0.84 + 0.22 * env) * (0.97 + 0.05 * n3(rp * vec3(40.0, 700.0, 40.0)));
	float relief_k = 1.0 - smoothstep(0.002, 0.006, length(fwidth(rp)));
	vec3 sk = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
	bool is_gold = false;
	if (part < 0.5) {
		// skin (arms, hands; her head draws its own the same), a faint sunlit warmth at its edges
		c = mix(sk, gilt_col, fres * 0.1);
		back = skin_shade(rp);
		rough = 0.5;
		spec = 0.4;
	} else if (part < 1.5) {
		is_gold = true;
		c = gold;
		float kind = vcol.a;
		if (kind > 0.5) {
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
			// the belt and the armlets: a fine engraved line along the middle, small chevrons round it, bright edges
			float mid = band(UV.y - 0.5, 0.03);
			float ch = band(abs(fract(UV.x * 90.0) - 0.5) - abs(UV.y - 0.5) * 1.2, 0.05) * (1.0 - smoothstep(0.2, 0.45, abs(UV.y - 0.5)));
			ch *= 1.0 - smoothstep(0.3, 0.8, fwidth(UV.x * 90.0));
			c = mix(c, gold_dark_col, mid * 0.4 + ch * 0.3);
			c = mix(c, gold_hi_col, smoothstep(0.35, 0.5, abs(UV.y - 0.5)) * 0.3);
		} else if (kind > 0.15) {
			if (UV2.x > 0.0) {
				// fine chain: links catching the light by turns
				float l = UV.y * UV2.x / 0.0055;
				float lk = abs(fract(l) - 0.5) * 2.0;
				float fade = 1.0 - smoothstep(0.3, 0.8, fwidth(l));
				c = mix(c, mix(gold_dark_col, gold_hi_col, step(0.5, fract(l * 0.5))), (1.0 - lk) * 0.35 * fade);
				c *= mix(1.0, 0.75 + 0.35 * lk, fade);
			} else {
				// a laced strap: bright edges, a stitched line along it
				c = mix(c, gold_hi_col, smoothstep(0.6, 1.0, abs(UV.x)) * 0.3);
				c = mix(c, gold_dark_col, band(abs(UV.x) - 0.45, 0.06) * 0.35);
			}
		} else {
			// rims, settings, piping, discs and their rays: brighter, more polished
			c = mix(gold, gold_hi_col, 0.22);
			emit += gold_hi_col * 0.03;
		}
		rough = kind > 0.15 ? 0.28 : 0.22;
		spec = 0.6;
	} else if (part < 2.5) {
		// the torso: skin above the bodice, the gold bodice, her midriff (bare,
		// or the sheer saffron panel), the saffron under-slip below the belt
		float ax = abs(rp.x);
		float fr = smoothstep(-0.04, 0.04, rp.z);
		float nl = sp_neck(rp);
		float lo = sp_lo(rp);
		float bl = sp_belt(rp) - 0.012;
		// (her halter's strap is its own band now: _halter)
		if (rp.y > nl) {
			c = mix(sk, gilt_col, fres * 0.1);
			c *= cleave_ao(rp);
			back = skin_shade(rp);
			rough = 0.5;
			spec = 0.4;
		} else if (rp.y > lo) {
			is_gold = true;
			vec2 rel = bodice_relief(ax, rp.y, fr);
			float h = rel.x;
			NORMAL = bump(NORMAL, VERTEX, h, relief_k);
			vec3 wn2 = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
			float env2 = smoothstep(-0.45, 0.75, reflect(-wv, wn2).y);
			c = mix(gold_col, gold_hi_col, 0.3 * env2) * (0.84 + 0.22 * env2) * (0.97 + 0.05 * n3(rp * vec3(40.0, 700.0, 40.0)));
			c = mix(c, gold_dark_col, rel.y * 0.5);
			c = mix(c, gold_hi_col, smoothstep(0.0005, 0.0013, h) * 0.2);
			// (a soft shade just under the sweetheart's line over her cleavage, where the cloth spans it)
			c *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.006, nl - rp.y)) * exp(-pow(ax / 0.03, 2.0)) * fr;
			rough = 0.26;
			spec = 0.6;
		} else if (rp.y > bl) {
			// her midriff: bare skin, a soft navel
			vec2 nq = vec2(rp.x / 0.0055, (rp.y - 1.384) / 0.0085);
			float nav = exp(-dot(nq, nq)) * fr;
			NORMAL = bump(NORMAL, VERTEX, -0.0016 * nav, relief_k);
			c = mix(sk, gilt_col, fres * 0.1) * (1.0 - 0.22 * nav);
			back = skin_shade(rp);
			rough = 0.5;
			spec = 0.4;
		} else {
			// her brief (Dec 11, Ted: "they should at least match"): the skirt's own white silk, a faint woven ray of
			// saffron, deepening to saffron toward the gold-trimmed leg openings (on her legs, part 5); a gold edge under the belt
			float a = atan(rp.x, rp.z);
			c = brief_silk(a, rp.y, smoothstep(1.0, 0.955, rp.y));
			c = mix(c, gold, band(rp.y - bl, 0.004) * 0.6);
			c = mix(c, vec3(1.0), fres * 0.12);
			rough = 0.38;
			spec = 0.45;
			back = c * 0.3;
		}
	} else if (part < 3.5) {
		// the skirt: white silk, a little shade in its folds and light on their crowns, deepening to saffron toward a gold
		// hem of rays; gold-edged where it opens (the slits, the wrap's edge); lined in saffron; a soft sheen at grazing
		// angles, now and then a tiny glint of sunlight in the silk
		float fl = vcol.a;
		float a = atan(rp.x, rp.z);
		float hh = UV.y;
		vec3 base = mix(silk_shade_col, white_col, smoothstep(0.05, 0.8, fl) * 0.75 + 0.25);
		float dawn = smoothstep(0.62, 0.05, hh);
		base = mix(base, mix(saffron_col, saffron_deep_col, smoothstep(0.3, 0.0, hh) * 0.6), dawn * 0.88);
		c = base * (0.96 + 0.04 * n3(vec3(a * 30.0, rp.y * 3.0, 1.0)));
		c = mix(c, vec3(1.0), fres * 0.18 * (1.0 - dawn));
		float sheen = pow(clamp(1.0 - abs(dot(wn, wv)), 0.0, 1.0), 3.0);
		c += mix(white_col, saffron_col, dawn) * sheen * 0.12;
		vec3 g = mix(gold_col, gold_hi_col, 0.25 * env) * (0.86 + 0.22 * env);
		// the hem: a gold band, rays rising from it
		float hb = inside(hh - 0.03);
		float s = fract(a * 0.3 / 0.035);
		float tri = abs(s - 0.5) * 2.0;
		float rayh = 0.03 + 0.055 * (1.0 - tri) * (0.6 + 0.4 * step(0.5, fract(a * 0.3 / 0.07)));
		float hr = inside(hh - rayh) * inside(tri - 0.85 + (hh - 0.03) * 4.5) * (1.0 - hb);
		// the open edges: a slim gold band, a fine line inside it
		float trim = inside(UV.x - 0.009);
		float tline = band(UV.x - 0.0135, 0.0012);
		float gk = max(max(hb, hr * 0.85), trim);
		c = mix(c, g, gk);
		c = mix(c, gold_hi_col, band(hh - 0.03, 0.0015) * 0.6 + band(UV.x - 0.009, 0.001) * 0.5);
		c = mix(c, g, tline * 0.7);
		is_gold = hb > 0.5 || trim > 0.5;
		float ep_k = 1.0 - max(gk, dawn * 0.5);
		vec2 ep = vec2(a * 0.45 / 0.03, rp.y / 0.04);
		vec2 ec = floor(ep);
		float eh = h3(vec3(ec, 11.0));
		vec2 eo = vec2(h3(vec3(ec, 12.0)), h3(vec3(ec, 13.0))) * 0.6 + 0.2;
		float tw = pow(0.5 + 0.5 * sin(TIME * (0.7 + eh) + eh * 40.0), 12.0);
		float glint = (1.0 - smoothstep(0.03, 0.09, length(fract(ep) - eo))) * step(0.9, eh) * tw * ep_k;
		emit += glow_hot_col * glint * 0.6;
		rough = mix(0.4, 0.3, gk);
		spec = mix(0.45, 0.6, gk);
		back = c * 0.3;
		if (!FRONT_FACING) {
			// the saffron lining
			c = mix(mix(saffron_col, white_col, 0.4), c, gk) * 0.85;
			back = c * 0.45;
			emit *= 0.3;
			is_gold = false;
		}
	} else if (part < 4.5) {
		// a sun-stone: warm amber fire, lit from within, its surface flashing as she turns
		float f = pow(ndv, 4.0);
		float beat = 0.5 + 0.5 * sin(TIME * 1.8);
		c = mix(gem_col * 0.8, glow_hot_col, f * 0.45);
		emit = gem_col * (0.35 + 0.2 * beat) + glow_col * f * 0.3;
		rough = 0.06;
		spec = 0.9;
	} else if (part < 5.5) {
		// bare legs; the saffron under-slip over the tops of her thighs (higher on the outside)
		float ox = abs(rp.x);
		float line = 1.035 + 0.035 * smoothstep(0.13, 0.23, ox);
		c = mix(sk, gilt_col, fres * 0.1);
		back = skin_shade(rp);
		rough = 0.5;
		spec = 0.4;
		float slip = inside(line - rp.y);
		if (slip > 0.5) {
			// her brief's leg: white silk deepening to saffron toward its opening
			float d = rp.y - line;
			c = brief_silk(atan(rp.x, rp.z), rp.y, smoothstep(0.045, 0.004, d));
			c = mix(c, vec3(1.0), fres * 0.12);
			back = c * 0.3;
			rough = 0.38;
			spec = 0.45;
		}
		// the leg opening's trim: a polished gold band, a bright line along its top, a darker one under it
		float tb = inside(abs(rp.y - line - 0.0025) - 0.0035);
		NORMAL = bump(NORMAL, VERTEX, 0.0006 * tb, relief_k);
		c = mix(c, gold, tb);
		c = mix(c, gold_hi_col, band(rp.y - line - 0.0055, 0.0008) * 0.7);
		c = mix(c, gold_dark_col, band(rp.y - line + 0.001, 0.0008) * 0.5);
		if (tb > 0.5) {
			is_gold = true;
			rough = 0.28;
			spec = 0.6;
			back = vec3(0.0);
		}
	} else {
		// bare feet in gold sandals: the sole, a T-strap down the instep to a toe strap, a strap round the heel
		float lx = abs(rp.x) - 0.145303;
		float sole = inside(rp.y - 0.013);
		float tstrap = inside(abs(lx) - 0.0055) * step(-0.03, rp.z) * step(rp.z, 0.125) * step(0.03, rp.y);
		float toe = inside(abs(rp.z - 0.122) - 0.0065) * step(0.012, rp.y);
		float heel = inside(abs(rp.y - 0.04) - 0.005) * step(rp.z, -0.05);
		float gk = clamp(sole + tstrap + toe + heel, 0.0, 1.0);
		c = mix(mix(sk, gilt_col, fres * 0.1), gold, gk);
		back = skin_shade(rp) * (1.0 - gk);
		is_gold = gk > 0.5;
		rough = mix(0.5, 0.28, gk);
		spec = mix(0.4, 0.6, gk);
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
