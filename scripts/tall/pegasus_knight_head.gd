# The Pegasus Maiden's head (her character is scripts/tall/pegasus_knight.gd; Ted's picture, Dec 8:
# tools/previews/concepts/prismatic/pegasus_ref.png, a unicorn-pegasus maiden). Rebuilt from scratch on the cleanest
# women's head (glass_saint_head.gd: design-space growing, one smooth hair shell, long-hair tools), every piece skinned
# by tall_kit.gd's Bag. Model space at rest: KayKit units, +Z her front, +X her left.
#
# The face (soft and pretty, a little whimsical): fair rosy skin; big bright aqua eyes with a pale ring round the pupil,
# a lavender-rose wash on the lids, full lashes; soft silver-lavender brows; a refined nose; full rosy-pink lips in a
# gentle closed smile; a soft U chin (jaw_sculpt.gd). Two tiny gold stars glint high on her left cheekbone.
# The hair: long, thick, wavy silver-lavender from a soft side parting, ONE smooth shell over her head (the strands and
# sheen are the shader's); from under it big waves fall past her shoulders to her waist, blushing lilac-pink toward the
# ends. On her right a plait falls from above her ear over her shoulder onto her chest, a gold cuff and a little white
# flower at its end. On her left, three small white flowers with gold hearts and two gold star pins in her hair.
# What makes her a unicorn-pegasus: two white horse's ears standing up out of her hair (pink inside), a spiral pearly
# horn rising from her brow out of a slim gold circlet with a teal gem.
# What moves: the long hair and plait follow the bones (head at the root, chest and spine below); her horse's tail (in
# pegasus_knight.gd) sways on helper bones of its own: ManeSway, below (the class keeps the old mane's name so the
# HELPER_BONES entry is unchanged).
#
#   add(sk, role, palette)  face, neck, hair, plait, ears, horn, circlet, flowers (palette overrides PALETTE keys)
#   hull()                  head and hair points above y 1.97 in head-bone space (crowns fit to it; the horn left out)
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
	"skin": "#f8e0d4",
	"hair": "#e2dcef", "hair_dark": "#948ab8", "hair_light": "#ffffff", "hair_gold": "#f4d4ee",
	"eyes": "#34b4cf", "eyes_ring": "#0f3a5a", "amber": "#c8f4ff",
	"brows": "#9c8cb0", "lashes": "#2e2238", "lids": "#c898c8",
	"lips": "#e88a9c", "lips_dark": "#a84a68", "blush": "#f6a2b4",
	"freckle": "#f2c45a",
	"gold": "#f0c45c", "gold_hi": "#fff2c0", "gold_dark": "#9a6a1e", "gem": "#2fd6c8",
	"ear": "#fbf8fc", "ear_in": "#f2b8c8", "pearl": "#fbf6f4", "petal": "#ffffff",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_HAIR := 1.0      # the under-layer and the locks over her head (design space, grown)
const P_FALL := 2.0      # the long hair: down her back and in front of her shoulders (model space, not grown);
                         # COLOR.g 1 the plait's strands
const P_EAR := 3.0       # her horse's ears (model space): UV (across -1..1, along 0 root .. 1 tip); COLOR.a 1 inside
const P_HORN := 4.0      # the horn (model space): UV (round 0..1, along 0 root .. 1 tip)
const P_GOLD := 5.0      # the circlet, the plait's cuff, star pins, flower hearts
const P_GEM := 6.0       # the teal gem
const P_FLOWER := 7.0    # petals: UV (across, along 0 heart .. 1 tip)

const EYE := Vector2(0.0398, 0.0056)    # an eye's middle from DC (x out from the nose)
const EYE_W := 0.0258                    # an eye's half width (large)
const PART_X := 0.006                    # her parting, near the middle (a touch to her left)
const NOSE_Y := -0.0308
const MOUTH_Y := -0.0575
const MOUTH_W := 0.0222
const SMILE := 0.0042
const CHIN_Y := -0.1035
const CHIN_TIP := 0.42
const CHIN_FILL := 0.08
const CHIN_LO := -0.1105

