# The pipeline cache file Godot saves too long (and then refuses at the next start) is cut to the size its own header
# gives; any other file is left alone (cache_guard.gd `mend`, Dec 20).
#   godot --headless -s res://tests/test_cache_guard.gd
extends SceneTree

const Guard = preload("res://scripts/cache_guard.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")
const PATH := "user://guard_test.cache"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _file(magic: int, says: int, holds: int) -> PackedByteArray:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_32(magic)
	f.store_32(says)
	while f.get_position() < Guard.HEADER:
		f.store_8(7)
	for i in holds:
		f.store_8(i % 251)
	f.close()
	return FileAccess.get_file_as_bytes(PATH)


func _initialize() -> void:
	var was := _file(Guard.MAGIC, 1000, 1300)
	check(Guard.mend(PATH), "300 bytes too long: mended")
	check(FileAccess.get_file_as_bytes(PATH) == was.slice(0, Guard.HEADER + 1000), "...to what the header says, the rest untouched")
	check(not Guard.mend(PATH), "...once")
	for e in [[Guard.MAGIC, 1000, 1000, "the right length"], [Guard.MAGIC, 1000, 700, "cut short"], [1, 1000, 1300, "some other file"], [Guard.MAGIC, 0, 300, "an empty one"]]:
		was = _file(e[0], e[1], e[2])
		check(not Guard.mend(PATH) and FileAccess.get_file_as_bytes(PATH) == was, "%s: left alone" % e[3])
	DirAccess.remove_absolute(PATH)
	check(not Guard.mend(PATH), "no file: nothing done")
	var t := Time.get_ticks_msec()
	while not Guard.drained() and Time.get_ticks_msec() - t < 5000:
		OS.delay_msec(1)
	check(Time.get_ticks_msec() - t < 5000, "an idle thread pool counts as drained")
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILURES", failures])
	BgTasks.finish_all()   # (as main._exit_tree does: a task never waited for crashes the engine as it closes)
	quit(1 if failures else 0)
