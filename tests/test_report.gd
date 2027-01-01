# "Save a report" (scripts/report.gd, report_scrub.gd, menu_report.gd). Above all: nobody's name, room code, address, key or
# folder may be in the text, from this run's log or from an earlier one's, whose players this run never met.
#   godot --headless --fixed-fps 60 -s res://tests/test_report.gd
# Every name here is invented. A print that is new or was changed is tried by `_every_print`: if a name comes through, give
# the line a row in report_scrub.gd, or, if that place can only hold the game's own words, a line in OWN_WORDS below.
extends SceneTree

const Scrub = preload("res://scripts/report_scrub.gd")
const Report = preload("res://scripts/report.gd")
const DIR := "user://report_test"

# As people type them: spaces, marks, accents, and words the log itself uses.
const NAMES := ["Zorblax Quinn", "Ørla-Kräx", "Mr. Vex's Cat", "wee: Grimpel", "Pipkin joined", "Tamsyn, Blodwyn", "x[Krull]!", "Wobbletop"]
const EARLIER := ["Fennimore Dask", "Übbo's Gnash", "Lil' Thrumble"]   # (only an earlier run met these)
# What must not be left of any of it.
const TELLS := ["zorblax", "quinn", "ørla", "kräx", "vex", "grimpel", "pipkin", "tamsyn", "blodwyn", "krull", "wobbletop", "fennimore", "dask", "übbo", "gnash", "thrumble",
	"KX4PZ", "QQ7WM", "TT9HB", "203.0.113", "198.51.100", "2001:db8", "fe80", "exampleton", "HHV1", "deadbeef", "kQ9zT", "Gertrude", "Snodgrass", "Moated Grange", "Aunt Petunia",
	"secret-lair", "00-1A-2B", "7656119"]
# Places in a print that look as if they could hold a name, and can't: [the start of the print, what stands there].
const OWN_WORDS := [
	["[bodies] kept the pieces of ", ["who"]],   # (a skin's)
	["[closing] ", ["what", "said[-1]"]], ["Zorblax Quinn", ["said[-1]"]],   # (closing_log.gd: its own steps)
	["[game] version ", ["OS.get_name()"]],   # (Windows or Linux)
	["boot: ", ["what", "\" (the engine started %d ms before)\" % _boot_ms if what == \"start\" else \"\"", "\"; \".join(said)"]],
	["title stage: ", ["what"]], ["frames: job ", ["what"]],   # (off_main.gd: what it is that takes so long)
	["[host] round over: ", ["message"]],   # (_end_round's five)
	["[net] a player's connection was lost (", ["how"]],   # (left_how: its own words)
	["[perf] ", ["d[\"why\"]", "Graphics.PRESET_NAMES[d[\"preset\"]]", "Graphics.PRESET_NAMES[preset]", "Graphics.PRESET_NAMES[to]"]],
	["[updater] failed: ", ["reason"]],
	["[steam] no game: ", ["why"]],   # (steam_peer.gd _fail: its own words)
	["[host] somebody who hadn't joined yet was put out: ", ["what"]],   # (room_limits.gd came, was_read: its own words)
]

var main: Node
var failures := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	failures += int(not ok)


func _initialize() -> void:
	_go.call_deferred()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func press(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
	Input.flush_buffered_events()
	await frames(2)


# What is left of anything private in a text.
func tells(text: String) -> Array:
	return TELLS.filter(func(t): return text.findn(t) >= 0)


func _go() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for n in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(n))
	_lines()
	_every_print()
	_shape()
	await _whole()
	await _file()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await frames(3)
	await _window()
	await _crashed()
	await _twice()
	await _password()
	print("%d failures" % failures)
	main.queue_free()
	await frames(3)
	quit(1 if failures > 0 else 0)


# ---------------------------------------------------------------- one line at a time

