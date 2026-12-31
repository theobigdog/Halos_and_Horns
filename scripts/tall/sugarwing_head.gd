# The Sugarwing Seraph's head (her character is sugarwing_seraph.gd: a chef angel; Dec 13, the bakery pair with
# brimstone_saucier.gd). Dec 15: reworked as a friendly, stylized nod to the tester the skin is for (a bakery chef), from
# the picture Ted's wife sent: a round, cheerful face with a big open smile, light brown hair pulled back under the toque
# with loose strands round her face, bold rainbow cat-eye glasses and small heart earrings. A game character carrying a
# few recognisable traits, never a portrait. On the women's shared skull and face (woman_face.gd), with:
#   - her own solid (_sdf): woman_face.gd's with full cheeks, the lower face's sides a little fuller (pushed out only
#     beside the features, never the eyes, nose or mouth), its closed lips swapped for an open grin: the upper teeth
#     showing, the corners lifted, the cheeks pushed up beside them;
#   - ears (her hair is drawn back), a small white enamel heart hanging from each lobe;
#   - the hair: one smooth shell drawn back off her face to a coiled bun low at the back (the strands are the shader's),
#     and a few loose wavy locks falling round her face and behind her ears (_locks_mesh), lying over the glasses' arms;
#   - her glasses (_glasses_mesh, _lens_mesh): bold cat-eye frames in a rainbow across her face (red at her right temple
#     through to violet at her left), the outer top corners swept up into wings, pads on her nose, the temples back over
#     her hair to the tops of her ears and tucked down behind them;
#   - her crown (the toque with its floating halo) is sugarwing_seraph.gd's.
#
#   add(sk, role, palette)  face, ears, neck, hair, locks, earrings, glasses (palette overrides PALETTE keys)
#   hull()                  head and hair points above y 1.97 in head-bone space (crowns fit to it)
#   NECK                    the neck table (the same as tall_figure.gd's: her torso is fitted round it)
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
	"skin": "#efc6a6",
	"hair": "#d2b996", "hair_dark": "#7e6a52", "hair_light": "#f2e6cc", "hair_gold": "#dcc8a2",
	"eyes": "#6a4528", "eyes_ring": "#2a160a", "amber": "#b98a48",
	"brows": "#6e4a2a", "lashes": "#24140a", "lids": "#c88a78",
	"lips": "#d76a68", "lips_dark": "#983c3e", "blush": "#f2968a",
	"teeth": "#fbf7f0", "mouth": "#5e1c24", "tongue": "#e07a80",
	"heart": "#f8f5f2", "silver": "#cfd3d8",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0      # COLOR.a 1 the head (grown), 0.9 an ear (grown), 0.5 the neck (model space)
const P_HAIR := 1.0      # the shell over her head, the bun, the loose locks (design space, grown)
const P_FRAME := 4.0     # the glasses (COLOR.a 1 the rims and bridge, 0.6 the temples and nose pads)
const P_HEART := 5.0     # the earrings (COLOR.a 1 the hearts, 0.5 the wires)

const EYE := WF.EYE      # an eye's middle from DC (x out from the nose)
const EYE_W := 0.0258    # an eye's half width (large)
const PART_X := 0.036    # her soft side parting, on her left
const NOSE_Y := WF.NOSE_Y
# The grin: the mouth's middle line (MOUTH_Y) with the opening above and below it, its corners meeting CORNER_Y high
# (lifted in the smile) at MOUTH_W out.
const MOUTH_Y := WF.MOUTH_Y
const MOUTH_W := 0.0262
const CORNER_Y := MOUTH_Y + 0.007
const CHIN_Y := WF.CHIN_Y
const EAR := Vector3(0.0, -0.01, -0.024)   # an ear's middle from DC (x found on her skin, +her left): y and z

