# The tall men's shared head (round 4: the male figure's head module, for tall_figure_m.gd, MF): a friendly, heroic
# young man's face, ears and neck, and short hair. Built on tall_kit.gd like the women's heads (sara_head.gd,
# lightkeeper_head.gd), every piece skinned by a Bag; model space at rest, KayKit units, +Z his front, +X his left.
# The Knight uses it (knight.gd: under the helmet, and bare); any other tall man can, with his own palette and hair.
#
# The face (Ted's round-3 notes hold: "chins: soft U, never V"): a man's oval, a little longer than the women's and
# squarer below, the jaw tapering much less (a firm jaw with a real angle under each ear) to a broad chin, a soft U with
# a hint of a square at the front, never a point; a clear brow ridge over the eyes; a straight nose with a defined
# bridge and a rounded tip; cheekbones without the women's full apples, a soft hollow under them; a friendly closed
# smile, one corner a touch higher (a little cheek: whimsy). Painted per pixel by SHADER in rest space: eyes (sky blue by
# default), straight, thicker brows drawn as hairs, lips barely darker than the skin, a soft contour.
# The hair (hair styles, `style` below):
#   "crop"   short at the back and sides, fuller on top: a parting on his left, the top swept across to his right in
#            chunky locks and lifted into a quiff over his forehead (the KayKit Knight's look, bare-headed);
#   "none"   no hair mesh: the scalp painted as close-cropped hair (to wear under a helmet or hood).
#
#   add(sk, role, palette, style)  the head, ears, neck and hair on the skeleton (palette overrides PALETTE keys)
#   hull(style)                    head and hair points above y 1.97 in head-bone space (crowns, halos, horns fit to it)
#   HEAD_C, HEAD_R                 the head's centre and half sizes (helmets and hoods fit round _head_r / surface())
#   surface(dir)                   the skin's surface point the way `dir` points from HEAD_C (model space)
#   ANCHORS                        model-space rest points (ears, brow, crown, nape, chin)
#   material(two_sided, palette)   its shader (one for skin and hair)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")

const HEAD_C := Vector3(0.0, 2.093, 0.016)     # the head's centre
const HEAD_R := Vector3(0.119, 0.17, 0.153)    # its half sizes
const DC := HEAD_C
const DR := HEAD_R
const NECK := M.NECK                           # (the figure's: the torso's sheath is fitted round it)

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#efc4a0",
	"hair": "#ddbf86", "hair_dark": "#97703e", "hair_light": "#fbedcc",
	"eyes": "#5b9fd8", "eyes_ring": "#1f4f80",
	"brows": "#a8783a", "lashes": "#3a2716", "lids": "#c8957f",
	"lips": "#c47e70", "blush": "#e58f7c",
	"stubble": "#9c7a5c",
}

const P_SKIN := 0.0
const P_CAP := 1.0       # the hair's under-layer
const P_LOCK := 2.0      # the locks over it

# Where the face's features are (from HEAD_C): eyes, nose tip, the line between the lips, chin.
const EYE := Vector2(0.0435, 0.0075)
const EYE_W := 0.0235
const NOSE_Y := -0.035
const MOUTH_Y := -0.0675
const MOUTH_W := 0.0205
const SMILE := 0.0038
const SMIRK := 0.0012       # his left corner (+x) that much higher
const CHIN_Y := -0.121      # (Dec 7: the jaw's chin, _jaw_sdf: its front from -0.11 to the lower border at -0.14)
const CHIN_LO := -0.128
const CHIN_TIP := 0.75      # how much wider the chin's last few centimetres are filled out (see _head_r)
const CHIN_FILL := 0.13     # and the jaw up toward the ears (0.16 until round 4's slimmer lower face)
const EAR := Vector3(0.111, -0.02, -0.024)   # an ear's middle from HEAD_C (his left)
const PART_X := 0.036                         # his parting, on his left, from HEAD_C

# The hairline: its height (from HEAD_C) by the angle round the head (0 the front, PI the back): a young man's, high at
# the temples, squared off, a short sideburn in front of each ear, close round behind the ear, low and straight at the
# nape.
const HAIRLINE := [[0.0, 0.086], [0.4, 0.084], [0.72, 0.074], [0.95, 0.052], [1.15, 0.03], [1.3, 0.0], [1.4, -0.02],
		[1.48, -0.018], [1.6, 0.022], [1.85, 0.024], [2.1, -0.008], [2.45, -0.06], [2.8, -0.088], [3.1416, -0.094]]

# Model-space rest points.
const ANCHORS := {
	"ear_l": Vector3(0.119, 2.058, -0.01), "ear_r": Vector3(-0.119, 2.058, -0.01),
	"brow": Vector3(0.0, 2.13, 0.172), "chin": Vector3(0.0, 1.969, 0.158),
	"crown": Vector3(0.0, 2.29, 0.0), "nape": Vector3(0.0, 2.0, -0.075),
}

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, _role: String, palette := {}, style := "crop") -> void:
	var one := material(false, palette, style)
	K.put(sk, "MHead_Skin", _skin_mesh(), one)
	if style == "crop":
		K.put(sk, "MHead_Hair", _hair_mesh(), one)


static func hull(style := "crop") -> PackedVector3Array:
	var key := "hull_" + style
	if _cache.has(key):
		return _cache[key]
	_skin_mesh()
	var keys := ["skin_pts"]
	if style == "crop":
		_hair_mesh()
		keys.append("hair_pts")
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for k in keys:
		for p: Vector3 in (_cache[k] as PackedVector3Array):
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache[key] = out
	return out


# The skin's surface the way `dir` points from HEAD_C (model space).
static func surface(dir: Vector3) -> Vector3:
	return DC + _head_r(dir.normalized())


# ---------------- shapes ----------------

static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


# The line between the lips at x (from HEAD_C): curving up to the corners, his left a touch higher.
static func smile_y(x: float) -> float:
	var m := clampf(x / MOUTH_W, -1.3, 1.3)
	return MOUTH_Y + SMILE * m * m + SMIRK * maxf(m, 0.0) * m


