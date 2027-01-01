# Powerables, the wiring (Ted, Dec 10: "It would be nice to have it work kinda like wireless redstone. I would place
# the trigger... as well as the prop/structure I want to be triggered to animate... Then, whenever the trigger is
# initiated, it will toggle the animation (including musical instruments please!) on and off... If you group more
# than one trigger with the animatable item(s), all the triggers toggle the animation(s) within the group").
#
# A LINK is a number in the map piece key "power" (1..9999): every piece with the same number is in it. Triggers are
# power_triggers.gd's kinds; everything else in a link is a target. Any trigger in a link switches every target in it.
# A trigger nobody linked still works (a link of its own, numbered from -1 down in map order).
# Creative: select a trigger and what it should switch, Ctrl + L ("Link power"; selections that already hold a
# link join it, two links in one selection merge); Ctrl + Shift + L takes the selected pieces out. The inspector says
# "Powered: link 3: 2 triggers, 4 things to switch" and thin lines join the selected piece's link while it is selected.
# This is NOT the Creative group (that stays as it was).
#
# A link's state is a count of presses (the same idea as PropAnims: parity is on/off, and a prop is pressed to
# its own starting state + the count). Like a 3-way light switch (Ted, Dec 14), only the trigger that was worked moves:
# the other triggers in its link stay as they stand, while every target in it switches. A lever or wheel therefore has
# a position of its own (power_triggers.gd `on`), which joiners are told too (states()). What a target does when its
# link flips:
#   prop with an E action (PropAnims): plays it (band instruments start / stop playing, candles light...)
#   a door wall (door_sets.gd Door nodes): the doors open / shut
#   placed light ("light"), and lamps inside a piece (holy_lights...): on / off
#   ride: turning / still; fountain: flowing / dry; disco ball: spinning / still; dance floor: lit / dark
#   effect: shown / hidden; alarm bell: rings (a few seconds) / falls silent
#   an opera house's curtain: shuts / opens (choir_works.gd); its organ: another chord, on or off
# A linked prop can't be possessed in a game (a possessed one would stop switching and give its demon away).
#
# Online the host decides, as for doors: c_power(trigger's place) -> host checks reach and rate -> s_power(link,
# count, trigger's place) to everyone; joiners get s_powers after s_round_start. The message says nothing about who.
# Practice: straight here. Every round starts with every link off.
#
# HOW EACH THING STARTS (Dec 24: "an option to toggle the starting state for each item they trigger"): every target has a
# start of its own (`starts`: what it can be, `start_now`: what it is), set in Creative's inspector: on the target itself, or
# for each of them on any trigger of the link. A prop's is its "state", a ride's "still", a fountain's "dry", a fire pit's
# "fire", as they always were. The rest (doors, effects, lamps, disco balls, dance floors) keep it in START, "on" or "off":
# open, shown, lit, turning. Without it a thing starts as the map places it and switches as it always has. With it, the link's
# count is still all that is sent: what a thing shows is its start, turned over by an odd count, so every screen works it out
# from the map (`_turn`), a round starts there (`round_start`) and a joiner ends up where the host is.
extends RefCounted

const Triggers = preload("res://scripts/power_triggers.gd")
const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Lamp = preload("res://scripts/lamp.gd")
const MapData = preload("res://scripts/map_data.gd")
const Keybinds = preload("res://scripts/keybinds.gd")
const Bodies = preload("res://scripts/bodies.gd")

const KEY := "power"
const START := "power_start"   # "on" / "off": how a target starts each round (absent: as the map places it)
const MAX_LINK := 9999
const RATE := 0.35            # s between two goes at one trigger (the host's check, and our own)
const PLATE_REARM := 0.25     # s off a plate before stepping on again counts again
const SKIP_KINDS := ["fuse", "rocket", "frost"]   # E actions a link never runs (they belong to a demon in the prop)
const COUNTED := ["tn_board", "tn_ticket", "tn_speaker"]   # buildings that are told how often their link was worked (_counted: Dec 26)
const DOOR_MODELS := ["dungeon/wall_door", "dungeon/wall_door_scaffold", "dungeon/wall_door_double", "dungeon/wall_cell_door", "yard/privacy_gate_push"]

static var links := {}        # link -> {"count": int, "triggers": [trigger nodes], "targets": [{"p", "nodes"} or {"p", "prop"}]}
static var hint := ""         # what X would do now, for main's HUD ("" = nothing in reach)
static var _marks := []       # [[piece, [its nodes]]] while a map is built
static var _open := {}
static var _build_root := 0
static var _main: WeakRef


# ---------------------------------------------------------------- what is what

static func is_trigger_piece(p: Dictionary) -> bool:
	return str(p.get("type", "")) == "building" and Triggers.KINDS.has(str(p.get("kind", "")))


static func link_of(p: Dictionary) -> int:
	var v = p.get(KEY)
	return int(v) if typeof(v) in [TYPE_INT, TYPE_FLOAT] else 0


# For MapData.clean: the link number to keep (0: none).
static func clean_link(v) -> int:
	if typeof(v) in [TYPE_INT, TYPE_FLOAT] and int(v) >= 1 and int(v) <= MAX_LINK:
		return int(v)
	return 0


# What a piece does when its link is switched ("" = nothing it could do).
static func what_switches(p: Dictionary) -> String:
	match str(p.get("type", "")):
		"prop":
			var k := PropAnims.kind(str(p.get("prop", "")))
			if k == "" or k in SKIP_KINDS:
				return ""
			return "plays / stops" if k == "band" else PropAnims.verb(str(p.get("prop", "")))
		"building":
			var kind := str(p.get("kind", ""))
			if Triggers.KINDS.has(kind):
				return ""
			if kind in HollowBuildings.RIDES:
				return "turns / stands still"
			if kind in HollowBuildings.FOUNTAINS:
				return "flows / runs dry"
			if kind in ["disco_ball", "disco_ball_stand"]:
				return "spins / stops"
			if kind == "dance_floor":
				return "lights up / goes dark"
			if HollowBuildings.is_of(kind, "Firepit"):
				return "burns / goes out"
			if HollowBuildings.is_of(kind, "HotTub"):
				return "bubbles and shines / goes quiet"
			if kind in HollowBuildings.HOLY_LIGHTS:
				return "on / off"
			if kind == "mu_bell":
				return "rings / falls silent"
			if kind == "nr_striker":
				return "sends the puck up"
			if kind in COUNTED:
				return "says something" if kind == "tn_speaker" else "goes up by one"
			if kind == "hw_press":
				return "one stroke, every time"
			if kind == "hw_mill":
				return "one stroke, the next pair of horns"
			if kind == "choir_curtain":
				return "shuts / opens"
			if kind == "choir_keys":
				return "plays a chord"
		"model":
			if str(p.get("model", "")) in DOOR_MODELS:
				return "opens / shuts"
		"light":
			return "on / off"
		"effect":
			return "shown / hidden"
	return ""