# The hairline: its height (from DC) by the SIGNED angle round the head (0 the front, + her left, - her right, +-PI the
# back), one smooth curve through every row (K.curve, the same sum in the shader's `hairline`). Highest just by her
# parting on her left; down the temples to a short point in front of each ear, up over the ear (her hair is drawn back,
# so the ears show) and down behind it to the nape. A row past each end of +-PI keeps the curve smooth across the back.
const HAIRLINE := [[-4.08, -0.086], [-3.1416, -0.092], [-2.7, -0.088], [-2.35, -0.072], [-2.12, -0.035], [-2.0, 0.012],
		[-1.85, 0.03], [-1.6, 0.01], [-1.4, -0.013], [-1.2, -0.004], [-0.95, 0.02], [-0.7, 0.05], [-0.4, 0.072], [-0.2, 0.085],
		[0.0, 0.094], [0.3, 0.096], [0.55, 0.082], [0.75, 0.058], [0.95, 0.025], [1.2, -0.004], [1.4, -0.013], [1.6, 0.01],
		[1.85, 0.03], [2.0, 0.012], [2.12, -0.035], [2.35, -0.072], [2.7, -0.088], [3.1416, -0.092], [4.08, -0.086]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var _r := role
	var one := material(false, palette)
	# (the lower face casts no shadow on the neck and the chest under it: woman_face.gd put_skin)
	WF.put_skin(sk, "SugarHead_Skin", _skin_mesh(), one)
	K.put(sk, "SugarHead_Neck", _neck_mesh(), material(false, palette, true))
	K.put(sk, "SugarHead_Hair", _hair_mesh(), one)
	K.put(sk, "SugarHead_Bun", _bun_mesh(), one)
	K.put(sk, "SugarHead_Locks", _locks_mesh(), material(true, palette))
	K.put(sk, "SugarHead_Glasses", _glasses_mesh(), one)
	var lens := K.put(sk, "SugarHead_Lenses", _lens_mesh(), lens_material())
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for m in [_skin_mesh(), _neck_mesh(), _hair_mesh(), _bun_mesh()]:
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


# ---- the grin (the same curves are in SHADER). The opening runs between mouth_top (the upper lip's lower edge) and
# mouth_bot (the lower lip's upper edge), meeting at the corners CORNER_Y high: a wide, open smile, its lower edge a deep
# curve, its upper one flatter (the top teeth show under it).
static func _m(x: float) -> float:
	return clampf(x / MOUTH_W, -1.0, 1.0)


static func mouth_top(x: float) -> float:
	var m := _m(x)
	return MOUTH_Y + 0.0026 + 0.0044 * m * m


static func mouth_bot(x: float) -> float:
	var m := _m(x)
	return MOUTH_Y - 0.0092 + 0.0162 * m * m


# The upper lip's top (its border with the skin: a soft cupid's bow, stretched thin by the smile) and the lower lip's
# bottom (fuller).
static func lip_top(x: float) -> float:
	var m := _m(x)
	var ax := absf(x)
	var bw := 0.0030 + 0.0009 * exp(-pow((ax - 0.0052) / 0.0034, 2.0)) - 0.0005 * exp(-pow(x / 0.0019, 2.0))
	return mouth_top(x) + bw * pow(maxf(1.0 - m * m, 0.0), 0.5)


static func lip_bot(x: float) -> float:
	var m := _m(x)
	return mouth_bot(x) - 0.0049 * pow(maxf(1.0 - m * m, 0.0), 0.6)


# ---- the skull and face: woman_face.gd's, rounder, its closed lips swapped for her grin ----

# (full round cheeks, a small nose; the lips' width hers, no smile term: her own mouth replaces them)
const FACE := {"mouth_w": MOUTH_W, "smile": 0.0, "eye_w": EYE_W, "cheeks": 1.0, "nose": 0.78, "chin": 0.0}
static var _fo: Dictionary = WF.opts(FACE)
static var _tab := PackedFloat32Array()


# How far the lower face's sides are pushed out at height y (design units): from the cheekbones down the jaw, fading
# out above (the eyes and temples untouched) and under the jaw.
static func _widen(y: float) -> float:
	return 0.0085 * smoothstep(0.012, -0.03, y) * smoothstep(-0.142, -0.1, y)


# (Dec 15, second pass: still slim beside the picture) the lower face scaled out in x as well, from just under the
# cheekbones down through the jaw (a share of x), on the face's front only, easing off before the jaw's underside (a wider
# underside showed past the neck from the side).
static func _scale_x(y: float) -> float:
	return 0.075 * smoothstep(-0.004, -0.04, y) * (1.0 - smoothstep(-0.085, -0.125, y))


# The head as a solid (> 0 inside, q from DC): woman_face.gd's, its sides pushed out by _widen only past 3.4 cm from her
# middle (so the eyes, nose and mouth keep their places and the shader's painting stays on them), its lips taken off
# again and her grin put on in the same place and the same way (a push on the field over the face's front).
static func _sdf(q: Vector3) -> float:
	var ax := absf(q.x)
	var wq := Vector3(signf(q.x) * (ax / (1.0 + _scale_x(q.y) * smoothstep(-0.01, 0.05, q.z)) - _widen(q.y) * smoothstep(0.03, 0.068, ax)), q.y, q.z)
	var f := WF.sdf(wq, _fo)
	if q.z > 0.09 and q.y < -0.035 and q.y >= -0.13 and q.y <= 0.08:
		var w := smoothstep(0.09, 0.11, q.z)
		if absf(wq.x) < 0.045:
			f -= WF._mouth(wq, _fo) * w
		if ax < 0.06:
			f += _mouth(q) * w
	return f


# Her grin as a push outward (design units) by x, y on the face's front: the lips round the open smile, the opening a
# hollow behind them, the corners tucked in, the cheeks pushed up and out beside them, the fold under the lower lip.
static func _mouth(q: Vector3) -> float:
	var x := q.x
	var y := q.y
	var ax := absf(x)
	var z := 0.0
	# the philtrum: two soft ridges from under the nose to the bow's peaks
	var ph := smoothstep(NOSE_Y - 0.009, NOSE_Y - 0.013, y) * smoothstep(lip_top(0.0) - 0.001, lip_top(0.0) + 0.004, y)
	z += 0.0008 * exp(-pow((ax - 0.0038) / 0.0017, 2.0)) * ph - 0.0005 * exp(-pow(x / 0.002, 2.0)) * ph
	var m := clampf(x / MOUTH_W, -1.3, 1.3)
	var yt := mouth_top(x)
	var yu := lip_top(x)
	var hu := maxf((yu - yt) * 0.5, 0.0006)
	z += 0.0030 * exp(-pow((y - yt - hu) / (hu + 0.0014), 2.0)) * exp(-pow(m / 1.02, 8.0))
	var yb := mouth_bot(x)
	var yl := lip_bot(x)
	var hl := maxf((yb - yl) * 0.5, 0.0006)
	z += 0.0031 * exp(-pow((y - yb + hl) / (hl + 0.0014), 2.0)) * exp(-pow(m / 0.96, 8.0))
	var od := maxf(y - yt, yb - y)
	z -= 0.0052 * (1.0 - smoothstep(-0.0035, 0.0012, od)) * exp(-pow(m / 0.98, 8.0))
	# (the corners tuck in and up; the cheeks round up and out beside them)
	z -= 0.0016 * g2(ax - MOUTH_W - 0.0008, y - CORNER_Y, 0.0038, 0.0045)
	z += 0.0026 * g2(ax - MOUTH_W - 0.0075, y - CORNER_Y - 0.008, 0.0095, 0.0095)
	# (the soft fold under the lower lip)
	z -= 0.0018 * g2(x, y - lip_bot(0.0) + 0.0048, 0.014, 0.0032)
	return z


# The skin the way `d` points from DC: the outermost crossing of _sdf (woman_face.gd's surface(), on her solid).
static func _head_r(d: Vector3) -> Vector3:
	var dir := d.normalized()
	var t := 0.2
	var f := _sdf(dir * t)
	var out_t := t
	var n := 0
	while f < 0.0 and n < 80:
		out_t = t
		t -= maxf(-f * 0.8, 0.0012)
		if t < 0.02:
			return dir * 0.02
		f = _sdf(dir * t)
		n += 1
	var lo := t
	var hi := out_t
	for i in 14:
		var mid := (lo + hi) * 0.5
		if _sdf(dir * mid) >= 0.0:
			lo = mid
		else:
			hi = mid
	return dir * ((lo + hi) * 0.5)


# The same from a 1-degree table (filled as it is asked for), bilinear: what the hair is built on (woman_face.gd's
# surface_fast() on her solid).
static func _head_fast(d: Vector3) -> Vector3:
	if _tab.is_empty():
		_tab.resize(181 * 361)
		_tab.fill(-1.0)
	var dir := d.normalized()
	var el := rad_to_deg(asin(clampf(dir.y, -1.0, 1.0))) + 90.0
	var az := rad_to_deg(atan2(dir.x, dir.z)) + 180.0
	var i0 := clampi(int(floorf(el)), 0, 179)
	var j0 := clampi(int(floorf(az)), 0, 359)
	var fe := clampf(el - i0, 0.0, 1.0)
	var fa := clampf(az - j0, 0.0, 1.0)
	var r := [0.0, 0.0, 0.0, 0.0]
	for k in 4:
		var i := i0 + (k >> 1)
		var j := j0 + (k & 1)
		var idx := i * 361 + j
		if _tab[idx] < 0.0:
			var e := deg_to_rad(i - 90.0)
			var a := deg_to_rad(j - 180.0)
			_tab[idx] = _head_r(Vector3(cos(e) * sin(a), sin(e), cos(e) * cos(a))).length()
		r[k] = _tab[idx]
	return dir * lerpf(lerpf(r[0], r[1], fa), lerpf(r[2], r[3], fa), fe)


# The skin as one grid (woman_face.gd's shell(): rows packed between the chin and the brows, columns packed toward the
# front), on her solid.
static func _shell(b, lat: int, lon: int, c: Vector3) -> void:
	var rows := []
	var dens := func(th: float) -> float:
		return 1.0 + 1.2 * smoothstep(0.3, 0.42, th) * smoothstep(0.85, 0.7, th) + 1.6 * smoothstep(0.3, 0.55, th) * smoothstep(2.2, 1.9, th) + 2.2 * smoothstep(0.75, 0.95, th) * smoothstep(1.85, 1.65, th)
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
			var ph := PI * signf(u) * pow(absf(u), 1.7)
			row.append(c + _head_r(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))))
		rows.append(row)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - c, true)


# The skin's x (from DC, her left) at height y and depth z: where a ray in from her side meets it.
static func _side_x(y: float, z: float) -> float:
	var lo := 0.0
	var hi := 0.2
	for i in 30:
		var mid := (lo + hi) * 0.5
		if _sdf(Vector3(mid, y, z)) >= 0.0:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


# The face's surface at (x, y) from DC (its front, z from DC), by walking the direction until it lands there.
static func _face_z(x: float, y: float) -> float:
	var d := Vector3(x / DR.x, y / (DR.y * 0.9), 0.8)
	d.z = sqrt(maxf(1.0 - d.x * d.x - d.y * d.y, 0.05))
	d = d.normalized()
	var p := _head_r(d)
	for k in 14:
		d += Vector3((x - p.x) / DR.x, (y - p.y) / (DR.y * 0.9), 0.0)
		d.z = sqrt(maxf(1.0 - d.x * d.x - d.y * d.y, 0.05))
		d = d.normalized()
		p = _head_r(d)
	return p.z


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


