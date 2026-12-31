# Jess's head (her character is scripts/tall/jess.gd; Ted, Dec 11: "Jess is definitely the demon. She should breathe
# fire once in a while ... maybe even shoot it out her nose"). A NOD to a real woman through theme only (blonde, a
# smart-ass who says weird random stuff): never her likeness. An original face from general traits on the shared
# women's face (woman_face.gd), built the way hell_receptionist_head.gd is (which this started from: design-space
# growing, one smooth hairline curve shared by mesh and shader), every piece skinned by tall_kit.gd's Bag. Model space
# at rest: KayKit units, +Z her front, +X her left.
#
# The face: warm rosy skin; wide-awake, mischievous green eyes with slim demon pupils, a bold black winged liner over
# warm bronze lids; honey-brown brows, her left one cocked high (the "oh, really?"), her right flat and low; a lopsided
# smirk in bright red lipstick, her left corner pulled well up; small pointed ears with gold hoops.
# Her glasses (Dec 13, Ted: "forgot that Jess wears glasses"): vintage tortoiseshell frames, _glasses_mesh / _lens_mesh.
# The hair (Dec 11, Ted: "her super long blonde hair is one of her defining features"): big blonde, swept back off her
# face with a lift over the crown (ONE smooth shell over the head, its strands drawn by the shader from the crown), tucked
# behind her ears, and one long continuous fall from the crown down her back to the small of it (_fall_mesh).
# The fire (_fire_mesh, FIRE_SHADER): every 6-12 s (each Jess on her own clock: the material's `seed`) she snorts a jet
# of flame out of each nostril, or now and then one round puff out of her mouth, and a wisp of smoke curls up after.
# All in one shader on the head bone, from TIME: looks only, nothing sent. The mesh's own vertices all sit on one point
# (the shader places them), so under any other material (the invisibility ghost) nothing shows; it goes wherever the
# head goes (hidden with the body in a disguise).
# Her crown (horns) is the body script's: horn_roots() says where they grow through her hair.
#
#   add(sk, role, palette)  face, ears, neck, hair, earrings, glasses and the fire (palette overrides PALETTE keys)
#   hull()                  head and hair points above y 1.97 in head-bone space (crowns fit to it; not the ponytail)
#   horn_roots()            [root, direction] per side (model space): where her own horns grow
#   fire_material()         the fire's shared material (fx_warmup.gd draws it once)
#   NECK                    the neck table (the same as tall_figure.gd's: her torso is fitted round it)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const WF = preload("res://scripts/tall/woman_face.gd")

# As the other tall heads: the head and its hair are BUILT in a design space (head centre DC) and grown GROW times
# about PIVOT (above the crown), so the chin comes down toward the neck. The shader shrinks rest positions back.
# (her head sits HEAD_DROP lower than the other women's on the same neck: her hair is up and her neck shows, so a
# shorter neck keeps her proportions; every piece of the head is built from DC and PIVOT, so all of it moves together)
const HEAD_DROP := 0.014
const DC := Vector3(0.0, 2.1015 - HEAD_DROP, 0.014)
const DR := Vector3(0.114, 0.164, 0.147)   # (the Saint's skull: glass_saint_head.gd)
# The neck (not grown): the same as tall_figure.gd's NECK (the body's torso is fitted round it).
const NECK := [[1.84, 0.083], [1.9, 0.078], [1.918, 0.0665], [1.95, 0.0635], [2.04, 0.063]]
const GROW := 1.05
const PIVOT := Vector3(0.0, 2.4 - HEAD_DROP, 0.014)
const HEAD_C := PIVOT + (DC - PIVOT) * GROW
const HEAD_R := DR * GROW


static func grow(p: Vector3) -> Vector3:
	return PIVOT + (p - PIVOT) * GROW


