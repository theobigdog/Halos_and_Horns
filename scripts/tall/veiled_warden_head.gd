# The Veiled Warden's head (Dec 9, Ted's pick A60, "with just the hood (no halo)"; his body, wings and orb are
# veiled_warden.gd): a faceless hooded angel. There is no face and no skull: the head piece IS the hood, as the Lantern
# Ghost's is (lantern_ghost_head.gd: the same build, one closed surface diving in on itself), but this one is a deep,
# crisp hood of white wool with a soft peak, a rolled lip piped in gold, and inside it only darkness and two narrow,
# calm eyes glowing in the Warden's blue (a slow blink now and then, a faint blue light spilling on the dark round them).
# Below the face the hood hangs out a little and tucks into his cowl (veiled_warden.gd's blue cowl rises round it).
# Also the part ids and the small shape kit his body is built with (boss, loop_tube, plate_feather).
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left), skinned by K's Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")

# Part ids (CUSTOM0.w), shared with veiled_warden.gd's SHADER
const P_SUIT := 0.0        # the dark undersuit (sleeves, flanks, legs) and the neck under the hood
const P_PLATE := 1.0       # plate: COLOR.r its tone (1 white enamel .. 0 pale grey steel)
const P_GOLD := 2.0        # polished gold: rims, rolls, bosses, the chest crest
const P_LEATHER := 3.0     # the belt, straps and pouches
const P_CAPE := 4.0        # the white cape (UV: across -1..1, down 0..1; its lining the blue)
const P_BLUE := 5.0        # the blue cowl (UV2.x how far down its drape, 0 the collar's top)
const P_GLOVE := 6.0       # dark leather gloves
const P_GEM := 7.0         # a glowing blue gem (UV: across the face; COLOR.g 1 for the chest's big one)
const P_HOOD := 8.0        # the hood (COLOR.r how far into its pocket; UV.x how far inside the opening it was built)
const P_TABARD := 9.0      # the tabard (UV: across -1..1, down from its top in metres; UV2.x height over the hem)
const P_LAME := 10.0       # plate lames, gold-edged toward UV.y 1 (COLOR.r tone as P_PLATE)
const P_GOLDPLATE := 11.0  # a gold feather plate (UV: across -1..1, along 0..1)

# ---------------- the hood (a surface of directions round HC) ----------------
const HC := Vector3(0.0, 2.102, -0.008)
const HR := Vector3(0.134, 0.158, 0.16)
const FLOOR_Z := 0.074                  # the pocket's back wall: this far in front of HC (its middle a little nearer)
const PEAK_DIR := Vector3(0.0, 0.82, -0.57)  # the hood's soft peak, up and a little back
const OPEN_LO := -0.62                  # the face opening's bottom and top (elevation, radians from HC)
const OPEN_HI := 0.72
const OPEN_W := 0.8                     # its half width (azimuth, radians) at its widest

# ---------------- the eyes in the dark (on the pocket's back wall; x, y from HC) ----------------
const EYE := Vector2(0.035, 0.006)
const EYE_L := 0.0215                   # an eye's half length, half height (narrow)
const EYE_H := 0.0052
const EYE_TILT := 0.16                  # the inner end a touch lower

# ---------------- the hood's shoulder cape (its capelet) ----------------
# The hood's cloth carries on down from a ring under the face (Y_RING: the direction's height from HC) into a short
# shoulder cape, one draped piece with the hood. Each strip round him is draped like cloth let fall over what is under
# it: from the ring outward and down, never nearer his middle than whatever is under it there (body, blue mantle,
# pauldron domes: `_cover`) plus CAPE_GAP, so it lies nearly level across the pauldron tops at his sides and hangs a
# little at his front and back. Cut at a hem length (`_hem_len`), its edge turned under. The hood's own surface tucks
# in under the ring, out of sight inside it.
const Y_RING := -0.74
const SKIRT_TH := 64
const SKIRT_ROWS := 11
const CAPE_GAP := 0.013
const COVER_Y0 := 1.62           # the cover table: heights COVER_Y0 .. COVER_Y1 in COVER_DY steps, COVER_NT directions
const COVER_Y1 := 2.06
const COVER_DY := 0.005
const COVER_NT := 144


static func _hem_len(th: float) -> float:
	var c := cos(th)
	var front := pow(maxf(c, 0.0), 2.0)
	var back := pow(maxf(-c, 0.0), 2.0)
	var side := 1.0 - c * c
	return 0.095 * front + 0.205 * side + 0.135 * back + 0.006 * sin(th * 5.0 + 0.7)


