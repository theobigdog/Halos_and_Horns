# Strings of lights on the trees and the town buildings of a snowy map (Models.festive; Dec 23 2026: they were loose balls on a
# mathematical spiral that never touched the tree). A dark wire, sockets and C9 bulbs (winter_shapes.gd's), and a soft light round each.
#
# Nothing about a tree is written down here: its own meshes are read when the first one of a kind and size is made, so a rebuilt tree
# keeps its lights where its boughs are.
#   needles, on their own    the string is wound from the lowest boughs to the tip. Every hand's breadth it looks for a bough to lie on
#   (pines, `_wind`)         (feeling down from above, near the bough's end) and dips from one to the next. A star on the leader.
#   a grove or a wooded hill the same on a few of its trees, the tall ones on the outside first, found by their trunks. One star.
#   a round leafy crown      the string goes round the leaves' outside (`_round`), a grove's from crown to crown, straight over the gaps.
#   bare wood                wound tight round the trunk and up the limbs, or round the tallest stumps (`_limbs` follows them in slices).
#   town buildings           a row along the top band, front and back, caught up every 1.2 m (`_eaves`).
# Two draws a tree: one mesh for all that is solid (star too) and one MultiMesh of glows, both winter_shaders.gd's materials.
# What a MultiMesh holds can't be read back in a headless run: only ones of a single card sheet are looked at (finish_land.gd's needles).
extends RefCounted

const WS = preload("res://scripts/winter_shapes.gd")
const Mats = preload("res://scripts/winter_shaders.gd")
const CP = preload("res://scripts/classic_props.gd")
const Timber = preload("res://scripts/refined_timber.gd")

const BIG := 1.2             # the bulbs' size (1: 8 cm from socket to tip)
const SOFT := 0.17           # how far a bulb's light reaches, and how strong it is
const DIM := 0.75
const LIT := 5               # at most this many trees of a grove
const MOST := 38500          # and no more triangles than that, the piece's own with them
const NOWHERE := Vector3(INF, INF, INF)
const GOLD := Color(0.8, 0.47, 0.1)

static var _bulbs := []      # a Bag for each color
static var _cache := {}      # kind @ scale -> [the string's mesh, the glows' MultiMesh]


static func is_tree(id: String, s: Vector3) -> bool:
	var name := id.get_slice("/", 1)
	return (name.begins_with("tree") or name.contains("_tree")) and load("res://scripts/models.gd").size(id).y * s.y > 1.0   # (not "streetlight")


# Hangs them on a piece just built (Models.instance), before anything is laid over its materials. walls: a town building's solid blocks.
static func add(id: String, holder: Node3D, s: Vector3, walls: Array) -> void:
	if walls.is_empty() and not is_tree(id, s):
		return
	var key := "%s@%s" % [id, s]
	var made: Array = _cache.get(key, [])
	if made.is_empty():
		made = _make(id, holder, s, walls)
		if _cache.size() > 120:   # (a tree being stretched in Creative is a new size at every step)
			_cache.clear()
		_cache[key] = made
	if made[0] == null:
		return
	var string := MeshInstance3D.new()
	string.name = "Lights"
	string.mesh = made[0]
	var glow := MultiMeshInstance3D.new()
	glow.name = "GlowLights"
	glow.multimesh = made[1]
	for part: Array in [[string, "lights"], [glow, "glow"]]:
		var gi: GeometryInstance3D = part[0]
		gi.material_override = Mats.material(part[1])
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for m in ["extra", "no_grime", "no_collide"]:   # (not the tree's own: no look, no color, nothing to bump into)
			gi.set_meta(m, true)
		holder.add_child(gi)


