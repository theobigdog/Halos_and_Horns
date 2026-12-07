# Her head on the tall body (the remodelled set; both team outfits put this same head on their bodies): face, ears,
# neck, violet hair with a side-swept fringe and two face-framing curls, the rest gathered into two full pigtails
# tied high at the sides, each with a teal polka-dot satin bow. Built on tall_kit.gd like the Tree-topper (model space
# at rest: KayKit units, +Z her front, +X her left), every piece skinned by a Bag.
#
# The face is painted per pixel by SHADER in the head's rest space (large green-grey eyes with lashes, a flick of liner,
# streaked irises and catchlights, soft brows, a closed smile, blush), so it stays crisp at any distance. As the demon,
# standing about, her lips part a little now and then (`mouth_open` on her own material copy, from mouth_rig.gd).
# What moves, all in the vertex shader from rest positions (CUSTOM0), no scripts, no particles: the pigtails swing
# from their ties like slow pendulums (the tips lagging), the bows' tails flutter, the curls by her face bob, the
# stray curl on top nods; tiny four-pointed glints twinkle now and then in her hair, and its shine is faintly
# iridescent.
#
#   add(sk, role, palette)  the head, neck, hair, pigtails and bows on the skeleton (palette overrides PALETTE keys)
#   hull()                  head and hair points above y 1.97 in head-bone space (crowns, halos, horns fit to it)
#   ANCHORS                 model-space rest points for the outfits (ties, earlobes, crown, nape)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const JS = preload("res://scripts/tall/jaw_sculpt.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")
# Which of her teams' lips part now and then standing about (Ted, Dec 6: the demons' mouths). A small parting, never a
# gape: MOUTH_PART is how far apart at the middle when it's widest (face units; the mouth is 0.034 across).
const MOUTH_ROLES := ["demon"]
const MOUTH_PART := 0.005

# Everything but the neck is BUILT in a design space (head centre DC) and then grown GROW times about PIVOT (above
# the crown, so the chin comes down toward the neck and the crown hardly moves: anime proportions, no long neck).
# The shader shrinks rest positions back into design space, so all the face's numbers below stay as drawn.
const FS := 1.07                          # the head's size in design space (its features are drawn for 1.0)
const DC := Vector3(0.0, 2.1015, 0.014)    # the head's centre in design space
const DR := Vector3(0.112, 0.165, 0.142) * FS
# The neck (not grown): [y, radius] from 1.84 to 2.04 (K.curve); each ring's centre z is
# -0.006 + 0.012 * (y - 1.84) / 0.2 and its depth radius * 1.05. It flares into the torso's top at y 1.9, and above
# 1.918 stays no wider than the earlier neck (0.069 .. 0.064), so things already fitted round that still show.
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
	"skin": "#f0c7a8",
	"hair": "#a46bd6", "hair_dark": "#52307f", "hair_light": "#e2c8ff",
	"eyes": "#7f9c8a", "eyes_ring": "#33493f",
	"brows": "#654579", "lashes": "#1e1426", "lids": "#b98aa6",
	"lips": "#c4697a", "blush": "#f0919b",
	"ribbon": "#5fc7ad", "ribbon_dots": "#f7f1ff",
	"glint": "#fff4fd",
}

# Model-space rest points the outfits use, as built (measured in design space by tools/_sara_head_view.gd --measure,
# which prints both, then grown).
const ANCHORS := {
	"tie_l": PIVOT + (Vector3(0.1183, 2.225, -0.0224) - PIVOT) * GROW,
	"tie_r": PIVOT + (Vector3(-0.1183, 2.225, -0.0224) - PIVOT) * GROW,
	"ear_l": PIVOT + (Vector3(0.1115, 2.0547, -0.0121) - PIVOT) * GROW,
	"ear_r": PIVOT + (Vector3(-0.1115, 2.0547, -0.0121) - PIVOT) * GROW,
	"crown": PIVOT + (Vector3(0.0, 2.3016, 0.0003) - PIVOT) * GROW,
	"nape": PIVOT + (Vector3(0.0, 2.0223, -0.052) - PIVOT) * GROW,
}

# Part ids (CUSTOM0.w): what SHADER paints and how the vertex shader moves it.
const P_SKIN := 0.0
const P_HAIR := 1.0      # still: the cap, the locks over it, the fringe
const P_PIG := 2.0       # the pigtails: swing from the tie
const P_CURL := 3.0      # the curls framing her face: bob
const P_AHOGE := 4.0     # the stray curl on top: nods
const P_BOW := 5.0       # the bows' knots and loops
const P_TAIL := 6.0      # the bows' tails: follow the pigtail and flutter

const EYE := Vector2(0.0445, 0.002)     # an eye's middle from DC (x out from the nose)
const PART_X := -0.028                    # the fringe's parting, on her right
const TIE_DIR := Vector3(0.78, 0.6, -0.2)   # which way her left tie is from DC (the right one mirrored)
const EAR := Vector3(0.103, -0.02, -0.03)   # an ear's middle from DC (her left)
const CURL_ROOT := Vector3(0.1, 0.04, 0.078)   # where a face-framing curl grows, from DC (her left)
const AHOGE_ROOT := Vector3(-0.012, 0.172, 0.02)  # the stray curl's root, from DC

