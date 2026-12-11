# The Plague Doctor's head (plague_doctor.gd; Dec 9, Ted's pick D4): no face to see, only what he wears over it.
#   - a dark leather hood over his whole head and down his neck (into the torso's sheath like any man's neck), the
#     mask's strap round the back of it, buckled;
#   - the beak mask: a bone-white shell over his face, stitched to the hood round its rim, finely cracked with a faint red
#     glow deep in the cracks; two round red lenses glowing in tarnished brass cups; a long hooked beak with breathing
#     slits, its lower half a jaw of its own that the mouth rig (mouth_rig.gd) lets drop open and clack shut now and then
#     (a black throat with a red glow inside; a jagged line of teeth painted along its edge);
#   - a raggedy wide-brimmed hat: a tall, crumpled crown leaning back a little, a dented top, a sewn patch, a dark red
#     band with a crow's feather stuck in it, a wide brim drooping at the front and back and turned up at the sides,
#     its edge torn in notches and frayed. Two torn holes in the crown's sides, flaps of felt bent out round them: his
#     crown (crown(), "horns_plague": two bone-white horns darkening to black points) comes up through them, and the
#     holes are there whether his horns are worn or not (cut in the shader: plague_doctor_look.gd).
# hull() is the hat's crown above its brim, so any other horns sit on the hat's top, sized to the crown, not the brim.
# Model space at rest (tall_kit.gd: KayKit units, +Z his front, +X his left), skinned by K's Bag; painted by PL's shader.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const M = preload("res://scripts/tall/tall_figure_m.gd")
const PL = preload("res://scripts/tall/plague_doctor_look.gd")
const MouthRig = preload("res://scripts/mouth_rig.gd")

const PALETTE := PL.PALETTE

# the skull under the hood: an egg round SKULL_C
const SKULL_C := Vector3(0.0, 2.093, 0.012)
const SKULL_R := Vector3(0.124, 0.176, 0.156)
const HOOD_EASE := 0.0045      # the hood this far outside his neck

# the mask's outline: rows from MASK_Y0 to MASK_Y1, MASK_TH radians round to each side at its widest
const MASK_YC := 2.077
const MASK_HH := 0.106
const MASK_TH := 1.02
const MASK_D := 0.009          # how far it stands off the hood
const LENS_Y := 2.104
const LENS_X := 0.051
const LENS_R := 0.03

# the beak: its line (model space, x 0), its half width and half height at the root
const BEAK := [Vector3(0.0, 2.066, 0.125), Vector3(0.0, 2.062, 0.19), Vector3(0.0, 2.047, 0.262), Vector3(0.0, 2.018, 0.326),
		Vector3(0.0, 1.979, 0.372), Vector3(0.0, 1.94, 0.398)]
const BEAK_W := 0.05
const BEAK_H := 0.06
# Dec 11 (Ted: "The Plague Doctor's nose-thingy is a little too small. Can we make it a tad bigger?"): the beak is
# drawn BEAK_GROW_LEN longer out from its root (the root stays where it was, clear of the lenses) and its section
# grows to BEAK_GROW_SEC times past the root.
const BEAK_GROW_LEN := 1.22
const BEAK_GROW_SEC := 1.22


static func beak_line() -> Array:
	var out := []
	for p: Vector3 in BEAK:
		out.append(BEAK[0] + (p - BEAK[0]) * BEAK_GROW_LEN)
	return out
const JAW_HINGE := Vector3(0.0, 2.028, 0.14)
const JAW_OPEN := 0.3

# the hat
const HAT_Y0 := 2.172          # the brim's line round the crown
const HAT_Y1 := 2.398          # the crown's top edge
const HAT_W := 0.128           # the crown's half width at its foot
const HAT_D := 0.156           # and its half depth
const HAT_ZC := 0.006
const BRIM := Vector2(0.325, 0.3)  # the brim's outer half sizes (across, front to back)
const HOLE_Y := 2.318
const HOLE_A := 0.12           # round from his left side toward his front (radians)
const HOLE_R := 0.034

static var _cache := {}


# ================================================================ the contract