# The hair's surface: drawn back sleek off her face and over her ears to the bun (a little fuller over the crown, where
# the toque sits, and where it gathers toward the bun); a soft groove at the parting.
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_fast(d)
	var line := _hairline(p)
	var m := smoothstep(line - 0.008, line + 0.008, p.y + 0.0081)
	var vol := 0.0055 + 0.005 * smoothstep(-0.3, 0.9, d.y)
	vol += 0.004 * smoothstep(0.35, 0.95, d.y) * smoothstep(-0.6, 0.2, d.z)
	vol += 0.005 * smoothstep(0.55, 0.95, d.dot(BUN_DIR.normalized()))
	vol -= 0.0035 * _on_part(d)
	# (over the forehead the hair grows from a fine edge; over the temples and round the ears it lies with a soft rolled
	# edge of its own, standing out past the cheekbones)
	var az := absf(atan2(d.x, d.z))
	var side := smoothstep(0.7, 1.05, az) * smoothstep(2.3, 1.95, az)
	vol *= lerpf(lerpf(0.15, 0.6, side), 1.0, smoothstep(line, line + 0.025, p.y))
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


# The outermost of her skin and her hair the way q points, `lift` out from it (design space).
static func _over(q: Vector3, lift: float) -> Vector3:
	var d := q.normalized()
	var a := _head_fast(d)
	var c := _cap_r(d)
	return DC + (a if a.length() > c.length() else c) + d * lift


# The same at a signed angle round the head and a height (from DC): the direction that lands at that height.
static func _at(az: float, y: float, lift: float) -> Vector3:
	var lo := -1.4
	var hi := 1.4
	for k in 26:
		var mid := (lo + hi) * 0.5
		var p := _over(Vector3(sin(az) * cos(mid), sin(mid), cos(az) * cos(mid)), 0.0)
		if p.y - DC.y < y:
			lo = mid
		else:
			hi = mid
	var e := (lo + hi) * 0.5
	return _over(Vector3(sin(az) * cos(e), sin(e), cos(az) * cos(e)), lift)


static func _slerp(a: Vector3, b: Vector3, t: float) -> Vector3:
	var an := a.normalized()
	var bn := b.normalized()
	var th := acos(clampf(an.dot(bn), -1.0, 1.0))
	if th < 1e-4:
		return an.lerp(bn, t).normalized()
	return (an * sin((1.0 - t) * th) + bn * sin(t * th)) / sin(th)


# ---------------- the head: skin, ears and neck ----------------

static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_SKIN)
	_shell(b, 52, 56, DC)
	b.paint(Color(1, 1, 1, 0.9), P_SKIN)
	for s: float in [-1.0, 1.0]:
		b.group()
		_ear(b, s)
	_grow(b, 0)
	_cache["skin"] = _renormal(b.commit())
	return _cache["skin"]


# An ear's frame (design space): [middle, out, up, forward].
static func _ear_frame(s: float) -> Array:
	var x := _side_x(EAR.y, EAR.z)
	var c := DC + Vector3((x + 0.005) * s, EAR.y, EAR.z)
	var out := Vector3(s, -0.1, 0.32).normalized()
	var up := Vector3(0.0, 1.0, -0.22).normalized()
	up = (up - out * up.dot(out)).normalized()
	var fwd := out.cross(up) * s
	return [c, out, up, fwd]


# An ear (they show: her hair is drawn back): turned out and a little forward, the top leaning back; a rolled rim, a soft
# bowl inside it, a round lobe. Its inner half is buried in the head.
static func _ear(b, s: float) -> void:
	var fr := _ear_frame(s)
	var c: Vector3 = fr[0]
	var out: Vector3 = fr[1]
	var up: Vector3 = fr[2]
	var fwd: Vector3 = fr[3]
	b.blob(c, 10, 14, func(d: Vector3) -> Vector3:
		var u := d.x * s          # out
		var v := d.y              # up
		var w := d.z              # forward
		var lobe := lerpf(0.72, 1.0, smoothstep(-0.9, 0.1, v))
		var rr := v * v + w * w
		var bowl := 0.0048 * maxf(0.0, 1.0 - rr / 0.5) if u > 0.0 else 0.0
		var rim := 0.0011 * exp(-pow((rr - 0.75) / 0.12, 2.0)) if u > 0.0 else 0.0
		return out * (u * 0.0102 - bowl + rim + 0.0025) + up * (v * 0.0255) + fwd * (w * 0.0158 * lobe))


# The neck: its own mesh, drawn with the head's shader but taking no shadows (woman_face.gd's: tucked under the body's
# skin in one clean line, no choker to hide the join).
static func _neck_mesh() -> ArrayMesh:
	return WF.neck_mesh(NECK, P_SKIN, _renormal, 36)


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
	# (one smooth surface over her head: the strands are the shader's, flowing out from the parting)
	_cap(b, 18, 96)
	_grow(b, 0)
	_cache["hair"] = _renormal(b.commit())
	return _cache["hair"]


# The parting's line, f 0 (at the front hairline) .. 1 (back over the crown), as a direction from DC.
static func _part_dir(f: float) -> Vector3:
	var a := Vector3(PART_X / DR.x, 0.5, 0.86).normalized()
	var c := Vector3(0.4, 0.9, -0.16).normalized()
	return _slerp(a, c, f)


# ---------------- the bun (design space, grown; on the head bone) ----------------

const BUN_DIR := Vector3(0.0, -0.3, -1.0)    # where it sits from DC: low on the back of her head
const BUN_R := 0.031                         # the coil's outer radius (to the rope's middle)
const BUN_TURNS := 2.4


# Its frame: [centre on the hair, axis out from her head, across, up across].
static func _bun_frame() -> Array:
	var ax := BUN_DIR.normalized()
	var c := _over(ax, 0.0) - ax * 0.004
	var ux := (Vector3.RIGHT - ax * ax.x).normalized()
	var uy := ax.cross(ux).normalized()
	return [c, ax, ux, uy]


static func _bun_mesh() -> ArrayMesh:
	if _cache.has("bun"):
		return _cache["bun"]
	var fr := _bun_frame()
	var c: Vector3 = fr[0]
	var ax: Vector3 = fr[1]
	var ux: Vector3 = fr[2]
	var uy: Vector3 = fr[3]
	var b := K.Bag.new()
	b.use(K.HEAD)
	# the soft core under the coil (fills between the turns; its top sunk under the coil's middle)
	b.paint(Color(0.62, 0, 0, 1.0), P_HAIR)
	b.group()
	b.blob(c, 10, 18, func(d: Vector3) -> Vector3:
		return ux * d.x * 0.036 + uy * d.z * 0.036 + ax * (d.y * 0.016 + 0.008))
	# the coil: one rope of hair wound in from the outside, rising toward the middle into a soft dome
	var pts := []
	var n := 64
	for i in n + 1:
		var s := float(i) / n
		var ph := s * BUN_TURNS * TAU + 0.6
		var r := lerpf(BUN_R, 0.004, pow(s, 0.85))
		var h := 0.007 + 0.019 * sin(minf(s * 1.15, 1.0) * PI * 0.5)
		pts.append(c + (ux * cos(ph) + uy * sin(ph)) * r + ax * h)
	var cnt := pts.size()
	b.paint(Color(0.37, 0, 0, 1.0), P_HAIR)
	b.group()
	b.sweep(pts, ax, 8, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var w := lerpf(0.0165, 0.0085, t) * (0.35 + 0.65 * smoothstep(0.0, 0.06, t)) * (1.0 - 0.6 * smoothstep(0.9, 1.0, t))
		var hh := w * 0.82
		var an := TAU * j / 8.0
		return Vector2(cos(an) * w, sin(an) * hh))
	# the root of the rope: gathered up out of the hair over her head into the coil's outer end
	var p0: Vector3 = pts[0]
	var g0 := _over((p0 - DC).normalized() + Vector3(0, 0.25, 0), -0.002)
	var gpts := K.spline([g0, g0.lerp(p0, 0.5) + ax * 0.004, p0], 10)
	b.paint(Color(0.81, 0, 0, 1.0), P_HAIR)
	b.group()
	var gc := gpts.size()
	b.sweep(gpts, ax, 10, func(i: int, j: int) -> Vector2:
		var t := float(i) / (gc - 1)
		var w := lerpf(0.022, 0.0165, t) * (0.4 + 0.6 * smoothstep(0.0, 0.3, t))
		var an := TAU * j / 10.0
		return Vector2(cos(an) * w, sin(an) * w * lerpf(0.45, 0.82, t)))
	_grow(b, 0)
	_cache["bun"] = _renormal(b.commit())
	return _cache["bun"]


