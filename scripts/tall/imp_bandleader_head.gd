# The Imp Bandleader's head (demon; the Choir Cherub / Imp Bandleader pair, Dec 8), his crown (a marching-band shako)
# and the one shader every part of him is painted with. An ORIGINAL design (the SDXL concepts in
# tools/previews/concepts/more/imp_band_* were mood only): a cheeky, strutting little bandleader from hell, goofy and
# charming rather than scary.
#   - a big round head on a thin neck (an imp's proportions: imp_bandleader.gd builds a small wiry body of his own on
#     the men's figure's shapes, moved through `bulk`); red skin with a soft sheen, darker in the creases;
#   - a wide toothy grin from cheek to cheek, its corners curling up into round apple cheeks, rows of small pointed
#     teeth (real geometry) with a little fang either side; standing about the jaw drops now and then
#     (scripts/mouth_rig.gd sets `mouth_open` on his own material copy: the vertex shader turns the face below the grin);
#   - big glowing amber eyes in round sockets, a sly glance to his left, the lids at a scheming slant, his left brow
#     cocked high; a little upturned button nose; a soft round chin (a U, never a V);
#   - big pointed ears swept out and up, their insides a deeper red, a gold hoop in his left ear;
#   - two small dark horns poking out at his temples, under the hat's brim;
#   - his crown (CROWN "shako_imp"): a tall crimson band shako cocked rakishly to his left, gold bands and a gold
#     chevron, a gold sunburst badge with an enamel boss, a black patent visor with a gold chin cord looped over it, and
#     a plume that is a real little flame, flickering, in a gold cup.
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left), skinned by the Bag. Colours as seen, made
# linear once in the shader. Lattice noise from an integer hash.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")

const HEAD_C := Vector3(0.0, 2.078, 0.035)
const HEAD_R := Vector3(0.152, 0.148, 0.15)

const PALETTE := {
	"skin": "#c8382c", "skin_dark": "#7a1712", "skin_light": "#ec6a50", "blush": "#f07a62", "inner_ear": "#8e1e22",
	"lips": "#7c1418", "mouth": "#2c0507", "tongue": "#c0384a", "tooth": "#f6eed8", "ember": "#ff6a14",
	"eye": "#ffa416", "eye_hot": "#fff1a0", "eye_white": "#fff6dc", "pupil": "#2a0b02", "brow": "#4a0a0c",
	"horn": "#2a1110", "horn_tip": "#7a5040", "claw": "#1c1012",
	"jacket": "#b3121e", "jacket_dark": "#5c0710", "lining": "#b8862a",
	"gold": "#e8b648", "gold_dark": "#7d4f12", "brass": "#f6cc4c", "brass_dark": "#a87018", "silver": "#d8d8dc", "pearl": "#f3ead8",
	"black": "#1a181e", "black_hi": "#3c3744", "patent": "#0d0c10",
	"hat": "#a5101c", "enamel": "#9a0e18",
	"flame": "#ff7a12", "flame_hot": "#ffe46a", "flame_tip": "#ff2e0a",
}

# Part ids (CUSTOM0.w)
const P_SKIN := 0.0        # hands, the neck (COLOR.a 0.5)
const P_FACE := 1.0
const P_TOOTH := 2.0       # COLOR.a 1 the upper row, 0.5 the lower (goes with the jaw)
const P_EYE := 3.0
const P_EAR := 4.0         # COLOR.r how far into the ear's bowl
const P_HORN := 5.0
const P_CLAW := 6.0
const P_JACKET := 7.0      # COLOR.a: 1 the jacket and sleeves, 0.75 a cuff, 0.5 the tails, 0.25 the collar
const P_GOLD := 8.0        # COLOR.a: 1 polished gold, 0.5 the badge's enamel boss
const P_BRAID := 9.0       # gold cord (twisted)
const P_BLACK := 10.0      # trousers (a gold stripe down the outside)
const P_BOOT := 11.0       # black patent leather (boots, the visor, the hat's top); COLOR.a 0.5 the belt (plain leather)
const P_HAT := 12.0
const P_FLAME := 13.0
const P_BRASS := 14.0      # the tuba; COLOR.a 0.5 silver (the mouthpiece, valve stems), 0.25 pearl (valve buttons)
const P_TAIL := 15.0

# The face (from HEAD_C).
const EYE := Vector2(0.059, 0.024)
const EYE_R := 0.0295
const COCK := 0.011            # his left brow (and eye) cocked that much higher
const MOUTH_Y := -0.073        # the grin's middle
const MOUTH_K := 3.4           # how fast it rises toward the corners (y += K x^2)
const MOUTH_W := 0.094
const MOUTH_H := 0.0125
const MOUTH_D := 0.026
const NOSE_Y := -0.024
const EAR_ROOT := Vector3(0.13, 0.018, -0.022)

# The hat (model space): its base plane through HAT_O, its axis HAT_UP (cocked to his left, a touch back).
const HAT_H := 0.215
const HAT_COCK := 0.15         # radians to his left
const HAT_BACK := 0.06         # radians back
const HAT_FLARE := 0.13        # how much wider at the top

static var _cache := {}


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, mat: ShaderMaterial) -> void:
	K.put(sk, "Imp_Head", head_mesh(), mat)


static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	head_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in (_cache["head_pts"] as PackedVector3Array):
		if p.y > 1.97:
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


# A grid of rows with ONE winding for all of it, chosen by a vote of its quads against out(p) (gargoyle_head.gd's: the
# grin's slot walls face up or down, and the Bag's per-quad test flipped some of them).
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


# ---------------- his build ----------------
# The men's figure made into a small wiry imp by moving every point built on it through one smooth field (the
# gargoyle's way: the weights stay the figure's, so he bends exactly as it does): a narrow little body, the chest
# puffed out proud (a strut) over a small round tummy, thin arms in fitted sleeves, spindly legs, a thin neck under
# the big head.
const NECK_K := 0.86
const ARM_F := [[0.17, 1.0], [0.26, 0.95], [0.35, 0.88], [0.5, 0.86], [0.63, 0.84], [0.75, 0.88], [0.88, 0.86], [0.95, 0.9],
		[1.2, 0.9]]
const LEG_F := [[0.0, 0.9], [0.2, 0.84], [0.45, 0.82], [0.62, 0.8], [0.85, 0.88], [1.0, 0.92], [1.12, 0.94], [1.25, 0.95]]

static var _zct := PackedFloat32Array()


static func _tab(t: Array, x: float) -> float:
	if x <= float(t[0][0]):
		return t[0][1]
	for i in t.size() - 1:
		var x1: float = t[i + 1][0]
		if x <= x1:
			var x0: float = t[i][0]
			var k := (x - x0) / (x1 - x0)
			k = k * k * (3.0 - 2.0 * k)
			return lerpf(t[i][1], t[i + 1][1], k)
	return t[t.size() - 1][1]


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
	return lerpf(zc, M.neck_zc(clampf(y, 1.84, 2.06)), smoothstep(1.86, 1.95, y))


static func _torso_f(p: Vector3) -> Vector3:
	var y := p.y
	var zc := _zc(y)
	var dz := p.z - zc
	var sx := 0.94 - 0.035 * g(y - 1.38, 0.12) + 0.02 * g(y - 1.68, 0.1)
	var sz := (1.0 + 0.22 * g(y - 1.65, 0.11) + 0.1 * g(y - 1.3, 0.09)) if dz > 0.0 else (0.95 + 0.03 * g(y - 1.68, 0.1))
	var nk := smoothstep(1.86, 1.95, y)
	sx = lerpf(sx, NECK_K, nk)
	sz = lerpf(sz, NECK_K, nk)
	return Vector3(p.x * sx, y, zc + dz * sz)


static func _arm_f(p: Vector3, side: float) -> Vector3:
	var ax := absf(p.x)
	var c := M.arm_center(side, clampf(ax, M.ARM_X0, 1.12))
	var d := p - c
	d.x = 0.0
	var q := c + d * _tab(ARM_F, ax)
	q.x = p.x
	return q


static func _leg_f(p: Vector3) -> Vector3:
	var side := 1.0 if p.x >= 0.0 else -1.0
	var c := M.leg_center(side, clampf(p.y, M.LEG_BOT, M.LEG_TOP))
	var k := _tab(LEG_F, p.y)
	var d := Vector2(p.x - c.x, p.z - c.z)
	var ln := maxf(d.length(), 1e-5)
	var fwd := d.y / ln
	var outw := d.x * side / ln
	# (wiry, but shaped: the thigh fuller in front and out to the side, a little hamstring; a calf behind the shin)
	var y := p.y
	var kk := k * (1.0 + 0.09 * g(y - 0.92, 0.13) * maxf(fwd, 0.0) + 0.05 * g(y - 0.95, 0.12) * maxf(outw, 0.0)
			+ 0.04 * g(y - 0.85, 0.1) * maxf(-fwd, 0.0) + 0.09 * g(y - 0.43, 0.09) * maxf(-fwd, 0.0)
			- 0.04 * g(y - 0.66, 0.06))
	return Vector3(c.x + d.x * kk, p.y, c.z + d.y * kk)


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


