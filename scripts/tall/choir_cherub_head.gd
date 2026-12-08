# The Choir Cherub's head (her character is scripts/tall/choir_cherub.gd: a white choir robe with a ruff and a red
# ribbon, an open red songbook in her hands, a gold ring halo with little musical notes, soft round wings). An original
# face built from general traits (no one's likeness), at the same scale and in the same way as glass_saint_head.gd and
# liora_head.gd (design-space growing, the shell), every piece skinned by tall_kit.gd's Bag. Model space at rest:
# KayKit units, +Z her front, +X her left.
#
# The face: a grown woman in a cherub's style, singing her heart out. Youthful and round-cheeked: a rounder face than the
# other women's (fuller cheeks, the jaw tapering later into a soft round U chin, jaw_sculpt.gd about 125 degrees), big
# rosy apples lifted by her song, a small button nose with a softly upturned tip; bright sky-blue eyes, the lower lids
# lifted by her smile (happy eyes), full lashes, softly raised golden-brown brows; her mouth open mid-song: a joyful
# rounded "ah", rosy lips, a glimpse of her top teeth, the tongue low in the mouth. Fair rosy skin, round pink blush on
# her cheeks.
# The hair: a cloud of golden curls to her jaw. ONE smooth shell over her head (_bob: over the skull, then hanging at the
# sides and back to a rounded edge that rolls under; gently lumpy so its outline is a soft cloud), every curl drawn and
# lightly bumped by the shader (a 3D cell pattern on the shell's rest position: each cell one ringlet seen end on, a
# spiral groove round a soft dome, darker between curls); no lock strips. A small red satin bow on her left.
# What moves: nothing; everything rides the head bone.
#
#   add(sk, role, palette)  face, neck and hair on the skeleton (palette overrides PALETTE keys)
#   hull()                  head and hair points above y 1.97 in head-bone space (crowns fit to it)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const JS = preload("res://scripts/tall/jaw_sculpt.gd")

# As the other tall heads: the head and its hair are BUILT in a design space (head centre DC) and grown GROW times
# about PIVOT (above the crown), so the chin comes down toward the neck. The shader shrinks rest positions back.
const DC := Vector3(0.0, 2.1015, 0.014)
const DR := Vector3(0.1165, 0.162, 0.147)
const NECK := [[1.84, 0.083], [1.9, 0.078], [1.918, 0.0665], [1.95, 0.0635], [2.04, 0.063]]
const GROW := 1.05
const PIVOT := Vector3(0.0, 2.4, 0.014)
const HEAD_C := PIVOT + (DC - PIVOT) * GROW
const HEAD_R := DR * GROW


static func grow(p: Vector3) -> Vector3:
	return PIVOT + (p - PIVOT) * GROW


# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#f9dccd",
	"hair": "#f0cc8c", "hair_dark": "#b4834c", "hair_light": "#fff4dc", "hair_gold": "#f8dca4",
	"eyes": "#4a95e0", "eyes_ring": "#1b3f78", "eyes_hi": "#a8dcff",
	"brows": "#9a6430", "lashes": "#3a2416", "lids": "#e8aaa6",
	"lips": "#e86e7c", "lips_dark": "#b03e52", "blush": "#ff8c9a",
	"teeth": "#fff8f0", "mouth": "#6a1e2e", "tongue": "#ec7d8a",
	"bow": "#d8243a", "bow_dark": "#7e0f22",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_HAIR := 1.0      # the curls (design space, grown)
const P_BOW := 3.0       # the red bow (design space, grown)

const EYE := Vector2(0.0405, 0.0062)    # an eye's middle from DC (x out from the nose)
const EYE_W := 0.0262                    # an eye's half width (large)
const NOSE_Y := -0.0285
const MOUTH_Y := -0.0590
const MOUTH_W := 0.0228
const CHIN_Y := -0.1035
const CHIN_TIP := 0.6
const CHIN_FILL := 0.24
const CHIN_LO := -0.1105

# The hairline: its height (from DC) by the SIGNED angle round the head (0 the front, + her left, - her right, +-PI the
# back), one smooth curve (K.curve; the same sum in the shader's `hairline`). A soft rounded brow line, a little
# higher in the middle; at the temples it runs down in front of the ears (the curls hang over it there).
const HAIRLINE := [[-4.08, -0.085], [-3.1416, -0.092], [-2.2, -0.085], [-1.7, -0.066], [-1.45, -0.038], [-1.25, -0.004],
		[-1.05, 0.024], [-0.85, 0.043], [-0.6, 0.057], [-0.3, 0.066], [0.0, 0.068], [0.3, 0.066], [0.6, 0.057],
		[0.85, 0.043], [1.05, 0.024], [1.25, -0.004], [1.45, -0.038], [1.7, -0.066], [2.2, -0.085], [3.1416, -0.092],
		[4.08, -0.085]]

