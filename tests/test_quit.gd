# Closing the game never hangs on its own threads (Dec 17, RL: the update screen's "Restarting..." froze and only
# Task Manager closed it). A body part way built on the builder's thread loads models and asks the RenderingServer
# things that only the main loop answers; quit() used to wait for it blind, with the main loop gone, and neither side
# ever moved. Now main.close_game winds the builder and the background tasks down while frames still run, and every
# way out of the game goes through it; a blind wait that is left (BgTasks.finish_all, BodyBuilder.stop) at least
# answers RenderingServer calls (BgTasks.serve_until).
#   godot --headless -s res://tests/test_quit.gd
extends SceneTree

const BgTasks = preload("res://scripts/bg_tasks.gd")
const BodyBuilder = preload("res://scripts/body_builder.gd")
const Characters = preload("res://scripts/characters.gd")
const PieceCache = preload("res://scripts/piece_cache.gd")
const Bodies = preload("res://scripts/bodies.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")
const ClosingLog = preload("res://scripts/closing_log.gd")
const OffMain = preload("res://scripts/off_main.gd")

var failures := 0
var _sh: Shader


func _initialize() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


# Asks the RenderingServer something (an answer from the main thread), as a body's build does.
func _ask(times: int) -> void:
	for i in times:
		_sh.get_shader_uniform_list()


func _all_free(tries: int) -> bool:   # (on a busy PC a thread may be late to answer)
	for i in tries:
		var out := [false]
		var id := BgTasks.add(BgTasks.look_round.bind(out))
		while not WorkerThreadPool.is_task_completed(id):
			await process_frame
		if out[0]:
			return true
	return false


# Needs the thread pool's lock as it is freed, like a shader whose pipelines are still being made.
class Last extends RefCounted:
	static var went := false
	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			WorkerThreadPool.wait_for_task_completion(WorkerThreadPool.add_task(func(): pass))
			went = true


# (a function of its own: a caller still running would keep hold of the task's work)
func _hold_the_last() -> void:
	var held := [Last.new()]
	BgTasks.add(func(): held.size(), "test_quit: the last to hold something")


# A hang must fail the test, not stall it for good.
func _watchdog(limit_ms: int) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < limit_ms:
		OS.delay_msec(50)
		if failures < 0:
			return
	print("FAIL  hung for %d s: a wait on another thread that the main thread never answers" % (limit_ms / 1000))
	OS.crash("test_quit hung")


