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
const CLIMB := 0.5        # a step this high it still goes up
const LOW := 0.12         # ...or as low as this it creeps under something
const STEEP := 0.35       # what leans more than this (the normal's y) is a wall
const LEVEL := 0.05       # so far from the plane is still the plane
const EXACT := 0.05       # how closely an edge is looked for
const BESIDE := 0.3       # feet this far past the edge still burn
const POST := 0.3         # what is narrower than this the fire goes round: there is no shadow behind it
const OPEN := 9.0         # nothing above
const FEW := 4            # so many spots of the grid
const SIDES := 48         # to so many sides it is measured how far the ground goes
const FINE := 4           # ...and so much finer where it jumps: at the end of a wall, the jamb of a door
const ALL_SIDES := SIDES * FINE
const KEEP_MS := 40000    # (the same fire is asked for by its look and by whoever decides who burns)

enum {ON, WALL, EDGE}     # what ends it to one side: nothing, something in its way, or no more ground

var at := Vector3.ZERO    # the fire's middle
var reach := 1.0          # half the square it looks over
var low := -0.5           # nothing lower than this from the middle, or higher than that, is in the fire (main.gd's own numbers)
var high := 1.5
var tall := 4.0           # how high its flames go
var wet := false          # a liquid: up a step onto level ground, not onto the sloping top of the wall beside a stair
var cells := 10
var found := false        # false: it lies on something else than the map (a crate): drawn as it always was
var plane := true
var normal := Vector3.UP
var middle := Vector3.ZERO   # the ground under the middle
var cap := OPEN           # (plane) the room above it
var holes := false        # it does not go all the way out to every side
var rays := 0             # (for the tests)
var _h := PackedFloat32Array()    # a height for every corner of the grid, NAN where the fire does not get
var _cap := PackedFloat32Array()
var _lean := PackedVector2Array() # how the ground rises there along x and z
var _link := PackedByteArray()    # from each corner to the next along x, and along z: can one get across? (0 not asked yet, 1 yes, 2 no)
var _ways := PackedFloat32Array()
var _ends := PackedByteArray()
var _fine := PackedFloat32Array()   # the same to ALL_SIDES sides
var _space: PhysicsDirectSpaceState3D
var _query := PhysicsRayQueryParameters3D.new()
var _solid := {}          # collider -> does it count

static var _kept := {}


static func of(world: World3D, spot: Vector3, half: float, lowest: float, highest: float, flames: float, n: int, liquid := false) -> RefCounted:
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
	l.wet = liquid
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
	_cap.resize(m * m)
	_cap.fill(OPEN)
	_lean.resize(m * m)
	_lean.fill(Vector2.ZERO)
	_link.resize(m * m * 2)
	_link.fill(0)
	var mid := cells / 2
	var first := mid * m + mid
	_h[first] = middle.y
	_lean[first] = _rise(normal)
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
	_lean[j] = _rise(got[1])
	_cap[j] = _room(_point(j))
	return true


func _between(i: int, j: int) -> int:
	return mini(i, j) * 2 + (0 if absi(i - j) == 1 else 1)


# From one bit of ground to a spot beside it: at the height of a step, or creeping, then down onto whatever is there.
func _step(a: Vector3, over: float, to: Vector2) -> Array:
	for lift: float in [minf(CLIMB, over - 0.08), LOW]:
		if lift < LOW:
			continue
		var there := Vector3(to.x, a.y + lift, to.y)
		if _open(Vector3(a.x, a.y + lift, a.z), there):
			return _onto(there, a)
	return []


