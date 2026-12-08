# Hell's Receptionist's head (her character is scripts/tall/hell_receptionist.gd: the bored, unflappable front-desk
# demon of the underworld; goofy office comedy, not scary). An original face built from general traits, at the same
# scale and in the same way as glass_saint_head.gd (which this started from: design-space growing, one smooth hairline
# curve shared by the mesh and the shader), every piece skinned by tall_kit.gd's Bag. Model space at rest: KayKit units,
# +Z her front, +X her left.
#
# The face: warm demon-red skin; heavy, half-lowered lids over amber eyes with slim oval pupils (the look of someone on
# her nine-hundredth caller of the day), smoky plum lids, a long flick of lash at each outer corner; dark brows, her
# left one cocked a little higher (unimpressed); a straight nose; berry lips in a deadpan half-smile, only her left
# corner lifting; a soft U chin (jaw_sculpt.gd); a beauty mark by the smirk. Small pointed ears show: her hair is up.
# The hair: glossy black with a plum sheen, drawn sleekly back from a small widow's peak into a tidy coiled bun at the
# back of her crown (ONE smooth shell over the head, its strands flowing to the bun drawn by the shader; the bun a
# coiled rope), a yellow pencil stuck through the bun.
# Office gear: cat-eye glasses (black frames swept up into points, a red rhinestone on each tip, faint lenses) on a
# gold chain looped behind her neck; a slim black headset over her hair, its ear cup on her right ear with a little red
# "on call" light that blinks, a mic boom curving to the corner of her mouth.
# Her crown (horns) is the body script's: horn_roots() says where they grow through her hair.
#
#   add(sk, role, palette)  face, ears, neck, hair, glasses and headset on the skeleton (palette overrides PALETTE keys)
#   hull()                  head and hair points above y 1.97 in head-bone space (crowns fit to it)
#   horn_roots()            [root, direction] per side (model space): where her own horns grow
#   NECK                    the neck table (the same as tall_figure.gd's: her torso is fitted round it)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const JS = preload("res://scripts/tall/jaw_sculpt.gd")

# As the other tall heads: the head and its hair are BUILT in a design space (head centre DC) and grown GROW times
# about PIVOT (above the crown), so the chin comes down toward the neck. The shader shrinks rest positions back.
# (her head sits HEAD_DROP lower than the other women's on the same neck: her hair is up and her neck shows, so a
# shorter neck keeps her proportions; every piece of the head is built from DC and PIVOT, so all of it moves together)
const HEAD_DROP := 0.014
const DC := Vector3(0.0, 2.1015 - HEAD_DROP, 0.014)
const DR := Vector3(0.114, 0.164, 0.147)   # (the Saint's skull: glass_saint_head.gd)
# The neck (not grown): the same as tall_figure.gd's NECK (the body's torso is fitted round it).
const NECK := [[1.84, 0.083], [1.9, 0.078], [1.918, 0.0665], [1.95, 0.0635], [2.04, 0.063]]
const GROW := 1.05
const PIVOT := Vector3(0.0, 2.4 - HEAD_DROP, 0.014)
const HEAD_C := PIVOT + (DC - PIVOT) * GROW
const HEAD_R := DR * GROW


static func grow(p: Vector3) -> Vector3:
	return PIVOT + (p - PIVOT) * GROW


# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#b86f78",
	"hair": "#382940", "hair_dark": "#0c080e", "hair_light": "#7a6890",
	"eyes": "#e3a232", "eyes_ring": "#7a3410", "amber": "#ffd77a",
	"brows": "#1a0f16", "lashes": "#0b0508", "lids": "#5e2346",
	"lips": "#a3263c", "lips_dark": "#5a1024", "blush": "#d24a50",
	"frame": "#16111a", "gold": "#e0b75e", "gem": "#e0203a",
	"plastic": "#1c1b21", "cushion": "#34313a", "led": "#ff2a2a",
	"pencil": "#f2c230", "eraser": "#f08a9a", "ferrule": "#c9ccd2", "wood": "#e8c08a", "graphite": "#3a3a40",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0      # COLOR.a 1 the head (grown), 0.9 an ear (grown), 0.5 the neck (model space)
const P_HAIR := 1.0      # the smooth shell over her head
const P_BUN := 2.0       # the coiled bun (UV.x round the rope, UV.y along it)
const P_FRAME := 3.0     # the glasses' frames (COLOR.a 1 a rim, 0.6 the bridge and temples)
const P_GOLD := 4.0      # gold: COLOR.a 0.2 the chain (model space), 0.8 a hinge, 1 a rhinestone (red)
const P_SET := 5.0       # the headset: COLOR.a 1 the band, 0.8 the cup, 0.6 the cushion, 0.4 the boom, 0.25 the mic
const P_PENCIL := 6.0    # the pencil: UV2.x how far along it (design units)

const EYE := Vector2(0.0398, 0.0056)    # an eye's middle from DC (x out from the nose)
const EYE_W := 0.0258                    # an eye's half width
const LID := 0.0066                      # how high the upper lid rises over the eye's middle (half-lowered: bored)
const NOSE_Y := -0.0308
const MOUTH_Y := -0.0575
const MOUTH_W := 0.0212
const SMILE := 0.0010                    # (barely any smile ...)
const SMIRK := 0.0029                    # (... but her left corner lifts: the deadpan half-smile)
const CHIN_Y := -0.1035
const CHIN_TIP := 0.6
const CHIN_FILL := 0.2
const CHIN_LO := -0.1105
const EAR := Vector3(0.1125, -0.008, -0.026)   # an ear's middle from DC (her left): top at her brows, lobe at her nose
# The bun: the direction from DC it sits (the back of her crown), and the coil's size.
const BUN_D := Vector3(0.0, 0.96, -0.26)
const BUN_R := 0.046