# Colours as seen (the shader turns them linear).
const PALETTE := {
	"skin": "#eec4a6",   # (Dec 11: a natural fair tone; her first, rosier one is the demons' "Meatsuit" skin now)
	"hair": "#e9c77a", "hair_dark": "#9a6a2e", "hair_light": "#fff4cf",
	"eyes": "#3fae5e", "eyes_ring": "#0f4a2a", "amber": "#c8f06a",
	"brows": "#7a5532", "lashes": "#0b0508", "lids": "#9a5a44",
	"lips": "#d4122c", "lips_dark": "#6e0616", "blush": "#e2545a",
	"gold": "#e6bb5a", "scrunchie": "#b0101e", "scrunchie_dark": "#4a0410",
	"frame": "#b06a22", "frame_dark": "#3a1b0c", "frame_light": "#e3a452",   # (her glasses: honey tortoiseshell)
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0      # COLOR.a 1 the head (grown), 0.9 an ear (grown), 0.5 the neck (model space)
const P_HAIR := 1.0      # the smooth shell over her head
const P_PONY := 2.0      # the long hair down her back (model space; UV.x across it, UV.y down it)
const P_SCRUNCH := 3.0   # (unused since Dec 11: the scrunchie went with the ponytail)
const P_GOLD := 4.0      # the hoops, the glasses' pins and rivets
const P_FRAME := 5.0     # the glasses' frames (COLOR.a 1 the rims and bridge, 0.6 the temples and nose pads)

const EYE := Vector2(0.0398, 0.0056)    # an eye's middle from DC (x out from the nose)
const EYE_W := 0.0258                    # an eye's half width
const LID := 0.0086                      # how high the upper lid rises over the eye's middle (wide awake, up to something)
const NOSE_Y := WF.NOSE_Y
const MOUTH_Y := WF.MOUTH_Y
const MOUTH_W := 0.0214
const SMILE := 0.0016                    # (a little smile ...)
const SMIRK := 0.0068                    # (... and her left corner pulled well up: the smirk)
const CHIN_Y := WF.CHIN_Y
const EAR := Vector3(0.0955, -0.008, -0.026)   # an ear's middle from DC (her left): top at her brows, lobe at her nose
# The ponytail's tie: the direction from DC it sits (high on the back of her crown).
const PONY_D := Vector3(0.0, 0.84, -0.54)

# The hairline: its height (from DC) by the SIGNED angle round the head (0 the front, + her left, +-PI the back), one
# smooth curve (K.curve, the same in the shader's `hairline`). A small widow's peak; down over the temples (the shared
# face's hollows stay under hair) to a short point in front of each ear, over the top of the ear and straight down behind
# it (covering where the skull meets the neck) to the nape (her hair is up, so the ears show). A row past each end of
# +-PI keeps the curve smooth across the back.
const HAIRLINE := [[-4.08, -0.086], [-3.1416, -0.092], [-2.7, -0.088], [-2.35, -0.072], [-2.12, -0.035], [-2.0, 0.012], [-1.85, 0.03],
		[-1.6, 0.01], [-1.4, -0.013], [-1.2, -0.004], [-0.95, 0.022], [-0.65, 0.062], [-0.35, 0.085], [0.0, 0.092],
		[0.35, 0.085], [0.65, 0.062], [0.95, 0.022], [1.2, -0.004], [1.4, -0.013], [1.6, 0.01], [1.85, 0.03],
		[2.0, 0.012], [2.12, -0.035], [2.35, -0.072], [2.7, -0.088], [3.1416, -0.092], [4.08, -0.086]]

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var _r := role
	var one := material(false, palette)
	# (the lower face casts no shadow on the neck and the chest under it: woman_face.gd put_skin)
	WF.put_skin(sk, "JessHead_Skin", _skin_mesh(), one)
	K.put(sk, "JessHead_Neck", _neck_mesh(), material(false, palette, true))
	K.put(sk, "JessHead_Hair", _hair_mesh(), one)
	# her glasses (Dec 13): tortoiseshell frames in the head's shader, the lenses see-through and casting no shadow
	K.put(sk, "JessHead_Glasses", _glasses_mesh(), one)
	var lens := K.put(sk, "JessHead_Lenses", _lens_mesh(), lens_material())
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	K.put(sk, "JessHead_Fall", _fall_mesh(), material(true, palette))
	# the fire: rigid on the head bone (as K.hang), its node keeps its own clock (FireClock)
	var att := BoneAttachment3D.new()
	att.bone_name = "head"
	att.name = "JessFireMount"
	sk.add_child(att)
	var mi := FireClock.new()
	mi.name = "JessFire"
	mi.mesh = _fire_mesh()
	mi.material_override = fire_material()
	mi.transform = K.space("head")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	att.add_child(mi)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	_hair_mesh()
	for m in [_skin_mesh(), _neck_mesh(), _cache["cap"]]:
		for p: Vector3 in (m as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y > 1.97:
				out.append(to_bone * p)
	_cache["hull"] = out
	return out


# The top of her hair (model space).
static func crown_point() -> Vector3:
	return grow(_over(Vector3(0.0, 1.0, 0.0), 0.006))


# Where her horns grow (model space): for each side [root (sunk into the hair), the way the horn leaves it].
const HORN_D := Vector3(0.5, 0.8, 0.33)
static func horn_roots() -> Array:
	var out := []
	for s: float in [-1.0, 1.0]:
		var d := Vector3(HORN_D.x * s, HORN_D.y, HORN_D.z).normalized()
		var root := grow(_over(d, -0.004))
		var out_d := (d + Vector3(0.12 * s, 0.35, -0.05)).normalized()
		out.append([root, out_d])
	return out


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


# The line between her lips: nearly level, only her left corner lifting (the shader's smile_y is the same).
static func smile_y(x: float) -> float:
	var m := clampf(x / MOUTH_W, -1.3, 1.3)
	return MOUTH_Y + SMILE * m * m + SMIRK * smoothstep(0.15, 1.15, m) * m


# The cupid's bow: the upper lip's edge rises to a peak either side of the middle, dipping between them.
static func bow(x: float) -> float:
	var ax := absf(x)
	return 0.0012 * exp(-pow((ax - 0.0048) / 0.0036, 2.0)) - 0.0005 * exp(-pow(x / 0.0018, 2.0))


# The head's surface the way `d` points (from DC): the women's shared skull and face (woman_face.gd), its lips and
# lids shaped to her own mouth and eyes (the smirk is painted: the shared face's lips are level).
const FACE := {"mouth_w": MOUTH_W, "smile": SMILE, "eye_w": EYE_W, "eye": EYE}


static func _head_r(d: Vector3) -> Vector3:
	return WF.surface(d, FACE)


# The same from woman_face.gd's cached table (sub-millimetre off the face's fine forms): what the hair is built on.
static func _head_fast(d: Vector3) -> Vector3:
	return WF.surface_fast(d, FACE)


# The hair over her head is one smooth surface, so this line IS its front edge; the shader draws the strands to it.
static func _hairline(p: Vector3) -> float:
	return K.curve(HAIRLINE, atan2(p.x, p.z))


# The hair's surface: sleek, drawn tight back to the bun (a little fuller over the crown and where it gathers).
static func _cap_r(d: Vector3) -> Vector3:
	var p := _head_fast(d)
	var line := _hairline(p)
	var m := smoothstep(line - 0.008, line + 0.008, p.y + 0.0081)
	var vol := 0.006 + 0.004 * smoothstep(-0.3, 0.9, d.y)
	# big hair: swept up off her forehead into a full lift over the crown, in front of the tie, a little fuller to her
	# left (a messy blowout, not a helmet: a slow lumpiness over the top)
	vol += 0.017 * smoothstep(0.15, 0.7, d.y) * smoothstep(-0.35, 0.35, d.z)
	vol += 0.005 * smoothstep(0.5, 0.95, d.dot(PONY_D.normalized()))
	vol += 0.0035 * smoothstep(0.2, 0.8, d.y) * (sin(atan2(d.x, d.z) * 5.0 + 0.7) * 0.5 + 0.5 + 0.3 * d.x)
	vol += 0.006 * smoothstep(0.05, 0.6, d.y) * smoothstep(0.35, 0.85, absf(d.x))
	# (the sides smoothed flat back over her ears)
	vol -= 0.0035 * smoothstep(0.55, 0.95, absf(d.x)) * smoothstep(0.45, -0.2, d.y)
	# (over the forehead the hair grows from a fine edge; over the temples and in front of the ears it lies with a soft
	# rolled edge of its own, standing out past the cheekbones)
	var side := smoothstep(0.7, 1.05, absf(atan2(d.x, d.z))) * smoothstep(1.75, 1.45, absf(atan2(d.x, d.z)))
	vol *= lerpf(lerpf(0.15, 0.62, side), 1.0, smoothstep(line, line + 0.025, p.y))
	return p + d * lerpf(-0.012, vol, m)


static func _cap(b, lat: int, lon: int) -> void:
	var rows := []
	for i in lat + 1:
		rows.append([])
	for j in lon:
		var ph := TAU * j / lon
		var dir := Vector3(sin(ph), 0, cos(ph))
		var line: float = K.curve(HAIRLINE, ph if ph <= PI else ph - TAU)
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


# ---------------- the head: skin, ears and neck ----------------

static func _skin_mesh() -> ArrayMesh:
	if _cache.has("skin"):
		return _cache["skin"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1), P_SKIN)
	WF.shell(b, 52, 56, FACE, DC)
	b.paint(Color(1, 1, 1, 0.9), P_SKIN)
	for s: float in [-1.0, 1.0]:
		b.group()
		_ear(b, s)
	_grow(b, 0)
	_cache["skin"] = _renormal(b.commit())
	return _cache["skin"]


# The neck: its own mesh, drawn with the head's shader but taking no shadows (its shade under the jaw painted in the
# shader instead): the jaw's shadow falling across it filtered into a grey dither, a mesh pattern on the skin.
static func _neck_mesh() -> ArrayMesh:
	# (woman_face.gd's: tucked under the body's skin in one clean line, no choker to hide the join)
	return WF.neck_mesh(NECK, P_SKIN, _renormal)


static func _grow(b, from: int) -> void:
	for i in range(from, b.v.size()):
		b.v[i] = grow(b.v[i])


# An ear (they show: her hair is up): turned out and a little forward, the top leaning back and drawn up to a small
# demon's point; a rolled rim, a soft bowl inside it, a round lobe.
static func _ear(b, s: float) -> void:
	var c := DC + EAR * Vector3(s, 1, 1)
	var out := Vector3(s, -0.1, 0.3).normalized()   # (the top leaning in to the head: close-set, not flared)
	var up := Vector3(0.0, 1.0, -0.26).normalized()
	up = (up - out * up.dot(out)).normalized()
	var fwd := out.cross(up) * s
	b.blob(c, 10, 14, func(d: Vector3) -> Vector3:
		var u := d.x * s          # out
		var v := d.y              # up
		var w := d.z              # forward
		var lobe := lerpf(0.74, 1.0, smoothstep(-0.9, 0.1, v))
		var rr := v * v + w * w
		var bowl := 0.0052 * maxf(0.0, 1.0 - rr / 0.5) if u > 0.0 else 0.0
		var rim := 0.0012 * exp(-pow((rr - 0.75) / 0.12, 2.0)) if u > 0.0 else 0.0
		# (the point: the top drawn up and back, narrowing)
		var tip := pow(smoothstep(0.25, 1.0, v), 1.6)
		var narrow := 1.0 - 0.55 * tip
		return out * (u * 0.0112 - bowl + rim + 0.003) + up * (v * 0.027 + 0.011 * tip) + fwd * (w * 0.0165 * lobe * narrow - 0.006 * tip))


# ---------------- the hair over her head (design space, grown): the shell, the ponytail, the scrunchie; the hoops ----

static func _hair_mesh() -> ArrayMesh:
	if _cache.has("hair"):
		return _cache["hair"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(0, 0, 0, 0), P_HAIR)
	_cap(b, 28, 128)
	for s: float in [-1.0, 1.0]:
		b.group()
		_hoop(b, s)
	_grow(b, 0)
	_cache["hair"] = _renormal(b.commit())
	# (the shell alone: what crowns are fitted to, so a crown sits on her head, not on her ponytail)
	var c := K.Bag.new()
	c.use(K.HEAD)
	c.paint(Color(0, 0, 0, 0), P_HAIR)
	_cap(c, 28, 128)
	_grow(c, 0)
	_cache["cap"] = c.commit()
	return _cache["hair"]


# ---------------- the long hair (model space, not grown): down her back to the small of it ----------------
# (Ted, Dec 11: "her super long blonde hair is one of her defining features".) Built the way pegasus_knight_head.gd's
# long hair is: ONE continuous surface (a thin slab, outer face then back up its inner face) coming out of the hair over
# her crown, lying along it behind her ears (they and the hoops still show: it is tucked behind them), spilling over the
# tops of her shoulders and falling down her back in long soft waves to the small of her back, its lower edge in soft
# points. The locks are soft ridges across it; the strands and sheen are the shader's (P_PONY, UV.x across, UV.y down).
# Skinned head -> chest -> spine by height, so it rides her head and lies on her back as she moves.

static func _fall_mesh() -> ArrayMesh:
	if _cache.has("fall"):
		return _cache["fall"]
	var b := K.Bag.new()
	b.use(_fall_weights)
	_mantle(b)
	_cache["fall"] = _renormal(b.commit())
	return _cache["fall"]


# The hair-over-the-head's point at model height y, `a` round from her front toward her left (grown).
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


static func _fall_weights(p: Vector3) -> Dictionary:
	var h := smoothstep(1.89, 2.05, p.y)
	if h > 0.999:
		return {"head": 1.0}
	var s := (1.0 - h) * smoothstep(1.62, 1.4, p.y) * 0.55
	return {"head": h, "chest": (1.0 - h) - s, "spine": s}


# Keep a point at least `clr` out from her torso (and so from her jacket over it, its collar and her wings' roots).
static func _clear(p: Vector3, clr: float) -> Vector3:
	if p.y > 1.95 or p.y < 1.2:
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


const FALL_Y := 2.045 - HEAD_DROP     # above it the long hair hugs her head; below it, falls
const MANTLE_TOP := 2.245 - HEAD_DROP # where it comes out of the hair over her head, on the crown
const MANTLE_COLS := 34
const MANTLE_ROWS := 40
const RIDGES := 15.0                  # the locks across it (ridges a full turn round would hold)
const FALL_END := 1.345               # its lower edge down the middle: the small of her back (her tail comes out below)
const FALL_OUT := 0.03                # how far it lies off her back (clear of the jacket, the collar, the wings' roots)


# How far round from straight back it reaches at height y: behind her ears and hoops beside her head, spilling wider
# over the tops of her shoulders, then hanging down her back no wider than her shoulder blades (clear of her arms).
static func _msp(y: float) -> float:
	var head := lerpf(1.05, 1.12, smoothstep(MANTLE_TOP, 2.06, y))
	var sh := lerpf(head, 1.42, smoothstep(1.99, 1.88, y))
	return lerpf(sh, 1.02, smoothstep(1.86, 1.68, y))


# The long hair's back at height y, `a` round from straight back (+ her left), `out` beyond its under side.
static func _back_at(y: float, a: float, out: float) -> Vector3:
	var az := PI - a
	var dir := Vector3(sin(az), 0, cos(az))
	if y > FALL_Y:
		var c := _cap_at(y, az)
		var dv := Vector2(c.x, c.z - HEAD_C.z).normalized()
		return Vector3(c.x, y, c.z) + Vector3(dv.x, 0, dv.y) * (0.005 + out)
	var c0 := _cap_at(FALL_Y, az)
	var r0 := Vector2(c0.x, c0.z - HEAD_C.z).length() + 0.005
	var k := smoothstep(FALL_Y, 1.82, y)
	var r := lerpf(r0, Vector2(dir.x * 0.19, dir.z * 0.112).length() + 0.062, k) + out
	var p := Vector3(dir.x * r, y, HEAD_C.z * (1.0 - k) + dir.z * r)
	return _clear(p, FALL_OUT + out)


# Its lower edge at u (-1 her right .. 1 her left): longest down the middle, a soft point under each lock.
static func _mantle_end(u: float, sp: float) -> float:
	var r := 0.5 + 0.5 * cos(u * sp * RIDGES)
	return FALL_END + 0.06 * u * u - 0.028 * r * r


# A point of it: u across (-1..1), t down (0 the top .. 1 the lower edge), `inner` for its inner face.
static func _mantle_pt(u: float, t: float, inner: bool) -> Vector3:
	var y := lerpf(MANTLE_TOP, _mantle_end(u, _msp(FALL_END)), t)
	var sp := _msp(y)
	var a0 := u * sp
	# (long soft waves, growing as it falls)
	var lat := 0.024 * smoothstep(1.95, 1.62, y)
	var ph := (2.0 - y) * 17.0 + 0.7 * u
	var a := a0 + lat / 0.2 * sin(ph)
	# (the ridges of the locks, from where it leaves her head; they fade toward its edges)
	var rg := 0.5 + 0.5 * cos(a0 * RIDGES)
	var ridge := 0.009 * rg * smoothstep(2.12, 1.95, y)
	var out := lerpf(-0.008, 0.004, smoothstep(MANTLE_TOP, MANTLE_TOP - 0.1, y))
	out += 0.4 * lat * (1.0 + cos(ph)) + 0.02 * smoothstep(1.8, 1.45, y)
	# (only where it comes out of the hair on the crown are its sides sunk; lower down they lie on it, past its edge)
	var e := smoothstep(0.8, 1.0, absf(u)) * smoothstep(2.12, 2.18, y)
	out = lerpf(out + ridge, -0.008, e)
	var th := lerpf(0.028, 0.004, smoothstep(1.75, FALL_END, y) * 0.6 + 0.4 * smoothstep(0.85, 1.0, t))
	th *= 1.0 - 0.4 * smoothstep(0.8, 1.0, absf(u))
	# (its side edges rounded: the outer face curls in to meet the inner, no flat strip along the edge)
	out -= th * 0.55 * pow(smoothstep(0.82, 1.0, absf(u)), 2.0)
	if inner:
		out -= th * (1.0 - 0.55 * pow(smoothstep(0.82, 1.0, absf(u)), 2.0))
	var p := _back_at(y, a, out)
	# (high up, never inside the hair over her head where it should lie on it)
	if y > 1.95 and y < FALL_Y and not inner:
		var c := _cap_at(y, PI - a)
		var rc := Vector2(c.x, c.z - HEAD_C.z).length() + 0.005 + out
		var v := Vector2(p.x, p.z - HEAD_C.z)
		if v.length() < rc:
			v = v.normalized() * rc
			p = Vector3(v.x, y, v.y + HEAD_C.z)
	# (the ends turn in a touch)
	var dvv := Vector2(p.x, p.z - lerpf(HEAD_C.z, 0.0, smoothstep(FALL_Y, 1.8, y))).normalized()
	p -= Vector3(dvv.x, 0.0, dvv.y) * 0.006 * pow(smoothstep(0.82, 1.0, t), 1.5)
	return p


static func _mantle(b) -> void:
	var rows := []
	var shade := []
	for i in MANTLE_ROWS + 1:
		var t := float(i) / MANTLE_ROWS
		var outer := []
		var inner := []
		var so := []
		for j in MANTLE_COLS:
			var u := lerpf(-1.0, 1.0, float(j) / (MANTLE_COLS - 1))
			outer.append(_mantle_pt(u, t, false))
			inner.append(_mantle_pt(u, t, true))
			var yy: float = (outer[j] as Vector3).y
			so.append(lerpf(1.0, 0.5 + 0.5 * cos(u * _msp(yy) * RIDGES), smoothstep(2.14, 1.98, yy)))
		inner.reverse()
		var si := so.duplicate()
		si.reverse()
		rows.append(outer + inner)
		shade.append(so + si)
	b.group()
	b.paint(Color(0.5, 0.5, 1.0, 1.0), P_PONY)
	var base: int = b.v.size()
	b.tube(rows, false)
	# (each corner's ridge shade in COLOR.b, its tone in COLOR.r, smooth across it)
	var n: int = MANTLE_COLS * 2
	for i in rows.size():
		for j in n:
			var k := base + i * n + j
			var jj := j if j < MANTLE_COLS else n - 1 - j
			var uu := lerpf(-1.0, 1.0, float(jj) / (MANTLE_COLS - 1))
			b.col[k] = Color(0.5 + 0.5 * sin(uu * 5.3 + 1.1), 0.5, shade[i][j], 1.0)


# The tie's frame (design space): its place on the hair (base), the way it faces (n), and two ways across it.
static func _pony_frame() -> Array:
	var n := PONY_D.normalized()
	var base := _over(n, 0.0)
	var e1 := Vector3.RIGHT
	var e2 := n.cross(e1).normalized()
	e1 = e2.cross(n).normalized()
	return [base, n, e1, e2]


# A small gold hoop through each earlobe, hanging free of the jaw.
static func _hoop(b, s: float) -> void:
	var lobe := DC + Vector3(EAR.x * s + 0.004 * s, EAR.y - 0.03, EAR.z + 0.004)
	var c := lobe + Vector3(0.002 * s, -0.0125, 0.0)
	var ax := Vector3(1, 0, 0.25).normalized()
	var u := Vector3(0, 1, 0)
	var w := ax.cross(u).normalized()
	var R := 0.0135
	var rows := []
	for i in 29:
		var a := TAU * i / 28.0
		var rad := u * cos(a) + w * sin(a)
		var row := []
		for j in 7:
			var ph := TAU * j / 6.0
			row.append(c + rad * (R + cos(ph) * 0.0014) + ax * sin(ph) * 0.0014)
		rows.append(row)
	b.paint(Color(0, 0, 0, 1), P_GOLD)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var q := p - c
		var rr := (q - ax * q.dot(ax)).normalized()
		return q - rr * R)


