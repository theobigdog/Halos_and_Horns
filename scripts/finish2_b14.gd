# The insides of the tavern, the chapel, the cloister and the crooked crypt at close-up finish (Dec 24, numbers 143 to 151).
# tavern.gd, hollow_buildings.gd (_chapel), cloister.gd and crooked_crypt.gd keep the plan, every solid you bump into and all
# the rest; they call tavern(), chapel(), cloister() and crypt() here from their dress().
#
# Buckets, k: name -> finish_switches.gd's Bag (a corner is place, normal, color, uv; the normals are written, none worked out).
#   i_lime     limewash on trowelled plaster (u, v metres along the wall and up it, UV2.x how high the wall is)
#   i_stone    stone by hand: UV2.x 0 dressed, 1 a field stone, 2 mortar (10 more: soot lies on it; 20: ash); UV.x dirt, UV.y
#              how much moss, soot or ash; alpha 0 a rubbed edge
#   i_wool     bedding (u, v metres across and along the bed): UV2.x 0 a blanket, 1 linen, 2 a straw tick
#   i_soil     garden soil; UV.x how damp
#   i_marble   UV2.x 0 honed marble (alpha 0 an edge, UV.x dirt), 1 still water in a basin (u, v metres from where the spout falls)
#   x_, sw_, h_   the kits' own (fine_kit.gd, finish_switches.gd, finish_home.gd)
# No random generator (_h gives each number its own), no instance uniforms, no particles.
extends RefCounted

const SW = preload("res://scripts/finish_switches.gd")
const FK = preload("res://scripts/fine_kit.gd")
const FH = preload("res://scripts/finish_home.gd")
const Perf = preload("res://scripts/perf.gd")
const Graphics = preload("res://scripts/graphics.gd")

const MODES := {"i_lime": 150, "i_stone": 151, "i_wool": 152, "i_soil": 153, "i_grown": 153, "i_marble": 154, "i_came": 16}   # (i_came: the kit's pewter, thin)
const OAK := Color(0.475, 0.335, 0.215)
const OAK_D := Color(0.385, 0.268, 0.17)

static var _mats := {}


static func material(bucket: String) -> Material:
	match bucket.get_slice("_", 0):
		"h": return FH.material(bucket)
		"i":
			if not _mats.has(bucket):
				var m := ShaderMaterial.new()
				m.shader = (FK.material("x_leaf" if bucket in ["i_grown", "i_came"] else "x_iron") as ShaderMaterial).shader   # (the kit's own: nothing new to warm up; what grows is seen from both sides)
				m.set_shader_parameter("mode", MODES[bucket])
				_mats[bucket] = m
			return _mats[bucket]
	return SW.material(bucket)


static func _h(i: float, s := 0.0) -> float:
	return fposmod(sin(i * 91.7 + s * 217.3 + 2.1) * 47453.5453, 1.0)


# A smooth 0..1 along a line, its own for each s.
static func _wave(x: float, s := 0.0) -> float:
	var i := floorf(x)
	var f := x - i
	return lerpf(_h(i, s), _h(i + 1.0, s), f * f * (3.0 - 2.0 * f))


static func _b(k: Dictionary, bucket: String, kind := 0.0) -> SW.Bag:
	var b := SW._b(k, bucket)
	b.grain = kind
	return b


static func _c(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)


# k as one mesh, a surface a bucket.
static func _mesh(k: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var names: Array = k.keys()
	names.sort()
	for b: String in names:
		var bag: SW.Bag = k[b]
		if bag.v.is_empty():
			continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bag.mesh().surface_get_arrays(0))
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(b))
		mesh.surface_set_name(mesh.get_surface_count() - 1, b)
	return mesh


# Under root in a node of its own (perf.gd splits what hangs straight under a building's root; these are indoors already).
# "inside": it fades out past 60 m as the rest of an inside does.
static func _put(root: Node3D, mesh: ArrayMesh, inside := true, called := "FinishInside") -> void:
	var hold: Node3D = root.get_node_or_null("Finish")
	if hold == null:
		hold = Node3D.new()
		hold.name = "Finish"
		root.add_child(hold)
	var mi := MeshInstance3D.new()
	mi.name = called
	mi.mesh = mesh
	mi.set_meta("no_collide", true)
	hold.add_child(mi)
	if inside and Perf.enabled:
		mi.set_meta("inside", true)
		Perf._fade(mi, Perf.INSIDE_END)
		if Graphics.quality <= 0:
			Perf._shadow(mi, false)


# ---------------------------------------------------------------- shapes

# A timber or a board from a to c, `face` the way its broad side looks: `wide` across that side, `thick` behind it (its middle
# line runs from a to c). "r" how far its arrises are rubbed round, "seg" steps round one, "skip" what is left out, bits: 1 the
# face, 2 and 8 the edges (2 the one toward c - a x face), 4 the back, 16 the end at a, 32 the end at c; "cut" pieces along it,
# "wob" how far it strays from straight; "top" true: a table's top (rings and knife cuts).
static func _bar(k: Dictionary, a: Vector3, c: Vector3, face: Vector3, wide: float, thick: float, col: Color, seed: float, o := {}) -> void:
	var b := _b(k, o.get("bucket", "x_oak"))
	var x := (c - a).normalized()
	var y := (face - x * face.dot(x)).normalized()
	var z := x.cross(y)
	var L := a.distance_to(c)
	var r := minf(float(o.get("r", 0.006)), minf(wide, thick) * 0.45)
	var seg: int = o.get("seg", 1)
	var skip: int = o.get("skip", 0)
	var cut: int = o.get("cut", 1)
	var wob: float = o.get("wob", 0.0)
	var sd := fposmod(seed * 0.6180339 + 0.013, 0.98) + (1.0 if o.get("top", false) else 0.0)
	var u0 := 2.0 + _h(seed, 3.0) * 9.0
	var sawn := -100.0 if o.get("bucket", "x_oak") == "h_wood" else 100.0
	# the section, round from the face: corners [z sign, y sign], the side that follows each
	var cs := [[1.0, 1.0], [-1.0, 1.0], [-1.0, -1.0], [1.0, -1.0]]
	var side := [1, 8, 4, 2]   # (side i runs from corner i to corner i + 1)
	var ns := [Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1), Vector2(1, 0)]
	var line := []   # [z, y, nz, ny, alpha, draw what follows]
	for i in 4:
		var before: bool = skip & int(side[(i + 3) % 4]) == 0
		var after: bool = skip & int(side[i]) == 0
		var p := Vector2(cs[i][0] * wide * 0.5, cs[i][1] * thick * 0.5)
		var n0: Vector2 = ns[(i + 3) % 4]
		var n1: Vector2 = ns[i]
		if before and after:
			var mid := p - Vector2(cs[i][0], cs[i][1]) * r
			for j in seg + 1:
				var n := n0.slerp(n1, float(j) / seg)
				line.append([mid + n * r, n, 0.94 if seg == 1 or j == 0 or j == seg else 0.0, true])
		else:
			line.append([p, n1 if after else n0, 1.0, after])
	var g := []
	for i in cut + 1:
		var t := float(i) / cut
		var off := Vector2(_wave(t * cut * 0.7 + 3.0, seed) - 0.5, _wave(t * cut * 0.7 + 30.0, seed) - 0.5) * 2.0 * wob * (0.0 if i == 0 or i == cut else 1.0)
		var row := []
		var v := -wide * 0.5
		for j in line.size() + 1:
			var e: Array = line[j % line.size()]
			var p: Vector2 = e[0]
			if j > 0:
				v += p.distance_to(line[j - 1][0])
			row.append([a + x * L * t + z * (p.x + off.x) + y * (p.y + off.y), z * e[1].x + y * e[1].y, _c(col, e[2]), Vector2(u0 + L * t, v), e[3]])
		g.append(row)
	for i in cut:
		for j in line.size():
			if g[i][j][4]:
				b.quad(Transform3D(), g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], sd)
	for e in 2:
		if skip & (16 << e):
			continue
		var n := -x if e == 0 else x
		var q := []
		for j in line.size():
			var p: Vector2 = line[j][0]
			q.append([g[0 if e == 0 else cut][j][0], n, _c(col, 0.8), Vector2(sawn + p.x, p.y)])
		for j in range(1, q.size() - 1):
			b.tri(Transform3D(), q[0], q[j], q[j + 1], sd)


# A bar filling the box between two corners, along its longest side (or `grain` 0 x, 1 y, 2 z), its face up (or `face`).
static func _box(k: Dictionary, p0: Vector3, p1: Vector3, col: Color, seed: float, o := {}, grain := -1, face := Vector3.ZERO) -> void:
	var lo := p0.min(p1)
	var s := (p1 - p0).abs()
	var g := grain
	if g < 0:
		g = 0 if s.x >= s.y and s.x >= s.z else (1 if s.y >= s.z else 2)
	var ax: Vector3 = [Vector3.RIGHT, Vector3.UP, Vector3.BACK][g]
	var f := face if face != Vector3.ZERO else (Vector3.UP if g != 1 else Vector3.BACK)
	var mid := lo + s * 0.5
	var thick := absf(f.dot(s))
	var wide := absf(ax.cross(f).dot(s))
	_bar(k, mid - ax * s[g] * 0.5, mid + ax * s[g] * 0.5, f, wide, thick, col, seed, o)


# A flat piece through its corners (in order), UVs in metres along `along` and across it.
static func _flat(k: Dictionary, bucket: String, q: Array, n: Vector3, along: Vector3, col: Color, seed: float, uv = null, kind := 0.0) -> void:
	var b := _b(k, bucket, kind)
	var h := n.cross(along)
	var c := []
	for p: Vector3 in q:
		c.append([p, n, col, Vector2(p.dot(along) + 5.0, p.dot(h) + 5.0) if uv == null else uv])
	for i in range(1, c.size() - 1):
		b.tri(Transform3D(), c[0], c[i], c[i + 1], seed)


# Turned work about xf's y: prof [[radius, height, alpha?], ...] from the bottom up, smooth but where it turns sharply. "wood": UVs
# as mode 80 wants turned wood; else UV.x is dirt.
static func _turn(k: Dictionary, bucket: String, xf: Transform3D, prof: Array, n: int, col: Color, seed: float, o := {}) -> void:
	var b := _b(k, bucket, o.get("kind", 0.0))
	var wood: bool = o.get("wood", false)
	var dirt: float = o.get("dirt", 0.0)
	var m := prof.size()
	var ways := []
	for i in m - 1:
		var t := Vector2(float(prof[i + 1][0]) - float(prof[i][0]), float(prof[i + 1][1]) - float(prof[i][1])).normalized()
		ways.append(Vector2(t.y, -t.x))
	var line := []
	var run := 0.0
	for i in m:
		var p := Vector2(prof[i][0], prof[i][1])
		if i > 0:
			run += p.distance_to(Vector2(prof[i - 1][0], prof[i - 1][1]))
		var al: float = prof[i][2] if prof[i].size() > 2 else 1.0
		var n0: Vector2 = ways[maxi(i - 1, 0)]
		var n1: Vector2 = ways[mini(i, m - 2)]
		if n0.dot(n1) > 0.25:
			line.append([p, (n0 + n1).normalized(), al, run, true])
		else:
			line.append([p, n0, al, run, false])
			line.append([p, n1, al, run, true])
	for j in n:
		var q := []
		for jj: int in [j, j + 1]:
			var a := TAU * (jj % n) / n
			var d := Vector3(cos(a), 0, sin(a))
			var way := []
			for e: Array in line:
				way.append([d * e[0].x + Vector3.UP * e[0].y, d * e[1].x + Vector3.UP * e[1].y, _c(col, e[2]), Vector2(float(jj) / n, 100.0 + e[3]) if wood else Vector2(dirt, 0.0)])
			q.append(way)
		for i in line.size() - 1:
			if line[i][4]:
				b.quad(xf, q[0][i], q[0][i + 1], q[1][i + 1], q[1][i], seed)


# A sheet of rows x cols cells: at(s, t) -> place, s along its rows 0..1, t across them; the normals from the places either side.
# paint(s, t) -> [Color with alpha, uv]. "flip": it faces the other way.
static func _sheet(k: Dictionary, bucket: String, rows: int, cols: int, at: Callable, paint: Callable, seed: float, flip := false, kind := 0.0) -> void:
	var b := _b(k, bucket, kind)
	var g := []
	const E := 0.004
	for i in rows + 1:
		var line := []
		for j in cols + 1:
			var s := float(i) / rows
			var t := float(j) / cols
			var ds: Vector3 = (at.call(minf(s + E, 1.0), t) as Vector3) - (at.call(maxf(s - E, 0.0), t) as Vector3)
			var dt: Vector3 = (at.call(s, minf(t + E, 1.0)) as Vector3) - (at.call(s, maxf(t - E, 0.0)) as Vector3)
			var n := ds.cross(dt)
			if n.length_squared() < 1e-14:
				n = Vector3.UP
			n = n.normalized() * (-1.0 if flip else 1.0)
			var pt: Array = paint.call(s, t)
			line.append([at.call(s, t), n, pt[0], pt[1]])
		g.append(line)
	for i in rows:
		for j in cols:
			if (i + j) % 2 == 0:
				b.quad(Transform3D(), g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], seed)
			else:
				b.quad(Transform3D(), g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], g[i][j], seed)


# A section prof ([[out, up, alpha?], ...]) drawn from a to c; gentle turns smooth, sharp ones crisp; `side` 1 or -1 which side of
# the section is outside. m0, m1: that end cut on the slant to meet a run round the corner (1: its far edge runs on, -1: stops short).
static func _mould(k: Dictionary, bucket: String, a: Vector3, c: Vector3, out: Vector3, up: Vector3, prof: Array, col: Color, seed: float, o := {}) -> void:
	var b := _b(k, bucket, o.get("kind", 0.0))
	var x := (c - a).normalized()
	var cuts: int = o.get("cut", 1)
	var m0: float = o.get("m0", 0.0)
	var m1: float = o.get("m1", 0.0)
	var dirt = o.get("uv", null)
	var sg: float = o.get("side", 1.0)
	var ways := []
	for i in prof.size() - 1:
		var t := Vector2(float(prof[i + 1][0]) - float(prof[i][0]), float(prof[i + 1][1]) - float(prof[i][1])).normalized()
		ways.append(Vector2(t.y, -t.x) * sg)
	var line := []
	var run := 0.0
	for i in prof.size():
		var p := Vector2(prof[i][0], prof[i][1])
		if i > 0:
			run += p.distance_to(Vector2(prof[i - 1][0], prof[i - 1][1]))
		var al: float = prof[i][2] if prof[i].size() > 2 else 1.0
		var n0: Vector2 = ways[maxi(i - 1, 0)]
		var n1: Vector2 = ways[mini(i, ways.size() - 1)]
		if n0.dot(n1) > 0.45:
			line.append([p, (n0 + n1).normalized(), al, run, true])
		else:
			line.append([p, n0, al, run, false])
			line.append([p, n1, al, run, true])
	var g := []
	for i in cuts + 1:
		var row := []
		for e: Array in line:
			var w: Vector3 = a.lerp(c, float(i) / cuts) + out * e[0].x + up * e[0].y
			if i == 0:
				w -= x * e[0].x * m0
			if i == cuts:
				w += x * e[0].x * m1
			row.append([w, (out * e[1].x + up * e[1].y).normalized(), _c(col, e[2]), Vector2(2.0 + 9.0 * _h(seed, 3.0) + (w - a).dot(x), e[3]) if dirt == null else dirt])
		g.append(row)
	for i in cuts:
		for j in line.size() - 1:
			if line[j][4]:
				b.quad(Transform3D(), g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], fposmod(seed * 0.618, 0.98))


# ================================================================ the tavern (143 to 146)

const TV_LIME := [Color(0.93, 0.895, 0.82), Color(0.935, 0.86, 0.71), Color(0.93, 0.84, 0.79), Color(0.87, 0.89, 0.885)]
const TV_BLANKET := [Color("#7c3b33"), Color("#4a6446"), Color("#465778"), Color("#785937")]
const TV_WALLS := [["front", 0], ["back", 0], ["left", 0], ["right", 0], ["front", 1], ["back", 1], ["left", 1], ["right", 1]]


static var _tavern := {}


static func tavern(root: Node3D, look: int) -> void:
	if not _tavern.has(look):
		var k := {}
		_tv_walls(k, look)
		_tv_chimney(k)
		_tv_beds(k, look)
		_tv_stair(k)
		_tv_tables(k)
		_tavern[look] = _mesh(k)
	_put(root, _tavern[look])


# A wall's plaster: o + u along it and up, `out` into the room; openings [x0, x1, y0, y1], their reveals `deep`.
static func _plaster(k: Dictionary, o: Vector3, u: Vector3, out: Vector3, len: float, hgt: float, holes: Array, deep: float, col: Color, seed: float) -> void:
	var b := _b(k, "i_lime", hgt)
	var at := func(x: float, y: float, d := 0.0) -> Vector3: return o + u * x + Vector3.UP * y - out * d
	var face := func(x0: float, x1: float, y0: float, y1: float) -> void:
		if x1 - x0 < 0.0005 or y1 - y0 < 0.0005:
			return
		var q := []
		for e: Vector2 in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]:
			q.append([at.call(e.x, e.y), out, _c(col, 1.0), e])
		b.quad(Transform3D(), q[0], q[1], q[2], q[3], seed)
	var hs := holes.duplicate()
	hs.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var x := 0.0
	for h: Array in hs:
		face.call(x, h[0], 0.0, hgt)
		face.call(h[0], h[1], 0.0, h[2])
		face.call(h[0], h[1], h[3], hgt)
		x = h[1]
		if deep <= 0.0:
			continue
		var ring := [Vector2(h[0], h[2]), Vector2(h[1], h[2]), Vector2(h[1], h[3]), Vector2(h[0], h[3])]
		for i in 4:
			if (i == 0 and float(h[2]) <= 0.001) or (i == 3 and float(h[0]) <= 0.001) or (i == 1 and float(h[1]) >= len - 0.001):
				continue
			var p: Vector2 = ring[i]
			var e: Vector2 = ring[(i + 1) % 4]
			var n: Vector3 = [Vector3.UP, -u, Vector3.DOWN, u][i]
			var uv0 := p if i % 2 == 0 else Vector2(0, p.y)
			var uv1 := e if i % 2 == 0 else Vector2(0, e.y)
			var off := Vector2(0, deep) if i % 2 == 0 else Vector2(deep, 0)
			b.quad(Transform3D(), [at.call(p.x, p.y), n, _c(col, 0.6), uv0], [at.call(e.x, e.y), n, _c(col, 0.6), uv1],
					[at.call(e.x, e.y, deep), n, _c(col, 0.8), uv1 + off], [at.call(p.x, p.y, deep), n, _c(col, 0.8), uv0 + off], seed)
	face.call(x, len, 0.0, hgt)