# The hairline: its height (from DC) by the SIGNED angle round the head (0 the front, + her left, +-PI the back), one
# smooth curve (K.curve, the same in the shader's `hairline`). A small widow's peak; drawn up over the temples, in
# front of each ear down to a short point, over the top of the ear and down behind it to the nape (her hair is up, so
# the ears and the nape show). A row past each end of +-PI keeps the curve smooth across the back.
const HAIRLINE := [[-4.08, -0.084], [-3.1416, -0.09], [-2.7, -0.074], [-2.35, -0.03], [-2.05, 0.018], [-1.85, 0.03],
		[-1.6, 0.012], [-1.4, -0.005], [-1.2, 0.01], [-0.95, 0.032], [-0.65, 0.057], [-0.35, 0.073], [0.0, 0.0785],
		[0.35, 0.073], [0.65, 0.057], [0.95, 0.032], [1.2, 0.01], [1.4, -0.005], [1.6, 0.012], [1.85, 0.03],
		[2.05, 0.018], [2.35, -0.03], [2.7, -0.074], [3.1416, -0.09], [4.08, -0.084]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var _r := role
	var one := material(false, palette)
	var two := material(true, palette)
	K.put(sk, "RecepHead_Skin", _skin_mesh(), one)
	K.put(sk, "RecepHead_Neck", _neck_mesh(), material(false, palette, true))
	K.put(sk, "RecepHead_Hair", _hair_mesh(), one)
	K.put(sk, "RecepHead_Gear", _gear_mesh(), two)
	var lens := K.put(sk, "RecepHead_Lenses", _lens_mesh(), lens_material())
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for m in [_skin_mesh(), _neck_mesh(), _hair_mesh()]:
		for p: Vector3 in (m as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache["hull"] = out
	return out


# The top of her hair (model space).
static func crown_point() -> Vector3:
	return grow(_over(Vector3(0.0, 1.0, 0.0), 0.006))


# Where her horns grow (model space): for each side [root (sunk into the hair), the way the horn leaves it].
const HORN_D := Vector3(0.5, 0.8, 0.33)
static func horn_roots() -> Array:
	var out := []
	for s: float in [-1.0, 1.0]:
		var d := Vector3(HORN_D.x * s, HORN_D.y, HORN_D.z).normalized()
		var root := grow(_over(d, -0.004))
		var out_d := (d + Vector3(0.12 * s, 0.35, -0.05)).normalized()
		out.append([root, out_d])
	return out


# ---------------- normals (as the other heads: no normal may blend to zero across a triangle) ----------------

static func _renormal(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var own := PackedVector3Array()
	own.resize(v.size())
	for t in idx.size() / 3:
		var a := idx[t * 3]
		var b := idx[t * 3 + 1]
		var c := idx[t * 3 + 2]
		var fn := (v[c] - v[a]).cross(v[b] - v[a])
		own[a] += fn
		own[b] += fn
		own[c] += fn
	for i in v.size():
		var o := own[i]
		if o.length_squared() > 1e-24:
			o = o.normalized()
			if n[i].dot(o) < 0.3:
				n[i] = o
	for pass_i in 6:
		var fixed := 0
		for t in idx.size() / 3:
			var a := idx[t * 3]
			var b := idx[t * 3 + 1]
			var c := idx[t * 3 + 2]
			if _hull_min(n[a], n[b], n[c]) > 0.3:
				continue
			var fn := (v[c] - v[a]).cross(v[b] - v[a])
			if fn.length_squared() < 1e-24:
				continue
			fn = fn.normalized()
			for i in [a, b, c]:
				n[i] = (n[i] + fn * 2.0).normalized()
			fixed += 1
		if fixed == 0:
			break
	arr[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


static func _hull_min(a: Vector3, b: Vector3, c: Vector3) -> float:
	var best := 1e9
	for i in 9:
		for j in 9 - i:
			var u := i / 8.0
			var w := j / 8.0
			best = minf(best, (a * (1.0 - u - w) + b * u + c * w).length())
	return best


# ---------------- shapes ----------------

static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


# The line between her lips: nearly level, only her left corner lifting (the shader's smile_y is the same).
static func smile_y(x: float) -> float:
	var m := clampf(x / MOUTH_W, -1.3, 1.3)
	return MOUTH_Y + SMILE * m * m + SMIRK * smoothstep(0.15, 1.15, m) * m


# The cupid's bow: the upper lip's edge rises to a peak either side of the middle, dipping between them.
static func bow(x: float) -> float:
	var ax := absf(x)
	return 0.0012 * exp(-pow((ax - 0.0048) / 0.0036, 2.0)) - 0.0005 * exp(-pow(x / 0.0018, 2.0))


static func _shell(b, c: Vector3, lat: int, lon: int, surf: Callable, front := 1.5) -> void:
	var rows := []
	var dens := func(th: float) -> float: return 1.0 + 2.4 * smoothstep(0.2, 0.42, th) * smoothstep(2.1, 1.8, th)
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
			row.append(c + surf.call(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, true)


# The head's surface the way `d` points (from DC), reshaped below the cheeks by a real lower jaw (JAW). The skull, cheeks,
# jaw and chin are the Stained-glass Saint's (glass_saint_head.gd, the cleanest women's head), unchanged; only her own
# features (lids, smirk, lips) differ in _head_r0's face block.
static func _head_r(d: Vector3) -> Vector3:
	return JS.sculpt(_head_r0(d), JAW)


# Her lower jaw (the Saint's): about 125 degrees under each ear, a soft round chin a little behind her lower lip.
const JAW := {
	"gon": Vector2(-0.012, -0.0695), "con": Vector2(-0.0244, -0.0245),
	"chin": Vector3(0.0, -0.0925, 0.1045), "chin_r": Vector3(0.0245, 0.018, 0.019),
	"gw": 0.066, "cw": 0.023, "cheek_w": 0.11, "cheek_h": 0.052, "k": 0.016, "kc": 0.018, "ko": 0.02,
	"top": -0.015, "back": -0.06,
}


static func _head_r0(d: Vector3) -> Vector3:
	var p := Vector3(d.x * DR.x, d.y * DR.y * (0.835 if d.y < 0.0 else 0.955), d.z * DR.z)
	var front := smoothstep(-0.3, 0.7, d.z)
	var back := smoothstep(0.1, -0.7, d.z)
	var sq := absf(d.x) * absf(d.z) * 4.0
	p.x *= 1.0 + 0.05 * sq * smoothstep(-0.3, 0.2, d.y) - 0.04 * smoothstep(0.6, 0.95, absf(d.x)) * smoothstep(-0.2, 0.5, d.y)
	p.x *= 1.0 - 0.07 * smoothstep(0.0, 0.75, d.y)
	p.z *= 1.0 + 0.07 * back * exp(-pow((d.y - 0.12) / 0.45, 2.0))
	p.z *= 1.0 - 0.2 * back * smoothstep(-0.25, -0.85, d.y)
	p.z *= 1.0 - 0.025 * front * smoothstep(0.3, 0.8, d.y)
	p.x *= 1.0 - 0.05 * exp(-pow((absf(d.x) - 0.72) / 0.18, 2.0) - pow((d.y - 0.3) / 0.22, 2.0)) * smoothstep(-0.1, 0.4, d.z)
	# the jaw: from high, full cheekbones, tapering a little faster below them into the soft chin
	var low := clampf(-d.y / 0.95, 0.0, 1.0)
	var nar := pow(smoothstep(0.03, 1.0, low), 1.1)
	p.x *= 1.0 - 0.5 * nar * (0.55 + 0.45 * front)
	p.x *= 1.0 - 0.07 * smoothstep(0.08, 0.42, low) * (0.55 + 0.45 * front)
	p.z *= 1.0 - 0.08 * pow(low, 2.0) * front
	var lift_u := smoothstep(0.66, -0.2, d.z) * (1.0 - 0.55 * smoothstep(0.4, 0.8, absf(d.x)) * smoothstep(-0.15, 0.2, d.z))
	p.y *= 1.0 - 0.5 * lift_u * smoothstep(-0.2, -0.8, d.y)
	var jaw := exp(-pow((d.y + 0.6) / 0.26, 2.0)) * exp(-pow((d.z - 0.15) / 0.45, 2.0))
	p.x += 0.001 * signf(d.x) * jaw * smoothstep(0.2, 0.6, absf(d.x))
	# the soft U chin (wider only: the chin stays as low and the features keep their places; not under the ears)
	var tip := CHIN_TIP * (1.0 - smoothstep(CHIN_LO, CHIN_LO + 0.07, p.y)) * smoothstep(0.25, 0.65, d.z)
	p.x *= 1.0 + tip + CHIN_FILL * (1.0 - smoothstep(CHIN_LO, -0.01, p.y)) * smoothstep(-0.3, 0.35, d.z)
	if d.z > 0.0:
		p.z *= 1.0 - 0.07 * smoothstep(0.35, 0.95, absf(d.x))
		var f := smoothstep(0.25, 0.75, d.z)
		var x := p.x
		var y := p.y
		var ax := absf(x)
		var z := 0.0
		# the nose: a straight, refined bridge from between the eyes to a softly rounded tip; slim wings
		var nb := smoothstep(0.022, 0.004, y) * smoothstep(NOSE_Y - 0.004, NOSE_Y + 0.008, y)
		var rise := clampf((0.012 - y) / (0.012 - NOSE_Y), 0.0, 1.0)
		z += (0.0018 + 0.0088 * pow(rise, 1.1)) * exp(-pow(x / (0.0062 + 0.0018 * rise), 2.0)) * nb
		z += 0.0076 * g2(x, y - NOSE_Y - 0.0006, 0.0072, 0.0064)
		z += 0.0036 * (g2(x - 0.0096, y - NOSE_Y + 0.0034, 0.005, 0.0048) + g2(x + 0.0096, y - NOSE_Y + 0.0034, 0.005, 0.0048))
		z -= 0.0018 * g2(x, y - NOSE_Y + 0.0098, 0.011, 0.0028)
		# the philtrum: two soft ridges from under the nose to the bow's peaks
		var ph := smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.013, y) * smoothstep(MOUTH_Y + 0.004, MOUTH_Y + 0.009, y)
		z += 0.0009 * exp(-pow((ax - 0.0038) / 0.0017, 2.0)) * ph - 0.0005 * exp(-pow(x / 0.002, 2.0)) * ph
		# full lips: the upper one with its bow, the lower one fuller; the line between them; a soft fold under
		var my := smile_y(x)
		var bw := bow(x)
		z += 0.0040 * exp(-pow((y - my - 0.0034 - bw * 0.7) / 0.0030, 2.0)) * exp(-pow(x / 0.0182, 4.0))
		z += 0.0064 * exp(-pow((y - my + 0.0062) / 0.0042, 2.0)) * exp(-pow(x / 0.0166, 4.0))
		z -= 0.0009 * exp(-pow((y - my) / 0.0011, 2.0)) * (1.0 - smoothstep(0.85, 1.1, ax / MOUTH_W))
		z -= 0.0022 * g2(x, y - my + 0.0184, 0.014, 0.0036)
		# (the smirk lifts her left cheek a little at the corner; the right one stays put)
		z += (0.0016 if x > 0.0 else 0.0004) * g2(ax - MOUTH_W - 0.0045, y - smile_y(MOUTH_W * signf(x)) - 0.0065, 0.007, 0.008)
		# the chin: a broad soft round
		z += 0.0082 * g2(x, y - CHIN_Y, 0.026, 0.018)
		z += 0.0045 * g2(x, y + 0.075, 0.04, 0.038)
		# the eyes: a gentle brow ridge over shallow sockets, the eyeballs rounding the lids out (her heavy upper lids
		# a little fuller)
		z -= 0.0088 * g2(ax - EYE.x, y - EYE.y, 0.026, 0.017)
		z += 0.0058 * g2(ax - EYE.x, y - EYE.y, 0.0175, 0.0112)
		z += 0.0012 * g2(ax - EYE.x, y - EYE.y - 0.0085, 0.016, 0.0045)
		z += 0.0036 * g2(ax - EYE.x * 0.92, y - EYE.y - 0.031, 0.034, 0.009)
		z -= 0.0016 * g2(x, y - EYE.y - 0.004, 0.011, 0.012)
		# high, full cheekbones; a soft plane under them toward the jaw
		z += 0.0046 * g2(ax - 0.060, y + 0.009, 0.024, 0.0135)
		z += 0.0034 * g2(ax - 0.078, y + 0.006, 0.016, 0.013)
		z += 0.0026 * g2(ax - 0.046, y + 0.027, 0.019, 0.015)
		p.x += 0.0032 * signf(x) * g2(ax - 0.075, y + 0.004, 0.026, 0.024)
		z -= 0.0012 * g2(ax - 0.068, y + 0.054, 0.024, 0.022)
		# (the face wraps back toward the sides: a rounder front, the eyes and cheeks turning away from the nose)
		z -= 0.0025 * pow(smoothstep(0.02, 0.1, ax), 1.3) * smoothstep(0.07, 0.0, y) * smoothstep(-0.12, -0.05, y)
		p.z += z * f
	return p


# The hair over her head is one smooth surface, so this line IS its front edge; the shader draws the strands to it.
static func _hairline(p: Vector3) -> float:
	return K.curve(HAIRLINE, atan2(p.x, p.z))


# The hair's surface: sleek, drawn tight back to the bun (a little fuller over the crown and where it gathers).
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_r(d)
	var line := _hairline(p)
	var m := smoothstep(line - 0.008, line + 0.008, p.y + 0.0081)
	var vol := 0.0045 + 0.0035 * smoothstep(-0.3, 0.9, d.y)
	# a little height: swept up off her forehead and lifted over the crown, in front of the bun
	vol += 0.008 * smoothstep(0.2, 0.75, d.y) * smoothstep(-0.2, 0.4, d.z)
	vol += 0.004 * smoothstep(0.45, 0.95, d.dot(BUN_D.normalized()))
	# (the sides smoothed flat back over her ears)
	vol -= 0.0035 * smoothstep(0.55, 0.95, absf(d.x)) * smoothstep(0.45, -0.2, d.y)
	vol *= lerpf(0.15, 1.0, smoothstep(line, line + 0.025, p.y))
	return p + d * lerpf(-0.012, vol, m)


static func _cap(b, lat: int, lon: int) -> void:
	var rows := []
	for i in lat + 1:
		rows.append([])
	for j in lon:
		var ph := TAU * j / lon
		var dir := Vector3(sin(ph), 0, cos(ph))
		var line := K.curve(HAIRLINE, ph if ph <= PI else ph - TAU)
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
			var d := dir * cos(e) + Vector3.UP * sin(e)
			rows[i].append(DC + _cap_r(d))
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)


static func _over(q: Vector3, lift: float) -> Vector3:
	var d := q.normalized()
	var a := _head_r(d)
	var c := _cap_r(d)
	return DC + (a if a.length() > c.length() else c) + d * lift


static func _slerp(a: Vector3, b: Vector3, t: float) -> Vector3:
	var an := a.normalized()
	var bn := b.normalized()
	var th := acos(clampf(an.dot(bn), -1.0, 1.0))
	if th < 1e-4:
		return an.lerp(bn, t).normalized()
	return (an * sin((1.0 - t) * th) + bn * sin(t * th)) / sin(th)


# The face's surface at (x, y) from DC (its front, z from DC), by walking the direction until it lands there.
static func _face_z(x: float, y: float) -> float:
	var d := Vector3(x / DR.x, y / (DR.y * 0.9), 0.8)
	d.z = sqrt(maxf(1.0 - d.x * d.x - d.y * d.y, 0.05))
	d = d.normalized()
	var p := _head_r(d)
	for k in 14:
		d += Vector3((x - p.x) / DR.x, (y - p.y) / (DR.y * 0.9), 0.0)
		d.z = sqrt(maxf(1.0 - d.x * d.x - d.y * d.y, 0.05))
		d = d.normalized()
		p = _head_r(d)
	return p.z


# ---------------- the head: skin, ears and neck ----------------

static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_SKIN)
	_shell(b, DC, 44, 56, _head_r, 1.6)
	b.paint(Color(1, 1, 1, 0.9), P_SKIN)
	for s: float in [-1.0, 1.0]:
		b.group()
		_ear(b, s)
	_grow(b, 0)
	_cache["skin"] = _renormal(b.commit())
	return _cache["skin"]


# The neck: its own mesh, drawn with the head's shader but taking no shadows (its shade under the jaw painted in the
# shader instead): the jaw's shadow falling across it filtered into a grey dither, a mesh pattern on the skin.
static func _neck_mesh() -> ArrayMesh:
	if _cache.has("neck"):
		return _cache["neck"]
	var b := K.Bag.new()
	b.use(["chest", "head"])
	# (the neck: not grown, COLOR.a 0.5 so the shader knows; rings close together, so where the body's sheath slips
	# inside it the line between them is a smooth curve)
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	var rings := []
	# (from just above her collar: below it the body's sheath is skin enough, and nothing pokes through the collar)
	for i in 21:
		var t := lerpf(0.33, 1.0, float(i) / 20.0)
		var y := lerpf(1.84, 2.04, t)
		var r := K.curve(NECK, y) * (1.0 - 0.07 * smoothstep(1.96, 2.0, y))   # (slimmer above the body's sheath)
		# (from where the body's sheath comes near it the neck stands a clear 1.6 mm outside the sheath, eased in so
		# the two never run level: nearly level, they flickered through each other as a grey mesh)
		r = lerpf(r, maxf(r, F.neck_base_r(y) if y < 1.975 else 0.0) + 0.0016, smoothstep(1.9, 1.925, y))
		var ring := []
		for j in 24:
			var a := TAU * j / 24.0
			ring.append(Vector3(cos(a) * r, y, sin(a) * r * 1.05 - 0.006 + 0.012 * t))
		rings.append(ring)
	b.tube(rings, false)
	_cache["neck"] = _renormal(b.commit())
	return _cache["neck"]


static func _grow(b, from: int) -> void:
	for i in range(from, b.v.size()):
		b.v[i] = grow(b.v[i])


# An ear (they show: her hair is up): turned out and a little forward, the top leaning back and drawn up to a small
# demon's point; a rolled rim, a soft bowl inside it, a round lobe.
static func _ear(b, s: float) -> void:
	var c := DC + EAR * Vector3(s, 1, 1)
	var out := Vector3(s, -0.1, 0.3).normalized()   # (the top leaning in to the head: close-set, not flared)
	var up := Vector3(0.0, 1.0, -0.26).normalized()
	up = (up - out * up.dot(out)).normalized()
	var fwd := out.cross(up) * s
	b.blob(c, 10, 14, func(d: Vector3) -> Vector3:
		var u := d.x * s          # out
		var v := d.y              # up
		var w := d.z              # forward
		var lobe := lerpf(0.74, 1.0, smoothstep(-0.9, 0.1, v))
		var rr := v * v + w * w
		var bowl := 0.0052 * maxf(0.0, 1.0 - rr / 0.5) if u > 0.0 else 0.0
		var rim := 0.0012 * exp(-pow((rr - 0.75) / 0.12, 2.0)) if u > 0.0 else 0.0
		# (the point: the top drawn up and back, narrowing)
		var tip := pow(smoothstep(0.25, 1.0, v), 1.6)
		var narrow := 1.0 - 0.55 * tip
		return out * (u * 0.0112 - bowl + rim + 0.003) + up * (v * 0.027 + 0.011 * tip) + fwd * (w * 0.0165 * lobe * narrow - 0.006 * tip))


# ---------------- the hair over her head (design space, grown): the shell, the bun, the pencil ----------------

static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0, 0, 0, 0), P_HAIR)
	_cap(b, 24, 112)
	b.group()
	_bun(b)
	b.group()
	_pencil(b)
	_grow(b, 0)
	_cache["hair"] = _renormal(b.commit())
	return _cache["hair"]


