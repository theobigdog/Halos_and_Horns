# Sculpts the clouds the three cloud houses stand on (scripts/cloud_houses.gd) and the banks round the Pearly Gates, one for each of their looks
# (scripts/pearly_checkpoint.gd), and writes assets/cloud_feet.res: a skin and a shadow shape each. Needed again only when a shape here or in either
# script's `puffs_of` changes (two minutes, headless; --only= leaves the others in the file as they are):
#   godot --headless --path . -s res://tools/cloud_foot_bake.gd [-- --only=cloud_tower --dry]
# The sculptor is tools/cumulus_bake.gd's (its distance field, its billows, what each corner of the skin knows). The body here is the houses' own
# puffs, the ones one stands on, drawn in a little and melted together; the billows packed over it bring it back out to them, no farther than a hand
# wherever somebody could stand, so feet and skin agree and nothing can hide in the fluff. What the house's plinth hides is left out. It is
# finished underneath as well: some houses hang in the air. The shadow shape, a hand inside the skin, is drawn too: what shows through a frayed crest.
extends "res://tools/cumulus_bake.gd"

const CloudHouses = preload("res://scripts/cloud_houses.gd")
const Gates = preload("res://scripts/pearly_checkpoint.gd")

const SPEC := {"sc": 0.8, "step": 0.055, "soft": 0.050}
const TRIS := {"cloud_cottage": 9900, "cloud_villa": 14700, "cloud_tower": 13400}
const DRAWN_IN := Vector3(0.09, 0.045, 0.09)
# The gates' clouds are lower and one stands right beside them: smaller billows, a finer grid. TRIS, SHADE, VAPOR: what each look has to spend, with
# what is left of a structure's 40,000 after the gates themselves (the glass and chrome one is the dearest).
# They stand on the ground: cut flat a little under it. Their skin is not frayed (its triangles are small billows wide, whole ones went missing at
# a crest): the vapor softens the outline, and the shadow shape is never seen.
const GATE_SPEC := {"sc": 0.52, "step": 0.036, "soft": 0.034}
const GATE_TRIS := [5250, 3980, 5250, 5250]
const GATE_SHADE := 440
const GATE_VAPOR := [540, 460, 540, 540]
const GATE_FOOT := -0.16
const GATE_IN := Vector3(0.065, 0.035, 0.065)
const PLINTH := {"cloud_cottage": Vector2(2.58, 1.98), "cloud_villa": Vector2(4.08, 2.48), "cloud_tower": Vector2(1.95, 1.95)}   # (half of it; the tower's is round)
const PLINTH_FOOT := {"cloud_cottage": 0.7, "cloud_villa": 0.8, "cloud_tower": 0.7}   # (how high its underside is)


var marble := []   # by look: the boxes of the gates that hide what stands in them


# A puff as the solids have it (cloud_houses.gd `_sf`), melted in over k metres. near: only that far round it (metres; 0: over the whole grid).
static func _melt_in(f: Field, c: Vector3, r: Vector3, e: float, k: float, near := 0.0) -> void:
	var a := Vector3i()
	var b := Vector3i(f.nx, f.ny, f.nz)
	if near > 0.0:
		a = Vector3i(((c - r - Vector3.ONE * near - f.o) / f.h).floor()).clamp(a, b)
		b = Vector3i(((c + r + Vector3.ONE * near - f.o) / f.h).ceil()).clamp(a, b)
	for z in range(a.z, b.z):
		for y in range(a.y, b.y):
			var i := (z * f.ny + y) * f.nx + a.x
			var q := Vector3(f.o.x + a.x * f.h, f.o.y + y * f.h, f.o.z + z * f.h) - c
			for x in range(a.x, b.x):
				var far := q.length()
				var g := pow(CloudHouses._sf(q, r, e), 1.0 / e)
				var d := far * (1.0 - 1.0 / g) if g > 0.05 else -r.y
				# (along the way out from its middle: too long where the skin leans away from that)
				if e < 3.0 and g > 0.05:
					d = g * (g - 1.0) / maxf(Vector3(q.x / (r.x * r.x), q.y / (r.y * r.y), q.z / (r.z * r.z)).length(), 0.0001)
				elif g > 0.05:
					d *= clampf(absf((q / maxf(far, 0.001)).dot(CloudHouses._sn(q, r, e))), 0.12, 1.0)
				var cur := f.d[i]
				var t := maxf(k - absf(cur - d), 0.0) / k
				f.d[i] = minf(cur, d) - t * t * k * 0.25
				q.x += f.h
				i += 1