# The timber on a wall, between x0 and x1 along it: a skirting, a rail at `rail`, a plate under the ceiling at `plate` (its
# top), posts where asked. fr: x along the wall, y up, z into the room. o: "posts" [[x, y0?], ...], "skirt" [[x0, x1], ...],
# "rails" the same, "boards" [[x0, x1], ...] panelled up to the rail, "windows" [[x0, x1, y0, y1, shut], ...].
const PROUD := 0.026
const E0 := 0.0625
static func _frame(k: Dictionary, fr: Transform3D, x0: float, x1: float, rail: float, plate: float, seed: float, o := {}) -> void:
	var z := fr.basis.z
	var at := func(x: float, y: float, d: float) -> Vector3: return fr * Vector3(x, y, d)
	const PW := 0.125
	var n := 0
	if plate > 0.0:   # (the plate: a stout beam, its lower arris stopped with a chamfer)
		var lo := -0.156 if absf(fr.basis.x.z) > 0.5 else -0.15   # (where two meet in a corner their undersides don't lie in one plane)
		_mould(k, "x_oak", at.call(x0, plate, 0.0), at.call(x1, plate, 0.0), z, Vector3.UP, [[0.0, lo], [PROUD + 0.004, lo], [PROUD + 0.018, lo + 0.016], [PROUD + 0.018, 0.0]], OAK_D, seed + 0.1)
	for s: Array in o.get("skirt", [[x0, x1]]):
		_mould(k, "x_oak", at.call(s[0], 0.0, 0.0), at.call(s[1], 0.0, 0.0), z, Vector3.UP, [[0.02, 0.0], [0.02, 0.125], [0.011, 0.139, 0.7], [0.0, 0.147]], OAK_D, seed + 1.3)
		for e in 2:   # (its ends, where it stops at a doorway)
			if (e == 0 and float(s[0]) > x0 + 0.01) or (e == 1 and float(s[1]) < x1 - 0.01):
				var x: float = s[e]
				_flat(k, "x_oak", [at.call(x, 0.0, 0.0), at.call(x, 0.0, 0.02), at.call(x, 0.125, 0.02), at.call(x, 0.139, 0.011), at.call(x, 0.147, 0.0)], fr.basis.x * (-1.0 if e == 0 else 1.0), Vector3.UP, _c(OAK_D, 0.8), 0.3)
	var wins: Array = o.get("windows", [])
	var posts: Array = o.get("posts", []).duplicate()
	for w: Array in wins:
		posts.append([float(w[0]) - PW * 0.5 - 0.002])
		posts.append([float(w[1]) + PW * 0.5 + 0.002])
	var top := plate - 0.15 if plate > 0.0 else float(o.get("top", 2.8))
	for p: Array in posts:
		var y0: float = p[1] if p.size() > 1 else 0.13
		var c := OAK.lerp(OAK_D, _h(seed + n, 5.0))
		var skip := 4 + 16 + 32
		if float(p[0]) < x0 + PW * 0.6:
			skip += 8
		elif float(p[0]) > x1 - PW * 0.6:
			skip += 2
		# (x along = up; its face into the room: z of the bar points along up x out)
		_bar(k, at.call(p[0], y0, PROUD * 0.5), at.call(p[0], top + 0.01, PROUD * 0.5), z, PW, PROUD, c, seed * 3.0 + n, {"skip": skip, "r": 0.009})
		n += 1
	for s: Array in o.get("rails", []):   # (the rail stands a hair less proud than the posts it is let into)
		_bar(k, at.call(s[0], rail, (PROUD - 0.004) * 0.5), at.call(s[1], rail, (PROUD - 0.004) * 0.5), z, 0.10, PROUD - 0.004, OAK.lerp(OAK_D, 0.35), seed * 5.0 + n,
				{"skip": 4 + (16 if float(s[0]) < x0 + 0.01 else 0) + (32 if float(s[1]) > x1 - 0.01 else 0), "r": 0.007})
		n += 1
	for s: Array in o.get("boards", []):   # (upright boards under the rail, a bead run down each joint)
		var nb := maxi(1, roundi((float(s[1]) - float(s[0])) / 0.185))
		for i in nb:
			var a := lerpf(s[0], s[1], float(i) / nb)
			var c := lerpf(s[0], s[1], float(i + 1) / nb)
			var tone := OAK.lerp(OAK_D, 0.2 + 0.6 * _h(seed + i, 8.0))
			_mould(k, "x_oak", at.call(a, 0.14, 0.0), at.call(a, rail - 0.045, 0.0), z, -fr.basis.x, [[0.003, 0.0, 0.6], [0.012, -0.006], [0.012, -(c - a) + 0.005], [0.003, -(c - a), 0.6]], tone, seed * 2.0 + i * 1.7, {"side": -1.0})
	for w: Array in wins:
		var wx0: float = w[0]
		var wx1: float = w[1]
		var y0: float = w[2]
		var y1: float = w[3]
		# the lintel over it, let into the posts; the sill board running back into the reveal, its nose rounded, its ends past the posts; the apron under it
		_bar(k, at.call(wx0 - 0.01, y1 + 0.063, PROUD * 0.5), at.call(wx1 + 0.01, y1 + 0.063, PROUD * 0.5), z, 0.12, PROUD - 0.003, OAK_D, seed * 7.0 + n, {"skip": 4 + 16 + 32, "r": 0.008})
		var sb: float = o.get("deep", 0.12)
		_mould(k, "x_oak", at.call(wx0 - PW - 0.03, y0, 0.0), at.call(wx1 + PW + 0.03, y0, 0.0), z, Vector3.UP, [[0.0, -0.034], [0.062, -0.034], [0.074, -0.022, 0.8], [0.072, -0.005, 0.0], [0.06, 0.004, 0.8], [0.0, 0.004]], OAK, seed + n * 0.7)
		for e in 2:
			var x := wx0 - PW - 0.03 if e == 0 else wx1 + PW + 0.03
			_flat(k, "x_oak", [at.call(x, y0 - 0.034, 0.0), at.call(x, y0 - 0.034, 0.062), at.call(x, y0 - 0.024, 0.074), at.call(x, y0 - 0.006, 0.074), at.call(x, y0 + 0.004, 0.062), at.call(x, y0 + 0.004, 0.0)], fr.basis.x * (-1.0 if e == 0 else 1.0), z, _c(OAK, 0.7), 0.4, Vector2(100.02, 0.01))
		_flat(k, "x_oak", [at.call(wx0, y0 + 0.004, -sb), at.call(wx1, y0 + 0.004, -sb), at.call(wx1, y0 - 0.012, -sb), at.call(wx0, y0 - 0.012, -sb)], -z, fr.basis.x, _c(OAK_D, 0.95), 0.3)   # (its back edge)
		_flat(k, "x_oak", [at.call(wx0, y0 + 0.004, 0.0), at.call(wx1, y0 + 0.004, 0.0), at.call(wx1, y0 + 0.004, -sb), at.call(wx0, y0 + 0.004, -sb)], Vector3.UP, fr.basis.x, _c(OAK, 0.95), fposmod((seed + n * 0.7) * 0.618, 0.98))
		_bar(k, at.call(wx0 - 0.02, y0 - 0.079, 0.009), at.call(wx1 + 0.02, y0 - 0.079, 0.009), z, 0.09, 0.018, OAK_D, seed * 9.0 + n, {"skip": 4 + 16 + 32, "r": 0.006})
		n += 3
		if w.size() > 4 and w[4]:   # (a shut one: its leaded lights, seen from in here)
			_leads(k, fr, wx0 + 0.05, wx1 - 0.05, y0 + 0.055, y1 - 0.05, -sb + 0.004)


# Lead cames across a shut window: lozenges, a flat strip with a raised heart each.
static func _leads(k: Dictionary, fr: Transform3D, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	var b := _b(k, "i_came")
	var mid := (x0 + x1) * 0.5
	var halves := [[x0, mid - 0.03], [mid + 0.03, x1]] if x1 - x0 > 0.75 else [[x0, x1]]
	var col := Color(0.3, 0.31, 0.33, 1.0)
	for hv: Array in halves:
		var w: float = float(hv[1]) - float(hv[0])
		var h := y1 - y0
		var nx := 2
		var ny := maxi(2, roundi(h / (w / nx) / 1.45))
		for way: float in [1.0, -1.0]:
			for i in range(1, nx + ny):
				# the line x / dx + way * y / dy = i, cut to the light
				var p := Vector2(i * w / nx, 0.0)
				var e := Vector2(0.0, i * h / ny)
				if p.x > w:
					p = Vector2(w, h / ny * (i - nx))
				if e.y > h:
					e = Vector2(w / nx * (i - ny), h)
				var a := Vector3(float(hv[0]) + (p.x if way > 0.0 else w - p.x), y0 + p.y, z)
				var c := Vector3(float(hv[0]) + (e.x if way > 0.0 else w - e.x), y0 + e.y, z)
				var side := (c - a).normalized().cross(Vector3.BACK)
				var n0 := (side * 1.1 + Vector3.BACK).normalized()   # (one strip each, its normals drawn as a round came's)
				var n1 := (side * -1.1 + Vector3.BACK).normalized()
				b.quad(fr, [a + side * 0.0055, n0, col, Vector2(0.2, 0.2)], [c + side * 0.0055, n0, col, Vector2(0.2, 0.4)], [c - side * 0.0055, n1, col, Vector2(0.21, 0.4)], [a - side * 0.0055, n1, col, Vector2(0.21, 0.2)], 0.3)


static func _tv_walls(k: Dictionary, look: int) -> void:
	var TV: GDScript = load("res://scripts/tavern.gd")
	var lime: Color = TV_LIME[look]
	const DEEP := 0.12
	var sd := 0.0
	for e: Array in TV_WALLS:
		var side: String = e[0]
		var up: bool = e[1] == 1
		var y0: float = TV.F2 if up else TV.FY
		var hgt: float = (TV.CEIL2 if up else TV.F2 - 0.06) - y0
		if side == "left" and not up:
			hgt += 0.06   # (up to the next one's foot: no floor covers the joint in the stairwell, daylight came through; Dec 24)
		var f: Array = TV._frame(side, y0)
		var o: Vector3 = f[2]
		var u: Vector3 = f[3]
		var out := u.cross(Vector3.UP).normalized()
		var L: float = f[4]
		var fr := Transform3D(Basis(u, Vector3.UP, out), o)
		var holes := []
		var wins := []
		for w: Array in TV.WINS:
			if w[0] != side or (float(w[3]) > TV.F2) != up:
				continue
			var at := (Vector3(w[1], 0, 0) if side in ["front", "back"] else Vector3(0, 0, w[1])) - Vector3(o.x, 0, o.z)
			var c := at.dot(u)
			var h := [c - float(w[2]) * 0.5, c + float(w[2]) * 0.5, float(w[3]) - y0, float(w[4]) - y0]
			holes.append(h)
			wins.append(h + [int(w[5]) == 0])
		if side == "front" and not up:
			var c := (Vector3(TV.DOOR[0], 0, 0) - Vector3(o.x, 0, 0)).dot(u)
			holes.append([c - TV.DOOR[1] * 0.5, c + TV.DOOR[1] * 0.5, 0.0, TV.DOOR[2]])
		sd += 0.093
		_plaster(k, o, u, out, L, hgt, holes, DEEP, lime, sd)
		var X := func(p: float) -> float: return (p - (o.x if side in ["front", "back"] else o.z)) * (u.x + u.z)   # (where a place is along the wall)
		var plate: float = (TV.CEIL2 if up else TV.CEIL1) - y0
		var E := 0.0625
		if up:
			var rl := 0.8
			match side:
				"front":
					_frame(k, fr, 0.0, L, rl, plate, sd * 40.0, {"windows": wins, "posts": [[E], [L - E]], "rails": _between(wins, 0.0, L)})
				"back":
					_frame(k, fr, 0.0, L, rl, plate, sd * 40.0, {"windows": wins, "posts": [[E], [L - E]], "rails": _between(wins, 0.0, L)})
				"left":   # (the stair climbs along its middle)
					var s0: float = X.call(TV.HOLE_Z)
					var s1: float = X.call(TV.ST_TOP)
					_frame(k, fr, 0.0, L, rl, plate, sd * 40.0, {"windows": wins, "posts": [[E], [L - E], [s0 - E], [(s0 + s1) * 0.5, TV.CEIL1 - TV.F2 - 0.005]], "skirt": [[0.0, s0], [s1, L]], "rails": _between(wins, 0.0, L)})
				"right":   # (the chimney stands against it, a partition meets it)
					var b0: float = X.call(TV.BREAST[2])
					var b1: float = X.call(TV.BREAST[3])
					_frame(k, fr, 0.0, L, rl, plate, sd * 40.0, {"windows": wins, "posts": [[E], [L - E]], "skirt": [[0.0, b0], [b1, L]], "rails": _between(wins, 0.0, b0) + [[b1, L]]})
		else:
			var rl := 0.93
			var z0: float = X.call(TV.P0_Z + 0.06) if side in ["left", "right"] else 0.0
			match side:
				"front":
					var d0: float = X.call(TV.DOOR[0] + TV.DOOR[1] * 0.5 + 0.2)
					var d1: float = X.call(TV.DOOR[0] - TV.DOOR[1] * 0.5 - 0.2)
					_frame(k, fr, 0.0, L, rl, plate, sd * 40.0, {"windows": wins, "posts": [[E], [L - E]], "skirt": [[0.0, d0], [d1, L]], "rails": _between(wins, 0.0, d0) + _between(wins, d1, L), "boards": [[0.0, d0], [d1, L]]})
				"back":
					_frame(k, fr, 0.0, L, rl, plate, sd * 40.0, {"windows": wins, "posts": [[E], [L - E]]})
				"left":   # (u runs from the front wall back: a bay by the front window, then the stair, then the kitchen)
					var s0: float = X.call(TV.ST_Z + 0.02)
					_frame(k, fr, 0.0, L, rl, plate, sd * 40.0, {"windows": wins, "posts": [[E], [L - E]], "skirt": [[0.0, s0], [z0 + 0.12, L]], "rails": _between(wins, 0.0, s0), "boards": [[0.0, s0]]})
				"right":   # (from the back wall: the kitchen, the partition, the hearth)
					var b0: float = X.call(TV.BREAST[2])
					var b1: float = X.call(TV.BREAST[3])
					_frame(k, fr, 0.0, L, rl, plate, sd * 40.0, {"windows": wins, "posts": [[E], [L - E], [z0 + E]], "skirt": [[0.0, z0 - 0.12], [z0, b0], [b1, L]], "rails": [[z0 + 0.06, b0], [b1, L]], "boards": [[z0, b0], [b1, L]]})
	# the partitions: the kitchen's (an opening at each end) ...
	var x0: float = TV.SX1
	var x1: float = TV.HW - TV.T
	var L := x1 - x0
	var h: float = TV.F2 - 0.06 - TV.FY
	var pl: float = TV.CEIL1 - TV.FY
	var ops := [[0.0, -2.0 - x0, 0.0, 2.45], [3.15 - x0, L, 0.0, 2.45]]
	var mir := [[0.0, L - (3.15 - x0), 0.0, 2.45], [L - (-2.0 - x0), L, 0.0, 2.45]]
	const J := 0.0635
	for e: Array in [[Vector3(x0, TV.FY, TV.P0_Z + 0.06), Vector3.RIGHT, ops], [Vector3(x1, TV.FY, TV.P0_Z - 0.06), Vector3.LEFT, mir]]:
		var u: Vector3 = e[1]
		var out := u.cross(Vector3.UP)
		sd += 0.093
		_plaster(k, e[0], u, out, L, h, e[2], 0.06, lime, sd)
		var a: float = e[2][0][1]
		var c: float = e[2][1][0]
		_frame(k, Transform3D(Basis(u, Vector3.UP, out), e[0]), 0.0, L, 0.93, pl, sd * 40.0, {"posts": [[a + J, 0.0], [c - J, 0.0]], "skirt": [[a + J * 2.0, c - J * 2.0]]})
	_flat(k, "i_lime", [Vector3(x0, TV.FY + 2.45, TV.P0_Z - 0.06), Vector3(x0, TV.FY + 2.45, TV.P0_Z + 0.06), Vector3(x0, TV.FY + h, TV.P0_Z + 0.06), Vector3(x0, TV.FY + h, TV.P0_Z - 0.06)], Vector3.LEFT, Vector3.UP, lime, 0.4, Vector2(1.0, 2.6), h)
	# ... upstairs the landing's (two doors) and the one between the guest rooms
	var hz: float = TV.HD - TV.T
	var h2: float = TV.CEIL2 - TV.F2
	var dz: float = TV.ROOM_DOOR_Z
	var d_ops := [[hz - dz - 0.5, hz - dz + 0.5, 0.0, 2.3], [hz + dz - 0.5, hz + dz + 0.5, 0.0, 2.3]]
	var sk := [[0.0, hz - dz - 0.59], [hz - dz + 0.59, hz + dz - 0.59], [hz + dz + 0.59, hz * 2.0]]
	for s: float in [-1.0, 1.0]:
		var o := Vector3(TV.P1_X + 0.06 * s, TV.F2, hz * s)
		var u := Vector3(0, 0, -s)
		sd += 0.093
		_plaster(k, o, u, Vector3(s, 0, 0), hz * 2.0, h2, d_ops, 0.06, lime, sd)
		_frame(k, Transform3D(Basis(u, Vector3.UP, Vector3(s, 0, 0)), o), 0.0, hz * 2.0, 0.8, h2, sd * 40.0,
				{"skirt": sk, "posts": [[E0], [hz * 2.0 - E0], [hz - 1.12], [hz + 1.12]] if s < 0.0 else [[E0], [hz * 2.0 - E0], [hz - 0.06 - E0], [hz + 0.06 + E0]]})
	var l2: float = x1 - TV.P1_X - 0.06
	for s: float in [-1.0, 1.0]:
		var o := Vector3(TV.P1_X + 0.06 if s > 0.0 else x1, TV.F2, TV.P2_Z + 0.06 * s)
		var u := Vector3(s, 0, 0)
		sd += 0.093
		_plaster(k, o, u, Vector3(0, 0, s), l2, h2, [], 0.0, lime, sd)
		_frame(k, Transform3D(Basis(u, Vector3.UP, Vector3(0, 0, s)), o), 0.0, l2, 0.8, h2, sd * 40.0, {"posts": [[E0], [l2 - E0], [l2 * 0.5 - 0.62 * s]]})


# The stretches of a rail from x0 to x1 that the windows' own posts and sills leave free.
static func _between(wins: Array, x0: float, x1: float) -> Array:
	var out := []
	var hs := wins.duplicate()
	hs.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var x := x0
	for h: Array in hs:
		if float(h[0]) < x1 and float(h[1]) > x0:
			out.append([x, float(h[0]) - 0.1])
			x = float(h[1]) + 0.1
	out.append([x, x1])
	return out


# ---------------------------------------------------------------- stones laid by hand

const ROCK := [Color(0.60, 0.565, 0.50), Color(0.555, 0.535, 0.495), Color(0.61, 0.55, 0.455), Color(0.50, 0.485, 0.46), Color(0.565, 0.505, 0.425), Color(0.52, 0.525, 0.52)]


# A field stone in a wall: `poly` its outline (fr: x along, y up, z out of the wall), its face `out` proud of z 0 and `belly` more in
# its middle, its edge `sink` behind, rounded over `inset`.
static func _cobble(b: SW.Bag, fr: Transform3D, poly: Array, out: float, sink: float, inset: float, belly: float, col: Color, seed: float) -> void:
	var m := poly.size()
	var c := Vector2.ZERO
	for p: Vector2 in poly:
		c += p / m
	var tilt := Vector2(_h(seed, 1.0) - 0.5, _h(seed, 2.0) - 0.5) * 0.09
	var g := [[], []]
	for i in m:
		var p: Vector2 = poly[i]
		var way := (p - c).normalized()
		var q := p.move_toward(c, minf(inset * (0.75 + 0.6 * _h(seed + i, 3.0)), p.distance_to(c) * 0.5))
		g[0].append([Vector3(p.x, p.y, -sink), Vector3(way.x * 0.9, way.y * 0.9, 0.45).normalized(), _c(col, 0.75), Vector2(0.75, 0.0)])
		g[1].append([Vector3(q.x, q.y, out + (q - c).dot(tilt)), Vector3(way.x * 0.42, way.y * 0.42, 1.0).normalized(), _c(col, 0.72), Vector2(0.08, 0.0)])
	var mid := [Vector3(c.x, c.y, out + belly), Vector3(-tilt.x, -tilt.y, 1.0).normalized(), _c(col, 1.0), Vector2(0.0, 0.0)]
	for i in m:
		var j := (i + 1) % m
		b.quad(fr, g[0][i], g[1][i], g[1][j], g[0][j], seed)
		b.tri(fr, g[1][i], mid, g[1][j], seed)


# Four corners (left foot, right foot, right head, left head) as a stone's outline, its corners knocked off.
static func _knock(q: Array, seed: float, few := false) -> Array:
	var out := []
	for i in 4:
		var p: Vector2 = q[i]
		var a: Vector2 = q[(i + 3) % 4]
		var c: Vector2 = q[(i + 1) % 4]
		var d := minf(p.distance_to(a), p.distance_to(c))
		if _h(seed + i, 6.0) < (0.4 if few else 0.22):
			out.append(p.lerp((a + c) * 0.5, 0.07))
			continue
		var big := 0.08 + 0.3 * _h(seed + i, 4.0)
		out.append(p.move_toward(a, d * big * (0.6 + 0.9 * _h(seed + i, 5.0))))
		out.append(p.move_toward(c, d * big * (0.6 + 0.9 * _h(seed + i, 7.0))))
	return out


# A field of stones on fr between x0(y) and x1(y), in the beds ys (their joints wander, no two stones one width).
static func _rubble(b: SW.Bag, fr: Transform3D, x0: Callable, x1: Callable, ys: Array, wide: float, seed: float, pick := ROCK, wave := 0.016) -> void:
	const J := 0.005
	var bed := func(i: int, x: float) -> float:
		return float(ys[i]) + (0.0 if i == 0 or i == ys.size() - 1 else (_wave(x * 3.1 + i * 5.0, seed) - 0.5) * 2.0 * wave)
	for i in ys.size() - 1:
		var ym := (float(ys[i]) + float(ys[i + 1])) * 0.5
		var a: float = x0.call(ym)
		var c: float = x1.call(ym)
		if c - a < 0.05:
			continue
		var n := maxi(1, roundi((c - a) / wide + (_h(i, seed) - 0.5) * 0.8))
		var cuts := [a]
		for j in range(1, n):
			cuts.append(lerpf(a, c, (j + (_h(i * 7 + j, seed) - 0.5) * 0.62) / n))
		cuts.append(c)
		for j in n:
			var l0 := 0.0 if j == 0 else (_h(i * 7 + j, seed + 1.0) - 0.5) * 0.075
			var r0 := 0.0 if j == n - 1 else (_h(i * 7 + j + 1, seed + 1.0) - 0.5) * 0.075
			var xl: float = cuts[j]
			var xr: float = cuts[j + 1]
			var s := seed * 13.0 + i * 11.0 + j * 1.7
			var q := [Vector2(xl - l0 + J, (bed.call(i, xl) as float) + J), Vector2(xr - r0 - J, (bed.call(i, xr) as float) + J),
					Vector2(xr + r0 - J, (bed.call(i + 1, xr) as float) - J), Vector2(xl + l0 + J, (bed.call(i + 1, xl) as float) - J)]
			var col: Color = pick[int(_h(s, 9.0) * pick.size()) % pick.size()]
			col = col.lightened(0.10 * _h(s, 10.0)).darkened(0.12 * _h(s, 11.0))
			if (q[2] as Vector2).y - (q[1] as Vector2).y > 0.24 and _h(s, 12.0) > 0.62:   # (two thin ones, one on the other)
				var t := 0.42 + 0.16 * _h(s, 13.0)
				var ml: Vector2 = (q[0] as Vector2).lerp(q[3], t)
				var mr: Vector2 = (q[1] as Vector2).lerp(q[2], t + 0.08 * (_h(s, 14.0) - 0.5))
				_cobble(b, fr, _knock([q[0], q[1], mr - Vector2(0, J), ml - Vector2(0, J)], s, true), 0.002, 0.016, 0.017, 0.006, col, fposmod(s * 0.618, 1.0))
				_cobble(b, fr, _knock([ml + Vector2(0, J), mr + Vector2(0, J), q[2], q[3]], s + 0.5, true), 0.0, 0.016, 0.017, 0.005, col.darkened(0.08), fposmod(s * 0.618 + 0.3, 1.0))
			else:
				_cobble(b, fr, _knock(q, s), 0.004 * _h(s, 15.0), 0.016, 0.02, 0.008, col, fposmod(s * 0.618, 1.0))


# A corner stone, turning a chimney's or a tomb's corner: at `foot` (on the arris), `long` along u and `short` along w, its two
# faces looking along nu (over u) and nw (over w), between y0 and y1.
static func _quoin(b: SW.Bag, foot: Vector3, u: Vector3, w: Vector3, long: float, short: float, y0: float, y1: float, col: Color, seed: float, o := {}) -> void:
	var nu := -w
	var nw := -u
	var out: float = o.get("out", 0.003)
	var sink: float = o.get("sink", 0.016)
	var inset: float = o.get("inset", 0.018)
	var r: float = o.get("r", 0.022) * (0.7 + 0.7 * _h(seed, 1.0))
	var up := Vector3.UP
	var cols := [[u * long, nu * -sink, (nu * 0.45 + u * 0.9).normalized(), 0.7, 0.7], [u * (long - inset), nu * out, (nu + u * 0.35).normalized(), 0.75, 0.05], [u * r, nu * out, nu, 0.9, 0.0],
			[u * r * 0.32 + w * r * 0.32, (nu + nw) * out * 0.7, (nu + nw).normalized(), 0.0, 0.0],
			[w * r, nw * out, nw, 0.9, 0.0], [w * (short - inset), nw * out, (nw + w * 0.35).normalized(), 0.75, 0.05], [w * short, nw * -sink, (nw * 0.45 + w * 0.9).normalized(), 0.7, 0.7]]
	var dip := (_h(seed, 2.0) - 0.5) * 0.02
	var rows := [[y0, true, -1.0], [y0 + inset, false, 0.0], [y1 - inset, false, 0.0], [y1, true, 1.0]]
	var g := []
	for rw: Array in rows:
		var line := []
		for i in cols.size():
			var e: Array = cols[i]
			var off: Vector3 = e[1]
			if rw[1]:   # (its bed joints: as deep as the mortar)
				var c := (r + sink) * 0.5 - 0.15 * absf(r - sink) - r * 0.32   # (the corner between them, never dished)
				off = [nu * -sink, nu * -sink, nu * -sink, (u + w) * c, nw * -sink, nw * -sink, nw * -sink][i]
			var y: float = rw[0] + dip * (0.0 if rw[1] else (1.0 if i < 3 else -1.0) * 0.3)
			var n: Vector3 = e[2]
			if rw[2] != 0.0:
				n = (n * 0.55 + up * float(rw[2])).normalized()
			else:
				n = (n + up * (0.25 if y > (y0 + y1) * 0.5 else -0.25)).normalized()
			line.append([foot + (e[0] as Vector3) + off + up * y, n, _c(col, 0.75 if rw[1] else float(e[3])), Vector2(0.7 if rw[1] else float(e[4]), 0.0)])
		g.append(line)
	for i in 3:
		for j in cols.size() - 1:
			b.quad(Transform3D(), g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], seed)