# The hairline: how high it is (from DC) by the angle round the head (0 the front, PI the back). High on the
# forehead (under the fringe), down to a point in front of each ear, up over the ear, low at the nape.
const HAIRLINE := [[0.0, 0.09], [0.6, 0.076], [1.0, 0.05], [1.25, 0.018], [1.4, 0.008], [1.58, 0.02],
		[1.8, 0.024], [2.05, 0.01], [2.35, -0.042], [2.7, -0.066], [3.1416, -0.074]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var one := material(false, palette)
	var two := material(true, palette)
	var skin := K.put(sk, "SaraHead_Skin", _skin_mesh(), one)
	if role in MOUTH_ROLES:
		# her lips part and close standing about (scripts/mouth_rig.gd sets `mouth_open`): her own copy of the material,
		# so no one else's mouth moves with hers (the shader is shared: nothing new to compile)
		var own := ShaderMaterial.new()
		own.shader = one.shader
		for u in one.shader.get_shader_uniform_list():   # (duplicate() left her colours behind: a black face)
			own.set_shader_parameter(u["name"], one.get_shader_parameter(u["name"]))
		skin.material_override = own
		MouthRig.mouth_material(sk, own)
	K.put(sk, "SaraHead_Hair", _hair_mesh(), one)
	K.put(sk, "SaraHead_Bows", _bow_mesh(), two)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	_skin_mesh()
	_hair_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for key in ["skin_pts", "cap_pts"]:
		for d: Vector3 in (_cache[key] as PackedVector3Array):
			var p := grow(d)
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache["hull"] = out
	return out


# The tie point of side s (1 her left, -1 her right) and its outward direction.
static func tie(s: float) -> Array:
	var d := (TIE_DIR * Vector3(s, 1, 1)).normalized()
	return [DC + _cap_r(d), d]


# ---------------- shapes ----------------

static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


# A closed surface round `c` (treetopper's): rows and columns closest together at the front (the face).
static func _shell(b, c: Vector3, lat: int, lon: int, surf: Callable, pts_key := "", front := 1.5) -> void:
	var rows := []
	var pts := PackedVector3Array()
	# rows spaced by a density: three times as close through the face (chin to brow), where its shapes are small
	var dens := func(th: float) -> float: return 1.0 + 2.2 * smoothstep(0.2, 0.42, th) * smoothstep(2.05, 1.8, th)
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


# Where the face's features are (from DC, in the face's own units: x = p.x / FS): the nose tip, the line between
# the lips, the point of the chin. The shader paints to the same numbers.
const NOSE_Y := -0.034
const MOUTH_Y := -0.0595
const CHIN_Y := -0.099
# How much fuller the lower face is filled out at the chin (see _head_r), and the chin's lowest point (design space).
const CHIN_FILL := 0.28
const CHIN_LO := -0.128


# The head's surface the way `d` points (from DC). A grown-up, stylized face to sit beside the Tree-topper's: a
# gentle heart-shaped oval, long from brow to chin; high cheekbones with a soft hollow under them, the jaw tapering
# gently to a softly rounded chin (a U); temples; a brow ridge over sockets the eyes sit in; a real nose (bridge, tip, wings), a
# philtrum, and shaped lips (a cupid's bow over a fuller lower lip, a crease under it). The skull is an egg, not a
# ball: flatter at the sides, a full back of the head over the nape.
static func _head_r(d: Vector3) -> Vector3:
	return JS.sculpt(_head_r0(d), JAW)


# Her lower jaw (Sara, Dec 7: the chins were too weak, the mouth running straight into the neck): a real angle under
# each ear (about 126 degrees in profile), a jawline tapering from her cheeks to a soft round chin a little behind her
# lower lip, a clean under-chin back to the neck. Design units from DC (see jaw_sculpt.gd).
const JAW := {
	"gon": Vector2(-0.014, -0.0778), "con": Vector2(-0.0269, -0.0295),
	"chin": Vector3(0.0, -0.106, 0.109), "chin_r": Vector3(0.024, 0.019, 0.019),
	"gw": 0.075, "cw": 0.015, "cheek_w": 0.11, "cheek_h": 0.05, "k": 0.01, "kc": 0.016, "ko": 0.01,
	"top": -0.015, "back": -0.065,
}


static func _head_r0(d: Vector3) -> Vector3:
	var p := Vector3(d.x * DR.x, d.y * DR.y * (0.8 if d.y < 0.0 else 1.0), d.z * DR.z)
	var front := smoothstep(-0.3, 0.7, d.z)
	var back := smoothstep(0.1, -0.7, d.z)
	# the skull: flatter sides (a squarer section through the upper head), a full back of the head
	var sq := absf(d.x) * absf(d.z) * 4.0
	p.x *= 1.0 + 0.06 * sq * smoothstep(-0.3, 0.2, d.y) - 0.035 * smoothstep(0.6, 0.95, absf(d.x)) * smoothstep(-0.2, 0.5, d.y)
	p.z *= 1.0 + 0.06 * back * exp(-pow((d.y - 0.15) / 0.45, 2.0))
	# ... tucking in under the occiput into the nape
	p.z *= 1.0 - 0.2 * back * smoothstep(-0.25, -0.85, d.y)
	# the forehead: a touch flatter and more upright, rounding back into the crown
	p.z *= 1.0 - 0.04 * front * smoothstep(0.25, 0.75, d.y)
	# temples: a little in, just behind the brow's outer end
	p.x *= 1.0 - 0.045 * exp(-pow((absf(d.x) - 0.72) / 0.16, 2.0) - pow((d.y - 0.28) / 0.2, 2.0)) * smoothstep(-0.1, 0.4, d.z)
	# the jaw: from below the cheekbones it narrows to the chin (the back of the jaw keeps some width: a jawline)
	var low := clampf(-d.y / 0.95, 0.0, 1.0)
	p.x *= 1.0 - 0.46 * (1.0 - pow(1.0 - low, 1.6)) * (0.55 + 0.45 * front)   # (eases off low down: a rounded U of a chin, not a V)
	p.z *= 1.0 - 0.1 * pow(low, 2.0) * front
	# ... and its underside rises from the chin back to the angle of the jaw under the ear, the skull's base higher
	# still behind it, so the neck comes out from under a jaw and a back of the head, not from under a ball
	p.y *= 1.0 - 0.34 * smoothstep(0.55, -0.45, d.z) * smoothstep(-0.15, -0.85, d.y)
	# ... and the lower face filled back out (Ted, Dec 6 night: "the chins are still too pointy - it makes the faces all
	# look weird. Can we possibly round it out a little more - just not to the extent that it was before?"): wider by
	# up to CHIN_FILL at the chin, less and less up to the ears, so the jaw tapers more gently from the cheeks into a
	# broader, blunter U. Wider only (the chin stays as low, the features keep their places), and only the front and
	# sides: not under the ears, round the neck or behind. (tools/_r3c_profile.gd prints the outline it makes.)
	p.x *= 1.0 + CHIN_FILL * (1.0 - smoothstep(CHIN_LO, -0.01, p.y)) * smoothstep(-0.3, 0.35, d.z)
	if d.z > 0.0:
		p.z *= 1.0 - 0.08 * smoothstep(0.35, 0.95, absf(d.x))
		var f := smoothstep(0.25, 0.75, d.z)
		var x := p.x / FS
		var y := p.y / FS
		var ax := absf(x)
		var z := 0.0
		# the nose: a bridge that rises from between the eyes to a neat tip, its wings, the soft dip under it
		var nb := smoothstep(0.012, -0.004, y) * smoothstep(NOSE_Y - 0.008, NOSE_Y + 0.006, y)
		z += (0.0015 + 0.0042 * smoothstep(0.0, NOSE_Y, y)) * exp(-pow(x / 0.009, 2.0)) * nb
		z += 0.0056 * g2(x, y - NOSE_Y, 0.0075, 0.0068)                                                       # its tip
		z += 0.003 * (g2(x - 0.0098, y - NOSE_Y + 0.004, 0.0055, 0.0045) + g2(x + 0.0098, y - NOSE_Y + 0.004, 0.0055, 0.0045))   # wings
		z -= 0.0008 * g2(x, y - NOSE_Y + 0.0105, 0.012, 0.0028)                                                # under it
		# the philtrum: two soft ridges down from the nose to the cupid's bow
		var ph := smoothstep(NOSE_Y - 0.008, NOSE_Y - 0.013, y) * smoothstep(MOUTH_Y + 0.001, MOUTH_Y + 0.008, y)
		z += 0.0011 * (exp(-pow((ax - 0.0038) / 0.0018, 2.0))) * ph - 0.0006 * exp(-pow(x / 0.002, 2.0)) * ph
		# the lips: the upper one with a cupid's bow, a fuller lower one, the line between, a crease under it
		var bow := 0.0011 * (1.0 - exp(-pow(x / 0.0035, 2.0))) * exp(-pow(x / 0.012, 2.0))
		z += 0.0034 * g2(x, y - MOUTH_Y - 0.0042 - bow, 0.0145, 0.0034)
		z += 0.0048 * g2(x, y - MOUTH_Y + 0.0058, 0.0125, 0.0045)
		z -= 0.0016 * g2(x, y - MOUTH_Y, 0.017, 0.0014)
		z -= 0.0022 * g2(x, y - MOUTH_Y + 0.0145, 0.014, 0.0035)
		# the chin: small, soft and round
		z += 0.0095 * g2(x, y - CHIN_Y, 0.032, 0.017)   # (broader than it was: a blunter tip)
		# the eyes: a brow ridge over sockets the eyes sit in, the eyeballs rounding the lids out
		z -= 0.0078 * g2(ax - EYE.x, y - EYE.y, 0.025, 0.017)
		z += 0.0052 * g2(ax - EYE.x, y - EYE.y, 0.017, 0.0115)
		z += 0.0042 * g2(ax - EYE.x * 0.92, y - EYE.y - 0.031, 0.032, 0.0085)
		z -= 0.0008 * g2(x, y - EYE.y - 0.008, 0.012, 0.01)        # (the bridge's root, between the eyes)
		# high cheekbones, and a soft hollow under each, toward the jaw
		z += 0.0072 * g2(ax - 0.06, y + 0.016, 0.024, 0.017)
		p.x += 0.003 * FS * signf(x) * g2(ax - 0.07, y + 0.014, 0.025, 0.02)
		z -= 0.0032 * g2(ax - 0.06, y + 0.062, 0.02, 0.022)
		p.z += z * f * FS
	return p


# Hair (1) or skin (0) over the head: the hairline's height by the angle round the head.
static func _hairline(p: Vector3) -> float:
	return K.profile(HAIRLINE, atan2(absf(p.x), p.z)) * FS


# The parting: from the fringe's side parting at the front to the middle of the crown and straight down the back
# (the hair splits there into the two pigtails).
static func _part_x(z: float) -> float:
	return PART_X * smoothstep(-0.01, 0.08, z)


static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_r(d)
	var line := _hairline(p)
	var m := smoothstep(line - 0.008, line + 0.008, p.y + 0.0081)
	# drawn smooth and close at the sides (pulled up to the ties), fuller over the crown, gathered up at each tie
	var vol := 0.008 + 0.012 * smoothstep(-0.3, 0.9, d.y)
	for s: float in [-1.0, 1.0]:
		var td := (TIE_DIR * Vector3(s, 1, 1)).normalized()
		vol += 0.012 * exp(-(d - td).length_squared() / 0.12)
	vol *= lerpf(0.12, 1.0, smoothstep(line, line + 0.04, p.y))
	var groove := maxf(smoothstep(0.3, 0.7, d.y), smoothstep(-0.2, -0.6, d.z))
	vol -= 0.0045 * exp(-pow((p.x - _part_x(p.z)) / 0.006, 2.0)) * groove
	# soft rounded locks drawn up into the tie: ridges round the tie's axis, fading out as they gather into it
	var sd := -1.0 if p.x < _part_x(p.z) else 1.0
	var ax := (TIE_DIR * Vector3(sd, 1, 1)).normalized()
	var e1 := ax.cross(Vector3.BACK).normalized()
	var e2 := ax.cross(e1)
	var vv := (d - ax * d.dot(ax)).normalized()
	var phi := atan2(vv.dot(e2), vv.dot(e1))
	var th := acos(clampf(d.dot(ax), -1.0, 1.0))
	var ridge := pow(0.5 + 0.5 * cos(phi * 10.0 + 0.5 * sin(th * 3.0 + sd)), 1.5)
	vol += 0.0055 * ridge * smoothstep(0.18, 0.55, th) * smoothstep(line, line + 0.03, p.y)
	return p + d * lerpf(-0.012, vol, m)


# The hair over the head: a grid from the hairline (its lowest row lies on it, tucked to the skin, so the edge is a
# smooth curve however coarse the grid) up to the crown.
static func _cap(b, lat: int, lon: int) -> void:
	var rows := []
	var pts := PackedVector3Array()
	for i in lat + 1:
		rows.append([])
	for j in lon:
		var ph := TAU * j / lon
		var dir := Vector3(sin(ph), 0, cos(ph))
		# where the hairline is up this side of the head (the head's height rises with the elevation)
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


# A point over the head the way `q` points (from DC), `lift` above the hair (or above the skin, where that's
# further out).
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


# ---------------- the head: skin, ears, neck ----------------

static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_SKIN)
	_shell(b, DC, 44, 60, _head_r, "skin_pts", 1.6)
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
	_cache["skin"] = b.commit()
	return _cache["skin"]


