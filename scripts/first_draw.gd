# Things drawn for the first time a few at a time (Dec 20: the 10-17 s "drawing" frames under the loading screens).
#
# The graphics card needs a pipeline for every mesh layout and shader it draws, ~100 ms each the first time on a PC (or
# after an update: later runs find them in the pipeline cache, cache_guard.gd). Godot starts making them in the
# background, on every core, as soon as a mesh is in a world that is being drawn, but a mesh DRAWN before its own are
# ready stops the frame until they are: a whole set shown at once waited for all of them in one frame.
# So: `hide(root)` as things go into a world that is already being drawn (a view with the same settings, even if there is
# nothing in it yet), then `await reveal(...)`: they are shown one after another, a frame ending as soon as one had to be waited for.
# Only the RenderingServer is told (instance_set_visible): no node's `visible` changes, nothing in the game can see it.
extends RefCounted

const BgTasks = preload("res://scripts/bg_tasks.gd")
const Kits = preload("res://scripts/prop_kits.gd")
# (Read when it is first asked for: boot.gd reads this script before the first picture, and a preload of that one brought 130 more. Dec 31)
static var Graphics: GDScript:
	get:
		if Graphics == null:
			Graphics = load("res://scripts/graphics.gd")
		return Graphics
const SLOW_MS := 60        # a frame longer than this, and three times the usual, had to wait for something...
const STALL_MS := 250      # ...and longer than this, for a new pipeline: one at a time from there on
const MOST := 8            # at most this many new things in one frame...
const MOST_COLD := 4       # ...while new pipelines are being made, after CALM frames in a row that had to wait for none...
const CALM := 4
const MOST_KNOWN := 256    # ...or of things this PC has drawn before (Dec 25: at 8, two frames each, a second went by on nothing; Dec 30: nor at 48)
const LONGEST_MS := 20000   # after this long the rest come 4 a frame, waits or no waits

static var fresh := false      # cache_guard.gd: this run began without the pipelines of the last one (or is a new version)
static var bare := false       # ...without any, or without any that can still be used. (A new version has the old one's, and most of its shaders are the
                               # same: Dec 25, 347 looks of Battleground one at a time were 12.6 s of the first round after an update, and nothing had to be made)
static var under_screen := false   # main.gd: a loading screen is up, nobody minds what the effects' warm-up draws behind it (fx_warmup.gd; here, where it can be said before anybody has read that one)
static var how := ""           # what else the code the driver gets depends on, beside the shaders' own text (shader_pack.gd)
static var _cold := false      # new pipelines are being made, not read from the cache on disk: one thing at a time
static var _calm := 0          # frames in a row that had to wait for nothing
static var _usual := 1000   # the quickest frame of late (msec): a PC busy with other things has long frames all the time


# The sets this PC has shown all of since it last began without pipelines: "title", "map <file>". `fresh` alone calls everything known from the
# second start on, also a title's set that the first one left for a round (or closed) before it stood: up to 48 new things went into one
# frame, which took 12 s (Dec 25). A line each.
const SHOWN := "user://drawn_sets.txt"
static var shown_file := SHOWN   # (a test has its own)

static func known(what: String) -> bool:
	return not fresh and _shown().has(_line(what))


static func now_known(what: String) -> void:
	var all := _shown()
	if all.has(_line(what)):
		return
	all.append(_line(what))
	var f := FileAccess.open(shown_file, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(all.slice(-200)))


# (cache_guard.gd: this run began without the last one's pipelines)
static func forget_shown() -> void:
	if FileAccess.file_exists(shown_file):
		DirAccess.remove_absolute(shown_file)


# A small view with a world of its own (the lobby's two figures, whoever takes the outfits' pictures or has a body drawn for the first time) draws nothing either while
# somebody waits for a map that is new to this PC (plain_first.gd `_hold`): a friend who joined waited 12 s for a map that takes 3 alone (Dec 31). They come and go with the
# lobby's page. (Here, as some of them are there before that script is read.)
const RESTS := &"rests meanwhile"
static func rests(view: SubViewport) -> void:
	view.add_to_group(RESTS)
	view.tree_entered.connect(func(): view.disable_3d = Kits.there("plain_first") and load("res://scripts/plain_first.gd").begun)


# ---- what this PC has drawn already, look by look (Dec 30) ----
# What a look's pipelines depend on is its shaders' text, its vertex layouts and the graphics settings. _number says all that in one number, the same
# from start to start, from version to version and on every map. So after an update, or on a map that is like others here, only what is really new
# is shown with care; the rest at once. (A set was known by its name before, and unknown again after every update.)
# Written down when Godot has saved the pipelines themselves (cache_guard.gd: now and then, and as the game closes), so that what a crash took with it
# isn't thought to be there; gone with them (forget_looks). One that is missing after all, `pace` notices.
const LOOKS := "user://drawn_looks.bin"
const MOST_LOOKS := 40000      # (320 KB. Past that it begins again)
static var looks_file := LOOKS # (a test has its own)
static var _drawn := {}        # number -> true
static var _drawn_read := false
static var _drawn_new := false # some that are not written down yet