# The curls' lower edge where they hang free (from DC, by |angle|): from the temples (where the hang starts, at the
# hairline) down past her cheeks to her jaw, lowest at the nape.
const HANG_FROM := 1.1
const YBOT := [[1.1, 0.02], [1.3, -0.06], [1.55, -0.112], [1.9, -0.142], [2.4, -0.154], [3.1416, -0.158]]
const RINGLETS := 18      # the bob's soft ringlets round her head (a whole number, so they close round)
const SWELL_A := 9        # the crown's soft swells: round...
const SWELL_E := 11.0     # ...and up

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var _r := role
	var one := material(false, palette)
	var two := material(true, palette)
	K.put(sk, "CherubHead_Skin", _skin_mesh(), one)
	K.put(sk, "CherubHead_Hair", _hair_mesh(), two)
	K.put(sk, "CherubHead_Bow", _bow_mesh(), two)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for m in [_skin_mesh(), _hair_mesh()]:
		for p: Vector3 in (m as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache["hull"] = out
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


# ---- the singing mouth (the same curves are in SHADER). m = x / MOUTH_W. The opening runs between mouth_top (the upper
# lip's lower edge) and mouth_bot (the lower lip's upper edge), meeting at the corners 5.2 mm above MOUTH_Y: a round,
# joyful "ah", wider than tall, the corners lifted.
static func _m(x: float) -> float:
	return clampf(x / MOUTH_W, -1.0, 1.0)


static func mouth_top(x: float) -> float:
	var m := _m(x)
	return MOUTH_Y + 0.0036 + 0.0016 * m * m


static func mouth_bot(x: float) -> float:
	var m := _m(x)
	return MOUTH_Y - 0.0114 + 0.0166 * m * m


# The upper lip's top (its border with the skin, a soft cupid's bow) and the lower lip's bottom (fuller).
static func lip_top(x: float) -> float:
	var m := _m(x)
	var ax := absf(x)
	var bw := 0.0038 + 0.0010 * exp(-pow((ax - 0.0050) / 0.0032, 2.0)) - 0.0006 * exp(-pow(x / 0.0019, 2.0))
	return mouth_top(x) + bw * pow(maxf(1.0 - m * m, 0.0), 0.5)


static func lip_bot(x: float) -> float:
	var m := _m(x)
	return mouth_bot(x) - 0.0070 * pow(maxf(1.0 - m * m, 0.0), 0.6)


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


# Her lower jaw: the angle under each ear about 125 degrees in profile; a round face, so the jawline runs wider and
# tapers later into a broad soft U chin a little behind her lower lip; a clean under-chin back to the neck.
const JAW := {
	"gon": Vector2(-0.012, -0.0695), "con": Vector2(-0.0244, -0.0245),
	"chin": Vector3(0.0, -0.0935, 0.1035), "chin_r": Vector3(0.027, 0.019, 0.019),
	"gw": 0.07, "cw": 0.026, "cheek_w": 0.116, "cheek_h": 0.056, "k": 0.017, "kc": 0.02, "ko": 0.022,
	"top": -0.015, "back": -0.06,
}


static func _head_r0(d: Vector3) -> Vector3:
	var p := Vector3(d.x * DR.x, d.y * DR.y * (0.83 if d.y < 0.0 else 0.955), d.z * DR.z)
	var front := smoothstep(-0.3, 0.7, d.z)
	var back := smoothstep(0.1, -0.7, d.z)
	var sq := absf(d.x) * absf(d.z) * 4.0
	p.x *= 1.0 + 0.05 * sq * smoothstep(-0.3, 0.2, d.y) - 0.04 * smoothstep(0.6, 0.95, absf(d.x)) * smoothstep(-0.2, 0.5, d.y)
	p.x *= 1.0 - 0.07 * smoothstep(0.0, 0.75, d.y)
	p.z *= 1.0 + 0.07 * back * exp(-pow((d.y - 0.12) / 0.45, 2.0))
	p.z *= 1.0 - 0.2 * back * smoothstep(-0.25, -0.85, d.y)
	p.z *= 1.0 - 0.025 * front * smoothstep(0.3, 0.8, d.y)
	p.x *= 1.0 - 0.04 * exp(-pow((absf(d.x) - 0.72) / 0.18, 2.0) - pow((d.y - 0.3) / 0.22, 2.0)) * smoothstep(-0.1, 0.4, d.z)
	# the jaw: a round face: full cheeks held lower, then a gentle taper into the soft chin
	var low := clampf(-d.y / 0.95, 0.0, 1.0)
	var nar := pow(smoothstep(0.08, 1.0, low), 1.3)
	p.x *= 1.0 - 0.46 * nar * (0.55 + 0.45 * front)
	p.x *= 1.0 - 0.05 * smoothstep(0.1, 0.45, low) * (0.55 + 0.45 * front)
	p.z *= 1.0 - 0.07 * pow(low, 2.0) * front
	var lift_u := smoothstep(0.66, -0.2, d.z) * (1.0 - 0.55 * smoothstep(0.4, 0.8, absf(d.x)) * smoothstep(-0.15, 0.2, d.z))
	p.y *= 1.0 - 0.5 * lift_u * smoothstep(-0.2, -0.8, d.y)
	var jaw := exp(-pow((d.y + 0.6) / 0.26, 2.0)) * exp(-pow((d.z - 0.15) / 0.45, 2.0))
	p.x += 0.0015 * signf(d.x) * jaw * smoothstep(0.2, 0.6, absf(d.x))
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
		# the nose: small, a soft low bridge to a round button tip turned up a touch; neat round wings
		var nb := smoothstep(0.02, 0.004, y) * smoothstep(NOSE_Y - 0.004, NOSE_Y + 0.008, y)
		var rise := clampf((0.01 - y) / (0.01 - NOSE_Y), 0.0, 1.0)
		z += (0.0012 + 0.0074 * pow(rise, 1.25)) * exp(-pow(x / (0.0064 + 0.0018 * rise), 2.0)) * nb
		z += 0.0084 * g2(x, y - NOSE_Y - 0.0012, 0.0080, 0.0072)
		z += 0.0036 * (g2(x - 0.0094, y - NOSE_Y + 0.0026, 0.0052, 0.0048) + g2(x + 0.0094, y - NOSE_Y + 0.0026, 0.0052, 0.0048))
		z -= 0.0016 * g2(x, y - NOSE_Y + 0.0088, 0.011, 0.0028)
		# the philtrum: two soft ridges from under the nose to the bow's peaks
		var ph := smoothstep(NOSE_Y - 0.008, NOSE_Y - 0.012, y) * smoothstep(lip_top(0.0) - 0.001, lip_top(0.0) + 0.004, y)
		z += 0.0008 * exp(-pow((ax - 0.0038) / 0.0017, 2.0)) * ph - 0.0004 * exp(-pow(x / 0.002, 2.0)) * ph
		# the mouth: the teeth's arch carries it forward; soft full lips round the open "ah", the mouth itself a soft
		# hollow behind them; the corners tucked in
		z += 0.0076 * g2(x, y - MOUTH_Y + 0.003, 0.027, 0.02)
		var m := clampf(x / MOUTH_W, -1.3, 1.3)
		var yt := mouth_top(x)
		var yu := lip_top(x)
		var hu := maxf((yu - yt) * 0.5, 0.0006)
		z += 0.0026 * exp(-pow((y - yt - hu) / (hu + 0.0015), 2.0)) * exp(-pow(m / 1.02, 8.0))
		var yb := mouth_bot(x)
		var yl := lip_bot(x)
		var hl := maxf((yb - yl) * 0.5, 0.0006)
		z += 0.0040 * exp(-pow((y - yb + hl) / (hl + 0.0015), 2.0)) * exp(-pow(m / 0.96, 8.0))
		var od := maxf(y - yt, yb - y)
		z -= 0.0058 * (1.0 - smoothstep(-0.0035, 0.0012, od)) * exp(-pow(m / 0.98, 8.0))
		z -= 0.0015 * g2(ax - MOUTH_W - 0.0010, y - MOUTH_Y - 0.0054, 0.0040, 0.0045)
		# (the soft fold under the lower lip)
		z -= 0.0016 * g2(x, y - lip_bot(0.0) + 0.0052, 0.014, 0.0032)
		# the chin: a broad soft round
		z += 0.0080 * g2(x, y - CHIN_Y, 0.026, 0.018)
		z += 0.0045 * g2(x, y + 0.078, 0.04, 0.036)
		# the eyes: a gentle brow ridge over shallow sockets, the eyeballs rounding the lids out; the lower lids lifted by
		# her smile
		z -= 0.0084 * g2(ax - EYE.x, y - EYE.y, 0.026, 0.017)
		z += 0.0058 * g2(ax - EYE.x, y - EYE.y, 0.0175, 0.0112)
		z += 0.0030 * g2(ax - EYE.x * 0.92, y - EYE.y - 0.032, 0.034, 0.009)
		z -= 0.0014 * g2(x, y - EYE.y - 0.004, 0.011, 0.012)
		z += 0.0012 * g2(ax - EYE.x - 0.002, y - EYE.y + 0.0085, 0.015, 0.0035)
		# round full cheeks: big apples lifted by the song, soft fullness out toward the sides
		z += 0.0034 * g2(ax - 0.060, y + 0.006, 0.026, 0.014)
		z += 0.0062 * g2(ax - 0.047, y + 0.024, 0.021, 0.017)
		z += 0.0022 * g2(ax - 0.075, y + 0.03, 0.02, 0.024)
		p.x += 0.0042 * signf(x) * g2(ax - 0.074, y + 0.012, 0.028, 0.03)
		# (the face wraps back toward the sides: a rounder front, the eyes and cheeks turning away from the nose)
		z -= 0.0022 * pow(smoothstep(0.02, 0.1, ax), 1.3) * smoothstep(0.07, 0.0, y) * smoothstep(-0.12, -0.05, y)
		p.z += z * f
	return p


# The skin's hairline (the shader paints the hair's edge softly onto the skin along the same curve).
static func _hairline(p: Vector3) -> float:
	return K.curve(HAIRLINE, atan2(p.x, p.z))


# ---------------- the head: skin and neck ----------------

static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_SKIN)
	_shell(b, DC, 46, 60, _head_r, 1.6)
	_grow(b, 0)
	b.group()
	b.use(["chest", "head"])
	# (the neck: not grown, COLOR.a 0.5 so the shader knows; rings close together, so where the body's sheath slips
	# inside it the line between them is a smooth curve)
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	var rings := []
	for i in 25:
		var t := float(i) / 24.0
		var y := lerpf(1.84, 2.04, t)
		var r := K.curve(NECK, y)
		var ring := []
		for j in 24:
			var a := TAU * j / 24.0
			ring.append(Vector3(cos(a) * r, y, sin(a) * r * 1.05 - 0.006 + 0.012 * t))
		rings.append(ring)
	b.tube(rings, false)
	_cache["skin"] = _renormal(b.commit())
	return _cache["skin"]


