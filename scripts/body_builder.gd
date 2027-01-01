# Characters built in the background (Ted, Dec 9: "my siblings were freezing and crashing a lot, at least at first").
# Every tall character is made in code the first time a game sees that look: about a second each, some several, all on
# the main thread at round start, on every Wardrobe click and at the shrine. A freeze of 7-8 s got players dropped by
# the relay. Now one worker thread builds them, one at a time (the pieces' scripts share static caches:
# Characters.build_lock), and the main thread only puts finished ones in:
#   Bodies.make -> body(): a finished one at once if there is one, else a rig that shows a stand-in (the old capsule)
#                  and fills itself in when its body is ready (character_rig.gd `adopt`, signal `body_ready`)
#   prebuild():    builds a look nobody wears yet (everyone's looks in the lobby, your own at start-up), kept ready
# A finished body is kept for its look (SPARES of each, KEEP in all), so the next one is there at once; one handed out
# is built again behind it. Nothing here is sent anywhere: it only changes when a body appears on this screen.
extends RefCounted

const Characters = preload("res://scripts/characters.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")
const Kits = preload("res://scripts/prop_kits.gd")
static var PlainFirst: GDScript:
	get:
		if PlainFirst == null:
			PlainFirst = load("res://scripts/plain_first.gd")
		return PlainFirst

const SPARES := 1          # finished bodies kept ready per look
const KEEP := 40           # ...and in all (the longest unused go first)
# A body of a look new to this run is shown only once it has been built this long. The graphics card makes a new
# body's pipelines in the background once its meshes exist; drawn sooner, the frame waits for them. Measured Dec 9
# (no pipeline cache, tools render): a tall body shown the moment it was built stalled that frame 150-1400 ms
# (Liora 1.4 s, Amari 0.85 s); built 13 s earlier, the frame it appeared in was 50-300 ms (its set-up). Drawing it
# tiny first only moved the stall (1.4 s in the lobby instead).
static var settle_ms := 2000
# ...unless every shader it draws has been drawn before, this run or an earlier one (Ted, Dec 10: "nearly instantaneous
# outfit changes"): Godot keeps compiled shaders and pipelines on disk (user://shader_cache, the Vulkan pipeline cache),
# so what was drawn once comes back quickly. Each shader's code hash goes in DRAWN when a body wearing it is first shown.
# (Pieces' shaders are shared by their code: piece_cache.gd `_one_shaders`.)
const DRAWN := "user://body_cache/drawn.txt"
static var _drawn := {}           # shader code hash -> true (main thread)
static var _drawn_new := PackedStringArray()   # ...added since DRAWN was last written
static var _drawn_read := false
# Looks built only so their pieces are kept on disk (piece_cache.gd), when there is nothing else to build: the game's
# start queues your outfits, saved looks, every stock set and your outfits in every skin (warm()). Each is built
# once per set of skins' sources (PieceCache.is_warm), so after the first start (and after an update, the skins it
# changed) this costs nothing.
static var _warm := []
# ...and never while a round is being played (Dec 20: a playtest laptop spent whole rounds on them, 5 to 84 s a look, with
# the bodies of the players in that round waiting behind). main.gd says so (set_round); one part way is dropped at its
# next piece, there and when a look somebody waits for comes in, and picked up again later from the pieces it had done.
static var _in_round := false
static var _gave_way := false     # (the worker's own: the last one was dropped part way)
static var _warm_said := {}       # looks named in the log so far (one line each: every skin of your own look is a look)
# First draws (Dec 10, T23, measured on Ted's RTX 4090): after the pieces come off disk a body builds in 0.1-0.4 s, but
# the first frame that draws a look this PC has never drawn froze for 1.0-1.8 s (6-16 pipelines compiled at draw time,
# ~100 ms each; Godot didn't compile them ahead in the background, out of view or not). Godot keeps every pipeline it
# builds in its pipeline cache on disk: with Ted's cache in place, Amari and Krampus (looks he had worn) drew in 7-9 ms.
# So each warm look whose shaders were never drawn here is drawn ONCE, unseen, in two 16 px views set up like the
# Wardrobe's and a round's: only while main.gd says the menus are idle (`predraw_ok`, no input for `quiet_ms`), one
# look per PREDRAW_GAP_MS. Each is a short freeze nobody is looking at; then that look never freezes on this PC again.
static var predraw_ok := false    # main.gd: in the menus or the lobby, not in a round or Creative
static var last_input_ms := 0     # main.gd _input
static var quiet_ms := 2500
const PREDRAW_GAP_MS := 3000      # (Dec 25: was 1200; the menu's own pictures come first)
const PREDRAW_MAX := 2            # warm bodies waiting for their first draw (the worker waits past this)
static var _predraw := []         # [rig, warm key] (shared with the worker: _mx)
static var _pd_views := []        # the two little views (main thread)
static var _pd_now: Array = []    # [rig, warm key] being drawn
static var _pd_next := 0
static var predrawn := 0

