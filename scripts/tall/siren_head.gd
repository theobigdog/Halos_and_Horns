# The Siren's head (her character is scripts/tall/siren.gd: a torch singer's gown of sequins that are fish scales, a chrome
# microphone, brass horns). Her face is the shared women's (woman_face.gd) in porcelain white: deep blue eyes under a
# midnight-blue lid with a winged liner, slim navy brows, dark wine lips, a beauty mark.
# SHE SINGS: the face's shell is split along the lips (as deeplure_head.gd's) and her jaw goes down and up by itself, never
# quite shut: long notes, a breath now and then (`sing` in the shader, off TIME), over a dark mouth with a row of teeth and a
# tongue.
# The hair: long and blue, navy at the roots, bright cyan at the ends, a deep side parting on her left, set in the big
# waves of an old film star: ONE smooth shell over her head (the waves' light and shade are the shader's), a full fall in
# front of each shoulder, one draped sheet down her back (moon_priestess_head.gd's build), drawn in so it hangs
# between a pair of wings. A comb of pearls on a small brass shell holds it back over her left ear.
#
#   add(sk, role, palette)  face, mouth, neck, hair and comb on the skeleton (palette overrides PALETTE keys)
#   hull()                  head and hair points above y 1.97 in head-bone space (crowns fit to it)
#   mouth()                 the middle of her lips (model space)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const WF = preload("res://scripts/tall/woman_face.gd")
const DH = preload("res://scripts/tall/drape_hair.gd")
const TH = preload("res://scripts/tall/trim_hidden.gd")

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
	"skin": "#f6f0f1",
	"hair": "#5a9ee4", "hair_dark": "#1b3576", "hair_light": "#d2f8ff", "hair_tip": "#86ecf8",
	"eyes": "#2f8cf6", "eyes_ring": "#0b2a78", "halo": "#a6e4ff",
	"brows": "#1c3474", "lashes": "#090c20", "lids": "#27448f",
	"lips": "#7c1740", "lips_dark": "#380a22", "blush": "#efb3c4",
	"shimmer": "#bfe0ff", "silver": "#d9a441", "silver_dark": "#7a4a18", "silver_hi": "#fff0b8", "stone": "#f6eff2",
	"teeth": "#f2eeec", "throat": "#1a0410", "tongue": "#a83a52",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_HAIR := 1.0      # the under-layer and the locks over her head (design space, grown)
const P_FALL := 2.0      # the long hair: down her back and in front of her shoulders (model space, not grown)
const P_METAL := 3.0     # the comb (design space, grown): COLOR.a 1 brass, 0 a pearl
const P_LIP_UP := 4.0    # the mouth behind her lips (design space, grown): the upper lip's lining, the lower's (it goes with the
const P_LIP_LO := 5.0    # jaw), the dark hollow, the upper teeth, the tongue
const P_MOUTH := 6.0
const P_TEETH := 7.0
const P_TONGUE := 8.0

const EYE := Vector2(0.0406, 0.0026)    # an eye's middle from DC (x out from the nose; a touch low: a young face)
const EYE_W := 0.0288                    # an eye's half width (large)
const PART_X := 0.046                    # her parting, well to her left
const NOSE_Y := WF.NOSE_Y
const MOUTH_Y := WF.MOUTH_Y
const MOUTH_W := 0.0192
const SMILE := 0.0                       # (level: the shell parts along this line)
const JAW_D := Vector3(0.0, -0.03, -0.012)  # the jaw's hinge from DC: just in front of the ears
const JAW_OPEN := 0.125                     # radians at the widest note
const CHIN_Y := WF.CHIN_Y

# The hairline: its height (from DC) by the SIGNED angle round the head (0 the front, + her left, - her right, +-PI the
# back), one smooth curve through every row (K.curve, the same sum in the shader's `hairline`). High at the parting on her
# left; from there the hair sweeps low across the right of her forehead to the end of her brow, and back over the left
# temple. A row past each end of +-PI keeps the curve smooth across the back.
const HAIRLINE := [[-4.08, -0.085], [-3.1416, -0.092], [-2.2, -0.085], [-1.75, -0.07], [-1.45, -0.056], [-1.25, -0.036],
		[-1.05, -0.024], [-0.88, -0.006], [-0.72, 0.012], [-0.5, 0.034], [-0.25, 0.06], [0.0, 0.08], [0.2, 0.09], [0.38, 0.092],
		[0.55, 0.079], [0.72, 0.058], [0.88, 0.034], [1.05, 0.004], [1.25, -0.026], [1.45, -0.052], [1.75, -0.07], [2.2, -0.085],
		[3.1416, -0.092], [4.08, -0.085]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var _r := role
	# (the face and the hair take no shadows, as the neck: her hair's shadow lay over her cheek as a hard grey patch whenever
	# she turned from the sun, and the hair behind her neck went dark as a hole)
	var one := material(false, palette, true)
	var two := material(true, palette, true)
	# (the lower face casts no shadow on the neck and the chest under it: woman_face.gd put_skin)
	WF.put_skin(sk, "SirenHead_Skin", _skin_mesh(), one)
	K.put(sk, "SirenHead_Neck", _neck_mesh(), material(false, palette, true))
	K.put(sk, "SirenHead_Hair", _hair_mesh(), one)
	K.put(sk, "SirenHead_Fall", _fall_mesh(), two)
	K.put(sk, "SirenHead_Comb", _comb_mesh(), one)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for m in [_skin_mesh(), _neck_mesh(), _hair_mesh(), _fall_mesh(), _comb_mesh()]:
		for p: Vector3 in (m as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache["hull"] = out
	return out


# The top of her hair (model space).
static func crown_point() -> Vector3:
	return grow(_over(Vector3(0.0, 1.0, 0.0), 0.006))


# The middle of her lips, where the song comes out (siren_gear.gd).
static func mouth() -> Vector3:
	return grow(_mouth_pt(0.0))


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




# The head's surface the way `d` points (from DC): the women's shared skull and face (woman_face.gd), its lips and
# lids shaped to her own mouth and eyes.
const FACE := {"mouth_w": MOUTH_W, "smile": SMILE, "eye_w": EYE_W, "eye": EYE, "cheeks": 0.8, "nose": 0.7, "chin": -0.004}

static func _head_r(d: Vector3) -> Vector3:
	return WF.surface(d, FACE)


# The same from woman_face.gd's cached table (sub-millimetre off the face's fine forms): what the hair is built on.
static func _head_fast(d: Vector3) -> Vector3:
	return WF.surface_fast(d, FACE)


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
	var p := _head_fast(d)
	var line := _hairline(p)
	var m := smoothstep(line - 0.008, line + 0.008, p.y + 0.0081)
	var vol := 0.007 + 0.008 * smoothstep(-0.3, 0.9, d.y)
	vol += 0.006 * smoothstep(0.35, 0.95, d.y) * smoothstep(-0.6, 0.2, d.z)
	vol += 0.013 * smoothstep(0.35, 0.95, absf(d.x)) * smoothstep(-0.7, 0.1, d.y) * smoothstep(0.95, 0.35, d.y)
	vol += 0.007 * smoothstep(0.2, -0.6, d.z) * smoothstep(-0.8, 0.0, d.y)
	# (the big wave: the hair rises from the parting and rolls over the right of her forehead)
	vol += 0.013 * exp(-pow((d.x + 0.34) / 0.3, 2.0) - pow((d.y - 0.74) / 0.26, 2.0)) * smoothstep(-0.1, 0.45, d.z)
	# (a soft groove along the parting, the hair rising away from it either side)
	vol -= 0.0035 * _on_part(d)
	# (over the forehead the hair grows from a fine edge; down the sides it lies over the temples and in front of the
	# ears with a soft rolled edge of its own, standing out past the cheekbones)
	var side := smoothstep(0.7, 1.05, absf(atan2(d.x, d.z)))
	vol *= lerpf(lerpf(0.15, 0.62, side), 1.0, smoothstep(line, line + 0.03, p.y))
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
			if _head_fast(dir * cos(mid) + Vector3.UP * sin(mid)).y < line:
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
	var a := _head_fast(d)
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
	_face_shell(b, 46, 48)
	_mouth(b)
	_grow(b, 0)
	# (the skull well under the hair over her head is never seen: not drawn, but for round her temples: glass_saint_head.gd)
	_cache["skin"] = TH.drop_flat(TH.cull(_renormal(b.commit()), func(_c: Vector3, part: float, cs: Array) -> bool:
		return part < 0.5 and cs.all(func(p: Vector3) -> bool: return _under_cap(p)) and not cs.any(func(p: Vector3) -> bool:
			return absf(p.x) > 0.055 and p.y < 2.195 and p.z > -0.035 and p.z < 0.09)))
	return _cache["skin"]


static func _dir(th: float, ph: float) -> Vector3:
	return Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))


