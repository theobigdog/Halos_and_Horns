# The angels' starter head (AH; Dec 8 night): ONE unisex face for the four angel starter sets on angel_body.gd (AB),
# each set its own hair and colouring (`style`): "soft" (the Novice: short soft hair, a fringe), "neat" (the
# Sentinel: short, swept back, a silver winged circlet), "hood" (the Pilgrim: a travelling hood framing the face, a
# fringe under it, the cowl over the shoulders), "curly" (the Herald: a mop of curls and a ribbon tied in a bow).
# An original face, pleasant and youthful, neither clearly a man's nor a woman's.
#
# STRUCTURE FIRST, on the demon starter head's shape (demon_body.gd head_r, so both starter bodies are one family;
# the first face here, built from horizontal sections, read long and boxy, its cheek turning so sharply it shaded a
# dark band): an ellipsoid skull pushed into a cranium, temples tucked in under the hair, cheekbones the widest, a
# gently rounded cheek, a shortish lower face tapering to a soft U chin, the jaw's angle under the ear (_base_r); on
# it the forms (_forms): a soft brow ridge, sockets with the lids rounding over the eyeball, the nose's bridge, tip
# and wings, the muzzle, the lips' closed friendly smile, the chin's pad. Human ears. The eyes, brows, lips and blush
# are painted in the shader on the rest position (front projection).
# The hair is ONE smooth shell over the skull (strand lines and sheen in the shader), covering the temples and the
# tops of the ears; curls are the shell's own lumps (COLOR carries each curl's height and angle). The neck is its own
# shadowless mesh (the jaw's shade painted), 1.6 mm outside the body's neck where the two meet.
#
#   add(sk, role, style, palette)   head, neck, hair (and circlet / hood / ribbon) on the skeleton
#   hull(style)                     head and hair points above y 1.97 in head-bone space (the team halo fits to it)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const AB = preload("res://scripts/tall/starter/angel_body.gd")

const HC := Vector3(0.0, 2.093, 0.016)

# The skull's radii (x, up, forward) round HC
const HEAD_R := Vector3(0.11, 0.152, 0.142)
const BROW_Y := 0.033

# Features (from HC)
const EYE := Vector2(0.039, 0.006)
const EYE_W := 0.0232
const NOSE_Y := -0.034      # the tip
const MOUTH_Y := -0.063
const MOUTH_W := 0.0195
const CHIN_Y := -0.091
const EAR := Vector3(0.101, -0.014, -0.02)

const P_SKIN := 0.0
const P_HAIR := 1.0
const P_METAL := 2.0
const P_CLOTH := 3.0
const P_TRIM := 4.0

const PALETTE := {
	"skin": "#e9c3a4",
	"hair": "#8a5a3a", "hair_dark": "#3e2414", "hair_light": "#d9a878",
	"eyes": "#5a7fa8", "eyes_ring": "#1f3048",
	"brows": "#5a3a24", "lashes": "#2a1a10", "lids": "#b88a78",
	"lips": "#c98078", "blush": "#ee9c88",
	"metal": "#d8dde6", "cloth": "#8a6a48", "cloth2": "#e9dcc0", "trim": "#d9b45a",
}

static var _cache := {}


static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


# ---------------- the skull and face (rebuilt Dec 8 night on the demon starter head's shape, demon_body.gd) ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


# The bare skull the way `d` points (from HC): an ellipsoid shaped as the demon starter's head is, so both starter
# bodies read as one family. The cranium fuller behind with the forehead sloping back toward the top; the forehead's
# sides rounding back into the hair and the temples hollowing behind the outer brows (the face NARROWER at the temples
# than at the cheekbones); cheekbones the widest, a little below the eyes; the lower face shorter than the demon's (the
# chin ~7% higher) and fuller in the cheek (a gentle round into the side, no hard turn: the old face shaded a dark
# band there); the jaw tapering from under the ears to a soft round chin (a U), the underside lifted behind so there's
# a jaw angle under each ear and the neck goes up behind the chin.
static func _base_r(d: Vector3) -> Vector3:
	var p := d * HEAD_R
	var front := smoothstep(-0.2, 0.75, d.z)
	var back := smoothstep(0.15, -0.75, d.z)
	var low := clampf(-d.y, 0.0, 1.0)
	var ax := absf(d.x)
	p.z *= 1.0 + 0.09 * back * g(d.y - 0.15, 0.55)
	p.z *= 1.0 - 0.07 * front * smoothstep(0.2, 0.85, d.y)
	p.y *= 1.0 + 0.03 * smoothstep(0.3, 0.9, d.y) * back
	p.x *= 1.0 - 0.06 * smoothstep(0.1, 0.8, d.y) * smoothstep(-0.1, 0.6, d.z)
	p.x *= 1.0 - 0.05 * g(d.y - 0.22, 0.2) * g(d.z - 0.42, 0.3)
	p.x *= 1.0 + 0.035 * g(d.y + 0.06, 0.15) * smoothstep(-0.2, 0.45, d.z)
	var fb := smoothstep(0.05, 0.55, d.z)
	if d.y < 0.0:
		# (the back of the skull taken lower than the demon's, rounding in under the occiput into the neck: room for a nape)
		p.y *= lerpf(1.0, lerpf(lerpf(0.62, 0.76, fb), 0.72, back), smoothstep(0.0, 0.7, low))
		p.z *= 1.0 - 0.1 * smoothstep(0.2, 0.8, low) * back
	var nar := smoothstep(-0.15, 1.0, low)
	p.x *= 1.0 - 0.47 * nar * (0.75 + 0.25 * front)
	p.z *= 1.0 - 0.1 * smoothstep(0.3, 0.9, low) * (1.0 - front)
	# the chin a soft U: its lowest part kept broad
	p.x *= 1.0 + 0.22 * smoothstep(-0.075, -0.11, p.y) * smoothstep(0.2, 0.6, d.z)
	p.x *= 1.0 + 0.14 * g(p.y + 0.08, 0.022) * smoothstep(-0.1, 0.4, d.z)
	# the cheek at the mouth's height kept in (seen three-quarter it bulged past the jaw)
	p.x *= 1.0 - 0.05 * g(p.y + 0.05, 0.025) * smoothstep(0.3, 0.8, d.z)
	# the front a touch flatter than the sides, turning back gently (much less than the demon's: a round cheek)
	if d.z > 0.0:
		p.z *= 1.0 - 0.03 * smoothstep(0.35, 0.85, ax) * smoothstep(-0.7, -0.1, d.y) * smoothstep(0.75, 0.2, d.y)
	return p