# For MapData.clean: a start to keep ("": none).
static func clean_start(v) -> String:
	return v if typeof(v) == TYPE_STRING and v in ["on", "off"] else ""


# What a linked piece can start a round as: [[in words, the piece's key, its value], ...], the first as it comes (that key left
# out). [] for one that has no two ways to be.
static func starts(p: Dictionary) -> Array:
	if is_trigger_piece(p) or what_switches(p) == "":
		return []
	match str(p.get("type", "")):
		"prop":
			var out := []
			for n in PropAnims.state_count(str(p["prop"])):
				out.append([PropAnims.state_name(str(p["prop"]), n), "state", n])
			return out if out.size() > 1 else []
		"model":
			return [["shut", START, ""], ["open", START, "on"]]
		"effect":
			return [["shown", START, ""], ["hidden", START, "off"]]
		"light":
			return _lamp_starts(p.get("always", false) != true)
		"building":
			var kind := str(p.get("kind", ""))
			if kind in HollowBuildings.RIDES:
				return [["turning", "still", false], ["standing still", "still", true]]
			if kind in HollowBuildings.FOUNTAINS:
				return [["flowing", "dry", false], ["dry", "dry", true]]
			if kind in ["disco_ball", "disco_ball_stand"]:
				return [["spinning", START, ""], ["still", START, "off"]]
			if kind == "dance_floor":
				return [["lit up", START, ""], ["dark", START, "off"]]
			if HollowBuildings.is_of(kind, "Firepit"):
				return range(HollowBuildings.Firepit.FIRES.size()).map(func(i: int) -> Array:
						return [str(HollowBuildings.Firepit.FIRE_NAMES[i]).to_lower(), "fire", HollowBuildings.Firepit.FIRES[i]])
			if HollowBuildings.is_of(kind, "HotTub"):   # (its lights have a row of their own)
				return [["jets running", "tub_jets", ""], ["jets off", "tub_jets", "off"]]
			if kind in ["mu_bell", "nr_striker", "hw_press", "hw_mill", "choir_keys"] or kind in COUNTED:   # (silent, always: it rings when it is switched on, for a few seconds; the bell game waits for its button; the press and the mill stand still; the organ sounds when it is played)
				return []
			if kind == "choir_curtain":
				return [["open", START, ""], ["shut", START, "off"]]
			return _lamp_starts("street_lamp" in kind or "path_light" in kind or kind.begins_with("lamp_post"))
	return []


static func _lamp_starts(from_dusk: bool) -> Array:
	return [["on from dusk", START, ""], ["on", START, "on"], ["off", START, "off"]] if from_dusk else [["on", START, ""], ["off", START, "off"]]


# Which of `starts` a piece has now.
static func start_now(p: Dictionary) -> int:
	var list := starts(p)
	for i in list.size():
		var v = p.get(list[i][1])
		if v != null and (int(v) == int(list[i][2]) if list[i][1] == "state" else v == list[i][2]):
			return i
	return 0


# ---------------------------------------------------------------- building the map (main.gd)

# Called for every piece as main._build_map makes it, BEFORE its nodes go in: the nodes world_root gains until the
# next piece are this piece's.
static func mark(root: Node, p: Dictionary) -> void:
	var n := root.get_child_count()
	if root.get_instance_id() != _build_root:
		_build_root = root.get_instance_id()
		_marks = []
		_open = {}
	_close(root, n)
	if is_trigger_piece(p) or _own_button(p) or (link_of(p) > 0 and str(p.get("type", "")) != "prop"):
		_open = {"p": p, "from": n}


# A piece with a trigger built into it (a hot tub's panel: Dec 25): it is on a link of its own even when nobody linked it.
static func _own_button(p: Dictionary) -> bool:
	return str(p.get("type", "")) == "building" and HollowBuildings.is_of(str(p.get("kind", "")), "HotTub")


static func _close(root: Node, n: int) -> void:
	if _open.is_empty():
		return
	var nodes := []
	for i in range(int(_open["from"]), mini(n, root.get_child_count())):
		nodes.append(root.get_child(i))
	_marks.append([_open["p"], nodes])
	_open = {}


# The map is built (main.load_map, after _build_map): make the links.
static func built(main: Node) -> void:
	_main = weakref(main)
	var root: Node = main.world_root
	if root != null and root.get_instance_id() == _build_root:
		_close(root, root.get_child_count())
	links = {}
	_joined = {}
	hint = ""
	var own := -1
	for m: Array in _marks:
		var p: Dictionary = m[0]
		var id := link_of(p)
		if is_trigger_piece(p):
			if id <= 0:
				id = own
				own -= 1
			for nd in m[1]:
				if nd is Triggers:
					nd.link = id
					_link(id)["triggers"].append(nd)
		elif id > 0 or _own_button(p):
			if id <= 0:
				id = own
				own -= 1
			for nd in m[1]:
				var bt = nd.get(&"button") if _own_button(p) else null   # (the tub's own: hot_tub_running.gd)
				if is_instance_valid(bt):
					bt.link = id
					_link(id)["triggers"].append(bt)
			var t := {"p": p, "nodes": m[1], "start": _own_start(p)}
			_link(id)["targets"].append(t)
			_begin(t)
	_marks = []
	# Placed props are made fresh each round (main.PLACED_PROPS, in order): find each linked one's place there.
	var taken := {}
	for p: Dictionary in main.map_data.get("pieces", []):
		if str(p.get("type", "")) != "prop" or link_of(p) <= 0:
			continue
		var pos := MapData.vec(p["pos"])
		for i in main.PLACED_PROPS.size():
			var pp: Array = main.PLACED_PROPS[i]
			if not taken.has(i) and (pp[1] as Vector3).is_equal_approx(pos) and str(pp[0]).begins_with(str(p["prop"])):
				taken[i] = true
				_link(link_of(p))["targets"].append({"p": p, "prop": i})
				break
	if main.get_node_or_null("PowerRunner") == null:
		var r := Runner.new()
		r.name = "PowerRunner"
		r.main = main
		main.add_child(r)


