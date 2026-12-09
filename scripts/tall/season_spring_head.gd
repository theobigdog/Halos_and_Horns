# The head of Mother Nature, the Spring of the Four Seasons (her character is scripts/tall/season_spring.gd: a gentle,
# radiant angel in a flowing green-and-gold gown climbed by leafy vines and blossoms, wings of layered petals and leaves,
# a wreath of spring flowers for a crown). An original face built from general traits, started from a copy of
# rising_phoenix_head.gd (itself glass_saint_head.gd's approach: one smooth hairline curve shared by mesh and shader),
# every piece skinned by tall_kit.gd's Bag. Model space at rest: KayKit units, +Z her front, +X her left.
#
# The face (serene and kind, with a touch of whimsy): fair skin with rosy cheeks; soft spring-green eyes with a gold
# ring round the pupil, gently almond (no lift), a wash of green-gold on the lids and a tiny painted leaf past each
# outer corner; soft brown brows; a refined nose; rose lips in a quiet closed smile; a soft rounded U chin
# (jaw_sculpt.gd); a faint dusting of freckles over her nose like pollen.
# The hair: long, thick chestnut with honey-gold lights from a centre parting: ONE smooth shell over her head (strands
# and sheen drawn by the shader), the long hair down her back and in two wavy curtains over her shoulders, warming to
# honey toward the ends. Tucked behind her left ear: a sprig of blossom (BLOSSOM_AT: two flowers, a bud, leaves).
# Leaves, petals, blossoms, stems and butterflies are FLORA_SHADER (season_spring.gd uses it from here for her wings,
# sleeves, overskirt, vines and crown).
#
#   add(sk, role, palette)  face, neck, hair and blossom on the skeleton (palette overrides PALETTE keys)
#   hull()                  head and hair points above y 1.97 in head-bone space (crowns fit to it; not the blossom)
#   NECK                    the neck table (the same as tall_figure.gd's: her torso is fitted round it)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const JS = preload("res://scripts/tall/jaw_sculpt.gd")

# As the other tall heads: the head and its hair are BUILT in a design space (head centre DC) and grown GROW times
# about PIVOT (above the crown), so the chin comes down toward the neck. The shader shrinks rest positions back.
const DC := Vector3(0.0, 2.1015, 0.014)
const DR := Vector3(0.114, 0.164, 0.147)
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
	"skin": "#f9e1d2",
	"hair": "#a26a3c", "hair_dark": "#4c2a15", "hair_light": "#ffe7c2", "hair_gold": "#e2b46c",
	"eyes": "#6e9a44", "eyes_ring": "#22361a", "amber": "#e9cf6a",
	"brows": "#6a4228", "lashes": "#26160c", "lids": "#b9b47a",
	"lips": "#d8727c", "lips_dark": "#a3434f", "blush": "#f3a3a3",
	"freckle": "#c49270", "leaf": "#79b043", "gilt": "#ecc95e",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_HAIR := 1.0      # the under-layer and the locks over her head (design space, grown)
const P_FALL := 2.0      # the long hair: down her back and in front of her shoulders (model space, not grown)

const EYE := Vector2(0.0398, 0.0056)    # an eye's middle from DC (x out from the nose)
const EYE_W := 0.0262                    # an eye's half width (large)
const PART_X := 0.0                      # her centre parting
const FRONT_KEEP := 6                     # the face-framing layers end at the guides' sixth point, on her collarbones
const FRONT_LAYERS := true                # (face-framing layers from her temples, in front of her cheeks, ending on her collarbones:
                                          # longer ones over her bust read as a brown vest; the rest of her hair falls behind)
const NOSE_Y := -0.0308
const MOUTH_Y := -0.0575
const MOUTH_W := 0.0216
const SMILE := 0.0054
const CHIN_Y := -0.1035
const CHIN_TIP := 0.6
const CHIN_FILL := 0.2
const CHIN_LO := -0.1105

# The hairline: its height (from DC) by the SIGNED angle round the head (0 the front, + her left, - her right, +-PI the
# back), one smooth curve through every row (K.curve, the same sum in the shader's `hairline`). Highest at her centre
# parting, sweeping evenly down either side over the corners of her forehead and her temples, down the sides of her face
# (the hair covers her ears), low at the nape. A row past each end of +-PI keeps the curve smooth across the back.
const HAIRLINE := [[-4.08, -0.085], [-3.1416, -0.092], [-2.2, -0.085], [-1.7, -0.066], [-1.45, -0.04], [-1.25, 0.0],
		[-1.05, 0.032], [-0.85, 0.054], [-0.6, 0.068], [-0.3, 0.0755], [0.0, 0.0785], [0.3, 0.0755], [0.6, 0.068],
		[0.85, 0.054], [1.05, 0.032], [1.25, 0.0], [1.45, -0.04], [1.7, -0.066], [2.2, -0.085], [3.1416, -0.092],
		[4.08, -0.085]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var _r := role
	var one := material(false, palette)
	var two := material(true, palette)
	K.put(sk, "SpringHead_Skin", _skin_mesh(), one)
	K.put(sk, "SpringHead_Neck", _neck_mesh(), material(false, palette, true))
	K.put(sk, "SpringHead_Hair", _hair_mesh(), one)
	K.put(sk, "SpringHead_Fall", _fall_mesh(), two)
	K.put(sk, "SpringHead_Blossom", _blossom_mesh(), flora_material())


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for m in [_skin_mesh(), _neck_mesh(), _hair_mesh(), _fall_mesh()]:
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


static func smile_y(x: float) -> float:
	var m := clampf(x / MOUTH_W, -1.3, 1.3)
	return MOUTH_Y + SMILE * m * m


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


# The head's surface the way `d` points (from DC), reshaped below the cheeks by a real lower jaw (JAW).
static func _head_r(d: Vector3) -> Vector3:
	return JS.sculpt(_head_r0(d), JAW)


# Her lower jaw: the angle under each ear about 125 degrees in profile, a jawline tapering from the full cheekbones to a
# soft round chin a little behind her lower lip, a clean under-chin back to the neck. Design units from DC.
const JAW := {
	"gon": Vector2(-0.012, -0.0695), "con": Vector2(-0.0244, -0.0245),
	"chin": Vector3(0.0, -0.0925, 0.1045), "chin_r": Vector3(0.0245, 0.018, 0.019),
	"gw": 0.058, "cw": 0.0225, "cheek_w": 0.097, "cheek_h": 0.064, "k": 0.016, "kc": 0.018, "ko": 0.02,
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
	# the jaw: from high, full cheekbones, tapering a little faster below them (the heart) into the soft chin
	var low := clampf(-d.y / 0.95, 0.0, 1.0)
	var nar := pow(smoothstep(0.03, 1.0, low), 1.1)
	p.x *= 1.0 - 0.5 * nar * (0.55 + 0.45 * front)
	p.x *= 1.0 - 0.07 * smoothstep(0.08, 0.42, low) * (0.55 + 0.45 * front)
	p.z *= 1.0 - 0.08 * pow(low, 2.0) * front
	# (slimmer below the cheekbones than the Saint: the cheek running into the jaw in one easy curve, no moon face)
	p.x *= 1.0 - 0.12 * smoothstep(0.02, 0.5, low) * (0.6 + 0.4 * front)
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
		z += (0.0016 + 0.0088 * pow(rise, 1.1)) * exp(-pow(x / (0.0062 + 0.0018 * rise), 2.0)) * nb
		z += 0.0076 * g2(x, y - NOSE_Y - 0.0013, 0.0078, 0.0068)
		z += 0.0036 * (g2(x - 0.0096, y - NOSE_Y + 0.0034, 0.005, 0.0048) + g2(x + 0.0096, y - NOSE_Y + 0.0034, 0.005, 0.0048))
		z -= 0.0018 * g2(x, y - NOSE_Y + 0.0098, 0.011, 0.0028)
		# the philtrum: two soft ridges from under the nose to the bow's peaks
		var ph := smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.013, y) * smoothstep(MOUTH_Y + 0.004, MOUTH_Y + 0.009, y)
		z += 0.0009 * exp(-pow((ax - 0.0038) / 0.0017, 2.0)) * ph - 0.0005 * exp(-pow(x / 0.002, 2.0)) * ph
		# full lips: the upper one with its bow, the lower one fuller; the line between them; a soft fold under
		var my := smile_y(x)
		var bw := bow(x)
		z += 0.0042 * exp(-pow((y - my - 0.0035 - bw * 0.7) / 0.0031, 2.0)) * exp(-pow(x / 0.0188, 4.0))
		z += 0.0068 * exp(-pow((y - my + 0.0064) / 0.0044, 2.0)) * exp(-pow(x / 0.0172, 4.0))
		z -= 0.0009 * exp(-pow((y - my) / 0.0011, 2.0)) * (1.0 - smoothstep(0.85, 1.1, ax / MOUTH_W))
		z -= 0.0022 * g2(x, y - my + 0.0184, 0.014, 0.0036)
		# (the smile lifts the cheeks a little at the corners)
		z += 0.0012 * g2(ax - MOUTH_W - 0.0045, y - my - 0.0065, 0.007, 0.008)
		# the chin: a broad soft round
		z += 0.0082 * g2(x, y - CHIN_Y, 0.026, 0.018)
		z += 0.0045 * g2(x, y + 0.075, 0.04, 0.038)
		# the eyes: a gentle brow ridge over shallow sockets, the eyeballs rounding the lids out
		z -= 0.0088 * g2(ax - EYE.x, y - EYE.y, 0.026, 0.017)
		z += 0.0058 * g2(ax - EYE.x, y - EYE.y, 0.0175, 0.0112)
		z += 0.0036 * g2(ax - EYE.x * 0.92, y - EYE.y - 0.031, 0.034, 0.009)
		z -= 0.0016 * g2(x, y - EYE.y - 0.004, 0.011, 0.012)
		# high, full cheekbones; the apples (she smiles) a little below; a soft plane under them toward the jaw
		z += 0.0040 * g2(ax - 0.058, y + 0.009, 0.024, 0.016)
		z += 0.0012 * g2(ax - 0.072, y + 0.006, 0.016, 0.013)
		z += 0.0024 * g2(ax - 0.046, y + 0.026, 0.019, 0.016)
		# (the face wraps back toward the sides: a rounder front, the eyes and cheeks turning away from the nose)
		z -= 0.0025 * pow(smoothstep(0.02, 0.1, ax), 1.3) * smoothstep(0.07, 0.0, y) * smoothstep(-0.12, -0.05, y)
		p.z += z * f
	return p


# The hair over her head is one smooth surface (the under-layer below), so this line IS its front edge; the shader
# draws the strands sweeping to it.
static func _hairline(p: Vector3) -> float:
	return K.curve(HAIRLINE, atan2(p.x, p.z))


# How much a direction (from DC) lies along the parting (1 on it, between its two ends), and its distance off it.
static func _on_part(d: Vector3) -> float:
	var a := _part_dir(0.0)
	var c := _part_dir(1.0)
	var n := a.cross(c).normalized()
	var dn := d.normalized()
	var along := smoothstep(-0.02, 0.06, a.cross(dn).dot(n)) * smoothstep(-0.02, 0.06, dn.cross(c).dot(n))
	return along * exp(-pow(dn.dot(n) / 0.045, 2.0))


# The hair's under-layer: thick wavy hair, fuller at the crown and where it falls at the sides and back; a groove at
# the parting.
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_r(d)
	var line := _hairline(p)
	var m := smoothstep(line - 0.008, line + 0.008, p.y + 0.0081)
	var vol := 0.007 + 0.008 * smoothstep(-0.3, 0.9, d.y)
	vol += 0.006 * smoothstep(0.35, 0.95, d.y) * smoothstep(-0.6, 0.2, d.z)
	vol += 0.010 * smoothstep(0.35, 0.95, absf(d.x)) * smoothstep(-0.7, 0.1, d.y) * smoothstep(0.95, 0.35, d.y)
	vol += 0.007 * smoothstep(0.2, -0.6, d.z) * smoothstep(-0.8, 0.0, d.y)
	# (a soft groove along the parting, the hair rising away from it either side)
	vol -= 0.0035 * _on_part(d)
	vol *= lerpf(0.15, 1.0, smoothstep(line, line + 0.03, p.y))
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


# ---------------- the head: skin and neck ----------------

static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_SKIN)
	_shell(b, DC, 44, 56, _head_r, 1.6)
	_grow(b, 0)
	_cache["skin"] = _renormal(b.commit())
	return _cache["skin"]