# ---------------------------------------------------------------- 144: the chimney breast upstairs

static func _tv_chimney(k: Dictionary) -> void:
	var TV: GDScript = load("res://scripts/tavern.gd")
	var bx: float = TV.BREAST[0]
	var dp: float = TV.BREAST[1] - bx
	var z0: float = TV.BREAST[2]
	var z1: float = TV.BREAST[3]
	var H: float = TV.CEIL2 - TV.F2
	var o := Vector3(bx, TV.F2, z0)
	var W := z1 - z0
	const M := 0.013
	var mort := Color(0.63, 0.585, 0.5)
	# the mortar, a little behind the stones on its three sides
	var mb := func(q: Array, n: Vector3) -> void:
		_flat(k, "i_stone", q, n, Vector3.UP, _c(mort, 1.0), 0.2, Vector2(0.22, 0.0), 2.0)
	mb.call([o + Vector3(M, 0, M), o + Vector3(M, 0, W - M), o + Vector3(M, H, W - M), o + Vector3(M, H, M)], Vector3.LEFT)
	mb.call([o + Vector3(M, 0, M), o + Vector3(dp, 0, M), o + Vector3(dp, H, M), o + Vector3(M, H, M)], Vector3.FORWARD)
	mb.call([o + Vector3(M, 0, W - M), o + Vector3(dp, 0, W - M), o + Vector3(dp, H, W - M), o + Vector3(M, H, W - M)], Vector3.BACK)
	var b := _b(k, "i_stone", 1.0)
	# the corner stones, long and short by turns, and the beds they set
	var ys := [0.0]
	while float(ys[-1]) < H - 0.4:
		ys.append(float(ys[-1]) + 0.235 + 0.085 * _h(ys.size(), 3.3))
	ys.append(H)
	var hold := []
	for i in ys.size() - 1:
		var fl := i % 2 == 0
		var e := []
		for s in 2:
			var long := (0.40 if fl != (s == 1) else 0.235) + 0.05 * (_h(i * 2 + s, 4.4) - 0.5)
			var short := (0.215 if fl != (s == 1) else 0.36) + 0.04 * (_h(i * 2 + s, 5.4) - 0.5)
			var col: Color = Color(0.635, 0.6, 0.53).lerp(ROCK[(i * 3 + s * 2) % ROCK.size()], 0.35)
			b.grain = 0.0
			_quoin(b, o + Vector3(0, 0, W * s), Vector3(0, 0, 1.0 - 2.0 * s), Vector3.RIGHT, long, short, float(ys[i]) + 0.006, float(ys[i + 1]) - 0.006, col.lightened(0.05 * _h(i, s)), _h(i * 2 + s, 7.0))
			e.append([long, short])
		hold.append(e)
	b.grain = 1.0
	var row := func(y: float) -> int:
		for i in ys.size() - 1:
			if y < float(ys[i + 1]):
				return i
		return ys.size() - 2
	# field stones between them, on the front and on both cheeks
	_rubble(b, Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), o), func(y: float) -> float: return hold[row.call(y)][0][0], func(y: float) -> float: return W - float(hold[row.call(y)][1][0]), ys, 0.34, 2.0)
	_rubble(b, Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), o + Vector3(dp, 0, 0)), func(_y: float) -> float: return 0.0, func(y: float) -> float: return dp - float(hold[row.call(y)][0][1]), ys, 0.36, 5.0)
	_rubble(b, Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK), o + Vector3(0, 0, W)), func(y: float) -> float: return float(hold[row.call(y)][1][1]), func(_y: float) -> float: return dp, ys, 0.36, 8.0)


# ---------------------------------------------------------------- 145: the beds

static func _tv_beds(k: Dictionary, look: int) -> void:
	var TI: GDScript = load("res://scripts/tavern_inside.gd")
	var TV: GDScript = load("res://scripts/tavern.gd")
	for i in 2:
		var bd: Array = TI.BEDS[i]
		var sg := 1.0 if i == 0 else -1.0
		var o := Vector3((float(bd[0]) + float(bd[1])) * 0.5, TV.F2, bd[2] if i == 0 else bd[3])
		var hw: float = (float(bd[1]) - float(bd[0])) * 0.5
		var L: float = float(bd[3]) - float(bd[2])
		var at := func(x: float, y: float, z: float) -> Vector3: return o + Vector3(x, y, z * sg)
		var sd := 3.0 + i * 20.0
		# the frame: corner posts with worn heads, rails, a headboard of two boards under a shaped one, a footboard
		for sx: float in [-1.0, 1.0]:
			for e: Array in [[0.04, 1.0], [L - 0.04, 0.6]]:
				var p: Vector3 = at.call(sx * (hw - 0.04), float(e[1]) - 0.03, e[0])
				_bar(k, p - Vector3.UP * (float(e[1]) - 0.03), p, Vector3.BACK, 0.08, 0.08, OAK_D, sd + sx + float(e[1]) * 3.0, {"r": 0.012, "skip": 48})
				for q in 4:   # (its head: four slopes to a blunt point)
					var n := Vector3(0, 0, 1).rotated(Vector3.UP, PI * 0.5 * q)
					var s := Vector3(1, 0, 0).rotated(Vector3.UP, PI * 0.5 * q)
					_flat(k, "x_oak", [p + n * 0.041 - s * 0.041, p + n * 0.041 + s * 0.041, p + Vector3.UP * 0.03 + n * 0.004 + s * 0.004, p + Vector3.UP * 0.03 + n * 0.004 - s * 0.004], (n * 0.6 + Vector3.UP).normalized(), s, _c(OAK_D, 0.8), 0.3 + 0.1 * q)
			_bar(k, at.call(sx * (hw - 0.04), 0.3, 0.08), at.call(sx * (hw - 0.04), 0.3, L - 0.08), Vector3(sx, 0, 0), 0.16, 0.04, OAK, sd + 5.0 + sx, {"skip": 48, "r": 0.008})
		for e: Array in [[0.505, 0.15], [0.658, 0.15], [0.832, 0.19]]:
			_bar(k, at.call(-hw + 0.08, e[0], 0.04), at.call(hw - 0.08, e[0], 0.04), Vector3(0, 0, sg), e[1], 0.03, OAK.darkened(0.05 * _h(float(e[0]) * 9.0, sd)), sd + float(e[0]) * 20.0, {"skip": 48, "r": 0.005})
		_bar(k, at.call(-hw + 0.08, 0.42, L - 0.04), at.call(hw - 0.08, 0.42, L - 0.04), Vector3(0, 0, -sg), 0.3, 0.03, OAK, sd + 11.0, {"skip": 48, "r": 0.007})
		# the straw tick, bulging over the rails; seen at the head and between blanket and rail
		var flip := sg < 0.0
		_sheet(k, "i_wool", 3, 6, func(s: float, t: float) -> Vector3:
			var x := (t * 2.0 - 1.0)
			var e := pow(absf(x), 5.0)
			return at.call(x * (hw - 0.062), 0.497 - 0.13 * e + 0.006 * sin(t * 19.0 + s * 4.0), lerpf(0.082, 0.62, s) + 0.0),
			func(s: float, t: float) -> Array: return [Color(0.80, 0.735, 0.58, 1.0 - 0.6 * absf(t * 2.0 - 1.0) ** 4), Vector2((t - 0.5) * 1.05, s * 0.54)], 0.31 + 0.3 * i, flip, 2.0)
		# the blanket: flat over the bed, over both rails and down their outer sides, its hem hanging unevenly
		var col: Color = TV_BLANKET[look]
		var reach := func(s: float, side: float) -> float: return 0.135 + 0.045 * _wave(s * 5.0 + side * 9.0, sd) + 0.02 * sin(s * 17.0 + side)
		var path := func(s: float, t: float, z0: float, z1: float, lift: float) -> Vector3:
			var x := t * 2.0 - 1.0
			var sx := signf(x)
			var d := absf(x) * (0.47 + 0.118 + 0.17)
			var z := lerpf(z0, z1, s)
			var bump := 0.007 * sin(z * 11.0 + x * 3.0 + sd) * (1.0 - absf(x)) + 0.006 * sin(x * 7.0 - z * 5.0)
			if d < 0.47:
				return at.call(sx * d, 0.532 + lift + bump, z)
			if d < 0.588:
				var a := (d - 0.47) / 0.075
				return at.call(sx * (0.47 + sin(a) * (0.0735 + lift)), 0.532 - 0.075 + cos(a) * (0.075 + lift) + bump * (1.0 - a / 1.571), z)
			var f := (d - 0.588) / 0.17
			var fold: float = 0.004 * sin(z * 23.0 + sx * 2.0 + sd) * f
			return at.call(sx * (0.5435 + lift + fold), 0.457 - f * (reach.call(z, sx) as float), z)
		_sheet(k, "i_wool", 9, 14, func(s: float, t: float) -> Vector3:
			var p: Vector3 = path.call(s, t, 0.64, L - 0.098, 0.0)
			if s > 0.93:   # (tucked down at the foot)
				p.y -= 0.05 * (s - 0.93) / 0.07
			return p,
			func(s: float, t: float) -> Array: return [_c(col, 1.0 - 0.75 * maxf(0.0, absf(t * 2.0 - 1.0) - 0.8) * 5.0 * 0.6), Vector2((t - 0.5) * 1.516, lerpf(0.0, L - 0.7, s))], 0.12 + 0.3 * i, flip, 0.0)
		# the sheet turned back over its edge
		_sheet(k, "i_wool", 4, 14, func(s: float, t: float) -> Vector3:
			var z: float = [0.50, 0.535, 0.6, 0.71, 0.742][roundi(s * 4.0)] if absf(s * 4.0 - roundf(s * 4.0)) < 0.001 else lerpf(0.50, 0.742, s)
			var up: float = [-0.03, 0.008, 0.019, 0.015, 0.003][roundi(s * 4.0)] if absf(s * 4.0 - roundf(s * 4.0)) < 0.001 else 0.014 * sin(s * PI)
			var p: Vector3 = path.call(0.0, t, z + 0.006 * sin(t * 15.0 + sd), z, maxf(up, 0.0))
			p.y += minf(up, 0.0)
			return p,
			func(s: float, t: float) -> Array: return [Color(0.90, 0.875, 0.815, 1.0 - 0.7 * maxf(0.0, absf(s * 2.0 - 1.0) - 0.75) * 2.0), Vector2((t - 0.5) * 1.5, s * 0.27)], 0.77, flip, 1.0)
		# the pillow, a head's hollow in it, its corners drawn out
		var pw := hw - 0.15
		var pil := func(a: float, c: float) -> Vector3:   # (a, c -1..1)
			var e := maxf(absf(a), absf(c))
			var full := pow(maxf(0.0, 1.0 - pow(absf(a), 4.5)), 0.45) * pow(maxf(0.0, 1.0 - pow(absf(c), 3.0)), 0.5)
			var dent := 0.028 * exp(-(a * a * 7.0 + (c - 0.1) * (c - 0.1) * 3.5))
			var pull := 1.0 - 0.045 * (1.0 - absf(a) * absf(c)) * smoothstep(0.6, 1.0, e)
			return at.call(a * pw * pull, 0.505 + 0.092 * full - dent + 0.004 * sin(a * 9.0 + c * 4.0), 0.32 + c * 0.165 * pull)
		_sheet(k, "i_wool", 6, 10, func(s: float, t: float) -> Vector3:
			return pil.call(sin((t * 2.0 - 1.0) * PI * 0.5), sin((s * 2.0 - 1.0) * PI * 0.5)),
			func(s: float, t: float) -> Array: return [Color(0.93, 0.905, 0.845, 0.55 if (s < 0.01 or s > 0.99 or t < 0.01 or t > 0.99) else 1.0), Vector2(t * 0.8, s * 0.34)], 0.5 + 0.2 * i, flip, 1.0)
		# the chest at its foot: dovetailed boards, a molded lid, iron straps over it, a hasp
		var ch: Array = TI.CHESTS[i]
		var c0 := Vector3(ch[0], TV.F2, ch[2])
		var c1 := Vector3(ch[1], TV.F2 + 0.42, ch[3])
		var mid := (c0 + c1) * 0.5
		for f: float in [-1.0, 1.0]:
			for j in 2:
				var y0 := lerpf(0.0, 0.42, j * 0.5)
				var zz := mid.z + f * ((c1.z - c0.z) * 0.5 - 0.012)
				_bar(k, Vector3(c0.x, TV.F2 + y0 + 0.105, zz), Vector3(c1.x, TV.F2 + y0 + 0.105, zz), Vector3(0, 0, f), 0.208, 0.024, OAK.darkened(0.08 * j), sd + 30.0 + j + f, {"skip": 4, "r": 0.004})
				var xx := mid.x + f * ((c1.x - c0.x) * 0.5 - 0.0158)
				_bar(k, Vector3(xx, TV.F2 + y0 + 0.105, c0.z + 0.02), Vector3(xx, TV.F2 + y0 + 0.105, c1.z - 0.02), Vector3(f, 0, 0), 0.206, 0.0235, OAK.darkened(0.1 - 0.06 * j), sd + 40.0 + j + f, {"skip": 4 + 48, "r": 0.004})
		_bar(k, Vector3(c0.x - 0.01, TV.F2 + 0.46, mid.z), Vector3(c1.x + 0.01, TV.F2 + 0.46, mid.z), Vector3.UP, c1.z - c0.z + 0.02, 0.08, OAK_D, sd + 50.0, {"r": 0.012, "seg": 2})


# ---------------------------------------------------------------- 146: what was drawn as striped blocks

# A turned baluster `h` tall, its foot at `at`: a square block at either end, a long vase between two beads.
static func _baluster(k: Dictionary, at: Vector3, h: float, top_cut: float, col: Color, seed: float) -> void:
	var b := _b(k, "h_wood")
	const R := 0.0195
	var lo := 0.095
	var hi := h - 0.10
	for e: Array in [[0.0, lo], [hi, h]]:
		for i in 4:
			var n := Vector3(0, 0, 1).rotated(Vector3.UP, PI * 0.5 * i)
			var s := Vector3(1, 0, 0).rotated(Vector3.UP, PI * 0.5 * i)
			var q := []
			for c: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 1)]:
				q.append([at + s * c.x * R + n * R + Vector3.UP * lerpf(e[0], e[1], c.y), (n + s * c.x * 0.16).normalized(), _c(col, 0.8), Vector2(lerpf(e[0], e[1], c.y) + seed * 5.0, c.x * R + 0.05 * i)])
			b.quad(Transform3D(), q[0], q[1], q[2], q[3], seed)
		# (the block's shoulder)
		var y: float = lo if float(e[0]) == 0.0 else hi
		var up := Vector3.UP if float(e[0]) == 0.0 else Vector3.DOWN
		var q := []
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			q.append([at + Vector3(c.x * R, y, c.y * R), up, _c(col, 0.5), Vector2(-100.0 + c.x * R, c.y * R)])
		b.quad(Transform3D(), q[0], q[1], q[2], q[3], seed)
	var L := hi - lo
	_turn(k, "h_wood", Transform3D(Basis(), at + Vector3.UP * lo), [[0.0185, 0.01, 0.2], [0.0115, 0.034, 0.8], [0.0195, L * 0.27, 0.7], [0.0105, L - 0.045, 0.9], [0.0175, L - 0.022, 0.2], [0.0125, L, 0.6]], 6, col, seed, {"wood": true})