# ---------------- her glasses (design space, grown) ----------------
# (Ted, Dec 13: "Jess wears glasses ... a nice, complementing pair".) Thrift-store vintage: soft rounded-square
# frames, a little upswept at the outer top corners, broad along the brow and slim below, in honey tortoiseshell
# (her hair's gold and her brows' brown in one), a tiny gold pin at each outer corner and a gold rivet at each hinge
# (her hoops), clear lenses with a faint warm edge so her eyes still read. Nose pads on the sides of her nose bridge;
# the temples run back over her hair at the temples and tuck in behind her ears. All on the head bone.

const GL_C := Vector2(0.0405, 0.0032)   # a lens's middle (from DC; x her left)
const GL_A := 0.0256                     # its half width
const GL_B := 0.0176                     # its half height
const GL_K := 2.6                        # the frames' curve back toward the temples


# A lens's rim, t 0..1 round it from its outer side, up over the top: Vector2 in the face plane from DC.
static func _gl_rim(s: float, t: float) -> Vector2:
	var th := TAU * t
	var c := absf(cos(th))
	var sn := absf(sin(th))
	var e := 1.0 / pow(pow(c / GL_A, 2.7) + pow(sn / GL_B, 2.7), 1.0 / 2.7)
	var lift := 0.17 * exp(-pow((th - 0.7) / 0.4, 2.0))           # (the outer top corner swept up a little)
	var nose := -0.12 * exp(-pow((th - 3.95) / 0.42, 2.0))         # (the inner lower corner cut back off her nose)
	var r := e * (1.0 + lift + nose)
	return Vector2((GL_C.x + cos(th) * r) * s, GL_C.y + sin(th) * r)