# The face's forms on the skull's front (z forward): the demon's structure, friendlier and softer.
static func _forms(p: Vector3, d: Vector3) -> Vector3:
	var f := smoothstep(0.2, 0.7, d.z)
	if f <= 0.0:
		return p
	var x := p.x
	var y := p.y
	var ax := absf(x)
	var z := 0.0
	# the brow ridge over each eye, soft between them (a little dip at the nose's root)
	z += 0.0046 * g(y - BROW_Y - 0.06 * (ax - EYE.x) * (ax - EYE.x) / 0.01, 0.012) * smoothstep(0.095, 0.06, ax)
	z -= 0.0018 * g2(x, y - EYE.y - 0.012, 0.011, 0.01)
	# the sockets, the lids rounding over the eyeball in them (the eye is painted on the lid's round)
	z -= 0.0115 * g2(ax - EYE.x, y - EYE.y, 0.023, 0.019)
	z += 0.0072 * g2(ax - EYE.x, y - EYE.y, 0.0165, 0.0108)
	# the nose: a bridge from between the eyes, a rounded tip forward, slim wings, tucked under
	var rise := clampf((EYE.y + 0.004 - y) / (EYE.y + 0.004 - NOSE_Y), 0.0, 1.0)
	var nb := smoothstep(EYE.y + 0.012, EYE.y - 0.004, y) * smoothstep(NOSE_Y - 0.008, NOSE_Y + 0.004, y)
	z += (0.004 + 0.0115 * pow(rise, 1.2)) * exp(-pow(x / (0.0068 + 0.0024 * rise), 2.0)) * nb
	z += 0.0115 * g2(x, y - NOSE_Y - 0.001, 0.0092, 0.0082)
	z += 0.004 * (g2(x - 0.0108, y - NOSE_Y + 0.0018, 0.0058, 0.0055) + g2(x + 0.0108, y - NOSE_Y + 0.0018, 0.0058, 0.0055))
	z -= 0.0026 * g2(x, y - NOSE_Y + 0.0105, 0.012, 0.0032)
	# the muzzle round the mouth, the lips (a closed, friendly smile), the dent under the lower lip
	z += 0.0045 * g2(x, y - MOUTH_Y + 0.002, 0.026, 0.022)
	var m := clampf(x / MOUTH_W, -1.4, 1.4)
	var ym := mouth_line(x)
	z += 0.0028 * exp(-pow((y - ym - 0.0045) / 0.0034, 2.0)) * exp(-pow(m / 0.95, 4.0))
	z += 0.0034 * exp(-pow((y - ym + 0.0052) / 0.0042, 2.0)) * exp(-pow(m / 0.85, 4.0))
	z -= 0.0012 * exp(-pow((y - ym) / 0.0012, 2.0)) * smoothstep(MOUTH_W * 1.15, MOUTH_W * 0.8, ax)
	z -= 0.0022 * g2(x, y - MOUTH_Y + 0.018, 0.016, 0.0045)
	# the chin: a broad soft round under the lower lip
	z += 0.0068 * g2(x, y - CHIN_Y, 0.024, 0.015)
	# the cheekbones' fronts, high, and the cheek under them full and round (no hollow)
	z += 0.0045 * g2(ax - 0.058, y + 0.014, 0.022, 0.015)
	z += 0.002 * g2(ax - 0.05, y + 0.03, 0.024, 0.02)
	p.z += z * f
	return p


static func _head_r(d: Vector3) -> Vector3:
	return _forms(_base_r(d), d)


# The smile: the line between the lips, the corners turned up a little.
static func mouth_line(x: float) -> float:
	var m := clampf(x / MOUTH_W, -1.0, 1.0)
	return MOUTH_Y + 0.0026 * m * m * m * m + 0.0006 * m * m


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, _role: String, style: String, palette := {}) -> void:
	var pal := palette.duplicate()
	if style == "hood":
		pal["hooded"] = true
	var one := material(pal, false, false)
	K.put(sk, "AngelHead_Skin", _skin_mesh(), one)
	K.put(sk, "AngelHead_Neck", _neck_mesh(), material(pal, false, true))
	K.put(sk, "AngelHead_Hair", _hair_mesh(style), one)
	if style == "soft":
		K.put(sk, "AngelHead_Nape", _nape_mesh(), material(pal, false, true))
	var extra := _extra_mesh(style)
	if extra != null:
		var mi := K.put(sk, "AngelHead_Wear", extra, material(pal, true, false))
		if style == "hood":
			# (the hood casts no shadow on the face: it read as a black mask; the face paints its soft shade instead)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func hull(style: String) -> PackedVector3Array:
	var key := "hull_" + style
	if _cache.has(key):
		return _cache[key]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	var ms := [_skin_mesh(), _hair_mesh(style)]
	var ex := _extra_mesh(style)
	if ex != null:
		ms.append(ex)
	for m in ms:
		for p: Vector3 in (m as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache[key] = out
	return out


# ---------------- small tools ----------------

static func _spread(n: int, lo: float, hi: float, dens: Callable) -> Array:
	var steps := 600
	var cum := [0.0]
	for k in steps:
		cum.append(float(cum[k]) + float(dens.call(lerpf(lo, hi, (k + 0.5) / steps))))
	var total: float = cum[steps]
	var out := []
	var kk := 0
	for i in n + 1:
		var want := total * i / n
		while kk < steps - 1 and float(cum[kk + 1]) < want:
			kk += 1
		var f := clampf((want - float(cum[kk])) / maxf(float(cum[kk + 1]) - float(cum[kk]), 1e-9), 0.0, 1.0)
		out.append(lerpf(lo, hi, (kk + f) / steps))
	return out


static func _dir(th: float, ph: float) -> Vector3:
	return Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))


static func _renormal(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in n.size():
		if n[i].length_squared() < 0.5:
			n[i] = Vector3.UP
	arr[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# ---------------- the skin: head and ears ----------------

static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_SKIN)
	# rows closest through the face (the eyes, the nose, the mouth), columns closest at the front
	var ths := _spread(52, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.2 * smoothstep(0.35, 0.6, th) * smoothstep(2.1, 1.85, th) + 1.6 * exp(-pow((th - 1.15) / 0.18, 2.0)) \
				+ 1.2 * exp(-pow((th - 1.5) / 0.14, 2.0)))
	var phs := _spread(64, -PI, PI, func(ph: float) -> float:
		return 1.0 + 2.2 * exp(-pow(ph / 0.8, 2.0)) + 1.6 * exp(-pow(ph / 0.3, 2.0)))
	var rows := []
	for th: float in ths:
		var row := []
		for j in 64:
			row.append(HC + _head_r(_dir(th, phs[j])))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - HC, true)
	for s: float in [-1.0, 1.0]:
		b.group()
		_ear(b, s)
	_cache["skin"] = _renormal(b.commit())
	return _cache["skin"]


# A human ear: a rounded C close to the head (its top the broadest, a soft lobe below), the bowl cupped forward and
# the rim rolled; the root sunk into the side of the head.
static func _ear(b, s: float) -> void:
	var c := HC + EAR * Vector3(s, 1, 1)
	var out := Vector3(s, 0.0, 0.18).normalized()
	var up := Vector3(0.0, 1.0, -0.12).normalized()
	up = (up - out * up.dot(out)).normalized()
	var fwd := out.cross(up) * s
	b.blob(c, 8, 14, func(d: Vector3) -> Vector3:
		var u := d.x * s
		var v := d.y
		var w := d.z
		# broad round top, narrowing to the lobe; the back edge fuller than the front
		var width := lerpf(0.68, 1.0, smoothstep(-0.95, 0.05, v)) * (1.0 - 0.12 * smoothstep(0.55, 1.0, v))
		width *= 1.0 + 0.08 * clampf(-w, 0.0, 1.0)
		var rr := v * v + w * w
		var bowl := 0.0042 * maxf(0.0, 1.0 - rr / 0.5) if u > 0.0 else 0.0
		var rim := 0.0012 * exp(-pow((rr - 0.78) / 0.12, 2.0)) if u > 0.0 else 0.0
		return out * (u * 0.0085 - bowl + rim + 0.0012) + up * (v * 0.0255) + fwd * (w * 0.0165 * width))


# ---------------- the neck (its own mesh, no shadows on it) ----------------

