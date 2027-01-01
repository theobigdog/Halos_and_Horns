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
#    version, never removed), the Wardrobe's drawn pictures (user://outfit_thumbs), songs of an old VERSION
#    (user://music_cache), and all of user://band_cache (the band's stems were made there until Dec 21; now they ship
#    with the game). A file counts as used when it was last read or written (Windows keeps a
#    last-read time, to the hour); one unused for AGE days goes, and over a cap the least recently used go first.
#    Whatever is removed and still wanted is simply made again.
# 3. Two faults in how Godot 4.7.2 saves that pipeline cache (Dec 20; found in its source, both seen here):
#    - It asks the driver how big the cache is, then for the data. With pipelines still being made in between, the data
#      comes out shorter, yet the whole buffer is written, its header giving the true size: the next start finds the two
#      differ, throws the cache away ("Invalid Vulkan pipelines cache header", only with --verbose) and makes every
#      pipeline again (10-17 s of frozen frames). mend() cuts such a file to the size its header gives.
#    - Closing while a save is under way hangs for good: the engine waits for the save holding the lock the save needs.
#      closing() starts no more saves (the last one is made as the engine shuts down); main.close_game lets one end.
#    And one in its thread pool: at exit it waits for every pool thread to say it is idle, but a thread that looked while
#    low-priority work was queued (pipelines being made in the background, just after a start or a new map) never looks
#    again: the game's window was gone and its process stayed for ever. drained() is what close_game waits for.
extends RefCounted

const BgTasks = preload("res://scripts/bg_tasks.gd")
const MB := 1024 * 1024
const PIPELINE_CAP := 512 * MB   # (Godot keeps a copy of the whole file in memory all game, and the driver its own:
                                 # measured, a 340 MB cache = +610 MB private memory. And every start hands all of it to
                                 # the driver before our first line: 0.9 s for a GB. Every map of the game on High and then
                                 # on Medium makes 450 MB; the rest is what older versions drew. Dec 31, it was 768.)
const TRIM_EVERY := 86400
const STAMP := "user://cache_guard.cfg"
# [folder, unused this many days goes, over this many MB..., ...trim down to this many]
const TRIMS := [
	["user://shader_cache", 30, 512, 384],
	["user://outfit_thumbs", 21, 64, 48],
	["user://body_cache", 30, 512, 384],   # (built pieces of characters: piece_cache.gd)
	["user://map_cache", 30, 768, 576],    # (the slow parts of map pieces: map_cache.gd. Battleground's are 160 MB.)
]

static var pipeline_cap := PIPELINE_CAP   # (a test may lower it)


static func on_start() -> void:
	if DisplayServer.get_name() == "headless":
		return
	pipeline()
	_fresh()
	trim_later()


# Did this run start with the last one's pipelines? Not if Godot found no file, or one it wouldn't take, or if every shader is put into the driver's words in
# another way than last time (another Godot, shader_pack.gd), or if the graphics card has another driver now: first_draw.gd goes carefully then. If only the game is another version (`fresh`), most
# of what it draws is what the last one drew, and first_draw.gd knows which.
static func _fresh() -> void:
	var game := "%s %d" % [ProjectSettings.get_setting("application/config/version", ""), FileAccess.get_modified_time(OS.get_executable_path())]
	var cfg := ConfigFile.new()
	cfg.load(STAMP)
	var new := str(cfg.get_value("game", "version", "")) != game
	if new:
		cfg.set_value("game", "version", game)
		cfg.save(STAMP)
	var good := false
	var dir := "user://" + RenderingServer.get_current_rendering_driver_name()
	if DirAccess.dir_exists_absolute(dir):
		for n in DirAccess.get_files_at(dir):
			if _is_pipeline_cache(n):
				var f := FileAccess.open(dir.path_join(n), FileAccess.READ)
				good = good or f != null and f.get_length() > 8 * MB and f.get_32() == MAGIC and f.get_32() + HEADER == f.get_length()
	var FirstDraw := preload("res://scripts/first_draw.gd")
	FirstDraw.how = preload("res://scripts/shader_pack.gd").how()
	var card := RenderingServer.get_rendering_device()
	var made := ("%s %s %s" % [Engine.get_version_info()["string"], FirstDraw.how, card.get_device_pipeline_cache_uuid() if card != null else ""]).strip_edges()
	if str(cfg.get_value("game", "shaders", "")) != made:
		cfg.set_value("game", "shaders", made)
		cfg.save(STAMP)
		good = false
	FirstDraw.fresh = new or not good
	FirstDraw.bare = not good
	if FirstDraw.fresh:
		FirstDraw.forget_shown()
	if FirstDraw.bare:
		FirstDraw.forget_looks()
		FirstDraw.watch(true)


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


const SAVE_SETTING := "rendering/rendering_device/pipeline_cache/save_chunk_size_mb"   # (read at every save)
const SAVE_SOON_MS := 1500        # (one or two saves: another only begins once the last is written)
const HEADER := 48                # bytes before the driver's own data; the data's size is the second number in it
const MAGIC := 869
static var _look_at := 0          # msec
static var _seen := {}            # path -> modified time already looked at
static var _asked := 0            # pipelines asked for so far...
static var _asked_ms := -100000   # ...and when that last went up


