# The Lantern Guide's head (the angel LanternGuide, lantern_guide.gd; Ted's pick: "Lantern Guide L24 with H36", the face
# from L5). An ORIGINAL face, no one's likeness: a kindly old wayfarer, built on a copy of season_winter_head.gd (itself
# Amari's skull and squared jaw, the figure's neck with its Adam's apple, the same HEAD_C / HEAD_R so crowns fit the
# same), and made:
#   - warm, weathered skin, ruddy cheeks and nose, a broad rounded nose tip; deep lines on the forehead, a crease between
#     the brows, crow's feet fanning from smiling eyes, folds under them and down from the nose (a face that has laughed
#     a lot);
#   - warm hazel eyes, the lower lids lifted by a smile, under big bushy white brows whose hairs stick out at their
#     outer ends;
#   - a closed, gentle smile (rowan_head.gd's closed lips, both corners up) half hidden under a full moustache;
#   - bushy white hair swept back off a gently receding hairline (one smooth curve shared by the shell and the shader,
#     flowing down in front of the ears into the sideburns): ONE shell over the skull with lumps of its own (tufts
#     puffing out over the ears and up over the crown; strands and sheen in the shader), its back hanging free to the
#     nape and rolled under at its hem;
#   - a big bushy white beard grown OUT OF the face: the skin itself pushed out (beard_off; a shell reads as a mask),
#     stubble-thin at the cheek line and the sideburns, full and clumped along the jaw, and the lower face's skin drawn
#     on down past the chin into a broad spade with a rounded end (a soft U) lying over his upper chest; the moustache
#     droops over his upper lip into it;
#   - (Dec 14, Ted: "keep the Lantern Guide's hair exactly as it is, but just add a short, well manicured ponytail to the
#     back") a short, neat ponytail gathered low at the back of his head in a leather tie, combed smooth and trimmed to a
#     soft point above his fur collar (_tail_mesh; the hair itself is unchanged).
# Model space at rest, KayKit units, +Z his front, +X his left; skinned by tall_kit.gd's Bag.
#
#   add(sk, role, palette)   the head, ears, neck, hair and beard on the skeleton (palette overrides PALETTE keys)
#   hull()                   head and hair points above y 1.97 in head-bone space (crowns, halos, horns fit to it)
#   surface(dir)             the skin's surface point the way `dir` points from HEAD_C (model space)
#   material(palette)        its shader (one for skin, hair and beard)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const MF = preload("res://scripts/tall/man_face.gd")

const HEAD_C := Vector3(0.0, 2.093, 0.016)     # (tall_head_m's: crowns and halos fit the same)
const HEAD_R := Vector3(0.119, 0.17, 0.153)
const DC := HEAD_C
const DR := HEAD_R

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#ecc8b0",
	"hair": "#f0eee9", "hair_dark": "#b3ada3", "hair_light": "#ffffff",
	"beard": "#f3f1ec", "beard_dark": "#bcb6ac",
	"eyes": "#8a6a43", "eyes_ring": "#3b2918",
	"brows": "#f0ede7", "lashes": "#6b5f55", "lids": "#c08a74",
	"lips": "#b98276", "lips_low": "#c58f83", "blush": "#d77a66", "mouth": "#5e3029",
	"frost": "#fff4dc",
	"tie": "#6a4426", "tie_dark": "#2e1b0e",
}

const P_SKIN := 0.0
const P_HAIR := 1.0
const P_BEARD := 2.0
const P_TAIL := 3.0       # the ponytail (strands down it, painted from the rest position)
const P_TIE := 4.0        # its leather tie (UV: round, along)

# Where the face's features are (from HEAD_C).
const EYE := MF.EYE
const EYE_W := 0.0236
const NOSE_Y := MF.NOSE_Y
const MOUTH_Y := -0.0715       # the closed mouth's line at its middle
const MOUTH_W := 0.0285
const GRIN := 0.0026           # both corners drawn up by this (a gentle smile)
const CHIN_Y := MF.CHIN_Y
const EAR := MF.EAR

# The hairline by the angle round the head (0 the front, PI the back), ONE smooth curve through every row (K.curve; the
# shader's hl_tab is the same Hermite sum): a little higher at the temples (an older man's gentle recession), flowing
# down in front of the ears into the sideburns (which the beard's run up into), round over the ears, low at the nape.
const HAIRLINE := [[0.0, 0.088], [0.25, 0.091], [0.45, 0.099], [0.6, 0.1], [0.75, 0.088], [0.9, 0.062], [1.05, 0.03],
		[1.2, -0.01], [1.35, -0.027], [1.5, -0.03], [1.6, -0.01], [1.7, 0.025], [1.85, 0.033], [2.1, -0.005],
		[2.45, -0.058], [2.8, -0.084], [3.1416, -0.09]]
# Where the hair hangs to (from HEAD_C) behind the ears: below the hairline, free of the neck (the drape).
const HEM := [[1.85, 0.03], [2.05, -0.04], [2.35, -0.1], [2.75, -0.122], [3.1416, -0.127]]

# Model-space rest points.
const ANCHORS := {
	"ear_l": Vector3(0.119, 2.058, -0.01), "ear_r": Vector3(-0.119, 2.058, -0.01),
	"brow": Vector3(0.0, 2.13, 0.172), "chin": Vector3(0.0, 1.95, 0.17),
	"crown": Vector3(0.0, 2.31, 0.0), "nape": Vector3(0.0, 1.97, -0.1),
}

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, _role: String, palette := {}) -> void:
	var one := material(palette)
	K.put(sk, "Lantern_Skin", _skin_mesh(), one)
	K.put(sk, "Lantern_Hair", _hair_mesh(), one)
	K.put(sk, "Lantern_Ponytail", _tail_mesh(), one)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	_skin_mesh()
	_hair_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for k in ["skin_pts", "hair_pts"]:
		for p: Vector3 in (_cache[k] as PackedVector3Array):
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache["hull"] = out
	return out


static func surface(dir: Vector3) -> Vector3:
	return DC + _head_r(dir.normalized())


# ---------------- small tools ----------------

static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