static func _tv_stair(k: Dictionary) -> void:
	var TV: GDScript = load("res://scripts/tavern.gd")
	const RAIL := 0.92
	var x: float = TV.SX1 - 0.07
	for i in range(1, TV.ST_N + 1):
		for f: float in [0.3, 0.75]:
			if i == 1 and f < 0.5:
				continue   # (the newel stands there)
			var z: float = TV.ST_Z - TV.ST_RUN * (i - 1) - TV.ST_RUN * f
			var y0: float = TV.FY + TV._rise() * i
			_baluster(k, Vector3(x, y0, z), TV.nose(z) + RAIL - 0.022 - y0, 0.0, OAK_D.lerp(OAK, _h(i, f)), _h(i, f + 3.0))
	# the handrail: a rounded grip on a square fillet
	var nw: Vector3 = TV.newel()
	var a := Vector3(nw.x, TV.nose(nw.z) + RAIL, nw.z)
	var c := Vector3(nw.x, TV.nose(TV.ST_TOP + 0.05) + RAIL, TV.ST_TOP + 0.05)
	var up := (c - a).normalized().cross(Vector3.LEFT).normalized()
	if up.y < 0.0:
		up = -up
	var end := []   # (the handrail's upper end)
	for p: Vector2 in [Vector2(-0.024, -0.03), Vector2(0.024, -0.03), Vector2(0.04, -0.005), Vector2(0.039, 0.012), Vector2(0.024, 0.028), Vector2(-0.024, 0.028), Vector2(-0.039, 0.012), Vector2(-0.04, -0.005)]:
		end.append(c + Vector3.RIGHT * p.x + up * p.y)
	_flat(k, "x_oak", end, (c - a).normalized(), Vector3.RIGHT, _c(OAK_D, 0.8), 0.3, Vector2(100.0, 0.0))
	_mould(k, "x_oak", a, c, Vector3.RIGHT, up, [[-0.024, -0.03], [0.024, -0.03], [0.026, -0.012], [0.04, -0.005, 0.6], [0.039, 0.012, 0.3], [0.024, 0.028, 0.0], [0.0, 0.0325, 0.0], [-0.024, 0.028, 0.0], [-0.039, 0.012, 0.3], [-0.04, -0.005, 0.6], [-0.026, -0.012], [-0.024, -0.03]], OAK_D, 1.3, {"side": 1.0})
	# the newel: a square foot, a turned shaft, a ball on a neck
	_bar(k, nw, nw + Vector3.UP * 0.27, Vector3.BACK, 0.13, 0.13, OAK_D, 4.0, {"r": 0.014, "skip": 16})
	_turn(k, "h_wood", Transform3D(Basis(), nw + Vector3.UP * 0.27), [[0.062, 0.006, 0.2], [0.043, 0.035, 0.9], [0.053, 0.13, 0.8], [0.052, 0.22, 0.8], [0.04, 0.52, 1.0], [0.058, 0.55, 0.2], [0.058, 0.575, 0.2], [0.066, 0.6, 0.5], [0.066, 0.72, 0.5], [0.058, 0.735, 0.3], [0.03, 0.748, 0.9], [0.052, 0.782, 0.6], [0.049, 0.822, 0.3], [0.0, 0.85, 0.2]], 11, OAK_D, 0.61, {"wood": true})


# A leg, a foot or a head of a trestle; a bench; a table's top.
static func _tv_tables(k: Dictionary) -> void:
	var TI: GDScript = load("res://scripts/tavern_inside.gd")
	var TV: GDScript = load("res://scripts/tavern.gd")
	var fy: float = TV.FY
	var j := 0
	for t: Array in TI.TABLES:
		var c := Vector3(t[0], fy, t[1])
		var ax := Vector3.RIGHT if t[2] else Vector3.BACK
		var ac := Vector3.BACK if t[2] else Vector3.RIGHT
		var U := Vector3.UP
		for n in 3:
			var o := ac * (n - 1) * 0.267
			var l := 0.8 - 0.006 * _h(n, j)
			_bar(k, c + o + U * 0.735 - ax * l, c + o + U * 0.735 + ax * l, U, 0.264, 0.05, OAK.lightened(0.05 + 0.04 * n), 60.0 + j * 10 + n, {"top": true, "r": 0.008, "seg": 2})
		for sg: float in [-1.0, 1.0]:
			var e := c + ax * sg * 0.6
			_foot(k, e, ac, ax, 0.35, 0.08, 70.0 + j * 4 + sg)
			_bar(k, e + U * 0.06, e + U * 0.665, ax * sg, 0.10, 0.07, OAK, 80.0 + j * 4 + sg, {"r": 0.014, "skip": 48})
			_bar(k, e + U * 0.68 - ac * 0.31, e + U * 0.68 + ac * 0.31, U, 0.08, 0.06, OAK_D, 90.0 + j * 4 + sg, {"r": 0.012, "skip": 1})
		_bar(k, c - ax * 0.68 + U * 0.3, c + ax * 0.68 + U * 0.3, U, 0.045, 0.085, OAK_D, 100.0 + j, {"r": 0.007})   # (the stretcher, through both legs)
		for sg: float in [-1.0, 1.0]:
			_bench(k, c + ac * sg * 0.6, ax, ac, 0.75, 0.3, 0.6, 110.0 + j * 10 + sg)
		j += 1
	# the small table by the hearth: a rail between its legs all round
	var c3 := Vector3(TI.T3.x, fy, TI.T3.z)
	for n in 3:
		_bar(k, c3 + Vector3(-0.4, 0.735, (n - 1) * 0.267), c3 + Vector3(0.4, 0.735, (n - 1) * 0.267), Vector3.UP, 0.264, 0.05, OAK.lightened(0.06 * _h(n, 2.0)), 130.0 + n, {"top": true, "r": 0.008, "seg": 2})
	for i in 4:
		var d := Vector3(1, 0, 1).rotated(Vector3.UP, PI * 0.5 * i)
		_bar(k, c3 + d * 0.32, c3 + d * 0.32 + Vector3.UP * 0.71, Vector3.BACK, 0.06, 0.06, OAK_D, 140.0 + i, {"r": 0.009, "skip": 32})
		var n := Vector3(0, 0, 1).rotated(Vector3.UP, PI * 0.5 * i)
		var s := Vector3(1, 0, 0).rotated(Vector3.UP, PI * 0.5 * i)
		_bar(k, c3 + n * 0.325 - s * 0.29 + Vector3.UP * 0.655, c3 + n * 0.325 + s * 0.29 + Vector3.UP * 0.655, n, 0.11, 0.022, OAK, 150.0 + i, {"r": 0.005, "skip": 1 + 48} if i < 0 else {"r": 0.005, "skip": 48 + 8 if absf(s.cross(n).y) < 0.0 else 48})
	for sx: float in [-0.75, 0.75]:   # (its stools: a turned seat, dished, on three splayed legs)
		var s := c3 + Vector3(sx, 0, 0)
		var b := _b(k, "x_oak")
		var ring := func(r: float, y: float, al: float, lean: Vector2, i: int) -> Array:
			var a := TAU * i / 14.0
			var d := Vector3(cos(a), 0, sin(a))
			return [s + d * r + Vector3.UP * y, (d * lean.x + Vector3.UP * lean.y).normalized(), _c(OAK, al), Vector2(3.0 + d.x * r, d.z * r)]
		for i in 14:
			b.quad(Transform3D(), ring.call(0.148, 0.44, 0.8, Vector2(0.6, -0.8), i), ring.call(0.17, 0.455, 0.6, Vector2(1, 0), i), ring.call(0.17, 0.455, 0.6, Vector2(1, 0), i + 1), ring.call(0.148, 0.44, 0.8, Vector2(0.6, -0.8), i + 1), 0.37)
			b.quad(Transform3D(), ring.call(0.17, 0.455, 0.6, Vector2(1, 0), i), ring.call(0.162, 0.48, 0.0, Vector2(0.55, 0.8), i), ring.call(0.162, 0.48, 0.0, Vector2(0.55, 0.8), i + 1), ring.call(0.17, 0.455, 0.6, Vector2(1, 0), i + 1), 0.37)
			b.quad(Transform3D(), ring.call(0.162, 0.48, 0.0, Vector2(0.55, 0.8), i), ring.call(0.12, 0.478, 1.0, Vector2(-0.12, 1), i), ring.call(0.12, 0.478, 1.0, Vector2(-0.12, 1), i + 1), ring.call(0.162, 0.48, 0.0, Vector2(0.55, 0.8), i + 1), 0.37)
			b.tri(Transform3D(), ring.call(0.12, 0.478, 1.0, Vector2(-0.12, 1), i), [s + Vector3.UP * 0.474, Vector3.UP, _c(OAK, 1.0), Vector2(3.0, 0.0)], ring.call(0.12, 0.478, 1.0, Vector2(-0.12, 1), i + 1), 0.37)
			if i > 0 and i < 13:
				b.tri(Transform3D(), ring.call(0.148, 0.44, 0.8, Vector2(0, -1), 0), ring.call(0.148, 0.44, 0.8, Vector2(0, -1), i), ring.call(0.148, 0.44, 0.8, Vector2(0, -1), i + 1), 0.37)
		for a in 3:
			var d := Vector3(cos(TAU * a / 3.0), 0, sin(TAU * a / 3.0))
			var p0 := s + d * 0.15
			var p1 := s + d * 0.095 + Vector3.UP * 0.445
			_turn(k, "h_wood", SW._axis(p0, (p1 - p0).normalized()), [[0.015, 0.0, 0.3], [0.023, 0.2, 0.9], [0.017, p0.distance_to(p1), 0.9]], 6, OAK_D, 0.2 * a + 0.1, {"wood": true})
	# the bench on the landing, the peg rail by the doors, the kitchen's shelves
	_bench(k, Vector3(-2.2, TV.F2, 3.51), Vector3.RIGHT, Vector3.BACK, 0.7, 0.38, 0.58, 160.0)
	var px: float = TV.P1_X - 0.06
	_bar(k, Vector3(px - 0.0125, TV.F2 + 1.7, -0.8), Vector3(px - 0.0125, TV.F2 + 1.7, 0.8), Vector3.LEFT, 0.10, 0.025, OAK, 170.0, {"skip": 4, "r": 0.007, "seg": 2})
	for n in 5:
		var p0 := Vector3(px - 0.024, TV.F2 + 1.7, -0.6 + n * 0.3)
		_turn(k, "h_wood", SW._axis(p0, Vector3(-0.105, 0.042, 0).normalized()), [[0.0125, 0.0, 0.8], [0.0115, 0.075, 0.9], [0.017, 0.095, 0.3], [0.0, 0.114, 0.2]], 7, Color(0.70, 0.545, 0.37), 0.15 * n, {"wood": true})   # (paler: hands and hats keep them clean)
	for y: float in [0.5, 1.0, 1.5]:
		_bar(k, Vector3(-4.585, fy + y - 0.015, -3.585), Vector3(-4.585, fy + y - 0.015, -1.965), Vector3.UP, 0.33, 0.03, OAK, 180.0 + y, {"skip": 48, "r": 0.006})
	for z: float in [-3.585, -1.965]:
		_bar(k, Vector3(-4.585, fy, z), Vector3(-4.585, fy + 1.6, z), Vector3(0, 0, signf(z + 2.7)), 0.33, 0.03, OAK_D, 185.0 + z, {"r": 0.006, "skip": 16})


# A sledge foot: arched underneath, its ends sloped off.
static func _foot(k: Dictionary, at: Vector3, along: Vector3, side: Vector3, half: float, wide: float, seed: float, bucket := "x_oak", col := OAK_D, high := 1.0) -> void:
	var b := _b(k, bucket)
	var line := [Vector2(-half, 0.0), Vector2(-half, 0.032), Vector2(-half * 0.62, 0.068), Vector2(half * 0.62, 0.068), Vector2(half, 0.032), Vector2(half, 0.0), Vector2(half * 0.68, 0.0), Vector2(half * 0.5, 0.018), Vector2(-half * 0.5, 0.018), Vector2(-half * 0.68, 0.0)]
	var sd := fposmod(seed * 0.618, 0.98)
	var put := func(p: Vector2, s: float, n: Vector3, v: float) -> Array: return [at + along * p.x + Vector3.UP * p.y * high + side * s * wide * 0.5, n, _c(col, 0.95), Vector2(4.0 + 7.0 * sd + p.x, v)]
	for i in line.size():
		var p: Vector2 = line[i]
		var q: Vector2 = line[(i + 1) % line.size()]
		if p.y == 0.0 and q.y == 0.0:
			continue   # (what stands on the floor)
		var t := (q - p).normalized()
		var n := along * -t.y + Vector3.UP * t.x
		b.quad(Transform3D(), put.call(p, -1.0, n, 0.0), put.call(q, -1.0, n, 0.0), put.call(q, 1.0, n, wide), put.call(p, 1.0, n, wide), sd)
	for s: float in [-1.0, 1.0]:
		for tri: Array in [[0, 1, 9], [1, 2, 9], [9, 2, 8], [2, 3, 8], [8, 3, 7], [7, 3, 6], [3, 4, 6], [6, 4, 5]]:
			var q := []
			for i: int in tri:
				q.append(put.call(line[i], s, side * s, (line[i] as Vector2).y))
			b.tri(Transform3D(), q[0], q[1], q[2], sd)


# A plank bench: its seat's middle over `c`, legs let through it, each with a notch sawn in its foot.
static func _bench(k: Dictionary, c: Vector3, ax: Vector3, ac: Vector3, half: float, wide: float, legs: float, seed: float) -> void:
	var U := Vector3.UP
	_bar(k, c + U * 0.425 - ax * half, c + U * 0.425 + ax * half, U, wide, 0.05, OAK.darkened(0.04), seed, {"r": 0.010, "seg": 2, "top": true})
	var w := wide * 0.5 - 0.02
	var b := _b(k, "x_oak")
	for se: float in [-1.0, 1.0]:
		var e := c + ax * se * legs
		var line := [Vector2(-w, 0.0), Vector2(-w * 0.94, 0.405), Vector2(w * 0.94, 0.405), Vector2(w, 0.0), Vector2(w * 0.42, 0.0), Vector2(0.0, 0.095), Vector2(-w * 0.42, 0.0)]
		var sd := fposmod(seed * 0.618 + 0.2 * se, 0.98)
		var put := func(p: Vector2, s: float, n: Vector3, v: float) -> Array: return [e + ac * p.x + U * p.y + ax * s * 0.025, n, _c(OAK_D, 0.95), Vector2(3.0 + p.y + 7.0 * absf(sd), v)]
		for i in line.size():
			if i in [1, 3, 6]:
				continue   # (let into the seat; on the floor)
			var p: Vector2 = line[i]
			var q: Vector2 = line[(i + 1) % line.size()]
			var t := (q - p).normalized()
			var n := ac * -t.y + U * t.x
			b.quad(Transform3D(), put.call(p, -1.0, n, 0.0), put.call(q, -1.0, n, 0.0), put.call(q, 1.0, n, 0.05), put.call(p, 1.0, n, 0.05), sd)
		for s: float in [-1.0, 1.0]:
			for tri: Array in [[0, 1, 6], [1, 5, 6], [1, 2, 5], [2, 4, 5], [2, 3, 4]]:
				var q := []
				for i: int in tri:
					q.append(put.call(line[i], s, ax * s, (line[i] as Vector2).x))
				b.tri(Transform3D(), q[0], q[1], q[2], sd)
	_bar(k, c + U * 0.36 - ax * (legs - 0.02), c + U * 0.36 + ax * (legs - 0.02), U, 0.03, 0.07, OAK_D, seed + 4.0, {"r": 0.005, "skip": 48 + 1})


# ================================================================ shapes shared by the chapel, the cloister and the crypt

# A block of four sides about `at` (its foot), half hx by hz, turned by `bas`: rows [[inset, height, alpha?], ...] from the foot up, moldings
# as they come; then a level top ("top": false leaves it out). UV.x the dirt (`dirt`: height -> how much), UV.y what settles on top.
static func _tier(k: Dictionary, bucket: String, at: Vector3, bas: Basis, hx: float, hz: float, rows: Array, col: Color, seed: float, o := {}) -> void:
	var b := _b(k, bucket, o.get("kind", 0.0))
	var xf := Transform3D(bas, at)
	var dirt: Callable = o.get("dirt", Callable())
	var lies: float = o.get("lies", 0.0)
	var cut: int = o.get("cut", 1)
	var sides: int = o.get("sides", 15)
	var flush: int = o.get("flush", 0)   # (bits: 1 at its -x end, 2 at its +x end the edge isn't rounded in: another block goes on there)
	var ways := []
	for i in rows.size() - 1:
		var t := Vector2(float(rows[i + 1][0]) - float(rows[i][0]), float(rows[i + 1][1]) - float(rows[i][1])).normalized()
		ways.append(Vector2(t.y, t.x))   # (out, up)
	var line := []
	for i in rows.size():
		var al: float = rows[i][2] if rows[i].size() > 2 else 1.0
		var n0: Vector2 = ways[maxi(i - 1, 0)]
		var n1: Vector2 = ways[mini(i, ways.size() - 1)]
		if n0.dot(n1) > 0.45:
			line.append([rows[i][0], rows[i][1], (n0 + n1).normalized(), al, true])
		else:
			line.append([rows[i][0], rows[i][1], n0, al, false])
			line.append([rows[i][0], rows[i][1], n1, al, true])
	for s in 4:
		if sides & (1 << s) == 0:
			continue
		var out: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][s]
		var along: Vector3 = [Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT, Vector3.BACK][s]
		var ho := hz if s % 2 == 0 else hx
		var ha := hx if s % 2 == 0 else hz
		var g := []
		for i in cut + 1:
			var f := lerpf(-1.0, 1.0, float(i) / cut)
			var row := []
			for e: Array in line:
				var n := out * (e[2] as Vector2).x + Vector3.UP * (e[2] as Vector2).y
				var d: float = dirt.call(e[1]) if dirt.is_valid() else 0.0
				var up: float = maxf(0.0, (e[2] as Vector2).y) * lies
				var on := flush & (2 if (f > 0.0) == (s == 0) else 1) != 0 and s % 2 == 0
				row.append([out * (ho - float(e[0])) + along * f * (ha - (0.0 if on else float(e[0]))) + Vector3.UP * float(e[1]), n, _c(col, float(e[3]) * (0.55 if (i == 0 or i == cut) and cut > 2 else 1.0)), Vector2(d, up)])
			g.append(row)
		for i in cut:
			for j in line.size() - 1:
				if line[j][4]:
					b.quad(xf, g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], seed)
	if o.get("top", true):
		var e: Array = rows[rows.size() - 1]
		var q := []
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			q.append([Vector3(c.x * (hx - (0.0 if flush & (2 if c.x > 0.0 else 1) != 0 else float(e[0]))), e[1], c.y * (hz - float(e[0]))), Vector3.UP, _c(col, 1.0), Vector2(dirt.call(e[1]) if dirt.is_valid() else 0.0, lies)])
		b.quad(xf, q[0], q[1], q[2], q[3], seed)


# A flat outline (in fr's x and y, anticlockwise) standing `deep` thick, from z 0 back to -deep: its rim rounded in by `bev`, its
# face and (with "back") its back. uv: place -> Vector2, else metres; "tri" the face's triangles if it is not plain to cut.
static func _cutout(k: Dictionary, bucket: String, fr: Transform3D, pts: Array, deep: float, bev: float, col: Color, seed: float, o := {}) -> void:
	var b := _b(k, bucket, o.get("kind", 0.0))
	var m := pts.size()
	var uv: Callable = o.get("uv", func(p: Vector2, _e: float) -> Vector2: return Vector2(4.0 + p.y, p.x))
	var ins := []
	var ns := []
	for i in m:
		var a: Vector2 = pts[(i + m - 1) % m]
		var p: Vector2 = pts[i]
		var c: Vector2 = pts[(i + 1) % m]
		var n0 := Vector2((p - a).y, -(p - a).x).normalized()
		var n1 := Vector2((c - p).y, -(c - p).x).normalized()
		var n := (n0 + n1).normalized()
		ns.append([n0, n1, n])
		ins.append(p - n * bev / maxf(0.5, n.dot(n0)))
	var tris := Geometry2D.triangulate_polygon(PackedVector2Array(ins))
	for s: float in ([1.0, -1.0] if o.get("back", true) else [1.0]):
		var zf := 0.0 if s > 0.0 else -deep
		for i in range(0, tris.size(), 3):
			var q := []
			for j in 3:
				var p: Vector2 = ins[tris[i + j]]
				q.append([Vector3(p.x, p.y, zf), Vector3(0, 0, s), _c(col, 0.95), uv.call(p, 0.0)])
			b.tri(fr, q[0], q[1], q[2], seed)
		for i in m:
			var j := (i + 1) % m
			var sharp: bool = (ns[i][0] as Vector2).dot(ns[i][1]) < 0.3
			var sharp2: bool = (ns[j][0] as Vector2).dot(ns[j][1]) < 0.3
			var ni: Vector2 = ns[i][1] if sharp else ns[i][2]
			var nj: Vector2 = ns[j][0] if sharp2 else ns[j][2]
			var z1 := zf - s * bev
			b.quad(fr, [Vector3(ins[i].x, ins[i].y, zf), Vector3(ni.x * 0.3, ni.y * 0.3, s).normalized(), _c(col, 0.6), uv.call(ins[i], 0.0)],
					[Vector3(ins[j].x, ins[j].y, zf), Vector3(nj.x * 0.3, nj.y * 0.3, s).normalized(), _c(col, 0.6), uv.call(ins[j], 0.0)],
					[Vector3(pts[j].x, pts[j].y, z1), Vector3(nj.x, nj.y, s * 0.3).normalized(), _c(col, 0.0), uv.call(pts[j], bev)],
					[Vector3(pts[i].x, pts[i].y, z1), Vector3(ni.x, ni.y, s * 0.3).normalized(), _c(col, 0.0), uv.call(pts[i], bev)], seed)
			if s > 0.0:   # (the edge between the two rims)
				b.quad(fr, [Vector3(pts[i].x, pts[i].y, z1), Vector3(ni.x, ni.y, 0), _c(col, 0.7), uv.call(pts[i], bev)], [Vector3(pts[j].x, pts[j].y, z1), Vector3(nj.x, nj.y, 0), _c(col, 0.7), uv.call(pts[j], bev)],
						[Vector3(pts[j].x, pts[j].y, -deep + (bev if o.get("back", true) else 0.0)), Vector3(nj.x, nj.y, 0), _c(col, 0.7), uv.call(pts[j], deep)], [Vector3(pts[i].x, pts[i].y, -deep + (bev if o.get("back", true) else 0.0)), Vector3(ni.x, ni.y, 0), _c(col, 0.7), uv.call(pts[i], deep)], seed)


