# Autumn's head (her character is scripts/tall/season_autumn.gd: Autumn of the Four Seasons, a harvest angel in layered
# russet, amber and cream, a short hooded cape, wings of autumn leaves, a crown of maple and oak leaves with acorns).
# Started from a copy of glass_saint_head.gd (the cleanest women's head: one smooth hairline curve shared by mesh and
# shader, the neck that takes no shadows), with a face, hair and colouring of her own, every piece skinned by
# tall_kit.gd's Bag. Model space at rest: KayKit units, +Z her front, +X her left.
#
# The face (warm and motherly, a harvest-time smile): warm fair skin with a sun-kissed flush and a dusting of cinnamon
# freckles; warm amber-brown eyes with a honey ring round the pupil, smiling a little (the lower lids lifted),
# copper-bronze lids; softly arched russet brows; a refined nose; brick-rose lips in a wide, warm closed smile; a soft
# rounded U chin (jaw_sculpt.gd).
# The hair: deep auburn-copper from a centre parting, drawn softly back over her ears (ONE smooth shell over her head,
# its strands flowing back from the parting drawn by the shader, as the Saint's) and gathered behind her left ear into
# one thick loose braid falling over her left shoulder onto her chest, tied with a twist of russet ribbon, an oak leaf
# and an acorn. Whimsy: a little red maple leaf has caught in her hair over her
# right ear.
# LEAF_CODE (GLSL: the shapes, veins and colours of maple, oak and long leaves) is shared with season_autumn.gd.
#
#   add(sk, role, palette)  face, neck, hair, braid on the skeleton (palette overrides PALETTE keys)
#   hull()                  head and hair points above y 1.97 in head-bone space (crowns fit to it)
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
	"skin": "#f4d3bc",
	"hair": "#b0542a", "hair_dark": "#4e1a0c", "hair_light": "#ffc48a", "hair_gold": "#dc8a44",
	"eyes": "#8a5a24", "eyes_ring": "#33200c", "amber": "#e6ae46",
	"brows": "#6a2a12", "lashes": "#22100a", "lids": "#b86a4a",
	"lips": "#c86458", "lips_dark": "#8a3430", "blush": "#ea927a",
	"freckle": "#b25a32",
	"ribbon": "#8e2a1a", "acorn": "#a8722e", "acorn_cap": "#5e3e1e",
	"leaf_gold": "#f2c230", "leaf_orange": "#ee8420", "leaf_red": "#d23a1a", "leaf_crimson": "#94181a",
	"leaf_brown": "#6a2a12", "leaf_green": "#a8a832",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_HAIR := 1.0      # the under-layer over her head (design space, grown)
const P_FALL := 2.0      # the braid (model space, not grown)
const P_LEAF := 3.0      # a leaf: COLOR (warmth 0 gold .. 1 crimson, seed, kind / 2, aspect); UV (across -1..1, along 0..1)
const P_TIE := 4.0       # the braid's ribbon (COLOR.a 1) and acorn (COLOR.a 0.5 the nut, 0.25 its cap)

const EYE := Vector2(0.0398, 0.0056)    # an eye's middle from DC (x out from the nose)
const EYE_W := 0.0254                    # an eye's half width (large)
const PART_X := 0.0                      # her centre parting
const NOSE_Y := -0.0304
const MOUTH_Y := -0.0575
const MOUTH_W := 0.0236
const SMILE := 0.0054
# The strands over her head flow back from the parting toward a point low behind each ear (the gather): each half of
# the head its own (mirrored), so the two meet along the parting.
const GATHER := Vector3(0.62, -0.42, -0.66)
const CHIN_Y := -0.1035
const CHIN_TIP := 0.6
const CHIN_FILL := 0.2
const CHIN_LO := -0.1105