static func _smax(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return maxf(a, b) + h * h * k * 0.25


# n + 1 values from lo to hi, spaced 1 / dens(value) apart.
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


# ---------------- the mouth (the same curves are in SHADER) ----------------
# m = x / MOUTH_W. Closed: the lips meet along mline, both corners drawn up GRIN.

static func _m(x: float) -> float:
	return clampf(x / MOUTH_W, -1.0, 1.0)


static func mline(x: float) -> float:
	var m := _m(x)
	return MOUTH_Y + 0.0009 * m * m + GRIN * pow(smoothstep(0.15, 1.0, absf(m)), 1.6) - 0.0004 * exp(-pow(x / 0.006, 2.0))


static func lip_top(x: float) -> float:
	var m := _m(x)
	var ax := absf(x)
	var bow := 0.0056 + 0.0008 * exp(-pow((ax - 0.0056) / 0.0032, 2.0)) - 0.0007 * exp(-pow(x / 0.0022, 2.0))
	return mline(x) + bow * pow(maxf(1.0 - m * m, 0.0), 0.55)


static func lip_bot(x: float) -> float:
	var m := _m(x)
	return mline(x) - 0.0078 * pow(maxf(1.0 - m * m, 0.0), 0.62)


# ---------------- the beard (the same mask is in SHADER) ----------------
# The beard is the skin itself pushed out (no shell of its own: it grows out of the face, with no rim and no seam).
# Its mask, in two parts (roughly metres of face inside it, > 0 where it grows; q a point on the skin from DC):
#   x  the soft edges: the cheek line and the sideburns, where it starts at nothing and thickens over a few centimetres
#      (and SHADER fades it in as stubble getting denser);
#   y  the crisp edges: round the lips and the neckline under the jaw.
# z: how far in from the soft edge it reaches its full thickness (short in the moustache, long on the cheeks).
static func beard_mask(q: Vector3) -> Vector3:
	var ax := absf(q.x)
	var y := q.y
	var az := atan2(ax, q.z)
	# under a soft cheek line (a bushy beard's: high on the cheeks) rising from beside the nose to the sideburns, which
	# run on up under the hair (no gap)
	var cl := minf(-0.05 + 0.078 * smoothstep(0.25, 1.2, az), -0.008) + 0.04 * smoothstep(1.0, 1.32, az)
	var sd_a := cl - y
	# the moustache over the upper lip (all of it: it droops to the lips' seam), carried down past the mouth's corners
	var mr := minf(ax / MOUTH_W, 1.3)
	var mtop := minf(NOSE_Y - 0.0095, lip_top(q.x) + 0.0175 * (1.0 - 0.3 * mr * mr))
	var ex := ax / (MOUTH_W + 0.011)
	var ey := (y - MOUTH_Y + 0.004) / 0.056
	var sd_b := minf(mtop - y, (1.0 - sqrt(ex * ex + ey * ey)) * 0.035)
	var soft := maxf(sd_a, sd_b)
	# the sideburns stop just in front of the ears
	soft = minf(soft, (1.5 + 0.05 * smoothstep(0.01, -0.03, y) + 0.12 * smoothstep(-0.045, -0.095, y) - az) * 0.1)
	# the lower lip clear (a clean margin under it); the moustache comes down to the seam over the upper one
	var dy := maxf(y - mline(q.x) - 0.0004, lip_bot(q.x) - y)
	var dl := maxf(dy, ax - MOUTH_W + 0.002)
	var margin := lerpf(0.0026, 0.0003, smoothstep(MOUTH_Y - 0.003, MOUTH_Y + 0.001, y))
	# a neat edge under the jaw, clear of the neck
	var nz := q.z + DC.z - M.neck_zc(q.y + DC.y)
	var dn := Vector2(q.x, nz / 1.05).length() - 0.074
	var hard := minf(dl - margin, dn - 0.014)
	var reach := lerpf(0.026, 0.005, smoothstep(-0.002, 0.004, sd_b - sd_a))
	return Vector3(soft, hard, reach)


static func beard_sd(q: Vector3) -> float:
	var m := beard_mask(q)
	return minf(m.x, m.y)


# How far the beard pushes the skin out at q (from DC; d the direction from DC): out along d, thickening from nothing at
# its soft edges to a bushy fullness along the jaw, clumped; then the spade: the skin under the lips and round the chin
# drawn on down (and a little in and forward) past the chin, so the front of the beard hangs onto his chest and its
# underside slopes back up to the neckline (a rounded end, a soft U). Returns the offset and the fullness (0 at its
# edge .. 1).
const BEARD_DROP := 0.088      # how far the beard's end hangs below where the chin is
const BEARD_IN := 0.06        # how much the spade narrows as it hangs
static func beard_off(q: Vector3, d: Vector3) -> Array:
	var m := beard_mask(q)
	if m.x <= 0.0 or m.y <= 0.0:
		return [Vector3.ZERO, 0.0]
	var ax := absf(q.x)
	var y := q.y
	var az := atan2(q.x, q.z)
	var th := 0.0068 + 0.0105 * g2(q.x, y - CHIN_Y, 0.055, 0.05) + 0.009 * g2(ax - 0.07, y + 0.085, 0.04, 0.04)
	# the moustache: full over the lip, thinning to its ends where it joins the beard
	var mo := smoothstep(MOUTH_Y - 0.007, MOUTH_Y + 0.001, y) * (1.0 - smoothstep(MOUTH_W + 0.01, MOUTH_W + 0.022, ax))
	th = lerpf(th, 0.0078 - 0.0016 * smoothstep(0.0, MOUTH_W + 0.012, ax), mo)
	# its sideburns: shorter
	th -= 0.0026 * smoothstep(-0.04, -0.01, y) * smoothstep(0.9, 1.25, absf(az))
	# bushy: soft clumps (two sizes), never on the moustache's edge over the lip
	var clump := 0.6 * K.noise2(az * 11.0 + 3.0, y * 75.0) + 0.4 * K.noise2(az * 27.0 + 9.0, y * 160.0)
	th *= 0.8 + 0.42 * clump * (1.0 - 0.6 * mo)
	# the spade
	var k := smoothstep(-0.045, -0.118, y) * smoothstep(-0.045, 0.08, q.z) * (1.0 - mo)
	k = k * k * (3.0 - 2.0 * k)
	var fs := smoothstep(0.0, m.z, m.x)
	var full := fs * fs * smoothstep(0.0, lerpf(0.007, 0.0028, mo), m.y)
	var hang := Vector3(-q.x * BEARD_IN * k, -BEARD_DROP * k, 0.018 * k)
	# (its end rounded: the middle hangs lowest)
	hang.y *= 1.0 - 0.18 * smoothstep(0.02, 0.07, ax)
	# the spade's clumps: locks bulging out along its length (wider apart than the jaw's), thickest halfway down
	var lock := K.noise2(q.x * 70.0 + 5.0, k * 5.0) * 0.7 + K.noise2(q.x * 160.0 + 1.0, k * 9.0) * 0.3
	var bulge := Vector3(d.x, 0.0, maxf(d.z, 0.2)).normalized() * (0.004 + 0.009 * lock) * sin(k * PI) * smoothstep(0.0, 0.3, k)
	var off := d * th * full + (hang + bulge) * full
	return [off, full]


# ---------------- the face: man_face.gd's (MF; Dec 13, the men's heads reworked onto one shared skull) ----------------
const FACE := {"eye": EYE, "eye_w": EYE_W, "lips": 0.0, "mouth_w": MOUTH_W, "jaw": 0.02}


# The head's surface (the skin) the way `d` points (from HEAD_C): MF's skull and face (a squared jaw, a soft U chin),
# with his own mouth on it.
static func _head_r(d: Vector3) -> Vector3:
	var p := MF.surface(d, FACE)
	# (the skin's lowest rows stop inside the figure's neck instead of running on down it)
	var nz := p.z + DC.z - M.neck_zc(p.y + DC.y)
	if p.y < -0.118 and Vector2(p.x, nz).length() < 0.071:
		p *= -0.118 / p.y
	if d.z > 0.0:
		p.z += _mouth_z(p) * smoothstep(0.25, 0.75, d.z)
	return p


# His mouth on MF's face, as a push forward (his own lips, seam, corners and smile; MF gives the nose, eyes and cheeks).
static func _mouth_z(p: Vector3) -> float:
	var x := p.x
	var y := p.y
	var ax := absf(x)
	var z := 0.0
	# the mouth: closed lips, the lower fuller; a seam where they meet
	var m := clampf(x / MOUTH_W, -1.3, 1.3)
	var ml := mline(x)
	var yu := lip_top(x)
	var hu := maxf((yu - ml) * 0.5, 0.0006)
	z += 0.0023 * exp(-pow((y - ml - hu) / (hu + 0.0016), 2.0)) * exp(-pow(m / 1.02, 8.0))       # upper lip
	var yl := lip_bot(x)
	var hl := maxf((ml - yl) * 0.5, 0.0006)
	z += 0.0033 * exp(-pow((y - ml + hl) / (hl + 0.0018), 2.0)) * exp(-pow(m / 0.98, 8.0))       # lower lip
	z -= 0.0009 * exp(-pow((y - ml) / 0.0009, 2.0)) * exp(-pow(m / 1.05, 8.0))                     # the seam
	var cy := mline(MOUTH_W)
	z -= 0.0013 * g2(ax - MOUTH_W - 0.0008, y - cy, 0.0042, 0.0042)                                # the corners
	z -= 0.0013 * g2(x, y - lip_bot(0.0) + 0.0055, 0.015, 0.0034)                                  # under the lip
	# the smile: both cheeks lifted a little by it
	z += 0.0026 * (g2(ax - 0.05, y + 0.034, 0.02, 0.017))
	return z




# ---------------- the hair ----------------

# The shell over the scalp: under the skin below HAIRLINE, crossing it just under that line, then standing off it: full
# and swept back over the top, brushed back at the sides, fullest over the back of the head. SHADER paints the skin
# above the line as hair, and the shell always as hair, so the hairline is the skin's paint wherever the shell dives.
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_r(d)
	var az := atan2(absf(p.x), p.z)
	var line := K.curve(HAIRLINE, az)
	var mm := smoothstep(line - 0.003, line + 0.0035, p.y)
	var side_v := 0.012 + 0.012 * smoothstep(line, line + 0.05, p.y)
	var top_v := 0.016 + 0.012 * smoothstep(-0.5, 0.75, d.z) + 0.006 * smoothstep(0.6, 0.95, d.y)
	top_v += 0.006 * exp(-pow((d.z - 0.45) / 0.3, 2.0)) * smoothstep(0.4, 0.8, d.y)
	var tw := maxf(smoothstep(0.35, 0.7, d.y), smoothstep(0.95, 0.55, az))
	var vol := lerpf(side_v, top_v, tw)
	# the back of the head: full (the hair brushed back over it lies thick there)
	vol += 0.007 * smoothstep(-0.2, -0.7, d.z) * smoothstep(-0.6, 0.1, d.y)
	# bushy: puffed out over and behind the ears, and in soft tufts everywhere (long along the sweep back, narrow
	# across it), their tips lifting a little off the head
	vol += 0.018 * exp(-pow((az - 1.9) / 0.55, 2.0)) * exp(-pow((d.y - 0.1) / 0.32, 2.0))
	var tuft := K.noise2(d.x * 9.0 + 20.0, d.z * 3.5 + d.y * 5.0 + 20.0) * 0.65 + K.noise2(d.x * 21.0 + 7.0, d.z * 8.0 + d.y * 11.0 + 7.0) * 0.35
	vol += 0.013 * (tuft - 0.4) * smoothstep(line + 0.01, line + 0.04, p.y)
	# swept back from the hairline: it lies close there and gathers its fullness over the next few centimetres (a
	# hairline, not the edge of a cap)
	var rise := lerpf(0.03, 0.045, smoothstep(0.9, 0.2, az))
	var ramp := smoothstep(line - 0.002, line + rise, p.y)
	vol = lerpf(vol, lerpf(0.0012, vol, ramp * ramp * (3.0 - 2.0 * ramp)), smoothstep(2.0, 1.6, az))
	return p + d * lerpf(-0.005, vol, mm)


# Where the hair ends going down the way `dir` (level) points: the hairline in front of the ears, HEM behind them.
static func _hem_y(az: float) -> float:
	var line := K.curve(HAIRLINE, az)
	if az <= HEM[0][0]:
		return line
	return minf(line, K.curve(HEM, az))


# The elevation (from DC) at which the skin reaches height y going up the way `dir` (level) points.
static func _elev_at(dir: Vector3, y: float) -> float:
	var lo := -PI * 0.5 + 0.05
	var hi := PI * 0.5
	for k in 26:
		var mid := (lo + hi) * 0.5
		if _head_r(dir * cos(mid) + Vector3.UP * sin(mid)).y < y:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_HAIR)
	var pts := PackedVector3Array()
	var lat := 27
	var lon := 88
	var rows := []
	for i in lat + 2:
		rows.append([])
	for j in lon:
		var ph := TAU * j / lon
		var az := minf(ph, TAU - ph)
		var dir := Vector3(sin(ph), 0, cos(ph))
		var hem := _hem_y(az)
		var hang := smoothstep(1.9, 2.3, az) * 0.35
		var e0 := _elev_at(dir, hem - 0.007 * (1.0 - hang))
		var col := []
		for i in lat + 1:
			var v := float(i) / lat
			var e := lerpf(e0, PI * 0.5, pow(v, 1.35))
			col.append(DC + _cap_r(dir * cos(e) + Vector3.UP * sin(e)))
		# the drape: walking down from the top, the hair never comes in under the fullest of the back of his head by
		# more than a gentle taper toward the nape (it hangs; it doesn't curl in round the skull)
		if hang > 0.0:
			var best := -INF
			var best_y := 0.0
			for i in range(lat, -1, -1):
				var p: Vector3 = col[i]
				var r := Vector2(p.x - DC.x, p.z - DC.z).dot(Vector2(dir.x, dir.z))
				if r > best:
					best = r
					best_y = p.y
				var want := best - 0.22 * (best_y - p.y)
				if r < want:
					var dr := (want - r) * hang
					col[i] = p + Vector3(dir.x, 0.0, dir.z) * dr
		# the hem: rolled under (a little thickness) where it hangs free, just inside the skin where it meets it
		var h0: Vector3 = col[0]
		var lip: Vector3
		if hang > 0.0:
			lip = h0.lerp(h0 - Vector3(dir.x, 0.0, dir.z) * 0.011 + Vector3(0, 0.005, 0), hang)
			lip = lip.lerp(DC + _head_r((h0 - DC).normalized()) * 0.97, 1.0 - hang)
		else:
			lip = DC + _head_r((h0 - DC).normalized()) * 0.97
		rows[0].append(lip)
		for i in lat + 1:
			rows[i + 1].append(col[i])
			pts.append(col[i])
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true)
	_cache["hair_pts"] = pts
	_cache["hair"] = b.commit()
	return _cache["hair"]