# The neck: its own mesh, drawn with the head's shader but taking no shadows (its shade under the jaw painted in the
# shader instead): the jaw's shadow falling across it filtered into a grey-mauve dither, a mesh pattern on the skin.
static func _neck_mesh() -> ArrayMesh:
	if _cache.has("neck"):
		return _cache["neck"]
	var b := K.Bag.new()
	b.use(["chest", "head"])
	# (the neck: not grown, COLOR.a 0.5 so the shader knows; rings close together, so where the body's sheath slips
	# inside it the line between them is a smooth curve, not a zigzag across long facets)
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	var rings := []
	for i in 25:
		var t := float(i) / 24.0
		var y := lerpf(1.84, 2.04, t)
		var r := K.curve(NECK, y)
		# (above the choker the neck stands a clear 1.6 mm outside the body's sheath, which slips in under it there:
		# nearly level with it, the two flickered through each other as a grey mesh)
		r = maxf(r, F.neck_base_r(y) if y < 1.975 else 0.0) + 0.0016 * smoothstep(1.912, 1.93, y)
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


# ---------------- the hair over her head (design space, grown) ----------------

static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0, 0, 0, 0), P_HAIR)
	# (one smooth surface over her head: the strands and their waves are the shader's, flowing out from the parting; no
	# locks laid over it, whose edges stepped)
	_cap(b, 22, 112)
	_grow(b, 0)
	_cache["hair"] = _renormal(b.commit())
	return _cache["hair"]


# The parting's line, f 0 (at the front hairline) .. 1 (back over the crown), as a direction from DC.
static func _part_dir(f: float) -> Vector3:
	var a := Vector3(PART_X / DR.x, 0.5, 0.86).normalized()
	var c := Vector3(0.0, 0.9, -0.34).normalized()
	return _slerp(a, c, f)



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


# Keep a point of the long hair at least `clr` out from her torso (bust, shoulders, back).
static func _clear(p: Vector3, clr: float) -> Vector3:
	if p.y > 1.93 or p.y < 1.2:
		return p
	var y := p.y
	var hw := K.curve(F._col(F.TORSO, 1), y)
	var hd := K.curve(F._col(F.TORSO, 2), y)
	var zc := K.curve(F._col(F.TORSO, 3), y)
	var a := atan2((p.z - zc) / hd, p.x / hw)
	var s := F.torso_out(y, a, clr, 1.0)
	var c := Vector2(0.0, zc)
	var pr := Vector2(p.x, p.z) - c
	var sr := Vector2(s.x, s.z) - c
	if pr.length() < sr.length():
		return Vector3(s.x, y, s.z)
	return p


# Keep a point near the head at least `need` outside the hair's under-layer (and so off her face).
static func _off_head(q: Vector3, need: float) -> Vector3:
	if q.y <= 1.96:
		return q
	var az := atan2(q.x, q.z - HEAD_C.z)
	var cp := _cap_at(q.y, az)
	var want := Vector2(cp.x, cp.z - HEAD_C.z).length() + need
	var have := Vector2(q.x, q.z - HEAD_C.z)
	if have.length() < want:
		have = have.normalized() * want
		return Vector3(have.x, q.y, have.y + HEAD_C.z)
	return q


const FALL_Y := 2.045
const BACK_LOCKS := 15


# The long hair's back at height y, `a` round from straight back (+ her left), `out` beyond the under-sheet: hugging
# the head above FALL_Y, then falling clear of her shoulders and back.
static func _back_at(y: float, a: float, out: float) -> Vector3:
	var az := PI - a
	var dir := Vector3(sin(az), 0, cos(az))
	if y > FALL_Y:
		var c := _cap_at(y, az)
		var dv := Vector2(c.x, c.z - HEAD_C.z).normalized()
		return Vector3(c.x, y, c.z) + Vector3(dv.x, 0, dv.y) * (0.005 + out)
	var c0 := _cap_at(FALL_Y, az)
	var r0 := Vector2(c0.x, c0.z - HEAD_C.z).length() + 0.005
	var k := smoothstep(FALL_Y, 1.8, y)
	var r := lerpf(r0, Vector2(dir.x * 0.19, dir.z * 0.112).length() + 0.062, k) + out
	var p := Vector3(dir.x * r, y, HEAD_C.z * (1.0 - k) + dir.z * r)
	return _clear(p, 0.028 + out)