# Where f (rising) crosses `want` between lo and hi.
static func _cross(f: Callable, lo: float, hi: float, want: float) -> float:
	for k in 22:
		var mid := (lo + hi) * 0.5
		if float(f.call(mid)) < want:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


# The angle from the bottom at which the skin in column ph stands at the lips' line (kept per column: it is asked for often).
static func _th_level(ph: float) -> float:
	var memo: Dictionary = _cache.get_or_add("th_level", {})
	if not memo.has(ph):
		memo[ph] = _cross(func(th: float) -> float: return _head_r(_dir(th, ph)).y, 0.3, 1.6, MOUTH_Y)
	return memo[ph]


# The split row in column ph: level along the lips, easing back to the middle's past the mouth's corners.
static func _mouth_th(ph: float) -> float:
	var w := 1.0 - smoothstep(0.22, 0.45, absf(ph))
	return _th_level(0.0) if w <= 0.0 else lerpf(_th_level(0.0), _th_level(ph), w)


# The face's shell (woman_face.gd shell's packing), split along the lips: the rows under them are painted as the jaw
# (COLOR.g 0), which the shader turns about its hinge. One smoothing group, so no seam shows.
static func _face_shell(b, lat: int, lon: int) -> void:
	var dens := func(th: float) -> float:
		return 1.0 + 1.2 * smoothstep(0.3, 0.42, th) * smoothstep(0.85, 0.7, th) + 1.6 * smoothstep(0.3, 0.55, th) * smoothstep(2.2, 1.9, th) + 2.2 * smoothstep(0.75, 0.95, th) * smoothstep(1.85, 1.65, th)
	var cum := [0.0]
	var steps := 400
	for k in steps:
		cum.append(float(cum[k]) + float(dens.call(PI * (k + 0.5) / steps)))
	var ths := []
	var kk := 0
	for i in lat + 1:
		var want := float(cum[steps]) * i / lat
		while kk < steps - 1 and float(cum[kk + 1]) < want:
			kk += 1
		ths.append(PI * (kk + clampf((want - float(cum[kk])) / (float(cum[kk + 1]) - float(cum[kk])), 0.0, 1.0)) / steps)
	var im := 1
	for i in range(1, lat):
		if absf(float(ths[i]) - _th_level(0.0)) < absf(float(ths[im]) - _th_level(0.0)):
			im = i
	var rows := []
	for i in lat + 1:
		var row := []
		for j in lon:
			var u := -1.0 + 2.0 * j / lon
			var ph := PI * signf(u) * pow(absf(u), 1.7)
			var th: float = ths[i]
			var off := absi(i - im)
			if off <= 3:
				th += (_mouth_th(ph) - float(ths[im])) * float([1.0, 0.7, 0.4, 0.15][off])
			row.append(DC + _head_r(_dir(th, ph)))
		rows.append(row)
	var out := func(p: Vector3) -> Vector3: return p - DC
	b.paint(Color(1, 0, 1), P_SKIN)
	b.grid(rows.slice(0, im + 1), out, true)
	b.paint(Color(1, 1, 1), P_SKIN)
	b.grid(rows.slice(im), out, true)


# A point on the line between the lips at x (design space).
static func _mouth_pt(x: float) -> Vector3:
	var ph := _cross(func(a: float) -> float: return _head_r(_dir(_mouth_th(a), a)).x, -PI * 0.5, PI * 0.5, x)
	return DC + _head_r(_dir(_mouth_th(ph), ph))


# The mouth behind the lips: each lip's lining curling in from the line between them, a dark hollow (its far wall is what
# shows), the upper teeth as one fine curved row, and the tongue low in it.
static func _mouth(b) -> void:
	var edge := []
	for j in 17:
		edge.append(_mouth_pt((-1.0 + j / 8.0) * MOUTH_W))
	var lip_z: float = (edge[8] as Vector3).z
	for upper: bool in [true, false]:
		b.group()
		b.paint(Color(1, 1, 1), P_LIP_UP if upper else P_LIP_LO)
		var rows := []
		for k in 6:
			var t := k / 5.0
			var row := []
			for j in 17:
				var s := -1.0 + j / 8.0
				var pinch := sqrt(maxf(1.0 - s * s, 0.0))
				row.append((edge[j] as Vector3) + Vector3(0.0, (0.005 if upper else -0.007) * pow(t, 1.3) * pinch, -0.009 * t * pinch))
			rows.append(row)
		var o := Vector3(0, -1, 0.4) if upper else Vector3(0, 1, 0.4)
		b.grid(rows, func(_p: Vector3) -> Vector3: return o, false)
	b.group()
	b.paint(Color(1, 1, 1), P_MOUTH)
	var c := Vector3(0.0, DC.y + MOUTH_Y - 0.003, lip_z - 0.0275)
	var rad := Vector3(MOUTH_W * 1.3, 0.017, 0.025)
	var first: int = b.idx.size()
	b.blob(c, 9, 14, func(d: Vector3) -> Vector3: return d * rad)
	for t in range(first, b.idx.size(), 3):
		var k: int = b.idx[t + 1]
		b.idx[t + 1] = b.idx[t + 2]
		b.idx[t + 2] = k
	# the teeth: a row along the arch of the jaw, its lower edge barely waved
	b.group()
	b.paint(Color(1, 1, 1), P_TEETH)
	var tr := []
	var tuv := []
	for k in 5:
		var row := []
		var ur := []
		for j in 25:
			var a := lerpf(-1.12, 1.12, j / 24.0)
			var t := k / 4.0
			var tooth := absf(sin((a / 2.24 + 0.5) * PI * 8.0))
			var y := lerpf(0.0062, -0.0022 - 0.0007 * sqrt(tooth) + 0.0012 * absf(a), t)
			row.append(Vector3(sin(a) * 0.0165, DC.y + MOUTH_Y + y, lip_z - 0.0235 + cos(a) * (0.0172 + 0.0009 * sqrt(tooth) - 0.0012 * t)))
			ur.append(Vector2((a / 2.24 + 0.5) * 8.0, t))
		tr.append(row)
		tuv.append(ur)
	b.grid(tr, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z - lip_z + 0.024), false, tuv)
	b.group()
	b.paint(Color(1, 1, 1), P_TONGUE)
	b.blob(Vector3(0.0, DC.y + MOUTH_Y - 0.0125, lip_z - 0.0235), 7, 12, func(d: Vector3) -> Vector3:
		return Vector3(d.x * 0.0135, d.y * 0.006 - 0.0016 * exp(-pow(d.x / 0.25, 2.0)) * maxf(d.y, 0.0), d.z * 0.0165))


static func _under_cap(p: Vector3) -> bool:
	var q := PIVOT + (p - PIVOT) / GROW - DC
	return q.y > _hairline(q) + 0.03


# The neck: its own mesh, drawn with the head's shader but taking no shadows (its shade under the jaw painted in the
# shader instead): the jaw's shadow falling across it filtered into a grey-mauve dither, a mesh pattern on the skin.
static func _neck_mesh() -> ArrayMesh:
	# (Dec 10: the shared one, woman_face.gd neck_mesh: goes in under the body steeply, shaded with the body's own normals
	# where they meet, so with no choker over the join there is no line round her neck)
	return WF.neck_mesh(NECK, P_SKIN, _renormal)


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
	_cap(b, 15, 64)
	_grow(b, 0)
	_cache["hair"] = _renormal(b.commit())
	return _cache["hair"]


# The parting's line, f 0 (at the front hairline) .. 1 (back over the crown), as a direction from DC.
static func _part_dir(f: float) -> Vector3:
	var a := Vector3(PART_X / DR.x, 0.5, 0.86).normalized()
	var c := Vector3(0.0, 0.9, -0.42).normalized()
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