static func _looks() -> Dictionary:
	if not _drawn_read:
		_drawn_read = true
		if FileAccess.file_exists(looks_file):
			for n in FileAccess.get_file_as_bytes(looks_file).to_int64_array():
				_drawn[n] = true
			if _drawn.size() > MOST_LOOKS:
				_drawn.clear()
	return _drawn


static func keep_looks() -> void:
	if not _drawn_new:
		return
	_drawn_new = false
	var f := FileAccess.open(looks_file, FileAccess.WRITE)
	if f != null:
		f.store_buffer(PackedInt64Array(_drawn.keys()).to_byte_array())


static func forget_looks() -> void:
	_drawn.clear()
	_drawn_read = true
	_drawn_new = false
	if FileAccess.file_exists(looks_file):
		DirAccess.remove_absolute(looks_file)


# Has this PC drawn everything under `root` before (its pipelines come off the disk)? `mats`: one dictionary for several asked one after another.
static func drawn(root: Node, view: Viewport = null, mats := {}) -> bool:
	return parts(root).all(func(g): return _looks().has(_number(g, view, mats)))


# All under these was in a world that was drawn for a while, without `reveal`: a round was played there.
static func now_drawn(roots: Array) -> void:
	for n: int in numbers_of(roots):
		_note(n)


# What is remembered of whatever is under these: their looks, and the texts of their shaders.
static func numbers_of(roots: Array) -> Array:
	var out := []
	var mats := {}
	for root in roots:
		if is_instance_valid(root):
			for g: GeometryInstance3D in parts(root):
				out.append(_number(g, null, mats))
	for m in mats:
		if m is Shader:
			out.append(_text_number(mats[m], _set_up(null)))
	return out


# A shader's text is remembered as a look is: the first thing with it is what the driver takes long over.
static func _text_number(its: String, as_set: String) -> int:
	return ("text " + its + as_set).sha1_buffer().decode_s64(0)


# Has this PC drawn anything with that shader before? (On any thread, while somebody looks on: `watch`.)
static func knows(text: String) -> bool:
	var number := _text_number(name_of(text), _as_set)
	_turn_lock.lock()
	var had := _drawn.has(number)
	_turn_lock.unlock()
	return had


# (looks_ahead.gd) All that is drawn with these was made ready: nobody has to wait for them.
static func now_known_texts(names: Array) -> void:
	for its: String in names:
		_note(_text_number(its, _set_up(null)))


# A shader is wanted that the engine hasn't read in this run (shader_ahead.gd): one that is new to this PC?
static func met(text: String) -> void:
	if _as_set != "" and not knows(text):
		_turn_lock.lock()
		new_texts += 1
		_turn_lock.unlock()


static var noted_at := 0.0         # when the last new one was (unix time)

static func _note(n: int) -> void:
	if not _looks().has(n):
		_turn_lock.lock()   # (`turn` looks, on other threads)
		_drawn[n] = true
		_turn_lock.unlock()
		_drawn_new = true
		noted_at = Time.get_unix_time_from_system()


# Pictures so far. Not the same as frames: a window that was put away draws none, and the engine asks for pipelines as it draws.
static func pictures() -> int:
	return Engine.get_process_frames() if DisplayServer.get_name() == "headless" else Engine.get_frames_drawn()


static func _number(g: GeometryInstance3D, view: Viewport, mats: Dictionary) -> int:
	return _number_of(_look(g, mats), view)


static func _number_of(its: String, view: Viewport) -> int:
	return (its + _set_up(view)).sha1_buffer().decode_s64(0)


static func _set_up(view: Viewport) -> String:
	var v := view if view != null else (Engine.get_main_loop() as SceneTree).root as Viewport
	return "|%d|%d|%s" % [Graphics.quality, v.msaa_3d, how]


static func _shown() -> PackedStringArray:
	return FileAccess.get_file_as_string(shown_file).split("\n", false) if FileAccess.file_exists(shown_file) else PackedStringArray()


# (other graphics settings, other pipelines)
static func _line(what: String) -> String:
	return "%s | %d" % [what, Graphics.quality]


static func parts(root: Node) -> Array:
	var out := root.find_children("*", "GeometryInstance3D", true, false)
	if root is GeometryInstance3D:
		out.push_front(root)
	return out


# In the tree already. Not drawn until revealed.
static func hide(root: Node) -> void:
	for g: GeometryInstance3D in parts(root):
		RenderingServer.instance_set_visible(g.get_instance(), false)