# The hairline: its height (from DC) by the SIGNED angle round the head (0 the front, + her left, - her right, +-PI the
# back), one smooth curve through every row (K.curve, the same sum in the shader's `hairline`). Highest just by her
# parting on her left; on her right it sweeps steadily down across the corner of her forehead and over the temple
# (the long side of the parting); down the sides of her face (the hair covers her ears), low at the nape. A row past
# each end of +-PI keeps the curve smooth across the back. (It was a smoothstep per row plus a separate sweep: each
# row stalled the line and the two together dipped and rose again at her right temple: a notch.)
const HAIRLINE := [[-4.08, -0.1], [-3.1416, -0.104], [-2.2, -0.1], [-1.65, -0.082], [-1.4, -0.056], [-1.2, -0.026],
		[-1.0, 0.002], [-0.8, 0.024], [-0.6, 0.04], [-0.4, 0.051], [-0.2, 0.058], [0.0, 0.062], [0.2, 0.059],
		[0.4, 0.052], [0.6, 0.041], [0.8, 0.025], [1.0, 0.003], [1.2, -0.025], [1.4, -0.056], [1.65, -0.082], [2.2, -0.1],
		[3.1416, -0.104], [4.08, -0.1]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var _r := role
	var one := material(false, palette)
	var two := material(true, palette)
	K.put(sk, "PegasusHead_Skin", _skin_mesh(), one)
	K.put(sk, "PegasusHead_Neck", _neck_mesh(), material(false, palette, true))
	K.put(sk, "PegasusHead_Hair", _hair_mesh(), one)
	K.put(sk, "PegasusHead_Fall", _fall_mesh(), two)
	K.put(sk, "PegasusHead_Bits", _bits_mesh(), two)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for m in [_skin_mesh(), _neck_mesh(), _hair_mesh(), _fall_mesh(), _bits_mesh()]:
		var arr := (m as ArrayMesh).surface_get_arrays(0)
		var cu: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in vs.size():
			# (not the horn: a halo set over its tip would float far above her head)
			if vs[i].y > 1.97 and absf(cu[i * 4 + 3] - P_HORN) > 0.1:
				out.append(to_bone * vs[i])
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
	"chin": Vector3(0.0, -0.0925, 0.1045), "chin_r": Vector3(0.021, 0.018, 0.019),
	"gw": 0.06, "cw": 0.0195, "cheek_w": 0.102, "cheek_h": 0.052, "k": 0.016, "kc": 0.018, "ko": 0.02,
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
	p.x *= 1.0 - 0.12 * smoothstep(0.06, 0.42, low) * (0.55 + 0.45 * front)
	# (a slimmer face from the cheekbones down)
	p.x *= 1.0 - 0.045 * smoothstep(0.15, -0.35, d.y) * front
	p.z *= 1.0 - 0.08 * pow(low, 2.0) * front
	var lift_u := smoothstep(0.66, -0.2, d.z) * (1.0 - 0.55 * smoothstep(0.4, 0.8, absf(d.x)) * smoothstep(-0.15, 0.2, d.z))
	p.y *= 1.0 - 0.5 * lift_u * smoothstep(-0.2, -0.8, d.y)
	var jaw := exp(-pow((d.y + 0.6) / 0.26, 2.0)) * exp(-pow((d.z - 0.15) / 0.45, 2.0))
	p.x += 0.001 * signf(d.x) * jaw * smoothstep(0.2, 0.6, absf(d.x))
	# the soft U chin (wider only: the chin stays as low and the features keep their places; not under the ears)
	var tip := CHIN_TIP * (1.0 - smoothstep(CHIN_LO, CHIN_LO + 0.07, p.y)) * smoothstep(0.25, 0.65, d.z)
	p.x *= 1.0 + tip + CHIN_FILL * (1.0 - smoothstep(CHIN_LO, -0.01, p.y)) * smoothstep(-0.3, 0.35, d.z)
	if d.z > 0.0:
		p.z *= 1.0 - 0.1 * smoothstep(0.3, 0.95, absf(d.x))
		var f := smoothstep(0.25, 0.75, d.z)
		var x := p.x
		var y := p.y
		var ax := absf(x)
		var z := 0.0
		# the nose: a straight, refined bridge from between the eyes to a softly rounded tip; slim wings
		var nb := smoothstep(0.022, 0.004, y) * smoothstep(NOSE_Y - 0.004, NOSE_Y + 0.008, y)
		var rise := clampf((0.012 - y) / (0.012 - NOSE_Y), 0.0, 1.0)
		z += (0.0016 + 0.0088 * pow(rise, 1.1)) * exp(-pow(x / (0.0062 + 0.0018 * rise), 2.0)) * nb
		z += 0.0078 * g2(x, y - NOSE_Y - 0.0006, 0.0074, 0.0066)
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
		z += 0.0046 * g2(ax - 0.060, y + 0.009, 0.024, 0.0135)
		z += 0.0034 * g2(ax - 0.078, y + 0.006, 0.016, 0.013)
		z += 0.0018 * g2(ax - 0.046, y + 0.027, 0.017, 0.014)
		p.x += 0.0016 * signf(x) * g2(ax - 0.075, y + 0.004, 0.022, 0.02)
		# (a soft hollow under the cheekbone, slimming the lower face)
		z -= 0.0024 * g2(ax - 0.064, y + 0.046, 0.022, 0.018)
		p.x -= 0.0026 * signf(x) * g2(ax - 0.07, y + 0.05, 0.03, 0.026)
		# (the face wraps back toward the sides: a rounder front, the eyes and cheeks turning away from the nose)
		z -= 0.0042 * pow(smoothstep(0.02, 0.1, ax), 1.3) * smoothstep(0.07, 0.0, y) * smoothstep(-0.12, -0.05, y)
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
	vol += 0.012 * smoothstep(0.35, 0.95, absf(d.x)) * smoothstep(-0.7, 0.1, d.y) * smoothstep(0.95, 0.35, d.y)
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
# shader instead): the jaw's shadow falling across it filtered into a grey dither, a mesh pattern on the skin.
static func _neck_mesh() -> ArrayMesh:
	if _cache.has("neck"):
		return _cache["neck"]
	# (low down it is shaded with the very normals the body gives its skin where the two meet (tall_figure.gd's
	# _neck_normal, the neck as NECK draws it), easing to its own by 1.975: its steep dive under the body, lit as built,
	# drew a ridge like a choker's edge, and any other normals there a step in tone round her neck)
	var m := _neck_build()
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		var w := 1.0 - smoothstep(1.95, 1.975, v[i].y)
		if w > 0.0:
			var an := atan2((v[i].z - F.neck_zc(v[i].y)) / 1.05, v[i].x)
			n[i] = n[i].lerp(F._neck_normal(v[i].y, an), w).normalized()
	arr[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_cache["neck"] = out
	return out


static func _neck_build() -> ArrayMesh:
	var b := K.Bag.new()
	b.use(["chest", "head"])
	# (the neck: not grown, COLOR.a 0.5 so the shader knows)
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	var rings := []
	# (rings 2.5 mm apart from 1.9 to 1.96, round where it comes out from under the torso's sheath, 10 mm elsewhere)
	var ys := []
	for i in 6:
		ys.append(1.84 + 0.01 * i)
	for i in 24:
		ys.append(1.9 + 0.0025 * i)
	for i in 9:
		ys.append(1.96 + 0.01 * i)
	for y: float in ys:
		var t := (y - 1.84) / 0.2
		var r := K.curve(NECK, y)
		# (where the body's skin is outside it, it goes in under it steeply, so the two cross in one clean line where the
		# body turns its normals to the neck's (~1.93); everywhere above it stands a clear 1.6 mm outside the body's
		# skin: nearly level, the two flickered through each other as a grey mesh, and crossing at a shallow angle the
		# line showed in scallops)
		var round := _torso_round(y) if y < 1.975 else PackedFloat32Array()
		var ring := []
		for j in 30:
			var a := TAU * j / 30.0
			var rj := r
			if not round.is_empty():
				var tr := _round_at(round, a)
				rj = maxf(r - 0.004, tr + 0.0016 - 3.0 * maxf(tr - r, 0.0))
			ring.append(Vector3(cos(a) * rj, y, sin(a) * rj * 1.05 - 0.006 + 0.012 * t))
		rings.append(ring)
	b.tube(rings, false)
	return _renormal(b.commit())


# The body's torso surface round the neck at height y (tall_figure.gd's torso_point, sheath and fillet included): its
# radius in the neck's ellipse (x, and z / 1.05 about neck_zc) by direction, one value a degree.
static func _torso_round(y: float) -> PackedFloat32Array:
	var zc := F.neck_zc(y)
	var out := PackedFloat32Array()
	out.resize(360)
	out.fill(-1.0)
	var best := PackedFloat32Array()
	best.resize(360)
	best.fill(9.0)
	for k in 1440:
		var p := F.torso_point(y, TAU * k / 1440.0)
		var v := Vector2(p.x, (p.z - zc) / 1.05)
		var deg := fposmod(atan2(v.y, v.x), TAU) * 360.0 / TAU
		var bin := int(roundf(deg)) % 360
		var off := absf(deg - roundf(deg))
		if off < best[bin]:
			best[bin] = off
			out[bin] = v.length()
	for pass_i in 8:
		for d in 360:
			if out[d] < 0.0:
				var l := out[(d + 359) % 360]
				var n := out[(d + 1) % 360]
				out[d] = maxf(l, n) if l < 0.0 or n < 0.0 else 0.5 * (l + n)
	return out


static func _round_at(round: PackedFloat32Array, a: float) -> float:
	var deg := fposmod(a, TAU) * 360.0 / TAU
	var i := int(floorf(deg)) % 360
	return lerpf(round[i], round[(i + 1) % 360], deg - floorf(deg))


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
	_cap(b, 20, 96)
	_grow(b, 0)
	_cache["hair"] = _renormal(b.commit())
	return _cache["hair"]


# The parting's line, f 0 (at the front hairline) .. 1 (back over the crown), as a direction from DC.
static func _part_dir(f: float) -> Vector3:
	var a := Vector3(PART_X / DR.x, 0.5, 0.86).normalized()
	var c := Vector3(0.4, 0.9, -0.16).normalized()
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


# Set a point near the head exactly `need` outside the hair's under-layer (in or out), blended by `k`.
static func _on_head(q: Vector3, need: float, k: float) -> Vector3:
	if q.y <= 1.96 or k <= 0.0:
		return _off_head(q, maxf(need, 0.0))
	var az := atan2(q.x, q.z - HEAD_C.z)
	var cp := _cap_at(q.y, az)
	var want := Vector2(cp.x, cp.z - HEAD_C.z).length() + need
	var have := Vector2(q.x, q.z - HEAD_C.z)
	var r := lerpf(maxf(have.length(), want), want, k)
	have = have.normalized() * r
	return Vector3(have.x, q.y, have.y + HEAD_C.z)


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
	# The long hair down her back is ONE continuous surface (a thin slab: outer face, then back up its inner face): it
	# comes out of the hair over her head high on the crown, lying along it (its top and its side edges there sunk
	# under that hair, so nothing stands out of it as a rim or a step), past her ears and down her back, swaying in
	# big soft waves, fuller and wider below her shoulders, its lower edge in soft points. The locks in it are soft
	# ridges across its width; the strands and their sheen are the shader's.
	_mantle(b)
	# In front of her shoulders: a few wavy locks from her temples over her collarbones onto her chest, round soft
	# tubes (never flat strips); on her right the plait takes the front's place, one lock behind it.
	var guides := [
		[Vector3(0.08, 2.175, 0.062), Vector3(0.114, 2.09, 0.066), Vector3(0.126, 2.0, 0.069), Vector3(0.128, 1.91, 0.088),
			Vector3(0.122, 1.82, 0.118), Vector3(0.112, 1.73, 0.144), Vector3(0.104, 1.65, 0.156), Vector3(0.1, 1.57, 0.158),
			Vector3(0.098, 1.5, 0.154), Vector3(0.096, 1.44, 0.15)],
		[Vector3(0.1, 2.17, 0.03), Vector3(0.134, 2.06, 0.04), Vector3(0.149, 1.97, 0.042), Vector3(0.158, 1.89, 0.064),
			Vector3(0.16, 1.8, 0.092), Vector3(0.154, 1.72, 0.108), Vector3(0.146, 1.65, 0.112), Vector3(0.138, 1.58, 0.112),
			Vector3(0.132, 1.51, 0.11), Vector3(0.128, 1.45, 0.108)],
		[Vector3(0.11, 2.165, -0.02), Vector3(0.15, 2.05, -0.012), Vector3(0.169, 1.96, -0.03), Vector3(0.18, 1.87, -0.074),
			Vector3(0.172, 1.77, -0.1), Vector3(0.156, 1.67, -0.112), Vector3(0.14, 1.58, -0.116), Vector3(0.126, 1.5, -0.118),
			Vector3(0.118, 1.44, -0.118), Vector3(0.114, 1.4, -0.118)],
	]
	var fronts := [[1.0, 0.0], [1.0, 0.33], [1.0, 0.66], [1.0, 1.0], [-1.0, 1.05]]
	for fi in fronts.size():
		var side: float = fronts[fi][0]
		var s: float = fronts[fi][1]
		var seed := K.hash1(fi * 3.1 + 7.7)
		var gi := mini(int(s), 1)
		var g0: Array = guides[gi]
		var g1: Array = guides[gi + 1]
		var f := s - gi
		var pts := []
		for k in g0.size():
			var q: Vector3 = (g0[k] as Vector3).lerp(g1[k], f)
			var out := Vector3(q.x, 0, q.z - 0.01).normalized() * (0.006 + 0.006 * seed) * smoothstep(2.1, 1.95, q.y)
			pts.append(Vector3(q.x * side, q.y, q.z) + Vector3(out.x * side, 0, out.z))
		pts[pts.size() - 1] += Vector3(0, -0.02 * (1.0 - s * 0.5), 0)
		var path := K.spline(pts, 25)
		var cnt := path.size()
		var facing := Vector3(side * 0.6, 0, 1.0).lerp(Vector3(side, 0, -0.3), clampf(s - 0.8, 0.0, 1.0)).normalized()
		var lat := Vector3.UP.cross(facing).normalized()
		var prev_z := -1.0
		for i in cnt:
			var t := float(i) / (cnt - 1)
			var q: Vector3 = path[i]
			# (big soft waves, growing as it falls past her cheek)
			var amp := 0.021 * smoothstep(1.97, 1.8, q.y) * (1.0 - 0.3 * smoothstep(0.8, 1.0, t))
			var ph := (2.0 - q.y) * 20.0 + s * 1.4 + seed * 0.6
			q += lat * amp * sin(ph) + facing * amp * 0.4 * (1.0 + cos(ph))
			q = _clear(q, 0.026)
			# (its root sunk in the hair over her head, rising out of it)
			# (deep enough that the whole tube is under that hair at its root: no end showing)
			q = _on_head(q, lerpf(-0.022, 0.008, smoothstep(0.03, 0.26, t)), 1.0 - smoothstep(0.22, 0.32, t))
			if q.y < 1.64 and s < 1.2 and q.z < prev_z - 0.002:
				q.z = prev_z - 0.002
			prev_z = q.z
			path[i] = q
		_smooth_path(path, 4)
		var pc := path.size()
		var wide := lerpf(0.029, 0.033, seed)
		var thick := wide * 0.8
		b.group()
		b.paint(Color(seed, 0, 0, 1.0), P_FALL)
		b.sweep(path, facing, 7, func(i: int, j: int) -> Vector2:
			var t := float(i) / (pc - 1)
			var w := wide * (0.55 + 0.45 * smoothstep(0.0, 0.2, t)) * (1.0 - 0.94 * pow(smoothstep(0.5, 1.0, t), 1.3))
			var h := thick * (0.5 + 0.5 * smoothstep(0.0, 0.16, t)) * (1.0 - 0.8 * pow(smoothstep(0.5, 1.0, t), 1.3))
			var an := TAU * j / 7.0
			return Vector2(cos(an) * w * 0.5, sin(an) * h * 0.5), true)
	_braid(b)
	_cache["fall"] = _renormal(b.commit())
	return _cache["fall"]


# ---------------- the long hair's one surface ----------------

const MANTLE_TOP := 2.245      # where it comes out of the hair over her head, on the crown
const MANTLE_COLS := 32
const MANTLE_ROWS := 32
const RIDGES := 13.0           # the locks across it (ridges a full turn round would hold)


# How far round from straight back it reaches at height y: narrow where it leaves the crown, wrapping forward over the
# hair's edge behind her ears, widest below her shoulders.
static func _msp(y: float) -> float:
	return lerpf(lerpf(1.25, 1.76, smoothstep(MANTLE_TOP, 2.02, y)), 2.05, smoothstep(1.95, 1.55, y))


# Its lower edge at u (-1 her right .. 1 her left): longest down the middle, a soft point under each lock.
static func _mantle_end(u: float, sp: float) -> float:
	var r := 0.5 + 0.5 * cos(u * sp * RIDGES)
	return 1.33 + 0.075 * u * u - 0.03 * r * r


# A point of it: u across (-1..1), t down (0 the top .. 1 the lower edge), `inner` for its inner face.
static func _mantle_pt(u: float, t: float, inner: bool) -> Vector3:
	var sp_b := 2.05
	var y := lerpf(MANTLE_TOP, _mantle_end(u, sp_b), t)
	var sp := _msp(y)
	var a0 := u * sp
	var lat := 0.03 * smoothstep(1.95, 1.66, y)
	var ph := (2.0 - y) * 19.0 + 0.7 * u
	var a := a0 + lat / 0.2 * sin(ph)
	# (the ridges of the locks, from where it leaves her head; they fade toward its edges)
	var rg := 0.5 + 0.5 * cos(a0 * RIDGES)
	var ridge := 0.0095 * rg * smoothstep(2.12, 1.95, y)
	var out := lerpf(-0.008, 0.004, smoothstep(MANTLE_TOP, MANTLE_TOP - 0.1, y))
	out += 0.4 * lat * (1.0 + cos(ph)) + 0.045 * smoothstep(1.85, 1.45, y)
	# (its sides, beside her head, sunk under the hair there: its edges come out only below the hair over her head)
	# (only where it comes out of the hair on the crown are its sides sunk; lower down they lie on it, past its edge)
	var e := smoothstep(0.8, 1.0, absf(u)) * smoothstep(2.14, 2.2, y)
	out = lerpf(out + ridge, -0.008, e)
	var th := lerpf(0.026, 0.003, smoothstep(1.7, 1.33, y) * 0.6 + 0.4 * smoothstep(0.85, 1.0, t))
	th *= 1.0 - 0.4 * smoothstep(0.8, 1.0, absf(u))
	# (its side edges rounded: the outer face curls in to meet the inner, no flat strip along the edge)
	out -= th * 0.55 * pow(smoothstep(0.82, 1.0, absf(u)), 2.0)
	if inner:
		out -= th * (1.0 - 0.55 * pow(smoothstep(0.82, 1.0, absf(u)), 2.0))
	var p := _back_at(y, a, out)
	# (high up, never inside the hair over her head where it should lie on it)
	if y > 1.95 and y < FALL_Y and not inner:
		var az := PI - a
		var c := _cap_at(y, az)
		var rc := Vector2(c.x, c.z - HEAD_C.z).length() + 0.005 + out
		var v := Vector2(p.x, p.z - HEAD_C.z)
		if v.length() < rc:
			v = v.normalized() * rc
			p = Vector3(v.x, y, v.y + HEAD_C.z)
	# (the ends turn in a touch)
	var dvv := Vector2(p.x, p.z - lerpf(HEAD_C.z, 0.0, smoothstep(FALL_Y, 1.8, y))).normalized()
	p -= Vector3(dvv.x, 0.0, dvv.y) * 0.006 * pow(smoothstep(0.82, 1.0, t), 1.5)
	return p


static func _mantle(b) -> void:
	var rows := []
	var shade := []
	for i in MANTLE_ROWS + 1:
		var t := float(i) / MANTLE_ROWS
		var outer := []
		var inner := []
		var so := []
		for j in MANTLE_COLS:
			var u := lerpf(-1.0, 1.0, float(j) / (MANTLE_COLS - 1))
			outer.append(_mantle_pt(u, t, false))
			inner.append(_mantle_pt(u, t, true))
			var yy: float = (outer[j] as Vector3).y
			so.append(lerpf(1.0, 0.5 + 0.5 * cos(u * _msp(yy) * RIDGES), smoothstep(2.14, 1.98, yy)))
		inner.reverse()
		var si := so.duplicate()
		si.reverse()
		rows.append(outer + inner)
		shade.append(so + si)
	b.group()
	b.paint(Color(0.3, 0.5, 0.0, 1.0), P_FALL)
	var base: int = b.v.size()
	b.tube(rows, false)
	# (each corner's ridge shade in COLOR.b, its lock's own tone in COLOR.r)
	var n: int = MANTLE_COLS * 2
	for i in rows.size():
		for j in n:
			var k := base + i * n + j
			var sh: float = shade[i][j]
			var jj := j if j < MANTLE_COLS else n - 1 - j
			var uu := lerpf(-1.0, 1.0, float(jj) / (MANTLE_COLS - 1))
			# (its tone varies smoothly across it: a stepped per-lock value made the strands jump between rows)
			b.col[k] = Color(0.5 + 0.5 * sin(uu * 5.3 + 1.1), 0.5, sh, 1.0)

# ---------------- the plait on her right (model space, not grown) ----------------

const BRAID_K := 1.3                                # the plait's lobes (season_autumn_head.gd's plait, a little finer)
const TIE_T := 0.86                                  # where along it the gold cuff closes it
const BRAID_GATHER := Vector3(-0.92, 0.26, 0.0)      # where it comes out of her hair, above her right ear (from DC)


# Head to chest down the plait (its root on her head; over the shoulder it lies on her chest).
static func _braid_w(p: Vector3) -> Dictionary:
	var h := smoothstep(1.9, 2.0, p.y)
	if h >= 1.0:
		return {"head": 1.0}
	if h <= 0.0:
		return {"chest": 1.0}
	return {"head": h, "chest": 1.0 - h}


# The plait's middle: out of her hair above her right ear, down past her cheek and the side of her neck, over the front
# of her right shoulder (inside the pauldron) and down the outer side of her bust, ending a little above her waist.
static func _braid_path() -> Array:
	if _cache.has("braid_path"):
		return _cache["braid_path"]
	var root := grow(_over(BRAID_GATHER.normalized(), -0.012))
	var guide := [root, Vector3(-0.134, 2.05, 0.012), Vector3(-0.142, 1.97, 0.03), Vector3(-0.146, 1.9, 0.062),
			Vector3(-0.148, 1.84, 0.1), Vector3(-0.152, 1.775, 0.132), Vector3(-0.156, 1.705, 0.152), Vector3(-0.157, 1.635, 0.158),
			Vector3(-0.155, 1.565, 0.152), Vector3(-0.15, 1.5, 0.142)]
	var path := K.spline(guide, 44)
	for it in 4:
		for i in path.size():
			var p: Vector3 = path[i]
			var t := float(i) / (path.size() - 1)
			if t < 0.04:
				continue
			# (clear of her bodice and its raised neckline, of her neck and choker, and of the hair over her head)
			p = _clear(p, 0.027)
			if p.y < 2.0 and p.y > 1.86:
				var v := Vector2(p.x, p.z - F.neck_zc(p.y))
				var need := K.curve(NECK, p.y) + 0.03
				if v.length() < need:
					v = v.normalized() * need
					p = Vector3(v.x, p.y, v.y + F.neck_zc(p.y))
			p = _off_head(p, lerpf(-0.004, 0.014, smoothstep(0.0, 0.15, t)))
			path[i] = p
		_smooth_path(path, 2)
	_cache["braid_path"] = path
	return path


static func _braid(b) -> void:
	var path := _braid_path()
	var n := path.size()
	var up0 := Vector3(-0.7, 0.0, 1.0).normalized()
	var fr: Array = K.frames(path, up0)
	b.use(_braid_w)
	var lens := [0.0]
	for i in range(1, n):
		lens.append(float(lens[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	# a soft core down its middle (the shade between the strands' crossings)
	var core := []
	for i in n:
		if float(i) / (n - 1) > TIE_T + 0.01:
			break
		core.append(path[i])
	b.group()
	b.paint(Color(0.15, 1, 0, 1.0), P_FALL)
	b.round_tube(core, up0, 5, func(t: float) -> float: return lerpf(0.0095, 0.0068, t), true)
	# the plait: three strands crossing over the middle in turn, each crossing a flattened, tapered lobe lying slantwise
	# down and in toward the middle, overlapping its neighbours by more than half (the shader draws strands along each)
	var pitch := 0.0135
	var at := 0.03
	var m := 0
	while true:
		var i := 0
		while i < n - 1 and float(lens[i + 1]) < at:
			i += 1
		if i >= n - 1:
			break
		var t := float(i) / (n - 1)
		if t > TIE_T - 0.01:
			break
		var f := clampf((at - float(lens[i])) / maxf(float(lens[i + 1]) - float(lens[i]), 1e-5), 0.0, 1.0)
		var c0: Vector3 = (path[i] as Vector3).lerp(path[i + 1], f)
		var tg := ((path[i + 1] as Vector3) - (path[i] as Vector3)).normalized()
		var sd: Vector3 = fr[i][0]
		var up: Vector3 = fr[i][1]
		var sg := 1.0 if m % 2 == 0 else -1.0
		var k := (smoothstep(0.0, 0.12, t) * 0.3 + 0.7) * BRAID_K
		k *= lerpf(1.0, 0.62, smoothstep(0.3, TIE_T, t))
		var c := c0 + sd * sg * 0.005 * k + up * 0.0026 * k
		var ax := (tg * 0.7 - sd * sg * 0.71).normalized()
		var across := up.cross(ax).normalized()
		var nrm := ax.cross(across).normalized()
		if nrm.dot(up) < 0.0:
			nrm = -nrm
		var la := 0.0215 * k
		var lb := 0.0088 * k
		var ln := 0.0054 * k
		b.group()
		b.paint(Color([0.2, 0.45, 0.6][m % 3], 1, 0, 1.0), P_FALL)
		b.blob(c, 4, 6, func(q: Vector3) -> Vector3:
			var w := 1.0 - 0.5 * q.y
			var lift := q.z * ln * (1.0 - 0.25 * q.y) - 0.0034 * k * q.y * q.y - 0.0028 * k * q.x * q.x * w * w
			return ax * q.y * la + across * q.x * lb * w + nrm * lift)
		at += pitch
		m += 1
	# the root: one soft round bundle where it leaves her hair
	var rootp := []
	for i in n:
		if float(i) / (n - 1) > 0.1:
			break
		rootp.append(path[i])
	b.group()
	b.paint(Color(0.55, 1, 0, 1.0), P_FALL)
	b.round_tube(rootp, up0, 10, func(t: float) -> float: return lerpf(0.018, 0.0125, t), true)
	# the end below the cuff: a loose curl of hair, a few locks parting a little and curling the same way
	var i0 := int(TIE_T * (n - 1))
	var e0: Vector3 = path[i0]
	var dn: Vector3 = ((path[n - 1] as Vector3) - (path[i0 - 2] as Vector3)).normalized()
	var body := K.spline([e0 - dn * 0.006, e0 + dn * 0.022, e0 + dn * 0.046 + (fr[i0][0] as Vector3) * 0.004], 8)
	b.group()
	b.paint(Color(0.34, 1, 0, 1.0), P_FALL)
	b.round_tube(body, up0, 8, func(t: float) -> float: return 0.0105 * (1.0 - 0.8 * pow(t, 1.2)), true)
	for kk in 3:
		var a := TAU * kk / 3.0 + 0.3
		var off: Vector3 = (fr[i0][0] as Vector3) * cos(a) + (fr[i0][1] as Vector3) * sin(a) * 0.5
		var curl := (fr[i0][0] as Vector3) * 0.006
		var ln := 0.04 + 0.012 * K.hash1(kk * 2.7 + 0.4)
		var tuft := K.spline([e0 + off * 0.003, e0 + dn * ln * 0.45 + off * 0.0052, e0 + dn * ln * 0.8 + off * 0.0058 + curl,
				e0 + dn * ln + off * 0.0045 + curl * 1.8], 8)
		b.group()
		b.paint(Color(0.3 + 0.08 * kk, 1, 0, 1.0), P_FALL)
		b.round_tube(tuft, up0, 5, func(t: float) -> float: return 0.0068 * (1.0 - 0.85 * pow(t, 1.1)), true)
	# the cuff: a band of gold closing it off, rolled at both edges; a little white flower on its front
	var tg0: Vector3 = ((path[i0 + 1] as Vector3) - (path[i0 - 1] as Vector3)).normalized()
	var s1: Vector3 = fr[i0][0]
	var s2: Vector3 = fr[i0][1]
	var rings := []
	for e in [[-0.0065, 0.0088], [-0.005, 0.0112], [0.005, 0.0112], [0.0065, 0.0088]]:
		var ring := []
		for j in 14:
			var a := TAU * j / 14.0
			ring.append(e0 + tg0 * float(e[0]) + (s1 * cos(a) + s2 * sin(a)) * float(e[1]))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.tube(rings, false)
	var fwd := Vector3(-0.35, 0.1, 1.0).normalized()
	_flower(b, e0 + fwd * 0.0125, fwd, 0.0135, 0.7)


# ---------------- small pieces: ears, horn, circlet, flowers, star pins (model space, not grown) ----------------

const EAR_DIR := Vector3(0.6, 0.74, -0.14)    # where each ear stands out of her hair (from DC; x by side)
const EAR_LEN := 0.088
const HORN_LEN := 0.15
const HORN_R := 0.0165
const HORN_TURNS := 3.2
const CIRCLET_Y := 0.058                      # the circlet's height over DC at her brow (design units), lower round the sides
# Flowers on her left, over and behind her ear: [direction from DC, radius, turn]; star pins: [direction, radius]
const FLOWERS := [[Vector3(0.86, 0.44, 0.16), 0.0185, 0.1], [Vector3(0.84, 0.52, -0.2), 0.016, 0.6],
		[Vector3(0.95, 0.16, -0.12), 0.0155, 0.35]]
const PINS := [[Vector3(0.66, 0.68, 0.26), 0.0095], [Vector3(0.96, 0.02, 0.1), 0.0085], [Vector3(0.78, 0.3, -0.48), 0.009]]


static func _bits_mesh() -> ArrayMesh:
	if _cache.has("bits"):
		return _cache["bits"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	for side: float in [-1.0, 1.0]:
		_ear(b, side)
	_horn(b)
	_circlet(b)
	for e: Array in FLOWERS:
		var d: Vector3 = (e[0] as Vector3).normalized()
		var c := grow(_over(d, 0.002))
		_flower(b, c, d, float(e[1]), float(e[2]))
	for e: Array in PINS:
		var d: Vector3 = (e[0] as Vector3).normalized()
		_star(b, grow(_over(d, 0.0025)), d, float(e[1]))
	_cache["bits"] = b.commit()
	return _cache["bits"]


# A point on her head (the skin, or the hair over it, whichever is outside) at signed angle az round from her front and
# height y over DC (design units), `lift` off it: model space (grown).
static func _head_at(az: float, y: float, lift: float) -> Vector3:
	var dir := Vector3(sin(az), 0, cos(az))
	var lo := -PI * 0.5
	var hi := PI * 0.5
	for k in 24:
		var mid := (lo + hi) * 0.5
		if (_over(dir * cos(mid) + Vector3.UP * sin(mid), 0.0) - DC).y < y:
			lo = mid
		else:
			hi = mid
	var e := (lo + hi) * 0.5
	return grow(_over(dir * cos(e) + Vector3.UP * sin(e), lift))


# A horse's ear standing up out of her hair: a long cupped leaf, its hollow facing forward and a little out, rounded at
# the back, the tip curling a touch forward. Rings across it from the root (sunk in the hair) to the tip: the back's
# half-round, then the hollow's back the other way (a closed loop, so the rims have thickness). UV: (across -1..1,
# along 0..1), COLOR.a 1 inside the hollow.
static func _ear(b, side: float) -> void:
	var d := Vector3(EAR_DIR.x * side, EAR_DIR.y, EAR_DIR.z).normalized()
	var base := grow(_over(d, -0.006))
	var axis := Vector3(0.34 * side, 1.0, -0.12).normalized()
	var front := Vector3(0.45 * side, 0.0, 1.0).normalized()
	front = (front - axis * front.dot(axis)).normalized()
	var across := axis.cross(front).normalized()
	var nr := 12
	var nk := 7
	var rings := []
	var uvs := []
	var ins := []
	for i in nr + 1:
		var u := lerpf(-0.1, 1.0, float(i) / nr)
		var uu := clampf(u, 0.0, 1.0)
		var c := base + axis * EAR_LEN * u + front * 0.012 * uu * uu - across * side * 0.004 * uu * uu
		var w := 0.025 * (1.0 - pow(uu, 1.7)) * (0.92 + 0.55 * uu * (1.0 - uu)) + 0.0007
		var dp := 0.0115 * (1.0 - pow(uu, 1.4)) + 0.0005
		var ring := []
		var uvr := []
		var inr := []
		for k in nk:
			var th := lerpf(-PI * 0.5, PI * 0.5, float(k) / (nk - 1))
			ring.append(c + across * w * sin(th) - front * dp * cos(th))
			uvr.append(Vector2(sin(th), uu))
			inr.append(0.0)
		for k in nk:
			var th := lerpf(PI * 0.5, -PI * 0.5, float(k) / (nk - 1))
			ring.append(c + across * w * 0.78 * sin(th) - front * dp * 0.42 * cos(th))
			uvr.append(Vector2(sin(th) * 0.78, uu))
			inr.append(1.0)
		rings.append(ring)
		uvs.append(uvr)
		ins.append(inr)
	b.group()
	b.paint(Color(1, 1, 1, 0), P_EAR)
	var b0: int = b.v.size()
	b.tube(rings, true)
	var nn := nk * 2
	for i in nr + 1:
		for k in nn:
			b.uv[b0 + i * nn + k] = uvs[i][k]
			b.col[b0 + i * nn + k] = Color(1, 1, 1, float(ins[i][k]))


# The horn: a slender spiral of pearl rising from her brow, leaning a little forward. COLOR.r: how deep in the spiral
# groove (the shader's shade), UV.y along it.
static func _horn_root() -> Vector3:
	return _head_at(0.0, CIRCLET_Y + 0.017, -0.003)


static func _horn(b) -> void:
	var root := _horn_root()
	var axis := Vector3(0.0, 1.0, 0.4).normalized()
	var s1 := Vector3.RIGHT
	var s2 := s1.cross(axis).normalized()
	var nr := 30
	var ns := 12
	var rings := []
	var grooves := []
	for i in nr + 1:
		var u := lerpf(-0.07, 1.0, float(i) / nr)
		var uu := maxf(u, 0.0)
		var c := root + axis * HORN_LEN * u + Vector3(0.0, 0.0, 0.008) * uu * uu
		var r0 := HORN_R * (1.0 - 0.93 * pow(uu, 1.05))
		var ring := []
		var gr := []
		for j in ns:
			var ph := TAU * j / ns
			var groove := pow(0.5 + 0.5 * cos(ph - uu * TAU * HORN_TURNS), 3.0) * smoothstep(0.0, 0.08, uu)
			ring.append(c + (s1 * cos(ph) + s2 * sin(ph)) * r0 * (1.0 - 0.17 * groove))
			gr.append(groove)
		rings.append(ring)
		grooves.append(gr)
	b.group()
	b.paint(Color(0, 0, 0, 1), P_HORN)
	var b0: int = b.v.size()
	b.tube(rings, true)
	for i in nr + 1:
		for j in ns:
			b.col[b0 + i * ns + j] = Color(float(grooves[i][j]), 0, 0, 1)
			b.uv[b0 + i * ns + j] = Vector2(float(j) / ns, clampf(lerpf(-0.07, 1.0, float(i) / nr), 0.0, 1.0))
	for k in range(b0 + (nr + 1) * ns, b.v.size()):
		b.col[k] = Color(0, 0, 0, 1)
		b.uv[k] = Vector2(0.0, 0.0 if k == b0 + (nr + 1) * ns else 1.0)


# The circlet: a slim gold band round her brow, just under her hairline in front and over her hair round the sides,
# its ends going into the hair over her ears; a teal gem in a gold setting at the middle of her brow, under the horn.
static func _circlet(b) -> void:
	var path := []
	var n := 33
	for i in n:
		var az := lerpf(-1.6, 1.6, float(i) / (n - 1))
		var sink := smoothstep(1.3, 1.6, absf(az))
		path.append(_head_at(az, CIRCLET_Y - 0.032 * (1.0 - cos(az)), lerpf(0.0034, -0.005, sink)))
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.sweep(path, Vector3(sin(-1.6), 0.0, cos(-1.6)), 6, func(i: int, j: int) -> Vector2:
		var a := TAU * j / 6.0
		return Vector2(cos(a) * 0.0034, sin(a) * 0.0014), true)
	# the setting: a gold rim round the gem, a small leaf of gold either side
	var c := _head_at(0.0, CIRCLET_Y - 0.001, 0.0046)
	var nf := (c - _head_at(0.0, CIRCLET_Y - 0.001, 0.0)).normalized()
	var ax := Vector3.RIGHT
	var ay := nf.cross(ax).normalized()
	if ay.y < 0.0:
		ay = -ay
	var bez := []
	for e in [[1.0, -0.002], [1.22, 0.0], [1.2, 0.0022], [1.0, 0.0028]]:
		var ring := []
		for j in 20:
			var a := TAU * j / 20.0
			ring.append(c + (ax * cos(a) * 0.0068 + ay * sin(a) * 0.0084) * float(e[0]) + nf * float(e[1]))
		bez.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.tube(bez, false)
	for sd: float in [-1.0, 1.0]:
		_star(b, _head_at(0.16 * sd, CIRCLET_Y - 0.032 * (1.0 - cos(0.16)), 0.005), nf, 0.0045, 4)
	# the gem: an oval, cut in facets (each its own smoothing group, so they flash)
	var cnt := 10
	var rim := []
	var tab := []
	for j in cnt:
		var a := TAU * j / cnt
		var dd := ax * cos(a) * 0.0068 + ay * sin(a) * 0.0084
		rim.append(c + dd + nf * 0.0012)
		tab.append(c + dd * 0.5 + nf * 0.0052)
	var tip := c + nf * 0.0062
	b.paint(Color(1, 1, 1, 1), P_GEM)
	for j in cnt:
		var j2 := (j + 1) % cnt
		b.group()
		var o: Vector3 = ((rim[j] + rim[j2]) * 0.5 - c).normalized() + nf
		var i0: int = b.add(rim[j])
		var i1: int = b.add(rim[j2])
		var i2: int = b.add(tab[j2])
		var i3: int = b.add(tab[j])
		b.tri(i0, i1, i2, o)
		b.tri(i0, i2, i3, o)
		b.group()
		b.tri(b.add(tab[j]), b.add(tab[j2]), b.add(tip), nf)


# A little white flower: five rounded petals cupped up round a domed gold heart, facing n.
static func _flower(b, c: Vector3, n: Vector3, r: float, turn: float) -> void:
	n = n.normalized()
	var t1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var t2 := n.cross(t1).normalized()
	for k in 5:
		var a := turn * TAU + TAU * k / 5.0
		var dir := t1 * cos(a) + t2 * sin(a)
		var perp := n.cross(dir).normalized()
		var rows := []
		var uvs := []
		for i in 5:
			var u := float(i) / 4.0
			var w := r * 0.5 * sqrt(maxf(sin(PI * (0.1 + 0.9 * u)), 0.0)) + r * 0.04
			var row := []
			var uvr := []
			for j in 5:
				var v := -1.0 + 2.0 * j / 4.0
				row.append(c + dir * r * (0.12 + 0.88 * u) + perp * w * v + n * (0.3 * r * u * u + 0.07 * r * (1.0 - v * v) * u + 0.0004 * k))
				uvr.append(Vector2(v, u))
			rows.append(row)
			uvs.append(uvr)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_FLOWER)
		b.grid(rows, func(_p: Vector3) -> Vector3: return n, false, uvs)
	# the heart
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	var prof := [[0.0, 1.0], [0.5, 0.85], [0.85, 0.5], [1.0, 0.0]]
	var rows2 := []
	for e in prof:
		var row := []
		for j in 10:
			var a := TAU * j / 10.0
			row.append(c + (t1 * cos(a) + t2 * sin(a)) * float(e[0]) * r * 0.26 + n * (float(e[1]) * r * 0.2 + 0.001))
		rows2.append(row)
	b.grid(rows2, func(p: Vector3) -> Vector3: return p - c + n * 0.001, true)


# A small gold star (pts points), faceted (each facet its own smoothing group, so it glints), facing n.
static func _star(b, c: Vector3, n: Vector3, r: float, pts := 5) -> void:
	n = n.normalized()
	var t1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var t2 := n.cross(t1).normalized()
	var ring := []
	for k in pts * 2:
		var a := TAU * k / (pts * 2) + PI * 0.5
		var rr := r if k % 2 == 0 else r * 0.42
		ring.append(c + (t1 * cos(a) + t2 * sin(a)) * rr)
	var top := c + n * r * 0.32
	var bot := c - n * r * 0.12
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	for k in pts * 2:
		var k2 := (k + 1) % (pts * 2)
		b.group()
		b.tri(b.add(top), b.add(ring[k]), b.add(ring[k2]), n)
		b.group()
		b.tri(b.add(bot), b.add(ring[k2]), b.add(ring[k]), -n)


# A few passes of neighbour averaging along a path (its two ends stay put).
static func _smooth_path(path: Array, passes: int) -> void:
	for k in passes:
		var src := path.duplicate()
		for i in range(1, path.size() - 1):
			path[i] = (src[i - 1] as Vector3) * 0.25 + (src[i] as Vector3) * 0.5 + (src[i + 1] as Vector3) * 0.25


# ---------------- her tail's helper bones (the tail itself is pegasus_knight.gd's) ----------------

# The tail's middle at rest (model space): out from under her bodice at the small of her back, arching out behind over
# her skirt and falling in a long sweep toward her left, its end a little above the floor. pegasus_knight.gd builds the
# tail along it; ManeSway's pivots lie on it.
const TAIL_GUIDE := [Vector3(0.0, 1.205, -0.165), Vector3(0.0, 1.19, -0.26), Vector3(0.01, 1.12, -0.36),
		Vector3(0.03, 1.0, -0.45), Vector3(0.07, 0.82, -0.53), Vector3(0.12, 0.62, -0.58), Vector3(0.17, 0.42, -0.6),
		Vector3(0.22, 0.24, -0.6), Vector3(0.26, 0.1, -0.58)]


# What sways: her tail, on four helper bones in a chain off her hips (each at rest exactly on the hips, so without
# ManeSway the tail just follows them). Every frame, after the animation and the crouch, ManeSway turns each about its
# pivot: a slow swish side to side that runs down the tail (each bone a little behind the one above), a damped spring
# pushed by her motion (it trails as she sets off and streams out behind as she runs, swings on as she stops), never
# in toward her skirt (its pitch range only lifts it out behind).
class ManeSway extends SkeletonModifier3D:
	# [bone, parent, the stand-in bone the mesh is written with, pivot (model space at rest), yaw range, pitch range,
	#  stiffness, damping, swish amplitude (radians), swish phase lag, lift when running]
	const BONES := [
		["pegasus.tail0", "hips", "kneeIK.l", Vector3(0.0, 1.2, -0.17), Vector2(-0.22, 0.22), Vector2(-0.02, 0.4), 36.0, 5.0, 0.05, 0.0, 0.22],
		["pegasus.tail1", "pegasus.tail0", "kneeIK.r", Vector3(0.021, 1.052, -0.41), Vector2(-0.3, 0.3), Vector2(-0.04, 0.42), 28.0, 4.0, 0.08, 0.8, 0.2],
		["pegasus.tail2", "pegasus.tail1", "elbowIK.l", Vector3(0.098, 0.708, -0.558), Vector2(-0.36, 0.36), Vector2(-0.05, 0.4), 22.0, 3.3, 0.1, 1.6, 0.16],
		["pegasus.tail3", "pegasus.tail2", "elbowIK.r", Vector3(0.185, 0.366, -0.6), Vector2(-0.4, 0.4), Vector2(-0.05, 0.36), 18.0, 2.8, 0.12, 2.4, 0.12],
	]

	var _b := []                   # [bone index, pivot in the parent's rest frame]
	var _th := []                  # spring angles (yaw, pitch)
	var _om := []
	var _last := Vector3.ZERO      # the hips' last place (world) and smoothed velocity
	var _vel := Vector3.ZERO
	var _acc := Vector3.ZERO
	var _t := 0.0
	var _ph := 0.0
	var _known := false
	var _ordered := false

	# Adds the helper bones (once; false if the skin was made already without them: the tail then follows the hips).
	static func ensure_bones(sk: Skeleton3D) -> bool:
		if sk.find_bone(BONES[0][0]) >= 0:
			return true
		if sk.has_meta("tall_skin"):
			return false
		if sk.find_bone("hips") < 0:
			return false
		for e in BONES:
			var i := sk.add_bone(e[0])
			sk.set_bone_parent(i, sk.find_bone(e[1]))
			sk.set_bone_rest(i, Transform3D.IDENTITY)
			sk.reset_bone_pose(i)
		return true

	# A mesh with its stand-in bones swapped for the helper bones (or for the hips).
	static func remapped(mesh: ArrayMesh, sk: Skeleton3D, have: bool) -> ArrayMesh:
		var key := "sway" if have else "plain"
		if mesh.has_meta(key):
			return mesh.get_meta(key)
		var swap := {}
		for e in BONES:
			swap[K.bone_index(e[2])] = sk.find_bone(e[0]) if have else K.bone_index("hips")
		var arr := mesh.surface_get_arrays(0)
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		for i in bones.size():
			if swap.has(bones[i]):
				bones[i] = swap[bones[i]]
		arr[Mesh.ARRAY_BONES] = bones
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		mesh.set_meta(key, out)
		return out

	func _process_modification_with_delta(delta: float) -> void:
		var sk := get_skeleton()
		if sk == null:
			return
		if not _ordered:
			# (after the crouch and anything else that bends her: the rig adds those after the body is built)
			_ordered = true
			if get_index() < get_parent().get_child_count() - 1:
				get_parent().move_child.call_deferred(self, -1)
		if _b.is_empty():
			for e in BONES:
				var bi := sk.find_bone(e[0])
				var pi := sk.find_bone(e[1])
				if bi < 0 or pi < 0:
					return
				_b.append([bi, sk.get_bone_global_rest(pi).affine_inverse() * (e[3] as Vector3)])
				_th.append(Vector2.ZERO)
				_om.append(Vector2.ZERO)
			_ph = float(get_instance_id() % 1000) * 0.37
		var dt := clampf(delta, 0.0, 1.0 / 20.0)
		_t += dt
		var g := sk.global_transform
		var gb := g.basis.orthonormalized()
		var hp := sk.find_bone("hips")
		var cp := sk.get_bone_global_pose(hp)
		var turn := (cp.basis * sk.get_bone_global_rest(hp).basis.inverse()).orthonormalized()
		# her motion in the hips' own frame: velocity (it streams out behind as she runs), acceleration (it trails, swings on)
		var at := g * cp.origin
		var vl := Vector3.ZERO
		var al := Vector3.ZERO
		if _known and dt > 0.0:
			var v := (at - _last) / dt
			var nv := _vel.lerp(v, 1.0 - exp(-dt * 6.0))
			_acc = _acc.lerp((nv - _vel) / dt, 1.0 - exp(-dt * 6.0))
			_vel = nv
			vl = turn.inverse() * (gb.inverse() * _vel)
			al = turn.inverse() * (gb.inverse() * _acc)
			if not vl.is_finite() or vl.length() > 40.0:
				vl = Vector3.ZERO
			if not al.is_finite() or al.length() > 80.0:
				al = Vector3.ZERO
		_last = at
		var speed := Vector2(vl.x, vl.z).length() / maxf(g.basis.get_scale().x, 0.01)
		var run := clampf(speed / 7.0, 0.0, 1.0)
		for i in BONES.size():
			var e: Array = BONES[i]
			var bi: int = _b[i][0]
			var piv: Vector3 = _b[i][1]
			# the swish: slow, a beat down the tail behind the one above; smaller as she runs (it streams instead)
			var sw := float(e[8]) * (1.0 - 0.5 * run) * (sin(_t * 1.2 + _ph - float(e[9])) + 0.35 * sin(_t * 0.57 + _ph * 1.7 - float(e[9])))
			var lift: float = float(e[10]) * run + 0.02 * (1.0 + sin(_t * 0.9 + _ph - float(e[9])))
			var push := Vector2(-al.x * 0.01, al.z * 0.009) * (1.0 + i * 0.4)
			var lo := Vector2((e[4] as Vector2).x, (e[5] as Vector2).x)
			var hi := Vector2((e[4] as Vector2).y, (e[5] as Vector2).y)
			var aim := (Vector2(sw, lift) + push).clamp(lo, hi)
			var th: Vector2 = _th[i]
			var om: Vector2 = _om[i]
			om += (float(e[6]) * (aim - th) - float(e[7]) * om) * dt
			th += om * dt
			th = th.clamp(lo, hi)
			_th[i] = th
			_om[i] = om
			var b := Basis(Vector3.UP, th.x) * Basis(Vector3.RIGHT, th.y)
			sk.set_bone_pose_position(bi, piv - b * piv)
			sk.set_bone_pose_rotation(bi, b.get_rotation_quaternion())
		_known = true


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
	return K.material("pegasus_head" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + _code(), params)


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
uniform vec3 hair_gold_col; uniform vec3 freckle_col;
uniform vec3 gold_col; uniform vec3 gold_hi_col; uniform vec3 gold_dark_col; uniform vec3 gem_col;
uniform vec3 ear_col; uniform vec3 ear_in_col; uniform vec3 pearl_col; uniform vec3 petal_col;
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
	// (the long hair, the plait, the ears, horn and trinkets, and the neck: built where they are, not grown)
	bool model_space = part > 1.5 || (part < 0.5 && COLOR.a < 0.75);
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
float tilt(float t) { return 0.0027 * t + 0.0002; }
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
	// two tiny gold stars high on her left cheekbone, by the outer corner of her eye, twinkling
	for (int k = 0; k < 2; k++) {
		vec2 sc = k == 0 ? vec2(0.0712, -0.0075) : vec2(0.0628, -0.0196);
		float sr = k == 0 ? 0.0046 : 0.0031;
		vec2 sq = abs(f - sc) / sr;
		float st = sqrt(sq.x) + sqrt(sq.y);
		float in_s = 1.0 - smoothstep(0.86, 1.0 + 2.0 * fwidth(st), st);
		float tw = 0.5 + 0.5 * sin(TIME * 2.3 + float(k) * 2.1);
		c = mix(c, mix(freckle_col, vec3(1.0, 0.97, 0.85), (1.0 - smoothstep(0.0, 0.6, st)) * 0.6), in_s);
		emit += freckle_col * in_s * (0.15 + 0.25 * tw);
		rough = mix(rough, 0.25, in_s);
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
	float metal = 0.0;
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	NORMAL = nv;
	vec3 q = rp - DC;
	float ndv = clamp(dot(nv, unit(VIEW, vec3(0.0, 0.0, 1.0))), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	if (part < 0.5) {
		// her skin: fair and rosy, as her body draws it (pegasus_knight.gd), a soft warm fill on the side away from the sun
		float nk = 1.0 - smoothstep(1.955, 1.995, rp.y);
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		back = mix(vec3(0.63, 0.55, 0.5), skin_col * vec3(0.55, 0.22, 0.16) * 0.4, nk);
		if (vcol.a > 0.4 && vcol.a < 0.6) {
			// (the neck takes no shadows: the jaw's shade painted on it instead, soft, deepest just under the chin at
			// the front and fading down the neck)
			// (from nothing where the body's skin takes over, ~1.93, so no step in tone shows at the crossing)
			float sh = smoothstep(1.932, 1.975, rp.y) * (0.55 + 0.45 * smoothstep(-0.03, 0.03, q.z));
			c *= mix(vec3(1.0), vec3(0.86, 0.74, 0.7), sh);
		}
		if (vcol.a > 0.75 && q.y > -0.175 && q.z > 0.02 && abs(q.x) < 0.135) {
			c = face(c, rp, rough, spec, emit);
		}
		if (q.y < -0.1) {
			c *= 1.0 - 0.14 * smoothstep(-0.215, -0.165, q.y) * smoothstep(-0.115, -0.15, q.y) * smoothstep(-0.02, 0.04, q.z) * (1.0 - nk) * smoothstep(1.95, 1.97, rp.y);
		}
		if (q.y > -0.14) {
			float az = at2(q.x, q.z);
			// (one smooth line: no jitter along it, only the finest softness of single hairs at the very edge)
			float line = hairline(az);
			float wisp = n3(vec3(az * 90.0, q.y * 400.0, 3.0));
			float hl = smoothstep(line - 0.009, line + 0.002, q.y + 0.0006 * (wisp - 0.5));
			c = mix(c, mix(c, mix(hair_dark_col, hair_col, 0.6), 0.8), hl * hl * 0.85);
		}
		// (a faint warm glow at her face's silhouette: the light through her glass halo behind her; the neck drawn
		// exactly as her body draws the skin it overlaps)
		c = mix(c, c * vec3(1.06, 1.0, 0.9) + vec3(0.03, 0.02, 0.0), fres * 0.35 * (1.0 - nk));
		rough = mix(rough, 0.55, nk);
		spec = mix(spec, 0.4, nk);
		rim = 0.15 * (1.0 - nk);
	} else if (part > 2.5) {
		vec3 wv = unit((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz, vec3(0.0, 0.0, 1.0));
		vec3 wn = unit((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		float env = smoothstep(-0.45, 0.75, reflect(-wv, wn).y);
		if (part < 3.5) {
			// a horse's ear: short white hair along it; inside, a soft pink deepening into the hollow and fading to white
			// toward the rims and the tip
			float inner = smoothstep(0.3, 0.7, vcol.a);
			float fur = h3(vec3(floor(UV.x * 34.0 + UV.y * 3.0), floor(UV.y * 9.0), 3.0));
			fur = mix(fur, 0.5, smoothstep(0.3, 0.9, fwidth(UV.x * 34.0)));
			vec3 oc = ear_col * (0.93 + 0.08 * fur);
			vec3 ic = mix(ear_in_col, ear_col, max(smoothstep(0.45, 0.78, abs(UV.x)) * 0.85, smoothstep(0.7, 1.0, UV.y) * 0.6));
			ic *= 0.8 + 0.2 * smoothstep(0.0, 0.55, abs(UV.x)) + 0.06 * fur;
			c = mix(oc, ic, inner);
			c *= 0.84 + 0.16 * smoothstep(0.0, 0.22, UV.y);
			rough = 0.72;
			spec = 0.25;
			back = ear_in_col * 0.35;
			rim = 0.45;
		} else if (part < 4.5) {
			// the horn: pearl, a spiral groove winding up it, a soft rainbow play of light seen glancingly, glowing a
			// little toward its tip
			float gr = vcol.r;
			vec3 pc = pearl_col * (1.0 - 0.2 * gr);
			vec3 irid = 0.5 + 0.5 * cos(6.2832 * (fres * 1.3 + UV.y * 0.7 + gr * 0.3 + vec3(0.0, 0.33, 0.67)));
			c = mix(pc, pc * mix(vec3(1.0), irid, 0.55), 0.18 + 0.5 * fres);
			c = mix(c, vec3(1.0), 0.2 * pow(max(dot(nv, unit(VIEW, vec3(0.0, 0.0, 1.0))), 0.0), 8.0));
			emit = pearl_col * 0.1 * smoothstep(0.55, 1.0, UV.y) + vec3(0.55, 0.5, 0.7) * fres * 0.08;
			rough = 0.2;
			spec = 0.7;
			rim = 0.3;
			back = vec3(0.35, 0.32, 0.38);
		} else if (part < 5.5) {
			// polished gold
			c = mix(gold_col, gold_hi_col, 0.3 * env) * (0.84 + 0.24 * env);
			emit = gold_hi_col * env * 0.05;
			rough = 0.24;
			spec = 0.65;
			metal = 0.35;
			rim = 0.1;
		} else if (part < 6.5) {
			// the teal gem: its facets flashing as she turns, a light of its own
			float ff = pow(max(dot(nv, unit(VIEW, vec3(0.0, 0.0, 1.0))), 0.0), 4.0);
			c = mix(gem_col * 0.55, vec3(0.85, 1.0, 1.0), ff * 0.5);
			emit = gem_col * (0.22 + 0.1 * sin(TIME * 2.0)) + vec3(0.6, 1.0, 1.0) * ff * 0.2;
			rough = 0.05;
			spec = 0.9;
			rim = 0.0;
		} else {
			// petals: white, a faint blush toward the heart, fine veins
			float veins = 0.5 + 0.5 * sin(UV.x * 16.0);
			c = petal_col * (0.93 + 0.06 * veins);
			c = mix(c, ear_in_col, (1.0 - smoothstep(0.0, 0.4, UV.y)) * 0.3);
			rough = 0.6;
			spec = 0.25;
			back = vec3(0.45);
			rim = 0.3;
		}
	} else {
		// glossy auburn hair: fine strands along each lock, each lock its own tone, a warm sheen across it; lighter
		// strawberry-gold coming up through the lengths toward the ends
		float seed = vcol.r;
		// (the long hair's one surface: one seed for its strands, its tone from COLOR.r directly, both smooth across it)
		bool mantle = part > 1.5 && vcol.g > 0.25 && vcol.g < 0.75;
		float tone_m = vcol.r;
		if (mantle) { seed = 0.37; }
		bool cap = vcol.a < 0.5;
		bool shingle = vcol.a > 0.5 && vcol.a < 0.7;
		bool fall = part > 1.5;
		vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		vec3 hc;
		float shine = 0.0;
		// (how far into the golden ends: by height down her front and back)
		float tk = fall ? smoothstep(1.68, 1.4, rp.y) : 0.0;
		if (cap) {
			// the hair over her head: one sleek surface, the strands drawn on it. From the parting they flow away either
			// side along great circles (round the parting's own axis PART_N: over the crown and across the forehead to
			// her right temple on the long side, down to her left ear on the short one); at the back they fall straight
			vec3 nq = unit(q, vec3(0.0, 1.0, 0.0));
			vec3 ao = PART_A;
			vec3 bo = cross(PART_N, ao);
			float lon = at2(dot(nq, bo), dot(nq, ao));
			float latp = asin(clamp(dot(nq, PART_N), -1.0, 1.0));
			float wb = smoothstep(-0.15, -0.55, nq.z) * smoothstep(0.2, -0.2, dot(nq, PART_B) - 0.85);
			float s1 = lon / 6.2832 * 300.0;
			float s2 = (at2(nq.x, nq.z) / 6.2832 + 0.5) * 220.0;
			float g1 = h3(vec3(floor(s1), 2.0, 5.0)) * (0.8 + 0.2 * sin(fract(s1) * 3.1416));
			float g2 = h3(vec3(floor(s2), 7.0, 1.0)) * (0.8 + 0.2 * sin(fract(s2) * 3.1416));
			g1 = mix(g1, 0.5, smoothstep(0.3, 0.9, fwidth(s1)));
			g2 = mix(g2, 0.5, smoothstep(0.3, 0.9, fwidth(s2)));
			float fine = mix(g1, g2, wb);
			hc = mix(hair_dark_col, hair_col, 0.62) * (0.88 + 0.2 * fine);
			float hl0 = hairline(at2(q.x, q.z));
			hc = mix(hc, mix(hair_dark_col, hair_col, 0.55) * 0.95, (1.0 - smoothstep(0.004, 0.016, q.y - hl0)) * 0.7);
			float pd = abs(dot(nq, PART_N));
			float on_part = smoothstep(-0.02, 0.04, dot(cross(PART_A, nq), PART_N)) * smoothstep(-0.02, 0.04, dot(cross(nq, PART_B), PART_N));
			hc = mix(hc, hair_dark_col, (1.0 - smoothstep(0.004, 0.03, pd)) * on_part * 0.5);
			hc = mix(hc, skin_col * vec3(0.8, 0.66, 0.6), (1.0 - smoothstep(0.0012, 0.004, pd)) * on_part * 0.4);
			// the sheen: a soft band across the strands (Kajiya-Kay along the flow), never a hot spot
			vec3 t1 = strand_dir(VERTEX, nv, latp);
			vec3 down = (VIEW_MATRIX * (MODEL_MATRIX * vec4(0.0, -1.0, 0.0, 0.0))).xyz;
			vec3 t2 = unit(down - nv * dot(down, nv), vec3(0.0, 1.0, 0.0));
			vec3 tf = unit(mix(t1 * sign(dot(t1, t2) + 1e-4), t2, wb), t2);
			shine = (kk(tf, nv, vv, lv, -0.05, 60.0) * 0.75 + kk(tf, nv, vv, lv, 0.08, 16.0) * 0.25) * (0.75 + 0.5 * fine);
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
				if (vcol.g > 0.75) {
					// the plait's lobes: strands along each, lit on its crown, shaded where it tucks under the next
					expo = 0.5 + 0.5 * sin(clamp(UV.y, 0.0, 1.0) * 3.1416);
					s = UV.x * 34.0;
				} else if (vcol.g > 0.25) {
					// the long hair's one surface: fine strands across it, the locks' ridges lit, their valleys shaded
					expo = mix(0.45, 1.0, vcol.b);
					s = UV.x * 170.0;
				}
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
			float tone = mantle ? 0.91 + 0.12 * tone_m : 0.9 + 0.16 * h3(vec3(seed * 17.0, 3.0, 1.0));
			hc = mix(hair_dark_col, hair_col, 0.55 + 0.45 * expo) * tone;
			hc *= 0.88 + 0.2 * strand;
			if (!fall) { hc *= 0.86 + 0.14 * smoothstep(0.0, 0.22, along); }
			hc *= mix(0.72, 1.0, expo);
			// (the sheen runs down the hair: its own downward direction on the surface, smooth from corner to corner;
			// the strand direction from the screen slope of UV is one value a triangle and stepped along the waves)
			vec3 tn = strand_dir(VERTEX, nv, along);
			if (vcol.g < 0.75) {
				vec3 dn = (VIEW_MATRIX * (MODEL_MATRIX * vec4(0.0, -1.0, 0.0, 0.0))).xyz;
				tn = unit(dn - nv * dot(dn, nv), tn);
			}
			shine = (kk(tn, nv, vv, lv, -0.06, 110.0) * 0.75 + kk(tn, nv, vv, lv, 0.1, 26.0) * 0.32) * (0.6 + 0.5 * strand) * expo;
		}
		// the strawberry-gold toward the ends, brighter in the sheen
		hc = mix(hc, hair_gold_col * 0.85, tk * 0.35);
		vec3 sheen = mix(hair_light_col, hair_light_col * vec3(1.0, 0.9, 1.0), tk);
		hc += sheen * shine * 0.55;
		c = min(hc, vec3(0.94, 0.92, 0.98));
		// (the gloss is the strands' sheen above: the plain specular kept low and broad, or the sun made a white spot)
		rough = cap ? 0.5 : 0.44;
		spec = cap ? 0.16 : 0.24;
		back = mix(hair_col * 0.3, hair_gold_col * 0.35, tk);
		rim = 0.32;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2)) + pow(inner, vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