# ---------------- the ponytail (Dec 14) ----------------
# Gathered low at the back of his head (where the hair, swept back, lies over the occiput) in a leather tie, then hanging
# down behind his nape a hand's width, a little fuller just past the tie and combed in to a neat, trimmed point that ends
# above the fur roll round his collar. On the head bone, like the hair. Its path (model space, his middle): from inside
# the hair's shell out through the tie and down; the radii are a little wider than deep (a gathered tail is flattish).
const TAIL_PATH := [Vector3(0.0, 2.064, -0.140), Vector3(0.0, 2.048, -0.153), Vector3(0.0, 2.032, -0.160),
		Vector3(0.0, 2.012, -0.161), Vector3(0.0, 1.992, -0.156), Vector3(0.0, 1.972, -0.152), Vector3(0.0, 1.955, -0.150)]
# [t along the path, radius]: buried at its root, held in by the tie, full just below it, tapering to the trimmed tip
const TAIL_R := [[0.0, 0.0085], [0.12, 0.0112], [0.24, 0.0112], [0.36, 0.0158], [0.52, 0.0162], [0.72, 0.0128],
		[0.9, 0.0068], [1.0, 0.0016]]
const TIE_T := [0.1, 0.26]       # the tie's span along the path
const TAIL_WIDE := 1.14          # across (x) / the radius
const TAIL_DEEP := 0.86          # front to back / the radius


static func _tail_line() -> Array:
	return K.spline(TAIL_PATH, 20)


