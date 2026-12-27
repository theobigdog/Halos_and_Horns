# Where a flying demon's flames start (Ted, Dec 20: "can we do better than the straight line cutoff here where the flame
# begins"; "as a prop, it can be even worse"). The fire (effects.gd FlyFlames) used to hang from one point, the flier's
# origin: beside the pole of a flag, under nothing at all. It now takes root on what is really drawn: a demon's two feet
# as they swing, or the underside of the disguise as it lies now (a table's four feet, a flag's pole, a barrel's side).
#
#   var r := FlameRoots.new()
#   r.follow([node, key])      the body or disguise to burn from ("" = a body with a skeleton; else the disguise's name)
#   r.update(delta, n)         finds the n places on it (world positions) and the middle of them
#
# A disguise's surface is sampled once per kind and kept (SAMPLES points at most). Which of them are underneath is only
# worked out again when it has turned. No random numbers: the same on every screen.
extends RefCounted

const SAMPLES := 260          # points kept of one disguise's surface
const TRIS := 1400            # triangles looked at, at most (spread evenly over the mesh)
const TURN := 0.985           # it looks for the underside again once turned about 10 degrees
const FILL := 0.87             # (measured: so much, in the open, shows as much light as the old fire)
const FILL_FEW := 0.97        # (...from a narrow foot, or a few feet apart)
const BONES := [["foot.l", "toes.l"], ["foot.r", "toes.r"]]

static var _known := {}       # disguise -> its surface (in its own space), a PackedVector3Array

var spots := PackedVector3Array()     # where tongues of flame start, in the world
var centre := Vector3.ZERO            # the middle of what is lowest, in the world
var wide := 0.0                       # how far across what is lowest is, m
var many := 0                         # how many of the spots are worth a flame (the rest lie close beside these)
var hollow := false                   # nothing hangs down in the middle (a table, a chair): no one big flame there
var trim := 1.0                       # how big the fire may be (a disguise may show no more of it than it did: _trim)
var ok := false                       # false: nothing to go by (burn from the flier's origin)

var _node: Node3D
var _key := ""
var _sk: Skeleton3D
var _feet := []               # [bone, toe bone] each
var _pts := PackedVector3Array()
var _local := PackedVector3Array()    # the spots, in the disguise's own space
var _down := Vector3.ZERO
var _n := 0


func follow(node: Node3D, key: String) -> void:
	if node == _node and key == _key and (key != "" or is_instance_valid(_sk)):
		return
	_node = node
	_key = key
	_sk = null
	_feet = []
	_pts = PackedVector3Array()
	_local = PackedVector3Array()
	_down = Vector3.ZERO
	if node == null:
		return
	if key == "":
		for s in node.find_children("*", "Skeleton3D", true, false):
			for b in BONES:
				var i := (s as Skeleton3D).find_bone(b[0])
				if i >= 0:
					_feet.append([i, (s as Skeleton3D).find_bone(b[1])])
			if not _feet.is_empty():
				_sk = s
				return
		return   # (no body yet: its stand-in; look again next time)
	if not _known.has(key):
		_known[key] = sample(node)
	_pts = _known[key]


# `flier`: where the flier itself is, its feet (the old fire hung from there: _trim).
func update(delta: float, n: int, flier := Vector3.INF) -> void:
	ok = false
	_flier = flier
	if not is_instance_valid(_node) or not _node.is_inside_tree():
		return
	if is_instance_valid(_sk):
		_on_feet(n)
	elif not _pts.is_empty():
		_on_underside(delta, n)