static var _cache := {}


# ---------------- small tools ----------------

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _dir(th: float, ph: float) -> Vector3:
	return Vector3(sin(th) * sin(ph), -cos(th), sin(th) * cos(ph))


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
			uvr.append(Vector2(cos(a) * prof[k][0] * 0.5 + 0.5, sin(a) * prof[k][0] * 0.5 + 0.5))
		rows.append(row)
		uvs.append(uvr)
	var below := c - n * r
	b.grid(rows, func(p: Vector3) -> Vector3: return p - below, true, uvs)


# A plate shaped like a feather lying on a surface (guardian_paladin_head.gd's): `map(q, lift)` the surface's point at
# chart position q `lift` out from it, `out(p)` which way its faces look; from `root` along `dir`, `len` long, `hw` half
# wide, `lift0` off the surface (plus `rise` by the square of the way along), domed `dome`, edges rolled down by `lip`.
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


# ---------------- the contract ----------------

static func add(sk: Skeleton3D, mat: ShaderMaterial) -> void:
	K.put(sk, "Warden_Hood", hood_mesh(), mat)


# Points over the hood's crown, in the head bone's space (horns and halos sit on these).
static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for i in 13:
		var th := PI * (0.45 + 0.55 * float(i) / 12.0)
		for j in 24:
			var ph := TAU * float(j) / 24.0
			out.append(to_bone * (HC + _outer(_dir(th, ph))))
	_cache["hull"] = out
	return out


# ---------------- the hood ----------------

# The face opening's half width (azimuth) at elevation el: rounded at the chin, drawn to a soft point at the top.
static func open_w(el: float) -> float:
	if el <= OPEN_LO or el >= OPEN_HI:
		return -0.3
	var t := (el - OPEN_LO) / (OPEN_HI - OPEN_LO)
	return OPEN_W * sqrt(smoothstep(0.0, 0.26, t)) * (1.0 - pow(smoothstep(0.4, 1.0, t), 1.35)) - 0.0001


# How far inside the face opening the direction d is (radians; < 0 outside).
static func _inside(d: Vector3) -> float:
	var el := asin(clampf(d.y, -1.0, 1.0))
	var az := atan2(d.x, d.z)
	return open_w(el) - absf(az)


# The hood's outer surface the way d points (unit), from HC.
static func _outer(d: Vector3) -> Vector3:
	var p := d * HR
	# below the face it begins to hang out toward its shoulder cape (the skirt, built on from Y_RING), and under the
	# ring it tucks in out of sight inside that cape
	var bell := smoothstep(-0.25, -0.74, d.y) * (0.35 + 0.65 * smoothstep(-0.6, 0.4, d.z))
	var tuck := smoothstep(Y_RING, Y_RING - 0.14, d.y)
	var wide := (1.0 + 0.16 * bell) * (1.0 - 0.45 * tuck)
	p.x *= wide
	p.z *= wide
	p.y -= 0.012 * bell
	# close round the back of the skull (cloth lying on it); the brow over the opening reaching forward (a deep hood), its cheeks a touch wider
	p.z *= 1.0 - 0.08 * smoothstep(0.0, -0.8, d.z) * smoothstep(-0.7, 0.2, d.y)
	p.z += 0.034 * smoothstep(0.0, 0.8, d.z) * smoothstep(-0.3, 0.5, d.y)
	p.x *= 1.0 + 0.05 * smoothstep(0.2, 0.9, d.z) * g(d.y - 0.05, 0.5)
	var ins := _inside(d)
	# soft folds: a few long ones falling from the crown round the back and sides, deeper where the cloth hangs in the
	# bell; a crease running back from each side of the opening (none on the lip itself)
	var az := atan2(d.x, d.z)
	var away := 1.0 - smoothstep(-0.4, -0.08, ins)
	var fall := sin(az * 6.0 + 0.4 + 1.6 * d.y) + 0.35 * sin(az * 11.0 - 2.4 * d.y + 0.9)
	var crease := sin(d.y * 9.0 + absf(az) * 2.6) * smoothstep(0.35, 1.2, absf(az)) * smoothstep(-0.5, 0.2, d.y) * (1.0 - bell)
	var f := (0.0045 + 0.008 * bell) * fall * (0.3 + 0.7 * smoothstep(0.3, -0.6, d.y)) + 0.005 * crease
	if Vector2(d.x, d.z).length() > 1e-4:
		p += Vector3(d.x, 0.0, d.z).normalized() * f * away * (1.0 - tuck)
	# its rolled lip round the face opening: a fat roll of the cloth turned back on itself
	p *= 1.0 + 0.07 * g(ins + 0.045, 0.05) * smoothstep(-0.2, 0.3, d.z)
	# and under the face the opening's edge drapes a little, sagging forward and down
	p += Vector3(0.0, -0.009, 0.006) * g(ins + 0.03, 0.06) * smoothstep(0.0, -0.45, d.y)
	# the soft peak, up and a little back
	var pk := maxf(d.dot(PEAK_DIR.normalized()), 0.0)
	var k := 0.5 * pow(pk, 5.0) + 0.45 * pow(pk, 14.0)
	p += PEAK_DIR.normalized() * 0.07 * k
	return p


