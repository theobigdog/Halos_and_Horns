# The tall Barbarian's head (round 4, Dec 6-7 night: Ted asked for the original skins rebuilt on the tall body, "whimsy
# is just as important as beauty"). His face, ears and neck are the shared man's head (tall_head_m.gd: its skull, its
# features, its soft U chin) in his own colours: ruddy, weather-warmed cheeks, sky-blue eyes, ash-silver hair cropped to
# a stubble. What is his own, built here on that head's surface (tall_head_m.surface), so it follows any change to it:
#   - the beard: the KayKit Barbarian's big grey beard, made a holy warrior's. A full, broad beard grown from the
#     sideburns along the jaw and from under his lower lip, ending in a rounded U on his chest (never a point), built as
#     clumped locks over a shaded core (Krampus's rebuilt beard: no flat sheets); a walrus moustache whose ends curl up,
#     so even with his mouth hidden he is grinning; two braids from the beard's corners, each banded with gold rings and
#     ending in a tuft; bushy silver brows;
#   - the hood (the original's hat): a bear's head worn as a hood, made friendly: round ears (a gold ring through his
#     right one), bead eyes, a short snout with a black nose, its upper teeth along the brim over his brow, a glowing
#     gold sun on its crown, and a little white wing of feathers in a gold clasp on each side (a winged helm, the bear's
#     way);
#   - bare-headed ("TallBarbarianBare"): the original's gold circlet with its sun on his brow and white feathers at the
#     temples.
# Every mesh here is painted by tall_barbarian.gd's SHADER (the part ids are its P_*); the face is tall_head_m's.
#
#   add_face(sk, role, palette, hooded)  the shared head's skin, ears and neck in his colours (style "none": cropped;
#                                    bare-headed, shaved)
#   beard_mesh()                     beard, moustache, braids and brows (head, easing onto the chest low down)
#   hood_mesh() / circlet_mesh()     the bear hood / the circlet (on the head bone)
#   hull(hooded)                     points above y 1.97 in head-bone space (halos and horns fit to them)
#   fp(x, y)                         the face's surface at (x, y) from HEAD_C (model space)
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const H = preload("res://scripts/tall/tall_head_m.gd")

const HEAD_C := H.HEAD_C
const HEAD_R := H.HEAD_R

# His face's colours (tall_head_m's PALETTE keys), as seen.
const PALETTE := {
	"skin": "#ebb48d",
	"hair": "#b5aea4", "hair_dark": "#6f675e", "hair_light": "#f1ece3",
	"eyes": "#4f9be0", "eyes_ring": "#1b4c86",
	"brows": "#a39b90", "lashes": "#3b2d22", "lids": "#c98c74",
	"lips": "#c27866", "blush": "#ea8668",
	"stubble": "#8f8578",
}

# Part ids: tall_barbarian.gd's (its SHADER paints them)
const P_FUR := 4.0
const P_WFUR := 5.0
const P_GOLD := 6.0
const P_GLOW := 7.0
const P_CLAW := 10.0
const P_BEARD := 12.0
const P_FEATHER := 13.0
const P_BEAD := 14.0

static var _cache := {}


# ---------------------------------------------------------------- the contract

static func add_face(sk: Skeleton3D, role: String, palette := {}, hooded := true) -> void:
	var pal := {}
	for k in PALETTE:
		pal[k] = PALETTE[k]
	for k in palette:
		pal[k] = palette[k]
	if not hooded:
		# bare-headed he is the original's bald barbarian: the cropped scalp a shaved one, a shadow of silver stubble
		var skin := Color(str(pal["skin"]))
		# (at 0.38 of the grey the scalp read as a brown leather cap, so it is mostly skin)
		pal["hair"] = "#" + skin.lerp(Color(str(PALETTE["hair"])), 0.16).to_html(false)
		pal["hair_dark"] = "#" + skin.lerp(Color(str(PALETTE["hair_dark"])), 0.2).to_html(false)
	H.add(sk, role, pal, "none")


static func hull(hooded: bool) -> PackedVector3Array:
	var key := "hull_%s" % hooded
	if _cache.has(key):
		return _cache[key]
	if not hooded:
		_cache[key] = H.hull("none")
		return _cache[key]
	hood_mesh()
	var out := PackedVector3Array()
	var to_bone := K.space("head")
	for p: Vector3 in (_cache["hood_pts"] as PackedVector3Array):
		if p.y > 1.97:
			out.append(to_bone * p)
	_cache[key] = out
	return out


# ---------------------------------------------------------------- small tools

static func g2(x: float, y: float, sx: float, sy: float) -> float:
	return exp(-(x / sx) * (x / sx) - (y / sy) * (y / sy))


