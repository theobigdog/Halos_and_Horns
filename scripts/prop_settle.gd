# Where props end up when gravity has them: Creative's "Drop (gravity)" and the props settling as a round starts. (Ted, Dec
# 21: "both of these should tip over and rest against the building next to them (or the ground if nothing were next to
# them)"; "if the placed-prop is clipped into another item... turning on the physics should make the prop separate from the
# structure and settle somewhere nearby".)
#
# Not the physics engine: a small rigid body of our own, one prop at a time, lowest first, against a world that stands
# still. It only asks the engine what touches what (collide_shape), so the same map gives the same answer every time, and
# nothing is ever thrown about. Props have their true shapes here (assets/prop_solids.res, baked by
# tools/bake_prop_solids.gd: a plate has its hollow, a table its legroom), in a private space of their own; the map's
# structures are asked for in the world, as they stand. One machine works it out (whoever presses Drop; the host) and the
# others are told.
#
#   var s := Settle.new(world_3d, tree)
#   s.add(key, type_name, transform, its StaticBody3D's rid, may it move)      (every prop on the map)
#   await s.run(true)       -> s.moved: {key: {"to": Transform3D, "offset": m, "keys": [[seconds, Transform3D], ...]}}
#
# Each prop: 1. left alone if it already rests (fine()). 2. Stuck into something: slid out the shortest way that isn't
# through to the other side, or down (escape()). 3. Falls, tips, slides and leans until it lies still (fall()).
extends RefCounted

const PropLib = preload("res://scripts/prop_library.gd")
const SOLIDS := "res://assets/prop_solids.res"
const HoopPlay = preload("res://scripts/hoop_play.gd")   # (Dec 22: a ball goes through a basketball hoop)
const SOLID := 1 | HoopPlay.NET_LAYER   # the world, and a volleyball net

const GRAVITY := 16.0        # (knock.gd's)
const GRIP := 0.9            # friction (a first guess): a long tool leans on a wall up to about 60 degrees from upright
const DEEP := 60.0           # m: how far down it looks for something to land on
const SLOP := 0.001          # m: this far into what it rests on
const NEAR := 0.02           # m: what is this near is felt before it is touched
const TIME := 5.0            # s of falling and tipping at the most; from CALM on it is slowed down
const CALM := 2.5
const SLIM := 0.006          # m taken off all round when asking "is it stuck in something?": flush isn't stuck
const STUCK_DROP := 0.015    # m: into something deeper than this it is stuck: Drop...
const STUCK_ROUND := 0.06    # ...and as a round starts (a prop sunk a few cm into the floor or a shelf stays as it was built)
const HANG_ROUND := 0.025    # m of air under a prop that a round leaves alone
const STILL_MOVE := 0.004    # m, and STILL_TURN radians: less than this hasn't moved at all
const STILL_TURN := 0.012

var space: PhysicsDirectSpaceState3D     # the map's structures
var own: PhysicsDirectSpaceState3D       # the props
var moved := {}
var on_moved: Callable    # (key, {"to", "offset", "keys"}): each prop as soon as it is worked out; a prop that moves again
						  # later (what it lay on went) is told again, from where it lay
var budget_ms := 0.0                     # 0: all at once; else work this long each frame...
var first_ms := 0.0                      # ...after this long at once to start with
var edge := 0.0                          # m: the inner faces of the map's walls are this far from the middle (0: no walls)
var outline: RefCounted = null           # map_edge.gd: on a map that isn't square, where they are
var stop := false                        # (set by the caller: give up)
var steps := 0                           # (how many steps it took in all: for the tests)

var _tree: SceneTree
var _room: RID
var _bodies := {}                        # key -> {kind, type, xf, rid, may}
var _key_of := {}                        # its rid -> key
var _skip_world: Array[RID] = []         # bodies in the world that aren't there for us (the props themselves, people, foam)
var _skip_ball: Array[RID] = []          # ...and the basketball hoops' heads: what isn't there for a ball
var _checked := {}                       # rid -> true: looked at already
var _since := 0
var _stood := false                      # (Creative's drop button: what is stood on its end there on purpose stays on it)

static var _solids := {}
static var _dot := _make_dot()


static func _make_dot() -> SphereShape3D:
	var d := SphereShape3D.new()
	d.radius = 0.0005
	return d
static var _kinds := {}


func _init(world: World3D, tree: SceneTree) -> void:
	space = world.direct_space_state
	_tree = tree
	_room = PhysicsServer3D.space_create()
	PhysicsServer3D.space_set_active(_room, true)
	own = PhysicsServer3D.space_get_direct_state(_room)
	_skip_ball = HoopPlay.heads(tree)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for k in _bodies:
			PhysicsServer3D.free_rid(_bodies[k]["rid"])
		PhysicsServer3D.free_rid(_room)


# ---------------------------------------------------------------- a prop's true shape

static func solid_of(type_name: String) -> Dictionary:
	if _solids.is_empty():
		_solids = (load(SOLIDS) as Resource).get_meta("kinds") if ResourceLoader.exists(SOLIDS) else {"": {}}
	return _solids.get(PropLib.base_type(type_name), {})


