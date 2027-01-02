# Her angel's head on the tall body (the owner-only set; her demon keeps the set's earlier head, in this folder):
# the women's shared face (woman_face.gd) painted as the Pegasus Maiden's is (pegasus_knight_head.gd, copied, not
# shared: big bright aqua eyes with a pale ring round the pupil, a lavender-rose wash on the lids, full lashes, soft
# arched brows drawn as fine hairs, a refined nose, full rosy lips in a gentle closed smile, two tiny gold stars on her
# left cheekbone), at the Maiden's own size, without her horse's ears, horn and circlet. Her own hair: violet, a
# side-swept fringe, two face-framing curls, a stray curl on top, the rest parted down the back into two LOW pigtails
# tied behind her ears with teal polka-dot satin bows, falling forward over her shoulders onto her front. Small human
# ears. Built on tall_kit.gd (model space at rest: KayKit units, +Z her front, +X her left), every piece skinned by a Bag.
# The neck is its own shadowless mesh (WF.neck_mesh) and the lower face casts no shadow (WF.put_skin), as every
# women's head since Dec 9.
# What moves, all in the vertex shader from rest positions (CUSTOM0), no scripts, no particles: the pigtails sway a
# little from their ties (only ever lifting off her front, never into it), the bows' tails flutter, the curls by her
# face bob, the stray curl on top nods; tiny four-pointed glints twinkle now and then in her hair.
#
#   add(sk, role, palette)  the head, neck, hair, pigtails and bows on the skeleton (palette overrides PALETTE keys)
#   hull()                  head and hair points above y 1.97 in head-bone space (crowns, halos fit to it)
#   ANCHORS                 model-space rest points for the outfits (ties, earlobes, crown, nape); BOW_FACE the bows'
#                           facing (the angel's posies sit in the bows' knots)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const WF = preload("res://scripts/tall/woman_face.gd")

# Everything but the neck is BUILT in a design space (head centre DC) and then grown GROW times about PIVOT (above
# the crown, so the chin comes down toward the neck and the crown hardly moves: anime proportions, no long neck).
# The shader shrinks rest positions back into design space, so all the face's numbers below stay as drawn.
const FS := 1.0                           # the head's size against the shared face (the Pegasus Maiden's: 1.0)
const DC := Vector3(0.0, 2.1015, 0.014)    # the head's centre in design space
const DR := Vector3(0.114, 0.164, 0.147)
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
	"skin": "#f2dcc8",
	"hair": "#a46bd6", "hair_dark": "#52307f", "hair_light": "#e2c8ff",
	# (the Pegasus Maiden's face colours; the brows her own hair's; Dec 17: the eyes the classic set's green-grey,
	# sara_body.gd's, its owner's note: they were aqua #34b4cf)
	"eyes": "#7f9c8a", "eyes_ring": "#33493f", "amber": "#d6e6cf",
	"brows": "#654579", "lashes": "#2e2238", "lids": "#c898c8",
	"lips": "#e88a9c", "lips_dark": "#a84a68", "blush": "#f6a2b4", "freckle": "#f2c45a",
	"ribbon": "#5fc7ad", "ribbon_dots": "#f7f1ff",
	"glint": "#fff4fd",
}

# Model-space rest points the outfits use, as built (measured in design space, then grown;
# the face moved, the ties lowered: tools measured each from the same function as the earlier head's).
const ANCHORS := {
	"tie_l": PIVOT + (Vector3(0.0736, 2.0421, -0.0573) - PIVOT) * GROW,
	"tie_r": PIVOT + (Vector3(-0.0736, 2.0421, -0.0573) - PIVOT) * GROW,
	"ear_l": PIVOT + (Vector3(0.0872, 2.0594, 0.023) - PIVOT) * GROW,
	"ear_r": PIVOT + (Vector3(-0.0872, 2.0594, 0.023) - PIVOT) * GROW,
	"crown": PIVOT + (Vector3(0.0, 2.2719, 0.0003) - PIVOT) * GROW,
	"nape": PIVOT + (Vector3(0.0, 2.0249, -0.0672) - PIVOT) * GROW,
}

