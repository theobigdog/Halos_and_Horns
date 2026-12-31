# The Cattywampus Tree-topper's head (Dec 17, the owner's note: "a derpy angel... slightly cross-eyed, the same head and
# face shape as the other female humanoids, a normal neck", after her own picture; her character is
# scripts/tall/treetopper_derpy.gd, a head variant worn on the Tree-topper's gown). Built the way glass_saint_head.gd is
# (it began as a copy): the shared women's skull and face (woman_face.gd) at the women's own size, the standard neck
# (NECK, tall_figure.gd's), every piece skinned by tall_kit.gd's Bag. Model space at rest: KayKit units, +Z her front,
# +X her left.
#
# The face: the Tree-topper's colouring (fair skin with a peachy flush, copper-auburn hair, blue eyes) with a goofy,
# happy look (Dec 20, the RL note, after an approved preview: much derpier): her eyes crossed hard (her right iris in
# and down, her left in and up), a wide open grin of crooked, uneven teeth (one long front tooth, its neighbour short,
# each of the rest its own length and lean), the mouth dark rose within, the tongue low, and a string of drool from her
# lower lip that stretches down past her chin and pulls back (_drool_mesh, moved in DROOL_SHADER); a light dusting of
# freckles. The hair: long copper waves from a side parting, over her head ONE smooth shell and below it the shared
# draping sheet (drape_hair.gd), both drawn with meandering, crossing strands; over them all the mess (_mess_mesh):
# tangled locks, flyaways and strands across her face; and one stray curl springing up out of her crown and looping
# over (_curl_mesh). Her crown or halo hangs crooked on her (treetopper_derpy.gd crown_tilt(), applied by characters.gd).
#
#   add(sk, role, palette)  face, neck and hair on the skeleton (palette overrides PALETTE keys)
#   hull()                  head and hair points above y 1.97 in head-bone space (crowns fit to it)
#   NECK                    the neck table (the same as tall_figure.gd's: her torso is fitted round it)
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
	"skin": "#f5d6c2",
	"hair": "#b0582e", "hair_dark": "#5a2210", "hair_light": "#f2b98a", "hair_gold": "#d98a56",
	"eyes": "#4d84bf", "eyes_ring": "#1e3556", "amber": "#9cc4e8",
	"brows": "#8a4a28", "lashes": "#2a1710", "lids": "#c99080",
	"lips": "#d27a7c", "lips_dark": "#8e3e46", "blush": "#f0a09c",
	"freckle": "#c47a52",
	"teeth": "#fbf6ee", "mouth": "#5e1a26", "tongue": "#e57c88",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_HAIR := 1.0      # the under-layer and the locks over her head (design space, grown)
const P_FALL := 2.0      # the long hair: down her back and in front of her shoulders (model space, not grown)

const EYE := WF.EYE    # an eye's middle from DC (x out from the nose)
const EYE_W := 0.0258                    # an eye's half width (large)
const PART_X := 0.036                    # her soft side parting, on her left
const NOSE_Y := WF.NOSE_Y
const MOUTH_Y := WF.MOUTH_Y
const MOUTH_W := 0.0285    # (a wide grin)
const SMILE := 0.0042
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
	var two := material(true, palette)
	# (the lower face casts no shadow on the neck and the chest under it: woman_face.gd put_skin)
	WF.put_skin(sk, "DerpyHead_Skin", _skin_mesh(), one)
	K.put(sk, "DerpyHead_Neck", _neck_mesh(), material(false, palette, true))
	K.put(sk, "DerpyHead_Hair", _hair_mesh(), one)
	K.put(sk, "DerpyHead_Fall", _fall_mesh(), two)
	K.put(sk, "DerpyHead_Curl", _curl_mesh(), two)
	# (Dec 20, the RL note: messy hair, and drool that stretches and pulls back)
	K.put(sk, "DerpyHead_Mess", _mess_mesh(), two)
	var dr := K.put(sk, "DerpyHead_Drool", _drool_mesh(), _drool_mat())
	dr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	_skin_mesh()
	for m in [_cache["skin_full"], _neck_mesh(), _hair_mesh(), _fall_mesh()]:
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
const FACE := {"mouth_w": MOUTH_W, "smile": SMILE, "eye_w": EYE_W}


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
	_cache["skin_full"] = _renormal(b.commit())
	# (Dec 14, the triangle trim: the skull well under the hair over her head is never seen: not drawn (trim_hidden.gd),
	# except round her ears, where the skin shows at her temples; the hull still comes from the whole skin)
	_cache["skin"] = TH.cull(_cache["skin_full"], func(_c: Vector3, _part: float, cs: Array) -> bool:
		return cs.all(func(p: Vector3) -> bool: return _under_cap(p)) and not cs.any(func(p: Vector3) -> bool:
			return absf(p.x) > 0.055 and p.y < 2.195 and p.z > -0.035 and p.z < 0.09))
	# (and the flat triangles round its poles: trim_hidden.gd drop_flat)
	_cache["skin"] = TH.drop_flat(_cache["skin"])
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
	# (Dec 14: its foot, deep under the body's skin, is never seen in any pose: not drawn below NECK_TUCK. trim_hidden.gd)
	_cache["neck"] = TH.cull(out, func(_c: Vector3, _part: float, cs: Array) -> bool:
		return cs.all(func(p: Vector3) -> bool: return p.y < NECK_TUCK))
	return _cache["neck"]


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
	for i in 24:
		ys.append(1.9 + 0.0025 * i)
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
		for j in 36:
			var a := TAU * j / 36.0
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
	_cap(b, 22, 112)
	_grow(b, 0)
	_cache["hair"] = TH.drop_flat(_renormal(b.commit()))
	return _cache["hair"]


# The stray curl (her picture's): a lock springing up out of her crown, arcing out over her right and looping over once,
# tapering to a point. Model space (built on the grown cap), on the head bone; painted as a lock of the long hair
# (part P_FALL, COLOR.a 0.75: UV.x round it, UV.y along). Not in hull(): crowns sit on her head, the curl pokes past.
static func _curl_mesh() -> ArrayMesh:
	if _cache.has("curl"):
		return _cache["curl"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0.5, 0, 0, 0.75), P_FALL)
	var root := grow(_over(Vector3(-0.55, 0.8, 0.15).normalized(), -0.004))
	var pts := [root, root + Vector3(-0.012, 0.022, 0.002), root + Vector3(-0.03, 0.05, 0.002),
		root + Vector3(-0.058, 0.07, 0.0)]
	# the loop: round once in the plane facing her front, about a point out to her right
	var lc: Vector3 = root + Vector3(-0.08, 0.05, 0.0)
	for i in range(1, 15):
		var a := PI * 0.5 + TAU * float(i) / 14.0 * 0.95
		var r := 0.022 * (1.0 - 0.25 * float(i) / 14.0)
		pts.append(lc + Vector3(cos(a) * r - 0.0 * i, sin(a) * r, 0.002 * sin(float(i) * 0.5)))
	# (Dec 20: 40 x 6, was 60 x 8: the triangles went to the mess)
	var path := K.spline(pts, 40)
	var m := path.size()
	b.sweep(path, Vector3(0, 0, 1), 6, func(i: int, j: int) -> Vector2:
		var t := float(i) / (m - 1)
		var r := 0.0052 * (1.0 - 0.85 * pow(t, 1.4))
		var an := TAU * j / 6.0
		return Vector2(cos(an) * r, sin(an) * r * 0.8), true)
	_cache["curl"] = _renormal(b.commit())
	return _cache["curl"]


