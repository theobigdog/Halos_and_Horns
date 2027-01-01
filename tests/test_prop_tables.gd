# What a finished game takes out of one file instead of asking every script of a prop (prop_kits.gd, tools/make_prop_tables.gd): the same as those scripts say,
# to the last letter and kind of number, and none of them read before the menu, nor any other that a start leaves for later.
#   godot --headless -s res://tests/test_prop_tables.gd
extends SceneTree

const Kits = preload("res://scripts/prop_kits.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Tool = preload("res://tools/make_prop_tables.gd")
const TMP := "user://test_props.tables"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	_file()
	_written_out()
	_order()
	_creative()
	await _queue()
	_who_reads()
	_release()
	print("%d failures" % failures)
	quit(1 if failures > 0 else 0)


# ---------------- the file, made and read as a release does it ----------------

func _file() -> void:
	var live := Tool.tables()
	check(live["types"].size() > 600 and live["acts"].size() > 350 and live["makers"].size() > 400 and live["verbs"].size() > 100, "asked one by one they tell of %d props, %d that do something, %d made by a script, %d words for E"
			% [live["types"].size(), live["acts"].size(), live["makers"].size(), live["verbs"].size()])
	for what in ["types", "acts", "verbs", "makers", "order", "needs"]:
		var odd := _not_data(live[what], what)
		check(odd == "", "%s is plain data, nothing in it that a file can't hold%s" % [what, "" if odd == "" else ": " + odd])
	check(Kits._tables.is_empty() and Kits.table("types") == null, "from source no file is asked")
	check(Kits.write(TMP, live), "it can be written")
	var was := Kits._tables
	Kits._tables = Kits.read(TMP)
	for w in [["types", PropLib._types(), PropLib._build_types()], ["acts", PropAnims._table(), PropAnims._build()], ["verbs", PropAnims._verbs(), PropAnims._all_verbs()],
			["makers", Kits.table("makers"), live["makers"]], ["order", Kits.table("order"), live["order"]], ["first", Kits.table("first"), live["first"]], ["creative", Kits.table("creative"), live["creative"]], ["needs", Kits.table("needs"), live["needs"]]]:
		var other := _other(w[1], w[2], w[0])
		check(other == "", "%s out of the file is what the scripts say: every value, every kind of value, in the same order%s" % [w[0], "" if other == "" else ": " + other])
	PropLib._makers = Kits.table("makers")
	var off: Array = live["makers"].keys().filter(func(t): return PropLib.maker(t) != live["makers"][t])
	check(off.is_empty() and PropLib.maker("painting=1-2-3") == "paintings" and PropLib.maker("barrel") == "", "...and who makes which prop, a painting of one's own too (%s)" % [off.slice(0, 5)])
	PropLib._makers = null
	Kits._tables = was

	# (one it can't use: as if there were none)
	check(Kits.read("user://no_such.tables").is_empty(), "no file: nothing")
	var bytes := FileAccess.get_file_as_bytes(TMP)
	var body := var_to_bytes({"format": Kits.FORMAT + 1, "types": {}})
	for w in [["of another format", _packed(body)], ["empty", PackedByteArray()], ["cut short", bytes.slice(0, bytes.size() / 2)], ["of something else", "a text, and a long one at that".to_utf8_buffer()]]:
		var f := FileAccess.open(TMP, FileAccess.WRITE)
		f.store_buffer(w[1])
		f.close()
		check(Kits.read(TMP).is_empty(), "one %s: nothing" % w[0])
	DirAccess.remove_absolute(TMP)

	# (a build made here would take one that lies there. The release makes its own)
	if FileAccess.file_exists(Kits.FILE):
		var there := Kits.read(Kits.FILE)
		there.erase("format")
		var other := _other(there, live, "the file")
		check(other == "", "%s is up to date: else run tools/make_prop_tables.gd, or delete it%s" % [Kits.FILE, "" if other == "" else " (%s)" % other])


func _packed(body: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(8)
	out.encode_u64(0, body.size())
	return out + body.compress(FileAccess.COMPRESSION_ZSTD)


# Where the first thing is that is no plain data ("": nowhere).
func _not_data(v: Variant, at: String) -> String:
	if typeof(v) in [TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID]:
		return at
	if v is Dictionary:
		for k in v:
			var odd := _not_data(k, at + " key")
			odd = odd if odd != "" else _not_data(v[k], "%s.%s" % [at, k])
			if odd != "":
				return odd
	if v is Array:
		for i in v.size():
			var odd := _not_data(v[i], "%s[%d]" % [at, i])
			if odd != "":
				return odd
	return ""


# Where the two first differ ("": nowhere). 1 and 1.0 do, and so do "a" and &"a", and the same keys in another order.
func _other(a: Variant, b: Variant, at: String) -> String:
	if typeof(a) != typeof(b):
		return "%s: %s, %s" % [at, type_string(typeof(a)), type_string(typeof(b))]
	if a is Dictionary:
		var k: Array = a.keys()
		var l: Array = b.keys()
		if k.size() != l.size():
			return "%s: %d and %d of them" % [at, k.size(), l.size()]
		for i in k.size():
			var d := _other(k[i], l[i], "%s, key %d" % [at, i])
			d = d if d != "" else _other(a[k[i]], b[l[i]], "%s.%s" % [at, k[i]])
			if d != "":
				return d
		return ""
	if a is Array:
		if a.size() != b.size() or not a.is_same_typed(b):
			return "%s: %d and %d of them, or of another kind" % [at, a.size(), b.size()]
		for i in a.size():
			var d := _other(a[i], b[i], "%s[%d]" % [at, i])
			if d != "":
				return d
		return ""
	return "" if a == b else "%s: %s, %s" % [at, a, b]


# ---------------- what would otherwise be asked of a script for every prop there is ----------------

func _written_out() -> void:
	var small: Array = load("res://scripts/tropical_fruit.gd").SMALL + load("res://scripts/sports_props.gd").SMALL
	var its := PropLib.SMALL.filter(func(t): return t.begins_with("fruit_") or t.begins_with("sport_"))
	check(its == small, "PropLib.SMALL has the small fruit and the small things of the courts that their scripts name (%d)" % small.size())
	check(PropLib.STACK == load("res://scripts/household_props.gd").STACK and PropLib.PAINTING == PropLib.Paintings.PROP and PropLib.PAINTED == PropLib.Paintings.MARK
			and load("res://scripts/lost_props.gd").BROLLY in PropAnims.STATEFUL, "...and the folded clothes, the paintings and the umbrella go by the names their scripts give them")


# ---------------- the scripts themselves, behind the menu ----------------

func _order() -> void:
	var order := Tool.order()
	var kits := Tool.kits()
	check(kits.size() > 45 and kits.all(func(n): return n in order and ResourceLoader.exists("res://scripts/%s.gd" % n)), "all %d scripts that make or move a prop are read behind the menu (%d with what they need)" % [kits.size(), order.size()])
	var early := []
	for i in order.size():
		for d: String in Tool.preloads(order[i]):
			if order.find(d) > i and not order[i] in _before(d, {}):   # (two that need each other come together)
				early.append("%s before %s" % [order[i], d])
	check(early.is_empty(), "...one at a time: each after what it needs itself%s" % ("" if early.is_empty() else ": " + ", ".join(early)))
	var first := order.slice(0, Tool.tables()["first"])
	var late := (Tool.movers() + Tool.late()).filter(func(n): return not n in first)
	check(first.size() > 80 and first.size() < order.size() and late.is_empty() and Tool.movers().size() > 25, "...those first that a round or an E may ask for (%d scripts: a round waits for these alone)%s" % [first.size(), "" if late.is_empty() else ", but not: " + ", ".join(late)])
	# (main.gd, player.gd and the rest read them at their first use: the second half of what was preloaded up to Dec 31)
	var behind := Tool.late() + Tool.late(true)
	check(behind.size() > 50 and behind.all(func(n): return n in order and ResourceLoader.exists("res://scripts/%s.gd" % n)), "...and so are the %d others that no menu needs" % behind.size())
	var waits := Tool.late(true).filter(func(n): return n in first)
	check(Tool.late(true).size() >= 3 and waits.is_empty(), "no round waits for what it doesn't need: %s%s" % [", ".join(Tool.late(true)), "" if waits.is_empty() else ". But something a round needs brings along " + ", ".join(waits)])


# ...then Creative's, and what the building scripts are, which nobody reads before the map is there; and what a button takes that may be pressed before its turn.
func _creative() -> void:
	var all := Tool.order()
	var menus := Tool.order(Tool.menus())
	check(menus == all.slice(0, menus.size()) and not "editor" in menus and "editor" in all and all.size() > menus.size() + 80, "%d come as soon as the menu is up, %d more once the map is there" % [menus.size(), all.size() - menus.size()])
	var HB: GDScript = load("res://scripts/hollow_buildings.gd")
	var without: Array = HB.PARTS.filter(func(part): return not HB._part(part).resource_path.trim_prefix("res://scripts/").trim_suffix(".gd") in all) + main_parts().filter(func(part): return not part in all)
	check(without.is_empty() and main_parts().size() > 20, "...every building's among them, and every prop's that main.gd names%s" % ("" if without.is_empty() else ", but not " + ", ".join(without)))
	var needs: Dictionary = Tool.tables()["needs"]
	var each := {"net_game": ["net_game", "plain_first"], "editor": ["editor", "rides", "plants", "house_shop", "dance_floor"], "wardrobe": ["wardrobe"], "map": ["portal", "power_links", "start_spots", "hollow_buildings"]}
	check(needs.size() == each.size() and needs.keys().all(func(n): return each[n].all(func(s): return s in needs[n]) and needs[n].all(func(s): return s in all and _in_order(s, needs[n]))),
			"for %s it is known what they take, each after what it needs itself" % ", ".join(needs.keys()))


func _in_order(n: String, its: Array) -> bool:
	return Tool.preloads(n).all(func(d): return its.find(d) >= 0 and (its.find(d) < its.find(n) or n in Tool.preloads(d)))


func main_parts() -> Array:
	return (load("res://scripts/main.gd") as GDScript).get_script_constant_map()["PROP_PARTS"]


# The thread that reads them: in order, what somebody waits for before the rest, and Creative's only while nobody plays. (With scripts nobody else here has read, and a table of its own.)
func _queue() -> void:
	var was := Kits._tables
	var six := []
	var taken := {}
	for f in DirAccess.get_files_at("res://scripts"):
		var n := f.get_basename()
		if f.ends_with(".gd") and six.size() < 6 and not Kits.there(n):
			var its := Tool.order([n]).filter(func(x): return not Kits.there(x))
			if its.size() < 5 and not its.any(func(x): return taken.has(x)):
				six.append(n)
				for x in its:
					taken[x] = true
	check(six.size() == 6, "scripts that nobody has read here: %s" % ", ".join(six))
	Kits._tables = {"order": Tool.order(six.slice(0, 5)), "first": Tool.order(six.slice(0, 2)).size(), "creative": Tool.order(six.slice(0, 3)).size(), "needs": {"a button": Tool.order([six[5]])}}
	check(not Kits.reading() and not Kits.at_it() and not Kits.coming(six[0]) and not Kits.coming("a button"), "nothing is on its way")
	Kits.busy = true
	Kits.rest = true
	Kits.read_on()
	Kits.soon("a button")
	check(Kits.reading() and Kits.at_it() and Kits.coming(six[2]) and Kits.coming("a button") and Kits.coming(six[5]) and not Kits.coming(six[3]) and not Kits.coming("no_such_script"), "what a round needs is, and what somebody waits for, but not Creative's")
	while Kits.coming("a button"):
		await process_frame
	var still := Kits.coming(six[2])
	await create_timer(0.1).timeout
	check(Kits.there(six[5]) and not six.slice(0, 5).any(Kits.there), "while the main thread is at much work, only what somebody asked for is read")
	Kits.rest = false
	while Kits._going:
		await process_frame
	check(still and Kits.there(six[5]) and six.slice(0, 3).all(Kits.there) and not Kits.reading() and not Kits.there(six[3]), "...and in the end they are there")
	Kits.read_on(true)
	while Kits._going:
		await process_frame
	check(not Kits.there(six[3]) and not Kits.coming(six[3]), "while somebody plays Creative's aren't read")
	Kits.busy = false
	Kits.read_on(true)
	check(not Kits.reading() and (Kits.coming(six[4]) or Kits.there(six[4])), "...then they are, and no round waits for those")
	while Kits._going:
		await process_frame
	check(Kits.there(six[3]) and Kits.there(six[4]) and not Kits.coming(six[4]) and not Kits.at_it(), "...all of them")
	Kits._tables = was


func _before(n: String, seen: Dictionary) -> Dictionary:
	if not seen.has(n):
		seen[n] = true
		for d: String in Tool.preloads(n):
			_before(d, seen)
	return seen


# One preload of one of them, in any script that the start reads, brings it back before the menu, and what it needs with it. (graphics.gd and first_draw.gd need
# each other: one of them has to ask for the other like this.)
func _who_reads() -> void:
	var by := Tool.with_main()
	var back := []
	for n: String in Tool.kits() + Tool.late() + Tool.late(true):
		if by.has(n) and n != "graphics":
			back.append("%s (preloaded by %s)" % [n, by[n]])
	check(by.size() > 100 and back.is_empty(), "main.gd's preloads, %d scripts, bring none of them along%s" % [by.size(), "" if back.is_empty() else ": " + ", ".join(back)])
	# (A new script that no menu needs is asked for by a getter too: one preload of it brings along all that it preloads itself.)
	check(by.size() < 180, "...and the menu waits for no more scripts than it needs (%d)" % by.size())
	# (what isn't there before the menu may just be on its way on another thread: prop_kits.gd)
	var rx := RegEx.create_from_string("(?m)^static var (\\w+)[^\\n#]*=[^\\n#]*(?<!pre)load\\(\"res://scripts/([^\"]+)\\.gd\"")
	var stuck := []
	var others := 0
	var all := []
	var dirs := ["res://scripts"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		dirs.append_array(Array(DirAccess.get_directories_at(d)).map(func(n: String) -> String: return d + "/" + n))
		all.append_array(Array(DirAccess.get_files_at(d)).map(func(n: String) -> String: return (d + "/" + n).trim_prefix("res://scripts/")))
	for n: String in all:
		if n.ends_with(".gd"):
			for m in rx.search_all(FileAccess.get_file_as_string("res://scripts/" + n)):
				others += 1
				if not by.has(m.get_string(2)):
					stuck.append("%s %s (%s.gd)" % [n, m.get_string(1), m.get_string(2)])
	check(others > 5 and stuck.is_empty(), "no script load()s another one as it is read, unless that one has long been there: two threads could wait for each other for ever (%d)%s" % [others, "" if stuck.is_empty() else ": " + ", ".join(stuck)])


# ---------------- the release ----------------

func _release() -> void:
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	var n := 0
	var without := []
	while presets.has_section("preset.%d" % n):
		var takes := Array(str(presets.get_value("preset.%d" % n, "include_filter")).split(",")).map(func(x): return x.strip_edges())
		if not takes.any(func(x): return Kits.FILE.trim_prefix("res://").match(x)):
			without.append(presets.get_value("preset.%d" % n, "name"))
		n += 1
	check(n == 4 and without.is_empty(), "every build takes the file along%s" % ("" if without.is_empty() else ", but not " + ", ".join(without)))
	var flow := FileAccess.get_file_as_string("res://.github/workflows/release-builds.yml").replace("\r", "")
	var made := flow.find("res://tools/make_prop_tables.gd\n")
	check(made > 0 and made < flow.find("--export-release") and flow.contains("make_prop_tables.gd -- --check\n") and flow.find('grep -aq "%s"' % Kits.FILE.trim_prefix("res://")) > flow.find("--export-release"),
			"the release workflow makes it first, compares it, and asks for it in the finished game")