# Part ids (CUSTOM0.w): what SHADER paints and how the vertex shader moves it.
const P_SKIN := 0.0
const P_HAIR := 1.0      # still: the cap, the locks over it, the fringe
const P_PIG := 2.0       # the pigtails: swing from the tie
const P_CURL := 3.0      # the curls framing her face: bob
const P_AHOGE := 4.0     # the stray curl on top: nods
const P_BOW := 5.0       # the bows' knots and loops
const P_TAIL := 6.0      # the bows' tails: follow the pigtail and flutter

const EYE := Vector2(0.0398, 0.0056)    # an eye's middle from DC (x out from the nose): the Pegasus Maiden's
const EYE_W := 0.0258                    # an eye's half width (large)
const MOUTH_W := 0.0222
const SMILE := 0.0042
const PART_X := -0.028                    # the fringe's parting, on her right
const TIE_DIR := Vector3(0.62, -0.5, -0.6)   # which way her left tie is from DC (the right one mirrored): low, behind the ear
const EAR := Vector3(0.103, -0.02, -0.002)   # an ear's middle from DC (her left): as far forward as human_ear.gd's (Jan 1)
const CURL_ROOT := Vector3(0.1, 0.04, 0.078)   # where a face-framing curl grows, from DC (her left)
const AHOGE_ROOT := Vector3(-0.012, 0.172, 0.02)  # the stray curl's root, from DC

# The hairline: how high it is (from DC) by the angle round the head (0 the front, PI the back). High on the
# forehead (under the fringe), down to a point in front of each ear, up over the ear, low at the nape.
# (low behind the ears, where the hair is gathered down into the ties)
const HAIRLINE := [[0.0, 0.09], [0.6, 0.076], [0.85, 0.05], [1.05, 0.018], [1.2, 0.008], [1.34, 0.015],
		[1.5, 0.023], [1.67, 0.016], [1.86, -0.006], [2.08, -0.042], [2.35, -0.086], [2.7, -0.1], [3.1416, -0.104]]
# Which way the bows face (her left; x mirrored): out to her side and forward, so they show from the front.
const BOW_FACE := Vector3(0.75, 0.2, 0.5)

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var one := material(false, palette)
	var two := material(true, palette)
	var _r := role
	# (the lower face casts no shadow on the neck and the chest under it: woman_face.gd put_skin; the neck takes none)
	WF.put_skin(sk, "FairyHead_Skin", _skin_mesh(), one)
	K.put(sk, "FairyHead_Neck", _neck_mesh(), material(false, palette, true))
	K.put(sk, "FairyHead_Hair", _hair_mesh(), one)
	K.put(sk, "FairyHead_Bows", _bow_mesh(), two)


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
# the lips, the point of the chin. The shader paints to the same numbers: the shared women's face's (woman_face.gd).
const NOSE_Y := WF.NOSE_Y
const MOUTH_Y := WF.MOUTH_Y
const CHIN_Y := WF.CHIN_Y


# The head's surface the way `d` points (from DC). (Dec 10: "face shape should match the pegasus maiden".) The skull
# and face are the women's shared ones (woman_face.gd), drawn as the Pegasus Maiden's are (her sockets, her soft U chin,
# jaw, cheeks and profile), FS times their size as this head always was; the lips are sculpted to this head's own
# painted mouth (its width and the lift of its smile). Her own hair, eyes, makeup and colours are unchanged. (It was
# its own egg of a skull with the features as bumps on it and jaw_sculpt.gd's jaw.)
const FACE := {"mouth_w": MOUTH_W, "smile": SMILE, "eye_w": EYE_W, "eye": EYE}


# How much bigger than the shared face this head is drawn, by direction from DC: FS over the skull, easing to the
# Pegasus Maiden's own 1.0 from the cheekbones down to the jaw and chin (front and sides; the nape and the ears keep FS), so her
# lower face is the Maiden's soft oval and not 7% wider. The face shader divides by the same (fs_at), so the features stay on it.
static func _scale(d: Vector3) -> float:
	var n := d.normalized()
	var hi := lerpf(-0.28, 0.2, smoothstep(-0.25, 0.1, n.z))   # (from the cheekbones down in front; under the ears behind)
	return FS - (FS - 1.0) * (1.0 - smoothstep(-0.62, hi, n.y)) * smoothstep(-0.7, -0.4, n.z)

