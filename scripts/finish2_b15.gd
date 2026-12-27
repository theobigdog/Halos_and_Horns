# The insides of the cottage, the townhouse and the barn at close-up finish (Dec 23, numbers 152 to 158): the cottage's stone
# chimney; the townhouse's stairs, coal fires and ceiling roses; the barn's stairs, back door and window frames.
# house_cottage.gd, house_townhouse.gd and house_barn.gd keep the plan, every solid you bump into and all the rest; they call
# cottage(), townhouse() and barn() here from dress(). A solid house (HouseKit.shut_all, nobody sees its inside) keeps the
# plain old shapes.
#
# Buckets, k: name -> finish_switches.gd's Bag (a corner is place, normal, color, uv; the normals are written, none worked out).
#   n_rubble   field stones and their mortar (UV2.x 1: mortar); UV.x how sooty, UV.y how deep in a joint; alpha 0 a rubbed edge
#   n_brick    fire bricks and their mortar, as n_rubble
#   n_paint    old paint on weathered boards (u, v metres along and across the grain; u about 100: a sawn end); alpha 0 an edge
#   n_plaster  cast plaster, many times painted; alpha 0 a high edge, UV.x how deep in a hollow (dust, old paint)
#   n_marble   honed marble; alpha 0 an edge, UV.x dirt
#   x_, sw_, h_, s_   the kits' own (fine_kit.gd, finish_switches.gd, finish_home.gd, finish_street.gd)
#   k_         house_kit.gd's dressing materials
# No random generator (_h gives each number its own), no instance uniforms, no particles.
extends RefCounted

const SW = preload("res://scripts/finish_switches.gd")
const FK = preload("res://scripts/fine_kit.gd")
const FH = preload("res://scripts/finish_home.gd")
const FT = preload("res://scripts/finish_street.gd")
const HK = preload("res://scripts/house_kit.gd")
const Perf = preload("res://scripts/perf.gd")
const Graphics = preload("res://scripts/graphics.gd")

const MODES := {"n_rubble": 125, "n_brick": 126, "n_paint": 127, "n_plaster": 128, "n_marble": 129}
const SAWN := {"n_paint": 100.0, "s_timber": 100.0, "x_oak": 100.0, "h_wood": -100.0}   # (where a surface's sawn end starts in u)

static var _mats := {}


static func material(bucket: String) -> Material:
	match bucket.get_slice("_", 0):
		"h": return FH.material(bucket)
		"s": return FT.material(bucket)
		"k": return HK.dmat(bucket.substr(2))
		"n":
			if not _mats.has(bucket):
				var m := ShaderMaterial.new()
				m.shader = (FK.material("x_iron") as ShaderMaterial).shader   # (the kit's one shader: nothing new to warm up)
				m.set_shader_parameter("mode", MODES[bucket])
				_mats[bucket] = m
			return _mats[bucket]
	return SW.material(bucket)


static func _h(i: float, s := 0.0) -> float:
	return fposmod(sin(i * 127.1 + s * 311.7 + 1.3) * 43758.5453, 1.0)


# A smooth 0..1 along a line, its own for each s.
static func _wave(x: float, s := 0.0) -> float:
	var i := floorf(x)
	var f := x - i
	return lerpf(_h(i, s), _h(i + 1.0, s), f * f * (3.0 - 2.0 * f))


static func _b(k: Dictionary, bucket: String) -> SW.Bag:
	return SW._b(k, bucket)


# k as one mesh, a surface a bucket.
static func _mesh(k: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var names: Array = k.keys()
	names.sort()
	for b: String in names:
		var bag: SW.Bag = k[b]
		if bag.v.is_empty():
			continue
		var arr := bag.mesh().surface_get_arrays(0)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(b))
		mesh.surface_set_name(mesh.get_surface_count() - 1, b)
	return mesh


# Under root: `keep` (stairs, chimney, frames) is seen from as far as the walls and floors are; `fine` is furniture, all of it
# indoors, and fades past 60 m as the rest of the inside does (perf.gd).
static func _put(root: Node3D, keep: ArrayMesh, fine: ArrayMesh) -> void:
	var hold := Node3D.new()
	hold.name = "Finish"
	root.add_child(hold)
	for m: ArrayMesh in [keep, fine]:
		if m == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "FinishShell" if m == keep else "FinishInside"
		mi.mesh = m
		mi.set_meta("no_collide", true)
		hold.add_child(mi)
		if m == fine and Perf.enabled:
			mi.set_meta("inside", true)
			Perf._fade(mi, Perf.INSIDE_END)
			if Graphics.quality <= 0:
				Perf._shadow(mi, false)


# ---------------------------------------------------------------- shapes

static func _c(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, a)


# A board or a timber: `long` along xf's x (its grain), `wide` along y, `thick` along z, its middle at xf's origin. Its arrises
# are rounded to about "r", worn unevenly ("rough") and nicked here and there ("bites"); "cut" pieces along it; "seg" steps
# round an arris; "ends" 0 none, 1 the start, 2 the far one, 3 both; "bow" how far it wanders from straight; "wear" how much
# paler its faces' rims are; "fade" how wide those rims are (0: none, two rows fewer a side); "shade": place -> how light.
static func _board(k: Dictionary, bucket: String, xf: Transform3D, long: float, wide: float, thick: float, col: Color, seed: float, o := {}) -> void:
	var b := _b(k, bucket)
	var r0 := minf(float(o.get("r", 0.006)), minf(wide, thick) * 0.47)
	var rough: float = o.get("rough", 0.5)
	var bites: float = o.get("bites", 0.08)
	var cut: int = o.get("cut", maxi(1, roundi(long / 0.35)))
	var seg: int = o.get("seg", 2)
	var ends: int = o.get("ends", 3)
	var bow: float = o.get("bow", 0.0)
	var fade: float = o.get("fade", 0.016)
	var rim: float = o.get("rim", 0.35)   # (alpha where the rounding meets the face)
	var sawn: float = SAWN.get(bucket, 0.0)
	var shade: Callable = o.get("shade", Callable())
	var u0 := 3.0 + seed * 11.0
	var half := long * 0.5
	var rows := []   # [x, how far drawn in, how far the normal leans along x, alpha of everything (-1: as it comes)]
	var re := r0 * 0.8
	for i in cut + 1:
		rows.append([lerpf(-half, half, float(i) / cut), 0.0, 0.0, false])
	if ends & 1:
		rows[0][0] = -half + re
		rows.push_front([-half, re, -0.7, true])
	if ends & 2:
		rows[rows.size() - 1][0] = half - re
		rows.append([half, re, 0.7, true])
	var g := []
	for i in rows.size():
		var x: float = rows[i][0]
		var inn: float = rows[i][1]
		var lean: float = rows[i][2]
		var off := Vector2(_wave(x * 2.3 + 9.0, seed) - 0.5, _wave(x * 2.3 + 40.0, seed + 0.3) - 0.5) * 2.0 * bow
		var ring := []
		var v := 0.0
		for q in 4:
			var sg := Vector2(1.0 if q == 0 or q == 3 else -1.0, 1.0 if q < 2 else -1.0)
			var r := r0 * (1.0 + rough * (_h(i * 4 + q, seed) * 2.0 - 1.0))
			if _h(i * 4 + q, seed + 0.61) < bites:
				r *= 2.3
			r = clampf(r, r0 * 0.3, minf(wide, thick) * 0.48)
			var c := Vector2(sg.x * (wide * 0.5 - r), sg.y * (thick * 0.5 - r))
			var a0 := PI * 0.5 * q
			var pts := []
			for j in seg + 1:
				var a := a0 + PI * 0.5 * j / seg
				var al := 0.0 if (j > 0 and j < seg) else rim
				if seg == 1:
					al = 0.12
				pts.append([c + Vector2(cos(a), sin(a)) * r, Vector2(cos(a), sin(a)), al])
			if fade > 0.0:
				# (a row a little way in on each face, where the rubbing ends)
				var d0 := Vector2(cos(a0), sin(a0))
				var d1 := Vector2(cos(a0 + PI * 0.5), sin(a0 + PI * 0.5))
				var f0 := minf(fade, (absf(c.dot(d1))) * 0.6)
				var f1 := minf(fade, (absf(c.dot(d0))) * 0.6)
				pts.push_front([(pts[0][0] as Vector2) - d1 * f0, d0, 1.0])
				pts.append([(pts[pts.size() - 1][0] as Vector2) - d0 * f1, d1, 1.0])
			for e: Array in pts:
				var p: Vector2 = e[0]
				if inn > 0.0:
					p -= Vector2(minf(absf(p.x), inn) * signf(p.x), minf(absf(p.y), inn) * signf(p.y)) * 0.999
				p += off
				var n2: Vector2 = e[1]
				var nn := Vector3(lean, n2.x * sqrt(1.0 - lean * lean), n2.y * sqrt(1.0 - lean * lean))
				if ring.size() > 0:
					v += (Vector2(ring[ring.size() - 1][0].y, ring[ring.size() - 1][0].z)).distance_to(p)
				ring.append([Vector3(x, p.x, p.y), nn, _c(col, 0.0 if rows[i][3] else float(e[2])), Vector2(u0 + x + half, v)])
		var first: Array = (ring[0] as Array).duplicate()
		first[3] = Vector2(u0 + x + half, v + Vector2(ring[ring.size() - 1][0].y, ring[ring.size() - 1][0].z).distance_to(Vector2(first[0].y, first[0].z)))
		ring.append(first)
		g.append(ring)
	if shade.is_valid():
		for ring: Array in g:
			for q: Array in ring:
				var f: float = shade.call(xf * (q[0] as Vector3))
				q[2] = Color(q[2].r * f, q[2].g * f, q[2].b * f, q[2].a)
	# (one v a line, whatever a nick did to the way round: the grain runs straight)
	for i in g.size():
		for j in g[i].size():
			g[i][j][3] = Vector2(g[i][j][3].x, g[g.size() / 2][j][3].y)
	for i in g.size() - 1:
		for j in g[i].size() - 1:
			b.quad(xf, g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], seed)
	for e in 2:
		if ends & (1 << e) == 0:
			continue
		var ring: Array = g[0] if e == 0 else g[g.size() - 1]
		var out := Vector3.LEFT if e == 0 else Vector3.RIGHT
		var end := func(p: Vector3) -> Array:
			return [p, out, _c(col, 0.8), Vector2(sawn + (p.y if sawn != 0.0 else u0 + p.y), p.z)]
		var mid: Array = end.call(Vector3(ring[0][0].x, 0.0, 0.0))
		for j in ring.size() - 1:
			b.tri(xf, mid, end.call(ring[j][0]), end.call(ring[j + 1][0]), seed)


# A board between two points, `up` the way its width stands.
static func _beam(k: Dictionary, bucket: String, a: Vector3, c: Vector3, up: Vector3, wide: float, thick: float, col: Color, seed: float, o := {}) -> void:
	var x := (c - a).normalized()
	var y := (up - x * up.dot(x)).normalized()
	_board(k, bucket, Transform3D(Basis(x, y, x.cross(y)), (a + c) * 0.5), a.distance_to(c), wide, thick, col, seed, o)


# A board filling the box between two corners, its grain along the longest side (or `grain`: 0 x, 1 y, 2 z).
static func _box(k: Dictionary, bucket: String, p0: Vector3, p1: Vector3, col: Color, seed: float, o := {}, grain := -1) -> void:
	var a := p0.min(p1)
	var s := (p1 - p0).abs()
	var g := grain
	if g < 0:
		g = 0 if s.x >= s.y and s.x >= s.z else (1 if s.y >= s.z else 2)
	var bas: Basis = [Basis(), Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT), Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP)][g]
	_board(k, bucket, Transform3D(bas, a + s * 0.5), s[g], [s.y, s.z, s.x][g], [s.z, s.x, s.y][g], col, seed, o)


# A moulding run from a to c: its section prof ([[out, up, alpha?], ...]) drawn along, gentle turns rounded over, sharp ones
# crisp. "closed": the section is a loop, and its ends are shut ("ends": false: left open). "m0", "m1": that end is cut on the
# slant to meet a run round the corner (what lies further back than this many metres is cut straight). "cap": which ends of an
# open section are shut, "corner": the places behind it that make it whole. "shade": place -> how light. UVs in metres (u
# along, v round it).
static func _mould(k: Dictionary, bucket: String, a: Vector3, c: Vector3, out: Vector3, up: Vector3, prof: Array, col: Color, seed: float, o := {}) -> void:
	var b := _b(k, bucket)
	var closed: bool = o.get("closed", false)
	var cuts: int = o.get("cut", 1)
	var shade: Callable = o.get("shade", Callable())
	var x := (c - a).normalized()
	var m := prof.size()
	var pts := []
	for p: Array in prof:
		pts.append(Vector2(p[0], p[1]))
	var turn := 0.0
	for i in m:
		turn += (pts[i] as Vector2).cross(pts[(i + 1) % m])
	var sg := signf(turn) if absf(turn) > 1e-9 else 1.0
	if o.has("side"):
		sg = o["side"]
	var ways := []
	for i in (m if closed else m - 1):
		var t: Vector2 = ((pts[(i + 1) % m] as Vector2) - pts[i]).normalized()
		ways.append(Vector2(t.y, -t.x) * sg)
	var line := []   # [place, normal, alpha, v]
	var run := 0.0
	for i in (m + 1 if closed else m):
		var j := i % m
		if i > 0:
			run += (pts[j] as Vector2).distance_to(pts[i - 1])
		var al: float = prof[j][2] if prof[j].size() > 2 else 1.0
		var n0: Vector2 = ways[(i - 1 + ways.size()) % ways.size()] if (closed or i > 0) else ways[0]
		var n1: Vector2 = ways[i % ways.size()] if (closed or i < m - 1) else ways[ways.size() - 1]
		if n0.dot(n1) > 0.55:
			line.append([pts[j], (n0 + n1).normalized(), al, run])
		else:
			line.append([pts[j], n0, al, run])
			line.append([pts[j], n1, al, run])
	var g := []
	for i in cuts + 1:
		var p := a.lerp(c, float(i) / cuts)
		var row := []
		for e: Array in line:
			var w: Vector3 = p + out * e[0].x + up * e[0].y
			if i == 0 and o.has("m0"):
				w -= x * maxf(e[0].x, o["m0"])
			if i == cuts and o.has("m1"):
				w += x * maxf(e[0].x, o["m1"])
			var f: float = shade.call(w) if shade.is_valid() else 1.0
			row.append([w, (out * e[1].x + up * e[1].y).normalized(), Color(col.r * f, col.g * f, col.b * f, e[2]), Vector2(seed * 9.0 + 2.0 + (w - a).dot(x), e[3])])
		g.append(row)
	for i in cuts:
		for j in line.size() - 1:
			b.quad(Transform3D(), g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], seed)
	var shut: Array = o.get("cap", [0, 1] if closed and o.get("ends", true) else [])
	if not shut.is_empty():
		pts.append_array(o.get("corner", []))
		var tri := Geometry2D.triangulate_polygon(PackedVector2Array(pts))
		for e: int in shut:
			var p := a if e == 0 else c
			var n := -x if e == 0 else x
			for i in range(0, tri.size(), 3):
				var q := []
				for j in 3:
					var z: Vector2 = pts[tri[i + j]]
					q.append([p + out * z.x + up * z.y, n, _c(col, 0.7), Vector2(seed * 9.0 + z.x, z.y)])
				b.tri(Transform3D(), q[0], q[1], q[2], seed)


# A flat face through four corners, UVs in metres along and across `grain`.
static func _flat(k: Dictionary, bucket: String, q: Array, n: Vector3, col: Color, seed: float, grain := Vector3.RIGHT, al := 1.0, uv = null) -> void:
	var g := (grain - n * grain.dot(n)).normalized()
	var h := n.cross(g)
	var c := []
	for p: Vector3 in q:
		c.append([p, n, _c(col, al), Vector2(p.dot(g) + 5.0, p.dot(h) + 5.0) if uv == null else uv])
	_b(k, bucket).tri(Transform3D(), c[0], c[1], c[2], seed)
	if c.size() > 3:
		_b(k, bucket).tri(Transform3D(), c[0], c[2], c[3], seed)


# Turned work along y at `at`: prof [[radius, height, alpha?], ...] bottom to top, a smooth curve but where a radius changes
# at one height. n round. UVs as mode 80 wants them turned (u once round, v 100 + metres up) with "wood", else metres.
static func _lathe(k: Dictionary, bucket: String, xf: Transform3D, prof: Array, n: int, col: Color, seed: float, o := {}) -> void:
	var b := _b(k, bucket)
	var m := prof.size()
	var wood: bool = o.get("wood", false)
	var dirt: float = o.get("dirt", 0.0)
	var plain: bool = o.get("plain", false)   # (UV.x is dirt)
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
		if n0.dot(n1) > 0.35:
			line.append([p, (n0 + n1).normalized(), al, run])
		else:
			line.append([p, n0, al, run])
			line.append([p, n1, al, run])
	for j in n:
		var q := []
		for jj: int in [j, j + 1]:
			var a := TAU * (jj % n) / n
			var d := Vector3(cos(a), 0, sin(a))
			var col2 := []
			for e: Array in line:
				var uv := Vector2(float(jj) / n, 100.0 + e[3]) if wood else (Vector2(dirt, 0.0) if plain else Vector2(float(jj) / n * 0.2, e[3]))
				col2.append([d * e[0].x + Vector3.UP * e[0].y, d * e[1].x + Vector3.UP * e[1].y, _c(col, e[2]), uv])
			q.append(col2)
		for i in line.size() - 1:
			b.quad(xf, q[0][i], q[0][i + 1], q[1][i + 1], q[1][i], seed)


static func _at(p: Vector3, bas := Basis()) -> Transform3D:
	return Transform3D(bas, p)


# ---------------------------------------------------------------- stones and bricks