# The deck as one stands on it: its solid is a plain hull, a good deal lower toward the rim than the round shape it is made from (up to 40 cm: feet
# sank that far into a cloud drawn round). And a low bank round the plinth's foot, which would hang in the air at the corners.
static func _deck_in(f: Field, planes: Array, hid: Vector2, foot: float, turned: bool) -> void:
	var i := 0
	for z in f.nz:
		for y in f.ny:
			for x in f.nx:
				var p := Vector3(f.o.x + x * f.h, f.o.y + y * f.h, f.o.z + z * f.h)
				if f.d[i] > -0.3:
					var d := -9.0
					for pl: Plane in planes:
						d = maxf(d, pl.distance_to(p))
					d += 0.04
					var q := Vector2(Vector2(p.x, p.z).length() - hid.x, -9.0) if turned else Vector2(absf(p.x) - hid.x, absf(p.z) - hid.y)
					var out := Vector3(maxf(q.x, 0.0), maxf(absf(p.y - foot + 0.3) - 0.3, 0.0), maxf(q.y, 0.0)).length() - 0.10
					d = minf(d, out)
					var t := maxf(0.09 - absf(f.d[i] - d), 0.0) / 0.09
					f.d[i] = minf(f.d[i], d) - t * t * 0.09 * 0.25
				i += 1


static func _height(planes: Array, x: float, z: float) -> float:
	var up := 9.0
	for p: Plane in planes:
		if p.normal.y > 0.001:
			up = minf(up, (p.d - p.normal.x * x - p.normal.z * z) / p.normal.y)
	return up