# Grow a bag's vertices from `from` on out of design space (see GROW).
static func _grow(b, from: int) -> void:
	for i in range(from, b.v.size()):
		b.v[i] = grow(b.v[i])


# A small ear, its face turned out and a little forward, the top leaning back; a soft bowl inside the rim, a lobe.
static func _ear(b, s: float) -> void:
	var c := DC + EAR * FS * Vector3(s, 1, 1)
	var out := Vector3(s, 0.0, 0.3).normalized()
	var up := Vector3(0.0, 1.0, -0.22).normalized()
	up = (up - out * up.dot(out)).normalized()
	var fwd := out.cross(up) * s
	b.blob(c, 8, 12, func(d: Vector3) -> Vector3:
		var u := d.x * s          # out
		var v := d.y              # up
		var w := d.z              # forward
		var lobe := lerpf(0.72, 1.0, smoothstep(-0.9, 0.1, v))
		var bowl := 0.0045 * maxf(0.0, 1.0 - (v * v + w * w) / 0.55) if u > 0.0 else 0.0
		return out * (u * 0.0105 - bowl + 0.003) + up * (v * 0.026) + fwd * (w * 0.0155 * lobe))


# ---------------- the hair ----------------

# Hair from the head down toward the chest (a pigtail hangs from the head and sits on her back lower down).
static func _pig_weights(p: Vector3) -> Dictionary:
	var c := 0.6 * smoothstep(2.12, 1.86, p.y)
	return {"head": 1.0 - c, "chest": c}


static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0, 0, 0, 0), P_HAIR)
	_cap(b, 22, 60)
	_fringe(b)
	for s: float in [-1.0, 1.0]:
		_curl(b, s)
	_ahoge(b)
	b.use(_pig_weights)
	for s: float in [-1.0, 1.0]:
		_pigtail(b, s)
	_grow(b, 0)
	_cache["hair"] = b.commit()
	return _cache["hair"]


# The fringe: one soft shell swept from her parting across her forehead to her left (a shorter fall to her right),
# sculpted into FRINGE_LOCKS rounded locks whose ends come to soft points just above her brows. (One piece, so no
# lock's root or edge shows; the shader deepens the grooves between the locks.)
const FRINGE_LOCKS := 9
const FRINGE_SPLIT := 1.0 / 3.0  # where the parting falls across it


static func _fringe_path(u: float) -> Array:
	var root: Vector3
	var tip: Vector3
	var sw: float
	if u < FRINGE_SPLIT:
		var k := u / FRINGE_SPLIT          # 0 at her right temple .. 1 at the parting's front
		root = Vector3(PART_X - 0.003, lerpf(0.152, 0.12, k), lerpf(0.05, 0.095, k))
		tip = Vector3(lerpf(-0.1, -0.03, k), lerpf(0.018, 0.05, k), lerpf(0.098, 0.13, k))
		sw = -1.0 * lerpf(1.0, 0.2, smoothstep(0.6, 1.0, k))
	else:
		var k := (u - FRINGE_SPLIT) / (1.0 - FRINGE_SPLIT)
		root = Vector3(PART_X + lerpf(-0.004, 0.003, minf(k * 6.0, 1.0)), lerpf(0.12, 0.163, k), lerpf(0.095, 0.012, k))
		tip = Vector3(lerpf(-0.044, 0.108, k),lerpf(0.05, 0.016, k * k) + 0.005 * sin(k * 7.0), lerpf(0.13, 0.092, k * k))
		sw = lerpf(-0.5, 1.0, smoothstep(0.0, 0.35, k))
	# (the locks either side of the parting bow toward each other, so no wedge of the cap shows between them)
	var ctrl := [root, root.lerp(tip, 0.33) + Vector3(sw * 0.012, 0.022, 0.03), root.lerp(tip, 0.7) + Vector3(sw * 0.008, 0.008, 0.02), tip]
	return K.spline(ctrl, 30)


static func _fringe(b) -> void:
	# two shells, the short fall to her right and the long sweep to her left, meeting at the parting (one sheet
	# folded there into a fin that caught the light as a smeared haze)
	_fringe_shell(b, 0.0, FRINGE_SPLIT, 16, 0.0)
	_fringe_shell(b, FRINGE_SPLIT, 1.0, 31, 0.0016)


static func _fringe_shell(b, u0: float, u1: float, cols: int, layer: float) -> void:
	var rows := 13
	var top := []
	var bot := []
	var uvs := []
	for r in rows:
		top.append([])
		bot.append([])
		uvs.append([])
	for c in cols:
		var u := lerpf(u0, u1, float(c) / (cols - 1))
		var d := absf(fposmod(u * FRINGE_LOCKS, 1.0) - 0.5) * 2.0     # 0 down a lock's middle, 1 between two
		var reach := 1.0 - 0.17 * pow(d, 1.3)                           # (so each lock ends in a soft point)
		if u <= 0.0 or u >= 1.0:
			reach -= 0.05
		elif c == 0 or c == cols - 1:
			reach = maxf(reach, 0.93)   # (the two shells' ends at the parting overlap, no gap between)
		var sp := _fringe_path(u - 0.0001 if c == cols - 1 and u1 < 1.0 else u)   # (the short fall's own last lock)
		for r in rows:
			var t := float(r) / (rows - 1) * reach
			var f := t * (sp.size() - 1)
			var i := mini(int(f), sp.size() - 2)
			var q: Vector3 = (sp[i] as Vector3).lerp(sp[i + 1], f - i)
			var lift := -0.006 + layer + 0.0095 * smoothstep(0.0, 0.22, t) + 0.0085 * sin(PI * minf(t * 1.15, 1.0)) * (1.0 - 0.5 * t)
			var bulge := 0.0042 * (1.0 - d * d) * smoothstep(0.04, 0.3, t) * (1.0 - 0.5 * smoothstep(0.6, 1.0, t))
			var th := lerpf(0.009, 0.0035, smoothstep(0.45, 1.0, t))
			top[r].append(_over(q, lift + bulge))
			bot[r].append(_over(q, lift - th))
			uvs[r].append(Vector2(u, t))
	var fc := DC + Vector3(0.0, 0.1, 0.04)
	b.group()
	b.paint(Color(0.3, 0, 0, 0.6), P_HAIR)
	b.grid(top, func(p: Vector3) -> Vector3: return p - DC, false, uvs)
	b.group()
	b.grid(bot, func(p: Vector3) -> Vector3: return DC - p, false, uvs)
	# close its ends and its pointed edge
	b.group()
	b.grid([top[rows - 1], bot[rows - 1]], func(p: Vector3) -> Vector3: return p - fc, false, [uvs[rows - 1], uvs[rows - 1]])
	for c in [0, cols - 1]:
		var a1 := []
		var a2 := []
		var uv1 := []
		for r in rows:
			a1.append(top[r][c])
			a2.append(bot[r][c])
			uv1.append(uvs[r][c])
		b.group()
		b.grid([a1, a2], func(p: Vector3) -> Vector3: return p - fc, false, [uv1, uv1])