# A raised band along a line of places on fr's face (x, y; z out of it): a half-round `wide` across, `high` proud. "loop": closed.
static func _bead(k: Dictionary, bucket: String, fr: Transform3D, pts: Array, wide: float, high: float, col: Color, seed: float, o := {}) -> void:
	var b := _b(k, bucket, o.get("kind", 0.0))
	var m := pts.size()
	var loop: bool = o.get("loop", false)
	var uv: Vector2 = o.get("uv", Vector2.ZERO)
	var metres: bool = o.get("metres", false)
	var g := []
	var run := 0.0
	for i in m:
		var p: Vector2 = pts[i]
		var a: Vector2 = pts[(i + m - 1) % m] if loop or i > 0 else p
		var c: Vector2 = pts[(i + 1) % m] if loop or i < m - 1 else p
		if i > 0:
			run += p.distance_to(pts[i - 1])
		var t := ((p - a).normalized() + (c - p).normalized()).normalized()
		var n := Vector2(t.y, -t.x)
		var stretch := 1.0
		if (loop or (i > 0 and i < m - 1)) and p != a and c != p:
			stretch = 1.0 / maxf(0.45, absf(n.dot(Vector2((c - p).y, -(c - p).x).normalized())))
		var row := []
		for e: Array in ([[1.0, 0.0, 0.85, 0.5, 0.7], [0.0, 1.0, 0.0, 1.0, 0.1], [-1.0, 0.0, -0.85, 0.5, 0.7]] if o.get("lean", false) else
				[[1.0, 0.0, 0.9, 0.2, 0.7], [0.55, 0.8, 0.6, 0.8, 0.5], [0.0, 1.0, 0.0, 1.0, 0.1], [-0.55, 0.8, -0.6, 0.8, 0.5], [-1.0, 0.0, -0.9, 0.2, 0.7]]):
			var q := p + n * wide * 0.5 * float(e[0]) * stretch
			row.append([Vector3(q.x, q.y, high * float(e[1])), Vector3(n.x * float(e[2]), n.y * float(e[2]), e[3]).normalized(), _c(col, e[4]), Vector2(3.0 + run, wide * float(e[0]) * 0.6) if metres else uv + Vector2(0.45 * absf(float(e[0])), 0.0)])
		g.append(row)
	for i in (m if loop else m - 1):
		var j := (i + 1) % m
		for q in (g[0] as Array).size() - 1:
			b.quad(fr, g[i][q], g[j][q], g[j][q + 1], g[i][q + 1], seed)


static func _arc(c: Vector2, r: float, a0: float, a1: float, n: int) -> Array:
	var out := []
	for i in n + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / n))
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


# ================================================================ the chapel (147, 148)

const PEW := Color(0.47, 0.295, 0.17)
const PEW_D := Color(0.40, 0.245, 0.14)
const MARBLE := Color(0.90, 0.895, 0.89)
const CH_FLOOR := 0.15

static var _chapel: Array = []


static func chapel(root: Node3D) -> void:
	if _chapel.is_empty():
		var k := {}
		for z: float in [2.6, 1.3, 0.0, -1.3]:
			for sx: float in [-1.0, 1.0]:
				_pew(k, z, sx, z * 3.0 + sx + 20.0)
		var g := {}   # (the water: its own mesh, so no grime lies on it)
		_ch_font(k, g)
		_ch_stream(g)
		_chapel = [_mesh(k), _mesh(g)]
	_put(root, _chapel[0])
	_put(root, _chapel[1], true, "FinishWater")
	var w: MeshInstance3D = root.get_node("Finish/FinishWater")
	w.set_meta("no_grime", true)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# A pew, its seat's middle at z, on side sx of the aisle: the very boxes hollow_buildings.gd gives it to sit on and lean against.
# Shaped ends (a scooped arm, a rounded crest), the aisle's carved with a lancet and a rose; a framed back under a rounded rail.
static func _pew(k: Dictionary, z: float, sx: float, seed: float) -> void:
	const F := CH_FLOOR
	var xa := sx * 0.85
	var xw := sx * 3.0
	var x0 := minf(xa, xw)
	var x1 := maxf(xa, xw)
	var W := {"bucket": "h_wood"}
	var at := func(x: float, y: float, d: float) -> Vector3: return Vector3(x, F + y, z + d)
	# the ends: outline in (z, y) seen from +x (so x of the outline runs toward -z)
	var end := [Vector2(-0.278, 0.0), Vector2(0.25, 0.0), Vector2(0.25, 0.085), Vector2(0.228, 0.115), Vector2(0.228, 0.32), Vector2(0.254, 0.37), Vector2(0.254, 0.52), Vector2(0.247, 0.565), Vector2(0.245, 0.605), Vector2(0.222, 0.638), Vector2(0.18, 0.648),
			Vector2(0.08, 0.642), Vector2(0.0, 0.664), Vector2(-0.062, 0.716), Vector2(-0.098, 0.79), Vector2(-0.112, 0.88), Vector2(-0.125, 0.945), Vector2(-0.158, 0.988), Vector2(-0.2, 1.0), Vector2(-0.242, 0.985), Vector2(-0.268, 0.945), Vector2(-0.278, 0.88), Vector2(-0.273, 0.80), Vector2(-0.272, 0.11), Vector2(-0.278, 0.085)]
	for e: float in [x0, x1]:
		var s := 1.0 if e == x1 else -1.0
		# (fr: x of the outline to -z when it looks to +x; seen from -x the other way round, so the outline is turned over)
		var fr := Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(e + 0.045, F, z))
		_cutout(k, "h_wood", fr, end, 0.09, 0.008, PEW_D, fposmod(seed * 0.37 + e, 0.98))
		if e != xa:
			continue
		var out := -sx   # (which way the aisle lies)
		var ff := Transform3D(Basis(Vector3(0, 0, -out), Vector3.UP, Vector3(out, 0, 0)), Vector3(e + out * 0.0448, F, z))
		var m := -out   # (the carving's own left and right)
		var mid := -0.015 * m * -1.0
		var lan := [Vector2(mid - 0.155, 0.15), Vector2(mid + 0.155, 0.15), Vector2(mid + 0.155, 0.36)] + _arc(Vector2(mid - 0.05, 0.36), 0.205, 14.0, 52.0, 3) + [Vector2(mid, 0.565)] + _arc(Vector2(mid + 0.05, 0.36), 0.205, 128.0, 166.0, 3) + [Vector2(mid - 0.155, 0.36)]
		_bead(k, "h_wood", ff, lan, 0.022, 0.0085, PEW, 0.31, {"loop": true, "metres": true})
		for half: float in [-1.0, 1.0]:   # (two lights under a rose)
			var c := mid + half * 0.071
			_bead(k, "h_wood", ff, [Vector2(c - 0.05, 0.185), Vector2(c - 0.05, 0.31)] + _arc(Vector2(c, 0.31), 0.05, 150.0, 30.0, 4) + [Vector2(c + 0.05, 0.31), Vector2(c + 0.05, 0.185), Vector2(c - 0.05, 0.185)], 0.013, 0.006, PEW, 0.47, {"metres": true})
		var rose := []
		for i in 16:
			var a := TAU * i / 16.0
			rose.append(Vector2(mid, 0.44) + Vector2(cos(a), sin(a)) * (0.034 + 0.013 * cos(a * 4.0)))
		_bead(k, "h_wood", ff, rose, 0.012, 0.007, PEW, 0.63, {"loop": true, "metres": true})
		# a boss in the crest
		var cr := Vector2(-0.2 * -m, 0.905)
		_turn(k, "h_wood", ff * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(cr.x, cr.y, 0.0)), [[0.036, 0.0, 0.7], [0.033, 0.007, 0.1], [0.024, 0.004, 0.8], [0.014, 0.011, 0.2], [0.0, 0.0135, 0.1]], 12, PEW, 0.2)
	x0 += 0.034
	x1 -= 0.034
	# the seat: two boards, the front one's nose rounded over, a rail under it set back
	_mould(k, "h_wood", at.call(x0, 0.4, 0.0), at.call(x1, 0.4, 0.0), Vector3.FORWARD, Vector3.UP, [[-0.021, 0.076], [-0.021, 0.0], [0.232, 0.0], [0.246, 0.012, 0.4], [0.25, 0.035, 0.0], [0.246, 0.062, 0.0], [0.232, 0.077, 0.2], [0.205, 0.0795, 0.9], [0.0, 0.0755], [-0.021, 0.076]], PEW, seed)
	_mould(k, "h_wood", at.call(x0, 0.4, 0.0), at.call(x1, 0.4, 0.0), Vector3.FORWARD, Vector3.UP, [[-0.2145, 0.0], [-0.023, 0.0], [-0.023, 0.074, 0.3], [-0.03, 0.0765, 0.8], [-0.2, 0.08], [-0.2145, 0.08], [-0.2145, 0.0]], PEW.lightened(0.03), seed + 3.1)
	_bar(k, at.call(x0, 0.355, -0.185), at.call(x1, 0.355, -0.185), Vector3.FORWARD, 0.09, 0.022, PEW_D, seed + 1.0, {"bucket": "h_wood", "skip": 48, "r": 0.004})
	# the back: a panel framed by rails and stiles on both sides, a rounded capping, its middle worn by hands
	_mould(k, "h_wood", at.call(x0, 1.0, 0.24), at.call(x1, 1.0, 0.24), Vector3.FORWARD, Vector3.UP, [[-0.034, -0.085], [-0.0345, -0.045], [-0.04, -0.035, 0.6], [-0.04, -0.014, 0.1], [-0.026, -0.002, 0.0], [0.0, 0.0, 0.0], [0.026, -0.002, 0.0], [0.04, -0.014, 0.1], [0.04, -0.035, 0.6], [0.0345, -0.045], [0.034, -0.085]], PEW_D, seed + 5.0, {"side": -1.0})
	for f: float in [-1.0, 1.0]:
		var n := Vector3(0, 0, f)
		var zz := 0.24 + f * 0.024
		var pn := [at.call(x0, 0.4045 if f > 0.0 else 0.47, zz), at.call(x1, 0.4045 if f > 0.0 else 0.47, zz), at.call(x1, 0.93, zz), at.call(x0, 0.93, zz)]
		_flat(k, "h_wood", pn, n, Vector3.RIGHT, _c(PEW.lightened(0.04), 1.0), fposmod(seed * 0.21 + f * 0.1, 0.98))
		_bar(k, at.call(x0, 0.445 if f > 0.0 else 0.515, 0.24 + f * 0.029), at.call(x1, 0.445 if f > 0.0 else 0.515, 0.24 + f * 0.029), n, 0.09, 0.012, PEW_D, seed + 7.0 + f, {"bucket": "h_wood", "skip": 52, "r": 0.004})
		for i in 5:
			var x := lerpf(x0 + 0.045, x1 - 0.045, i / 4.0)
			_bar(k, at.call(x, 0.4903 if f > 0.0 else 0.5603, 0.24 + f * 0.0285), at.call(x, 0.9147, 0.24 + f * 0.0285), n, 0.09, 0.012, PEW_D.lerp(PEW, _h(i, seed)), seed + 9.0 + i + f * 20.0, {"bucket": "h_wood", "skip": 52, "r": 0.004})
	_flat(k, "h_wood", [at.call(x0, 0.4045, 0.216), at.call(x1, 0.4045, 0.216), at.call(x1, 0.4045, 0.264), at.call(x0, 0.4045, 0.264)], Vector3.DOWN, Vector3.RIGHT, _c(PEW_D, 1.0), 0.2)


# The font: a round-headed slab with a molded border, a gadrooned basin on a turned stem, a stepped foot; still water in it.
static func _ch_font(k: Dictionary, wet: Dictionary) -> void:
	var o := Vector3(-3.25, 0.0, 4.85)
	const F := CH_FLOOR
	# the slab: its face at 0.07 from the wall (the gilded halo and spout are fixed to it: chapel_dress.gd)
	var fr := Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), o + Vector3(0.07, 0.0, 0.0))
	var head := func(r: float, y: float) -> Array: return [Vector2(-r, y), Vector2(r, y)] + _arc(Vector2(0.0, 1.80), r, 0.0, 180.0, 16)
	var uv0 := func(p: Vector2, _e: float) -> Vector2: return Vector2(clampf(0.5 - (p.y - F) * 0.7, 0.0, 0.5), 0.0)
	_cutout(k, "i_marble", fr, head.call(0.5, F), 0.07, 0.006, MARBLE.darkened(0.05), 0.13, {"uv": uv0, "back": false})
	_bead(k, "i_marble", fr, [Vector2(0.452, F)] + _arc(Vector2(0.0, 1.80), 0.452, 0.0, 180.0, 20) + [Vector2(-0.452, F)], 0.045, 0.014, MARBLE, 0.13)
	_bead(k, "x_gilt", fr, [Vector2(0.405, F)] + _arc(Vector2(0.0, 1.80), 0.405, 0.0, 180.0, 20) + [Vector2(-0.405, F)], 0.014, 0.007, Color(0.93, 0.74, 0.32), 0.13)
	# the basin: half round against the slab; [how far out 0..1 of its plan, height, alpha, dirt, how deep the lobes]
	var b := _b(k, "i_marble", 0.0)
	const N := 26
	var plan := func(i: int, r: float, lobe: float) -> Array:
		var a := lerpf(-90.0, 90.0, float(i) / N)
		var ca := maxf(cos(deg_to_rad(a)), 0.0)
		var sa := sin(deg_to_rad(a))
		var way := Vector3(pow(ca, 0.72) * 0.65, 0.0, signf(sa) * pow(absf(sa), 0.8) * 0.42)
		return [way * (r * (1.0 + lobe * (absf(cos(deg_to_rad(a * 6.5))) - 0.5))), Vector3(ca / 0.65, 0, sa / 0.42).normalized(), cos(deg_to_rad(a * 6.5)) * sin(deg_to_rad(a * 6.5))]
	var prof := [[0.26, 0.655, 0.8, 0.35, 0.0], [0.30, 0.70, 0.9, 0.3, 0.05], [0.47, 0.765, 0.8, 0.12, 0.12], [0.72, 0.85, 0.7, 0.05, 0.10], [0.885, 0.93, 0.8, 0.1, 0.05], [0.925, 0.972, 0.9, 0.3, 0.0], [0.925, 0.982, 0.8, 0.4, 0.0],
			[0.985, 0.996, 0.2, 0.05, 0.0], [1.0, 1.024, 0.0, 0.0, 0.0], [0.995, 1.058, 0.0, 0.0, 0.0], [0.965, 1.078, 0.0, 0.0, 0.0], [0.915, 1.08, 0.3, 0.0, 0.0], [0.872, 1.062, 0.4, 0.1, 0.0], [0.855, 1.012, 0.8, 0.45, 0.0]]
	var g := []
	for i in N + 1:
		var row := []
		for j in prof.size():
			var e: Array = prof[j]
			var a: Array = prof[maxi(j - 1, 0)]
			var c: Array = prof[mini(j + 1, prof.size() - 1)]
			var t := Vector2((float(c[0]) - float(a[0])) * 0.55, float(c[1]) - float(a[1])).normalized()
			var p: Array = plan.call(i, e[0], e[4])
			var side := Vector3(-(p[1] as Vector3).z, 0, (p[1] as Vector3).x)
			var n := ((p[1] as Vector3) * t.y + Vector3.UP * -t.x + side * float(p[2]) * float(e[4]) * 5.0).normalized()
			row.append([o + Vector3(0.07, float(e[1]), 0) + (p[0] as Vector3), n, _c(MARBLE, e[2]), Vector2(e[3], 0.0)])
		g.append(row)
	for i in N:
		for j in prof.size() - 1:
			b.quad(Transform3D(), g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], 0.37)
	# the stem and the foot
	_turn(k, "i_marble", Transform3D(Basis(), o + Vector3(0.39, F + 0.1, 0)), [[0.172, 0.0, 0.7], [0.176, 0.02, 0.0], [0.168, 0.042, 0.0], [0.142, 0.05, 0.8], [0.138, 0.062, 0.8], [0.146, 0.074, 0.0], [0.136, 0.088, 0.3], [0.112, 0.105, 0.9], [0.1, 0.2, 1.0], [0.104, 0.31, 1.0], [0.124, 0.355, 0.8], [0.146, 0.37, 0.0], [0.146, 0.385, 0.0], [0.13, 0.395, 0.7], [0.106, 0.402], [0.1, 0.43], [0.118, 0.49, 0.6], [0.17, 0.60]], 20, MARBLE.darkened(0.03), 0.71, {"dirt": 0.1})
	_tier(k, "i_marble", o + Vector3(0.39, F, 0), Basis(), 0.29, 0.3, [[0.0, 0.0], [0.0, 0.05, 0.4], [0.006, 0.058, 0.0], [0.03, 0.06, 0.6], [0.034, 0.066], [0.034, 0.092, 0.4], [0.042, 0.1, 0.0]], MARBLE.darkened(0.06), 0.53, {"dirt": func(y: float) -> float: return 0.6 - y * 5.0})
	# the water: level, over the pale bowl
	var wb := _b(wet, "i_marble", 1.0)
	var sp := Vector3(0.275, 0.0, 0.0)   # (where the spout lets go: chapel_dress.gd)
	var wat := func(i: int, r: float) -> Array:
		var p: Array = plan.call(i, r, 0.0)
		var q: Vector3 = Vector3(0.07, 0, 0) + (p[0] as Vector3)
		q = sp.lerp(q, 1.0) if r > 0.8 else sp.lerp(Vector3(0.07, 0, 0) + (plan.call(i, 0.862, 0.0)[0] as Vector3), r)
		return [o + q + Vector3.UP * 1.03, Vector3.UP, _c(Color(0.80, 0.84, 0.85), 1.0 - pow(r / 0.862, 2.0) * 0.95), Vector2(q.x - sp.x, q.z - sp.z)]
	var c0 := [o + sp + Vector3.UP * 1.03, Vector3.UP, _c(Color(0.80, 0.84, 0.85), 1.0), Vector2.ZERO]
	for i in N:
		wb.tri(Transform3D(), c0, wat.call(i, 0.4), wat.call(i + 1, 0.4), 0.3)
		wb.quad(Transform3D(), wat.call(i, 0.4), wat.call(i, 0.862), wat.call(i + 1, 0.862), wat.call(i + 1, 0.4), 0.3)
	# (along the slab the water meets its foot)
	wb.tri(Transform3D(), c0, wat.call(0, 0.4), wat.call(N, 0.4), 0.3)
	wb.quad(Transform3D(), wat.call(0, 0.4), wat.call(0, 0.862), wat.call(N, 0.862), wat.call(N, 0.4), 0.3)


# What falls from the spout: clear water, drawn in as it speeds up, a twist in it.
static func _ch_stream(k: Dictionary) -> void:
	var b := _b(k, "x_glass")
	var top := Vector3(-3.25 + 0.275, 1.497, 4.85)
	const H := 0.468
	const R := 11
	const S := 9
	var g := []
	for i in R + 1:
		var t := float(i) / R
		var row := []
		for j in S + 1:
			var a := TAU * (j % S) / S
			var r := (0.0205 - 0.0085 * sqrt(t)) * (1.0 + 0.16 * sin(a * 2.0 + t * 9.0) * minf(1.0, t * 4.0) + 0.05 * sin(t * 37.0))
			if t > 0.94:
				r *= 1.45
			var d := Vector3(cos(a), 0, sin(a))
			row.append([top + d * r + Vector3.DOWN * H * t, d, Color(0.86, 0.95, 1.0, 0.38), Vector2(float(j) / S, t)])
		g.append(row)
	for i in R:
		for j in S:
			b.quad(Transform3D(), g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], 0.1)


