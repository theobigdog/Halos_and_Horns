# What a fire lies on (Dec 26: a puddle of Liquid Fire was one stiff disc, tilted as the spot under its middle: over a kink in a roof, past
# the end of a wall's top or down a stair it stuck out into the air like a sheet; Hellfire's ball hung over edges the same way, and both
# showed through steps and floors above them).
#
# From the fire's middle outward, over a grid: how high the ground is and how much room there is above it; and straight out to SIDES sides,
# how far it goes before a wall or an edge ends it. What can only be got to round a corner (behind the end of a wall, past the jamb of a
# door) is not in the fire. In the open it is one plane, and the fires are drawn as they always were: that takes a few rays and no more.
#
# Only what never moves counts (throw_start.gd: no props, disguises, players, doors that stand open, rides), so every screen finds the same,
# and a prop and a demon dressed as one make no difference to a fire.
#
# burns(): is that spot in the fire as it is seen? main.gd asks it on top of how far and how high a fire reaches, which are as they were:
# behind a wall, or up on the floor above, there is no fire to be seen and none to burn in.
extends RefCounted

const ThrowStart = preload("res://scripts/throw_start.gd")

# (all first guesses, in meters)
const CLIMB := 0.5        # a step this high it still goes up (Liquid Fire not so high: liquid_fire.gd)
const LOW := 0.12         # ...or as low as this it creeps under something
const STEEP := 0.35       # what leans more than this (the normal's y) is a wall
const LEVEL := 0.05       # so far from the plane is still the plane
const FOLD := 0.02        # so close to where two planes meet is a fold
const JUMP := 0.04        # so much between two spots a hair apart is a step
const FINE := 0.01        # how closely its surface is cut
const EXACT := 0.05       # how closely an edge is looked for
const BESIDE := 0.3       # feet this far past the edge still burn
const POST := 0.3         # what is narrower than this the fire goes round: there is no shadow behind it
const OPEN := 9.0         # nothing above
const SIDES := 48         # to so many sides it is measured how far the ground goes
const KEEP_MS := 40000    # (the same fire is asked for by its look and by whoever decides who burns)

enum {ON, WALL, EDGE}     # what ends it to one side: nothing, something in its way, or no more ground

var at := Vector3.ZERO    # the fire's middle
var reach := 1.0          # half the square it looks over
var low := -0.5           # nothing lower than this from the middle, or higher than that, is in the fire (main.gd's own numbers)
var high := 1.5
var tall := 4.0           # how high its flames go
var climb := CLIMB
var cells := 10
var found := false        # false: it lies on something else than the map (a crate): drawn as it always was
var plane := true
var normal := Vector3.UP
var middle := Vector3.ZERO   # the ground under the middle
var cap := OPEN           # (plane) the room above it
var holes := false        # it does not go all the way out to every side
var rays := 0             # (for the tests)
var _h := PackedFloat32Array()    # a height for every corner of the grid, NAN where the fire does not get
var _n := PackedVector3Array()
var _cap := PackedFloat32Array()
var _edges := {}
var _mesh: ArrayMesh
var _cut_so_far := []     # its triangles' corners
var _next := 0            # the cell to cut next
var _link := PackedByteArray()    # from each corner to the next along x, and along z: can one get across? (0 not asked yet, 1 yes, 2 no)
var _ways := PackedFloat32Array()
var _ends := PackedByteArray()
var _space: PhysicsDirectSpaceState3D
var _query := PhysicsRayQueryParameters3D.new()
var _solid := {}          # collider -> does it count

static var _kept := {}


static func of(world: World3D, spot: Vector3, half: float, lowest: float, highest: float, flames: float, n: int, step := CLIMB) -> RefCounted:
	var key := [world.get_rid(), spot.snapped(Vector3.ONE * 0.005), snappedf(half, 0.01), highest]
	var now := Time.get_ticks_msec()
	if _kept.has(key) and now - int(_kept[key][1]) < KEEP_MS:
		return _kept[key][0]
	for k: Array in _kept.keys():
		if now - int(_kept[k][1]) > KEEP_MS:
			_kept.erase(k)
	var l = load("res://scripts/fire_lay.gd").new()
	l.at = spot
	l.reach = half
	l.low = lowest
	l.high = highest
	l.tall = flames
	l.climb = step
	l.cells = n
	l._space = world.direct_space_state
	l._look()
	l._space = null
	l._solid.clear()
	_kept[key] = [l, now]
	return l


