# The tall Mage's head (her outfit and hat are scripts/tall/tall_mage.gd): a bookish young star-mage. Built on
# tall_kit.gd like lightkeeper_head.gd (whose design-space growing, shell and shingle tools this follows), every piece
# skinned by a Bag. Model space at rest: KayKit units, +Z her front, +X her left.
#
# The face: her own, not the Lighthouse Keeper's round smile or the Tree-topper's egg. A gentle oval with a soft U chin
# (Ted, Dec 6 night: "the chins are still too pointy"), high soft cheekbones, a slim straight nose with a softly rounded
# tip, eyes a little closer set (Ted's ask for every face) and a touch larger, amethyst with gold flecks round the pupil;
# softly arched brown brows lifted a little, as if she has just read something wonderful; a closed, curious little
# smile with a defined bow; a wash of violet on her lids; a tiny gold star painted at the corner of her left eye. Round
# gold reading spectacles perched on her nose (she is bookish).
# The hair: warm chestnut brown, a honey sheen in the light, straight and long (first drawn midnight-dark, which under
# the hat's shadow read as a black helmet; then auburn, the Tree-topper's colour beside her in a lineup). A side parting on her left; curtain bangs
# swept from it across her forehead to both temples, framing her face; the rest drawn down from the parting in locks
# over the head; a long curtain down her back to the shoulder blades, its ends turning up a little; locks falling in
# front of each shoulder onto her chest. The hat (when she wears it) sits over all of it: the bangs show under its brim
# and the long hair falls from under it.
# What moves: nothing in the shader; the long hair follows the bones (the head at its root, the chest and spine down
# her back), so it stays on her.
#
#   add(sk, role, palette)  face, neck, hair and spectacles on the skeleton (palette overrides PALETTE keys)
#   hull()                  head and hair points above y 1.97 in head-bone space (bare-headed crowns fit to it)
#   cap_point(d)            the hair's under-layer the way d points from DC, in model space (the hat fits round it)
#   brow_point(), crown_point()   model-space rest points for the outfit (a circlet's front, the top of the hair)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const JS = preload("res://scripts/tall/jaw_sculpt.gd")

# As lightkeeper_head.gd: the head and its hair are BUILT in a design space (head centre DC) and grown GROW times about
# PIVOT (above the crown), so the chin comes down toward the neck. The shader shrinks rest positions back.
const DC := Vector3(0.0, 2.1015, 0.014)
const DR := Vector3(0.113, 0.164, 0.147)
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
	"skin": "#f4d3c0",
	"hair": "#94603d", "hair_dark": "#3e2214", "hair_light": "#e8b986",
	"eyes": "#8d5cc8", "eyes_ring": "#3a1f63", "fleck": "#f2c45a",
	"brows": "#3e2218", "lashes": "#1e110b", "lids": "#a98ac9",
	"lips": "#c9657a", "blush": "#ee98a0",
	"gold": "#e9bf5a", "star": "#ffe08a",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0
const P_HAIR := 1.0      # the under-layer, the bangs and the locks over her head (design space, grown)
const P_FALL := 2.0      # the long hair: down her back and in front of her shoulders (model space, not grown)
const P_GLASS := 3.0     # the spectacles' gold wire (grown)

const EYE := Vector2(0.0385, 0.0095)    # an eye's middle from DC (x out from the nose): closer set (Ted)
const EYE_W := 0.0248                    # an eye's half width (a touch larger than the others')
const PART_X := 0.024                    # her parting, on her left
const NOSE_Y := -0.0315
const MOUTH_Y := -0.0595
const MOUTH_W := 0.0185
const SMILE := 0.0036
const CHIN_Y := -0.1105
const CHIN_TIP := 0.5
const CHIN_FILL := 0.15
const CHIN_LO := -0.117
const SPECTACLES := true