# {"parts", "slim": shapes that move (as they are, and SLIM thinner); "skin": what others rest on; "points": every corner;
# "com", "inertia" (its reciprocal, about its own axes), "reach"}, all as big as this one is.
static func kind(type_name: String) -> Dictionary:
	var size := PropLib.dims(type_name)
	var key := "%s %s" % [PropLib.base_type(type_name), size]
	if _kinds.has(key):
		return _kinds[key]
	var s := solid_of(type_name)
	var fresh: bool = not s.is_empty() and (s["size"] as Vector3).is_equal_approx(size / PropLib.scale_of(type_name))
	var g := PropLib.scale_of(type_name)
	var hulls := []
	if fresh:
		for h: PackedVector3Array in s["parts"]:
			hulls.append(Transform3D(Basis.from_scale(Vector3.ONE * g), Vector3.ZERO) * h)
	if hulls.is_empty():
		var h := PackedVector3Array()
		var round_one: bool = PropLib.TYPES[type_name]["shape"] != "box" and not fresh
		for i in (12 if round_one else 4):
			var a := TAU * (i + 0.5) / (12.0 if round_one else 4.0)
			for y in [0.0, size.y]:
				h.append(Vector3(cos(a) * size.x * 0.5, y, sin(a) * size.z * 0.5) if round_one else Vector3(signf(cos(a)) * size.x * 0.5, y, signf(sin(a)) * size.z * 0.5))
		hulls = [h]
	var k := {"parts": [], "slim": [], "skin": [], "points": PackedVector3Array(), "com": (s["com"] as Vector3) * g if fresh else Vector3(0, size.y * 0.45, 0), "size": size}
	for i in hulls.size():
		hulls[i] = _tidy(hulls[i], 0.0)
	for h: PackedVector3Array in hulls:
		var c := ConvexPolygonShape3D.new()
		c.points = h
		k["parts"].append(c)
		var box := AABB(h[0], Vector3.ZERO)
		for p in h:
			box = box.expand(p)
		var half := box.size * 0.5
		var less := Vector3.ONE
		for i in 3:
			less[i] = 1.0 - minf(SLIM, half[i] * 0.35) / maxf(half[i], 0.0001)
		var thin := PackedVector3Array()
		for p in h:
			thin.append(box.get_center() + (p - box.get_center()) * less)
		var cs := ConvexPolygonShape3D.new()
		cs.points = thin
		k["slim"].append(cs)
		k["points"].append_array(h)
	if fresh and not (s["i"] as PackedInt32Array).is_empty():
		var f := PackedVector3Array()
		var v: PackedVector3Array = s["v"]
		for i: int in s["i"]:
			f.append(v[i] * g)
		var tri := ConcavePolygonShape3D.new()
		tri.backface_collision = true
		tri.set_faces(f)
		k["skin"] = [tri]
	else:
		k["skin"] = k["parts"]
	var reach := 0.0
	for p: Vector3 in k["points"]:
		reach = maxf(reach, p.distance_to(k["com"]))
	k["reach"] = reach
	var d := size.max(Vector3.ONE * maxf(0.06, reach * 0.2))
	k["inertia"] = Vector3(12.0 / (d.y * d.y + d.z * d.z), 12.0 / (d.x * d.x + d.z * d.z), 12.0 / (d.x * d.x + d.y * d.y))
	_kinds[key] = k
	return k


# A hull's corners within 3 mm of its box's faces put on them, and corners within 3 mm of each other made one. (A donut's
# bottom corners a hair apart in height made slivers, and with them the engine found no contacts at all between it and a
# table it was sunk into.) And corners within FOOT of the ground it stands on put on it: the parts of a cabinet with feet
# reach the floor a little unevenly, and it stood 4 degrees askew. (The slab under a small prop's feet, 13 mm of
# it, is pressed flat by this, and gets its few mm back below: upward only, since Dec 29, or it reached 2 mm under its own foot.)
const FOOT := 0.015
static func _tidy(h: PackedVector3Array, floor_y: float) -> PackedVector3Array:
	if h.size() < 4:
		return h
	const D := 0.003
	var bb := AABB(h[0], Vector3.ZERO)
	for v in h:
		bb = bb.expand(v)
	var out := PackedVector3Array()
	for v in h:
		for j in 3:
			if bb.size[j] < D * 3.0:
				continue   # (flat this way already)
			if j == 1 and v.y < floor_y + FOOT and bb.position.y < floor_y + FOOT:
				v.y = floor_y
			elif v[j] < bb.position[j] + D:
				v[j] = bb.position[j]
			elif v[j] > bb.end[j] - D:
				v[j] = bb.end[j]
		if not Array(out).any(func(w: Vector3): return w.distance_to(v) < D):
			out.append(v)
	if out.size() < 4:
		out = h
	# (flat as a sheet, like a flag's cloth: given a few mm of thickness, or the engine has no hull to make)
	var n := Vector3.ZERO
	for i in range(2, out.size()):
		n = (out[1] - out[0]).cross(out[i] - out[0])
		if n.length() > 1e-6:
			break
	if n.length() > 1e-6:
		n = n.normalized()
		if Array(out).all(func(w: Vector3): return absf((w - out[0]).dot(n)) < 0.0005):
			var thick := PackedVector3Array()
			var up := Vector3.UP * (0.002 * absf(n.y) if bb.position.y < floor_y + 0.002 else 0.0)   # (one lying on the ground: all of it upward)
			for w in out:
				thick.append(w + n * 0.002 + up)
				thick.append(w - n * 0.002 + up)
			out = thick
	return out


# Does it roll once it lies on its side? What is as good as round about its own length does (Jan 1: the big barrels, bottles, jars and candles whose
# collision shape is a box slid along on one side). By its true shape: round enough, as deep as it is wide, and no flatter than that.
const ROUND := 0.84          # its narrowest reach from the middle as a share of its widest: eight sides and up (first guess)
const SQUARE := 0.94         # its depth as a share of its width, or the other way round
const LONG := 0.95           # its height as a share of its width
const NO_ROLLERS := ["sandbox_sandcastle", "med_cauldron", "fruit_bananas_yellow", "fruit_bananas_green"]   # (round on paper: it crumbles, it has legs, a bunch)
static var _rollers := {}

static func rolls(type_name: String) -> bool:
	if _rollers.has(type_name):
		return _rollers[type_name]
	var d: Dictionary = PropLib.TYPES.get(type_name, {})
	var yes: bool = d.get("shape", "") == "cylinder"
	if d.get("shape", "") == "box" and not d.get("lying", false) and not PropLib.base_type(type_name) in NO_ROLLERS and not solid_of(type_name).is_empty():
		var box: Vector3 = d["size"]
		if minf(box.x, box.z) >= SQUARE * maxf(box.x, box.z) and box.y >= LONG * maxf(box.x, box.z):
			var least := INF
			var most := 0.0
			for i in 24:
				var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 24.0)
				var r := 0.0
				for p: Vector3 in kind(type_name)["points"]:
					r = maxf(r, p.dot(way))
				least = minf(least, r)
				most = maxf(most, r)
			yes = least >= ROUND * most
	_rollers[type_name] = yes
	return yes


# How far a prop's origin sits above its lowest point, turned like `b` (PropLib.origin_height goes by its box).
static func offset_of(type_name: String, b: Basis) -> float:
	var low := INF
	for p: Vector3 in kind(type_name)["points"]:
		low = minf(low, (b * p).y)
	return -low


