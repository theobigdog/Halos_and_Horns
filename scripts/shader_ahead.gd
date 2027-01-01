# Shaders made ahead of time (Dec 25). The engine reads a shader's whole text through when it is first made, 10-30 ms for one of
# ours, and a map and its round's props ask for some two hundred, one after another, on the one worker that builds them: about
# three of the ten seconds a warm start took. The texts asked for up to the last start's round are kept, and the next start makes
# those shaders on a task of its own while the game's scripts are still being read: it needs nothing but the texts.
#
#   sh = load("res://scripts/shader_ahead.gd").of(CODE)     instead of     sh = Shader.new()  and  sh.code = CODE
#
# Whoever asks for the same text gets the same shader (Dec 30: it was read through once for everybody who asked). So never change the
# `code` of one that comes from here: ask for the text as it is to be. A text that isn't there (another map, an update, a first start) is
# made on the spot, as before.
#
# And for what is made on threads (finished_ahead.gd): `dress(material, shader)` hands the material its shader once the engine has read that, so the
# threads don't stand in a row behind it (eight threads get no more shaders read than one). Before such a material is shown: `dressed()`.
extends RefCounted

const BgTasks = preload("res://scripts/bg_tasks.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")
const ShaderPack = preload("res://scripts/shader_pack.gd")
const FILE := "user://map_cache/shaders.ahead"
const MOST := 600              # texts kept, at the most

static var _left := []         # texts whose shader is still to be made, the last one first
static var _made := {}         # text -> its shader, not asked for yet (or being read just now)
static var _given := {}        # text -> its shader, asked for (kept for good, as kept_shaders.gd keeps all that were drawn)
static var _seen := {}         # texts the engine has read here
static var _naked := {}        # text -> the materials that wait for it
static var _dressing := 0      # ...and those that are getting theirs just now
static var _giving := []           # [the shader that is just being given to its materials, those]: they may wait for their turn first (first_draw.gd turn_of)
static var _later := []        # texts with a game-wide value in them, till those are there (`globals`): the engine refuses them before
static var _globals := false
static var _asked := {}        # texts asked for in this run, till `note`
static var _noting := false
static var _at := false        # a task is at it
static var _go := true         # not while the menu is up: it came to 7 frames a second
static var _quick := true      # behind a loading screen somebody waits at
static var _lock := Mutex.new()   # for all of these


static func of(code: String) -> Shader:
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		ShaderPack.be_out()   # (at a first start: its file may still be on its way out of the pack)
	_lock.lock()
	var sh: Shader = _given.get(code)
	if sh == null:
		sh = _made.get(code)
		_made.erase(code)
		if sh == null:
			sh = Shader.new()
			sh.code = code
		_given[code] = sh
	if _noting and _asked.size() < MOST:
		_asked[code] = true
	_lock.unlock()
	return sh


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
	_lock.unlock()
	_on()


# The game-wide values some shaders look at are there (main.gd).
static func globals() -> void:
	_lock.lock()
	_globals = true
	_left.append_array(_later)
	_later.clear()
	_lock.unlock()
	_on()


# A material made on a thread: it gets its shader now if the engine has read it, else once it has. (No material: the shader is wanted soon, that's all.)
static func dress(m: ShaderMaterial, sh: Shader) -> void:
	var t := sh.code
	var first := false
	_lock.lock()
	var there := _seen.has(t)
	if not there:
		if not _naked.has(t):
			_naked[t] = []
			_left.append(t)   # (next: somebody needs it)
			first = true
		if m:
			_naked[t].append(m)
	_lock.unlock()
	if first:
		FirstDraw.met(t)
	if not there:
		_on()
	elif m:   # (not `m != null`, on several threads at once: finished_ahead.gd `_lane`)
		m.shader = sh


# This one now: whoever is about to copy it, or to look at its shader's text, can't wait.
static func sure(m: Material) -> void:
	if not m is ShaderMaterial or m.shader != null:
		return
	var its := ""
	_lock.lock()
	for t: String in _naked:
		if m in _naked[t]:
			its = t
			_naked[t].erase(m)
			break
	var sh: Shader = _giving[0] if its == "" and not _giving.is_empty() and m in _giving[1] else null
	_lock.unlock()
	if its != "":
		m.shader = of(its)
	elif sh != null:
		m.shader = sh