func _run() -> void:
	var dog := Thread.new()
	dog.start(_watchdog.bind(270000))   # (six real games start and close in here)
	_sh = Shader.new()
	_sh.code = "shader_type spatial;\nuniform float a;\nvoid fragment() { ALBEDO = vec3(a); }\n"

	# a waiting blind would never end here (the thread waits for the main thread): served, it is done at once
	var th := Thread.new()
	th.start(_ask.bind(20))
	var t := Time.get_ticks_msec()
	BgTasks.serve_until(th.is_alive)
	th.wait_to_finish()
	check(Time.get_ticks_msec() - t < 3000, "a thread asking the RenderingServer is answered while the main thread waits (%d ms)" % (Time.get_ticks_msec() - t))

	# the background tasks, waited for when the game closes
	for i in 3:
		BgTasks.add(_ask.bind(10), "test_quit")
	t = Time.get_ticks_msec()
	BgTasks.finish_all()
	BgTasks.stopping = false
	check(Time.get_ticks_msec() - t < 3000, "BgTasks.finish_all answers its tasks' RenderingServer calls (%d ms)" % (Time.get_ticks_msec() - t))

	# ...and what has a thread of its own because it makes meshes (Dec 31: in the engine's pool a map waited for itself, for good)
	for i in 3:
		BgTasks.thread(_ask.bind(10))
	check(BgTasks.pending() > 0, "work with a thread of its own counts as still at it")
	t = Time.get_ticks_msec()
	BgTasks.finish_all()
	BgTasks.stopping = false
	check(BgTasks.pending() == 0 and BgTasks._threads.is_empty() and Time.get_ticks_msec() - t < 3000, "...and is answered and waited for as well (%d ms)" % (Time.get_ticks_msec() - t))
	var pool = await OffMain.run(func(): return WorkerThreadPool.get_caller_task_id(), "", true)
	check(pool == -1, "a map's pieces aren't made in the engine's pool, where whoever waits is given other work meanwhile (%s)" % pool)

	# an effect waiting for its quiet moment to be drawn ahead is in the scene already (Dec 25: closing meanwhile left it over)
	var fx: GDScript = load("res://scripts/fx_warmup.gd")
	fx._view = SubViewport.new()
	fx._cam = Camera3D.new()
	fx._view.add_child(fx._cam)
	root.add_child(fx._view)
	var dot := MeshInstance3D.new()
	fx._one(dot, 1000000)
	check(dot.is_inside_tree(), "an effect that waits to be drawn ahead is in the scene, not left over when the game closes")
	fx._view.free()

	# what a task was the last to hold is let go of with the pool's lock free (Dec 23: it hung here for good)
	_hold_the_last()
	BgTasks.finish_all()
	BgTasks.stopping = false
	check(Last.went and BgTasks._work.is_empty(), "what a task was the last to hold goes without a hang")

	# the last wait of all: whatever still waits in the engine's pool, and whoever asked for it
	for i in 2 * BgTasks.pool_size():
		WorkerThreadPool.add_task(OS.delay_msec.bind(30))
	check(not BgTasks.empty_queue(1), "a queue that isn't empty in time is told apart")
	check(BgTasks.empty_queue(20000), "and then it empties")

	# the body builder's worker wound down half way through a body, frames still running (main.close_game)
	PieceCache.use_shipped = false
	PieceCache.dir = "user://body_cache_test_quit/"   # (never the game's own: wiped, so the body loads and builds its pieces)
	_wipe()
	Characters.check_tall()
	BodyBuilder.sync = false
	for team in ["angel", "demon"]:
		BodyBuilder.prebuild(team, Characters.default_outfit(team), Bodies.BODY_HEIGHT)
	t = Time.get_ticks_msec()
	while str(BodyBuilder._building) == "" and Time.get_ticks_msec() - t < 20000:
		OS.delay_msec(1)
	check(str(BodyBuilder._building) != "", "the worker is building a body")
	BodyBuilder.wind_down()
	t = Time.get_ticks_msec()
	while BodyBuilder.working() and Time.get_ticks_msec() - t < 30000:
		await process_frame
	check(not BodyBuilder.working(), "wound down with frames running, the worker stops after its body (%d ms)" % (Time.get_ticks_msec() - t))
	t = Time.get_ticks_msec()
	BodyBuilder.stop()
	check(Time.get_ticks_msec() - t < 2000, "then stopping it is at once (%d ms)" % (Time.get_ticks_msec() - t))

	# warm bodies still waiting to be drawn once: nobody's yet, so stopping frees them
	BodyBuilder.prebuild("angel", Characters.default_outfit("angel"), Bodies.BODY_HEIGHT)   # (the worker is back)
	var warm := Node3D.new()
	warm.add_child(MeshInstance3D.new())
	BodyBuilder._mx.lock()
	BodyBuilder._predraw.append([warm, "test"])
	BodyBuilder._mx.unlock()
	BodyBuilder.wind_down()
	t = Time.get_ticks_msec()
	while BodyBuilder.working() and Time.get_ticks_msec() - t < 30000:
		await process_frame
	BodyBuilder.stop()
	check(not is_instance_valid(warm) and BodyBuilder._predraw.is_empty(), "a warm body waiting to be drawn is freed when the builder stops")

	# the job that waits for the pipelines: known to BgTasks, so that quitting collects it
	BgTasks.finish_all()
	BgTasks.stopping = false
	var before := BgTasks._ids.size()
	await FirstDraw.settle(null)
	check(BgTasks._ids.size() == before + 1, "the job that waits for the pipelines is one BgTasks collects")
	# (and the look round that tells whether the engine is still making any)
	var theirs := WorkerThreadPool.add_task(func(): OS.delay_msec(400), true)
	BgTasks.add(func(): OS.delay_msec(300))
	check(not await _all_free(1), "a thread of the pool at work for the engine is noticed")
	WorkerThreadPool.wait_for_task_completion(theirs)
	BgTasks.add(func(): OS.delay_msec(600))
	check(await _all_free(10), "one at work for us is not taken for that")
	await _small_pool()
	BgTasks.finish_all()
	BgTasks.stopping = false
	var direct := []
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd") and f not in ["bg_tasks.gd", "music.gd"]:   # (music.gd waits for its own)
			for l in FileAccess.get_file_as_string("res://scripts/" + f).split("\n"):
				if l.contains("WorkerThreadPool.add_") and not l.strip_edges().begins_with("#"):
					direct.append(f)
	check(direct.is_empty(), "no background task that quitting doesn't know of%s" % ("" if direct.is_empty() else ": " + ", ".join(direct)))

	await _closing()
	await _nothing_left()

	# every way out of the game goes through main.close_game
	var plain := []
	for f in DirAccess.get_files_at("res://scripts"):
		if not f.ends_with(".gd"):
			continue
		var lines := FileAccess.get_file_as_string("res://scripts/" + f).split("\n")
		var fn := ""
		for i in lines.size():
			var l := lines[i].strip_edges()
			if lines[i].begins_with("func ") or lines[i].begins_with("static func "):
				fn = lines[i]
			if l.begins_with("#") or not l.contains(".quit("):
				continue
			if (f == "main.gd" and fn.begins_with("func close_game")) or (f == "updater.gd" and lines[i - 1].strip_edges() == "else:"):
				continue
			plain.append("%s:%d" % [f, i + 1])
	check(plain.is_empty(), "no plain quit() outside main.close_game%s" % ("" if plain.is_empty() else ": " + ", ".join(plain)))
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd").replace("\r\n", "\n")
	check(main_src.contains("set_auto_accept_quit(false)") and main_src.contains("if what == NOTIFICATION_WM_CLOSE_REQUEST:\n\t\tclose_game()"),
			"the window's X goes through main.close_game")
	Characters.release()
	_wipe()
	failures = -failures - 1   # (lets the watchdog go)
	dog.wait_to_finish()
	failures = -failures - 1
	print("test_quit: %s" % ("all passed" if failures == 0 else "%d FAILED" % failures))
	quit(1 if failures > 0 else 0)