# A lock framing her face: from under the fringe at the temple, down past the cheek, close to it, to her jaw, where
# its end turns up into a ringlet.
static func _curl(b, s: float) -> void:
	var m := Vector3(s, 1, 1)
	var ctrl := [Vector3(0.07, 0.07, 0.1), Vector3(0.088, 0.05, 0.088), CURL_ROOT, Vector3(0.102, -0.002, 0.07), Vector3(0.094, -0.035, 0.07), Vector3(0.084, -0.06, 0.07)]
	var sp := K.spline(ctrl, 14)
	var path := []
	for i in sp.size():
		var t := float(i) / (sp.size() - 1)
		# (from under the fringe, a soft S as it falls, a little off the cheek)
		path.append(_over((sp[i] as Vector3) * m, 0.002 + 0.005 * smoothstep(0.1, 0.5, t)) + Vector3(s * 0.004 * sin(t * TAU), 0, 0.003 * sin(t * TAU)))
	# the ringlet: out, under and back up
	var e: Vector3 = path[path.size() - 1]
	var o := Vector3(s * 0.4, 0.0, 0.9).normalized()   # (out over the cheek, toward the front)
	var ring := 0.013
	for i in range(1, 13):
		var a := float(i) / 12.0 * 6.6
		var r := ring * (1.0 - 0.45 * float(i) / 12.0)
		path.append(e + Vector3(0, -ring - 0.002, 0) + o * sin(a) * r * 1.1 + Vector3(0, cos(a) * r, 0))
	b.group()
	b.use(K.HEAD)
	b.paint(Color(K.hash1(s * 4.0 + 9.0), 0, 0, 1), P_CURL)
	var cnt := path.size()
	_lock(b, path, Vector3(s, 0, 0.5).normalized(), 6,
			func(t: float) -> float: return lerpf(0.014, 0.024, smoothstep(0.0, 0.3, t)) * lerpf(1.0, 0.6, smoothstep(0.35, 0.6, t)) * (1.0 - smoothstep(0.85, 1.0, t) * 0.7),
			func(t: float) -> float: return lerpf(0.005, 0.012, smoothstep(0.0, 0.3, t)) * (1.0 - smoothstep(0.85, 1.0, t) * 0.5))


# The stray curl on top of her head (it nods): up from the crown and over in a loop.
static func _ahoge(b) -> void:
	var r := DC + AHOGE_ROOT * FS
	var ctrl := [r + Vector3(0, -0.008, 0.004), r, r + Vector3(0.002, 0.03, 0.008), r + Vector3(0.006, 0.054, -0.004), r + Vector3(0.008, 0.058, -0.03),
			r + Vector3(0.009, 0.04, -0.04), r + Vector3(0.008, 0.028, -0.026), r + Vector3(0.007, 0.034, -0.014)]
	var path := K.spline(ctrl, 22)
	b.group()
	b.use(K.HEAD)
	b.paint(Color(0.37, 0, 0, 1), P_AHOGE)
	_lock(b, path, Vector3.RIGHT, 6,
			func(t: float) -> float: return 0.016 * (0.7 + 0.3 * sin(PI * minf(t * 1.6, 1.0))) * (1.0 - smoothstep(0.65, 1.0, t) * 0.8),
			func(t: float) -> float: return 0.006 * (1.0 - smoothstep(0.65, 1.0, t) * 0.5))


# A pigtail's centre line, from the tie: out and a touch up, then falling behind the shoulder, a flick out at the end.
static func _pig_path(s: float) -> Array:
	var key := "pig_path%d" % int(s)
	if _cache.has(key):
		return _cache[key]
	var t: Vector3 = tie(s)[0]
	var m := Vector3(s, 1, 1)
	var ctrl := [t, t + Vector3(0.028, 0.008, -0.014) * m, t + Vector3(0.054, -0.01, -0.036) * m, t + Vector3(0.076, -0.05, -0.064) * m,
			t + Vector3(0.082, -0.13, -0.09) * m, t + Vector3(0.08, -0.23, -0.106) * m, t + Vector3(0.086, -0.33, -0.1) * m,
			t + Vector3(0.1, -0.42, -0.085) * m, t + Vector3(0.118, -0.475, -0.064) * m]
	_cache[key] = K.spline(ctrl, 16)
	return _cache[key]


# A pigtail's radius along it (f 0 at the tie .. 1 at the tip): gathered at the tie, full and round, tapering.
static func _pig_r(f: float) -> float:
	var r := 0.011 + 0.035 * smoothstep(0.0, 0.2, f) - 0.008 * smoothstep(0.3, 0.75, f)
	return r * (1.0 - 0.55 * smoothstep(0.72, 1.0, f))


# One pigtail: a hidden core and six locks round it, twisting a little as they fall; each lock's end turns out and up
# into a ringlet, so the pigtail ends in a bunch of springy curls.
static func _pigtail(b, s: float) -> void:
	var path := _pig_path(s)
	var fr := K.frames(path, Vector3.UP)
	var n := path.size()
	b.group()
	b.paint(Color(0.5, 0, 0, 1), P_PIG)
	var rings := []
	for i in n:
		var f := float(i) / (n - 1)
		if f > 0.82:
			break
		var ring := []
		for j in 8:
			var a := TAU * j / 8.0
			ring.append((path[i] as Vector3) + ((fr[i][0] as Vector3) * cos(a) + (fr[i][1] as Vector3) * sin(a)) * _pig_r(f) * 0.72)
		rings.append(ring)
	b.tube(rings, true)
	var locks := 6
	for k in locks:
		var phi := TAU * k / locks + 0.35 * sin(k * 2.3 + s)
		var seed := K.hash1(k * 7.1 + s * 3.3)
		var end := 0.8 + 0.1 * seed
		var centres := []
		var radii := []
		var last_dir := Vector3.ZERO
		var last_tan := Vector3.ZERO
		var last_c := Vector3.ZERO
		var last_r := 0.0
		for i in n:
			var f := float(i) / (n - 1)
			if f > end + 0.001:
				break
			var ang := phi + 1.3 * f * s
			var side: Vector3 = fr[i][0]
			var up: Vector3 = fr[i][1]
			var dir := side * cos(ang) + up * sin(ang)
			var rc := _pig_r(f)
			var c: Vector3 = (path[i] as Vector3) + dir * rc * (lerpf(0.18, 0.56, smoothstep(0.0, 0.2, f)) + 0.35 * smoothstep(0.6, 1.0, f))
			centres.append(c)
			radii.append(rc * 0.6)
			last_dir = dir
			last_tan = fr[i][2]
			last_c = c
			last_r = rc * 0.6
		# the ringlet: on down, out and round up, a turn and a half, getting smaller
		var cr := lerpf(0.017, 0.024, seed)
		var turns := 1.25 + 0.35 * seed
		var m := 14
		for i in range(1, m + 1):
			var u := float(i) / m
			var a := u * turns * TAU
			var rr := cr * (1.0 - 0.45 * u)
			var p := last_c + last_tan * (sin(a) * rr + 0.012 * u) + last_dir * (1.0 - cos(a)) * rr + last_dir.cross(last_tan) * 0.006 * u * s
			centres.append(p)
			radii.append(last_r * lerpf(0.75, 0.3, u) + 0.0015)
		var cnt := centres.size()
		b.group()
		b.paint(Color(seed, 0, 0, 1), P_PIG)
		b.sweep(centres, last_dir, 6, func(i: int, j: int) -> Vector2:
			var a := TAU * j / 6.0
			var rr: float = radii[i] * (1.0 - smoothstep(cnt - 3, cnt - 1, i) * 0.6)
			return Vector2(cos(a) * rr, sin(a) * rr * 0.72), true)


# ---------------- the bows ----------------

