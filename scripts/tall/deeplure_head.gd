# The Deep Lure's head (the abyssal siren demon): face, eyes, plum lips over a small mouth of needle teeth, ears, neck,
# and floating kelp / fin-ribbon hair. Built on tall_kit.gd like sara_head.gd, with the same contract and the same
# design space (built at DC, then grown GROW times about PIVOT), so an outfit can swap one head script for the other.
#
# Deep teal-indigo skin, teal through the middle of the face and indigo round its edges; bioluminescent freckle-dots
# across the cheeks, the bridge of the nose and the temples, each pulsing slowly on its own time; a shimmer of
# fine overlapping scales on the temples; large luminous pale-cyan eyes in dark sclera with a winged, finned liner and
# a faint glowing waterline; thin high brows; a small mouth of dark plum lips. Webbed fin ears sweep back. Three faint
# gill lines each side of the neck. The hair is a sleek centre-parted cap of broad blades from which ribbons of kelp
# float out and down as if underwater, deep indigo fading to translucent glowing tips.
#
# The mouth opens (scripts/mouth_rig.gd sets `mouth_open` on the head's OWN skin material): the face shell is split
# along the line between the lips (the upper half part P_SKIN, the lower half P_JAW), and the vertex shader turns the
# lower face, the lower lip's inner lining and the lower teeth about the jaw hinge (ANCHORS "jaw") by JAW_OPEN times the
# openness, each vertex by a soft weight (full at the chin and lower lip, nothing at the mouth's corners, the cheeks and
# the back), so the lips part into an almond over a dark throat and two rows of needle teeth, and no seam opens.
#
#   add(sk, role, palette)  the head, neck, hair and ribbons on the skeleton (palette overrides PALETTE keys)
#   hull()                  head and hair-cap points above y 1.97 in head-bone space (crowns fit to it)
#   tie(s)                  the gathering point of the back ribbons on side s (design space) and its outward direction
#   ANCHORS                 model-space rest points: tie_l/r, ear_l/r (the fin ears' lower roots), crown, nape, brow (the
#                           lure stalk's root at the hairline), temple_l/r (on the hair, for the fin-crests), jaw (the
#                           hinge), mouth (the middle of the lips)
#   NECK                    the neck table (the same as sara_head.gd's: tall_figure.gd's torso is fitted to it)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const JS = preload("res://scripts/tall/jaw_sculpt.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

const MOUTH_ROLES := ["demon"]

# The design space (sara_head.gd's numbers: the same head size and place on the tall body).
const FS := 1.07
const DC := Vector3(0.0, 2.1015, 0.014)
const DR := Vector3(0.112, 0.165, 0.142) * FS
const NECK := [[1.84, 0.083], [1.9, 0.078], [1.918, 0.0665], [1.95, 0.0635], [2.04, 0.063]]
const GROW := 1.05
const PIVOT := Vector3(0.0, 2.4, 0.014)
const HEAD_C := PIVOT + (DC - PIVOT) * GROW
const HEAD_R := DR * GROW


static func grow(p: Vector3) -> Vector3:
	return PIVOT + (p - PIVOT) * GROW