# ---------------- the mess (Dec 20, the RL note: "messy hair", after her picture) ----------------
# One mesh over the smooth hair, so it reads as a tangle from the crown to the ends:
#   - locks lying loosely over her head every one its own way, from the parting out over her ears, some lifting off
#     at the end;
#   - locks on down the long lengths, wandering across the long sheet, some running on past its ends (a broken edge);
#   - fine flyaways round her outline and off the lengths;
#   - a few strands fallen across her forehead and one eye.
# The locks are flat ribbons (a little arched over the head), their strands drawn by the shader (COLOR.a MESS_A: UV.x
# across, UV.y along); the flyaways thin 3-sided tubes. Model space, part P_FALL. Skinned as the long sheet is
# (drape_hair.gd weights: the head above 2.06, the chest and spine below it), so the locks ride the sheet when she runs
# or crouches; the strands over her face on the head alone. About 7,500 triangles (the preview's round tubes: 70,000).
const MESS_SEED := 77
const MESS_A := 0.8


# The long sheet's outside face as a grid: [points rows, normals rows] (drape_hair.gd builds it first in its mesh).
static func _sheet_grid() -> Array:
	if _cache.has("sheet_grid"):
		return _cache["sheet_grid"]
	var o := DH.DEFAULTS.duplicate()
	o.merge(DRAPE_OPTS, true)
	var nr: int = o["rows"]
	var nc: int = int(o["cols"]) + 1
	var arr := _fall_mesh().surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var pts := []
	var nrm := []
	for i in nr:
		var pr := []
		var nr2 := []
		for j in nc:
			pr.append(v[i * nc + j])
			nr2.append(n[i * nc + j])
		pts.append(pr)
		nrm.append(nr2)
	_cache["sheet_grid"] = [pts, nrm]
	return _cache["sheet_grid"]


static func _rkey(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.y * 200.0), int(roundf(fposmod(atan2(p.x, p.z - HEAD_C.z), TAU) / TAU * 90.0)) % 90)


# The long sheet's distance out from the head's upright axis by height and angle (5 mm x 4 degree bins, y 1.75 up).
static func _sheet_r() -> Dictionary:
	if _cache.has("sheet_r"):
		return _cache["sheet_r"]
	var pts: Array = _sheet_grid()[0]
	var bins := {}
	for i in pts.size() - 1:
		for j in (pts[0] as Array).size():
			var a: Vector3 = pts[i][j]
			var c: Vector3 = pts[i + 1][j]
			if a.y < 1.75:
				continue
			for k in 6:
				var p := a.lerp(c, k / 6.0)
				var key := _rkey(p)
				bins[key] = maxf(float(bins.get(key, 0.0)), Vector2(p.x, p.z - HEAD_C.z).length())
	_cache["sheet_r"] = bins
	return bins


# The way out from the hair at p: from the head's middle over the head, level and out from her below it.
static func _out_of(p: Vector3) -> Vector3:
	var flat := Vector3(p.x, 0.0, p.z - lerpf(HEAD_C.z, 0.0, smoothstep(FALL_Y, 1.8, p.y)))
	return (p - HEAD_C).normalized().lerp(flat.normalized(), smoothstep(2.08, 1.98, p.y)).normalized()


# p moved out (if it has to be) to `need` outside the hair: the hair over her head and the long sheet.
static func _keep_out(p: Vector3, need: float) -> Vector3:
	var q := PIVOT + (p - PIVOT) / GROW - DC
	if q.length() > 1e-5:
		var s := _over(q, need / GROW) - DC
		if q.length() < s.length():
			p = grow(DC + s)
	var bins := _sheet_r()
	var k := _rkey(p)
	var r := 0.0
	for dy in [-1, 0, 1]:
		for da in [-1, 0, 1]:
			r = maxf(r, float(bins.get(Vector2i(k.x + dy, (k.y + da + 90) % 90), 0.0)))
	if r > 0.0:
		var h := Vector2(p.x, p.z - HEAD_C.z)
		if h.length() < r + need:
			h = h.normalized() * (r + need)
			p = Vector3(h.x, p.y, h.y + HEAD_C.z)
	return p