static func _bow_mesh() -> ArrayMesh:
	if _cache.has("bows"):
		return _cache["bows"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	for s: float in [-1.0, 1.0]:
		_bow(b, s)
	_grow(b, 0)
	_cache["bows"] = b.commit()
	return _cache["bows"]


# A ribbon: rows of points across it (left .. right) along a path; UV2 = (metres along, metres across) for the dots.
static func _ribbon(b, rows: Array, out: Callable) -> void:
	var uv2s := []
	var along := 0.0
	for i in rows.size():
		if i > 0:
			along += ((rows[i][rows[i].size() / 2] as Vector3) - (rows[i - 1][rows[i].size() / 2] as Vector3)).length()
		var r := []
		var across := 0.0
		for j in rows[i].size():
			if j > 0:
				across += ((rows[i][j] as Vector3) - (rows[i][j - 1] as Vector3)).length()
			r.append(Vector2(along, across))
		uv2s.append(r)
	b.grid(rows, out, false, [], uv2s)


static func _bow_axes(s: float) -> Array:
	var bn := Vector3(0.38 * s, 0.3, 0.87).normalized()
	var la := Vector3.UP.cross(bn).normalized()
	return [bn, la, bn.cross(la).normalized()]


# One bow, tied round the pigtail at the tie: a knot, two plump loops out either side, two tails with notched ends
# hanging down over the pigtail.
static func _bow(b, s: float) -> void:
	var t: Array = tie(s)
	var T: Vector3 = t[0]
	var N: Vector3 = t[1]
	var path := _pig_path(s)
	var D := ((path[3] as Vector3) - (path[0] as Vector3)).normalized()      # the pigtail leaving the tie
	var axes := _bow_axes(s)
	var Bn: Vector3 = axes[0]      # the bow's face: out, a little up, to the front
	var La: Vector3 = axes[1]      # the loops' axis (level across its face)
	var Wd: Vector3 = axes[2]      # across the ribbon
	var kc := T + N * 0.018 + Bn * 0.012
	# the knot: a short band wrapped round, plump in the middle
	b.group()
	b.paint(Color(1, 1, 1), P_BOW)
	var knot := []
	for i in 13:
		var a := TAU * i / 12.0
		var row := []
		for j in 5:
			var v := (j / 4.0 - 0.5)
			var r := 0.0125 * (1.0 - 0.25 * v * v * 4.0)
			row.append(kc + (Bn * cos(a) + La * sin(a) * 0.75) * r + Wd * v * 0.026)
		knot.append(row)
	_ribbon(b, knot, func(p: Vector3) -> Vector3: return p - kc)
	# the loops: plump satin pillows out either way, rising a little (a V), pinched into the knot, a soft fold down the
	# middle of each and a dimple at its open end
	for sd: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_BOW)
		var L := 0.068
		var ax := (La * sd + Vector3.UP * 0.45 + N * 0.12).normalized()
		var w0 := Bn.cross(ax).normalized()
		var bn := ax.cross(w0).normalized()
		if bn.dot(Bn) < 0.0:
			bn = -bn
		var c0 := kc + ax * (L * 0.5 + 0.003)
		b.blob(c0, 9, 12, func(d: Vector3) -> Vector3:
			var u := d.y          # along the loop: -1 at the knot .. 1 its end
			var v := d.x          # across
			var w := d.z          # through (front +)
			var hw := 0.025 * lerpf(0.3, 1.0, smoothstep(-1.0, 0.4, u)) * (1.0 - 0.12 * smoothstep(0.8, 1.0, u))
			var ht := 0.011 * lerpf(0.45, 1.0, smoothstep(-1.0, 0.2, u))
			var fold := 0.0035 * exp(-pow(v / 0.35, 2.0)) * smoothstep(-0.3, 0.9, u) * maxf(w, 0.0)
			var dimple := 0.006 * smoothstep(0.7, 1.0, u) * (1.0 - v * v)
			return ax * (u * L * 0.5 - dimple) + w0 * (v * hw) + bn * (w * ht - fold))
	# the tails, over the pigtail, a V cut out of each end
	for sd: float in [-1.0, 1.0]:
		b.group()
		b.paint(Color(1, 1, 1), P_TAIL)
		var ctrl := [kc + La * sd * 0.005, kc + La * sd * 0.014 + D * 0.012 + N * 0.01 + Bn * 0.006 + Vector3(0, -0.02, 0),
				kc + La * sd * 0.024 + D * 0.02 + N * 0.02 + Bn * 0.008 + Vector3(0, -0.058, 0), kc + La * sd * 0.032 + D * 0.026 + N * 0.026 + Bn * 0.006 + Vector3(0, -0.1, 0)]
		var tp := K.spline(ctrl, 10)
		var rows := []
		for i in tp.size():
			var f := float(i) / (tp.size() - 1)
			# keep it outside the pigtail
			var best := 0
			for j in path.size():
				if (path[j] as Vector3).distance_to(tp[i]) < (path[best] as Vector3).distance_to(tp[i]):
					best = j
			var outv: Vector3 = (tp[i] as Vector3) - (path[best] as Vector3)
			var need := _pig_r(float(best) / (path.size() - 1)) + 0.006
			var p: Vector3 = tp[i]
			if outv.length() < need:
				p = (path[best] as Vector3) + outv.normalized() * need
			var tng: Vector3 = ((tp[mini(i + 1, tp.size() - 1)] as Vector3) - (tp[maxi(i - 1, 0)] as Vector3)).normalized()
			var acr := (La - tng * La.dot(tng)).normalized()
			var wid := lerpf(0.018, 0.026, f)
			var row := []
			for j in 3:
				var v := j / 2.0 - 0.5
				var q := p + acr * v * wid
				if i == tp.size() - 1 and j == 1:
					q -= tng * 0.012   # the notch
				row.append(q)
			rows.append(row)
		_ribbon(b, rows, func(p: Vector3) -> Vector3: return p - T)


# ---------------- the material ----------------

static func material(two_sided: bool, palette := {}) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")
	return K.material("sara_head" + ("2" if two_sided else ""), head + _code(), params)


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
	var tl: Array = tie(1.0)
	var code := SHADER.replace("$DC", _v3(DC)).replace("$EYE", "vec2(%.5f, %.5f)" % [EYE.x, EYE.y]) \
			.replace("$TIE_P", _v3(tl[0])).replace("$TIE_D", _v3(TIE_DIR.normalized())).replace("$PART_X", "%.4f" % PART_X) \
			.replace("$CURL", _v3(DC + CURL_ROOT * FS)).replace("$AHOGE", _v3(DC + AHOGE_ROOT * FS)).replace("$EAR", _v3(DC + EAR * FS)).replace("$FS", "%.4f" % FS).replace("$NOSE_Y", "%.4f" % NOSE_Y).replace("$MOUTH_Y", "%.4f" % MOUTH_Y).replace("$CHIN_Y", "%.4f" % CHIN_Y).replace("$MOUTH_PART", "%.5f" % MOUTH_PART) \
			.replace("$PIVOT", _v3(PIVOT)).replace("$GROW", "%.5f" % GROW) \
			.replace("$BOW_U", _v3(_bow_axes(1.0)[1])).replace("$BOW_V", _v3(_bow_axes(1.0)[2])) \
			.replace("$FRINGE_N", "%.1f" % FRINGE_LOCKS).replace("$HL_N", str(HAIRLINE.size())) \
			.replace("$HL_A", ", ".join(ha)).replace("$HL_Y", ", ".join(hy))
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 brows_col; uniform vec3 lashes_col; uniform vec3 lids_col;
uniform vec3 lips_col; uniform vec3 blush_col;
uniform vec3 ribbon_col; uniform vec3 ribbon_dots_col; uniform vec3 glint_col;
uniform float mouth_open = 0.0;   // (0 shut .. 1 her lips parted their widest: scripts/mouth_rig.gd)
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying vec2 rib;

const vec3 DC = $DC;
const vec2 EYE = $EYE;
const vec3 TIE_P = $TIE_P;
const vec3 TIE_D = $TIE_D;
const float PART_X = $PART_X;
const vec3 CURL = $CURL;
const vec3 AHOGE = $AHOGE;
const vec3 EAR = $EAR;
const float FS = $FS;
const float NOSE_Y = $NOSE_Y;
const float MOUTH_Y = $MOUTH_Y;
const float CHIN_Y = $CHIN_Y;
const float MOUTH_PART = $MOUTH_PART;
const vec3 PIVOT = $PIVOT;
const float GROW = $GROW;
const vec3 BOW_U = $BOW_U;
const vec3 BOW_V = $BOW_V;
const float HL_A[$HL_N] = float[$HL_N]($HL_A);
const float HL_Y[$HL_N] = float[$HL_N]($HL_Y);

vec3 turn(vec3 v, vec3 ax, float a) {
	float c = cos(a), s = sin(a);
	return v * c + cross(ax, v) * s + ax * dot(ax, v) * (1.0 - c);
}