func add(key, type_name: String, xf: Transform3D, body: RID, may_move: bool) -> void:
	xf = xf.orthonormalized()
	var k := kind(type_name)
	var r := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(r, PhysicsServer3D.BODY_MODE_STATIC)
	for sh: Shape3D in k["skin"]:
		PhysicsServer3D.body_add_shape(r, sh.get_rid())
	PhysicsServer3D.body_set_state(r, PhysicsServer3D.BODY_STATE_TRANSFORM, xf)
	PhysicsServer3D.body_set_space(r, _room)
	_bodies[key] = {"kind": k, "type": type_name, "xf": xf, "rid": r, "may": may_move}
	_key_of[r] = key
	if body.is_valid():
		_skip(body)


func _skip(r: RID) -> void:
	_skip_world.append(r)
	_skip_ball.append(r)


# More of the world that isn't there (foam, clouds, people).
func ignore(rids: Array) -> void:
	for r: RID in rids:
		_skip(r)


# ---------------------------------------------------------------- all of them

# `drop`: Creative's button (everything that may move is let go; the least bit stuck comes out). Else as a round starts:
# only what hangs, leans on nothing or is well stuck, and what rested on those.
func run(drop: bool) -> void:
	_stood = drop
	_since = Time.get_ticks_usec() + int(maxf(first_ms - budget_ms, 0.0) * 1000.0)
	var may := _bodies.keys().filter(func(k): return _bodies[k]["may"])
	var low := {}
	for k in may:
		low[k] = _lowest(_bodies[k])
	may.sort_custom(func(a, b): return low[a] < low[b] if absf(low[a] - low[b]) > 0.0001 else str(a) < str(b))
	var look := may
	for lap in 4:
		var loose := []
		var going := []   # (lowest first: what will fall holds nothing up, so a stack hung in the air comes down together)
		for k in look:
			if stop:
				return
			var how: int = await fine(k, drop, going)
			if how > 0:
				loose.append(k)
			if how > 1:
				going.append(k)
		if loose.is_empty():
			return
		var waiting := loose.duplicate()
		var gone := []   # [where it was, how big]: whoever was near is looked at again
		for k in loose:
			var b: Dictionary = _bodies[k]
			var from: Transform3D = b["xf"]
			var got = await settle(k, waiting, drop)
			if stop:
				return
			waiting.erase(k)
			if got == null:
				continue
			if on_moved.is_valid():
				on_moved.call(k, got)   # (told at once, this stretch of it: it needn't wait for all the others)
			var had: Dictionary = moved.get(k, {})
			if not had.is_empty():   # (it had settled, and what it lay on moved: on it goes)
				var t0: float = had["keys"][-1][0]
				got["keys"] = had["keys"] + got["keys"].slice(1).map(func(e): return [e[0] + t0, e[1]])
			moved[k] = got
			b["xf"] = got["to"]
			PhysicsServer3D.body_set_state(b["rid"], PhysicsServer3D.BODY_STATE_TRANSFORM, b["xf"])
			gone.append([from * (b["kind"]["com"] as Vector3), b["kind"]["reach"]])
		look = may.filter(func(k):
			var b: Dictionary = _bodies[k]
			var c: Vector3 = b["xf"] * (b["kind"]["com"] as Vector3)
			return not k in loose and gone.any(func(g): return c.distance_to(g[0]) < g[1] + b["kind"]["reach"] + 0.05))
		if look.is_empty():
			return


func _breathe() -> void:
	if budget_ms > 0.0 and Time.get_ticks_usec() - _since > budget_ms * 1000.0:
		await _tree.process_frame
		_since = Time.get_ticks_usec()


# Where it would be moved straight in to be clear of the map's walls (as it is, if it is clear of them, or there are none).
func _inward(k: Dictionary, xf: Transform3D) -> Transform3D:
	if edge <= 0.0:
		return xf
	if outline != null and outline.shaped():
		return _inward_shaped(k, xf)
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p: Vector3 in k["points"]:
		var at := xf * p
		lo = lo.min(Vector2(at.x, at.z))
		hi = hi.max(Vector2(at.x, at.z))
	var d := Vector2.ZERO
	for j in 2:
		if hi[j] - lo[j] > edge * 2.0 - 0.01:
			continue   # (wider than the map)
		if hi[j] > edge + 0.005:
			d[j] = edge - 0.002 - hi[j]
		elif lo[j] < -edge - 0.005:
			d[j] = -edge + 0.002 - lo[j]
	return xf if d == Vector2.ZERO else xf.translated(Vector3(d.x, 0.0, d.y))


# The same inside a shaped wall: in off whichever stretch it reaches furthest into, and again if that isn't enough.
func _inward_shaped(k: Dictionary, xf: Transform3D) -> Transform3D:
	var to := xf
	for turn in 6:
		var worst := 0.005 if turn == 0 else 0.0
		var at := Vector3.ZERO
		for p: Vector3 in k["points"]:
			var q := to * p
			if outline.within(q.x, q.z, -outline.FACE):
				continue
			var d: float = outline.past(q.x, q.z) - outline.FACE
			if d > worst:
				worst = d
				at = q
		if at == Vector3.ZERO:
			break
		var way: Vector2 = outline.inward(at.x, at.z) * (worst + 0.002)
		to = to.translated(Vector3(way.x, 0.0, way.y))
	return to


func _lowest(b: Dictionary) -> float:
	var low := INF
	for p: Vector3 in b["kind"]["points"]:
		low = minf(low, (b["xf"] * p).y)
	return low