# Waits, frame by frame, till the background has caught up with the pipelines asked for so far that a picture would wait for: a job of
# our own, with the same priority, gets its turn in the engine's thread pool once every one of them has at least been started (no time at
# all when the pipeline cache had them), and then a moment for the last. Not for the quicker versions the engine swaps in when they are
# done, which come last in that pool and nothing ever waits for: at the end of a new player's first Last Call that was 36 s more behind
# the loading screen (Dec 29). `view` isn't drawn meanwhile: drawing a world shares its
# work out over that same pool, and stood still behind the pipelines in it.
# `most_ms`: wait no longer than this (0: as long as it takes).
# `done`: not only started but finished, all of them (_all_made): where nobody is waiting for it. (Behind the loading screen of a map a
# few seconds' stop is over sooner: with everything a new PC makes there, this took 33 s more. Dec 26)
# Returns whether all that was asked for is known to be there.
static func settle(view: SubViewport, most_ms := 0, done := false) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var none := view == null
	for i in 3:
		await tree.process_frame   # (what was just put in is asked for as it is first drawn round)
	if not none and not is_instance_valid(view):
		return false
	var began := Time.get_ticks_msec()
	if _watching:   # (known to the last one; what is asked for from here on is somebody else's)
		var till := _mark
		if view != null:
			view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		while not _done_till(till) and not BgTasks.stopping and (most_ms == 0 or Time.get_ticks_msec() - began < most_ms):
			await tree.process_frame
		var sure := not done or await _none_at_it(till, began + (most_ms if most_ms > 0 else MADE_MS))
		if is_instance_valid(view):
			view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		return sure and _done_till(till)
	var id := BgTasks.add(func(): pass, "pipelines caught up", true)   # (which waits for it as the game closes: not here as well)
	if view != null:
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var enough := false
	while not enough and not WorkerThreadPool.is_task_completed(id):
		await tree.process_frame
		enough = most_ms > 0 and Time.get_ticks_msec() - began > most_ms
	if not enough and Time.get_ticks_msec() - began > 200:
		_cold = true
		await tree.create_timer(0.5).timeout
	if done and not enough:
		await _all_made(began + (most_ms if most_ms > 0 else MADE_MS))
	if is_instance_valid(view):
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	return false


# Waits till no pipeline is being made any more (till `until`, msec, at most). One of the ground's takes 8 to 13 s on a PC whose graphics
# driver never had it, and shown while it was still on its way the menu stood still for all that time (Dec 25 and 26: the 12 s freeze).
const MADE_MS := 60000

static func _all_made(until: int) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	while Time.get_ticks_msec() < until and not BgTasks.stopping and DisplayServer.get_name() != "headless":
		var out := [false]
		var id := BgTasks.add(BgTasks.look_round.bind(out), "pipelines made")
		while not WorkerThreadPool.is_task_completed(id):
			await tree.process_frame
		if out[0]:
			return
		_cold = true
		await tree.create_timer(0.1).timeout


# The same where it is counted what is on its way. That only says how many: anything else the engine had done in its pool meanwhile, a file read for one, passed for a pipeline,
# and a new player's title set was shown while its ground was still being made: 7 s without a picture, in the first minute (Dec 31). So the engine is asked about each number
# before `till` whether anybody is still at it (BgTasks.who_is_at_it).
static var _nobody_till := 0        # (of those before this one it is known)

static func _none_at_it(till: int, until: int) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var ids := range(_nobody_till, till)
	while not BgTasks.stopping:
		var out := []
		var id := BgTasks.add(BgTasks.who_is_at_it.bind(ids, out), "who is still at it", true)
		while not WorkerThreadPool.is_task_completed(id):
			await tree.process_frame
		ids = out.filter(func(n: int) -> bool: return not BgTasks.ours(n))
		if ids.is_empty():
			_nobody_till = maxi(_nobody_till, till)
			return true
		if Time.get_ticks_msec() > until:
			return false
		_cold = true
		await tree.create_timer(0.1).timeout
	return false


# ---- how many pipelines are being made (Dec 30) ----
# On a PC that has none yet (`bare`) a map needs one to two thousand, each a good part of a second on one processor. Godot asks for a thing's pipelines the moment
# its node gets its mesh, in the world or not, and they all stand in one line in its pool of threads. Every physics step with something in touch and every look over more than a
# thousand things then has a share of its own work done in that pool as well, and waits at the end of the same line: the menu stood still for 3 to 17 s at a time.
# So no more are asked for at once than the pool has threads to spare: whoever makes nodes on a worker takes turns (`turn`).
# How many are on their way can be told to the last one. Every task of that pool has a number, counted up by one, and the engine forgets a pipeline's only if a picture had to
# wait for it: between two marks of our own (bg_tasks.gd) lie the numbers of all that was asked for meanwhile, and Godot says how many of them were pipelines.
const A_LOOK := 4          # pipelines a new look asks for, more or less, until the next frame tells
const GIVE_UP_MS := 6000   # one that a picture waited for is never seen to end...
const ASK_MS := 150        # ...so if some have been out for so long, the engine is asked about each of them whether anybody is still at it (Dec 31)
const LOOK_MS := 400       # (`_hear`)
const NO_LOOK_MS := 1000   # nobody waits longer than this for a main thread that is busy with something else
const STUCK_MS := 8000     # nor when nothing at all has moved for so long, whatever the reason
const IDLE_MS := 20000     # (the marks are a task a frame)