# The hairline: its height (from DC) by the angle round the head (0 the front, PI the back). High on the forehead
# (under the bangs), down the sides of her face (the hair covers her ears), low at the nape.
const HAIRLINE := [[0.0, 0.078], [0.45, 0.074], [0.85, 0.056], [1.1, 0.03], [1.25, 0.0], [1.42, -0.045], [1.7, -0.07],
		[2.2, -0.085], [3.1416, -0.092]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var _r := role
	var one := material(false, palette)
	var two := material(true, palette)
	K.put(sk, "MageHead_Skin", _skin_mesh(), one)
	K.put(sk, "MageHead_Hair", _hair_mesh(), one)
	K.put(sk, "MageHead_Fall", _fall_mesh(), two)
	if SPECTACLES:
		K.put(sk, "MageHead_Specs", _specs_mesh(), one)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for m in [_skin_mesh(), _hair_mesh(), _fall_mesh()]:
		# (the rest positions as built: the grown parts are grown in VERTEX already)
		for p: Vector3 in (m as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache["hull"] = out
	return out


# The hair's under-layer the way d points (from DC), grown into model space.
static func cap_point(d: Vector3) -> Vector3:
	return grow(DC + _cap_r(d.normalized()))


# The middle of her forehead just under the bangs' roots (model space), and the top of her hair.
static func brow_point() -> Vector3:
	return grow(_over(Vector3(0.0, 0.52, 0.86), 0.0))


static func crown_point() -> Vector3:
	return grow(_over(Vector3(0.0, 1.0, 0.0), 0.006))


# ---------------- normals (as lightkeeper_head.gd: no normal may blend to zero across a triangle) ----------------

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


static func _shell(b, c: Vector3, lat: int, lon: int, surf: Callable, front := 1.5) -> void:
	var rows := []
	var dens := func(th: float) -> float: return 1.0 + 2.2 * smoothstep(0.2, 0.42, th) * smoothstep(2.1, 1.8, th)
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
			row.append(c + surf.call(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, true)


# The head's surface the way `d` points (from DC). A gentle oval: the skull as lightkeeper_head's, then her own face:
# the jaw tapering a little more slowly from high, soft cheekbones into a soft round chin (a U, filled out wider at its
# last few centimetres: CHIN_TIP, and up the jaw: CHIN_FILL); a slim straight nose with a softly rounded tip; a closed
# smile with a defined bow over a fuller lower lip; a gentle brow ridge over shallow sockets. Below the cheeks it is
# reshaped by a real lower jaw (jaw_sculpt.gd, JAW below).
static func _head_r(d: Vector3) -> Vector3:
	return JS.sculpt(_head_r0(d), JAW)


# Her lower jaw (Sara, Dec 7: the chins were too weak, the mouth running straight into the neck): the angle under
# each ear about 125 degrees in profile, a jawline that tapers from the cheeks to a soft round chin standing a little
# behind her lower lip, a clean under-chin back to the neck. Design units from DC (see jaw_sculpt.gd).
const JAW := {
	"gon": Vector2(-0.012, -0.071), "con": Vector2(-0.0244, -0.0246),
	"chin": Vector3(0.0, -0.098, 0.106), "chin_r": Vector3(0.023, 0.018, 0.019),
	"gw": 0.071, "cw": 0.014, "cheek_w": 0.112, "cheek_h": 0.05, "k": 0.01, "kc": 0.016, "ko": 0.01,
	"top": -0.015, "back": -0.06,
}


static func _head_r0(d: Vector3) -> Vector3:
	var p := Vector3(d.x * DR.x, d.y * DR.y * (0.86 if d.y < 0.0 else 0.955), d.z * DR.z)
	var front := smoothstep(-0.3, 0.7, d.z)
	var back := smoothstep(0.1, -0.7, d.z)
	var sq := absf(d.x) * absf(d.z) * 4.0
	p.x *= 1.0 + 0.05 * sq * smoothstep(-0.3, 0.2, d.y) - 0.04 * smoothstep(0.6, 0.95, absf(d.x)) * smoothstep(-0.2, 0.5, d.y)
	p.x *= 1.0 - 0.07 * smoothstep(0.0, 0.75, d.y)
	p.z *= 1.0 + 0.07 * back * exp(-pow((d.y - 0.12) / 0.45, 2.0))
	p.z *= 1.0 - 0.2 * back * smoothstep(-0.25, -0.85, d.y)
	p.z *= 1.0 - 0.025 * front * smoothstep(0.3, 0.8, d.y)
	p.x *= 1.0 - 0.06 * exp(-pow((absf(d.x) - 0.72) / 0.18, 2.0) - pow((d.y - 0.3) / 0.22, 2.0)) * smoothstep(-0.1, 0.4, d.z)
	# the jaw: from high cheekbones, tapering evenly to the chin
	var low := clampf(-d.y / 0.95, 0.0, 1.0)
	var nar := pow(smoothstep(0.02, 1.0, low), 1.15)
	p.x *= 1.0 - 0.5 * nar * (0.55 + 0.45 * front) - 0.04 * pow(low, 3.0) * front
	p.x *= 1.0 - 0.07 * smoothstep(0.05, 0.4, low) * (0.55 + 0.45 * front)
	p.z *= 1.0 - 0.08 * pow(low, 2.0) * front
	var lift_u := smoothstep(0.66, -0.2, d.z) * (1.0 - 0.55 * smoothstep(0.4, 0.8, absf(d.x)) * smoothstep(-0.15, 0.2, d.z))
	p.y *= 1.0 - 0.5 * lift_u * smoothstep(-0.2, -0.8, d.y)
	var jaw := exp(-pow((d.y + 0.6) / 0.26, 2.0)) * exp(-pow((d.z - 0.15) / 0.45, 2.0))
	p.x += 0.003 * signf(d.x) * jaw * smoothstep(0.2, 0.6, absf(d.x))
	# the soft U chin (wider only: the chin stays as low and the features keep their places; not under the ears)
	var tip := CHIN_TIP * (1.0 - smoothstep(CHIN_LO, CHIN_LO + 0.07, p.y)) * smoothstep(0.25, 0.65, d.z)
	p.x *= 1.0 + tip + CHIN_FILL * (1.0 - smoothstep(CHIN_LO, -0.01, p.y)) * smoothstep(-0.3, 0.35, d.z)
	if d.z > 0.0:
		p.z *= 1.0 - 0.07 * smoothstep(0.35, 0.95, absf(d.x))
		var f := smoothstep(0.25, 0.75, d.z)
		var x := p.x
		var y := p.y
		var ax := absf(x)
		var z := 0.0
		# the nose: a slim straight bridge from between the eyes to a softly rounded tip; narrow wings
		var nb := smoothstep(0.02, 0.0, y) * smoothstep(NOSE_Y - 0.004, NOSE_Y + 0.008, y)
		var rise := smoothstep(0.012, NOSE_Y + 0.004, y)
		z += (0.0022 + 0.0036 * rise) * exp(-pow(x / 0.0068, 2.0)) * nb
		z += 0.0068 * g2(x, y - NOSE_Y - 0.0005, 0.0076, 0.0068)
		z += 0.0028 * (g2(x - 0.0098, y - NOSE_Y + 0.0035, 0.0052, 0.0048) + g2(x + 0.0098, y - NOSE_Y + 0.0035, 0.0052, 0.0048))
		z -= 0.0013 * g2(x, y - NOSE_Y + 0.0098, 0.012, 0.0026)
		var ph := smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.013, y) * smoothstep(MOUTH_Y + 0.004, MOUTH_Y + 0.009, y)
		z += 0.0009 * exp(-pow((ax - 0.0034) / 0.0017, 2.0)) * ph - 0.0005 * exp(-pow(x / 0.002, 2.0)) * ph
		# the lips: closed, a defined bow over a fuller lower lip
		var my := smile_y(x)
		var bow := 0.0011 * exp(-pow((ax - 0.0045) / 0.0035, 2.0))
		z += 0.0029 * exp(-pow((y - my - 0.0036 - bow) / 0.0027, 2.0)) * exp(-pow(x / 0.0158, 4.0))
		z += 0.0046 * exp(-pow((y - my + 0.0062) / 0.0037, 2.0)) * exp(-pow(x / 0.0138, 4.0))
		z -= 0.0009 * exp(-pow((y - my) / 0.0012, 2.0)) * (1.0 - smoothstep(0.85, 1.1, ax / MOUTH_W))
		z -= 0.0022 * g2(x, y - my + 0.0168, 0.014, 0.0036)
		z += 0.001 * g2(ax - MOUTH_W - 0.004, y - my - 0.006, 0.007, 0.008)
		# the chin: a broad soft round
		z += 0.0085 * g2(x, y - CHIN_Y, 0.026, 0.018)
		z += 0.0085 * g2(x, y + 0.075, 0.04, 0.038)
		# the eyes
		z -= 0.0064 * g2(ax - EYE.x, y - EYE.y, 0.024, 0.016)
		z += 0.0048 * g2(ax - EYE.x, y - EYE.y, 0.0165, 0.0108)
		z += 0.0034 * g2(ax - EYE.x * 0.9, y - EYE.y - 0.031, 0.034, 0.009)
		z -= 0.0007 * g2(x, y - EYE.y - 0.006, 0.012, 0.01)
		# high soft cheekbones, small apples, a gentle hollow under them
		z += 0.0042 * g2(ax - 0.061, y + 0.009, 0.024, 0.014)
		z += 0.0034 * g2(ax - 0.05, y + 0.027, 0.02, 0.016)
		p.x += 0.003 * signf(x) * g2(ax - 0.074, y + 0.004, 0.026, 0.02)
		z -= 0.0028 * g2(ax - 0.066, y + 0.058, 0.02, 0.02)
		p.z += z * f
	return p


# The face's surface (design space) at x, y in front: the direction whose point lands there.
static func _face_pt(x: float, y: float) -> Vector3:
	var d := Vector3(x / DR.x, y / DR.y, 0.0)
	d.z = sqrt(maxf(1.0 - d.x * d.x - d.y * d.y, 0.05))
	for i in 14:
		var p := _head_r(d.normalized())
		d.x += (x - p.x) / DR.x
		d.y += (y - p.y) / DR.y
		d.z = sqrt(maxf(1.0 - d.x * d.x - d.y * d.y, 0.05))
	return DC + _head_r(d.normalized())


static func _hairline(p: Vector3) -> float:
	return K.profile(HAIRLINE, atan2(absf(p.x), p.z))


# The hair's under-layer: close over the head, fuller at the sides and back (straight hair falling), a groove at the
# parting.
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_r(d)
	var line := _hairline(p)
	var m := smoothstep(line - 0.008, line + 0.008, p.y + 0.0081)
	var vol := 0.006 + 0.006 * smoothstep(-0.3, 0.9, d.y)
	vol += 0.009 * smoothstep(0.35, 0.95, absf(d.x)) * smoothstep(-0.7, 0.1, d.y) * smoothstep(0.95, 0.35, d.y)
	vol += 0.006 * smoothstep(0.2, -0.6, d.z) * smoothstep(-0.8, 0.0, d.y)
	vol -= 0.0035 * exp(-pow((p.x - PART_X) / 0.006, 2.0)) * smoothstep(0.3, 0.7, d.y) * smoothstep(-0.3, 0.3, d.z)
	vol *= lerpf(0.15, 1.0, smoothstep(line, line + 0.03, p.y))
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
			if _head_r(dir * cos(mid) + Vector3.UP * sin(mid)).y < line:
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
	var a := _head_r(d)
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
	_shell(b, DC, 44, 56, _head_r, 1.6)
	_grow(b, 0)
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
	_cache["skin"] = _renormal(b.commit())
	return _cache["skin"]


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
	_bangs(b)
	_grow(b, 0)
	_cache["hair"] = _renormal(b.commit())
	return _cache["hair"]


# A lock lying on the hair (lightkeeper_head.gd's shingle): an arched strip along `path`, w[i] wide and h[i] high in the
# middle, its edges tucked down into the hair. UV.x across, UV.y along; UV2.x how exposed (0 at its tucked edges).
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


# A lock over the hair along directions `dirs` (from DC): resampled evenly, `lift` over the hair, w0 wide at its
# fullest, h0 high; its root rises softly out of the hair beneath, its end thins and tucks in.
static func _lay(b, dirs: Array, seed: float, lift: float, w0: float, h0: float, end_tuck := 0.6) -> void:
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
		path.append(_over(dd, lift - 0.003 * (1.0 - smoothstep(0.0, 0.2, t))))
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
# bangs lie over the front ones).
static func _locks(b) -> void:
	for side: float in [-1.0, 1.0]:
		var n := 15 if side < 0.0 else 12
		for k in n:
			var seed := K.hash1(k * 4.7 + side * 3.1 + 2.0)
			var u := clampf((float(k) + 0.3 * (seed - 0.5)) / (n - 1), 0.0, 1.0)
			# from the temple (u 0) round to the middle of the back (u 1)
			var az := lerpf(0.95, PI - 0.06, u)
			var root := _part_dir(lerpf(0.12, 1.0, pow(u, 0.7)))
			var e := lerpf(-0.18, -0.62, u)
			var end := Vector3(side * sin(az) * cos(e), sin(e), cos(az) * cos(e)).normalized()
			# (bowed out over the side of the head: a great circle would cut across the crown)
			var mid := Vector3(side * sin(az) * 0.85, 0.62, cos(az) * 0.8).normalized()
			var dirs := []
			for i in 25:
				var t := float(i) / 24.0
				var dd := _slerp(_slerp(root, mid, t), _slerp(mid, end, t), t)
				dirs.append(dd)
			_lay(b, dirs, seed, 0.0016 + 0.0012 * float(k % 2), 0.034 + 0.008 * seed, 0.0042)


# Curtain bangs: from the parting across her forehead, dipping to her brows toward the outer ends, and back past each
# temple, framing her face (and showing under the hat's brim).
static func _bangs(b) -> void:
	for side: float in [-1.0, 1.0]:
		var n := 6 if side < 0.0 else 4
		for k in n:
			var seed := K.hash1(k * 6.1 + side * 1.3 + 9.0)
			var u := float(k) / (n - 1)
			var root := _part_dir(lerpf(0.02, 0.32, u))
			root = (root + Vector3(side * 0.03, 0.0, 0.0)).normalized()
			var mid := Vector3(side * lerpf(0.34, 0.5, u) + PART_X / DR.x * 0.5, lerpf(0.4, 0.52, u), 0.84).normalized()
			var low := Vector3(side * lerpf(0.72, 0.78, u), lerpf(0.2, 0.3, u), lerpf(0.66, 0.5, u)).normalized()
			var end := Vector3(side * 0.95, lerpf(0.05, 0.16, u), lerpf(0.3, 0.05, u)).normalized()
			var ctrl := [root, _slerp(root, mid, 0.5) + Vector3(0, 0.04, 0.02), mid, low, end]
			var dirs := []
			for v: Vector3 in K.spline(ctrl, 24):
				dirs.append(v.normalized())
			_lay(b, dirs, seed, 0.0042 + 0.0009 * float(k % 2) + 0.0006 * u, 0.036 + 0.006 * seed, 0.0048, 0.45)


# ---------------- the long hair (model space: it lies on her back and shoulders) ----------------

# The under-layer's point at model height y, `a` round from her front toward her left (the long hair's top hugs it):
# the outer of the hair cap and the skull (the cap alone stops above the nape, and the hair hung from there left the
# back of her neck bare).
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


# Head to chest by height: the long hair hangs from the head and lies on the back.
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


const FALL_Y := 2.045


static func _fall_mesh() -> ArrayMesh:
	if _cache.has("fall"):
		return _cache["fall"]
	var b := K.Bag.new()
	b.use(_fall_weights)
	# The back: a thick curtain from under the crown to her shoulder blades, its ends turned up a little in soft points.
	b.paint(Color(0.3, 0, 0, 1.0), P_FALL)
	var rows := []
	var n := 30
	var nr := 26
	for i in nr:
		var y := lerpf(2.2, 1.44, float(i) / (nr - 1))
		var outer := []
		var inner := []
		var spread := lerpf(1.95, 1.35, smoothstep(2.1, 1.8, y))
		for j in n:
			var a := lerpf(-spread, spread, float(j) / (n - 1))   # 0 = straight back
			var az := PI - a                                        # (round from her front)
			var r: float
			var cz := 0.0
			var th := lerpf(0.036, 0.012, smoothstep(1.72, 1.44, y))
			var p: Vector3
			# (above FALL_Y it hugs the head; below, it falls straight from there: the skull curves in under to the
			# nape, and hair hugging that went into her neck)
			if y > FALL_Y:
				var c := _cap_at(y, az)
				var dv := Vector2(c.x, c.z - HEAD_C.z)
				p = Vector3(c.x, y, c.z) + Vector3(dv.normalized().x, 0, dv.normalized().y) * (0.006 + 0.004 * sin(a * 5.0 + y * 9.0))
			else:
				var c0 := _cap_at(FALL_Y, az)
				var dv0 := Vector2(c0.x, c0.z - HEAD_C.z)
				var r0 := dv0.length() + 0.006
				var dir := Vector3(sin(az), 0, cos(az))
				var k := smoothstep(FALL_Y, 1.8, y)
				r = lerpf(r0, Vector2(dir.x * 0.185, dir.z * 0.11).length() + 0.06, k)
				r += 0.008 * sin(a * 7.0 + y * 11.0) * k + 0.004 * sin(a * 17.0 - y * 23.0) * k
				p = Vector3(dir.x * r, y, HEAD_C.z * (1.0 - k) + dir.z * r + 0.0 * cz)
				p = _clear(p, 0.03)
			# the ends: soft points, turned up a little
			p.y += absf(sin(a * 4.0)) * 0.06 * smoothstep(1.56, 1.44, y)
			var dvv := Vector2(p.x, p.z - lerpf(HEAD_C.z, 0.0, smoothstep(FALL_Y, 1.8, y))).normalized()
			var flip := smoothstep(1.53, 1.44, y) * 0.02
			p += Vector3(dvv.x, 0.0, dvv.y) * flip
			outer.append(p)
			inner.append(p - Vector3(dvv.x, 0.0, dvv.y) * th)
		inner.reverse()
		rows.append(outer + inner)
	# (no caps: a fan from the ring's middle would cut across her back; the material is two-sided)
	b.tube(rows, false)
	# In front of each shoulder: soft straight locks from her temples down over her collarbones onto her chest, the
	# front ones longest, each a rounded clump along a path blended between guides that clear her face and shoulders.
	b.paint(Color(0.5, 0, 0, 1.0), P_FALL)
	var guides := [
		[Vector3(0.088, 2.13, 0.08), Vector3(0.116, 2.06, 0.07), Vector3(0.124, 1.98, 0.066), Vector3(0.122, 1.9, 0.084),
			Vector3(0.114, 1.81, 0.112), Vector3(0.104, 1.72, 0.138), Vector3(0.096, 1.64, 0.15), Vector3(0.09, 1.58, 0.15)],
		[Vector3(0.105, 2.13, 0.04), Vector3(0.132, 2.05, 0.04), Vector3(0.146, 1.96, 0.04), Vector3(0.152, 1.88, 0.06),
			Vector3(0.15, 1.8, 0.088), Vector3(0.142, 1.72, 0.104), Vector3(0.132, 1.65, 0.106), Vector3(0.12, 1.6, 0.104)],
		[Vector3(0.115, 2.12, -0.01), Vector3(0.148, 2.04, -0.012), Vector3(0.166, 1.95, -0.03), Vector3(0.176, 1.86, -0.074),
			Vector3(0.168, 1.76, -0.098), Vector3(0.152, 1.66, -0.11), Vector3(0.136, 1.57, -0.114), Vector3(0.12, 1.5, -0.116)],
	]
	const LOCKS := 5
	for side: float in [-1.0, 1.0]:
		for li in LOCKS:
			var s := float(li) / (LOCKS - 1) * 2.0
			var seed := K.hash1(li * 3.1 + side * 7.7)
			var gi := mini(int(s), 1)
			var g0: Array = guides[gi]
			var g1: Array = guides[gi + 1]
			var f := s - gi
			var pts := []
			for k in g0.size():
				var q: Vector3 = (g0[k] as Vector3).lerp(g1[k], f)
				var out := Vector3(q.x, 0, q.z - 0.01).normalized() * (0.004 + 0.008 * seed) * smoothstep(2.1, 1.95, q.y)
				pts.append(Vector3(q.x * side, q.y, q.z) + Vector3(out.x * side, 0, out.z))
			var drop := 0.035 * (seed - 0.5) + 0.025 * sin(li * 2.3)
			pts[pts.size() - 1] += Vector3(0, -drop, 0)
			var path := K.spline(pts, 22)
			var cnt := path.size()
			for i in cnt:
				var t := float(i) / (cnt - 1)
				var c := smoothstep(0.85, 1.0, t)
				path[i] += Vector3(-side * 0.008 * c, 0.008 * c * c, 0.004 * c)
				path[i] = _clear(path[i], 0.022)
				# (off her face and the top of her hair: at least a little outside the under-layer near the head)
				var q: Vector3 = path[i]
				if q.y > 1.96:
					var az := atan2(q.x, q.z - HEAD_C.z)
					var cp := _cap_at(q.y, az)
					var need := Vector2(cp.x, cp.z - HEAD_C.z).length() + 0.004
					var have := Vector2(q.x, q.z - HEAD_C.z)
					if have.length() < need:
						have = have.normalized() * need
						path[i] = Vector3(have.x, q.y, have.y + HEAD_C.z)
			var wide := lerpf(0.05, 0.06, seed)
			var thick := lerpf(0.008, 0.011, 1.0 - seed)
			var facing := Vector3(side * 0.6, 0, 1.0).lerp(Vector3(side, 0, -0.3), clampf(s - 0.8, 0.0, 1.0))
			b.group()
			b.paint(Color(seed, 0, 0, 1.0), P_FALL)
			b.sweep(path, facing.normalized(), 8, func(i: int, j: int) -> Vector2:
				var t := float(i) / (cnt - 1)
				var w := wide * (0.7 + 0.3 * sin(PI * minf(t * 1.4, 1.0))) * (1.0 - 0.9 * pow(smoothstep(0.55, 1.0, t), 1.3))
				var h := thick * lerpf(1.0, 0.45, smoothstep(0.4, 1.0, t))
				var a := TAU * j / 8.0
				return Vector2(cos(a) * w * 0.5, sin(a) * h * (1.0 + 0.25 * cos(2.0 * a))), true)
	_cache["fall"] = _renormal(b.commit())
	return _cache["fall"]


# ---------------- the spectacles (design space, grown) ----------------

const LENS_R := 0.0205
const LENS_DROP := 0.0055     # (perched a little low on her nose: she looks over them as much as through them)
const LENS_OUT := 0.0105      # how far in front of the face at the eye's middle


static func lens_center(side: float) -> Vector3:
	var cx := side * (EYE.x + 0.001)
	var cy := EYE.y - LENS_DROP
	var f := _face_pt(cx, cy)
	return Vector3(DC.x + cx, DC.y + cy, f.z + LENS_OUT)


static func _specs_mesh() -> ArrayMesh:
	if _cache.has("specs"):
		return _cache["specs"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_GLASS)
	var wire := 0.0011
	for side: float in [-1.0, 1.0]:
		var c := lens_center(side)
		var nrm := Vector3(side * 0.14, 0.05, 1.0).normalized()
		var xa := Vector3.UP.cross(nrm).normalized()
		var ya := nrm.cross(xa)
		var ring := []
		for i in 33:
			var a := TAU * i / 32.0
			ring.append(c + (xa * cos(a) + ya * sin(a)) * LENS_R)
		b.group()
		b.round_tube(ring, nrm, 6, func(_t: float) -> float: return wire, false)
		# the arm: from the rim's outer edge back along the side of her head into her hair
		var pts := [c + Vector3(side, 0, 0) * LENS_R]
		for k in 5:
			var t := float(k + 1) / 5.0
			var az := lerpf(0.75, 1.55, t)
			var d := Vector3(side * sin(az), (EYE.y + 0.004) / DR.y, cos(az)).normalized()
			pts.append(_over(d, 0.004 + 0.002 * t))
		b.group()
		b.round_tube(K.spline(pts, 12), Vector3.UP, 5, func(_t: float) -> float: return wire * 0.95, true)
	# the bridge: a little arch over the nose
	var l := lens_center(1.0) + Vector3(-LENS_R * 0.98, 0.003, 0.0)
	var r := lens_center(-1.0) + Vector3(LENS_R * 0.98, 0.003, 0.0)
	var top := _face_pt(0.0, EYE.y - 0.0015)
	var mid := Vector3(0.0, DC.y + EYE.y + 0.0015 - LENS_DROP * 0.4, maxf(top.z + 0.0035, (l.z + r.z) * 0.5))
	b.group()
	b.round_tube(K.spline([r, (r + mid) * 0.5 + Vector3(0, 0.002, 0.0), mid, (l + mid) * 0.5 + Vector3(0, 0.002, 0.0), l], 10), Vector3.FORWARD, 5,
			func(_t: float) -> float: return wire, true)
	# (no nose pads: at her size they read as two gold dots between her eyes)
	_grow(b, 0)
	_cache["specs"] = _renormal(b.commit())
	return _cache["specs"]


# ---------------- the material ----------------

static func material(two_sided: bool, palette := {}) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s;\n" % (", cull_disabled" if two_sided else "")
	return K.material("mage_head" + ("2" if two_sided else ""), head + _code(), params)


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
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 fleck_col; uniform vec3 brows_col; uniform vec3 lashes_col;
uniform vec3 lids_col; uniform vec3 lips_col; uniform vec3 blush_col; uniform vec3 gold_col; uniform vec3 star_col;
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
float seg_d(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
float sd_star(vec2 p, float r, float n, float m) {
	float an = 3.14159 / n;
	float en = 3.14159 / m;
	vec2 acs = vec2(cos(an), sin(an));
	vec2 ecs = vec2(cos(en), sin(en));
	float bn = mod(at2(p.x, p.y), 2.0 * an) - an;
	p = length(p) * vec2(cos(bn), abs(sin(bn)));
	p -= r * acs;
	p += ecs * clamp(-dot(p, ecs), 0.0, r * acs.y / ecs.y);
	return length(p) * sign(p.x);
}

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

// the lids, t -1 at the inner corner .. 1 at the outer: an almond, a gentle lift at the outer corner
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return 0.0142 * pw(k, 0.55) * (1.0 + 0.08 * t) + 0.0018 * t - 0.0004; }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return -0.0078 * pw(k, 0.85) + 0.0012 * t + 0.0003; }

// One eye: amethyst, deep violet under the lid, clear lavender below, gold flecks round the pupil like stars.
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
		vec3 white = vec3(0.97, 0.96, 0.96) * (1.0 - 0.14 * smoothstep(0.45, 1.0, abs(t)));
		white = mix(white, white * vec3(0.78, 0.74, 0.82), smoothstep(-0.007, 0.0, q.y - up));
		vec2 ic = vec2(0.0003, 0.0010);
		vec2 iq = (q - ic) / vec2(0.0118, 0.0125);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		vec3 deep = eyes_ring_col;
		vec3 clear = mix(eyes_col * 1.35, vec3(0.82, 0.72, 0.98), 0.3);
		vec3 iris = mix(clear, deep, smoothstep(-0.8, 0.85, iq.y));
		float streak = 0.5 + 0.5 * sin(ang * 29.0 + sin(ang * 5.0) * 2.0);
		iris *= 0.86 + 0.24 * streak * smoothstep(0.3, 0.8, r);
		// gold flecks: a little ring of them round the pupil, each its own size
		float fa = ang / 6.2832 * 11.0;
		float cell = floor(fa);
		float fc = fract(fa) - 0.5;
		float fr = 0.48 + 0.12 * h3(vec3(cell, side, 3.0));
		float fl = inside(length(vec2(fc * 0.32, r - fr)) - (0.05 + 0.04 * h3(vec3(cell, side, 7.0)))) * step(0.35, h3(vec3(cell, side, 5.0)));
		iris = mix(iris, mix(iris, fleck_col, 0.35), (1.0 - smoothstep(0.3, 0.58, r)) * 0.6);
		iris = mix(iris, fleck_col * 1.1, fl * 0.85);
		iris = mix(iris, eyes_ring_col * 0.55, smoothstep(0.82, 0.98, r));
		iris = mix(iris, vec3(0.03, 0.025, 0.05), 1.0 - smoothstep(0.27, 0.32, r));
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		vec2 g1 = ic + vec2(-0.0036 * side, 0.0046);
		vec2 g2 = ic + vec2(0.0034 * side, -0.0036);
		float glint = inside(length(q - g1) - 0.0025);
		glint = max(glint, inside(length(q - g2) - 0.0009) * 0.7);
		col = mix(col, vec3(1.0), glint * in_iris);
		wet = 1.0;
		cov = inside(din);
	}
	// the lash line, a little fuller toward the outer corner, four lashes flicking up there
	float lw = mix(0.0016, 0.0032, smoothstep(-0.5, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.97, W * 1.04, abs(q.x)));
	for (int k = 0; k < 4; k++) {
		float tk = 0.45 + 0.17 * float(k);
		vec2 a = vec2(tk * W, lid_up(tk) + 0.0016);
		vec2 b = a + vec2(0.0018 + 0.0012 * float(k), 0.003 - 0.0005 * float(k));
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		lash = max(lash, inside(seg_d(q, a, b) - mix(0.0007, 0.0001, hk)));
	}
	float low_line = band(q.y - lo + 0.0003, 0.0004) * smoothstep(-0.4, 0.5, t) * (1.0 - smoothstep(W * 0.92, W, abs(q.x))) * 0.55;
	float crease = band(q.y - up - 0.0056 + 0.0018 * t * t, 0.00045) * (1.0 - smoothstep(0.45, 0.9, abs(t + 0.05))) * 0.3;
	col = mix(col, lashes_col, lash);
	cov = max(cov, lash);
	col = mix(col, lashes_col * 1.4 + 0.08, low_line * (1.0 - cov));
	cov = max(cov, low_line);
	col = mix(col, skin_col * vec3(0.72, 0.6, 0.62), crease * (1.0 - cov));
	cov = max(cov, crease);
	return vec4(col, cov);
}