static func _fall_mesh() -> ArrayMesh:
	if _cache.has("fall"):
		return _cache["fall"]
	var b := K.Bag.new()
	b.use(_fall_weights)
	# The long hair down her back: ONE smooth shell (Ted's rule), the hair over her head carried on down past her
	# shoulders. It starts high on the back of her skull, its top edge a smooth curve sunk just under the hair over her
	# head and rising out of it within 2.5 cm; the shader draws it with that hair's own strand pattern (vcol.a 0.8), so
	# where one meets the other there is nothing to see. Down her back it falls clear of her shoulders and wings
	# (_back_at), a little fuller than the head, faint vertical grooves across it (never waves along it: those folded
	# into zig-zags), thinning to its ends on a soft scalloped curve. Front and back faces joined round its edges.
	b.group()
	b.paint(Color(0.5, 0, 0, 0.8), P_FALL)
	var nu := 46
	var nv := 44
	var bcols := []
	for ju in nu:
		var u := lerpf(-1.0, 1.0, float(ju) / (nu - 1))
		var ytop := lerpf(2.19, 2.085, u * u)
		# (its ends on a soft U, longest down her middle, in soft points)
		var yend := 1.27 + 0.11 * u * u + 0.035 * pow(0.5 - 0.5 * cos(u * TAU * 2.5), 1.5)
		var col := []
		for iv in nv:
			var v := float(iv) / (nv - 1)
			var y := ytop - (ytop - yend) * pow(v, 1.35)
			var spread := lerpf(1.72, 1.4, smoothstep(2.1, 1.8, y))
			var a := u * spread
			# (its top edge, and its side edges over her head, sunk just under the head's hair and rising out of it)
			var tuck := smoothstep(0.0, 0.025, ytop - y) * lerpf(smoothstep(1.0, 0.86, absf(u)), 1.0, smoothstep(2.03, 1.95, y))
			var out := lerpf(-0.011, -0.003, tuck)
			out += 0.008 * smoothstep(2.06, 1.88, y)
			out += 0.0032 * sin(a * 11.0 + 0.7) * smoothstep(2.0, 1.8, y)
			var p := _back_at(y, a, out)
			col.append(p)
		_smooth_path(col, 2)
		bcols.append(col)
	var brings := []
	for iv in nv:
		var v := float(iv) / (nv - 1)
		var outer := []
		var inner := []
		for ju in nu:
			var u := lerpf(-1.0, 1.0, float(ju) / (nu - 1))
			var p: Vector3 = bcols[ju][iv]
			var zc := lerpf(HEAD_C.z, 0.0, smoothstep(FALL_Y, 1.8, p.y))
			var dv := Vector2(p.x, p.z - zc).normalized()
			var rad := Vector3(dv.x, 0.0, dv.y)
			# (the ends turn in a touch)
			p -= rad * 0.005 * pow(smoothstep(0.82, 1.0, v), 1.5)
			var edge := 0.3 + 0.7 * sqrt(clampf(1.0 - u * u, 0.0, 1.0))
			var th := lerpf(0.003, 0.02, smoothstep(2.06, 1.85, p.y)) * (1.0 - 0.9 * smoothstep(0.7, 1.0, v)) * edge
			outer.append(p)
			inner.append(p - rad * th)
		inner.reverse()
		brings.append(outer + inner)
	b.tube(brings, false)
	# Framing her face: wavy layers from her temples down past her cheeks to her collarbones (the rest of her hair falls
	# behind her shoulders: longer curtains over her chest read as a brown vest, twice);
	# the front ones framing her face.
	var guides := [
		[Vector3(0.08, 2.175, 0.062), Vector3(0.114, 2.09, 0.066), Vector3(0.126, 2.0, 0.069), Vector3(0.126, 1.91, 0.086),
			Vector3(0.122, 1.82, 0.112), Vector3(0.124, 1.73, 0.134), Vector3(0.124, 1.65, 0.142), Vector3(0.122, 1.57, 0.142),
			Vector3(0.12, 1.5, 0.138), Vector3(0.118, 1.44, 0.132)],
		[Vector3(0.1, 2.17, 0.03), Vector3(0.134, 2.06, 0.04), Vector3(0.149, 1.97, 0.042), Vector3(0.156, 1.89, 0.062),
			Vector3(0.154, 1.8, 0.09), Vector3(0.146, 1.72, 0.106), Vector3(0.137, 1.65, 0.11), Vector3(0.128, 1.58, 0.11),
			Vector3(0.122, 1.51, 0.108), Vector3(0.118, 1.45, 0.106)],
		[Vector3(0.11, 2.165, -0.02), Vector3(0.15, 2.05, -0.012), Vector3(0.169, 1.96, -0.03), Vector3(0.18, 1.87, -0.074),
			Vector3(0.172, 1.77, -0.1), Vector3(0.156, 1.67, -0.112), Vector3(0.14, 1.58, -0.116), Vector3(0.126, 1.5, -0.118),
			Vector3(0.118, 1.44, -0.118), Vector3(0.114, 1.4, -0.118)],
	]
	for side: float in ([-1.0, 1.0] if FRONT_LAYERS else []):
		# (behind her cheek it lies UNDER the back shell, coming out from under that shell's side edge: _under_back)
		var locks := 7
		var made := []
		for li in locks:
			var s := float(li) / (locks - 1) * 1.1
			var seed := K.hash1(li * 3.1 + side * 7.7)
			var gi := mini(int(s), 1)
			var g0: Array = guides[gi]
			var g1: Array = guides[gi + 1]
			var f := s - gi
			var pts := []
			for k in FRONT_KEEP:
				var q: Vector3 = (g0[k] as Vector3).lerp(g1[k], f)
				var out := Vector3(q.x, 0, q.z - 0.01).normalized() * (0.004 + 0.007 * seed) * smoothstep(2.1, 1.95, q.y)
				pts.append(Vector3(q.x * side, q.y, q.z) + Vector3(out.x * side, 0, out.z))
			# (the ends on one soft V, longest a little in front of the shoulder: a smooth curve across the locks, never
			# random lengths, which read as ragged steps)
			var drop := 0.03 * (1.0 - pow(clampf(absf(s - 0.55) / 0.55, 0.0, 1.0), 1.6)) + 0.004 * (seed - 0.5)
			pts[pts.size() - 1] += Vector3(0, -drop, 0)
			# (sampled finely enough that the waves are curves, not zigzags)
			var path := K.spline(pts, 22)
			var cnt := path.size()
			var facing := Vector3(side * 0.6, 0, 1.0).lerp(Vector3(side, 0, -0.3), clampf(s - 0.8, 0.0, 1.0)).normalized()
			var lat := Vector3.UP.cross(facing).normalized()
			var prev_z := -1.0
			for i in cnt:
				var t := float(i) / (cnt - 1)
				var q: Vector3 = path[i]
				# (waves, growing as it falls past her cheek)
				var amp := 0.0075 * smoothstep(2.04, 1.86, q.y) * (1.0 - 0.6 * smoothstep(0.75, 1.0, t))
				var ph := (2.0 - q.y) * 34.0 + li * 0.35 + seed * 0.5 + (0.0 if side < 0.0 else 1.3)
				q += lat * amp * sin(ph) + facing * amp * 0.5 * (1.0 + cos(ph))
				# (the end turns a touch in toward her)
				var c := smoothstep(0.86, 1.0, t)
				q += Vector3(-side * 0.003 * c, 0.0, -0.002 * c)
				q = _clear(q, 0.022)
				# (its root sunk into the hair over her head, rising out of it)
				q = _off_head(q, lerpf(-0.007, 0.005, smoothstep(0.0, 0.18, t)))
				# (below the bust's fullest it hangs from there, not back in under it)
				if q.y < 1.64 and s < 1.5 and q.z < prev_z - 0.002:
					q.z = prev_z - 0.002
				prev_z = q.z
				path[i] = q
			# (the pushes above switch on at set heights (clear of her torso below 1.93, of her head above 1.96) and left
			# a kink in each lock where it crosses her collarbone: smoothed out along the lock, the root and end kept)
			_smooth_path(path, 4)
			made.append([path, facing, seed, s])
		# The curtain: ONE smooth shell through all the locks' paths (Ted's rule: one smooth surface, strands and sheen in
		# the shader; separate lock strips read as stacked stairs), lying over her shoulder and onto her chest. The paths
		# are evened out across first (so neighbours never step), then kept off her torso again; its front face and
		# back face join round its edges; it thins to a soft edge along the V of its ends.
		var n_l := made.size()
		var n_i: int = (made[0][0] as Array).size()
		var grid := []
		for li in n_l:
			grid.append((made[li][0] as Array).duplicate())
		for pass_i in 3:
			var src := []
			for li in n_l:
				src.append((grid[li] as Array).duplicate())
			for li in range(1, n_l - 1):
				for i in range(1, n_i):
					grid[li][i] = (src[li - 1][i] as Vector3) * 0.25 + (src[li][i] as Vector3) * 0.5 + (src[li + 1][i] as Vector3) * 0.25
		for li in n_l:
			for i in n_i:
				var t := float(i) / (n_i - 1)
				var q: Vector3 = _off_head(_clear(grid[li][i], 0.022), lerpf(-0.007, 0.004, smoothstep(0.04, 0.2, t)))
				# (its top sunk a little further in under the hair over her head, so it rises out of it in one clean line:
				# grazing that surface, the hair beneath showed through it in ragged notches)
				var rin := Vector3(q.x, 0.0, q.z - HEAD_C.z).normalized()
				q -= rin * 0.006 * (1.0 - smoothstep(0.05, 0.13, t))
				var sv: float = made[li][3]
				q = _under_back(q, smoothstep(1.05, 1.35, sv))
				# (behind her ear its top sinks deeper, under the head's hair where that ends over the ear)
				var rin2 := Vector3(q.x, 0.0, q.z - HEAD_C.z).normalized()
				q -= rin2 * 0.012 * smoothstep(1.15, 1.45, sv) * (1.0 - smoothstep(0.1, 0.3, t))
				grid[li][i] = q
		# (the curtain gathers toward its middle as it falls, so it ends in a soft tress, not a square panel)
		for i in n_i:
			var t := float(i) / (n_i - 1)
			var g := 0.15 * smoothstep(0.6, 1.0, t)
			if g <= 0.0:
				continue
			var mid := Vector3.ZERO
			for li in n_l:
				mid += (grid[li][i] as Vector3) / n_l
			for li in n_l:
				grid[li][i] = _clear((grid[li][i] as Vector3).lerp(mid, g), 0.02)
		var rings := []
		var uvs := []
		for i in n_i:
			var t := float(i) / (n_i - 1)
			var th := lerpf(0.013, 0.0025, smoothstep(0.55, 1.0, t)) * lerpf(0.2, 1.0, smoothstep(0.08, 0.32, t))
			var front_r := []
			var back_r := []
			for li in n_l:
				var q: Vector3 = grid[li][i]
				var al: Vector3 = (grid[li][mini(i + 1, n_i - 1)] as Vector3) - (grid[li][maxi(i - 1, 0)] as Vector3)
				var ac: Vector3 = (grid[mini(li + 1, n_l - 1)][i] as Vector3) - (grid[maxi(li - 1, 0)][i] as Vector3)
				var nn := al.cross(ac).normalized()
				var facing: Vector3 = made[li][1]
				if nn.dot(facing) < 0.0:
					nn = -nn
				# (its two long edges rounded in: the shell thins to them)
				var e := float(li) / (n_l - 1)
				var edge := sqrt(clampf(4.0 * e * (1.0 - e), 0.0, 1.0)) * 0.8 + 0.2
				front_r.append(q + nn * th * 0.5 * edge)
				back_r.append(q - nn * th * 0.5 * edge)
			back_r.reverse()
			rings.append(front_r + back_r)
		var base := b.v.size()
		b.group()
		b.paint(Color(0.5 + 0.2 * side, 0, 0, 0.6), P_FALL)
		b.tube(rings, true)
		# (UV.x across the curtain in strand units, UV2.x how much the face is out in the light: the front 1, the back 0.6)
		var rl := 2 * n_l
		for k in range(base, b.v.size()):
			var j := (k - base) % rl
			var i := (k - base) / rl
			if i >= n_i:
				b.uv2[k] = Vector2(0.8, 0.0)
				continue
			var li := j if j < n_l else rl - 1 - j
			b.uv[k] = Vector2(float(li) / (n_l - 1) * 3.2, float(i) / (n_i - 1))
			b.uv2[k] = Vector2(1.0 if j < n_l else 0.6, 0.0)
	_cache["fall"] = _renormal(b.commit())
	return _cache["fall"]


# The back shell's outside, less a little (`under`), at a point's height and bearing (its ripple allowed for): a point
# of the front curtains behind her cheek drawn in under it by w (fading out toward the shell's side edge, where the
# curtain comes out from under it), never into the hair over her head.
static func _under_back(q: Vector3, w: float) -> Vector3:
	if w <= 0.0:
		return q
	var zc := lerpf(HEAD_C.z, 0.0, smoothstep(FALL_Y, 1.8, q.y))
	var az := atan2(q.x, q.z - zc)
	var a := signf(az) * (PI - absf(az))
	var spread := lerpf(1.72, 1.4, smoothstep(2.1, 1.8, q.y))
	var inside := 1.0 - smoothstep(spread - 0.22, spread - 0.02, absf(a))
	if inside <= 0.0:
		return q
	var bp := _back_at(q.y, a, -0.003 + 0.008 * smoothstep(2.06, 1.88, q.y) - 0.0032 * smoothstep(2.0, 1.8, q.y))
	var br := Vector2(bp.x, bp.z - zc).length() - 0.007
	var h := Vector2(q.x, q.z - zc)
	if h.length() > br:
		h = h.normalized() * lerpf(h.length(), br, w * inside)
	var r := Vector3(h.x, q.y, h.y + zc)
	return _off_head(r, -0.02)


# A few passes of neighbour averaging along a path (its two ends stay put).
static func _smooth_path(path: Array, passes: int) -> void:
	for k in passes:
		var src := path.duplicate()
		for i in range(1, path.size() - 1):
			path[i] = (src[i - 1] as Vector3) * 0.25 + (src[i] as Vector3) * 0.5 + (src[i + 1] as Vector3) * 0.25


# ---------------- flora (her blossom here; season_spring.gd uses vane(), leaf(), blossom(), butterfly() and FLORA_SHADER
# for her wings, sleeves, overskirt, vines and crown) ----------------