static var hurry := false          # somebody waits behind a loading screen, where the physics rest: no thread to spare (main.gd _loading_up)
const SPARE := 3                   # in the menu: threads left for the picture and all else...
static var spare := SPARE          # ...and one for each copy of the game that makes pieces meanwhile (main.gd)
static var deep := 4.0             # behind the loading screen: so many for every thread may stand in line
static var asked := 0              # pipelines a picture would wait for: asked for since the start...
static var ready := 0              # ...and done
static var plain := false          # what is new is covered till it is there (plain_first.gd): nobody takes turns or waits for it
static var paced := false          # nearly all is new to this PC: whoever makes nodes on a worker looks at each, whether it has to take its turn
static var new_texts := 0          # shaders wanted for this map that this PC has never drawn with...
static var _met := {}              # ...and those of them that were given to their materials: name -> the frame
static var _base := 0              # how many had been asked for when this map began
static var _idle_since := 0        # nothing is on its way, and nobody waits for anything
static var _watching := false
static var _lots := []             # [first number, one past the last, how many of them are pipelines, how many are done, the mark behind them, when that was through (msec), {number: done}]
static var _mark := -1             # the mark of the frame before
static var _marks := []            # those that are not through yet
static var _asked_before := 0
static var _in_line := 0              # asked for, and no thread has begun with it yet
static var _room := 0              # how many more may be asked for now
static var _taken := [0, 0]        # by `turn`, in this frame and the one before: the engine hasn't been told of them yet
static var _looked := 0            # when `_look_on` ran last (msec)
static var _round := -1            # the engine is asked about those that haven't been seen to end: the task...
static var _round_says := []       # ...the numbers somebody is still at (bg_tasks.gd who_is_at_it)...
static var _round_of := {}         # ...the first numbers of the lots it was asked about...
static var _round_at := 0          # ...and when it may be asked next
static var _turns := {}            # looks that have had their turn
static var _as_set := ""           # the settings, as a look's number has them (for `turn`, which can't ask the window)
static var _turn_mats := {}
static var _turn_lock := Mutex.new()
static var _look_lock := Mutex.new()   # for _turns and _turn_mats: several threads read pieces
static var _moved := 0             # when a pipeline was last done or begun (msec)...
static var _moved_from := [0, 0]   # ...going by `ready` and `_in_line` in the frame before


# From here on it is known what the driver is at, and new shaders take turns: main.gd as a map begins, looks_ahead.gd with its own; and cache_guard.gd when this
# run begins without pipelines (`all_new`). Till nothing has been on its way for a while.
static func watch(all_new := false) -> void:
	if DisplayServer.get_name() == "headless":
		return
	paced = paced or all_new
	_idle_since = Time.get_ticks_msec()
	if _watching:
		return
	_watching = true
	_looks()   # (off the disk, for the workers)
	settings_now()
	_asked_before = _asked_now()
	_mark = -1
	_looked = _idle_since
	_moved = _idle_since
	(Engine.get_main_loop() as SceneTree).process_frame.connect(_look_on)


# A map begins: what is new from here on is its own.
static func begin() -> void:
	watch()
	_base = asked
	new_texts = 0


static func watching() -> bool:
	return _watching


# What a look's number says of the settings. With others all is asked for anew: what was on its way is not for these.
static func settings_now() -> void:
	var now := _set_up(null)
	if now == _as_set:
		return
	_as_set = now
	_heard.clear()
	_turn_lock.lock()
	_turned = []
	_turn_lock.unlock()


# How many are being made or wait for it.
static func on_the_way() -> int:
	return maxi(asked - ready, 0)


# How much of it is done, 0..1. `to_come`: shaders whose pipelines nobody has asked for yet.
static func progress(to_come: int) -> float:
	return clampf(float(ready - _base) / maxi(asked - _base + to_come * A_LOOK, 1), 0.0, 1.0)


static func _asked_now() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) \
			+ RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH)


# The engine hears of what was made on a worker only as it draws something in 3D, and asks for all their pipelines then. While the title's set waited for its own (`settle`) nothing was drawn, and with
# the next picture came whatever had been made for the map meanwhile: 380 at once, and the physics stood behind them for 9 s, in a new player's first minute (Dec 31).
# So on such a PC a view of a few pixels with nothing in it is drawn in every frame: what was made since the last one is asked for now, and `turn` can count it.
static var _eye: SubViewport

static func _keep_eye(open: bool) -> void:
	if open and not is_instance_valid(_eye):
		_eye = SubViewport.new()
		_eye.size = Vector2i(4, 4)
		_eye.own_world_3d = true
		_eye.positional_shadow_atlas_size = 0
		var cam := Camera3D.new()
		_eye.add_child(cam)
		Graphics.as_the_game(_eye)
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_eye)
	if is_instance_valid(_eye):
		_eye.render_target_update_mode = SubViewport.UPDATE_ALWAYS if open else SubViewport.UPDATE_DISABLED