static func add(sk: Skeleton3D, role: String, palette := {}) -> void:
	var skin: String = palette.get("skin", PALETTE["skin"])
	var one := material(skin, false)
	var two := material(skin, true)
	K.put(sk, "PlagueHead_Hood", _hood_mesh(), one)
	K.put(sk, "PlagueHead_Mask", _mask_mesh(), one)
	K.put(sk, "PlagueHead_Hat", _hat_mesh(), two)
	K.hang(sk, "head", "PlagueBeak", _beak_mesh(false), two)
	var jaw := K.hang(sk, "head", "PlagueJaw", _beak_mesh(true), two).get_child(0) as MeshInstance3D
	if role == "demon":
		MouthRig.hinge_jaw(sk, jaw, JAW_HINGE, JAW_OPEN)


static func material(skin: String, two_sided: bool) -> ShaderMaterial:
	return PL.material(skin, two_sided, holes())


# The hat's horn holes: [model-space centre, radius] his left, then his right.
static func holes() -> Array:
	return [[hole_pt(1.0), HOLE_R], [hole_pt(-1.0), HOLE_R]]


# The hat's crown above the brim, in head-bone space (crowns fit to it).
static func hull() -> PackedVector3Array:
	if _cache.has("hull"):
		return _cache["hull"]
	_hat_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in (_cache["crown_pts"] as PackedVector3Array):
		out.append(to_bone * p)
	_cache["hull"] = out
	return out


# ================================================================ small tools

static func g(x: float, s: float) -> float:
	return exp(-(x / s) * (x / s))


static func _smax(a: float, b: float, k: float) -> float:
	return 0.5 * (a + b + sqrt((a - b) * (a - b) + k * k))


# Where a ray from (0, oz) along (dx, dz) leaves the ellipse at (0, cz) with half sizes rx, rz (0 if it misses).
static func _ray_ellipse(oz: float, dx: float, dz: float, cz: float, rx: float, rz: float) -> float:
	if rx <= 1e-5 or rz <= 1e-5:
		return 0.0
	var qa := (dx / rx) * (dx / rx) + (dz / rz) * (dz / rz)
	var qb := 2.0 * (oz - cz) * dz / (rz * rz)
	var qc := ((oz - cz) / rz) * ((oz - cz) / rz) - 1.0
	var disc := qb * qb - 4.0 * qa * qc
	if disc < 0.0:
		return 0.0
	return maxf((-qb + sqrt(disc)) / (2.0 * qa), 0.0)


# A lathe round `axis` through c: prof = [[r, h], ...]. local_uv: UV the point's place across the lathe (-1..1).
static func _lathe(b, c: Vector3, axis: Vector3, x0: Vector3, prof: Array, segs: int, local_uv := false) -> void:
	var ax := axis.normalized()
	var xa := (x0 - ax * x0.dot(ax)).normalized()
	var ya := ax.cross(xa)
	var base: int = b.v.size()
	var m := prof.size()
	var rmax := 0.0
	for e in prof:
		rmax = maxf(rmax, float(e[0]))
	for i in m:
		for j in segs:
			var a := TAU * j / segs
			var r := float(prof[i][0])
			var uv := Vector2(cos(a), sin(a)) * r / maxf(rmax, 1e-5) if local_uv else Vector2(float(j) / segs, float(i) / (m - 1))
			b.add(c + ax * float(prof[i][1]) + (xa * cos(a) + ya * sin(a)) * r, uv)
	for i in m - 1:
		var dr := float(prof[i + 1][0]) - float(prof[i][0])
		var dh := float(prof[i + 1][1]) - float(prof[i][1])
		for j in segs:
			var j2 := (j + 1) % segs
			var a := TAU * (j + 0.5) / segs
			var o := (xa * cos(a) + ya * sin(a)) * dh - ax * dr
			b.tri(base + i * segs + j, base + i * segs + j2, base + (i + 1) * segs + j2, o)
			b.tri(base + i * segs + j, base + (i + 1) * segs + j2, base + (i + 1) * segs + j, o)


# ================================================================ the hood

# A point on the hood at height y, `a` round it (0 his left, PI / 2 his front), `d` further out: the smooth union of his
# neck (M.NECK, eased) and the egg of his skull, seen from the axis between them.
static func hood_pt(y: float, a: float, d := 0.0) -> Vector3:
	var dx := cos(a)
	var dz := sin(a)
	var oz := 0.004
	var yn := minf(y, 2.04)
	var nr := K.curve(M.NECK, yn) + HOOD_EASE
	var nrr := _ray_ellipse(oz, dx, dz, M.neck_zc(yn), nr, nr * 1.05)
	if y > 2.04:
		nrr *= smoothstep(2.1, 2.04, y)
	var f := sqrt(maxf(1.0 - pow((y - SKULL_C.y) / SKULL_R.y, 2.0), 0.0))
	var sr := _ray_ellipse(oz, dx, dz, SKULL_C.z, SKULL_R.x * f, SKULL_R.z * f)
	# (the back of his skull a little fuller, the hood's cloth over it)
	sr *= 1.0 + 0.03 * g(a + PI * 0.5, 0.8) * g(y - 2.1, 0.07)
	var r := _smax(nrr, sr, 0.014) + d
	return Vector3(dx * r, y, oz + dz * r)