# Does it lie as it would lie, with everything round it as it is (but `going`)? 0: yes. 1: no, but it hardly moves (it still
# holds up what is on it). 2: no, it falls, or is stuck.
const CREEP := 0.01     # m in a third of a second, and CREEP_TURN radians: as good as lying still
const CREEP_TURN := 0.035
const SLIDE := 0.03     # m: further than this, and it holds nothing up
func fine(key, drop: bool, going := []) -> int:
	await _breathe()
	var b: Dictionary = _bodies[key]
	var xf: Transform3D = b["xf"]
	var no := _without(b, going)
	_look_round(xf * (b["kind"]["com"] as Vector3), b["kind"]["reach"])
	no = _and_riders(b, xf, no)
	var inn := _inward(b["kind"], xf)
	if inn != xf:   # (in the map's wall, which nobody sees: what holds it up is what would off it. Else in it comes, and down)
		if not drop and PropLib.at_rest(b["type"], inn.basis) and (_down(b["kind"], inn, no, HANG_ROUND + SLIM) < HANG_ROUND + SLIM or not _free(b["kind"]["slim"], inn, no)):
			return 0
		return 2
	if _stuck(b["kind"], xf, no, STUCK_DROP if drop else STUCK_ROUND, b["rid"]):
		if drop:
			return 2
		if PropLib.at_rest(b["type"], xf.basis):
			return 0   # (as a round starts, one standing built into something stays as it was built: a keg sunk in a row of barrels)
		# (one leaning, its foot sunk in the ground: it goes over, as it always did)
	if not drop and PropLib.at_rest(b["type"], xf.basis):
		if _hits(b["kind"]["slim"], xf, no).is_empty() and _down(b["kind"], xf, no, HANG_ROUND + SLIM) >= HANG_ROUND + SLIM:
			return 2   # (nothing under it anywhere)
		var mid := xf * Vector3(0, PropLib.height(b["type"]) * 0.5, 0)
		var low := _lowest(b)
		if _ray(Vector3(mid.x, low + 0.4, mid.z), Vector3(mid.x, low - 0.06, mid.z), no, true):
			return 0   # (standing on something, under its middle: as it always was)
	var got = await fall(b, xf, no, 0.3)
	if got == null:
		return 2
	var com: Vector3 = b["kind"]["com"]
	var went: float = (xf * com).distance_to(got["to"] * com)
	if not drop:   # (as a round starts, being lifted out of what it is sunk into doesn't count: it stays sunk, as built)
		var d: Vector3 = got["to"] * com - xf * com
		went = Vector2(d.x, d.z).length() + maxf(-d.y, 0.0)
	if went < CREEP and xf.basis.get_rotation_quaternion().angle_to((got["to"] as Transform3D).basis.get_rotation_quaternion()) < CREEP_TURN:
		return 0
	return 1 if went < SLIDE else 2


static func _same(a: Transform3D, b: Transform3D, k: Dictionary) -> bool:
	return (a * (k["com"] as Vector3)).distance_to(b * (k["com"] as Vector3)) < STILL_MOVE and a.basis.get_rotation_quaternion().angle_to(b.basis.get_rotation_quaternion()) < STILL_TURN


# Lets one go. `waiting`: the others still to come, which it falls past. Null: it stays where it is.
func settle(key, waiting: Array, drop := true):
	var b: Dictionary = _bodies[key]
	var k: Dictionary = b["kind"]
	var no := _and_riders(b, b["xf"], _without(b, waiting))
	var start: Transform3D = b["xf"]
	var xf := start
	var keys := [[0.0, start]]
	_look_round(xf * (k["com"] as Vector3), k["reach"] + 1.0)
	# (in the map's wall, or past it: first in off it. The wall stands on the floor's very edge, so whatever is pushed out of
	# it any other way leaves the map: a lamp laid in it went out under it and down 27 m, Dec 21)
	var inn := _inward(k, xf)
	if inn != xf:
		xf = inn
		keys.append([0.12 + 0.3 * minf(start.origin.distance_to(xf.origin), 1.0), xf])
	var falling := _down_a_hoop(b, xf, keys)
	xf = keys[-1][1]
	if drop and _hits(k["slim"], xf, no).size() > 0 and _stuck(k, xf, no, STUCK_DROP * 0.5, b["rid"]):
		var out = await escape(b, xf, no)
		if out == null:
			return null   # (buried: leave it be)
		keys.append([keys[-1][0] + 0.12 + 0.3 * minf(xf.origin.distance_to(out.origin), 1.0), out])
		xf = out
	var got = await fall(b, xf, no, TIME, falling)
	if got == null:
		if keys.size() < 2:
			return null
		got = {"to": xf, "keys": [[0.0, xf]]}
	# (a full crate on an open one just as big stands wall on wall, and now and then the engine let it down between them, 40 cm deep.
	# One that stood upright and clear and ends stuck in something goes straight down onto it instead, Dec 29)
	if PropLib.at_rest(b["type"], xf.basis) and _stuck(k, got["to"], no, STUCK_DROP) and not _stuck(k, xf, no, STUCK_DROP):
		var h := maxf(_down(k, xf, no, DEEP) - SLIM, 0.0)
		if h < DEEP - 0.1:
			got = {"to": xf.translated(Vector3.DOWN * h), "keys": [[0.0, xf], [sqrt(2.0 * h / GRAVITY), xf.translated(Vector3.DOWN * h)]]}
	var to: Transform3D = got["to"]
	# straight down and flat: exactly straight, exactly as it was turned
	var turn := xf.basis.get_rotation_quaternion().angle_to(to.basis.get_rotation_quaternion())
	if turn < STILL_TURN:
		var c: Vector3 = to * (k["com"] as Vector3)
		var was: Vector3 = xf * (k["com"] as Vector3)
		if Vector2(c.x - was.x, c.z - was.z).length() < STILL_MOVE:
			c.x = was.x
			c.z = was.z
		to = Transform3D(xf.basis, c - xf.basis * (k["com"] as Vector3))
	if _same(start, to, k):
		return null
	# never through a wall, whatever happened on the way
	var t0: float = keys[-1][0]
	var from: Vector3 = xf * (k["com"] as Vector3)
	for e in got["keys"].slice(1):
		var at: Vector3 = e[1] * (k["com"] as Vector3)
		if from.distance_to(at) > 0.02:   # (a prop rocking on the floor has its middle at the floor)
			if _ray(from, at, no, false):
				return null
			from = at
		keys.append([t0 + e[0], e[1]])
	# never under the floor, nor off the map: it ends with something under it
	var end: Vector3 = to * (k["com"] as Vector3)
	if not _ray(end, end + Vector3.DOWN * DEEP, no, false) or (edge > 0.0 and _inward(k, to) != to):
		return null
	keys[-1] = [maxf(keys[-1][0], 0.05), to]
	return {"to": to, "offset": to.origin.y - _lowest({"kind": k, "xf": to}), "keys": keys}


