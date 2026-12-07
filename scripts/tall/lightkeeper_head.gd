# The Lighthouse Keeper's head on the tall body (her outfit is scripts/tall/lightkeeper.gd): a warm, weather-kissed
# young woman's face, ears and neck, and sun-streaked strawberry-copper hair swept back off her face into one loose,
# windswept braid that falls forward over her left shoulder. Built on tall_kit.gd like sara_head.gd (whose public
# interface this mirrors exactly), every piece skinned by a Bag. Model space at rest: KayKit units, +Z her front, +X
# her left.
#
# The face: an oval with real contours, unlike Sara's long heart or the Tree-topper's egg: the skull narrowing over the
# temples, cheekbones, full apples of the cheeks (she is smiling), a jaw tapering gently to an angle under each ear and
# a natural, softly rounded chin (a U, not a point); a short upturned button nose; soft, tapered, gently arched copper
# brows painted as fine hairs; slightly close-set almond eyes in sea-green, the lower lids lifted by her smile; a soft
# smile, just parted on her top teeth, with dimples. Painted per pixel by SHADER in the head's rest space: freckles
# across her nose and cheeks, rosy wind-bitten cheeks, nose tip and ear tips.
# The hair: real locks over an under-layer (the shade of the hair beneath, which shows between them). A parting on her
# left; her front hair sweeps across her forehead toward her right brow and back over her right temple, tapered locks
# lying over a soft swept volume; the rest is drawn back in overlapping locks (two layers) along great circles to a low
# gather behind her left ear, the locks from her temples lifted over her ears (they show), from which a loose
# three-strand plait (figure-eight strands, so they interweave) falls over her left shoulder to her bust, tied with
# navy-and-cream fisherman's twine and ending in a soft tuft. Windswept: a wavy tendril falling by her right cheek, a
# curl the wind lifts over her right temple, and a few soft, tapered flyaways. Every lock is shaded as fine strands
# running along it (each its own tone, the odd sun-bleached one) with a Kajiya-Kay sheen across them.
# What moves (vertex shader, from rest positions in CUSTOM0, no scripts or particles): the tendril bobs, the lifted
# curl nods, the flyaways and the braid's tuft flutter in the wind. The braid itself follows the bones (the head at its
# root, the body's own rule below), so it stays on her shoulder.
#
#   add(sk, role, palette)  the head, neck, hair and braid on the skeleton (palette overrides PALETTE keys)
#   hull()                  head and hair points above y 1.97 in head-bone space (crowns, halos, horns fit to it)
#   ANCHORS                 model-space rest points for the outfits (see the note on ANCHORS)
#   braid_path()            the braid's centre line in model space at rest, and braid_r(f) its radius (to keep
#                           collars, lapels and straps clear of it)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const JS = preload("res://scripts/tall/jaw_sculpt.gd")
const F = preload("res://scripts/tall/tall_figure.gd")

# As sara_head.gd: everything but the neck and the braid is BUILT in a design space (head centre DC) and grown GROW
# times about PIVOT (above the crown), so the chin comes down toward the neck. The shader shrinks rest positions back.
const FS := 1.0                           # (kept for the interface: her features are drawn at 1.0)
const DC := Vector3(0.0, 2.1015, 0.014)    # the head's centre in design space
const DR := Vector3(0.116, 0.166, 0.148)   # its half sizes
# The neck (not grown): [y, radius] from 1.84 to 2.04, each ring centred at z -0.006 + 0.012 * (y - 1.84) / 0.2, its
# depth radius * 1.05. The same as tall_figure.gd's NECK (the body's torso is fitted round it).
const NECK := [[1.84, 0.083], [1.9, 0.078], [1.918, 0.0665], [1.95, 0.0635], [2.04, 0.063]]
const GROW := 1.05
const PIVOT := Vector3(0.0, 2.4, 0.014)
const HEAD_C := PIVOT + (DC - PIVOT) * GROW          # the head's centre as built: (0, 2.0866, 0.014)
const HEAD_R := DR * GROW


# A design-space point where it ends up.
static func grow(p: Vector3) -> Vector3:
	return PIVOT + (p - PIVOT) * GROW


# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#f3c8a4",
	"hair": "#e2aa78", "hair_dark": "#a3613d", "hair_light": "#fde4ba",
	"eyes": "#3e9f8a", "eyes_ring": "#1b4a47",
	"brows": "#a35d35", "lashes": "#3b2317", "lids": "#c98f7c",
	"lips": "#d0706a", "blush": "#ee8676", "freckles": "#b9683f",
	"teeth": "#fbf4ea", "mouth": "#7b2e34",
	"twine": "#2d3f68", "twine_light": "#efe4cc",
}

# Model-space rest points the outfits use, as built (measured by tools/_lkhead_view.gd --measure).
#   tie_l   where her hair gathers into the braid, on the cap behind her left ear (the braid starts here)
#   tie_r   its mirror behind her right ear: nothing is tied there (a hair pin or comb could go here)
#   ear_l / ear_r   the earlobes
#   crown   the top of the hair (halos sit over it)
#   nape    where the back hairline meets the neck (on the neck's skin, which is outside the skull there)
#   brow    the middle of her forehead between the brows, on the skin
const ANCHORS := {
	"tie_l": Vector3(0.061, 2.0291, -0.068),
	"tie_r": Vector3(-0.0599, 2.03, -0.067),
	"ear_l": Vector3(0.1134, 2.0348, -0.0061),
	"ear_r": Vector3(-0.1134, 2.0348, -0.0061),
	"crown": Vector3(0.0, 2.2646, 0.014),
	"nape": Vector3(0.0, 2.0206, -0.0456),
	"brow": Vector3(0.0, 2.127, 0.1659),
}

# Part ids (CUSTOM0.w): what SHADER paints and how the vertex shader moves it.
const P_SKIN := 0.0
const P_HAIR := 1.0      # still: the cap and the swept fringe
const P_BRAID := 2.0     # the braid (model space, not grown); its tuft below the tie flutters
const P_TEND := 3.0      # the tendril by her right cheek: bobs
const P_CURL := 4.0      # the curl lifted over her right temple: nods
const P_TIE := 5.0       # the twine round the braid (model space)
const P_FLY := 6.0       # flyaway strands: flutter

const EYE := Vector2(0.0415, 0.0085)    # an eye's middle from DC (x out from the nose): a touch closer set
const EYE_W := 0.025                      # an eye's half width
const PART_X := 0.0                      # (no parting: her hair is swept straight back)
const TIE_DIR := Vector3(0.6, -0.56, -0.57)   # which way the braid's gather is from DC (her left; tie(-1) mirrors it)
const EAR := Vector3(0.107, -0.022, -0.026)   # an ear's middle from DC (her left)
const CURL_ROOT := Vector3(-0.098, 0.088, 0.03)   # where the lifted curl grows, from DC (her right temple)
const TEND_ROOT := Vector3(0.098, 0.045, 0.052)  # where a tendril leaves the hair, from DC (her left; x mirrored)
const WIND := Vector3(0.35, 0.12, -0.93)          # the sea wind's way through her hair (back and to her left)

# The hairline: its height (from DC) by the angle round the head (0 the front, PI the back). A clean swept-back line:
# high on the forehead, rounding down at the temples to a point in front of each ear, up behind the ear, low at the nape.
const HAIRLINE := [[0.0, 0.079], [0.45, 0.076], [0.85, 0.062], [1.12, 0.036], [1.3, 0.012], [1.42, 0.006], [1.6, 0.03],
		[1.85, 0.03], [2.1, 0.0], [2.4, -0.05], [2.75, -0.07], [3.1416, -0.076]]

# Where the face's features are (from DC): the nose tip, the line between the lips at the middle, the chin.
const NOSE_Y := -0.0305
const MOUTH_Y := -0.0605
const MOUTH_W := 0.0182    # the mouth's half width
const SMILE := 0.0046      # how far its corners turn up
const CHIN_Y := -0.1115
# How much fuller the chin is filled out (see _head_r): its last few centimetres, and the jaw up to the ears; and the
# chin's lowest point (design space).
const CHIN_TIP := 0.55
const CHIN_FILL := 0.12
const CHIN_LO := -0.117

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var _r := role   # (the same head for both teams)
	var one := material(false, palette)
	var two := material(true, palette)
	K.put(sk, "LkHead_Skin", _skin_mesh(), one)
	K.put(sk, "LkHead_Hair", _hair_mesh(), one)
	K.put(sk, "LkHead_Braid", _braid_mesh(), one)
	K.put(sk, "LkHead_Wisps", _wisp_mesh(), two)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	_skin_mesh()
	_hair_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for key in ["skin_pts", "cap_pts", "wave_pts"]:
		for d: Vector3 in (_cache[key] as PackedVector3Array):
			var p := grow(d)
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache["hull"] = out
	return out


# The tie point of side s (1 her left: the braid's gather; -1 its mirror) in design space, and its outward direction.
static func tie(s: float) -> Array:
	var d := (TIE_DIR * Vector3(s, 1, 1)).normalized()
	return [DC + _cap_r(d), d]


# The kit smooths normals over points that round to the same quarter-millimetre. On the finest pieces (a flyaway's
# tip, the braid's strand ends and twine) that merges points from opposite sides of the tube, so a vertex's normal
# can point against its neighbours': the normal interpolated across such a triangle passes through zero, the engine
# normalizes it to NaN before the shader runs, and the lighting blows up (a white blob round a black dot). Here any
# vertex whose smoothed normal disagrees with its own faces takes the normal of its own faces instead.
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
	# Where a fine tube pinches or twists (a flattened flyaway's end, a braid strand tucked under its neighbour) even
	# that can leave a triangle whose three normals face apart. Tilt such a triangle's normals toward its face (each
	# then within 30 degrees of it, so their blend never nears zero), and again for any neighbour that upsets.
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
				continue   # (no area: never drawn)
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


# How near the blend of three normals comes to zero (the shortest vector across their triangle, sampled).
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


# The smile's line between the lips at x (from DC): curving up to the corners.
static func smile_y(x: float) -> float:
	var m := clampf(x / MOUTH_W, -1.3, 1.3)
	return MOUTH_Y + SMILE * m * m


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