# A stone or a brick between two corners (the thing's own space): its edges rounded to about r, no two alike, its faces
# uneven by "amp" and leaning a little. "faces": which are drawn, bits 1 -x, 2 +x, 4 -y, 8 +y, 16 -z, 32 +z. "sub" how far
# apart the lines on a face are. "shade": place -> Vector2(how sooty, how deep in a joint). "move": place -> place, last of all.
static func _stone(k: Dictionary, bucket: String, lo: Vector3, hi: Vector3, r: float, col: Color, seed: float, o := {}) -> void:
	var b := _b(k, bucket)
	var h := (hi - lo) * 0.5
	var mid := (hi + lo) * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.8)
	var amp: float = o.get("amp", 0.003)
	var faces: int = o.get("faces", 63)
	var sub: float = o.get("sub", 0.11)
	var rough: float = o.get("rough", 0.5)
	var lean: float = o.get("lean", 0.03)
	var shade: Callable = o.get("shade", Callable())
	var move: Callable = o.get("move", Callable())
	var turn: Basis = o.get("turn", Basis())
	var k1 := Vector3(17.0 + 9.0 * _h(1, seed), 9.0 + 14.0 * _h(2, seed), 13.0 + 8.0 * _h(3, seed))
	var k2 := Vector3(-21.0 + 9.0 * _h(4, seed), 27.0 - 9.0 * _h(5, seed), 23.0 * (_h(6, seed) - 0.5))
	var k3 := Vector3(41.0 * (_h(7, seed) - 0.5), 38.0 * (_h(8, seed) - 0.5), 47.0)
	var ph := Vector3(_h(9, seed), _h(10, seed), _h(11, seed)) * TAU
	var tl := Vector3(_h(12, seed) - 0.5, _h(13, seed) - 0.5, _h(14, seed) - 0.5) * 2.0 * lean
	for f in 6:
		if faces & (1 << f) == 0:
			continue
		var ax := f / 2
		var sg := 1.0 if f % 2 == 1 else -1.0
		var ua := (ax + 1) % 3
		var va := (ax + 2) % 3
		var lines := []
		for a: int in [ua, va]:
			var l := [-h[a], -(h[a] - r)]
			var n := roundi((h[a] - r) * 2.0 / sub)
			for i in range(1, n):
				l.append(lerpf(-(h[a] - r), h[a] - r, float(i) / n))
			l.append_array([h[a] - r, h[a]])
			lines.append(l)
		var g := []
		for x: float in lines[0]:
			var row := []
			for y: float in lines[1]:
				var q := Vector3.ZERO
				q[ax] = sg * h[ax]
				q[ua] = x
				q[va] = y
				var rr := r * clampf(1.0 + rough * (2.0 * _wave((q.x + q.y * 1.7 + q.z * 2.3) * 13.0, seed + 0.2) - 1.0), 0.35, 1.9)
				var inn := Vector3(clampf(q.x, rr - h.x, h.x - rr), clampf(q.y, rr - h.y, h.y - rr), clampf(q.z, rr - h.z, h.z - rr))
				var n := (q - inn).normalized()
				var p := inn + n * rr
				var s1 := p.dot(k1) + ph.x
				var s2 := p.dot(k2) + ph.y
				var s3 := p.dot(k3) + ph.z
				var d := amp * (0.5 * sin(s1) + 0.3 * sin(s2) + 0.2 * sin(s3) - 0.35)
				var gr := (k1 * 0.5 * cos(s1) + k2 * 0.3 * cos(s2) + k3 * 0.2 * cos(s3)) * amp
				var nn := (n - (gr - n * gr.dot(n))).normalized()
				p += n * d
				p += Vector3(tl.x * p.y, tl.y * p.z, tl.z * p.x)
				var flat := absf(n[ax]) > 0.999
				p = mid + turn * p
				nn = turn * nn
				if move.is_valid():
					var to: Vector3 = move.call(p)
					var j := Basis(((move.call(p + Vector3(0.001, 0, 0)) as Vector3) - to) * 1000.0, ((move.call(p + Vector3(0, 0.001, 0)) as Vector3) - to) * 1000.0,
							((move.call(p + Vector3(0, 0, 0.001)) as Vector3) - to) * 1000.0)
					if absf(j.determinant()) > 0.0001:
						nn = (j.inverse().transposed() * nn).normalized()
					p = to
				var sh: Vector2 = shade.call(p) if shade.is_valid() else Vector2.ZERO
				row.append([p, nn, _c(col, 1.0 if flat and absf(x) < h[ua] - r * 1.01 and absf(y) < h[va] - r * 1.01 else (0.55 if flat else 0.0)), sh])
			g.append(row)
		for i in g.size() - 1:
			for j in g[i].size() - 1:
				b.quad(Transform3D(), g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], seed)


# Rows of places joined up (each row closed into a ring), the normals smoothed over them; the last row closes on `tip`.
# rows: [[place, ...], alpha]; side: which way the normals face where the rows are flat to it.
static func _skin(k: Dictionary, bucket: String, rows: Array, tip: Vector3, side: Vector3, col: Color, seed: float, shade: Callable) -> void:
	var b := _b(k, bucket)
	var m: int = rows[0][0].size()
	var ns := []
	for r in rows.size():
		var l := []
		l.resize(m)
		l.fill(Vector3.ZERO)
		ns.append(l)
	var tn := Vector3.ZERO
	for r in rows.size():
		for i in m:
			var j := (i + 1) % m
			var a: Vector3 = rows[r][0][i]
			var c: Vector3 = rows[r][0][j]
			if r < rows.size() - 1:
				var d: Vector3 = rows[r + 1][0][j]
				var e: Vector3 = rows[r + 1][0][i]
				var n := (d - a).cross(e - c)
				ns[r][i] += n
				ns[r][j] += n
				ns[r + 1][i] += n
				ns[r + 1][j] += n
			else:
				var n := (c - a).cross(tip - a)
				ns[r][i] += n
				ns[r][j] += n
				tn += n
	var sg := 1.0 if tn.dot(side) > 0.0 else -1.0
	var g := []
	for r in rows.size():
		var line := []
		for i in m:
			var p: Vector3 = rows[r][0][i]
			line.append([p, (ns[r][i] as Vector3).normalized() * sg, _c(col, rows[r][1]), shade.call(p)])
		g.append(line)
	for r in rows.size() - 1:
		for i in m:
			var j := (i + 1) % m
			b.quad(Transform3D(), g[r][i], g[r + 1][i], g[r + 1][j], g[r][j], seed)
	var t := [tip, tn.normalized() * sg, _c(col, 1.0), shade.call(tip)]
	for i in m:
		b.tri(Transform3D(), g[g.size() - 1][i], g[g.size() - 1][(i + 1) % m], t, seed)


# A field stone laid in a wall: poly its outline on the wall (fr: x along, y up, z out; the wall's old face at z 0), its face
# standing `out` proud, its edges rounded over rd, its back `sink` behind.
static func _fieldstone(k: Dictionary, bucket: String, fr: Transform3D, poly: PackedVector2Array, out: float, rd: float, sink: float, col: Color, seed: float, shade: Callable, few := false) -> void:
	var c := Vector2.ZERO
	var m := poly.size()
	for p: Vector2 in poly:
		c += p / m
	var ring := PackedVector2Array()
	for i in m:   # (its corners knocked round, a dent in a long side)
		var p := poly[i]
		var a := poly[(i + m - 1) % m]
		var e := poly[(i + 1) % m]
		var da := minf(rd * 1.5, p.distance_to(a) * 0.4)
		var de := minf(rd * 1.5, p.distance_to(e) * 0.4)
		var p0 := p.move_toward(a, da)
		var p2 := p.move_toward(e, de)
		ring.append(p0)
		if not few:
			ring.append(p0.lerp(p2, 0.5).lerp(p, 0.42))
		ring.append(p2)
		var next := e.move_toward(p, minf(rd * 1.5, p.distance_to(e) * 0.4))
		if p2.distance_to(next) > 0.075 and not few:
			var q := p2.lerp(next, 0.35 + 0.3 * _h(i, seed + 0.5))
			ring.append(q + (c - q).normalized() * 0.006 * (_h(i, seed + 0.7) - 0.25))
	var tilt := Vector2(_h(1, seed) - 0.5, _h(2, seed) - 0.5) * 0.05
	var lump := func(p: Vector2) -> float:
		return (p - c).dot(tilt) + 0.0042 * (sin(p.x * 37.0 + seed * 40.0) * cos(p.y * 43.0 + seed * 23.0)) + 0.0022 * sin(p.x * 91.0 + p.y * 67.0 + seed * 71.0)
	var rows := []
	var spec := [[0.0, -sink, 1.0], [0.0, -rd * 0.75, 0.6], [0.3, -rd * 0.22, 0.0], [0.95, 0.0, 0.7]]
	if few:
		spec = [[0.0, -sink, 1.0], [0.0, -rd * 0.7, 0.4], [0.7, 0.0, 0.35]]
	for s: Array in spec:
		var l := []
		for p: Vector2 in ring:
			var q := p.move_toward(c, minf(rd * float(s[0]), p.distance_to(c) * 0.45))
			l.append(fr * Vector3(q.x, q.y, out + float(s[1]) + (lump.call(q) if float(s[1]) > -rd * 0.5 else 0.0)))
		rows.append([l, s[2]])
	if not few:
		var l := []
		for p: Vector2 in ring:
			var q := p.lerp(c, 0.55)
			l.append(fr * Vector3(q.x, q.y, out + lump.call(q) + 0.002))
		rows.append([l, 1.0])
	_skin(k, bucket, rows, fr * Vector3(c.x, c.y, out + lump.call(c) + 0.002), fr.basis.z, col, seed, shade)


# A convex outline cut by a line: what lies on the side n points away from (n . p <= d) stays.
static func _cut(poly: PackedVector2Array, n: Vector2, d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var da := a.dot(n) - d
		var db := b.dot(n) - d
		if da <= 0.0:
			out.append(a)
		if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
			out.append(a.lerp(b, da / (da - db)))
	return out


static func _area(poly: PackedVector2Array) -> float:
	var s := 0.0
	for i in poly.size():
		s += poly[i].cross(poly[(i + 1) % poly.size()])
	return s * 0.5


# Outlines of stones filling `rect`, laid in rough courses `high` apart, each about `wide`; none runs into `keep` (convex
# outlines, counterclockwise); gap: the joint.
static func _rubble(rect: Rect2, wide: float, high: float, gap: float, seed: float, keep := []) -> Array:
	var sites := []
	var rows := maxi(1, roundi(rect.size.y / high))
	var id := 0.0
	for r in range(-1, rows + 1):
		var x := rect.position.x - wide * (0.3 + 0.6 * _h(r, seed + 0.4))
		while x < rect.end.x + wide * 0.8:
			id += 1.0
			var w := wide * lerpf(0.6, 1.45, _h(id, seed))
			sites.append(Vector2(x + w * 0.5, rect.position.y + (r + 0.5 + 0.5 * (_h(id, seed + 0.1) - 0.5)) * rect.size.y / rows))
			x += w
	var out := []
	for i in sites.size():
		var s: Vector2 = sites[i]
		if not rect.grow(high * 0.4).has_point(s):
			continue
		var p := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
		for j in sites.size():
			if j == i or s.distance_squared_to(sites[j]) > wide * wide * 6.0:
				continue
			var n := ((sites[j] as Vector2) - s).normalized()
			p = _cut(p, n, n.dot((s + sites[j]) * 0.5) - gap * 0.5 * (0.6 + 0.8 * _h(i + j, seed + 0.6)))
			if p.size() < 3:
				break
		for q: PackedVector2Array in keep:
			if p.size() < 3 or Geometry2D.intersect_polygons(p, q).is_empty():
				continue
			var best := PackedVector2Array()
			for e in q.size():
				var t := (q[(e + 1) % q.size()] - q[e]).normalized()
				var n := Vector2(-t.y, t.x)   # (into the kept one)
				var c := _cut(p, n, n.dot(q[e]) - gap * 0.7)
				if c.size() > 2 and (best.is_empty() or _area(c) > _area(best)):
					best = c
			p = best
		if p.size() < 3 or _area(p) < wide * high * 0.12:
			continue
		# (corners closer than a stone's edge is round are one corner)
		var tidy := PackedVector2Array()
		for c: Vector2 in p:
			if tidy.is_empty() or (tidy[tidy.size() - 1].distance_to(c) > 0.018 and tidy[0].distance_to(c) > 0.018):
				tidy.append(c)
		if tidy.size() > 2:
			out.append(tidy)
	return out


# A sheet of mortar over a rectangle: a its corner, eu and ev its sides, a point every `step`, each in or out a little.
static func _bed(k: Dictionary, bucket: String, a: Vector3, eu: Vector3, ev: Vector3, step: float, col: Color, shade: Callable, wob := 0.002) -> void:
	var b := _b(k, bucket)
	var n := eu.cross(ev).normalized()
	var nu := maxi(1, ceili(eu.length() / step))
	var nv := maxi(1, ceili(ev.length() / step))
	var g := []
	for i in nu + 1:
		var row := []
		for j in nv + 1:
			var p := a + eu * float(i) / nu + ev * float(j) / nv
			var s := Vector2(p.dot(Vector3(31.0, 17.0, 23.0)), p.dot(Vector3(-19.0, 29.0, 13.0)))
			p += n * wob * sin(s.x) * cos(s.y)
			row.append([p, n, _c(col, 1.0), shade.call(p)])
		g.append(row)
	b.grain = 1.0
	for i in nu:
		for j in nv:
			b.quad(Transform3D(), g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1], 0.37)
	b.grain = 0.0


static func _tone(i: float, seed: float, all: Array) -> Color:
	var c := Color(all[int(_h(i, seed) * all.size()) % all.size()])
	return c.lightened(0.1 * _h(i, seed + 0.2)) if _h(i, seed + 0.3) > 0.5 else c.darkened(0.14 * _h(i, seed + 0.2))


# ---------------------------------------------------------------- 152: the cottage's chimney

const LIME := Color("#cfc4ab")   # (old lime mortar)
const FIELDSTONES := ["#a39a8c", "#a89b86", "#93948f", "#978a79", "#b0a691", "#9a9489", "#87837d", "#a1917a"]
const SMOKED := Color("#4d3421")