static var _thread: Thread
static var _sem: Semaphore
static var _mx := Mutex.new()     # guards _jobs, _done, _building, _stop (shared with the worker)
static var _jobs := []            # [key, role, outfit, height, wanted]: wanted ones (a rig waits) go first
static var _done := {}            # key -> [rig, ...]: built, not set up, not handed out
static var _building := ""        # the look the worker is on
static var _stop := false
static var _hold := false         # the main thread needs the lock for a moment: the worker waits before its next body
# Something on the main thread builds characters itself (the Wardrobe's pictures, wardrobe_pieces.gd: not under
# Characters.build_lock): the worker starts nothing while this is up (wardrobe.gd sets it, and waits for idle()).
static var paused := false
static var _seen := {}            # key -> true: a body of this look has been drawn this run (main thread)
static var _used := []            # keys, least recently wanted first (main thread: which spares go first)
static var _waiting := []         # rigs waiting for their bodies, in the order they asked (main thread)
static var _poller: Node
static var tick_ms := 0.0        # the longest _tick so far (for the log and tests)
static var built := 0             # bodies built (the worker)
static var built_ms := 0.0        # ...and the time it spent on them
# Headless (the test suites, bots) or a tool script (-s: previews, renders): built on the spot as before, so a test or
# tool sees a body the moment it asks. The environment variable HH_ASYNC_BODIES=1 builds in the background there too.
static var sync := (DisplayServer.get_name() == "headless" or "-s" in OS.get_cmdline_args() or "--script" in OS.get_cmdline_args()) \
		and not OS.has_environment("HH_ASYNC_BODIES")


# The key a look is built and kept under (the outfit cleaned for its team first).
static func key(role: String, outfit: Dictionary, height: float) -> String:
	return "%s|%.3f|%s" % [role, height, JSON.stringify(outfit, "", true)]


# A body for this look: a finished one if there is one, else a rig showing `stand_in` (a Callable -> Node3D) that
# becomes the body when it is built. Main thread. `urgent`: built before anything else waiting (the Wardrobe's big
# preview, a look just clicked: Ted, Dec 10, it waited behind every other player's body mid-round). `spare` false: no
# other body of the look is built behind this one (the Wardrobe's: the next look clicked would wait for that).
static func body(role: String, outfit: Dictionary, height: float, stand_in: Callable, urgent := false, spare := true) -> Node3D:
	if sync:
		return Characters.build(role, outfit, height)
	_start()
	outfit = Characters.clean_outfit(outfit, role)
	var k := key(role, outfit, height)
	_touch(k)
	var rig := _take(k) if _seen.has(k) and not _plain_on() or _settled(k) else null
	if rig != null:
		if Characters.finish(rig, false):
			_seen[k] = true
			_mark_drawn(rig)
			if spare:
				_refill(k, role, outfit, height)
			return rig
		_put_back(k, rig)
	var pending: Node3D = load("res://scripts/character_rig.gd").new()
	pending.pending = k
	pending.role = role
	if not spare:
		pending.set_meta("bb_no_spare", true)
	var s: Node3D = stand_in.call() if stand_in.is_valid() else null
	if s != null:
		s.set_meta("stand_in", true)
		pending.add_child(s)
	_waiting.append(pending)
	# (one build for each rig waiting for this look, less those built or on their way)
	var want := _waiting.filter(func(p): return is_instance_valid(p) and p.pending == k).size()
	_mx.lock()
	var coming: int = _done.get(k, []).size() + (1 if _building == k else 0) + _jobs.filter(func(j): return j[0] == k).size()
	_mx.unlock()
	if want > coming:
		_queue(k, role, outfit, height, true, urgent)
	else:
		_mx.lock()
		for i in _jobs.size():   # (one already on its way for later: someone waits for it now)
			if _jobs[i][0] == k:
				_jobs[i][4] = true
				if urgent:
					_jobs.push_front(_jobs.pop_at(i))
				break
		_mx.unlock()
	return pending