# ---------------- the loose locks and the earrings (design space, grown) ----------------

# Each lock: [angle round the head at its root (her left; mirrored for her right), its root's height, its end's height,
# how far the angle drifts by its end, width at the root, its end's lift off her, waves, seed]. In front of the ear a
# long wavy lock to the jaw and a shorter wisp by the temple; one behind each ear.
const LOCKS := [
	[1.3, 0.046, -0.088, 0.06, 0.0105, 0.005, 2.0, 0.15],
	[1.06, 0.052, -0.028, 0.09, 0.0082, 0.0035, 1.5, 0.55],
	[2.16, 0.012, -0.094, 0.05, 0.011, 0.006, 1.8, 0.75],
]


static func _locks_mesh() -> ArrayMesh:
	if _cache.has("locks"):
		return _cache["locks"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	for s: float in [-1.0, 1.0]:
		for li in LOCKS.size():
			var L: Array = LOCKS[li]
			# (her left's front lock a little longer than her right's)
			var y1: float = float(L[2]) - (0.008 if s > 0.0 and li == 0 else 0.0)
			var ctrl := []
			var n := 9
			for k in n + 1:
				var t := float(k) / n
				var az := (float(L[0]) + float(L[3]) * t + 0.03 * sin(t * PI * float(L[6]) + float(L[7]) * 9.0) * t) * s
				var y := lerpf(float(L[1]), y1, t)
				var lift := lerpf(0.0018, float(L[5]), smoothstep(0.0, 1.0, t)) + 0.0016 * sin(t * PI * 2.6 + float(L[7]) * 5.0) * smoothstep(0.15, 0.5, t)
				ctrl.append(_at(az, y, lift))
			var path := K.spline(ctrl, 20)
			path = _clear_arm(path, s, float(L[4]) * 0.3 + 0.0016)
			b.paint(Color(float(L[7]), 1, 0, 1.0), P_HAIR)    # (COLOR.g 1: a loose lock, lighter toward its end)
			b.group()
			var cnt := path.size()
			var root_out := ((path[0] as Vector3) - DC).normalized()
			var w0: float = L[4]
			b.sweep(path, root_out, 6, func(i: int, j: int) -> Vector2:
				var t := float(i) / (cnt - 1)
				var w := w0 * (0.55 + 0.45 * smoothstep(0.0, 0.15, t)) * (1.0 - 0.82 * pow(t, 1.2))
				# (a gentle twist along it, so it curls rather than lying as a flat strip)
				var tw := 0.55 * sin(t * PI * 2.2 + w0 * 400.0) * smoothstep(0.1, 0.5, t)
				var an := TAU * j / 6.0
				return Vector2(cos(an) * w, sin(an) * w * 0.4).rotated(tw))
		_earring(b, s)
	_grow(b, 0)
	_cache["locks"] = _renormal(b.commit())
	return _cache["locks"]


# A lock's path lifted outward (from DC) wherever it would cross one of the glasses' temples, so the hair lies over the
# arm (`clr` how far its middle must stay out past the arm's middle there), then eased so the lift has no kink.
static func _clear_arm(path: Array, s: float, clr: float) -> Array:
	var arm: Array = _arm_path(s)
	var lifted := []
	for p: Vector3 in path:
		var need := 0.0
		var r := (p - DC).length()
		for a: Vector3 in arm:
			var ra := (a - DC).length()
			# (the lock's point, carried out to the arm's radius, against the arm: how close they come across the head)
			var across := ((p - DC).normalized() * ra + DC).distance_to(a)
			var want := ra + ARM_R + clr
			if across < 0.0095:
				need = maxf(need, (want - r) * (1.0 - smoothstep(0.006, 0.0095, across)))
		lifted.append(maxf(need, 0.0))
	# (eased along the lock: a soft rise and fall over the arm)
	for pass_i in 3:
		var src := lifted.duplicate()
		for i in range(1, lifted.size() - 1):
			lifted[i] = maxf(src[i], 0.25 * float(src[i - 1]) + 0.5 * float(src[i]) + 0.25 * float(src[i + 1]))
	var out := []
	for i in path.size():
		var p: Vector3 = path[i]
		out.append(p + (p - DC).normalized() * float(lifted[i]))
	return out


# A small white enamel heart hanging on a fine silver wire from each lobe, facing out and a little forward.
static func _earring(b, s: float) -> void:
	var fr := _ear_frame(s)
	var c: Vector3 = fr[0]
	var out: Vector3 = fr[1]
	var up: Vector3 = fr[2]
	var fwd: Vector3 = fr[3]
	var lobe := c + up * -0.0205 + out * 0.0012 + fwd * 0.003
	var nrm := Vector3(s * 0.62, 0.0, 0.78).normalized()
	var across := Vector3.UP.cross(nrm).normalized()
	var hc := lobe + Vector3(0, -0.0125, 0) + nrm * 0.0015 + Vector3(0.0015 * s, 0, 0)
	b.paint(Color(1, 1, 1, 0.5), P_HEART)
	b.group()
	var wire := K.spline([lobe - out * 0.002, lobe + out * 0.0018 + Vector3(0, -0.002, 0), hc + Vector3(0, 0.0052, 0)], 8)
	b.round_tube(wire, nrm, 5, func(_t: float) -> float: return 0.00045, true)
	b.paint(Color(1, 1, 1, 1), P_HEART)
	b.group()
	var tab := _heart_table()
	b.blob(hc, 6, 16, func(d: Vector3) -> Vector3:
		var a := atan2(d.x, d.y)
		var f := fposmod(a / TAU, 1.0) * tab.size()
		var i := int(f) % tab.size()
		var r := lerpf(tab[i], tab[(i + 1) % tab.size()], f - floorf(f))
		var sc := 0.0004
		return across * d.x * r * sc + Vector3.UP * d.y * r * sc + nrm * d.z * 0.0021)


# A heart's outline as its radius by angle (from straight up, clockwise) about its middle (the classic heart curve,
# 34 units tall).
static func _heart_table() -> PackedFloat32Array:
	if _cache.has("heart"):
		return _cache["heart"]
	var n := 72
	var out := PackedFloat32Array()
	out.resize(n)
	var mid := Vector2(0.0, -2.5)
	for k in 2000:
		var t := TAU * k / 2000.0
		var p := Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) - mid
		var a := atan2(p.x, p.y)
		var i := int(roundf(fposmod(a / TAU, 1.0) * n)) % n
		out[i] = maxf(out[i], p.length())
	for i in n:
		if out[i] <= 0.0:
			out[i] = 0.5 * (out[(i + n - 1) % n] + out[(i + 1) % n])
	_cache["heart"] = out
	return out


# ---------------- her glasses (design space, grown) ----------------
# Bold cat-eye frames: a softened oval under the brows whose top runs up and out to a swept-up outer corner, broad
# along the top and at that corner, slimmer under the eyes; glossy acetate in a rainbow across her face. Clear lenses
# with a soft sheen so her eyes still read. A saddle bridge rests on the bridge of her nose (moulded acetate: no pads);
# the temples run back over her hair at the temples to the tops of her ears and tuck down behind them (her loose locks
# lie over them).

const GL_C := Vector2(0.0405, 0.002)    # a lens's middle (from DC; x her left)
const GL_A := 0.0245                     # its half width
const GL_B := 0.0152                     # its half height
const GL_K := 2.6                        # the frames' curve back toward the temples
const ARM_R := 0.0016                    # a temple's half thickness (its middle line is _arm_path)