static func hood_n(y: float, a: float) -> Vector3:
	var e := 0.002
	var t1 := hood_pt(y, a + e) - hood_pt(y, a - e)
	var t2 := hood_pt(y + e, a) - hood_pt(y - e, a)
	return t2.cross(t1).normalized()


static func _hood_ys() -> Array:
	var ys := []
	var y := 1.84
	while y < 2.17:
		ys.append(y)
		y += 0.0125
	var th0 := asin((2.17 - SKULL_C.y) / SKULL_R.y)
	for k in 8:
		var th := lerpf(th0, 1.5, float(k) / 7.0)
		ys.append(SKULL_C.y + SKULL_R.y * sin(th))
	return ys


static func _hood_weights(p: Vector3) -> Dictionary:
	var h := smoothstep(1.96, 2.03, p.y)
	if h >= 1.0:
		return {"head": 1.0}
	var w := M.body_weights(p)
	var out := {}
	for k in w:
		out[k] = float(w[k]) * (1.0 - h)
	out["head"] = float(out.get("head", 0.0)) + h
	return M._top4(out)


static func _hood_mesh() -> ArrayMesh:
	if _cache.has("hood"):
		return _cache["hood"]
	var b := K.Bag.new()
	b.use(_hood_weights)
	b.paint(Color(1, 1, 1, 1), PL.P_HOOD)
	var rings := []
	for y: float in _hood_ys():
		var ring := []
		for j in 36:
			ring.append(hood_pt(y, TAU * j / 36.0))
		rings.append(ring)
	b.tube(rings, true)
	_cache["hood"] = b.commit()
	return _cache["hood"]


# ================================================================ the mask

# How far round to each side the mask reaches at height y (its outline: a rounded oval).
static func _mask_th(y: float) -> float:
	var v := clampf(absf(y - MASK_YC) / MASK_HH, 0.0, 1.0)
	var e := 2.4 if y > MASK_YC else 3.0
	return MASK_TH * pow(maxf(1.0 - pow(v, e), 0.0), 1.0 / e)


# How far the mask stands off the hood at (y, th): a brow over the lenses, the cheeks, sunk round the beak's root.
static func _mask_d(y: float, th: float) -> float:
	var brow := 0.007 * g(y - 2.142, 0.018) * g(absf(th) - 0.36, 0.3)
	var cheek := 0.006 * g(y - 2.03, 0.035) * g(absf(th) - 0.55, 0.3)
	return MASK_D + brow + cheek


static func mask_pt(y: float, th: float, extra := 0.0) -> Vector3:
	var a := PI * 0.5 - th
	return hood_pt(y, a) + hood_n(y, a) * (_mask_d(y, th) + extra)


static func mask_n(y: float, th: float) -> Vector3:
	var e := 0.002
	var t1 := mask_pt(y, th - e) - mask_pt(y, th + e)
	var t2 := mask_pt(y + e, th) - mask_pt(y - e, th)
	return t2.cross(t1).normalized()


# The th on the mask at height y where x is `x` (his left positive).
static func _mask_th_at(y: float, x: float) -> float:
	var lo := 0.0
	var hi2 := 1.4
	for i in 24:
		var mid := (lo + hi2) * 0.5
		if mask_pt(y, mid).x < absf(x):
			lo = mid
		else:
			hi2 = mid
	return (lo + hi2) * 0.5 * signf(x)


static func lens_c(side: float) -> Vector3:
	return mask_pt(LENS_Y, _mask_th_at(LENS_Y, LENS_X * side))


