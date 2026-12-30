# The ripples round whoever wades (water_deep.gd; Dec 24). Every screen makes its own, from what it shows: nothing is sent.
#
# Fair play. A ripple must never tell a disguised demon from the prop it looks like, so there is ONE rule for both, and it
# knows nothing about who is who:
#   - Everything that could move is followed the same way: a loose prop, a player, a practice demon, a minion. What counts is
#     only what everybody sees anyway: where its middle is drawn (`measure`), how it lies, and how big a thing of that kind is.
#   - Nothing that stands still makes any, whatever it is. What moves makes one every so far it goes, stronger the faster it goes
#     and the bigger it is: walked, shoved, kicked or rolled, it is all the same.
#   - A centimeter more or less must never decide whether there is a ripple to be seen: something shoved comes to rest a hair
#     sooner or later by whose screen it is, and by whether it is a disguise (found by tests/test_water_net.sh). So there is no
#     line to cross: a new one is nothing at first and grows as what made it goes on, and the slower that is, the fainter.
#   - Nor may it matter how often it is drawn: a shoved prop is drawn where its last physics step left it, a disguise glides on
#     between two of them. So the rings lie on the way it went, each just so far on from the one before, also when that is
#     between two pictures. (They lay where the first picture past the mark showed it, further apart the bigger its steps: the
#     disguise, with its smaller ones, made one more in the same slide.)
#   - It is measured where it is DRAWN, so other players' ripples come as late as they do (remote_player.gd INTERP_DELAY).
#   - Something seen for the first time, or that has just changed into something else, starts from rest: a demon who takes a prop's
#     place, or leaves one behind, stirs nothing.
#   - Nobody invisible makes any, on their own screen neither: what you see there is what the others see.
#   - The same on every graphics setting, and the oldest go first when there are too many: never by whose they are.
# The sum of the rings a moving thing leaves behind is its wake: each runs out from where it was, as real ones do.
extends RefCounted

# (first guesses, all of them)
const MOST := 32           # ripples at once (water_shaders.gd RINGS)
const LASTS := 2.4         # s
const EVERY := 0.3         # m it goes between two, and a bit more for a wide thing
const TREMBLE := 0.001     # m: less than this is standing still (a body settling on the floor; a real prop lies dead still)
const STIR := 0.05         # m: something that lay still makes its first after this
const FULL := 3.5          # m/s: as strong as they get
const CREEPS := 0.25       # m/s: too slow to stir it at all, and from there...
const STIRS := 0.8         # ...to here they fade in
const FIRST := 0.1         # the first from rest is this strong, however fast it goes off: that can't be told from the first picture of it moving
const GROWS := 0.15        # m it goes on till its last one is as strong as it gets
const SPLASH := 1.2        # m/s down through the surface (or up out of it), and it splashes
const JUMPED := 3.0        # m in one go: it was put there, it didn't move there
const SETTLE := 0.35       # s after changing into something else (on other screens a demon still slides into the prop's place)
const SPAN := 0.1          # s: its speed is taken over this long
const LOOK_AGAIN := 0.5    # s between two looks for the props that lie in or near water

static var rings: Array = []       # [x, z, age, strength, half its width, which water, how strong it gets]
static var made := 0               # how many so far (tests)
static var log: Array = []         # (tests: every one, with what made it, while `keep`: [when, by, where, the ring itself, half its width])
static var keep := false

static var _tell := OS.has_feature("editor") and "--ripple-log" in OS.get_cmdline_user_args()   # (tests/test_water_net.sh; never in a released game)
static var _clock := 0.0
static var _frame := -1
static var _seen := {}             # instance id -> what we know of it
static var _props: Array = []      # props in or near the water: [node, where its look was, its id]
static var _look := 0.0
static var _shown := false