static func _grow(b, from: int) -> void:
	for i in range(from, b.v.size()):
		b.v[i] = grow(b.v[i])


# ---------------- the curls: one smooth shell (design space, grown) ----------------
# Over her brow the shell ends on HAIRLINE and tucks under the skin, as glass_saint_head.gd's; from the temples round
# the back it hangs free as a bob to YBOT. Its shape is all smooth functions (no noise): a full round cloud, soft
# swells over the crown, and RINGLETS soft vertical bulges round the bob, each ending lower in a rounded curl end.
# The curl itself (broad soft curl clumps, soft shade between the ringlets, a warm sheen) is the shader's.

# How far the curls stand off the skull the way `d` points: full and round on top and at the sides, a little less at
# the back of the crown.
static func _vol(d: Vector3) -> float:
	var v := 0.019 + 0.012 * smoothstep(-0.2, 0.7, d.y)
	v += 0.002 * smoothstep(0.3, 0.9, absf(d.x)) * smoothstep(-0.6, 0.3, d.y)
	v += 0.008 * smoothstep(0.1, -0.6, d.z) * smoothstep(-0.5, 0.2, d.y)
	return v


# A ringlet's soft bulge round the bob (0 between ringlets, 1 at a ringlet's middle).
static func _ringlet(ph: float) -> float:
	return pow(0.5 + 0.5 * cos(ph * RINGLETS), 2.0)


# The crown's big soft swells (a few centimetres across), fading out at the top (where the columns meet).
static func _swell(ph: float, e: float) -> float:
	return 0.006 * (0.5 + 0.5 * cos(ph * SWELL_A + 0.7)) * (0.5 + 0.5 * cos(e * SWELL_E)) * smoothstep(1.35, 0.9, e)


# How much the bob's ringlets show at azimuth ph (none over her brow).
static func _hang_k(ph: float) -> float:
	return smoothstep(HANG_FROM - 0.02, HANG_FROM + 0.14, absf(ph))


# The shell over the skull at azimuth ph, elevation e (from DC).
static func _crown_pt(ph: float, e: float) -> Vector3:
	var dir := Vector3(sin(ph), 0, cos(ph))
	var d := dir * cos(e) + Vector3.UP * sin(e)
	var s := _head_r(d)
	var hk := _hang_k(ph)
	var line := K.curve(HAIRLINE, ph)
	# (over her brow the curls rise gently from a fine edge on the hairline: no brim)
	var taper := lerpf(lerpf(0.05, 1.0, pow(smoothstep(line - 0.005, line + 0.12, s.y), 0.8)), 1.0, hk)
	return s + d * (_vol(d) * taper + _swell(ph, e) * taper + 0.005 * _ringlet(ph) * smoothstep(0.8, 0.1, e) * hk)


# The elevation where the skin reaches the hairline at azimuth ph.
static func _hl_elev(ph: float) -> float:
	var dir := Vector3(sin(ph), 0, cos(ph))
	var line := K.curve(HAIRLINE, ph)
	var lo := -PI * 0.5
	var hi := PI * 0.5
	for k in 24:
		var mid := (lo + hi) * 0.5
		if _head_r(dir * cos(mid) + Vector3.UP * sin(mid)).y < line:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


# The skin's horizontal distance from the head's vertical axis at azimuth ph and height y (from DC).
static func _skin_rh(ph: float, y: float) -> float:
	var dir := Vector3(sin(ph), 0, cos(ph))
	var lo := -PI * 0.5
	var hi := PI * 0.5
	for k in 20:
		var mid := (lo + hi) * 0.5
		if _head_r(dir * cos(mid) + Vector3.UP * sin(mid)).y < y:
			lo = mid
		else:
			hi = mid
	var p := _head_r(dir * cos((lo + hi) * 0.5) + Vector3.UP * sin((lo + hi) * 0.5))
	return Vector2(p.x, p.z).length()


const E_W := 0.1          # where the bob stops following the skull and hangs (the head's widest, about)
const ROWS := 40
const COLS := 126         # (7 to a ringlet)


# One column of the shell (azimuth ph, 0 her front): the outline from the crown down, as a fine list of points.
static func _column(ph: float) -> Array:
	var aph := absf(ph)
	var e_end := maxf(E_W, _hl_elev(ph))
	var pts := []
	var n := 50
	for i in n + 1:
		pts.append(_crown_pt(ph, lerpf(PI * 0.5, e_end, float(i) / n)))
	if aph > HANG_FROM:
		var hk := _hang_k(ph)
		var pw: Vector3 = pts[-1]
		var rv := Vector2(pw.x, pw.z)
		var rw := rv.length()
		var rd := rv / maxf(rw, 1e-5)
		# (each lock ends in a rounded curl end a little lower than the narrow gaps between them: a soft scalloped hem)
		var yb := minf(K.curve(YBOT, aph) - 0.013 * pow(0.5 + 0.5 * cos(ph * RINGLETS), 0.5) * hk, pw.y - 0.004)
		var m := 24
		for i in range(1, m + 1):
			var t := float(i) / m
			var y := lerpf(pw.y, yb, t)
			# (a rounded bob: out a little as the curls spring, then rounding in to the edge)
			var r := rw - 0.01 * t - 0.016 * pow(smoothstep(0.55, 1.0, t), 1.6)
			# (beside her face the curls fall nearer her cheeks: no gap to see into)
			var hug := smoothstep(1.6, 1.05, aph)
			var sk := _skin_rh(ph, y)
			r = lerpf(r, maxf(sk + 0.017, r - 0.025), hug * smoothstep(0.0, 0.7, t))
			r = maxf(r, sk + 0.012)
			pts.append(Vector3(rd.x * r, y, rd.y * r))
	return pts