# The kinds (CUSTOM0.w) FLORA_SHADER draws:
const FK_PETAL_LONG := 0.0   # a wing's long petal (the primaries): COLOR.g how green at its root (near the leading edge)
const FK_PETAL := 1.0        # a wing's broad petal (the secondaries), notched at its tip like a cherry blossom's
const FK_LEAF := 2.0         # a leaf: COLOR.g its tone (0 deep green .. 1 fresh yellow-green)
const FK_STEM := 3.0         # a stem or vine, the wing's leading edge (COLOR.a 1 its upper side)
const FK_BIG := 4.0          # a big soft petal (her overskirt): COLOR.g 1 cream-gold .. 0 green-gold
const FK_BLOOM := 5.0        # a blossom's petal: COLOR.g which flower (0 cherry, 1/3 primrose, 2/3 violet, 1 apricot)
const FK_GILT := 6.0         # gold
const FK_HEART := 7.0        # a blossom's heart (its stamens)
const FK_FLY := 8.0          # a butterfly's wing: COLOR.rgb its hinge's way out (x 0.5 + 0.5), COLOR.a which butterfly;
							 # UV2 (out from the hinge in metres, seed); UV (out 0..1, round the wing: fore 0..1, hind 2..3)
const FK_FLYBODY := 9.0

const FLOWER_CHERRY := 0.0
const FLOWER_PRIMROSE := 0.333
const FLOWER_VIOLET := 0.667
const FLOWER_APRICOT := 1.0


# A petal's or leaf's half width along it (u 0 root .. 1 tip), by shape: 0 a long petal (narrow at the root, widest past
# the middle, a rounded tip), 1 a broad round petal, 2 a small round one, 3 a leaf (a short stalk, widest a third along,
# drawn to a point), 4 a blossom's petal (a narrow claw widening to a broad rounded end).
static func vane_w(u: float, shape: int) -> float:
	match shape:
		0:
			return (0.3 + 0.7 * smoothstep(0.0, 0.55, u)) * sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.58, 0.0) / 0.42, 2.0)))
		1:
			return (0.35 + 0.65 * smoothstep(0.0, 0.6, u)) * sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.62, 0.0) / 0.38, 2.0)))
		2:
			return (0.62 + 0.38 * smoothstep(0.0, 0.3, u)) * sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.5, 0.0) / 0.5, 2.0)))
		3:
			return (0.08 + 0.92 * smoothstep(0.02, 0.34, u)) * (1.0 - pow(smoothstep(0.34, 1.0, u), 1.35))
	return (0.22 + 0.78 * smoothstep(0.0, 0.5, u)) * sqrt(maxf(0.0, 1.0 - pow(maxf(u - 0.56, 0.0) / 0.44, 2.0)))


# One petal or leaf as a grid: at(u, v) -> where it is (u 0 root .. 1 tip, v -1..1 across, the width already in it), `front`
# the way its upper side faces (a Vector3, or a Callable(p) -> Vector3). Rows close together toward the tip. FLORA_SHADER's
# inputs: UV (across, along), UV2 (seed, length), COLOR (pos, tone, deep, 1), part = kind.
static func vane(b, at: Callable, nu: int, nv: int, front, kind: float, seed: float, len: float, tone: float,
		deep: float, pos: float) -> void:
	b.group()
	b.paint(Color(pos, tone, deep, 1.0), kind)
	var idx := []
	for i in nu + 1:
		var u := 1.0 - pow(1.0 - float(i) / nu, 1.35)
		var row := []
		for j in nv + 1:
			var v := -1.0 + 2.0 * j / nv
			row.append(b.add(at.call(u, v), Vector2(v, u), Vector2(seed, len)))
		idx.append(row)
	for i in nu:
		for j in nv:
			var o: Vector3 = front.call((b.v[idx[i][j]] + b.v[idx[i + 1][j + 1]]) * 0.5) if front is Callable else front
			b.tri(idx[i][j], idx[i][j + 1], idx[i + 1][j + 1], o)
			b.tri(idx[i][j], idx[i + 1][j + 1], idx[i + 1][j], o)


# A leaf from `root` along `dir`, its upper side toward `n`: folded a little along its midrib (the halves lifting),
# drooping toward its tip by `droop`. keep(p) -> p moves a point (to keep it clear of something), if given.
static func leaf(b, root: Vector3, dir: Vector3, n: Vector3, len: float, hw: float, tone: float, seed: float,
		droop := 0.2, keep := Callable(), nu := 4) -> void:
	var d := dir.normalized()
	var s := d.cross(n).normalized()
	var up := s.cross(d).normalized()
	if up.dot(n) < 0.0:
		up = -up
	vane(b, func(u: float, v: float) -> Vector3:
		var p := root + d * len * u + s * hw * vane_w(u, 3) * v + up * (len * 0.09 * absf(v) * vane_w(u, 3) - droop * len * u * u)
		return p if keep.is_null() else keep.call(p),
		nu, 2, up, FK_LEAF, seed, len, tone, 1.0, seed)


# A five-petalled blossom at c facing n, r its radius: each petal cupped up by `cup`, a little domed heart of stamens.
# A high cup and a small r make a closed bud.
static func blossom(b, c: Vector3, n: Vector3, r: float, flower: float, seed: float, cup := 0.35, petals := 5) -> void:
	var nn := n.normalized()
	var t1 := nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized()
	var t2 := nn.cross(t1).normalized()
	var rot := seed * TAU
	for i in petals:
		var a := rot + TAU * i / petals
		var d := t1 * cos(a) + t2 * sin(a)
		var s := d.cross(nn).normalized()
		var lift := 0.00035 * float(i % 2)
		vane(b, func(u: float, v: float) -> Vector3:
			var w := r * 0.56 * vane_w(u, 4) * v
			return c + d * r * u * (1.0 - 0.25 * cup * u) + s * w + nn * (r * cup * u * u + lift + r * 0.1 * (1.0 - v * v) * u),
			4 if r > 0.014 else 3, 2, nn, FK_BLOOM, seed + i * 0.13, r, flower, 1.0, float(i) / petals)
	b.group()
	b.paint(Color(0.0, flower, 0.0, 1.0), FK_HEART)
	var rings := []
	for e in [[0.0, 0.0], [0.75, 0.02], [0.9, 0.09], [0.55, 0.16], [0.0, 0.19]]:
		var ring := []
		for j in 6:
			var a := TAU * j / 6.0
			ring.append(c + (t1 * cos(a) + t2 * sin(a)) * r * 0.24 * float(e[0]) + nn * r * float(e[1]))
		rings.append(ring)
	b.tube(rings, false)


# A butterfly resting at c, its body along `fwd`, its back toward `up`, `size` its wingspan's half: four wings hinged
# along its body, held open in a shallow V; the shader flutters them now and then (FK_FLY). look 0 a sky-blue one, 1 a
# lemon-yellow one.
static func butterfly(b, c: Vector3, fwd: Vector3, up: Vector3, size: float, look: float, seed: float) -> void:
	var f := fwd.normalized()
	var s0 := f.cross(up).normalized()
	var u0 := s0.cross(f).normalized()
	if u0.dot(up) < 0.0:
		u0 = -u0
	# the body: a slim tapering spindle, a round head at its front, two fine antennae
	b.group()
	b.paint(Color(0, 0, 0, 1), FK_FLYBODY)
	var rings := []
	for e in [[-0.55, 0.0], [-0.45, 0.045], [-0.1, 0.07], [0.25, 0.075], [0.33, 0.05], [0.36, 0.07], [0.44, 0.075], [0.5, 0.0]]:
		var ring := []
		for j in 6:
			var a := TAU * j / 6.0
			ring.append(c + f * size * float(e[0]) + (s0 * cos(a) + u0 * sin(a)) * size * float(e[1]) * 0.55)
		rings.append(ring)
	b.tube(rings, false)
	for sd: float in [-1.0, 1.0]:
		var path := []
		for k in 5:
			var t := float(k) / 4.0
			path.append(c + f * size * (0.46 + 0.5 * t) + s0 * sd * size * 0.22 * t + u0 * size * (0.05 + 0.3 * t - 0.08 * t * t))
		b.round_tube(path, u0, 3, func(_t: float) -> float: return size * 0.012, false)
		b.blob(path[4], 2, 4, func(d: Vector3) -> Vector3: return d * size * 0.03)
	# the wings: each a fan from its hinge on the body
	var rest := 0.32
	for sd: float in [-1.0, 1.0]:
		var side := s0 * sd
		# (the wing plane tipped up by `rest` about the body: its way out and its normal)
		var out := (side * cos(rest) + u0 * sin(rest)).normalized()
		var nrm := (u0 * cos(rest) - side * sin(rest)).normalized()
		for wing in 2:
			b.group()
			b.paint(Color(out.x * 0.5 + 0.5, out.y * 0.5 + 0.5, out.z * 0.5 + 0.5, look), FK_FLY)
			var hinge := c + f * size * (0.12 if wing == 0 else -0.05)
			var spokes := 7
			var ids := []
			for k in spokes + 1:
				var t := float(k) / spokes
				# fore: from straight out to well forward; hind: from straight out round to behind
				var ang := lerpf(0.05, 1.25, t) if wing == 0 else lerpf(-0.08, -1.3, t)
				var rad: float
				if wing == 0:
					rad = size * (0.8 + 0.25 * sin(PI * pow(t, 0.8))) * (1.0 - 0.35 * smoothstep(0.75, 1.0, t))
				else:
					rad = size * (0.62 + 0.1 * sin(PI * t)) * (1.0 - 0.3 * smoothstep(0.7, 1.0, t))
				var dirw := out * cos(ang) + f * sin(ang)
				var col := []
				for r_i in 3:
					var rr := float(r_i) / 2.0
					var p := hinge + dirw * rad * rr
					var dist := (p - hinge).dot(out)
					col.append(b.add(p, Vector2(rr, t + (0.0 if wing == 0 else 2.0)), Vector2(maxf(dist, 0.0), seed)))
				ids.append(col)
			for k in spokes:
				for r_i in 2:
					b.tri(ids[k][r_i], ids[k + 1][r_i], ids[k + 1][r_i + 1], nrm)
					b.tri(ids[k][r_i], ids[k + 1][r_i + 1], ids[k][r_i + 1], nrm)


# The sprig tucked behind her left ear (design space, grown): a cherry blossom and a primrose on the hair, a bud between
# them, three leaves fanning out behind.
const BLOSSOM_AT := Vector3(0.86, 0.1, -0.5)


