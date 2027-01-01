# Liora's head (her character is scripts/tall/tall_mage_liora.gd: the tall Mage's robe and boots under a head of her
# own). Ted, Dec 7: the women's faces "could use a little work"; this one is an original face built from the general
# traits he likes, at the same scale and in the same way as the other tall heads (tall_mage_head.gd, whose design-space
# growing, shell, shingle and long-hair tools this follows), every piece skinned by tall_kit.gd's Bag. Model space at
# rest: KayKit units, +Z her front, +X her left.
#
# The face: warm olive / light caramel skin; a heart-to-oval face, high full cheekbones with a soft plane under them,
# tapering into a soft rounded U chin (never a point; the skull and face are the shared women's face, woman_face.gd); large warm
# almond eyes in dark brown with an amber ring round the pupil, lifted a little at the outer corners, a clear lid crease
# with a warm bronze wash, full dark lashes sweeping out at the corners; full, softly arched dark brows; a straight,
# refined nose with a softly rounded tip; full lips, a defined cupid's bow over a fuller lower lip, in a warm
# closed-mouth smile, natural rose-brown.
# The hair: long, thick, glossy dark brown with a caramel sheen, a natural side parting on her left, volume at the
# crown; from the parting the front hair sweeps across her forehead and down past her right temple, framing her face;
# soft loose waves falling past her shoulders, in front of them onto her chest and down her back.
# What moves: nothing in the shader; the long hair follows the bones (the head at its root, the chest and spine down
# her back), so it stays on her.
#
#   add(sk, role, palette)  face, neck and hair on the skeleton (palette overrides PALETTE keys)
#   hull()                  head and hair points above y 1.97 in head-bone space (crowns, halos fit to it)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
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
	"skin": "#e7c09c",
	"hair": "#6a4029", "hair_dark": "#2a160c", "hair_light": "#bfa38c",
	"eyes": "#6b4122", "eyes_ring": "#1e1009", "amber": "#c9913f",
	"brows": "#2a1810", "lashes": "#100806", "lids": "#9a6248",
	"lips": "#c46f6c", "lips_dark": "#7a3634", "blush": "#e8907e",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_HAIR := 1.0      # the under-layer and the locks over her head (design space, grown)
const P_FALL := 2.0      # the long hair: down her back and in front of her shoulders (model space, not grown)

const EYE := Vector2(0.0395, 0.0055)    # an eye's middle from DC (x out from the nose)
const EYE_W := 0.0258                    # an eye's half width (large)
const PART_X := 0.027                    # her parting, on her left
const NOSE_Y := WF.NOSE_Y
const MOUTH_Y := WF.MOUTH_Y
const MOUTH_W := 0.0224
const SMILE := 0.004
const CHIN_Y := WF.CHIN_Y

