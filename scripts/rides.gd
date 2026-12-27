# Playground rides (Dec 10, the map builder's notes S11 and S12): "building" kinds, placed, turned, resized,
# coloured and given a look in Creative like the waterfall.
#   merry_go_round   a classic playground roundabout that slowly spins (merry_go_round.gd)
#   carousel         a fairground carousel: it turns, its figures rise and fall on their poles (carousel.gd)
#   conveyor_belt    a closed loop that carries whatever is on it (conveyor_belt.gd: Dec 25)
#   big_wheel        a fairground wheel; its cabins stay upright and carry whoever stands in them (big_wheel.gd: Dec 25)
# Every copy's angle (and every figure's height) comes from the WALL CLOCK, as the band's songs and the day cycle
# do: the same angle on every screen with nothing sent, the same in Creative, a test round and a game. The bulbs
# chase from the same clock (ride_geo.gd's `clock` uniform, written here once a frame).
# Standing on them: player.gd never rides the engine's moving platforms (`platform_floor_layers = 0`: other players'
# bodies would carry you). The merry-go-round's collision is still: a static disc (it turns under your feet, you don't
# go round). The carousel (Dec 15) is walked onto: its deck and all that turns with it are a body under "Spin", each
# figure has a body of its own under its mesh (they turn, rise and fall with what you see), and `carry()` says where
# the ride has taken a point between two moments of the wall clock; player.gd moves you by it when you stand on a body
# with meta "ride_carry" (disguised or not: Dec 17, the loose props on the deck ride too, _carry_props, so a disguise is carried and turned like them and nothing gives it away). The host allows for it in
# its speed check (`carry_speed`). Bodies are posed in _physics_process, before the players (process_physics_priority).
# No particles, no instance uniforms: meshes are built once per look and shared (ride_geo.gd material()).
#
# The belt and the wheel (Dec 25) have a `path` of their own, an object that says where a thing on them is at any time of
# the RIDE'S OWN clock; every function here that knows the round deck asks it first. Its own clock (`own`) runs from the round's
# start (`since`) less the time it has stood still: a stopped belt stays where it is and goes on from there (`switch`), where the
# two old rides, stopped, stand at t = 0. All in the "Frame": a child that undoes the piece's scale, so a resized belt gets a longer
# loop, never a wider belt or a stretched cabin.
# WHICH CLOCK: every moment given to a function of the belt or the wheel is one of `host_now()`: the HOST's clock, on every screen.
# (Two PCs' own clocks may be a second apart: 1.2 m of belt, and a demon who stands between two crates at home stands in one of them
# elsewhere.) The two old rides stay on `now()`, this PC's own. `clock()` says it for either.
extends Node3D

