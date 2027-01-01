# Into a map this PC has never drawn as soon as its pieces stand (Dec 31).
#
# The graphics driver takes half a minute to make its own code of a new map's shaders, on a weak PC minutes, and nothing is drawn without its own: the loading screen waited
# for all of it. Now what this PC never drew is covered first: the RenderingServer is told to draw it in one plain shader, in about its own color, as bright as it glows and
# seen through as far as it is (a table, TABLE). The nodes keep what they have: the game compares and copies that. Nobody is told anything.
# Then, while one plays, the driver is asked for one look after the other, the biggest to the eye first, so many at a time that the game goes on. When all of a look is there,
# everything that has it gets its own back in one and the same frame: a prop, a decoy, and whoever is disguised as one.
#
#   begin(main)     somebody waits for a map with much in it that is new to this PC: from here on nobody asks the driver for anything but the plain shader
#   cover(main)     its pieces stand, and no view has drawn any of them yet
#   at_once(main)   the same with no loading screen: whoever comes in the middle of a round
#   other_settings(main)   ...and whoever picks another graphics setting: the engine drops all it has then, and what this PC never drew with that one stood still for 12 to 23 s
#   busy            some of it is still plain. What comes into the world meanwhile (props, effects) is met before it is first drawn
#   again(root)     somebody gives its nodes other materials meanwhile (E on a prop), which goes over the cover: it is met anew before every picture from here on
#   stop()          everything gets its own back now, there or not
#
# Bodies are never plain: those that are there already are waited for behind the loading screen, and one that is built later keeps its stand-in till it is all there (`body_there`).
# Nor is what hides somebody without being solid (`_hides`). On a PC that never drew an effect either, those of a round are asked for between the map's own looks (fx_warmup.gd).
#
# A PC that has drawn it all before never gets here. (ON false: every new map is waited for, as before.)
extends RefCounted

const FirstDraw = preload("res://scripts/first_draw.gd")
const ShaderAhead = preload("res://scripts/shader_ahead.gd")
const LooksAhead = preload("res://scripts/looks_ahead.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")
const CacheGuard = preload("res://scripts/cache_guard.gd")

const ON := true
const TABLE := "res://assets/shaders/plain.colors"   # (tools/plain_colors.gd)
const FEW := 20                # (first guesses, all of these) so many new looks at least, else they are waited for
const LEAST := 0.3             # of the engine's threads the driver may have while one plays: so many always...
const MOST := 0.45             # ...and up to so many as long as the game runs well (a good part of what is left makes the quicker versions of what is there)
const GOOD_FPS := 45.0
const HAND_OVER := 6           # looks a frame that get their own back
const IN_SIGHT := 3.0          # what is ahead of the eye counts so much more than what is behind it
const LOOK_AGAIN_MS := 500     # which is the biggest to the eye now?
const ASK_US := 4000           # of a frame, for asking
const LATE_MS := 4000          # what comes into the world so long after one got in is somebody or something just done: those come first
const NEVER_MS := 30000        # nothing is given back on a guess before that
const LONG_MS := 10000         # one shader alone. Of what pictures ask for some are never seen to end: once nothing more has come for so long, the rest is there...
const QUIET_MS := 2500         # ...and sooner if that picture took long: it has waited for them
const BODIES_MS := 2500        # so long the loading screen waits for bodies that are being built
const EFFECT := 0.15           # an effect of a round comes in its turn as something would that fills so much of the eye: a house 30 m away, more or less
const PROBE_MS := 250          # what hasn't been seen to end for so long: is it still at it?
const LATELY := 6000           # tasks of the engine's pool: whoever is still at it as a map is covered is among the last so many
const SAVES := "rendering/rendering_device/pipeline_cache/save_chunk_size_mb"

enum {NODES, PLACES, STATE, STAND_IN, PICTURE, HIDDEN_PARTS, TEXTS, BITS, FIRST, NAMES}   # what is known of a look
enum {WAITS, ASKED, TRIED, THERE}
const BODY := 2                # (FIRST: 1 for other things that come before the rest)

static var on := ON and OS.get_environment("HH_PLAIN_FIRST") != "0"   # (to time it without)
static var begun := false         # somebody waits behind the loading screen
static var waits := 0             # how often somebody has
static var busy := false
static var began := 0             # when the first picture could be drawn (msec)
static var report := {}           # for whoever times it
static var keys := {}             # for the one who makes the table: name -> [mesh, surface, material, node, SOLID...]
static var want_keys := false

static var _main: Node
static var _looks := {}           # its name (first_draw.gd) -> [as above]
static var _of := {}              # a covered node's id -> its look's name
static var _new: Array = []       # came into the world since the last picture
static var _titles := {}          # covered ones in the title's set, a world of its own: the engine asks for all that is in any world. They come last, and that set isn't drawn meanwhile
static var _restless := {}        # `again`: their ids -> [them, till when]
static var _outside := {}         # bodies' parts whose look is there, but they aren't in the world yet: out there the engine would take them for something without bones, and ask for all of it once more
static var _mats := {}            # first_draw.gd `_look`: the materials looked at so far
static var _texts := {}           # material -> the text of its shader, while it waits for that
static var _sorts := {}           # a text -> SOLID, CUT...
static var _uniforms := {}        # a text -> its values' names
static var _kinds := {}           # what tells one of the same mesh and materials -> [its look's name, its paints, what first_draw.gd calls it]
static var _where := {}           # a look's name -> the first thing that had it
static var _fading: Array = []    # things whose fading in the distance is switched off...
static var _fade_names := {}      # ...and what first_draw.gd calls their looks
static var _tried: Array = []     # looks that seem to be there, in the order they came
static var _asked: Array = []     # looks the driver is at
static var _order: Array = []     # those that wait, the next one last
static var _order_at := 0
static var _left := 0
static var _saves := 0.0          # (the setting as it was)
static var _set := ""             # the graphics settings all this is for


# ---------------- behind the loading screen ----------------

# (With another smoothing of edges than the engine makes ready for, every look would hold up the picture as it is given back: the map is waited for then.)
static func may(main: Node) -> bool:
	return on and DisplayServer.get_name() != "headless" and main.LooksAhead._as_begun()


static func begin(main: Node) -> void:
	if begun or not may(main):
		return
	begun = true
	waits += 1
	_main = main
	if not busy:
		report = {}
	FirstDraw.watch()
	FirstDraw.plain = true
	_hold(main)
	_ask_plain()


# The loading screen goes.
static func go_on(main: Node) -> void:
	if begun:
		begun = false
		FirstDraw.plain = busy
		_hold(main)


# While somebody waits no view draws anything of the world till it is covered: with the first picture, of whatever, the engine asks for the pipelines of everything there is.
static func _hold(main: Node) -> void:
	var title = main.title_screen
	var in_menu: bool = title != null and title.showing()
	main.get_viewport().disable_3d = begun or in_menu
	if title != null:
		title._vp.disable_3d = begun or busy and not in_menu
	for view in [main.FxWarmup._view, FirstDraw._eye]:
		if is_instance_valid(view):
			view.disable_3d = begun
	for view: SubViewport in main.get_tree().get_nodes_in_group(RESTS):
		view.disable_3d = begun


# The small views with a world of their own draw nothing meanwhile either (the lobby's two figures, whoever takes the outfits' pictures or has a body drawn for the first time): a friend who joined
# waited 12 s for a map that takes 3 alone (Dec 31). They come and go with the lobby's page.
const RESTS := &"rests meanwhile"
static func rests(view: SubViewport) -> void:
	view.add_to_group(RESTS)
	view.tree_entered.connect(func(): view.disable_3d = begun)


# Somebody joins a game. Our own map is under the lobby till the host's comes: a PC that never drew it would ask the graphics driver for all of it, and the host's would have to wait behind that.
# So nothing is drawn till then (main._till_their_map).
static func joining(main: Node) -> void:
	if not busy and not main._map_drawn and not LooksAhead.is_ready(main.map_path) and (FirstDraw.bare or ShaderAhead.new_here() >= FEW):
		begin(main)