# ---------------------------------------------------------------- asking the engine

# The two lists of bodies to look past: [in the world, among the props].
func _without(b: Dictionary, waiting: Array) -> Array:
	var mine: Array[RID] = [b["rid"]]
	for w in waiting:
		mine.append(_bodies[w]["rid"])
	return [_skip_ball if HoopPlay.is_ball(b["type"]) else _skip_world, mine]


# A ball in or on a basketball hoop: down through it first (hoop_play.gd). Adds the way to `keys`; how fast it falls then.
func _down_a_hoop(b: Dictionary, xf: Transform3D, keys: Array) -> float:
	if not HoopPlay.is_ball(b["type"]):
		return 0.0
	var mid: Vector3 = xf.basis * Vector3(0.0, PropLib.height(b["type"]) * 0.5, 0.0)
	var t0: float = keys[-1][0]
	var way := HoopPlay.let_fall(_tree, xf.origin + mid, PropLib.half_width(b["type"]))
	for e: Array in way.slice(1):
		keys.append([t0 + float(e[0]), Transform3D(xf.basis, (e[1] as Vector3) - mid)])
	if way.size() < 3:
		return 0.0
	return maxf(((way[-2][1] as Vector3).y - (way[-1][1] as Vector3).y) / (float(way[-1][0]) - float(way[-2][0])), 0.0)


# People, cherubs, thrown things and foam are no floor: whatever is about is looked over once.
func _look_round(at: Vector3, r: float) -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = r + 0.5
	q.shape = ball
	q.collision_mask = SOLID
	q.transform.origin = at
	for go in 8:
		q.exclude = _skip_world
		var hits := space.intersect_shape(q, 64)
		var found := false
		for h in hits:
			if _checked.has(h["rid"]):
				continue
			_checked[h["rid"]] = true
			var c = h["collider"]
			if not (c is StaticBody3D) or c is AnimatableBody3D or c.has_method("take_hit") or c.has_meta("soft"):
				_skip(h["rid"])
				found = true
		if not found:
			return


func _query(no: Array, i: int) -> PhysicsShapeQueryParameters3D:
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = SOLID if i == 0 else 0xFFFFFFFF
	q.collide_with_areas = false
	q.exclude = no[i]
	return q


# What these shapes are in: [[0 world / 1 props, rid], ...].
func _hits(shapes: Array, xf: Transform3D, no: Array) -> Array:
	var out := []
	for i in 2:
		var q := _query(no, i)
		q.transform = xf
		for sh in shapes:
			q.shape = sh
			for h in (space if i == 0 else own).intersect_shape(q, 16):
				if not [i, h["rid"]] in out:
					out.append([i, h["rid"]])
	return out


func _free(shapes: Array, xf: Transform3D, no: Array) -> bool:
	for i in 2:
		var q := _query(no, i)
		q.transform = xf
		for sh in shapes:
			q.shape = sh
			if not (space if i == 0 else own).intersect_shape(q, 1).is_empty():
				return false
	return true


const WAYS := [Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(0.7071, 0, 0.7071),
		Vector3(-0.7071, 0, 0.7071), Vector3(0.7071, 0, -0.7071), Vector3(-0.7071, 0, -0.7071), Vector3(0, -1, 0)]

# Is it in anything deeper than `deep` (that is, no nudge of that much gets it clear of it)? Another prop only counts if
# it is in this one too, its shape in this one's skin (a cheese lying in the hollow of a plate is in the plate's hull, not
# in the plate).
func _stuck(k: Dictionary, xf: Transform3D, no: Array, deep: float, me := RID()) -> bool:
	for hit in _hits(k["slim"], xf, no):
		if hit[0] == 1 and me.is_valid() and not _in(hit[1], me):
			continue
		var out := false
		for w: Vector3 in WAYS + [xf.basis.x, -xf.basis.x, xf.basis.y, xf.basis.z, -xf.basis.z]:
			if not hit in _hits(k["slim"], xf.translated(w * deep), no):
				out = true
				break
		if not out:
			return true
	return false


# Is prop `rid`'s shape in the skin of prop `me`?
func _in(rid: RID, me: RID) -> bool:
	if not _key_of.has(rid):
		return true
	var o: Dictionary = _bodies[_key_of[rid]]
	var q := PhysicsShapeQueryParameters3D.new()
	q.transform = o["xf"]
	q.exclude = [rid]
	for sh in o["kind"]["slim"]:
		q.shape = sh
		if own.intersect_shape(q, 32).any(func(h): return h["rid"] == me):
			return true
	return false


# `no` and also the props lying in this one's hollows (a cheese on a plate, when it is the plate that moves): they go
# with it, as far as this is concerned. (Dec 29: not what it stands on. A foot a few mm into a table top is in the table's skin, while
# the table, SLIM thinner, isn't in the foot's: that made the table a cheese, and hundreds of kinds of props fell through it. Up by
# SLIM, a prop is clear of what it stands on; what lies in its hollow it takes along.)
func _and_riders(b: Dictionary, xf: Transform3D, no: Array) -> Array:
	var out: Array[RID] = no[1].duplicate()
	var up := []
	for hit in _hits(b["kind"]["slim"], xf, no):
		if hit[0] == 1 and not _in(hit[1], b["rid"]):
			if up.is_empty():
				up = _hits(b["kind"]["slim"], xf.translated(Vector3.UP * SLIM), no) + [null]
			if hit in up:
				out.append(hit[1])
	return [no[0], out]


# How far it can go straight down before something stops it, up to `far`.
func _down(k: Dictionary, xf: Transform3D, no: Array, far: float, which := "slim") -> float:
	var best := far
	for i in 2:
		var q := _query(no, i)
		var sp := space if i == 0 else own
		for sh in k[which]:
			q.shape = sh
			q.transform = xf
			q.motion = Vector3.DOWN * best
			var f := sp.cast_motion(q)
			if f.is_empty() or f[0] >= 1.0:
				continue
			var d: float = best * f[0]
			if best > 0.5:   # (a cast finds it to within its length / 256: once more over the last stretch)
				q.transform.origin += Vector3.DOWN * d
				q.motion = Vector3.DOWN * 0.5
				var f2 := sp.cast_motion(q)
				if not f2.is_empty() and f2[0] < 1.0:
					d += 0.5 * f2[0]
			best = minf(best, d)
	return best


