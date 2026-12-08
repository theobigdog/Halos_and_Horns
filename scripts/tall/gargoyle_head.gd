# The Cathedral Gargoyle's head (the Stained-glass Saint / Cathedral Gargoyle pair, Dec 7 night), and the stone shader
# every part of him is painted with. An ORIGINAL design (the SDXL concepts in tools/previews/concepts/saint/gargoyle_*
# were mood only): a weathered limestone gargoyle come to life, cheeky and lovable rather than scary.
#   - a broad, squat frog-like head: flat-topped cranium, wide jowls, round cheeks pushed up by the grin;
#   - a huge cheeky grin from cheek to cheek, its corners curling up, full of blunt stone TEETH (real geometry, two
#     rows, a little fang either side); standing about the jaw drops now and then (scripts/mouth_rig.gd sets
#     `mouth_open` on his own material copy: the vertex shader turns the face below the grin and the lower teeth);
#   - a heavy carved brow ridge, his left brow cocked higher (the cheek of him), a snub pug nose with flared nostrils;
#   - round eyeballs deep in their sockets glowing a faint amber, the stone lids half down (a mischievous squint) and
#     blinking now and then (in the shader, from TIME);
#   - pointed bat ears, cupped, carved with ribs;
#   - his crown (gargoyle.gd's CROWN): curled stone ram horns, a moss tuft and a tiny white flower growing on the left.
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left), skinned by the Bag. One shader (SHADER)
# paints stone, moss, lichen, cracks, chisel marks and carvings from the REST position (CUSTOM0.xyz), part id
# (CUSTOM0.w), COLOR and UVs, and the rest NORMAL (CUSTOM1.xyz, added by finish()): moss grows on what faces up at
# rest and in the carvings' grooves. Lattice noise uses an integer hash (never the sin hash).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const StoneGLSL = preload("res://scripts/stone_glsl.gd")

# (set low and forward: his head sits down between his shoulders, thrust out over his hunch)
const HEAD_C := Vector3(0.0, 2.04, 0.1)
const HEAD_R := Vector3(0.158, 0.14, 0.15)

# Colours as seen (the shader turns them linear).
const PALETTE := {
	"stone": "#b4b1a7", "stone_dark": "#7b7973", "stone_light": "#dcd8cc",
	"moss": "#7d8f3f", "moss_dark": "#3c4a22", "lichen": "#c2bf96", "lichen2": "#c8a878",
	"eye": "#e8862a", "eye_hot": "#ffd27a", "mouth": "#1b1714", "tooth": "#cdc7b6", "claw": "#56554f",
	"petal": "#fbf6ee", "bloom": "#ffc93a", "ember": "#ff7a10",
}

# Part ids (CUSTOM0.w)
const P_STONE := 0.0       # the body (COLOR.a 1)
const P_FACE := 1.0        # the head's stone: the face painted on it
const P_TOOTH := 2.0       # COLOR.a 1 the upper row, 0.5 the lower (goes with the jaw)
const P_EYE := 3.0
const P_CLAW := 4.0
const P_HORN := 5.0
const P_MOSS := 6.0        # a moss tuft (geometry)
const P_PETAL := 7.0
const P_BLOOM := 8.0
const P_CARVE := 9.0       # carved trim: the mantle's leaves, the girdle, the spine's knobs
const P_EAR := 10.0
const P_TAIL := 11.0

# The face's features (from HEAD_C).
const EYE := Vector2(0.052, 0.03)
const EYE_R := 0.019
const MOUTH_Y := -0.058        # the grin's middle at the centre
const MOUTH_K := 3.0           # how fast it rises toward the corners (y += K x^2)
const MOUTH_W := 0.128         # its half width
const MOUTH_H := 0.016         # the slot's half height at the middle
const MOUTH_D := 0.03          # how deep the slot is cut
const NOSE_Y := -0.014
const EAR_ROOT := Vector3(0.142, 0.022, -0.022)

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, mat: ShaderMaterial) -> void:
	K.put(sk, "Gargoyle_Head", head_mesh(), mat)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	head_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in (_cache["head_pts"] as PackedVector3Array):
		if p.y > HEAD_C.y - 0.08:
			out.append(to_bone * p)
	_cache["hull"] = out
	return out


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


static func grin_y(x: float) -> float:
	return MOUTH_Y + MOUTH_K * x * x


static func grin_h(x: float) -> float:
	return MOUTH_H * pow(maxf(1.0 - pow(x / MOUTH_W, 2.0), 0.0), 0.6)


# n + 1 values from lo to hi, spaced 1 / dens(value) apart (amari_head.gd's).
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


# A grid of rows (each a closed loop if wrap) with ONE winding for all of it, chosen by a vote of its quads against
# out(p) (the Bag's grid picks each quad's winding by that test alone, and the grin's slot walls, facing up or down,
# came out flipped at random: holes).
static func grid_fixed(b, rows: Array, out: Callable, wrap := true) -> void:
	var n: int = rows[0].size()
	var base: int = b.v.size()
	for i in rows.size():
		for j in n:
			b.add(rows[i][j], Vector2(float(j) / maxf(n - 1, 1), float(i) / maxf(rows.size() - 1, 1)))
	var cols := n if wrap else n - 1
	var vote := 0.0
	for i in rows.size() - 1:
		for j in cols:
			var j2 := (j + 1) % n
			var a: Vector3 = rows[i][j]
			var bb: Vector3 = rows[i][j2]
			var c: Vector3 = rows[i + 1][j2]
			var o: Vector3 = out.call((a + bb + c) / 3.0)
			vote += signf((bb - a).cross(c - a).dot(o)) * (bb - a).cross(c - a).length()
	for i in rows.size() - 1:
		for j in cols:
			var j2 := (j + 1) % n
			var a := base + i * n + j
			var bb := base + i * n + j2
			var c := base + (i + 1) * n + j2
			var d := base + (i + 1) * n + j
			if vote > 0.0:
				b.idx.append_array([a, c, bb, a, d, c])
			else:
				b.idx.append_array([a, bb, c, a, c, d])


# K.Bag.blob with grid_fixed.
static func blob_fixed(b, c: Vector3, lat: int, lon: int, surf: Callable) -> void:
	var rows := []
	for i in lat + 1:
		var th := PI * float(i) / lat
		var row := []
		for j in lon:
			var ph := TAU * float(j) / lon
			row.append(c + surf.call(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))))
		rows.append(row)
	grid_fixed(b, rows, func(p: Vector3) -> Vector3: return p - c, true)


# A mesh with its rest normals copied into CUSTOM1 (the shader's moss reads which way a surface faced at rest).
static func finish(m: ArrayMesh) -> ArrayMesh:
	var arr := m.surface_get_arrays(0)
	var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c1 := PackedFloat32Array()
	c1.resize(nrm.size() * 4)
	for i in nrm.size():
		c1[i * 4] = nrm[i].x
		c1[i * 4 + 1] = nrm[i].y
		c1[i * 4 + 2] = nrm[i].z
		c1[i * 4 + 3] = 1.0
	arr[Mesh.ARRAY_CUSTOM1] = c1
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var out := ArrayMesh.new()
	if arr[Mesh.ARRAY_BONES] == null:
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	else:
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt)
	return out


# ---------------- the head's surface ----------------