# Called by every sheet one wades in; the first in a frame does it for all.
static func tick(tree: SceneTree, delta: float) -> void:
	var f := Engine.get_process_frames()
	if f == _frame:
		return
	_frame = f
	_clock += delta
	for r: Array in rings:
		r[2] += delta
	while not rings.is_empty() and rings[0][2] > LASTS:   # (the oldest is always first, give or take a picture)
		_gone(rings.pop_front())
	var waters: Array = load("res://scripts/water_deep.gd").waded(tree)
	_look -= delta
	if _look <= 0.0:
		_look = LOOK_AGAIN
		_props = _near(tree, waters)
		for id in _seen.keys():
			if _clock - float(_seen[id]["seen"]) > 1.0:
				_seen.erase(id)
	for e: Array in _props:
		var n = e[0]
		if not is_instance_valid(n) or not (n as Node).is_inside_tree():
			continue
		var xf: Transform3D = _look_of(n).global_transform
		if xf == e[1]:   # (nearly every one, nearly always)
			if _seen.has(e[2]):
				_seen[e[2]]["seen"] = _clock
			continue
		e[1] = xf
		_follow(n, waters)
	for g in [&"snow_walker", &"demon"]:
		for n in tree.get_nodes_in_group(g):
			if n is Node3D and (n as Node).is_inside_tree():
				_follow(n, waters)
	_show(waters)


static func clear() -> void:
	rings.clear()
	_seen.clear()
	_props.clear()
	_look = 0.0


# The loose props that lie in one of the waters, or could soon be in it.
static func _near(tree: SceneTree, waters: Array) -> Array:
	var out := []
	var boxes := []
	for w in waters:
		var at: Vector3 = w.global_position
		boxes.append([at, (w.size as Vector2).length() * 0.5 + 8.0, w])
	var known := {}
	for e: Array in _props:
		known[e[2]] = e
	for n in tree.get_nodes_in_group(&"prop"):
		if not n is Node3D or not n.has_meta("prop_type"):
			continue
		var p: Vector3 = (n as Node3D).global_position
		for b: Array in boxes:
			if absf(p.x - b[0].x) < b[1] and absf(p.z - b[0].z) < b[1] and absf(p.y - b[0].y) < 12.0 and b[2].inland(p) < 8.0:
				out.append(known.get(n.get_instance_id(), [n, Transform3D(), n.get_instance_id()]))
				break
	return out


# What everybody sees of it: [where its middle is drawn, how it lies, what it looks like ("": a body), a body's size]. [] when
# it isn't to be seen.
static func measure(n: Node3D) -> Array:
	if not n.is_visible_in_tree():
		return []
	var type := ""
	var look: Node3D = n
	if n.has_meta("prop_type"):
		type = str(n.get_meta("prop_type"))
		look = _look_of(n)
	elif n.get("possessed_type") != null:     # us (player.gd)
		if float(n.vanish_time) > 0.0:
			return []
		type = n.possessed_type
		if type != "" and n._prop_visual() != null:
			look = n._prop_visual()
	elif n.get("_vanished") != null:          # another player (remote_player.gd: on the host only their look slides)
		if n._vanished:
			return []
		type = n.form
		if is_instance_valid(n._visual):
			look = n._visual
	elif n.get("prop_type") != null:          # a practice demon
		type = str(n.prop_type)
		look = _look_of(n)
	elif n.get("form") != null:               # a minion
		type = str(n.form)
	var at := look.global_position
	var PropLib = load("res://scripts/prop_library.gd")
	if type != "" and PropLib.TYPES.has(type):
		var b := look.global_basis.orthonormalized()
		return [at + b * Vector3(0.0, PropLib.height(type) * 0.5, 0.0), b, type, Vector2.ZERO]
	var role = n.get("role")
	var Bodies: GDScript = load("res://scripts/bodies.gd")
	role = role if role is String and role != "" else "demon"   # (a minion has none: it is a demon's)
	var d := Vector2(Bodies.BODY_RADIUS * Bodies.scale_for(role), Bodies.height_for(role))
	return [at + Vector3.UP * d.y * 0.5, Basis(), "", d]


# A prop's look: its first child, which turns as it rolls (main.gd _spawn_prop, knock.gd, bot_demon.gd).
static func _look_of(n: Node3D) -> Node3D:
	var l := n.get_child(0) as Node3D if n.get_child_count() > 0 else null
	return l if l != null else n