# True: it is on its way. False: there is next to nothing new here.
static func cover(main: Node) -> bool:
	var tree := main.get_tree()
	var t0 := Time.get_ticks_msec()
	_start(main)
	_new.clear()
	# (first_draw.gd gives one up after some seconds. The first map's ground was asked for as the game started, and can take ten)
	var till := _own_mark()
	var at_it := []
	var round := BgTasks.add(BgTasks.who_since.bind(maxi(till - LATELY, 1), till, at_it), "who is at it", true)
	var all := []
	for c in main.get_children():
		if c != main._map_screen:
			for g in FirstDraw.parts(c):
				if c == main.title_screen or not (_hides(g) if c == main.world_root else _of_a_body(g)):
					all.append(g)
				else:
					_ask_for_body(g)
	_texts = ShaderAhead.wait_for()
	var t := t0
	for g in all:
		if is_instance_valid(g):
			_meet(g)
		if Time.get_ticks_msec() - t > 24:
			await tree.process_frame
			t = Time.get_ticks_msec()
	for n in main._ahead.duplicate():   # (the round's props, all of them in one frame soon)
		for g: GeometryInstance3D in FirstDraw.parts(n) if is_instance_valid(n) else []:
			_known(g)
		if Time.get_ticks_msec() - t > 24:
			await tree.process_frame
			t = Time.get_ticks_msec()
	while main.Bodies.BodyBuilder.busy() > 0 and Time.get_ticks_msec() - t0 < BODIES_MS and not BgTasks.stopping:
		await tree.process_frame
	for rig in main.Bodies.BodyBuilder.unworn():   # (somebody's in a moment)
		body_there(rig)
	while not WorkerThreadPool.is_task_completed(round):
		await tree.process_frame
	var ids := {}
	for id: int in at_it:
		if not _open.has(id) and not BgTasks.ours(id) and not _others.any(func(lot): return lot[IDS].has(id)):
			ids[id] = true
	if not ids.is_empty():
		_others.append([ids, ids.size(), Time.get_ticks_msec(), -1, LONG_MS, false])
	report["covered"] = Time.get_ticks_msec() - t0
	if _left < FEW and not _effects_to_come() or not is_instance_valid(main):
		_end()
		go_on(main)   # (the old way: with care, as it is drawn)
		return false
	main._free_ahead()   # (they are in no world, and the engine would ask for what they need all the same)
	# (what the plain shader itself needs, and all the engine finds out about as it draws a world: shadows, the sky. First with nothing in sight.)
	var view := SubViewport.new()
	view.size = Vector2i(256, 144)
	view.msaa_3d = main.get_viewport().msaa_3d
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = main.MAP_HALF * 2.4
	cam.far = 400.0
	cam.position = Vector3(0, 60, 0)
	cam.rotation.x = -PI / 2
	cam.cull_mask = 0
	view.add_child(cam)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	main.add_child(view)
	cam.current = true
	for i in 3:
		await tree.process_frame
	_ask_plain()
	while _first.any(func(id): return _open.has(id)) and Time.get_ticks_msec() - t0 < 15000 and not BgTasks.stopping:
		await tree.process_frame
	report["plain there"] = Time.get_ticks_msec() - t0
	cam.cull_mask = 0xfffff
	for i in 3:
		await tree.process_frame
	view.queue_free()
	began = Time.get_ticks_msec()
	report["behind the screen"] = began - t0
	report["looks"] = _left
	report["nodes"] = _of.size()
	report["paints"] = _plains.size()
	return true


# A guest's map came in one go, with a round under way (main._host_map_now): the next picture shows it.
static func at_once(main: Node) -> void:
	if busy or begun or not may(main):
		return
	FirstDraw.watch()
	if not FirstDraw.bare and ShaderAhead.new_here() < FEW:
		return
	_start(main)
	began = Time.get_ticks_msec()
	_ask_plain()
	for c in main.get_children():
		_new.append_array(FirstDraw.parts(c))


# Every frame. A round on a map this PC has drawn, but the PC is new (or was, a minute ago): what comes with the round may be too, a prop or somebody's body, and its first picture stood still for
# it, 1.7 s. So it begins as on a new map, and if nothing is new that is over with the next frame. And as long as the menu isn't through with the effects (fx_warmup.gd) they come in their turn
# here: each lot of them was asked for at once and then shown, 1.3 s at a time.
static var _in_round := false
static var _ready_to := false      # (the plain shader itself takes the driver a second, and here nobody waits for it: asked for while one is still in the menu)

static func round_on(main: Node, on: bool) -> void:
	if on and not busy and (not _in_round or FirstDraw.bare and main.FxWarmup.busy):
		at_once(main)
	elif not on and not _ready_to and FirstDraw.paced and may(main):
		_ready_to = true
		_ask_plain()
	_in_round = on


# Another graphics setting (main._pick_graphics, perf.gd _step_down), with a world standing there: before the next picture.
static func other_settings(main: Node) -> void:
	if begun or not may(main) or busy and FirstDraw._set_up(null) == _set:
		return
	stop()
	FirstDraw.watch()
	FirstDraw.settings_now()   # (else `new_here` still goes by the old ones)
	at_once(main)


static func _start(main: Node) -> void:
	_main = main
	_set = FirstDraw._set_up(null)
	FirstDraw.watch()
	FirstDraw.plain = true
	_read_table()
	_no_saves()
	for lot: Array in FirstDraw._lots:
		var ids := {}
		for id in range(lot[0], lot[1]):
			if not lot[6].has(id) and not _open.has(id) and not BgTasks.ours(id):
				ids[id] = true
		_others.append([ids, lot[2] - lot[3], Time.get_ticks_msec(), 0, LONG_MS, false])
	_asked_before = _surfaces_asked()
	_no_shader_since = Time.get_ticks_msec()
	began = 0
	if busy:   # (another map before all of the last one was there: what is gone is gone)
		for k: String in _looks.keys():
			var its: Array = _looks[k]
			if its[STATE] != THERE and not its[NODES].any(func(g): return is_instance_valid(g)):
				_forget(k, its)
		return
	busy = true
	_where.clear()
	report.erase("all there")
	var tree := main.get_tree()
	tree.node_added.connect(_came)
	RenderingServer.frame_pre_draw.connect(_before_picture)
	RenderingServer.frame_post_draw.connect(_after_picture)
	tree.process_frame.connect(_tick)


# (each time so much is new the engine writes down all it has, up to a second with nothing drawn: when nobody plays. `rest`)
static func _no_saves() -> void:
	if _saves == 0.0 and CacheGuard._save_till == 0 and not BgTasks.stopping:
		_saves = float(ProjectSettings.get_setting(SAVES, 32.0))
		ProjectSettings.set_setting(SAVES, 1000000.0)


# Still something plain?
static func at_it() -> bool:
	return begun or busy and _left > 0


# A new PC has none of what is thrown and what burns either (fx_warmup.gd makes it ready, in the menu): in this round that is met as it comes.
static func _effects_to_come() -> bool:
	return FirstDraw.bare and _main.FxWarmup.busy and _main.state != _main.State.LOBBY


static var _had_new := false       # something was new to this PC since then

# Nobody is playing, or all of it is there (`_end`: whoever closes the game in this very round has it at the next start): what the driver has made is saved.
static func rest() -> void:
	if _saves > 0.0 and not BgTasks.stopping:
		ProjectSettings.set_setting(SAVES, _saves)
		_saves = 0.0
		if _had_new or not _looks.is_empty():   # (writing it all down is a picture that takes 0.2 s)
			CacheGuard.save_soon()
		_had_new = false


static func _came(n: Node) -> void:
	if n is GeometryInstance3D:
		_new.append(n)