static func _make(id: String, holder: Node3D, s: Vector3, walls: Array) -> Array:
	var b := WS.Bag.new()
	var glows := []   # [place, radius, color]
	if walls.is_empty():
		# (a giant is wound as if it were 8 m tall and then blown up, or it would take thousands of bulbs)
		var tall: float = load("res://scripts/models.gd").size(id).y
		var grown := maxf(1.0, tall * maxf(s.x, maxf(s.y, s.z)) / maxf(tall, 8.0))
		_tree(b, glows, _survey(holder, grown), holder.find_child("Needles", true, false) != null, s / grown, hash(id) % 1000)
		b.v = Transform3D(Basis.from_scale(Vector3.ONE * grown), Vector3.ZERO) * b.v
		for g: Array in glows:
			g[0] *= grown
			g[1] *= grown
	else:
		_eaves(b, glows, holder, s, walls)
	if b.v.is_empty():
		return [null, null]
	var card := QuadMesh.new()   # (its shader puts the corners where they go: UV2 is the radius)
	var arr := card.get_mesh_arrays()
	arr[Mesh.ARRAY_TEX_UV2] = PackedVector2Array([Vector2(0, 1), Vector2(0, 1), Vector2(0, 1), Vector2(0, 1)])
	arr[Mesh.ARRAY_COLOR] = PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = glows.size()
	for i in glows.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(glows[i][1])), glows[i][0]))
		mm.set_instance_color(i, glows[i][2])
	return [b.mesh(), mm]


# ---------------------------------------------------------------- reading a tree

# Its triangles, as big as they stand divided by `grown`: {"leaf": needles, leaves and the shade inside them, "wood": trunks and limbs}.
static func _survey(holder: Node3D, grown: float) -> Dictionary:
	var out := {"leaf": PackedVector3Array(), "wood": PackedVector3Array(), "tris": 0}
	var all := PackedVector3Array()
	var Models: GDScript = load("res://scripts/models.gd")
	var shade := CP.clump_mat(1.0, true)
	var bark := [Timber.material(), CP._vmat("wood", 0.95)]
	for n in holder.find_children("*", "GeometryInstance3D", true, false):
		var g: GeometryInstance3D = n
		if not g.visible or g.name == "Bounds" or g.has_meta("extra"):
			continue
		var mesh: Mesh = g.multimesh.mesh if g is MultiMeshInstance3D else g.mesh if g is MeshInstance3D else null
		if mesh == null:
			continue
		var faces := mesh.get_faces()
		var many: int = g.multimesh.instance_count if g is MultiMeshInstance3D else 1
		out["tris"] += many * faces.size() / 3
		if many != 1 or g.name == "Tufts":
			continue
		faces = Transform3D(Basis.from_scale(Vector3.ONE / grown), Vector3.ZERO) * Models._to_holder(g, holder) * faces
		var kind := "leaf" if g is MultiMeshInstance3D or g.material_override == shade else "wood" if g.material_override in bark else ""
		if kind != "":
			out[kind].append_array(faces)
		else:
			all.append_array(faces)
	if out["leaf"].is_empty() and out["wood"].is_empty():
		out["wood"] = all
	return out


# Where trees stand: [foot, height, tip], by their trunks (upright, 1.3 m apart or more) and the leaves over them.
static func _stand(leaf: PackedVector3Array, wood: PackedVector3Array, s: Vector3) -> Array:
	var tops := {}   # (over each half metre of ground: how high the leaves go, and the middle of what goes that high)
	for p in leaf:
		var c := Vector2i(floori(p.x * 2.0), floori(p.z * 2.0))
		var t: Array = tops.get(c, [-INF, Vector3.ZERO, 0])
		if p.y > t[0] + 0.02:
			tops[c] = [p.y, p, 1]
		elif p.y > t[0] - 0.02:
			tops[c] = [t[0], t[1] + p, t[2] + 1]
	var low := []
	for p in wood:
		low.append([p.y, p.x, p.z])
	low.sort()
	var near := 1.25 * minf(s.x, s.z)
	var feet := []
	for q: Array in low:
		if not feet.any(func(o: Vector3) -> bool: return Vector2(o.x - q[1], o.z - q[2]).length() < near):
			feet.append(Vector3(q[1], q[0], q[2]))
	var out := []
	for f: Vector3 in feet:
		var best := [-INF, Vector3.ZERO, 0]   # (the tree's tip stands over its foot, give or take its roots)
		for x in range(floori((f.x - 0.4 * near) * 2.0), floori((f.x + 0.4 * near) * 2.0) + 1):
			for z in range(floori((f.z - 0.4 * near) * 2.0), floori((f.z + 0.4 * near) * 2.0) + 1):
				var t: Array = tops.get(Vector2i(x, z), best)
				if t[0] > best[0] + 0.02:
					best = t
				elif t[0] > best[0] - 0.02 and t != best:   # (its tip lies across a line of the grid)
					best = [best[0], best[1] + t[1], best[2] + t[2]]
		if best[0] - f.y > 1.0:
			var tip: Vector3 = best[1] / best[2]
			out.append([Vector3(tip.x, f.y, tip.z), best[0] - f.y, tip])
	return out