const WAVE_A := 0.06
const WAVE_K := 34.0

# Her very long hair (rebuilt Dec 22, the lead's round 1: flat curtains in front, a dark gap behind her neck):
#   - down her back ONE draped sheet from the crown (drape_hair.gd, its outer face), its sides rising to her shoulders,
#     reshaped (_long) so it hangs clear of any gown to her hips;
#   - in front of each shoulder two full soft-waved locks (_lock): thick, rounded, lobed along their length like
#     brushed-out waves, lying on her chest and falling to a point under her waist;
#   - behind her neck a layer of hair close round it (_nape), so nothing dark shows between her neck and the falls.
const LONG := {"front": false, "back_end": 1.2, "back_side_end": 1.44, "rows": 27, "cols": 26, "wave": 0.018, "wave_l": 0.25,
		"hang": 0.036}
# How far behind her the lengths down her back hang: [y, z of their outer face at the middle]. Off her shoulder blades, then nearly
# plumb, clear of the back of every gown and coat it was measured against (they stand out most at her hips).
const HANG_Z := [[1.0, -0.325], [1.08, -0.31], [1.15, -0.284], [1.25, -0.246], [1.4, -0.214], [1.55, -0.2], [1.7, -0.2], [1.85, -0.195]]
# How wide they are there (a share of the sheet's own width): drawn in as they fall, so they hang in the gap between a
# pair of folded wings instead of through their inner feathers.
const HANG_W := [[1.0, 0.26], [1.15, 0.32], [1.25, 0.41], [1.4, 0.54], [1.55, 0.66], [1.7, 0.82], [1.82, 1.0]]

# The locks in front (her left; mirrored): "path" [y, x, z] of the middle, "hw" [y, half width], "th" [y, thickness], "ph" its
# waves' phase, "top" and "end" its height. The first comes off her head at "az" (a lock without one grows out from
# under the hair over it).
const LOCKS := [
	{"path": [[1.27, 0.118, 0.13], [1.4, 0.128, 0.14], [1.52, 0.128, 0.165], [1.62, 0.124, 0.185], [1.72, 0.124, 0.16],
			[1.82, 0.13, 0.124], [1.9, 0.129, 0.098], [1.96, 0.123, 0.082], [2.02, 0.116, 0.071], [2.08, 0.11, 0.064], [2.16, 0.102, 0.06]],
		"hw": [[1.27, 0.004], [1.33, 0.02], [1.45, 0.042], [1.62, 0.05], [1.82, 0.048], [1.95, 0.041], [2.05, 0.036], [2.2, 0.024]],
		"th": [[1.27, 0.003], [1.4, 0.022], [1.6, 0.031], [1.8, 0.03], [1.95, 0.026], [2.05, 0.019], [2.14, 0.009], [2.22, 0.001]],
		"az": 1.13, "azw": 0.24, "ph": 0.4, "top": 2.22, "end": 1.27, "rows": 34, "seed": 0.5},
	{"path": [[1.46, 0.162, 0.115], [1.58, 0.168, 0.13], [1.68, 0.174, 0.135], [1.76, 0.179, 0.124], [1.83, 0.18, 0.105], [1.9, 0.171, 0.081],
			[1.96, 0.152, 0.06], [2.02, 0.13, 0.044], [2.1, 0.113, 0.038]],
		"hw": [[1.46, 0.003], [1.52, 0.016], [1.66, 0.034], [1.82, 0.041], [1.95, 0.037], [2.03, 0.028], [2.1, 0.02]],
		"th": [[1.46, 0.002], [1.55, 0.016], [1.7, 0.025], [1.9, 0.022], [2.0, 0.015], [2.1, 0.004]],
		"ph": 0.9, "top": 2.1, "end": 1.46, "rows": 24, "seed": 0.44},
	# two loose ones over the shoulder, thin, each its own way
	{"path": [[1.6, 0.2, 0.142], [1.7, 0.206, 0.15], [1.78, 0.204, 0.142], [1.85, 0.194, 0.116], [1.92, 0.172, 0.072], [1.99, 0.145, 0.036], [2.08, 0.118, 0.018]],
		"hw": [[1.6, 0.002], [1.66, 0.011], [1.78, 0.019], [1.9, 0.019], [2.0, 0.018], [2.08, 0.014]],
		"th": [[1.6, 0.002], [1.68, 0.009], [1.8, 0.014], [1.95, 0.013], [2.02, 0.01], [2.08, 0.003]],
		"ph": 2.3, "top": 2.08, "end": 1.6, "rows": 16, "out": 4, "in": 2, "seed": 0.36},
	{"path": [[1.72, 0.226, 0.13], [1.79, 0.228, 0.128], [1.85, 0.21, 0.106], [1.9, 0.186, 0.064], [1.96, 0.158, 0.022], [2.06, 0.126, -0.002]],
		"hw": [[1.72, 0.002], [1.77, 0.007], [1.86, 0.012], [1.96, 0.014], [2.06, 0.012]],
		"th": [[1.72, 0.002], [1.78, 0.006], [1.88, 0.01], [1.98, 0.009], [2.06, 0.003]],
		"ph": 4.0, "top": 2.06, "end": 1.72, "rows": 13, "out": 4, "in": 2, "seed": 0.58},
]
const WAVE_L := 0.25         # one wave of them, top to bottom
const LOCK_OUT := 8        # spans over a lock's outer face
const LOCK_IN := 3         # and back along its inner one


static func _fall_mesh() -> ArrayMesh:
	if _cache.has("fall"):
		return _cache["fall"]
	var back := _long(_outer_face(DH.sheet(_cap_at, HEAD_C, LONG)))
	var b := K.Bag.new()
	b.use(_long_w)
	for side: float in [1.0, -1.0]:
		for l: Dictionary in LOCKS:
			_lock(b, side, l)
	_nape(b)
	_cache["fall"] = _join([back, DH.renormal(b.commit())])
	return _cache["fall"]


# The sheet's outer face alone (two-sided in the shader: its inner one lies against her back).
static func _outer_face(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var n: int = int(LONG["rows"]) * (int(LONG["cols"]) + 1)
	var out := PackedInt32Array()
	for t in idx.size() / 3:
		if idx[t * 3] < n and idx[t * 3 + 1] < n and idx[t * 3 + 2] < n:
			out.append_array([idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]])
	arr[Mesh.ARRAY_INDEX] = out
	return _surface(arr)


static func _surface(arr: Array) -> ArrayMesh:
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# Several skinned meshes as one surface (vertices no triangle uses left out).
static func _join(ms: Array) -> ArrayMesh:
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	var base := 0
	for m: ArrayMesh in ms:
		var arr := m.surface_get_arrays(0)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for i in idx.size():
			idx[i] += base
		base += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		arr[Mesh.ARRAY_INDEX] = idx
		for k in Mesh.ARRAY_MAX:
			if arr[k] == null:
				continue
			if all[k] == null:
				all[k] = arr[k]
			else:
				all[k].append_array(arr[k])
	return _surface(all)


