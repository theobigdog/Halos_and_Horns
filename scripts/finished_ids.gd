# Is a finished piece on the disk (finished_pieces.gd) still what the code would make today? Its file's name says so: there is a number in it, the piece's
# id, worked out of what the code makes of its kind. A release has them all in one small file (tools/make_piece_pack.gd makes everything once and
# takes a hash of it). So an update that changes the chapel gives the chapel's files another name, and they are made again; every other piece stays.
# (Dec 30: the name used to say which build had made it, so every update threw all of them away, and a big map took 45 seconds instead of 6.)
#
#   of(p)          the id of a map's piece, `look`: of a prop's look, `thing`: of a map's scenery, its hills, a part of the title's set
#
# It is the sum of
#   its kind with its look, and nothing else said about it: made at each graphics setting, and in the snow
#   each thing else that is said about it (a color, a size, a style...): that very kind made with it. Where the value is a choice (a style's
#     number), each of them has its own
#   each two of those together: that kind made with both
# So whoever changes how a color is laid on changes the ids of the pieces that have one, and no other's. (And whatever is changed in the script of a building
# that has one of its own changes all of its ids: a sample is not every size. For the rest: a change that shows in no sample, at another size of a model say, needs
# another FORMAT in finished_pieces.gd.)
#
# 0: it has none. Something nobody has tried is said of it, or the kind isn't in the list, or there is no list (a run from source): then the file goes by the
# build, as they all did. Nothing can be wrong that way without anybody noticing, only made again.
extends RefCounted

const FILE := "res://assets/pieces/pieces.ids"
const FORMAT := 1
# Where a piece of each type says what kind it is. (A ground piece's kind is its look.)
const KIND := {"building": "kind", "model": "model", "ground": "look", "bouncy": "type", "bouncy_super": "type", "shrine": "type"}

static var file := FILE        # (another one: the tool, and the tests)
static var _of := {}           # type -> {what is said ("": nothing) -> {kind -> its number, or one for each look, or for each value}}. 0 in the place of the
                               # kinds: whatever is said there needs none of its own. 0 in the place of a number: this kind doesn't look at it
static var _two := {}          # type -> {what is said -> {what else -> {kind -> its number, or one for each look}}}
static var _known := false
static var _lock := Mutex.new()


# Read once: on a thread as the game starts (finished_ahead.gd), or by the first who asks.
static func read() -> void:
	_lock.lock()
	if not _known:
		var f := FileAccess.open(file, FileAccess.READ)
		var size := f.get_64() if f != null else 0
		var got = bytes_to_var(f.get_buffer(f.get_length() - 8).decompress(size, FileAccess.COMPRESSION_ZSTD)) if size > 0 and size < 1 << 26 else null
		if got is Dictionary and got.get("format") == FORMAT and (OS.has_feature("template") or got["sources"] == sources()):
			_of = got["of"]
			_two = got["two"]
			for type: String in _two:   # (either of the two may be asked for first)
				for a: String in _two[type].keys():
					for b: String in _two[type][a]:
						if not _two[type].has(b):
							_two[type][b] = {}
						_two[type][b][a] = _two[type][a][b]
		_known = true
	_lock.unlock()


static func write(p: String, what: Dictionary) -> bool:
	what["format"] = FORMAT
	what["sources"] = sources()
	var body := var_to_bytes(what)
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f == null:
		return false
	f.store_64(body.size())
	f.store_buffer(body.compress(FileAccess.COMPRESSION_ZSTD))
	return f.get_error() == OK


# (A list that belongs to other scripts than these is none: whoever changes one and starts the game from source would see the old piece.)
static func sources(d := "res://scripts") -> String:
	var all := PackedStringArray()
	for n in DirAccess.get_files_at(d):
		if n.ends_with(".gd"):
			all.append(n + FileAccess.get_md5(d.path_join(n)))
	for n in DirAccess.get_directories_at(d):
		if not n in ["tall", "sara", "auras"]:   # (characters)
			all.append(sources(d.path_join(n)))
	return "\n".join(all).md5_text()


static func forget() -> void:
	_lock.lock()
	_of = {}
	_two = {}
	_known = false
	_lock.unlock()


static func of(p: Dictionary, on_hills: bool, snow: bool) -> int:
	var type: String = p["type"]
	return _sum(type, p.get(KIND.get(type, "")), 0 if type == "ground" else p.get("look", 0), p, on_hills, snow)


# "painting=2-0-17", "barrel@0.5~40", "dungeon/torch#1", "potion^ff0000", any of them with a "!" (prop_library.gd). Nobody sees what health it has, or
# whether it is fixed.
static func look(kind: String, snow: bool) -> int:
	var said := {}
	var t := kind.get_slice("!", 0)
	if "^" in t:
		said["color"] = true
		t = t.get_slice("^", 0)
	if "#" in t:
		said["state"] = int(t.get_slice("#", 1))
		t = t.get_slice("#", 0)
	if "@" in t:
		if t.get_slice("@", 1).get_slice("~", 0) != "1.0":
			said["scale"] = true
		t = t.get_slice("@", 0)
	if "=" in t:
		var bits := t.get_slice("=", 1).split("-")
		t = t.get_slice("=", 0)
		for i in 3:
			said[["canvas", "frame", "picture"][i]] = int(bits[i]) if i < bits.size() else -1
	return _sum("prop", t, 0, said, false, snow)


# ["scenery", backdrop, ...], ["hills", ...], ["title", part]
static func thing(what: Array, snow: bool) -> int:
	return _sum(what[0], what[1] if what[0] != "hills" else "hills", 0, {}, false, false) if not snow or what[0] != "title" else 0   # (no snow on the title's)


# Does a building of this kind look at the size a map gives it? If not, the size is only how big the whole of it is drawn, and one file does for all of them.
# (Not in the list: who knows.)
static func looks_at_size(kind: String) -> bool:
	if not _known:
		read()
	var e = (_of.get("building", {}) as Dictionary).get("size")
	return not (e is Dictionary and typeof(e.get(kind)) == TYPE_INT)


static func _sum(type: String, kind, look_of, p: Dictionary, on_hills: bool, snow: bool) -> int:
	if not _known:
		read()
	var said: Dictionary = _of.get(type, {})
	if said.is_empty():
		return 0
	var e = _one(said[""].get(kind), look_of)
	if e == 0:
		return 0
	var sum: int = e
	var both := []
	for a: String in p:
		e = said.get(a)
		if e is int:
			continue
		if e == null:
			return 0
		e = e.get(kind)
		if e is int and e == 0:
			continue
		e = _one(e.get(p[a]) if e is Dictionary else e, look_of)
		if e == 0:
			return 0
		sum += e
		both.append(a)
	if on_hills and type == "ground":
		e = _one(said["hills"].get(kind), look_of)
		if e == 0:
			return 0
		sum += e
		both.append("hills")
	if snow:
		both.append("snow")
	if type == "model" and look_of > 0:
		both.append("look")
	if both.size() > 1:
		var two: Dictionary = _two[type]
		for i in range(1, both.size()):
			var with: Dictionary = two.get(both[i], {})
			for j in i:
				e = with.get(both[j])
				if e is int:
					continue
				e = _one(e.get(kind) if e != null else null, look_of)
				if e == 0:
					return 0
				sum += e
	return sum


static func _one(e, look_of) -> int:
	if e is PackedInt64Array:
		return e[look_of] if look_of is int and look_of < e.size() else 0
	return e if e is int else 0