static func _mask_mesh() -> ArrayMesh:
	if _cache.has("mask"):
		return _cache["mask"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var nr := 26
	var nc := 34
	var rows := []
	var cols := []
	for i in nr + 1:
		var v := float(i) / nr
		# (rows closer toward the top and bottom, where the outline turns)
		var y := MASK_YC + MASK_HH * 0.997 * sin(lerpf(-PI * 0.5, PI * 0.5, v))
		var tm := _mask_th(y)
		var row := []
		var col := []
		for j in nc + 1:
			var u := lerpf(-1.0, 1.0, float(j) / nc)
			u = sin(u * PI * 0.5)
			var th := u * tm
			row.append(mask_pt(y, th))
			# COLOR.r its shade (1 open, less in its hollows: by the lenses, round the beak's root, toward its rim);
			# COLOR.g how far in from its rim (0 on it)
			var dm := clampf((tm - absf(th)) * 0.12, 0.0, 0.1)
			var hollow := 0.0
			for s: float in [-1.0, 1.0]:
				var lt := s * 0.42
				hollow = maxf(hollow, g(y - LENS_Y, 0.03) * g(th - lt, 0.17))
			hollow = maxf(hollow, g(y - 2.055, 0.025) * g(th, 0.3) * 0.7)
			var shade := clampf(1.0 - 0.55 * hollow - 0.5 * (1.0 - smoothstep(0.0, 0.025, dm)), 0.0, 1.0)
			col.append(Color(shade, dm / 0.1, 0.0, 1.0))
		rows.append(row)
		cols.append(col)
	b.paint(Color(1, 1, 1, 1), PL.P_MASK)
	b.group()
	var base: int = b.v.size()
	b.grid(rows, func(p: Vector3) -> Vector3: return p - SKULL_C)
	for i in nr + 1:
		for j in nc + 1:
			b.col[base + i * (nc + 1) + j] = cols[i][j]
	# its rim: a thin wall from the shell's edge back onto the hood
	var loop := []
	for j in nc + 1:
		loop.append([0, j])
	for i in range(1, nr + 1):
		loop.append([i, nc])
	for j in range(nc - 1, -1, -1):
		loop.append([nr, j])
	for i in range(nr - 1, 0, -1):
		loop.append([i, 0])
	var mc := mask_pt(MASK_YC, 0.0)
	b.group()
	var ids := []
	for e: Array in loop:
		var p: Vector3 = rows[e[0]][e[1]]
		var dn := (p - mc)
		var back := SKULL_C + (p - SKULL_C) * 0.965
		b.paint(Color(0.35, 0.0, 0.0, 1.0), PL.P_MASK)
		ids.append([b.add(p), b.add(back), dn])
	for k in ids.size():
		var e0: Array = ids[k]
		var e1: Array = ids[(k + 1) % ids.size()]
		var o: Vector3 = (e0[2] as Vector3) + (e1[2] as Vector3)
		b.tri(e0[0], e1[0], e1[1], o)
		b.tri(e0[0], e1[1], e0[1], o)
	# the lenses: brass cups, red glass domed in them
	for side: float in [-1.0, 1.0]:
		var c := lens_c(side)
		var th := _mask_th_at(LENS_Y, LENS_X * side)
		var n := (mask_n(LENS_Y, th) + Vector3(0.0, 0.0, 0.6) + Vector3(0.12 * side, 0.0, 0.0)).normalized()
		var r := LENS_R
		b.group()
		b.paint(Color(1, 1, 1, 1), PL.P_BRASS)
		_lathe(b, c, n, Vector3.UP, [[r * 0.86, -0.008], [r * 1.02, -0.005], [r * 1.1, 0.003], [r * 1.1, 0.011], [r * 1.02, 0.016],
				[r * 0.9, 0.0155], [r * 0.85, 0.012]], 22)
		b.group()
		b.paint(Color(1, 1, 1, 1), PL.P_LENS)
		_lathe(b, c, n, Vector3.UP, [[r * 0.86, 0.0115], [r * 0.7, 0.0155], [r * 0.4, 0.0185], [r * 0.001, 0.0195]], 22, true)
	_cache["mask"] = b.commit()
	return _cache["mask"]


# ================================================================ the beak

# The cut between the beak's upper and lower halves, as a share of the half height below the middle (-0.3), dropping
# to the bottom toward the hooked tip (the jaw is shorter than the beak).
static func _split(t: float) -> float:
	return lerpf(-0.3, -1.0, smoothstep(0.74, 0.9, t))


static func _beak_sec(t: float) -> Vector2:
	var k := lerpf(1.0, BEAK_GROW_SEC, smoothstep(0.0, 0.35, t))
	return Vector2(BEAK_W * pow(1.0 - t, 0.75) + 0.0022, BEAK_H * pow(1.0 - t, 0.8) + 0.0024) * k


# A point on the beak's section at angle phi (0 his left side, PI / 2 the top): a rounded diamond, a ridge on top.
static func _beak_off(t: float, phi: float) -> Vector2:
	var s := _beak_sec(t)
	var cx := cos(phi)
	var sy := sin(phi)
	var x := signf(cx) * pow(absf(cx), 0.8) * s.x
	var y := signf(sy) * pow(absf(sy), 0.85 if sy > 0.0 else 1.0) * s.y
	return Vector2(x, y)


static func _beak_mesh(jaw: bool) -> ArrayMesh:
	var key := "jaw" if jaw else "beak"
	if _cache.has(key):
		return _cache[key]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var path := K.spline(beak_line(), 34)
	var n := path.size()
	var fr := K.frames(path, Vector3.UP)
	var t_end := 0.9 if jaw else 1.0
	var arch := []
	var arch_uv := []
	var arch_u2 := []
	var cut := []
	var cut_u2 := []
	var na := 16
	var nf := 5
	for i in n:
		var t := float(i) / (n - 1)
		if t > t_end + 1e-4:
			break
		var p: Vector3 = path[i]
		var side: Vector3 = -(fr[i][0] as Vector3)        # (the frame's side points to his right: turned to his left)
		var up: Vector3 = fr[i][1]
		var s := _beak_sec(t)
		var sp := _split(t)
		var phs := -asin(clampf(pow(-sp, 1.0), 0.0, 1.0))  # (where the section's height is the cut's)
		var ys := sp * s.y
		var row := []
		var uvr := []
		var u2r := []
		for j in na + 1:
			var r := float(j) / na
			var phi: float
			if jaw:
				phi = lerpf(PI - phs, TAU + phs, r)
			else:
				phi = lerpf(phs, PI - phs, r)
			var q := _beak_off(t, phi)
			if jaw:
				q.y = minf(q.y, ys)
			else:
				q.y = maxf(q.y, ys)
			row.append(p + side * q.x + up * q.y)
			uvr.append(Vector2(r, t))
			u2r.append(Vector2(t, r))
		arch.append(row)
		arch_uv.append(uvr)
		arch_u2.append(u2r)
		# the cut face across (the roof of the mouth, or its floor)
		var xe := absf(_beak_off(t, phs).x)
		var crow := []
		var cu2 := []
		for k in nf + 1:
			var f := lerpf(1.0, -1.0, float(k) / nf)
			crow.append(p + side * xe * f + up * ys)
			cu2.append(Vector2(t, 0.5))
		cut.append(crow)
		cut_u2.append(cu2)
	var cen := path.slice(0, arch.size())
	b.group()
	b.paint(Color(1, 1, 1, 0.5), PL.P_MASK)
	var base: int = b.v.size()
	b.grid(arch, func(p: Vector3) -> Vector3:
		var best := 0
		var bd := INF
		for i in cen.size():
			var d := p.distance_squared_to(cen[i])
			if d < bd:
				bd = d
				best = i
		return p - (cen[best] as Vector3), false, arch_uv, arch_u2)
	b.group()
	b.paint(Color(1, 1, 1, 0.2), PL.P_MASK)
	b.grid(cut, func(p: Vector3) -> Vector3: return Vector3.UP if jaw else Vector3.DOWN, false, [], cut_u2)
	_cache[key] = b.commit_rigid()
	return _cache[key]


# ================================================================ the hat

static func _crown_c(y: float) -> Vector3:
	var s := clampf((y - HAT_Y0) / (HAT_Y1 - HAT_Y0), 0.0, 1.0)
	return Vector3(0.012 * s * s, y, HAT_ZC - 0.014 * s * s)


# A point on the hat's crown at height y, `a` round it (0 his left, PI / 2 his front); crumpled a little.
static func crown_pt(y: float, a: float, d := 0.0) -> Vector3:
	var s := clampf((y - HAT_Y0) / (HAT_Y1 - HAT_Y0), 0.0, 1.0)
	var c := _crown_c(y)
	var wx := HAT_W + 0.006 * s - 0.005 * sin(s * PI)
	var wz := HAT_D + 0.002 * s - 0.005 * sin(s * PI)
	var crumple := 1.0 + 0.022 * (K.noise2(a * 1.6 + 3.0, s * 2.5) - 0.5) + 0.012 * sin(a * 3.0 + s * 4.0) * s
	var ca := cos(a)
	var sa := sin(a)
	var e := 2.0 / 2.4
	var x := signf(ca) * pow(absf(ca), e) * (wx * crumple + d)
	var z := signf(sa) * pow(absf(sa), e) * (wz * crumple + d)
	return c + Vector3(x, 0.0, z)


static func hole_pt(side: float) -> Vector3:
	var a := HOLE_A if side > 0.0 else PI - HOLE_A
	return crown_pt(HOLE_Y, a)


# The brim at (a, k): k 0 at the crown's foot .. 1 its torn edge; drooping front and back, turned up at the sides.
static func _brim_r(a: float) -> float:
	var r := 1.0
	for e: Array in [[0.75, 0.13, 0.11], [2.35, 0.1, 0.08], [3.95, 0.14, 0.12], [5.35, 0.11, 0.09], [1.5, 0.05, 0.04]]:
		var da := absf(wrapf(a - float(e[0]), -PI, PI)) / float(e[1])
		r -= float(e[2]) * maxf(1.0 - da, 0.0)
	r -= 0.025 * K.noise2(a * 9.0, 1.0)
	return r


static func brim_pt(a: float, k: float, d := 0.0) -> Vector3:
	var foot := crown_pt(HAT_Y0, a)
	var outer := Vector3(cos(a) * BRIM.x, HAT_Y0, HAT_ZC + sin(a) * BRIM.y)
	var kk := k * lerpf(1.0, _brim_r(a), smoothstep(0.55, 1.0, k))
	var p := foot.lerp(outer, kk)
	var fb := sin(a) * sin(a)
	var sd := cos(a) * cos(a)
	var front := smoothstep(-0.2, 1.0, sin(a))
	p.y += -(0.032 + 0.022 * front) * fb * pow(kk, 1.6) + 0.04 * sd * pow(kk, 2.6) - 0.006 * pow(kk, 1.2)
	# a soft wave in it
	p.y += 0.006 * sin(a * 5.0 + 1.0) * kk * kk
	return p + Vector3(0, d, 0)


static func _hat_mesh() -> ArrayMesh:
	if _cache.has("hat"):
		return _cache["hat"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var na := 64
	var pts := PackedVector3Array()
	# ---- the crown: up from the brim, round its dented top
	b.group()
	b.paint(Color(1, 1, 1, 1), PL.P_HAT)
	var rows := []
	var ny := 16
	for i in ny + 1:
		var y := lerpf(HAT_Y0 - 0.004, HAT_Y1, float(i) / ny)
		var row := []
		for j in na:
			var p := crown_pt(y, TAU * j / na)
			row.append(p)
			pts.append(p)
		rows.append(row)
	# the top: from its rim in, rounded over the edge, the middle dented down
	for k: float in [0.97, 0.9, 0.78, 0.6, 0.38, 0.15]:
		var row := []
		for j in na:
			var a := TAU * j / na
			var rim := crown_pt(HAT_Y1, a)
			var c := _crown_c(HAT_Y1)
			var p := c + (rim - c) * k
			p.y = HAT_Y1 + 0.009 * sqrt(maxf(1.0 - pow(k, 12.0), 0.0)) - 0.02 * pow(1.0 - k, 1.6) + 0.004 * sin(a * 2.0 + 1.0) * (1.0 - k)
			row.append(p)
			pts.append(p)
		rows.append(row)
	var cc := _crown_c(HAT_Y1) + Vector3(0, 0.009 - 0.02, 0)
	var top_row := []
	for j in na:
		top_row.append(cc)
	rows.append(top_row)
	b.grid(rows, func(p: Vector3) -> Vector3:
		var c := _crown_c(minf(p.y, HAT_Y1))
		var o := Vector3(p.x - c.x, 0.0, p.z - c.z)
		return (o.normalized() + Vector3(0, smoothstep(HAT_Y1 - 0.01, HAT_Y1 + 0.005, p.y) * 3.0, 0)), true)
	_cache["crown_pts"] = pts
	# ---- the brim: a top and an underside, a thin edge between (COLOR.r: how far out, 1 at the edge)
	var nk := 9
	for face: float in [1.0, -1.0]:
		var brows := []
		var bcols := []
		for i in nk + 1:
			var k := float(i) / nk
			k = 1.0 - pow(1.0 - k, 1.3)
			var row := []
			var col := []
			for j in na:
				row.append(brim_pt(TAU * j / na, k, 0.0035 * face))
				col.append(Color(k, 0, 0, 0.8))
			brows.append(row)
			bcols.append(col)
		b.group()
		b.paint(Color(1, 1, 1, 0.8), PL.P_HAT)
		var base: int = b.v.size()
		b.grid(brows, func(p: Vector3) -> Vector3: return Vector3(0, face, 0), true)
		for i in nk + 1:
			for j in na:
				b.col[base + i * na + j] = bcols[i][j]
	b.group()
	b.paint(Color(0.97, 0, 0, 0.8), PL.P_HAT)
	var erows := [[], []]
	for j in na:
		erows[0].append(brim_pt(TAU * j / na, 1.0, 0.0035))
		erows[1].append(brim_pt(TAU * j / na, 1.0, -0.0035))
	b.grid(erows, func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z - HAT_ZC), true)
	# ---- the band round the crown's foot
	b.group()
	b.paint(Color(1, 1, 1, 0.5), PL.P_HAT)
	var band := []
	for y: float in [HAT_Y0 + 0.002, HAT_Y0 + 0.006, HAT_Y0 + 0.034, HAT_Y0 + 0.038]:
		var row := []
		var dd := 0.0045 if y > HAT_Y0 + 0.004 and y < HAT_Y0 + 0.036 else 0.0015
		for j in na:
			row.append(crown_pt(y, TAU * j / na, dd))
		band.append(row)
	b.grid(band, func(p: Vector3) -> Vector3:
		var c := _crown_c(p.y)
		return Vector3(p.x - c.x, 0, p.z - c.z), true)
	# ---- the torn felt round each horn hole, bent out
	for side: float in [-1.0, 1.0]:
		var hc := hole_pt(side)
		var a := HOLE_A if side > 0.0 else PI - HOLE_A
		var nrm := (crown_pt(HOLE_Y, a, 0.01) - hc).normalized()
		var upv := Vector3.UP
		var acr := nrm.cross(upv).normalized()
		upv = acr.cross(nrm).normalized()
		b.group()
		b.paint(Color(0.5, 0, 0, 0.85), PL.P_HAT)
		for f in 6:
			var ang := TAU * (f + 0.3 * K.hash1(f + side * 3.0)) / 6.0 + 0.4
			var w := 0.32 + 0.12 * K.hash1(f * 1.7 + side)
			var d0 := acr * cos(ang - w) + upv * sin(ang - w)
			var d1 := acr * cos(ang + w) + upv * sin(ang + w)
			var dm := acr * cos(ang) + upv * sin(ang)
			var r0 := HOLE_R * 1.12
			var len := 0.016 + 0.01 * K.hash1(f * 3.3 + side * 2.0)
			var pa := hc + d0 * r0 - nrm * 0.001
			var pb := hc + d1 * r0 - nrm * 0.001
			var tip := hc + dm * (r0 + len * 0.35) + nrm * len
			var i0: int = b.add(pa)
			var i1: int = b.add(pb)
			var i2: int = b.add(tip)
			b.tri(i0, i1, i2, nrm + dm)
	# ---- a crow's feather stuck in the band at his right, behind
	var fa := PI + 0.85
	var root := crown_pt(HAT_Y0 + 0.02, fa, 0.006)
	var fdir := Vector3(-0.32, 1.0, -0.5).normalized()
	var fside := fdir.cross(Vector3(cos(fa), 0, sin(fa))).normalized()
	var fn := 14
	var frows := []
	var fuvs := []
	for i in fn + 1:
		var u := float(i) / fn
		var c := root + fdir * 0.25 * u + Vector3(-0.02, -0.03, -0.02) * u * u
		var w := 0.028 * (0.35 + 0.65 * smoothstep(0.0, 0.25, u)) * sqrt(maxf(1.0 - pow(maxf(u - 0.7, 0.0) / 0.3, 2.0), 0.0)) + 0.0008
		var row := []
		var uvr := []
		for v: float in [-1.0, 0.0, 1.0]:
			var fold := Vector3(cos(fa), 0, sin(fa)) * 0.004 * (1.0 - v * v)
			row.append(c + fside * w * v + fold)
			uvr.append(Vector2(v * 0.5 + 0.5, u))
		frows.append(row)
		fuvs.append(uvr)
	b.group()
	b.paint(Color(1, 1, 1, 0.3), PL.P_HAT)
	b.grid(frows, func(_p: Vector3) -> Vector3: return Vector3(cos(fa), 0, sin(fa)), false, fuvs)
	_cache["hat"] = b.commit()
	return _cache["hat"]


# ================================================================ his crown: horns up through the hat

# The horn's line (his left; x mirrored for his right): from its root on his head inside the hat, out through the hole
# in the crown, then up, out and back in to a point.
static func horn_line(side: float) -> Array:
	var h := hole_pt(side)
	var o := Vector3(side, 0, 0)
	var nrm := Vector3(h.x, 0, h.z - HAT_ZC).normalized()
	return [h - nrm * 0.07 + Vector3(0, -0.075, 0), h - nrm * 0.02 + Vector3(0, -0.012, 0), h + nrm * 0.03 + Vector3(0, 0.012, 0),
			h + o * 0.075 + Vector3(0, 0.06, -0.008), h + o * 0.1 + Vector3(0, 0.13, -0.02), h + o * 0.092 + Vector3(0, 0.2, -0.012),
			h + o * 0.062 + Vector3(0, 0.255, 0.012)]


static func horn_mesh() -> ArrayMesh:
	if _cache.has("horns"):
		return _cache["horns"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var to_bone := K.space("head")
	for side: float in [-1.0, 1.0]:
		var line := horn_line(side)
		var path := K.spline(line, 44)
		var cnt := path.size()
		# (the length along it, so the root's stretch inside the hat doesn't count toward its taper)
		var along := [0.0]
		for i in range(1, cnt):
			along.append(float(along[i - 1]) + (path[i] as Vector3).distance_to(path[i - 1]))
		var total: float = along[cnt - 1]
		var at_hole := 0.0
		var hp := hole_pt(side)
		var bd := INF
		for i in cnt:
			var d := (path[i] as Vector3).distance_to(hp)
			if d < bd:
				bd = d
				at_hole = along[i]
		var bpath := []
		for p: Vector3 in path:
			bpath.append(to_bone * p)
		b.group()
		var base: int = b.v.size()
		b.paint(Color(0, 0, 0, 1), PL.P_HORN)
		b.sweep(bpath, to_bone.basis * Vector3.BACK, 14, func(i: int, j: int) -> Vector2:
			var s: float = clampf((float(along[i]) - at_hole) / (total - at_hole), 0.0, 1.0)
			var ang := TAU * j / 14.0
			var ring := 1.0 + 0.07 * pow(absf(sin(s * 34.0)), 0.6) * (1.0 - s)
			var r := lerpf(0.026, 0.0022, pow(s, 0.9)) * ring
			var flat := 1.0 - 0.12 * maxf(0.0, cos(ang))
			return Vector2(cos(ang) * r * flat, sin(ang) * r), true)
		# COLOR.r: how far along it from the hat (the tip's darkening)
		for k in range(base, b.v.size()):
			var q: Vector3 = to_bone.affine_inverse() * b.v[k]
			var best := 0.0
			var bdd := INF
			for i in cnt:
				var d := q.distance_squared_to(path[i])
				if d < bdd:
					bdd = d
					best = float(along[i])
			b.col[k] = Color(clampf((best - at_hole) / (total - at_hole), 0.0, 1.0), 0, 0, 1)
	_cache["horns"] = b.commit_rigid()
	return _cache["horns"]


# His crown (hull: the head's, in head-bone space): the horns, fitted to whatever head the hull describes (scaled to its
# crown's width, set on its top); on his own hat they come up through its holes as built.
static func crown(hull_pts: PackedVector3Array) -> Node3D:
	var n := Node3D.new()
	n.name = "PlagueHorns"
	var mi := MeshInstance3D.new()
	mi.name = "Horns"
	mi.mesh = horn_mesh()
	mi.material_override = material(str(PALETTE["skin"]), false)
	var own := hull()
	var top0 := -INF
	var hs0 := 0.0
	for p in own:
		top0 = maxf(top0, p.y)
		hs0 = maxf(hs0, absf(p.x))
	var top := -INF
	var hs := 0.0
	for p in hull_pts:
		top = maxf(top, p.y)
		hs = maxf(hs, absf(p.x))
	var k := clampf(hs / hs0, 0.5, 2.5) if hs0 > 0.0 and hs > 0.0 else 1.0
	mi.scale = Vector3.ONE * k
	mi.position = Vector3(0, top - top0 * k, 0) if top > -INF else Vector3.ZERO
	n.add_child(mi)
	return n