# ---------------------------------------------------------------- feeling it out

func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var skip: Array[RID] = []
	_query.collision_mask = ThrowStart.MASK
	_query.exclude = skip
	_query.to = to
	for i in 12:
		rays += 1
		_query.from = from
		var hit := _space.intersect_ray(_query)
		if hit.is_empty():
			return hit
		var c: Object = hit["collider"]
		if not _solid.has(c):
			_solid[c] = ThrowStart.never_moves(c) or ThrowStart.shut(c)
		if not _solid[c]:
			skip.append(hit["rid"])
			_query.exclude = skip
			continue
		if hit["normal"].y > 0.2 and _is_ramp(c, hit["shape"]):   # (the smooth ramp over a stair, that nobody sees: the steps are under it)
			from = hit["position"] + (to - from).normalized() * 0.004
			continue
		return hit
	return {}


static func _is_ramp(c: Object, shape: int) -> bool:
	if not c is CollisionObject3D or shape < 0:
		return false
	var owner = (c as CollisionObject3D).shape_owner_get_owner((c as CollisionObject3D).shape_find_owner(shape))
	return owner is CollisionShape3D and owner.shape != null and owner.shape.has_meta("ramp")


func _open(a: Vector3, b: Vector3) -> bool:
	return _ray(a, b).is_empty()


# The ground under a spot, as [height, normal]; [] if there is none that far down, or only something steep.
func _down(from: Vector3, deep: float) -> Array:
	var hit := _ray(from, from + Vector3.DOWN * deep)
	if hit.is_empty() or hit["normal"].y < STEEP:
		return []
	return [hit["position"].y, hit["normal"]]


func _room(p: Vector3) -> float:
	var hit := _ray(p + Vector3.UP * 0.05, p + Vector3.UP * tall)
	return OPEN if hit.is_empty() else hit["position"].y - p.y


func _look() -> void:
	var c := _down(at + Vector3.UP * 0.3, 0.3 - low)
	if c.is_empty():
		return
	found = true
	middle = Vector3(at.x, c[0], at.z)
	normal = c[1]
	cap = _room(middle)
	if not _one_plane():
		plane = false
		_grid()
		_go_out()


func plane_y(x: float, z: float) -> float:
	return middle.y - (normal.x * (x - middle.x) + normal.z * (z - middle.z)) / normal.y


# Is it all one plane, open to all sides and with the same room above?
func _one_plane() -> bool:
	for i in 12:
		var a := TAU * (i + 0.5) / 8.0 if i < 8 else TAU * (i - 8) / 4.0
		var r := reach * (0.92 if i < 8 else 0.46)
		var p := Vector3(at.x + cos(a) * r, 0.0, at.z + sin(a) * r)
		p.y = plane_y(p.x, p.z)
		if p.y < at.y + low or p.y > at.y + high:
			return false   # (a steep roof: some of it is past what burns)
		var lift := Vector3.UP * minf(0.25, cap * 0.5)
		if not _open(middle + lift, p + lift):
			return false
		var hit := _down(p + lift, lift.y + LEVEL)
		if hit.is_empty() or absf(hit[0] - p.y) > LEVEL or (hit[1] as Vector3).dot(normal) < 0.97:
			return false
		if absf(_room(p) - cap) > 0.06:
			return false
	return true


func _spot(i: int) -> Vector2:
	var m := cells + 1
	return Vector2(at.x + ((i % m) * 2.0 / cells - 1.0) * reach, at.z + ((i / m) * 2.0 / cells - 1.0) * reach)


func _point(i: int) -> Vector3:
	var s := _spot(i)
	return Vector3(s.x, _h[i], s.y)