func _foot(kind: String) -> void:
	var t0 := Time.get_ticks_msec()
	var gate := int(kind.right(1)) if kind.begins_with("pearly") else -1
	var spec: Dictionary = GATE_SPEC if gate >= 0 else SPEC
	var sc: float = spec["sc"]
	var puffs: Array = Gates.puffs_of(gate) if gate >= 0 else CloudHouses.puffs_of(kind, CloudHouses.rng_of(kind))
	var lo := Vector3.ONE * 99.0
	var hi := -lo
	for p: Array in puffs:
		lo = lo.min(p[0] - p[1])
		hi = hi.max(p[0] + p[1])
	var f := Field.new(lo - Vector3.ONE * 0.45, hi + Vector3.ONE * 0.45, spec["step"])
	var near := []
	if gate >= 0:
		f.d.fill(0.4)
		for p: Array in puffs:
			_melt_in(f, p[0], (p[1] as Vector3) - GATE_IN, p[2], 0.07, 0.4)
		f.cut_foot(0.05, GATE_FOOT)
		near = puffs
	else:
		for p: Array in puffs.slice(1):
			_melt_in(f, p[0], (p[1] as Vector3) - DRAWN_IN, p[2], 0.09)
		var deck := _planes(CloudHouses._puff_solid(puffs[0][0], puffs[0][1], puffs[0][2]).points)
		_deck_in(f, deck, PLINTH[kind], PLINTH_FOOT[kind], kind == "cloud_tower")
		# (billows are looked for round these: the rim's puffs, and places all over the deck between them and the house)
		near = puffs.slice(1)
		for i in 40:
			var a := i * 2.39996
			var out := lerpf(0.5, 0.9, (i % 5) / 4.0)
			var at := Vector3(cos(a) * (puffs[0][1] as Vector3).x * out, 0.0, sin(a) * (puffs[0][1] as Vector3).z * out)
			near.append([Vector3(at.x, _height(deck, at.x, at.z) - 0.4, at.z), Vector3(0.7, 0.4, 0.7)])
	var rng := RandomNumberGenerator.new()
	rng.seed = 411 + gate if gate >= 0 else {"cloud_cottage": 401, "cloud_villa": 402, "cloud_tower": 403}[kind]
	var some := 0
	# [biggest, smallest, tries, how close, how far they stand out, small ones?, ...]
	var passes := [[0.66, 0.36, 6000, 0.58, 0.60, false, {"flat": 0.05, "flank": 0.17, "low": -0.1}], [0.31, 0.16, 20000, 0.55, 0.62, true, {"flat": 0.03, "flank": 0.08, "low": 0.02}]]
	if gate >= 0:
		passes[0][6] = {"flat": 0.04, "flank": 0.13, "low": 0.0}
		passes[1][6] = {"flat": 0.022, "flank": 0.055, "low": 0.05}
		if gate == 2:   # (heaped higher: bigger billows for the same triangles)
			passes[0][0] = 0.78
			passes[0][1] = 0.44
			passes[1][1] = 0.22
	for pass_: Array in passes:
		for b: Array in _billows(f, near, rng, pass_[0] * sc, pass_[1] * sc, pass_[2], pass_[3], pass_[4], sc, pass_[5], pass_[6]):
			f.add(b[0], Vector3.ONE * float(b[1]), b[2])
			some += 1
	if gate < 0:
		var was := f.d.duplicate()
		for b: Array in _underside(f, CloudHouses.FOOT[kind], sc, rng.seed):
			f.add(b[0], Vector3.ONE * float(b[1]), b[2])
			some += 1
		for y in f.ny:   # (only down there: the sides, and what one stands on, stay as they were)
			var keep := smoothstep(-0.02, 0.36, f.o.y + y * f.h)
			for z in (f.nz if keep > 0.0 else 0):
				var i := (z * f.ny + y) * f.nx
				for x in f.nx:
					f.d[i + x] = lerpf(f.d[i + x], was[i + x], keep)
	var raw := f.skin()
	# what stands inside the house's plinth (the gates' marble) nobody sees
	var hid: Vector2 = PLINTH.get(kind, Vector2.ZERO)
	var round_one := kind == "cloud_tower"
	var under := func(p: Vector3) -> bool:
		return p.y > 0.45 and (Vector2(p.x, p.z).length() < hid.x - 0.12 if round_one else absf(p.x) < hid.x - 0.12 and absf(p.z) < hid.y - 0.12)
	if gate >= 0:
		under = func(p: Vector3) -> bool: return marble[gate].any(func(b: AABB) -> bool: return b.has_point(p))
	var vs: PackedVector3Array = raw[0]
	var ids := PackedInt32Array()
	for t in range(0, raw[1].size(), 3):
		if not (under.call(vs[raw[1][t]]) and under.call(vs[raw[1][t + 1]]) and under.call(vs[raw[1][t + 2]])):
			ids.append_array([raw[1][t], raw[1][t + 1], raw[1][t + 2]])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_INDEX] = ids
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	var slim := _pack(vs, st.generate_lod(1.0, int(GATE_TRIS[gate] if gate >= 0 else TRIS[kind]) * 3))
	ids = slim[1]
	var known := _corners(f, slim[0], spec)
	vs = known[4]
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vs
	arrays[Mesh.ARRAY_NORMAL] = known[0]
	arrays[Mesh.ARRAY_COLOR] = known[1]
	arrays[Mesh.ARRAY_TEX_UV] = known[2]
	arrays[Mesh.ARRAY_TEX_UV2] = known[3] if gate < 0 else _none(vs.size())
	arrays[Mesh.ARRAY_INDEX] = ids
	st = SurfaceTool.new()
	st.create_from_arrays(arrays)
	var lods := {}
	for l: Array in [[0.42, 0.030], [0.15, 0.085]]:
		lods[l[1] * sc] = st.generate_lod(1.0, int(ids.size() / 3 * l[0]) * 3)
	var sh := f.skin(-0.2 * sc, 2)
	arr[Mesh.ARRAY_VERTEX] = sh[0]
	arr[Mesh.ARRAY_INDEX] = sh[1]
	st = SurfaceTool.new()
	st.create_from_arrays(arr)
	var shade := _pack(sh[0], st.generate_lod(1.0, (GATE_SHADE if gate >= 0 else 1000) * 3))
	var inner := []
	inner.resize(Mesh.ARRAY_MAX)
	inner[Mesh.ARRAY_VERTEX] = shade[0]
	inner[Mesh.ARRAY_INDEX] = shade[1]
	var tells := _corners(f, (shade[0] as PackedVector3Array).duplicate(), spec)
	inner[Mesh.ARRAY_NORMAL] = tells[0]
	inner[Mesh.ARRAY_COLOR] = tells[1]
	inner[Mesh.ARRAY_TEX_UV] = tells[2]
	inner[Mesh.ARRAY_TEX_UV2] = _none(shade[0].size())
	var pokes := -9.0
	for t in range(0, shade[1].size(), 3):   # (it must stay inside)
		pokes = maxf(pokes, f.at(((shade[0][shade[1][t]] as Vector3) + shade[0][shade[1][t + 1]] + shade[0][shade[1][t + 2]]) / 3.0))
	var past := []   # (and how far the skin reaches past what one bumps into)
	var hulls := puffs.map(func(u: Array) -> Array: return _planes(CloudHouses._puff_solid(u[0], u[1], u[2]).points))
	for p: Vector3 in vs:
		var least := 9.0
		for h: Array in hulls:
			var d := -9.0
			for pl: Plane in h:
				d = maxf(d, pl.distance_to(p))
			least = minf(least, d)
		past.append(least)
	past.sort()
	lock.lock()
	done[kind] = {"arrays": arrays, "lods": lods, "shadow": inner, "fluff": _fluff(kind, vs, known, under, gate, puffs)}
	lock.unlock()
	print("%s: past the solid: half %.3f, 99%% %.3f, most %.3f; the inner shape %.3f from the skin" % [kind, past[past.size() / 2], past[past.size() * 99 / 100], past[past.size() - 1], -pokes])
	print("%s: %d billows, %d raw -> %d triangles (%d corners), far %s, shadow %d, %s, %.1f s" % [kind, some, raw[1].size() / 3, ids.size() / 3, vs.size(), str(lods.values().map(func(x): return x.size() / 3)),
			shade[1].size() / 3, _agree(f, puffs, under, gate >= 0), (Time.get_ticks_msec() - t0) / 1000.0])