# The face's skin at (x, y) from HEAD_C, on its front (found by nudging a direction until the surface lands there).
static func fp(x: float, y: float) -> Vector3:
	var u := clampf(x / HEAD_R.x, -0.95, 0.95)
	var v := clampf(y / HEAD_R.y, -0.95, 0.95)
	for i in 10:
		var p := H.surface(Vector3(u, v, sqrt(maxf(1.0 - u * u - v * v, 0.0025)))) - HEAD_C
		u = clampf(u + (x - p.x) / HEAD_R.x, -0.99, 0.99)
		v = clampf(v + (y - p.y) / HEAD_R.y, -0.99, 0.99)
	return H.surface(Vector3(u, v, sqrt(maxf(1.0 - u * u - v * v, 0.0025))))


# The face's outward direction at a point on it (from HEAD_C: near enough on a head this round).
static func fn(p: Vector3) -> Vector3:
	return (p - HEAD_C).normalized()


# A ring round c in the plane facing nrm: radius R, wire r.
static func _torus(b, c: Vector3, nrm: Vector3, R: float, r: float, n := 14, m := 6) -> void:
	var a := nrm.normalized()
	var u := a.cross(Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT).normalized()
	var w := a.cross(u)
	var rows := []
	for i in n:
		var th := TAU * i / n
		var dir := u * cos(th) + w * sin(th)
		var row := []
		for j in m:
			var ph := TAU * j / m
			row.append(c + dir * (R + r * cos(ph)) + a * (r * sin(ph)))
		rows.append(row)
	rows.append(rows[0])
	b.tube(rows, false)


# An ellipsoid at c with half axes along the basis' columns.
static func _ellipsoid(b, c: Vector3, bas: Basis, r: Vector3, lat := 6, lon := 10) -> void:
	b.blob(c, lat, lon, func(d: Vector3) -> Vector3: return bas * Vector3(d.x * r.x, d.y * r.y, d.z * r.z))


# A flat feather (a thin lens of a vane round its quill) from root along dir, its face toward `face`. Painted
# P_FEATHER: UV.y along it, UV.x round its edge.
static func _feather(b, root: Vector3, dir: Vector3, face: Vector3, length: float, width: float, curl := 0.15) -> void:
	var d := dir.normalized()
	var f := (face - d * face.dot(d)).normalized()
	var pts := []
	for i in 9:
		var t := float(i) / 8.0
		pts.append(root + d * length * t + f * (-curl * length * t * t))
	var cnt := pts.size()
	b.sweep(pts, f, 8, func(i: int, j: int) -> Vector2:
		var t := float(i) / (cnt - 1)
		var w := width * (0.3 + 0.7 * sin(PI * minf(t * 1.1 + 0.08, 1.0))) * (1.0 - 0.4 * t)
		var a := TAU * j / 8.0
		return Vector2(cos(a) * w, sin(a) * 0.0022), true)


# ---------------------------------------------------------------- the beard

# Its weights: the head down to the chin, easing onto the chest as it hangs over it (the braids' ends are the chest's).
static func _beard_weights(p: Vector3) -> Dictionary:
	var h := smoothstep(1.8, 1.97, p.y)
	if h > 0.999:
		return {"head": 1.0}
	return {"head": h + 0.0001, "chest": 1.0 - h + 0.0001}


# The core's spine (model space): from inside his lower lip, out in front of his chin, down onto his chest.
const BEARD_SPINE := [Vector3(0.0, 2.035, 0.1), Vector3(0.0, 1.985, 0.158), Vector3(0.0, 1.93, 0.19), Vector3(0.0, 1.875, 0.204),
		Vector3(0.0, 1.835, 0.204), Vector3(0.0, 1.805, 0.197)]
const BEARD_CLUMPS := 12.0


# Half its width down it: broad from the jaw, a rounded bottom (Ted: no points).
static func _beard_w(t: float) -> float:
	return K.curve([[0.0, 0.074], [0.15, 0.088], [0.4, 0.092], [0.65, 0.084], [0.85, 0.064], [1.0, 0.03]], t)


# The beard line on his face (y from HEAD_C by |x|): just under the lower lip, up past the mouth's corners over the
# cheeks to the sideburns in front of his ears.
static func _beard_line(ax: float) -> float:
	return K.curve([[0.0, -0.085], [0.024, -0.082], [0.045, -0.064], [0.07, -0.036], [0.09, -0.012], [0.104, 0.016], [0.11, 0.03]], ax)


