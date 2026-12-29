# "Save a report" (Dec 27): a player whose game hangs or lags never finds the log folder. One text with this PC, the
# settings, the frame rate, the pings and the logs of this run and the last few, for the player to read (report_screen.gd) and
# save as ONE file on their desktop. Nothing is ever sent: giving the file to somebody is up to them.
# Names, room codes, addresses, keys and folders are taken out on the way: report_scrub.gd.
#
# A child of main.gd from the start, for what can't be asked afterwards:
#   the frame rate and the ping of the last KEEP slices of SLICE seconds
#   user://running/<process>.json   a note that this game is running: where it is (map, phase, frame rate), written when that
#        changes, and gone once somebody asks the game to close. The game keeps it open all the while. One that nobody has
#        open: that game ended on its own, and the title screen says so in one line (`crashed`).
# Every number here is a first guess.
extends Node

const Scrub = preload("res://scripts/report_scrub.gd")
const Graphics = preload("res://scripts/graphics.gd")
const MapData = preload("res://scripts/map_data.gd")
const SteamApi = preload("res://scripts/steam_api.gd")

const SLICE := 10.0              # s: the frame rate is kept in pieces this long...
const KEEP := 30                 # ...and this many of them: the last five minutes
const EARLIER := 3               # logs of runs before this one that go in whole
const MOST := [60000, 40000, 20000, 20000]   # letters of each log that are shown, this run's first (a chat app takes far more)
const FIRST_LINES := 14          # of a log that is too long: its beginning (the graphics card, the start) and then its end
const READ := 600000             # bytes of a log that are looked at, from its end
const BUSY_US := 8000            # of a frame, at most, while it is put together
const RUNNING := "user://running"
const SAID_AT := "WHAT WENT WRONG"
const NOTHING_SAID := "(nothing was typed here)"
const WORN := "Nothing was sent. Give this file to whoever runs the game."
const LOST := ["VkResult error -4", "DEVICE_LOST", "device lost", "Device lost", "DEVICE_REMOVED", "DEVICE_HUNG", "0x887A0005", "0x887A0006", "0x887a0005", "0x887a0006"]
const LOST_WORDS := "The graphics card stopped answering (\"device lost\"). A game can't go on after that: it freezes or closes. It comes from outside the game's own code: the graphics driver crashing or being reset, a card that is too hot or gets too little power, or one that is overclocked. A new driver from the maker of the card is the first thing to try."
const PHASES := ["in the lobby", "hiding", "hunting", "round over"]

var main: Node
var crashed := {}                # the note of a game that ended on its own since the last start ({}: none)
var log_path: String = ProjectSettings.get_setting_with_override("debug/file_logging/log_path")
var scrub := Scrub.new()
var _slices := []                # [in a round?, frames, seconds, longest frame in ms, ping in ms or -1]
var _last_us := 0
var _was := ""                   # where the game was when the note was written
var _began := Time.get_unix_time_from_system()
var _online := ""                # how the last online game went on, for when it is over
var _driver := PackedStringArray()
var _paper: FileAccess = null    # the note, held open
var _turn := 0                   # which report is being put together: an older one that isn't done gives up


func _ready() -> void:
	if watching():
		look_back()
		_note()


# Somebody is playing (not a tool, a test or a copy of the game that makes pieces: those would leave notes and find each other's).
func watching() -> bool:
	return main != null and DisplayServer.get_name() != "headless" and SteamApi.only_steam(OS.get_cmdline_user_args()) and main.SETTINGS_PATH != "user://settings_tool.cfg"


# ---------------------------------------------------------------- while the game runs

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last_us) / 1000.0
	if _last_us > 0 and (main == null or main.booted):   # (not the seconds of loading at the start)
		frame(ms, main != null and main.mode in ["practice", "online"] and int(main.state) != 0)
	_last_us = now
	if main != null and "%s%d" % [main.mode, main.state] != _was:
		_was = "%s%d" % [main.mode, main.state]
		if watching():
			_note()


func frame(ms: float, playing: bool) -> void:
	if _slices.is_empty() or _slices[-1][0] != playing or _slices[-1][2] >= SLICE:
		_slices.append([playing, 0, 0.0, 0.0, _ping()])
		if _slices.size() > KEEP:
			_slices.pop_front()
	var s: Array = _slices[-1]
	s[1] += 1
	s[2] += ms / 1000.0
	s[3] = maxf(s[3], ms)


