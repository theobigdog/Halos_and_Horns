# A game that closes, for tests/test_quit.gd (which starts it with HH_CLOSING_LOG=1): properly, or stuck in one of the
# two places a closing game can be stuck in.
#   godot --headless -s res://tests/closing_child.gd -- plain|task|engine
# For tests/test_creative_saves.gd: closed in Creative with a block just added to that map file (or to a new map of that
# name), or in Test play after that.
#   ... -- creative|testplay <map file or name>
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
	if how in ["creative", "testplay"]:
		var what := OS.get_cmdline_user_args()[1]
		main.open_editor()
		if what.ends_with(".json"):
			main.editor.open(what)
		else:
			main.editor.set_setting("name", what)
		main.editor.place("block", Vector3(5, 0, 5))
		if how == "testplay":
			main.editor.test_play()
		for i in 10:
			await process_frame
	if how == "task":
		BgTasks.add(_for_ever, "never done")   # (main._exit_tree waits for it)
		main.close_game()
	elif how == "engine":
		WorkerThreadPool.add_task(_for_ever, false, "never done, and nobody of ours knows")
	main.close_game()   # ("task": asked twice, so it goes without waiting for the frames)
