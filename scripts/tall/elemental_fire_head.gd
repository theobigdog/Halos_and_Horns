# The Fire Elemental's head, mane, horns, build and shaders (elemental_fire.gd is the body; Dec 8 night, the four
# Elementals vs the Four Seasons). An ORIGINAL design (tools/previews/concepts/beasts/elem_fire_* were mood only): a lean,
# quick imp of a fire spirit, nothing like the Magma Golem's heavy basalt slabs.
#   - the face: the men's skull (amari_head.gd's, the same scale, neck and jaw rules) made a fire demon's: a narrower
#     jaw to a small soft-U chin, sharp high cheekbones over lean cheeks, deep sockets under a heavy brow (his left one
#     cocked up), a short sharp nose with glowing slit nostrils, long pointed ears swept back, and a wide, mischievous
#     grin from cheek to cheek: two rows of pointed teeth meeting, the furnace glowing between them;
#   - the eyes: almond slits, tilted up at the outer corners, burning white-gold with a thin ember slit for a pupil,
#     both glancing a little to his left (a sly sideways look); their light spills onto the brow and cheeks;
#   - the skin: charcoal, crazed all over with ember cracks (one shader for head and body: SHADER);
#   - the mane: over a widow's-peak hairline his scalp's cracks widen into a bed of fire (painted on the head itself,
#     so the fire grows straight out of the skin, no shell), and tongues of living flame growing out of it, swept back and up (flame ribbons: FLAME_SHADER turns each to
#     the camera about its own axis and draws the fire; no particles);
#   - the crown (horns_fire): two swept-back horns from the temples, ringed charcoal with ember cracks, a small flame
#     flickering on each tip like a candle;
#   - his lean build: the men's figure (tall_figure_m.gd, M) moved through bulk(): wiry and narrow-waisted, the arms and
#     legs thinner, the shoulders kept, a lean belly with the abdominals showing.
# Model space at rest (tall_kit.gd), skinned by the Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")

const DC := Vector3(0.0, 2.093, 0.016)     # (the men's head centre: crowns and halos fit the same)
const DR := Vector3(0.117, 0.168, 0.152)

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"char": "#3a3431", "char_dark": "#151211", "ash": "#9a9088",
	"ember_deep": "#a8200a", "ember": "#ff5a12", "ember_hot": "#ffb238", "core": "#fff2c2",
	"eye": "#ffb22a", "eye_hot": "#fff8dc", "tooth": "#e2d3bb", "horn": "#1c1715", "cloth": "#6b4630",
}
const FLAME := {"deep_col": "#d42a0c", "mid_col": "#ff6512", "hot_col": "#ffb434", "core_col": "#fff6d4"}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0      # the body's charcoal (COLOR.a < 0.75: plain body skin on the head's mesh too: the neck)
const P_FACE := 1.0      # the head (the painted face)
const P_CAP := 2.0       # (unused since the scalp is painted on the head; the shader's cap() is that fire)
const P_HORN := 3.0      # horns and claws (UV2.x along to the tip); COLOR.a 1 a horn, 0.5 a claw
const P_CLOTH := 4.0     # the charred wrap (its hem burnt ragged)
const P_CORD := 5.0      # the cord belt and its ember knot (COLOR.a 1 the knot)

# Where the face's features are (from DC).
const EYE := Vector2(0.0425, 0.0105)
const EYE_W := 0.0225
const EYE_TILT := 0.3        # radians: the outer corners up
const NOSE_Y := -0.033
const MOUTH_Y := -0.072      # the grin's middle (its corners rise MOUTH_UP above it)
const MOUTH_W := 0.047
const MOUTH_UP := 0.024
const SMIRK := 0.0035        # his left corner (+x) that much higher
const CHIN_Y := -0.114
const CHIN_LO := -0.12
const CHIN_TIP := 0.2
const CHIN_FILL := 0.08
const EAR := Vector3(0.109, -0.012, -0.026)

# The cap's edge (the mane's hairline) by the angle round the head (0 the front, PI the back): a widow's peak, up over
# the temples where the horns grow, down behind the ears to a low point on the nape.
const HAIRLINE := [[0.0, 0.054], [0.1, 0.062], [0.28, 0.074], [0.5, 0.078], [0.72, 0.07], [0.92, 0.056], [1.12, 0.042],
		[1.35, 0.032], [1.6, 0.026], [1.9, 0.004], [2.25, -0.034], [2.6, -0.066], [2.9, -0.086], [3.1416, -0.094]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, mat: ShaderMaterial, fire: ShaderMaterial) -> void:
	K.put(sk, "FireElem_Head", head_mesh(), mat)
	var mi := K.put(sk, "FireElem_Mane", mane_mesh(), fire)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	head_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for k in ["skin_pts"]:
		for p: Vector3 in (_cache[k] as PackedVector3Array):
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache["hull"] = out
	return out


static func surface(dir: Vector3) -> Vector3:
	return DC + _head_r(dir.normalized())


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


static func _smax(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return maxf(a, b) + h * h * k * 0.25


static func _spread(n: int, lo: float, hi: float, dens: Callable) -> Array:
	var steps := 800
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


# An integer hash, 0..1 (never the sin hash for anything lattice-like).
static func ih(x: int, y: int, z: int) -> float:
	var h: int = x * 374761393 + y * 668265263 + z * 1274126177
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFFFF) / 16777215.0


# ---------------- the grin (the same curves are in SHADER) ----------------
# m = x / MOUTH_W. The opening runs between mouth_top and mouth_bot, meeting at the corners MOUTH_UP above MOUTH_Y,
# his left corner a little higher (SMIRK) and both hooking up at the very end.

static func _m(x: float) -> float:
	return clampf(x / MOUTH_W, -1.0, 1.0)


static func _lift(x: float) -> float:
	var m := _m(x)
	return SMIRK * m + 0.003 * smoothstep(0.78, 1.0, absf(m))


static func mouth_top(x: float) -> float:
	var m := _m(x)
	return MOUTH_Y + 0.0042 + (MOUTH_UP - 0.0042) * m * m + _lift(x)


static func mouth_bot(x: float) -> float:
	var m := _m(x)
	return MOUTH_Y - 0.0085 + (MOUTH_UP + 0.0085) * pow(absf(m), 1.7) + _lift(x)


static func lip_top(x: float) -> float:
	var m := _m(x)
	return mouth_top(x) + 0.0032 * pow(maxf(1.0 - m * m, 0.0), 0.5)


static func lip_bot(x: float) -> float:
	var m := _m(x)
	return mouth_bot(x) - 0.0042 * pow(maxf(1.0 - m * m, 0.0), 0.6)


# The grin's crease from the nose's wing round past each corner: its |x| at height y (from DC).
static func fold_x(y: float) -> float:
	return 0.029 + 0.03 * smoothstep(-0.026, -0.07, y)


# ---------------- the jaw (the men's mandible, narrowed to an imp's: a small, soft-U chin pushed a little forward) ----
const JAW_G := Vector2(-0.006, -0.092)
const JAW_MP := 28.0
const JAW_RT := 7.0
const JAW_W := 0.083
const POG := Vector2(0.149, -0.108)
const JAW_U := [[-0.04, 1.0], [0.0, 1.0], [0.04, 0.83], [0.08, 0.6], [0.11, 0.43], [0.135, 0.33], [0.17, 0.22]]


static func _jaw_sdf(q: Vector3) -> float:
	var z := q.z
	var y := q.y
	var ax := absf(q.x)
	var mp := deg_to_rad(JAW_MP)
	var rt := deg_to_rad(JAW_RT)
	var d_low := (z - JAW_G.x) * -sin(mp) + (y - JAW_G.y) * -cos(mp)
	var lo := minf(y - POG.y, 0.0)
	var d_front := _smax(z - (POG.x - 11.0 * lo * lo), z - (POG.x + 0.002 - 0.75 * (y - POG.y)), 0.014)
	var zr := JAW_G.x - (y - JAW_G.y) * tan(rt)
	var w := JAW_W * (0.93 + 0.07 * smoothstep(-0.05, -0.095, y)) * lerpf(0.7, 1.0, smoothstep(zr - 0.02, zr + 0.003, z))
	var d_lat := (ax - w * K.curve(JAW_U, z)) * 0.9
	var d := _smax(d_low, d_front, 0.045)
	d = _smax(d, d_lat, 0.03)
	return maxf(maxf(d, y - 0.012), -0.08 - z)


static func _head_r(d: Vector3) -> Vector3:
	var p := _base_r(d)
	p *= 1.0 - (0.06 * smoothstep(-0.088, -0.12, p.y) + 0.14 * smoothstep(-0.105, -0.135, p.y)) * smoothstep(-0.03, 0.03, p.z)
	var t0 := p.length()
	var u := p / t0
	var lo := 0.0
	var hi := 0.3
	for i in 22:
		var mid := (lo + hi) * 0.5
		if _jaw_sdf(u * mid) < 0.0:
			lo = mid
		else:
			hi = mid
	var r := _smax(t0, (lo + hi) * 0.5, 0.034)
	p = u * r
	if d.z > 0.2:
		var cy := p.y - CHIN_Y
		p.z += 0.0014 * g2(p.x, cy, 0.013, 0.012) * smoothstep(0.2, 0.6, d.z)
	return p