# A closed surface round `c`: rows closest together through the face (chin to brow), columns closest at the front.
static func _shell(b, c: Vector3, lat: int, lon: int, surf: Callable, pts_key := "", front := 1.5) -> void:
	var rows := []
	var pts := PackedVector3Array()
	var dens := func(th: float) -> float: return 1.0 + 2.2 * smoothstep(0.2, 0.42, th) * smoothstep(2.1, 1.8, th)
	var cum := [0.0]
	var steps := 400
	for k in steps:
		cum.append(float(cum[k]) + float(dens.call(PI * (k + 0.5) / steps)))
	var total: float = cum[steps]
	var kk := 0
	for i in lat + 1:
		var want := total * i / lat
		while kk < steps - 1 and float(cum[kk + 1]) < want:
			kk += 1
		var th := PI * (kk + clampf((want - float(cum[kk])) / (float(cum[kk + 1]) - float(cum[kk])), 0.0, 1.0)) / steps
		var row := []
		for j in lon:
			var u := -1.0 + 2.0 * j / lon
			var ph := PI * signf(u) * pow(absf(u), front)
			var p: Vector3 = c + surf.call(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph)))
			row.append(p)
			pts.append(p)
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, true)
	if pts_key != "":
		_cache[pts_key] = pts


# ---------------- the jaw (Dec 7, note S6: "it looks like they are missing their lower jaw") ----------------
# The face above (_base_r) ran from the lower lip straight back into the neck: no chin to speak of, no jaw line. The lower
# jaw is now a solid of its own (_jaw_sdf: a man's mandible, squared) joined onto that face along each ray from HEAD_C
# with a soft max (_head_r), the face's lower part drawn in under it first so the jaw is what shapes it:
#   - in profile: the lower border runs from the chin back up to the angle under each ear at JAW_MP, the ramus rises
#     from the angle leaning back JAW_RT, so the gonial angle is 90 + JAW_MP + JAW_RT (116: strong, natural), rounded
#     a little (not a hard corner, not a lantern);
#   - from the front: a squared U, wide at the angles (JAW_W, about 0.85 of the cheekbones) to a broad chin;
#   - the chin: carried forward to POG (just behind the lower lip, as a man's), a flat-fronted, rounded-cornered block
#     (never a point); its underside a plane (the lower border's) meeting the neck in a clean shadow line.
# Measured off the side outline (lower border and the ramus's back edge, fitted): about 116.
const JAW_G := Vector2(-0.004, -0.094)      # the angle of the jaw (gonion) in profile: (z, y) from HEAD_C
const JAW_MP := 20.0                       # the lower border's slope down to the chin (degrees)
const JAW_RT := 6.0                        # the ramus's lean back from upright (degrees)
const JAW_W := 0.092                       # the jaw's half width at its angles
const POG := Vector2(0.138, -0.113)        # the chin's most forward point (z, y)
const JAW_U := [[-0.04, 1.0], [0.0, 1.0], [0.04, 0.86], [0.08, 0.64], [0.11, 0.47], [0.135, 0.38], [0.17, 0.25]]