# Every frame, on the main thread.
static func _look_on() -> void:
	if BgTasks.stopping:
		return
	var open := paced and not plain
	_keep_eye(open)
	halted = halted and Engine.get_process_frames() - _halt_asked < 4
	var now := Time.get_ticks_msec()
	if not _lots.is_empty() or hurry or _asked_now() != _asked_before:
		_idle_since = now
	elif now - _idle_since > IDLE_MS:
		_watching = false
		_keep_eye(false)
		(Engine.get_main_loop() as SceneTree).process_frame.disconnect(_look_on)
		for m: int in _marks:
			BgTasks.unmark(m)
		_marks.clear()
		_look_lock.lock()
		_turn_mats.clear()   # (they would never be let go)
		_look_lock.unlock()
		return
	settings_now()
	var n := _asked_now()
	var id := BgTasks.mark()
	if n > _asked_before and _mark >= 0:
		_lots.append([_mark + 1, id, n - _asked_before, 0, id, 0, {}])
		asked += n - _asked_before
	_asked_before = n
	_hear(id, open, now)
	_mark = id
	_marks.append(id)
	# (asking for a number that was never a task of its own, a share of the physics' for one, is an error to the engine)
	BgTasks.hush(true)
	_in_line = 0
	for i in range(_lots.size() - 1, -1, -1):
		var lot: Array = _lots[i]
		for k in range(lot[0], lot[1]):
			if not lot[6].has(k) and WorkerThreadPool.is_task_completed(k):
				lot[6][k] = true
				if lot[3] < lot[2] and not BgTasks.ours(k):
					lot[3] += 1
					ready += 1
		if lot[5] == 0 and WorkerThreadPool.is_task_completed(lot[4]):
			lot[5] = now
		if lot[3] >= lot[2] or lot[5] > 0 and now - int(lot[5]) > GIVE_UP_MS:
			ready += lot[2] - lot[3]
			_lots.remove_at(i)
		elif lot[5] == 0:   # (first come, first served: with the mark through, all before it have been begun with)
			_in_line += lot[2] - lot[3]
	BgTasks.hush(false)
	_ask_round(now)
	if _lots.is_empty() and not _met.is_empty():   # (what was given to its materials some frames ago has been asked for, and is done)
		var frame := pictures()
		for its: String in _met.keys():
			if frame > int(_met[its]) + 3:
				_note(_text_number(its, _as_set))
				_turn_lock.lock()
				_met.erase(its)
				_turn_lock.unlock()
	for i in range(_marks.size() - 1, -1, -1):   # (the lots look at theirs until they are gone)
		var m: int = _marks[i]
		if m != _mark and WorkerThreadPool.is_task_completed(m) and not _lots.any(func(l): return l[4] == m):
			_marks.remove_at(i)
			BgTasks.unmark(m)
	# (behind the loading screen a frame can take as long as some twenty of them, and the engine only hears of the next ones as it draws: enough of them
	# stand in line that no thread runs out of work meanwhile)
	if ready > _moved_from[0] or _in_line < _moved_from[1] or _lots.is_empty():
		_moved = now
	_moved_from = [ready, _in_line]
	var threads := BgTasks.pool_size()
	var room := int(threads * deep) - _in_line if hurry else maxi(threads - spare, 2) - on_the_way()
	_turn_lock.lock()
	_room = 0 if halted else room - _taken[0] - _taken[1]
	_taken = [0, _taken[0]]
	_looked = now
	_turn_lock.unlock()


# What had its turn (`turn`) is known as soon as its pipelines are there, not only once somebody has seen it: who pressed Practice after half a minute in his first menu got a map all plain for six
# seconds more, and all of it was there (Dec 31). The picture that follows asks for them at the latest, as a rule one from before their turn: so they are there once nobody is at any
# number from before that picture's end, and that the engine itself is asked.
static var _turned := []           # looks since the last frame (any thread: _turn_lock)
static var _heard := []            # [the mark before that picture, the one after it (0: still to come), their names]   (_nobody_till: above)
static var _heard_at := -1         # that picture's number
static var _heard_round := -1
static var _heard_says := []
static var _heard_next := 0