static func _beard_ring(c: Vector3, t: float, ph: float, seed: float) -> Vector3:
	var w := _beard_w(t)
	var tf := K.curve([[0.0, 0.028], [0.3, 0.033], [0.7, 0.03], [1.0, 0.014]], t)
	var s := sin(ph)
	var co := cos(ph)
	var wrap := K.curve([[0.0, 0.07], [0.25, 0.046], [0.5, 0.016], [1.0, 0.0]], t)
	var ridge := pow(0.5 + 0.5 * cos(ph * BEARD_CLUMPS + 0.6 * sin(t * 4.0 + seed)), 2.0) - 0.4
	var dr := (0.004 + 0.01 * smoothstep(0.1, 0.85, t)) * ridge * (1.0 if co > -0.2 else 0.3) * (0.8 + 0.6 * s * s)
	var x := w * s + s * dr
	var z := (tf * co if co > 0.0 else tf * 0.55 * co) + co * dr - wrap * s * s
	# (the bottom rounds up at the sides: a U, not a level cut)
	var lift := 0.03 * s * s * smoothstep(0.6, 1.0, t)
	return c + Vector3(x, lift, z)


# A point on the core: t down it, ph round it (0 the front), lifted off it.
static func _core_at(spine: Array, t: float, ph: float, lift: float) -> Vector3:
	var tt := clampf(t, 0.0, 1.0)
	var f := tt * (spine.size() - 1)
	var i := mini(int(f), spine.size() - 2)
	var c: Vector3 = (spine[i] as Vector3).lerp(spine[i + 1], f - i)
	var p := _beard_ring(c, tt, ph, 1.3)
	var out := Vector3(p.x - c.x, 0.0, p.z - c.z)
	out = out.normalized() if out.length() > 0.001 else Vector3.BACK
	p += out * lift
	if t > 1.0:
		p += Vector3(0.0, -(t - 1.0) * 0.25, 0.01 * (t - 1.0))
	return p


# A tapering lock along `pts`, flattened `flat` (depth / width), painted P_BEARD with alpha `layer` (SHADER: 1 the core,
# 0.8 the moustache, 0.7 clumps and locks, 0.6 the braids, 0.5 the brows).
static func _lock(b, pts: Array, up: Vector3, wide: float, flat: float, taper: float, layer: float, shade: float, n := 12, sides := 7) -> void:
	var path := K.spline(pts, n)
	var cnt := path.size()
	b.paint(Color(shade, 0.0, 0.0, layer), P_BEARD)
	b.group()
	b.sweep(path, up, sides, func(i: int, j: int) -> Vector2:
		var tt := float(i) / (cnt - 1)
		var w := wide * lerpf(0.65, 1.0, smoothstep(0.0, 0.25, tt)) * (1.0 - pow(tt, 1.6) * taper)
		var a := TAU * j / sides
		return Vector2(cos(a) * w, sin(a) * w * flat), true)


