# The Harpist's head (her character is scripts/tall/harpist.gd: a Grecian angel with a golden lap harp). Started from the
# Rainbow Keeper's original head, which Ted kept "for another angel skin in the future"
# (archive/rainbow_keeper_head_original.gd: read its notes; the face is woman_face.gd's, the hairline, shell and
# long-hair tools glass_saint_head.gd's). What is hers:
#   - the colours: honey blonde at the roots running to pale blonde ends (no rainbow tips), sky-blue eyes, soft rose lips;
#   - calmer than the Keeper: a small, dreamy smile;
#   - her hair is swept to her RIGHT, away from the harp: long waves over the right shoulder in front, all of it behind
#     her shoulder on the left, where the harp leans;
#   - a gold laurel band round her head, leaves running forward to meet at her brow, with small ivory and rose roses
#     (_laurel_mesh, its own mesh and shader). It is in hull(), so a circlet from another set goes round it.
# Model space at rest: KayKit units, +Z her front, +X her left.
#
#   add(sk, role, palette)  face, neck, hair and laurel on the skeleton (palette overrides PALETTE keys)
#   hull()                  head and hair points above y 1.97 in head-bone space (crowns fit to it)
#   NECK                    the neck table (the same as tall_figure.gd's: her torso is fitted round it)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const TH = preload("res://scripts/tall/trim_hidden.gd")
const WF = preload("res://scripts/tall/woman_face.gd")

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
	"skin": "#f6d9c6",
	"hair": "#f6e9cd", "hair_dark": "#cfb084", "hair_light": "#fffaf0", "hair_gold": "#fcf2dc",
	"eyes": "#74b8e6", "eyes_ring": "#2a5478", "amber": "#dfe9c0",
	"brows": "#b78f62", "lashes": "#38241a", "lids": "#e2a596",
	"lips": "#e59a9e", "lips_dark": "#b56c74", "blush": "#f8a8a8",
	"freckle": "#c47a52",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_HAIR := 1.0      # the under-layer and the locks over her head (design space, grown)
const P_FALL := 2.0      # the long hair: down her back and in front of her shoulders (model space, not grown)

const EYE := WF.EYE    # an eye's middle from DC (x out from the nose)
const EYE_W := 0.0272                    # an eye's half width (large)
const PART_X := 0.036                    # her soft side parting, on her left
const NOSE_Y := WF.NOSE_Y
const MOUTH_Y := WF.MOUTH_Y
const MOUTH_W := 0.0232
const SMILE := 0.0064
const CHIN_Y := WF.CHIN_Y