void vertex() {
	rp = PIVOT + (CUSTOM0.xyz - PIVOT) / GROW;   // (back into design space, where every number here was drawn)
	part = CUSTOM0.w;
	vcol = COLOR;
	rib = UV2;
	float side = rp.x < 0.0 ? -1.0 : 1.0;
	vec3 mir = vec3(side, 1.0, 1.0);
	float t = TIME;
	vec3 moved = rp;
	if ((part > 1.5 && part < 2.5) || part > 5.5) {
		// the pigtails swing from their ties like slow pendulums, the tips lagging behind; the two a little out of step
		vec3 tie = TIE_P * mir;
		vec3 rel = rp - tie;
		float dist = length(rel);
		float w = smoothstep(0.0, 0.1, dist);
		float ph = t + (side > 0.0 ? 0.0 : 1.9);
		float lag = dist * 5.0;
		float sw = (0.085 * sin(ph * 1.55 - lag) + 0.03 * sin(ph * 2.6 + 1.3 - lag * 1.4)) * w;
		float fb = (0.06 * sin(ph * 1.2 + 0.8 - lag)) * w;
		rel = turn(rel, vec3(0.0, 0.0, 1.0), sw * side);
		rel = turn(rel, vec3(1.0, 0.0, 0.0), fb);
		moved = tie + rel;
		if (part > 5.5) {
			// the bow's tails flutter as well
			float f = smoothstep(0.012, 0.09, dist);
			moved += vec3(side * 0.6, 0.1, 0.55) * f * f * (0.006 * sin(t * 6.3 + dist * 70.0) + 0.003 * sin(t * 9.1 + dist * 40.0));
		}
	} else if (part > 2.5 && part < 3.5) {
		// the curls by her face bob
		vec3 root = CURL * mir;
		vec3 rel = rp - root;
		float w = smoothstep(0.0, 0.12, length(rel));
		float ph = t * 1.9 + (side > 0.0 ? 0.0 : 2.4) - length(rel) * 8.0;
		rel = turn(rel, vec3(0.0, 0.0, 1.0), 0.07 * sin(ph) * w * side);
		rel = turn(rel, vec3(1.0, 0.0, 0.0), 0.05 * sin(ph * 0.8 + 1.0) * w);
		moved = root + rel;
	} else if (part > 3.5 && part < 4.5) {
		// the stray curl on top nods and sways
		vec3 rel = rp - AHOGE;
		float w = smoothstep(0.0, 0.05, length(rel));
		rel = turn(rel, vec3(1.0, 0.0, 0.0), (0.22 * sin(t * 2.3) + 0.06 * sin(t * 5.1)) * w);
		rel = turn(rel, vec3(0.0, 0.0, 1.0), 0.12 * sin(t * 1.7 + 0.5) * w);
		moved = AHOGE + rel;
	}
	VERTEX += (moved - rp) * GROW;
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
// a four-pointed sparkle, u in units of its reach
float star4(vec2 u) { u = abs(u); return inside(sqrt(u.x) + sqrt(u.y) - 1.0); }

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

// the lids, t -1 at the inner corner .. 1 at the outer (lifted a touch)
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return 0.0162 * pow(k, 0.5) * (1.0 + 0.06 * t) + 0.0016 * t - 0.0006; }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return -0.0098 * pow(k, 0.72) + 0.0012 * t - 0.0004; }