static func _neck_mesh() -> ArrayMesh:
	if _cache.has("neck"):
		return _cache["neck"]
	var b := K.Bag.new()
	b.use(AB.rule())
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	var ys := []
	for i in 6:
		ys.append(1.84 + 0.01 * i)
	for i in 16:
		ys.append(1.9 + 0.004 * i)
	for i in 9:
		ys.append(1.965 + 0.01 * i)
	var rings := []
	for y: float in ys:
		var r := K.curve(AB.NECK, y)
		var round := _torso_round(y) if y < 1.975 else PackedFloat32Array()
		var ring := []
		for j in 30:
			var a := TAU * j / 30.0
			var rj := r
			if not round.is_empty():
				var tr := _round_at(round, a)
				rj = maxf(r - 0.004, tr + 0.0016 - 3.0 * maxf(tr - r, 0.0))
			ring.append(Vector3(cos(a) * rj, y, sin(a) * rj * 1.05 + AB.neck_zc(y)))
		rings.append(ring)
	b.tube(rings, false)
	var m := b.commit()
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		var w := 1.0 - smoothstep(1.95, 1.975, v[i].y)
		if w > 0.0:
			var an := atan2((v[i].z - AB.neck_zc(v[i].y)) / 1.05, v[i].x)
			n[i] = n[i].lerp(AB._neck_normal(v[i].y, an), w).normalized()
	arr[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_cache["neck"] = out
	return out


static func _torso_round(y: float) -> PackedFloat32Array:
	var zc := AB.neck_zc(y)
	var out := PackedFloat32Array()
	out.resize(360)
	out.fill(-1.0)
	var best := PackedFloat32Array()
	best.resize(360)
	best.fill(9.0)
	for k in 720:
		var p := AB.torso_point(y, TAU * k / 720.0)
		var vv := Vector2(p.x, (p.z - zc) / 1.05)
		var deg := fposmod(atan2(vv.y, vv.x), TAU) * 360.0 / TAU
		var bin := int(roundf(deg)) % 360
		var off := absf(deg - roundf(deg))
		if off < best[bin]:
			best[bin] = off
			out[bin] = vv.length()
	for pass_i in 8:
		for d in 360:
			if out[d] < 0.0:
				var l := out[(d + 359) % 360]
				var nn := out[(d + 1) % 360]
				out[d] = maxf(l, nn) if l < 0.0 or nn < 0.0 else 0.5 * (l + nn)
	return out


static func _round_at(round: PackedFloat32Array, a: float) -> float:
	var deg := fposmod(a, TAU) * 360.0 / TAU
	var i := int(floorf(deg)) % 360
	return lerpf(round[i], round[(i + 1) % 360], deg - floorf(deg))


# ---------------- the hair ----------------
# Each style: its hairline (height from HC by the signed angle round the head, 0 the front, + the left), the shell's
# depth by direction, a fringe (the front edge's soft scallops) and curls.
const HAIRLINES := {
	"soft": [[-4.08, -0.062], [-3.1416, -0.066], [-2.75, -0.056], [-2.6, -0.047], [-2.3, -0.026], [-2.1, 0.003], [-1.95, 0.019], [-1.8, 0.024],
		[-1.65, 0.022], [-1.45, 0.019], [-1.25, 0.021], [-1.05, 0.03], [-0.75, 0.042], [-0.4, 0.047], [0.0, 0.05], [0.4, 0.047],
		[0.75, 0.042], [1.05, 0.03], [1.25, 0.021], [1.45, 0.019], [1.65, 0.022], [1.8, 0.024], [1.95, 0.019], [2.1, 0.003],
		[2.3, -0.026], [2.6, -0.047], [2.75, -0.056], [3.1416, -0.066], [4.08, -0.062]],
	"neat": [[-4.08, -0.066], [-3.1416, -0.072], [-2.3, -0.052], [-1.85, -0.026], [-1.55, -0.012], [-1.3, 0.0], [-1.0, 0.04],
		[-0.7, 0.068], [-0.35, 0.075], [0.0, 0.077], [0.35, 0.075], [0.7, 0.068], [1.0, 0.04], [1.3, 0.0], [1.55, -0.012],
		[1.85, -0.026], [2.3, -0.052], [3.1416, -0.072], [4.08, -0.066]],
	"hood": [[-4.08, -0.07], [-3.1416, -0.078], [-2.3, -0.06], [-1.85, -0.03], [-1.55, -0.016], [-1.3, -0.004], [-1.05, 0.028],
		[-0.7, 0.076], [-0.3, 0.086], [0.0, 0.088], [0.4, 0.088], [0.75, 0.076], [1.05, 0.028], [1.3, -0.004], [1.55, -0.016],
		[1.85, -0.03], [2.3, -0.06], [3.1416, -0.078], [4.08, -0.07]],
	"curly": [[-4.08, -0.06], [-3.1416, -0.066], [-2.3, -0.05], [-1.85, -0.024], [-1.55, -0.01], [-1.3, 0.004], [-1.05, 0.034],
		[-0.7, 0.058], [-0.35, 0.066], [0.0, 0.069], [0.35, 0.066], [0.7, 0.058], [1.05, 0.034], [1.3, 0.004], [1.55, -0.01],
		[1.85, -0.024], [2.3, -0.05], [3.1416, -0.066], [4.08, -0.06]],
}


static func hairline(style: String, az: float) -> float:
	var y := K.curve(HAIRLINES[style], az)
	if style == "soft":
		# the fringe's locks ending in soft points (the Novice's swept across from a part on the left, lower over the right)
		var fr := smoothstep(1.2, 0.55, absf(az))
		if style == "soft":
			y += fr * (0.03 * smoothstep(-0.9, 0.7, az) - 0.02)
		y -= 0.011 * fr * pow(0.5 + 0.5 * cos(az * 8.0 + 0.6), 3.0)
	if style == "soft":
		# a broken nape: short layers ending in points, no straight line round the back
		var nape := smoothstep(2.15, 2.6, absf(az))
		y -= nape * (0.002 + 0.008 * pow(0.5 + 0.5 * cos(az * 11.0 + 0.3), 3.0))
	return y


static func _depth(style: String, d: Vector3) -> float:
	var top := smoothstep(-0.2, 0.8, d.y)
	var front := smoothstep(0.0, 0.8, d.z)
	match style:
		"neat":
			return lerpf(0.0065, 0.013, top) + 0.003 * front * top
		"curly":
			return lerpf(0.012, 0.02, top)
		_:
			if style == "soft":
				# short layers: fuller over the crown and the swept front, close at the sides and nape; the part on the left
				var az := atan2(d.x, d.z)
				var part := 0.0035 * exp(-pow((az - 0.42) / 0.07, 2.0)) * smoothstep(0.25, 0.6, d.y) * smoothstep(-0.3, 0.3, d.z)
				return lerpf(0.005, 0.0095, top) + 0.004 * front * top - part
			return lerpf(0.006, 0.013, top) + 0.005 * front * top


# Fibonacci curl centres over the head (directions), for the curly mop.
static func _curls() -> Array:
	if _cache.has("curls"):
		return _cache["curls"]
	var out := []
	var n := 260
	for i in n:
		var yv := 1.0 - 2.0 * (float(i) + 0.5) / n
		if yv < -0.55:
			continue
		var r := sqrt(1.0 - yv * yv)
		var ph := float(i) * 2.39996323
		out.append(Vector3(r * sin(ph), yv, r * cos(ph)))
	_cache["curls"] = out
	return out


# [height 0..1, angle round its curl / TAU] of the curl at direction d.
static func _curl_at(d: Vector3) -> Vector2:
	var best := 0.0
	var ang := 0.0
	for c: Vector3 in _curls():
		var dd := d.distance_to(c)
		if dd < 0.2:
			var h := maxf(0.0, 1.0 - pow(dd / 0.155, 2.0))
			if h > best:
				best = h
				var t1 := c.cross(Vector3.UP if absf(c.y) < 0.9 else Vector3.RIGHT).normalized()
				var t2 := c.cross(t1)
				ang = (atan2((d - c).dot(t2), (d - c).dot(t1)) + PI) / TAU
	return Vector2(sqrt(best), ang)


# The shell the way d points: under the skin below the hairline, out to its depth just over it.
static func _shell_r(style: String, d: Vector3, cc := Vector2.ZERO) -> Vector3:
	var p := _head_r(d)
	var az := atan2(p.x, p.z)
	var line := hairline(style, az)
	var on := smoothstep(line - 0.0015, line + 0.0035, p.y)
	var th := _depth(style, d)
	if style == "curly":
		th += 0.011 * cc.x
	# (a thin edge where it leaves the skin, filling out over 2.5 cm above it: no ledge)
	var edge := 0.0032 if style != "curly" else 0.006
	var full := smoothstep(line, line + 0.045, p.y)
	var lo := 0.0007 if style == "soft" else -0.004
	return p + d * (lerpf(lo, edge, on) + (th - edge) * full * full * (3.0 - 2.0 * full))


# The Novice's broken nape: short pointed locks lying down over the back of the neck from under the shell's edge, of
# uneven lengths, so no straight line runs round the back.
static func _nape_locks(b: K.Bag) -> void:
	var n := 9
	for i in n:
		var u := lerpf(-1.0, 1.0, (float(i) + 0.5) / n)
		var az := wrapf(PI + 0.42 * u + 0.02 * sin(float(i) * 2.7), -PI, PI)
		var mid := 1.0 - u * u
		# longest in the middle, short at the sides: the group tapers to a point down the nape
		var drop := 0.008 + 0.03 * mid * (0.85 + 0.15 * sin(float(i) * 3.1 + 0.4))
		var half := 0.006 + 0.005 * mid
		var y0 := HC.y + hairline("soft", az) + 0.004
		var y1 := y0 - 0.004 - drop
		# lying ON the neck: from under the shell's edge down and in to 2.5 mm off the neck, pointing down; the lower
		# end drawn toward the middle of the nape
		var az1 := wrapf(PI + (az - PI) * 0.92, -PI, PI)
		var start := _outer_at(az, y0) + Vector3(sin(az), 0.0, cos(az)) * 0.0012
		var rows := 7
		var prev := []
		for k in rows + 1:
			var t := float(k) / rows
			var y := lerpf(y0, y1, t)
			var a := lerp_angle(az, az1, t)
			var p := start.lerp(_neck_off(a, y1, 0.0025), t)
			p.y = y
			p = _keep_off(p, a, 0.0022)
			var side := Vector3(cos(a), 0.0, -sin(a))
			var w := half * (1.0 - pow(t, 1.4))
			var o := Vector3(sin(a), 0.0, cos(a))
			b.paint(Color(0, 0, 0, 1), P_HAIR)
			var row := [b.add(p - side * w), b.add(p + o * 0.0009 * (1.0 - t)), b.add(p + side * w)]
			if prev.size() > 0:
				for m in 2:
					b.tri(prev[m], prev[m + 1], row[m + 1], o)
					b.tri(prev[m], row[m + 1], row[m], o)
			prev = row


# A point `off` outside the neck's skin at height y the way `a` points.
static func _neck_off(a: float, y: float, off: float) -> Vector3:
	var zc := AB.neck_zc(y)
	var nr := AB.neck_skin_r(y) + off
	return Vector3(sin(a) * nr, y, zc + cos(a) * nr * 1.05)


# p kept at least `off` outside the neck and the head (pushed out level, the way `a` points).
static func _keep_off(p: Vector3, a: float, off: float) -> Vector3:
	var o := Vector3(sin(a), 0.0, cos(a))
	for k in 40:
		var d := (p - HC).normalized()
		var lim := maxf(_head_r(d).length(), _shell_r("soft", d).length()) + off
		var zc := AB.neck_zc(p.y)
		var nr := AB.neck_skin_r(p.y) + off
		var in_neck := p.y < 2.06 and Vector2(p.x, (p.z - zc) / 1.05).length() < nr
		if (p - HC).length() >= lim and not in_neck:
			break
		p += o * 0.001
	return p


# The outside of head, hair shell and neck at height y the way az points, found along a level ray in toward the
# head's axis.
static func _outer_at(az: float, y: float) -> Vector3:
	var dir := Vector3(sin(az), 0.0, cos(az))
	var r := 0.2
	while r > 0.0:
		var p := Vector3(HC.x, y, HC.z) + dir * r
		var d := (p - HC).normalized()
		var lim := maxf(_head_r(d).length(), _shell_r("soft", d).length())
		if (p - HC).length() < lim or _in_body(p):
			return p
		r -= 0.0015
	return Vector3(HC.x, y, HC.z)


static func _nape_mesh() -> ArrayMesh:
	if _cache.has("nape"):
		return _cache["nape"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	_nape_locks(b)
	# Shaded as the back of the hair is (out and a little up), not as their own faces: they lie on the skull's
	# underside where it rounds in to the neck, facing down, and came out black. Drawn shadowless, as the neck is.
	var arr := b.commit().surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		var o := Vector3(v[i].x - HC.x, 0.0, v[i].z - HC.z).normalized()
		nr[i] = (o * 0.85 + Vector3.UP * 0.3).normalized()
	arr[Mesh.ARRAY_NORMAL] = nr
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_cache["nape"] = m
	return m


static func _hair_mesh(style: String) -> ArrayMesh:
	var key := "hair_" + style
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var lat := 30 if style != "curly" else 38
	var lon := 80 if style == "neat" or style == "hood" else (120 if style == "soft" else 104)
	var rows := []
	for i in lat + 1:
		rows.append([])
	for j in lon:
		var ph := TAU * j / lon - PI
		var dir := Vector3(sin(ph), 0, cos(ph))
		# (the Novice's shell starts ON its hairline, so its edge is the mesh's own border: one smooth curve; dipping under
		# the skin made the edge where two meshes cross, stair-stepped wherever the line runs steeply)
		var want := hairline(style, ph) - (0.0 if style == "soft" else 0.006)
		var lo := -PI * 0.5
		var hi := PI * 0.5
		for k in 22:
			var mid := (lo + hi) * 0.5
			if _head_r(dir * cos(mid) + Vector3.UP * sin(mid)).y < want:
				lo = mid
			else:
				hi = mid
		var e0 := (lo + hi) * 0.5
		for i in lat + 1:
			var v := float(i) / lat
			# (rows crowd at the hairline, where the shell rises out of the skin)
			var e := lerpf(e0, PI * 0.5 - 0.0001, pow(v, 1.5))
			var d := (dir * cos(e) + Vector3.UP * sin(e)).normalized()
			var cc := _curl_at(d) if style == "curly" else Vector2.ZERO
			b.paint(Color(cc.x, cc.y, 0.0, 1.0), P_HAIR)
			rows[i].append(b.add(HC + _shell_r(style, d, cc)))
	for i in lat:
		for j in lon:
			var j2 := (j + 1) % lon
			var a: int = rows[i][j]
			var bb: int = rows[i][j2]
			var c: int = rows[i + 1][j2]
			var dd: int = rows[i + 1][j]
			var o: Vector3 = (b.v[a] + b.v[c]) * 0.5 - HC
			b.tri(a, bb, c, o)
			b.tri(a, c, dd, o)
	_cache[key] = _renormal(b.commit())
	return _cache[key]


# ---------------- what is worn on the head ----------------

static func _extra_mesh(style: String) -> ArrayMesh:
	var key := "extra_" + style
	if _cache.has(key):
		return _cache[key]
	var m: ArrayMesh = null
	match style:
		"neat":
			m = _circlet()
		"hood":
			m = _hood()
		"curly":
			m = _ribbon()
	_cache[key] = m
	return m


# A point on the hair's outside the way d points (the shell, or the head where there is none), pushed `out` further.
static func _over(style: String, d: Vector3, out: float) -> Vector3:
	var cc := _curl_at(d) if style == "curly" else Vector2.ZERO
	var s := _shell_r(style, d, cc)
	var h := _head_r(d)
	var p := s if s.length() > h.length() else h
	return HC + p + d * out


# A ring round the head on a tilted plane: elevation at the front e0, at the back e1.
static func _ring_dirs(n: int, e0: float, e1: float) -> Array:
	var out := []
	for i in n:
		var az := TAU * i / n - PI
		var k := 0.5 - 0.5 * cos(az)        # 0 front .. 1 back
		var e := lerpf(e0, e1, k)
		out.append(Vector3(sin(az) * cos(e), sin(e), cos(az) * cos(e)))
	return out


# The Sentinel's winged circlet: a slim silver band round the brow, a pale-blue stone at the front, a small swept
# wing at each temple.
static func _circlet() -> ArrayMesh:
	var b := K.Bag.new()
	b.use(K.HEAD)
	var n := 72
	var dirs := _ring_dirs(n, 0.5, 0.42)
	var pts := []
	var outs := []
	for d: Vector3 in dirs:
		pts.append(_over("neat", d, 0.0012))
		outs.append(d)
	b.group()
	b.paint(Color(0.86, 0.88, 0.92), P_METAL)
	# (a flat band: rows at its top and bottom edges, in and out)
	var rows := [[], [], [], []]
	for i in n:
		var p: Vector3 = pts[i]
		var o: Vector3 = outs[i]
		var up := Vector3.UP - o * o.y
		up = up.normalized()
		rows[0].append(p - up * 0.0062)
		rows[1].append(p - up * 0.0062 + o * 0.0032)
		rows[2].append(p + up * 0.0062 + o * 0.0032)
		rows[3].append(p + up * 0.0062)
	var tr := []
	for i in n:
		tr.append([rows[0][i], rows[1][i], rows[2][i], rows[3][i]])
	tr.append(tr[0])
	b.tube(tr, false)
	# the stone at the front
	var fd: Vector3 = dirs[n / 2]
	var fc: Vector3 = pts[n / 2] + fd * 0.004
	b.group()
	b.paint(Color(0.55, 0.78, 0.98), P_METAL + 0.5)
	b.blob(fc, 6, 10, func(d: Vector3) -> Vector3:
		return Vector3(d.x * 0.0068, d.y * 0.0085, maxf(d.z, -0.2) * 0.0042))
	# the wings: three swept feathers each, rising up and back from the temples
	for s: float in [-1.0, 1.0]:
		var at := n / 2 + int(s * n * 0.2)
		var base: Vector3 = pts[at]
		var o: Vector3 = outs[at]
		for f in 3:
			b.group()
			b.paint(Color(0.9, 0.92, 0.96), P_METAL)
			var len := 0.05 - 0.01 * f
			var ang := 0.55 + 0.32 * f
			var back := Vector3(0, 0, -1)
			var dirv := (Vector3.UP * sin(ang) + back * cos(ang) + o * 0.25).normalized()
			var root := base + o * 0.004 + Vector3.UP * (0.002 * f) + back * (0.006 * f)
			var side := dirv.cross(o).normalized()
			var path := []
			var ring_rows := []
			for i in 7:
				var u := float(i) / 6.0
				var c := root + dirv * len * u + Vector3.UP * (0.006 * u * u)
				var w := 0.0068 * sin(PI * clampf(u * 0.92 + 0.08, 0.0, 1.0)) * (1.0 - 0.3 * u) + 0.0005
				ring_rows.append([c - side * w, c + o * 0.0016, c + side * w, c - o * 0.0012])
				path.append(c)
			b.tube(ring_rows, true)
	return _renormal(b.commit())


# The Pilgrim's hood: a soft shell over the hair framing the face (a rolled rim), down into a cowl over the neck and
# shoulders (COWL_CLEAR off the body there), riding the head above and the chest below.
static func _hood_w(p: Vector3) -> Dictionary:
	var h := smoothstep(1.9, 2.02, p.y)
	var bw := AB.body_weights(p)
	var out := {}
	for k in bw:
		out[k] = float(bw[k]) * (1.0 - h)
	out["head"] = float(out.get("head", 0.0)) + h
	return AB._top4(out)


# The face opening: an oval in (az, elevation) round HOOD_EC, HOOD_EH high each way (its top at the hairline,
# its bottom just under the chin); below HOOD_SPLIT the cowl closes round the throat.
const HOOD_EC := -0.2
const HOOD_EH := 0.72
const HOOD_SPLIT := -0.95


static func _hood_open(az: float, e: float) -> float:
	# > 0 inside the face's opening
	return 1.0 - pow(az / 0.95, 2.0) - pow((e - HOOD_EC) / HOOD_EH, 2.0)


# The body's surface radius along the ray from HC (the last point inside the neck or torso), 0 if it misses.
static func _body_exit(d: Vector3) -> float:
	var hit := 0.0
	var steps := 40
	for i in steps:
		var t := 0.4 * float(steps - i) / steps
		var p := HC + d * t
		if _in_body(p):
			hit = t
			break
	if hit <= 0.0:
		return 0.0
	var lo := hit
	var hi := hit + 0.4 / steps
	for k in 14:
		var mid := (lo + hi) * 0.5
		if _in_body(HC + d * mid):
			lo = mid
		else:
			hi = mid
	return lo


static func _in_body(p: Vector3) -> bool:
	if p.y > 2.05 or p.y < 1.55:
		return false
	var zc := AB.neck_zc(p.y)
	if p.y > 1.84:
		var nr := AB.neck_skin_r(p.y)
		if Vector2(p.x, (p.z - zc) / 1.05).length() < nr:
			return true
	if p.y > AB.TOP_Y:
		return false
	# the torso (shoulders out to the arm's joint)
	var a := atan2(p.z - AB.torso_zc(p.y), p.x)
	var q := AB.torso_point(p.y, a)
	var r0 := Vector2(q.x, q.z - AB.torso_zc(p.y)).length()
	return Vector2(p.x, p.z - AB.torso_zc(p.y)).length() < r0


static func _hood_point(az: float, e: float) -> Vector3:
	var d := Vector3(sin(az) * cos(e), sin(e), cos(az) * cos(e))
	var head := _over("hood", d, 0.0) - HC
	var r := head.length() + 0.012 + 0.012 * smoothstep(0.2, -0.6, d.z) * smoothstep(-0.4, 0.6, d.y)
	var be := _body_exit(d)
	if be > 0.0:
		r = maxf(r, be + AB.COWL_CLEAR * lerpf(1.0, 1.5, smoothstep(-0.5, -1.1, e)))
	# a soft point at the back of the crown
	r += 0.012 * exp(-pow((d.y - 0.55) / 0.3, 2.0)) * smoothstep(0.0, -0.8, d.z)
	return HC + d * r


# The cowl's hem round the neck and shoulders: a level capelet (a touch lower at the back), COWL_CLEAR off the body:
# a closed round collar under the chin, its edge one smooth line over the shoulders.
static func _hem_point(az: float) -> Vector3:
	var sd := sin(az) * sin(az)
	var y := 1.832 + 0.008 * cos(az)
	return AB.torso_out(y, PI * 0.5 - az, AB.COWL_CLEAR + 0.05 * sd)


# The cowl below HOOD_SPLIT, `t` (0..1) of the way from the hood's split ring down to the hem: eased between the two,
# kept COWL_CLEAR off the neck and body.
static func _cowl_point(az: float, t: float) -> Vector3:
	var p0 := _hood_point(az, HOOD_SPLIT)
	var p1 := _hem_point(az)
	var p := p0.lerp(p1, t)
	# draped OVER the shoulders' curve: a smooth outward-and-up bow between the split ring and the hem (a straight
	# run cut through the shoulder tops; pushing points out one by one left steps and ragged ends)
	var sd := sin(az) * sin(az)
	var h := Vector3(p.x, 0.0, p.z - AB.neck_zc(1.9)).normalized()
	p += (h * 0.75 + Vector3.UP * 0.65).normalized() * (sin(PI * sqrt(t)) * (0.018 + 0.03 * sd))
	return p


static func _hood() -> ArrayMesh:
	var b := K.Bag.new()
	b.use(_hood_w)
	var col := Color(1, 1, 1)
	var rows_cap := 8
	var rows_ov := 26
	var rows_mid := 2
	var rows_top := rows_cap + rows_ov + rows_mid
	var rows_low := 10
	var rows_n := rows_top + rows_low
	var cols_n := 56
	var e_top := HOOD_EC + HOOD_EH
	var e_bot := HOOD_EC - HOOD_EH
	var grid := []
	var rim := []
	for i in rows_n + 1:
		var v := float(i) / rows_n
		# rows: the crown down to the opening's top, then round the opening's oval at even steps of its angle (so its
		# edge is smooth at the brow and under the chin, no wedge), then down to the split, then the cowl
		var e_row := HOOD_SPLIT
		var al := 0.0
		if i <= rows_cap:
			e_row = lerpf(PI * 0.5 - 0.02, e_top, float(i) / rows_cap)
		elif i <= rows_cap + rows_ov:
			var th := PI * float(i - rows_cap) / rows_ov
			e_row = HOOD_EC + HOOD_EH * cos(th)
			al = 0.95 * sin(th)
		elif i <= rows_top:
			e_row = lerpf(e_bot, HOOD_SPLIT, float(i - rows_cap - rows_ov) / rows_mid)
		var row := []
		for j in cols_n + 1:
			var az := lerpf(al, TAU - al, float(j) / cols_n)
			var azs := wrapf(az, -PI, PI)
			var e := e_row
			if i > rows_top:
				e = HOOD_SPLIT - 0.3 * float(i - rows_top) / rows_low
			b.paint(col, P_CLOTH)
			var hp := _hood_point(azs, e) if i <= rows_top else _cowl_point(azs, float(i - rows_top) / rows_low)
			row.append(b.add(hp, Vector2(float(j) / cols_n, v), Vector2(e, azs)))
		grid.append(row)
		if i >= rows_cap and i <= rows_cap + rows_ov:
			rim.append([_hood_point(al, e_row), _hood_point(-al, e_row)])
	for i in rows_n:
		for j in cols_n:
			var a: int = grid[i][j]
			var bb: int = grid[i][j + 1]
			var c: int = grid[i + 1][j + 1]
			var dd: int = grid[i + 1][j]
			var o: Vector3 = (b.v[a] + b.v[c]) * 0.5 - (HC + Vector3(0, -0.05, -0.01))
			b.tri(a, bb, c, o)
			b.tri(a, c, dd, o)
	# the rolled rim round the face (one side up over the top and down the other)
	var path := []
	for i in range(rim.size() - 1, -1, -1):
		path.append(rim[i][1])
	for i in range(1, rim.size()):
		path.append(rim[i][0])
	if path.size() > 3:
		b.group()
		b.paint(Color(0.85, 0.7, 0.35), P_TRIM)
		var sm := K.spline(path, path.size() * 2)
		var rings := []
		for i in sm.size():
			var p: Vector3 = sm[i]
			var t := ((sm[mini(i + 1, sm.size() - 1)] as Vector3) - (sm[maxi(i - 1, 0)] as Vector3)).normalized()
			var o := (p - HC).normalized()
			o = (o - t * o.dot(t)).normalized()
			var s := t.cross(o).normalized()
			var ring := []
			for j in 8:
				var ph := TAU * j / 8.0
				ring.append(p + o * (0.0045 * cos(ph)) + s * (0.0065 * sin(ph)))
			rings.append(ring)
		b.tube(rings, true)
	# the cowl's hem: a roll round its bottom edge
	b.group()
	b.paint(Color(0.85, 0.7, 0.35), P_TRIM)
	var hem := []
	for j in cols_n:
		hem.append(_cowl_point(wrapf(TAU * j / cols_n, -PI, PI), 1.0))
	var hrings := []
	for j in cols_n + 1:
		var p: Vector3 = hem[j % cols_n]
		var o := Vector3(p.x, 0.0, p.z - 0.0).normalized()
		var ring := []
		for k in 6:
			var ph := TAU * k / 6.0
			ring.append(p + o * (0.004 * cos(ph)) + Vector3.UP * (0.005 * sin(ph)))
		hrings.append(ring)
	b.tube(hrings, false)
	return _renormal(b.commit())


# The Herald's ribbon: a band round the curls (a hairband just behind the fringe) and a bow over the left ear, its
# two tails hanging.
static func _ribbon() -> ArrayMesh:
	var b := K.Bag.new()
	b.use(K.HEAD)
	var n := 64
	var dirs := _ring_dirs(n, 0.62, -0.05)
	var col := Color(1, 1, 1)
	var pts := []
	var outs := []
	for d: Vector3 in dirs:
		pts.append(_over("curly", d, 0.001))
		outs.append(d)
	b.group()
	b.paint(col, P_CLOTH + 0.5)
	var rows := [[], [], [], []]
	for i in n:
		var p: Vector3 = pts[i]
		var o: Vector3 = outs[i]
		var up := (Vector3.UP - o * o.y).normalized()
		rows[0].append(p - up * 0.0075)
		rows[1].append(p - up * 0.0075 + o * 0.0025)
		rows[2].append(p + up * 0.0075 + o * 0.0025)
		rows[3].append(p + up * 0.0075)
	var tr := []
	for i in n:
		tr.append([rows[0][i], rows[1][i], rows[2][i], rows[3][i]])
	tr.append(tr[0])
	b.tube(tr, false)
	# the bow: over the left ear, a little behind
	var at := n / 2 + int(n * 0.31)
	var c: Vector3 = pts[at] + (outs[at] as Vector3) * 0.006
	var o: Vector3 = outs[at]
	var fwd := Vector3(0, 0, 1)
	var up2 := (Vector3.UP - o * o.y).normalized()
	var along := up2.cross(o).normalized()
	for s: float in [-1.0, 1.0]:
		# a loop: a flattened ring
		b.group()
		b.paint(col, P_CLOTH + 0.5)
		# (the loop turns in the plane along the head and out from it, so its broad face looks out; widest at its end)
		var lr := []
		for i in 17:
			var t := float(i) / 16.0 * TAU
			var reach := 0.5 - 0.5 * cos(t)
			var lc := c + along * s * (0.024 * reach) + o * (0.0065 * sin(t)) + up2 * (0.003 * reach)
			var w := 0.0035 + 0.0075 * sqrt(reach)
			lr.append([lc - up2 * w - o * 0.0008, lc - up2 * w + o * 0.0008, lc + up2 * w + o * 0.0008, lc + up2 * w - o * 0.0008])
		b.tube(lr, false)
		# a tail
		b.group()
		b.paint(col, P_CLOTH + 0.5)
		var trs := []
		for i in 8:
			var u := float(i) / 7.0
			var tc := c + along * s * (0.004 + 0.012 * u) - Vector3.UP * (0.07 * u) + o * (0.006 * u) - fwd * 0.01 * u
			var w := 0.0068 - 0.0015 * u
			trs.append([tc - along * w, tc + o * 0.0015, tc + along * w, tc - o * 0.0005])
		b.tube(trs, true)
	# the knot
	b.group()
	b.paint(col, P_CLOTH + 0.5)
	b.blob(c + o * 0.002, 6, 10, func(d: Vector3) -> Vector3: return Vector3(d.x * 0.0075, d.y * 0.0085, d.z * 0.0075))
	return _renormal(b.commit())


# ---------------- the material ----------------

static func material(palette := {}, two_sided := false, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	params["hooded"] = 1.0 if palette.get("hooded", false) else 0.0
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "",
			", shadows_disabled" if no_shadows else ""]
	var consts := "const vec3 HC = vec3(%.5f, %.5f, %.5f);\nconst vec2 EYE = vec2(%.5f, %.5f);\nconst float EYE_W = %.5f;\n" \
			% [HC.x, HC.y, HC.z, EYE.x, EYE.y, EYE_W]
	consts += "const float NOSE_Y = %.5f;\nconst float MOUTH_Y = %.5f;\nconst float MOUTH_W = %.5f;\nconst vec3 EAR = vec3(%.5f, %.5f, %.5f);\n" \
			% [NOSE_Y, MOUTH_Y, MOUTH_W, EAR.x + HC.x, EAR.y + HC.y, EAR.z + HC.z]
	var code := head + SHADER.replace("$CONSTS", consts).replace("$SKIN", AB.SKIN_GLSL)
	return K.material("angel_starter_head" + ("2" if two_sided else "") + ("n" if no_shadows else ""), code, params)


const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 brows_col; uniform vec3 lashes_col; uniform vec3 lids_col;
uniform vec3 lips_col; uniform vec3 blush_col;
uniform vec3 metal_col; uniform vec3 cloth_col; uniform vec3 cloth2_col; uniform vec3 trim_col;
uniform float hooded = 0.0;
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying vec3 onrm;

$CONSTS
$SKIN

void vertex() {
	part = CUSTOM0.w;
	rp = CUSTOM0.xyz;
	vcol = COLOR;
}

float pw(float x, float y) { return pow(abs(x), y); }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }

float mouth_line(float x) { float m = clamp(x / MOUTH_W, -1.0, 1.0); return MOUTH_Y + 0.0026 * m * m * m * m + 0.0006 * m * m; }

// ---- the eyes: open, friendly, a little large; t -1 at the inner corner .. 1 the outer
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return 0.0104 * pw(k, 0.6) + 0.0012 * t - 0.0006; }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return -0.0068 * pw(k, 0.85) + 0.0016 * t + 0.0004; }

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
		vec3 white = vec3(0.93, 0.91, 0.88) * (1.0 - 0.18 * smoothstep(0.35, 1.0, abs(t)));
		vec2 ic = vec2(0.0003 * side, 0.0008);
		vec2 iq = (q - ic) / vec2(0.0118, 0.0122);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		vec3 iris = mix(eyes_col * 1.25, eyes_ring_col, smoothstep(-0.9, 0.9, iq.y) * 0.6);
		float streak = 0.5 + 0.5 * sin(ang * 29.0 + sin(ang * 5.0) * 2.0);
		iris *= 0.82 + 0.3 * streak * smoothstep(0.32, 0.85, r);
		iris = mix(iris, eyes_col * 1.6 + 0.05, (1.0 - smoothstep(0.3, 0.6, r)) * smoothstep(0.26, 0.34, r) * 0.45);
		iris = mix(iris, eyes_ring_col * 0.55, smoothstep(0.82, 0.98, r));
		iris = mix(iris, vec3(0.02, 0.016, 0.014), 1.0 - smoothstep(0.29, 0.34, r));
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		col *= mix(vec3(1.0), vec3(0.72, 0.62, 0.6), smoothstep(-0.0045, 0.0, q.y - up));
		vec2 g1 = ic + vec2(-0.0034 * side, 0.0040);
		vec2 g2 = ic + vec2(0.0032 * side, -0.0034);
		float glint = inside(length(q - g1) - 0.0023);
		glint = max(glint, inside(length(q - g2) - 0.0009) * 0.7);
		col = mix(col, vec3(1.0), glint * in_iris);
		cov = inside(din);
		wet = cov * (1.0 - 0.85 * smoothstep(-0.0045, 0.0, q.y - up));
	}
	// the lash line: firm on top, thickening a little to the outer corner and flicking up past it; a soft lower one
	float lw = mix(0.0019, 0.0032, smoothstep(-0.5, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.97, W * 1.04, abs(q.x)));
	vec2 fa = vec2(W * 0.85, lid_up(0.85) + 0.001);
	vec2 fb = vec2(W + 0.0034, lid_up(1.0) + 0.0028);
	float hk = clamp(dot(q - fa, fb - fa) / dot(fb - fa, fb - fa), 0.0, 1.0);
	lash = max(lash, inside(seg_d(q, fa, fb) - mix(0.0011, 0.0002, hk)));
	float low_line = band(q.y - lo + 0.0004, 0.00045) * smoothstep(-0.7, 0.2, t) * (1.0 - smoothstep(W * 0.9, W, abs(q.x))) * 0.55;
	float crease = band(q.y - up - 0.0048 + 0.0016 * t * t, 0.00055) * (1.0 - smoothstep(0.5, 0.95, abs(t + 0.05))) * 0.4;
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	col = mix(col, lashes_col * 1.6 + 0.05, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	col = mix(col, skin_col * vec3(0.68, 0.56, 0.52), crease * (1.0 - cov));
	cov = max(cov, crease);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec) {
	vec2 f = p.xy - HC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// soft modelling: the temples and the sides of the face a shade deeper, light down the nose and on the cheekbones
	c *= 1.0 - 0.05 * smoothstep(0.07, 0.1, ax) * smoothstep(0.06, 0.0, f.y);
	c *= 1.0 - 0.05 * exp(-pw((ax - 0.07) / 0.02, 2.0) - pw((f.y + 0.05) / 0.025, 2.0));
	vec3 glow = c * vec3(1.06, 1.04, 1.02);
	c = mix(c, glow, exp(-pw(f.x / 0.006, 2.0) - pw((f.y + 0.012) / 0.02, 2.0)) * 0.5);
	c = mix(c, glow, exp(-pw((ax - 0.06) / 0.02, 2.0) - pw((f.y + 0.012) / 0.01, 2.0)) * 0.5);
	// a warm flush on the cheeks and the tip of the nose
	c = mix(c, blush_col, exp(-pw((ax - 0.056) / 0.022, 2.0) - pw((f.y + 0.03) / 0.016, 2.0)) * 0.16);
	c = mix(c, blush_col, exp(-pw(f.x / 0.008, 2.0) - pw((f.y - NOSE_Y) / 0.006, 2.0)) * 0.08);
	// the nostrils and the shade under the tip
	vec2 nq = vec2(ax, f.y) - vec2(0.0078, NOSE_Y - 0.0085);
	float nd = length(nq / vec2(0.0036, 0.0017)) - 1.0;
	c = mix(c, c * vec3(0.55, 0.42, 0.4), inside(nd) * 0.5);
	c *= 1.0 - 0.1 * exp(-pw(f.x / 0.01, 2.0) - pw((f.y - NOSE_Y + 0.0095) / 0.003, 2.0));
	// the lids' soft colour, the socket's shade under the brow
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float ly = q.y - lid_up(lt);
	c = mix(c, lids_col, smoothstep(0.009, 0.0, ly) * step(0.0, ly) * smoothstep(1.25, 0.6, abs(q.x / EYE_W - 0.1)) * 0.35);
	c *= 1.0 - 0.07 * exp(-pw((ax - EYE.x + 0.016) / 0.008, 2.0) - pw((f.y - EYE.y - 0.006) / 0.008, 2.0));
	// the brows: soft, natural, a gentle arch, drawn as fine hairs
	vec2 bq = vec2(ax - EYE.x + 0.001, f.y - EYE.y - 0.0215);
	float bt = bq.x / 0.027;
	float arch = 0.0026 * exp(-pw((bt - 0.3) / 0.75, 2.0)) - 0.0018 * smoothstep(0.6, 1.1, bt);
	float by = bq.y - arch;
	float bw = mix(0.0036, 0.0014, smoothstep(-0.2, 1.05, bt));
	float ang = mix(1.1, -0.1, smoothstep(-0.95, -0.35, bt));
	vec2 hd2 = vec2(cos(ang), sin(ang));
	float across = dot(vec2(bq.x, by), vec2(-hd2.y, hd2.x));
	float alongb = dot(vec2(bq.x, by), hd2);
	float hs = across * 4800.0 + 2.0 * sk_n3(vec3(alongb * 900.0, across * 300.0, 4.0));
	float hairs = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(hs));
	float far_b = smoothstep(0.6, 2.0, fwidth(hs));
	hairs = mix(hairs, 0.5, far_b);
	float edge = abs(by) / bw + 0.3 * (hairs - 0.5) * (1.0 - far_b);
	float brow = (1.0 - smoothstep(0.6, 1.05, edge)) * smoothstep(-1.1, -0.75, bt) * (1.0 - smoothstep(0.92, 1.08, bt));
	brow *= (0.6 + 0.4 * hairs) * mix(0.75, 1.0, smoothstep(-1.0, -0.4, bt));
	c = mix(c, mix(brows_col * 1.6, brows_col, hairs), clamp(brow, 0.0, 1.0) * 0.9);
	float wet;
	vec4 e = eye(q, side, wet);
	c = mix(c, e.rgb, e.a);
	if (wet > 0.5) { rough = 0.16; spec = 0.32; }
	// the lips: a gentle closed smile; the upper lip a shade deeper, the lower fuller with a soft light on it
	float ml = mouth_line(f.x);
	float mx = f.x / MOUTH_W;
	float am = abs(mx);
	float ext = 1.0 - smoothstep(0.92, 1.05, am);
	float bowv = 0.0042 + 0.0007 * exp(-pw((ax - 0.005) / 0.003, 2.0)) - 0.0006 * exp(-pw(f.x / 0.0022, 2.0));
	float up_t = ml + bowv * pw(max(1.0 - mx * mx, 0.0), 0.55);
	float lo_b = ml - 0.0064 * pw(max(1.0 - mx * mx, 0.0), 0.6);
	float up_l = inside(f.y - up_t) * inside(ml - f.y) * ext;
	float lo_l = inside(lo_b - f.y) * inside(f.y - ml) * ext;
	vec3 lc = mix(base, lips_col, 0.75);
	c = mix(c, lc * 0.92, up_l * 0.85);
	vec3 ll = mix(lc, lc * 1.18, exp(-pw(f.x / 0.009, 2.0) - pw((f.y - (ml + lo_b) * 0.5 - 0.0006) / 0.0016, 2.0)) * 0.6);
	c = mix(c, ll, lo_l * 0.85);
	if (lo_l > 0.4 || up_l > 0.4) { rough = 0.35; spec = 0.45; }
	c = mix(c, lips_col * 0.45, band(f.y - ml, 0.00045) * (1.0 - smoothstep(0.98, 1.12, am)) * 0.8);
	c *= 1.0 - 0.12 * exp(-pw((ax - MOUTH_W - 0.0012) / 0.0022, 2.0) - pw((f.y - ml - 0.0012) / 0.0028, 2.0));
	c *= 1.0 - 0.08 * exp(-pw(f.x / 0.013, 2.0) - pw((f.y - lo_b + 0.004) / 0.0025, 2.0));
	return c;
}