static func _head_r(d: Vector3) -> Vector3:
	# (FACE with every default filled in once: WF.surface would copy the defaults over on every call otherwise)
	if not _cache.has("face_opts"):
		_cache["face_opts"] = WF.opts(FACE)
	return WF.surface(d, _cache["face_opts"]) * _scale(d)


# The same from woman_face.gd's cached table (sub-millimetre off the face's fine forms): what the hair is built on.
static func _head_fast(d: Vector3) -> Vector3:
	if not _cache.has("face_opts"):
		_cache["face_opts"] = WF.opts(FACE)
	return WF.surface_fast(d, _cache["face_opts"]) * _scale(d)


# An ear's middle (s 1 her left): on the skin, the way EAR points.
static func ear_centre(s: float, at := EAR) -> Vector3:
	return DC + _head_r((at * Vector3(s, 1, 1)).normalized())


# The stray curl's root: 6.4 mm under the hair's surface the way AHOGE_ROOT points (where it always was on the old head).
static func ahoge_root() -> Vector3:
	var d := AHOGE_ROOT.normalized()
	return DC + _cap_r(d) - d * 0.0064


# Hair (1) or skin (0) over the head: the hairline's height by the angle round the head.
static func _hairline(p: Vector3) -> float:
	return K.profile(HAIRLINE, atan2(absf(p.x), p.z)) * FS


# The parting: from the fringe's side parting at the front to the middle of the crown and straight down the back
# (the hair splits there into the two pigtails).
static func _part_x(z: float) -> float:
	return PART_X * smoothstep(-0.01, 0.08, z)


static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_fast(d)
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
			if _head_fast(dir * cos(mid) + Vector3.UP * sin(mid)).y < line:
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
	var a := _head_fast(d)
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
	# the skin as the shared face's grid (rows packed between chin and brows, columns to the front), FS times its size
	var from := b.v.size()
	WF.shell(b, 52, 56, FACE)
	var pts := PackedVector3Array()
	for i in range(from, b.v.size()):
		b.v[i] = DC + b.v[i] * _scale(b.v[i])
		pts.append(b.v[i])
	_cache["skin_pts"] = pts
	for s: float in [-1.0, 1.0]:
		b.group()
		_ear(b, s)
	_grow(b, 0)
	_cache["skin"] = b.commit()
	return _cache["skin"]


# The neck: its own mesh, not grown, drawn with the head's shader taking no shadows (woman_face.gd neck_mesh).
static func _neck_mesh() -> ArrayMesh:
	return WF.neck_mesh(NECK, P_SKIN)


# Grow a bag's vertices from `from` on out of design space (see GROW).
static func _grow(b, from: int) -> void:
	for i in range(from, b.v.size()):
		b.v[i] = grow(b.v[i])


# A small ear, its face turned out and a little forward, the top leaning back; a soft bowl inside the rim, a lobe.
static func _ear(b, s: float, at := EAR) -> void:
	var c := ear_centre(s, at)   # (on the skin, as it always stood)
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
	# (low pigtails over her shoulders: the head's at the tie, her chest's once they are over her collarbones)
	var c := 0.92 * smoothstep(2.03, 1.94, p.y)
	return {"head": 1.0 - c, "chest": c}


# The two pigtails alone (as in _hair_mesh, grown), for the set's demon head to wear too (demon_head.gd, Dec 13).
static func pig_mesh() -> ArrayMesh:
	if _cache.has("pigs"):
		return _cache["pigs"]
	var b := K.Bag.new()
	b.use(_pig_weights)
	b.paint(Color(0, 0, 0, 0), P_PIG)
	for s: float in [-1.0, 1.0]:
		_pigtail(b, s)
	_grow(b, 0)
	_cache["pigs"] = b.commit()
	return _cache["pigs"]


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
	var r := ahoge_root()
	var ctrl := [r + Vector3(0, -0.008, 0.004), r, r + Vector3(0.002, 0.03, 0.008), r + Vector3(0.006, 0.054, -0.004), r + Vector3(0.008, 0.058, -0.03),
			r + Vector3(0.009, 0.04, -0.04), r + Vector3(0.008, 0.028, -0.026), r + Vector3(0.007, 0.034, -0.014)]
	var path := K.spline(ctrl, 22)
	b.group()
	b.use(K.HEAD)
	b.paint(Color(0.37, 0, 0, 1), P_AHOGE)
	_lock(b, path, Vector3.RIGHT, 6,
			func(t: float) -> float: return 0.016 * (0.7 + 0.3 * sin(PI * minf(t * 1.6, 1.0))) * (1.0 - smoothstep(0.65, 1.0, t) * 0.8),
			func(t: float) -> float: return 0.006 * (1.0 - smoothstep(0.65, 1.0, t) * 0.5))