func _lines() -> void:
	var s := Scrub.new()
	s.shipped = {"Battleground": true, "Cloud Nine": true}
	var bad := []
	for who: String in NAMES:
		for line: String in ["[host] %s joined", "[host] %s left (connection lost, last heard 3.2 s before)", "[host] %s was caught", "[host] %s +12 Hatred: Standing near an angel", "[news] %s was exorcised!", "[news] %s was redeemed!",
				"[host] blocked %s: throwing while exhausted", "[host] kicked %s: The host kicked you.", "[host] %s's hit claim on %s accepted", "[chat] (All) %s: come to my place", "[note] %s may be cheating: the host keeps having to refuse their moves. (Esc, Players)"]:
			var said := s.clean(line.replace("%s", who))
			if said == "" or not tells(said).is_empty() or who.to_lower() in said.to_lower():
				bad.append("%s -> %s" % [line.replace("%s", who), said])
	check(bad.is_empty(), "names go, whatever is in them, and the line stays %s" % [bad])
	check(s.clean("[host] Wobbletop was caught") == s.clean("[host] WOBBLETOP was caught"), "a name in other capitals is the same player")
	for want: Array in [
			["[room] code KX4PZ", "[room] code (room code)"],
			["WARNING: [relay] back in room KX4PZ, nothing lost", "WARNING: [relay] back in room (room code), nothing lost"],
			["WARNING: [steam] closed (1002 Fennimore Dask): joined, room KX4PZ, connected 66 s, quiet for 20 ms before", "WARNING: [steam] closed (1002 (left out)): joined, room (room code), connected 66 s, quiet for 20 ms before"],
			["WARNING: [steam] the plugin at C:/Users/Gertrude Snodgrass/steam/steam.gdextension didn't load (2)", "WARNING: [steam] the plugin at (left out) didn't load (2)"],
			["[net] map: Battleground (1.2 s)", "[net] map: Battleground (1.2 s)"],
			["[net] map: Aunt Petunia's Attic (1.2 s)", "[net] map: %s (1.2 s)" % Scrub.MAP],
			["[host] vote for the next map: Cloud Nine, Aunt Petunia's Attic", "[host] vote for the next map: Cloud Nine, %s" % Scrub.MAP],
			["[host] joined players' throws: Wobbletop 5 throws/2 hits, Zorblax Quinn 9 throws/9 hits", "[host] joined players' throws: %s 5 throws/2 hits, %s 9 throws/9 hits" % [s.name_of("Wobbletop"), s.name_of("zorblax quinn")]],
			["ERROR: Couldn't wait for Vulkan fence (VkResult error -4).", "ERROR: Couldn't wait for Vulkan fence (VkResult error -4)."],
			["   at: fence_wait (drivers/vulkan/rendering_device_driver_vulkan.cpp:3055)", "   at: fence_wait (drivers/vulkan/rendering_device_driver_vulkan.cpp:3055)"],
			["Vulkan 1.4.341 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 Laptop GPU", "Vulkan 1.4.341 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 Laptop GPU"],
			["WARNING: [net] connection ended: The host left the game. (mode online, building false)", "WARNING: [net] connection ended: The host left the game. (mode online, building false)"],
			["WARNING: [net] connection ended: Fennimore Dask is a cheat (mode online, building false)", "WARNING: [net] connection ended: (left out) (mode online, building false)"],
			["WARNING: Moated Grange.json was damaged: its copy (Moated Grange.json.bak) is used", "WARNING: (left out) was damaged: its copy (left out) is used"],
			["[net] rules: Standard rules", "[net] rules: Standard rules"],
			# (it can be read in the middle of a round: never which prop somebody is, nor where)
			["[aura] demon (barrel) shows fast_hatred", "[aura] demon (left out) shows fast_hatred"],
			["[decider] a demon possessed a barrel", "[decider] a demon possessed a (left out)"],
			["[host] blocked Wobbletop: changed into a barrel with none near", "[host] blocked %s: changed into (left out)" % s.name_of("Wobbletop")],
			["[host] blocked Wobbletop: going through a wall as a barrel (from (1.0, 2.0, 3.0) to (1.5, 2.0, 3.0))", "[host] blocked %s: going through a wall(left out)" % s.name_of("Wobbletop")],
			["[host] blocked Wobbletop: moving too fast (9.0 m in 0.20 s, from (1.0, 2.0, 3.0) to (1.5, 2.0, 3.0))", "[host] blocked %s: moving too fast (9.0 m in 0.20 s, from (left out) to (left out))" % s.name_of("Wobbletop")],
			["[host] blocked Wobbletop: floating without flying (at (1.0, 2.0, 3.0), 4.0 m up)", "[host] blocked %s: floating without flying (left out)" % s.name_of("Wobbletop")],
			["[host] blocked Wobbletop: going up higher than anything takes them (at (1.0, 2.0, 3.0), 4.0 m at most)", "[host] blocked %s: going up higher than anything takes them (at (left out), 4.0 m at most)" % s.name_of("Wobbletop")],
			["[host] blocked Wobbletop: under the ground (1.0, 2.0, 3.0)", "[host] blocked %s: under the ground (left out)" % s.name_of("Wobbletop")],
			["[host] Wobbletop was in the ground at (1.0, 2.0, 3.0): put on top of it", "[host] %s was in the ground at (left out): put on top of it" % s.name_of("Wobbletop")],
			["[host] Wobbletop was wedged between things at (1.0, 2.0, 3.0), and pushing: moved out to (1.5, 2.0, 3.0)", "[host] %s was wedged between things at (left out), and pushing: moved out to (left out)" % s.name_of("Wobbletop")],
			["       [0] _log_end (res://scripts/relay_peer.gd:103)", "       [0] _log_end (res://scripts/relay_peer.gd:103)"],
			["ERROR: Can't open file 'user://maps/Moated Grange.json'.", "ERROR: Can't open file 'user://maps/(a file)"],
			["ERROR: Cannot open file 'C:\\Users\\Gertrude Snodgrass\\AppData\\Roaming\\x.res'.", "ERROR: Cannot open file '%s" % Scrub.FOLDER],
			["ERROR: Cannot open file '/home/gertrude/games/x.res'.", "ERROR: Cannot open file '%s" % Scrub.FOLDER],
			["ERROR: Cannot open file '//SNODGRASS-NAS/Users/gertrude/maps/x.json'.", "ERROR: Cannot open file '%s" % Scrub.FOLDER],
			["ERROR: Cannot open file '//SNODGRASS-NAS/My maps/x.json'.", "ERROR: Cannot open file '%s" % Scrub.FOLDER],
			["ERROR: Cannot open file '\\\\SNODGRASS-NAS\\My maps\\x.json'.", "ERROR: Cannot open file '%s" % Scrub.FOLDER],
			["ERROR: Cannot open file 'file:///C:/Users/Gertrude Snodgrass/x.json'.", "ERROR: Cannot open file '%s" % Scrub.FOLDER],
			["ERROR: Cannot open file 'smb://nas/My maps/gertrude/x.json'.", "ERROR: Cannot open file '%s" % Scrub.FOLDER],
			["ERROR: No answer from 203.0.113.77:7777.", "ERROR: No answer from %s." % Scrub.ADDRESS],
			["ERROR: No answer from [2001:db8::17]:7777", "ERROR: No answer from %s" % Scrub.ADDRESS],
			["ERROR: No answer from fe80::1c2b:3a4d%eth0 at 07:12:33", "ERROR: No answer from %s at 07:12:33" % Scrub.ADDRESS],
			["ERROR: Can't resolve play.exampleton.net", "ERROR: Can't resolve %s" % Scrub.ADDRESS],
			["ERROR: wss://relay.exampleton.net/room?c=KX4PZ failed", "ERROR: %s failed" % Scrub.ADDRESS],
			["SCRIPT ERROR: Invalid access to property or key 'Fennimore Dask' on a base object of type 'Dictionary'.", "SCRIPT ERROR: Invalid access to property or key '(a word)' on a base object of type 'Dictionary'."],
			["SCRIPT ERROR: Invalid access to property or key 'global_position' on a base object of type 'Nil'.", "SCRIPT ERROR: Invalid access to property or key 'global_position' on a base object of type 'Nil'."],
			["Fennimore Dask lives at 5 Snodgrass Lane", ""], ["[host] Fennimore Dask does something new", ""], ["[brandnew] Fennimore Dask", ""]]:
		var said := s.clean(want[0])
		check(said == want[1], ("\"%s\" -> \"%s\"" % [want[0], said]).replace("SCRIPT ERROR", "SCRIPT-ERROR"))   # (run_all.sh counts those words)
	check(s.left_out == 3, "...the three of no known kind are counted (%d)" % s.left_out)