static func _follow(n: Node3D, waters: Array) -> void:
	var id := n.get_instance_id()
	var m := measure(n)
	if m.is_empty():
		_seen.erase(id)
		return
	var mid: Vector3 = m[0]
	var s: Dictionary = _seen.get(id, {})
	if s.is_empty() or s["type"] != m[2] or _clock - float(s["seen"]) > 0.3 or mid.distance_to(s["mid"]) > JUMPED or _clock < float(s["quiet"]):
		var quiet := _clock + SETTLE if not s.is_empty() and s["type"] != m[2] else float(s.get("quiet", 0.0))
		_seen[id] = {"type": m[2], "mid": mid, "seen": _clock, "from": mid, "was": [[_clock, mid]], "quiet": quiet, "since": _clock, "rested": false}
		_seen[id]["under"] = _under(mid, m, waters)[0]
		return
	var before_now := float(s["seen"])
	s["seen"] = _clock
	if mid.distance_to(s["mid"]) < TREMBLE:
		return
	var last: Vector3 = s["mid"]   # (from here to `mid` since the last picture it moved in, `then`)
	s["mid"] = mid
	# how fast: from where it was a tenth of a second ago, so it doesn't matter whether it glides or is told of 20 times a second
	var was: Array = s["was"]
	var then := float(was[-1][0])
	if _clock - then > SPAN * 1.2:
		then = before_now
		s["from"] = was[-1][1]   # (counted from where it lay, whichever picture its first ripple comes in)
		s["since"] = before_now
		s["rested"] = true
		was = [[_clock - SPAN, was[-1][1]]]   # (it stood there till now)
		s["was"] = was
	while was.size() > 1 and _clock - float(was[1][0]) >= SPAN - 0.005:
		was.pop_front()
	var speed: Vector3 = (mid - (was[0][1] as Vector3)) / maxf(_clock - float(was[0][0]), SPAN)
	was.append([_clock, mid])
	var u := _under(mid, m, waters)
	var under: float = u[0]
	var before: float = s["under"]
	s["under"] = under
	if s.has("ring"):   # (its last one still grows)
		_grow(s, mid)
	var r: float = u[2]
	var big := sqrt(clampf(r / 0.35, 0.12, 2.2))
	if (under > 0.0) != (before > 0.0) and absf(speed.y) > SPLASH:
		# in through the surface, or up out of it (carried in over an edge is no splash: it has no speed downward)
		var w = u[1] if under > 0.0 else s.get("water")
		if is_instance_valid(w):
			_ring(w, mid, clampf(absf(speed.y) / 6.0, 0.25, 1.0) * big * (1.25 if speed.y < 0.0 else 0.7), r, n)
			s["from"] = mid
			s["since"] = _clock
			s["rested"] = false
	if under <= 0.0:
		s["from"] = mid
		s["since"] = _clock
		return
	s["water"] = u[1]
	if before <= 0.0:   # (in over the edge since the last picture: counted from there)
		var dry := 0.0
		var wet := 1.0
		for i in 6:
			var half := (dry + wet) * 0.5
			if _under(last.lerp(mid, half), m, waters)[0] > 0.0:
				wet = half
			else:
				dry = half
		last = last.lerp(mid, wet)
		then = lerpf(then, _clock, wet)
		before = under
		s["from"] = last
		s["since"] = then
	# Every mark it passed on the way from there to here
	var a := last
	var on := 0.0            # how much of that way is behind us
	while true:
		var first: bool = s["rested"]
		var every := STIR if first else EVERY + r * 0.25
		var k := _passes(s["from"], a, mid, every)
		if k < 0.0:
			return
		on += (1.0 - on) * k
		a = a.lerp(mid, k)
		var at := lerpf(then, _clock, on)
		var deep := lerpf(before, under, on)
		var over: float = u[3] - deep   # how far it stands out of the water (below 0: it is under it altogether)
		var seen := clampf(1.0 + over / 0.5, 0.0, 1.0) * clampf(deep / 0.12, 0.35, 1.0)
		# (as strong as it went fast on the way here, all in all: how fast it goes at this very moment is another thing from one
		# picture to the next while it stops, and it stops in other pictures on other screens)
		var fast := every / maxf(at - float(s["since"]), 0.05)
		var strength := (FIRST if first else clampf(fast / FULL, 0.16, 1.0) * smoothstep(CREEPS, STIRS, fast)) * big * seen
		s["rested"] = false
		if not first:
			s["from"] = a
			s["since"] = at
		if strength > 0.02:
			s["ring"] = _ring(u[1], a, strength, r, n)
			s["ring"][2] = _clock - at
			s["ring"][3] = 0.0
			_grow(s, mid)