static func beard_mesh() -> ArrayMesh:
	if _cache.has("beard"):
		return _cache["beard"]
	var b := K.Bag.new()
	b.use(_beard_weights)
	var spine := K.spline(BEARD_SPINE, 17)
	# the core: one clumped mass, in shade under the locks
	var n := 20
	var rings := []
	for i in spine.size():
		var t := float(i) / (spine.size() - 1)
		var ring := []
		for j in n:
			ring.append(_beard_ring(spine[i], t, PI + TAU * j / n, 1.3))
		rings.append(ring)
	b.group()
	b.paint(Color(0.3, 0.0, 0.0, 1.0), P_BEARD)
	b.tube(rings, true)
	# the under-layer: a short beard lying over his cheeks, jaw and chin from the beard line down, under everything else
	# (so the sideburns and the jaw read as one growth, not separate clumps), rising out of the skin at its top edge
	_beard_shell(b)
	# jaw clumps: rooted along the beard line from under his lip round to the sideburns, lying close down over the jaw
	# (the outer ones run on down the jawline from in front of his ears) and then out onto the core, overlapping their
	# neighbours
	for side: float in [-1.0, 1.0]:
		for k in 7:
			var u := (k + 0.5) / 7.0
			var sd := K.hash1(k * 3.1 + side * 7.7)
			var ax := lerpf(0.012, 0.106, pow(u, 0.85))
			var y0 := _beard_line(ax)
			var fall := lerpf(0.03, 0.115, u * u)
			var lift := lerpf(0.02, 0.009, u * u)
			var pts := []
			var outn := Vector3.BACK
			for s in 4:
				var f := s / 3.0
				var p := fp(ax * side * lerpf(1.0, 0.9, f), y0 - fall * f)
				var nrm := fn(p)
				if s == 0:
					outn = Vector3(nrm.x, 0.0, nrm.z).normalized()
				pts.append(p + nrm * lerpf(-0.002, lift, sqrt(f)))
			var ph := side * lerpf(0.18, 1.3, u)
			var t_end := lerpf(0.62, 0.4, u) + 0.08 * (sd - 0.5)
			pts.append(_core_at(spine, t_end, ph * 0.9, 0.006))
			_lock(b, pts, outn, lerpf(0.026, 0.022, u) * (0.9 + 0.2 * sd), 0.7, 0.9, 0.7, 0.45 + 0.35 * sd, 9, 6)
	# locks over the front from the chin down, drawing in as they fall; nearly as long at the sides as in the middle
	# (the bottom a broad U)
	for k in 12:
		var u := (k + 0.5) / 12.0 * 2.0 - 1.0
		var au := absf(u)
		var sd := K.hash1(k * 5.3 + 1.0)
		var ph0 := u * 1.25
		var t0 := 0.08 + 0.14 * au + 0.05 * sd
		var t1 := lerpf(1.05, 0.9, au * au) + 0.05 * (sd - 0.5)
		var pts := []
		for s in 5:
			var f := s / 4.0
			pts.append(_core_at(spine, lerpf(t0, t1, f), ph0 * lerpf(1.0, 0.7, f), [-0.007, 0.022, 0.02, 0.015, 0.008][s]))
		_lock(b, pts, Vector3(sin(ph0), 0.0, cos(ph0)), (0.025 + 0.008 * sd) * lerpf(1.0, 0.85, au), 0.75, 0.88, 0.7, 0.3 + 0.6 * sd, 11, 6)
	# wisps at the bottom, curling up at the corners (the U's ragged edge)
	for k in 7:
		var u := (k + 0.5) / 7.0 * 2.0 - 1.0
		var sd := K.hash1(k * 9.1 + 4.0)
		var root := _core_at(spine, 0.74 + 0.08 * sd, u * 1.1, 0.004)
		var end := _core_at(spine, 1.02 + 0.04 * sd - 0.06 * absf(u), u * 1.25, 0.0)
		var curl := end + Vector3(0.012 * u, 0.008 + 0.01 * absf(u), 0.008)
		_lock(b, [root, root.lerp(end, 0.5) + Vector3(0.006 * u, 0.0, 0.01), end, curl], Vector3.BACK, 0.011 + 0.004 * sd, 0.7, 0.92, 0.7, 0.5 + 0.4 * sd, 9, 5)
	# the braids, from the beard's corners: each a chain of plaited lobes, two gold rings and a tuft
	for side: float in [-1.0, 1.0]:
		_braid(b, side)
	# the moustache: big and bushy, three locks a side fanning from under his nose out over his mouth, the top one
	# curling up over his cheek into a grin, the lower ones drooping into the beard
	b.use(K.HEAD)
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var lo := 0.006 * k
			var pts := [fp(0.005 * side, -0.046 - 0.002 * k) + Vector3(0, 0, 0.005), fp(0.026 * side, -0.052 - lo) + Vector3(0, 0, 0.013),
					fp(0.05 * side, -0.06 - lo * 1.3) + Vector3(0.002 * side, 0, 0.015)]
			if k == 0:
				pts.append_array([fp(0.07 * side, -0.056) + Vector3(0.008 * side, 0, 0.016), fp(0.082 * side, -0.043) + Vector3(0.014 * side, 0.002, 0.015),
						fp(0.081 * side, -0.033) + Vector3(0.017 * side, 0.004, 0.012)])
			else:
				pts.append_array([fp(0.068 * side, -0.07 - lo) + Vector3(0.006 * side, 0, 0.014), fp(0.078 * side, -0.088 - lo) + Vector3(0.008 * side, 0, 0.016)])
			_lock(b, pts, Vector3.UP, [0.021, 0.018, 0.015][k], 0.66, 0.85, 0.8, [0.6, 0.45, 0.75][k], 12, 6)
	# bushy brows (the original's big grey brows): a thick lock along each brow ridge, tufts bristling up and out of it
	for side: float in [-1.0, 1.0]:
		var line := []
		for k in 5:
			var u := float(k) / 4.0
			var r := fp((0.012 + 0.066 * u) * side, 0.028 + 0.012 * u - 0.012 * u * u)
			line.append(r + fn(r) * 0.003)
		_lock(b, line, Vector3.UP, 0.0115, 0.62, 0.6, 0.5, 0.45, 10, 7)
		for k in 9:
			var u := (k + 0.5) / 9.0
			var sd := K.hash1(k * 2.3 + side * 5.0)
			var root := fp((0.014 + 0.062 * u) * side, 0.031 + 0.012 * u - 0.012 * u * u + 0.003 * (sd - 0.5))
			var out := Vector3(side * (0.75 + 0.2 * u), 0.3 + 0.3 * sd, 0.45 - 0.2 * u).normalized()
			var ln := 0.016 + 0.016 * u + 0.008 * sd
			_lock(b, [root + fn(root) * 0.004, root + out * ln * 0.5 + fn(root) * 0.008, root + out * ln + fn(root) * 0.006], Vector3.BACK,
					0.0095, 0.6, 0.85, 0.5, 0.3 + 0.6 * sd, 4, 4)
	_cache["beard"] = b.commit()
	return _cache["beard"]