# The frames' surface: z (from DC) at x across the face; fitted so the rims clear her brows, lashes, cheeks and nose.
static func _gl_z(x: float) -> float:
	if not _cache.has("gl_z0"):
		var z0 := -INF
		for s: float in [-1.0, 1.0]:
			for i in 36:
				var p := _gl_rim(s, float(i) / 36.0)
				z0 = maxf(z0, _face_z(p.x, p.y) + 0.0078 + GL_K * p.x * p.x)
				for k in [0.35, 0.7]:
					var q := Vector2(GL_C.x * s, GL_C.y).lerp(p, k)
					z0 = maxf(z0, _face_z(q.x, q.y) + 0.0085 + GL_K * q.x * q.x)
		z0 = maxf(z0, _face_z(0.0, 0.006) + 0.0045)
		_cache["gl_z0"] = z0
	return float(_cache["gl_z0"]) - GL_K * x * x


static func _gl3(s: float, t: float, dz := 0.0) -> Vector3:
	var p := _gl_rim(s, t)
	return DC + Vector3(p.x, p.y, _gl_z(p.x) + dz)


static func _gl_n(p: Vector3) -> Vector3:
	return Vector3(2.0 * GL_K * (p.x - DC.x), 0.0, 1.0).normalized()


static func _glasses_mesh() -> ArrayMesh:
	if _cache.has("glasses"):
		return _cache["glasses"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var nseg := 52
	for s: float in [-1.0, 1.0]:
		var cen := DC + Vector3(GL_C.x * s, GL_C.y, _gl_z(GL_C.x * s))
		# the rim: a flattened tube round the lens, broad along the top (a soft brow line), slim under the eye
		b.group()
		b.paint(Color(1, 1, 1, 1), P_FRAME)
		var rings := []
		for i in nseg:
			var t := float(i) / nseg
			var p := _gl3(s, t)
			var tg := (_gl3(s, t + 0.004) - _gl3(s, t - 0.004)).normalized()
			var nz := _gl_n(p)
			var nr := tg.cross(nz).normalized()
			if nr.dot(p - cen) < 0.0:
				nr = -nr
			var th := TAU * t
			var top := smoothstep(-0.15, 0.75, sin(th))
			var wr := 0.0019 + 0.0019 * top
			var dz := 0.0019 + 0.0006 * top
			var ring := []
			for j in 8:
				var an := TAU * j / 8.0
				ring.append(p + nr * (cos(an) * wr + wr * 0.5) + nz * sin(an) * dz)
			rings.append(ring)
		rings.append(rings[0])
		b.tube(rings, false)
		# a gold pin at the outer top corner (the old-style rivets through the front)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		var pin := _gl3(s, 0.115, 0.0022)
		pin += (pin - cen).normalized() * 0.0017
		b.blob(pin, 3, 6, func(d: Vector3) -> Vector3: return d * Vector3(0.0011, 0.0011, 0.0007))
		# the nose pad: a little oval on the side of her nose bridge, on an arm from the rim's inner side
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_FRAME)
		var px := 0.0078 * s
		var py := -0.0035
		var pz := _face_z(px, py)
		var pn := Vector3((_face_z(px - 0.001 * s, py) - _face_z(px + 0.001 * s, py)) / 0.002 * s, 0.0, 1.0).normalized()
		var pad := DC + Vector3(px, py, pz) + pn * 0.0012
		var ax := Vector3(0, 1, 0)
		var aw := ax.cross(pn).normalized()
		b.blob(pad, 4, 8, func(d: Vector3) -> Vector3: return aw * d.x * 0.0024 + ax * d.y * 0.0040 + pn * d.z * 0.0009)
		var r0 := _gl3(s, 0.47, -0.0012)
		var arm := K.spline([r0, r0.lerp(pad, 0.5) + Vector3(0, 0.0012, 0.0012), pad + pn * 0.0007], 8)
		b.round_tube(arm, Vector3.FORWARD, 5, func(_t: float) -> float: return 0.0006, true)
		# the hinge and the temple: from the rim's outer side straight back over her hair at the temple, over the root
		# of her ear and tucked down behind it
		b.group()
		b.paint(Color(1, 1, 1, 0.6), P_FRAME)
		var h0 := _gl3(s, 0.03)
		var hinge := h0 + Vector3(0.003 * s, 0.0, -0.0045)
		var temple := [h0 + Vector3(-0.001 * s, 0.0, 0.0), hinge]
		var dirs := [Vector3(0.94 * s, 0.1, 0.05), Vector3(0.97 * s, 0.09, -0.18), Vector3(0.96 * s, 0.08, -0.3),
				Vector3(0.9 * s, 0.03, -0.44), Vector3(0.8 * s, -0.09, -0.58)]
		var lifts := [0.0045, 0.0033, 0.0023, 0.0019, 0.0016]
		for k in dirs.size():
			temple.append(_over(dirs[k], lifts[k]))
		var path := K.spline(temple, 20)
		var pc := path.size()
		b.sweep(path, Vector3.UP, 6, func(i: int, j: int) -> Vector2:
			var t := float(i) / (pc - 1)
			var an := TAU * j / 6.0
			var hgt := lerpf(0.0034, 0.0018, smoothstep(0.0, 0.3, t))
			return Vector2(cos(an) * 0.0012, sin(an) * hgt), true)
		# the hinge: a gold rivet
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		var hn := Vector3(s, 0.0, 0.2).normalized()
		b.blob(hinge + hn * 0.0012, 4, 8, func(d: Vector3) -> Vector3: return d * 0.0015)
	# the bridge: a keyhole arch over her nose from one rim's inner top to the other's
	b.group()
	b.paint(Color(1, 1, 1, 1), P_FRAME)
	var bl := _gl3(-1.0, 0.39)
	var br := _gl3(1.0, 0.39)
	var mid := DC + Vector3(0.0, maxf(bl.y, br.y) - DC.y + 0.0016, _gl_z(0.0) + 0.0012)
	var bpath := K.spline([bl, (bl + mid) * 0.5 + Vector3(0, 0.0016, 0.0004), mid, (br + mid) * 0.5 + Vector3(0, 0.0016, 0.0004), br], 12)
	b.round_tube(bpath, Vector3.FORWARD, 6, func(_t: float) -> float: return 0.0017, true)
	_grow(b, 0)
	_cache["glasses"] = b.commit()
	return _cache["glasses"]


# The lenses: clear, a faint warm tint toward their edges and a soft sheen across them (their own see-through material).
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
		var n := 40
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
	return K.material("jess_lens", LENS_SHADER, {})