# A model-space point back in design space (the hair is built there and grown).
static func _ungrow(m: Vector3) -> Vector3:
	return PIVOT + (m - PIVOT) / GROW


# A pigtail's centre line, from the low tie behind her ear: out and down over the top of her shoulder (between her
# neck and the shoulder's cap, clear of both), then forward and down over her collarbone onto her front, outside her
# cleavage, ending just past her shoulders (Dec 13: "just past shoulder length instead of nipple length"; it ended under
# the bust's fullest). (Model-space points, made design space: the hair is grown.)
const PIG_GUIDE := [Vector3(0.112, 1.982, -0.042), Vector3(0.128, 1.958, -0.012), Vector3(0.134, 1.938, 0.03),
		Vector3(0.136, 1.906, 0.078), Vector3(0.136, 1.86, 0.112), Vector3(0.133, 1.805, 0.137), Vector3(0.132, 1.765, 0.152)]

static func _pig_path(s: float) -> Array:
	var key := "pig_path%d" % int(s)
	if _cache.has(key):
		return _cache[key]
	var t: Vector3 = tie(s)[0]
	var m := Vector3(s, 1, 1)
	var ctrl := [t]
	for g: Vector3 in PIG_GUIDE:
		ctrl.append(_ungrow(g * m))
	_cache[key] = K.spline(ctrl, 13)
	return _cache[key]