# The head the way `d` points (from HEAD_C), without the grin's slot (teeth and eyes sit against this).
static func _base_r(d: Vector3) -> Vector3:
	var p := d * HEAD_R
	var front := smoothstep(-0.3, 0.7, d.z)
	var back := smoothstep(0.1, -0.7, d.z)
	# a low, flat-topped cranium, narrowing a little over the temples; the back of the head round
	p.y *= 0.82 if d.y > 0.0 else 1.0
	p.y *= 1.0 - 0.12 * smoothstep(0.5, 0.95, d.y)
	p.x *= 1.0 - 0.08 * smoothstep(0.15, 0.8, d.y)
	p.z *= 1.0 - 0.1 * back
	# a frog's broad jaw: the lower head wider than the cranium, a flat underside, a soft U of a chin
	var low := smoothstep(0.1, -0.8, d.y)
	p.x *= 1.0 + 0.2 * low * (1.0 - 0.6 * smoothstep(-0.7, -0.98, d.y))
	p.y *= 1.0 - 0.12 * smoothstep(-0.5, -0.95, d.y)
	p.z *= 1.0 - 0.22 * smoothstep(-0.45, -0.95, d.y) * (1.0 - front)
	if d.z > 0.0:
		var f := smoothstep(0.05, 0.6, d.z)
		var x := p.x
		var y := p.y
		var ax := absf(x)
		var z := 0.0
		# the whole lower face, cheek to cheek, thrust forward as one broad muzzle (the grin runs across all of it)
		z -= 0.01 * smoothstep(0.03, 0.1, y)
		z += 0.046 * smoothstep(0.02, -0.035, y) * smoothstep(0.175, 0.1, ax) * smoothstep(-0.15, -0.105, y)
		# a heavy carved brow ridge jutting over the eyes: his left cocked higher (+x), a notch over the nose
		var cock := 0.01 * smoothstep(0.0, 0.09, x)
		var yb := 0.062 + cock + 0.12 * (ax - 0.05) * (ax - 0.05) - 0.006 * g(x, 0.02)
		z += 0.052 * g(y - yb, 0.02) * smoothstep(0.155, 0.105, ax) * (1.0 - 0.3 * g(x, 0.012))
		# deep sockets under it: the small eyes sit far in, in shadow
		z -= 0.036 * g2(ax - EYE.x, y - EYE.y - cock * 0.5, 0.026, 0.022)
		# a broad flat snout pad with flared nostrils
		z += 0.012 * g(x, 0.02) * smoothstep(0.05, 0.0, y) * smoothstep(NOSE_Y - 0.01, 0.0, y)
		z += 0.032 * g2(x, y - NOSE_Y, 0.032, 0.019)
		z += 0.014 * (g2(x - 0.024, y - NOSE_Y + 0.006, 0.013, 0.01) + g2(x + 0.024, y - NOSE_Y + 0.006, 0.013, 0.01))
		p.x += signf(x) * 0.006 * g2(ax - 0.034, y - NOSE_Y + 0.005, 0.01, 0.01) * f
		# round cheeks pushed up by the grin's corners
		z += 0.026 * g2(ax - 0.104, y + 0.004, 0.032, 0.026)
		p.x += signf(x) * 0.012 * g2(ax - 0.12, y + 0.01, 0.03, 0.03) * f
		# the chin: broad, soft, under a thick lower lip
		z += 0.018 * g2(x, y + 0.104, 0.075, 0.02)
		p.z += z * f
	return p


# The grin's slot at (x, y) (from HEAD_C): 0 outside .. 1 fully in it, and the lip rolled round it.
static func _slot(x: float, y: float) -> Vector2:
	var ax := absf(x)
	if ax > MOUTH_W + 0.012:
		return Vector2.ZERO
	var hh := grin_h(x) + 0.001
	var dy := absf(y - grin_y(x))
	var in_m := (1.0 - smoothstep(hh - 0.004, hh + 0.001, dy)) * smoothstep(MOUTH_W + 0.004, MOUTH_W - 0.01, ax)
	var lip := exp(-pow((dy - hh - 0.005) / 0.0058, 2.0)) * smoothstep(MOUTH_W + 0.012, MOUTH_W - 0.004, ax)
	return Vector2(in_m, lip)


static func _head_r(d: Vector3) -> Vector3:
	var p := _base_r(d)
	if d.z > 0.2:
		var f := smoothstep(0.2, 0.6, d.z)
		var s := _slot(p.x, p.y)
		p.z += (0.0075 * s.y - MOUTH_D * s.x) * f
		# the corners tucked into dimples
		var cx := absf(p.x) - MOUTH_W - 0.004
		p.z -= 0.004 * g2(cx, p.y - grin_y(MOUTH_W), 0.008, 0.01) * f
	return p


# The head's surface at face position (x, y) (from HEAD_C), base or with the slot.
static func surface_at(x: float, y: float, slot := false) -> Vector3:
	var d := Vector3(x / HEAD_R.x, y / HEAD_R.y, 0.0)
	d.z = sqrt(maxf(0.04, 1.0 - d.x * d.x - d.y * d.y))
	d = d.normalized()
	# (a few steps so the point found is at x, y, not where the ray left)
	for i in 6:
		var p := _head_r(d) if slot else _base_r(d)
		var ex := x - p.x
		var ey := y - p.y
		d = (d + Vector3(ex / HEAD_R.x, ey / HEAD_R.y, 0.0)).normalized()
	return HEAD_C + (_head_r(d) if slot else _base_r(d))


# ---------------- his build ----------------
# The men's figure made into a chunky, crouchy gargoyle by moving every point built on it through one smooth field
# (gargoyle.gd builds the body, mantle and girdle on the figure's surfaces, then bulks them; weights stay those of the
# figure's own points, so he bends exactly as it does): a deep barrel chest and a little round belly, broad high
# shoulders and a short thick neck, a forward hunch, big contoured arms (deltoids, thick forearms, paws), haunch-like
# thighs and high calves; limbs squared off into carved planes.
const HUNCH := 0.07
# along the arm (x from the middle): how much fatter
const ARM_F := [[0.17, 1.0], [0.28, 1.55], [0.4, 1.66], [0.52, 1.46], [0.63, 1.34], [0.74, 1.82], [0.86, 1.78], [0.95, 1.42],
		[1.0, 1.68], [1.2, 1.72]]
# down the leg (y): [y, out, in, front, back]
const LEG_F := [[0.0, 1.55, 1.35, 1.5, 1.35], [0.1, 1.45, 1.28, 1.4, 1.32], [0.2, 1.35, 1.15, 1.25, 1.45], [0.38, 1.5, 1.15, 1.25, 1.85],
		[0.5, 1.48, 1.15, 1.25, 1.7], [0.62, 1.38, 1.1, 1.35, 1.35], [0.75, 1.75, 1.14, 1.55, 1.65], [0.9, 1.85, 1.14, 1.6, 1.75],
		[1.05, 1.6, 1.08, 1.4, 1.6], [1.2, 1.3, 1.0, 1.2, 1.2]]

static var _zct := PackedFloat32Array()


static func _tab(t: Array, x: float, col: int) -> float:
	if x <= float(t[0][0]):
		return t[0][col]
	for i in t.size() - 1:
		var x1: float = t[i + 1][0]
		if x <= x1:
			var x0: float = t[i][0]
			return lerpf(t[i][col], t[i + 1][col], (x - x0) / (x1 - x0))
	return t[t.size() - 1][col]


