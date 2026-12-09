# The Trickster: a demon STARTER set (Dec 8 night; on demon_body.gd, so every piece goes with any other starter set's).
# A grinning prankster with a jester's flair: a half mask over the eyes, one side violet and one gold, edged in gold
# and swept up to points at the temples; short glossy plum-black hair with a curl over the brow; a patchwork vest of
# diamonds (the shader's paint) piped in gold, gold cord at its hem and armholes, two little gold bells at its front
# points; baggy striped violet pantaloons gathered at the ankles, a bright marigold sash knotted at the hip, teal
# slippers with long curled toes and gold bells on the tips; rose-red skin; plum wings.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const DB = preload("res://scripts/tall/starter/demon_body.gd")

const NAME := "DemonTrickster"
const LABEL := "Trickster"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const OUTFIT := 3
const PALETTE := {
	"skin": "#c8384e",
	"hair": "#3a1a4a", "hair_dark": "#120818", "hair_light": "#a070c0",
	"eye": "#ffd21c", "brow": "#24081a",
	"patch_a": "#7a3aa8", "patch_b": "#f0b42a", "patch_c": "#22a69a", "patch_d": "#d8304a", "trim": "#f0c24a",
}
const GOLD := Color("#f0c24a")
const PANTS := Color("#6a2a8e")
const SASH := Color("#ffa41c")
const SLIPPER := Color("#1c9a8c")

static var _cache := {}


static func mat(skin_hex: String, opts := {}) -> ShaderMaterial:
	return DB.material(PALETTE, skin_hex, OUTFIT, opts)


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	match slot:
		"head":
			K.put(sk, "DTrickster_Head", _head_mesh(), mat(skin_hex))
			K.put(sk, "DTrickster_Neck", DB.neck_mesh(), mat(skin_hex, {"no_shadows": true}))
		"upper":
			K.put(sk, "DTrickster_Body", DB.upper_body_mesh(), mat(skin_hex))
			K.put(sk, "DTrickster_Trim", _trim_mesh(), mat(skin_hex))
		"lower":
			K.put(sk, "DTrickster_Legs", _legs_mesh(), mat(skin_hex))


static func hull() -> PackedVector3Array:
	return DB.skull_hull()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return DB.wings(Color("#5a1a4a"), Color("#1a0616"), Color("#360c2c"), Color("#ff3aa0"))


# ---------------- the head: short hair with a curl, the half mask ----------------

static func _line(ph: float) -> float:
	var a := absf(ph)
	# a swept fringe high on his left, lower across to his right; over the ears' roots; short at the nape
	var base := K.curve([[0.0, 0.07], [0.5, 0.068], [0.95, 0.045], [1.35, 0.02], [1.7, 0.006], [2.3, -0.02], [PI, -0.04]], a)
	return base - 0.012 * smoothstep(0.3, -0.6, ph) * smoothstep(-1.4, -0.6, ph)


static func _vol(d: Vector3) -> float:
	var top := smoothstep(-0.2, 0.8, d.y)
	var sweep := 0.006 * smoothstep(-0.2, 0.6, d.z) * smoothstep(0.0, 0.6, d.y)
	return 0.008 + 0.006 * top + sweep


static func _head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	DB.head(b, true)
	b.group()
	b.paint(Color(1, 1, 1, 1), DB.P_HAIR)
	DB.hair_shell(b, _line, _vol, 16, 72, 0.005)
	# the curl: out of the fringe on his right, over the brow, curling round
	var pts := []
	for k in 14:
		var t := float(k) / 13.0
		var ang := t * PI * 1.7
		var r := 0.016 * (1.0 - 0.45 * t)
		pts.append(DB.HEAD_C + Vector3(-0.022 + r * sin(ang) * 0.6 - 0.008 * t, 0.07 - 0.03 * t + r * cos(ang) - r, 0.13 + 0.012 * t + r * sin(ang) * 0.4))
	var path := K.spline(pts, 30)
	b.group()
	b.paint(Color(1, 1, 1, 1), DB.P_HAIR)
	var base: int = b.v.size()
	b.round_tube(path, Vector3.RIGHT, 8, func(u: float) -> float: return 0.0085 * (1.0 - 0.8 * u) + 0.0012, true)
	for k in range(base, b.v.size()):
		b.uv2[k] = Vector2(0.3 + 0.7 * b.uv[k].y, b.uv[k].x * 0.05)
	_mask(b)
	_cache["head"] = b.commit()
	return _cache["head"]