# The bag's mesh with its first `count` points (all if -1) moved through bulk, skinned where the figure put them, its
# normals from the moved shape (gargoyle.gd's _bulked).
static func bulked(b, count := -1) -> ArrayMesh:
	var n: int = b.v.size() if count < 0 else count
	var m0: ArrayMesh = b.commit()
	for i in n:
		b.v[i] = bulk(b.v[i])
	var a0 := m0.surface_get_arrays(0)
	var a1 := (b.commit() as ArrayMesh).surface_get_arrays(0)
	a1[Mesh.ARRAY_BONES] = a0[Mesh.ARRAY_BONES]
	a1[Mesh.ARRAY_WEIGHTS] = a0[Mesh.ARRAY_WEIGHTS]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a1, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out


# ---------------- the head's surface ----------------

# The head the way `d` points (from HEAD_C), without the grin's slot.
static func _base_r(d: Vector3) -> Vector3:
	var p := d * HEAD_R
	var front := smoothstep(-0.3, 0.7, d.z)
	var back := smoothstep(0.1, -0.7, d.z)
	# a big round cranium, its back full; the face below it a little shorter
	p.y *= 0.95 if d.y > 0.0 else 0.86
	p.z *= 1.0 + 0.06 * back * g(d.y - 0.15, 0.5)
	p.x *= 1.0 + 0.03 * g(d.y - 0.35, 0.3)
	# the lower face: round cheeks wide, the jaw tucking in under them to a small soft chin; flat under the jaw
	var low := clampf(-d.y, 0.0, 1.0)
	p.x *= 1.0 + 0.05 * g(d.y + 0.28, 0.25)
	p.x *= 1.0 - 0.36 * pow(smoothstep(0.4, 1.0, low), 1.5) * (0.45 + 0.55 * front)
	p.z *= 1.0 - 0.22 * smoothstep(0.35, 0.95, low) * (1.0 - front)
	p.y *= 1.0 - 0.08 * smoothstep(0.6, 0.98, low)
	if d.z > 0.0:
		var f := smoothstep(0.05, 0.6, d.z)
		var x := p.x
		var y := p.y
		var ax := absf(x)
		var z := 0.0
		# the lower face round the grin a soft muzzle, forward
		z += 0.022 * g2(x, y + 0.062, 0.09, 0.042)
		# a soft brow over each eye, his left cocked higher
		var ck := COCK * smoothstep(0.0, 0.07, x)
		var yb := EYE.y + 0.036 + ck + 0.9 * (ax - EYE.x) * (ax - EYE.x)
		z += 0.011 * g(y - yb, 0.013) * smoothstep(0.125, 0.085, ax) * smoothstep(0.004, 0.02, ax)
		# round sockets: the big eyes sit in them
		z -= 0.021 * g2(ax - EYE.x, y - EYE.y - ck * 0.6, 0.029, 0.028)
		# a little upturned button nose, round nostrils
		z += 0.004 * g(x, 0.012) * smoothstep(0.03, 0.0, y) * smoothstep(NOSE_Y - 0.005, NOSE_Y + 0.01, y)
		z += 0.021 * g2(x, y - NOSE_Y, 0.016, 0.0135)
		z += 0.007 * (g2(x - 0.014, y - NOSE_Y + 0.004, 0.008, 0.007) + g2(x + 0.014, y - NOSE_Y + 0.004, 0.008, 0.007))
		# round apple cheeks pushed up by the grin
		z += 0.02 * g2(ax - 0.083, y + 0.03, 0.03, 0.026)
		p.x += signf(x) * 0.008 * g2(ax - 0.11, y + 0.03, 0.03, 0.03) * f
		# a soft round chin
		z += 0.011 * g2(x, y + 0.113, 0.042, 0.018)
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
	var lip := exp(-pow((dy - hh - 0.0045) / 0.005, 2.0)) * smoothstep(MOUTH_W + 0.012, MOUTH_W - 0.004, ax)
	return Vector2(in_m, lip)


static func _head_r(d: Vector3) -> Vector3:
	var p := _base_r(d)
	if d.z > 0.2:
		var f := smoothstep(0.2, 0.6, d.z)
		var s := _slot(p.x, p.y)
		p.z += (0.005 * s.y - MOUTH_D * s.x) * f
		# the corners tucked into dimples
		var cx := absf(p.x) - MOUTH_W - 0.003
		p.z -= 0.0035 * g2(cx, p.y - grin_y(MOUTH_W), 0.007, 0.009) * f
	return p


# The head's surface at face position (x, y) (from HEAD_C), base or with the slot.
static func surface_at(x: float, y: float, slot := false) -> Vector3:
	var d := Vector3(x / HEAD_R.x, y / HEAD_R.y, 0.0)
	d.z = sqrt(maxf(0.04, 1.0 - d.x * d.x - d.y * d.y))
	d = d.normalized()
	for i in 8:
		var p := _head_r(d) if slot else _base_r(d)
		d = (d + Vector3((x - p.x) / HEAD_R.x, (y - p.y) / HEAD_R.y, 0.0)).normalized()
	return HEAD_C + (_head_r(d) if slot else _base_r(d))


static func eye_center(s: float) -> Vector3:
	var ck := COCK * 0.6 * maxf(s, 0.0)
	var rim := surface_at(EYE.x * s, EYE.y + ck)
	return Vector3(EYE.x * s, HEAD_C.y + EYE.y + ck, rim.z - EYE_R + 0.009)


# ---------------- the mesh ----------------

static func head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	b.paint(Color(1, 1, 1, 1), P_FACE)
	# rows closest through the grin and the eyes, columns closest at the front; the top of his head (under the hat) sparse
	var ths := _spread(64, 0.0, PI, func(th: float) -> float:
		return 1.0 + 2.6 * exp(-pow((th - 1.0) / 0.2, 2.0)) + 1.6 * exp(-pow((th - 1.74) / 0.18, 2.0)) \
				+ 0.8 * smoothstep(0.6, 0.9, th) * smoothstep(2.1, 1.9, th) - 0.5 * smoothstep(2.2, 2.7, th))
	var phs := _spread(72, -PI, PI, func(ph: float) -> float:
		return 1.0 + 2.6 * exp(-pow(ph / 0.95, 2.0)))
	var rows := []
	var pts := PackedVector3Array()
	for th: float in ths:
		var row := []
		for j in 72:
			var ph: float = phs[j]
			var p: Vector3 = HEAD_C + _head_r(Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph)))
			row.append(p)
			pts.append(p)
		rows.append(row)
	grid_fixed(b, rows, func(p: Vector3) -> Vector3: return p - HEAD_C, true)
	_cache["head_pts"] = pts
	# the neck (the figure's, thin): its foot slips into the torso's sheath, its top up inside the head
	b.group()
	b.use(M.rule())
	b.paint(Color(1, 1, 1, 0.5), P_SKIN)
	var nr := []
	for i in 12:
		var y := lerpf(1.84, 2.07, float(i) / 11.0)
		var ring := []
		for j in 24:
			var a := TAU * j / 24.0
			var r := K.curve(M.NECK, minf(y, 2.04))
			ring.append(bulk(Vector3(cos(a) * r, y, sin(a) * r * 1.05 + M.neck_zc(y))))
		nr.append(ring)
	b.tube(nr, false)
	b.use(K.HEAD)
	for s: float in [-1.0, 1.0]:
		b.group()
		_ear(b, s)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_EYE)
		blob_fixed(b, eye_center(s), 10, 16, func(d: Vector3) -> Vector3: return d * EYE_R)
		_horn(b, s)
	_earring(b)
	_teeth(b)
	_cache["head"] = b.commit()
	return _cache["head"]