# The column resampled into ROWS rows by length, and its edge: rolled under where it hangs, tucked into the skin at the
# brow (the same three rows either way, so neighbouring columns meet).
static func _column_rows(ph: float) -> Array:
	var pts := _column(ph)
	var cum := [0.0]
	for i in range(1, pts.size()):
		cum.append(float(cum[-1]) + (pts[i] as Vector3).distance_to(pts[i - 1]))
	var total: float = cum[-1]
	var out := []
	var k := 0
	for r in ROWS + 1:
		# (rows a little closer toward the edge, where the shape turns most)
		var want := total * (1.0 - pow(1.0 - float(r) / ROWS, 1.25))
		while k < pts.size() - 2 and float(cum[k + 1]) < want:
			k += 1
		var seg := maxf(float(cum[k + 1]) - float(cum[k]), 1e-6)
		out.append((pts[k] as Vector3).lerp(pts[k + 1], clampf((want - float(cum[k])) / seg, 0.0, 1.0)))
	# the curls in the shape: broad locks winding down in a gentle S, each a few rounded clumps standing a few
	# millimetres proud (faded out at the crown's top and, over her brow, toward the hairline); each row's clump
	# height also goes to the shader (the shell's vertex red) for soft shade between the clumps
	var hk0 := _hang_k(ph)
	var shades := []
	for r in ROWS + 1:
		var al := total * (1.0 - pow(1.0 - float(r) / ROWS, 1.25))
		var h := _clump(ph, al)
		var fade := smoothstep(0.03, 0.09, al) * lerpf(smoothstep(total, total - 0.05, al), 1.0, hk0)
		var p: Vector3 = out[r]
		out[r] = p + p.normalized() * CLUMP_A * h * fade
		shades.append(lerpf(0.75, h, fade))
	var edge: Vector3 = out[-1]
	var hk := smoothstep(HANG_FROM - 0.02, HANG_FROM + 0.1, absf(ph))
	var dir := Vector3(sin(ph), 0, cos(ph))
	var inw := -Vector3(edge.x, 0.0, edge.z).normalized()
	# tucked: on down the skin a little and under it
	var tuck := []
	var e_hl := maxf(E_W, _hl_elev(ph))
	for j in 3:
		var e := e_hl - 0.03 * (j + 1)
		var d := dir * cos(e) + Vector3.UP * sin(e)
		tuck.append(_head_r(d) - d * (0.003 + 0.003 * j))
	# rolled under: in and up, toward the head
	var roll := []
	var rin := [[0.006, 0.004], [0.011, 0.011], [0.014, 0.02]]
	for j in 3:
		var q := edge + inw * float(rin[j][0]) + Vector3.UP * float(rin[j][1])
		var rh := _skin_rh(ph, q.y)
		var qh := Vector2(q.x, q.z)
		if qh.length() < rh + 0.004:
			qh = qh.normalized() * (rh + 0.004)
			q = Vector3(qh.x, q.y, qh.y)
		roll.append(q)
	for j in 3:
		out.append((tuck[j] as Vector3).lerp(roll[j], hk))
		shades.append(lerpf(0.75, float(shades[ROWS]), hk))
	return [out, shades]


# How far a curl clump stands out at azimuth ph, `al` metres down the shell from the crown (0 in the gaps, 1 on a
# clump's top): locks a ringlet wide (RINGLETS round the head) in a gentle S, each made of rounded clumps about
# 4 cm long, each lock's clumps at their own phase.
const CLUMP_A := 0.008
static func _clump(ph: float, al: float) -> float:
	var lc := ph * RINGLETS + 1.3 * sin(al * 38.0 + ph * 3.0)
	var lock := 0.5 + 0.5 * cos(lc)
	var li := posmod(int(floorf((lc + PI) / TAU)), RINGLETS)
	var cp := al * TAU / 0.05 + li * 2.39996 + 1.1 * cos(lc)
	var coil := 0.5 + 0.5 * sin(cp)
	return pow(lock, 0.6) * (0.45 + 0.55 * pow(coil, 0.7))


# Two loose ringlets at her temples, in front of her ears: smooth springs falling to her jaw.
const TEMPLE_PH := 1.03
static func _temple_ringlet(b, side: float) -> void:
	var ph := TEMPLE_PH * side
	var dir := Vector3(sin(ph), 0, cos(ph))
	var y0 := K.curve(HAIRLINE, ph) + 0.004
	var y1 := -0.078
	var pts := []
	var m := 40
	for i in m + 1:
		var t := float(i) / m
		var y := lerpf(y0, y1, t)
		var rh := _skin_rh(ph, y) + 0.016 + 0.003 * t
		var c := Vector3(dir.x * rh, y, dir.z * rh)
		var u := dir
		var v := Vector3(dir.z, 0.0, -dir.x)
		var th := t * TAU * 2.6 * side
		var rad := 0.0085 * (1.0 - 0.2 * t) * smoothstep(0.0, 0.12, t)
		pts.append(c + (u * cos(th) + v * sin(th)) * rad)
	b.group()
	b.paint(Color(0, 0, 0, 0.5), P_HAIR)
	b.sweep(pts, Vector3.UP, 8, func(i: int, j: int) -> Vector2:
		var an := TAU * j / 8.0
		var t := float(i) / m
		var r := 0.0074 * (1.0 - 0.35 * t) * (1.0 - 0.6 * pow(t, 6.0))
		return Vector2(cos(an) * r, sin(an) * r), true)


static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0, 0, 0, 0), P_HAIR)
	var cols := []
	var shades := []
	for j in COLS:
		var ph := -PI + TAU * j / COLS
		var cr: Array = _column_rows(ph)
		cols.append(cr[0])
		shades.append(cr[1])
	var rows := []
	for i in (cols[0] as Array).size():
		var row := []
		for j in COLS:
			row.append(DC + (cols[j][i] as Vector3))
		rows.append(row)
	var base := b.v.size()
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)
	var nshell := b.v.size()
	for i in rows.size():
		for j in COLS:
			b.col[base + i * COLS + j] = Color(float(shades[j][i]), 0, 0, 0)
	for side: float in [-1.0, 1.0]:
		_temple_ringlet(b, side)
	for i in range(nshell, b.v.size()):
		b.v[i] = DC + b.v[i]
	_grow(b, 0)
	_cache["hair"] = _renormal(b.commit())
	return _cache["hair"]


# ---------------- the bow: a small red satin bow on her left, in the curls ----------------

const BOW_DIR := Vector3(0.74, 0.5, 0.44)
const BOW_S := 1.4