# Just before a picture is drawn: what came since the last one is met.
static func _before_picture() -> void:
	_drawing_since = Time.get_ticks_msec()
	if _new.is_empty() and _restless.is_empty() or not is_instance_valid(_main):
		return
	var t := Time.get_ticks_usec()
	for id: int in _restless.keys():
		var r = _restless[id][0]
		if not is_instance_valid(r) or _drawing_since > int(_restless[id][1]):
			_restless.erase(id)
		elif r.is_inside_tree() and not r.has_meta(GHOST) and not r.get_parent().has_meta(GHOST):   # (drawn in something else altogether: player.gd)
			for g in FirstDraw.parts(r):
				_meet_again(g)
	var these := _new
	_new = []
	var root := _main.get_viewport()
	if not _naked_ones.is_empty():
		_texts = ShaderAhead.wait_for()
	for g in these:
		if is_instance_valid(g) and g.is_inside_tree():
			if g.get_viewport() == root or _in_title(g) or _is_effect(g):
				_meet(g)
			elif _outside.erase(g.get_instance_id()):   # (a body in a view of its own: the Wardrobe's, a picture of an outfit)
				_take_off(g)
	_drawing_since = Time.get_ticks_msec()
	t = Time.get_ticks_usec() - t
	if t > 20000:
		report["met"] = report.get("met", []) + ["%d in %d ms" % [these.size(), t / 1000]]


# ---------------- bodies ----------------

# One that was just built and is in no world yet (body_builder.gd): is all that it is drawn with there? What stands in for it goes on doing so till then.
static func body_there(rig: Node) -> bool:
	if not busy:
		return true
	if not rig.has_meta("met"):
		rig.set_meta("met", true)
		for g in FirstDraw.parts(rig):
			_meet(g)
	return not is_plain(rig)


# One that is there already as somebody waits behind the loading screen: he waits for this too.
static func _ask_for_body(g: GeometryInstance3D) -> void:
	var bits := _bits_of(g)
	for b: String in bits:
		if not _bits.has(b):
			_ask(b, bits[b])
		for id: int in _bits[b]:
			if _open.has(id):
				_first.append(id)
	report["bodies' parts"] = report.get("bodies' parts", 0) + 1


# ---------------- plain ----------------

# Somebody is about to give parts of it other materials, or another mesh, or puts back its own: E on a prop (prop_animator.gd), the end of one's own invisibility (player.gd). The node
# passes that on to the engine, in the place of the cover, and there it stood in its real look beside plain ones just like it: whoever pressed E there and back was found by it (Dec 31).
# (`ms`: for so long, by then whatever moves about it has come to rest. One that is in no world yet is met as it comes.)
const GHOST := &"ghost"
static func again(root: Node, ms := 20000) -> void:
	if busy and root != null and root.is_inside_tree():
		var id := root.get_instance_id()
		_restless[id] = [root, maxi(Time.get_ticks_msec() + ms, _restless[id][1] if _restless.has(id) else 0)]


static func _meet_again(g: GeometryInstance3D) -> void:
	var same := _known(g)
	var was: String = _of.get(g.get_instance_id(), "")
	if was != "" and (was != same[0] or same[1].is_empty()):   # (it looks different now)
		_leave(g, was)
		was = ""
	if was != "":
		_take_off(g)   # (another mesh can have other surfaces)
		_put_on(g, same[1])
	elif not same[1].is_empty() and (not _looks.has(same[0]) or _looks[same[0]][STATE] != THERE):
		_meet(g)


static func _leave(g: GeometryInstance3D, k: String) -> void:
	_of.erase(g.get_instance_id())
	_titles.erase(g.get_instance_id())
	_take_off(g)
	var its: Array = _looks.get(k, [])
	var at: int = its[NODES].find(g) if not its.is_empty() else -1
	if at >= 0:
		its[NODES].remove_at(at)
		its[PLACES].remove_at(at)


# Still plain, or some of it?
static func is_plain(root: Node) -> bool:
	return FirstDraw.parts(root).any(func(g): return _of.has(g.get_instance_id()))


# One thing of the world. If this PC never drew its look, it is covered.
static func _meet(g: GeometryInstance3D) -> void:
	if _outside.erase(g.get_instance_id()):
		_take_off(g)
	var same := _known(g)
	var k: String = same[0]
	if g.visibility_range_fade_mode != GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED and (g.visibility_range_begin > 0.0 or g.visibility_range_end > 0.0) \
			and not FirstDraw.has_drawn(same[2], _set):
		_set_fade(g, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)   # (that is another version of every shader: not before all is there)
		_fading.append(g)
		_fade_names[same[2]] = true
	if same[1].is_empty():   # (drawn here before)
		return
	var its: Array = _looks.get(k, [])
	if its.is_empty():
		its = [[], [], WAITS, null, 0, _nothing() in same[1], _texts_of(g), [], _rank(g), {}]
		_where[k] = str(g.get_path()) if g.is_inside_tree() else str(g)
		_looks[k] = its
		_left += 1
	elif its[STATE] == THERE:
		return
	elif its[FIRST] < 0:
		its[FIRST] = _rank(g)
	if _of.has(g.get_instance_id()):
		return
	_of[g.get_instance_id()] = k
	if _in_title(g):
		_titles[g.get_instance_id()] = true
	its[NODES].append(g)
	its[NAMES][same[2]] = true
	var box := g.global_transform * g.get_aabb() if g.is_inside_tree() else g.get_aabb()
	its[PLACES].append(Vector4(box.get_center().x, box.get_center().y, box.get_center().z, -1.0 if _is_effect(g) else box.size.length() * 0.5))
	_put_on(g, same[1])


# [its look's name, its paints: none if this PC has drawn that look, what first_draw.gd calls it].
static func _known(g: GeometryInstance3D) -> Array:
	var kind := _kind(g)
	var same: Array = _kinds.get(kind, [])
	if same.is_empty():
		var its := _named(g)
		if FirstDraw.NAKED in its:   # (a shader that was asked for since)
			_texts = ShaderAhead.wait_for()
			its = _named(g)
		var k := _alike(its, g)
		same = [k, [] if FirstDraw.has_drawn(k, _set) else _paints(g), its]
		if kind != "" and not FirstDraw.NAKED in k:
			_kinds[kind] = same
	return same


static func _in_title(g: Node) -> bool:
	return g.is_inside_tree() and _main.title_screen != null and g.get_viewport() == _main.title_screen._vp


# (fx_warmup.gd's own view, which nobody sees)
static func _is_effect(g: Node) -> bool:
	return is_instance_valid(_main.FxWarmup._view) and g.is_inside_tree() and g.get_viewport() == _main.FxWarmup._view


# The dark round a tower that drinks the daylight (darkhouse_gloom.gd): with nothing drawn of it one would see who stands in there.
static func _hides(g: Node) -> bool:
	return g.is_in_group("darkhouse_gloom")


static func _titles_left() -> bool:
	for id: int in _titles.keys():
		if is_instance_id_valid(id):
			return true
		_titles.erase(id)
	return false


# Bodies come before anything else, then a text one has to read and what somebody has just done; the title's set last.
static func _rank(g: GeometryInstance3D) -> int:
	if _in_title(g):
		return -1
	if _is_effect(g):
		return 0
	return BODY if _of_a_body(g) or _hides(g) else int(g is Label3D or began > 0 and Time.get_ticks_msec() - began > LATE_MS)


static func _of_a_body(g: GeometryInstance3D) -> bool:
	var p := g.get_parent()
	for i in 12:
		if p == null:
			return false
		if p.has_method("adopt"):   # (character_rig.gd)
			return true
		p = p.get_parent()
	return false


static func _named(g: GeometryInstance3D) -> String:
	for m: Material in _materials(g):
		_name(m)
	return FirstDraw._look(g, _mats)


# Fair play: the map's own props fade in the distance and, on Low, some cast no shadow (perf.gd). A disguise doesn't, and everything else of it is the same: here both are one look,
# and get their own back in the same frame.
static func _alike(its: String, g: GeometryInstance3D) -> String:
	var s := its.split("|")   # (class, shadow, over all, laid over, "fades"...)
	if s[1] == "0":
		s[1] = "1"
	if s.size() > 4 and s[4] == "fades" and g.transparency == 0.0:
		s.remove_at(4)
	return "|".join(s)


# (first_draw.gd calls one that waits for its shader "naked". Here it is known which it will be.)
static func _name(m: Material, deep := 0) -> String:
	if m == null or deep > 8:
		return "-"
	if _mats.has(m):
		return _mats[m]
	if not _texts.has(m) or m.shader != null:
		if m.next_pass != null:
			_name(m.next_pass, deep + 1)
		return FirstDraw._mat(m, _mats)
	_mats[m] = FirstDraw.name_of(_texts[m]) + ">" + _name(m.next_pass, deep + 1)
	return _mats[m]


