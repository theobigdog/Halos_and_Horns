# The Valkyrie's head (her character is scripts/tall/valkyrie.gd). Started from moon_priestess_head.gd (one smooth hairline
# curve shared by mesh and shader, one shell of hair over the head, one sheet down her back), every piece skinned by tall_kit.gd's
# Bag. Model space at rest: KayKit units, +Z her front, +X her left.
#
# The face (sure of herself, about to sing): white skin; bright blue eyes, a pale ring round the pupil; brows a darker blue than
# her hair, straighter and lower than the others'; a touch of ice blue on the lids; cool rose lips, closed in the start of a smile;
# the shared women's face (woman_face.gd: soft U chin).
# The hair: blue, deep in the folds and ice blue where the light runs along it, from a center parting. Two thick battle braids come
# out from under her helm in front of her ears, over her collarbones and down her breast, bound with silver (_braid); the rest
# falls loose down her back in big soft waves to her waist, drawn in so it hangs in the gap between a pair of wings (_long).
# Her helm-circlet (_helm_mesh, drawn by valkyrie_gear.gd's shader): a band of light silver, open over her hair, rising to a point
# over her brow with a sapphire in it, coming down before her ears in two short guards; from a boss over each ear four
# small silver feathers sweep back.
#
#   add(sk, role, palette)  face, neck, hair and helm on the skeleton (palette overrides PALETTE keys)
#   hull()                  head, hair and helm points above y 1.97 in head-bone space (crowns fit to it; the feathers left out)
#   NECK                    the neck table (the same as tall_figure.gd's: her torso is fitted round it)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const WF = preload("res://scripts/tall/woman_face.gd")
const DH = preload("res://scripts/tall/drape_hair.gd")
const TH = preload("res://scripts/tall/trim_hidden.gd")
const G = preload("res://scripts/tall/valkyrie_gear.gd")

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
	"skin": "#fbf1ef",
	"hair": "#2f6fd6", "hair_dark": "#0d2b72", "hair_light": "#b4e4ff", "hair_tip": "#a5d8ff",
	"eyes": "#2f8fe8", "eyes_ring": "#123a86", "halo": "#b8ecff",
	"brows": "#183569", "lashes": "#141c36", "lids": "#8fb2d8",
	"lips": "#d2768e", "lips_dark": "#9c4962", "blush": "#f4b0bc",
	"shimmer": "#e2f2ff",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_HAIR := 1.0      # the under-layer and the locks over her head (design space, grown)
const P_FALL := 2.0      # the long hair: down her back and in front of her shoulders (model space, not grown)

const EYE := Vector2(0.0406, 0.0026)    # an eye's middle from DC (x out from the nose; a touch low: a young face)
const EYE_W := 0.0288                    # an eye's half width (large)
const PART_X := 0.0                      # her centre parting
const NOSE_Y := WF.NOSE_Y
const MOUTH_Y := WF.MOUTH_Y
const MOUTH_W := 0.0206
const SMILE := 0.0052
const CHIN_Y := WF.CHIN_Y

