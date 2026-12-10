# Keeps what the game leaves in user:// from growing for ever. Called once at start (main._notification, ENTER_TREE);
# does nothing headless (tests and bots never touch these).
#
# 1. Godot's Vulkan pipeline cache (user://vulkan/pipelines.<renderer>.<card>.cache). Godot LOADS the whole file before
#    any script runs, keeps adding every pipeline it ever builds, and saves it all back (every 3 MB of growth and at
#    exit). Nothing is ever dropped, so it only grows (a new release = new shaders), and past 2 GB any new shader
#    crashed Godot silently (Dec 9: 60 such crashes on Ted's PC). Switching it off costs ~38 s of first frames every
#    launch, so it stays on, and over PIPELINE_CAP it is rotated:
#      this run:  the file is deleted and a FOLDER of the same name put in its place. This run keeps the pipelines it
#                 already loaded (no slowdown now), but its saves fail quietly (Godot can't open a folder to write;
#                 checked: no error printed), so the big cache is never written back. (Tested on the 4090 in a scratch
#                 project: 55 MB -> rotated -> the next run started empty and wrote 58 MB, not 55 + 55 + 58.)
#      next run:  Godot finds no file and starts an empty cache (first frames slow once, as on a fresh install); here
#                 the folder is removed straight away, and that run's saves build a fresh, small file.
#    The editor's own file (*.editor.cache) is left alone.
# 2. In the background, at most once a day (TRIM_EVERY): Godot's shader cache (user://shader_cache: one file per shader
#    version, never removed), the Wardrobe's drawn pictures (user://outfit_thumbs), and songs/stems of an old VERSION
#    (user://music_cache, user://band_cache). A file counts as used when it was last read or written (Windows keeps a
#    last-read time, to the hour); one unused for AGE days goes, and over a cap the least recently used go first.
#    Whatever is removed and still wanted is simply made again.
extends RefCounted

const BgTasks = preload("res://scripts/bg_tasks.gd")
const MB := 1024 * 1024
const PIPELINE_CAP := 768 * MB   # (Godot keeps a copy of the whole file in memory all game, and the driver its own:
                                 # measured, a 340 MB cache = +610 MB private memory. 768 MB caps that near 1.4 GB.)
const TRIM_EVERY := 86400
const STAMP := "user://cache_guard.cfg"
# [folder, unused this many days goes, over this many MB..., ...trim down to this many]
const TRIMS := [
	["user://shader_cache", 30, 512, 384],
	["user://outfit_thumbs", 21, 64, 48],
	["user://body_cache", 30, 512, 384],   # (built pieces of characters: piece_cache.gd)
]

static var pipeline_cap := PIPELINE_CAP   # (a test may lower it)


static func on_start() -> void:
	if DisplayServer.get_name() == "headless":
		return
	pipeline()
	trim_later()


# Returns what it did, for the log and the tests: "" (nothing), "rotated <name> <MB>", "fresh <name>".
static func pipeline() -> String:
	if RenderingServer.get_rendering_device() == null:
		return ""   # (Compatibility renderer: no pipeline cache)
	if not bool(ProjectSettings.get_setting("rendering/rendering_device/pipeline_cache/enable", true)):
		return ""   # (the render tools switch it off; leave any rotation for the game)
	var dir := "user://" + RenderingServer.get_current_rendering_driver_name()
	if not DirAccess.dir_exists_absolute(dir):
		return ""
	var did := ""
	for n in DirAccess.get_directories_at(dir):
		if _is_pipeline_cache(n):
			# Last run rotated it: this run began empty. Let this run's saves through.
			DirAccess.remove_absolute(dir.path_join(n))
			did = "fresh " + n
			DirAccess.remove_absolute("user://body_cache/drawn.txt")
			print("[cache] pipeline cache started fresh this run (%s)" % n)
	for n in DirAccess.get_files_at(dir):
		if not _is_pipeline_cache(n):
			continue
		var p := dir.path_join(n)
		var size := FileAccess.get_size(p)
		if size <= pipeline_cap:
			continue
		if DirAccess.remove_absolute(p) != OK:
			continue
		DirAccess.make_dir_absolute(p)
		did = "rotated %s %d" % [n, size / MB]
		DirAccess.remove_absolute("user://body_cache/drawn.txt")   # (body_builder.gd: which looks' pipelines are in it)
		print("[cache] pipeline cache %d MB (over %d): cleared; rebuilt from empty next launch (%s)" % [size / MB, pipeline_cap / MB, n])
	return did