const LENS_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;
void fragment() {
	vec3 n = normalize(NORMAL);
	float fres = pow(1.0 - clamp(abs(dot(n, normalize(VIEW))), 0.0, 1.0), 3.0);
	// a soft diagonal sheen across each lens, and a faint warm edge where the glass is thickest
	float streak = exp(-pow(abs((UV.x * 0.8 + UV.y * 1.6 - 0.03 * sign(UV.x)) / 0.006), 2.0));
	float edge = smoothstep(0.012, 0.026, length((UV - vec2(0.0405 * sign(UV.x), 0.0032)) * vec2(1.0, 1.4)));
	ALBEDO = mix(vec3(0.92, 0.9, 0.86), vec3(0.95, 0.76, 0.5), edge * 0.5);
	ROUGHNESS = 0.05;
	SPECULAR = 0.9;
	ALPHA = clamp(0.04 + 0.07 * edge + 0.3 * fres + 0.14 * streak, 0.0, 0.5);
	EMISSION = vec3(0.1, 0.1, 0.11) * streak;
}
"""


# ---------------- the fire: snorted out of her nostrils (or puffed from her mouth) every 6-12 s ----------------

# Where each jet starts and the way it goes (model space, grown): her left nostril, her right, her mouth.
static func _jets() -> Array:
	if _cache.has("jets"):
		return _cache["jets"]
	var out := []
	for s: float in [1.0, -1.0]:
		var x := 0.0058 * s
		var y := NOSE_Y - 0.0062
		var root := grow(DC + Vector3(x, y, _face_z(x, y) - 0.0015))
		# (Ted, Dec 11: "directed more downward": a dragon's snort, down past her lips, splaying a little; forward enough to
		# clear her lips and chin)
		out.append([root, Vector3(0.3 * s, -0.8, 0.6).normalized()])
	var my := MOUTH_Y - 0.001
	out.append([grow(DC + Vector3(0.006, my, _face_z(0.006, my) - 0.002)), Vector3(0.05, -0.12, 1.0).normalized()])
	_cache["jets"] = out
	return out


# The mesh: six tubes (three flames, three smoke wisps), every vertex AT ONE POINT: FIRE_SHADER places them from UV
# (x: along 0..1, y: round 0..1) and UV2.x (which tube: 0-2 a flame, 3-5 its smoke). Its box says where they can reach.
static func _fire_mesh() -> ArrayMesh:
	if _cache.has("fire"):
		return _cache["fire"]
	var jets := _jets()
	var at: Vector3 = jets[2][0]
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var idx := PackedInt32Array()
	var rings := 14
	var sides := 10
	for tube in 6:
		var base := verts.size()
		for i in rings + 1:
			for j in sides + 1:
				verts.append(at)
				uvs.append(Vector2(float(i) / rings, float(j) / sides))
				uv2s.append(Vector2(float(tube), 0.0))
		for i in rings:
			for j in sides:
				var a := base + i * (sides + 1) + j
				var b := a + 1
				var c := a + sides + 1
				var d := c + 1
				idx.append_array([a, b, d, a, d, c])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	var nrm := PackedVector3Array()
	nrm.resize(verts.size())
	nrm.fill(Vector3(0, 0, 1))
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2s
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = AABB(at + Vector3(-0.12, -0.18, -0.04), Vector3(0.24, 0.4, 0.24))
	_cache["fire"] = m
	return m


static func fire_material() -> ShaderMaterial:
	if not _cache.has("fire_code"):
		var j := _jets()
		var code := FIRE_SHADER
		for i in 3:
			code = code.replace("$R%d" % i, _v3(j[i][0])).replace("$D%d" % i, _v3(j[i][1]))
		_cache["fire_code"] = code
	return K.material("jess_fire", _cache["fire_code"], {})


# The fire's node: its own copy of the material with its own clock (`seed`), so no two Jesses snort together. Looks
# only and local (from the node's id: nothing to match between screens).
class FireClock extends MeshInstance3D:
	func _ready() -> void:
		if material_override is ShaderMaterial:
			var m: ShaderMaterial = material_override.duplicate()
			m.set_shader_parameter("seed", float(absi(hash(get_instance_id())) % 100000) * 0.01)
			material_override = m


# Each burst lives in a 9 s slot, starting 0-3 s into it (so 6-12 s apart): a snort is a jet out of each nostril
# (0.85 s), seven times in ten; else one round puff out of her mouth (0.7 s); the smoke curls up after it (to ~2.3 s).
const FIRE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float seed = 0.0;
uniform float preview = -1.0;   // (a preview tool's frozen moment into a burst; -1 the clock)
const vec3 ROOT[3] = vec3[3]($R0, $R1, $R2);
const vec3 DIR[3] = vec3[3]($D0, $D1, $D2);
const float SLOT = 9.0;
varying float v_t;
varying float v_a;
varying float v_env;
varying float v_smoke;
varying float v_jet;
varying float v_age;

float hh(float n) {
	uint x = uint(int(n) + 1000003);
	x = (x ^ (x >> 16u)) * 2146121005u;
	x = (x ^ (x >> 15u)) * 2221713035u;
	x = x ^ (x >> 16u);
	return float(x) / 4294967295.0;
}
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	float tt = TIME + seed;
	float k = floor(tt / SLOT);
	float sd = floor(seed * 7.0);
	float age = tt - k * SLOT - 3.0 * hh(k * 13.0 + sd);
	bool mouth = hh(k * 13.0 + sd + 5.0) < 0.3;
	if (preview >= 0.0) { age = preview; mouth = false; }
	int tube = int(UV2.x + 0.5);
	int j = tube % 3;
	bool smoke = tube >= 3;
	bool on = (j == 2) == mouth;
	float dur = mouth ? 0.7 : 0.85;
	float env = smoke ? smoothstep(0.3, 0.6, age) * (1.0 - smoothstep(1.2, 2.3, age))
			: smoothstep(0.0, 0.08, age) * (1.0 - smoothstep(dur * 0.5, dur, age));
	float t = UV.x;
	float a = UV.y * 6.2832;
	vec3 d = DIR[j];
	vec3 sv = normalize(cross(d, vec3(0.0, 1.0, 0.0)));
	vec3 uv = cross(sv, d);
	vec3 rad = sv * cos(a) + uv * sin(a);
	vec3 p = ROOT[2];
	if (on && env > 0.002 && age > 0.0) {
		if (!smoke) {
			float L = (mouth ? 0.08 : 0.135) * (0.3 + 0.7 * smoothstep(0.0, 0.14, age));
			float r = mouth ? (0.006 + 0.03 * sqrt(t)) * sqrt(max(1.0 - t * t, 0.0))
					: (0.0024 + 0.017 * pow(max(t, 0.0), 0.6)) * sqrt(max(1.0 - pow(max(t, 0.0), 2.5), 0.0));
			r *= mix(0.45, 1.0, env) * (0.9 + 0.2 * n3(vec3(t * 4.0 - TIME * 9.0, a, float(j) * 5.0)));
			vec3 wob = (sv * sin(t * 9.0 - TIME * 31.0 + float(j)) + uv * cos(t * 7.0 - TIME * 27.0)) * 0.006 * t;
			p = ROOT[j] + d * t * L + wob + vec3(0.0, 1.0, 0.0) * t * t * 0.018 + rad * r;
		} else {
			float rise = max(age - 0.3, 0.0);
			vec3 c = ROOT[j] + d * (0.02 + 0.035 * t) + vec3(0.0, 1.0, 0.0) * (t * 0.075 + rise * 0.05)
					+ sv * sin(t * 5.0 + rise * 2.0 + float(j)) * 0.014 * t;
			float r = (0.005 + 0.02 * t) * (0.6 + 0.4 * smoothstep(0.3, 1.3, age)) * (mouth ? 1.3 : 1.0);
			p = c + rad * r;
		}
	} else {
		env = 0.0;
	}
	VERTEX = p;
	NORMAL = rad;
	v_t = t;
	v_a = UV.y;
	v_env = env;
	v_smoke = smoke ? 1.0 : 0.0;
	v_jet = float(j);
	v_age = age;
}

void fragment() {
	if (v_env < 0.002) { discard; }
	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float n = n3(vec3(v_a * 6.0 + v_jet * 3.0, v_t * 5.0 - TIME * 12.0, v_jet * 7.0));
	if (v_smoke < 0.5) {
		// flame: white-hot at its core and its root, gold, orange, a red edge licking out at its tip
		vec3 hot = vec3(1.0, 0.97, 0.78);
		vec3 mid = vec3(1.0, 0.62, 0.14);
		vec3 cool = vec3(0.9, 0.18, 0.04);
		float heat = clamp(ndv * 1.0 - v_t * 1.05 + 0.4 * (n - 0.5) + 0.25, 0.0, 1.0);
		vec3 col = mix(cool, mid, smoothstep(0.12, 0.5, heat));
		col = mix(col, hot, smoothstep(0.58, 0.92, heat));
		float a = 0.85 * v_env * smoothstep(0.08, 0.6, ndv) * (1.0 - smoothstep(0.45, 1.0, v_t + 0.5 * (n - 0.5)));
		ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2)) * 1.7;
		ALPHA = clamp(a * (0.75 + 0.35 * n), 0.0, 1.0);
	} else {
		// smoke: a soft grey wisp, thinning as it rises
		vec3 col = vec3(0.34, 0.32, 0.31);
		float a = v_env * 0.42 * smoothstep(0.0, 0.6, ndv) * (1.0 - v_t) * smoothstep(0.0, 0.2, v_t) * smoothstep(0.25, 0.7, n + 0.2);
		ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
		ALPHA = clamp(a, 0.0, 1.0);
	}
}
"""


static func material(two_sided: bool, palette := {}, no_shadows := false) -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	for k in palette:
		if PALETTE.has(k):
			params[k + "_col"] = Color(palette[k])
	var head := "shader_type spatial;\nrender_mode diffuse_burley%s%s;\n" % [", cull_disabled" if two_sided else "",
			", shadows_disabled" if no_shadows else ""]
	return K.material("jess_head" + ("2" if two_sided else "") + ("n" if no_shadows else ""), head + _code(), params)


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
	var fr := _pony_frame()
	var code := SHADER.replace("$DC", _v3(DC)).replace("$EYE", "vec2(%.5f, %.5f)" % [EYE.x, EYE.y]).replace("$WEYE", "%.5f" % EYE_W) \
			.replace("$LID", "%.5f" % LID).replace("$PONY_N", _v3(fr[1])).replace("$PONY_E1", _v3(fr[2])).replace("$PONY_E2", _v3(fr[3])) \
			.replace("$NOSE_Y", "%.4f" % NOSE_Y).replace("$MOUTH_Y", "%.4f" % MOUTH_Y).replace("$MOUTH_W", "%.4f" % MOUTH_W) \
			.replace("$SMILE", "%.4f" % SMILE).replace("$SMIRK", "%.4f" % SMIRK).replace("$CHIN_Y", "%.4f" % CHIN_Y) \
			.replace("$PIVOT", _v3(PIVOT)).replace("$GROW", "%.5f" % GROW).replace("$HL_N", str(HAIRLINE.size())) \
			.replace("$HL_A", ", ".join(ha)).replace("$HL_Y", ", ".join(hy))
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col;
uniform vec3 hair_col; uniform vec3 hair_dark_col; uniform vec3 hair_light_col;
uniform vec3 eyes_col; uniform vec3 eyes_ring_col; uniform vec3 amber_col; uniform vec3 brows_col; uniform vec3 lashes_col;
uniform vec3 lids_col; uniform vec3 lips_col; uniform vec3 lips_dark_col; uniform vec3 blush_col;
uniform vec3 gold_col; uniform vec3 scrunchie_col; uniform vec3 scrunchie_dark_col;
uniform vec3 frame_col; uniform vec3 frame_dark_col; uniform vec3 frame_light_col;
varying vec3 rp;
varying float part;
varying vec4 vcol;

