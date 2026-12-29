# Linux, when a PC runs out of memory: the system ends programs until there is room again, and whom it ends first goes by size and by a
# number every program carries (-1000 to 1000). Small helpers marked 1000 go before any big program without a mark: a few MB each, one
# after another, while the whole PC crawls for minutes. So the game marks itself 1000 as well: it is the biggest of those, so it goes
# at once, and what else the player has open stays. Raising one's own number needs no rights. Other systems have no such file.
# What the game starts inherits the mark, and a browser must not pay for that: `open` and the updater go through here.
# (Only what is quick to read may be preloaded here: boot.gd reads this before the loading screen is up.)
extends RefCounted

const FILE := "/proc/self/oom_score_adj"
const FIRST := "1000"

static var _was := ""   # the number the game was started with


# True if the system took it.
static func go_first(file := FILE) -> bool:
	if _was == "":
		_was = _read(file)
	return _was != "" and _put(FIRST, file)


static func as_before(file := FILE) -> bool:
	return _was != "" and _put(_was, file)


# A page or a folder, in the player's own browser or file manager.
static func open(what: String) -> void:
	as_before()
	OS.shell_open(what)
	go_first()


# (Line by line: files in /proc say they are 0 long, so get_file_as_string finds nothing in them.)
static func _read(file: String) -> String:
	var f := FileAccess.open(file, FileAccess.READ)
	return f.get_line().strip_edges() if f != null else ""


static func _put(number: String, file: String) -> bool:
	var f := FileAccess.open(file, FileAccess.READ_WRITE)   # (never a new file, nor one beside it that takes its place)
	if f == null:
		return false
	f.store_string(number + "\n")
	f.close()   # (written here, in one go; a number that was refused shows only in what the file says now)
	return _read(file) == number