static func _blossom_mesh() -> ArrayMesh:
	if _cache.has("blossom"):
		return _cache["blossom"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var dir := BLOSSOM_AT.normalized()
	var anchor := _over(dir, 0.0)
	var nrm := (anchor - DC).normalized()
	var t1 := nrm.cross(Vector3.UP).normalized()      # (along the head, toward her back)
	var t2 := t1.cross(nrm).normalized()              # (up the head)
	# leaves first (under the flowers), fanning back and down from under them
	for i in 3:
		var a := lerpf(-0.9, 0.5, float(i) / 2.0)
		var d := (t1 * cos(a) + t2 * sin(a) + nrm * 0.1).normalized()
		leaf(b, anchor + nrm * 0.002 - d * 0.008, d, nrm, 0.05 - 0.006 * i, 0.012, 0.55 + 0.2 * i, K.hash1(i * 3.3 + 9.0), 0.12,
				func(p: Vector3) -> Vector3: return _clear_cap(p, 0.0015))
	blossom(b, anchor + nrm * 0.006 + t2 * 0.012 - t1 * 0.004, (nrm + t2 * 0.25).normalized(), 0.022, FLOWER_CHERRY, 0.13, 0.32)
	blossom(b, anchor + nrm * 0.005 - t2 * 0.014 + t1 * 0.012, (nrm - t2 * 0.2 + t1 * 0.2).normalized(), 0.018, FLOWER_PRIMROSE, 0.61, 0.26)
	blossom(b, anchor + nrm * 0.004 + t1 * 0.026 + t2 * 0.008, (nrm + t1 * 0.5).normalized(), 0.0085, FLOWER_CHERRY, 0.37, 2.2)
	_grow(b, 0)
	_cache["blossom"] = b.commit()
	return _cache["blossom"]


# Keep a point near her head at least `need` outside the hair (design space).
static func _clear_cap(p: Vector3, need: float) -> Vector3:
	var d := p - DC
	var r := (_over(d, 0.0) - DC).length() + need
	if d.length() < r:
		return DC + d.normalized() * r
	return p


const FLORA_PALETTE := {
	"leaf": "#79b046", "leaf_deep": "#3d6c2b", "leaf_fresh": "#d2e591",
	"petal": "#fff5ec", "blush": "#f6b9c6", "cream": "#f4e4ae", "gold": "#e8c25a",
	"stem": "#7c9c44", "gilt": "#f0c858", "heart": "#f3c232",
	"cherry": "#fbd3dd", "primrose": "#fbe68e", "violet": "#c8a4ea", "apricot": "#ffc59c",
	"fly_a": "#78b4ee", "fly_b": "#f6e46c",
}


static func flora_material() -> ShaderMaterial:
	var params := {}
	for k in FLORA_PALETTE:
		params[k + "_col"] = Color(FLORA_PALETTE[k])
	return K.material("season_spring_flora", FLORA_SHADER, params)


# The flora look. Kinds as FK_* above. Petals are soft and pale with fine gold veins fanning from the root and the light
# coming through them; leaves have a midrib, paired side veins and a gloss on top, paler and matt beneath; everything that
# grows stirs a little in a breeze (from TIME); butterflies rest with their wings in a shallow V and flutter now and then.
const FLORA_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 leaf_col; uniform vec3 leaf_deep_col; uniform vec3 leaf_fresh_col;
uniform vec3 petal_col; uniform vec3 blush_col; uniform vec3 cream_col; uniform vec3 gold_col;
uniform vec3 stem_col; uniform vec3 gilt_col; uniform vec3 heart_col;
uniform vec3 cherry_col; uniform vec3 primrose_col; uniform vec3 violet_col; uniform vec3 apricot_col;
uniform vec3 fly_a_col; uniform vec3 fly_b_col;
varying float kind;
varying vec2 sl;
varying vec4 vc;
varying vec3 rp;

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }

void vertex() {
	kind = CUSTOM0.w;
	sl = UV2;
	vc = COLOR;
	rp = CUSTOM0.xyz;
	if (kind > 7.5 && kind < 8.5) {
		// a butterfly's wing turns about its hinge: resting, a slow open and close; now and then a burst of fluttering
		float ph = UV2.y * 37.0;
		float burst = smoothstep(0.45, 0.85, sin(TIME * 0.55 + ph));
		float a = 0.1 * sin(TIME * 1.3 + ph) + burst * 0.75 * (0.5 + 0.5 * sin(TIME * 15.0 + ph));
		vec3 side = COLOR.rgb * 2.0 - 1.0;
		float d = UV2.x;
		VERTEX += NORMAL * d * sin(a) + side * d * (cos(a) - 1.0);
	} else if (kind < 5.5 && (kind < 2.5 || kind > 3.5)) {
		// a stir in the breeze: the tips move most, each in its own time
		float u = UV.y;
		VERTEX += NORMAL * sin(TIME * 1.7 + UV2.x * 40.0 + CUSTOM0.y * 5.0) * 0.0014 * u * u;
	}
}

vec3 flower(float f) {
	vec3 c = mix(cherry_col, primrose_col, smoothstep(0.15, 0.2, f));
	c = mix(c, violet_col, smoothstep(0.48, 0.52, f));
	return mix(c, apricot_col, smoothstep(0.82, 0.86, f));
}

void fragment() {
	float v = UV.x;
	float u = UV.y;
	float av = abs(v);
	float seed = sl.x;
	float len = sl.y;
	bool top = FRONT_FACING;
	vec3 col = petal_col;
	float rough = 0.6;
	float spec = 0.3;
	float metal = 0.0;
	float glow = 0.0;
	float through = 0.45;
	float hz = h3(vec3(seed * 29.0, 1.0, 1.0));
	if (kind < 1.5 || (kind > 3.5 && kind < 5.5)) {
		// a petal: pale, blushing toward its tip (wings: green-gold at the root near the leading edge; overskirt: cream-gold
		// or green-gold; blossoms: the flower's own colour, deepening into its throat)
		bool bloom = kind > 4.5;
		bool big = kind > 3.5 && kind < 4.5;
		if (kind > 0.5 && !big && u > 0.86) {
			// (the notch at a petal's tip)
			if (av < 0.32 * smoothstep(0.86, 1.0, u)) { discard; }
		}
		if (bloom) {
			col = flower(vc.g);
			col = mix(col, col * vec3(0.92, 0.85, 0.8) + vec3(0.04, 0.03, 0.0), 1.0 - smoothstep(0.0, 0.45, u));
			col = mix(col, vec3(1.0, 0.98, 0.95), smoothstep(0.55, 1.0, u) * 0.25);
		} else if (big) {
			// (green-gold at the root, opening to cream-white, a blush at the tip; tone shifts each a little)
			col = mix(mix(leaf_fresh_col, cream_col, 0.4), cream_col, smoothstep(0.0, 0.4, u));
			col = mix(col, petal_col, smoothstep(0.3, 0.9, u) * (0.45 + 0.5 * vc.g));
			col = mix(col, blush_col, smoothstep(0.65, 1.0, u) * 0.35 * vc.g);
		} else {
			col = mix(petal_col, blush_col, smoothstep(0.45, 1.0, u) * (0.55 + 0.35 * hz) * (1.0 - 0.5 * vc.g));
			col = mix(col, mix(leaf_fresh_col, cream_col, 0.45), (1.0 - smoothstep(0.0, 0.5, u)) * vc.g * 0.75);
			col = mix(col, cream_col, (1.0 - smoothstep(0.0, 0.3, u)) * 0.35);
		}
		// veins fanning out from the root, fine and gold, fading where they would shimmer
		float ph = v * (bloom ? 5.0 : 7.0) * (0.35 + 0.65 * smoothstep(0.0, 0.7, u));
		float vein = pow(0.5 + 0.5 * cos(ph * 6.2832), 10.0);
		vein = mix(vein, 0.15, smoothstep(0.2, 0.6, fwidth(ph)));
		col = mix(col, gold_col, vein * 0.22 * (1.0 - smoothstep(0.6, 1.0, u)));
		// a soft edge, a hair lighter, and each petal a hair different
		col = mix(col, vec3(1.0), smoothstep(0.82, 1.0, av) * 0.12);
		col *= 0.97 + 0.06 * hz;
		col *= 1.0 - 0.1 * (1.0 - smoothstep(0.0, 0.35, u));
		if (!top) { col *= 0.9; }
		rough = 0.55;
		spec = 0.3;
		through = 0.7;
		glow = 0.05;
	} else if (kind < 2.5) {
		// a leaf: its tone, a lighter midrib, paired side veins sweeping toward the tip, a yellower tip; paler beneath
		float t = vc.g;
		col = mix(leaf_deep_col, leaf_col, smoothstep(0.0, 0.55, t));
		col = mix(col, leaf_fresh_col, smoothstep(0.55, 1.0, t));
		col *= 0.92 + 0.1 * hz;
		col = mix(col, leaf_fresh_col, smoothstep(0.75, 1.0, u) * 0.2);
		float mid = 1.0 - smoothstep(0.03, 0.03 + 1.5 * fwidth(v) + 0.03 * (1.0 - u), av);
		float sph = (u - av * 0.45) * 7.0;
		float side = pow(0.5 + 0.5 * cos(sph * 6.2832), 14.0) * smoothstep(0.08, 0.2, av) * (1.0 - smoothstep(0.85, 1.0, av));
		side = mix(side, 0.1, smoothstep(0.2, 0.6, fwidth(sph)));
		col = mix(col, leaf_fresh_col * 1.1, mid * 0.5 + side * 0.22);
		col *= 1.0 - 0.1 * smoothstep(0.75, 1.0, av);
		if (!top) { col = mix(col, leaf_fresh_col, 0.25) * 0.92; rough = 0.75; spec = 0.2; }
		else { rough = 0.42; spec = 0.42; }
		through = 0.5;
	} else if (kind < 3.5) {
		// a stem, a vine, the wing's leading edge: fresh green, fine streaks along it, a tendril-like twist of lighter green
		col = stem_col * (0.9 + 0.1 * h3(vec3(floor(UV.x * 16.0), 2.0, 3.0)));
		float tw = fract(UV.x * 2.0 + UV.y * 26.0);
		col = mix(col, leaf_fresh_col * 0.85, smoothstep(0.0, 0.15, tw) * (1.0 - smoothstep(0.25, 0.45, tw)) * 0.35);
		col = mix(col, leaf_col, vc.a * 0.15);
		col = mix(col, leaf_fresh_col * 0.9, vc.g * 0.5);
		rough = 0.55;
		spec = 0.3;
		through = 0.2;
	} else if (kind < 6.5) {
		// gold
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		float env = smoothstep(-0.4, 0.8, reflect(-wv, wn).y);
		col = gilt_col * (0.8 + 0.3 * env);
		rough = 0.25; spec = 0.7; metal = 0.5;
		glow = 0.35 * (1.0 - vc.a);
		through = 0.0;
	} else if (kind < 7.5) {
		// a blossom's heart: a tuft of stamens, golden, each tipped with a bead of pollen
		vec2 g = vec2(UV.x * 12.0, UV.y * 5.0);
		vec2 cell = floor(g);
		float dot_ = 1.0 - smoothstep(0.18, 0.34, length(fract(g) - 0.5 - (vec2(h3(vec3(cell, 1.0)), h3(vec3(cell, 2.0))) - 0.5) * 0.3));
		col = mix(heart_col * mix(0.8, 1.0, vc.g), vec3(1.0, 0.92, 0.55), dot_ * 0.6);
		col = mix(col, leaf_fresh_col, (1.0 - smoothstep(0.0, 0.3, UV.y)) * 0.4 * (1.0 - vc.g));
		glow = 0.12;
		rough = 0.7;
		through = 0.2;
	} else if (kind < 8.5) {
		// a butterfly's wing: veins from the hinge, a dark border with pale spots (the blue one) or one orange spot on each
		// wing (the lemon one)
		float r = UV.x;
		float w = mod(UV.y, 2.0);
		bool hind = UV.y > 1.5;
		bool blue = vc.a < 0.5;
		col = blue ? fly_a_col : fly_b_col;
		col = mix(col * 0.75, col, smoothstep(0.0, 0.5, r));
		float vph = w * 6.0;
		float vein = pow(0.5 + 0.5 * cos(vph * 6.2832), 16.0) * smoothstep(0.15, 0.4, r);
		col = mix(col, blue ? vec3(0.08, 0.1, 0.18) : vec3(0.55, 0.5, 0.2), vein * 0.4);
		if (blue) {
			float border = smoothstep(0.8, 0.86, r);
			col = mix(col, vec3(0.06, 0.07, 0.12), border);
			float sp = 1.0 - smoothstep(0.03, 0.05, length(vec2(r - 0.91, (fract(w * 5.0) - 0.5) * 0.12)));
			col = mix(col, vec3(0.95), sp * border);
			glow = 0.12 * (1.0 - border);
		} else {
			float spot = 1.0 - smoothstep(0.06, 0.09, length(vec2(r - 0.55, (w - 0.45) * 0.4)));
			col = mix(col, vec3(1.0, 0.55, 0.15), spot);
			col = mix(col, col * 0.85, smoothstep(0.9, 1.0, r));
		}
		if (!top) { col *= 0.85; }
		rough = 0.5;
		spec = 0.35;
		through = 0.5;
	} else {
		// a butterfly's body: dark velvet
		col = vec3(0.09, 0.07, 0.06);
		rough = 0.8;
		through = 0.0;
	}
	ALBEDO = pow(clamp(col, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(clamp(col, 0.0, 1.0), vec3(2.2)) * glow;
	BACKLIGHT = pow(clamp(col, 0.0, 1.0), vec3(2.2)) * through;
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
	return K.material("season_spring_head" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + _code(), params)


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
			.replace("$SMILE", "%.4f" % SMILE).replace("$CHIN_Y", "%.4f" % CHIN_Y) \
			.replace("$PIVOT", _v3(PIVOT)).replace("$GROW", "%.5f" % GROW).replace("$HL_N", str(HAIRLINE.size())) \
			.replace("$HL_A", ", ".join(ha)).replace("$HL_Y", ", ".join(hy))
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 amber_col; uniform vec3 brows_col; uniform vec3 lashes_col;
uniform vec3 lids_col; uniform vec3 lips_col; uniform vec3 lips_dark_col; uniform vec3 blush_col;
uniform vec3 hair_gold_col; uniform vec3 freckle_col; uniform vec3 leaf_col; uniform vec3 gilt_col;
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
const float SMILE = $SMILE;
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
	// (the long hair and the neck: built where they are, not grown)
	bool model_space = (part > 1.5 && part < 2.5) || (part < 0.5 && COLOR.a < 0.75);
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

float smile_y(float x) { float m = clamp(x / MOUTH_W, -1.3, 1.3); return MOUTH_Y + SMILE * m * m; }
float bow(float x) { float ax = abs(x); return 0.0012 * exp(-pw((ax - 0.0048) / 0.0036, 2.0)) - 0.0005 * exp(-pw(x / 0.0018, 2.0)); }

// The eye's axis rises toward the outer corner (a gentle lift); t -1 at the inner corner .. 1 at the outer.
float tilt(float t) { return 0.0016 * t + 0.0003; }
// An almond: the upper lid's highest a little inside the middle, both corners tapering to a point.
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) + 0.0101 * pw(k, 0.7) * (1.0 - 0.18 * t); }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) - 0.0059 * pw(k, 0.78) * (1.0 + 0.1 * t); }
// The lid's crease above it (a clear fold), closest to the lash line at the corners.
float crease_y(float t) { float k = max(1.0 - t * t, 0.0); return lid_up(t) + 0.0030 + 0.0024 * pw(k, 0.7) + 0.0006 * t; }