# One full, waved lock in front of a shoulder: a rounded band carried down its path, its outer face lobed (soft bundles that
# wind slowly round each other), its inner face flatter. How far each row must stand off her chest is found at five places
# across it, then smoothed along and across the lock (_lift_field), so it lies on her as one soft shape: pushing each point off by
# itself left it stepped.
static func _lock(b, side: float, l: Dictionary) -> void:
	b.group()
	b.paint(Color(l["seed"], 0, 0, 0.9), P_FALL)
	var n: int = l["rows"]
	var n_out: int = l.get("out", LOCK_OUT)
	var n_in: int = l.get("in", LOCK_IN)
	var px := (l["path"] as Array).map(func(r): return [r[0], r[1]])
	var pz := (l["path"] as Array).map(func(r): return [r[0], r[2]])
	var ph0: float = l["ph"]
	var ys := []
	var cen := []
	var psis := []
	for i in n:
		var y := lerpf(l["top"], l["end"], float(i) / (n - 1))
		var g := smoothstep(2.0, 1.72, y)
		var ph := TAU * (2.0 - y) / WAVE_L + ph0
		ys.append(y)
		cen.append(Vector3(K.curve(px, y) + 0.021 * sin(ph) * g, y, K.curve(pz, y) + 0.009 * cos(ph) * g))
		psis.append(lerpf(1.15, 0.5, smoothstep(2.05, 1.72, y)) + (0.0 if l.has("az") else 0.28))
	for pass_i in 3:
		var c2 := cen.duplicate()
		for i in range(1, n - 1):
			c2[i] = (cen[i - 1] as Vector3) * 0.25 + (cen[i] as Vector3) * 0.5 + (cen[i + 1] as Vector3) * 0.25
		cen = c2
	var field := _lift_field(ys, cen, psis, l)
	var rows := []
	var uvs := []
	var uv2s := []
	for i in n:
		var y: float = ys[i]
		var hw := K.curve(l["hw"], y)
		var th := K.curve(l["th"], y)
		var psi: float = psis[i]
		var out := Vector3(sin(psi), 0.0, cos(psi))
		var tan := Vector3(cos(psi), 0.0, -sin(psi))
		var on_head := smoothstep(2.02, 2.16, y) if l.has("az") else 0.0
		var wind := smoothstep(2.12, 1.85, y)
		var row := []
		var ur := []
		var u2 := []
		for j in n_out + n_in:
			var outer := j <= n_out
			var u := -1.0 + 2.0 * j / n_out if outer else 1.0 - 2.0 * (j - n_out) / n_in
			var s := _across(field[i], u)
			var at: Vector3 = (cen[i] as Vector3) + tan * u * hw + out * s
			var od := (out + tan * u * 0.55).normalized()
			if on_head > 0.0:
				var az := float(l["az"]) + u * float(l["azw"])
				var hd := Vector3(sin(az), 0.0, cos(az))
				at = at.lerp(_cap_at(maxf(y, 2.09), az) * Vector3(1, 0, 1) + Vector3(0, y, 0) - hd * (0.002 + 0.009 * smoothstep(2.15, 2.22, y)), on_head)
				od = od.lerp(hd, on_head).normalized()
			var prof := sqrt(maxf(1.0 - u * u, 0.0))
			var rid := cos(u * PI * 2.4 + 1.1 * sin(TAU * (2.0 - y) / 0.52 + ph0) + ph0)
			var p := at + od * (th * prof * (0.84 + 0.22 * rid * wind) if outer else -th * 0.3 * prof * (1.0 - on_head))
			row.append(Vector3(p.x * side, p.y, p.z))
			ur.append(Vector2(u * hw + float(l["seed"]) * 3.0, float(i) / (n - 1)))
			u2.append(Vector2(clampf(0.64 + 0.36 * rid * wind - (0.0 if outer else 0.3), 0.0, 1.0), 0.0))
		rows.append(row)
		uvs.append(ur)
		uv2s.append(u2)
	b.grid(rows, func(p: Vector3) -> Vector3:
		return Vector3(p.x - K.curve(px, p.y) * side * 0.8, 0.0, p.z - K.curve(pz, p.y) + 0.012), true, uvs, uv2s)


# How far out each row of a lock lies at five places across it (u -1, -0.5, 0, 0.5, 1): its edges curve back toward her, unless
# her chest is in the way; then evened along the lock.
static func _lift_field(ys: Array, cen: Array, psis: Array, l: Dictionary) -> Array:
	var f := []
	for i in ys.size():
		var hw := K.curve(l["hw"], ys[i])
		var psi: float = psis[i]
		var out := Vector3(sin(psi), 0.0, cos(psi))
		var tan := Vector3(cos(psi), 0.0, -sin(psi))
		var row := []
		for k in 5:
			var u := -1.0 + 0.5 * k
			var s := -0.35 * u * u * hw
			var q: Vector3 = (cen[i] as Vector3) + tan * u * hw
			for it in 4:
				s += maxf((DH.clear(q + out * s, 0.02) - (q + out * s)).dot(out), 0.0) * 1.15
			row.append(s)
		f.append(row)
	for pass_i in 7:
		var g := f.duplicate(true)
		for i in f.size():
			var a: Array = f[maxi(i - 1, 0)]
			var c: Array = f[i]
			var d: Array = f[mini(i + 1, f.size() - 1)]
			for k in 5:
				# (the first two passes spread the places that stand out most, the rest even it)
				if pass_i < 2:
					g[i][k] = maxf(c[k], maxf(a[k], d[k]) - 0.002)
				else:
					var e := (float(c[maxi(k - 1, 0)]) + float(c[mini(k + 1, 4)])) * 0.5
					g[i][k] = (float(a[k]) + float(d[k])) * 0.25 + float(c[k]) * 0.4 + e * 0.1
		f = g
	return f


static func _across(row: Array, u: float) -> float:
	var x := (u + 1.0) * 2.0
	var i := clampi(int(x), 0, 3)
	var t := x - i
	return cubic_interpolate(row[i], row[i + 1], row[maxi(i - 1, 0)], row[mini(i + 2, 4)], t)


# The hair close behind her neck, from ear to ear.
static func _nape(b) -> void:
	b.group()
	b.paint(Color(0.5, 0, 0, 0.9), P_FALL)
	var rows := []
	var uvs := []
	var uv2s := []
	for e: Array in [[2.08, 0.093, 0.082], [2.03, 0.092, 0.085], [1.98, 0.094, 0.088], [1.93, 0.1, 0.094], [1.88, 0.112, 0.102]]:
		var row := []
		var ur := []
		var u2 := []
		for j in 25:
			var a := lerpf(-1.0, 1.0, j / 24.0) * lerpf(1.25, 1.8, smoothstep(1.89, 2.05, float(e[0])))   # (its front edge drawn back as it falls)
			var rip := 1.0 + 0.03 * cos(a * 14.0 + float(e[0]) * 9.0)
			row.append(Vector3(sin(a) * float(e[1]) * rip, e[0], -0.008 - cos(a) * float(e[2]) * rip))
			ur.append(Vector2(a * 0.09, 0.4))
			u2.append(Vector2(0.5 + 0.35 * cos(a * 14.0 + float(e[0]) * 9.0), 0.0))
		rows.append(row)
		uvs.append(ur)
		uv2s.append(u2)
	b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z), false, uvs, uv2s)


# Where a point of the sheet goes: the hair down her back drawn in and hung at HANG_Z (an even, shallow curve across it, the
# waves kept: `crest`).
static func _long_pt(p: Vector3, crest: float) -> Vector3:
	# (at the sides it is swept back behind her shoulders, over them in the air and never into them: its edge is its own)
	var sd := smoothstep(0.07, 0.15, absf(p.x))
	var bk := smoothstep(lerpf(1.84, 2.02, sd), lerpf(1.6, 1.84, sd), p.y)
	if bk <= 0.0:
		return p
	var x := p.x * K.curve(HANG_W, p.y)
	var u := x / 0.13
	var z := K.curve(HANG_Z, p.y) + 0.026 * u * u + 0.014 * (1.0 - crest)
	var q := p.lerp(Vector3(x + 0.007 * sin(p.y * 17.0 + 0.6) * smoothstep(1.6, 1.3, p.y), p.y, z), bk)
	# (off her shoulder blades straight back, not out to the side: it stood round her like a cape)
	q.x *= 1.0 - 0.1 * bk * sd
	if q.z < 0.0:
		for k in 4:
			q.z -= DH.clear(q, 0.024).distance_to(q)
	return q


# Head, chest, spine and hips by height, as the body under it goes, so the lengths lie on her back in every lean.
static func _long_w(p: Vector3) -> Dictionary:
	var h := smoothstep(1.9, 2.06, p.y)
	var hips := smoothstep(1.36, 1.12, p.y) * 0.8
	var chest := smoothstep(1.42, 1.66, p.y)
	var out := {}
	for e in [["head", h], ["chest", (1.0 - h) * chest], ["spine", (1.0 - h) * (1.0 - chest) * (1.0 - hips)], ["hips", (1.0 - h) * (1.0 - chest) * hips]]:
		if float(e[1]) > 0.0005:
			out[e[0]] = e[1]
	return out