static func _materials(g: GeometryInstance3D) -> Array:
	var out := []
	if g.material_override != null:
		out.append(g.material_override)
	if g.material_overlay != null:
		out.append(g.material_overlay)
	var mesh := _mesh_of(g)
	if mesh != null:
		for i in mesh.get_surface_count():
			var m := _material_on(g, mesh, i)
			if m != null:
				out.append(m)
	return out


static func _material_on(g: GeometryInstance3D, mesh: Mesh, i: int) -> Material:
	return g.get_active_material(i) if g is MeshInstance3D else mesh.surface_get_material(i)


static func _mesh_of(g: GeometryInstance3D) -> Mesh:
	if g is MeshInstance3D:
		return g.mesh
	if g is MultiMeshInstance3D and g.multimesh != null:
		return g.multimesh.mesh
	return null


static func _text(m: Material) -> String:
	return m.shader.code if m is ShaderMaterial and m.shader != null else _texts.get(m, "")


static func _texts_of(g: GeometryInstance3D) -> Array:
	var out := {}
	for m: Material in _materials(g):
		var deep := 0
		while m != null and deep < 8:
			var t := _text(m)
			if t != "":
				out[FirstDraw.name_of(t)] = true
			m = m.next_pass
			deep += 1
	return out.keys()


# What tells one of the same mesh and materials ("": it isn't one of those).
static func _kind(g: GeometryInstance3D) -> String:
	var mesh := _mesh_of(g)
	if mesh == null or g.transparency > 0.0:
		return ""
	var k := "%d %d %d %d %d" % [mesh.get_instance_id(), g.cast_shadow, g.visibility_range_fade_mode, g.material_override.get_instance_id() if g.material_override != null else 0, g.material_overlay.get_instance_id() if g.material_overlay != null else 0]
	if g is MultiMeshInstance3D:
		return k + (" %s %s" % [g.multimesh.use_colors, g.multimesh.use_custom_data])
	for i in g.get_surface_override_material_count():
		var m: Material = g.get_surface_override_material(i)
		k += " %d" % (m.get_instance_id() if m != null else 0)
	return k


static func _paints(g: GeometryInstance3D) -> Array[RID]:
	var mesh := _mesh_of(g)
	var paints: Array[RID] = []
	if mesh != null and g.transparency == 0.0:
		for i in mesh.get_surface_count():
			_note_layout(mesh, i)
		for i in mesh.get_surface_count() if g.material_override == null else mini(mesh.get_surface_count(), 1):
			paints.append(_plain(mesh, i, g.material_override if g.material_override != null else _material_on(g, mesh, i), g))
	if paints.is_empty():
		paints.append(_nothing())
	return paints


static func _put_on(g: GeometryInstance3D, paints: Array) -> void:
	var it := g.get_instance()
	if g.material_overlay != null:
		RenderingServer.instance_geometry_set_material_overlay(it, RID())
	if paints.count(paints[0]) == paints.size() or not g is MeshInstance3D:
		RenderingServer.instance_geometry_set_material_override(it, paints[0])
	else:
		for i in paints.size():
			RenderingServer.instance_set_surface_override_material(it, i, paints[i])


static func _set_fade(g: GeometryInstance3D, how: int) -> void:
	RenderingServer.instance_geometry_set_visibility_range(g.get_instance(), g.visibility_range_begin, g.visibility_range_end, g.visibility_range_begin_margin, g.visibility_range_end_margin, how)


static func _take_off(g: GeometryInstance3D) -> void:
	var it := g.get_instance()
	RenderingServer.instance_geometry_set_material_override(it, g.material_override.get_rid() if g.material_override != null else RID())
	if g.material_overlay != null:
		RenderingServer.instance_geometry_set_material_overlay(it, g.material_overlay.get_rid())
	if g is MeshInstance3D and g.mesh != null and g.mesh.get_surface_count() > 1:
		for i in g.get_surface_override_material_count():
			var m: Material = g.get_surface_override_material(i)
			RenderingServer.instance_set_surface_override_material(it, i, m.get_rid() if m != null else RID())


# SOLID; with parts CUT out of it: leaves, or a floor with a hole in it; one sees THROUGH it: glass, water. Those are drawn as far as the table says there is anything to be seen
# of them: what hides somebody goes on doing it, and what doesn't, doesn't. Not at all (UNSEEN): what only adds light, always turns to the eye, or is a shell seen from inside.
enum {SOLID, CUT, THROUGH, UNSEEN}
static var _never: RegEx
static var _cut: RegEx
static var _see: RegEx
static var _notes: RegEx

static func _sort(m: Material) -> int:
	if m == null:
		return SOLID
	if m is BaseMaterial3D:
		if m.blend_mode != BaseMaterial3D.BLEND_MODE_MIX or m.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or m.no_depth_test or m.cull_mode == BaseMaterial3D.CULL_FRONT:
			return UNSEEN
		if m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			return SOLID
		return CUT if m.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, BaseMaterial3D.TRANSPARENCY_ALPHA_HASH] else THROUGH
	if not m is ShaderMaterial:
		return UNSEEN
	var t := _text(m)
	if not _sorts.has(t):
		if _never == null:
			_never = RegEx.create_from_string("\\b(blend_add|blend_sub|blend_mul|depth_test_disabled|cull_front)\\b|\\b(POSITION|MODELVIEW_MATRIX)\\s*(\\.\\w+\\s*)?[*+-]?=[^=]")
			_cut = RegEx.create_from_string("\\b(ALPHA_SCISSOR_THRESHOLD|discard)\\b")
			_see = RegEx.create_from_string("\\b(ALPHA|blend_premul_alpha|depth_draw_never|hint_screen_texture|hint_depth_texture)\\b")
		var bare := _bare(t)
		_sorts[t] = UNSEEN if _never.search(bare) != null else (CUT if _cut.search(bare) != null else (THROUGH if _see.search(bare) != null else SOLID))
	return _sorts[t]


static func _bare(t: String) -> String:
	if _notes == null:
		_notes = RegEx.create_from_string("//[^\\n]*|/\\*[\\s\\S]*?\\*/")
	return _notes.sub(t, "", true)


# ---- the plain shader, one material for each color ----
# (One for all that is solid, one for all that is seen through: their own pipelines are what one waits for behind the loading screen. Both sides, for flags and leaves; `size` 0:
# nothing is seen of it.)
const PLAIN := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 tone : source_color = vec3(0.5);
uniform vec3 glow = vec3(0.0);
uniform float size = 1.0;

void vertex() {
	VERTEX *= size;
}

void fragment() {
	ALBEDO = tone;
	EMISSION = glow;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}
"""
const THIN := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 tone : source_color = vec3(0.5);
uniform vec3 glow = vec3(0.0);
uniform float full = 0.5;

void fragment() {
	ALBEDO = tone;
	EMISSION = glow;
	ALPHA = full;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}
"""
const WHOLE := {SOLID: 0.0, CUT: 0.8, THROUGH: 0.93}   # from here on it is as good as solid
const HARDLY := 0.08           # less than this is not worth drawing
static var _shaders: Array[Shader] = []
static var _plains := {}      # its color, glow and how full, in one number -> material
static var _paint := {}       # mesh, surface and material -> its RID

static func _nothing() -> RID:
	return hidden().get_rid()


static func hidden() -> ShaderMaterial:
	return _paint_of(Color.BLACK, Vector3.ZERO, 0.0)


static func thin() -> ShaderMaterial:
	return _paint_of(Color.GRAY, Vector3.ZERO, 0.5)