# A lens's rim, t 0..1 round it from its outer side, up over the top: Vector2 in the face plane from DC. A rounded
# superellipse whose upper outer quarter is lifted and drawn out: the top edge rises toward the temple into the
# cat-eye's corner.
static func _gl_rim(s: float, t: float) -> Vector2:
	var th := TAU * t
	var c := absf(cos(th))
	var sn := absf(sin(th))
	var e := 1.0 / pow(pow(c / GL_A, 2.4) + pow(sn / GL_B, 2.4), 1.0 / 2.4)
	var u := cos(th) * e
	var v := sin(th) * e
	var ou := smoothstep(-0.35, 1.0, u / GL_A)
	var tv := smoothstep(-0.25, 1.0, v / GL_B)
	v += GL_B * 0.95 * ou * tv * ou
	u += GL_A * 0.22 * tv * ou * ou
	# (the inner lower corner eased off her nose)
	u += GL_A * 0.1 * smoothstep(0.2, -1.0, u / GL_A) * smoothstep(0.3, -1.0, v / GL_B)
	return Vector2((GL_C.x + u) * s, GL_C.y + v)


# The frames' surface: z (from DC) at x across the face; fitted so the rims clear her brows, lashes, cheeks and nose.
static func _gl_z(x: float) -> float:
	if not _cache.has("gl_z0"):
		var z0 := -INF
		for s: float in [-1.0, 1.0]:
			for i in 36:
				var p := _gl_rim(s, float(i) / 36.0)
				z0 = maxf(z0, _face_z(p.x, p.y) + 0.0075 + GL_K * p.x * p.x)
				for k in [0.35, 0.7]:
					var q := Vector2(GL_C.x * s, GL_C.y).lerp(p, k)
					z0 = maxf(z0, _face_z(q.x, q.y) + 0.009 + GL_K * q.x * q.x)
		_cache["gl_z0"] = z0
	return float(_cache["gl_z0"]) - GL_K * x * x


static func _gl3(s: float, t: float, dz := 0.0) -> Vector3:
	var p := _gl_rim(s, t)
	return DC + Vector3(p.x, p.y, _gl_z(p.x) + dz)


static func _gl_n(p: Vector3) -> Vector3:
	return Vector3(2.0 * GL_K * (p.x - DC.x), 0.0, 1.0).normalized()


# A temple's middle line (design space): from the hinge back over the side of her head to just over the top of her
# ear, then down behind it, tucked against her head.
static func _arm_path(s: float) -> Array:
	var key := "arm_%d" % int(s)
	if _cache.has(key):
		return _cache[key]
	var h0 := _gl3(s, 0.06)
	var hinge := h0 + Vector3(0.0045 * s, 0.0, -0.0045)
	var fr := _ear_frame(s)
	var ec: Vector3 = fr[0]
	var up: Vector3 = fr[2]
	var fwd: Vector3 = fr[3]
	# (over the top of the ear, where it joins her head)
	var top := ec + up * 0.027 + fwd * 0.002
	var top_d := (top - DC).normalized()
	var hinge_d := (hinge - DC).normalized()
	var pts := [h0 + Vector3(0.001 * s, 0.0, -0.001), hinge]
	for k in 4:
		var t := (k + 1) / 5.0
		var d := _slerp(hinge_d, top_d, t)
		pts.append(_over(d, lerpf(0.0032, 0.0019, t) + ARM_R * 0.5))
	pts.append(_over(top_d, 0.0016 + ARM_R * 0.5))
	pts.append(_over(ec + up * 0.012 - fwd * 0.0195 - DC, 0.0013 + ARM_R * 0.5))
	pts.append(_over(ec - up * 0.006 - fwd * 0.021 - DC, 0.0012 + ARM_R * 0.5))
	var path := K.spline(pts, 26)
	_cache[key] = path
	return path


static func _glasses_mesh() -> ArrayMesh:
	if _cache.has("glasses"):
		return _cache["glasses"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var nseg := 48
	for s: float in [-1.0, 1.0]:
		var cen := DC + Vector3(GL_C.x * s, GL_C.y, _gl_z(GL_C.x * s))
		# the rim: a flattened tube round the lens, broad along the top and out at the swept-up corner, slimmer under the
		# eye; its inner edge on the rim line, the tube standing outward from it
		b.group()
		b.paint(Color(1, 1, 1, 1), P_FRAME)
		var rings := []
		for i in nseg:
			var t := float(i) / nseg
			var p := _gl3(s, t)
			var tg := (_gl3(s, t + 0.004) - _gl3(s, t - 0.004)).normalized()
			var nz := _gl_n(p)
			var nr := p - cen
			nr = (nr - tg * nr.dot(tg) - nz * nr.dot(nz)).normalized()
			var th := TAU * t
			var top := smoothstep(-0.3, 0.8, sin(th))
			var corner := smoothstep(0.05, 0.75, cos(th)) * smoothstep(0.05, 0.75, sin(th))
			var wr := 0.0021 + 0.0011 * top + 0.0016 * corner
			var dz := 0.0022 + 0.0005 * top
			var ring := []
			for j in 8:
				var an := TAU * j / 8.0
				ring.append(p + nr * (cos(an) + 0.55) * wr + nz * sin(an) * dz)
			rings.append(ring)
		rings.append(rings[0])
		b.tube(rings, false)
		# the temple: from the hinge back over her hair to her ear, flat and deep at the front, slimmer behind
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_FRAME)
		var path := _arm_path(s)
		var pc := path.size()
		b.sweep(path, Vector3.UP, 6, func(i: int, j: int) -> Vector2:
			var t := float(i) / (pc - 1)
			var an := TAU * j / 6.0
			var hgt := lerpf(0.0042, 0.0022, smoothstep(0.0, 0.3, t))
			return Vector2(cos(an) * ARM_R * 0.8, sin(an) * hgt), true)
	# the bridge: a bold saddle from one rim's inner side to the other's, dipping back to rest on the bridge of her nose
	b.group()
	b.paint(Color(1, 1, 1, 1), P_FRAME)
	var bl := _gl3(-1.0, 0.43)
	var br := _gl3(1.0, 0.43)
	var my := maxf(bl.y, br.y) - DC.y - 0.001
	var mid := DC + Vector3(0.0, my, _face_z(0.0, my) + 0.0034)
	var bpath := K.spline([bl, bl.lerp(mid, 0.5) + Vector3(0, 0.0006, 0.001), mid, br.lerp(mid, 0.5) + Vector3(0, 0.0006, 0.001), br], 12)
	var bc := bpath.size()
	b.sweep(bpath, Vector3.UP, 8, func(i: int, j: int) -> Vector2:
		var t := float(i) / (bc - 1)
		var an := TAU * j / 8.0
		var w := lerpf(0.0032, 0.0024, sin(t * PI))
		return Vector2(cos(an) * 0.0021, sin(an) * w), true)
	_grow(b, 0)
	_cache["glasses"] = b.commit()
	return _cache["glasses"]


# The lenses: clear, a soft sheen across them (their own see-through material).
static func _lens_mesh() -> ArrayMesh:
	if _cache.has("lens"):
		return _cache["lens"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), 0.0)
	for s: float in [-1.0, 1.0]:
		b.group()
		var c := DC + Vector3(GL_C.x * s, GL_C.y, _gl_z(GL_C.x * s) + 0.0004)
		var ci := b.add(c, Vector2(c.x - DC.x, c.y - DC.y))
		var n := 48
		var ids := []
		for i in n:
			var p := _gl3(s, float(i) / n, -0.0002)
			ids.append(b.add(p, Vector2(p.x - DC.x, p.y - DC.y)))
		for i in n:
			b.tri(ci, ids[i], ids[(i + 1) % n], Vector3.BACK)
	_grow(b, 0)
	_cache["lens"] = b.commit()
	return _cache["lens"]