static func _long(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var cu: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var per := bones.size() / v.size()
	var moved := PackedByteArray()
	moved.resize(v.size())
	var nc := int(LONG["cols"]) + 1
	for i in v.size():
		var p := v[i]
		var q := _long_pt(p, uv2[i].x)
		if i < nc * int(LONG["rows"]) and (i % nc == 0 or i % nc == nc - 1):
			# (its front edges rolled under, behind the locks)
			q -= Vector3(signf(p.x), 0.0, 0.35) * 0.016 * smoothstep(2.2, 2.12, p.y)
		moved[i] = 1 if absf(q.x - p.x) + absf(q.z - p.z) > 1e-5 else 0
		v[i] = q
		cu[i * 4] = q.x
		cu[i * 4 + 1] = q.y
		cu[i * 4 + 2] = q.z
		var w := _long_w(q)
		var keys := w.keys()
		for k in per:
			bones[i * per + k] = K.bone_index(keys[k]) if k < keys.size() else 0
			ws[i * per + k] = float(w[keys[k]]) if k < keys.size() else 0.0
	# (the moved lengths' normals from their own faces, waves and all)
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
		if moved[i] == 1 and own[i].length_squared() > 1e-20:
			n[i] = own[i].normalized()
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_CUSTOM0] = cu
	arr[Mesh.ARRAY_BONES] = bones
	arr[Mesh.ARRAY_WEIGHTS] = ws
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return DH.renormal(out)


# ---------------- the comb (design space, grown) ----------------

# The way from DC to the top of her hair (or head) at height h (from DC), round her head by az.
static func _dir_at(az: float, h: float) -> Vector3:
	var dir := Vector3(sin(az), 0.0, cos(az))
	var lo := -0.6
	var hi := PI * 0.5
	for k in 26:
		var mid := (lo + hi) * 0.5
		if _over(dir * cos(mid) + Vector3.UP * sin(mid), 0.0).y - DC.y < h:
			lo = mid
		else:
			hi = mid
	var e := (lo + hi) * 0.5
	return dir * cos(e) + Vector3.UP * sin(e)


const COMB_AZ := 0.98
const COMB_H := 0.048


# A small ribbed brass shell lying on the hair over her left temple, a spray of pearls following the wave back from it.
static func _comb_mesh() -> ArrayMesh:
	if _cache.has("comb"):
		return _cache["comb"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var c := _over(_dir_at(COMB_AZ, COMB_H), 0.001)
	var n := (c - DC).normalized()
	var up := (Vector3(0, 0.55, 0.8) - n * n.dot(Vector3(0, 0.55, 0.8))).normalized()
	var sd := up.cross(n).normalized()
	b.group()
	b.paint(Color(1, 1, 1, 1), P_METAL)
	# (a fan of nine ribs from its hinge, domed, its edge scalloped)
	var rows := []
	for i in 7:
		var r := i / 6.0
		var row := []
		for j in 28:
			var a := lerpf(-1.25, 1.25, j / 27.0)
			var rib := absf(cos(a / 2.5 * PI * 9.0))
			var len := 0.022 * (1.0 - 0.14 * a * a) * (0.94 + 0.06 * rib)
			var lift := 0.0075 * sin(PI * clampf(r * 0.8 + 0.1, 0.0, 1.0)) * cos(a * 0.9) + 0.0011 * rib * r + 0.0012
			row.append(c + (up * cos(a) + sd * sin(a)) * r * len + n * lift)
		rows.append(row)
	b.grid(rows, func(_p: Vector3) -> Vector3: return n, false)
	b.group()
	b.blob(c - up * 0.002 + n * 0.004, 5, 8, func(d: Vector3) -> Vector3: return d * 0.0042)
	# the pearls, smaller as they go back
	for i in 9:
		var t := i / 8.0
		var az := COMB_AZ + 0.16 + 0.62 * t
		var h := COMB_H + 0.01 + 0.012 * sin(t * 4.2)
		var r := lerpf(0.0064, 0.0034, t)
		b.group()
		b.paint(Color(1, 1, 1, 0), P_METAL)
		b.blob(_over(_dir_at(az, h), r * 0.7), 5, 7, func(d: Vector3) -> Vector3: return d * r)
	_grow(b, 0)
	_cache["comb"] = b.commit()
	return _cache["comb"]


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
	return K.material("siren_head" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + _code(), params)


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
			.replace("$SMILE", "%.4f" % SMILE).replace("$CHIN_Y", "%.4f" % CHIN_Y).replace("$JAW_OPEN", "%.4f" % JAW_OPEN).replace("$JAW", _v3(DC + JAW_D)) \
			.replace("$PIVOT", _v3(PIVOT)).replace("$GROW", "%.5f" % GROW).replace("$HL_N", str(HAIRLINE.size())) \
			.replace("$HL_A", ", ".join(ha)).replace("$HL_Y", ", ".join(hy)) \
			.replace("$WAVE_S", "%.4f" % (WAVE_A / TAU * 220.0)).replace("$WAVE_K", "%.3f" % WAVE_K)
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 halo_col; uniform vec3 brows_col; uniform vec3 lashes_col;
uniform vec3 lids_col; uniform vec3 lips_col; uniform vec3 lips_dark_col; uniform vec3 blush_col;
uniform vec3 hair_tip_col; uniform vec3 shimmer_col;
uniform vec3 silver_col; uniform vec3 silver_dark_col; uniform vec3 silver_hi_col; uniform vec3 stone_col;
uniform vec3 teeth_col; uniform vec3 throat_col; uniform vec3 tongue_col;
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
const vec3 JAW = $JAW;
const float JAW_OPEN = $JAW_OPEN;

vec3 unit(vec3 v, vec3 fb) { float l2 = dot(v, v); return l2 > 1e-20 ? v * inversesqrt(l2) : fb; }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

vec3 turnx(vec3 v, float a) { float c = cos(a), s = sin(a); return vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c); }

// How far her mouth is open as she sings (0 shut .. 1 her widest): long notes that swell and waver a little, a breath between
// two phrases. Never shut.
float sing() {
	float note = 0.5 + 0.5 * sin(TIME * 1.55 + 1.2 * sin(TIME * 0.61));
	float breath = smoothstep(-0.95, -0.55, sin(TIME * 0.74));
	return mix(0.26, 0.4 + 0.5 * note + 0.05 * sin(TIME * 11.0) * note, breath);
}

// How much of the jaw's turn a point of the lower face takes: all of it at the chin and the lower lip, none at the mouth's
// corners (where the shell is whole) or round the sides and back (deeplure_head.gd's).
float jaw_w(vec3 p) {
	vec3 q = p - DC;
	float below = max(MOUTH_Y - q.y, 0.0);
	float wx = 1.0 - smoothstep(MOUTH_W * 0.16 + 0.6 * below, MOUTH_W * 1.02 + 1.3 * below, abs(q.x));
	wx = mix(wx * wx * (3.0 - 2.0 * wx), wx, smoothstep(0.0, 0.01, below));
	return wx * smoothstep(0.02, 0.075, q.z);
}

