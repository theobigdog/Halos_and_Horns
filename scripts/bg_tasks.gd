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
#   BgTasks.thread(callable)        the same on a thread of its own, for whatever makes meshes (why: there)
#   BgTasks.finish_all()            main._exit_tree: waits for every task added here (reclaims them)
# A task whose owner waits for it itself (music.gd) must NOT come through here as well: a second wait on the same id
# is an "Invalid Task ID" error.
# (No class_name: a new global class needs the editor to rebuild its class cache. Use it through
# `const BgTasks = preload("res://scripts/bg_tasks.gd")`.)
extends RefCounted

static var stopping := false
static var _ids: Array[int] = []
static var _work := {}    # number -> the work itself; the engine is only given the number (_let_go says why)
static var _numbers := {}   # task id -> its number
static var _count := 0
static var _lock := Mutex.new()
static var main_waits := false   # the main thread stands still for a worker: that one may not wait for a frame itself (first_draw.gd turn)
static var running := 0   # threads of the engine's pool at work for us this moment (first_draw.gd looks for the others)


static func count(by: int) -> void:
	_lock.lock()
	running += by
	_lock.unlock()


# Threads that stand still just now till another has done something: their turn in off_main.gd, room with the graphics driver in first_draw.gd. Two of the
# pool are always left to do it: with four processors all could be waiting for pipelines nobody was left to make, and a loading screen never ended (Dec 31).
static var _held := 0

static func hold(on: bool) -> void:
	_lock.lock()
	_held += 1 if on else -1
	_lock.unlock()


static func may_wait() -> bool:
	return _held <= pool_size() - 2


# `first`: before everything of ours and the quicker pipelines, among those a picture waits for.
static func add(work: Callable, description := "", first := false) -> int:
	_lock.lock()
	_count += 1
	var number := _count
	_work[number] = work
	_lock.unlock()
	var id := WorkerThreadPool.add_task(_do.bind(number), first, description)
	_lock.lock()
	_ids.append(id)
	_numbers[id] = number
	_lock.unlock()
	return id


# On a thread of its own, not one of the engine's pool: for whatever makes meshes. One that is made with its materials waits for their pipelines, and a thread
# of the pool that waits is given other work to do meanwhile, as a rule the next of ours. So a map's pieces lay for seconds under something nobody waited
# for, and when what had come on top wanted the very mesh that was being made below it, both stood still for good: the loading screen never ended (Dec 31, two
# starts of three on another map than the last time, with a graphics driver that had nothing of it). A thread of its own just waits.
static var _threads: Array[Thread] = []

static func thread(work: Callable) -> void:
	var t := Thread.new()
	t.start(work)
	var over: Array[Thread] = []
	_lock.lock()
	for i in range(_threads.size() - 1, -1, -1):
		if not _threads[i].is_alive():
			over.append(_threads.pop_at(i))
	_threads.append(t)
	_lock.unlock()
	for o in over:
		o.wait_to_finish()


# A task that does nothing, among the engine's own. Tasks are numbered one after another, so two of these tell which numbers were given out between them
# (first_draw.gd counts the pipelines being made by that). `unmark` it once it is through.
static func mark() -> int:
	var id := WorkerThreadPool.add_task(_nothing, true)
	_lock.lock()
	_ids.append(id)
	_numbers[id] = -1
	_lock.unlock()
	return id


static func unmark(id: int) -> void:
	WorkerThreadPool.wait_for_task_completion(id)
	_lock.lock()
	_ids.erase(id)
	_numbers.erase(id)
	_lock.unlock()


static func _nothing() -> void:
	pass


# Is that task one of those added here?
static func ours(id: int) -> bool:
	_lock.lock()
	var yes := _numbers.has(id)
	_lock.unlock()
	return yes


static func _do(number: int) -> void:
	_lock.lock()
	var work: Callable = _work[number]
	running += 1
	_lock.unlock()
	work.call()
	count(-1)


# The work, and all that it still held, goes here and not together with the engine's task. The engine frees a task while
# it holds the lock of its thread pool, and freeing a shader waits for that shader's pipelines, which takes the same lock.
# When a task was the last to hold a material (what OffMain.run made stays with its task), closing stopped there for good:
# no processor use, its window still there. (Dec 23, from the threads of a game Ted had quit 20 minutes before. Mostly
# after an update, which closes the game while its pipelines are still being made.)
static func _let_go(id: int) -> void:
	_lock.lock()
	var number: int = _numbers.get(id, 0)
	var work = _work.get(number)
	_work.erase(number)
	_numbers.erase(id)
	_lock.unlock()
	work = null   # (now, with neither lock held)


# Wait for (and so free) every task added here. Safe to call more than once; tasks added later are waited for by the
# next call.
static func finish_all() -> void:
	stopping = true
	while true:
		_lock.lock()
		var ids := _ids.duplicate()
		_ids.clear()
		var threads := _threads.duplicate()
		_threads.clear()
		_lock.unlock()
		if ids.is_empty() and threads.is_empty():
			return
		for t: Thread in threads:
			serve_until(t.is_alive)
			t.wait_to_finish()
		for id in ids:
			serve_until(func() -> bool: return not WorkerThreadPool.is_task_completed(id))   # (not a blind wait: below)
			WorkerThreadPool.wait_for_task_completion(id)
			_let_go(id)