# The heights, from the middle out: first its row and its column of corners, then sideways from the one of the two that climbs. (So what is
# left to be asked, whether anything thin stands between two corners that were both got to, is along level ground, where one ray does for many.)
func _grid() -> void:
	var m := cells + 1
	_h.resize(m * m)
	_h.fill(NAN)
	_n.resize(m * m)
	_n.fill(Vector3.UP)
	_cap.resize(m * m)
	_cap.fill(OPEN)
	_link.resize(m * m * 2)
	_link.fill(0)
	var mid := cells / 2
	var first := mid * m + mid
	_h[first] = middle.y
	_n[first] = normal
	_cap[first] = cap
	var arms := [[first], [first]]
	var climbs := [0, 0]
	for along in 2:
		for s: int in [1, -1]:
			for k in mid:
				var i := first + (1 if along == 0 else m) * s * k
				var j := i + (1 if along == 0 else m) * s
				if not _take(i, j):
					break
				arms[along].append(j)
				climbs[along] += 1 if absf(_h[j] - _h[i]) > LEVEL else 0
	var todo: Array = arms[0] + arms[1] if climbs[0] >= climbs[1] else arms[1] + arms[0]
	var next := 0
	while next < todo.size():
		var i: int = todo[next]
		next += 1
		for j: int in _beside(i):
			if is_nan(_h[j]) and _take(i, j):
				todo.append(j)
	_ask_links()


# From one corner to the one beside it, if one can.
func _take(i: int, j: int) -> bool:
	var got := _step(_point(i), _cap[i], _spot(j))
	_link[_between(i, j)] = 2 if got.is_empty() else 1
	if got.is_empty():
		return false
	_h[j] = got[0]
	_n[j] = got[1]
	_cap[j] = _room(_point(j))
	return true


func _between(i: int, j: int) -> int:
	return mini(i, j) * 2 + (0 if absi(i - j) == 1 else 1)


# From one bit of ground to a spot beside it: at the height of a step, or creeping, then down onto whatever is there.
func _step(a: Vector3, over: float, to: Vector2) -> Array:
	for lift: float in [minf(climb, over - 0.08), LOW]:
		if lift < LOW:
			continue
		var there := Vector3(to.x, a.y + lift, to.y)
		if _open(Vector3(a.x, a.y + lift, a.z), there):
			return _onto(there)
	return []


# ...down onto it, if it is no lower and no higher than the fire goes.
func _onto(there: Vector3) -> Array:
	var got := _down(there, there.y - (at.y + low))
	return got if not got.is_empty() and got[0] <= at.y + high else []


# What the heights did not tell: does anything stand between two corners beside each other?
func _ask_links() -> void:
	var m := cells + 1
	for along in 2:
		var by := 1 if along == 0 else m
		for line in m:
			var k := 0
			while k < cells:
				var i := line * m + k if along == 0 else k * m + line
				k += 1
				if _link[i * 2 + along] != 0 or is_nan(_h[i]) or is_nan(_h[i + by]):
					continue
				var j := i + by
				var least := minf(_cap[i], _cap[j])
				if absf(_h[j] - _h[i]) > LEVEL:   # (a step: from the one nearer to the middle)
					var a := i if _spot(i).distance_squared_to(Vector2(at.x, at.z)) < _spot(j).distance_squared_to(Vector2(at.x, at.z)) else j
					_link[i * 2 + along] = 1 if _h[i + j - a] - _h[a] < climb and not _step(_point(a), _cap[a], _spot(i + j - a)).is_empty() else 2
					continue
				while k < cells and _link[j * 2 + along] == 0 and not is_nan(_h[j + by]) and absf(_h[j + by] - _h[i]) < LEVEL:
					j += by
					k += 1
					least = minf(least, _cap[j])
				_ask_row(i, j, by, along, maxf(minf(climb, least - 0.08), LOW))


# A whole level run of them with one ray, and on from whatever is met.
func _ask_row(i: int, j: int, by: int, along: int, lift: float) -> void:
	while i < j:
		var a := _point(i) + Vector3.UP * lift
		var b := _point(j) + Vector3.UP * lift
		var hit := _ray(a, b)
		var free: int = (j - i) / by if hit.is_empty() else mini(int(a.distance_to(hit["position"]) / a.distance_to(b) * ((j - i) / by)), (j - i) / by - 1)
		for n in free:
			_link[(i + n * by) * 2 + along] = 1
		i += free * by
		if hit.is_empty():
			return
		var low_open := lift > LOW and _open(_point(i) + Vector3.UP * LOW, _point(i + by) + Vector3.UP * LOW)   # (it creeps under)
		_link[i * 2 + along] = 1 if low_open else 2
		i += by