# The hairline: its height (from DC) by the SIGNED angle round the head (0 the front, + her left, - her right, +-PI the
# back), one smooth curve through every row (K.curve, the same sum in the shader's `hairline`). Highest just by her
# parting on her left; on her right it sweeps steadily down across the corner of her forehead and over the temple
# (the long side of the parting); down the sides of her face (the hair covers her ears), low at the nape. A row past
# each end of +-PI keeps the curve smooth across the back. (It was a smoothstep per row plus a separate sweep: each
# row stalled the line and the two together dipped and rose again at her right temple: a notch.)
const HAIRLINE := [[-4.08, -0.085], [-3.1416, -0.092], [-2.2, -0.085], [-1.75, -0.07], [-1.45, -0.052], [-1.25, -0.03],
		[-1.05, -0.004], [-0.85, 0.026], [-0.65, 0.05], [-0.4, 0.07], [-0.2, 0.085], [0.0, 0.095], [0.3, 0.097], [0.55, 0.083],
		[0.72, 0.06], [0.88, 0.032], [1.05, 0.0], [1.25, -0.028], [1.45, -0.052], [1.75, -0.07], [2.2, -0.085], [3.1416, -0.092],
		[4.08, -0.085]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var _r := role
	var one := material(false, palette)
	# (the lower face casts no shadow on the neck and the chest under it: woman_face.gd put_skin)
	WF.put_skin(sk, "HarpistHead_Skin", _skin_mesh(), one)
	K.put(sk, "HarpistHead_Neck", _neck_mesh(), material(false, palette, true))
	K.put(sk, "HarpistHead_Hair", _hair_mesh(), one)
	K.put(sk, "HarpistHead_Fall", _fall_mesh(), material(true, palette))
	K.put(sk, "HarpistHead_Laurel", _laurel_mesh(), laurel_material())


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for m in [_skin_mesh(), _neck_mesh(), _hair_mesh(), _fall_mesh(), _laurel_mesh()]:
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


# The head's surface the way `d` points (from DC): the women's shared skull and face (woman_face.gd), its lips and
# lids shaped to her own mouth and eyes.
const FACE := {"mouth_w": MOUTH_W, "smile": SMILE, "eye_w": EYE_W, "cheeks": 1.0, "nose": 0.7}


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
	b.paint(Color(1, 1, 1), P_SKIN)
	WF.shell(b, 52, 56, FACE, DC)
	_grow(b, 0)
	# (what lies well under the hair over her head is never seen)
	_cache["skin"] = TH.cull(_renormal(b.commit()), func(_c: Vector3, _part: float, cs: Array) -> bool:
		return cs.all(func(p: Vector3) -> bool:
			var q := PIVOT + (p - PIVOT) / GROW - DC
			return q.y > _hairline(q) + 0.03))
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
	for i in 15:
		ys.append(1.9 + 0.004 * i)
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
		for j in 28:
			var a := TAU * j / 28.0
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
	_cap(b, 16, 80)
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


# How far back her back goes at x across and height y (the figure's own surface; past its side, its side's).
static func _back_z(x: float, y: float) -> float:
	var iy := clampi(roundi((y - 1.4) / 0.01), 0, 47)
	if not _cache.has("back_z"):
		_cache["back_z"] = {}
	var tab: Dictionary = _cache["back_z"]
	if not tab.has(iy):
		var row := PackedVector2Array()
		for k in 91:
			var p := F.torso_point(1.4 + 0.01 * iy, PI * 1.5 + PI * 0.5 * k / 90.0, 1.0)
			row.append(Vector2(absf(p.x), p.z))
		tab[iy] = row
	var row: PackedVector2Array = tab[iy]
	for k in row.size() - 1:
		if row[k + 1].x >= x:
			return lerpf(row[k].y, row[k + 1].y, clampf((x - row[k].x) / maxf(row[k + 1].x - row[k].x, 1e-5), 0.0, 1.0))
	return row[row.size() - 1].y


# Hair at her back kept `clr` behind her: it is drawn back gradually from under her ear, before it reaches her shoulder,
# so it falls behind it in one line (pushed straight out from her instead, it jumped sideways over the shoulder's top).
static func _behind(p: Vector3, clr: float) -> Vector3:
	var w := smoothstep(1.99, 1.885, p.y)
	if w <= 0.0:
		return p
	return Vector3(p.x, p.y, minf(p.z, lerpf(p.z, _back_z(minf(absf(p.x), 0.14), minf(p.y, 1.87)) - clr, w)))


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
	var an := a * lerpf(1.0, 0.5, smoothstep(2.0, 1.86, y))
	dir = Vector3(sin(PI - an), 0, cos(PI - an))
	var k := smoothstep(FALL_Y, 1.8, y)
	var r := lerpf(r0, Vector2(dir.x * 0.19, dir.z * 0.112).length() + lerpf(0.062, 0.03, smoothstep(1.85, 1.6, y)), k) + out
	var p := Vector3(dir.x * r, y, HEAD_C.z * (1.0 - k) + dir.z * r)
	return _behind(p, 0.028 + out)


static func _fall_mesh() -> ArrayMesh:
	if _cache.has("fall"):
		return _cache["fall"]
	var b := K.Bag.new()
	b.use(_fall_weights)
	# The under-sheet: the hair beneath, between the locks lying over it, from under the crown to her shoulder blades.
	b.paint(Color(0.3, 0, 0, 1.0), P_FALL)
	var rows := []
	var n := 14
	var nr := 12
	for i in nr:
		var y := lerpf(2.17, 1.6, float(i) / (nr - 1))
		var spread := lerpf(1.9, 1.3, smoothstep(2.1, 1.8, y))
		var outer := []
		var inner := []
		for j in n:
			var a := lerpf(-spread, spread, float(j) / (n - 1))
			# (its top sunk into the hair over her head: no ledge across the back of it)
			var p := _back_at(y, a, lerpf(-0.012, 0.0, smoothstep(2.11, 2.03, y)))
			var dvv := Vector2(p.x, p.z - lerpf(HEAD_C.z, 0.0, smoothstep(FALL_Y, 1.8, y))).normalized()
			var th := lerpf(0.03, 0.01, smoothstep(1.75, 1.6, y))
			outer.append(p)
			inner.append(p - Vector3(dvv.x, 0.0, dvv.y) * th)
		inner.reverse()
		rows.append(outer + inner)
	b.tube(rows, false, [], true)
	# Down her back: a few full, round locks in long S-waves, all coming out from under the hair over her head on one
	# line (the laurel lies along it). Neighbours wave nearly in step, a little later one after the other, so the waves
	# run across the whole fall; the second layer lies in the gaps of the first.
	for layer in 2:
		var cnt := 7 if layer == 0 else 4
		for k in cnt:
			var seed := K.hash1(k * 5.3 + layer * 11.1 + 4.0)
			var spread := 1.3 if layer == 0 else 0.72
			var a0 := lerpf(-spread, spread, float(k) / (cnt - 1)) + 0.06 * (seed - 0.5)
			var y0 := 2.115
			var y1 := 1.462 + 0.06 * pow(absf(a0) / 1.3, 2.0) + 0.014 * seed + 0.03 * layer
			# (toward their ends the locks gather in three, and each three curl round together)
			var mid := 0.82 * signf(a0) if absf(a0) > 0.42 else 0.0
			var pts := []
			for i in 25:
				var t := float(i) / 24.0
				var y := lerpf(y0, y1, t)
				var amp := WAVE * smoothstep(2.05, 1.84, y)
				var ph := _wave(y) + a0 * 0.8 + 0.5 * (seed - 0.5) + 0.9 * layer
				var tog := smoothstep(0.5, 1.0, t)
				var a := lerpf(a0, mid, 0.42 * tog) + amp / 0.2 * (1.0 + 0.35 * tog) * sin(ph - 0.5 * (a0 - mid) * tog)
				var p := _back_at(y, a, lerpf(-0.024, 0.009 + 0.012 * layer, smoothstep(0.0, 0.2, t)) + 0.45 * amp * (1.0 + cos(ph)))
				# (the ends turn in, soft)
				var dvv := Vector2(p.x, p.z).normalized()
				p -= Vector3(dvv.x, 0.0, dvv.y) * 0.016 * pow(smoothstep(0.72, 1.0, t), 1.5)
				pts.append(p)
			_smooth_path(pts, 2)
			_lock(b, pts, Vector3(sin(PI - a0), 0, cos(PI - a0)), lerpf(0.08, 0.096, seed) * (1.0 - 0.18 * layer), lerpf(0.04, 0.047, 1.0 - seed), seed)
	# In front: on her right one full mass falls from her temple over the shoulder onto her chest; on her left, where the
	# harp leans, the hair lies along her cheek and jaw, close beside her neck, and goes back behind the shoulder.
	for e: Array in SIDES:
		var side: float = e[0]
		var seed := K.hash1(float(e[2]) * 13.0 + side * 7.7)
		var g0: Array = e[1]
		var path := []
		var raw := K.spline(g0, 24)
		var np := raw.size()
		var facing: Vector3 = e[3]
		facing = Vector3(facing.x * side, facing.y, facing.z).normalized()
		var lat := Vector3.UP.cross(facing).normalized()
		var wide: float = e[4]
		var thick: float = e[5]
		var prev_z := -1.0
		for i in np:
			var t := float(i) / (np - 1)
			var q: Vector3 = raw[i]
			q.x *= side
			var amp := WAVE * float(e[6]) * smoothstep(2.05, 1.86, q.y)
			var ph := _wave(q.y) + float(e[2])
			q += lat * amp * sin(ph) + facing * amp * 0.45 * (1.0 + cos(ph))
			if (e[3] as Vector3).z < -0.4:
				q = _behind(q, 0.012 + thick * 0.5)
			else:
				q = _clear(q, (0.027 if q.z > 0.0 else 0.012) + thick * 0.5)      # (over the gown's deep neckline fold)
			q = _on_head(q, lerpf(-0.022, thick * 0.34, smoothstep(0.0, 0.24, t)), smoothstep(2.0, 2.08, q.y))
			# (below the bust's fullest it hangs from there, not back in under it)
			if q.y < 1.64 and q.z > 0.05 and q.z < prev_z - 0.003:
				q.z = prev_z - 0.003
			prev_z = q.z
			path.append(q)
		_smooth_path(path, 3)
		_lock(b, path, facing, wide, thick, seed)
	_cache["fall"] = _one_mass(_renormal(b.commit()))
	return _cache["fall"]


# The same, and near its root (k 1) held to just that far out: every lock comes out from under the hair over her head.
static func _on_head(q: Vector3, need: float, k: float) -> Vector3:
	var p := _off_head(q, need)
	if k <= 0.0:
		return p
	var cp := _cap_at(q.y, atan2(q.x, q.z - HEAD_C.z))
	var v := Vector2(q.x, q.z - HEAD_C.z).normalized() * (Vector2(cp.x, cp.z - HEAD_C.z).length() + need)
	return p.lerp(Vector3(v.x, q.y, v.y + HEAD_C.z), k)


const WAVE := 0.025                      # how far her waves swing


# The waves' phase at height y: two and a half bends from her jaw to the ends.
static func _wave(y: float) -> float:
	return (2.03 - y) * TAU / 0.235


# [side, guide points (on her left, mirrored by side), where in the wave, facing, width, thickness, how much of the wave]
const SIDES := [
	[-1.0, [Vector3(0.088, 2.135, 0.056), Vector3(0.112, 2.1, 0.06), Vector3(0.112, 2.03, 0.062), Vector3(0.1, 1.96, 0.07), Vector3(0.098, 1.88, 0.094),
			Vector3(0.098, 1.8, 0.124), Vector3(0.094, 1.72, 0.146), Vector3(0.09, 1.65, 0.154), Vector3(0.084, 1.585, 0.154)], 0.0, Vector3(0.55, 0, 1), 0.066, 0.036, 1.1],
	[-1.0, [Vector3(0.098, 2.135, 0.03), Vector3(0.126, 2.09, 0.034), Vector3(0.13, 2.02, 0.036), Vector3(0.124, 1.95, 0.048), Vector3(0.128, 1.88, 0.076),
			Vector3(0.132, 1.8, 0.104), Vector3(0.128, 1.72, 0.126), Vector3(0.12, 1.65, 0.134), Vector3(0.112, 1.6, 0.134)], 0.5, Vector3(0.8, 0, 0.8), 0.068, 0.038, 1.15],
	[-1.0, [Vector3(0.1, 2.135, 0.0), Vector3(0.132, 2.08, 0.004), Vector3(0.136, 2.0, 0.004), Vector3(0.13, 1.93, 0.018), Vector3(0.146, 1.87, 0.05),
			Vector3(0.156, 1.79, 0.082), Vector3(0.152, 1.71, 0.1), Vector3(0.144, 1.645, 0.106)], 1.0, Vector3(1, 0, 0.5), 0.064, 0.036, 1.05],
	[-1.0, [Vector3(0.094, 2.135, -0.03), Vector3(0.122, 2.07, -0.046), Vector3(0.12, 1.99, -0.07), Vector3(0.114, 1.92, -0.098), Vector3(0.116, 1.84, -0.12),
			Vector3(0.12, 1.75, -0.128), Vector3(0.118, 1.66, -0.13), Vector3(0.108, 1.57, -0.13)], 1.4, Vector3(1, 0, -0.45), 0.074, 0.038, 0.9],
	[1.0, [Vector3(0.086, 2.135, 0.058), Vector3(0.108, 2.1, 0.06), Vector3(0.106, 2.035, 0.052), Vector3(0.09, 1.975, 0.03), Vector3(0.082, 1.93, -0.008),
			Vector3(0.094, 1.885, -0.06), Vector3(0.106, 1.81, -0.108), Vector3(0.108, 1.72, -0.126), Vector3(0.102, 1.63, -0.13), Vector3(0.096, 1.55, -0.13)], 0.3, Vector3(1, 0, 0.1), 0.07, 0.036, 0.7],
	[1.0, [Vector3(0.1, 2.135, 0.016), Vector3(0.128, 2.09, 0.014), Vector3(0.126, 2.02, 0.004), Vector3(0.112, 1.955, -0.02), Vector3(0.112, 1.9, -0.06),
			Vector3(0.126, 1.83, -0.108), Vector3(0.132, 1.74, -0.126), Vector3(0.126, 1.65, -0.13), Vector3(0.118, 1.57, -0.13)], 0.9, Vector3(1, 0, -0.35), 0.076, 0.04, 0.85],
]


# One lock: a full oval along the path, `wide` across and `thick` out from her (facing), slim where it comes out from
# under the hair over her head, fullest half way, easing to a soft rounded point.
static func _lock(b, pts: Array, facing: Vector3, wide: float, thick: float, seed: float) -> void:
	var path := K.spline(pts, 20)
	var pc := path.size()
	b.group()
	b.paint(Color(seed * 0.2 if seed < 0.5 else 0.5 + 0.5 * seed, 0, 0, 1.0), P_FALL)
	var fr: Array = K.frames(path, facing)
	var rings := []
	for i in pc:
		var t := float(i) / (pc - 1)
		var end := 1.0 - pow(smoothstep(0.46, 1.0, t), 1.7)
		var w := wide * lerpf(0.72, 1.0, smoothstep(0.0, 0.35, t)) * lerpf(0.09, 1.0, end)
		var h := thick * lerpf(0.45, 1.0, smoothstep(0.0, 0.25, t)) * lerpf(0.16, 1.0, end)
		var ring := []
		for j in 7:
			var an := TAU * j / 7.0
			ring.append((path[i] as Vector3) + (fr[i][0] as Vector3) * cos(an) * w * 0.5 + (fr[i][1] as Vector3) * sin(an) * h * 0.5)
		rings.append(ring)
	# (with a seam: without one the strands drawn round it ran all the way back in its last face, a dotted stripe)
	b.tube(rings, true, [], true)


# No side wall of a lock down her back may turn its normal toward her front (the sun from there drew bright ticks
# between them): those are eased round to face out; the rest keep their roundness, which is what shows the waves.
static func _one_mass(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		if v[i].z > -0.02:
			continue
		var out := Vector3(v[i].x * 0.7, 0.0, v[i].z - 0.02).normalized()
		var k := n[i].dot(out)
		if k < 0.4:
			n[i] = (n[i] + out * minf(0.45 - k, 1.6)).normalized()
	arr[Mesh.ARRAY_NORMAL] = n
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return r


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
	return K.material("harpist_head" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + _code(), params)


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
// the pale ends: from TIP_Y0 (none) down to TIP_Y1 (full), model height
const float TIP_Y0 = 2.0;
const float TIP_Y1 = 1.5;

vec3 unit(vec3 v, vec3 fb) { float l2 = dot(v, v); return l2 > 1e-20 ? v * inversesqrt(l2) : fb; }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

void vertex() {
	part = CUSTOM0.w;
	// (the long hair and the neck: built where they are, not grown)
	bool model_space = (part > 1.5 && part < 2.5) || (part < 0.5 && COLOR.a < 0.75);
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
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) + 0.0100 * pw(k, 0.66) * (1.0 - 0.14 * t); }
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
		vec3 white = vec3(0.935, 0.950, 0.940) * (1.0 - 0.22 * smoothstep(0.3, 1.0, abs(t)));
		white = mix(white, vec3(0.88, 0.66, 0.64), (1.0 - smoothstep(0.0, 0.0035, abs(q.x + W * 0.93) + abs(q.y - tilt(-1.0)) * 0.6)) * 0.55);
		vec2 ic = vec2(0.0001, 0.0001);
		vec2 iq = (q - ic) / vec2(0.0158, 0.0158);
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
		col *= mix(vec3(1.0), vec3(0.72, 0.66, 0.65), smoothstep(-0.0038, 0.0, q.y - up));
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
	float m = exp(-pow(abs(band_y / 0.011), 2.0)) * (1.0 - smoothstep(0.066, 0.082, ax));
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
	// (no contour painted under the cheekbones: it read as gaunt)
	// light: the forehead, the bridge of the nose, high on the cheekbones, the bow of the lip, the chin
	c = mix(c, c * 1.07 + vec3(0.03, 0.022, 0.015), gs(vec2(f.x, f.y - 0.058), vec2(0.03, 0.022)) * 0.4);
	c = mix(c, c * 1.08 + vec3(0.03, 0.025, 0.02), gs(vec2(f.x, f.y + 0.006), vec2(0.0034, 0.022)) * 0.45);
	c = mix(c, c * 1.07 + vec3(0.03, 0.022, 0.016), gs(vec2(f.x, f.y - NOSE_Y), vec2(0.0035, 0.003)) * 0.4);
	c = mix(c, c * 1.08 + vec3(0.035, 0.026, 0.018), gs(vec2(ax - 0.064, f.y + 0.004), vec2(0.014, 0.005)) * 0.35);
	c = mix(c, c * 1.05 + vec3(0.025), gs(vec2(f.x, f.y - CHIN_Y + 0.003), vec2(0.012, 0.008)) * 0.35);
	// round rosy cheeks on the apples (where a smile lifts them, below the eyes' shade), a touch over the nose
	float bl = gs(vec2(ax - 0.05, f.y + 0.024), vec2(0.019, 0.015));
	c = mix(c, blush_col, bl * 0.3);
	c = mix(c, blush_col, gs(vec2(f.x, f.y - NOSE_Y - 0.004), vec2(0.014, 0.008)) * 0.06);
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
	float arch = 0.0062 * exp(-pw((bt - 0.18) / 0.85, 2.0)) - 0.0026 * smoothstep(0.5, 1.1, bt) + 0.0014 * smoothstep(-0.4, -1.0, bt);
	float by = bq.y - arch;
	float bw = mix(0.0040, 0.0009, smoothstep(-0.3, 1.05, bt)) * (0.72 + 0.28 * smoothstep(-1.08, -0.6, bt));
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
	c = mix(c, mix(brows_col * 1.3, brows_col * 0.85, hairs), clamp(brow, 0.0, 1.0) * 0.74);
	float wet;
	vec4 e = eye(q, side, wet, emit);
	c = mix(c, e.rgb, e.a);
	rough = mix(rough, 0.16, wet);
	spec = mix(spec, 0.5, wet);
	// (no freckles: freckles() is kept from the Saint's head, unused)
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
		// her skin: warm pale, as her body draws it (glass_saint.gd), a soft warm fill on the side away from the sun
		// (the face's fill all the way down the neck: her body's skin eases to this same fill up her chest and neck, so
		// face, neck and chest share one shade tone; Dec 9)
		float nk = 1.0 - smoothstep(1.952, 1.995, rp.y);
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
		// (a faint warm glow at her face's silhouette: the light through her glass halo behind her; the neck drawn
		// exactly as her body draws the skin it overlaps)
		c = mix(c, c * vec3(1.06, 1.0, 0.9) + vec3(0.03, 0.02, 0.0), fres * 0.35 * (1.0 - nk));
		rough = mix(rough, 0.55, nk);
		spec = mix(spec, 0.4, nk);
		rim = 0.15 * (1.0 - nk);
	} else {
		// glossy auburn hair: fine strands along each lock, each lock its own tone, a warm sheen across it; lighter
		// strawberry-gold coming up through the lengths toward the ends
		// (each lock's own number, snapped to the 8 bits it is stored in: it reached the pixels with tiny differences, and
		// where a strand's hash fell next to a whole number they flipped it dot by dot between pale and honey)
		float seed = floor(vcol.r * 255.0 + 0.5) / 255.0;
		bool cap = vcol.a < 0.5;
		bool shingle = vcol.a > 0.5 && vcol.a < 0.7;
		bool fall = part > 1.5;
		vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		vec3 hc;
		float shine = 0.0;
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
			hc = mix(hair_dark_col, hair_col, 0.74) * (0.82 + 0.26 * fine);
			float hl0 = hairline(at2(q.x, q.z));
			hc = mix(hc, mix(hair_dark_col, hair_col, 0.55) * 0.93, (1.0 - smoothstep(0.004, 0.016, q.y - hl0)) * 0.7);
			float pd = abs(dot(nq, PART_N));
			float on_part = smoothstep(-0.02, 0.04, dot(cross(PART_A, nq), PART_N)) * smoothstep(-0.02, 0.04, dot(cross(nq, PART_B), PART_N));
			hc = mix(hc, hair_dark_col, (1.0 - smoothstep(0.004, 0.034, pd)) * on_part * 0.65);
			hc = mix(hc, skin_col * vec3(0.8, 0.66, 0.6), (1.0 - smoothstep(0.0012, 0.004, pd)) * on_part * 0.4);
			// (one soft band round the crown of her head, broken only by the strands: the sheen worked out from the flow of
			// the strands had a hard edge where the flow turns)
			float ring = (nq.y - 0.76 + 0.05 * (fine - 0.5)) / 0.15;
			shine = 0.3 * exp(-ring * ring) * (0.7 + 0.6 * fine) * smoothstep(0.05, 0.75, ndv);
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
				s = UV.x * (vcol.r > 0.25 && vcol.r < 0.35 ? 120.0 : 56.0);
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
			float tone = 0.86 + 0.2 * h3(vec3(seed * 17.0, 3.0, 1.0));
			hc = mix(hair_dark_col, hair_col, 0.55 + 0.45 * expo) * tone;
			hc *= 0.88 + 0.2 * strand;
			if (fall) {
				// (broad strands, some paler and some honey, running with the waves)
				float br = UV.x * 9.0 + wob * 0.6 + seed * 5.0;
				float bi = floor(br);
				float bs = mix(h3(vec3(bi, seed * 31.0, 9.0)), h3(vec3(bi + 1.0, seed * 31.0, 9.0)), smoothstep(0.35, 1.0, fract(br)));
				hc = mix(hc, hair_dark_col * 0.98, smoothstep(0.58, 0.9, bs) * 0.5);
				hc = mix(hc, hair_light_col * 0.97, smoothstep(0.42, 0.1, bs) * 0.4);
			}
			if (!fall) { hc *= 0.86 + 0.14 * smoothstep(0.0, 0.22, along); }
			hc *= mix(0.72, 1.0, expo);
			vec3 tn = strand_dir(VERTEX, nv, along);
			shine = (kk(tn, nv, vv, lv, -0.06, 110.0) * 0.75 + kk(tn, nv, vv, lv, 0.1, 26.0) * 0.32) * (0.6 + 0.5 * strand) * expo;
		}
		// honey at the roots running to pale blonde toward the ends, each strand keeping its own light and shade
		float tip = fall ? smoothstep(TIP_Y0, TIP_Y1, rp.y) : 0.0;
		float lum = clamp(dot(hc, vec3(0.333)) / max(dot(hair_col, vec3(0.333)), 0.01), 0.5, 1.12);
		hc = mix(hc, hair_gold_col * lum, tip * 0.45);
		hc += hair_light_col * shine * 0.42;
		c = min(hc, vec3(0.97, 0.93, 0.86));
		// (the gloss is the strands' sheen above: the plain specular kept low and broad, or the sun made a white spot)
		rough = cap ? 0.5 : 0.44;
		spec = cap ? 0.16 : 0.24;
		back = vec3(0.58, 0.48, 0.34);
		// (its own warm light in the shade, or the sky's blue turned the blonde there to khaki)
		inner = c * vec3(0.4, 0.35, 0.26) ;
		rim = cap ? 0.08 : 0.18;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2)) + pow(max(inner, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""


# ================================================================ the laurel band

# Where the band lies on her hair, a round from her front (+ her left): a line a little over the hairline at her brow,
# dipping behind her head.
static func _band_dir(a: float) -> Vector3:
	var e := lerpf(0.5, 0.2, smoothstep(0.3, 2.6, absf(a)))
	return Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e))