# A smooth max (rounded where a and b are within k).
static func _smax(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return maxf(a, b) + h * h * k * 0.25


# The lower jaw as a solid (< 0 inside), from HEAD_C. It holds HEAD_C itself (so every ray from there leaves it once):
# behind the ramus it is a narrow core, hidden in the neck.
static func _jaw_sdf(q: Vector3) -> float:
	var z := q.z
	var y := q.y
	var ax := absf(q.x)
	var mp := deg_to_rad(JAW_MP)
	var rt := deg_to_rad(JAW_RT)
	# under the lower border (normal down and a little back)
	var d_low := (z - JAW_G.x) * -sin(mp) + (y - JAW_G.y) * -cos(mp)
	# in front of the chin: a flat front rounding back under it, and above it a plane leaning back under the lower lip
	# (inside the face there, so the groove under the lip stays the face's). Every part of the solid is convex, so each
	# ray from HEAD_C leaves it once.
	var lo := minf(y - POG.y, 0.0)
	var d_front := _smax(z - (POG.x - 11.0 * lo * lo), z - (POG.x + 0.002 - 0.5 * (y - POG.y)), 0.014)
	# the ramus's back edge (z at this height): the jaw at full width in front of it, drawn in behind it
	var zr := JAW_G.x - (y - JAW_G.y) * tan(rt)
	var w := JAW_W * (0.93 + 0.07 * smoothstep(-0.05, -0.095, y)) * lerpf(0.7, 1.0, smoothstep(zr - 0.02, zr + 0.003, z))
	# its sides seen from below: full width back at the angles, drawing in along the jaw's body to a broad chin
	# (JAW_U: the share of the width by z; a squared U, its corners at the chin, never a V)
	var d_lat := (ax - w * K.curve(JAW_U, z)) * 0.9
	var d := _smax(d_low, d_front, 0.03)
	d = _smax(d, d_lat, 0.011)
	return maxf(maxf(d, y - 0.012), -0.08 - z)


# The head's surface the way `d` points (from HEAD_C): the face (_base_r) with the jaw joined on.
static func _head_r(d: Vector3) -> Vector3:
	var p := _base_r(d)
	# the face's lower part drawn in toward HEAD_C (from the lip down, at the front), so the jaw shapes the lower face
	p *= 1.0 - (0.06 * smoothstep(-0.088, -0.12, p.y) + 0.14 * smoothstep(-0.105, -0.135, p.y)) * smoothstep(-0.03, 0.03, p.z)
	var t0 := p.length()
	var u := p / t0
	# where the ray leaves the jaw (HEAD_C is inside it: bisection, exact, so neighbouring rays never jitter)
	var lo := 0.0
	var hi := 0.3
	for i in 22:
		var mid := (lo + hi) * 0.5
		if _jaw_sdf(u * mid) < 0.0:
			lo = mid
		else:
			hi = mid
	var r := _smax(t0, (lo + hi) * 0.5, 0.024)
	p = u * r
	# the chin's details: a hint of a cleft, a soft pad either side of it
	if d.z > 0.2:
		var cy := p.y - CHIN_Y
		p.z += (-0.0011 * g2(p.x, cy, 0.0035, 0.009) + 0.0012 * (g2(p.x - 0.012, cy, 0.01, 0.01) + g2(p.x + 0.012, cy, 0.01, 0.01))) \
				* smoothstep(0.2, 0.6, d.z)
	return p


# The face (everything but the lower jaw) the way `d` points (from HEAD_C).
static func _base_r(d: Vector3) -> Vector3:
	var p := Vector3(d.x * DR.x, d.y * DR.y * (0.85 if d.y < 0.0 else 0.955), d.z * DR.z)
	var front := smoothstep(-0.3, 0.7, d.z)
	var back := smoothstep(0.1, -0.7, d.z)
	# the skull: flatter sides, a full round back of the head, narrowing a little over the temples to the crown
	var sq := absf(d.x) * absf(d.z) * 4.0
	p.x *= 1.0 + 0.06 * sq * smoothstep(-0.3, 0.2, d.y) - 0.04 * smoothstep(0.6, 0.95, absf(d.x)) * smoothstep(-0.2, 0.5, d.y)
	p.x *= 1.0 - 0.06 * smoothstep(0.0, 0.75, d.y)
	p.z *= 1.0 + 0.07 * back * exp(-pow((d.y - 0.12) / 0.45, 2.0))
	p.z *= 1.0 - 0.2 * back * smoothstep(-0.25, -0.85, d.y)
	p.z *= 1.0 - 0.03 * front * smoothstep(0.3, 0.8, d.y)
	# temples
	p.x *= 1.0 - 0.05 * exp(-pow((absf(d.x) - 0.72) / 0.18, 2.0) - pow((d.y - 0.3) / 0.22, 2.0)) * smoothstep(-0.1, 0.4, d.z)
	# the jaw: a man's, tapering much less than hers from the cheekbones, holding its width down to a real angle under
	# each ear, then in to a broad chin
	var low := clampf(-d.y / 0.95, 0.0, 1.0)
	var nar := pow(smoothstep(0.3, 1.0, low), 1.6)
	p.x *= 1.0 - 0.45 * nar * (0.45 + 0.55 * front) - 0.04 * pow(low, 3.0) * front
	# (and the cheeks taper gently from the cheekbones toward the jaw's angle: no jowls at the mouth's level)
	p.x *= 1.0 - 0.17 * smoothstep(0.02, 0.62, low) * (0.4 + 0.6 * front)
	# slim cheeks under the cheekbones (the lead, round 4: the bare face read "heavy and bland: puffy lower cheeks, a
	# wide soft lower face"): drawn in at the mouth's level toward the front, the jaw's angle behind left where it was
	# (centred a little forward of the ear, so the outline seen from the front comes in under the cheekbone while the
	# jaw's angle under the ear keeps its width: that step is the jawline in three-quarter)
	# (half as deep, wider falloff, after the lead's look: at 0.085 it read as a hard-edged bruise in front view)
	p.x *= 1.0 - 0.042 * exp(-pow((low - 0.44) / 0.28, 2.0)) * exp(-pow((d.z - 0.45) / 0.5, 2.0))
	p.z *= 1.0 - 0.06 * pow(low, 2.0) * front
	# the jaw's underside rises from the chin back to the angle of the jaw under each ear (a firm, level line)
	var lift_u := smoothstep(0.42, -0.3, d.z) * (1.0 - 0.5 * smoothstep(0.4, 0.8, absf(d.x)) * smoothstep(-0.15, 0.2, d.z))
	p.y *= 1.0 - 0.53 * lift_u * smoothstep(-0.2, -0.8, d.y)     # (0.46 until round 4: a heavier, rounder jaw)
	# the angle of the jaw: fuller out under the ear, so the jawline reads from the front, the side and three-quarter
	# (round 4: a firmer, more defined angle, so a clean jawline reads in three-quarter against the slimmer cheek)
	var jaw := exp(-pow((d.y + 0.7) / 0.2, 2.0)) * exp(-pow((d.z - 0.05) / 0.38, 2.0))
	p.x += 0.0105 * signf(d.x) * jaw * smoothstep(0.2, 0.6, absf(d.x))
	# and the jaw's plane carried from that angle forward toward the chin, turning back out under the cheek's hollow so
	# it catches the light (a face lit from above showed one dark slab from cheekbone to jaw)
	# (kept to the side of the jaw: carried round to the front it bulged beside the mouth like jowls)
	var ridge := exp(-pow((low - 0.76) / 0.12, 2.0)) * smoothstep(-0.25, 0.1, d.z) * (1.0 - smoothstep(0.3, 0.55, d.z))
	p.x += 0.0055 * signf(d.x) * ridge * smoothstep(0.25, 0.55, absf(d.x))
	# the chin: a blunt, broad soft U, a little broader than the women's (Ted, Dec 6 night: "the chins are still too
	# pointy - it makes the faces all look weird"): the round-3 fill (lightkeeper_head.gd's CHIN_TIP / CHIN_FILL), wider
	# only, the chin as low as before, its share only on the chin itself and the jaw toward the ears, not under them.
	# (tools/_r4a_probe.gd --what=chin prints the front outline: it must round off, never run in to a point.)
	var tip := CHIN_TIP * (1.0 - smoothstep(CHIN_LO, CHIN_LO + 0.065, p.y)) * smoothstep(0.2, 0.6, d.z)
	p.x *= 1.0 + tip + CHIN_FILL * (1.0 - smoothstep(CHIN_LO, -0.02, p.y)) * smoothstep(-0.3, 0.35, d.z)
	if d.z > 0.0:
		p.z *= 1.0 - 0.07 * smoothstep(0.35, 0.95, absf(d.x))
		var f := smoothstep(0.25, 0.75, d.z)
		var x := p.x
		var y := p.y
		var ax := absf(x)
		var z := 0.0
		# the nose: a straight bridge from between the brows to a rounded tip; firm wings
		var nb := smoothstep(0.03, 0.006, y) * smoothstep(NOSE_Y - 0.004, NOSE_Y + 0.008, y)
		var rise := smoothstep(0.012, NOSE_Y + 0.004, y)
		z += (0.0042 + 0.006 * rise) * exp(-pow(x / 0.0088, 2.0)) * nb
		z += 0.0072 * g2(x, y - NOSE_Y - 0.002, 0.0092, 0.0078)                                     # the round tip
		z += 0.0036 * (g2(x - 0.0118, y - NOSE_Y + 0.0035, 0.0062, 0.0052) + g2(x + 0.0118, y - NOSE_Y + 0.0035, 0.0062, 0.0052))
		z -= 0.0014 * g2(x, y - NOSE_Y + 0.0102, 0.013, 0.0026)                                       # tucked under it
		# the philtrum
		var ph := smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.013, y) * smoothstep(MOUTH_Y + 0.004, MOUTH_Y + 0.009, y)
		z += 0.0009 * exp(-pow((ax - 0.0038) / 0.0018, 2.0)) * ph - 0.0005 * exp(-pow(x / 0.002, 2.0)) * ph
		# the mouth: closed, thinner lips than hers, the smile pushing the cheeks a little at its corners
		var my := smile_y(x)
		z += 0.0018 * exp(-pow((y - my - 0.0032) / 0.0024, 2.0)) * exp(-pow(x / 0.019, 4.0))                     # upper lip
		z += 0.0032 * exp(-pow((y - my + 0.0055) / 0.0032, 2.0)) * exp(-pow(x / 0.016, 4.0))                     # lower lip
		z -= 0.0008 * exp(-pow((y - my) / 0.0012, 2.0)) * (1.0 - smoothstep(0.85, 1.1, ax / MOUTH_W))           # the line
		z -= 0.0024 * g2(x, y - my + 0.0158, 0.016, 0.0036)                                                       # under the lip
		z += 0.0012 * g2(ax - MOUTH_W - 0.005, y - my - 0.007, 0.008, 0.009)                                       # (the smile's cheek)
		# (the chin is the jaw's now: _jaw_sdf; this only fills under the lower lip)
		z += 0.0128 * g2(x, y + 0.08, 0.034, 0.042)     # (0.045 wide until round 4: it puffed the cheeks by the mouth)
		# the eyes: a clear brow ridge over the sockets, the eyeballs rounding the lids out
		z -= 0.0072 * g2(ax - EYE.x, y - EYE.y, 0.024, 0.016)
		z += 0.0046 * g2(ax - EYE.x, y - EYE.y, 0.016, 0.0102)
		# (round 4: the brow a little stronger, and the bridge of the nose rising into it)
		z += 0.0074 * g2(ax - EYE.x * 0.85, y - EYE.y - 0.03, 0.04, 0.0105)
		z += 0.0034 * g2(x, y - EYE.y - 0.022, 0.016, 0.012)
		# cheekbones running back to the temple, a hollow under them (no round apples: he isn't a cherub); round 4 gave
		# them a plane, a slightly sharper ridge, and a deeper hollow under it toward the jaw
		z += 0.0034 * g2(ax - 0.06, y + 0.012, 0.024, 0.014)
		z += 0.0034 * g2(ax - 0.077, y + 0.004, 0.02, 0.01)
		p.x += 0.0046 * signf(x) * g2(ax - 0.076, y + 0.006, 0.026, 0.017)
		z -= 0.0016 * g2(ax - 0.066, y + 0.052, 0.03, 0.033)
		p.z += z * f
	return p