static func _is_pipeline_cache(n: String) -> bool:
	return n.begins_with("pipelines.") and n.ends_with(".cache") and not n.contains(".editor.")


# The trims, on a background task (BgTasks: waited for at Quit), at most once every TRIM_EVERY seconds.
static func trim_later(force := false) -> void:
	var cfg := ConfigFile.new()
	cfg.load(STAMP)
	var now := int(Time.get_unix_time_from_system())
	if not force and now - int(cfg.get_value("trim", "last", 0)) < TRIM_EVERY:
		return
	cfg.set_value("trim", "last", now)
	cfg.save(STAMP)
	# (the versions are read here, on the main thread)
	var versions := {
		"user://music_cache": preload("res://scripts/music.gd").VERSION,
		"user://band_cache": preload("res://scripts/band_music.gd").VERSION,
	}
	BgTasks.add(trim.bind(versions, now), "cache trim")


static func trim(versions: Dictionary, now: int) -> Dictionary:
	var out := {}
	for t in TRIMS:
		out[t[0]] = _trim_lru(t[0], now - int(t[1]) * 86400, int(t[2]) * MB, int(t[3]) * MB)
	for d in versions:
		out[d] = _trim_versions(d, int(versions[d]))
	var parts := []
	for d in out:
		if out[d][0] > 0:
			parts.append("%s %d files %.1f MB" % [d.trim_prefix("user://"), out[d][0], out[d][1] / float(MB)])
	if not parts.is_empty():
		print("[cache] trimmed: " + ", ".join(parts))
	return out


# Every file under `dir`: unused since `before` goes; then, if over `cap` bytes, least recently used first down to
# `keep`. Empty folders go too. Returns [files removed, bytes removed].
static func _trim_lru(dir: String, before: int, cap: int, keep: int) -> Array:
	if not DirAccess.dir_exists_absolute(dir):
		return [0, 0]
	var files := []   # [used, size, path]
	var total := 0
	_walk(dir, files)
	for f in files:
		total += f[1]
	var gone := 0
	var freed := 0
	var left := []
	for f in files:
		if f[0] < before and DirAccess.remove_absolute(f[2]) == OK:
			gone += 1
			freed += f[1]
			total -= f[1]
		else:
			left.append(f)
	if total > cap:
		left.sort_custom(func(a, b): return a[0] < b[0])
		for f in left:
			if total <= keep:
				break
			if DirAccess.remove_absolute(f[2]) == OK:
				gone += 1
				freed += f[1]
				total -= f[1]
	_drop_empty(dir, true)
	return [gone, freed]


static func _walk(dir: String, into: Array) -> void:
	for n in DirAccess.get_files_at(dir):
		var p := dir.path_join(n)
		var used := maxi(FileAccess.get_access_time(p), FileAccess.get_modified_time(p))
		into.append([used, FileAccess.get_size(p), p])
	for n in DirAccess.get_directories_at(dir):
		_walk(dir.path_join(n), into)


static func _drop_empty(dir: String, top: bool) -> bool:
	var empty := DirAccess.get_files_at(dir).is_empty()
	for n in DirAccess.get_directories_at(dir):
		if not _drop_empty(dir.path_join(n), false):
			empty = false
	if empty and not top:
		DirAccess.remove_absolute(dir)
	return empty


# Songs/stems are "<name>_v<N>.wav": any N but the current VERSION is never read again.
static func _trim_versions(dir: String, version: int) -> Array:
	if not DirAccess.dir_exists_absolute(dir):
		return [0, 0]
	var re := RegEx.create_from_string("_v(\\d+)\\.wav$")
	var gone := 0
	var freed := 0
	for n in DirAccess.get_files_at(dir):
		var m := re.search(n)
		if m == null or int(m.get_string(1)) == version:
			continue
		var p := dir.path_join(n)
		var size := FileAccess.get_size(p)
		if DirAccess.remove_absolute(p) == OK:
			gone += 1
			freed += size
	return [gone, freed]