func _ping() -> int:
	if main == null or main.net == null or main.mode != "online" or main.net.is_host:
		return -1
	_online = "joined somebody's game %s" % _way()
	return main.net.my_ping()


func _way() -> String:
	var on: String = main.net.room_on()
	return "through the relay server" if on == "relay" else "over Steam" if on == "Steam" else "directly, without the relay server"


# "Rounds, the last 4.2 minutes: 143 frames a second on average, 96 in the slowest 10 seconds, longest single frame 84 ms"
func frames_said() -> Array:
	var out := []
	for playing in [true, false]:
		var frames := 0
		var secs := 0.0
		var worst := 0.0
		var slowest := INF
		for s: Array in _slices:
			if s[0] == playing and s[2] > 0.0:
				frames += s[1]
				secs += s[2]
				worst = maxf(worst, s[3])
				if s[2] >= SLICE:
					slowest = minf(slowest, s[1] / s[2])
		if secs >= 1.0:
			out.append("%s, the last %s: %d frames a second on average%s, longest single frame %d ms" % ["In rounds" if playing else "In the menus",
					_long(secs), roundi(frames / secs), "" if is_inf(slowest) else ", %d in the slowest %d seconds" % [roundi(slowest), int(SLICE)], roundi(worst)])
	return out if not out.is_empty() else ["Nothing measured yet"]


static func _long(secs: float) -> String:
	return "%d second%s" % [roundi(secs), "" if roundi(secs) == 1 else "s"] if secs < 90.0 else "%.1f minutes" % (secs / 60.0)


func pings_said() -> String:
	var got := _slices.filter(func(s): return s[4] >= 0).map(func(s): return s[4])
	if got.is_empty():
		return ""
	return "%d ms on average, from %d to %d, over the last minutes" % [roundi(got.reduce(func(a, b): return a + b, 0.0) / got.size()), got.min(), got.max()]


# ---------------------------------------------------------------- did the last game end by itself?

func _note() -> void:
	if _paper == null:
		DirAccess.make_dir_recursive_absolute(RUNNING)
		_paper = FileAccess.open(RUNNING.path_join("%d.json" % OS.get_process_id()), FileAccess.WRITE)
	if _paper != null:
		_paper.seek(0)
		_paper.store_string(JSON.stringify({"version": main.game_version, "began": _began, "at": Time.get_unix_time_from_system(), "where": where(),
				"graphics": Graphics.PRESET_NAMES[Graphics.preset_index()], "frames": frames_said()[0]}))
		_paper.resize(_paper.get_position())
		_paper.flush()


# The game was asked to close (main.close_game): from here on closing_log.gd says how that goes.
func closing() -> void:
	_paper = null   # (closed: Windows removes no file that is open)
	var p := RUNNING.path_join("%d.json" % OS.get_process_id())
	if FileAccess.file_exists(p):
		DirAccess.remove_absolute(p)
	set_process(false)


# What games that are no more have left. Another one may be running: a second window, or the old one during an update. Its note
# can't be removed, for it has it open; that is how Windows tells. (OS.is_process_running knows only what this game started
# itself.) Linux removes it all the same, but lists who is running in /proc.
func look_back() -> void:
	for n in DirAccess.get_files_at(RUNNING) if DirAccess.dir_exists_absolute(RUNNING) else PackedStringArray():
		var path := RUNNING.path_join(n)
		var pid := int(n.get_basename())
		if pid != OS.get_process_id() and DirAccess.dir_exists_absolute("/proc/%d" % pid):
			continue
		var text := FileAccess.get_file_as_string(path)
		if DirAccess.remove_absolute(path) != OK:
			continue
		var json := JSON.new()   # (a power cut can leave it empty: that game ended on its own all the same)
		var note: Dictionary = json.data if json.parse(text) == OK and json.data is Dictionary else {"at": 1.0}
		if float(note.get("at", 0.0)) > float(crashed.get("at", 0.0)):
			crashed = note


# "hunting on Battleground, joined somebody's game through the relay server" (never the name of a map somebody made)
func where() -> String:
	var map: String = str(main.map_data.get("name", "?"))
	if not _shipped().has(map):
		map = "a map of somebody's own"
	match main.mode:
		"menu": return "in the main menu"
		"editor": return "in Creative"
		"practice": return "practice, %s, on %s" % [PHASES[int(main.state)], map]
	if main.net == null:
		return "starting an online game"
	return "%s, %s, on %s" % ["hosting " + _way() if main.net.is_host else "in somebody's game " + _way(), PHASES[int(main.state)], map]


