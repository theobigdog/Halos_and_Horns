# Edgings and world borders that turn a corner (Ted, Dec 21: "curved corner options when extending borders and edging...
# mitered corners... continuous", so nothing has to be pushed together by hand).
#
# A ground piece of a kind that runs (ground_block.gd EDGINGS, but for the foam and clouds) may carry
#   "bend": how far it turns along its length, in degrees (-360..360; + turns toward its own +z). Its length is size.x,
#           measured along the middle, so the radius is length / angle; "pos" is the middle of the run.
#   "cut":  [a, b], degrees: how far its -x and +x ends are cut off square (a mitre: two runs meeting at T degrees are
#           each cut T / 2). + leans the end's +z side toward +x.
# Left out, the piece is as it always was. A piece with either always runs along its own x, however short it is.
#
# How: every kind is still built as a straight run, by its own script. What comes out is then bent here, in one place:
# so a new kind of border bends without knowing it. The run is divided into SECTIONS (a line across it every STEP
# degrees, and where a cut begins); between two of them everything is moved in a straight line. The solid shape is one
# convex block per section, sharing whole faces, on the very same lines: what you see is what you bump into.
extends RefCounted

const STEP := 6.0            # degrees a section turns
const MOST_BEND := 360.0
const MOST_CUT := 60.0       # (a corner of 120 degrees)
const ROOM := 0.1            # m: the inside of a curve never comes closer than this to its centre
const BLOCKS := ["edge_stone", "edge_quartz"]   # laid as long blocks end to end: cut and bent, not just turned


static func bends(p: Dictionary) -> bool:
	return p.has("bend") or p.has("cut")


# ---- the shape ----

# The most a run this long and thick can turn (degrees).
static func most(length: float, thick: float) -> float:
	return minf(MOST_BEND, rad_to_deg(length / (thick * 0.5 + ROOM)))


static func least_radius(thick: float) -> float:
	return thick * 0.5 + ROOM


# How much of the run an end's cut is spread over.
static func _ease(length: float, thick: float, both: bool) -> float:
	return minf(length * (0.5 if both else 1.0), maxf(thick * 4.0, 0.3))


# [bend, cut a, cut b] that this length and thickness can really have.
static func fit(length: float, thick: float, bend: float, a: float, b: float) -> Array:
	bend = clampf(bend, -most(length, thick), most(length, thick))
	var d := _ease(length, thick, a != 0.0 and b != 0.0)
	var inner := 1.0 - absf(deg_to_rad(bend)) / length * thick * 0.5   # (the inside of a curve is shorter)
	var lim := minf(MOST_CUT, rad_to_deg(atan(0.9 * d * inner / (thick * 0.5))))
	return [bend, clampf(a, -lim, lim), clampf(b, -lim, lim)]


# The lines across the run: [[s, C, D, turn], ...] with s metres along (-length/2 .. length/2), C the middle of the run
# there and D what one metre toward +z adds (both Vector2(x, z) in the piece's own space), turn in radians.
static func sections(length: float, thick: float, bend := 0.0, a := 0.0, b := 0.0) -> Array:
	var f := fit(length, thick, bend, a, b)
	bend = f[0]
	var ta := tan(deg_to_rad(f[1]))
	var tb := tan(deg_to_rad(f[2]))
	var half := length * 0.5
	var at := []
	var n := maxi(1, ceili(absf(bend) / STEP - 0.001))
	for i in n + 1:
		at.append(-half + length * i / n)
	var d := _ease(length, thick, ta != 0.0 and tb != 0.0)
	for extra in ([-half + d] if ta != 0.0 else []) + ([half - d] if tb != 0.0 else []):
		if at.all(func(s): return absf(s - extra) > 0.02):
			at.append(extra)
	at.sort()
	var k := deg_to_rad(bend) / length
	var out := []
	for s: float in at:
		var lean := ta * clampf(1.0 - (s + half) / d, 0.0, 1.0) + tb * clampf(1.0 - (half - s) / d, 0.0, 1.0)
		var turn := k * s
		out.append([s, middle(k, s), Vector2(-sin(turn), cos(turn)) + Vector2(cos(turn), sin(turn)) * lean, turn])
	return out


# The middle of the run `s` metres along.
static func middle(k: float, s: float) -> Vector2:
	if absf(k * s) < 0.00001:
		return Vector2(s, 0.0)
	return Vector2(sin(k * s) / k, (1.0 - cos(k * s)) / k)