# ---------------------------------------------------------------- every print there is

func _every_print() -> void:
	var tried := 0
	var bad := []
	var seen := []
	for n in DirAccess.get_files_at("res://scripts"):
		if not n.ends_with(".gd") or n == "autobot.gd":   # (the tests' own players)
			continue
		var code := FileAccess.get_file_as_string("res://scripts/" + n).replace("\r", "")
		for start: String in ["print(", "push_warning(", "push_error("]:
			var at := code.find(start)
			while at >= 0:
				var alone := at == 0 or not Scrub._letter(code[at - 1]) and code[at - 1] != "."
				var line_start := code.rfind("\n", at) + 1
				if alone and not "#" in code.substr(line_start, at - line_start) and code.substr(line_start, at - line_start).count("\"") % 2 == 0:
					var said := _filled(_inside(code, at + start.length()))
					if said[0] != "":
						tried += 1
						for line: String in ([said[0]] if start == "print(" else ["%s: %s" % ["WARNING" if "warn" in start else "ERROR", said[0]]]):
							var s := Scrub.new()
							var out := s.clean(line)
							if line.begins_with("[host]") and "(1.0, 2.0" in out:
								bad.append("%s: %s   (a place)" % [n, out])
							if not tells(out).is_empty() and not OWN_WORDS.any(func(w): return said[0].begins_with(w[0]) and said[1].all(func(e): return e in w[1])):
								bad.append("%s: %s   (%s)" % [n, out, said[1]])
							if out != "":
								seen.append(line)
				at = code.find(start, at + 1)
	check(tried > 120, "every print in scripts/ is read (%d)" % tried)
	check(bad.is_empty(), "none of them gives a name away:\n      %s" % "\n      ".join(bad))
	check(seen.size() > 100, "...and most still say something (%d)" % seen.size())