# A big pointed ear: out, up and a little back from the side of his head, cupped toward the front (bent like a gutter,
# so its faces never cross), its rim rolled, the tip a little curled. COLOR.r: how far into the bowl (the shader's deeper
# red inside).
static func _ear(b, s: float) -> void:
	var c := HEAD_C + EAR_ROOT * Vector3(s, 1, 1)
	var along := Vector3(0.84 * s, 0.5, -0.2).normalized()
	var fn := Vector3(0.25 * s, 0.05, 1.0)
	fn = (fn - along * fn.dot(along)).normalized()
	var across := along.cross(fn).normalized()
	if across.y < 0.0:
		across = -across
	var L := 0.25
	var W := 0.068
	var T := 0.009
	var lat := 14
	var lon := 16
	var base: int = b.v.size()
	b.paint(Color(0, 0, 0, 1), P_EAR)
	blob_fixed(b, c, lat, lon, func(d: Vector3) -> Vector3:
		var t := (d.y + 1.0) * 0.5
		var v := d.z
		var w := d.x
		# the outline: broad at the root, a long point; the top edge fuller
		var prof := pow(sin(PI * clampf(0.08 + 0.92 * t, 0.0, 1.0)), 0.75) * (1.0 - 0.32 * t)
		var vv := v * W * prof * (1.12 if v > 0.0 else 0.88)
		var gutter := -0.016 * prof * (1.0 - v * v) * smoothstep(0.0, 0.3, t)
		var rim := 0.003 * prof * smoothstep(0.6, 0.95, absf(v)) * maxf(w, 0.0)
		var bend := 0.03 * t * t * t
		return along * (t * L) + across * (vv + bend) + fn * (T * prof * w + gutter + rim - 0.01 * t * t))
	# the bowl: front face, away from the rim and the root
	for k in (lat + 1) * lon:
		var i := k / lon
		var j := k % lon
		var th := PI * float(i) / lat
		var ph := TAU * float(j) / lon
		var dx := sin(th) * sin(ph)
		var dz := sin(th) * cos(ph)
		var t := float(i) / lat
		var inner := smoothstep(0.0, 0.5, dx) * smoothstep(0.85, 0.45, absf(dz)) * smoothstep(0.08, 0.25, t) * smoothstep(0.98, 0.8, t)
		b.col[base + k] = Color(inner, 0, 0, 1)


# The ear's frame (for the earring).
static func _ear_frame(s: float) -> Array:
	var along := Vector3(0.84 * s, 0.5, -0.2).normalized()
	var fn := Vector3(0.25 * s, 0.05, 1.0)
	fn = (fn - along * fn.dot(along)).normalized()
	var across := along.cross(fn).normalized()
	if across.y < 0.0:
		across = -across
	return [HEAD_C + EAR_ROOT * Vector3(s, 1, 1), along, across, fn]


# A small gold hoop through the lower edge of his left ear.
static func _earring(b) -> void:
	var fr := _ear_frame(1.0)
	var t := 0.4
	var prof := pow(sin(PI * (0.08 + 0.92 * t)), 0.75) * (1.0 - 0.32 * t)
	var edge: Vector3 = (fr[0] as Vector3) + (fr[1] as Vector3) * (t * 0.25) - (fr[2] as Vector3) * (0.068 * prof * 0.88 - 0.006)
	var down: Vector3 = -(fr[2] as Vector3)
	var nrm: Vector3 = fr[1]
	var c: Vector3 = edge + down * 0.012
	var u := down
	var w := nrm.cross(u).normalized()
	var path := []
	for k in 33:
		var a := TAU * k / 32.0
		path.append(c + (u * cos(a) + w * sin(a)) * 0.0135)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.round_tube(path, nrm, 8, func(_t: float) -> float: return 0.0024, false)


# A small dark horn at his temple, curving out and up, ringed (UV.y along it).
static func _horn(b, s: float) -> void:
	# (out of his temple just under the shako's brim, out sideways clear of it, then up beside the hat's wall and curling
	# a little back toward it: never through the brim or the visor)
	var hf := hat_frame()
	var up: Vector3 = hf[1]
	var a := 1.32 * s
	var dir: Vector3 = (hf[2] as Vector3) * cos(a) + (hf[3] as Vector3) * sin(a)
	var r0 := _r0_smooth(a)
	var base_c: Vector3 = hf[0]
	var at := func(rr: float, h: float) -> Vector3: return base_c + up * h + dir * rr
	var guess: Vector3 = at.call(r0, -0.022)
	var root := HEAD_C + _base_r((guess - HEAD_C).normalized())
	var out := (root - HEAD_C).normalized()
	var pts := [root - out * 0.012, root + out * 0.008, at.call(r0 + 0.034, -0.016), at.call(r0 + 0.056, 0.004),
			at.call(r0 + 0.066, 0.036), at.call(r0 + 0.058, 0.066), at.call(r0 + 0.044, 0.084)]
	var path := K.spline(pts, 18)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_HORN)
	b.round_tube(path, Vector3.FORWARD, 10, func(t: float) -> float:
		return 0.0165 * (1.0 - pow(t, 1.15) * 0.93) * (1.0 + 0.05 * pow(absf(sin(t * 18.0)), 0.6) * (1.0 - t)))


# Small pointed teeth in the grin, upper and lower interleaved (a cheerful zigzag), a little fang either side up top.
# [x, upper, width, length (of the slot), fang]
const TEETH := [[-0.0105, 1, 0.0088, 0.62, 0], [0.0105, 1, 0.0088, 0.62, 0], [-0.031, 1, 0.0082, 0.95, 1], [0.031, 1, 0.0082, 0.95, 1],
		[-0.05, 1, 0.0078, 0.6, 0], [0.05, 1, 0.0078, 0.6, 0], [-0.067, 1, 0.0072, 0.55, 0], [0.067, 1, 0.0072, 0.55, 0],
		[-0.081, 1, 0.006, 0.5, 0], [0.081, 1, 0.006, 0.5, 0],
		[0.0, 0, 0.0082, 0.5, 0], [-0.021, 0, 0.0082, 0.52, 0], [0.021, 0, 0.0082, 0.52, 0], [-0.041, 0, 0.0078, 0.55, 0],
		[0.041, 0, 0.0078, 0.55, 0], [-0.059, 0, 0.0072, 0.5, 0], [0.059, 0, 0.0072, 0.5, 0], [-0.075, 0, 0.0062, 0.45, 0],
		[0.075, 0, 0.0062, 0.45, 0]]
static func _teeth(b) -> void:
	for i in TEETH.size():
		var e: Array = TEETH[i]
		var x: float = e[0]
		var upper: bool = int(e[1]) == 1
		var wid: float = e[2]
		var fang := float(e[4])
		var hh := grin_h(x)
		var yc := grin_y(x)
		var len: float = hh * 2.0 * float(e[3])
		var y_gum := yc + (hh + 0.002) * (1.0 if upper else -1.0)
		var face := surface_at(x, y_gum)
		var z := face.z - 0.0065
		var dirn := -1.0 if upper else 1.0
		var c := Vector3(x, HEAD_C.y + y_gum + dirn * (len * 0.5 - 0.002), z)
		# (each leans a touch with the grin's curve)
		var tilt := -2.0 * MOUTH_K * x * dirn * 0.5 + (K.hash1(i * 3.7 + 1.3) - 0.5) * 0.12
		b.paint(Color(1, 1, 1, 1.0 if upper else 0.5), P_TOOTH)
		b.group()
		blob_fixed(b, c, 5, 8, func(d: Vector3) -> Vector3:
			var along := d.y * dirn          # +1 at the tip
			var taper := lerpf(1.0, lerpf(0.34, 0.18, fang), smoothstep(-0.5, 1.0, along))
			var q := Vector3(d.x * wid * taper, d.y * (len + 0.004) * 0.5, d.z * 0.0062 * taper)
			q.x += tilt * q.y
			return q)


# ---------------- the crown: a band shako ----------------

# The hat's frame (model space): [origin on its base plane, up, front, his left].
static func hat_frame() -> Array:
	var up := Vector3(sin(HAT_COCK), cos(HAT_COCK) * cos(HAT_BACK), -sin(HAT_BACK)).normalized()
	var fr := (Vector3.BACK - up * up.z).normalized()
	var lf := up.cross(fr).normalized()
	return [HEAD_C + Vector3(-0.004, 0.083, 0.004), up, fr, lf]


# Where the hat's base sits on his head the way `a` points round its axis (0 his front, toward his left): how far out.
static func _hat_r0(a: float) -> float:
	var hf := hat_frame()
	var o: Vector3 = hf[0]
	var dir: Vector3 = (hf[2] as Vector3) * cos(a) + (hf[3] as Vector3) * sin(a)
	var lo := 0.0
	var hi := 0.3
	for i in 26:
		var mid := (lo + hi) * 0.5
		var q := o + dir * mid
		var dd := q - HEAD_C
		var surf := _head_r(dd.normalized())
		if dd.length() < surf.length():
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


# A point of the hat: `a` round, `h` up its axis from the base plane, `d` out from its wall.
static func hat_point(a: float, h: float, d := 0.0) -> Vector3:
	var hf := hat_frame()
	var dir: Vector3 = (hf[2] as Vector3) * cos(a) + (hf[3] as Vector3) * sin(a)
	var r := _r0_smooth(a) * (1.0 + HAT_FLARE * clampf(h / HAT_H, 0.0, 1.2)) + d
	return (hf[0] as Vector3) + (hf[1] as Vector3) * h + dir * r