static func _bow_mesh() -> ArrayMesh:
	if _cache.has("bow"):
		return _cache["bow"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_BOW)
	var d := BOW_DIR.normalized()
	var c := DC + _crown_pt(atan2(d.x, d.z), asin(d.y)) + d * 0.011
	# its frame: n out of the curls, a along it (tilted a little, front up), u across
	var n := d
	var a := Vector3(0.0, 0.25, 1.0)
	a = (a - n * a.dot(n)).normalized()
	var u := n.cross(a).normalized()
	# the knot: a small squashed round
	b.group()
	b.blob(c + n * 0.006, 6, 10, func(q: Vector3) -> Vector3:
		return a * q.z * 0.0085 * BOW_S + u * q.x * 0.0068 * BOW_S + n * q.y * 0.0052 * BOW_S)
	# the two loops: a ribbon swept round a flattened loop either side of the knot
	for sgn: float in [-1.0, 1.0]:
		var path := []
		for i in 25:
			var t := TAU * float(i) / 24.0
			# a teardrop: wide out at the end, pinched at the knot
			var r := 0.022 * BOW_S * (0.5 - 0.5 * cos(t))
			var w := 0.0105 * BOW_S * sin(t) * (1.0 - 0.25 * (0.5 - 0.5 * cos(t)))
			path.append(c + n * (0.005 * BOW_S + 0.004 * BOW_S * sin(t) * 0.0) + a * (sgn * (r + 0.002 * BOW_S)) + u * w + n * 0.0045 * BOW_S * (0.5 - 0.5 * cos(t)))
		b.group()
		b.sweep(path, n, 6, func(i: int, j: int) -> Vector2:
			var an := TAU * j / 6.0
			var t := float(i) / 24.0
			var wide := 0.0085 * BOW_S * (0.75 + 0.25 * sin(PI * t))
			return Vector2(cos(an) * 0.0012 * BOW_S, sin(an) * wide), false)
	# the tails: two short ribbons falling from the knot, each ending in a V notch
	for sgn: float in [-1.0, 1.0]:
		var path := []
		for i in 9:
			var t := float(i) / 8.0
			path.append(c + n * (0.004 * BOW_S - 0.0025 * BOW_S * t) + a * (sgn * 0.009 * BOW_S * t) - u * (0.004 * BOW_S + 0.03 * BOW_S * t) + a * 0.002 * BOW_S * sin(t * 5.0) * sgn)
		b.group()
		b.sweep(path, n, 6, func(i: int, j: int) -> Vector2:
			var an := TAU * j / 6.0
			return Vector2(cos(an) * 0.0011 * BOW_S, sin(an) * 0.0062 * BOW_S * (1.0 - 0.15 * float(i) / 8.0)), true)
	_grow(b, 0)
	_cache["bow"] = b.commit()
	return _cache["bow"]


# ---------------- the material ----------------

static func material(two_sided: bool, palette := {}) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")
	return K.material("choir_cherub_head" + ("2" if two_sided else ""), head + _code(), params)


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
			.replace("$NOSE_Y", "%.4f" % NOSE_Y).replace("$MOUTH_Y", "%.4f" % MOUTH_Y).replace("$MOUTH_W", "%.4f" % MOUTH_W) \
			.replace("$CHIN_Y", "%.4f" % CHIN_Y) \
			.replace("$PIVOT", _v3(PIVOT)).replace("$GROW", "%.5f" % GROW).replace("$HL_N", str(HAIRLINE.size())) \
			.replace("$HL_A", ", ".join(ha)).replace("$HL_Y", ", ".join(hy)) 			.replace("$RINGLETS", "%.1f" % RINGLETS).replace("$SWELL_A", "%.1f" % SWELL_A).replace("$SWELL_E", "%.2f" % SWELL_E) 			.replace("$HANG_FROM", "%.3f" % HANG_FROM)
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col; uniform vec3 hair_gold_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 eyes_hi_col; uniform vec3 brows_col; uniform vec3 lashes_col;
uniform vec3 lids_col; uniform vec3 lips_col; uniform vec3 lips_dark_col; uniform vec3 blush_col;
uniform vec3 teeth_col; uniform vec3 mouth_col; uniform vec3 tongue_col; uniform vec3 bow_col; uniform vec3 bow_dark_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying vec3 mnrm;

const vec3 DC = $DC;
const vec2 EYE = $EYE;
const float EYE_W = $WEYE;
const float NOSE_Y = $NOSE_Y;
const float MOUTH_Y = $MOUTH_Y;
const float MOUTH_W = $MOUTH_W;
const float CHIN_Y = $CHIN_Y;
const vec3 PIVOT = $PIVOT;
const float GROW = $GROW;
const float HL_A[$HL_N] = float[$HL_N]($HL_A);
const float HL_Y[$HL_N] = float[$HL_N]($HL_Y);

vec3 unit(vec3 v, vec3 fb) { float l2 = dot(v, v); return l2 > 1e-20 ? v * inversesqrt(l2) : fb; }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

void vertex() {
	part = CUSTOM0.w;
	// (the neck: built where it is, not grown)
	bool model_space = part < 0.5 && COLOR.a < 0.75;
	rp = model_space ? CUSTOM0.xyz : PIVOT + (CUSTOM0.xyz - PIVOT) / GROW;
	vcol = COLOR;
	mnrm = NORMAL;
}

float pw(float x, float y) { return pow(abs(x), y); }
// an integer hash (pcg3d) and value noise over it
uvec3 pcg3(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v;
}
vec3 hash3i(ivec3 c, int salt) { return vec3(pcg3(uvec3(c + ivec3(salt * 7919, salt * 15401, salt * 31337)))) / 4294967295.0; }
float h3(vec3 p) { return hash3i(ivec3(floor(p)), 3).x; }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float soft_in(float d, float s) { float fw = max(fwidth(d), 1e-5) + s; return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
float gs(vec2 p, vec2 s) { vec2 q = p / s; return exp(-dot(q, q)); }

float kk(vec3 t, vec3 n, vec3 v, vec3 l, float shift, float ex) {
	vec3 ts = unit(t + n * shift, t);
	vec3 h = unit(l + v, n);
	float th = dot(ts, h);
	return pw(sqrt(max(1.0 - th * th, 0.0)), ex) * smoothstep(-0.1, 0.35, dot(n, l));
}

// The hairline's height at the signed angle az round the head: K.curve over HAIRLINE (cubic Hermite).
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

// ---- the mouth (as the head's GDScript): the opening between mouth_top and mouth_bot, the lips round it
float mcl(float x) { return clamp(x / MOUTH_W, -1.0, 1.0); }
float mouth_top(float x) { float m = mcl(x); return MOUTH_Y + 0.0036 + 0.0016 * m * m; }
float mouth_bot(float x) { float m = mcl(x); return MOUTH_Y - 0.0114 + 0.0166 * m * m; }
float lip_top(float x) {
	float m = mcl(x); float ax = abs(x);
	float bw = 0.0038 + 0.0010 * exp(-pw((ax - 0.0050) / 0.0032, 2.0)) - 0.0006 * exp(-pw(x / 0.0019, 2.0));
	return mouth_top(x) + bw * sqrt(max(1.0 - m * m, 0.0));
}
float lip_bot(float x) { float m = mcl(x); return mouth_bot(x) - 0.0070 * pw(max(1.0 - m * m, 0.0), 0.6); }

// The eye's axis rises a little toward the outer corner; t -1 at the inner corner .. 1 at the outer.
float tilt(float t) { return 0.0022 * t + 0.0002; }
// A round, open upper lid; the lower lid lifted by her smile into a soft upward curve (happy eyes).
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) + 0.0104 * pw(k, 0.66) * (1.0 - 0.14 * t); }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) - 0.0043 * pw(k, 0.95) * (1.0 + 0.1 * t); }
float crease_y(float t) { float k = max(1.0 - t * t, 0.0); return lid_up(t) + 0.0030 + 0.0022 * pw(k, 0.7) + 0.0006 * t; }