# From just after a bracket to the one that closes it.
func _inside(code: String, from: int) -> String:
	var deep := 1
	var quoted := false
	var i := from
	while i < code.length():
		var c := code[i]
		if quoted:
			if c == "\\":
				i += 1
			elif c == "\"":
				quoted = false
		elif c == "\"":
			quoted = true
		elif c in "([{":
			deep += 1
		elif c in ")]}":
			deep -= 1
			if deep == 0:
				break
		i += 1
	return code.substr(from, i - from)


func _parts(text: String, by: String) -> Array:
	var out := [""]
	var deep := 0
	var quoted := false
	var i := 0
	while i < text.length():
		var c := text[i]
		if c == "\\" and quoted:
			out[-1] += text.substr(i, 2)
			i += 2
			continue
		if c == "\"":
			quoted = not quoted
		elif not quoted:
			deep += int(c in "([{") - int(c in ")]}")
			if deep == 0 and text.substr(i, by.length()) == by:
				out.append("")
				i += by.length()
				continue
		out[-1] += c
		i += 1
	return out.map(func(t): return t.strip_edges())


# The line a print would write, with a name wherever something stands that could be one: [the line, those places].
func _filled(call: String) -> Array:
	var out := ""
	var places := []
	for part: String in _parts(call, ","):
		for bit: String in _parts(part, " + "):
			if bit.begins_with("("):
				bit = bit.trim_prefix("(").trim_suffix(")")
			var halves := _parts(bit, " % ")
			if not halves[0].begins_with("\""):
				out += _stands(halves[0], places)
				continue
			var fmt: String = halves[0].substr(1, halves[0].rfind("\"") - 1).c_unescape()
			var args := []
			if halves.size() > 1:
				args = _parts(halves[1].substr(1, halves[1].rfind("]") - 1), ",") if halves[1].begins_with("[") else [halves[1]]
			var i := 0
			while i < fmt.length():
				if fmt[i] != "%" or halves.size() < 2:
					out += fmt[i]
					i += 1
					continue
				var j := i + 1
				while j < fmt.length() and not fmt[j] in "sdfvxc%":
					j += 1
				var how := fmt[j] if j < fmt.length() else ""
				if how == "%":
					out += "%"
				else:
					var arg: String = args.pop_front() if not args.is_empty() else ""
					out += _stands(arg, places) if how == "s" else ("(1.0, 2.0, 3.0)" if how == "v" else "7")
				i = j + 1
	return [out, places]


var _private := RegEx.create_from_string("(?i)name|get_file\\(|sender|\\bwho\\b|\\brec\\b|peers|code|address|path|\\bdir\\b|target|text|\\bline\\b|\\bwhat\\b|message|news|\\blast\\b|stats|pings|\\bsaid\\b|author|reason|more|paths|chosen|\\bwhy\\b|\\bhow\\b|\\bform\\b|type_name")

func _stands(arg: String, places: Array) -> String:
	if _private.search(arg) == null or arg.begins_with("_short("):
		return "(1.0, 2.0, 3.0)" if arg.begins_with("_short(") else "seven"
	places.append(arg)
	return "Zorblax Quinn"


# ---------------------------------------------------------------- folding, cutting, endings

func _shape() -> void:
	var many := PackedStringArray(["a"])
	for i in 412:
		many.append("the same")
	many.append("b")
	check(Array(Report.fold(many)) == ["a", "the same   x 412", "b"], "a line said 412 times is said once")
	var blocks := PackedStringArray()
	for i in 500:
		blocks.append_array(["ERROR: x", "   at: y", "   at: z"])
	check(Array(Report.fold(blocks)) == ["ERROR: x", "   at: y", "   at: z", "      (these 3 lines x 500)"], "...and so is an error with its places")
	var long := PackedStringArray()
	for i in 3000:
		long.append("line %d" % i)
	var short := Report.cut(long, 5000)
	check("\n".join(short).length() < 5100 and short[0] == "line 0" and short[-1] == "line 2999" and "lines ..." in short[Report.FIRST_LINES], "a long log keeps its beginning and its end")
	check(Report.cut(long.slice(0, 20), 5000).size() == 20, "...a short one all of it")
	var start := "boot: scripts read in 3 ms\n[net] outfits for 4 players\n"
	for want: Array in [["", "empty", false], [start, "badly", false], [start + "[closing] asked to close (menu): x\n[closing] the scene is gone: y\n", "well", false], [start + "[closing] asked to close (menu): x\n", "closing", false],
			["[net] outfits for 4 players\n", "old", false], [start + "ERROR: Couldn't wait for Vulkan fence (VkResult error -4).\n   at: x\n", "badly", true]]:
		var e := Report.ending(want[0])
		check(e["how"] == want[1] and e["lost"] == want[2], "how a run ended: %s" % [e])


# ---------------------------------------------------------------- a whole report