static func of(p: Dictionary) -> Array:
	var a: Array = p.get("size", [4.0, 0.3, 4.0])
	var c: Array = p.get("cut", [0.0, 0.0])
	return sections(float(a[0]), float(a[2]), float(p.get("bend", 0.0)), float(c[0]), float(c[1]))


# An end of the run (side -1 or 1) in the piece's own space: [where (x, z), which way it runs on, radians].
static func end(p: Dictionary, side: float) -> Array:
	var length := float(p["size"][0])
	var k := deg_to_rad(float(p.get("bend", 0.0))) / length
	var turn := k * length * 0.5 * side
	return [middle(k, length * 0.5 * side), turn + (0.0 if side > 0.0 else PI)]


# Where the next length goes that carries on from an end of `p` (side -1 or 1), `kink` degrees round from the way p runs
# there (+ turns its x toward p's +z): [its position, its basis], in the map. It joins by its opposite end, so its
# front (+z) stays on the same side as p's.
static func onward(p: Dictionary, xf: Transform3D, side: float, length: float, bend: float, kink := 0.0) -> Array:
	var own := float(p["size"][0])
	var k0 := deg_to_rad(float(p.get("bend", 0.0))) / own
	var join := middle(k0, own * 0.5 * side)
	var turn := k0 * own * 0.5 * side + deg_to_rad(kink) + deg_to_rad(bend) * 0.5 * side
	var to_mid := middle(deg_to_rad(bend) / length, -length * 0.5 * side).rotated(turn)
	var at := join - to_mid
	return [xf * Vector3(at.x, 0.0, at.y), xf.basis * Basis(Vector3.UP, -turn)]


# Its outline seen from above, in its own space: once round, Vector2(x, z).
static func outline(p: Dictionary) -> PackedVector2Array:
	var half := float(p["size"][2]) * 0.5
	var out := PackedVector2Array()
	var secs := of(p)
	for s in secs:
		out.append(s[1] + s[2] * half)
	secs.reverse()
	for s in secs:
		out.append(s[1] - s[2] * half)
	return out


# The box round it (x, z) in its own space.
static func bounds(p: Dictionary) -> Rect2:
	var pts := outline(p)
	var r := Rect2(pts[0], Vector2.ZERO)
	for q in pts:
		r = r.expand(q)
	return r


# Is this point (own space, x and z) on it, at least `margin` in from its sides?
static func covers(p: Dictionary, at: Vector2, margin := 0.0) -> bool:
	var half := float(p["size"][2]) * 0.5 - margin
	if half <= 0.0:
		return false
	var secs := of(p)
	for i in secs.size() - 1:
		var a: Array = secs[i]
		var b: Array = secs[i + 1]
		if Geometry2D.is_point_in_polygon(at, PackedVector2Array([a[1] + a[2] * half, b[1] + b[2] * half, b[1] - b[2] * half, a[1] - a[2] * half])):
			return true
	return false


# Circles random props keep off (world_border.gd keep_clear, along the bend).
static func keep_clear(p: Dictionary, xf: Transform3D) -> Array:
	var out := []
	var thick := float(p["size"][2])
	var length := float(p["size"][0])
	var k := deg_to_rad(float(p.get("bend", 0.0))) / length
	var n := maxi(1, ceili(length / maxf(thick, 1.2)))
	for i in n + 1:
		var m := middle(k, -length * 0.5 + length * i / n)
		var at := xf * Vector3(m.x, 0.0, m.y)
		out.append([Vector2(at.x, at.z), thick * 0.5 + 0.9])
	return out


# The solid shapes: one block per section, whole faces shared.
static func shapes(secs: Array, tall: float, thick: float) -> Array:
	var out := []
	var h := thick * 0.5
	for i in secs.size() - 1:
		var pts := PackedVector3Array()
		for s in [secs[i], secs[i + 1]]:
			for side in [-h, h]:
				var q: Vector2 = s[1] + s[2] * side
				pts.append(Vector3(q.x, 0.0, q.y))
				pts.append(Vector3(q.x, tall, q.y))
		var c := ConvexPolygonShape3D.new()
		c.points = pts
		out.append(c)
	return out


# ---- bending what was built straight ----