# Hair (1) or skin (0) over the head: the hairline's height by the angle round the head.
static func _hairline_y(p: Vector3) -> float:
	return K.profile(HAIRLINE, atan2(absf(p.x), p.z))


# The hair's under-layer: close at the sides and back (short), fuller over the top.
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_r(d)
	var line := _hairline_y(p)
	var m := smoothstep(line - 0.008, line + 0.008, p.y + 0.0081)
	var vol := 0.0035 + 0.011 * smoothstep(0.1, 0.95, d.y)
	vol += 0.004 * smoothstep(0.2, 0.8, d.z) * smoothstep(line, line + 0.03, p.y)
	vol *= lerpf(0.2, 1.0, smoothstep(line, line + 0.03, p.y))
	return p + d * lerpf(-0.012, vol, m)


# A point over the head the way `q` points (from HEAD_C), `lift` above the hair (or the skin, if that's further out).
static func _over(q: Vector3, lift: float) -> Vector3:
	var d := q.normalized()
	var a := _head_r(d)
	var c := _cap_r(d)
	return DC + (a if a.length() > c.length() else c) + d * lift


# ---------------- the head: skin, ears, neck ----------------

static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_SKIN)
	_shell(b, DC, 46, 60, _head_r, "skin_pts", 1.6)
	for s: float in [-1.0, 1.0]:
		b.group()
		_ear(b, s)
	# the neck, down into the torso's sheath (MF.NECK), skinned chest-to-head as the figure's neck is
	# (COLOR.a 0.5: SHADER paints it as plain skin, none of the face's shading under the jaw, so where the torso's
	# sheath dives into it, just under the chin, the two are one colour)
	b.group()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	M.neck(b, 2.04, 21, 48)    # (48 round, as the torso: where its sheath dives into the neck the two never zigzag)
	_cache["skin"] = M.true_normals(b, b.commit())
	return _cache["skin"]


# An ear: turned out and a little forward, the top leaning back; a rolled rim, a soft bowl, a lobe. (A man's: a
# little bigger than the women's.)
static func _ear(b, s: float) -> void:
	var c := DC + EAR * Vector3(s, 1, 1)
	var out := Vector3(s, 0.0, 0.3).normalized()
	var up := Vector3(0.0, 1.0, -0.22).normalized()
	up = (up - out * up.dot(out)).normalized()
	var fwd := out.cross(up) * s
	b.blob(c, 9, 12, func(d: Vector3) -> Vector3:
		var u := d.x * s
		var v := d.y
		var w := d.z
		var lobe := lerpf(0.76, 1.0, smoothstep(-0.9, 0.1, v))
		var rr := v * v + w * w
		var bowl := 0.0056 * maxf(0.0, 1.0 - rr / 0.5) if u > 0.0 else 0.0
		var rim := 0.0013 * exp(-pow((rr - 0.75) / 0.12, 2.0)) if u > 0.0 else 0.0
		return out * (u * 0.012 - bowl + rim + 0.003) + up * (v * 0.03) + fwd * (w * 0.0175 * lobe))


# ---------------- the hair ("crop") ----------------