# ...down onto it, if it is no lower and no higher than the fire goes.
func _onto(there: Vector3, from: Vector3) -> Array:
	var got := _down(there, there.y - (at.y + low))
	if got.is_empty() or got[0] > at.y + high:
		return []
	if wet and got[1].y < 0.95 and got[0] > from.y + LOW:
		var n: Vector3 = got[1]
		if got[0] - from.y > LOW - (n.x * (there.x - from.x) + n.z * (there.z - from.z)) / n.y:   # (more than the slope itself goes up)
			return []
	return got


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
					_link[i * 2 + along] = 1 if _h[i + j - a] - _h[a] < CLIMB and not _step(_point(a), _cap[a], _spot(i + j - a)).is_empty() else 2
					continue
				while k < cells and _link[j * 2 + along] == 0 and not is_nan(_h[j + by]) and absf(_h[j + by] - _h[i]) < LEVEL:
					j += by
					k += 1
					least = minf(least, _cap[j])
				_ask_row(i, j, by, along, maxf(minf(CLIMB, least - 0.08), LOW))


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
		var end := _out_to(d, whole)
		_ways[k] = end[0]
		_ends[k] = end[1]
	_past_posts()
	_refine(whole)
	# (what was only got to round a corner is not in the fire)
	for i in _h.size():
		var d := _spot(i) - Vector2(at.x, at.z)
		if not is_nan(_h[i]) and d.length() > way(d) + 0.12:
			_h[i] = NAN
	for k in SIDES:
		holes = holes or _ways[k] < reach


# How far the ground goes to that side, and what ends it.
func _out_to(d: Vector2, whole: PackedByteArray) -> Array:
	var go := _on_grid(d, whole)
	if go >= reach:
		return [reach, ON]
	var from := middle
	var over := cap
	if go > 0.0:
		var p := Vector2(at.x, at.z) + d * go
		var i := _nearest(d * go)
		var top := _h[i]
		for j: int in _beside(i):   # (it may be up on the next step)
			top = maxf(top, _h[j]) if absf(_h[j] - _h[i]) < CLIMB else top
		var g := _down(Vector3(p.x, top + minf(0.3, _cap[i] - 0.05), p.y), 1.2)
		if g.is_empty():
			go = 0.0
		else:
			from = Vector3(p.x, g[0], p.y)
			over = _cap[i]
	var end := _walk(from, over, d, reach - go)
	return [go + end[0], end[1]]


# Between two sides where it jumps, the place of the jump: halved twice. (Taken as a slope over the whole of it, a fire behind a door lapped a hand
# wide over the jamb.)
func _refine(whole: PackedByteArray) -> void:
	_fine.resize(ALL_SIDES)
	var bit := TAU / ALL_SIDES
	for k in SIDES:
		var a := _ways[k]
		var b := _ways[(k + 1) % SIDES]
		var straight: bool = _ends[k] != ON and _ends[k] == _ends[(k + 1) % SIDES] and maxf(a, b) < minf(a, b) * 1.6
		for i in FINE:   # (a straight line through those two, or a slope)
			_fine[k * FINE + i] = sin(bit * FINE) / (sin(bit * (FINE - i)) / a + sin(bit * i) / b) if straight and minf(a, b) > 0.01 else lerpf(a, b, float(i) / FINE)
		if straight or absf(a - b) < 0.25:
			continue
		var lo := 0
		var hi := FINE
		var va := a
		var vb := b
		while hi - lo > 1:
			var mid := (lo + hi) / 2
			var got: float = _out_to(Vector2.from_angle(bit * (k * FINE + mid)), whole)[0]
			_fine[k * FINE + mid] = got
			if absf(got - va) < absf(got - vb):
				lo = mid
				va = got
			else:
				hi = mid
				vb = got
		for i in range(1, FINE):
			if i < lo:
				_fine[k * FINE + i] = lerpf(a, va, float(i) / lo)
			elif i > hi:
				_fine[k * FINE + i] = lerpf(vb, b, float(i - hi) / (FINE - hi))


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
		for lift: float in [minf(CLIMB, over - 0.08), LOW]:
			if lift < LOW:
				continue
			up = from + Vector3.UP * lift
			var hit := _ray(up, up + ahead * go)
			if hit.is_empty():
				wall = -1.0
				got = _onto(up + ahead * go, from)
				break
			wall = (hit["position"] as Vector3).distance_to(up)
		if wall >= 0.0:
			return [gone + wall, WALL]
		if got.is_empty():
			var lo := 0.0
			while go - lo > EXACT:
				var t := (lo + go) * 0.5
				if _onto(up + ahead * t, from).is_empty():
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
	if _fine.is_empty():
		return reach
	var a := fposmod(d.angle() / TAU * ALL_SIDES, ALL_SIDES)
	var k := int(a) % ALL_SIDES
	return lerpf(_fine[k], _fine[(k + 1) % ALL_SIDES], a - floorf(a))


func ways() -> PackedFloat32Array:
	return _ways