static func _link(id: int) -> Dictionary:
	if not links.has(id):
		links[id] = {"count": 0, "triggers": [], "targets": []}
	return links[id]


static func _own_start(p: Dictionary) -> String:
	return clean_start(p.get(START)) if starts(p).any(func(e: Array) -> bool: return e[1] == START) else ""


# A target with a start of its own put there, at once.
static func _begin(t: Dictionary) -> void:
	if str(t.get("start", "")) == "":
		return
	var on: bool = t["start"] == "on"
	_put(t, on, false, true)
	for nd in t["nodes"]:
		if is_instance_valid(nd):
			for d in _with_children(nd):
				if d.is_in_group("door"):
					d.set_open(on, true)


static func _m() -> Node:
	return _main.get_ref() if _main != null else null


# A round starts (main._reset_round_props, after the props are made, on every machine): every link off, everything as it
# starts.
static func round_start(main: Node) -> void:
	_main = weakref(main)
	_began = Time.get_ticks_msec() / 1000.0
	load("res://scripts/prop_library.gd").guard_small(main.props)   # (a palm's coconuts: too small to be)
	for id in links:
		var L: Dictionary = links[id]
		if int(L["count"]) % 2 == 1:
			for t: Dictionary in L["targets"]:
				if not t.has("prop") and t["start"] == "":
					_flip(t, false, true)
		for t: Dictionary in L["targets"]:
			if not t.has("prop") and str(t["p"].get("kind", "")) in COUNTED:
				_counted(t, 0, false)
		for mill in _mills(id):
			mill.reset()
		L["count"] = 0
		for t: Dictionary in L["targets"]:
			_begin(t)
		for tr in L["triggers"]:
			if is_instance_valid(tr):
				tr.set_thrown(false)
		for t: Dictionary in L["targets"]:
			if t.has("prop") and int(t["prop"]) < main.props.size() and is_instance_valid(main.props[t["prop"]]):
				main.props[t["prop"]].set_meta("no_possess", true)   # (see the header)


# ---------------------------------------------------------------- switching

static func all_triggers() -> Array:
	var out := []
	for id in links:
		for tr in links[id]["triggers"]:
			if is_instance_valid(tr):
				out.append(tr)
	return out


static func find(at: Vector3) -> Node3D:
	for tr in all_triggers():
		if tr.key().distance_to(at) < 0.05:
			return tr
	return null


# May a player standing at `feet` (the host's idea of where they are) work this trigger?
static func reach_ok(tr: Node3D, feet: Vector3) -> bool:
	var extra := 0.6 if tr.is_switch() else maxf(Triggers.size(tr.kind).x, Triggers.size(tr.kind).z) * 0.5 + 1.2
	return feet.distance_to(tr.reach_point()) <= Triggers.REACH + Triggers.HOST_SLACK + extra


# Our own player worked a trigger (X, or touching a plate).
static func fire(tr: Node3D) -> void:
	var main := _m()
	if main == null or not is_instance_valid(tr):
		return
	var t := Time.get_ticks_msec() / 1000.0
	if t - float(tr.get_meta("used_at", -100.0)) < RATE:
		return
	tr.set_meta("used_at", t)
	if main.net != null and main.in_online_round():
		main.net.on_local_power(tr.key())   # (the host decides: net_game._host_power)
	else:
		host_fire(tr)


# The host (or practice) says it happened: one more press of its link, here. Returns the link's new count.
# (`moment`: the host's clock then, Rides.host_now(): the rides stop and start by it, on every screen at the same place.)
static func host_fire(tr: Node3D, moment := -1.0) -> int:
	var L := _link(tr.link)
	var n := int(L["count"]) + 1
	_apply(tr.link, n, tr.key(), true, moment)
	return n


# s_power from the host.
static func remote_set(link: int, count: int, at: Vector3, moment := -1.0) -> void:
	_apply(link, clampi(count, 0, 1000000), at, true, moment)


# The belts and the big wheels on a link. They stop where they are and go on from there, so whether they run isn't all there is to know.
static func _on_paths(link: int) -> Array:
	var out := []
	for t: Dictionary in links[link]["targets"]:
		for nd in t.get("nodes", []):
			if is_instance_valid(nd) and nd.get("path") != null and nd.has_method("time_mark"):
				out.append(nd)
	return out


# Every link that isn't as the round started, for a joiner (s_powers): [link, count, [where each thrown lever or
# wheel in it stands], how its belts' time went (rides.gd time_mark; [] without any)] (two levers thrown leave the link off, so a link
# with count 0 can still be listed).
static func states() -> Array:
	var out := []
	for id in links:
		var thrown := []
		for tr in links[id]["triggers"]:
			if is_instance_valid(tr) and tr.on:
				thrown.append(tr.key())
		if int(links[id]["count"]) != 0 or not thrown.is_empty():
			var belts := _on_paths(id)
			out.append([id, links[id]["count"], thrown, belts[0].time_mark() if not belts.is_empty() else []])
			var mills := _mills(id)
			if not mills.is_empty():
				out[-1].append(mills[0].mark())
	return out


# The Horn Mills a link works (horn_mill.gd). Which horns they are at follows from the pulls they took, not from the link's count: one that
# comes while they are at work does nothing. So a joiner is told both.
static func _mills(id: int) -> Array:
	var out := []
	for t: Dictionary in links[id]["targets"]:
		if not t.has("prop") and str(t["p"].get("kind", "")) == "hw_mill":
			for nd in t["nodes"]:
				if is_instance_valid(nd) and nd.has_node("Works"):
					out.append(nd.get_node("Works"))
	return out