# A demon's own feet: a spot at each ankle and each toe, the middle nearer the foot hanging lower.
func _on_feet(n: int) -> void:
	var xf := _sk.global_transform
	var at := PackedVector3Array()
	var low := INF
	for f in _feet:
		var a := xf * _sk.get_bone_global_pose(f[0]).origin
		var t: Vector3 = xf * _sk.get_bone_global_pose(f[1]).origin if f[1] >= 0 else a
		at.append(a.lerp(t, 0.35))
		at.append(a.lerp(t, 1.15))
		low = minf(low, minf(a.y, t.y))
	spots.clear()
	var sum := Vector3.ZERO
	var all := 0.0
	for i in at.size():
		var w := exp(-(at[i].y - low) * 9.0)
		sum += at[i] * w
		all += w
	centre = sum / all
	wide = 0.16
	trim = 1.0
	many = mini(n, 4)
	hollow = false
	for i in n:
		spots.append(at[[0, 2, 1, 3][i % 4] % at.size()] if i < 4 else at[(i * 2) % at.size()])
	ok = true


# The underside of a disguise as it lies now.
func _on_underside(delta: float, n: int) -> void:
	var xf := _node.global_transform
	var down := (xf.basis.inverse() * Vector3.DOWN).normalized()
	if not down.is_finite():
		return
	if _local.size() != n or down.dot(_down) < TURN:
		var was := _local
		_down = down
		_pick(xf.basis, n)
		if was.size() == n:
			_to = _local
			_local = was
		else:
			_to = _local.duplicate()
	var k := minf(delta * 12.0, 1.0)   # (rolling over, they run round it rather than jumping)
	for i in n:
		_local[i] = _local[i].lerp(_to[i], k)
	_mid = _mid.lerp(_mid_to, k) if _mid != Vector3.INF else _mid_to
	spots.resize(n)
	for i in n:
		spots[i] = xf * _local[i]
	centre = xf * _mid
	ok = true

var _to := PackedVector3Array()
var _mid := Vector3.INF
var _mid_to := Vector3.ZERO


var _flier := Vector3.INF


func _pick(b: Basis, n: int) -> void:
	var p := PackedVector3Array()
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for q in _pts:
		var w := b * q
		p.append(w)
		lo = lo.min(w)
		hi = hi.max(w)
	var cell := maxf(maxf(hi.x - lo.x, hi.z - lo.z) / 6.0, 0.05)
	# the lowest point over each square of the ground under it...
	var under := {}
	for i in p.size():
		var c := Vector2i(int((p[i].x - lo.x) / cell), int((p[i].z - lo.z) / cell))
		if not under.has(c) or p[i].y < p[under[c]].y:
			under[c] = i
	# ...but only of what hangs down (a table's feet, not its top; a flag's pole, not its cloth)
	var band := lo.y + maxf(0.08, (hi.y - lo.y) * 0.3)
	var keep := []
	var sum := Vector3.ZERO
	for c in under:
		var i: int = under[c]
		if p[i].y <= band:
			keep.append(i)
			sum += p[i]
	var mid := sum / keep.size()
	mid.y = lo.y
	var across := 0.0
	for i in keep:
		across = maxf(across, Vector2(p[i].x - mid.x, p[i].z - mid.z).length())
	wide = across * 2.0
	hollow = true
	var feet := lo.y + maxf(0.05, (hi.y - lo.y) * 0.12)
	for i in keep:
		if p[i].y < feet and Vector2(p[i].x - mid.x, p[i].z - mid.z).length() < maxf(0.14, across * 0.45):
			hollow = false
			break
	if not hollow and across > 0.4:   # (not right out at the rim of a wide thing: from above, it hid the old fire altogether)
		keep = keep.filter(func(i): return Vector2(p[i].x - mid.x, p[i].z - mid.z).length() < maxf(across * 0.72, 0.3))
	# spread out over it: each new spot is the one farthest from those already picked
	var got := []
	var best := INF
	var first: int = keep[0]
	for i in keep:
		if p[i].distance_squared_to(mid) < best:
			best = p[i].distance_squared_to(mid)
			first = i
	if hollow:   # (only its feet, then, from the one farthest out: not the rail between them)
		keep = keep.filter(func(i): return p[i].y < feet)
		best = -1.0
		for i in keep:
			if p[i].distance_squared_to(mid) > best:
				best = p[i].distance_squared_to(mid)
				first = i
	got.append(first)
	many = 1
	var apart := pow(maxf(0.09, wide * 0.24), 2.0)
	while got.size() < n:
		var far := -1.0
		var pick := first
		for i in keep:
			var near := INF
			for g in got:
				near = minf(near, p[i].distance_squared_to(p[g]))
			if near > far:
				far = near
				pick = i
		got.append(pick)
		if far >= apart and many == got.size() - 1:
			many += 1
	var inv := b.inverse()
	_local.resize(n)
	for i in n:
		# (the middle of the foot, not whichever corner of it was picked)
		var at := Vector3.ZERO
		var near := 0
		for j in p.size():
			if p[j].distance_squared_to(p[got[i]]) < 0.0144 and p[j].y < p[got[i]].y + 0.04:
				at += p[j]
				near += 1
		_local[i] = inv * (at / near)
	if hollow and many == 1:   # (it hangs by one point, a tilted sword's hilt: all the fire comes from there)
		hollow = false
		mid = b * _local[0]
		wide = 0.1
	_mid_to = inv * mid
	trim = _trim(p, lo, hi, mid, PackedVector3Array(Array(_local).map(func(q): return b * q)))