# The bun's frame (design space): its base on the hair (centre), the way it faces (n), and two ways across it.
static func _bun_frame() -> Array:
	var n := BUN_D.normalized()
	var base := _over(n, 0.0)
	var e1 := Vector3.RIGHT
	var e2 := n.cross(e1).normalized()
	e1 = e2.cross(n).normalized()
	return [base, n, e1, e2]


# A tidy coil: one thick rope of hair wound inward two and a half times, rising into a low dome; its outer end tucked
# into the hair over her head, its inner end rounded off on top.
static func _bun(b) -> void:
	var fr := _bun_frame()
	var base: Vector3 = fr[0]
	var n: Vector3 = fr[1]
	var e1: Vector3 = fr[2]
	var e2: Vector3 = fr[3]
	var turns := 2.4
	var cnt := 96
	var path := []
	var radii := []
	for i in cnt + 1:
		var t := float(i) / cnt
		var a := TAU * turns * t + 0.6
		var R := lerpf(BUN_R, 0.004, pow(t, 0.85))
		var h := lerpf(-0.012, 0.004, smoothstep(0.0, 0.08, t)) + 0.027 * sin(PI * 0.5 * smoothstep(0.0, 1.0, t))
		path.append(base + (e1 * cos(a) + e2 * sin(a)) * R + n * h)
		radii.append(lerpf(0.0185, 0.012, t) * (1.0 - 0.75 * pow(smoothstep(0.9, 1.0, t), 2.0)) * lerpf(0.75, 1.0, smoothstep(0.0, 0.06, t)))
	b.paint(Color(0, 0, 0, 1), P_BUN)
	var sides := 12
	var fr2: Array = K.frames(path, n)
	var rings := []
	for i in path.size():
		var ring := []
		for j in sides:
			var an := TAU * j / sides
			var q: Vector2 = Vector2(cos(an), sin(an) * 0.86) * float(radii[i])
			ring.append((path[i] as Vector3) + (fr2[i][0] as Vector3) * q.x + (fr2[i][1] as Vector3) * q.y)
		rings.append(ring)
	b.tube(rings, true)


# The pencil through the bun: hexagonal, yellow, a pink eraser in a silver ferrule at one end, sharpened at the other.
const PENCIL_LEN := 0.17
static func _pencil_axis() -> Array:
	var fr := _bun_frame()
	var base: Vector3 = fr[0]
	var n: Vector3 = fr[1]
	var e1: Vector3 = fr[2]
	var e2: Vector3 = fr[3]
	var c := base + n * 0.021 + e2 * 0.004
	var dir := (e1 * 0.9 + e2 * 0.42 + n * 0.1).normalized()
	return [c - dir * PENCIL_LEN * 0.42, dir]