# The billows run on under the rim (Dec 29): seen from below the sides stopped at an edge there and a bare dish began. They get smaller, flatter and
# rarer toward the middle, till none are left, and are melted in more softly than those of the sides, which stay as they are.
func _underside(f: Field, half: Vector2, sc: float, seed_: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ + 1000
	var got := []
	var out := []
	for i in 14000:
		var a := rng.randf() * TAU
		var way := sqrt(rng.randf_range(0.01, 1.21))            # (1: under the rim)
		var by := smoothstep(0.08, 0.90, way)
		var r := lerpf(1.05, 0.30, pow(i / 14000.0, 0.45)) * rng.randf_range(0.88, 1.12) * sc
		if rng.randf() > lerpf(0.25, 1.0, by):
			continue
		var p := Vector3(cos(a) * half.x * way, -1.6, sin(a) * half.y * way)
		var ok := false
		for s in 60:
			var d := f.at(p)
			if d < 0.004:
				ok = true
				break
			p.y += d * 0.9
			if p.y > 0.5:
				break
		if not ok:
			continue
		var n := f.out(p, r * 0.5)
		if n.y > -0.30 or got.any(func(g: Array) -> bool: return p.distance_to(g[0]) < 0.66 * (r + float(g[1]))):
			continue
		got.append([p, r])
		var up := minf(0.50 * r, 0.26) * lerpf(0.10, 1.0, by) * rng.randf_range(0.75, 1.15)
		out.append([p + n * (up - r), r, 0.22 * r])
	print("under the rim: %d" % out.size())
	return out


static func _none(n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(n)
	return out


# The soft fringe: puffs of vapor, each a square that turns to whoever looks (cloud_house_skin.gd FLUFF), its middle a little inside the skin, so
# only its rim shows past the skin's outline. All over the flanks and shoulders, none on the deck. VERTEX the middle (four times), NORMAL the
# skin's, COLOR as the skin's, UV which corner, UV2 [half its size, a number of its own].
func _fluff(kind: String, vs: PackedVector3Array, known: Array, under: Callable, gate := -1, puffs := []) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + kind.length() + maxi(gate, 0) * 7
	var by := float(GATE_SPEC["sc"]) / float(SPEC["sc"]) if gate >= 0 else 1.0
	var low := 0.06 if gate >= 0 else -0.25
	var got := []
	var large := 0
	var where := range(vs.size())
	if gate < 0:   # (the houses: only where one could go at all, else most tries are spent on what hangs under the rim)
		where = where.filter(func(j: int) -> bool: return vs[j].y >= low and (known[0][j] as Vector3).y >= -0.85 and (known[0][j] as Vector3).y <= 0.86)
	for i in 15000:
		if i == 9000:
			large = got.size()
		var j: int = where[rng.randi() % where.size()]
		var p := vs[j]
		var n: Vector3 = known[0][j]
		var s := lerpf(0.62, 0.30, pow(minf(i / 9000.0, 1.0), 0.5)) * rng.randf_range(0.85, 1.15) * by
		if gate >= 0:   # (no wider than what it is round, and lower still where it lies on the ground)
			var round_it: Array = puffs.reduce(func(a: Array, b: Array) -> Array: return b if p.distance_to(b[0]) - (b[1] as Vector3).x < p.distance_to(a[0]) - (a[1] as Vector3).x else a)
			s = minf(s, 0.6 * (round_it[1] as Vector3).y) * lerpf(0.6, 1.0, smoothstep(0.0, 0.35, p.y))
			if absf(p.x) - s < 1.75:   # (none over the way through and the leaves that stand open)
				continue
		if i >= 9000:   # (then small ones over them, on the flanks: one puff's edge in front of the next)
			if got.size() >= (int(GATE_VAPOR[gate]) if gate >= 0 else large + 170):
				break
			s *= 0.85
			if n.y > 0.7:
				continue
		if n.y > 0.86 or n.y < -0.85 or p.y < low or under.call(p):
			continue
		var free := true
		for g: Array in (got.slice(large) if i >= 9000 else got):
			if p.distance_to(g[0]) < 0.56 * (s + float(g[2])):
				free = false
				break
		if free:
			got.append([p, n, s, known[1][j], rng.randf()])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var ns := PackedVector3Array()
	var cs := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ids := PackedInt32Array()
	for g: Array in got:
		var s: float = g[2]
		var at := v.size()
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append((g[0] as Vector3) - (g[1] as Vector3) * s * 0.40)
			ns.append(g[1])
			cs.append(g[3])
			uv.append(c)
			uv2.append(Vector2(s, g[4]))
		ids.append_array([at, at + 1, at + 2, at, at + 2, at + 3])
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ids
	print("%s: %d puffs of vapor" % [kind, got.size()])
	return arr


# How far the skin is over what one stands on, wherever that is level enough to stand
func _agree(f: Field, puffs: Array, under: Callable, gate := false) -> String:
	var hulls := []
	for p: Array in puffs:
		hulls.append(_planes(CloudHouses._puff_solid(p[0], p[1], p[2]).points))
	var g := 0.12
	var off := []
	var nx := int(f.nx * f.h / g)
	var nz := int(f.nz * f.h / g)
	var tops := PackedFloat32Array()
	for iz in nz:
		for ix in nx:
			var x := f.o.x + ix * g
			var z := f.o.z + iz * g
			var y := -9.0
			for h: Array in hulls:
				var up := 9.0
				var low := -9.0
				for p: Plane in h:
					var free := p.d - p.normal.x * x - p.normal.z * z
					if p.normal.y > 0.001:
						up = minf(up, free / p.normal.y)
					elif p.normal.y < -0.001:
						low = maxf(low, free / p.normal.y)
					elif free < 0.0:
						up = -9.0
				if up > low:
					y = maxf(y, up)
			tops.append(y)
	for iz in range(1, nz - 1):
		for ix in range(1, nx - 1):
			var i := iz * nx + ix
			var x := f.o.x + ix * g
			var z := f.o.z + iz * g
			if tops[i] < 0.3 or under.call(Vector3(x, tops[i] if gate else 1.2, z)) or Vector2(tops[i + 1] - tops[i - 1], tops[i + nx] - tops[i - nx]).length() / (2.0 * g) > 1.0:
				continue
			var q := Vector3(x, tops[i] + 0.6, z)
			for s in 80:
				var d := f.at(q)
				if d < 0.002:
					break
				q.y -= d * 0.8
			off.append(q.y - tops[i])
	off.sort()
	var n := off.size()
	return "skin over solid where one stands: 1%% %.3f, half %.3f, 99%% %.3f, most %.3f" % [off[n / 100], off[n / 2], off[n * 99 / 100], off[n - 1]]


func _planes(pts: PackedVector3Array) -> Array:
	var mid := Vector3.ZERO
	for p in pts:
		mid += p
	mid /= pts.size()
	var out := []
	var at := func(i: int, j: int) -> Vector3:
		return pts[0] if i == 0 else (pts[pts.size() - 1] if i == 6 else pts[1 + (i - 1) * 12 + j % 12])
	for i in 6:
		for j in 12:
			var a: Vector3 = at.call(i, j)
			var b: Vector3 = at.call(i, j + 1)
			var c: Vector3 = at.call(i + 1, j)
			var d: Vector3 = at.call(i + 1, j + 1)
			var n := (d - a).cross(c - b) if i > 0 and i < 5 else ((c - a).cross(d - a) if i == 0 else (b - a).cross(c - a))
			n = n.normalized()
			var m := (a + b + c + d) / 4.0
			if n.dot(m - mid) < 0.0:
				n = -n
			var far := -99.0
			for p in pts:
				far = maxf(far, n.dot(p))
			out.append(Plane(n, far))
	return out


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var jobs: Array = (CloudHouses.FOOT.keys() + range(Gates.LOOKS.size()).map(func(l: int) -> String: return "pearly_gates_%d" % l)).filter(func(k: String) -> bool: return not args.has("only") or k in str(args["only"]).split(","))
	for l in Gates.LOOKS.size():   # (the gates' piers, curbs and posts, a finger's breadth inside their faces; not the thin things)
		var boxes := []
		for s: Array in (Gates._data(l)["shapes"] if ("pearly_gates_%d" % l) in jobs else []):
			if s[0] is BoxShape3D and (s[0].size as Vector3)[(s[0].size as Vector3).min_axis_index()] > 0.28:
				var b: AABB = (s[1] as Transform3D) * AABB(-s[0].size * 0.5, s[0].size)
				boxes.append(b.grow(-0.02))
		marble.append(boxes)
	var g := WorkerThreadPool.add_group_task(func(i: int): _foot(jobs[i]), jobs.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(g)
	if args.has("dry"):
		quit()
		return
	var pack: Resource = load(CloudHouses.FOOT_FILE) if FileAccess.file_exists(CloudHouses.FOOT_FILE) else Resource.new()
	for kind: String in jobs:
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, done[kind]["arrays"], [], done[kind]["lods"])
		var shadow := ArrayMesh.new()
		shadow.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, done[kind]["shadow"])
		pack.set_meta(kind, mesh)
		pack.set_meta(kind + "__shadow", shadow)
		var fluff := ArrayMesh.new()
		fluff.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, done[kind]["fluff"])
		pack.set_meta(kind + "__fluff", fluff)
	var err := ResourceSaver.save(pack, CloudHouses.FOOT_FILE, ResourceSaver.FLAG_COMPRESS)
	print("saved %s: %s, %d KB" % [CloudHouses.FOOT_FILE, error_string(err), FileAccess.get_file_as_bytes(CloudHouses.FOOT_FILE).size() / 1024])
	quit()