var _ours := {}

func _shipped() -> Dictionary:
	if _ours.is_empty():
		for p: String in MapData.BUILT_IN:
			_ours[MapData._name_in(p)] = true
			_ours[p.get_file().get_basename()] = true   # (the vote says files' names)
	return _ours


# ---------------------------------------------------------------- the text

# For a window: `who` gets the text once it is there. (The waiting is done here: the window may be closed and gone by then.)
func tell(who: Callable) -> void:
	for i in 2:   # (the window first: the text takes a moment)
		await get_tree().process_frame
	if not who.is_valid():
		return
	var text: String = await make()
	if text != "" and who.is_valid():
		who.call(text)


# The whole report. Takes a few frames: `await` it. "" if another one was asked for meanwhile.
func make() -> String:
	push_warning("[report] somebody is reading a report")   # (a warning: what the log still holds in memory is written out first)
	_turn += 1
	var turn := _turn
	scrub = Scrub.new()
	scrub.shipped = _shipped()
	var facts := _facts()
	var all: Array = await logs()
	if turn != _turn:
		return ""
	var mine := str(all[0]["text"]).rfind("WARNING: [report]")   # (our own line at the end says nothing)
	if mine > 0:
		all[0]["text"] = str(all[0]["text"]).left(mine)
	return await compose(facts, all)


# What was typed under "What went wrong?", as it goes in.
func said(typed: String) -> String:
	# (The password of the room they host goes out of what they typed, and only there: nothing the game writes ever has it, and a word
	# taken out of one of its lines, "waiting for 2 (password)", would tell what the password is.)
	var word: String = main.NetGame.clean_word(main.room_password) if main != null else ""
	typed = scrub.blank((typed.replacen(word, "(password)") if word.length() > 2 else typed).strip_edges().replace("\n", " "))
	return typed if typed != "" else NOTHING_SAID


# What the game knows by itself, on the spot: [[heading, [[name, what] or a line, ...]], ...]
func _facts() -> Array:
	_hide_mine()
	var card := RenderingServer.get_video_adapter_name()
	if _driver.is_empty() and DisplayServer.get_name() != "headless":
		_driver = OS.get_video_adapter_driver_info()   # (Windows takes a moment over it: once)
	var mem := OS.get_memory_info()
	var screen := DisplayServer.window_get_current_screen()
	var px := DisplayServer.screen_get_size(screen)
	var hz := DisplayServer.screen_get_refresh_rate(screen)
	var pc := [["Game", "version %s%s" % [main.game_version, " (not a release)" if OS.has_feature("editor") else ""]],
		["System", "%s %s" % [OS.get_distribution_name(), OS.get_version_alias()]],
		["Processor", "%s, %d threads" % [OS.get_processor_name().strip_edges(), OS.get_processor_count()]],
		["Memory", "%.0f GB, %.1f GB of it free" % [float(mem.get("physical", 0)) / 1073741824.0, float(mem.get("free", 0)) / 1073741824.0]],
		["Graphics card", card if card != "" else "none"],
		["Its driver", ("%s %s" % [_driver[0], _driver[1]] if _driver.size() > 1 else "not known") + (", %s %s" % [RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_api_version()])],
		["Screen", "%d x %d%s, the game's window %d x %d" % [px.x, px.y, " at %d Hz" % roundi(hz) if hz > 0.0 else "", main.get_window().size.x, main.get_window().size.y]]]
	var now := [["Where", where()], ["Running for", _long(Time.get_ticks_msec() / 1000.0)]]
	for line: String in frames_said():
		now.append(["Frames", line])
	var pings := pings_said()
	if main.mode == "online" and main.net != null:
		if main.net.is_host:
			var all := []
			for id in main.net.peers:
				if id != 1:
					all.append("%s %s" % [scrub.name_of(str(main.net.peers[id]["name"])), "not known yet" if main.net.ping_to(id) < 0 else "%d ms" % main.net.ping_to(id)])
			now.append(["Pings", ", ".join(all) if not all.is_empty() else "nobody has joined"])
		else:
			now.append(["Ping to the host", "%d ms now%s" % [main.net.my_ping(), "" if pings == "" else "; " + pings]])
	elif pings != "":
		now.append(["The last game", "%s; ping %s" % [_online, pings]])
	return [["THIS PC", pc], ["RIGHT NOW", now], ["SETTINGS", _settings()]]