# The hairline: its height (from DC) by the angle round the head (0 the front, PI the back). High on the forehead,
# down the sides of her face (the hair covers her ears), low at the nape.
const HAIRLINE := [[0.0, 0.079], [0.45, 0.075], [0.72, 0.062], [0.88, 0.034], [1.05, 0.0], [1.25, -0.028],
		[1.45, -0.052], [1.75, -0.07], [2.2, -0.085], [3.1416, -0.092]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var _r := role
	var one := material(false, palette)
	var two := material(true, palette)
	# (the lower face casts no shadow on the neck and the chest under it: woman_face.gd put_skin)
	WF.put_skin(sk, "LioraHead_Skin", _skin_mesh(), one)
	K.put(sk, "LioraHead_Neck", _neck_mesh(), material(false, palette, true))
	K.put(sk, "LioraHead_Hair", _hair_mesh(), one)
	K.put(sk, "LioraHead_Fall", _fall_mesh(), two)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for m in [_skin_mesh(), _neck_mesh(), _hair_mesh(), _fall_mesh()]:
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
const FACE := {"mouth_w": MOUTH_W, "smile": SMILE, "eye_w": EYE_W, "eye": EYE}


static func _head_r(d: Vector3) -> Vector3:
	return WF.surface(d, FACE)


# The same from woman_face.gd's cached table (sub-millimetre off the face's fine forms): what the hair is built on.
static func _head_fast(d: Vector3) -> Vector3:
	return WF.surface_fast(d, FACE)


static func _hairline(p: Vector3) -> float:
	return K.profile(HAIRLINE, atan2(absf(p.x), p.z))


# The hair's under-layer: fuller at the crown (volume), at the sides and back (thick hair falling); a groove at the
# parting.
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_fast(d)
	var line := _hairline(p)
	var m := smoothstep(line - 0.008, line + 0.008, p.y + 0.0081)
	var vol := 0.007 + 0.008 * smoothstep(-0.3, 0.9, d.y)
	vol += 0.006 * smoothstep(0.35, 0.95, d.y) * smoothstep(-0.6, 0.2, d.z)
	vol += 0.013 * smoothstep(0.35, 0.95, absf(d.x)) * smoothstep(-0.7, 0.1, d.y) * smoothstep(0.95, 0.35, d.y)
	vol += 0.007 * smoothstep(0.2, -0.6, d.z) * smoothstep(-0.8, 0.0, d.y)
	vol -= 0.004 * exp(-pow((p.x - PART_X) / 0.006, 2.0)) * smoothstep(0.3, 0.7, d.y) * smoothstep(-0.3, 0.3, d.z)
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
		var line := K.profile(HAIRLINE, minf(ph, TAU - ph))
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
	_cache["skin"] = _renormal(b.commit())
	return _cache["skin"]


# The neck: its own mesh, drawn with the head's shader but taking no shadows (its shade under the jaw painted in the
# shader instead, as the Saint's): the jaw's shadow falling across it read as a dark, bruise-like band, dithered.
static func _neck_mesh() -> ArrayMesh:
	if _cache.has("neck"):
		return _cache["neck"]
	# (low down it is shaded with the very normals the body gives its skin where the two meet (tall_figure.gd's
	# _neck_normal), easing to its own by 1.975, so no step in tone shows round her neck)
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
	# (rings 5 mm apart from 1.9 to 1.96, round where it comes out from under the torso's sheath, 2 cm elsewhere)
	var ys := []
	for i in 3:
		ys.append(1.84 + 0.02 * i)
	for i in 12:
		ys.append(1.9 + 0.005 * i)
	for i in 5:
		ys.append(1.96 + 0.02 * i)
	for y: float in ys:
		var t := (y - 1.84) / 0.2
		var r := K.curve(NECK, y)
		# (where the body's skin is outside it, it goes in under it steeply, so the two cross in one clean line; above
		# that it stands a clear 1.6 mm outside the body's skin)
		var round := _torso_round(y) if y < 1.975 else PackedFloat32Array()
		var ring := []
		for j in 24:
			var a := TAU * j / 24.0
			var rj := r
			if not round.is_empty():
				var tr := _round_at(round, a)
				rj = maxf(r - 0.004, tr + 0.0016 - 3.0 * maxf(tr - r, 0.0))
			ring.append(Vector3(cos(a) * rj, y, sin(a) * rj * 1.05 - 0.006 + 0.012 * t))
		rings.append(ring)
	b.tube(rings, false)
	return _renormal(b.commit())


# The body's torso round the neck at height y (radius by angle, as the neck's rings measure it).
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
	_cap(b, 16, 48)
	_locks(b)
	_sweep(b)
	_grow(b, 0)
	_cache["hair"] = _renormal(b.commit())
	return _cache["hair"]


# A lock lying on the hair: an arched strip along `path`, w[i] wide and h[i] high in the middle, its edges tucked down
# into the hair. UV.x across, UV.y along; UV2.x how exposed (0 at its tucked edges).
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


# A lock over the hair along directions `dirs` (from DC): resampled evenly, `lift` over the hair (plus `rise(t)`), w0
# wide at its fullest, h0 high; its root rises softly out of the hair beneath, its end thins and tucks in.
static func _lay(b, dirs: Array, seed: float, lift: float, w0: float, h0: float, end_tuck := 0.6, rise := Callable()) -> void:
	var dense := []
	for d: Vector3 in dirs:
		dense.append(_over(d, 0.0))
	var lens := [0.0]
	for i in range(1, dense.size()):
		lens.append(float(lens[i - 1]) + (dense[i] as Vector3).distance_to(dense[i - 1]))
	var total: float = lens[-1]
	if total < 0.02:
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
		var dd: Vector3 = (dirs[j] as Vector3).slerp(dirs[j + 1], f).normalized()
		var t := float(i) / m
		var wd := w0 * (0.3 + 0.7 * smoothstep(0.0, 0.25, t)) * (1.0 - end_tuck * smoothstep(0.7, 1.0, t))
		var hd := h0 * (0.2 + 0.8 * smoothstep(0.0, 0.25, t)) * (1.0 - 0.4 * smoothstep(0.75, 1.0, t))
		var extra: float = rise.call(t) if rise.is_valid() else 0.0
		path.append(_over(dd, lift + extra - 0.003 * (1.0 - smoothstep(0.0, 0.2, t))))
		ws.append(wd)
		hs.append(hd)
	b.group()
	b.paint(Color(seed, 0, 0, 0.6), P_HAIR)
	_shingle(b, path, ws, hs)


# The parting's line, f 0 (at the front hairline) .. 1 (back over the crown), as a direction from DC.
static func _part_dir(f: float) -> Vector3:
	var a := Vector3(PART_X / DR.x, 0.5, 0.86).normalized()
	var c := Vector3(0.1, 0.99, -0.12).normalized()
	return _slerp(a, c, f)


# The locks drawn down from the parting over her head: round the sides and back to where the long hair falls (the
# sweep lies over the front ones on her right). Lifted over the crown: her volume.
static func _locks(b) -> void:
	for side: float in [-1.0, 1.0]:
		var n := 15 if side < 0.0 else 13
		for k in n:
			var seed := K.hash1(k * 4.7 + side * 3.1 + 2.0)
			var u := clampf((float(k) + 0.3 * (seed - 0.5)) / (n - 1), 0.0, 1.0)
			var az := lerpf(0.9, PI - 0.06, u)
			var root := _part_dir(lerpf(0.1, 1.0, pow(u, 0.7)))
			var e := lerpf(-0.2, -0.62, u)
			var end := Vector3(side * sin(az) * cos(e), sin(e), cos(az) * cos(e)).normalized()
			var mid := Vector3(side * sin(az) * 0.85, 0.62, cos(az) * 0.8).normalized()
			var dirs := []
			for i in 25:
				var t := float(i) / 24.0
				dirs.append(_slerp(_slerp(root, mid, t), _slerp(mid, end, t), t))
			var puff := func(t: float) -> float: return 0.003 * sin(PI * minf(t * 1.6, 1.0))
			_lay(b, dirs, seed, 0.0016 + 0.0009 * float(k % 2), 0.042 + 0.008 * seed, 0.0036, 0.6, puff)


# The front: from the parting her hair sweeps in a soft lifted wave across her forehead (high, clear of her brows) and
# down past her right temple, where it runs on into the long locks framing her face; on her left a smaller sweep from
# the parting down over the left temple.
static func _sweep(b) -> void:
	for k in 8:
		var seed := K.hash1(k * 6.1 + 9.0)
		var u := float(k) / 7.0
		var root := _part_dir(lerpf(0.0, 0.42, u))
		root = (root + Vector3(-0.014, 0.0, 0.0)).normalized()
		var mid := Vector3(lerpf(-0.3, -0.38, u), lerpf(0.4, 0.68, u), lerpf(0.87, 0.62, u)).normalized()
		var temple := Vector3(lerpf(-0.78, -0.82, u), lerpf(0.24, 0.44, u), lerpf(0.58, 0.36, u)).normalized()
		var end := Vector3(-0.97, lerpf(0.04, 0.16, u), lerpf(0.26, 0.02, u)).normalized()
		var ctrl := [root, _slerp(root, mid, 0.5) + Vector3(0, 0.03, 0.02), mid, temple, end]
		var dirs := []
		for v: Vector3 in K.spline(ctrl, 26):
			dirs.append(v.normalized())
		# (lifted most where it leaves the parting and rolls over the forehead: the volume of a soft wave)
		var lift_fn := func(t: float) -> float: return 0.0065 * sin(PI * clampf(t * 1.25, 0.0, 1.0)) * (1.0 - 0.4 * u)
		_lay(b, dirs, seed, 0.0042 + 0.0008 * float(k % 2) + 0.0006 * u, 0.04 + 0.006 * seed, 0.0048, 0.8, lift_fn)
	for k in 4:
		var seed := K.hash1(k * 3.3 + 21.0)
		var u := float(k) / 3.0
		var root := _part_dir(lerpf(0.0, 0.3, u))
		root = (root + Vector3(0.012, 0.0, 0.0)).normalized()
		var mid := Vector3(lerpf(0.5, 0.6, u), lerpf(0.56, 0.62, u), lerpf(0.66, 0.5, u)).normalized()
		var end := Vector3(0.97, lerpf(0.02, 0.12, u), lerpf(0.24, 0.0, u)).normalized()
		var ctrl := [root, _slerp(root, mid, 0.5) + Vector3(0, 0.02, 0.0), mid, end]
		var dirs := []
		for v: Vector3 in K.spline(ctrl, 22):
			dirs.append(v.normalized())
		var lift_fn := func(t: float) -> float: return 0.0035 * sin(PI * clampf(t * 1.3, 0.0, 1.0))
		_lay(b, dirs, seed, 0.0032 + 0.0007 * float(k % 2), 0.038 + 0.006 * seed, 0.0042, 0.85, lift_fn)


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
const BACK_LOCKS := 12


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


static func _fall_mesh() -> ArrayMesh:
	if _cache.has("fall"):
		return _cache["fall"]
	var b := K.Bag.new()
	b.use(_fall_weights)
	# The under-sheet: the shade of the hair beneath, between the wavy locks lying over it, from under the crown to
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
			var p := _back_at(y, a, 0.0)
			# (its lower edge in soft points, hidden under the locks' ends)
			p.y += absf(sin(a * 4.0)) * 0.04 * smoothstep(1.52, 1.43, y)
			var dvv := Vector2(p.x, p.z - lerpf(HEAD_C.z, 0.0, smoothstep(FALL_Y, 1.8, y))).normalized()
			var th := lerpf(0.03, 0.01, smoothstep(1.75, 1.43, y))
			outer.append(p)
			inner.append(p - Vector3(dvv.x, 0.0, dvv.y) * th)
		inner.reverse()
		rows.append(outer + inner)
	b.tube(rows, false)
	# The locks down her back: soft loose waves, neighbours nearly in step, each its own length (longest down the
	# middle), lying over the sheet; two layers, the second over the gaps of the first.
	for layer in 2:
		var cnt := BACK_LOCKS if layer == 0 else BACK_LOCKS - 5
		for k in cnt:
			var seed := K.hash1(k * 5.3 + layer * 11.1 + 4.0)
			var spread := 1.32 if layer == 0 else 1.05
			var a0 := lerpf(-spread, spread, (float(k) + (0.5 if layer == 1 else 0.0)) / float(cnt - (0 if layer == 1 else 1)))
			a0 += 0.05 * (seed - 0.5)
			var y0 := 2.2 - 0.06 * absf(a0) / 1.3 - (0.03 if layer == 1 else 0.0)
			var y1 := 1.36 + 0.07 * pow(absf(a0) / 1.35, 2.0) + 0.04 * seed + (0.05 if layer == 1 else 0.0)
			var pts := []
			var m := 22
			var out0 := 0.006 + 0.007 * float(layer)
			for i in m + 1:
				var t := float(i) / m
				var y := lerpf(y0, y1, t)
				# the wave: the lock swings side to side as it falls, more the further down
				var amp := 0.02 * smoothstep(2.02, 1.8, y)
				var ph := (FALL_Y - y) * 34.0 + a0 * 1.7 + seed * 0.9
				var a := a0 + amp / 0.2 * sin(ph)
				# (its root sunk into the hair beneath, rising out of it)
				var sink := smoothstep(0.0, 0.16, t)
				var p := _back_at(y, a, lerpf(-0.004, out0, sink) + 0.005 * amp / 0.02 * cos(ph))
				# (the ends turn softly out and up)
				var dvv := Vector2(p.x, p.z - lerpf(HEAD_C.z, 0.0, smoothstep(FALL_Y, 1.8, y))).normalized()
				p += Vector3(dvv.x, 0.0, dvv.y) * 0.016 * pow(smoothstep(0.82, 1.0, t), 1.5)
				pts.append(p)
			var path := K.spline(pts, 22)
			var pc := path.size()
			var wide := lerpf(0.046, 0.056, seed) * (1.0 if layer == 0 else 0.88)
			var thick := lerpf(0.015, 0.019, 1.0 - seed)
			var outd := Vector3(sin(PI - a0), 0, cos(PI - a0))
			b.group()
			b.paint(Color(seed, 0, 0, 1.0), P_FALL)
			b.sweep(path, outd, 6, func(i: int, j: int) -> Vector2:
				var t := float(i) / (pc - 1)
				var w := wide * (0.3 + 0.7 * smoothstep(0.0, 0.25, t)) * (1.0 - 0.82 * pow(smoothstep(0.6, 1.0, t), 1.2))
				var h := thick * (0.4 + 0.6 * smoothstep(0.0, 0.2, t)) * lerpf(1.0, 0.45, smoothstep(0.5, 1.0, t))
				var an := TAU * j / 6.0
				return Vector2(cos(an) * w * 0.5, sin(an) * h * 0.5 * (1.0 + 0.25 * cos(2.0 * an))), true)
	# In front of each shoulder: soft wavy locks from her temples down past her cheeks and over her collarbones onto
	# her chest; on her right (the sweep's side) more of them, the front ones framing her face.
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
		var locks := 6 if side < 0.0 else 5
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
				var out := Vector3(q.x, 0, q.z - 0.01).normalized() * (0.004 + 0.007 * seed) * smoothstep(2.1, 1.95, q.y)
				pts.append(Vector3(q.x * side, q.y, q.z) + Vector3(out.x * side, 0, out.z))
			var drop := 0.03 * (seed - 0.5) + 0.02 * sin(li * 2.3)
			pts[pts.size() - 1] += Vector3(0, -drop, 0)
			var path := K.spline(pts, 26)
			var cnt := path.size()
			var facing := Vector3(side * 0.6, 0, 1.0).lerp(Vector3(side, 0, -0.3), clampf(s - 0.8, 0.0, 1.0)).normalized()
			var lat := Vector3.UP.cross(facing).normalized()
			var prev_z := -1.0
			for i in cnt:
				var t := float(i) / (cnt - 1)
				var q: Vector3 = path[i]
				# the wave: side to side across her front as it falls, growing below the jaw
				var amp := 0.018 * smoothstep(2.0, 1.84, q.y)
				var ph := (2.0 - q.y) * 36.0 + li * 0.7 + seed * 0.8 + (0.0 if side < 0.0 else 1.3)
				q += lat * amp * sin(ph) + facing * amp * 0.25 * cos(ph)
				# (the end turns a little in and up)
				var c := smoothstep(0.86, 1.0, t)
				q += Vector3(-side * 0.008 * c, 0.008 * c * c, 0.004 * c)
				q = _clear(q, 0.022)
				# (its root sunk into the hair over her head, rising out of it)
				q = _off_head(q, lerpf(-0.003, 0.005, smoothstep(0.0, 0.14, t)))
				# (below the bust's fullest it hangs from there, not back in under it)
				if q.y < 1.64 and s < 1.2 and q.z < prev_z - 0.002:
					q.z = prev_z - 0.002
				prev_z = q.z
				path[i] = q
			var wide := lerpf(0.046, 0.058, seed)
			var thick := lerpf(0.009, 0.012, 1.0 - seed)
			b.group()
			b.paint(Color(seed, 0, 0, 1.0), P_FALL)
			b.sweep(path, facing, 6, func(i: int, j: int) -> Vector2:
				var t := float(i) / (cnt - 1)
				var w := wide * (0.3 + 0.7 * smoothstep(0.0, 0.2, t)) * (1.0 - 0.88 * pow(smoothstep(0.55, 1.0, t), 1.3))
				var h := thick * (0.4 + 0.6 * smoothstep(0.0, 0.16, t)) * lerpf(1.0, 0.5, smoothstep(0.4, 1.0, t))
				var an := TAU * j / 6.0
				return Vector2(cos(an) * w * 0.5, sin(an) * h * 0.5 * (1.0 + 0.25 * cos(2.0 * an))), true)
	_cache["fall"] = _renormal(b.commit())
	return _cache["fall"]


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
	return K.material("liora_head" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + _code(), params)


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
	bool model_space = part > 1.5 && part < 2.5;   // (the long hair: built where it is, not grown)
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
float bow(float x) { float ax = abs(x); return 0.0012 * exp(-pw((ax - 0.0048) / 0.0036, 2.0)) - 0.0005 * exp(-pw(x / 0.0018, 2.0)); }

// The eye's axis rises toward the outer corner (a gentle lift); t -1 at the inner corner .. 1 at the outer.
float tilt(float t) { return 0.0027 * t + 0.0002; }
// An almond: the upper lid's highest a little inside the middle, both corners tapering to a point.
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) + 0.0101 * pw(k, 0.7) * (1.0 - 0.18 * t); }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) - 0.0059 * pw(k, 0.78) * (1.0 + 0.1 * t); }
// The lid's crease above it (a clear fold), closest to the lash line at the corners.
float crease_y(float t) { float k = max(1.0 - t * t, 0.0); return lid_up(t) + 0.0030 + 0.0024 * pw(k, 0.7) + 0.0006 * t; }