# How much of its size a disguise's fire may keep (Dec 20). The old fire hung from the disguise's middle, so a solid
# thing (a barrel, a crate, a boulder) hid the hottest part of it inside itself; the fire that starts on its underside is
# all in the open, and the same size would show angels up to 70% more. So: how much of each this thing hides, seen from
# all round (from a little below to well above), worked out from its own surface, and the fire made smaller by the
# difference. Once per disguise and way up (2 to 5 ms), kept. Checked by measuring light and lit pixels, old and new.
const LOOKS_FROM := [Vector3(0.1, 0.1, 1.0), Vector3(1.0, 0.05, 0.1), Vector3(0.5, -0.3, 0.8), Vector3(-0.6, 0.35, 0.7),
		Vector3(-1.0, 0.15, -0.3), Vector3(0.3, 0.35, -0.9)]
static var _trims := {}       # disguise and way up -> trim


func _trim(p: PackedVector3Array, lo: Vector3, hi: Vector3, mid: Vector3, at: PackedVector3Array) -> float:
	var id := "%s|%d %d %d" % [_key, roundi(_down.x * 2.0), roundi(_down.y * 2.0), roundi(_down.z * 2.0)]
	if _trims.has(id):
		return _trims[id]
	var from := _flier - _node.global_position if _flier.is_finite() else Vector3(0.0, lo.y, 0.0)
	var was := []             # the old fire: [where, how much of its light], from the disguise's origin, 0.1 m up
	var now := []
	for k in 6:
		was.append([from + Vector3(0.0, 0.25 - 0.2 * k, 0.0), [1.0, 1.2, 1.2, 1.0, 0.7, 0.4][k]])
	if not hollow:
		for k in 5:
			now.append([Vector3(mid.x, mid.y - 0.05 - 0.2 * k, mid.z), [0.8, 1.2, 1.2, 0.9, 0.5][k]])
	for i in mini(many, 6):
		for k in 3:
			now.append([at[i] - Vector3(0.0, 0.08 + 0.2 * k, 0.0), (1.4 if hollow else 0.35) / many])
	var box := hi - lo
	var long := box[box.max_axis_index()]
	var broad := box.x + box.y + box.z - long - box[box.min_axis_index()]
	var fat := clampf(sqrt(long * broad) * 0.085, 0.04, 0.22)   # (each point stands for this much of it)
	var t := clampf((FILL_FEW if hollow or wide < 0.4 else FILL) * _seen(p, was, fat) / maxf(_seen(p, now, fat), 0.05), 0.4, 1.0)
	_trims[id] = t
	return t