# A joiner's list: doors are left alone (s_doors already says where every door stands). Levers and wheels are put
# where the host's stand, without a sound. (An entry of two, [link, count], is the v0.13 form: no lever positions.)
static func apply_states(list: Array) -> void:
	for e in list:
		if not (e is Array and e.size() in [2, 3, 4, 5] and typeof(e[0]) in [TYPE_INT, TYPE_FLOAT] and typeof(e[1]) in [TYPE_INT, TYPE_FLOAT]):
			continue
		var link := int(e[0])
		_apply(link, clampi(int(e[1]), 0, 1000000), Vector3.INF, false)
		if e.size() > 3 and e[3] is Array and links.has(link):
			for r in _on_paths(link):   # (stopped and started again it runs as at the start, and yet stands elsewhere)
				r.set_time_mark(e[3])
		if e.size() > 4 and e[4] is Array and links.has(link):
			for mill in _mills(link):
				mill.set_mark(e[4])
		if e.size() < 3 or not e[2] is Array or not links.has(link):
			continue
		var thrown: Array = (e[2] as Array).slice(0, 256).filter(func(v): return v is Vector3 and v.is_finite())
		for tr in links[link]["triggers"]:
			if is_instance_valid(tr):
				tr.set_thrown(thrown.any(func(v: Vector3): return tr.key().distance_to(v) < 0.05))


static func _apply(link: int, count: int, at: Vector3, doors: bool, moment := -1.0) -> void:
	if not links.has(link):
		return
	var L: Dictionary = links[link]
	var c0 := int(L["count"])
	L["count"] = count
	var on := count % 2 == 1
	var main := _m()
	for t: Dictionary in L["targets"]:
		if t.has("prop"):
			if count != c0 and main != null:
				_press_prop(main, int(t["prop"]), count, not doors)
		elif str(t["p"].get("kind", "")) == "nr_striker":   # (every press is a throw of its own; a late joiner sees none of the old ones)
			if count != c0 and at != Vector3.INF:
				for nd in t["nodes"]:
					if is_instance_valid(nd):
						nd.get_node("Works").strike(count)
		elif str(t["p"].get("kind", "")) == "hw_mill":   # (as the bell game, but it says itself whether it is free: by the host's clock. Joiners: states())
			if count != c0 and at != Vector3.INF:
				for nd in t["nodes"]:
					if is_instance_valid(nd):
						nd.get_node("Works").press(moment)
		elif str(t["p"].get("kind", "")) in COUNTED:
			_counted(t, count, at != Vector3.INF)
		elif (count - c0) % 2 != 0:
			_turn(t, on, doors, moment, count if doors else -1)
	# Only the trigger that was worked moves (a 3-way switch): the others in the link stay as they stand.
	if at == Vector3.INF:
		return
	for tr in L["triggers"]:
		if is_instance_valid(tr) and tr.key().distance_to(at) < 0.05:
			tr.used()
			break


# (`before`: it was all before our time. Put how it stands, not played, as a disguise is (net_game.gd _tell_anims): the real ones all
# struck, rang and tipped as somebody came in late, and the one that stood still was the demon. Dec 27.)
static func _press_prop(main: Node, i: int, count: int, before := false) -> void:
	if i < 0 or i >= main.props.size():
		return
	var prop = main.props[i]
	if not is_instance_valid(prop) or not prop.is_in_group("prop"):
		return   # (gone: possessed before it was linked, or dissolving)
	var type_name := str(prop.get_meta("prop_type", ""))
	if PropAnims.kind(type_name) in SKIP_KINDS or not PropAnims.can_animate(type_name):
		return
	for c in prop.get_children():
		if c is Node3D and not c is CollisionShape3D:
			if before:
				PropAnims.set_state(c, type_name, _placed_state(type_name) + count)
			else:
				PropAnims.press(c, type_name, _placed_state(type_name) + count)
			return


# The number of a disguise's next press, `n` so far. (What takes TURNS, pool_props.gd, does what the real ones on a lever have just done, or
# the devil ducky that joins in with them would be the only one to laugh the other way. Dec 29. A linked one itself can't be possessed.)
# (A wooden cutout, cutout_props.gd, chooses for itself as long as nobody works that lever again.)
static var _joined := {}   # kind -> [the link, how often it had been worked] as our disguise last joined in
static func next_press(type_name: String, n: int) -> int:
	var kind := PropAnims.kind(type_name)
	var chooses: int = PropAnims.ShopKit.turns(kind)
	var turns: int = maxi(PropAnims.PoolProps.TURNS.get(kind, 1), chooses)
	var main := _m()
	if turns > 1 and main != null:
		for link in links:
			var L: Dictionary = links[link]
			for t: Dictionary in L["targets"]:
				var i := int(t.get("prop", -1))
				if int(L["count"]) > 0 and i >= 0 and i < main.props.size() and is_instance_valid(main.props[i]) \
						and PropAnims.kind(str(main.props[i].get_meta("prop_type", ""))) == kind:
					if chooses > 1 and _joined.get(kind) == [link, int(L["count"])]:
						continue
					_joined[kind] = [link, int(L["count"])]
					return n + 1 + posmod(int(L["count"]) - n - 1, turns)
	return PropAnims.ShopKit.another(kind, n)


# A placed prop's starting state, from its type name ("<type>[@scale]#n...").
static func _placed_state(type_name: String) -> int:
	if not "#" in type_name:
		return 0
	var s := type_name.get_slice("#", 1)
	var digits := ""
	for ch in s:
		if ch >= "0" and ch <= "9":
			digits += ch
		else:
			break
	return int(digits) if digits != "" else 0


# What minds how often its link was worked, not only whether it is on (office_pieces.gd WORKS: Dec 26).
static func _counted(t: Dictionary, count: int, loud: bool) -> void:
	for nd in t["nodes"]:
		if is_instance_valid(nd) and nd.has_node("Counter"):
			nd.get_node("Counter").set_count(count, loud)


# One target piece, its link's count now odd (`over`) or even. (`count`: that count, if somebody has just worked a trigger. -1: a round
# starts or somebody joins, and what takes its time or makes a sound is there at once and silent: choir_works.gd)
static func _turn(t: Dictionary, over: bool, doors: bool, moment := -1.0, count := -1) -> void:
	if t["start"] == "":
		_flip(t, over, doors, moment, count)
	else:
		_put(t, (t["start"] == "on") != over, doors, false, count)