# The trunk's middle (front to back) at height y, the neck's above.
static func _zc(y: float) -> float:
	if _zct.is_empty():
		_zct.resize(121)
		for i in 121:
			var yy := clampf(0.9 + 0.01 * i, M.CROTCH_Y + 0.005, M.TOP_Y - 0.005)
			_zct[i] = 0.5 * (M.torso_point(yy, PI * 0.5).z + M.torso_point(yy, -PI * 0.5).z)
	var f := clampf((y - 0.9) / 0.01, 0.0, 119.999)
	var i := int(f)
	var zc := lerpf(_zct[i], _zct[i + 1], f - i)
	return lerpf(zc, M.neck_zc(clampf(y, 1.84, 2.04)), smoothstep(1.86, 1.95, y))


static func hunch(y: float) -> float:
	return HUNCH * smoothstep(1.45, 1.95, y)


static func _torso_f(p: Vector3) -> Vector3:
	var y := p.y
	var zc := _zc(y)
	var dz := p.z - zc
	var sx := 1.16 + 0.14 * g(y - 1.36, 0.18) + 0.06 * g(y - 1.72, 0.1) + 0.1 * smoothstep(1.87, 1.96, y)
	var sz := (1.15 + 0.38 * g(y - 1.66, 0.13) + 0.5 * g(y - 1.3, 0.12)) if dz > 0.0 else (1.12 + 0.3 * g(y - 1.72, 0.14) + 0.15 * g(y - 1.05, 0.08))
	sz = lerpf(sz, sx, smoothstep(1.88, 1.96, y))
	var q := Vector3(p.x * sx, y, zc + dz * sz + hunch(y))
	# the trapezius: heaped up round a short thick neck
	q.y += 0.035 * smoothstep(1.76, 1.9, y) * g(absf(p.x) - 0.15, 0.08)
	return q


static func _arm_f(p: Vector3, side: float) -> Vector3:
	var ax := absf(p.x)
	var c := M.arm_center(side, clampf(ax, M.ARM_X0, 1.12))
	var d := p - c
	d.x = 0.0
	var f := _tab(ARM_F, ax, 1)
	var phi := atan2(d.y, d.z)
	f *= 1.0 + 0.09 * pow(sin(2.0 * phi), 2.0)          # squared off: carved planes, not a tube
	if d.y < 0.0:
		f = lerpf(1.0 + (f - 1.0) * 0.3, f, smoothstep(0.3, 0.48, ax))
	var q := c + d * f
	q.x = p.x
	q.z += HUNCH * 0.8 * smoothstep(0.55, 0.28, ax)
	return q


static func _leg_f(p: Vector3) -> Vector3:
	var side := 1.0 if p.x >= 0.0 else -1.0
	var c := M.leg_center(side, clampf(p.y, M.LEG_BOT, M.LEG_TOP))
	var d := p - c
	var fx := _tab(LEG_F, p.y, 1) if d.x * side > 0.0 else lerpf(1.0, _tab(LEG_F, p.y, 2), smoothstep(0.0, 0.06, absf(p.x)))
	var fz := _tab(LEG_F, p.y, 3 if d.z > 0.0 else 4)
	var sq := 1.0 + 0.06 * pow(sin(2.0 * atan2(d.x, d.z)), 2.0)
	return Vector3(c.x + d.x * fx * sq, p.y, c.z + d.z * fz * sq)


# A point of the figure (rest, model space) moved to where it is on him.
static func bulk(p: Vector3) -> Vector3:
	var ax := absf(p.x)
	var q := _torso_f(p)
	if p.y > 1.45:
		var wa := smoothstep(0.17, 0.32, ax) * lerpf(smoothstep(1.6, 1.72, p.y), 1.0, smoothstep(0.3, 0.42, ax))
		if wa > 0.0:
			q = q.lerp(_arm_f(p, 1.0 if p.x >= 0.0 else -1.0), wa)
	var wl := smoothstep(1.08, 0.94, p.y)
	if wl > 0.0:
		q = q.lerp(_leg_f(p), wl)
	return q


# ---------------- the mesh ----------------

static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_FACE)
	# rows closest through the face (the mouth's slot and the eyes), columns closest at the front
	var ths := _spread(72, 0.0, PI, func(th: float) -> float:
		return 1.0 + 1.6 * smoothstep(0.35, 0.7, th) * smoothstep(2.4, 2.0, th) + 3.2 * exp(-pow((th - 1.02) / 0.2, 2.0)) \
				+ 1.0 * exp(-pow((th - 1.55) / 0.15, 2.0)))
	var phs := _spread(84, -PI, PI, func(ph: float) -> float:
		return 1.0 + 2.6 * exp(-pow(ph / 0.95, 2.0)))
	var rows := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		for j in 84:
			var ph: float = phs[j]
			var p: Vector3 = HEAD_C + _head_r(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph)))
			row.append(p)
			pts.append(p)
		rows.append(row)
	grid_fixed(b, rows, func(p: Vector3) -> Vector3: return p - HEAD_C, true)
	_cache["head_pts"] = pts
	# the neck (the figure's: its foot slips into the torso's sheath), thickened toward the head
	b.group()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.5), P_FACE)
	var nr := []
	for i in 10:
		var y := lerpf(1.84, 2.0, float(i) / 9.0)
		var ring := []
		for j in 24:
			var a := TAU * j / 24.0
			var r := K.curve(M.NECK, y) + 0.022 * smoothstep(1.9, 2.03, y)
			ring.append(bulk(Vector3(cos(a) * r, y, sin(a) * r * 1.05 + M.neck_zc(y))))
		nr.append(ring)
	b.tube(nr, false)
	b.use(K.HEAD)
	# ears, eyes, teeth
	for s: float in [-1.0, 1.0]:
		b.group()
		_ear(b, s)
		b.group()
		_eye(b, s)
	_teeth(b)
	_cache["head"] = finish(b.commit())
	return _cache["head"]


# A pointed bat ear: out and back from the side of his head, a little up, cupped toward the front (the whole ear bent
# like a gutter, so the two faces never cross), its rim rolled.
static func _ear(b, s: float) -> void:
	var c := HEAD_C + EAR_ROOT * Vector3(s, 1, 1)
	var along := Vector3(0.9 * s, 0.32, -0.3).normalized()
	var fn := Vector3(0.3 * s, 0.1, 1.0)
	fn = (fn - along * fn.dot(along)).normalized()
	var across := along.cross(fn).normalized()
	if across.y < 0.0:
		across = -across
	var L := 0.14
	var W := 0.036
	var T := 0.0075
	b.paint(Color(1, 1, 1, 1), P_EAR)
	blob_fixed(b, c, 12, 14, func(d: Vector3) -> Vector3:
		var t := (d.y + 1.0) * 0.5
		var v := d.z
		var w := d.x
		# the outline: broad at the root, a long point (swept up and back a little), the top edge fuller
		var prof := pow(sin(PI * clampf(0.1 + 0.9 * t, 0.0, 1.0)), 0.7) * (1.0 - 0.3 * t)
		var vv := v * W * prof * (1.12 if v > 0.0 else 0.9)
		var gutter := -0.014 * prof * (1.0 - v * v) * smoothstep(0.0, 0.3, t)
		var rim := 0.0025 * prof * smoothstep(0.6, 0.95, absf(v)) * maxf(w, 0.0)
		var bend := 0.025 * t * t
		return along * (t * L) + across * (vv + bend) + fn * (T * prof * w + gutter + rim))