static func _band_pt(a: float, lift := 0.0, up := 0.0) -> Vector3:
	var d := _band_dir(a)
	if up != 0.0:
		d = (d + Vector3.UP * up).normalized()
	return grow(_over(d, lift))


# [out from the hair, along the band toward her front, up across it] at a.
static func _band_frame(a: float) -> Array:
	var t := (_band_pt(a - 0.02) - _band_pt(a + 0.02)).normalized() * (1.0 if a >= 0.0 else -1.0)
	var u := _band_pt(a, 0.0, 0.06) - _band_pt(a, 0.0, -0.06)
	u = (u - t * u.dot(t)).normalized()
	var o := t.cross(u).normalized()
	if o.dot(_band_pt(a) - HEAD_C) < 0.0:
		o = -o
	return [o, t, u]


# A laurel leaf from p along dir, its face to n: a folded vane with thickness enough to be seen edge on.
static func leaf(b, p: Vector3, dir: Vector3, n: Vector3, len: float, w: float, bend := 0.25) -> void:
	dir = dir.normalized()
	var sd := n.cross(dir).normalized()
	var nn := dir.cross(sd).normalized()
	if nn.dot(n) < 0.0:
		nn = -nn
	b.group()
	var rings := []
	for e: Array in [[0.0, 0.2], [0.33, 0.95], [0.7, 0.78], [1.0, 0.04]]:
		var t: float = e[0]
		var hw: float = w * float(e[1])
		var c := p + dir * len * t + nn * len * bend * sin(t * PI * 0.62)
		rings.append([c - sd * hw - nn * 0.0002, c + nn * (0.0011 + 0.16 * hw), c + sd * hw - nn * 0.0002, c - nn * 0.0012])
	b.tube(rings, false)