# The hairline: its height (from DC) by the SIGNED angle round the head (0 the front, + her left, - her right, +-PI the
# back), one smooth curve through every row (K.curve, the same sum in the shader's `hairline`). A soft rounded arch
# over her forehead from the centre parting, curving down over her temples (the hair drawn back over her ears), low at
# the nape. A row past each end of +-PI keeps the curve smooth across the back.
const HAIRLINE := [[-4.08, -0.088], [-3.1416, -0.094], [-2.2, -0.09], [-1.7, -0.08], [-1.45, -0.062], [-1.25, -0.018],
		[-1.05, 0.026], [-0.85, 0.051], [-0.6, 0.067], [-0.3, 0.075], [0.0, 0.0775], [0.3, 0.075],
		[0.6, 0.067], [0.85, 0.051], [1.05, 0.026], [1.25, -0.018], [1.45, -0.062], [1.7, -0.08], [2.2, -0.09],
		[3.1416, -0.094], [4.08, -0.088]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var _r := role
	var one := material(false, palette)
	var two := material(true, palette)
	K.put(sk, "AutumnHead_Skin", _skin_mesh(), one)
	K.put(sk, "AutumnHead_Neck", _neck_mesh(), material(false, palette, true))
	K.put(sk, "AutumnHead_Hair", _hair_mesh(), one)
	K.put(sk, "AutumnHead_Braid", _fall_mesh(), two)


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
	# the jaw: from high, full cheekbones, tapering a little faster below them (the heart) into the soft chin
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
		z += 0.0030 * g2(ax - 0.046, y + 0.027, 0.019, 0.015)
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
	var vol := 0.007 + 0.008 * smoothstep(-0.3, 0.9, d.y)
	vol += 0.006 * smoothstep(0.35, 0.95, d.y) * smoothstep(-0.6, 0.2, d.z)
	vol += 0.0105 * smoothstep(0.35, 0.95, absf(d.x)) * smoothstep(-0.7, 0.1, d.y) * smoothstep(0.95, 0.35, d.y)
	# (a touch fuller over the temples, so it never sits skin-tight beside her brow)
	vol += 0.0045 * smoothstep(0.3, 0.75, absf(d.x)) * smoothstep(-0.15, 0.35, d.z) * smoothstep(-0.35, 0.15, d.y) * smoothstep(0.75, 0.35, d.y)
	# (fuller low behind her left ear, where it gathers into the braid)
	vol += 0.007 * exp(-(d - GATHER.normalized()).length_squared() / 0.12)
	vol += 0.004 * smoothstep(0.2, -0.6, d.z) * smoothstep(-0.8, 0.0, d.y)
	# (a soft groove along the parting, the hair rising away from it either side)
	vol -= 0.0035 * _on_part(d)
	# (swept back over her ears, the hair keeps a soft roll right down to its edge at the sides: her face is framed
	# by it, not by the line of her cheek)
	# (behind the ears it tucks in under itself, so no lip runs back to the nape)
	var edge_keep := maxf(lerpf(0.15, 0.42, smoothstep(0.5, 0.9, absf(d.x)) * smoothstep(-0.5, 0.0, d.z)), 0.32 * smoothstep(0.3, 0.7, absf(d.x)) * smoothstep(-0.2, 0.3, d.z))
	vol *= lerpf(edge_keep, 1.0, smoothstep(line, line + 0.03, p.y))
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
		for j in 36:
			var a := TAU * j / 36.0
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
	_cap(b, 22, 112)
	_grow(b, 0)
	_cache["hair"] = _renormal(b.commit())
	return _cache["hair"]


# The parting's line, f 0 (at the front hairline) .. 1 (back over the crown), as a direction from DC.
static func _part_dir(f: float) -> Vector3:
	var a := Vector3(PART_X / DR.x, 0.5, 0.86).normalized()
	var c := Vector3(0.0, 0.95, -0.3).normalized()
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


# Keep a point of the long hair at least `clr` out from her torso (bust, shoulders, back).
static func _clear(p: Vector3, clr: float, onto := false) -> Vector3:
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
	if onto or pr.length() < sr.length():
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


# ---------------- the braid and the leaf in her hair (model space, not grown) ----------------

# How far the braid's middle keeps out from her torso: over her cape (season_autumn.gd's capelet stands about 2-3 cm off
# her, and its border roll), plus the braid's own half thickness.
const BRAID_CLEAR := 0.056
const BRAID_K := 1.32           # the braid's lobes, larger than the Rogue's (thick and loose)
const TIE_T := 0.84             # where along it the ribbon ties it off


# Head to chest down the braid (its root on her head, behind her ear; over the shoulder it lies on her chest).
static func _braid_w(p: Vector3) -> Dictionary:
	var h := smoothstep(1.9, 2.0, p.y)
	if h >= 1.0:
		return {"head": 1.0}
	if h <= 0.0:
		return {"chest": 1.0}
	return {"head": h, "chest": 1.0 - h}


# The braid's middle: out of the gathered hair low behind her left ear, round the side of her neck, over her left
# shoulder (outside her cape) and down the outer side of her bust (just inside where a shoulder strap would run, not
# across the breast), lying on her below the cape, ending a little above her waist.
static func _braid_path() -> Array:
	if _cache.has("braid_path"):
		return _cache["braid_path"]
	var g := GATHER.normalized()
	var root := grow(_over(g, -0.02))
	var guide := [root, Vector3(0.1, 1.99, -0.062), Vector3(0.122, 1.935, -0.02), Vector3(0.136, 1.885, 0.035),
			Vector3(0.142, 1.83, 0.092), Vector3(0.149, 1.77, 0.13), Vector3(0.154, 1.7, 0.15), Vector3(0.156, 1.63, 0.155),
			Vector3(0.154, 1.56, 0.15), Vector3(0.15, 1.5, 0.14)]
	var path := K.spline(guide, 44)
	for it in 4:
		for i in path.size():
			var p: Vector3 = path[i]
			var t := float(i) / (path.size() - 1)
			if t < 0.04:
				continue
			# (clear of her torso and cape, and of her neck and the hair over her head)
			# (over the cape it stands off it; below the cape it lies on her bodice)
			var clr := lerpf(0.022, BRAID_CLEAR, smoothstep(1.66, 1.74, p.y))
			p = _clear(p, clr * smoothstep(1.95, 1.88, p.y) + 0.035 * (1.0 - smoothstep(1.95, 1.88, p.y)), p.y < 1.7)
			if p.y < 2.0 and p.y > 1.86:
				var v := Vector2(p.x, p.z - F.neck_zc(p.y))
				var need := K.curve(NECK, p.y) + 0.026
				if v.length() < need:
					v = v.normalized() * need
					p = Vector3(v.x, p.y, v.y + F.neck_zc(p.y))
			p = _off_head(p, lerpf(-0.004, 0.016, smoothstep(0.0, 0.15, t)))
			path[i] = p
		_smooth_path(path, 2)
	_cache["braid_path"] = path
	return path


static func _fall_mesh() -> ArrayMesh:
	if _cache.has("fall"):
		return _cache["fall"]
	var path := _braid_path()
	var n := path.size()
	var fr: Array = K.frames(path, Vector3(0.7, 0.0, 1.0).normalized())
	var b := K.Bag.new()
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
	b.paint(Color(0.15, 0, 0, 1.0), P_FALL)
	b.round_tube(core, Vector3(0.7, 0.0, 1.0).normalized(), 6, func(t: float) -> float: return lerpf(0.0095, 0.0068, t), true)
	# the plait: three strands crossing over the middle in turn. Each crossing is a flattened, tapered segment, left and
	# right by turns, lying slantwise down and in toward the middle: full where it comes round the outside, narrowing
	# as it tucks under the next, its sides wrapped back round the braid and its ends sinking under its neighbours (they
	# overlap by more than half). The shader draws strand lines along each (its blob poles lie along it).
	var pitch := 0.0125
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
		k *= lerpf(1.0, 0.6, smoothstep(0.3, TIE_T, t))
		var c := c0 + sd * sg * 0.005 * k + up * 0.0026 * k
		var ax := (tg * 0.7 - sd * sg * 0.71).normalized()
		var across := up.cross(ax).normalized()
		var nrm := ax.cross(across).normalized()
		if nrm.dot(up) < 0.0:
			nrm = -nrm
		var la := 0.0172 * k
		var lb := 0.0088 * k
		var ln := 0.0054 * k
		b.group()
		b.paint(Color([0.2, 0.45, 0.6][m % 3], 0, 0, 1.0), P_FALL)
		b.blob(c, 5, 8, func(q: Vector3) -> Vector3:
			var w := 1.0 - 0.34 * q.y
			var lift := q.z * ln * (1.0 - 0.25 * q.y) - 0.0034 * k * q.y * q.y - 0.0028 * k * q.x * q.x * w * w
			return ax * q.y * la + across * q.x * lb * w + nrm * lift)
		at += pitch
		m += 1
	# the root: one soft round bundle where the hair gathers behind her ear, filling the plait's top
	var rootp := []
	for i in n:
		if float(i) / (n - 1) > 0.12:
			break
		rootp.append(path[i])
	b.group()
	b.paint(Color(0.55, 0, 0, 1.0), P_FALL)
	b.round_tube(rootp, Vector3(0.7, 0.0, 1.0).normalized(), 10, func(t: float) -> float: return lerpf(0.021, 0.0135, t), true)
	_nape_roll(b)
	# the end below the tie: a loose brush of hair spreading a little, curling at the tips
	var i0 := int(TIE_T * (n - 1))
	var e0: Vector3 = path[i0]
	var dn: Vector3 = ((path[n - 1] as Vector3) - (path[i0 - 2] as Vector3)).normalized()
	# (one soft tapering body, a few locks round it parting a little toward the tips, all curling the same way)
	var body := K.spline([e0 - dn * 0.006, e0 + dn * 0.02, e0 + dn * 0.042 + (fr[i0][0] as Vector3) * 0.003], 8)
	b.group()
	b.paint(Color(0.34, 0, 0, 1.0), P_FALL)
	b.round_tube(body, Vector3(0.7, 0.0, 1.0).normalized(), 8, func(t: float) -> float: return 0.0112 * (1.0 - 0.8 * pow(t, 1.2)), true)
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		var off: Vector3 = (fr[i0][0] as Vector3) * cos(a) + (fr[i0][1] as Vector3) * sin(a) * 0.5
		var curl := (fr[i0][0] as Vector3) * 0.005
		var ln := 0.036 + 0.01 * K.hash1(k * 2.7 + 0.4)
		var tuft := K.spline([e0 + off * 0.003, e0 + dn * ln * 0.45 + off * 0.0052, e0 + dn * ln * 0.8 + off * 0.0058 + curl,
				e0 + dn * ln + off * 0.0045 + curl * 1.6], 8)
		b.group()
		b.paint(Color(0.3 + 0.08 * k, 0, 0, 1.0), P_FALL)
		b.round_tube(tuft, Vector3(0.7, 0.0, 1.0).normalized(), 6, func(t: float) -> float: return 0.0064 * (1.0 - 0.85 * pow(t, 1.1)), true)
	_braid_tie(b, path, fr)
	_hair_leaf(b)
	_cache["fall"] = _renormal(b.commit())
	return _cache["fall"]


# The low roll at her nape: the hair at the back of her head is twisted into a soft roll lying along the shell's lower
# edge (covering it: no cut line), from behind her right ear round the back, growing fuller toward the knot low behind
# her left ear that the braid comes out of. Its strands run along it (the shader, as the braid's core).
static func _nape_edge(ph: float) -> float:
	var dir := Vector3(sin(ph), 0.0, cos(ph))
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


static func _nape_roll(b) -> void:
	b.use(["head"])
	var g := GATHER.normalized()
	var ph_g := atan2(g.x, g.z) - TAU          # (her left, the long way round through her back)
	var e_g := asin(g.y)
	var ph0 := -1.55
	var cnt := 30
	var radius := func(t: float) -> float:
		return (0.0065 + 0.0125 * smoothstep(0.0, 1.0, t)) * sqrt(smoothstep(0.0, 0.14, t))
	var path := []
	for i in cnt + 1:
		var t := float(i) / cnt
		var ph := lerpf(ph0, ph_g, t)
		var e := lerpf(_nape_edge(ph) + 0.035, e_g, smoothstep(0.7, 1.0, t))
		var d := Vector3(sin(ph) * cos(e), sin(e), cos(ph) * cos(e))
		path.append(grow(_over(d, float(radius.call(t)) * 0.55)))
	_smooth_path(path, 2)
	b.group()
	b.paint(Color(0.38, 0, 0, 1.0), P_FALL)
	b.round_tube(path, Vector3.UP, 10, radius, true)
	# (and on her left, the short sweep from behind her ear back into the knot)
	var lp := []
	var lc := 12
	var lr := func(t: float) -> float:
		return (0.0075 + 0.0095 * smoothstep(0.0, 1.0, t)) * sqrt(smoothstep(0.0, 0.2, t))
	for i in lc + 1:
		var t := float(i) / lc
		var ph := lerpf(1.52, ph_g + TAU, t)
		var e := lerpf(_nape_edge(ph) + 0.035, e_g, smoothstep(0.55, 1.0, t))
		var d := Vector3(sin(ph) * cos(e), sin(e), cos(ph) * cos(e))
		lp.append(grow(_over(d, float(lr.call(t)) * 0.55)))
	_smooth_path(lp, 2)
	b.group()
	b.paint(Color(0.44, 0, 0, 1.0), P_FALL)
	b.round_tube(lp, Vector3.UP, 8, lr, true)
	# the knot itself: a soft flattened bun where the roll turns into the braid
	var kc := grow(_over(g, 0.006))
	var kx := Vector3.UP.cross(g).normalized()
	var ky := g.cross(kx).normalized()
	b.group()
	b.paint(Color(0.5, 0, 0, 1.0), P_FALL)
	b.blob(kc, 6, 10, func(q: Vector3) -> Vector3:
		return kx * q.x * 0.024 + ky * q.y * 0.021 + g * (q.z * 0.012 - 0.004 * (q.x * q.x + q.y * q.y)))
	b.use(_braid_w)


# A flat leaf (P_LEAF) as a gently curved card: `c` its middle, `along` toward its tip, `nrm` its face; kind 0 maple,
# 1 oak, 2 long; `cup` how much it curls (its sides lift toward its face).
static func leaf(b, c: Vector3, along: Vector3, nrm: Vector3, len: float, aspect: float, kind: int, warm: float, seed: float,
		cup := 0.1, curl := 0.06) -> void:
	var ay := along.normalized()
	var ax := nrm.cross(ay).normalized()
	var az := ay.cross(ax).normalized()
	var hw := len * aspect
	var rows := []
	var uvs := []
	b.group()
	b.paint(Color(warm, seed, kind * 0.5, aspect), P_LEAF)
	for i in 5:
		var u := float(i) / 4.0
		var row := []
		var ur := []
		for j in 5:
			var v := -1.0 + 2.0 * j / 4.0
			var lift := cup * hw * v * v + curl * len * (u - 0.5) * (u - 0.5) * 2.0
			row.append(c + ay * len * (u - 0.5) + ax * hw * v + az * lift)
			ur.append(Vector2(v, u))
		rows.append(row)
		uvs.append(ur)
	b.grid(rows, func(_p: Vector3) -> Vector3: return az, false, uvs)


# The tie: a twist of russet ribbon round the braid with two short tails, an oak leaf tucked under it and an acorn
# hanging from it on a short stalk.
static func _braid_tie(b, path: Array, fr: Array) -> void:
	var n := path.size()
	var i0 := int(TIE_T * (n - 1))
	var c: Vector3 = path[i0]
	var tg: Vector3 = ((path[i0 + 1] as Vector3) - (path[i0 - 1] as Vector3)).normalized()
	var sd: Vector3 = fr[i0][0]
	var up: Vector3 = fr[i0][1]
	b.use(["chest"])
	b.paint(Color(1, 1, 1, 1), P_TIE)
	for k in 2:
		var rr := 0.0118 - 0.0012 * k
		var ring := []
		for j in 17:
			var a := TAU * j / 16.0
			ring.append(c - tg * (0.004 - 0.008 * k) + (sd * cos(a) + up * sin(a)) * rr)
		b.group()
		b.round_tube(ring, tg, 5, func(_t: float) -> float: return 0.0032, false)
	# the ribbon's two tails, fluttering down over the braid's end
	var out := Vector3(c.x, 0.0, c.z).normalized()
	for s: float in [-1.0, 1.0]:
		var pts := [c + up * 0.011 + sd * s * 0.003, c + up * 0.0135 + sd * s * 0.008 + tg * 0.014,
				c + up * 0.0135 + sd * s * (0.009 + 0.003 * s) + tg * 0.028, c + up * 0.0125 + sd * s * (0.006 + 0.004 * s) + tg * (0.04 - 0.006 * s)]
		var path2 := K.spline(pts, 10)
		var pc := path2.size()
		b.group()
		b.sweep(path2, up, 4, func(i: int, j: int) -> Vector2:
			var t := float(i) / (pc - 1)
			var w := 0.0072 * (1.0 - 0.35 * t)
			var an := TAU * j / 4.0 + PI * 0.25
			return Vector2(cos(an) * w, sin(an) * 0.0009 + 0.0012 * sin(t * 6.0 + s)), true)
	# the oak leaf, tucked under the ribbon on its outer face, pointing up and out
	var lc := c + up * 0.016 - tg * 0.018 + sd * 0.006
	leaf(b, lc, (-tg + sd * 0.35).normalized(), up, 0.05, 0.38, 1, 0.35, 0.37, 0.14, 0.05)
	# the acorn: a glossy nut in a scaly cap, on a short stalk from the ribbon
	var ac := c + up * 0.012 + sd * -0.012 + tg * 0.026
	var adir := (tg + up * 0.2).normalized()
	b.paint(Color(1, 1, 1, 0.25), P_TIE)
	b.group()
	b.round_tube([c + up * 0.012 - sd * 0.006, ac - adir * 0.004], adir, 4, func(_t: float) -> float: return 0.0011, true)
	b.group()
	b.blob(ac, 5, 9, func(d: Vector3) -> Vector3:
		var q := Vector3(d.x, d.y, d.z)
		return _frame_to(q * Vector3(0.0068, 0.0042, 0.0068) + Vector3(0, 0.0012, 0) * maxf(d.y, 0.0), adir))
	b.paint(Color(1, 1, 1, 0.5), P_TIE)
	b.group()
	b.blob(ac + adir * 0.0048, 6, 9, func(d: Vector3) -> Vector3:
		var r := 0.0058 * sqrt(maxf(1.0 - pow(maxf(-d.y, 0.0), 2.2), 0.0)) + 0.0002
		var y := -0.0095 * maxf(-d.y, 0.0) - 0.0012 * maxf(d.y, 0.0)
		var h := Vector2(d.x, d.z)
		h = h.normalized() * r if h.length() > 1e-5 else Vector2.ZERO
		return _frame_to(Vector3(h.x, y + 0.002 * maxf(d.y, 0.0), h.y), adir))
	b.use(_braid_w)


# q in a frame whose +y is `dir` (any turn about it).
static func _frame_to(q: Vector3, dir: Vector3) -> Vector3:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	return x * q.x + y * q.y + z * q.z


# The little red maple leaf caught in her hair over her right temple, lying on the hair, a little askew.
static func _hair_leaf(b) -> void:
	b.use(["head"])
	var d := Vector3(-0.84, 0.16, 0.26).normalized()
	var c := grow(_over(d, 0.0045))
	var nrm := (grow(_over(d, 0.02)) - c).normalized()
	var up := (Vector3(0.25, 1.0, -0.15) - nrm * Vector3(0.25, 1.0, -0.15).dot(nrm)).normalized()
	leaf(b, c, up, nrm, 0.056, 0.46, 0, 0.72, 0.61, -0.05, 0.08)
	# (its stalk tucked into the hair: the card's lower end pressed in a touch by the curl)
	b.use(_braid_w)


# A few passes of neighbour averaging along a path (its two ends stay put).
static func _smooth_path(path: Array, passes: int) -> void:
	for k in passes:
		var src := path.duplicate()
		for i in range(1, path.size() - 1):
			path[i] = (src[i - 1] as Vector3) * 0.25 + (src[i] as Vector3) * 0.5 + (src[i + 1] as Vector3) * 0.25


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
	return K.material("autumn_head" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + _code(), params)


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
			.replace("$HL_A", ", ".join(ha)).replace("$HL_Y", ", ".join(hy)).replace("$GATHER", _v3(GATHER.normalized())) \
			.replace("$LEAF", LEAF_CODE)
	_cache["code"] = code
	return code


# Autumn leaves, for any shader with the PALETTE's leaf_* colours as uniforms (her wings, her crown, the leaves on her
# braid and in her hair). A leaf's card: UV.x across (-1..1 at the card's sides), UV.y along (0 the stalk's end, 1 the
# tip); `aspect` the card's half width over its length, so (UV.x * aspect, UV.y) is square. kind 0 maple (five pointed,
# toothed lobes on a slim stalk), 1 oak (rounded lobes), 2 long (a slim toothed blade, beech-like). `warm` 0 gold ..
# 1 crimson, `seed` 0..1 its own. autumn_leaf() returns 1 inside the leaf, 0 outside (discard there), and writes its
# colour (as seen) and how much of it is vein. An integer hash (no sin hash).
const LEAF_CODE := """
uvec3 lf_pcg(uvec3 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return v;
}
vec3 lf_h3(int a, int b, int c) { return vec3(lf_pcg(uvec3(ivec3(a, b, c)))) / 4294967295.0; }
float lf_seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }

vec3 leaf_ramp(float w) {
	w = clamp(w, 0.0, 1.0);
	vec3 c = mix(leaf_gold_col, leaf_orange_col, smoothstep(0.0, 0.36, w));
	c = mix(c, leaf_red_col, smoothstep(0.32, 0.7, w));
	return mix(c, leaf_crimson_col, smoothstep(0.68, 1.0, w));
}

// The outline's signed distance (leaf units, < 0 inside) and the nearest vein.
float leaf_shape(vec2 x, int kind, float aspect, float seed, out float vein) {
	float d;
	if (kind == 0) {
		vec2 c = vec2(0.0, 0.42);
		vec2 q = x - c;
		float r = length(q);
		float a = atan(q.x, q.y);
		float aa = abs(a);
		float R = 0.17;
		R = max(R, 0.58 * pow(max(cos(a * 1.75), 0.0), 2.2));
		R = max(R, 0.48 * pow(max(cos((aa - 0.98) * 1.75), 0.0), 2.2));
		R = max(R, 0.3 * pow(max(cos((aa - 1.98) * 2.1), 0.0), 2.2));
		// (teeth along the lobes)
		R *= 1.0 - 0.075 * abs(fract(a * 5.2 + seed * 3.0) * 2.0 - 1.0) * smoothstep(0.2, 0.32, R);
		d = r - R;
		d = min(d, lf_seg(x, vec2(0.0, 0.0), c) - 0.014);
		vein = abs(x.x) + 1.0 - step(x.y, 0.98);
		for (int i = -2; i <= 2; i++) {
			if (i == 0) { continue; }
			float ang = sign(float(i)) * (abs(i) > 1 ? 1.98 : 0.98);
			float len = abs(i) > 1 ? 0.27 : 0.44;
			vein = min(vein, lf_seg(q, vec2(0.0), vec2(sin(ang), cos(ang)) * len));
		}
		vein = min(vein, lf_seg(q, vec2(0.0), vec2(0.0, 0.55)));
	} else if (kind == 1) {
		float y = clamp((x.y - 0.08) / 0.92, 0.0, 1.0);
		float w = 0.33 * pow(sin(3.14159 * pow(y, 0.9)), 0.7) * (0.62 + 0.38 * pow(abs(cos(3.14159 * y * 4.0 + 0.2)), 0.55));
		w = min(w, aspect * 0.97);
		d = abs(x.x) - w;
		if (x.y < 0.08 || x.y > 1.0) { d = max(d, 0.02); }
		d = min(d, lf_seg(x, vec2(0.0, 0.0), vec2(0.0, 0.1)) - 0.012);
		vein = abs(x.x);
		for (int k = 1; k <= 4; k++) {
			float yk = 0.08 + 0.92 * (float(k) - 0.05) / 4.0;
			vein = min(vein, lf_seg(vec2(abs(x.x), x.y), vec2(0.0, yk - 0.07), vec2(0.26, yk + 0.02)));
		}
	} else {
		float y = clamp(x.y, 0.0, 1.0);
		float w = aspect * 0.97 * pow(sin(3.14159 * pow(y, 0.82)), 0.8);
		w *= 1.0 - 0.07 * abs(fract(y * 15.0 + seed) * 2.0 - 1.0) * smoothstep(0.05, 0.2, y);
		d = abs(x.x) - w;
		if (x.y < 0.0 || x.y > 1.0) { d = max(d, 0.02); }
		vein = abs(x.x);
		float sv = abs(fract((x.y - abs(x.x) * 1.2) * 9.0) - 0.5) / 9.0;
		vein = min(vein, sv * 1.4 + 0.004);
	}
	return d;
}

float autumn_leaf(vec2 uv, float aspect, int kind, float warm, float seed, out vec3 col, out float veink) {
	vec2 x = vec2(uv.x * aspect, uv.y);
	float vein;
	float d = leaf_shape(x, kind, aspect, seed, vein);
	int si = int(floor(seed * 4096.0));
	vec3 h = lf_h3(si, kind, 31);
	// warmer toward its tips and edges, a paler heart by the stalk; a few in two tones
	float rr = kind == 0 ? length(x - vec2(0.0, 0.42)) / 0.55 : max(abs(x.x) / max(aspect, 0.05), abs(x.y - 0.5) * 2.0);
	float w = warm + 0.12 * (h.x - 0.5) + mix(0.06, 0.32, h.y) * (smoothstep(0.15, 1.0, rr) - 0.4);
	col = leaf_ramp(w);
	col = mix(col, leaf_green_col, (1.0 - smoothstep(0.0, 0.35, rr)) * step(0.82, h.z) * 0.45 * (1.0 - warm));
	// browned, crinkled edges; a speck or two
	col = mix(col, leaf_brown_col, smoothstep(-0.03, 0.0, d) * 0.5);
	vec2 sp = x * 9.0 + h.xy * 7.0;
	vec3 hs = lf_h3(int(floor(sp.x)) + si, int(floor(sp.y)), 77);
	col = mix(col, leaf_brown_col * 0.7, step(0.93, hs.x) * (1.0 - smoothstep(0.05, 0.14, length(fract(sp) - 0.5 - (hs.yz - 0.5) * 0.4))) * 0.7);
	// the veins: paler than the blade, fading out toward the edges
	float fw = max(fwidth(vein), 1e-4);
	veink = (1.0 - smoothstep(0.006, 0.006 + fw * 1.5, vein)) * (0.55 + 0.45 * (1.0 - smoothstep(0.3, 1.0, rr)));
	col = mix(col, mix(col, leaf_gold_col * 1.1, 0.55), veink * 0.6);
	return d < 0.0 ? 1.0 : 0.0;
}
"""


const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 amber_col; uniform vec3 brows_col; uniform vec3 lashes_col;
uniform vec3 lids_col; uniform vec3 lips_col; uniform vec3 lips_dark_col; uniform vec3 blush_col;
uniform vec3 hair_gold_col; uniform vec3 freckle_col;
uniform vec3 ribbon_col; uniform vec3 acorn_col; uniform vec3 acorn_cap_col;
uniform vec3 leaf_gold_col; uniform vec3 leaf_orange_col; uniform vec3 leaf_red_col; uniform vec3 leaf_crimson_col;
uniform vec3 leaf_brown_col; uniform vec3 leaf_green_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
const vec3 GATHER = $GATHER;
$LEAF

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
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) - 0.0051 * pw(k, 0.74) * (1.0 + 0.1 * t) + 0.0006 * k; }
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

