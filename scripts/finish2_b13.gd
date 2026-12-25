# Close-up finish for the insides of two schools and two towers (Dec 23): the angel school's walls, desks, cushions and halo
# lamps, the demon school's globe, the Darkhouse's heart, the lighthouse's stone newel, its lamp room and its lens. The
# buildings keep their sizes, what you bump into and their names; angel_school_inside.gd, classroom.gd, demon_school_room.gd,
# darkhouse.gd and lighthouse.gd call in here for the drawing.
#
# Built with finish_switches.gd's bags (every normal written, none worked out), its "sw_" surfaces and fine_kit.gd's "x_" ones.
# Its own surfaces are fine_shaders.gd modes 120 to 124 (MODES); the heart and the lens turn or beat, so they have shaders of
# their own below. No random generator (SW._h gives each number its own), no particles, no instance uniforms.
extends RefCounted

const SW = preload("res://scripts/finish_switches.gd")
const FK = preload("res://scripts/fine_kit.gd")

const MODES := {"b13_wall": 120, "b13_desk": 121, "b13_newel": 122, "b13_plush": 123, "b13_globe": 124}

const BRASS := Color(0.9, 0.68, 0.33, 0.0)
const IRON := Color(0.17, 0.165, 0.165, 0.3)

static var _mats := {}
static var _built := {}


static func material(bucket: String) -> Material:
	if not MODES.has(bucket):
		return SW.material(bucket)
	if not _mats.has(bucket):
		var m := ShaderMaterial.new()
		m.shader = (FK.material("x_iron") as ShaderMaterial).shader   # (the one SOLID shader, already warmed up)
		m.set_shader_parameter("mode", MODES[bucket])
		_mats[bucket] = m
	return _mats[bucket]


# The meshes make(k) fills, once a key: [[bucket, mesh], ...].
static func made(key: String, make: Callable) -> Array:
	if not _built.has(key):
		var k := {}
		make.call(k)
		_built[key] = SW._end(k)
	return _built[key]


# ...added to a mesh a building already draws, a surface each. other(bucket): the building's own materials.
static func join(mesh: ArrayMesh, meshes: Array, other := Callable()) -> void:
	for e: Array in meshes:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, (e[1] as ArrayMesh).surface_get_arrays(0))
		var own: bool = String(e[0]).begins_with("b13_") or SW.owns(e[0])
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(e[0]) if own else other.call(e[0]))


# ...or under root as one mesh of its own, looks only.
static func put(root: Node3D, name: String, key: String, meshes: Array, other := Callable()) -> void:
	if not _built.has("put_" + key):
		var mesh := ArrayMesh.new()
		join(mesh, meshes, other)
		_built["put_" + key] = mesh
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = _built["put_" + key]
	mi.set_meta("no_collide", true)
	mi.set_meta("clean", true)
	root.add_child(mi)


# The mesh again without the faces that lie flat on another one (a pot's underside on its shelf, the shelf under the pot): no
# one can ever see them. floors: what else things stand on, [height, x from, to, z from, to]. Surfaces in `skip` stay whole
# (things their shaders move). A face goes when it is covered at its middle, along its edges and by its corners, 4 mm away at
# most. Two faces back to back in one plane that share a corner are a sheet with two sides (a pool, a card), never one thing on
# another.
static func settle(mesh: ArrayMesh, floors: Array, skip: Array) -> ArrayMesh:
	const CELL := 0.12
	var arrs := []
	for s in mesh.get_surface_count():
		arrs.append(mesh.surface_get_arrays(s))
		if arrs[s][Mesh.ARRAY_INDEX] == null:   # (three corners a face, none shared)
			arrs[s][Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrs[s][Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
	var gone := {}   # (surface -> {place in its index: true})
	for ax: int in [1, 0, 2]:
		var near := 0.004 if ax == 1 else 0.0015   # (upright faces: only what really touches)
		var flat := 0.003 if ax == 1 else 0.001
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		var faces := [[], []]   # (looking up it, looking down it: [surface, place in its index, how far along, three corners across])
		for s in arrs.size():
			if s in skip:
				continue
			var vs: PackedVector3Array = arrs[s][Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = arrs[s][Mesh.ARRAY_INDEX]
			for t in range(0, idx.size(), 3):
				var a := vs[idx[t]]
				var b := vs[idx[t + 1]]
				if absf(a[ax] - b[ax]) > flat:   # (level, or near enough)
					continue
				var c := vs[idx[t + 2]]
				if absf(a[ax] - c[ax]) > flat:
					continue
				var n := (c - a).cross(b - a)
				if absf(n[ax]) > 1e-9 and absf(n[ax]) > n.length() * 0.995:   # (truly level: a tiny face is within `flat` whichever way it looks)
					faces[0 if n[ax] > 0.0 else 1].append([s, t, a[ax], Vector2(a[u], a[v]), Vector2(b[u], b[v]), Vector2(c[u], c[v])])
		var hash := [{}, {}]
		for w in 2:
			for i: int in faces[w].size():
				var f: Array = faces[w][i]
				var lo := (f[3] as Vector2).min(f[4]).min(f[5])
				var hi := (f[3] as Vector2).max(f[4]).max(f[5])
				for x in range(floori(lo.x / CELL), floori(hi.x / CELL) + 1):
					for z in range(floori(lo.y / CELL), floori(hi.y / CELL) + 1):
						var key := Vector3i(x, floori(float(f[2]) / CELL), z)
						if not hash[w].has(key):
							hash[w][key] = PackedInt32Array()
						hash[w][key].append(i)
		for w in 2:
			var way := 1.0 if w == 0 else -1.0   # (where it looks)
			for f: Array in faces[w]:
				var y0 := floori((float(f[2]) - (0.0005 if w == 0 else near)) / CELL)
				var y1 := floori((float(f[2]) + (near if w == 0 else 0.0005)) / CELL)
				var m: Vector2 = (f[3] + f[4] + f[5]) / 3.0
				var hid := true
				for q: Vector2 in [m, f[3], f[4], f[5], (f[3] + f[4]) * 0.5, (f[4] + f[5]) * 0.5, (f[5] + f[3]) * 0.5]:
					var e := q.move_toward(m, minf(q.distance_to(m) * 0.06, 0.002))   # (2 mm in at most: a big face may stand out by a narrow rim)
					var met := false
					if ax == 1 and w == 1:   # (floors: [height, x from, x to, z from, z to]; across is z, then x)
						for fl: Array in floors:
							if absf(float(f[2]) - float(fl[0])) < near and e.y > fl[1] and e.y < fl[2] and e.x > fl[3] and e.x < fl[4]:
								met = true
								break
					for y in range(y0, y1 + 1):
						if met:
							break
						for i: int in hash[1 - w].get(Vector3i(floori(e.x / CELL), y, floori(e.y / CELL)), PackedInt32Array()):
							var o: Array = faces[1 - w][i]
							var dy := (float(o[2]) - float(f[2])) * way
							if dy > -0.0005 and dy < near and not (dy < 0.0005 and _corner(f, o)) and Geometry2D.point_is_inside_triangle(e, o[3], o[4], o[5]):
								met = true
								break
					if not met:
						hid = false
						break
				if hid:
					if not gone.has(f[0]):
						gone[f[0]] = {}
					gone[f[0]][f[1]] = true
	var out := ArrayMesh.new()
	for s in arrs.size():
		var arr: Array = arrs[s]
		if gone.has(s):
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var left := PackedInt32Array()
			for t in range(0, idx.size(), 3):
				if not gone[s].has(t):
					left.append(idx[t])
					left.append(idx[t + 1])
					left.append(idx[t + 2])
			if left.is_empty():
				continue
			arr[Mesh.ARRAY_INDEX] = left
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
	return out


# Do two of settle()'s faces share a corner?
static func _corner(f: Array, o: Array) -> bool:
	for i in [3, 4, 5]:
		for j in [3, 4, 5]:
			if (f[i] as Vector2).distance_squared_to(o[j]) < 1e-8:
				return true
	return false


# ---------------------------------------------------------------- shapes

static func _c(c: Color, a: float) -> Color:
	return Color(c.r, c.g, c.b, a)


# Turned round y: prof [[radius, height, alpha, dirt, colour?], ...] up the outside (and back down the inside). Where the line
# turns by more than about 40 degrees the edge is crisp, else it is rounded over. metres: UV round and along in metres.
static func turned(b: SW.Bag, xf: Transform3D, prof: Array, n: int, col: Color, seed := 0.1, metres := false) -> void:
	var m := prof.size()
	var dir := []
	for i in m - 1:
		var d := Vector2(float(prof[i + 1][0]) - float(prof[i][0]), float(prof[i + 1][1]) - float(prof[i][1])).normalized()
		dir.append(Vector2(d.y, -d.x))   # (out, up)
	var cs := []
	for j in n + 1:
		var a := TAU * (j % n) / n
		cs.append(Vector2(cos(a), sin(a)))
	var run := 0.0
	var cc := col
	var rows := []
	for i in m:
		if prof[i].size() > 4:
			cc = prof[i][4]
		if i > 0:
			run += Vector2(prof[i][0], prof[i][1]).distance_to(Vector2(prof[i - 1][0], prof[i - 1][1]))
		rows.append([Vector2(prof[i][0], prof[i][1]), _c(cc, prof[i][2] if prof[i].size() > 2 else 1.0), prof[i][3] if prof[i].size() > 3 else 0.0, run])
	for i in m - 1:
		var n0: Vector2 = dir[i]
		var n1: Vector2 = dir[i]
		if i > 0 and n0.dot(dir[i - 1]) > 0.76:
			n0 = (n0 + dir[i - 1]).normalized()
		if i < m - 2 and n1.dot(dir[i + 1]) > 0.76:
			n1 = (n1 + dir[i + 1]).normalized()
		var p: Array = rows[i]
		var q: Array = rows[i + 1]
		for j in n:
			var c0: Vector2 = cs[j]
			var c1: Vector2 = cs[j + 1]
			var u0 := TAU * j / n
			var u1 := TAU * (j + 1) / n
			var at := func(row: Array, nn: Vector2, c: Vector2, u: float) -> Array:
				return [Vector3(c.x * row[0].x, row[0].y, c.y * row[0].x), Vector3(c.x * nn.x, nn.y, c.y * nn.x), row[1],
						Vector2(u * row[0].x, row[3]) if metres else Vector2(row[2], 0.0)]
			b.quad(xf, at.call(p, n0, c0, u0), at.call(q, n1, c0, u0), at.call(q, n1, c1, u1), at.call(p, n0, c1, u1), seed)


# A pipe along pts (smooth through them), radii and colours one for each; UV x its dirt or metres round, y metres along.
static func pipe(b: SW.Bag, pts: Array, radii: Array, cols, n: int, seed := 0.1, side := Vector3.RIGHT, inside := false, uv := 0) -> void:
	var m := pts.size()
	var sd := side
	var rows := []
	var run := 0.0
	for i in m:
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var z: Vector3 = pts[mini(i + 1, m - 1)]
		var t := (z - a).normalized()
		sd = sd - t * sd.dot(t)
		if sd.length() < 0.01:
			sd = t.cross(Vector3.FORWARD if absf(t.z) < 0.9 else Vector3.RIGHT)
		sd = sd.normalized()
		var up := t.cross(sd)
		if i > 0:
			run += (pts[i] as Vector3).distance_to(pts[i - 1])
		var lean := (float(radii[mini(i + 1, m - 1)]) - float(radii[maxi(i - 1, 0)])) / maxf(a.distance_to(z), 0.0001)
		var c: Color = cols[i] if cols is Array else cols
		var line := []
		for j in n + 1:
			var an := TAU * (j % n) / n
			var d := sd * cos(an) + up * sin(an)
			var nn := (d - t * lean).normalized()
			line.append([(pts[i] as Vector3) + d * float(radii[i]), -nn if inside else nn, c, Vector2(float(radii[i]) * TAU * j / n if uv == 1 else 0.0, run)])
		rows.append(line)
	for i in m - 1:
		for j in n:
			b.quad(Transform3D(), rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1], seed)


# Points a little closer together, on a smooth curve through pts.
static func smooth(pts: Array, n: int) -> Array:
	var out := []
	var m := pts.size()
	for i in m - 1:
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p0: Vector3 = pts[i - 1] if i > 0 else p1 * 2.0 - p2
		var p3: Vector3 = pts[i + 2] if i < m - 2 else p2 * 2.0 - p1
		for j in n:
			out.append(p1.cubic_interpolate(p2, p0, p3, float(j) / n))
	out.append(pts[m - 1])
	return out


static func spread(vals: Array, n: int) -> Array:   # (the numbers that go with smooth()'s points)
	var out := []
	for i in vals.size() - 1:
		for j in n:
			out.append(lerpf(vals[i], vals[i + 1], float(j) / n))
	out.append(vals[vals.size() - 1])
	return out


# A block with its arrises cut back by r and shaded round: 44 triangles. Its flat faces' UV in metres, `along` the axis its
# grain runs (0 x, 1 y, 2 z); col's alpha on the faces, `rub` on the arrises. skip: faces nobody sees (bits: 1 +x, 2 -x, 4 +y,
# 8 -y, 16 +z, 32 -z), left out with nothing else.
static func block(b: SW.Bag, xf: Transform3D, c: Vector3, s: Vector3, r: float, col: Color, seed := 0.1, along := 0, rub := 0.0, skip := 0) -> void:
	var h := s * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.9)
	var off := Vector3(SW._h(seed, 3.0), SW._h(seed, 5.0), SW._h(seed, 7.0)) * 3.0
	var uv := func(p: Vector3, ax: int) -> Vector2:
		var q := p + off
		if along == ax:
			return Vector2(q[(ax + 1) % 3], q[(ax + 2) % 3])
		return Vector2(q[along], q[3 - along - ax])
	var corner := func(ax: int, sg: Vector3) -> Array:   # (a face's corner, where the arris starts)
		var p := Vector3(sg.x * (h.x - r), sg.y * (h.y - r), sg.z * (h.z - r))
		p[ax] = sg[ax] * h[ax]
		return [p, ax]
	for ax in 3:
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		for s0: float in [1.0, -1.0]:
			if skip & (1 << (ax * 2 + (0 if s0 > 0.0 else 1))):
				continue
			var nn := Vector3.ZERO
			nn[ax] = s0
			var q := []
			for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var sg := Vector3.ZERO
				sg[ax] = s0
				sg[u] = e.x
				sg[w] = e.y
				var p: Vector3 = corner.call(ax, sg)[0]
				q.append([c + p, nn, col, uv.call(p, ax)])
			b.quad(xf, q[0], q[1], q[2], q[3], seed)
	var rc := _c(col, rub)
	for ax in 3:   # (the arrises along ax)
		var u := (ax + 1) % 3
		var w := (ax + 2) % 3
		for su: float in [-1.0, 1.0]:
			for sw: float in [-1.0, 1.0]:
				if skip & (1 << (u * 2 + (0 if su > 0.0 else 1))) and skip & (1 << (w * 2 + (0 if sw > 0.0 else 1))):
					continue
				var q := []
				for z: Array in [[-1.0, u], [1.0, u], [1.0, w], [-1.0, w]]:
					var sg := Vector3.ZERO
					sg[ax] = z[0]
					sg[u] = su
					sg[w] = sw
					var p: Vector3 = corner.call(z[1], sg)[0]
					var nn := Vector3.ZERO
					nn[z[1]] = su if z[1] == u else sw
					var other := Vector3.ZERO
					other[u] = su
					other[w] = sw
					q.append([c + p, (nn * 2.0 + other).normalized(), rc, uv.call(p, z[1])])
				b.quad(xf, q[0], q[1], q[2], q[3], seed)
	for i in 8:
		var sg := Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0)
		var q := []
		for ax in 3:
			var p: Vector3 = corner.call(ax, sg)[0]
			var nn := sg * 0.5
			nn[ax] = sg[ax] * 1.6
			q.append([c + p, nn.normalized(), rc, uv.call(p, ax)])
		b.tri(xf, q[0], q[1], q[2], seed)