# The face (everything but the lower jaw) the way `d` points (from DC).
static func _base_r(d: Vector3) -> Vector3:
	var p := Vector3(d.x * DR.x, d.y * DR.y * (0.85 if d.y < 0.0 else 0.955), d.z * DR.z)
	var front := smoothstep(-0.3, 0.7, d.z)
	var back := smoothstep(0.1, -0.7, d.z)
	var sq := absf(d.x) * absf(d.z) * 4.0
	p.x *= 1.0 + 0.06 * sq * smoothstep(-0.3, 0.2, d.y) - 0.04 * smoothstep(0.6, 0.95, absf(d.x)) * smoothstep(-0.2, 0.5, d.y)
	p.x *= 1.0 - 0.06 * smoothstep(0.0, 0.75, d.y)
	p.z *= 1.0 + 0.07 * back * exp(-pow((d.y - 0.12) / 0.45, 2.0))
	p.z *= 1.0 - 0.2 * back * smoothstep(-0.25, -0.85, d.y)
	p.z *= 1.0 - 0.03 * front * smoothstep(0.3, 0.8, d.y)
	p.y *= 1.0 - 0.055 * smoothstep(0.5, 1.0, d.y)
	# hollow temples
	p.x *= 1.0 - 0.07 * exp(-pow((absf(d.x) - 0.72) / 0.18, 2.0) - pow((d.y - 0.3) / 0.22, 2.0)) * smoothstep(-0.1, 0.4, d.z)
	# the jaw: in from under the ears to a narrow chin
	var low := clampf(-d.y / 0.95, 0.0, 1.0)
	var nar := pow(smoothstep(0.3, 1.0, low), 1.5)
	p.x *= 1.0 - 0.5 * nar * (0.45 + 0.55 * front) - 0.05 * pow(low, 3.0) * front
	p.x *= 1.0 - 0.17 * smoothstep(0.02, 0.62, low) * (0.4 + 0.6 * front)
	# lean, hollow cheeks under the sharp cheekbones
	p.x *= 1.0 - 0.1 * exp(-pow((low - 0.46) / 0.24, 2.0)) * exp(-pow((d.z - 0.45) / 0.5, 2.0))
	p.z *= 1.0 - 0.06 * pow(low, 2.0) * front
	var lift_u := smoothstep(0.42, -0.3, d.z) * (1.0 - 0.5 * smoothstep(0.4, 0.8, absf(d.x)) * smoothstep(-0.15, 0.2, d.z))
	p.y *= 1.0 - 0.53 * lift_u * smoothstep(-0.2, -0.8, d.y)
	var jaw := exp(-pow((d.y + 0.7) / 0.2, 2.0)) * exp(-pow((d.z - 0.05) / 0.38, 2.0))
	p.x += 0.008 * signf(d.x) * jaw * smoothstep(0.2, 0.6, absf(d.x))
	# the chin: small, a soft U
	var tip := CHIN_TIP * (1.0 - smoothstep(CHIN_LO, CHIN_LO + 0.065, p.y)) * smoothstep(0.2, 0.6, d.z)
	p.x *= 1.0 + tip + CHIN_FILL * (1.0 - smoothstep(CHIN_LO, -0.02, p.y)) * smoothstep(-0.3, 0.35, d.z)
	if d.z > 0.0:
		p.z *= 1.0 - 0.07 * smoothstep(0.35, 0.95, absf(d.x))
		var f := smoothstep(0.25, 0.75, d.z)
		var x := p.x
		var y := p.y
		var ax := absf(x)
		var side := 1.0 if x >= 0.0 else -1.0
		var z := 0.0
		# the nose: a narrow straight bridge to a short, sharp tip turned up a touch; small flared wings
		var nb := smoothstep(0.03, 0.006, y) * smoothstep(NOSE_Y - 0.002, NOSE_Y + 0.008, y)
		var rise := smoothstep(0.012, NOSE_Y + 0.004, y)
		z += (0.0068 + 0.0155 * rise) * exp(-pow(x / (0.0058 + 0.0022 * rise), 2.0)) * nb
		z += 0.0145 * g2(x, y - NOSE_Y - 0.0035, 0.0066, 0.0064)
		z += 0.0032 * (g2(x - 0.0118, y - NOSE_Y + 0.0018, 0.0055, 0.0048) + g2(x + 0.0118, y - NOSE_Y + 0.0018, 0.0055, 0.0048))
		z -= 0.002 * g2(x, y - NOSE_Y + 0.0092, 0.013, 0.0026)
		# the grin: the teeth's arch carries the mouth forward; thin lips round a wide opening, the teeth set back in it
		z += 0.0102 * g2(x, y - MOUTH_Y - 0.004, 0.042, 0.024)
		z += 0.0075 * g2(x, y + 0.086, 0.03, 0.028)
		var m := clampf(x / MOUTH_W, -1.3, 1.3)
		var yt := mouth_top(x)
		var yb := mouth_bot(x)
		z += 0.0018 * exp(-pow((y - lip_top(x) + 0.0012) / 0.0026, 2.0)) * exp(-pow(m / 1.0, 8.0))
		z += 0.0022 * exp(-pow((y - lip_bot(x) - 0.0016) / 0.003, 2.0)) * exp(-pow(m / 0.95, 8.0))
		var od := maxf(y - yt, yb - y)
		z -= 0.0042 * (1.0 - smoothstep(-0.003, 0.0008, od)) * exp(-pow(m / 1.0, 8.0))
		# the corners dug in, dimpling the cheeks
		var cy := mouth_top(MOUTH_W * side) + 0.0005
		z -= 0.0026 * g2(ax - MOUTH_W - 0.0015, y - cy, 0.0045, 0.0055)
		# the cheeks pushed up into tight round apples by the grin, a crease along the fold
		var s := ax - fold_x(y)
		var wy := smoothstep(-0.018, -0.03, y) * smoothstep(-0.09, -0.07, y)
		z += 0.0058 * g2(ax - 0.058, y + 0.03, 0.02, 0.017) * lerpf(1.0, smoothstep(-0.002, 0.007, s), wy)
		z -= 0.0011 * exp(-pow(s / 0.0024, 2.0)) * wy
		# deep sockets under a heavy brow, the eye a narrow almond in them
		var cs := cos(EYE_TILT)
		var sn := sin(EYE_TILT)
		var ex := ax - EYE.x
		var ey := y - EYE.y
		var er := Vector2(ex * cs + ey * sn, -ex * sn + ey * cs)
		z -= 0.011 * g2(er.x, er.y, 0.025, 0.015)
		z += 0.0042 * g2(er.x, er.y, 0.017, 0.0072)
		# the brow: a heavy ridge slanting down toward the nose (a scowl), his left one cocked up (the mischief)
		var bl := 0.0045 if x > 0.0 else 0.0
		var by := y - EYE.y - 0.022 - bl + 0.3 * (EYE.x - ax) * smoothstep(0.06, 0.0, ax) - 0.12 * (ax - EYE.x)
		z += 0.0165 * exp(-pow(by / 0.0095, 2.0)) * smoothstep(0.085, 0.05, ax) * smoothstep(0.0, 0.012, ax + 0.004)
		z += 0.003 * g2(x, y - EYE.y - 0.012, 0.012, 0.012)
		# sharp cheekbones running back to the temple, hollow under them
		z += 0.0075 * g2(ax - 0.064, y + 0.005, 0.022, 0.011)
		z += 0.0065 * g2(ax - 0.08, y - 0.002, 0.018, 0.009)
		p.x += 0.0085 * signf(x) * g2(ax - 0.078, y + 0.001, 0.024, 0.014)
		z -= 0.0042 * g2(ax - 0.07, y + 0.05, 0.022, 0.02)
		p.z += z * f
	return p


# ---------------- the head mesh: skin, ears, neck ----------------

static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_FACE)
	var ths := _spread(70, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.4 * smoothstep(0.25, 0.5, th) * smoothstep(2.2, 1.9, th) + 2.4 * exp(-pow((th - 1.08) / 0.16, 2.0)) \
				+ 1.6 * exp(-pow((th - 1.6) / 0.14, 2.0)))
	var phs := _spread(80, -PI, PI, func(ph: float) -> float:
		return 1.0 + 2.4 * exp(-pow(ph / 0.85, 2.0)) + 1.4 * exp(-pow(ph / 0.35, 2.0)))
	var rows := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		for j in 80:
			var ph: float = phs[j]
			var p: Vector3 = DC + _head_r(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph)))
			row.append(p)
			pts.append(p)
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)
	_cache["skin_pts"] = pts
	for s: float in [-1.0, 1.0]:
		b.group()
		_ear(b, s)
	# the neck, into the torso's sheath (COLOR.a 0.5: the body's charcoal, so where the sheath dives in they match)
	b.group()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	_neck(b)
	_cache["head"] = M.true_normals(b, b.commit())
	return _cache["head"]


# His neck: a lean column with no flare at its foot (the figure's neck widens into a collar there, which bare read as a
# ring round it); low down it tucks inside the torso, which tapers up into it (elemental_fire.gd _lean_neck).
const NECK_R := [[1.84, 0.066], [1.89, 0.07], [1.93, 0.0752], [1.97, 0.0748], [2.04, 0.074]]
static func neck_r(y: float) -> float:
	return K.curve(NECK_R, y)


static func _neck(b) -> void:
	var rings := []
	for i in 21:
		var y := lerpf(1.84, 2.04, float(i) / 20.0)
		var r := neck_r(y)
		var ring := []
		for j in 40:
			var a := TAU * j / 40.0
			ring.append(Vector3(cos(a) * r, y, sin(a) * r * 1.05 + M.neck_zc(y)))
		rings.append(ring)
	b.tube(rings, false)


