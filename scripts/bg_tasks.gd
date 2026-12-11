# Background work that runs GDScript (sound synthesis, warm-ups, building) goes through here instead of straight to
# WorkerThreadPool.add_task, so the game can wait for all of it before it closes.
#
# Why (Dec 9, the crash on every Quit: ntdll access violation, ~90 in the Windows log since Nov 26): a task that is
# never waited for keeps its Callable until the ENGINE's own shutdown frees the pool, after GDScript itself is gone.
# A lambda holds its script, so freeing it then runs ~GDScript with no GDScript language left: a null lock, a crash,
# and the log's last lines never written. (Reproduced headless: WorkerThreadPool.add_task(func(): ...) without a
# wait, then quit(): exit 139 every time; the same through BgTasks.add + finish_all(): exit 0. A task still RUNNING
# GDScript as the engine shuts down crashes the same way.) Headless runs never started those tasks, so the tests
# never saw it.
#
#   BgTasks.add(callable, "what")   instead of WorkerThreadPool.add_task(callable, false, "what")
#   BgTasks.stopping                true once the game is closing: long loops may check it and stop early
#   BgTasks.finish_all()            main._exit_tree: waits for every task added here (reclaims them)
# A task whose owner waits for it itself (music.gd) must NOT come through here as well: a second wait on the same id
# is an "Invalid Task ID" error.
# (No class_name: a new global class needs the editor to rebuild its class cache. Use it through
# `const BgTasks = preload("res://scripts/bg_tasks.gd")`.)
extends RefCounted

static var stopping := false
static var _ids: Array[int] = []
static var _lock := Mutex.new()


static func add(work: Callable, description := "") -> int:
	var id := WorkerThreadPool.add_task(work, false, description)
	_lock.lock()
	_ids.append(id)
	_lock.unlock()
	return id


# Wait for (and so free) every task added here. Safe to call more than once; tasks added later are waited for by the
# next call.
static func finish_all() -> void:
	stopping = true
	while true:
		_lock.lock()
		var ids := _ids.duplicate()
		_ids.clear()
		_lock.unlock()
		if ids.is_empty():
			return
		for id in ids:
			WorkerThreadPool.wait_for_task_completion(id)


# How many tasks added here are still running (the loading screen waits for the startup ones: main._finish_loading).
static func pending() -> int:
	_lock.lock()
	var n := 0
	for id in _ids:
		if not WorkerThreadPool.is_task_completed(id):
			n += 1
	_lock.unlock()
	return n
