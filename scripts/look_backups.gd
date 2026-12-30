# Saved looks are kept safe (Ted, Dec 14: "I lost my Saved looks, at some point during the recent updates. Is there a
# way to prevent this? ... when I have MANY customized looks, I'll be pissed if I lose them all!").
#
# What happened: v0.13.0's unlocking ran every saved look through Characters.own_outfit as the settings were read, and
# own_outfit swaps anything you don't own for your starter set. The first time 0.13 started, a fresh progress owned only
# the two starter sets, so every saved look became one of them, and the next save wrote that over the originals. Now:
#   - main.gd keeps each saved look exactly as it was saved (wardrobe_presets is never cleaned or swapped); a piece you
#     don't own, or one renamed or hidden since, is swapped only where the look is shown or worn (own_outfit there),
#     so the saved look itself is never changed and never dropped;
#   - a copy of the saved looks goes into user://backups/looks_YYYYMMDD.json (local date): made at the first start of
#     each day, and looks added that day are put in too (a delete never shrinks it); the newest KEEP days are kept;
#   - the Wardrobe's "More..." has "Restore..." (restore(): a backup's looks come back BESIDE yours; nothing of
#     yours is replaced or removed).
# A look needs no name (Ted, Dec 29: the "Look 7" under each "doesn't mean much to anyone looking at it"): one saved without has such a
# number for a name in the file, as always, so two never have the same, and called() says there is none: ask that for anything shown.
# Headless and `-s` tool runs keep theirs in user://backups_test/ (a test never touches the real ones).
extends RefCounted

const KEEP := 10                      # days of backups kept (a first guess)
const DIR := "user://backups"
const TEST_DIR := "user://backups_test"
const MAX_LOOKS := 60                 # (the Wardrobe's own limit)
const V := 2                          # what a look saved now says in "v": 2 = after v0.20.2 (Unlocks.saved_look)

static var dir_override := ""         # tests: their own folder


# The name somebody gave this saved look; "" for one that has none.
static func called(p: Dictionary) -> String:
	var n := str(p.get("name", "")).strip_edges()
	return "" if n == "Look" or n.begins_with("Look ") and n.substr(5).is_valid_int() else n


# A name in the file that none of `names` is: the one wanted ("Sunday Best", or "Sunday Best 2"), or for "" the next number.
static func free_name(wanted: String, names: Array) -> String:
	var w := wanted.strip_edges().left(26)
	if w != "" and not w in names:
		return w
	var n := 1 if w == "" else 2
	while ("%s %d" % ["Look" if w == "" else w, n]) in names:
		n += 1
	return "%s %d" % ["Look" if w == "" else w, n]


static func dir() -> String:
	if dir_override != "":
		return dir_override
	return TEST_DIR if _test_run() else DIR


static func _test_run() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	var a := OS.get_cmdline_args()
	return ("-s" in a or "--script" in a) and not OS.has_feature("template")


# Today's backup brought up to date with `looks` (the settings' saved looks, as stored): made if there's none today,
# any look not in it yet is added, and one that has another name now has it there too. Never removes one. Nothing is written for no looks at all.
static func keep(looks: Array, now_unix := -1.0) -> void:
	var mine := clean(looks)
	if mine.is_empty():
		return
	var t := Time.get_unix_time_from_system() if now_unix < 0.0 else now_unix
	var path := dir().path_join("looks_%s.json" % _day(t))
	var had := FileAccess.file_exists(path)
	var merged := _read(path)
	var added := 0
	for l in mine:
		var same := merged.filter(func(o): return o["team"] == l["team"] and o["outfit"] == l["outfit"])
		if same.is_empty():
			merged.append(l)
			added += 1
		elif not mine.any(func(o): return o["name"] == same[0]["name"] and o["team"] == l["team"] and o["outfit"] == l["outfit"]):
			same[0]["name"] = l["name"]
			added += 1
	if had and added == 0:
		return
	DirAccess.make_dir_recursive_absolute(dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Saved looks: couldn't write the backup %s" % path)
		return
	f.store_string(JSON.stringify({"v": 1, "at": int(t), "looks": merged}, "\t"))
	f.close()
	_trim()


# The backups there are, newest first: [{"path", "day" ("2026-12-14"), "count"}, ...].
static func list() -> Array:
	var out := []
	for n in _files():
		var p := dir().path_join(str(n))
		var d: String = str(n).trim_prefix("looks_").trim_suffix(".json")
		out.append({"path": p, "day": "%s-%s-%s" % [d.substr(0, 4), d.substr(4, 2), d.substr(6, 2)], "count": _read(p).size()})
	out.reverse()
	return out


# `current` (the saved looks now) with a backup's looks that aren't among them added after them, each under its own name, or if one
# of yours has that by now, "Sunday Best 2", up to MAX_LOOKS: [the new list, how many came back].
static func restore(path: String, current: Array) -> Array:
	var out := current.duplicate(true)
	var names := out.map(func(p): return str(p.get("name", "")))
	var added := 0
	for l in _read(path):
		if out.size() >= MAX_LOOKS:
			break
		if _has(out, l):
			continue
		l["name"] = free_name(called(l), names)
		names.append(l["name"])
		out.append(l)
		added += 1
	return [out, added]


# ---------------- the files ----------------

static func _files() -> Array:
	var out := []
	var da := DirAccess.open(dir())
	if da == null:
		return out
	for n in da.get_files():
		if n.begins_with("looks_") and n.ends_with(".json") and n.length() == 19:
			out.append(n)
	out.sort()
	return out


static func _trim() -> void:
	var files := _files()
	while files.size() > KEEP:
		DirAccess.remove_absolute(dir().path_join(files.pop_front()))


static func _read(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY or typeof(parsed.get("looks")) != TYPE_ARRAY:
		return []
	return clean(parsed["looks"])


# Only what a saved look can be: {"name", "team", "outfit": {slot: value}} and, since v0.20.3, "v"; an outfit kept as it was (even a piece the
# game doesn't know any more: it is swapped only where the look is shown).
static func clean(looks) -> Array:
	var out := []
	if typeof(looks) != TYPE_ARRAY:
		return out
	for p in looks:
		if typeof(p) != TYPE_DICTIONARY or not (p.get("team") in ["angel", "demon"]) or typeof(p.get("outfit")) != TYPE_DICTIONARY:
			continue
		var o := {}
		for k in p["outfit"]:
			if typeof(k) == TYPE_STRING and typeof(p["outfit"][k]) == TYPE_STRING:
				o[k] = p["outfit"][k]
		out.append({"name": str(p.get("name", "Look")).substr(0, 30), "team": p["team"], "outfit": o})
		if typeof(p.get("v")) in [TYPE_INT, TYPE_FLOAT] and int(p["v"]) >= 2:
			out[-1]["v"] = int(p["v"])
	return out


static func _has(list: Array, look: Dictionary) -> bool:
	for l in list:
		if l.get("team") == look["team"] and l.get("outfit") == look["outfit"]:
			return true
	return false


static func _day(unix: float) -> String:
	var local: float = unix + float(Time.get_time_zone_from_system().get("bias", 0)) * 60.0
	return Time.get_date_string_from_unix_time(int(local)).replace("-", "")