# A moulding run straight from a to b: prof [[out, up], ...] bottom to top, `out` the way it stands proud. Closed at its ends
# where `ends` says so (1 the first, 2 the last). Each step of the line crisp unless it turns gently.
static func mould(b: SW.Bag, a: Vector3, z: Vector3, out: Vector3, prof: Array, col: Color, seed := 0.1, ends := 3, dirt := 0.0) -> void:
	var t := (z - a).normalized()
	var ln := a.distance_to(z)
	var m := prof.size()
	var dir := []
	for i in m - 1:
		var d := Vector2(float(prof[i + 1][0]) - float(prof[i][0]), float(prof[i + 1][1]) - float(prof[i][1])).normalized()
		dir.append(Vector2(d.y, -d.x))
	var at := func(i: int, nn: Vector2, far: bool) -> Array:
		var p: Vector3 = (z if far else a) + out * float(prof[i][0]) + Vector3.UP * float(prof[i][1])
		return [p, out * nn.x + Vector3.UP * nn.y, _c(col, prof[i][2] if prof[i].size() > 2 else 0.5), Vector2(ln if far else 0.0, float(prof[i][1]) + dirt)]
	for i in m - 1:
		var n0: Vector2 = dir[i]
		var n1: Vector2 = dir[i]
		if i > 0 and n0.dot(dir[i - 1]) > 0.6:
			n0 = (n0 + dir[i - 1]).normalized()
		if i < m - 2 and n1.dot(dir[i + 1]) > 0.6:
			n1 = (n1 + dir[i + 1]).normalized()
		b.quad(Transform3D(), at.call(i, n0, false), at.call(i + 1, n1, false), at.call(i + 1, n1, true), at.call(i, n0, true), seed)
	for e in 2:
		if not ends & (1 << e):
			continue
		var line := []
		for i in m:
			var q: Array = at.call(i, Vector2(1, 0), e == 1)
			q[1] = t * (1.0 if e == 1 else -1.0)
			line.append(q)
		for i in range(1, m - 1):
			b.tri(Transform3D(), line[0], line[i], line[i + 1], seed)


# ---------------------------------------------------------------- the demon school's globe (137)

# The ground of the underworld: which way each point of the globe lies, and how high it stands. The shader draws the same land
# from the same sums (mode 124), so what is raised here is what is dark there.
static func _h3(p: Vector3) -> float:
	var q := Vector3(fposmod(p.x * 0.1031, 1.0), fposmod(p.y * 0.1031, 1.0), fposmod(p.z * 0.1031, 1.0))
	var d := q.dot(Vector3(q.z, q.y, q.x) + Vector3.ONE * 31.32)
	q += Vector3.ONE * d
	return fposmod((q.x + q.y) * q.z, 1.0)


static func _n3(p: Vector3) -> float:
	var i := p.floor()
	var f := p - i
	f = f * f * (Vector3.ONE * 3.0 - f * 2.0)
	var v := 0.0
	for k in 8:
		var o := Vector3(k & 1, (k >> 1) & 1, k >> 2)
		v += _h3(i + o) * (f.x if k & 1 else 1.0 - f.x) * (f.y if k & 2 else 1.0 - f.y) * (f.z if k & 4 else 1.0 - f.z)
	return v


static func _fb(p: Vector3) -> float:
	return _n3(p) * 0.55 + _n3(p * 2.1 + Vector3.ONE * 3.7) * 0.3 + _n3(p * 4.3 + Vector3.ONE * 9.1) * 0.15


const PIT := Vector3(-0.8, 0.36, 0.48)   # (where the Nine Rings go down, turned to the room)


static func globe_land(d: Vector3) -> float:   # (over 0: land, up to about 1)
	var q := d * 2.3 + Vector3(4.3, 11.7, 2.9)
	var wa := _n3(q * 2.0 + Vector3.ONE * 5.0) - 0.5
	var l := (_fb(q + Vector3(wa, -wa, wa) * 0.5) - 0.47) * 5.0
	var a := d.angle_to(PIT.normalized())
	return maxf(l, 1.0 - a / 0.5) if a < 0.62 else l


static func globe(k: Dictionary, foot: Vector3, seed := 0.37) -> void:
	var c := foot + Vector3(0, 0.25, 0)
	var r := 0.127
	var tilt := Basis(Vector3.RIGHT, 0.41)
	var brass := Color(0.72, 0.5, 0.24)
	# the ground itself: land stands out of the lava, the Nine Rings step down into it
	var g := SW._b(k, "b13_globe")
	var lat := 24
	var lon := 36
	var pt := []
	for i in lat + 1:
		var th := PI * i / lat
		var row := []
		for j in lon + 1:
			var a := TAU * (j % lon) / lon
			var d := Vector3(cos(a) * sin(th), -cos(th), sin(a) * sin(th))
			var up := clampf(globe_land(d) * 2.2, 0.0, 1.0) * 0.0042
			var pa := d.angle_to(PIT.normalized())
			if pa < 0.5:
				up *= smoothstep(0.05, 0.5, pa) * 1.6 - 0.5
			row.append(c + tilt * d * (r + up))
		pt.append(row)
	var at := func(i: int, j: int) -> Array:
		var jj := j % lon
		var d1: Vector3 = pt[mini(i + 1, lat)][jj] - pt[maxi(i - 1, 0)][jj]
		var d2: Vector3 = pt[i][(jj + 1) % lon] - pt[i][(jj + lon - 1) % lon]
		var out: Vector3 = (pt[i][jj] as Vector3) - c
		var n := d2.cross(d1)
		if n.length() < 1e-7 or i == 0 or i == lat:
			n = out
		elif n.dot(out) < 0.0:
			n = -n
		return [pt[i][jj], n.normalized(), Color(0.95, 0.3, 0.06, 1.0), Vector2(float(j) / lon, float(i) / lat)]
	for i in lat:
		for j in lon:
			g.quad(Transform3D(), at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1), seed)
	# the stand: a stepped black foot, three claws on it, a turned stem
	var st := SW._b(k, "sw_stone")
	turned(st, Transform3D(Basis(), foot), [[0.0, 0.0005, 1.0, 1.0], [0.088, 0.0005, 1.0, 1.0], [0.09, 0.003, 0.0, 0.4], [0.09, 0.012, 0.3, 0.1], [0.086, 0.016, 0.0, 0.0], [0.078, 0.016, 1.0, 0.6],
			[0.076, 0.024, 0.2, 0.1], [0.073, 0.027, 0.0, 0.0], [0.0, 0.027, 1.0, 0.0]], 24, Color(0.2, 0.18, 0.18), seed)
	var br := SW._b(k, "sw_bronze")
	turned(br, Transform3D(Basis(), foot), [[0.05, 0.026, 0.4, 0.9], [0.05, 0.03, 0.0, 0.1], [0.043, 0.034, 0.3, 0.3], [0.024, 0.04, 0.6, 0.7], [0.0135, 0.052, 0.5, 0.5], [0.0125, 0.058, 0.4, 0.8],
			[0.02, 0.062, 0.0, 0.1], [0.022, 0.067, 0.0, 0.0], [0.019, 0.073, 0.2, 0.3], [0.011, 0.078, 0.5, 0.9], [0.01, 0.09, 0.3, 0.2], [0.015, 0.0955, 0.0, 0.2], [0.012, 0.1, 0.2, 0.4], [0.0, 0.1035, 0.2, 0.2]], 16, brass, seed)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var o := Vector3(cos(a), 0, sin(a))
		pipe(br, [foot + o * 0.034 + Vector3.UP * 0.036, foot + o * 0.056 + Vector3.UP * 0.036, foot + o * 0.072 + Vector3.UP * 0.031, foot + o * 0.082 + Vector3.UP * 0.02, foot + o * 0.0875 + Vector3.UP * 0.006], [0.004, 0.0075, 0.0068, 0.0045, 0.0005],
				[_c(brass, 0.5), _c(brass, 0.0), _c(brass, 0.0), _c(brass, 0.2), _c(brass, 0.0)], 7, seed)
	# the meridian: a flat arm from pole to pole round the side, notched every fifteen degrees, a pin with a spike at each pole
	var ax := tilt * Vector3.UP
	var sd := tilt * Vector3.BACK
	var arm := SW._arc3(c, ax, sd, 0.1435, -0.1, PI + 0.1, 20)
	SW._forge(br, Transform3D(), arm, Vector2(0.0034, 0.0062), 0.0012, brass, {"side": Vector3.RIGHT, "seed": seed})
	for i in 11:
		var a := PI * (i + 1) / 12.0
		var o := ax * cos(a) + sd * sin(a)
		block(br, Transform3D(Basis(Vector3.RIGHT, o, Vector3.RIGHT.cross(o)), c + o * 0.1474), Vector3.ZERO, Vector3(0.0125, 0.0016, 0.0022 if i % 3 != 2 else 0.0042), 0.0, _c(brass, 0.0), seed)
	for s: float in [1.0, -1.0]:
		turned(br, SW._axis(c + ax * s * (r - 0.002), ax * s), [[0.012, 0.0, 0.3, 0.9], [0.012, 0.004, 0.0, 0.1], [0.006, 0.007, 0.2, 0.5], [0.0045, 0.013, 0.3, 0.5], [0.0085, 0.0145, 0.0, 0.2], [0.0085, 0.0205, 0.0, 0.0], [0.004, 0.0235, 0.2, 0.3],
				[0.0025, 0.034, 0.0, 0.0], [0.0, 0.043, 0.0, 0.0]], 10, brass, seed)
	# the horizon: a broad ring round the middle, its scale cut in it, on two arms from the stem
	var hz := SW._b(k, "b13_globe")
	var n := 48
	for i in n:
		var q := []
		for jj: int in [i, i + 1]:
			var a := TAU * (jj % n) / n
			var o := Vector3(cos(a), 0, sin(a))
			q.append([o, TAU * jj / n * 0.15])
		for f: Array in [[0.1515, 0.003, 0.1655, 0.003, Vector3.UP], [0.1655, -0.003, 0.1515, -0.003, Vector3.DOWN]]:
			var e := []
			for z: Array in [[0, 0], [0, 1], [1, 1], [1, 0]]:
				e.append([c + (q[z[0]][0] as Vector3) * float(f[z[1] * 2]) + Vector3.UP * float(f[z[1] * 2 + 1]), f[4], _c(brass, 0.0), Vector2(q[z[0]][1], float(z[1]) * 2.0 - 1.0)])
			hz.quad(Transform3D(), e[0], e[1], e[2], e[3], seed)
		for f: Array in [[0.1655, 1.0], [0.1515, -1.0]]:
			var e := []
			for z: Array in [[0, -0.003], [0, 0.003], [1, 0.003], [1, -0.003]]:
				e.append([c + (q[z[0]][0] as Vector3) * float(f[0]) + Vector3.UP * float(z[1]), (q[z[0]][0] as Vector3) * float(f[1]), _c(brass, 0.0), Vector2.ZERO])
			br.quad(Transform3D(), e[0], e[1], e[2], e[3], seed)
	for s: float in [1.0, -1.0]:
		var o := Vector3(s, 0, 0)
		var line := SW._arc3(c, Vector3.DOWN, o, 0.157, 0.0, PI * 0.5 - 0.03, 9)
		line[0] = c + Vector3(0, -0.152, 0)
		pipe(br, line, [0.007, 0.0062, 0.0055, 0.005, 0.0046, 0.0043, 0.0043, 0.0045, 0.005, 0.0058], _c(brass, 0.15), 6, seed)


# ---------------------------------------------------------------- the Darkhouse's heart (138)
#
# Two ventricles grown together with the furrow between them, an atrium on each with its crumpled ear, the great vessels cut
# open above (thick walls, an inside you look down into) and the coronaries lying in their furrows. COLOR's alpha tells HEART
# what is what: 1 muscle, 0.8 atrium, 0.55 a vessel's wall, 0.3 a coronary (it glows with the beat), 0 down inside a vessel.
# UV2.x: how deep in a furrow; UV: round and along a vessel, in metres.

const HEART_COL := Color(0.30, 0.055, 0.062)
const H_LV := [Vector3(0.055, -0.13, -0.03), Vector3(0.262, 0.41, 0.245), 0.24]   # centre, half sizes, lean
const H_RV := [Vector3(-0.085, -0.07, 0.055), Vector3(0.262, 0.335, 0.225), 0.33]
const H_MID := Vector3(-0.005, -0.07, 0.0)


# How far from o a ray along d leaves an ellipsoid (o inside it).
static func _leave(o: Vector3, d: Vector3, e: Array) -> float:
	var b := Basis(Vector3.BACK, float(e[2]))
	var h: Vector3 = e[1]
	var p := b.transposed() * (o - (e[0] as Vector3))
	var q := b.transposed() * d
	p = p / h
	q = q / h
	var aa := q.dot(q)
	var bb := p.dot(q)
	var cc := p.dot(p) - 1.0
	return (-bb + sqrt(maxf(bb * bb - aa * cc, 0.0))) / aa


# The ventricles' surface along d from H_MID: [how far, how deep in the furrow, left minus right].
static func _vent(d: Vector3) -> Array:
	var a := _leave(H_MID, d, H_LV)
	var b := _leave(H_MID, d, H_RV)
	var k := 0.02
	var h := clampf(0.5 + 0.5 * (a - b) / k, 0.0, 1.0)
	var r := lerpf(b, a, h) + k * h * (1.0 - h)
	var fur := exp(-pow((a - b) / 0.017, 2.0)) * smoothstep(-0.97, -0.75, d.y)   # (nothing at the very tip)
	r -= fur * 0.017
	# its flesh swells between the coronaries
	r += (_n3(d * 3.1 + Vector3.ONE * 9.0) - 0.5) * 0.026 + (_n3(d * 7.0 + Vector3.ONE * 3.0) - 0.5) * 0.011
	return [r, fur, a - b]