# ---------------------------------------------------------------- for the shaders

func bumpy() -> bool:
	return found and (not plane or normal.y < 0.995 or cap < tall)


# The lowest thing over it. (What hangs over no more than FEW spots, a lamp or a rail, the flames go round.)
func roof() -> float:
	if plane:
		return cap
	var over := []
	for i in _h.size():
		if not is_nan(_h[i]):
			over.append(_cap[i])
	over.sort()
	return over[mini(FEW, over.size() - 1)] if not over.is_empty() else cap


# The plane that comes nearest to the ground: [how it rises along x and z, and how high it is under the middle; how far below it the ground goes].
func near_plane() -> Array:
	if plane:
		return [Vector3(-normal.x / normal.y, -normal.z / normal.y, middle.y - at.y), 0.1]
	var sums := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]   # 1, x, z, xx, xz, zz, h, hx, hz
	for i in _h.size():
		if is_nan(_h[i]):
			continue
		var d := _spot(i) - Vector2(at.x, at.z)
		var h := _h[i] - at.y
		var w := maxf(1.15 - d.length() / reach, 0.0)
		for e: Array in [[0, 1.0], [1, d.x], [2, d.y], [3, d.x * d.x], [4, d.x * d.y], [5, d.y * d.y], [6, h], [7, h * d.x], [8, h * d.y]]:
			sums[e[0]] += w * e[1]
	var mat := Basis(Vector3(sums[0], sums[1], sums[2]), Vector3(sums[1], sums[3], sums[4]), Vector3(sums[2], sums[4], sums[5]))
	var got := Vector3(middle.y - at.y, 0.0, 0.0)
	if absf(mat.determinant()) > 1e-6:
		got = mat.inverse() * Vector3(sums[6], sums[7], sums[8])
	got = Vector3(clampf(got.x, -0.3, 0.3), clampf(got.y, -1.2, 1.2), clampf(got.z, -1.2, 1.2))
	var below := 0.0
	for i in _h.size():
		if not is_nan(_h[i]):
			var d := _spot(i) - Vector2(at.x, at.z)
			below = maxf(below, got.x + got.y * d.x + got.z * d.y - (_h[i] - at.y))
	return [Vector3(got.y, got.z, got.x), below + 0.05]


# What lies on the ground itself (Liquid Fire, Hellfire's scorch) is drawn onto whatever is seen there, through a box round it: the picture's
# own depth tells where that is, and this whether it is ground of this fire's. So it lies on every tread as it is, runs down the front of
# a step and stops at the foot of a wall, with nothing cut to size and nothing in the air.
const ONTO := """
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D lay_cells : filter_nearest, repeat_disable;   // each cell of the grid: its lowest and its highest ground (none: 99, -99), which way it falls (1 long: by a step, half: a slope)
uniform sampler2D lay_out : filter_linear, repeat_enable;
uniform vec3 lay_at;
uniform float lay_reach = 1.0;
uniform float lay_n = 10.0;
uniform float lay_sides = 48.0;
uniform float lay_least = 0.0;       // so far it goes to every side
uniform float lay_steps = 0.0;       // 1: it is not level all over
vec3 lay_seen(vec2 uv, mat4 from_screen, mat4 from_eye) {
	vec4 v = from_screen * vec4(uv * 2.0 - 1.0, textureLod(depth_tex, uv, 0.0).r, 1.0);
	return (from_eye * vec4(v.xyz / v.w, 1.0)).xyz;
}
// Which way what is seen there faces (of two neighbors, the one on the same thing), and whether it is at a fold or a rim (1), where that is
// a mix of two faces.
vec4 lay_faces(vec3 p, vec2 uv, vec2 px, mat4 from_screen, mat4 from_eye) {
	vec3 a = lay_seen(uv + vec2(px.x, 0.0), from_screen, from_eye) - p;
	vec3 b = p - lay_seen(uv - vec2(px.x, 0.0), from_screen, from_eye);
	vec3 c = lay_seen(uv + vec2(0.0, px.y), from_screen, from_eye) - p;
	vec3 d = p - lay_seen(uv - vec2(0.0, px.y), from_screen, from_eye);
	vec3 n = normalize(cross(dot(a, a) < dot(b, b) ? a : b, dot(c, c) < dot(d, d) ? c : d) + vec3(0.0, 1e-9, 0.0));
	bool bent = dot(a, b) < 0.98 * sqrt(dot(a, a) * dot(b, b)) || dot(c, d) < 0.98 * sqrt(dot(c, c) * dot(d, d));
	return vec4(dot(n, from_eye[3].xyz - p) < 0.0 ? -n : n, bent ? 1.0 : 0.0);
}
vec4 lay_cell(vec2 d) {
	return textureLod(lay_cells, clamp((floor((d / lay_reach * 0.5 + 0.5) * lay_n) + 0.5) / lay_n, 0.0, 1.0), 0.0);
}
float lay_way(vec2 d) {
	return textureLod(lay_out, vec2(atan(d.y, d.x) / 6.2831853 + 0.5 / lay_sides, 0.5), 0.0).r;
}
"""