# The very last wait (closing_log.gd's Bye: every node is gone): nothing may be left waiting in the queue of the engine's pool, whoever
# asked for it. False if there still is after `most_ms`.
#
# Why (Dec 30; most likely what kept a game on GitHub from ever closing): as it closes the engine waits for each thread of its pool to say that it has nothing
# to do. A thread that looks while a job of low priority still waits for its turn says nothing, goes to sleep, and is never woken to look
# again. Only a third of the threads take such jobs: one of four on a small PC, so there a single one waiting behind another was enough
# (6 of 6 in a small project; a pool of 16 threads needs five at once). main.close_game empties the queue before it quits
# (cache_guard.drained), but one more frame comes after that, and whatever is asked for in it, or as the nodes leave, can still be waiting.
static func empty_queue(most_ms: int) -> bool:
	var until := Time.get_ticks_msec() + most_ms
	var last := -1
	while true:
		# (last in the queue: done, everything before it has at least begun. The engine's own function: nothing of ours stays with it)
		var id := WorkerThreadPool.add_task(OS.get_processor_count)
		serve_until(func() -> bool: return not WorkerThreadPool.is_task_completed(id) and Time.get_ticks_msec() < until)
		if not WorkerThreadPool.is_task_completed(id):
			return false
		WorkerThreadPool.wait_for_task_completion(id)
		if id == last + 1:
			return true   # (the numbers follow each other: nobody asked for anything meanwhile)
		last = id
	return false


# How many tasks added here are still running (the loading screen waits for the startup ones: main._finish_loading).
static func pending() -> int:
	_lock.lock()
	var n := 0
	for id in _ids:
		if not WorkerThreadPool.is_task_completed(id):
			n += 1
	for t in _threads:
		if t.is_alive():
			n += 1
	_lock.unlock()
	return n


# How many threads the engine's pool has: one per processor, unless the project (or an override.cfg beside the game) sets a number.
static func pool_size() -> int:
	var n := int(ProjectSettings.get_setting_with_override("threading/worker_pool/max_threads"))
	return OS.get_processor_count() if n < 0 else maxi(n, 1)   # (0: none, whoever waits does the work)


# (On a worker.) The engine tells nobody when a pipeline is done, only that its pool makes it (first_draw.gd). So: is every thread of that
# pool free, or at work for us? A job for each of them at the same time, each holding its thread for a moment: as many as answer are free.
# `out`: [whether they all are, how many aren't]
static func look_round(out: Array) -> void:
	var n := pool_size()
	var free := {}
	var lock := Mutex.new()
	var ours := running
	var all := WorkerThreadPool.add_group_task(func(_i: int) -> void:
		lock.lock()
		free[OS.get_thread_caller_id()] = true
		lock.unlock()
		OS.delay_msec(10), n, n, true, "a look round the pool")
	WorkerThreadPool.wait_for_group_task_completion(all)
	var busy := n - free.size() - mini(ours, running)
	out[0] = busy <= 0
	if out.size() > 1:
		out[1] = maxi(busy, 0)


# (On a worker of that pool.) Which of these tasks are still waiting or at work? `is_task_completed` says no as well of a number the engine doesn't know: a pipeline's that a picture
# has waited for, a group's. But who wants to wait, from a task of the pool, for an OLDER one that is still at it is turned away at once and told why. `out`: the numbers of those.
# (Of ours only the first is asked: one that ends between the two would be waited for, and so gone for good, and whoever looks every frame whether it is done would do so for ever. Dec 31)
static func who_is_at_it(ids: Array, out: Array) -> void:
	hush(true)
	for id: int in ids:
		if not WorkerThreadPool.is_task_completed(id) and (ours(id) or WorkerThreadPool.wait_for_task_completion(id) == ERR_BUSY):
			out.append(id)
	hush(false)


static func who_since(from: int, till: int, out: Array) -> void:
	who_is_at_it(range(from, till), out)


# (Such a number is an error to the engine.) No errors are printed till `hush(false)`; on any thread.
static var _hushed := 0
static var _said := true

static func hush(on: bool) -> void:
	_lock.lock()
	if on and _hushed == 0:
		_said = Engine.print_error_messages
		Engine.print_error_messages = false
	_hushed += 1 if on else -1
	if _hushed == 0:
		Engine.print_error_messages = _said
	_lock.unlock()


# Waits on the main thread while `busy` says another thread is still at work, answering that thread's questions to the
# RenderingServer meanwhile. (Dec 17, RL: the update screen's "Restarting..." froze for good and only Task Manager
# closed it. A thread's RenderingServer calls that return something are answered by the main thread between frames;
# quitting while the worker was half way through a body left the main thread here waiting for the worker, and the
# worker waiting for the main thread: the game never closed. Any quit could do it, not only the updater's.)
static func serve_until(busy: Callable) -> void:
	var main := OS.get_thread_caller_id() == OS.get_main_thread_id()
	main_waits = main_waits or main
	while busy.call():
		if main:
			RenderingServer.force_sync()
		OS.delay_msec(1)
	if main:
		main_waits = false