# The under-layer over the head from the hairline up, then the locks: chunky tapered locks lying on it, the top swept
# from the parting across to his right, the front lifted into a quiff, the sides and back short and close.
static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var pts := PackedVector3Array()
	# the under-layer
	b.paint(Color(0.5, 0, 0, 0), P_CAP)
	var lat := 16
	var lon := 48
	var rows := []
	for i in lat + 1:
		rows.append([])
	for j in lon:
		var ph := TAU * j / lon
		var dir := Vector3(sin(ph), 0, cos(ph))
		var line := K.profile(HAIRLINE, minf(ph, TAU - ph))
		var lo := -PI * 0.5
		var hi := PI * 0.5
		for k in 24:
			var mid := (lo + hi) * 0.5
			if _head_r(dir * cos(mid) + Vector3.UP * sin(mid)).y < line:
				lo = mid
			else:
				hi = mid
		var e0 := (lo + hi) * 0.5
		for i in lat + 1:
			var v := float(i) / lat
			var e := lerpf(e0, PI * 0.5, pow(v, 0.85))
			var p: Vector3 = DC + _cap_r(dir * cos(e) + Vector3.UP * sin(e))
			rows[i].append(p)
			pts.append(p)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)
	# the locks: [root dir, mid dir, end dir, width, lift at root, peak lift, where the peak is (0..1), seed]. Only the
	# top has them: the back and sides are short, the under-layer alone (its strands painted in SHADER).
	var locks := []
	# the quiff: rooted just behind the front hairline, rising off the forehead and swept over to his right and back
	for i in 10:
		var u := float(i) / 9.0
		var x := lerpf(0.38, -0.5, u)
		var r := Vector3(x, 0.6 - 0.1 * absf(x), 0.78)
		var m := Vector3(x - 0.36, 1.0, 0.36)
		var e := Vector3(x - 0.75, 0.62, -0.3 + 0.25 * u)
		var tall := 1.0 - 0.7 * absf(u - 0.28)
		locks.append([r, m, e, 0.048 - 0.01 * absf(u - 0.35), -0.004, 0.034 * tall, 0.3, i * 1.7])
	# the top: from the parting back over the crown, sweeping across to his right and tucking in above his ear
	for i in 9:
		var u := float(i) / 8.0
		var z := lerpf(0.3, -0.75, u)
		var r := Vector3(0.3, 0.93, z)
		var m := Vector3(-0.3, 0.92, z - 0.12)
		var e := Vector3(-0.85, 0.35, z - 0.3)
		locks.append([r, m, e, 0.046, -0.003, 0.015 - 0.006 * u, 0.35, 20.0 + i * 2.3])
	# the left of the parting: short, swept down toward his left ear
	for i in 7:
		var u := float(i) / 6.0
		var z := lerpf(0.55, -0.45, u)
		var r := Vector3(0.34, 0.9, z)
		var m := Vector3(0.7, 0.62, z - 0.06)
		var e := Vector3(0.9, 0.28, z - 0.16)
		locks.append([r, m, e, 0.034, -0.003, 0.005, 0.35, 40.0 + i * 3.1])
	# the crown: a few short locks running down the back of the head from the whorl
	for i in 6:
		var u := float(i) / 5.0
		var x := lerpf(-0.6, 0.6, u)
		var r := Vector3(0.05 + x * 0.15, 0.95, -0.3)
		var m := Vector3(x * 0.6, 0.6, -0.8)
		var e := Vector3(x * 0.75, 0.2, -0.95)
		locks.append([r, m, e, 0.044, -0.003, 0.006, 0.35, 60.0 + i * 1.9])
	for L: Array in locks:
		b.group()
		b.paint(Color(fposmod(float(L[7]) * 0.137, 1.0), 0, 0, 1), P_LOCK)
		var dirs := K.spline([(L[0] as Vector3).normalized(), (L[1] as Vector3).normalized(), (L[2] as Vector3).normalized()], 10)
		var path := []
		var n := dirs.size()
		var w0: float = L[3]
		var hs := []
		# Each lock's top stands `top` over the under-layer and its body fills down to it (a lifted lock is a thick one,
		# not a paddle held up off the head with daylight under it).
		for k in n:
			var t := float(k) / (n - 1)
			var peak: float = L[6]
			var top := lerpf(float(L[4]), float(L[5]), smoothstep(0.0, peak, t)) * (1.0 - 0.8 * smoothstep(peak, 1.0, t))
			# (narrow at the root, tucked under the under-layer, so no row of blunt ends along the hairline)
			var w := w0 * (0.35 + 0.65 * smoothstep(0.0, 0.3, t)) * (1.0 - 0.9 * smoothstep(0.5, 1.0, t))
			var h := maxf(maxf(w * 0.32, top + 0.004), 0.003)
			hs.append(Vector2(w, h))
			var p := _over(dirs[k], top + 0.002 - h * 0.5)
			path.append(p)
			if p.y > 1.97:
				pts.append(_over(dirs[k], top + 0.002))
		var up0 := ((path[0] as Vector3) - DC).normalized()
		b.sweep(path, up0, 8, func(i: int, j: int) -> Vector2:
			var a := TAU * j / 8.0
			var wh: Vector2 = hs[i]
			return Vector2(cos(a) * wh.x * 0.5, sin(a) * wh.y * 0.5), true)
	_cache["hair_pts"] = pts
	_cache["hair"] = b.commit()
	return _cache["hair"]


# ---------------- the material ----------------

static func material(two_sided: bool, palette := {}, style := "crop") -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	params["cropped"] = 1.0 if style == "none" else 0.0
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")
	return K.material("m_head" + ("2" if two_sided else ""), head + _code(), params)


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var ha := []
	var hy := []
	for r in HAIRLINE:
		ha.append("%.4f" % r[0])
		hy.append("%.4f" % r[1])
	var code := SHADER.replace("$DC", _v3(DC)).replace("$EYE", "vec2(%.5f, %.5f)" % [EYE.x, EYE.y]).replace("$WEYE", "%.5f" % EYE_W) \
			.replace("$EAR", _v3(DC + EAR)).replace("$PART_X", "%.4f" % PART_X) \
			.replace("$NOSE_Y", "%.4f" % NOSE_Y).replace("$MOUTH_Y", "%.4f" % MOUTH_Y).replace("$MOUTH_W", "%.4f" % MOUTH_W) \
			.replace("$SMILE", "%.4f" % SMILE).replace("$SMIRK", "%.4f" % SMIRK).replace("$CHIN_Y", "%.4f" % CHIN_Y) \
			.replace("$HL_N", str(HAIRLINE.size())).replace("$HL_A", ", ".join(ha)).replace("$HL_Y", ", ".join(hy))
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 brows_col; uniform vec3 lashes_col; uniform vec3 lids_col;
uniform vec3 lips_col; uniform vec3 blush_col; uniform vec3 stubble_col;
uniform float cropped = 0.0;
varying vec3 rp;
varying float part;
varying vec4 vcol;