static func _on_vent(d: Vector3, lift := 0.0) -> Vector3:
	return H_MID + d * (float(_vent(d)[0]) + lift)


# A closed lump: f(d) gives [how far out from c, how deep in a crease]; basis its own frame. Rows round its own y.
static func _lump(b: SW.Bag, c: Vector3, bs: Basis, f: Callable, lat: int, lon: int, col: Color, al: float) -> void:
	var pt := []
	var cr := []
	for i in lat + 1:
		var th := PI * i / lat
		var row := []
		var cw := []
		for j in lon:
			var a := TAU * j / lon
			var d := Vector3(cos(a) * sin(th), -cos(th), sin(a) * sin(th))
			var e: Array = f.call(d)
			row.append(c + bs * (d * float(e[0])))
			cw.append(e[1])
		pt.append(row)
		cr.append(cw)
	var at := func(i: int, j: int) -> Array:
		var jj := j % lon
		var d1: Vector3 = pt[mini(i + 1, lat)][jj] - pt[maxi(i - 1, 0)][jj]
		var d2: Vector3 = pt[i][(jj + 1) % lon] - pt[i][(jj + lon - 1) % lon]
		if i == 0 or i == lat:
			var e := 1 if i == 0 else lat - 1
			d1 = pt[e][0] - pt[e][lon / 2]
			d2 = pt[e][lon / 4] - pt[e][lon * 3 / 4]
		var n := d2.cross(d1).normalized()
		if n.dot((pt[i][jj] as Vector3) - c) < 0.0:
			n = -n
		return [pt[i][jj], n, Color(col.r, col.g, col.b, al), Vector2(float(cr[i][jj]), 0.0)]
	for i in lat:
		for j in lon:
			b.quad(Transform3D(), at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1), 0.1)


# A great vessel, cut off at the end of pts: its wall, the cut lip, its inside down to the dark.
static func _vessel(b: SW.Bag, pts: Array, radii: Array, wall: float, col: Color, n := 18, sub := 3, deep := 0.11, foot := false) -> void:
	var p := smooth(pts, sub)
	var r := spread(radii, sub)
	var m := p.size()
	for i in m:   # (the wall is never quite even)
		r[i] = float(r[i]) * (1.0 + 0.03 * sin(i * 1.7 + float(radii[0]) * 90.0))
	r[m - 1] = float(r[m - 1]) * 1.045
	pipe(b, p, r, _c(col, 0.55), n, 0.1, Vector3.RIGHT, false, 1)
	if foot:   # (where it grows out of the flesh and a little of its underside shows)
		var f: float = r[0]
		turned(b, SW._axis(p[0], ((p[0] as Vector3) - p[1]).normalized()), [[f, 0.0, 0.55], [f * 0.8, f * 0.3, 0.55], [0.0, f * 0.42, 0.55]], n, col, 0.1, true)
	var t: Vector3 = ((p[m - 1] as Vector3) - p[m - 2]).normalized()
	var ax := SW._axis(p[m - 1], t)
	var ro: float = r[m - 1]
	var ri := ro - wall
	var lip := col.lerp(Color(0.62, 0.3, 0.27), 0.55)
	# (the cut: a flat ring with its two edges eased, then the inside)
	turned(b, ax, [[ro, 0.0, 0.55], [ro - wall * 0.22, wall * 0.26, 0.5, 0.0, lip], [ri + wall * 0.24, wall * 0.24, 0.5, 0.0, lip], [ri, -wall * 0.15, 0.4, 0.0, lip], [ri * 0.97, -deep * 0.35, 0.12, 0.0, col], [ri * 0.93, -deep, 0.0],
			[ri * 0.5, -deep * 1.25, 0.0], [0.0, -deep * 1.32, 0.0]], n, col, 0.1, true)


static func heart_mesh() -> ArrayMesh:
	if _built.has("heart"):
		return _built["heart"]
	var b := SW.Bag.new()
	var red := HEART_COL
	_lump(b, H_MID, Basis(), func(d: Vector3) -> Array:
		var e := _vent(d)
		return [e[0], e[1]], 38, 60, red, 1.0)
	# the atria, sunk into the ventricles' top, and their ears: flat, frilled, lapping forward round the great vessels
	var atr := red.lerp(Color(0.34, 0.09, 0.115), 0.6)
	for e: Array in [[Vector3(-0.17, 0.175, -0.035), Vector3(0.165, 0.15, 0.17), 5.0], [Vector3(0.135, 0.17, -0.085), Vector3(0.175, 0.135, 0.165), 12.0]]:
		var h: Vector3 = e[1]
		var s: float = e[2]
		_lump(b, e[0], Basis(), func(d: Vector3) -> Array:
			var r := 1.0 / sqrt((d / h).length_squared())
			var w := _n3(d * 3.6 + Vector3.ONE * s)
			var fold := pow(1.0 - absf(_n3(d * 5.5 + Vector3.ONE * s * 2.0) * 2.0 - 1.0), 6.0)
			return [r * (0.955 + 0.10 * w) - fold * 0.009, fold], 16, 26, atr, 0.8)
	for e: Array in [[Vector3(-0.15, 0.185, 0.135), Vector3(0.115, 0.085, 0.052), Vector3(0.35, -0.5, -0.5), 2.0], [Vector3(0.225, 0.155, 0.085), Vector3(0.095, 0.078, 0.046), Vector3(0.2, 0.85, 0.45), 7.0]]:
		var h: Vector3 = e[1]
		var s: float = e[3]
		_lump(b, e[0], Basis.from_euler(e[2]), func(d: Vector3) -> Array:
			var r := 1.0 / sqrt((d / h).length_squared())
			var rim := pow(1.0 - absf(d.z), 1.6)
			var a := atan2(d.y, d.x)
			var fr := sin(a * 11.0 + sin(a * 3.0 + s) * 1.4)
			return [r * (1.0 + 0.085 * fr * rim), clampf(-fr, 0.0, 1.0) * rim], 14, 40, atr.lightened(0.03), 0.8)
	# the great vessels
	var art := Color(0.40, 0.16, 0.15)
	var vein := Color(0.235, 0.085, 0.135)
	_vessel(b, [Vector3(-0.03, 0.14, 0.02), Vector3(-0.055, 0.32, 0.055), Vector3(-0.02, 0.46, 0.045), Vector3(0.075, 0.515, -0.03), Vector3(0.165, 0.47, -0.125), Vector3(0.205, 0.37, -0.185)],
			[0.088, 0.088, 0.084, 0.078, 0.072, 0.069], 0.0165, art, 22, 4, 0.10)
	for e: Array in [[Vector3(-0.005, 0.49, 0.03), Vector3(-0.045, 0.605, 0.055), 0.034], [Vector3(0.06, 0.53, -0.015), Vector3(0.055, 0.625, -0.005), 0.027], [Vector3(0.115, 0.52, -0.07), Vector3(0.15, 0.61, -0.085), 0.029]]:
		var r: float = e[2]
		_vessel(b, [e[0], (e[0] as Vector3).lerp(e[1], 0.5), e[1]], [r * 1.25, r, r], r * 0.26, art, 12, 2, 0.05)
	_vessel(b, [Vector3(-0.075, -0.03, 0.1), Vector3(-0.04, 0.125, 0.148), Vector3(0.02, 0.265, 0.168), Vector3(0.085, 0.365, 0.135), Vector3(0.17, 0.425, 0.07), Vector3(0.255, 0.44, 0.035)], [0.075, 0.087, 0.077, 0.07, 0.062, 0.058], 0.0125, art.lerp(vein, 0.45), 20, 4, 0.10, true)
	_vessel(b, [Vector3(-0.19, 0.24, -0.03), Vector3(-0.205, 0.38, -0.045), Vector3(-0.2, 0.545, -0.07)], [0.066, 0.056, 0.055], 0.0085, vein, 18, 4, 0.12)
	_vessel(b, [Vector3(-0.17, 0.11, -0.14), Vector3(-0.215, 0.035, -0.225), Vector3(-0.235, -0.065, -0.29)], [0.066, 0.058, 0.056], 0.0085, vein, 16, 3, 0.09)
	for e: Array in [[Vector3(0.21, 0.215, -0.13), Vector3(0.345, 0.25, -0.2)], [Vector3(0.2, 0.13, -0.15), Vector3(0.325, 0.12, -0.255)], [Vector3(0.07, 0.215, -0.19), Vector3(-0.01, 0.255, -0.325)], [Vector3(0.09, 0.14, -0.19), Vector3(0.04, 0.115, -0.34)]]:
		_vessel(b, [e[0], (e[0] as Vector3).lerp(e[1], 0.55) + Vector3(0, 0.012, 0), e[1]], [0.044, 0.035, 0.035], 0.007, vein.lerp(art, 0.35), 12, 2, 0.06)
	# the coronaries: one down each furrow between the ventricles, one round under the atria, their branches
	var lines := []
	for front: float in [1.0, -1.0]:
		var main := []
		for i in 15:
			var th := lerpf(0.36, 0.9, i / 14.0) * PI
			var best := 0.0
			var bd := 9.0
			for j in 49:   # (where the two walls meet)
				var a := (PI * 0.5 + (j / 48.0 - 0.5) * 2.4) * front
				var q := Vector3(cos(a) * sin(th), cos(th), sin(a) * sin(th))
				var v := absf(_leave(H_MID, q, H_LV) - _leave(H_MID, q, H_RV))
				if v < bd:
					bd = v
					best = a
			best += 0.05 * sin(i * 1.15 + front)
			main.append(Vector2(best, th))
		lines.append([main, 0.0125, 0.0035])
		for br: Array in [[2, 1.0, 0.95, 0.0085], [5, 1.0, 0.8, 0.0075], [8, 1.0, 0.55, 0.0062], [3, -1.0, 0.75, 0.0072], [7, -1.0, 0.6, 0.006]]:
			var p0: Vector2 = main[br[0]]
			var way := float(br[1]) * -front
			var line := []
			for i in 10:
				var u := i / 9.0
				line.append(p0 + Vector2(way * float(br[2]) * (u * 0.75 + 0.25 * u * u) + 0.045 * sin(i * 1.4 + float(br[0])), 0.55 * u + 0.04 * sin(i * 1.9 + float(br[2]) * 9.0)))
			lines.append([line, br[3], 0.0022])
			var tw := []
			for i in 6:
				var u := i / 5.0
				tw.append((line[4] as Vector2) + Vector2(-way * 0.16 * u, 0.36 * u + 0.03 * sin(i * 2.1)))
			lines.append([tw, float(br[3]) * 0.6, 0.0018])
	for s: float in [1.0, -1.0]:
		var line := []
		for i in 13:
			var u := i / 12.0
			line.append(Vector2(PI * 0.5 + s * (0.25 + 2.3 * u), PI * (0.375 + 0.02 * sin(i * 1.3 + s))))
		lines.append([line, 0.012, 0.0045])
		for q: int in [4, 7, 10]:
			var d := []
			for i in 8:
				var u := i / 7.0
				d.append((line[q] as Vector2) + Vector2(0.10 * sin(i * 0.9 + q) - s * 0.12 * u, 0.95 * u))
			lines.append([d, 0.0078, 0.002])
	for l: Array in lines:
		var pts := []
		var rr := []
		var cs := []
		var line: Array = l[0]
		var m := line.size()
		for i in m:
			var u := float(i) / (m - 1)
			var r := lerpf(l[1], l[2], pow(u, 0.8))
			var q: Vector2 = line[i]
			var d := Vector3(cos(q.x) * sin(q.y), cos(q.y), sin(q.x) * sin(q.y))
			var at := _on_vent(d, r * 0.25 - (0.012 if i == 0 else 0.0) - (r * 1.4 if i == m - 1 else 0.0))
			if i > 0 and at.distance_to(pts.back()) < r:   # (two points in one spot: the cord would fold over itself)
				continue
			pts.append(at)
			rr.append(r)
			cs.append(Color(0.42, 0.07, 0.07, 0.3))
		pipe(b, pts, rr, cs, 6)
	_built["heart"] = b.mesh()
	return _built["heart"]


# The iron cradle's five claws and the cup they grow from, bigger at the knuckle and drawn to a point. ir: demon_den.gd's
# "iron" SurfaceTool; at(r, a, y): a place round the tower.
static func cradle(ir: SurfaceTool, floor_y: float, col_r: float, ic: Color) -> void:
	var DD = load("res://scripts/demon_den.gd")
	DD._lathe(ir, [[col_r - 0.01, floor_y + 0.74], [0.33, floor_y + 0.75], [0.345, floor_y + 0.775], [0.33, floor_y + 0.8], [0.4, floor_y + 0.83], [0.465, floor_y + 0.88], [0.5, floor_y + 0.905], [0.51, floor_y + 0.93], [0.5, floor_y + 0.955], [0.47, floor_y + 0.962],
			[0.43, floor_y + 0.945], [0.3, floor_y + 0.92], [0.0, floor_y + 0.91]], Vector3.ZERO, 40, ic)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var cpts := []
		var cr := []
		for j in 15:
			var u := float(j) / 14.0
			var r := 0.46 + 0.22 * sin(u * PI * 0.8) - 0.25 * u * u
			var w := a + 0.15 * u
			cpts.append(Vector3(cos(w) * r, floor_y + 0.92 + u * 0.95, sin(w) * r))
			cr.append(lerpf(0.046, 0.004, pow(u, 0.9)) * (1.0 + 0.32 * exp(-pow((u - 0.16) / 0.05, 2.0)) + 0.2 * exp(-pow((u - 0.44) / 0.045, 2.0))))
		DD._sweep(ir, cpts, cr, 12, ic, {})


