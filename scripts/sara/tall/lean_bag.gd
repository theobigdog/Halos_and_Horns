# A bag of triangles (tall_kit.gd Bag) for pieces with a lot of small detail: what it builds carries its own simpler versions
# for further away, and tiny round things cost next to nothing.
#
#   THE SIMPLER VERSIONS are index lists over the same points (Mesh "lods"): every second or fourth ring of a tube, every
#   second row of a petal. The engine picks one by how big the piece's error would be on the screen (under a pixel), so a
#   change is never seen, in any view, and there are no extra nodes for anything to measure. finish(e1, e2): how far off
#   (in the mesh's own meters: a body is drawn at about six tenths of that) the two versions are.
#   ROUND BEADS (`bead`) are a flat eight-sided face the shader turns to the eye and shades as a ball: 6 triangles. THIN WIRES
#   (`wire`) are a ribbon it turns to the eye and shades as a tube: 2 a piece. Their shader needs FACING (below).
#   HINGES (`hinge`): [point, axis, amount, kind, phase] for the points added after it, in CUSTOM1 and CUSTOM2.
#   LIGHTS (`spark`): one triangle round a square of UV 0..1, for shaders that draw a soft spot in it.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")


class Bag extends K.Bag:
	var c1 := PackedFloat32Array()
	var c2 := PackedFloat32Array()
	var mot := []
	var moves := false                  # give it CUSTOM1 and CUSTOM2 at all
	var own0 := PackedVector3Array()    # what CUSTOM0.xyz is to hold in place of the point itself (one for every point, or none)
	var _nets := [PackedInt32Array(), PackedInt32Array()]    # the simpler versions' triangles, not turned right yet
	var _gone: Array[Vector2i] = []     # what of idx the full version leaves out again
	var _kept := [PackedInt32Array(), PackedInt32Array()]    # ...and those that are the same in all

	func add(p: Vector3, t := Vector2.ZERO, t2 := Vector2.ZERO) -> int:
		if moves:
			if mot.is_empty():
				c1.append_array([0.0, 0.0, 0.0, 0.0])
				c2.append_array([0.0, 1.0, 0.0, 0.0])
			else:
				var h: Vector3 = mot[0]
				var a: Vector3 = mot[1]
				c1.append_array([h.x, h.y, h.z, float(mot[2])])
				c2.append_array([a.x, a.y, a.z, float(mot[3]) + clampf(fposmod(float(mot[4]), 1.0), 0.0, 0.99)])
		return super.add(p, t, t2)

	func hinge(p: Vector3, axis: Vector3, amount: float, kind: int, phase: float) -> void:
		mot = [p, axis.normalized(), amount, kind, phase]

	func still() -> void:
		mot = []

	# ---------------- shapes that thin out ----------------

	# step: a number, or the very ones to keep (a flat lock's edges and one between them, above and below)
	static func _steps(n: int, step) -> PackedInt32Array:
		var out := PackedInt32Array()
		if step is Array:
			out.append_array(step)
			out.append(n)
			return out
		var i := 0
		while i < n:
			out.append(i)
			i += step
		out.append(n)
		return out

	# The simpler versions of a net of `nr` rows of `nc` points from `base` on. thin: [[every nth row, every nth column] near,
	# the same far] ([] = not there at all). wrap: the rows are closed; `seam` the first of the copies of column 0 (-1: none).
	func net(base: int, nr: int, nc: int, wrap: bool, thin: Array, seam := -1) -> void:
		for l in 2:
			var t: Array = thin[l]
			if t.is_empty():
				continue
			var rows := _steps(nr - 1, t[0])
			var cols := _steps(nc if wrap else nc - 1, t[1])
			var to: PackedInt32Array = _nets[l]
			for i in rows.size() - 1:
				for j in cols.size() - 1:
					var q := []
					for e: Vector2i in [Vector2i(rows[i], cols[j]), Vector2i(rows[i], cols[j + 1]), Vector2i(rows[i + 1], cols[j + 1]), Vector2i(rows[i + 1], cols[j])]:
						q.append(base + e.x * nc + e.y if e.y < nc else (seam + e.x if seam >= 0 else base + e.x * nc))
					to.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
			_nets[l] = to

	# A tube (Bag.tube with a seam) and its simpler versions; its ends are only closed near by.
	func pipe(rings: Array, thin: Array, caps := false, uv2s := []) -> void:
		var base := v.size()
		var n: int = rings[0].size()
		group()
		tube(rings, caps, uv2s, true)
		net(base, rings.size(), n, true, thin, base + rings.size() * n)

	# A spike: rings and a point. thin: [the rings kept, every nth column] near, the same far.
	func spike(rings: Array, tip: Vector3, thin: Array) -> void:
		var base := v.size()
		var n: int = rings[0].size()
		group()
		tube(rings, false)
		var at := add(tip, Vector2(0.5, 1.0))
		# (the rings' UV.y ends short of the point's)
		for i in rings.size():
			for j in n:
				uv[base + i * n + j].y = float(i) / rings.size()
		var last := base + (rings.size() - 1) * n
		var mid := Vector3.ZERO
		for p: Vector3 in rings[-1]:
			mid += p / n
		for j in n:
			var a := last + j
			var b := last + (j + 1) % n
			tri(a, b, at, (v[a] + v[b]) * 0.5 - mid)
		for l in 2:
			var rows: Array = thin[l][0]
			var cols := _steps(n, thin[l][1])
			var to: PackedInt32Array = _nets[l]
			for j in cols.size() - 1:
				var c0 := cols[j] % n
				var c1 := cols[j + 1] % n
				for i in rows.size() - 1:
					var r0: int = base + int(rows[i]) * n
					var r1: int = base + int(rows[i + 1]) * n
					to.append_array([r0 + c0, r0 + c1, r1 + c1, r0 + c0, r1 + c1, r1 + c0])
				var e: int = base + int(rows[-1]) * n
				to.append_array([e + c0, e + c1, at])
			_nets[l] = to

	# A ring of wire (a chain's link, a hoop) round c in the plane of ax and ay: radius R1 along ax, R2 along ay, the wire r thick.
	func loop(c: Vector3, ax: Vector3, ay: Vector3, R1: float, R2: float, r: float, n: int, m: int, thin: Array) -> void:
		var nrm := ax.cross(ay).normalized()
		var rings := []
		for i in n + 1:
			var a := TAU * float(i % n) / n
			var o := ax * cos(a) * R1 + ay * sin(a) * R2
			var d := o.normalized()
			var ring := []
			for j in m:
				# (half a step round: with only two of four left it is a strip on the slant, seen from the side and from the front)
				var bb := TAU * (j + 0.5) / m
				ring.append(c + o + nrm * cos(bb) * r + d * sin(bb) * r)
			rings.append(ring)
		pipe(rings, thin)

	# A leaf, petal or wing: f(u, v) -> a point (u 0 root .. 1 tip, v 0..1 across), nu by nv.
	func sheet(nu: int, nv: int, f: Callable, thin: Array, seg := 0.0) -> void:
		var base := v.size()
		group()
		var up := 0.0
		for i in nu + 1:
			for j in nv + 1:
				add(f.call(float(i) / nu, float(j) / nv), Vector2(float(j) / nv, float(i) / nu), Vector2(seg, 0))
		var n := nv + 1
		for i in nu:
			for j in nv:
				var a := base + i * n + j
				up += (v[a + n + 1] - v[a]).cross(v[a + 1] - v[a]).y
		for i in nu:
			for j in nv:
				var a := base + i * n + j
				idx.append_array([a, a + 1, a + n + 1, a, a + n + 1, a + n] if up >= 0.0 else [a, a + n + 1, a + 1, a, a + n, a + n + 1])
		net(base, nu + 1, n, false, thin)

	# Everything added to `idx` from `from` on is the same in the simpler versions (near, far).
	func keep(from: int, near := true, far := true) -> void:
		var part_: PackedInt32Array = idx.slice(from)
		for l in 2:
			if [near, far][l]:
				var k: PackedInt32Array = _kept[l]
				k.append_array(part_)
				_kept[l] = k

	# Everything added to `idx` from `from` on is only there in the simpler versions (its `thin` says how).
	func only_far(from: int) -> void:
		_gone.append(Vector2i(from, idx.size()))

	# ---------------- what turns to the eye ----------------

	# A ball: UV its corner (-1..1, y up), UV2.x its radius, UV2.y 0. The far version may leave it out.
	func bead(p: Vector3, r: float, far := true) -> void:
		group()
		var b := v.size()
		for i in 8:
			var a := TAU * (i + 0.5) / 8.0
			add(p, Vector2(cos(a), sin(a)) * 1.05, Vector2(r, 0.0))
		for i in range(1, 7):
			idx.append_array([b, b + i + 1, b + i])
		# (further off a square will do)
		var sq := PackedInt32Array([b, b + 4, b + 2, b, b + 6, b + 4])
		for l in (2 if far else 1):
			var k: PackedInt32Array = _kept[l]
			k.append_array(sq)
			_kept[l] = k

	# A wire along `path`, r thick: UV.x across it (-1..1), UV.y along; UV2 (r, 1); its direction in COLOR.
	func wire(path: Array, r: float, thin := [2, 0]) -> void:
		group()
		var base := v.size()
		var n := path.size()
		var was := cur_col
		for i in n:
			var t: Vector3 = ((path[mini(i + 1, n - 1)] as Vector3) - path[maxi(i - 1, 0)]).normalized()
			cur_col = Color(t.x * 0.5 + 0.5, t.y * 0.5 + 0.5, t.z * 0.5 + 0.5)
			for x: float in [-1.0, 1.0]:
				add(path[i], Vector2(x, float(i) / maxf(n - 1, 1)), Vector2(r, 1.0))
		cur_col = was
		for l in 3:
			if l > 0 and int(thin[l - 1]) == 0:
				continue
			var rows := _steps(n - 1, 1 if l == 0 else int(thin[l - 1]))
			var to: PackedInt32Array = idx if l == 0 else _kept[l - 1]
			for i in rows.size() - 1:
				var a := base + rows[i] * 2
				var b := base + rows[i + 1] * 2
				to.append_array([a, a + 1, b + 1, a, b + 1, b])
			if l == 0:
				idx = to
			else:
				_kept[l - 1] = to

	# A light at `p`: one triangle just round the square its shader draws in (UV 0..1); UV2 (size, a number of its own).
	func spark(p: Vector3, size: float, extra := 0.0, near := true, far := true) -> void:
		group()
		var from := idx.size()
		var b := v.size()
		for c: Vector2 in [Vector2(0.5, 1.5), Vector2(1.366, 0.0), Vector2(-0.366, 0.0)]:
			add(p, c, Vector2(size, extra))
		idx.append_array([b, b + 1, b + 2])
		keep(from, near, far)

	# ---------------- done ----------------

	# The mesh with its simpler versions, each used once its error (e1, e2) is under a pixel. skinned: with bone weights.
	# mend: a function that takes the plain mesh and gives it back with better normals.
	func finish(e1 := 0.001, e2 := 0.004, skinned := false, mend := Callable()) -> ArrayMesh:
		var plain := commit() if skinned else commit_rigid()
		if mend.is_valid():
			plain = mend.call(plain)
		var arr := plain.surface_get_arrays(0)
		var full := idx
		for k in range(_gone.size() - 1, -1, -1):
			full = full.slice(0, _gone[k].x) + full.slice(_gone[k].y)
		arr[Mesh.ARRAY_INDEX] = full
		var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		if not own0.is_empty():
			var c0: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
			for i in own0.size():
				c0[i * 4] = own0[i].x
				c0[i * 4 + 1] = own0[i].y
				c0[i * 4 + 2] = own0[i].z
			arr[Mesh.ARRAY_CUSTOM0] = c0
		var lods := {}
		for l in 2:
			var t: PackedInt32Array = _nets[l]
			for i in range(0, t.size(), 3):
				var a := t[i]
				var b := t[i + 1]
				var c := t[i + 2]
				if (v[c] - v[a]).cross(v[b] - v[a]).dot(nrm[a] + nrm[b] + nrm[c]) < 0.0:
					t[i + 1] = c
					t[i + 2] = b
			t.append_array(_kept[l])
			if not t.is_empty() and t.size() < full.size():
				lods[[e1, e2][l]] = t
		var f := Mesh.ARRAY_CUSTOM_RGBA_FLOAT
		var flags: int = f << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		if moves:
			arr[Mesh.ARRAY_CUSTOM1] = c1
			arr[Mesh.ARRAY_CUSTOM2] = c2
			flags |= (f << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (f << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lods, flags)
		# (for the tests and tools: how many triangles each version has; the engine doesn't tell)
		var n := [full.size() / 3]
		for k in lods:
			n.append((lods[k] as PackedInt32Array).size() / 3)
		out.set_meta("versions", n)
		out.set_meta("lods", lods)      # (for a mesh made over: calm_wings.gd)
		return out


# For vertex(): where a bead's or a wire's point goes and what fragment() needs for its round normal:
#   VERTEX = faced(p, along, UV, UV2, MODELVIEW_MATRIX, ball, side_);   ...   NORMAL = round_normal(VIEW);
const FACING := """
varying vec3 ball;      // bead: xy across it; wire: x across it, z = 1
varying vec3 side_;     // wire: across it, in view space
vec3 faced(vec3 p, vec3 along, vec2 uv, vec2 size, mat4 model_view, out vec3 ball_, out vec3 across) {
	across = vec3(1.0, 0.0, 0.0);
	mat3 mv = mat3(model_view);
	mat3 back_ = transpose(mv) / length(mv[0]);     // (out of view space again, the size left as it is)
	vec3 back = normalize(-(model_view * vec4(p, 1.0)).xyz);
	if (size.y < 0.5) {
		ball_ = vec3(uv, 0.0);
		return p + back_ * (vec3(uv * size.x, 0.0) + back * size.x * 0.75);     // (its front is nearer than its middle)
	}
	vec3 s = cross(mv * along, back);
	s = length(s) > 0.0001 ? normalize(s) : vec3(1.0, 0.0, 0.0);
	across = s;
	ball_ = vec3(uv.x, 0.0, 1.0);
	return p + back_ * (s * uv.x * size.x);
}
vec3 round_normal(vec3 view) {
	if (ball.z < 0.5) {
		return normalize(vec3(ball.xy, sqrt(max(1.0 - dot(ball.xy, ball.xy), 0.0))));
	}
	return normalize(side_ * ball.x + view * sqrt(max(1.0 - ball.x * ball.x, 0.0)));
}
"""