// One eye: q from its middle, x toward the outer corner; side 1 her left (both catch the light alike).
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
		// the white: warm, shaded toward the corners and under the upper lid; a deep rosy inner corner
		vec3 white = vec3(0.9, 0.87, 0.83) * (1.0 - 0.22 * smoothstep(0.3, 1.0, abs(t)));
		white = mix(white, vec3(0.88, 0.6, 0.58), (1.0 - smoothstep(0.0, 0.0035, abs(q.x + W * 0.93) + abs(q.y - tilt(-1.0)) * 0.6)) * 0.8);
		vec2 ic = vec2(0.0001, 0.0001);
		vec2 iq = (q - ic) / vec2(0.0143, 0.0145);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		// soft green-hazel: deeper under the lid, a gold ring round the pupil fading out through fine streaks to a dark
		// limbal ring
		vec3 iris = mix(eyes_col * 1.08, eyes_ring_col * 1.4, smoothstep(-0.4, 1.0, iq.y) * 0.5);
		float streak = 0.5 + 0.5 * sin(ang * 33.0 + sin(ang * 5.0) * 2.0);
		float streak2 = n3(vec3(ang * 9.0, r * 6.0, 2.0));
		iris *= 0.8 + 0.26 * streak * smoothstep(0.32, 0.8, r) + 0.12 * streak2;
		float ring = (1.0 - smoothstep(0.34, 0.66, r)) * smoothstep(0.25, 0.35, r);
		iris = mix(iris, amber_col, ring * 0.62);
		iris = mix(iris, eyes_ring_col * 0.6, smoothstep(0.8, 0.98, r));
		iris = mix(iris, vec3(0.015, 0.01, 0.008), 1.0 - smoothstep(0.26, 0.31, r));
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		// (a faint warm light of her own in the iris, strongest in the gold ring)
		emit += (amber_col * ring * 0.35 + eyes_col * 0.12) * in_iris * (1.0 - smoothstep(-0.003, 0.0, q.y - up));
		// the upper lid's soft, warm shadow over the eye
		col *= mix(vec3(1.0), vec3(0.72, 0.6, 0.56), smoothstep(-0.0038, 0.0, q.y - up));
		// catchlights: a round one up toward the light, a small soft one low
		vec2 g1 = ic + vec2(-0.0034 * side, 0.0042);
		vec2 g2 = ic + vec2(0.0036 * side, -0.0038);
		float glint = inside(length(q - g1) - 0.0021);
		glint = max(glint, inside(length(q - g2) - 0.0008) * 0.6);
		col = mix(col, vec3(1.0), glint * in_iris);
		cov = inside(din);
		// (wet and glossy: the eye itself, not the lashes or the shade under the lid, which mirrored the sky)
		wet = cov * (1.0 - 0.85 * smoothstep(-0.0045, 0.0, q.y - up));
	}
	// the upper lash line: fuller toward the outer corner, sweeping on a little past it and up (no hard liner)
	float lw = mix(0.0024, 0.0046, smoothstep(-0.6, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.98, W * 1.03, abs(q.x)));
	{
		vec2 a = vec2(W * 0.82, lid_up(0.82) + 0.0012);
		vec2 b = vec2(W + 0.0042, tilt(1.0) + 0.0030);
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		lash = max(lash, soft_in(seg_d(q, a, b) - mix(0.0013, 0.0002, hk), 0.0002));
	}
	// lashes: fine strokes curling up and out, longest at the outer corner
	for (int k = 0; k < 7; k++) {
		float tk = -0.1 + 0.17 * float(k);
		vec2 a = vec2(tk * W, lid_up(tk) + 0.0014);
		vec2 dir = normalize(vec2(0.35 + 0.75 * max(tk, 0.0), 1.0));
		float len = 0.0022 + 0.0018 * smoothstep(-0.1, 0.95, tk);
		vec2 b = a + dir * len;
		vec2 m = (a + b) * 0.5 + vec2(dir.y, -dir.x) * -0.0004;
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		float d = min(seg_d(q, a, m), seg_d(q, m, b));
		lash = max(lash, inside(d - mix(0.00055, 0.0001, hk)) * 0.95);
	}
	// the lower lash line: soft, on the outer two thirds, a few short lashes at the corner
	float low_line = band(q.y - lo + 0.0004, 0.00045) * smoothstep(-0.5, 0.4, t) * (1.0 - smoothstep(W * 0.95, W * 1.02, abs(q.x))) * 0.6;
	for (int k = 0; k < 3; k++) {
		float tk = 0.5 + 0.18 * float(k);
		vec2 a = vec2(tk * W, lid_lo(tk) - 0.0004);
		vec2 b = a + vec2(0.0008, -0.0012);
		low_line = max(low_line, inside(seg_d(q, a, b) - 0.00028) * 0.6);
	}
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	wet *= 1.0 - lash;
	col = mix(col, lashes_col * 1.5 + 0.06, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	return vec4(col, cov);
}

// A light dusting of freckles over her nose and the tops of her cheeks: sparse, soft, each its own size.
float freck_mask(vec2 f) {
	float ax = abs(f.x);
	float band_y = f.y + 0.016 - 0.12 * (ax - 0.03);
	float m = exp(-pow(band_y / 0.011, 2.0)) * (1.0 - smoothstep(0.066, 0.082, ax));
	m *= 1.0 - smoothstep(0.004, 0.012, abs(ax - 0.0) - 0.0) * 0.0;
	m *= 1.0 - 0.95 * smoothstep(EYE.y - 0.011, EYE.y - 0.006, f.y);
	return 0.34 * m;
}