# The head's surface the way `d` points (from DC). A round-cheeked soft oval: the widest through the cheekbones, a
# full, gently squared jaw with a real angle under each ear, rounding into a natural soft chin (a broad U, not a
# point); the apples of the cheeks full (she is smiling), a soft hollow under the cheekbones toward the jaw; temples;
# a brow ridge over shallow sockets; a short button nose (a low scooped bridge, a round upturned tip, broad wings);
# a wide smile with a thin upper lip, a fuller lower one, the mouth just open between them, a dimple at each corner.
static func _head_r(d: Vector3) -> Vector3:
	return JS.sculpt(_head_r0(d), JAW)


# Her lower jaw (Sara, Dec 7: the chins were too weak, the mouth running straight into the neck): a real angle under
# each ear (about 126 degrees in profile), a jawline tapering from her round cheeks to a soft round chin a little
# behind her lower lip, a clean under-chin back to the neck. Design units from DC (see jaw_sculpt.gd).
const JAW := {
	"gon": Vector2(-0.012, -0.0713), "con": Vector2(-0.0244, -0.0249),
	"chin": Vector3(0.0, -0.099, 0.107), "chin_r": Vector3(0.023, 0.018, 0.019),
	"gw": 0.072, "cw": 0.015, "cheek_w": 0.115, "cheek_h": 0.05, "k": 0.01, "kc": 0.016, "ko": 0.01,
	"top": -0.015, "back": -0.06,
}


static func _head_r0(d: Vector3) -> Vector3:
	var p := Vector3(d.x * DR.x, d.y * DR.y * (0.85 if d.y < 0.0 else 0.955), d.z * DR.z)
	var front := smoothstep(-0.3, 0.7, d.z)
	var back := smoothstep(0.1, -0.7, d.z)
	# the skull: flatter sides, a full round back of the head, narrowing over the temples to the crown (an oval from
	# the front, not a moon)
	var sq := absf(d.x) * absf(d.z) * 4.0
	p.x *= 1.0 + 0.05 * sq * smoothstep(-0.3, 0.2, d.y) - 0.04 * smoothstep(0.6, 0.95, absf(d.x)) * smoothstep(-0.2, 0.5, d.y)
	p.x *= 1.0 - 0.075 * smoothstep(0.0, 0.75, d.y)
	p.z *= 1.0 + 0.07 * back * exp(-pow((d.y - 0.12) / 0.45, 2.0))
	p.z *= 1.0 - 0.2 * back * smoothstep(-0.25, -0.85, d.y)
	# the forehead: rounder than Sara's (it shows: her hair is swept off it)
	p.z *= 1.0 - 0.025 * front * smoothstep(0.3, 0.8, d.y)
	# temples
	p.x *= 1.0 - 0.06 * exp(-pow((absf(d.x) - 0.72) / 0.18, 2.0) - pow((d.y - 0.3) / 0.22, 2.0)) * smoothstep(-0.1, 0.4, d.z)
	# the jaw: tapering gently from the cheekbones, easing off low down into a soft round chin
	var low := clampf(-d.y / 0.95, 0.0, 1.0)
	var nar := pow(smoothstep(0.04, 1.0, low), 1.1)
	p.x *= 1.0 - 0.51 * nar * (0.55 + 0.45 * front) - 0.05 * pow(low, 3.0) * front
	# (slimmer below the cheekbones from the front, so the face tapers clearly to the chin)
	p.x *= 1.0 - 0.065 * smoothstep(0.06, 0.42, low) * (0.55 + 0.45 * front)
	p.z *= 1.0 - 0.08 * pow(low, 2.0) * front
	# the jaw's underside rises from the chin back to the angle of the jaw under each ear
	var lift_u := smoothstep(0.66, -0.2, d.z) * (1.0 - 0.55 * smoothstep(0.4, 0.8, absf(d.x)) * smoothstep(-0.15, 0.2, d.z))
	p.y *= 1.0 - 0.5 * lift_u * smoothstep(-0.2, -0.8, d.y)
	# the angle of the jaw: a little fuller out under the ear, so the jawline reads from the side and three-quarter
	var jaw := exp(-pow((d.y + 0.6) / 0.26, 2.0)) * exp(-pow((d.z - 0.15) / 0.45, 2.0))
	p.x += 0.0045 * signf(d.x) * jaw * smoothstep(0.2, 0.6, absf(d.x))
	# ... and the chin filled out into a broad U (Ted, Dec 6 night: "the chins are still too pointy - it makes the faces
	# all look weird. Can we possibly round it out a little more - just not to the extent that it was before?"). Hers
	# was a small point under a full jaw, so most of it goes to the last few centimetres (CHIN_TIP), a little more up
	# the jaw toward the ears (CHIN_FILL). Wider only (the chin stays as low, the features keep their places), and only
	# the front and sides: not under the ears, round the neck or behind; the tip's share only on the chin itself (out
	# under the jaw it pushed the jaw's underside out past the neck, and from the side she had jowls).
	# (tools/_r3c_profile.gd prints the outline.)
	var tip := CHIN_TIP * (1.0 - smoothstep(CHIN_LO, CHIN_LO + 0.07, p.y)) * smoothstep(0.25, 0.65, d.z)
	p.x *= 1.0 + tip + CHIN_FILL * (1.0 - smoothstep(CHIN_LO, -0.01, p.y)) * smoothstep(-0.3, 0.35, d.z)
	if d.z > 0.0:
		p.z *= 1.0 - 0.07 * smoothstep(0.35, 0.95, absf(d.x))
		var f := smoothstep(0.25, 0.75, d.z)
		var x := p.x
		var y := p.y
		var ax := absf(x)
		var z := 0.0
		# the nose: a low bridge scooping from between the eyes to a round tip that turns up; broad soft wings
		var nb := smoothstep(0.015, -0.001, y) * smoothstep(NOSE_Y - 0.004, NOSE_Y + 0.008, y)
		var rise := smoothstep(0.001, NOSE_Y + 0.004, y)
		z += (0.0012 + 0.0046 * rise * rise) * exp(-pow(x / 0.0095, 2.0)) * nb
		z += 0.0078 * g2(x, y - NOSE_Y - 0.0015, 0.0088, 0.0074)                                    # the round tip
		z += 0.0034 * (g2(x - 0.0112, y - NOSE_Y + 0.0035, 0.0062, 0.0052) + g2(x + 0.0112, y - NOSE_Y + 0.0035, 0.0062, 0.0052))   # wings
		z -= 0.0012 * g2(x, y - NOSE_Y + 0.0098, 0.013, 0.0026)                                      # tucked under it
		# the philtrum: two soft ridges from under the nose to the lip
		var ph := smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.013, y) * smoothstep(MOUTH_Y + 0.004, MOUTH_Y + 0.009, y)
		z += 0.0009 * exp(-pow((ax - 0.0036) / 0.0018, 2.0)) * ph - 0.0005 * exp(-pow(x / 0.002, 2.0)) * ph
		# the smile: lips along its curve, the mouth just open between them, cheeks pushed up at its corners
		var my := smile_y(x)
		var mw := 1.0 - smoothstep(0.85, 1.12, ax / MOUTH_W)
		z += 0.0026 * exp(-pow((y - my - 0.0034) / 0.0026, 2.0)) * exp(-pow(x / 0.017, 4.0))                     # upper lip
		z += 0.0042 * exp(-pow((y - my + 0.0062) / 0.0036, 2.0)) * exp(-pow(x / 0.0148, 4.0))                    # lower lip
		z -= 0.0015 * exp(-pow((y - my + 0.0012) / 0.002, 2.0)) * mw                                               # the opening
		z -= 0.0022 * g2(x, y - my + 0.0165, 0.015, 0.0036)                                                        # under the lip
		z -= 0.0013 * (g2(ax - MOUTH_W - 0.0035, y - smile_y(MOUTH_W) - 0.001, 0.0028, 0.0034))                   # dimples
		z += 0.0016 * g2(ax - MOUTH_W - 0.004, y - my - 0.008, 0.008, 0.009)                                       # (the smile's cheek)
		# the chin: a broad soft round, no point
		z += 0.0088 * g2(x, y - CHIN_Y, 0.025, 0.017)
		# the mouth and chin carried forward of the cheeks (a grown woman's profile, not a baby's)
		z += 0.0085 * g2(x, y + 0.075, 0.04, 0.038)
		# the eyes: a gentle brow ridge over shallow sockets, the eyeballs rounding the lids out
		z -= 0.0066 * g2(ax - EYE.x, y - EYE.y, 0.024, 0.016)
		z += 0.0048 * g2(ax - EYE.x, y - EYE.y, 0.016, 0.0105)
		z += 0.0036 * g2(ax - EYE.x * 0.9, y - EYE.y - 0.031, 0.034, 0.009)
		z -= 0.0007 * g2(x, y - EYE.y - 0.006, 0.012, 0.01)
		# full apples of the cheeks (lifted by the smile), a cheekbone running back to the temple, a soft hollow under
		z += 0.0056 * g2(ax - 0.053, y + 0.021, 0.022, 0.018)
		z += 0.0036 * g2(ax - 0.074, y + 0.003, 0.02, 0.011)
		p.x += 0.0036 * signf(x) * g2(ax - 0.074, y + 0.006, 0.026, 0.02)
		z -= 0.003 * g2(ax - 0.066, y + 0.06, 0.02, 0.02)
		p.z += z * f
	return p


# Hair (1) or skin (0) over the head: the hairline's height by the angle round the head.
static func _hairline(p: Vector3) -> float:
	return K.profile(HAIRLINE, atan2(absf(p.x), p.z))


# The braid's gather (her left), as a direction from DC.
static func _gather() -> Vector3:
	return TIE_DIR.normalized()


# Round the gather: (theta from it, phi round it). Her hair is drawn back along great circles that meet at the braid's
# gather behind her left ear and fan out from the opposite point, up on her right temple under the swept fringe.
static func _gather_frame() -> Array:
	var ax := _gather()
	var e1 := ax.cross(Vector3.UP).normalized()
	return [ax, e1, ax.cross(e1)]


static func _polar(d: Vector3) -> Vector2:
	var f := _gather_frame()
	var ax: Vector3 = f[0]
	var vv := d - ax * d.dot(ax)
	return Vector2(acos(clampf(d.dot(ax), -1.0, 1.0)), atan2(vv.dot(f[2]), vv.dot(f[1])))