static var _r0s := PackedFloat32Array()
# The base's radius, a little out from the head and smoothed round (so the hat is a hat, not the head's dents).
static func _r0_smooth(a: float) -> float:
	if _r0s.is_empty():
		_r0s.resize(64)
		var raw := []
		for k in 64:
			raw.append(_hat_r0(TAU * k / 64.0))
		for k in 64:
			var s := 0.0
			for m in range(-3, 4):
				s += float(raw[(k + m + 64) % 64])
			_r0s[k] = s / 7.0 + 0.006
	var f := fposmod(a / TAU, 1.0) * 64.0
	var i := int(f) % 64
	return lerpf(_r0s[i], _r0s[(i + 1) % 64], f - floorf(f))


static func hat_mesh() -> ArrayMesh:
	if _cache.has("hat"):
		return _cache["hat"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var hf := hat_frame()
	var up: Vector3 = hf[1]
	var fr: Vector3 = hf[2]
	var lf: Vector3 = hf[3]
	var n := 56
	# the body: crimson felt, tucked into the head at its foot (UV2: x up it, y round it from his front)
	var rings := []
	var hs := [-0.02, -0.004, 0.012, 0.03, 0.06, 0.09, 0.12, 0.15, 0.18, 0.2, HAT_H - 0.006]
	for h: float in hs:
		var ring := []
		for k in n:
			ring.append(hat_point(TAU * k / n, h))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_HAT)
	var u2 := []
	for h: float in hs:
		u2.append(Vector2(h / HAT_H, 0.0))
	_tube_uv2(b, rings, hs)
	# the top: black patent, a little dished, its rim rolled over
	var top_rows := []
	var tr := [1.0, 0.985, 0.95, 0.75, 0.45, 0.0]
	var tz := [HAT_H - 0.006, HAT_H + 0.002, HAT_H + 0.003, HAT_H - 0.001, HAT_H - 0.003, HAT_H - 0.004]
	for i in tr.size():
		var row := []
		for k in n:
			var a := TAU * k / n
			var p0 := hat_point(a, HAT_H)
			var cen: Vector3 = (hf[0] as Vector3) + up * HAT_H
			row.append(cen + (p0 - cen) * float(tr[i]) + up * (float(tz[i]) - HAT_H))
		top_rows.append(row)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BOOT)
	grid_fixed(b, top_rows, func(_p: Vector3) -> Vector3: return up, true)
	# gold bands, a rounded cord at the foot and the top
	for e in [[0.004, 0.026, 0.0045], [HAT_H - 0.026, HAT_H - 0.002, 0.004]]:
		var br := []
		for i in 7:
			var t := float(i) / 6.0
			var h := lerpf(float(e[0]), float(e[1]), t)
			var ring := []
			for k in n:
				ring.append(hat_point(TAU * k / n, h, float(e[2]) * pow(sin(PI * t), 0.6) + 0.0006))
			br.append(ring)
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		b.tube(br, false)
	_visor(b, hf)
	_badge(b, hf)
	_chin_cord(b, hf)
	_plume(b, hf)
	var m := b.commit_rigid()
	# (in head-bone space: the crown hangs on the head bone)
	var to_bone := K.space("head")
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		v[i] = to_bone * v[i]
		nn[i] = (to_bone.basis * nn[i]).normalized()
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nn
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_cache["hat"] = out
	return out


# The Bag's tube with UV2 = (height up the hat, round from his front) per vertex.
static func _tube_uv2(b, rings: Array, hs: Array) -> void:
	var base: int = b.v.size()
	b.tube(rings, false)
	var n: int = rings[0].size()
	for i in rings.size():
		for k in n:
			b.uv2[base + i * n + k] = Vector2(float(hs[i]) / HAT_H, float(k) / n)


# The visor: a black patent peak out over his brow, sloping down, its edge rounded.
static func _visor(b, hf: Array) -> void:
	var up: Vector3 = hf[1]
	var rings := []
	var na := 26
	var a0 := 1.25
	for i in na + 1:
		var a := lerpf(-a0, a0, float(i) / na)
		var reach := 0.062 * pow(maxf(cos(a * PI * 0.5 / a0), 0.0), 0.7) + 0.002
		var root := hat_point(a, 0.006, -0.004)
		var dir := (hat_point(a, 0.006, 0.01) - root).normalized()
		var tip := root + dir * reach - up * reach * 0.42
		var mid := root + dir * reach * 0.5 - up * reach * 0.16
		var ring := []
		var th := 0.0032 * (0.4 + 0.6 * pow(maxf(cos(a * PI * 0.5 / a0), 0.0), 0.5))
		var sp := K.spline([root, mid, tip], 16)
		var nrm := (dir * 0.3 + up).normalized()
		for j in 12:
			var t := TAU * j / 12.0
			# a flat oval section: across the peak (root to tip) and its thickness
			var f := (0.5 - 0.5 * cos(t)) * 16.0
			var k := mini(int(f), 15)
			var p: Vector3 = (sp[k] as Vector3).lerp(sp[k + 1], f - k)
			ring.append(p + nrm * th * sin(t))
		rings.append(ring)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BOOT)
	b.tube(rings, true)


# The badge: a gold sunburst on the front of the hat, a crimson enamel boss in it with a gold flame (the shader's).
static func badge_frame() -> Array:
	var hf := hat_frame()
	var h := 0.098
	var c := hat_point(0.0, h, 0.004)
	var nrm := (hat_point(0.0, h, 0.02) - hat_point(0.0, h, 0.0)).normalized()
	var upv: Vector3 = ((hf[1] as Vector3) - nrm * nrm.dot(hf[1])).normalized()
	var rt := upv.cross(nrm).normalized()
	return [c, nrm, upv, rt]


static func _badge(b, _hf: Array) -> void:
	var bf := badge_frame()
	var c: Vector3 = bf[0]
	var nrm: Vector3 = bf[1]
	var upv: Vector3 = bf[2]
	var rt: Vector3 = bf[3]
	# the sunburst: a thick star of twelve rays, long and short
	var rows := []
	var nr := 48
	for i in 4:
		var row := []
		for k in nr:
			var a := TAU * k / nr
			var ray := 0.5 + 0.5 * cos(a * 12.0)
			var longer := 0.5 + 0.5 * cos(a * 6.0)
			var r := (0.026 + (0.016 + 0.01 * longer) * pow(ray, 3.0)) * (1.0 if i < 2 else 0.86)
			if i == 3:
				r = 0.0
			var lift: float = [0.0, 0.004, 0.0048, 0.005][i]
			row.append(c + (upv * sin(a) + rt * cos(a)) * r * 1.05 + nrm * (lift - 0.002))
		rows.append(row)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	grid_fixed(b, rows, func(_p: Vector3) -> Vector3: return nrm, true)
	# the boss: a domed oval of enamel ringed in gold
	b.group()
	b.paint(Color(1, 1, 1, 0.5), P_GOLD)
	blob_fixed(b, c + nrm * 0.004, 8, 20, func(d: Vector3) -> Vector3:
		return rt * d.x * 0.018 + upv * d.y * 0.021 + nrm * d.z * 0.0045)


# The chin cord, worn up: a gold cord looped across the visor from side to side, sagging in the middle.
static func _chin_cord(b, hf: Array) -> void:
	var up: Vector3 = hf[1]
	var pts := []
	for i in 9:
		var t := float(i) / 8.0
		var a := lerpf(-1.05, 1.05, t)
		var sag := sin(PI * t)
		pts.append(hat_point(a, 0.016 - 0.012 * sag, 0.004 + 0.017 * pow(sag, 0.8)) - up * 0.004 * sag)
	var path := K.spline(pts, 30)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_BRAID)
	b.round_tube(path, up, 8, func(_t: float) -> float: return 0.0034)
	# a gold button at each end
	for a: float in [-1.12, 1.12]:
		var c := hat_point(a, 0.02, 0.003)
		var nrm := (hat_point(a, 0.02, 0.02) - c).normalized()
		b.group()
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		blob_fixed(b, c, 6, 10, func(d: Vector3) -> Vector3:
			return d * 0.0075 * Vector3(1, 1, 1) - nrm * nrm.dot(d) * 0.0075 * 0.5)


# The plume: a gold tulip cup on top at the front and a little flame dancing in it (flickers in the shader's vertex()).
static func flame_base() -> Vector3:
	var hf := hat_frame()
	return (hf[0] as Vector3) + (hf[1] as Vector3) * (HAT_H + 0.03) + (hf[2] as Vector3) * 0.07