# Is there anything between two points? (backs: the inside of a wall counts too)
func _ray(from: Vector3, to: Vector3, no: Array, backs: bool) -> bool:
	if from.distance_to(to) < 0.0005:
		return false
	for i in 2:
		var q := PhysicsRayQueryParameters3D.create(from, to, SOLID if i == 0 else 0xFFFFFFFF, no[i])
		q.hit_back_faces = backs
		if not (space if i == 0 else own).intersect_ray(q).is_empty():
			return true
	return false


# Is a point inside something with a thick skin and nothing in it (a model's wall)? Up from there, the first thing met is
# the back of a face.
func _inside(at: Vector3) -> bool:
	for way: Vector3 in [Vector3(0.05, 1, 0.03), Vector3(1, 0.04, 0.02)]:
		var q := PhysicsRayQueryParameters3D.create(at, at + way * 20.0, SOLID, _skip_world)
		q.hit_back_faces = true
		var any := space.intersect_ray(q)
		if any.is_empty():
			return false
		q.hit_back_faces = false
		var front := space.intersect_ray(q)
		if not front.is_empty() and at.distance_to(front["position"]) < at.distance_to(any["position"]) + 0.001:
			return false
	return true


# ---------------------------------------------------------------- out of what it is stuck in

const UPHILL := 1.5
const FAR_OUT := [0.02, 0.04, 0.06, 0.09, 0.12, 0.16, 0.2, 0.26, 0.33, 0.42, 0.52, 0.65, 0.8, 1.0, 1.25, 1.5]

# The nearest place it is clear of everything, sideways or up, on the side its middle is on. Null: none within reach.
func escape(b: Dictionary, xf: Transform3D, no: Array):
	var k: Dictionary = b["kind"]
	var ways: Array[Vector3] = [Vector3.UP]
	for i in 16:
		ways.append(Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16.0))
	for ax: Vector3 in [xf.basis.x, xf.basis.y, xf.basis.z]:   # (back out the way it went in)
		for s: float in [1.0, -1.0]:
			if (ax * s).y > -0.05:
				ways.append(ax * s)
	for i in 8:
		ways.append((Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8.0) + Vector3.UP).normalized())
	var mid: Vector3 = xf * (k["com"] as Vector3)
	var was := 0.0
	for far: float in FAR_OUT:
		for w in ways:
			var d := far if w.y < 0.5 else far / UPHILL   # (sideways sooner than up: two crates in each other end side by side)
			var there := xf.translated(w * d)
			if not _free(k["parts"], there, no) or _ray(mid, mid + w * d, no, false) or _inside(mid + w * d):
				continue
			var a := was if w.y < 0.5 else was / UPHILL
			var z := d
			for go in 4:
				var m := (a + z) * 0.5
				if _free(k["parts"], xf.translated(w * m), no) and not _inside(mid + w * m):
					z = m
				else:
					a = m
			return xf.translated(w * z)
		was = far
		await _breathe()
	return null


# ---------------------------------------------------------------- falling

# What touches it, or is within `near` of it: [corner on it (from its middle, unturned), spot on the other, way out], a
# dozen at most.
const CORNERS := 8           # corners asked about on their own, at the most
const MOST_TOUCH := 12
const REASK := 0.005   # m: moved this far (a corner of it), what touches it is asked for again
func _touching(k: Dictionary, xf: Transform3D, no: Array, near: float) -> Array:
	var all := []
	var mid: Vector3 = xf * (k["com"] as Vector3)
	# (the engine gives what it finds in the order its tree of bodies has them, and that changes as things elsewhere move
	# from frame to frame: put in an order of their own first, or a prop deep in a wall lands a little differently each time)
	var raw := []
	for i in 2:
		var q := _query(no, i)
		q.transform = xf
		q.margin = near
		for sh in k["parts"]:
			q.shape = sh
			var r := (space if i == 0 else own).collide_shape(q, 64)
			for j in range(0, r.size() - 1, 2):
				raw.append([r[j], r[j + 1]])
	raw.sort_custom(_before)
	for pair in raw:
		var n: Vector3 = pair[1] - pair[0]
		var l := n.length()
		if l < 0.00001:
			continue
		n /= l
		var twin := false
		for e in all:
			if e[1].distance_squared_to(pair[1]) < 0.0001 and n.dot(e[2]) > 0.97:
				twin = true
				if near - l < e[3]:
					e[0] = pair[0] + n * near
					e[1] = pair[1]
					e[2] = n
					e[3] = near - l
				break
		if not twin:
			all.append([pair[0] + n * near, pair[1], n, near - l])
	# (the engine gives the one corner nearest; a box lying flat touches with four: every corner of it near something it
	# touches is asked about on its own)
	if not all.is_empty():
		var near_ones := []   # [how near, corner, which way]: the nearest CORNERS of them (each a question to the engine)
		for p: Vector3 in k["points"]:
			var at := xf * p
			for e in all:
				var d: float = (at - e[1]).dot(e[2])
				if d < near and d > -0.05 and at.distance_squared_to(e[0]) > 0.0001:
					near_ones.append([d, at, e[2]])
					break
		if near_ones.size() > CORNERS:
			near_ones.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else _before([a[1]], [b[1]]))
			near_ones.resize(CORNERS)
		var corners := PackedVector3Array()
		var ways := PackedVector3Array()
		for e in near_ones:
			corners.append(e[1])
			ways.append(e[2])
		for i in 2:
			var q := _query(no, i)
			q.shape = _dot
			q.margin = near
			for ci in corners.size():
				var at := corners[ci]
				q.transform = Transform3D(Basis(), at)
				var r := (space if i == 0 else own).collide_shape(q, 8)
				var found := []
				for j in range(0, r.size() - 1, 2):
					found.append([r[j], r[j + 1]])
				found.sort_custom(_before)
				for pair in found:
					var n: Vector3 = pair[1] - pair[0]
					var l := n.length()
					if l < 0.00001:
						continue
					n /= l
					if n.dot(ways[ci]) < 0.9:
						n = ways[ci]   # (a corner right on a face: the engine's way out of it is anyone's guess)
					var gap: float = (at - pair[1]).dot(n)
					var twin := false
					for e in all:
						if e[0].distance_squared_to(at) < 0.0001 and n.dot(e[2]) > 0.97:
							twin = true
							break
					if not twin:
						all.append([at, pair[1], n, gap])
	if all.size() > MOST_TOUCH:   # (the deepest, then whatever is furthest from those)
		var few := []
		all.sort_custom(func(a, b): return a[3] < b[3] if a[3] != b[3] else _before([a[0], a[1]], [b[0], b[1]]))
		few.append(all.pop_front())
		while few.size() < MOST_TOUCH:
			var best := -INF
			var who := 0
			for j in all.size():
				var e: Array = all[j]
				var d := INF
				for f in few:
					d = minf(d, e[1].distance_to(f[1]) + 0.15 * (1.0 - e[2].dot(f[2])))
				d -= maxf(e[3] - near * 0.5, 0.0) * 4.0
				if d > best:
					best = d
					who = j
			few.append(all.pop_at(who))
		all = few
	var back := xf.basis.transposed()
	return all.map(func(e): return [back * (e[0] - mid), e[1], e[2]])


