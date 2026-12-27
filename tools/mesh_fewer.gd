# Fewer triangles for a solid nobody sees (tools/make_model_solids.gd): the two corners that can become one at the least
# cost do, over and over (quadric error: how far the new corner lies off the planes of every triangle merged into it).
# Godot's own (SurfaceTool.generate_lod) keeps every seam and every loose bit, and stops at 700 triangles for a hydrant.
# This one doesn't care what hangs together: bits closer than `near` to each other grow into one.
extends RefCounted

var P := []                    # corners
var Q := []                    # each one's quadric: a2 ab ac ad b2 bc bd c2 cd d2, weight
var T := []                    # triangles [a, b, c] (null: gone)
var at := []                   # corner -> its triangles {index: true}
var beside := []               # corner -> other corners it may become one with {index: true}
var stamp := PackedInt32Array()
var heap := []                 # [cost, a, b, stamp a, stamp b, where to]
var left := 0


func _init(v: PackedVector3Array, tris: PackedInt32Array, near: float) -> void:
	for p in v:
		P.append(p)
		Q.append(PackedFloat64Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]))
		at.append({})
		beside.append({})
	stamp.resize(v.size())
	var edges := {}
	for i in range(0, tris.size(), 3):
		var t := [tris[i], tris[i + 1], tris[i + 2]]
		var n: Vector3 = (P[t[1]] - P[t[0]]).cross(P[t[2]] - P[t[0]])
		var area := n.length() * 0.5
		if area < 1e-9:
			continue
		n = n.normalized()
		for k in 3:
			_plane(t[k], n, -n.dot(P[t[0]]), area)
			at[t[k]][T.size()] = true
			var a: int = t[k]
			var b: int = t[(k + 1) % 3]
			beside[a][b] = true
			beside[b][a] = true
			var e := Vector2i(mini(a, b), maxi(a, b))
			edges[e] = [edges[e][0] + 1, n] if edges.has(e) else [1, n]
		T.append(t)
	left = T.size()
	for e: Vector2i in edges:     # (an open edge holds its line: a plane standing on it)
		if edges[e][0] == 1:
			var along: Vector3 = P[e.y] - P[e.x]
			var s: Vector3 = along.cross(edges[e][1]).normalized()
			for c in [e.x, e.y]:
				_plane(c, s, -s.dot(P[e.x]), along.length_squared())
	if near > 0.0:
		var grid := {}
		for i in P.size():
			if at[i].is_empty():
				continue
			var c := Vector3i((P[i] / near).floor())
			for x in range(-1, 2):
				for y in range(-1, 2):
					for z in range(-1, 2):
						for j in grid.get(c + Vector3i(x, y, z), []):
							if P[i].distance_to(P[j]) < near:
								beside[i][j] = true
								beside[j][i] = true
			if not grid.has(c):
				grid[c] = []
			grid[c].append(i)
	for a in P.size():
		for b in beside[a]:
			if a < b:
				_push(_offer(a, b))


func _plane(c: int, n: Vector3, d: float, w: float) -> void:
	var q: PackedFloat64Array = Q[c]
	q[0] += w * n.x * n.x
	q[1] += w * n.x * n.y
	q[2] += w * n.x * n.z
	q[3] += w * n.x * d
	q[4] += w * n.y * n.y
	q[5] += w * n.y * n.z
	q[6] += w * n.y * d
	q[7] += w * n.z * n.z
	q[8] += w * n.z * d
	q[9] += w * d * d
	q[10] += w
	Q[c] = q


# How far (m, over all its planes) a corner here would lie off them.
static func _off(q: PackedFloat64Array, p: Vector3) -> float:
	var e := q[0] * p.x * p.x + 2.0 * q[1] * p.x * p.y + 2.0 * q[2] * p.x * p.z + 2.0 * q[3] * p.x + q[4] * p.y * p.y \
			+ 2.0 * q[5] * p.y * p.z + 2.0 * q[6] * p.y + q[7] * p.z * p.z + 2.0 * q[8] * p.z + q[9]
	return sqrt(maxf(e, 0.0) / maxf(q[10], 1e-12))


