# Shaders made ahead of time (Dec 25). The engine reads a shader's whole text through when it is first made, 10-30 ms for one of
# ours, and a map and its round's props ask for some two hundred, one after another, on the one worker that builds them: about
# three of the ten seconds a warm start took. The texts asked for up to the last start's round are kept, and the next start makes
# those shaders on a task of its own while the game's scripts are still being read: it needs nothing but the texts.
#
#   sh = load("res://scripts/shader_ahead.gd").of(CODE)     instead of     sh = Shader.new()  and  sh.code = CODE
#
# Each one is handed out once, so whoever asks has a shader that nobody else holds, as if just made. A text that isn't there (another
# map, an update, a first start) is made on the spot, as before.
extends RefCounted

const BgTasks = preload("res://scripts/bg_tasks.gd")
const FILE := "user://map_cache/shaders.ahead"
const MOST := 600              # texts kept, at the most

static var _left := []         # texts whose shader is still to be made, the last one first
static var _made := {}         # text -> its shader, not asked for yet
static var _asked := {}        # texts asked for in this run, till `note`
static var _noting := false
static var _at := false        # a task is at it
static var _go := true         # not while the menu is up: it came to 7 frames a second
static var _quick := false     # behind the loading screen somebody waits at
static var _lock := Mutex.new()   # for all of these


static func of(code: String) -> Shader:
	_lock.lock()
	var sh: Shader = _made.get(code)
	_made.erase(code)
	if _noting and _asked.size() < MOST:
		_asked[code] = true
	_lock.unlock()
	if sh == null:
		if paced:
			_let_a_frame_by()
		sh = Shader.new()
		sh.code = code
	return sh


# For a worker that makes many materials in one go (fx_warmup.gd `_draw_rest`): before each new shader it lets the main thread finish a
# frame. The engine reads every new material before it draws, waiting for its shader, and one that comes meanwhile it reads as well: with
# a worker adding some 160 as quickly as it could, that one frame went on till the worker had no more (6 s, Dec 31).
static var paced := false
const FRAME_MOST_MS := 1000   # (the main thread may be waiting for the worker itself)

static func _let_a_frame_by() -> void:
	if OS.get_thread_caller_id() == OS.get_main_thread_id():
		return
	var frame := Engine.get_process_frames()
	var till := Time.get_ticks_msec() + FRAME_MOST_MS
	while Engine.get_process_frames() == frame and Time.get_ticks_msec() < till:
		OS.delay_msec(1)


# As the game starts (boot.gd), never in a headless run. (Godot gives such tasks about a third of the processors: with fewer than 8
# this one would keep everybody else's waiting.)
static func start() -> void:
	_noting = true
	if FileAccess.file_exists(FILE) and OS.get_processor_count() >= 8:
		_at = true
		BgTasks.add(_make, "shaders ahead")


# main.gd: the menu is up (a rest), or a loading screen is (on with it, quicker).
static func go(on: bool) -> void:
	_lock.lock()
	_go = on
	_quick = on
	var again := on and not _at and not _left.is_empty()
	_at = _at or again
	_lock.unlock()
	if again:
		BgTasks.add(_make, "shaders ahead")


static func _make() -> void:
	if _left.is_empty():
		_read()
	while true:
		_lock.lock()
		if BgTasks.stopping or not _go or _left.is_empty():
			_at = false
			_lock.unlock()
			return
		var t: String = _left.pop_back()
		var had := _asked.has(t) or _made.has(t)   # (somebody was quicker)
		_lock.unlock()
		if had:
			continue
		var frame := Engine.get_process_frames()
		var began := Time.get_ticks_msec()
		var sh := Shader.new()
		sh.code = t
		sh.get_rid()   # (this is when the engine reads it)
		var now := Time.get_ticks_msec()
		_lock.lock()
		if _noting and not _asked.has(t):
			_made[t] = sh
		_lock.unlock()
		# (The engine holds its lock on the graphics card for most of that, and drawing needs it too: without a rest the loading screen
		# went from 45 frames a second to 14. So the next one waits till two more are drawn, or, while the main thread stands
		# still, as long again as this one took. First guesses.)
		var till := now + (12 if _quick else maxi(now - began, 8))
		while Engine.get_process_frames() < frame + (1 if _quick else 3) and Time.get_ticks_msec() < till:
			OS.delay_msec(1)


static func _read() -> void:
	var f := FileAccess.open(FILE, FileAccess.READ)
	if f == null or f.get_length() < 24:
		return
	var size := f.get_64()
	var packed := f.get_buffer(f.get_length() - 24)
	if size <= 0 or size > 1 << 26 or f.get_buffer(16) != _sum(packed):
		return
	var texts = bytes_to_var(packed.decompress(size, FileAccess.COMPRESSION_ZSTD))
	if texts is PackedStringArray:
		texts.reverse()
		_lock.lock()
		_left = Array(texts) if _noting else []   # (not if nobody wants them any more)
		_lock.unlock()


# The round is there: what it took is kept for the next start, and what nobody asked for is dropped.
static func note() -> void:
	_lock.lock()
	var texts := PackedStringArray(_asked.keys())
	_lock.unlock()
	drop()
	if texts.is_empty() or not DirAccess.dir_exists_absolute(FILE.get_base_dir()):
		return
	var body := var_to_bytes(texts)
	var packed := body.compress(FileAccess.COMPRESSION_ZSTD)
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f == null:
		return
	f.store_64(body.size())
	f.store_buffer(packed)
	f.store_buffer(_sum(packed))


# Nobody will ask for the rest: freed here, on the caller's thread, with no lock held.
static func drop() -> void:
	_lock.lock()
	_noting = false
	_asked.clear()
	_left.clear()
	var rest := _made
	_made = {}
	_lock.unlock()
	rest.clear()


static func _sum(b: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(b)
	return h.finish()