static func dressed() -> bool:
	_lock.lock()
	var yes := _naked.is_empty() and _dressing == 0
	_lock.unlock()
	return yes


# material -> the text of the shader it waits for (plain_first.gd).
static func wait_for() -> Dictionary:
	var out := {}
	_lock.lock()
	for t: String in _naked:
		for m: ShaderMaterial in _naked[t]:
			out[m] = t
	if not _giving.is_empty():   # (just now)
		for m: ShaderMaterial in _giving[1]:
			out[m] = _giving[0].code
	_lock.unlock()
	return out


# How many of the texts asked for in this run has this PC never drawn with? (first_draw.gd watches)
static func new_here() -> int:
	_lock.lock()
	var texts := _given.keys()
	_lock.unlock()
	return texts.filter(func(t: String): return not FirstDraw.knows(t)).size()


# How many texts somebody is waiting for.
static func waiting() -> int:
	_lock.lock()
	var n := _naked.size()
	_lock.unlock()
	return n


# A task is at it if there is something to do.
static func _on() -> void:
	_lock.lock()
	var again := not _at and not _left.is_empty() and (_go or not _naked.is_empty())
	_at = _at or again
	_lock.unlock()
	if again:
		BgTasks.add(_make, "shaders ahead")


static func _make() -> void:
	if not _started:
		_started = true
		_read()
	while true:
		_lock.lock()
		if BgTasks.stopping or _left.is_empty() or not (_go or not _naked.is_empty()):
			_at = false
			_lock.unlock()
			return
		var at := _left.size() - 1
		if FirstDraw.paced or FirstDraw.new_texts > 0:   # (the longest text first: the driver may be at it for ten seconds, and has the others made beside it)
			for i in _left.size():
				if _left[i].length() > _left[at].length():
					at = i
		var t: String = _left.pop_at(at)
		if not _globals and "global uniform" in t:
			_later.append(t)
			_lock.unlock()
			continue
		if _seen.has(t) and not _naked.has(t):
			_lock.unlock()
			continue
		var sh: Shader = _given.get(t)
		if sh == null:
			sh = _made.get(t)
		if sh == null:
			sh = Shader.new()
			sh.code = t
			_made[t] = sh   # (whoever asks for it from here on gets this one, and waits for it rather than have it read twice)
		_lock.unlock()
		ShaderPack.be_out()
		var frame := Engine.get_process_frames()
		var began := Time.get_ticks_msec()
		sh.get_rid()   # (this is when the engine reads it)
		var now := Time.get_ticks_msec()
		_lock.lock()
		_seen[t] = true
		var theirs: Array = _naked.get(t, [])
		_naked.erase(t)
		_dressing += theirs.size()
		_giving = [sh, theirs]
		if not _noting and theirs.is_empty():
			_made.erase(t)
		_lock.unlock()
		if not theirs.is_empty():
			FirstDraw.turn_of(t)   # (as they get it, the engine asks for their pipelines)
		for m: ShaderMaterial in theirs:
			m.shader = sh
		_lock.lock()
		_dressing -= theirs.size()
		_giving = []
		_lock.unlock()
		theirs = []
		# (The engine holds its lock on the graphics card for most of that, and drawing needs it too. So the next one waits till another is drawn (with the
		# menu up: two more), or a moment. Dec 31, a big map's 384: 12 msec there was a second and more of a normal start, 3 are none, and the loading screen
		# has as many frames; with none at all it is 0.3 s quicker still.)
		var till := now + (3 if _quick else maxi(now - began, 8))
		while Engine.get_process_frames() < frame + (1 if _quick else 3) and Time.get_ticks_msec() < till:
			OS.delay_msec(1)


static var _started := false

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
		if _noting:   # (not if nobody wants them any more)
			_left = Array(texts) + _left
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
	_left = _naked.keys()
	_later.clear()
	var rest := _made
	_made = {}
	for t in _naked:
		if rest.has(t):
			_made[t] = rest[t]
	_lock.unlock()
	rest.clear()


static func _sum(b: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(b)
	return h.finish()