# Builds a look in the background so it's ready when someone wears it (nothing if it's ready or on its way).
# `soon`: ahead of the other looks built for later (still after any a rig waits for): the Wardrobe card under the mouse.
static func prebuild(role: String, outfit: Dictionary, height: float, soon := false) -> void:
	if sync:
		return
	_start()
	outfit = Characters.clean_outfit(outfit, role)
	var k := key(role, outfit, height)
	_touch(k)
	_mx.lock()
	var known: bool = not _done.get(k, []).is_empty() or _building == k
	var at := -1
	for i in _jobs.size():
		if _jobs[i][0] == k:
			at = i
			break
	if soon and at > 0 and not _jobs[at][4]:
		_jobs.push_front(_jobs.pop_at(at))
	_mx.unlock()
	if not known and at < 0:
		_queue(k, role, outfit, height, false, soon)


# A look queued by prebuild and not started yet is dropped (the Wardrobe closed: its stock looks aren't built
# mid-round for nobody). One a rig waits for stays.
static func unqueue(role: String, outfit: Dictionary, height: float) -> void:
	if sync or _thread == null:
		return
	var k := key(role, Characters.clean_outfit(outfit, role), height)
	_mx.lock()
	for i in range(_jobs.size() - 1, -1, -1):
		if _jobs[i][0] == k and not _jobs[i][4]:
			_jobs.remove_at(i)
	_mx.unlock()


# Is a body of this look ready to hand out at once?
static func is_ready(role: String, outfit: Dictionary, height: float) -> bool:
	if sync:
		return true
	var k := key(role, Characters.clean_outfit(outfit, role), height)
	_mx.lock()
	var n: int = _done.get(k, []).size()
	_mx.unlock()
	return n > 0 and (_seen.has(k) or _settled(k))


static func set_paused(on: bool) -> void:
	_mx.lock()
	paused = on
	_mx.unlock()


# Is the worker between bodies (nothing being built this moment)?
static func idle() -> bool:
	_mx.lock()
	var out := _building == ""
	_mx.unlock()
	return out


# The finished ones that nobody wears yet.
static func unworn() -> Array:
	_mx.lock()
	var out := []
	for k in _done:
		out.append_array(_done[k])
	_mx.unlock()
	return out


# Looks still to build (for the log and tests).
static func busy() -> int:
	_mx.lock()
	var n := _jobs.size() + (1 if _building != "" else 0)
	_mx.unlock()
	return n


# Stops the worker (waits for the body it is on). The game calls this as it closes (Characters.release).
# Stops the worker after the body it is on, without waiting for it (main.close_game waits, while frames still run).
static func wind_down() -> void:
	if _thread == null:
		return
	_mx.lock()
	_stop = true
	_jobs.clear()
	_mx.unlock()
	_sem.post()


# Is the worker still at work (a body part way built)?
static func working() -> bool:
	return _thread != null and _thread.is_started() and _thread.is_alive()


static func stop() -> void:
	if _thread == null:
		return
	_mx.lock()
	_stop = true
	_jobs.clear()
	_mx.unlock()
	_sem.post()
	if _thread.is_started():
		preload("res://scripts/bg_tasks.gd").serve_until(_thread.is_alive)   # (not a blind wait: it hung quitting, Dec 17)
		_thread.wait_to_finish()
	_thread = null
	_mx.lock()
	for k in _done:
		for r in _done[k]:
			if is_instance_valid(r):
				r.free()
	_done.clear()
	# (the warm ones waiting for a quiet menu to be drawn in are nobody's yet: left here, they leaked into the engine's own
	# closing, where every crash dump since Dec 14 stops at a leaked instance)
	for p in _predraw:
		if is_instance_valid(p[0]):
			p[0].free()
	_predraw.clear()
	_stop = false
	_mx.unlock()
	_waiting.clear()