# A target with a start of its own: on or off, whatever the time of day. Its doors go the other way from where they stand
# (somebody may have worked them by hand), as any linked door does. `at_once`: a lamp is on without warming up.
static func _put(t: Dictionary, on: bool, doors: bool, at_once := false, count := -1) -> void:
	var p: Dictionary = t["p"]
	var kind := str(p.get("kind", ""))
	for nd in t["nodes"]:
		if not is_instance_valid(nd):
			continue
		if p["type"] == "effect":
			nd.visible = on
			continue
		if kind in ["disco_ball", "disco_ball_stand"]:
			_disco(nd, on)
		elif kind == "dance_floor":
			_dance(nd, on)
		elif kind == "choir_curtain" and nd.has_node("Works"):   # (on: open)
			nd.get_node("Works").switched(not on, count)
		for c in _with_children(nd):
			if doors and c.is_in_group("door"):
				c.set_open(not c.open)
			elif c.get_script() == Lamp and c.light != null:
				c.sensor = false
				c._on = -1.0 if at_once else 0.0
				c._last_e = -1.0
				c.set_process(on)
				if not on:
					c.light.visible = false


# One target piece's nodes, switched `on` (true: the other way from how the map placed it).
static func _flip(t: Dictionary, on: bool, doors: bool, moment := -1.0, count := -1) -> void:
	var p: Dictionary = t["p"]
	var kind := str(p.get("kind", ""))
	for nd in t["nodes"]:
		if not is_instance_valid(nd):
			continue
		if p["type"] == "effect":
			nd.visible = not on
			continue
		if p["type"] == "building":
			if kind in HollowBuildings.RIDES:
				HollowBuildings.Rides.set_still(nd, (p.get("still", false) == true) != on, moment)
			elif kind in HollowBuildings.FOUNTAINS:
				HollowBuildings.Playground.set_flowing(nd, (p.get("dry", false) == true) == on)
			elif kind in ["disco_ball", "disco_ball_stand"]:
				_disco(nd, not on)
			elif kind == "dance_floor":
				_dance(nd, not on)
			elif HollowBuildings.is_of(kind, "Firepit") or HollowBuildings.is_of(kind, "HotTub"):
				nd.set(&"flipped", on)   # (firepit_burning.gd, hot_tub_running.gd: the scripts that build them needn't be read for this)
			elif kind == "mu_bell":
				nd.get_node("Alarm").set_on(on)
			elif kind == "hw_press":
				if count >= 0:   # (somebody worked it just now: no stroke as a round starts, none for a joiner who is told how the links stand)
					nd.get_node("Works").stroke()
			elif kind in ["choir_curtain", "choir_keys"]:
				nd.get_node("Works").switched(on, count)
		if doors:
			for d in _with_children(nd):
				if d.is_in_group("door"):
					d.set_open(not d.open)
		for l in _with_children(nd):
			if l.get_script() == Lamp:
				_lamp(l, on)


static func _with_children(nd: Node) -> Array:
	return [nd] + nd.find_children("*", "", true, false)


# A lamp switched: whatever it shows now goes the other way (on in daylight too); switched back, it is its own again.
static func _lamp(l: Node, on: bool) -> void:
	if l.light == null:
		return
	if on:
		l.set_meta("power_sensor", l.sensor)
		if l.light.visible and l.light.light_energy > 0.01:
			l.set_process(false)
			l.light.visible = false
		else:
			l.sensor = false
			l._on = 0.0   # (warms up, as a lamp coming on at dusk does)
			l._last_e = -1.0
			l.set_process(true)
	else:
		l.sensor = l.get_meta("power_sensor", l.sensor)
		l._on = 0.0
		l._last_e = -1.0
		l.set_process(true)


static func _disco(nd: Node, turning: bool) -> void:
	nd.set_process(turning)
	for l in nd.find_children("Spots", "OmniLight3D", true, false):
		l.visible = turning


static var _dark_floor: StandardMaterial3D


static func _dance(nd: Node, lit: bool) -> void:
	var panels := nd.get_node_or_null("Panels") as MeshInstance3D
	if panels != null:
		if not panels.has_meta("power_mat"):
			panels.set_meta("power_mat", panels.material_override)
		if _dark_floor == null:
			_dark_floor = StandardMaterial3D.new()
			_dark_floor.albedo_color = Color(0.06, 0.06, 0.08)
			_dark_floor.roughness = 0.2
			_dark_floor.metallic = 0.2
		panels.material_override = panels.get_meta("power_mat") if lit else _dark_floor
	var glow := nd.get_node_or_null("FloorGlow") as Light3D
	if glow != null:
		glow.visible = lit


# ---------------------------------------------------------------- our own player: X and plates

# The switch X would work: the one the crosshair is on (in reach), else the nearest in reach in front of us.
static func pick(player: Node) -> Node3D:
	if links.is_empty() or player == null or player.camera == null:
		return null
	var h: float = PropLib.height(player.possessed_type) if player.possessed_type != "" else Bodies.height_for(player.role)
	var chest: Vector3 = player.global_position + Vector3.UP * h * 0.6
	var hit: Dictionary = player._aim_ray(player.spring.spring_length + Triggers.REACH + 0.6)
	if not hit.is_empty() and hit["collider"].is_in_group("power_switch"):
		var tr = hit["collider"].get_parent().get_parent()   # (Body -> Mount -> the trigger)
		if tr is Triggers and chest.distance_to(tr.reach_point()) <= Triggers.REACH:
			return tr
	var cam: Camera3D = player.camera
	var fwd := -cam.global_transform.basis.z
	var best: Node3D = null
	var best_d := INF
	for tr in all_triggers():
		if not tr.is_switch():
			continue
		var rp: Vector3 = tr.reach_point()
		var d := chest.distance_to(rp)
		if d > Triggers.REACH or d >= best_d:
			continue
		if fwd.dot((rp - cam.global_position).normalized()) < 0.8:
			continue
		# nothing solid between us and it
		var q := PhysicsRayQueryParameters3D.create(chest, rp, 1, [player.get_rid()])
		var r: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(q)
		if not r.is_empty() and not tr.is_ancestor_of(r["collider"]):
			continue
		best = tr
		best_d = d
	return best