static func _tail_mesh() -> ArrayMesh:
	if _cache.has("tail"):
		return _cache["tail"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var line := _tail_line()
	var m := line.size()
	var sides := 12
	# the tail: strands combed straight down it, a few locks standing a hair proud so its outline isn't a tube
	b.paint(Color(1, 1, 1, 1), P_TAIL)
	b.group()
	b.sweep(line, Vector3.BACK, sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / (m - 1)
		var a := TAU * j / sides
		var r := K.curve(TAIL_R, t)
		var lock := 1.0 + 0.06 * sin(a * 4.0 + 1.3) * smoothstep(0.3, 0.45, t) * smoothstep(1.0, 0.8, t)
		return Vector2(cos(a) * TAIL_WIDE, sin(a) * TAIL_DEEP) * r * lock, true)
	# the tie: a band of soft leather wound round it, its edges rolled, a little proud of the hair it holds
	b.paint(Color(1, 1, 1, 1), P_TIE)
	var t0: float = TIE_T[0]
	var t1: float = TIE_T[1]
	var tie := []
	var k := 5
	for q in k + 1:
		var f := float(q) / k
		tie.append(_on_line(line, lerpf(t0, t1, f)))
	b.group()
	b.sweep(tie, Vector3.BACK, 12, func(i: int, j: int) -> Vector2:
		var f := float(i) / k
		var a := TAU * j / 12.0
		var r := K.curve(TAIL_R, lerpf(t0, t1, f)) + 0.0022 + 0.0012 * sin(PI * f) - 0.0009 * absf(sin(PI * f * 3.0))
		return Vector2(cos(a) * TAIL_WIDE, sin(a) * TAIL_DEEP) * r, true)
	_cache["tail"] = b.commit()
	return _cache["tail"]


# The point t (0..1) of the way along a polyline (by its length).
static func _on_line(line: Array, t: float) -> Vector3:
	var total := 0.0
	for i in range(1, line.size()):
		total += (line[i] as Vector3).distance_to(line[i - 1])
	var want := total * clampf(t, 0.0, 1.0)
	for i in range(1, line.size()):
		var seg := (line[i] as Vector3).distance_to(line[i - 1])
		if want <= seg or i == line.size() - 1:
			return (line[i - 1] as Vector3).lerp(line[i], clampf(want / maxf(seg, 1e-6), 0.0, 1.0))
		want -= seg
	return line[-1]


# A point on the beard's outer surface in front of (x, y) (from DC): the skin's direction found by turns (the height
# by the elevation, then the side by the azimuth).
static func _beard_pt(x: float, y: float) -> Vector3:
	var ph := atan2(x, 0.13)
	var e := 0.0
	var dir := Vector3.FORWARD
	for round_ in 4:
		var lo := -1.2
		var hi := 0.8
		for k in 26:
			e = (lo + hi) * 0.5
			dir = Vector3(sin(ph) * cos(e), sin(e), cos(ph) * cos(e))
			if _head_r(dir).y < y:
				lo = e
			else:
				hi = e
		for k in 12:
			dir = Vector3(sin(ph) * cos(e), sin(e), cos(ph) * cos(e))
			ph += (x - _head_r(dir).x) * 7.0
	dir = Vector3(sin(ph) * cos(e), sin(e), cos(ph) * cos(e))
	var q := _head_r(dir)
	var o: Array = beard_off(q, dir)
	return DC + q + (o[0] as Vector3)


# ---------------- the head: skin (the beard pushed out of it), ears, neck ----------------

static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_SKIN)
	# rows closest through the face (and closer still at the mouth, the eyes and the beard: the spade under the chin is
	# drawn long out of a few centimetres of skin), columns closest at the front
	var ths := _spread(62, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.4 * smoothstep(0.25, 0.5, th) * smoothstep(2.2, 1.9, th) + 2.4 * exp(-pow((th - 1.08) / 0.16, 2.0)) \
				+ 1.4 * exp(-pow((th - 1.62) / 0.12, 2.0)) + 2.6 * exp(-pow((th - 0.74) / 0.2, 2.0)))
	var phs := _spread(80, -PI, PI, func(ph: float) -> float:
		return 1.0 + 2.4 * exp(-pow(ph / 0.85, 2.0)) + 1.4 * exp(-pow(ph / 0.35, 2.0)))
	var rows := []
	var uvs := []
	var uv2s := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		var u := []
		var u2 := []
		for j in 80:
			var ph: float = phs[j]
			var d := Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))
			var q := _head_r(d)
			var p: Vector3 = DC + q + ((beard_off(q, d)[0] as Vector3) if q.y < 0.02 and q.z > -0.09 else Vector3.ZERO)
			row.append(p)
			pts.append(DC + q)
			# (the skin's own place before the beard pushed it, for SHADER's masks: UV = its x, y from DC, UV2 = its z, 2: ears and neck carry less than 1.5 there)
			u.append(Vector2(q.x, q.y))
			u2.append(Vector2(q.z, 2.0))
		rows.append(row)
		uvs.append(u)
		uv2s.append(u2)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, true, uvs, uv2s)
	_cache["skin_pts"] = pts
	for s: float in [-1.0, 1.0]:
		b.group()
		_ear(b, s)
	# the neck, down into the torso's sheath (M.NECK), skinned chest-to-head as the figure's neck is (COLOR.a 0.5: plain
	# skin in SHADER)
	b.group()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	M.neck(b, 2.04, 21, 48)
	_cache["skin"] = M.true_normals(b, b.commit())
	return _cache["skin"]


# An ear: turned out and a little forward, the top leaning back; a rolled rim, a soft bowl, a lobe (a touch bigger
# than a young man's).
static func _ear(b, s: float) -> void:
	var c := DC + EAR * Vector3(s, 1, 1)
	var out := Vector3(s, 0.0, 0.3).normalized()
	var up := Vector3(0.0, 1.0, -0.22).normalized()
	up = (up - out * up.dot(out)).normalized()
	var fwd := out.cross(up) * s
	b.blob(c, 9, 12, func(d: Vector3) -> Vector3:
		var u := d.x * s
		var v := d.y
		var w := d.z
		var lobe := lerpf(0.8, 1.0, smoothstep(-0.9, 0.1, v))
		var rr := v * v + w * w
		var bowl := 0.0058 * maxf(0.0, 1.0 - rr / 0.5) if u > 0.0 else 0.0
		var rim := 0.0013 * exp(-pow((rr - 0.75) / 0.12, 2.0)) if u > 0.0 else 0.0
		return out * (u * 0.012 - bowl + rim + 0.003) + up * (v * 0.0325) + fwd * (w * 0.0185 * lobe))


# ---------------- the material ----------------