# How far the ground goes, straight out to every side. As long as the grid has it all round, it need not be felt out again.
func _go_out() -> void:
	_ways.resize(SIDES)
	_ways.fill(reach)
	_ends.resize(SIDES)
	_ends.fill(ON)
	var whole := PackedByteArray()
	whole.resize(cells * cells)
	var m := cells + 1
	var all := true
	for c in whole.size():
		var i := c / cells * m + c % cells
		whole[c] = 1 if _link[i * 2] == 1 and _link[i * 2 + 1] == 1 and _link[(i + m) * 2] == 1 and _link[(i + 1) * 2 + 1] == 1 else 0
		all = all and whole[c] == 1
	if all:
		return
	# (every other side first: between two that end at the same wall or edge the one between them needs no feeling out)
	for k: int in range(0, SIDES, 2) + range(1, SIDES, 2):
		var a := posmod(k - 1, SIDES)
		var b := (k + 1) % SIDES
		if k % 2 == 1 and _ends[a] != ON and _ends[a] == _ends[b] and absf(_ways[a] - _ways[b]) < 0.35 * minf(_ways[a], _ways[b]):
			_ways[k] = 2.0 * cos(TAU / SIDES) * _ways[a] * _ways[b] / (_ways[a] + _ways[b])   # (a straight line through those two)
			_ends[k] = _ends[a]
			continue
		var d := Vector2.from_angle(TAU * k / SIDES)
		var go := _on_grid(d, whole)
		if go >= reach:
			continue
		var from := middle
		var over := cap
		if go > 0.0:
			var p := Vector2(at.x, at.z) + d * go
			var i := _nearest(d * go)
			var top := _h[i]
			for j: int in _beside(i):   # (it may be up on the next step)
				top = maxf(top, _h[j]) if absf(_h[j] - _h[i]) < climb else top
			var g := _down(Vector3(p.x, top + minf(0.3, _cap[i] - 0.05), p.y), 1.2)
			if g.is_empty():
				go = 0.0
			else:
				from = Vector3(p.x, g[0], p.y)
				over = _cap[i]
		var end := _walk(from, over, d, reach - go)
		_ways[k] = go + end[0]
		_ends[k] = end[1]
	_past_posts()
	# (what was only got to round a corner is not in the fire)
	for i in _h.size():
		var d := _spot(i) - Vector2(at.x, at.z)
		if not is_nan(_h[i]) and d.length() > way(d) + 0.12:
			_h[i] = NAN
	for k in SIDES:
		holes = holes or _ways[k] < reach


# How far one gets to that side over cells that are ground all round.
func _on_grid(d: Vector2, whole: PackedByteArray) -> float:
	var go := 0.0
	while go < reach:
		var next := minf(go + reach / cells, reach)
		var c := (d * next * 0.999 / reach * 0.5 + Vector2(0.5, 0.5)) * cells
		if whole[int(c.y) * cells + int(c.x)] == 0:
			break
		go = next
	return go


func _nearest(d: Vector2) -> int:   # the corner of the grid nearest to it
	var g := (d / reach * 0.5 + Vector2(0.5, 0.5)) * cells
	return clampi(roundi(g.y), 0, cells) * (cells + 1) + clampi(roundi(g.x), 0, cells)