vec3 face(vec3 base, vec3 p, inout float rough, inout float spec, inout vec3 emit) {
	vec2 f = p.xy - DC.xy;
	float ax = abs(f.x);
	float side = f.x < 0.0 ? -1.0 : 1.0;
	vec3 c = base;
	c *= 1.0 - 0.045 * smoothstep(0.07, 0.105, ax) * smoothstep(0.02, -0.08, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	c *= 1.0 - 0.05 * smoothstep(0.075, 0.1, ax) * smoothstep(0.02, 0.06, f.y);
	c = mix(c, c * 1.06 + vec3(0.02, 0.015, 0.012), exp(-pw(f.x / 0.03, 2.0) - pw((f.y - 0.06) / 0.022, 2.0)) * 0.4);
	c = mix(c, c * 1.06 + vec3(0.02), exp(-pw(f.x / 0.005, 2.0) - pw((f.y + 0.008) / 0.02, 2.0)) * 0.35);
	c = mix(c, c * 1.06 + vec3(0.025, 0.018, 0.016), exp(-pw((ax - 0.061) / 0.018, 2.0) - pw((f.y + 0.006) / 0.009, 2.0)) * 0.5);
	c = mix(c, c * 1.04 + vec3(0.02), exp(-pw(f.x / 0.014, 2.0) - pw((f.y - CHIN_Y + 0.002) / 0.009, 2.0)) * 0.35);
	c *= 1.0 - 0.06 * exp(-pw((ax - 0.068) / 0.016, 2.0) - pw((f.y + 0.058) / 0.02, 2.0));
	// a soft rosy flush high on the cheeks, a touch across the nose
	float bl = exp(-pw((ax - 0.058) / 0.024, 2.0) - pw((f.y + 0.017) / 0.015, 2.0));
	c = mix(c, blush_col, bl * 0.3);
	c = mix(c, blush_col, exp(-pw(f.x / 0.012, 2.0) - pw((f.y - NOSE_Y - 0.002) / 0.008, 2.0)) * 0.16);
	// the nose: a soft shade under its tip, the nostrils barely there
	c *= 1.0 - 0.08 * exp(-pw(f.x / 0.008, 2.0) - pw((f.y - NOSE_Y + 0.0095) / 0.0024, 2.0));
	c = mix(c, c * vec3(0.66, 0.5, 0.48), inside(length((vec2(ax, f.y) - vec2(0.0062, NOSE_Y - 0.0062)) / vec2(0.0022, 0.0011)) - 1.0) * 0.5);
	// the lids: a wash of violet (her one bit of make-up), a fine crease under each eye
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float ly = q.y - lid_up(lt);
	float shadow = smoothstep(0.009, 0.0, ly) * step(0.0, ly) * smoothstep(1.25, 0.55, abs(q.x / EYE_W - 0.15));
	c = mix(c, lids_col, shadow * 0.5);
	float under = band(q.y - lid_lo(lt) + 0.0044 + 0.0016 * (1.0 - lt * lt), 0.0005) * smoothstep(1.0, 0.2, abs(lt - 0.15));
	c = mix(c, skin_col * vec3(0.8, 0.68, 0.68), under * 0.28);
	// brows: dark, soft, a gentle high arch (curious), drawn as fine hairs
	vec2 bq = vec2(ax - EYE.x + 0.0008, f.y - EYE.y - 0.0262);
	float bt = bq.x / 0.0262;
	float arch = 0.0052 * exp(-pw((bt - 0.18) / 0.85, 2.0)) - 0.0018 * smoothstep(0.45, 1.1, bt);
	float by = bq.y - arch;
	float bw = mix(0.0031, 0.0008, smoothstep(-0.35, 1.05, bt)) * (0.7 + 0.3 * smoothstep(-1.08, -0.55, bt));
	float ang = mix(1.2, -0.12, smoothstep(-0.95, -0.25, bt));
	vec2 hd2 = vec2(cos(ang), sin(ang));
	float across = dot(vec2(bq.x, by), vec2(-hd2.y, hd2.x));
	float alongb = dot(vec2(bq.x, by), hd2);
	float hs = across * 5600.0 + 2.2 * n3(vec3(alongb * 900.0, across * 300.0, 4.0));
	float hairs = smoothstep(0.15, 0.85, 0.5 + 0.5 * sin(hs)) * (0.55 + 0.45 * n3(vec3(alongb * 1500.0, floor(hs / 6.2832), 7.0)));
	float far_b = smoothstep(0.35, 1.2, fwidth(hs));
	hairs = mix(hairs, 0.5, far_b);
	float edge = abs(by) / bw + 0.35 * (hairs - 0.5) * (1.0 - far_b);
	float brow = (1.0 - smoothstep(0.6, 1.08, edge)) * smoothstep(-1.1, -0.7, bt + 0.15 * (hairs - 0.5)) * (1.0 - smoothstep(0.82, 1.05, bt));
	brow *= 0.65 + 0.35 * hairs;
	brow *= mix(0.72, 0.95, smoothstep(-0.9, -0.3, bt)) * mix(1.0, 0.75, smoothstep(0.5, 1.0, bt));
	c = mix(c, mix(brows_col * 1.25, brows_col * 0.85, hairs), clamp(brow, 0.0, 1.0) * 0.88);
	float wet;
	vec4 e = eye(q, side, wet);
	c = mix(c, e.rgb, e.a);
	if (e.a > 0.5 && wet > 0.5) { rough = 0.08; spec = 0.75; }
	// a tiny gold star painted at the outer corner of her left eye
	if (side > 0.0) {
		vec2 sq = vec2(ax - EYE.x - 0.0305, f.y - EYE.y + 0.0105);
		float sd = sd_star(sq, 0.0042, 5.0, 2.6);
		float st = inside(sd);
		c = mix(c, star_col, st * 0.95);
		emit += star_col * st * 0.18;
		if (st > 0.5) { rough = 0.25; spec = 0.8; }
		c = mix(c, star_col, inside(length(sq - vec2(0.0068, 0.0058)) - 0.0008) * 0.8);
	}
	// the lips: closed, a little smile, a defined bow, the lower one fuller
	float mx = f.x / MOUTH_W;
	float my = smile_y(f.x);
	float k = max(1.0 - mx * mx, 0.0);
	float bowk = 0.0011 * exp(-pw((ax - 0.0045) / 0.0035, 2.0));
	float upper = exp(-pw(mx / 0.95, 6.0)) * inside(f.y - my - 0.0034 - bowk - 0.0006 * exp(-pw(f.x / 0.006, 2.0)) + 0.0007 * exp(-pw(f.x / 0.0018, 2.0))) * step(my, f.y);
	float lower = exp(-pw(mx / 0.85, 6.0)) * inside(my - 0.0058 * pw(k, 0.6) - f.y) * step(f.y, my);
	c = mix(c, lips_col * 0.92, upper * 0.66);
	c = mix(c, lips_col * 1.04, lower * 0.62);
	c = mix(c, vec3(1.0, 0.92, 0.93), exp(-pw((f.x + 0.0025) / 0.0045, 2.0) - pw((f.y - my + 0.0028) / 0.0011, 2.0)) * 0.3 * lower);
	c = mix(c, lips_col * 0.42, band(f.y - my, 0.0004) * step(abs(mx), 1.02) * 0.75);
	vec2 cq = vec2(ax - MOUTH_W, f.y - smile_y(MOUTH_W));
	c = mix(c, lips_col * 0.5, inside(length(cq / vec2(1.0, 1.4)) - 0.001) * 0.6);
	if (lower > 0.4) { rough = 0.32; spec = 0.55; }
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.55;
	float spec = 0.4;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.2;
	float metal = 0.0;
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	NORMAL = nv;
	vec3 q = rp - DC;
	if (part < 0.5) {
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		back = skin_col * vec3(0.55, 0.22, 0.16) * 0.45;
		if (q.y > -0.175 && q.z > 0.02 && abs(q.x) < 0.135) {
			c = face(c, rp, rough, spec, emit);
		}
		if (q.y < -0.1) {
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
	} else if (part < 2.5) {
		// midnight hair: fine strands along each lock, each lock its own tone, a cool blue-violet sheen across them
		float seed = vcol.r;
		bool cap = vcol.a < 0.5;
		bool shingle = vcol.a > 0.5 && vcol.a < 0.7;
		bool fall = part > 1.5;
		vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		vec3 hc;
		float shine = 0.0;
		float top = fall ? 0.25 : smoothstep(-0.02, 0.12, q.y);
		if (cap) {
			vec3 nq = unit(q, vec3(0.0, 1.0, 0.0));
			float s = (at2(nq.x, nq.z) / 6.2832 + 0.5) * 120.0;
			float fine = 0.5 + 0.5 * sin(s * 6.2832);
			fine = mix(fine, 0.5, smoothstep(0.3, 1.0, fwidth(s)));
			hc = mix(hair_dark_col, hair_col, 0.5) * (0.9 + 0.12 * fine);
			float az = at2(abs(q.x), q.z);
			hc = mix(hc, mix(hair_dark_col, hair_col, 0.55) * 0.95, 1.0 - smoothstep(0.006, 0.022, q.y - hairline(az) - hl_jit(az)));
			float pd = abs(dot(nq, PART_N));
			float on_part = step(0.0, dot(cross(PART_A, nq), PART_N)) * step(0.0, dot(cross(nq, PART_B), PART_N));
			hc = mix(hc, hair_col * 0.88, (1.0 - smoothstep(0.01, 0.06, pd)) * on_part);
			hc = mix(hc, skin_col * vec3(0.8, 0.7, 0.68), (1.0 - smoothstep(0.002, 0.007, pd)) * on_part * 0.45);
			vec3 down = (VIEW_MATRIX * (MODEL_MATRIX * vec4(0.0, -1.0, 0.0, 0.0))).xyz;
			vec3 tdir = unit(down - nv * dot(down, nv), vec3(0.0, 1.0, 0.0));
			shine = kk(tdir, nv, vv, lv, 0.0, 60.0) * 0.3;
		} else {
			float along = UV.y;
			float expo;
			float s;
			if (shingle) {
				expo = UV2.x;
				s = UV.x * 24.0;
			} else {
				float upn = sin(UV.x * 6.2832);
				expo = fall ? mix(0.75, 1.0, smoothstep(-0.6, 0.6, upn)) : smoothstep(-0.85, 0.75, upn);
				s = UV.x * (vcol.r > 0.25 && vcol.r < 0.35 ? 160.0 : 40.0);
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
			float tone = 0.9 + 0.2 * h3(vec3(seed * 17.0, 3.0, 1.0));
			hc = mix(hair_dark_col, hair_col, 0.62 + 0.38 * expo) * tone;
			hc *= 0.88 + 0.2 * strand;
			if (!fall) { hc *= 0.84 + 0.16 * smoothstep(0.0, 0.22, along); }
			hc *= mix(0.78, 1.0, expo);
			vec3 tn = strand_dir(VERTEX, nv, along);
			shine = (kk(tn, nv, vv, lv, -0.06, 80.0) * 0.55 + kk(tn, nv, vv, lv, 0.1, 22.0) * 0.25) * (0.55 + 0.6 * strand) * expo;
		}
		hc = mix(hc, hair_light_col * 0.6, top * 0.05);
		hc += hair_light_col * shine * 0.5;
		c = hc;
		rough = 0.55;
		spec = 0.25;
		back = hair_col * 0.25;
		rim = 0.3;
	} else {
		// the spectacles' fine gold wire
		vec3 vvv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		float ndv = clamp(dot(nv, vvv), 0.0, 1.0);
		c = mix(gold_col, vec3(1.0, 0.95, 0.8), pow(1.0 - ndv, 3.0) * 0.5);
		metal = 0.85;
		rough = 0.25;
		spec = 0.6;
		emit = gold_col * 0.05;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	METALLIC = metal;
	EMISSION = pow(clamp(emit, 0.0, 4.0), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
