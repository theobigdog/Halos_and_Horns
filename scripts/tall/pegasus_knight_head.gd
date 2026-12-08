# The Pegasus Knight's head (her character is scripts/tall/pegasus_knight.gd: an angel cavalier in silver plate with
# sky-blue enamel and gold, who carries the winged horse in her look). Started from a copy of glass_saint_head.gd (the
# cleanest women's head: one smooth hairline curve shared by mesh and shader), at the same scale and in the same way
# (design-space growing, shell, long-hair tools), every piece skinned by tall_kit.gd's Bag. Model space at rest: KayKit
# units, +Z her front, +X her left.
#
# The face (an original one, from general traits: noble and warm, a touch of whimsy): warm pale skin with a peachy
# flush; clear sky-blue eyes with a gold ring round the pupil, lids washed in soft rose-mauve, full lashes; straight,
# level ash brows lifting a little at their tails; a straight nose with a small, slightly tipped-up end; rosy lips in a
# warm closed smile, a little wider than the saint's; a soft rounded U chin (jaw_sculpt.gd, about 125 degrees); a few
# pale freckles over the nose (the whimsy).
# The hair: silver-white, mostly under the helm (a sleek shell over her head, strands drawn by the shader), a few soft
# waves falling from under its brow band at her temples, framing her face down to her collarbones.
# The helm (helm_mesh): open-faced silver, shaped like a winged horse's head: a horse's face plate (brow, eyes, a long
# nose down to the muzzle) running down the middle of her forehead from between two upright horse's ears; small gold
# wings sweeping back from her temples; sky-blue enamel cheek guards; gold rims. Two-sided (its inside dark).
# The mane plume (plume_mesh): long white horsehair from a crest over the helm, falling down her back past her shoulder
# blades and fading to pale sky blue at the ends; it sways on helper bones of its own (ManeSway, at the end of this
# file), streams back as she runs and swings on as she stops.
#
#   add(sk, role, palette)  face, neck, hair, helm and plume on the skeleton (palette overrides PALETTE keys)
#   hull()                  head, hair and helm points above y 1.97 in head-bone space (crowns fit to it)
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
	"skin": "#f7dfcf",
	"hair": "#e4e8f0", "hair_dark": "#8d96a8", "hair_light": "#ffffff", "hair_gold": "#bcd6f4",
	"eyes": "#4f8fd6", "eyes_ring": "#1a3558", "amber": "#d8b45a",
	"brows": "#8a7a70", "lashes": "#2c2124", "lids": "#b98a94",
	"lips": "#d9878b", "lips_dark": "#9a4c56", "blush": "#f3a7a0",
	"freckle": "#d09878",
}
# The helm's colours (as seen).
const HELM_PALETTE := {
	"silver": "#dde3ec", "silver_dark": "#576276", "silver_hi": "#ffffff",
	"gold": "#f0c15a", "gold_light": "#ffe9a8", "gold_dark": "#9a6a1e",
	"enamel": "#7fb8ee", "enamel_dark": "#355f9c", "inside": "#262b36",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_HAIR := 1.0      # the under-layer and the locks over her head (design space, grown)
const P_FALL := 2.0      # the hair framing her face (model space, not grown)
const P_MANE := 3.0      # the mane plume (model space; UV2.x along it from the crest)
# The helm's parts (its own shader)
const H_SHELL := 0.0     # the silver shell (enamel on the cheek guards by place; dark inside)
const H_GOLD := 1.0      # rims, the temple wings, the ears' insides
const H_FACE := 2.0      # the horse's face plate (UV: across -1..1, along 0 top .. 1 muzzle)
const H_EAR := 3.0       # the ears (UV.y along 0 root .. 1 tip; COLOR.a 1 the front, cupped)

const EYE := Vector2(0.0398, 0.0058)    # an eye's middle from DC (x out from the nose)
const EYE_W := 0.0262                    # an eye's half width (large)
const PART_X := 0.036                    # her soft side parting, on her left (under the helm)
const NOSE_Y := -0.0302
const MOUTH_Y := -0.0575
const MOUTH_W := 0.0232
const SMILE := 0.0049
const CHIN_Y := -0.1035
const CHIN_TIP := 0.6
const CHIN_FILL := 0.2
const CHIN_LO := -0.1105

# The hairline: its height (from DC) by the SIGNED angle round the head (0 the front, + her left, - her right, +-PI the
# back), one smooth curve through every row (K.curve, the same sum in the shader's `hairline`). Highest just by her
# parting on her left; on her right it sweeps steadily down across the corner of her forehead and over the temple
# (the long side of the parting); down the sides of her face (the hair covers her ears), low at the nape. A row past
# each end of +-PI keeps the curve smooth across the back. (It was a smoothstep per row plus a separate sweep: each
# row stalled the line and the two together dipped and rose again at her right temple: a notch.)
const HAIRLINE := [[-4.08, -0.085], [-3.1416, -0.092], [-2.2, -0.085], [-1.65, -0.071], [-1.4, -0.056], [-1.2, -0.027],
		[-1.0, 0.004], [-0.8, 0.027], [-0.6, 0.046], [-0.4, 0.058], [-0.2, 0.067], [0.0, 0.0755], [0.3, 0.078],
		[0.6, 0.071], [0.85, 0.057], [1.05, 0.034], [1.25, 0.002], [1.45, -0.04], [1.7, -0.066], [2.2, -0.085],
		[3.1416, -0.092], [4.08, -0.085]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var _r := role
	var mane := ManeSway.ensure_bones(sk)    # (before the first K.put makes the skin)
	var one := material(false, palette)
	var two := material(true, palette)
	K.put(sk, "PegasusHead_Skin", _skin_mesh(), one)
	K.put(sk, "PegasusHead_Neck", _neck_mesh(), neck_material(palette))
	K.put(sk, "PegasusHead_Hair", _hair_mesh(), one)
	K.put(sk, "PegasusHead_Fall", _fall_mesh(), two)
	K.put(sk, "PegasusHead_Helm", helm_mesh(), helm_material())
	K.put(sk, "PegasusHead_Mane", ManeSway.remapped(plume_mesh(), sk, mane), two)
	if mane and sk.get_node_or_null("PegasusManeSway") == null:
		var s := ManeSway.new()
		s.name = "PegasusManeSway"
		sk.add_child(s)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for m in [_skin_mesh(), _hair_mesh(), helm_mesh()]:
		for p: Vector3 in (m as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache["hull"] = out
	return out


# The top of her helm (model space).
static func crown_point() -> Vector3:
	return grow(DC + _helm_r(Vector3(0.0, 1.0, 0.0)))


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
	"gw": 0.058, "cw": 0.022, "cheek_w": 0.099, "cheek_h": 0.052, "k": 0.016, "kc": 0.018, "ko": 0.02,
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
	p.x *= 1.0 - 0.1 * smoothstep(0.08, 0.42, low) * (0.55 + 0.45 * front)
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
		# the nose: a straight bridge from between the eyes to a small, softly rounded tip, tipped up a little; slim wings
		var nb := smoothstep(0.022, 0.004, y) * smoothstep(NOSE_Y - 0.004, NOSE_Y + 0.008, y)
		var rise := clampf((0.012 - y) / (0.012 - NOSE_Y), 0.0, 1.0)
		z += (0.0016 + 0.0082 * pow(rise, 1.15)) * exp(-pow(x / (0.006 + 0.0017 * rise), 2.0)) * nb
		z += 0.0074 * g2(x, y - NOSE_Y - 0.0014, 0.0068, 0.0062)
		z += 0.0034 * (g2(x - 0.0094, y - NOSE_Y + 0.003, 0.0048, 0.0046) + g2(x + 0.0094, y - NOSE_Y + 0.003, 0.0048, 0.0046))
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
		# high, noble cheekbones; the apples (she smiles) a little below; a soft plane under them toward the jaw
		z += 0.0046 * g2(ax - 0.06, y + 0.007, 0.022, 0.012)
		z += 0.0026 * g2(ax - 0.076, y + 0.004, 0.014, 0.012)
		z += 0.0014 * g2(ax - 0.046, y + 0.027, 0.016, 0.013)
		# (a soft plane under the cheekbones toward the jaw: no fullness below them)
		z -= 0.0018 * g2(ax - 0.07, y + 0.042, 0.018, 0.013)
		p.x += 0.0032 * signf(x) * g2(ax - 0.075, y + 0.004, 0.026, 0.024)
		z -= 0.0012 * g2(ax - 0.068, y + 0.054, 0.024, 0.022)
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
	# (sleek: pressed flat under the helm, a little fuller where it comes out at her temples)
	var vol := 0.006 + 0.003 * smoothstep(-0.3, 0.9, d.y)
	vol += 0.003 * smoothstep(0.35, 0.95, absf(d.x)) * smoothstep(-0.7, 0.1, d.y) * smoothstep(0.95, 0.35, d.y)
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


# The neck (not grown; its own mesh and material: see neck_material).
static func _neck_mesh() -> ArrayMesh:
	if _cache.has("neck"):
		return _cache["neck"]
	var b := K.Bag.new()
	b.use(["chest", "head"])
	# (COLOR.a 0.5 so the shader knows; rings close together, so where the body's sheath slips inside it the line
	# between them is a smooth curve, not a zigzag across long facets)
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
	# locks laid over it, whose edges stepped. Most of it is under the helm, so it is coarser than the saint's)
	_cap(b, 12, 64)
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
	b.use(func(p: Vector3) -> Dictionary:
		var h := lerpf(0.8, 1.0, smoothstep(1.92, 1.99, p.y))
		return {"head": h, "chest": 1.0 - h} if h < 0.999 else {"head": 1.0})
	# Each side: one smooth shell of hair (a short bob) from under the helm's edge, round from beside her cheek to
	# behind her ear (the mane covers the back), hanging from the widest of her head to a soft line at her jaw (longest by her cheek, rising behind: an A-line);
	# its strands are the shader's (UV.x across, UV.y down). Thin at its front and back edges, a little thickness at its
	# hem, which curls under (a clean line: separate lock ends read as teeth here).
	var ncol := 20
	var nrow := 9
	for side: float in [-1.0, 1.0]:
		var outer := []
		var inner := []
		var uo := []
		var ui := []
		var hem := []
		var cols := []
		for j in ncol:
			var t := float(j) / (ncol - 1)
			var tt := t * t * (3.0 - 2.0 * t) * 0.35 + t * 0.65
			var az := lerpf(0.86, 2.6, tt)
			cols.append(az)
		for i in nrow:
			outer.append([])
			inner.append([])
			uo.append([])
			ui.append([])
		for j in ncol:
			var t := float(j) / (ncol - 1)
			var az: float = cols[j]
			var dir := Vector3(sin(az) * side, 0.0, cos(az))
			var ey := _helm_edge(az * side)
			var yt := PIVOT.y + (DC.y + ey + 0.016 - PIVOT.y) * GROW
			var yb := 1.944 - 0.006 * smoothstep(0.0, 0.3, t) + 0.03 * smoothstep(0.3, 1.0, t)
			var edge := clampf(minf(t, 1.0 - t) * 5.0, 0.0, 1.0)
			var rmax := 0.0
			for i in nrow:
				var v := float(i) / (nrow - 1)
				var y := lerpf(yt, yb, v)
				var r := maxf(_skin_rad(y, az * side) + 0.009, _cap_rad(y, az * side) + 0.004)
				rmax = maxf(rmax, r)
				var ro := rmax + 0.004 * sin(PI * minf(v * 1.15, 1.0)) + 0.004 * v * v - 0.009 * pow(smoothstep(0.62, 1.0, v), 1.6)
				var th := (0.003 + 0.006 * v) * edge + 0.0012
				var po := _clear(Vector3(0.0, y, HEAD_C.z) + dir * ro, 0.018)
				var pi := po - dir * th
				outer[i].append(po)
				inner[i].append(pi)
				uo[i].append(Vector2(0.05 + 0.4 * t, v))
				ui[i].append(Vector2(0.95 - 0.4 * t, v))
			hem.append([outer[nrow - 1][j], inner[nrow - 1][j], dir])
		b.group()
		b.paint(Color(0.3, 0, 0, 1.0), P_FALL)
		var cen := Vector3(0.0, 0.0, HEAD_C.z)
		b.grid(outer, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z) - cen, false, uo)
		b.group()
		b.paint(Color(0.3, 0, 0, 1.0), P_FALL)
		b.grid(inner, func(p: Vector3) -> Vector3: return cen - Vector3(p.x, 0.0, p.z), false, ui)
		# (the hem: outer to inner along its lower edge)
		var hrows := [[], []]
		var huv := [[], []]
		for j in ncol:
			hrows[0].append(hem[j][0])
			hrows[1].append(hem[j][1])
			huv[0].append(Vector2(0.5, 1.0))
			huv[1].append(Vector2(0.5, 1.0))
		b.group()
		b.paint(Color(0.3, 0, 0, 1.0), P_FALL)
		b.grid(hrows, func(_p: Vector3) -> Vector3: return Vector3(0, -1, 0), false, huv)
	_cache["fall"] = _renormal(b.commit())
	return _cache["fall"]


# Her skin's (and the hair under-layer's) distance out from the head's axis at model height y, `az` round from her front
# toward her left.
static func _skin_rad(y: float, az: float) -> float:
	var lo := -PI * 0.5
	var hi := PI * 0.5
	for k in 22:
		var mid := (lo + hi) * 0.5
		if grow(DC + _head_r(_hdir(az, mid))).y < y:
			lo = mid
		else:
			hi = mid
	var p := grow(DC + _head_r(_hdir(az, (lo + hi) * 0.5)))
	return Vector2(p.x, p.z - HEAD_C.z).length()


static func _cap_rad(y: float, az: float) -> float:
	var p := _cap_at(y, az)
	return Vector2(p.x, p.z - HEAD_C.z).length()


# A few passes of neighbour averaging along a path (its two ends stay put).
static func _smooth_path(path: Array, passes: int) -> void:
	for k in passes:
		var src := path.duplicate()
		for i in range(1, path.size() - 1):
			path[i] = (src[i - 1] as Vector3) * 0.25 + (src[i] as Vector3) * 0.5 + (src[i + 1] as Vector3) * 0.25


# ---------------- the helm (design space, grown): open-faced, shaped like a winged horse's head ----------------

# Its lower edge: the height (from DC, design units) by the signed angle round the head (0 the front, + her left), one
# smooth curve (K.curve, as the hairline): a brow band just over her forehead, rising a little toward the temples and
# over the ears (the hair shows beneath it there), low behind at the nape.
const HELM_EDGE := [[-4.08, -0.05], [-3.1416, -0.056], [-2.6, -0.05], [-2.1, -0.018], [-1.6, 0.016], [-1.2, 0.04],
		[-0.8, 0.054], [-0.4, 0.062], [0.0, 0.064], [0.4, 0.062], [0.8, 0.054], [1.2, 0.04], [1.6, 0.016], [2.1, -0.018],
		[2.6, -0.05], [3.1416, -0.056], [4.08, -0.05]]
const HELM_OFF := 0.02      # its shell off her skull (the hair under it is 0.006 .. 0.012)
const HELM_COLS := 72
const HELM_ROWS := 18
# The horse's face plate down her forehead: half width (design units) along it (0 its top between the ears .. 1 the
# muzzle's point): the brow, wide at the eyes, a long narrowing nose, flaring a little at the muzzle.
const PLATE_W := [[0.0, 0.024], [0.18, 0.033], [0.38, 0.027], [0.6, 0.018], [0.76, 0.017], [0.9, 0.022], [1.0, 0.021]]
const PLATE_TOP := 1.2       # (elevation, radians: its top between the ears)
const EAR_AZ := 0.34
const EAR_E := 1.2


static func _hdir(az: float, e: float) -> Vector3:
	return Vector3(sin(az) * cos(e), sin(e), cos(az) * cos(e))


# The helm's surface the way d points (from DC): her skull's, HELM_OFF out, a little fuller over the crown and flared
# out over the nape (a short neck guard).
static func _helm_r(d: Vector3) -> Vector3:
	var dn := d.normalized()
	var off := HELM_OFF + 0.002 * smoothstep(0.3, 0.9, dn.y)
	off += 0.01 * smoothstep(0.1, -0.45, dn.y) * smoothstep(0.1, -0.7, dn.z)
	return _head_r(dn) + dn * off


static func _helm_edge(az: float) -> float:
	return K.curve(HELM_EDGE, wrapf(az, -PI, PI))


# The elevation (radians) at which the helm's surface stands at design height y (from DC) round az.
static func _elev_at(az: float, y: float) -> float:
	var lo := -PI * 0.5
	var hi := PI * 0.5
	for k in 26:
		var mid := (lo + hi) * 0.5
		if _helm_r(_hdir(az, mid)).y < y:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


static func helm_mesh() -> ArrayMesh:
	if _cache.has("helm"):
		return _cache["helm"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	# the shell, from its edge to the crown; UV2.x its height above the edge (design units), for the enamel band
	b.group()
	b.paint(Color(1, 1, 1, 1), H_SHELL)
	var rows := []
	var u2s := []
	for i in HELM_ROWS + 1:
		rows.append([])
		u2s.append([])
	var edge := []
	for j in HELM_COLS:
		var az := TAU * j / HELM_COLS
		var ey := _helm_edge(az)
		var e0 := _elev_at(az, ey)
		for i in HELM_ROWS + 1:
			var v := float(i) / HELM_ROWS
			var e := lerpf(e0, PI * 0.5, pow(v, 0.85))
			var p := _helm_r(_hdir(az, e))
			rows[i].append(DC + p)
			u2s[i].append(Vector2(p.y - ey, az))
		edge.append(rows[0][j])
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true, [], u2s)
	# its rim: a gold roll all round the edge
	b.group()
	b.paint(Color(1, 1, 1, 1), H_GOLD)
	_loop_tube(b, edge, DC, 5, 0.0042)
	_face_plate(b)
	for side: float in [-1.0, 1.0]:
		_ear(b, side)
		_temple_wing(b, side)
	_grow(b, 0)
	_cache["helm"] = b.commit()
	return _cache["helm"]


# A round tube along a closed loop (no point repeated), outward from `cen`.
static func _loop_tube(b, path: Array, cen: Vector3, sides: int, r: float) -> void:
	var n := path.size()
	var rings := []
	for i in n + 1:
		var k := i % n
		var p: Vector3 = path[k]
		var t: Vector3 = ((path[(k + 1) % n] as Vector3) - (path[(k + n - 1) % n] as Vector3)).normalized()
		var up := (p - cen)
		up = (up - t * up.dot(t)).normalized()
		var sd := t.cross(up).normalized()
		var ring := []
		for j in sides:
			var a := TAU * j / sides
			ring.append(p + (sd * cos(a) + up * sin(a)) * r)
		rings.append(ring)
	b.tube(rings, false)


# The horse's face plate: from between the ears down the middle of her forehead to a rounded muzzle just over the brow
# band's edge, domed along the nose's ridge; a gold roll round its edge. The shader draws its eyes, a gold star on its
# brow and the nostrils.
static func _face_plate(b) -> void:
	var e1 := _elev_at(0.0, _helm_edge(0.0)) + 0.012
	var nu := 20
	var nv := 9
	var rows := []
	var uvs := []
	for i in nu + 1:
		var t := float(i) / nu
		var e := lerpf(PLATE_TOP, e1, t)
		var c := _helm_r(_hdir(0.0, e))
		var rr := maxf(Vector2(c.x, c.z).length(), 0.04)
		var hw := K.curve(PLATE_W, t) * sqrt(maxf(1.0 - pow(maxf(t - 0.9, 0.0) / 0.1, 2.0), 0.0))
		hw = maxf(hw, 0.0012)
		var row := []
		var uvr := []
		for j in nv:
			var v := -1.0 + 2.0 * j / (nv - 1)
			var d := _hdir(v * hw / rr, e)
			var lift := 0.0024 + 0.0052 * (1.0 - v * v) * (0.6 + 0.4 * sin(PI * minf(t * 1.15, 1.0))) - 0.0014 * pow(absf(v), 6.0)
			row.append(DC + _helm_r(d) + d * lift)
			uvr.append(Vector2(v, t))
		rows.append(row)
		uvs.append(uvr)
	b.group()
	b.paint(Color(1, 1, 1, 1), H_FACE)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, false, uvs)
	# the gold roll round its sides and muzzle
	var path := []
	for i in nu + 1:
		path.append(rows[i][0])
	for i in range(nu - 1, -1, -1):
		path.append(rows[i][nv - 1])
	var clean := [path[0]]
	for p: Vector3 in path:
		if p.distance_to(clean[clean.size() - 1]) > 0.0015:
			clean.append(p)
	b.group()
	b.paint(Color(1, 1, 1, 1), H_GOLD)
	b.round_tube(clean, Vector3(0, 0, 1), 5, func(_t: float) -> float: return 0.0021, true)


# A horse's ear standing up from the top of the helm either side of the face plate: a pointed leaf, cupped toward the
# front (gold inside), turned a little out, its tip leaning back.
static func _ear(b, side: float) -> void:
	var rd := _hdir(EAR_AZ * side, EAR_E)
	var root := DC + _helm_r(rd) - rd * 0.005
	var up := Vector3(0.34 * side, 1.0, 0.12).normalized()
	var face := Vector3(0.45 * side, 0.0, 1.0)
	face = (face - up * face.dot(up)).normalized()
	var bend := Vector3(-0.003 * side, 0.0, -0.009)
	var L := 0.074
	var path := K.spline([root - up * 0.004, root + up * L * 0.4, root + up * L * 0.78 + bend * 0.45, root + up * L + bend], 12)
	var n := path.size()
	var base: int = b.v.size()
	b.group()
	b.paint(Color(0, 0, 0, 1), H_EAR)
	var secn := 12
	b.sweep(path, face, secn, func(i: int, j: int) -> Vector2:
		var t := float(i) / (n - 1)
		var w := 0.0205 * pow(sin(PI * clampf(t * 0.84 + 0.16, 0.0, 1.0)), 0.75) + 0.0006
		var th := 0.006 * (1.0 - 0.6 * t) + 0.0008
		var a := TAU * j / secn
		var ca := cos(a)
		return Vector2(ca * w, sin(a) * th - 0.0052 * (1.0 - ca * ca) * smoothstep(0.0, 0.25, t) * (1.0 - t * 0.7)), true)
	# (the cupped front: gold)
	for k in range(base, base + n * secn):
		if sin(TAU * ((k - base) % secn) / secn) > 0.15:
			b.col[k] = Color(1, 0, 0, 1)


# Small gold wings sweeping back and up from her temples: four feathers fanned from a rosette on the helm's side.
static func _temple_wing(b, side: float) -> void:
	var az := 1.2 * side
	var d := _hdir(az, _elev_at(az, 0.075))
	var root := DC + _helm_r(d)
	var feathers := [[0.2, 0.108], [0.5, 0.1], [0.82, 0.086], [1.12, 0.066]]
	for k in feathers.size():
		var ang: float = feathers[k][0]
		var L: float = feathers[k][1]
		var dir := Vector3(side * 0.3, sin(ang), -cos(ang)).normalized()
		var r0 := root - d * 0.004 + d * 0.0025 * k
		var path := K.spline([r0, r0 + dir * L * 0.4 + d * 0.004, r0 + dir * L * 0.8 + Vector3(0, 0.006, 0) + d * 0.008,
				r0 + dir * L + Vector3(0, 0.014, 0) + d * 0.011], 12)
		var n := path.size()
		b.group()
		b.paint(Color(1, 1, 1, 1), H_GOLD)
		b.sweep(path, Vector3(side, 0.0, 0.0), 6, func(i: int, j: int) -> Vector2:
			var s := float(i) / (n - 1)
			var w := 0.0115 * (0.55 + 0.45 * smoothstep(0.0, 0.3, s)) * sqrt(maxf(1.0 - pow(maxf(s - 0.55, 0.0) / 0.45, 2.0), 0.0)) + 0.0006
			var a := TAU * j / 6.0
			return Vector2(cos(a) * w, sin(a) * 0.0022), true)
	# the rosette over their roots
	b.group()
	b.paint(Color(1, 1, 1, 1), H_GOLD)
	var ax := Vector3.UP.cross(d).normalized()
	var ay := d.cross(ax).normalized()
	b.blob(root + d * 0.002, 6, 12, func(q: Vector3) -> Vector3:
		return ax * q.x * 0.013 + ay * q.y * 0.013 + d * q.z * 0.006)


# ---------------- the mane plume (model space, on its own helper bones: ManeSway) ----------------

# Long white horsehair: locks rooted along a crest over the helm (standing up between the ears, lying back over the
# crown), leaving the helm at the back of her head and falling down her back to below her shoulder blades, spreading a
# little, their ends a soft V (longest down the middle). Skinned to the head on the helm and to ManeSway's chain below.
const MANE_LOCKS := 13
const MANE_LEAVE := 2.62     # where the locks leave the helm (the crest's angle round her head: 0 front, PI back)


# A point on the crest: `phi` round from her front over the top to her back (in the head's middle plane), `x` across
# (design units), `lift` off the helm. Model space (grown).
static func _crest(phi: float, x: float, lift: float) -> Vector3:
	var e := phi if phi <= PI * 0.5 else PI - phi
	var az := 0.0 if phi <= PI * 0.5 else PI
	var d := _hdir(az, e)
	var c := _helm_r(d)
	var rr := maxf(c.length(), 0.05)
	var d2 := (d + Vector3(x / rr, 0.0, 0.0)).normalized()
	return grow(DC + _helm_r(d2) + d2 * lift)


static func _mane_weights(p: Vector3) -> Dictionary:
	var h := smoothstep(1.98, 2.07, p.y)
	if h > 0.999:
		return {"head": 1.0}
	var m1 := smoothstep(1.86, 1.78, p.y)
	var m2 := smoothstep(1.67, 1.58, p.y)
	var w := {}
	var rest := 1.0 - h
	if h > 0.0:
		w["head"] = h
	var w0 := rest * (1.0 - m1)
	var w1 := rest * (m1 - m2)
	var w2 := rest * m2
	if w0 > 0.0005:
		w[ManeSway.BONES[0][2]] = w0
	if w1 > 0.0005:
		w[ManeSway.BONES[1][2]] = w1
	if w2 > 0.0005:
		w[ManeSway.BONES[2][2]] = w2
	return w


static func plume_mesh() -> ArrayMesh:
	if _cache.has("plume"):
		return _cache["plume"]
	var b := K.Bag.new()
	b.use(_mane_weights)
	var leave := _crest(MANE_LEAVE, 0.0, 0.016)
	for li in MANE_LOCKS:
		var s := float(li) / (MANE_LOCKS - 1)          # 0 the front of the crest .. 1 its back
		var seed := K.hash1(li * 4.7 + 1.3)
		var side := -1.0 if li % 2 == 0 else 1.0
		# (rooted along the crest, alternately a little either side of its middle; the front ones stand up)
		var phi0 := lerpf(1.18, 2.25, s)
		var x0 := side * (0.004 + 0.006 * seed)
		var stand := lerpf(0.05, 0.016, s)
		var pts := []
		var steps := 7
		for k in steps + 1:
			var f := float(k) / steps
			var phi := lerpf(phi0, MANE_LEAVE, f)
			var lift := lerpf(0.004, stand, smoothstep(0.0, 0.25, f)) * (1.0 - f) + 0.016 * f
			lift += 0.012 * sin(PI * f) * (1.0 - s)
			pts.append(_crest(phi, x0 * (1.0 - f) + side * 0.008 * f * (0.5 + seed), lift))
		# then down her back: each lock its own place across the fall and its own length (the ends a soft V)
		var u := (float(li) + 0.5) / MANE_LOCKS * 2.0 - 1.0
		var x_end := u * 0.085 + 0.006 * (seed - 0.5)
		var y_end := 1.4 + 0.075 * u * u + 0.025 * seed
		var fall_n := 9
		for k in range(1, fall_n + 1):
			var f := float(k) / fall_n
			var y := lerpf(leave.y, y_end, f)
			var spread := smoothstep(0.0, 0.7, f)
			var x := lerpf(side * 0.01 * (0.5 + seed), x_end, spread)
			# (a gentle S as it falls: out from the helm's back, in toward her shoulder blades, out a touch at the end)
			var z := leave.z - 0.012 * sin(PI * minf(f * 1.6, 1.0)) + 0.01 * smoothstep(0.6, 1.0, f)
			# (soft waves across it, neighbours nearly in step)
			x += 0.006 * sin(f * 9.0 + u * 1.2 + seed) * smoothstep(0.1, 0.5, f)
			# (the ends gather a little toward the middle: one soft point, not a comb of separate tips)
			x *= 1.0 - 0.3 * smoothstep(0.7, 1.0, f)
			var p := _clear(Vector3(x, y, z), 0.05 + 0.01 * (1.0 - absf(u)))
			pts.append(p)
		var path := K.spline(pts, 18)
		_smooth_path(path, 2)
		var pc := path.size()
		var wide := lerpf(0.042, 0.052, seed)
		var thick := lerpf(0.013, 0.017, 1.0 - seed)
		# (UV2.x along it 0 .. 1: the shader's pale-blue ends)
		var acc := [0.0]
		for i in range(1, pc):
			acc.append(float(acc[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
		var tot: float = acc[pc - 1]
		var base: int = b.v.size()
		b.group()
		b.paint(Color(seed, 0, 0, 1.0), P_MANE)
		b.sweep(path, Vector3(0, 1, -0.2).normalized(), 6, func(i: int, j: int) -> Vector2:
			var t := float(i) / (pc - 1)
			var w := wide * (0.45 + 0.55 * smoothstep(0.0, 0.35, t)) * (1.0 - 0.92 * pow(smoothstep(0.62, 1.0, t), 1.2))
			var h := thick * (0.5 + 0.5 * smoothstep(0.0, 0.2, t)) * lerpf(1.0, 0.4, smoothstep(0.55, 1.0, t))
			var an := TAU * j / 6.0
			return Vector2(cos(an) * w * 0.5, sin(an) * h * 0.5 * (1.0 + 0.25 * cos(2.0 * an))), true)
		for k in range(base, b.v.size()):
			var ring := mini((k - base) / 6, pc - 1)
			b.uv2[k] = Vector2(float(acc[ring]) / tot, seed)
	var m := b.commit()
	_cache["plume"] = m
	return m


# What sways: the mane below the helm, on three helper bones in a chain off her chest (each at rest exactly on the
# chest, so without ManeSway the mane just follows her back). Every frame, after the animation and the crouch, ManeSway
# turns each about its pivot: a slow drift side to side that runs down the mane (each bone a little behind the one
# above), a damped spring pushed by her motion (it trails as she sets off and streams back as she runs, swings on as
# she stops), never in toward her back (its range).
class ManeSway extends SkeletonModifier3D:
	# [bone, parent, the stand-in bone the mesh is written with, pivot (model space at rest), yaw range, pitch range,
	#  stiffness, damping, drift amplitude (radians), drift phase lag]
	const BONES := [
		["pegasus.mane0", "chest", "IK-toe.l", Vector3(0.0, 2.03, -0.17), Vector2(-0.28, 0.28), Vector2(-0.06, 0.75), 38.0, 5.0, 0.05, 0.0],
		["pegasus.mane1", "pegasus.mane0", "IK-toe.r", Vector3(0.0, 1.83, -0.19), Vector2(-0.34, 0.34), Vector2(-0.1, 0.6), 28.0, 4.0, 0.07, 0.8],
		["pegasus.mane2", "pegasus.mane1", "control-toe-roll.l", Vector3(0.0, 1.63, -0.2), Vector2(-0.4, 0.4), Vector2(-0.12, 0.55), 22.0, 3.2, 0.09, 1.6],
	]

	var _b := []                   # [bone index, pivot in the parent's rest frame]
	var _th := []                  # spring angles (yaw, pitch)
	var _om := []
	var _last := Vector3.ZERO      # the chest's last place (world) and smoothed velocity
	var _vel := Vector3.ZERO
	var _acc := Vector3.ZERO
	var _t := 0.0
	var _ph := 0.0
	var _known := false
	var _ordered := false

	# Adds the helper bones (once; false if the skin was made already without them: the mane then follows the chest).
	static func ensure_bones(sk: Skeleton3D) -> bool:
		if sk.find_bone(BONES[0][0]) >= 0:
			return true
		if sk.has_meta("tall_skin"):
			return false
		if sk.find_bone("chest") < 0:
			return false
		for e in BONES:
			var i := sk.add_bone(e[0])
			sk.set_bone_parent(i, sk.find_bone(e[1]))
			sk.set_bone_rest(i, Transform3D.IDENTITY)
			sk.reset_bone_pose(i)
		return true

	# A mesh with its stand-in bones swapped for the helper bones (or for the chest).
	static func remapped(mesh: ArrayMesh, sk: Skeleton3D, have: bool) -> ArrayMesh:
		var key := "sway" if have else "plain"
		if mesh.has_meta(key):
			return mesh.get_meta(key)
		var swap := {}
		for e in BONES:
			swap[K.bone_index(e[2])] = sk.find_bone(e[0]) if have else K.bone_index("chest")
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
		var ch := sk.find_bone("chest")
		var cp := sk.get_bone_global_pose(ch)
		var turn := (cp.basis * sk.get_bone_global_rest(ch).basis.inverse()).orthonormalized()
		# her motion in the chest's own frame: velocity (it streams back as she runs), acceleration (it trails, swings on)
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
			# the drift: slow, a beat down the mane behind the one above; smaller as she runs (it streams instead)
			var sw := float(e[8]) * (1.0 - 0.5 * run) * (sin(_t * 1.1 + _ph - float(e[9])) + 0.35 * sin(_t * 0.53 + _ph * 1.7 - float(e[9])))
			var lift: float = float([0.42, 0.24, 0.2][i]) * run + 0.02 * (1.0 + sin(_t * 0.9 + _ph - float(e[9])))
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


# ---------------- the helm's material ----------------

static func helm_material() -> ShaderMaterial:
	var params := {}
	for k in HELM_PALETTE:
		params[k + "_col"] = Color(HELM_PALETTE[k])
	var head := "shader_type spatial;\nrender_mode diffuse_burley, cull_disabled;\n"
	return K.material("pegasus_helm", head + HELM_SHADER.replace("$PIVOT", _v3(PIVOT)).replace("$GROW", "%.5f" % GROW).replace("$DC", _v3(DC)), params)


const HELM_SHADER := """
uniform vec3 silver_col; uniform vec3 silver_dark_col; uniform vec3 silver_hi_col;
uniform vec3 gold_col; uniform vec3 gold_light_col; uniform vec3 gold_dark_col;
uniform vec3 enamel_col; uniform vec3 enamel_dark_col; uniform vec3 inside_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying vec2 u2;
const vec3 PIVOT = $PIVOT;
const float GROW = $GROW;
const vec3 DC = $DC;

void vertex() {
	rp = PIVOT + (CUSTOM0.xyz - PIVOT) / GROW;
	part = CUSTOM0.w;
	vcol = COLOR;
	u2 = UV2;
}

float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
// a five-pointed star (radius r) round the origin
float star(vec2 p, float r) {
	float a = atan(p.x, p.y);
	float seg = 6.2832 / 5.0;
	a = mod(a + seg * 0.5, seg) - seg * 0.5;
	vec2 q = length(p) * vec2(abs(sin(a)), cos(a));
	vec2 tip = vec2(0.0, r);
	vec2 inner = vec2(sin(seg * 0.5), cos(seg * 0.5)) * r * 0.42;
	vec2 e = inner - tip;
	vec2 w = q - tip;
	float s = (e.x * w.y - e.y * w.x);
	float h = clamp(dot(w, e) / dot(e, e), 0.0, 1.0);
	return length(w - e * h) * sign(s);
}

void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float env = smoothstep(-0.45, 0.75, reflect(-wv, wn).y);
	vec3 silver = mix(silver_col, silver_hi_col, 0.3 * env) * (0.86 + 0.16 * env) * (0.97 + 0.05 * n3(rp * vec3(40.0, 900.0, 40.0)));
	vec3 gold = mix(gold_dark_col, mix(gold_col, gold_light_col, 0.45 * env), 0.35 + 0.65 * env);
	vec3 c = silver;
	float metal = 0.42;
	float rough = 0.26;
	float spec = 0.6;
	vec3 emit = vec3(0.0);
	if (!FRONT_FACING) {
		// its padded inside
		c = inside_col;
		metal = 0.0;
		rough = 0.9;
		spec = 0.1;
	} else if (part < 0.5) {
		// the shell: polished silver; a sky-blue enamel band along its edge between fine gold lines; rows of small
		// feathers engraved over the dome above it
		float hgt = u2.x;
		float enam = step(0.004, hgt) * (1.0 - step(0.019, hgt));
		vec3 en = mix(enamel_dark_col, enamel_col, 0.55 + 0.45 * env) * (0.95 + 0.06 * n3(rp * 300.0));
		c = mix(c, en, enam);
		float gl = band(hgt - 0.0215, 0.0011);
		c = mix(c, gold, gl);
		if (hgt > 0.025) {
			float az = u2.y;
			float row = (hgt - 0.025) / 0.017;
			float ri = floor(row);
			float col = az / 6.2832 * 64.0 + 0.5 * mod(ri, 2.0);
			vec2 q = vec2(fract(col) - 0.5, fract(row));
			float sc = length(vec2(q.x * 1.1, q.y - 0.05));
			float line = band(sc - 0.5, 0.035) * step(0.0, q.y);
			line *= 1.0 - smoothstep(0.3, 0.8, fwidth(col) * 3.0);
			line *= 1.0 - smoothstep(0.1, 0.16, hgt);
			c = mix(c, silver_dark_col, line * 0.45);
		}
		if (enam > 0.5) { metal = 0.2; rough = 0.18; spec = 0.7; }
	} else if (part < 1.5) {
		// gold: rims, the temple wings, the ears' cups
		c = gold;
		metal = 0.55;
		rough = 0.24;
		spec = 0.6;
		emit = gold_col * 0.05;
	} else if (part < 2.5) {
		// the horse's face plate: silver, its eyes sky-blue enamel ringed in gold with a glint, a gold star on its brow,
		// a fine line down its nose, the nostrils at the muzzle
		vec2 q = UV;
		float av = abs(q.x);
		vec2 eq = vec2((av - 0.6) / 0.24, (q.y - 0.2) / 0.075);
		float almond = length(vec2(eq.x, eq.y / (1.0 - 0.45 * eq.x * eq.x + 0.001))) - 1.0;
		float eye = inside(almond);
		c = mix(c, mix(enamel_dark_col, enamel_col, 0.4 + 0.6 * env), eye);
		c = mix(c, gold, band(almond, 0.12));
		float glint = inside(length(eq - vec2(-0.25, 0.35)) - 0.22);
		c = mix(c, vec3(1.0), glint * eye * 0.9);
		float st = star(vec2(q.x * 0.034, (q.y - 0.07) * 0.18), 0.011);
		c = mix(c, gold, inside(st));
		float ridge = band(q.x, 0.03) * smoothstep(0.32, 0.4, q.y) * (1.0 - smoothstep(0.8, 0.86, q.y));
		c = mix(c, silver_dark_col, ridge * 0.35);
		vec2 nq = vec2((av - 0.42) / 0.16, (q.y - 0.905) / 0.03);
		c = mix(c, silver_dark_col * 0.6, inside(length(nq) - 1.0) * 0.85);
		if (eye > 0.5) { metal = 0.2; rough = 0.15; spec = 0.75; }
	} else {
		// the ears: silver, their cupped fronts gold
		c = vcol.r > 0.5 ? mix(gold, gold_light_col, 0.2) : silver;
		c *= 0.9 + 0.1 * smoothstep(0.0, 0.3, UV.y);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2)) + (FRONT_FACING ? pow(silver_hi_col, vec3(2.2)) * env * 0.05 : vec3(0.0));
	RIM = 0.15;
	RIM_TINT = 0.5;
}
"""


# ---------------- the material ----------------

# The neck's: the same shader, but it receives no shadows (under the helm's wide brim the sun's shadow broke up into a
# grey grid on it); the shade under her jaw is painted instead (neck_lit), warm and smooth.
static func neck_material(palette := {}) -> ShaderMaterial:
	var params := {"neck_lit": 1.0}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	var head := "shader_type spatial;\nrender_mode diffuse_burley, shadows_disabled;\n"
	return K.material("pegasus_neck", head + _code(), params)


static func material(two_sided: bool, palette := {}) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")
	return K.material("pegasus_head" + ("2" if two_sided else ""), head + _code(), params)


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
uniform float neck_lit = 0.0;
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

// A few pale freckles across her nose (the whimsy): sparse, soft, each its own size.
float freck_mask(vec2 f) {
	float ax = abs(f.x);
	float band_y = f.y + 0.016 - 0.12 * (ax - 0.03);
	float m = exp(-pow(band_y / 0.009, 2.0)) * (1.0 - smoothstep(0.032, 0.05, ax));
	m *= 1.0 - smoothstep(0.004, 0.012, abs(ax - 0.0) - 0.0) * 0.0;
	m *= 1.0 - 0.95 * smoothstep(EYE.y - 0.011, EYE.y - 0.006, f.y);
	return 0.34 * m;
}

float freckles(vec2 p) {
	const float S = 0.0044;
	vec2 cell = floor(p / S);
	float best = 0.0;
	float fw = max(fwidth(p.x) + fwidth(p.y), 1e-5);
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 c = cell + vec2(float(i), float(j));
			vec2 cen = (c + 0.5 + (vec2(h3(vec3(c, 1.1)), h3(vec3(c, 2.3))) - 0.5) * 0.85) * S;
			if (h3(vec3(c, 3.7)) > freck_mask(cen)) { continue; }
			float r = mix(0.00045, 0.0009, h3(vec3(c, 5.9)));
			float d = length(p - cen);
			best = max(best, (1.0 - smoothstep(r - fw * 0.8 - 0.0002, r + fw * 0.8 + 0.0002, d)) * mix(0.5, 1.0, h3(vec3(c, 7.7))));
		}
	}
	return best;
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
	float arch = 0.0036 * exp(-pw((bt - 0.45) / 0.75, 2.0)) - 0.0012 * smoothstep(0.7, 1.1, bt) + 0.0008 * bt;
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
	float fd = freckles(f) * (1.0 - e.a);
	c = mix(c, c * freckle_col * 1.25, fd * 0.3);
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
		// her skin: warm pale, a soft warm fill on the side away from the sun
		float nk = 1.0 - smoothstep(1.955, 1.995, rp.y);
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		back = mix(vec3(0.63, 0.55, 0.5), skin_col * vec3(0.55, 0.22, 0.16) * 0.4, nk);
		if (neck_lit > 0.5) {
			// (the shade under her jaw and the helm, painted: warm, deepest just under the jaw, easing down the neck)
			float sh = smoothstep(1.9, 1.985, rp.y);
			c = mix(c, c * vec3(0.8, 0.68, 0.64), 0.35 + 0.45 * sh);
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
		// (a faint warm glow at her face's silhouette; the neck drawn exactly as her body draws the skin it overlaps)
		c = mix(c, c * vec3(1.06, 1.0, 0.9) + vec3(0.03, 0.02, 0.0), fres * 0.35 * (1.0 - nk));
		rough = mix(rough, 0.55, nk);
		spec = mix(spec, 0.4, nk);
		rim = 0.15 * (1.0 - nk);
	} else {
		// glossy silver-white hair: fine strands along each lock, each lock its own tone, a cool sheen across it; pale
		// sky blue coming up through the mane toward its ends
		float seed = vcol.r;
		bool cap = vcol.a < 0.5;
		bool shingle = vcol.a > 0.5 && vcol.a < 0.7;
		bool fall = part > 1.5;
		vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		vec3 hc;
		float shine = 0.0;
		// (how far into the pale sky-blue ends: the framing locks by height, the mane along it)
		bool mane = part > 2.5;
		float tk = mane ? smoothstep(0.45, 1.0, UV2.x) : (fall ? smoothstep(1.86, 1.74, rp.y) * 0.5 : 0.0);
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
		}
		// the pale sky blue toward the ends, brighter in the sheen
		hc = mix(hc, hair_gold_col * 0.92, tk * 0.5);
		vec3 sheen = mix(hair_light_col, hair_light_col * vec3(1.0, 0.92, 0.75), tk);
		hc += sheen * shine * 0.55;
		c = min(hc, vec3(0.94, 0.95, 0.97));
		// (the gloss is the strands' sheen above: the plain specular kept low and broad, or the sun made a white spot)
		rough = cap ? 0.5 : 0.44;
		spec = cap ? 0.16 : 0.24;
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