static func _hear(mark: int, open: bool, now: int) -> void:
	if not _heard.is_empty() and _heard[-1][1] == 0 and pictures() > _heard_at:
		_heard[-1][1] = mark
	if _heard_round >= 0 and WorkerThreadPool.is_task_completed(_heard_round):
		_heard_round = -1
		_heard_next = now + LOOK_MS
		var first := int(_heard_says[0])   # (the oldest somebody is still at)
		for n: int in _heard_says[1]:
			if n < first and not BgTasks.ours(n):
				first = n
		_nobody_till = maxi(_nobody_till, first)
		for i in range(_heard.size() - 1, -1, -1):
			var lot: Array = _heard[i]
			if lot[1] > 0 and lot[1] <= first:
				for its: String in lot[2]:
					_note(_number_of(its, null))
				_heard.remove_at(i)
	elif _heard_round < 0 and now >= _heard_next and not _heard.is_empty() and _heard[0][1] > 0:
		_heard_says = [_heard[-1][1] if _heard[-1][1] > 0 else _heard[-1][0], []]
		_heard_round = BgTasks.add(BgTasks.who_since.bind(_nobody_till, int(_heard_says[0]), _heard_says[1]), "is it there")
	if not open or not is_instance_valid(_eye) or not _eye.is_inside_tree() or _eye.disable_3d or not _heard.is_empty() and _heard[-1][1] == 0:
		return
	_turn_lock.lock()
	var these := _turned
	_turned = []
	_turn_lock.unlock()
	if not these.is_empty():
		_heard.append([mark, 0, these])
		_heard_at = pictures()


# Pipelines that were begun a while ago and haven't been seen to end: is anybody still at them? The rest are done, or those numbers never were a pipeline's. (First it was only asked whether every
# thread of the pool is free, and on a big map one always had something to do: ten that had long been there kept the loading screen up for 5 s more. Dec 31)
static func _ask_round(now: int) -> void:
	if _round >= 0:
		if not WorkerThreadPool.is_task_completed(_round):
			return
		_round = -1
		_round_at = now + ASK_MS
		var at_it := {}
		for k: int in _round_says:
			at_it[k] = true
		for i in range(_lots.size() - 1, -1, -1):
			var lot: Array = _lots[i]
			if not _round_of.has(lot[0]):
				continue
			var left := 0
			for k in range(lot[0], lot[1]):
				if not at_it.has(k):
					lot[6][k] = true
				elif not lot[6].has(k) and not BgTasks.ours(k):
					left += 1
			left = mini(left, lot[2] - lot[3])
			ready += lot[2] - lot[3] - left
			lot[3] = lot[2] - left
			if left == 0:
				_lots.remove_at(i)
	elif now >= _round_at:
		_round_of = {}
		var ids := []
		for lot: Array in _lots:
			if lot[5] > 0 and now - int(lot[5]) > ASK_MS:
				_round_of[lot[0]] = true
				ids.append_array(range(lot[0], lot[1]).filter(func(k): return not lot[6].has(k)))
		if not _round_of.is_empty():
			_round_says = []
			_round = BgTasks.add(BgTasks.who_is_at_it.bind(ids, _round_says), "is anybody at it", true)


# On a worker that makes nodes: this one has its mesh and materials now. If it is the first of its look, the next may have to wait until there is room.
# (One whose shader is still being read has its turn as it gets it: shader_ahead.gd.)
static func turn(g: GeometryInstance3D) -> void:
	if plain or not paced or not _watching or OS.get_thread_caller_id() == OS.get_main_thread_id():
		return
	_look_lock.lock()
	var k := _look(g, _turn_mats)
	var had := _turns.has(k) or NAKED in k
	if not had:
		_turns[k] = true
	_look_lock.unlock()
	if not had and not has_drawn(k, _as_set):   # (else its pipelines come off the disk)
		wait_for_room()
		_turn_lock.lock()
		_turned.append(k)
		_turn_lock.unlock()


# On any thread. `as_set`: _set_up, asked for on the main one.
static func has_drawn(its: String, as_set: String) -> bool:
	var number := (its + as_set).sha1_buffer().decode_s64(0)
	_turn_lock.lock()
	var had := _drawn.has(number)
	_turn_lock.unlock()
	return had


# The same for a shader that is about to be given to its materials.
static func turn_of(text: String) -> void:
	if plain or not _watching or knows(text):
		return
	wait_for_room()
	_turn_lock.lock()
	_met[name_of(text)] = pictures()
	_turn_lock.unlock()


static func name_of(text: String) -> String:
	return "%x.%d" % [text.hash(), text.length()]


# On a worker: something new is about to ask for pipelines. Waits till there is room for them.
static func wait_for_room() -> void:
	if not _watching:
		return
	_turn_lock.lock()
	_room -= A_LOOK
	_taken[0] += A_LOOK
	_turn_lock.unlock()
	var since := Time.get_ticks_msec()
	BgTasks.hold(true)
	while not BgTasks.stopping and not BgTasks.main_waits and BgTasks.may_wait():
		_turn_lock.lock()
		var now := Time.get_ticks_msec()
		var go := plain and not halted or _room > 0 or now - maxi(_looked, since) > NO_LOOK_MS or now - _moved > STUCK_MS
		_turn_lock.unlock()
		if go:
			break
		OS.delay_msec(4)
	BgTasks.hold(false)


static func has_room() -> bool:
	return not halted and (not _watching or _room > 0)


# The same for somebody who can come again later: takes it if there is some.
static func take_room() -> bool:
	if halted or not _watching:
		return not halted
	_turn_lock.lock()
	var go := _room > 0
	if go:
		_room -= A_LOOK
		_taken[0] += A_LOOK
	_turn_lock.unlock()
	return go