static func lens_material() -> ShaderMaterial:
	return K.material("sugarwing_lens", LENS_SHADER, {})


const LENS_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;
void fragment() {
	vec3 n = normalize(NORMAL);
	float fres = pow(1.0 - clamp(abs(dot(n, normalize(VIEW))), 0.0, 1.0), 3.0);
	// a soft diagonal sheen across each lens
	float streak = exp(-pow(abs((UV.x * 0.8 + UV.y * 1.6 - 0.03 * sign(UV.x)) / 0.006), 2.0));
	ALBEDO = vec3(0.93, 0.94, 0.95);
	ROUGHNESS = 0.05;
	SPECULAR = 0.9;
	ALPHA = clamp(0.03 + 0.3 * fres + 0.12 * streak, 0.0, 0.45);
	EMISSION = vec3(0.1, 0.1, 0.11) * streak;
}
"""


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
	return K.material("sugarwing_head" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + _code(), params)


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
			.replace("$CORNER_Y", "%.4f" % CORNER_Y).replace("$CHIN_Y", "%.4f" % CHIN_Y) \
			.replace("$PIVOT", _v3(PIVOT)).replace("$GROW", "%.5f" % GROW).replace("$HL_N", str(HAIRLINE.size())) \
			.replace("$HL_A", ", ".join(ha)).replace("$HL_Y", ", ".join(hy))
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col; uniform vec3 hair_gold_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 amber_col; uniform vec3 brows_col; uniform vec3 lashes_col;
uniform vec3 lids_col; uniform vec3 lips_col; uniform vec3 lips_dark_col; uniform vec3 blush_col;
uniform vec3 teeth_col; uniform vec3 mouth_col; uniform vec3 tongue_col;
uniform vec3 heart_col; uniform vec3 silver_col;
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
const float CORNER_Y = $CORNER_Y;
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
	// (the neck: built where it is, not grown)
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

// ---- the grin (as the head's GDScript): the opening between mouth_top and mouth_bot, the lips round it
float mcl(float x) { return clamp(x / MOUTH_W, -1.0, 1.0); }
float mouth_top(float x) { float m = mcl(x); return MOUTH_Y + 0.0026 + 0.0044 * m * m; }
float mouth_bot(float x) { float m = mcl(x); return MOUTH_Y - 0.0092 + 0.0162 * m * m; }
float lip_top(float x) {
	float m = mcl(x); float ax = abs(x);
	float bw = 0.0030 + 0.0009 * exp(-pw((ax - 0.0052) / 0.0034, 2.0)) - 0.0005 * exp(-pw(x / 0.0019, 2.0));
	return mouth_top(x) + bw * sqrt(max(1.0 - m * m, 0.0));
}
float lip_bot(float x) { float m = mcl(x); return mouth_bot(x) - 0.0049 * pw(max(1.0 - m * m, 0.0), 0.6); }

// The eye's axis rises toward the outer corner (a gentle lift); t -1 at the inner corner .. 1 at the outer.
float tilt(float t) { return 0.0027 * t + 0.0002; }
// An almond, a little narrowed by her smile: the upper lid's highest a little inside the middle; the lower lid lifted
// into a soft upward curve (smiling eyes).
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) + 0.0094 * pw(k, 0.7) * (1.0 - 0.18 * t); }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) - 0.0047 * pw(k, 0.9) * (1.0 + 0.1 * t); }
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
		// the white: warm, shaded toward the corners and under the upper lid; a deep rosy inner corner
		vec3 white = vec3(0.935, 0.950, 0.940) * (1.0 - 0.22 * smoothstep(0.3, 1.0, abs(t)));
		white = mix(white, vec3(0.88, 0.66, 0.64), (1.0 - smoothstep(0.0, 0.0035, abs(q.x + W * 0.93) + abs(q.y - tilt(-1.0)) * 0.6)) * 0.55);
		vec2 ic = vec2(0.0001, 0.0006);
		vec2 iq = (q - ic) / vec2(0.0143, 0.0145);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		// warm brown: deeper under the lid, an amber ring round the pupil fading out through fine streaks to a dark
		// limbal ring
		vec3 iris = mix(eyes_col * 1.08, eyes_ring_col * 1.4, smoothstep(-0.4, 1.0, iq.y) * 0.5);
		float streak = 0.5 + 0.5 * sin(ang * 33.0 + sin(ang * 5.0) * 2.0);
		float streak2 = n3(vec3(ang * 9.0, r * 6.0, 2.0));
		iris *= 0.8 + 0.26 * streak * smoothstep(0.32, 0.8, r) + 0.12 * streak2;
		float ring = (1.0 - smoothstep(0.34, 0.66, r)) * smoothstep(0.25, 0.35, r);
		iris = mix(iris, amber_col, ring * 0.55);
		iris = mix(iris, eyes_ring_col * 0.6, smoothstep(0.8, 0.98, r));
		iris = mix(iris, vec3(0.015, 0.01, 0.008), 1.0 - smoothstep(0.26, 0.31, r));
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		// the upper lid's soft, warm shadow over the eye
		col *= mix(vec3(1.0), vec3(0.72, 0.66, 0.65), smoothstep(-0.0038, 0.0, q.y - up));
		// catchlights: a round one up toward the light, a small soft one low
		vec2 g1 = ic + vec2(-0.0034 * side, 0.0040);
		vec2 g2 = ic + vec2(0.0036 * side, -0.0034);
		float glint = inside(length(q - g1) - 0.0021);
		glint = max(glint, inside(length(q - g2) - 0.0008) * 0.6);
		col = mix(col, vec3(1.0), glint * in_iris);
		cov = inside(din);
		// (wet and glossy: the eye itself, not the lashes or the shade under the lid, which mirrored the sky)
		wet = cov * (1.0 - 0.85 * smoothstep(-0.0045, 0.0, q.y - up));
	}
	// the upper lash line: fuller toward the outer corner, sweeping on a little past it and up (no hard liner)
	float lw = mix(0.0024, 0.0044, smoothstep(-0.6, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.98, W * 1.03, abs(q.x)));
	{
		vec2 a = vec2(W * 0.82, lid_up(0.82) + 0.0012);
		vec2 b = vec2(W + 0.0040, tilt(1.0) + 0.0030);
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
	// the lower lash line: soft, on the outer two thirds
	float low_line = band(q.y - lo + 0.0004, 0.00045) * smoothstep(-0.5, 0.4, t) * (1.0 - smoothstep(W * 0.95, W * 1.02, abs(q.x))) * 0.55;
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
	// soft contour: the sides of the face, the temples, along the jaw (soft: her face is round and full)
	c *= 1.0 - 0.04 * smoothstep(0.072, 0.108, ax) * smoothstep(0.02, -0.08, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	c *= 1.0 - 0.05 * smoothstep(0.075, 0.1, ax) * smoothstep(0.02, 0.06, f.y);
	// light: the forehead, the bridge of the nose, the round apples of her cheeks, the chin
	c = mix(c, c * 1.07 + vec3(0.03, 0.022, 0.015), gs(vec2(f.x, f.y - 0.058), vec2(0.03, 0.022)) * 0.4);
	c = mix(c, c * 1.08 + vec3(0.03, 0.025, 0.02), gs(vec2(f.x, f.y + 0.006), vec2(0.0034, 0.022)) * 0.45);
	c = mix(c, c * 1.07 + vec3(0.03, 0.022, 0.016), gs(vec2(f.x, f.y - NOSE_Y), vec2(0.0035, 0.003)) * 0.4);
	c = mix(c, c * 1.08 + vec3(0.035, 0.026, 0.018), gs(vec2(ax - 0.05, f.y + 0.02), vec2(0.014, 0.009)) * 0.4);
	c = mix(c, c * 1.05 + vec3(0.025), gs(vec2(f.x, f.y - CHIN_Y + 0.003), vec2(0.012, 0.008)) * 0.35);
	// a rosy flush on the apples of her cheeks, lifted by the smile, a touch over the nose
	float bl = gs(vec2(ax - 0.052, f.y + 0.024), vec2(0.019, 0.012));
	c = mix(c, blush_col, bl * 0.22);
	c = mix(c, blush_col, gs(vec2(f.x, f.y - NOSE_Y - 0.004), vec2(0.014, 0.008)) * 0.12);
	// the smile's folds: a soft shade from beside the nose's wings round past the corners of her mouth
	float nl = seg_d(vec2(ax, f.y), vec2(0.016, NOSE_Y - 0.003), vec2(MOUTH_W + 0.0055, CORNER_Y - 0.004));
	c *= 1.0 - 0.07 * exp(-pow(nl / 0.0022, 2.0)) * smoothstep(NOSE_Y + 0.002, NOSE_Y - 0.004, f.y);
	// the nose: the sides of the bridge softly shaded, a shade under the tip, the nostrils barely there
	c *= 1.0 - 0.06 * gs(vec2(ax - 0.0078, f.y + 0.004), vec2(0.0035, 0.02)) * smoothstep(NOSE_Y - 0.002, NOSE_Y + 0.01, f.y);
	c *= 1.0 - 0.1 * gs(vec2(f.x, f.y - NOSE_Y + 0.0092), vec2(0.0075, 0.0022));
	c = mix(c, c * vec3(0.66, 0.52, 0.48), soft_in(length((vec2(ax, f.y) - vec2(0.0058, NOSE_Y - 0.0064)) / vec2(0.0022, 0.0010)) - 1.0, 0.25) * 0.32);
	c *= 1.0 - 0.07 * gs(vec2(ax - 0.0118, f.y - NOSE_Y + 0.0026), vec2(0.0018, 0.0036));
	// the eyes' surroundings: a soft warm wash on the lids, deepest at the outer corner and in the crease; light under
	// the brow; a soft shade under the eye
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float cy = crease_y(lt);
	float on_lid = smoothstep(0.0, 0.0006, q.y - lid_up(lt)) * (1.0 - smoothstep(cy - 0.0004, cy + 0.0018, q.y)) * (1.0 - smoothstep(1.02, 1.25, abs(q.x / EYE_W - 0.05)));
	c = mix(c, lids_col * 1.08, on_lid * mix(0.22, 0.5, smoothstep(-0.6, 1.0, lt)));
	float crease = band(q.y - cy, 0.0006) * (1.0 - smoothstep(0.55, 1.05, abs(lt - 0.05))) * (1.0 - smoothstep(0.95, 1.05, abs(q.x / EYE_W)));
	c = mix(c, lids_col * 0.72, crease * 0.45);
	c = mix(c, c * 1.07 + vec3(0.03, 0.025, 0.02), gs(vec2(q.x - 0.004, q.y - 0.0185), vec2(0.016, 0.0045)) * 0.45);
	// (the smile lifts the lower lid: a soft crease under it)
	c *= 1.0 - 0.08 * gs(vec2(q.x + 0.002, q.y - lid_lo(lt) + 0.0042), vec2(0.015, 0.0022));
	// brows: soft light brown, lifted and arched (a happy face), thinning to a fine tail; drawn as fine hairs
	vec2 bq = vec2(ax - EYE.x - 0.0012, f.y - EYE.y - 0.0258);
	float bt = bq.x / 0.0268;
	float arch = 0.0058 * exp(-pw((bt - 0.25) / 0.8, 2.0)) - 0.0024 * smoothstep(0.55, 1.1, bt);
	float by = bq.y - arch;
	float bw = mix(0.0043, 0.0010, smoothstep(-0.3, 1.05, bt)) * (0.72 + 0.28 * smoothstep(-1.08, -0.6, bt));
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
	brow *= mix(0.66, 0.95, smoothstep(-0.95, -0.35, bt)) * mix(1.0, 0.8, smoothstep(0.55, 1.0, bt));
	c = mix(c, mix(brows_col * 1.3, brows_col * 0.85, hairs), clamp(brow, 0.0, 1.0) * 0.9);
	float wet;
	vec4 e = eye(q, side, wet);
	c = mix(c, e.rgb, e.a);
	rough = mix(rough, 0.16, wet);
	spec = mix(spec, 0.5, wet);
	// the mouth: a big open smile: rosy lips, the upper stretched thin, the lower fuller with a sheen
	float mx = f.x / MOUTH_W;
	float yt = mouth_top(f.x);
	float yb = mouth_bot(f.x);
	float yu = lip_top(f.x);
	float yl = lip_bot(f.x);
	float am = abs(mx);
	float in_m = soft_in(am - 1.0, 0.02);
	float up_l = soft_in(f.y - yu, 0.00025) * inside(yt - f.y) * in_m;
	float lo_l = soft_in(yl - f.y, 0.0003) * inside(f.y - yb) * in_m;
	c = mix(c, c * 1.06 + vec3(0.035, 0.03, 0.025), band(f.y - yu - 0.0005, 0.00045) * smoothstep(0.85, 0.2, am) * 0.5);
	vec3 lu = mix(lips_col * 0.92, lips_dark_col, smoothstep(yt + 0.0015, yt, f.y) * 0.4);
	vec3 ll = mix(lips_col * 1.03, lips_dark_col, smoothstep(yb - 0.0014, yb, f.y) * 0.35);
	ll = mix(ll, lips_col * 0.86, smoothstep(yl + 0.0016, yl, f.y) * 0.35);
	c = mix(c, lu, up_l * 0.86);
	c = mix(c, ll, lo_l * 0.86);
	c = mix(c, vec3(1.0, 0.92, 0.92), gs(vec2(f.x + 0.003, f.y - (yb + yl) * 0.5 - 0.0006), vec2(0.005, 0.0009)) * 0.15 * lo_l);
	if (lo_l > 0.4) { rough = 0.4; spec = 0.45; }
	if (up_l > 0.4) { rough = 0.38; spec = 0.48; }
	// the opening: her top teeth along under the upper lip, the mouth dark and rosy within, the tongue low and round
	float od = max(f.y - yt, yb - f.y);
	float in_o = inside(od) * in_m;
	if (in_o > 0.0) {
		float te = yt - 0.0040 - 0.0008 * (1.0 - mx * mx);
		float bnd[5] = float[5](0.0058 * MOUTH_W / 0.0196, 0.0104 * MOUTH_W / 0.0196, 0.0142 * MOUTH_W / 0.0196, 0.0172 * MOUTH_W / 0.0196, MOUTH_W);
		float b0 = 0.0;
		float b1 = bnd[0];
		for (int i = 0; i < 4; i++) { if (ax > bnd[i]) { b0 = bnd[i]; b1 = bnd[i + 1]; } }
		float tw = clamp((ax - b0) / max(b1 - b0, 1e-4), 0.0, 1.0);
		float xg = min(abs(ax - b0), abs(ax - b1));
		vec3 tc = teeth_col * (0.93 + 0.08 * sin(tw * 3.1416));
		tc *= 1.0 - 0.3 * band(xg, 0.0002) * (1.0 - smoothstep(0.4, 0.8, am));
		tc *= 1.0 - 0.45 * smoothstep(0.55, 1.0, am);
		tc *= 1.0 - 0.3 * smoothstep(-0.0022, 0.0, f.y - yt);
		float edge_y = te + 0.0005 * (1.0 - sin(tw * 3.1416));
		float tooth = inside(edge_y - f.y);
		// (a glimpse of the lower teeth's edges over the lip at the bottom of the opening)
		float lower_t = inside(f.y - (yb + 0.0011)) * (1.0 - smoothstep(0.35, 0.65, am)) * 0.75;
		vec3 dark = mouth_col * (1.0 - 0.4 * smoothstep(0.3, 0.9, am)) * (0.8 + 0.2 * smoothstep(yb, yt, f.y));
		float tg = length(vec2(f.x / (MOUTH_W * 0.6), (f.y - (yb - 0.0012)) / 0.0048)) - 1.0;
		float tongue = soft_in(tg, 0.03);
		vec3 tcol = tongue_col * (0.82 + 0.25 * smoothstep(-0.6, 0.0, -tg - 0.5));
		dark = mix(dark, tcol, tongue * (1.0 - smoothstep(0.7, 1.0, am)) * 0.8);
		dark = mix(dark, teeth_col * 0.8, lower_t);
		vec3 mc = mix(dark, tc, tooth);
		mc = mix(mc, mouth_col * 0.55, smoothstep(0.82, 1.0, am));
		c = mix(c, mc, in_o);
		if (in_o > 0.5) { rough = 0.6; spec = 0.2; }
		if (tooth * in_o > 0.5 && am < 0.6) { rough = 0.28; spec = 0.45; }
	}
	// the line round the opening, the corners tucked up in the smile
	c = mix(c, mouth_col * 0.95, band(od, 0.0003) * step(am, 1.0) * 0.45);
	vec2 cq = vec2(ax - MOUTH_W, f.y - CORNER_Y);
	c = mix(c, lips_dark_col * 0.7, inside(length(cq / vec2(1.0, 1.3)) - 0.0009) * 0.55);
	c *= 1.0 - 0.08 * gs(vec2(ax - MOUTH_W - 0.0024, f.y - CORNER_Y - 0.0008), vec2(0.0022, 0.0032));
	// (the soft fold under the lower lip, shaded)
	c *= 1.0 - 0.06 * gs(vec2(f.x, f.y - lip_bot(0.0) + 0.0046), vec2(0.012, 0.0024));
	return c;
}

void fragment() {
	vec3 c = skin_col;
	float rough = 0.48;
	float spec = 0.4;
	float metal = 0.0;
	vec3 back = vec3(0.0);
	vec3 emit = vec3(0.0);
	float rim = 0.2;
	vec3 nv = unit(NORMAL, vec3(0.0, 0.0, 1.0));
	NORMAL = nv;
	vec3 q = rp - DC;
	float ndv = clamp(dot(nv, unit(VIEW, vec3(0.0, 0.0, 1.0))), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	if (part < 0.5) {
		// her skin: warm fair, a soft warm fill on the side away from the sun (the face's fill all the way down the neck:
		// her body's skin eases to this same fill up her chest and neck, so face, neck and chest share one shade tone)
		float nk = 1.0 - smoothstep(1.952, 1.995, rp.y);
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		back = vec3(0.63, 0.55, 0.5);
		if (vcol.a > 0.4 && vcol.a < 0.6) {
			// (the neck takes no shadows: only a soft, light, neutral shade just under the jaw)
			float my = PIVOT.y + (rp.y - PIVOT.y) * GROW;
			float sh = smoothstep(1.962, 1.992, my) * (0.45 + 0.55 * smoothstep(-0.03, 0.03, q.z));
			c *= mix(vec3(1.0), vec3(0.93, 0.9, 0.89), sh);
		}
		if (vcol.a > 0.95 && q.y > -0.175 && q.z > 0.02 && abs(q.x) < 0.135) {
			c = face(c, rp, rough, spec);
		}
		if (vcol.a > 0.75 && vcol.a < 0.95) {
			// an ear: a touch rosier, the bowl inside it shaded
			c = mix(c, c * vec3(1.0, 0.9, 0.88), 0.35);
			back = vec3(0.75, 0.42, 0.36);
		}
		if (q.y < -0.1 && vcol.a > 0.75) {
			c *= 1.0 - 0.14 * smoothstep(-0.215, -0.165, q.y) * smoothstep(-0.115, -0.15, q.y) * smoothstep(-0.02, 0.04, q.z) * (1.0 - nk) * smoothstep(1.95, 1.97, rp.y);
		}
		if (q.y > -0.14 && vcol.a > 0.95) {
			float az = at2(q.x, q.z);
			// (one smooth line: no jitter along it, only the finest softness of single hairs at the very edge)
			float line = hairline(az);
			float wisp = n3(vec3(az * 90.0, q.y * 400.0, 3.0));
			float hl = smoothstep(line - 0.009, line + 0.002, q.y + 0.0006 * (wisp - 0.5));
			c = mix(c, mix(c, mix(hair_dark_col, hair_col, 0.6), 0.8), hl * hl * 0.85);
		}
		c = mix(c, c * vec3(1.06, 1.0, 0.9) + vec3(0.03, 0.02, 0.0), fres * 0.3 * (1.0 - nk));
		rough = mix(rough, 0.55, nk);
		spec = mix(spec, 0.4, nk);
		rim = 0.15 * (1.0 - nk);
	} else if (part > 3.5 && part < 4.5) {
		// her glasses: glossy acetate in a rainbow across her face (red at her right temple, orange, yellow over her
		// right eye, green at the bridge, blue over her left eye, violet at her left temple); the temples carry their
		// ends' colours back
		float h = clamp((q.x + 0.066) / 0.132, 0.0, 1.0) * 0.8;
		vec3 rb = clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
		// (bold and rich, not neon: a little depth, a lighter lip where the rim turns toward you)
		c = rb * 0.86 + vec3(0.03);
		c *= 0.78 + 0.22 * smoothstep(-0.2, 0.7, ndv);
		c = mix(c, c * 1.15 + vec3(0.06), fres * 0.35);
		if (vcol.a < 0.8) { c *= 0.9; }
		rough = 0.2;
		spec = 0.55;
		rim = 0.1;
	} else if (part > 4.5 && part < 5.5) {
		if (vcol.a > 0.75) {
			// the hearts: white enamel, glossy
			c = heart_col * (0.94 + 0.06 * ndv);
			rough = 0.16;
			spec = 0.6;
		} else {
			// the wires: silver
			c = silver_col;
			rough = 0.25;
			spec = 0.6;
			metal = 0.85;
		}
		rim = 0.1;
	} else {
		// light brown hair: fine strands, each lock its own tone, a warm honey sheen across it
		float seed = vcol.r;
		bool cap = vcol.a < 0.5;
		bool shingle = vcol.a > 0.5 && vcol.a < 0.7;
		vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
		vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
		vec3 hc;
		float shine = 0.0;
		if (cap) {
			// the hair over her head: one sleek surface, the strands drawn on it. From the parting they flow away either
			// side along great circles (round the parting's own axis PART_N); at the back they fall toward the bun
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
			hc = mix(hair_dark_col, hair_col, 0.62) * (0.88 + 0.2 * fine);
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
			if (shingle) {
				expo = UV2.x;
				s = UV.x * 26.0;
			} else {
				float upn = sin(UV.x * 6.2832);
				expo = smoothstep(-0.85, 0.75, upn);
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
			hc *= 0.88 + 0.2 * strand;
			hc *= 0.86 + 0.14 * smoothstep(0.0, 0.22, along);
			hc *= mix(0.72, 1.0, expo);
			// (the loose locks lighten toward their ends: sun-kissed honey)
			hc = mix(hc, hair_gold_col * 0.9, smoothstep(0.4, 1.0, along) * 0.3 * step(0.5, vcol.g));
			vec3 tn = strand_dir(VERTEX, nv, along);
			shine = (kk(tn, nv, vv, lv, -0.06, 110.0) * 0.75 + kk(tn, nv, vv, lv, 0.1, 26.0) * 0.32) * (0.6 + 0.5 * strand) * expo;
		}
		hc += hair_light_col * shine * 0.5;
		c = min(hc, vec3(0.88, 0.8, 0.68));
		// (the gloss is the strands' sheen above: the plain specular kept low and broad, or the sun made a white spot)
		rough = cap ? 0.5 : 0.44;
		spec = cap ? 0.16 : 0.24;
		back = hair_col * 0.3;
		rim = 0.32;
	}
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