# An eyeball, sat in its socket: amber, glowing a little (painted in SHADER; the stone lid too).
static func _eye(b, s: float) -> void:
	var c := eye_center(s)
	b.paint(Color(1, 1, 1, 1), P_EYE)
	blob_fixed(b, c, 12, 16, func(d: Vector3) -> Vector3: return d * EYE_R)


static func eye_center(s: float) -> Vector3:
	var cock := 0.007 * maxf(s, 0.0)
	var rim := surface_at(EYE.x * s, EYE.y + cock)
	return Vector3(EYE.x * s, HEAD_C.y + EYE.y + cock, rim.z - 0.003)


# A few chunky stone teeth in the grin, the upper ones big and square (the middle two a little buck), two small
# ones below, and a little fang either side standing up from his lower lip in front of the top one (the cheek of him).
const TEETH := [[-0.037, 1.0, 0.0112, 0.55], [-0.0125, 1.0, 0.0118, 0.66], [0.013, 1.0, 0.0118, 0.62], [0.038, 1.0, 0.011, 0.52],
		[-0.025, 0.0, 0.0098, 0.36], [0.026, 0.0, 0.0098, 0.33], [-0.071, 0.0, 0.0085, 1.08], [0.071, 0.0, 0.0085, 1.08]]
static func _teeth(b) -> void:
	for i in TEETH.size():
		var e: Array = TEETH[i]
		var x: float = e[0]
		var upper: bool = e[1] > 0.5
		var wid: float = e[2]
		var fang := 1.0 if e[3] > 1.0 else 0.0
		var hh := grin_h(x)
		var yc := grin_y(x)
		var len: float = hh * 2.0 * e[3]
		var y_gum := yc + hh * (1.0 if upper else -1.0)
		var face := surface_at(x, y_gum)
		var z := face.z - lerpf(0.008, 0.0015, fang)
		var dirn := -1.0 if upper else 1.0
		var c := Vector3(x, HEAD_C.y + y_gum + dirn * len * 0.5, z)
		var tilt := (K.hash1(i * 3.7 + 1.3) - 0.5) * 0.16 + 0.18 * fang * signf(x)
		b.paint(Color(1, 1, 1, 1.0 if upper else 0.5), P_TOOTH)
		b.group()
		b.blob(c, 6, 10, func(d: Vector3) -> Vector3:
			var along := d.y * dirn          # +1 at the tip
			var taper := lerpf(1.0, lerpf(0.84, 0.28, fang), smoothstep(-0.3, 1.0, along))
			var k := lerpf(0.5, 0.85, fang)
			var sq := Vector3(signf(d.x) * pow(absf(d.x), k), signf(d.y) * pow(absf(d.y), 0.7), signf(d.z) * pow(absf(d.z), k))
			var q := Vector3(sq.x * wid * taper, sq.y * len * 0.5, sq.z * 0.0072 * taper)
			q.x -= tilt * q.y * dirn
			return q)


# ---------------- the crown: curled stone ram horns ----------------

# The horns as a mesh in head-bone space (rigid), fitted to any head the hull describes in gargoyle.gd's crown().
static func horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	for side: float in [-1.0, 1.0]:
		# up off the top of his head, out, back, down round in a ram's curl, the tip turning forward and out
		var rel := [Vector3(0.05, 0.085, 0.01), Vector3(0.08, 0.125, 0.0), Vector3(0.12, 0.15, -0.03), Vector3(0.155, 0.145, -0.07),
				Vector3(0.172, 0.11, -0.095), Vector3(0.178, 0.072, -0.08), Vector3(0.18, 0.058, -0.043), Vector3(0.188, 0.07, -0.012),
				Vector3(0.2, 0.092, -0.002)]
		var pts := []
		for q: Vector3 in rel:
			pts.append(HEAD_C + Vector3(q.x * side, q.y, q.z))
		var path := K.spline(pts, 48)
		var cnt := path.size()
		b.group()
		b.paint(Color(1, 1, 1, 1), P_HORN)
		b.sweep(path, Vector3(side, 0.3, 0.0).normalized(), 12, func(i: int, j: int) -> Vector2:
			var t := float(i) / (cnt - 1)
			var a := TAU * j / 12.0
			var r := lerpf(0.036, 0.008, pow(t, 0.8))
			r *= 1.0 + 0.05 * pow(absf(sin(t * 30.0)), 0.6) * (1.0 - 0.7 * t)
			var flat := 1.0 - 0.2 * maxf(0.0, -cos(a))
			return Vector2(cos(a) * r * flat, sin(a) * r), true)
		if side > 0.0:
			_sprout(b, path)
	var m := finish(b.commit_rigid())
	# (in head-bone space: the crown hangs on the head bone)
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		v[i] = to_bone * v[i]
		n[i] = (to_bone.basis * n[i]).normalized()
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	_cache["horns"] = out
	return out


# A whimsy on his left horn: a cushion of moss on the top of the curl and a tiny white flower growing out of it.
static func _sprout(b, path: Array) -> void:
	var i0 := int(path.size() * 0.3)
	var at: Vector3 = path[i0]
	var tan: Vector3 = ((path[i0 + 1] as Vector3) - (path[i0 - 1] as Vector3)).normalized()
	var upv := (Vector3.UP - tan * tan.dot(Vector3.UP)).normalized()
	var base := at + upv * 0.026
	b.group()
	b.paint(Color(1, 1, 1, 1), P_MOSS)
	b.blob(base, 6, 10, func(d: Vector3) -> Vector3:
		var lump := 1.0 + 0.25 * (K.noise2(d.x * 3.0 + 5.0, d.z * 3.0 + d.y * 2.0) - 0.5)
		return (tan * d.z * 0.03 + upv.cross(tan) * d.x * 0.024 + upv * d.y * 0.012) * lump)
	# the stem, a little bent
	var s0 := base + upv * 0.006
	var stem := K.spline([s0, s0 + upv * 0.022 + tan * 0.004, s0 + upv * 0.04 + tan * 0.012], 6)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_MOSS)
	b.round_tube(stem, tan, 5, func(t: float) -> float: return 0.0022 * (1.0 - 0.3 * t))
	var top: Vector3 = stem[stem.size() - 1]
	var face := (upv * 0.8 + tan * 0.45 + Vector3(0.0, 0.0, 0.25)).normalized()
	var ax1 := face.cross(Vector3.RIGHT).normalized()
	var ax2 := face.cross(ax1).normalized()
	for k in 5:
		var a := TAU * k / 5.0
		var dir := (ax1 * cos(a) + ax2 * sin(a))
		var pc := top + dir * 0.0085 + face * 0.001
		b.group()
		b.paint(Color(1, 1, 1, 1), P_PETAL)
		b.blob(pc, 4, 8, func(d: Vector3) -> Vector3:
			return dir * d.x * 0.0085 + dir.cross(face) * d.z * 0.0058 + face * d.y * 0.0018)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BLOOM)
	b.blob(top + face * 0.002, 4, 8, func(d: Vector3) -> Vector3: return d * Vector3(0.0035, 0.0035, 0.0035))


# ---------------- the material ----------------