# A small rose facing n: a bud and three rounds of cupped petals. COLOR.r how far out (its paint), COLOR.g its kind.
static func rose(b, c: Vector3, n: Vector3, r: float, kind: float, turn := 0.0) -> void:
	n = n.normalized()
	var ax := (Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).cross(n).normalized()
	var ay := n.cross(ax).normalized()
	for ring: Array in [[5, 1.0, 0.95, 0.05, 0.0], [4, 0.66, 0.8, 0.3, 0.5], [3, 0.38, 0.6, 0.5, 0.2]]:
		var cnt: int = ring[0]
		for k in cnt:
			var a: float = TAU * (k + float(ring[4])) / cnt + turn
			var out := ax * cos(a) + ay * sin(a)
			var sd := n.cross(out).normalized()
			b.group()
			var rows := []
			var uvs := []
			for i in 3:
				var t := float(i) / 2.0
				var row := []
				var uvr := []
				for j in 4:
					var v := float(j) / 1.5 - 1.0
					var hw: float = r * float(ring[2]) * (0.35 + 0.65 * sin(PI * (0.15 + 0.6 * t)))
					var rad: float = r * float(ring[1]) * (0.12 + 0.88 * t)
					var q := c + out * rad * (1.0 - 0.22 * v * v) + sd * hw * v
					q += n * r * (float(ring[3]) + 0.55 * pow(t, 0.7) - 0.32 * smoothstep(0.6, 1.0, t) * float(ring[1]) + 0.12 * v * v)
					row.append(q)
					uvr.append(Vector2(v, t))
				rows.append(row)
				uvs.append(uvr)
			b.paint(Color(float(ring[1]), kind, 0.0), 1.0)
			b.grid(rows, func(p: Vector3) -> Vector3: return n + (p - c).normalized() * 0.5, false, uvs)
	b.group()
	b.paint(Color(0.12, kind, 0.0), 1.0)
	b.blob(c + n * r * 0.55, 4, 7, func(d: Vector3) -> Vector3: return d * r * 0.3)