# The beard's under-layer over the face, column by column round the front of the head (az from his right ear to his
# left), each from the beard line down under the jaw: the face's surface a little out (thin at the top edge, where it
# grows out of the skin), painted P_BEARD with alpha 0.85 (SHADER: short hair).
static func _beard_shell(b) -> void:
	var cols := 30
	var rows_n := 9
	var rows := []
	for i in rows_n + 1:
		rows.append([])
	for j in cols + 1:
		var az := lerpf(-1.5, 1.5, float(j) / cols)
		# the beard line's elevation in this column (where the face's y meets _beard_line at its x)
		var lo := -1.3
		var hi := 0.7
		for k in 24:
			var mid := (lo + hi) * 0.5
			var p := H.surface(Vector3(sin(az) * cos(mid), sin(mid), cos(az) * cos(mid))) - HEAD_C
			if p.y > _beard_line(absf(p.x)):
				hi = mid
			else:
				lo = mid
		var e0 := (lo + hi) * 0.5
		for i in rows_n + 1:
			var v := float(i) / rows_n
			var el := lerpf(e0, -1.25, pow(v, 1.15))
			var d := Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))
			var th := lerpf(0.0005, 0.009, smoothstep(0.0, 0.35, v)) + 0.003 * K.noise2(j * 0.8, i * 0.9)
			# at the sides it sinks under the skin, a little more or less row by row, so where it ends is a ragged line the
			# skin cuts (ended above the skin, the last column was a straight grey edge like a pasted-on panel)
			var sink := smoothstep(1.18, 1.45, absf(az) + 0.07 * K.noise2(i * 1.7, 3.0 + j * 0.2))
			th = lerpf(th, -0.004, sink)
			rows[i].append(H.surface(d) + d * th)
	b.paint(Color(0.4, 0.0, 0.0, 0.85), P_BEARD)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3: return p - HEAD_C)


# A braid: three strands plaited (lobes leaning left and right in turn down it), two gold rings round it, a tuft.
static func _braid(b, side: float) -> void:
	var path := K.spline([Vector3(0.052 * side, 1.845, 0.212), Vector3(0.056 * side, 1.79, 0.226), Vector3(0.054 * side, 1.73, 0.232),
			Vector3(0.05 * side, 1.675, 0.23)], 40)
	var fr := K.frames(path, Vector3.BACK)
	var lobes := 11
	for k in lobes:
		var t := (k + 0.5) / lobes
		var i := int(t * (path.size() - 1))
		var c: Vector3 = path[i]
		var sd: Vector3 = fr[i][0]
		var up: Vector3 = fr[i][1]   # (out from his chest)
		var tg: Vector3 = fr[i][2]
		var lean := 0.62 * (1.0 if k % 2 == 0 else -1.0)
		var long := (tg * cos(lean) + sd * sin(lean)).normalized()
		var across := long.cross(up).normalized()
		var r := 0.0155 * (1.0 - 0.25 * t)
		b.paint(Color(0.35 + 0.4 * K.hash1(k + side * 3.0), 0.0, 0.0, 0.6), P_BEARD)
		b.group()
		_ellipsoid(b, c + across * 0.004 * (1.0 if k % 2 == 0 else -1.0), Basis(across, long, up), Vector3(r * 0.75, r * 1.45, r * 0.8), 4, 7)
	# the tuft below the last ring
	var end: Vector3 = path[-1]
	for k in 5:
		var a := (k - 2.0) * 0.32
		var dir := Vector3(sin(a) * 0.6 + 0.08 * side, -1.0, 0.18).normalized()
		_lock(b, [end + Vector3(0, 0.012, 0), end + dir * 0.025, end + dir * 0.048 + Vector3(sin(a) * 0.01, 0.0, 0.0)], Vector3.BACK,
				0.009, 0.8, 0.85, 0.7, 0.5 + 0.1 * k, 4, 4)
	# gold rings (two, the lower one wider), a ridge round each
	for k in 2:
		var t := 0.5 if k == 0 else 0.93
		var i := int(t * (path.size() - 1))
		var c: Vector3 = path[i]
		var tg: Vector3 = fr[i][2]
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		b.group()
		var rr := 0.0165 + 0.002 * k
		var rows := []
		for s in 6:
			var hh := lerpf(-0.009, 0.009, s / 5.0)
			var bulge := rr + 0.0035 * sqrt(maxf(1.0 - pow(hh / 0.0095, 2.0), 0.0)) + 0.0012 * (1.0 if s == 2 or s == 3 else 0.0)
			var ring := []
			var u := tg.cross(Vector3.RIGHT).normalized()
			var w := tg.cross(u)
			for j in 14:
				var a := TAU * j / 14.0
				ring.append(c + tg * hh + (u * cos(a) + w * sin(a)) * bulge)
			rows.append(ring)
		b.tube(rows, true)


