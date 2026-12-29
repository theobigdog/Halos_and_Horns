# Sculpts the clouds of scripts/cumulus.gd and writes assets/cumulus.res: their meshes, shadow shapes and solids, and the
# small tiling 3-D picture of billows their shader reads. Needed again only when a shape here changes (about a minute, headless):
#   godot --headless --path . -s res://tools/cumulus_bake.gd [-- --only=cumulus_bank_0 --dump --dry]
# A cloud is a few big round heaps (LOBES, by hand), melted into one body; billows are packed over its skin, smaller ones over
# those, crisp up top and soft low down; its foot is cut flat. The body is a distance field on a grid, skinned once and thinned out
# to its triangle budget. Each corner keeps how open it is, how deep in a fold, how thin and how round (its color) and which
# way it sees most sky (its UV), and how far its outline may be frayed there (UV2).
# Then it checks that the solids lie where the skin is wherever somebody could stand, and that there is no pit to get stuck in.
extends SceneTree

const Cumulus = preload("res://scripts/cumulus.gd")

# sc: how big its billows are; step: the grid; tris: the budget; fine: how big its small billows are; soft: how
# far round a corner its normal looks; tall: how far billows stand out. lobes: [middle, half sizes], each one also a solid.
const KINDS := {
	"cumulus_bank": {"sc": 1.0, "step": 0.06, "tris": 6700, "planes": 46, "fine": [0.33, 0.17], "soft": 0.055, "tall": 0.72},
	"cumulus_tower": {"sc": 1.35, "step": 0.08, "tris": 8700, "planes": 46, "fine": [0.31, 0.16], "soft": 0.070, "tall": 0.60},
	"cumulus_puff": {"sc": 0.46, "step": 0.03, "tris": 1940, "planes": 36, "fine": [0.42, 0.26], "soft": 0.042, "tall": 0.72},
}
const SCULPTS := {
	"cumulus_bank": [
		{"seed": 11, "lobes": [
			[Vector3(-2.75, 0.30, 0.10), Vector3(1.15, 1.10, 1.30)], [Vector3(-1.45, 0.45, -0.12), Vector3(1.35, 1.62, 1.62)],
			[Vector3(0.20, 0.50, 0.08), Vector3(1.50, 1.90, 1.75)], [Vector3(1.75, 0.40, -0.10), Vector3(1.35, 1.40, 1.55)],
			[Vector3(2.95, 0.25, 0.12), Vector3(1.00, 0.92, 1.18)]]},
		{"seed": 29, "lobes": [
			[Vector3(-2.65, 0.35, -0.05), Vector3(1.30, 1.45, 1.45)], [Vector3(-1.25, 0.50, 0.10), Vector3(1.45, 1.90, 1.75)],
			[Vector3(0.35, 0.40, -0.10), Vector3(1.35, 1.35, 1.60)], [Vector3(1.75, 0.42, 0.05), Vector3(1.35, 1.58, 1.62)],
			[Vector3(2.95, 0.25, -0.05), Vector3(1.00, 0.95, 1.20)]]},
		{"seed": 47, "lobes": [
			[Vector3(-2.90, 0.25, 0.05), Vector3(1.05, 0.90, 1.20)], [Vector3(-1.70, 0.40, -0.08), Vector3(1.30, 1.35, 1.55)],
			[Vector3(-0.30, 0.42, 0.10), Vector3(1.40, 1.55, 1.70)], [Vector3(1.30, 0.50, -0.05), Vector3(1.50, 1.90, 1.75)],
			[Vector3(2.80, 0.30, 0.10), Vector3(1.15, 1.20, 1.35)]]},
	],
	"cumulus_tower": [
		{"seed": 63, "lobes": [
			[Vector3(-1.50, 1.05, 0.20), Vector3(1.20, 1.70, 1.50)], [Vector3(1.70, 0.50, -0.10), Vector3(1.05, 1.10, 1.45)],
			[Vector3(0.10, 1.65, 0.00), Vector3(1.65, 1.95, 1.75)], [Vector3(0.95, 2.95, 0.10), Vector3(1.05, 1.15, 1.20)],
			[Vector3(-0.35, 3.95, -0.05), Vector3(1.20, 1.40, 1.25)]]},
		{"seed": 82, "lobes": [
			[Vector3(-1.75, 0.50, -0.05), Vector3(1.00, 1.00, 1.40)], [Vector3(1.50, 0.85, 0.15), Vector3(1.20, 1.50, 1.50)],
			[Vector3(-0.10, 1.75, 0.00), Vector3(1.70, 2.10, 1.85)], [Vector3(-0.90, 3.20, 0.10), Vector3(1.10, 1.20, 1.30)],
			[Vector3(0.45, 3.95, -0.05), Vector3(1.20, 1.45, 1.25)]]},
	],
	"cumulus_puff": [
		{"seed": 101, "lobes": [
			[Vector3(-0.55, 0.18, 0.02), Vector3(0.58, 0.66, 0.76)], [Vector3(0.15, 0.24, -0.02), Vector3(0.68, 0.88, 0.88)],
			[Vector3(0.72, 0.14, 0.04), Vector3(0.46, 0.50, 0.62)]]},
		{"seed": 117, "lobes": [
			[Vector3(-0.70, 0.14, 0.03), Vector3(0.48, 0.54, 0.64)], [Vector3(-0.12, 0.22, 0.02), Vector3(0.62, 0.80, 0.86)],
			[Vector3(0.50, 0.22, -0.03), Vector3(0.64, 0.88, 0.82)]]},
		{"seed": 139, "lobes": [
			[Vector3(-0.42, 0.24, -0.02), Vector3(0.70, 0.90, 0.86)], [Vector3(0.42, 0.18, 0.04), Vector3(0.62, 0.66, 0.78)],
			[Vector3(0.80, 0.12, 0.00), Vector3(0.38, 0.42, 0.54)]]},
	],
}

