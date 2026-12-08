# Solenne's head (her character is scripts/tall/lightkeeper_solenne.gd: the Lighthouse Keeper's sweater, coat, skirt
# and boots under a head of her own). An original face built from general traits (no one's likeness), at the same scale
# and in the same way as the other tall heads (liora_head.gd, whose design-space growing, shell, shingle and long-hair
# tools this follows), every piece skinned by tall_kit.gd's Bag. Model space at rest: KayKit units, +Z her front, +X
# her left.
#
# The face: warm, sunny and approachable. Fair, warm skin with a light golden glow and a faint dusting of freckles over
# her nose; a long oval face with high cheekbones and a balanced jaw (jaw_sculpt.gd, about 125 degrees) into a soft
# rounded chin (a U, never a point); bright blue-green almond eyes with a clear crease, soft warm-brown liner and full
# lashes, the lower lids lifted a little by her smile; brows a few shades darker than her hair, softly straight; a
# straight, refined nose; a wide, bright, open smile showing her top teeth, lips a soft rose.
# The hair: long honey-blonde with lighter sun-streaks, a parting just off the middle (on her left), soft loose waves in
# long layers. The hair over her head is ONE smooth surface (_cap), its strands and sun-streaks drawn in the shader,
# flowing away from the parting (a soft groove there) across the corners of her forehead and down past her temples;
# from the temples round the back it hangs on over the roots of the long locks, which come out from under it along one
# clean line. The lengths fall over her shoulders onto her chest and down her back, lying OVER the coat's shawl collar
# (every lock is kept outside the coat, collar and brooches: _oclear, from the outfit's own meshes). Her face casts no
# shadow of its own (the jaw's lay across her neck as a grey-violet smudge); the hair still casts the head's.
# What moves: nothing in the shader; the long hair follows the bones (the head at its root, the chest and spine down
# her back), so it stays on her.
#
#   add(sk, role, palette)  face, neck and hair on the skeleton (palette overrides PALETTE keys)
#   hull()                  head and hair points above y 1.97 in head-bone space (crowns, halos fit to it)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const JS = preload("res://scripts/tall/jaw_sculpt.gd")
const LK = preload("res://scripts/tall/lightkeeper.gd")

# As the other tall heads: the head and its hair are BUILT in a design space (head centre DC) and grown GROW times
# about PIVOT (above the crown), so the chin comes down toward the neck. The shader shrinks rest positions back.
const DC := Vector3(0.0, 2.1015, 0.014)
const DR := Vector3(0.1125, 0.165, 0.147)
# The neck (not grown): the same as tall_figure.gd's NECK (the body's torso is fitted round it).
const NECK := [[1.84, 0.083], [1.9, 0.078], [1.918, 0.0665], [1.95, 0.0635], [2.04, 0.063]]
const GROW := 1.05
const PIVOT := Vector3(0.0, 2.4, 0.014)
const HEAD_C := PIVOT + (DC - PIVOT) * GROW
const HEAD_R := DR * GROW


static func grow(p: Vector3) -> Vector3:
	return PIVOT + (p - PIVOT) * GROW


# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#f4d2b6",
	"hair": "#d4b682", "hair_dark": "#94784f", "hair_light": "#f4e4ba",
	"eyes": "#5d9ea6", "eyes_ring": "#2b4e62", "eyes_hi": "#b2d8da", "gold": "#c2b26e",
	"brows": "#7a5a3e", "lashes": "#2a1c14", "liner": "#6e4a34", "lids": "#d0a08a",
	"lips": "#d98e95", "lips_dark": "#b0646f", "blush": "#f0a092", "freckles": "#c48a62",
	"teeth": "#fbf6ee", "mouth": "#6e2832", "glow": "#ffd49a",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_HAIR := 1.0      # the under-layer and the locks over her head (design space, grown)
const P_FALL := 2.0      # the long hair: down her back and in front of her shoulders (model space, not grown)

const EYE := Vector2(0.0392, 0.0062)    # an eye's middle from DC (x out from the nose)
const EYE_W := 0.0255                    # an eye's half width
const PART_X := 0.009                    # her parting: just off the middle, on her left
const NOSE_Y := -0.0322
const MOUTH_Y := -0.0612                 # the smile's middle line (the corners rise 6.2 mm above it)
const MOUTH_W := 0.0248                  # the mouth's half width: a wide smile
const CHIN_Y := -0.1085
const CHIN_TIP := 0.6
const CHIN_FILL := 0.18
const CHIN_LO := -0.1155