# Another graphics setting (main._pick_graphics): the engine throws away every pipeline it has then, and stands still till the last of those it is at is made: 5.2 s in one
# frame (Dec 31). So from here on nobody asks for more, and once none is being made any longer: true. (Or after so long.) To be asked every frame till then: else it is off again.
const HALT_MS := 8000
static var halted := false
static var _halted_at := 0
static var _halt_asked := 0        # the frame
static var _halt_round := -1
static var _halt_says := []

static func halt() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	var now := Time.get_ticks_msec()
	watch()
	_halt_asked = Engine.get_process_frames()
	if not halted:
		halted = true
		_halted_at = now
		_halt_round = -1
	if _halt_round >= 0 and WorkerThreadPool.is_task_completed(_halt_round):
		_halt_round = -1
		if _halt_says[0]:
			return true
	if _halt_round < 0:
		_halt_says = [false, 0]
		_halt_round = BgTasks.add(BgTasks.look_round.bind(_halt_says), "is anybody at it")
	return now - _halted_at > HALT_MS


# The same for a whole thing that its own script has made.
static func turns(root: Node) -> void:
	if paced and root != null:
		for g: GeometryInstance3D in parts(root):
			turn(g)


# Are all of those done that were asked for before the mark of that number?
static func _done_till(number: int) -> bool:
	return not _lots.any(func(lot): return lot[0] <= number)


# Shows what `hide` hid under `roots`, spread over frames. `view`: the one they are drawn in. What this PC has drawn before comes first, a lot at a time:
# its pipelines come off the disk. If that is all, no turn in the thread pool is waited for (at start-up that queue is full of sounds and bodies being
# made: 2 s). What is new to it comes after that, with care.
static func reveal(roots: Array, view: SubViewport, most_ms := 0, done := false) -> void:
	_calm = 0
	var none := view == null
	var seen := {}
	var olds := []     # one of each look this PC has drawn before...
	var firsts := []   # ...and one of each it has not, each with its number
	var rest := []     # the others share their pipelines and come at once after them
	var mats := {}
	for root in roots:
		if not is_instance_valid(root):
			continue
		for g: GeometryInstance3D in parts(root):
			var k := _number(g, view, mats)
			if seen.has(k):
				rest.append(g)
			else:
				seen[k] = true
				(olds if _looks().has(k) else firsts).append([g, k])
	_cold = bare and not firsts.is_empty()
	var all_there := false
	if firsts.is_empty():
		for i in 3:
			await (Engine.get_main_loop() as SceneTree).process_frame
	else:
		all_there = await settle(view, most_ms, done)
	var began := Time.get_ticks_msec()
	for lot in [[olds, 64, MOST_KNOWN], [firsts, 32 if all_there else 1, MOST_KNOWN if all_there else MOST]]:
		var n := [lot[1]]
		var at := 0
		while at < lot[0].size():
			while plain and is_instance_valid(view) and view.disable_3d and not BgTasks.stopping:   # (plain_first.gd holds it: nothing in it is drawn just now)
				await (Engine.get_main_loop() as SceneTree).process_frame
			if not none and not is_instance_valid(view):
				return   # (its window was closed meanwhile)
			var now: Array = lot[0].slice(at, at + n[0])
			var before := pictures()
			for e in now:
				if is_instance_valid(e[0]):
					_show(e[0])
			at += n[0]
			if Time.get_ticks_msec() - began > LONGEST_MS:
				n[0] = maxi(n[0], 4)
				await (Engine.get_main_loop() as SceneTree).process_frame
			else:
				await pace(n, view, most_ms, lot[2], all_there or is_same(lot[0], olds))
			if pictures() > before and not (plain and is_instance_valid(view) and view.disable_3d):   # (not if the window was put away meanwhile)
				for e in now:
					_note(e[1])
	# (they aren't all quite the same after all: one mirrored, one fading with distance is a pipeline more)
	for i in rest.size():
		if is_instance_valid(rest[i]):
			_show(rest[i])
		if i % (4096 if firsts.is_empty() else 64) == 63:   # (Dec 30: 64 a frame was a second of a big map that this PC had drawn before)
			await (Engine.get_main_loop() as SceneTree).process_frame
	if _cold and (none or is_instance_valid(view)):
		await settle(view, most_ms)