const TILE_N := 48   # the billow picture is 48 x 48 x 48

var args := {}
var done := {}
var lock := Mutex.new()


# ---------------------------------------------------------------- the distance field on its grid
class Field:
	extends RefCounted
	var o: Vector3
	var h: float
	var nx: int
	var ny: int
	var nz: int
	var d := PackedFloat32Array()

	func _init(lo: Vector3, hi: Vector3, step: float) -> void:
		o = lo
		h = step
		nx = int(ceil((hi.x - lo.x) / h)) + 1
		ny = int(ceil((hi.y - lo.y) / h)) + 1
		nz = int(ceil((hi.z - lo.z) / h)) + 1
		d.resize(nx * ny * nz)
		d.fill(1000.0)

	# Melts an ellipsoid in (k: over how many metres it melts). everywhere: over the whole grid, else just round itself.
	func add(c: Vector3, r: Vector3, k: float, everywhere := false) -> void:
		var pad := k + h * 2.0
		var a := ((c - r - Vector3.ONE * pad - o) / h).floor()
		var b := ((c + r + Vector3.ONE * pad - o) / h).ceil()
		var x0 := 0 if everywhere else maxi(int(a.x), 0)
		var y0 := 0 if everywhere else maxi(int(a.y), 0)
		var z0 := 0 if everywhere else maxi(int(a.z), 0)
		var x1 := nx - 1 if everywhere else mini(int(b.x), nx - 1)
		var y1 := ny - 1 if everywhere else mini(int(b.y), ny - 1)
		var z1 := nz - 1 if everywhere else mini(int(b.z), nz - 1)
		var ball := absf(r.x - r.y) < 0.0001 and absf(r.x - r.z) < 0.0001
		for z in range(z0, z1 + 1):
			for y in range(y0, y1 + 1):
				var i := (z * ny + y) * nx + x0
				var q := Vector3(o.x + x0 * h, o.y + y * h, o.z + z * h) - c
				for x in range(x0, x1 + 1):
					var e: float
					if ball:
						e = q.length() - r.x
					else:
						var u := q / r
						var k0 := u.length()
						e = k0 * (k0 - 1.0) / maxf((u / r).length(), 0.0001) if k0 > 0.001 else -r.x
					var cur := d[i]
					var t := maxf(k - absf(cur - e), 0.0) / k
					d[i] = minf(cur, e) - t * t * k * 0.25
					q.x += h
					i += 1

	# The foot: everything below y `at` goes, with a round edge.
	func cut_foot(k: float, at := 0.0) -> void:
		for z in nz:
			for y in ny:
				var i := (z * ny + y) * nx
				var e := at - (o.y + y * h)
				for x in nx:
					var cur := d[i]
					var t := maxf(k - absf(cur - e), 0.0) / k
					d[i] = maxf(cur, e) + t * t * k * 0.25
					i += 1

	func at(p: Vector3) -> float:
		var g := (p - o) / h
		var x := clampf(g.x, 0.0, nx - 1.001)
		var y := clampf(g.y, 0.0, ny - 1.001)
		var z := clampf(g.z, 0.0, nz - 1.001)
		var ix := int(x)
		var iy := int(y)
		var iz := int(z)
		var fx := x - ix
		var fy := y - iy
		var i := (iz * ny + iy) * nx + ix
		var j := i + nx * ny
		var a := lerpf(lerpf(d[i], d[i + 1], fx), lerpf(d[i + nx], d[i + nx + 1], fx), fy)
		var b := lerpf(lerpf(d[j], d[j + 1], fx), lerpf(d[j + nx], d[j + nx + 1], fx), fy)
		return lerpf(a, b, z - iz) + absf(g.x - x) * h + absf(g.y - y) * h + absf(g.z - z) * h

	func out(p: Vector3, e: float) -> Vector3:
		return Vector3(at(p + Vector3(e, 0, 0)) - at(p - Vector3(e, 0, 0)), at(p + Vector3(0, e, 0)) - at(p - Vector3(0, e, 0)),
				at(p + Vector3(0, 0, e)) - at(p - Vector3(0, 0, e))).normalized()

	# The skin where the field is `iso`, as [corners, triangles] (surface nets; `skip` takes every second grid line and so on).
	func skin(iso := 0.0, skip := 1) -> Array:
		var vs := PackedVector3Array()
		var ids := PackedInt32Array()
		var mx := (nx - 1) / skip
		var my := (ny - 1) / skip
		var mz := (nz - 1) / skip
		var cell := PackedInt32Array()
		cell.resize(mx * my * mz)
		cell.fill(-1)
		var sx := skip
		var sy := nx * skip
		var sz := nx * ny * skip
		for z in mz:
			for y in my:
				for x in mx:
					var i := ((z * ny + y) * nx + x) * skip
					var v000 := d[i] - iso
					var v100 := d[i + sx] - iso
					var v010 := d[i + sy] - iso
					var v110 := d[i + sx + sy] - iso
					var v001 := d[i + sz] - iso
					var v101 := d[i + sx + sz] - iso
					var v011 := d[i + sy + sz] - iso
					var v111 := d[i + sx + sy + sz] - iso
					var low := minf(minf(minf(v000, v100), minf(v010, v110)), minf(minf(v001, v101), minf(v011, v111)))
					if low >= 0.0:
						continue
					var top := maxf(maxf(maxf(v000, v100), maxf(v010, v110)), maxf(maxf(v001, v101), maxf(v011, v111)))
					if top < 0.0:
						continue
					var s := Vector3.ZERO
					var n := 0
					var c := [v000, v100, v010, v110, v001, v101, v011, v111]
					for e: Array in EDGES:
						var va: float = c[e[0]]
						var vb: float = c[e[1]]
						if (va < 0.0) != (vb < 0.0):
							s += (e[2] as Vector3).lerp(e[3], va / (va - vb))
							n += 1
					cell[(z * my + y) * mx + x] = vs.size()
					vs.append(o + (Vector3(x, y, z) + s / n) * h * skip)
		for z in range(1, mz):
			for y in range(1, my):
				for x in range(1, mx):
					var i := ((z * ny + y) * nx + x) * skip
					var here := d[i] - iso < 0.0
					var k := (z * my + y) * mx + x
					if here != (d[i + sx] - iso < 0.0):
						_quad(ids, cell[k - mx * my - mx], cell[k - mx * my], cell[k], cell[k - mx], here)
					if here != (d[i + sy] - iso < 0.0):
						_quad(ids, cell[k - mx * my - 1], cell[k - 1], cell[k], cell[k - mx * my], here)
					if here != (d[i + sz] - iso < 0.0):
						_quad(ids, cell[k - mx - 1], cell[k - mx], cell[k], cell[k - 1], here)
		return [vs, ids]

	func _quad(ids: PackedInt32Array, a: int, b: int, c: int, e: int, outward: bool) -> void:
		if a < 0 or b < 0 or c < 0 or e < 0:
			return
		if outward:   # (clockwise seen from outside)
			ids.append_array([a, c, b, a, e, c])
		else:
			ids.append_array([a, b, c, a, c, e])

	const EDGES := [
		[0, 1, Vector3(0, 0, 0), Vector3(1, 0, 0)], [2, 3, Vector3(0, 1, 0), Vector3(1, 1, 0)], [4, 5, Vector3(0, 0, 1), Vector3(1, 0, 1)], [6, 7, Vector3(0, 1, 1), Vector3(1, 1, 1)],
		[0, 2, Vector3(0, 0, 0), Vector3(0, 1, 0)], [1, 3, Vector3(1, 0, 0), Vector3(1, 1, 0)], [4, 6, Vector3(0, 0, 1), Vector3(0, 1, 1)], [5, 7, Vector3(1, 0, 1), Vector3(1, 1, 1)],
		[0, 4, Vector3(0, 0, 0), Vector3(0, 0, 1)], [1, 5, Vector3(1, 0, 0), Vector3(1, 0, 1)], [2, 6, Vector3(0, 1, 0), Vector3(0, 1, 1)], [3, 7, Vector3(1, 1, 0), Vector3(1, 1, 1)]]