# How the heart looks: wet muscle, its strands winding down to a whorl at the tip; the vessels' walls ringed and paler; the
# coronaries and the insides of the vessels lit from within by the same slow beat as ever.
const HEART := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 vein = vec3(0.95, 0.08, 0.06);
uniform float glow = 0.6;
varying vec3 lp;
varying vec3 ln;
float hh(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float nn(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hh(i), hh(i + vec3(1, 0, 0)), f.x), mix(hh(i + vec3(0, 1, 0)), hh(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hh(i + vec3(0, 0, 1)), hh(i + vec3(1, 0, 1)), f.x), mix(hh(i + vec3(0, 1, 1)), hh(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { lp = VERTEX; ln = NORMAL; }
// muscle: strands in bundles, turning round it as they go down (x the strands' height 0..1, y the bundles')
vec2 strands(vec3 p, float w) {
	float a = atan(p.z, p.x) + p.y * 3.4 + (nn(p * 7.0) - 0.5) * 0.5;
	vec2 c = vec2(cos(a), sin(a));
	float bun = nn(vec3(c * 11.0, p.y * 3.0 + 4.0));
	float s = nn(vec3(c * 27.0, p.y * 7.0));
	float f = nn(vec3(c * 78.0, p.y * 15.0 + 9.0));
	float kf = 1.0 - smoothstep(0.0012, 0.005, w);
	float str = 1.0 - abs(s * 2.0 - 1.0);
	return vec2(str * 0.7 + mix(0.5, f, kf) * 0.3, bun);
}
float skin(vec3 p, float al, vec2 uv, float w) {
	if (al > 0.9) {
		vec2 s = strands(p, w);
		return s.x * 0.0034 + s.y * 0.0060;
	}
	if (al > 0.68) {
		float q = nn(p * vec3(34.0, 60.0, 34.0) + nn(p * 12.0) * 2.0);
		return (1.0 - abs(q * 2.0 - 1.0)) * 0.0030 + nn(p * 16.0) * 0.0040;
	}
	if (al > 0.42) {
		float r = nn(vec3(uv.y * 210.0, uv.x * 9.0, 3.0)) * 0.6 + nn(vec3(uv.y * 90.0, uv.x * 14.0, 8.0)) * 0.4;
		return r * 0.0022 + nn(p * 22.0) * 0.0028;
	}
	return nn(p * 60.0) * 0.0008;
}
void fragment() {
	float al = COLOR.a;
	float w = length(fwidth(lp)) + 1e-6;
	vec3 n = normalize(ln);
	float e = max(0.0011, w * 0.8);
	float h0 = skin(lp, al, UV, w);
	vec3 g = vec3(skin(lp + vec3(e, 0.0, 0.0), al, UV, w), skin(lp + vec3(0.0, e, 0.0), al, UV, w), skin(lp + vec3(0.0, 0.0, e), al, UV, w));
	g = (g - h0) / e * (1.0 - smoothstep(0.004, 0.016, w));
	g -= n * dot(n, g);
	vec3 nb = normalize(n - g * 0.95);
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * nb, 0.0)).xyz);
	float beat = 0.8 + 0.2 * (0.5 + 0.5 * sin(TIME * 2.5));
	float mot = nn(lp * 9.0);
	float fine = nn(lp * 34.0 + 5.0);
	vec3 col = COLOR.rgb;
	float lit = 0.0;
	float rough = 0.3;
	float muscle = step(0.68, al);
	if (al > 0.68) {
		vec2 s = strands(lp, w);
		float fur = clamp(UV.x, 0.0, 1.0);
		col *= 0.55 + 0.35 * s.x + 0.45 * mot;
		col = mix(col, vec3(0.105, 0.03, 0.06), smoothstep(0.45, 0.8, nn(lp * 5.0 + 20.0)) * 0.55);          // (bruised, where it has gone without)
		col = mix(col, vec3(0.42, 0.30, 0.24) * (0.7 + 0.5 * fine), smoothstep(0.35, 0.8, fur + (nn(lp * 21.0) - 0.5) * 0.5) * 0.32);   // (what lies in the furrows)
		col *= 1.0 - 0.35 * fur;
		// the small vessels in the flesh: threads, forking
		vec3 q = lp + (vec3(nn(lp * 8.0 + 3.0), nn(lp * 8.0 + 7.0), nn(lp * 8.0 + 11.0)) - 0.5) * 0.09;
		float v1 = 1.0 - smoothstep(0.0, 0.022 + w * 5.0, abs(nn(q * 8.5 + 1.0) - 0.5));
		float v2 = (1.0 - smoothstep(0.0, 0.03 + w * 12.0, abs(nn(q * 19.0 + 5.0) - 0.5))) * 0.5;
		float where = smoothstep(0.42, 0.68, nn(lp * 4.2 + 2.0) + 0.08);
		lit = max(v1, v2) * where * 0.62;
		col = mix(col, vein * 0.4, lit * 0.6);
		rough = 0.24 + 0.20 * mot + 0.10 * (1.0 - s.x);
	} else if (al > 0.42) {
		float r = nn(vec3(UV.y * 90.0, UV.x * 14.0, 8.0));
		col *= 0.68 + 0.30 * r + 0.30 * mot;
		float v = 1.0 - smoothstep(0.0, 0.03 + w * 9.0, abs(nn(lp * 15.0 + (fine - 0.5) * 0.8) - 0.5));
		lit = v * smoothstep(0.5, 0.72, nn(lp * 6.0 + 30.0)) * 0.35;
		rough = 0.30 + 0.18 * mot;
	} else if (al > 0.2) {
		col = mix(col, vein * 0.55, 0.55) * (0.8 + 0.4 * fine);
		lit = 0.72 + 0.28 * mot;
		rough = 0.2;
	} else {
		col = mix(vec3(0.05, 0.012, 0.014), col * 0.8, smoothstep(0.0, 0.2, al));
		lit = (1.0 - smoothstep(0.0, 0.2, al)) * (0.55 + 0.45 * mot);                                    // (its fire, far down in the vessels)
		rough = 0.35;
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));
	ROUGHNESS = rough;
	SPECULAR = 0.55;
	EMISSION = pow(vein, vec3(2.2)) * glow * lit * beat;
}
"""


# ---------------------------------------------------------------- the lighthouse (139, 140)

# The stair's newel: a moulded foot, then a drum of stone for every two steps, their edges cut back and here and there
# chipped, up to the lens's stand. at: {pl, gal, r, col, phi0, step, rise}: lighthouse.gd's numbers. UV2 of b13_newel says
# how high over the tread beside it a place is: the shader rubs the stone where hands go (mode 122).
static func newel(k: Dictionary, o: Dictionary) -> void:
	var b := SW._b(k, "b13_newel")
	var pl: float = o["pl"]
	var gal: float = o["gal"]
	var r: float = o["r"]
	var col: Color = o["col"]
	var n := 28
	var over := func(a: float, y: float) -> float:   # (metres over the tread there, some whole turns out)
		return y - pl - ((a - float(o["phi0"])) / float(o["step"]) + 1.0) * float(o["rise"])
	var stack := func(rows: Array, seed: float, c: Color) -> void:   # (rows of [n radii, n heights, alpha, dirt, way out, way up at the row's lower side, ...and at its upper])
		for i in rows.size() - 1:
			var p: Array = rows[i]
			var q: Array = rows[i + 1]
			for j in n:
				var e := []
				for z: Array in [[p, j, 5], [q, j, 4], [q, j + 1, 4], [p, j + 1, 5]]:
					var row: Array = z[0]
					var jj: int = int(z[1]) % n
					var a := TAU * jj / n
					var au := TAU * int(z[1]) / n
					var nn: Vector2 = row[z[2]]
					var y: float = row[1][jj]
					e.append([Vector3(cos(a) * float(row[0][jj]), y, sin(a) * float(row[0][jj])), Vector3(cos(a) * nn.x, nn.y, sin(a) * nn.x), _c(c, row[2]), Vector2(row[3], over.call(au, y))])
				b.quad(Transform3D(), e[0], e[1], e[2], e[3], seed)
	var even := func(v: float) -> Array:
		var l := []
		l.resize(n)
		l.fill(v)
		return l
	# the foot: a square-shouldered plinth, a round, a hollow, a round, and up into the shaft
	var foot := [[0.4, 0.0, 1.0, 0.9], [0.4, 0.092, 0.8, 0.15], [0.394, 0.1, 0.0, 0.0], [0.372, 0.101, 0.6, 0.7]]
	for i in 5:
		var a := lerpf(-0.42, 0.5, i / 4.0) * PI
		foot.append([0.362 + 0.026 * cos(a), 0.129 + 0.0265 * sin(a), 0.4 if i in [0, 4] else 0.15, 0.6 if i in [0, 4] else 0.05])
	for i in 4:
		var a := lerpf(0.0, 1.0, i / 3.0)
		foot.append([lerpf(0.346, 0.312, a) - 0.014 * sin(a * PI), lerpf(0.16, 0.214, a), 0.8, 0.75 - 0.45 * a])
	for i in 4:
		var a := lerpf(-0.4, 0.45, i / 3.0) * PI
		foot.append([0.306 + 0.0165 * cos(a), 0.236 + 0.017 * sin(a), 0.4 if i in [0, 3] else 0.1, 0.5 if i in [0, 3] else 0.0])
	foot.append([r + 0.008, 0.2545, 0.5, 0.8])
	foot.append([r, 0.3, 1.0, 0.25])
	var dirs := []
	for i in foot.size() - 1:
		var d := Vector2(float(foot[i + 1][0]) - float(foot[i][0]), float(foot[i + 1][1]) - float(foot[i][1])).normalized()
		dirs.append(Vector2(d.y, -d.x))
	var rows := []
	for i in foot.size():
		var lo: Vector2 = dirs[maxi(i - 1, 0)]
		var hi: Vector2 = dirs[mini(i, dirs.size() - 1)]
		if lo.dot(hi) > 0.7:
			lo = (lo + hi).normalized()
			hi = lo
		rows.append([even.call(foot[i][0]), even.call(pl + float(foot[i][1])), foot[i][2], foot[i][3], lo, hi])
	stack.call(rows, 0.21, col.darkened(0.03))
	# the drums
	var y0 := pl + 0.3
	var y1 := gal + 0.74
	var drums := int(round((y1 - y0) / (float(o["rise"]) * 2.0)))
	var h := (y1 - y0) / drums
	var cut := 0.0085
	for i in drums:
		var seed := SW._h(i, 21.0)
		var c := col.lerp(col * Color(1.07, 1.0, 0.9) if seed > 0.5 else col * Color(0.9, 0.94, 1.0), 0.75 * SW._h(i, 22.0))
		c = c.darkened(0.13 * SW._h(i, 23.0))
		var ya := y0 + h * i
		var yb := ya + h
		var rr := r + (SW._h(i, 24.0) - 0.5) * 0.0035
		var lr := []
		var ly := []
		var hr := []
		var hy := []
		for j in n:
			var chip := maxf(0.0, SW._h(i * 31.0 + j, 25.0) - 0.88) / 0.12   # (a corner knocked off now and then)
			var chip2 := maxf(0.0, SW._h(i * 31.0 + j, 26.0) - 0.9) / 0.1
			lr.append(rr - 0.0035 * chip)
			ly.append(ya + 0.009 + 0.021 * chip)
			hr.append(rr - 0.0035 * chip2)
			hy.append(yb - 0.009 - 0.024 * chip2)
		var dn := Vector2(0.72, -0.7).normalized()
		var up := Vector2(0.72, 0.7).normalized()
		var side := Vector2(1, 0)
		stack.call([[even.call(r - cut), even.call(ya), 0.2, 1.0, dn, dn], [lr, ly, 0.12, 0.0, dn, side], [hr, hy, 0.12, 0.0, side, up], [even.call(r - cut), even.call(yb), 0.2, 1.0, up, up]], seed, c)
	# two drums that have cracked, each held by an iron strap with its two ears bolted up
	var ir := SW._b(k, "x_iron")
	for e: Array in [[7, 2.3], [23, 5.1]]:
		var y := y0 + h * (float(e[0]) + 0.5)
		var strap := []
		for z: Array in [[r - 0.004, -0.024, 0.3], [r + 0.0045, -0.024, 0.0], [r + 0.0065, -0.021, 0.0], [r + 0.0065, 0.021, 0.0], [r + 0.0045, 0.024, 0.0], [r - 0.004, 0.024, 0.3]]:
			strap.append([z[0], y + float(z[1]), z[2]])
		turned(ir, Transform3D(), strap, n, IRON, 0.3)
		var a: float = e[1]
		var out := Vector3(cos(a), 0, sin(a))
		var tg := Vector3(-sin(a), 0, cos(a))
		for s: float in [-1.0, 1.0]:
			block(ir, Transform3D(Basis(tg, Vector3.UP, -out), out * (r + 0.02) + tg * s * 0.011 + Vector3.UP * y), Vector3.ZERO, Vector3(0.007, 0.046, 0.034), 0.0015, IRON, 0.3)
		turned(ir, SW._axis(out * (r + 0.023) - tg * 0.028 + Vector3.UP * y, tg), [[0.0, 0.0, 0.0], [0.0085, 0.0, 0.0], [0.0085, 0.008, 0.2], [0.0045, 0.0085, 0.3], [0.0045, 0.05, 0.3], [0.0085, 0.0505, 0.0], [0.0085, 0.0585, 0.2], [0.0, 0.0585, 0.0]], 6, IRON, 0.3)


# The gilt stand the lens turns on, the lens's carriage and its cap, and the burner inside: turned brass, all still (they are
# round). b: the bag; y: the gallery's floor.
static func lens_stand(b: SW.Bag, y: float, r: float, gold: Color) -> void:
	var g := func(rows: Array) -> Array:
		var out := []
		for z: Array in rows:
			out.append([z[0], y + float(z[1]), float(z[2]) * 0.35, float(z[3]) * 0.55] + z.slice(4))
		return out
	turned(b, Transform3D(), g.call([[r - 0.009, 0.735, 0.3, 0.8], [r + 0.018, 0.739, 0.0, 0.3], [r + 0.021, 0.75, 0.0, 0.0], [r + 0.012, 0.761, 0.2, 0.5], [r + 0.012, 0.778, 0.6, 0.9],
			[r + 0.055, 0.825, 0.7, 0.3], [r + 0.118, 0.865, 0.4, 0.3], [r + 0.14, 0.87, 0.0, 0.1], [r + 0.14, 0.9, 0.0, 0.0], [r + 0.126, 0.906, 0.2, 0.4], [r + 0.126, 0.95, 0.4, 0.9]]), 32, gold, 0.4)
	turned(b, Transform3D(), g.call([[0.35, 0.951, 0.5, 1.0], [0.604, 0.951, 0.3, 0.6], [0.62, 0.957, 0.0, 0.0], [0.62, 0.99, 0.2, 0.1], [0.611, 0.996, 0.3, 0.9], [0.611, 1.012, 0.3, 0.9], [0.62, 1.019, 0.0, 0.0], [0.612, 1.041, 0.0, 0.0], [0.57, 1.05, 0.4, 0.5], [0.0, 1.05, 0.3, 0.15]]), 40, gold, 0.5)
	turned(b, Transform3D(), g.call([[0.0, 2.449, 0.8, 0.5], [0.56, 2.449, 0.4, 0.5], [0.6, 2.46, 0.0, 0.0], [0.6, 2.51, 0.2, 0.1], [0.588, 2.519, 0.2, 0.8], [0.588, 2.532, 0.2, 0.8], [0.595, 2.545, 0.0, 0.0],
			[0.5, 2.582, 0.7, 0.2], [0.33, 2.637, 0.7, 0.2], [0.215, 2.7, 0.5, 0.4], [0.17, 2.736, 0.2, 0.7], [0.174, 2.75, 0.0, 0.0], [0.05, 2.8, 0.0, 0.1], [0.0, 2.806, 0.0, 0.0]]), 36, gold, 0.6)
	for i in 8:   # (the cap's screws)
		var a := TAU * i / 8.0 + 0.2
		turned(b, Transform3D(Basis(Vector3.BACK, -0.32).rotated(Vector3.UP, -a), Vector3(cos(a) * 0.54, y + 2.5665, sin(a) * 0.54)), [[0.0135, 0.0, 0.0, 0.5], [0.011, 0.0075, 0.0, 0.0], [0.0, 0.0105, 0.0, 0.0]], 7, gold, 0.6)
	turned(b, Transform3D(), g.call([[0.13, 1.051, 0.4, 0.8], [0.125, 1.07, 0.0, 0.1], [0.05, 1.095, 0.5, 0.6], [0.034, 1.14, 0.4, 0.3], [0.034, 1.3, 0.4, 0.3], [0.055, 1.33, 0.0, 0.1], [0.036, 1.36, 0.4, 0.6], [0.112, 1.475, 0.3, 0.2], [0.12, 1.5, 0.0, 0.0], [0.09, 1.514, 0.3, 0.6]]), 14, gold, 0.7)


# The lamp room's twelve posts: a square foot screwed to the parapet, a turned shaft, a collar where the bar across the panes
# goes in, a cap under the cornice. o: {gal, para, top, r (the posts' own circle), door (the side with the doorway), door_h}.
static func lamp_room(b: SW.Bag, o: Dictionary, col: Color) -> void:
	var gal: float = o["gal"]
	var pa: float = o["para"]
	var tp: float = o["top"]
	var rad: float = o["r"]
	var bar := 1.85
	for s in 12:
		var a := s * PI / 6.0 + PI / 12.0
		var out := Vector3(cos(a), 0, sin(a))
		var tg := Vector3(-sin(a), 0, cos(a))
		var xf := Transform3D(Basis(tg, Vector3.UP, tg.cross(Vector3.UP)), out * rad + Vector3.UP * gal)
		var seed := SW._h(s, 31.0)
		block(b, xf, Vector3(0, pa * 0.5 + 0.002, 0), Vector3(0.13, pa + 0.004, 0.13), 0.007, _c(col, 0.75), seed, 1, 0.0, 12)   # (its pedestal, in the parapet)
		block(b, xf, Vector3(0, pa + 0.013, 0), Vector3(0.143, 0.024, 0.143), 0.005, _c(col, 0.6), seed)
		for i in 4:
			var q := Vector3(0.056 * (1 if i % 2 == 0 else -1), pa + 0.025, 0.056 * (1 if i < 2 else -1))
			turned(b, xf * Transform3D(Basis(Vector3.UP, SW._h(s * 4.0 + i, 32.0)), q), [[0.0098, 0.0, 0.2, 0.8], [0.0092, 0.0065, 0.0, 0.0], [0.0, 0.0095, 0.0, 0.0]], 6, col, seed)
		var y0 := pa + 0.025
		turned(b, xf, [[0.056, y0, 0.2, 0.9], [0.0635, y0 + 0.009, 0.0, 0.1], [0.061, y0 + 0.026, 0.0, 0.1], [0.0535, y0 + 0.034, 0.3, 0.9], [0.0525, y0 + 0.09, 0.3, 0.05],
				[0.0525, bar - 0.052, 0.3, 0.15], [0.0665, bar - 0.045, 0.0, 0.2], [0.0685, bar - 0.034, 0.0, 0.0], [0.0665, bar - 0.026, 0.3, 0.3], [0.0665, bar + 0.026, 0.3, 0.3], [0.0685, bar + 0.034, 0.0, 0.0], [0.0665, bar + 0.045, 0.0, 0.0], [0.0525, bar + 0.05, 0.3, 0.9],
				[0.0525, tp - 0.17, 0.3, 0.15], [0.062, tp - 0.16, 0.0, 0.1], [0.062, tp - 0.147, 0.0, 0.0], [0.0535, tp - 0.139, 0.3, 0.8], [0.057, tp - 0.095, 0.6, 0.3], [0.079, tp - 0.034, 0.0, 0.5]], 14, _c(col, 0.5), seed)
		block(b, xf, Vector3(0, tp - 0.018, 0), Vector3(0.166, 0.034, 0.166), 0.006, _c(col, 0.6), seed, 0, 0.0, 4)
		# the bars over to the next post, and the slim frames that hold the panes
		var t := s * PI / 6.0 + PI / 6.0
		var mo := Vector3(cos(t), 0, sin(t))
		var mt := Vector3(-sin(t), 0, cos(t))
		var am := rad * cos(PI / 12.0)
		var hw := am * tan(PI / 12.0)
		var door: bool = (s + 1) % 12 == int(o["door"])
		var fx := Transform3D(Basis(mt, Vector3.UP, mt.cross(Vector3.UP)), mo * am + Vector3.UP * gal)
		if door:
			var y := float(o["door_h"]) + 0.04
			block(b, fx, Vector3(0, y, 0), Vector3(hw * 2.0 - 0.09, 0.08, 0.11), 0.006, _c(col, 0.75), seed, 0)
			block(b, fx, Vector3(0, y + 0.047, 0), Vector3(hw * 2.0 - 0.09, 0.014, 0.128), 0.004, _c(col, 0.5), seed)
		else:
			block(b, fx, Vector3(0, bar, 0), Vector3(hw * 2.0 - 0.12, 0.03, 0.05), 0.006, _c(col, 0.75), seed, 0)
			block(b, fx, Vector3(0, bar, 0), Vector3(hw * 2.0 - 0.115, 0.05, 0.016), 0.004, _c(col, 0.6), seed, 0)
			block(b, fx, Vector3(0, pa + 0.014, 0), Vector3(hw * 2.0 - 0.135, 0.028, 0.04), 0.005, _c(col, 0.7), seed, 0, 0.0, 8)
		block(b, fx, Vector3(0, tp - 0.012, 0), Vector3(hw * 2.0 - 0.16, 0.024, 0.04), 0.005, _c(col, 0.7), seed, 0, 0.0, 4)
		for e: float in [-1.0, 1.0]:
			var ya := float(o["door_h"]) + 0.09 if door else pa + 0.028
			block(b, fx, Vector3(e * (hw - 0.057), (ya + tp - 0.024) * 0.5, 0), Vector3(0.016, tp - 0.024 - ya, 0.034), 0.004, _c(col, 0.7), seed, 1, 0.0, 12)


# The lens: eight panels, each a bullseye with prisms ringed round it, and rows of prisms above and below where the panels
# lean in; brass ribs hold them. They turn in their shaders. Heights from the lamp's middle; half: how high it stands each way.
static func lens_meshes() -> Array:
	if _built.has("lens"):
		return _built["lens"]
	var g := SW.Bag.new()
	var f := SW.Bag.new()
	var half := 0.7
	var ta := tan(PI / 8.0)
	var ap := func(y: float) -> float:
		return 0.5 - 0.15 * pow(maxf(absf(y) - 0.215, 0.0) / (half - 0.215), 1.5)
	var gold := Color(0.93, 0.72, 0.36)
	for i in 8:
		var a := TAU * i / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		var tg := Vector3(-sin(a), 0, cos(a))
		var n := 24
		var put_ := func(r: float, j: int, h: float, nr: float, nh: float, al: float) -> Array:
			var t := TAU * (j % n) / n
			var d := tg * cos(t) + Vector3.UP * sin(t)
			return [out * (0.5 + h) + d * r, (d * nr + out * nh).normalized(), Color(1, 1, 1, al), Vector2(cos(t), sin(t)) * r]
		var ring := func(r0: float, h0: float, n0: Vector2, r1: float, h1: float, n1: Vector2, al: float) -> void:
			for j in n:
				g.quad(Transform3D(), put_.call(r0, j, h0, n0.x, n0.y, al), put_.call(r1, j, h1, n1.x, n1.y, al), put_.call(r1, j + 1, h1, n1.x, n1.y, al), put_.call(r0, j + 1, h0, n0.x, n0.y, al), float(i) / 8.0)
		ring.call(0.0, 0.034, Vector2(0, 1), 0.04, 0.0265, Vector2(0.36, 1), 1.0)
		ring.call(0.04, 0.0265, Vector2(0.36, 1), 0.068, 0.006, Vector2(0.95, 1), 1.0)
		var rs := [0.068, 0.103, 0.136, 0.166, 0.191]
		for e in 4:
			var lean := 0.42 + 0.13 * e
			ring.call(rs[e], 0.003, Vector2(-1, 0.12), rs[e] + 0.003, 0.0235, Vector2(-1, 0.12), 0.0)
			ring.call(rs[e] + 0.003, 0.0235, Vector2(lean * 0.75, 1), rs[e + 1], 0.003, Vector2(lean * 1.3, 1), 1.0)
		var hw := 0.5 * ta - 0.004
		var hh := 0.215
		for j in n:   # (the glass of the corners, out to the ribs)
			var q := []
			for z: Array in [[j, false], [j, true], [j + 1, true], [j + 1, false]]:
				var t := TAU * (int(z[0]) % n) / n
				var c := Vector2(cos(t), sin(t))
				var p := c * 0.191
				if z[1]:
					p = c * minf(hw / maxf(absf(c.x), 0.001), hh / maxf(absf(c.y), 0.001))
					if int(z[0]) % 6 == 3:
						p = Vector2(signf(c.x) * hw, signf(c.y) * hh)
				q.append([out * 0.503 + tg * p.x + Vector3.UP * p.y, (out + tg * c.x * 0.12 + Vector3.UP * c.y * 0.12).normalized(), Color(1, 1, 1, 0.6), p])
			g.quad(Transform3D(), q[0], q[1], q[2], q[3], float(i) / 8.0)
		for up: float in [1.0, -1.0]:
			for e in 6:
				var ya := 0.222 + (half - 0.222) * e / 6.0
				var yb := 0.222 + (half - 0.222) * (e + 1) / 6.0
				var aa: float = ap.call(ya)
				var ab: float = ap.call(yb)
				for z: Array in [[ya, aa + 0.002, ya + 0.004, aa + 0.026, Vector2(0.2, -1), Vector2(0.2, -1), 0.0], [ya + 0.004, aa + 0.026, yb - 0.002, ab + 0.002, Vector2(1, 0.12), Vector2(1, 0.62), 1.0]]:
					var q := []
					for w: Array in [[z[0], z[1], z[4], -1.0], [z[2], z[3], z[5], -1.0], [z[2], z[3], z[5], 1.0], [z[0], z[1], z[4], 1.0]]:
						var nn: Vector2 = w[2]
						var x := float(w[3]) * (float(w[1]) * ta - 0.004)
						q.append([out * float(w[1]) + tg * x + Vector3.UP * up * float(w[0]), (out * nn.x + Vector3.UP * up * nn.y + tg * float(w[3]) * 0.16).normalized(), Color(1, 1, 1, z[6]), Vector2(x, up * float(w[0]))])
					g.quad(Transform3D(), q[0], q[1], q[2], q[3], float(i) / 8.0)
		# the rib at this panel's far side
		var c := a + PI / 8.0
		var co := Vector3(cos(c), 0, sin(c))
		var pts := []
		for y: float in [-half, -0.6, -0.46, -0.3, -0.216, 0.216, 0.3, 0.46, 0.6, half]:
			pts.append(co * (float(ap.call(y)) / cos(PI / 8.0) + 0.004) + Vector3.UP * y)
		pipe(f, pts, [0.0115, 0.0115, 0.0115, 0.0115, 0.0115, 0.0115, 0.0115, 0.0115, 0.0115, 0.0115], gold, 6, 0.1, Vector3(-sin(c), 0, cos(c)))
		for y: float in [-0.2165, 0.2165]:
			var c0 := a - PI / 8.0
			var w0 := Vector3(cos(c0), 0, sin(c0)) * 0.545 + Vector3.UP * y
			var w1 := co * 0.545 + Vector3.UP * y
			pipe(f, [w0, w1], [0.0085, 0.0085], gold, 6, 0.1, Vector3.UP)
			turned(f, SW._axis(co * 0.549 + Vector3.UP * y, co), [[0.0125, 0.0, 0.0], [0.0125, 0.011, 0.0], [0.0075, 0.0155, 0.0], [0.0, 0.017, 0.0]], 8, gold)
	_built["lens"] = [g.mesh(), f.mesh()]
	return _built["lens"]


# The lens's glass: what you see in each prism is the lamp, bent by it. It turns as the old one did (TIME * speed).
const LENS := """
shader_type spatial;
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;
uniform float speed = 0.45;
uniform float glow = 0.3;
varying vec3 lp;
void vertex() {
	float a = TIME * speed;
	float c = cos(a);
	float s = sin(a);
	VERTEX = vec3(c * VERTEX.x - s * VERTEX.z, VERTEX.y, s * VERTEX.x + c * VERTEX.z);
	NORMAL = vec3(c * NORMAL.x - s * NORMAL.z, NORMAL.y, s * NORMAL.x + c * NORMAL.z);
	lp = VERTEX;
}
void fragment() {
	float face = COLOR.a;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz * mat3(MODEL_MATRIX));
	vec3 vd = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz * mat3(MODEL_MATRIX));
	float ct = clamp(dot(-vd, n), 0.0, 1.0);
	float fres = 0.04 + 0.96 * pow(1.0 - ct, 5.0);
	vec3 rd = refract(vd, n, 0.62);
	float t = max(dot(-lp, rd), 0.0);
	vec3 near = lp + rd * t;                                       // (how close the bent ray goes to the flame)
	float d = length(near * vec3(1.0, 0.6, 1.0));
	float flame = exp(-d * d / 0.011);
	float halo = exp(-d * d / 0.07);
	vec3 up = reflect(vd, n);
	float sky = smoothstep(-0.2, 0.7, up.y);
	vec3 ground = mix(vec3(0.18, 0.30, 0.30), vec3(0.55, 0.72, 0.76), smoothstep(-0.7, 0.6, rd.y));   // (green where the glass is thick)
	vec3 col = mix(ground, vec3(0.10, 0.19, 0.18), (1.0 - face) * 0.75);
	vec3 warm = vec3(1.0, 0.80, 0.46);
	ALBEDO = col * 0.5;
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
	EMISSION = warm * glow * (1.9 * flame + 0.65 * halo + 0.10) * mix(0.45, 1.0, face)
			+ vec3(0.80, 0.90, 1.0) * fres * sky * 0.35;
	ALPHA = clamp(0.34 + 0.30 * (1.0 - face) + 0.45 * fres + 0.42 * flame + 0.12 * halo, 0.0, 0.94);
}
"""


# The lens's ribs: the house kit's gilt (its GILT code), turned the same way.
static func rib_code(gilt: String) -> String:
	return gilt.replace("void fragment() {", "uniform float speed = 0.45;\nvoid vertex() {\n\tfloat a = TIME * speed;\n\tfloat c = cos(a);\n\tfloat s = sin(a);\n\tVERTEX = vec3(c * VERTEX.x - s * VERTEX.z, VERTEX.y, s * VERTEX.x + c * VERTEX.z);\n\tNORMAL = vec3(c * NORMAL.x - s * NORMAL.z, NORMAL.y, s * NORMAL.x + c * NORMAL.z);\n}\nvoid fragment() {")


# ---------------------------------------------------------------- the angel school (134 to 136)

const RAIL := [[0.010, 0.838, 0.4], [0.0225, 0.842, 0.0], [0.020, 0.857, 0.5], [0.0335, 0.875, 0.0], [0.0330, 0.8935, 0.0], [0.0265, 0.8985, 0.0], [0.003, 0.9, 0.4]]
const BASE := [[0.0342, -0.012, 0.3], [0.0335, 0.009, 0.1], [0.0275, 0.018, 0.4], [0.0275, 0.112, 0.4], [0.0205, 0.1225, 0.0], [0.0190, 0.131, 0.1], [0.0098, 0.137, 0.2]]


# The rooms' walls, over the building's own: rolled plaster above, beaded boards below under a moulded chair rail, a
# moulded skirting with its quarter round. They lie inside the depth of the plain linings they replace (34 mm), so
# everything that stands or hangs against a wall stands as it did. C: classroom.gd; HB: hollow_buildings.gd.
static func school_walls(k: Dictionary, look: int, C, HB) -> void:
	var b := SW._b(k, "b13_wall")
	var gold: Color = C.gild(look)
	var low := Color(C.WAINSCOT[look])
	var cream := Color.WHITE.lerp(gold, 0.15)
	for side: String in ["front", "back", "right", "left"]:
		var at: Array = C._wall_at(side)
		var out := (Vector3.BACK if int(at[0]) == 0 else Vector3.RIGHT) * -float(at[4])   # (into the room)
		var along := Vector3.RIGHT if int(at[0]) == 0 else Vector3.BACK
		var o: Vector3 = (Vector3.BACK if int(at[0]) == 0 else Vector3.RIGHT) * (float(at[1]) - float(at[4]) * C.T * 0.5)
		var a0: float = -C.W * 0.5 + C.T if int(at[0]) == 0 else -C.D * 0.5 + C.T
		var a1: float = C.W * 0.5 - C.T if int(at[0]) == 0 else C.FZ - C.T
		for fl in [1, 2]:
			var y0: float = C.F1 if fl == 1 else C.F2
			var y1: float = (C.SLAB - 0.05) if fl == 1 else (C.CEIL - 0.006)
			var well: bool = fl == 2 and side in ["front", "left"]   # (over the stairwell: seen from under)
			var ops := _shift(C._band_ops(HB, side, fl, 0.06, 0), y0)
			var low_ops := _shift(C._band_ops(HB, side, fl, 0.09, 1), y0)
			if int(at[0]) == 0:   # (the hall's wall stands against this one: a corner on each side of it)
				for l: Array in [ops, low_ops]:
					l.append([C.PX - C.PT * 0.5, C.PX + C.PT * 0.5, -9.0, 9.0, true])
					l.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
			_wall(b, o + Vector3.UP * y0, along, out, a0, a1, y1 - y0, ops, low_ops,
					C.PLASTER if fl == 1 else Color(C.SKYWALL[look]), low if fl == 1 else cream, 3, float(["front", "back", "right", "left"].find(side) + fl * 4) / 9.0, well)
	for fl in [1, 2]:   # both faces of the hall's wall
		var y0: float = C.F1 if fl == 1 else C.F2
		var y1: float = (C.SLAB if fl == 1 else C.CEIL) - (0.045 if fl == 1 else 0.006)
		for sx: float in [-1.0, 1.0]:
			var ops := _shift(C._band_ops(HB, "hall", fl, 0.0, 0, int(sx)), y0)
			_wall(b, Vector3(C.PX + sx * C.PT * 0.5, y0, 0), Vector3.BACK, Vector3.RIGHT * sx, -C.D * 0.5 + C.T, C.FZ - C.T, y1 - y0, ops, ops,
					C.PLASTER if fl == 1 else Color(C.SKYWALL[look]), low if fl == 1 else cream, 3, 0.5 + 0.1 * fl + 0.03 * sx, false)


static func _shift(ops: Array, y: float) -> Array:   # ([u0, u1, bottom, top] from the floor, left to right)
	var out := []
	for o: Dictionary in ops:
		out.append([float(o["u"]) - float(o["w"]) * 0.5, float(o["u"]) + float(o["w"]) * 0.5, float(o.get("b", -9.0)) - y, float(o["t"]) - y])
	out.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
	return out


# One wall: o its foot, along it, out of it into the room; from a0 to a1, h high; ops: what is cut out of the plaster, low_ops
# out of the boards. mitre: which ends run into a corner (1 a0, 2 a1).
static func _wall(b: SW.Bag, o: Vector3, along: Vector3, out: Vector3, a0: float, a1: float, h: float, ops: Array, low_ops: Array, col: Color, low: Color, mitre: int, seed: float, under: bool) -> void:
	var quad := func(u0: float, u1: float, y0: float, y1: float, d: float, c: Color) -> void:
		if u1 - u0 < 0.002 or y1 - y0 < 0.002:
			return
		var q := []
		for z: Array in [[u0, y0], [u0, y1], [u1, y1], [u1, y0]]:
			q.append([o + along * float(z[0]) + Vector3.UP * float(z[1]) + out * d, out, c, Vector2(z[0], z[1])])
		b.quad(Transform3D(), q[0], q[1], q[2], q[3], seed)
	var panel := func(list: Array, y0: float, y1: float, d: float, c: Color) -> void:
		var u := a0 + d
		for e: Array in list:
			if e[2] >= y1 or e[3] <= y0:
				continue
			var cut := d if e.size() > 4 else 0.0
			quad.call(u, float(e[0]) - cut, y0, y1, d, c)
			quad.call(e[0], e[1], y0, e[2], d, c)
			quad.call(e[0], e[1], e[3], y1, d, c)
			u = float(e[1]) + cut
		quad.call(u, a1 - d, y0, y1, d, c)
	panel.call(ops, 0.89, h, 0.004, _c(col, 1.0))
	panel.call(low_ops, 0.125, 0.85, 0.010, _c(low, 0.75))
	var trim := low.lerp(Color.WHITE, 0.12)
	for e: Array in [[RAIL, 0.838, 0.9], [BASE, 0.0, 0.137]]:
		var u := a0
		var mit: bool = mitre & 1
		var runs := []
		for w: Array in low_ops:
			if w[2] >= float(e[2]) or w[3] <= float(e[1]):
				continue
			runs.append([u, w[0], mit, w.size() > 4])
			u = w[1]
			mit = w.size() > 4
		runs.append([u, a1, mit, mitre & 2 != 0])
		for r: Array in runs:
			if float(r[1]) - float(r[0]) < 0.004:
				continue
			_strip(b, o, along, out, r[0], r[1], e[0], trim, seed, r[2], r[3], under and e[1] == 0.0)


# A moulding along a wall, its ends cut to a mitre where they meet the next wall's (m0, m1).
static func _strip(b: SW.Bag, o: Vector3, along: Vector3, out: Vector3, u0: float, u1: float, prof: Array, col: Color, seed: float, m0: bool, m1: bool, under: bool) -> void:
	var p := prof.duplicate()
	if under:
		p.push_front([0.004, -0.013, 0.4])
	var dir := []
	for i in p.size() - 1:
		var d := Vector2(float(p[i + 1][0]) - float(p[i][0]), float(p[i + 1][1]) - float(p[i][1])).normalized()
		dir.append(Vector2(d.y, -d.x))
	var at := func(i: int, n: Vector2, far: bool) -> Array:
		var d: float = p[i][0]
		var u := (u1 - (d if m1 else 0.0)) if far else (u0 + (d if m0 else 0.0))
		return [o + along * u + out * d + Vector3.UP * float(p[i][1]), out * n.x + Vector3.UP * n.y, _c(col, p[i][2]), Vector2(u, p[i][1])]
	for i in p.size() - 1:
		var n0: Vector2 = dir[i]
		var n1: Vector2 = dir[i]
		if i > 0 and n0.dot(dir[i - 1]) > 0.55:
			n0 = (n0 + dir[i - 1]).normalized()
		if i < p.size() - 2 and n1.dot(dir[i + 1]) > 0.55:
			n1 = (n1 + dir[i + 1]).normalized()
		b.quad(Transform3D(), at.call(i, n0, false), at.call(i + 1, n1, false), at.call(i + 1, n1, true), at.call(i, n0, true), seed)


# A school desk's top: birch ply under a varnish, its corners rounded, its edge showing the plies, a groove for pencils along
# the pupils' side (z +); white (upstairs): lacquer, a gilt line let into it. c: the middle of its underside.
static func desk_top(b: SW.Bag, c: Vector3, w: float, d: float, th: float, col: Color, seed: float, white := false) -> void:
	var r := 0.04
	var line := []
	for q in 4:
		var s := Vector2(1.0 if q == 0 or q == 3 else -1.0, 1.0 if q < 2 else -1.0)
		for i in 3:
			var a := PI * 0.5 * (q + i / 2.0)
			line.append([Vector2(s.x * (w * 0.5 - r), s.y * (d * 0.5 - r)), Vector2(cos(a), sin(a))])
	var n := line.size()
	var sd := fposmod(seed, 1.0) + (1.0 if white else 0.0)
	var at := func(j: int, inset: float, y: float, nn: Vector2, al: float) -> Array:
		var e: Array = line[j % n]
		var p: Vector2 = e[0] + (e[1] as Vector2) * (r - inset)
		return [c + Vector3(p.x, y, p.y), Vector3(e[1].x * nn.x, nn.y, e[1].y * nn.x), _c(col, al), Vector2(p.x, y) if al == 0.5 else p]
	for j in n:
		var flip: bool = absf((line[j][1] as Vector2).x) > 0.8 and absf((line[(j + 1) % n][1] as Vector2).x) > 0.8
		for e: Array in [[0.0, 0.002, Vector2(1, 0), 0.5, 0.0, th - 0.005, Vector2(1, 0), 0.5], [0.0, th - 0.005, Vector2(1, 0.12), 0.0, 0.005, th, Vector2(0.1, 1), 0.3]]:
			var q := [at.call(j, e[0], e[1], e[2], e[3]), at.call(j, e[4], e[5], e[6], e[7]), at.call(j + 1, e[4], e[5], e[6], e[7]), at.call(j + 1, e[0], e[1], e[2], e[3])]
			if flip and e[3] == 0.5:
				for z: Array in q:
					z[3] = Vector2((z[0] as Vector3).z - c.z, z[3].y)
			b.quad(Transform3D(), q[0], q[1], q[2], q[3], sd)
	for e: Array in [[th, 1.0, 0.005, 1.0], [0.002, -1.0, 0.0, 0.62]]:
		for j in range(1, n - 1):
			var q := []
			for z: int in [0, j, j + 1]:
				var p: Array = at.call(z, e[2], e[0], Vector2(0, e[1]), e[3])
				p[1] = Vector3(0, e[1], 0)
				q.append(p)
			b.tri(Transform3D(), q[0], q[1], q[2], sd)


# A moulded seat and backrest: dished, rolled over at the front, the backrest curved round the sitter and riveted to its posts.
# c: the chair's foot; bc, lean: the backrest's middle and how it leans.
static func chair_shell(b: SW.Bag, c: Vector3, bc: Vector3, lean: float, col: Color, seed: float) -> void:
	var sd := 2.0 + fposmod(seed, 1.0)
	var skin := func(xf: Transform3D, xs: Array, sec: Callable, m: int, al: float) -> void:
		var g := []
		for x: float in xs:
			g.append(sec.call(x))
		for i in xs.size() - 1:
			for j in m:
				var q := []
				for z: Array in [[i, j], [i + 1, j], [i + 1, (j + 1) % m], [i, (j + 1) % m]]:
					var p: Vector3 = g[z[0]][z[1]]
					var a: Vector3 = g[z[0]][(int(z[1]) + 1) % m] - g[z[0]][(int(z[1]) + m - 1) % m]
					var t: Vector3 = g[mini(int(z[0]) + 1, xs.size() - 1)][z[1]] - g[maxi(int(z[0]) - 1, 0)][z[1]]
					var nn := a.cross(t).normalized()
					var mid := Vector3(p.x * 0.6, 0, 0)
					if nn.dot(p - mid) < 0.0:
						nn = -nn
					q.append([p, nn, _c(col, al), Vector2(p.x, p.z if al > 0.75 else p.y)])
				b.quad(xf, q[0], q[1], q[2], q[3], sd)
		for e in 2:
			var row: Array = g[0] if e == 0 else g[xs.size() - 1]
			var out := Vector3(-1.0 if e == 0 else 1.0, 0, 0)
			for j in range(1, m - 1):
				var q := []
				for z: int in [0, j, j + 1]:
					q.append([row[z], out, _c(col, al), Vector2(row[z].x, row[z].z if al > 0.75 else row[z].y)])
				b.tri(xf, q[0], q[1], q[2], sd)
	# the seat: one sheet, dished where you sit, turned down all round its edge; a plain underside
	var xs := [-0.2, -0.186, 0.0, 0.186, 0.2]
	var zs := [-0.186, -0.172, -0.06, 0.07, 0.17, 0.188]
	var top := func(x: float, z: float) -> float:
		return -0.013 * maxf(1.0 - pow(absf(x) / 0.19, 2.5), 0.0) * maxf(1.0 - pow(absf(z + 0.03) / 0.17, 2.0), 0.0) + 0.004 * smoothstep(0.06, 0.17, z) - 0.010 * smoothstep(0.165, 0.19, z)
	var g := []
	for i in xs.size():
		var row := []
		for j in zs.size():
			var ex: bool = i == 0 or i == xs.size() - 1
			var ez: bool = j == 0 or j == zs.size() - 1
			var x: float = xs[i]
			var z: float = zs[j]
			if (ex or absf(x) == 0.186) and (ez or j == 1 or j == zs.size() - 2):   # (round corners)
				x -= signf(x) * (0.011 if ex and ez else 0.003)
				z -= signf(z) * (0.011 if ex and ez else 0.003)
			var nn := Vector3(-(float(top.call(x + 0.01, z)) - float(top.call(x - 0.01, z))) / 0.02, 1.0, -(float(top.call(x, z + 0.01)) - float(top.call(x, z - 0.01))) / 0.02)
			if ex or ez:
				nn = Vector3(signf(x) if ex else 0.0, 0.25, signf(z) if ez else 0.0)
			row.append([Vector3(x, float(top.call(x, z)) - (0.012 if ex or ez else 0.0), z), nn.normalized(), _c(col, 1.0), Vector2(x, z)])
		g.append(row)
	var sx := Transform3D(Basis(), c + Vector3(0, 0.4685, 0))
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			b.quad(sx, g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], sd)
	var rim := []
	for i in xs.size():
		rim.append(g[i][0])
	for j in range(1, zs.size()):
		rim.append(g[xs.size() - 1][j])
	for i in range(xs.size() - 2, -1, -1):
		rim.append(g[i][zs.size() - 1])
	for j in range(zs.size() - 2, 0, -1):
		rim.append(g[0][j])
	for j in rim.size():
		var q := []
		for z: Array in [[Vector3(0, -0.017, 0), Vector2.ZERO], [rim[j][0], rim[j][3]], [rim[(j + 1) % rim.size()][0], rim[(j + 1) % rim.size()][3]]]:
			q.append([z[0], Vector3.DOWN, _c(col.darkened(0.12), 1.0), Vector2(0.05, 0.05) + (z[1] as Vector2) * 0.3])
		b.tri(sx, q[0], q[1], q[2], sd)
	var back := func(x: float) -> Array:
		var u := absf(x) / 0.2
		var z := -0.016 * u * u + 0.006
		var h := 0.1 - 0.022 * smoothstep(0.8, 1.0, u)
		return [Vector3(x, -h, z - 0.006), Vector3(x, h, z - 0.006), Vector3(x, h - 0.002, z + 0.007), Vector3(x, -h + 0.002, z + 0.007)]
	skin.call(Transform3D(Basis(Vector3.RIGHT, -lean), bc), [-0.2, -0.18, 0.0, 0.18, 0.2], back, 4, 0.6)


# A ring lying level round c: sec [[in or out from r, up, normal out, normal up], ...] all the way round its section (closed
# where it comes back to its start).
static func ring(b: SW.Bag, c: Vector3, u: Vector3, w: Vector3, r: float, sec: Array, n: int, col: Color, seed := 0.1) -> void:
	var up := u.cross(w).normalized()
	if up.y < 0.0:
		up = -up
	for i in sec.size() - 1:
		for j in n:
			var q := []
			for z: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a := TAU * (int(z[1]) % n) / n
				var d := u * cos(a) + w * sin(a)
				var s: Array = sec[z[0]]
				q.append([c + d * (r + float(s[0])) + up * float(s[1]), (d * float(s[2]) + up * float(s[3])).normalized(), col, Vector2(0, 0.6)])
			b.quad(Transform3D(), q[0], q[1], q[2], q[3], seed)


static func _round_sec(r: float, n: int) -> Array:
	var out := []
	for i in n + 1:
		var a := TAU * i / n + 0.4
		out.append([cos(a) * r, sin(a) * r, cos(a), sin(a)])
	return out


# A halo lamp's ring: a gilt trough hung open side in, a glowing tube of light lying in it; the rose on the ceiling, an eye on
# the ring for each of its wires. g: the gilt's bag, l: the light's.
static func halo_lamp(g: SW.Bag, l: SW.Bag, ceil: Vector3, c: Vector3, r: float, gold: Color) -> void:
	var n := 26
	ring(g, c, Vector3.RIGHT, Vector3.BACK, r, [[-0.029, -0.014, -0.35, -1.0], [0.004, -0.0285, 0.2, -1.0], [0.0325, 0.002, 1.0, 0.1], [0.002, 0.0295, 0.15, 1.0], [-0.029, 0.017, -0.35, 1.0]], n, gold)
	ring(l, c, Vector3.RIGHT, Vector3.BACK, r, [[-0.029, 0.015, -0.4, 1.0], [-0.0455, 0.002, -1.0, 0.0], [-0.029, -0.011, -0.4, -1.0]], n, Color.WHITE)
	turned(g, Transform3D(Basis(), ceil), [[0.0, -0.036, 0.0], [0.018, -0.031, 0.0], [0.05, -0.024, 0.0], [0.074, -0.008, 0.0], [0.074, 0.0, 0.0]], 12, gold)
	for i in 3:
		var a := TAU * i / 3.0 + 0.3
		turned(g, Transform3D(Basis(), c + Vector3(cos(a) * r, 0.024, sin(a) * r)), [[0.011, 0.0, 0.0], [0.0, 0.013, 0.0]], 4, gold)


# A floor cushion cut to a cloud's outline: seven puffs of different sizes round it, plump sides, a cord sewn round its top
# edge, the top drawn down to a button. size: how far it reaches.
static func cloud_pouf(b: SW.Bag, c: Vector3, yaw: float, size: float, seed: float, gold: Color) -> void:
	var white := Color(1.0, 0.995, 0.985)
	var wide := [1.25, 0.8, 1.05, 0.72, 1.15, 0.85, 0.95]   # (how much of the way round each puff takes)
	var total := 0.0
	for w: float in wide:
		total += w
	var line := []   # (the outline: [angle, how far, how deep in a fold])
	var a := yaw
	for i in wide.size():
		var step: float = TAU * float(wide[i]) / total
		for t: float in ([0.0, 0.14, 0.38, 0.62, 0.86] if float(wide[i]) > 0.98 else [0.0, 0.18, 0.5, 0.82]):
			var x := t * 2.0 - 1.0
			var puff := sqrt(maxf(1.0 - x * x * 0.97, 0.0))
			line.append([a + step * t, size * (0.80 + (0.10 + 0.085 * float(wide[i])) * puff), 1.0 if t == 0.0 else 0.0])
		a += step
	var n := line.size()
	# (how far out, how high, how much of the outline's folds it has)
	var rows := [[0.92, 0.0, 1.0], [1.0, 0.13, 1.0], [0.93, 0.306, 0.9], [0.60, 0.386, 0.42], [0.26, 0.392, 0.1]]
	var pos := func(j: int, i: int) -> Vector3:
		var l: Array = line[posmod(j, n)]
		var r: Array = rows[i]
		var far: float = lerpf(size * 0.93, float(l[1]), float(r[2])) * float(r[0])
		return Vector3(cos(float(l[0])) * far, float(r[1]) - 0.012 * float(l[2]) * (1.0 if i > 1 and i < 4 else 0.0), sin(float(l[0])) * far * 0.9)
	var v := []
	for i in rows.size():
		var row := []
		for j in n:
			var l: Array = line[j]
			var t: Vector3 = pos.call(j + 1, i) - pos.call(j - 1, i)
			var s: Vector3 = pos.call(j, mini(i + 1, rows.size() - 1)) - pos.call(j, maxi(i - 1, 0))
			var nn := s.cross(t).normalized()
			var p: Vector3 = pos.call(j, i)
			if nn.dot(p + Vector3(0, -0.12, 0)) < 0.0:
				nn = -nn
			row.append([c + p, nn, _c(white, 1.0 - 0.9 * float(l[2]) * float(rows[i][2])), Vector2.ZERO])
		v.append(row)
	for i in rows.size() - 1:
		for j in n:
			b.quad(Transform3D(), v[i][j], v[i + 1][j], v[i + 1][(j + 1) % n], v[i][(j + 1) % n], seed)
	var mid := [c + Vector3(0, 0.366, 0), Vector3.UP, _c(white, 0.25), Vector2.ZERO]
	for j in n:
		b.tri(Transform3D(), v[rows.size() - 1][j], mid, v[rows.size() - 1][(j + 1) % n], seed)
	turned(b, Transform3D(Basis(), c + Vector3(0, 0.366, 0)), [[0.026, 0.0, 0.6], [0.021, 0.011, 1.0], [0.0, 0.015, 1.0]], 7, gold.lightened(0.15), seed)
	# the cord
	var along := 0.0
	for j in n:
		var p0: Vector3 = pos.call(j, 2)
		var p1: Vector3 = pos.call(j + 1, 2)
		var len_ := p0.distance_to(p1)
		var ring_ := func(jj: int, at: float) -> Array:
			var p: Vector3 = pos.call(jj, 2)
			var t: Vector3 = (pos.call(jj + 1, 2) - pos.call(jj - 1, 2)).normalized()
			var o := Vector3(p.x, 0, p.z)
			o = (o - t * o.dot(t)).normalized()
			var out := []
			for e: float in [-1.3, 0.75, 2.8]:
				var d := o * cos(e) + Vector3.UP * sin(e)
				out.append([c + p + d * 0.0125, d, _c(gold, 1.0), Vector2(at, 1.0 + (e + 1.35) * 0.1)])
			return out
		var r0: Array = ring_.call(j, along)
		var r1: Array = ring_.call(j + 1, along + len_)
		for e in 2:
			b.quad(Transform3D(), r0[e], r0[e + 1], r1[e + 1], r1[e], seed)
		along += len_


# Everything of the angel school's this file draws, for one look: [[bucket, mesh], ...]. INS: angel_school_inside.gd.
static func school(look: int, C, INS, HB) -> Array:
	return made("school_%d" % look, func(k: Dictionary) -> void:
		var gold: Color = C.gild(look)
		school_walls(k, look, C, HB)
		var d := SW._b(k, "b13_desk")
		var gl := SW._b(k, "ch_gilt")
		for fi in 2:
			var f: float = [C.F1, C.F2][fi]
			for e: Array in INS.desk_spots(fi):
				var at: Vector3 = e[0]
				var n: int = e[1]
				var seed := SW._h(n + fi * 11.0, 41.0)
				desk_top(d, at + Vector3(0, 0.698, 0), 1.3, 0.56, 0.036, Color("#d9b27a") if fi == 0 else Color("#f3f0e8"), seed, fi == 1)
				for sx: float in [-1.0, 1.0]:
					var ch := at + Vector3(sx * 0.33, 0, 0.58)
					var seat: Color = INS.SEATS[(n * 2 + (0 if sx < 0.0 else 1) + look) % INS.SEATS.size()]
					chair_shell(d, ch, ch + Vector3(0, 0.73, 0.192), atan2(0.055, 0.45), seat, SW._h(n * 2.0 + sx + fi * 31.0, 42.0))
					if fi == 1:
						ring(gl, ch + Vector3(0, 1.02, 0.225), Vector3.RIGHT, Vector3.BACK, 0.075, _round_sec(0.0088, 3), 12, gold)
		for e: Array in INS.lamp_spots():
			halo_lamp(gl, SW._b(k, "halo_glow"), e[0], (e[0] as Vector3) - Vector3(0, e[2], 0), e[1], gold)
		for i in INS.POUFS.size():
			cloud_pouf(SW._b(k, "b13_plush"), (INS.POUFS[i] as Vector3) + Vector3(0, C.F2, 0), 0.7 + i * 1.9, 0.36 - 0.03 * (i % 2), 0.13 + 0.31 * i, gold))


# ---------------------------------------------------------------- the lava swamp (141, 142)

# Burnt through: what the great stump's inside, its roots and its floor are made of now, drawn from where a place is and not
# from its part (nothing for it to run crooked across). Charcoal, cracked all through into blocks, finer cracks inside each, a
# silvery sheen, ash where it lies level; the fire is down in the cracks. swamp_pieces.gd BARK_SHADER takes it in at its two
# marks, for the stump only.
const CHAR_FN := """
// [how far from the crack beside it, which block 0..1]
vec2 block(vec3 p, float seed) {
	vec3 i = floor(p - 0.5);
	float a = 9.0, b = 9.0, who = 0.0;
	for (int k = 0; k < 8; k++) {
		vec3 c = i + vec3(float(k & 1), float((k >> 1) & 1), float(k >> 2));
		vec3 q = c + 0.16 + 0.68 * vec3(hb(c + seed), hb(c + seed + 17.0), hb(c + seed + 31.0)) - p;
		float d = max(max(abs(q.x), abs(q.y)), abs(q.z)) * 0.35 + length(q) * 0.65;
		if (d < a) {
			b = a;
			a = d;
			who = hb(c + seed + 57.0);
		} else {
			b = min(b, d);
		}
	}
	return vec2(b - a, who);
}
"""
const CHAR := """
	float mid = mix(4.75, 3.9, clamp(op.y / 4.0, 0.0, 1.0));      // (halfway through the wall)
	float burnt = smoothstep(mid + 0.2, mid - 0.2, length(op.xz)) * smoothstep(9.5, 8.0, op.y);
	float out_ = 1.0 - burnt;
	burnt = max(burnt, 1.0 - smoothstep(2.1, 3.0, op.y + 1.7 * (n3(vec3(op.x * 1.6, op.y * 0.5, op.z * 1.6) + 9.0) - 0.5)));      // (outside, its whole foot, up in tongues: no edge along the roots)
	burnt = max(burnt, 1.0 - smoothstep(0.7, 0.8, round_));
	if (burnt > 0.0) {
		float wall = smoothstep(0.8, 2.4, op.y);
		float lvl = smoothstep(0.55, 0.85, up3.y);
		vec3 q = op * mix(vec3(3.7, 3.7, 3.7), vec3(4.1, 2.3, 4.1), wall);
		vec3 wob = vec3(n3(op * 2.6), n3(op * 2.6 + 19.0), n3(op * 2.6 + 41.0)) - 0.5;
		q += wob * 0.75 + (vec3(n3(op * 11.0), n3(op * 11.0 + 7.0), n3(op * 11.0 + 13.0)) - 0.5) * 0.16;
		vec2 big = block(q, 3.0);
		float pq = px * 4.0;
		float crack = 1.0 - smoothstep(0.02, 0.085 + pq, big.x);
		float dome = smoothstep(0.0, 0.42, big.x);
		float fibre = n3(vec3(op.x * 26.0, op.y * mix(26.0, 3.0, wall), op.z * 26.0));
		float small = 0.0;
		float ch = dome * 0.050 + fibre * 0.006;
		vec2 fin = vec2(0.5, big.y);
#ifndef LOW
		float near_ = 1.0 - smoothstep(0.012, 0.05, px);
		float keen = 1.0 - smoothstep(0.004, 0.013, px);      // (its finest relief goes first: it broke up into squares)
		if (near_ > 0.0)      // (far off none of it shows)
			fin = block(op * mix(vec3(13.0), vec3(15.0, 9.0, 15.0), wall) + wob * 2.6 + big.y * 19.0, 11.0);
		small = (1.0 - smoothstep(0.03, 0.13 + px * 14.0, fin.x)) * near_ * smoothstep(0.02, 0.2, big.x);
		float grit = keen > 0.0 ? n3(op * 95.0) : 0.5;
		ch = dome * 0.050 + (smoothstep(0.0, 0.3, fin.x) * 0.011 + (fin.y - 0.5) * 0.004) * mix(0.35 * near_, 1.0, keen) + (fibre * 0.007 + grit * 0.0012) * keen;
#endif
		vec3 cc = mix(vec3(0.0135, 0.0125, 0.0130), vec3(0.034, 0.030, 0.030), fin.y * 0.5 + big.y * 0.5);
		float brown = smoothstep(0.50, 0.72, n3(op * vec3(1.5, 0.9, 1.5) + 27.0)) * smoothstep(0.04, 0.2, big.x);      // (wood the fire hasn't had yet)
		cc = mix(cc, vec3(0.088, 0.041, 0.020) * (0.5 + 0.9 * fibre) * (0.8 + 0.4 * fin.y), brown * 0.75);
		cc = mix(cc, cc * 1.7 + 0.018, smoothstep(0.10, 0.17, big.x) * smoothstep(0.34, 0.17, big.x) * 0.55);          // (a block's worn shoulder)
		cc *= (1.0 - 0.80 * crack) * (1.0 - 0.55 * small);
		cc = mix(cc, cc * 1.5 + vec3(0.020, 0.018, 0.017), out_ * 0.8);                                                 // (the weather has had it)
		cc *= tint;
		float dust = smoothstep(0.35, 0.75, n3(op * 5.0 + 3.0) + 0.35 * lvl - 0.15) * mix(0.10, 0.75, lvl) * (0.35 + 0.65 * smoothstep(0.02, 0.2, big.x));
		cc = mix(cc, vec3(0.150, 0.140, 0.132) * (0.6 + 0.6 * fibre), dust * (0.40 + 0.5 * ash));
		// the fire: down in the cracks round where it burns, and coals where it has eaten right in
		float at_ = deep + 0.30 * (n3(op * 2.1 + 15.0) - 0.5);
		float lines = crack * smoothstep(0.05, 0.42, at_) + small * smoothstep(0.30, 0.75, at_) * 0.75;
		float coal = smoothstep(0.52, 0.95, at_ + 0.30 * (crack - 0.35) + 0.22 * (0.5 - fin.y));
		coal *= 1.0 - 0.72 * smoothstep(0.42, 0.66, n3(op * 13.0 + 21.0)) * (1.0 - crack);                        // (its skin of ash)
		float ce = clamp(max(lines * 0.95, coal), 0.0, 1.0) * fire;
		ce *= 0.9 + 0.1 * sin(TIME * 0.7 + op.y * 1.5 + op.x);
		c = mix(c, cc, burnt);
		e = mix(e, ce, burnt);
		h = mix(h, ch * (1.0 - smoothstep(0.03, 0.09, px)), burnt);
		sheen = burnt * (1.0 - dust) * (1.0 - 0.8 * ce) * (1.0 - crack);
	}