const PALETTE := {
	"skin": "#3f8fab", "skin_deep": "#2d3478", "skin_light": "#9adbe0", "teal": "#2fc4bd",
	"freckle": "#9ffbff", "glow": "#c8fdff",
	"eyes": "#b4f7ff", "eyes_ring": "#1a5c82", "sclera": "#1d3062",
	"lids": "#5a49ad", "lashes": "#0a0a20", "brows": "#1b1f52",
	"lips": "#6e2556", "lips_dark": "#2c0a26", "teeth": "#e4f2f6", "throat": "#10051a",
	"scale_a": "#58e2d4", "scale_b": "#b58cff",
	"fin": "#3d93ad",
	"hair": "#3b3a9e", "hair_dark": "#181352", "hair_light": "#a3c9ff", "hair_tip": "#8ff0f4",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0       # the face and head above the lips' line, the neck
const P_JAW := 1.0        # the shell below the lips' line (turns with the jaw by its weight)
const P_LIP_UP := 2.0     # the upper lip's inner lining (still)
const P_LIP_LO := 3.0     # the lower lip's inner lining (turns with the jaw)
const P_MOUTH := 4.0      # the throat behind the lips (its lower half follows the jaw)
const P_TOOTH_UP := 5.0
const P_TOOTH_LO := 6.0   # (turn with the jaw)
const P_EAR := 7.0
const P_HAIR := 8.0       # the cap
const P_RIBBON := 9.0     # the floating ribbons (drift)

# The face's features, from DC in face units (x = p.x / FS)
const EYE := Vector2(0.0438, 0.004)
const NOSE_Y := -0.031
const MOUTH_Y := -0.0585
const CHIN_Y := -0.099
const CHIN_FILL := 0.16                    # how much fuller the lower face is at the chin (see _head_r)
const CHIN_LO := -0.137                    # the chin's lowest point (design space)
const MW := 0.0155                          # the mouth's half width
const JAW_D := Vector3(0.0, -0.03, -0.012)  # the jaw's hinge from DC (face units): just in front of the ears
const JAW_OPEN := 0.09                      # radians at the widest
const EAR := Vector3(0.104, -0.016, -0.026) # the fin ear's root middle from DC (her left)
const TIE_DIR := Vector3(0.72, 0.28, -0.63) # her left back ribbons' gathering point, from DC
const CAP_BLADES := 8.0                   # the cap's blades per radian round the comb's axis

# The hairline's height (from DC) by the angle round the head (0 the front, PI the back): a high clear forehead (the
# lure springs from its middle), down to the temples, over the fin ears, low at the nape.
const HAIRLINE := [[0.0, 0.088], [0.35, 0.083], [0.7, 0.068], [1.0, 0.046], [1.2, 0.028], [1.38, 0.014], [1.52, 0.016],
		[1.7, 0.03], [1.95, 0.022], [2.25, -0.03], [2.7, -0.07], [3.1416, -0.082]]

const ANCHORS := {
	"tie_l": PIVOT + (Vector3(0.1132, 2.1586, -0.105) - PIVOT) * GROW,
	"tie_r": PIVOT + (Vector3(-0.1132, 2.1586, -0.105) - PIVOT) * GROW,
	"ear_l": PIVOT + (Vector3(0.1112, 2.0667, -0.0218) - PIVOT) * GROW,
	"ear_r": PIVOT + (Vector3(-0.1112, 2.0667, -0.0218) - PIVOT) * GROW,
	"crown": PIVOT + (Vector3(0.0, 2.3052, 0.0053) - PIVOT) * GROW,
	"nape": PIVOT + (Vector3(0.0, 2.0139, -0.0404) - PIVOT) * GROW,
	"brow": PIVOT + (Vector3(0.0, 2.2001, 0.1371) - PIVOT) * GROW,
	"temple_l": PIVOT + (Vector3(0.1078, 2.1706, 0.0791) - PIVOT) * GROW,
	"temple_r": PIVOT + (Vector3(-0.1078, 2.1706, 0.0791) - PIVOT) * GROW,
	"jaw": PIVOT + (DC + JAW_D * FS - PIVOT) * GROW,
	"mouth": PIVOT + (Vector3(0.0, 2.0389, 0.1477) - PIVOT) * GROW,
}

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var one := material(false, palette)
	var skin := K.put(sk, "DeepLureHead_Skin", _skin_mesh(), one)
	if role in MOUTH_ROLES:
		# the mouth opens and closes standing about (scripts/mouth_rig.gd sets `mouth_open`): the head's own copy of the
		# material (a new one with every value copied over: duplicate() lost the colours)
		var own := ShaderMaterial.new()
		own.shader = one.shader
		for u in one.shader.get_shader_uniform_list():
			var nm: String = u["name"]
			own.set_shader_parameter(nm, one.get_shader_parameter(nm))
		skin.material_override = own
		MouthRig.mouth_material(sk, own)
	K.put(sk, "DeepLureHead_Hair", _cap_mesh(), one)
	K.put(sk, "DeepLureHead_Ribbons", _ribbon_mesh(), material(true, palette))


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	_skin_mesh()
	_cap_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for key in ["skin_pts", "cap_pts"]:
		for d: Vector3 in (_cache[key] as PackedVector3Array):
			var p := grow(d)
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache["hull"] = out
	return out


static func tie(s: float) -> Array:
	var d := (TIE_DIR * Vector3(s, 1, 1)).normalized()
	return [DC + _cap_r(d), d]


# ---------------- shapes ----------------

static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


# The head's surface the way `d` points (from DC). An elegant long oval, unlike Sara's heart or the Tree-topper's egg:
# a high clear forehead, deep-set sockets under a fine brow ridge for the big eyes, high sculpted cheekbones with a
# hollow under them, hollowed temples, a slim jaw ending in a softly ROUNDED chin (a broad U, not a point), a small
# straight nose with a neat tip, a small full mouth.
static func _head_r(d: Vector3) -> Vector3:
	return JS.sculpt(_head_r0(d), JAW)


# Her lower jaw (Sara, Dec 7: the chins were too weak, the mouth running straight into the neck), in her own style:
# a sleek, sharper-edged jaw for a creature of the deep, a crisp angle under each fin ear (about 124 degrees in
# profile), a defined, narrow-rounded chin, a clean under-chin back to the neck. It turns with the mouth as before
# (only the lower face below the lips moves). Design units from DC (see jaw_sculpt.gd).
const JAW := {
	"gon": Vector2(-0.012, -0.0833), "con": Vector2(-0.0246, -0.0328),
	"chin": Vector3(0.0, -0.108, 0.108), "chin_r": Vector3(0.021, 0.019, 0.019),
	"gw": 0.08, "cw": 0.014, "cheek_w": 0.113, "cheek_h": 0.05, "k": 0.007, "kc": 0.013, "ko": 0.008,
	"top": -0.015, "back": -0.065,
}


static func _head_r0(d: Vector3) -> Vector3:
	var p := Vector3(d.x * DR.x, d.y * DR.y * (0.8 if d.y < 0.0 else 1.0), d.z * DR.z)
	var front := smoothstep(-0.3, 0.7, d.z)
	var back := smoothstep(0.1, -0.7, d.z)
	var sq := absf(d.x) * absf(d.z) * 4.0
	p.x *= 1.0 + 0.05 * sq * smoothstep(-0.3, 0.2, d.y) - 0.035 * smoothstep(0.6, 0.95, absf(d.x)) * smoothstep(-0.2, 0.5, d.y)
	p.z *= 1.0 + 0.07 * back * exp(-pow((d.y - 0.15) / 0.45, 2.0))
	p.z *= 1.0 - 0.2 * back * smoothstep(-0.25, -0.85, d.y)
	p.z *= 1.0 - 0.035 * front * smoothstep(0.25, 0.75, d.y)
	# temples: hollowed behind the brow's outer end
	p.x *= 1.0 - 0.06 * exp(-pow((absf(d.x) - 0.72) / 0.17, 2.0) - pow((d.y - 0.3) / 0.2, 2.0)) * smoothstep(-0.1, 0.4, d.z)
	# the jaw narrows gently below the cheekbones, then holds: the chin is a round U
	var low := clampf(-d.y / 0.95, 0.0, 1.0)
	p.x *= 1.0 - 0.3 * smoothstep(0.0, 0.75, low) * (0.55 + 0.45 * front)
	p.z *= 1.0 - 0.1 * pow(low, 2.0) * front
	# the underside rises from the jaw's angle back to the neck (the front of the jaw stays low and full)
	p.y *= 1.0 - 0.34 * smoothstep(0.3, -0.55, d.z) * smoothstep(-0.15, -0.85, d.y)
	# ... and the chin's underside is a soft broad curve, not a point
	p.y -= 0.007 * FS * smoothstep(0.35, 0.8, d.z) * smoothstep(-0.55, -0.9, d.y) * exp(-pow(d.x / 0.45, 2.0))
	# ... and the lower face filled out a little more (Ted, Dec 6 night: "the chins are still too pointy - it makes the
	# faces all look weird. Can we possibly round it out a little more - just not to the extent that it was before?"):
	# wider by up to CHIN_FILL at the chin, less and less up to the ears, so the jaw tapers more gently into a broader,
	# blunter U, as round as the other tall women's. Wider only (the chin stays as low, the lips' split and the jaw's
	# hinge where they were), and only the front and sides: not under the ears, round the neck or behind.
	p.x *= 1.0 + CHIN_FILL * (1.0 - smoothstep(CHIN_LO, -0.01, p.y)) * smoothstep(-0.3, 0.35, d.z)
	if d.z > 0.0:
		p.z *= 1.0 - 0.08 * smoothstep(0.35, 0.95, absf(d.x))
		var f := smoothstep(0.25, 0.75, d.z)
		var x := p.x / FS
		var y := p.y / FS
		var ax := absf(x)
		var z := 0.0
		# the nose: a fine straight bridge, a small neat tip, slim wings
		var nb := smoothstep(0.014, -0.002, y) * smoothstep(NOSE_Y - 0.008, NOSE_Y + 0.006, y)
		z += (0.0014 + 0.0038 * smoothstep(0.0, NOSE_Y, y)) * exp(-pow(x / 0.0085, 2.0)) * nb
		z += 0.0048 * g2(x, y - NOSE_Y, 0.007, 0.0062)
		z += 0.0024 * (g2(x - 0.0088, y - NOSE_Y + 0.0035, 0.005, 0.004) + g2(x + 0.0088, y - NOSE_Y + 0.0035, 0.005, 0.004))
		z -= 0.0008 * g2(x, y - NOSE_Y + 0.0098, 0.011, 0.0026)
		# the philtrum
		var ph := smoothstep(NOSE_Y - 0.008, NOSE_Y - 0.013, y) * smoothstep(MOUTH_Y + 0.001, MOUTH_Y + 0.008, y)
		z += 0.001 * exp(-pow((ax - 0.0036) / 0.0017, 2.0)) * ph - 0.0006 * exp(-pow(x / 0.002, 2.0)) * ph
		# small full lips: a bowed upper one, a fuller lower one, the line between (the shell is split along it)
		var bow := 0.001 * (1.0 - exp(-pow(x / 0.0032, 2.0))) * exp(-pow(x / 0.011, 2.0))
		z += 0.0036 * g2(x, y - MOUTH_Y - 0.0038 - bow, 0.0125, 0.0031)
		z += 0.0054 * g2(x, y - MOUTH_Y + 0.0055, 0.0112, 0.0042)
		z -= 0.0014 * g2(x, y - MOUTH_Y, 0.0145, 0.0013)
		z -= 0.0022 * g2(x, y - MOUTH_Y + 0.0136, 0.013, 0.0034)
		# the chin: a broad soft pad
		z += 0.0075 * g2(x, y - CHIN_Y, 0.04, 0.02)
		# deep-set sockets under a fine brow ridge, the big eyeballs rounding the lids
		var ey := y - EYE.y - 0.17 * (ax - EYE.x)
		z -= 0.0088 * g2(ax - EYE.x, ey, 0.028, 0.018)
		z += 0.0062 * g2(ax - EYE.x, ey, 0.019, 0.0125)
		z += 0.0046 * g2(ax - EYE.x * 0.9, y - EYE.y - 0.033, 0.034, 0.0085)
		z -= 0.0008 * g2(x, y - EYE.y - 0.008, 0.012, 0.01)
		# high sculpted cheekbones, a hollow under each
		z += 0.0072 * g2(ax - 0.06, y + 0.013, 0.022, 0.015)
		p.x += 0.0014 * FS * signf(x) * g2(ax - 0.072, y + 0.011, 0.024, 0.018)
		z -= 0.0032 * g2(ax - 0.06, y + 0.058, 0.02, 0.022)
		p.z += z * f * FS
	return p


static func _hairline(p: Vector3) -> float:
	return K.profile(HAIRLINE, atan2(absf(p.x), p.z)) * FS


# The theta (from the bottom) of the shell's row along the line between the lips: at the front the row is level at
# y = MOUTH_Y (only z is sculpted there), so the shell can be split cleanly along it.
static func _th_mouth() -> float:
	return acos(-MOUTH_Y * FS / (DR.y * 0.8))


static func _row_thetas(lat: int) -> Array:
	var dens := func(th: float) -> float: return 1.0 + 2.2 * smoothstep(0.2, 0.42, th) * smoothstep(2.05, 1.8, th)
	var cum := [0.0]
	var steps := 400
	for k in steps:
		cum.append(float(cum[k]) + float(dens.call(PI * (k + 0.5) / steps)))
	var total: float = cum[steps]
	var out := []
	var kk := 0
	for i in lat + 1:
		var want := total * i / lat
		while kk < steps - 1 and float(cum[kk + 1]) < want:
			kk += 1
		out.append(PI * (kk + clampf((want - float(cum[kk])) / (float(cum[kk + 1]) - float(cum[kk])), 0.0, 1.0)) / steps)
	var tm := _th_mouth()
	var best := 1
	for i in range(1, lat):
		if absf(float(out[i]) - tm) < absf(float(out[best]) - tm):
			best = i
	out[best] = tm
	_cache["mouth_row"] = best
	return out


static func _dir(th: float, ph: float) -> Vector3:
	return Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))