# An order for what the engine found, whatever order it came in: by each point's x, then y, then z.
static func _before(a: Array, b: Array) -> bool:
	for i in a.size():
		var p: Vector3 = a[i]
		var q: Vector3 = b[i]
		for j in 3:
			if p[j] != q[j]:
				return p[j] < q[j]
	return false


# Lying as nothing was built to, and higher than its foot is wide: on its end, or its head. (By its box, as knock.gd turns it over.
# One that got there some other way: the next shove brings it down.)
const ON_END := 1.3      # times as high as its foot is wide (first guess)
const TOPPLE := [1.25, -1.25, 1.9, -1.9]   # the pushes it gets, one after another: 1 would just do for its box (first guesses)
const UPRIGHT := 0.94    # (how upright it stands there, 1: quite. A park bench's end is a little slanted. First guess)
static func on_end(type: String, b: Basis) -> bool:
	return PropLib.TYPES.has(type) and b.y.normalized().y <= 0.7 and not PropLib.TYPES[type].get("round", false) and _slender(type, b)[0] > ON_END


# How many times as high as wide it stands like that, half its height, half its foot's narrower side, the way along the longer one, and
# which of its ways is up.
static func _slender(type: String, b: Basis) -> Array:
	var size := PropLib.dims(type)
	var up := 1
	for i: int in [0, 2]:
		if absf(b[i].normalized().y) > absf(b[up].normalized().y):
			up = i
	var p := (up + 1) % 3
	var q := (up + 2) % 3
	if size[p] > size[q]:
		p = q
		q = (up + 1) % 3
	return [size[up] / size[p], size[up] * 0.5, size[p] * 0.5, b[q].normalized(), b[up].normalized() * signf(b[up].y)]


# Come to rest upright on such an end (let go straight, a bench stands there, and a greatsword balances on its pommel for ever): the
# push that takes it over the edge of its foot, first the way it leans, then, if something is there, the other, then harder: [how it
# moves, how it turns], [] if it may stay. The same for a real prop and a disguise: it goes by what it is and how it lies.
static func _topple(type: String, b: Basis, tries: int) -> Array:
	if tries >= TOPPLE.size() or not on_end(type, b):
		return []
	var s := _slender(type, b)
	var up: Vector3 = s[4]
	if up.y < UPRIGHT:
		return []
	var axis := Vector3(s[3].x, 0.0, s[3].z).normalized()
	if up.dot(axis.cross(Vector3.UP)) < 0.0:
		axis = -axis
	var far := Vector2(s[1], s[2]).length()
	var turn: Vector3 = axis * (sqrt(1.5 * GRAVITY * (far - float(s[1]))) / far + 0.2) * float(TOPPLE[tries])
	return [turn.cross(Vector3.UP * float(s[1]) - turn.cross(Vector3.UP).normalized() * float(s[2])), turn]