# (main.State: 1 HIDING, 2 HUNTING)
static func _playing(main: Node) -> bool:
	return main != null and main.mode != "menu" and int(main.state) in [1, 2] \
			and main.player != null and main.player.input_enabled and not main.player.frozen \
			and not (main.editor != null and main.editor.active())


# A plate felt something (power_triggers.gd): our own player stepping onto it sets it off, and so does a prop that is knocked
# onto it.
# Fair play (Dec 24). It used to be our own player alone. A demon who looked like a crate, shoved onto a plate, opened the door
# it worked; a real crate shoved onto it only held it down. So: whatever is moved onto a plate sets it off, once: a real prop
# or a practice bot by the host's say (who has them on time), somebody disguised by their own game (`net._host_power` waits
# the moment the others see them late). A decoy sets it off too, by the host's say, whoever sent it out (Dec 27: it held a plate down
# and its link stayed as it was). And taking over a prop that lies on one doesn't: nothing has moved there.
static func plate_touched(plate: Node3D, body: Node, entered: bool) -> void:
	var main := _m()
	if main == null:
		return
	var t := Time.get_ticks_msec() / 1000.0
	var step: Array = plate._steps.get_or_add(body.get_instance_id(), [-100.0, -100.0])
	if not entered:
		step[0] = t
		return
	if not links.has(plate.link):
		return
	var ours: bool = body == main.player
	if ours:
		if not _playing(main) or t - _form_at < TAKEN_OVER:
			return
	elif not _in_play(main) or not main.is_authority() or not (_is_decoy(main, body) or _being_moved(main, body)):
		return
	if t - step[0] < PLATE_REARM and t - step[1] < 2.0:
		return   # (a wobble at its edge, not a new step)
	step[1] = t
	if ours:
		fire(plate)
	elif t - float(plate.get_meta("used_at", -100.0)) >= RATE:
		plate.set_meta("used_at", t)
		if main.net != null and main.in_online_round():
			main.net.prop_on_plate(plate, is_same(body, main.player.minion))
		else:
			host_fire(plate)


const TAKEN_OVER := 0.4       # s after our disguise changes in which a plate doesn't count us as stepping onto it (first guess)
const SETTLING := 8.0         # s into a round in which a prop that falls into place by itself sets nothing off (main: looks at 0.25, 2 and 5 s)
static var _form := ""
static var _form_at := -100.0
static var _began := -100.0


static func _in_play(main: Node) -> bool:
	return main.mode != "menu" and int(main.state) in [1, 2] and not (main.editor != null and main.editor.active())


# Our own, or a guest's as the host sees it.
static func _is_decoy(main: Node, body: Node) -> bool:
	return is_same(body, main.player.minion) or main.net != null and body.get("eid") != null and main.net._minion_owner(int(body.get("eid"))) != 0


# A real prop, or a practice bot disguised as one, that something has set going (not one the map has standing there, or that
# falls into place as the round starts).
static func _being_moved(main: Node, body: Node) -> bool:
	var k := body.get_node_or_null("Knock")
	if k != null and not k.resting:
		return k._path.is_empty() or Time.get_ticks_msec() / 1000.0 - _began > SETTLING
	for v in main._vortices.values():
		if is_instance_valid(v) and v._pulls.any(func(p: Array) -> bool: return is_same(p[0], body)):
			return true
	return false


class Runner extends Node:
	var main: Node
	var _left := 0.0

	func _physics_process(_delta: float) -> void:
		var mod = load("res://scripts/power_links.gd")
		if main.player != null and main.player.possessed_type != mod._form:
			mod._form = main.player.possessed_type
			mod._form_at = Time.get_ticks_msec() / 1000.0

	func _process(delta: float) -> void:
		_left -= delta
		if _left > 0.0:
			return
		_left = 0.2
		var mod = load("res://scripts/power_links.gd")
		if mod.links.is_empty() or not mod._playing(main) or not main.player.controls_ok():
			mod.hint = ""
			return
		var tr = mod.pick(main.player)
		mod.hint = "" if tr == null else "%s: %s" % [mod.Keybinds.key_name("power"), tr.verb()]

	func _unhandled_input(event: InputEvent) -> void:
		if not event.is_action_pressed("power"):
			return
		var mod = load("res://scripts/power_links.gd")
		if mod.links.is_empty() or not mod._playing(main) or not main.player.controls_ok():
			return
		var tr = mod.pick(main.player)
		if tr != null:
			mod.fire(tr)
			get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- Creative (editor.gd)

static func next_link(map: Dictionary) -> int:
	var top := 0
	for q: Dictionary in map.get("pieces", []):
		top = maxi(top, link_of(q))
	return mini(top + 1, MAX_LINK)


# Ctrl + L: the selected pieces become (or join) one link.
static func link_selected(ed) -> void:
	if ed.selected < 0 or not ed._may_edit():
		ed._say("Select a trigger and what it should switch first (Ctrl + click adds pieces), then Ctrl + L.", 4.0)
		return
	var sel: Array = [ed.selected] + ed.members
	var ids := {}
	var trig := 0
	for k: int in sel:
		var p: Dictionary = ed.piece(k)
		if link_of(p) > 0:
			ids[link_of(p)] = true
		if is_trigger_piece(p):
			trig += 1
	if trig == 0:
		for q: Dictionary in ed.map["pieces"]:
			if ids.has(link_of(q)) and is_trigger_piece(q):
				trig += 1
	if trig == 0:
		ed._say("A link needs a trigger in it: select a lever, button, plate, pull or wheel with what it should switch.", 4.5)
		return
	if sel.size() < 2 and ids.is_empty():
		ed._say("Select the trigger AND what it should switch (Ctrl + click adds pieces), then Ctrl + L.", 4.0)
		return
	var id: int = next_link(ed.map)
	if not ids.is_empty():
		var keys := ids.keys()
		keys.sort()
		id = keys[0]
	ed._begin_change()
	for k in ed.map["pieces"].size():
		var q: Dictionary = ed.piece(k)
		if ids.has(link_of(q)) and link_of(q) != id:
			q[KEY] = id   # (two links in one selection become one)
			ed.map["pieces"][k] = ed._cleaned_piece(q)
	var dud := 0
	for k: int in sel:
		var q: Dictionary = ed.piece(k)
		q[KEY] = id
		if not is_trigger_piece(q) and what_switches(q) == "":
			dud += 1
		ed.map["pieces"][k] = ed._cleaned_piece(q)
	ed._after_change()
	ed._sync_inspector()
	var c := counts(ed.map, id)
	ed._say("Link %d: %d trigger%s, %d thing%s to switch. Any trigger switches them all (Ctrl + Shift + L unlinks).%s" % [id, c.x,
			"" if c.x == 1 else "s", c.y, "" if c.y == 1 else "s", "" if dud == 0 else "\n%d of them have nothing that can be switched." % dud], 5.0)