# For it: every cell's ground.
func cells_texture() -> ImageTexture:
	var half := reach / cells
	var n := 1 if plane else cells
	var m := cells + 1
	var img := Image.create(n, n, false, Image.FORMAT_RGBAH)
	if plane:
		var y := heights()
		var fall := Vector2(normal.x, normal.z).normalized()
		img.set_pixel(0, 0, Color(y.x, y.y, fall.x * 0.5, fall.y * 0.5))
		return ImageTexture.create_from_image(img)
	for c in n * n:
		var i := c / n * m + c % n
		var four := [_h[i] - at.y, _h[i + 1] - at.y, _h[i + m] - at.y, _h[i + m + 1] - at.y]
		var lo := 99.0
		var hi := -99.0
		for h: float in four:
			if not is_nan(h):
				lo = minf(lo, h)
				hi = maxf(hi, h)
		var fall := Vector2.ZERO
		for e: Array in [[0, 1, Vector2.LEFT], [2, 3, Vector2.LEFT], [0, 2, Vector2.UP], [1, 3, Vector2.UP]]:
			var up: float = four[e[1]] - four[e[0]]
			if not is_nan(up):
				fall += e[2] * up
		# a slope (not just the worn lip of a step at one corner of it): it goes on where a corner is missing, and at a ridge over all of them
		var leans := 0
		var there := 0
		for e in 4:
			if not is_nan(four[e]):
				there += 1
				leans += 1 if _lean[i + e % 2 + e / 2 * m].length() > 0.17 else 0
		var slope := leans * 2 > there
		if slope:
			for e in 4:
				if is_nan(four[e]):
					continue
				var rise := _lean[i + e % 2 + e / 2 * m]
				var to := Vector2(1 - e % 2 * 2, 1 - e / 2 * 2) * half
				for so: Vector2 in [to] if there == 4 else [to, to * 2.0, to * Vector2(2, 0), to * Vector2(0, 2)]:
					lo = minf(lo, four[e] + rise.dot(so))
					hi = maxf(hi, four[e] + rise.dot(so))
		fall = fall.normalized() * (0.5 if slope else 1.0) if fall.length() > 0.02 else Vector2.ZERO
		img.set_pixel(c % n, c / n, Color(lo, hi, fall.x, fall.y))
	return ImageTexture.create_from_image(img)


static func _rise(n: Vector3) -> Vector2:
	return Vector2(-n.x, -n.z) / maxf(n.y, 0.2)


# A material of ONTO's told where it lies.
func lay_down(m: ShaderMaterial) -> ShaderMaterial:
	var out: ShaderMaterial = m.duplicate()
	out.render_priority = m.render_priority
	var y := heights()
	for e: Array in [["lay_cells", cells_texture()], ["lay_out", sides()], ["lay_at", at], ["lay_reach", reach], ["lay_n", 1.0 if plane else float(cells)],
			["lay_sides", float(ALL_SIDES)], ["lay_least", least_way()], ["lay_steps", 1.0 if y.y - y.x > 0.03 else 0.0]]:
		out.set_shader_parameter(e[0], e[1])
	return out


func least_way() -> float:
	var least := reach
	for w in _ways:
		least = minf(least, w)
	return least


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
	var img := Image.create(ALL_SIDES, 1, false, Image.FORMAT_RH)
	for k in ALL_SIDES:
		img.set_pixel(k, 0, Color(reach if _fine.is_empty() else _fine[k], 0.0, 0.0))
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