static func _highest(leaf: PackedVector3Array) -> Vector3:
	var top := leaf[0]
	for p in leaf:
		if p.y > top.y:
			top = p
	return top


static func _tree(b: WS.Bag, glows: Array, made: Dictionary, needles: bool, s: Vector3, seed: int) -> void:
	var leaf: PackedVector3Array = made["leaf"]
	var wood: PackedVector3Array = made["wood"]
	var d := WS.Dice.new(seed)
	if leaf.is_empty():
		_bare(b, glows, wood, s, d)
		return
	var skin := TriangleMesh.new()
	skin.create_from_faces(leaf)
	if not needles:
		_round(b, glows, skin, leaf, d)
		return
	var trees := _stand(leaf, wood, s)
	if trees.is_empty():   # (no trunk to go by)
		var top := _highest(leaf)
		trees.append([Vector3(top.x, 0, top.z), top.y, top])
	var mid := Vector3.ZERO
	for t: Array in trees:
		mid += t[0] / trees.size()
	# (the ones you see: tall, and on the outside)
	var order := trees.duplicate()
	order.sort_custom(func(p: Array, q: Array) -> bool: return p[1] + 0.3 * Vector2(p[0].x - mid.x, p[0].z - mid.z).length() > q[1] + 0.3 * Vector2(q[0].x - mid.x, q[0].z - mid.z).length())
	var lit := []
	for t: Array in order:
		if lit.size() < LIT and not lit.any(func(o: Array) -> bool: return Vector2(o[0].x - t[0].x, o[0].z - t[0].z).length() < 2.2):
			lit.append(t)
	lit.sort_custom(func(p: Array, q: Array) -> bool: return p[0].y + p[1] > q[0].y + q[1])   # (the star's first)
	var tallest: Array = lit[0] if not lit.is_empty() else []
	var room: int = MOST - int(made["tris"])
	var gap := (0.36 if trees.size() > 1 else 0.3) / clampf(room / 5500.0, 0.6, 1.0)
	var cost := 0
	for t: Array in lit:
		if cost > 0 and b.v.size() / 3 + cost > room:
			break
		var was := b.v.size() / 3
		var others := trees.filter(func(o: Array) -> bool: return o != t and Vector2(o[0].x - t[0].x, o[0].z - t[0].z).length() < float(t[1]) * 0.7).map(func(o: Array) -> Vector3: return o[0])
		var path := _wind(skin, t[0], t[1], others, d, trees.size() > 1, maxf(s.x, s.z) / s.y)
		_string(b, glows, path, t[0], skin, gap, BIG, d)
		if t == tallest:
			_star(b, glows, t[2], clampf(float(t[1]) * 0.042, 0.11, 0.24))
		cost = maxi(cost, b.v.size() / 3 - was)


# ---------------------------------------------------------------- the way the string goes