# Its last ring is as strong as it has gone on from there: nothing at first, all it will be after GROWS.
static func _grow(s: Dictionary, mid: Vector3) -> void:
	var g: Array = s["ring"]
	g[3] = maxf(g[3], g[6] * minf(Vector2(mid.x - g[0], mid.z - g[1]).length() / GROWS, 1.0))
	if g[3] >= g[6]:
		s.erase("ring")


# How much of the way from `a` to `b` is gone when it is `far` from `from`, as the crow flies along the water (-1: it isn't yet at `b`).
static func _passes(from: Vector3, a: Vector3, b: Vector3, far: float) -> float:
	var f := Vector2(a.x - from.x, a.z - from.z)
	var d := Vector2(b.x - a.x, b.z - a.z)
	if (f + d).length() < far:
		return -1.0
	var c := f.length_squared() - far * far
	if c >= 0.0 or d.length_squared() < 0.0000001:
		return 0.0   # (it is there already: how far apart they lie goes by how it lies)
	var fd := f.dot(d)
	return clampf((sqrt(fd * fd - d.length_squared() * c) - fd) / d.length_squared(), 0.0, 1.0)


# [how far its lowest point is under water, which water, half its width, how tall it stands as it lies]
static func _under(mid: Vector3, m: Array, waters: Array) -> Array:
	var r: float = m[3].x
	var tall: float = m[3].y
	if m[2] != "":
		var PropLib = load("res://scripts/prop_library.gd")
		r = PropLib.half_width(m[2])
		tall = PropLib.half_tall(m[2], m[1]) * 2.0
	var foot := mid + Vector3.DOWN * (tall * 0.5 - 0.02)   # (a hair up: it stands ON the bed)
	var most := 0.0
	var which = null
	for w in waters:
		var u: float = w.under(foot)
		if u > most:
			most = u
			which = w
	return [most, which, r, tall]


static func _ring(water, at: Vector3, strength: float, r: float, by: Node) -> Array:
	made += 1
	var ring := [at.x, at.z, 0.0, strength, r * 0.8, float(water.body_no), strength]
	rings.append(ring)
	if _tell:
		ring.append("ripple %.2f %s %s %%.2f %.2f %.2f" % [Time.get_ticks_msec() / 1000.0, "real" if by.is_in_group("prop") else "player", measure(by)[2] if not measure(by).is_empty() else "-", at.x, at.z])
	if rings.size() > MOST:
		_gone(rings.pop_front())
	if keep:
		log.append([_clock, by, at, ring, r])
	return ring


static func _gone(ring: Array) -> void:
	if ring.size() > 7 and ring[3] > 0.02:
		print(ring[7] % ring[3])


# Every material of water one wades in is told of them all: the shader picks its own by the number of its water.
static func _show(waters: Array) -> void:
	if rings.is_empty() and not _shown:
		return
	_shown = not rings.is_empty()
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	a.resize(MOST)
	b.resize(MOST)
	var lo := Vector2(INF, INF)
	var hi := -lo
	for i in rings.size():
		var r: Array = rings[i]
		var far: Vector2 = Vector2.ONE * (r[4] + 0.4 + r[2] * (0.85 + 0.55 + 5.0))   # (as the shader has them run out; the last: the fastest river)
		lo = lo.min(Vector2(r[0], r[1]) - far)
		hi = hi.max(Vector2(r[0], r[1]) + far)
		a[i] = Vector4(r[0], r[1], r[2], r[3])
		b[i] = Vector4(r[4], r[5], 0.0, 0.0)
	var told := {}
	for w in waters:
		var m: ShaderMaterial = w.surface
		if told.has(m):
			continue
		told[m] = true
		m.set_shader_parameter("rings", rings.size())
		m.set_shader_parameter("ringed", Vector4(lo.x, lo.y, hi.x, hi.y) if not rings.is_empty() else Vector4.ZERO)
		m.set_shader_parameter("ring", a)
		m.set_shader_parameter("ring2", b)