# The half mask: a band round each eye (a hole for the eye), meeting over the bridge of the nose, swept up and out to a
# point at each temple; it lies 3.5 mm off the face, its edges tucked back to the skin (UV.y 0..1 across: the shader's
# gold trim at both edges).
static func _mask(b) -> void:
	for s: float in [-1.0, 1.0]:
		var cx := DB.EYE.x * s
		var cy := DB.EYE.y
		var n_a := 44
		var ts := [-0.12, 0.0, 0.25, 0.5, 0.75, 1.0, 1.12]
		var rows := []
		for t: float in ts:
			var row := []
			for k in n_a + 1:
				var th := TAU * k / n_a
				var dx := cos(th)
				var dy := sin(th)
				# (toward his nose: dx * s < 0)
				var inner := Vector2(0.0275, 0.0235)
				var ri := 1.0 / sqrt(pow(dx / inner.x, 2.0) + pow(dy / inner.y, 2.0))
				var ro: float
				var to_nose := -dx * s
				if to_nose > 0.0:
					# reaches the middle line exactly (the two halves meet there), a little lower than the eye
					ro = minf(absf(cx) / maxf(to_nose, 0.05), 0.07)
				else:
					var up_out := maxf(-to_nose, 0.0) * maxf(dy, 0.0)
					ro = 0.038 + 0.032 * pow(up_out * 1.6, 2.2)
				ro = maxf(ro, ri + 0.008)
				if dy < -0.2 and to_nose <= 0.0:
					ro = minf(ro, ri + 0.018)
				if dy > 0.3:
					ro = minf(ro, ri + 0.022 + 0.04 * pow(maxf(-to_nose, 0.0), 2.0))
				var tt := clampf(t, 0.0, 1.0)
				var r := lerpf(ri, ro, tt)
				var qx := cx + dx * r
				if to_nose > 0.0 and tt >= 1.0:
					qx = 0.0
				var qy := cy + dy * r
				var sp := DB.surface_at(qx, qy)
				var nrm := (sp - DB.HEAD_C).normalized()
				nrm = (nrm + Vector3(0, 0, 0.6)).normalized()
				var off := 0.0035 if t >= 0.0 and t <= 1.0 else 0.0
				row.append(sp + nrm * off)
			rows.append(row)
		b.group()
		b.paint(Color(1, 1, 1, 1), DB.P_MASK)
		var base: int = b.v.size()
		DB.grid_fixed(b, rows, func(p: Vector3) -> Vector3: return (p - DB.HEAD_C).normalized() + Vector3(0, 0, 0.5), false)
		for i in rows.size():
			for k in n_a + 1:
				b.uv[base + i * (n_a + 1) + k] = Vector2(float(k) / n_a, clampf(float(ts[i]), 0.0, 1.0))


# ---------------- the upper: gold cord at the vest's hem and armholes, two bells ----------------

const HEM_Y := 1.298

static func _trim_mesh() -> ArrayMesh:
	if _cache.has("trim"):
		return _cache["trim"]
	var b := K.Bag.new()
	b.use(M.rule())
	# the hem (the vest's front is open in a narrow V there: the cord stops either side of it)
	for s: float in [1.0, -1.0]:
		var pts := []
		for k in 25:
			var t := float(k) / 24.0
			var a := PI * 0.5 - s * lerpf(0.09, PI, t)
			pts.append(DB.tp(HEM_Y, a, 0.004))
		DB.rope(b, pts, 0.0045, GOLD, 40, 6)
		var bell := DB.tp(HEM_Y - 0.004, PI * 0.5 - s * 0.09, 0.008)
		_bell(b, bell + Vector3(0, -0.016, 0.004), 0.011)
	# the armholes: a ring of cord round each shoulder where the vest stops
	for side: float in [-1.0, 1.0]:
		var ring := []
		for j in 29:
			ring.append(DB.ap(side, 0.29, TAU * j / 28.0, 0.004))
		DB.rope(b, ring, 0.0042, GOLD, 36, 6)
	_cache["trim"] = b.commit()
	return _cache["trim"]