# The graphics settings, and whatever else isn't as it was at first.
func _settings() -> Array:
	var pages := load("res://scripts/settings_pages.gd")
	var out := []
	for id in pages.ids():
		for r: Dictionary in pages.rows(id):
			if not r.has("set") or r["kind"] == "folder":
				continue
			var v = main.setting(r["set"])
			var usual = pages.default_of(r["set"])
			if id != "graphics" and pages.same(v, usual):
				continue
			var says := _value(r, v, pages)
			if not pages.same(v, usual):
				says += "   (at first: %s)" % _value(r, usual, pages)
			elif r["set"] == "graphics" and main.setting("graphics_auto"):
				says += "   (picked by the game)"
			out.append([r["name"], says])
	return out


static func _value(r: Dictionary, v: Variant, pages: GDScript) -> String:
	match r["kind"]:
		"choice":
			for o in r["of"]:
				if pages.same(o[1], v):
					return o[0]
		"slider": return pages.written(r, float(v))
		"switch": return "on" if v else "off"
	return str(v)


# What this game itself knows of names, codes and this PC, before any log is read. Whoever saves the report is Player 1.
func _hide_mine() -> void:
	scrub.name_of(main.name_edit.text)
	if main.net != null:
		for id in main.net.peers:
			scrub.name_of(str(main.net.peers[id]["name"]))
	var typed: String = main.address_edit.text
	scrub.hide(typed, Scrub.CODE if main.RelayProtocol.normalize_code(typed) != "" else Scrub.ADDRESS)
	scrub.hide(main.room_code(), Scrub.CODE)
	hide_pc()


func hide_pc() -> void:
	for e in ["USERNAME", "USER", "LOGNAME"]:
		scrub.hide(OS.get_environment(e), "(this PC's user)")
	for e in ["USERPROFILE", "HOME"]:
		scrub.hide(OS.get_environment(e).replace("\\", "/").get_file(), "(this PC's user)")
	for e in ["COMPUTERNAME", "HOSTNAME", "USERDOMAIN"]:
		scrub.hide(OS.get_environment(e), "(this PC)")


# This run's log, then those before it, the newest first: [{"when", "text"}, ...]. ("when": as this run began the engine put
# the last one away under the time it was then, so that is when it was over at the latest.)
func logs() -> Array:
	var clock := [Time.get_ticks_usec()]
	var out := [{"when": "", "text": _read(log_path)}]
	var dir := log_path.get_base_dir()
	var stem := log_path.get_file().get_basename()
	var old := Array(DirAccess.get_files_at(dir)).filter(func(n): return n.begins_with(stem) and n.length() > stem.length() + 10 and n.get_extension() == log_path.get_extension())
	old.sort()
	old.reverse()
	for n: String in old:
		await _breathe(clock)
		var when: String = n.trim_prefix(stem).get_basename()
		out.append({"when": when.replace("T", " ").left(16).replace(".", ":"), "text": _read(dir.path_join(n))})
	return out


static func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var size := f.get_length()
	if size <= READ:
		return _words(f.get_buffer(size))
	var first := f.get_buffer(4000)
	f.seek(size - READ)
	var rest := f.get_buffer(READ)
	var from := rest.find(10)   # (a letter of two bytes may be cut in half, and a line that has lost its beginning says nothing)
	return _words(first.slice(0, first.rfind(10) + 1)) + _words(rest.slice(from + 1))


# A power cut leaves stretches of zeros in a file, and a text ends at the first one: they become the end of a line.
static func _words(bytes: PackedByteArray) -> String:
	var zero := bytes.find(0)
	if zero < 0:
		return bytes.get_string_from_utf8()
	var out := PackedByteArray()
	var at := 0
	while zero >= 0:
		out.append_array(bytes.slice(at, zero))
		out.append(10)
		at = zero
		while at < bytes.size() and bytes[at] == 0:
			at += 4096 if at + 4096 <= bytes.size() and bytes.slice(at, at + 4096).count(0) == 4096 else 1
		zero = bytes.find(0, at) if at < bytes.size() else -1
	out.append_array(bytes.slice(at))
	return out.get_string_from_utf8()


