# Writes assets/pieces/props.tables: what every prop is and what E does with it (PropLib.TYPES, PropAnims.TABLE and VERB), who makes which one, and in
# which order the scripts that know all this are best read. Plain data. A finished game takes it from there, instead of reading some fifty scripts
# before its menu to ask each of them once (prop_kits.gd). The release workflow runs this before the export. A build without the file is only slower; one
# with an old file would have old props in it, so run this again before a build of your own, or delete the file (tests/test_prop_tables.gd tells).
#   godot --headless -s res://tools/make_prop_tables.gd            (-- --check: writes nothing, exit code 1 if the file isn't what the scripts say)
extends SceneTree

const Kits = preload("res://scripts/prop_kits.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const MORE := ["classic_props", "classic_look", "band_music"]   # beside those the lists of these two name, and prop_animator.gd


func _initialize() -> void:
	var now := tables()
	var n := "%d props, %d of them do something, %d scripts" % [now["types"].size(), now["acts"].size(), now["order"].size()]
	if "--check" in OS.get_cmdline_user_args():
		var there := Kits.read(Kits.FILE)
		there.erase("format")
		var same := var_to_bytes(there) == var_to_bytes(now)
		print("[props] %s is %s (%s)" % [Kits.FILE, "what the scripts say" if same else "missing or out of date: run tools/make_prop_tables.gd", n])
		quit(0 if same else 1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Kits.FILE.get_base_dir()))
	var ok: bool = now["types"].size() > 500 and now["acts"].size() > 300 and Kits.write(Kits.FILE, now)
	print("[props] %s" % ("%s written: %s" % [Kits.FILE, n] if ok else "NOTHING written: the props' scripts did not load"))
	quit(0 if ok else 1)


static func tables() -> Dictionary:
	var types := PropLib._build_types()
	var makers := {}
	for t: String in types:
		if not types[t].has("model"):
			makers[t] = PropLib.maker(t)
	return {"types": types, "acts": PropAnims._build(), "verbs": PropAnims._all_verbs(), "makers": makers, "order": order(), "first": order(movers()).size()}


# Every script that makes or moves a prop, and all that they preload, each after what it needs itself: so each is one short piece of work. First those
# that an E may ask for (their number: "first").
static func order(whose := movers() + kits()) -> Array:
	var out := []
	for n: String in whose:
		_after(n, out, {})
	return out


# What prop_animator.gd names: whose prop it is, it asks one after the other.
static func movers() -> Array:
	var out := {"band_music": true}
	for m in RegEx.create_from_string("Kits\\.of\\(\"(\\w+)\"\\)").search_all(FileAccess.get_file_as_string("res://scripts/prop_animator.gd")):
		out[m.get_string(1)] = true
	return out.keys() + ["prop_animator"]


static func kits() -> Array:
	var out := {}
	for n: String in PropLib.TYPES_OF + PropLib.MAKERS + PropAnims.VERBS_OF + movers() + MORE:
		if n != "":
			out[n] = true
	return out.keys()


static func _after(n: String, out: Array, begun: Dictionary) -> void:
	if begun.has(n) or n in out:
		return
	begun[n] = true
	for d: String in preloads(n):
		_after(d, out, begun)
	out.append(n)


static var _rx: RegEx

static func preloads(n: String) -> Array:
	if _rx == null:
		_rx = RegEx.create_from_string("(?m)^[^#\\n]*?(?:preload\\(|extends )\"res://scripts/([^\"]+)\\.gd\"")
	return _rx.search_all(FileAccess.get_file_as_string("res://scripts/%s.gd" % n)).map(func(m: RegExMatch) -> String: return m.get_string(1))