# The hairline: its height (from DC) by the angle round the head (0 the front, PI the back). High on the forehead,
# down the sides of her face (the hair covers her ears), low at the nape.
const HAIRLINE := [[0.0, 0.08], [0.45, 0.076], [0.85, 0.058], [1.1, 0.031], [1.25, 0.0], [1.42, -0.045], [1.7, -0.07],
		[2.2, -0.085], [3.1416, -0.092]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var _r := role
	var one := material(false, palette)
	var two := material(true, palette)
	# (her face casts no shadow of its own: the jaw's shadow lay across her neck as a grey-violet smudge; the hair
	# over and round her head still casts the head's shadow)
	var skin := K.put(sk, "SolenneHead_Skin", _skin_mesh(), one)
	skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	K.put(sk, "SolenneHead_Hair", _hair_mesh(), one)
	K.put(sk, "SolenneHead_Fall", _fall_mesh(), two)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	if not _cache.has("fall"):
		# (the long hair is laid over the Lighthouse Keeper's figure: her cup and V-neck set while it is built)
		LK._figure()
		_fall_mesh()
		F.use_cup(F.CUP_C)
		F.use_open(-1.0)
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for m in [_skin_mesh(), _hair_mesh(), _fall_mesh()]:
		for p: Vector3 in (m as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache["hull"] = out
	return out


# The top of her hair (model space).
static func crown_point() -> Vector3:
	return grow(_over(Vector3(0.0, 1.0, 0.0), 0.006))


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


# ---- the mouth (the same curves are in SHADER). m = x / MOUTH_W. The opening runs between mouth_top (the upper lip's
# lower edge) and mouth_bot (the lower lip's upper edge), meeting at the corners 6.2 mm above MOUTH_Y: a wide, bright
# smile, open in the middle on her top teeth.
static func _m(x: float) -> float:
	return clampf(x / MOUTH_W, -1.0, 1.0)


static func mouth_top(x: float) -> float:
	var m := _m(x)
	return MOUTH_Y + 0.0027 + 0.0035 * m * m


static func mouth_bot(x: float) -> float:
	var m := _m(x)
	return MOUTH_Y - 0.0049 + 0.0111 * m * m


# The upper lip's top (its border with the skin, a soft cupid's bow) and the lower lip's bottom (fuller).
static func lip_top(x: float) -> float:
	var m := _m(x)
	var ax := absf(x)
	var bow := 0.0044 + 0.0011 * exp(-pow((ax - 0.0052) / 0.0032, 2.0)) - 0.0007 * exp(-pow(x / 0.0019, 2.0))
	return mouth_top(x) + bow * pow(maxf(1.0 - m * m, 0.0), 0.5)


static func lip_bot(x: float) -> float:
	var m := _m(x)
	return mouth_bot(x) - 0.0074 * pow(maxf(1.0 - m * m, 0.0), 0.6)


static func _shell(b, c: Vector3, lat: int, lon: int, surf: Callable, front := 1.5) -> void:
	var rows := []
	var dens := func(th: float) -> float: return 1.0 + 2.6 * smoothstep(0.2, 0.42, th) * smoothstep(2.15, 1.8, th)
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


# The head's surface the way `d` points (from DC), reshaped below the cheeks by a real lower jaw (JAW).
static func _head_r(d: Vector3) -> Vector3:
	return JS.sculpt(_head_r0(d), JAW)


# Her lower jaw: the angle under each ear about 125 degrees in profile, a jawline running down from the high
# cheekbones to a soft round chin a little behind her lower lip (a long oval: the chin a little lower than the other
# women's), a clean under-chin back to the neck. Design units from DC.
const JAW := {
	"gon": Vector2(-0.012, -0.0715), "con": Vector2(-0.0244, -0.0245),
	"chin": Vector3(0.0, -0.0965, 0.1025), "chin_r": Vector3(0.0235, 0.019, 0.019),
	"gw": 0.057, "cw": 0.021, "cheek_w": 0.1, "cheek_h": 0.054, "k": 0.016, "kc": 0.018, "ko": 0.02,
	"top": -0.015, "back": -0.06,
}


static func _head_r0(d: Vector3) -> Vector3:
	# (a long oval: the lower face a little longer than the round heads')
	var p := Vector3(d.x * DR.x, d.y * DR.y * (0.86 if d.y < 0.0 else 0.955), d.z * DR.z)
	var front := smoothstep(-0.3, 0.7, d.z)
	var back := smoothstep(0.1, -0.7, d.z)
	var sq := absf(d.x) * absf(d.z) * 4.0
	p.x *= 1.0 + 0.05 * sq * smoothstep(-0.3, 0.2, d.y) - 0.04 * smoothstep(0.6, 0.95, absf(d.x)) * smoothstep(-0.2, 0.5, d.y)
	p.x *= 1.0 - 0.07 * smoothstep(0.0, 0.75, d.y)
	p.z *= 1.0 + 0.07 * back * exp(-pow((d.y - 0.12) / 0.45, 2.0))
	p.z *= 1.0 - 0.2 * back * smoothstep(-0.25, -0.85, d.y)
	p.z *= 1.0 - 0.025 * front * smoothstep(0.3, 0.8, d.y)
	# (the temples: a gentle hollow over the cheekbones' high ends)
	p.x *= 1.0 - 0.05 * exp(-pow((absf(d.x) - 0.72) / 0.18, 2.0) - pow((d.y - 0.36) / 0.2, 2.0)) * smoothstep(-0.1, 0.4, d.z)
	# the jaw: from high cheekbones, an even taper into the soft chin (an oval, not a heart)
	var low := clampf(-d.y / 0.95, 0.0, 1.0)
	var nar := pow(smoothstep(0.05, 1.0, low), 1.15)
	p.x *= 1.0 - 0.56 * nar * (0.55 + 0.45 * front)
	p.x *= 1.0 - 0.07 * smoothstep(0.1, 0.45, low) * (0.55 + 0.45 * front)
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
		# the nose: a straight, refined bridge from between the eyes to a neat, softly rounded tip; slim wings
		var nb := smoothstep(0.022, 0.004, y) * smoothstep(NOSE_Y - 0.004, NOSE_Y + 0.008, y)
		var rise := clampf((0.012 - y) / (0.012 - NOSE_Y), 0.0, 1.0)
		z += (0.0016 + 0.0090 * pow(rise, 1.05)) * exp(-pow(x / (0.0058 + 0.0019 * rise), 2.0)) * nb
		z += 0.0076 * g2(x, y - NOSE_Y - 0.0006, 0.0070, 0.0064)
		z += 0.0034 * (g2(x - 0.0094, y - NOSE_Y + 0.0034, 0.0048, 0.0046) + g2(x + 0.0094, y - NOSE_Y + 0.0034, 0.0048, 0.0046))
		z -= 0.0018 * g2(x, y - NOSE_Y + 0.0098, 0.011, 0.0028)
		# the philtrum: two soft ridges from under the nose to the bow's peaks
		var ph := smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.013, y) * smoothstep(lip_top(0.0) - 0.001, lip_top(0.0) + 0.004, y)
		z += 0.0009 * exp(-pow((ax - 0.0038) / 0.0017, 2.0)) * ph - 0.0005 * exp(-pow(x / 0.002, 2.0)) * ph
		# the mouth: the teeth's arch carries it forward; soft full lips parted over the top teeth, the teeth a little
		# behind them; the corners tucked in
		z += 0.0080 * g2(x, y - MOUTH_Y + 0.003, 0.028, 0.019)
		var m := clampf(x / MOUTH_W, -1.3, 1.3)
		var yt := mouth_top(x)
		var yu := lip_top(x)
		var hu := maxf((yu - yt) * 0.5, 0.0006)
		z += 0.0030 * exp(-pow((y - yt - hu) / (hu + 0.0015), 2.0)) * exp(-pow(m / 1.02, 8.0))
		var yb := mouth_bot(x)
		var yl := lip_bot(x)
		var hl := maxf((yb - yl) * 0.5, 0.0006)
		z += 0.0040 * exp(-pow((y - yb + hl) / (hl + 0.0015), 2.0)) * exp(-pow(m / 0.96, 8.0))
		var od := maxf(y - yt, yb - y)
		z -= 0.0022 * (1.0 - smoothstep(-0.0022, 0.0008, od)) * exp(-pow(m / 1.0, 8.0))
		z -= 0.0015 * g2(ax - MOUTH_W - 0.0010, y - MOUTH_Y - 0.0062, 0.0040, 0.0045)
		# (the soft fold under the lower lip)
		z -= 0.0018 * g2(x, y - lip_bot(0.0) + 0.0052, 0.014, 0.0032)
		# the chin: a soft round
		z += 0.0078 * g2(x, y - CHIN_Y, 0.024, 0.017)
		z += 0.0040 * g2(x, y + 0.08, 0.038, 0.036)
		# the eyes: a gentle brow ridge over shallow sockets, the eyeballs rounding the lids out; the lower lids lifted
		# a little by the smile
		z -= 0.0086 * g2(ax - EYE.x, y - EYE.y, 0.026, 0.017)
		z += 0.0058 * g2(ax - EYE.x, y - EYE.y, 0.0175, 0.0112)
		z += 0.0034 * g2(ax - EYE.x * 0.92, y - EYE.y - 0.03, 0.034, 0.009)
		z -= 0.0016 * g2(x, y - EYE.y - 0.004, 0.011, 0.012)
		z += 0.0010 * g2(ax - EYE.x - 0.002, y - EYE.y + 0.0085, 0.014, 0.0035)
		# high cheekbones running back toward the temples; the smile's apples below them; a soft plane under them
		z += 0.0044 * g2(ax - 0.061, y + 0.001, 0.024, 0.0125)
		z += 0.0034 * g2(ax - 0.079, y - 0.003, 0.017, 0.012)
		p.x += 0.0034 * signf(x) * g2(ax - 0.076, y - 0.001, 0.026, 0.022)
		z += 0.0040 * g2(ax - 0.047, y + 0.027, 0.019, 0.015)
		z -= 0.0014 * g2(ax - 0.067, y + 0.056, 0.024, 0.022)
		# (the smile's soft line from the nose's wings past the mouth's corners, the cheek rounding over it)
		var fx := 0.024 + 0.012 * smoothstep(-0.035, -0.07, y)
		var wy := smoothstep(-0.028, -0.038, y) * smoothstep(-0.085, -0.07, y)
		z -= 0.0006 * exp(-pow((ax - fx) / 0.003, 2.0)) * wy
		# (the face wraps back toward the sides: a rounder front, the eyes and cheeks turning away from the nose)
		z -= 0.0025 * pow(smoothstep(0.02, 0.1, ax), 1.3) * smoothstep(0.07, 0.0, y) * smoothstep(-0.12, -0.05, y)
		p.z += z * f
	return p


static func _hairline(p: Vector3) -> float:
	return K.profile(HAIRLINE, atan2(absf(p.x), p.z)) - _sweep_drop(atan2(absf(p.x), p.z))


# The curtains: either side of the parting the hair's edge comes down a little over the corners of her forehead and
# the temples (clear of the brows), then back up to the hairline in front of her ears. The hair over her head is one
# smooth surface (the under-layer), so this line IS its front edge; the shader draws the strands sweeping to it.
static func _sweep_drop(a: float) -> float:
	return 0.012 * smoothstep(0.18, 0.62, a) * smoothstep(1.45, 1.0, a)


# How much a direction (from DC) lies along the parting (1 on it, between its two ends).
static func _on_part(d: Vector3) -> float:
	var a := _part_dir(0.0)
	var c := _part_dir(1.0)
	var n := a.cross(c).normalized()
	var dn := d.normalized()
	var along := smoothstep(-0.02, 0.06, a.cross(dn).dot(n)) * smoothstep(-0.02, 0.06, dn.cross(c).dot(n))
	return along * exp(-pow(dn.dot(n) / 0.045, 2.0))


# The hair's under-layer: fuller at the crown and at the sides and back (thick hair falling); a groove at the parting.
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_r(d)
	var line := _hairline(p)
	var m := smoothstep(line - 0.008, line + 0.008, p.y + 0.0081)
	var vol := 0.007 + 0.008 * smoothstep(-0.3, 0.9, d.y)
	vol += 0.005 * smoothstep(0.35, 0.95, d.y) * smoothstep(-0.6, 0.2, d.z)
	vol += 0.011 * smoothstep(0.35, 0.95, absf(d.x)) * smoothstep(-0.7, 0.1, d.y) * smoothstep(0.95, 0.35, d.y)
	vol += 0.007 * smoothstep(0.2, -0.6, d.z) * smoothstep(-0.8, 0.0, d.y)
	# (the curtains' soft lift either side of the parting, rolling off the forehead)
	var af := atan2(absf(d.x), d.z)
	vol += 0.004 * smoothstep(0.1, 0.4, af) * smoothstep(1.3, 0.7, af) * smoothstep(-0.1, 0.5, d.y)
	# (a soft groove along the parting, the hair rising away from it either side)
	vol -= 0.004 * _on_part(d)
	vol *= lerpf(0.15, 1.0, smoothstep(line, line + 0.03, p.y))
	return p + d * lerpf(-0.012, vol, m)


# Where the hair over her head hangs on down over the long hair (its "skirt"), by the angle round from her front: none
# over her forehead, all of it from just behind the temples round the back.
static func _skirt(a_front: float) -> float:
	return smoothstep(0.8, 1.2, a_front)


# How far down (model y) that outer layer hangs before the long hair comes out from under it: to beside her eyes at the
# temples (the face-framing curtains), a little lower round the back.
static func _skirt_end(a_front: float) -> float:
	return lerpf(2.07, 2.035, smoothstep(1.1, 2.4, a_front)) + 0.003 * sin(a_front * 11.0)


# The hair over her head: one smooth surface from the parting. Over her forehead it ends at the hairline; from the
# temples round the back it hangs on straight down from the head's fullest (as the long hair does) to _skirt_end, over
# the roots of the long locks, so they all come out from under it along one clean line.
static func _cap(b, lat: int, lon: int) -> void:
	var rows := []
	for i in lat + 1:
		rows.append([])
	var nh := 7
	for j in lon:
		var ph := TAU * j / lon
		var af := minf(ph, TAU - ph)
		var dir := Vector3(sin(ph), 0, cos(ph))
		var line := K.profile(HAIRLINE, af) - _sweep_drop(af)
		var lo := -PI * 0.5
		var hi := PI * 0.5
		for k in 24:
			var mid := (lo + hi) * 0.5
			if _head_r(dir * cos(mid) + Vector3.UP * sin(mid)).y < line:
				lo = mid
			else:
				hi = mid
		var e0 := (lo + hi) * 0.5
		var col := []
		for i in lat + 1:
			var v := float(i) / lat
			var e := lerpf(e0, PI * 0.5, pow(v, 0.85))
			col.append(DC + _cap_r(dir * cos(e) + Vector3.UP * sin(e)))
		var sk := _skirt(af)
		if sk > 0.0:
			var az := ph if ph <= PI else ph - TAU
			var w: Array = _widest(az)
			var yw: float = w[1]
			# the head's fullest, as an elevation of this column (in design space)
			var ydw := PIVOT.y + (yw - PIVOT.y) / GROW
			lo = -PI * 0.5
			hi = PI * 0.5
			for k in 24:
				var mid := (lo + hi) * 0.5
				if (DC + _cap_r(dir * cos(mid) + Vector3.UP * sin(mid))).y < ydw:
					lo = mid
				else:
					hi = mid
			var ew := (lo + hi) * 0.5
			# (round the back its lower edge comes down a little over each of the long locks beneath, and the layer
			# swells softly over them: the waves start in it, so the locks read as its own ends)
			var ab := wrapf(PI - az, -PI, PI)
			var over := smoothstep(-0.75, 0.75, cos((ab + 1.2) / 0.2 * TAU))
			over *= 1.0 - smoothstep(1.15, 1.4, absf(ab))
			var y_end := minf(_skirt_end(af) - 0.01 * over, yw - 0.02)
			var sc := []
			for i in lat + 1:
				if i < nh:
					# hanging: straight down from the fullest (its last row tucked a little in, as a layer's ends are)
					var f := float(i) / (nh - 1)
					var y := lerpf(y_end, yw, pow(f, 0.8))
					var m := _back_at(y, ab, 0.0 - 0.008 * pow(1.0 - smoothstep(0.0, 0.4, f), 2.0) + 0.004 * (over - 0.5) * (1.0 - f))
					sc.append(PIVOT + (m - PIVOT) / GROW)
				else:
					var v := float(i - nh + 1) / (lat - nh + 1)
					var e := lerpf(ew, PI * 0.5, pow(v, 0.85))
					var d := dir * cos(e) + Vector3.UP * sin(e)
					# (lifted to meet the hanging part, easing back onto the hair above)
					sc.append(DC + _cap_r(d) + d * (0.005 / GROW) * (1.0 - smoothstep(0.0, 0.3, v)))
			for i in lat + 1:
				col[i] = (col[i] as Vector3).lerp(sc[i], sk)
		for i in lat + 1:
			rows[i].append(col[i])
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


# ---------------- the head: skin and neck ----------------

static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_SKIN)
	_shell(b, DC, 46, 56, _head_r, 1.6)
	_grow(b, 0)
	b.group()
	b.use(["chest", "head"])
	# (the neck marked by its colour's alpha: the shader gives it its own warm fill)
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	var rings := []
	# (the neck as the figure expects it: tall_figure's NECK, centred at F.neck_zc, so the torso's sheath covers its base
	# and dives inside it at about 1.95, nearly parallel, taking the neck's own normal there; fine round and closely
	# ringed where they cross, so the crossing is a smooth line, not a scalloped one)
	for y: float in [1.84, 1.87, 1.9, 1.915, 1.925, 1.933, 1.94, 1.946, 1.952, 1.958, 1.966, 1.976, 1.99, 2.005, 2.02, 2.04]:
		var r := K.curve(NECK, y)
		var zc := F.neck_zc(y)
		var ring := []
		for j in 48:
			var a := TAU * j / 48.0
			ring.append(Vector3(cos(a) * r, y, sin(a) * r * 1.05 + zc))
		rings.append(ring)
	b.tube(rings, false)
	_cache["skin"] = _renormal(b.commit())
	return _cache["skin"]