void vertex() {
	part = CUSTOM0.w;
	// (the long hair and the neck: built where they are, not grown)
	bool model_space = (part > 1.5 && part < 2.5) || (part < 0.5 && COLOR.a < 0.75);
	rp = model_space ? CUSTOM0.xyz : PIVOT + (CUSTOM0.xyz - PIVOT) / GROW;
	vcol = COLOR;
	float w = 0.0;
	if (part < 0.5 && COLOR.g < 0.5 && COLOR.a > 0.75) { w = jaw_w(rp); }
	else if (part > 4.5 && part < 5.5) { w = jaw_w(rp); }
	else if (part > 5.5 && part < 6.5) { w = smoothstep(MOUTH_Y + 0.003, MOUTH_Y - 0.009, rp.y - DC.y); }
	else if (part > 7.5) { w = 0.86; }
	if (w > 0.0) {
		float a = JAW_OPEN * sing() * w;
		VERTEX += (JAW + turnx(rp - JAW, a) - rp) * GROW;
		NORMAL = turnx(NORMAL, a);
	}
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
float tilt(float t) { return 0.0024 * t + 0.0003; }
// An almond: the upper lid's highest a little inside the middle, both corners tapering to a point.
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) + 0.0088 * pw(k, 0.68) * (1.0 - 0.14 * t); }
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
		vec3 white = vec3(0.9, 0.89, 0.9) * (1.0 - 0.22 * smoothstep(0.3, 1.0, abs(t)));
		white = mix(white, vec3(0.88, 0.6, 0.58), (1.0 - smoothstep(0.0, 0.0035, abs(q.x + W * 0.93) + abs(q.y - tilt(-1.0)) * 0.6)) * 0.8);
		vec2 ic = vec2(0.0001, 0.0001);
		vec2 iq = (q - ic) / vec2(0.0158, 0.0158);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		// pale lilac-grey: deeper under the lid, a silver ring round the pupil fading out through fine streaks to a dark
		// limbal ring
		vec3 iris = mix(eyes_col * 1.08, eyes_ring_col * 1.4, smoothstep(-0.4, 1.0, iq.y) * 0.5);
		float streak = 0.5 + 0.5 * sin(ang * 33.0 + sin(ang * 5.0) * 2.0);
		float streak2 = n3(vec3(ang * 9.0, r * 6.0, 2.0));
		iris *= 0.8 + 0.26 * streak * smoothstep(0.32, 0.8, r) + 0.12 * streak2;
		float ring = (1.0 - smoothstep(0.34, 0.66, r)) * smoothstep(0.25, 0.35, r);
		iris = mix(iris, halo_col, ring * 0.62);
		iris = mix(iris, eyes_ring_col * 0.6, smoothstep(0.8, 0.98, r));
		iris = mix(iris, vec3(0.015, 0.01, 0.008), 1.0 - smoothstep(0.26, 0.31, r));
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		// (a faint warm light of her own in the iris, strongest in the silver ring)
		emit += (halo_col * ring * 0.12 + eyes_col * 0.04) * in_iris * (1.0 - smoothstep(-0.003, 0.0, q.y - up));
		// the upper lid's soft, warm shadow over the eye
		col *= mix(vec3(1.0), vec3(0.68, 0.62, 0.68), smoothstep(-0.0038, 0.0, q.y - up));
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
	float lw = mix(0.0026, 0.0058, smoothstep(-0.6, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.98, W * 1.03, abs(q.x)));
	{
		vec2 a = vec2(W * 0.82, lid_up(0.82) + 0.0012);
		vec2 b = vec2(W + 0.0096, tilt(1.0) + 0.0076);
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		lash = max(lash, soft_in(seg_d(q, a, b) - mix(0.0021, 0.0002, hk), 0.0002));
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
	// (no contour painted anywhere: it read as gaunt)
	// light: the forehead, the bridge of the nose, high on the cheekbones, the bow of the lip, the chin
	c = mix(c, c * 1.06 + vec3(0.026, 0.024, 0.026), gs(vec2(f.x, f.y - 0.058), vec2(0.03, 0.022)) * 0.4);
	c = mix(c, c * 1.08 + vec3(0.03, 0.025, 0.02), gs(vec2(f.x, f.y + 0.006), vec2(0.0034, 0.022)) * 0.45);
	c = mix(c, c * 1.07 + vec3(0.03, 0.022, 0.016), gs(vec2(f.x, f.y - NOSE_Y), vec2(0.0035, 0.003)) * 0.4);
	c = mix(c, c * 1.08 + vec3(0.035, 0.026, 0.018), gs(vec2(ax - 0.064, f.y + 0.004), vec2(0.014, 0.005)) * 0.35);
	c = mix(c, c * 1.05 + vec3(0.025), gs(vec2(f.x, f.y - CHIN_Y + 0.003), vec2(0.012, 0.008)) * 0.35);
	// round, softly flushed cheeks on the apples (where a smile lifts them), a touch over the nose
	c = mix(c, c * 1.05 + vec3(0.02, 0.016, 0.018), gs(vec2(ax - 0.05, f.y + 0.022), vec2(0.024, 0.02)) * 0.6);
	c = mix(c, blush_col, gs(vec2(ax - 0.051, f.y + 0.024), vec2(0.02, 0.0145)) * 0.24);
	c = mix(c, blush_col, gs(vec2(f.x, f.y - NOSE_Y - 0.004), vec2(0.014, 0.008)) * 0.06);
	// the nose: the sides of the bridge softly shaded, a shade under the tip, the nostrils barely there
	c *= 1.0 - 0.03 * gs(vec2(ax - 0.0078, f.y + 0.004), vec2(0.0035, 0.02)) * smoothstep(NOSE_Y - 0.002, NOSE_Y + 0.01, f.y);
	c *= 1.0 - 0.05 * gs(vec2(f.x, f.y - NOSE_Y + 0.0092), vec2(0.0075, 0.0022));
	c = mix(c, c * vec3(0.74, 0.56, 0.56), soft_in(length((vec2(ax, f.y) - vec2(0.0058, NOSE_Y - 0.0064)) / vec2(0.0022, 0.0010)) - 1.0, 0.25) * 0.32);
	c *= 1.0 - 0.07 * gs(vec2(ax - 0.0118, f.y - NOSE_Y + 0.0026), vec2(0.0018, 0.0036));
	// the eyes' surroundings: a dusk-violet wash on the lids, deepest at the outer corner and in the crease; light
	// under the brow; a soft shade under the eye
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float cy = crease_y(lt);
	float on_lid = smoothstep(0.0, 0.0006, q.y - lid_up(lt)) * (1.0 - smoothstep(cy - 0.0004, cy + 0.0018, q.y)) * (1.0 - smoothstep(1.02, 1.25, abs(q.x / EYE_W - 0.05)));
	c = mix(c, lids_col * 1.08, on_lid * mix(0.55, 0.86, smoothstep(-0.6, 1.0, lt)));
	c = mix(c, shimmer_col, on_lid * 0.22 * smoothstep(-0.2, 1.0, lt) * (0.7 + 0.3 * n3(vec3(p.xy * 3000.0, 1.0))));
	float crease = band(q.y - cy, 0.0006) * (1.0 - smoothstep(0.55, 1.05, abs(lt - 0.05))) * (1.0 - smoothstep(0.95, 1.05, abs(q.x / EYE_W)));
	c = mix(c, lids_col * 0.72, crease * 0.45);
	float smoke = gs(vec2(q.x - EYE_W * 0.95, q.y - 0.003), vec2(0.008, 0.0055));
	c = mix(c, lids_col * 0.85, smoke * 0.5);
	c = mix(c, c * 1.07 + vec3(0.03, 0.025, 0.02), gs(vec2(q.x - 0.004, q.y - 0.0185), vec2(0.016, 0.0045)) * 0.45);
	c *= 1.0 - 0.07 * gs(vec2(q.x + 0.002, q.y - lid_lo(lt) + 0.005), vec2(0.016, 0.003));
	// brows: full and dark, softly arched (the highest a little past the middle), a soft feathered start, thinning
	// to a fine tail; drawn as fine hairs, no hard outline
	vec2 bq = vec2(ax - EYE.x - 0.0012, f.y - EYE.y - 0.0245);
	float bt = bq.x / 0.0268;
	float arch = 0.0054 * exp(-pw((bt - 0.3) / 0.8, 2.0)) - 0.0024 * smoothstep(0.55, 1.1, bt);
	float by = bq.y - arch;
	float bw = mix(0.0041, 0.0009, smoothstep(-0.3, 1.05, bt)) * (0.72 + 0.28 * smoothstep(-1.08, -0.6, bt));
	float ang = mix(1.25, -0.15, smoothstep(-0.95, -0.25, bt));
	vec2 hd2 = vec2(cos(ang), sin(ang));
	float across = dot(vec2(bq.x, by), vec2(-hd2.y, hd2.x));
	float alongb = dot(vec2(bq.x, by), hd2);
	float hs = across * 5600.0 + 2.2 * n3(vec3(alongb * 900.0, across * 300.0, 4.0));
	float hairs = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(hs)) * (0.55 + 0.45 * n3(vec3(alongb * 1500.0, floor(hs / 6.2832), 7.0)));
	float far_b = smoothstep(0.35, 1.2, fwidth(hs));
	hairs = mix(hairs, 0.5, far_b);
	float edge = abs(by) / bw + 0.32 * (hairs - 0.5) * (1.0 - far_b);
	float brow = (1.0 - smoothstep(0.62, 1.08, edge)) * smoothstep(-1.1, -0.72, bt + 0.15 * (hairs - 0.5)) * (1.0 - smoothstep(0.62, 0.94, bt));
	brow *= 0.7 + 0.3 * hairs;
	brow *= mix(0.68, 0.97, smoothstep(-0.95, -0.35, bt)) * mix(1.0, 0.8, smoothstep(0.55, 1.0, bt));
	c = mix(c, mix(brows_col * 1.3, brows_col * 0.85, hairs), clamp(brow, 0.0, 1.0) * 0.76);
	float wet;
	vec4 e = eye(q, side, wet, emit);
	c = mix(c, e.rgb, e.a);
	rough = mix(rough, 0.14, wet);
	spec = mix(spec, 0.5, wet);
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
	c = mix(c, lu, upper * 0.96);
	c = mix(c, ll, lower * 0.95);
	// (a beauty mark by the left corner of her mouth)
	c = mix(c, brows_col * 0.5, soft_in(length(f - vec2(0.0295, MOUTH_Y + 0.0125)) - 0.00125, 0.0003) * 0.85);
	// (the sheen on the lower lip)
	c = mix(c, vec3(1.0, 0.82, 0.88), gs(vec2(f.x + 0.003, f.y - my + 0.0036), vec2(0.0055, 0.0013)) * 0.32 * lower);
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