static func _plume(b, hf: Array) -> void:
	var up: Vector3 = hf[1]
	var fr: Vector3 = hf[2]
	var foot := (hf[0] as Vector3) + up * (HAT_H - 0.004) + fr * 0.07
	var path := K.spline([foot, foot + up * 0.012, foot + up * 0.024, foot + up * 0.034], 10)
	b.group()
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.round_tube(path, fr, 14, func(t: float) -> float:
		return 0.012 + 0.006 * smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.3, 0.5, t)) + 0.012 * smoothstep(0.45, 1.0, t) * smoothstep(1.02, 0.9, t) * (1.0 + 0.0), true)
	# the flame: a teardrop with three tongues, leaning back as if he marched into a breeze (UV.y up it)
	var base := flame_base()
	var back := -fr
	b.group()
	b.paint(Color(1, 1, 1, 1), P_FLAME)
	blob_fixed(b, base, 13, 16, func(d: Vector3) -> Vector3:
		var t := (d.y + 1.0) * 0.5
		var ang := atan2(d.x, d.z)
		var r := 0.024 * pow(sin(PI * clampf(t * 0.92 + 0.08, 0.0, 1.0)), 0.8) * (1.0 - 0.55 * t)
		r *= 1.0 + 0.28 * smoothstep(0.35, 0.8, t) * pow(0.5 + 0.5 * cos(3.0 * ang + 1.0 + t * 2.5), 2.0)
		var hgt := t * 0.15
		var lean := back * 0.05 * t * t
		var side := Vector3(d.x, 0.0, d.z)
		return up * (hgt - 0.006) + lean + side * r / maxf(side.length(), 1e-4) * minf(side.length() * 1.6, 1.0))


# ---------------- the material ----------------

static func material(skin_hex := "") -> ShaderMaterial:
	var params := {}
	for k in PALETTE:
		params[k + "_col"] = Color(PALETTE[k])
	if skin_hex != "":
		# a skin colour from the Wardrobe tints his skin (his clothes stay a bandleader's)
		var tint := Color(skin_hex)
		for k in ["skin", "skin_dark", "skin_light", "blush", "inner_ear"]:
			var c0 := Color(PALETTE[k])
			params[k + "_col"] = c0.lerp(tint * (c0.get_luminance() / maxf(tint.get_luminance(), 0.05)), 0.7)
	return K.material("imp_bandleader", "shader_type spatial;\nrender_mode diffuse_burley;\n" + _code(), params)


# A material of one body's own, the same shader and values (krampus.gd's: the mouth opens on it alone).
static func own(shared: ShaderMaterial) -> ShaderMaterial:
	var o := ShaderMaterial.new()
	o.shader = shared.shader
	for u in shared.shader.get_shader_uniform_list():
		o.set_shader_parameter(u["name"], shared.get_shader_parameter(u["name"]))
	return o


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


static func _code() -> String:
	if _cache.has("code"):
		return _cache["code"]
	var bf := badge_frame()
	var c := "const vec3 HEAD_C = %s;\nconst vec2 EYE = vec2(%.5f, %.5f);\nconst float EYE_R = %.5f;\nconst float COCK = %.5f;\n" \
			% [_v3(HEAD_C), EYE.x, EYE.y, EYE_R, COCK]
	c += "const float MOUTH_Y = %.5f;\nconst float MOUTH_K = %.5f;\nconst float MOUTH_W = %.5f;\nconst float MOUTH_H = %.5f;\nconst float NOSE_Y = %.5f;\n" \
			% [MOUTH_Y, MOUTH_K, MOUTH_W, MOUTH_H, NOSE_Y]
	c += "const vec3 EYE_CL = %s;\nconst vec3 EYE_CR = %s;\n" % [_v3(eye_center(1.0)), _v3(eye_center(-1.0))]
	c += "const vec3 BADGE_C = %s;\nconst vec3 BADGE_N = %s;\nconst vec3 BADGE_U = %s;\nconst vec3 BADGE_R = %s;\n" \
			% [_v3(bf[0]), _v3(bf[1]), _v3(bf[2]), _v3(bf[3])]
	c += "const vec3 FLAME_B = %s;\n" % _v3(flame_base())
	var code := SHADER.replace("$CONSTS", c)
	_cache["code"] = code
	return code