# ---------------------------------------------------------------- the bear hood

# The hood's surface the way `d` points from HEAD_C: the head's own, out over the cropped hair by the fur's thickness,
# taller over the crown (the bear's head is rounder than his) and fuller behind.
static func _hood_r(d: Vector3) -> Vector3:
	var p: Vector3 = H._head_r(d)
	var top := smoothstep(0.05, 0.85, d.y)
	var th := 0.03 + 0.02 * top + 0.008 * smoothstep(0.0, -0.8, d.z)
	th += 0.006 * (K.noise2(atan2(d.x, d.z) * 4.0 + 7.0, d.y * 5.0) - 0.5)
	return p + d * th


# How low the hood comes (y from HEAD_C) by the angle round from his front: a brim over his brows, down over his ears,
# low behind to the nape.
const HOOD_EDGE := [[0.0, 0.064], [0.42, 0.06], [0.8, 0.036], [1.1, -0.02], [1.45, -0.072], [1.9, -0.1], [2.5, -0.116], [3.1416, -0.12]]


static func _hood_dir(az: float, el: float) -> Vector3:
	return Vector3(sin(az) * cos(el), sin(el), cos(az) * cos(el))


static func _edge_el(az: float) -> float:
	var want := K.profile(HOOD_EDGE, absf(wrapf(az, -PI, PI)))
	var lo := -PI * 0.5
	var hi := PI * 0.5
	for k in 24:
		var mid := (lo + hi) * 0.5
		if _hood_r(_hood_dir(az, mid)).y < want:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


# Where the hood's front is (model space) at height y from HEAD_C, x across.
static func _hood_front(x: float, y: float) -> Vector3:
	var u := clampf(x / 0.16, -0.95, 0.95)
	var v := clampf(y / 0.2, -0.95, 0.95)
	for i in 10:
		var p := _hood_r(Vector3(u, v, sqrt(maxf(1.0 - u * u - v * v, 0.0025))).normalized())
		u = clampf(u + (x - p.x) / 0.16, -0.99, 0.99)
		v = clampf(v + (y - p.y) / 0.2, -0.99, 0.99)
	return HEAD_C + _hood_r(Vector3(u, v, sqrt(maxf(1.0 - u * u - v * v, 0.0025))).normalized())