const HEAD := "Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org\nVulkan 1.4.341 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 4080 Laptop GPU\n\nboot: scripts read in 900 ms\n"

func _hosted(who: Array, code: String) -> String:
	var t := HEAD + "[room] code %s\n" % code
	for n in who:
		t += "[host] %s joined\n[chat] (All) %s: my number is 203.0.113.9 and I am %s\n[bump] player 1882737 shoved crate_12\n[bump] player 1882737 shoved crate_13\n" % [n, n, n]
		t += "[host] %s +5 Hatred: Taunting\n[note] %s reported %s: he said bad things\n[host] %s left\n" % [n, n, who[0], n]
	t += "[news] %s exorcised %s!\n[net] map: Moated Grange (2.0 s)\nWARNING: [net] rescued the map to C:/Users/Gertrude Snodgrass/maps/Moated Grange.json\n" % [who[0], who[1]]
	t += "SCRIPT ERROR: Invalid type in function 'x'. Cannot convert '%s' to int.\n   at: x (res://scripts/net_game.gd:12)\n" % who[1]
	t += "WARNING: [relay] closed []: hosting, room %s, 3 player(s), connected 2473 s, quiet for 12000 ms before, 0 failed send(s), longest standstill 0.3 s (4 s ago): The connection was lost\n" % code
	t += "ERROR: Key HHV1|for Gertrude|all|2026-12-01 kQ9zTq8LmN3xVb7RwYp2Ds5Fg6Hj1Kc4 and deadbeefdeadbeefdeadbeef 76561198000000000 00-1A-2B-3C-4D-5E secret-lair@exampleton.net fe80::1\n"
	return t


func _whole() -> void:
	_put("godot.log", _hosted(NAMES, "KX4PZ"))
	_put("godot2026-12-19T13.48.50.log", _hosted(EARLIER, "QQ7WM") + "ERROR: %s and the room TT9HB\nERROR: Couldn't wait for Vulkan fence (VkResult error -4).\n   at: fence_wait (drivers/vulkan/x.cpp:3055)\n" % EARLIER[2])
	_put("godot2026-12-19T13.26.29.log", "")
	_put("godot2026-12-18T10.00.00.log", _hosted([NAMES[7], EARLIER[0]], "TT9HB") + "[closing] asked to close (menu): x\n[closing] the scene is gone: y\n")
	_put("godot2026-12-17T10.00.00.log", HEAD)
	var r := _reporter()
	r.scrub.hide("Gertrude", "(this PC's user)")
	var all: Array = await r.logs()
	check(all.size() == 5 and all[1]["when"] == "2026-12-19 13:48", "the logs, the newest first (%s)" % [all.map(func(l): return l["when"])])
	var t := Time.get_ticks_msec()
	var text: String = await r.compose([["THIS PC", [["Graphics card", "a card, driver 32.0.15.9186"]]], ["RIGHT NOW", [["Pings", "%s 43 ms" % r.scrub.name_of("Wobbletop")]]]], all)
	print("(put together in %d ms, %d letters)" % [Time.get_ticks_msec() - t, text.length()])
	check(tells(text).is_empty(), "nothing private is left in it %s" % [tells(text)])
	var me: String = r.scrub.name_of(NAMES[7])
	check(text.count("%s joined" % me) == 2 and "Pings:" in text and "%s 43 ms" % me in text, "somebody has the same number in every log (%s)" % me)
	var top := text.left(text.find("THE LOG OF THIS RUN"))
	check("The run before this one did not end the normal way" in top and "The graphics card stopped answering" in top and "over by 2026-12-19 13:48" in top, "a lost graphics card is said at the top, in words")
	check("Of the 3 runs before it" in top and "2 did not end the normal way" in top, "...and the others that ended so are counted")
	check("VkResult error -4" in text and "RTX 4080 Laptop GPU" in text and "32.0.15.9186" in text and "quiet for 12000 ms" in text, "what helps is still there")
	check("[bump] (a prop was shoved)   x 2" in text, "what fills a log for nothing is folded")
	check(Report.WORN in text and Report.NOTHING_SAID in text, "it says that nothing was sent")
	check(r.said("Zorblax Quinn froze in room KX4PZ") == "%s froze in room (room code)" % r.scrub.name_of("zorblax quinn"), "what is typed is cleaned as well")
	r.free()