# Round a tree of boughs, foot at `at`, h tall, `broad` times as wide as they grow: resting places, and the dips between them.
static func _wind(skin: TriangleMesh, at: Vector3, h: float, others: Array, d: WS.Dice, light: bool, broad: float) -> PackedVector3Array:
	var pitch := clampf(h * 0.12, 0.3, 0.8 if light else 0.62)
	var y := h * 0.17
	var a := d.f() * TAU
	var way := 1.0 if d.f() < 0.5 else -1.0
	var rests := []
	while y < h * 0.93:
		var wide := h * 0.4 * broad * (1.02 - y / h)
		var got := _bough_at(skin, at, a, way, y, wide, minf(pitch * 0.3, 0.15), d.r(0.18, 0.42) * clampf(wide * 0.8, 0.3, 1.0), others)
		var r := wide * 0.7
		if got != NOWHERE:
			rests.append(got)
			var o := Vector2(got.x - at.x, got.z - at.z)
			r = maxf(o.length(), 0.08)
			a += angle_difference(a, o.angle())
		var step := clampf(r * 0.62, 0.13, 0.36) / r
		a += step * way
		y += pitch * step / TAU
	return _hang(rests, at, 0.12, 0.22 if light else 0.16)


# The bough nearest (angle a, height y) to lie on: `deep` in from its end. wide: how far out to begin; hang: how far off y it may be.
static func _bough_at(skin: TriangleMesh, at: Vector3, a: float, way: float, y: float, wide: float, hang: float, deep: float, others: Array) -> Vector3:
	var best := NOWHERE
	var least := 1e9
	for side: float in [0.0, 0.08, -0.05, 0.15, -0.1]:
		var aa := a + way * side / maxf(wide * 0.7, 0.12)
		var out := Vector3(cos(aa), 0, sin(aa))
		var from := at + Vector3.UP * y
		var r := wide
		while r > wide * 0.3:
			var q := from + out * r
			var hit := skin.intersect_segment(q + Vector3.UP * hang, q + Vector3.DOWN * hang)
			if hit.is_empty():
				r -= 0.05
				continue
			# the end of a bough: what is further in?
			var end := r
			for more: float in [deep, deep + 0.07, deep * 0.6]:
				var q2 := from + out * maxf(end - more, 0.03)
				var h2 := skin.intersect_segment(q2 + Vector3.UP * hang, q2 + Vector3.DOWN * hang)
				if h2.is_empty() or absf((h2["normal"] as Vector3).y) < 0.3:
					continue
				var p: Vector3 = h2["position"]
				if others.any(func(o: Vector3) -> bool: return Vector2(o.x - p.x, o.z - p.z).length() < end):
					continue   # (in among the next tree's)
				var cost := absf(p.y - from.y) * 4.0 + absf(side) * 1.5 + (wide - end) * 1.2 + absf(more - deep)
				if cost < least:
					least = cost
					best = p + Vector3.UP * 0.008
			break
	return best