static func _from_polar(th: float, phi: float) -> Vector3:
	var f := _gather_frame()
	return (f[0] as Vector3) * cos(th) + ((f[1] as Vector3) * cos(phi) + (f[2] as Vector3) * sin(phi)) * sin(th)


# The hair's under-layer (the locks lie on it; it shows between them as the shade of the hair beneath): close at the
# sides and back, a little fuller over the crown and under the fringe, gathered up at the braid.
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_r(d)
	var line := _hairline(p)
	var m := smoothstep(line - 0.008, line + 0.008, p.y + 0.0081)
	var vol := 0.005 + 0.006 * smoothstep(-0.3, 0.9, d.y)
	vol += 0.006 * smoothstep(0.05, 0.75, d.z) * smoothstep(line, line + 0.026, p.y)
	vol += 0.011 * exp(-(d - _gather()).length_squared() / 0.06)
	vol *= lerpf(0.15, 1.0, smoothstep(line, line + 0.03, p.y))
	return p + d * lerpf(-0.012, vol, m)


# The hair over the head: a grid from the hairline (its lowest row lies on it, tucked to the skin) up to the crown.
static func _cap(b, lat: int, lon: int) -> void:
	var rows := []
	var pts := PackedVector3Array()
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
			var d := dir * cos(e) + Vector3.UP * sin(e)
			var p: Vector3 = DC + _cap_r(d)
			rows[i].append(p)
			pts.append(p)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)
	_cache["cap_pts"] = pts


# A point over the head the way `q` points (from DC), `lift` above the hair (or the skin, where that's further out).
static func _over(q: Vector3, lift: float) -> Vector3:
	var d := q.normalized()
	var a := _head_r(d)
	var c := _cap_r(d)
	return DC + (a if a.length() > c.length() else c) + d * lift


# A lock along `path`: an oval section `w(t)` wide and `h(t)` thick, the flat side facing `up0` at its start.
static func _lock(b, path: Array, up0: Vector3, sides: int, w: Callable, h: Callable) -> void:
	var cnt := path.size()
	b.sweep(path, up0, sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var a := TAU * j / sides
		var ww: float = w.call(t)
		var hh: float = h.call(t)
		return Vector2(cos(a) * ww * 0.5, sin(a) * hh * 0.5), true)


static func _slerp(a: Vector3, b: Vector3, t: float) -> Vector3:
	return a.normalized().slerp(b.normalized(), t)


# ---------------- the head: skin, ears, neck ----------------

static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_SKIN)
	_shell(b, DC, 44, 58, _head_r, "skin_pts", 1.6)
	for s: float in [-1.0, 1.0]:
		b.group()
		_ear(b, s)
	_grow(b, 0)
	# the neck, down into the shoulders (built where it is: not grown), flaring into the torso's top at y 1.9
	b.group()
	b.use(["chest", "head"])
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
	_cache["skin"] = _renormal(b.commit())
	return _cache["skin"]


# Grow a bag's vertices from `from` on out of design space (see GROW).
static func _grow(b, from: int) -> void:
	for i in range(from, b.v.size()):
		b.v[i] = grow(b.v[i])


# An ear (they show: her hair is drawn back behind them): turned out and a little forward, the top leaning back; a
# rolled rim, a soft bowl inside it, a round lobe.
static func _ear(b, s: float) -> void:
	var c := DC + EAR * Vector3(s, 1, 1)
	var out := Vector3(s, 0.0, 0.32).normalized()
	var up := Vector3(0.0, 1.0, -0.24).normalized()
	up = (up - out * up.dot(out)).normalized()
	var fwd := out.cross(up) * s
	b.blob(c, 9, 12, func(d: Vector3) -> Vector3:
		var u := d.x * s          # out
		var v := d.y              # up
		var w := d.z              # forward
		var lobe := lerpf(0.74, 1.0, smoothstep(-0.9, 0.1, v))
		var rr := v * v + w * w
		var bowl := 0.0052 * maxf(0.0, 1.0 - rr / 0.5) if u > 0.0 else 0.0
		var rim := 0.0012 * exp(-pow((rr - 0.75) / 0.12, 2.0)) if u > 0.0 else 0.0
		return out * (u * 0.0115 - bowl + rim + 0.003) + up * (v * 0.028) + fwd * (w * 0.0165 * lobe))


# ---------------- the hair over her head ----------------

static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0, 0, 0, 0), P_HAIR)
	_cap(b, 16, 48)
	_wave(b)
	_tendril(b, -1.0)
	_curl(b)
	_grow(b, 0)
	_cache["hair"] = _renormal(b.commit())
	return _cache["hair"]


# The swept fringe: from a parting on her left, her front hair sweeps across her forehead in one soft wave, dipping
# toward her right brow, and back over her right temple, where it tucks into the hair above her ear. FRINGE_LOCKS
# tapered locks side by side, overlapping, each rising out of the parting and thinning to a tucked point.
const FRINGE_LOCKS := 7


# The sweep's path for column u (0 its front edge, over her brow .. 1 back by the crown), as directions from DC.
static func _sweep_dirs(u: float) -> Array:
	var root := Vector3(0.3, lerpf(0.53, 0.97, u), lerpf(0.8, 0.1, u)).normalized()
	var mid := Vector3(lerpf(-0.36, -0.6, u), lerpf(0.31, 0.8, u), lerpf(0.88, 0.25, u)).normalized()
	var tip := Vector3(-0.94, lerpf(0.2, 0.45, u), lerpf(0.3, -0.16, u)).normalized()
	var ctrl := [root, _slerp(root, mid, 0.5) + Vector3(0, 0.05, 0.02) * (1.0 - u), mid, _slerp(mid, tip, 0.55) + Vector3(0.0, 0.03, 0.0), tip]
	var out := []
	for v: Vector3 in K.spline(ctrl, 20):
		out.append(v.normalized())
	return out


