# The paladin twins' helm (guardian_paladin.gd, fallen_paladin.gd; Dec 8): one great helm, closed, worn by both, so the
# two read as one knight's two fates. It is the head piece: nothing of a face is built under it (the helm closes round
# the neck), only the neck itself in mail.
#  - the shell: a tall rounded great helm, a soft keel down the middle of the face, narrowing under the jaw to a rolled
#    rim round the neck; a gold band round the brow, a low gold crest over the top;
#  - the face plate: a squared shield of gold over the face (its outline FP_*, drawn on the shell and rimmed in gold),
#    peaked a little at the brow, the T-visor cut in it (VISOR_*: the eye slot across and the nose slot down, both dark,
#    a gold lip round the T), breaths pierced in a cross each side below it;
#  - swept-back wings at the temples: three gold feather plates a side, lifting off the shell toward their tips.
# The Fallen's is the same helm (`fallen`): the wings' tips drawn to points, the plates blackened, the T filled with red
# light from two ember eyes (all of that is the shader's; its horns are its crown, fallen_paladin_head.gd).
# Also the shared shape kit the paladins' armour is built with (plate_feather, spike, boss, rays, loop_tube).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left), skinned by K's Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")

# Part ids (CUSTOM0.w), shared with guardian_paladin.gd's SHADER
const P_MAIL := 0.0        # chain mail (the neck, the arms and thighs under the plate)
const P_PLATE := 1.0       # white enamel plate (UV free), gold filigree drawn on it by place
const P_GOLD := 2.0        # polished gold: rims, rolls, bosses
const P_LEATHER := 3.0
const P_CLOTH := 4.0       # the tabard (UV: across -1..1, down from its top in metres)
const P_GOLDPLATE := 5.0   # a gold feather plate (UV: across -1..1, along 0..1): engraved vane and rachis
const P_LAME := 6.0        # enamel lames, gold-edged toward UV.y 1
const P_HELM := 7.0        # the helm's shell: enamel, the gold face plate, the visor (by rest position)
const P_DARK := 8.0        # the helm's padded inside
const P_GLOVE := 9.0       # gauntleted hands
const P_SUN := 10.0        # glowing gold (the emblems' hearts)
const P_SHIELD := 11.0     # the shield's face (UV: across -1..1, down 0..1)
const P_HORN := 12.0       # the Fallen's horns (UV.y along)
const P_BOOT := 13.0       # sabatons (gold toe caps by rest position)
const P_COVERT := 14.0     # gold drawn in rows of small feathers (the pauldrons' caps; UV across, along)

const HC := Vector3(0.0, 2.105, 0.012)
const HRX := 0.14
const HRY_UP := 0.188
const HRY_LO := 0.19
const HRZ_F := 0.174
const HRZ_B := 0.162
const HEXP := 2.45
const HTHICK := 0.01
const COLS := 64
const ROWS := 34
const BAND_Y := 2.214
# the face plate: a squircle round FP_C (as seen from in front), its top peaked by FP_PEAK at the middle
const FP_C := Vector2(0.0, 2.078)
const FP_HW := 0.1
const FP_HH := 0.104
const FP_PEAK := 0.014
const FP_E := 0.45
# the T-visor: the eye slot across (centre height, half width, half height) and the nose slot down from it
const VISOR_Y := 2.108
const VISOR_HW := 0.07
const VISOR_HH := 0.0105
const NOSE_HW := 0.0115
const NOSE_Y0 := 2.022

static var _cache := {}


# ---------------- the shape kit ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func smax(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return maxf(a, b) + h * h * k * 0.25


# Two directions square to n (and to each other).
static func across(n: Vector3) -> Array:
	var t1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	return [t1, t1.cross(n).normalized()]