func _offer(a: int, b: int) -> Array:
	var q: PackedFloat64Array = Q[a].duplicate()
	for i in 11:
		q[i] += Q[b][i]
	var best: Vector3 = P[a]
	var cost := _off(q, best)
	for p: Vector3 in [P[b], (P[a] + P[b]) * 0.5]:
		var c := _off(q, p)
		if c < cost:
			cost = c
			best = p
	# (the best spot of all, unless its planes are nearly one: then it could be anywhere)
	var m := Basis(Vector3(q[0], q[1], q[2]), Vector3(q[1], q[4], q[5]), Vector3(q[2], q[5], q[7]))
	if absf(m.determinant()) > 1e-4 * pow(q[10], 3.0):
		var p := m.inverse() * -Vector3(q[3], q[6], q[8])
		if p.distance_to((P[a] + P[b]) * 0.5) < P[a].distance_to(P[b]) * 1.5:
			var c := _off(q, p)
			if c < cost:
				cost = c
				best = p
	return [cost + P[a].distance_to(P[b]) * 0.002, a, b, stamp[a], stamp[b], best, q]


func _push(x: Array) -> void:
	heap.append(x)
	var i := heap.size() - 1
	while i > 0:
		var up := (i - 1) >> 1
		if heap[up][0] <= x[0]:
			break
		heap[i] = heap[up]
		i = up
	heap[i] = x


func _pop() -> Array:
	var top: Array = heap[0]
	var x: Array = heap.pop_back()
	var n := heap.size()
	if n > 0:
		var i := 0
		while true:
			var k := i * 2 + 1
			if k >= n:
				break
			if k + 1 < n and heap[k + 1][0] < heap[k][0]:
				k += 1
			if heap[k][0] >= x[0]:
				break
			heap[i] = heap[k]
			i = k
		heap[i] = x
	return top


# On until the next one would lie further off than `err` meters, or only `few` triangles are left.
func down_to(err: float, few: int) -> PackedVector3Array:
	while not heap.is_empty() and left > few and heap[0][0] <= err:
		var o := _pop()
		var a: int = o[1]
		var b: int = o[2]
		if stamp[a] != o[3] or stamp[b] != o[4]:
			continue
		var to: Vector3 = o[5]
		if _folds(a, b, to) or _folds(b, a, to):
			continue
		P[a] = to
		Q[a] = o[6]
		stamp[a] += 1
		stamp[b] = -1
		for t in at[b]:
			var tri: Array = T[t]
			if a in tri:
				for c in tri:
					if c != b:
						at[c].erase(t)
				T[t] = null
				left -= 1
			else:
				tri[tri.find(b)] = a
				at[a][t] = true
		at[b] = {}
		for c in beside[b]:
			beside[c].erase(b)
			if c != a:
				beside[a][c] = true
				beside[c][a] = true
		beside[b] = {}
		for c in beside[a]:
			_push(_offer(mini(a, c), maxi(a, c)))
	var out := PackedVector3Array()
	var seen := {}
	for t in T:
		if t == null:
			continue
		var k := [t[0], t[1], t[2]]
		k.sort()
		if seen.has(k) or (P[t[1]] - P[t[0]]).cross(P[t[2]] - P[t[0]]).length() < 1e-7:
			continue   # (two skins of a thin bit that are one now: solid from both sides anyway)
		seen[k] = true
		out.append_array([P[t[0]], P[t[1]], P[t[2]]])
	return out


# Would a triangle of `a` turn over?
func _folds(a: int, b: int, to: Vector3) -> bool:
	for t in at[a]:
		var tri: Array = T[t]
		if b in tri:
			continue
		var k := tri.find(a)
		var u: Vector3 = P[tri[(k + 1) % 3]]
		var w: Vector3 = P[tri[(k + 2) % 3]]
		var was: Vector3 = (u - P[a]).cross(w - P[a])
		var now: Vector3 = (u - to).cross(w - to)
		if was.dot(now) < 0.2 * was.length() * now.length():
			return true
	return false
