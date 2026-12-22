# The loose parts of the basic women's hair (woman_head.gd's hair on top of its one smooth surface): shapes only, given a
# path in design units from DC; where they go is woman_head.gd's business. All of it goes into a K.Bag painted by the family's
# one shader, told apart by COLOR.a:
#   LOCK 0.45   leaf(): a soft tapered lock, thick in the middle, thin at its edges, ending in a point
#               (UV.x across it 0..1, UV.y along it 0..1, UV2.x its shade 0 deep .. 1 in the light, UV2.y its length in metres)
#   COIL 0.6    coil(): a real corkscrew curl wound round its path: a curved ribbon (a ringlet) or a soft rope (a loose curl)
#               (UV.x across the ribbon or round the rope, UV.y metres along it, UV2.x its shade, UV2.y 0 root .. 1 end)
#   BAND 0.75   band(): the ponytail's tie
# sheet(): the long hair over her shoulders and down her back (drape_hair.gd's, faster).
# COLOR.r is each one's own random number (its strands, its shade).
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const F = preload("res://scripts/tall/tall_figure.gd")
const DH = preload("res://scripts/tall/drape_hair.gd")

const LOCK := 0.45
const COIL := 0.6
const BAND := 0.75


# A lock along `path`, its flat face toward outs[i] (one per point). wid(t), thk(t): half width and half thickness.
# shade(t): 0..1. `ridge`: soft furrows along it (how deep, in its own thickness).
static func leaf(b, path: Array, outs: Array, wid: Callable, thk: Callable, shade: Callable, rnd: float, part: float, sides := 8, ridge := 0.0) -> void:
	b.group()
	b.paint(Color(rnd, 1.0, 0.0, LOCK), part)
	var n := path.size()
	var base: int = b.v.size()
	var length := 0.0
	for i in range(1, n):
		length += (path[i] as Vector3).distance_to(path[i - 1])
	for i in n:
		var t := float(i) / (n - 1)
		var tan := ((path[mini(i + 1, n - 1)] as Vector3) - (path[maxi(i - 1, 0)] as Vector3)).normalized()
		var o: Vector3 = outs[i]
		o = (o - tan * o.dot(tan)).normalized()
		var s := tan.cross(o)
		var w: float = wid.call(t)
		var h: float = thk.call(t)
		var sh: float = shade.call(t)
		for j in sides:
			var a := TAU * j / sides
			var ca := cos(a)
			var sa := sin(a)
			var hh := h * (1.0 + ridge * cos(ca * 7.0 + rnd * 6.0)) * sa
			# (a little hollow behind, round in front; its edges in the shade of the next lock)
			b.add((path[i] as Vector3) + s * ca * w + o * (hh if sa > 0.0 else hh * 0.5),
					Vector2(0.5 + 0.5 * ca, t), Vector2(sh * (1.0 - 0.3 * pow(absf(ca), 3.0)) * (1.0 if sa > -0.1 else 0.55), length))
	for i in n - 1:
		var mid: Vector3 = ((path[i] as Vector3) + (path[i + 1] as Vector3)) * 0.5
		for j in sides:
			var j2 := (j + 1) % sides
			var p := base + i * sides + j
			var q := base + i * sides + j2
			var r := base + (i + 1) * sides + j2
			var u := base + (i + 1) * sides + j
			var out: Vector3 = (b.v[p] + b.v[q] + b.v[r] + b.v[u]) * 0.25 - mid
			b.tri(p, q, r, out)
			b.tri(p, r, u, out)