# A section carried round a CLOSED loop (no point repeated), so there is no seam where it starts.
static func loop_sweep(b, path: Array, up_of: Callable, sec_n: int, sec: Callable) -> void:
	var n := path.size()
	var rings := []
	for i in n + 1:
		var k := i % n
		var p: Vector3 = path[k]
		var t: Vector3 = ((path[(k + 1) % n] as Vector3) - (path[(k + n - 1) % n] as Vector3)).normalized()
		var up: Vector3 = up_of.call(p)
		up = (up - t * up.dot(t)).normalized()
		var side := t.cross(up).normalized()
		var ring := []
		for j in sec_n:
			var q: Vector2 = sec.call(k, j)
			ring.append(p + side * q.x + up * q.y)
		rings.append(ring)
	b.tube(rings, false)


static func loop_tube(b, path: Array, up_of: Callable, sides: int, r: float) -> void:
	loop_sweep(b, path, up_of, sides, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / sides
		return Vector2(cos(a), sin(a)) * r)


# A round boss on a surface: centre c, facing n, radius r, standing h proud (a shallow dome with a rolled edge).
static func boss(b, c: Vector3, n: Vector3, r: float, h: float, segs := 16) -> void:
	var ax: Array = across(n)
	var prof := [[0.0, 1.0], [0.3, 0.97], [0.6, 0.86], [0.82, 0.66], [0.95, 0.38], [1.0, 0.12], [1.0, -0.15]]
	var rows := []
	var uvs := []
	for k in prof.size():
		var row := []
		var uvr := []
		for j in segs:
			var a := TAU * j / segs
			var rr: float = float(prof[k][0]) * r
			row.append(c + ((ax[0] as Vector3) * cos(a) + (ax[1] as Vector3) * sin(a)) * rr + n * (float(prof[k][1]) * h))
			uvr.append(Vector2(float(j) / segs, float(prof[k][0])))
		rows.append(row)
		uvs.append(uvr)
	var below := c - n * r
	b.grid(rows, func(p: Vector3) -> Vector3: return p - below, true, uvs)


# Rays round a centre (a sun): `count` wedges from r0 to r1 (every other one shorter), w wide at the root, raised h.
static func rays(b, c: Vector3, n: Vector3, r0: float, r1: float, count: int, w: float, h: float, a0 := 0.0) -> void:
	var ax: Array = across(n)
	for k in count:
		var a := TAU * k / count + a0
		var dir: Vector3 = (ax[0] as Vector3) * cos(a) + (ax[1] as Vector3) * sin(a)
		var side := n.cross(dir).normalized()
		var len := r1 if k % 2 == 0 else lerpf(r0, r1, 0.62)
		var i0: int = b.add(c + dir * r0 + side * w)
		var i1: int = b.add(c + dir * r0 - side * w)
		var i2: int = b.add(c + dir * len + n * h * 0.2)
		var i3: int = b.add(c + dir * (r0 + (len - r0) * 0.35) + n * h)
		b.tri(i0, i3, i2, n + side)
		b.tri(i1, i2, i3, n - side)
		b.tri(i0, i1, i3, n - dir)


# A plate shaped like a feather, lying on a surface: `map(q, lift)` is the surface's point at chart position q (metres,
# a 2D chart of that surface) `lift` out from it, `out(p)` which way its faces look. The feather runs from `root` along
# `dir` (chart space, unit), `len` long, `hw` half wide; it stands `lift0` off the surface (plus `rise` times the
# square of the way along: a tip lifting away), domed `dome` across, its edges rolled down by `lip` so it shows a
# thickness edge-on. `tip` 0 rounds its end, 1 draws it to a point (the Fallen's); `curl` bends it sideways.
# UV: (across -1..1, along 0..1).
static func plate_feather(b, map: Callable, out: Callable, root: Vector2, dir: Vector2, len: float, hw: float,
		lift0: float, dome: float, lip: float, tip := 0.0, rise := 0.0, curl := 0.0, nu := 8, nv := 7) -> void:
	var perp := Vector2(-dir.y, dir.x)
	var rows := []
	var uvs := []
	for i in nu + 1:
		var s := float(i) / nu
		var w := hw * (0.6 + 0.4 * smoothstep(0.0, 0.3, s))
		var round_w := sqrt(maxf(0.0, 1.0 - pow(maxf(s - 0.58, 0.0) / 0.42, 2.0)))
		var point_w := clampf(1.0 - pow(maxf(s - 0.35, 0.0) / 0.65, 1.15), 0.0, 1.0)
		w *= lerpf(round_w, point_w, tip)
		w = maxf(w, hw * 0.015)
		var row := []
		var uvr := []
		for j in nv:
			var v := -1.0 + 2.0 * j / (nv - 1)
			var q := root + dir * len * s + perp * (w * v + curl * len * s * s)
			var l := lift0 + rise * s * s + dome * (1.0 - v * v) * (1.0 - 0.6 * s * s) - lip * pow(absf(v), 6.0)
			row.append(map.call(q, l))
			uvr.append(Vector2(v, s))
		rows.append(row)
		uvs.append(uvr)
	b.grid(rows, out, false, uvs)