const vec3 DC = $DC;
const vec2 EYE = $EYE;
const float EYE_W = $WEYE;
const float LID = $LID;
const float NOSE_Y = $NOSE_Y;
const float MOUTH_Y = $MOUTH_Y;
const float MOUTH_W = $MOUTH_W;
const float SMILE = $SMILE;
const float SMIRK = $SMIRK;
const float CHIN_Y = $CHIN_Y;
const vec3 PIVOT = $PIVOT;
const float GROW = $GROW;
const float HL_A[$HL_N] = float[$HL_N]($HL_A);
const float HL_Y[$HL_N] = float[$HL_N]($HL_Y);
const vec3 PONY_N = $PONY_N;
const vec3 PONY_E1 = $PONY_E1;
const vec3 PONY_E2 = $PONY_E2;

vec3 unit(vec3 v, vec3 fb) { float l2 = dot(v, v); return l2 > 1e-20 ? v * inversesqrt(l2) : fb; }
float at2(float y, float x) { return atan(y, abs(x) < 1e-12 ? 1e-12 : x); }

void vertex() {
	part = CUSTOM0.w;
	// (the neck and the chain: built where they are, not grown)
	bool model_space = (part < 0.5 && COLOR.a < 0.75) || (part > 1.5 && part < 2.5);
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

float smile_y(float x) { float m = clamp(x / MOUTH_W, -1.3, 1.3); return MOUTH_Y + SMILE * m * m + SMIRK * smoothstep(0.15, 1.15, m) * m; }
float bow(float x) { float ax = abs(x); return 0.0012 * exp(-pw((ax - 0.0048) / 0.0036, 2.0)) - 0.0005 * exp(-pw(x / 0.0018, 2.0)); }

// The eye's axis rises toward the outer corner (a feline lift); t -1 at the inner corner .. 1 at the outer.
float tilt(float t) { return 0.0034 * t + 0.0002; }
// Heavy, half-lowered upper lids (bored), flat across the top; the lower lid a gentle curve.
float lid_up(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) + LID * pw(k, 0.55) * (1.0 - 0.12 * t); }
float lid_lo(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) - 0.0056 * pw(k, 0.78) * (1.0 + 0.1 * t); }
// The lid's crease above it, well above the lowered lid.
float crease_y(float t) { float k = max(1.0 - t * t, 0.0); return tilt(t) + 0.0104 + 0.0034 * pw(k, 0.7) + 0.0006 * t; }