# The chimney breast in the back right corner: squared stones up its corner, field stones between, a flat arch over the
# mantel beam, the beam on two corbels, a stone hearth, soot where the fire has been.
static func _chimney(k: Dictionary, wood: Color, at: Dictionary) -> void:
	var F := 0.15
	var x0: float = at["breast"][0]
	var x1: float = at["breast"][1]
	var zb: float = at["breast"][2]
	var zf: float = at["breast"][3]
	var sx0: float = at["stack"][0]
	var sx1: float = at["stack"][1]
	var szf: float = at["stack"][3]
	var ox0 := 2.3   # the opening
	var ox1 := 2.95
	var oy := 1.05
	var oz := -2.42
	var top := 2.4
	var bed := 0.013   # how far the mortar lies back
	var under := func(z: float) -> float:   # the thatch's underside
		return float(at["under"]) + z * float(at["pitch"])
	# soot: black in the opening, licking up the front from it; deep: how far behind the faces a place is
	var shade := func(p: Vector3) -> Vector2:
		var soot := 0.0
		if p.y < oy + 0.02 and p.x > ox0 - 0.03 and p.x < ox1 + 0.03 and p.z < zf - 0.004:
			soot = 0.62 + 0.38 * smoothstep(zf, zf - 0.2, p.z) - 0.25 * smoothstep(0.55, 0.0, p.y - F) * smoothstep(zf - 0.3, zf, p.z)
		elif p.y < oy + 0.3 and p.z < zf + 0.06:
			soot = 0.6 * smoothstep(0.13, 0.0, maxf(ox0 - p.x, p.x - ox1)) * smoothstep(0.35, 0.95, p.y)
		if p.y > 1.2 and p.z > szf + 0.05:
			var w := (p.x - 2.62) / (0.2 + (p.y - 1.2) * 0.22)
			soot = maxf(soot, 0.62 * exp(-w * w) * smoothstep(2.35, 1.25, p.y))
		if p.y < F + 0.06 and p.z > zf:
			soot = 0.5 * exp(-pow((p.x - 2.62) / 0.33, 2.0)) * smoothstep(0.4, 0.0, p.z - zf)
		var deep := 1.0
		if p.y > top - 0.06:
			deep = minf(szf - p.z, minf(p.x - sx0, sx1 - p.x))
		elif p.y < oy and p.x > ox0 - 0.05 and p.x < ox1 + 0.05 and p.z < zf - 0.02:
			deep = maxf(minf(ox0 - p.x, 0.05), maxf(minf(p.x - ox1, 0.05), minf(oz - p.z, 0.05)))
		else:
			deep = minf(zf - p.z, p.x - x0)
		return Vector2(clampf(soot, 0.0, 1.0), smoothstep(0.003, bed + 0.004, deep) * 0.9)
	var S := "n_rubble"
	# squared stones up the free corner, long and short by turns, each turning it; those of the jamb are the whole jamb
	var kf := []   # (what they take up on the front, on the side)
	var ks := []
	var kc := []
	var kd := []
	var box := func(l: Array, a0: float, a1: float, y0: float, y1: float) -> void:
		l.append(PackedVector2Array([Vector2(a0, y0), Vector2(a1, y0), Vector2(a1, y1), Vector2(a0, y1)]))
	var y := F
	var i := 0
	var g := 0.011
	var foot := 1.262
	var hs := [0.205, 0.165, 0.19, 0.155, 0.185, 0.2, 0.17, 0.21, 0.16, 0.185, 0.2, 0.165, 0.16]
	while y < top - 0.05:
		var y1 := y + float(hs[i % hs.size()])
		if absf(y1 - oy) < 0.12:
			y1 = oy
		if y1 > top - 0.12:
			y1 = top - 0.048
		var long := i % 2 == 0
		var wx := (0.38 if long else 0.215) + 0.05 * _h(i, 0.2)
		var wz := (0.2 if long else 0.36) + 0.05 * _h(i, 0.4)
		if y1 > foot - 0.02 and y < foot + 0.25:   # (short beside the arch)
			wx = 0.17 + 0.02 * _h(i, 0.2)
			wz = 0.38
		if y < oy - 0.01:
			wx = ox0 - x0
			wz = (0.3 if long else 0.44) if long or y < 0.8 else 0.42
		var col := _tone(i, 0.13, FIELDSTONES).lightened(0.06)
		_stone(k, S, Vector3(x0 - 0.002, y + g * 0.5, zf - wz), Vector3(x0 + wx, y1 - g * 0.5, zf + 0.004), 0.017, col, _h(i, 0.7),
				{"amp": 0.007, "faces": 1 | 4 | 8 | 32 | (2 if y < oy - 0.01 else 0), "sub": 0.1, "rough": 0.75, "shade": shade, "lean": 0.02})
		box.call(kf, x0 - 0.1, x0 + wx, y, y1)
		box.call(ks, zf - wz, zf + 0.1, y, y1)
		if y < oy - 0.01:   # the other jamb, against the wall
			box.call(kc, -zf - 0.1, -zf + wz, y, y1)
			var c2 := _tone(i, 0.53, FIELDSTONES).lightened(0.04)
			var dz := 0.24 if long else 0.4
			box.call(kd, zf - dz, zf + 0.1, y, y1)
			_stone(k, S, Vector3(ox1, y + g * 0.5, zf - dz), Vector3(x1, y1 - g * 0.5, zf + 0.004), 0.017, c2, _h(i, 0.9),
					{"amp": 0.007, "faces": 1 | 4 | 8 | 32, "sub": 0.1, "rough": 0.75, "shade": shade, "lean": 0.02})
		y = y1
		i += 1
	# the flat arch over the beam: seven stones leaning to one middle, the key a little longer
	var mid := 2.625
	var hub := Vector2(mid, 0.35)
	var rim := []
	for j in 8:
		var a := (j - 3.5) / 3.5 * 0.31
		var dir := (Vector2(mid + a, foot) - hub).normalized()
		rim.append([Vector2(mid + a, foot), dir])
	for j in 7:
		var up := 0.215 + 0.02 * (_h(j, 0.31) - 0.5) + (0.03 if j == 3 else 0.0)
		var p0: Vector2 = rim[j][0]
		var p1: Vector2 = rim[j + 1][0]
		var gp := Vector2(0.0045, 0)
		var q := PackedVector2Array([p0 + gp, p1 - gp, p1 - gp + (rim[j + 1][1] as Vector2) * up, p0 + gp + (rim[j][1] as Vector2) * up])
		_fieldstone(k, S, Transform3D(Basis(), Vector3(0, 0, zf)), q, 0.012 if j == 3 else 0.005, 0.014, 0.03, _tone(j, 0.77, FIELDSTONES).lightened(0.05), _h(j, 0.21), shade)
	var arch := PackedVector2Array([rim[0][0], rim[7][0], (rim[7][0] as Vector2) + (rim[7][1] as Vector2) * 0.225, Vector2(mid + 0.06, foot + 0.255), Vector2(mid - 0.06, foot + 0.255), (rim[0][0] as Vector2) + (rim[0][1] as Vector2) * 0.225])
	# field stones: the front over the beam, the side
	var lay := func(fr: Transform3D, rect: Rect2, wide: float, high: float, seed: float, keep: Array, few: bool, limit := Callable()) -> void:
		var n := 0
		for p: PackedVector2Array in _rubble(rect, wide, high, 0.008, seed, keep):
			n += 1
			var top_y := -1e9
			var bot := 1e9
			var a0 := 1e9
			var a1 := -1e9
			for e: Vector2 in p:
				top_y = maxf(top_y, e.y)
				bot = minf(bot, e.y)
				a0 = minf(a0, e.x)
				a1 = maxf(a1, e.x)
			if limit.is_valid() and not limit.call(a0, a1, bot, top_y):
				continue
			var sd := _h(n, seed + 0.9)
			_fieldstone(k, S, fr, p, 0.002 + 0.009 * _h(n, seed + 0.8), 0.013 + 0.008 * _h(n, seed + 0.6), 0.03, _tone(n, seed + 0.05, FIELDSTONES), sd, shade, few)
	var front := Transform3D(Basis(), Vector3(0, 0, zf))
	var left := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(x0, 0, 0))   # (x along the room's z)
	lay.call(front, Rect2(x0 + 0.12, 1.24, x1 - x0 - 0.12, top - 0.048 - 1.24), 0.26, 0.15, 0.17, kf + [arch], false)
	lay.call(left, Rect2(zb, F, zf - zb - 0.12, top - 0.048 - F), 0.25, 0.15, 0.41, ks, false)
	# the opening's cheeks and back (black, and mostly behind the stove)
	lay.call(Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), Vector3(ox0, 0, 0)), Rect2(-(zf - 0.2), F, zf - 0.2 - oz + 0.02, oy - F), 0.17, 0.14, 0.23, kc, true)
	lay.call(Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(ox1, 0, 0)), Rect2(oz - 0.02, F, zf - 0.15 - oz + 0.02, oy - F), 0.17, 0.14, 0.33, kd, true)
	lay.call(Transform3D(Basis(), Vector3(0, 0, oz)), Rect2(ox0, F, ox1 - ox0, oy - F), 0.17, 0.13, 0.63, [], true)
	# the mortar behind them all
	var d := bed
	_bed(k, S, Vector3(x0 + d, F, zf - d), Vector3(ox0 - x0 - d * 2.0, 0, 0), Vector3(0, oy - F, 0), 0.13, LIME, shade)
	_bed(k, S, Vector3(ox1 + d, F, zf - d), Vector3(x1 - ox1 - d, 0, 0), Vector3(0, oy - F, 0), 0.13, LIME, shade)
	_bed(k, S, Vector3(x0 + d, oy, zf - d), Vector3(x1 - x0 - d, 0, 0), Vector3(0, top - 0.04 - oy, 0), 0.13, LIME, shade)
	_bed(k, S, Vector3(x0 + d, F, zb), Vector3(0, 0, zf - zb - d), Vector3(0, top - 0.04 - F, 0), 0.13, LIME, shade)
	_bed(k, S, Vector3(ox0 - d, F, zf - d), Vector3(0, 0, oz - zf), Vector3(0, oy - F, 0), 0.15, LIME, shade)
	_bed(k, S, Vector3(ox1 + d, F, oz - d), Vector3(0, 0, zf - oz), Vector3(0, oy - F, 0), 0.15, LIME, shade)
	_bed(k, S, Vector3(ox0 - d, F, oz - d), Vector3(ox1 - ox0 + d * 2.0, 0, 0), Vector3(0, oy - F, 0), 0.15, LIME, shade)
	# the shoulder where the breast steps back to the stack: thin slabs, a finger proud
	var slab := func(a: Vector2, c: Vector2, faces: int, sd: float) -> void:
		_stone(k, S, Vector3(a.x, top - 0.047, a.y), Vector3(c.x, top + 0.0015, c.y), 0.011, _tone(sd * 50.0, 0.61, FIELDSTONES).lightened(0.05), sd, {"amp": 0.004, "faces": faces | 4 | 8, "sub": 0.13, "rough": 0.8, "lean": 0.004, "shade": func(p: Vector3) -> Vector2: return Vector2(0.12, 0.25 if p.y > top - 0.01 else 0.0)})
	var cuts := [x0 - 0.018, 2.41, 2.77, x1]
	for j in 3:
		slab.call(Vector2(float(cuts[j]) + (0.003 if j else 0.0), szf - 0.02), Vector2(float(cuts[j + 1]) - 0.003, zf + 0.018), 1 | 2 | 32 | (0 if j == 1 else 16), 0.11 + 0.17 * j)
	slab.call(Vector2(x0 - 0.018, -2.42), Vector2(sx0 + 0.02, szf - 0.026), 1 | 16 | 32, 0.71)
	slab.call(Vector2(x0 - 0.018, zb), Vector2(sx0 + 0.02, -2.426), 1 | 32, 0.83)
	slab.call(Vector2(sx1 - 0.02, zb), Vector2(x1, szf - 0.026), 1 | 32, 0.93)
	# the stack up to the thatch: the same way, with bigger stones
	var kl := []
	var kr := []
	kf = []
	y = top + 0.002
	i = 0
	while y < 4.0:
		var y1 := y + 0.17 + 0.05 * _h(i, 0.15)
		var long := i % 2 == 0
		for e in 2:
			var lg := long if e == 0 else not long
			var wx := (0.27 if lg else 0.17) + 0.03 * _h(i, 0.2 + e)
			var wz := (0.17 if lg else 0.29) + 0.04 * _h(i, 0.4 + e)
			var ax := sx0 - 0.002 if e == 0 else sx1 - wx
			_stone(k, S, Vector3(ax, y + g * 0.5, szf - wz), Vector3(ax + wx + 0.002, y1 - g * 0.5, szf + 0.004), 0.017, _tone(i * 2 + e, 0.93, FIELDSTONES).lightened(0.05), _h(i * 2 + e, 0.27),
					{"amp": 0.007, "faces": 4 | 8 | 32 | (1 if e == 0 else 2), "sub": 0.14, "rough": 0.7, "shade": shade, "lean": 0.02})
			box.call(kf, sx0 - 0.1 if e == 0 else sx1 - wx, sx0 + wx if e == 0 else sx1 + 0.1, y, y1)
			if e == 0:
				box.call(kl, szf - wz, szf + 0.1, y, y1)
			else:
				box.call(kr, -szf - 0.1, -szf + wz, y, y1)
		y = y1
		i += 1
	var ok := func(a0: float, a1: float, bot: float, top_y: float) -> bool:
		return bot < float(under.call(minf(absf(a0), absf(a1)) * -1.0)) + 0.03 and top_y < float(under.call(-maxf(absf(a0), absf(a1)))) + 0.4
	lay.call(Transform3D(Basis(), Vector3(0, 0, szf)), Rect2(sx0 + 0.1, top, sx1 - sx0 - 0.2, 4.05 - top), 0.21, 0.15, 0.57, kf, true)
	lay.call(Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(sx0, 0, 0)), Rect2(zb, top, szf - zb - 0.1, 4.0 - top), 0.21, 0.15, 0.67, kl, true, ok)
	lay.call(Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), Vector3(sx1, 0, 0)), Rect2(-szf + 0.1, top, szf - zb - 0.1, 4.0 - top), 0.21, 0.15, 0.87, kr, true, ok)
	_bed(k, S, Vector3(sx0 + d, top - 0.02, szf - d), Vector3(sx1 - sx0 - d * 2.0, 0, 0), Vector3(0, 1.67, 0), 0.2, LIME, shade)
	for e in 2:   # (their tops slope with the thatch, inside it)
		var x := sx0 + d if e == 0 else sx1 - d
		var bb := _b(k, S)
		bb.grain = 1.0
		var n := Vector3.LEFT if e == 0 else Vector3.RIGHT
		var q := []
		for p: Vector2 in [Vector2(zb, top - 0.02), Vector2(szf - d, top - 0.02), Vector2(szf - d, float(under.call(szf)) + 0.12), Vector2(zb, float(under.call(zb)) + 0.12)]:
			q.append([Vector3(x, p.y, p.x), n, _c(LIME, 1.0), Vector2(0.1, 1.0)])
		bb.quad(Transform3D(), q[0], q[1], q[2], q[3], 0.37)
		bb.grain = 0.0
	# corbels: two long stones built into the jambs, their noses rounded under
	for e: Array in [[2.075, 2.285, 0.35], [2.965, 3.185, 0.61]]:
		var cy0 := 0.885
		var cy1 := oy + 0.001
		var nose := func(p: Vector3) -> Vector3:
			var t := clampf((p.y - cy0) / 0.12, 0.0, 1.0)
			var out := maxf(p.z - zf, 0.0)
			return Vector3(p.x, p.y, p.z - out * (1.0 - sqrt(1.0 - (1.0 - t) * (1.0 - t))) * 0.92)
		_stone(k, S, Vector3(e[0], cy0, zf - 0.03), Vector3(e[1], cy1, zf + 0.112), 0.013, _tone(float(e[2]) * 9.0, 0.41, FIELDSTONES).lightened(0.1), e[2],
				{"amp": 0.003, "faces": 1 | 2 | 4 | 8 | 32, "sub": 0.028, "rough": 0.6, "lean": 0.0, "shade": shade, "move": nose})
	# the beam: an old ship's timber, axed square, smoked dark underneath
	_board(k, "x_oak", _at(Vector3((x0 - 0.05 + x1 - 0.01) * 0.5, 1.16, zf + 0.06)), x1 - x0 + 0.04, 0.219, 0.119, wood.darkened(0.15), 0.43,
			{"r": 0.017, "rough": 0.7, "bites": 0.16, "cut": 11, "bow": 0.0, "fade": 0.022, "ends": 1,
			"shade": func(p: Vector3) -> float: return 1.0 - 0.55 * exp(-pow((p.x - 2.62) / 0.36, 2.0)) * smoothstep(1.27, 1.06, p.y)})
	for e: Array in [[2.17, 0.0], [2.36, 0.01], [2.93, -0.004], [3.09, 0.006]]:   # rose-headed nails to hang things on
		_nail(k, Vector3(e[0], 1.115 + float(e[1]), zf + 0.118), Vector3.BACK, 0.0085, 0.012 + 0.004 * _h(e[0]))
	# the hearth: flags, their front edge worn round; thin ones on the opening's floor
	var hot := func(p: Vector3) -> Vector2:
		var s: Vector2 = shade.call(p)
		return Vector2(s.x if p.z > zf else 0.75, clampf((F + 0.036 - p.y) / 0.02, 0.0, 1.0) if p.z > zf + 0.02 and p.z < zf + 0.54 else 0.0)
	for e: Array in [[2.0, 2.36, -1.95, -1.4], [2.36, 2.83, -1.95, -1.655], [2.36, 2.72, -1.655, -1.4], [2.72, 2.83, -1.655, -1.4], [2.83, 3.245, -1.95, -1.57], [2.83, 3.245, -1.57, -1.4]]:
		var sd := _h(float(e[0]) + float(e[2]), 0.3)
		_stone(k, S, Vector3(float(e[0]) + 0.004, F - 0.005, float(e[2]) + 0.004), Vector3(float(e[1]) - 0.004, F + 0.0405, float(e[3]) - (0.004 if float(e[3]) < -1.41 else 0.0)), 0.012, _tone(sd * 31.0, 0.7, ["#8f877c", "#99907f", "#87837c", "#948876"]), sd,
				{"amp": 0.0035, "faces": 1 | 2 | 8 | 16 | 32, "sub": 0.1, "rough": 0.7, "lean": 0.0, "shade": hot})
	_bed(k, S, Vector3(2.01, F + 0.029, zf), Vector3(0, 0, 0.535), Vector3(1.235, 0, 0), 0.2, LIME.darkened(0.3), hot, 0.0)
	for e: Array in [[2.29, 2.6, 0.2], [2.6, 2.96, 0.5]]:
		_stone(k, S, Vector3(float(e[0]) + 0.003, F - 0.03, oz - 0.01), Vector3(float(e[1]) - 0.003, F + 0.014, zf + 0.001), 0.008, Color("#8f877c"), e[2], {"amp": 0.002, "faces": 8, "sub": 0.16, "lean": 0.0, "shade": hot})
	# an iron plate shuts the flue, the stove's pipe through a collar in it
	var ic := Color(0.12, 0.115, 0.115)
	_box(k, "x_iron", Vector3(ox0 - 0.005, oy - 0.018, oz - 0.005), Vector3(ox1 + 0.005, oy - 0.01, zf - 0.02), ic, 0.3, {"r": 0.002, "ends": 0, "cut": 1, "seg": 1, "fade": 0.0})
	SW._spin(_b(k, "x_iron"), _at(Vector3(2.625, oy - 0.018, -2.2), Basis(Vector3.RIGHT, PI)), [[0.105, 0.0], [0.105, 0.006], [0.082, 0.009], [0.078, 0.034], [0.071, 0.036]], 20, ic.lightened(0.06), {"al": 0.4})


# A nail's or a bolt's head: n round, out along `way`.
static func _nail(k: Dictionary, at: Vector3, way: Vector3, r: float, h: float, col := Color(0.13, 0.12, 0.12), n := 6) -> void:
	SW._press(_b(k, "x_iron"), SW._axis(at, way), SW._circle(r, n), [[0.0, -0.001, 0.2, 0.5, 0.3], [r * 0.15, h * 0.55, 0.45, 0.1, 0.0], [r * 0.7, h, 0.85, 0.1, 0.0]], col)


static var _cottage := {}