# ---------------------------------------------------------------- one cloud
func _smooth(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


# Slow swells over the skin, -1..1: where the small billows crowd and where a big one stays smooth
func _swell(p: Vector3, s: float, sc: float) -> float:
	var q := p / sc
	return (sin(q.x * 1.9 + s) + sin(q.y * 2.3 + q.x * 0.8 + s * 1.7) + sin(q.z * 2.1 - q.y * 1.1 + s * 2.9)) / 3.0


# Packs billows over the skin: big ones first, smaller ones into the room that is left. Returns [middle, radius, melt].
# care (cloud_foot_bake.gd's; none: as the clouds of Cloud Nine have it): "flat" the most one may stand out where somebody could stand, "flank"
# the most elsewhere, "low" how far down they go (metres).
func _billows(f: Field, lobes: Array, rng: RandomNumberGenerator, big: float, small: float, tries: int, tight: float, tall: float, sc: float, fine: bool, care := {}) -> Array:
	var got := []    # [spot, radius]
	var out := []
	for i in tries:
		var l: Array = lobes[rng.randi() % lobes.size()]
		var a := rng.randf() * TAU
		var y := rng.randf_range(-0.25, 1.0)
		var dir := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var p: Vector3 = l[0] + dir * (l[1] as Vector3) * 1.9
		var r := lerpf(big, small, pow(float(i) / tries, 0.55)) * rng.randf_range(0.88, 1.12)
		var u := rng.randf()
		if f.at(p) < 0.0:
			continue
		var back := -((dir * (l[1] as Vector3)).normalized())
		var ok := false
		for s in 40:
			var dd := f.at(p)
			if dd < 0.004:
				ok = true
				break
			p += back * dd * 0.9
		if not ok:
			continue
		var n := f.out(p, r * 0.5)
		var foot := p.y / sc
		if p.y < float(care["low"]) or n.y < -0.7 if not care.is_empty() else foot < (0.45 if fine else 0.22) or n.y < -0.35:
			continue
		if fine:
			# (they crowd on the crowns and shoulders, and leave the flanks and the hollows between smoother)
			var want := 0.20 + 0.55 * _smooth(-0.35, 0.45, _swell(p, float(rng.seed % 97), sc)) + 0.35 * _smooth(0.1, 0.8, n.y)
			if u > want:
				continue
		var free := true
		for g: Array in got:
			if p.distance_to(g[0]) < tight * (r + float(g[1])):
				free = false
				break
		if not free:
			continue
		got.append([p, r])
		var flat := _smooth(0.48, 0.78, n.y)   # (where somebody could stand they stay low, so feet and solids agree)
		var up := lerpf(tall * r, minf(tall * 0.62 * r, float(care.get("flat", 0.06 if fine else 0.13))), flat) * rng.randf_range(0.8, 1.15)
		up *= lerpf(0.55, 1.0, _smooth(0.2, 1.0, foot))
		var melt := lerpf(0.34, 0.08, _smooth(0.25, 1.1, foot)) * r
		if not care.is_empty():
			up = minf(tall * r, lerpf(float(care["flank"]), float(care["flat"]), flat)) * rng.randf_range(0.7, 1.2)
			melt = 0.10 * r
		out.append([p + n * (up - r), r, melt])
	return out


# What each corner of the skin `vs` knows (and each is moved onto the skin): which way it looks, [how open, how deep in a fold, how thin, how
# round], which way it sees most sky, how far its outline may be frayed. spec: "sc", "step", "soft" as in KINDS.
func _corners(f: Field, vs: PackedVector3Array, spec: Dictionary) -> Array:
	var sc: float = spec["sc"]
	var step: float = spec["step"]
	var ns := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var frays := PackedVector2Array()
	var dirs := []
	for i in 56:
		var y := 1.0 - (i + 0.5) / 56.0 * 2.0
		dirs.append(Vector3(cos(i * 2.39996) * sqrt(1.0 - y * y), y, sin(i * 2.39996) * sqrt(1.0 - y * y)))
	for i in vs.size():
		var p := vs[i]
		for k in 2:
			p -= f.out(p, step * 0.6) * f.at(p)
		vs[i] = p
		var n := f.out(p, spec["soft"])
		ns.append(n)
		var open := 0.0
		var total := 0.0
		var bent := Vector3.ZERO
		for dir: Vector3 in dirs:
			var w := dir.dot(n)
			if w <= 0.05:
				continue
			var t := 0.05 * sc
			var seen := 1.0
			var far := 1.9 * sc
			var q := p + n * 0.03 * sc
			for k in 14:
				var dd := f.at(q + dir * t)
				if dd < 0.008 * sc:
					seen = 0.55 * smoothstep(0.0, far, t)
					break
				t += maxf(dd, 0.05 * sc)
				if t > far:
					break
			if dir.y < 0.0:   # (the ground, which is bright itself)
				seen *= lerpf(1.0, 0.45, _smooth(0.0, 0.5, -dir.y) * (1.0 - _smooth(0.0, 1.6, p.y / sc)))
			open += w * seen
			total += w
			bent += dir * w * seen
		open /= total
		bent = (bent.normalized() + n * 0.25).normalized()
		var fold := 1.0 - clampf((f.at(p + n * 0.10 * sc) / (0.10 * sc) * 0.45 + f.at(p + n * 0.26 * sc) / (0.26 * sc) * 0.55), 0.0, 1.0)
		var thin := 1.0 - clampf(-f.at(p - n * 0.42 * sc) / (0.42 * sc), 0.0, 1.0)
		var e := 0.10 * sc
		var lap := (f.at(p + Vector3(e, 0, 0)) + f.at(p - Vector3(e, 0, 0)) + f.at(p + Vector3(0, e, 0)) + f.at(p - Vector3(0, e, 0)) + f.at(p + Vector3(0, 0, e)) + f.at(p - Vector3(0, 0, e)) - 6.0 * f.at(p)) / (e * e)
		cols.append(Color(open, clampf(fold * 1.6, 0.0, 1.0), thin, clampf(lap * 0.5 * sc / 8.0, 0.0, 1.0)))   # (a: one over how round it is, eighths, at a bank's size)
		uvs.append(_oct(bent))
		frays.append(Vector2(_fray(f, p, n, sc), 0.0))
	return [ns, cols, uvs, frays, vs]


func _sculpt(name: String, kind: String, s: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	var spec: Dictionary = KINDS[kind]
	var sc: float = spec["sc"]
	var step: float = spec["step"]
	var lobes: Array = s["lobes"]
	var rng := RandomNumberGenerator.new()
	rng.seed = s["seed"]
	var lo := Vector3.ONE * 99.0
	var hi := -lo
	for l: Array in lobes:
		lo = lo.min(l[0] - l[1])
		hi = hi.max(l[0] + l[1])
	lo.y = 0.0
	var f := Field.new(lo - Vector3.ONE * 0.8 * sc, hi + Vector3.ONE * 0.8 * sc, step)
	for l: Array in lobes:
		f.add(l[0], l[1], 0.22 * sc, true)
	var some := 0
	for pass_: Array in [[0.74, 0.36, 1600, 0.58, spec["tall"], false], [spec["fine"][0], spec["fine"][1], 6000, 0.56, 0.62, true]]:
		var bs := _billows(f, lobes, rng, pass_[0] * sc, pass_[1] * sc, pass_[2], pass_[3], pass_[4], sc, pass_[5])
		for b: Array in bs:
			f.add(b[0], Vector3.ONE * float(b[1]), b[2])
		some += bs.size()
	f.cut_foot(0.24 * sc)

	var raw := f.skin()
	var st := SurfaceTool.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = raw[0]
	arr[Mesh.ARRAY_INDEX] = raw[1]
	st.create_from_arrays(arr)
	var ids := st.generate_lod(1.0, int(spec["tris"]) * 3)
	var slim := _pack(raw[0], ids)
	var vs: PackedVector3Array = slim[0]
	ids = slim[1]

	var known := _corners(f, vs, spec)
	var ns: PackedVector3Array = known[0]
	var cols: PackedColorArray = known[1]
	var uvs: PackedVector2Array = known[2]
	var frays: PackedVector2Array = known[3]
	vs = known[4]

	# to its exact size, standing on y 0
	var a := AABB(vs[0], Vector3.ZERO)
	for v in vs:
		a = a.expand(v)
	var want: Vector3 = Cumulus.SIZES[kind]
	var k := want / a.size
	var mid := Vector3(a.get_center().x, a.position.y, a.get_center().z)
	for i in vs.size():
		vs[i] = (vs[i] - mid) * k
		ns[i] = (ns[i] / k).normalized()

	# from far off: fewer triangles
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vs
	arrays[Mesh.ARRAY_NORMAL] = ns
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = frays
	arrays[Mesh.ARRAY_INDEX] = ids
	st = SurfaceTool.new()
	st.create_from_arrays(arrays)
	var lods := {}
	for l: Array in [[0.38, 0.030], [0.13, 0.085]]:
		lods[l[1] * sc] = st.generate_lod(1.0, int(ids.size() / 3 * l[0]) * 3)

	# its shadow: a plain shape a hand's breadth inside, so it never shades its own skin in patches
	var sh := f.skin(-0.11 * sc, 2)
	arr[Mesh.ARRAY_VERTEX] = sh[0]
	arr[Mesh.ARRAY_INDEX] = sh[1]
	st = SurfaceTool.new()
	st.create_from_arrays(arr)
	var thin_sh := _pack(sh[0], st.generate_lod(1.0, 420 * 3))
	var svs: PackedVector3Array = thin_sh[0]
	for i in svs.size():
		svs[i] = (svs[i] - mid) * k
	thin_sh[0] = svs

	# its solids: a round heap each, cut by planes that touch the skin's crowns less a finger's breadth
	var own := []
	for l in lobes:
		own.append([])
	for v in vs:
		var p := v / k + mid
		var best := 0
		var bd := 1e9
		for j in lobes.size():
			var r: Vector3 = lobes[j][1]
			var dd := ((p - (lobes[j][0] as Vector3)) / r).length()
			dd = (dd - 1.0) * minf(r.x, minf(r.y, r.z))
			if dd < bd:
				bd = dd
				best = j
		own[best].append(v)
	var hulls := []
	var cuts := []
	for j in lobes.size():
		var c: Vector3 = (lobes[j][0] - mid) * k
		var r: Vector3 = (lobes[j][1] as Vector3) * k
		var planes: Array[Plane] = []
		var n_dirs: int = spec["planes"]
		for i in n_dirs:
			var y := 1.0 - (i + 0.5) / n_dirs * 1.45
			var ang := i * 2.39996
			var dir := Vector3(cos(ang) * sqrt(1.0 - y * y), y, sin(ang) * sqrt(1.0 - y * y))
			var far: Array = []
			for v: Vector3 in own[j]:
				far.append(dir.dot(v - c))
			far.sort()
			var bare := (dir * r).length()   # (how far the bare heap reaches that way)
			var reach := bare
			if far.size() > 20:
				reach = clampf(far[int((far.size() - 1) * (0.98 if y > 0.5 else 0.993))], bare * 0.98, bare + 0.5 * sc)
			planes.append(Plane(dir, dir.dot(c) + reach - 0.02 * sc))
		planes.append(Plane(Vector3.DOWN, 0.0))
		cuts.append(planes)
	var skin_y := _heights(f, mid, k, want, sc)
	for turn in 6:
		_fit(cuts, skin_y, want, sc)
	for planes: Array[Plane] in cuts:
		hulls.append(Geometry3D.compute_convex_mesh_points(planes))
	var told := _check(f, mid, k, want, cuts, skin_y, sc)

	lock.lock()
	done[name] = {"arrays": arrays, "lods": lods, "shadow": thin_sh, "solids": hulls}
	lock.unlock()
	print("%s: %d billows, %d raw -> %d triangles (%d corners), far %s, shadow %d, own size %s, solids %s points, %s, %.1f s" % [name, some, raw[1].size() / 3, ids.size() / 3, vs.size(),
			str(lods.values().map(func(x): return x.size() / 3)), thin_sh[1].size() / 3, str(a.size.snappedf(0.01)), str(hulls.map(func(x): return x.size())), told, (Time.get_ticks_msec() - t0) / 1000.0])
	if args.has("dump"):
		_dump(name, arrays)


func _grid(want: Vector3, sc: float) -> Array:
	var g := 0.05 * maxf(sc, 0.6)
	return [g, int(want.x / g), int(want.z / g)]


# How high the skin is over every spot of a grid, coming down from above
func _heights(f: Field, mid: Vector3, k: Vector3, want: Vector3, sc: float) -> PackedFloat32Array:
	var gr := _grid(want, sc)
	var out := PackedFloat32Array()
	for iz: int in gr[2]:
		for ix: int in gr[1]:
			var q := Vector3(-want.x * 0.5 + (ix + 0.5) * gr[0], want.y + 0.2, -want.z * 0.5 + (iz + 0.5) * gr[0]) / k + mid
			for s in 60:
				var dd := f.at(q)
				if dd < 0.003 or q.y < 0.0:
					break
				q.y -= dd * 0.9
			out.append((q.y - mid.y) * k.y)
	return out


# How high the solids are there, and which plane of which one it is (solid * 100 + plane; -1: none)
func _tops(cuts: Array, want: Vector3, sc: float) -> Array:
	var gr := _grid(want, sc)
	var top := PackedFloat32Array()
	var by := PackedInt32Array()
	for iz: int in gr[2]:
		for ix: int in gr[1]:
			var x: float = -want.x * 0.5 + (ix + 0.5) * gr[0]
			var z: float = -want.z * 0.5 + (iz + 0.5) * gr[0]
			var y := 0.0
			var who := -1
			for j in cuts.size():
				var hi := 99.0
				var lo := 0.0
				var w := -1
				var planes: Array = cuts[j]
				for n in planes.size():
					var p: Plane = planes[n]
					var free := p.d - p.normal.x * x - p.normal.z * z
					if p.normal.y > 0.001:
						if free / p.normal.y < hi:
							hi = free / p.normal.y
							w = n
					elif p.normal.y < -0.001:
						lo = maxf(lo, free / p.normal.y)
					elif free < 0.0:
						hi = -1.0
				if hi > lo and hi > y:
					y = hi
					who = j * 100 + w
			top.append(y)
			by.append(who)
	return [top, by]


# Moves every plane somebody could stand on to the middle of the skin over it
func _fit(cuts: Array, skin_y: PackedFloat32Array, want: Vector3, sc: float) -> void:
	var t := _tops(cuts, want, sc)
	var off := {}
	for i in skin_y.size():
		var who: int = t[1][i]
		if who >= 0 and (cuts[who / 100][who % 100] as Plane).normal.y > 0.66:
			if not off.has(who):
				off[who] = []
			off[who].append(t[0][i] - skin_y[i])
	for who: int in off:
		var l: Array = off[who]
		if l.size() < 6:
			continue
		l.sort()
		var p: Plane = cuts[who / 100][who % 100]
		p.d -= clampf((l[int(l.size() * 0.1)] + l[int(l.size() * 0.9)]) * 0.5, -0.12, 0.12) * p.normal.y * 0.7
		cuts[who / 100][who % 100] = p


# Where somebody could stand (the solid is level enough): how far the solids' top is from the skin's; how deep the deepest pit in
# the solids is; and how far into the cloud somebody could get.
func _check(f: Field, mid: Vector3, k: Vector3, want: Vector3, cuts: Array, skin_y: PackedFloat32Array, sc: float) -> String:
	var gr := _grid(want, sc)
	var g: float = gr[0]
	var nx: int = gr[1]
	var nz: int = gr[2]
	var top: PackedFloat32Array = _tops(cuts, want, sc)[0]
	var off := []
	var easy := []   # (...where it is no steeper than 30 degrees)
	for iz in range(1, nz - 1):
		for ix in range(1, nx - 1):
			var i := iz * nx + ix
			var steep := Vector2(top[i + 1] - top[i - 1], top[i + nx] - top[i - nx]).length() / (2.0 * g)
			if top[i] > 0.3 * sc and steep < 1.0:   # (45 degrees)
				off.append(top[i] - skin_y[i])
				if steep < 0.577:
					easy.append(absf(off.back()))
	off.sort()
	# the deepest anything could be in the cloud and not in a solid
	var deep := 0.0
	for z in range(0, f.nz, 2):
		for y in range(0, f.ny, 2):
			for x in range(0, f.nx, 2):
				var dd := -f.d[(z * f.ny + y) * f.nx + x]
				if dd > deep:
					var p := (f.o + Vector3(x, y, z) * f.h - mid) * k
					var held := p.y < 0.0
					for planes: Array in cuts:
						held = held or planes.all(func(c: Plane): return c.distance_to(p) <= 0.0)
					if not held:
						deep = dd
	# pits: fill it with water that runs off at the rim
	var fill := PackedFloat32Array()
	fill.resize(nx * nz)
	for i in fill.size():
		var x := i % nx
		var z := i / nx
		fill[i] = top[i] if x == 0 or z == 0 or x == nx - 1 or z == nz - 1 else 99.0
	for sweep in 60:
		var moved := false
		for n in nx * nz:
			var i := n if sweep % 2 == 0 else nx * nz - 1 - n
			var x := i % nx
			var z := i / nx
			if x == 0 or z == 0 or x == nx - 1 or z == nz - 1:
				continue
			var v := maxf(top[i], minf(minf(fill[i - 1], fill[i + 1]), minf(fill[i - nx], fill[i + nx])))
			if v < fill[i] - 0.0005:
				fill[i] = v
				moved = true
		if not moved:
			break
	var pit := 0.0
	for i in fill.size():
		pit = maxf(pit, fill[i] - top[i])
	var n := off.size()
	if n == 0:
		return "nowhere to stand"
	var within := off.filter(func(v): return absf(v) <= 0.08).size() * 100.0 / n
	return "solid minus skin where one stands: 2%% %.3f, half %.3f, 98%% %.3f, %.0f%% within 8 cm (%.0f%% where it is under 30 degrees); deepest pit %.2f; most skin over no solid %.2f" % [off[int(n * 0.02)], off[n / 2], off[int(n * 0.98)], within, easy.filter(func(v): return v <= 0.08).size() * 100.0 / maxi(easy.size(), 1), pit, deep]


# How deep its outline may be frayed at this spot, seen from any side, before one looks into the cloud and not past it (0..1: to 3 cm).
func _fray(f: Field, p: Vector3, n: Vector3, sc: float) -> float:
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := n.cross(u)
	var least := 1.0
	for i in 12:
		var way := u * cos(TAU * i / 12.0) + v * sin(TAU * i / 12.0)
		var got := 0.0
		for deep: float in [0.34, 0.67, 1.0]:
			var q := p - n * (deep * 0.030 + 0.006) * sc
			var out := false
			for s in 14:
				q += way * 0.045 * sc
				if f.at(q) > 0.004 * sc:
					out = true
					break
			if not out:
				break
			got = deep
		least = minf(least, got)
		if least <= 0.0:
			break
	return least


func _oct(n: Vector3) -> Vector2:
	var s := absf(n.x) + absf(n.y) + absf(n.z)
	var v := Vector2(n.x, n.z) / s
	if n.y < 0.0:
		v = Vector2((1.0 - absf(v.y)) * (1.0 if v.x >= 0.0 else -1.0), (1.0 - absf(v.x)) * (1.0 if v.y >= 0.0 else -1.0))
	return v * 0.5 + Vector2(0.5, 0.5)


# Only the corners still used
func _pack(vs: PackedVector3Array, ids: PackedInt32Array) -> Array:
	var to := {}
	var nv := PackedVector3Array()
	var ni := PackedInt32Array()
	for i in ids:
		if not to.has(i):
			to[i] = nv.size()
			nv.append(vs[i])
		ni.append(to[i])
	return [nv, ni]


# ---------------------------------------------------------------- the billow picture
# Round heaps with crisp creases, smaller ones on them; it tiles every way. RGB: which way it rises (0.5 = level), A: how high.
func _picture() -> Dictionary:
	var n := TILE_N
	var hs := PackedFloat32Array()
	hs.resize(n * n * n)
	var octaves := []
	for o: Array in [[4, 5501, 0.62], [9, 7703, 0.30]]:
		var rng := RandomNumberGenerator.new()
		rng.seed = o[1]
		var pts := []
		for i in int(pow(o[0], 3)):
			pts.append(Vector4(rng.randf_range(0.08, 0.92), rng.randf_range(0.08, 0.92), rng.randf_range(0.08, 0.92), rng.randf_range(0.75, 1.15)))
		octaves.append([o[0], pts, o[2]])
	for z in n:
		for y in n:
			for x in n:
				var h := 0.0
				for o: Array in octaves:
					var m: int = o[0]
					var p := Vector3(x + 0.5, y + 0.5, z + 0.5) / n * m
					var c := Vector3i(p.floor())
					var best := 0.0
					for dz in range(-1, 2):
						for dy in range(-1, 2):
							for dx in range(-1, 2):
								var g := c + Vector3i(dx, dy, dz)
								var w: Vector4 = o[1][(posmod(g.z, m) * m + posmod(g.y, m)) * m + posmod(g.x, m)]
								var e := 1.0 - (Vector3(g) + Vector3(w.x, w.y, w.z) - p).length_squared() / (1.35 * w.w * w.w)
								var t := maxf(0.10 - absf(best - e), 0.0) / 0.10
								best = maxf(best, e) + t * t * 0.025
					h += best * float(o[2])
				hs[(z * n + y) * n + x] = h
	var top := 0.0
	for v in hs:
		top = maxf(top, v)
	var cols := PackedColorArray()
	cols.resize(n * n * n)
	for z in n:
		for y in n:
			for x in n:
				var g := Vector3(hs[(z * n + y) * n + (x + 1) % n] - hs[(z * n + y) * n + posmod(x - 1, n)],
						hs[(z * n + (y + 1) % n) * n + x] - hs[(z * n + posmod(y - 1, n)) * n + x],
						hs[(((z + 1) % n) * n + y) * n + x] - hs[(posmod(z - 1, n) * n + y) * n + x]) * n * 0.5   # (rise over one tile)
				g = (g / 14.0).limit_length(1.0) * 0.5 + Vector3.ONE * 0.5
				cols[(z * n + y) * n + x] = Color(g.x, g.y, g.z, hs[(z * n + y) * n + x] / top)
	var bytes := PackedByteArray()
	var ln := n
	while true:
		for c in cols:
			bytes.append_array([roundi(clampf(c.r, 0.0, 1.0) * 255.0), roundi(clampf(c.g, 0.0, 1.0) * 255.0), roundi(clampf(c.b, 0.0, 1.0) * 255.0), roundi(clampf(c.a, 0.0, 1.0) * 255.0)])
		if ln == 1:
			break
		var m := ln / 2
		var next := PackedColorArray()
		for z in m:
			for y in m:
				for x in m:
					var s := Color(0, 0, 0, 0)
					for q in 8:
						s += cols[((z * 2 + (q >> 2)) * ln + y * 2 + ((q >> 1) & 1)) * ln + x * 2 + (q & 1)]
					next.append(s / 8.0)
		cols = next
		ln = m
	return {"n": n, "bytes": bytes}


# (for a look at the shapes without a graphics card: tools/previews/_cu_*.bin)
func _dump(name: String, arrays: Array) -> void:
	var fa := FileAccess.open("res://tools/previews/_cu_%s.bin" % name, FileAccess.WRITE)
	fa.store_32(arrays[Mesh.ARRAY_VERTEX].size())
	fa.store_32(arrays[Mesh.ARRAY_INDEX].size())
	for a: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
		fa.store_buffer(arrays[a].to_byte_array())


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var jobs := []
	for kind: String in SCULPTS:
		for i in SCULPTS[kind].size():
			var name := "%s_%d" % [kind, i]
			if not args.has("only") or name in str(args["only"]).split(","):
				jobs.append([name, kind, SCULPTS[kind][i]])
	var g := WorkerThreadPool.add_group_task(func(i: int): _sculpt(jobs[i][0], jobs[i][1], jobs[i][2]), jobs.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(g)
	var t0 := Time.get_ticks_msec()
	var pic := _picture()
	print("picture: %d KB, %.1f s" % [pic["bytes"].size() / 1024, (Time.get_ticks_msec() - t0) / 1000.0])
	if args.has("dump"):
		var fa := FileAccess.open("res://tools/previews/_cu_picture.bin", FileAccess.WRITE)
		fa.store_buffer((pic["bytes"] as PackedByteArray).slice(0, TILE_N * TILE_N * TILE_N * 4))
		fa.close()
	if args.has("dry") or args.has("only"):
		quit()
		return
	var pack := Resource.new()
	pack.set_meta("picture", pic)
	for kind: String in SCULPTS:
		for i in SCULPTS[kind].size():
			var name := "%s_%d" % [kind, i]
			var made: Dictionary = done[name]
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, made["arrays"], [], made["lods"])
			var shadow := ArrayMesh.new()
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = made["shadow"][0]
			arr[Mesh.ARRAY_INDEX] = made["shadow"][1]
			shadow.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			pack.set_meta(name, mesh)
			pack.set_meta(name + "__shadow", shadow)
			pack.set_meta(name + "__solids", made["solids"])
	var err := ResourceSaver.save(pack, Cumulus.FILE, ResourceSaver.FLAG_COMPRESS)
	print("saved %s: %s, %d KB" % [Cumulus.FILE, error_string(err), FileAccess.get_file_as_bytes(Cumulus.FILE).size() / 1024])
	quit()