static func material(skin_hex := "") -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		# a skin colour from the Wardrobe tints his stone (a sandstone or a rosy granite gargoyle)
		var tint := Color(skin_hex)
		for k in ["stone", "stone_dark", "stone_light"]:
			params[k + "_col"] = (params[k + "_col"] as Color).lerp(tint * Color(params[k + "_col"]).get_luminance() / maxf(tint.get_luminance(), 0.05), 0.55)
	return K.material("gargoyle", "shader_type spatial;\nrender_mode diffuse_burley;\n" + StoneGLSL.LIB + SHADER, params)


# A material of one body's own, the same shader and values (krampus.gd's: the mouth opens on it alone).
static func own(shared: ShaderMaterial) -> ShaderMaterial:
	var o := ShaderMaterial.new()
	o.shader = shared.shader
	for u in shared.shader.get_shader_uniform_list():
		o.set_shader_parameter(u["name"], shared.get_shader_parameter(u["name"]))
	return o


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


const SHADER := """
uniform vec3 stone_col; uniform vec3 stone_dark_col; uniform vec3 stone_light_col;
uniform vec3 moss_col; uniform vec3 moss_dark_col; uniform vec3 lichen_col; uniform vec3 lichen2_col;
uniform vec3 eye_col; uniform vec3 eye_hot_col; uniform vec3 mouth_col; uniform vec3 tooth_col; uniform vec3 claw_col;
uniform vec3 petal_col; uniform vec3 bloom_col; uniform vec3 ember_col;
uniform float mouth_open = 0.0;   // (0 shut .. 1 his jaw dropped its widest: scripts/mouth_rig.gd, on his own copy)
varying vec3 rp;
varying vec3 rn;
varying float part;
varying vec4 vcol;
varying float jaw_dy;

const vec3 HEAD_C = vec3(0.0, 2.04, 0.1);
const vec2 EYE = vec2(0.052, 0.03);
const float EYE_R = 0.019;
const float MOUTH_Y = -0.058;
const float MOUTH_K = 3.0;
const float MOUTH_W = 0.128;
const float MOUTH_H = 0.016;
const float NOSE_Y = -0.014;
const float TAB_TOP = 1.14;
const float JAW_TURN = 0.15;
const vec3 JAW_PIVOT = vec3(0.0, -0.03, -0.05);
const vec3 TAIL_ROOT = vec3(0.0, 1.16, -0.12);

float grin_y(float x) { return MOUTH_Y + MOUTH_K * x * x; }
float grin_h(float x) { return MOUTH_H * pow(max(1.0 - (x / MOUTH_W) * (x / MOUTH_W), 0.0), 0.6); }
float face_jaw(vec3 q) {
	return smoothstep(0.002, -0.01, q.y - grin_y(q.x)) * smoothstep(MOUTH_W + 0.04, MOUTH_W - 0.0, abs(q.x)) * smoothstep(-0.03, 0.05, q.z);
}
vec3 jaw_move(vec3 q, float w) {
	float a = JAW_TURN * mouth_open * w;
	vec3 r = q - JAW_PIVOT;
	float ca = cos(a);
	float sa = sin(a);
	return vec3(0.0, r.y * ca - r.z * sa - r.y, r.y * sa + r.z * ca - r.z);
}

void vertex() {
	rp = CUSTOM0.xyz;
	part = CUSTOM0.w;
	rn = CUSTOM1.xyz;
	vcol = COLOR;
	jaw_dy = 0.0;
	if (mouth_open > 0.001 && (abs(part - 1.0) < 0.5 || abs(part - 2.0) < 0.5)) {
		vec3 q = rp - HEAD_C;
		float w = abs(part - 2.0) < 0.5 ? (COLOR.a < 0.75 ? 1.0 : 0.0) : face_jaw(q);
		if (w > 0.0) {
			vec3 d = jaw_move(q, w);
			VERTEX += d;
			jaw_dy = -d.y;
		}
	}
	if (abs(part - 11.0) < 0.5) {
		// the tail swishes, lazily, the tip most (in model space: near enough the hips' own standing about)
		float w = smoothstep(0.1, 0.75, length(rp - TAIL_ROOT));
		float t = TIME * 1.25;
		float sw = sin(t - w * 2.4) * 0.6 + sin(t * 0.43 + 1.3) * 0.4;
		VERTEX.x += 0.075 * w * w * sw;
		VERTEX.y += 0.012 * w * w * sin(t * 1.7 - w * 3.0);
	}
}

// ---- integer-hash lattice noise
uint ih(uint x) { x ^= x >> 16u; x *= 2146121005u; x ^= x >> 15u; x *= 2221713035u; x ^= x >> 16u; return x; }
float h3(vec3 p) {
	ivec3 c = ivec3(floor(p));
	uint h = ih(uint(c.x) ^ ih(uint(c.y) ^ ih(uint(c.z) + 2654435769u)));
	return float(h & 16777215u) / 16777215.0;
}
float n3(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return 0.5 * n3(p) + 0.27 * n3(p * 2.03 + 7.1) + 0.15 * n3(p * 4.11 + 3.3) + 0.08 * n3(p * 8.3 + 1.7); }
float aa(float v, float x) { return mix(v, 0.5, smoothstep(0.35, 1.0, fwidth(x))); }
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }

// a carved relief line: a groove of half width w (h dips in it), soft-edged
float groove(float d, float w) { return 1.0 - smoothstep(w * 0.4, w, abs(d)); }

// ---- the carvings on his body (rest position, in rest units): their height (+ raised, - cut) and a groove mask
// (moss grows in the grooves). The chest: a round medallion with a quatrefoil cut in it. The shoulders and the outer
// thighs: carved scrolls (spirals). The belly: a statue's blocky abdomen. The wrists and ankles: carved rope bands.
float spiral_d(vec2 v, float pitch) {
	float r = length(v);
	float a = atan(v.y, v.x);
	float t = r / pitch - a / 6.2832;
	return (fract(t) - 0.5) * pitch;
}
vec2 carve(vec3 p) {
	float h = 0.0;
	float gr = 0.0;
	float ax = abs(p.x);
	// the chest medallion (front, between the pectorals): a raised ring, a quatrefoil cut inside it, a boss in the middle
	if (p.z > 0.04 && ax < 0.12 && p.y > 1.54 && p.y < 1.8) {
		vec2 v = vec2(p.x, p.y - 1.668);
		float r = length(v);
		float ring = groove(r - 0.058, 0.007);
		h += 0.0035 * ring;
		float a = atan(v.y, v.x);
		float lobe = 0.03 + 0.009 * abs(cos(2.0 * a));
		float qf = groove(r - lobe, 0.0028) * step(r, 0.05);
		h -= 0.0025 * qf;
		gr = max(gr, qf);
		float cusp = groove(abs(v.x) - abs(v.y), 0.0022) * step(r, 0.026) * step(0.008, r);
		h -= 0.0018 * cusp;
		h += 0.003 * smoothstep(0.009, 0.004, r);
		float out_g = groove(r - 0.067, 0.0028);
		h -= 0.002 * out_g;
		gr = max(gr, out_g);
	}
	// the chest carved in two broad planes: a cut along the pectorals' lower edge rising to the armpits
	if (p.z > 0.05 && ax < 0.26 && p.y > 1.5 && p.y < 1.75) {
		float pec = groove(p.y - (1.575 + 1.2 * ax * ax), 0.0042) * smoothstep(0.25, 0.2, ax) * smoothstep(0.0, 0.012, ax);
		h -= 0.0018 * pec;
		gr = max(gr, pec);
	}
	// the round belly: an arc where it swells out under the chest, a carved spiral for a navel
	if (p.z > 0.05 && ax < 0.22 && p.y > 1.15 && p.y < 1.58) {
		float arc = groove(p.y - (1.52 - 1.6 * ax * ax), 0.0042) * smoothstep(0.2, 0.15, ax);
		vec2 v = vec2(p.x, p.y - 1.31);
		float nav = groove(spiral_d(v, 0.011), 0.0024) * smoothstep(0.036, 0.026, length(v));
		h -= 0.0018 * (arc + nav);
		gr = max(gr, max(arc, nav));
	}
	// scrolls on the shoulders (the arm's top, at rest straight out)
	if (ax > 0.24 && ax < 0.56 && p.y > 1.76) {
		vec2 v = vec2(ax - 0.38, p.z - 0.0);
		float rr = length(v);
		float s = groove(spiral_d(v * vec2(1.0, 1.0), 0.016), 0.0026) * smoothstep(0.055, 0.04, rr) * smoothstep(1.81, 1.86, p.y);
		h -= 0.0022 * s;
		gr = max(gr, s);
	}
	// carved rope bands round the wrists (x ~0.95) and the ankles (y ~0.17)
	if (ax > 0.9 && ax < 1.0) {
		float u = ax - 0.948;
		float tw = fract((atan(p.z, p.y - 1.821) / 6.2832) * 9.0 + u / 0.026 * 1.0);
		float bandm = smoothstep(0.022, 0.016, abs(u));
		h += 0.0022 * bandm * (0.4 + 0.6 * sin(tw * 3.1416));
		float edge = groove(abs(u) - 0.02, 0.0025);
		h -= 0.0015 * edge;
		gr = max(gr, edge);
	}
	if (p.y > 0.13 && p.y < 0.24 && ax > 0.06 && ax < 0.24) {
		float u = p.y - 0.185;
		float tw = fract((atan(p.z + 0.06, (ax - 0.145)) / 6.2832) * 9.0 + u / 0.026);
		float bandm = smoothstep(0.022, 0.016, abs(u));
		h += 0.0022 * bandm * (0.4 + 0.6 * sin(tw * 3.1416));
		float edge = groove(abs(u) - 0.02, 0.0025);
		h -= 0.0015 * edge;
		gr = max(gr, edge);
	}
	// scrolls on the outer thighs
	if (ax > 0.17 && p.y > 0.8 && p.y < 1.08) {
		vec2 v = vec2(p.y - 0.94, p.z - 0.005);
		float s = groove(spiral_d(v, 0.015), 0.0024) * smoothstep(0.05, 0.035, length(v)) * smoothstep(0.17, 0.21, ax);
		h -= 0.002 * s;
		gr = max(gr, s);
	}
	// the knees: a carved boss
	if (p.z > 0.04 && p.y > 0.54 && p.y < 0.7 && ax > 0.08 && ax < 0.22) {
		vec2 v = vec2(ax - 0.145, p.y - 0.618);
		float r = length(v);
		float ring = groove(r - 0.03, 0.003);
		h -= 0.0018 * ring;
		gr = max(gr, ring);
		h += 0.0015 * smoothstep(0.018, 0.008, r);
	}
	return vec2(h, gr);
}

// the face's carving: furrows over the brow, crow's feet at the eyes, laugh lines round the grin
vec2 face_carve(vec3 q) {
	float h = 0.0;
	float gr = 0.0;
	float ax = abs(q.x);
	if (q.z > 0.04) {
		float cock = 0.011 * smoothstep(0.0, 0.09, q.x);
		for (int i = 0; i < 3; i++) {
			float yy = 0.084 + cock * 0.6 + 0.0105 * float(i) + 0.25 * q.x * q.x;
			float f = groove(q.y - yy, 0.0022) * smoothstep(0.085, 0.05, ax);
			h -= 0.0016 * f;
			gr = max(gr, f);
		}
		vec2 e = vec2(ax - 0.077, q.y - 0.032);
		for (int i = 0; i < 3; i++) {
			float a = -0.5 + 0.5 * float(i);
			vec2 dir = vec2(cos(a), sin(a));
			float along = dot(e, dir);
			float f = groove(dot(e, vec2(-dir.y, dir.x)), 0.0016) * smoothstep(-0.002, 0.004, along) * smoothstep(0.022, 0.01, along);
			h -= 0.0012 * f;
		}
		// laugh lines: from the nose's wings round the grin's corners
		float lx = 0.04 + 0.62 * (-q.y - 0.02) + 0.0;
		float ll = groove(ax - (0.05 + 1.3 * (-(q.y) - 0.035) * (-(q.y) - 0.035) * 8.0 + 0.04 * smoothstep(-0.03, -0.07, q.y)), 0.0025)
				* smoothstep(-0.02, -0.03, q.y) * smoothstep(-0.1, -0.07, q.y);
		ll *= 0.0;
	}
	return vec2(h, gr);
}

// bumped normal from a height (surface gradient: Mikkelsen)
vec3 bump(vec3 N, vec3 V, float h) {
	vec3 dpx = dFdx(V);
	vec3 dpy = dFdy(V);
	vec3 r1 = cross(dpy, N);
	vec3 r2 = cross(N, dpx);
	float det = dot(dpx, r1);
	float dhx = dFdx(h);
	float dhy = dFdy(h);
	vec3 gv = sign(det) * (dhx * r1 + dhy * r2);
	return normalize(abs(det) * N - gv);
}

// weathered limestone: tone, grain, pits, chisel marks, streaks, cracks; then lichen and moss. h: its height (rest
// units), gr: a groove (moss gathers there). Returns the colour, sets moss (0..1) and the height.
vec3 stone(vec3 p, vec3 n, float gr, inout float h, out float moss, inout float rough, float mk) {
	float big = fbm(p * 5.5);
	float mid = n3(p * 36.0);
	float grain = aa(n3(p * 320.0), p.x * 320.0 + p.y * 320.0);
	vec3 c = mix(stone_dark_col, stone_col, 0.42 + 0.58 * big);
	c *= 0.9 + 0.14 * mid;
	c *= 0.93 + 0.12 * grain;
	float up = n.y;
	// sun-bleached on top, rain-streaked dark down the faces below
	c = mix(c, stone_light_col, 0.32 * smoothstep(0.25, 0.9, up) * (0.5 + 0.5 * n3(p * 14.0)));
	float streak = n3(vec3(p.x * 70.0, p.y * 4.0, p.z * 70.0));
	c *= 1.0 - 0.2 * smoothstep(0.55, 0.85, streak) * smoothstep(0.3, -0.5, up);
	// pits
	float pit = aa(smoothstep(0.84, 0.93, n3(p * 150.0 + 5.0)), p.x * 150.0 + p.y * 150.0);
	h -= 0.0005 * pit;
	c *= 1.0 - 0.14 * pit;
	// chisel marks: patches of fine parallel tool strokes, each patch its own way
	vec3 cp = p * 10.0;
	vec3 cc = floor(cp);
	float ch = h3(cc + 11.0);
	vec3 dir = normalize(vec3(h3(cc + 1.0) - 0.5, h3(cc + 2.0) - 0.5, h3(cc + 3.0) - 0.5) + vec3(0.0, 0.3, 0.0));
	vec3 co = vec3(h3(cc + 21.0), h3(cc + 22.0), h3(cc + 23.0)) * 0.4 + 0.3;
	float cr = 0.14 + 0.18 * h3(cc + 24.0);
	float fade = smoothstep(cr, cr * 0.4, length(fract(cp) - co));
	float strokes = abs(fract(dot(p, dir) * 75.0) - 0.5);
	float cm = step(ch, 0.5) * fade;
	h += 0.0006 * cm * aa(smoothstep(0.0, 0.5, strokes), dot(p, dir) * 75.0);
	c *= 1.0 - 0.06 * cm * aa(smoothstep(0.14, 0.0, strokes), dot(p, dir) * 75.0);
	// pale weathering streaks running down the upright faces (rain-washed), darker grime in hollows and carved lines
	float vs = n3(vec3(p.x * 55.0, p.y * 2.5, p.z * 55.0)) * (0.6 + 0.4 * n3(p * 9.0));
	c = mix(c, stone_light_col * 1.03, 0.4 * smoothstep(0.5, 0.78, vs) * smoothstep(0.35, 0.85, 1.0 - abs(up)));
	vec3 dpx = dFdx(p);
	vec3 dpy = dFdy(p);
	float kap = (dot(dFdx(n), dpx) + dot(dFdy(n), dpy)) / max(dot(dpx, dpx) + dot(dpy, dpy), 1e-10);
	float grime = smoothstep(3.0, 22.0, -kap) * (0.7 + 0.3 * n3(p * 60.0)) * smoothstep(1.97, 1.9, p.y);
	grime = max(grime, gr * 0.8);
	c = mix(c, c * vec3(0.62, 0.6, 0.55), grime * 0.75);
	// cracks: straight broken lines (stone_glsl's), across the plane it most faces
	vec3 an = abs(n);
	vec2 cpl = an.x > an.z ? p.zy : p.xy;
	if (an.y > max(an.x, an.z)) { cpl = p.xz; }
	float crack = st_crack(cpl * 0.75 + vec2(3.1, 1.7), 10.0, 0.16, 0.0016);
	h -= 0.002 * crack;
	c = mix(c, stone_dark_col * 0.35, crack * 0.85);
	gr = max(gr, crack * 0.6);
	// lichen: round crusty blotches, pale green-yellow or rusty orange, here and there
	vec3 lp = p * 11.0;
	vec3 lc = floor(lp);
	float lh = h3(lc + 41.0);
	if (lh > 0.84) {
		vec3 o = vec3(h3(lc + 1.5), h3(lc + 2.5), h3(lc + 3.5)) * 0.4 + 0.3;
		float r = length(fract(lp) - o);
		float rad = 0.16 + 0.12 * h3(lc + 7.0);
		float l = smoothstep(rad, rad - 0.06, r + 0.08 * n3(p * 260.0));
		l *= 0.55 + 0.45 * smoothstep(0.3, 0.6, n3(p * 180.0));
		vec3 lcol = lh > 0.95 ? lichen2_col : lichen_col;
		lcol *= 0.88 + 0.2 * n3(p * 400.0);
		c = mix(c, lcol * mix(vec3(1.0), c / max(stone_col, vec3(0.01)), 0.3), l * 0.6);
		h += 0.0004 * l;
	}
	// moss: soft green cushions on what faces up, and in the grooves of his carvings and cracks
	float mn = fbm(p * 8.0 + 13.0);
	float want = mn + 0.26 * smoothstep(0.2, 0.9, up) + 0.4 * gr + 0.2 * grime - 0.2 * smoothstep(0.1, -0.6, up);
	moss = smoothstep(0.71, 0.78, want) * mk;
	float fuzz = aa(n3(p * 520.0), p.x * 520.0 + p.y * 520.0);
	vec3 mc = mix(moss_dark_col, moss_col, 0.35 + 0.65 * n3(p * 90.0)) * (0.8 + 0.35 * fuzz);
	mc = mix(mc, moss_col * 1.25, smoothstep(0.74, 0.9, want) * 0.4);
	c = mix(c, mc, moss);
	h += 0.0018 * moss * (0.6 + 0.4 * fuzz);
	rough = mix(0.88, 0.97, moss);
	return c;
}

void fragment() {
	vec3 c = vcol.rgb;
	float rough = 0.9;
	float spec = 0.25;
	vec3 emit = vec3(0.0);
	float h = 0.0;
	float moss = 0.0;
	vec3 n = normalize(rn);
	if (part < 0.5 || abs(part - 9.0) < 0.5 || abs(part - 11.0) < 0.5) {
		// his body, his carved trim, his tail
		vec2 cv = part < 0.5 ? carve(rp) : vec2(0.0);
		if (abs(part - 9.0) < 0.5) {
			// tooled: a finer, paler finish, a vein down the middle of each leaf (UV.x across 0..1)
			if (vcol.a > 0.15 && vcol.a < 0.35) {
				// the tabard: a carved border (a bead between two fillets) round its edge and hem, a lozenge on it
				float t = clamp((TAB_TOP - rp.y) / (TAB_TOP - 0.8), 0.0, 1.2);
				float w = mix(0.115, 0.1, min(t, 1.0));
				float u = abs(rp.x) / w;
				float hem = (rp.z > 0.0 ? 0.8 : 0.83) - 0.045 * max(1.0 - u, 0.0);
				float de = min(w - abs(rp.x), rp.y - hem);
				float bead = groove(de - 0.013, 0.0045);
				float fil = groove(de - 0.0055, 0.002) + groove(de - 0.021, 0.002);
				vec2 lz = vec2(rp.x, rp.y - mix(TAB_TOP, 0.8, 0.52));
				float lzd = abs(lz.x) * 1.6 + abs(lz.y);
				float loz = groove(lzd - 0.05, 0.0035) + groove(lzd - 0.028, 0.003) + smoothstep(0.012, 0.006, lzd) * 0.5;
				cv = vec2(0.0012 * bead - 0.0011 * (fil + loz), max(fil, loz) * 0.8);
			} else if (vcol.a > 0.3 && vcol.a < 0.7) {
				// the wrap: carved folds running down it
				float fold = 0.5 + 0.5 * cos(UV.x * 6.2832 * 12.0 + 1.5 * n3(rp * 12.0));
				cv = vec2(0.0016 * fold, smoothstep(0.8, 1.0, 1.0 - fold) * 0.35);
			} else {
				float vein = groove(UV.x - 0.5, 0.06) * vcol.a;
				cv = vec2(-0.0012 * vein, vein * 0.4);
			}
		}
		h = cv.x;
		c = stone(rp, n, cv.y, h, moss, rough, 1.0);
		if (abs(part - 9.0) < 0.5) { c *= 1.04; }
		c *= 1.0 - 0.3 * cv.y * (1.0 - moss);
	} else if (part < 1.5) {
		// his head
		vec3 q = rp - HEAD_C;
		vec2 cv = face_carve(q);
		h = cv.x;
		float bare = smoothstep(0.02, 0.07, q.z) * smoothstep(0.1, 0.06, q.y);
		c = stone(rp, n, cv.y, h, moss, rough, (1.0 - 0.9 * bare) * 0.45);
		float ax = abs(q.x);
		if (q.z > 0.0) {
			// soot in the sockets, round the eyes
			c *= 1.0 - 0.5 * smoothstep(0.036, 0.016, length(vec2(ax - EYE.x, q.y - EYE.y)));
			// the nostrils
			float nos = inside(length(vec2(ax - 0.021, q.y - NOSE_Y + 0.008) / vec2(0.0085, 0.0052)) - 1.0);
			c = mix(c, mouth_col, nos * 0.9);
			// the grin: inside it dark, an ember's glow in the back of his throat (painted where the skin really is: as
			// the jaw drops the stretched face across the parting shows the inside of his mouth)
			float ya = q.y - jaw_dy;
			float yc = grin_y(q.x);
			float hh = grin_h(q.x);
			float low = -jaw_move(vec3(q.x, yc - hh, q.z), face_jaw(vec3(q.x, yc - hh, q.z))).y;
			float top = yc + hh;
			float bot = yc - hh - low;
			float mid = 0.5 * (top + bot);
			float half_h = 0.5 * (top - bot);
			float m = inside(abs(ya - mid) - half_h + 0.0015) * inside(ax - MOUTH_W + 0.004);
			if (m > 0.0) {
				float gape = smoothstep(0.0, 0.02, low);
				float deep = smoothstep(half_h, 0.0, abs(ya - mid)) * smoothstep(MOUTH_W, 0.0, ax);
				vec3 mc = mouth_col * (1.0 + 0.6 * deep);
				emit += ember_col * (0.08 + 0.18 * gape) * deep * deep * m;
				c = mix(c, mc, m);
				moss *= 1.0 - m;
				rough = mix(rough, 0.95, m);
			}
		}
	} else if (part < 2.5) {
		// stone teeth: pale, smoother, a little yellowed at the roots
		float t = vcol.a > 0.75 ? 1.0 : 0.0;
		c = tooth_col * (0.88 + 0.18 * n3(rp * 260.0));
		c *= 0.8 + 0.25 * smoothstep(-0.02, 0.01, (rp.y - HEAD_C.y - grin_y(rp.x - HEAD_C.x)) * (t > 0.5 ? -1.0 : 1.0));
		float pit = smoothstep(0.8, 0.9, n3(rp * 500.0));
		c *= 1.0 - 0.2 * pit;
		rough = 0.6;
		spec = 0.35;
	} else if (part < 3.5) {
		// his eyes: amber, glowing faintly; a dark round pupil looking a little to his left; the stone lids half down
		// (a mischievous squint, the left, under the cocked brow, a little wider) and blinking now and then
		float s = rp.x > 0.0 ? 1.0 : -1.0;
		vec3 ec = vec3(EYE.x * s, HEAD_C.y + EYE.y + (s > 0.0 ? 0.007 : 0.0), 0.0);
		vec3 e = rp - ec;
		e.z = 0.0;
		vec2 v = e.xy / EYE_R;
		vec2 look = vec2(0.18, -0.05);
		float rr = length(v - look);
		// a carved stone ball, the iris cut into it and lit from inside with a faint amber glow
		vec3 iris = mix(eye_hot_col, eye_col, smoothstep(0.05, 0.36, rr));
		iris *= 0.85 + 0.25 * aa(n3(vec3(atan(v.y - look.y, v.x - look.x) * 6.0, rr * 8.0, 1.0)), rr * 30.0);
		float pupil = inside(rr - 0.14);
		vec3 ec2 = mix(iris, vec3(0.12, 0.05, 0.01), pupil);
		float ring = smoothstep(0.36, 0.42, rr);
		float sm0;
		float hh0 = 0.0;
		float r00 = 0.9;
		vec3 ball = stone(rp, n, 0.0, hh0, sm0, r00, 0.0) * 1.05;
		ec2 = mix(ec2, ball, ring);
		ec2 *= 1.0 - 0.45 * band(rr - 0.39, 0.04);
		emit += iris * (1.0 - pupil) * (1.0 - ring) * 0.16;
		// the lid
		float cyc = mod(TIME + 1.3, 5.3);
		float bl = smoothstep(0.0, 0.07, cyc) * smoothstep(0.2, 0.12, cyc);
		float cyc2 = mod(TIME + 4.0, 11.7);
		bl = max(bl, smoothstep(0.0, 0.07, cyc2) * smoothstep(0.2, 0.12, cyc2));
		float lid_y = mix(s > 0.0 ? 0.42 : 0.28, -1.1, bl);
		float lid = smoothstep(lid_y - 0.03, lid_y + 0.03, v.y + 0.12 * v.x * s);
		float lower_lid = smoothstep(-0.62, -0.7, v.y);
		float stone_lid = max(lid, lower_lid);
		float sm;
		float hh2 = 0.0;
		float r0 = 0.9;
		vec3 lc = stone(rp, n, 0.0, hh2, sm, r0, 0.0) * 0.75;
		c = mix(ec2, lc, stone_lid);
		c *= 1.0 - 0.5 * band(v.y + 0.12 * v.x * s - lid_y, 0.05);
		emit *= 1.0 - stone_lid;
		rough = mix(mix(0.35, 0.85, ring), 0.9, stone_lid);
		spec = mix(0.6, 0.2, stone_lid);
	} else if (part < 4.5) {
		// claws: a darker, smoother stone, polished at the points
		c = claw_col * (0.85 + 0.2 * n3(rp * 200.0)) * (0.9 + 0.2 * n3(rp * 40.0));
		c = mix(c, claw_col * 1.5, smoothstep(0.6, 1.0, UV.y) * 0.4);
		rough = 0.55;
		spec = 0.4;
	} else if (part < 5.5) {
		// the horns: the same stone, ringed with ridges along their curl
		float t = UV.y;
		float ridge = 0.5 + 0.5 * sin(t * 130.0 + 2.0 * n3(rp * 30.0));
		h = 0.0009 * ridge;
		c = stone(rp, n, smoothstep(0.85, 1.0, 1.0 - ridge) * 0.3, h, moss, rough, 1.0);
		c *= 0.93 + 0.09 * ridge;
	} else if (part < 6.5) {
		// moss (a cushion on his horn, the flower's stem)
		float fz = n3(rp * 700.0);
		c = mix(moss_dark_col, moss_col * 1.2, 0.4 + 0.5 * n3(rp * 160.0)) * (0.75 + 0.4 * fz);
		h = 0.0008 * fz;
		rough = 0.97;
		spec = 0.1;
	} else if (part < 7.5) {
		c = petal_col * (0.92 + 0.08 * n3(rp * 900.0));
		rough = 0.6;
		spec = 0.2;
		emit += petal_col * 0.05;
	} else if (part < 8.5) {
		c = bloom_col;
		rough = 0.6;
		emit += bloom_col * 0.1;
	} else {
		// ears: stone; the cup darker inside, carved with ribs running out to the point
		float hh3 = 0.0;
		float rib = 0.5 + 0.5 * cos(UV.x * 6.2832 * 5.0);
		c = stone(rp, n, 0.0, h, moss, rough, 1.0);
		c *= 0.9 + 0.12 * rib;
		h += 0.0008 * rib;
	}
	if (!FRONT_FACING) { c *= 0.6; }
	NORMAL = bump(NORMAL, VERTEX, h * 1.35);
	ALBEDO = pow(max(c, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
}
"""