class Warp:
	var s := PackedFloat32Array()
	var c := PackedVector2Array()
	var d := PackedVector2Array()
	var turn := PackedFloat32Array()
	var last := 0
	func _init(secs: Array) -> void:
		for q in secs:
			s.append(q[0])
			c.append(q[1])
			d.append(q[2])
			turn.append(q[3])
		last = s.size() - 2

	func seg(x: float) -> int:
		return clampi(s.bsearch(x, false) - 1, 0, last)

	# Where a point of the straight run ends up, on section `i`'s straight line (past the ends: straight on).
	func at(i: int, x: float, z: float) -> Vector2:
		if x < s[0]:
			return c[0] + d[0] * z + Vector2(cos(turn[0]), sin(turn[0])) * (x - s[0])
		if x > s[last + 1]:
			return c[last + 1] + d[last + 1] * z + Vector2(cos(turn[last + 1]), sin(turn[last + 1])) * (x - s[last + 1])
		var t := (x - s[i]) / (s[i + 1] - s[i])
		return (c[i] + d[i] * z).lerp(c[i + 1] + d[i + 1] * z, t)

	func p3(v: Vector3) -> Vector3:
		var q := at(seg(v.x), v.x, v.z)
		return Vector3(q.x, v.y, q.y)

	# How things a little way round (x, z) turn and stretch: what a step along x and one along z become.
	func jac(x: float, z: float, hx: float, hz: float) -> Array:
		hx = maxf(hx, 0.004)
		hz = maxf(hz, 0.004)
		var jx := (at(seg(x + hx), x + hx, z) - at(seg(x - hx), x - hx, z)) / (2.0 * hx)
		var i := seg(x)
		return [jx, (at(i, x, z + hz) - at(i, x, z - hz)) / (2.0 * hz)]


# The parts a straight run is made of (ground_block.gd _add_parts), bent to these sections. The straight ones are left
# as they are: the meshes are shared.
static func warp_parts(kind: String, parts: Array, secs: Array) -> Array:
	var w := Warp.new(secs)
	var out := []
	for e: Array in parts:
		if e[0] is String:     # (what a row of houses is solid as: border_solids.gd bends it)
			out.append(e)
		elif e[0] is MultiMesh:
			var mm: MultiMesh = e[0]
			var made = _warp_multi(kind, mm, w)
			if made is ArrayMesh:
				out.append([made, _own_grain(e[1]), e[2], Transform3D.IDENTITY])
			else:
				var item := e.duplicate()
				item[0] = made
				out.append(item)
		else:
			var item := e.duplicate()
			item[0] = _warp_mesh(e[0], e[3], w)
			item[3] = Transform3D.IDENTITY
			out.append(item)
	return out


# A stone or timber grain that is measured on the unit block it was drawn for, for blocks now at their real size.
static func _own_grain(m: Material) -> Material:
	if not m is StandardMaterial3D or not (m as StandardMaterial3D).uv1_triplanar:
		return m
	return load("res://scripts/ground_block.gd")._edge_mat("stone_long")


static func _warp_multi(kind: String, mm: MultiMesh, w: Warp):
	var buf: PackedFloat32Array = load("res://scripts/multi_fill.gd").numbers(mm)      # (one read, one write: a round builds its pieces on a worker thread)
	var n := mm.instance_count
	if buf.is_empty() or n == 0:
		return mm             # (nothing is drawn: a headless run)
	var stride := buf.size() / n
	var box := mm.mesh.get_aabb()
	var mid := box.get_center()
	var hb := box.size * 0.5
	var is_box := mm.mesh is BoxMesh
	var faces := mm.mesh.get_faces().size() / 3 if n < 400 else 0
	if n <= 2 and faces > 40 or kind in BLOCKS and faces > 0 and faces <= 18:
		return _bake(mm, buf, stride, w)
	var out := PackedFloat32Array()
	if not is_box:
		out = buf.duplicate()
	for i in n:
		var o := i * stride
		var b := Basis(Vector3(buf[o], buf[o + 4], buf[o + 8]), Vector3(buf[o + 1], buf[o + 5], buf[o + 9]), Vector3(buf[o + 2], buf[o + 6], buf[o + 10]))
		var at := Vector3(buf[o + 3], buf[o + 7], buf[o + 11]) + b * mid
		var hx := absf(b.x.x) * hb.x + absf(b.y.x) * hb.y + absf(b.z.x) * hb.z
		var hz := absf(b.x.z) * hb.x + absf(b.y.z) * hb.y + absf(b.z.z) * hb.z
		if is_box:
			# a long rail becomes a length for each section it crosses
			var cuts := [at.x - hx]
			if hx > 0.15:
				for s in w.s:
					if s > at.x - hx + 0.002 and s < at.x + hx - 0.002:
						cuts.append(s)
			cuts.append(at.x + hx)
			for j in cuts.size() - 1:
				var share: float = (cuts[j + 1] - cuts[j]) / maxf(2.0 * hx, 0.0001)
				var cx: float = (cuts[j] + cuts[j + 1]) * 0.5
				var bb := b if cuts.size() == 2 else Basis(b.x * share, b.y, b.z)
				_put(out, w, bb, Vector3(cx, at.y, at.z), mid, hx * share, hz)
				out.append_array(buf.slice(o + 12, o + stride))
			continue
		var q := PackedFloat32Array()
		_put(q, w, b, at, mid, hx, hz)
		for j in 12:
			out[o + j] = q[j]
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = mm.use_colors
	m.use_custom_data = mm.use_custom_data
	m.mesh = mm.mesh
	m.instance_count = out.size() / stride
	m.buffer = out
	return m


