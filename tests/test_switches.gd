# What the released game may be told on its command line (scripts/switches.gd): only a player's two switches. The tests' and
# tools' switches work from source, and the tests' own player isn't in the released game at all.
#   godot --headless -s res://tests/test_switches.gd
extends SceneTree

const Switches = preload("res://scripts/switches.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var code := FileAccess.get_file_as_string("res://scripts/main.gd").replace("\r", "")
	var at := code.find("func _handle_command_line()")
	var body := code.substr(at, code.find("\n\n\n", at) - at)

	# From source: all of it, as the tests ask for it.
	check(not Switches.released(), "this run is no released game")
	check(Switches.read(PackedStringArray(["--host", "--name=Ted", "--map=res://a=b.json", "--steam=127.0.0.1:27916"]))
			== {"host": "true", "name": "Ted", "map": "res://a=b.json", "steam": "127.0.0.1:27916"}, "from source every switch arrives, with what was given")

	# Released: every switch main.gd knows, bare and with something given, together and alone.
	var find := RegEx.create_from_string("args\\.(?:has|get)\\(\"([a-z-]+)\"|args\\[\"([a-z-]+)\"\\]")
	var known := {}
	for m in find.search_all(body):
		known[m.get_string(1) + m.get_string(2)] = true
	check(known.size() >= 20 and known.has("autobot") and known.has("roles") and known.has("steam"), "main.gd's switches were found (%d)" % known.size())
	var line := PackedStringArray()
	for k: String in known:
		line.append("--" + k)
		line.append("--%s=1" % k)
		var bare := Switches.read(PackedStringArray(["--" + k]), true)
		check(bare == ({k: "true"} if k in Switches.PLAYERS else {}), "released: --%s %s" % [k, "arrives" if k in Switches.PLAYERS else "is nothing"])
		check(Switches.read(PackedStringArray(["--%s=1" % k]), true).is_empty(), "released: --%s=1 is nothing" % k)
	check(Switches.read(line, true) == {"steam": "true", "check-bodies": "true", "check-shaders": "true"}, "released: all of them at once leave the players' three")
	for odd: String in ["autobot", "-autobot", "----autobot", "steam", "+steam", "--", "--=", "--steam=", "--steam=127.0.0.1:27916", "--Steam"]:
		check(Switches.read(PackedStringArray([odd]), true).is_empty(), "released: \"%s\" is nothing" % odd)
	check(Switches.read(PackedStringArray(["+connect_lobby", "109775240000000001", "--steam"]), true) == {"steam": "true"}, "released: a Steam invite's own words don't get in the way")

	# main.gd asks here and nowhere else, and doesn't need the tests' player to start.
	check(body.contains("Switches.read(OS.get_cmdline_user_args())") and body.count("get_cmdline_user_args") == 1, "main.gd reads its command line through switches.gd")
	var names_it := []
	for n in DirAccess.get_files_at("res://scripts"):
		if n.ends_with(".gd") and FileAccess.get_file_as_string("res://scripts/" + n).contains("preload(\"res://scripts/autobot.gd\")"):
			names_it.append(n)
	check(names_it.is_empty(), "no script needs the tests' player just to load %s" % [names_it])
	var presets := ConfigFile.new()
	check(presets.load("res://export_presets.cfg") == OK, "the export presets can be read")
	var builds := 0
	for s in presets.get_sections():
		if not presets.has_section_key(s, "exclude_filter"):
			continue
		builds += 1
		var out := Array(str(presets.get_value(s, "exclude_filter")).split(",")).map(func(e: String) -> String: return e.strip_edges())
		check("scripts/autobot.gd" in out and "tests/*" in out and "tools/*" in out, "%s: tests, tools and the tests' player stay out" % presets.get_value(s, "name"))
	check(builds >= 2, "both builds were looked at (%d)" % builds)
	print("ALL PASSED" if failures == 0 else "%d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)