# (5 bits a channel for the color, 4 for the glow's, and half stops for how bright that is)
static func _paint_of(tone: Color, glow := Vector3.ZERO, full := 1.0) -> ShaderMaterial:
	var bright := maxf(glow.x, maxf(glow.y, glow.z))
	var stop := clampi(roundi(log(bright) / log(2.0) * 2.0) + 7, 1, 15) if bright > 0.04 else 0
	var t := (Vector3(tone.r, tone.g, tone.b) * 31.0).round()
	var g := Vector3.ZERO
	if stop > 0:
		var c := Color(glow.x / bright, glow.y / bright, glow.z / bright).linear_to_srgb()
		g = (Vector3(c.r, c.g, c.b) * 15.0).round()
	var part := 15 if full >= 1.0 else (0 if full <= 0.0 else clampi(roundi(full * 15.0), 1, 14))
	var key := int(t.x) | int(t.y) << 5 | int(t.z) << 10 | int(g.x) << 15 | int(g.y) << 19 | int(g.z) << 23 | stop << 27 | part << 31
	if part == 0:
		key = -1
	if not _plains.has(key):
		if _shaders.is_empty():
			for text in [PLAIN, THIN]:
				var sh := Shader.new()
				sh.code = text
				_shaders.append(sh)
		var m := ShaderMaterial.new()
		m.shader = _shaders[0 if part in [0, 15] else 1]
		m.set_shader_parameter("tone", Color(t.x / 31.0, t.y / 31.0, t.z / 31.0))
		if stop > 0:
			var c := Color(g.x / 15.0, g.y / 15.0, g.z / 15.0).srgb_to_linear()
			m.set_shader_parameter("glow", Vector3(c.r, c.g, c.b) * pow(2.0, (stop - 7) * 0.5))
		if part == 0:
			m.set_shader_parameter("size", 0.0)
		elif part < 15:
			m.set_shader_parameter("full", part / 15.0)
		_plains[key] = m
	return _plains[key]


static func _plain(mesh: Mesh, i: int, m: Material, g: GeometryInstance3D) -> RID:
	var at := "%d.%d.%d" % [mesh.get_instance_id(), i, m.get_instance_id() if m != null else 0]
	var had = _paint.get(at)
	if had != null:
		return had
	var sort := _sort(m)
	var rid := _nothing()
	if sort != UNSEEN:
		var name := paint_name(mesh, i, m)
		if want_keys and not keys.has(name):
			keys[name] = [mesh, i, m, g, sort]
		var full := 1.0
		var tone := Color.BLACK
		var glow := Vector3.ZERO
		var row := _names.bsearch(name) * 8
		if row < _values.size() and _names[row / 8] == name:
			tone = Color8(_values[row], _values[row + 1], _values[row + 2])
			full = _values[row + 3] / 255.0
			var c := Color8(_values[row + 4], _values[row + 5], _values[row + 6]).srgb_to_linear()
			glow = Vector3(c.r, c.g, c.b) * (_values[row + 7] / 16.0)
		else:
			tone = _guess(m)
			full = {SOLID: 1.0, CUT: 1.0 if mesh is BoxMesh else 0.5, THROUGH: 0.0}[sort]   # (a box with a hole in it is the map's floor)
			report["guessed"] = int(report.get("guessed", 0)) + 1
		if full >= HARDLY:
			rid = _paint_of(tone, glow, 1.0 if full >= WHOLE[sort] else full).get_rid()
	_paint[at] = rid
	return rid


# What a surface's paint is known by in the table, the same from start to start and on every PC: its shader, the colors, numbers of kinds and pictures it was given, and the
# shape it is on. (Not the plain numbers: many of those change with the time of day.)
static func paint_name(mesh: Mesh, i: int, m: Material) -> int:
	var box := mesh.get_aabb().size.snappedf(0.01)
	var s := PackedStringArray([mesh.get_class(), str(box), str(i)])
	if mesh is ArrayMesh:
		s.append("%d %d" % [mesh.surface_get_array_len(i), mesh.surface_get_array_index_len(i)])
	if m is ShaderMaterial:
		var t := _text(m)
		if not _text_names.has(t):
			_text_names[t] = FirstDraw.name_of(t.replace("\r", ""))
		s.append(_text_names[t])
		for n: String in _values_of(t):
			var v = m.get_shader_parameter(n)
			if v != null and not v is float:
				s.append(n + "=" + _say(v))
	elif m != null:
		s.append(FirstDraw._switches(m))
		if m is BaseMaterial3D:
			s.append(_say(m.albedo_color) + _say(m.albedo_texture) + _say(m.emission))
	return "|".join(s).sha1_buffer().decode_s64(0)


static func _say(v: Variant) -> String:
	if v is Color:
		return (v as Color).to_html()
	if v is Texture2D:
		return v.resource_path if v.resource_path != "" and not "::" in v.resource_path else "%s %d %d" % [v.get_class(), v.get_width(), v.get_height()]
	if v is Object:
		return v.get_class()
	if v is Vector3 or v is Vector2 or v is Vector4:
		return str(v.snappedf(0.001))
	return str(v) if not v is Array else str(v.size())


static var _text_names := {}   # a text -> its name in the table: the ends of lines are left out, a checkout on Windows has others than the PC that builds a release
static var _uniform: RegEx
static func _values_of(t: String) -> PackedStringArray:
	if not _uniforms.has(t):
		if _uniform == null:
			_uniform = RegEx.create_from_string("(?m)^\\s*(?:group_uniforms\\s+\\w+;\\s*)?uniform\\s+(?:lowp\\s+|mediump\\s+|highp\\s+)?(\\w+)\\s+(\\w+)(?:\\s*\\[[^\\]]*\\])?([^;]*);")
		var names := PackedStringArray()
		for r in _uniform.search_all(_bare(t)):
			names.append(r.get_string(2))
		_uniforms[t] = names
	return _uniforms[t]


# It isn't in the table (a map somebody built, in colors of their own): the middle of the colors it was given, or that stand in its shader.
static func _guess(m: Material) -> Color:
	if m is BaseMaterial3D:
		return m.albedo_color if m.albedo_texture == null else m.albedo_color * Color(0.6, 0.6, 0.6)
	if not m is ShaderMaterial:
		return Color(0.5, 0.5, 0.5)
	var sum := Vector3.ZERO
	var n := 0
	_values_of("")
	for r in _uniform.search_all(_bare(_text(m))):
		if not "source_color" in r.get_string(3) or not r.get_string(1) in ["vec3", "vec4"]:
			continue
		var v = m.get_shader_parameter(r.get_string(2))
		if v == null:
			var at := r.get_string(3).find("vec")
			var parts := r.get_string(3).substr(at + 5).trim_suffix(")").split_floats(",") if at >= 0 else PackedFloat64Array()
			if parts.size() >= 3:
				v = Vector3(parts[0], parts[1], parts[2])
			elif parts.size() == 1:
				v = Vector3.ONE * parts[0]
		if v is Color:
			v = Vector3(v.r, v.g, v.b)
		if v is Vector3:
			sum += v
			n += 1
	if n == 0:
		return Color(0.42, 0.4, 0.38)
	return Color(sum.x / n, sum.y / n, sum.z / n)


# The table: how many, the names in order, then 8 bytes for each: color, how full, what it glows with, how bright that is (16: 1.0).
static var _names := PackedInt64Array()
static var _values := PackedByteArray()

static func _read_table() -> void:
	var file := OS.get_environment("HH_PLAIN_COLORS") if OS.has_environment("HH_PLAIN_COLORS") else TABLE
	if not _names.is_empty() or not FileAccess.file_exists(file):
		return
	var b := FileAccess.get_file_as_bytes(file)
	var n := b.decode_u32(0) if b.size() >= 4 else 0
	if b.size() == 4 + n * 16:
		_names = b.slice(4, 4 + n * 8).to_int64_array()
		_values = b.slice(4 + n * 8)


# ---------------- its own look, once the driver has it ----------------