# With fewer threads than processors in the engine's pool (threading/worker_pool/max_threads) the look round must still say when all of
# them are free (Dec 28: it asked for as many as the PC has processors, never got them, and every wait for the pipelines ran to its limit).
# How many there are is settled as the engine starts: so a little project of its own, with nothing in it but that number and bg_tasks.gd.
const SMALL := 3

func _small_pool() -> void:
	var dir := "user://test_quit_pool/"
	DirAccess.make_dir_recursive_absolute(dir)
	var files := {"project.godot": "config_version=5\n\n[threading]\n\nworker_pool/max_threads=%d\n" % SMALL,
			"bg_tasks.gd": FileAccess.get_file_as_string("res://scripts/bg_tasks.gd"), "pool_child.gd": FileAccess.get_file_as_string("res://tests/pool_child.gd")}
	for n in files:
		var f := FileAccess.open(dir + n, FileAccess.WRITE)
		f.store_string(files[n])
		f.close()
	var to := ProjectSettings.globalize_path(dir + "said.txt")
	DirAccess.remove_absolute(to)
	var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path(dir), "-s", "res://pool_child.gd", "--", to])
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 30000 and OS.is_process_running(pid):
		await create_timer(0.1, true, false, true).timeout
	if OS.is_process_running(pid):
		OS.kill(pid)
	var said = JSON.parse_string(FileAccess.get_file_as_string(to)) if FileAccess.file_exists(to) else null
	check(said is Dictionary and said["threads"] == SMALL and said["size"] == SMALL, "a pool of %d threads is known to be that big (%s)" % [SMALL, said])
	check(said is Dictionary and said["free"] and not said["busy"], "...and found free when it is, and not when it isn't")
	DirAccess.remove_absolute(to)
	for n in files:
		DirAccess.remove_absolute(dir + n)