float vnoise1(float x) { float i = floor(x); float f = fract(x); return mix(h3(vec3(i, 9.0, 4.0)), h3(vec3(i + 1.0, 9.0, 4.0)), f * f * (3.0 - 2.0 * f)); }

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
	float metal = 0.0;
	if (part > 3.5) {
		// behind her lips: the linings wet and dark, the hollow darker the deeper it goes, the teeth, the tongue
		float y = q.y - MOUTH_Y;
		if (part < 5.5) {
			c = mix(lips_col, lips_dark_col, 0.55);
			rough = 0.35;
		} else if (part < 6.5) {
			c = mix(throat_col, lips_dark_col, 0.5 * smoothstep(0.085, 0.125, q.z));
			spec = 0.1;
		} else if (part < 7.5) {
			float gap = abs(fract(UV.x + 0.5) - 0.5);
			c = teeth_col * mix(0.62, 1.0, smoothstep(0.0055, -0.001, y)) * (1.0 - 0.14 * (1.0 - smoothstep(0.0, 0.09, gap)));
			c *= 1.0 - 0.45 * smoothstep(0.008, 0.016, abs(q.x));
			emit = c * 0.18;
			rough = 0.25;
		} else {
			c = tongue_col * mix(0.5, 1.0, smoothstep(0.105, 0.128, q.z)) * (1.0 - 0.2 * gs(vec2(q.x, 0.0), vec2(0.0016, 1.0)));
			rough = 0.3;
		}
		rim = 0.0;
	} else if (part > 2.5) {
		// the comb: brass and pearls, their reflections painted (a real mirror here would only show the flat sky)
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		float ry = reflect(-wv, wn).y;
		if (vcol.a < 0.25) {
			c = mix(stone_col * vec3(0.72, 0.74, 0.84), stone_col, smoothstep(-0.5, 0.5, ry));
			c = mix(c, vec3(0.8, 0.95, 1.0), fres * 0.5);
			emit += stone_col * 0.1;
			rough = 0.18; spec = 0.6;
		} else {
			c = mix(silver_dark_col, silver_col, smoothstep(-0.75, 0.1, ry));
			c = mix(c, silver_hi_col, smoothstep(0.0, 0.6, ry) * 0.75);
			emit += silver_col * 0.08;
			rough = 0.24; spec = 0.6; metal = 0.3;
		}
		rim = 0.1;
	} else if (part < 0.5) {
		// her skin: cool fair, as her body draws it (moon_priestess.gd), a soft neutral fill on the side away from the sun
		// (her neck is the face's skin, its warm fill too, all the way down to where the body's
		// skin takes over (~1.93, in one clean line: woman_face.gd neck_mesh; no choker since Dec 10): easing to the
		// body's fill up the neck drew a dull mauve band in shade)
		float nk = 1.0 - smoothstep(1.935, 1.95, rp.y);
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		back = vec3(0.63, 0.55, 0.5);
		if (vcol.a > 0.4 && vcol.a < 0.6) {
			// (the neck takes no shadows. Its skin is the face's own tone all the way down to the chest (Ted, Dec 9: the
			// jaw's shade painted here before, (0.86, 0.74, 0.7) deep, read as a darker, more orange band than both the face
			// and the chest, ending in a line where the body's skin takes over): only a soft, light, neutral shade just
			// under the jaw, from model y ~1.96 up (the body's skin takes over at ~1.93 .. 1.95))
			float my = PIVOT.y + (rp.y - PIVOT.y) * GROW;
			float sh = smoothstep(1.962, 1.992, my) * (0.45 + 0.55 * smoothstep(-0.03, 0.03, q.z));
			c *= mix(vec3(1.0), vec3(0.93, 0.9, 0.89), sh);
		}
		if (vcol.a > 0.75 && q.y > -0.175 && q.z > 0.02 && abs(q.x) < 0.135) {
			c = face(c, rp, rough, spec, emit);
		}
		if (q.y < -0.1 && vcol.a > 0.75) {
			c *= 1.0 - 0.08 * smoothstep(-0.215, -0.165, q.y) * smoothstep(-0.115, -0.15, q.y) * smoothstep(-0.02, 0.04, q.z) * (1.0 - nk) * smoothstep(1.95, 1.97, rp.y);
		}
		if (q.y > -0.14) {
			float az = at2(q.x, q.z);
			// (one smooth line: no jitter along it, only the finest softness of single hairs at the very edge)
			float line = hairline(az);
			float wisp = n3(vec3(az * 90.0, q.y * 400.0, 3.0));
			// (under the very edge of the hair the skin takes the hair's own tone, whole: half-way, it lay over her temples like a veil)
			float hl = smoothstep(line - 0.0025, line + 0.001, q.y + 0.0012 * (wisp - 0.5));
			c = mix(c, mix(hair_dark_col, hair_col, 0.74), hl);
		}
		// (a faint cool moonlight at her face's silhouette; the neck drawn
		// exactly as her body draws the skin it overlaps)
		c = mix(c, c * vec3(0.97, 0.99, 1.05) + vec3(0.0, 0.01, 0.03), fres * 0.35 * (1.0 - nk));
		rough = mix(rough, 0.55, nk);
		spec = mix(spec, 0.4, nk);
		rim = 0.15 * (1.0 - nk);
	} else {
		// glossy blue hair: fine strands along each lock, a cool sheen across it, light and shade in bands across the waves
		float seed = vcol.r;
		bool cap = vcol.a < 0.5;
		bool shingle = vcol.a > 0.5 && vcol.a < 0.7;
		bool fall = part > 1.5;
		// (navy at the roots, blue through the lengths, cyan at the ends: by height, the same over her head and below)
		float hy = fall ? rp.y : PIVOT.y + (rp.y - PIVOT.y) * GROW;
		vec3 hb = mix(mix(hair_dark_col, hair_col, 0.22), hair_col, smoothstep(2.27, 1.96, hy));
		hb = mix(hb, hair_tip_col, smoothstep(1.86, 1.34, hy) * 0.95);
		vec3 hd = mix(hair_dark_col, hb, 0.3 + 0.16 * smoothstep(1.7, 1.3, hy));
		vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		vec3 hc;
		float shine = 0.0;
		// the long hair down her back (bshell): ONE shell with the head's own hair, drawn by the same pattern as the
		// hair over her head (so where it comes out from under that there is nothing to see), its strands falling
		// straight below her head; the curtains in front take that look over their first few centimetres too
		bool bshell = fall && vcol.a > 0.75 && vcol.a < 0.9;
		float capw = cap || bshell ? 1.0 : (shingle ? 1.0 - smoothstep(0.2, 0.34, UV.y) : 0.0);
		vec3 hc_cap = vec3(0.0);
		// (the big set waves, all in step as a film star's are: each crest lit, each hollow deep; they lean out from her face)
		float wave_lit = 0.5 + 0.5 * sin((2.0 - rp.y) * 6.2832 / 0.25 + 7.0 * abs(rp.x) + 0.3 * sin(at2(rp.x, rp.z) * 3.0) + 0.2);
		wave_lit = wave_lit * wave_lit * (3.0 - 2.0 * wave_lit);
		float shine_cap = 0.0;
		if (capw > 0.0) {
			vec3 qc = fall ? PIVOT + (rp - PIVOT) / GROW - DC : q;
			// the hair over her head: one sleek surface, the strands drawn on it. From the parting they flow away either
			// side along great circles (round the parting's own axis PART_N: over the crown and across the forehead to
			// her right temple on the long side, down to her left ear on the short one); at the back they fall straight
			vec3 nq = unit(qc, vec3(0.0, 1.0, 0.0));
			vec3 ao = PART_A;
			vec3 bo = cross(PART_N, ao);
			float lon = at2(dot(nq, bo), dot(nq, ao));
			float latp = asin(clamp(dot(nq, PART_N), -1.0, 1.0));
			float wb = smoothstep(-0.15, -0.55, nq.z) * smoothstep(0.2, -0.2, dot(nq, PART_B) - 0.85);
			// (at the sides, where the great circles all meet over her ears, they fall straight too)
			wb = max(wb, smoothstep(0.5, 0.95, abs(latp)));
			// (below her head the shell's strands fall straight, wandering a little as they go)
			float lowr = bshell ? smoothstep(2.09, 1.97, rp.y) : (shingle ? smoothstep(2.13, 2.03, rp.y) : 0.0);
			wb = max(wb, lowr);
			float s1 = lon / 6.2832 * 300.0 + 0.9 * cos(latp * 15.0) * smoothstep(0.16, 0.42, abs(latp)) * smoothstep(1.15, 0.8, abs(latp));
			float s2 = (at2(nq.x, nq.z) / 6.2832 + 0.5) * 220.0;
			s2 += lowr * (0.25 * sin(rp.y * 23.0 + s2 * 0.11) + 0.12 * sin(rp.y * 57.0 + s2 * 0.31));
			// (the shell's S-waves, WAVE_A round her as it falls: the strands bend with them)
			s2 -= (bshell ? 1.0 : 0.0) * $WAVE_S * sin((2.0 - rp.y) * $WAVE_K) * smoothstep(1.98, 1.78, rp.y);
			float g1 = h3(vec3(floor(s1), 2.0, 5.0)) * (0.8 + 0.2 * sin(fract(s1) * 3.1416));
			float g2 = h3(vec3(floor(s2), 7.0, 1.0)) * (0.8 + 0.2 * sin(fract(s2) * 3.1416));
			g1 = mix(g1, 0.5, smoothstep(0.3, 0.9, fwidth(s1)));
			g2 = mix(g2, 0.5, smoothstep(0.3, 0.9, fwidth(s2)));
			float fine = mix(g1, g2, wb);
			// (the set waves: across the strands, from a little beside the parting down to her ears, each ridge lit from above)
			float wp = latp * 15.0 + 0.5 * sin(lon * 3.0) + (latp > 0.0 ? 0.6 : 0.0);
			float ridge = 0.5 + 0.5 * sin(wp);
			ridge = ridge * ridge * (3.0 - 2.0 * ridge);
			float won = smoothstep(0.16, 0.42, abs(latp)) * smoothstep(1.15, 0.8, abs(latp)) * (1.0 - 0.7 * lowr);
			hc_cap = mix(hd, hb, mix(0.72, 0.12 + 0.98 * ridge, won)) * (0.93 + 0.12 * fine);
			if (bshell) {
				// (light and shade in soft bands across the waves)
				hc_cap = mix(hc_cap, mix(hd, hb, 0.05 + 1.1 * wave_lit), 0.75 * smoothstep(2.0, 1.86, rp.y));
			}
			if (cap) {
				float hl0 = hairline(at2(q.x, q.z));
				// (darker just at her hairline round her face; not behind her ears, where the long hair comes out from under)
				float faceside = 1.0 - smoothstep(1.2, 1.45, abs(at2(q.x, q.z)));
				hc_cap = mix(hc_cap, mix(hd, hb, 0.6), (1.0 - smoothstep(0.004, 0.016, q.y - hl0)) * 0.7 * faceside);
			}
			float pd = abs(dot(nq, PART_N));
			float on_part = smoothstep(-0.02, 0.04, dot(cross(PART_A, nq), PART_N)) * smoothstep(-0.02, 0.04, dot(cross(nq, PART_B), PART_N));
			hc_cap = mix(hc_cap, hd, (1.0 - smoothstep(0.004, 0.03, pd)) * on_part * 0.5);
			hc_cap = mix(hc_cap, skin_col * vec3(0.84, 0.76, 0.76), (1.0 - smoothstep(0.0012, 0.004, pd)) * on_part * 0.4);
			// the sheen: a soft band across the strands (Kajiya-Kay along the flow), never a hot spot
			vec3 t1 = strand_dir(VERTEX, nv, latp);
			vec3 down = (VIEW_MATRIX * (MODEL_MATRIX * vec4(0.0, -1.0, 0.0, 0.0))).xyz;
			vec3 t2 = unit(down - nv * dot(down, nv), vec3(0.0, 1.0, 0.0));
			vec3 tf = unit(mix(t1 * sign(dot(t1, t2) + 1e-4), t2, wb), t2);
			shine_cap = (kk(tf, nv, vv, lv, -0.05, 60.0) * 0.75 + kk(tf, nv, vv, lv, 0.08, 16.0) * 0.25) * (0.75 + 0.5 * fine) * mix(1.0, 0.35 + 1.1 * ridge, won);
			if (bshell) {
				// (its ends: a little lighter)
				float along = UV.y;
				hc_cap *= 1.0 + 0.08 * smoothstep(0.5, 1.0, along);
				// (and not one blunt edge: in pointed tufts, each its own length)
				float tuft = 1.0 - abs(2.0 * fract(s2 * 0.11 + 0.35 * sin(s2 * 0.07)) - 1.0);
				if (along > mix(0.9, 1.03, tuft) - 0.03 * vnoise1(s2 * 0.1)) { discard; }
			}
		}
		if (cap || bshell) {
			hc = hc_cap;
			shine = shine_cap;
		} else {
			float along = UV.y;
			float expo;
			float s;
			if (fall && vcol.a > 0.85) {
				// the long hair's one sheet (drape_hair.gd): UV.x across it in metres (fine strands), UV2.x the wave's
				// crest (the troughs a shade deeper), its inner face a little darker
				expo = mix(0.7, 1.0, UV2.x) * (FRONT_FACING ? 1.0 : 0.9);
				s = UV.x * 230.0;
			} else if (shingle) {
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
			hc = mix(hd, hb, 0.25 + 0.75 * expo) * tone;
			hc *= 0.88 + 0.2 * strand;
			if (!fall) { hc *= 0.86 + 0.14 * smoothstep(0.0, 0.22, along); }
			hc *= mix(0.72, 1.0, expo);
			if (fall) { hc = mix(hc, hc * mix(0.58, 1.22, wave_lit), smoothstep(2.0, 1.84, rp.y)); }
			// (where the long hair grows out of the hair over her head, its strands fade in from that hair's own tone: no seam)
			if (fall && vcol.a > 0.85) { hc = mix(mix(hd, hb, 0.8) * 0.97, hc, smoothstep(0.0, 0.09, along)); }
			vec3 tn = strand_dir(VERTEX, nv, along);
			shine = (kk(tn, nv, vv, lv, -0.06, 110.0) * 0.75 + kk(tn, nv, vv, lv, 0.1, 26.0) * 0.32) * (0.6 + 0.5 * strand) * expo * (fall ? mix(1.0, 0.25 + 1.3 * wave_lit, smoothstep(2.0, 1.84, rp.y)) : 1.0);
			hc = mix(hc, hc_cap, capw);
			shine = mix(shine, shine_cap, capw);
		}
		hc += hair_light_col * shine * 0.62;
		c = min(hc, vec3(0.92, 0.97, 1.0));
		// (the gloss is the strands' sheen above: the plain specular kept low and broad, or the sun made a white spot)
		rough = cap || bshell ? 0.5 : 0.44;
		spec = cap || bshell ? 0.16 : 0.24;
		back = hb * 0.25;
		// (a little light of her own, so the hair in shade behind her neck is still blue)
		emit = c * 0.16;
		rim = 0.32;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2)) + pow(inner, vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
	METALLIC = metal;
}
"""
