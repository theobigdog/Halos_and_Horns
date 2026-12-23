# A game that closes, for tests/test_quit.gd (which starts it with HH_CLOSING_LOG=1): properly, or stuck in one of the
# two places a closing game can be stuck in.
#   godot --headless -s res://tests/closing_child.gd -- plain|task|engine
extends SceneTree

const BgTasks = preload("res://scripts/bg_tasks.gd")


static func _for_ever() -> void:
	while true:
		OS.delay_msec(50)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var how := OS.get_cmdline_user_args()[0]
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while not main._settings_loaded:
		await process_frame
	for i in 10:
		await process_frame
	if how == "task":
		BgTasks.add(_for_ever, "never done")   # (main._exit_tree waits for it)
		main.close_game()
	elif how == "engine":
		WorkerThreadPool.add_task(_for_ever, false, "never done, and nobody of ours knows")
	main.close_game()   # ("task": asked twice, so it goes without waiting for the frames)