# Every frame. The driver is asked for a look bit by bit, each a shader on one triangle laid out like the real thing (_ask), so the numbers of those tasks are known and
# each is seen to end. Then comes a stand-in, for the case that the real thing needs more than that: mostly it asks for nothing any more; if it does, that has to be there too.
# Then all of that look get their own back. (If the engine had nothing left to do for one of its shaders, somebody else has asked for it before: `_doubt`. That may still be on its
# way, so whatever others have asked for by then has to be there.)
static func _tick() -> void:
	if BgTasks.stopping:
		return
	var frame := FirstDraw.pictures()
	var now := Time.get_ticks_msec()
	FirstDraw.watch()
	_see_who_is_done(now)
	if begun or not is_instance_valid(_main):   # (another map is wanted: no more for this one)
		return
	if FirstDraw._set_up(null) != _set:   # (other graphics settings: what was made is not for those)
		stop()
		return
	var title = _main.title_screen
	if title != null:
		title._vp.disable_3d = not title.showing() or _titles_left()   # (its set may still be on its way: it goes on in the menu)
	FirstDraw.plain = title == null or not title.showing()   # (what is made for a map in the menu meanwhile is in no world yet, so nothing covers it: it takes turns, as ever)
	if _left > 0:
		_no_saves()
		_some_left_at = now
	_set_pace(now)
	_hand_over(frame)
	if not report.has("all there") and (_left == 0 or _left < 100 and not _looks.values().any(func(its): return its[STATE] != THERE and its[FIRST] >= 0)):
		report["all there"] = now - began
	if _left == 0:
		if not _fading.is_empty() and not _at_the_fading:
			var these := _fading
			_fading = []
			_let_fade(these)
		if not _at_the_fading:
			if not _effects_to_come():
				_end()
			elif now - _some_left_at > QUIET_MS:   # (they have to wait for the menu after all: whoever closes the game in this very round has the map at the next start)
				rest()
		return
	if FirstDraw.halted:   # (another graphics setting is about to come: what is asked for now would be for nothing)
		return
	_try_out(frame)
	# (as few in an online lobby: with all its threads at it a friend's first lobby stood still five times a second, and no more was there in the end. Dec 31)
	var playing: bool = _main.state != _main.State.LOBBY or _main.mode == "online"
	var most := int(_flight) if playing else maxi(BgTasks.pool_size() - FirstDraw.spare, 2)
	for lot: Array in _others:   # (these are in the same line)
		most -= maxi(lot[LEFT], 0) if now - int(lot[WHEN]) < QUIET_MS else 0
	var until := Time.get_ticks_usec() + ASK_US
	while _open.size() < most and Time.get_ticks_usec() < until:
		if _asking == "":
			_asking = _next()
			if _asking == "":
				_no_shader(now)
				return
			var its: Array = _looks[_asking]
			var g = its[NODES].filter(func(n): return is_instance_valid(n))
			if g.is_empty():   # (nothing of it is left)
				_forget(_asking, its)
				continue
			_no_shader_since = now
			its[STATE] = ASKED
			_asked.append(_asking)
			_to_ask = _bits_of(g[0])
			its[BITS] = _to_ask.keys()
		while not _to_ask.is_empty():
			var b: String = _to_ask.keys()[0]
			var surface: Dictionary = _to_ask[b]
			_to_ask.erase(b)
			if not _bits.has(b):
				_ask(b, surface)
				break
		if _to_ask.is_empty():
			_asking = ""


# Those whose stand-in was in a picture, once all is there that has to be.
static func _hand_over(frame: int) -> void:
	var given := 0
	for k: String in _tried.duplicate():
		var its: Array = _looks[k]
		if frame <= its[PICTURE] or given >= HAND_OVER:
			return
		# (a body was built on a worker, and that has waited for all it asked for)
		var doubt: bool = its[BITS].any(func(b): return _doubt.has(b.get_slice(" ", 0)))
		if not _others.any(func(lot): return lot[OF_PICTURE] <= its[PICTURE] and (lot[STAND_INS] or doubt and int(its[FIRST]) < BODY)):
			_give_back(k, its)
			given += 1


# The driver is through with all that was asked for a look: a stand-in for it.
static func _try_out(frame: int) -> void:
	for k: String in _asked.duplicate():
		var its: Array = _looks[k]
		if k == _asking or its[BITS].any(func(b): return _bits.has(b) and _bits[b].any(func(id): return _open.has(id))):
			continue
		_asked.erase(k)
		var g = its[NODES].filter(func(n): return is_instance_valid(n))
		if g.is_empty():
			_forget(k, its)
			continue
		its[STATE] = TRIED
		its[STAND_IN] = _stand_in(g[0])
		its[PICTURE] = frame
		_stood_in = frame
		_tried.append(k)


static var _some_left_at := 0
static var _asking := ""          # the look the driver is being asked for...
static var _to_ask := {}          # ...and what of it is still to be asked for
static var _bits := {}            # all that was asked for: shader and layout -> the numbers of the tasks it has to wait for
static var _open := {}            # those of them that aren't done
static var _of_text := {}         # a shader's name -> the numbers of all its tasks: on another layout it shares some, and these aren't asked for twice
static var _shadows: Array = []   # (the same for the one shader in which most cast their shadows)
static var _shadowed := {}
static var _casts: StandardMaterial3D
static var _marks: Array = []
static var _mine := 0             # pipelines asked for by `_ask`, so far
static var _flight := 0.0         # so many may be on their way at once while one plays
static var _frames := 0
static var _frames_at := 0
enum {IDS, LEFT, WHEN, OF_PICTURE, PATIENCE, STAND_INS}
static var _asks: Array = []      # what was asked for together: [numbers not seen to end, how many of them are pipelines, when the last one was seen to, ...
static var _others: Array = []    # the same for what a picture has asked for (a stand-in, a body built on a worker, a view with a world of its own): ...after how many pictures,
								  # how long to wait for it, and whether stand-ins were in it]
static var _stood_in := -1        # the last picture with some in it
static var _doubt := {}           # shaders that somebody else had asked for before
static var _asked_before := 0     # by pictures
static var _drawing_since := 0
static var _no_shader_since := 0
static var _naked_ones := {}      # looks that wait for their shader to be read

static func _surfaces_asked() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE)


static func _meshes_asked() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH)


# (Marked off right here: the physics have tasks of their own between two pictures.)
static func _after_picture() -> void:
	var a := _surfaces_asked()
	if a == _asked_before:
		return
	var till := _own_mark()
	var ids := {}
	for id in range(FirstDraw._mark + 1, till):
		if not _open.has(id) and not BgTasks.ours(id):
			ids[id] = true
	_others.append([ids, a - _asked_before, Time.get_ticks_msec(), FirstDraw.pictures(), QUIET_MS if Time.get_ticks_msec() - _drawing_since > 50 else LONG_MS, _stood_in == FirstDraw.pictures()])
	if report.get("others", []).size() < 60:
		report["others"] = report.get("others", []) + ["%d at %.1f" % [a - _asked_before, (Time.get_ticks_msec() - began) / 1000.0 if began > 0 else 0.0]]
	_asked_before = a


# (Some of the numbers may be somebody else's, and a number that is no task's is an error to the engine. One that a picture waited for is never seen to end: `_probe_them`.)
static func _see_who_is_done(now: int) -> void:
	BgTasks.hush(true)
	for lots: Array in [_asks, _others]:
		for i in range(lots.size() - 1, -1, -1):
			var lot: Array = lots[i]
			for id: int in lot[IDS].keys():
				if WorkerThreadPool.is_task_completed(id):
					lot[IDS].erase(id)
					lot[LEFT] -= 1
					_open.erase(id)
					lot[WHEN] = now
			if lot[LEFT] <= 0 or now - int(lot[WHEN]) > int(lot[PATIENCE]):
				if lot[LEFT] > 0:
					report["never seen to end"] = int(report.get("never seen to end", 0)) + int(lot[LEFT])
				for id: int in lot[IDS]:
					_open.erase(id)
				lots.remove_at(i)
	BgTasks.hush(false)
	_probe_them(now)


# Those that haven't been seen to end for a while: the engine is asked, on a worker, which of them it is still at. The rest are done, or never were anybody's. (Till Dec 31 every look
# that could have something to do with one of them was held back for 2.5 or 10 s.)
static var _probe := -1           # the task...
static var _probe_says := []      # ...the numbers of those...
static var _probe_of := []        # ...and the lots it was asked about
static var _probe_at := 0