# The wire over its resting places: it dips from one to the next (`dip` of the way between them) in straight pieces of about `piece`, and both ends go in among the boughs.
static func _hang(rests: Array, at: Vector3, dip: float, piece: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	if rests.size() < 3:
		return out
	for e: int in [0, -1]:
		var p: Vector3 = rests[e]
		var into := p.lerp(Vector3(at.x, p.y + 0.05, at.z), 0.55)
		if e == 0:
			rests.push_front(into)
		else:
			rests.append(into)
	for i in rests.size() - 1:
		var p: Vector3 = rests[i]
		var q: Vector3 = rests[i + 1]
		var l := p.distance_to(q)
		var n := maxi(2, int(ceil(l / piece)))
		for j in n:
			var t := float(j) / n
			out.append(p.lerp(q, t) + Vector3.DOWN * minf(l * dip, 0.16) * 4.0 * t * (1.0 - t))
	out.append(rests[-1])
	return out


# Round a crown of leaves (or a grove's, all in one): over the outside of it, straight across from crown to crown.
static func _round(b: WS.Bag, glows: Array, skin: TriangleMesh, leaf: PackedVector3Array, d: WS.Dice) -> void:
	var box := AABB(leaf[0], Vector3.ZERO)
	for p in leaf:
		box = box.expand(p)
	var mid := box.get_center()
	var at := Vector3(mid.x, 0, mid.z)
	var wide := maxf(box.size.x, box.size.z) * 0.5
	var past := Vector2(box.size.x, box.size.z).length() * 0.5 + 0.5   # (a crown may stand in the corner of its box)
	var grove := wide > 3.0
	var pitch := box.size.y / (4.2 if grove else 6.5)
	var y := box.position.y + box.size.y * 0.2
	var a := d.f() * TAU
	var rests := []
	while y < box.end.y - box.size.y * 0.06:
		var out := Vector3(cos(a), 0, sin(a))
		var from := at + Vector3.UP * y
		var hit := skin.intersect_segment(from + out * past, from)
		var r := wide * 0.5
		if not hit.is_empty():
			var p: Vector3 = hit["position"]
			var n: Vector3 = hit["normal"]
			if n.dot(out) < 0.0:
				n = -n
			rests.append(p + (n + out).normalized() * 0.15)   # (the leaves stand out from the shade that far)
			r = maxf(Vector2(p.x - at.x, p.z - at.z).length(), 0.3)
		var step := clampf(r * 0.5, 0.2, 0.4) / r
		a += step
		y += pitch * step / TAU
	# (pulled tight: it doesn't go down into the gaps)
	var was := 0
	while was != rests.size():
		was = rests.size()
		var i := 1
		while i < rests.size() - 1:
			var p: Vector3 = rests[i]
			var c := (rests[i - 1] as Vector3).lerp(rests[i + 1], 0.5)
			if Vector2(c.x - at.x, c.z - at.z).length() - Vector2(p.x - at.x, p.z - at.z).length() > 0.16 and (rests[i - 1] as Vector3).distance_to(rests[i + 1]) < 4.0:
				rests.remove_at(i)
			i += 1
	_string(b, glows, _hang(rests, at, 0.07, 0.22), at, skin, 0.36 if grove else 0.27, BIG, d)
	_star(b, glows, _highest(leaf) + Vector3.UP * 0.2, 0.22)


# ---------------------------------------------------------------- bare wood

# The trunk and limbs (or the stumps) as lines of [middle, radius], each followed up in slices `step` apart.
static func _limbs(wood: PackedVector3Array, step: float) -> Array:
	var slices := {}   # number -> [ends of its pieces of outline]
	for i in range(0, wood.size(), 3):
		var t := [wood[i], wood[i + 1], wood[i + 2]]
		t.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.y < q.y if p.y != q.y else (p.x < q.x if p.x != q.x else p.z < q.z))
		for k in range(int(ceil(t[0].y / step)), int(floor(t[2].y / step)) + 1):
			var y := k * step
			if t[2].y - t[0].y < 1e-5:
				continue
			var p: Vector3 = (t[0] as Vector3).lerp(t[2], (y - t[0].y) / (t[2].y - t[0].y))
			var q: Vector3 = (t[0] as Vector3).lerp(t[1], (y - t[0].y) / (t[1].y - t[0].y)) if y <= t[1].y and t[1].y - t[0].y > 1e-5 else (t[1] as Vector3).lerp(t[2], (y - t[1].y) / maxf(t[2].y - t[1].y, 1e-5))
			if not slices.has(k):
				slices[k] = []
			slices[k].append([p, q])
	var lines := []
	var open := []
	var ks := slices.keys()
	ks.sort()
	for k: int in ks:
		var rings := _rings(slices[k])
		var still := []
		for l: Array in open:
			var last: Array = l[-1]
			var best := -1
			for i in rings.size():
				if rings[i] != null and (rings[i][0] as Vector3).distance_to(last[0]) < step * 1.2 + float(last[1]) * 0.8 and (best < 0 or rings[i][1] > rings[best][1]):
					best = i
			if best >= 0:
				l.append(rings[best])
				rings[best] = null
				still.append(l)
		for r: Variant in rings:
			if r == null:
				continue
			var l := [r]   # (a new one: the ground's, or a limb that leaves another)
			lines.append(l)
			still.append(l)
		open = still
	return lines