// One eye: q from its middle, x toward the outer corner; side 1 her left (both catch the light alike).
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
		// the white: warm, shaded toward the corners and under the upper lid; a rosy inner corner
		vec3 white = vec3(0.935, 0.950, 0.940) * (1.0 - 0.22 * smoothstep(0.3, 1.0, abs(t)));
		white = mix(white, vec3(0.86, 0.6, 0.58), (1.0 - smoothstep(0.0, 0.0035, abs(q.x + W * 0.93) + abs(q.y - tilt(-1.0)) * 0.6)) * 0.8);
		vec2 ic = vec2(0.0001, 0.0001);
		vec2 iq = (q - ic) / vec2(0.0143, 0.0145);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		// dark brown: deepest under the lid, warm and clear below, an amber ring round the pupil, fine streaks
		vec3 iris = mix(eyes_col * 1.2, eyes_ring_col * 1.1, smoothstep(-0.9, 0.9, iq.y) * 0.55);
		float streak = 0.5 + 0.5 * sin(ang * 33.0 + sin(ang * 5.0) * 2.0);
		iris *= 0.82 + 0.3 * streak * smoothstep(0.32, 0.8, r);
		iris = mix(iris, amber_col * 1.1, (1.0 - smoothstep(0.32, 0.64, r)) * 0.62 * smoothstep(0.24, 0.34, r));
		iris = mix(iris, eyes_ring_col * 0.55, smoothstep(0.78, 0.98, r));
		iris = mix(iris, vec3(0.02, 0.015, 0.012), 1.0 - smoothstep(0.26, 0.31, r));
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

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec) {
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
	vec4 e = eye(q, side, wet);
	c = mix(c, e.rgb, e.a);
	rough = mix(rough, 0.16, wet);
	spec = mix(spec, 0.5, wet);
	// the lips: full, closed in a warm smile; a defined bow over a fuller lower lip; rose-brown, the upper a shade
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
	float rough = 0.5;
	float spec = 0.42;
	vec3 back = vec3(0.0);
	float rim = 0.2;
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	NORMAL = nv;
	vec3 q = rp - DC;
	if (part < 0.5) {
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		// a soft warm fill on the side away from the sun (linear about 0.36, 0.27, 0.22): the shadow side of the face
		// reads as skin in shade, not a muddy brown patch
		// (Dec 9: the same fill all the way down the neck; her body (tall_mage.gd) eases its skin's fill to it up her chest,
		// so face, neck and chest share one shade tone)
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
			c = face(c, rp, rough, spec);
		}
		if (q.y < -0.1 && vcol.a > 0.75) {
			c *= 1.0 - 0.14 * smoothstep(-0.215, -0.165, q.y) * smoothstep(-0.115, -0.15, q.y) * smoothstep(-0.02, 0.04, q.z);
		}
		if (q.y > -0.14) {
			float az = at2(abs(q.x), q.z);
			float line = hairline(az) + hl_jit(az);
			float wisp = n3(vec3(az * 60.0, q.y * 300.0, 3.0));
			float hl = smoothstep(line - 0.011, line + 0.002, q.y + 0.002 * (wisp - 0.5));
			c = mix(c, mix(c, mix(hair_dark_col, hair_col, 0.6), 0.8), hl * hl * 0.85);
		}
		rim = 0.15;
	} else {
		// glossy dark-brown hair: fine strands along each lock, each lock its own tone, a warm caramel sheen across
		float seed = vcol.r;
		bool cap = vcol.a < 0.5;
		bool shingle = vcol.a > 0.5 && vcol.a < 0.7;
		bool fall = part > 1.5;
		vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		vec3 hc;
		float shine = 0.0;
		float top = fall ? 0.2 : smoothstep(-0.02, 0.12, q.y);
		if (cap) {
			vec3 nq = unit(q, vec3(0.0, 1.0, 0.0));
			float s = (at2(nq.x, nq.z) / 6.2832 + 0.5) * 120.0;
			float fine = 0.5 + 0.5 * sin(s * 6.2832);
			fine = mix(fine, 0.5, smoothstep(0.3, 1.0, fwidth(s)));
			hc = mix(hair_dark_col, hair_col, 0.6) * (0.9 + 0.12 * fine);
			float az = at2(abs(q.x), q.z);
			hc = mix(hc, mix(hair_dark_col, hair_col, 0.55) * 0.95, 1.0 - smoothstep(0.006, 0.022, q.y - hairline(az) - hl_jit(az)));
			float pd = abs(dot(nq, PART_N));
			float on_part = step(0.0, dot(cross(PART_A, nq), PART_N)) * step(0.0, dot(cross(nq, PART_B), PART_N));
			hc = mix(hc, hair_col * 0.85, (1.0 - smoothstep(0.01, 0.06, pd)) * on_part);
			hc = mix(hc, skin_col * vec3(0.7, 0.58, 0.52), (1.0 - smoothstep(0.0015, 0.005, pd)) * on_part * 0.3);
			vec3 down = (VIEW_MATRIX * (MODEL_MATRIX * vec4(0.0, -1.0, 0.0, 0.0))).xyz;
			vec3 tdir = unit(down - nv * dot(down, nv), vec3(0.0, 1.0, 0.0));
			shine = kk(tdir, nv, vv, lv, 0.0, 60.0) * 0.12;
			if (fall) { hc *= 0.8; }
		} else {
			float along = UV.y;
			float expo;
			float s;
			if (shingle) {
				expo = UV2.x;
				s = UV.x * 24.0;
			} else {
				float upn = sin(UV.x * 6.2832);
				expo = fall ? mix(0.7, 1.0, smoothstep(-0.6, 0.6, upn)) : smoothstep(-0.85, 0.75, upn);
				s = UV.x * (vcol.r > 0.25 && vcol.r < 0.35 ? 120.0 : 36.0);
			}
			float wob = 0.35 * sin(along * 7.0 + seed * 9.0) + 0.15 * sin(along * 17.0 + seed * 4.0);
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
			float tone = 0.88 + 0.22 * h3(vec3(seed * 17.0, 3.0, 1.0));
			hc = mix(hair_dark_col, hair_col, 0.6 + 0.4 * expo) * tone;
			hc *= 0.88 + 0.2 * strand;
			if (!fall) { hc *= 0.84 + 0.16 * smoothstep(0.0, 0.22, along); }
			hc *= mix(0.72, 1.0, expo);
			// (the ends a touch lighter: sun on the lengths)
			if (fall) { hc = mix(hc, hair_light_col * 0.7, smoothstep(0.55, 1.0, along) * 0.12); }
			vec3 tn = strand_dir(VERTEX, nv, along);
			shine = (kk(tn, nv, vv, lv, -0.06, 90.0) * 0.7 + kk(tn, nv, vv, lv, 0.1, 24.0) * 0.3) * (0.55 + 0.6 * strand) * expo;
		}
		hc = mix(hc, hair_light_col * 0.55, top * 0.05);
		hc += hair_light_col * vec3(1.0, 0.95, 0.9) * shine * 0.42;
		c = hc;
		rough = 0.45;
		spec = 0.3;
		back = hair_col * 0.25;
		rim = 0.3;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