# ---------------- inside ----------------

static func _start() -> void:
	if _thread == null:
		Characters.check_tall()   # (the tables the worker reads, filled here on the main thread)
		_sem = Semaphore.new()
		_thread = Thread.new()
		_thread.start(_run, Thread.PRIORITY_LOW)
	if not is_instance_valid(_poller):
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and tree.root != null:
			_poller = Poller.new()
			_poller.tick = _tick
			_poller.name = "BodyBuilder"
			tree.root.add_child.call_deferred(_poller)


static func _queue(k: String, role: String, outfit: Dictionary, height: float, wanted: bool, front := false) -> void:
	_mx.lock()
	if front:
		_jobs.push_front([k, role, outfit.duplicate(true), height, wanted])
	else:
		_jobs.append([k, role, outfit.duplicate(true), height, wanted])
	_mx.unlock()
	_sem.post()


# After a finished body is handed out: another of that look is built behind it (unless one is on its way).
static func _refill(k: String, role: String, outfit: Dictionary, height: float) -> void:
	_mx.lock()
	var known: bool = not _done.get(k, []).is_empty() or _building == k or _jobs.any(func(j): return j[0] == k)
	_mx.unlock()
	if not known:
		_queue(k, role, outfit, height, false)


static func _take(k: String) -> Node3D:
	_mx.lock()
	var list: Array = _done.get(k, [])
	var rig: Node3D = list.pop_front() if not list.is_empty() else null
	_mx.unlock()
	return rig


static func _put_back(k: String, rig: Node3D) -> void:
	_mx.lock()
	_done.get_or_add(k, []).push_front(rig)
	_mx.unlock()


static func _touch(k: String) -> void:
	_used.erase(k)
	_used.append(k)


# The worker: one look at a time, the ones a rig is waiting for first.
static func _run() -> void:
	var libs := {}   # animation libraries it has built bodies on (a new one: the main thread primes it before the next)
	while true:
		_sem.wait()
		_mx.lock()
		if _stop:
			_mx.unlock()
			return
		if paused:
			_mx.unlock()
			_sem.post()   # (the job is still there: look again in a moment)
			OS.delay_msec(20)
			continue
		var job = null
		for i in _jobs.size():
			if _jobs[i][4]:
				job = _jobs.pop_at(i)
				break
		if job == null and not _jobs.is_empty():
			if Kits.there("plain_first") and PlainFirst.at_it() and not PlainFirst.begun:   # (nobody waits for these, and each would have the graphics driver make all it needs at once, in the middle of a round: later)
				_mx.unlock()
				_sem.post()
				OS.delay_msec(100)
				continue
			job = _jobs.pop_front()
		var warm_one = null
		if job == null and not _in_round and not _warm.is_empty() and _predraw.size() < PREDRAW_MAX:
			warm_one = _warm.pop_front()
		_building = job[0] if job != null else ("(warm)" if warm_one != null else "")
		_mx.unlock()
		if warm_one != null:
			_warm_up(warm_one)
			_mx.lock()
			_building = ""
			_mx.unlock()
			continue
		if job == null:
			continue
		var held := 0
		while _hold and not _stop and held < 2000:   # (the main thread wants the lock for a moment: Characters.prime)
			OS.delay_msec(2)
			held += 2
		var t := Time.get_ticks_usec()
		var rig := Characters.build_unready(job[1], job[2], job[3])
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		built_ms += ms
		built += 1
		if ms > 150.0:
			print("[bodies] built %s %s in %.0f ms (in the background)" % [job[1], job[2].get("head", "?"), ms])
		if rig != null:
			rig.set_meta("bb_built", Time.get_ticks_msec())   # (still only the worker's: not handed over yet)
			rig.set_meta("bb_draws", draws(rig))
		var lib := Characters._library_of(rig)   # (read before it is handed over: it may be gone after)
		var new_lib := lib != null and not libs.has(lib.get_instance_id())
		if new_lib:
			libs[lib.get_instance_id()] = true
		_mx.lock()
		_building = ""
		if rig != null:
			_done.get_or_add(job[0], []).append(rig)
		_mx.unlock()
		if new_lib:
			_hold = true   # (the main thread primes it, then lets go: _prime_new)