# Two frames (what was just put in or shown is drawn in between), and how many may go together next, in n[0]: twice as
# many while the frames are quick, one again after a slow one, and then the background gets to catch up.
# `had`: this PC has drawn them before; a slow frame is then only a lot of them at once, unless it is a very slow one.
const HAD_STALL_MS := 1500
static func pace(n: Array, view: SubViewport, most_ms := 0, most := MOST, had := false) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var none := view == null
	await tree.process_frame
	var t := Time.get_ticks_msec()
	await tree.process_frame
	var took := Time.get_ticks_msec() - t
	_usual = mini(_usual + 1, maxi(took, 4))
	if took <= maxi(SLOW_MS, _usual * 3):
		_calm += 1
		n[0] = 1 if _cold and not had and _calm < CALM else mini(n[0] * 2, MOST_COLD if _cold and not had else most)   # (some still have to be made as they are drawn, 0.3-1 s each)
		return
	if had and took <= HAD_STALL_MS:
		n[0] = maxi(n[0] >> 1, 16)
		return
	n[0] = 1
	_calm = 0
	if took > STALL_MS:
		_cold = true
		if none or is_instance_valid(view):
			await settle(view, most_ms)


# How far something is see-through is no news to the engine: what it draws that with was made as somebody first saw it so, seconds without a picture on a new PC. (The menu's chase: 3 s, half a
# minute after the start. Dec 31.) Told once more what it wears, it asks for all that is needed as the thing is now.
static func anew(g: GeometryInstance3D) -> void:
	RenderingServer.instance_geometry_set_material_override(g.get_instance(), g.material_override.get_rid() if g.material_override != null else RID())


static func _show(g: GeometryInstance3D) -> void:
	if g.is_inside_tree():
		RenderingServer.instance_set_visible(g.get_instance(), g.is_visible_in_tree())


# What decides the pipelines: the shaders and the vertex layouts (not the textures or colours), and whether it fades. By what is in them, not by which
# object it is: the same tomorrow. `mats`: the materials and shaders looked at so far.
# (the engine lays these out alike: a box needs no other pipelines than a ball. What fx_warmup.gd draws on a little square is there for all of them)
const SIMPLE := ["BoxMesh", "SphereMesh", "CylinderMesh", "CapsuleMesh", "PlaneMesh", "QuadMesh", "PrismMesh", "TorusMesh"]

static func _look(g: GeometryInstance3D, mats: Dictionary) -> String:
	var k := PackedStringArray([g.get_class(), str(g.cast_shadow), _mat(g.material_override, mats), _mat(g.material_overlay, mats)])
	if g.transparency > 0.0 or g.visibility_range_fade_mode != GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED:
		k.append("fades")
	var mesh: Mesh = null
	if g is MeshInstance3D:
		mesh = g.mesh
	elif g is MultiMeshInstance3D and g.multimesh != null:
		mesh = g.multimesh.mesh
		k.append("%s%s" % [g.multimesh.use_colors, g.multimesh.use_custom_data])
	elif g is SpriteBase3D or g is Label3D:   # (they make their material themselves)
		k.append(_switches(g))
	if mesh != null:
		k.append(mesh.get_class() if not mesh.get_class() in SIMPLE else "simple%s" % ["", "2"][int(mesh.add_uv2)])
		for i in mesh.get_surface_count():
			var m: Material = g.get_active_material(i) if g is MeshInstance3D else mesh.surface_get_material(i)
			k.append("%d %s" % [mesh.surface_get_format(i) if mesh is ArrayMesh else 0, _mat(m, mats)])
	return "|".join(k)


const NAKED := "naked"   # (a material that gets its shader once the engine has read it: shader_ahead.gd `dress`. Not remembered as that)

static func _mat(m: Material, mats: Dictionary) -> String:
	if m == null:
		return "-"
	var had = mats.get(m)
	if had != null:
		return had
	mats[m] = "itself"   # (a next pass that leads back here)
	var s := ""
	if not m is ShaderMaterial:
		s = _switches(m)
	elif m.shader != null:
		if not mats.has(m.shader):
			mats[m.shader] = name_of(m.shader.code)
		s = mats[m.shader]
	else:
		s = NAKED
	s += ">" + _mat(m.next_pass, mats)
	if NAKED in s:
		mats.erase(m)
	else:
		mats[m] = s
	return s


# All that can be switched on or off in one of the engine's own things, and which pictures it has: that is what the engine writes its shader from.
static var _switch_names := {}   # class -> [names of the switches, names of the pictures]
static var _names_lock := Mutex.new()

static func _switches(o: Object) -> String:
	var c := o.get_class()
	_names_lock.lock()
	if not _switch_names.has(c):
		var flags := []
		var pics := []
		for p in ClassDB.class_get_property_list(c, true) + ClassDB.class_get_property_list(ClassDB.get_parent_class(c), true):
			if p["usage"] & PROPERTY_USAGE_STORAGE == 0:
				continue
			if p["type"] in [TYPE_BOOL, TYPE_INT] and not p["name"] in ["render_priority", "outline_render_priority", "font_size", "outline_size", "frame", "hframes", "vframes"]:
				flags.append(p["name"])
			elif p["type"] == TYPE_OBJECT and p["name"] != "next_pass":
				pics.append(p["name"])
		_switch_names[c] = [flags, pics]
	var e: Array = _switch_names[c]
	_names_lock.unlock()
	return "%s.%x" % [c, hash(e[0].map(func(n): return o.get(n)) + e[1].map(func(n): return o.get(n) != null))]