# The face shell, split along the lips: below it P_JAW, above it P_SKIN (one smoothing group: no seam at rest).
static func _face_shell(b, lat: int, lon: int) -> void:
	var ths := _row_thetas(lat)
	var im: int = _cache["mouth_row"]
	var rows := []
	var pts := PackedVector3Array()
	for i in lat + 1:
		var row := []
		for j in lon:
			var u := -1.0 + 2.0 * j / lon
			var ph := PI * signf(u) * pow(absf(u), 1.6)
			var p: Vector3 = DC + _head_r(_dir(ths[i], ph))
			row.append(p)
			pts.append(p)
		rows.append(row)
	var out := func(p: Vector3) -> Vector3: return p - DC
	b.paint(Color(1, 1, 1), P_JAW)
	b.grid(rows.slice(0, im + 1), out, true)
	b.paint(Color(1, 1, 1), P_SKIN)
	b.grid(rows.slice(im), out, true)
	_cache["skin_pts"] = pts


# A point on the line between the lips at face-unit x (design space).
static func _mouth_pt(x: float) -> Vector3:
	var th := _th_mouth()
	var lo := -PI * 0.5
	var hi := PI * 0.5
	for k in 30:
		var mid := (lo + hi) * 0.5
		if _head_r(_dir(th, mid)).x / FS < x:
			lo = mid
		else:
			hi = mid
	return DC + _head_r(_dir(th, (lo + hi) * 0.5))


# ---------------- the head: skin, mouth, ears, neck ----------------

static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	_face_shell(b, 48, 64)
	_mouth(b)
	for s: float in [-1.0, 1.0]:
		b.group()
		_ear(b, s)
	_grow(b, 0)
	# the neck (not grown), as sara_head.gd's
	b.group()
	b.use(["chest", "head"])
	b.paint(Color(1, 1, 1), P_SKIN)
	var rings := []
	for i in 9:
		var t := float(i) / 8.0
		var y := lerpf(1.84, 2.04, t)
		var r := K.curve(NECK, y)
		var ring := []
		for j in 20:
			var a := TAU * j / 20.0
			ring.append(Vector3(cos(a) * r, y, sin(a) * r * 1.05 - 0.006 + 0.012 * t))
		rings.append(ring)
	b.tube(rings, false)
	_cache["skin"] = b.commit()
	return _cache["skin"]


static func _grow(b, from: int) -> void:
	for i in range(from, b.v.size()):
		b.v[i] = grow(b.v[i])


# The mouth behind the lips: each lip's inner lining curling in from the line between them, a dark throat, and two
# rows of tiny needle teeth (the upper ones hanging from behind the upper lip, the lower ones standing up behind the
# lower lip, set between them). Shut, all of it is inside the head.
static func _mouth(b) -> void:
	var lip_z := _mouth_pt(0.0).z
	for upper: bool in [true, false]:
		b.group()
		b.paint(Color(1, 1, 1), P_LIP_UP if upper else P_LIP_LO)
		var rows := []
		for k in 6:
			var t := k / 5.0
			var row := []
			for j in 15:
				var s := -1.0 + 2.0 * j / 14.0
				var e := _mouth_pt(s * MW)
				var pinch := sqrt(maxf(1.0 - s * s, 0.0))
				var dy := (0.0048 if upper else -0.0068) * pow(t, 1.3) * pinch * FS
				row.append(e + Vector3(0.0, dy, -0.008 * t * pinch * FS))
			rows.append(row)
		var o := Vector3(0, -1, 0.4) if upper else Vector3(0, 1, 0.4)
		b.grid(rows, func(_p: Vector3) -> Vector3: return o, false)
	# the throat: a dark pocket behind the lips
	b.group()
	b.paint(Color(1, 1, 1), P_MOUTH)
	var c := Vector3(0.0, DC.y + (MOUTH_Y - 0.003) * FS, lip_z - 0.031 * FS)
	var rad := Vector3(MW * 1.35, 0.018, 0.025) * FS
	b.blob(c, 8, 12, func(d: Vector3) -> Vector3: return d * rad)
	# the teeth
	for upper: bool in [true, false]:
		var n := 9 if upper else 8
		for k in n:
			var s := ((k + 0.5) / n) * 2.0 - 1.0
			var x := s * MW * 0.8
			var e := _mouth_pt(x)
			var z := e.z - 0.0038 * FS
			var root := Vector3(e.x, DC.y + (MOUTH_Y + (0.0034 if upper else -0.0046)) * FS, z)
			var length := (0.0058 - 0.0016 * s * s) * FS
			var tip := root + Vector3(0.0, (-1.0 if upper else 1.0) * length, -0.0006 * FS)
			var r0 := (0.00068 - 0.00012 * s * s) * FS
			b.group()
			b.paint(Color(K.hash1(k * 3.1 + (1.0 if upper else 7.0)), 0, 0, 1), P_TOOTH_UP if upper else P_TOOTH_LO)
			var rings := []
			for ri in 3:
				var t := ri / 2.0
				var cc := root.lerp(tip, t * (0.55 if ri == 1 else 1.0))
				var rr := r0 * (1.0 if ri == 0 else (0.55 if ri == 1 else 0.04))
				var ring := []
				for j in 5:
					var a := TAU * j / 5.0
					ring.append(cc + Vector3(cos(a) * rr, 0.0, sin(a) * rr))
				rings.append(ring)
			b.tube(rings, false)


# A fin ear: a fan of four rays from a short root on the side of the head, the membrane scalloped between them, the
# top ray the longest (the ear's point, sweeping back and up). UV = (across the fan 0 low .. 1 high, out from the root).
const EAR_RAYS := [0.08, 0.36, 0.64, 0.93]


static func _ear(b, s: float) -> void:
	var root := DC + EAR * FS * Vector3(s, 1, 1)
	var out := Vector3(s, 0.0, 0.12).normalized()
	var back := Vector3(0.0, 0.0, -1.0)
	back = (back - out * back.dot(out)).normalized()
	var up := Vector3.UP
	up = (up - out * up.dot(out) - back * up.dot(back)).normalized()
	var na := 13
	var nr := 8
	b.paint(Color(1, 1, 1), P_EAR)
	for face in [1.0, -1.0]:
		var rows := []
		var uvs := []
		for i in nr:
			var rho := float(i) / (nr - 1)
			var row := []
			var uv := []
			for j in na:
				var an := float(j) / (na - 1)
				var a := lerpf(-0.55, 0.95, an)
				var ray := 0.0
				for rk in EAR_RAYS:
					ray = maxf(ray, exp(-pow((an - float(rk)) / 0.07, 2.0)))
				var reach := (0.026 + 0.026 * smoothstep(0.1, 1.0, an)) * (0.7 + 0.3 * ray) * FS
				var base := root + up * lerpf(-0.012, 0.009, an) * FS - out * 0.003 * FS
				var dir := back * cos(a) + up * sin(a)
				var p := base + dir * reach * rho + out * (0.011 * rho * rho) * FS
				var th := (0.0026 * pow(1.0 - rho, 0.6) + 0.0009 * ray * (1.0 - 0.6 * rho)) * pow(sin(PI * an), 0.4) * FS
				row.append(p + out * th * face * 0.5)
				uv.append(Vector2(an, rho))
			rows.append(row)
			uvs.append(uv)
		var o: Vector3 = out * float(face)
		b.grid(rows, func(_p: Vector3) -> Vector3: return o, false, uvs)


# ---------------- the hair: the cap ----------------

# Which blade of the cap a direction is on (blades are whole numbers apart; the shader's `blade_s` is the same).
# Slicked back from the hairline over the crown and down to the nape, as if combed by the current.
static func _blade_s(d: Vector3) -> float:
	return atan2(d.x, d.y + 0.55) * CAP_BLADES + 0.12 * sin(d.z * 5.0)