# On from a spot of ground, straight ahead and a bit at a time: how far it goes, `far` at most, and what ends it there.
func _walk(from: Vector3, over: float, d: Vector2, far: float) -> Array:
	var ahead := Vector3(d.x, 0.0, d.y)
	var gone := 0.0
	while far - gone > 0.005:
		var go := minf(reach * 2.0 / cells, far - gone)
		var wall := -1.0
		var got := []
		var up := from
		for lift: float in [minf(climb, over - 0.08), LOW]:
			if lift < LOW:
				continue
			up = from + Vector3.UP * lift
			var hit := _ray(up, up + ahead * go)
			if hit.is_empty():
				wall = -1.0
				got = _onto(up + ahead * go)
				break
			wall = (hit["position"] as Vector3).distance_to(up)
		if wall >= 0.0:
			return [gone + wall, WALL]
		if got.is_empty():
			var lo := 0.0
			while go - lo > EXACT:
				var t := (lo + go) * 0.5
				if _onto(up + ahead * t).is_empty():
					go = t
				else:
					lo = t
			return [gone + lo, EDGE]
		gone += go
		from = Vector3(up.x + ahead.x * go, got[0], up.z + ahead.z * go)
		over = _room(from) if far - gone > 0.005 else over
	return [far, ON]


# A post, a table's leg, a lamp's foot: the fire closes behind it.
func _past_posts() -> void:
	var w := _ways.duplicate()
	for k in SIDES:
		if _ends[k] != WALL or w[posmod(k - 1, SIDES)] < w[k] + POST:   # (the first of some that are in the way together)
			continue
		var n := 1
		while n < SIDES / 4 and _ends[(k + n) % SIDES] == WALL and absf(w[(k + n) % SIDES] - w[(k + n - 1) % SIDES]) < POST:
			n += 1
		var next := w[(k + n) % SIDES]
		var a := Vector2.from_angle(TAU * k / SIDES) * w[k]
		var b := Vector2.from_angle(TAU * (k + n - 1) / SIDES) * w[(k + n - 1) % SIDES]
		if next < b.length() + POST or a.distance_to(b) + TAU / SIDES * minf(a.length(), b.length()) > POST:
			continue
		for i in n:
			_ways[(k + i) % SIDES] = lerpf(w[posmod(k - 1, SIDES)], next, (i + 1.0) / (n + 1.0))
			_ends[(k + i) % SIDES] = _ends[posmod(k - 1, SIDES)]


# How far it goes in that direction (from the middle).
func way(d: Vector2) -> float:
	if _ways.is_empty():
		return reach
	var a := fposmod(d.angle() / TAU * SIDES, SIDES)
	var k := int(a) % SIDES
	return lerpf(_ways[k], _ways[(k + 1) % SIDES], a - floorf(a))


func ways() -> PackedFloat32Array:
	return _ways


# ---------------------------------------------------------------- its surface, cut where the ground is

# Between two corners of the grid (a's height is known): [joined?, how far along the fold or a's end is, the height there, how far along b's end
# is, the height there]. NAN: no fold, or nothing on that side.
func _edge(a: int, b: int) -> Array:
	var key := Vector2i(mini(a, b), maxi(a, b))
	if not _edges.has(key):
		_edges[key] = _cut(key.x, key.y)
	var e: Array = _edges[key]
	if a <= b:
		return e
	return [e[0], 1.0 - e[3], e[4], 1.0 - e[1], e[2]]


func _cut(a: int, b: int) -> Array:
	var ha := _h[a]
	var hb := _h[b]
	if is_nan(ha) and is_nan(hb):
		return [false, NAN, NAN, NAN, NAN]
	var pa := _spot(a)
	var pb := _spot(b)
	var long := pa.distance_to(pb)
	if is_nan(ha) or is_nan(hb):
		var turned := is_nan(ha)
		var from := pb if turned else pa
		var to := pa if turned else pb
		var end := _end(from, to, hb if turned else ha, _n[b if turned else a], long)
		return [false, NAN, NAN, 1.0 - end[0], end[1]] if turned else [false, end[0], end[1], NAN, NAN]
	# both: one plane, two that meet in a fold, or a step
	var d := pb - pa
	var sa := -(_n[a].x * d.x + _n[a].z * d.y) / _n[a].y
	var sb := -(_n[b].x * d.x + _n[b].z * d.y) / _n[b].y
	if absf(ha + sa - hb) < FOLD and absf(hb - sb - ha) < FOLD:
		return [true, NAN, NAN, NAN, NAN]
	var top := maxf(ha, hb) + 0.3
	if absf(sa - sb) > 0.02:
		var t := (hb - sb - ha) / (sa - sb)
		if t > 0.02 and t < 0.98:
			var there := _at_way(pa, pb, t, minf(top, ha + sa * t + 0.3))
			if not there.is_empty() and absf(there[0] - ha - sa * t) < FOLD:
				return [true, t, there[0], t, there[0]]
	var lo := 0.0
	var hi := 1.0
	var yl := ha
	var yh := hb
	while absf(yh - yl) > JUMP:
		if (hi - lo) * long < FINE:
			return [false, lo, yl, hi, yh]
		var t := (lo + hi) * 0.5
		var there := _at_way(pa, pb, t, top)
		if there.is_empty():
			return [false, lo, yl, hi, yh]
		if absf(there[0] - yl) > absf(yh - there[0]):
			hi = t
			yh = there[0]
		else:
			lo = t
			yl = there[0]
	return [true, NAN, NAN, NAN, NAN]