static func _pencil(b) -> void:
	var ax := _pencil_axis()
	var a0: Vector3 = ax[0]
	var dir: Vector3 = ax[1]
	var up := dir.cross(Vector3.FORWARD).normalized()
	var side := dir.cross(up).normalized()
	var r := 0.0052
	# [distance along, radius share]: the eraser's rounded end, the ferrule, the body, the cone, the lead's tip
	var prof := [[0.0, 0.0], [0.002, 0.55], [0.005, 0.85], [0.013, 0.9], [0.0135, 1.06], [0.024, 1.06], [0.0245, 1.0],
			[PENCIL_LEN - 0.026, 1.0], [PENCIL_LEN - 0.006, 0.3], [PENCIL_LEN - 0.0055, 0.26], [PENCIL_LEN, 0.0]]
	b.paint(Color(1, 1, 1, 1), P_PENCIL)
	var rings := []
	var u2 := []
	for e: Array in prof:
		var ring := []
		for j in 6:
			var an := TAU * j / 6.0
			ring.append(a0 + dir * float(e[0]) + (up * cos(an) + side * sin(an)) * r * maxf(float(e[1]), 0.02))
		rings.append(ring)
		u2.append(Vector2(float(e[0]), 0.0))
	b.tube(rings, false, u2)


# ---------------- the glasses and the headset (design space, grown); the chain (model space) ----------------

# A lens's rim, t 0..1 round it from its outer side, up over the top: Vector2 in the face plane from DC (x her left).
# Cat-eye: an oval swept up into a point at its outer top corner, the top edge nearly straight, the bottom rounder.
const LENS_C := Vector2(0.0408, 0.0046)
const LENS_A := 0.0262
const LENS_B := 0.0172
static func _rim(s: float, t: float) -> Vector2:
	var th := TAU * t
	var e := 1.0 / sqrt(pow(cos(th) / LENS_A, 2.0) + pow(sin(th) / LENS_B, 2.0))
	var wing := 0.5 * exp(-pow((th - 0.6) / 0.33, 2.0))
	var flat := -0.07 * exp(-pow((th - 2.05) / 0.45, 2.0))
	var lo := -0.06 * exp(-pow((th - 4.9) / 0.6, 2.0))
	var r := e * (1.0 + wing + flat + lo)
	return Vector2((LENS_C.x + cos(th) * r) * s, LENS_C.y + sin(th) * r + 0.0018 * wing)


# The frames' plane: z (from DC) at x across the face, curving back toward the temples; Z0 fitted so the frames clear
# her brows, lids, cheeks and nose everywhere inside them.
const FRAME_K := 2.6
static func _frame_z(x: float) -> float:
	if not _cache.has("frame_z0"):
		var z0 := -INF
		for s: float in [-1.0, 1.0]:
			for i in 36:
				var p := _rim(s, float(i) / 36.0)
				z0 = maxf(z0, _face_z(p.x, p.y) + 0.0075 + FRAME_K * p.x * p.x)
				for k in [0.35, 0.7]:
					var q := Vector2(LENS_C.x * s, LENS_C.y).lerp(p, k)
					z0 = maxf(z0, _face_z(q.x, q.y) + 0.0075 + FRAME_K * q.x * q.x)
		z0 = maxf(z0, _face_z(0.0, 0.006) + 0.006)
		_cache["frame_z0"] = z0
	return float(_cache["frame_z0"]) - FRAME_K * x * x


static func _rim3(s: float, t: float, dz := 0.0) -> Vector3:
	var p := _rim(s, t)
	return DC + Vector3(p.x, p.y, _frame_z(p.x) + dz)


static func _gear_mesh() -> ArrayMesh:
	if _cache.has("gear"):
		return _cache["gear"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	_glasses(b)
	_headset(b)
	_grow(b, 0)
	var grown := b.v.size()
	_chain(b)
	var _g := grown
	_cache["gear"] = b.commit()
	return _cache["gear"]


static func _glasses(b) -> void:
	var nseg := 64
	for s: float in [-1.0, 1.0]:
		# the rim: a flattened tube round the lens, broad across the top (thickest at the swept-up point), slim below
		b.group()
		b.paint(Color(1, 1, 1, 1), P_FRAME)
		var rings := []
		for i in nseg:
			var t := float(i) / nseg
			var p := _rim3(s, t)
			var pa := _rim3(s, t - 0.004)
			var pb := _rim3(s, t + 0.004)
			var tg := (pb - pa).normalized()
			var nz := Vector3(2.0 * FRAME_K * (p.x - DC.x), 0.0, 1.0).normalized()
			var nr := tg.cross(nz).normalized()
			var cen := DC + Vector3(LENS_C.x * s, LENS_C.y, _frame_z(LENS_C.x * s))
			if nr.dot(p - cen) < 0.0:
				nr = -nr
			var th := TAU * t
			var top := smoothstep(-0.1, 0.8, sin(th))
			var wing := exp(-pow((th - 0.6) / 0.42, 2.0))
			var wr := 0.0022 + 0.0018 * top + 0.0016 * wing
			var dz := 0.0021 + 0.0005 * top
			var ring := []
			for j in 10:
				var an := TAU * j / 10.0
				# (the rim's inner edge where the lens sits; it bulges outward)
				var off := cos(an) * wr + wr * 0.45
				ring.append(p + nr * off + nz * sin(an) * dz)
			rings.append(ring)
		rings.append(rings[0])
		b.tube(rings, false)
		# a red rhinestone on each swept-up point
		b.group()
		b.paint(Color(1, 1, 1, 1.0), P_GOLD)
		var tip_t := 0.6 / TAU
		var gp := _rim3(s, tip_t, 0.0024)
		var gn := Vector3(2.0 * FRAME_K * (gp.x - DC.x), 0.0, 1.0).normalized()
		var gx := Vector3(1, 0, 0) - gn * gn.x
		gx = gx.normalized()
		var gy := gn.cross(gx).normalized()
		var gr := 0.0026
		var cnt := 6
		var tipp := gp + gn * 0.0022
		for k in cnt:
			var a0 := TAU * k / cnt
			var a1 := TAU * (k + 1) / cnt
			var q0 := gp + (gx * cos(a0) + gy * sin(a0)) * gr
			var q1 := gp + (gx * cos(a1) + gy * sin(a1)) * gr
			b.group()
			b.tri(b.add(q0), b.add(q1), b.add(tipp), gn + (q0 + q1 - gp * 2.0).normalized())
		# the hinge and the temple: from the outer side of the rim straight back along her head, over the root of her
		# ear (tucked in behind it) and down a little behind it
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_FRAME)
		var h0 := _rim3(s, 0.035)
		var hinge := h0 + Vector3(0.0028 * s, 0.0, -0.004)
		var temple := [h0 + Vector3(-0.001 * s, 0.0, 0.0), hinge]
		var dirs := [Vector3(0.94 * s, 0.11, 0.05), Vector3(0.97 * s, 0.1, -0.18), Vector3(0.96 * s, 0.09, -0.3),
				Vector3(0.9 * s, 0.04, -0.44), Vector3(0.8 * s, -0.08, -0.58)]
		var lifts := [0.0045, 0.0032, 0.0022, 0.0018, 0.0016]
		for k in dirs.size():
			temple.append(_over(dirs[k], lifts[k]))
		var path := K.spline(temple, 24)
		var pc := path.size()
		b.sweep(path, Vector3.UP, 6, func(i: int, j: int) -> Vector2:
			var t := float(i) / (pc - 1)
			var an := TAU * j / 6.0
			var hgt := lerpf(0.0034, 0.0019, smoothstep(0.0, 0.3, t))
			return Vector2(cos(an) * 0.0012, sin(an) * hgt), true)
		# the hinge: a little gold rivet
		b.group()
		b.paint(Color(1, 1, 1, 0.8), P_GOLD)
		var hn := Vector3(s, 0.0, 0.2).normalized()
		b.blob(hinge + hn * 0.0012, 4, 8, func(d: Vector3) -> Vector3: return d * 0.0016)
	# the bridge: a slim arch over her nose from one rim's inner top to the other's
	b.group()
	b.paint(Color(1, 1, 1, 0.6), P_FRAME)
	var bl := _rim3(-1.0, 0.36)
	var br := _rim3(1.0, 0.36)
	var mid := DC + Vector3(0.0, maxf(bl.y, br.y) - DC.y + 0.0035, _frame_z(0.0) + 0.0015)
	var bpath := K.spline([bl, (bl + mid) * 0.5 + Vector3(0, 0.0015, 0.0005), mid, (br + mid) * 0.5 + Vector3(0, 0.0015, 0.0005), br], 12)
	b.round_tube(bpath, Vector3.FORWARD, 6, func(_t: float) -> float: return 0.0016, true)


# The temple's end behind each ear (model space, grown): where the chain hangs from.
static func _temple_end(s: float) -> Vector3:
	return grow(_over(Vector3(0.8 * s, -0.08, -0.58), 0.0016))


# The headset: a slim band over her hair from ear to ear (tilted back, behind her horns and in front of her bun); on her
# right a round ear cup over the ear, its cushion against it, a red light on its side; on her left a small pad above the
# ear; a thin boom from the cup's front curving along her cheek to the corner of her mouth, a foam ball on its end.
const BAND_TILT := -0.19
static func _band_dir(ph: float) -> Vector3:
	return Vector3(sin(ph), cos(ph) * cos(BAND_TILT), -cos(ph) * sin(BAND_TILT))


const CUP_C := Vector3(-0.136, -0.005, -0.027)   # the cup's middle (from DC): outside her right ear
const CUP_R := 0.0235