# A lock lying on the hair: an arched strip along `path` (points on the under-layer) w[i] wide and h[i] high in the
# middle, its edges tucked down into the hair under it. UV.x across, UV.y along; UV2.x how exposed (0 at its tucked
# edges: the shade between two locks), UV2.y along.
static func _shingle(b, path: Array, w: Array, h: Array) -> void:
	var cnt := path.size()
	var rows := []
	var uvs := []
	var u2s := []
	for i in cnt:
		var t := float(i) / (cnt - 1)
		var p: Vector3 = path[i]
		var tg: Vector3 = ((path[mini(i + 1, cnt - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var up := p - DC
		up = (up - tg * up.dot(tg)).normalized()
		var sd := tg.cross(up).normalized()
		var row := []
		var ru := []
		var r2 := []
		for a: float in [-1.0, -0.38, 0.38, 1.0]:
			var prof := 1.0 - a * a
			row.append(p + sd * a * float(w[i]) * 0.5 + up * (float(h[i]) * pow(prof, 0.55) - 0.0042 * (1.0 - prof)))
			ru.append(Vector2(a * 0.5 + 0.5, t))
			r2.append(Vector2(pow(prof, 0.8), t))
		rows.append(row)
		uvs.append(ru)
		u2s.append(r2)
	b.grid(rows, func(q: Vector3) -> Vector3: return q - DC, false, uvs, u2s)


static func _wave(b) -> void:
	var all := PackedVector3Array()
	# ---- the fringe: a soft under-layer swept from the parting across her forehead to her right temple (the hair
	# beneath, rising out of the parting and sinking at the temple), and FRINGE_LOCKS tapered locks lying over it
	var cover := []     # [point, radius]: the locks over her head start where the fringe ends
	var cols := 18
	var rows := 16
	var top := []
	var bot := []
	var uvs := []
	var u2s := []
	for r in rows:
		top.append([])
		bot.append([])
		uvs.append([])
		u2s.append([])
	for c in cols:
		var u := float(c) / (cols - 1)
		var dirs := _sweep_dirs(u)
		for r in rows:
			var t := float(r) / (rows - 1)
			var d: Vector3 = dirs[int(round(t * (dirs.size() - 1)))]
			var lift := _sweep_lift(u, t)
			var th := 0.0075 * smoothstep(0.0, 0.12, t) * (1.0 - 0.45 * t)
			var p_top := _over(d, lift)
			top[r].append(p_top)
			bot[r].append(_over(d, lift - th))
			uvs[r].append(Vector2(u * 3.0, t))
			u2s[r].append(Vector2(0.45, t))
			cover.append([p_top, 0.011])
			all.append(p_top)
	var fc := DC + Vector3(-0.02, 0.09, 0.05)
	b.group()
	b.paint(Color(0.3, 0, 0, 0.6), P_HAIR)
	b.grid(top, func(p: Vector3) -> Vector3: return p - DC, false, uvs, u2s)
	b.group()
	b.grid(bot, func(p: Vector3) -> Vector3: return DC - p, false, uvs, u2s)
	for c in [0, cols - 1]:
		var a1 := []
		var a2 := []
		var uv1 := []
		var uv2a := []
		for r in rows:
			a1.append(top[r][c])
			a2.append(bot[r][c])
			uv1.append(uvs[r][c])
			uv2a.append(Vector2(0.3, float(r) / (rows - 1)))
		b.group()
		b.grid([a1, a2], func(p: Vector3) -> Vector3: return p - fc, false, [uv1, uv1], [uv2a, uv2a])
	# the locks over it: each along its own column of the sweep, wandering a little, overlapping its neighbours
	for k in FRINGE_LOCKS:
		var seed := K.hash1(k * 3.7 + 1.0)
		var u0 := lerpf(0.09, 0.9, float(k) / (FRINGE_LOCKS - 1))
		var n := 19
		var path := []
		var ws := []
		var hs := []
		for i in n:
			var t := lerpf(0.0, 0.97, float(i) / (n - 1))
			var u := u0 + 0.025 * sin(t * PI * 1.5 + seed * 6.0) * smoothstep(0.05, 0.35, t)
			var dirs := _sweep_dirs(u)
			var fi := t * (dirs.size() - 1)
			var d: Vector3 = (dirs[int(fi)] as Vector3).slerp(dirs[mini(int(fi) + 1, dirs.size() - 1)], fi - floorf(fi)).normalized()
			var wd := (0.034 + 0.008 * seed) * (0.5 + 0.5 * smoothstep(0.0, 0.3, t)) * (1.0 - 0.7 * smoothstep(0.6, 1.0, t))
			var hd := 0.0042 * (0.4 + 0.6 * smoothstep(0.0, 0.25, t)) * (1.0 - 0.5 * smoothstep(0.7, 1.0, t))
			var p := _over(d, _sweep_lift(clampf(u, 0.0, 1.0), t) + 0.0006 + 0.0007 * float(k % 2))
			path.append(p)
			ws.append(wd)
			hs.append(hd)
			all.append(p + (p - DC).normalized() * hd)
		b.group()
		b.paint(Color(seed, 0, 0, 0.6), P_HAIR)
		_shingle(b, path, ws, hs)
	# the locks from the parting on her left: drawn back over her left side, above her ear, to the gather
	b.paint(Color(0, 0, 0, 0.6), P_HAIR)
	for k in 5:
		var seed := K.hash1(k * 5.13 + 7.0)
		var root: Vector3 = _sweep_dirs(lerpf(0.04, 0.85, float(k) / 4.0))[0]
		root = (root + Vector3(0.004, 0.0, 0.0)).normalized()
		var end := _from_polar(0.24 + 0.05 * seed, _polar(root).y)
		var seg := []
		for s in 31:
			var d := _slerp(root, end, float(s) / 30.0)
			var tries := 0
			var hp := _head_r(d)
			while hp.y < _hairline(hp) + 0.002 and tries < 12 and float(s) < 24.0:
				d = (d + Vector3.UP * 0.04).normalized()
				hp = _head_r(d)
				tries += 1
			seg.append(d)
		_drawn(b, seg, seed, 0.0038, 1.5, 0.0042, all)
	# ---- the hair drawn back over her head: locks along great circles to the braid's gather, from where the fringe
	# ends (or the hairline) to the gather; a second, shorter layer over the gaps between the first
	b.paint(Color(0, 0, 0, 0.6), P_HAIR)
	for layer in 2:
		var cnt := 22 if layer == 0 else 11
		for k in cnt:
			var seed := K.hash1(k * 7.31 + layer * 13.7 + 3.0)
			var phi := TAU * (float(k) + 0.25 * (seed - 0.5)) / 22.0
			if layer == 1:
				phi = TAU * (float(k) * 2.0 + 1.0 + 0.3 * (seed - 0.5)) / 22.0
			var th_end := 0.2 + 0.05 * seed
			# walk from the gather out toward the far pole while the hair is there and the fringe isn't over it
			var steps := 64
			var seg := []
			var hidden := 0
			for s in steps + 1:
				var th := lerpf(th_end, PI - 0.05, float(s) / steps)
				# (each lock wanders a little either side of its great circle)
				var d := _from_polar(th, phi + 0.06 * sin(th * 3.5 + seed * 6.0) * smoothstep(0.3, 0.8, th))
				# off the hair (over an ear, below the hairline) it is lifted up over the head to where the hair is, so
				# the locks from her temples pass above her ears; where that's too far, the lock begins there. (Near
				# the gather it lies over the nape.)
				if th > 0.45:
					var need := -0.004 + 0.007 * K.hash1(phi * 9.0 + k)
					var tries := 0
					var hp := _head_r(d)
					while hp.y < _hairline(hp) + need and tries < 10:
						d = (d + Vector3.UP * 0.045).normalized()
						hp = _head_r(d)
						tries += 1
					if hp.y < _hairline(hp) + need:
						break
				var c := _over(d, 0.0)
				var under := false
				for cv: Array in cover:
					if c.distance_to(cv[0]) < float(cv[1]) * 0.85:
						under = true
						break
				if under:
					hidden += 1
					if hidden > 2:
						break
				seg.append(d)
			if layer == 1:
				# (the top layer: a shorter clump, starting a little way in from where the hair begins)
				var cut := int(seg.size() * (0.12 + 0.2 * seed))
				seg = seg.slice(0, maxi(seg.size() - cut, 0))
			if seg.size() < 6:
				continue
			seg.reverse()
			_drawn(b, seg, seed, (0.0016 + 0.0012 * seed) if layer == 0 else (0.0046 + 0.001 * seed), 1.55 if layer == 0 else 1.25,
					0.0042 if layer == 0 else 0.0036, all)
	_cache["wave_pts"] = all


# A lock drawn back over her head along `seg` (directions from DC, from its root to its end by the gather), evenly
# spaced along its length: as wide as the locks' spacing round the gather allows (times wfac), hmax high, `lift` over
# the under-layer (its root sunk into it).
static func _drawn(b, seg: Array, seed: float, lift: float, wfac: float, hmax: float, all: PackedVector3Array) -> void:
	if seg.size() < 6:
		return
	# (smoothed: where a lock was lifted over an ear its path has steps)
	seg = seg.duplicate()
	for pass_i in 6:
		var sm := seg.duplicate()
		for i in range(1, seg.size() - 1):
			sm[i] = ((seg[i - 1] as Vector3) + (seg[i] as Vector3) * 2.0 + (seg[i + 1] as Vector3)).normalized()
		seg = sm
	var dense := []
	for d: Vector3 in seg:
		dense.append(_over(d, 0.0))
	var lens := [0.0]
	for i in range(1, dense.size()):
		lens.append(float(lens[i - 1]) + (dense[i] as Vector3).distance_to(dense[i - 1]))
	var total: float = lens[-1]
	if total < 0.03:
		return
	var m := 19
	var path := []
	var ws := []
	var hs := []
	var j := 0
	for i in m + 1:
		var want := total * i / m
		while j < dense.size() - 2 and float(lens[j + 1]) < want:
			j += 1
		var f := clampf((want - float(lens[j])) / maxf(float(lens[j + 1]) - float(lens[j]), 1e-6), 0.0, 1.0)
		var dd: Vector3 = (seg[j] as Vector3).slerp(seg[j + 1], f).normalized()
		var t := float(i) / m
		var th := _polar(dd).x
		var wd := clampf(TAU * 0.135 * sin(th) / 22.0 * wfac, 0.011, 0.05)
		# (its root comes to a soft point, rising out of the hair beneath: no blunt ends along the hairline)
		wd *= (0.18 + 0.82 * smoothstep(0.0, 0.28, t)) * (1.0 - 0.3 * smoothstep(0.75, 1.0, t))
		var hd := hmax * (0.15 + 0.85 * smoothstep(0.0, 0.28, t)) * (1.0 - 0.35 * smoothstep(0.8, 1.0, t))
		var p := _over(dd, lift - 0.0035 * (1.0 - smoothstep(0.0, 0.22, t)))
		path.append(p)
		ws.append(wd)
		hs.append(hd)
		all.append(p + (p - DC).normalized() * hd)
	b.group()
	b.paint(Color(seed, 0, 0, 0.6), P_HAIR)
	_shingle(b, path, ws, hs)


# How far the fringe's under-layer lies over the hair at column u, row t (0 the parting .. 1 the temple): rising out
# of the parting, fullest over her brow, sinking again at the temple and along its back edge.
static func _sweep_lift(u: float, t: float) -> float:
	var back := smoothstep(0.75, 1.0, u)
	var body := smoothstep(-0.2, 0.25, t) * (1.0 - smoothstep(0.8, 0.99, t)) * (0.85 + 0.15 * sin(PI * t))
	return -0.0045 + (0.0105 - 0.004 * u) * body * (1.0 - back) + 0.004 * smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.15, 0.4, t)) * (1.0 - back)

# A tendril by her face: a loose wavy ribbon of hair from the temple, in front of the ear, down past the cheek, ending
# in a small curl. Only her right one is built (from under the sweep to her jaw); s = 1 would blow one back past her
# left ear.
static func _tendril(b, s: float) -> void:
	var right := s < 0.0
	var r := DC + TEND_ROOT * Vector3(s, 1, 1)
	var ctrl := []
	if right:
		ctrl = [r + Vector3(0.004, 0.012, 0.002), r, r + Vector3(-0.006, -0.035, 0.002), r + Vector3(-0.004, -0.075, 0.0), r + Vector3(-0.01, -0.11, -0.004), r + Vector3(-0.012, -0.135, -0.006)]
	else:
		ctrl = [r + Vector3(-0.004, 0.012, 0.002), r, r + Vector3(0.006, -0.03, -0.004), r + Vector3(0.012, -0.06, -0.022), r + Vector3(0.02, -0.078, -0.05), r + Vector3(0.028, -0.082, -0.075)]
	var sp := K.spline(ctrl, 22)
	var path := []
	for i in sp.size():
		var t := float(i) / (sp.size() - 1)
		var q: Vector3 = sp[i]
		# a soft wave, out from the cheek and back
		q += Vector3(s * 0.0045 * sin(t * TAU * 1.25 + 0.4), 0, 0.003 * sin(t * TAU * 1.25 + 1.6))
		# kept just off the face
		var o := _over(q - DC, 0.0)
		var need := (o - DC).length() + 0.003
		if (q - DC).length() < need:
			q = DC + (q - DC).normalized() * need
		path.append(q)
	# the curl at the end: forward (her right) or back (her left) and round
	var e: Vector3 = path[path.size() - 1]
	var tg: Vector3 = (e - (path[path.size() - 3] as Vector3)).normalized()
	var o2 := (Vector3(s * 0.5, 0, 0.8) if right else Vector3(s * 0.6, 0.2, -0.6)).normalized()
	o2 = (o2 - tg * o2.dot(tg)).normalized()
	for i in range(1, 10):
		var a := float(i) / 9.0 * 4.6
		var rr := 0.009 * (1.0 - 0.45 * float(i) / 9.0)
		path.append(e + tg * sin(a) * rr + o2 * (1.0 - cos(a)) * rr)
	b.group()
	b.use(K.HEAD)
	b.paint(Color(K.hash1(s * 4.0 + 9.0), 0, 0, 1), P_TEND)
	var outw := (Vector3(s, 0, 0.35)).normalized()
	_lock(b, path, outw, 6,
			func(t: float) -> float: return lerpf(0.016, 0.022, smoothstep(0.0, 0.2, t)) * (1.0 - 0.7 * smoothstep(0.55, 1.0, t)),
			func(t: float) -> float: return 0.005 * (1.0 - 0.45 * smoothstep(0.6, 1.0, t)))


# The curl the sea wind lifts off her right temple: up out of the wave, over and back in a curling crest.
static func _curl(b) -> void:
	var r := DC + CURL_ROOT
	var ctrl := [r + Vector3(0.004, -0.008, 0.006), r, r + Vector3(-0.014, 0.022, 0.0), r + Vector3(-0.02, 0.044, -0.018),
			r + Vector3(-0.012, 0.056, -0.042), r + Vector3(-0.002, 0.046, -0.058), r + Vector3(0.0, 0.03, -0.05), r + Vector3(-0.004, 0.032, -0.036)]
	var path := K.spline(ctrl, 22)
	b.group()
	b.use(K.HEAD)
	b.paint(Color(0.37, 0, 0, 1), P_CURL)
	_lock(b, path, Vector3.RIGHT, 6,
			func(t: float) -> float: return 0.018 * (0.6 + 0.4 * sin(PI * minf(t * 1.6, 1.0))) * (1.0 - smoothstep(0.6, 1.0, t) * 0.8),
			func(t: float) -> float: return 0.006 * (1.0 - smoothstep(0.65, 1.0, t) * 0.5))


# ---------------- the braid (model space: it lies on her shoulder and bust) ----------------

# The braid's centre line in model space at rest: from the gather behind her left ear, round the side of her neck,
# over the top of her shoulder and down her front over the bust; the twine at BRAID_TIE, the tuft below.
const BRAID_TIE := 0.86       # where along the braid the twine is (0 the gather, 1 the tuft's end)
const BRAID_CLEAR := 0.058    # how far its centre stays out from the figure's skin as it lies on her
const BRAID_PER := 4.6       # the plait's length per full turn of its strands, in radii


static func braid_path() -> Array:
	if _cache.has("braid_path"):
		return _cache["braid_path"]
	var g: Vector3 = grow(tie(1.0)[0])
	var gd: Vector3 = tie(1.0)[1]
	var ctrl := [g - gd * 0.012, g + Vector3(0.016, -0.03, 0.0), Vector3(0.13, 1.968, -0.032), Vector3(0.152, 1.952, 0.018),
			F.torso_front(1.875, 0.13, BRAID_CLEAR + 0.006), F.torso_front(1.8, 0.1, BRAID_CLEAR), F.torso_front(1.73, 0.09, BRAID_CLEAR),
			F.torso_front(1.665, 0.085, BRAID_CLEAR - 0.004)]
	# (from the bust's fullest it hangs straight down)
	var bust := F.torso_front(1.64, 0.084, BRAID_CLEAR - 0.003)
	ctrl.append(bust)
	ctrl.append(bust + Vector3(0.0, -0.04, -0.004))
	ctrl.append(bust + Vector3(0.0, -0.075, -0.01))
	ctrl.append(bust + Vector3(0.001, -0.1, -0.016))
	# (resampled evenly along its length)
	var dense := K.spline(ctrl, 400)
	var lens := [0.0]
	for i in range(1, dense.size()):
		lens.append(float(lens[i - 1]) + (dense[i] as Vector3).distance_to(dense[i - 1]))
	var total: float = lens[-1]
	var out := []
	var n := 84
	var k := 0
	for i in n + 1:
		var want := total * i / n
		while k < dense.size() - 2 and float(lens[k + 1]) < want:
			k += 1
		var f := clampf((want - float(lens[k])) / maxf(float(lens[k + 1]) - float(lens[k]), 1e-6), 0.0, 1.0)
		out.append((dense[k] as Vector3).lerp(dense[k + 1], f))
	_cache["braid_path"] = out
	_cache["braid_len"] = total
	return out


# The braid's half width at f (0 the gather .. 1 the tuft's end): full and loose under the gather, slimming to the tie,
# then the tuft fanning a little.
static func braid_r(f: float) -> float:
	var r := lerpf(0.017, 0.031, smoothstep(0.0, 0.08, f)) - 0.009 * smoothstep(0.15, BRAID_TIE, f)
	r -= 0.008 * smoothstep(BRAID_TIE - 0.06, BRAID_TIE, f) * (1.0 - smoothstep(BRAID_TIE, BRAID_TIE + 0.03, f))
	return r


# Skin weights: the head at the gather, handing over to the body's own rule (the chest) by the side of the neck.
static func _braid_weights(p: Vector3) -> Dictionary:
	var hd := smoothstep(1.925, 1.99, p.y)
	var w := {}
	if hd < 1.0:
		var bw: Dictionary = F.body_weights(p)
		for k in bw:
			w[k] = float(bw[k]) * (1.0 - hd)
	if hd > 0.0:
		w["head"] = float(w.get("head", 0.0)) + hd
	return w


static func _braid_mesh() -> ArrayMesh:
	if _cache.has("braid"):
		return _cache["braid"]
	var b := K.Bag.new()
	b.use(_braid_weights)
	var path := braid_path()
	var fr := K.frames(path, Vector3(0, 0, 1))
	var n := path.size()
	var tie_i := int(round(BRAID_TIE * (n - 1)))
	# the three strands of a plait: strand k at phase t = ph + k/3 of a turn sits sin(t) across and sin(2t)/2 out
	# (a figure eight, so the three never meet): in front from the middle out to each edge, behind on the way back,
	# which draws the plait's chevron of lobes. One turn per BRAID_PER radii of length (shorter as the braid slims).
	var lens := [0.0]
	for i in range(1, n):
		lens.append(float(lens[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	for k in 3:
		var pts := []
		var wid := []
		var dep := []
		var expo := []
		var thick := []
		var ph := 0.0
		for i in tie_i + 3:
			var f := float(i) / (n - 1)
			var r := braid_r(f)
			if i > 0:
				ph += ((lens[i] as float) - (lens[i - 1] as float)) / (r * BRAID_PER) * TAU
			var t := ph + TAU * k / 3.0 + 0.8
			var side: Vector3 = fr[i][0]
			var up: Vector3 = fr[i][1]     # (the braid's front: away from her)
			# the strands gather to one at the top and at the tie
			var spread := smoothstep(0.0, 0.11, f) * (1.0 - 0.8 * smoothstep(BRAID_TIE - 0.08, BRAID_TIE, f))
			var out := sin(2.0 * t)
			pts.append((path[i] as Vector3) + (side * sin(t) * r * 0.52 + up * out * 0.5 * r * 0.62) * spread)
			wid.append(r * lerpf(0.72, 0.5, spread))
			dep.append(r * lerpf(0.72, 0.31, spread) * (1.0 + 0.14 * out * spread))
			expo.append(lerpf(0.75, smoothstep(-0.7, 0.6, out), spread))
			thick.append((up + side * sin(t) * 0.9 * spread).normalized())
		var cnt := pts.size()
		var rings := []
		var u2 := []
		for i in cnt:
			var tg: Vector3 = ((pts[mini(i + 1, cnt - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
			var hv: Vector3 = thick[i]
			hv = (hv - tg * hv.dot(tg)).normalized()
			var wv := hv.cross(tg).normalized()
			var shrink := 1.0 - 0.55 * smoothstep(2.0, 0.0, float(i))
			var ring := []
			for j in 7:
				var a := TAU * j / 7.0
				ring.append((pts[i] as Vector3) + (wv * cos(a) * float(wid[i]) + hv * sin(a) * float(dep[i])) * shrink)
			rings.append(ring)
			u2.append(Vector2(expo[i], float(i) / (n - 1)))
		b.group()
		b.paint(Color(0.2 + 0.3 * k, 0, 0, 1), P_BRAID)
		b.tube(rings, true, u2)
	# the tuft below the tie: soft locks fanning out a little and curling at the ends
	for k in 6:
		var seed := K.hash1(k * 5.3 + 2.0)
		var ang := TAU * k / 6.0 + 0.4 * seed
		var pts := []
		var rad := []
		var end_f := 1.0 - 0.05 * seed
		var i0 := tie_i - 2
		var i1 := int(round(end_f * (n - 1)))
		for i in range(i0, i1 + 1):
			var f := float(i) / (n - 1)
			var u := clampf((f - BRAID_TIE) / (end_f - BRAID_TIE), 0.0, 1.0)
			var side: Vector3 = fr[i][0]
			var up: Vector3 = fr[i][1]
			var spread := 0.004 + 0.016 * smoothstep(0.0, 0.7, u) + 0.006 * u * u
			var c: Vector3 = (path[i] as Vector3) + (side * cos(ang) * 1.3 + up * sin(ang) * 0.6) * spread
			c += side * cos(ang) * 0.008 * u * u * (0.5 + seed)
			pts.append(c)
			rad.append(lerpf(0.0085, 0.006, u) * (1.0 - 0.75 * smoothstep(0.6, 1.0, u)))
		b.group()
		b.paint(Color(seed, 0, 0, 0.9), P_BRAID)
		b.sweep(pts, fr[i0][1], 5, func(i: int, j: int) -> Vector2:
			var a := TAU * j / 5.0
			return Vector2(cos(a), sin(a) * 0.8) * float(rad[i]), true)
	# the twine: three turns of cord wrapped round the braid at the tie
	b.paint(Color(0, 0, 0, 1), P_TIE)
	var tc: Vector3 = path[tie_i]
	var tt: Vector3 = fr[tie_i][2]
	var ts: Vector3 = fr[tie_i][0]
	var tu: Vector3 = fr[tie_i][1]
	var wr := braid_r(BRAID_TIE) * 0.62 + 0.0035
	var coil := []
	var turns := 3.0
	var m := 42
	for i in m + 1:
		var a := float(i) / m * turns * TAU
		coil.append(tc + tt * (float(i) / m - 0.5) * 0.013 + (ts * cos(a) * 1.15 + tu * sin(a) * 0.9) * wr)
	b.group()
	b.round_tube(coil, tt, 4, func(_t: float) -> float: return 0.0022)
	# a short end of it hanging, knotted
	var ke: Vector3 = coil[coil.size() - 1]
	var tail := K.spline([ke, ke + ts * 0.004 + tu * 0.006 - tt * 0.002, ke + ts * 0.007 + tu * 0.01 + tt * 0.012, ke + ts * 0.004 + tu * 0.012 + tt * 0.024], 8)
	b.group()
	b.round_tube(tail, tu, 5, func(t: float) -> float: return 0.0019 * (1.0 - 0.3 * t))
	b.group()
	b.blob(ke + tu * 0.002, 4, 6, func(d: Vector3) -> Vector3: return d * 0.0034)
	_cache["braid"] = _renormal(b.commit())
	return _cache["braid"]


# ---------------- flyaways ----------------

# [direction from DC where it leaves the hair, length, curl]: a few fine strands the wind has teased loose, lying in
# soft arcs close over the hair (off the crown, a temple, the back of the head, by the gather).
const FLY := [
	[Vector3(-0.15, 0.95, 0.2), 0.055, 1.0], [Vector3(0.45, 0.8, 0.15), 0.045, -1.0], [Vector3(-0.05, 0.85, -0.5), 0.05, 1.0],
	[Vector3(0.75, 0.4, -0.3), 0.045, -1.0], [Vector3(-0.62, 0.42, -0.55), 0.05, 1.0], [Vector3(0.55, -0.2, -0.75), 0.04, -1.0],
]


static func _wisp_mesh() -> ArrayMesh:
	if _cache.has("wisps"):
		return _cache["wisps"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	for k in FLY.size():
		var e: Array = FLY[k]
		var d: Vector3 = (e[0] as Vector3).normalized()
		var L: float = e[1]
		var cs: float = e[2]
		var p0 := _over(d, 0.002)
		var nrm := d
		var wind := (WIND - nrm * WIND.dot(nrm)).normalized()
		var perp := nrm.cross(wind).normalized() * cs
		var path := []
		for i in 11:
			var t := float(i) / 10.0
			# (up off the hair, then a soft S back toward it, drifting with the wind)
			path.append(p0 + nrm * (0.0075 * sin(PI * t * 0.9) + 0.0035 * t) + wind * L * t + perp * (0.012 * sin(PI * t) * t + 0.004 * sin(TAU * t)))
		b.group()
		b.paint(Color(K.hash1(k * 2.9), 0, 0, 1), P_FLY)
		var cnt := path.size()
		b.sweep(path, nrm, 4, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 4.0
			var r := 0.0012 * pow(1.0 - t, 0.8) + 0.0003
			return Vector2(cos(a) * r * 1.6, sin(a) * r * 0.7), true)
	_grow(b, 0)
	_cache["wisps"] = _renormal(b.commit())
	return _cache["wisps"]


# ---------------- the material ----------------

static func material(two_sided: bool, palette := {}) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")
	return K.material("lk_head" + ("2" if two_sided else ""), head + _code(), params)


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
	braid_path()
	var path: Array = _cache["braid_path"]
	var tie_p: Vector3 = path[int(round(BRAID_TIE * (path.size() - 1)))]
	var part_a: Vector3 = _sweep_dirs(0.0)[0]
	var part_b: Vector3 = _sweep_dirs(1.0)[0]
	var code := SHADER.replace("$DC", _v3(DC)).replace("$EYE", "vec2(%.5f, %.5f)" % [EYE.x, EYE.y]).replace("$WEYE", "%.5f" % EYE_W) \
			.replace("$GATHER", _v3(_gather())).replace("$PART_A", _v3(part_a)).replace("$PART_B", _v3(part_b)) \
			.replace("$PART_N", _v3(part_a.cross(part_b).normalized())).replace("$PART_X", "%.4f" % PART_X) \
			.replace("$TEND", _v3(DC + TEND_ROOT)).replace("$CURL", _v3(DC + CURL_ROOT)).replace("$EAR", _v3(DC + EAR)) \
			.replace("$NOSE_Y", "%.4f" % NOSE_Y).replace("$MOUTH_Y", "%.4f" % MOUTH_Y).replace("$MOUTH_W", "%.4f" % MOUTH_W) \
			.replace("$SMILE", "%.4f" % SMILE).replace("$CHIN_Y", "%.4f" % CHIN_Y) \
			.replace("$PIVOT", _v3(PIVOT)).replace("$GROW", "%.5f" % GROW).replace("$WIND", _v3(WIND.normalized())) \
			.replace("$TIE_P", _v3(tie_p)).replace("$HL_N", str(HAIRLINE.size())) \
			.replace("$HL_A", ", ".join(ha)).replace("$HL_Y", ", ".join(hy))
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 brows_col; uniform vec3 lashes_col; uniform vec3 lids_col;
uniform vec3 lips_col; uniform vec3 blush_col; uniform vec3 freckles_col; uniform vec3 teeth_col; uniform vec3 mouth_col;
uniform vec3 twine_col; uniform vec3 twine_light_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

const vec3 DC = $DC;
const vec2 EYE = $EYE;
const float EYE_W = $WEYE;
const vec3 GATHER = $GATHER;
const float PART_X = $PART_X;
const vec3 TEND = $TEND;
const vec3 CURL = $CURL;
const vec3 EAR = $EAR;
const float NOSE_Y = $NOSE_Y;
const float MOUTH_Y = $MOUTH_Y;
const float MOUTH_W = $MOUTH_W;
const float SMILE = $SMILE;
const float CHIN_Y = $CHIN_Y;
const vec3 PIVOT = $PIVOT;
const float GROW = $GROW;
const vec3 WIND = $WIND;
const vec3 TIE_P = $TIE_P;
const float HL_A[$HL_N] = float[$HL_N]($HL_A);
const float HL_Y[$HL_N] = float[$HL_N]($HL_Y);
const vec3 PART_A = $PART_A;   // the parting runs from here (at the front hairline) ...
const vec3 PART_B = $PART_B;   // ... back to here, along the plane with this normal
const vec3 PART_N = $PART_N;
varying vec3 flow_v;

// NaN-free forms (a GPU may assume no NaN and drop isnan() or a comparison against one, so never make one):
// a direction, or the fallback for a (near) zero vector; and atan(y, x), defined at the origin too.
vec3 unit(vec3 v, vec3 fb) { float l2 = dot(v, v); return l2 > 1e-20 ? v * inversesqrt(l2) : fb; }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

vec3 turn(vec3 v, vec3 ax, float a) {
	float c = cos(a), s = sin(a);
	return v * c + cross(ax, v) * s + ax * dot(ax, v) * (1.0 - c);
}

void vertex() {
	part = CUSTOM0.w;
	bool model_space = (part > 1.5 && part < 2.5) || (part > 4.5 && part < 5.5);   // (the braid and its twine: not grown)
	rp = model_space ? CUSTOM0.xyz : PIVOT + (CUSTOM0.xyz - PIVOT) / GROW;
	vcol = COLOR;
	float t = TIME;
	vec3 moved = rp;
	float side = rp.x < 0.0 ? -1.0 : 1.0;
	// (the under-layer's strand direction, toward the gather: for its sheen)
	vec3 nq0 = unit(rp - DC, vec3(0.0, 1.0, 0.0));
	vec3 fl = GATHER - nq0 * dot(GATHER, nq0);
	// (left unnormalized: it shrinks to nothing round the gather, where the strands point every way)
	flow_v = (MODELVIEW_MATRIX * vec4(fl, 0.0)).xyz / max(length(MODELVIEW_MATRIX[0].xyz), 1e-6);
	if (part > 1.5 && part < 2.5) {
		// the braid's tuft stirs in the wind below the twine
		float d = length(rp - TIE_P);
		float w = smoothstep(0.004, 0.06, d) * step(rp.y, TIE_P.y + 0.002);
		moved += vec3(0.6, 0.0, 0.3) * w * w * (0.006 * sin(t * 2.1 + d * 40.0 + vcol.r * 6.0) + 0.003 * sin(t * 3.7 + vcol.r * 9.0));
	} else if (part > 2.5 && part < 3.5) {
		// the tendrils bob
		vec3 root = TEND * vec3(side, 1.0, 1.0);
		vec3 rel = rp - root;
		float w = smoothstep(0.0, 0.1, length(rel));
		float ph = t * 1.7 + (side > 0.0 ? 0.0 : 2.1) - length(rel) * 9.0;
		rel = turn(rel, vec3(0.0, 0.0, 1.0), 0.06 * sin(ph) * w * side);
		rel = turn(rel, vec3(1.0, 0.0, 0.0), 0.05 * sin(ph * 0.8 + 1.0) * w);
		moved = root + rel;
	} else if (part > 3.5 && part < 4.5) {
		// the lifted curl nods in the wind
		vec3 rel = rp - CURL;
		float w = smoothstep(0.0, 0.04, length(rel));
		rel = turn(rel, vec3(0.0, 0.0, 1.0), (0.12 * sin(t * 1.9) + 0.05 * sin(t * 4.3)) * w);
		rel = turn(rel, vec3(1.0, 0.0, 0.0), 0.1 * sin(t * 1.4 + 0.6) * w);
		moved = CURL + rel;
	} else if (part > 5.5) {
		// flyaways flutter, more toward their ends
		float a = UV.y;
		float h = vcol.r * 37.0;
		vec3 dir = unit(vec3(sin(h), cos(h * 1.3), sin(h * 0.7)), vec3(0.0, 1.0, 0.0));
		moved += (dir * 0.004 * sin(t * 3.1 + h + a * 4.0) + WIND * 0.003 * sin(t * 1.7 + h * 2.0)) * a * a;
	}
	VERTEX += (moved - rp) * (model_space ? 1.0 : GROW);
}

float pw(float x, float y) { return pow(abs(x), y); }   // (pow of a negative is undefined on the GPU)
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }

// The way the strands run on a lock (view space): up the gradient of its along-coordinate v.
vec3 strand_dir(vec3 pos, vec3 n, float v) {
	vec3 dp1 = dFdx(pos);
	vec3 dp2 = dFdy(pos);
	vec3 t = cross(dp2, n) * dFdx(v) + cross(n, dp1) * dFdy(v);
	float l = length(t);
	return l > 1e-14 ? t / l : unit(cross(n, vec3(1.0, 0.0, 0.0)), vec3(0.0, 1.0, 0.0));
}

// Kajiya-Kay: the shine of fine strands running along t (shifted along the normal for the second, warmer lobe).
float kk(vec3 t, vec3 n, vec3 v, vec3 l, float shift, float ex) {
	vec3 ts = unit(t + n * shift, t);
	vec3 h = unit(l + v, n);
	float th = dot(ts, h);
	return pw(sqrt(max(1.0 - th * th, 0.0)), ex) * smoothstep(-0.1, 0.35, dot(n, l));
}

// The hairline's small irregularities (a soft, uneven edge rather than a drawn line).
float hl_jit(float az) { return 0.0035 * (n3(vec3(az * 26.0, 1.0, 2.0)) - 0.5) + 0.0015 * (n3(vec3(az * 70.0, 5.0, 1.0)) - 0.5); }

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

float smile_y(float x) { float m = clamp(x / MOUTH_W, -1.3, 1.3); return MOUTH_Y + SMILE * m * m; }

// the lids, t -1 at the inner corner .. 1 at the outer: an almond, the lower lid lifted by her smile
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return 0.0138 * pw(k, 0.55) * (1.0 + 0.08 * t) + 0.0014 * t - 0.0004; }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return -0.0068 * pw(k, 0.85) + 0.0011 * t + 0.0005; }

// One eye: q from its middle, x toward the outer corner; side: which eye (1 her left), so both catch the light alike.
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
		vec3 white = vec3(0.97, 0.96, 0.95) * (1.0 - 0.14 * smoothstep(0.45, 1.0, abs(t)));
		white = mix(white, white * vec3(0.78, 0.74, 0.8), smoothstep(-0.007, 0.0, q.y - up));
		vec2 ic = vec2(0.0003, 0.0012);
		vec2 iq = (q - ic) / vec2(0.011, 0.012);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		// sea-green: deep teal under the lid, clear aqua below, a warm amber burst round the pupil, fine streaks
		vec3 deep = eyes_ring_col * 0.9;
		vec3 clear = mix(eyes_col * 1.3, vec3(0.62, 0.92, 0.84), 0.28);
		vec3 iris = mix(clear, deep, smoothstep(-0.8, 0.85, iq.y));
		float streak = 0.5 + 0.5 * sin(ang * 31.0 + sin(ang * 5.0) * 2.0);
		iris *= 0.86 + 0.24 * streak * smoothstep(0.3, 0.8, r);
		iris = mix(iris, vec3(0.86, 0.66, 0.32), (1.0 - smoothstep(0.3, 0.55, r)) * 0.5);
		iris = mix(iris, eyes_ring_col * 0.6, smoothstep(0.8, 0.98, r));
		iris = mix(iris, vec3(0.03, 0.035, 0.04), 1.0 - smoothstep(0.27, 0.32, r));
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		// catchlights: a round one up toward the light, a small soft one low
		vec2 g1 = ic + vec2(-0.0036 * side, 0.0044);
		vec2 g2 = ic + vec2(0.0034 * side, -0.0036);
		float glint = inside(length(q - g1) - 0.0024);
		glint = max(glint, inside(length(q - g2) - 0.0009) * 0.7);
		col = mix(col, vec3(1.0), glint * in_iris);
		wet = 1.0;
		cov = inside(din);
	}
	// the lash line: soft, a little heavier at the outer corner, three short lashes there; no liner
	float lw = mix(0.0015, 0.0029, smoothstep(-0.5, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.97, W * 1.04, abs(q.x)));
	for (int k = 0; k < 3; k++) {
		float tk = 0.55 + 0.2 * float(k);
		vec2 a = vec2(tk * W, lid_up(tk) + 0.0016);
		vec2 b = a + vec2(0.0018 + 0.0012 * float(k), 0.0028 - 0.0005 * float(k));
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		lash = max(lash, inside(seg_d(q, a, b) - mix(0.0007, 0.0001, hk)));
	}
	float low_line = band(q.y - lo + 0.0003, 0.00038) * smoothstep(-0.4, 0.5, t) * (1.0 - smoothstep(W * 0.92, W, abs(q.x))) * 0.55;
	float crease = band(q.y - up - 0.0052 + 0.0018 * t * t, 0.00045) * (1.0 - smoothstep(0.45, 0.9, abs(t + 0.05))) * 0.32;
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
	// soft contour: a shade at the sides of the face and under the jaw line, the temples
	c *= 1.0 - 0.045 * smoothstep(0.07, 0.105, ax) * smoothstep(0.02, -0.08, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	c *= 1.0 - 0.05 * smoothstep(0.075, 0.1, ax) * smoothstep(0.02, 0.06, f.y);
	// light on the forehead, the bridge of the nose, the cheekbones and the chin
	c = mix(c, c * 1.06 + vec3(0.02, 0.015, 0.01), exp(-pw(f.x / 0.03, 2.0) - pw((f.y - 0.06) / 0.022, 2.0)) * 0.4);
	c = mix(c, c * 1.06 + vec3(0.02), exp(-pw(f.x / 0.005, 2.0) - pw((f.y + 0.007) / 0.02, 2.0)) * 0.35);
	c = mix(c, c * 1.06 + vec3(0.025, 0.018, 0.012), exp(-pw((ax - 0.06) / 0.018, 2.0) - pw((f.y + 0.005) / 0.009, 2.0)) * 0.5);
	c = mix(c, c * 1.04 + vec3(0.02), exp(-pw(f.x / 0.014, 2.0) - pw((f.y - CHIN_Y + 0.002) / 0.009, 2.0)) * 0.35);
	c *= 1.0 - 0.06 * exp(-pw((ax - 0.068) / 0.016, 2.0) - pw((f.y + 0.06) / 0.02, 2.0));
	// rosy, wind-bitten cheeks: a broad warm flush over the apples, across the bridge of the nose, the tip of it
	float bl = exp(-pw((ax - 0.055) / 0.025, 2.0) - pw((f.y + 0.021) / 0.017, 2.0));
	c = mix(c, blush_col, bl * 0.33);
	c = mix(c, blush_col, exp(-pw(f.x / 0.04, 2.0) - pw((f.y + 0.011) / 0.009, 2.0)) * 0.16);
	c = mix(c, blush_col, exp(-pw(f.x / 0.008, 2.0) - pw((f.y - NOSE_Y - 0.002) / 0.007, 2.0)) * 0.3);
	// freckles: a sprinkle over her nose and cheeks, each its own size and depth (they melt into a tint far off)
	{
		vec2 fq = vec2(f.x, f.y) / 0.0042;
		vec2 cell = floor(fq);
		float fw = max(fwidth(fq.x), 1e-4);
		float region = exp(-pw(f.x / 0.022, 2.0) - pw((f.y + 0.015) / 0.012, 2.0)) * 0.9
				+ exp(-pw((ax - 0.05) / 0.024, 2.0) - pw((f.y + 0.014) / 0.016, 2.0));
		float fr = 0.0;
		for (int i = -1; i <= 1; i++) {
			for (int j = -1; j <= 1; j++) {
				vec2 cc = cell + vec2(float(i), float(j));
				float h = h3(vec3(cc, 3.0));
				if (h < region * 0.5) {
					vec2 o = cc + 0.5 + (vec2(h3(vec3(cc, 7.0)), h3(vec3(cc, 11.0))) - 0.5) * 0.7;
					float rr = mix(0.11, 0.21, h3(vec3(cc, 13.0)));
					float dd = length(fq - o) - rr;
					fr = max(fr, (1.0 - smoothstep(-fw, fw, dd)) * mix(0.45, 0.85, h3(vec3(cc, 17.0))));
				}
			}
		}
		float far = smoothstep(0.25, 0.7, fw);
		fr = mix(fr, region * 0.07, far);
		c = mix(c, freckles_col, fr * 0.5);
	}
	// the nose: a soft shade under its tip, nostrils barely there
	c *= 1.0 - 0.08 * exp(-pw(f.x / 0.008, 2.0) - pw((f.y - NOSE_Y + 0.0095) / 0.0024, 2.0));
	c = mix(c, c * vec3(0.66, 0.5, 0.46), inside(length((vec2(ax, f.y) - vec2(0.0068, NOSE_Y - 0.0062)) / vec2(0.0024, 0.0012)) - 1.0) * 0.55);
	// the lids: a warm wash over them; a soft crease of the smile under each eye
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float ly = q.y - lid_up(lt);
	float shadow = smoothstep(0.008, 0.0, ly) * step(0.0, ly) * smoothstep(1.2, 0.6, abs(q.x / EYE_W - 0.1));
	c = mix(c, lids_col, shadow * 0.42);
	float under = band(q.y - lid_lo(lt) + 0.0042 + 0.0016 * (1.0 - lt * lt), 0.0005) * smoothstep(1.0, 0.2, abs(lt - 0.15));
	c = mix(c, skin_col * vec3(0.8, 0.66, 0.62), under * 0.35);
	// brows: soft, tapered and gently arched, copper like her hair: a feathered, rounded start by the nose, the fullest
	// just inside the arch over the outer third, thinning to a fine tail; drawn as fine hairs (rising at the start,
	// lying outward along the rest), the edges broken by them, so no hard outline
	vec2 bq = vec2(ax - EYE.x + 0.0012, f.y - EYE.y - 0.0238);
	float bt = bq.x / 0.0265;               // -1 the inner end .. 1 the tail
	float arch = 0.0043 * exp(-pw((bt - 0.22) / 0.9, 2.0)) - 0.0016 * smoothstep(0.45, 1.1, bt);
	float by = bq.y - arch;
	float bw = mix(0.0034, 0.0008, smoothstep(-0.35, 1.05, bt)) * (0.7 + 0.3 * smoothstep(-1.08, -0.55, bt));
	float ang = mix(1.25, -0.12, smoothstep(-0.95, -0.25, bt));
	vec2 hd2 = vec2(cos(ang), sin(ang));
	float across = dot(vec2(bq.x, by), vec2(-hd2.y, hd2.x));
	float alongb = dot(vec2(bq.x, by), hd2);
	float hs = across * 5600.0 + 2.2 * n3(vec3(alongb * 900.0, across * 300.0, 4.0));
	float hairs = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(hs)) * (0.55 + 0.45 * n3(vec3(alongb * 1500.0, floor(hs / 6.2832), 7.0)));
	float far_b = smoothstep(0.35, 1.2, fwidth(hs));
	hairs = mix(hairs, 0.5, far_b);
	float edge = abs(by) / bw + 0.35 * (hairs - 0.5) * (1.0 - far_b);
	float brow = (1.0 - smoothstep(0.6, 1.08, edge)) * smoothstep(-1.1, -0.7, bt + 0.15 * (hairs - 0.5)) * (1.0 - smoothstep(0.82, 1.05, bt));
	brow *= 0.65 + 0.35 * hairs;
	brow *= mix(0.7, 0.95, smoothstep(-0.9, -0.3, bt)) * mix(1.0, 0.75, smoothstep(0.5, 1.0, bt));
	vec3 bc = mix(brows_col * 1.12, brows_col * 0.82, hairs);
	c = mix(c, bc, clamp(brow, 0.0, 1.0) * 0.9);	// the eyes
	float wet;
	vec4 e = eye(q, side, wet);
	c = mix(c, e.rgb, e.a);
	if (e.a > 0.5 && wet > 0.5) { rough = 0.08; spec = 0.75; }
	// the smile: just open, a glimpse of her top teeth; a thin upper lip with a soft bow, a fuller lower lip
	float mx = f.x / MOUTH_W;
	float my = smile_y(f.x);
	float k = max(1.0 - mx * mx, 0.0);
	float top = my + 0.0006;
	float bot = my - 0.0029 * pw(k, 0.8);
	float open = inside(max(f.y - top, bot - f.y)) * step(abs(mx), 1.0);
	float teeth = inside(f.y - top) * inside(top - 0.002 * pw(k, 0.5) - f.y) * step(abs(mx), 0.8);
	vec3 m = mix(mouth_col, mouth_col * 1.25 + vec3(0.06, 0.0, 0.0), smoothstep(bot + 0.0015, bot, f.y));
	m = mix(m, teeth_col * (0.86 + 0.14 * smoothstep(0.85, 0.3, abs(mx))), teeth);
	float upper = exp(-pw(mx / 0.95, 6.0)) * inside(f.y - top - 0.0029 - 0.0008 * exp(-pw(f.x / 0.006, 2.0)) * (1.0 - exp(-pw(f.x / 0.0022, 2.0)))) * step(top, f.y);
	float lower = exp(-pw(mx / 0.85, 6.0)) * inside(bot - 0.0046 * pw(k, 0.6) - f.y) * step(f.y, bot);
	c = mix(c, lips_col * 0.95, upper * 0.62);
	c = mix(c, lips_col * 1.04, lower * 0.58);
	c = mix(c, vec3(1.0, 0.93, 0.92), exp(-pw((f.x + 0.003) / 0.004, 2.0) - pw((f.y - bot + 0.0026) / 0.001, 2.0)) * 0.3 * lower);
	c = mix(c, m, open);
	c = mix(c, lips_col * 0.45, band(f.y - top, 0.00035) * step(abs(mx), 1.0) * 0.6);
	// the corners and dimples
	vec2 cq = vec2(ax - MOUTH_W, f.y - smile_y(MOUTH_W));
	c = mix(c, lips_col * 0.55, inside(length(cq / vec2(1.0, 1.4)) - 0.0012) * 0.7);
	c *= 1.0 - 0.1 * exp(-pw((ax - MOUTH_W - 0.0035) / 0.0022, 2.0) - pw((f.y - smile_y(MOUTH_W) - 0.001) / 0.003, 2.0));
	if (lower > 0.4) { rough = 0.35; spec = 0.55; }
	if (open > 0.5) { rough = 0.4; spec = 0.3 * teeth + 0.2; }
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.55;
	float spec = 0.4;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.2;
	// (the mesh's normals never blend to zero across a triangle (see _renormal), so NORMAL is a true direction)
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	NORMAL = nv;
	vec3 vn = unit((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
	vec3 q = rp - DC;
	if (part < 0.5) {
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		back = skin_col * vec3(0.55, 0.22, 0.16) * 0.45;
		if (q.y > -0.175 && q.z > 0.02 && abs(q.x) < 0.135) {
			c = face(c, rp, rough, spec);
		}
		// the ears: warm, rosy at the rims (the wind), shaded in their bowls
		vec3 eq = vec3(abs(rp.x), rp.y, rp.z) - EAR;
		if (abs(rp.x) > 0.09) {
			float ear = exp(-dot(eq.yz / vec2(0.034, 0.022), eq.yz / vec2(0.034, 0.022)));
			c = mix(c, blush_col, ear * 0.32);
			c *= 1.0 - 0.18 * exp(-dot(eq.yz / vec2(0.013, 0.008), eq.yz / vec2(0.013, 0.008))) * smoothstep(0.106, 0.112, abs(rp.x));
		}
		if (q.y < -0.1) {
			c *= 1.0 - 0.14 * smoothstep(-0.215, -0.165, q.y) * smoothstep(-0.115, -0.15, q.y) * smoothstep(-0.02, 0.04, q.z);
		}
		// the hairline: fine roots, all running back
		if (q.y > -0.14) {
			float az = at2(abs(q.x), q.z);
			float line = hairline(az) + hl_jit(az);
			// (a soft, slightly uneven shade of fine hair fading into the skin: no drawn edge, no comb of roots)
			float wisp = n3(vec3(az * 60.0, q.y * 300.0, 3.0));
			float hl = smoothstep(line - 0.011, line + 0.002, q.y + 0.002 * (wisp - 0.5));
			c = mix(c, mix(c, mix(hair_dark_col, hair_col, 0.6), 0.75), hl * hl * 0.8);
		}
		rim = 0.15;
	} else if (part < 4.5 || part > 5.5) {
		// sun-streaked strawberry-copper hair. The under-layer (the cap) is the shade of the hair beneath; every lock
		// on it (and the fringe, the braid's strands, the tendril, the curl) is drawn as fine strands running along
		// it, each lock its own tone, the odd sun-bleached strand, darker where it tucks under its neighbours, and a
		// soft band of shine across the strands (Kajiya-Kay) from a light above.
		float seed = vcol.r;
		bool cap = vcol.a < 0.5;
		bool shingle = vcol.a > 0.5 && vcol.a < 0.7;
		bool braid = part > 1.5 && part < 2.5;
		vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		vec3 hc;
		float shine = 0.0;
		float top = smoothstep(-0.02, 0.12, q.y);
		if (braid) { top = 0.3; }
		if (cap) {
			// faint strands drawn back toward the gather; the parting a fine line of scalp
			vec3 ax = GATHER;
			vec3 e1 = unit(cross(ax, vec3(0.0, 1.0, 0.0)), vec3(1.0, 0.0, 0.0));
			vec3 e2 = cross(ax, e1);
			vec3 nq = unit(q, vec3(0.0, 1.0, 0.0));
			vec3 v = nq - ax * dot(nq, ax);
			// (the angle round the gather: undefined right at it, so the strands fade out there)
			float s = (at2(dot(v, e2), dot(v, e1)) / 6.2832 + 0.5) * 90.0;
			float fine = 0.5 + 0.5 * sin(s * 6.2832);
			fine = mix(fine, 0.5, smoothstep(0.3, 1.0, fwidth(s)));
			hc = mix(hair_dark_col, hair_col, 0.55) * (0.9 + 0.12 * fine);
			float az = at2(abs(q.x), q.z);
			hc = mix(hc, mix(hair_dark_col, hair_col, 0.6) * 0.95, 1.0 - smoothstep(0.006, 0.022, q.y - hairline(az) - hl_jit(az)));
			float pd = abs(dot(nq, PART_N));
			float on_part = step(0.0, dot(cross(PART_A, nq), PART_N)) * step(0.0, dot(cross(nq, PART_B), PART_N));
			// (either side of the parting the hair beneath shows its own colour, then a fine line of scalp)
			hc = mix(hc, hair_col * 0.88, (1.0 - smoothstep(0.01, 0.06, pd)) * on_part);
			hc = mix(hc, skin_col * vec3(0.86, 0.74, 0.68), (1.0 - smoothstep(0.002, 0.007, pd)) * on_part * 0.45);
			// (round the gather the strands point every way: the sheen fades out there, and no zero-length direction)
			float flen = length(flow_v);
			shine = kk(unit(flow_v, e1), nv, vv, lv, 0.0, 60.0) * 0.35 * smoothstep(0.05, 0.3, flen);
		} else {
			float along = UV.y;
			float expo;
			float s;
			if (shingle) {
				expo = UV2.x;
				s = UV.x * 26.0;
			} else {
				// (a tube: a quarter of the way round is its top)
				float upn = sin(UV.x * 6.2832);
				expo = smoothstep(-0.85, 0.75, upn);
				if (braid && vcol.a > 0.95) { expo *= mix(0.55, 1.0, UV2.x); }
				s = UV.x * (braid ? 30.0 : (part > 5.5 ? 4.0 : 40.0));
			}
			// fine strands along the lock: two sets of lines, gently wandering along it (never noise contours)
			float wob = 0.35 * sin(along * 7.0 + seed * 9.0) + 0.15 * sin(along * 17.0 + seed * 4.0);
			// (each strand its own shade, random, rounded across: hair, not stripes)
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
			// each lock its own tone; now and then a sun-bleached strand
			float tone = 0.9 + 0.2 * h3(vec3(seed * 17.0, 3.0, 1.0));
			float lit = step(0.86, h3(vec3(floor(s), seed * 31.0, 2.0))) * (1.0 - smoothstep(0.3, 0.8, fw));
			hc = mix(hair_dark_col, hair_col, 0.68 + 0.32 * expo) * tone;
			hc = mix(hc, hair_light_col * 0.95, lit * 0.2 + top * 0.1 + smoothstep(0.75, 1.0, along) * 0.08);
			hc *= 0.9 + 0.16 * strand;
			// deeper at the roots, and where a lock tucks under its neighbours
			if (!braid) { hc *= 0.84 + 0.16 * smoothstep(0.0, 0.22, along); }
			hc *= mix(0.8, 1.0, expo);
			vec3 tn = strand_dir(VERTEX, nv, along);
			shine = (kk(tn, nv, vv, lv, -0.06, 80.0) * 0.5 + kk(tn, nv, vv, lv, 0.1, 22.0) * 0.22) * (0.55 + 0.6 * strand) * expo;
		}
		hc = mix(hc, hair_light_col * 0.95, top * 0.06);
		hc += hair_light_col * vec3(1.0, 0.93, 0.8) * shine * 0.42;
		if (part > 5.5) { hc = mix(hc, hair_light_col, 0.35); }
		c = hc;
		rough = 0.62;
		spec = 0.22;
		back = hair_col * 0.25;
		rim = 0.3;	} else {
		// fisherman's twine: two plies twisted, navy and cream
		float tw = fract(UV.x * 2.0 + UV.y * 30.0);
		c = mix(twine_col, twine_light_col, smoothstep(0.45, 0.55, tw) * (1.0 - smoothstep(0.95, 1.0, tw)));
		c *= 0.8 + 0.2 * sin(tw * 6.2832);
		rough = 0.85;
		spec = 0.2;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	EMISSION = pow(clamp(emit, 0.0, 4.0), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