static func _put(out: PackedFloat32Array, w: Warp, b: Basis, at: Vector3, mid: Vector3, hx: float, hz: float) -> void:
	var j := w.jac(at.x, at.z, hx, hz)
	var jx: Vector2 = j[0]
	var jz: Vector2 = j[1]
	var nb := Basis(Vector3(jx.x * b.x.x + jz.x * b.x.z, b.x.y, jx.y * b.x.x + jz.y * b.x.z),
			Vector3(jx.x * b.y.x + jz.x * b.y.z, b.y.y, jx.y * b.y.x + jz.y * b.y.z),
			Vector3(jx.x * b.z.x + jz.x * b.z.z, b.z.y, jx.y * b.z.x + jz.y * b.z.z))
	var c := (w.p3(Vector3(at.x - hx, at.y, at.z)) + w.p3(Vector3(at.x + hx, at.y, at.z))) * 0.5 if hx > 0.05 else w.p3(at)
	var o := c - nb * mid
	out.append_array(PackedFloat32Array([nb.x.x, nb.y.x, nb.z.x, o.x, nb.x.y, nb.y.y, nb.z.y, o.y, nb.x.z, nb.y.z, nb.z.z, o.z]))


# A few big pieces (kerb stones, marble blocks, a bramble's one long stem) as one mesh, then bent.
static func _bake(mm: MultiMesh, buf: PackedFloat32Array, stride: int, w: Warp) -> ArrayMesh:
	var src := mm.mesh.surface_get_arrays(0)
	var sv: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var sn: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var sc = src[Mesh.ARRAY_COLOR]
	var si = src[Mesh.ARRAY_INDEX]
	var suv = src[Mesh.ARRAY_TEX_UV]      # (a flower's petals are cut out by them)
	var suv2 = src[Mesh.ARRAY_TEX_UV2]
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for i in mm.instance_count:
		var o := i * stride
		var t := Transform3D(Basis(Vector3(buf[o], buf[o + 4], buf[o + 8]), Vector3(buf[o + 1], buf[o + 5], buf[o + 9]), Vector3(buf[o + 2], buf[o + 6], buf[o + 10])),
				Vector3(buf[o + 3], buf[o + 7], buf[o + 11]))
		var nb := t.basis.inverse().transposed()
		var tint := Color(buf[o + 12], buf[o + 13], buf[o + 14], buf[o + 15]) if mm.use_colors else Color.WHITE
		var from := v.size()
		v.append_array(t * sv)
		if suv != null:
			uv.append_array(suv)
		if suv2 != null:
			uv2.append_array(suv2)
		for j in sn.size():
			nr.append((nb * sn[j]).normalized())
			col.append(tint * (sc[j] if sc != null and sc.size() > j else Color.WHITE))
		if si != null and si.size() > 0:
			for j in si:
				idx.append(from + j)
		else:
			for j in sv.size():
				idx.append(from + j)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	if uv.size() == v.size():
		arr[Mesh.ARRAY_TEX_UV] = uv
	if uv2.size() == v.size():
		arr[Mesh.ARRAY_TEX_UV2] = uv2
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _warp_arrays(arr, w))
	return out