static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_r(d)
	var line := _hairline(p)
	var m := smoothstep(line - 0.008, line + 0.008, p.y + 0.0081)
	var vol := 0.01 + 0.014 * smoothstep(-0.3, 0.9, d.y) + 0.009 * smoothstep(0.2, -0.6, d.z)
	vol *= lerpf(0.15, 1.0, smoothstep(line, line + 0.035, p.y))
	# the centre parting, from the forehead back to the crown
	vol -= 0.0042 * exp(-pow(p.x / 0.006, 2.0)) * smoothstep(-0.02, 0.06, p.z) * smoothstep(0.3, 0.7, d.y)
	# broad blades falling from the parting down the sides, sweeping back as they go (one per ridge)
	var ridge := pow(0.5 + 0.5 * cos((_blade_s(d) + 0.5) * TAU), 1.4)
	vol += 0.0026 * ridge * smoothstep(line, line + 0.03, p.y)
	return p + d * lerpf(-0.012, vol, m)


static func _cap(b, lat: int, lon: int) -> void:
	var rows := []
	var pts := PackedVector3Array()
	for i in lat + 1:
		rows.append([])
	for j in lon:
		var ph := TAU * j / lon
		var dir := Vector3(sin(ph), 0, cos(ph))
		var line := K.profile(HAIRLINE, minf(ph, TAU - ph)) * FS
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
			var p: Vector3 = DC + _cap_r(d)
			rows[i].append(p)
			pts.append(p)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)
	_cache["cap_pts"] = pts


static func _over(q: Vector3, lift: float) -> Vector3:
	var d := q.normalized()
	var a := _head_r(d)
	var c := _cap_r(d)
	return DC + (a if a.length() > c.length() else c) + d * lift


static func _cap_mesh() -> ArrayMesh:
	if _cache.has("cap"):
		return _cache["cap"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0, 0, 0, 0), P_HAIR)
	_cap(b, 16, 64)
	_grow(b, 0)
	_cache["cap"] = b.commit()
	return _cache["cap"]


# ---------------- the hair: the ribbons ----------------

# The ribbons: [azimuth round the head (0 her front, + her left), elevation, length, spread, kind, width]
# kind 0: down the back; 1: lifting off the upper back of the crown, floating out before they sink; 2: behind the ear;
# 3: the face-framing locks from the temples down over the front of the shoulders. Roots in three staggered rows round
# the back and sides (none on the top midline: the lure stalk's path over the head stays clear), widths varied.
const RIB_STEPS := 28
const RIB_ACROSS := 3


static func _ribbon_specs() -> Array:
	if _cache.has("rib_specs"):
		return _cache["rib_specs"]
	var out := []
	var rows := [[0.52, 2.0, 2.95, 4, 0.5], [0.3, 1.98, 3.0, 4, 0.46], [0.08, 1.9, 3.08, 5, 0.5], [-0.15, 2.02, 3.0, 5, 0.56]]
	for r in rows.size():
		var row: Array = rows[r]
		for side: float in [1.0, -1.0]:
			for i in int(row[3]):
				var f := (i + 0.5 * float(r % 2) + 0.25) / float(row[3])
				var az: float = lerpf(row[1], row[2], f) + (K.hash1(r * 31.0 + i * 7.0 + side) - 0.5) * 0.08
				var h := K.hash1(r * 13.0 + i * 3.0 + side * 5.0)
				var kind := 2 if az < 2.0 else 0
				var spread := lerpf(0.85, 0.45, smoothstep(2.0, 3.1, az))
				out.append([az * side, float(row[0]) + (h - 0.5) * 0.08, float(row[4]) * (0.86 + 0.28 * h), spread, kind, 0.7 + 0.6 * K.hash1(h * 91.0)])
	# lifting off the crown (to either side of the midline)
	for side: float in [1.0, -1.0]:
		out.append([2.42 * side, 0.55, 0.5, 0.75, 1, 1.1])
		out.append([2.78 * side, 0.6, 0.54, 0.62, 1, 0.85])
	# face-framing locks
	for side: float in [1.0, -1.0]:
		out.append([1.32 * side, 0.14, 0.36, 0.5, 3, 1.0])
		out.append([1.52 * side, 0.04, 0.4, 0.6, 3, 0.75])
	_cache["rib_specs"] = out
	return out


static func _ribbon_weights(p: Vector3) -> Dictionary:
	var c := 0.6 * smoothstep(2.12, 1.86, p.y)
	return {"head": 1.0 - c, "chest": c}


# Keep a ribbon's path out of the head, neck, shoulders, chest and the arms (T-pose), in model space.
static func _keep_out(p: Vector3, i: int) -> Vector3:
	if i > 0:
		# never inside the cap (or the skin): lift onto it, a few mm over (so a ribbon leaving the cap lies along it first)
		var dp := PIVOT + (p - PIVOT) / GROW
		var d := (dp - DC).normalized()
		var surf := _over(d, 0.005) - DC
		if (dp - DC).length() < surf.length():
			p = grow(DC + surf)
	if p.y < 2.0 and p.y > 1.8:
		var h := Vector2(p.x, p.z)
		if h.length() < 0.085:
			h = h.normalized() * 0.085
			p = Vector3(h.x, p.y, h.y)
	if p.y < 1.935:
		var hw := 0.19 * smoothstep(1.935, 1.87, p.y) + 0.09
		var hd := 0.11 if p.z < 0.0 else (0.105 + 0.07 * smoothstep(1.76, 1.66, p.y))
		var e := Vector2(p.x / hw, p.z / hd)
		if e.length() < 1.0:
			e = e.normalized()
			p = Vector3(e.x * hw, p.y, e.y * hd)
	if absf(p.x) > 0.19 and p.y > 1.74 and p.y < 1.92:
		var a := Vector2(p.y - 1.821, p.z)
		if a.length() < 0.08:
			a = a.normalized() * 0.08
			p = Vector3(p.x, 1.821 + a.x, a.y)
	return p


static func _rib_path(spec: Array, k: int) -> Array:
	var az: float = spec[0]
	var el: float = spec[1]
	var L: float = spec[2]
	var spread: float = spec[3]
	var kind: int = spec[4]
	var seed := K.hash1(k * 3.7 + 1.3)
	var d := Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))
	var root := grow(_over(d, -0.006))
	var nrm := d
	var td := (Vector3.DOWN - nrm * nrm.dot(Vector3.DOWN)).normalized()
	var dir := (td + nrm * 0.15).normalized()
	var sgn := signf(az) if absf(az) < 3.1 else (1.0 if seed > 0.5 else -1.0)
	if kind == 1:
		dir = (td + nrm * 0.4).normalized()
	var pts := [root]
	var p := root
	var step := L / RIB_STEPS
	for i in RIB_STEPS:
		var s := float(i + 1) / RIB_STEPS
		var outh := Vector3(p.x - HEAD_C.x, 0.0, p.z - HEAD_C.z).normalized()
		match kind:
			0, 1:
				outh = (outh + Vector3(0, 0, -0.3)).normalized()
			2, 4:
				outh = (outh + Vector3(0, 0, -0.9)).normalized()
			3:
				outh = (outh + Vector3(0, 0, 0.35)).normalized()
		var side := Vector3.UP.cross(outh).normalized()
		var fall := 1.0 - 0.5 * smoothstep(0.55, 1.0, s)
		var want := Vector3.DOWN * fall + outh * spread * (0.32 + 0.3 * s) + Vector3.UP * 0.45 * smoothstep(0.72, 1.0, s)
		want += side * sin(s * 6.5 + seed * TAU) * 0.3 * sgn
		if kind == 1 and s < 0.3:
			want = Vector3.DOWN * 0.3 + outh   # (lifting off the crown, floating out before it sinks)
		if kind == 3:
			want += Vector3(0, 0, 0.25) * smoothstep(0.4, 0.9, s)
		dir = dir.lerp(want.normalized(), 0.2).normalized()
		p = _keep_out(p + dir * step, i)
		pts.append(p)
	return pts


static func _ribbon_mesh() -> ArrayMesh:
	if _cache.has("ribbons"):
		return _cache["ribbons"]
	var b := K.Bag.new()
	b.use(_ribbon_weights)
	var specs := _ribbon_specs()
	for k in specs.size():
		b.group()
		_ribbon(b, specs[k], k)
	_cache["ribbons"] = b.commit()
	return _cache["ribbons"]