# A spike (or a horn's little brother): a curved cone from `root` along `dir`, `len` long, `r0` thick at the root, its
# tip bent toward `bend`. Ridged a little (sides alternate) so it catches the light like forged metal.
static func spike(b, root: Vector3, dir: Vector3, len: float, r0: float, bend := Vector3.ZERO, sides := 7) -> void:
	var d := dir.normalized()
	var path := K.spline([root - d * r0 * 0.6, root + d * len * 0.45 + bend * 0.25, root + d * len + bend], 8)
	var n := path.size()
	var ax: Array = across(d)
	b.sweep(path, ax[1], sides, func(i: int, j: int) -> Vector2:
		var t := float(i) / (n - 1)
		var r := r0 * pow(1.0 - t, 0.85) * (1.0 - 0.12 * float(j % 2))
		var a := TAU * j / sides
		return Vector2(cos(a), sin(a)) * maxf(r, 0.0004), true)


# ---------------- the helm ----------------

static func _helm_base(d: Vector3) -> float:
	var ry := HRY_UP if d.y > 0.0 else HRY_LO
	var rz := HRZ_F if d.z > 0.0 else HRZ_B
	if d.z > 0.0 and d.y < 0.0:
		rz += 0.016 * smoothstep(0.0, 0.7, -d.y)
	# (narrowing toward the jaw and the nape: a helm's waist under the cheeks, not a round bowl)
	var rx := HRX * (1.0 - 0.14 * smoothstep(0.05, 0.85, -d.y))
	var s := pow(absf(d.x) / rx, HEXP) + pow(absf(d.y) / ry, HEXP) + pow(absf(d.z) / rz, HEXP)
	var r := pow(s, -1.0 / HEXP)
	# the face plate stands forward in a prow (its middle the most), and a touch of a peak on top
	r += _prow(d * r)
	r += 0.01 * pow(maxf(d.y, 0.0), 5.0)
	return r


# How far the face plate's prow stands forward at q (from HC): most down its middle, fading off past its rim.
static func _prow(q: Vector3) -> float:
	if q.z <= 0.0:
		return 0.0
	var fq := Vector2(q.x, q.y + HC.y) - FP_C
	if fq.y > 0.0:
		fq.y -= FP_PEAK * maxf(0.0, 1.0 - absf(fq.x) / FP_HW)
	var fpv := pow(absf(fq.x) / FP_HW, 2.0 / FP_E) + pow(absf(fq.y) / FP_HH, 2.0 / FP_E) - 1.0
	var inside := smoothstep(0.35, -0.25, fpv)
	return (0.004 + 0.011 * pow(maxf(0.0, 1.0 - absf(q.x) / (FP_HW * 1.1)), 1.5)) * inside * smoothstep(0.03, 0.09, q.z)


static func helm_pt(d: Vector3, inset := 0.0) -> Vector3:
	var dn := d.normalized()
	return HC + dn * (_helm_base(dn) - inset)


# The neck opening's edge height by the direction round him (cf: 1 his front, -1 his back): low under the chin.
static func _neck_y(cf: float) -> float:
	return 1.973 - 0.02 * maxf(cf, 0.0) + 0.024 * maxf(-cf, 0.0)


