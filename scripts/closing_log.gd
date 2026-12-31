# How far the game got as it closed (Dec 22: 2 of 14 closes in the audit never ended. The window was gone, the process
# stayed in memory doing nothing, and nothing said where it stood: in a wait of our own, or in the engine's own closing).
#
# Each step is a line in user://closing/<process number>.txt, on the disk before the next one starts, so the file can be
# read while the game hangs and after it was ended in the Task Manager; the same lines are in the log. A line is written
# BEFORE the thing it names, so the last one says what it is in.
#   main.close_game     "asked to close", then "quitting" once frames, tasks and pipelines are done
#   main._exit_tree     before each of the waits that are ours: the background tasks, the body builder
#   Bye (below)         the scene is gone and the scripts are next: the engine waits for its own thread pool here
# WAITING_AT (seconds after a start: an update starts the new game while the old one is still closing) `last_time` tells
# this run's log about any other that got stuck, or ended before its last line.
# Headless runs keep none, unless HH_CLOSING_LOG=1 (tests/test_quit.gd).
extends RefCounted

const DIR := "user://closing"
const LAST := "the scene is gone: the rest is the engine's (its thread pool, the scripts, sound, graphics)"
# (main.close_game, after a first visit to a map: a good end too)
const DRIVER := "only the graphics driver is still at it, with quicker shaders for next time: ending the game"
const WAITING_AT := 60.0
const KEEP := 20                 # files of games that got stuck, at most

static var _path := ""
static var _from := 0            # msec, when it was asked to close


static func on() -> bool:
	return DisplayServer.get_name() != "headless" or OS.get_environment("HH_CLOSING_LOG") == "1"


static func step(what: String) -> void:
	if not on():
		return
	var ms := Time.get_ticks_msec()
	var first := _path == ""
	if first:
		_from = ms
		DirAccess.make_dir_recursive_absolute(DIR)
		_path = ProjectSettings.globalize_path("%s/%d.txt" % [DIR, OS.get_process_id()])
		if Engine.get_main_loop() != null:
			Engine.get_main_loop().set_meta("closing_log", Bye.new())   # (let go of with the scene tree)
	var f := FileAccess.open(_path, FileAccess.WRITE if first else FileAccess.READ_WRITE)
	if f != null:
		f.seek_end()
		f.store_line("%s  +%.1f s  %s" % [Time.get_datetime_string_from_system(false, true), (ms - _from) / 1000.0, what])
		f.close()   # (a file of our own, closed each time: a log line can wait in memory till the next warning)
	print("[closing] ", what)


# Freed with the scene tree, after every node: the last moment a script of ours still runs.
class Bye extends RefCounted:
	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			load("res://scripts/closing_log.gd").step(LAST)


# What earlier games left behind, for this run's log: [the lines said]. Files of games that closed properly go.
static func last_time() -> Array:
	var said := []
	var files := Array(DirAccess.get_files_at(DIR)) if on() and DirAccess.dir_exists_absolute(DIR) else []
	for n: String in files:
		var p := DIR.path_join(n)
		var pid := int(n.get_basename())
		if pid == OS.get_process_id():
			continue   # (an old one's number, now ours: written over when we close)
		var lines := FileAccess.get_file_as_string(p).strip_edges().split("\n")
		var last := lines[-1].strip_edges()
		var there := pid > 0 and OS.is_process_running(pid)
		if not there and (last.ends_with(LAST) or last.ends_with(DRIVER)):
			DirAccess.remove_absolute(p)
			continue
		if last.begins_with("(told)"):
			if not there and files.size() > KEEP:
				DirAccess.remove_absolute(p)
			continue
		said.append("[closing] an earlier game (process %d) %s. Its last step: %s" % [pid,
				"never closed and is still running" if there else "ended before it had closed (it crashed, or was ended by hand)", last])
		push_warning(said[-1])   # (a warning: the log is written out at once)
		if not there:
			var f := FileAccess.open(p, FileAccess.READ_WRITE)
			if f != null:
				f.seek_end()
				f.store_line("(told)")
	return said