# One ribbon: a flat blade along the path, lying on the head at its root, twisting slowly as it floats, wider in the
# middle, rounded at its tip, its edges ruffled like kelp and its face a little cupped.
static func _ribbon(b, spec: Array, k: int) -> void:
	var path := _rib_path(spec, k)
	var L: float = spec[2]
	var seed := K.hash1(k * 3.7 + 1.3)
	var az: float = spec[0]
	var el: float = spec[1]
	var nrm := Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))
	var fr := K.frames(path, nrm)
	var n := path.size()
	var twist := (0.7 + 0.8 * seed) * (1.0 if K.hash1(k * 1.9) > 0.5 else -1.0)
	b.paint(Color(seed, L, 0, 1), P_RIBBON)
	var base: int = b.v.size()
	var ups := []
	for i in n:
		var s := float(i) / (n - 1)
		var tw := twist * s * s + 0.35 * sin(s * 5.0 + seed * 9.0) * s
		var sd: Vector3 = fr[i][0]
		var up: Vector3 = fr[i][1]
		var tg: Vector3 = fr[i][2]
		sd = sd.rotated(tg, tw)
		up = up.rotated(tg, tw)
		ups.append(up)
		var w := lerpf(0.012, 0.03, smoothstep(0.0, 0.3, s)) * (1.0 - 0.12 * smoothstep(0.6, 0.85, s))
		w *= sqrt(maxf(1.0 - pow(smoothstep(0.86, 1.0, s), 2.0), 0.0)) * 0.9 + 0.1 * (1.0 - s)
		w *= float(spec[5])
		var c: Vector3 = path[i]
		# (the tip's middle reaches a little further: a rounded end)
		for j in RIB_ACROSS:
			var v := -1.0 + 2.0 * j / (RIB_ACROSS - 1)
			var ruffle := 0.0042 * v * v * sin(s * L * 48.0 + seed * 20.0 + v * 1.7) * smoothstep(0.08, 0.45, s)
			var cup := 0.003 * v * v * (1.0 - 0.5 * s)
			var p := c + sd * v * w * 0.5 + up * (ruffle + cup) + tg * (0.012 * (1.0 - v * v) * smoothstep(0.9, 1.0, s))
			b.add(p, Vector2((v + 1.0) * 0.5, s))
	for i in n - 1:
		for j in RIB_ACROSS - 1:
			var a: int = base + i * RIB_ACROSS + j
			var o: Vector3 = ups[i]
			b.tri(a, a + 1, a + RIB_ACROSS + 1, o)
			b.tri(a, a + RIB_ACROSS + 1, a + RIB_ACROSS, o)


# ---------------- the material ----------------

static func material(two_sided: bool, palette := {}) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	var head := "shader_type spatial;\n"
	if two_sided:
		head += "render_mode diffuse_burley, cull_disabled, depth_prepass_alpha;\n#define RIBBONS\n"
	else:
		head += "render_mode diffuse_burley;\n"
	return K.material("deeplure_head" + ("_rib" if two_sided else ""), head + _code(), params)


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
	var rays := []
	for r in EAR_RAYS:
		rays.append("%.3f" % r)
	var code := SHADER.replace("$DC", _v3(DC)).replace("$EYE", "vec2(%.5f, %.5f)" % [EYE.x, EYE.y]) \
			.replace("$FS", "%.4f" % FS).replace("$NOSE_Y", "%.4f" % NOSE_Y).replace("$MOUTH_Y", "%.4f" % MOUTH_Y) \
			.replace("$CHIN_Y", "%.4f" % CHIN_Y).replace("$MW", "%.4f" % MW).replace("$JAW_OPEN", "%.4f" % JAW_OPEN) \
			.replace("$JAW", _v3(DC + JAW_D * FS)).replace("$PIVOT", _v3(PIVOT)).replace("$GROW", "%.5f" % GROW) \
			.replace("$CAP_BLADES", "%.3f" % CAP_BLADES).replace("$HL_N", str(HAIRLINE.size())) \
			.replace("$HL_A", ", ".join(ha)).replace("$HL_Y", ", ".join(hy)).replace("$RAYS", ", ".join(rays))
	_cache["code"] = code
	return code