// A light dusting of freckles over her nose and the tops of her cheeks: sparse, soft, each its own size.
float freck_mask(vec2 f) {
	float ax = abs(f.x);
	float band_y = f.y + 0.016 - 0.12 * (ax - 0.03);
	float m = exp(-pow(band_y / 0.011, 2.0)) * (1.0 - smoothstep(0.066, 0.082, ax));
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
	if (part > 3.5) {
		// the braid's tie: a twist of russet satin ribbon; the acorn (a glossy nut in a scaly cap)
		if (vcol.a > 0.75) {
			c = ribbon_col * (0.82 + 0.3 * pow(1.0 - ndv, 1.5));
			rough = 0.32;
			spec = 0.5;
			back = ribbon_col * 0.3;
		} else if (vcol.a > 0.4) {
			c = acorn_cap_col * (0.72 + 0.45 * n3(rp * 2600.0));
			rough = 0.8;
			spec = 0.2;
		} else {
			c = acorn_col * (0.9 + 0.12 * n3(rp * 900.0));
			rough = 0.26;
			spec = 0.55;
		}
		rim = 0.1;
	} else if (part > 2.5) {
		// a leaf (the one caught in her hair; the oak leaf on her braid)
		vec3 lc;
		float vk;
		float inleaf = autumn_leaf(UV, vcol.a, int(vcol.b * 2.0 + 0.5), vcol.r, vcol.g, lc, vk);
		if (inleaf < 0.5) { discard; }
		c = FRONT_FACING ? lc : lc * 0.82;
		back = lc * 0.45;
		rough = 0.55;
		spec = 0.3;
		rim = 0.1;
	} else if (part < 0.5) {
		// her skin: warm pale, as her body draws it (glass_saint.gd), a soft warm fill on the side away from the sun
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
		// (a faint warm glow at her face's silhouette, the low autumn sun behind her; the neck drawn
		// exactly as her body draws the skin it overlaps)
		c = mix(c, c * vec3(1.06, 1.0, 0.9) + vec3(0.03, 0.02, 0.0), fres * 0.35 * (1.0 - nk));
		rough = mix(rough, 0.55, nk);
		spec = mix(spec, 0.4, nk);
		rim = 0.15 * (1.0 - nk);
	} else {
		// glossy auburn hair: fine strands along each lock, each lock its own tone, a warm sheen across it; lighter
		// strawberry-gold coming up through the lengths toward the ends
		float seed = vcol.r;
		bool cap = vcol.a < 0.5;
		bool shingle = vcol.a > 0.5 && vcol.a < 0.7;
		bool fall = part > 1.5;
		vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		vec3 hc;
		float shine = 0.0;
		// (how far into the golden ends: by height down her front and back)
		float tk = fall ? 0.6 * smoothstep(1.64, 1.46, rp.y) : 0.0;
		if (cap) {
			// the hair over her head: one sleek surface, the strands drawn on it. From the parting they flow away either
			// side along great circles (round the parting's own axis PART_N: over the crown and across the forehead to
			// her right temple on the long side, down to her left ear on the short one); at the back they fall straight
			vec3 nq = unit(q, vec3(0.0, 1.0, 0.0));
			// (drawn back: from the parting toward the gather low behind each ear, each half its own)
			vec3 gn = normalize(vec3((q.x < 0.0 ? -1.0 : 1.0) * GATHER.x, GATHER.y, GATHER.z));
			vec3 ao = unit(PART_A - gn * dot(PART_A, gn), vec3(0.0, 1.0, 0.0));
			vec3 bo = cross(gn, ao);
			float lon = at2(dot(nq, bo), dot(nq, ao));
			float latp = asin(clamp(dot(nq, gn), -1.0, 1.0));
			float wb = smoothstep(-0.5, -0.85, nq.z) * smoothstep(0.25, -0.1, abs(nq.x) - 0.2);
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
			hc = mix(hair_dark_col, hair_col, fall ? 0.45 + 0.35 * expo : 0.55 + 0.45 * expo) * tone;
			hc *= 0.88 + 0.2 * strand;
			if (!fall) { hc *= 0.86 + 0.14 * smoothstep(0.0, 0.22, along); }
			hc *= mix(0.72, 1.0, expo);
			vec3 tn = strand_dir(VERTEX, nv, along);
			shine = (kk(tn, nv, vv, lv, -0.06, 110.0) * 0.75 + kk(tn, nv, vv, lv, 0.1, 26.0) * 0.32) * (0.6 + 0.5 * strand) * expo;
		}
		// the strawberry-gold toward the ends, brighter in the sheen
		hc = mix(hc, hair_gold_col * 0.85, tk * 0.35);
		vec3 sheen = mix(hair_light_col, hair_light_col * vec3(1.0, 0.92, 0.75), tk);
		hc += sheen * shine * 0.55;
		c = min(hc, vec3(0.85, 0.66, 0.55));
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