# A little gold jingle bell: a ball with a slot, a loop on top.
static func _bell(b, c: Vector3, r: float) -> void:
	b.group()
	b.paint(Color(GOLD.r, GOLD.g, GOLD.b, 1), DB.P_METAL)
	DB.blob_fixed(b, c, 6, 10, func(d: Vector3) -> Vector3:
		var q := d * r
		if absf(d.y + 0.25) < 0.12 and d.z > 0.0:
			q *= 0.86
		return q)
	DB.torus(b, c + Vector3(0, r * 1.05, 0), Vector3(1, 0, 0), r * 0.35, r * 0.12, GOLD, DB.P_METAL, 8)


# ---------------- the lower: pantaloons, the sash, curled slippers ----------------

static func _leg_rule(side: float) -> Callable:
	return func(p: Vector3) -> Dictionary:
		var c := M.leg_center(side, clampf(p.y, M.LEG_BOT, M.LEG_TOP))
		return M.body_weights(c + (p - c) * 0.35)


static func _legs_mesh() -> ArrayMesh:
	if _cache.has("legs"):
		return _cache["legs"]
	var b := K.Bag.new()
	DB.legs(b, PANTS, DB.P_CLOTH, 0.5, 0.15)
	# baggy pantaloons: over the hips and down each leg, billowing round the knee and calf, gathered into a cuff at the
	# ankle (the figure's space, bulked); stripes running down them
	b.use(M.rule())
	b.group()
	b.paint(Color(PANTS.r, PANTS.g, PANTS.b, 0.5), DB.P_CLOTH)
	M.torso(b, 48, 0.0, 0.024, M.CROTCH_Y, DB.WAIST_HI + 0.01, true)
	for side: float in [-1.0, 1.0]:
		b.use(_leg_rule(side))
		var rings := []
		var n := 20
		var nr := 18
		for i in nr + 1:
			var t := float(i) / nr
			var y := lerpf(1.14, 0.2, t)
			var bil := 0.026 + 0.05 * pow(sin(PI * clampf((1.14 - y) / 0.9, 0.0, 1.0)), 0.7) * smoothstep(0.2, 0.32, y)
			var ring := []
			for j in n:
				var a := TAU * j / n
				var fold := 0.006 * sin(a * 5.0 + y * 20.0) * smoothstep(1.0, 0.6, y)
				ring.append(M.leg_point(side, y, a, bil + fold - 0.012 * smoothstep(0.3, 0.2, y)))
			rings.append(ring)
		b.group()
		b.paint(Color(PANTS.r, PANTS.g, PANTS.b, 0.5), DB.P_CLOTH)
		b.tube(rings, false)
		# the ankle cuff: a gold band
		var cuff := []
		for k in 4:
			var y := lerpf(0.215, 0.17, float(k) / 3.0)
			var ring := []
			for j in 20:
				ring.append(M.leg_point(side, y, TAU * j / 20.0, 0.016 + 0.004 * sin(PI * float(k) / 3.0)))
			cuff.append(ring)
		b.group()
		b.paint(Color(GOLD.r, GOLD.g, GOLD.b, 0.75), DB.P_CLOTH)
		b.tube(cuff, false)
	b.use(M.rule())
	var nb: int = b.v.size()
	DB.tail(b)
	for side: float in [-1.0, 1.0]:
		_slipper(b, side)
	# the sash: a wide bright band, knotted at his left hip, two tails hanging
	b.use(M.rule())
	b.group()
	b.paint(Color(SASH.r, SASH.g, SASH.b, 1.0), DB.P_CLOTH)
	DB.torso_band(b, func(a: float) -> float: return 1.205 + 0.008 * sin(a), func(a: float) -> float: return 1.29 + 0.008 * sin(a),
			DB.WAIST_D + 0.03, 5, 48, 0.005)
	var kc := DB.tp(1.245, 0.45, DB.WAIST_D + 0.045)
	b.group()
	b.paint(Color(SASH.r, SASH.g, SASH.b, 1.0), DB.P_CLOTH)
	DB.blob_fixed(b, kc, 6, 10, func(d: Vector3) -> Vector3: return d * Vector3(0.024, 0.021, 0.018))
	b.use(func(p: Vector3) -> Dictionary: return DB.skirt_weights(p, 0.45, 0.08))
	for e in [[0.3, 0.98, 0.04], [0.55, 1.02, 0.046]]:
		var a0: float = e[0]
		var pts := [kc, DB.tp(1.18, a0, DB.WAIST_D + 0.05), DB.tp(1.1, a0 + 0.04, DB.WAIST_D + 0.06), DB.tp(float(e[1]), a0 + 0.06, DB.WAIST_D + 0.07)]
		var path := K.spline(pts, 12)
		var rr := []
		for i in path.size():
			var p: Vector3 = path[i]
			var c := Vector3(0, p.y, DB.zc(clampf(p.y, 0.95, 1.9)))
			var rad := Vector3(p.x - c.x, 0, p.z - c.z).normalized()
			var acr := rad.cross(Vector3.UP).normalized()
			var w := lerpf(0.036, float(e[2]), float(i) / path.size())
			rr.append([p - acr * w * 0.5, p + acr * w * 0.5])
		b.group()
		b.paint(Color(SASH.r, SASH.g, SASH.b, 1.0), DB.P_CLOTH)
		DB.slab(b, rr, 0.004)
	var m := DB.bulked(b, 0, nb)
	_cache["legs"] = m
	return m