# A corkscrew round `path` (points evenly spaced along it). opts:
#   r (the coil's radius), w (the ribbon's or rope's half width), pitch (metres a turn), segs (steps a turn)
#   rope: 0 a curved ribbon (4 triangles a step), or how many sides a soft rope has
#   phase, rnd; hand +1 / -1 (which way it winds); taper (how thin the end gets, 0..1)
# shade: Callable(point) -> 0..1. Returns the triangles made.
static func coil(b, path: Array, opts: Dictionary, shade: Callable, part: float) -> int:
	var length := 0.0
	var cum := [0.0]
	for i in range(1, path.size()):
		length += (path[i] as Vector3).distance_to(path[i - 1])
		cum.append(length)
	var turns := length / float(opts["pitch"])
	var steps := maxi(int(round(turns * int(opts["segs"]))), 6)
	var axis := []
	var k := 0
	for i in steps + 1:
		var want := length * i / steps
		while k < path.size() - 2 and float(cum[k + 1]) < want:
			k += 1
		axis.append((path[k] as Vector3).lerp(path[k + 1], clampf((want - float(cum[k])) / maxf(float(cum[k + 1]) - float(cum[k]), 1e-6), 0.0, 1.0)))
	var fr: Array = K.frames(axis, Vector3.UP if absf(((axis[1] as Vector3) - (axis[0] as Vector3)).normalized().y) < 0.8 else Vector3.BACK)
	var prof := []     # [out from the coil's axis, along it, u] in half widths
	var rope: int = opts["rope"]
	if rope == 0:
		prof = [[-0.42, -1.0, 0.0], [0.0, 0.0, 0.5], [-0.42, 1.0, 1.0]]
	else:
		for j in rope + 1:
			var a := PI + TAU * j / rope
			prof.append([cos(a) * 0.85, sin(a), float(j) / rope])
	var m := prof.size()
	b.group()
	b.paint(Color(float(opts["rnd"]), 1.0, 0.0, COIL), part)
	var base: int = b.v.size()
	var mids := []
	var tp: float = opts["taper"]
	for i in steps + 1:
		var t := float(i) / steps
		var th := float(opts["hand"]) * (TAU * turns * t + float(opts["phase"]))
		var dirv := (fr[i][0] as Vector3) * cos(th) + (fr[i][1] as Vector3) * sin(th)
		var tan := ((axis[mini(i + 1, steps)] as Vector3) - (axis[maxi(i - 1, 0)] as Vector3)).normalized()
		var rr := float(opts["r"]) * lerpf(0.55, 1.0, smoothstep(0.0, 0.3, t)) * lerpf(1.0, 0.62, smoothstep(0.6, 1.0, t))
		var ww := float(opts["w"]) * lerpf(0.5, 1.0, smoothstep(0.0, 0.2, t)) * lerpf(1.0, 1.0 - tp, pow(smoothstep(0.55, 1.0, t), 1.5))
		var c := (axis[i] as Vector3) + dirv * rr
		mids.append(c if rope > 0 else axis[i])
		for q in prof:
			var p := c + dirv * float(q[0]) * ww + tan * float(q[1]) * ww
			var sh: float = shade.call(p)
			b.add(p, Vector2(q[2], length * t * 2.6), Vector2(sh * (1.0 if rope == 0 else lerpf(0.55, 1.0, 0.5 + 0.5 * float(q[0]) / 0.85)), t))
	for i in steps:
		var mid: Vector3 = ((mids[i] as Vector3) + (mids[i + 1] as Vector3)) * 0.5
		for j in m - 1:
			var p := base + i * m + j
			var out: Vector3 = (b.v[p] + b.v[p + 1] + b.v[p + m] + b.v[p + m + 1]) * 0.25 - mid
			b.tri(p, p + 1, p + m + 1, out)
			b.tri(p, p + m + 1, p + m, out)
	return steps * (m - 1) * 2


# A soft fabric tie round a ponytail's root.
static func band(b, c: Vector3, d: Vector3, r: float, thick: float, part: float) -> void:
	var u := d.cross(Vector3.RIGHT).normalized()
	var w := d.cross(u).normalized()
	b.group()
	b.paint(Color(0.5, 1.0, 0.0, BAND), part)
	var rings := []
	for i in 21:
		var a := TAU * i / 20.0
		var o := u * cos(a) + w * sin(a)
		var ring := []
		for j in 8:
			var e := TAU * j / 8.0
			var k := 1.0 + 0.16 * sin(a * 9.0 + 0.8 * sin(e))
			ring.append(c + o * (r + cos(e) * thick * k) + d * sin(e) * thick * 1.5 * k)
		rings.append(ring)
	b.tube(rings, false)


# ---------------- the long sheet ----------------

# drape_hair.gd's sheet, the same shape point for point (its guides, weights and options; hair in front of the shoulders as
# well), built in a tenth of the time: there every point asks tall_figure.gd for the body's surface AND, through it, for the
# fold under her seat at that bearing, a search of some forty steps, for a sheet that ends at her waist. (Its normals are
# left to woman_head.gd's renormal.)
const SEAT_Y := 1.26     # under this her torso needs the fold (tall_figure.gd _torso_point0)


static func _body(y: float, a: float) -> Vector3:
	return F._torso_point0(y, a, 1.0, Vector2.ZERO) if y > SEAT_Y else F.torso_point(y, a, 1.0)