static func _probe_them(now: int) -> void:
	if _probe >= 0:
		if not WorkerThreadPool.is_task_completed(_probe):
			return
		_probe = -1
		_probe_at = now
		var at_it := {}
		for id: int in _probe_says:
			at_it[id] = true
		for lot: Array in _probe_of:
			for id: int in lot[IDS].keys():
				if not at_it.has(id):
					lot[IDS].erase(id)
					_open.erase(id)
					report["asked about"] = int(report.get("asked about", 0)) + 1
			lot[LEFT] = mini(lot[LEFT], lot[IDS].size())
		_probe_of = []
	elif now - _probe_at > PROBE_MS:
		var ids := []
		for lots: Array in [_asks, _others]:
			for lot: Array in lots:
				if now - int(lot[WHEN]) > PROBE_MS and not lot[IDS].is_empty():
					_probe_of.append(lot)
					ids.append_array(lot[IDS].keys())
		if not ids.is_empty():
			_probe_says = []
			_probe = BgTasks.add(BgTasks.who_is_at_it.bind(ids, _probe_says), "who is still at it", true)


# More at once as long as the game runs well, fewer when it doesn't.
static func _set_pace(now: int) -> void:
	_frames += 1
	if now - _frames_at < 500:
		return
	var pool := BgTasks.pool_size()
	if now - _frames_at < 2000:
		_flight += 1.0 if _frames * 1000.0 / (now - _frames_at) > GOOD_FPS else -1.0
	_flight = clampf(_flight, maxf(pool * LEAST, 2.0), maxf(pool * MOST, 2.0))
	_frames = 0
	_frames_at = now


# The shaders of one thing, each with the layout of what it is on: name -> a triangle like that.
static func _bits_of(g: GeometryInstance3D) -> Dictionary:
	var out := {}
	var mesh := _mesh_of(g)
	if mesh == null or mesh is ArrayMesh and mesh.get_blend_shape_count() > 0:
		return out
	for i in mesh.get_surface_count():
		var layout: int = mesh.surface_get_format(i) if mesh is ArrayMesh else PRIMITIVE
		var how: int = mesh.surface_get_primitive_type(i) if mesh is ArrayMesh else Mesh.PRIMITIVE_TRIANGLES
		for first: Material in [g.material_override if g.material_override != null else _material_on(g, mesh, i), g.material_overlay]:
			var m := first
			for deep in 8:
				if m == null:
					break
				var name := "%s %d %d" % [FirstDraw.name_of(m.shader.code) if m is ShaderMaterial and m.shader != null else FirstDraw._switches(m), layout, how]
				if not out.has(name):
					var s := LooksAhead._surface(layout, how, null)
					s["material"] = m.get_rid()
					s["of"] = m
					out[name] = s
				m = m.next_pass
	if mesh is ArrayMesh and mesh.shadow_mesh != null:   # (a shape of its own to cast its shadow with)
		for i in mesh.shadow_mesh.get_surface_count():
			var layout: int = mesh.shadow_mesh.surface_get_format(i)
			var how: int = mesh.shadow_mesh.surface_get_primitive_type(i)
			var s := LooksAhead._surface(layout, how, null)
			s["material"] = _shadow_paint().get_rid()
			s["of"] = _casts
			out["%s %d %d" % [FirstDraw._switches(_casts), layout, how]] = s
	return out


# (in it most cast their shadows)
static func _shadow_paint() -> StandardMaterial3D:
	if _casts == null:
		_casts = StandardMaterial3D.new()
	return _casts


const PRIMITIVE := Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_INDEX | RenderingServer.ARRAY_FLAG_FORMAT_CURRENT_VERSION

# The engine has the driver make what that triangle needs, in the background, and numbers these tasks one after the other.
static func _ask(name: String, surface: Dictionary) -> void:
	var layout := "%d %d" % [surface["format"], surface["primitive"]]
	if not _shadowed.has(layout):
		_shadowed[layout] = true
		var s := surface.duplicate()
		s["material"] = _shadow_paint().get_rid()
		_shadows.append_array(_tasks_of(s))
	var all: Array = _of_text.get_or_add(name.get_slice(" ", 0), [])
	all.append_array(_tasks_of(surface))
	if all.is_empty():
		_doubt[name.get_slice(" ", 0)] = true
	_bits[name] = all + _shadows


# The plain shader's own, on each layout there is. (Whatever is there already isn't asked for twice.)
const PLAIN_READS := Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_BONES | Mesh.ARRAY_FORMAT_WEIGHTS \
		| Mesh.ARRAY_FLAG_USE_2D_VERTICES | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES   # (who has a skeleton is laid out otherwise)
static var _layouts := {Vector2i(7, Mesh.PRIMITIVE_TRIANGLES): true, Vector2i(0xc07, Mesh.PRIMITIVE_TRIANGLES): true}   # [what of it, what it is made of]
static var _first: Array = []     # the numbers of those tasks
static func _ask_plain() -> void:
	for paint: ShaderMaterial in [hidden(), thin()]:
		for l: Vector2i in _layouts:
			var s := LooksAhead._surface(l.x | RenderingServer.ARRAY_FLAG_FORMAT_CURRENT_VERSION, l.y, null)
			s["material"] = paint.get_rid()
			_first.append_array(_tasks_of(s))
	report["its own"] = _first.size()


# How a surface is laid out, as far as the plain shader is concerned: it reads no more than the places and the normals.
static func _note_layout(mesh: Mesh, i: int) -> void:
	var a := mesh as ArrayMesh
	var format := PRIMITIVE if a == null else a.surface_get_format(i)
	var how := Mesh.PRIMITIVE_TRIANGLES if a == null else a.surface_get_primitive_type(i)
	_layouts[Vector2i(format & PLAIN_READS, how)] = true


static func _tasks_of(surface: Dictionary) -> Array:
	var from := _own_mark()
	var asked := _meshes_asked()
	RenderingServer.free_rid(RenderingServer.mesh_create_from_surfaces([surface]))
	asked = _meshes_asked() - asked
	var to := _own_mark()
	_mine += asked
	var out := range(from + 1, to)
	if asked > 0:
		var ids := {}
		for id: int in out:
			ids[id] = true
			_open[id] = true
		_asks.append([ids, asked, Time.get_ticks_msec(), 0, NEVER_MS, false])
	return out


# (first_draw.gd must not take these for pipelines)
static func _own_mark() -> int:
	var id := BgTasks.mark()
	_marks.append(id)
	return id


static func _give_back(k: String, its: Array, drawn := true) -> void:
	for g in its[NODES]:
		if is_instance_valid(g):
			_of.erase(g.get_instance_id())
			_titles.erase(g.get_instance_id())
			if g.is_inside_tree() or not drawn:
				_take_off(g)
			else:
				_outside[g.get_instance_id()] = g
	_forget(k, its)
	its[STATE] = THERE
	_looks[k] = its
	if drawn:
		FirstDraw._note(FirstDraw._number_of(k, null))
		for n: String in its[NAMES]:
			if n.get_slice("|", 4) != "fades":   # (_let_fade)
				FirstDraw._note(FirstDraw._number_of(n, null))
		for t: String in its[TEXTS]:
			FirstDraw._note(FirstDraw._text_number(t, _set))
	last_back.append([Time.get_ticks_msec(), k])
	if last_back.size() > 12:
		last_back.pop_front()


static var last_back := []        # (for whoever times it) [when, look's name]


static func _forget(k: String, its: Array) -> void:
	if is_instance_valid(its[STAND_IN]):
		its[STAND_IN].free()
	its[STAND_IN] = null
	its[NODES] = []
	its[PLACES] = []
	_tried.erase(k)
	_asked.erase(k)
	_looks.erase(k)
	_naked_ones.erase(k)
	_left -= 1
	if _asking == k:
		_asking = ""
		_to_ask = {}