func _at_way(pa: Vector2, pb: Vector2, t: float, from: float) -> Array:
	var p := pa.lerp(pb, t)
	return _down(Vector3(p.x, from, p.y), from - (at.y + low))


# How far the ground goes from one spot toward another, and how high it is there: up to the wall, or to the edge.
func _end(from: Vector2, to: Vector2, h: float, n: Vector3, long: float) -> Array:
	var d := to - from
	var slope := -(n.x * d.x + n.z * d.y) / n.y
	var hit := _ray(Vector3(from.x, h + LOW, from.y), Vector3(to.x, h + LOW + slope, to.y))
	var most := 1.0
	if not hit.is_empty():
		most = clampf(from.distance_to(Vector2(hit["position"].x, hit["position"].z)) / long, 0.0, 1.0)
	var good := func(t: float) -> Array:
		var want := h + slope * t
		if want < at.y + low or want > at.y + high:
			return []
		var got := _at_way(from, to, t, want + LOW)
		return got if not got.is_empty() and absf(got[0] - want) < JUMP + 0.25 * long * t else []
	var last: Array = good.call(most * 0.995)
	if not last.is_empty():
		return [most, last[0]]
	var lo := 0.0
	var hi := most
	var y := h
	while (hi - lo) * long > FINE:
		var t := (lo + hi) * 0.5
		var got: Array = good.call(t)
		if got.is_empty():
			hi = t
		else:
			lo = t
			y = got[0]
	return [lo, y]


# The surface as a mesh about the middle (`at`): UV 0 to 1 over the square. Every cell is cut where its ground ends, and folded where it folds.
# Cut when first asked for (whoever only decides who burns has no use for it), a bit at a time: null until it is done. `usec`: how long
# this call may take (a stair takes 5 ms in all, too much for one frame while somebody runs about pouring). `rim`: where the picture on it ends
# (of the way out to the square's side). Ground nearly too high or too low for the fire is drawn that far out, so that it ends there
# as raggedly as anywhere.
func mesh(world: World3D, rim := 0.9, usec := 1000000) -> ArrayMesh:
	if _mesh != null:
		return _mesh
	_space = world.direct_space_state
	var until := Time.get_ticks_usec() + usec
	var v := _cut_so_far
	var m := cells + 1
	while _next < cells * cells and Time.get_ticks_usec() < until:
		var x := _next % cells
		var z := _next / cells
		_next += 1
		var ring := [z * m + x, z * m + x + 1, (z + 1) * m + x + 1, (z + 1) * m + x]
		if not ring.all(func(i: int) -> bool: return is_nan(_h[i])):
			_cell(v, ring)
	_space = null
	_solid.clear()
	if _next < cells * cells:
		return null
	var out := ArrayMesh.new()
	_mesh = out
	if v.is_empty():
		return out
	var uv := PackedVector2Array()
	uv.resize(v.size())
	var up := PackedVector3Array()
	up.resize(v.size())
	up.fill(Vector3.UP)
	for i in v.size():
		var d := Vector2(v[i].x, v[i].z) / reach
		var climbed: float = v[i].y / (high if v[i].y > 0.0 else low)
		uv[i] = d * maxf(1.0, climbed * rim / maxf(d.length(), 0.05)) * 0.5 + Vector2(0.5, 0.5)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array(v)
	arr[Mesh.ARRAY_NORMAL] = up
	arr[Mesh.ARRAY_TEX_UV] = uv
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out


