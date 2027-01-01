# The scripts that know how the props look and move, some fifty of them (tool_props.gd, band.gd...): each is read when somebody first wants it. Up to Dec 31
# prop_library.gd and prop_anims.gd preloaded them all, only to ask every one for its types and its acts: a second of every start before the menu.
# Their answers come out of one small file now, plain data made before a release (tools/make_prop_tables.gd, the release workflow runs it). Only a finished
# game takes it. From source, or without that file, the scripts are asked as before: who changes one never sees an old answer, and a release without the
# file is only slower. tests/test_prop_tables.gd compares the two.
#   Kits.of("tool_props")   the script. Once read it stays
#   Kits.table("types")     what the file says, or null. PropLib.TYPES, PropLib._makers, PropAnims.TABLE and PropAnims.VERB begin with it
#   Kits.read_on()          (main.gd, as the menu comes up) all the others, one at a time on a thread: first what an E asks for, and no round begins
#                           before those are there (main._when_map_ready), then what makes a prop that no round needed so far
#
# Never `static var X = load("res://scripts/x.gd")` of one that the game reads only later: that load() runs while the engine holds the lock it reads scripts
# under, and if another thread is just fetching x.gd each waits for the other for ever (tried out, Dec 31: always). With `get:`, as here, it runs when X is
# asked for. tests/test_prop_tables.gd looks for it.
# (No class_name: use it through `const Kits = preload("res://scripts/prop_kits.gd")`.)
extends RefCounted

const BgTasks = preload("res://scripts/bg_tasks.gd")
const FILE := "res://assets/pieces/props.tables"
const FORMAT := 1          # (of the file: another one, and it doesn't count)
const GAP_US := 300        # between two scripts: the engine reads them under one lock, and whoever waits there for another one gets it then
const MOST_MS := 20000     # nobody waits for them longer than this (a second here)

static var _of := {}       # name -> the script
static var _lock := Mutex.new()
static var _tables := read(FILE) if OS.has_feature("template") else {}
static var _reading := false
static var _until := 0


static func of(name: String) -> GDScript:
	_lock.lock()
	var s: GDScript = _of.get(name)
	_lock.unlock()
	if s == null:   # (two may read the same one at once: they get the same)
		s = load("res://scripts/%s.gd" % name)
		_lock.lock()
		_of[name] = s
		_lock.unlock()
	return s


static func table(what: String) -> Variant:
	return _tables.get(what)


# In the file's order: whatever one preloads comes before it, so each is read by itself.
static func read_on() -> void:
	var names: Array = _tables.get("order", [])
	if _reading or names.is_empty():
		return
	_reading = true
	_until = Time.get_ticks_msec() + MOST_MS
	BgTasks.thread(func():   # (not in the engine's pool: behind a new player's first pipelines it would wait for seconds)
		for i in names.size():
			if BgTasks.stopping:
				break
			if i == int(_tables["first"]):
				_reading = false
			if not ResourceLoader.has_cached("res://scripts/%s.gd" % names[i]):
				of(names[i])
				var gap := Time.get_ticks_usec() + GAP_US
				while Time.get_ticks_usec() < gap:   # (delay_msec makes 2 or 3 ms of it each time)
					pass
		_reading = false)


# Something is still missing that an E in a round may ask for.
static func reading() -> bool:
	return _reading and Time.get_ticks_msec() < _until


static func read(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	var size := f.get_64() if f != null else 0
	var got = bytes_to_var(f.get_buffer(f.get_length() - 8).decompress(size, FileAccess.COMPRESSION_ZSTD)) if size > 0 and size < 1 << 26 else null
	return got if got is Dictionary and got.get("format") == FORMAT else {}


static func write(path: String, tables: Dictionary) -> bool:
	var body := var_to_bytes(tables.merged({"format": FORMAT}))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_64(body.size())
	f.store_buffer(body.compress(FileAccess.COMPRESSION_ZSTD))
	return f.get_error() == OK