# Lets it go at `xf` for up to `time` s: {"to", "keys": [[seconds, Transform3D], ...]}; null: nothing under it.
# (`down`: how fast it is falling already)
func fall(b: Dictionary, xf: Transform3D, no: Array, time: float, down := 0.0):
	var k: Dictionary = b["kind"]
	var com: Vector3 = k["com"]
	var reach: float = k["reach"]
	var inv: Vector3 = k["inertia"]
	var r := xf.basis
	var c := xf * com
	var v := Vector3.ZERO
	var w := Vector3.ZERO
	var keys := [[0.0, xf]]
	var clock := 0.0      # (as it will be seen)
	var ran := 0.0        # (falling and tipping worked out)
	var touch := _touching(k, xf, no, NEAR)
	if not touch.any(func(e): return (e[2] as Vector3).y > 0.3):   # (nothing under it: straight down to whatever is)
		var h := _down(k, xf, no, DEEP) - SLIM - 0.004   # (a hair thinner: one flush beside something isn't caught on it)
		if h > DEEP - 0.1:
			return null
		if h > 0.0:
			var secs := (sqrt(down * down + 2.0 * h * GRAVITY) - down) / GRAVITY
			for i in range(1, 5):
				var f := i / 4.0
				keys.append([secs * f, Transform3D(r, c + Vector3.DOWN * (down * secs * f + 0.5 * GRAVITY * secs * secs * f * f) - r * com)])
			c.y -= h
			clock = secs
			v.y = -minf(GRAVITY * secs, 0.6)
			touch = _touching(k, Transform3D(r, c - r * com), no, NEAR)
			_look_round(c, reach + 1.0)
	var near := NEAR
	var gone := 0.0       # how far it has moved since `touch` was asked for
	var looked := c
	var still := 0.0
	var was_c := c       # (where it was half a second ago: rocking on the spot without getting anywhere is lying still)
	var was_r := r
	var was_t := 0.0
	var next_key := clock + 0.06
	var top := c.y
	var topples := 0
	var calm := CALM
	while ran < time:
		if stop:
			return null
		steps += 1
		await _breathe()
		var fast := v.length() + w.length() * reach
		var dt := 1.0 / 60.0 if fast < 2.0 else 1.0 / 120.0
		v.y -= GRAVITY * dt
		if gone > REASK or gone + (fast + GRAVITY * dt) * dt > near - 0.004:
			near = NEAR + clampf((fast + GRAVITY * dt) * dt * 2.0, 0.0, 0.12)
			touch = _touching(k, Transform3D(r, c - r * com), no, near)
			gone = 0.0
			if c.distance_to(looked) > 0.9:
				_look_round(c, reach + 1.0)
				looked = c
		var turned := Basis(r.x * inv.x, r.y * inv.y, r.z * inv.z) * r.transposed()   # (how easily it turns, about the world's axes)
		var on := []
		var held := false
		for e in touch:
			var arm: Vector3 = r * (e[0] as Vector3)
			var n: Vector3 = e[2]
			var gap: float = (c + arm - e[1]).dot(n)
			if gap > near:
				continue
			var an := arm.cross(n)
			var least := -gap / dt if gap > 0.0 else minf(maxf(-gap - SLOP, 0.0) * 0.2 / dt, 0.5)
			var t1 := (n.cross(Vector3.UP) if absf(n.y) < 0.9 else n.cross(Vector3.RIGHT)).normalized()
			var t2 := n.cross(t1)
			var a1 := arm.cross(t1)
			var a2 := arm.cross(t2)
			on.append([n, an, turned * an, 1.0 / (1.0 + an.dot(turned * an)), least, 0.0,
					t1, a1, turned * a1, 1.0 / (1.0 + a1.dot(turned * a1)), 0.0,
					t2, a2, turned * a2, 1.0 / (1.0 + a2.dot(turned * a2)), 0.0])
			held = held or gap < 0.003
		for go in (14 if on.size() > 1 else 2):
			for e: Array in on:
				var add: float = (e[4] - v.dot(e[0]) - w.dot(e[1])) * e[3]
				var sum := maxf(e[5] + add, 0.0)
				add = sum - e[5]
				e[5] = sum
				if add != 0.0:
					v += e[0] * add
					w += e[2] * add
				var most: float = sum * GRIP
				if most > 0.0 or e[10] != 0.0 or e[15] != 0.0:
					var g1 := clampf(e[10] - (v.dot(e[6]) + w.dot(e[7])) * e[9], -most, most)
					v += e[6] * (g1 - e[10])
					w += e[8] * (g1 - e[10])
					e[10] = g1
					var g2 := clampf(e[15] - (v.dot(e[11]) + w.dot(e[12])) * e[14], -most, most)
					v += e[11] * (g2 - e[15])
					w += e[13] * (g2 - e[15])
					e[15] = g2
		var slow := 1.0 - (0.4 if not held else (1.5 if ran < calm else 6.0)) * dt
		v *= slow
		w *= slow
		v = v.limit_length(7.0)
		w = w.limit_length(9.0)
		c += v * dt
		var spin := w.length()
		if spin > 0.00001:
			r = (Basis(w / spin, spin * dt) * r).orthonormalized()
		gone += (v.length() + spin * reach) * dt
		ran += dt
		clock += dt
		if clock >= next_key:
			keys.append([clock, Transform3D(r, c - r * com)])
			next_key = clock + 0.06
		if c.y < top - DEEP:
			return null
		still = still + dt if held and v.length() < 0.012 and spin * reach < 0.015 else 0.0
		var rests := still > 0.2
		if ran - was_t >= 0.5:
			rests = rests or held and c.distance_to(was_c) < 0.006 and was_r.get_rotation_quaternion().angle_to(r.get_rotation_quaternion()) < 0.06
			was_c = c
			was_r = r
			was_t = ran
		if rests:
			var over := _topple(b["type"], r, topples) if not _stood else []
			# (one that something holds up from the side, a spade against a wall, may lean there)
			if over.is_empty() or touch.any(func(e: Array) -> bool: return e[1].y > c.y and (c + r * (e[0] as Vector3) - e[1]).dot(e[2]) < 0.004):
				break
			topples += 1
			v += over[0]
			w += over[1]
			calm = minf(ran + 1.5, time)
			still = 0.0
			was_t = ran
	# (whatever it is still sunk into, from landing: lifted out)
	for go in 3:
		var deepest := SLOP * 2.0
		var out := Vector3.ZERO
		for e in _touching(k, Transform3D(r, c - r * com), no, NEAR):
			var gap: float = (c + r * (e[0] as Vector3) - e[1]).dot(e[2])
			if -gap > deepest:
				deepest = -gap
				out = e[2] * (deepest - SLOP)
		if out == Vector3.ZERO:
			break
		c += out
	var to := Transform3D(r, c - r * com)
	keys.append([clock, to])
	return {"to": to, "keys": keys}


# Where it is `t` s into a fall.
static func pose_at(keys: Array, t: float) -> Transform3D:
	if t <= keys[0][0]:
		return keys[0][1]
	for i in range(1, keys.size()):
		if t <= keys[i][0]:
			var a: Transform3D = keys[i - 1][1]
			var b: Transform3D = keys[i][1]
			return a.interpolate_with(b, (t - keys[i - 1][0]) / maxf(keys[i][0] - keys[i - 1][0], 0.0001))
	return keys[-1][1]


# A fall to send: [seconds, x, y, z, quaternion x, y, z, w] for each of its moments.
static func pack(keys: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for e in keys:
		var t: Transform3D = e[1]
		var q := t.basis.get_rotation_quaternion()
		out.append_array([e[0], t.origin.x, t.origin.y, t.origin.z, q.x, q.y, q.z, q.w])
	return out


static func unpack(f: PackedFloat32Array) -> Array:
	var out := []
	for i in range(0, f.size() - 7, 8):
		var q := Quaternion(f[i + 4], f[i + 5], f[i + 6], f[i + 7])
		if not q.is_finite() or q.length() < 0.5 or not is_finite(f[i]) or not Vector3(f[i + 1], f[i + 2], f[i + 3]).is_finite():
			return []
		out.append([f[i], Transform3D(Basis(q.normalized()), Vector3(f[i + 1], f[i + 2], f[i + 3]))])
	return out


# As many of a fall's moments as are worth sending: `most`, spread evenly over it, the first and last among them.
static func fewer(keys: Array, most: int) -> Array:
	if keys.size() <= most:
		return keys
	var out := []
	for i in most:
		out.append(keys[roundi(float(i) * (keys.size() - 1) / (most - 1))])
	return out