// One eye: q from its middle, x toward the outer corner; side 1 her left.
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
		// the white: warm, shaded toward the corners and under the heavy lid; a deep rosy inner corner
		vec3 white = vec3(0.956, 0.971, 0.961) * (1.0 - 0.22 * smoothstep(0.3, 1.0, abs(t)));
		white = mix(white, vec3(0.8, 0.45, 0.45), (1.0 - smoothstep(0.0, 0.0035, abs(q.x + W * 0.93) + abs(q.y - tilt(-1.0)) * 0.6)) * 0.8);
		// (she looks a touch to her left, sidelong: the irises shifted)
		vec2 ic = vec2(0.0016 * side, -0.0006);
		vec2 iq = (q - ic) / vec2(0.0136, 0.0138);
		float r = length(iq);
		float ang = at2(iq.y, iq.x);
		// amber: deeper under the lid, a bright gold ring round the pupil fading out through fine streaks to a dark
		// limbal ring; the pupil a slim upright oval (a demon's)
		vec3 iris = mix(eyes_col * 1.05, eyes_ring_col * 1.3, smoothstep(-0.4, 1.0, iq.y) * 0.45);
		float streak = 0.5 + 0.5 * sin(ang * 33.0 + sin(ang * 5.0) * 2.0);
		float streak2 = n3(vec3(ang * 9.0, r * 6.0, 2.0));
		iris *= 0.8 + 0.26 * streak * smoothstep(0.32, 0.8, r) + 0.12 * streak2;
		float ring = (1.0 - smoothstep(0.3, 0.62, r)) * smoothstep(0.2, 0.3, r);
		iris = mix(iris, amber_col, ring * 0.55);
		iris = mix(iris, eyes_ring_col * 0.55, smoothstep(0.78, 0.98, r));
		float pup = length(iq / vec2(0.44, 1.0));
		iris = mix(iris, vec3(0.02, 0.01, 0.01), 1.0 - smoothstep(0.42, 0.5, pup));
		float in_iris = inside(r - 1.0);
		col = mix(white, iris, in_iris);
		// the heavy lid's warm shadow over the eye
		col *= mix(vec3(1.0), vec3(0.62, 0.48, 0.48), smoothstep(-0.0045, 0.0, q.y - up));
		// catchlights: one up toward the light, a small soft one low
		vec2 g1 = ic + vec2(-0.0032 * side, 0.0028);
		vec2 g2 = ic + vec2(0.0034 * side, -0.0036);
		float glint = inside(length(q - g1) - 0.0018);
		glint = max(glint, inside(length(q - g2) - 0.0007) * 0.6);
		col = mix(col, vec3(1.0), glint * in_iris);
		cov = inside(din);
		wet = cov * (1.0 - 0.85 * smoothstep(-0.0045, 0.0, q.y - up));
	}
	// the upper lash line: a crisp liner along the lowered lid, flicked out into a little wing past the outer corner
	float lw = mix(0.0022, 0.0042, smoothstep(-0.6, 1.0, t));
	float lash = band(q.y - up - lw * 0.42, lw * 0.58) * (1.0 - smoothstep(W * 0.98, W * 1.03, abs(q.x)));
	{
		vec2 a = vec2(W * 0.8, lid_up(0.8) + 0.001);
		vec2 b = vec2(W + 0.0062, tilt(1.0) + 0.0056);
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		lash = max(lash, soft_in(seg_d(q, a, b) - mix(0.0015, 0.0002, hk), 0.0002));
	}
	// lashes: fine strokes curling up and out, longest at the outer corner
	for (int k = 0; k < 7; k++) {
		float tk = -0.1 + 0.17 * float(k);
		vec2 a = vec2(tk * W, lid_up(tk) + 0.0014);
		vec2 dir = normalize(vec2(0.45 + 0.75 * max(tk, 0.0), 1.0));
		float len = 0.0020 + 0.0018 * smoothstep(-0.1, 0.95, tk);
		vec2 b = a + dir * len;
		vec2 m = (a + b) * 0.5 + vec2(dir.y, -dir.x) * -0.0004;
		float hk = clamp(dot(q - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		float d = min(seg_d(q, a, m), seg_d(q, m, b));
		lash = max(lash, inside(d - mix(0.00055, 0.0001, hk)) * 0.95);
	}
	// the lower lash line: soft, on the outer two thirds
	float low_line = band(q.y - lo + 0.0004, 0.00045) * smoothstep(-0.5, 0.4, t) * (1.0 - smoothstep(W * 0.95, W * 1.02, abs(q.x))) * 0.6;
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
	// soft contour: the sides of the face, under the cheekbones, the temples, along the jaw
	c *= 1.0 - 0.045 * smoothstep(0.06, 0.1, ax) * smoothstep(0.02, -0.08, f.y) * smoothstep(0.02, 0.06, p.z - DC.z);
	c *= 1.0 - 0.04 * smoothstep(0.072, 0.1, ax) * smoothstep(0.02, 0.06, f.y);
	// (contour under the cheekbone: fainter, and lower)
	c *= 1.0 - 0.035 * gs(vec2(ax - 0.072, f.y + 0.03), vec2(0.02, 0.014));
	// (a touch deeper toward the jaw's line and under it, so the jaw reads against the neck)
	c *= 1.0 - 0.06 * smoothstep(-0.075, -0.1, f.y) * smoothstep(0.02, 0.05, ax);
	// light: the forehead, the bridge of the nose, high on the cheekbones, the bow of the lip, the chin
	c = mix(c, c * 1.07 + vec3(0.035, 0.022, 0.02), gs(vec2(f.x, f.y - 0.058), vec2(0.03, 0.022)) * 0.4);
	c = mix(c, c * 1.08 + vec3(0.035, 0.025, 0.022), gs(vec2(f.x, f.y + 0.006), vec2(0.0034, 0.022)) * 0.45);
	c = mix(c, c * 1.07 + vec3(0.035, 0.022, 0.02), gs(vec2(f.x, f.y - NOSE_Y), vec2(0.0035, 0.003)) * 0.4);
	// (the cheekbone's light: small and high, out on the bone)
	c = mix(c, c * 1.08 + vec3(0.04, 0.026, 0.022), gs(vec2(ax - 0.064, f.y + 0.004), vec2(0.014, 0.005)) * 0.35);
	c = mix(c, c * 1.05 + vec3(0.025), gs(vec2(f.x, f.y - CHIN_Y + 0.003), vec2(0.012, 0.008)) * 0.35);
	// a deeper flush (her makeup) high on the cheekbones, out on the bone (not under the eyes), and the tip of the nose
	float bl = gs(vec2(ax - 0.062, f.y + 0.007), vec2(0.02, 0.011));
	c = mix(c, c * 1.04 + vec3(0.05, 0.01, 0.0), bl * 0.4);
	c = mix(c, blush_col, gs(vec2(f.x, f.y - NOSE_Y - 0.002), vec2(0.006, 0.004)) * 0.08);
	c = mix(c, blush_col, gs(vec2(f.x, f.y - CHIN_Y), vec2(0.014, 0.01)) * 0.06);
	// a faint sheen: high on the cheekbones, down the bridge and on the tip of the nose
	float sheen = gs(vec2(ax - 0.064, f.y + 0.004), vec2(0.014, 0.006)) + gs(vec2(f.x, f.y + 0.01), vec2(0.004, 0.02))
			+ gs(vec2(f.x, f.y - NOSE_Y), vec2(0.0045, 0.0035));
	sheen = clamp(sheen, 0.0, 1.0);
	rough = mix(rough, 0.3, sheen);
	spec = mix(spec, 0.62, sheen);
	// the nose: the sides of the bridge softly shaded, a shade under the tip, the nostrils barely there
	c *= 1.0 - 0.07 * gs(vec2(ax - 0.0078, f.y + 0.004), vec2(0.0035, 0.02)) * smoothstep(NOSE_Y - 0.002, NOSE_Y + 0.01, f.y);
	c *= 1.0 - 0.1 * gs(vec2(f.x, f.y - NOSE_Y + 0.0092), vec2(0.0075, 0.0022));
	c = mix(c, c * vec3(0.55, 0.4, 0.42), soft_in(length((vec2(ax, f.y) - vec2(0.0058, NOSE_Y - 0.0064)) / vec2(0.0022, 0.0010)) - 1.0, 0.25) * 0.35);
	c *= 1.0 - 0.07 * gs(vec2(ax - 0.0118, f.y - NOSE_Y + 0.0026), vec2(0.0018, 0.0036));
	// the eyes' surroundings: smoky plum on the heavy lids, deepest at the outer corner, up into the crease; light under
	// the brow; a soft shade under the eye
	vec2 q = vec2(ax - EYE.x, f.y - EYE.y);
	float lt = clamp(q.x / EYE_W, -1.0, 1.0);
	float cy = crease_y(lt);
	float on_lid = smoothstep(0.0, 0.0006, q.y - lid_up(lt)) * (1.0 - smoothstep(cy - 0.0006, cy + 0.0026, q.y)) * (1.0 - smoothstep(1.02, 1.3, abs(q.x / EYE_W - 0.05)));
	c = mix(c, lids_col, on_lid * mix(0.42, 0.78, smoothstep(-0.6, 1.0, lt)));
	float crease = band(q.y - cy, 0.0007) * (1.0 - smoothstep(0.55, 1.05, abs(lt - 0.05))) * (1.0 - smoothstep(0.95, 1.05, abs(q.x / EYE_W)));
	c = mix(c, lids_col * 0.6, crease * 0.5);
	float smoke = gs(vec2(q.x - EYE_W * 0.98, q.y - 0.004), vec2(0.009, 0.006));
	c = mix(c, lids_col * 0.75, smoke * 0.45);
	c = mix(c, c * 1.07 + vec3(0.035, 0.025, 0.022), gs(vec2(q.x - 0.004, q.y - 0.0205), vec2(0.016, 0.0042)) * 0.4);
	c *= 1.0 - 0.08 * gs(vec2(q.x + 0.002, q.y - lid_lo(lt) + 0.005), vec2(0.016, 0.003));
	// brows: honey brown, softly angled; her left one cocked high and sharply arched ("oh, really?"), her right flat,
	// low, its inner end drawn down a touch (the skeptical half)
	vec2 bq = vec2(ax - EYE.x - 0.0012, f.y - EYE.y - 0.0245 - (side > 0.0 ? 0.0064 : -0.0016));
	float bt = bq.x / 0.0268;
	if (side < 0.0) { bq.y += 0.0014 * smoothstep(0.3, -0.9, bt); }
	float arch = (side > 0.0 ? 0.0102 : 0.0022) * exp(-pw((bt - 0.38) / 0.75, 2.0)) - 0.0028 * smoothstep(0.55, 1.1, bt);
	float by = bq.y - arch;
	float bw = mix(0.0044, 0.0010, smoothstep(-0.3, 1.05, bt)) * (0.72 + 0.28 * smoothstep(-1.08, -0.6, bt));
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
	brow *= 0.72 + 0.28 * hairs;
	brow *= mix(0.72, 0.98, smoothstep(-0.95, -0.35, bt)) * mix(1.0, 0.82, smoothstep(0.55, 1.0, bt));
	c = mix(c, mix(brows_col * 1.4, brows_col * 0.8, hairs), clamp(brow, 0.0, 1.0) * 0.94);
	float wet;
	vec4 e = eye(q, side, wet, emit);
	c = mix(c, e.rgb, e.a);
	rough = mix(rough, 0.16, wet);
	spec = mix(spec, 0.5, wet);
	// the lips: berry, the upper a shade deeper, a soft sheen on the lower; closed, level but for her left corner
	float mx = f.x / MOUTH_W;
	float my = smile_y(f.x);
	float k = max(1.0 - mx * mx, 0.0);
	float top = my + 0.0008 + 0.0039 * pw(k, 0.42) + bow(f.x);
	float bot = my - 0.0080 * pw(k, 0.55);
	float upper = soft_in(f.y - top, 0.00025) * step(my, f.y) * smoothstep(1.06, 0.9, abs(mx));
	float lower = soft_in(bot - f.y, 0.0003) * step(f.y, my) * smoothstep(1.0, 0.82, abs(mx));
	c = mix(c, c * 1.06 + vec3(0.035, 0.03, 0.025), band(f.y - top - 0.0005, 0.00045) * smoothstep(0.85, 0.2, abs(mx)) * 0.4);
	vec3 lu = mix(lips_col * 0.88, lips_dark_col, smoothstep(my + 0.0018, my, f.y) * 0.45);
	vec3 ll = mix(lips_col * 1.04, lips_dark_col, smoothstep(my - 0.0018, my, f.y) * 0.4);
	ll = mix(ll, lips_col * 0.8, smoothstep(bot + 0.0016, bot, f.y) * 0.4);
	c = mix(c, lu, upper * 0.92);
	c = mix(c, ll, lower * 0.9);
	c = mix(c, vec3(1.0, 0.85, 0.88), gs(vec2(f.x + 0.003, f.y - my + 0.0036), vec2(0.0055, 0.0013)) * 0.3 * lower);
	c = mix(c, lips_dark_col * 0.8, band(f.y - my, 0.00038 + 0.0002 * smoothstep(0.6, 1.0, abs(mx))) * step(abs(mx), 1.04) * 0.85);
	vec2 cq = vec2(ax - MOUTH_W, f.y - smile_y(MOUTH_W * side));
	c = mix(c, lips_dark_col, inside(length(cq / vec2(1.0, 1.5)) - 0.0010) * 0.55);
	// (the smirk's little dimple at her left corner)
	c *= 1.0 - (side > 0.0 ? 0.1 : 0.05) * gs(vec2(ax - MOUTH_W - 0.0028, f.y - smile_y(MOUTH_W * side) - 0.0012 * side), vec2(0.0022, 0.003));
	c *= 1.0 - 0.06 * gs(vec2(f.x, f.y - my + 0.0128), vec2(0.011, 0.0022));
	if (lower > 0.4) { rough = 0.28; spec = 0.58; }
	if (upper > 0.4) { rough = 0.36; spec = 0.5; }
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
	vec3 vv = unit(-VERTEX, vec3(0.0, 0.0, 1.0));
	vec3 lv = unit((VIEW_MATRIX * vec4(0.3, 0.9, 0.35, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
	if (part < 0.5) {
		// her skin: warm demon red, as her body draws it (hell_receptionist.gd), a warm fill on the side from the sun
		// (her neck is the face's skin, its warm fill too, all the way down to her choker, which hides where the body's
		// skin takes over (model y ~1.92): easing to the body's fill up the neck drew a dull mauve band in shade)
		float nk = 1.0 - smoothstep(1.935, 1.95, rp.y);
		c = skin_col * (0.98 + 0.03 * n3(rp * 140.0));
		back = vec3(0.42, 0.3, 0.3);
		if (vcol.a > 0.4 && vcol.a < 0.6) {
			// (the neck takes no shadows. Its skin is the face's own tone all the way down to the chest (Ted, Dec 9: the
			// jaw's shade painted here before, (0.86, 0.74, 0.7) deep, read as a darker, more orange band than both the face
			// and the chest, ending in a line where the body's skin takes over): only a soft, light, neutral shade just
			// under the jaw, from model y ~1.96 up (the body's skin takes over at ~1.93 .. 1.95))
			float my = PIVOT.y + (rp.y - PIVOT.y) * GROW;
			float sh = smoothstep(1.962, 1.992, my) * (0.45 + 0.55 * smoothstep(-0.03, 0.03, q.z));
			c *= mix(vec3(1.0), vec3(0.93, 0.9, 0.89), sh);
		}
		if (vcol.a > 0.95 && q.y > -0.175 && q.z > 0.02 && abs(q.x) < 0.135) {
			c = face(c, rp, rough, spec, emit);
		}
		if (vcol.a > 0.85 && vcol.a < 0.95) {
			// an ear: a deeper red in its bowl and toward its point
			vec3 eq = q - vec3(sign(q.x) * 0.1125, -0.008, -0.026);
			c *= 1.0 - 0.1 * smoothstep(0.004, 0.0, abs(q.x) - 0.1185) * smoothstep(0.03, 0.0, length(eq.yz));
			c = mix(c, blush_col * 0.9, smoothstep(0.0, 0.02, eq.y) * 0.25);
		}
		if (q.y < -0.1 && vcol.a > 0.75) {
			c *= 1.0 - 0.14 * smoothstep(-0.215, -0.165, q.y) * smoothstep(-0.115, -0.15, q.y) * smoothstep(-0.02, 0.04, q.z) * (1.0 - nk) * smoothstep(1.936, 1.956, rp.y);
		}
		if (q.y > -0.14) {
			float az = at2(q.x, q.z);
			float line = hairline(az);
			float wisp = n3(vec3(az * 90.0, q.y * 400.0, 3.0));
			float hl = smoothstep(line - 0.008, line + 0.002, q.y + 0.0006 * (wisp - 0.5));
			c = mix(c, mix(c, hair_dark_col, 0.6), hl * hl * 0.55);
			// (a soft shade along under her hairline)
			c *= 1.0 - 0.1 * smoothstep(line - 0.028, line - 0.002, q.y) * (1.0 - hl);
		}
		// under her jaw and chin: darker, turned from the light
		vec3 wn = (INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz;
		c *= 1.0 - 0.14 * smoothstep(-0.2, -0.75, wn.y) * (1.0 - nk);
		c = mix(c, c * vec3(1.05, 0.95, 1.0) + vec3(0.03, 0.0, 0.03), fres * 0.3 * (1.0 - nk));
		rough = mix(rough, 0.55, nk);
		spec = mix(spec, 0.4, nk);
		rim = 0.15 * (1.0 - nk);
	} else if (part < 2.5) {
		// blonde: on her head the strands flow up and back to the tie (lines from the tie's axis);
		// on the ponytail they run along it
		vec3 hc;
		float shine = 0.0;
		float fine;
		vec3 tf;
		if (part < 1.5) {
			vec3 nq = unit(q, vec3(0.0, 1.0, 0.0));
			vec3 pr = nq - PONY_N * dot(nq, PONY_N);
			float lon = at2(dot(pr, PONY_E2), dot(pr, PONY_E1));
			float latb = dot(nq, PONY_N);
			float s1 = lon / 6.2832 * 280.0;
			float g1 = h3(vec3(floor(s1), 2.0, 5.0)) * (0.8 + 0.2 * sin(fract(s1) * 3.1416));
			float g2 = h3(vec3(floor(s1 * 2.3 + 0.5), 9.0, 3.0));
			float fw = fwidth(s1);
			g1 = mix(g1, 0.5, smoothstep(0.3, 0.9, fw));
			g2 = mix(g2, 0.5, smoothstep(0.15, 0.45, fw));
			fine = 0.65 * g1 + 0.35 * g2;
			hc = mix(hair_dark_col, hair_col, 0.8) * (0.66 + 0.55 * fine);
			// combed sections: broad soft ridges swept from her hairline up and back to the tie, catching the light
			float sc = lon / 6.2832 * 26.0 + 0.35 * sin(latb * 7.0);
			float ridge = 0.5 + 0.5 * cos(sc * 6.2832);
			ridge = mix(ridge, 0.5, smoothstep(0.2, 0.6, fwidth(sc)));
			hc *= 0.78 + 0.42 * ridge;
			fine = mix(fine, fine * (0.6 + 0.8 * ridge), 0.6);
			float hl0 = hairline(at2(q.x, q.z));
			// (a soft front edge: the fine hairs there let a little of her skin through, no hard fringe line)
			hc = mix(hc, mix(hair_col, skin_col * 0.5, 0.4), (1.0 - smoothstep(0.0, 0.008, q.y - hl0)) * 0.55);
			// (the crown, where they part from: a little shade)
			hc *= 1.0 - 0.12 * smoothstep(0.9, 0.98, latb);
			tf = strand_dir(VERTEX, nv, latb);
		} else {
			// the long hair down her back: fine strands down it (wandering a little with the waves), the locks' ridges
			// lit and their valleys shaded (COLOR.b), a slow tone across it (COLOR.r), lighter toward the ends
			float along = UV.y;
			float s = UV.x * 190.0;
			float wob = 0.3 * sin(along * 7.0) + 0.1 * sin(along * 17.0 + 1.3);
			float sw = s + wob * 0.25;
			float si = floor(sw);
			float sf = fract(sw);
			float sv = mix(h3(vec3(si, 8.5, 1.0)), h3(vec3(si + 1.0, 8.5, 1.0)), smoothstep(0.75, 1.0, sf)) * (0.82 + 0.18 * sin(sf * 3.1416));
			float g1 = mix(sv, 0.5, smoothstep(0.3, 0.9, fwidth(s)));
			float g2 = h3(vec3(floor(s * 2.0 - wob * 0.4), 3.0, 4.0));
			g2 = mix(g2, 0.5, smoothstep(0.15, 0.45, fwidth(s * 2.0)));
			fine = 0.65 * g1 + 0.35 * g2;
			float expo = mix(0.45, 1.0, vcol.b);
			hc = mix(hair_dark_col, hair_col, 0.55 + 0.45 * expo) * (0.91 + 0.12 * vcol.r);
			hc *= (0.86 + 0.22 * fine) * mix(0.74, 1.0, expo);
			hc = mix(hc, hair_light_col * 0.92, 0.22 * smoothstep(1.7, 1.38, rp.y));
			// (the sheen runs down the hair: its own downward direction on the surface)
			vec3 dn = (VIEW_MATRIX * (MODEL_MATRIX * vec4(0.0, -1.0, 0.0, 0.0))).xyz;
			tf = unit(dn - nv * dot(dn, nv), strand_dir(VERTEX, nv, along));
		}
		shine = (kk(tf, nv, vv, lv, -0.05, 70.0) * 0.75 + kk(tf, nv, vv, lv, 0.08, 18.0) * 0.3) * (0.75 + 0.5 * fine);
		hc += hair_light_col * shine * 0.6;
		c = min(hc, vec3(1.0, 0.94, 0.78));
		rough = 0.62;
		spec = 0.08;
		back = hair_col * 0.25;
		rim = 0.3;
	} else if (part < 3.5) {
		// the scrunchie: red velvet, deep in its folds, a soft pale sheen where it turns from the eye
		float fold = 0.5 + 0.5 * sin(UV.y * 6.2832 * 11.0 + UV.x * 3.0);
		c = mix(scrunchie_dark_col, scrunchie_col, 0.45 + 0.55 * fold) * (0.94 + 0.08 * n3(rp * 2500.0));
		c = mix(c, scrunchie_col * 1.35 + vec3(0.08, 0.02, 0.03), fres * 0.55);
		rough = 0.85;
		spec = 0.2;
		rim = 0.35;
		back = scrunchie_col * 0.2;
	} else if (part < 4.5) {
		// the hoops (and the glasses' pins and rivets): polished gold
		c = gold_col * (0.75 + 0.45 * fres);
		metal = 0.6;
		rough = 0.22;
		spec = 0.7;
	} else {
		// her glasses: honey tortoiseshell, glossy; dark brown mottles drifting through clear amber, lit from within
		float m = n3(rp * vec3(85.0, 150.0, 85.0)) * 0.6 + n3(rp * vec3(240.0, 400.0, 240.0) + 3.0) * 0.4;
		float spot = 1.0 - smoothstep(0.4, 0.66, m);
		c = mix(frame_col, frame_dark_col, spot * 0.9);
		c = mix(c, frame_light_col, smoothstep(0.7, 0.86, m) * 0.55);
		c *= vcol.a > 0.8 ? 1.0 : 0.92;
		c = mix(c, frame_light_col * 1.1, fres * 0.25);
		rough = 0.14;
		spec = 0.6;
		rim = 0.15;
		back = frame_col * (1.0 - spot) * 0.35;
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