const vec3 DC = $DC;
const vec2 EYE = $EYE;
const float EYE_W = $WEYE;
const vec3 EAR = $EAR;
const float PART_X = $PART_X;
const float NOSE_Y = $NOSE_Y;
const float MOUTH_Y = $MOUTH_Y;
const float MOUTH_W = $MOUTH_W;
const float SMILE = $SMILE;
const float SMIRK = $SMIRK;
const float CHIN_Y = $CHIN_Y;
const float HL_A[$HL_N] = float[$HL_N]($HL_A);
const float HL_Y[$HL_N] = float[$HL_N]($HL_Y);

vec3 unit(vec3 v, vec3 fb) { float l2 = dot(v, v); return l2 > 1e-20 ? v * inversesqrt(l2) : fb; }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

void vertex() {
	part = CUSTOM0.w;
	rp = CUSTOM0.xyz;
	vcol = COLOR;
}

float pw(float x, float y) { return pow(abs(x), y); }
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }

vec3 strand_dir(vec3 pos, vec3 n, float v) {
	vec3 dp1 = dFdx(pos);
	vec3 dp2 = dFdy(pos);
	vec3 t = cross(dp2, n) * dFdx(v) + cross(n, dp1) * dFdy(v);
	float l = length(t);
	return l > 1e-14 ? t / l : unit(cross(n, vec3(1.0, 0.0, 0.0)), vec3(0.0, 1.0, 0.0));
}

float kk(vec3 t, vec3 n, vec3 v, vec3 l, float shift, float ex) {
	vec3 ts = unit(t + n * shift, t);
	vec3 h = unit(l + v, n);
	float th = dot(ts, h);
	return pw(sqrt(max(1.0 - th * th, 0.0)), ex) * smoothstep(-0.1, 0.35, dot(n, l));
}

float hl_jit(float az) { return 0.003 * (n3(vec3(az * 26.0, 1.0, 2.0)) - 0.5) + 0.0015 * (n3(vec3(az * 70.0, 5.0, 1.0)) - 0.5); }

float hairline(float az) {
	float y = HL_Y[0];
	for (int i = 0; i < $HL_N - 1; i++) {
		if (az > HL_A[i]) {
			float k = clamp((az - HL_A[i]) / (HL_A[i + 1] - HL_A[i]), 0.0, 1.0);
			y = mix(HL_Y[i], HL_Y[i + 1], k * k * (3.0 - 2.0 * k));
		}
	}
	return y;
}

float smile_y(float x) { float m = clamp(x / MOUTH_W, -1.3, 1.3); return MOUTH_Y + SMILE * m * m + SMIRK * max(m, 0.0) * m; }

// the lids, t -1 at the inner corner .. 1 at the outer: a man's, a little narrower, the upper lid straighter
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return 0.0122 * pw(k, 0.6) * (1.0 + 0.05 * t) + 0.0008 * t - 0.0004; }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return -0.0062 * pw(k, 0.85) + 0.0009 * t + 0.0005; }