vec2 freckles(vec2 p) {
	const float S = 0.0044;
	vec2 cell = floor(p / S);
	float best = 0.0;
	float glow = 0.0;
	float fw = max(fwidth(p.x) + fwidth(p.y), 1e-5);
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 c = cell + vec2(float(i), float(j));
			vec2 cen = (c + 0.5 + (vec2(h3(vec3(c, 1.1)), h3(vec3(c, 2.3))) - 0.5) * 0.85) * S;
			if (h3(vec3(c, 3.7)) > freck_mask(cen)) { continue; }
			float r = mix(0.00045, 0.0009, h3(vec3(c, 5.9)));
			float d = length(p - cen);
			float cv = (1.0 - smoothstep(r - fw * 0.8 - 0.0002, r + fw * 0.8 + 0.0002, d)) * mix(0.5, 1.0, h3(vec3(c, 7.7)));
			best = max(best, cv);
			// (each one twinkles now and then, on its own clock, a glint of pollen)
			float hz = h3(vec3(c, 9.1));
			float tw = pow(0.5 + 0.5 * sin(TIME * (0.6 + 0.9 * hz) + hz * 40.0), 8.0);
			glow = max(glow, cv * (0.25 + 0.75 * tw));
		}
	}
	return vec2(best, glow);
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec, inout vec3 emit) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// soft contour: the sides of the face, under the cheekbones, the temples, along the jaw
	c *= 1.0 - 0.05 * smoothstep(0.068, 0.104, ax) * smoothstep(0.02, -0.08, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	c *= 1.0 - 0.05 * smoothstep(0.075, 0.1, ax) * smoothstep(0.02, 0.06, f.y);
	c *= 1.0 - 0.06 * gs(vec2(ax - 0.074, f.y + 0.036), vec2(0.022, 0.016));
	// light: the forehead, the bridge of the nose, high on the cheekbones, the bow of the lip, the chin
	c = mix(c, c * 1.07 + vec3(0.03, 0.022, 0.015), gs(vec2(f.x, f.y - 0.058), vec2(0.03, 0.022)) * 0.4);
	c = mix(c, c * 1.08 + vec3(0.03, 0.025, 0.02), gs(vec2(f.x, f.y + 0.006), vec2(0.0034, 0.022)) * 0.45);
	c = mix(c, c * 1.07 + vec3(0.03, 0.022, 0.016), gs(vec2(f.x, f.y - NOSE_Y), vec2(0.0035, 0.003)) * 0.4);
	c = mix(c, c * 1.08 + vec3(0.035, 0.026, 0.018), gs(vec2(ax - 0.06, f.y + 0.0035), vec2(0.016, 0.0065)) * 0.55);
	c = mix(c, c * 1.05 + vec3(0.025), gs(vec2(f.x, f.y - CHIN_Y + 0.003), vec2(0.012, 0.008)) * 0.35);
	// a warm flush over the cheekbones, a touch over the nose
	float bl = gs(vec2(ax - 0.056, f.y + 0.016), vec2(0.024, 0.015));
	c = mix(c, blush_col, bl * 0.16);
	c = mix(c, blush_col, gs(vec2(f.x, f.y - NOSE_Y - 0.004), vec2(0.014, 0.008)) * 0.12);
	// the nose: the sides of the bridge softly shaded, a shade under the tip, the nostrils barely there
	c *= 1.0 - 0.06 * gs(vec2(ax - 0.0078, f.y + 0.004), vec2(0.0035, 0.02)) * smoothstep(NOSE_Y - 0.002, NOSE_Y + 0.01, f.y);
	c *= 1.0 - 0.1 * gs(vec2(f.x, f.y - NOSE_Y + 0.0092), vec2(0.0075, 0.0022));
	c = mix(c, c * vec3(0.66, 0.52, 0.48), soft_in(length((vec2(ax, f.y) - vec2(0.0058, NOSE_Y - 0.0064)) / vec2(0.0022, 0.0010)) - 1.0, 0.25) * 0.32);
	c *= 1.0 - 0.07 * gs(vec2(ax - 0.0118, f.y - NOSE_Y + 0.0026), vec2(0.0018, 0.0036));
	// the eyes' surroundings: a warm bronze wash on the lids, deepest at the outer corner and in the crease; light
	// under the brow; a soft shade under the eye
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float cy = crease_y(lt);
	float on_lid = smoothstep(0.0, 0.0006, q.y - lid_up(lt)) * (1.0 - smoothstep(cy - 0.0004, cy + 0.0018, q.y)) * (1.0 - smoothstep(1.02, 1.25, abs(q.x / EYE_W - 0.05)));
	c = mix(c, lids_col * 1.08, on_lid * mix(0.28, 0.6, smoothstep(-0.6, 1.0, lt)));
	c = mix(c, gilt_col, on_lid * 0.22 * smoothstep(-0.2, 1.0, lt) * (0.7 + 0.3 * n3(vec3(p.xy * 3000.0, 1.0))));
	float crease = band(q.y - cy, 0.0006) * (1.0 - smoothstep(0.55, 1.05, abs(lt - 0.05))) * (1.0 - smoothstep(0.95, 1.05, abs(q.x / EYE_W)));
	c = mix(c, lids_col * 0.72, crease * 0.45);
	float smoke = gs(vec2(q.x - EYE_W * 0.95, q.y - 0.003), vec2(0.008, 0.0055));
	c = mix(c, lids_col * 0.85, smoke * 0.35);
	c = mix(c, c * 1.07 + vec3(0.03, 0.025, 0.02), gs(vec2(q.x - 0.004, q.y - 0.0185), vec2(0.016, 0.0045)) * 0.45);
	c *= 1.0 - 0.07 * gs(vec2(q.x + 0.002, q.y - lid_lo(lt) + 0.005), vec2(0.016, 0.003));
	// brows: full and dark, softly arched (the highest a little past the middle), a soft feathered start, thinning
	// to a fine tail; drawn as fine hairs, no hard outline
	vec2 bq = vec2(ax - EYE.x - 0.0012, f.y - EYE.y - 0.0245);
	float bt = bq.x / 0.0268;
	float arch = 0.0054 * exp(-pw((bt - 0.3) / 0.8, 2.0)) - 0.0024 * smoothstep(0.55, 1.1, bt);
	float by = bq.y - arch;
	float bw = mix(0.0047, 0.0010, smoothstep(-0.3, 1.05, bt)) * (0.72 + 0.28 * smoothstep(-1.08, -0.6, bt));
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
	brow *= mix(0.68, 0.97, smoothstep(-0.95, -0.35, bt)) * mix(1.0, 0.8, smoothstep(0.55, 1.0, bt));
	c = mix(c, mix(brows_col * 1.3, brows_col * 0.85, hairs), clamp(brow, 0.0, 1.0) * 0.92);
	float wet;
	vec4 e = eye(q, side, wet, emit);
	c = mix(c, e.rgb, e.a);
	rough = mix(rough, 0.16, wet);
	spec = mix(spec, 0.5, wet);
	// the freckles (under the brows and lashes, never on the lips)
	vec2 fk = freckles(f) * (1.0 - e.a);
	c = mix(c, c * freckle_col * 1.25, fk.x * 0.32);
	// a tiny painted leaf past each eye's outer corner, tipped up and out, a fine gold midrib (her season's mark)
	{
		vec2 a = vec2(EYE_W + 0.0024, tilt(1.0) + 0.0012);
		vec2 dir = normalize(vec2(1.0, 0.62));
		vec2 pp = vec2(-dir.y, dir.x);
		float L = 0.0088;
		float al = dot(q - a, dir) / L;
		float ac = dot(q - a, pp);
		float hw = 0.0021 * pow(max(sin(3.1416 * clamp(al, 0.0, 1.0)), 0.0), 0.8) * (1.0 - 0.25 * al);
		float in_leaf = soft_in(abs(ac) - hw, 0.00012) * step(0.0, al) * step(al, 1.0) * (1.0 - e.a);
		vec3 lc = mix(leaf_col * 0.9, leaf_col * 1.15, smoothstep(-hw, hw, ac));
		lc = mix(lc, gilt_col, soft_in(abs(ac) - 0.00016, 0.0001) * 0.7);
		c = mix(c, lc, in_leaf * 0.85);
		emit += gilt_col * in_leaf * 0.04;
	}
	// the lips: full, closed in a gentle smile; a defined bow over a fuller lower lip; rosy, the upper a shade
	// deeper, a soft sheen on the lower; a fine light edge along the bow
	float mx = f.x / MOUTH_W;
	float my = smile_y(f.x);
	float k = max(1.0 - mx * mx, 0.0);
	float top = my + 0.0008 + 0.0041 * pw(k, 0.42) + bow(f.x);
	float bot = my - 0.0084 * pw(k, 0.55);
	float upper = soft_in(f.y - top, 0.00025) * step(my, f.y) * smoothstep(1.06, 0.9, abs(mx));
	float lower = soft_in(bot - f.y, 0.0003) * step(f.y, my) * smoothstep(1.0, 0.82, abs(mx));
	c = mix(c, c * 1.06 + vec3(0.035, 0.03, 0.025), band(f.y - top - 0.0005, 0.00045) * smoothstep(0.85, 0.2, abs(mx)) * 0.5);
	vec3 lu = mix(lips_col * 0.88, lips_dark_col, smoothstep(my + 0.0018, my, f.y) * 0.45);
	vec3 ll = mix(lips_col * 1.02, lips_dark_col, smoothstep(my - 0.0018, my, f.y) * 0.4);
	ll = mix(ll, lips_col * 0.82, smoothstep(bot + 0.0016, bot, f.y) * 0.4);
	c = mix(c, lu, upper * 0.85);
	c = mix(c, ll, lower * 0.82);
	// (the sheen on the lower lip)
	c = mix(c, vec3(1.0, 0.9, 0.88), gs(vec2(f.x + 0.003, f.y - my + 0.0036), vec2(0.0055, 0.0013)) * 0.32 * lower);
	c = mix(c, lips_dark_col * 0.85, band(f.y - my, 0.00038 + 0.0002 * smoothstep(0.6, 1.0, abs(mx))) * step(abs(mx), 1.04) * 0.85);
	vec2 cq = vec2(ax - MOUTH_W, f.y - smile_y(MOUTH_W));
	c = mix(c, lips_dark_col, inside(length(cq / vec2(1.0, 1.5)) - 0.0010) * 0.55);
	c *= 1.0 - 0.06 * gs(vec2(ax - MOUTH_W - 0.0028, f.y - smile_y(MOUTH_W) - 0.0012), vec2(0.0022, 0.003));
	// (the soft fold under the lower lip, shaded)
	c *= 1.0 - 0.06 * gs(vec2(f.x, f.y - my + 0.0128), vec2(0.011, 0.0022));
	if (lower > 0.4) { rough = 0.3; spec = 0.55; }
	if (upper > 0.4) { rough = 0.38; spec = 0.48; }
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.48;
	float spec = 0.4;
	vec3 back = vec3(0.0);
	vec3 emit = vec3(0.0);
	vec3 inner = vec3(0.0);
	float rim = 0.2;
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	NORMAL = nv;
	vec3 q = rp - DC;
	float ndv = clamp(dot(nv, unit(VIEW, vec3(0.0, 0.0, 1.0))), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	if (part < 0.5) {
		// her skin: warm pale, as her body draws it (season_spring.gd), a soft warm fill on the side away from the sun
		float nk = 1.0 - smoothstep(1.955, 1.995, rp.y);
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		back = mix(vec3(0.63, 0.55, 0.5), skin_col * vec3(0.6, 0.28, 0.16) * 0.5, nk);
		if (vcol.a > 0.4 && vcol.a < 0.6) {
			// (the neck takes no shadows: the jaw's shade painted on it instead, soft and warm, deepest just under the
			// chin at the front and fading down toward the choker)
			float sh = smoothstep(1.89, 1.95, rp.y) * (0.55 + 0.45 * smoothstep(-0.03, 0.03, q.z));
			c *= mix(vec3(1.0), vec3(0.86, 0.74, 0.7), sh);
		}
		if (vcol.a > 0.75 && q.y > -0.175 && q.z > 0.02 && abs(q.x) < 0.135) {
			c = face(c, rp, rough, spec, emit);
		}
		if (q.y < -0.1) {
			c *= 1.0 - 0.08 * smoothstep(-0.215, -0.165, q.y) * smoothstep(-0.115, -0.15, q.y) * smoothstep(-0.02, 0.04, q.z) * (1.0 - nk) * smoothstep(1.95, 1.97, rp.y);
		}
		if (q.y > -0.14) {
			float az = at2(q.x, q.z);
			// (one smooth line: no jitter along it, only the finest softness of single hairs at the very edge)
			float line = hairline(az);
			float wisp = n3(vec3(az * 90.0, q.y * 400.0, 3.0));
			float hl = smoothstep(line - 0.009, line + 0.002, q.y + 0.0006 * (wisp - 0.5));
			c = mix(c, mix(c, mix(hair_dark_col, hair_col, 0.6), 0.8), hl * hl * 0.85);
		}
		// (a faint warm glow at her face's silhouette: spring light behind her; the neck drawn
		// exactly as her body draws the skin it overlaps)
		c = mix(c, c * vec3(1.06, 1.0, 0.9) + vec3(0.03, 0.02, 0.0), fres * 0.35 * (1.0 - nk));
		rough = mix(rough, 0.55, nk);
		spec = mix(spec, 0.4, nk);
		rim = 0.15 * (1.0 - nk);
	} else {
		// glossy chestnut hair: fine strands along each lock, each lock its own tone, a warm sheen across it; lighter
		// honey-gold coming up through the lengths toward the ends
		float seed = vcol.r;
		bool cap = vcol.a < 0.5;
		bool shingle = vcol.a > 0.5 && vcol.a < 0.7;
		bool fall = part > 1.5;
		vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		vec3 hc;
		float shine = 0.0;
		// (how far into the golden ends: by height down her front and back)
		float tk = fall ? smoothstep(1.68, 1.4, rp.y) : 0.0;
		// the long hair down her back (bshell): ONE shell with the head's own hair, drawn by the same pattern as the
		// hair over her head (so where it comes out from under that there is nothing to see), its strands falling
		// straight below her head; the curtains in front take that look over their first few centimetres too
		bool bshell = fall && vcol.a > 0.75 && vcol.a < 0.9;
		float capw = cap || bshell ? 1.0 : (shingle ? 1.0 - smoothstep(0.2, 0.34, UV.y) : 0.0);
		vec3 hc_cap = vec3(0.0);
		float shine_cap = 0.0;
		if (capw > 0.0) {
			vec3 qc = fall ? PIVOT + (rp - PIVOT) / GROW - DC : q;
			// the hair over her head: one sleek surface, the strands drawn on it. From the parting they flow away either
			// side along great circles (round the parting's own axis PART_N: over the crown and across the forehead to
			// her right temple on the long side, down to her left ear on the short one); at the back they fall straight
			vec3 nq = unit(qc, vec3(0.0, 1.0, 0.0));
			vec3 ao = PART_A;
			vec3 bo = cross(PART_N, ao);
			float lon = at2(dot(nq, bo), dot(nq, ao));
			float latp = asin(clamp(dot(nq, PART_N), -1.0, 1.0));
			float wb = smoothstep(-0.15, -0.55, nq.z) * smoothstep(0.2, -0.2, dot(nq, PART_B) - 0.85);
			// (below her head the shell's strands fall straight, wandering a little as they go)
			float lowr = bshell ? smoothstep(2.09, 1.97, rp.y) : (shingle ? smoothstep(2.13, 2.03, rp.y) : 0.0);
			wb = max(wb, lowr);
			float s1 = lon / 6.2832 * 300.0;
			float s2 = (at2(nq.x, nq.z) / 6.2832 + 0.5) * 220.0;
			s2 += lowr * (0.5 * sin(rp.y * 23.0 + s2 * 0.11) + 0.25 * sin(rp.y * 57.0 + s2 * 0.31));
			float g1 = h3(vec3(floor(s1), 2.0, 5.0)) * (0.8 + 0.2 * sin(fract(s1) * 3.1416));
			float g2 = h3(vec3(floor(s2), 7.0, 1.0)) * (0.8 + 0.2 * sin(fract(s2) * 3.1416));
			g1 = mix(g1, 0.5, smoothstep(0.3, 0.9, fwidth(s1)));
			g2 = mix(g2, 0.5, smoothstep(0.3, 0.9, fwidth(s2)));
			float fine = mix(g1, g2, wb);
			hc_cap = mix(hair_dark_col, hair_col, 0.62) * (0.88 + 0.2 * fine);
			if (cap) {
				float hl0 = hairline(at2(q.x, q.z));
				// (darker just at her hairline round her face; not behind her ears, where the long hair comes out from under)
				float faceside = 1.0 - smoothstep(1.2, 1.45, abs(at2(q.x, q.z)));
				hc_cap = mix(hc_cap, mix(hair_dark_col, hair_col, 0.55) * 0.95, (1.0 - smoothstep(0.004, 0.016, q.y - hl0)) * 0.7 * faceside);
			}
			float pd = abs(dot(nq, PART_N));
			float on_part = smoothstep(-0.02, 0.04, dot(cross(PART_A, nq), PART_N)) * smoothstep(-0.02, 0.04, dot(cross(nq, PART_B), PART_N));
			hc_cap = mix(hc_cap, hair_dark_col, (1.0 - smoothstep(0.004, 0.03, pd)) * on_part * 0.5);
			hc_cap = mix(hc_cap, skin_col * vec3(0.8, 0.66, 0.6), (1.0 - smoothstep(0.0012, 0.004, pd)) * on_part * 0.4);
			// the sheen: a soft band across the strands (Kajiya-Kay along the flow), never a hot spot
			vec3 t1 = strand_dir(VERTEX, nv, latp);
			vec3 down = (VIEW_MATRIX * (MODEL_MATRIX * vec4(0.0, -1.0, 0.0, 0.0))).xyz;
			vec3 t2 = unit(down - nv * dot(down, nv), vec3(0.0, 1.0, 0.0));
			vec3 tf = unit(mix(t1 * sign(dot(t1, t2) + 1e-4), t2, wb), t2);
			shine_cap = (kk(tf, nv, vv, lv, -0.05, 60.0) * 0.75 + kk(tf, nv, vv, lv, 0.08, 16.0) * 0.25) * (0.75 + 0.5 * fine);
			if (bshell) {
				// (its ends: a little lighter, honey in the sun)
				float along = UV.y;
				hc_cap *= 1.0 + 0.08 * smoothstep(0.5, 1.0, along);
				hc_cap = mix(hc_cap, hair_gold_col * 0.9, smoothstep(0.7, 1.0, along) * 0.25);
			}
		}
		if (cap || bshell) {
			hc = hc_cap;
			shine = shine_cap;
		} else {
			float along = UV.y;
			float expo;
			float s;
			if (shingle) {
				expo = UV2.x;
				s = UV.x * 26.0;
			} else {
				float upn = sin(UV.x * 6.2832);
				expo = fall ? mix(0.7, 1.0, smoothstep(-0.6, 0.6, upn)) : smoothstep(-0.85, 0.75, upn);
				s = UV.x * (vcol.r > 0.25 && vcol.r < 0.35 ? 120.0 : 40.0);
			}
			// (the strands wander a little along the waves)
			float wob = 0.3 * sin(along * 7.0 + seed * 9.0) + 0.1 * sin(along * 17.0 + seed * 4.0);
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
			float tone = 0.9 + 0.16 * h3(vec3(seed * 17.0, 3.0, 1.0));
			hc = mix(hair_dark_col, hair_col, 0.55 + 0.45 * expo) * tone;
			hc *= 0.88 + 0.2 * strand;
			if (!fall) { hc *= 0.86 + 0.14 * smoothstep(0.0, 0.22, along); }
			hc *= mix(0.72, 1.0, expo);
			vec3 tn = strand_dir(VERTEX, nv, along);
			shine = (kk(tn, nv, vv, lv, -0.06, 110.0) * 0.75 + kk(tn, nv, vv, lv, 0.1, 26.0) * 0.32) * (0.6 + 0.5 * strand) * expo;
			// (the long locks lighten to honey toward their ends)
			if (fall) {
				hc = mix(hc, hair_gold_col * 0.9, smoothstep(0.7, 1.0, along) * 0.2);
			}
			hc = mix(hc, hc_cap, capw);
			shine = mix(shine, shine_cap, capw);
		}
		// the honey-gold toward the ends, brighter in the sheen
		hc = mix(hc, hair_gold_col * 0.9, tk * 0.5);
		vec3 sheen = mix(hair_light_col, hair_light_col * vec3(1.0, 0.92, 0.75), tk);
		hc += sheen * shine * 0.55;
		c = min(hc, vec3(0.95, 0.74, 0.52));
		// (the gloss is the strands' sheen above: the plain specular kept low and broad, or the sun made a white spot)
		rough = cap || bshell ? 0.5 : 0.44;
		spec = cap || bshell ? 0.16 : 0.24;
		back = mix(hair_col * 0.3, hair_gold_col * 0.35, tk);
		rim = 0.32;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2)) + pow(inner, vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