static func _grow(b, from: int) -> void:
	for i in range(from, b.v.size()):
		b.v[i] = grow(b.v[i])


# ---------------- the hair over her head (design space, grown) ----------------

static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0, 0, 0, 0), P_HAIR)
	# (one smooth surface over her head: the strands and sun-streaks are the shader's, flowing out from the parting; no
	# locks laid over it, whose edges stepped)
	_cap(b, 24, 168)
	_grow(b, 0)
	_cache["hair"] = _renormal(b.commit())
	return _cache["hair"]


# The parting's line, f 0 (at the front hairline) .. 1 (back over the crown), as a direction from DC.
static func _part_dir(f: float) -> Vector3:
	var a := Vector3(PART_X / DR.x, 0.5, 0.86).normalized()
	var c := Vector3(0.04, 0.99, -0.12).normalized()
	return _slerp(a, c, f)


# ---------------- what the long hair must lie over: her coat, its collar and the brooches ----------------

# A table round her torso (F's own radial frame: the angle a of F.torso_point, the height y) of how far the outfit
# stands out from the figure there, from the Lighthouse Keeper's coat and trims meshes themselves (so the hair always
# lies on what she wears, whatever its shape). Grown a little each way so a lock's width is covered.
const OT_Y0 := 1.3
const OT_DY := 0.008
const OT_NY := 86
const OT_NA := 144


static func _ot_a(p: Vector3) -> float:
	var y := clampf(p.y, F.CROTCH_Y, F.TOP_Y)
	var hw := K.curve(F._col(F.TORSO, 1), y)
	var hd := K.curve(F._col(F.TORSO, 2), y)
	var zc := K.curve(F._col(F.TORSO, 3), y)
	return atan2((p.z - zc) / hd, p.x / hw)


# How far out from the figure (radially, from her middle at that height) a point is.
static func _ot_off(p: Vector3, a: float) -> float:
	var y := clampf(p.y, F.CROTCH_Y, F.TOP_Y)
	var zc := K.curve(F._col(F.TORSO, 3), y)
	var s := F.torso_out(y, a, 0.0, 1.0)
	return Vector2(p.x, p.z - zc).length() - Vector2(s.x, s.z - zc).length()