# The share of some fire's light that is seen past the disguise.
static func _seen(p: PackedVector3Array, fire: Array, fat: float) -> float:
	var got := 0.0
	var all := 0.0
	for v: Vector3 in LOOKS_FROM:
		var d := v.normalized()
		var side := d.cross(Vector3.UP).normalized() * 0.17
		for f: Array in fire:
			for s in 3:
				var at: Vector3 = f[0] + side * (s - 1)
				var w: float = f[1] * (1.0 if s == 1 else 0.6)
				all += w
				var shut := false
				for q in p:
					var r := q - at
					var a := r.dot(d)
					if a > 0.03 and r.length_squared() - a * a < fat * fat:
						shut = true
						break
				if not shut:
					got += w
	return got / all


# Points spread over everything drawn of `node`, in its own space.
static func sample(node: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	var parts := []            # [mesh, where]
	var tris := 0
	for c in [node] + node.find_children("*", "GeometryInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var up: Node = c
		var shown := true
		while up != node and up is Node3D:
			xf = (up as Node3D).transform * xf
			shown = shown and (up as Node3D).visible
			up = up.get_parent()
		if not shown:
			continue
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			parts.append([(c as MeshInstance3D).mesh, xf])
		elif c is MultiMeshInstance3D and (c as MultiMeshInstance3D).multimesh != null:
			var mm := (c as MultiMeshInstance3D).multimesh
			if mm.mesh != null and mm.transform_format == MultiMesh.TRANSFORM_3D:
				var step := maxi(1, mm.instance_count / 40)
				var at: Array[Transform3D] = load("res://scripts/multi_fill.gd").places(mm)
				for i in range(0, mm.instance_count, step):
					var bb := mm.mesh.get_aabb()
					for k in 8:
						out.append(xf * (at[i] * bb.get_endpoint(k)))
	var soups := []
	for part in parts:
		var f := (part[0] as Mesh).get_faces()
		if not f.is_empty():
			soups.append([f, part[1]])
			tris += f.size() / 3
	var stride := maxi(1, tris / TRIS)
	var raw := PackedVector3Array()
	for s in soups:
		var f: PackedVector3Array = s[0]
		var xf: Transform3D = s[1]
		for i in range(0, f.size() - 2, stride * 3):
			var a := xf * f[i]
			var b := xf * f[i + 1]
			var c := xf * f[i + 2]
			if (b - a).cross(c - a).length_squared() < 1e-14:
				continue   # (not a face: a "Bounds" mesh holds the corners of its box, for the picking, and draws nothing)
			raw.append(a)
			raw.append((a + b + c) / 3.0)
			# (a big flat face, the underside of a crate, has nothing but its corners: points across it too)
			var long := sqrt(maxf(a.distance_squared_to(b), maxf(b.distance_squared_to(c), c.distance_squared_to(a))))
			var m := mini(int(long / 0.18), 8)
			for u in range(0, m + 1):
				for v in range(0, m + 1 - u):
					if m > 0:
						raw.append(a + (b - a) * (float(u) / m) + (c - a) * (float(v) / m))
	raw.append_array(out)
	if raw.is_empty():
		return raw
	# thin them out evenly: one to a little cube of space, the cubes bigger until few enough are left
	var box := AABB(raw[0], Vector3.ZERO)
	for q in raw:
		box = box.expand(q)
	var cube := maxf(box.get_longest_axis_size() / 16.0, 0.02)
	while true:
		var seen := {}
		for q in raw:
			var id := Vector3i(((q - box.position) / cube).floor())
			# (keep the lowest in each: it is mostly seen the way up it was made)
			if not seen.has(id) or q.y < (seen[id] as Vector3).y:
				seen[id] = q
		if seen.size() <= SAMPLES:
			return PackedVector3Array(seen.values())
		raw = PackedVector3Array(seen.values())
		cube *= 1.3
	return raw