# The one that comes next of those that wait, from where the picture is taken: how much of it they fill.
static func _next() -> String:
	var now := Time.get_ticks_msec()
	if now - _order_at > LOOK_AGAIN_MS or _order.is_empty():
		_order_at = now
		_order.clear()
		_naked_ones.clear()
		var cam := _main.get_viewport().get_camera_3d()
		var eye := cam.global_position if cam != null else Vector3.ZERO
		var ahead := -cam.global_basis.z if cam != null else Vector3.FORWARD
		var in_menu: bool = _main.title_screen != null and _main.title_screen.showing()
		_texts = ShaderAhead.wait_for()
		for k: String in _looks:
			var its: Array = _looks[k]
			if its[STATE] != WAITS:
				continue
			var big := 1e6 * (int(its[FIRST]) if its[FIRST] >= 0 or not in_menu else 1)
			for p: Vector4 in its[PLACES]:
				if p.w < 0.0:
					big += EFFECT
					continue
				var to := Vector3(p.x, p.y, p.z) - eye
				var far := to.length()
				var d := maxf(far - p.w * 0.5, 1.0)
				big += p.w * p.w / (d * d) * (IN_SIGHT if to.dot(ahead) > far * 0.55 or far < p.w else 1.0)
			_order.append([big * (1.5 if its[HIDDEN_PARTS] else 1.0), k])
		_order.sort()
	for i in range(_order.size() - 1, -1, -1):
		var k: String = _order[i][1]
		if not _looks.has(k) or _looks[k][STATE] != WAITS:
			_order.remove_at(i)
		elif _dressed(_looks[k]):
			_order.remove_at(i)
			return k
		else:
			_naked_ones[k] = true
	return ""


# Has the engine read all its shaders?
static func _dressed(its: Array) -> bool:
	for g in its[NODES]:
		if is_instance_valid(g):
			return not _materials(g).any(func(m): return _is_naked(m))
	return true


static func _is_naked(m: Material) -> bool:
	for i in 8:
		if m == null:
			return false
		if m is ShaderMaterial and m.shader == null:
			return _texts.has(m)
		m = m.next_pass
	return false


# None that waits has its shader, and nothing else is on its way. They are read in the background (shader_ahead.gd); if none comes any more, one of them is read here.
static func _no_shader(now: int) -> void:
	if not _open.is_empty() or not _asked.is_empty() or not _tried.is_empty() or _naked_ones.is_empty():
		_no_shader_since = now
	elif now - _no_shader_since > 3000:
		_no_shader_since = now - 2500
		for g in _looks[_naked_ones.keys()[0]][NODES]:
			for m: Material in _materials(g) if is_instance_valid(g) else []:
				while m != null:
					ShaderAhead.sure(m)
					m = m.next_pass
		_order.clear()


# (never in a world: as the next picture is drawn, the engine asks for what it needs)
static func _stand_in(g: GeometryInstance3D) -> GeometryInstance3D:
	if not (g is MeshInstance3D or g is MultiMeshInstance3D and g.multimesh != null):
		return g.duplicate(0)
	var s: GeometryInstance3D = MeshInstance3D.new() if g is MeshInstance3D else MultiMeshInstance3D.new()
	for p in ["cast_shadow", "transparency", "visibility_range_begin", "visibility_range_end", "visibility_range_begin_margin", "visibility_range_end_margin", "material_override", "material_overlay"]:
		s.set(p, g.get(p))
	if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if g is MeshInstance3D:
		s.mesh = g.mesh
		for i in g.get_surface_override_material_count():
			s.set_surface_override_material(i, g.get_surface_override_material(i))
		var bones = g.get_skin_reference()
		if bones == null and g.skin != null:   # (it gets that as it comes into the world)
			var sk = g.get_node_or_null(g.skeleton)
			bones = sk.register_skin(g.skin) if sk is Skeleton3D else null
		if bones != null:
			s.set_meta("bones", bones)
			RenderingServer.instance_attach_skeleton(s.get_instance(), bones.get_skeleton())
	else:
		var mm := MultiMesh.new()
		mm.transform_format = g.multimesh.transform_format
		mm.use_colors = g.multimesh.use_colors
		mm.use_custom_data = g.multimesh.use_custom_data
		mm.mesh = g.multimesh.mesh
		mm.instance_count = 1
		s.multimesh = mm
	return s


# ---------------- the end ----------------

static func stop() -> void:
	if not busy:
		return
	for k: String in _looks.keys():
		if _looks[k][STATE] != THERE:
			_give_back(k, _looks[k], false)
	for g in _fading:
		if is_instance_valid(g):
			_set_fade(g, g.visibility_range_fade_mode)
	_fading = []
	_end()


static func _end() -> void:
	_had_new = _had_new or not _looks.is_empty()
	for k: String in _looks.keys():   # (too few to begin with)
		if _looks[k][STATE] != THERE:
			_give_back(k, _looks[k], false)
	for g in _outside.values():
		if is_instance_valid(g):
			_take_off(g)
	var tree := Engine.get_main_loop() as SceneTree
	tree.node_added.disconnect(_came)
	RenderingServer.frame_pre_draw.disconnect(_before_picture)
	RenderingServer.frame_post_draw.disconnect(_after_picture)
	tree.process_frame.disconnect(_tick)
	busy = false
	began = 0
	FirstDraw.plain = begun
	if is_instance_valid(_main) and _main.title_screen != null and not begun:
		_main.title_screen._vp.disable_3d = false
	if not _fading.is_empty():
		_let_fade(_fading)
		_fading = []
	for id: int in _marks.duplicate():
		if WorkerThreadPool.is_task_completed(id):   # (else it is still in line: the next time)
			BgTasks.unmark(id)
			_marks.erase(id)
	_probe = -1
	for d in [_looks, _of, _new, _titles, _outside, _restless, _probe_of, _faded, _mats, _kinds, _paint, _tried, _asked, _order, _bits, _open, _of_text, _shadows, _shadowed, _naked_ones, _asks, _others, _doubt]:
		d.clear()
	_texts = {}
	_asking = ""
	_to_ask = {}
	_left = 0
	rest()


# All is there: now those that fade in the distance, a few at a time. When the driver is done with these too they fade as they should.
static var _fade_stand_ins: Array = []
static var _faded := {}           # shaders and layouts, and kinds of things, that have been asked for like that
static var _at_the_fading := false
static func _let_fade(all: Array) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var names := _fade_names
	var for_set := _set
	_fade_names = {}
	_at_the_fading = true
	FirstDraw.watch()
	var t := Time.get_ticks_usec()
	var made := 0
	for g in all:
		if BgTasks.stopping:
			return
		if FirstDraw._set_up(null) != for_set:   # (another graphics setting: all of it begins anew)
			break
		var kind := _kind(g) if is_instance_valid(g) else ""
		if not is_instance_valid(g) or kind != "" and _faded.has(kind):
			continue
		_faded[kind] = true
		var bits := _bits_of(g)
		for b: String in bits:
			if _faded.has(b):
				continue
			_faded[b] = true
			made += 1
			var mesh := ArrayMesh.new()
			mesh.set(&"_surfaces", [LooksAhead._surface(bits[b]["format"], bits[b]["primitive"], bits[b]["of"])])
			var s := MeshInstance3D.new()
			s.mesh = mesh
			s.transparency = 0.5   # (what is in no world doesn't fade for the engine: this is the same to it)
			_fade_stand_ins.append(s)
			await tree.process_frame
			await tree.process_frame
			while FirstDraw.on_the_way() > 4 and not BgTasks.stopping:
				await tree.process_frame
			t = Time.get_ticks_usec()
			if BgTasks.stopping or not is_instance_valid(g):
				break
		if Time.get_ticks_usec() - t > ASK_US:
			await tree.process_frame
			t = Time.get_ticks_usec()
	var till := Time.get_ticks_msec() + 10000
	while FirstDraw.on_the_way() > 0 and Time.get_ticks_msec() < till and not BgTasks.stopping:
		await tree.process_frame
	if BgTasks.stopping:
		return
	var again := {}
	for g in _fading:   # (what has been covered once more meanwhile gets its fading when that is over)
		again[g] = true
	for g in all:
		if is_instance_valid(g) and not again.has(g):
			_set_fade(g, g.visibility_range_fade_mode)
	if FirstDraw._set_up(null) == for_set:
		for n: String in names:
			FirstDraw._note(FirstDraw._number_of(n, null))
	report["fades"] = [all.size(), made]
	_at_the_fading = false
	let_go()


# (main._free_unplaced as well, when the game closes: these are in no scene)
static func let_go() -> void:
	for s in _fade_stand_ins:
		s.free()
	_fade_stand_ins.clear()
	if BgTasks.stopping:
		for its: Array in _looks.values():
			if is_instance_valid(its[STAND_IN]):
				its[STAND_IN].free()
				its[STAND_IN] = null