const ROSES := [[0.0, 0.0165, 0.0], [0.3, 0.0125, 1.0], [-0.3, 0.0125, 1.0], [0.98, 0.0135, 0.0], [-0.98, 0.0135, 0.0],
		[1.32, 0.0105, 1.0], [-1.32, 0.0105, 1.0]]


static func _laurel_mesh() -> ArrayMesh:
	if _cache.has("laurel"):
		return _cache["laurel"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	# the twig all round
	b.paint(Color(1, 1, 1), 0.0)
	b.group()
	var path := []
	for i in 37:
		path.append(_band_pt(TAU * i / 36.0 - PI, 0.0035))
	b.round_tube(path, Vector3.UP, 4, func(_t: float) -> float: return 0.0026, false)
	# the leaves, in pairs, pointing forward from the back of her head to her brow on both sides
	for side: float in [-1.0, 1.0]:
		var n := 14
		for i in n:
			var a := side * lerpf(3.0, 0.16, float(i) / (n - 1))
			var f := _band_frame(a)
			var o: Vector3 = f[0]
			var t: Vector3 = f[1]
			var u: Vector3 = f[2]
			var p := _band_pt(a, 0.0045)
			for k: float in [-1.0, 1.0]:
				var sz := lerpf(0.035, 0.041, K.hash1(i * 3.0 + k + side * 5.0))
				b.paint(Color(0.5 + 0.5 * k, K.hash1(i * 7.0 + k), 1.0), 0.0)
				leaf(b, p + u * k * 0.0015, t * 0.86 + u * k * 0.52 + o * (0.1 + 0.05 * k), o, sz, 0.0078, 0.14)
	for r: Array in ROSES:
		var f := _band_frame(float(r[0]) if absf(float(r[0])) > 0.01 else 0.03)
		rose(b, _band_pt(float(r[0]), 0.006), f[0], float(r[1]), float(r[2]), float(r[0]) * 3.0)
	_cache["laurel"] = b.commit()
	return _cache["laurel"]


static func laurel_material() -> ShaderMaterial:
	return K.material("harpist_laurel", LAUREL_SHADER, {"gold_col": Color("#f3b63e").linear_to_srgb(),
			"gold_dark_col": Color("#8a5a18").linear_to_srgb(), "gold_hi_col": Color("#fff0c0").linear_to_srgb(),
			"ivory_col": Color("#fff3e2").linear_to_srgb(), "rose_col": Color("#f3a7a0").linear_to_srgb(),
			"rose_dark_col": Color("#cf6f6c").linear_to_srgb()})


const LAUREL_SHADER := """
shader_type spatial;
render_mode diffuse_burley, cull_disabled;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 gold_hi_col; uniform vec3 ivory_col; uniform vec3 rose_col;
uniform vec3 rose_dark_col;
varying float part;
varying vec4 vcol;
void vertex() { part = CUSTOM0.w; vcol = COLOR; }
void fragment() {
	vec3 nv = dot(NORMAL, NORMAL) > 1e-12 ? normalize(NORMAL) : vec3(0.0, 0.0, 1.0);
	NORMAL = nv;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz);
	vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float env = smoothstep(-0.45, 0.75, reflect(-wv, wn).y);
	if (part < 0.5) {
		vec3 c = mix(gold_col, gold_hi_col, 0.34 * env) * (0.76 + 0.3 * env) * (0.92 + 0.14 * vcol.g);
		c = mix(c, gold_dark_col, (1.0 - smoothstep(0.0, 0.3, UV.y)) * 0.35 * vcol.b);
		ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
		METALLIC = 0.42;
		ROUGHNESS = 0.3;
		SPECULAR = 0.55;
		EMISSION = ALBEDO * (0.14 + 0.1 * env);
	} else {
		// a rose: ivory or blush, deeper in its heart and at each petal's root
		vec3 base = mix(ivory_col, rose_col, vcol.g);
		vec3 deep = mix(rose_col * 0.95, rose_dark_col, vcol.g);
		vec3 c = mix(deep, base, clamp(0.15 + 0.75 * vcol.r + 0.35 * (UV.y - 0.5), 0.0, 1.0));
		c = mix(c, vec3(1.0, 0.97, 0.92), smoothstep(0.75, 1.0, UV.y) * 0.35);
		ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
		ROUGHNESS = 0.7;
		SPECULAR = 0.25;
		BACKLIGHT = pow(max(base * 0.4, vec3(0.0)), vec3(2.2));
	}
}
"""