# The cast stove standing in the hearth, c the floor under its middle, its front to +z: a plate on bowed legs, a frame round
# every side, a barred arch to see the fire through (_embers), two lids to cook on.
static func _stove(k: Dictionary, c: Vector3) -> void:
	var I := "x_iron"
	var b := _b(k, I)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var out := Vector3(sx, 0, sz) * 0.7071
			var p := c + Vector3(sx * 0.215, 0, sz * 0.165)
			SW._round(b, Transform3D(), [p + Vector3(0, 0.12, 0), p + out * 0.02 + Vector3(0, 0.085, 0), p + out * 0.002 + Vector3(0, 0.04, 0), p + out * 0.018 + Vector3(0, 0.012, 0), p + out * 0.034 + Vector3(0, 0.009, 0)], [0.027, 0.024, 0.0125, 0.0135, 0.007], 7, CAST, {"side": Vector3(-out.z, 0, out.x), "ends": [0, 2]})
	var o := {"r": 0.007, "cut": 1, "fade": 0.0}
	_box(k, I, c + Vector3(-0.272, 0.108, -0.222), c + Vector3(0.272, 0.13, 0.222), CAST, 0.2, o, 0)
	_box(k, I, c + Vector3(-0.247, 0.126, -0.197), c + Vector3(0.247, 0.606, 0.05), CAST, 0.3, {"r": 0.012, "cut": 1, "fade": 0.0}, 1)
	var slab := {"r": 0.002, "cut": 1, "fade": 0.0, "seg": 1, "ends": 0}
	for sx: float in [-1.0, 1.0]:   # (its front half round the fire: sides, floor, roof)
		_box(k, I, c + Vector3(sx * 0.125, 0.126, 0.045), c + Vector3(sx * 0.247, 0.606, 0.197), CAST, 0.33 + sx * 0.1, {"r": 0.012, "cut": 1, "fade": 0.0}, 1)
	_box(k, I, c + Vector3(-0.152, 0.126, 0.045), c + Vector3(0.152, 0.292, 0.196), CAST, 0.35, slab, 0)
	_box(k, I, c + Vector3(-0.152, 0.531, 0.045), c + Vector3(0.152, 0.606, 0.196), CAST, 0.36, slab, 0)
	_box(k, I, c + Vector3(-0.262, 0.602, -0.212), c + Vector3(0.262, 0.622, 0.212), CAST, 0.4, o, 0)
	_box(k, I, c + Vector3(-0.29, 0.62, -0.24), c + Vector3(0.29, 0.652, 0.24), CAST.lightened(0.03), 0.5, {"r": 0.011, "cut": 1, "fade": 0.0, "ends": 3, "seg": 3}, 0)
	for sx: float in [-1.0, 1.0]:   # (lids, each with the notch its lifter goes in)
		var t := _at(c + Vector3(sx * 0.135, 0.652, 0.055))
		SW._press(b, t, SW._circle(0.098, 26), [[0.0, -0.001, 0.0, 0.5, 0.4], [0.002, 0.004, 0.6, 0.0, 0.0], [0.0085, 0.0045, 1.0, 0.2, 0.0], [0.0105, 0.0015, 1.5, 1.0, 0.8], [0.0125, 0.0015, 0.5, 1.0, 0.8], [0.0145, 0.005, 0.6, 0.0, 0.0], [0.05, 0.0055, 1.0, 0.4, 0.0]], CAST.lightened(0.02))
		SW._press(b, t * _at(Vector3(0, 0, 0.052)), SW._soft_rect(0.03, 0.012, 0.0055, 2), [[0.0, 0.005, 0.8, 0.2, 0.0], [0.001, 0.0062, 1.0, 0.3, 0.2], [0.003, 0.0057, 1.0, 1.0, 1.0]], CAST.darkened(0.5))
	# framed sides, a boss in the middle of each
	for e: Array in [[Vector3.LEFT, 0.247, 0.33], [Vector3.RIGHT, 0.247, 0.33]]:
		var w: Vector3 = e[0]
		var f := Transform3D(Basis(w.cross(Vector3.DOWN), w, Vector3.DOWN), c + w * float(e[1]) + Vector3(0, 0.366, 0))
		SW._press(b, f, SW._soft_rect(e[2], 0.41, 0.03, 3), [[0.0, -0.001, 0.0, 0.6, 0.5], [0.0015, 0.006, 0.5, 0.0, 0.0], [0.011, 0.0065, 1.0, 0.2, 0.0], [0.0165, 0.001, 1.5, 1.0, 0.6], [0.024, 0.001, 0.6, 1.0, 0.5], [0.0265, 0.0045, 0.7, 0.0, 0.0], [0.034, 0.0045, 1.0, 0.5, 0.1]], CAST)
		SW._press(b, f, SW._circle(0.058, 16), [[0.0, 0.0035, 0.2, 0.6, 0.4], [0.004, 0.0095, 0.7, 0.0, 0.0], [0.011, 0.0065, 1.5, 0.9, 0.5], [0.02, 0.0065, 0.6, 0.8, 0.3], [0.03, 0.0135, 0.8, 0.0, 0.0], [0.045, 0.0145, 1.0, 0.1, 0.0]], CAST)
	# the fire door
	var face := Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), c + Vector3(0, 0, 0.197))   # (x right, y out, z down)
	var arch := func(w: float, y0: float, y1: float, high: float) -> Array:
		var p := [Vector2(-w, -y0), Vector2(w, -y0)]
		for i in 9:
			var a := PI * i / 8.0
			p.append(Vector2(cos(a) * w, -y1 - sin(a) * high))
		return p
	SW._press(b, face, SW._poly(arch.call(0.155, 0.262, 0.5, 0.075)), [[0.0, -0.002, 0.0, 0.6, 0.5], [0.0015, 0.011, 0.4, 0.0, 0.0], [0.005, 0.0135, 0.9, 0.1, 0.0], [0.0135, 0.0135, 1.1, 0.2, 0.0], [0.017, 0.0095, 1.5, 1.0, 0.7], [0.039, 0.0095, 0.7, 0.8, 0.3], [0.042, 0.014, 0.6, 0.0, 0.0], [0.048, 0.0145, 1.2, 0.1, 0.0], [0.0515, 0.0035, 1.9, 1.0, 0.9]], CAST, {"cap": false})
	for i in 5:
		var x := (i - 2) * 0.0345
		SW._round(b, face, [Vector3(x, 0.008, -0.31), Vector3(x, 0.008, -0.525 - 0.018 * cos(x * 14.0))], 0.0048, 6, CAST)
	_round_bar(b, face, -0.418)
	for y: float in [0.33, 0.475]:   # (hinges)
		SW._press(b, face, SW._poly([Vector2(-0.2, -y + 0.013), Vector2(-0.2, -y - 0.013), Vector2(-0.135, -y - 0.0085), Vector2(-0.118, -y), Vector2(-0.135, -y + 0.0085)]), [[0.0, 0.012, 0.0, 0.4, 0.3], [0.001, 0.0185, 0.5, 0.0, 0.0], [0.003, 0.0195, 1.0, 0.2, 0.0]], CAST.lightened(0.02))
		SW._round(b, face, [Vector3(-0.17, 0.014, -y - 0.022), Vector3(-0.17, 0.014, -y + 0.022)], 0.0098, 8, CAST, {"ends": [2, 2]})
		SW._dome(b, face * _at(Vector3(-0.137, 0.0193, -y)), 0.0045, 0.0032, CAST, 6)
	# its latch, a turned brass grip on it
	SW._round(b, face, [Vector3(0.188, 0.002, -0.41), Vector3(0.188, 0.026, -0.41)], 0.0085, 8, CAST, {"ends": [0, 1]})
	SW._round(b, face, [Vector3(0.196, 0.022, -0.413), Vector3(0.162, 0.0245, -0.406), Vector3(0.134, 0.0205, -0.41)], [0.007, 0.006, 0.0048], 6, CAST, {"ends": [2, 2]})
	SW._spin(_b(k, "sw_bronze"), face * SW._axis(Vector3(0.192, 0.026, -0.41), Vector3(0.25, 1.0, 0.0).normalized()), [[0.0062, 0.0], [0.0062, 0.005], [0.0105, 0.012], [0.0125, 0.024], [0.0095, 0.037], [0.0, 0.041]], 10, BRASS, {"al": 0.4, "bev": 0.0, "foot": false})
	# the ash door under it: a sliding draught with four slots
	SW._press(b, face * _at(Vector3(0, 0, -0.197)), SW._soft_rect(0.31, 0.086, 0.012, 2), [[0.0, -0.001, 0.0, 0.6, 0.5], [0.0015, 0.007, 0.5, 0.0, 0.0], [0.009, 0.0075, 1.0, 0.2, 0.0], [0.0125, 0.004, 1.5, 1.0, 0.7], [0.016, 0.004, 1.0, 0.8, 0.3]], CAST)
	for i in 4:
		SW._press(b, face * _at(Vector3((i - 1.5) * 0.052 + (0.012 if i > 1 else -0.012), 0, -0.197)), SW._soft_rect(0.03, 0.036, 0.007, 2), [[0.0, 0.0038, 0.5, 0.3, 0.2], [0.0015, 0.006, 1.0, 0.0, 0.0], [0.004, 0.006, 1.4, 0.5, 0.6], [0.0045, 0.0045, 1.0, 1.0, 1.0]], CAST.darkened(0.25))
	SW._spin(_b(k, "sw_bronze"), SW._axis(c + Vector3(0, 0.197, 0.2), Vector3.BACK), [[0.0042, 0.0], [0.0042, 0.011], [0.0088, 0.016], [0.0074, 0.023], [0.0, 0.0255]], 9, BRASS, {"al": 0.4, "bev": 0.0, "foot": false})
	# the pipe: a collar bolted on the plate, a band where two lengths meet
	var fl := c + Vector3(0, 0.652, -0.1)
	SW._spin(b, _at(fl), [[0.104, -0.001], [0.104, 0.006], [0.099, 0.009], [0.084, 0.0105], [0.0805, 0.017], [0.08, 0.043], [0.0765, 0.047], [0.07, 0.0475], [0.07, 0.135], [0.0755, 0.137], [0.0755, 0.158], [0.07, 0.16], [0.07, 0.36]], 22, CAST, {"al": 0.4, "bev": 0.0, "foot": false})
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		SW._dome(b, _at(fl + Vector3(cos(a) * 0.092, 0.0092, sin(a) * 0.092)), 0.0062, 0.0045, CAST, 6)


static func _round_bar(b, xf: Transform3D, z: float) -> void:
	SW._round(b, xf, [Vector3(-0.106, 0.0105, z), Vector3(0.106, 0.0105, z)], 0.0042, 6, CAST)


# What burns in it (color alpha: how hot; house_townhouse.gd's fire): a bed of coals, a log across them, one leaning.
static func _embers(k: Dictionary, c: Vector3) -> void:
	var b := _b(k, "x_iron")
	for i in 34:
		var p := c + Vector3(lerpf(-0.112, 0.112, _h(i, 0.17)), 0.29, lerpf(0.062, 0.18, _h(i, 0.61)))
		var r := 0.017 + 0.013 * _h(i, 0.33)
		p.y += 0.05 * (1.0 - absf(p.x - c.x) / 0.13) * _h(i, 0.44) + 0.02 * _h(i, 0.7)
		SW._spin(b, _at(p, Basis.from_euler(Vector3(_h(i, 0.5) - 0.5, TAU * _h(i, 0.51), _h(i, 0.52) - 0.5) * Vector3(1.4, 1, 1.4))), [[r * 0.8, -r * 0.3], [r, r * 0.25], [r * 0.72, r * 0.8], [0.0, r]], 6, Color(0.1, 0.07, 0.06), {"al": 0.45 + 0.55 * _h(i, 0.8), "bev": 0.0})
	for l: Array in [[Vector3(-0.108, 0.352, 0.1), Vector3(0.1, 0.372, 0.13), 0.025, 0.42], [Vector3(-0.06, 0.345, 0.155), Vector3(0.07, 0.468, 0.085), 0.021, 0.3]]:
		SW._round(b, Transform3D(), [c + l[0], c + (l[0] as Vector3).lerp(l[1], 0.5) + Vector3(0, 0.006, 0), c + l[1]], [l[2], float(l[2]) * 1.08, float(l[2]) * 0.92], 9, _c(Color(0.16, 0.11, 0.08), l[3]), {"ends": [1, 1]})
	# the back of it, lit from under
	for i in 5:
		var y0 := 0.29 + i * 0.0575
		var h0 := 0.7 - 0.15 * i
		b.quad(Transform3D(), [c + Vector3(-0.126, y0, 0.052), Vector3.BACK, _c(Color(0.12, 0.07, 0.05), h0), Vector2.ZERO], [c + Vector3(0.126, y0, 0.052), Vector3.BACK, _c(Color(0.12, 0.07, 0.05), h0), Vector2.ZERO],
				[c + Vector3(0.126, y0 + 0.0575, 0.052), Vector3.BACK, _c(Color(0.12, 0.07, 0.05), h0 - 0.15), Vector2.ZERO], [c + Vector3(-0.126, y0 + 0.0575, 0.052), Vector3.BACK, _c(Color(0.12, 0.07, 0.05), h0 - 0.15), Vector2.ZERO], 0.1)


static func cottage(root: Node3D, at: Dictionary) -> void:
	if not _cottage.has(0):
		var k := {}
		_chimney(k, Color("#5e3e24"), at)
		_stove(k, at["stove"])
		_cottage[0] = _mesh(k)
		var k2 := {}
		_embers(k2, at["stove"])
		_cottage[1] = _mesh(k2)
	_put(root, _cottage[0], null)
	var fire := MeshInstance3D.new()
	fire.name = "StoveFire"
	fire.mesh = _cottage[1]
	fire.material_override = load("res://scripts/house_townhouse.gd")._fire_mat()
	fire.set_meta("no_collide", true)
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.get_node("Finish").add_child(fire)


# ---------------------------------------------------------------- 153: the townhouse's stairs

const POLISHED := Color("#7a4a2c")   # (the treads, the handrail)
const SKIRT := Color("#4a3426")      # (the room's skirtings)


# A panel sunk in joinery: its opening q (convex, on xf's x and z; y is out), the frame's face at y = f. A bead round it,
# the ground `deep` back, a raised field with sloping sides.
static func _panel(k: Dictionary, bucket: String, xf: Transform3D, q: Array, f: float, col: Color, seed: float, deep := 0.014) -> void:
	var ring := SW._poly(q)
	var g := f - deep
	var w := 0.055
	SW._press(_b(k, bucket), xf, ring, [[0.0, f, 1.0, 0.3, 0.0], [0.0, f, 1.4, 0.05, 0.0], [0.003, f - 0.002, 1.7, 0.4, 0.0], [0.003, f - 0.002, 0.4, 1.0, 0.0], [0.0055, f + 0.0015, 1.0, 0.1, 0.0],
			[0.0095, f - 0.002, 1.8, 1.0, 0.0], [0.013, g, 1.6, 1.0, 0.0], [0.013, g, 1.0, 1.0, 0.0], [0.032, g, 1.0, 1.0, 0.0], [0.032, g, 0.2, 1.0, 0.0], [0.032, g + 0.0025, 0.2, 0.4, 0.0],
			[0.032, g + 0.0025, 0.85, 0.4, 0.0], [w, f - 0.004, 0.85, 1.0, 0.0], [w, f - 0.004, 1.0, 1.0, 0.0]], col, {"seed": seed, "metres": true})


# Framing between an outer outline and an opening in it with as many corners, flat at y = f.
static func _frame(k: Dictionary, bucket: String, xf: Transform3D, p: Array, q: Array, f: float, col: Color, seed: float) -> void:
	var b := _b(k, bucket)
	for i in p.size():
		var j := (i + 1) % p.size()
		var way: Vector2 = ((p[j] as Vector2) - p[i]).normalized()
		var c := []
		for e: Vector2 in [p[i], p[j], q[j], q[i]]:
			c.append([Vector3(e.x, f, e.y), Vector3.UP, _c(col, 1.0), Vector2(e.dot(way) + 3.0 * i, e.dot(Vector2(-way.y, way.x)))])
		b.quad(xf, c[0], c[1], c[2], c[3], seed + 0.13 * i)


# A turned baluster, square at foot and head, between two heights at (x, z).
static func _baluster(k: Dictionary, x: float, z: float, y0: float, y1: float, col: Color, seed: float, lean := 0.0) -> void:
	const N := 5
	var b := _b(k, "x_lacquer")
	var h := y1 - y0
	var s := 0.0155
	var foot := minf(0.085, h * 0.3)
	var head := y1 - minf(0.07, h * 0.25)
	for e: Array in [[y0 - 0.006, y0 + foot, 0.0], [head, y1, lean]]:   # (its foot let into the rounded edge it stands on)
		for i in 4:
			var n := Vector3(cos(PI * 0.5 * i), 0, sin(PI * 0.5 * i))
			var t := Vector3(-n.z, 0, n.x)
			var c := []
			for q: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 1)]:
				var p := Vector3(x, 0, z) + n * s + t * s * q.x
				p.y = e[0] if q.y < 0.5 else e[1]
				if q.y > 0.5:
					p.y += float(e[2]) * (p.z - z)
				c.append([p, n, _c(col, 0.75), Vector2(p.y, q.x * s + i * 0.04)])
			b.quad(Transform3D(), c[0], c[1], c[2], c[3], seed)
		if h > 0.2:   # (the shoulder the turning stands on, or hangs from)
			var y: float = e[1] if e[0] < head else e[0]
			var c := []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				c.append([Vector3(x + q.x * s, y, z + q.y * s), Vector3.UP if e[0] < head else Vector3.DOWN, _c(col, 0.75), Vector2(0.2 + q.x * s, q.y * s)])
			b.quad(Transform3D(), c[0], c[1], c[2], c[3], seed)
	if h < 0.2:
		return
	var a := y0 + foot
	var l := head - a
	var line := [[s * 0.98, 0.0, 0.1], [0.0105, 0.012], [0.0148, 0.026, 0.3], [0.0095, 0.045], [0.0162, 0.2, 1.0], [0.0125, 0.42], [0.0088, 0.86], [0.0142, 0.9, 0.2], [0.0095, 0.93], [s * 0.98, 1.0, 0.1]]
	var prof := []
	for p: Array in line:
		prof.append([p[0], a + l * float(p[1]), p[2] if p.size() > 2 else 0.9])
	_lathe(k, "x_lacquer", _at(Vector3(x, 0, z)), prof, N, col, seed)


# A newel: a chamfered post, turned between its blocks, a ball on a neck; y0 its foot, y1 the top of its upper block.
static func _newel(k: Dictionary, at: Vector3, y1: float, half: float, col: Color, seed: float, drop := false) -> void:
	var h := y1 - at.y
	var lo := minf(0.34, h * 0.3)
	var hi := 0.27 if h > 0.8 or drop else h
	if not drop:
		_box(k, "h_wood", at + Vector3(-half - 0.007, 0.0, -half - 0.007), at + Vector3(half + 0.007, 0.075, half + 0.007), col.darkened(0.06), seed, {"r": 0.007, "cut": 1, "fade": 0.0, "ends": 2}, 1)
		_box(k, "h_wood", at + Vector3(-half, 0.07, -half), at + Vector3(half, lo, half), col, seed + 0.1, {"r": 0.006, "cut": 1, "fade": 0.0, "ends": 2}, 1)
		var l := h - hi - lo
		var p := []
		for e: Array in [[0.9, 0.0, 0.2], [0.9, 0.012], [0.66, 0.03], [0.8, 0.055, 0.2], [0.8, 0.08], [0.6, 0.1], [0.68, 0.15], [0.84, 0.3], [0.86, 0.38], [0.76, 0.55], [0.6, 0.78], [0.56, 0.86], [0.76, 0.885, 0.2], [0.76, 0.91], [0.58, 0.93], [0.88, 0.985, 0.3], [0.88, 1.0]]:
			p.append([half * float(e[0]), at.y + lo + l * float(e[1]), e[2] if e.size() > 2 else 1.0])
		_lathe(k, "h_wood", _at(Vector3(at.x, 0, at.z)), p, 12, col, seed + 0.2, {"wood": true})
	_box(k, "h_wood", Vector3(at.x - half, y1 - hi, at.z - half), Vector3(at.x + half, y1, at.z + half), col, seed + 0.3, {"r": 0.006, "cut": 1, "fade": 0.0}, 1)
	var cap := [[half * 0.8, -0.003], [half * 1.22, 0.004, 0.2], [half * 1.22, 0.014, 0.2], [half * 0.95, 0.024], [half * 0.45, 0.032], [half * 0.42, 0.044], [half * 0.72, 0.058], [half * 0.88, 0.082], [half * 0.86, 0.105, 0.7], [half * 0.6, 0.132, 0.5], [half * 0.25, 0.146, 0.4], [0.0, 0.149, 0.4]]
	if drop:   # (a pendant under it instead)
		_lathe(k, "h_wood", _at(Vector3(at.x, y1 - hi, at.z), Basis(Vector3.RIGHT, PI)), cap, 12, col, seed + 0.4, {"wood": true})
	else:
		_lathe(k, "h_wood", _at(Vector3(at.x, y1, at.z)), cap, 14, col, seed + 0.4, {"wood": true})


# A handrail's section (closed, its foot at 0): rounded like a toad's back over a hollowed foot.
static func _rail_section(w := 0.031, h := 0.052) -> Array:
	var p := [[-w * 0.52, 0.0, 0.8], [-w * 0.55, h * 0.16, 0.6], [-w * 0.98, h * 0.34, 0.3], [-w, h * 0.5, 0.5]]
	for i in 7:
		var a := PI - PI * (i + 0.5) / 7.0
		p.append([cos(a) * w * 0.94, h * 0.55 + sin(a) * h * 0.45, 0.75])
	p.append_array([[w, h * 0.5, 0.5], [w * 0.98, h * 0.34, 0.3], [w * 0.55, h * 0.16, 0.6], [w * 0.52, 0.0, 0.8]])
	return p