static func unlink_selected(ed) -> void:
	if ed.selected < 0 or not ed._may_edit():
		return
	ed._begin_change()
	var n := 0
	for k: int in [ed.selected] + ed.members:
		var q: Dictionary = ed.piece(k)
		if q.has(KEY):
			q.erase(KEY)
			var as_it_comes := not q.erase(START)
			ed.map["pieces"][k] = ed._cleaned_piece(q)
			if not as_it_comes:
				ed._refresh_piece(k)
			n += 1
	ed._after_change()
	ed._sync_inspector()
	ed._say("Took %d piece%s out of their link." % [n, "" if n == 1 else "s"] if n > 0 else "Those aren't linked.", 3.0)


# (triggers, targets) in a link.
static func counts(map: Dictionary, id: int) -> Vector2i:
	var c := Vector2i.ZERO
	for q: Dictionary in map.get("pieces", []):
		if link_of(q) == id:
			if is_trigger_piece(q):
				c.x += 1
			else:
				c.y += 1
	return c


# After a copy (editor: copy_selected / the clipboard): a link copied whole (two or more of its pieces) becomes a link
# of its own, as a copied group does; one piece copied alone (another lever for the same door) stays in its link.
static func after_copy(map: Dictionary, added: Array) -> void:
	var by := {}
	for k: int in added:
		if k < 0 or k >= map["pieces"].size():
			continue
		var id := link_of(map["pieces"][k])
		if id > 0:
			if not by.has(id):
				by[id] = []
			by[id].append(k)
	var nxt := next_link(map)
	for id in by:
		if by[id].size() < 2:
			continue
		for k: int in by[id]:
			map["pieces"][k][KEY] = nxt
		nxt = mini(nxt + 1, MAX_LINK)


# Shortcut-bar entries while something is selected.
static func editor_keys(ed) -> Array:
	var any_trig := false
	var any_link := false
	for k: int in [ed.selected] + ed.members:
		if k < 0 or k >= ed.map["pieces"].size():
			continue
		any_trig = any_trig or is_trigger_piece(ed.piece(k))
		any_link = any_link or link_of(ed.piece(k)) > 0
	var out := []
	if any_trig or any_link:
		out.append(["Ctrl-L", "link power"])
	if any_link:
		out.append(["Ctrl-Shift-L", "unlink"])
	return out


# The inspector's line, and the lines between linked pieces (editor._sync_inspector).
static func editor_sync(ed) -> void:
	var box: VBoxContainer = ed._inspector
	if box == null:
		return
	var lab := box.get_node_or_null("PowerInfo") as Label
	if lab == null:
		lab = Label.new()
		lab.name = "PowerInfo"
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.custom_minimum_size.x = 200
		lab.add_theme_color_override("font_color", Color(1.0, 0.82, 0.45))
		box.add_child(lab)
	var text := ""
	if ed.selected >= 0 and ed.selected < ed.map["pieces"].size():
		var p: Dictionary = ed.piece(ed.selected)
		var id := link_of(p)
		if id > 0:
			var c := counts(ed.map, id)
			text = "Powered: link %d: %d trigger%s, %d thing%s to switch" % [id, c.x, "" if c.x == 1 else "s", c.y, "" if c.y == 1 else "s"]
			if not is_trigger_piece(p) and what_switches(p) != "":
				text += "\nThis one: " + what_switches(p)
			elif not is_trigger_piece(p):
				text += "\n(this one has nothing that can be switched)"
		elif is_trigger_piece(p):
			text = "Trigger, not linked: select it with what it should switch (Ctrl + click), then Ctrl + L."
			if Triggers.mode_of(str(p["kind"])) == "plate":
				text += "\nWorks by touch, along its face (stand on it, bump it, or hit it with your head)."
			else:
				text += "\nIn a game: X when you are close and looking at it."
	lab.text = text
	lab.visible = text != ""
	_sync_starts(ed, box)
	var lines = ed.root.get_node_or_null("PowerLines") if ed.root != null else null
	if lines == null and ed.root != null:
		lines = Lines.new()
		lines.name = "PowerLines"
		lines.ed = weakref(ed)
		ed.root.add_child(lines)
	if lines != null:
		lines.redraw()


# The things whose start can be set from here: all that the selected trigger's link switches, or the selected thing itself
# (but a prop's own "Starts" row says it already).
static func _startable(ed) -> Array:
	if ed.selected < 0 or ed.selected >= ed.map["pieces"].size():
		return []
	var p: Dictionary = ed.piece(ed.selected)
	var id := link_of(p)
	if id <= 0:
		return []
	if not is_trigger_piece(p):
		return [ed.selected] if p["type"] != "prop" and not starts(p).is_empty() else []
	return range(ed.map["pieces"].size()).filter(func(k: int) -> bool: return link_of(ed.piece(k)) == id and not starts(ed.piece(k)).is_empty())


# A row for each: what it is (pointing at it marks it on the map, a click selects it), and a button with how it starts.
static func _sync_starts(ed, box: VBoxContainer) -> void:
	var col := box.get_node_or_null("PowerStarts") as VBoxContainer
	if col == null:
		col = VBoxContainer.new()
		col.name = "PowerStarts"
		box.add_child(col)
	var which := _startable(ed)
	var names := {}
	var rows := []
	for k: int in which:
		var nm: String = ed.piece_name(ed.piece(k))
		var short := nm.get_slice(" (", 0)   # (the panel is narrow: "Wall with door (opens: E)")
		names[short] = int(names.get(short, 0)) + 1
		rows.append([k, short if names[short] == 1 else "%s %d" % [short, names[short]], nm])
	var sig := str([ed.selected, rows])
	if col.get_meta("sig", "") != sig:
		col.set_meta("sig", sig)
		ed.pointed = -1
		for c in col.get_children():
			c.name = "Old"
			c.queue_free()   # (one of its buttons may be the one just pressed)
		if not rows.is_empty():
			_make_starts(ed, col, rows)
	for r: Array in rows:
		var p: Dictionary = ed.piece(r[0])
		(col.get_node("Scroll/List").find_child("Start%d" % r[0], true, false) as Button).text = _capital(str(starts(p)[start_now(p)][0]))
	col.visible = not which.is_empty()