# ================================================================ the cloister (149, 150)

const CL_Z := 2.5       # the garth's middle
const CL_F := 0.15      # the walks' and the chapter room's floor
const CL_BACK := -10.3  # the chapter room's back wall
const CL_OAK := Color(0.44, 0.29, 0.175)
const HERB_ROWS := [["lavender", "sage", "thyme"], ["rosemary", "chives", "parsley"], ["lavender", "chamomile", "sage"], ["chives", "rosemary", "thyme"]]

static var _cloister := {}


static func cloister(root: Node3D, look: int, pl: Dictionary, beds: Array, weeds := [], ivies := []) -> void:
	if not _cloister.has(look):
		var k := {}
		var stone: Color = (pl["wall"] as Color).lightened(0.32)
		for i in beds.size():
			var c := Vector3(beds[i].x, 0.0, CL_Z + beds[i].y)
			_curb(k, c, stone, look == 2, 10.0 * i + 3.0, 20.0 if int(pl["herb"]) == 2 else 0.0)
			_soil(k, c, pl["soil"], int(pl["herb"]) == 2, i * 7.0)
			_herbs(k, c, signf(beds[i].y), HERB_ROWS[i], int(pl["herb"]), i * 31.0 + 5.0)
		for i in weeds.size():
			_weed(k, weeds[i][0], weeds[i][1], weeds[i][2], weeds[i][3], i)
		for i in ivies.size():
			_ivy(k, ivies[i], i)
			# (its stem, down to the nearest tuft below it or to the plant's foot)
			var e: Array = ivies[i]
			var on: Vector3 = e[6]
			for q: Array in ivies:
				if q[6] == e[6] and (q[0] as Vector3).y < (e[0] as Vector3).y - 0.02 and (e[0] as Vector3).distance_to(q[0]) < (e[0] as Vector3).distance_to(on):
					on = q[0]
			var out: Vector3 = e[2]
			var d := 0.0365 + 0.0036 * (i % 7)   # (no two in one plane where they meet)
			var a: Vector3 = (e[0] as Vector3) + out * d
			var c := on + out * (d if on != e[6] else d - 0.03)
			var side := (a - c).cross(out).normalized() * 0.0055
			var col := Color(0.30, 0.235, 0.15, 0.0)
			_b(k, "x_leaf").quad(Transform3D(), [a - side * 0.7, out, col, Vector2(0.3, 0.2)], [a + side * 0.7, out, col, Vector2(0.4, 0.2)], [c + side, out, col, Vector2(0.4, 0.3)], [c - side, out, col, Vector2(0.3, 0.3)], 0.2)
		var n := {}
		_throne(n, look != 3)
		_lectern(n, look == 2)
		for sx: float in [-1.0, 1.0]:
			_reading_desk(n, Vector3(sx * 2.1, CL_F, CL_Z - 10.6), look == 2, sx * 3.0 + 11.0)
		_cloister[look] = [_mesh(k), _mesh(n)]
	_put(root, _cloister[look][0], false, "FinishGarden")
	_put(root, _cloister[look][1])


# A bed's edging: dressed blocks, two sides running through and two between them, tops rounded over, a hair of a joint.
static func _curb(k: Dictionary, c: Vector3, col: Color, lean: bool, seed: float, crust := 0.0) -> void:   # (what settles on it: 0 moss, 20 frost)
	for s in 4:
		var through := s % 2 == 0
		var way: Vector3 = [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][s]
		var along: Vector3 = [Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT, Vector3.BACK][s]
		var half := 0.9 if through else 0.803   # (let into its neighbors, where its own ends aren't drawn)
		var mw := 0.84 if through else 0.836   # (their outer faces a hair behind the others' ends)
		var m := 3
		var at := -half
		for i in m:
			var u := (2.0 * half / m) * (1.0 + 0.22 * (_h(i + s * 5.0, seed) - 0.5)) if i < m - 1 else half - at
			var e0 := i == 0 and through
			var e1 := i == m - 1 and through
			var a := at + (0.0 if e0 else 0.003)
			var z := at + u - (0.0 if e1 or (i == m - 1) else 0.003)
			var ho := (z - a) * 0.5
			var mid := c + way * mw + along * (a + z) * 0.5
			var ends := 2 if e1 else 0
			ends |= 8 if e0 else 0
			var hue := _wave(seed * 3.0 + s * 7.0 + i * 2.3) * 0.05
			_tier(k, "i_stone", mid, Basis(along, Vector3.UP, along.cross(Vector3.UP)), ho, 0.06,
					[[0.0, 0.0, 0.9], [0.0, 0.29, 0.6], [0.008, 0.311, 0.0], [0.026, 0.32, 0.35]], Color(col.r + hue, col.g + hue * 0.9, col.b + hue * 0.6), seed + s * 3.1 + i,
					{"sides": 5 | ends, "flush": (0 if e0 else 1) | (0 if e1 else 2), "dirt": func(y: float) -> float: return clampf(0.8 - y * 2.6, 0.0, 0.8), "lies": 0.62 if crust > 0.0 else (0.46 if lean else 0.12), "kind": crust})
			at += u
		# (what the joints show)
		_mould(k, "i_stone", c + along * -(half - 0.004), c + along * (half - 0.004), way, Vector3.UP, [[mw + 0.0566, 0.0], [mw + 0.0566, 0.288], [mw + 0.048, 0.309], [mw - 0.048, 0.309], [mw - 0.0566, 0.285], [mw - 0.0566, 0.24]], col.darkened(0.45), seed + s, {"kind": 2.0, "uv": Vector2(0.6, 0.0)})


# The soil in it, up to the edging, raked into three low ridges.
static func _soil(k: Dictionary, c: Vector3, col: Color, snow: bool, seed: float) -> void:
	const N := 8
	col = col if snow else col.lightened(0.13)
	var b := _b(k, "i_soil", 3.0 if snow else 0.0)
	var high := func(x: float, z: float) -> float:
		var m := smoothstep(0.785, 0.66, maxf(absf(x), absf(z)))
		return 0.243 + m * (0.016 * cos(z * TAU / 0.5) + 0.010 * _wave(x * 5.0 + z * 3.0 + seed) + (0.012 if snow else 0.0))
	var g := []
	for i in N + 1:
		var row := []
		for j in N + 1:
			var x := lerpf(-0.785, 0.785, float(i) / N)
			var z := lerpf(-0.785, 0.785, float(j) / N)
			var n := Vector3(high.call(x - 0.03, z) - high.call(x + 0.03, z), 0.06, high.call(x, z - 0.03) - high.call(x, z + 0.03)).normalized()
			row.append([c + Vector3(x, high.call(x, z), z), n, _c(col, 0.15 if i in [0, N] or j in [0, N] else 1.0), Vector2(0.25 + 0.3 * _h(i, j + seed), 0.0)])
		g.append(row)
	for i in N:
		for j in N:
			b.quad(Transform3D(), g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], 0.3)


# A blade or a leaf from p by m to its tip t: `w` its half width at m, `w0` at its foot; "fold" broad leaves dip along the rib.
static func _leaf(b: SW.Bag, p: Vector3, m: Vector3, t: Vector3, w: float, w0: float, col: Color, seed: float, fold := 0.0) -> void:
	var run := (t - p).normalized()
	var side := run.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.05 else Vector3.RIGHT.rotated(Vector3.UP, seed * 40.0)
	var n := side.cross(run)
	if n.y < 0.0:
		n = -n
	if fold > 0.0:   # (six-cornered: widest a third of the way up)
		var r0 := p.lerp(m, 0.75) - n * w * fold
		var r1 := m.lerp(t, 0.45) - n * w * fold * 0.6
		for s: float in [-1.0, 1.0]:
			var ns := (n - side * s * fold).normalized()
			var e0 := p.lerp(m, 0.68) + side * s * w
			var e1 := m.lerp(t, 0.42) + side * s * w * 0.78
			b.tri(Transform3D(), [p, ns, col, Vector2(0, 0)], [e0, ns, col, Vector2(s, 0.36)], [r0, ns, col, Vector2(0, 0.38)], seed)
			b.quad(Transform3D(), [r0, ns, col, Vector2(0, 0.38)], [e0, ns, col, Vector2(s, 0.36)], [e1, ns, col, Vector2(s, 0.7)], [r1, ns, col, Vector2(0, 0.72)], seed)
			b.tri(Transform3D(), [r1, ns, col, Vector2(0, 0.72)], [e1, ns, col, Vector2(s, 0.7)], [t, ns, col, Vector2(0, 1)], seed)
		return
	b.quad(Transform3D(), [p - side * w0, n, col, Vector2(-0.6, 0)], [p + side * w0, n, col, Vector2(0.6, 0)], [m + side * w, n, col, Vector2(1, 0.5)], [m - side * w, n, col, Vector2(-1, 0.5)], seed)
	b.tri(Transform3D(), [m - side * w, n, col, Vector2(-1, 0.5)], [m + side * w, n, col, Vector2(1, 0.5)], [t, n, col, Vector2(0, 1)], seed)


# Something round and grown: rows [radius, height], n sides, its cells (`cells`: how many round, how many a metre up it).
static func _grown(k: Dictionary, kind: float, xf: Transform3D, prof: Array, n: int, cells: Vector2, col: Color, seed: float, lump := 0.0) -> void:
	var b := _b(k, "i_grown", kind)
	var g := []
	for j in n + 1:
		var a := TAU * (j % n) / n
		var row := []
		var run := 0.0
		for i in prof.size():
			var p := Vector2(prof[i][0], prof[i][1])
			var a0 := Vector2(prof[maxi(i - 1, 0)][0], prof[maxi(i - 1, 0)][1])
			var a1 := Vector2(prof[mini(i + 1, prof.size() - 1)][0], prof[mini(i + 1, prof.size() - 1)][1])
			run += p.distance_to(a0) if i > 0 else 0.0
			var t := (a1 - a0).normalized()
			var r := p.x * (1.0 + lump * (_wave(a * 2.0 + seed * 9.0 + p.y * 9.0)))
			var d := Vector3(cos(a), 0, sin(a))
			row.append([d * r + Vector3.UP * p.y, (d * t.y - Vector3.UP * t.x).normalized() if p.x > 0.0 else Vector3.UP, _c(col, 0.0 if i == 0 and kind > 1.5 else 1.0), Vector2(cells.x * j / n, run * cells.y)])
		g.append(row)
	for j in n:
		for i in prof.size() - 1:
			if float(prof[i + 1][0]) <= 0.0:
				b.tri(xf, g[j][i], g[j + 1][i], g[j][i + 1], seed)
			else:
				b.quad(xf, g[j][i], g[j + 1][i], g[j + 1][i + 1], g[j][i + 1], seed)


# Three rows of herbs, the first by the wall. `sort`: 0 kept, 1 gone wild, 2 under snow.
static func _herbs(k: Dictionary, c: Vector3, sz: float, rows: Array, sort: int, seed: float) -> void:
	for r in 3:
		var what: String = rows[r]
		var m: int = {"thyme": 4, "chamomile": 4, "parsley": 4}.get(what, 3)
		if sort == 1 and m == 4:
			m = 3
		for i in m:
			var h := seed + r * 11.0 + i * 3.7
			var p := c + Vector3(lerpf(-0.56, 0.56, float(i) / (m - 1)) + 0.07 * (_h(h, 1.0) - 0.5), 0.25, sz * (0.5 - 0.5 * r) + 0.06 * (_h(h, 2.0) - 0.5))
			_herb(k, what, p, 1.1 + 0.25 * _h(h, 3.0), sort, h)


static func _herb(k: Dictionary, what: String, p: Vector3, s: float, sort: int, seed: float) -> void:
	var lf := _b(k, "x_leaf")
	var many := [1.0, 0.66, 0.75][sort] as float
	var frost := 0.45 if sort == 2 else 0.0
	var tone := func(c: Color, i: float) -> Color:
		var q: Color = c.lerp(Color("#6f8a3e"), 0.3 if sort == 1 else 0.0).lerp(Color("#e6ebf0"), frost * (0.5 + _h(i, seed)))
		return q.lightened(0.12 * _h(i, seed + 2.0)).darkened(0.16 * _h(i, seed + 4.0))
	var ring := func(i: int, n: int, j := 0.7) -> Vector3:
		return Vector3.BACK.rotated(Vector3.UP, i * 2.39996 + TAU * j * (_h(i, seed + 6.0) - 0.5) / n + seed)   # (a sunflower's turn: never two alike in a row)
	match what:
		"lavender":
			var n := int(24 * many)
			for i in n:   # (its gray narrow leaves)
				var d: Vector3 = ring.call(i, n)
				var L := s * lerpf(0.10, 0.17, _h(i, seed + 1.0))
				var up := lerpf(0.4, 1.5, _h(i, seed + 3.0))
				var f := p + d * 0.02
				var w := (d + Vector3.UP * up).normalized()
				_leaf(lf, f, f + w * L * 0.55 + Vector3.UP * 0.006, f + w * L + d * L * 0.15, 0.0055 * (1.0 if many > 0.5 else 1.5), 0.003, _c(tone.call(Color("#8c9a80"), i), 0.0), _h(i, seed))
			n = int(17 * many)
			for i in n:
				var d: Vector3 = ring.call(i, n, 0.9)
				var L := s * lerpf(0.25, 0.37, _h(i, seed + 8.0))
				var w := (d * lerpf(0.06, 0.52, _h(i, seed + 9.0)) + Vector3.UP).normalized()
				var f := p + d * 0.02 + Vector3.UP * 0.03
				_leaf(lf, f, f + w * L * 0.6, f + w * L + d * 0.006, 0.0022, 0.0022, _c(tone.call(Color("#87986f"), i), 0.0), 0.4)
				var x := w.cross(Vector3.RIGHT).normalized()
				var q := s * lerpf(0.055, 0.085, _h(i, seed + 7.0))
				_grown(k, 1.0, Transform3D(Basis(x, w, x.cross(w)), f + w * (L - 0.028)), [[0.003, 0.0], [0.0105, q * 0.25], [0.0095, q * 0.68], [0.0, q]], 5, Vector2(5.0, 105.0), tone.call(Color("#9a7fd8") if sort < 2 else Color("#b3aabb"), i + 40.0), _h(i, seed + 5.0))
		"sage":
			var n := int(24 * many)
			for i in n:
				var d: Vector3 = ring.call(i, n, 0.9)
				var tier := float(i) / n
				var L := s * lerpf(0.15, 0.075, tier) * lerpf(0.85, 1.15, _h(i, seed + 1.0))
				var f := p + d * lerpf(0.05, 0.008, tier) + Vector3.UP * lerpf(0.0, 0.13, tier) * s
				var w := (d + Vector3.UP * lerpf(0.12, 1.1, tier)).normalized()
				_leaf(lf, f, f + w * L * 0.5 + Vector3.UP * 0.012, f + w * L - Vector3.UP * L * 0.18, L * 0.21, 0.0, _c(tone.call(Color("#8fa07f"), i), 0.35), _h(i, seed), 0.3)
			for i in int(4 * many):   # (its stems, a few in flower)
				var d: Vector3 = ring.call(i, 4)
				var f := p + d * 0.02 + Vector3.UP * 0.05
				var w := (d * 0.25 + Vector3.UP).normalized()
				var x := w.cross(Vector3.RIGHT).normalized()
				_leaf(lf, f, f + w * 0.13 * s, f + w * 0.24 * s, 0.003, 0.003, _c(tone.call(Color("#7a7a5e"), i), 0.0), 0.2)
				_grown(k, 1.0, Transform3D(Basis(x, w, x.cross(w)), f + w * 0.15 * s), [[0.004, 0.0], [0.014, 0.018], [0.011, 0.06], [0.0, 0.09]], 5, Vector2(4.0, 60.0), tone.call(Color("#9d97e0") if sort < 2 else Color("#b8b4be"), i), 0.3)
		"thyme", "chamomile":
			var r := s * (0.125 if what == "thyme" else 0.10)
			var green := Color("#647f4d") if what == "thyme" else Color("#7d9a4c")
			var h := s * (0.075 if what == "thyme" else 0.085)
			_grown(k, 3.0 if sort == 2 else 2.0, Transform3D(Basis(), p - Vector3.UP * 0.012), [[r, 0.0], [r * 1.04, h * 0.35], [r * 0.8, h * 0.78], [r * 0.42, h * 1.04], [0.0, h * 1.12]], 9, Vector2(56.0, 70.0), Color("#eef2f7") if sort == 2 else green.lightened(0.12), _h(seed), 0.13)
			var n := int(24 * many)
			for i in n:   # (sprigs that break its outline)
				var d: Vector3 = ring.call(i, n, 0.9)
				var out := lerpf(0.35, 1.0, _h(i, seed + 1.0))
				var f := p + d * r * out + Vector3.UP * h * (1.05 - out * 0.75)
				var w := (d * out + Vector3.UP * 0.8).normalized()
				_leaf(lf, f - w * 0.006, f + w * 0.018, f + w * lerpf(0.03, 0.045, _h(i, seed + 2.0)), 0.0055, 0.002, _c(tone.call(green.lightened(0.1), i), 0.1), _h(i, seed))
			if what == "thyme":
				for i in (0 if sort == 2 else int(7 * many)):   # (under snow they'd only be specks)
					var d: Vector3 = ring.call(i, 7, 0.9)
					var out := 0.75 * sqrt(_h(i, seed + 12.0))
					_grown(k, 1.0, Transform3D(Basis(), p + d * r * out + Vector3.UP * h * (1.02 - out * out * 0.45)), [[0.004, 0.0], [0.0125, 0.008], [0.0, 0.021]], 5, Vector2(4.0, 90.0), tone.call(Color("#d3a6dc"), i), 0.6)
			else:
				for i in int(9 * many):
					var d: Vector3 = ring.call(i, 9, 0.9)
					var w := (d * 0.35 * _h(i, seed + 3.0) + Vector3.UP).normalized()
					var f := p + d * r * 0.85 * sqrt(_h(i, seed + 13.0)) + Vector3.UP * h * 0.6
					var L := s * lerpf(0.09, 0.15, _h(i, seed + 14.0))
					_leaf(lf, f, f + w * L * 0.6, f + w * L, 0.002, 0.002, _c(tone.call(Color("#6f8a48"), i), 0.0), 0.3)
					_daisy(k, f + w * L, (w + d * 0.3).normalized(), 0.021 * s, tone.call(Color("#f6f3e8"), 1.0), tone.call(Color("#dca62a"), 2.0), _h(i, seed))
		"chives":
			var n := int(30 * many)
			for i in n:
				var d: Vector3 = ring.call(i, n, 0.9)
				var L := s * lerpf(0.17, 0.30, _h(i, seed + 1.0))
				var f := p + d * 0.05 * sqrt(_h(i, seed + 2.0))
				var w := (d * lerpf(0.05, 0.42, _h(i, seed + 3.0)) + Vector3.UP).normalized()
				_leaf(lf, f, f + w * L * 0.6, f + w * L * 0.97 + d * L * 0.13, 0.0042 * (1.0 if many > 0.5 else 1.4), 0.0034, _c(tone.call(Color("#5e8f48"), i), 0.0), _h(i, seed))
			for i in maxi(2, int(6 * many)):
				var d: Vector3 = ring.call(i, 6, 0.9)
				var L := s * lerpf(0.24, 0.35, _h(i, seed + 4.0))
				var w := (d * 0.22 + Vector3.UP).normalized()
				var f := p + d * 0.02
				_leaf(lf, f, f + w * L * 0.6, f + w * L, 0.0026, 0.0026, _c(tone.call(Color("#7ea05e"), i), 0.0), 0.3)
				var r := 0.0195 * s
				_grown(k, 1.0, Transform3D(Basis(), f + w * L - Vector3.UP * 0.006), [[0.0035, 0.0], [r, r * 0.65], [r * 0.93, r * 1.25], [r * 0.5, r * 1.8], [0.0, r * 1.95]], 7, Vector2(9.0, 170.0), tone.call(Color("#cf98de") if sort < 2 else Color("#c4b8c6"), i), _h(i, seed))
		"rosemary":
			var m := maxi(4, int(8 * many))
			for i in m:
				var d: Vector3 = ring.call(i, m, 0.8)
				var L := s * lerpf(0.20, 0.36, _h(i, seed + 1.0))
				var w := (d * lerpf(0.1, 0.65, _h(i, seed + 3.0)) + Vector3.UP).normalized()
				var f := p + d * 0.025
				var x := w.cross(Vector3.RIGHT).normalized()
				_leaf(lf, f, f + w * L * 0.6, f + w * L, 0.004, 0.005, _c(tone.call(Color("#6d5a40"), i), 0.0), 0.3)
				var n := int(17.5 * many)
				for j in n:   # (needles, up the sprig and round it)
					var t := lerpf(0.12, 1.0, float(j) / (n - 1))
					var e := (x.rotated(w, j * 2.4) + w * lerpf(0.55, 1.6, t)).normalized()
					var q := f + w * L * t
					var c: Color = tone.call(Color("#5d7a58"), i * 20.0 + j)
					_leaf(lf, q, q + e * 0.026, q + e * lerpf(0.056, 0.036, t) * s, 0.0046 * (1.0 if many > 0.9 else 1.35), 0.003, _c(c, 0.0), 0.3)
				if i % 2 == 0 and sort < 2:
					_grown(k, 1.0, Transform3D(Basis(x, w, x.cross(w)), f + w * L * 0.72), [[0.004, 0.0], [0.011, 0.012], [0.0, 0.045]], 5, Vector2(3.0, 60.0), tone.call(Color("#8ea4dc"), i), 0.5)
		"parsley":
			var n := int(17 * many)
			for i in n:
				var d: Vector3 = ring.call(i, n, 0.9)
				var L := s * lerpf(0.09, 0.19, _h(i, seed + 1.0))
				var w := (d * lerpf(0.25, 1.1, _h(i, seed + 3.0)) + Vector3.UP).normalized()
				var f := p + d * 0.012
				var top := f + w * L
				_leaf(lf, f, f + w * L * 0.6, top, 0.0025, 0.0028, _c(tone.call(Color("#7da04a"), i), 0.0), 0.3)
				var g: Color = tone.call(Color("#5b8a38"), i)
				for j: float in [-1.0, 0.0, 1.0]:   # (three lobes)
					var e := (d + Vector3.UP * 0.25).normalized().rotated(Vector3.UP, j * 1.05)
					var R := 0.042 * s * (1.15 if j == 0.0 else 0.9)
					for m: float in [-0.42, 0.42]:   # (each cleft in two)
						var q := e.rotated(Vector3.UP, m)
						_leaf(lf, top, top + q * R * 0.55 + Vector3.UP * 0.006, top + q * R - Vector3.UP * 0.006, R * 0.23, 0.002, _c(g, 0.2), _h(i, seed + j))