# One lock as a ribbon along `path`, lying on whatever `outs` points away from; `across` 3 for a little arch.
static func _ribbon(b, path: Array, outs: Array, w0: float, seed: float, across := 3) -> void:
	var n := path.size()
	var rows := []
	var uvs := []
	for i in n:
		var t := float(i) / (n - 1)
		var p: Vector3 = path[i]
		var tg: Vector3 = ((path[mini(i + 1, n - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var o: Vector3 = outs[i]
		o = (o - tg * o.dot(tg)).normalized()
		var sd := tg.cross(o).normalized()
		# (full a little way from the root, tapering to a fine end)
		var w := w0 * (0.6 + 0.4 * smoothstep(0.0, 0.15, t)) * (1.0 - 0.88 * pow(t, 1.6))
		if across == 3:
			rows.append([p - sd * w * 0.5, p + o * w * 0.28, p + sd * w * 0.5])
			uvs.append([Vector2(0.0, t), Vector2(0.5, t), Vector2(1.0, t)])
		else:
			rows.append([p - sd * w * 0.5, p + sd * w * 0.5])
			uvs.append([Vector2(0.0, t), Vector2(1.0, t)])
	b.group()
	b.paint(Color(seed, 0, 0, MESS_A), P_FALL)
	b.grid(rows, func(q: Vector3) -> Vector3:
		var best := 0
		var bd := 1e9
		for i in n:
			var d := q.distance_squared_to(path[i])
			if d < bd:
				bd = d
				best = i
		return outs[best], false, uvs)


# A fine flyaway: a thin 3-sided tube through pts, tapering.
static func _flyaway(b, pts: Array, r0: float, seed: float) -> void:
	var path := K.spline(pts, 5)
	var n := path.size()
	b.group()
	b.paint(Color(seed, 0, 0, MESS_A), P_FALL)
	b.sweep(path, Vector3(0.3, 0.5, 0.81), 3, func(i: int, j: int) -> Vector2:
		var r := r0 * (1.0 - 0.8 * float(i) / (n - 1))
		var an := TAU * j / 3.0
		return Vector2(cos(an) * r, sin(an) * r), false)


static func _mess_mesh() -> ArrayMesh:
	if _cache.has("mess"):
		return _cache["mess"]
	var b := K.Bag.new()
	b.use(DH.weights)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = MESS_SEED
	# 1. the tangled locks over her head: from about the parting out and down past her ears, each its own way, some
	# lifting off the hair at the end
	for sd: float in [-1.0, 1.0]:
		for i in 26:
			var f := rnd.randf()
			var a := Vector3(0.15 + sd * 0.12, 1.0, lerpf(0.65, -0.8, f)).normalized()
			var c := Vector3(sd, rnd.randf_range(-0.45, -0.05), lerpf(0.3, -0.75, f) + rnd.randf_range(-0.15, 0.15)).normalized()
			var ph := rnd.randf() * TAU
			var am := rnd.randf_range(0.015, 0.05)
			var lift := rnd.randf_range(0.004, 0.012)
			var pts := []
			for k in 9:
				var t := k / 8.0
				var d := _slerp(a, c, t)
				d = (d + Vector3(0.0, 0.0, am * sin(ph + t * 5.0))).normalized()
				var p := _keep_out(grow(_over(d, 0.0)), 0.0)
				pts.append(p + _out_of(p) * (0.002 + lift * pow(sin(PI * minf(t * 1.25, 1.0)), 0.7) + 0.4 * lift * smoothstep(0.7, 1.0, t) + 0.0025 * sin(ph * 2.0 + t * 11.0) * t))
			# (on past it, falling, the end flicked out: kept off the long hair under it)
			var last: Vector3 = pts[-1]
			var out := Vector3(sd, 0, rnd.randf_range(-0.5, 0.35)).normalized()
			var l := rnd.randf_range(0.03, 0.17)
			var flick := rnd.randf_range(0.005, 0.05)
			for k in range(1, 5):
				var t := k / 4.0
				var q := last + out * (0.045 * l / 0.17 * t + flick * t * t) + Vector3(0.0, -l * t, 0.009 * sin(ph + t * 7.0) * t)
				pts.append(_keep_out(q, lift))
			var path := K.spline(pts, 12)
			var outs := []
			for k in path.size():
				path[k] = _keep_out(path[k], 0.0012)
				outs.append(_out_of(path[k]))
			_ribbon(b, path, outs, rnd.randf_range(0.009, 0.016), rnd.randf())
	# 2. fine flyaways round her outline over the head (not over her face)
	for i in 96:
		var an := rnd.randf_range(-PI, PI)
		var e := rnd.randf_range(0.05, 1.45)
		var d := Vector3(sin(an) * cos(e), sin(e), cos(an) * cos(e))
		if d.z > 0.45 and d.y < 0.8:
			continue
		var root := _keep_out(grow(_over(d, 0.0)), 0.0)
		var o := _out_of(root)
		root -= o * 0.0015
		var side := (Vector3(o.x, -0.35, o.z) + Vector3(rnd.randf_range(-0.6, 0.6), rnd.randf_range(-0.5, 0.5), rnd.randf_range(-0.6, 0.6))).normalized()
		var l := rnd.randf_range(0.025, 0.08)
		l *= lerpf(1.0, 0.5, smoothstep(0.7, 0.95, d.y))   # (shorter straight up off the crown: no antennae)
		_flyaway(b, [root, root + (o * 0.45 + side * 0.4) * l, root + (o * 0.62 + side * 0.9) * l, root + (o * 0.5 + side * 1.4) * l],
				rnd.randf_range(0.0006, 0.0012), rnd.randf())
	# 3. locks on down the long lengths: each along the sheet, wandering across it (some crossing), a hair off it; most run
	# to the ends and some on past them, so the ends are ragged
	var g := _sheet_grid()
	var sp: Array = g[0]
	var sn: Array = g[1]
	var nr := sp.size()
	var nc := (sp[0] as Array).size()
	for k in 34:
		var j0 := rnd.randf_range(1.0, nc - 2.0)
		var drift := rnd.randf_range(-0.06, 0.06)
		var amp := rnd.randf_range(0.0, 0.4)
		var ph := rnd.randf() * TAU
		var i0 := rnd.randi_range(1, 14)
		var i1 := nr - 1 if rnd.randf() < 0.65 else rnd.randi_range(mini(i0 + 8, nr - 1), nr - 1)
		var lift0 := rnd.randf_range(0.0015, 0.003)
		var pts := []
		var outs := []
		for i in range(i0, i1 + 1):
			var jf := clampf(j0 + drift * (i - i0) + amp * sin(ph + i * 0.5), 0.0, nc - 1.001)
			var ja := int(jf)
			var fr := jf - ja
			var p := (sp[i][ja] as Vector3).lerp(sp[i][ja + 1], fr)
			var o := (sn[i][ja] as Vector3).lerp(sn[i][ja + 1], fr).normalized()
			pts.append(p + o * (lift0 + 0.0008 * (1.0 + sin(ph * 3.0 + i * 0.9))))
			outs.append(o)
		if pts.size() < 3:
			continue
		if i1 == nr - 1 and rnd.randf() < 0.8 and (pts[-1] as Vector3).y < 1.7:
			var dl: Vector3 = ((pts[-1] as Vector3) - (pts[-2] as Vector3)).normalized()
			var ext := rnd.randf_range(0.03, 0.08)
			var sw := dl.cross(outs[-1] as Vector3).normalized() * rnd.randf_range(-0.012, 0.012)
			pts.append((pts[-1] as Vector3) + dl * ext * 0.5 + sw * 0.4)
			pts.append((pts[-2] as Vector3) + dl * ext + sw)
			outs.append(outs[-1])
			outs.append(outs[-1])
		var path := K.spline(pts, pts.size() - 1)
		var o2 := K.spline(outs, outs.size() - 1)
		for q in o2.size():
			o2[q] = (o2[q] as Vector3).normalized()
		_ribbon(b, path, o2, rnd.randf_range(0.01, 0.018), rnd.randf(), 2)
	# ...and short locks hanging on past the sheet's lower edge all along it, each its own length: a ragged end (none
	# where the hair parts over her shoulders: there its edge lies on them)
	for k in 26:
		var jf := rnd.randf_range(0.5, nc - 1.5)
		var ja := int(jf)
		var fr := jf - ja
		if (sp[nr - 1][ja] as Vector3).y > 1.7:
			continue
		var pts := []
		var outs := []
		for i in range(nr - 4, nr):
			var o := (sn[i][ja] as Vector3).lerp(sn[i][ja + 1], fr).normalized()
			pts.append((sp[i][ja] as Vector3).lerp(sp[i][ja + 1], fr) + o * 0.0015)
			outs.append(o)
		var dl: Vector3 = ((pts[-1] as Vector3) - (pts[-2] as Vector3)).normalized()
		var ext := rnd.randf_range(0.025, 0.075)
		var sw := dl.cross(outs[-1] as Vector3).normalized() * rnd.randf_range(-0.015, 0.015)
		pts.append((pts[-1] as Vector3) + dl * ext * 0.5 + sw * 0.3)
		pts.append((pts[-2] as Vector3) + dl * ext + sw)
		outs.append(outs[-1])
		outs.append(outs[-1])
		_ribbon(b, K.spline(pts, 6), K.spline(outs, 6).map(func(o: Vector3) -> Vector3: return o.normalized()),
				rnd.randf_range(0.012, 0.022), rnd.randf(), 2)
	# 4. flyaways off the lengths, most at the edges of the hair
	for k in 28:
		var i := rnd.randi_range(4, nr - 2)
		var j := rnd.randi_range(0, nc - 1)
		if rnd.randf() < 0.55:
			j = rnd.randi_range(0, 5) if rnd.randf() < 0.5 else rnd.randi_range(nc - 6, nc - 1)
		var o: Vector3 = sn[i][j]
		var root: Vector3 = (sp[i][j] as Vector3) - o * 0.001
		var side := (o * 0.5 + Vector3(rnd.randf_range(-0.5, 0.5), rnd.randf_range(-0.8, -0.1), rnd.randf_range(-0.5, 0.5))).normalized()
		var l := rnd.randf_range(0.02, 0.06)
		_flyaway(b, [root, root + (o * 0.5 + side * 0.4) * l, root + (o * 0.55 + side * 0.95) * l, root + (o * 0.35 + side * 1.4) * l],
				rnd.randf_range(0.0005, 0.001), rnd.randf())
	# 5. strands fallen across her forehead and one eye (on the head alone: they lie on her face)
	b.use(K.HEAD)
	for s in [[0.10, 0.16, -0.03, 0.8], [0.06, 0.30, 0.03, 0.62], [0.12, 0.42, 0.04, 1.05], [0.02, -0.24, -0.03, 0.55],
			[-0.05, -0.50, -0.04, 1.0], [0.0, -0.36, 0.03, 0.7], [0.14, 0.52, 0.02, 1.0]]:
		var pts := []
		for k in 10:
			var t := k / 9.0
			var y := lerpf(0.97, 0.97 - 1.05 * float(s[3]), t)
			var x := lerpf(float(s[0]), float(s[1]), pow(t, 0.8)) + float(s[2]) * sin(t * 6.0)
			var d := Vector3(x, y, sqrt(maxf(0.05, 1.0 - minf(y * y, 0.94)))).normalized()
			pts.append(grow(_over(d, 0.004 + 0.003 * sin(t * 5.0))))
		var path := K.spline(pts, 11)
		var outs := []
		for p: Vector3 in path:
			outs.append((p - HEAD_C).normalized())
		_ribbon(b, path, outs, 0.0034, 0.4)
	_cache["mess"] = _renormal(b.commit())
	return _cache["mess"]


# ---------------- the drool (Dec 20, the RL note) ----------------
# A string of drool from her lower lip, in by the corner of her grin, stretching down past her chin and pulling back up
# with a round drop on its end, over and over. ONE mesh built once; the vertex shader (DROOL_SHADER) moves it: every
# vertex knows how far along the string it is (UV.y) and where round it (UV.x), and goes where the string is at that
# moment (no particles, nothing rebuilt per frame). The string is rigid on her head bone; the shader turns its own
# offsets by the bone's turn, read off the skinned NORMAL and TANGENT (built straight up and straight forward on every
# vertex). Clear and wet: see-through in the middle, glossy at its edges, no colour of its own; it casts no shadow.
const DROOL_X := 0.0165             # (design space from DC: on her left, in from the corner of her mouth)
const DROOL_Y := MOUTH_Y - 0.0138   # (on the lower lip, just below its inner edge)
const DROOL_MIN := 0.010            # its length pulled back (m, from the lip)
const DROOL_MAX := 0.075            # ...and stretched
const DROOL_N := 32                 # samples of its path for the shader
const DROOL_RINGS := 30
const DROOL_SIDES := 8


# Its middle line, model space, from 2 mm inside the lip (s -0.002) to DROOL_MAX: over the lip and chin, then
# straight down.
static func _drool_path() -> Array:
	if _cache.has("drool_path"):
		return _cache["drool_path"]
	var out := []
	var zmax := 0.0
	for k in DROOL_N:
		var s := lerpf(-0.002, DROOL_MAX, float(k) / (DROOL_N - 1))
		var y := DROOL_Y - s
		var z := zmax
		if y > CHIN_Y + 0.004:
			var want := Vector2(DROOL_X, y)
			z = 0.12
			for n in 12:
				var q := _head_fast(Vector3(want.x, want.y, z).normalized())
				z *= Vector2(q.x, q.y).length() / want.length()
			if s >= 0.0:
				zmax = maxf(zmax, z + 0.0016)
				z = zmax
			else:
				z -= 0.0012
		out.append(grow(DC + Vector3(DROOL_X, y, z)))
	_cache["drool_path"] = out
	return out


static func _drool_mesh() -> ArrayMesh:
	if _cache.has("drool"):
		return _cache["drool"]
	var path := _drool_path()
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), 0.0)
	var rings := []
	for i in DROOL_RINGS:
		# (rings closer toward the end, where the drop is)
		var t := pow(float(i) / (DROOL_RINGS - 1), 0.7)
		var f := t * (DROOL_N - 1)
		var k := mini(int(f), DROOL_N - 2)
		var c: Vector3 = (path[k] as Vector3).lerp(path[k + 1], f - k)
		var ring := []
		for j in DROOL_SIDES:
			var an := TAU * j / DROOL_SIDES
			ring.append(c + Vector3(cos(an), 0.0, sin(an)) * 0.003)
		rings.append(ring)
	b.tube(rings, false, [], true)
	var m := b.commit()
	# (the shader's frame: NORMAL straight up, TANGENT straight forward, on every vertex)
	var arr := m.surface_get_arrays(0)
	var nv := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var nrm := PackedVector3Array()
	nrm.resize(nv)
	nrm.fill(Vector3.UP)
	var tan := PackedFloat32Array()
	tan.resize(nv * 4)
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	for i in nv:
		tan[i * 4 + 2] = 1.0
		tan[i * 4 + 3] = 1.0
		# (UV.y: the ring's t, as built above)
		uv[i].y = pow(uv[i].y, 0.7)
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_TANGENT] = tan
	arr[Mesh.ARRAY_TEX_UV] = uv
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_cache["drool"] = out
	return out


static func _drool_mat() -> ShaderMaterial:
	var path := _drool_path()
	var xs := []
	var ys := []
	var zs := []
	for p: Vector3 in path:
		xs.append("%.5f" % p.x)
		ys.append("%.5f" % p.y)
		zs.append("%.5f" % p.z)
	var code := DROOL_SHADER.replace("$N", str(DROOL_N)).replace("$CX", ", ".join(xs)).replace("$CY", ", ".join(ys)) \
			.replace("$CZ", ", ".join(zs)).replace("$DMIN", "%.4f" % DROOL_MIN).replace("$DMAX", "%.4f" % DROOL_MAX)
	return K.material("treetopper_derpy_drool", code)


const DROOL_SHADER := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

const int N = $N;
const float CX[$N] = float[$N]($CX);
const float CY[$N] = float[$N]($CY);
const float CZ[$N] = float[$N]($CZ);
const float DMIN = $DMIN;
const float DMAX = $DMAX;
const float S0 = -0.002;
const float PERIOD = 5.2;

// how long it is now: a slow stretch down, a moment hanging, a quick slurp back up, a rest
float drool_len(float tm) {
	float ph = fract(tm / PERIOD);
	float st = pow(clamp(ph / 0.66, 0.0, 1.0), 1.5);
	float l = mix(DMIN, DMAX, st);
	// (a little stretch and give at full length)
	l += 0.003 * sin(clamp((ph - 0.66) / 0.1, 0.0, 1.0) * 6.2832) * step(0.66, ph);
	return mix(l, DMIN, smoothstep(0.76, 0.86, ph));
}

vec3 path_at(float s) {
	float f = clamp((s - S0) / (DMAX - S0), 0.0, 1.0) * float(N - 1);
	int i = min(int(f), N - 2);
	float k = f - float(i);
	vec3 a = vec3(CX[i], CY[i], CZ[i]);
	vec3 b = vec3(CX[i + 1], CY[i + 1], CZ[i + 1]);
	return mix(a, b, k);
}

// its radius at t (0 in the lip .. 1 the end) when it is L long: a thread thinning as it stretches, fuller at the lip,
// a round drop on the end (shrinking to a bead on her lip when it is pulled back)
float radius(float t, float L) {
	float th = mix(0.0012, 0.0006, smoothstep(DMIN, DMAX, L));
	float r = th + 0.0010 * (1.0 - smoothstep(0.0, 0.3, t));
	float span = L - S0;
	float dl = min(0.0085 / span, 0.9);
	float u = clamp((t - (1.0 - dl)) / dl, 0.0, 1.0);
	float drop = mix(0.0026, 0.0021, smoothstep(DMIN, DMAX, L)) * sqrt(max(sin(3.1416 * pow(u, 1.15)), 0.0));
	return mix(r, drop, smoothstep(0.0, 0.35, u));
}

varying float along;

void vertex() {
	vec3 up_s = normalize(NORMAL);
	vec3 fw_s = normalize(TANGENT - up_s * dot(TANGENT, up_s));
	mat3 R = mat3(cross(up_s, fw_s), up_s, fw_s);
	float L = drool_len(TIME);
	float t = UV.y;
	float span = L - S0;
	vec3 c = path_at(S0 + span * t);
	// (the end swings a little)
	c.x += 0.0012 * sin(TIME * 2.1) * t * t * smoothstep(DMIN, DMAX, L);
	float r = radius(t, L);
	float e = 0.004;
	float dr = (radius(min(t + e, 1.0), L) - radius(max(t - e, 0.0), L)) / ((min(t + e, 1.0) - max(t - e, 0.0)) * span);
	float an = UV.x * 6.2832;
	vec3 n = vec3(cos(an), 0.0, sin(an));
	VERTEX += R * (c + n * r - CUSTOM0.xyz);
	NORMAL = normalize(R * (n + vec3(0.0, 1.0, 0.0) * dr));
	TANGENT = R * vec3(0.0, -1.0, 0.0);
	BINORMAL = cross(NORMAL, TANGENT);
	along = t;
}

void fragment() {
	vec3 nv = normalize(NORMAL);
	vec3 vv = normalize(VIEW);
	float ndv = clamp(dot(nv, vv), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.5);
	// clear: hardly any colour of its own, the face seen through its middle, its edges darker like glass; a small sharp
	// glint from above (a wet shine, not a white bead)
	// (the glint from up and to one side of the viewer, so a long wet line runs down the string from any side)
	vec3 lv = normalize(vec3(-0.45, 0.55, 0.7));
	float gl = pow(max(dot(reflect(-vv, nv), lv), 0.0), 40.0);
	ALBEDO = mix(vec3(0.5, 0.55, 0.6), vec3(1.0), gl);
	ALPHA = clamp(0.12 + 0.62 * fres + 0.9 * gl, 0.0, 0.92);
	ROUGHNESS = 0.03;
	SPECULAR = 1.0;
	METALLIC = 0.0;
}
"""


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
const BACK_LOCKS := 15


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
	var an := a * lerpf(1.0, 0.5, smoothstep(1.9, 1.72, y))
	dir = Vector3(sin(PI - an), 0, cos(PI - an))
	var k := smoothstep(FALL_Y, 1.8, y)
	var r := lerpf(r0, Vector2(dir.x * 0.19, dir.z * 0.112).length() + lerpf(0.062, 0.03, smoothstep(1.85, 1.6, y)), k) + out
	var p := Vector3(dir.x * r, y, HEAD_C.z * (1.0 - k) + dir.z * r)
	return _clear(p, 0.028 + out)


# The long hair (Dec 17, the owner's note on the women's hair: "a toupee on top of their long hair... like a candy
# shell", and hair "going in toward the angels' necks"): ONE sheet from up by the crown, draping straight down over
# the shoulders, shared with the Prismatic Seraph (drape_hair.gd). DRAPE false puts back the locks below.
const DRAPE := true
const DRAPE_OPTS := {"wave": 0.018, "cols": 48}   # (Dec 20: 48 columns, was 60: the triangles went to the mess)


static func _fall_mesh() -> ArrayMesh:
	if _cache.has("fall"):
		return _cache["fall"]
	_cache["fall"] = DH.sheet(_cap_at, HEAD_C, DRAPE_OPTS) if DRAPE else _fall_locks()
	return _cache["fall"]


# The long hair as locks (before Dec 17).
static func _fall_locks() -> ArrayMesh:
	if _cache.has("fall_locks"):
		return _cache["fall_locks"]
	var b := K.Bag.new()
	b.use(_fall_weights)
	# The under-sheet: the shade of the hair beneath, between the straight locks lying over it, from under the crown to
	# below her shoulder blades (two-sided material: no inner wall needed except at its edges, which the locks cover).
	b.paint(Color(0.3, 0, 0, 1.0), P_FALL)
	var rows := []
	var n := 20
	var nr := 18
	for i in nr:
		var y := lerpf(2.2, 1.43, float(i) / (nr - 1))
		var spread := lerpf(1.95, 1.4, smoothstep(2.1, 1.8, y))
		var outer := []
		var inner := []
		for j in n:
			var a := lerpf(-spread, spread, float(j) / (n - 1))
			# (its top sunk into the hair over her head: no ledge across the back of it)
			var p := _back_at(y, a, lerpf(-0.012, 0.0, smoothstep(2.11, 2.03, y)))
			# (its lower edge in soft points, hidden under the locks' ends)
			p.y += absf(sin(a * 4.0)) * 0.04 * smoothstep(1.52, 1.43, y)
			var dvv := Vector2(p.x, p.z - lerpf(HEAD_C.z, 0.0, smoothstep(FALL_Y, 1.8, y))).normalized()
			var th := lerpf(0.03, 0.01, smoothstep(1.75, 1.43, y))
			outer.append(p)
			inner.append(p - Vector3(dvv.x, 0.0, dvv.y) * th)
		inner.reverse()
		rows.append(outer + inner)
	b.tube(rows, false)
	# The locks down her back: soft waves, each its own length (longest down the middle, the ends in a soft curve),
	# lying over the sheet; two layers, the second over the gaps of the first. Neighbours wave nearly in step (so the
	# waves read across the hair, not as separate ropes).
	for layer in 2:
		var cnt := BACK_LOCKS if layer == 0 else BACK_LOCKS - 5
		for k in cnt:
			var seed := K.hash1(k * 5.3 + layer * 11.1 + 4.0)
			var spread := 1.32 if layer == 0 else 1.05
			var a0 := lerpf(-spread, spread, (float(k) + (0.5 if layer == 1 else 0.0)) / float(cnt - (0 if layer == 1 else 1)))
			a0 += 0.05 * (seed - 0.5)
			var y0 := 2.11 - (0.01 if layer == 1 else 0.0)
			var y1 := 1.36 + 0.05 * pow(absf(a0) / 1.35, 2.0) + 0.035 * seed + (0.03 if layer == 1 else 0.0)
			var pts := []
			var m := 22
			var out0 := 0.004 + 0.004 * float(layer)
			for i in m + 1:
				var t := float(i) / m
				var y := lerpf(y0, y1, t)
				# (waves: side to side and in and out, growing as it falls)
				var amp := 0.0095 * smoothstep(2.03, 1.78, y)
				var ph := (FALL_Y - y) * 46.0 + a0 * 0.7 + seed * 0.5
				var a := a0 + amp / 0.2 * sin(ph)
				# (its root under the hair over her head, coming out of it where the hair leaves the head at the back: the
				# head's own hair above is one smooth surface, its strands drawn on it)
				var sink := smoothstep(0.0, 0.16, t)
				var p := _back_at(y, a, lerpf(-0.012, out0, sink) + 0.55 * amp * (1.0 + cos(ph)))
				# (the ends turn in a touch)
				var dvv := Vector2(p.x, p.z - lerpf(HEAD_C.z, 0.0, smoothstep(FALL_Y, 1.8, y))).normalized()
				p -= Vector3(dvv.x, 0.0, dvv.y) * 0.004 * pow(smoothstep(0.85, 1.0, t), 1.5)
				pts.append(p)
			var path := K.spline(pts, 20)
			var pc := path.size()
			var wide := lerpf(0.048, 0.058, seed) * (1.0 if layer == 0 else 0.9)
			var thick := lerpf(0.013, 0.016, 1.0 - seed)
			var outd := Vector3(sin(PI - a0), 0, cos(PI - a0))
			b.group()
			b.paint(Color(seed, 0, 0, 1.0), P_FALL)
			b.sweep(path, outd, 6, func(i: int, j: int) -> Vector2:
				var t := float(i) / (pc - 1)
				var w := wide * (0.8 + 0.2 * smoothstep(0.0, 0.25, t)) * (1.0 - 0.8 * pow(smoothstep(0.66, 1.0, t), 1.3))
				var h := thick * (0.3 + 0.7 * smoothstep(0.0, 0.16, t)) * lerpf(1.0, 0.6, smoothstep(0.5, 1.0, t))
				var an := TAU * j / 6.0
				return Vector2(cos(an) * w * 0.5, sin(an) * h * 0.5 * (1.0 + 0.25 * cos(2.0 * an))), true)
	# In front of each shoulder: wavy locks from her temples down past her cheeks and over her collarbones onto her chest;
	# on her right (the sweep's side) more of them, the front ones framing her face.
	var guides := [
		[Vector3(0.08, 2.175, 0.062), Vector3(0.114, 2.09, 0.066), Vector3(0.126, 2.0, 0.069), Vector3(0.126, 1.91, 0.086),
			Vector3(0.117, 1.82, 0.114), Vector3(0.106, 1.73, 0.14), Vector3(0.098, 1.65, 0.152), Vector3(0.093, 1.57, 0.154),
			Vector3(0.09, 1.5, 0.15), Vector3(0.088, 1.44, 0.146)],
		[Vector3(0.1, 2.17, 0.03), Vector3(0.134, 2.06, 0.04), Vector3(0.149, 1.97, 0.042), Vector3(0.156, 1.89, 0.062),
			Vector3(0.154, 1.8, 0.09), Vector3(0.146, 1.72, 0.106), Vector3(0.137, 1.65, 0.11), Vector3(0.128, 1.58, 0.11),
			Vector3(0.122, 1.51, 0.108), Vector3(0.118, 1.45, 0.106)],
		[Vector3(0.11, 2.165, -0.02), Vector3(0.15, 2.05, -0.012), Vector3(0.169, 1.96, -0.03), Vector3(0.18, 1.87, -0.074),
			Vector3(0.172, 1.77, -0.1), Vector3(0.156, 1.67, -0.112), Vector3(0.14, 1.58, -0.116), Vector3(0.126, 1.5, -0.118),
			Vector3(0.118, 1.44, -0.118), Vector3(0.114, 1.4, -0.118)],
	]
	for side: float in [-1.0, 1.0]:
		var locks := 10 if side < 0.0 else 9
		var made := []
		for li in locks:
			var s := float(li) / (locks - 1) * 2.0
			var seed := K.hash1(li * 3.1 + side * 7.7)
			var gi := mini(int(s), 1)
			var g0: Array = guides[gi]
			var g1: Array = guides[gi + 1]
			var f := s - gi
			var pts := []
			for k in g0.size():
				var q: Vector3 = (g0[k] as Vector3).lerp(g1[k], f)
				if gi == 1:
					var bk: Vector3 = guides[2][k]
					bk.x *= lerpf(0.62, 0.88, f)
					q = q.lerp(bk, smoothstep(1.97, 1.84, q.y))
				# (in front her hair ends a little below the bust's fullest: the guides drawn up below the neck)
				if q.y < 1.84 and s < 1.4:
					q.y = 1.84 - (1.84 - q.y) * 0.68
				var out := Vector3(q.x, 0, q.z - 0.01).normalized() * (0.004 + 0.007 * seed) * smoothstep(2.1, 1.95, q.y)
				pts.append(Vector3(q.x * side, q.y, q.z) + Vector3(out.x * side, 0, out.z))
			# (the ends on one soft V, longest a little in front of the shoulder: a smooth curve across the locks, never
			# random lengths, which read as ragged steps)
			var drop := 0.034 * (1.0 - pow(clampf(absf(s - 0.7) / 1.3, 0.0, 1.0), 2.0)) + 0.004 * (seed - 0.5)
			pts[pts.size() - 1] += Vector3(0, -drop, 0)
			# (sampled finely enough that the waves are curves, not zigzags)
			var path := K.spline(pts, 32)
			var cnt := path.size()
			var facing := Vector3(side * 0.6, 0, 1.0).lerp(Vector3(side, 0, -0.3), clampf(s - 0.8, 0.0, 1.0)).normalized()
			var lat := Vector3.UP.cross(facing).normalized()
			var prev_z := -1.0
			for i in cnt:
				var t := float(i) / (cnt - 1)
				var q: Vector3 = path[i]
				# (waves, growing as it falls past her cheek)
				var amp := 0.0075 * smoothstep(2.04, 1.86, q.y) * (1.0 - 0.6 * smoothstep(0.75, 1.0, t))
				var ph := (2.0 - q.y) * 34.0 + li * 0.35 + seed * 0.5 + (0.0 if side < 0.0 else 1.3)
				q += lat * amp * sin(ph) + facing * amp * 0.5 * (1.0 + cos(ph))
				# (the end turns a touch in toward her)
				var c := smoothstep(0.86, 1.0, t)
				q += Vector3(-side * 0.003 * c, 0.0, -0.002 * c)
				q = _clear(q, 0.022)
				# (its root sunk into the hair over her head, rising out of it)
				q = _off_head(q, lerpf(-0.007, 0.005, smoothstep(0.0, 0.18, t)))
				# (below the bust's fullest it hangs from there, not back in under it)
				if q.y < 1.64 and s < 1.2 and q.z < prev_z - 0.002:
					q.z = prev_z - 0.002
				prev_z = q.z
				path[i] = q
			# (the pushes above switch on at set heights (clear of her torso below 1.93, of her head above 1.96) and left
			# a kink in each lock where it crosses her collarbone: smoothed out along the lock, the root and end kept)
			_smooth_path(path, 4)
			made.append([path, facing, seed, s])
		# Toward their ends the locks in front of her shoulder gather in threes into a few separate strands (each lock
		# drawn in toward its strand's middle, the strands parting a little from each other), so the curtain tapers and
		# its ends separate. (Those behind the shoulder hang as they are: gathering them with the front ones dragged them
		# through her arm.)
		var clumps := []
		var front := []
		for li in locks:
			if float(made[li][3]) < 1.15:
				front.append(li)
		for k in front.size():
			var cl := mini(k / 3, (front.size() - 1) / 3)
			while clumps.size() <= cl:
				clumps.append([])
			clumps[cl].append(front[k])
		for li in locks:
			if not li in front:
				clumps.append([li])
		var mid_all := []
		var n0: int = (made[0][0] as Array).size()
		for i in n0:
			var acc := Vector3.ZERO
			for li: int in front:
				var pa: Array = made[li][0]
				acc += pa[mini(i, pa.size() - 1)]
			mid_all.append(acc / maxf(front.size(), 1.0))
		for cl: Array in clumps:
			var cnt: int = (made[cl[0]][0] as Array).size()
			var cmid := []
			for i in cnt:
				var acc := Vector3.ZERO
				for li: int in cl:
					acc += (made[li][0] as Array)[mini(i, (made[li][0] as Array).size() - 1)]
				cmid.append(acc / cl.size())
			for li: int in cl:
				var path: Array = made[li][0]
				var facing: Vector3 = made[li][1]
				var seed: float = made[li][2]
				var pz := -1.0
				for i in path.size():
					var t := float(i) / (path.size() - 1)
					var g := smoothstep(0.5, 1.0, t) * (1.0 if cl.size() > 1 else 0.0)
					var c: Vector3 = cmid[mini(i, cnt - 1)]
					var away: Vector3 = c - (mid_all[mini(i, n0 - 1)] as Vector3)
					away.y = 0.0
					var q: Vector3 = (path[i] as Vector3).lerp(c, 0.5 * g) + away * 0.12 * g
					# (still hanging from the bust's fullest, never back in under it)
					if g > 0.0 and q.y < 1.64 and q.z < pz - 0.002:
						q.z = pz - 0.002
					pz = q.z
					path[i] = q
				_smooth_path(path, 2)
				var pc := path.size()
				var wide := lerpf(0.04, 0.05, seed)
				var thick := lerpf(0.009, 0.012, 1.0 - seed)
				b.group()
				b.paint(Color(seed, 0, 0, 1.0), P_FALL)
				b.sweep(path, facing, 6, func(i: int, j: int) -> Vector2:
					var t := float(i) / (pc - 1)
					# (a clean taper to a fine point: no blunt, stepped ends)
					var w := wide * (0.25 + 0.75 * smoothstep(0.0, 0.22, t)) * (1.0 - 0.95 * pow(smoothstep(0.45, 1.0, t), 1.2))
					var h := thick * (0.4 + 0.6 * smoothstep(0.0, 0.16, t)) * lerpf(1.0, 0.35, smoothstep(0.45, 1.0, t))
					var an := TAU * j / 6.0
					return Vector2(cos(an) * w * 0.5, sin(an) * h * 0.5 * (1.0 + 0.25 * cos(2.0 * an))), true)
	_cache["fall_locks"] = _renormal(b.commit())
	return _cache["fall_locks"]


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
	return K.material("treetopper_derpy_head" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + _code(), params)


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
uniform vec3 teeth_col; uniform vec3 mouth_col; uniform vec3 tongue_col;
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
		vec3 white = vec3(0.935, 0.950, 0.940) * (1.0 - 0.22 * smoothstep(0.3, 1.0, abs(t)));
		white = mix(white, vec3(0.88, 0.66, 0.64), (1.0 - smoothstep(0.0, 0.0035, abs(q.x + W * 0.93) + abs(q.y - tilt(-1.0)) * 0.6)) * 0.55);
		// (a little cross-eyed: each iris turned in toward her nose, her right eye a touch more)
		// (Dec 20, the RL note: crossed hard, her right eye in and down, her left in and up; the irises a touch smaller)
		vec2 ic = side > 0.0 ? vec2(-0.0105, 0.0050) : vec2(-0.0112, -0.0052);
		vec2 iq = (q - ic) / vec2(0.0112, 0.0114);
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
	// the freckles (under the brows and lashes, never on the lips)
	float fd = freckles(f) * (1.0 - e.a);
	c = mix(c, c * freckle_col * 1.25, fd * 0.3);
	// the mouth: a wide open goofy grin (after choir_cherub_head.gd's open mouth): the corners pulled up, the upper lip
	// thin over big upper front teeth (one of them a little short), the opening dark rose within, the tongue low
	float mx = f.x / MOUTH_W;
	float am = abs(mx);
	float mk = max(1.0 - mx * mx, 0.0);
	float yt = MOUTH_Y + 0.0022 + 0.0062 * mx * mx;
	float yb = MOUTH_Y - 0.0185 * pw(mk, 0.55) + 0.0062 * mx * mx;
	float yu = yt + 0.0026 * pw(mk, 0.45) + bow(f.x) * 0.6;
	float yl = yb - 0.0052 * pw(mk, 0.6);
	float in_m = soft_in(am - 1.0, 0.02);
	float up_l = soft_in(f.y - yu, 0.00025) * inside(yt - f.y) * in_m;
	float lo_l = soft_in(yl - f.y, 0.0003) * inside(f.y - yb) * in_m;
	c = mix(c, c * 1.06 + vec3(0.035, 0.03, 0.025), band(f.y - yu - 0.0005, 0.00045) * smoothstep(0.85, 0.2, am) * 0.5);
	vec3 lu = mix(lips_col * 0.9, lips_dark_col, smoothstep(yt + 0.0012, yt, f.y) * 0.4);
	vec3 ll = mix(lips_col * 1.03, lips_dark_col, smoothstep(yb - 0.0014, yb, f.y) * 0.35);
	ll = mix(ll, lips_col * 0.86, smoothstep(yl + 0.0016, yl, f.y) * 0.35);
	c = mix(c, lu, up_l * 0.86);
	c = mix(c, ll, lo_l * 0.86);
	c = mix(c, vec3(1.0, 0.92, 0.92), gs(vec2(f.x + 0.003, f.y - (yb + yl) * 0.5 - 0.0006), vec2(0.0062, 0.0014)) * 0.32 * lo_l);
	if (lo_l > 0.4) { rough = 0.3; spec = 0.55; }
	if (up_l > 0.4) { rough = 0.38; spec = 0.48; }
	float od = max(f.y - yt, yb - f.y);
	float in_o = inside(od) * in_m;
	if (in_o > 0.0) {
		// the upper teeth: big front two, then smaller toward the corners; her left front tooth a little short
		float tw0 = 0.0068;
		float k = ax < tw0 ? 0.0 : (ax < tw0 + 0.0052 ? 1.0 : (ax < tw0 + 0.0094 ? 2.0 : (ax < tw0 + 0.0128 ? 3.0 : 4.0)));
		float b0 = k < 0.5 ? 0.0 : (k < 1.5 ? tw0 : (k < 2.5 ? tw0 + 0.0052 : (k < 3.5 ? tw0 + 0.0094 : tw0 + 0.0128)));
		float b1 = k < 0.5 ? tw0 : (k < 1.5 ? tw0 + 0.0052 : (k < 2.5 ? tw0 + 0.0094 : (k < 3.5 ? tw0 + 0.0128 : MOUTH_W)));
		float tw = clamp((ax - b0) / max(b1 - b0, 1e-4), 0.0, 1.0);
		float xg = min(abs(ax - b0), abs(ax - b1));
		// (Dec 20, the RL note: crooked, uneven teeth, one long front tooth (her left), the other short; each of the rest
		// its own length and slant, and each leans its own way: its sides tilt with how far down it is, so gaps open)
		float sd = f.x > 0.0 ? 1.0 : -1.0;
		float rk = h3(vec3(k * 3.1 + 1.0, sd * 2.0 + 5.0, 4.4));
		float tlen = k < 0.5 ? (sd > 0.0 ? 0.0132 : 0.0066) : mix(0.0046, 0.0082, rk);
		float slant = k < 0.5 ? (sd > 0.0 ? 0.0007 : -0.0013) : (h3(vec3(k * 5.7, sd + 3.0, 9.1)) - 0.5) * 0.0030;
		float lean = k < 0.5 ? (sd > 0.0 ? 0.05 : -0.10) : (h3(vec3(k * 7.3, sd + 8.0, 2.2)) - 0.5) * 0.34;
		float tx = (tw - 0.5) + lean * (yt - f.y) / 0.0068;
		float gapk = k < 0.5 ? 0.485 : 0.455;
		float edge_y = yt - tlen * (1.0 - 0.10 * pw(abs(tx) * 2.0, 3.0)) - slant * tx * 2.0;
		float tooth = inside(edge_y - f.y) * (1.0 - smoothstep(gapk, gapk + 0.05, abs(tx))) * (1.0 - smoothstep(0.85, 1.0, am));
		vec3 tc = teeth_col * (0.92 + 0.08 * sin(tw * 3.1416));
		tc *= 1.0 - 0.35 * band(xg, 0.00022) * (1.0 - smoothstep(0.4, 0.8, am));
		tc *= 1.0 - 0.45 * smoothstep(0.45, 1.0, am);
		tc *= 1.0 - 0.25 * smoothstep(-0.0016, 0.0, f.y - yt);
		// a glimpse of the lower teeth above the lower lip
		float lt = inside(f.y - yb - 0.0006) * inside(yb + 0.0019 - f.y) * (1.0 - smoothstep(0.55, 0.8, am));
		vec3 dark = mouth_col * (1.0 - 0.4 * smoothstep(0.3, 0.9, am)) * (0.8 + 0.2 * smoothstep(yb, yt, f.y));
		float tg = length(vec2(f.x / (MOUTH_W * 0.55), (f.y - (yb + 0.0006)) / 0.0042)) - 1.0;
		dark = mix(dark, tongue_col * (0.82 + 0.25 * smoothstep(-0.6, 0.0, -tg - 0.5)), soft_in(tg, 0.03) * (1.0 - smoothstep(0.7, 1.0, am)));
		dark = mix(dark, teeth_col * 0.8, lt * 0.85);
		vec3 mc = mix(dark, tc, tooth);
		mc = mix(mc, mouth_col * 0.55, smoothstep(0.85, 1.0, am));
		c = mix(c, mc, in_o);
		if (in_o > 0.5) { rough = 0.6; spec = 0.2; }
		if (tooth * in_o > 0.5 && am < 0.6) { rough = 0.28; spec = 0.45; }
	}
	// the line round the opening; the corners tucked up into her cheeks
	c = mix(c, mouth_col * 0.95, band(od, 0.0003) * step(am, 1.0) * 0.45);
	vec2 cq = vec2(ax - MOUTH_W, f.y - (MOUTH_Y + 0.0066));
	c = mix(c, lips_dark_col, inside(length(cq / vec2(1.0, 1.5)) - 0.0010) * 0.55);
	c *= 1.0 - 0.08 * gs(vec2(ax - MOUTH_W - 0.003, f.y - MOUTH_Y - 0.008), vec2(0.0024, 0.0034));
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
		float seed = vcol.r;
		bool cap = vcol.a < 0.5;
		bool shingle = vcol.a > 0.5 && vcol.a < 0.7;
		bool fall = part > 1.5;
		bool mess = fall && vcol.a > 0.77 && vcol.a < 0.85;
		vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		vec3 hc;
		float shine = 0.0;
		// (how far into the golden ends: by height down her front and back)
		float tk = fall ? smoothstep(1.68, 1.4, rp.y) : 0.0;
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
			// (Dec 20: messy: the strands meander and cross instead of lying in neat lines)
			float s1 = lon / 6.2832 * 300.0 + 7.0 * (n3(nq * 16.0) - 0.5) + 2.5 * (n3(nq * 55.0 + 3.0) - 0.5);
			float s2 = (at2(nq.x, nq.z) / 6.2832 + 0.5) * 220.0 + 6.0 * (n3(nq * 14.0 + 7.0) - 0.5);
			float g1 = h3(vec3(floor(s1), 2.0, 5.0)) * (0.8 + 0.2 * sin(fract(s1) * 3.1416));
			float g2 = h3(vec3(floor(s2), 7.0, 1.0)) * (0.8 + 0.2 * sin(fract(s2) * 3.1416));
			g1 = mix(g1, 0.5, smoothstep(0.3, 0.9, fwidth(s1)));
			g2 = mix(g2, 0.5, smoothstep(0.3, 0.9, fwidth(s2)));
			float fine = mix(g1, g2, wb);
			hc = mix(hair_dark_col, hair_col, 0.8) * (0.9 + 0.14 * fine);   // (Dec 17: was 0.62, a darker shell than the lengths)
			float hl0 = hairline(at2(q.x, q.z));
			hc = mix(hc, mix(hair_dark_col, hair_col, 0.55) * 0.95, (1.0 - smoothstep(0.004, 0.016, q.y - hl0)) * 0.7);
			float pd = abs(dot(nq, PART_N));
			float on_part = smoothstep(-0.02, 0.04, dot(cross(PART_A, nq), PART_N)) * smoothstep(-0.02, 0.04, dot(cross(nq, PART_B), PART_N));
			hc = mix(hc, hair_dark_col, (1.0 - smoothstep(0.004, 0.03, pd)) * on_part * 0.5);
			hc = mix(hc, skin_col * vec3(0.8, 0.66, 0.6), (1.0 - smoothstep(0.0012, 0.004, pd)) * on_part * 0.4);
			// the sheen: a soft band across the strands (Kajiya-Kay along the flow), never a hot spot
			vec3 t1 = strand_dir(VERTEX, nv, latp);
			vec3 down = (VIEW_MATRIX * (MODEL_MATRIX * vec4(0.0, -1.0, 0.0, 0.0))).xyz;
			vec3 t2 = unit(down - nv * dot(down, nv), vec3(0.0, 1.0, 0.0));
			vec3 tf = unit(mix(t1 * sign(dot(t1, t2) + 1e-4), t2, wb), t2);
			shine = (kk(tf, nv, vv, lv, -0.05, 60.0) * 0.75 + kk(tf, nv, vv, lv, 0.08, 16.0) * 0.25) * (0.75 + 0.5 * fine);
		} else {
			float along = UV.y;
			float expo;
			float s;
			if (fall && vcol.a > 0.85) {
				// the long hair's one sheet (drape_hair.gd): UV.x across it in metres (fine strands), UV2.x the wave's
				// crest (the troughs a shade deeper), its inner face a little darker
				expo = mix(0.7, 1.0, UV2.x) * (FRONT_FACING ? 1.0 : 0.86);
				// (Dec 20: messy all the way down: the strands meander, drift across one another and part in clumps)
				s = UV.x * 230.0 + 9.0 * (n3(vec3(UV.x * 14.0, along * 6.0, 2.0)) - 0.5) + 3.5 * (n3(vec3(UV.x * 45.0, along * 18.0, 6.0)) - 0.5);
			} else if (mess) {
				// the mess's locks and flyaways (_mess_mesh): UV.x across a lock, a few strands each, darker at its edges
				expo = 0.75 + 0.25 * sin(clamp(UV.x, 0.0, 1.0) * 3.1416);
				s = UV.x * 6.0 + seed * 13.0;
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
			// (the mess's strands break into short wisps along their length, each its own shade)
			float brk = mess ? floor(along * 5.0 + h3(vec3(si, 9.0, seed * 5.0)) * 4.0) : 0.0;
			float sa = h3(vec3(si, seed * 23.0 + brk, 1.0));
			float sb = h3(vec3(si + 1.0, seed * 23.0 + brk, 1.0));
			float sv = mix(sa, sb, smoothstep(0.75, 1.0, sf)) * (0.82 + 0.18 * sin(sf * 3.1416));
			float f1 = mix(sv, 0.5, smoothstep(0.3, 0.9, fw));
			float sw2 = s * 2.0 - wob * 0.4;
			float f2 = h3(vec3(floor(sw2), seed * 7.0, 4.0));
			f2 = mix(f2, 0.5, smoothstep(0.15, 0.45, fw));
			float strand = 0.65 * f1 + 0.35 * f2;
			float tone = mess ? 0.8 + 0.34 * h3(vec3(seed * 17.0, 3.0, 1.0)) : 0.9 + 0.16 * h3(vec3(seed * 17.0, 3.0, 1.0));
			hc = mix(hair_dark_col, hair_col, 0.55 + 0.45 * expo) * tone;
			hc *= mess ? 0.8 + 0.34 * strand : 0.88 + 0.2 * strand;
			if (fall && vcol.a > 0.85) {
				// (the long sheet: dark partings between clumps, wandering down it)
				float cx = UV.x * 52.0 + 1.6 * (n3(vec3(along * 3.0, UV.x * 5.0, 1.0)) - 0.5) + 0.6 * sin(along * 9.0 + UV.x * 20.0);
				float on = step(0.42, n3(vec3(floor(cx) * 1.7, along * 3.5, 3.0)));
				hc *= 1.0 - 0.22 * band(fract(cx) - 0.5, 0.05) * on * (1.0 - smoothstep(0.15, 0.4, fwidth(cx)));
			}
			if (!fall) { hc *= 0.86 + 0.14 * smoothstep(0.0, 0.22, along); }
			hc *= mix(0.72, 1.0, expo);
			// (where the long hair grows out of the hair over her head, its strands fade in from that hair's own tone: no seam)
			if (fall && vcol.a > 0.85) { hc = mix(mix(hair_dark_col, hair_col, 0.8) * 0.97, hc, smoothstep(0.0, 0.09, along)); }
			vec3 tn = strand_dir(VERTEX, nv, along);
			shine = (kk(tn, nv, vv, lv, -0.06, 110.0) * 0.75 + kk(tn, nv, vv, lv, 0.1, 26.0) * 0.32) * (0.6 + 0.5 * strand) * expo;
		}
		// the strawberry-gold toward the ends, brighter in the sheen
		hc = mix(hc, hair_gold_col * 0.85, tk * 0.35);
		vec3 sheen = mix(hair_light_col, hair_light_col * vec3(1.0, 0.92, 0.75), tk);
		hc += sheen * shine * 0.55;
		c = min(hc, vec3(0.85, 0.66, 0.55));
		// (the gloss is the strands' sheen above: the plain specular kept low and broad, or the sun made a white spot)
		rough = cap ? 0.5 : 0.44;
		spec = cap ? 0.16 : 0.24;
		back = mix(hair_col * 0.3, hair_gold_col * 0.35, tk);
		rim = 0.32;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2)) + pow(inner, vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""


# ---------------- the triangle trim (Dec 14) ----------------

const NECK_TUCK := 1.925       # (the neck crosses under the body's skin at ~1.93)
const CAP_HIDDEN := 0.022      # (the skull this far above the hairline is under the hair everywhere)


# A point of her skin (grown, model space) well under the hair over her head.
static func _under_cap(p: Vector3) -> bool:
	var q := PIVOT + (p - PIVOT) / GROW - DC
	return q.y > _hairline(q) + CAP_HIDDEN
