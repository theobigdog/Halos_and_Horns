# A little game whose thread pool is smaller than the PC, for tests/test_quit.gd (_small_pool copies this and bg_tasks.gd into a project of
# their own and starts it): how many threads there are, and what the look round the pool says with all of them free and with one at work.
#   godot --headless --path <that project> -s res://pool_child.gd -- <where to write>
extends SceneTree

var BgTasks: GDScript = load("res://bg_tasks.gd")   # (only there in that project)


func _initialize() -> void:
	_run.call_deferred()


func _look(tries: int) -> bool:
	for i in tries:
		var out := [false]
		var id: int = BgTasks.add(BgTasks.look_round.bind(out))
		while not WorkerThreadPool.is_task_completed(id):
			await process_frame
		if out[0]:
			return true
	return false


func _run() -> void:
	var ids := {}
	var lock := Mutex.new()
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(_i: int) -> void:
		lock.lock()
		ids[OS.get_thread_caller_id()] = true
		lock.unlock()
		OS.delay_msec(5), 64, 64, true))
	ids.erase(OS.get_main_thread_id())
	var said := {"threads": ids.size(), "size": BgTasks.pool_size(), "free": await _look(20)}
	var theirs := WorkerThreadPool.add_task(func(): OS.delay_msec(400), true)
	said["busy"] = await _look(1)
	WorkerThreadPool.wait_for_task_completion(theirs)
	BgTasks.finish_all()
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(said))
	f.close()
	quit()