# drape_hair.gd's clear(): a point kept at least `clr` out from her torso.
static func _clear(p: Vector3, clr: float) -> Vector3:
	if p.y > 1.93 or p.y < 1.2:
		return p
	var y := p.y
	var hw := K.curve(F._col(F.TORSO, 1), y)
	var hd := K.curve(F._col(F.TORSO, 2), y)
	var zc := K.curve(F._col(F.TORSO, 3), y)
	var a := atan2((p.z - zc) / hd, p.x / hw)
	var s := _body(y, a)
	var r := Vector2(p.x, p.z - zc).length()
	# (well outside already, whichever way the surface faces there)
	if r >= Vector2(s.x, s.z - zc).length() + clr:
		return p
	var e := 0.002
	var n := (_body(y, a + e) - _body(y, a - e)).cross(_body(y + e, a) - _body(y - e, a)).normalized()
	if n.dot(Vector3(s.x, 0.0, s.z - zc)) < 0.0:
		n = -n
	s += n * clr
	return Vector3(s.x, y, s.z) if r < Vector2(s.x, s.z - zc).length() else p


static func sheet(cap_at: Callable, head_c: Vector3, opts := {}) -> ArrayMesh:
	var o := DH.DEFAULTS.duplicate()
	o.merge(opts, true)
	var fall_y: float = o["fall_y"]
	var top0: float = o["top"]
	var b := K.Bag.new()
	b.use(DH.weights)
	b.paint(o["paint"], o["part"])
	var cols: int = o["cols"]
	var nc := cols + 1
	var nr: int = o["rows"]
	var outer := []
	var crest := []
	var outs := []
	var ts := []
	for i in nr:
		outer.append([])
		crest.append([])
		outs.append([])
		ts.append(float(i) / (nr - 1))
	# where column c ends: longest down the middle of her back, a soft U across it, up over each shoulder where the hair
	# parts (the notch), down again in front; the ends in soft rounded points
	var sheet_end := func(c: float) -> float:
		var ac := absf(c)
		var be: float = o["back_end"]
		var bs: float = o["back_side_end"]
		var fe: float = o["front_end"]
		var base := lerpf(lerpf(be, bs, pow(clampf(ac / DH.BACK_C, 0.0, 1.0), 2.0)), fe - 0.02 * smoothstep(DH.FRONT_C, 1.0, ac),
				smoothstep(DH.BACK_C, DH.FRONT_C, ac))
		var notch := exp(-pow((ac - 0.52) / 0.06, 2.0))
		return lerpf(base, 1.9, notch) - 0.018 * (0.5 + 0.5 * cos(c * PI * 9.0)) * (1.0 - notch)
	var back_body := func(y: float, a: float, r0: float, out: float) -> Vector3:
		var az := PI - a
		var dir := Vector3(sin(az), 0, cos(az))
		var k := smoothstep(fall_y, 1.8, y)
		var r := lerpf(r0, Vector2(dir.x * 0.19, dir.z * 0.112).length() + float(o["hang"]), k) + out
		var p := Vector3(dir.x * r, y, head_c.z * (1.0 - k) + dir.z * r)
		return _clear(p, 0.028 + out)
	for j in nc:
		var c := -1.0 + 2.0 * j / cols
		var ac := absf(c)
		var side := 1.0 if c >= 0.0 else -1.0
		var gpath := []
		var a := 0.0
		var f := 0.0
		if ac >= DH.FRONT_C:
			gpath = DH._guide_path(side, (1.0 - ac) / (1.0 - DH.FRONT_C) * DH.FRONT_S)
		elif ac <= DH.BACK_C:
			a = c / DH.BACK_C * DH.BACK_A
		else:
			f = smoothstep(0.0, 1.0, (ac - DH.BACK_C) / (DH.FRONT_C - DH.BACK_C))
			gpath = DH._guide_path(side, DH.FRONT_S)
		var bside := absf(a) if ac <= DH.BACK_C else DH.BACK_A
		var az_back := PI - side * bside
		var az_front := 0.0
		if not gpath.is_empty():
			var g0: Vector3 = gpath[0]
			az_front = atan2(g0.x, g0.z - head_c.z)
		var az := az_back
		if ac >= DH.FRONT_C:
			az = az_front
		elif ac > DH.BACK_C:
			az = lerp_angle(az_back, az_front, f)
		var y1: float = sheet_end.call(c)
		var rmax := 0.0
		var prev_z := -1.0
		var col := []
		var top := lerpf(top0, top0 - 0.04, smoothstep(0.75, 1.0, ac))
		for i in nr:
			var t: float = ts[i]
			var y := lerpf(top, y1, t)
			# over the head: on the hair over her head, a hair outside it, easing out; below its widest, straight down
			if y > 1.96:
				var cp: Vector3 = cap_at.call(y, az)
				rmax = maxf(rmax, Vector2(cp.x, cp.z - head_c.z).length())
			var lift := 0.0012 + 0.0072 * smoothstep(top, top - 0.13, y)
			var dir := Vector3(sin(az), 0.0, cos(az))
			var hp := Vector3(dir.x * (rmax + lift), y, head_c.z + dir.z * (rmax + lift))
			var body := hp
			if y < 2.06:
				var bb: Vector3 = back_body.call(y, side * bside, rmax + lift, 0.004)
				if ac <= DH.BACK_C:
					body = bb
				elif ac >= DH.FRONT_C:
					body = DH._path_at(gpath, y)
				else:
					body = bb.lerp(DH._path_at(gpath, y), f)
			var p := hp.lerp(body, smoothstep(2.05, 1.9, y))
			# the waves: big soft ones, out from her and a little sideways, growing as the hair falls
			var zc := lerpf(head_c.z, 0.0, smoothstep(fall_y, 1.8, y))
			var on := Vector3(p.x, 0.0, p.z - zc).normalized()
			var lat := Vector3.UP.cross(on).normalized()
			var ph := TAU * (top0 - y) / float(o["wave_l"]) + c * 2.4
			var amp := float(o["wave"]) * smoothstep(2.04, 1.8, y)
			var cr := 0.5 + 0.5 * sin(ph)
			p += on * amp * cr + lat * amp * 0.35 * cos(ph)
			p -= on * 0.005 * pow(smoothstep(0.86, 1.0, t), 1.5)
			p = _clear(p, 0.022)
			if y > 1.96 and y < top - 0.02:
				p = DH._off_head(cap_at, head_c, p, lift)
			if ac > 0.7 and y < 1.64 and p.z < prev_z - 0.002:
				p.z = prev_z - 0.002
			prev_z = p.z
			col.append(p)
			crest[i].append(cr if y < 2.02 else 0.5)
			outs[i].append(on)
		DH._smooth_path(col, 2)
		for i in nr:
			outer[i].append(col[i])
	for k in 2:
		for i in range(1, nr):
			var src: Array = outer[i].duplicate()
			for j in range(1, nc - 1):
				var sm: Vector3 = (src[j - 1] as Vector3) * 0.25 + (src[j] as Vector3) * 0.5 + (src[j + 1] as Vector3) * 0.25
				outer[i][j] = (src[j] as Vector3).lerp(sm, smoothstep(0.08, 0.3, float(ts[i])))
	var inner := []
	for i in nr:
		var t: float = ts[i]
		var th := lerpf(0.006, 0.011, smoothstep(0.0, 0.3, t)) * (1.0 - 0.8 * smoothstep(0.7, 1.0, t))
		var row := []
		for j in nc:
			var ae := absf(-1.0 + 2.0 * j / cols)
			var te := th * lerpf(0.35, 1.0, smoothstep(1.0, 0.88, ae))
			row.append((outer[i][j] as Vector3) - (outs[i][j] as Vector3) * te)
		inner.append(row)
	var ucol := []
	ucol.resize(nc)
	ucol.fill(0.0)
	for i in nr:
		var acc := 0.0
		for j in range(1, nc):
			acc += (outer[i][j] as Vector3).distance_to(outer[i][j - 1])
			ucol[j] = float(ucol[j]) + acc / nr
	var mid: float = ucol[nc / 2]
	var uvs := []
	var uv2s := []
	for i in nr:
		var ur := []
		var u2 := []
		for j in nc:
			ur.append(Vector2(float(ucol[j]) - mid, ts[i]))
			u2.append(Vector2(crest[i][j], 0.0))
		uvs.append(ur)
		uv2s.append(u2)
	var out_fn := func(p: Vector3) -> Vector3:
		return Vector3(p.x, 0.0, p.z - lerpf(head_c.z, 0.0, smoothstep(fall_y, 1.8, p.y)))
	b.grid(outer, out_fn, false, uvs, uv2s)
	b.grid(inner, func(p: Vector3) -> Vector3: return -out_fn.call(p), false, uvs, uv2s)
	for j in [0, nc - 1]:
		var rows := []
		var ru := []
		var r2 := []
		for i in nr:
			rows.append([outer[i][j], inner[i][j]])
			ru.append([uvs[i][j], uvs[i][j]])
			r2.append([uv2s[i][j], uv2s[i][j]])
		var away: Vector3 = (outer[nr / 2][j] as Vector3) - (outer[nr / 2][j + (1 if j == 0 else -1)] as Vector3)
		b.grid(rows, func(_p: Vector3) -> Vector3: return away, false, ru, r2)
	b.grid([outer[nr - 1], inner[nr - 1]], func(_p: Vector3) -> Vector3: return Vector3.DOWN, false,
			[uvs[nr - 1], uvs[nr - 1]], [uv2s[nr - 1], uv2s[nr - 1]])
	return b.commit()