const SHADER := """
uniform float mouth_open = 0.0;
uniform vec3 skin_col; uniform vec3 skin_deep_col; uniform vec3 skin_light_col; uniform vec3 teal_col;
uniform vec3 freckle_col; uniform vec3 glow_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 sclera_col;
uniform vec3 lids_col; uniform vec3 lashes_col; uniform vec3 brows_col;
uniform vec3 lips_col; uniform vec3 lips_dark_col; uniform vec3 teeth_col; uniform vec3 throat_col;
uniform vec3 scale_a_col; uniform vec3 scale_b_col; uniform vec3 fin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col; uniform vec3 hair_tip_col;
varying vec3 rp;
varying vec3 mp;
varying float part;
varying vec4 vcol;

const vec3 DC = $DC;
const vec2 EYE = $EYE;
const float FS = $FS;
const float NOSE_Y = $NOSE_Y;
const float MOUTH_Y = $MOUTH_Y;
const float CHIN_Y = $CHIN_Y;
const float MW = $MW;
const vec3 JAW = $JAW;
const float JAW_OPEN = $JAW_OPEN;
const vec3 PIVOT = $PIVOT;
const float GROW = $GROW;
const float CAP_BLADES = $CAP_BLADES;
const float HL_A[$HL_N] = float[$HL_N]($HL_A);
const float HL_Y[$HL_N] = float[$HL_N]($HL_Y);
const float RAYS[4] = float[4]($RAYS);

vec3 turnx(vec3 v, float a) { float c = cos(a), s = sin(a); return vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c); }

// how much of the jaw's turn a point of the lower face takes: all of it at the chin and the lower lip, none at the
// mouth's corners (where the shell is whole) or round the sides and back
float jaw_w(vec3 p) {
	vec3 q = (p - DC) / FS;
	float below = max(MOUTH_Y - q.y, 0.0);
	float wx = 1.0 - smoothstep(MW * 0.1 + 0.6 * below, MW * 1.02 + 1.3 * below, abs(q.x));
	wx = mix(wx * wx * (3.0 - 2.0 * wx), wx, smoothstep(0.0, 0.01, below));   // (an almond at the lips)
	return wx * smoothstep(0.02, 0.075, q.z);
}

void vertex() {
	rp = PIVOT + (CUSTOM0.xyz - PIVOT) / GROW;
	mp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vcol = COLOR;
	vec3 moved = rp;
	float w = 0.0;
	if ((part > 0.5 && part < 1.5) || (part > 2.5 && part < 3.5) || (part > 5.5 && part < 6.5)) {
		w = jaw_w(rp);
	} else if (part > 3.5 && part < 4.5) {
		w = smoothstep(MOUTH_Y + 0.003, MOUTH_Y - 0.009, (rp.y - DC.y) / FS);
	}
	if (w > 0.0 && mouth_open > 0.0) {
		float a = JAW_OPEN * mouth_open * w;
		moved = JAW + turnx(rp - JAW, a);
		NORMAL = turnx(NORMAL, a);
	}
	VERTEX += (moved - rp) * GROW;
	if (part > 8.5) {
		// the ribbons float: a slow drift growing toward the tips, and a ripple travelling down each blade
		float t = UV.y;
		float sd = vcol.r * 6.2832;
		float k = t * t * (0.6 + 0.4 * t);
		vec3 drift = vec3(sin(TIME * 0.45 + sd + t * 3.0), 0.45 * sin(TIME * 0.33 + sd * 1.7 + t * 2.0) + 0.25,
				sin(TIME * 0.38 + sd * 2.3 + t * 2.5)) * 0.018 * k;
		VERTEX += drift + NORMAL * 0.0055 * sin(TIME * 1.1 - t * 13.0 + sd) * smoothstep(0.05, 0.5, t);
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
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
float seg_h(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); }

float hairline(float az) {
	float y = HL_Y[0];
	for (int i = 0; i < $HL_N - 1; i++) {
		if (az > HL_A[i]) {
			float k = clamp((az - HL_A[i]) / (HL_A[i + 1] - HL_A[i]), 0.0, 1.0);
			y = mix(HL_Y[i], HL_Y[i + 1], k * k * (3.0 - 2.0 * k));
		}
	}
	return y * FS;
}

// the lids (q from the eye's middle, x toward the outer corner, already tilted), t -1 inner .. 1 outer
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return 0.0146 * pow(k, 0.55) + 0.0018 * t - 0.0006; }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return -0.0108 * pow(k, 0.8) + 0.0014 * t - 0.0004; }
const float EW = 0.0285;

vec4 eye(vec2 q, float side, inout vec3 emit, out float wet) {
	wet = 0.0;
	float t = clamp(q.x / EW, -1.0, 1.0);
	float up = lid_up(t);
	float lo = lid_lo(t);
	float din = max(max(q.y - up, lo - q.y), abs(q.x) - EW);
	vec3 col = vec3(0.0);
	float cov = 0.0;
	if (din < 0.004) {
		// dark sclera, a little lighter low down
		vec3 scl = sclera_col * (0.8 + 0.5 * smoothstep(0.004, -0.008, q.y));
		scl = mix(scl, scl * 0.5, smoothstep(-0.006, 0.0, q.y - up));
		vec2 ic = vec2(-0.0006, 0.0006);
		vec2 iq = (q - ic) / vec2(0.0128, 0.0136);
		float r = length(iq);
		float ang = atan(iq.y, iq.x);
		// the iris: big and luminous, pale cyan, fine radial fibres, a deep teal ring, glowing more below
		vec3 iris = mix(eyes_col * 1.08, eyes_col * 0.55 + eyes_ring_col * 0.3, smoothstep(-0.5, 0.95, iq.y));
		float fib = 0.5 + 0.5 * sin(ang * 31.0 + sin(ang * 5.0) * 2.0);
		iris *= 0.82 + 0.28 * fib * smoothstep(0.3, 0.8, r);
		iris = mix(iris, vec3(0.92, 1.0, 1.0), (1.0 - smoothstep(0.28, 0.55, r)) * 0.4);
		iris = mix(iris, eyes_ring_col, smoothstep(0.74, 0.97, r));
		// the pupil: a small upright oval, a thin bright rim round it
		float pr = length(iq / vec2(0.24, 0.36));
		iris = mix(iris, vec3(0.86, 1.0, 1.0), band(pr - 1.08, 0.1) * 0.6);
		iris = mix(iris, vec3(0.02, 0.025, 0.06), inside(pr - 1.0));
		float in_iris = inside(r - 1.0);
		col = mix(scl, iris, in_iris);
		float lit = in_iris * (1.0 - inside(pr - 1.0)) * (1.0 - 0.6 * smoothstep(-0.2, 0.9, iq.y));
		emit += eyes_col * lit * 0.55 * (1.0 - smoothstep(-0.003, 0.001, q.y - up));
		// catchlights
		vec2 g1 = ic + vec2(-0.0042 * side, 0.0046);
		vec2 g2 = ic + vec2(0.0036 * side, -0.0042);
		float glint = inside(length((q - g1) / vec2(1.0, 1.25)) - 0.0027);
		glint = max(glint, inside(length(q - g2) - 0.0011) * 0.8);
		col = mix(col, vec3(1.0), glint * in_iris);
		emit += vec3(1.0) * glint * in_iris * 0.3;
		wet = 1.0;
		cov = inside(din);
	}
	// the upper liner, heavier to the outer corner, on into a wing that ends in two fine fin points
	float lw = mix(0.0016, 0.0036, smoothstep(-0.6, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(EW * 0.96, EW * 1.02, abs(q.x)));
	vec2 wa = vec2(EW * 0.78, lid_up(0.78) + 0.0012);
	vec2 wb = vec2(EW + 0.0095, lid_up(1.0) + 0.0068);
	lash = max(lash, inside(seg_d(q, wa, wb) - mix(0.0019, 0.0002, pow(seg_h(q, wa, wb), 0.8))));
	vec2 wc = vec2(EW + 0.0062, lid_up(1.0) + 0.0012);
	lash = max(lash, inside(seg_d(q, vec2(EW * 0.88, lid_up(0.88)), wc) - mix(0.0011, 0.0001, seg_h(q, vec2(EW * 0.88, lid_up(0.88)), wc))));
	// the lower lid: a fine dark line, and under it a faint glowing waterline
	float low = band(q.y - lo + 0.0003, 0.0004) * smoothstep(-0.4, 0.5, t) * (1.0 - smoothstep(EW * 0.93, EW, abs(q.x)));
	float water = band(q.y - lo - 0.0009, 0.00045) * (1.0 - smoothstep(0.75, 0.98, abs(t))) * (1.0 - cov * 0.0);
	emit += glow_col * water * 0.5 * (0.75 + 0.25 * sin(TIME * 0.7 + side));
	float crease = band(q.y - up - 0.0062 + 0.0024 * t * t, 0.0005) * (1.0 - smoothstep(0.5, 0.92, abs(t + 0.05))) * 0.4;
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	col = mix(col, lashes_col, low * (1.0 - cov) * 0.8);
	cov = max(cov, low * 0.8);
	col = mix(col, skin_deep_col * 0.55, crease * (1.0 - cov));
	cov = max(cov, crease);
	return vec4(col, cov);
}

// the freckle-dots' density (arc coordinates over the face): a band over the cheekbones and the bridge of the nose,
// and a patch on each temple
float freck_mask(vec2 p) {
	float ax = abs(p.x);
	float cheeks = exp(-pow((p.y + 0.019 - 0.2 * ax) / 0.0125, 2.0)) * (1.0 - smoothstep(0.068, 0.088, ax));
	cheeks *= 0.55 + 0.45 * smoothstep(0.0, 0.016, ax);
	cheeks *= 1.0 - 0.7 * exp(-pow((ax - EYE.x) / 0.02, 2.0) - pow((p.y - EYE.y + 0.012) / 0.006, 2.0));
	float temples = exp(-pow((ax - 0.094) / 0.012, 2.0) - pow((p.y - 0.034) / 0.022, 2.0));
	return 0.42 * cheeks + 0.3 * temples;
}

float freckles(vec2 p, out float halo) {
	const float S = 0.0052;
	vec2 cell = floor(p / S);
	float best = 0.0;
	halo = 0.0;
	float fw = max(fwidth(p.x) + fwidth(p.y), 1e-5);   // (taken outside the loop: inside it, it breaks at cell edges)
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 c = cell + vec2(float(i), float(j));
			vec2 cen = (c + 0.5 + (vec2(h3(vec3(c, 1.1)), h3(vec3(c, 2.3))) - 0.5) * 0.85) * S;
			if (h3(vec3(c, 3.7)) > freck_mask(cen)) { continue; }
			float r = mix(0.00042, 0.001, h3(vec3(c, 5.9)));
			float d = length(p - cen);
			float pulse = 0.5 + 0.5 * sin(TIME * (0.35 + 0.45 * h3(vec3(c, 7.7))) + h3(vec3(c, 9.1)) * 40.0);
			pulse = 0.35 + 0.65 * pulse;
			best = max(best, (1.0 - smoothstep(r - fw * 0.7, r + fw * 0.7, d)) * pulse);
			halo = max(halo, exp(-pow(d / (r * 3.0), 2.0)) * pulse);
		}
	}
	return best;
}

// fine overlapping scales (arc coordinates), rows hanging down; returns the edge darkness and a sheen term in .y
vec2 scales(vec2 p) {
	const float S = 0.0062;
	vec2 g = vec2(abs(p.x), p.y) / vec2(S, S * 0.8);
	float row = floor(g.y);
	vec2 cell = vec2(fract(g.x + 0.5 * mod(row, 2.0)), fract(g.y));
	float d = length((cell - vec2(0.5, 1.0)) * vec2(1.0, 1.15));
	float edge = band(d - 0.98, 0.07);
	return vec2(edge, d);
}

vec3 face(vec3 base, vec3 p, float lower, inout float rough, inout float spec, inout vec3 emit) {
	vec3 q3 = (p - DC) / FS;
	vec2 f = q3.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec2 fa = vec2(atan(q3.x, q3.z) * 0.128, q3.y);
	vec3 c = base;
	// teal through the middle of the face, deepening to indigo round its edges, the brow and under the jaw
	float edge_d = smoothstep(0.04, 0.115, length(vec2(f.x, (f.y + 0.012) * 0.72)));
	c = mix(c, skin_deep_col, edge_d * 0.62);
	// a pearly cool light on the high planes: cheekbones, the bridge, the chin, the middle of the forehead
	float hi = exp(-pow((ax - 0.056) / 0.017, 2.0) - pow((f.y + 0.011) / 0.01, 2.0)) * 0.8
		+ exp(-pow(f.x / 0.0055, 2.0) - pow((f.y + 0.012) / 0.02, 2.0)) * 0.55
		+ exp(-pow(f.x / 0.015, 2.0) - pow((f.y - CHIN_Y - 0.003) / 0.009, 2.0)) * 0.45
		+ exp(-pow(f.x / 0.03, 2.0) - pow((f.y - 0.066) / 0.02, 2.0)) * 0.3;
	c = mix(c, skin_light_col, hi * 0.2);
	// contour: under the cheekbones, beside the nose, round the sockets
	c *= 1.0 - 0.2 * exp(-pow((ax - 0.064) / 0.016, 2.0) - pow((f.y + 0.054) / 0.02, 2.0));
	c *= 1.0 - 0.1 * exp(-pow((ax - 0.012) / 0.005, 2.0) - pow((f.y + 0.018) / 0.012, 2.0));
	c *= 1.0 - 0.12 * exp(-pow(f.x / 0.009, 2.0) - pow((f.y - NOSE_Y + 0.009) / 0.0024, 2.0));
	// the nostrils: two small slanted slits
	vec2 nq = vec2(ax, f.y);
	c *= 1.0 - 0.28 * inside(seg_d(nq, vec2(0.0047, NOSE_Y - 0.0056), vec2(0.0072, NOSE_Y - 0.0047)) - 0.00055);
	// the temples' scales, shimmering teal to violet as they turn
	float sm = exp(-pow((abs(fa.x) - 0.096) / 0.016, 2.0) - pow((fa.y - 0.026) / 0.027, 2.0))
		+ 0.7 * exp(-pow((abs(fa.x) - 0.086) / 0.011, 2.0) - pow((fa.y + 0.004) / 0.012, 2.0));
	sm = smoothstep(0.0, 1.5, sm) * smoothstep(0.02, 0.06, q3.z);
	vec2 sc = scales(fa);
	if (sm > 0.01) {
		float tone = 0.5 + 0.5 * sin(sc.y * 4.0 + TIME * 0.35 + fa.y * 400.0 + fa.x * 260.0);
		vec3 sh = mix(scale_a_col, scale_b_col, tone);
		vec3 sc_col = mix(c * 0.8, sh * 0.75, 0.45 + 0.35 * sc.y) * (1.0 - 0.45 * sc.x);
		c = mix(c, sc_col, sm * 0.85);
		emit += sh * sm * 0.06 * (0.5 + 0.5 * sin(TIME * 0.6 + fa.y * 300.0 - fa.x * 200.0));
		spec = mix(spec, 0.7, sm * 0.6);
		rough = mix(rough, 0.25, sm * 0.6);
	}
	// the lid shadow: a violet wash with a teal shimmer
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	q.y -= 0.17 * q.x;
	float lt = clamp(q.x / EW, -1.0, 1.0);
	float ly = q.y - lid_up(lt);
	float shadow = smoothstep(0.011, 0.0, ly) * step(0.0, ly) * smoothstep(1.25, 0.55, abs(q.x / EW - 0.2)) * (0.45 + 0.55 * smoothstep(-0.5, 0.9, lt));
	c = mix(c, lids_col, shadow * 0.6);
	emit += scale_a_col * shadow * step(0.9, h3(floor(vec3(p * 2600.0)))) * 0.2;
	// thin high brows, feathered, three tiny glowing dots along each tail
	vec2 bq = vec2(ax - EYE.x - 0.004, f.y - EYE.y - 0.03);
	float bt = bq.x / 0.029;
	float by = bq.y - 0.0062 * (1.0 - pow((bt - 0.2) / 1.2, 2.0)) + 0.002 * bt;
	float bw = mix(0.0019, 0.0006, smoothstep(-0.9, 1.0, bt));
	float brow = band(by, bw) * smoothstep(-1.05, -0.8, bt) * (1.0 - smoothstep(0.75, 0.95, bt));
	brow *= 0.75 + 0.25 * n3(vec3(f.x * 3000.0, f.y * 900.0, 1.0));
	c = mix(c, brows_col, clamp(brow, 0.0, 1.0) * 0.85);
	for (int k = 0; k < 3; k++) {
		float tk = 0.78 + 0.14 * float(k);
		vec2 dp = vec2(tk * 0.029, 0.0062 * (1.0 - pow((tk - 0.2) / 1.2, 2.0)) - 0.002 * tk);
		float dd = length(bq - dp);
		float pul = 0.6 + 0.4 * sin(TIME * 0.5 + float(k) * 1.9 + side * 0.7);
		emit += glow_col * (inside(dd - 0.0006) * 0.9 + exp(-pow(dd / 0.0018, 2.0)) * 0.25) * pul;
		c = mix(c, glow_col, inside(dd - 0.0006) * 0.8);
	}
	// the eyes
	float wet;
	vec4 e = eye(q, side, emit, wet);
	c = mix(c, e.rgb, e.a);
	if (e.a > 0.5 && wet > 0.5) { rough = 0.07; spec = 0.8; }
	// freckle-dots
	float halo;
	float fd = freckles(fa, halo);
	c = mix(c, freckle_col, fd * 0.85);
	emit += freckle_col * (fd * 1.1 + halo * 0.18);
	// the lips: dark plum, small and full, a gloss on the lower one; the line between them is the shell's split
	float mx = f.x / MW;
	float top = MOUTH_Y + 0.0058 * pow(max(1.0 - mx * mx, 0.0), 0.5) - 0.0013 * exp(-pow(f.x / 0.003, 2.0));
	float bot = MOUTH_Y - 0.0072 * pow(max(1.0 - pow(f.x / (MW * 0.95), 2.0), 0.0), 0.6);
	float lip = (lower > 0.5 ? inside(bot - f.y) : inside(f.y - top)) * (1.0 - smoothstep(0.96, 1.04, abs(mx)));
	lip *= step(MOUTH_Y - 0.012, f.y) * step(f.y, MOUTH_Y + 0.012);
	vec3 lc = mix(lips_col, lips_dark_col, smoothstep(0.0032, 0.0, abs(f.y - MOUTH_Y)) * 0.5 + smoothstep(0.55, 1.0, abs(mx)) * 0.35);
	lc *= lower > 0.5 ? 1.08 : 0.88;
	c = mix(c, lc, lip);
	float gloss = exp(-pow((f.x + 0.002) / 0.0045, 2.0) - pow((f.y - MOUTH_Y + 0.0042) / 0.0014, 2.0)) * step(0.5, lower);
	c = mix(c, vec3(0.95, 0.85, 1.0), gloss * 0.3);
	if (lip > 0.5) { rough = 0.28; spec = 0.6; }
	// the line, and the corners tucked up a touch (a faint knowing smile)
	float line = band(f.y - MOUTH_Y, mix(0.0007, 0.0004, smoothstep(0.3, 1.0, abs(mx)))) * (1.0 - smoothstep(0.9, 0.99, abs(mx)));
	float tick = inside(seg_d(vec2(ax, f.y), vec2(MW * 0.97, MOUTH_Y + 0.0002), vec2(MW + 0.0013, MOUTH_Y + 0.0011)) - 0.0003) * (1.0 - lower)
		* (1.0 - smoothstep(0.05, 0.4, mouth_open));
	c = mix(c, lips_dark_col * 0.6, line * 0.9 * step(abs(f.y - MOUTH_Y), 0.004));
	c = mix(c, mix(c, lips_dark_col, 0.6), tick);
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.52;
	float spec = 0.35;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	vec3 inner = vec3(0.0);
	float rim = 0.3;
	float alpha = 1.0;
	vec3 vn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 q = rp - DC;
	if (part < 1.5) {
		c = skin_col * (0.96 + 0.06 * n3(rp * 160.0));
		back = skin_col * vec3(0.3, 0.8, 0.9) * 0.4;
		if (q.y > -0.175 && q.z > 0.02 && abs(q.x) < 0.135) {
			c = face(c, rp, part, rough, spec, emit);
		} else {
			c = mix(c, skin_deep_col, 0.62);
		}
		// the neck goes back to the plain skin colour as it meets the body (the outfit's skin is the same `skin`)
		// (shaded as deeplure.gd's BODY_SHADER shades her skin: sheen to teal at grazing angles, a glow from within)
		float nb = smoothstep(1.995, 1.94, mp.y);
		float ndv = clamp(dot(vn, normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz)), 0.0, 1.0);
		float fres = pow(1.0 - ndv, 2.0);
		vec3 bc = mix(skin_col * (1.04 + 0.1 * n3(mp * 140.0)), teal_col * 0.95, fres * 0.4);
		c = mix(c, bc, nb);
		rough = mix(rough, 0.45, nb);
		spec = mix(spec, 0.38, nb);
		rim = mix(rim, 0.4, nb);
		back = mix(back, skin_col * 0.18, nb);
		inner = skin_col * vec3(0.55, 0.95, 1.0) * (0.45 + 0.25 * fres) * nb;
		// gills: three faint slits each side of the neck, a glow deep in each
		float zc = -0.006 + 0.012 * (mp.y - 1.84) / 0.2;
		float ang = atan(abs(mp.x), mp.z - zc);
		if (mp.y < 2.03 && mp.y > 1.9 && length(vec2(mp.x, mp.z - zc)) < 0.09) {
			vec2 gp = vec2(ang * 0.066, mp.y);
			float gl = 0.0;
			for (int k = 0; k < 3; k++) {
				float a0 = 1.42 + 0.2 * float(k);
				vec2 ga = vec2(a0 * 0.066, 2.005 - 0.006 * float(k));
				vec2 gb = vec2((a0 - 0.28) * 0.066, 1.962 - 0.006 * float(k));
				gl = max(gl, inside(seg_d(gp, ga, gb) - mix(0.0011, 0.0004, abs(seg_h(gp, ga, gb) - 0.5) * 2.0)));
			}
			c = mix(c, skin_deep_col * 0.45, gl * 0.85);
			emit += glow_col * gl * 0.08;
		}
		// the hairline painted under the cap's edge
		if (q.y > -0.14) {
			float az = atan(abs(q.x), q.z);
			float line = hairline(az);
			float hl = smoothstep(line - 0.006, line + 0.001, q.y + 0.002 * (0.5 + 0.5 * sin(az * 380.0)));
			c = mix(c, hair_dark_col, hl);
		}
		rim = 0.35;
	} else if (part < 3.5) {
		// the lips' inner linings: plum at the lip, dark wine further in
		c = mix(lips_col * 0.9, lips_dark_col * 0.7, smoothstep(0.0, 0.6, UV.y));
		rough = 0.3;
		spec = 0.5;
		rim = 0.0;
	} else if (part < 4.5) {
		// the throat: near black, plum low down, a faint glow deep in it
		float y = (rp.y - DC.y) / FS;
		c = mix(throat_col, lips_dark_col * 0.9, smoothstep(MOUTH_Y - 0.004, MOUTH_Y - 0.014, y) * 0.7);
		emit += glow_col * 0.05 * exp(-pow(rp.x / 0.006, 2.0) - pow((y - MOUTH_Y + 0.002) / 0.005, 2.0));
		rough = 0.95;
		spec = 0.05;
		rim = 0.0;
	} else if (part < 6.5) {
		// needle teeth: pearly, their points faintly see-through cyan
		float y = (rp.y - DC.y) / FS - MOUTH_Y;
		float tip = part < 5.5 ? smoothstep(0.002, -0.0012, y) : smoothstep(-0.003, 0.0006, y);
		c = mix(teeth_col, glow_col * 0.85, tip * 0.5);
		emit += glow_col * tip * 0.06;
		rough = 0.18;
		spec = 0.75;
		back = teeth_col * 0.3;
		rim = 0.1;
	} else if (part < 7.5) {
		// a fin ear: skin at the root into a teal membrane, lighter rays, a glowing rim
		float an = UV.x;
		float rho = UV.y;
		float ray = 0.0;
		for (int k = 0; k < 4; k++) { ray = max(ray, exp(-pow((an - RAYS[k]) / 0.022, 2.0))); }
		vec3 mem = mix(skin_col, fin_col, smoothstep(0.05, 0.45, rho));
		mem = mix(mem, skin_deep_col, 0.3 * (1.0 - ray) * smoothstep(0.3, 0.9, rho));
		mem *= 0.9 + 0.12 * sin(an * 120.0 + rho * 6.0);
		c = mix(mem, skin_light_col, ray * 0.45 * smoothstep(0.05, 0.3, rho));
		float edge = smoothstep(0.78, 1.0, rho);
		emit += glow_col * edge * (0.12 + 0.1 * sin(TIME * 0.8 - an * 6.0)) + glow_col * ray * smoothstep(0.85, 1.0, rho) * 0.2;
		back = fin_col * 0.9;
		rough = 0.35;
		spec = 0.5;
		rim = 0.5;
	} else if (part < 8.5) {
		// the cap: broad indigo blades falling from the parting, fine strands, an iridescent sheen
		vec3 nq = normalize(q);
		float s = atan(nq.x, nq.y + 0.55) * CAP_BLADES + 0.12 * sin(nq.z * 5.0);
		float lf = fract(s);
		float groove = 1.0 - (1.0 - smoothstep(0.0, 0.22, min(lf, 1.0 - lf))) * 0.3;
		float fine = 0.5 + 0.5 * sin(s * 6.2832 * 3.0 + n3(rp * 70.0) * 2.0);
		fine = mix(fine, 0.5, smoothstep(0.3, 1.2, fwidth(s * 3.0)));
		float tone = 0.88 + 0.22 * h3(vec3(floor(s), 4.0, 2.0));
		float az = atan(abs(q.x), q.z);
		float root = smoothstep(0.0, 0.035, q.y - hairline(az));
		vec3 hc = mix(hair_dark_col, hair_col, 0.3 + 0.5 * root) * groove * tone * (0.93 + 0.1 * fine);
		hc *= 1.0 - 0.35 * exp(-pow(q.x / 0.006, 2.0)) * smoothstep(0.0, 0.06, q.z);
		float sh = smoothstep(0.25, 0.6, vn.y) * (1.0 - smoothstep(0.7, 0.95, vn.y));
		float ir = 0.5 + 0.5 * sin(vn.x * 5.0 + rp.y * 40.0 + TIME * 0.3);
		hc = mix(hc, hair_light_col * mix(vec3(0.7, 0.85, 1.0), vec3(0.85, 0.75, 1.0), ir), sh * (0.2 + 0.25 * fine));
		hc = mix(hc, hair_dark_col, (1.0 - smoothstep(0.004, 0.02, q.y - hairline(az))) * 0.6);
		c = hc;
		rough = 0.55;
		spec = 0.3;
		back = hair_col * 0.2;
		rim = 0.3;
	} else {
		// a kelp ribbon: indigo at the root, a lighter midrib, fine rays slanting out to the ruffled edges, fading toward
		// the tip into a translucent glowing cyan; a few photophores along the edges pulse in a slow wave down it
		float t = UV.y;
		float v = UV.x * 2.0 - 1.0;
		float seed = vcol.r;
		float len = vcol.g;
		vec3 hc = mix(mix(hair_dark_col, hair_col, 0.45), hair_col, smoothstep(0.0, 0.3, t));
		hc = mix(hc, mix(hair_col, hair_tip_col, 0.75), smoothstep(0.45, 1.0, t));
		float rib = exp(-pow(v / 0.09, 2.0));
		float rays = 0.5 + 0.5 * sin(t * len * 300.0 - abs(v) * 10.0 + seed * 20.0);
		hc *= 0.82 + 0.24 * rays * (1.0 - rib);
		hc = mix(hc, hair_light_col, rib * 0.22);
		float edge = smoothstep(0.55, 1.0, abs(v));
		hc = mix(hc, hair_tip_col, edge * 0.25 * smoothstep(0.1, 0.6, t));
		if (!FRONT_FACING) { hc *= 0.8; }
		float sh = pow(1.0 - abs(dot(vn, normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz))), 2.0);
		hc = mix(hc, hair_light_col, sh * 0.25);
		alpha = mix(1.0, 0.3, smoothstep(0.45, 1.0, t)) * (1.0 - 0.3 * edge * smoothstep(0.2, 0.7, t));
		emit += hair_tip_col * (0.03 + 0.28 * smoothstep(0.5, 1.0, t)) * (0.7 + 0.3 * edge);
		float along = t * len / 0.03;
		float dot_i = floor(along);
		float dd = length(vec2((fract(along) - 0.5) * 0.03, (abs(v) - 0.82) * 0.018));
		float wave = 0.5 + 0.5 * sin(TIME * 0.9 - dot_i * 0.8 + seed * 13.0);
		float ph = inside(dd - 0.0011) * step(0.35, t) * step(0.5, h3(vec3(dot_i, seed * 31.0, sign(v))));
		hc = mix(hc, glow_col, ph * 0.8);
		emit += glow_col * ph * (0.25 + 0.75 * wave * wave);
		c = hc;
		rough = 0.42;
		spec = 0.32;
		back = hair_tip_col * 0.5;
		rim = 0.4;
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2)) + pow(inner, vec3(2.2));
	BACKLIGHT = pow(back, vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.6;
#ifdef RIBBONS
	ALPHA = alpha;
#endif
}
"""