# s: "x0" "x1" the stair's sides (x1 the open one), "z0" its foot, "rise" "run" "n", "floor" "up" the two floors' tops,
# "under" the ceiling's underside, "rail_end" where the balustrade upstairs meets the front wall.
static func _stair(k: Dictionary, s: Dictionary, paint: Color) -> void:
	var x0: float = s["x0"]
	var x1: float = s["x1"]
	var z0: float = s["z0"]
	var rise: float = s["rise"]
	var run: float = s["run"]
	var n: int = s["n"]
	var F: float = s["floor"]
	var F2: float = s["up"]
	var und: float = s["under"]
	var zt := z0 - run * n
	var P := "x_lacquer"
	var th := 0.032      # a tread
	var nose := 0.03     # how far it stands out over its riser
	var inn := func(z: float) -> float: return F + rise * (z0 - z) / run        # through the inner corners
	var noses := func(z: float) -> float: return F + rise * ((z0 - z) / run + 1.0)   # along the nosings
	var rake := Vector3(0, rise, -run).normalized()
	var over := Vector3(0, run, rise).normalized()   # (square to it, up)
	var side := Transform3D(Basis(Vector3.FORWARD, Vector3.RIGHT, Vector3.DOWN), Vector3(x1, 0, 0))   # x: up the stair, y: out into the room, z: down
	var wx := x0 + 0.052  # the wall string's face
	var xs := x1 + 0.0275  # the string's face
	# treads, risers, the scotia under each nosing, both turned round the open end
	for i in range(1, n + 1):
		var za := z0 - run * (i - 1)
		var top := F + rise * i + (0.0015 if i == n else 0.0)   # (the top one's end lies over the floor upstairs: in one plane they flickered)
		var sd := _h(i, 0.81)
		var tone := POLISHED.lightened(0.07 * _h(i, 0.2)).darkened(0.07 * _h(i, 0.3))
		var worn := func(p: Vector3) -> float:   # (feet have paled the middle and the nose)
			return 1.0 + 0.2 * exp(-pow((p.x - (x0 + x1) * 0.5) / 0.3, 2.0)) * smoothstep(za - 0.2, za + 0.01, p.z)
		var bn := [[-0.035, 0.0, 1.0], [nose - 0.03, 0.0, 0.5], [nose - 0.0135, 0.0, 0.12], [nose - 0.004, -0.0042, 0.0], [nose, -0.0135, 0.0], [nose - 0.0035, -0.025, 0.15], [nose - 0.0125, -th, 0.4], [-0.002, -th, 1.0]]
		var tread := bn.duplicate()
		tread.push_front([-run - 0.002, 0.0, 1.0])
		_mould(k, "h_wood", Vector3(wx - 0.01, top, za), Vector3(xs, top, za), Vector3.BACK, Vector3.UP, tread, tone, sd, {"cut": 3, "m1": -0.035, "shade": worn})
		_mould(k, "h_wood", Vector3(xs, top, za), Vector3(xs, top, za - run - 0.02), Vector3.RIGHT, Vector3.UP, bn, tone.darkened(0.03), sd + 0.3, {"m0": -0.035, "cap": [1]})
		var lo := F + rise * (i - 1)
		_flat(k, P, [Vector3(wx - 0.005, lo, za), Vector3(x1 + 0.0275, lo, za), Vector3(x1 + 0.0275, top - th, za), Vector3(wx - 0.005, top - th, za)], Vector3.BACK, paint, sd, Vector3.RIGHT)
		var sc := [[0.0165, 0.0, 0.3], [0.016, -0.004, 0.2], [0.0095, -0.0075, 0.9], [0.005, -0.0135, 0.9], [0.004, -0.02, 0.2], [0.0, -0.021, 0.5]]
		_mould(k, P, Vector3(wx - 0.006, top - th, za), Vector3(xs, top - th, za), Vector3.BACK, Vector3.UP, sc, paint, sd, {"m1": 0.0})
		_mould(k, P, Vector3(xs, top - th, za), Vector3(xs, top - th, za - run + 0.004), Vector3.RIGHT, Vector3.UP, sc, paint, sd + 0.1, {"m0": 0.0, "cap": [1], "corner": [Vector2.ZERO]})
		# a scrolled bracket on the string under the tread's end
		_bracket(k, P, side, Vector2(-za, -(top - th - 0.021)), run - 0.012, rise - th - 0.03, 0.0275, 0.0145, paint, sd)
	# the cut string: up to each tread, back to each riser, its foot a straight rake
	var f := 0.0275
	var low := 0.15
	for i in range(1, n + 1):
		var za := z0 - run * (i - 1)
		var zb := za - run
		var y := F + rise * i - th
		_flat(k, P, [Vector3(x1 + f, y, za), Vector3(x1 + f, y, zb), Vector3(x1 + f, maxf(float(inn.call(zb)) - low, F), zb), Vector3(x1 + f, maxf(float(inn.call(za)) - low, F), za)], Vector3.RIGHT, paint, 0.27, rake)
	# a moulding along its foot, over the panelling
	var sk := 0.165   # (the skirting's height)
	var zf := z0 - (low + sk * 0.6) / rise * run   # (it dies into a block at the end of the skirting)
	_box(k, P, Vector3(x1 + 0.002, F + 0.001, zf - 0.03), Vector3(x1 + 0.052, F + sk + 0.012, zf + 0.055), SKIRT, 0.71, {"r": 0.006, "cut": 1, "fade": 0.0, "ends": 2}, 1)
	var ogee := [[0.0, 0.016, 0.6], [0.006, 0.0155, 0.1], [0.008, 0.01, 0.2], [0.0105, 0.004, 0.8], [0.015, 0.0, 0.1], [0.0165, -0.006, 0.1], [0.014, -0.0115, 0.3], [0.0085, -0.014, 0.9], [0.0075, -0.0185, 0.2], [0.001, -0.02, 0.6], [-0.0095, -0.0205, 0.6]]
	_mould(k, P, Vector3(x1 + f - 0.001, float(inn.call(zf)) - low, zf), Vector3(x1 + f - 0.001, float(inn.call(zt)) - low, zt), Vector3.RIGHT, over, ogee, paint, 0.51, {"cut": 6, "cap": [1], "corner": [Vector2(-0.0095, 0.016)]})
	_flat(k, P, [Vector3(x1 + 0.012, float(inn.call(zt)) - low - 0.01, zt), Vector3(x1 + f, float(inn.call(zt)) - low - 0.01, zt), Vector3(x1 + f, F + rise * n - th, zt), Vector3(x1 + 0.012, F + rise * n - th, zt)], Vector3.FORWARD, paint, 0.52, Vector3.UP)
	# panelling under it: a skirting, stiles, raised panels that follow the rake, a rail at the height of the room's dado
	var pf := 0.02
	var line := func(z: float) -> float: return float(inn.call(z)) - low - 0.012
	var zs := z0 - (low + 0.012 + sk) / rise * run   # (where the panelling starts over the skirting)
	var st := 0.045
	var cuts := [zs, 1.18, 0.56, -0.03, -0.62, -1.2, zt]
	for i in cuts.size() - 1:
		var a: float = cuts[i]
		var c: float = cuts[i + 1]
		var y0 := F + sk
		var ya: float = line.call(a)
		var yc: float = line.call(c)
		var pc := paint.darkened(0.03)
		var pt := func(z: float, y: float) -> Vector2: return Vector2(-z, -y)
		var drop := st * 1.35 + 0.02   # (the string side's rail, measured down)
		if i == 0:
			var zl := a - 0.16
			var tri := [pt.call(a, y0), pt.call(c, y0), pt.call(c, yc)]
			var hole := [pt.call(zl, y0 + st), pt.call(c + st, y0 + st), pt.call(c + st, float(line.call(c + st)) - drop)]
			hole[0].x = -(z0 - (y0 + st + drop + low + 0.012 - F) / rise * run)
			_frame(k, P, side, tri, hole, pf, pc, 0.1)
			_panel(k, P, side, hole, pf, pc, 0.15)
			continue
		var mid := F + 0.93
		var tall := ya > mid + 0.42
		if tall:
			var h0 := [pt.call(a - st, y0 + st), pt.call(c + st, y0 + st), pt.call(c + st, mid - 0.045), pt.call(a - st, mid - 0.045)]
			_frame(k, P, side, [pt.call(a, y0), pt.call(c, y0), pt.call(c, mid), pt.call(a, mid)], h0, pf, pc, 0.1 + 0.07 * i)
			_panel(k, P, side, h0, pf, pc, 0.2 + 0.07 * i)
			y0 = mid
		var h1 := [pt.call(a - st, y0 + st), pt.call(c + st, y0 + st), pt.call(c + st, float(line.call(c + st)) - drop), pt.call(a - st, float(line.call(a - st)) - drop)]
		_frame(k, P, side, [pt.call(a, y0), pt.call(c, y0), pt.call(c, yc), pt.call(a, ya)], h1, pf, pc, 0.4 + 0.07 * i)
		_panel(k, P, side, h1, pf, pc, 0.45 + 0.07 * i)
	var base := [[0.0, 0.0, 0.7], [0.034, 0.0, 0.4], [0.034, 0.118, 0.15], [0.031, 0.126, 0.1], [0.0265, 0.13, 0.7], [0.029, 0.139, 0.2], [0.0275, 0.15, 0.4], [0.0225, 0.157, 0.8], [0.021, sk + 0.004, 0.2], [0.0, sk + 0.005, 0.5]]
	_mould(k, P, Vector3(x1, F + 0.001, zf), Vector3(x1, F + 0.001, zt - 0.034), Vector3.RIGHT, Vector3.UP, base, SKIRT, 0.77, {"cut": 2, "closed": true})
	# its far end, under the landing
	var back := Transform3D(Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN), Vector3(0, 0, zt))
	var xa := x0 + 0.44   # (the chimney breast stands before the rest of it)
	var bx := func(x: float, y: float) -> Vector2: return Vector2(-x, -y)
	for e: Array in [[F + sk, F + 0.93], [F + 0.93, F + 2.0], [F + 2.0, und + 0.02]]:
		var h := [bx.call(x1 + pf - 0.07, float(e[0]) + 0.05), bx.call(xa + 0.07, float(e[0]) + 0.05), bx.call(xa + 0.07, float(e[1]) - 0.05), bx.call(x1 + pf - 0.07, float(e[1]) - 0.05)]
		_frame(k, P, back, [bx.call(x1 + pf, e[0]), bx.call(xa, e[0]), bx.call(xa, e[1]), bx.call(x1 + pf, e[1])], h, pf, paint.darkened(0.03), 0.31 + float(e[0]))
		_panel(k, P, back, h, pf, paint.darkened(0.03), 0.37 + float(e[0]))
	_flat(k, P, [Vector3(x0, F, zt - pf), Vector3(xa, F, zt - pf), Vector3(xa, und + 0.02, zt - pf), Vector3(x0, und + 0.02, zt - pf)], Vector3.FORWARD, paint.darkened(0.03), 0.93, Vector3.UP)
	_flat(k, P, [Vector3(x1 + pf, F, zt), Vector3(x1 + pf, F, zt - pf), Vector3(x1 + pf, und + 0.02, zt - pf), Vector3(x1 + pf, und + 0.02, zt)], Vector3.RIGHT, paint, 0.71, Vector3.UP)
	_mould(k, P, Vector3(x1 + 0.034, F + 0.0015, zt), Vector3(xa - 0.02, F + 0.0015, zt), Vector3.FORWARD, Vector3.UP, base, SKIRT, 0.67, {"cut": 1, "closed": true})
	# the wall string: a board up the wall over the steps, moulded along its top, down into the skirting
	var hw := 0.05
	var zu := z0 - (F2 + 0.15 - F - rise - hw) / rise * run   # (where it meets the skirting upstairs)
	var ws := Vector3(wx, 0, 0)
	var q := [ws + Vector3(0, F, z0 + 0.05), ws + Vector3(0, float(noses.call(z0 + 0.05)) + hw, z0 + 0.05), ws + Vector3(0, float(noses.call(zu)) + hw, zu), ws + Vector3(0, float(inn.call(zu)) - 0.05, zu)]
	_flat(k, P, q, Vector3.RIGHT, SKIRT, 0.35, rake)
	_flat(k, P, [q[2], Vector3(wx, F2 + 0.15, zt + 0.0), Vector3(wx, F2 - 0.04, zt), q[3]], Vector3.RIGHT, SKIRT, 0.35, rake)
	_flat(k, P, [q[0], q[1], q[1] + Vector3(-0.05, 0, 0), q[0] + Vector3(-0.05, 0, 0)], Vector3.BACK, SKIRT, 0.36, Vector3.UP)
	var capm := [[-0.052, 0.0, 0.8], [0.0, 0.0, 0.8], [0.0075, 0.002, 0.2], [0.0085, 0.01, 0.1], [0.004, 0.0155, 0.9], [0.0, 0.021, 0.3], [-0.006, 0.0245, 0.1], [-0.052, 0.025, 0.7]]
	_mould(k, P, q[1] - over * 0.012, q[2] - over * 0.012, Vector3.RIGHT, over, capm, SKIRT, 0.37, {"cut": 5, "closed": true})
	# the well's edge in the floor above: a lining board, a rounded nosing over it
	_flat(k, P, [Vector3(x1 - 0.006, und - 0.012, zt + run), Vector3(x1 - 0.006, und - 0.012, s["rail_end"]), Vector3(x1 - 0.006, F2 - 0.02, s["rail_end"]), Vector3(x1 - 0.006, F2 - 0.02, zt + run)], Vector3.LEFT, paint, 0.59, Vector3.BACK)
	_flat(k, P, [Vector3(x1 - 0.006, und - 0.012, zt + run), Vector3(x1 - 0.006, und - 0.012, s["rail_end"]), Vector3(x1 + 0.09, und - 0.012, s["rail_end"]), Vector3(x1 + 0.09, und - 0.012, zt + run)], Vector3.DOWN, paint, 0.6, Vector3.BACK)
	_mould(k, P, Vector3(x1 + 0.09, und - 0.012, zt + run), Vector3(x1 + 0.09, und - 0.012, s["rail_end"]), Vector3.RIGHT, Vector3.UP, [[0.0, 0.0, 0.3], [0.004, 0.004, 0.2], [0.004, 0.013, 0.7]], paint, 0.61)
	_mould(k, "h_wood", Vector3(x1, F2, zt + run), Vector3(x1, F2, s["rail_end"]), Vector3.LEFT, Vector3.UP, [[-0.11, 0.0015, 0.8], [0.006, 0.0015, 0.5], [0.0165, -0.004, 0.1], [0.02, -0.0125, 0.1], [0.0165, -0.021, 0.2], [0.006, -0.026, 0.8]], POLISHED, 0.62, {"cut": 6})
	# the handrail, from a newel at the foot to a hanging one under the ceiling's edge; two balusters to a tread, on past it up
	# to the trimmer
	var bx1 := x1 + 0.036
	var hr := 0.79       # the rail's foot over the nosings
	var nz := z0 + 0.12
	var ze := z0 - (und - 0.16 - F - rise - hr) / rise * run
	var sect := _rail_section()
	var zr := ze - 0.04   # (on into the hanging newel)
	_mould(k, "h_wood", Vector3(bx1, float(noses.call(nz)) + hr, nz), Vector3(bx1, float(noses.call(zr)) + hr, zr), Vector3.RIGHT, over, sect, POLISHED.darkened(0.12), 0.21, {"cut": 7, "closed": true, "ends": false})
	_newel(k, Vector3(bx1, F, nz), F + 1.06, 0.046, POLISHED.darkened(0.12), 0.31)
	_newel(k, Vector3(bx1, und - 0.012, ze - 0.03), und - 0.012, 0.04, POLISHED.darkened(0.12), 0.47, true)
	for i in range(1, n):
		for j in 2:
			var z := z0 - run * (i - 1) - run * (0.2 + 0.5 * j)
			var y0 := F + rise * i
			var y1: float = float(noses.call(z)) + hr + 0.002
			var lean := -rise / run
			if z < ze + 0.05:
				y1 = und - 0.011
				lean = 0.0
			if absf(z - ze + 0.03) < 0.05 or y1 - y0 < 0.1:
				continue
			_baluster(k, bx1, z, y0, y1, paint, _h(i * 2 + j, 0.4), lean)
	# the balustrade round the well upstairs
	var ux := x1 + 0.06
	var ze2: float = s["rail_end"]
	_newel(k, Vector3(ux - 0.012, F2, zt + 0.055), F2 + 1.03, 0.044, POLISHED.darkened(0.12), 0.61)
	_mould(k, "h_wood", Vector3(ux, F2 + 0.945, zt + 0.06), Vector3(ux, F2 + 0.945, ze2 + 0.055), Vector3.RIGHT, Vector3.UP, sect, POLISHED.darkened(0.12), 0.66, {"cut": 6, "closed": true, "ends": false})
	_box(k, "h_wood", Vector3(ux - 0.044, F2, ze2 + 0.02), Vector3(ux + 0.044, F2 + 1.03, ze2 + 0.062), POLISHED.darkened(0.12), 0.71, {"r": 0.006, "ends": 2, "cut": 1, "fade": 0.0}, 1)   # (half a post on the wall)
	var m := 27
	for i in m:
		_baluster(k, ux, lerpf(zt + 0.2, ze2 - 0.09, float(i) / (m - 1)), F2, F2 + 0.947, paint, _h(i, 0.6))


# A scroll cut from a thin board under a tread's end: its tall end at the riser (o, on xf's x and z), w long, h tall, on a face at
# f, t thick.
static func _bracket(k: Dictionary, bucket: String, xf: Transform3D, o: Vector2, w: float, h: float, f: float, t: float, col: Color, seed: float) -> void:
	var pts := []
	# (from the riser's top along the tread, back under it in two swells)
	pts.append(Vector2(0.004, 0.0))
	pts.append(Vector2(0.004, h * 0.86))
	for i in 4:
		var a := PI * (0.95 - 0.95 * i / 3.0)
		pts.append(Vector2(0.004 + w * 0.13 + cos(a) * w * 0.125, h * 0.86 + sin(a) * h * 0.12))
	for i in 2:
		var u := (i + 1) / 3.0
		pts.append(Vector2(lerpf(w * 0.26, w * 0.52, u), lerpf(h * 0.82, h * 0.36, sqrt(u))))
	for i in 3:
		var a := PI * (0.75 - 0.75 * i / 2.0)
		pts.append(Vector2(w * 0.6 + cos(a) * w * 0.09, h * 0.36 + sin(a) * h * 0.14))
	pts.append(Vector2(w * 0.97, h * 0.07))
	pts.append(Vector2(w * 0.99, 0.0))
	var q := []
	for p: Vector2 in pts:
		q.append(o + p)
	SW._press(_b(k, bucket), xf, SW._poly(q), [[0.0, f, 0.0, 1.0, 0.0], [0.0, f + t - 0.0045, 0.12, 0.2, 0.0], [0.0013, f + t - 0.0014, 0.5, 0.0, 0.0], [0.0045, f + t, 0.95, 0.35, 0.0]], col, {"seed": seed, "metres": true})
	for e: Array in [[0.129, 0.8, 0.075]]:   # (the scroll's eye)
		SW._press(_b(k, bucket), xf * _at(Vector3(o.x + w * float(e[0]) + 0.004, 0.0, o.y + h * float(e[1]))), SW._circle(w * float(e[2]), 8), [[0.0, f + t - 0.001, 0.2, 0.5, 0.0], [w * float(e[2]) * 0.4, f + t + 0.0038, 0.75, 0.0, 0.0]], col, {"seed": seed, "metres": true})


