# The scripts that are read behind the menu instead of before it. First (Dec 31) those that know how the props look and move, some fifty of them (tool_props.gd, band.gd...):
# prop_library.gd and prop_anims.gd preloaded them all, only to ask every one for its types and its acts, a second of every start. Then every other script that no menu needs
# (main.gd and player.gd ask for them through a `get:`): another 1.3 s.
# The props' answers come out of one small file now, plain data made before a release (tools/make_prop_tables.gd, the release workflow runs it), and the order in which all
# these scripts are best read too. Only a finished game takes it. From source, or without that file, each is read as somebody first wants it: who changes one never sees an
# old answer, and a release without the file is only slower. tests/test_prop_tables.gd compares the two.
#   Kits.of("tool_props")   the script. Once read it stays
#   Kits.table("types")     what the file says, or null. PropLib.TYPES, PropLib._makers, PropAnims.TABLE and PropAnims.VERB begin with it
#   Kits.read_on()          (main.gd, before it makes the menu) all of them, one at a time on a thread: first what a round needs and an E asks for, and no round begins before
#                           those are there (main._when_map_ready), then hosting and joining, and what makes a prop that no round needed so far
#   Kits.read_on(true)      (main.gd, once the map is there and nobody waits) Creative's as well, and the buildings'
#   Kits.soon("net_game")   somebody pressed a button that takes this one: it comes next, with all it needs ("map": what puts a map into the world)
#   Kits.coming("net_game") ...and is not all there yet
#   Kits.there("rides")     has anybody read it?
# The engine reads one script at a time, under one lock, with everything it preloads that isn't there yet: whoever wants any other meanwhile stands still for all of that. So
# each is read by itself here, after all that it preloads. (editor.gd in one go had one picture stand for 1.2 to 1.9 s on a busy PC if somebody pressed Host just then.
# A few in one go, by a made-up script that preloads them, would save an eighth of the time. But GDScript.reload() of one of ours doesn't have that lock: two threads
# would be at the same scripts at once.)
#
# Never `static var X = load("res://scripts/x.gd")` of one that the game reads only later: that load() runs while the engine holds that lock, and if another thread is just
# fetching x.gd each waits for the other for ever (tried out, Dec 31: always). With `get:`, as here, it runs when X is asked for. tests/test_prop_tables.gd looks for it.
# (No class_name: use it through `const Kits = preload("res://scripts/prop_kits.gd")`.)
extends RefCounted

const BgTasks = preload("res://scripts/bg_tasks.gd")
const FILE := "res://assets/pieces/props.tables"
const FORMAT := 2          # (of the file: another one, and it doesn't count)
const GAP_US := 300        # between two scripts: whoever waits for the engine's lock to read another one gets it then
const MOST_MS := 20000     # nobody waits for them longer than this (a second here)

static var _of := {}       # name -> the script
static var _lock := Mutex.new()
static var _tables := read(FILE) if OS.has_feature("template") else {}
static var _going := false      # the thread is at it
static var _reading := false    # ...and a round's aren't all there yet
static var _at := 0             # the next one in the file's order
static var _to := 0             # ...and how far it goes for now
static var _now := ""           # the one it is at
static var _asked: Array = []   # what somebody waits for: before all others
static var _until := 0
static var busy := false        # (main.gd) somebody plays or waits for a map: Creative's can wait
static var rest := false        # (main.gd) the main thread has half a second of work in one piece, and with this thread beside it that takes half as long again. Only what somebody asked for goes on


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


# Has anybody read it yet? (For those who would only tell it something, or ask how far it is with what nobody has begun: on the way out too, where
# nothing may begin to be read.)
static func there(name: String) -> bool:
	return ResourceLoader.has_cached("res://scripts/%s.gd" % name)


# In the file's order: whatever one preloads comes before it.
static func read_on(all := false) -> void:
	var names: Array = _tables.get("order", [])
	if names.is_empty():
		return
	_lock.lock()
	_reading = _reading or _at == 0
	_to = names.size() if all else maxi(_to, int(_tables["creative"]))
	_lock.unlock()
	_go()


# From source and without a window (the tests, the bots) there is no such file and nobody waits for a menu: all that a round may ask for is read at once, so a round finds
# it there as in a finished game. Each at its first use held the game still in the middle of one, from source for a fifth of a second: the host was still reading
# minion.gd while whoever had just been shoved was on their way, and a disguise slid 20 cm further into a gate than the real crate beside it (test_gate_net.sh, Jan 1).
static func read_a_rounds() -> void:
	if _tables.is_empty() and not OS.has_feature("template"):
		var list: GDScript = load("res://tools/make_prop_tables.gd")
		for n: String in list.order(list.late() + list.movers()):
			of(n)


static func soon(name: String) -> void:
	var needs: Array = _tables.get("needs", {}).get(name, [])
	if needs.is_empty() or there(needs.back()):
		return
	_lock.lock()
	for n: String in needs:
		if not n in _asked and not there(n):
			_asked.append(n)
	_lock.unlock()
	_go()


static func _go() -> void:
	_lock.lock()
	var idle := not _going
	_going = true
	_until = Time.get_ticks_msec() + MOST_MS
	_lock.unlock()
	if idle:
		BgTasks.thread(_read)   # (not in the engine's pool: behind a new player's first pipelines it would wait for seconds)


static func _read() -> void:
	var names: Array = _tables["order"]
	while true:
		_lock.lock()
		if rest and _asked.is_empty() and not BgTasks.stopping:
			_lock.unlock()
			OS.delay_msec(4)
			continue
		if _at >= int(_tables["first"]) or BgTasks.stopping:
			_reading = false
		_now = ""
		if BgTasks.stopping:
			pass
		elif not _asked.is_empty():
			_now = _asked.pop_front()
		elif _at < _to and not (busy and _at >= int(_tables["creative"])):
			_now = names[_at]
			_at += 1
		_going = _now != ""
		_lock.unlock()
		if _now == "":
			return
		if not there(_now):
			of(_now)
			var gap := Time.get_ticks_usec() + GAP_US
			while Time.get_ticks_usec() < gap:   # (delay_msec makes 2 or 3 ms of it each time)
				pass


# Something is still missing that a round or an E in it may ask for.
static func reading() -> bool:
	return _reading and Time.get_ticks_msec() < _until


# It isn't through yet: whatever no button waits for comes after it (main._read_movers).
static func at_it() -> bool:
	return _going and Time.get_ticks_msec() < _until


# Not read yet, but on its way: whoever can wait waits, and the game goes on drawing instead of standing still for it.
static func coming(name: String) -> bool:
	var needs: Array = _tables.get("needs", {}).get(name, [])
	if not needs.is_empty():
		name = needs.back()   # (the last one to come)
	if not _going or there(name) or Time.get_ticks_msec() > _until:
		return false
	_lock.lock()
	var at: int = (_tables["order"] as Array).find(name)
	var out := _going and (name == _now or name in _asked or at >= 0 and at < _to)
	_lock.unlock()
	return out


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
