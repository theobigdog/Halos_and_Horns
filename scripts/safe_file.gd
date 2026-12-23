# The files a player must not lose go through here: the earned progress and its key (progress.gd), the settings
# (main.gd) and their maps (map_data.gd).
#
# Writing a file in place empties it first, so a crash or a power cut in that moment left half a file, or none, and there
# was no other copy: every unlock gone (audit, Dec 22). Now write():
#   1. puts the new text in <file>.new and reads it back: a full disk shows here, with the file itself untouched;
#   2. the file as it was becomes <file>.bak, if it is whole and has settled (below);
#   3. <file>.new takes its place. (Windows can't swap two files in one go: for a moment there is only .new and .bak.)
# and read() gives <file>, or when that one can't be read <file>.new, or else <file>.bak. So whichever step it stops at,
# there is a whole one to load.
# SETTLED: Windows writes a file to the disk some seconds after we do, so a power cut can still spoil one saved just
# before it. The copy kept is therefore one that has had the time to get there: saving again and again within SETTLED
# seconds replaces the file each time but leaves the copy alone.
# A file that is gone, with no .new beside it, was deleted by somebody: that means start over, as it always did.
# (No class_name: use it through `const SafeFile = preload("res://scripts/safe_file.gd")`.)
extends RefCounted

const SETTLED := 20.0       # seconds (a first guess: the lazy writer takes about 5 to 10)
const TRIES := 5            # a virus scanner or a backup may hold a file for a moment...
const TRY_AGAIN_MS := 20    # ...so a rename is tried a few times

static var between := Callable()   # tests: called between the steps of a write
static var _said := {}             # files a warning was given for (once a run each)


# True once `data` is on the disk, whole. `good` (bytes -> bool) says whether bytes are a whole file of this kind: a
# damaged file never becomes the kept copy. `settled`: see SETTLED.
static func write(path: String, data: PackedByteArray, good: Callable, settled := SETTLED) -> bool:
	if FileAccess.file_exists(path) and FileAccess.get_file_as_bytes(path) == data:
		return true
	finish(path, good)
	var fresh := path + ".new"
	if not _put(fresh, data):
		DirAccess.remove_absolute(fresh)
		return false
	_step()
	if FileAccess.file_exists(path):
		var kept := path + ".bak"
		var age := Time.get_unix_time_from_system() - FileAccess.get_modified_time(path)
		if (age >= settled or age < 0.0 or not FileAccess.file_exists(kept)) and good.call(FileAccess.get_file_as_bytes(path)):
			_move(path, kept)
			_step()
	if _move(fresh, path):
		return true
	# (something won't let go of the old file: written in place then, with .new there until that is done)
	if not _put(path, data):
		return false
	DirAccess.remove_absolute(fresh)
	return true


# The file's bytes, or those of its newest whole copy; empty when there is nothing whole. `even_gone`: also when the file
# itself is missing altogether (the key: nobody deletes that to start over).
static func read(path: String, good: Callable, even_gone := false) -> PackedByteArray:
	var there := FileAccess.file_exists(path)
	if there:
		var b := FileAccess.get_file_as_bytes(path)
		if good.call(b):
			return b
	if not there and not even_gone and not FileAccess.file_exists(path + ".new"):
		return PackedByteArray()
	for more in [".new", ".bak"]:
		if FileAccess.file_exists(path + more):
			var b := FileAccess.get_file_as_bytes(path + more)
			if good.call(b):
				if not _said.has(path):
					_said[path] = true
					push_warning("%s was %s: its copy (%s) is used" % [path.get_file(), "damaged" if there else "missing", more])
				return b
	return PackedByteArray()


# A write that got as far as step 3 and no further (the game or the PC stopped there): its last step.
static func finish(path: String, good: Callable) -> void:
	if not FileAccess.file_exists(path) and FileAccess.file_exists(path + ".new") and good.call(FileAccess.get_file_as_bytes(path + ".new")):
		_move(path + ".new", path)


# The kept copy made the same as the file at once (for one that never changes: the key).
static func twin(path: String, data: PackedByteArray) -> void:
	if not FileAccess.file_exists(path + ".bak") or FileAccess.get_file_as_bytes(path + ".bak") != data:
		_put(path + ".bak", data)


# The file and its copies, gone.
static func forget(path: String) -> void:
	for more in ["", ".new", ".bak"]:
		if FileAccess.file_exists(path + more):
			DirAccess.remove_absolute(path + more)


# In place, for a file in a folder that is kept in sync (Google Drive takes a renamed file for a new one: it loses its
# history there, and everybody else sees it go and come back). The whole text waits in `spare` meanwhile, on this PC.
static func write_in_place(path: String, data: PackedByteArray, good: Callable, spare: String) -> bool:
	DirAccess.make_dir_recursive_absolute(spare.get_base_dir())
	_put(spare, data)
	_step()
	var ok := _put(path, data)
	if ok or good.call(FileAccess.get_file_as_bytes(path)):   # (not written at all: the old one is still whole)
		DirAccess.remove_absolute(spare)
	return ok


# ---------------- settings files ----------------

const HEAD := "; (this file is whole if its last line says so)"
const TAIL := "; whole"


static func save_config(cfg: ConfigFile, path: String) -> bool:
	return write(path, ("%s\n%s\n%s\n" % [HEAD, cfg.encode_to_text().strip_edges(), TAIL]).to_utf8_buffer(), good_config)


# Into `cfg`: the file, or its copy. True if there was one. With none of them whole, whatever can be read of the file.
static func load_config(cfg: ConfigFile, path: String) -> bool:
	var b := read(path, good_config)
	if b.is_empty():
		return cfg.load(path) == OK
	return cfg.parse(b.get_string_from_utf8()) == OK


# (Files from before Dec 22 have neither line, and one somebody edited by hand keeps both.)
static func good_config(b: PackedByteArray) -> bool:
	if b.is_empty() or b.has(0):   # (a power cut leaves zeros where the text should be)
		return false
	var text := b.get_string_from_utf8().strip_edges()
	return text != "" and (not text.begins_with(HEAD) or text.ends_with(TAIL)) and ConfigFile.new().parse(text) == OK


# ---------------- inside ----------------

static func _put(path: String, data: PackedByteArray) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(data)
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	return ok and FileAccess.get_file_as_bytes(path) == data


static func _move(from: String, to: String) -> bool:
	for i in TRIES:
		if DirAccess.rename_absolute(from, to) == OK:
			return true
		OS.delay_msec(TRY_AGAIN_MS)
	return false


static func _step() -> void:
	if between.is_valid():
		between.call()