# The closed outlines in one slice: [middle, radius]. Ones far from round (a limb lying across the slice) are left out.
static func _rings(parts: Array) -> Array:
	var at := {}
	for i in parts.size():
		for p: Vector3 in parts[i]:
			var key := Vector2i(roundi(p.x * 1000.0), roundi(p.z * 1000.0))
			if not at.has(key):
				at[key] = []
			at[key].append(i)
	var seen := {}
	var out := []
	for i in parts.size():
		if seen.has(i):
			continue
		seen[i] = true
		var todo := [i]
		var ends := PackedVector3Array()
		while not todo.is_empty():
			var j: int = todo.pop_back()
			for p: Vector3 in parts[j]:
				ends.append(p)
				for o: int in at[Vector2i(roundi(p.x * 1000.0), roundi(p.z * 1000.0))]:
					if not seen.has(o):
						seen[o] = true
						todo.append(o)
		if ends.size() < 6:
			continue
		var mid := Vector3.ZERO
		for p in ends:
			mid += p / ends.size()
		var r := 0.0
		var far := 0.0
		var close := INF
		for p in ends:
			r += p.distance_to(mid) / ends.size()
			far = maxf(far, p.distance_to(mid))
			close = minf(close, p.distance_to(mid))
		if close > far * 0.35:
			out.append([mid, r])
	return out


static func _bare(b: WS.Bag, glows: Array, wood: PackedVector3Array, s: Vector3, d: WS.Dice) -> void:
	if wood.is_empty():
		return
	var skin := TriangleMesh.new()
	skin.create_from_faces(wood)
	var step := 0.06
	var lines := _limbs(wood, step).filter(func(l: Array) -> bool: return l.size() * step > 0.3 and l[l.size() / 2][1] > 0.024)
	lines.sort_custom(func(p: Array, q: Array) -> bool: return p.size() * sqrt(p[0][1]) > q.size() * sqrt(q[0][1]))
	for i in mini(lines.size(), LIT):
		var l: Array = lines[i]
		var path := PackedVector3Array()
		var a := d.f() * TAU
		var way := 1.0 if d.f() < 0.5 else -1.0
		var y := 0.0
		var round := 0.0
		var end := (l.size() - 1) * step - 0.05
		var foot: bool = l[0][0].y < 0.3
		if foot:   # (over the roots)
			y = minf(0.16, end * 0.3)
		while y < end:
			var f := y / step
			var j := mini(int(f), l.size() - 2)
			var c := (l[j][0] as Vector3).lerp(l[j + 1][0], f - j)
			var r := lerpf(l[j][1], l[j + 1][1], f - j)
			var out := Vector3(cos(a), 0, sin(a))
			var hit := skin.intersect_segment(c, c + out * (r * 1.7 + 0.01))
			var p := c + out * r if hit.is_empty() else hit["position"] as Vector3
			path.append(p + out * 0.005)
			var turn := clampf(0.07 / maxf(r, 0.02), 0.3, 0.8)
			a += turn * way
			round += turn
			y += clampf(r * 1.5, 0.1, 0.21) * turn / TAU
		if round > TAU * 1.7:   # (once round a low stump is no decoration)
			_string(b, glows, path, NOWHERE, null, 0.22, BIG * 0.85, d, l)


# ---------------------------------------------------------------- the string itself