static func _headset(b) -> void:
	# the band
	b.group()
	b.paint(Color(1, 1, 1, 1.0), P_SET)
	var rows := []
	var n := 40
	var ph0 := -1.22
	var ph1 := 1.16
	for i in n + 1:
		var ph := lerpf(ph0, ph1, float(i) / n)
		var d := _band_dir(ph)
		var c := _over(d, 0.0042)
		var across := _band_dir(ph).cross(Vector3(cos(ph), -sin(ph) * cos(BAND_TILT), sin(ph) * sin(BAND_TILT))).normalized()
		var out := (c - DC).normalized()
		var ring := []
		for j in 10:
			var an := TAU * j / 10.0
			var w := 0.0058 * (1.0 if absf(ph) < 1.0 else lerpf(1.0, 0.75, smoothstep(1.0, 1.2, absf(ph))))
			ring.append(c + across * cos(an) * w + out * sin(an) * 0.0019)
		rows.append(ring)
	b.tube(rows, true)
	# its right end down into the top of the cup
	var top_r := _over(_band_dir(ph0), 0.0042)
	var cup_c := DC + CUP_C
	b.group()
	b.round_tube(K.spline([top_r, top_r.lerp(cup_c + Vector3(-0.004, CUP_R * 0.8, 0.0), 0.5) + Vector3(-0.003, 0, 0), cup_c + Vector3(-0.004, CUP_R * 0.85, 0.0)], 8),
			Vector3.FORWARD, 8, func(_t: float) -> float: return 0.0034, true)
	# the cup: a lathe round its axis (out from her head), the cushion against the ear on the inside
	var axn := Vector3(-1.0, 0.0, -0.12).normalized()
	var ux := axn.cross(Vector3.UP).normalized()
	var uy := ux.cross(axn).normalized()
	# [radius share, how far out along the axis, part alpha]
	var prof := [[0.0, 0.0145, 0.8], [0.55, 0.0142, 0.8], [0.85, 0.013, 0.8], [0.98, 0.0105, 0.8], [1.0, 0.007, 0.8],
			[0.97, 0.0035, 0.6], [0.93, 0.0, 0.6], [0.8, -0.003, 0.6], [0.6, -0.0035, 0.6], [0.0, -0.0035, 0.6]]
	var segs := 20
	for k in prof.size() - 1:
		b.group()
		var e0: Array = prof[k]
		var e1: Array = prof[k + 1]
		b.paint(Color(1, 1, 1, float(e0[2])), P_SET)
		var r0 := []
		var r1 := []
		for j in segs:
			var an := TAU * j / segs
			var dd := ux * cos(an) + uy * sin(an)
			r0.append(cup_c + dd * CUP_R * float(e0[0]) + axn * float(e0[1]))
			r1.append(cup_c + dd * CUP_R * float(e1[0]) + axn * float(e1[1]))
		var rings := [r0, r1]
		b.tube(rings, false)
	# the red "on call" light on the cup's side, toward her front
	b.group()
	b.paint(Color(1, 1, 1, 0.1), P_SET)
	var lc := cup_c + axn * 0.0128 + (ux * cos(-0.5) + uy * sin(-0.5)) * CUP_R * 0.62
	b.blob(lc, 4, 8, func(d: Vector3) -> Vector3: return d * 0.0024)
	# the left pad: a small rounded block resting on her head above the ear, the band's end in it
	var top_l := _over(_band_dir(ph1), 0.0042)
	b.group()
	b.paint(Color(1, 1, 1, 0.8), P_SET)
	var pn := (top_l - DC).normalized()
	b.blob(top_l - pn * 0.001, 5, 10, func(d: Vector3) -> Vector3:
		return Vector3(d.x * 0.0065, d.y * 0.012, d.z * 0.0095))
	# the boom: out of the cup's front edge, along her cheek (clear of it), to the corner of her mouth
	b.group()
	b.paint(Color(1, 1, 1, 0.4), P_SET)
	var b0 := cup_c + (ux * cos(-2.3) + uy * sin(-2.3)) * CUP_R * 0.75 + axn * 0.004
	var mouth := Vector3(-MOUTH_W - 0.012, smile_y(-MOUTH_W) - 0.0055, 0.0)
	mouth.z = _face_z(mouth.x, mouth.y) + 0.0125
	var bpts := [b0, b0 + Vector3(0.002, -0.006, 0.018), _over(Vector3(-0.86, -0.36, 0.36), 0.013), _over(Vector3(-0.6, -0.4, 0.69), 0.013),
			DC + mouth + Vector3(-0.006, 0.0005, -0.004), DC + mouth]
	var path := K.spline(bpts, 20)
	b.round_tube(path, Vector3.UP, 6, func(t: float) -> float: return lerpf(0.0021, 0.0016, t), true)
	# the mic: a foam ball
	b.group()
	b.paint(Color(1, 1, 1, 0.25), P_SET)
	b.blob(DC + mouth + Vector3(0.0015, 0.0, 0.0006), 6, 10, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.0058, d.y * 0.0052, d.z * 0.0052))


# The glasses' chain (model space): from behind one ear down beside her neck, round the back of it and up to the other.
static func _chain_weights(p: Vector3) -> Dictionary:
	var h := smoothstep(1.94, 2.03, p.y)
	return {"head": h, "chest": 1.0 - h} if h < 0.999 else {"head": 1.0}


static func _chain(b) -> void:
	b.use(_chain_weights)
	b.group()
	b.paint(Color(1, 1, 1, 0.2), P_GOLD)
	var pts := []
	for s: float in [-1.0, 1.0]:
		var e := _temple_end(s)
		var side := [e, e + Vector3(0.002 * s, -0.03, -0.006), Vector3(0.096 * s, 1.97, -0.03), Vector3(0.1 * s, 1.925, -0.05),
				Vector3(0.078 * s, 1.902, -0.088)]
		if s < 0.0:
			pts.append_array(side)
			pts.append(Vector3(0.0, 1.896, -0.104))
		else:
			side.reverse()
			pts.append_array(side)
	var path := K.spline(pts, 60)
	var u2 := []
	var acc := 0.0
	for i in path.size():
		if i > 0:
			acc += (path[i] as Vector3).distance_to(path[i - 1])
		u2.append(Vector2(acc, 0.0))
	var fr: Array = K.frames(path, Vector3.BACK)
	var rings := []
	for i in path.size():
		var ring := []
		for j in 5:
			var an := TAU * j / 5.0
			ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(an) + (fr[i][1] as Vector3) * sin(an)) * 0.0017)
		rings.append(ring)
	b.tube(rings, false, u2)


# The lenses: a faint tint with the sky's sheen across them (their own see-through material).
static func _lens_mesh() -> ArrayMesh:
	if _cache.has("lens"):
		return _cache["lens"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), 0.0)
	for s: float in [-1.0, 1.0]:
		b.group()
		var c := DC + Vector3(LENS_C.x * s, LENS_C.y, _frame_z(LENS_C.x * s) + 0.0004)
		var ci := b.add(c, Vector2(0.0, 0.0))
		var n := 48
		var ids := []
		for i in n:
			var t := float(i) / n
			var p := _rim3(s, t, -0.0002)
			ids.append(b.add(p, Vector2(p.x - DC.x, p.y - DC.y)))
		b.uv[ci] = Vector2(c.x - DC.x, c.y - DC.y)
		for i in n:
			b.tri(ci, ids[i], ids[(i + 1) % n], Vector3.BACK)
	_grow(b, 0)
	_cache["lens"] = b.commit()
	return _cache["lens"]


static func lens_material() -> ShaderMaterial:
	return K.material("recep_lens", LENS_SHADER, {})