func _put(called: String, text: String) -> void:
	var f := FileAccess.open(DIR.path_join(called), FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _reporter() -> Node:
	var r := Report.new()
	r.log_path = DIR + "/godot.log"
	r.scrub.shipped = {"Battleground": true}
	root.add_child(r)
	return r


func _file() -> void:
	var r := _reporter()
	var dir := ProjectSettings.globalize_path(DIR)
	var one: String = r.save("Übung\nzwei\n", [dir + "/not there", dir])
	var two: String = r.save("again", [dir])
	check(one.get_base_dir() == dir and one.get_file().begins_with("HalosAndHorns report ") and one.ends_with(".txt"), "a file, in the first folder there is (%s)" % one.get_file())
	check(FileAccess.get_file_as_string(one) == "Übung\nzwei\n", "...with the text, letter for letter")
	check(two != one and FileAccess.get_file_as_string(two) == "again" and FileAccess.get_file_as_string(one) != "again", "another one doesn't write over it (%s)" % two.get_file())
	check(r.save("x", [dir + "/not there"]) == "", "nowhere to write: it says so")
	check(tells(one + two).is_empty() and not OS.get_environment("USERNAME").to_lower() in one.get_file().to_lower(), "nobody's name is in the file's")
	for p in [one, two]:
		DirAccess.remove_absolute(p)
	r.free()
	# after a power cut: stretches of zeros in the log
	var zeros := PackedByteArray()
	zeros.resize(9000)
	var bytes := "the start Ü".to_utf8_buffer() + zeros + "in between".to_utf8_buffer() + zeros.slice(0, 3) + "ERROR: the end\n".to_utf8_buffer()
	check(Report._words(bytes) == "the start Ü\nin between\nERROR: the end\n", "a log with zeros in it is read to its end")
	check(Report._words(bytes + zeros) == "the start Ü\nin between\nERROR: the end\n\n" and Report._words(zeros) == "\n" and Report._words(PackedByteArray()) == "", "...and one that ends in them")


# Closed and opened again before the text was there: the first one gives up, and the second is as if it were alone.
func _twice() -> void:
	var lots := ""
	for i in 400:
		lots += "[net] player %d joined: Zorblax Quinn%d\n[brandnew] %d\n" % [i, i % 3, i]
	_put("godot2026-12-19T13.48.50.log", HEAD + lots)
	var r: Node = main.report
	r.log_path = DIR + "/godot.log"
	var got := [[], []]
	var turn: int = r._turn
	r.tell(func(t): got[0].append(t))
	while r._turn == turn:
		await process_frame
	turn += 1
	r.tell(func(t): got[1].append(t))
	for i in 1200:
		if not got[1].is_empty():
			break
		await process_frame
	await frames(20)
	var alone: String = await r.make()
	var logs := func(t: String) -> String: return t.substr(t.find("THE LOG OF THIS RUN"))
	check(r._turn == turn + 2 and got[1].size() == 1 and "THE LOG OF THIS RUN" in alone and logs.call(got[1][0]) == logs.call(alone), "asked for twice at once, the second is as if it were alone")
	check(got[0].is_empty() or logs.call(got[0][0]) == logs.call(alone), "...and the first gives up, or was done (%s)" % ["gave up" if got[0].is_empty() else "done"])
	main.open_report()
	main.close_report()
	main.open_report()
	for i in 1200:
		if main.menu_pages["report"]._text != "":
			break
		await process_frame
	check(logs.call(main.menu_pages["report"]._text) == logs.call(alone), "a page closed at once and opened again has the whole text")
	main.close_report()
	await frames(5)


# ---------------------------------------------------------------- the page

func _window() -> void:
	main.report.log_path = DIR + "/godot.log"
	main.my_name = "Wobbletop"
	main.join_address = "KX4PZ"
	root.size = Vector2i(1920, 1080)
	# from Settings, in the main menu
	main.open_settings("help")
	await frames(2)
	check("Save a report" in main.menus.words() and main.menus.button("Make one") != null and main.menus.button("Make one").is_visible_in_tree(), "Settings has its button")
	check(main.menus.overflow() == "", "...in a place of its own (%s)" % main.menus.overflow())
	main.menus.press("Make one")
	var s = main.menu_pages["report"]
	check(main.menus.at("report") and main.menus.has_page("settings") and s.paper.is_visible_in_tree() and main._any_panel_open(), "it opens, a step further than Settings")
	check(s.save_button.disabled and "One moment" in s.paper.text, "...nothing can be saved while the logs are read")
	s.report = Desk.new(main.report)   # (never the real desktop)
	for i in 600:
		if s._text != "":
			break
		await process_frame
	check("THE LOG OF THIS RUN" in s.paper.text and "SETTINGS" in s.paper.text and "Graphics card" in s.paper.text, "the whole text is there to read")
	check(tells(s.paper.text).is_empty(), "...with nothing private %s" % [tells(s.paper.text)])
	check("Player 1" in s.paper.text and main.report.scrub.name_of("wobbletop") == "Player 1", "...whoever saves it is Player 1")
	check(not s.paper.editable and s.paper.get_v_scroll_bar().max_value > s.paper.get_v_scroll_bar().page, "...and it scrolls")
	s.typed.text = "it froze as I fell"
	s.typed.text_changed.emit(s.typed.text)
	check(s.paper.text.count("it froze as I fell") == 1 and not Report.NOTHING_SAID in s.paper.text, "what is typed goes in")
	check(s.report.files.is_empty(), "nothing is written before Save")
	s.paper.scroll_vertical = 40
	main.menus.redraw()   # (another size of the window, or of the writing)
	await frames(2)
	check(s.typed.text == "it froze as I fell" and s.paper.text.count("it froze as I fell") == 1 and s.paper.scroll_vertical == 40.0, "...made anew it is all still there, as far down as one was")
	s.save_button.pressed.emit()
	check(s.report.files == [s.paper.text] and "Nothing was sent" in s._told.text and s.report.shown == 1, "Save writes what is shown, and shows the file")
	s.save_button.pressed.emit()
	check(s.report.files.size() == 1 and s.report.shown == 2 and main.menus.button("Show the file") == s.save_button, "...pressed again it only shows it")
	s.typed.text = "it froze as I fell, twice"
	s.typed.text_changed.emit(s.typed.text)
	check(main.menus.button("Save the file") == s.save_button and s.paper.text.count("twice") == 1, "...more typed after that: another file to save")
	s.typed.text_submitted.emit(s.typed.text)
	check(s.report.files.size() == 2 and s.report.files[1] == s.paper.text, "...Enter saves it too")
	await press(KEY_ESCAPE)
	check(main.menus.at("settings") and main.menu_pages["settings"].page == "help", "Esc goes back to Settings, and no further")
	await press(KEY_ESCAPE)
	check(main.menus.at("main") and main.menus.shows("main"), "...and again to the menu")
	main.open_report()
	check(s.typed.text == "" and s.saved == "" and s._text == "", "opened again: a new one")
	main.close_report()
	# from a round
	main.start_practice()
	await frames(5)
	await press(KEY_ESCAPE)
	var wrong: BaseButton = main.menus.button("Something wrong?")
	check(main.menus.shows("esc") and wrong != null and wrong.is_visible_in_tree() and wrong.get_meta("says").text == "Save a report", "the paused round has its button")
	wrong.pressed.emit()
	check(main.menus.at("report") and not main.player.input_enabled, "...and it opens over that")
	for i in 600:
		if s._text != "":
			break
		await process_frame
	check("practice, hiding" in s.paper.text or "practice, hunting" in s.paper.text, "...it says what was being played")
	var round_was: Node = main.round_root
	await press(KEY_R)
	check(main.round_root == round_was, "...R doesn't start the round over behind it")
	await press(KEY_ESCAPE)
	check(main.menus.at("esc"), "...Esc goes back to the paused round")
	main.open_report()
	main._show_menu("")
	await frames(2)
	check(not main.menus.has_page("report") and main.menus.shows("main"), "thrown out of the round behind it: it goes, and the menu is there")
	# every size
	main.open_report()
	for i in 600:
		if s._text != "":
			break
		await process_frame
	s.report = Desk.new(main.report)
	s.save()
	for want in [[1280, 720, 1.0], [1920, 1080, 1.0], [3440, 1440, 1.0], [1024, 768, 1.0], [1920, 1080, 1.5], [1280, 720, 1.5]]:
		root.size = Vector2i(want[0], want[1])
		main.set_ui_scale(want[2])
		await frames(3)
		check(main.menus.overflow() == "", "%d x %d at %d%%: %s" % [want[0], want[1], roundi(want[2] * 100.0), main.menus.overflow()])
		var under: Array = main.menus._page.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree() and s.typed.get_parent().is_ancestor_of(l) and l.get_global_rect().end.x > s.paper.get_global_rect().position.x)
		check(under.is_empty(), "...and nothing of the left runs in under the text %s" % [under.map(func(l): return l.text.left(30))])
		check(s.save_button.is_visible_in_tree() and s._told.get_global_rect().end.y < main.menus.size.y - 1.0 and s.paper.get_visible_line_count() > 8, "...the button, what it says after and enough of the text are there")
	main.set_ui_scale(1.0)
	main.close_report()