static func hood_mesh() -> ArrayMesh:
	if _cache.has("hood"):
		return _cache["hood"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	var pts := PackedVector3Array()
	# the dome: rows from the edge up to the crown
	var lon := 44
	var lat := 14
	var rows := []
	for i in lat + 1:
		rows.append([])
	var edge := []
	for j in lon:
		var az := TAU * j / lon - PI
		var e0 := _edge_el(az)
		for i in lat + 1:
			var v := float(i) / lat
			var el := lerpf(e0, PI * 0.5, 1.0 - pow(1.0 - v, 1.25))
			var p: Vector3 = HEAD_C + _hood_r(_hood_dir(az, el))
			rows[i].append(p)
			pts.append(p)
		edge.append(rows[0][j])
	b.paint(Color(1, 1, 1, 1), P_FUR)
	b.group()
	b.grid(rows, func(p: Vector3) -> Vector3: return p - HEAD_C, true)
	# the rim: a soft roll of fur all round the edge (no paper edge), fuller along the brim
	var path := []
	for j in lon + 1:
		var p: Vector3 = edge[j % lon]
		var q := p - HEAD_C
		path.append(p + Vector3(q.x, 0.0, q.z).normalized() * 0.002 + Vector3(0, -0.002, 0))
	var cnt := path.size()
	b.paint(Color(1, 1, 1, 0.5), P_FUR)
	b.group()
	b.sweep(path, Vector3.UP, 7, func(i: int, j: int) -> Vector2:
		var p: Vector3 = path[i]
		var front := smoothstep(0.3, 0.9, (p - HEAD_C).normalized().z)
		var r := 0.011 + 0.005 * front + 0.003 * K.noise2(i * 0.7, 3.0)
		var a := TAU * j / 7.0
		return Vector2(cos(a) * r, sin(a) * r * 1.1), false)
	for p in path:
		pts.append(p)
	# the bear's snout over his forehead: a short round muzzle, a black nose on its end
	var root := _hood_front(0.0, 0.102)
	var sc := root + Vector3(0, 0.0, 0.012)
	b.paint(Color(1, 1, 1, 0.8), P_FUR)
	b.group()
	_ellipsoid(b, sc, Basis(Vector3.RIGHT, Vector3(0, 1, 0.25).normalized(), Vector3(0, -0.25, 1).normalized()), Vector3(0.05, 0.04, 0.062), 10, 16)
	var tip := sc + Vector3(0, 0.012, 0.056)
	b.paint(Color(1, 1, 1, 1), P_BEAD)
	b.group()
	_ellipsoid(b, tip, Basis(Vector3.RIGHT, Vector3(0, 1, -0.3).normalized(), Vector3(0, 0.3, 1).normalized()), Vector3(0.021, 0.014, 0.014), 6, 10)
	# its bead eyes, either side of the snout's root
	for side: float in [-1.0, 1.0]:
		var ep := _hood_front(0.052 * side, 0.132)
		b.paint(Color(1, 1, 1, 1), P_BEAD)
		b.group()
		_ellipsoid(b, ep + fn(ep) * -0.002, Basis.IDENTITY, Vector3(0.012, 0.012, 0.009), 6, 10)
	# its teeth along the brim over his brow: two fangs and little ones between
	for k in 6:
		var u := (k + 0.5) / 6.0 * 2.0 - 1.0
		var fang := absf(absf(u) - 0.75) < 0.1
		var x := u * 0.05
		var p := _hood_front(x, 0.062) + Vector3(0, -0.006, 0.004)
		var ln := 0.021 if fang else 0.011
		var r := 0.0072 if fang else 0.0055
		var path2 := [p, p + Vector3(0, -ln * 0.55, 0.003), p + Vector3(-0.002 * signf(u), -ln, -0.002)]
		var c2 := path2.size()
		b.paint(Color(1, 1, 1, 1), P_CLAW)
		b.group()
		b.sweep(K.spline(path2, 6), Vector3.BACK, 7, func(i: int, j: int) -> Vector2:
			var t := float(i) / 6.0
			var a := TAU * j / 7.0
			var w := r * (1.0 - 0.92 * pow(t, 1.4))
			return Vector2(cos(a) * w, sin(a) * w * 0.8), true)
	# round ears on top, a little cupped, sunk into the fur at their roots
	for side: float in [-1.0, 1.0]:
		var ec := HEAD_C + _hood_r(_hood_dir(0.95 * side, 0.95)) + Vector3(0.0, 0.012, 0.0)
		var face := Vector3(0.4 * side, 0.1, 0.9).normalized()
		var up := (Vector3(0.25 * side, 1.0, -0.1) - face * Vector3(0.25 * side, 1.0, -0.1).dot(face)).normalized()
		var acr := up.cross(face)
		b.paint(Color(1, 1, 1, 0.3 if side > 0 else 0.31), P_FUR)
		b.group()
		b.blob(ec, 8, 14, func(d: Vector3) -> Vector3:
			var cup := -0.008 * maxf(0.0, 1.0 - (d.x * d.x + d.y * d.y)) if d.z > 0.0 else 0.0
			return acr * (d.x * 0.038) + up * (d.y * 0.036 + 0.01) + face * (d.z * 0.013 + cup))
		for j in 40:
			var a := TAU * j / 40.0
			pts.append(ec + acr * cos(a) * 0.038 + up * (sin(a) * 0.036 + 0.01))
	# the gold ring through his right ear (the original's), and the sun on its crown
	var er := HEAD_C + _hood_r(_hood_dir(-0.95, 0.95)) + Vector3(0.0, 0.012, 0.0)
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.group()
	_torus(b, er + Vector3(-0.034, 0.012, 0.0), Vector3(0, 0, 1), 0.016, 0.0035, 14, 6)
	var sun := _hood_front(0.0, 0.19)
	var sn := (sun - HEAD_C).normalized()
	_sun(b, sun + sn * 0.003, sn, 0.03)
	# a little wing on each side: white feathers fanning back from a gold clasp above the ear
	for side: float in [-1.0, 1.0]:
		var at := HEAD_C + _hood_r(_hood_dir(1.75 * side, 0.32))
		var nrm := (at - HEAD_C).normalized()
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		b.group()
		_ellipsoid(b, at + nrm * 0.004, Basis(nrm.cross(Vector3.UP).normalized(), Vector3.UP, nrm), Vector3(0.017, 0.017, 0.008), 6, 12)
		b.paint(Color(1, 1, 1, 1), P_GLOW)
		b.group()
		_ellipsoid(b, at + nrm * 0.011, Basis(nrm.cross(Vector3.UP).normalized(), Vector3.UP, nrm), Vector3(0.008, 0.008, 0.004), 5, 10)
		for k in 5:
			var ang := deg_to_rad(12.0 + 21.0 * k)
			var dir := (Vector3(0.0, cos(ang), -sin(ang)) + nrm * 0.3).normalized()
			b.paint(Color(1, 1, 1, float(k) / 5.0), P_FEATHER)
			b.group()
			_feather(b, at + nrm * (0.007 - 0.0014 * k) + dir * 0.008, dir, nrm, 0.15 - 0.014 * k, 0.026 - 0.0022 * k, 0.18)
	_cache["hood_pts"] = pts
	_cache["hood"] = b.commit()
	return _cache["hood"]


# A gold sun facing n: a puffy disc with rays, a glowing heart.
static func _sun(b, c: Vector3, n: Vector3, r: float) -> void:
	var up := (Vector3.UP - n * n.dot(Vector3.UP)).normalized()
	var ac := up.cross(n)
	var rows := []
	for i in 5:
		var t := float(i) / 4.0
		var ring := []
		for j in 32:
			var a := TAU * j / 32.0
			var ray := 1.0 if j % 2 == 0 else 0.72
			var rr := r * lerpf(ray, 0.0, t * t) * (1.0 if i < 4 else 0.0)
			ring.append(c + (ac * cos(a) + up * sin(a)) * rr + n * (r * 0.28 * sin(PI * 0.5 * t)))
		rows.append(ring)
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.group()
	b.tube(rows, true)
	b.paint(Color(1, 1, 1, 1), P_GLOW)
	b.group()
	_ellipsoid(b, c + n * r * 0.26, Basis(ac, up, n), Vector3(r * 0.42, r * 0.42, r * 0.16), 5, 12)


# ---------------------------------------------------------------- bare-headed: the circlet

static func circlet_mesh() -> ArrayMesh:
	if _cache.has("circlet"):
		return _cache["circlet"]
	var b := K.Bag.new()
	b.use(K.HEAD)
	# the band: round his head above the brows, tipped down a little behind
	var path := []
	var n := 48
	for j in n + 1:
		var az := TAU * j / n
		var want := lerpf(0.072, 0.03, 0.5 - 0.5 * cos(az))
		var lo := -PI * 0.5
		var hi := PI * 0.5
		var dir := Vector3.ZERO
		for k in 22:
			var mid := (lo + hi) * 0.5
			dir = _hood_dir(az, mid)
			if (H.surface(dir) - HEAD_C).y < want:
				lo = mid
			else:
				hi = mid
		dir = _hood_dir(az, (lo + hi) * 0.5)
		var p := H.surface(dir)
		path.append(p + Vector3(dir.x, 0.0, dir.z).normalized() * 0.006)
	b.paint(Color(1, 1, 1, 1), P_GOLD)
	b.group()
	b.sweep(path, Vector3.UP, 8, func(i: int, j: int) -> Vector2:
		var a := TAU * j / 8.0
		return Vector2(cos(a) * 0.0055, sin(a) * 0.011), false)
	# the sun on his brow
	var front: Vector3 = path[0]
	var fnrm := Vector3(0, 0.15, 1).normalized()
	_sun(b, front + fnrm * 0.006 + Vector3(0, 0.004, 0), fnrm, 0.032)
	# white feathers at his temples, tucked into the band, sweeping up and back
	for side: float in [-1.0, 1.0]:
		var at: Vector3 = path[int(n * (0.2 if side > 0 else 0.8))]
		var nrm := Vector3(at.x - HEAD_C.x, 0.0, at.z - HEAD_C.z).normalized()
		b.paint(Color(1, 1, 1, 1), P_GOLD)
		b.group()
		_ellipsoid(b, at + nrm * 0.006, Basis(nrm.cross(Vector3.UP).normalized(), Vector3.UP, nrm), Vector3(0.014, 0.014, 0.006), 5, 10)
		for k in 3:
			var ang := deg_to_rad(15.0 + 24.0 * k)
			var dir := (Vector3(0.0, cos(ang), -sin(ang)) + nrm * 0.22).normalized()
			b.paint(Color(1, 1, 1, float(k) / 3.0), P_FEATHER)
			b.group()
			_feather(b, at + nrm * 0.008 + dir * 0.006, dir, nrm, 0.1 - 0.014 * k, 0.015, 0.2)
	_cache["circlet"] = b.commit()
	return _cache["circlet"]