# The hood the way d points: the outer surface, diving in through the opening to the pocket's back wall. `ins`: how far
# inside the face opening d is (radians; < 0 outside). [point, how far into the pocket (0 outside .. 1 on its back wall)]
static func _hood(d: Vector3, ins: float) -> Array:
	var outer := _outer(d)
	var m := smoothstep(0.0, 0.16, ins)
	if m <= 0.0:
		return [outer, 0.0]
	# the back wall: a shallow dome (the face's middle a little nearer), met along the ray that way
	var dz := maxf(d.z, 0.35)
	var wall := (FLOOR_Z + 0.014 * g(d.x, 0.45) * g(d.y - 0.05, 0.5)) / dz
	var inner := d * wall
	var t := m * m * (3.0 - 2.0 * m)
	return [outer.lerp(inner, t), m]


# The hood is laid out round the face opening (its rows follow the opening's lip, with no stairs): directions by psi,
# the angle from FWD (the opening's middle, tilted up a little), and chi round it (0 its left, PI / 2 up).
const FWD_TILT := 0.1

static func _pdir(psi: float, chi: float) -> Vector3:
	var f := Vector3(0.0, sin(FWD_TILT), cos(FWD_TILT))
	var y := Vector3(0.0, cos(FWD_TILT), -sin(FWD_TILT))
	return f * cos(psi) + (Vector3.RIGHT * cos(chi) + y * sin(chi)) * sin(psi)


# The opening's edge that way round (psi where _inside comes to 0).
static func _psi_open(chi: float) -> float:
	var lo := 0.0
	var hi := 1.7
	for i in 30:
		var mid := (lo + hi) * 0.5
		if _inside(_pdir(mid, chi)) > 0.0:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


static func hood_mesh() -> ArrayMesh:
	if _cache.has("hood"):
		return _cache["hood"]
	var b := K.Bag.new()
	# the neck under it (dark, all but hidden: it closes the body's neck under the tucked hood)
	b.use(M.rule())
	b.group()
	b.paint(Color(1, 1, 1), P_SUIT)
	M.neck(b, 2.03, 10, 16)
	# (the head turns it; its foot, tucked into the cowl, eases onto the chest)
	b.use(func(p: Vector3) -> Dictionary:
		var t := smoothstep(1.96, 2.05, p.y)
		if t >= 1.0:
			return {"head": 1.0}
		return {"head": maxf(t, 0.001), "chest": 1.0 - t})
	var n := 80
	var n_in := 16
	var n_out := 34
	var base: int = b.v.size()
	b.group()
	var rows := n_in + n_out + 1
	var pos := []
	for j in n:
		pos.append(_psi_open(TAU * j / n))
	for i in rows:
		for j in n:
			var chi := TAU * j / n
			var po: float = pos[j]
			var psi: float
			var ins: float
			if i <= n_in:
				var u := float(i) / n_in
				var rho := 1.0 - pow(1.0 - u, 1.6)
				psi = rho * po
				ins = (1.0 - rho) * po
			else:
				var w := float(i - n_in) / n_out
				psi = po + (PI - po) * pow(w, 1.4)
				ins = -(psi - po)
			var d := _pdir(psi, chi)
			var h := _hood(d, ins)
			b.paint(Color(float(h[1]), 0, 0, 1), P_HOOD)
			b.add(HC + (h[0] as Vector3), Vector2(ins, 0.0), Vector2(chi, psi))
	# ONE winding for the whole sheet (read off a quad well outside the pocket): the surface folds in through the
	# opening, and wound the same its outside carries on round the fold as the pocket's inside
	var i0 := n_in + n_out / 2
	var qa := base + i0 * n
	var qb := base + i0 * n + 1
	var qc := base + (i0 + 1) * n + 1
	var flip := (b.v[qb] - b.v[qa]).cross(b.v[qc] - b.v[qa]).dot(b.v[qa] - HC) > 0.0
	for i in rows - 1:
		for j in n:
			var j2 := (j + 1) % n
			var a := base + i * n + j
			var bb := base + i * n + j2
			var c := base + (i + 1) * n + j2
			var dd := base + (i + 1) * n + j
			if flip:
				b.idx.append_array([a, c, bb, a, dd, c])
			else:
				b.idx.append_array([a, bb, c, a, c, dd])
	_skirt(b)
	_cache["hood"] = b.commit()
	return _cache["hood"]