vec4 eye(vec2 q, float side, out float wet) {
	wet = 0.0;
	float W = EYE_W;
	float t = clamp(q.x / W, -1.0, 1.0);
	float up = lid_up(t);
	float lo = lid_lo(t);
	float din = max(max(q.y - up, lo - q.y), abs(q.x) - W);
	vec3 col = vec3(0.0);
	float cov = 0.0;
	if (din < 0.004) {
		vec3 white = vec3(0.96, 0.95, 0.94) * (1.0 - 0.14 * smoothstep(0.45, 1.0, abs(t)));
		white = mix(white, white * vec3(0.76, 0.72, 0.78), smoothstep(-0.007, 0.0, q.y - up));
		vec2 ic = vec2(0.0003, 0.0008);
		vec2 iq = (q - ic) / vec2(0.0108, 0.0115);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		vec3 deep = eyes_ring_col * 0.9;
		vec3 clear = eyes_col * 1.25;
		vec3 iris = mix(clear, deep, smoothstep(-0.8, 0.85, iq.y));
		float streak = 0.5 + 0.5 * sin(ang * 29.0 + sin(ang * 5.0) * 2.0);
		iris *= 0.86 + 0.24 * streak * smoothstep(0.3, 0.8, r);
		iris = mix(iris, vec3(0.8, 0.7, 0.42), (1.0 - smoothstep(0.3, 0.5, r)) * 0.3);
		iris = mix(iris, eyes_ring_col * 0.55, smoothstep(0.8, 0.98, r));
		iris = mix(iris, vec3(0.03, 0.035, 0.04), 1.0 - smoothstep(0.28, 0.33, r));
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		vec2 g1 = ic + vec2(-0.0034 * side, 0.0042);
		vec2 g2 = ic + vec2(0.0032 * side, -0.0034);
		float glint = inside(length(q - g1) - 0.0023);
		glint = max(glint, inside(length(q - g2) - 0.0009) * 0.7);
		col = mix(col, vec3(1.0), glint * in_iris);
		wet = 1.0;
		cov = inside(din);
	}
	// the lash line: soft, darker at the outer corner, no lashes standing out (a man's)
	float lw = mix(0.0013, 0.0022, smoothstep(-0.5, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.97, W * 1.04, abs(q.x)));
	float low_line = band(q.y - lo + 0.0003, 0.00035) * smoothstep(-0.4, 0.5, t) * (1.0 - smoothstep(W * 0.92, W, abs(q.x))) * 0.45;
	float crease = band(q.y - up - 0.0048 + 0.0016 * t * t, 0.00045) * (1.0 - smoothstep(0.45, 0.9, abs(t + 0.05))) * 0.3;
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	col = mix(col, lashes_col * 1.4 + 0.08, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	col = mix(col, skin_col * vec3(0.74, 0.6, 0.56), crease * (1.0 - cov));
	cov = max(cov, crease);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// contour: the sides of the face and under the cheekbones toward the jaw, the temples
	c *= 1.0 - 0.03 * smoothstep(0.075, 0.11, ax) * smoothstep(0.02, -0.08, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	c *= 1.0 - 0.05 * smoothstep(0.078, 0.104, ax) * smoothstep(0.02, 0.06, f.y);
	c *= 1.0 - 0.035 * exp(-pw((ax - 0.07) / 0.016, 2.0) - pw((f.y + 0.055) / 0.022, 2.0));
	// light on the forehead, the bridge of the nose, the cheekbones and the chin
	c = mix(c, c * 1.06 + vec3(0.02, 0.015, 0.01), exp(-pw(f.x / 0.032, 2.0) - pw((f.y - 0.06) / 0.022, 2.0)) * 0.4);
	c = mix(c, c * 1.06 + vec3(0.02), exp(-pw(f.x / 0.005, 2.0) - pw((f.y + 0.005) / 0.022, 2.0)) * 0.35);
	c = mix(c, c * 1.05 + vec3(0.02, 0.015, 0.01), exp(-pw((ax - 0.062) / 0.018, 2.0) - pw((f.y + 0.006) / 0.009, 2.0)) * 0.45);
	c = mix(c, c * 1.04 + vec3(0.02), exp(-pw(f.x / 0.016, 2.0) - pw((f.y - CHIN_Y + 0.002) / 0.009, 2.0)) * 0.3);
	// a little warmth in the cheeks and on the nose (out in the sun)
	float bl = exp(-pw((ax - 0.058) / 0.024, 2.0) - pw((f.y + 0.02) / 0.016, 2.0));
	c = mix(c, blush_col, bl * 0.1);
	c = mix(c, blush_col, exp(-pw(f.x / 0.008, 2.0) - pw((f.y - NOSE_Y - 0.002) / 0.008, 2.0)) * 0.1);
	// (no shave shadow: even faint, it read as a brown cast along his jaw; the lead, round 4: "removed or made nearly
	// invisible")
	// the nose: a shade under its tip, the nostrils
	c *= 1.0 - 0.09 * exp(-pw(f.x / 0.009, 2.0) - pw((f.y - NOSE_Y + 0.01) / 0.0025, 2.0));
	c = mix(c, c * vec3(0.64, 0.5, 0.46), inside(length((vec2(ax, f.y) - vec2(0.0072, NOSE_Y - 0.0066)) / vec2(0.0026, 0.0012)) - 1.0) * 0.55);
	// the lids
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float ly = q.y - lid_up(lt);
	float shadow = smoothstep(0.007, 0.0, ly) * step(0.0, ly) * smoothstep(1.2, 0.6, abs(q.x / EYE_W - 0.1));
	c = mix(c, lids_col, shadow * 0.35);
	// brows: straight and thicker than hers, a gentle lift over the outer third, sitting low over the eye, drawn as
	// fine hairs (rising at the inner end, lying outward along the rest)
	vec2 bq = vec2(ax - EYE.x + 0.002, f.y - EYE.y - 0.0215);
	float bt = bq.x / 0.027;
	float arch = 0.0022 * exp(-pw((bt - 0.3) / 0.8, 2.0)) - 0.0014 * smoothstep(0.55, 1.1, bt) + 0.0006 * bt;
	float by = bq.y - arch;
	float bw = mix(0.0046, 0.0018, smoothstep(-0.2, 1.05, bt)) * (0.75 + 0.25 * smoothstep(-1.08, -0.6, bt));
	float ang = mix(1.2, -0.08, smoothstep(-0.95, -0.3, bt));
	vec2 hd2 = vec2(cos(ang), sin(ang));
	float across = dot(vec2(bq.x, by), vec2(-hd2.y, hd2.x));
	float alongb = dot(vec2(bq.x, by), hd2);
	float hs = across * 5000.0 + 2.2 * n3(vec3(alongb * 900.0, across * 300.0, 4.0));
	float hairs = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(hs)) * (0.55 + 0.45 * n3(vec3(alongb * 1500.0, floor(hs / 6.2832), 7.0)));
	float far_b = smoothstep(0.35, 1.2, fwidth(hs));
	hairs = mix(hairs, 0.5, far_b);
	float edge = abs(by) / bw + 0.35 * (hairs - 0.5) * (1.0 - far_b);
	float brow = (1.0 - smoothstep(0.6, 1.08, edge)) * smoothstep(-1.12, -0.75, bt + 0.15 * (hairs - 0.5)) * (1.0 - smoothstep(0.88, 1.08, bt));
	brow *= 0.7 + 0.3 * hairs;
	vec3 bc = mix(brows_col * 1.1, brows_col * 0.75, hairs);
	c = mix(c, bc, clamp(brow, 0.0, 1.0) * 0.92);
	// the eyes
	float wet;
	vec4 e = eye(q, side, wet);
	c = mix(c, e.rgb, e.a);
	if (e.a > 0.5 && wet > 0.5) { rough = 0.08; spec = 0.75; }
	// the mouth: closed in a friendly smile, the lips barely darker than the skin, the line between them soft
	float mx = f.x / MOUTH_W;
	float my = smile_y(f.x);
	float k = max(1.0 - mx * mx, 0.0);
	float upper = exp(-pw(mx / 0.95, 6.0)) * inside(f.y - my - 0.0034 - 0.0007 * exp(-pw(f.x / 0.006, 2.0))) * step(my, f.y);
	float lower = exp(-pw(mx / 0.85, 6.0)) * inside(my - 0.0055 * pw(k, 0.6) - f.y) * step(f.y, my);
	c = mix(c, lips_col * 0.92, upper * 0.5);
	c = mix(c, lips_col * 1.02, lower * 0.42);
	c = mix(c, vec3(1.0, 0.93, 0.92), exp(-pw((f.x + 0.003) / 0.005, 2.0) - pw((f.y - my + 0.0032) / 0.0012, 2.0)) * 0.22 * lower);
	c = mix(c, lips_col * 0.42, band(f.y - my, 0.00045 + 0.0002 * k) * step(abs(mx), 1.04) * 0.75);
	vec2 cq = vec2(ax - MOUTH_W, f.y - smile_y(MOUTH_W * side));
	c = mix(c, lips_col * 0.55, inside(length(cq / vec2(1.0, 1.4)) - 0.001) * 0.6);
	c *= 1.0 - 0.07 * exp(-pw((ax - MOUTH_W - 0.003) / 0.0024, 2.0) - pw((f.y - smile_y(MOUTH_W * side) - 0.001) / 0.0035, 2.0));
	if (lower > 0.4) { rough = 0.4; spec = 0.45; }
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.55;
	float spec = 0.4;
	vec3 back = vec3(0.0);
	float rim = 0.2;
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	NORMAL = nv;
	vec3 q = rp - DC;
	if (part < 0.5) {
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		// (round 4: a softer, less red glow through the skin; the old one stained the face's shadow side brown)
		back = skin_col * vec3(0.55, 0.4, 0.34) * 0.16;
		bool neck = vcol.a < 0.75;
		if (!neck && q.y > -0.18 && q.z > 0.02 && abs(q.x) < 0.14) {
			c = face(c, rp, rough, spec);
		}
		vec3 eq = vec3(abs(rp.x), rp.y, rp.z) - EAR;
		if (abs(rp.x) > 0.09) {
			float ear = exp(-dot(eq.yz / vec2(0.036, 0.024), eq.yz / vec2(0.036, 0.024)));
			c = mix(c, blush_col, ear * 0.22);
			c *= 1.0 - 0.18 * exp(-dot(eq.yz / vec2(0.014, 0.009), eq.yz / vec2(0.014, 0.009))) * smoothstep(0.11, 0.116, abs(rp.x));
		}
		if (!neck && q.y < -0.1) {
			c *= 1.0 - 0.14 * smoothstep(-0.225, -0.17, q.y) * smoothstep(-0.12, -0.155, q.y) * smoothstep(-0.02, 0.04, q.z);
		}
		// the hairline: a soft shade of fine hair fading into the skin; cropped (under a helmet), the whole scalp is
		// close-cropped hair
		if (q.y > -0.15) {
			float az = at2(abs(q.x), q.z);
			float line = hairline(az) + hl_jit(az);
			float wisp = n3(vec3(az * 60.0, q.y * 300.0, 3.0));
			float hl = smoothstep(line - 0.011, line + 0.002, q.y + 0.002 * (wisp - 0.5));
			vec3 crop = mix(hair_dark_col, hair_col, 0.55) * (0.88 + 0.2 * n3(rp * 900.0));
			c = mix(c, mix(c, crop, mix(0.7, 0.95, cropped)), hl * hl * mix(0.8, 1.0, cropped));
		}
		rim = 0.15;
	} else {
		// hair: the under-layer a shade of the hair beneath; the locks drawn as fine strands along them, each its own
		// tone, the odd sun-bleached strand, darker at the roots, a soft band of shine across (Kajiya-Kay)
		float seed = vcol.r;
		vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		float top = smoothstep(-0.02, 0.12, q.y);
		vec3 hc;
		float shine = 0.0;
		if (part < 1.5) {
			float s = (q.x + q.z * 0.3) * 900.0;
			float fine = 0.5 + 0.5 * sin(s + 3.0 * n3(rp * 80.0));
			fine = mix(fine, 0.5, smoothstep(0.3, 1.0, fwidth(s)));
			hc = mix(hair_dark_col, hair_col, 0.5) * (0.9 + 0.12 * fine);
			float az = at2(abs(q.x), q.z);
			hc = mix(hc, mix(hair_dark_col, hair_col, 0.6) * 0.95, 1.0 - smoothstep(0.006, 0.02, q.y - hairline(az) - hl_jit(az)));
			vec3 tn = unit(vec3(0.0, -0.4, -1.0) - unit(q, vec3(0.0, 1.0, 0.0)) * dot(vec3(0.0, -0.4, -1.0), unit(q, vec3(0.0, 1.0, 0.0))), vec3(0.0, 0.0, -1.0));
			tn = (VIEW_MATRIX * (MODEL_MATRIX * vec4(tn, 0.0))).xyz;
			shine = kk(unit(tn, vec3(1.0, 0.0, 0.0)), nv, vv, lv, 0.0, 60.0) * 0.3;
		} else {
			float along = UV.y;
			float upn = sin(UV.x * 6.2832);
			float expo = smoothstep(-0.85, 0.75, upn);
			float s = UV.x * 34.0;
			float wob = 0.35 * sin(along * 7.0 + seed * 9.0) + 0.15 * sin(along * 17.0 + seed * 4.0);
			float sw = s + wob * 0.25;
			float fw = fwidth(s);
			float si = floor(sw);
			float sf = fract(sw);
			float sa = h3(vec3(si, seed * 23.0, 1.0));
			float sb = h3(vec3(si + 1.0, seed * 23.0, 1.0));
			float sv = mix(sa, sb, smoothstep(0.75, 1.0, sf)) * (0.82 + 0.18 * sin(sf * 3.1416));
			float f1 = mix(sv, 0.5, smoothstep(0.3, 0.9, fw));
			float f2 = mix(h3(vec3(floor(s * 2.0 - wob * 0.4), seed * 7.0, 4.0)), 0.5, smoothstep(0.15, 0.45, fw));
			float strand = 0.65 * f1 + 0.35 * f2;
			float tone = 0.9 + 0.2 * h3(vec3(seed * 17.0, 3.0, 1.0));
			float lit = step(0.84, h3(vec3(floor(s), seed * 31.0, 2.0))) * (1.0 - smoothstep(0.3, 0.8, fw));
			hc = mix(hair_dark_col, hair_col, 0.66 + 0.34 * expo) * tone;
			hc = mix(hc, hair_light_col * 0.95, lit * 0.22 + top * 0.12 + smoothstep(0.7, 1.0, along) * 0.1);
			hc *= 0.9 + 0.16 * strand;
			hc *= 0.82 + 0.18 * smoothstep(0.0, 0.25, along);
			hc *= mix(0.78, 1.0, expo);
			vec3 tn = strand_dir(VERTEX, nv, along);
			shine = (kk(tn, nv, vv, lv, -0.06, 80.0) * 0.5 + kk(tn, nv, vv, lv, 0.1, 22.0) * 0.22) * (0.55 + 0.6 * strand) * expo;
		}
		hc += hair_light_col * vec3(1.0, 0.95, 0.82) * shine * 0.45;
		c = hc;
		rough = 0.6;
		spec = 0.24;
		back = hair_col * 0.25;
		rim = 0.3;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