# The hairline: its height (from DC) by the SIGNED angle round the head (0 the front, + her left, - her right, +-PI the
# back), one smooth curve through every row (K.curve, the same sum in the shader's `hairline`). A centre parting, so
# the two sides mirror (the Phoenix's short side, both ways): high over her forehead with the faintest dip at the
# parting, sweeping down over the temples (the hair covers her ears), low at the nape. A row past each end of +-PI
# keeps the curve smooth across the back.
const HAIRLINE := [[-4.08, -0.085], [-3.1416, -0.092], [-2.2, -0.085], [-1.75, -0.07], [-1.45, -0.052], [-1.25, -0.028],
		[-1.05, 0.0], [-0.88, 0.028], [-0.72, 0.05], [-0.5, 0.07], [-0.25, 0.083], [0.0, 0.086], [0.25, 0.083], [0.5, 0.07],
		[0.72, 0.05], [0.88, 0.028], [1.05, 0.0], [1.25, -0.028], [1.45, -0.052], [1.75, -0.07], [2.2, -0.085], [3.1416, -0.092],
		[4.08, -0.085]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var _r := role
	# (the face and the hair take no shadows, as the neck: her hair's shadow lay over her cheek as a hard grey patch whenever
	# she turned from the sun, and the hair behind her neck went dark as a hole)
	var one := material(false, palette, true)
	var two := material(true, palette, true)
	# (the lower face casts no shadow on the neck and the chest under it: woman_face.gd put_skin)
	WF.put_skin(sk, "ValkHead_Skin", _skin_mesh(), one)
	K.put(sk, "ValkHead_Neck", _neck_mesh(), material(false, palette, true))
	K.put(sk, "ValkHead_Hair", _hair_mesh(), one)
	K.put(sk, "ValkHead_Fall", _fall_mesh(), two)
	K.put(sk, "ValkHead_Helm", _helm_mesh(), G.material(str(palette.get("skin", PALETTE["skin"])), false))
	K.put(sk, "ValkHead_Plumes", _plumes_mesh(), G.material(str(palette.get("skin", PALETTE["skin"])), false))


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for m in [_skin_mesh(), _neck_mesh(), _hair_mesh(), _fall_mesh(), _helm_mesh()]:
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
const FACE := {"mouth_w": MOUTH_W, "smile": SMILE, "eye_w": EYE_W, "eye": EYE, "cheeks": 1.0, "nose": 0.68, "chin": -0.004}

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
	# (the skull well under the hair over her head is never seen: not drawn, but for round her temples: glass_saint_head.gd)
	_cache["skin"] = TH.drop_flat(TH.cull(_renormal(b.commit()), func(_c: Vector3, _part: float, cs: Array) -> bool:
		return cs.all(func(p: Vector3) -> bool: return _under_cap(p)) and not cs.any(func(p: Vector3) -> bool:
			return absf(p.x) > 0.055 and p.y < 2.195 and p.z > -0.035 and p.z < 0.09)))
	return _cache["skin"]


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
	_cap(b, 17, 76)
	_grow(b, 0)
	# (not drawn where the hair down her back lies over it, nor under the helm's band)
	_cache["hair"] = TH.cull(_renormal(b.commit()), func(_c: Vector3, _part: float, cs: Array) -> bool:
		return cs.all(func(p: Vector3) -> bool: return p.y < 2.165 and absf(atan2(p.x, p.z - HEAD_C.z)) > 1.5) or cs.all(func(p: Vector3) -> bool:
			var q := PIVOT + (p - PIVOT) / GROW - DC
			var az := atan2(q.x, q.z)
			return q.y > K.curve(HELM_LO, absf(az)) + 0.012 and q.y < _helm_hi(az) - 0.014))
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
const LONG := {"front": false, "back_end": 1.26, "back_side_end": 1.88, "rows": 22, "cols": 24, "wave": 0.014, "wave_l": 0.24,
		"hang": 0.036}
# How far behind her the lengths down her back hang: [y, z of their outer face at the middle]. Off her shoulder blades, then nearly
# plumb, clear of the back of every gown and coat it was measured against (they stand out most at her hips).
const HANG_Z := [[1.0, -0.3], [1.15, -0.25], [1.25, -0.222], [1.4, -0.198], [1.55, -0.188], [1.7, -0.19], [1.85, -0.192]]
# How wide they are there (a share of the sheet's own width): drawn in as they fall, so they hang in the gap between a
# pair of folded wings instead of through their inner feathers.
const HANG_W := [[1.0, 0.26], [1.15, 0.32], [1.25, 0.41], [1.4, 0.54], [1.55, 0.66], [1.7, 0.82], [1.82, 1.0]]

# The battle braids (her left; mirrored): the middle of each, out from under her helm in front of her ear, down beside her neck, over
# the collarbone and down her breast. Three thick strands going over and under each other, each a soft tube of hair.
const BRAID_GUIDE := [Vector3(0.1135, 2.128, 0.05), Vector3(0.1235, 2.06, 0.058), Vector3(0.1255, 1.98, 0.064), Vector3(0.1215, 1.905, 0.088),
		Vector3(0.1155, 1.84, 0.12), Vector3(0.1125, 1.775, 0.15), Vector3(0.1115, 1.705, 0.17), Vector3(0.109, 1.635, 0.175),
		Vector3(0.105, 1.565, 0.165), Vector3(0.1, 1.495, 0.15), Vector3(0.096, 1.43, 0.142)]
const BRAID_STEPS := 42
const BRAID_SIDES := 6
const BRAID_TURN := 0.098       # one round of the plait, along it
const BRAID_TIE := 0.9          # where along it its last binding sits


static func _fall_mesh() -> ArrayMesh:
	if _cache.has("fall"):
		return _cache["fall"]
	var back := _long(_outer_face(DH.sheet(_cap_at, HEAD_C, LONG)))
	var b := K.Bag.new()
	for side: float in [1.0, -1.0]:
		_braid(b, side)
	b.use(_long_w)
	_nape(b)
	_locks(b, back)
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


# Head to chest down a braid (its root on her head; over the shoulder it lies on her breast).
static func _braid_w(p: Vector3) -> Dictionary:
	var h := smoothstep(1.89, 2.02, p.y)
	if h >= 1.0:
		return {"head": 1.0}
	if h <= 0.0:
		return {"chest": 1.0}
	return {"head": h, "chest": 1.0 - h}


# How thick the plait is at t along it (1 at its fullest).
static func _braid_k(t: float) -> float:
	return lerpf(0.72, 1.0, smoothstep(0.0, 0.14, t)) * lerpf(1.0, 0.66, smoothstep(0.35, 0.95, t))


static func _braid_path() -> Array:
	if _cache.has("braid_path"):
		return _cache["braid_path"]
	var path := K.spline(BRAID_GUIDE, BRAID_STEPS)
	for it in 4:
		for i in path.size():
			var t := float(i) / BRAID_STEPS
			if t < 0.05:
				continue
			# (clear of her cuirass and its rolled edge, and of her neck)
			var p: Vector3 = DH.clear(path[i], 0.03 * _braid_k(t) + 0.022)
			if p.y < 2.0 and p.y > 1.86:
				var v := Vector2(p.x, p.z - F.neck_zc(p.y))
				var need := K.curve(NECK, p.y) + 0.036
				if v.length() < need:
					v = v.normalized() * need
					p = Vector3(v.x, p.y, v.y + F.neck_zc(p.y))
			path[i] = p
		DH._smooth_path(path, 2)
	_cache["braid_path"] = path
	return path


static func _braid(b, side: float) -> void:
	var path: Array = _braid_path().map(func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z))
	var n := path.size()
	var fr: Array = K.frames(path, Vector3(0.55 * side, 0.0, 1.0).normalized())
	var len := [0.0]
	for i in range(1, n):
		len.append(float(len[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
	b.use(_braid_w)
	for s in 3:
		b.group()
		b.paint(Color(0.3 + 0.27 * s, 0, 1, 0.72), P_FALL)
		var line := []
		var over := []
		for i in n:
			var t := float(i) / (n - 1)
			var k := _braid_k(t) * (1.0 - 0.45 * smoothstep(BRAID_TIE - 0.05, BRAID_TIE, t) + 0.3 * smoothstep(BRAID_TIE, 1.0, t))
			var ph: float = TAU * (float(len[i]) / BRAID_TURN + s / 3.0) * side
			# (a flat figure of eight: out to one side over, back to the other under)
			line.append((path[i] as Vector3) + (fr[i][0] as Vector3) * 0.0158 * k * sin(ph) + (fr[i][1] as Vector3) * 0.0092 * k * sin(ph * 2.0))
			over.append(0.5 + 0.5 * sin(ph * 2.0))
		var f2: Array = K.frames(line, fr[0][1])
		var rings := []
		for i in n:
			var t := float(i) / (n - 1)
			var k := _braid_k(t) * (1.0 - 0.42 * smoothstep(BRAID_TIE - 0.05, BRAID_TIE, t) + 0.3 * smoothstep(BRAID_TIE, BRAID_TIE + 0.05, t))
			k *= 1.0 - 0.92 * pow(smoothstep(0.93, 1.0, t), 1.4)
			var ring := []
			# (each strand lies flat to the plait's face, not twisting with its own path)
			var tg: Vector3 = f2[i][2]
			var up: Vector3 = ((fr[i][1] as Vector3) - tg * (fr[i][1] as Vector3).dot(tg)).normalized()
			var sd := tg.cross(up).normalized()
			for j in BRAID_SIDES:
				var a := TAU * j / BRAID_SIDES
				ring.append((line[i] as Vector3) + sd * cos(a) * 0.0142 * k + up * sin(a) * 0.0112 * k)
			rings.append(ring)
		var from: int = b.v.size()
		b.tube(rings, true, [], true)
		for i in n:
			for j in BRAID_SIDES:
				b.col[from + i * BRAID_SIDES + j].b = over[i]
			b.col[from + n * BRAID_SIDES + i].b = over[i]


# The silver bands the braids are bound with.
static func _bindings(b) -> void:
	b.use(_braid_w)
	for side: float in [-1.0, 1.0]:
		var path: Array = _braid_path().map(func(p: Vector3) -> Vector3: return Vector3(p.x * side, p.y, p.z))
		var fr: Array = K.frames(path, Vector3(0.55 * side, 0.0, 1.0).normalized())
		for e in [[0.33, 0.0055, 1.1], [0.36, 0.0055, 1.1], [BRAID_TIE, 0.0125, 0.95]]:
			var i := int(roundf(float(e[0]) * (path.size() - 1)))
			var k := _braid_k(float(e[0])) * float(e[2])
			var hl: float = e[1]
			var rings := []
			for q in [[-1.0, 0.86], [-0.75, 1.0], [0.75, 1.0], [1.0, 0.86]]:
				var ring := []
				for j in 10:
					var a := TAU * j / 10.0
					ring.append((path[i] as Vector3) + (fr[i][2] as Vector3) * hl * float(q[0]) + ((fr[i][0] as Vector3) * cos(a) * 0.0285 + (fr[i][1] as Vector3) * sin(a) * 0.0195) * k * float(q[1]))
				rings.append(ring)
			b.group()
			b.paint(Color(1, 1, 1, G.A_PLAIN), G.P_PLATE)
			b.tube(rings, true)


# The locks the hair down her back falls in: each a soft rounded strip lying on the sheet (`m`, _long's: the sheet under them is the
# dark between), from under the helm's band, waving its own way, to a point of its own length, so the ends are broken and no edge
# runs straight across.
static func _locks(b, m: ArrayMesh) -> void:
	var v: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var nc := int(LONG["cols"]) + 1
	var nr := int(LONG["rows"])
	var at := func(t: float, c: float) -> Vector3:
		var fc := (clampf(c, -1.1, 1.1) + 1.0) * 0.5 * (nc - 1)
		var j := clampi(int(fc), 0, nc - 2)
		var ft := maxf(t, 0.0) * (nr - 1)
		var i := mini(int(ft), nr - 2)
		# (past the sheet's end, straight on)
		return v[i * nc + j].lerp(v[i * nc + j + 1], fc - j).lerp(v[(i + 1) * nc + j].lerp(v[(i + 1) * nc + j + 1], fc - j), ft - i)
	var count := 16
	for k in count:
		var h0 := K.hash1(k * 7.3 + 2.0)
		var h1 := K.hash1(k * 3.1 + 11.0)
		var h2 := K.hash1(k * 5.7 + 23.0)
		var c0 := lerpf(-0.95, 0.95, (k + 0.5 + 0.5 * (h0 - 0.5)) / count)
		var mid := 1.0 - absf(c0)
		var top: Vector3 = at.call(0.0, c0)
		var low: Vector3 = at.call(1.0, c0)
		var t0 := (top.y - 2.125) / maxf(top.y - low.y, 0.05)
		var t1 := lerpf(0.84, 1.13, h1) if mid > 0.3 else lerpf(0.9, 1.06, h1)
		var hw := lerpf(0.075, 0.115, h2) * lerpf(1.0, 0.72, smoothstep(0.45, 0.8, absf(c0)))
		var thick := (0.0165 if k % 2 == 0 else 0.0105) * (0.75 if absf(c0) < 0.28 else 1.2)
		b.group()
		b.paint(Color(0.1 + 0.8 * h0, 0, 0, 1.0), P_FALL)     # (alpha 1: a lock; the sheet and the nape are 0.9)
		var rows := []
		var uvs := []
		var uv2s := []
		var nn := 12
		for i in nn + 1:
			var u := float(i) / nn
			var t := lerpf(t0, t1, u)
			var end := 1.0 - 0.96 * pow(smoothstep(0.58, 1.0, u), 1.35)
			var full := smoothstep(0.0, 0.2, u)
			var c := c0 + lerpf(0.05, 0.08, absf(c0)) * full * sin(u * lerpf(7.0, 10.0, h1) + h2 * 6.0)
			var row := []
			var ur := []
			var u2 := []
			for s: float in [-1.0, -0.52, 0.0, 0.52, 1.0]:
				var cc := c + s * hw * end
				var p: Vector3 = at.call(t, cc)
				var n := Vector3(p.x, 0.0, p.z + 0.0).normalized()
				var dn: Vector3 = (at.call(t, cc + 0.06) as Vector3) - (at.call(t, cc - 0.06) as Vector3)
				dn = Vector3(-dn.z, 0.0, dn.x)
				if dn.length_squared() > 1e-8:
					n = dn.normalized() * (1.0 if dn.dot(n) > 0.0 else -1.0)
				var lens := 1.0 - s * s
				row.append(p + n * (thick * lens * full * lerpf(0.45, 1.0, end) + 0.003 * full * sin(u * 9.0 + h0 * 6.0) - 0.0015))
				ur.append(Vector2(s * hw * 0.62 * lerpf(0.5, 1.0, end) + h0 * 2.0, u))
				u2.append(Vector2(pow(lens, 0.6), 0.0))
			rows.append(row)
			uvs.append(ur)
			uv2s.append(u2)
		b.grid(rows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z + 0.02), false, uvs, uv2s)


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
			var a := lerpf(-1.8, 1.8, j / 24.0)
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
	# (held in by the helm's band, it swells out again under it)
	var full := 0.02 * smoothstep(2.112, 2.045, p.y) * smoothstep(1.84, 1.97, p.y) * smoothstep(0.05, -0.04, p.z)
	p += Vector3(p.x, 0.0, p.z - HEAD_C.z).normalized() * full
	# (over her shoulders it ends on top of them, behind the locks: it hung on down inside the sleeves and came out under her arms)
	var sh := smoothstep(-0.075, -0.02, p.z) * smoothstep(1.92, 1.8, p.y)
	if sh > 0.0:
		p = p.lerp(Vector3(signf(p.x) * minf(absf(p.x), 0.185), 1.805 - (1.805 - minf(p.y, 1.805)) * 0.12, p.z), sh)
	var bk := smoothstep(0.02, -0.05, p.z) * smoothstep(1.84, 1.6, p.y)
	if bk <= 0.0:
		return p
	var x := p.x * K.curve(HANG_W, p.y)
	var u := x / 0.13
	var z := K.curve(HANG_Z, p.y) + 0.026 * u * u + 0.014 * (1.0 - crest)
	return p.lerp(Vector3(x + 0.007 * sin(p.y * 17.0 + 0.6) * smoothstep(1.6, 1.3, p.y), p.y, z), bk)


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


# ---------------- her helm-circlet (design space, grown; painted by valkyrie_gear.gd's shader) ----------------

# The band's lower and upper edge (height from DC) by how far round her head (0 her brow .. PI behind): over the hairline in front,
# a guard before each ear, low and slim behind.
const HELM_LO := [[-0.5, 0.06], [0.0, 0.0665], [0.35, 0.069], [0.65, 0.054], [0.86, 0.018], [1.0, -0.03], [1.1, -0.052], [1.22, -0.034], [1.36, 0.0], [1.65, 0.014],
		[2.3, 0.018], [3.1416, 0.016], [3.8, 0.018]]
const HELM_HI := [[-0.5, 0.1], [0.0, 0.1], [0.35, 0.103], [0.7, 0.098], [1.1, 0.084], [1.5, 0.074], [2.2, 0.058], [3.1416, 0.05], [3.8, 0.058]]
const HELM_PEAK := 0.044       # how far the point over her brow stands above the band
const BOSS := [1.5, 0.044]      # the boss over her ear: how far round, how high


static func _helm_hi(az: float) -> float:
	return K.curve(HELM_HI, absf(az)) + HELM_PEAK * exp(-pow(absf(az) / 0.2, 1.35))


# A point of the band: v 0 its lower edge .. 1 its upper one.
static func _helm_pt(az: float, v: float, lift := 0.0) -> Vector3:
	var lo := K.curve(HELM_LO, absf(az))
	var h := lerpf(lo, _helm_hi(az), v)
	var front := exp(-pow(absf(az) / 0.3, 2.0))
	var l := 0.0052 + 0.0046 * sin(PI * clampf(v, 0.0, 1.0)) + 0.0045 * front * v + 0.0042 * exp(-pow(absf(az) / 0.055, 2.0))
	return _over(_dir_at(az, h), l + lift)


# The way from DC to the top of her hair (or head) at height h (from DC), round her head by az.
static func _dir_at(az: float, h: float) -> Vector3:
	var dir := Vector3(sin(az), 0.0, cos(az))
	var lo := -0.6
	var hi := PI * 0.5
	for k in 22:
		var mid := (lo + hi) * 0.5
		if _over(dir * cos(mid) + Vector3.UP * sin(mid), 0.0).y - DC.y < h:
			lo = mid
		else:
			hi = mid
	var e := (lo + hi) * 0.5
	return dir * cos(e) + Vector3.UP * sin(e)


static func _helm_mesh() -> ArrayMesh:
	if _cache.has("helm"):
		return _cache["helm"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.group()
	b.paint(Color(1, 1, 1, 0.2), G.P_PLATE)
	var n := 52
	var azs := []
	for j in n:
		# (closer together over her brow)
		var u := -1.0 + 2.0 * j / n
		azs.append(PI * (u - 0.13 * sin(u * PI)))
	var rows := []
	var uvs := []
	var uv2s := []
	azs.append(azs[0] + TAU)
	for i in 6:
		rows.append(azs.map(func(az: float) -> Vector3: return _helm_pt(wrapf(az, -PI, PI), i / 5.0)))
		# (round her head by az, up 0..1; how far over the band's middle, in metres)
		uvs.append(azs.map(func(az: float) -> Vector2: return Vector2(az, i / 5.0)))
		uv2s.append(azs.map(func(az: float) -> Vector2:
			var a := absf(wrapf(az, -PI, PI))
			return Vector2(0.0, (i / 5.0 - 0.5) * (_helm_hi(a) - K.curve(HELM_LO, a)) * 0.85)))
	b.grid(rows, func(p: Vector3) -> Vector3: return p - DC, false, uvs, uv2s)
	azs.pop_back()
	for v: float in [0.0, 1.0]:
		var edge: Array = azs.map(func(az: float) -> Vector3: return _helm_pt(az, v, -0.0008))
		edge.append(edge[0])
		G.cord(b, edge, 0.0031, 6)
	# a second fine roll inside the band's upper edge, over her brow
	var fine := []
	for j in 29:
		var az := lerpf(-0.95, 0.95, j / 28.0)
		fine.append(_helm_pt(az, lerpf(0.72, 0.5, pow(absf(az) / 0.95, 2.0)), -0.0002))
	G.cord(b, fine, 0.0016, 5)
	# the sapphire over her brow
	# from under it a small wing each way along the band, feather over feather
	for s: float in [-1.0, 1.0]:
		for k in range(5, -1, -1):
			var az := 0.05 + 0.135 * k
			var v := lerpf(0.4, 0.5, k / 5.0)
			var p := _helm_pt(az * s, v, 0.0018)
			var q := _helm_pt((az + 0.1) * s, v + 0.03, 0.0018)
			var nn := (p - DC).normalized()
			G.scale(b, p, q - p, Vector3(nn.x, nn.y * 0.4, nn.z), 0.036 - 0.0012 * k, 0.0125 - 0.0007 * k, 0.15 * k + 0.1, 0.5 + 0.08 * k, 0.1)
	var c := _helm_pt(0.0, 0.44, 0.0012)
	var up := (_helm_pt(0.0, 0.6) - _helm_pt(0.0, 0.3)).normalized()
	var fwd := Vector3.RIGHT.cross(up).normalized()
	G.gem(b, c, fwd, up, 0.0068, 0.0112, 0.0062)
	for s: float in [-1.0, 1.0]:
		var o := _over(_dir_at(BOSS[0] * s, BOSS[1]), 0.0075)
		var out := Vector3(s, 0.06, 0.03).normalized()
		var B := Transform3D(Basis(out.cross(Vector3.BACK).normalized(), out, Vector3.BACK), o)
		b.group()
		b.paint(Color(1, 1, 1, G.A_PLAIN), G.P_PLATE)
		G.lathe(b, B.orthonormalized(), [[-0.004, 0.0195, 0.0195], [0.003, 0.0205, 0.0205], [0.0055, 0.0185, 0.0185], [0.006, 0.0145, 0.0145], [0.0095, 0.0095, 0.0095]], 12, 2.0)
		G.gem(b, o + out * 0.0088, out, Vector3.UP, 0.0066, 0.0066, 0.005)
	_grow(b, 0)
	_bindings(b)
	_cache["helm"] = b.commit()
	return _cache["helm"]


# The crests: from the boss over each ear four small silver feathers, one over the other, swept back along her head.
const PLUMES := [[Vector3(0.3, 0.86, -0.42), 0.13, 0.019, 0.2], [Vector3(0.42, 0.56, -0.72), 0.15, 0.021, 0.16], [Vector3(0.42, 0.22, -0.88), 0.135, 0.0195, 0.12], [Vector3(0.34, -0.1, -0.94), 0.105, 0.017, 0.08]]


static func _plumes_mesh() -> ArrayMesh:
	if _cache.has("plumes"):
		return _cache["plumes"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	for s: float in [-1.0, 1.0]:
		var o := _over(_dir_at(BOSS[0] * s, BOSS[1]), 0.0085)
		for k in 4:
			var e: Array = PLUMES[k]
			var d: Vector3 = e[0]
			d.x *= s
			G.plume(b, o + Vector3(0.0022 * (1.5 - k) * s, 0.0, 0.004), d, Vector3(s * 0.8, 0.1, 0.75), e[1], e[2], float(e[3]) * s, 0.2 + 0.25 * k, 0.5, 0.16)
	_grow(b, 0)
	_cache["plumes"] = b.commit()
	return _cache["plumes"]


# ---------------- the material ----------------

static func material(two_sided: bool, palette := {}, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		# (as seen; the skin the usual way, as her body and the other sets hand it over: characters.md)
		params[k + "_col"] = Color(PALETTE[k]) if k == "skin" else Color(PALETTE[k]).linear_to_srgb()
	if palette.has("skin"):
		params["skin_col"] = Color(palette["skin"])
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "",
			", shadows_disabled" if no_shadows else ""]
	return K.material("valkyrie_head" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + _code(), params)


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
float tilt(float t) { return 0.0024 * t + 0.0003; }
// An almond: the upper lid's highest a little inside the middle, both corners tapering to a point.
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) + 0.0107 * pw(k, 0.68) * (1.0 - 0.14 * t); }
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
		// bright blue: deeper under the lid, a pale ring round the pupil fading out through fine streaks to a dark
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
		// (a faint light of her own in the iris, strongest in the pale ring)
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
	// the eyes' surroundings: a wash of ice blue on the lids, deepest at the outer corner and in the crease; light
	// under the brow; a soft shade under the eye
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float cy = crease_y(lt);
	float on_lid = smoothstep(0.0, 0.0006, q.y - lid_up(lt)) * (1.0 - smoothstep(cy - 0.0004, cy + 0.0018, q.y)) * (1.0 - smoothstep(1.02, 1.25, abs(q.x / EYE_W - 0.05)));
	c = mix(c, lids_col * 1.08, on_lid * mix(0.28, 0.6, smoothstep(-0.6, 1.0, lt)));
	c = mix(c, shimmer_col, on_lid * 0.22 * smoothstep(-0.2, 1.0, lt) * (0.7 + 0.3 * n3(vec3(p.xy * 3000.0, 1.0))));
	float crease = band(q.y - cy, 0.0006) * (1.0 - smoothstep(0.55, 1.05, abs(lt - 0.05))) * (1.0 - smoothstep(0.95, 1.05, abs(q.x / EYE_W)));
	c = mix(c, lids_col * 0.72, crease * 0.45);
	float smoke = gs(vec2(q.x - EYE_W * 0.95, q.y - 0.003), vec2(0.008, 0.0055));
	c = mix(c, lids_col * 0.85, smoke * 0.35);
	c = mix(c, c * 1.07 + vec3(0.03, 0.025, 0.02), gs(vec2(q.x - 0.004, q.y - 0.0185), vec2(0.016, 0.0045)) * 0.45);
	c *= 1.0 - 0.07 * gs(vec2(q.x + 0.002, q.y - lid_lo(lt) + 0.005), vec2(0.016, 0.003));
	// brows: full and dark, softly arched (the highest a little past the middle), a soft feathered start, thinning
	// to a fine tail; drawn as fine hairs, no hard outline
	vec2 bq = vec2(ax - EYE.x - 0.0012, f.y - EYE.y - 0.0232);
	float bt = bq.x / 0.0268;
	float arch = 0.0042 * exp(-pw((bt - 0.38) / 0.8, 2.0)) - 0.0018 * smoothstep(0.55, 1.1, bt);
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
	rough = mix(rough, 0.16, wet);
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
	float metal = 0.0;
	if (part < 0.5) {
		// her skin: white, as her body draws it (valkyrie_gear.gd), a soft neutral fill on the side away from the sun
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
		// (a faint cool light at her face's silhouette; the neck drawn
		// exactly as her body draws the skin it overlaps)
		c = mix(c, c * vec3(0.97, 0.99, 1.05) + vec3(0.0, 0.01, 0.03), fres * 0.35 * (1.0 - nk));
		rough = mix(rough, 0.55, nk);
		spec = mix(spec, 0.4, nk);
		rim = 0.15 * (1.0 - nk);
	} else {
		// glossy blue hair: fine strands along each lock, each lock its own tone, a cool sheen across it; a
		// breath of ice blue coming up through the lengths toward the ends; soft bands of light and shade across the waves
		float seed = vcol.r;
		bool cap = vcol.a < 0.5;
		bool shingle = vcol.a > 0.5 && vcol.a < 0.7;
		bool fall = part > 1.5;
		vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		vec3 hc;
		float shine = 0.0;
		// (how far into the bluer ends: by height down her front and back)
		float tk = fall ? smoothstep(1.6, 1.15, rp.y) : 0.0;
		// the long hair down her back (bshell): ONE shell with the head's own hair, drawn by the same pattern as the
		// hair over her head (so where it comes out from under that there is nothing to see), its strands falling
		// straight below her head; the curtains in front take that look over their first few centimetres too
		bool bshell = fall && vcol.a > 0.75 && vcol.a < 0.9;
		float capw = cap || bshell ? 1.0 : (shingle ? 1.0 - smoothstep(0.2, 0.34, UV.y) : 0.0);
		vec3 hc_cap = vec3(0.0);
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
			float s1 = lon / 6.2832 * 300.0;
			float s2 = (at2(nq.x, nq.z) / 6.2832 + 0.5) * 220.0;
			s2 += lowr * (0.25 * sin(rp.y * 23.0 + s2 * 0.11) + 0.12 * sin(rp.y * 57.0 + s2 * 0.31));
			// (the shell's S-waves, WAVE_A round her as it falls: the strands bend with them)
			s2 -= (bshell ? 1.0 : 0.0) * $WAVE_S * sin((2.0 - rp.y) * $WAVE_K) * smoothstep(1.98, 1.78, rp.y);
			float g1 = h3(vec3(floor(s1), 2.0, 5.0)) * (0.8 + 0.2 * sin(fract(s1) * 3.1416));
			float g2 = h3(vec3(floor(s2), 7.0, 1.0)) * (0.8 + 0.2 * sin(fract(s2) * 3.1416));
			g1 = mix(g1, 0.5, smoothstep(0.3, 0.9, fwidth(s1)));
			g2 = mix(g2, 0.5, smoothstep(0.3, 0.9, fwidth(s2)));
			float fine = mix(g1, g2, wb);
			// (broader locks, some darker)
			float lq = mix(s1, s2, wb) * 0.13;
			float lk = mix(h3(vec3(floor(lq), 3.0, 9.0)), h3(vec3(floor(lq + 1.0), 3.0, 9.0)), smoothstep(0.0, 1.0, fract(lq)));
			hc_cap = mix(hair_dark_col, hair_col, 0.5 + 0.5 * lk) * (0.82 + 0.3 * fine);   // (Dec 17: was 0.62, a darker shell than the lengths)
			if (bshell) {
				// (light and shade in soft bands across the waves)
				float wv = 0.5 + 0.5 * cos((2.0 - rp.y) * $WAVE_K + 0.6);
				hc_cap *= 1.0 + (0.34 * wv - 0.2) * smoothstep(1.98, 1.84, rp.y);
			}
			if (cap) {
				float hl0 = hairline(at2(q.x, q.z));
				// (darker just at her hairline round her face; not behind her ears, where the long hair comes out from under)
				float faceside = 1.0 - smoothstep(1.2, 1.45, abs(at2(q.x, q.z)));
				hc_cap = mix(hc_cap, mix(hair_dark_col, hair_col, 0.74), (1.0 - smoothstep(0.004, 0.016, q.y - hl0)) * 0.7 * faceside);
			}
			float pd = abs(dot(nq, PART_N));
			float on_part = smoothstep(-0.02, 0.04, dot(cross(PART_A, nq), PART_N)) * smoothstep(-0.02, 0.04, dot(cross(nq, PART_B), PART_N));
			hc_cap = mix(hc_cap, hair_dark_col, (1.0 - smoothstep(0.004, 0.03, pd)) * on_part * 0.5);
			hc_cap = mix(hc_cap, skin_col * vec3(0.84, 0.76, 0.76), (1.0 - smoothstep(0.0012, 0.004, pd)) * on_part * 0.4);
			// the sheen: a soft band across the strands (Kajiya-Kay along the flow), never a hot spot
			vec3 t1 = strand_dir(VERTEX, nv, latp);
			vec3 down = (VIEW_MATRIX * (MODEL_MATRIX * vec4(0.0, -1.0, 0.0, 0.0))).xyz;
			vec3 t2 = unit(down - nv * dot(down, nv), vec3(0.0, 1.0, 0.0));
			vec3 tf = unit(mix(t1 * sign(dot(t1, t2) + 1e-4), t2, wb), t2);
			shine_cap = (kk(tf, nv, vv, lv, -0.05, 60.0) * 0.75 + kk(tf, nv, vv, lv, 0.08, 16.0) * 0.25) * (0.9 + 0.2 * fine);
			if (bshell) {
				// (its ends: a little lighter)
				float along = UV.y;
				hc_cap *= 1.0 + 0.08 * smoothstep(0.5, 1.0, along);
				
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
				expo = mix(0.3, 1.0, UV2.x) * (FRONT_FACING ? 1.0 : 0.9);
				s = UV.x * 230.0;
			} else if (shingle) {
				expo = UV2.x;
				s = UV.x * 26.0;
			} else {
				float upn = sin(UV.x * 6.2832);
				// (a braid's strand: dark where it dives under the next)
				expo = fall ? mix(0.35, 1.0, smoothstep(-0.7, 0.5, upn)) * mix(0.55, 1.0, smoothstep(0.1, 0.6, vcol.b)) : smoothstep(-0.85, 0.75, upn);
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
			hc = mix(hair_dark_col, hair_col, 0.55 + 0.45 * expo) * tone;
			hc *= 0.78 + 0.38 * strand;
			if (!fall) { hc *= 0.86 + 0.14 * smoothstep(0.0, 0.22, along); }
			hc *= mix(0.72, 1.0, expo);
			// (where the long hair grows out of the hair over her head, its strands fade in from that hair's own tone: no seam)
			if (fall && vcol.a > 0.85) { hc = mix(mix(hair_dark_col, hair_col, 0.8) * 0.97, hc, smoothstep(0.0, 0.09, along)); }
			vec3 tn = strand_dir(VERTEX, nv, along);
			shine = (kk(tn, nv, vv, lv, -0.06, 110.0) * 0.75 + kk(tn, nv, vv, lv, 0.1, 26.0) * 0.32) * (0.6 + 0.5 * strand) * expo;
			// (a braid's strands turn too sharply for a bright gloss: it broke into sparks)
			if (fall && vcol.a < 0.74) { shine = kk(tn, nv, vv, lv, 0.05, 18.0) * 0.38 * (0.5 + 0.7 * strand) * expo; }
			hc = mix(hc, hc_cap, capw);
			shine = mix(shine, shine_cap, capw);
		}
		if (fall && rp.y < 2.115) {
			// navy where it comes out from under the helm, paler and paler toward the ends
			float ends = max(smoothstep(1.86, 1.36, rp.y), vcol.a > 0.95 ? smoothstep(0.4, 1.0, UV.y) : 0.0);
			hc *= mix(0.66, 1.0, smoothstep(2.11, 1.95, rp.y)) * (bshell ? 0.62 : (vcol.a > 0.95 ? 1.12 * (0.84 + 0.3 * h3(vec3(seed * 31.0, 8.0, 2.0))) : 1.0));
			hc = mix(hc, mix(hair_col, hair_light_col, 0.55) * (0.45 + 0.55 * hc.b), ends * (bshell ? 0.2 : 0.8));
			shine *= mix(0.3, 1.0, smoothstep(2.11, 1.98, rp.y));
		}
		// a breath of blue toward the ends, brighter in the sheen
		hc = mix(hc, hc * hair_tip_col * 1.06, tk * 0.75);
		hc += hair_light_col * shine * 0.5;
		c = min(hc, vec3(0.955, 0.965, 1.0));
		// (the gloss is the strands' sheen above: the plain specular kept low and broad, or the sun made a white spot)
		rough = cap || bshell ? 0.5 : 0.44;
		spec = cap || bshell ? 0.16 : 0.24;
		back = hair_col * 0.3;
		// (a little light of her own, so the hair in shade behind her neck is still blue)
		emit = c * 0.2;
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