# The ring's direction (unit, from HC) at th round him (0 his front, PI / 2 his left).
static func _ring_dir(th: float, y := Y_RING) -> Vector3:
	var cy := sqrt(1.0 - y * y)
	return Vector3(sin(th) * cy, y, cos(th) * cy)


# How far out from the hood's axis (x 0, z HC.z) anything under the capelet reaches, by height and direction: the
# body with the blue mantle on it, and both pauldrons (their rims and ridges a few mm proud: CAPE_GAP covers them).
static func _cover() -> PackedFloat32Array:
	if _cache.has("cover"):
		return _cache["cover"]
	var VW = load("res://scripts/tall/veiled_warden.gd")
	var ny := int(round((COVER_Y1 - COVER_Y0) / COVER_DY)) + 1
	var tab := PackedFloat32Array()
	tab.resize(ny * COVER_NT)
	tab.fill(0.0)
	var put := func(p: Vector3) -> void:
		var iy := int(round((p.y - COVER_Y0) / COVER_DY))
		if iy < 0 or iy >= ny:
			return
		var dx := p.x
		var dz := p.z - HC.z
		var r := sqrt(dx * dx + dz * dz)
		var it := posmod(int(round(atan2(dx, dz) / TAU * COVER_NT)), COVER_NT)
		var k := iy * COVER_NT + it
		if r > tab[k]:
			tab[k] = r
	for iy in ny:
		var y := COVER_Y0 + iy * COVER_DY
		var hem_v := func(th: float) -> float:
			return clampf((VW.COWL_TOP - y) / maxf(VW.COWL_TOP - VW._cowl_hem(th), 0.01), 0.0, 1.0)
		for j in COVER_NT:
			var th := TAU * j / COVER_NT
			var d := 0.004
			if y <= VW.COWL_TOP and y >= VW._cowl_hem(th):
				d = VW._cowl_d(th, hem_v.call(th)) + 0.003
			put.call(M.torso_th(y, th, d, 1.0))
	for side in [-1.0, 1.0]:
		for i in 46:
			var x := lerpf(VW.PAUL_X0, VW.PAUL_X1, i / 45.0)
			for j in 72:
				var phi := lerpf(-VW.PAUL_PHI, VW.PAUL_PHI, j / 71.0)
				put.call(M.arm_point(side, x, phi, VW._paul_d(x, phi) + 0.002))
	_cache["cover"] = tab
	return tab


# The cover at height y and direction th (its neighbours either side too, so a strip clears what is just beside it).
static func _cover_at(tab: PackedFloat32Array, y: float, th: float) -> float:
	var ny := int(round((COVER_Y1 - COVER_Y0) / COVER_DY)) + 1
	var iy := int(round((y - COVER_Y0) / COVER_DY))
	if iy < 0 or iy >= ny:
		return 0.0
	var it := int(round(wrapf(th, 0.0, TAU) / TAU * COVER_NT))
	var r := 0.0
	for o in [-2, -1, 0, 1, 2]:
		r = maxf(r, tab[iy * COVER_NT + posmod(it + o, COVER_NT)])
	return r