# Keeps these looks' pieces on disk, built when the worker has nothing else to do ([role, outfit] each). Main thread.
static func warm(list: Array, height: float) -> void:
	if sync or list.is_empty():
		return
	_start()
	var seen := {}
	var add := []
	for e in list:
		var o: Dictionary = Characters.clean_outfit(e[1], str(e[0]))
		var k := key(str(e[0]), o, height)
		if seen.has(k):
			continue
		seen[k] = true
		add.append([str(e[0]), o, height, k])
	_mx.lock()
	_warm.append_array(add)
	_mx.unlock()
	for i in add.size():
		_sem.post()


# A round is being played (main.gd, every frame): the looks built for later wait till it's over.
static func set_round(on: bool) -> void:
	if on == _in_round:
		return
	_mx.lock()
	_in_round = on
	var n := 0 if on else _warm.size()
	_mx.unlock()
	if _sem != null:
		for i in n:
			_sem.post()   # (the worker used up theirs finding nothing it might do)


# The worker, between two pieces of a look nobody waits for: is there something better to do?
static func _better_to_do() -> bool:
	_mx.lock()
	var out := _in_round or _stop or _jobs.any(func(j): return j[4])
	_mx.unlock()
	if out:
		_gave_way = true
	return out


static func _warm_up(w: Array) -> void:
	var PieceCache = Characters.PieceCache
	# (the first time this reads what is known, run from source every skin's script as well: 0.6 s, 5 s on a busy disk. Not under _mx,
	# which the main thread wants every frame. Dec 26)
	Characters.build_lock.lock()
	PieceCache._read_warm()
	Characters.build_lock.unlock()
	_mx.lock()
	var done: bool = PieceCache.is_warm(w[3])
	_mx.unlock()
	if done:
		return
	var t := Time.get_ticks_usec()
	_gave_way = false
	Characters.yield_build = _better_to_do
	Characters.build_lock.lock()   # (nobody else is at the kept pieces between the look and the letting go)
	var had: Dictionary = PieceCache._scenes.duplicate()
	var rig := Characters.build_unready(w[0], w[1], w[2])
	PieceCache.let_go(had)   # (its pieces are on disk now: read from there if somebody wears it)
	Characters.build_lock.unlock()
	Characters.yield_build = Callable()
	if rig == null and _gave_way:
		_mx.lock()
		_warm.push_front(w)
		_mx.unlock()
		_sem.post()
		return
	if rig != null:
		rig.set_meta("bb_draws", draws(rig))
		_mx.lock()
		_predraw.append([rig, w[3]])   # (the main thread draws it once if it must, then marks the look warm)
		_mx.unlock()
	else:
		_mx.lock()
		PieceCache.set_warm(w[3])
		_mx.unlock()
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	if ms > 150.0:
		# (one line a character: the last 40 looks on the list are your own two in every skin, and the same name 14 and
		# 26 times running looked like a worker that never finished: the Dec 19 logs)
		var who := "%s %s" % [w[0], w[1].get("head", "?")]
		if not _warm_said.has(who):
			_warm_said[who] = true
			print("[bodies] kept the pieces of %s (%.0f ms, in the background)" % [who, ms])


# Every frame on the main thread: finished bodies handed to the rigs waiting for them (a new look once settled).
static func _tick() -> void:
	var t0 := Time.get_ticks_usec()
	_prime_new()
	_tick_inner()
	_tick_predraw()
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	if ms > tick_ms:
		tick_ms = ms
		if ms > 30.0:
			print("[bodies] handing over took %.0f ms" % ms)