static func _dir(th: float, ph: float) -> Vector3:
	return Vector3(sin(th) * sin(ph), cos(th), sin(th) * cos(ph))


# How far down column ph the shell goes (its angle from the top where it reaches the neck's edge).
static func _th_bottom(ph: float) -> float:
	var want := _neck_y(cos(ph))
	var lo := 0.6
	var hi := 3.05
	for k in 40:
		var mid := (lo + hi) * 0.5
		if helm_pt(_dir(mid, ph)).y > want:
			lo = mid
		else:
			hi = mid
	return lo


# The shell's point in front of (x, y) (as seen from in front).
static func front_pt(x: float, y: float, lift := 0.0) -> Vector3:
	var zl := HC.z
	var zh := HC.z + 0.4
	for k in 40:
		var zm := (zl + zh) * 0.5
		var p := Vector3(x, y, zm)
		if (p - HC).length() < _helm_base((p - HC).normalized()):
			zl = zm
		else:
			zh = zm
	var q := Vector3(x, y, zl)
	return q + (q - HC).normalized() * lift


# The shell's point beside (z, y) on his `side` (as seen from that side).
static func side_pt(side: float, z: float, y: float, lift := 0.0) -> Vector3:
	var xl := 0.0
	var xh := 0.4
	for k in 40:
		var xm := (xl + xh) * 0.5
		var p := Vector3(xm * side, y, z)
		if (p - HC).length() < _helm_base((p - HC).normalized()):
			xl = xm
		else:
			xh = xm
	var q := Vector3(xl * side, y, z)
	return q + (q - HC).normalized() * lift


# The face plate's outline at angle a round FP_C (as seen from in front).
static func fp_outline(a: float) -> Vector2:
	var ca := cos(a)
	var sa := sin(a)
	var x := signf(ca) * pow(absf(ca), FP_E) * FP_HW
	var y := signf(sa) * pow(absf(sa), FP_E) * FP_HH
	if y > 0.0:
		y += FP_PEAK * maxf(0.0, 1.0 - absf(x) / FP_HW)
	return FP_C + Vector2(x, y)


# The T-visor's outline (as seen from in front), clockwise from the eye slot's top left, its corners rounded.
static func _t_outline() -> Array:
	var r := 0.004
	var corners := [
		Vector2(-VISOR_HW, VISOR_Y + VISOR_HH), Vector2(VISOR_HW, VISOR_Y + VISOR_HH), Vector2(VISOR_HW, VISOR_Y - VISOR_HH),
		Vector2(NOSE_HW, VISOR_Y - VISOR_HH), Vector2(NOSE_HW, NOSE_Y0), Vector2(-NOSE_HW, NOSE_Y0),
		Vector2(-NOSE_HW, VISOR_Y - VISOR_HH), Vector2(-VISOR_HW, VISOR_Y - VISOR_HH)]
	var out := []
	var n := corners.size()
	for i in n:
		var p: Vector2 = corners[i]
		var a: Vector2 = corners[(i + n - 1) % n]
		var c: Vector2 = corners[(i + 1) % n]
		var ia := (a - p).normalized()
		var ic := (c - p).normalized()
		var rr := minf(r, minf((a - p).length(), (c - p).length()) * 0.4)
		for k in 4:
			var t := float(k) / 3.0
			# a quarter round from the incoming edge to the outgoing one
			var q0 := p + ia * rr
			var q1 := p + ic * rr
			out.append(q0.lerp(p, t).lerp(p.lerp(q1, t), t))
	return out