# ---------------------------------------------------------------- 154: the coal fires

const FIREBRICK := ["#a2563c", "#8f4a35", "#b06a48", "#97604a", "#7f4634", "#a86044"]
const SOOTY_LIME := Color("#8d8274")
const BRASS := Color(0.8, 0.62, 0.32)
const CAST := Color(0.115, 0.11, 0.115)


# A brick's face in a wall of them: an outline (counterclockwise) on fr (x along, y up, z out), its arris rounded.
static func _brick(k: Dictionary, fr: Transform3D, poly: PackedVector2Array, out: float, col: Color, seed: float, shade: Callable) -> void:
	var b := _b(k, "n_brick")
	var m := poly.size()
	var c := Vector2.ZERO
	for p: Vector2 in poly:
		c += p / m
	var bev := 0.0045
	var tilt := Vector2(_h(1, seed) - 0.5, _h(2, seed) - 0.5) * 0.02
	var g := []
	for r in 3:
		var l := []
		for i in m:
			var p := poly[i]
			var dir := (p - c).normalized()
			var q := p if r == 0 else p.move_toward(c, bev * (0.6 + 0.9 * _h(i + 7, seed)))
			var w := fr * Vector3(q.x, q.y, (-0.007 if r == 0 else out + (q - c).dot(tilt)))
			var n := fr.basis * (Vector3(dir.x, dir.y, 0.5).normalized() if r == 0 else (Vector3(dir.x * 0.5, dir.y * 0.5, 1.0).normalized() if r == 1 else Vector3.BACK))
			var sh: Vector2 = shade.call(w)
			l.append([w, n, _c(col, [0.4, 0.0, 0.7][r]), Vector2(sh.x, 0.7 if r == 0 else 0.0)])
		g.append(l)
	for i in m:
		b.quad(Transform3D(), g[0][i], g[1][i], g[1][(i + 1) % m], g[0][(i + 1) % m], seed)
	for i in range(1, m - 1):
		b.tri(Transform3D(), g[2][0], g[2][i], g[2][i + 1], seed)


# Bricks over a rectangle: herringbone, or one course over the other, broken joint.
static func _brickwork(k: Dictionary, fr: Transform3D, rect: Rect2, herring: bool, seed: float, shade: Callable, long := 0.2, high := 0.063) -> void:
	var gap := 0.0075
	var clip := func(p: PackedVector2Array) -> PackedVector2Array:
		p = _cut(p, Vector2.LEFT, -rect.position.x)
		p = _cut(p, Vector2.RIGHT, rect.end.x)
		p = _cut(p, Vector2.UP, -rect.position.y)
		return _cut(p, Vector2.DOWN, rect.end.y)
	var id := 0.0
	if herring:
		var w := long / 3.0   # (three to one, laid on the slant)
		var c := rect.get_center()
		for i in range(-14, 15):
			for j in range(-7, 8):
				for t in 2:
					id += 1.0
					var at := Vector2(i * w + j * long + (w if t else 0.0), i * w - j * long - (0.0 if t == 0 else 0.0))
					var a := at + Vector2(gap, gap) * 0.5
					var e := at + (Vector2(long, w) if t == 0 else Vector2(w, long)) - Vector2(gap, gap) * 0.5
					if t == 1:
						a = Vector2(at.x - w, at.y + w) + Vector2(gap, gap) * 0.5
						e = Vector2(at.x, at.y + w + long) - Vector2(gap, gap) * 0.5
					var p := PackedVector2Array()
					for q: Vector2 in [a, Vector2(e.x, a.y), e, Vector2(a.x, e.y)]:
						p.append(c + q.rotated(PI * 0.25))
					p = clip.call(p)
					if p.size() > 2 and _area(p) > 0.0003:
						_brick(k, fr, p, 0.0015 * _h(id, seed), _tone(id, seed, FIREBRICK), _h(id, seed + 0.5), shade)
		return
	var rows := roundi(rect.size.y / (high + gap))
	var step := rect.size.y / rows
	for r in rows:
		var x := rect.position.x - (0.5 * long if r % 2 else 0.0) - 0.04 * _h(seed * 9.0)
		while x < rect.end.x:
			id += 1.0
			var y := rect.position.y + r * step
			var p := PackedVector2Array([Vector2(x + gap * 0.5, y + gap * 0.5), Vector2(x + long - gap * 0.5, y + gap * 0.5), Vector2(x + long - gap * 0.5, y + step - gap * 0.5), Vector2(x + gap * 0.5, y + step - gap * 0.5)])
			p = clip.call(p)
			if p.size() > 2 and _area(p) > 0.0003:
				_brick(k, fr, p, 0.002 * _h(id, seed), _tone(id, seed, FIREBRICK), _h(id, seed + 0.5), shade)
			x += long


# One coal fire: made at the origin, its breast's face the plane x = 0 with the room on the -x side, its opening 0.56 wide and
# 0.9 high round z = 0, 0.28 deep.
static func _fireplace(k: Dictionary) -> void:
	var W := 0.28     # (half the opening)
	var H := 0.9
	var D := 0.28
	var shade := func(p: Vector3) -> Vector2:   # (black over the coals and up the back; the fire has burnt the brick by it clean)
		var up := smoothstep(0.12, 0.5, p.y)
		var s := lerpf(0.36, 0.86, up) * smoothstep(-0.02, 0.09, p.x)
		s -= 0.36 * exp(-pow(p.z / 0.13, 2.0) - pow((p.y - 0.36) / 0.09, 2.0)) * smoothstep(0.15, 0.26, p.x)
		if p.y < 0.03:
			s = 0.75 * smoothstep(-0.02, 0.1, p.x)
		return Vector2(clampf(s, 0.0, 1.0), 0.0)
	var deep := func(p: Vector3) -> Vector2:
		return Vector2((shade.call(p) as Vector2).x, 0.8)
	_brickwork(k, Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(D, 0, 0)), Rect2(-W, 0.0, W * 2.0, H), true, 0.21, shade, 0.195)
	_bed(k, "n_brick", Vector3(D + 0.005, 0, -W - 0.015), Vector3(0, 0, W * 2.0 + 0.03), Vector3(0, H, 0), 0.14, SOOTY_LIME, deep, 0.0005)   # (past the corners, behind the sides')
	for e: float in [-1.0, 1.0]:
		var fr := Transform3D(Basis(Vector3.RIGHT * -e, Vector3.UP, Vector3.BACK * -e), Vector3(0, 0, e * W))
		_brickwork(k, fr, Rect2(-D if e > 0.0 else -0.004, 0.0, D + 0.004, H), false, 0.4 + 0.2 * e, shade, 0.21, 0.076)
		_bed(k, "n_brick", Vector3(-0.004 if e < 0.0 else D + 0.012, 0, e * (W + 0.005)), Vector3((D + 0.016) * -e, 0, 0), Vector3(0, H, 0), 0.14, SOOTY_LIME, deep, 0.0005)
	# the floor of it, and the throat over it: brick lying flat, a plate leaning back with its damper
	_brickwork(k, Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3(0, 0.0105, 0)), Rect2(-W, -0.002, W * 2.0, D + 0.002), false, 0.77, shade, 0.2, 0.086)
	_bed(k, "n_brick", Vector3(-0.002, 0.0055, -W - 0.012), Vector3(0, 0, W * 2.0 + 0.024), Vector3(D + 0.012, 0, 0), 0.14, SOOTY_LIME, deep, 0.0)
	var black := Color(0.06, 0.056, 0.055)
	_flat(k, "x_iron", [Vector3(0.0, H - 0.001, -W - 0.012), Vector3(0.0, H - 0.001, W + 0.012), Vector3(D + 0.018, H - 0.063, W + 0.012), Vector3(D + 0.018, H - 0.063, -W - 0.012)], Vector3(-0.2, -1.0, 0).normalized(), black, 0.3, Vector3.BACK)
	# the bar the brick over the opening is carried on
	_box(k, "x_iron", Vector3(0.004, H - 0.016, -W), Vector3(0.05, H - 0.008, W), CAST, 0.5, {"r": 0.002, "seg": 1, "ends": 0, "cut": 1, "fade": 0.0})
	_surround(k, W, H)
	_basket(k)
	_fender(k)


# The marble: plinths, pilasters with a sunk panel, consoles, a frieze with a tablet, a moulded shelf, the hearth.
static func _surround(k: Dictionary, W: float, H: float) -> void:
	var M := "n_marble"
	var mc := Color("#e8e2d8")
	var grime := func(p: Vector3) -> Vector2:   # (smoke over the opening, yellowed by the hands that lit it)
		return Vector2(0.55 * smoothstep(0.1, 0.0, absf(p.y - H)) * smoothstep(0.36, 0.1, absf(p.z)) + 0.35 * smoothstep(0.1, 0.0, p.y - 0.03), 0.0)
	var face := Transform3D(Basis(Vector3.BACK, Vector3.LEFT, Vector3.DOWN), Vector3.ZERO)   # x: along z, y: out to the room, z: down
	var y0 := 0.03
	for e: float in [-1.0, 1.0]:
		var a := minf(e * (W - 0.012), e * (W + 0.2))
		var c := maxf(e * (W - 0.012), e * (W + 0.2))
		# (its inside edge goes back past the breast's face, over the brick's)
		_stone(k, M, Vector3(-0.036, y0 + 0.13, a + 0.006), Vector3(0.012, H + 0.03, c - 0.006), 0.004, mc, 0.3 + 0.1 * e, {"amp": 0.0, "faces": 1 | 16 | 32, "sub": 0.3, "lean": 0.0, "rough": 0.7, "shade": grime})
		_stone(k, M, Vector3(-0.05, y0 - 0.002, a), Vector3(0.012, y0 + 0.13, c), 0.005, mc, 0.5 + 0.1 * e, {"amp": 0.0, "faces": 1 | 8 | 16 | 32, "sub": 0.12, "lean": 0.0, "rough": 0.9, "shade": grime})
		var z := (a + c) * 0.5
		var hw := (c - a) * 0.5 - 0.034
		var q := [Vector2(z - hw, -(H - 0.075)), Vector2(z + hw, -(H - 0.075)), Vector2(z + hw, -(y0 + 0.175)), Vector2(z - hw, -(y0 + 0.175))]
		SW._press(_b(k, M), face, SW._poly(q), [[-0.006, 0.0355, 0.0, 0.6, 0.3], [-0.006, 0.0395, 0.0, 0.1, 0.1], [-0.003, 0.0415, 0.8, 0.0, 0.0], [0.0025, 0.0405, 1.5, 0.1, 0.0], [0.007, 0.0366, 1.6, 1.0, 0.35], [0.012, 0.0366, 1.0, 1.0, 0.2],
				[0.012, 0.0366, 0.3, 0.6, 0.0], [0.0145, 0.0405, 0.6, 0.0, 0.0], [0.0185, 0.0415, 1.0, 0.8, 0.0]], mc, {"seed": 0.41})
		# a console over it: an S rolled out under the shelf
		var pr := []
		for t in 9:
			var u := t / 8.0
			var y := lerpf(H + 0.052, H + 0.25, u)
			pr.append([0.052 + 0.055 * smoothstep(0.25, 0.95, u) + 0.013 * sin(u * TAU * 0.95) - 0.02 * smoothstep(0.92, 1.0, u), y, 0.6 if t % 4 else 0.1])
		_side(k, M, pr, z - 0.042, z + 0.042, 0.04, mc.lightened(0.02), 0.6 + 0.1 * e, grime)
		for v: float in [-0.02, 0.0, 0.02]:   # (three reeds down its front)
			var way := []
			for t in 5:
				var u := 0.04 + t / 4.6
				way.append(Vector3(-(0.052 + 0.055 * smoothstep(0.25, 0.95, u) + 0.013 * sin(u * TAU * 0.95)) + (0.009 if t % 4 == 0 else 0.0015), lerpf(H + 0.052, H + 0.25, u), z + v))   # (its ends sink in)
			SW._round(_b(k, M), Transform3D(), way, 0.0062, 4, _c(mc, 0.4), {"side": Vector3.BACK, "seed": 0.2})
	# frieze and tablet
	_stone(k, M, Vector3(-0.044, H - 0.012, -W - 0.206), Vector3(0.012, H + 0.262, W + 0.206), 0.0045, mc.darkened(0.02), 0.9, {"amp": 0.0, "faces": 1 | 4 | 16 | 32, "sub": 0.2, "lean": 0.0, "rough": 0.7, "shade": grime})
	var tq := [Vector2(-0.145, -(H + 0.215)), Vector2(0.145, -(H + 0.215)), Vector2(0.145, -(H + 0.06)), Vector2(-0.145, -(H + 0.06))]
	SW._press(_b(k, M), face, SW._poly(tq), [[0.0, 0.043, 0.0, 0.8, 0.4], [0.0, 0.0535, 0.0, 0.2, 0.0], [0.002, 0.0555, 0.5, 0.0, 0.0], [0.009, 0.0555, 1.0, 0.1, 0.0], [0.012, 0.0515, 1.6, 0.9, 0.35], [0.017, 0.0515, 1.0, 1.0, 0.2], [0.017, 0.0515, 0.6, 0.9, 0.0], [0.03, 0.0555, 0.9, 0.3, 0.0], [0.05, 0.057, 1.0, 1.0, 0.0]], mc, {"seed": 0.43})
	var hub := face * _at(Vector3(0, 0.0565, -(H + 0.1375)))   # (a patera in the middle of it: eight petals round a boss)
	SW._press(_b(k, M), hub, SW._circle(0.046, 16), [[0.0, 0.0, 0.0, 0.7, 0.3], [0.003, 0.0062, 0.7, 0.0, 0.0], [0.01, 0.003, 1.3, 1.0, 0.5]], mc, {"seed": 0.44})
	for i in 8:
		var t := TAU * i / 8.0
		_leaf(k, M, hub * Transform3D(Basis(Vector3.UP, t), Vector3(0, 0.003, 0)), 0.01, 0.034, 0.011, 0.0055, 2, mc, 0.45)
	SW._press(_b(k, M), hub, SW._circle(0.0125, 10), [[0.0, 0.003, 0.1, 0.8, 0.3], [0.002, 0.0085, 0.5, 0.1, 0.0], [0.007, 0.0115, 0.85, 0.0, 0.0]], mc, {"seed": 0.46})
	# the shelf: a bed moulding, a slab with a worn round edge
	var w := (W + 0.3) * 2.0
	var y1 := H + 0.26
	SW._press(_b(k, M), _at(Vector3(-0.069, 0, 0)), SW._rect(0.182, w), [[0.052, y1 - 0.012, 0.0, 0.8, 0.4], [0.049, y1 - 0.002, -0.4, 0.3, 0.2], [0.034, y1 + 0.006, -0.5, 0.2, 0.2], [0.03, y1 + 0.012, -0.2, 0.6, 0.3], [0.012, y1 + 0.013, -1.0, 0.8, 0.3],
			[0.005, y1 + 0.016, -0.6, 0.2, 0.1], [0.0005, y1 + 0.024, -0.2, 0.0, 0.0], [0.0, y1 + 0.036, 0.0, 0.1, 0.0], [0.0015, y1 + 0.048, 0.3, 0.0, 0.0], [0.0055, y1 + 0.0565, 0.7, 0.0, 0.0], [0.013, y1 + 0.06, 1.0, 0.2, 0.0], [0.03, y1 + 0.06, 1.0, 1.0, 0.08]],
			mc.darkened(0.02), {"seed": 0.47, "foot": true})
	# the hearth: one dark slab, ash trodden into it
	var ash := func(p: Vector3) -> Vector2: return Vector2(0.0, 0.0)
	_stone(k, M, Vector3(-0.45, 0.0, -W - 0.3), Vector3(0.0, y0, W + 0.3), 0.006, Color("#4a4649"), 0.27, {"amp": 0.0008, "faces": 1 | 8 | 16 | 32, "sub": 0.24, "lean": 0.0, "rough": 0.8, "shade": ash})


# A profile [[out, up, alpha], ...] drawn from z0 to z1 with its two flat sides, back to x = -back.
static func _side(k: Dictionary, bucket: String, pr: Array, z0: float, z1: float, back: float, col: Color, seed: float, shade: Callable) -> void:
	var b := _b(k, bucket)
	var m := pr.size()
	var row := []
	for i in m:
		var a: Array = pr[maxi(i - 1, 0)]
		var c: Array = pr[mini(i + 1, m - 1)]
		var t := Vector2(float(c[0]) - float(a[0]), float(c[1]) - float(a[1])).normalized()
		var p := Vector3(-float(pr[i][0]), pr[i][1], 0)
		row.append([p, Vector3(-t.y, -t.x, 0), pr[i][2]])
	for i in m - 1:
		var q := []
		for e: Array in [[i, z0], [i + 1, z0], [i + 1, z1], [i, z1]]:
			var p: Vector3 = row[e[0]][0] + Vector3(0, 0, e[1])
			q.append([p, row[e[0]][1], _c(col, row[e[0]][2]), shade.call(p)])
		b.quad(Transform3D(), q[0], q[1], q[2], q[3], seed)
		if i == 0:   # (its foot)
			var s := []
			for p: Vector3 in [q[0][0], q[3][0], Vector3(-back, row[0][0].y, z1), Vector3(-back, row[0][0].y, z0)]:
				s.append([p, Vector3.DOWN, _c(col, 0.6), shade.call(p)])
			b.quad(Transform3D(), s[0], s[1], s[2], s[3], seed)
		for z: float in [z0, z1]:
			var o := Vector3(0, 0, -1.0 if z == z0 else 1.0)
			var s := []
			for p: Vector3 in [row[i][0], row[i + 1][0], Vector3(-back, row[i + 1][0].y, 0), Vector3(-back, row[i][0].y, 0)]:
				var w := p + Vector3(0, 0, z)
				s.append([w, o, _c(col, 0.6), shade.call(w)])
			b.quad(Transform3D(), s[0], s[1], s[2], s[3], seed)