#ifndef LOW
	if (burnt < 1.0) {      // (the bark over it: each slab split along its grain and across, a little)
		vec3 w3 = vec3(n3(op * 3.1), n3(op * 3.1 + 19.0), n3(op * 3.1 + 41.0)) - 0.5;
		vec2 sp = block(vec3(op.x * 7.5, op.y * 1.9, op.z * 7.5) + w3 * 1.5, 23.0);
		float vis = 1.0 - smoothstep(0.012, 0.05, px);
		vec2 sq = vis > 0.0 ? block(vec3(op.x * 21.0, op.y * 6.5, op.z * 21.0) + w3 * 3.0 + sp.y * 9.0, 29.0) : vec2(0.5);
		float g1 = 1.0 - smoothstep(0.02, 0.11 + px * 8.0, sp.x);
		float g2 = (1.0 - smoothstep(0.02, 0.15 + px * 22.0, sq.x)) * vis;
		float raw_ = (1.0 - burnt) * (1.0 - e);
		c = mix(c, c * (0.72 + 0.62 * sp.y) * (0.90 + 0.2 * sq.y) * (1.0 - 0.62 * g1) * (1.0 - 0.38 * g2), raw_);
		h += raw_ * (smoothstep(0.0, 0.35, sp.x) * 0.026 + smoothstep(0.0, 0.3, sq.x) * 0.008) * vis;
	}