# A soft slipper: the foot running out to a long pointed toe that curls up and back over itself, a gold bell on the tip;
# a gold band round its opening.
static func _slipper(b, side: float) -> void:
	b.use(M.rule())
	var x := M.HIP_X * side * 0.97
	var path := K.spline([Vector3(x, 0.062, -0.1), Vector3(x, 0.07, -0.035), Vector3(x, 0.056, 0.05), Vector3(x, 0.04, 0.12),
			Vector3(x, 0.038, 0.18), Vector3(x, 0.052, 0.232), Vector3(x, 0.085, 0.255), Vector3(x, 0.112, 0.24), Vector3(x, 0.116, 0.214)], 30)
	var cnt := path.size()
	b.group()
	b.paint(Color(SLIPPER.r, SLIPPER.g, SLIPPER.b, 1.0), DB.P_CLOTH)
	b.sweep(path, Vector3.UP, 14, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var w := 0.04 * (1.0 - 0.1 * smoothstep(0.0, 0.25, t)) * (1.0 - smoothstep(0.3, 0.98, t) * 0.9) + 0.0018
		var hh := lerpf(0.066, 0.03, smoothstep(0.1, 0.42, t)) * (1.0 - smoothstep(0.42, 0.98, t) * 0.85) + 0.0018
		hh *= lerpf(0.75, 1.0, sqrt(smoothstep(0.0, 0.08, t)))
		w *= lerpf(0.8, 1.0, sqrt(smoothstep(0.0, 0.08, t)))
		var a := TAU * j / 14.0
		var yy := sin(a) * hh
		if t < 0.5:
			yy = maxf(yy, -((path[i] as Vector3).y - 0.004))
		return Vector2(cos(a) * w, yy), true)
	var tip: Vector3 = path[cnt - 1]
	var td: Vector3 = (tip - (path[cnt - 3] as Vector3)).normalized()
	_bell(b, tip + td * 0.008 + Vector3(0, -0.004, 0), 0.0105)
	# the gold band round the opening at the ankle
	var ring := []
	for j in 25:
		ring.append(DB.lp(side, 0.1, TAU * j / 24.0, 0.012))
	DB.rope(b, ring, 0.0045, GOLD, 32, 6)