# A pigtail's radius along it (f 0 at the tie .. 1 at the tip): gathered at the tie, full and round, tapering.
static func _pig_r(f: float) -> float:
	# (slimmer than the old high ones: they lie over her shoulders)
	var r := 0.011 + 0.025 * smoothstep(0.0, 0.2, f) - 0.006 * smoothstep(0.3, 0.75, f)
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
		# (8 round: they lie on her front now, in plain view)
		b.sweep(centres, last_dir, 8, func(i: int, j: int) -> Vector2:
			var a := TAU * j / 8.0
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
	var bn := (BOW_FACE * Vector3(s, 1, 1)).normalized()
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

static func material(two_sided: bool, palette := {}, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "",
			", shadows_disabled" if no_shadows else ""]
	return K.material("fairy_head" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + _code(), params)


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
			.replace("$CURL", _v3(DC + CURL_ROOT * FS)).replace("$AHOGE", _v3(ahoge_root())).replace("$EAR", _v3(ear_centre(1.0))).replace("$FS", "%.4f" % FS).replace("$NOSE_Y", "%.4f" % NOSE_Y).replace("$MOUTH_Y", "%.4f" % MOUTH_Y).replace("$CHIN_Y", "%.4f" % CHIN_Y).replace("$WEYE", "%.5f" % EYE_W).replace("$MOUTH_W", "%.4f" % MOUTH_W).replace("$SMILE", "%.4f" % SMILE) \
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
uniform vec3 lips_col; uniform vec3 lips_dark_col; uniform vec3 blush_col; uniform vec3 amber_col; uniform vec3 freckle_col;
uniform vec3 ribbon_col; uniform vec3 ribbon_dots_col; uniform vec3 glint_col;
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
const float EYE_W = $WEYE;
const float MOUTH_W = $MOUTH_W;
const float SMILE = $SMILE;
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
	// (back into design space, where every number here was drawn; the neck (COLOR.a 0.5) is built where it is)
	rp = (CUSTOM0.w < 0.5 && COLOR.a < 0.75) ? CUSTOM0.xyz : PIVOT + (CUSTOM0.xyz - PIVOT) / GROW;
	part = CUSTOM0.w;
	vcol = COLOR;
	rib = UV2;
	float side = rp.x < 0.0 ? -1.0 : 1.0;
	vec3 mir = vec3(side, 1.0, 1.0);
	float t = TIME;
	vec3 moved = rp;
	if ((part > 1.5 && part < 2.5) || part > 5.5) {
		// the pigtails sway from their ties, the tips lagging behind, the two a little out of step: lying over her front,
		// only a little sideways, and forward only ever off her (never into her)
		vec3 tie = TIE_P * mir;
		vec3 rel = rp - tie;
		float dist = length(rel);
		float w = smoothstep(0.0, 0.1, dist);
		float ph = t + (side > 0.0 ? 0.0 : 1.9);
		float lag = dist * 5.0;
		float sw = (0.03 * sin(ph * 1.55 - lag) + 0.01 * sin(ph * 2.6 + 1.3 - lag * 1.4)) * w;
		float fb = -0.02 * (1.0 + sin(ph * 1.2 + 0.8 - lag)) * w;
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

float pw(float x, float y) { return pow(abs(x), y); }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }
// (a soft inside: fwidth plus s of softness)
float soft_in(float d, float s) { float fw = max(fwidth(d), 1e-5) + s; return 1.0 - smoothstep(-fw, fw, d); }
float gs(vec2 p, vec2 s) { vec2 q = p / s; return exp(-dot(q, q)); }

// the head's size against the shared face by direction (_scale in the script): FS over the skull, 1.0 at jaw and chin
float fs_at(vec3 q) {
	vec3 n = normalize(q);
	float hi = mix(-0.28, 0.2, smoothstep(-0.25, 0.1, n.z));
	return FS - (FS - 1.0) * (1.0 - smoothstep(-0.62, hi, n.y)) * smoothstep(-0.7, -0.4, n.z);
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
	vec2 f = (p.xy - DC.xy) / fs_at(p - DC);
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// soft contour: the sides of the face, under the cheekbones, the temples, along the jaw
	c *= 1.0 - 0.05 * smoothstep(0.068, 0.104, ax) * smoothstep(0.02, -0.08, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	c *= 1.0 - 0.05 * smoothstep(0.075, 0.1, ax) * smoothstep(0.02, 0.06, f.y);
	c *= 1.0 - 0.035 * gs(vec2(ax - 0.072, f.y + 0.03), vec2(0.02, 0.014));
	// light: the forehead, the bridge of the nose, high on the cheekbones, the bow of the lip, the chin
	c = mix(c, c * 1.07 + vec3(0.03, 0.022, 0.015), gs(vec2(f.x, f.y - 0.058), vec2(0.03, 0.022)) * 0.4);
	c = mix(c, c * 1.08 + vec3(0.03, 0.025, 0.02), gs(vec2(f.x, f.y + 0.006), vec2(0.0034, 0.022)) * 0.45);
	c = mix(c, c * 1.07 + vec3(0.03, 0.022, 0.016), gs(vec2(f.x, f.y - NOSE_Y), vec2(0.0035, 0.003)) * 0.4);
	c = mix(c, c * 1.08 + vec3(0.035, 0.026, 0.018), gs(vec2(ax - 0.064, f.y + 0.004), vec2(0.014, 0.005)) * 0.35);
	c = mix(c, c * 1.05 + vec3(0.025), gs(vec2(f.x, f.y - CHIN_Y + 0.003), vec2(0.012, 0.008)) * 0.35);
	// a faint warm flush high on the cheekbones (not under the eyes: there it read as puffy pads), a touch over the nose
	float bl = gs(vec2(ax - 0.062, f.y + 0.007), vec2(0.02, 0.011));
	c = mix(c, blush_col, bl * 0.1);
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

// ...its edge as wide as a pixel, `px` in the same units (fwidth of u itself jumps at the border between two cells and draws a
// dashed line there)
float star4p(vec2 u, float px) {
	u = abs(u);
	float fw = clamp(px * 0.5 * (inversesqrt(max(u.x, px)) + inversesqrt(max(u.y, px))), 0.00001, 0.6);
	return 1.0 - smoothstep(-fw, fw, sqrt(u.x) + sqrt(u.y) - 1.0);
}

// tiny four-pointed glints that twinkle now and then (drawn facing the camera)
float twinkle(vec3 p, vec3 cam_r, vec3 cam_u, vec3 nrm, float dens, float rate) {
	float px = 0.7 * length(fwidth(p)) * dens / 0.42;
	vec3 cell = floor(p * dens);
	float h = h3(cell + 7.3);
	if (h < 0.86) { return 0.0; }
	vec3 cen = (cell + 0.5 + (vec3(h3(cell + 1.0), h3(cell + 2.0), h3(cell + 3.0)) - 0.5) * 0.3) / dens;
	vec3 rel = p - cen;
	vec2 u = vec2(dot(rel, cam_r), dot(rel, cam_u)) * dens / 0.42;
	float life = pow(max(sin(TIME * rate * (0.6 + h) + h * 91.0), 0.0), 10.0);
	float k = 1.0 / max(life, 0.05);
	return star4p(u * k, px * k) * life * (0.4 + 0.6 * star4p(u * 2.2 * k, px * 2.2 * k));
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
		float nk = 1.0 - smoothstep(1.935, 1.95, rp.y);
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		// (a neutral fill, as the Pegasus Maiden's: a warm-brown one reads as a smudge under the nose; her body's skin
		// eases to the same above the bust)
		back = vec3(0.63, 0.55, 0.5);
		bool head = vcol.a > 0.75;
		if (!head) {
			// (the neck takes no shadows: only a soft, light, neutral shade just under the jaw, from model y ~1.96 up)
			float my = PIVOT.y + (rp.y - PIVOT.y) * GROW;
			float sh = smoothstep(1.962, 1.992, my) * (0.45 + 0.55 * smoothstep(-0.03, 0.03, q.z));
			c *= mix(vec3(1.0), vec3(0.93, 0.9, 0.89), sh);
		}
		if (head && q.y > -0.175 && q.z > 0.02 && abs(q.x) < 0.135) {
			// faded in from the sides: the face paint is measured across the front, so a hard edge showed on the cheek
			c = mix(c, face(c, rp, rough, spec, emit), smoothstep(0.02, 0.05, q.z));
		}
		// the ears warmer, shaded in their bowls
		vec3 eq = vec3(abs(rp.x), rp.y, rp.z) - EAR;
		if (head && abs(rp.x) > EAR.x - 0.02) {
			float ear = exp(-dot(eq.yz / vec2(0.032, 0.021), eq.yz / vec2(0.032, 0.021)));
			c = mix(c, blush_col, ear * 0.25);
			c *= 1.0 - 0.18 * exp(-dot(eq.yz / vec2(0.012, 0.007), eq.yz / vec2(0.012, 0.007))) * smoothstep(EAR.x - 0.006, EAR.x, abs(rp.x));
		}
		// a soft shade on the face's underside, under the jaw
		if (head && q.y < -0.1) {
			c *= 1.0 - 0.14 * smoothstep(-0.215, -0.165, q.y) * smoothstep(-0.115, -0.15, q.y) * smoothstep(-0.02, 0.04, q.z) * (1.0 - nk) * smoothstep(1.95, 1.97, rp.y);
		}
		// the hairline painted on just under the cap's edge, fine roots instead of a jagged line
		if (q.y > -0.14) {
			float az = atan(abs(q.x), q.z);
			float line = hairline(az);
			float roots = 0.5 + 0.5 * sin(az * 420.0 + n3(rp * 300.0) * 3.0);
			float hl = smoothstep(line - 0.007, line + 0.001, q.y + 0.0025 * roots);
			c = mix(c, mix(hair_dark_col, hair_col, 0.7) * 0.92, hl);
		}
		rim = 0.15 * (1.0 - nk);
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
			root *= 1.0 - 0.3 * exp(-pow(abs((q.x - PART_X * smoothstep(-0.01, 0.08, q.z)) / 0.006), 2.0));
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
		float sheen = pow(abs(1.0 - abs(dot(vn, normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz)))), 2.0);
		rc = mix(rc * 0.82, rc * 1.15 + 0.06, smoothstep(0.1, 0.8, sheen));
		c = mix(rc, ribbon_dots_col, dots * 0.92);
		if (!FRONT_FACING) { c *= 0.7; }
		rough = 0.36;
		spec = 0.45;
		rim = 0.3;
	}
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = metal;
	EMISSION = pow(emit, vec3(2.2));
	BACKLIGHT = pow(back, vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
