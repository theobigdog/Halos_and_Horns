# Rubble heaps (Ted, Dec 6: the two dungeon rubble piles' "bricks don't match the set, lots of clipping... make a couple
# more from different materials"). A heap is grown, not scattered: a low core mound, then pieces dropped onto it one at
# a time. Every piece comes to rest on what is already under it (a height map of the heap so far, sampled under its
# whole footprint, and tipped to the slope there), so nothing passes through anything else; the heap stops growing
# where the old piece's outline says it should. Same boxes as before for the two old ones (maps stand things on them).
#
#   "blocks"   the dungeon walls' own cut stones (courses 25 cm, blocks 37.5 / 50 cm long, 30 cm deep) and halves
#   "wood"     snapped beams, planks and a few laths, splintered at the break, in the lumber pile's grain
#   "rocks"    field stones of every size, and grit between them
#   "plaster"  slabs of lime plaster (painted on one face), lath, and the bricks from behind it
extends RefCounted

const CP = preload("res://scripts/classic_props.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const M = preload("res://scripts/refined_masonry.gd")
const RM = preload("res://scripts/refined_models.gd")

const SLAB := 0.5   # (the stone shader: one piece of stone, no courses)
const CELL := 0.06


class Heap:
	var x0: float
	var nx: int
	var nz: int
	var size: Vector3
	var ridge: Array
	var h := PackedFloat32Array()

	func tall(x: float) -> float:
		for i in ridge.size() - 1:
			if x <= float(ridge[i + 1][0]):
				return lerpf(ridge[i][1], ridge[i + 1][1], clampf((x - float(ridge[i][0])) / (float(ridge[i + 1][0]) - float(ridge[i][0])), 0.0, 1.0))
		return float(ridge[ridge.size() - 1][1])

	# how high the heap should be at (x, z): its ridge, falling away to both sides
	func target(x: float, z: float) -> float:
		var t := clampf(absf(z) / (size.z * 0.5), 0.0, 1.0)
		return tall(x) * (1.0 - pow(t, 1.5))

	func at(x: float, z: float) -> float:
		var i := clampi(int((x - x0) / CELL), 0, nx - 1)
		var j := clampi(int((z + size.z * 0.5) / CELL), 0, nz - 1)
		return h[j * nx + i]

	func raise(x: float, z: float, y: float) -> void:
		var i := int((x - x0) / CELL)
		var j := int((z + size.z * 0.5) / CELL)
		if i < 0 or j < 0 or i >= nx or j >= nz:
			return
		h[j * nx + i] = maxf(h[j * nx + i], y)


# A piece rocked a few degrees about its own length and width: pieces resting the same way on one surface lay faces in
# one plane, and those flicker where they cross (the flicker check found hundreds in the wood heap).
static func _jiggle(xf: Variant, rng: RandomNumberGenerator) -> Variant:
	if xf == null:
		return null
	var t: Transform3D = xf
	var a := rng.randf_range(0.03, 0.06) * (1.0 if rng.randf() < 0.5 else -1.0)
	var b := rng.randf_range(0.03, 0.06) * (1.0 if rng.randf() < 0.5 else -1.0)
	return Transform3D(t.basis * Basis(Vector3.RIGHT, a) * Basis(Vector3.BACK, b), t.origin)


static func _c(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)


# An irregular box: its eight corners each knocked in a little (`chip` metres at most), the faces kept flat-ish by
# splitting each through its own middle. Centre at the origin; `xf` lands it.
static func _stone(st: SurfaceTool, xf: Transform3D, s: Vector3, col: Color, rng: RandomNumberGenerator, chip: float, bulge := 0.0) -> void:
	var pts := []
	for c in 8:
		var sg := Vector3(1 if c & 1 else -1, 1 if c & 2 else -1, 1 if c & 4 else -1)
		var p := sg * s * 0.5 - sg * Vector3(rng.randf() * chip, rng.randf() * chip, rng.randf() * chip)
		pts.append(xf * p)
	var ctr := xf * Vector3.ZERO
	for f: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		var mid: Vector3 = (pts[f[0]] + pts[f[1]] + pts[f[2]] + pts[f[3]]) * 0.25
		var out := mid - ctr
		mid += out.normalized() * bulge * rng.randf_range(0.3, 1.0)
		var tone := col.darkened(rng.randf() * 0.07)
		for j in 4:
			P.grp(st)
			CP._tri(st, pts[f[j]], pts[f[(j + 1) % 4]], mid, tone, out)


# Drop a piece of footprint (length, width) and height `ht` at (x, z) turned `yaw`: where it would rest, tipped to the
# heap under it. Returns the transform for its middle, or null if it would stand above the heap's outline.
static func _drop(hp: Heap, x: float, z: float, yaw: float, ln: float, wd: float, ht: float, slack := 0.12, sink := 0.0) -> Variant:
	var ax := Vector2(cos(yaw), -sin(yaw))
	var az := Vector2(-ax.y, ax.x)
	var samples := []
	var nl := maxi(2, int(ln / CELL) + 1)
	var nw := maxi(2, int(wd / CELL) + 1)
	for i in nl:
		for j in nw:
			var u := (float(i) / (nl - 1) - 0.5) * ln
			var v := (float(j) / (nw - 1) - 0.5) * wd
			var p := Vector2(x, z) + ax * u + az * v
			if p.x < hp.x0 or p.x > hp.x0 + hp.size.x or absf(p.y) > hp.size.z * 0.5:
				return null   # (the heap keeps inside its box)
			samples.append([u, v, hp.at(p.x, p.y), p])
	# a plane through the highest points of each half, then raised until nothing under it pokes through
	var hu := [-INF, -INF]
	var hv := [-INF, -INF]
	for s: Array in samples:
		hu[0 if float(s[0]) < 0.0 else 1] = maxf(hu[0 if float(s[0]) < 0.0 else 1], s[2])
		hv[0 if float(s[1]) < 0.0 else 1] = maxf(hv[0 if float(s[1]) < 0.0 else 1], s[2])
	var su := clampf((float(hu[1]) - float(hu[0])) / (ln * 0.5), -1.5, 1.5)
	var sv := clampf((float(hv[1]) - float(hv[0])) / (wd * 0.5), -1.5, 1.5)
	# Tipped, the piece covers less ground than its length (cos of the tip): it may only rest on what lies under it
	# (Dec 10, Ted: "mid explosion... floating debris": resting on the far end of the full footprint left steeply tipped
	# pieces hanging in the air beside their support). Sampled again over what it really covers, every 3 cm.
	var lu := ln * 0.5 / sqrt(1.0 + su * su)
	var lv := wd * 0.5 / sqrt(1.0 + sv * sv)
	var mu := maxi(2, int(2.0 * lu / (CELL * 0.5)) + 1)
	var mv := maxi(2, int(2.0 * lv / (CELL * 0.5)) + 1)
	var under := []
	var base := -INF
	for i in mu:
		for j in mv:
			var u := (float(i) / (mu - 1) - 0.5) * 2.0 * lu
			var v := (float(j) / (mv - 1) - 0.5) * 2.0 * lv
			var p := Vector2(x, z) + ax * u + az * v
			under.append([u, v, p])
			base = maxf(base, hp.at(p.x, p.y) - su * u - sv * v)
	for s: Array in under:
		var p: Vector2 = s[2]
		if base + su * float(s[0]) + sv * float(s[1]) + ht > hp.target(p.x, p.y) + slack:
			return null
	# What it leaves for the next piece to land on is only the cells whose middle lies half a cell INSIDE what it covers
	# (a cell is 6 cm: marking every cell its edge touched let a chip rest on air beside a block), at its top less what
	# `sink` knocks off. A piece smaller than a cell holds nothing up.
	var hu_ := lu - CELL * 0.5
	var hv_ := lv - CELL * 0.5
	if hu_ > 0.0 and hv_ > 0.0:
		var r := sqrt(lu * lu + lv * lv)
		var i0 := maxi(0, int((x - r - hp.x0) / CELL))
		var i1 := mini(hp.nx - 1, int((x + r - hp.x0) / CELL))
		var j0 := maxi(0, int((z - r + hp.size.z * 0.5) / CELL))
		var j1 := mini(hp.nz - 1, int((z + r + hp.size.z * 0.5) / CELL))
		for i in range(i0, i1 + 1):
			for j in range(j0, j1 + 1):
				var c := Vector2(hp.x0 + (i + 0.5) * CELL - x, -hp.size.z * 0.5 + (j + 0.5) * CELL - z)
				var u := c.dot(ax)
				var v := c.dot(az)
				if absf(u) <= hu_ and absf(v) <= hv_:
					hp.h[j * hp.nx + i] = maxf(hp.h[j * hp.nx + i], base + su * u + sv * v + ht - 2.0 * sink)
	var tx := Vector3(ax.x, su, ax.y).normalized()
	var tz := Vector3(az.x, sv, az.y).normalized()
	var ty := tz.cross(tx).normalized()
	tz = tx.cross(ty).normalized()
	# sunk by `sink` (about half how far _stone knocks its corners in), so its rough underside meets what it rests on
	return Transform3D(Basis(tx, ty, tz), Vector3(x, base, z) + ty * (ht * 0.5 - sink))


# The core: a mound a little under the outline, drawn as dusty fill where the pieces leave gaps. Pieces rest on it 4 cm
# below its drawn face (its flat facets cut under the true curve): nested in the dust, never hovering over it.
static func _core(st: SurfaceTool, hp: Heap, col: Color, under := 0.8) -> void:
	var gx := maxi(4, int(hp.size.x / 0.2))
	var gz := maxi(4, int(hp.size.z / 0.2))
	var y := func(i: int, j: int) -> float:
		var x := hp.x0 + hp.size.x * i / gx
		var z := -hp.size.z * 0.5 + hp.size.z * j / gz
		return _mound(hp, x, z, under)
	for i in gx:
		for j in gz:
			var p := []
			for c: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				p.append(Vector3(hp.x0 + hp.size.x * c.x / gx, y.call(c.x, c.y), -hp.size.z * 0.5 + hp.size.z * c.y / gz))
			if p[0].y + p[1].y + p[2].y + p[3].y < 0.001:
				continue   # (flat on the ground: it drew a brown mat round the heap)
			P.grp0(st)
			CP._quad(st, p[0], p[1], p[2], p[3], col, Vector3.UP)
	# fill the height map with it
	for i in hp.nx:
		for j in hp.nz:
			var x := hp.x0 + (i + 0.5) * CELL
			var z := -hp.size.z * 0.5 + (j + 0.5) * CELL
			hp.h[j * hp.nx + i] = maxf(_mound(hp, x, z, under) - 0.04, 0.0)


# The mound's height at (x, z): a share of the outline, and at a low end it runs down to the ground over 40 cm (it
# stood there as a cut edge).
static func _mound(hp: Heap, x: float, z: float, under: float) -> float:
	var e := 1.0
	if float(hp.ridge[0][1]) < 1.0:
		e = minf(e, smoothstep(0.0, 0.4, x - hp.x0))
	if float(hp.ridge[hp.ridge.size() - 1][1]) < 1.0:
		e = minf(e, smoothstep(0.0, 0.4, hp.x0 + hp.size.x - x))
	return maxf(hp.target(x, z) * under * e - 0.05, 0.0)


static func _heap(size: Vector3, x0: float, ridge: Array) -> Heap:
	var hp := Heap.new()
	hp.x0 = x0
	hp.size = size
	hp.ridge = ridge
	hp.nx = int(ceil(size.x / CELL))
	hp.nz = int(ceil(size.z / CELL))
	hp.h.resize(hp.nx * hp.nz)
	return hp


# Grow a heap of `kind` into the buckets of k ("stone", "wood"). ridge: [[x, height], ...] along x from x0.
static func build(k: Dictionary, kind: String, size: Vector3, ridge: Array, seed: int, flat_left := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var x0 := float(ridge[0][0])
	var hp := _heap(size, x0, ridge)
	var stone: SurfaceTool = k["stone"] if k.has("stone") else P.begin()
	k["stone"] = stone
	var fill: Color = {"blocks": Color(0.34, 0.32, 0.29), "rocks": Color(0.33, 0.3, 0.26), "wood": Color(0.27, 0.23, 0.18), "plaster": Color(0.42, 0.4, 0.36)}[kind]
	if not k.has("earth"):
		k["earth"] = P.begin()
	_core(k["earth"], hp, fill, {"blocks": 0.8, "rocks": 0.74, "wood": 0.66, "plaster": 0.72}[kind])   # (grit and dust between the pieces: the earth floor's shader)
	if flat_left:   # (this side goes against the other half: a stepped face of whole blocks, cut flush)
		var y := 0.0
		for j in 9:
			var top := float(ridge[0][1]) * 0.9 * (j + 1) / 9.0
			var dz := size.z * lerpf(0.86, 0.3, (j + 0.5) / 9.0)
			var nb := maxi(1, int(dz / 0.5))
			for b in nb:
				var z := (b + 0.5) / nb * dz - dz * 0.5
				_stone(stone, Transform3D(Basis(), Vector3(x0 + 0.19, (y + top) * 0.5, z)), Vector3(0.36, top - y - 0.012, dz / nb - 0.014), _c(M.STONE.darkened(rng.randf_range(0.0, 0.18)), SLAB), rng, 0.012)
				for c in 3:
					hp.raise(x0 + 0.03 + c * 0.12, z, top)
			y = top
	var tries := int(size.x * size.z * (80.0 if kind == "wood" else (1000.0 if kind == "blocks" else 400.0)))
	var placed := 0
	for t in tries:
		if placed >= (120 if kind == "wood" else (1100 if kind == "blocks" else 420)):
			break
		var x := rng.randf_range(x0 + 0.15, x0 + size.x - 0.15)
		var z := rng.randf_range(-size.z * 0.5 + 0.15, size.z * 0.5 - 0.15)
		var big := 1.0 - float(t) / tries * 1.6   # (big pieces first, the small ones settle into the gaps)
		match kind:
			"blocks":
				var pick := rng.randf()
				if big > 0.2 and pick < 0.6 or pick < 0.3:   # a whole cut block or a half one, edges knocked
					var half := rng.randf() < 0.35
					var ln := (0.375 if rng.randf() < 0.55 else 0.5) * (0.5 if half else 1.0)
					var s := Vector3(ln, 0.2525 - 0.012, 0.3)
					var lying := rng.randf() < 0.75
					var dims := Vector3(s.x, s.y, s.z) if lying else Vector3(s.x, s.z, s.y)
					var xf = _jiggle(_drop(hp, x, z, rng.randf() * TAU, dims.x, dims.z, dims.y, 0.12, (0.045 if half else 0.03) * 0.5), rng)
					if xf != null:
						var col := M.STONE.darkened(rng.randf_range(-0.06, 0.16))
						_stone(stone, xf, dims, _c(col, SLAB), rng, 0.045 if half else 0.03, 0.01 if half else 0.004)
						placed += 1
				elif pick < 0.75:   # a broken lump of one
					var s := Vector3(rng.randf_range(0.12, 0.26), rng.randf_range(0.09, 0.17), rng.randf_range(0.1, 0.22))
					var xf = _jiggle(_drop(hp, x, z, rng.randf() * TAU, s.x * 0.9, s.z * 0.9, s.y * 0.9, 0.1, minf(s.x, s.z) * 0.12), rng)
					if xf != null:
						_stone(stone, xf, s, _c(M.STONE.darkened(rng.randf_range(-0.04, 0.2)), SLAB), rng, minf(s.x, s.z) * 0.35, 0.02)
						placed += 1
				else:   # chips and grit
					var r := rng.randf_range(0.035, 0.09)
					var s := Vector3(r * rng.randf_range(1.0, 1.6), r * rng.randf_range(0.6, 1.0), r)
					var xf = _jiggle(_drop(hp, x, z, rng.randf() * TAU, s.x, s.z, s.y * 0.8, 0.06, r * 0.15), rng)
					if xf != null:
						var col := M.STONE.darkened(rng.randf_range(-0.05, 0.25)) if rng.randf() < 0.8 else Color(0.62, 0.6, 0.55)
						_stone(stone, xf, s, _c(col, SLAB), rng, r * 0.4, r * 0.15)
						placed += 1
			"rocks":
				var r := lerpf(0.08, 0.42, pow(rng.randf(), 1.6) * (0.4 + 0.6 * big))
				var s := Vector3(r * rng.randf_range(1.6, 2.4), r * rng.randf_range(1.0, 1.5), r * rng.randf_range(1.4, 2.0))
				var xf = _jiggle(_drop(hp, x, z, rng.randf() * TAU, s.x * 0.9, s.z * 0.9, s.y * 0.85, 0.16, r * 0.12), rng)
				if xf != null:
					var col := Color(0.5, 0.47, 0.42).darkened(rng.randf_range(-0.1, 0.25))
					if rng.randf() < 0.25:
						col = Color(0.47, 0.42, 0.36).darkened(rng.randf_range(0.0, 0.2))
					_stone(stone, xf, s, _c(col, SLAB), rng, r * 0.45, r * 0.25)
					placed += 1
			"plaster":
				var pick := rng.randf()
				if pick < 0.45:   # a slab of plaster, painted one side
					var s := Vector3(rng.randf_range(0.18, 0.55), 0.028, rng.randf_range(0.14, 0.4)) * (1.0 if big > 0.3 else 0.6)
					var xf = _jiggle(_drop(hp, x, z, rng.randf() * TAU, s.x, s.z, s.y, 0.1, 0.008), rng)
					if xf != null:
						var paint: Color = [Color(0.86, 0.83, 0.74), Color(0.72, 0.78, 0.74), Color(0.83, 0.74, 0.6)][rng.randi() % 3]
						_stone(stone, xf, s, _c(Color(0.74, 0.71, 0.65), SLAB), rng, 0.04)
						_stone(stone, xf * Transform3D(Basis(), Vector3(0, s.y * 0.5 + 0.0025, 0)), Vector3(s.x * 0.9, 0.004, s.z * 0.9), _c(paint, SLAB), rng, 0.05)
						placed += 1
				elif pick < 0.85:   # a brick
					var s := Vector3(0.215, 0.065, 0.1025)
					var xf = _jiggle(_drop(hp, x, z, rng.randf() * TAU, s.x, s.z, s.y, 0.1, 0.005), rng)
					if xf != null:
						_stone(stone, xf, s, _c(Color(0.5, 0.31, 0.24).darkened(rng.randf_range(-0.05, 0.25)), SLAB), rng, 0.012)
						placed += 1
				else:   # a strip of lath
					var w := _wood(k)
					var ln := rng.randf_range(0.5, 1.2)
					var xf = _jiggle(_drop(hp, x, z, rng.randf() * TAU, ln, 0.035, 0.01, 0.1), rng)
					if xf != null:
						RM._board(w, xf, ln, 0.035, 0.009, Color(0.6, 0.5, 0.36), rng.randf() * 50.0)
			"wood":
				var w := _wood(k)
				var pick := rng.randf()
				var ln := rng.randf_range(0.7, 2.6) * (1.0 if big > 0.3 else 0.5)
				var wd := 0.2 if pick < 0.5 else (0.15 if pick < 0.75 else 0.05)
				var th := 0.04 if pick < 0.5 else (0.15 if pick < 0.75 else 0.025)
				var xf = _jiggle(_drop(hp, x, z, rng.randf() * TAU, ln, wd, th, 0.14), rng)
				if xf != null:
					var tint := Color(0.52, 0.47, 0.4).darkened(rng.randf_range(0.05, 0.4))   # (old timber gone grey, not new pine)
					RM._board(w, xf, ln, wd, th, tint, rng.randf() * 50.0)
					if rng.randf() < 0.45:
						_splinters(w, xf, ln, wd, th, tint, rng)
					placed += 1


static func _wood(k: Dictionary) -> SurfaceTool:
	if not k.has("lumber"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		k["lumber"] = st
	return k["lumber"]


# A snapped end: long thin slivers sticking out of one end of a board, along its grain.
static func _splinters(st: SurfaceTool, xf: Transform3D, ln: float, wd: float, th: float, tint: Color, rng: RandomNumberGenerator) -> void:
	var e := 1.0 if rng.randf() < 0.5 else -1.0
	for i in rng.randi_range(2, 4):
		var sl := rng.randf_range(0.05, 0.16)
		var sw := wd * rng.randf_range(0.15, 0.3)
		var st_ := th * rng.randf_range(0.3, 0.6)
		var z := rng.randf_range(-0.5, 0.5) * (wd - sw)
		var y := rng.randf_range(-0.5, 0.5) * (th - st_)
		RM._board(st, xf * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.08, 0.08)), Vector3(e * (ln * 0.5 + sl * 0.5 - 0.01), y, z)), sl, sw, st_, tint.lightened(0.08), rng.randf() * 50.0)