# The closing log (closing_log.gd) says where a game that never closes stands: in a wait of ours, or in the engine's
# closing. Five real games: one closes, one does though jobs still wait in the engine's pool as its last node leaves (Dec 30: that one never
# did), one is ended there because they take too long, and two are stuck for good in one of the two. Only who closes properly notes what was
# drawn: the engine saves the pipelines after that, and whatever is noted without them stands the next start still.
func _closing() -> void:
	if DirAccess.dir_exists_absolute(ClosingLog.DIR):
		for f in DirAccess.get_files_at(ClosingLog.DIR):
			DirAccess.remove_absolute(ClosingLog.DIR.path_join(f))
	OS.set_environment("HH_CLOSING_LOG", "1")
	var pids := {}
	for how in ["plain", "queue", "driver", "task", "engine"]:
		DirAccess.remove_absolute("user://test_quit_looks_%s.bin" % how)
		pids[how] = OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
				"-s", "res://tests/closing_child.gd", "--", how])
	var ends := {"plain": ClosingLog.LAST, "queue": ClosingLog.LAST, "driver": ClosingLog.DRIVER, "task": "waiting for the background tasks (1 still at it)", "engine": ClosingLog.LAST}
	var last := {}
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 60000 and (last.size() < 5 or ["plain", "queue", "driver"].any(func(how): return OS.is_process_running(pids[how]))):
		await create_timer(0.2, true, false, true).timeout
		for how in pids:
			var p := ClosingLog.DIR.path_join("%d.txt" % pids[how])
			var lines := FileAccess.get_file_as_string(p).strip_edges() if FileAccess.file_exists(p) else ""
			if lines.ends_with(ends[how]):
				last[how] = lines
	await create_timer(3.0, true, false, true).timeout   # (time to move on, if it could)
	for how in pids:
		var p := ClosingLog.DIR.path_join("%d.txt" % pids[how])
		var lines := FileAccess.get_file_as_string(p).strip_edges() if FileAccess.file_exists(p) else "(nothing)"
		check(lines.ends_with(ends[how]) and OS.is_process_running(pids[how]) == (how in ["task", "engine"]), "a game that %s: the last line says so (%s)" % [
				{"plain": "closes", "queue": "closes with jobs left in the engine's pool", "driver": "is ended because they take too long", "task": "never closes for a task of ours", "engine": "never closes in the engine"}[how], lines.get_slice("\n", lines.count("\n"))])
	var noted := pids.keys().filter(func(how): return FileAccess.file_exists("user://test_quit_looks_%s.bin" % how))
	check("plain" in noted and "queue" in noted and not "driver" in noted and not "task" in noted, "what was drawn is noted by those that closed by themselves, and by nobody who was ended (%s)" % [noted])
	for how in pids:
		DirAccess.remove_absolute("user://test_quit_looks_%s.bin" % how)
	var said := ClosingLog.last_time()
	check(said.size() == 2 and said.all(func(s): return s.contains("still running")), "the next game's log says which two are still there (%d)" % said.size())
	for how in pids:
		if OS.is_process_running(pids[how]):
			OS.kill(pids[how])
	check(ClosingLog.last_time().size() <= 2 and not FileAccess.file_exists(ClosingLog.DIR.path_join("%d.txt" % pids["plain"])), "the file of the one that closed is gone")
	OS.set_environment("HH_CLOSING_LOG", "")


# A node nobody frees crashes the released game at the very end of closing (main._free_unplaced says why). The debug engine
# only warns, so it is the nodes left over that are counted.
func _nothing_left() -> void:
	var one := Node3D.new()
	var two := [Node3D.new(), Node3D.new()]
	OffMain._made = {1: [one], 2: [two], 3: []}
	OffMain.let_go()
	check(not is_instance_valid(one) and not is_instance_valid(two[0]) and not is_instance_valid(two[1]) and OffMain._made.is_empty(),
			"what a worker made and nobody came for is freed")
	var to := ProjectSettings.globalize_path("user://test_quit_left.txt")
	DirAccess.remove_absolute(to)
	var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"-s", "res://tests/closing_child.gd", "--", "making", to])
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 90000 and OS.is_process_running(pid):
		await create_timer(0.2, true, false, true).timeout
	var said := FileAccess.get_file_as_string(to) if FileAccess.file_exists(to) else "(it never closed)"
	check(said.contains(" made, 0 left") and not said.begins_with("0 made"), "closed with its map half made, the game leaves no node behind (%s)" % said)
	if OS.is_process_running(pid):
		OS.kill(pid)
	DirAccess.remove_absolute(to)


func _wipe() -> void:
	PieceCache.forget()
	var d := DirAccess.open(PieceCache.dir)
	if d != null:
		for f in d.get_files():
			d.remove(f)