# One strip of the capelet at th: [points down it from the ring to the hem, the edge turned under] (model space).
static func _strip(tab: PackedFloat32Array, th: float) -> Array:
	var dir := Vector3(sin(th), 0.0, cos(th))
	# (it starts a little up inside the hood, so the hood's lower edge laps over it: no gap between them)
	var p0 := HC + _outer(_ring_dir(th, Y_RING + 0.07)) * 0.93
	var r0 := Vector2(p0.x, p0.z - HC.z).length()
	var y0 := p0.y
	# let it fall: R(y) never inside what is under it, flaring a little as it goes down
	var rs := []
	var ys := []
	var run := 0.0
	var y := y0
	while y > COVER_Y0 + 0.01:
		run = maxf(run, _cover_at(tab, y, th) + CAPE_GAP)
		rs.append(maxf(r0 + 0.3 * (y0 - y), run))
		ys.append(y)
		y -= COVER_DY * 0.5
	# round the corner where it leaves the hood (only ever outward)
	var sm := rs.duplicate()
	for i in rs.size():
		var a := 0.0
		var nn := 0
		for o in range(-4, 5):
			var k := clampi(i + o, 0, rs.size() - 1)
			a += rs[k]
			nn += 1
		sm[i] = maxf(rs[i], a / nn)
	# along it to the hem
	var pts := [p0]
	var lens := [0.0]
	for i in range(1, sm.size()):
		var q := Vector3(dir.x * sm[i], ys[i], HC.z + dir.z * sm[i])
		lens.append(lens[-1] + (q - pts[-1]).length())
		pts.append(q)
	var want := _hem_len(th)
	var out := []
	var k := 0
	for r in SKIRT_ROWS:
		var s := want * r / (SKIRT_ROWS - 1)
		while k < lens.size() - 2 and lens[k + 1] < s:
			k += 1
		var f := clampf((s - lens[k]) / maxf(lens[k + 1] - lens[k], 1e-6), 0.0, 1.0)
		out.append((pts[k] as Vector3).lerp(pts[k + 1], f))
	# soft folds falling in it, more toward the hem
	for r in SKIRT_ROWS:
		var t := float(r) / (SKIRT_ROWS - 1)
		var fold := 0.6 * sin(th * 9.0 + 0.8) + 0.4 * sin(th * 14.0 - 1.3)
		out[r] += dir * 0.0045 * fold * t * t
	# the hem turned under
	var last: Vector3 = out[-1]
	var tg := (last - (out[-2] as Vector3)).normalized()
	var radial := Vector2(tg.x * dir.x + tg.z * dir.z, tg.y)
	var nrm := (dir * -radial.y + Vector3.UP * radial.x).normalized()   # away from him, off the cloth
	return [out, [last - nrm * 0.007 + tg * 0.004, last - nrm * 0.013 - tg * 0.008]]


# The capelet: rows from the ring (t 0) to the hem (t 1), then two rows of the turned-under edge. COLOR.g 1 marks it
# for the shader (UV2: th, t); UV.x -1 (well outside the face opening). Its skin: the hood's rule at the ring, the
# body's own rule by the time it lies on his shoulders (so it rides the pauldrons' shoulder as they do).
static func _skirt(b) -> void:
	var tab := _cover()
	var hood_w := func(p: Vector3) -> Dictionary:
		var t := smoothstep(1.96, 2.05, p.y)
		return {"head": maxf(t, 0.001), "chest": 1.0 - t}
	b.use(func(p: Vector3) -> Dictionary:
		var m := smoothstep(1.985, 1.95, p.y)
		var a: Dictionary = hood_w.call(p)
		if m <= 0.0:
			return a
		var w := M.body_weights(p)
		var o := {}
		for k in a:
			o[k] = float(a[k]) * (1.0 - m)
		for k in w:
			o[k] = o.get(k, 0.0) + float(w[k]) * m
		return M._top4(o))
	b.group()
	b.paint(Color(0, 1, 0, 1), P_HOOD)
	var rows := []
	var uvs := []
	var uv2s := []
	var n := SKIRT_TH
	for i in SKIRT_ROWS + 2:
		rows.append([])
		uvs.append([])
		uv2s.append([])
	for j in n:
		var th := TAU * j / n
		var s := _strip(tab, th)
		for i in SKIRT_ROWS:
			rows[i].append(s[0][i])
			uv2s[i].append(Vector2(th, float(i) / (SKIRT_ROWS - 1)))
		for i in 2:
			rows[SKIRT_ROWS + i].append(s[1][i])
			uv2s[SKIRT_ROWS + i].append(Vector2(th, 1.04 + 0.04 * i))
		for i in SKIRT_ROWS + 2:
			uvs[i].append(Vector2(-1.0, 0.0))
	var cz := HC.z
	b.grid(rows, func(p: Vector3) -> Vector3: return p - Vector3(0.0, 1.75, cz), true, uvs, uv2s)


static func _v3(v: Vector3) -> String:
	return "vec3(%.5f, %.5f, %.5f)" % [v.x, v.y, v.z]


# The shader's numbers for the hood and the eyes (veiled_warden.gd puts them into its SHADER).
static func shader_consts() -> String:
	return ("const vec3 HC = %s;\nconst vec2 EYE = vec2(%.5f, %.5f);\nconst float EYE_L = %.5f;\nconst float EYE_H = %.5f;\n" +
			"const float EYE_TILT = %.5f;\n") % [_v3(HC), EYE.x, EYE.y, EYE_L, EYE_H, EYE_TILT]