static func _otable() -> PackedFloat32Array:
	if _cache.has("ot"):
		return _cache["ot"]
	var raw := PackedFloat32Array()
	raw.resize(OT_NY * OT_NA)
	raw.fill(0.0)
	for m in [LK._coat_mesh(), LK._trims_mesh()]:
		for p: Vector3 in (m as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			# (not the sleeves out along her arms, nor the coat's skirt)
			if p.y < OT_Y0 or p.y > OT_Y0 + OT_DY * (OT_NY - 1) or absf(p.x) > (0.19 if p.y > 1.7 else 0.25):
				continue
			var a := _ot_a(p)
			var off := _ot_off(p, a)
			var iy := clampi(roundi((p.y - OT_Y0) / OT_DY), 0, OT_NY - 1)
			var ia := posmod(roundi((a + PI) / TAU * OT_NA), OT_NA)
			raw[iy * OT_NA + ia] = maxf(raw[iy * OT_NA + ia], off)
	var out := PackedFloat32Array()
	out.resize(OT_NY * OT_NA)
	for iy in OT_NY:
		for ia in OT_NA:
			var best := 0.0
			for dy in range(-3, 4):
				var jy := iy + dy
				if jy < 0 or jy >= OT_NY:
					continue
				for da in range(-3, 4):
					best = maxf(best, raw[jy * OT_NA + posmod(ia + da, OT_NA)])
			out[iy * OT_NA + ia] = best
	_cache["ot"] = out
	return out


# How far the outfit stands out at p's height and angle round her.
static func _outfit_at(p: Vector3) -> float:
	if p.y < OT_Y0 or p.y > OT_Y0 + OT_DY * (OT_NY - 1):
		return 0.0
	var t := _otable()
	var a := _ot_a(p)
	var fy := (p.y - OT_Y0) / OT_DY
	var fa := (a + PI) / TAU * OT_NA
	var iy := clampi(int(floorf(fy)), 0, OT_NY - 2)
	var ia := int(floorf(fa))
	var ky := clampf(fy - iy, 0.0, 1.0)
	var ka := fa - floorf(fa)
	var v00 := t[iy * OT_NA + posmod(ia, OT_NA)]
	var v01 := t[iy * OT_NA + posmod(ia + 1, OT_NA)]
	var v10 := t[(iy + 1) * OT_NA + posmod(ia, OT_NA)]
	var v11 := t[(iy + 1) * OT_NA + posmod(ia + 1, OT_NA)]
	return lerpf(lerpf(v00, v01, ka), lerpf(v10, v11, ka), ky)


# Keep a point of the long hair at least `clr` out from what she wears there (the coat, its collar, the brooches; the
# figure itself where nothing is), radially from her middle at that height.
static func _oclear(p: Vector3, clr: float) -> Vector3:
	if p.y > 1.975 or p.y < 1.2:
		return p
	var y := p.y
	var a := _ot_a(p)
	var need := maxf(_outfit_at(p), 0.0) + clr
	var zc := K.curve(F._col(F.TORSO, 3), clampf(y, F.CROTCH_Y, F.TOP_Y))
	var s := F.torso_out(clampf(y, F.CROTCH_Y, F.TOP_Y), a, 0.0, 1.0)
	var c := Vector2(0.0, zc)
	var pr := Vector2(p.x, p.z) - c
	var want := (Vector2(s.x, s.z) - c).length() + need
	if pr.length() < want:
		var q := pr.normalized() * want + c
		return Vector3(q.x, y, q.y)
	return p


# How far p must move out (radially, as _oclear) to be `clr` clear of the outfit (0 if it is).
static func _short(p: Vector3, clr: float) -> float:
	if p.y > 1.975 or p.y < 1.2:
		return 0.0
	var a := _ot_a(p)
	return maxf(maxf(_outfit_at(p), 0.0) + clr - _ot_off(p, a), 0.0)


# Push a line of hair (a lock's centre line, a column of the under-sheet) out over the outfit SMOOTHLY: each point's
# shortfall is spread along the line (a soft bump `reach` long each way), so a lock rises over the collar in an easy
# curve instead of kinking out where the collar starts. Then a last hard _oclear makes sure.
static func _clear_line(pts: Array, clr: float, reach := 0.09) -> Array:
	var n := pts.size()
	var short := []
	var along := [0.0]
	for i in n:
		short.append(_short(pts[i], clr))
		if i > 0:
			along.append(float(along[i - 1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
	var out := []
	for i in n:
		var d := 0.0
		for j in n:
			var sj: float = short[j]
			if sj <= 0.0:
				continue
			var t := absf(float(along[i]) - float(along[j])) / reach
			if t < 1.0:
				d = maxf(d, sj * (0.5 + 0.5 * cos(PI * t)))
		var p: Vector3 = pts[i]
		if d > 0.0:
			var zc := K.curve(F._col(F.TORSO, 3), clampf(p.y, F.CROTCH_Y, F.TOP_Y))
			var r := Vector2(p.x, p.z - zc)
			if r.length() > 1e-5:
				r = r.normalized() * (r.length() + d)
				p = Vector3(r.x, p.y, r.y + zc)
		out.append(_oclear(p, clr * 0.8))
	return out


# ---------------- the long hair (model space: it lies on her back and shoulders) ----------------

# The under-layer's point at model height y, `a` round from her front toward her left.
static func _cap_at(y: float, a: float) -> Vector3:
	var lo := -PI * 0.5
	var hi := PI * 0.5
	var dir := Vector3(sin(a), 0.0, cos(a))
	for k in 22:
		var mid := (lo + hi) * 0.5
		var p := grow(_over(dir * cos(mid) + Vector3.UP * sin(mid), 0.0))
		if p.y < y:
			lo = mid
		else:
			hi = mid
	return grow(_over(dir * cos((lo + hi) * 0.5) + Vector3.UP * sin((lo + hi) * 0.5), 0.0))


# Head to chest by height: the long hair hangs from the head and lies on the back and chest.
static func _fall_weights(p: Vector3) -> Dictionary:
	var h := smoothstep(1.9, 2.06, p.y)
	if h > 0.999:
		return {"head": 1.0}
	var s := (1.0 - h) * smoothstep(1.62, 1.42, p.y) * 0.5
	return {"head": h, "chest": (1.0 - h) - s, "spine": s}


# Keep a point near the head at least `need` outside the hair's under-layer (and so off her face).
static func _off_head(q: Vector3, need: float, hold := 0.0, layer := false) -> Vector3:
	if q.y <= 1.96:
		return q
	var az := atan2(q.x, q.z - HEAD_C.z)
	var cp := _cap_at(q.y, az)
	var rc := Vector2(cp.x, cp.z - HEAD_C.z).length()
	if layer:
		# (from the outer layer where the hair over her head hangs on over the long hair (see _cap), and below it
		# still hanging from there, easing off toward the neck: no step where the layer ends)
		var w: Array = _widest(az)
		var rs := rc
		if q.y < float(w[1]):
			rs = maxf(rc, float(w[0]))
		rc = lerpf(rc, rs + 0.005, _skirt(absf(az)) * smoothstep(1.965, 2.01, q.y))
	var want := rc + need
	var have := Vector2(q.x, q.z - HEAD_C.z)
	# (hold 1: exactly `need` from the hair's surface, in or out; 0: only ever pushed out to it)
	var r := lerpf(maxf(have.length(), want), want, hold)
	if absf(r - have.length()) > 1e-6:
		have = have.normalized() * r
		return Vector3(have.x, q.y, have.y + HEAD_C.z)
	return q


const FALL_Y := 2.045
const BACK_LOCKS := 13


# The long hair's back at height y, `a` round from straight back (+ her left), `out` beyond the under-sheet: hugging
# the head above FALL_Y, then falling clear of her shoulders and back, and over the coat's collar.
static func _back_at(y: float, a: float, out: float) -> Vector3:
	var az := PI - a
	var dir := Vector3(sin(az), 0, cos(az))
	# (below the head's fullest the hair hangs straight down from there, not in under the back of the skull, then
	# eases out over her shoulders and back: no shelf where it leaves the head)
	var w: Array = _widest(az)
	var rw: float = w[0]
	if y > FALL_Y:
		var c := _cap_at(y, az)
		var rc := Vector2(c.x, c.z - HEAD_C.z).length()
		if y < float(w[1]):
			rc = maxf(rc, rw)
		rc += 0.005 + out
		return Vector3(dir.x * rc, y, HEAD_C.z + dir.z * rc)
	var k := smoothstep(FALL_Y, 1.8, y)
	var zc := HEAD_C.z * (1.0 - k)
	var r0 := rw + 0.005 + (HEAD_C.z - zc) * dir.z
	var r := lerpf(r0, maxf(Vector2(dir.x * 0.19, dir.z * 0.112).length() + 0.066, r0), k) + out
	return Vector3(dir.x * r, y, zc + dir.z * r)


# The head's (the hair under-layer's) fullest radius round HEAD_C's upright at angle az, between FALL_Y and the
# head's middle, and the height where it is: [radius, y].
static func _widest(az: float) -> Array:
	var key := "w%d" % roundi(az * 200.0)
	if _cache.has(key):
		return _cache[key]
	var best := [0.0, FALL_Y]
	for i in 13:
		var y := lerpf(FALL_Y, HEAD_C.y + 0.02, float(i) / 12.0)
		var c := _cap_at(y, az)
		var r := Vector2(c.x, c.z - HEAD_C.z).length()
		if r > float(best[0]):
			best = [r, y]
	_cache[key] = best
	return best


static func _fall_mesh() -> ArrayMesh:
	if _cache.has("fall"):
		return _cache["fall"]
	var b := K.Bag.new()
	b.use(_fall_weights)
	# The under-sheet: the shade of the hair beneath, between the wavy locks lying over it, from under the crown to
	# below her shoulder blades (two-sided material: no inner wall needed except at its edges, which the locks cover).
	b.paint(Color(0.3, 0, 0, 1.0), P_FALL)
	var rows := []
	var n := 20
	var nr := 19
	var cols := []
	for j in n:
		cols.append([])
	for i in nr:
		var y := lerpf(2.2, 1.4, float(i) / (nr - 1))
		# (behind her shoulders, never out over them: its straight side edges would stand up there)
		var spread := lerpf(1.5, 1.25, smoothstep(2.05, 1.86, y))
		for j in n:
			var a := lerpf(-spread, spread, float(j) / (n - 1))
			# (its top sunk into the hair over her head: no ledge across the back of it)
			var ye := _skirt_end(PI - absf(a))
			var p := _back_at(y, a, lerpf(-0.013, 0.0, smoothstep(ye, ye - 0.05, y)))
			# (its lower edge in soft points, hidden under the locks' ends)
			p.y += absf(sin(a * 4.0)) * 0.04 * smoothstep(1.49, 1.4, y)
			cols[j].append(p)
	for j in n:
		cols[j] = _clear_line(cols[j], 0.016)
	for i in nr:
		var y := lerpf(2.2, 1.4, float(i) / (nr - 1))
		var outer := []
		var inner := []
		for j in n:
			var p: Vector3 = cols[j][i]
			var dvv := Vector2(p.x, p.z - lerpf(HEAD_C.z, 0.0, smoothstep(FALL_Y, 1.8, y))).normalized()
			var th := lerpf(0.03, 0.008, smoothstep(1.95, 1.75, y))
			outer.append(p)
			# (its inside never into the coat or collar either)
			inner.append(_oclear(p - Vector3(dvv.x, 0.0, dvv.y) * th, 0.004))
		inner.reverse()
		rows.append(outer + inner)
	b.tube(rows, false)
	# The locks down her back: soft loose waves, neighbours nearly in step, long layers (longest down the middle), lying
	# over the sheet; two layers, the second over the gaps of the first and a little shorter.
	for layer in 2:
		var cnt := BACK_LOCKS if layer == 0 else BACK_LOCKS - 5
		for k in cnt:
			var seed := K.hash1(k * 5.3 + layer * 11.1 + 4.0)
			var spread := 1.2 if layer == 0 else 0.96
			var a0 := lerpf(-spread, spread, (float(k) + (0.5 if layer == 1 else 0.0)) / float(cnt - (0 if layer == 1 else 1)))
			a0 += 0.05 * (seed - 0.5)
			# (their roots under the smooth hair over her head, coming out of it where the hair leaves the head at the back)
			var y0 := 2.12 - 0.02 * absf(a0) / 1.3 - (0.01 if layer == 1 else 0.0)
			var y1 := 1.31 + 0.08 * pow(absf(a0) / 1.35, 2.0) + 0.05 * seed + (0.07 if layer == 1 else 0.0)
			var pts := []
			var m := 32
			var out0 := 0.006 + 0.007 * float(layer)
			for i in m + 1:
				var t := float(i) / m
				var y := lerpf(y0, y1, t)
				# the wave: the lock swings side to side as it falls, more the further down
				var amp := 0.024 * smoothstep(2.02, 1.8, y)
				var ph := (FALL_Y - y) * 30.0 + a0 * 1.7 + seed * 0.9
				var a := a0 + amp / 0.2 * sin(ph)
				# (its root sunk into the hair beneath, rising out of it)
				var ye := _skirt_end(PI - absf(a))
				# (just under that outer layer, so there is no hollow under its edge, then out to its own fall)
				var sink := smoothstep(ye - 0.008, ye - 0.07, y)
				var p := _back_at(y, a, lerpf(-0.012, out0, sink) + 0.006 * amp / 0.024 * cos(ph) * sink)
				# (the ends turn softly out and up)
				var dvv := Vector2(p.x, p.z - lerpf(HEAD_C.z, 0.0, smoothstep(FALL_Y, 1.8, y))).normalized()
				p += Vector3(dvv.x, 0.0, dvv.y) * 0.016 * pow(smoothstep(0.82, 1.0, t), 1.5)
				pts.append(p)
			var path := _clear_line(K.spline(pts, 34), 0.016 + out0 + 0.008)
			var pc := path.size()
			var wide := lerpf(0.046, 0.056, seed) * (1.0 if layer == 0 else 0.88)
			var thick := lerpf(0.015, 0.019, 1.0 - seed)
			var outd := Vector3(sin(PI - a0), 0, cos(PI - a0))
			b.group()
			b.paint(Color(seed, 0, 0, 1.0), P_FALL)
			b.sweep(path, outd, 6, func(i: int, j: int) -> Vector2:
				var t := float(i) / (pc - 1)
				var w := wide * (0.75 + 0.25 * smoothstep(0.0, 0.2, t)) * (1.0 - 0.82 * pow(smoothstep(0.6, 1.0, t), 1.2))
				var h := thick * (0.4 + 0.6 * smoothstep(0.0, 0.2, t)) * lerpf(1.0, 0.45, smoothstep(0.5, 1.0, t))
				var an := TAU * j / 6.0
				return Vector2(cos(an) * w * 0.5, sin(an) * h * 0.5 * (1.0 + 0.25 * cos(2.0 * an))), true)
	# In front of each shoulder: soft wavy locks from her temples down past her cheeks and over her collarbones onto
	# her chest, lying on the lapels; the front ones framing her face.
	var guides := [
		[Vector3(0.08, 2.175, 0.062), Vector3(0.112, 2.09, 0.066), Vector3(0.124, 2.0, 0.069), Vector3(0.126, 1.91, 0.088),
			Vector3(0.12, 1.82, 0.118), Vector3(0.112, 1.73, 0.142), Vector3(0.105, 1.65, 0.154), Vector3(0.1, 1.57, 0.156),
			Vector3(0.097, 1.5, 0.152), Vector3(0.095, 1.43, 0.148)],
		[Vector3(0.1, 2.17, 0.03), Vector3(0.132, 2.06, 0.04), Vector3(0.147, 1.97, 0.042), Vector3(0.156, 1.89, 0.064),
			Vector3(0.156, 1.8, 0.092), Vector3(0.148, 1.72, 0.108), Vector3(0.139, 1.65, 0.112), Vector3(0.13, 1.58, 0.112),
			Vector3(0.124, 1.51, 0.11), Vector3(0.12, 1.45, 0.108)],
		[Vector3(0.11, 2.165, -0.024), Vector3(0.146, 2.05, -0.02), Vector3(0.16, 1.96, -0.045), Vector3(0.165, 1.87, -0.095),
			Vector3(0.162, 1.77, -0.112), Vector3(0.156, 1.67, -0.112), Vector3(0.14, 1.58, -0.116), Vector3(0.126, 1.5, -0.118),
			Vector3(0.118, 1.44, -0.118), Vector3(0.114, 1.4, -0.118)],
	]
	for side: float in [-1.0, 1.0]:
		var locks := 6
		for li in locks:
			var s := float(li) / (locks - 1) * 2.0
			var seed := K.hash1(li * 3.1 + side * 7.7)
			var gi := mini(int(s), 1)
			var g0: Array = guides[gi]
			var g1: Array = guides[gi + 1]
			var f := s - gi
			var pts := []
			for k in g0.size():
				var q: Vector3 = (g0[k] as Vector3).lerp(g1[k], f)
				var out := Vector3(q.x, 0, q.z - 0.01).normalized() * (0.004 + 0.007 * seed) * smoothstep(2.1, 1.95, q.y)
				pts.append(Vector3(q.x * side, q.y, q.z) + Vector3(out.x * side, 0, out.z))
			# (long layers: each its own length)
			var drop := 0.04 * (seed - 0.5) + 0.025 * sin(li * 2.3)
			pts[pts.size() - 1] += Vector3(0, -drop, 0)
			var path := K.spline(pts, 38)
			var cnt := path.size()
			var facing := Vector3(side * 0.6, 0, 1.0).lerp(Vector3(side, 0, -0.3), clampf(s - 0.8, 0.0, 1.0)).normalized()
			var lat := Vector3.UP.cross(facing).normalized()
			var prev_z := -1.0
			var thick := lerpf(0.009, 0.012, 1.0 - seed)
			for i in cnt:
				var t := float(i) / (cnt - 1)
				var q: Vector3 = path[i]
				# the wave: side to side across her front as it falls, growing below the jaw
				var amp := 0.02 * smoothstep(2.0, 1.84, q.y)
				var ph := (2.0 - q.y) * 32.0 + li * 0.7 + seed * 0.8 + (0.0 if side < 0.0 else 1.3)
				q += lat * amp * sin(ph) + facing * amp * 0.25 * cos(ph)
				# (the end turns a little in and up)
				var c := smoothstep(0.86, 1.0, t)
				q += Vector3(-side * 0.008 * c, 0.008 * c * c, 0.004 * c)
				path[i] = q
			# (over the coat, its collar and lapels, and the brooches: never through them, rising over them smoothly)
			path = _clear_line(path, thick * 0.5 + 0.006, 0.07)
			for i in cnt:
				var t := float(i) / (cnt - 1)
				var q: Vector3 = path[i]
				# (its root under the smooth hair over her head, coming out from under it at the hair's edge by the temple)
				var ye := _skirt_end(absf(atan2(q.x, q.z - HEAD_C.z)))
				q = _off_head(q, lerpf(-0.016, 0.005, smoothstep(ye + 0.005, ye - 0.05, q.y)), 1.0 - smoothstep(ye - 0.01, ye - 0.05, q.y), true)
				# (below the bust's fullest it hangs from there, not back in under it)
				if q.y < 1.64 and s < 1.2 and q.z < prev_z - 0.002:
					q.z = prev_z - 0.002
				prev_z = q.z
				path[i] = q
			var wide := lerpf(0.046, 0.058, seed)
			b.group()
			b.paint(Color(seed, 0, 0, 1.0), P_FALL)
			b.sweep(path, facing, 6, func(i: int, j: int) -> Vector2:
				var t := float(i) / (cnt - 1)
				var w := wide * (0.3 + 0.7 * smoothstep(0.0, 0.2, t)) * (1.0 - 0.88 * pow(smoothstep(0.55, 1.0, t), 1.3))
				var h := thick * (0.4 + 0.6 * smoothstep(0.0, 0.16, t)) * lerpf(1.0, 0.5, smoothstep(0.4, 1.0, t))
				var an := TAU * j / 6.0
				return Vector2(cos(an) * w * 0.5, sin(an) * h * 0.5 * (1.0 + 0.25 * cos(2.0 * an))), true)
	_cache["fall"] = _renormal(b.commit())
	return _cache["fall"]


# ---------------- the material ----------------

static func material(two_sided: bool, palette := {}) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")
	return K.material("solenne_head" + ("2" if two_sided else ""), head + _code(), params)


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
			.replace("$PART_X", "%.4f" % PART_X).replace("$PART_A", _v3(_part_dir(0.0))).replace("$PART_B", _v3(_part_dir(1.0))) \
			.replace("$PART_N", _v3(_part_dir(0.0).cross(_part_dir(1.0)).normalized())) \
			.replace("$NOSE_Y", "%.4f" % NOSE_Y).replace("$MOUTH_Y", "%.4f" % MOUTH_Y).replace("$MOUTH_W", "%.4f" % MOUTH_W) \
			.replace("$CHIN_Y", "%.4f" % CHIN_Y) \
			.replace("$PIVOT", _v3(PIVOT)).replace("$GROW", "%.5f" % GROW).replace("$HL_N", str(HAIRLINE.size())) \
			.replace("$HL_A", ", ".join(ha)).replace("$HL_Y", ", ".join(hy))
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 eyes_hi_col; uniform vec3 gold_col;
uniform vec3 brows_col; uniform vec3 lashes_col; uniform vec3 liner_col; uniform vec3 lids_col;
uniform vec3 lips_col; uniform vec3 lips_dark_col; uniform vec3 blush_col; uniform vec3 freckles_col;
uniform vec3 teeth_col; uniform vec3 mouth_col; uniform vec3 glow_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

const vec3 DC = $DC;
const vec2 EYE = $EYE;
const float EYE_W = $WEYE;
const float PART_X = $PART_X;
const float NOSE_Y = $NOSE_Y;
const float MOUTH_Y = $MOUTH_Y;
const float MOUTH_W = $MOUTH_W;
const float CHIN_Y = $CHIN_Y;
const vec3 PIVOT = $PIVOT;
const float GROW = $GROW;
const float HL_A[$HL_N] = float[$HL_N]($HL_A);
const float HL_Y[$HL_N] = float[$HL_N]($HL_Y);
const vec3 PART_A = $PART_A;
const vec3 PART_B = $PART_B;
const vec3 PART_N = $PART_N;

vec3 unit(vec3 v, vec3 fb) { float l2 = dot(v, v); return l2 > 1e-20 ? v * inversesqrt(l2) : fb; }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

void vertex() {
	part = CUSTOM0.w;
	bool model_space = part > 1.5 && part < 2.5;   // (the long hair: built where it is, not grown)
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

// (the curtains: as _sweep_drop)
float sweep_drop(float a) { return 0.012 * smoothstep(0.18, 0.62, a) * smoothstep(1.45, 1.0, a); }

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

// ---- the mouth (solenne_head.gd's curves)
float mm(float x) { return clamp(x / MOUTH_W, -1.0, 1.0); }
float mouth_top(float x) { float m = mm(x); return MOUTH_Y + 0.0027 + 0.0035 * m * m; }
float mouth_bot(float x) { float m = mm(x); return MOUTH_Y - 0.0049 + 0.0111 * m * m; }
float lip_top(float x) {
	float m = mm(x);
	float bow = 0.0044 + 0.0011 * exp(-pw((abs(x) - 0.0052) / 0.0032, 2.0)) - 0.0007 * exp(-pw(x / 0.0019, 2.0));
	return mouth_top(x) + bow * pw(max(1.0 - m * m, 0.0), 0.5);
}
float lip_bot(float x) { float m = mm(x); return mouth_bot(x) - 0.0074 * pw(max(1.0 - m * m, 0.0), 0.6); }

// The eye's axis rises toward the outer corner (a gentle lift); t -1 at the inner corner .. 1 at the outer.
float tilt(float t) { return 0.0024 * t + 0.0002; }
// An almond: the upper lid's highest a little inside the middle, both corners tapering to a point; the lower lid a
// little lifted (she smiles).
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) + 0.0098 * pw(k, 0.7) * (1.0 - 0.18 * t); }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) - 0.0050 * pw(k, 0.8) * (1.0 + 0.12 * t); }
// The lid's crease above it (a clear fold), closest to the lash line at the corners.
float crease_y(float t) { float k = max(1.0 - t * t, 0.0); return lid_up(t) + 0.0032 + 0.0026 * pw(k, 0.7) + 0.0006 * t; }

// One eye: q from its middle, x toward the outer corner; side 1 her left (both catch the light alike).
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
		// the white: clear, shaded toward the corners and under the upper lid; a rosy inner corner
		vec3 white = vec3(0.92, 0.9, 0.87) * (1.0 - 0.22 * smoothstep(0.3, 1.0, abs(t)));
		white = mix(white, vec3(0.88, 0.62, 0.6), (1.0 - smoothstep(0.0, 0.0035, abs(q.x + W * 0.93) + abs(q.y - tilt(-1.0)) * 0.6)) * 0.8);
		vec2 ic = vec2(0.0001, 0.0004);
		vec2 iq = (q - ic) / vec2(0.0128, 0.013);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		// bright blue-green: a dark ring round the edge, light streaks and flecks fanning out, a touch of gold round the
		// pupil
		float streak = 0.5 + 0.5 * sin(ang * 31.0 + sin(ang * 5.0) * 2.0);
		float fleck = n3(vec3(ang * 9.0, r * 7.0, 3.0));
		vec3 iris = mix(eyes_col, eyes_hi_col, smoothstep(0.35, 0.9, streak * 0.7 + fleck * 0.5) * smoothstep(0.3, 0.75, r) * 0.55);
		iris *= 0.86 + 0.24 * streak * smoothstep(0.3, 0.8, r);
		iris = mix(iris, eyes_col * 0.7, smoothstep(-0.2, 0.9, iq.y) * 0.3);
		iris = mix(iris, gold_col, (1.0 - smoothstep(0.32, 0.55, r)) * smoothstep(0.24, 0.33, r) * 0.45);
		iris = mix(iris, eyes_ring_col, smoothstep(0.76, 0.97, r));
		iris = mix(iris, vec3(0.02, 0.02, 0.025), 1.0 - smoothstep(0.25, 0.3, r));
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		// the upper lid's soft, warm shadow over the eye
		col *= mix(vec3(1.0), vec3(0.72, 0.62, 0.58), smoothstep(-0.0038, 0.0, q.y - up));
		// catchlights: a round one up toward the light, a small soft one low
		vec2 g1 = ic + vec2(-0.0033 * side, 0.0041);
		vec2 g2 = ic + vec2(0.0035 * side, -0.0036);
		float glint = inside(length(q - g1) - 0.0021);
		glint = max(glint, inside(length(q - g2) - 0.0008) * 0.6);
		col = mix(col, vec3(1.0), glint * in_iris);
		cov = inside(din);
		wet = cov * (1.0 - 0.85 * smoothstep(-0.0045, 0.0, q.y - up));
	}
	// the liner: soft warm brown along the upper lash line, fuller toward the outer corner and smudged a little past
	// it, lifting softly
	float lw = mix(0.0016, 0.0034, smoothstep(-0.6, 1.0, t));
	float liner = soft_in(abs(q.y - up - lw * 0.5) - lw * 0.55, 0.0005) * (1.0 - smoothstep(W * 0.98, W * 1.03, abs(q.x)));
	{
		vec2 a = vec2(W * 0.8, lid_up(0.8) + 0.0012);
		vec2 b = vec2(W + 0.0038, tilt(1.0) + 0.0028);
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		liner = max(liner, soft_in(seg_d(q, a, b) - mix(0.0016, 0.0003, hk), 0.0005));
	}
	// the lash line itself, dark and fine, under the liner
	float lash = band(q.y - up - 0.0006, 0.0007) * (1.0 - smoothstep(W * 0.96, W * 1.01, abs(q.x)));
	// lashes: full, fine strokes curling up and out, longest at the outer corner
	for (int k = 0; k < 9; k++) {
		float tk = -0.25 + 0.14 * float(k);
		vec2 a = vec2(tk * W, lid_up(tk) + 0.0012);
		vec2 dir = normalize(vec2(0.3 + 0.8 * max(tk, 0.0), 1.0));
		float len = 0.0024 + 0.0020 * smoothstep(-0.2, 0.95, tk);
		vec2 b = a + dir * len;
		vec2 m = (a + b) * 0.5 + vec2(dir.y, -dir.x) * -0.0004;
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		float d = min(seg_d(q, a, m), seg_d(q, m, b));
		lash = max(lash, inside(d - mix(0.00055, 0.0001, hk)) * 0.95);
	}
	// the lower lash line: a soft brown smudge on the outer two thirds, a few short lashes at the corner
	float low_line = band(q.y - lo + 0.0005, 0.0006) * smoothstep(-0.5, 0.4, t) * (1.0 - smoothstep(W * 0.95, W * 1.02, abs(q.x))) * 0.5;
	for (int k = 0; k < 3; k++) {
		float tk = 0.5 + 0.18 * float(k);
		vec2 a = vec2(tk * W, lid_lo(tk) - 0.0004);
		vec2 b = a + vec2(0.0008, -0.0012);
		low_line = max(low_line, inside(seg_d(q, a, b) - 0.00028) * 0.55);
	}
	col = mix(col, liner_col, liner * 0.85 * (1.0 - cov * 0.0));
	cov = max(cov, liner * 0.85);
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	wet *= 1.0 - max(lash, liner);
	col = mix(col, liner_col * 1.1, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// soft contour: the sides of the face, under the cheekbones, the temples, along the jaw
	c *= 1.0 - 0.045 * smoothstep(0.068, 0.104, ax) * smoothstep(0.02, -0.08, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	c *= 1.0 - 0.04 * smoothstep(0.075, 0.1, ax) * smoothstep(0.02, 0.06, f.y);
	c *= 1.0 - 0.05 * gs(vec2(ax - 0.072, f.y + 0.034), vec2(0.022, 0.015));
	// the golden glow: light on the forehead, down the bridge of the nose, high on the cheekbones, the bow of the lip,
	// the chin
	vec3 gl = glow_col * 0.06;
	c = mix(c, c * 1.07 + gl, gs(vec2(f.x, f.y - 0.058), vec2(0.03, 0.022)) * 0.45);
	c = mix(c, c * 1.08 + gl, gs(vec2(f.x, f.y + 0.006), vec2(0.0032, 0.022)) * 0.45);
	c = mix(c, c * 1.07 + gl, gs(vec2(f.x, f.y - NOSE_Y), vec2(0.0034, 0.003)) * 0.4);
	c = mix(c, c * 1.09 + gl * 1.2, gs(vec2(ax - 0.061, f.y - 0.002), vec2(0.017, 0.0065)) * 0.55);
	c = mix(c, c * 1.05 + gl, gs(vec2(f.x, f.y - CHIN_Y + 0.003), vec2(0.012, 0.008)) * 0.35);
	// a warm flush over the apples of her cheeks (lifted by the smile), a touch over the nose
	float bl = gs(vec2(ax - 0.05, f.y + 0.022), vec2(0.022, 0.015));
	c = mix(c, blush_col, bl * 0.2);
	c = mix(c, blush_col, gs(vec2(f.x, f.y - NOSE_Y - 0.004), vec2(0.014, 0.008)) * 0.1);
	// a faint dusting of freckles over her nose and the tops of her cheeks (they melt into a tint far off)
	{
		vec2 fq = vec2(f.x, f.y) / 0.0036;
		vec2 cell = floor(fq);
		float fw = max(fwidth(fq.x), 1e-4);
		float region = exp(-pw(f.x / 0.02, 2.0) - pw((f.y + 0.014) / 0.011, 2.0)) * 0.9
				+ exp(-pw((ax - 0.044) / 0.02, 2.0) - pw((f.y + 0.012) / 0.012, 2.0)) * 0.55;
		float fr = 0.0;
		for (int i = -1; i <= 1; i++) {
			for (int j = -1; j <= 1; j++) {
				vec2 cc = cell + vec2(float(i), float(j));
				float h = h3(vec3(cc, 3.0));
				if (h < region * 0.45) {
					vec2 o = cc + 0.5 + (vec2(h3(vec3(cc, 7.0)), h3(vec3(cc, 11.0))) - 0.5) * 0.7;
					float rr = mix(0.09, 0.17, h3(vec3(cc, 13.0)));
					float dd = length(fq - o) - rr;
					fr = max(fr, (1.0 - smoothstep(-fw, fw, dd)) * mix(0.35, 0.75, h3(vec3(cc, 17.0))));
				}
			}
		}
		float far = smoothstep(0.25, 0.7, fw);
		fr = mix(fr, region * 0.05, far);
		c = mix(c, freckles_col, fr * 0.38);
	}
	// the nose: the sides of the bridge softly shaded, a shade under the tip, the nostrils barely there
	c *= 1.0 - 0.06 * gs(vec2(ax - 0.0074, f.y + 0.004), vec2(0.0034, 0.02)) * smoothstep(NOSE_Y - 0.002, NOSE_Y + 0.01, f.y);
	c *= 1.0 - 0.1 * gs(vec2(f.x, f.y - NOSE_Y + 0.0092), vec2(0.0072, 0.0022));
	c = mix(c, c * vec3(0.66, 0.52, 0.48), soft_in(length((vec2(ax, f.y) - vec2(0.0056, NOSE_Y - 0.0064)) / vec2(0.0021, 0.0010)) - 1.0, 0.25) * 0.3);
	c *= 1.0 - 0.06 * gs(vec2(ax - 0.0114, f.y - NOSE_Y + 0.0026), vec2(0.0018, 0.0036));
	// the eyes' surroundings: a soft warm wash on the lids, deepest in the crease and at the outer corner; light under
	// the brow; a soft lift of the smile under each eye
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float cy = crease_y(lt);
	float on_lid = smoothstep(0.0, 0.0006, q.y - lid_up(lt)) * (1.0 - smoothstep(cy - 0.0004, cy + 0.0018, q.y)) * (1.0 - smoothstep(1.02, 1.25, abs(q.x / EYE_W - 0.05)));
	c = mix(c, lids_col * 1.06, on_lid * mix(0.2, 0.45, smoothstep(-0.6, 1.0, lt)));
	float crease = band(q.y - cy, 0.0006) * (1.0 - smoothstep(0.55, 1.05, abs(lt - 0.05))) * (1.0 - smoothstep(0.95, 1.05, abs(q.x / EYE_W)));
	c = mix(c, lids_col * 0.7, crease * 0.5);
	float smoke = gs(vec2(q.x - EYE_W * 0.95, q.y - 0.003), vec2(0.008, 0.0055));
	c = mix(c, liner_col * 1.4, smoke * 0.18);
	c = mix(c, c * 1.07 + vec3(0.03, 0.025, 0.02), gs(vec2(q.x - 0.004, q.y - 0.0185), vec2(0.016, 0.0045)) * 0.45);
	c *= 1.0 - 0.05 * gs(vec2(q.x + 0.002, q.y - lid_lo(lt) + 0.0045), vec2(0.015, 0.0026));
	// brows: a few shades darker than her hair, softly straight (a whisper of lift two thirds along), a soft feathered
	// start, thinning to a fine tail; drawn as fine hairs, no hard outline
	vec2 bq = vec2(ax - EYE.x - 0.0012, f.y - EYE.y - 0.0238);
	float bt = bq.x / 0.0272;
	float arch = 0.0024 * exp(-pw((bt - 0.35) / 0.8, 2.0)) - 0.0019 * smoothstep(0.6, 1.1, bt) + 0.0004 * bt;
	float by = bq.y - arch;
	float bw = mix(0.0051, 0.0015, smoothstep(-0.3, 1.05, bt)) * (0.76 + 0.24 * smoothstep(-1.08, -0.6, bt));
	float ang = mix(1.25, -0.05, smoothstep(-0.95, -0.25, bt));
	vec2 hd2 = vec2(cos(ang), sin(ang));
	float across = dot(vec2(bq.x, by), vec2(-hd2.y, hd2.x));
	float alongb = dot(vec2(bq.x, by), hd2);
	float hs = across * 5600.0 + 2.2 * n3(vec3(alongb * 900.0, across * 300.0, 4.0));
	float hairs = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(hs)) * (0.55 + 0.45 * n3(vec3(alongb * 1500.0, floor(hs / 6.2832), 7.0)));
	float far_b = smoothstep(0.35, 1.2, fwidth(hs));
	hairs = mix(hairs, 0.5, far_b);
	float edge = abs(by) / bw + 0.32 * (hairs - 0.5) * (1.0 - far_b);
	float brow = (1.0 - smoothstep(0.45, 1.15, edge)) * smoothstep(-1.12, -0.6, bt + 0.2 * (hairs - 0.5)) * (1.0 - smoothstep(0.72, 1.06, bt));
	brow *= 0.6 + 0.4 * hairs;
	brow *= mix(0.58, 0.96, smoothstep(-0.95, -0.25, bt)) * mix(1.0, 0.76, smoothstep(0.5, 1.0, bt));
	c = mix(c, mix(brows_col * 1.22, brows_col * 0.85, hairs), clamp(brow, 0.0, 1.0) * 0.9);
	float wet;
	vec4 e = eye(q, side, wet);
	c = mix(c, e.rgb, e.a);
	rough = mix(rough, 0.16, wet);
	spec = mix(spec, 0.5, wet);
	// the mouth: a wide, bright, open smile, her top teeth showing between soft rose lips
	float mx = f.x / MOUTH_W;
	float yt = mouth_top(f.x);
	float yb = mouth_bot(f.x);
	float yu = lip_top(f.x);
	float yl = lip_bot(f.x);
	float am = abs(mx);
	float in_m = soft_in(am - 1.0, 0.02);
	// the lips: the upper a shade deeper, the lower fuller with a soft sheen; a fine light edge along the bow
	float up_l = soft_in(f.y - yu, 0.00025) * inside(yt - f.y) * in_m;
	float lo_l = soft_in(yl - f.y, 0.0003) * inside(f.y - yb) * in_m;
	c = mix(c, c * 1.06 + vec3(0.035, 0.03, 0.025), band(f.y - yu - 0.0005, 0.00045) * smoothstep(0.85, 0.2, am) * 0.5);
	vec3 lu = mix(lips_col * 0.9, lips_dark_col, smoothstep(yt + 0.0015, yt, f.y) * 0.4);
	vec3 ll = mix(lips_col * 1.02, lips_dark_col, smoothstep(yb - 0.0014, yb, f.y) * 0.35);
	ll = mix(ll, lips_col * 0.84, smoothstep(yl + 0.0016, yl, f.y) * 0.35);
	c = mix(c, lu, up_l * 0.86);
	c = mix(c, ll, lo_l * 0.84);
	c = mix(c, vec3(1.0, 0.92, 0.9), gs(vec2(f.x + 0.003, f.y - (yb + yl) * 0.5 - 0.0006), vec2(0.0062, 0.0014)) * 0.3 * lo_l);
	if (lo_l > 0.4) { rough = 0.3; spec = 0.55; }
	if (up_l > 0.4) { rough = 0.38; spec = 0.48; }
	// the opening: the top teeth, their edges following the lower lip's curve; the mouth dark under them and in its
	// corners
	float od = max(f.y - yt, yb - f.y);
	float in_o = inside(od) * in_m;
	if (in_o > 0.0) {
		float te = MOUTH_Y - 0.0029 + 0.0086 * mx * mx;
		// round the arch: each tooth a little narrower toward the corners (as seen)
		float b0 = 0.0;
		float b1 = 0.0062;
		float k = 0.0;
		float bnd[6] = float[6](0.0062, 0.0111, 0.0153, 0.0187, 0.0215, 0.0237);
		for (int i = 0; i < 6; i++) { if (ax > bnd[i]) { b0 = bnd[i]; k = float(i + 1); } }
		b1 = k < 5.5 ? bnd[int(min(k, 5.0))] : 0.026;
		float tw = clamp((ax - b0) / max(b1 - b0, 1e-4), 0.0, 1.0);
		float xg = min(abs(ax - b0), abs(ax - b1));
		vec3 tc = teeth_col * (0.92 + 0.1 * sin(tw * 3.1416));
		// the incisors' edges a touch translucent; each tooth's tip softly rounded
		float edge_y = te + 0.0005 * (1.0 - sin(tw * 3.1416)) * step(0.5, k);
		tc = mix(tc, tc * vec3(0.88, 0.91, 0.96), smoothstep(edge_y + 0.0016, edge_y, f.y) * 0.35);
		// (the gaps between them only a faint line, fading toward the corners)
		tc *= 1.0 - 0.3 * band(xg, 0.0002) * (1.0 - smoothstep(0.4, 0.8, am));
		tc *= 1.0 - 0.5 * smoothstep(0.5, 1.0, am);
		// (the upper lip's shadow on them)
		tc *= 1.0 - 0.3 * smoothstep(-0.0024, 0.0, f.y - yt);
		float tooth = inside(edge_y - f.y);
		vec3 dark = mouth_col * (1.0 - 0.35 * smoothstep(0.3, 0.9, am));
		// a glimpse of the lower teeth's tips just over the lower lip, in the middle
		float lower_t = inside(yb + 0.001 - f.y) * (1.0 - smoothstep(0.25, 0.55, am));
		dark = mix(dark, teeth_col * 0.5, lower_t * 0.35);
		vec3 mc = mix(dark, tc, tooth);
		mc = mix(mc, mouth_col * 0.6, smoothstep(0.75, 0.99, am));
		c = mix(c, mc, in_o);
		if (in_o > 0.5) { rough = 0.75; spec = 0.12; }
		if (tooth * in_o > 0.5 && am < 0.6) { rough = 0.28; spec = 0.45; }
	}
	// the line round the opening, and the corners tucked in
	c = mix(c, mouth_col * 0.95, band(od, 0.0003) * step(am, 1.0) * 0.5);
	vec2 cq = vec2(ax - MOUTH_W, f.y - (MOUTH_Y + 0.0062));
	c = mix(c, lips_dark_col * 0.7, inside(length(cq / vec2(1.0, 1.3)) - 0.0009) * 0.6);
	c *= 1.0 - 0.08 * gs(vec2(ax - MOUTH_W - 0.0026, f.y - MOUTH_Y - 0.0066), vec2(0.0024, 0.0034));
	// the smile's soft line from the nose's wings, lit on the cheek's side
	{
		float fx = 0.024 + 0.012 * smoothstep(-0.035, -0.07, f.y);
		float wy = smoothstep(-0.028, -0.038, f.y) * smoothstep(-0.085, -0.07, f.y);
		c *= 1.0 - 0.06 * exp(-pw((ax - fx + 0.001) / 0.0024, 2.0)) * wy;
	}
	// (the soft fold under the lower lip, shaded)
	c *= 1.0 - 0.07 * gs(vec2(f.x, f.y - lip_bot(0.0) + 0.0046), vec2(0.012, 0.0024));
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.5;
	float spec = 0.42;
	vec3 back = vec3(0.0);
	float fill = 0.0;
	float rim = 0.2;
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	NORMAL = nv;
	vec3 q = rp - DC;
	if (part < 0.5) {
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		// a soft warm fill on the side away from the sun: the shadow side of the face reads as skin in shade, with a
		// golden warmth, not a muddy patch
		back = vec3(0.7, 0.6, 0.52);
		if (q.y > -0.175 && q.z > 0.02 && abs(q.x) < 0.135) {
			c = face(c, rp, rough, spec);
		}
		if (q.y < -0.1) {
			c *= 1.0 - 0.06 * smoothstep(-0.128, -0.118, q.y) * smoothstep(-0.1, -0.112, q.y) * smoothstep(-0.02, 0.04, q.z);
		}
		// (down the neck, drawn exactly as the body draws her skin by where its sheath takes over (model y 1.95: q.y
		// -0.130 here), so the two meet without a line; above that, the face's warm fill, so the shaded side of the
		// neck stays a clean warm skin tone, never a grey-violet one)
		float nk = smoothstep(-0.104, -0.127, q.y);
		vec3 mp = PIVOT + (rp - PIVOT) * GROW;
		c = mix(c, skin_col * (0.98 + 0.03 * n3(mp * 140.0)), nk);
		back = mix(back, skin_col * vec3(0.5, 0.2, 0.15) * 0.4, nk);
		rough = mix(rough, 0.55, nk);
		spec = mix(spec, 0.4, nk);
		if (q.y > -0.14) {
			float az = at2(abs(q.x), q.z);
			// (a clean edge: only the faintest unevenness along it, and a soft shade of the hair's own colour just inside)
			float line = hairline(az) - sweep_drop(az);
			float hl = smoothstep(line - 0.008, line + 0.002, q.y);
			c = mix(c, mix(c, mix(hair_dark_col, hair_col, 0.7), 0.7), hl * hl * 0.75);
		}
		rim = mix(0.15, 0.12, nk);
		// (a little warm light of its own under the jaw and down the neck, fading out where the body's skin takes over:
		// in the jaw's shadow the sky alone left it a grey-violet)
		vec3 wn = (INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz;
		float under = smoothstep(-0.25, -0.65, wn.y) * smoothstep(-0.07, -0.095, q.y);
		fill = 0.12 * max(vcol.a < 0.75 ? 1.0 : 0.0, under) * (1.0 - nk);
	} else {
		// honey-blonde hair: fine strands along each lock, each lock its own tone, lighter sun-streaks through it, a
		// warm golden sheen across
		float seed = vcol.r;
		bool cap = vcol.a < 0.5;
		bool shingle = vcol.a > 0.5 && vcol.a < 0.7;
		bool fall = part > 1.5;
		vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		vec3 hc;
		float shine = 0.0;
		float top = fall ? 0.2 : smoothstep(-0.02, 0.12, q.y);
		if (cap) {
			// the hair over her head: one smooth surface, the strands drawn on it. From the parting they flow away either
			// side along great circles toward a point low behind each ear (over her crown, and from the parting's front
			// across the corners of her forehead and down past the temples: the curtains); at the back they fall straight
			vec3 nq = unit(q, vec3(0.0, 1.0, 0.0));
			float sp = dot(nq, PART_N);
			float sx = sp > 0.0 ? -1.0 : 1.0;
			vec3 tq = normalize(vec3(sx * 0.55, -0.8, -0.05));
			vec3 b1 = normalize(cross(tq, vec3(0.0, 1.0, 0.0)));
			vec3 b2 = cross(tq, b1);
			float lonT = at2(dot(nq, b2), dot(nq, b1));
			float latT = asin(clamp(dot(nq, tq), -1.0, 1.0));
			float wb = smoothstep(-0.05, -0.5, nq.z) * smoothstep(0.85, 0.45, nq.y);
			// across (in strands) and along, for the flow from the parting and for the straight fall at the back
			float ua = lonT / 6.2832 * 330.0 + 1.2 * sin(latT * 7.0 + lonT * 2.0);
			float va = latT * 2.0;
			float ub = (at2(nq.x, nq.z) / 6.2832 + 0.5) * 240.0 + 1.0 * sin(q.y * 50.0);
			float vb = q.y * 14.0;
			float sd2 = sx * 3.0;
			float fa = fwidth(ua);
			float fb = fwidth(ub);
			// fine strands, two sizes
			float g1 = h3(vec3(floor(ua), sd2, 5.0)) * (0.8 + 0.2 * sin(fract(ua) * 3.1416));
			float g2 = h3(vec3(floor(ub), 7.0, 1.0)) * (0.8 + 0.2 * sin(fract(ub) * 3.1416));
			g1 = mix(g1, 0.5, smoothstep(0.3, 0.9, fa));
			g2 = mix(g2, 0.5, smoothstep(0.3, 0.9, fb));
			float h1 = mix(h3(vec3(floor(ua * 2.3), sd2, 9.0)), 0.5, smoothstep(0.15, 0.45, fa));
			float h2 = mix(h3(vec3(floor(ub * 2.3), 2.0, 9.0)), 0.5, smoothstep(0.15, 0.45, fb));
			float fine = mix(0.65 * g1 + 0.35 * h1, 0.65 * g2 + 0.35 * h2, wb);
			// soft lock-sized shading and the sun-streaks: long, along the strands
			float lk = mix(n3(vec3(ua / 16.0, va * 1.5, sd2)), n3(vec3(ub / 16.0, vb, 4.0)), wb);
			float st = mix(n3(vec3(ua / 7.0, va * 0.9, sd2 + 11.0)), n3(vec3(ub / 7.0, vb * 0.6, 13.0)), wb);
			float fs = mix(step(0.8, h3(vec3(floor(ua * 0.5), sd2, 6.0))) * (1.0 - smoothstep(0.3, 0.9, fa)),
					step(0.8, h3(vec3(floor(ub * 0.5), 3.0, 6.0))) * (1.0 - smoothstep(0.3, 0.9, fb)), wb);
			hc = mix(hair_dark_col, hair_col, 0.84 + 0.16 * lk);
			hc *= 0.92 + 0.14 * fine;
			hc = mix(hc, hair_light_col, 0.1 + 0.08 * wb + 0.12 * smoothstep(0.3, 1.0, fa));
			hc = mix(hc, hair_light_col * (0.92 + 0.08 * fine), clamp(smoothstep(0.6, 0.82, st) * 0.45 + fs * 0.35, 0.0, 0.6));
			// the parting: a soft groove, the hair a little deeper in it, the faintest line of scalp
			float pd = abs(sp);
			float on_part = smoothstep(-0.02, 0.04, dot(cross(PART_A, nq), PART_N)) * smoothstep(-0.02, 0.04, dot(cross(nq, PART_B), PART_N));
			hc = mix(hc, mix(hair_dark_col, hair_col, 0.5), (1.0 - smoothstep(0.004, 0.03, pd)) * on_part * 0.45);
			hc = mix(hc, skin_col * vec3(0.9, 0.8, 0.72), (1.0 - smoothstep(0.0012, 0.0045, pd)) * on_part * 0.4);
			// at the hairline the hair thins: a little of the skin through it
			float az = at2(abs(q.x), q.z);
			float hl0 = hairline(az) - sweep_drop(az);
			hc = mix(hc, mix(hc, skin_col, 0.25), (1.0 - smoothstep(0.003, 0.014, q.y - hl0)) * 0.6 * (1.0 - smoothstep(0.75, 1.0, az)));
			// the sheen: a soft band across the strands (Kajiya-Kay along the flow), never a hot spot
			vec3 t1 = strand_dir(VERTEX, nv, latT);
			vec3 down = (VIEW_MATRIX * (MODEL_MATRIX * vec4(0.0, -1.0, 0.0, 0.0))).xyz;
			vec3 t2 = unit(down - nv * dot(down, nv), vec3(0.0, 1.0, 0.0));
			vec3 tf = unit(mix(t1 * sign(dot(t1, t2) + 1e-4), t2, wb), t2);
			shine = (kk(tf, nv, vv, lv, -0.05, 60.0) * 0.7 + kk(tf, nv, vv, lv, 0.08, 16.0) * 0.3) * (0.7 + 0.5 * fine);
		} else {
			float along = UV.y;
			float expo;
			float s;
			if (shingle) {
				expo = UV2.x;
				s = UV.x * 24.0;
			} else {
				float upn = sin(UV.x * 6.2832);
				expo = fall ? mix(0.7, 1.0, smoothstep(-0.6, 0.6, upn)) : smoothstep(-0.85, 0.75, upn);
				s = UV.x * (vcol.r > 0.25 && vcol.r < 0.35 ? 120.0 : 36.0);
			}
			float wob = 0.35 * sin(along * 7.0 + seed * 9.0) + 0.15 * sin(along * 17.0 + seed * 4.0);
			float sw = s + wob * 0.25;
			float fw = fwidth(s);
			float si = floor(sw);
			float sf = fract(sw);
			float sa = h3(vec3(si, seed * 23.0, 1.0));
			float sb = h3(vec3(si + 1.0, seed * 23.0, 1.0));
			float sv = mix(sa, sb, smoothstep(0.75, 1.0, sf)) * (0.82 + 0.18 * sin(sf * 3.1416));
			float f1 = mix(sv, 0.5, smoothstep(0.3, 0.9, fw));
			float sw2 = s * 2.0 - wob * 0.4;
			float f2 = h3(vec3(floor(sw2), seed * 7.0, 4.0));
			f2 = mix(f2, 0.5, smoothstep(0.15, 0.45, fw));
			float strand = 0.65 * f1 + 0.35 * f2;
			float tone = 0.94 + 0.12 * h3(vec3(seed * 17.0, 3.0, 1.0));
			hc = mix(hair_dark_col, hair_col, 0.8 + 0.2 * expo) * tone;
			hc *= 0.88 + 0.2 * strand;
			// sun-streaks: some locks lighter all along, fine lighter strands through every one (fading into a tint far
			// off), the lengths lightest
			float sun = step(0.72, h3(vec3(seed * 31.0, 5.0, 2.0))) * 0.35;
			float ss = h3(vec3(floor(sw * 0.5), seed * 13.0, 6.0));
			float fine_s = smoothstep(0.62, 0.8, ss) * (1.0 - smoothstep(0.3, 0.9, fw));
			hc = mix(hc, hair_light_col * (0.9 + 0.1 * strand), clamp(sun + fine_s * 0.55 + smoothstep(0.3, 1.0, fw) * 0.12, 0.0, 0.7) * expo);
			if (!fall) { hc *= 0.86 + 0.14 * smoothstep(0.0, 0.22, along); }
			hc *= mix(0.8, 1.0, expo);
			if (fall) { hc = mix(hc, hair_light_col * 0.85, smoothstep(0.45, 1.0, along) * 0.2); }
			// (a little shade where the long hair comes out from under the hair over her head)
			if (fall) { hc *= 1.0 - 0.14 * smoothstep(1.985, 2.045, rp.y); }
			vec3 tn = strand_dir(VERTEX, nv, along);
			shine = (kk(tn, nv, vv, lv, -0.06, 80.0) * 0.7 + kk(tn, nv, vv, lv, 0.1, 22.0) * 0.3) * (0.55 + 0.6 * strand) * expo;
		}
		hc = mix(hc, hair_light_col * 0.7, top * 0.06);
		hc += hair_light_col * vec3(1.0, 0.95, 0.85) * shine * 0.36;
		c = min(hc, vec3(0.9));
		rough = 0.45;
		spec = 0.3;
		back = hair_col * 0.3;
		rim = 0.3;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	EMISSION = pow(skin_col * vec3(1.0, 0.9, 0.8), vec3(2.2)) * fill;
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