static func material(palette := {}) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	return K.material("lantern_guide_head", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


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
	var consts := "const vec3 DC = %s;\nconst vec2 EYE = vec2(%.5f, %.5f);\nconst float EYE_W = %.5f;\nconst vec3 EAR = %s;\n" \
			% [_v3(DC), EYE.x, EYE.y, EYE_W, _v3(DC + EAR)]
	consts += "const float NOSE_Y = %.5f;\nconst float MOUTH_Y = %.5f;\nconst float MOUTH_W = %.5f;\nconst float CHIN_Y = %.5f;\nconst float GRIN = %.5f;\n" \
			% [NOSE_Y, MOUTH_Y, MOUTH_W, CHIN_Y, GRIN]
	consts += _table("HL", HAIRLINE)
	consts += HL_GLSL.replace("$HL_N", str(HAIRLINE.size()))
	var code := SHADER.replace("$CONSTS", consts)
	_cache["code"] = code
	return code


# The hairline's height at the angle az round the head: K.curve over HAIRLINE (cubic Hermite, each row's slope from its
# neighbours), the same smooth curve the hair shell's edge is built on (as glass_saint_head.gd's `hairline`).
const HL_GLSL := """
float hl_tab(float az) {
	if (az <= HL_A[0]) { return HL_Y[0]; }
	if (az >= HL_A[$HL_N - 1]) { return HL_Y[$HL_N - 1]; }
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
"""

const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 beard_col; uniform vec3 beard_dark_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 brows_col; uniform vec3 lashes_col; uniform vec3 lids_col;
uniform vec3 lips_col; uniform vec3 lips_low_col; uniform vec3 blush_col; uniform vec3 mouth_col; uniform vec3 frost_col;
uniform vec3 tie_col; uniform vec3 tie_dark_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying vec2 uv2v;

$CONSTS

vec3 unit(vec3 v, vec3 fb) { float l2 = dot(v, v); return l2 > 1e-20 ? v * inversesqrt(l2) : fb; }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

void vertex() {
	part = CUSTOM0.w;
	rp = CUSTOM0.xyz;
	vcol = COLOR;
	uv2v = UV2;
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
float soft_in(float d, float s) { float fw = max(fwidth(d), 1e-5) + s; return 1.0 - smoothstep(-fw, fw, d); }
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }

vec3 strand_dir(vec3 pos, vec3 n, float v) {
	vec3 dp1 = dFdx(pos);
	vec3 dp2 = dFdy(pos);
	vec3 t = cross(dp2, n) * dFdx(v) + cross(n, dp1) * dFdy(v);
	float l = length(t);
	return l > 1e-14 ? t / l : unit(cross(n, vec3(1.0, 0.0, 0.0)), vec3(0.0, 1.0, 0.0));
}

// Kajiya-Kay along the strands: a soft band of sheen across them
float kk(vec3 t, vec3 n, vec3 v, vec3 l, float shift, float ex) {
	vec3 ts = unit(t + n * shift, t);
	vec3 h = unit(l + v, n);
	float th = dot(ts, h);
	return pw(sqrt(max(1.0 - th * th, 0.0)), ex) * smoothstep(-0.1, 0.35, dot(n, l));
}

// frost: tiny ice crystals, each catching the light at its own angle (they wink as he turns)
float frost_glint(vec3 p, vec3 n, vec3 v, float scale) {
	vec3 cell = floor(p * scale);
	vec3 f = fract(p * scale) - 0.5;
	float h = h3(cell);
	vec3 axis = normalize(vec3(h3(cell + 3.1), h3(cell + 7.7), h3(cell + 1.3)) - 0.5);
	float facing = pw(clamp(abs(dot(reflect(-v, n), axis)), 0.0, 1.0), 24.0);
	float dot_ = 1.0 - smoothstep(0.08, 0.3, length(f));
	float far_ = 1.0 - smoothstep(0.4, 1.2, length(fwidth(p * scale)));
	return dot_ * step(0.55, h) * facing * far_;
}

// ---- the mouth (lantern_guide_head.gd's curves)
float mm(float x) { return clamp(x / MOUTH_W, -1.0, 1.0); }
float mline(float x) { float m = mm(x); return MOUTH_Y + 0.0009 * m * m + GRIN * pw(smoothstep(0.15, 1.0, abs(m)), 1.6) - 0.0004 * exp(-pw(x / 0.006, 2.0)); }
float lip_top(float x) {
	float m = mm(x);
	float bow = 0.0056 + 0.0008 * exp(-pw((abs(x) - 0.0056) / 0.0032, 2.0)) - 0.0007 * exp(-pw(x / 0.0022, 2.0));
	return mline(x) + bow * pw(max(1.0 - m * m, 0.0), 0.55);
}
float lip_bot(float x) { float m = mm(x); return mline(x) - 0.0078 * pw(max(1.0 - m * m, 0.0), 0.62); }

// ---- the beard's mask (lantern_guide_head.gd's beard_mask): x the soft edges (cheek line, sideburns), y the crisp ones
// (round the lips, under the jaw), both > 0 inside; q the skin's own place (before the beard pushed it) from DC
float neck_zc(float y) { return -0.006 + 0.012 * (y - 1.84) / 0.2; }
vec3 beard_mask(vec3 q) {
	float ax = abs(q.x);
	float y = q.y;
	float az = at2(ax, q.z);
	float cl = min(-0.05 + 0.078 * smoothstep(0.25, 1.2, az), -0.008) + 0.04 * smoothstep(1.0, 1.32, az);
	float sd_a = cl - y;
	float mr = min(ax / MOUTH_W, 1.3);
	float mtop = min(NOSE_Y - 0.0095, lip_top(q.x) + 0.0175 * (1.0 - 0.3 * mr * mr));
	float ex = ax / (MOUTH_W + 0.011);
	float ey = (y - MOUTH_Y + 0.004) / 0.056;
	float sd_b = min(mtop - y, (1.0 - sqrt(ex * ex + ey * ey)) * 0.035);
	float soft = max(sd_a, sd_b);
	soft = min(soft, (1.5 + 0.05 * smoothstep(0.01, -0.03, y) + 0.12 * smoothstep(-0.045, -0.095, y) - az) * 0.1);
	float dy = max(y - mline(q.x) - 0.0004, lip_bot(q.x) - y);
	float dl = max(dy, ax - MOUTH_W + 0.002);
	float margin = mix(0.0026, 0.0003, smoothstep(MOUTH_Y - 0.003, MOUTH_Y + 0.001, y));
	float nz = q.z + DC.z - neck_zc(q.y + DC.y);
	float dn = length(vec2(q.x, nz / 1.05)) - 0.074;
	return vec3(soft, min(dl - margin, dn - 0.014), mix(0.026, 0.005, smoothstep(-0.002, 0.004, sd_b - sd_a)));
}

vec3 skin_base(vec3 p) { return skin_col * (0.975 + 0.04 * n3(p * 140.0)); }

// ---- silver hair: swept back over the top, strands running front to back (and down the hang at the back). Soft
// streaks of smooth noise stretched along the strands (never hashed bands: those read as wood grain), faded to their
// average where they would shimmer.
vec3 silver(vec3 q, out float al, out float fine) {
	float yb = q.y + 0.06;
	float sa = at2(q.x, yb);
	al = at2(length(vec2(q.x, yb)), q.z);
	float x = sa + 0.02 * (n3(vec3(al * 5.0, sa * 2.0, 2.0)) - 0.5);
	float lockn = n3(vec3(x * 24.0, al * 1.6, 1.0));
	float st = n3(vec3(x * 240.0, al * 5.0, 4.0));
	float fi = n3(vec3(x * 620.0, al * 9.0, 7.0));
	float fw = fwidth(x * 240.0);
	st = mix(st, 0.5, smoothstep(0.3, 1.0, fw));
	fi = mix(fi, 0.5, smoothstep(0.12, 0.45, fw));
	fine = 0.5 * st + 0.3 * fi + 0.2 * lockn;
	return mix(hair_dark_col, hair_col, 0.48 + 0.52 * smoothstep(0.15, 0.85, 0.6 * st + 0.4 * fi)) * (0.86 + 0.18 * lockn);
}

// ---- the beard's colour: strands combed down toward its rounded end; the moustache's sweep out to each side
vec3 beard_hair(vec3 q, out float al, out float fine) {
	float ax = abs(q.x);
	float mo = smoothstep(MOUTH_Y - 0.006, MOUTH_Y + 0.0, q.y) * (1.0 - smoothstep(MOUTH_W + 0.012, MOUTH_W + 0.022, ax));
	float wid = max(0.028, 0.03 + (q.y + 0.165) * 0.75);
	float across = mix(q.x / wid, (q.y - MOUTH_Y) * 60.0 + ax * 8.0, mo);
	al = mix(q.y, ax, mo);
	float x = across + 0.015 * (n3(vec3(al * 50.0, across * 2.0, 3.0)) - 0.5);
	float lockn = n3(vec3(x * 6.0, al * 22.0, 1.0));
	float st = n3(vec3(x * 60.0, al * 80.0, 4.0));
	float fi = n3(vec3(x * 150.0, al * 140.0, 7.0));
	float fw = fwidth(x * 60.0);
	st = mix(st, 0.5, smoothstep(0.3, 1.0, fw));
	fi = mix(fi, 0.5, smoothstep(0.12, 0.45, fw));
	fine = 0.5 * st + 0.3 * fi + 0.2 * lockn;
	return mix(beard_dark_col, beard_col, 0.66 + 0.34 * smoothstep(0.15, 0.85, 0.6 * st + 0.4 * fi)) * (0.88 + 0.14 * lockn);
}
// ---- the eyes: smiling (the lower lid lifted); t -1 at the inner corner .. 1 the outer
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return 0.0088 * pw(k, 0.62) + 0.0006 * t - 0.0006; }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return -0.0034 * pw(k, 0.9) + 0.0016 * t + 0.001; }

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
		vec3 white = vec3(0.966, 0.981, 0.971) * (1.0 - 0.16 * smoothstep(0.4, 1.0, abs(t)));
		white = mix(white, white * vec3(0.7, 0.66, 0.66), smoothstep(-0.0065, 0.0, q.y - up));
		vec2 ic = vec2(0.0004 * side, 0.0009);
		vec2 iq = (q - ic) / vec2(0.0108, 0.0112);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		// pale ice blue: lighter round the pupil, a fine starburst, a dark blue rim
		vec3 iris = mix(eyes_col * 1.08, eyes_col * 0.68, smoothstep(-0.9, 0.9, iq.y) * 0.6);
		float streak = 0.5 + 0.5 * sin(ang * 33.0 + sin(ang * 5.0) * 2.0);
		iris *= 0.82 + 0.3 * streak * smoothstep(0.3, 0.85, r);
		iris = mix(iris, vec3(0.88, 0.95, 1.0), (1.0 - smoothstep(0.3, 0.56, r)) * 0.35);
		iris = mix(iris, eyes_ring_col, smoothstep(0.8, 0.98, r));
		iris = mix(iris, vec3(0.02, 0.025, 0.035), 1.0 - smoothstep(0.27, 0.32, r));
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		vec2 g1 = ic + vec2(-0.0032 * side, 0.0035);
		vec2 g2 = ic + vec2(0.0029 * side, -0.003);
		float glint = inside(length(q - g1) - 0.002);
		glint = max(glint, inside(length(q - g2) - 0.0009) * 0.75);
		col = mix(col, vec3(1.0), glint * in_iris);
		wet = 1.0;
		cov = inside(din);
	}
	float lw = mix(0.0013, 0.0021, smoothstep(-0.5, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.97, W * 1.05, abs(q.x)));
	float low_line = band(q.y - lo + 0.0003, 0.0004) * smoothstep(-0.6, 0.3, t) * (1.0 - smoothstep(W * 0.9, W, abs(q.x))) * 0.45;
	float crease = band(q.y - up - 0.0038 + 0.0014 * t * t, 0.0005) * (1.0 - smoothstep(0.5, 0.95, abs(t + 0.05))) * 0.4;
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	col = mix(col, lashes_col * 1.5 + 0.05, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	col = mix(col, skin_col * vec3(0.66, 0.56, 0.54), crease * (1.0 - cov));
	cov = max(cov, crease);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, vec3 nv, vec3 vv, inout float rough, inout float spec, inout vec3 emit) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	// gentle contour: the sides of the face and the temples turn a little away
	c *= 1.0 - 0.035 * smoothstep(0.08, 0.115, ax) * smoothstep(0.02, -0.08, f.y);
	c *= 1.0 - 0.05 * smoothstep(0.078, 0.104, ax) * smoothstep(0.02, 0.06, f.y);
	vec3 glow = c * vec3(1.06, 1.05, 1.04);
	c = mix(c, glow, exp(-pw(f.x / 0.034, 2.0) - pw((f.y - 0.058) / 0.022, 2.0)) * 0.4);
	c = mix(c, glow, exp(-pw(f.x / 0.005, 2.0) - pw((f.y + 0.008) / 0.026, 2.0)) * 0.5);
	float cb = f.y + 0.008 - 0.22 * (ax - 0.062);
	c = mix(c, glow * 1.02, exp(-pw((ax - 0.07) / 0.024, 2.0) - pw(cb / 0.0085, 2.0)) * 0.5);
	c *= 1.0 - 0.04 * exp(-pw((ax - 0.074) / 0.022, 2.0) - pw((cb + 0.02) / 0.01, 2.0));
	// a life out of doors: ruddy apple cheeks, a ruddy nose, faint weathering (a few soft freckles of age)
	float bl = exp(-pw((ax - 0.054) / 0.024, 2.0) - pw((f.y + 0.02) / 0.02, 2.0));
	c = mix(c, blush_col, bl * 0.08);
	c = mix(c, blush_col, exp(-pw(f.x / 0.012, 2.0) - pw((f.y - NOSE_Y - 0.003) / 0.01, 2.0)) * 0.16);
	float spots = smoothstep(0.7, 0.85, n3(p * 260.0)) * smoothstep(0.02, 0.06, f.y + 0.02 * ax);
	c = mix(c, c * vec3(0.9, 0.82, 0.76), spots * 0.35);
	// his years: four deep lines across the forehead (wavering), a crease between the brows
	for (int k = 0; k < 4; k++) {
		float yk = 0.04 + 0.0098 * float(k) + 0.0032 * pw(f.x / 0.04, 2.0) + 0.0012 * sin(f.x * 90.0 + float(k) * 2.1);
		float wk = (1.0 - smoothstep(0.03, 0.062 - 0.007 * float(k), ax)) * (0.55 + 0.45 * n3(vec3(f.x * 120.0, float(k), 2.0)));
		c *= 1.0 - 0.11 * exp(-pw((f.y - yk) / 0.0012, 2.0)) * wk;
		c = mix(c, c * 1.04, exp(-pw((f.y - yk - 0.0024) / 0.0016, 2.0)) * wk);
	}
	c *= 1.0 - 0.08 * exp(-pw((ax - 0.0042) / 0.0013, 2.0) - pw((f.y - 0.027) / 0.008, 2.0));
	// the nose: a shade under its tip, the nostrils, the soft creases round its wings
	c *= 1.0 - 0.06 * exp(-pw(f.x / 0.0095, 2.0) - pw((f.y - NOSE_Y + 0.0104) / 0.0026, 2.0));
	c = mix(c, c * vec3(1.18, 1.06, 1.0), exp(-pw(f.x / 0.009, 2.0) - pw((f.y - NOSE_Y + 0.0055) / 0.0045, 2.0)) * 0.5);
	vec2 nq = vec2(ax, f.y) - vec2(0.0085, NOSE_Y - 0.0074);
	nq = vec2(nq.x * 0.94 + nq.y * 0.34, -nq.x * 0.34 + nq.y * 0.94);
	float nd = length(nq / vec2(0.0037, 0.0016)) - 1.0;
	c = mix(c, c * vec3(0.55, 0.43, 0.42), inside(nd) * 0.5);
	c *= 1.0 - 0.14 * exp(-pw(max(nd, 0.0) / 0.5, 2.0)) * (1.0 - inside(nd));
	float wing = length((vec2(ax, f.y) - vec2(0.0138, NOSE_Y - 0.003)) / vec2(0.0068, 0.006));
	c *= 1.0 - 0.12 * exp(-pw((wing - 1.05) / 0.16, 2.0)) * smoothstep(0.015, 0.019, ax) * smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.004, f.y);
	// the lids
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float ly = q.y - lid_up(lt);
	float shadow = smoothstep(0.008, 0.0, ly) * step(0.0, ly) * smoothstep(1.25, 0.6, abs(q.x / EYE_W - 0.1));
	c = mix(c, lids_col, shadow * 0.4);
	c *= 1.0 - 0.08 * exp(-pw((ax - EYE.x + 0.017) / 0.007, 2.0) - pw((f.y - EYE.y - 0.004) / 0.007, 2.0));
	// the crinkles at the eyes' outer corners (four fine lines fanning out: a smiler's), the soft fold under each eye
	vec2 o = vec2(EYE_W + 0.0026, 0.0014);
	float crk = 0.0;
	crk = max(crk, exp(-pw(seg_d(q, o + vec2(0.0006, 0.0014), o + vec2(0.0082, 0.0042)) / 0.0006, 2.0)) * 0.7);
	crk = max(crk, exp(-pw(seg_d(q, o + vec2(0.0009, -0.0002), o + vec2(0.0098, -0.0006)) / 0.00065, 2.0)));
	crk = max(crk, exp(-pw(seg_d(q, o + vec2(0.0004, -0.002), o + vec2(0.0082, -0.0052)) / 0.0006, 2.0)) * 0.8);
	crk = max(crk, exp(-pw(seg_d(q, o + vec2(-0.001, -0.0036), o + vec2(0.0056, -0.0086)) / 0.0006, 2.0)) * 0.55);
	c = mix(c, c * vec3(0.8, 0.72, 0.7), crk * 0.6);
	float under = band(q.y - (lid_lo(lt) - 0.0048 + 0.0018 * lt * lt), 0.00045) * smoothstep(-0.7, -0.2, lt) * (1.0 - smoothstep(0.75, 1.05, lt));
	c = mix(c, c * vec3(0.78, 0.7, 0.68), under * 0.6);
	float bag = band(q.y - (lid_lo(lt) - 0.0098 + 0.0026 * lt * lt), 0.0006) * smoothstep(-0.6, -0.1, lt) * (1.0 - smoothstep(0.55, 0.95, lt));
	c = mix(c, c * vec3(0.86, 0.8, 0.78), bag * 0.4);
	// brows: big, bushy and white, low over the eye, their outer ends sticking out and up in tufts
	vec2 bq = vec2(ax - EYE.x + 0.0015, f.y - EYE.y - 0.0222);
	float bt = bq.x / 0.032;
	float arch = 0.0014 * exp(-pw((bt - 0.3) / 0.7, 2.0)) + 0.0044 * smoothstep(0.55, 1.25, bt) + 0.0004 * bt;
	float by = bq.y - arch;
	float bw = mix(0.0092, 0.0056, smoothstep(-0.1, 1.2, bt)) * (0.75 + 0.25 * smoothstep(-1.1, -0.55, bt));
	float ang = mix(1.2, 0.25, smoothstep(-0.95, 0.9, bt));
	vec2 hd2 = vec2(cos(ang), sin(ang));
	float across = dot(vec2(bq.x, by), vec2(-hd2.y, hd2.x));
	float alongb = dot(vec2(bq.x, by), hd2);
	float hs = across * 4600.0 + 2.6 * n3(vec3(alongb * 900.0, across * 300.0, 4.0));
	float hairs = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(hs)) * (0.55 + 0.45 * n3(vec3(alongb * 1500.0, floor(hs / 6.2832), 7.0)));
	float far_b = smoothstep(0.6, 2.0, fwidth(hs));
	hairs = mix(hairs, 0.55, far_b);
	float edge = abs(by) / bw + 0.7 * (hairs - 0.5) * (1.0 - far_b);
	float brow = (1.0 - smoothstep(0.62, 1.1, edge)) * smoothstep(-1.12, -0.78, bt + 0.12 * (hairs - 0.5)) * (1.0 - smoothstep(1.18, 1.42, bt + 0.22 * (hairs - 0.5)));
	brow *= (0.72 + 0.28 * hairs) * mix(0.82, 1.0, smoothstep(-1.0, -0.4, bt));
	vec3 bc = mix(brows_col * 0.82, brows_col, hairs);
	// the brows' own shade under them (they stand off the skin)
	c *= 1.0 - 0.16 * (1.0 - smoothstep(0.5, 1.5, abs(by + bw * 0.95) / bw)) * smoothstep(-1.0, -0.7, bt) * (1.0 - smoothstep(1.1, 1.35, bt));
	c = mix(c, bc, clamp(brow, 0.0, 1.0) * 0.97);
	// the eyes
	float wet;
	vec4 e = eye(q, side, wet);
	c = mix(c, e.rgb, e.a);
	if (e.a > 0.5 && wet > 0.5) { rough = 0.18; spec = 0.3; }
	// the mouth: closed, the lips meeting along mline
	float ml = mline(f.x);
	float yu = lip_top(f.x);
	float yl = lip_bot(f.x);
	float am = abs(f.x / MOUTH_W);
	float in_m = 1.0 - smoothstep(0.96, 1.04, am);
	float up_l = soft_in(f.y - yu, 0.0003) * inside(ml - f.y) * in_m;
	float lo_l = soft_in(yl - f.y, 0.0005) * inside(f.y - ml) * in_m;
	vec3 lu = lips_col * (0.88 + 0.1 * smoothstep(ml, yu, f.y));
	c = mix(c, lu, up_l * 0.85);
	vec3 ll = mix(lips_low_col, lips_col, smoothstep(ml - 0.002, ml, f.y) * 0.5);
	ll = mix(ll, ll * 1.15, exp(-pw((f.x + 0.002) / 0.009, 2.0) - pw((f.y - (ml + yl) * 0.5 + 0.0006) / 0.0018, 2.0)) * 0.5);
	c = mix(c, ll, lo_l * 0.85);
	if (lo_l > 0.4 || up_l > 0.4) { rough = 0.36; spec = 0.42; }
	c = mix(c, mouth_col, band(f.y - ml, 0.00032 + 0.0002 * am) * in_m * (0.55 + 0.3 * am));
	float cy = mline(MOUTH_W);
	vec2 cq = vec2(ax - MOUTH_W - 0.0002, f.y - cy);
	c = mix(c, mouth_col, exp(-pw(cq.x / 0.0014, 2.0) - pw(cq.y / 0.0011, 2.0)) * 0.5);
	c *= 1.0 - 0.08 * exp(-pw(f.x / 0.014, 2.0) - pw((f.y - lip_bot(0.0) + 0.0035) / 0.0025, 2.0));
	spec = mix(spec, 0.5, exp(-pw((ax - 0.068) / 0.02, 2.0) - pw((f.y + 0.004) / 0.012, 2.0)) * 0.4);
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.52;
	float spec = 0.42;
	vec3 emit = vec3(0.0);
	vec3 back = skin_col * vec3(0.9, 0.42, 0.3) * 0.28;
	float rim = 0.2;
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	NORMAL = nv;
	vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
	vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
	float fuzz = pw(1.0 - clamp(dot(nv, vv), 0.0, 1.0), 2.5);
	vec3 q = rp - DC;
	bool neck = vcol.a < 0.75;
	float hair_a = 0.0;
	vec3 hair_c = vec3(0.0);
	float shine = 0.0;
	float edge_k = 1.0;     // (the beard's thin edge: no bright outline round it)
	if (part < 0.5) {
		// the skin's own place (the face's grid carries it from before the beard pushed it out: UV and UV2.x)
		vec3 sp = uv2v.y > 1.5 ? DC + vec3(UV, uv2v.x) : rp;
		q = sp - DC;
		c = skin_base(sp);
		if (!neck && q.y > -0.18 && q.z > 0.02 && abs(q.x) < 0.14) {
			c = face(c, sp, nv, vv, rough, spec, emit);
		}
		vec3 eq = vec3(abs(sp.x), sp.y, sp.z) - EAR;
		if (abs(sp.x) > 0.09) {
			float ear = exp(-dot(eq.yz / vec2(0.036, 0.024), eq.yz / vec2(0.036, 0.024)));
			c = mix(c, blush_col, ear * 0.24);
			c *= 1.0 - 0.2 * exp(-dot(eq.yz / vec2(0.014, 0.009), eq.yz / vec2(0.014, 0.009))) * smoothstep(0.11, 0.116, abs(sp.x));
		}
		if (!neck && uv2v.y > 1.5 && q.y < 0.03 && q.z > -0.09) {
			// the beard: the skin itself pushed out, its hair growing in as stubble getting denser over the top
			// centimetre or so (a softly wandering edge), crisp only round the lips and under the jaw
			vec3 bm = beard_mask(q);
			float fw = clamp(bm.z * 0.5, 0.0035, 0.013);     // (the cheeks over about 1.3 cm, the moustache crisper)
			float wander = 0.008 * (n3(sp * 70.0) - 0.5) + 0.003 * (n3(sp * 300.0) - 0.5);
			float dens = smoothstep(0.0, fw, bm.x + wander * fw / 0.013) * smoothstep(-0.0004, 0.0008, bm.y);
			if (dens > 0.0) {
				float al;
				float fine;
				vec3 bc = beard_hair(q, al, fine);
				// single hairs: dark short stubble at first, longer silver ones as it thickens
				float sn = n3(sp * vec3(2600.0, 1500.0, 2600.0));
				float speck = smoothstep(1.0 - dens - 0.1, 1.0 - dens + 0.1, sn);
				speck = mix(speck, dens, smoothstep(0.4, 1.2, length(fwidth(sp)) * 2600.0));
				bc = mix(beard_dark_col * 1.1, bc, smoothstep(0.25, 0.9, dens));
				c = mix(c, c * vec3(0.93, 0.92, 0.93), smoothstep(0.0, 0.5, dens));
				float ax = abs(q.x);
				// the moustache's lower edge, hanging over his mouth: its underside in shade (no bright line on the lips)
				float mo_e = smoothstep(-0.0015, 0.0005, q.y - mline(q.x)) * (1.0 - smoothstep(0.0, 0.011, q.y - mline(q.x))) * (1.0 - smoothstep(MOUTH_W + 0.006, MOUTH_W + 0.02, ax));
				bc *= 1.0 - 0.55 * mo_e * mo_e;
				// its locks: parted by darker gaps running down, the hanging ends uneven
				float locks = n3(vec3(q.x * 520.0, q.y * 70.0, 3.0)) * 0.7 + n3(vec3(q.x * 1300.0, q.y * 140.0, 9.0)) * 0.3;
				bc *= 1.0 - 0.45 * mo_e * (1.0 - smoothstep(0.3, 0.65, locks));
				// the hollows between the clumps, and the spade's underside toward his neck, a little darker
				bc *= 0.9 + 0.1 * smoothstep(0.3, 0.7, fine);
				bc *= mix(0.92, 1.0, smoothstep(0.06, 0.12, q.z)) * (1.0 + 0.4 * smoothstep(-0.06, -0.12, q.y));
				hair_c = bc;
				hair_a = speck * (0.55 + 0.45 * dens);
				edge_k = dens * dens;
				vec3 tn = strand_dir(VERTEX, nv, al);
				shine = (kk(tn, nv, vv, lv, -0.05, 70.0) * 0.7 + kk(tn, nv, vv, lv, 0.08, 14.0) * 0.3) * (0.7 + 0.5 * fine) * dens * (1.0 - 0.7 * mo_e);
			}
		}
		if (!neck) {
			// the hair on the scalp above the line (the shell over it is hair all through), down into the sideburns
			float az = at2(abs(q.x), q.z);
			float dl = q.y - hl_tab(az) + 0.0008 * (n3(sp * 2600.0) - 0.5);
			float hl = smoothstep(-0.0012, 0.0012, dl);
			if (hl > 0.0 && q.y > -0.15) {
				float al;
				float fine;
				vec3 sc = silver(q, al, fine);
				float sa = hl * mix(0.55 + 0.45 * n3(sp * 1800.0), 1.0, smoothstep(0.0, 0.006, dl));
				hair_c = mix(hair_c, sc, sa);
				hair_a = max(hair_a, sa);
				edge_k = max(edge_k, sa);
			}
		}
	} else if (part < 1.5) {
		float al;
		float fine;
		hair_c = silver(q, al, fine);
		hair_a = 1.0;
		vec3 tn = strand_dir(VERTEX, nv, al);
		shine = (kk(tn, nv, vv, lv, -0.05, 90.0) * 0.7 + kk(tn, nv, vv, lv, 0.08, 16.0) * 0.3) * (0.7 + 0.5 * fine);
		// the hollows between the tufts
		hair_c *= 0.88 + 0.14 * smoothstep(0.25, 0.75, fine);
	} else if (part < 3.5) {
		// the ponytail: combed smooth, strands running straight down it (lines of the same x, fanning in a touch toward
		// its point), the same silver as his hair; a little darker toward its middle and right under the tie
		float al = q.y;
		float x = q.x / (0.4 + 0.6 * smoothstep(-0.14, -0.06, q.y)) + 0.003 * (n3(vec3(q.y * 40.0, q.z * 60.0, 5.0)) - 0.5);
		float lockn = n3(vec3(x * 90.0, q.z * 90.0, al * 4.0));
		float st = n3(vec3(x * 900.0, q.z * 500.0, al * 12.0));
		float fi = n3(vec3(x * 2200.0, q.z * 1200.0, al * 25.0));
		float fw = fwidth(x * 900.0);
		st = mix(st, 0.5, smoothstep(0.3, 1.0, fw));
		fi = mix(fi, 0.5, smoothstep(0.12, 0.45, fw));
		float fine = 0.5 * st + 0.3 * fi + 0.2 * lockn;
		hair_c = mix(hair_dark_col, hair_col, 0.5 + 0.5 * smoothstep(0.15, 0.85, 0.6 * st + 0.4 * fi)) * (0.88 + 0.14 * lockn);
		hair_c *= 0.86 + 0.14 * smoothstep(-0.05, -0.075, q.y);
		hair_a = 1.0;
		vec3 tn = strand_dir(VERTEX, nv, al);
		shine = (kk(tn, nv, vv, lv, -0.05, 90.0) * 0.7 + kk(tn, nv, vv, lv, 0.08, 16.0) * 0.3) * (0.7 + 0.5 * fine);
	} else {
		// the leather tie: soft, a little worn, a darker groove where each turn of the thong lies over the last
		float turns = fract(UV.y * 3.0 + UV.x * 0.5);
		c = mix(tie_col, tie_dark_col, smoothstep(0.75, 0.98, turns) * 0.7) * (0.9 + 0.15 * n3(rp * 900.0));
		rough = 0.62;
		spec = 0.3;
		back = vec3(0.0);
		rim = 0.1;
	}
	if (hair_a > 0.0) {
		vec3 hc = hair_c + hair_light_col * (shine * 0.22 + fuzz * 0.1 * edge_k);
		c = mix(c, min(hc, vec3(0.95)), hair_a);
		rough = mix(rough, 0.55, hair_a);
		spec = mix(spec, 0.2, hair_a);
		rim = mix(rim, 0.4 * edge_k, hair_a);
		back = mix(back, hair_col * 0.3, hair_a);
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	EMISSION = pow(clamp(emit, 0.0, 1.0), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