static func helm_mesh(fallen: bool) -> ArrayMesh:
	var key := "helm_f" if fallen else "helm"
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	var pts := PackedVector3Array()
	# the neck in mail, inside the gorget and the helm
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1), P_MAIL)
	M.neck(b, 2.03, 12, 18)
	b.use(["head"])
	# the shell: columns round him from the front, rows from the top down to the neck's edge
	var ths := []
	for j in COLS:
		ths.append(_th_bottom(TAU * j / COLS))
	var rows := []
	var lin := []
	for i in ROWS + 1:
		var t := float(i) / ROWS
		var row := []
		var lrow := []
		for j in COLS:
			var ph := TAU * j / COLS
			var d := _dir(lerpf(0.0001, float(ths[j]), t), ph)
			var p := helm_pt(d)
			row.append(p)
			lrow.append(helm_pt(d, HTHICK))
			if p.y > 1.98:
				pts.append(p)
		rows.append(row)
		lin.append(lrow)
	b.group()
	b.paint(Color(1, 1, 1), P_HELM)
	b.grid(rows, func(p: Vector3) -> Vector3: return p - HC, true)
	# its padded inside (the lower half only: all that is ever seen, up past his chin)
	b.group()
	b.paint(Color(1, 1, 1), P_DARK)
	var lrows := []
	for i in range(ROWS / 2, ROWS + 1, 2):
		lrows.append(lin[i])
	b.grid(lrows, func(p: Vector3) -> Vector3: return HC - p, true)
	# a dark backing behind the visor's slots and the breaths, facing out (the lining faces in: through the cut slots it
	# would be its back, unseen)
	b.group()
	b.paint(Color(1, 1, 1), P_DARK)
	var brows := []
	for i in 9:
		var y := lerpf(VISOR_Y + VISOR_HH + 0.012, NOSE_Y0 - 0.012, i / 8.0)
		var row := []
		for j in 13:
			var x := lerpf(-VISOR_HW - 0.012, VISOR_HW + 0.012, j / 12.0)
			row.append(front_pt(x, y, -HTHICK * 0.9))
		brows.append(row)
	b.grid(brows, func(p: Vector3) -> Vector3: return p - HC, false)
	# the rolled rim round the neck
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var rim := []
	for j in COLS:
		rim.append(helm_pt(_dir(float(ths[j]), TAU * j / COLS), HTHICK * 0.5))
	loop_tube(b, rim, func(p: Vector3) -> Vector3: return p - HC, 7, HTHICK * 0.75)
	# the face plate's gold rim
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var fp := []
	for k in 72:
		var q := fp_outline(TAU * k / 72.0)
		fp.append(front_pt(q.x, q.y, 0.0015))
	loop_tube(b, fp, func(p: Vector3) -> Vector3: return p - HC, 6, 0.0052)
	# the gold lip round the T
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var tl := []
	for q: Vector2 in _t_outline():
		tl.append(front_pt(q.x, q.y, 0.0012))
	loop_tube(b, tl, func(p: Vector3) -> Vector3: return p - HC, 6, 0.0042)
	# a raised ridge down the middle of the face plate, from its peak to the eye slot (half round, gold)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var ridge := []
	var y_top := FP_C.y + FP_HH + FP_PEAK - 0.008
	var y_bot := VISOR_Y + VISOR_HH + 0.0075
	for k in 10:
		var y := lerpf(y_top, y_bot, k / 9.0)
		ridge.append(front_pt(0.0, y, -0.0008))
	b.sweep(ridge, Vector3(0, 0, 1), 8, func(i: int, j: int) -> Vector2:
		var t := float(i) / 9.0
		var a := PI * j / 7.0
		var w := 0.0052 * (1.0 - 0.25 * t)
		return Vector2(cos(a) * w, sin(a) * 0.0038 * (1.0 - 0.3 * t)), true)
	# the band round the brow (above the face plate's peak)
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var band := []
	for k in COLS:
		var ph := TAU * k / COLS
		band.append(_at_y(Vector3(sin(ph), 0.0, cos(ph)), BAND_Y))
	loop_sweep(b, band, func(p: Vector3) -> Vector3: return p - HC, 8, func(_i: int, j: int) -> Vector2:
		var a := TAU * j / 8.0
		return Vector2(cos(a) * 0.0105, sin(a) * 0.0026 + 0.0024))
	# a low crest over the top, from the band at the front to the nape
	b.group()
	b.paint(Color(1, 1, 1), P_GOLD)
	var crest := []
	var c0 := asin(clampf((BAND_Y + 0.012 - HC.y) / 0.2, -1.0, 1.0))
	for k in 26:
		var th := lerpf(c0, 2.45, float(k) / 25.0)
		crest.append(helm_pt(Vector3(0.0, sin(th), cos(th)), 0.002))
	b.sweep(crest, Vector3(0.0, sin(c0), cos(c0)), 10, func(i: int, j: int) -> Vector2:
		var s := float(i) / 25.0
		var h := 0.004 + 0.017 * pow(sin(PI * clampf(s * 1.05, 0.0, 1.0)), 0.5) * (1.0 - 0.4 * s)
		var a := TAU * j / 10.0
		var up := 0.5 + 0.5 * sin(a)
		return Vector2(cos(a) * lerpf(0.0085, 0.0035, up), up * h), true)
	for p: Vector3 in crest:
		pts.append(p + (p - HC).normalized() * 0.02)
	# the wings at the temples: three gold feathers a side, sweeping back and lifting away toward their tips
	for side: float in [-1.0, 1.0]:
		var sd := side
		var map := func(q: Vector2, l: float) -> Vector3: return side_pt(sd, q.x, q.y, l)
		var out := func(p: Vector3) -> Vector3: return p - HC
		for k in 3:
			b.group()
			b.paint(Color(1, 1, 1), P_GOLDPLATE)
			var ang: float = [0.12, 0.42, 0.74][k]
			var dir := Vector2(-cos(ang), sin(ang))
			var len: float = [0.128, 0.118, 0.096][k]
			plate_feather(b, map, out, Vector2(0.02 - 0.008 * k, 2.118 + 0.006 * k), dir, len, 0.0175 - 0.0015 * k,
					0.004 + 0.003 * (2 - k), 0.003, 0.0025, 1.0 if fallen else 0.0, 0.03 + (0.012 if fallen else 0.0), 0.0, 8, 5)
			for s in [0.6, 1.0]:
				var q: Vector2 = Vector2(0.02 - 0.008 * k, 2.118 + 0.006 * k) + dir * len * s
				pts.append(side_pt(side, q.x, q.y, 0.03 * s * s))
		# the boss they spring from
		var bc := side_pt(side, 0.03, 2.125, 0.0)
		var bn := (bc - HC).normalized()
		b.group()
		b.paint(Color(1, 1, 1), P_GOLD)
		boss(b, bc, bn, 0.019, 0.008, 14)
	_cache[key] = b.commit()
	if not _cache.has("pts"):
		_cache["pts"] = pts
	return _cache[key]