#endif
"""

# The giant skull's bone, drawn from where a place is and not from its part (the lines that rippled where two parts met came
# from that): old bone gone brown in its hollows and worn pale on its brow, fine pits, hairline cracks that fork, the wandering
# seams where a skull's plates have grown together, honeycomb where the jaw's ends are broken open. Its horns and teeth keep
# their grain, and let it go where they meet the bone.
const SKULL := """
uniform vec3 tint : source_color = vec3(1.0);
uniform float gray = 0.0;
uniform float soot = 0.0;
uniform float scorch = 0.0;
varying vec3 on;
void vertex() {
	op = VERTEX;
	on = NORMAL;
	part = CUSTOM0;
}
// how far from a seam between two plates that lies along `a` (d: how far off it, m)
float suture(float d, float a, float s) {
	float w = (n3(vec3(a * 1.7, s, 1.0)) - 0.5) * 0.20 + (n3(vec3(a * 9.0, s, 5.0)) - 0.5) * 0.10 + (abs(fract(a * 7.0 + n3(vec3(a * 5.0, s, 9.0))) - 0.5) - 0.25) * 0.075;
	return abs(d + w);
}
// round pits: one to a cell at most
float dots(vec3 p, float r, float many) {
	vec3 i = floor(p);
	vec3 h = vec3(hv(i + 3.0), hv(i + 19.0), hv(i + 37.0));
	float s = r * (0.45 + 0.55 * h.y);
	float d = distance(p, i + s + (1.0 - 2.0 * s) * h);
	return step(1.0 - many, hv(i + 53.0)) * (1.0 - smoothstep(s * 0.55, s, d));
}
// cracks: how far from the face between two cells, in cells, measured along the surface (nn): the same width all along, and
// none where the surface runs along inside one (that drew as a stain)
float split(vec3 p, vec3 nn) {
	vec3 i = floor(p - 0.5);
	vec3 a = vec3(9.0), b = vec3(9.0);
	float da = 99.0, db = 99.0;
	for (int k = 0; k < 8; k++) {
		vec3 c = i + vec3(float(k & 1), float((k >> 1) & 1), float(k >> 2));
		vec3 q = c + 0.25 + 0.5 * vec3(hv(c), hv(c + 17.0), hv(c + 31.0)) - p;
		float d = dot(q, q);
		if (d < da) {
			b = a;
			db = da;
			a = q;
			da = d;
		} else if (d < db) {
			b = q;
			db = d;
		}
	}
	vec3 m = normalize(b - a);
	float s = length(cross(m, nn));
	return dot(0.5 * (a + b), m) / max(s, 0.3) + max(0.55 - s, 0.0) * 0.5;
}
float bone_h(vec3 p, float px, float ends, out float pit, out float comb) {
	float fine = 1.0 - smoothstep(0.006, 0.03, px);
	float where = smoothstep(0.44, 0.70, n3(p * 2.3 + 31.0));
	pit = max(dots(p * 24.0 + n3(p * 14.0) * 0.5, 0.17, 0.55 * where), dots(p * 47.0 + 5.0, 0.24, 0.75 * where)) * fine;
	comb = 0.0;
	float h = n3(p * 6.0) * 0.012 + n3(p * vec3(19.0, 13.0, 19.0)) * 0.0045 - pit * 0.0038 + n3(p * 88.0 + 9.0) * 0.0007 * fine;
	if (ends > 0.01) {   // (where the joint's skin of bone has worn through: the sponge under it)
		comb = max(dots(p * 40.0 + n3(p * 12.0) * 0.8, 0.40, 0.95), dots(p * 71.0 + 3.0, 0.40, 0.9) * 0.8) * ends * smoothstep(0.02, 0.008, px);
		h -= comb * 0.0055;
	}
	return h;
}
void fragment() {
	vec3 face = FRONT_FACING ? vec3(1.0) : vec3(-1.0);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 nn = normalize(on) * face.x;
	vec3 c = corner(COLOR.rgb) * 1.12;
	float open = clamp(COLOR.a, 0.0, 1.0);
	float up_ = step(1.6, op.y);                                       // (horns above, teeth below)
	float is_horn = smoothstep(0.35, 0.65, part.w) * up_;
	float is_tooth = smoothstep(0.7, 1.3, part.w + (n3(op * 30.0) - 0.5) * 0.5) * (1.0 - up_);
	float own = max(is_horn, is_tooth);
	float px = length(fwidth(op));
	float n = n3(op * 1.6);
	// the horns and the teeth, along themselves
	vec3 g = vec3(part.xy * 22.0, part.z * 1.7);
	float crooked = smoothstep(26.0, 60.0, length(fwidth(g)) / max(px, 1e-5));      // (where its own measure jumps: let go of the grain)
	float grain = mix(n3(g) * 0.6 + n3(g * vec3(2.3, 2.3, 2.6) + 11.0) * 0.4, n3(op * vec3(14.0, 5.0, 14.0)), crooked);
	float rings = mix(n3(vec3(part.z * 9.0, 3.0, 1.0)), 0.5, crooked) * is_horn;
	// the bone
	float hinge = distance(vec3(abs(op.x + 0.01), op.yz), vec3(1.06, 0.50, 0.40));
	float ends = smoothstep(0.42, 0.62, n3(op * 9.0 + 2.0) + 0.45 - hinge * 1.7) * (1.0 - own);
	float pit, comb;
	float h0 = bone_h(op, px, ends, pit, comb);
	vec3 warp = vec3(n3(op * 3.0 + 2.0), n3(op * 3.0 + 12.0), n3(op * 3.0 + 22.0)) - 0.5;
	vec3 jag = vec3(n3(op * 17.0 + 4.0), n3(op * 17.0 + 14.0), n3(op * 17.0 + 24.0)) - 0.5;
	float e1 = split(op * 0.95 + warp * 0.34 + jag * 0.055, nn) / 0.95;           // (metres)
	float e2 = split(op * 2.7 + warp * 0.55 + jag * 0.14 + 7.0, nn) / 2.7;
	float in1 = smoothstep(0.44, 0.60, n3(op * 1.1 + 3.0)) * (1.0 - own);
	float in2 = smoothstep(0.60, 0.74, n3(op * 1.5 + 13.0)) * (1.0 - own);
	float c1 = (1.0 - smoothstep(0.0016 * in1, 0.0045 * in1 + px * 1.1, e1)) * step(0.02, in1) * (1.0 - smoothstep(0.03, 0.08, px));
	float c2 = (1.0 - smoothstep(0.0008 * in2, 0.0026 * in2 + px * 1.0, e2)) * step(0.02, in2) * (1.0 - smoothstep(0.010, 0.03, px)) * 0.7;
	float crack = max(c1, c2);
	float crown = smoothstep(1.7, 2.1, op.y) * (1.0 - own);
	float s1 = suture(op.x, op.z + op.y * 0.6, 2.0);
	float s2 = suture(op.z + 0.62 - op.y * 0.10, op.x + op.y * 0.4, 8.0);
	float su = min(s1, s2);
	float suline = (1.0 - smoothstep(0.004, 0.011 + px * 1.3, su)) * crown * (1.0 - smoothstep(0.03, 0.08, px));
	float sulip = (1.0 - smoothstep(0.01, 0.06, su)) * crown;
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))), 0.10);
	vec3 b = c;
	b *= 0.84 + 0.30 * n3(op * 3.1 + 4.0) + 0.14 * (n3(op * 17.0) - 0.5);
	b = mix(b, b * vec3(1.16, 1.12, 1.04) + 0.02, smoothstep(0.62, 0.95, open) * 0.55);                              // (worn pale where the weather gets at it)
	float brown = clamp(smoothstep(0.75, 0.25, open) * 0.8 + smoothstep(0.52, 0.76, n3(op * 1.9 + 23.0)) * 0.45, 0.0, 1.0);
	b = mix(b, b * vec3(0.60, 0.43, 0.27), brown * 0.75);
	b = mix(b, b * vec3(0.45, 0.32, 0.22), sulip * 0.30);
	b *= (1.0 - 0.45 * pit) * (1.0 - 0.72 * crack) * (1.0 - 0.70 * suline);
	b = mix(b, b * vec3(0.30, 0.22, 0.16), comb * 0.85);
	vec3 o = c * (0.72 + 0.50 * grain) * (0.86 + 0.28 * rings);
	c = mix(b, o, own);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * 1.06, gray * (1.0 - is_horn));
	c *= mix(tint, vec3(1.0), is_horn);
	float low = soot > 0.0 ? (1.0 - smoothstep(0.0, soot, op.y + (n - 0.5) * soot)) : 0.0;
	low *= 0.72 + 0.42 * n3(op * 5.0 + 2.0);
	c = mix(c, vec3(0.018, 0.014, 0.012), clamp(low, 0.0, 1.0) * 0.82);
	float hot = scorch * low * low * smoothstep(0.35, 0.7, n3(op * 2.6 + 5.0));                                        // (fire still in its cracks, near the ground)
	float ember = hot * max((1.0 - smoothstep(0.0, 0.016 + px, e2)) * 0.9, (1.0 - smoothstep(0.0, 0.020 + px, e1)));
	ALBEDO = c;
	EMISSION = vec3(1.0, 0.17, 0.02) * ember * 1.1;
	ROUGHNESS = mix(0.80 - 0.14 * smoothstep(0.7, 0.95, open), 0.5, own);
	SPECULAR = mix(0.26, 0.42, own);
	AO = 0.45 + 0.55 * open;
	AO_LIGHT_AFFECT = 0.35;
#ifndef LOW
	float p2, k2;
	float e = max(0.004, px * 0.8);
	vec3 gr = vec3(0.0);
	if (px < 0.05)      // (past that its relief is under a pixel)
		gr = vec3(bone_h(op + vec3(e, 0.0, 0.0), px, ends, p2, k2), bone_h(op + vec3(0.0, e, 0.0), px, ends, p2, k2), bone_h(op + vec3(0.0, 0.0, e), px, ends, p2, k2)) - h0;
	gr = gr / e * (1.0 - own);
	gr -= nn * dot(nn, gr);
	vec3 t = normalize(nn - gr * 0.9);
	vec3 vn = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * t, 0.0)).xyz);
	NORMAL = bump(VERTEX, vn, (grain * 0.006 + rings * 0.010) * own * (1.0 - smoothstep(0.012, 0.05, px)) - crack * 0.006 - suline * 0.007);
#endif
}
"""