// One eye: q from its middle, x toward the outer corner; side 1 her left.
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
		vec3 white = vec3(0.93, 0.9, 0.88) * (1.0 - 0.2 * smoothstep(0.3, 1.0, abs(t)));
		white = mix(white, vec3(0.92, 0.62, 0.62), (1.0 - smoothstep(0.0, 0.0035, abs(q.x + W * 0.93) + abs(q.y - tilt(-1.0)) * 0.6)) * 0.8);
		// (looking a little up, toward the music)
		vec2 ic = vec2(0.0002, 0.0012);
		vec2 iq = (q - ic) / vec2(0.0142, 0.0144);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		// bright sky blue: deeper toward the top under the lid, a pale starry ring round the pupil, fine streaks, a dark
		// limbal ring
		vec3 iris = mix(eyes_col * 1.08, eyes_ring_col * 1.3, smoothstep(-0.4, 1.0, iq.y) * 0.5);
		float streak = 0.5 + 0.5 * sin(ang * 31.0 + sin(ang * 5.0) * 2.0);
		float streak2 = n3(vec3(ang * 9.0, r * 6.0, 2.0));
		iris *= 0.82 + 0.24 * streak * smoothstep(0.32, 0.8, r) + 0.1 * streak2;
		float ring = (1.0 - smoothstep(0.34, 0.62, r)) * smoothstep(0.25, 0.35, r);
		iris = mix(iris, eyes_hi_col, ring * 0.55);
		iris = mix(iris, eyes_hi_col, smoothstep(0.3, 0.85, r) * smoothstep(-0.2, -0.9, iq.y) * 0.3);
		iris = mix(iris, eyes_ring_col * 0.6, smoothstep(0.8, 0.98, r));
		iris = mix(iris, vec3(0.015, 0.012, 0.02), 1.0 - smoothstep(0.25, 0.3, r));
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		col *= mix(vec3(1.0), vec3(0.74, 0.62, 0.6), smoothstep(-0.0038, 0.0, q.y - up));
		// catchlights: a big round one up toward the light, a small one low (bright, sparkly eyes)
		vec2 g1 = ic + vec2(-0.0036 * side, 0.0044);
		vec2 g2 = ic + vec2(0.0038 * side, -0.0036);
		float glint = inside(length(q - g1) - 0.0026);
		glint = max(glint, inside(length(q - g2) - 0.0011) * 0.75);
		col = mix(col, vec3(1.0), glint * in_iris);
		cov = inside(din);
		wet = cov * (1.0 - 0.85 * smoothstep(-0.0045, 0.0, q.y - up));
	}
	// the upper lash line, fuller toward the outer corner, a little flick past it
	float lw = mix(0.0022, 0.0042, smoothstep(-0.6, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.98, W * 1.03, abs(q.x)));
	{
		vec2 a = vec2(W * 0.82, lid_up(0.82) + 0.0012);
		vec2 b = vec2(W + 0.0036, tilt(1.0) + 0.0034);
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		lash = max(lash, soft_in(seg_d(q, a, b) - mix(0.0012, 0.0002, hk), 0.0002));
	}
	for (int k = 0; k < 7; k++) {
		float tk = -0.15 + 0.18 * float(k);
		vec2 a = vec2(tk * W, lid_up(tk) + 0.0014);
		vec2 dir = normalize(vec2(0.3 + 0.75 * max(tk, 0.0), 1.0));
		float len = 0.0022 + 0.0018 * smoothstep(-0.1, 0.95, tk);
		vec2 b = a + dir * len;
		vec2 m = (a + b) * 0.5 + vec2(dir.y, -dir.x) * -0.0004;
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		float d = min(seg_d(q, a, m), seg_d(q, m, b));
		lash = max(lash, inside(d - mix(0.00055, 0.0001, hk)) * 0.95);
	}
	float low_line = band(q.y - lo + 0.0004, 0.0004) * smoothstep(-0.5, 0.4, t) * (1.0 - smoothstep(W * 0.95, W * 1.02, abs(q.x))) * 0.5;
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	wet *= 1.0 - lash;
	col = mix(col, lashes_col * 1.5 + 0.08, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// soft contour: the sides of the face, the temples, along the jaw
	c *= 1.0 - 0.04 * smoothstep(0.07, 0.106, ax) * smoothstep(0.02, -0.08, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	c *= 1.0 - 0.04 * smoothstep(0.078, 0.1, ax) * smoothstep(0.02, 0.06, f.y);
	// light: the forehead, the bridge and tip of the nose, the apples, the chin
	c = mix(c, c * 1.07 + vec3(0.03, 0.022, 0.015), gs(vec2(f.x, f.y - 0.058), vec2(0.03, 0.022)) * 0.4);
	c = mix(c, c * 1.07 + vec3(0.03, 0.025, 0.02), gs(vec2(f.x, f.y + 0.006), vec2(0.0034, 0.02)) * 0.35);
	c = mix(c, c * 1.08 + vec3(0.035, 0.03, 0.03), gs(vec2(f.x, f.y - NOSE_Y - 0.002), vec2(0.0042, 0.0034)) * 0.5);
	c = mix(c, c * 1.05 + vec3(0.025), gs(vec2(f.x, f.y - CHIN_Y + 0.003), vec2(0.012, 0.008)) * 0.35);
	// round rosy cheeks (cherub's apples), a touch of pink on the nose and chin
	float bl = gs(vec2(ax - 0.049, f.y + 0.024), vec2(0.021, 0.016));
	c = mix(c, blush_col, bl * 0.5);
	c = mix(c, blush_col, gs(vec2(f.x, f.y - NOSE_Y), vec2(0.011, 0.007)) * 0.18);
	c = mix(c, blush_col, gs(vec2(f.x, f.y - CHIN_Y + 0.004), vec2(0.014, 0.008)) * 0.1);
	// (a soft shine high on each apple)
	c = mix(c, vec3(1.0, 0.95, 0.93), gs(vec2(ax - 0.047, f.y + 0.0155), vec2(0.0075, 0.0045)) * 0.22);
	// the nose: barely shaded sides, a soft shade under the button tip, the nostrils just there
	c *= 1.0 - 0.04 * gs(vec2(ax - 0.0078, f.y + 0.004), vec2(0.0035, 0.018)) * smoothstep(NOSE_Y - 0.002, NOSE_Y + 0.01, f.y);
	c *= 1.0 - 0.09 * gs(vec2(f.x, f.y - NOSE_Y + 0.0082), vec2(0.0075, 0.0022));
	c = mix(c, c * vec3(0.7, 0.52, 0.5), soft_in(length((vec2(ax, f.y) - vec2(0.0056, NOSE_Y - 0.0058)) / vec2(0.0021, 0.0011)) - 1.0, 0.25) * 0.3);
	// the eyes' surroundings: a rosy wash on the lids, light under the brow, a soft shade under the eye
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float cy = crease_y(lt);
	float on_lid = smoothstep(0.0, 0.0006, q.y - lid_up(lt)) * (1.0 - smoothstep(cy - 0.0004, cy + 0.0018, q.y)) * (1.0 - smoothstep(1.02, 1.25, abs(q.x / EYE_W - 0.05)));
	c = mix(c, lids_col * 1.05, on_lid * mix(0.25, 0.45, smoothstep(-0.6, 1.0, lt)));
	float crease = band(q.y - cy, 0.0006) * (1.0 - smoothstep(0.55, 1.05, abs(lt - 0.05))) * (1.0 - smoothstep(0.95, 1.05, abs(q.x / EYE_W)));
	c = mix(c, lids_col * 0.75, crease * 0.4);
	c = mix(c, c * 1.07 + vec3(0.03, 0.025, 0.02), gs(vec2(q.x - 0.004, q.y - 0.0185), vec2(0.016, 0.0045)) * 0.4);
	// (the smile's soft fold under each eye)
	c *= 1.0 - 0.06 * gs(vec2(q.x + 0.001, q.y - lid_lo(lt) + 0.0042), vec2(0.016, 0.0022));
	// brows: soft golden-brown, raised in happy arches, a feathered start, thinning to a fine tail
	vec2 bq = vec2(ax - EYE.x - 0.0008, f.y - EYE.y - 0.0262);
	float bt = bq.x / 0.0262;
	float arch = 0.0064 * exp(-pw((bt - 0.15) / 0.85, 2.0)) - 0.0026 * smoothstep(0.55, 1.1, bt);
	float by = bq.y - arch;
	float bw = mix(0.0038, 0.0009, smoothstep(-0.3, 1.05, bt)) * (0.72 + 0.28 * smoothstep(-1.08, -0.6, bt));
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
	brow *= 0.7 + 0.3 * hairs;
	brow *= mix(0.6, 0.92, smoothstep(-0.95, -0.35, bt)) * mix(1.0, 0.8, smoothstep(0.55, 1.0, bt));
	c = mix(c, mix(brows_col * 1.2, brows_col * 0.8, hairs), clamp(brow, 0.0, 1.0) * 0.88);
	float wet;
	vec4 e = eye(q, side, wet);
	c = mix(c, e.rgb, e.a);
	rough = mix(rough, 0.16, wet);
	spec = mix(spec, 0.5, wet);
	// the mouth: open mid-song, a round joyful "ah": rosy lips, the upper a shade deeper, the lower fuller with a sheen
	float mx = f.x / MOUTH_W;
	float yt = mouth_top(f.x);
	float yb = mouth_bot(f.x);
	float yu = lip_top(f.x);
	float yl = lip_bot(f.x);
	float am = abs(mx);
	float in_m = soft_in(am - 1.0, 0.02);
	float up_l = soft_in(f.y - yu, 0.00025) * inside(yt - f.y) * in_m;
	float lo_l = soft_in(yl - f.y, 0.0003) * inside(f.y - yb) * in_m;
	c = mix(c, c * 1.06 + vec3(0.035, 0.03, 0.025), band(f.y - yu - 0.0005, 0.00045) * smoothstep(0.85, 0.2, am) * 0.5);
	vec3 lu = mix(lips_col * 0.92, lips_dark_col, smoothstep(yt + 0.0015, yt, f.y) * 0.4);
	vec3 ll = mix(lips_col * 1.03, lips_dark_col, smoothstep(yb - 0.0014, yb, f.y) * 0.35);
	ll = mix(ll, lips_col * 0.86, smoothstep(yl + 0.0016, yl, f.y) * 0.35);
	c = mix(c, lu, up_l * 0.86);
	c = mix(c, ll, lo_l * 0.86);
	c = mix(c, vec3(1.0, 0.92, 0.92), gs(vec2(f.x + 0.003, f.y - (yb + yl) * 0.5 - 0.0006), vec2(0.0062, 0.0014)) * 0.32 * lo_l);
	if (lo_l > 0.4) { rough = 0.3; spec = 0.55; }
	if (up_l > 0.4) { rough = 0.38; spec = 0.48; }
	// the opening: her top teeth just under the upper lip, the mouth dark and rosy within, the tongue low and round
	float od = max(f.y - yt, yb - f.y);
	float in_o = inside(od) * in_m;
	if (in_o > 0.0) {
		float te = yt - 0.0024 - 0.0006 * (1.0 - mx * mx);
		float bnd[5] = float[5](0.0058 * MOUTH_W / 0.0196, 0.0104 * MOUTH_W / 0.0196, 0.0142 * MOUTH_W / 0.0196, 0.0172 * MOUTH_W / 0.0196, MOUTH_W);
		float b0 = 0.0;
		float b1 = bnd[0];
		for (int i = 0; i < 4; i++) { if (ax > bnd[i]) { b0 = bnd[i]; b1 = bnd[i + 1]; } }
		float tw = clamp((ax - b0) / max(b1 - b0, 1e-4), 0.0, 1.0);
		float xg = min(abs(ax - b0), abs(ax - b1));
		vec3 tc = teeth_col * (0.93 + 0.08 * sin(tw * 3.1416));
		tc *= 1.0 - 0.3 * band(xg, 0.0002) * (1.0 - smoothstep(0.4, 0.8, am));
		tc *= 1.0 - 0.45 * smoothstep(0.5, 1.0, am);
		tc *= 1.0 - 0.3 * smoothstep(-0.0022, 0.0, f.y - yt);
		float edge_y = te + 0.0004 * (1.0 - sin(tw * 3.1416));
		float tooth = inside(edge_y - f.y);
		// the mouth: deep rose, darker toward the back and the corners
		vec3 dark = mouth_col * (1.0 - 0.4 * smoothstep(0.3, 0.9, am)) * (0.8 + 0.2 * smoothstep(yb, yt, f.y));
		// the tongue: a soft pink dome resting on the lower teeth, lit on top
		float tg = length(vec2(f.x / (MOUTH_W * 0.62), (f.y - (yb - 0.0016)) / 0.0058)) - 1.0;
		float tongue = soft_in(tg, 0.03);
		vec3 tcol = tongue_col * (0.82 + 0.25 * smoothstep(-0.6, 0.0, -tg - 0.5));
		tcol *= 1.0 - 0.15 * gs(vec2(f.x, f.y - yb - 0.003), vec2(0.0012, 0.003));
		dark = mix(dark, tcol, tongue * (1.0 - smoothstep(0.7, 1.0, am)));
		vec3 mc = mix(dark, tc, tooth);
		mc = mix(mc, mouth_col * 0.55, smoothstep(0.8, 1.0, am));
		c = mix(c, mc, in_o);
		if (in_o > 0.5) { rough = 0.6; spec = 0.2; }
		if (tooth * in_o > 0.5 && am < 0.6) { rough = 0.28; spec = 0.45; }
	}
	// the line round the opening, the corners tucked up in a smile
	c = mix(c, mouth_col * 0.95, band(od, 0.0003) * step(am, 1.0) * 0.45);
	vec2 cq = vec2(ax - MOUTH_W, f.y - (MOUTH_Y + 0.0052));
	c = mix(c, lips_dark_col * 0.7, inside(length(cq / vec2(1.0, 1.3)) - 0.0009) * 0.55);
	c *= 1.0 - 0.08 * gs(vec2(ax - MOUTH_W - 0.0024, f.y - MOUTH_Y - 0.0058), vec2(0.0022, 0.0032));
	// (the soft fold under the lower lip, shaded)
	c *= 1.0 - 0.06 * gs(vec2(f.x, f.y - lip_bot(0.0) + 0.0046), vec2(0.012, 0.0024));
	return c;
}

// ---- the curls: the shell is smooth; here are its curling strands. Fine strands run down from her crown, each wound in
// small tight waves (crisp curls), gathered in soft wavy clumps; the hollows between the bob's ringlets and the crown's
// swells lie in soft shadow (the same functions as the mesh). Returns the strand coordinate (for the sheen's
// direction), the tone and the shadow.
const float RINGLETS = $RINGLETS;
const float SWELL_A = $SWELL_A;
const float SWELL_E = $SWELL_E;
const float HANG_FROM = $HANG_FROM;

vec3 strand_dir(vec3 pos, vec3 n, float v) {
	vec3 dp1 = dFdx(pos);
	vec3 dp2 = dFdy(pos);
	vec3 t = cross(dp2, n) * dFdx(v) + cross(n, dp1) * dFdy(v);
	float l = length(t);
	return l > 1e-14 ? t / l : unit(cross(n, vec3(1.0, 0.0, 0.0)), vec3(0.0, 1.0, 0.0));
}

void curls(vec3 q, out float s, out float tone, out float shadow) {
	vec3 nq = unit(q, vec3(0.0, 1.0, 0.0));
	float az = at2(q.x, q.z);
	float el = asin(clamp(nq.y, -1.0, 1.0));
	// the crown's big swells' hollows: soft, never dark
	float sw = (0.5 + 0.5 * cos(az * SWELL_A + 0.7)) * (0.5 + 0.5 * cos(el * SWELL_E));
	float swk = smoothstep(1.35, 0.9, el);
	shadow = mix(1.0, mix(0.9, 1.0, sw), swk);
	// (the curl clumps themselves are in the shape; their shade comes in the vertex colour: see the hair branch)
	// the sheen runs down each lock in its gentle S, as the shape's locks wind (_clump)
	float lc = az * RINGLETS + 1.3 * sin((1.5708 - el) * 3.9 + az * 3.0);
	s = lc;
	tone = 1.0;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.48;
	float spec = 0.4;
	vec3 back = vec3(0.0);
	float rim = 0.2;
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	vec3 q = rp - DC;
	float under = 0.0;
	float ndv = clamp(dot(nv, unit(VIEW, vec3(0.0, 0.0, 1.0))), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	if (part < 0.5) {
		// her skin: fair and rosy, as her body draws it (choir_cherub.gd)
		float nk = 1.0 - smoothstep(1.955, 1.995, rp.y);
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		back = mix(vec3(0.66, 0.52, 0.5), skin_col * vec3(0.55, 0.22, 0.16) * 0.4, nk);
		if (vcol.a > 0.75 && q.y > -0.175 && q.z > 0.02 && abs(q.x) < 0.135) {
			c = face(c, rp, rough, spec);
		}
		if (q.y < -0.1) {
			c *= 1.0 - 0.12 * smoothstep(-0.215, -0.165, q.y) * smoothstep(-0.115, -0.15, q.y) * smoothstep(-0.02, 0.04, q.z) * (1.0 - nk) * smoothstep(1.95, 1.97, rp.y);
		}
		if (q.y > -0.14) {
			float az = at2(q.x, q.z);
			float line = hairline(az);
			float wisp = n3(vec3(az * 90.0, q.y * 400.0, 3.0));
			float hl = smoothstep(line - 0.008, line + 0.002, q.y + 0.0006 * (wisp - 0.5));
			c = mix(c, mix(c, mix(hair_dark_col, hair_col, 0.6), 0.75), hl * hl * 0.85);
		}
		c = mix(c, c * vec3(1.05, 1.0, 0.95) + vec3(0.03, 0.02, 0.01), fres * 0.3 * (1.0 - nk));
		// (under her jaw and down her neck the shade is warm, her own skin in shadow: the sky's blue never turns it
		// to a bruise)
		vec3 wn = (INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz;
		float away = smoothstep(0.35, -0.25, dot(wn, normalize(vec3(0.3, 0.9, 0.35))));
		under = max(away, smoothstep(0.2, -0.6, wn.y)) * smoothstep(-0.03, -0.1, q.y);
		under = max(under, nk * max(0.5, away));
		c = mix(c, c * vec3(1.04, 0.84, 0.76), 0.6 * under);
		rough = mix(rough, 0.55, nk);
		spec = mix(spec, 0.4, nk);
		rim = 0.15 * (1.0 - nk);
	} else if (part < 2.0) {
		// golden curls: a smooth shell, the curl drawn as broad soft clumps with a warm golden sheen
		vec3 nq = unit(q, vec3(0.0, 1.0, 0.0));
		float outward = smoothstep(-0.3, 0.35, dot(nq, unit(mnrm, nq)));
		// (over her brow the edge tucks to the skin: no dark band along her hairline)
		outward = max(outward, 1.0 - smoothstep(HANG_FROM - 0.1, HANG_FROM + 0.1, abs(at2(q.x, q.z))));
		float sv;
		float tone;
		float shadow;
		curls(q, sv, tone, shadow);
		// (soft shade between the curl clumps, lighter on their tops)
		float ck = smoothstep(0.0, 0.8, vcol.r);
		shadow *= mix(0.8, 1.0, ck);
		tone = mix(0.97, 1.04, ck);
		if (vcol.a > 0.25) {
			// (a loose ringlet at her temple: lit along its spring)
			tone = 0.98 + 0.06 * n3(rp * 900.0);
			shadow = 1.0;
			sv = rp.y * 900.0;
		}
		vec3 hc = mix(hair_dark_col, hair_col, 0.35 + 0.65 * shadow);
		hc *= tone;
		hc = mix(hc, hair_gold_col, 0.2 * smoothstep(0.02, 0.14, q.y));
		hc *= mix(0.95, 1.0, outward);
		// (the curl ends under the hem face down, away from the sky: lifted, so no dark band along it)
		float hdown = smoothstep(0.1, -0.6, (INV_VIEW_MATRIX * vec4(nv, 0.0)).y) * smoothstep(-0.02, -0.08, q.y);
		hc = mix(hc, max(hc, hair_col * 0.92), 0.6 * hdown);
		// the sheen: Kajiya-Kay along the strands (view space), warm gold, a second softer band below it
		vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		vec3 tv = strand_dir(VERTEX, nv, sv);
		float sh1 = kk(tv, nv, vv, lv, -0.06, 60.0);
		float sh2 = kk(tv, nv, vv, lv, 0.12, 14.0);
		hc += (hair_light_col * sh1 * 0.16 + hair_gold_col * vec3(1.0, 0.85, 0.55) * sh2 * 0.14) * shadow * outward;
		c = min(hc, vec3(0.98, 0.92, 0.78));
		rough = mix(0.9, 0.7, outward);
		spec = 0.1 * outward;
		back = hair_col * 0.3;
		rim = 0.1 * outward;
	} else {
		// the red satin bow: a soft sheen across it, deeper in the folds
		float ndl = clamp(dot(nv, unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0))), 0.0, 1.0);
		c = mix(bow_dark_col, bow_col, 0.55 + 0.45 * ndv);
		c = mix(c, vec3(1.0, 0.75, 0.78), pow(1.0 - ndv, 3.0) * 0.25 + pow(ndl, 8.0) * 0.1);
		rough = 0.3;
		spec = 0.5;
		back = bow_col * 0.25;
		rim = 0.3;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	// (a faint warm glow in the shade under her jaw: the light bounced up off her robe)
	EMISSION = pow(skin_col * vec3(1.0, 0.62, 0.5), vec3(2.2)) * 0.13 * under;
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