# A weed at a wall's foot (overgrown): by turns a dock's broad leaves with two young ones up its middle, or a sheaf of narrow ones.
static func _weed(k: Dictionary, p: Vector3, r: float, h: float, col: Color, i: int) -> void:
	var lf := _b(k, "x_leaf")
	var dock := i % 5 < 3
	var n := 5 if dock else 11
	for j in n:
		var broad := dock and j < 4
		var d := Vector3.BACK.rotated(Vector3.UP, j * 2.39996 + i * 1.7 + 0.5 * _h(j, i + 6.0))
		var t := float(j) / n
		var L := lerpf(h, r * 2.4, 0.45) * lerpf(0.8, 1.15, _h(j, i + 1.0))
		var w := (d * (lerpf(1.25, 0.8, t) if broad else lerpf(0.95, 0.12, t)) + Vector3.UP).normalized()
		var f := p + d * 0.018
		var c := _c(col.lightened(0.05 + 0.16 * _h(j, i + 2.0)), 0.3 if broad else 0.0)
		if broad:
			_leaf(lf, f, f + w * L * 0.55 + Vector3.UP * 0.015, f + w * L + d * L * 0.12 - Vector3.UP * L * 0.16, L * 0.2, 0.0, c, _h(j, i), 0.28)
		else:
			_leaf(lf, f, f + w * L * 0.5, f + w * L * 1.05 + d * L * 0.16, L * (0.075 if dock else 0.045), 0.006, c, _h(j, i))


# A handful of ivy on a wall: e = [place, along the wall, out of it, radius, how far it stands out, color, the plant's foot].
static func _ivy(k: Dictionary, e: Array, i: int) -> void:
	var lf := _b(k, "x_leaf")
	var along: Vector3 = e[1]
	var out: Vector3 = e[2]
	for j in 11:
		var a := j * 2.39996 + i
		var q := sqrt((j + 0.5) / 11.0) * 1.15
		var at: Vector3 = (e[0] as Vector3) + (along * cos(a) + Vector3.UP * sin(a)) * q * float(e[3]) + out * (0.035 + float(e[4]) * (1.0 - q * 0.75) * lerpf(0.6, 1.0, _h(j, i + 1.0)))
		var way := (Vector3.DOWN + along * (cos(a) * 0.7 + 0.5 * (_h(j, i + 2.0) - 0.5)) + out * lerpf(0.15, 0.7, _h(j, i + 3.0))).normalized()
		var L := lerpf(0.085, 0.135, _h(j, i + 4.0))
		var c: Color = (e[5] as Color).lightened(0.2 * _h(j, i + 5.0)).darkened(0.12 * _h(i, j + 6.0))
		_leaf(lf, at - way * L * 0.4, at - way * L * 0.08, at + way * L * 0.6, L * 0.44, L * 0.2, _c(c, 0.35), _h(j, i))


static func _daisy(k: Dictionary, p: Vector3, up: Vector3, r: float, white: Color, eye: Color, seed: float) -> void:
	var b := _b(k, "x_leaf")
	var x := up.cross(Vector3.RIGHT).normalized()
	var z := x.cross(up)
	for i in 8:
		var a := TAU * i / 8.0 + seed * 6.0
		var d := x * cos(a) + z * sin(a)
		var e := x * -sin(a) + z * cos(a)
		var c := _c(white, 0.0)
		b.tri(Transform3D(), [p + d * r * 0.2, up, c, Vector2(0, 0.1)], [p + d * r - e * r * 0.3 - up * r * 0.12, up, c, Vector2(-0.8, 0.9)], [p + d * r + e * r * 0.3 - up * r * 0.12, up, c, Vector2(0.8, 0.9)], 0.5)
	_grown(k, 1.0, Transform3D(Basis(x, up, x.cross(up)), p - up * 0.001), [[r * 0.4, 0.0], [r * 0.3, r * 0.22], [0.0, r * 0.32]], 6, Vector2(7.0, 500.0), eye, seed)


# The abbot's seat: a molded step, a seat with a blind arcade under a rounded nosing, scrolled arms, a traceried back under a cornice.
static func _throne(k: Dictionary, lean: bool) -> void:
	const F := CL_F
	const Z := CL_BACK
	var M := MARBLE
	var gold := Color(0.93, 0.74, 0.32)
	_tier(k, "i_marble", Vector3(0, F, Z + 0.4), Basis(), 0.62, 0.4, [[0.0, 0.0], [0.0, 0.042, 0.5], [0.006, 0.05, 0.0], [0.032, 0.055, 0.8], [0.036, 0.074, 0.9], [0.018, 0.083, 0.6], [0.002, 0.09, 0.3], [0.0, 0.102, 0.0], [0.005, 0.114, 0.0], [0.02, 0.12, 0.3]], M.darkened(0.08), 0.21,
			{"sides": 11, "dirt": func(y: float) -> float: return 0.55 - y * 5.0})
	# the seat
	var at := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, F + y, Z + z)
	_mould(k, "i_marble", at.call(-0.442, 0.0, 0.0), at.call(0.442, 0.0, 0.0), Vector3.BACK, Vector3.UP, [[0.556, 0.119], [0.556, 0.142, 0.4], [0.545, 0.152, 0.7], [0.54, 0.16], [0.54, 0.528], [0.546, 0.536, 0.7], [0.568, 0.546, 0.4], [0.579, 0.56, 0.0], [0.58, 0.578, 0.0], [0.573, 0.593, 0.0], [0.555, 0.6, 0.3], [0.1, 0.6]], M.darkened(0.03), 0.4, {"uv": Vector2(0.0, 0.0)})
	for sx: float in [-1.0, 1.0]:   # (the nose's ends, past the arms' waists)
		var q := []
		for p: Vector2 in [Vector2(0.53, 0.528), Vector2(0.546, 0.536), Vector2(0.568, 0.546), Vector2(0.579, 0.56), Vector2(0.58, 0.578), Vector2(0.573, 0.593), Vector2(0.555, 0.6), Vector2(0.53, 0.6)]:
			q.append([at.call(sx * 0.442, p.y, p.x), Vector3(sx, 0, 0), _c(M, 0.7), Vector2.ZERO])
		for i in range(1, q.size() - 1):
			_b(k, "i_marble").tri(Transform3D(), q[0], q[i], q[i + 1], 0.4)
	var fs := Transform3D(Basis(), at.call(0.0, 0.0, 0.54))
	var n := 3 if lean else 5
	for i in 3:
		var x := (i - 1) * 0.284
		var arch := [Vector2(x - 0.118, 0.165), Vector2(x - 0.118, 0.33)] + _arc(Vector2(x + 0.06, 0.33), 0.178, 172.0, 112.0, n) + _arc(Vector2(x - 0.06, 0.33), 0.178, 68.0, 8.0, n) + [Vector2(x + 0.118, 0.33), Vector2(x + 0.118, 0.165)]
		_bead(k, "i_marble", fs, arch, 0.026, 0.014, M, 0.4, {"lean": lean})
		if not lean:
			var small := []
			for p: Vector2 in arch:
				small.append(Vector2(x + (p.x - x) * 0.74, 0.165 + (p.y - 0.165) * 0.88))
			_bead(k, "i_marble", fs, small, 0.012, 0.007, M, 0.4, {"lean": true})
		_turn(k, "x_gilt", fs * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.36, 0.0)), [[0.027, 0.0], [0.024, 0.006], [0.015, 0.004], [0.011, 0.012], [0.0, 0.015]], 8, gold, 0.3)
	_mould(k, "x_gilt", at.call(-0.442, 0.518, 0.54), at.call(0.442, 0.518, 0.54), Vector3.BACK, Vector3.UP, [[0.0, 0.0], [0.006, 0.003], [0.006, 0.008], [0.0, 0.011]], gold, 0.2)
	# the back
	_tier(k, "i_marble", at.call(0.0, 0.6, 0.06), Basis(), 0.5, 0.06, [[0.012, 0.0], [0.012, 0.45, 0.6], [0.006, 0.459, 0.5], [0.001, 0.468, 0.1], [0.0, 0.484, 0.0], [0.006, 0.496, 0.1], [0.013, 0.5, 0.9], [0.013, 0.527, 0.4], [0.02, 0.542, 0.0], [0.036, 0.55, 0.2]], M, 0.63, {"sides": 11})
	_mould(k, "x_gilt", at.call(-0.486, 1.106, 0.107), at.call(0.486, 1.106, 0.107), Vector3.BACK, Vector3.UP, [[0.0, 0.0], [0.005, 0.003], [0.005, 0.01], [0.0, 0.013]], gold, 0.2)
	var fb := Transform3D(Basis(), at.call(0.0, 0.0, 0.108))
	_bead(k, "i_marble", fb, [Vector2(-0.415, 0.622), Vector2(0.415, 0.622), Vector2(0.415, 1.03), Vector2(-0.415, 1.03)], 0.024, 0.012, M, 0.63, {"loop": true})
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.29
		_bead(k, "i_marble", fb, [Vector2(x - 0.085, 0.652), Vector2(x - 0.085, 0.86)] + _arc(Vector2(x + 0.045, 0.86), 0.13, 174.0, 112.0, n) + _arc(Vector2(x - 0.045, 0.86), 0.13, 68.0, 6.0, n) + [Vector2(x + 0.085, 0.86), Vector2(x + 0.085, 0.652)], 0.02, 0.011, M, 0.63, {"lean": lean})
		_bead(k, "i_marble", fb, _arc(Vector2(x, 0.875), 0.03, 0.0, 324.0, 9), 0.013, 0.008, M, 0.63, {"loop": true, "lean": true})
		_bead(k, "i_marble", fb, [Vector2(x, 0.652), Vector2(x, 0.83)], 0.013, 0.008, M, 0.63, {"lean": true})
	var mid := Vector2(0.0, 0.826)
	var rg := 14 if lean else 22
	_bead(k, "i_marble", fb, _arc(mid, 0.158, 0.0, 360.0 - 360.0 / rg, rg - 1), 0.024, 0.014, M, 0.63, {"loop": true, "lean": lean})
	var pet := []
	var pn := 24 if lean else 32
	for i in pn:
		var a := TAU * i / pn
		pet.append(mid + Vector2(cos(a), sin(a)) * (0.098 + 0.034 * absf(cos(a * 2.0)) ** 0.6))
	_bead(k, "i_marble", fb, pet, 0.014, 0.009, M, 0.63, {"loop": true, "lean": true})
	_turn(k, "x_gilt", fb * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.826, 0.0)), [[0.05, 0.0], [0.047, 0.009], [0.034, 0.007], [0.028, 0.012], [0.018, 0.022], [0.0, 0.026]], 10 if lean else 14, gold, 0.3)
	# the arms: a scroll at the front, a gilded knob at the back
	for sx: float in [-1.0, 1.0]:
		var out := [Vector2(-0.598, 0.121), Vector2(-0.012, 0.121), Vector2(-0.012, 0.88), Vector2(-0.49, 0.88), Vector2(-0.532, 0.874), Vector2(-0.568, 0.855), Vector2(-0.592, 0.824), Vector2(-0.6, 0.787), Vector2(-0.592, 0.75), Vector2(-0.57, 0.722), Vector2(-0.55, 0.706), Vector2(-0.545, 0.684), Vector2(-0.545, 0.31), Vector2(-0.552, 0.255), Vector2(-0.583, 0.222), Vector2(-0.598, 0.19)]
		var fr := Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT), at.call(sx * 0.5 + 0.06, 0.0, 0.0))
		_cutout(k, "i_marble", fr, out, 0.12, 0.01, M.darkened(0.02), 0.5 + sx * 0.13, {"uv": func(p: Vector2, _e: float) -> Vector2: return Vector2(clampf(0.5 - (p.y - 0.12) * 3.0, 0.0, 0.5), 0.0)})
		for s: float in [-1.0, 1.0]:
			var ff := Transform3D(Basis(Vector3(0, 0, -s), Vector3.UP, Vector3(s, 0, 0)), at.call(sx * 0.5 + s * 0.06, 0.0, 0.0))
			var curl := []
			var cn := 13 if lean else 20
			for i in cn:
				var t := float(i) / (cn - 1)
				var a := deg_to_rad(80.0) + t * TAU * 1.35
				curl.append(Vector2(-s * 0.531, 0.806) + Vector2(cos(a) * -s * -1.0, sin(a)) * lerpf(0.056, 0.012, t))
			_bead(k, "i_marble", ff, curl, 0.014, 0.007, M, 0.5, {"lean": true})
			if s == sx:   # (its outer side is paneled)
				var q := [Vector2(-s * 0.085, 0.19), Vector2(-s * 0.47, 0.19), Vector2(-s * 0.47, 0.79), Vector2(-s * 0.085, 0.79)]
				_bead(k, "i_marble", ff, q if s < 0.0 else [q[1], q[0], q[3], q[2]], 0.02, 0.009, M, 0.5, {"loop": true, "lean": lean})
		_turn(k, "x_gilt", Transform3D(Basis(), at.call(sx * 0.5, 0.879, 0.0825)), [[0.041, 0.0], [0.043, 0.008], [0.034, 0.016], [0.018, 0.024], [0.017, 0.031], [0.034, 0.044], [0.042, 0.062], [0.035, 0.081], [0.016, 0.095], [0.0, 0.099]], 9 if lean else 14, gold, 0.6)


# The lectern: a stepped foot, a turned marble post with a gilded collar, a sloping desk.
static func _lectern(k: Dictionary, lean: bool) -> void:
	var c := Vector3(0.0, CL_F, CL_Z - 10.2)
	_tier(k, "i_marble", c, Basis(), 0.38, 0.38, [[0.0, 0.0], [0.0, 0.036, 0.5], [0.006, 0.044, 0.0], [0.03, 0.048, 0.8], [0.034, 0.062, 0.9], [0.016, 0.07, 0.6], [0.0, 0.078, 0.1], [0.002, 0.09, 0.0], [0.016, 0.1, 0.2]], MARBLE.darkened(0.08), 0.83, {"dirt": func(y: float) -> float: return 0.55 - y * 5.0})
	_turn(k, "i_marble", Transform3D(Basis(), c + Vector3.UP * 0.0995), [[0.118, 0.0, 0.6], [0.125, 0.014, 0.0], [0.118, 0.03, 0.0], [0.092, 0.037, 0.8], [0.088, 0.047, 0.8], [0.098, 0.06, 0.0], [0.087, 0.073, 0.5], [0.072, 0.092], [0.066, 0.36], [0.069, 0.71], [0.069, 0.752], [0.078, 0.778, 0.7], [0.104, 0.804, 0.1], [0.108, 0.818, 0.0], [0.108, 0.831, 0.4]], 12 if lean else 20, MARBLE, 0.27, {"dirt": 0.08})
	_turn(k, "x_gilt", Transform3D(Basis(), c + Vector3.UP * 0.83), [[0.066, 0.0], [0.079, 0.006], [0.082, 0.015], [0.079, 0.024], [0.066, 0.03]], 12 if lean else 20, Color(0.93, 0.74, 0.32), 0.4)
	_slope(k, c + Vector3.UP * 0.93, 0.62, 0.46, 0.5, PEW_D.lightened(0.03), 41.0)


# A reading desk on two turned posts, each on a shaped foot, a rail between them.
static func _reading_desk(k: Dictionary, c: Vector3, lean: bool, seed: float) -> void:
	for lx: float in [-0.48, 0.48]:
		_foot(k, c + Vector3(lx, 0, 0), Vector3.BACK, Vector3.RIGHT, 0.22, 0.09, seed + lx, "h_wood", CL_OAK.darkened(0.1), 1.17)
		_bar(k, c + Vector3(lx, 0.079, 0), c + Vector3(lx, 0.30, 0), Vector3.BACK, 0.07, 0.07, CL_OAK, seed + lx * 2.0, {"bucket": "h_wood", "skip": 48, "r": 0.01})
		_bar(k, c + Vector3(lx, 0.72, 0), c + Vector3(lx, 0.86, 0), Vector3.BACK, 0.07, 0.07, CL_OAK, seed + lx * 3.0, {"bucket": "h_wood", "skip": 48, "r": 0.01})
		_turn(k, "h_wood", Transform3D(Basis(), c + Vector3(lx, 0.298, 0)), [[0.033, 0.0, 0.5], [0.021, 0.022, 0.9], [0.030, 0.04, 0.1], [0.022, 0.058, 0.8], [0.031, 0.18, 0.9], [0.026, 0.34, 1.0], [0.020, 0.375, 0.8], [0.030, 0.392, 0.1], [0.021, 0.407, 0.8], [0.033, 0.424, 0.5]], 8 if lean else 12, CL_OAK, fposmod(seed * 0.3 + lx, 0.98), {"wood": true})
	_bar(k, c + Vector3(-0.445, 0.235, 0), c + Vector3(0.445, 0.235, 0), Vector3.BACK, 0.07, 0.05, CL_OAK.darkened(0.06), seed + 5.0, {"bucket": "h_wood", "skip": 48, "r": 0.008})
	_slope(k, c + Vector3.UP * 0.86, 1.1, 0.5, 0.36, CL_OAK.lightened(0.04), seed + 8.0)