class Desk extends RefCounted:   # (report.gd with a desktop that isn't there)
	const NOTHING_SAID := Report.NOTHING_SAID
	var real: Node
	var files := []
	var shown := 0

	func _init(r: Node) -> void:
		real = r

	func tell(who: Callable) -> void:
		real.tell(who)

	func said(t: String) -> String:
		return real.said(t)

	func save(t: String) -> String:
		files.append(t)
		return "C:/Somewhere/Desktop/HalosAndHorns report 2026-12-27 08-00.txt"

	func show_file(_p: String) -> void:
		shown += 1


# ---------------------------------------------------------------- after a game that ended by itself

func _crashed() -> void:
	var r: Node = main.report
	check(not r.watching() and not FileAccess.file_exists(Report.RUNNING.path_join("%d.json" % OS.get_process_id())), "a test leaves no note")
	r._note()
	check(FileAccess.file_exists(Report.RUNNING.path_join("%d.json" % OS.get_process_id())), "a game writes down that it is running")
	r.look_back()
	r.closing()
	check(not FileAccess.file_exists(Report.RUNNING.path_join("%d.json" % OS.get_process_id())), "...and takes that back when it is asked to close")
	r.set_process(true)
	r.crashed = {}
	r.look_back()
	check(r.crashed.is_empty(), "after such a close there is nothing to say")
	var f := FileAccess.open(Report.RUNNING.path_join("4000000.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": "0.21.0", "began": 1000.0, "at": 1840.0, "where": "hosting through the relay server, hunting, on Battleground", "graphics": "Medium", "frames": "In rounds: fine"}))
	f.close()
	r.look_back()
	check(r.crashed.get("graphics", "") == "Medium" and not FileAccess.file_exists(Report.RUNNING.path_join("4000000.json")), "one that was left behind is found, once")
	var was: Dictionary = r.crashed
	r.crashed = {}
	if OS.get_name() == "Windows":   # (Linux asks /proc)
		var other := FileAccess.open(Report.RUNNING.path_join("4000001.json"), FileAccess.WRITE)
		other.store_string("{\"at\": 5.0}")
		other.flush()
		r.look_back()
		check(r.crashed.is_empty() and FileAccess.file_exists(Report.RUNNING.path_join("4000001.json")), "a second copy that is still running keeps its note, and nothing is said")
		other = null
		r.look_back()
		check(not r.crashed.is_empty() and not FileAccess.file_exists(Report.RUNNING.path_join("4000001.json")), "...until it is gone")
		r.crashed = {}
	FileAccess.open(Report.RUNNING.path_join("4000002.json"), FileAccess.WRITE).close()
	r.look_back()
	check(not r.crashed.is_empty() and " ".join(r._last_time([{"when": "", "text": ""}], [{}], [])).begins_with("The run before this one did not end the normal way"), "a note that a power cut left empty counts too")
	r.crashed = was
	root.size = Vector2i(1920, 1080)
	main.offer_report()
	await frames(2)
	var line: BaseButton = main.menus.button("The game closed unexpectedly last time. Save a report?")
	check(line != null and line.is_visible_in_tree() and main.menus.shows("main"), "the title screen says so in one line")
	check(main.menus.overflow() == "", "...where nothing covers it (%s)" % main.menus.overflow())
	line.pressed.emit()
	var s = main.menu_pages["report"]
	check(main.menus.at("report") and not main.report_offered, "...which opens it, and is gone")
	for i in 600:
		if s._text != "":
			break
		await process_frame
	check("It had been running for 14.0 minutes" in s.paper.text and "hunting, on Battleground" in s.paper.text, "...and the report says where that game was")
	main.close_report()
	await frames(2)
	r.set_process(false)
	r._slices.clear()
	for i in 100:
		r.frame(10.0, true)
	r.frame(250.0, true)
	check("In rounds, the last 1 second: 81 frames a second on average, longest single frame 250 ms" in r.frames_said()[0], "the frame rate: %s" % [r.frames_said()[0]])