# A long pointed ear swept back and up from beside the head: a flat leaf, cupped, its rim rolled, rooted inside the
# skull in front of where a man's ear sits.
static func _ear(b, s: float) -> void:
	var root := DC + EAR * Vector3(s, 1, 1)
	var pts := [root + Vector3(-0.006 * s, -0.004, 0.012), root + Vector3(0.006 * s, 0.006, -0.008),
			root + Vector3(0.018 * s, 0.024, -0.03), root + Vector3(0.028 * s, 0.046, -0.054), root + Vector3(0.034 * s, 0.064, -0.08)]
	var path := K.spline(pts, 14)
	var n := path.size()
	var fr := K.frames(path, Vector3(s, 0.15, 0.25).normalized())
	var rings := []
	for i in n:
		var t := float(i) / (n - 1)
		var w := 0.021 * sin(PI * clampf(0.08 + t * 0.92, 0.0, 1.0)) * (1.0 - 0.45 * t) * lerpf(1.0, 0.2, smoothstep(0.75, 1.0, t)) + 0.0012
		var th := 0.0045 * (1.0 - 0.6 * t) + 0.0008
		var ring := []
		for j in 14:
			var a := TAU * j / 14.0
			var u := cos(a)
			var v := sin(a)
			# cupped: the middle of the face drawn in, the rim rolled
			var cup := -0.0035 * (1.0 - u * u) * smoothstep(0.05, 0.3, t) * (1.0 - smoothstep(0.75, 1.0, t)) if v > 0.0 else 0.0
			ring.append((path[i] as Vector3) + (fr[i][0] as Vector3) * (v * th + cup) + (fr[i][1] as Vector3) * (u * w))
		rings.append(ring)
	b.tube(rings, true)


# ---------------- the hairline, where the scalp's fire starts ----------------

static func _hairline_y(az: float) -> float:
	return K.profile(HAIRLINE, az)