# A sloping desk top, its foot's middle at `at`: boards let into a cleat at either end, a shaped box under it, a gilded ledge.
static func _slope(k: Dictionary, at: Vector3, w: float, deep: float, rise: float, col: Color, seed: float) -> void:
	var tilt := atan2(rise * 0.4, deep)
	var bas := Basis(Vector3.RIGHT, tilt)
	var c := at + Vector3(0.0, rise * 0.2 + 0.03, 0.0)
	var S := deep * 0.5 / cos(tilt)
	var W := {"bucket": "h_wood"}
	var u := w * 0.5 - 0.055   # (the boards run a centimeter into the cleats)
	for i in 3:
		var z := lerpf(-S, S, (i + 0.5) / 3.0)
		_bar(k, c + bas * Vector3(-u - 0.01, 0, z), c + bas * Vector3(u + 0.01, 0, z), bas.y, 2.0 * S / 3.0 - 0.0015, 0.034, col.lightened(0.05 * _h(i, seed)), seed + i * 2.7, {"bucket": "h_wood", "skip": 48, "r": 0.004})
	for s: float in [-1.0, 1.0]:
		_bar(k, c + bas * Vector3(s * (u + 0.0275), 0.0, -S - 0.004), c + bas * Vector3(s * (u + 0.0275), 0.0, S), bas.y, 0.055, 0.046, col.darkened(0.12), seed + 9.0 + s, {"bucket": "h_wood", "r": 0.007})
	# the box under it: front, back, and two sides that follow the slope
	var hz := deep * 0.4
	var hx := w * 0.5 - 0.04
	var under := func(z: float) -> float: return -tan(tilt) * z - 0.021 / cos(tilt)
	var low := minf(-0.1, float(under.call(hz)) - 0.036)
	for s: float in [-1.0, 1.0]:
		var fr := Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3.RIGHT), c + Vector3(s * hx + 0.009, 0, 0))
		_cutout(k, "h_wood", fr, [Vector2(-hz, low + 0.02), Vector2(-hz + 0.03, low + 0.004), Vector2(-hz + 0.07, low), Vector2(-0.04, low + 0.014), Vector2(0.04, low + 0.014), Vector2(hz - 0.07, low), Vector2(hz - 0.03, low + 0.004), Vector2(hz, low + 0.02), Vector2(hz, under.call(-hz)), Vector2(-hz, under.call(hz))], 0.018, 0.003, col.darkened(0.14), fposmod(seed * 0.4 + s * 0.2, 0.98), {"uv": func(p: Vector2, e: float) -> Vector2: return Vector2(4.0 + p.x, p.y + e)})
		var top: float = under.call(s * hz)
		var mid := (low + 0.02 + top) * 0.5
		_bar(k, c + Vector3(-hx + 0.005, mid, s * (hz - 0.013)), c + Vector3(hx - 0.005, mid, s * (hz - 0.013)), Vector3(0, 0, s), top - low - 0.02, 0.018, col.darkened(0.16), seed + 14.0 + s, {"bucket": "h_wood", "skip": 48, "r": 0.003})
	# the ledge: a gilded molding a book rests against
	var l := c + bas * Vector3(0.0, 0.03, S - 0.015)
	_bar(k, l - Vector3.RIGHT * (w * 0.5 + 0.006), l + Vector3.RIGHT * (w * 0.5 + 0.006), bas.z, 0.05, 0.022, Color(0.93, 0.74, 0.32), seed, {"bucket": "x_gilt", "r": 0.0075, "seg": 2})


# ================================================================ the crooked crypt (151)

static var _crypt := {}


static func crypt(root: Node3D, look: int, CC, pl: Dictionary) -> void:
	if not _crypt.has(look):
		var k := {}
		var crust: float = {"moss": 0.0, "soot": 10.0, "ash": 20.0}[pl["crust"]]
		_tomb(k, CC, pl["dress"], crust)
		_shelf(k, CC, pl["dress"], crust)
		_parapet(k, CC, pl["stone"], pl["dress"], crust)
		_crypt[look] = _mesh(k)
	_put(root, _crypt[look])


# The tomb: a molded plinth, a chest with a frame of rails and pilasters round sunk panels (an urn under a leaning arch in each),
# a roundel at either end for its skull, and the lid pushed askew: a molded slab under four slopes that meet at a ridge.
static func _tomb(k: Dictionary, CC, col: Color, crust: float) -> void:
	var S: Vector3 = CC.SARC
	var low := func(y: float) -> float: return clampf(0.75 - y * 1.6, 0.0, 0.8)
	_tier(k, "i_stone", S, Basis(), 0.62, 1.28, [[0.0, 0.0], [0.0, 0.094, 0.6], [0.010, 0.108, 0.0], [0.034, 0.115, 0.8], [0.038, 0.128, 0.9], [0.05, 0.14, 0.2]], col.darkened(0.12), 3.1, {"kind": crust, "cut": 3, "dirt": low, "lies": 0.55})
	var b := _b(k, "i_stone", crust)
	var I := Transform3D()
	const IN := 0.466   # (the panels' ground, behind the rails)
	const Y0 := 0.14
	const Y1 := 0.86
	for s in 4:
		var n: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD][s]
		var side := n.cross(Vector3.UP) * -1.0   # (to the right as you look at it)
		var long := s < 2
		var half := 1.15 if long else IN + 0.004   # (the long sides keep the corners)
		var out := (0.5 if long else 1.1465) - 0.034   # (the ends' frames a hair behind the corners')
		var put := func(u: float, y: float, d: float) -> Vector3: return S + n * (out + d) + side * u + Vector3.UP * y
		var lay := Basis(side, n, side.cross(n))   # (a block's own up looks out of the wall)
		var ground := func(u: float, y: float) -> Array: return [put.call(u, y, 0.0), n, _c(col.darkened(0.08), 1.0), Vector2(clampf(0.7 - y * 0.5, 0.0, 1.0), 0.0)]
		b = _b(k, "i_stone", crust)
		b.quad(I, ground.call(-half, Y0), ground.call(half, Y0), ground.call(half, Y1), ground.call(-half, Y1), 5.3 + s)
		var step := [[0.0, 0.0, 0.9], [0.0, 0.022, 0.6], [0.008, 0.032, 0.0], [0.013, 0.034, 0.3]]
		var o := {"kind": crust, "dirt": func(_y: float) -> float: return 0.35, "lies": 0.0}
		_tier(k, "i_stone", put.call(0.0, 0.20, 0.0), lay, half, 0.06, step, col.darkened(0.04), 7.7 + s, o)
		_tier(k, "i_stone", put.call(0.0, 0.80, 0.0), lay, half, 0.06, step, col, 8.9 + s, {"kind": crust, "dirt": func(_y: float) -> float: return 0.1})
		for u: float in ([-1.105, -0.375, 0.375, 1.105] if long else [-0.425, 0.425]):
			_tier(k, "i_stone", put.call(u, 0.5, 0.0), lay, 0.045 if absf(u) > 0.4 else 0.05, 0.2385, step, col.lightened(0.02), 11.0 + s * 3.0 + u, {"kind": crust, "dirt": func(_y: float) -> float: return 0.2})
		if long:   # (the back of the corner block, past the end's ground)
			for e: float in [-1.0, 1.0]:
				var q := []
				for p: Vector2 in [Vector2(1.105, Y0), Vector2(1.15, Y0), Vector2(1.15, Y1), Vector2(1.105, Y1)]:
					q.append([put.call(e * p.x, p.y, 0.0), -n, _c(col, 0.8), Vector2(0.4, 0.0)])
				b.quad(I, q[0], q[1], q[2], q[3], 5.3 + s)
		else:   # (a roundel; the skull's cut back lies on it)
			_turn(k, "i_stone", Transform3D(lay, put.call(0.0, 0.565, 0.0)), [[0.205, 0.0, 0.9], [0.205, 0.012, 0.4], [0.192, 0.026, 0.0], [0.176, 0.026, 0.2], [0.168, 0.016, 0.9], [0.158, 0.016, 0.9], [0.148, 0.0385, 0.1], [0.0, 0.0385]], 20, col.lightened(0.02), 13.0 + s, {"kind": crust, "dirt": 0.25})
			for sx: float in [-1.0, 1.0]:   # (a leaf in each upper corner)
				_turn(k, "i_stone", Transform3D(Basis(lay.x, lay.y * 0.7, lay.z), put.call(sx * 0.33, 0.35, 0.0)), [[0.04, 0.0, 0.9], [0.034, 0.018, 0.2], [0.018, 0.03, 0.1], [0.0, 0.034, 0.1]], 8, col, 2.0, {"kind": crust, "dirt": 0.2})
			continue
		var fr := Transform3D(Basis(side, Vector3.UP, n), put.call(0.0, 0.0, 0.0))
		for i in 3:
			var c := (i - 1) * 0.74
			var lean: float = 0.03 * (1.0 if s == 0 else -1.0) * [1.0, -0.6, 0.8][i]   # (nothing in this crypt stands quite straight)
			var arch := []
			for p: Vector2 in [Vector2(-0.235, 0.285), Vector2(-0.235, 0.47), Vector2(-0.222, 0.545), Vector2(-0.18, 0.605), Vector2(-0.115, 0.64), Vector2(-0.05, 0.662), Vector2(0.0, 0.715), Vector2(0.05, 0.662), Vector2(0.115, 0.64), Vector2(0.18, 0.605), Vector2(0.222, 0.545), Vector2(0.235, 0.47), Vector2(0.235, 0.285)]:
				arch.append(Vector2(c + p.x + lean * (p.y - 0.285) / 0.43, p.y))
			_bead(k, "i_stone", fr, arch, 0.034, 0.022, col.lightened(0.03), 17.0 + i, {"kind": crust, "uv": Vector2(0.15, 0.0)})
			var u: float = c + lean * 0.4
			var urn := Transform3D(Basis(side, Vector3.UP, n * 0.32), put.call(u, 0.285, 0.004))
			_turn(k, "i_stone", urn, [[0.085, 0.0, 0.6], [0.085, 0.022, 0.0], [0.05, 0.034, 0.9], [0.03, 0.055, 0.9], [0.034, 0.075, 0.3], [0.072, 0.115, 0.7], [0.102, 0.17, 0.2], [0.106, 0.205, 0.0], [0.092, 0.232, 0.8], [0.066, 0.25, 0.9], [0.082, 0.266, 0.0], [0.074, 0.28, 0.2], [0.042, 0.298, 0.8], [0.024, 0.325, 0.0], [0.0, 0.345, 0.0]], 14, col.lightened(0.05), 19.0 + i + s * 5.0, {"kind": crust, "dirt": 0.25})
			for sx: float in [-1.0, 1.0]:   # (a swag from its lip to the arch's springing)
				var sw := []
				for j in 6:
					var t := j / 5.0
					sw.append(Vector2(u + sx * lerpf(0.09, 0.215, t), 0.485 - 0.085 * sin(t * PI) + 0.02 * t) if sx > 0.0 else Vector2(u - lerpf(0.215, 0.09, t), 0.485 - 0.085 * sin(t * PI) + 0.02 * (1.0 - t)))
				_bead(k, "i_stone", fr, sw, 0.022, 0.014, col, 23.0, {"kind": crust, "lean": true, "uv": Vector2(0.2, 0.0)})
	# the chest's rim and what you see of its inner sides where the lid is off
	b = _b(k, "i_stone", crust)
	for s in 4:
		var n: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD][s]
		var side := n.cross(Vector3.UP) * -1.0
		var a := 1.1125 if s < 2 else IN
		var d := IN if s < 2 else 1.1125
		var ia := 1.07 if s < 2 else 0.42
		var id := 0.42 if s < 2 else 1.07
		var rim := func(u: float, dd: float, y: float, nn: Vector3, dirt: float) -> Array: return [S + side * u + n * dd + Vector3.UP * y, nn, _c(col, 0.5), Vector2(dirt, 0.1)]
		b.quad(I, rim.call(-a, d, Y1, Vector3.UP, 0.1), rim.call(a, d, Y1, Vector3.UP, 0.1), rim.call(ia, id, Y1, Vector3.UP, 0.4), rim.call(-ia, id, Y1, Vector3.UP, 0.4), 4.0)
		b.quad(I, rim.call(-ia, id, Y1, -n, 0.5), rim.call(ia, id, Y1, -n, 0.5), rim.call(ia, id, 0.44, -n, 1.0), rim.call(-ia, id, 0.44, -n, 1.0), 4.0)
	# the lid
	var lid: Transform3D = CC._lid_xf()
	_tier(k, "i_stone", lid.origin, lid.basis, 0.56, 1.22, [[0.05, 0.0, 0.6], [0.034, 0.008, 0.5], [0.026, 0.024, 0.9], [0.008, 0.034, 0.6], [0.0, 0.046, 0.0], [0.0, 0.07, 0.2], [0.008, 0.084, 0.0], [0.024, 0.09, 0.4], [0.075, 0.0925, 0.9], [0.088, 0.105, 0.3], [0.1, 0.108, 0.8], [0.49, 0.166, 0.6], [0.505, 0.17, 0.0]], col.lightened(0.03), 29.0,
			{"kind": crust, "cut": 3, "dirt": func(y: float) -> float: return 0.25 if y < 0.05 else 0.05, "lies": 0.72})
	b = _b(k, "i_stone", crust)
	var under := []
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		under.append([Vector3(c.x * 0.51, 0.0, c.y * 1.17), Vector3.DOWN, _c(col.darkened(0.2), 1.0), Vector2(0.7, 0.0)])
	b.quad(lid, under[0], under[1], under[2], under[3], 29.0)
	for s: float in [-1.0, 1.0]:   # (a band carved along each long slope)
		var run := Vector3(-s * 0.39, 0.058, 0.0).normalized()
		var nn := Vector3(s * 0.058, 0.39, 0.0).normalized()
		var x := run.cross(nn)
		var fr := lid * Transform3D(Basis(x, run, nn), Vector3(s * 0.46, 0.1078, 0.0))
		var q := []
		for p: Vector2 in [Vector2(-0.94, 0.07), Vector2(0.94, 0.07), Vector2(0.69, 0.32), Vector2(-0.69, 0.32)]:
			q.append(p)
		_bead(k, "i_stone", fr, q, 0.03, 0.009, col.lightened(0.05), 31.0, {"kind": crust, "loop": true, "uv": Vector2(0.1, 0.0)})
		for i in 5:   # (and lozenges in it)
			var c := Vector2((i - 2) * 0.27, 0.195)
			_bead(k, "i_stone", fr, [c + Vector2(-0.085, 0.0), c + Vector2(0.0, -0.06), c + Vector2(0.085, 0.0), c + Vector2(0.0, 0.06)], 0.02, 0.007, col.lightened(0.05), 33.0, {"kind": crust, "loop": true, "lean": true, "uv": Vector2(0.1, 0.0)})


# Up in the mausoleum, leaning with its walls: the shelf (two slabs on two piers) and the ledge on its three brackets.
static func _shelf(k: Dictionary, CC, col: Color, crust: float) -> void:
	var lx: Transform3D = CC.lx()
	var F: float = CC.MF
	var bz: float = CC.MZ0 + CC.MT
	var nose := [[0.03, 0.0, 0.6], [0.013, 0.007, 0.4], [0.0, 0.022, 0.0], [0.0, 0.074, 0.3], [0.006, 0.09, 0.0], [0.022, 0.1, 0.3]]
	var slab := func(p: Vector3, hx: float, hz: float, rows: Array, seed: float) -> void:
		_tier(k, "i_stone", lx * p, lx.basis, hx, hz, rows, col.lightened(0.03), seed, {"kind": crust, "cut": 3, "dirt": func(y: float) -> float: return 0.3 if y < 0.02 else 0.05, "lies": 0.5})
		var b := _b(k, "i_stone", crust)
		var i0: float = rows[0][0]
		var q := []
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			q.append([p + Vector3(c.x * (hx - i0), 0.0, c.y * (hz - i0)), Vector3.DOWN, _c(col.darkened(0.12), 1.0), Vector2(0.55, 0.0)])
		b.quad(lx, q[0], q[1], q[2], q[3], seed)
	slab.call(Vector3(-1.1475, F + 0.88, bz + 0.225), 0.5505, 0.225, nose, 41.0)
	slab.call(Vector3(-0.0455, F + 0.88, bz + 0.225), 0.5445, 0.225, nose, 43.0)
	for px: float in [-1.55, 0.05]:
		var h: float = 0.88 - CC.FL
		_tier(k, "i_stone", lx * Vector3(px + 0.15, F + CC.FL, bz + 0.19), lx.basis, 0.15, 0.19, [[0.0, 0.0], [0.0, 0.092, 0.6], [0.009, 0.104, 0.0], [0.026, 0.11, 0.8], [0.032, 0.124, 0.9], [0.032, h - 0.13, 0.8], [0.024, h - 0.112, 0.3], [0.026, h - 0.096, 0.9], [0.004, h - 0.07, 0.4], [0.0, h - 0.05, 0.0], [0.0, h, 0.7]], col.darkened(0.03), 47.0 + px,
				{"kind": crust, "top": false, "sides": 11, "dirt": func(y: float) -> float: return clampf(0.8 - y * 2.2, 0.08, 0.8), "lies": 0.2})
	var wx: float = CC.MX0 + CC.MT
	var low := []
	for e: Array in nose:
		low.append([float(e[0]) * 0.8, float(e[1]) * 0.8, e[2]])
	for zz: Array in [[-2.9, -1.602], [-1.598, -0.2]]:
		slab.call(Vector3(wx + 0.15, F + 1.05, (zz[0] + zz[1]) * 0.5), 0.15, (zz[1] - zz[0]) * 0.5, low, 51.0 + zz[0])
	var pts := [Vector2(0.0, 0.0), Vector2(0.035, 0.006), Vector2(0.058, 0.03), Vector2(0.064, 0.07), Vector2(0.078, 0.108), Vector2(0.112, 0.132), Vector2(0.152, 0.142), Vector2(0.176, 0.162), Vector2(0.18, 0.19), Vector2(0.18, 0.219), Vector2(0.0, 0.219)]
	for z: float in [-2.6, -1.55, -0.5]:
		var fr := lx * Transform3D(Basis(), Vector3(wx - 0.004, F + 0.831, z + 0.085))
		_cutout(k, "i_stone", fr, pts, 0.17, 0.009, col, 57.0 + z, {"kind": crust, "uv": func(p: Vector2, _e: float) -> Vector2: return Vector2(clampf(0.5 - p.x * 2.0, 0.05, 0.5), 0.0)})


# The parapet round the stairwell: through-stones in three courses, a saddle coping of rounded blocks.
static func _parapet(k: Dictionary, CC, stone: Color, dress: Color, crust: float) -> void:
	var I := Transform3D()
	var g: Array = CC._guard()
	for w in g.size():
		var p0: Vector3 = g[w][0]
		var p1: Vector3 = g[w][1]
		var way := Vector3.BACK if w == 0 else Vector3.RIGHT
		var L := absf((p1 - p0).dot(way))
		var th := 0.5 * absf((p1 - p0).dot(Vector3.RIGHT if w == 0 else Vector3.BACK))
		var mid := Vector3((p0.x + p1.x) * 0.5, p0.y, p0.z) if w == 0 else Vector3(p0.x, p0.y, (p0.z + p1.z) * 0.5)
		var bas := Basis(way, Vector3.UP, way.cross(Vector3.UP))
		var H := p1.y - p0.y - 0.08
		# the mortar the stones lie in
		_tier(k, "i_stone", mid + way * L * 0.5, bas, L * 0.5 - 0.012, th - 0.012, [[0.0, 0.0], [0.0, H]], stone.darkened(0.35), 61.0 + w, {"kind": crust + 2.0, "top": false, "dirt": func(y: float) -> float: return clampf(0.7 - y, 0.1, 0.7)})
		var y := 0.0
		for c in 3:
			var h: float = H * [0.36, 0.34, 0.30][c]
			var u := 0.0
			var i := 0
			while u < L - 0.05:
				var len := lerpf(0.42, 0.74, _h(i + c * 5.0 + w * 3.0, 77.0)) if (i + c) % 2 == 0 else lerpf(0.3, 0.5, _h(i + c * 5.0, 78.0))
				if L - u - len < 0.28:
					len = L - u
				var hue := _wave(c * 3.0 + i * 1.7 + w) * 0.05
				var e := 0.0035
				_tier(k, "i_stone", mid + way * (u + len * 0.5) + Vector3.UP * (y + (0.0 if c == 0 else e)), bas, len * 0.5 - e, th, [[0.007, 0.0, 0.0], [0.0, 0.009, 0.5], [0.0, h - 0.009 - e * 2.0, 0.5], [0.008, h - e * 2.0, 0.0]], stone.lightened(0.10 + hue) if hue > 0.0 else stone.lightened(0.1).darkened(-hue), 63.0 + c * 7.0 + i * 2.3 + w * 13.0,
						{"kind": crust, "top": false, "dirt": func(yy: float) -> float: return clampf(0.75 - (y + yy) * 1.5, 0.05, 0.75), "lies": 0.3})
				u += len
				i += 1
			y += h
		# the coping
		var u0 := -0.03 if w == 0 else 0.034
		var u1 := L + 0.03
		var m := 3 if w == 0 else 2
		for i in m:
			var a := lerpf(u0, u1, float(i) / m) + (0.0 if i == 0 else 0.0025)
			var z := lerpf(u0, u1, float(i + 1) / m) - (0.0 if i == m - 1 else 0.0025)
			var at := mid + way * (a + z) * 0.5 + Vector3.UP * H
			_tier(k, "i_stone", at, bas, (z - a) * 0.5, th + 0.03, [[0.02, 0.0, 0.7], [0.004, 0.006, 0.3], [0.0, 0.016, 0.0], [0.002, 0.038, 0.2], [0.016, 0.06, 0.0], [0.042, 0.075, 0.0], [0.075, 0.08, 0.2]], dress.lightened(0.03), 81.0 + i * 3.0 + w * 7.0, {"kind": crust, "cut": 3, "dirt": func(yy: float) -> float: return 0.3 if yy < 0.02 else 0.05, "lies": 0.62})
			var b := _b(k, "i_stone", crust)
			var q := []
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				q.append([at + bas * Vector3(c.x * ((z - a) * 0.5 - 0.02), 0.0, c.y * (th + 0.01)), Vector3.DOWN, _c(dress.darkened(0.12), 1.0), Vector2(0.5, 0.0)])
			b.quad(I, q[0], q[1], q[2], q[3], 5.0)