const SHADER := """
uniform vec3 skin_col; uniform vec3 skin_dark_col; uniform vec3 skin_light_col; uniform vec3 blush_col; uniform vec3 inner_ear_col;
uniform vec3 lips_col; uniform vec3 mouth_col; uniform vec3 tongue_col; uniform vec3 tooth_col; uniform vec3 ember_col;
uniform vec3 eye_col; uniform vec3 eye_hot_col; uniform vec3 eye_white_col; uniform vec3 pupil_col; uniform vec3 brow_col;
uniform vec3 horn_col; uniform vec3 horn_tip_col; uniform vec3 claw_col;
uniform vec3 jacket_col; uniform vec3 jacket_dark_col; uniform vec3 lining_col;
uniform vec3 gold_col; uniform vec3 gold_dark_col; uniform vec3 brass_col; uniform vec3 brass_dark_col; uniform vec3 silver_col; uniform vec3 pearl_col;
uniform vec3 black_col; uniform vec3 black_hi_col; uniform vec3 patent_col;
uniform vec3 hat_col; uniform vec3 enamel_col;
uniform vec3 flame_col; uniform vec3 flame_hot_col; uniform vec3 flame_tip_col;
uniform float mouth_open = 0.0;   // (0 shut .. 1 his jaw dropped its widest: scripts/mouth_rig.gd, on his own copy)
varying vec3 rp;
varying float part;
varying vec4 vcol;
varying float jaw_dy;

$CONSTS
const float JAW_TURN = 0.16;
const vec3 JAW_PIVOT = vec3(0.0, -0.035, -0.05);
const vec3 TAIL_ROOT = vec3(0.0, 1.13, -0.16);
const float BELT_Y = 1.385;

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
	if (abs(part - 15.0) < 0.5) {
		// the tail swishes, lazily, the tip most (looks only)
		float w = smoothstep(0.08, 0.7, length(rp - TAIL_ROOT));
		float t = TIME * 1.4;
		float sw = sin(t - w * 2.6) * 0.6 + sin(t * 0.47 + 1.3) * 0.4;
		VERTEX.x += 0.07 * w * w * sw;
		VERTEX.y += 0.014 * w * w * sin(t * 1.9 - w * 3.0);
	}
	if (abs(part - 13.0) < 0.5) {
		// the plume's flame flickers: licks sway and stretch, more toward the tips
		float t = UV.y;
		float k = t * t;
		vec3 q = rp - FLAME_B;
		float ph = TIME * 7.0;
		VERTEX.x += k * (0.009 * sin(ph + q.y * 60.0) + 0.005 * sin(ph * 1.7 + q.z * 90.0 + 1.0));
		VERTEX.z += k * (0.007 * sin(ph * 1.3 + q.y * 50.0 + 2.0) + 0.004 * sin(ph * 2.3 + q.x * 80.0));
		VERTEX.y += k * 0.01 * (0.5 + 0.5 * sin(ph * 0.9 + 0.7));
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
float aa(float v, float x) { return mix(v, 0.5, smoothstep(0.35, 1.0, fwidth(x))); }
float band(float d, float w) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(w - fw, w + fw, abs(d)); }
float inside(float d) { float fw = max(fwidth(d), 1e-5); return 1.0 - smoothstep(-fw, fw, d); }
float pw(float x, float y) { return pow(abs(x), y); }

vec3 bump(vec3 N, vec3 V, float h) {
	vec3 dpx = dFdx(V);
	vec3 dpy = dFdy(V);
	vec3 r1 = cross(dpy, N);
	vec3 r2 = cross(N, dpx);
	float det = dot(dpx, r1);
	vec3 gv = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * N - gv);
}

// how much a spot is in a crease (rest curvature): for soft shading in folds and hollows
float crease(vec3 p, vec3 n) {
	vec3 dpx = dFdx(p);
	vec3 dpy = dFdy(p);
	float kap = (dot(dFdx(n), dpx) + dot(dFdy(n), dpy)) / max(dot(dpx, dpx) + dot(dpy, dpy), 1e-10);
	return smoothstep(2.0, 18.0, -kap);
}

// polished metal indoors or out: the light faked from the reflected view (a sky above, a bright band at the horizon,
// the floor below), so gold reads as gold even where there is nothing to mirror
vec3 polish(vec3 base, vec3 dark, vec3 n, vec3 v, mat4 ivm) {
	vec3 rv = (ivm * vec4(reflect(-v, n), 0.0)).xyz;
	float sky = smoothstep(-0.3, 0.85, rv.y);
	float hz = exp(-pw((rv.y - 0.1) / 0.09, 2.0));
	float spot = pw(max(dot(normalize(rv), normalize(vec3(0.4, 0.75, 0.5))), 0.0), 24.0);
	vec3 c = mix(dark, base, 0.25 + 0.75 * sky);
	c += base * hz * 0.45 + vec3(1.0, 0.95, 0.85) * spot * 0.5;
	return c;
}

vec3 skin_tone(vec3 p) {
	float m = n3(p * 55.0);
	float f = aa(n3(p * 420.0), p.x * 420.0 + p.y * 420.0);
	return mix(skin_dark_col, skin_col, 0.82 + 0.18 * m) * (0.96 + 0.07 * f);
}

// crimson wool: a fine twill, a little mottled
vec3 wool(vec3 p, vec3 base, vec3 dark) {
	float x = (p.x + p.y + p.z) * 950.0;
	float tw = aa(0.5 + 0.5 * sin(x), x);
	float blot = n3(p * 22.0);
	float fz = aa(n3(p * 380.0), p.y * 380.0 + p.x * 380.0);
	return mix(dark, base, 0.74 + 0.26 * blot) * (0.9 + 0.07 * tw + 0.07 * fz);
}

// a twisted gold cord: ridges spiralling along it (u round, t along)
float cord(float u, float t, float turns) {
	float x = t * turns + u * 2.0;
	return aa(0.5 + 0.5 * cos(x * 6.2832), x);
}

// ---- the face's paint (q from HEAD_C)
vec3 face(vec3 c, vec3 q, inout float rough, inout float spec, inout vec3 emit) {
	float ax = abs(q.x);
	float s = q.x < 0.0 ? -1.0 : 1.0;
	if (q.z < 0.0) { return c; }
	// warm apples on the cheeks, lighter on the nose and brow
	c = mix(c, blush_col, 0.32 * exp(-pw((ax - 0.083) / 0.03, 2.0) - pw((q.y + 0.03) / 0.025, 2.0)));
	c = mix(c, skin_light_col, 0.3 * exp(-pw(q.x / 0.014, 2.0) - pw((q.y - NOSE_Y - 0.004) / 0.012, 2.0)));
	c = mix(c, skin_light_col, 0.12 * exp(-pw(q.x / 0.05, 2.0) - pw((q.y - 0.09) / 0.03, 2.0)));
	// a few darker freckles over the nose and cheeks (the cheek of him)
	vec3 fp = q * 140.0;
	vec3 fc = floor(fp);
	float fh = h3(fc + 31.0);
	if (fh > 0.72 && q.y < 0.0 && q.y > -0.05 && ax > 0.02 && ax < 0.1) {
		vec3 o = vec3(h3(fc + 1.5), h3(fc + 2.5), h3(fc + 3.5)) * 0.5 + 0.25;
		float fr = smoothstep(0.22, 0.12, length(fract(fp) - o));
		c = mix(c, skin_dark_col * 1.1, fr * 0.35);
	}
	// shade round the eyes' sockets
	float ck = COCK * 0.6 * step(0.0, q.x);
	vec2 eq = vec2(ax - EYE.x, q.y - EYE.y - ck);
	c *= 1.0 - 0.22 * exp(-pw((length(eq) - EYE_R * 1.02) / 0.01, 2.0));
	// the brows: thick dark tufts, his left arched high (cocked), his right drawn down at its inner end (scheming)
	float bx = (ax - 0.026) / 0.07;
	float ylift = s > 0.0 ? (0.052 + COCK + 0.018 * sin(3.1416 * clamp(bx, 0.0, 1.0))) : (0.044 + 0.016 * clamp(bx, 0.0, 1.0) + 0.006 * sin(3.1416 * clamp(bx, 0.0, 1.0)));
	float bw = mix(0.0062, 0.0028, clamp(bx, 0.0, 1.0));
	float bd = abs(q.y - EYE.y - ylift) - bw;
	float brow = inside(bd + 0.0008 * (n3(q * 900.0) - 0.5)) * smoothstep(-0.05, 0.05, bx) * smoothstep(1.08, 0.92, bx);
	c = mix(c, brow_col, brow * 0.92);
	// nostrils
	float nos = inside(length(vec2(ax - 0.0105, q.y - NOSE_Y + 0.0065) / vec2(0.0058, 0.0038)) - 1.0);
	c = mix(c, mouth_col, nos * 0.9);
	// the grin: dark inside, a tongue at the back, an ember's warmth in his throat; the lips a deeper red round it
	float ya = q.y - jaw_dy;
	float yc = grin_y(q.x);
	float hh = grin_h(q.x);
	float low = -jaw_move(vec3(q.x, yc - hh, q.z), face_jaw(vec3(q.x, yc - hh, q.z))).y;
	float top = yc + hh;
	float bot = yc - hh - low;
	float mid = 0.5 * (top + bot);
	float half_h = 0.5 * (top - bot);
	float lip = exp(-pw((abs(ya - mid) - half_h - 0.003) / 0.003, 2.0)) * smoothstep(MOUTH_W + 0.008, MOUTH_W - 0.01, ax);
	c = mix(c, lips_col, lip * 0.55);
	float m = inside(abs(ya - mid) - half_h + 0.0012) * inside(ax - MOUTH_W + 0.003);
	if (m > 0.0) {
		float gape = smoothstep(0.0, 0.02, low);
		float deep = smoothstep(half_h, 0.0, abs(ya - mid)) * smoothstep(MOUTH_W, 0.0, ax);
		vec3 mc = mouth_col * (1.0 + 0.8 * deep);
		mc = mix(mc, tongue_col * 0.7, smoothstep(0.3, 0.9, deep) * smoothstep(mid + 0.004, bot, ya) * 0.6);
		emit += ember_col * (0.04 + 0.16 * gape) * deep * deep * m;
		c = mix(c, mc, m);
		rough = mix(rough, 0.9, m);
	}
	// dimples at the grin's corners
	vec2 cq = vec2(ax - MOUTH_W - 0.004, q.y - grin_y(MOUTH_W));
	c *= 1.0 - 0.3 * exp(-dot(cq / vec2(0.004, 0.006), cq / vec2(0.004, 0.006)));
	return c;
}

void fragment() {
	vec3 c = vec3(1.0);
	float rough = 0.6;
	float spec = 0.4;
	float metal = 0.0;
	vec3 emit = vec3(0.0);
	vec3 back = vec3(0.0);
	float rim = 0.12;
	float h = 0.0;
	vec3 nv = normalize(NORMAL);
	vec3 rn = normalize((INV_VIEW_MATRIX * vec4(nv, 0.0)).xyz);
	float fold = crease(rp, rn);
	if (part < 1.5 || abs(part - 4.0) < 0.5 || abs(part - 15.0) < 0.5) {
		// his skin: red, a soft sheen, darker in the creases, warm where light comes through
		c = skin_tone(rp);
		c *= 1.0 - 0.28 * fold;
		rough = 0.48;
		spec = 0.45;
		back = skin_col * vec3(0.7, 0.25, 0.15) * 0.35;
		rim = 0.25;
		if (abs(part - 1.0) < 0.5) {
			// (the face takes no crease shade: measured per pixel it drew the facets' edges as dark seams)
			c = skin_tone(rp);
			rough = 0.55;
			spec = 0.32;
			c = face(c, rp - HEAD_C, rough, spec, emit);
		} else if (abs(part - 4.0) < 0.5) {
			c = mix(c, inner_ear_col, vcol.r * 0.85);
			back = mix(back, vec3(0.9, 0.18, 0.1) * 0.6, vcol.r);
		} else if (abs(part - 15.0) < 0.5) {
			c *= 0.92;
		} else if (vcol.a > 0.75 && abs(rp.x) > 0.9) {
			// the hands: knuckles a touch lighter
			c = mix(c, skin_light_col, 0.12 * n3(rp * 90.0));
		}
	} else if (part < 2.5) {
		// teeth: creamy, glossy, a little shade at the roots
		c = tooth_col * (0.92 + 0.08 * n3(rp * 300.0));
		float t = vcol.a > 0.75 ? 1.0 : 0.0;
		vec3 q = rp - HEAD_C;
		c *= 0.78 + 0.22 * smoothstep(-0.008, 0.006, (q.y - grin_y(q.x)) * (t > 0.5 ? -1.0 : 1.0));
		rough = 0.25;
		spec = 0.55;
	} else if (part < 3.5) {
		// his eyes: big, amber, glowing; round pupils glancing slyly to his left; the lids at a scheming slant, his left
		// lifted under the cocked brow; a blink now and then
		float s = rp.x > 0.0 ? 1.0 : -1.0;
		vec3 ec = s > 0.0 ? EYE_CL : EYE_CR;
		vec2 v = (rp.xy - ec.xy) / EYE_R;
		vec2 look = vec2(0.09, 0.03);
		float rr = length(v - look);
		float ir = 0.6;
		vec3 iris = mix(eye_hot_col, eye_col, smoothstep(0.12, 0.5, rr));
		iris = mix(iris, eye_col * 0.55, smoothstep(0.42, 0.6, rr));
		float ang = atan(v.y - look.y, v.x - look.x);
		iris *= 0.86 + 0.2 * (0.5 + 0.5 * sin(ang * 19.0 + 2.0 * sin(ang * 3.0))) * smoothstep(0.2, 0.45, rr);
		float pupil = inside(rr - 0.21);
		vec3 e = mix(iris, pupil_col, pupil);
		float in_i = inside(rr - ir);
		vec3 white = eye_white_col * (0.92 - 0.1 * smoothstep(0.5, 1.0, length(v)));
		e = mix(white, e, in_i);
		e = mix(e, eye_col * 0.3, band(rr - ir, 0.03) * 0.8);
		// catchlights
		float gl = inside(length(v - look - vec2(-0.2, 0.22)) - 0.11) + 0.7 * inside(length(v - look - vec2(0.17, -0.18)) - 0.05);
		e = mix(e, vec3(1.0), clamp(gl, 0.0, 1.0));
		emit += iris * in_i * (1.0 - pupil) * 0.32 + eye_hot_col * gl * 0.1;
		// the lids
		float cyc = mod(TIME + 0.7, 4.6);
		float bl = smoothstep(0.0, 0.06, cyc) * smoothstep(0.19, 0.12, cyc);
		float cyc2 = mod(TIME + 3.1, 10.3);
		bl = max(bl, smoothstep(0.0, 0.06, cyc2) * smoothstep(0.19, 0.12, cyc2));
		float lid_y = (s > 0.0 ? 0.5 : 0.36) + 0.22 * v.x * s;
		// (shut, the upper lid comes down to meet the lower one on a seam a little below the middle: a dark lash line
		// along it and a soft crease above, so a blink reads as closed eyes, not bare red balls)
		float seam = -0.24 + 0.1 * v.x * s - 0.14 * (1.0 - v.x * v.x);
		lid_y = mix(lid_y, seam, bl);
		float lo_y = mix(-0.64 + 0.08 * v.x * s, seam - 0.01, bl);
		float lid = smoothstep(lid_y - 0.04, lid_y + 0.04, v.y);
		float lower_lid = smoothstep(lo_y + 0.04, lo_y - 0.04, v.y);
		float l = max(lid, lower_lid);
		vec3 lc = skin_tone(rp) * (0.86 - bl * (0.22 * smoothstep(0.45, 0.0, abs(v.y - lid_y)) + 0.1 * smoothstep(0.5, 1.0, length(v))));
		c = mix(e, lc, l);
		c *= 1.0 - mix(0.72, 0.88, bl) * band(v.y - lid_y, mix(0.06, 0.1, bl));
		// shut: little lashes curling down from the seam
		float lx = fract((v.x + 1.0) * 4.2) - 0.5;
		float lash = band(lx + 0.25 * (v.y - lid_y) / 0.16, 0.09) * step(lid_y - 0.16 + 0.12 * abs(v.x), v.y) * step(v.y, lid_y)
				* smoothstep(0.85, 0.55, abs(v.x));
		c *= 1.0 - 0.8 * lash * bl;
		c *= 1.0 - 0.3 * bl * exp(-pw((v.y - lid_y - 0.5) / 0.1, 2.0)) * step(0.0, v.y - lid_y);
		emit *= 1.0 - l;
		rough = mix(0.08, 0.62, l);
		spec = mix(0.7, 0.3, l);
	} else if (part < 5.5) {
		// horns: dark, ringed, lighter at the tips
		float t = UV.y;
		float ridge = 0.5 + 0.5 * sin(t * 70.0);
		c = mix(horn_col, horn_tip_col, smoothstep(0.45, 1.0, t)) * (0.88 + 0.16 * ridge);
		h = 0.0005 * ridge * (1.0 - t);
		rough = 0.35;
		spec = 0.5;
	} else if (part < 6.5) {
		c = claw_col * (0.9 + 0.15 * n3(rp * 200.0));
		c = mix(c, claw_col * 2.2, smoothstep(0.6, 1.0, UV.y) * 0.25);
		rough = 0.22;
		spec = 0.6;
	} else if (part < 7.5) {
		// the band jacket: crimson wool, gold braid painted where it runs flat
		c = wool(rp, jacket_col, jacket_dark_col);
		rough = 0.78;
		spec = 0.28;
		rim = 0.35;
		float ax = abs(rp.x);
		float gold_m = 0.0;
		if (vcol.a > 0.9) {
			// the coat's front comes down past the belt to a shallow point, cut away over his hips to the tails
			float ff = smoothstep(-0.03, 0.05, rp.z);
			float hem = BELT_Y - 0.004 - ff * (0.006 + 0.016 * pw(1.0 - smoothstep(0.0, 0.17, ax), 1.4));
			if (rp.y < hem && ax < 0.4) {
				// his black trousers: a fly with its stitched J, a soft shade into the crotch, the gold stripe up each side
				c = mix(black_hi_col, black_col, 0.6 + 0.4 * n3(rp * 30.0)) * (0.9 + 0.1 * aa(n3(rp * 400.0), rp.y * 400.0));
				rim = 0.2;
				rough = 0.75;
				spec = 0.4;
				float fr = step(0.0, rp.z);
				c *= 1.0 - 0.55 * band(rp.x, 0.0009) * fr * step(0.985, rp.y);
				float dj = rp.y > 1.0 ? abs(rp.x - 0.021) : abs(length(vec2(rp.x, rp.y - 1.0)) - 0.021);
				c *= 1.0 - 0.4 * band(dj, 0.0007) * fr * step(0.0, rp.x) * step(rp.y, min(hem - 0.004, 1.2));
				c *= 1.0 + 0.12 * fr * step(0.0, rp.x) * step(rp.x, 0.021) * step(1.0, rp.y) * step(rp.y, 1.2);
				c *= 1.0 - 0.18 * smoothstep(1.05, 0.955, rp.y) * exp(-pw(rp.x / 0.04, 2.0)) * fr;
				float xc = 0.08;
				float a2 = atan(rp.z, ax - xc);
				float r2 = length(vec2(rp.z, ax - xc));
				float st = band(a2 * r2 - 0.0055, 0.0018) + band(a2 * r2 + 0.0055, 0.0018);
				vec3 sgc = polish(gold_col, gold_dark_col, nv, VIEW, INV_VIEW_MATRIX);
				c = mix(c, sgc, clamp(st, 0.0, 1.0) * step(0.0, ax - xc));
				rough = mix(rough, 0.35, clamp(st, 0.0, 1.0));
			} else if (ax < 0.24 && rp.z > 0.02) {
				// the front: closed down the middle, a gold piping either side of the closure; gold piping round the hem
				gold_m = band(ax - 0.013, 0.0022) * step(hem, rp.y);
				gold_m = max(gold_m, band(rp.y - hem - 0.003, 0.0026) * step(rp.y, BELT_Y - 0.002));
				c *= 1.0 - 0.35 * band(ax, 0.0012);
			} else if (ax < 0.2 && rp.z < -0.02) {
				// the back: two curving braids down the seams to the tails' buttons, a knot at the top of each
				float xs = 0.045 + 0.06 * smoothstep(1.32, 1.82, rp.y);
				float d = ax - xs;
				gold_m = band(d, 0.0022) * step(BELT_Y + 0.01, rp.y) * smoothstep(1.86, 1.8, rp.y);
				vec2 kq = vec2(ax - 0.105, rp.y - 1.8);
				gold_m = max(gold_m, band(length(kq) - 0.016, 0.002) * step(rp.y, 1.8));
			}
			if (ax > 0.7) {
				// the sleeves: an Austrian knot of braid over each cuff (a pointed loop on the outside of the forearm)
				vec3 cen = vec3(rp.x, 1.8213, -0.012);
				vec2 r = vec2(rp.y - cen.y, rp.z - cen.z);
				float ang = atan(r.x, -r.y * sign(rp.x));
				float arc = ang * 0.04;
				float tip = 0.86 - 2.2 * abs(arc) - 0.25 * arc * arc * 40.0;
				float knot = band(ax - tip, 0.0022) * step(abs(arc), 0.028) * step(0.79, ax);
				float loop2 = band(length(vec2((ax - 0.8) * 0.8, arc)) - 0.012, 0.0018);
				gold_m = max(gold_m, max(knot, loop2 * step(0.0, ax - 0.79)));
			}
		} else if (vcol.a > 0.6) {
			// a cuff: crimson, two rows of gold braid round it
			float t = UV.y;
			gold_m = band(t - 0.25, 0.1) + band(t - 0.72, 0.1);
		} else if (vcol.a > 0.35) {
			// the tails: crimson outside with gold piping round the edges, old-gold satin lining inside
			bool outer_face = UV.x < 0.5;
			float u = outer_face ? UV.x * 2.0 : (1.0 - UV.x) * 2.0;
			if (!outer_face) {
				c = lining_col * (0.8 + 0.25 * n3(rp * 40.0)) * (0.85 + 0.3 * pow(abs(1.0 - abs(dot(nv, VIEW))), 2.0));
				rough = 0.35;
				spec = 0.55;
			}
			gold_m = band(min(u, 1.0 - u), 0.06) + smoothstep(0.93, 0.97, UV.y);
			gold_m *= outer_face ? 1.0 : 0.0;
		} else {
			// the collar: crimson, gold along its top
			gold_m = 0.0;
		}
		gold_m = clamp(gold_m, 0.0, 1.0);
		if (gold_m > 0.0) {
			float gm;
			vec3 gc = polish(gold_col, gold_dark_col, nv, VIEW, INV_VIEW_MATRIX);
			gc *= 0.85 + 0.2 * cord(0.0, (rp.x + rp.y + rp.z) * 200.0, 1.0);
			c = mix(c, gc, gold_m);
			rough = mix(rough, 0.3, gold_m);
			spec = mix(spec, 0.6, gold_m);
			metal = mix(metal, 0.45, gold_m);
			h += 0.0008 * gold_m;
		}
		c *= 1.0 - 0.3 * fold;
	} else if (part < 8.5) {
		if (vcol.a < 0.75) {
			// the badge's boss: crimson enamel, a gold flame on it, a gold rim
			vec3 q = rp - BADGE_C;
			vec2 v = vec2(dot(q, BADGE_R), dot(q, BADGE_U)) / vec2(0.018, 0.021);
			float r = length(v);
			// the flame: a teardrop with a lick either side
			vec2 f = v * vec2(1.0, 1.0) + vec2(0.0, 0.25);
			float drop = length(f * vec2(1.0, 0.75)) - 0.42 + 0.35 * smoothstep(-0.2, 0.9, f.y) * (1.0 - smoothstep(0.0, 0.3, abs(f.x)));
			float lick = length((vec2(abs(v.x), v.y) - vec2(0.38, 0.1)) * vec2(1.6, 0.9)) - 0.2;
			float fl = inside(min(drop, lick));
			vec3 en = enamel_col * (0.8 + 0.4 * smoothstep(0.9, 0.2, r));
			vec3 gc = polish(gold_col, gold_dark_col, nv, VIEW, INV_VIEW_MATRIX);
			float rimg = smoothstep(0.78, 0.86, r);
			float g = max(fl, rimg);
			c = mix(en, gc, g);
			rough = mix(0.1, 0.25, g);
			spec = 0.7;
			metal = 0.4 * g;
		} else {
			c = polish(gold_col, gold_dark_col, nv, VIEW, INV_VIEW_MATRIX);
			rough = 0.24;
			spec = 0.65;
			metal = 0.5;
		}
	} else if (part < 9.5) {
		// gold cord
		c = polish(gold_col, gold_dark_col, nv, VIEW, INV_VIEW_MATRIX);
		float cr = cord(UV.x, UV.y, 70.0);
		c *= 0.72 + 0.4 * cr;
		h = 0.0006 * cr;
		rough = 0.32;
		spec = 0.6;
		metal = 0.45;
	} else if (part < 10.5) {
		// black trousers, a gold stripe down the outside of each leg
		c = mix(black_hi_col, black_col, 0.6 + 0.4 * n3(rp * 30.0)) * (0.9 + 0.1 * aa(n3(rp * 400.0), rp.y * 400.0));
		float ax = abs(rp.x);
		float xc = 0.145 - 0.018 * smoothstep(0.72, 1.08, rp.y);
		float zc = rp.y > 0.614 ? mix(0.0197, 0.0, clamp((rp.y - 0.614) / 0.567, 0.0, 1.0)) : mix(-0.0637, 0.0197, clamp((rp.y - 0.15) / 0.464, 0.0, 1.0));
		float a = atan(rp.z - zc, ax - xc);
		float r = length(vec2(rp.z - zc, ax - xc));
		float st = band(a * r - 0.0055, 0.0018) + band(a * r + 0.0055, 0.0018);
		vec3 gc = polish(gold_col, gold_dark_col, nv, VIEW, INV_VIEW_MATRIX);
		c = mix(c, gc, clamp(st, 0.0, 1.0) * step(0.0, ax - xc));
		rough = mix(0.75, 0.35, st);
		rim = 0.2;
		c *= 1.0 - 0.35 * fold;
	} else if (part < 11.5) {
		// black patent leather: a deep shine (the belt plain leather)
		vec3 rv = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, nv), 0.0)).xyz;
		float sky = smoothstep(-0.2, 0.9, rv.y);
		// (its shine faked from the reflected view, warm-white, the real specular kept low: the sky made it read blue)
		float hz = exp(-pw((rv.y - 0.15) / 0.12, 2.0));
		float spot = pw(max(dot(normalize(rv), normalize(vec3(0.4, 0.75, 0.5))), 0.0), 30.0);
		c = patent_col + vec3(0.05, 0.045, 0.05) * sky + vec3(0.32, 0.3, 0.28) * hz + vec3(0.7, 0.66, 0.6) * spot;
		rough = 0.55;
		spec = 0.12;
		rim = 0.0;
		if (vcol.a < 0.75) {
			c = black_col * (0.9 + 0.15 * n3(rp * 200.0));
			rough = 0.45;
			spec = 0.45;
		}
	} else if (part < 12.5) {
		// the shako: crimson felt, a gold chevron down its front
		c = wool(rp * 0.7, hat_col, jacket_dark_col);
		float da = min(UV2.y, 1.0 - UV2.y) * 6.2832;
		float hy = UV2.x;
		float chev = band(hy - (0.2 + 0.85 * da), 0.022) * step(da, 0.6) + band(hy - (0.33 + 0.85 * da), 0.016) * step(da, 0.55);
		chev *= step(0.12, hy) * step(hy, 0.88);
		vec3 gc = polish(gold_col, gold_dark_col, nv, VIEW, INV_VIEW_MATRIX);
		c = mix(c, gc, clamp(chev, 0.0, 1.0));
		rough = mix(0.8, 0.3, chev);
		metal = 0.45 * chev;
		h = 0.0006 * chev;
		rim = 0.3;
	} else if (part < 13.5) {
		// the flame: white-hot at its root, orange, red at the licking tips
		float t = UV.y;
		vec3 fc = mix(flame_hot_col, flame_col, smoothstep(0.05, 0.5, t));
		fc = mix(fc, flame_tip_col, smoothstep(0.55, 0.95, t));
		float fl = 0.85 + 0.25 * sin(TIME * 11.0 + t * 9.0) * sin(TIME * 7.0 + 1.0);
		c = fc * 0.6;
		emit = fc * (1.4 - 0.5 * t) * fl;
		rough = 0.9;
		spec = 0.0;
		back = fc * 0.5;
	} else if (part < 14.5) {
		// the tuba: polished brass; silver and pearl bits
		if (vcol.a < 0.4) {
			c = pearl_col * (0.92 + 0.1 * n3(rp * 600.0));
			rough = 0.15;
			spec = 0.6;
		} else if (vcol.a < 0.75) {
			c = polish(silver_col, silver_col * 0.3, nv, VIEW, INV_VIEW_MATRIX);
			rough = 0.2;
			spec = 0.7;
			metal = 0.55;
		} else {
			// bright warm yellow brass, polished: the light faked from the reflected view, a hot glint on top
			c = polish(brass_col, brass_dark_col, nv, VIEW, INV_VIEW_MATRIX) * 1.08;
			c *= 1.0 - 0.08 * smoothstep(0.65, 0.9, n3(rp * 40.0));
			rough = 0.18;
			spec = 0.75;
			metal = 0.3;
		}
	}
	if (!FRONT_FACING) { c *= 0.5; }
	NORMAL = bump(nv, VERTEX, h * 1.3);
	ALBEDO = pow(clamp(c, 0.0, 1.0), vec3(2.2));
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	SPECULAR = clamp(spec, 0.0, 1.0);
	METALLIC = metal;
	EMISSION = pow(max(emit, vec3(0.0)), vec3(2.2));
	BACKLIGHT = pow(clamp(back, 0.0, 1.0), vec3(2.2));
	RIM = rim;
	RIM_TINT = 0.5;
}
"""