const LENS_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;
void fragment() {
	vec3 n = normalize(NORMAL);
	float fres = pow(1.0 - clamp(abs(dot(n, normalize(VIEW))), 0.0, 1.0), 3.0);
	// a soft diagonal sheen across each lens (the office lights), stronger toward the edges
	float streak = exp(-pow((UV.x * 0.8 + UV.y * 1.6 - 0.032 * sign(UV.x)) / 0.006, 2.0));
	ALBEDO = vec3(0.85, 0.9, 1.0);
	ROUGHNESS = 0.05;
	SPECULAR = 0.9;
	ALPHA = clamp(0.06 + 0.35 * fres + 0.18 * streak, 0.0, 0.6);
	EMISSION = vec3(0.12, 0.13, 0.15) * streak;
}
"""


# ---------------- the material ----------------

static func material(two_sided: bool, palette := {}, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "",
			", shadows_disabled" if no_shadows else ""]
	return K.material("hell_receptionist_head" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + _code(), params)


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
	var fr := _bun_frame()
	var code := SHADER.replace("$DC", _v3(DC)).replace("$EYE", "vec2(%.5f, %.5f)" % [EYE.x, EYE.y]).replace("$WEYE", "%.5f" % EYE_W) \
			.replace("$LID", "%.5f" % LID).replace("$BUN_N", _v3(fr[1])).replace("$BUN_E1", _v3(fr[2])).replace("$BUN_E2", _v3(fr[3])) \
			.replace("$NOSE_Y", "%.4f" % NOSE_Y).replace("$MOUTH_Y", "%.4f" % MOUTH_Y).replace("$MOUTH_W", "%.4f" % MOUTH_W) \
			.replace("$SMILE", "%.4f" % SMILE).replace("$SMIRK", "%.4f" % SMIRK).replace("$CHIN_Y", "%.4f" % CHIN_Y) \
			.replace("$PIVOT", _v3(PIVOT)).replace("$GROW", "%.5f" % GROW).replace("$HL_N", str(HAIRLINE.size())) \
			.replace("$HL_A", ", ".join(ha)).replace("$HL_Y", ", ".join(hy)).replace("$PLEN", "%.4f" % PENCIL_LEN)
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 amber_col; uniform vec3 brows_col; uniform vec3 lashes_col;
uniform vec3 lids_col; uniform vec3 lips_col; uniform vec3 lips_dark_col; uniform vec3 blush_col;
uniform vec3 frame_col; uniform vec3 gold_col; uniform vec3 gem_col; uniform vec3 plastic_col; uniform vec3 cushion_col;
uniform vec3 led_col; uniform vec3 pencil_col; uniform vec3 eraser_col; uniform vec3 ferrule_col; uniform vec3 wood_col;
uniform vec3 graphite_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

const vec3 DC = $DC;
const vec2 EYE = $EYE;
const float EYE_W = $WEYE;
const float LID = $LID;
const float NOSE_Y = $NOSE_Y;
const float MOUTH_Y = $MOUTH_Y;
const float MOUTH_W = $MOUTH_W;
const float SMILE = $SMILE;
const float SMIRK = $SMIRK;
const float CHIN_Y = $CHIN_Y;
const vec3 PIVOT = $PIVOT;
const float GROW = $GROW;
const float HL_A[$HL_N] = float[$HL_N]($HL_A);
const float HL_Y[$HL_N] = float[$HL_N]($HL_Y);
const vec3 BUN_N = $BUN_N;
const vec3 BUN_E1 = $BUN_E1;
const vec3 BUN_E2 = $BUN_E2;
const float PLEN = $PLEN;

vec3 unit(vec3 v, vec3 fb) { float l2 = dot(v, v); return l2 > 1e-20 ? v * inversesqrt(l2) : fb; }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

void vertex() {
	part = CUSTOM0.w;
	// (the neck and the chain: built where they are, not grown)
	bool model_space = (part < 0.5 && COLOR.a < 0.75) || (part > 3.5 && part < 4.5 && COLOR.a < 0.5);
	rp = model_space ? CUSTOM0.xyz : PIVOT + (CUSTOM0.xyz - PIVOT) / GROW;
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
// (a soft-edged inside: fades over `s` as well as the pixel)
float soft_in(float d, float s) { float fw = max(fwidth(d), 1e-5) + s; return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
float gs(vec2 p, vec2 s) { vec2 q = p / s; return exp(-dot(q, q)); }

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

// The hairline's height at the signed angle az round the head: K.curve over HAIRLINE (cubic Hermite, each row's slope
// from its neighbours), the same smooth curve the hair's edge is built on.
float hairline(float az) {
	int i = 0;
	for (int k = 0; k < $HL_N - 2; k++) {
		if (az > HL_A[k + 1]) { i = k + 1; }
	}
	float x0 = HL_A[i];
	float x1 = HL_A[i + 1];
	float v0 = HL_Y[i];
	float v1 = HL_Y[i + 1];
	float h = x1 - x0;
	float m0 = i == 0 ? (v1 - v0) / h : (v1 - HL_Y[max(i - 1, 0)]) / (x1 - HL_A[max(i - 1, 0)]);
	float m1 = i + 2 >= $HL_N ? (v1 - v0) / h : (HL_Y[min(i + 2, $HL_N - 1)] - v0) / (HL_A[min(i + 2, $HL_N - 1)] - x0);
	float t = clamp((az - x0) / h, 0.0, 1.0);
	float t2 = t * t;
	float t3 = t2 * t;
	return (2.0 * t3 - 3.0 * t2 + 1.0) * v0 + (t3 - 2.0 * t2 + t) * h * m0 + (-2.0 * t3 + 3.0 * t2) * v1 + (t3 - t2) * h * m1;
}

float smile_y(float x) { float m = clamp(x / MOUTH_W, -1.3, 1.3); return MOUTH_Y + SMILE * m * m + SMIRK * smoothstep(0.15, 1.15, m) * m; }
float bow(float x) { float ax = abs(x); return 0.0012 * exp(-pw((ax - 0.0048) / 0.0036, 2.0)) - 0.0005 * exp(-pw(x / 0.0018, 2.0)); }

// The eye's axis rises toward the outer corner (a feline lift); t -1 at the inner corner .. 1 at the outer.
float tilt(float t) { return 0.0034 * t + 0.0002; }
// Heavy, half-lowered upper lids (bored), flat across the top; the lower lid a gentle curve.
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) + LID * pw(k, 0.55) * (1.0 - 0.12 * t); }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) - 0.0056 * pw(k, 0.78) * (1.0 + 0.1 * t); }
// The lid's crease above it, well above the lowered lid.
float crease_y(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) + 0.0104 + 0.0034 * pw(k, 0.7) + 0.0006 * t; }

// One eye: q from its middle, x toward the outer corner; side 1 her left.
vec4 eye(vec2 q, float side, out float wet, inout vec3 emit) {
	wet = 0.0;
	float W = EYE_W;
	float t = clamp(q.x / W, -1.0, 1.0);
	float up = lid_up(t);
	float lo = lid_lo(t);
	float din = max(max(q.y - up, lo - q.y), abs(q.x) - W);
	vec3 col = vec3(0.0);
	float cov = 0.0;
	if (din < 0.004) {
		// the white: warm, shaded toward the corners and under the heavy lid; a deep rosy inner corner
		vec3 white = vec3(0.92, 0.88, 0.84) * (1.0 - 0.22 * smoothstep(0.3, 1.0, abs(t)));
		white = mix(white, vec3(0.8, 0.45, 0.45), (1.0 - smoothstep(0.0, 0.0035, abs(q.x + W * 0.93) + abs(q.y - tilt(-1.0)) * 0.6)) * 0.8);
		// (she looks a touch to her left, sidelong: the irises shifted)
		vec2 ic = vec2(0.0016 * side, -0.0006);
		vec2 iq = (q - ic) / vec2(0.0136, 0.0138);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		// amber: deeper under the lid, a bright gold ring round the pupil fading out through fine streaks to a dark
		// limbal ring; the pupil a slim upright oval (a demon's)
		vec3 iris = mix(eyes_col * 1.05, eyes_ring_col * 1.3, smoothstep(-0.4, 1.0, iq.y) * 0.45);
		float streak = 0.5 + 0.5 * sin(ang * 33.0 + sin(ang * 5.0) * 2.0);
		float streak2 = n3(vec3(ang * 9.0, r * 6.0, 2.0));
		iris *= 0.8 + 0.26 * streak * smoothstep(0.32, 0.8, r) + 0.12 * streak2;
		float ring = (1.0 - smoothstep(0.3, 0.62, r)) * smoothstep(0.2, 0.3, r);
		iris = mix(iris, amber_col, ring * 0.55);
		iris = mix(iris, eyes_ring_col * 0.55, smoothstep(0.78, 0.98, r));
		float pup = length(iq / vec2(0.44, 1.0));
		iris = mix(iris, vec3(0.02, 0.01, 0.01), 1.0 - smoothstep(0.42, 0.5, pup));
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		// the heavy lid's warm shadow over the eye
		col *= mix(vec3(1.0), vec3(0.62, 0.48, 0.48), smoothstep(-0.0045, 0.0, q.y - up));
		// catchlights: one up toward the light, a small soft one low
		vec2 g1 = ic + vec2(-0.0032 * side, 0.0028);
		vec2 g2 = ic + vec2(0.0034 * side, -0.0036);
		float glint = inside(length(q - g1) - 0.0018);
		glint = max(glint, inside(length(q - g2) - 0.0007) * 0.6);
		col = mix(col, vec3(1.0), glint * in_iris);
		cov = inside(din);
		wet = cov * (1.0 - 0.85 * smoothstep(-0.0045, 0.0, q.y - up));
	}
	// the upper lash line: a crisp liner along the lowered lid, flicked out into a little wing past the outer corner
	float lw = mix(0.0022, 0.0042, smoothstep(-0.6, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.98, W * 1.03, abs(q.x)));
	{
		vec2 a = vec2(W * 0.8, lid_up(0.8) + 0.001);
		vec2 b = vec2(W + 0.0062, tilt(1.0) + 0.0056);
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		lash = max(lash, soft_in(seg_d(q, a, b) - mix(0.0015, 0.0002, hk), 0.0002));
	}
	// lashes: fine strokes curling up and out, longest at the outer corner
	for (int k = 0; k < 7; k++) {
		float tk = -0.1 + 0.17 * float(k);
		vec2 a = vec2(tk * W, lid_up(tk) + 0.0014);
		vec2 dir = normalize(vec2(0.45 + 0.75 * max(tk, 0.0), 1.0));
		float len = 0.0020 + 0.0018 * smoothstep(-0.1, 0.95, tk);
		vec2 b = a + dir * len;
		vec2 m = (a + b) * 0.5 + vec2(dir.y, -dir.x) * -0.0004;
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		float d = min(seg_d(q, a, m), seg_d(q, m, b));
		lash = max(lash, inside(d - mix(0.00055, 0.0001, hk)) * 0.95);
	}
	// the lower lash line: soft, on the outer two thirds
	float low_line = band(q.y - lo + 0.0004, 0.00045) * smoothstep(-0.5, 0.4, t) * (1.0 - smoothstep(W * 0.95, W * 1.02, abs(q.x))) * 0.6;
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	wet *= 1.0 - lash;
	col = mix(col, lashes_col * 1.5 + 0.06, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec, inout vec3 emit) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// soft contour: the sides of the face, under the cheekbones, the temples, along the jaw
	c *= 1.0 - 0.045 * smoothstep(0.06, 0.1, ax) * smoothstep(0.02, -0.08, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	c *= 1.0 - 0.04 * smoothstep(0.072, 0.1, ax) * smoothstep(0.02, 0.06, f.y);
	c *= 1.0 - 0.03 * gs(vec2(ax - 0.064, f.y + 0.044), vec2(0.02, 0.016));
	// (a touch deeper toward the jaw's line and under it, so the jaw reads against the neck)
	c *= 1.0 - 0.06 * smoothstep(-0.075, -0.1, f.y) * smoothstep(0.02, 0.05, ax);
	// light: the forehead, the bridge of the nose, high on the cheekbones, the bow of the lip, the chin
	c = mix(c, c * 1.07 + vec3(0.035, 0.022, 0.02), gs(vec2(f.x, f.y - 0.058), vec2(0.03, 0.022)) * 0.4);
	c = mix(c, c * 1.08 + vec3(0.035, 0.025, 0.022), gs(vec2(f.x, f.y + 0.006), vec2(0.0034, 0.022)) * 0.45);
	c = mix(c, c * 1.07 + vec3(0.035, 0.022, 0.02), gs(vec2(f.x, f.y - NOSE_Y), vec2(0.0035, 0.003)) * 0.4);
	c = mix(c, c * 1.08 + vec3(0.04, 0.026, 0.022), gs(vec2(ax - 0.06, f.y + 0.0035), vec2(0.016, 0.0065)) * 0.5);
	c = mix(c, c * 1.05 + vec3(0.025), gs(vec2(f.x, f.y - CHIN_Y + 0.003), vec2(0.012, 0.008)) * 0.35);
	// a deeper flush over the cheekbones and the tip of the nose
	float bl = gs(vec2(ax - 0.056, f.y + 0.004), vec2(0.014, 0.008));
	c = mix(c, c * 1.04 + vec3(0.05, 0.01, 0.0), bl * 0.45);
	c = mix(c, blush_col, gs(vec2(f.x, f.y - NOSE_Y - 0.002), vec2(0.006, 0.004)) * 0.08);
	c = mix(c, blush_col, gs(vec2(f.x, f.y - CHIN_Y), vec2(0.014, 0.01)) * 0.06);
	// a faint sheen: high on the cheekbones, down the bridge and on the tip of the nose
	float sheen = gs(vec2(ax - 0.058, f.y + 0.002), vec2(0.015, 0.007)) + gs(vec2(f.x, f.y + 0.01), vec2(0.004, 0.02))
			+ gs(vec2(f.x, f.y - NOSE_Y), vec2(0.0045, 0.0035));
	sheen = clamp(sheen, 0.0, 1.0);
	rough = mix(rough, 0.3, sheen);
	spec = mix(spec, 0.62, sheen);
	// the nose: the sides of the bridge softly shaded, a shade under the tip, the nostrils barely there
	c *= 1.0 - 0.07 * gs(vec2(ax - 0.0078, f.y + 0.004), vec2(0.0035, 0.02)) * smoothstep(NOSE_Y - 0.002, NOSE_Y + 0.01, f.y);
	c *= 1.0 - 0.1 * gs(vec2(f.x, f.y - NOSE_Y + 0.0092), vec2(0.0075, 0.0022));
	c = mix(c, c * vec3(0.55, 0.4, 0.42), soft_in(length((vec2(ax, f.y) - vec2(0.0058, NOSE_Y - 0.0064)) / vec2(0.0022, 0.0010)) - 1.0, 0.25) * 0.35);
	c *= 1.0 - 0.07 * gs(vec2(ax - 0.0118, f.y - NOSE_Y + 0.0026), vec2(0.0018, 0.0036));
	// the eyes' surroundings: smoky plum on the heavy lids, deepest at the outer corner, up into the crease; light under
	// the brow; a soft shade under the eye
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float cy = crease_y(lt);
	float on_lid = smoothstep(0.0, 0.0006, q.y - lid_up(lt)) * (1.0 - smoothstep(cy - 0.0006, cy + 0.0026, q.y)) * (1.0 - smoothstep(1.02, 1.3, abs(q.x / EYE_W - 0.05)));
	c = mix(c, lids_col, on_lid * mix(0.42, 0.78, smoothstep(-0.6, 1.0, lt)));
	float crease = band(q.y - cy, 0.0007) * (1.0 - smoothstep(0.55, 1.05, abs(lt - 0.05))) * (1.0 - smoothstep(0.95, 1.05, abs(q.x / EYE_W)));
	c = mix(c, lids_col * 0.6, crease * 0.5);
	float smoke = gs(vec2(q.x - EYE_W * 0.98, q.y - 0.004), vec2(0.009, 0.006));
	c = mix(c, lids_col * 0.75, smoke * 0.45);
	c = mix(c, c * 1.07 + vec3(0.035, 0.025, 0.022), gs(vec2(q.x - 0.004, q.y - 0.0205), vec2(0.016, 0.0042)) * 0.4);
	c *= 1.0 - 0.08 * gs(vec2(q.x + 0.002, q.y - lid_lo(lt) + 0.005), vec2(0.016, 0.003));
	// brows: dark, sleek, softly angled; her left one cocked higher and more arched (unimpressed), her right flat
	vec2 bq = vec2(ax - EYE.x - 0.0012, f.y - EYE.y - 0.0245 - (side > 0.0 ? 0.0034 : -0.0004));
	float bt = bq.x / 0.0268;
	float arch = (side > 0.0 ? 0.0074 : 0.0036) * exp(-pw((bt - 0.38) / 0.75, 2.0)) - 0.0028 * smoothstep(0.55, 1.1, bt);
	float by = bq.y - arch;
	float bw = mix(0.0044, 0.0010, smoothstep(-0.3, 1.05, bt)) * (0.72 + 0.28 * smoothstep(-1.08, -0.6, bt));
	float ang = mix(1.25, -0.15, smoothstep(-0.95, -0.25, bt));
	vec2 hd2 = vec2(cos(ang), sin(ang));
	float across = dot(vec2(bq.x, by), vec2(-hd2.y, hd2.x));
	float alongb = dot(vec2(bq.x, by), hd2);
	float hs = across * 5600.0 + 2.2 * n3(vec3(alongb * 900.0, across * 300.0, 4.0));
	float hairs = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(hs)) * (0.55 + 0.45 * n3(vec3(alongb * 1500.0, floor(hs / 6.2832), 7.0)));
	float far_b = smoothstep(0.35, 1.2, fwidth(hs));
	hairs = mix(hairs, 0.5, far_b);
	float edge = abs(by) / bw + 0.32 * (hairs - 0.5) * (1.0 - far_b);
	float brow = (1.0 - smoothstep(0.62, 1.08, edge)) * smoothstep(-1.1, -0.72, bt + 0.15 * (hairs - 0.5)) * (1.0 - smoothstep(0.84, 1.06, bt));
	brow *= 0.72 + 0.28 * hairs;
	brow *= mix(0.72, 0.98, smoothstep(-0.95, -0.35, bt)) * mix(1.0, 0.82, smoothstep(0.55, 1.0, bt));
	c = mix(c, mix(brows_col * 1.4, brows_col * 0.8, hairs), clamp(brow, 0.0, 1.0) * 0.94);
	float wet;
	vec4 e = eye(q, side, wet, emit);
	c = mix(c, e.rgb, e.a);
	rough = mix(rough, 0.16, wet);
	spec = mix(spec, 0.5, wet);
	// the lips: berry, the upper a shade deeper, a soft sheen on the lower; closed, level but for her left corner
	float mx = f.x / MOUTH_W;
	float my = smile_y(f.x);
	float k = max(1.0 - mx * mx, 0.0);
	float top = my + 0.0008 + 0.0039 * pw(k, 0.42) + bow(f.x);
	float bot = my - 0.0080 * pw(k, 0.55);
	float upper = soft_in(f.y - top, 0.00025) * step(my, f.y) * smoothstep(1.06, 0.9, abs(mx));
	float lower = soft_in(bot - f.y, 0.0003) * step(f.y, my) * smoothstep(1.0, 0.82, abs(mx));
	c = mix(c, c * 1.06 + vec3(0.035, 0.03, 0.025), band(f.y - top - 0.0005, 0.00045) * smoothstep(0.85, 0.2, abs(mx)) * 0.4);
	vec3 lu = mix(lips_col * 0.88, lips_dark_col, smoothstep(my + 0.0018, my, f.y) * 0.45);
	vec3 ll = mix(lips_col * 1.04, lips_dark_col, smoothstep(my - 0.0018, my, f.y) * 0.4);
	ll = mix(ll, lips_col * 0.8, smoothstep(bot + 0.0016, bot, f.y) * 0.4);
	c = mix(c, lu, upper * 0.92);
	c = mix(c, ll, lower * 0.9);
	c = mix(c, vec3(1.0, 0.85, 0.88), gs(vec2(f.x + 0.003, f.y - my + 0.0036), vec2(0.0055, 0.0013)) * 0.3 * lower);
	c = mix(c, lips_dark_col * 0.8, band(f.y - my, 0.00038 + 0.0002 * smoothstep(0.6, 1.0, abs(mx))) * step(abs(mx), 1.04) * 0.85);
	vec2 cq = vec2(ax - MOUTH_W, f.y - smile_y(MOUTH_W * side));
	c = mix(c, lips_dark_col, inside(length(cq / vec2(1.0, 1.5)) - 0.0010) * 0.55);
	// (the smirk's little dimple at her left corner)
	c *= 1.0 - (side > 0.0 ? 0.1 : 0.05) * gs(vec2(ax - MOUTH_W - 0.0028, f.y - smile_y(MOUTH_W * side) - 0.0012 * side), vec2(0.0022, 0.003));
	c *= 1.0 - 0.06 * gs(vec2(f.x, f.y - my + 0.0128), vec2(0.011, 0.0022));
	// a beauty mark by the smirk
	c = mix(c, vec3(0.16, 0.05, 0.06), inside(length(vec2(f.x - 0.0305, f.y - MOUTH_Y - 0.0105)) - 0.0011) * 0.9);
	if (lower > 0.4) { rough = 0.28; spec = 0.58; }
	if (upper > 0.4) { rough = 0.36; spec = 0.5; }
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.48;
	float spec = 0.4;
	float metal = 0.0;
	vec3 back = vec3(0.0);
	vec3 emit = vec3(0.0);
	float rim = 0.2;
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	NORMAL = nv;
	vec3 q = rp - DC;
	float ndv = clamp(dot(nv, unit(VIEW, vec3(0.0, 0.0, 1.0))), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
	vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
	if (part < 0.5) {
		// her skin: warm demon red, as her body draws it (hell_receptionist.gd), a warm fill on the side from the sun
		float nk = 1.0 - smoothstep(1.941, 1.981, rp.y);
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		back = mix(vec3(0.42, 0.3, 0.3), skin_col * vec3(0.55, 0.22, 0.16) * 0.4, nk);
		if (vcol.a > 0.4 && vcol.a < 0.6) {
			// (the neck takes no shadows: the jaw's shade painted on it instead, soft, deepest just under the chin at
			// the front and fading down the neck)
			float sh = smoothstep(1.89, 1.95, rp.y) * (0.55 + 0.45 * smoothstep(-0.03, 0.03, q.z));
			c *= mix(vec3(1.0), vec3(0.84, 0.72, 0.74), sh);
		}
		if (vcol.a > 0.95 && q.y > -0.175 && q.z > 0.02 && abs(q.x) < 0.135) {
			c = face(c, rp, rough, spec, emit);
		}
		if (vcol.a > 0.85 && vcol.a < 0.95) {
			// an ear: a deeper red in its bowl and toward its point
			vec3 eq = q - vec3(sign(q.x) * 0.1125, -0.008, -0.026);
			c *= 1.0 - 0.1 * smoothstep(0.004, 0.0, abs(q.x) - 0.1185) * smoothstep(0.03, 0.0, length(eq.yz));
			c = mix(c, blush_col * 0.9, smoothstep(0.0, 0.02, eq.y) * 0.25);
		}
		if (q.y < -0.1) {
			c *= 1.0 - 0.14 * smoothstep(-0.215, -0.165, q.y) * smoothstep(-0.115, -0.15, q.y) * smoothstep(-0.02, 0.04, q.z) * (1.0 - nk) * smoothstep(1.936, 1.956, rp.y);
		}
		if (q.y > -0.14) {
			float az = at2(q.x, q.z);
			float line = hairline(az);
			float wisp = n3(vec3(az * 90.0, q.y * 400.0, 3.0));
			float hl = smoothstep(line - 0.008, line + 0.002, q.y + 0.0006 * (wisp - 0.5));
			c = mix(c, mix(c, hair_dark_col, 0.6), hl * hl * 0.55);
			// (a soft shade along under her hairline)
			c *= 1.0 - 0.1 * smoothstep(line - 0.028, line - 0.002, q.y) * (1.0 - hl);
		}
		// under her jaw and chin: darker, turned from the light
		vec3 wn = (INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz;
		c *= 1.0 - 0.14 * smoothstep(-0.2, -0.75, wn.y) * (1.0 - nk);
		c = mix(c, c * vec3(1.05, 0.95, 1.0) + vec3(0.03, 0.0, 0.03), fres * 0.3 * (1.0 - nk));
		rough = mix(rough, 0.55, nk);
		spec = mix(spec, 0.4, nk);
		rim = 0.15 * (1.0 - nk);
	} else if (part < 2.5) {
		// glossy black hair with a plum sheen: on her head the strands flow back to the bun (lines from the bun's axis);
		// on the bun they run along its rope, twisting
		vec3 hc;
		float shine = 0.0;
		float fine;
		vec3 tf;
		if (part < 1.5) {
			vec3 nq = unit(q, vec3(0.0, 1.0, 0.0));
			vec3 pr = nq - BUN_N * dot(nq, BUN_N);
			float lon = at2(dot(pr, BUN_E2), dot(pr, BUN_E1));
			float latb = dot(nq, BUN_N);
			float s1 = lon / 6.2832 * 280.0;
			float g1 = h3(vec3(floor(s1), 2.0, 5.0)) * (0.8 + 0.2 * sin(fract(s1) * 3.1416));
			float g2 = h3(vec3(floor(s1 * 2.3 + 0.5), 9.0, 3.0));
			float fw = fwidth(s1);
			g1 = mix(g1, 0.5, smoothstep(0.3, 0.9, fw));
			g2 = mix(g2, 0.5, smoothstep(0.15, 0.45, fw));
			fine = 0.65 * g1 + 0.35 * g2;
			hc = mix(hair_dark_col, hair_col, 0.8) * (0.66 + 0.55 * fine);
			// combed sections: broad soft ridges swept from her hairline up and back into the bun, catching the light
			float sc = lon / 6.2832 * 26.0 + 0.35 * sin(latb * 7.0);
			float ridge = 0.5 + 0.5 * cos(sc * 6.2832);
			ridge = mix(ridge, 0.5, smoothstep(0.2, 0.6, fwidth(sc)));
			hc *= 0.78 + 0.42 * ridge;
			fine = mix(fine, fine * (0.6 + 0.8 * ridge), 0.6);
			float hl0 = hairline(at2(q.x, q.z));
			// (a soft front edge: the fine hairs there let a little of her skin through, no hard fringe line)
			hc = mix(hc, mix(hair_col, skin_col * 0.5, 0.4), (1.0 - smoothstep(0.0, 0.008, q.y - hl0)) * 0.55);
			// (where it gathers into the bun: a little shade)
			hc *= 1.0 - 0.25 * smoothstep(0.86, 0.97, latb);
			tf = strand_dir(VERTEX, nv, latb);
		} else {
			float s = UV.x * 30.0 + UV.y * 22.0;
			float g1 = h3(vec3(floor(s), 4.0, 8.0)) * (0.8 + 0.2 * sin(fract(s) * 3.1416));
			g1 = mix(g1, 0.5, smoothstep(0.3, 0.9, fwidth(s)));
			fine = g1;
			float up = sin(UV.x * 6.2832);
			hc = mix(hair_dark_col, hair_col, 0.55 + 0.4 * smoothstep(-0.6, 0.8, up)) * (0.7 + 0.5 * fine);
			tf = strand_dir(VERTEX, nv, UV.y * 30.0 - UV.x * 1.2);
		}
		shine = (kk(tf, nv, vv, lv, -0.05, 70.0) * 0.75 + kk(tf, nv, vv, lv, 0.08, 18.0) * 0.3) * (0.75 + 0.5 * fine);
		hc += hair_light_col * shine * 0.6;
		c = min(hc, vec3(0.7, 0.62, 0.78));
		rough = 0.62;
		spec = 0.08;
		back = hair_col * 0.25;
		rim = 0.3;
	} else if (part < 3.5) {
		// the frames: glossy black with a plum depth, the light running along them
		c = frame_col * (1.0 + 0.6 * fres) + vec3(0.04, 0.0, 0.03) * fres;
		rough = 0.12;
		spec = 0.65;
		rim = 0.1;
	} else if (part < 4.5) {
		if (vcol.a > 0.9) {
			// a red rhinestone: facets flashing
			float f = pow(ndv, 3.0);
			c = mix(gem_col * 0.6, vec3(1.0, 0.75, 0.78), f * 0.6);
			emit = gem_col * (0.25 + 0.6 * f);
			rough = 0.05;
			spec = 0.9;
		} else {
			// gold: the chain's links (beads along it), the hinges
			float beads = vcol.a < 0.5 ? 0.5 + 0.5 * cos(UV2.x * 2200.0) : 1.0;
			beads = mix(beads, 0.75, smoothstep(0.3, 0.9, fwidth(UV2.x * 2200.0 / 6.2832)));
			c = gold_col * (0.65 + 0.45 * beads);
			metal = 0.85;
			rough = 0.25;
			spec = 0.6;
		}
	} else if (part < 5.5) {
		// the headset: soft-touch black plastic, the cushion a duller grey, the red light blinking now and then
		float a = vcol.a;
		c = plastic_col * (0.95 + 0.1 * fres);
		rough = 0.42;
		spec = 0.35;
		if (a > 0.5 && a < 0.7) { c = cushion_col * (0.9 + 0.1 * n3(rp * 3000.0)); rough = 0.9; spec = 0.1; }
		if (a > 0.15 && a < 0.3) { c = cushion_col * (0.75 + 0.25 * n3(rp * 4000.0)); rough = 0.95; spec = 0.05; }
		if (a < 0.15) {
			float blink = step(0.5, fract(TIME * 0.55)) * 0.85 + 0.15;
			c = mix(led_col * 0.4, led_col, blink);
			emit = led_col * 2.2 * blink;
			rough = 0.2;
		}
	} else {
		// the pencil: pink eraser, silver ferrule (two crimped rings), yellow hexagonal body with a hint of a stripe, the
		// sharpened cone in bare wood, the graphite tip
		float d = UV2.x;
		if (d < 0.0128) { c = eraser_col * (0.92 + 0.08 * n3(rp * 2000.0)); rough = 0.85; spec = 0.15; }
		else if (d < 0.0242) {
			float crimp = band(d - 0.0165, 0.0007) + band(d - 0.0205, 0.0007);
			c = ferrule_col * (0.85 + 0.25 * fres) * (1.0 - 0.3 * clamp(crimp, 0.0, 1.0));
			metal = 0.8; rough = 0.3; spec = 0.6;
		}
		else if (d < PLEN - 0.026) {
			c = pencil_col * (0.95 + 0.08 * n3(rp * 600.0));
			c = mix(c, vec3(0.1, 0.08, 0.06), band(d - (PLEN - 0.045), 0.0012) * 0.6);
			rough = 0.35; spec = 0.45;
		}
		else if (d < PLEN - 0.0058) { c = wood_col * (0.9 + 0.12 * n3(vec3(d * 3000.0, rp.x * 900.0, 1.0))); rough = 0.8; spec = 0.2; }
		else { c = graphite_col; metal = 0.4; rough = 0.35; spec = 0.5; }
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
