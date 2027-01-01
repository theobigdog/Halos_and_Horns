# The round's props made once before the round (Dec 21). Laying a round out makes every kind of prop on the map for the
# first time, in one frame: 88 kinds on Battleground, 1.8 s of standing still right as the loading screen went (and for
# a host, the connection with it). Every kind keeps its meshes, so a kind made once costs next to nothing after.
# Nothing in the game hangs on this: what is made here is thrown away, and a kind not made yet is made by the round
# as before. (tests/test_map_same.gd: the round's props come out the same.)
#   main._map_work            behind the loading screen or the quiet menus, on a worker: `make`
#   main._process             in the menus and the lobby, one kind now and then (guests' maps, changed maps): `tick`
# (No class_name: use it through `const PropsAhead = preload("res://scripts/props_ahead.gd")`.)
extends RefCounted

const PropLib = preload("res://scripts/prop_library.gd")
const Models = preload("res://scripts/models.gd")
static var Settle: GDScript:
	get:
		if Settle == null:
			Settle = load("res://scripts/prop_settle.gd")
		return Settle
const MapCache = preload("res://scripts/map_cache.gd")
const OffMain = preload("res://scripts/off_main.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")
const TICK_MS := 60          # a kind at most this often...
const REST := 4              # ...and four times as long as the last one took

static var _made := {}       # kind and settings -> true
static var _next := 0
static var _list := []       # what tick() still has to make
static var _list_for := []   # ...and the placed props it was worked out from


static func _key(kind: String) -> String:
	return "%s %s %s" % [kind, Models.smooth_on, Models.festive]


# The kinds not made yet that this map has (`placed`: main.PLACED_PROPS), and with `scatter` the ones a round may add.
static func left(placed: Array, scatter: bool) -> Array:
	var out := {}
	for p in placed:
		out[str(p[0])] = true
	if scatter:
		for k in PropLib.scatter_names():
			out[str(k)] = true
	return out.keys().filter(func(k): return not _made.has(_key(k)))


# Makes kinds off the front of `kinds` for about `ms`, one at least; their looks, not in the tree, for the caller to show or free. (`later`: finished_pieces.gd.)
static func make(kinds: Array, ms: int, later := false) -> Array:
	var out := []
	var until := Time.get_ticks_msec() + ms
	var _acts: GDScript = PropLib.PropAnims.Animator   # (what moves them at a press of E: read here, not at the first press)
	while not kinds.is_empty() and (out.is_empty() or Time.get_ticks_msec() < until):
		var k: String = MapCache.PieceCopies.next_kind(kinds)
		_made[_key(k)] = true
		if load("res://scripts/finished_pieces.gd").has_look(k):
			out.append(PropLib.make_visual(k, later))
			_rest(k)
		else:
			out.append(MapCache.piece({"type": "prop", "kind": k}, _one.bind(k)))   # (its meshes are kept on disk as a map piece's are: Dec 25)
	return out


static func _one(k: String) -> Node3D:
	var look := PropLib.make_visual(k)
	load("res://scripts/finished_pieces.gd").keep_look(k, PropLib.made_visual)
	_rest(k)
	return look


static func _rest(k: String) -> void:
	PropLib.make_shape(k)
	PropLib.height(k)
	Settle.kind(k)   # (what it comes to rest with: the round's first look at its props needs them all at once)


# One off the disk needs none of the scripts that build it, but what moves it asks for them: the first E on a chest stood still for 0.6 s while they were
# read (Dec 31). So a worker reads them once the map is there, for all that stand on it and all that a round may bring.
static func read_movers(placed: Array) -> void:
	var kinds := {}
	for p in placed:
		kinds[PropLib.base_type(str(p[0]))] = true
	for k in PropLib.scatter_names():
		kinds[PropLib.base_type(str(k))] = true
	var them := kinds.keys().filter(func(k): return PropLib.PropAnims.can_animate(k))
	BgTasks.add(func():
		var refined: GDScript = load("res://scripts/refined_models.gd")
		for k: String in them:
			refined.has(k), "what moves the props")


static func tick(placed: Array) -> void:
	var now := Time.get_ticks_msec()
	if now < _next or OffMain.at_work():   # (a worker making the title's disguise, or a map's last piece, uses the same scripts)
		return
	if not is_same(placed, _list_for):
		_list_for = placed
		_list = left(placed, true)
	if _list.is_empty():
		_next = now + 1000
		return
	for n: Node in make(_list, 1):
		n.free()
	_next = Time.get_ticks_msec() + maxi(TICK_MS, REST * (Time.get_ticks_msec() - now))