// One eye: q from its middle, x toward the outer corner; side: which eye (1 her left), so both catch the light alike.
vec4 eye(vec2 q, float side, out float wet) {
	wet = 0.0;
	float W = 0.0268;
	float t = clamp(q.x / W, -1.0, 1.0);
	float up = lid_up(t);
	float lo = lid_lo(t);
	float din = max(max(q.y - up, lo - q.y), abs(q.x) - W);
	vec3 col = vec3(0.0);
	float cov = 0.0;
	if (din < 0.004) {
		vec3 white = vec3(0.97, 0.955, 0.95) * (1.0 - 0.16 * smoothstep(0.45, 1.0, abs(t)));
		white = mix(white, white * vec3(0.76, 0.72, 0.84), smoothstep(-0.008, 0.0, q.y - up));
		vec2 ic = vec2(-0.0009, 0.0012);
		vec2 iq = (q - ic) / vec2(0.0121, 0.0134);
		float r = length(iq);
		float ang = atan(iq.y, iq.x);
		// the iris: deep in the lid's shade at the top, clear and light below, a gold ring round the pupil, fine streaks
		vec3 deep = eyes_col * 0.4;
		vec3 clear = mix(eyes_col * 1.32, vec3(0.8, 0.93, 0.8), 0.22);
		vec3 iris = mix(clear, deep, smoothstep(-0.7, 0.8, iq.y));
		float streak = 0.5 + 0.5 * sin(ang * 27.0 + sin(ang * 6.0) * 2.5);
		iris *= 0.84 + 0.26 * streak * smoothstep(0.36, 0.75, r);
		iris = mix(iris, vec3(0.84, 0.74, 0.44), (1.0 - smoothstep(0.3, 0.56, r)) * 0.42);
		iris = mix(iris, eyes_ring_col * 0.75, smoothstep(0.76, 0.97, r));
		iris = mix(iris, vec3(0.035, 0.03, 0.05), 1.0 - smoothstep(0.29, 0.35, length(iq / vec2(0.86, 1.0))));
		float cres = smoothstep(0.36, 0.62, r) * (1.0 - smoothstep(0.66, 0.9, r)) * smoothstep(0.05, -0.65, iq.y);
		iris = mix(iris, eyes_col * 1.7 + 0.1, cres * 0.5);
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		// catchlights: a big soft one up high, a small round one low, and a tiny four-pointed star by the big one
		vec2 g1 = ic + vec2(-0.0041 * side, 0.0047);
		vec2 g2 = ic + vec2(0.0037 * side, -0.0043);
		float glint = inside(length((q - g1) / vec2(1.0, 1.2)) - 0.0028);
		glint = max(glint, inside(length(q - g2) - 0.0011) * 0.85);
		float tw = 0.85 + 0.2 * sin(TIME * 2.2 + side);
		glint = max(glint, star4((q - g1 - vec2(0.0056 * side, 0.0016)) / (0.0028 * tw)) * 0.95);
		col = mix(col, vec3(1.0), glint * in_iris);
		wet = 1.0;
		cov = inside(din);
	}
	// the lash line, thicker toward the outer corner, on into a flick of liner; a few lashes off its outer half
	float lw = mix(0.0019, 0.0038, smoothstep(-0.6, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.96, W * 1.02, abs(q.x)));
	vec2 wa = vec2(W * 0.8, lid_up(0.8) + 0.0014);
	vec2 wb = vec2(W + 0.0078, lid_up(1.0) + 0.0058);
	float hw = clamp(dot(q - wa, wb - wa) / dot(wb - wa, wb - wa), 0.0, 1.0);
	lash = max(lash, inside(seg_d(q, wa, wb) - mix(0.0018, 0.0002, pow(hw, 0.8))));
	for (int k = 0; k < 3; k++) {
		float tk = 0.3 + 0.22 * float(k);
		vec2 a = vec2(tk * W, lid_up(tk) + 0.002);
		vec2 b = a + vec2(0.0026 + 0.0014 * float(k), 0.0036 - 0.0004 * float(k));
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		lash = max(lash, inside(seg_d(q, a, b) - mix(0.00075, 0.0001, hk)));
	}
	// fine lower lashes on the outer half
	float low_line = band(q.y - lo + 0.0004, 0.00042) * smoothstep(-0.1, 0.55, t) * (1.0 - smoothstep(W * 0.94, W * 1.0, abs(q.x))) * 0.75;
	for (int k = 0; k < 2; k++) {
		float tk = 0.55 + 0.25 * float(k);
		vec2 a = vec2(tk * W, lid_lo(tk) - 0.0003);
		vec2 b = a + vec2(0.0014, -0.0017);
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		low_line = max(low_line, inside(seg_d(q, a, b) - mix(0.0004, 0.0001, hk)) * 0.8);
	}
	float crease = band(q.y - up - 0.0056 + 0.0022 * t * t, 0.00048) * (1.0 - smoothstep(0.5, 0.92, abs(t + 0.05))) * 0.38;
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	col = mix(col, lashes_col, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	col = mix(col, skin_col * vec3(0.72, 0.62, 0.66), crease * (1.0 - cov));
	cov = max(cov, crease);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec, inout vec3 emit) {
	vec2 f = (p.xy - DC.xy) / FS;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// the forehead a shade cooler and deeper under the fringe; contour at the sides of the face
	c *= 1.0 - 0.12 * smoothstep(0.03, 0.07, f.y);
	c *= 1.0 - 0.07 * smoothstep(0.065, 0.1, ax) * smoothstep(0.02, -0.07, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	// blush on the apples of the cheeks, with three tiny strokes of it
	float bl = exp(-pow((ax - 0.059) / 0.021, 2.0) - pow((f.y + 0.03) / 0.0135, 2.0));
	c = mix(c, blush_col, bl * 0.5);
	vec2 bq = vec2(ax - 0.059, f.y + 0.03);
	float strokes = 0.0;
	for (int k = -1; k <= 1; k++) {
		vec2 a = vec2(float(k) * 0.0065 - 0.002, -0.0035);
		strokes = max(strokes, inside(seg_d(bq, a, a + vec2(0.004, 0.0068)) - 0.00055));
	}
	c = mix(c, blush_col * 0.82, strokes * 0.45);
	// soft light on the cheekbones, down the bridge of the nose and on the chin, so the face has some modelling
	c = mix(c, c * 1.07 + vec3(0.025, 0.018, 0.015), exp(-pow((ax - 0.05) / 0.02, 2.0) - pow((f.y + 0.012) / 0.01, 2.0)) * 0.5);
	c = mix(c, c * 1.06 + vec3(0.02), exp(-pow(f.x / 0.005, 2.0) - pow((f.y + 0.016) / 0.02, 2.0)) * 0.45);
	c = mix(c, c * 1.05 + vec3(0.02), exp(-pow(f.x / 0.012, 2.0) - pow((f.y - CHIN_Y + 0.003) / 0.008, 2.0)) * 0.4);
	c *= 1.0 - 0.06 * exp(-pow((ax - 0.064) / 0.016, 2.0) - pow((f.y + 0.056) / 0.02, 2.0));   // (under the cheekbones)
	// the nose: rosy at the tip, a soft shade beneath it, nostrils barely there
	c = mix(c, blush_col, exp(-pow(f.x / 0.007, 2.0) - pow((f.y - NOSE_Y - 0.001) / 0.006, 2.0)) * 0.12);
	c *= 1.0 - 0.07 * exp(-pow(f.x / 0.0075, 2.0) - pow((f.y - NOSE_Y + 0.0095) / 0.0022, 2.0));
	c *= 1.0 - 0.05 * inside(length((vec2(ax, f.y) - vec2(0.0064, NOSE_Y - 0.0064)) / vec2(0.0022, 0.0011)) - 1.0);
	// the lids: a wash of mauve shadow, deepest at the outer corner, a little shimmer in it
	vec2 q = vec2((ax - EYE.x) / 0.93, f.y - EYE.y);   // (the eyes drawn 7% narrower than their numbers)
	float lt = clamp(q.x / 0.0268, -1.0, 1.0);
	float ly = q.y - lid_up(lt);
	float shadow = smoothstep(0.009, 0.0, ly) * step(0.0, ly) * smoothstep(1.2, 0.55, abs(q.x / 0.0268 - 0.15)) * (0.5 + 0.5 * smoothstep(-0.5, 0.9, lt));
	c = mix(c, lids_col, shadow * 0.55);
	emit += glint_col * shadow * step(0.88, h3(floor(vec3(p * 2400.0)))) * 0.25;
	// a soft glow under each eye (the "smiling eyes" puff)
	c = mix(c, c * 1.04 + vec3(0.02, 0.0, 0.01), exp(-pow(q.x / 0.018, 2.0) - pow((q.y + 0.015) / 0.0028, 2.0)) * 0.6);
	// brows: soft, arched, fuller at the inner end, feathered
	vec2 bqq = vec2(ax - EYE.x - 0.002, f.y - EYE.y - 0.03);
	float bt = bqq.x / 0.027;
	float by = bqq.y - 0.0052 * (1.0 - pow((bt - 0.15) / 1.15, 2.0)) + 0.0012 * bt;
	float bw = mix(0.0022, 0.0007, smoothstep(-0.9, 1.0, bt));
	float brow = band(by, bw) * smoothstep(-1.08, -0.85, bt) * (1.0 - smoothstep(0.85, 1.05, bt));
	brow *= 0.78 + 0.22 * n3(vec3(f.x * 3000.0, f.y * 900.0, 1.0));
	c = mix(c, brows_col, clamp(brow, 0.0, 1.0) * 0.9);
	// the eyes
	float wet;
	vec4 e = eye(q, side, wet);
	c = mix(c, e.rgb, e.a);
	if (e.a > 0.5 && wet > 0.5) { rough = 0.08; spec = 0.75; }
	// the mouth: a closed, sweet smile, its corners tucked up; soft rosy lips, a little shine on the lower one
	float mx = f.x / 0.017;
	float my = MOUTH_Y + 0.0044 * mx * mx;
	float lwm = mix(0.00085, 0.00045, smoothstep(0.2, 1.0, abs(mx)));
	// (standing about, the demon's lips part a little now and then: mouth_open, from scripts/mouth_rig.gd. The parting is
	// widest in the middle and shut at the corners, the lower lip going most of the way; shut, all this is the closed smile)
	float hgt = mouth_open * MOUTH_PART * pow(max(1.0 - mx * mx, 0.0), 0.75);
	float top = my + 0.3 * hgt;
	float bot = my - 0.7 * hgt;
	float gd = max(f.y - top, bot - f.y);   // (inside the parting below 0; shut, the distance from the line)
	float line = band(gd, lwm) * (1.0 - smoothstep(0.95, 1.1, abs(mx)));
	float tick = inside(seg_d(vec2(ax, f.y), vec2(0.0162, MOUTH_Y + 0.0043), vec2(0.0182, MOUTH_Y + 0.0066)) - 0.0004);
	float upper = exp(-pow(f.x / 0.0135, 2.0) - pow((f.y - top - 0.0038) / 0.0024, 2.0));
	float lower = exp(-pow(f.x / 0.0115, 2.0) - pow((f.y - bot + 0.0056) / 0.0032, 2.0));
	c = mix(c, lips_col, upper * 0.32);
	c = mix(c, mix(c, lips_col * 1.06, 0.8), lower * 0.62);
	c = mix(c, vec3(1.0, 0.92, 0.92), exp(-pow((f.x + 0.0025) / 0.003, 2.0) - pow((f.y - bot + 0.0062) / 0.0009, 2.0)) * 0.35);
	if (mouth_open > 0.0) {
		// a soft dark rose inside, the edge of her top teeth just showing in the middle
		vec3 deep = lips_col * vec3(0.34, 0.15, 0.2);
		float teeth = smoothstep(top - 0.5 * hgt, top - 0.38 * hgt, f.y) * (1.0 - smoothstep(0.3, 0.55, abs(mx)));
		deep = mix(deep, vec3(0.95, 0.91, 0.9), teeth * 0.85);
		c = mix(c, deep, inside(gd) * (1.0 - smoothstep(0.95, 1.05, abs(mx))));
	}
	c = mix(c, lips_col * 0.48, max(line, tick) * 0.92);
	if (lower > 0.4) { rough = 0.35; spec = 0.55; }
	return c;
}

// tiny four-pointed glints that twinkle now and then (drawn facing the camera)
float twinkle(vec3 p, vec3 cam_r, vec3 cam_u, vec3 nrm, float dens, float rate) {
	vec3 cell = floor(p * dens);
	float h = h3(cell + 7.3);
	if (h < 0.86) { return 0.0; }
	vec3 cen = (cell + 0.5 + (vec3(h3(cell + 1.0), h3(cell + 2.0), h3(cell + 3.0)) - 0.5) * 0.3) / dens;
	vec3 rel = p - cen;
	vec2 u = vec2(dot(rel, cam_r), dot(rel, cam_u)) * dens / 0.42;
	float life = pow(max(sin(TIME * rate * (0.6 + h) + h * 91.0), 0.0), 10.0);
	return star4(u / max(life, 0.05)) * life * (0.4 + 0.6 * star4(u * 2.2 / max(life, 0.05)));
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.55;
	float spec = 0.4;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.2;
	vec3 vn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 q = rp - DC;
	if (part < 0.5) {
		// skin: warm, a faint glow through it
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		back = skin_col * vec3(0.55, 0.22, 0.16) * 0.45;
		if (q.y > -0.175 && q.z > 0.02 && abs(q.x) < 0.135) {
			c = face(c, rp, rough, spec, emit);
		}
		// the ears warmer, shaded in their bowls
		vec3 eq = vec3(abs(rp.x), rp.y, rp.z) - EAR;
		if (abs(rp.x) > 0.09) {
			float ear = exp(-dot(eq.yz / vec2(0.032, 0.021), eq.yz / vec2(0.032, 0.021)));
			c = mix(c, blush_col, ear * 0.25);
			c *= 1.0 - 0.18 * exp(-dot(eq.yz / vec2(0.012, 0.007), eq.yz / vec2(0.012, 0.007))) * smoothstep(0.104, 0.11, abs(rp.x));
		}
		// a soft shade on the neck under the jaw
		if (q.y < -0.1) {
			c *= 1.0 - 0.16 * smoothstep(-0.215, -0.165, q.y) * smoothstep(-0.115, -0.15, q.y) * smoothstep(-0.02, 0.04, q.z);
		}
		// the hairline painted on just under the cap's edge, fine roots instead of a jagged line
		if (q.y > -0.14) {
			float az = atan(abs(q.x), q.z);
			float line = hairline(az);
			float roots = 0.5 + 0.5 * sin(az * 420.0 + n3(rp * 300.0) * 3.0);
			float hl = smoothstep(line - 0.007, line + 0.001, q.y + 0.0025 * roots);
			c = mix(c, mix(hair_dark_col, hair_col, 0.7) * 0.92, hl);
		}
		rim = 0.15;
	} else if (part < 4.5) {
		// violet hair: locks each their own tone, fine strands, darker at the roots and underneath, a soft
		// iridescent shine, now and then a tiny star twinkling in it
		float s;
		float root;
		float seed = vcol.r;
		if (vcol.a < 0.5) {
			// the cap: strands run up to the nearer tie
			float sd = q.x - PART_X * smoothstep(-0.01, 0.08, q.z) < 0.0 ? -1.0 : 1.0;
			vec3 ax = TIE_D * vec3(sd, 1.0, 1.0);
			vec3 e1 = normalize(cross(ax, vec3(0.0, 0.0, 1.0)));
			vec3 e2 = cross(ax, e1);
			vec3 nq = normalize(q);
			vec3 v = normalize(nq - ax * dot(nq, ax));
			float th = acos(clamp(dot(nq, ax), -1.0, 1.0));
			// (the same ridges the cap is sculpted with: one lock per ridge, its edges in the valleys)
			s = ((atan(dot(v, e2), dot(v, e1)) * 10.0 + 0.5 * sin(th * 3.0 + sd)) / 6.2832 + 0.5) * 4.0;
			float az = atan(abs(q.x), q.z);
			root = smoothstep(0.0, 0.03, q.y - hairline(az)) * 0.6 + 0.4;
			root *= 1.0 - 0.3 * exp(-pow((q.x - PART_X * smoothstep(-0.01, 0.08, q.z)) / 0.006, 2.0));
		} else if (vcol.a < 0.8) {
			// the fringe's shell: FRINGE_LOCKS locks across it
			s = UV.x * $FRINGE_N * 4.0;
			root = 0.7 + 0.3 * smoothstep(0.0, 0.35, UV.y);
		} else {
			s = UV.x * 16.0 + seed * 7.0;
			root = 0.75 + 0.25 * smoothstep(0.0, 0.4, UV.y);
		}
		s += (n3(rp * 40.0) - 0.5) * (vcol.a < 0.5 ? 0.12 : 0.45);
		float la = s / 4.0;
		float lid = floor(la);
		float lf = fract(la);
		float lfw = fwidth(la);
		float tone = mix(0.84 + 0.3 * h3(vec3(lid, seed * 13.0, 5.0)), 1.0, smoothstep(0.3, 0.8, lfw));
		float groove = 1.0 - (1.0 - smoothstep(0.0, 0.16, min(lf, 1.0 - lf))) * 0.3 * (1.0 - smoothstep(0.1, 0.35, lfw));
		float fine = 0.5 + 0.5 * sin(s * 6.2832 * 1.6 + n3(rp * 90.0) * 0.7);
		fine = mix(fine, 0.5, smoothstep(0.4, 1.5, fwidth(s)));
		float strand = tone * groove * (vcol.a < 0.5 ? 0.94 + 0.07 * fine : 0.86 + 0.2 * fine);
		vec3 hc = mix(hair_dark_col, hair_col, 0.35 + 0.65 * root);
		if (part > 1.5 && part < 2.5) {
			// the pigtails: darker by the tie, lighter toward the ends (a soft lilac ombre at the tips)
			vec3 tie = TIE_P * vec3(rp.x < 0.0 ? -1.0 : 1.0, 1.0, 1.0);
			float along = smoothstep(0.02, 0.42, length(rp - tie));
			hc = mix(mix(hair_dark_col, hair_col, 0.55), hair_col, smoothstep(0.0, 0.3, along));
			hc = mix(hc, mix(hair_col, hair_light_col, 0.55), smoothstep(0.65, 1.0, along) * 0.6);
		}
		hc *= 0.72 + 0.36 * strand;
		if (vcol.a > 0.8) {
			// each lock's own edges a shade deeper, so they read apart
			hc *= 1.0 - 0.32 * pow(abs(cos(UV.x * 6.2832)), 5.0);
		} else if (vcol.a > 0.5) {
			float dd = abs(fract(UV.x * $FRINGE_N) - 0.5) * 2.0;
			hc *= 1.0 - 0.34 * pow(dd, 5.0) * smoothstep(0.03, 0.2, UV.y);
		}
		hc = mix(hc, vec3(dot(hc, vec3(0.3, 0.55, 0.15))), 0.1);
		if (vcol.a < 0.5) {
			// where the cap meets the skin it takes the painted hairline's colour, so its coarse edge doesn't show
			float az = atan(abs(q.x), q.z);
			hc = mix(hc, mix(hair_dark_col, hair_col, 0.7) * 0.92, 1.0 - smoothstep(0.006, 0.022, q.y - hairline(az)));
		}
		// shine: a band across each round form, broken by the strands, tinted pink to blue as it turns
		float sh = smoothstep(0.3, 0.62, vn.y) * (1.0 - smoothstep(0.68, 0.95, vn.y));
		if (vcol.a < 0.5) {
			// the cap down the front of the parting lies under the fringe: in its shade where it shows between
			float under = smoothstep(0.03, 0.09, q.z) * (1.0 - smoothstep(0.018, 0.045, abs(q.x - PART_X)));
			hc *= 1.0 - 0.42 * under;
			sh *= 1.0 - under;
		}
		float ir = 0.5 + 0.5 * sin(vn.x * 5.0 + rp.y * 40.0 + TIME * 0.4);
		vec3 tint = mix(vec3(1.0, 0.86, 0.97), vec3(0.85, 0.93, 1.0), ir);
		hc = mix(hc, hair_light_col * tint, sh * (0.25 + 0.4 * fine * tone));
		c = hc;
		// twinkles
		vec3 cr = normalize((INV_VIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
		vec3 cu = normalize((INV_VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		mat3 to_model = inverse(mat3(MODEL_MATRIX));
		cr = normalize(to_model * cr);
		cu = normalize(to_model * cu);
		float tw = twinkle(rp, cr, cu, vn, 55.0, 0.9);
		c = mix(c, glint_col, tw * 0.8);
		emit += glint_col * tw * 0.6;   // (more blooms into a haze over the whole lock)
		rough = 0.45;
		spec = 0.4;
		back = hair_col * 0.2;
		rim = 0.3;
	} else {
		// satin ribbon with white polka dots; a sheen running along it
		// (the dots laid flat across the bow's face; the tails by their own length and width)
		vec3 rm = rp * vec3(rp.x < 0.0 ? -1.0 : 1.0, 1.0, 1.0);
		vec2 g = (part > 5.5 ? rib : vec2(dot(rm, BOW_U), dot(rm, BOW_V))) / 0.0085;
		float row = floor(g.y);
		g.x += 0.5 * mod(row, 2.0);
		float dots = inside(length(fract(g) - 0.5) - 0.2);
		vec3 rc = ribbon_col;
		float sheen = pow(1.0 - abs(dot(vn, normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz))), 2.0);
		rc = mix(rc * 0.82, rc * 1.15 + 0.06, smoothstep(0.1, 0.8, sheen));
		c = mix(rc, ribbon_dots_col, dots * 0.92);
		if (!FRONT_FACING) { c *= 0.7; }
		rough = 0.36;
		spec = 0.45;
		rim = 0.3;
	}
	ALBEDO = pow(c, vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(emit, vec3(2.2));
	BACKLIGHT = pow(back, vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