func _cell(v: Array, ring: Array) -> void:
	var e := []
	for k in 4:
		e.append(_edge(ring[k], ring[(k + 1) % 4]))
	var way := func(k: int, t: float, y: float) -> Vector3:
		var p := _spot(ring[k]).lerp(_spot(ring[(k + 1) % 4]), t)
		return Vector3(p.x, y, p.y)
	var cuts := range(4).filter(func(k: int) -> bool: return not e[k][0])
	if cuts.is_empty():
		var folds := range(4).filter(func(k: int) -> bool: return not is_nan(e[k][1]))
		var c := ring.map(func(i: int) -> Vector3: return _point(i))
		if folds.size() == 2:   # (one fold across it: two flat bits)
			var f0: int = folds[0]
			var f1: int = folds[1]
			var p0: Vector3 = way.call(f0, e[f0][1], e[f0][2])
			var p1: Vector3 = way.call(f1, e[f1][1], e[f1][2])
			var one := [p0]
			for k in range(f0 + 1, f1 + 1):
				one.append(c[k])
			one.append(p1)
			var two := [p1]
			for k in range(f1 + 1, f0 + 5):
				two.append(c[k % 4])
			two.append(p0)
			_fan(v, one)
			_fan(v, two)
		elif absf(c[0].y - c[2].y) <= absf(c[1].y - c[3].y):
			_fan(v, c)
		else:
			_fan(v, [c[1], c[2], c[3], c[0]])
		return
	# a step right across it: over its front too, from the upper one's edge down to the lower
	var steps := cuts.filter(func(k: int) -> bool: return not is_nan(e[k][1]) and not is_nan(e[k][3]) and absf(e[k][2] - e[k][4]) <= CLIMB)
	if steps.size() == 2 and cuts.size() == 2:
		var s0: int = steps[0]
		var s1: int = steps[1]
		_fan(v, [way.call(s0, e[s0][1], e[s0][2]), way.call(s0, e[s0][3], e[s0][4]), way.call(s1, e[s1][1], e[s1][2]), way.call(s1, e[s1][3], e[s1][4])])
	# each run of corners that hang together, from one cut to the next
	for q in cuts.size():
		var from: int = cuts[q]
		var to: int = cuts[(q + 1) % cuts.size()]
		var first := (from + 1) % 4
		if is_nan(_h[ring[first]]):
			continue
		var poly := []
		if not is_nan(e[from][3]):
			poly.append(way.call(from, e[from][3], e[from][4]))
		var k := first
		while true:
			poly.append(_point(ring[k]))
			if k == to:
				break
			if not is_nan(e[k][1]):
				poly.append(way.call(k, e[k][1], e[k][2]))
			k = (k + 1) % 4
		if not is_nan(e[to][1]):
			poly.append(way.call(to, e[to][1], e[to][2]))
		_fan(v, poly)


func _fan(v: Array, poly: Array) -> void:
	for i in range(1, poly.size() - 1):
		var a: Vector3 = poly[0]
		var b: Vector3 = poly[i]
		var c: Vector3 = poly[i + 1]
		if (b - a).cross(c - a).length_squared() > 1e-10:
			v.append_array([a - at, b - at, c - at])


# ---------------------------------------------------------------- for the shaders

func bumpy() -> bool:
	return found and (not plane or normal.y < 0.995 or cap < tall)