# How a run ended, by its log: "well", "closing" (asked to, but the rest isn't there), "badly", "empty", or "old" (nobody knows:
# written by a version that didn't say goodbye). `lost`: its last lines hold a lost graphics card.
static func ending(text: String) -> Dictionary:
	var end := text.right(6000)
	var lost := LOST.any(func(w): return w in end)
	var how := "badly"
	if text.strip_edges() == "":
		how = "empty"
	elif "[closing] the scene is gone" in end:
		how = "well"
	elif "[closing] asked to close" in end or "[updater] installed version" in end:
		how = "closing"
	elif not lost and not "[game] version" in text and not "boot: scripts read" in text:
		how = "old"
	return {"how": how, "lost": lost}


# The report itself: `facts` as _facts gives them, `all` as logs() does. (The tests hand it their own.)
func compose(facts: Array, all: Array) -> String:
	var turn := _turn
	var clock := [Time.get_ticks_usec()]
	var ends := []
	for l: Dictionary in all:
		ends.append(ending(l["text"]))
	# (A log can stop early though all was well: an update starts the new game while the old one still closes, and a second copy
	# of the game puts the log of the first away. A game that ended by itself leaves its note.)
	if all.size() > 1 and crashed.is_empty() and ends[1]["how"] == "badly" and not ends[1]["lost"] and "[game] version" in all[1]["text"]:
		ends[1]["how"] = "old"
	# Which earlier ones: the newest, but if none of those went wrong and an older one did, that one instead of the last.
	var pick := range(1, mini(all.size(), EARLIER + 1))
	var bad := range(1, all.size()).filter(func(i): return _went_wrong(ends[i]))
	if not bad.is_empty() and not bad.any(func(i): return i in pick):
		pick[-1] = bad[0]
	pick.push_front(0)
	for i: int in pick:
		for line: String in all[i]["text"].split("\n"):
			scrub.learn(line)
			await _breathe(clock)
			if turn != _turn:
				return ""
	var out := PackedStringArray(["HALOS & HORNS: A REPORT", "Written %s. %s" % [Time.get_datetime_string_from_system(false, true).left(16), WORN],
			"Names, room codes, addresses and folders are taken out. \"Player 1\" is whoever saved this.", "", SAID_AT, NOTHING_SAID])
	var told := _last_time(all, ends, bad)
	if not told.is_empty():
		out.append_array(["", "THE LAST TIME"])
		out.append_array(told)
	for part: Array in facts:
		out.append_array(["", part[0]])
		for row in part[1]:
			out.append("%s: %s" % [row[0], str(row[1]) if part[0] == "THIS PC" else scrub.blank(str(row[1]))])   # (a driver version looks like an address)
	for i: int in pick:
		var title := "THE LOG OF THIS RUN" if i == 0 else "THE LOG OF %s (over by %s): %s" % ["THE RUN BEFORE" if i == 1 else "AN EARLIER RUN", all[i]["when"], _how(ends[i])]
		out.append_array(["", "", title, "-".repeat(mini(title.length(), 90))])
		scrub.left_out = 0
		var lines := PackedStringArray()
		for line: String in all[i]["text"].split("\n"):
			var c := scrub.clean(line)
			if c != "":
				lines.append(c)
			await _breathe(clock)
			if turn != _turn:
				return ""
		var skipped := scrub.left_out
		if lines.is_empty():
			out.append("(empty: this run ended before it had written anything down)" if ends[i]["how"] == "empty" and i > 0 else "(nothing)")
		out.append_array(cut(fold(lines), MOST[pick.find(i)]))
		if skipped > 0:
			out.append("(%d lines of kinds that aren't known to be harmless were left out)" % skipped)
		await _breathe(clock)
		if turn != _turn:
			return ""
	return "\n".join(out) + "\n"


func _breathe(clock: Array) -> void:
	if Time.get_ticks_usec() - clock[0] > BUSY_US and is_inside_tree():
		await get_tree().process_frame
		clock[0] = Time.get_ticks_usec()


static func _went_wrong(end: Dictionary) -> bool:
	return end["lost"] or end["how"] in ["badly", "empty"]


static func _how(end: Dictionary) -> String:
	if end["lost"]:
		return "the graphics card stopped answering"
	return {"well": "it closed the normal way", "closing": "it was asked to close", "badly": "it did NOT end the normal way", "empty": "it did NOT end the normal way",
			"old": "how it ended isn't known"}[end["how"]]