# A leaf lying on y = 0, its root at x = r0, its tip at r1: half as wide as `half`, `high` at its rib, cupped beside it, n steps
# long, its rim and its tip a little under the ground.
static func _leaf(k: Dictionary, bucket: String, xf: Transform3D, r0: float, r1: float, half: float, high: float, n: int, col: Color, seed: float, curl := 0.0) -> void:
	var b := _b(k, bucket)
	var rows := []
	for i in n + 1:
		var u := float(i) / n
		var w := half * (sin(PI * pow(u, 0.72)) * 0.86 + 0.14 * (1.0 - u)) + 0.0004
		var lift := high * (0.55 + 0.45 * sin(PI * minf(u * 1.15, 1.0)) + curl * u * u) * (1.0 - 0.94 * u * u * u * u)   # (its tip comes down to the ground again)
		var x := lerpf(r0, r1, u)
		var l := []
		for e: Array in [[-1.0, 0.0, 1.0, 0.9], [-0.78, 0.8, 0.15, 0.1], [-0.36, 0.52, 0.9, 0.55], [0.0, 1.0, 0.0, 0.0], [0.36, 0.52, 0.9, 0.55], [0.78, 0.8, 0.15, 0.1], [1.0, 0.0, 1.0, 0.9]]:
			l.append([Vector3(x, lift * float(e[1]) - (0.003 if e[1] == 0.0 or i == n else 0.0), w * float(e[0])), e[2], e[3]])
		rows.append(l)
	var m: int = rows[0].size()
	var g := []
	for i in n + 1:
		var l := []
		for j in m:
			var du: Vector3 = (rows[mini(i + 1, n)][j][0] as Vector3) - rows[maxi(i - 1, 0)][j][0]
			var dv: Vector3 = (rows[i][mini(j + 1, m - 1)][0] as Vector3) - rows[i][maxi(j - 1, 0)][0]
			var nn := dv.cross(du).normalized()
			if nn.y < 0.0:
				nn = -nn
			l.append([rows[i][j][0], nn, _c(col, rows[i][j][1]), Vector2(rows[i][j][2], 0.0)])
		g.append(l)
	for i in n:
		for j in m - 1:
			for t: Array in [[g[i][j], g[i + 1][j], g[i + 1][j + 1]], [g[i][j], g[i + 1][j + 1], g[i][j + 1]]]:
				var up: Vector3 = ((t[1][0] as Vector3) - t[0][0]).cross((t[2][0] as Vector3) - t[0][0]).normalized()
				up *= signf(up.y)
				if up.dot((t[0][1] as Vector3) + t[1][1] + t[2][1]) < 0.1:   # (every one of them faces up)
					t = t.map(func(q: Array) -> Array: return [q[0], up, q[2], q[3]])
				b.tri(xf, t[0], t[1], t[2], seed)


# The basket: two cast standards on bowed legs with urns on them, five round bars bellied out between, cheeks, a grid under.
static func _basket(k: Dictionary) -> void:
	var I := "x_iron"
	var b := _b(k, I)
	for e: float in [-1.0, 1.0]:
		var z := e * 0.197
		_box(k, I, Vector3(0.043, 0.115, z - 0.0125), Vector3(0.068, 0.335, z + 0.0125), CAST, 0.3 + e * 0.1, {"r": 0.004, "seg": 1, "fade": 0.0, "cut": 1}, 1)
		SW._spin(b, _at(Vector3(0.0555, 0.335, z)), [[0.0145, 0.0], [0.0145, 0.005], [0.0065, 0.011], [0.0145, 0.026], [0.0135, 0.033], [0.008, 0.038], [0.0, 0.054]], 9, CAST.lightened(0.05), {"al": 0.4, "bev": 0.0})
		var leg := []
		for i in 5:
			var u := i / 4.0
			leg.append(Vector3(0.055 - 0.052 * sin(u * PI * 0.5) * u - 0.012 * sin(u * PI), 0.125 - 0.106 * u, z + e * 0.02 * u * u))
		SW._round(b, Transform3D(), leg, [0.0125, 0.012, 0.0095, 0.0085, 0.0095], 5, CAST, {"side": Vector3.BACK, "ends": [0, 1]})
		SW._spin(b, _at(Vector3(0.0, 0.0095, z + e * 0.02)), [[0.0165, 0.0], [0.018, 0.004], [0.012, 0.0105], [0.0, 0.013]], 8, CAST, {"al": 0.3, "bev": 0.0})
		SW._round(b, Transform3D(), [Vector3(0.225, 0.125, z), Vector3(0.225, 0.011, z)], 0.009, 5, CAST)
		# a cheek: a plate, its top edge swept down to the back
		var q := [Vector2(0.06, -0.12), Vector2(0.06, -0.31), Vector2(0.1, -0.312), Vector2(0.15, -0.29), Vector2(0.2, -0.3), Vector2(0.245, -0.33), Vector2(0.245, -0.12)]
		if e < 0.0:   # (its frame stands the other way up)
			for i in q.size():
				q[i] = Vector2(q[i].x, -q[i].y)
		SW._press(b, Transform3D(Basis(Vector3.RIGHT, Vector3.BACK * e, Vector3.DOWN) if e > 0.0 else Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0, 0, z)), SW._poly(q), [[0.0, -0.005, 0.0, 1.0, 0.6], [0.0, 0.004, 0.0, 0.3, 0.2], [0.002, 0.006, 0.6, 0.0, 0.0], [0.012, 0.006, 1.0, 0.5, 0.0], [0.014, 0.003, 1.5, 1.0, 0.6], [0.017, 0.003, 1.0, 1.0, 0.4]], CAST, {"foot": true})
	for i in 5:   # (the bars, the middle ones bellied furthest)
		var y := 0.137 + i * 0.0435
		var belly := 0.02 + 0.012 * sin(PI * i / 4.0)
		var way := []
		for j in 5:
			var t := j / 4.0 * 2.0 - 1.0
			way.append(Vector3(0.055 - belly * (1.0 - t * t), y, t * 0.19))
		SW._round(b, Transform3D(), way, 0.0072 if i in [0, 4] else 0.006, 5, _c(CAST, 0.5), {"side": Vector3.UP})
	for j in 6:
		var z := -0.15 + j * 0.06
		_box(k, I, Vector3(0.055, 0.122, z - 0.006), Vector3(0.24, 0.136, z + 0.006), CAST, 0.7, {"r": 0.002, "seg": 1, "fade": 0.0, "cut": 1, "ends": 0}, 0)
		_flat(k, I, [Vector3(0.0554, 0.1225, z - 0.0055), Vector3(0.0554, 0.1225, z + 0.0055), Vector3(0.0554, 0.1355, z + 0.0055), Vector3(0.0554, 0.1355, z - 0.0055)], Vector3.LEFT, CAST, 0.7, Vector3.UP)
	# the ash pan's front under it, a knob to pull it by
	_box(k, I, Vector3(0.062, 0.022, -0.155), Vector3(0.07, 0.1, 0.155), CAST.lightened(0.03), 0.8, {"r": 0.003, "seg": 1, "fade": 0.0, "cut": 1}, 2)
	SW._spin(_b(k, "sw_bronze"), SW._axis(Vector3(0.063, 0.062, 0.0), Vector3.LEFT), [[0.0055, 0.0], [0.0045, 0.01], [0.0115, 0.018], [0.0085, 0.027], [0.0, 0.029]], 9, BRASS, {"al": 0.4, "bev": 0.0, "foot": false})


# The fender on the hearth: a moulded plinth on ball feet, a pierced gallery, a rolled rail, a ball at each corner.
static func _fender(k: Dictionary) -> void:
	var B := "sw_bronze"
	var b := _b(k, B)
	var X := -0.352
	var Z := 0.488
	var y0 := 0.03
	var runs := [[Vector3(X, 0, -Z), Vector3(X, 0, Z), Vector3.LEFT], [Vector3(X, 0, -Z), Vector3(-0.056, 0, -Z), Vector3.FORWARD], [Vector3(X, 0, Z), Vector3(-0.056, 0, Z), Vector3.BACK]]
	# (sections as [out, up]; UV.x is dirt in this metal: none)
	var sweep := func(a: Vector3, c: Vector3, out: Vector3, prof: Array, col: Color) -> void:
		var t := {}
		_mould(t, B, a, c, out, Vector3.UP, prof, col, 0.3, {"closed": true})
		var s: SW.Bag = t[B]
		for i in s.v.size():
			s.u[i] = Vector2(0.12, 0.0)
		b.v.append_array(s.v)
		b.n.append_array(s.n)
		b.c.append_array(s.c)
		b.u.append_array(s.u)
		b.w.append_array(s.w)
	for r: Array in runs:
		var a: Vector3 = r[0]
		var c: Vector3 = r[1]
		var o: Vector3 = r[2]
		var d := (c - a).normalized()
		var e0 := a if o == Vector3.LEFT else a + d * 0.004
		sweep.call(e0, c, o, [[-0.006, y0 + 0.012, 0.8], [0.011, y0 + 0.012, 0.3], [0.0115, y0 + 0.02, 0.0], [0.007, y0 + 0.0235, 0.8], [0.0075, y0 + 0.028, 0.1], [0.004, y0 + 0.032, 0.5], [0.003, y0 + 0.04, 0.2], [-0.003, y0 + 0.04, 0.2], [-0.006, y0 + 0.03, 0.8]], BRASS)
		sweep.call(e0, c, o, [[-0.004, y0 + 0.083, 0.7], [0.004, y0 + 0.083, 0.7], [0.0075, y0 + 0.0865, 0.1], [0.008, y0 + 0.0915, 0.0], [0.005, y0 + 0.096, 0.0], [0.0, y0 + 0.0975, 0.0], [-0.005, y0 + 0.096, 0.0], [-0.008, y0 + 0.0915, 0.0], [-0.0075, y0 + 0.0865, 0.1]], BRASS.lightened(0.04))
		# the gallery: little arches, each with a drop in it
		var len := a.distance_to(c)
		var m := maxi(4, roundi(len / 0.06))
		for i in m:
			var p := a + d * (len * (i + 0.5) / m)
			var w := len / m * 0.5
			SW._round(b, Transform3D(), [p - d * w + Vector3.UP * (y0 + 0.039), p - d * w * 0.82 + Vector3.UP * (y0 + 0.069), p + Vector3.UP * (y0 + 0.085)], 0.003, 3, _c(BRASS, 0.3), {"side": o})
			SW._round(b, Transform3D(), [p + d * w + Vector3.UP * (y0 + 0.039), p + d * w * 0.82 + Vector3.UP * (y0 + 0.069), p + Vector3.UP * (y0 + 0.085)], 0.003, 3, _c(BRASS, 0.3), {"side": o})
			SW._spin(b, _at(p + Vector3.UP * (y0 + 0.039)), [[0.003, 0.0], [0.0075, 0.012], [0.0, 0.032]], 4, BRASS.darkened(0.05), {"al": 0.2, "bev": 0.0, "foot": false})
	for e: float in [-1.0, 1.0]:
		for x: float in [X, -0.075]:
			SW._spin(b, _at(Vector3(x, y0 - 0.0005, e * Z)), [[0.007, 0.0], [0.013, 0.005], [0.0115, 0.0105], [0.008, 0.0145]], 8, BRASS.darkened(0.08), {"al": 0.3, "cap": false, "foot": false, "bev": 0.0})
		SW._spin(b, _at(Vector3(X, y0 + 0.012, e * Z)), [[0.0125, 0.0], [0.0125, 0.03], [0.0078, 0.036], [0.0085, 0.07], [0.012, 0.079], [0.012, 0.087], [0.0058, 0.092], [0.0128, 0.102], [0.0148, 0.112], [0.0115, 0.121], [0.0, 0.126]], 8, BRASS, {"al": 0.35, "bev": 0.0, "foot": false})


# ---------------------------------------------------------------- 155: the ceiling roses

# A plaster rose on a ceiling (y = 0), hanging down: two moulded rims with a run of beads between, eight leaves and eight buds
# round a boss, a brass cup for the lamp's cord.
static func _rose(k: Dictionary, xf: Transform3D, col: Color) -> void:
	var S := "n_plaster"
	var t := xf * _at(Vector3.ZERO, Basis(Vector3.RIGHT, PI))   # (made face up)
	var b := _b(k, S)
	SW._press(b, t, SW._circle(0.26, 48), [[0.0, -0.002, 0.62, 0.8, 0.35], [0.0025, 0.008, 0.75, 0.0, 0.05], [0.012, 0.011, 1.0, 0.7, 0.35], [0.0165, 0.0165, 0.35, 0.1, 0.15], [0.0235, 0.0207, 1.0, 0.0, 0.0], [0.0335, 0.0115, 1.55, 0.9, 0.9], [0.0505, 0.0115, 0.7, 1.0, 0.9], [0.057, 0.0195, 0.85, 0.0, 0.0], [0.068, 0.0095, 1.6, 0.9, 0.7],
			[0.08, 0.0065, 1.05, 1.0, 0.3], [0.2, 0.011, 0.95, 1.0, 0.7]],
			col, {"seed": 0.2, "cap": false})
	for i in 22:   # (beads in the hollow between the rims)
		var a := TAU * i / 22.0
		SW._dome(b, t * _at(Vector3(cos(a) * 0.2178, 0.0105, sin(a) * 0.2178)), 0.0105, 0.0105, col, 5)
	for i in 8:
		var turn := t * _at(Vector3(0, 0.0075, 0), Basis(Vector3.UP, TAU * i / 8.0))
		_leaf(k, S, turn, 0.05, 0.183, 0.034, 0.0145, 4, col, 0.3, 0.5)
		var turn2 := t * _at(Vector3(0, 0.0072, 0), Basis(Vector3.UP, TAU * (i + 0.5) / 8.0))
		_leaf(k, S, turn2, 0.058, 0.178, 0.0125, 0.0095, 2, col, 0.31)
	SW._press(b, t, SW._circle(0.062, 26), [[0.0, 0.008, 0.55, 0.8, 0.7], [0.001, 0.0175, 0.65, 0.1, 0.1], [0.007, 0.0205, 1.0, 0.0, 0.0], [0.014, 0.0165, 1.4, 0.9, 0.8], [0.0175, 0.021, 0.4, 0.5, 0.2], [0.024, 0.0275, 0.75, 0.0, 0.0], [0.034, 0.0305, 0.95, 0.4, 0.0]], col, {"seed": 0.5, "cap": false})
	SW._spin(_b(k, "sw_bronze"), t * _at(Vector3(0, 0.0295, 0)), [[0.031, 0.0], [0.031, 0.003], [0.025, 0.009], [0.0085, 0.016], [0.0105, 0.0265], [0.0065, 0.034]], 14, BRASS, {"al": 0.4, "bev": 0.0, "foot": false})


static var _town := {}
static var _town_fine: ArrayMesh = null


# at: house_townhouse.gd's "stair" (see _stair), "paint" (the look's trim), "fires" [[side, floor, middle], ...] with "face" how
# far from the middle of the house the breasts' faces stand, "roses" the ceilings' lamps.
static func townhouse(root: Node3D, look: int, at: Dictionary) -> void:
	if not _town.has(look):
		var k := {}
		_stair(k, at["stair"], at["paint"])
		_town[look] = _mesh(k)
	if _town_fine == null:
		var one := {}
		_fireplace(one)
		var k := {}
		for f: Array in at["fires"]:
			var xf := Transform3D(Basis() if float(f[0]) > 0.0 else Basis(Vector3.UP, PI), Vector3(float(f[0]) * float(at["face"]), f[1], f[2]))
			for name: String in one:
				_copy(_b(k, name), one[name], xf)
		for p: Vector3 in at["roses"]:
			_rose(k, _at(p), Color("#f4efe4"))
		_town_fine = _mesh(k)
	_put(root, _town[look], _town_fine)


static func _copy(to: SW.Bag, from: SW.Bag, xf: Transform3D) -> void:
	for i in from.v.size():
		to.v.append(xf * from.v[i])
		to.n.append((xf.basis * from.n[i]).normalized())
	to.c.append_array(from.c)
	to.u.append_array(from.u)
	to.w.append_array(from.w)


# ---------------------------------------------------------------- 156: the barn's stairs

const TREAD := Color("#a07c54")
const OLD_PINE := Color("#86633f")
const HAY := Color("#c8a878")