# How high the ground is (red, from the middle) and the room above it (green), over the square.
func texture() -> ImageTexture:
	var m := 2 if plane else cells + 1
	var img := Image.create(m, m, false, Image.FORMAT_RGH)
	if plane:
		for i in 4:
			var x := at.x + (i % 2 * 2 - 1) * reach
			var z := at.z + (i / 2 * 2 - 1) * reach
			img.set_pixel(i % 2, i / 2, Color(plane_y(x, z) - at.y, cap, 0.0))
		return ImageTexture.create_from_image(img)
	# (where there is none: as high as the nearest there is. The room: the least of a spot's and its neighbors', so that no flame leans into
	# the edge of what is above)
	var h := _h.duplicate()
	var room := _cap.duplicate()
	for turn in cells:
		var more := {}
		for i in h.size():
			if is_nan(h[i]):
				var near := _beside(i).filter(func(j: int) -> bool: return not is_nan(h[j]))
				if not near.is_empty():
					more[i] = near.reduce(func(sum: float, j: int) -> float: return sum + h[j], 0.0) / near.size()
		if more.is_empty():
			break
		for i: int in more:
			h[i] = more[i]
			room[i] = OPEN
	for i in h.size():
		var least := room[i]
		for j: int in _beside(i):
			if not is_nan(_h[j]):
				least = minf(least, _cap[j])
		img.set_pixel(i % m, i / m, Color((middle.y if is_nan(h[i]) else h[i]) - at.y, least, 0.0))
	return ImageTexture.create_from_image(img)


func _beside(i: int) -> Array:
	var m := cells + 1
	var out := []
	for s: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var x := i % m + s.x
		var z := i / m + s.y
		if x >= 0 and z >= 0 and x < m and z < m:
			out.append(z * m + x)
	return out


# How far it goes to every side, from +x by +z.
func sides() -> ImageTexture:
	var img := Image.create(SIDES, 1, false, Image.FORMAT_RH)
	for k in SIDES:
		img.set_pixel(k, 0, Color(reach if _ways.is_empty() else _ways[k], 0.0, 0.0))
	return ImageTexture.create_from_image(img)


# The lowest and the highest of it, from the spot.
func heights() -> Vector2:
	var low := 0.0
	var high := 0.0
	if plane:
		for i in 4:
			var y := plane_y(at.x + (i % 2 * 2 - 1) * reach, at.z + (i / 2 * 2 - 1) * reach) - at.y
			low = minf(low, y)
			high = maxf(high, y)
	else:
		for h in _h:
			if not is_nan(h):
				low = minf(low, h - at.y)
				high = maxf(high, h - at.y)
	return Vector2(low, high)


func texels() -> float:
	return 2.0 if plane else cells + 1.0


# The spot of ground nearest to one in the square, about the middle, and the room above it (w). `not_here`: spots already taken.
func ground(x: float, z: float, not_here := []) -> Vector4:
	if plane:
		return Vector4(x, plane_y(at.x + x, at.z + z) - at.y, z, cap)
	var best := -1
	var least := INF
	for i in _h.size():
		if is_nan(_h[i]) or i in not_here:
			continue
		var s := _spot(i) - Vector2(at.x + x, at.z + z)
		if s.length_squared() < least:
			least = s.length_squared()
			best = i
	if best < 0:
		return Vector4(0.0, middle.y - at.y, 0.0, cap)
	not_here.append(best)
	var p := _point(best) - at
	return Vector4(p.x, p.y, p.z, _cap[best])


# ---------------------------------------------------------------- who burns

# Is there fire where these feet are? (How far from the middle and how high is main.gd's to say.)
func burns(feet: Vector3) -> bool:
	if not found:
		return true
	if plane:
		return feet.y - plane_y(feet.x, feet.z) < cap
	var d := Vector2(feet.x - at.x, feet.z - at.z)
	if d.length() > way(d) + BESIDE:
		return false   # (behind the wall, or well past the edge)
	var near := maxf(BESIDE, reach * 2.0 / cells * 0.75)
	var best := -1
	var least := pow(reach * 3.0 / cells, 2.0)
	for i in _h.size():
		if is_nan(_h[i]):
			continue
		var off := _spot(i).distance_squared_to(Vector2(feet.x, feet.z))
		if off <= near * near and _in_flames(i, feet.y):
			return true
		if off < least:
			least = off
			best = i
	return best >= 0 and least > near * near and _in_flames(best, feet.y)   # (by an edge the nearest corner of the grid can be some way off)


func _in_flames(i: int, y: float) -> bool:
	return y - _h[i] > -0.5 and y - _h[i] < _cap[i]