static func _capital(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


static func _make_starts(ed, col: VBoxContainer, rows: Array) -> void:
	var from_trigger: bool = is_trigger_piece(ed.piece(ed.selected))
	var head := Label.new()
	head.name = "Head"
	head.text = "How each one starts a round (click to change):" if from_trigger else "How it starts a round (click to change):"
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size.x = 200
	col.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = mini(rows.size(), 8) * 35.0
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "List"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for r: Array in rows:
		var k: int = r[0]
		var row := HBoxContainer.new()
		list.add_child(row)
		if from_trigger:
			var nm := Button.new()
			nm.name = "Name%d" % k
			nm.text = r[1]
			nm.flat = true
			nm.clip_text = true
			nm.alignment = HORIZONTAL_ALIGNMENT_LEFT
			nm.focus_mode = Control.FOCUS_NONE
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nm.tooltip_text = "%s: a blue box shows which one it is. Click to select it" % r[2]
			nm.mouse_entered.connect(func() -> void: ed.pointed = k)
			nm.mouse_exited.connect(func() -> void: if ed.pointed == k: ed.pointed = -1)
			nm.pressed.connect(func() -> void: ed.select(k))
			row.add_child(nm)
		var b := Button.new()
		b.name = "Start%d" % k
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.x = 110
		b.set_meta("piece", k)
		b.tooltip_text = "How it is when a round begins. The trigger then switches it to the other way, and back"
		b.pressed.connect(func() -> void: next_start(ed, [k]))
		row.add_child(b)
	if rows.size() > 1:
		var all := Button.new()
		all.name = "All"
		all.text = "Change them all"
		all.focus_mode = Control.FOCUS_NONE
		all.pressed.connect(func() -> void: next_start(ed, rows.map(func(r: Array) -> int: return r[0])))
		col.add_child(all)


# These pieces each start the next way there is (one undo step).
static func next_start(ed, which: Array) -> void:
	if not ed._may_edit():
		return
	var mine := which.filter(func(k: int) -> bool: return k < ed.map["pieces"].size() and not starts(ed.piece(k)).is_empty() and ed._claimed_by_other(ed.piece_id(k)) == 0)
	if mine.is_empty():
		ed._say("Somebody else is working on that one.", 3.0)
		return
	ed._begin_change()
	var said := ""
	for k: int in mine:
		var p: Dictionary = ed.piece(k)
		var list := starts(p)
		var e: Array = list[(start_now(p) + 1) % list.size()]
		p[e[1]] = e[2]
		ed.map["pieces"][k] = ed._cleaned_piece(p)
		ed._refresh_piece(k)
		said = "%s starts each round %s." % [ed.piece_name(p), e[0]]
	ed._after_change()
	ed._sync_inspector()
	ed._say(said if mine.size() == 1 else "%d things changed how they start a round." % mine.size(), 3.0)


# Creative shows a linked piece as it starts (editor._make_node; `n` holds what was made from the piece). A hidden effect keeps
# its star and its name, to be found by.
static func show_start(n: Node3D, p: Dictionary) -> void:
	if link_of(p) <= 0 or _own_start(p) == "":
		return
	if p["type"] != "effect":
		_begin({"p": p, "nodes": n.get_children(), "start": _own_start(p)})
		return
	for c in n.find_children("*", "", true, false):
		if c.name in ["Sprites", "Glow"]:
			c.visible = false
		elif c.name == "NightOnly":
			c.set_process(false)   # (it would show them again)
		elif c.name == "Tag":
			c.text += " (starts hidden)"


class Lines extends MeshInstance3D:
	var ed: WeakRef
	var _left := 0.0
	var _im := ImmediateMesh.new()

	func _ready() -> void:
		mesh = _im
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.no_depth_test = true
		m.render_priority = 10
		material_override = m
		top_level = true
		global_transform = Transform3D.IDENTITY

	func _process(delta: float) -> void:
		_left -= delta
		if _left <= 0.0:
			_left = 0.15   # (follows a piece being dragged)
			redraw()

	func redraw() -> void:
		_im.clear_surfaces()
		var e = ed.get_ref() if ed != null else null
		if e == null or e.selected < 0 or e.selected >= e.map["pieces"].size():
			return
		var mod = load("res://scripts/power_links.gd")
		var shown := {}
		for k: int in [e.selected] + e.members:
			if k >= 0 and k < e.map["pieces"].size() and mod.link_of(e.piece(k)) > 0:
				shown[mod.link_of(e.piece(k))] = true
		if shown.is_empty():
			return
		var trig := []
		var targ := []
		for k in e.map["pieces"].size():
			var q: Dictionary = e.piece(k)
			if not shown.has(mod.link_of(q)) or k >= e.nodes.size() or not is_instance_valid(e.nodes[k]):
				continue
			var at: Vector3 = (e.nodes[k] as Node3D).global_position + Vector3.UP * 0.15
			if mod.is_trigger_piece(q):
				trig.append([mod.link_of(q), at])
			else:
				targ.append([mod.link_of(q), at])
		if trig.is_empty() or (targ.is_empty() and trig.size() < 2):
			return
		_im.surface_begin(Mesh.PRIMITIVE_LINES)
		for a: Array in trig:
			for b: Array in targ + trig:
				if a[0] == b[0] and a[1] != b[1]:
					_im.surface_set_color(Color(1.0, 0.75, 0.25) if b in targ else Color(1.0, 0.95, 0.6))
					_im.surface_add_vertex(a[1])
					_im.surface_set_color(Color(1.0, 0.45, 0.1) if b in targ else Color(1.0, 0.95, 0.6))
					_im.surface_add_vertex(b[1])
		_im.surface_end()