# A warm body: freed if every shader it draws was drawn here before, else drawn once, unseen, when the menus are quiet.
static func _tick_predraw() -> void:
	if not _pd_now.is_empty() or Time.get_ticks_msec() < _pd_next:
		return
	_mx.lock()
	var next = _predraw[0] if not _predraw.is_empty() else null
	_mx.unlock()
	if next == null:
		return
	var rig: Node3D = next[0]
	if _all_drawn(rig.get_meta("bb_draws", PackedStringArray(["?"]))):
		_take_predraw()
		rig.free()
		_warm_done(next[1])
		_pd_next = Time.get_ticks_msec() + PREDRAW_GAP_MS
		return
	var now := Time.get_ticks_msec()
	if not predraw_ok or now - last_input_ms < quiet_ms:
		return
	if not Characters.finish(rig, false):
		return   # (the builder holds the animation library: next frame)
	_take_predraw()
	_pd_now = [rig, next[1]]
	_draw_once(rig, next[1])


# In each of the two views: hidden till the background has made its pipelines, then shown a part a frame. (Dec 25: it was shown at once
# and held the menu still for a second or two while they were made.)
static func _draw_once(rig: Node3D, k: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for v: SubViewport in _views().duplicate():
		if rig.get_parent() == null:   # (before any waiting: the game can close meanwhile, and a node left over then crashes it)
			v.get_child(0).add_child(rig)
		else:
			rig.reparent(v.get_child(0), false)
		while is_instance_valid(v) and not v.is_inside_tree():
			await tree.process_frame   # (made this frame: it goes in at its end)
		if not is_instance_valid(rig):
			return
		var since := -1
		while since != _plain_waits():   # (somebody waited behind a loading screen meanwhile, and this view drew nothing (plain_first.gd `rests`): once more from the start)
			since = _plain_waits()
			while is_instance_valid(v) and v.disable_3d:
				await tree.process_frame
			if not is_instance_valid(rig) or not is_instance_valid(v):
				return   # (the game closed)
			FirstDraw.hide(rig)
			v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			await FirstDraw.settle(null, 20000, true)
			for g in FirstDraw.parts(rig) if is_instance_valid(rig) else []:
				if is_instance_valid(g) and since == _plain_waits():
					FirstDraw._show(g)
					await tree.process_frame
			if not is_instance_valid(rig) or not is_instance_valid(v):
				return   # (the game closed)
			await tree.process_frame
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_mark_drawn(rig)
	_warm_done(k)
	rig.queue_free()
	_pd_now = []
	predrawn += 1
	_pd_next = Time.get_ticks_msec() + PREDRAW_GAP_MS


static func _take_predraw() -> void:
	_mx.lock()
	_predraw.pop_front()
	_mx.unlock()
	_sem.post()   # (room for the next warm look)


static func _warm_done(k: String) -> void:
	_mx.lock()
	Characters.PieceCache.set_warm(k)
	_mx.unlock()


# [Wardrobe-like, round-like]: 16 px views, each its own world with a camera on the body. The Wardrobe's preview is
# MSAA 4x, see-through, a sun without shadows; a round draws with the main viewport's MSAA and a shadowed sun.
static func _views() -> Array:
	if not _pd_views.is_empty() and is_instance_valid(_pd_views[0]):
		_pd_views[1].msaa_3d = (Engine.get_main_loop() as SceneTree).root.msaa_3d
		return _pd_views
	_pd_views = []
	var root := (Engine.get_main_loop() as SceneTree).root
	for i in 2:
		var v := SubViewport.new()
		v.name = "FirstDraw%d" % i
		v.size = Vector2i(16, 16)
		v.own_world_3d = true
		v.transparent_bg = i == 0
		v.msaa_3d = Viewport.MSAA_4X if i == 0 else root.msaa_3d
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		FirstDraw.rests(v)
		var stage := Node3D.new()
		v.add_child(stage)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-35, -30, 0)
		sun.shadow_enabled = i == 1
		v.add_child(sun)
		var cam := Camera3D.new()
		cam.position = Vector3(0, 1.0, 3.4)
		cam.fov = 38.0
		v.add_child(cam)
		cam.current = true
		root.add_child.call_deferred(v)
		_pd_views.append(v)
	return _pd_views


# A body built on an animation library no body has been set up on yet: what its set-up would add to that shared
# library is added now (Characters.prime), while the worker waits, so no body waits for the worker later.
static func _prime_new() -> void:
	if not _hold:
		return
	_mx.lock()
	var rigs := []
	for k in _done:
		rigs.append_array(_done[k])
	_mx.unlock()
	for r in rigs:
		if is_instance_valid(r) and Characters.first_on_library(r) and not Characters.prime(r):
			return   # (the builder is still on that body: next frame)
	_hold = false