# s: as _stair's. Treads housed in two strings with nothing between them, a rail on posts bolted to the open one; the space
# underneath (as solid as it always was) is a slatted hay crib.
static func _barn_stair(k: Dictionary, s: Dictionary) -> void:
	var T := "s_timber"
	var x0: float = s["x0"]
	var x1: float = s["x1"]
	var z0: float = s["z0"]
	var rise: float = s["rise"]
	var run: float = s["run"]
	var n: int = s["n"]
	var F: float = s["floor"]
	var F2: float = s["up"]
	var zt := z0 - run * n
	var noses := func(z: float) -> float: return F + rise * ((z0 - z) / run + 1.0)
	var rake := Vector3(0, rise, -run).normalized()
	var over := Vector3(0, run, rise).normalized()
	var th := 0.046
	for i in range(1, n + 1):
		var za := z0 - run * (i - 1)
		var top := F + rise * i
		var worn := func(p: Vector3) -> float:   # (pale and dished where the boots go)
			return 0.93 + 0.27 * exp(-pow((p.x - (x0 + x1) * 0.5) / 0.32, 2.0)) * smoothstep(za - 0.2, za, p.z)
		_board(k, T, _at(Vector3((x0 + x1) * 0.5, top - th * 0.5, za + 0.022 - (run + 0.022) * 0.5), Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)), x1 - x0 - 0.09, run + 0.022, th,
				TREAD.lightened(0.08 * _h(i, 0.2)).darkened(0.12 * _h(i, 0.3)), _h(i, 0.7), {"r": 0.011, "rough": 0.7, "bites": 0.2, "cut": 5, "fade": 0.03, "ends": 0 if i < n else 3, "shade": worn})   # (the top one stands clear of the strings)
	# the strings: planks cut plumb at the floor and level at the loft
	var up := 0.04
	var dn := 0.293
	var zc := z0 - (F2 - 0.003 - F - rise - up) / rise * run
	var zg := z0 - (dn - rise) / rise * run
	var o := Vector3(0, F, z0)
	var line := [Vector3(0, F, z0 + 0.03), Vector3(0, float(noses.call(z0 + 0.03)) + up, z0 + 0.03), Vector3(0, F2 - 0.003, zc), Vector3(0, F2 - 0.003, zt + 0.003), Vector3(0, float(noses.call(zt + 0.003)) - dn, zt + 0.003), Vector3(0, F, zg)]
	var pts := []
	for p: Vector3 in line:
		pts.append(Vector2((p - o).dot(rake), (p - o).dot(over)))
	for e: Array in [[x0 + 0.052, 0.31], [x1 - 0.002, 0.62]]:   # (the foot of each one's thickness; its good face looks left)
		var ring := SW._poly(pts, 0.16)
		var lie := Transform3D(Basis(rake, Vector3.LEFT, over), Vector3(e[0], F, z0))
		SW._press(_b(k, T), lie, ring, [[0.008, 0.0, 0.0, 0.1, 0.0], [0.0, 0.008, 0.3, 0.05, 0.0], [0.0, 0.02, 0.0, 0.3, 0.0]], OLD_PINE, {"seed": e[1], "metres": true, "cap": false, "foot": true})   # (its back edge, unchipped)
		SW._press(_b(k, T), lie, ring, [[0.0, 0.02, 0.0, 0.3, 0.0], [0.0, 0.049, 0.0, 0.3, 0.0], [0.0, 0.049, 0.5, 0.0, 0.0], [0.009, 0.058, 0.5, 0.0, 0.0],
				[0.009, 0.058, 1.0, 0.2, 0.0], [0.03, 0.058, 1.0, 1.0, 0.0]], OLD_PINE, {"seed": e[1], "metres": true, "chips": SW._chips(ring, e[1], 0.35, 0.1), "bev": 0.009, "top": 0.058, "last": 3})
	# the rail: posts bolted to the open string, a hand-smoothed top rail, a board halfway
	var px := x0 - 0.0485
	var zs := [z0 - 0.02, 2.02, 0.72, zt + 0.045]
	for i in 4:
		var z: float = zs[i]
		var y0: float = F if i == 0 else float(noses.call(z)) - 0.345
		var y1: float = float(noses.call(z)) + 0.865 + (0.09 if i == 0 or i == 3 else 0.0)
		_box(k, T, Vector3(px - 0.042, y0, z - 0.042), Vector3(px + 0.042, y1, z + 0.042), OLD_PINE.lightened(0.05 * _h(i, 0.4)), _h(i, 0.45), {"r": 0.008, "rough": 0.7, "bites": 0.15, "cut": 5, "fade": 0.014}, 1)
		for dy: float in [-0.21, -0.05]:
			var p := Vector3(px - 0.0425, float(noses.call(z)) + dy + (0.03 if i == 0 else 0.0), z + (0.012 if dy < -0.1 else -0.012))
			SW._spin(_b(k, "x_iron"), SW._axis(p, Vector3.LEFT), [[0.019, 0.0], [0.019, 0.003], [0.0115, 0.0032], [0.0105, 0.007], [0.006, 0.0105], [0.0, 0.0115]], 9, Color(0.24, 0.17, 0.13), {"al": 0.4, "bev": 0.0, "foot": false})
	var ra := Vector3(px, float(noses.call(z0 - 0.02)) + 0.89, z0 - 0.02)
	var rc := Vector3(px, float(noses.call(zt + 0.045)) + 0.89, zt + 0.045)
	_beam(k, T, ra, rc, over, 0.05, 0.074, TREAD.darkened(0.12), 0.53, {"r": 0.017, "rough": 0.3, "bites": 0.03, "cut": 9, "fade": 0.012, "bow": 0.002})
	_beam(k, T, Vector3(x0 + 0.008, float(noses.call(z0 + 0.02)) + 0.44, z0 + 0.02), Vector3(x0 + 0.008, float(noses.call(zt + 0.01)) + 0.44, zt + 0.01), over, 0.092, 0.026, OLD_PINE.lightened(0.04), 0.59, {"r": 0.005, "rough": 0.8, "bites": 0.12, "cut": 8, "fade": 0.012, "bow": 0.0015})
	for i in 4:
		for dy: float in [0.415, 0.455]:
			_nail(k, Vector3(x0 + 0.021, float(noses.call(zs[i])) + dy, float(zs[i]) + 0.012 * signf(dy - 0.43)), Vector3.RIGHT, 0.0048, 0.0025, Color(0.25, 0.16, 0.12), 5)
	# the crib under it: slats with daylight between, their tops up behind the string, on two rails; a post at the corner
	var slat := func(a: Vector3, c: Vector3, sd: float) -> void:
		_box(k, T, a, c, OLD_PINE.lightened(0.1 * _h(sd, 0.1)).darkened(0.12 * _h(sd, 0.9)), _h(sd, 0.33), {"r": 0.005, "rough": 0.8, "bites": 0.15, "cut": 3, "seg": 1, "fade": 0.0}, 1)
	var z := zt + 0.115
	var id := 0.0
	while true:
		id += 1.0
		var w := 0.1 + 0.028 * _h(id, 0.2)
		var yt := float(noses.call(z)) - dn + 0.015   # (up inside the string)
		if yt < F + 0.17:
			break
		slat.call(Vector3(x0 + 0.012, F, z), Vector3(x0 + 0.034, yt, z + w), id)
		z += w + 0.036 + 0.02 * _h(id, 0.5)
	var x := x0 + 0.12
	while x < x1 - 0.06:
		id += 1.0
		var w := minf(0.1 + 0.028 * _h(id, 0.2), x1 - 0.004 - x)
		slat.call(Vector3(x, F, zt + 0.012), Vector3(x + w, F2 - 0.41 + 0.0, zt + 0.034), id)
		x += w + 0.036 + 0.02 * _h(id, 0.5)
	_box(k, T, Vector3(x0 + 0.004, F, zt + 0.006), Vector3(x0 + 0.1, F2 - 0.4, zt + 0.102), OLD_PINE.darkened(0.1), 0.81, {"r": 0.008, "rough": 0.7, "bites": 0.15, "cut": 6}, 1)
	for y: float in [F + 0.3, F + 1.25]:
		var ze := z0 - (y + 0.08 + dn - F - rise) / rise * run
		_box(k, T, Vector3(x0 + 0.034, y - 0.045, zt + 0.1), Vector3(x0 + 0.07, y + 0.045, ze), OLD_PINE.darkened(0.12), y, {"r": 0.005, "cut": 4, "seg": 1, "fade": 0.0}, 2)
		_box(k, T, Vector3(x0 + 0.1, y - 0.045, zt + 0.034), Vector3(x1 - 0.004, y + 0.045, zt + 0.07), OLD_PINE.darkened(0.12), y + 0.2, {"r": 0.005, "cut": 2, "seg": 1, "fade": 0.0}, 0)
	_hay(k, x0 + 0.045, x1 - 0.01, zt + 0.045, z0 - 0.75, F, func(q: float) -> float: return float(noses.call(q)) - rise - 0.2)


# Loose hay pushed under the stairs: a lumpy heap that leans on the slats, stalks sticking out of it and through them.
static func _hay(k: Dictionary, x0: float, x1: float, z0: float, z1: float, F: float, roof: Callable) -> void:
	var b := _b(k, "s_stalk")
	var heap := _b(k, "n_plaster")
	var nx := 9
	var nz := 22
	var tall := func(x: float, z: float) -> float:
		var h := 1.25 * smoothstep(z1 + 0.1, z0 + 0.9, z) * (0.82 + 0.3 * _wave(z * 3.1, 0.4)) * (0.8 + 0.35 * _wave(x * 4.0 + z, 0.7)) + 0.13 * (_wave(z * 9.0 + x * 5.0, 0.2) - 0.5) + 0.07 * (_wave(x * 17.0 - z * 6.0, 0.9) - 0.5)
		return maxf(minf(h, float(roof.call(z)) - F - 0.03), 0.02)
	var at := func(i: int, j: int) -> Vector3:   # (i -1 and nx + 1: the heap's foot, straight down along the slats)
		var x := lerpf(x0, x1, clampf(float(i) / nx, 0.0, 1.0))
		var z := lerpf(z0, z1, clampf(float(j) / nz, 0.0, 1.0))
		return Vector3(x, F if i < 0 or i > nx or j < 0 or j > nz else F + float(tall.call(x, z)), z)
	var up := func(p: Vector3) -> Vector3:
		var d := 0.05
		return Vector3(float(tall.call(p.x - d, p.z)) - float(tall.call(p.x + d, p.z)), d * 2.0, float(tall.call(p.x, p.z - d)) - float(tall.call(p.x, p.z + d))).normalized()
	for i in range(-1, nx + 1):
		for j in range(-1, nz + 1):
			var aside := i < 0 or i >= nx
			var ahead := j < 0 or j >= nz
			if aside and ahead:
				continue
			var q := []
			for p: Vector3 in [at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)]:
				var n := Vector3(-1.0 if i < 0 else 1.0, 0.25, 0) if aside else (Vector3(0, 0.25, -1.0 if j < 0 else 1.0) if ahead else up.call(p) as Vector3)
				var uv := Vector2(p.z, p.y) if aside else (Vector2(p.x, p.y) if ahead else Vector2(p.x, p.z))
				q.append([p, n.normalized(), _c(HAY.darkened(0.3 * smoothstep(0.5, 0.0, p.y - F) if aside or ahead else 0.0), 1.0), Vector2(100.0, 0.0) + uv])
			heap.quad(Transform3D(), q[0], q[1], q[2], q[3], 0.37 if aside else (0.61 if ahead else 0.13))
	for i in 130:   # (stalks)
		var z := lerpf(z0 + 0.05, z1 - 0.1, pow(_h(i, 0.11), 1.3))
		var x := lerpf(x0, x1, _h(i, 0.12) * _h(i, 0.13))
		var h: float = tall.call(x, z)
		var p := Vector3(x, F + h - 0.02, z)
		var dir := Vector3(_h(i, 0.21) - 0.5, 0.15 + 0.5 * _h(i, 0.22), _h(i, 0.23) - 0.5)
		if i % 3 == 0:   # (out between the slats)
			p = Vector3(x0 + 0.01, F + h * _h(i, 0.24), z)
			dir = Vector3(-0.8, -0.35 + 0.5 * _h(i, 0.25), 0.7 * (_h(i, 0.26) - 0.5))
		dir = dir.normalized()
		var l := 0.09 + 0.13 * _h(i, 0.27)
		if i % 3 == 0:
			l *= 0.65
		var bend := Vector3(0, -0.03 * _h(i, 0.28), 0)
		SW._round(b, Transform3D(), [p, p + dir * l * 0.55, p + dir * l + bend], [0.0021, 0.0019, 0.0013], 3, _c(HAY.lightened(0.12 * _h(i, 0.29)), 1.0), {"side": Vector3.UP.cross(dir).normalized(), "seed": _h(i, 0.3)})
	for i in 26:   # (and a litter of them on the boards round about)
		var p := Vector3(x0 - 0.05 - 0.45 * pow(_h(i, 0.41), 1.6), F + 0.0025, lerpf(z0, z1 + 0.2, _h(i, 0.42)))
		var a := TAU * _h(i, 0.43)
		SW._round(b, Transform3D(), [p, p + Vector3(cos(a), 0.0, sin(a)) * (0.07 + 0.1 * _h(i, 0.44))], 0.0019, 3, _c(HAY.darkened(0.1 * _h(i, 0.45)), 1.0), {"side": Vector3.UP, "seed": _h(i, 0.46)})


# ---------------------------------------------------------------- 157, 158: the barn's door and window frames

const BARN_WHITE := Color("#e9e2d2")


# The joinery round an opening w wide from bot to top. fr: its middle at the wall's own middle (x along the wall, y up from the
# ground, z out of doors). half: half the wall's thickness. kind: "win" sill and apron; "door" a big doorway; "side" the
# back door: a stout lintel, plinths.
static func _opening(k: Dictionary, fr: Transform3D, w: float, bot: float, top: float, half: float, kind: String, seed: float) -> void:
	var N := "n_paint"
	var white := BARN_WHITE
	var hw := w * 0.5
	var lip := 0.012
	var fw := 0.14
	var id := [seed * 100.0]
	# a board between two corners of the opening's own space, its grain along g
	var put := func(p0: Vector3, p1: Vector3, g: int, o := {}) -> void:
		id[0] += 1.0
		var sd := _h(id[0], 0.37)
		var opt := {"r": 0.007, "rough": 0.8, "bites": 0.16, "fade": 0.014, "bow": 0.0012}
		opt.merge(o, true)
		var a := p0.min(p1)
		var s := (p1 - p0).abs()
		var bas: Basis = [Basis(), Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT), Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP)][g]
		_board(k, o.get("in", N), fr * Transform3D(bas, a + s * 0.5), s[g], [s.y, s.z, s.x][g], [s.z, s.x, s.y][g], (o.get("col", white) as Color).darkened(0.05 * _h(id[0], 0.6)), sd, opt)
	var nails := func(at: Vector3, out: float) -> void:
		_nail(k, fr * at, fr.basis * Vector3(0, 0, out), 0.0052, 0.0028, Color(0.27, 0.17, 0.12), 5)
	var tall := maxi(2, roundi((top - bot) / 0.42))
	var wide := maxi(2, roundi(w / 0.45))
	# the linings: through the wall, a finger into the opening
	var lz := half + 0.027
	var y0 := bot if kind == "win" else bot + 0.004
	for e: float in [-1.0, 1.0]:
		put.call(Vector3(e * (hw - lip), y0, -lz), Vector3(e * (hw + 0.012), top - lip + 0.002, lz), 1, {"cut": tall, "r": 0.005, "ends": 0, "seg": 1})
	put.call(Vector3(-hw - 0.012, top - lip, -lz), Vector3(hw + 0.012, top + 0.012, lz), 0, {"cut": wide, "r": 0.005, "ends": 0, "seg": 1})
	for s: float in [-1.0, 1.0]:   # (indoors, out of doors)
		var z0 := s * (half - 0.003)
		var z1 := s * (half + 0.046)
		var z2 := s * (half + 0.056)
		var foot := bot if kind == "win" else (bot + 0.002 if s < 0.0 else bot - 0.02)
		var head := top - 0.004
		for e: float in [-1.0, 1.0]:
			if kind == "side":   # (a plinth under each casing)
				put.call(Vector3(e * (hw + 0.002), foot, z0), Vector3(e * (hw + fw + 0.012), foot + 0.2, z2), 1, {"cut": 1})
				put.call(Vector3(e * (hw - 0.004 + 0.009), foot + 0.198, z0), Vector3(e * (hw + fw), head + 0.004, z1), 1, {"cut": tall})
			else:
				put.call(Vector3(e * (hw - 0.004), foot, z0), Vector3(e * (hw + fw), head + 0.004, z1), 1, {"cut": tall})
			for y: float in ([foot + 0.05, head - 0.05] if kind == "win" else [foot + 0.1, foot + 0.75, head - 0.6, head - 0.06]):
				for d: float in [0.035, 0.105]:
					nails.call(Vector3(e * (hw + d), y + 0.012 * (_h(y + d + e, seed) - 0.5), z1 if kind != "side" or y > foot + 0.2 else z2), s)
		# the head over them, a board or a lintel, longer than the casings are wide
		var hh := 0.118 if kind == "win" else 0.144
		if kind == "side":
			put.call(Vector3(-hw - fw - 0.045, head, z0), Vector3(hw + fw + 0.045, head + 0.165, s * (half + 0.066)), 0, {"cut": 4, "r": 0.012, "bites": 0.22})
			put.call(Vector3(-hw - fw - 0.07, head + 0.163, z0), Vector3(hw + fw + 0.07, head + 0.187, s * (half + 0.09)), 0, {"cut": 4, "r": 0.007})
			for e: float in [-1.0, 1.0]:   # (pegged down into the posts)
				for d: float in [0.03, 0.11]:
					SW._spin(_b(k, "s_timber"), fr * SW._axis(Vector3(e * (hw + d), head + 0.07 + 0.02 * _h(d + e, seed), s * (half + 0.065)), Vector3(0, 0, s)), [[0.0115, 0.0], [0.0108, 0.004], [0.007, 0.0068], [0.0, 0.0075]], 8, Color("#8b7355"), {"al": 0.4, "bev": 0.0, "foot": false})
		else:
			put.call(Vector3(-hw - fw - lip, head, z0), Vector3(hw + fw + lip, head + hh, z2), 0, {"cut": wide + 1, "r": 0.009})
			for e: float in [-1.0, 1.0]:
				for d: float in [0.03, 0.09]:
					nails.call(Vector3(e * (hw + fw * 0.5 + d * 0.4), head + d, z2), s)
			if kind == "win":   # (a drip board on it)
				put.call(Vector3(-hw - fw - 0.03, head + hh - 0.002, z0), Vector3(hw + fw + 0.03, head + hh + 0.026, s * (half + 0.08)), 0, {"cut": wide + 1, "r": 0.009})
		if kind == "win":   # an apron under the sill
			put.call(Vector3(-hw - fw + 0.01, bot - 0.122, z0), Vector3(hw + fw - 0.01, bot - 0.034, s * (half + 0.026)), 0, {"cut": wide})
	if kind == "win":
		# the sill, through the wall, its nose far out over the boards, its horns past the casings
		put.call(Vector3(-hw - 0.2, bot - 0.038, -half - 0.062), Vector3(hw + 0.2, bot + lip, half - 0.02), 0, {"cut": wide + 1, "r": 0.013, "bites": 0.25})
		put.call(Vector3(-hw - 0.2, bot - 0.05, half - 0.022), Vector3(hw + 0.2, bot + lip - 0.003, half + 0.188), 0, {"cut": wide + 1, "r": 0.015, "bites": 0.25})
	else:
		# a threshold worn hollow, bare oak
		var tread := func(p: Vector3) -> float:
			var q := fr.affine_inverse() * p
			return 0.92 + 0.3 * exp(-pow(q.x / (hw * 0.55), 2.0))
		put.call(Vector3(-hw - 0.004, 0.0, half - 0.01), Vector3(hw + 0.004, bot - 0.036, half + 0.03), 0, {"in": "s_timber", "col": Color("#7d654a"), "cut": maxi(4, wide + 2), "r": 0.006, "rough": 0.6, "ends": 0})
		put.call(Vector3(-hw - 0.004, bot - 0.04, -half - 0.055), Vector3(hw + 0.004, bot + 0.009, half + 0.075), 0, {"in": "s_timber", "col": Color("#93795a"), "cut": maxi(4, wide + 2), "r": 0.013, "rough": 0.6, "bites": 0.2, "fade": 0.03, "shade": tread})


# at: "openings" [[the middle of the wall under it, the way out of doors, width, bottom, top, kind], ...], "half" half the wall's
# thickness.
static func _barn_openings(k: Dictionary, at: Dictionary) -> void:
	var i := 0
	for e: Array in at["openings"]:
		i += 1
		_opening(k, Transform3D(Basis(Vector3.UP.cross(e[1]), Vector3.UP, e[1]), e[0]), e[2], e[3], e[4], at["half"], e[5], 0.13 * i)


static var _barn: ArrayMesh = null


# at: house_barn.gd's "stair" (see _stair), and its openings (see _barn_openings).
static func barn(root: Node3D, at: Dictionary) -> void:
	if _barn == null:
		var k := {}
		_barn_stair(k, at["stair"])
		_barn_openings(k, at)
		_barn = _mesh(k)
	_put(root, _barn, null)