# Wire, sockets, bulbs and their light along a way. round: the tree's foot (NOWHERE: `line`, a limb's middles, instead).
static func _string(b: WS.Bag, glows: Array, path: PackedVector3Array, round: Vector3, skin: TriangleMesh, gap: float, k: float, d: WS.Dice, line := []) -> void:
	if path.size() < 3:
		return
	WS._wire(b, path, 0.0036 * k, WS.WIRE)
	var cols: Array = WS.BULBS[0]
	var total := 0.0
	for i in path.size() - 1:
		total += path[i].distance_to(path[i + 1])
	var n := maxi(2, int(total / gap))
	var seg := 0
	var done := 0.0
	var c0 := int(d.f() * cols.size())
	for i in n:
		var at := total * (i + 0.5) / n
		while seg < path.size() - 2 and done + path[seg].distance_to(path[seg + 1]) < at:
			done += path[seg].distance_to(path[seg + 1])
			seg += 1
		var p := path[seg].lerp(path[seg + 1], clampf((at - done) / maxf(path[seg].distance_to(path[seg + 1]), 0.0001), 0.0, 1.0))
		var mid := round
		if round == NOWHERE:
			mid = line[clampi(int((p.y - line[0][0].y) / 0.06), 0, line.size() - 1)][0]
		var out := Vector3(p.x - mid.x, 0, p.z - mid.z).normalized().rotated(Vector3.UP, d.r(-0.5, 0.5))
		var way := (out * 0.45 + Vector3.DOWN * 0.8).normalized()
		if round == NOWHERE:
			way = (out + Vector3.DOWN * 0.55).normalized()
		elif skin != null:
			# on a bough it lies on the snow, its tip over the edge; between two it hangs
			var under := skin.intersect_segment(p + Vector3.UP * 0.05 + out * 0.03, p + Vector3.DOWN * 0.07 + out * 0.03)
			if not under.is_empty():
				var nn: Vector3 = under["normal"]
				if nn.y < 0.0:
					nn = -nn
				if nn.y > 0.3:
					way = (out - nn * out.dot(nn)).normalized() * 0.96 + nn * 0.12
					p += nn * 0.014 * k
		way = way.normalized()
		var col: Color = cols[(i + c0) % cols.size()]
		_bulb(b, Transform3D(Basis(Quaternion(Vector3.DOWN, way)) * Basis(Vector3.UP, d.f() * TAU) * Basis.from_scale(Vector3.ONE * k), p), (i + c0) % cols.size(), d.f())
		glows.append([p + way * 0.05 * k, SOFT * k, Color(col.r * DIM, col.g * DIM, col.b * DIM)])


# One of winter_shapes.gd's bulbs with few corners, made once a color and set down as often as it takes.
static func _bulb(b: WS.Bag, xf: Transform3D, color: int, beat: float) -> void:
	if _bulbs.is_empty():
		var all := []
		for c: Color in WS.BULBS[0]:
			var one := WS.Bag.new()
			WS._bulb(one, Vector3.ZERO, Vector3.DOWN, 1.0, c, 0.0, false, 0.0, true)
			all.append(one)
		_bulbs = all
	var t: WS.Bag = _bulbs[color]
	b.v.append_array(xf * t.v)
	b.n.append_array(Transform3D(xf.basis.orthonormalized(), Vector3.ZERO) * t.n)
	b.c.append_array(t.c)
	b.u.append_array(t.u)
	var beats := PackedVector2Array()
	beats.resize(t.w.size())
	beats.fill(Vector2(beat, 0.0))
	b.w.append_array(beats)


# A star of glass in a gold frame, two crossed so it is one from every side, on a cone that sits over the tip of the tree.
static func _star(b: WS.Bag, glows: Array, tip: Vector3, r: float) -> void:
	var mid := tip + Vector3.UP * r * 0.8
	var beat := Vector2(0.1, 0.0)   # (one that never dims)
	for turn: float in [0.0, PI * 0.5]:
		var bas := Basis(Vector3.UP, turn)
		var rim := []
		for i in 10:
			var a := TAU * i / 10.0
			rim.append(mid + bas * Vector3(sin(a), cos(a), 0) * r * (1.0 if i % 2 == 0 else 0.42))
		for face: float in [1.0, -1.0]:
			var peak := mid + bas * Vector3(0, 0, face * r * 0.24)
			for i in 10:
				var p: Vector3 = rim[i]
				var q: Vector3 = rim[(i + 1) % 10]
				var n := (p - peak).cross(q - peak).normalized()
				if n.dot(peak - mid) < 0.0:
					n = -n
				b.tri([peak, n, GOLD, Vector2(2, 0.2), beat], [p, n, GOLD, Vector2(2, 1), beat], [q, n, GOLD, Vector2(2, 1), beat])
		var frame := PackedVector3Array(rim)
		frame.append(rim[0])
		WS._wire(b, frame, r * 0.04, Color(0.72, 0.5, 0.16))
	var prof := [[0.0, r * 0.5], [r * 0.09, r * 0.48], [r * 0.2, -r * 0.45], [r * 0.17, -r * 0.45]]
	for i in prof.size() - 1:
		for j in 8:
			var q := []
			for e: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var o := Vector3(cos(TAU * (e.y % 8) / 8.0), 0, sin(TAU * (e.y % 8) / 8.0))
				q.append([tip + o * float(prof[e.x][0]) + Vector3.UP * float(prof[e.x][1]), (o + Vector3.UP * (0.15 if i < 2 else -1.0)).normalized(), Color(0.6, 0.41, 0.13), Vector2.ZERO, Vector2.ZERO])
			b.quad(q[0], q[1], q[2], q[3])
	glows.append([mid, r * 2.6, Color(1.0, 0.75, 0.32)])


