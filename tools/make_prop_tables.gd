# Writes assets/pieces/props.tables: what every prop is and what E does with it (PropLib.TYPES, PropAnims.TABLE and VERB), who makes which one, and in
# which order the scripts that know all this, and all others that a start leaves for later, are best read behind the menu. Plain data. A finished game takes
# it from there, instead of reading some fifty scripts before its menu to ask each of them once (prop_kits.gd). The release workflow runs this before the
# export. A build without the file is only slower; one with an old file would have old props in it, so run this again before a build of your own, or delete
# the file (tests/test_prop_tables.gd tells).
#   godot --headless -s res://tools/make_prop_tables.gd            (-- --check: writes nothing, exit code 1 if the file isn't what the scripts say)
extends SceneTree

const Kits = preload("res://scripts/prop_kits.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const MORE := ["classic_props", "classic_look", "band_music"]   # beside those the lists of these two name, and prop_animator.gd
const PRESSED := ["plain_first"]   # first of all what the main thread asks for the moment a button of the menu is pressed: it would stand still till the one that is just being read is through
const SOONEST := ["title_screen", "wing_motion", "", "body_builder", "characters", "map_data", "models"]   # whose late scripts come first: the title's set and the map begin the moment the menu is there...
const MAP_GOES_IN := "load_map"   # ...and at the "" those that this function of main.gd asks for, or one that it calls: they run on the main thread, and the menu would stand still for each
const EDITOR_OPENS := "_enter_editor_mode"   # the same for Creative...
const EDITOR_PANELS := "_build_ui"           # ...and for what editor.gd makes as it opens: its panels name some buildings...
const EDITOR_MAP := ["plants"]               # ...and every building of the map there goes through this one (_made_node)
const NO_ROUND := "(no round needs it)"   # what a getter says of its script if that one can wait till all that a round needs is read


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
	return {"types": types, "acts": PropAnims._build(), "verbs": PropAnims._all_verbs(), "makers": makers, "order": order(), "first": order(late() + movers()).size(), "creative": order(menus()).size(),
			"needs": {"net_game": order(PRESSED + ["net_game"]), "editor": order(PRESSED + for_editor()), "wardrobe": order(["wardrobe"]),
			"map": order(named("main", MAP_GOES_IN).map(func(g: Array) -> String: return g[0]))}}


# Every script that is read behind the menu, and all that they preload, each after what it needs itself: so each is one short piece of work. First those
# that a round may ask for (their number: "first"), then what hosting and joining take, then the other props ("creative": till here), then Creative's and
# the buildings'. ("needs": what a button takes that may be pressed before its turn has come.)
static func order(whose := menus() + creative()) -> Array:
	var out := []
	for n: String in whose:
		_after(n, out, {})
	return out


static func menus() -> Array:
	return late() + movers() + late(true) + kits()


# editor.gd, the building scripts nobody has asked for yet (a map opened there may want any of them), and what draws some of the props: they come with the
# props of a round, but there any prop may be put down next (main.PROP_PARTS).
static func creative() -> Array:
	var parts := RegEx.create_from_string("const PROP_PARTS := \\[([^\\]]*)\\]").search(text("main")).get_string(1)
	return ["editor"] + getters("hollow_buildings").map(func(g: Array) -> String: return g[0]) \
			+ RegEx.create_from_string("\"(\\w+)\"").search_all(parts).map(func(m: RegExMatch) -> String: return m.get_string(1))


# What the start leaves for later: each script that main.gd, or one that comes along with it, only reads at its first use (`static var X: GDScript:` with a `get:` that loads it).
# `no_round`: those that say so, else the others.
static func late(no_round := false) -> Array:
	var from := with_main().keys()
	var whose := SOONEST.filter(func(n: String) -> bool: return n == "" or n in from) + from.filter(func(n: String) -> bool: return not n in SOONEST)
	var out := {}
	var other := {}
	for n: String in PRESSED:
		(other if no_round else out)[n] = true
	for n: String in whose:
		for g: Array in getters(n) if n != "" else named("main", MAP_GOES_IN):
			(out if g[1] == no_round else other)[g[0]] = true
	return out.keys().filter(func(n: String) -> bool: return not no_round or not other.has(n))


# main.gd and every script it brings along, by its preloads and theirs: name -> who brings it.
static func with_main() -> Dictionary:
	var by := {"main": ""}
	var next := ["main"]
	while not next.is_empty():
		var n: String = next.pop_front()
		for d: String in preloads(n):
			if not by.has(d):
				by[d] = n
				next.append(d)
	return by


# The scripts that this one reads at a first use: [name, does it say that no round needs it].
static var _rx_late: RegEx
static var _rx_load: RegEx

static func getters(n: String) -> Array:
	return getters_in(text(n))


static func getters_in(its: String) -> Array:
	if _rx_late == null:
		_rx_late = RegEx.create_from_string("(?m)^static var \\w+: GDScript:([^\\n]*)\\n\\tget:[^\\n]*((?:\\n\\t\\t[^\\n]*)+)")
		_rx_load = RegEx.create_from_string("(?<!pre)load\\(\"res://scripts/([^\"]+)\\.gd\"\\)")
	var out := []
	for m in _rx_late.search_all(its):
		for l in _rx_load.search_all(m.get_string(2)):
			out.append([l.get_string(1), m.get_string(1).contains(NO_ROUND)])
	return out


# Creative, pressed at once: whatever its way in and its panels ask for is read before they do, one after the other, and the loading screen goes on.
static func for_editor() -> Array:
	var out := named("main", EDITOR_OPENS).map(func(g: Array) -> String: return g[0]) + ["editor"] + EDITOR_MAP
	var its := told("editor", EDITOR_PANELS, "_build_")   # (the lists of all there is to put down: as they are opened)
	for m in RegEx.create_from_string("(?m)^static var (\\w+): GDScript:[^\\n]*\\n\\tget:").search_all(text("hollow_buildings")):
		if RegEx.create_from_string("\\bHollowBuildings\\.%s\\b" % m.get_string(1)).search(its) != null:
			out += getters_in(text("hollow_buildings").substr(m.get_start(), 400)).slice(0, 1).map(func(g: Array) -> String: return g[0])
	return out


# Those of a script's getters that this function of it names, or one that it calls.
static func named(n: String, start: String) -> Array:
	var its := told(n, start)
	var out := []
	for m in RegEx.create_from_string("(?m)^static var (\\w+): GDScript:[^\\n]*\\n\\tget:").search_all(text(n)):
		if RegEx.create_from_string("\\b%s\\." % m.get_string(1)).search(its) != null:
			out += getters_in(text(n).substr(m.get_start(), 400)).slice(0, 1)
	return out


# What stands in this function, and in those of the same script that it calls (`only`: if their names begin like this).
static func told(n: String, start: String, only := "") -> String:
	var funcs := {}
	for m in RegEx.create_from_string("(?m)^(?:static )?func (\\w+)\\([^\\n]*((?:\\n(?:[\\t#][^\\n]*)?)+)").search_all(text(n)):
		funcs[m.get_string(1)] = m.get_string(2)
	var calls := RegEx.create_from_string("(?<![\\w.])\\w+(?=\\(|\\.bind\\(|\\.call)")
	var out := ""
	var next := [start]
	while not next.is_empty():
		var its: String = funcs.get(next[0], "")
		funcs.erase(next.pop_front())
		out += its
		next += calls.search_all(its).map(func(m: RegExMatch) -> String: return m.get_string()).filter(func(f: String) -> bool: return funcs.has(f) and f.begins_with(only))
	return out


static func text(n: String) -> String:
	return FileAccess.get_file_as_string("res://scripts/%s.gd" % n).replace("\r", "")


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
		_rx = RegEx.create_from_string("(?:preload\\(|extends )\"res://scripts/([^\"]+)\\.gd\"")
	var t := text(n)
	var out := []
	for m in _rx.search_all(t):   # (several may stand in one line, but not behind a #)
		if not t.substr(t.rfind("\n", m.get_start()) + 1, m.get_start() - t.rfind("\n", m.get_start()) - 1).contains("#"):
			out.append(m.get_string(1))
	return out