static func _warp_mesh(mesh: Mesh, xf: Transform3D, w: Warp) -> ArrayMesh:
	var out := ArrayMesh.new()
	for si in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(si)
		if a.is_empty() or a[Mesh.ARRAY_VERTEX] == null or a[Mesh.ARRAY_VERTEX].is_empty():
			continue
		if not xf.is_equal_approx(Transform3D.IDENTITY):
			a[Mesh.ARRAY_VERTEX] = xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			if a[Mesh.ARRAY_NORMAL] != null:
				a[Mesh.ARRAY_NORMAL] = Transform3D(xf.basis.orthonormalized(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _warp_arrays(a, w))
	return out


# One surface: every triangle that crosses a section line is cut along it, then every corner is moved.
static func _warp_arrays(a: Array, w: Warp) -> Array:
	var v: PackedVector3Array = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var count := v.size()
	var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL].duplicate() if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var col: PackedColorArray = a[Mesh.ARRAY_COLOR].duplicate() if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV].duplicate() if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
	var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2].duplicate() if a[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
	var has_n := nr.size() == count
	var has_c := col.size() == count
	var has_uv := uv.size() == count
	var has_uv2 := uv2.size() == count
	var idx := PackedInt32Array()
	if a[Mesh.ARRAY_INDEX] != null and not a[Mesh.ARRAY_INDEX].is_empty():
		idx = a[Mesh.ARRAY_INDEX]
	else:
		idx.resize(count)
		for i in count:
			idx[i] = i
	var seg := PackedInt32Array()
	seg.resize(count)
	for i in count:
		seg[i] = w.seg(v[i].x)
	var out := PackedInt32Array()
	if w.last == 0:
		out = idx
	else:
		var made := {}   # (lower corner, higher corner, line) -> the corner cut there, shared by both triangles on that edge
		for t in range(0, idx.size(), 3):
			var i0 := idx[t]
			var i1 := idx[t + 1]
			var i2 := idx[t + 2]
			var lo := mini(seg[i0], mini(seg[i1], seg[i2]))
			var hi := maxi(seg[i0], maxi(seg[i1], seg[i2]))
			if lo == hi:
				out.append(i0)
				out.append(i1)
				out.append(i2)
				continue
			var rest := [i0, i1, i2]
			for line in range(lo + 1, hi + 1):
				var x := w.s[line]
				var left := []
				var right := []
				for j in rest.size():
					var p: int = rest[j]
					var q: int = rest[(j + 1) % rest.size()]
					var dp := v[p].x - x
					var dq := v[q].x - x
					if dp <= 0.0001:
						left.append(p)
					if dp >= -0.0001:
						right.append(p)
					if (dp < -0.0001 and dq > 0.0001) or (dp > 0.0001 and dq < -0.0001):
						var key := Vector3i(mini(p, q), maxi(p, q), line)
						var m: int = made.get(key, -1)
						if m < 0:
							var ka := key.x
							var kb := key.y
							var f := (x - v[ka].x) / (v[kb].x - v[ka].x)
							m = v.size()
							made[key] = m
							var nv := v[ka].lerp(v[kb], f)
							nv.x = x
							v.append(nv)
							if has_n:
								nr.append(nr[ka].lerp(nr[kb], f).normalized())
							if has_c:
								col.append(col[ka].lerp(col[kb], f))
							if has_uv:
								uv.append(uv[ka].lerp(uv[kb], f))
							if has_uv2:
								uv2.append(uv2[ka].lerp(uv2[kb], f))
							seg.append(line)
						left.append(m)
						right.append(m)
				for j in range(1, left.size() - 1):
					out.append(left[0])
					out.append(left[j])
					out.append(left[j + 1])
				rest = right
				if rest.size() < 3:
					break
			for j in range(1, rest.size() - 1):
				out.append(rest[0])
				out.append(rest[j])
				out.append(rest[j + 1])
	# how far along the run each corner was, for shaders that lay stones along a face (world_border*.gd: "bent run")
	var along := PackedVector2Array()
	if not has_uv2:
		along.resize(v.size())
	for i in v.size():
		var p := v[i]
		var j := seg[i]
		if not has_uv2:
			along[i] = Vector2(p.z if has_n and absf(nr[i].x) > 0.75 else p.x, 1.0)
		var q := w.at(j, p.x, p.z)
		v[i] = Vector3(q.x, p.y, q.y)
		if has_n:
			var f := clampf((p.x - w.s[j]) / (w.s[j + 1] - w.s[j]), 0.0, 1.0)
			var turn := lerpf(w.turn[j], w.turn[j + 1], f)
			var n := nr[i]
			var cs := cos(turn)
			var sn := sin(turn)
			nr[i] = Vector3(n.x * cs - n.z * sn, n.y, n.x * sn + n.z * cs)
	var res := []
	res.resize(Mesh.ARRAY_MAX)
	res[Mesh.ARRAY_VERTEX] = v
	if has_n:
		res[Mesh.ARRAY_NORMAL] = nr
	if has_c:
		res[Mesh.ARRAY_COLOR] = col
	if has_uv:
		res[Mesh.ARRAY_TEX_UV] = uv
	res[Mesh.ARRAY_TEX_UV2] = uv2 if has_uv2 else along
	res[Mesh.ARRAY_INDEX] = out
	return res