# Is some of what is drawn still plain (plain_first.gd)? As long as nobody has read that script, nothing is: and nobody reads it for this question
# (the menu's first body stood still for it).
static func _plain_on() -> bool:
	return Kits.there("plain_first") and PlainFirst.busy


static func _plain_waits() -> int:
	return PlainFirst.waits if Kits.there("plain_first") else 0


# Has the first finished body of this look been built settle_ms ago (or is this look already shown this run)?
static func _settled(k: String) -> bool:
	_mx.lock()
	var list: Array = _done.get(k, [])
	var first: Node = list[0] if not list.is_empty() and is_instance_valid(list[0]) else null
	var at: int = int(first.get_meta("bb_built", 0)) if first != null else -1
	var d: PackedStringArray = first.get_meta("bb_draws", PackedStringArray(["?"])) if first != null else PackedStringArray()
	_mx.unlock()
	if at < 0:
		return false
	return (Time.get_ticks_msec() - at >= settle_ms or _all_drawn(d)) and (not _plain_on() or PlainFirst.body_there(first))


# The shaders a body draws (hashes of their code): worked out by the worker as it builds.
static func draws(rig: Node) -> PackedStringArray:
	var out := {}
	for g in rig.find_children("*", "GeometryInstance3D", true, false):
		var mats := [g.material_override, g.material_overlay]
		if g is MeshInstance3D and g.mesh != null:
			for i in g.mesh.get_surface_count():
				mats.append(g.get_surface_override_material(i) if g.get_surface_override_material(i) != null else g.mesh.surface_get_material(i))
		while not mats.is_empty():
			var m = mats.pop_back()
			if m == null:
				continue
			if m is ShaderMaterial:
				out[m.shader.code.md5_text() if m.shader != null else "-"] = true
			else:
				out[m.get_class()] = true
			if m.next_pass != null:
				mats.append(m.next_pass)
	return PackedStringArray(out.keys())


static func _all_drawn(d: PackedStringArray) -> bool:
	if not _drawn_read:
		_drawn_read = true
		if FileAccess.file_exists(DRAWN):
			var lines := FileAccess.get_file_as_string(DRAWN).split("\n", false)
			if _keeps_pipelines() and not lines.is_empty() and lines[0] == _drawn_header():
				for l in lines:
					_drawn[l] = true
			elif _keeps_pipelines():
				DirAccess.remove_absolute(DRAWN)   # (another card, or written before the header: start again)
	if d.is_empty():
		return false
	for x in d:
		if not _drawn.has(x):
			return false
	return true


# A body is on screen: its shaders count as drawn from now on (written to DRAWN now and then).
static func _mark_drawn(rig: Node) -> void:
	if not rig.has_meta("bb_draws"):
		return
	_all_drawn(PackedStringArray())   # (read the file first)
	for x in rig.get_meta("bb_draws"):
		if not _drawn.has(x):
			_drawn[x] = true
			_drawn_new.append(x)
	rig.remove_meta("bb_draws")
	if not _drawn_new.is_empty() and _keeps_pipelines():
		DirAccess.make_dir_recursive_absolute(DRAWN.get_base_dir())
		var fresh := not FileAccess.file_exists(DRAWN)
		var f := FileAccess.open(DRAWN, FileAccess.WRITE if fresh else FileAccess.READ_WRITE)
		if f != null:
			f.seek_end()
			f.store_string(("%s\n" % _drawn_header() if fresh else "") + "\n".join(_drawn_new) + "\n")
			_drawn_new.clear()


# The list of drawn looks only means something where Godot keeps pipelines on disk: the game itself (the render
# tools switch the cache off, headless draws nothing), on this graphics card (cache_guard.gd deletes the list when it
# clears the cache).
static func _keeps_pipelines() -> bool:
	return DisplayServer.get_name() != "headless" and RenderingServer.get_rendering_device() != null \
			and bool(ProjectSettings.get_setting("rendering/rendering_device/pipeline_cache/enable", true))