# ---------------- flames: ribbons of living fire ----------------
# A tongue of flame along `pts` (root first; its centre line), half width `wid` at its belly. Every vertex sits on the
# centre line; FLAME_SHADER spreads it across (UV2.x, signed) about the line's own direction there (NORMAL, skinned with
# it), so a flame is never seen edge-on, and draws the fire. UV.y 0 at the root .. 1 at the ribbon's end (the flame's
# tip is at 0.8: above it, the licks that break away), UV2.y its length; COLOR.r a seed, .g how strongly it rises
# toward the sky (bending up whichever way the limb is turned), .b how hot (0 a deep red outer flame .. 1 a bright one).
static func tongue(b, pts: Array, wid: float, seed: float, rise: float, heat: float, segs := 9) -> void:
	var path := K.spline(pts, segs)
	var n := path.size()
	var L := 0.0
	for i in n - 1:
		L += ((path[i + 1] as Vector3) - (path[i] as Vector3)).length()
	var tans: Array = b.get_meta("flame_tans", [])
	var base: int = b.v.size()
	b.group()
	b.paint(Color(fposmod(seed * 0.6180339, 1.0), rise, heat, 1.0), 0.0)
	for i in n:
		var t := float(i) / (n - 1)
		var tg: Vector3 = ((path[mini(i + 1, n - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		for sd: float in [-1.0, 1.0]:
			b.add(path[i], Vector2(0.5 + 0.5 * sd, t), Vector2(sd * wid, L))
			tans.append(tg)
	for i in n - 1:
		var a := base + i * 2
		b.idx.append_array([a, a + 1, a + 3, a, a + 3, a + 2])
	b.set_meta("flame_tans", tans)


# The bag's flame ribbons as a mesh: NORMAL is each point's direction along its flame (what the shader turns about).
static func flame_commit(b, rigid := false) -> ArrayMesh:
	var m: ArrayMesh = b.commit_rigid() if rigid else b.commit()
	var arr := m.surface_get_arrays(0)
	var tans: Array = b.get_meta("flame_tans", [])
	var nrm := PackedVector3Array()
	for t: Vector3 in tans:
		nrm.append(t)
	arr[Mesh.ARRAY_NORMAL] = nrm
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	out.custom_aabb = AABB(Vector3(-1.6, -0.2, -1.0), Vector3(3.2, 2.8, 2.0))
	return out


# The mane: tongues out of the burning cap, short at the widow's peak, longest over the crown, swept back and up; the
# back of the head's rise straight up off it. Back to front in the mesh (the front ones drawn last).
static func mane_mesh() -> ArrayMesh:
	if _cache.has("mane"):
		return _cache["mane"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var spots := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7719
	var rows := [[0.04, 9, 0.075], [0.16, 11, 0.11], [0.3, 12, 0.15], [0.46, 12, 0.18], [0.62, 11, 0.2], [0.78, 9, 0.19],
			[0.92, 5, 0.17]]
	for r in rows:
		var v: float = r[0]
		var cnt: int = r[1]
		for k in cnt:
			# across the head from one side to the other (az -2.6 .. 2.6 through the front at the low rows, toward the
			# back over the crown)
			var u := (float(k) + 0.5) / cnt * 2.0 - 1.0 + rng.randf_range(-0.04, 0.04)
			spots.append([v + rng.randf_range(-0.03, 0.03), u, float(r[2]) * rng.randf_range(0.85, 1.12)])
	# the widow's peak: a flame right on its point and one either side, so the cap never shows there as a bulb
	spots.append([0.0, 0.0, 0.12])
	spots.append([0.015, -0.07, 0.1])
	spots.append([0.015, 0.07, 0.1])
	# the back of the head, down to the nape
	for k in 11:
		var u := (float(k) + 0.5) / 11.0 * 2.0 - 1.0
		spots.append([-0.2 - 0.12 * absf(u), u * 0.85, 0.16 * rng.randf_range(0.85, 1.1)])
	for k in 9:
		var u := (float(k) + 0.5) / 9.0 * 2.0 - 1.0
		spots.append([-0.5 - 0.1 * absf(u), u * 0.75, 0.14 * rng.randf_range(0.85, 1.1)])
	for k in 7:
		var u := (float(k) + 0.5) / 7.0 * 2.0 - 1.0
		spots.append([-0.8 - 0.08 * absf(u), u * 0.6, 0.11 * rng.randf_range(0.85, 1.1)])
	var made := []
	var seed := 11.0
	for s: Array in spots:
		var v: float = s[0]
		var u: float = s[1]
		var L: float = s[2]
		# where: v 0 the hairline at the front .. 1 the crown, negative down the back of the head; u -1..1 across
		var dir: Vector3
		if v >= 0.0:
			var ph := u * (2.3 - 1.5 * v)
			var el := lerpf(0.0, 1.32, v)
			dir = Vector3(sin(ph) * cos(el), sin(el), cos(ph) * cos(el))
		else:
			var ph := PI + u * 1.2
			var el := lerpf(1.2, 0.0, -v)
			dir = Vector3(sin(ph) * cos(el), sin(el), cos(ph) * cos(el))
		var root := _cap_surface(dir)
		if root == Vector3.INF:
			continue
		var n := (root - DC).normalized()
		var back := Vector3(0.0, 0.0, -1.0)
		var bk := lerpf(0.3, 0.95, smoothstep(0.0, 0.45, v)) if v >= 0.0 else 0.45
		var d0 := (n * 0.55 + Vector3.UP * (lerpf(0.75, 0.45, smoothstep(0.0, 0.45, v)) if v >= 0.0 else 0.45) + back * bk).normalized()
		var d1 := (Vector3.UP * 0.7 + back * (lerpf(0.45, 1.0, smoothstep(0.0, 0.45, v)) if v >= 0.0 else 0.55) + Vector3(n.x, 0.0, 0.0) * 0.3).normalized()
		var pts := [root - n * 0.004, root + d0 * L * 0.3, root + d0 * L * 0.5 + d1 * L * 0.2, root + d0 * L * 0.55 + d1 * L * 0.5]
		var heat := 0.25 + 0.6 * rng.randf()
		made.append([root.z, pts, L, heat, seed])
		seed += 1.0
	made.sort_custom(func(a, c): return a[0] < c[0])
	for e: Array in made:
		var L: float = e[2]
		tongue(b, e[1], L * 0.25, e[4], 0.35, e[3])
	_cache["mane"] = flame_commit(b)
	return _cache["mane"]


# The cap's surface the way `dir` points from DC (INF if that's below the hairline).
static func _cap_surface(dir: Vector3) -> Vector3:
	var d := dir.normalized()
	var p := _head_r(d)
	var az := atan2(absf(p.x), p.z)
	if p.y < _hairline_y(az) + 0.006:
		# walk it up to just over the line
		for i in 30:
			d = (d + Vector3.UP * 0.03).normalized()
			p = _head_r(d)
			az = atan2(absf(p.x), p.z)
			if p.y >= _hairline_y(az) + 0.006:
				break
	return DC + _head_r(d) + d * 0.001


# ---------------- his build: the men's figure (M) made lean and wiry ----------------
# elemental_fire.gd builds the body on M's surfaces, then moves every point through bulk(); the weights stay those of
# the figure's own points, so he bends exactly as it does. The shoulders are kept (a lean V), the waist pulled in, the
# arms and legs made thin and ropy (the muscles' contours stay, smaller), the belly flat with the abdominals showing.
const TORSO_X := [[0.95, 0.92], [1.05, 0.93], [1.15, 0.9], [1.3, 0.83], [1.42, 0.8], [1.52, 0.84], [1.62, 0.91],
		[1.72, 0.96], [1.82, 0.99], [1.88, 1.0]]
const TORSO_ZF := [[0.95, 0.92], [1.1, 0.86], [1.3, 0.8], [1.45, 0.82], [1.58, 0.9], [1.68, 0.95], [1.8, 0.98], [1.88, 1.0]]
const TORSO_ZB := [[0.95, 0.94], [1.1, 0.92], [1.3, 0.86], [1.45, 0.86], [1.6, 0.92], [1.75, 0.97], [1.88, 1.0]]
const ARM_F := [[0.17, 1.0], [0.26, 0.97], [0.34, 0.9], [0.42, 0.83], [0.52, 0.82], [0.6, 0.79], [0.66, 0.82],
		[0.74, 0.85], [0.85, 0.8], [0.95, 0.76], [1.0, 0.78], [1.2, 0.78]]
# down the leg (y): [y, out, in, front, back]
const LEG_F := [[0.0, 0.84, 0.84, 0.84, 0.84], [0.1, 0.82, 0.82, 0.84, 0.84], [0.2, 0.8, 0.8, 0.82, 0.84],
		[0.38, 0.86, 0.84, 0.8, 0.92], [0.5, 0.86, 0.84, 0.82, 0.9], [0.62, 0.84, 0.84, 0.88, 0.84], [0.75, 0.84, 0.86, 0.88, 0.86],
		[0.9, 0.85, 0.86, 0.9, 0.9], [1.05, 0.86, 0.9, 0.9, 0.9], [1.2, 0.9, 0.92, 0.92, 0.92]]
static var _zct := PackedFloat32Array()


static func _tab(t: Array, x: float, col: int) -> float:
	if x <= float(t[0][0]):
		return t[0][col]
	for i in t.size() - 1:
		var x1: float = t[i + 1][0]
		if x <= x1:
			var x0: float = t[i][0]
			var k := (x - x0) / (x1 - x0)
			k = k * k * (3.0 - 2.0 * k)
			return lerpf(t[i][col], t[i + 1][col], k)
	return t[t.size() - 1][col]


static func _zc(y: float) -> float:
	if _zct.is_empty():
		_zct.resize(121)
		for i in 121:
			var yy := clampf(0.9 + 0.01 * i, M.CROTCH_Y + 0.005, M.TOP_Y - 0.005)
			_zct[i] = 0.5 * (M.torso_point(yy, PI * 0.5).z + M.torso_point(yy, -PI * 0.5).z)
	var f := clampf((y - 0.9) / 0.01, 0.0, 119.999)
	var i := int(f)
	var zc := lerpf(_zct[i], _zct[i + 1], f - i)
	return lerpf(zc, M.neck_zc(clampf(y, 1.84, 2.04)), smoothstep(1.86, 1.95, y))


static func _torso_f(p: Vector3) -> Vector3:
	var y := p.y
	var zc := _zc(y)
	var dz := p.z - zc
	var sx := _tab(TORSO_X, y, 1)
	var sz := _tab(TORSO_ZF, y, 1) if dz > 0.0 else _tab(TORSO_ZB, y, 1)
	var q := Vector3(p.x * sx, y, zc + dz * sz)
	if dz > 0.0 and y > 1.15 and y < 1.62:
		# the abdominals: three rows either side of a groove down the middle, the lowest fading into the belly
		var ax := absf(p.x)
		var col := g(ax - 0.034, 0.024) * smoothstep(0.075, 0.05, ax)
		var rows := 0.0
		for ry: float in [1.535, 1.455, 1.375]:
			rows += g(y - ry, 0.026)
		rows += 0.6 * g(y - 1.29, 0.04)
		q.z += (0.0065 * rows * col - 0.0026 * g(p.x, 0.0055) * smoothstep(1.2, 1.3, y)) * smoothstep(0.0, 0.03, dz)
		# the obliques' line over the hips
		q.z -= 0.003 * g(ax - 0.095 - 0.25 * (1.3 - y), 0.012) * smoothstep(1.15, 1.22, y) * smoothstep(1.4, 1.3, y)
	return q


static func _arm_f(p: Vector3, side: float) -> Vector3:
	var ax := absf(p.x)
	var c := M.arm_center(side, clampf(ax, M.ARM_X0, 1.12))
	var d := p - c
	d.x = 0.0
	var f := _tab(ARM_F, ax, 1)
	var q := c + d * f
	q.x = p.x
	return q


static func _leg_f(p: Vector3) -> Vector3:
	var side := 1.0 if p.x >= 0.0 else -1.0
	var c := M.leg_center(side, clampf(p.y, M.LEG_BOT, M.LEG_TOP))
	var d := p - c
	var fx := _tab(LEG_F, p.y, 1) if d.x * side > 0.0 else lerpf(1.0, _tab(LEG_F, p.y, 2), smoothstep(0.0, 0.06, absf(p.x)))
	var fz := _tab(LEG_F, p.y, 3 if d.z > 0.0 else 4)
	return Vector3(c.x + d.x * fx, p.y, c.z + d.z * fz)


# A point of the figure (rest, model space) moved to where it is on him.
static func bulk(p: Vector3) -> Vector3:
	var ax := absf(p.x)
	var q := _torso_f(p)
	if p.y > 1.45:
		var wa := smoothstep(0.17, 0.32, ax) * lerpf(smoothstep(1.6, 1.72, p.y), 1.0, smoothstep(0.3, 0.42, ax))
		if wa > 0.0:
			q = q.lerp(_arm_f(p, 1.0 if p.x >= 0.0 else -1.0), wa)
	var wl := smoothstep(1.1, 0.94, p.y)
	if wl > 0.0:
		q = q.lerp(_leg_f(p), wl)
	return q


# A mesh with its rest normals in CUSTOM1.
static func finish(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c1 := PackedFloat32Array()
	c1.resize(nrm.size() * 4)
	for i in nrm.size():
		c1[i * 4] = nrm[i].x
		c1[i * 4 + 1] = nrm[i].y
		c1[i * 4 + 2] = nrm[i].z
		c1[i * 4 + 3] = 1.0
	arr[Mesh.ARRAY_CUSTOM1] = c1
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return out


# ---------------- the crown: swept-back horns, a flame on each tip ----------------

static func crown(hull_pts: PackedVector3Array, mat: Material, fire: Material) -> Node3D:
	var n := Node3D.new()
	n.name = "FireHorns"
	var own := hull()
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull_pts:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := hs / hs0 if hs0 > 0.0 and hs > 0.0 else 1.0
	for e in [["Horns", horn_mesh(), mat], ["HornFlames", horn_flames(), fire]]:
		var mi := MeshInstance3D.new()
		mi.name = e[0]
		mi.mesh = e[1]
		mi.material_override = e[2]
		mi.scale = Vector3.ONE * k
		mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
		if e[0] == "HornFlames":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	return n


# A horn's path (model space, his left; x mirrored): out of the head above the temple, up and back, sweeping back
# over the mane and lifting at the tip.
static func _horn_path(s: float) -> Array:
	var rel := [Vector3(0.05, 0.068, 0.07), Vector3(0.085, 0.095, 0.05), Vector3(0.125, 0.117, 0.014), Vector3(0.163, 0.133, -0.032),
			Vector3(0.192, 0.152, -0.088), Vector3(0.206, 0.182, -0.142), Vector3(0.204, 0.228, -0.184)]
	var out := []
	for q: Vector3 in rel:
		out.append(DC + Vector3(q.x * s, q.y, q.z))
	return K.spline(out, 40)


static func horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_HORN)
	var to_bone := K.space("head")
	for side: float in [-1.0, 1.0]:
		var path := _horn_path(side)
		var cnt := path.size()
		var pb := []
		for p: Vector3 in path:
			pb.append(to_bone * p)
		var base: int = b.v.size()
		b.group()
		b.sweep(pb, to_bone.basis * Vector3(side, 0.3, 0.0), 12, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 12.0
			var r := lerpf(0.032, 0.0034, pow(t, 0.8)) * (1.0 + 0.09 * pow(absf(sin(t * 44.0)), 0.7) * (1.0 - t))
			return Vector2(cos(a) * r * 0.82, sin(a) * r), true)
		var tops := b.v.size()
		for k in range(base, tops):
			var i := (k - base) / 12
			b.uv2[k] = Vector2(clampf(float(i) / (cnt - 1), 0.0, 1.0), 0.0)
	_cache["horns"] = b.commit_rigid()
	return _cache["horns"]


# A little flame on each horn's tip, like a candle's (rigid on the head: head-bone space).
static func horn_flames() -> ArrayMesh:
	if _cache.has("horn_flames"):
		return _cache["horn_flames"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	for side: float in [-1.0, 1.0]:
		var path := _horn_path(side)
		var tip: Vector3 = path[path.size() - 1]
		var dir: Vector3 = (tip - (path[path.size() - 4] as Vector3)).normalized()
		var root := tip - dir * 0.012
		var up := (Vector3.UP * 0.8 + dir * 0.3).normalized()
		var pts := [to_bone * root, to_bone * (root + up * 0.03), to_bone * (root + up * 0.06 + Vector3(0, 0, -0.008)),
				to_bone * (root + up * 0.085 + Vector3(0, 0, -0.016))]
		tongue(b, pts, 0.018, 70.0 + side, 0.6, 0.85, 7)
	_cache["horn_flames"] = flame_commit(b, true)
	return _cache["horn_flames"]


# ---------------- the materials ----------------

static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _table(name: String, t: Array) -> String:
	var a := []
	var y := []
	for r in t:
		a.append("%.4f" % r[0])
		y.append("%.4f" % r[1])
	return "const float %s_A[%d] = float[%d](%s);\nconst float %s_Y[%d] = float[%d](%s);\n" % [name, t.size(), t.size(),
			", ".join(a), name, t.size(), t.size(), ", ".join(y)]


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var consts := "const vec3 DC = %s;\nconst vec2 EYE = vec2(%.5f, %.5f);\nconst float EYE_W = %.5f;\nconst float EYE_TILT = %.4f;\n" \
			% [_v3(DC), EYE.x, EYE.y, EYE_W, EYE_TILT]
	consts += "const float NOSE_Y = %.5f;\nconst float MOUTH_Y = %.5f;\nconst float MOUTH_W = %.5f;\nconst float MOUTH_UP = %.5f;\nconst float SMIRK = %.5f;\n" \
			% [NOSE_Y, MOUTH_Y, MOUTH_W, MOUTH_UP, SMIRK]
	consts += "const vec3 EAR = %s;\n" % _v3(DC + EAR)
	consts += _table("HL", HAIRLINE)
	consts += "float hl_tab(float az) {\n\tfloat y = HL_Y[0];\n\tfor (int i = 0; i < %d; i++) { if (az > HL_A[i]) { float k = clamp((az - HL_A[i]) / (HL_A[i + 1] - HL_A[i]), 0.0, 1.0); y = mix(HL_Y[i], HL_Y[i + 1], k * k * (3.0 - 2.0 * k)); } }\n\treturn y;\n}\n" % (HAIRLINE.size() - 1)
	# the torso's middle (front to back) by height: which side of him a point is on
	var zt := []
	for i in 21:
		var yy := 0.95 + 0.05 * i
		zt.append([yy, _zc(yy)])
	consts += _table("ZC", zt)
	consts += "float zc_tab(float y) {\n\tfloat f = clamp((y - 0.95) / 0.05, 0.0, 19.999);\n\tint i = int(f);\n\treturn mix(ZC_Y[i], ZC_Y[i + 1], f - float(i));\n}\n"
	var code := SHADER.replace("$CONSTS", consts)
	_cache["code"] = code
	return code


static func material() -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	return K.material("elemental_fire", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


static func flame_material() -> ShaderMaterial:
	var params := {}
	for k in FLAME:
		params[k] = Color(FLAME[k])
	return K.material("elemental_fire_flame", FLAME_SHADER, params)


# One shader for his skin, face, cap, horns, claws and clothes: everything is painted from the rest position (CUSTOM0)
# and part id, so the cracks stay put on him as he moves.
const SHADER := """
uniform vec3 char_col; uniform vec3 char_dark_col; uniform vec3 ash_col;
uniform vec3 ember_deep_col; uniform vec3 ember_col; uniform vec3 ember_hot_col; uniform vec3 core_col;
uniform vec3 eye_col; uniform vec3 eye_hot_col; uniform vec3 tooth_col; uniform vec3 horn_col; uniform vec3 cloth_col;
varying vec3 rp;
varying float part;
varying vec4 vc;
varying vec2 uvv;
varying vec2 uv2v;

$CONSTS

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	vc = COLOR;
	uvv = UV;
	uv2v = UV2;
}

uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
uint ih3(ivec3 c) { return ih(uint(c.x) ^ ih(uint(c.y) ^ ih(uint(c.z) + 2654435769u))); }
float h3(vec3 p) { return float(ih3(ivec3(floor(p))) & 16777215u) / 16777215.0; }
vec3 hv(ivec3 c) {
	uint h = ih3(c);
	return vec3(float(h & 1023u), float((h >> 10u) & 1023u), float((h >> 20u) & 1023u)) / 1023.0;
}
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return 0.5 * n3(p) + 0.27 * n3(p * 2.03 + 7.1) + 0.15 * n3(p * 4.11 + 3.3) + 0.08 * n3(p * 8.3 + 1.7); }
// the crazing: how far to the nearest edge between cells, and the nearest cell's own number
vec2 cracks(vec3 p) {
	ivec3 i = ivec3(floor(p));
	vec3 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				ivec3 c = ivec3(x, y, z);
				vec3 r = vec3(c) + hv(i + c) * 0.85 + 0.075 - f;
				float d = dot(r, r);
				if (d < d1) { d2 = d1; d1 = d; id = h3(vec3(i + c) + vec3(17.0, 5.0, 3.0)); } else if (d < d2) { d2 = d; }
			}
		}
	}
	return vec2(sqrt(d2) - sqrt(d1), id);
}
vec3 lin(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
float pw(float x, float y) { return pow(abs(x), y); }
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

// how hot he runs there (0 a cool crust .. 1 white-hot): his forearms and hands, his shins and feet, a heart of fire
// behind his breastbone, and a slow breath of heat moving up him
float heat_at(vec3 p) {
	float ax = abs(p.x);
	float h = 0.16;
	h += 0.62 * smoothstep(0.64, 0.86, ax) * smoothstep(1.55, 1.68, p.y);
	h += 0.58 * smoothstep(0.56, 0.3, p.y);
	h += 0.55 * exp(-pw(length((p - vec3(0.0, 1.62, 0.12)) * vec3(1.0, 0.75, 0.6)) / 0.11, 2.0));
	h += 0.2 * exp(-pw(length(p.xz - vec2(0.0, -0.13)) / 0.06, 2.0)) * smoothstep(1.2, 1.4, p.y) * smoothstep(1.9, 1.7, p.y);
	h += 0.3 * (n3(p * 3.2 + vec3(0.0, -TIME * 0.18, 0.0)) - 0.5);
	return clamp(h, 0.0, 1.15);
}

float pulse_at(vec3 p) { return 0.78 + 0.22 * sin(TIME * 1.9 - p.y * 4.5 + 5.0 * n3(p * 2.0)); }

// the furnace in his chest and belly: how much of it is under the skin here (0..1)
float core_at(vec3 p) {
	float c = exp(-pw(length((p - vec3(0.0, 1.6, 0.1)) * vec3(1.0, 0.55, 0.7)) / 0.15, 2.0));
	return c * smoothstep(-0.02, 0.06, p.z - zc_tab(p.y));
}

// lean muscle drawn into the charcoal (the mesh carries the forms; this shades them so they read from across a map):
// x = how much a groove darkens it (1 none), y = how much a muscle's crown catches the light
float g1(float x, float s) { return exp(-(x / s) * (x / s)); }
vec2 muscle(vec3 p) {
	float ax = abs(p.x);
	float y = p.y;
	if (ax > 0.23 || y < 1.12 || y > 1.9) { return vec2(1.0, 0.0); }
	float dz = p.z - zc_tab(y);
	float fr = smoothstep(-0.02, 0.03, dz);
	float bk = smoothstep(0.02, -0.03, dz);
	float groove = 0.0;
	float crown = 0.0;
	// front: the pectorals' lower edge (rising toward the armpit) and the cleft between them
	float lo = 1.595 + 0.045 * smoothstep(0.07, 0.19, ax);
	groove += 0.9 * g1(y - lo + 0.006, 0.011) * smoothstep(0.2, 0.16, ax) * fr;
	groove += 0.6 * g1(ax, 0.006) * smoothstep(1.56, 1.6, y) * smoothstep(1.86, 1.8, y) * fr;
	crown += g1(ax - 0.085, 0.045) * g1(y - 1.68, 0.05) * fr;
	// the abdominals: the line down the middle, the three bands across, their outer edges; each block a little crown
	float ab = smoothstep(1.24, 1.3, y) * smoothstep(1.6, 1.56, y) * fr;
	groove += 0.75 * g1(ax, 0.0045) * ab;
	groove += 0.55 * (g1(y - 1.497, 0.006) + g1(y - 1.417, 0.006) + 0.7 * g1(y - 1.338, 0.007)) * smoothstep(0.075, 0.055, ax) * ab;
	groove += 0.65 * g1(ax - 0.072, 0.007) * ab;
	float row = 0.0;
	for (int i = 0; i < 3; i++) { row += g1(y - (1.535 - 0.08 * float(i)), 0.024); }
	crown += 0.75 * row * g1(ax - 0.036, 0.018) * ab;
	// his sides: the ribs under the skin and the serratus' fingers slanting down to them
	float side = smoothstep(0.1, 0.14, ax) * smoothstep(1.4, 1.48, y) * smoothstep(1.7, 1.62, y) * (1.0 - 0.6 * bk);
	float rib = 0.5 + 0.5 * cos((y + 0.25 * (ax - 0.12)) * 6.2832 / 0.034);
	groove += 0.45 * smoothstep(0.55, 1.0, rib) * side;
	crown += 0.35 * smoothstep(0.6, 0.0, rib) * side;
	// back: the spine's groove, the shoulder blades (their inner and lower edges cut in, the blade itself standing out)
	groove += 0.7 * g1(ax, 0.007) * smoothstep(1.2, 1.28, y) * smoothstep(1.88, 1.8, y) * bk;
	vec2 sb = vec2((ax - 0.088) / 0.055, (y - 1.71) / 0.085);
	float e = length(sb);
	groove += 0.65 * g1(e - 1.0, 0.12) * smoothstep(0.2, -0.5, sb.y + 0.4 * sb.x) * bk;
	crown += 0.8 * smoothstep(1.0, 0.2, e) * bk;
	// the long back muscles either side of the spine
	crown += 0.5 * g1(ax - 0.035, 0.02) * smoothstep(1.2, 1.3, y) * smoothstep(1.62, 1.5, y) * bk;
	return vec2(1.0 - 0.55 * clamp(groove, 0.0, 1.0), clamp(crown, 0.0, 1.0));
}

// charcoal crazed with ember cracks; calm (0..1) quiets the fine cracks (round the eyes and mouth)
vec3 charcoal(vec3 p, float heat, float calm, inout vec3 emit, inout float rough, inout float spec) {
	float m = fbm(p * 26.0);
	vec3 c = mix(char_dark_col, char_col, smoothstep(0.25, 0.75, m));
	// the crazing, warped so no two cells are alike: big cracks between plates of crust, finer crackle inside the hot
	// ones; each crack's width wanders along it, and in the cool places most of them have closed up
	vec3 wp = p + vec3(n3(p * 6.0), n3(p * 6.0 + 5.2), n3(p * 6.0 + 9.7)) * 0.035;
	vec2 k1 = cracks(wp * 21.0);
	vec2 k2 = cracks(wp * 52.0 + vec3(3.1, 1.7, 0.4));
	float fw1 = max(fwidth(k1.x), 1e-4);
	float fw2 = max(fwidth(k2.x), 1e-4);
	float far1 = smoothstep(0.12, 0.4, fw1);
	float live0 = smoothstep(0.18, 0.62, heat + 0.45 * (n3(p * 9.0 + 2.0) - 0.5));
	float live = max(live0, 0.3) * (1.0 - 0.75 * calm);
	// where he runs cool, the cracks come and go along their length (half healed over)
	float open = mix(smoothstep(0.38, 0.58, n3(wp * 13.0 + 4.4)), 1.0, live0);
	float wob = 0.55 + 0.9 * n3(wp * 70.0);
	float w1 = (0.012 + 0.055 * live) * wob;
	float cr1 = (1.0 - smoothstep(w1 - fw1, w1 + fw1, k1.x)) * step(0.004, w1 * live) * (1.0 - 0.6 * far1) * open;
	float core1 = (1.0 - smoothstep(0.0, max(w1 * 0.55, fw1), k1.x)) * cr1;
	float w2 = (0.02 + 0.04 * heat) * (0.5 + n3(wp * 140.0));
	float cr2 = (1.0 - smoothstep(w2 - fw2, w2 + fw2, k2.x)) * smoothstep(0.5, 0.95, heat + 0.3 * (n3(p * 7.0) - 0.5)) * (1.0 - calm);
	cr2 *= 1.0 - smoothstep(0.1, 0.35, fw2);
	// each plate of crust a little domed: lighter and ashy where it stands up between the cracks, with a satin sheen
	float dome = smoothstep(0.05, 0.38, k1.x);
	c = mix(c, ash_col * 0.6, 0.22 * dome * smoothstep(0.4, 0.85, m));
	c *= 0.78 + 0.22 * dome;
	// pale ash along the lips of the cracks, the fire's glow just under them
	float rim = (1.0 - smoothstep(w1, w1 + 0.06, k1.x)) * (1.0 - cr1) * (1.0 - far1) * live;
	c = mix(c, ash_col * 0.9, rim * 0.3);
	float pulse = pulse_at(p);
	vec3 lava = mix(ember_deep_col, ember_col, smoothstep(0.1, 0.55, heat));
	lava = mix(lava, ember_hot_col, smoothstep(0.5, 1.0, heat) * 0.75);
	vec3 hotl = mix(lava, ember_hot_col, 0.55 + 0.45 * smoothstep(0.5, 1.0, heat));
	float gl = max(cr1 * (0.45 + heat), cr2 * heat * 0.8);
	c = mix(c, lava * 0.25, gl);
	emit += (lin(lava) * gl + lin(hotl) * core1 * (0.5 + heat)) * (0.6 + 2.2 * heat) * pulse;
	// the fire under the crust, showing through near the cracks where he runs hot
	float under = (1.0 - smoothstep(0.0, 0.16, k1.x)) * smoothstep(0.4, 1.0, heat) * live;
	emit += lin(ember_deep_col) * under * 0.3 * pulse;
	rough = mix(0.62, 0.4, smoothstep(0.5, 0.9, m) * dome);
	spec = 0.5;
	return c;
}

// ---- the grin (elemental_fire_head.gd's curves)
float mm(float x) { return clamp(x / MOUTH_W, -1.0, 1.0); }
float lift(float x) { float m = mm(x); return SMIRK * m + 0.003 * smoothstep(0.78, 1.0, abs(m)); }
float mouth_top(float x) { float m = mm(x); return MOUTH_Y + 0.0042 + (MOUTH_UP - 0.0042) * m * m + lift(x); }
float mouth_bot(float x) { float m = mm(x); return MOUTH_Y - 0.0085 + (MOUTH_UP + 0.0085) * pw(m, 1.7) + lift(x); }
float lip_top(float x) { float m = mm(x); return mouth_top(x) + 0.0032 * pw(max(1.0 - m * m, 0.0), 0.5); }
float lip_bot(float x) { float m = mm(x); return mouth_bot(x) - 0.0042 * pw(max(1.0 - m * m, 0.0), 0.6); }

// an almond eye burning white-gold, an ember slit for a pupil glancing to his left; q in the eye's own frame
vec4 eye(vec2 q, float side, out vec3 em) {
	em = vec3(0.0);
	float t = clamp(q.x / EYE_W, -1.0, 1.0);
	float k = max(1.0 - t * t, 0.0);
	float up = 0.0078 * pw(k, 0.75) + 0.0012 * t;
	float lo = -0.0046 * pw(k, 0.9) + 0.0008 * t;
	float din = max(max(q.y - up, lo - q.y), abs(q.x) - EYE_W);
	float cov = inside(din + 0.0004);
	vec3 col = vec3(0.0);
	if (din < 0.004) {
		float mid = (up + lo) * 0.5;
		float r = length(vec2(q.x / EYE_W, (q.y - mid) / max(up - lo, 1e-4) * 1.6));
		col = mix(eye_hot_col, eye_col, smoothstep(0.15, 0.95, r));
		col = mix(col, ember_col, smoothstep(0.75, 1.15, r));
		// the pupil: a thin upright slit, both looking a little to his left
		float px = q.x - 0.0034 * side - 0.0006;
		float slit = inside(abs(px) - 0.0011 * (1.0 - smoothstep(0.0, 0.006, abs(q.y - mid))) - 0.0003);
		slit *= step(abs(q.y - mid), 0.0058);
		col = mix(col, ember_deep_col * 0.6, slit * 0.92);
		float fl = 0.9 + 0.1 * sin(TIME * 7.0 + side * 2.0) * sin(TIME * 3.1);
		em = lin(col) * mix(3.2, 0.6, slit) * fl * cov;
	}
	// a sooty lash line, a glowing rim on the lower lid
	float lash = band(q.y - up - 0.0011, 0.0011) * (1.0 - smoothstep(EYE_W * 0.95, EYE_W * 1.12, abs(q.x)));
	col = mix(col, char_dark_col * 0.5, lash);
	cov = max(cov, lash);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, inout vec3 emit, inout float rough, inout float spec) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// the sockets: sooty-dark round the eyes
	float cs = cos(EYE_TILT);
	float sn = sin(EYE_TILT);
	vec2 e0 = vec2(ax - EYE.x, f.y - EYE.y);
	vec2 q = vec2(e0.x * cs + e0.y * sn, -e0.x * sn + e0.y * cs);
	float sock = exp(-pw(q.x / 0.026, 2.0) - pw(q.y / 0.016, 2.0));
	c = mix(c, char_dark_col * 0.6, sock * 0.6);
	// the eyes' light on the brow, the cheeks and the bridge of the nose
	float spill = exp(-pw(q.x / 0.03, 2.0) - pw((q.y - 0.002) / 0.02, 2.0));
	emit += lin(eye_col) * spill * 0.16;
	vec3 em;
	vec4 e = eye(q, side, em);
	c = mix(c, e.rgb, e.a);
	emit = mix(emit, em, e.a);
	if (e.a > 0.5) { rough = 0.25; spec = 0.4; }
	// glowing slit nostrils
	vec2 nq = vec2(ax - 0.0085, f.y - NOSE_Y + 0.0062);
	nq = vec2(nq.x * 0.8 + nq.y * 0.6, -nq.x * 0.6 + nq.y * 0.8);
	float nd = length(nq / vec2(0.0036, 0.0013)) - 1.0;
	float nos = inside(nd);
	c = mix(c, ember_deep_col * 0.3, nos);
	emit += lin(ember_col) * nos * 1.6 * pulse_at(p);
	// the grin
	float mx = f.x / MOUTH_W;
	float am = abs(mx);
	float yt = mouth_top(f.x);
	float yb = mouth_bot(f.x);
	float in_m = step(am, 1.0);
	float lips = (inside(f.y - lip_top(f.x)) * inside(yt - f.y) + inside(lip_bot(f.x) - f.y) * inside(f.y - yb)) * in_m;
	c = mix(c, char_dark_col * 0.7, lips * 0.8);
	if (lips > 0.5) { rough = 0.35; spec = 0.5; }
	float od = max(f.y - yt, yb - f.y);
	float in_o = inside(od) * in_m;
	if (in_o > 0.0) {
		// two rows of pointed teeth meeting, the furnace glowing in the gaps between them
		float mid = (yt + yb) * 0.5;
		float hgt = max(yt - yb, 1e-4);
		float per = 0.0074 * (1.0 - 0.38 * am * am);
		float u = fract(f.x / per + 0.5);
		float tri = 1.0 - abs(u * 2.0 - 1.0);
		float upper = inside((yt - f.y) - hgt * 0.62 * tri - 0.0006);
		float u2 = fract(f.x / per);
		float tri2 = 1.0 - abs(u2 * 2.0 - 1.0);
		float lower = inside((f.y - yb) - hgt * 0.56 * tri2 - 0.0006);
		float tooth = max(upper, lower) * (1.0 - smoothstep(0.86, 1.0, am));
		float fire = n3(vec3(f.x * 600.0, f.y * 600.0 - TIME * 4.0, TIME));
		vec3 furnace = mix(ember_col, ember_hot_col, 0.4 + 0.6 * fire);
		furnace = mix(furnace, ember_deep_col, smoothstep(0.6, 1.0, am));
		vec3 tc = tooth_col * (0.8 + 0.2 * smoothstep(0.0, 0.8, max(tri * upper, tri2 * lower)));
		tc = mix(tc, tooth_col * vec3(1.0, 0.72, 0.5), 0.35);
		c = mix(c, mix(furnace * 0.3, tc, tooth), in_o);
		emit = mix(emit, lin(furnace) * (2.4 + 1.2 * fire) * (1.0 - tooth) + lin(ember_col) * tooth * 0.12, in_o);
		if (in_o > 0.5) { rough = mix(0.8, 0.3, tooth); spec = mix(0.1, 0.5, tooth); }
	}
	// the corners: hot little points
	vec2 cq = vec2(ax - MOUTH_W, f.y - mouth_top(MOUTH_W * side));
	float corner = exp(-dot(cq / vec2(0.002, 0.0018), cq / vec2(0.002, 0.0018)));
	emit += lin(ember_col) * corner * 0.8;
	// the grin's creases
	float s = ax - (0.029 + 0.03 * smoothstep(-0.026, -0.07, f.y));
	float wy = smoothstep(-0.018, -0.03, f.y) * smoothstep(-0.09, -0.07, f.y);
	c *= 1.0 - 0.35 * exp(-pw(s / 0.0022, 2.0)) * wy;
	return c;
}

// the cap: a bed of fire under the mane, flowing back over his skull, dark crust drifting on it
vec3 cap(vec3 p, inout vec3 emit, inout float rough) {
	vec3 q = p - DC;
	float az = at2(abs(q.x), q.z);
	float line = hl_tab(az);
	// streaks of fire combed up and back (stretched along the way the mane flows), never blobs
	float sa = at2(q.x, q.z);
	float a = fbm(vec3(sa * 7.0, q.y * 11.0 - TIME * 0.8, q.z * 9.0));
	float b = n3(vec3(sa * 19.0, q.y * 28.0 - TIME * 1.9, q.z * 20.0));
	float heat = smoothstep(0.32, 0.82, a * 0.7 + b * 0.3);
	// near the edge, it cools to a sooty smoulder
	float edge = smoothstep(line + 0.002, line + 0.022, q.y);
	heat *= 0.35 + 0.65 * edge;
	float crust = (1.0 - edge) * 0.25 * (1.0 - heat);
	vec3 c = mix(ember_deep_col, ember_col, smoothstep(0.1, 0.6, heat));
	c = mix(c, ember_hot_col, smoothstep(0.6, 1.0, heat));
	c = mix(c, char_dark_col, crust);
	emit += lin(c) * (0.9 + 1.9 * heat) * (1.0 - crust * 0.85);
	c *= 0.35;
	rough = 0.7;
	return c;
}

void fragment() {
	vec3 c = char_col;
	vec3 emit = vec3(0.0);
	float rough = 0.6;
	float spec = 0.4;
	float rim = 0.28;
	if (part < 0.5 || (part < 1.5 && vc.a < 0.75)) {
		float core = core_at(rp);
		float h = heat_at(rp) + 0.25 * core;
		c = charcoal(rp, h, 0.0, emit, rough, spec);
		// the furnace inside him breathing slowly: the cracks over his chest and belly swell brighter and fade
		float breath = 0.5 + 0.5 * sin(TIME * 1.3 + 0.6 * sin(TIME * 0.37));
		emit *= 1.0 + core * (0.6 + 1.4 * breath);
		// his muscles: the crowns catch the light, ash-grey; the seams between them are deep and smoulder, so the
		// shape of him reads from across a map
		vec2 mu = muscle(rp);
		float seam = 1.0 - mu.x;
		c *= mu.x;
		c = mix(c, ash_col * 0.6, 0.38 * mu.y);
		emit += lin(mix(ember_deep_col, ember_col, 0.35 * core)) * seam * (1.1 + 0.9 * core) * pulse_at(rp);
		// where the neck rises out of the shoulders: matte, no shine to draw a ring round it
		float nb = smoothstep(1.84, 1.88, rp.y) * smoothstep(1.97, 1.93, rp.y) * smoothstep(0.17, 0.12, abs(rp.x));
		spec *= 1.0 - 0.45 * nb;
		rough = mix(rough, 0.75, 0.6 * nb);
	} else if (part < 1.5) {
		vec3 q = rp - DC;
		// his scalp: no separate cap; over the hairline the same skin's cracks widen and glow, then give way to the
		// bed of fire the mane grows out of
		float line = hl_tab(at2(abs(q.x), q.z));
		float wob = 0.008 * (n3(rp * 90.0) - 0.5) + 0.006 * (n3(rp * 23.0) - 0.5);
		float e1 = smoothstep(line - 0.008, line + 0.02, q.y + wob);
		float e2 = smoothstep(line + 0.008, line + 0.05, q.y + wob);
		float calm = 0.0;
		bool front = q.z > 0.02 && q.y > -0.17 && abs(q.x) < 0.14;
		if (front) {
			calm = exp(-pw(q.x / 0.1, 2.0) - pw((q.y + 0.03) / 0.11, 2.0)) * smoothstep(0.02, 0.09, q.z) * (1.0 - e1);
			// only round the eyes and the grin: gone by the chin, so the jaw's underside is cracked like the neck it runs into
			calm *= smoothstep(-0.112, -0.082, q.y);
		}
		float hf = 0.22 + 0.15 * smoothstep(0.0, -0.1, q.y) + 0.55 * e1;
		// under the jaw the heat is the neck's own (heat_at), so the cracks carry on across the join unchanged
		hf = mix(hf, heat_at(rp), smoothstep(-0.085, -0.115, q.y));
		c = charcoal(rp, hf, calm, emit, rough, spec);
		if (front && e1 < 0.99) {
			c = face(c, rp, emit, rough, spec);
		}
		if (e2 > 0.0) {
			vec3 e_cap = vec3(0.0);
			float r_cap = 0.7;
			vec3 cf = cap(rp, e_cap, r_cap);
			c = mix(c, cf, e2);
			emit = mix(emit, e_cap, e2);
			rough = mix(rough, r_cap, e2);
			spec = mix(spec, 0.2, e2);
		}
		// the ear: a glow through the thin of it
		vec3 eq = vec3(abs(rp.x), rp.y, rp.z) - EAR;
		if (abs(rp.x) > 0.1) {
			float thin = smoothstep(0.012, 0.06, length(eq));
			emit += lin(ember_deep_col) * thin * 0.25 * smoothstep(0.105, 0.125, abs(rp.x));
		}
	} else if (part < 2.5) {
		// the cap: just over the hairline it is still his cracked skin (painted exactly as the face under it), the
		// cracks widening into the fire the mane grows out of
		vec3 q = rp - DC;
		float line = hl_tab(at2(abs(q.x), q.z));
		float e2 = smoothstep(line + 0.002, line + 0.04, q.y + 0.008 * (n3(rp * 90.0) - 0.5));
		float calm = 0.0;
		if (q.z > 0.02 && abs(q.x) < 0.14) {
			calm = exp(-pw(q.x / 0.1, 2.0) - pw((q.y + 0.03) / 0.11, 2.0)) * smoothstep(0.02, 0.09, q.z);
		}
		vec3 e_ch = vec3(0.0);
		float r_ch = rough;
		float s_ch = spec;
		vec3 cc = charcoal(rp, 0.22 + 0.5 * e2, calm * (1.0 - e2), e_ch, r_ch, s_ch);
		vec3 e_cap = vec3(0.0);
		float r_cap = 0.7;
		vec3 cf = cap(rp, e_cap, r_cap);
		c = mix(cc, cf, e2);
		emit += mix(e_ch, e_cap, e2);
		rough = mix(r_ch, r_cap, e2);
		spec = mix(s_ch, 0.2, e2);
	} else if (part < 3.5) {
		// horns and claws: glossy charcoal ringed as they grew, ember cracks toward the tip, the very tip glowing
		float t = uv2v.x;
		float ridge = 0.5 + 0.5 * sin(t * (vc.a > 0.75 ? 70.0 : 30.0) + 2.0 * n3(rp * 40.0));
		c = horn_col * (0.7 + 0.45 * ridge);
		vec2 k = cracks(rp * 30.0);
		float fw = max(fwidth(k.x), 1e-4);
		float cr = (1.0 - smoothstep(0.04 - fw, 0.04 + fw, k.x)) * smoothstep(0.25, 0.75, t) * step(0.35, k.y);
		float tip = smoothstep(0.78, 0.98, t + 0.04 * (n3(rp * 60.0) - 0.5));
		vec3 lava = mix(ember_col, ember_hot_col, tip);
		c = mix(c, lava * 0.3, max(cr, tip));
		emit += lin(lava) * (cr * 1.6 + tip * 2.6) * pulse_at(rp);
		rough = mix(0.22, 0.5, cr);
		spec = 0.7;
	} else if (part < 4.5) {
		// the charred cloth: a dark coarse weave, burnt ragged at the hem, the burnt edges still glowing. COLOR.a 1 the
		// wrap round his hips (wound in strips), 0.5 the loincloth's panels before and behind (hanging, with a long
		// frayed hem of uneven tatters)
		bool panel = vc.a < 0.75;
		float weave = 0.5 + 0.25 * sin(rp.y * 1400.0) * sin((rp.x + rp.z) * 1400.0);
		float m = fbm(rp * 30.0);
		c = cloth_col * (0.65 + 0.4 * m) * (0.85 + 0.3 * weave);
		float hem;
		float lo_band;
		float ta;
		if (panel) {
			bool fpan = rp.z > zc_tab(1.0);
			float bot = fpan ? 0.7 : 0.69;
			// threads hanging down it, and soot rising from the burnt hem
			c *= 0.85 + 0.25 * n3(vec3(rp.x * 260.0, rp.y * 8.0, 0.0));
			ta = rp.x * 30.0 + 1.4 * n3(vec3(rp.x * 14.0, fpan ? 1.0 : 5.0, 0.0));
			float tooth = abs(fract(ta) - 0.5) * 2.0;
			hem = bot + 0.004 + (0.02 + 0.05 * n3(vec3(floor(ta), fpan ? 3.0 : 9.0, 0.0))) * tooth
					+ 0.008 * n3(vec3(rp.x * 140.0, rp.y * 30.0, 2.0));
			lo_band = 1.0;
			c *= 0.5 + 0.5 * smoothstep(bot, bot + 0.2, rp.y);
		} else {
			// wound round him in strips: each strip a little rounded, a dark groove where one laps over the next
			float sb = (rp.y + 0.2 * rp.x + 0.004 * n3(rp * 40.0)) / 0.042;
			float fs = fract(sb);
			c *= (0.62 + 0.38 * smoothstep(0.0, 0.18, fs)) * (1.0 - 0.18 * smoothstep(0.65, 1.0, fs));
			c *= 0.9 + 0.2 * n3(vec3(floor(sb), 2.0, 5.0));
			c *= 0.55 + 0.45 * smoothstep(0.92, 1.04, rp.y);
			ta = (rp.x * 0.8 + rp.z) * 34.0 + 1.6 * n3(vec3(rp.x * 20.0, 1.0, rp.z * 20.0));
			float tooth = abs(fract(ta) - 0.5) * 2.0;
			hem = 0.92 + (0.012 + 0.022 * n3(vec3(floor(ta), 7.0, 0.0))) * tooth + 0.006 * n3(vec3(rp.x * 160.0, 3.0, rp.z * 160.0));
			lo_band = step(rp.y, 1.08);
		}
		c = mix(c, char_dark_col, smoothstep(0.55, 0.8, n3(rp * 18.0)) * 0.4);
		float burn = hem - rp.y;
		if (burn > 0.0 && lo_band > 0.5) { discard; }
		float edge = (1.0 - smoothstep(0.0, 0.007, -burn)) * lo_band;
		float pulse = pulse_at(rp);
		// charred black just above the burn, the burning edge itself, a few sparks of ember caught in the fray
		c = mix(c, char_dark_col * 0.4, (1.0 - smoothstep(0.0, 0.02, -burn)) * lo_band);
		float spark = smoothstep(0.82, 0.95, n3(vec3(rp.x * 120.0, rp.y * 120.0, rp.z * 120.0))) * (1.0 - smoothstep(0.0, 0.03, -burn)) * lo_band;
		emit += lin(mix(ember_col, ember_hot_col, 0.3)) * (edge * 2.4 + spark * 1.5) * pulse;
		rough = 0.9;
		spec = 0.15;
	} else {
		// the cord belt: a twisted dark rope; its knot an ember
		float tw = 0.5 + 0.5 * sin(uvv.x * 6.2832 * 3.0 + uv2v.x * 900.0);
		c = mix(char_dark_col, cloth_col * 1.5, tw);
		rough = 0.85;
		spec = 0.2;
		// a smouldering rope: fire creeping along the grooves of the twist, hottest in the knot
		float groove = pw(1.0 - tw, 3.0);
		float f = n3(rp * 160.0 + vec3(0.0, -TIME * 1.5, 0.0));
		float hot = vc.a > 0.75 ? 1.0 : smoothstep(0.35, 0.75, f);
		vec3 em = mix(ember_deep_col, ember_col, f);
		c = mix(c, em * 0.3, groove * hot);
		emit += lin(em) * groove * hot * (0.9 + 1.4 * f) * pulse_at(rp);
	}
	ALBEDO = lin(c);
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	EMISSION = emit;
	RIM = rim;
	RIM_TINT = 0.7;
}
"""

# Flames: ribbons of fire (see tongue()). Turned to face the camera about their own direction, bent up toward the sky by
# `rise`, swaying and flickering; drawn as a stylized flame: a full belly low down licking up to a wavering point, an
# inner tongue of hotter fire in it, white-hot at the root; the top breaks into licks, and now and then a lick breaks
# away above the tip and rises, shrinking, until it's gone. Unshaded, soft-edged.
const FLAME_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform vec3 deep_col;
uniform vec3 mid_col;
uniform vec3 hot_col;
uniform vec3 core_col;
uniform float bright = 1.6;
varying vec2 uvv;
varying float seed;
varying float heat;

uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h2(vec2 p) {
	ivec2 c = ivec2(floor(p));
	uint h = ih(uint(c.x) ^ ih(uint(c.y) + 2654435769u));
	return float(h & 16777215u) / 16777215.0;
}
float n2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	uvv = UV;
	seed = COLOR.r * 61.0;
	heat = COLOR.b;
	float rise = COLOR.g;
	float t = UV.y;
	float L = UV2.y;
	vec3 axis = normalize(NORMAL);
	vec3 upm = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	// bend up toward the sky, more toward the tip
	VERTEX += upm * rise * L * t * t * 0.75;
	vec3 dir = normalize(axis + upm * rise * 1.5 * t);
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 across = cross(dir, cam - VERTEX);
	if (dot(across, across) < 1e-10) { across = vec3(1.0, 0.0, 0.0); }
	across = normalize(across);
	float w = sin(TIME * 3.3 + seed + t * 4.5) * 0.6 + sin(TIME * 5.9 + seed * 1.7 + t * 7.0) * 0.4;
	VERTEX += across * (UV2.x * (1.0 + 0.12 * sin(TIME * 4.1 + seed * 3.0)) + w * 0.08 * L * t * t);
	VERTEX += dir * L * 0.07 * t * sin(TIME * 2.6 + seed * 2.1);
}

void fragment() {
	float v = uvv.y;
	float u = uvv.x * 2.0 - 1.0;
	float t = TIME;
	float a = n2(vec2(u * 1.3 + seed, v * 2.6 - t * 2.3));
	float b = n2(vec2(u * 2.9 - seed * 0.7, v * 5.0 - t * 3.6));
	u += (a - 0.5) * 0.7 * v;
	float vb = v / 0.8;
	// the outline: a round belly low down licking up to a point
	float wid = (vb < 0.28 ? pow(max(sin(1.5708 * vb / 0.28), 0.0), 0.6) : pow(max(1.0 - vb, 0.0) / 0.72, 0.8)) * (0.86 + 0.28 * (b - 0.5));
	float body = wid - abs(u);
	float brk = n2(vec2(u * 2.2 + seed * 3.1, v * 4.0 - t * 3.0));
	body -= smoothstep(0.4, 1.0, vb) * (brk - 0.38) * 0.55;
	// a lick broken away above the tip, rising and shrinking
	float ph = fract(t * 0.8 + seed * 0.37);
	float lv = 0.8 + 0.22 * ph;
	float lr = 0.11 * (1.0 - ph);
	vec2 ld = vec2((uvv.x * 2.0 - 1.0) - 0.25 * sin(seed + ph * 4.0), (v - lv) * 2.4);
	float lick = lr - length(ld * vec2(1.0, 0.7));
	float shape = max(body, lick * 1.5);
	if (shape < -0.06) { discard; }
	// the inner tongue: narrower and shorter, the hottest fire
	float vi = v / 0.55;
	float wi = (vi < 0.3 ? pow(max(sin(1.5708 * vi / 0.3), 0.0), 0.6) : pow(max(1.0 - vi, 0.0) / 0.7, 0.9)) * 0.5;
	float inner = wi - abs(u * (1.0 + 0.2 * (a - 0.5)));
	float hb = clamp(body / max(wid, 0.08), 0.0, 1.0);
	float h = mix(0.15, 0.55, hb) * (1.0 - 0.6 * vb) + heat * 0.25;
	h = max(h, smoothstep(-0.02, 0.08, inner) * (0.75 + 0.25 * heat));
	h = max(h, (1.0 - smoothstep(0.0, 0.16, v)) * 0.9 * clamp(1.0 - abs(u) * 1.2, 0.0, 1.0));
	vec3 c = mix(deep_col, mid_col, smoothstep(0.08, 0.32, h));
	c = mix(c, hot_col, smoothstep(0.42, 0.7, h));
	c = mix(c, core_col, smoothstep(0.78, 0.98, h));
	if (lick > body) { c = mix(mid_col, hot_col, smoothstep(0.0, 0.06, lick) * 0.6); }
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2)) * bright;
	ALPHA = smoothstep(-0.06, 0.06, shape) * (0.92 - 0.25 * smoothstep(0.6, 1.0, v)) * smoothstep(0.0, 0.06, v);
}
"""