# What the driver has made so far is saved as the next one is done. (A map's are all made: the quicker versions the engine makes from here on are hundreds more,
# and a save asked for behind those waits minutes for its turn. Who closed the game before that had a good part of them made again at the next start.)
static var _save_till := 0
static var _save_was := 0.0

static func save_soon() -> void:
	if _save_till > 0 or BgTasks.stopping:
		return
	_save_was = float(ProjectSettings.get_setting(SAVE_SETTING, 32.0))
	_save_till = Time.get_ticks_msec() + SAVE_SOON_MS
	ProjectSettings.set_setting(SAVE_SETTING, 0.0)


# Every frame (main._process): once a second, is there a newly saved pipeline cache to mend?
static func tick() -> void:
	var now := Time.get_ticks_msec()
	if _save_till > 0 and now > _save_till and not BgTasks.stopping:
		_save_till = 0
		ProjectSettings.set_setting(SAVE_SETTING, _save_was)
	if now < _look_at or DisplayServer.get_name() == "headless":
		return
	var first := _look_at == 0
	_look_at = now + 1000
	_count(now)
	var dir := "user://" + RenderingServer.get_current_rendering_driver_name()
	if not DirAccess.dir_exists_absolute(dir):   # (a new player's first minute)
		return
	for n in DirAccess.get_files_at(dir):
		if _is_pipeline_cache(n):
			var p := dir.path_join(n)
			var at := FileAccess.get_modified_time(p)
			if at != _seen.get(p, 0) and Time.get_unix_time_from_system() - at > 2.0:   # (not one still being written)
				_seen[p] = at
				if mend(p):
					_seen[p] = FileAccess.get_modified_time(p)
				if not first:   # (saved in this run: what was drawn till now is in it)
					preload("res://scripts/first_draw.gd").keep_looks()


static func _count(now: int) -> void:
	var n := 0
	for m in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
			Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += int(Performance.get_monitor(m))
	if n != _asked:
		_asked = n
		_asked_ms = now


# Did Godot save the pipeline cache in the last so many seconds? (All of it is copied out of the driver for that, 820 MB after one
# evening, and nothing can be drawn meanwhile: standstill.gd says so.)
static func saved_within(secs: float) -> bool:
	return saved_since(Time.get_unix_time_from_system() - secs)


static func saved_since(at: float) -> bool:
	var dir := "user://" + RenderingServer.get_current_rendering_driver_name()
	for n in DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray():
		if _is_pipeline_cache(n) and FileAccess.get_modified_time(dir.path_join(n)) >= at:
			return true
	return false


# A saved cache longer than its header says is cut to that size. True if it was.
static func mend(p: String) -> bool:
	var f := FileAccess.open(p, FileAccess.READ_WRITE)
	if f == null or f.get_length() <= HEADER or f.get_32() != MAGIC:
		return false
	var want := HEADER + f.get_32()
	if want <= HEADER or want >= f.get_length():
		return false
	var was := f.get_length()
	if f.resize(want) != OK:
		return false
	print("[cache] pipeline cache mended (%d bytes too long)" % (was - want))
	return true


# The game is closing: no new save of the pipeline cache starts from here on. Returns how long (msec) to wait for one
# that may be under way: none if no pipeline was made lately.
static func closing() -> int:
	if DisplayServer.get_name() == "headless" or RenderingServer.get_rendering_device() == null:
		return 0
	var now := Time.get_ticks_msec()
	_count(now)
	var FirstDraw := preload("res://scripts/first_draw.gd")
	if saved_since(FirstDraw.noted_at):   # (else what was drawn since would be taken for known at the next start, with its pipelines lost)
		FirstDraw.keep_looks()
	ProjectSettings.set_setting(SAVE_SETTING, 1000000.0)
	RenderingServer.render_loop_enabled = false   # (hardly anything is drawn, so few pipelines are asked for. Not none:
	# with something still to upload or free the engine draws all the same, after quit() too. drained and BgTasks.empty_queue)
	return 1500 if now - _asked_ms < 20000 else 0


# Is nothing left waiting in the engine's thread pool? A last low-priority task goes in at the back of the queue: once it
# has run, everything before it has at least started; and no new pipeline was asked for meanwhile, or it starts over.
static var _last := -1
static var _asked_then := 0
static var _quiet := 0


static func waits() -> bool:   # (is one of BgTasks' the one it waits for?)
	return _last != -1


static func drained() -> bool:
	_count(Time.get_ticks_msec())
	if _last == -1:
		_asked_then = _asked
		_last = BgTasks.add(func(): pass, "last one out")   # (which waits for it, should the game be told to go at once)
		return false
	if not WorkerThreadPool.is_task_completed(_last):
		return false
	_last = -1
	_quiet = _quiet + 1 if _asked == _asked_then else 0
	return _quiet >= 3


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
		"user://band_cache": 0,   # (every version of them)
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