# In plain words, at the top: did the run before this one end by itself, and which of the others did.
func _last_time(all: Array, ends: Array, bad: Array) -> Array:
	var out := []
	if not crashed.is_empty() or (all.size() > 1 and _went_wrong(ends[1])):
		out.append("The run before this one did not end the normal way%s." % (" (it was over by %s)" % all[1]["when"] if all.size() > 1 else ""))
		if crashed.has("where"):
			out.append("It had been running for %s when it last wrote down where it was: %s. Graphics: %s. %s." % [
					_long(maxf(float(crashed.get("at", 0.0)) - float(crashed.get("began", 0.0)), 0.0)), crashed.get("where", "?"), crashed.get("graphics", "?"), crashed.get("frames", "?")])
		if all.size() > 1 and ends[1]["lost"]:
			out.append(LOST_WORDS)
		else:
			out.append("Its log doesn't say why. A crash, a freeze that was ended by hand and a power cut all look like this.")
	var others := bad.filter(func(i): return i != 1)
	if not others.is_empty():
		out.append("Of the %d runs before it that still have a log, %s did not end the normal way: %s." % [all.size() - 2, "one" if others.size() == 1 else str(others.size()),
				", ".join(others.map(func(i): return "over by %s%s" % [all[i]["when"], " (the graphics card stopped answering)" if ends[i]["lost"] else ""]))])
		if others.any(func(i): return ends[i]["lost"]) and not LOST_WORDS in out:
			out.append(LOST_WORDS)
	return out


# The same line again and again becomes one with "x 412" behind it, and so does the same handful of lines (an error comes with
# the places it came from).
static func fold(lines: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	var i := 0
	while i < lines.size():
		var best := 1
		var times := 1
		for n in range(1, 9):
			var t := 1
			while i + (t + 1) * n <= lines.size() and _same(lines, i, i + t * n, n):
				t += 1
			if t > 1 and (t - 1) * n > (times - 1) * best:
				best = n
				times = t
		if times > 1 and best == 1:
			out.append("%s   x %d" % [lines[i], times])
		else:
			for k in best:
				out.append(lines[i + k])
			if times > 1:
				out.append("      (these %d lines x %d)" % [best, times])
		i += best * times
	return out


static func _same(lines: PackedStringArray, a: int, b: int, n: int) -> bool:
	for k in n:
		if lines[a + k] != lines[b + k]:
			return false
	return true


# No more than `most` letters: how it began, and its end.
static func cut(lines: PackedStringArray, most: int) -> PackedStringArray:
	var letters := 0
	for l in lines:
		letters += l.length() + 1
	if letters <= most or lines.size() <= FIRST_LINES:
		return lines
	var out := lines.slice(0, FIRST_LINES)
	for l in out:
		most -= l.length() + 1
	var from := lines.size()
	while from > FIRST_LINES and most - lines[from - 1].length() - 1 >= 0:
		from -= 1
		most -= lines[from].length() + 1
	if from > FIRST_LINES:
		out.append("      (... %d lines ...)" % (from - FIRST_LINES))
	out.append_array(lines.slice(from))
	return out


# ---------------------------------------------------------------- the file

# On the desktop, or else in the documents, or else beside the game's own files. -> its path, "" if it can't be written anywhere.
func save(text: String, folders := PackedStringArray()) -> String:
	if folders.is_empty():
		folders = PackedStringArray([OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP), OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS), ProjectSettings.globalize_path("user://")])
	var stem := "HalosAndHorns report " + Time.get_datetime_string_from_system().left(16).replace("T", " ").replace(":", "-")
	for dir in folders:
		if dir == "" or not DirAccess.dir_exists_absolute(dir):
			continue
		var path := dir.path_join(stem + ".txt")
		var n := 2
		while FileAccess.file_exists(path):
			path = dir.path_join("%s (%d).txt" % [stem, n])
			n += 1
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			continue
		var ok := f.store_string(text)
		f.close()
		if ok and FileAccess.get_file_as_string(path) == text:
			return path
	return ""


# The folder in the PC's own file window, with the file picked. (Never by a test or a tool: somebody may be at the PC.)
func show_file(path: String) -> void:
	if DisplayServer.get_name() != "headless" and SteamApi.only_steam(OS.get_cmdline_user_args()):
		OS.shell_show_in_file_manager(path, true)