# Where the shell is in the horizontal direction h at height y.
static func _at_y(h: Vector3, y: float) -> Vector3:
	var lo := 0.0
	var hi := 0.4
	for k in 40:
		var mid := (lo + hi) * 0.5
		var p := Vector3(HC.x + h.x * mid, y, HC.z + h.z * mid)
		if (p - HC).length() < _helm_base((p - HC).normalized()):
			lo = mid
		else:
			hi = mid
	return Vector3(HC.x + h.x * lo, y, HC.z + h.z * lo)


# The helm's points in head-bone space (halos and horns sit on it).
static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	helm_mesh(false)
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in (_cache["pts"] as PackedVector3Array):
		out.append(to_bone * p)
	_cache["hull"] = out
	return out


# The shader's numbers for the face plate and the visor (guardian_paladin.gd puts them into its SHADER).
static func shader_consts() -> String:
	return ("const vec2 FP_C = vec2(%.4f, %.4f);\nconst vec3 FP = vec3(%.4f, %.4f, %.4f);\nconst float FP_E = %.4f;\n" +
			"const vec4 VISOR = vec4(%.4f, %.4f, %.4f, %.4f);\nconst float NOSE_Y0 = %.4f;\nconst vec3 HELM_C = vec3(%.4f, %.4f, %.4f);\n" +
			"const float BAND_Y = %.4f;\n") % [FP_C.x, FP_C.y, FP_HW, FP_HH, FP_PEAK, FP_E, VISOR_Y, VISOR_HW, VISOR_HH, NOSE_HW,
			NOSE_Y0, HC.x, HC.y, HC.z, BAND_Y]