const RideGeo = preload("res://scripts/ride_geo.gd")
const MerryGoRound = preload("res://scripts/merry_go_round.gd")
const Carousel = preload("res://scripts/carousel.gd")
const ConveyorBelt = preload("res://scripts/conveyor_belt.gd")
const BigWheel = preload("res://scripts/big_wheel.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const LookAlikes = preload("res://scripts/look_alikes.gd")

const KINDS := {"merry_go_round": "Merry-go-round (spins)", "carousel": "Carousel (turns; figures rise and fall)",
	"conveyor_belt": "Conveyor belt (a loop; carries what's on it)", "big_wheel": "Big wheel (turns; ride in its cabins)"}
const PARTS := {"merry_go_round": MerryGoRound, "carousel": Carousel, "conveyor_belt": ConveyorBelt, "big_wheel": BigWheel}
const PATHS := ["conveyor_belt", "big_wheel"]   # (these have a path of their own)

# Set by preview tools to draw a moment of their choosing (wall-clock seconds); < 0 = the real clock.
static var preview_time := -1.0
static var _offset := 0.0
static var _synced_at := -1.0e9
static var _clock_frame := -1

# The belt's and the wheel's clock (host_now, below).
const BEST_OF := 6       # how many of the last askings it goes by: the quickest of them
const EASING := 0.05     # how much faster or slower than a real one it may run while it is put right
const TRIP_MOST := 10.0  # s: an answer that took longer says nothing
static var waiting := false      # we play in somebody else's game, and haven't been told their time yet: our belts stand
static var round_zero := NAN     # when this round began. NAN: no round we were told of (each from when it came into the world); INF: we will be told
static var _mine_from := NAN     # what makes this PC's ticks a time of day: read once, so it never jumps
static var _trips := []          # the last answers: [there and back (s), how far the host's clock is ahead of ours]
static var _shift := [0.0, 0.0, 0.0]   # [our clock when it was last put right, how far we were ahead then, how far we are to be]
static var _clock_no := 0        # goes up when the clock jumps

var period := 10.0
var bob_period := 3.0
var bob := 0.0
var still := false        # a piece's "still": true (Ted, Dec 10: "a toggle for whether they are actively moving"): posed at t = 0
var carries := false      # whoever stands on it goes round with it (the carousel: Dec 15)
var _spin: Node3D
var _figs: Array = []     # [node, rest y, phase]
var path: RefCounted = null   # the belt's or the wheel's: where things on it go (null: a round deck, all below)
var _frame: Node3D            # ...everything of it, at its true size whatever the piece's scale
var _look := 0
var _tint = null
var _fitted := Vector3.ONE    # the scale it was last built for
var _posed := -INF            # the own time it is posed at, and the one its riders were last put at
var _placed := -INF
var _refit_in := -1.0         # s until it is built again for a new scale (Creative: while it is being pulled, it stretches)


func _init() -> void:
	process_physics_priority = -10   # (posed before the players move, so they stand on where it is this step)


static func looks(kind: String) -> Array:
	return (PARTS.get(kind, MerryGoRound) as GDScript).LOOKS


static func size(kind: String) -> Vector3:
	return (PARTS.get(kind, MerryGoRound) as GDScript).size()


# Wall-clock seconds, smooth from frame to frame (the system clock read every 20 s, the steady tick in between).
static func now() -> float:
	if preview_time >= 0.0:
		return preview_time
	var tk := Time.get_ticks_usec() / 1000000.0
	if tk - _synced_at > 20.0:
		_offset = Time.get_unix_time_from_system() - tk
		_synced_at = tk
	return tk + _offset


# ---------------- one clock for the belts and the wheels, whoever looks (Dec 25)
# The host's. Its own game and one on its own just read it: ticks since the start, made a time of day once, so it never jumps. A game
# that joins asks for it now and then (net_game.gd sends; nothing about anybody is in it): what it had when it asked, what the host's
# showed, what it has when the answer comes. Halfway there and back is when the host looked, give or take half the trip, so the
# quickest of the last few answers is believed. The first is taken at once; after that the clock only runs a little faster or slower
# till it is right: never a jump, never back.

# This PC's clock, for the asking: `asked` and `answered` below.
static func my_clock() -> float:
	if preview_time >= 0.0:
		return preview_time
	var tk := Time.get_ticks_usec() / 1000000.0
	if is_nan(_mine_from):
		_mine_from = Time.get_unix_time_from_system() - tk
	return tk + _mine_from


static func host_now() -> float:
	var t := my_clock()
	return t + _ahead_at(t)


static func _ahead_at(t: float) -> float:
	return move_toward(_shift[1], _shift[2], EASING * maxf(t - _shift[0], 0.0))


# We host, play alone, or have left somebody's game (false), or we have just joined one (true: our belts stand till its first answer).
static func clock_starts(in_anothers_game: bool) -> void:
	_trips = []
	_shift = [0.0, 0.0, 0.0]
	waiting = in_anothers_game
	_clock_no += 1


# One answer: `asked` and `answered` by my_clock(), `host` what the host's host_now() was in between.
static func clock_measured(asked: float, host: float, answered: float) -> void:
	var trip := answered - asked
	if not (is_finite(asked) and is_finite(host) and is_finite(answered)) or trip < 0.0 or trip > TRIP_MOST:
		return
	var first := _trips.is_empty()
	_trips.append([trip, host - (asked + answered) * 0.5])
	if _trips.size() > BEST_OF:
		_trips.pop_front()
	var best: Array = _trips[0]
	for a: Array in _trips:
		if a[0] < best[0]:
			best = a
	var t := my_clock()
	_shift = [t, best[1] if first else _ahead_at(t), best[1]]
	if first:
		waiting = false
		_clock_no += 1


# The clock this ride goes by.
func clock() -> float:
	return now() if path == null else host_now()


# A round begins, by the host's clock (its host_now(), sent to everybody; a game on its own too), for every belt and wheel there is
# and for those still to come into the world. INF: a round we joined, and haven't been told of yet: they stand where the map has them.
# NAN: no round (Creative): each goes from when it came into the world.
static func round_begins(tree: SceneTree, at := NAN) -> void:
	round_zero = at
	for r in with_paths(tree, true):
		r.begin()


# (Not Creative's own copy of the map while it sleeps, during a test play: it stands in the very same place, and carries nobody.)
static func with_paths(tree: SceneTree, asleep_too := false) -> Array:
	return tree.get_nodes_in_group("rides").filter(func(r) -> bool:
		return r is Node3D and r.get("path") != null and (r as Node3D).is_inside_tree() and (asleep_too or (r as Node3D).can_process()))


static var _built := {}


static func _parts(kind: String, look: int) -> Dictionary:
	var key := "%s|%d" % [kind, look]
	if not _built.has(key):
		_built[key] = Carousel.build(look) if kind == "carousel" else MerryGoRound.build(look)
	return _built[key]


static func make(kind: String, look := 0) -> Node3D:
	if not KINDS.has(kind):
		kind = "merry_go_round"
	look = clampi(look, 0, looks(kind).size() - 1)
	if kind in PATHS:
		return _make_on_path(kind, look)
	var p := _parts(kind, look)
	var root = load("res://scripts/rides.gd").new()
	root.name = "Ride"
	root.set_meta("ride", kind)
	root.period = p["period"]
	root.bob_period = p.get("bob_period", 3.0)
	root.bob = p.get("bob", 0.0)
	root.carries = p.get("carry", false)
	var wear: float = p.get("wear", 0.0)
	root.set_meta("wear", wear)
	var base := MeshInstance3D.new()
	base.name = "Base"
	base.mesh = p["base"]
	RideGeo.dress(base, base.mesh, null, wear)
	root.add_child(base)
	var spin := Node3D.new()
	spin.name = "Spin"
	root.add_child(spin)
	root._spin = spin
	var deck := MeshInstance3D.new()
	deck.name = "Deck"
	deck.mesh = p["spin"]
	RideGeo.dress(deck, deck.mesh, null, wear)
	spin.add_child(deck)
	var i := 0
	for f: Array in p["figs"]:
		var fm := MeshInstance3D.new()
		fm.name = "Figure%d" % i
		fm.mesh = f[0]
		fm.transform = f[1]
		fm.visibility_range_end = 140.0
		RideGeo.dress(fm, fm.mesh, null, wear)
		spin.add_child(fm)
		var fig := -1
		if f[3]:
			fig = root._figs.size()
			root._figs.append([fm, (f[1] as Transform3D).origin.y, float(f[2])])
		if f.size() > 4 and not (f[4] as Array).is_empty():
			# (its own body under the figure: it goes where the figure goes, round and up and down)
			fm.add_child(_body("FigureBody", f[4], fig if root.carries else -2))
		i += 1
	if p["bulbs"] != null:
		var bl: Array = p["bulbs"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = bl[0]
		mm.instance_count = (bl[1] as Array).size()
		for k in mm.instance_count:
			mm.set_instance_transform(k, bl[1][k])
			mm.set_instance_custom_data(k, Color(bl[2][k], 0, 0, 0))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Bulbs"
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 160.0
		RideGeo.dress(mmi, bl[0], null, 0.0)
		spin.add_child(mmi)
	root.add_child(_body("Body", p["shapes"], -2))
	if p.has("spin_shapes"):
		spin.add_child(_body("SpinBody", p["spin_shapes"], -1 if root.carries else -2))
	root.add_to_group("rides")
	root._pose(now())
	return root


static func _make_on_path(kind: String, look: int) -> Node3D:
	var root = load("res://scripts/rides.gd").new()
	root.name = "Ride"
	root.set_meta("ride", kind)
	root.path = (PARTS[kind] as GDScript).new()
	root.carries = true
	root._look = look
	root._frame = Node3D.new()
	root._frame.name = "Frame"
	root.add_child(root._frame)
	root._fit()
	root.set_notify_local_transform(true)   # (its scale: _notification)
	root.add_to_group("rides")
	return root


# Builds it at the size its scale asks for: a longer loop or a bigger wheel, never a wider belt or a stretched cabin.
func _fit() -> void:
	_fitted = scale
	_refit_in = -1.0
	_frame.transform = Transform3D(Basis.from_scale(Vector3.ONE / _fitted), Vector3.ZERO)
	if path.fit(_fitted) or _frame.get_child_count() == 0:
		for c in _frame.get_children():
			_frame.remove_child(c)
			c.free()
		set_meta("wear", path.build(_look, _frame, _tint))
		_riders.clear()
		_fresh.clear()
		_scan_count = -1
	if is_inside_tree():
		begin()   # (what is on it is where the map has it: so from the start)
	_posed = -INF
	_pose(clock())


func _notification(what: int) -> void:
	if path == null or _frame == null:
		return
	if what == NOTIFICATION_LOCAL_TRANSFORM_CHANGED and not scale.is_equal_approx(_fitted):
		if is_inside_tree():
			_refit_in = 0.2
		else:
			_fit()


# A body for a list of [shape, transform]. `carry`: -2 carries nobody, -1 the turning deck (and all that turns with
# it), 0+ the figure of that number in `_figs` (turning, rising and falling). player.gd reads it (meta "ride_carry").
static func _body(nm: String, shapes: Array, carry: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = nm
	body.collision_layer = 1
	if carry > -2:
		body.set_meta("ride_carry", carry)
	for s: Array in shapes:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	return body


# A placed piece's "color": the merry-go-round's main wedges, the carousel's canopy stripes, valance and dome.
# White = as the look has it (as the playground pieces do). Only the parts built to take it change (UV2.x).
static func recolor(root: Node, color: Color) -> void:
	var wear: float = root.get_meta("wear", 0.0)
	var tint = null if color.is_equal_approx(Color.WHITE) else Color(color.r, color.g, color.b)
	if root.get("path") != null:
		root._tint = tint   # (built again at another size, it keeps its color)
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if not mi.has_meta("own_material"):   # (the belt's plates)
			RideGeo.dress(mi, mi.mesh, tint, wear)


# Turning or standing still (Creative's "Turning" box; the map piece's "still": true). A still ride stands at its
# t = 0 pose, so it's the same on every screen. Its bulbs still chase (lights, not motion).
# The belt and the wheel stop where they are, and go on from there: at the moment `at` (host_now(); now, when it isn't said).
# Not on the map yet, they are as the map has them: `starts_still`.
static func set_still(root, on: bool, at := -1.0) -> void:
	if root is Node and root.get_script() == load("res://scripts/rides.gd"):
		if root.path != null:
			if root.is_inside_tree():
				root.switch(not on, at if at >= 0.0 else host_now())
			else:
				root.starts_still = on
				root.begin()
			return
		root.still = on
		root._pose(0.0 if on else now())


# ---------------- the belt's and the wheel's own time (Dec 25)
# It counts from `since`, the round's start: at 0 everything on it is where the map put it. (From 1970, as the old rides, all that
# doesn't fit through a hatch would stand at it in the very first frame, one inside the other.) Not known yet, it stands at 0.
# How far a ride is `switched` (0: as the map has it, 1: the other way) moves over RAMP seconds after each switch, and all
# there is to know is a mark: [since, when, the switched time up to then, how far switched then, which way it is going (0 or 1)].
# A ride that starts turning has run (the time since the start less its switched time), one that starts still its switched time: so
# one mark does for every ride on a lever, for those who join late too, and nothing jumps: only its speed changes.
const RAMP := 0.8        # s from full speed to a stop, and back (a first guess)
const MARKS := 8         # how many switches back it still knows: a step that began before one is worked out right

var starts_still := false
var since := INF
var _own_zero := false   # ...is just when it came into the world
var _clock_was := -1     # (_clock_no then)
var _marks: Array = []   # [when, switched time, how far, which way]


func _enter_tree() -> void:
	if path != null:
		begin()


# As the map has it, from the moment `at` on (host_now()); from the round's start, when that isn't said (round_begins). It may be in a
# moment still to come: till then it stands. (`marks`: set_time_mark's.)
func begin(at := NAN, marks := []) -> void:
	_own_zero = is_nan(at) and is_nan(round_zero)
	since = at if not is_nan(at) else (host_now() if _own_zero else round_zero)
	_clock_was = _clock_no
	_marks = marks
	_new_for = FRESH_STEPS
	_scan_in = 0.0
	_changed(since if marks.is_empty() else float(marks[0][0]))


# Does it stand because nobody has said yet when the round began, or what the time is?
func unknown() -> bool:
	return waiting or is_inf(since)


# Somebody pulled a lever at the moment `at` (host_now()): it runs from then on, or stops.
func switch(turning: bool, at: float) -> void:
	var to := 1.0 if turning == starts_still else 0.0
	if not _marks.is_empty():
		at = maxf(at, float(_marks[-1][0]))
	elif is_finite(since):
		at = maxf(at, since)
	if to == (float(_marks[-1][3]) if not _marks.is_empty() else 0.0):
		return
	var s := _switched(at)
	_marks.append([at, s[0], s[1], to])
	if _marks.size() > MARKS:
		_marks.pop_front()
	_changed(at)


# The mark that says it all, and taking one over (someone who joins). One number, only `since`: never switched.
func time_mark() -> Array:
	return [since] + (_marks[-1] if not _marks.is_empty() else [])


func set_time_mark(mark: Array) -> void:
	if not mark.size() in [1, 5] or not mark.all(func(v) -> bool: return typeof(v) in [TYPE_FLOAT, TYPE_INT] and is_finite(v)):
		return
	begin(mark[0], [[float(mark[1]), float(mark[2]), clampf(mark[3], 0.0, 1.0), clampf(mark[4], 0.0, 1.0)]] if mark.size() == 5 else [])


# Its own time isn't what we thought, from the moment `after` on: what came to rest on it since then did so at another place of its path.
func _changed(after: float) -> void:
	_posed = -INF
	_placed = -INF
	if _frame == null:
		return
	_pose(clock())
	var low_first := _riders.values()
	low_first.sort_custom(func(a: Array, b: Array) -> bool: return _deep(a[1]) < _deep(b[1]))
	for r: Array in low_first:
		if not is_instance_valid(r[0]) or not r[0].has_meta("rides_from"):
			continue
		_know_under(r[1])
		var from: Array = r[0].get_meta("rides_from")
		var seat := _rest_seat(r[0], from) if from[1] > after else {}
		if not seat.is_empty():
			if seat.has("stop"):
				seat["stop"] = r[1].get("stop", INF)
			elif seat.has("till"):
				seat["till"] = seat["from"] + r[1].get("till", INF) - r[1]["from"]
			r[1] = seat
			r[2] = _late(r[0], seat)


# [The switched time up to the moment t, how far switched it is then].
func _switched(t: float) -> Array:
	var m: Array = []
	for k in _marks:
		if m.is_empty() or t >= float(k[0]):
			m = k
	if m.is_empty():
		return [0.0, 0.0]
	var dt: float = t - m[0]
	var f: float = m[2]
	if dt < 0.0:   # (before the first switch it knows of: as it stood then)
		return [m[1] + f * dt, f]
	var way := signf(m[3] - f)
	var ramp := minf(dt, absf(m[3] - f) * RAMP)
	return [m[1] + f * ramp + way * ramp * ramp / (2.0 * RAMP) + m[3] * (dt - ramp), f + way * ramp / RAMP]


# The ride's own clock at a moment of the host's.
func own(t: float) -> float:
	if unknown():
		return 0.0
	return _switched(t)[0] if starts_still else maxf(t - since, 0.0) - _switched(t)[0]


func _process(delta: float) -> void:
	var t := now()
	if path != null:
		if _refit_in >= 0.0:
			_refit_in -= delta
			if _refit_in < 0.0:
				_fit()
		_pose(host_now())
		if _looked_early and not unknown():   # (not at the next look, up to a second later: what they stand on goes from now on)
			_looked_early = false
			_find_riders(get_tree().get_nodes_in_group("prop"))
		_place_riders()   # (every frame too: a disguise glides, so a real prop mustn't step 60 times a second)
	elif not still:
		_pose(t)
	var fr := Engine.get_process_frames()
	if fr != _clock_frame:   # (one write a frame for every ride on the map: they share their materials)
		_clock_frame = fr
		var c := fposmod(t, 3600.0)
		for m: ShaderMaterial in RideGeo.mats.values():
			m.set_shader_parameter("clock", c)


func _physics_process(delta: float) -> void:
	if path != null:
		if _own_zero and _clock_was != _clock_no:
			begin()   # (the clock it began by isn't the one it goes by now)
		if _new_for > 0:   # (what came into the world with it can't be found before the next physics step)
			_new_for -= 1
			if path.has_method("forget_walls"):
				path.forget_walls()
	if path != null or not still:
		_pose(clock())   # (the bodies too: where they are for this physics step)
		if carries:
			_carry_props(delta)


# Loose props standing on the deck go round with it (Sara, Dec 17: a disguised demon was carried round but the real
# props weren't, and the deck went through her; and a real prop that stayed put would have given a disguise away).
# Each rider is kept in the ride's own space at the deck's angle 0 (where the map placed it) and put at the deck's angle
# NOW every step: from the wall clock alone, the same on every screen, no drift, nothing sent. A prop that gets knocked,
# pulled by an orb or told where to rest (meta "moved_to", or a Knock node at work) stops riding and stays where it
# landed: the host's rest spot is a world position and screens would disagree on which angle it was taken at.
var _riders := {}            # prop instance id -> [prop, its origin in the ride's space, its basis (world, angle 0)]; on a path [prop, seat, how late (_late)]
var _scan_in := 0.0
var _scan_count := -1
var _looked_early := false   # there were some whose place hangs on the time, and nobody had told us that yet


func _carry_props(delta: float) -> void:
	if (_spin == null and path == null) or not is_inside_tree():
		return
	var tree := get_tree()
	_scan_in -= delta
	var group := tree.get_nodes_in_group("prop")
	if _scan_in <= 0.0 or group.size() != _scan_count:
		_scan_in = 1.0
		_scan_count = group.size()
		_find_riders(group)
	if path != null:
		if not _fresh.is_empty():
			_find_stops()
		_place_riders()
		return
	if _riders.is_empty():
		return
	var xf := global_transform
	var up := xf.basis.y.normalized()
	var ang := _spin.rotation.y
	var turn := Basis(Vector3.UP, ang)
	for id in _riders.keys():
		var r: Array = _riders[id]
		var prop = r[0]
		if not is_instance_valid(prop) or _no_longer_rides(prop):
			_riders.erase(id)
			continue
		(prop as Node3D).global_transform = Transform3D(Basis(up, ang) * (r[2] as Basis), xf * (turn * (r[1] as Vector3)))


func _no_longer_rides(prop: Node) -> bool:
	if prop.has_meta("moved_to"):
		return true
	var k := prop.get_node_or_null("Knock")
	return k != null and k.is_physics_processing()


# Props sitting on the deck (inside its rim, outside the drum, its lowest point on the deck's top), at the pose the map
# gave them: only ever called for ones that haven't moved, so that pose is the deck's angle 0.
func _find_riders(group: Array) -> void:
	if path != null:
		_seat_riders(group)
		return
	var inv := global_transform.affine_inverse()
	for n in group:
		if not (n is StaticBody3D) or not n.has_meta("prop_index") or _riders.has(n.get_instance_id()) or _no_longer_rides(n):
			continue
		var b: Basis = (n as Node3D).global_transform.basis.orthonormalized()
		var o: Vector3 = inv * (n as Node3D).global_position
		var low := o.y - PropLib.origin_height(str(n.get_meta("prop_type", "")), b) * absf(inv.basis.y.y)
		var rr := Vector2(o.x, o.z).length()
		if rr < Carousel.DECK_R - 0.05 and rr > Carousel.COL_R and absf(low - Carousel.DECK_TOP) < 0.2:
			_riders[n.get_instance_id()] = [n, o, b]


# ---------------- riding on a path (Dec 25: the belt, the wheel's cabins)
# As on the deck: a rider's place is where the map put it, at own time 0, and where it is now follows from the ride's clock
# alone. A belt also has walls in its way: `way_ahead` finds how far a body of that very shape can go before it would be in
# one, and a rider never goes further, on any screen: it waits there (held_props), and the host is to tip it off.
# One that was knocked and comes to rest on the ride rides on from there (came_to_rest): a disguise does.

const FRESH_STEPS := 3
const REST_SLACK := 0.03      # m off the floor under it that still is standing on it
const LATE := 0.3             # s over which one that is a little behind is brought to where it should be (a first guess)
const LATE_MOST := 0.6        # m: further off than that, it is put there at once
const PUT_RIGHT := 0.5        # s of its own time a body on it may be put right by (carry_body)
var _new_for := 0             # physics steps till all of the map round it can be found
var _fresh := {}              # ids of riders found just now, whose walls are to be looked for once more
var _fresh_for := 0           # physics steps ago
var _easing := false


const REACH := 2.0            # m from its foot to its middle: more than any prop has (the tallest, an outhouse, is 2.73 m high)

func _seat_riders(group: Array) -> void:
	var left := []
	var inv := _frame.global_transform.affine_inverse()
	for n in group:
		if n is Node3D and not path.in_reach(inv * (n as Node3D).global_position, REACH) and not n.has_meta("rides_from"):
			continue
		var id: int = n.get_instance_id()
		if not (n is StaticBody3D) or not n.has_meta("prop_index") or _riders.has(id) or (_no_longer_rides(n) and not _waits(n)):
			continue
		if n.has_meta("rides_from"):
			if unknown():
				_looked_early = true
			elif not _rides_from(n, true):
				left.append(n)
			continue
		var seat := _seat(n, (n as Node3D).global_transform, 0.0, REST_SLACK)
		if not seat.is_empty():
			_take(n, seat)
		elif path.part_at(_frame.global_transform.affine_inverse() * (n as Node3D).global_position, 0.0) > -2:
			left.append(n)
	# (then what stands on those, and on that in turn; and the lowest of what the map has a hand's breadth over the floor)
	var more := true
	while more and not left.is_empty():
		more = false
		for n: Node3D in left.duplicate():
			var seat := {} if n.has_meta("rides_from") else _seat_on_goods(n, n.global_transform, 0.0, 0.2, true)
			if not seat.is_empty():
				_take(n, seat)
			if not seat.is_empty() or n.has_meta("rides_from") and _rides_from(n, true):
				left.erase(n)
				more = true
		if more:
			continue
		var low: Array = left.filter(func(n: Node3D) -> bool: return not n.has_meta("rides_from") and not _seat(n, n.global_transform, 0.0, 0.2).is_empty())
		low.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.y < b.global_position.y)
		if not low.is_empty():
			_take(low[0], _seat(low[0], (low[0] as Node3D).global_transform, 0.0, 0.2))
			left.erase(low[0])
			more = true


# (where the map has it)
func _take(n: Node3D, seat: Dictionary) -> void:
	_find_stop(n, seat)
	_riders[n.get_instance_id()] = [n, seat, []]
	_placed = -INF
	_fresh[n.get_instance_id()] = true
	_fresh_for = 0


# (a practice demon has it to itself: bot_demon.gd)
static func type_of(prop: Node) -> String:
	return str(prop.get_meta("prop_type")) if prop.has_meta("prop_type") else str(prop.get("prop_type"))


# Its seat, if it stands on this ride like `xf` at that own time ({}: it doesn't).
func _seat(prop: Node, xf: Transform3D, o: float, slack: float) -> Dictionary:
	return _seat_as(type_of(prop), xf, o, slack)


func _seat_as(type: String, xf: Transform3D, o: float, slack: float) -> Dictionary:
	var here: Transform3D = _frame.global_transform.affine_inverse() * xf.orthonormalized()
	var mid := Vector3.UP * (PropLib.height(type) * 0.5 if PropLib.TYPES.has(type) else 0.0)
	return path.seat(here, here.origin.y - PropLib.origin_height(type, xf.basis), o, mid, slack)


# ---- What stands on something that rides (Dec 26: a pot on a crate, books on a sack of flour) ----
# It goes with that, wherever on it it stands, as somebody does who stands there: _on_goods_now for them. Such a seat has `under`, the seat of
# what it stands on (`on`: whose), `rel`, how it stands on it, and `till`: the moment of the ride's own time at which a wall holds it up itself.
# (What it stands on may go through a hatch that it doesn't.) All of it worked out from the seats and the sizes of things, nothing from where
# they happen to be drawn: so every screen, and one who joins late, has it the same.

# Where the seat `k` is at the own time `o` (the ride's space).
func _place(k: Dictionary, o: float) -> Transform3D:
	if k.has("under"):
		return _place(k["under"], minf(o, k["till"])) * (k["rel"] as Transform3D)
	return path.place(k, o)


# At what own time does a wall hold it up, or what it stands on? (INF: none does)
func _stops_at(k: Dictionary) -> float:
	return minf(k["till"], _stops_at(k["under"])) if k.has("under") else float(k["from"]) + float(k.get("stop", INF)) / ConveyorBelt.SPEED


# For how long has a wall held it up, or what it stands on (s of the ride's time)? -1: none does.
func waited(k: Dictionary, o: float) -> float:
	var at := _stops_at(k)
	return o - at if o >= at else -1.0


# Does somebody whose foot is at `at` stand on the ride itself at that moment, not on goods on it, nor in the air over it?
func on_its_floor(at: Vector3, t: float) -> bool:
	return path.floor_at(_frame.global_transform.affine_inverse() * at, own(t), REST_SLACK) > -2


# Does a thing whose middle is at `mid` and whose lowest point is as high as `low` lie on a belt's rail?
func on_its_rail(mid: Vector3, low: float) -> bool:
	return path != null and path.has_method("rail_at") and path.rail_at(_frame.global_transform.affine_inverse() * Vector3(mid.x, low, mid.z))


func _deep(k: Dictionary) -> int:
	return 1 + _deep(k["under"]) if k.has("under") else 0


func _stands_on(k: Dictionary, id: int) -> bool:
	return k.has("under") and (k["on"] == id or _stands_on(k["under"], id))


# (what is under it may have a new seat by now)
func _know_under(k: Dictionary) -> void:
	if k.has("on") and _riders.has(k["on"]) and not _stands_on(_riders[k["on"]][1], k["on"]):
		k["under"] = _riders[k["on"]][1]


# (somebody who has become a prop goes by themselves: where it rode there is nothing now)
static func _is_there(prop: Variant) -> bool:
	return is_instance_valid(prop) and (prop.is_in_group("prop") or prop.visible)


# What rides right under `p` (the ride's space: somebody's foot, a thing's lowest point under its middle) at the own time `o`: [id, seat, how
# high its top is], [] for nothing. No higher over it than `slack`, no deeper in it than `deep` (what lies on a plate lies in its hollow).
# `first`: only what is where the map had it. `but`: not that one, nor what stands on it.
func _rides_under(p: Vector3, o: float, slack: float, deep := INF, first := false, but := 0) -> Array:
	var best := []
	for id: int in _riders:
		var r: Array = _riders[id]
		if id == but or not _is_there(r[0]) or first and r[0].has_meta("rides_from") or _stands_on(r[1], but):
			continue
		var type := type_of(r[0])
		if not PropLib.TYPES.has(type):
			continue
		var top := _top_under(type, _place(r[1], o), p, slack)
		if top <= p.y + deep and top > (best[2] if not best.is_empty() else -INF):
			best = [id, r[1], top]
	return best


# How high the top of a thing like that is, when it stands like `xf` right under `p` (-INF: it doesn't).
static func _top_under(type: String, xf: Transform3D, p: Vector3, slack: float) -> float:
	var size := PropLib.dims(type)
	var mid := xf * Vector3(0, size.y * 0.5, 0)
	if absf(p.x - mid.x) + absf(p.z - mid.z) > size.x + size.y + size.z:
		return -INF
	var top := mid.y + PropLib.half_tall(type, xf.basis)
	if p.y > top + slack:
		return -INF
	var q := xf.affine_inverse() * Vector3(p.x, minf(p.y, top) - 0.005, p.z)
	var across := absf(q.x) <= size.x * 0.5 and absf(q.z) <= size.z * 0.5
	if PropLib.TYPES[type]["shape"] != "box":
		across = Vector2(q.x, q.z).length() <= size.x * 0.5
	return top if across and q.y >= 0.0 and q.y <= size.y else -INF


# Its seat, if it stands like `xf` at that own time on something that rides ({}: it doesn't).
func _seat_on_goods(prop: Node, xf: Transform3D, o: float, slack: float, first := false) -> Dictionary:
	var type := type_of(prop)
	if not PropLib.TYPES.has(type):
		return {}
	var here: Transform3D = _frame.global_transform.affine_inverse() * xf.orthonormalized()
	var mid := here * Vector3(0, PropLib.height(type) * 0.5, 0)
	var low := here.origin.y - PropLib.origin_height(type, xf.basis)
	var under := _rides_under(Vector3(mid.x, low, mid.z), o, slack, INF, first, prop.get_instance_id())
	if not first:
		var looks := _looks_under(Vector3(mid.x, low, mid.z), o, INF, [prop])
		if not looks.is_empty() and (under.is_empty() or looks[2] > under[2]):
			return {"on": looks[0], "under": looks[1], "rel": _place(looks[1], o).affine_inverse() * here, "from": o, "till": INF}
	if under.is_empty():
		return {}
	if low > under[2] + REST_SLACK:
		here.origin.y -= low - under[2]   # (set down on it)
	return {"on": under[0], "under": under[1], "rel": _place(under[1], o).affine_inverse() * here, "from": o, "till": INF}


# ---- What lies on somebody who looks like a thing and rides (Dec 26: look_alikes.gd) ----
# It rides as on the real thing. What is under it then is the seat that very thing would have there, found as it comes to lie on it and good
# from then on, whatever they do next: when they go it comes down (left_in_the_air), as when the real one is taken away.
const LOOKS_SLACK := 0.06     # m: they are drawn that near to where the real one would be

# Who of them is right under `p`, as _rides_under says it: [id, seat, how high its top is]; [] for nobody. `but`: none of those.
func _looks_under(p: Vector3, o: float, deep: float, but: Array) -> Array:
	var best := []
	var inv := _frame.global_transform.affine_inverse()
	for e: Array in LookAlikes.all(get_tree()):
		if not is_instance_valid(e[0]) or e[0] in but or _riders.has(e[0].get_instance_id()) or (inv * (e[2] as Transform3D).origin).distance_to(p) > 4.0:
			continue
		var seat := _looks_seat(e, but)
		if seat.is_empty():
			continue
		var top := _top_under(e[1], _place(seat, o), p, LOOKS_SLACK)
		if top <= p.y + deep and top > (best[2] if not best.is_empty() else -INF):
			best = [e[0].get_instance_id(), seat, top, e[1]]
	if not best.is_empty():
		var box := box_of(best.pop_back())
		_find_stop_of(best[1], [box])
	return best


# Where the thing they look like would ride, if it lay where they are drawn (by the moment they were last taken along to). {}: it wouldn't.
func _looks_seat(e: Array, but := []) -> Dictionary:
	var at = e[0].get("path_t")
	var o := own(at if at is float and at > 0.0 else host_now())
	var xf := LookAlikes.stands(e)
	var seat := _seat_as(e[1], xf, o, LOOKS_SLACK)
	if not seat.is_empty():
		return seat
	var here: Transform3D = _frame.global_transform.affine_inverse() * xf
	var mid := here * Vector3(0, PropLib.height(e[1]) * 0.5, 0)
	var foot := Vector3(mid.x, here.origin.y - PropLib.origin_height(e[1], xf.basis), mid.z)
	var under := _rides_under(foot, o, LOOKS_SLACK, LOOKS_SLACK)
	if under.is_empty() and but.size() < 4:
		under = _looks_under(foot, o, LOOKS_SLACK, but + [e[0]])
	return {} if under.is_empty() else {"on": under[0], "under": under[1], "rel": _place(under[1], o).affine_inverse() * here, "from": o, "till": INF}


# Is one of them under its middle right now (host: rides it on), or on the way there, having just taken over what it stood on?
func _kept_up(prop: Node, k: Dictionary, o: float) -> bool:
	var type := type_of(prop)
	var here := _place(k, o)
	var mid := here * Vector3(0, PropLib.height(type) * 0.5, 0)
	var foot := Vector3(mid.x, here.origin.y - PropLib.origin_height(type, here.basis), mid.z)
	var inv := _frame.global_transform.affine_inverse()
	for e: Array in LookAlikes.all(get_tree()):
		if is_instance_valid(e[0]) and e[0] != prop and _top_under(e[1], inv * LookAlikes.stands(e), foot, LOOKS_SLACK * 2.0) > -INF:
			k.erase("lent")
			return true
	return host_now() < float(k.get("lent", -INF))


# Host: `user` takes this prop over, which rides: what stands on it stands on them from now on, and they are to be seen there within `till` s.
static func lent(tree: SceneTree, prop: Node, user: Node, till: float) -> void:
	for r in with_paths(tree):
		for o: Array in r._riders.values():
			if o[1].get("on", 0) == prop.get_instance_id():
				o[1]["on"] = user.get_instance_id()
				o[1]["lent"] = host_now() + till


# Its seat from where it came to rest: [how it stood, when].
func _rest_seat(prop: Node, from: Array) -> Dictionary:
	var o := own(from[1])
	var seat := _seat(prop, from[0], o, REST_SLACK)
	return seat if not seat.is_empty() else _seat_on_goods(prop, from[0], o, REST_SLACK)


# Whose foot is at `at` at that own time stands on goods, not on the ride itself? [id, seat, ...] or [].
func _on_goods_now(at: Vector3, o: float) -> Array:
	var p := _frame.global_transform.affine_inverse() * at
	return [] if _riders.is_empty() or path.floor_at(p, o, REST_SLACK) > -2 else _rides_under(p, o, REST_SLACK, REST_SLACK)


# What carries them at the moment `t`: those goods, or else what they were found to be on (player.gd _ride_at).
func goods_under(at: Vector3, t: float, on: Array) -> Array:
	var them := _on_goods_now(at, own(t))
	return on if them.is_empty() else [self, _part_of(them[1]), them[0], them[1]]


# How long a body in the ride's space may go on with the goods it stands on before a wall holds it up itself: the own time then, INF or
# past `till` when none does.
func _wall_for(here: Transform3D, o: float, shape: Shape3D, rel: Transform3D, till: float) -> float:
	if shape == null or not path.has_method("way_ahead") or till <= o:
		return INF
	var most := (till - o) * ConveyorBelt.SPEED
	var clear: float = path.way_ahead(get_world_3d().direct_space_state, _frame.global_transform, path.seat_here(here, o), shape, rel, most)
	return o + clear / ConveyorBelt.SPEED if clear < most else INF


# What carries whoever stands on the body `c`, if that is goods that ride (or a player who looks like them: nobody may feel the difference):
# [ride, part, id, seat], as player.gd has it. []: nothing does.
static func goods(tree: SceneTree, c: Object) -> Array:
	if not c is Node:
		return []
	for r in with_paths(tree):
		if r._riders.has(c.get_instance_id()) and not r._no_longer_rides(c):
			var seat: Dictionary = r._riders[c.get_instance_id()][1]
			return [r, r._part_of(seat), c.get_instance_id(), seat]
	return c.ridden_as_goods() if c.has_method("ridden_as_goods") else []


static func _part_of(k: Dictionary) -> int:
	return _part_of(k["under"]) if k.has("under") else int(k.get("i", -1))


# As carry_body, for a body that stands on goods (`on`: goods' answer): it goes wherever they go.
func carry_on_goods(on: Array, body: Transform3D, shape: Shape3D, rel: Transform3D, t0: float, t1: float, before := {}) -> Dictionary:
	var o0 := own(t0)
	var o1 := own(t1)
	if absf(float(before.get("from", INF)) - o0) < PUT_RIGHT and not before.get("held", false):
		o0 = before["from"]
	if o0 == o1 or not is_inside_tree():
		return {"to": body.origin, "turn": 0.0, "held": false, "seat": before}
	var frame := _frame.global_transform
	var here := frame.affine_inverse() * body
	var was := _place(on[3], o0)
	var stands := was.affine_inverse() * here
	if before.get("on", 0) == on[2] and (before["rel"] as Transform3D).origin.distance_to(stands.origin) < ConveyorBelt.STAYS:
		stands.origin = (before["rel"] as Transform3D).origin   # (it hasn't moved by itself: conveyor_belt.gd stay)
	var stop := _stops_at(on[3])
	var till := _wall_for(here, o0, shape, rel, minf(o1, stop))
	var held := till < o1
	var to := _place(on[3], minf(o1, till))
	return {"to": (frame * (to * stands)).origin, "turn": wrapf((to.basis * was.basis.inverse()).get_euler().y, -PI, PI), "held": held, "waits": held or stop < o1,
			"seat": {"on": on[2], "rel": stands, "from": o1, "held": held}}


# For the host: what stands on goods that are gone from under it (somebody has become them, they were shoved away, or went on through a hatch).
func left_in_the_air() -> Array:
	var out := []
	var o := own(host_now())
	for r: Array in _riders.values():
		var k: Dictionary = r[1]
		if not k.has("under") or not is_instance_valid(r[0]):
			continue
		var gone := not _riders.has(k["on"]) or not _is_there(_riders[k["on"]][0])
		if gone:
			gone = not _kept_up(r[0], k, o)
		elif o > k["till"]:
			var at := _place(k, o) * Vector3(0, PropLib.height(type_of(r[0])) * 0.5, 0)
			var low: Transform3D = _place(k["under"], o)
			gone = _top_under(type_of(_riders[k["on"]][0]), low, Vector3(at.x, low.origin.y + 1000.0, at.z), INF) == -INF
		if gone:
			out.append(r[0])
	return out


# The same for somebody who looks like a thing: are the goods they stood on (`on`: goods' answer) gone from under their middle by the moment `t`?
func gone_from_under(on: Array, at: Vector3, t: float) -> bool:
	var c := instance_from_id(on[2]) as Node
	var now := goods(get_tree(), c) if c != null and _is_there(c) else []
	if now.is_empty() or now[0] != self:
		return true
	var type := type_of(c)
	for own_look: String in ["form", "possessed_type"]:   # (somebody who looks like one as well)
		if c.get(own_look) is String and c.get(own_look) != "":
			type = c.get(own_look)
	return _top_under(type, _place(now[3], own(t)), _frame.global_transform.affine_inverse() * at, REST_SLACK) == -INF


# ...and what stands on that prop, or on something on it. (Or on somebody who looks like one.)
static func standing_on(tree: SceneTree, prop: Node) -> Array:
	for r in with_paths(tree):
		var them: Array = r._riders.values().filter(func(o: Array) -> bool: return is_instance_valid(o[0]) and r._stands_on(o[1], prop.get_instance_id()))
		if not them.is_empty():
			return them.map(func(o: Array) -> Node: return o[0])
	return []


# How far they get is worked out once more a few steps later: a wall that came into the world with them can't be found before.
func _find_stops() -> void:
	_fresh_for += 1
	if _fresh_for < FRESH_STEPS:
		return
	if path.has_method("forget_walls"):
		path.forget_walls()   # (looked for again: the map may have been going up round it)
	for id in _fresh:
		if _riders.has(id) and is_instance_valid(_riders[id][0]):
			_find_stop(_riders[id][0], _riders[id][1])
	_fresh.clear()
	_placed = -INF


# How far it gets from its seat before it is at a wall.
func _find_stop(prop: Node3D, seat: Dictionary) -> void:
	_find_stop_of(seat, prop.get_children().filter(func(cs: Node) -> bool: return cs is CollisionShape3D and cs.shape != null).map(func(cs: Node) -> Array: return [cs.shape, cs.transform]))


# (`solid`: [[a shape, where it is on it], ...])
func _find_stop_of(seat: Dictionary, solid: Array) -> void:
	if not path.has_method("way_ahead"):
		return
	if seat.has("under"):
		var here := _place(seat["under"], seat["from"]) * (seat["rel"] as Transform3D)
		seat["till"] = INF
		for s: Array in solid:
			seat["till"] = minf(seat["till"], _wall_for(here, seat["from"], s[0], s[1], seat["from"] + path.loop() / ConveyorBelt.SPEED))
		return
	seat["stop"] = INF
	for s: Array in solid:
		seat["stop"] = minf(seat["stop"], path.way_ahead(get_world_3d().direct_space_state, _frame.global_transform, seat, s[0], s[1]))


# It isn't quite where its seat is now (word of it took a moment): [since when, how far it is off, how it is turned], to be eased away.
func _late(prop: Node3D, seat: Dictionary) -> Array:
	var t := host_now()
	var is_at := _frame.global_transform.affine_inverse() * prop.global_transform.orthonormalized()
	var to := _place(seat, own(t))
	var off := is_at.origin - to.origin
	var askew := (is_at.basis * to.basis.orthonormalized().inverse()).get_rotation_quaternion()
	if off.length() > LATE_MOST or (off.length() < 0.0005 and askew.get_angle() < 0.001):
		return []
	return [t, off, askew]


func _place_riders() -> void:
	if _riders.is_empty() or not is_inside_tree():
		return
	var t := host_now()
	var o := own(t)
	var stands := o == _placed and not _easing
	_placed = o
	_easing = false
	var xf := _frame.global_transform
	for id in _riders.keys():
		var r: Array = _riders[id]
		if not is_instance_valid(r[0]) or _no_longer_rides(r[0]):
			if not is_instance_valid(r[0]):
				_scan_in = 0.0   # (a new round's props: at once, not within a second)
			elif not _waits(r[0]):
				r[0].remove_meta("rides_from")
			_riders.erase(id)
			continue
		if stands:
			continue
		_know_under(r[1])
		var to := _place(r[1], o)
		if not r[2].is_empty():
			var left := 1.0 - smoothstep(0.0, LATE, t - r[2][0])
			if left > 0.0:
				_easing = true
				to = Transform3D(Basis(Quaternion.IDENTITY.slerp(r[2][2], left)) * to.basis, to.origin + (r[2][1] as Vector3) * left)
			else:
				r[2] = []
		(r[0] as Node3D).global_transform = xf * to


# A prop has come to rest, standing like `xf`, at the moment `at` (host_now(), of the host: it says so to everybody). On a belt or in a
# cabin? Then it rides on from there, on every screen alike, however late that heard of it. True: it does; it isn't "moved_to" anywhere
# then, but has a meta "rides_from", and whoever joins is told of it by rides_now. Call it before anything else moves the prop: how far
# it is off is eased away. (Called again, for one that rides already, it goes by the later word.) False: it is to lie there, as ever,
# "moved_to" that place. A screen that doesn't know the ride's time yet says so too, and takes it along when it does (_waits). `sure`: the
# host says that it rides. Then the same goes for whatever this screen can't find a place for yet: somebody who joins hears of a pot on
# a crate before their belt knows even the crate (Dec 26: it hung in the air for them ever after).
static func came_to_rest(tree: SceneTree, prop: Node3D, xf: Transform3D, at: float, sure := false) -> bool:
	if not is_finite(at) or not xf.is_finite():
		return false
	var was = prop.get_meta("rides_from") if prop.has_meta("rides_from") else null
	prop.set_meta("rides_from", [xf, at])
	var later := false
	for r in with_paths(tree):
		if r.unknown():
			later = true
		elif r._rides_from(prop):
			return true
	if later or sure:
		return false   # (_seat_riders does it, when it is known)
	if was == null:
		prop.remove_meta("rides_from")
	else:
		prop.set_meta("rides_from", was)
	return false


# For somebody who joins: how one that rides stands at the moment t: [xf, t], what came_to_rest wants ([]: it doesn't ride). Not where
# and when it came to rest: a joiner knows only the last lever pulled (time_mark), and that may have been before.
static func rides_now(tree: SceneTree, prop: Node, t: float) -> Array:
	for r in with_paths(tree):
		if r._riders.has(prop.get_instance_id()):
			return [r._frame.global_transform * r._place(r._riders[prop.get_instance_id()][1], r.own(t)), t]
	return []


# ...and on how many other things it stands: a joiner has to hear of those first.
static func how_high(tree: SceneTree, prop: Node) -> int:
	for r in with_paths(tree):
		if r._riders.has(prop.get_instance_id()):
			return r._deep(r._riders[prop.get_instance_id()][1])
	return 0


# It is somebody's now, or what is left when they went: no belt has it any more.
static func let_go(tree: SceneTree, prop: Node) -> void:
	for r in with_paths(tree):
		r._riders.erase(prop.get_instance_id())
	prop.remove_meta("rides_from")


# It lies where it was told to, till this screen knows the time it rides by. (Pulled away by an orb since then: it doesn't wait.)
static func _waits(prop: Node) -> bool:
	if not prop.has_meta("rides_from") or not prop.has_meta("moved_to"):
		return false
	var k := prop.get_node_or_null("Knock")
	return (prop.get_meta("rides_from")[0] as Transform3D).origin.is_equal_approx(prop.get_meta("moved_to")) and (k == null or not k.is_physics_processing())


# `at_once`: it was only found now, by a later look (somebody joined, and it stood where it was told to till now): no gliding there, as what it
# stands on didn't either.
func _rides_from(prop: Node3D, at_once := false) -> bool:
	var seat := _rest_seat(prop, prop.get_meta("rides_from"))
	if seat.is_empty():
		return false
	for m in ["moved_to", "moved_basis"]:
		if prop.has_meta(m):
			prop.remove_meta(m)
	_find_stop(prop, seat)
	_fresh.erase(prop.get_instance_id())
	_riders[prop.get_instance_id()] = [prop, seat, _late(prop, seat) if not at_once else []]
	_placed = -INF
	return true


# Is that what carries its riders on a belt or in a cabin: the plates, a cabin's floor and sides? (Never in a rider's way.)
static func holds_up(c: Object) -> bool:
	return c is Node and (c as Node).has_meta("ride_carry")


# The props that wait at a wall they don't fit through: [[prop, for how many seconds of the ride's time]]. (Not those that stand on others:
# first what is under them goes on, or is shoved away, and they come down: left_in_the_air.)
func held_props() -> Array:
	var out := []
	if path != null and path.has_method("held"):
		for r: Array in _riders.values():
			var s := waited(r[1], own(host_now())) if not r[1].has("under") else -1.0
			if s >= 0.0 and is_instance_valid(r[0]):
				out.append([r[0], s])
	return out


# How far a body of this shape (where it is in the world) could be carried on from here before it would be in a wall (m
# along the belt's middle). INF: it meets none within `most` metres (all the way round, if that isn't said).
func way_ahead(shape: Shape3D, at: Transform3D, most := INF) -> float:
	if path == null or not path.has_method("way_ahead") or not is_inside_tree():
		return INF
	var here := _frame.global_transform.affine_inverse() * at
	return path.way_ahead(get_world_3d().direct_space_state, _frame.global_transform, path.seat_here(here), shape, Transform3D.IDENTITY, most)


# Somebody who looks like a thing goes with it from the moment t0 to t1 (`got`: carry_body's answer; `solid`: its `shape` and `rel`) and had been
# held up for `held` till then: for how long is it by t1? By the ride's own time, as for a real one (waited). Stopped, its time stands, and
# who waits at a wall goes on waiting there (Dec 26: they began anew, and stayed on the belt when the real ones were shoved off it).
func held_for(held: float, got: Dictionary, solid: Array, body: Transform3D, t0: float, t1: float) -> float:
	var by := own(t1) - own(t0)
	return held + by if got["held"] or by == 0.0 and held > 0.0 and at_wall(solid, body) else 0.0


# Is a wall right in front of a body that stands like that?
const AT_WALL := 0.03        # m

func at_wall(solid: Array, body: Transform3D) -> bool:
	return way_ahead(solid[0], body * (solid[1] as Transform3D), AT_WALL * 2.0) <= AT_WALL


# A body standing on it (`fig`: the part it stands on) is taken from the moment t0 to t1, clock(), as far as the walls let it, however
# long that was. `shape`, `rel`: its shape, and where that is on the body (a disguise: box_of; null: it goes through everything).
# Gives back {"to": where its origin is then, "turn": how far it is turned about the upright (radians), "held": a wall holds it up,
# "seat": for the next step}. Given its `before`, the last step's seat, a body that didn't move by itself goes on from exactly where
# the ride had it: so it stays beside the real props for as long as it likes. `mid`: what it is turned about, on the body.
func carry_body(body: Transform3D, shape: Shape3D, rel: Transform3D, fig: int, t0: float, t1: float, before := {}, mid := Vector3.ZERO) -> Dictionary:
	if path == null:
		return {"to": carry(body.origin, fig, t0, t1), "turn": turned(t0, t1), "held": false, "seat": {}}
	var o0 := own(t0)
	var o1 := own(t1)
	# (word of a lever comes a moment late, and the goods beside it are put where they should have been by then: so is a body, by
	# going on from the own time it was last taken to)
	if absf(float(before.get("from", INF)) - o0) < PUT_RIGHT and not before.get("held", false):
		o0 = before["from"]
	if o0 == o1 or not is_inside_tree():
		return {"to": body.origin, "turn": 0.0, "held": false, "seat": before}
	var frame := _frame.global_transform
	var k: Dictionary = path.seat_here(frame.affine_inverse() * body, o0, mid, fig)
	path.stay(k, before)
	var did: Array = path.step_on(k, o1, get_world_3d().direct_space_state, frame, shape, rel)
	k["held"] = did[0]
	return {"to": (frame * (path.place(k, o1) as Transform3D)).origin, "turn": did[1], "held": did[0], "seat": k}


# Somebody else, last heard of standing like `xf` at the moment t0 (host_now(), of the host): how they stand at t1, taken along as far as the
# walls let a body like that go (`shape`, `rel`: carry_body). {} when they stood on no belt and in no cabin then. The way round doesn't
# matter: word of them may be ahead of what this screen's clock says.
static func brought(tree: SceneTree, xf: Transform3D, shape: Shape3D, rel: Transform3D, t0: float, t1: float) -> Dictionary:
	for r in with_paths(tree):
		var on: int = r.part_at(xf.origin, t0)
		if on > -2:
			var goods_there: Array = r._on_goods_now(xf.origin, r.own(t0))
			if not goods_there.is_empty():
				return r.carry_on_goods([r, on, goods_there[0], goods_there[1]], xf, shape, rel, t0, t1)
			return r.carry_body(xf, shape, rel, on, t0, t1)
	return {}


# The same for somebody who is drawn picture after picture from one word of them: looked up once ([]: they stood on nothing), and put
# where they are at any moment after it (aboard_now) without another look at the walls. As the goods are.
const AHEAD := 3.0      # m: not heard of for longer than this takes, they stop there

static func aboard(tree: SceneTree, xf: Transform3D, shape: Shape3D, rel: Transform3D, t0: float) -> Array:
	for r in with_paths(tree):
		var on: int = r.part_at(xf.origin, t0)
		if on > -2:
			var frame: Transform3D = r._frame.global_transform
			var goods_there: Array = r._on_goods_now(xf.origin, r.own(t0))
			if not goods_there.is_empty():
				var o: float = r.own(t0)
				var here := frame.affine_inverse() * xf
				var till: float = o + AHEAD / ConveyorBelt.SPEED
				return [r, {"on": goods_there[0], "under": goods_there[1], "rel": r._place(goods_there[1], o).affine_inverse() * here, "from": o,
						"till": minf(r._wall_for(here, o, shape, rel, till), till)}, t0]
			var seat: Dictionary = r.path.seat_here(frame.affine_inverse() * xf, r.own(t0), Vector3.ZERO, on)
			if r.path.has_method("way_ahead"):
				var y: float = seat["y"]
				seat["y"] = r.path.top   # (a hair over it or under it, it is on it: conveyor_belt.gd step_on)
				seat["stop"] = minf(r.path.way_ahead(r.get_world_3d().direct_space_state, frame, seat, shape, rel, AHEAD), AHEAD)
				seat["y"] = y
			return [r, seat, t0]
	return []


static func aboard_now(on: Array, t: float) -> Transform3D:
	var from: float = on[0].own(on[2])
	on[1]["from"] = from   # (word of a lever may have come since)
	# (a clock a little behind the host's, of somebody who just joined: who waits at a wall by the host's word doesn't wait short of it, as
	# the real one beside them doesn't. Dec 26)
	var waits: bool = on[0]._stops_at(on[1]) - from < REST_SLACK / ConveyorBelt.SPEED
	return on[0]._frame.global_transform * on[0]._place(on[1], maxf(on[0].own(t), from) if waits else on[0].own(t))


# The same for a prop that is being knocked about (knock.gd) and slides over a belt or a cabin's floor: {} when it doesn't stand on
# one, nor on goods that ride. `xf`: where its origin is and how it is turned; `low`: its lowest point; `id`: its own; `but`: whose
# stand-in it is.
static func carry_loose(tree: SceneTree, type_name: String, xf: Transform3D, low: float, t0: float, t1: float, id := 0, but := []) -> Dictionary:
	var mid := Vector3.UP * PropLib.height(type_name) * 0.5
	var under := xf * mid
	for r in with_paths(tree):
		var p: Vector3 = r._frame.global_transform.affine_inverse() * Vector3(under.x, low, under.z)
		var b := box_of(type_name)
		var fig: int = r.path.floor_at(p, r.own(t0), REST_SLACK)
		if fig > -2:
			return r.carry_body(xf, b[0], b[1], fig, t0, t1, {}, mid)
		if r.path.part_at(p, r.own(t0)) < -1:
			continue
		var on: Array = r._rides_under(p, r.own(t0), REST_SLACK, REST_SLACK, false, id)
		if on.is_empty():
			on = r._looks_under(p, r.own(t0), LOOKS_SLACK, but)
		if not on.is_empty():
			return r.carry_on_goods([r, -1, on[0], on[1]], xf, b[0], b[1], t0, t1)
	return {}


# What a prop bumps into things with, and where that is from its foot: [shape, transform]. `pose`: how a disguise is turned and tipped
# on its body. The same as the real prop's (main._spawn_prop), not the slimmer one a disguise is while it is shoved.
static var _boxes := {}

static func box_of(type_name: String, pose := Basis()) -> Array:
	if not _boxes.has(type_name):
		_boxes[type_name] = PropLib.make_shape(type_name)
	return [_boxes[type_name], Transform3D(pose, Vector3.UP * PropLib.half_tall(type_name, pose))]


# Where the ride under it has taken something by the moment t1 that was at `p` at t0 (host_now()): `p` itself off every belt and wheel.
static func taken(tree: SceneTree, p: Vector3, t0: float, t1: float) -> Vector3:
	for r in with_paths(tree):
		var on: int = r.part_at(p, t0)
		if on > -2:
			return r.carry(p, on, t0, t1)
	return p


# The way off it sideways (world space, level): outward from a belt's loop; none from a cabin.
func outward(p: Vector3) -> Vector3:
	if path == null or not path.has_method("outward"):
		return Vector3.ZERO
	return _frame.global_transform.basis * (path.outward(_frame.global_transform.affine_inverse() * p) as Vector3)


# How far that way (or `inward`) the middle of what stands at `p` has to go till no belt and no rail is under it (m).
func to_edge(p: Vector3, inward := false) -> float:
	var d: float = path.along(_frame.global_transform.affine_inverse() * p).y
	return ConveyorBelt.EDGE + (d if inward else -d)


# How far what stands at `p` (part `fig`) is turned between two moments of its clock() (radians about the upright): a
# belt turns what is on it only in its bends, so it has to be asked where.
func turned_at(p: Vector3, fig: int, t0: float, t1: float) -> float:
	if path == null:
		return turned(t0, t1)
	return path.turn(_frame.global_transform.affine_inverse() * p, fig, own(t0), own(t1)) if is_inside_tree() else 0.0


# How far the deck turned between two moments of the wall clock (radians about the ride's upright): a disguised demon
# riding it turns by this much too (player.gd _ride_along).
func turned(t0: float, t1: float) -> float:
	if path != null:
		return 0.0   # (turned_at)
	return wrapf(_angle(t1) - _angle(t0), -PI, PI)


# The deck's surface: a body standing over the deck (not the drum) that has sunk below its top within a hand's breadth is
# put back on it. The deck turns by the clock and bodies are moved with it, so this should never need to act; it is the net
# under "never sink into it" (Sara, Dec 17: Theo fell into the carousel as a prop).
func lift_to_deck(p: Vector3) -> Vector3:
	if still or not carries or not is_inside_tree():
		return p
	if path != null:
		return _frame.global_transform * (path.lift(_frame.global_transform.affine_inverse() * p) as Vector3)
	var xf := global_transform
	var local := xf.affine_inverse() * p
	var rr := Vector2(local.x, local.z).length()
	if rr > Carousel.DECK_R or rr < Carousel.DRUM_HIT or local.y >= Carousel.DECK_TOP or local.y < Carousel.DECK_TOP - 0.45:
		return p
	local.y = Carousel.DECK_TOP
	return xf * local


func _pose(t: float) -> void:
	if path != null:
		var o := own(t)
		if o != _posed:
			_posed = o
			path.pose(o)
		return
	if _spin == null:
		return
	_spin.rotation.y = _angle(t)
	for f: Array in _figs:
		var fn: Node3D = f[0]
		fn.position.y = float(f[1]) + _rise(f, t)


func _angle(t: float) -> float:
	return TAU * fposmod(t, period) / period


func _rise(f: Array, t: float) -> float:
	return bob * sin(TAU * fposmod(t, bob_period) / bob_period + float(f[2]))


# Riding (Dec 15, the carousel): where a point standing on this ride (`fig` -1 the deck and all that turns with it, 0+
# that figure) is taken between two wall-clock moments: round the ride's upright by the angle it turned, and up or down
# by the figure's rise. Worked out from the same clock as the ride's pose, so it is the same on every screen; nothing is
# sent. In the ride's own space, so a turned or resized ride carries along its own (possibly oval) path.
func carry(p: Vector3, fig: int, t0: float, t1: float) -> Vector3:
	if still or not carries or not is_inside_tree():
		return p
	if path != null:
		return _frame.global_transform * (path.carry(_frame.global_transform.affine_inverse() * p, fig, own(t0), own(t1)) as Vector3)
	var xf := global_transform
	var turn := wrapf(_angle(t1) - _angle(t0), -PI, PI)
	var local := Basis(Vector3.UP, turn) * (xf.affine_inverse() * p)
	if fig >= 0 and fig < _figs.size():
		local.y += _rise(_figs[fig], t1) - _rise(_figs[fig], t0)
	return xf * local


# How fast a body standing at `at` is being taken along by a turning ride (m/s, flat, world space), Vector3.ZERO when
# it isn't over a turning deck. The animation rig takes this off the movement it sees (character_rig.gd): standing on
# the deck is standing still, and walking on it is walking, however fast the deck takes you round. Works the same for
# your own body and for everyone else's copy (it needs only where the body is, no physics and nothing sent). A body
# well above the deck (a jump over it) or outside its edge is not carried.
static func carried_velocity(tree: SceneTree, at: Vector3) -> Vector3:
	if tree == null or not tree.has_group("rides"):
		return Vector3.ZERO
	for r in tree.get_nodes_in_group("rides"):
		if not (r is Node3D) or not r.get("carries") or r.still or not (r as Node3D).is_inside_tree():
			continue
		if r.path != null:
			var tn := host_now()
			var on: int = r.part_at(at, tn)
			if on < -1:
				continue
			var go: Vector3 = (r.carry(at, on, tn, tn + 0.05) - at) / 0.05
			return Vector3(go.x, 0.0, go.z)
		var local: Vector3 = (r as Node3D).global_transform.affine_inverse() * at
		if Vector2(local.x, local.z).length() > Carousel.DECK_R or local.y < Carousel.DECK_TOP - 0.4 or local.y > Carousel.DECK_TOP + 2.6:
			continue
		var t := now()
		var v: Vector3 = (r.carry(at, -1, t, t + 0.05) - at) / 0.05
		return Vector3(v.x, 0.0, v.z)
	return Vector3.ZERO


# The host's speed check (net_game.c_state): how much faster than walking a player on a ride near `at` may seem to go
# (m/s). A belt and a wheel: their real speed there, 0 beside them.
static func carry_speed(tree: SceneTree, at: Vector3) -> float:
	return maxf(deck_speed(tree, at), path_speed(tree, at))


# ...of a belt and a wheel alone (a minion rides nothing else).
static func path_speed(tree: SceneTree, at: Vector3) -> float:
	var best := 0.0
	for r in with_paths(tree):
		best = maxf(best, r.path.speed_at(r._frame.global_transform.affine_inverse() * at, r.own(host_now())))
	return best


# ...of the two old rides alone: the ride's edge speed plus a figure's rise, times its size. 0 away from every turning ride. (Near one
# the host lets people go up and through things: its figures lift them. Never on a belt, which goes through the walls itself.)
static func deck_speed(tree: SceneTree, at: Vector3) -> float:
	var best := 0.0
	for r in tree.get_nodes_in_group("rides"):
		if not (r is Node3D) or not r.get("carries") or r.still or r.path != null:
			continue
		var xf: Transform3D = (r as Node3D).global_transform
		var k := maxf(xf.basis.get_scale().x, xf.basis.get_scale().z)
		var reach: float = size(str(r.get_meta("ride", ""))).x * 0.5 * k
		if Vector2(at.x - xf.origin.x, at.z - xf.origin.z).length() < reach + 1.5:
			best = maxf(best, TAU * reach / r.period + TAU * r.bob * xf.basis.get_scale().y / r.bob_period)
	return best


# How fast a ride near `at` may be lifting whoever is on it (m/s; 0: none does). Only a cabin of the wheel: a belt is level.
static func rise_speed(tree: SceneTree, at: Vector3) -> float:
	var best := 0.0
	for r in with_paths(tree):
		best = maxf(best, r.path.rise_at(r._frame.global_transform.affine_inverse() * at, r.own(host_now())))
	return best


# Could somebody of this shape be there (`at`: the shape's own place in the world)? Not in the wall a belt goes through: not beside its
# hatch, and not in it when they are too big. Everywhere else: yes, this looks nowhere but over the belts. `slack`: m, all round.
static func could_be_here(tree: SceneTree, shape: Shape3D, at: Transform3D, slack := 0.05) -> bool:
	for r in with_paths(tree):
		if r.path.has_method("fits") and not r.path.fits(r.get_world_3d().direct_space_state, r._frame.global_transform, r._frame.global_transform.affine_inverse() * at, shape, slack):
			return false
	return true


# What of a ride with a path carries a body at `p` at that moment: a cabin's number, -1 the belt, -2 nothing.
func part_at(p: Vector3, t: float) -> int:
	return path.part_at(_frame.global_transform.affine_inverse() * p, own(t)) if path != null else -2