// hair: strands flowing from a whorl at the crown, fine lines, a soft sheen band, curls when COLOR says
vec3 hair_paint(vec3 p, vec4 cv, vec3 nv, vec3 vv, inout float rough, inout float spec) {
	vec3 q = p - HC - vec3(0.0, 0.12, -0.05);
	float a = at2(q.x, q.z);
	float len = length(q);
	float s = a * 55.0 + sin(len * 90.0 + a * 3.0) * 1.2 + sk_n3(vec3(a * 6.0, len * 25.0, 5.0)) * 4.0;
	float fw = fwidth(s);
	float strands = 0.5 + 0.5 * sin(s * 6.2832 / 3.0 + sk_n3(vec3(a * 12.0, len * 40.0, 1.0)) * 3.0);
	strands = mix(strands, 0.5, smoothstep(0.3, 1.2, fw));
	float fine = sk_n3(vec3(a * 90.0, len * 30.0, 3.0));
	vec3 c = mix(hair_dark_col, hair_col, 0.62 + 0.22 * strands + 0.16 * fine);
	// deeper toward the roots under the shell's edge and at the nape
	c *= 0.9 + 0.1 * smoothstep(-0.06, 0.06, p.y - HC.y);
	if (cv.r > 0.001) {
		// a curl: a spiral of strands round its centre, darker in its hollows
		float spiral = 0.5 + 0.5 * sin(cv.g * 6.2832 * 2.0 + cv.r * 14.0);
		c = mix(hair_dark_col, hair_col * 1.1, 0.25 + 0.55 * smoothstep(0.0, 0.8, cv.r) + 0.2 * spiral);
	}
	// a sheen across the top (a soft band where the light runs along the strands)
	float sheen = pw(clamp(dot(nv, normalize(vv + vec3(0.0, 0.6, 0.0))), 0.0, 1.0), 6.0);
	c = mix(c, hair_light_col, sheen * 0.35 * (0.6 + 0.4 * strands));
	rough = 0.6; spec = 0.35;
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.52;
	float spec = 0.4;
	float metal = 0.0;
	vec3 back = skin_col * vec3(0.6, 0.3, 0.22) * 0.25;
	float rim = 0.18;
	vec3 nv = normalize(NORMAL);
	vec3 vv = normalize(-VERTEX);
	vec3 q = rp - HC;
	bool neck = vcol.a < 0.75;
	int k = int(part + 0.25);
	if (part < 0.5) {
		c = skin_base(rp, skin_col);
		if (!neck && q.y > -0.15 && q.z > 0.02 && abs(q.x) < 0.12) {
			c = face(c, rp, rough, spec);
		}
		vec3 eq = vec3(abs(rp.x), rp.y, rp.z) - EAR;
		if (abs(rp.x) > 0.085) {
			c = mix(c, blush_col, exp(-dot(eq.yz / vec2(0.032, 0.022), eq.yz / vec2(0.032, 0.022))) * 0.14);
		}
		// under a hood: its soft shade painted over the brow and temples (the hood casts none: it read as a black mask)
		if (hooded > 0.5 && !neck) {
			float sh = smoothstep(0.02, 0.085, q.y) * (0.6 + 0.4 * smoothstep(0.0, 0.05, q.z)) + 0.7 * smoothstep(0.06, 0.1, abs(q.x)) * smoothstep(-0.06, 0.02, q.y);
			c *= 1.0 - 0.26 * clamp(sh, 0.0, 1.0);
		}
		// the jaw's shade on the neck, painted (the neck takes no shadows)
		if (neck) {
			float under = smoothstep(1.93, 2.0, rp.y) * smoothstep(-0.02, 0.05, rp.z - 0.0);
			c *= 1.0 - 0.16 * under;
		}
	} else if (k == 1) {
		c = hair_paint(rp, vcol, nv, vv, rough, spec);
		back = hair_col * 0.15;
		rim = 0.3;
	} else if (k == 2) {
		float gem = fract(part + 0.25) > 0.5 ? 1.0 : 0.0;
		c = gem > 0.5 ? vcol.rgb : metal_col * vcol.rgb;
		metal = gem > 0.5 ? 0.1 : 0.85;
		rough = gem > 0.5 ? 0.12 : 0.28;
		spec = 0.6;
		back = vec3(0.0);
		rim = 0.0;
		if (gem > 0.5) { c *= 1.0 + 0.4 * pw(clamp(dot(nv, vv), 0.0, 1.0), 4.0); }
	} else if (k == 3) {
		// cloth: the hood (cloth_col, the inside a shade paler) or the ribbon (cloth2_col)
		vec3 cc = fract(part + 0.25) > 0.5 ? cloth2_col : cloth_col;
		if (!FRONT_FACING) { cc *= vec3(0.82, 0.8, 0.78); }
		vec2 wq = vec2(rp.x + rp.z * 0.7, rp.y) * 520.0;
		float w = 0.5 + 0.25 * (sin(wq.x) + sin(wq.y));
		w = mix(w, 0.5, smoothstep(0.6, 1.6, length(fwidth(wq))));
		c = cc * (0.95 + 0.08 * w) * (0.95 + 0.07 * sk_n3(rp * vec3(25.0, 10.0, 25.0)));
		rough = 0.85; spec = 0.3; back = vec3(0.0); rim = 0.05;
		if (fract(part + 0.25) > 0.5) { rough = 0.45; spec = 0.5; }
	} else if (k == 4) {
		c = trim_col * (0.9 + 0.1 * sk_n3(rp * 600.0));
		metal = 0.4; rough = 0.45; spec = 0.5; back = vec3(0.0); rim = 0.0;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	METALLIC = metal;
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