# The password of a room (Dec 28) is in the settings file of whoever hosts it, and in no report: not in what the game says of itself, not
# in a log, not in what they type.
func _password() -> void:
	const WORD := "Swordfish Pie"
	_put("godot.log", HEAD + "[host] Wobbletop joined\n[host] a wrong password\n[host] a wrong password\n[host] the password was wrong too often: out for 60 s\n[host] nobody typed the password in time\n")
	main.room_password = "  %s " % WORD
	main._save_settings()
	check(WORD in FileAccess.get_file_as_string(main.SETTINGS_PATH), "the password of our room is kept for the next time")
	main._make_net()
	main.net.is_host = true
	main.net.peers[1] = main.net._new_record("Abe")
	main.mode = "online"
	var r: Node = main.report
	r.log_path = DIR + "/godot.log"
	var text: String = await r.make()
	check("hosting" in text and "[host] a wrong password   x 2" in text and "[host] the password was wrong too often: out for 60 s" in text and "[host] nobody typed the password in time" in text, "a report from its host, with what the log says of passwords")
	check(not WORD.to_lower() in text.to_lower() and not "swordfish" in text.to_lower(), "...and the password isn't in it")
	var typed: String = r.said("I host with the password swordfish pie, and SWORDFISH PIE is right")
	check(not "swordfish" in typed.to_lower() and typed.count("(password)") == 2, "typed in the report itself, it is taken out (%s)" % typed)
	main.room_password = ""
	check(r.said("no password at all") == "no password at all", "no password: nothing is taken out")
	main.mode = ""
	main.net.free()
	main.net = null
	main._save_settings()