# ---------------------------------------------------------------- town buildings

# A row along the top band, front and back, on the face that is really there (F, G and H step back, and H steps down).
static func _eaves(b: WS.Bag, glows: Array, holder: Node3D, s: Vector3, walls: Array) -> void:
	var faces := PackedVector3Array()
	for n in holder.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.mesh != null and mi.visible and not mi.has_meta("extra"):
			faces.append_array(load("res://scripts/models.gd")._to_holder(mi, holder) * mi.mesh.get_faces())
	if faces.is_empty():
		return
	var skin := TriangleMesh.new()
	skin.create_from_faces(faces)
	var box: AABB = walls[0]
	for w: AABB in walls:
		box = box.merge(w)
	var d := WS.Dice.new(int(box.size.x * 100.0))
	for side: float in [1.0, -1.0]:
		var run := []
		var was := Vector2.INF
		var n := maxi(2, int(round((box.size.x - 0.1) / 0.3)))
		for i in n + 2:
			var x := box.position.x + 0.05 + (box.size.x - 0.1) * i / n
			var here := Vector2.INF   # (how far out the wall stands there, and how high it goes)
			if i <= n:
				for w: AABB in walls:
					if x < w.position.x or x > w.end.x or w.end.y < box.size.y * 0.5:
						continue
					var z := w.end.z if side > 0.0 else -w.position.z
					if here == Vector2.INF or z > here.x + 0.01 or (absf(z - here.x) < 0.02 and w.end.y > here.y):
						here = Vector2(z, w.end.y)
			if here != was and run.size() > 1:
				_row(b, glows, run, side, d)
			if here != was:
				run = []
				was = here
			if here == Vector2.INF:
				continue
			var y := here.y - 0.05 * s.y
			var from := Vector3(x, y, side * (here.x + 1.0))
			var hit := skin.intersect_segment(from, from + Vector3(0, 0, -side * 1.3))
			run.append(Vector3(x, y, side * here.x) if hit.is_empty() else hit["position"])


static func _row(b: WS.Bag, glows: Array, run: Array, side: float, d: WS.Dice) -> void:
	var face := -INF
	for p: Vector3 in run:
		face = maxf(face, p.z * side)
	var a: Vector3 = run[0]
	var e: Vector3 = run[-1]
	var n := maxi(1, int(round((e.x - a.x) / 1.2)))
	var path := PackedVector3Array()
	for i in n + 1:
		var p := Vector3(lerpf(a.x, e.x, float(i) / n), a.y, side * (face + 0.022))
		var clip := PackedVector3Array([p + Vector3(0, 0, -0.024), p + Vector3(0, 0, 0.012)])
		WS._wire(b, clip, 0.009, WS.WIRE.darkened(0.3))
		if i < n:
			for j in 8:
				var t := j / 8.0
				path.append(p + Vector3((e.x - a.x) / n * t, -0.2 * 4.0 * t * (1.0 - t), 0))
		else:
			path.append(p)
	_string(b, glows, path, Vector3(0, 0, -side * 1e6), null, 0.3, BIG * 1.35, d)   # (seen from the street)