static func _drawn_header() -> String:
	return "#card " + RenderingServer.get_video_adapter_name()


# (Handing a body over can take 0.1 s, so two that are done at the same time do not share a frame.)
const HAND_OVER_MS := 8

static func _tick_inner() -> void:
	var later := []   # [rig, body] the builder's lock kept from being set up this frame
	var i := 0
	var till := Time.get_ticks_msec() + (HAND_OVER_MS if DisplayServer.get_name() != "headless" else 1 << 40)
	while i < _waiting.size() and Time.get_ticks_msec() < till:
		var p = _waiting[i]
		if not is_instance_valid(p) or str(p.pending) == "":
			_waiting.remove_at(i)
			if not is_instance_valid(p):
				_cancel_one()
			continue
		var k: String = p.pending
		var rig := _take(k) if _seen.has(k) and not _plain_on() or _settled(k) else null
		if rig == null:
			i += 1
			continue
		_waiting.remove_at(i)
		rig.set_meta("bb_key", k)
		_seen[k] = true
		if not _hand_over(p, rig):
			later.append([p, rig])
	for e in later:   # (back in line for the next frame)
		_waiting.push_front(e[0])
		_put_back(str(e[1].get_meta("bb_key")), e[1])
	if Engine.get_process_frames() % 30 == 0:   # (spares are let go half a second later at most)
		_trim()


# A rig takes over its finished body and is set up. False (nothing done) if that needs the builder's lock and the
# builder holds it (the first body on an animation library: Characters.finish).
static func _hand_over(p: Node3D, rig: Node3D) -> bool:
	var k := str(rig.get_meta("bb_key"))
	var first: bool = Characters.first_on_library(rig)
	if first and not Characters.build_lock.try_lock():
		_hold = true   # (the worker waits for it before its next body)
		return false
	rig.remove_meta("bb_key")
	_mark_drawn(rig)
	p.adopt(rig)
	Characters.finish(p)
	if first:
		Characters.build_lock.unlock()
		_hold = false
	p.pending = ""
	p.body_ready.emit()
	var parts := k.split("|", true, 2)
	if parts.size() == 3 and not p.has_meta("bb_no_spare"):
		var o = JSON.parse_string(parts[2])
		if o is Dictionary:
			_refill(k, parts[0], o, float(parts[1]))
	return true


# One wanted build nobody waits for any more (its rig went before it was built): dropped if not started.
static func _cancel_one() -> void:
	var keys := {}
	for p in _waiting:
		if is_instance_valid(p):
			keys[p.pending] = int(keys.get(p.pending, 0)) + 1
	_mx.lock()
	var want := {}
	for j in _jobs:
		if j[4]:
			want[j[0]] = int(want.get(j[0], 0)) + 1
	for k in want:
		if want[k] > int(keys.get(k, 0)):
			for i in range(_jobs.size() - 1, -1, -1):
				if _jobs[i][0] == k and _jobs[i][4]:
					_jobs.remove_at(i)
					break
			break
	_mx.unlock()


# Finished bodies beyond SPARES a look, and KEEP in all (the longest unused first), are let go.
static func _trim() -> void:
	var waiting := {}
	for p in _waiting:
		if is_instance_valid(p):
			waiting[p.pending] = int(waiting.get(p.pending, 0)) + 1
	var gone := []
	_mx.lock()
	var total := 0
	for k in _done:
		var keep: int = SPARES + int(waiting.get(k, 0))
		while (_done[k] as Array).size() > keep:
			gone.append((_done[k] as Array).pop_back())
		total += (_done[k] as Array).size()
	for k in _used.duplicate():
		if total <= KEEP:
			break
		if _done.has(k) and not waiting.has(k):
			total -= (_done[k] as Array).size()
			gone.append_array(_done[k])
			_done.erase(k)
	_mx.unlock()
	for r in gone:
		if is_instance_valid(r):
			r.free()


class Poller extends Node:
	var tick: Callable

	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(_delta: float) -> void:
		if tick.is_valid():
			tick.call()

	func _exit_tree() -> void:
		# (the game closing without Characters.release: the worker must not outlive the scene)
		load("res://scripts/body_builder.gd").stop()
