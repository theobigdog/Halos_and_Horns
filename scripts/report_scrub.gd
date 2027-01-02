# Takes the private things out of a log before it goes in a report (report.gd): players' names become "Player 1", "Player 2"
# (the same person the same number all through), and room codes, addresses, keys, folders and the PC's user name go.
#
# Nothing is let through because it looks harmless. A line stays only if it is of a kind written down here:
#   ROWS     what the game's own scripts print, with what stands in each place: a name, a map, a number...
#   ENGINE   what Godot prints (errors, where they were, the graphics card)
# and any other line is left out and counted. So a new print is left out of reports until it gets a row, and one that says a
# name in a new way gives nothing away. tests/test_report.gd reads every print in scripts/ and tries them with names in.
# Logs of earlier runs hold names this run never heard of: `learn` takes them from the places where ROWS has a name, and
# `blank` then looks for them in the rest too.
#
#   var s := Scrub.new()
#   s.shipped = {"Battleground": true}      maps that come with the game: any other's name is taken out
#   s.name_of("Ben")                        -> "Player 1"  (whoever is asked about first)
#   s.hide(OS user name, "(user)")          a word of this PC's
#   for line in log: s.learn(line)          every log first...
#   for line in log: s.clean(line)          ...then each line: how it may be shown, or "" (left out: s.left_out counts)
# report.gd does this a few milliseconds in every frame.
extends RefCounted

# In a row: {p} a player's name   {l} a list of them, each with numbers behind it   {m} a map, or several   {c} a room code
#   {n} a number   {v} a place, (x, y, z), left out too   {w} one word of the game's own (a skill, a phase)   {t} words of the game's own: only
#   what `blank` knows is taken out   {x} left out whatever it is
# The first row that fits counts, so the narrow ones stand before the wide ones. A whole kind may go by {t} only when none of
# its prints can hold anything a player typed.
const ROWS := [
	"[room] code {c}",
	"[chat] {x}",
	"[note] {p} may be cheating: the host keeps having to refuse their moves. (Esc, Players)",
	"[note] {p} is still loading the map, and comes in as an angel when it's there.",
	"[note] {x}",
	"[news] {p} exorcised {p}!",
	"[news] {p} was exorcised!",
	"[news] {p} redeemed {p}!",   # (till v0.25.0)
	"[news] {p} was redeemed!",
	"[news] {p} was kicked.",
	"[news] {p} is the LAST demon standing!",
	"[news] The host has silenced you: nobody sees your chat.",
	"[news] {x}",

	"[host] back to the lobby",
	"[host] building together",
	"[host] done building",
	"[host] a minion was hit",
	"[host] a minion popped",
	"[host] a connection that never said who it is was closed",
	"[host] the room is {w}",
	"[host] a wrong password",
	"[host] the password was wrong too often: out for {n} s",
	"[host] nobody typed the password in time",
	"[host] waiting for {n} player(s) still loading the map",
	"[host] the next round starts by itself ({t})",
	"[host] vote for the next map: {m}",
	"[host] the vote is over: {m} ({t})",
	"[host] set bonuses now: {t}",
	"[host] set bonuses: {t}",
	"[host] round started: {n} angel(s), {n} demon(s)",
	"[host] round over: {t}",
	"[host] joined players' throws: {l}",
	"[host] joined players' throws: ",
	"[host] ping until then: {l}",
	"[host] pings this round, average (lowest to highest): {l}",
	"[host] refused my own {w} (phase {w})",
	"[host] refused {n} of {p}'s edits ({t})",
	"[host] refused {n} of {p}'s edits",
	"[host] refused {p}'s hit claim: {t}",
	"[host] refused {p}'s {w}: skills locked (vacuumed or smitten)",
	"[host] {p}'s hit claim on {p} accepted",
	"[host] somebody who is banned tried to join as {p}",
	"[host] nothing from {p} for {n} s: the round goes on without them",
	"[host] kicked {p}: {x}",
	"[host] a vote to kick {p}",
	"[host] threw out {p} for {t}",
	# (which prop somebody is, and where they are, is nobody's business: a report can be read in the middle of a round)
	"[host] blocked {p}: moving too fast ({n} m in {n} s, from {v} to {v})",
	"[host] blocked {p}: going up too fast ({n} m, from {v})",
	"[host] blocked {p}: going up higher than anything takes them (at {v}, {n} m at most)",
	"[host] blocked {p}: going through a wall{x}",
	"[host] blocked {p}: going into a wall{x}",
	"[host] blocked {p}: out of bounds {x}",
	"[host] blocked {p}: under the ground {x}",
	"[host] blocked {p}: floating without flying {x}",
	"[host] blocked {p}: changed into {x}",
	"[host] blocked {p}: flying without the Fly skill",
	"[host] blocked {p}: flying without enough Hatred",
	"[host] blocked {p}: running and flying without the stamina for it",
	"[host] blocked {p}: throwing from somewhere they aren't",
	"[host] blocked {p}: throwing while exhausted",
	"[host] blocked {p}: throwing faster than stamina allows",
	"[host] blocked {p}: swapping skills without the shrine",
	"[host] blocked {p}: using a skill from somewhere they aren't",
	"[host] blocked {p}: casting {w} without enough Hatred",
	"[host] blocked {p}: {x}",
	"[host] {p} joined a solo round",
	"[host] {p} joined",
	"[host] {p} is back",
	"[host] {p}'s line has ended: their place stands for up to {n} s",
	"[host] {p} hid in this round, and comes in again with the next",
	"[host] {p} left ({t})",
	"[host] {p} left",
	"[host] most from any player so far: {t}",
	"[host] somebody who hadn't joined yet was put out: {t}",
	"[host] {p} is silenced",
	"[host] {p} may chat again",
	"[host] {p} sat still too long: forced taunt",
	"[host] {p} has the map ({n} s)",
	"[host] {p} was shut inside something at {v}: moved out to {v} ({t})",
	"[host] {p} was wedged between things at {v}, and pushing: moved out to {v}",
	"[host] {p} was in the ground at {v}: put on top of it",
	"[host] {p} sent out a minion",
	"[host] {p} was caught",
	"[host] {p} exorcised {p}!",
	"[host] {p} was exorcised!",
	"[host] {p} redeemed {p}!",   # (till v0.25.0)
	"[host] {p} was redeemed!",
	"[host] {p} was kicked.",
	"[host] {p} is the LAST demon standing!",
	"[host] {p} +{n} Hatred: {t}",
	"[host] {p} picked up {w}",
	"[host] {p} healed up to {n}%",
	"[host] {p} vanished",
	"[host] {p} lit a fuse",
	"[host] {p} lit a rocket",
	"[host] {p} went up with a rocket",
	"[host] {p} blew up",
	"[host] {p} is at the shrine",
	"[host] {p} picked skills while waiting: {t}",
	"[host] {p} swapped skills at the shrine: {t}",
	"[host] {p} can build",
	"[host] {p} is view-only",

	"[net] map: {m} ({n} s)",
	"[net] map: {m}",
	"[net] rules: {t}",
	"[net] set bonuses: {t}",
	"[net] outfits for {n} players",
	"[net] forced to taunt",
	"[net] Hatred neutralized!",
	"[net] struck down!",
	"[net] scared!",
	"[net] scalded!",
	"[net] blinded! ({n} s, then {n} s to come back)",
	"[net] blinded!",
	"[net] a prop animated",
	"[net] caught up on the props: {n} gone, {n} moved",
	# (the reason may come from the host's game: only what starts as the game's own reasons do)
	"[net] connection ended: The host says: {x}",
	"[net] connection ended: The {t}",
	"[net] connection ended: Couldn't {t}",
	"[net] connection ended: Lost the connection {t}",
	"[net] connection ended: Version mismatch: {t}",
	"[net] connection ended: You were kicked for being idle {t}",
	"[net] connection ended: This version of the game can't {t}",
	"[net] connection ended: Too many wrong room codes. {t}",
	"[net] connection ended: That {t}",
	"[net] connection ended: There {t}",
	"[net] connection ended: No {t}",
	"[net] connection ended: {x} (mode {w}, building {w})",
	"[net] connection ended: {x}",
	"[net] a player's connection was lost ({t}) in the {w} phase",
	"[net] couldn't write the rescued map to {x}",
	"[net] rescued the map to {x}",
	"[relay] this game stood still for {n} s (the line to the relay was kept going)",
	"[relay] the relay server is restarting; getting back into room {c}",
	"[relay] back in room {c}, nothing lost",
	"[relay] {t}, room {c}, {t}",
	"[relay] {t}, room , {t}",
	"[steam] no messages read for {n} s (Steam kept the line up)",
	"[steam] room open (by address, no lobby)",
	"[steam] room open",
	"[steam] the room's lobby was lost: opening another",
	"[steam] no game: {t}",
	# (the {x}: what the other end gave as its reason, in its own words)
	"[steam] closed ({n} {x}): joined, room {c}, connected {t}",
	"[steam] closed ({n} {x}): joined, room , connected {t}",
	"[steam] couldn't set {n} to {n}",
	"[steam] the plugin at {x} didn't load ({n})",

	# (its own words, and where the game was as report.gd says it: never the name of a map somebody made)
	"[still] {n} s, {t}",

	"[creative] closing with unsaved changes: {t}",
	"[creative] memory: {t}",
	"[creative] {t}, {n} pieces + {n} selected",
	"[creative] {t}, {n} pieces",
	"[updater] version {n} is available ({t})",
	"[updater] installed version {n}, restarting",
	"[updater] opening the download page",
	"[updater] off (Steam build)",
	"[updater] failed: {t}",
	"[game] version {t}",
	"[report] {x}",
	"boot: map \"{m}\" ready behind the menu: {t}",
	"boot: map \"{m}\" ready behind the menu ({t})",   # (up to v0.24.0: a report holds the logs of earlier runs as well)
	"boot: getting the graphics card ready: {n} of the {n} looks of {x} are new here",   # (a map's file is called after the map)
	"boot: {x} is ready after {n} s ({t})",
	"{x} was {w}: its copy {x} is used",
	"Saved looks: couldn't write the backup {x}",
	"[aura] {w} {x} shows {w}",
	"[decider] a demon possessed a {x}",   # (up to v0.26: a report holds the logs of earlier runs as well)
	# Whole kinds: numbers, and words of the game's own.
	"[bodies] {t}", "[cache] {t}", "[closing] {t}", "[fx] {t}", "[decider] {t}", "[starts] {t}", "[sound] {t}",
	"[unstick] {t}", "[bounds] {t}", "[perf] {t}", "[player] {t}", "[xp] {t}", "boot: {t}", "title stage: {t}", "frames: {t}",
]
# Kinds that would fill a report with nothing: all of one kind are shown alike, so they fold into one line (report.gd).
const DULL := {"[bump]": "[bump] (a prop was shoved)", "[chat]": "[chat] (left out)", "[note]": "[note] (left out)"}

const NAME := ".{1,20}"          # (the game keeps 16 letters of a name, and a number behind a second one of the same)
const TOKENS := {"p": NAME, "l": ".+", "m": ".+", "c": "[A-Z0-9]{1,12}", "n": "-?[0-9][0-9.]*", "v": "\\([-0-9., ]+\\)", "w": "[A-Za-z0-9_]+", "t": ".*", "x": ".*"}
const ENGINE := [
	"^(?:USER )?(?:ERROR|WARNING|SCRIPT ERROR|SHADER ERROR): ",
	"^\\s+at: ", "^\\s*(?:GDScript|C\\+\\+) backtrace", "^\\s+\\[\\d+\\] ",
	"^Godot Engine v", "^(?:Vulkan|D3D12|OpenGL API|OpenGL|Metal) [0-9]", "^(?:WASAPI|PulseAudio|ALSA|TextServer|XInput)\\b",
	"^(?:CrashHandlerException|handle_crash): ", "^Engine version: ", "^Dumping the backtrace\\.", "^\\[\\d+\\] ", "^-- END OF ", "^={8,}$",
]
# Words a name may be that mean nothing in a line of the game's own ("Player" is what somebody without a name is called).
const PLAIN := ["player", "players", "angel", "angels", "demon", "demons", "host", "round", "map", "the", "a", "an", "i", "at", "in", "is", "it", "of", "on", "to",
	"up", "by", "no", "or", "so", "s", "ms", "error", "warning", "none", "menu", "online", "lobby"]
const ADDRESS := "(address)"
const KEY := "(key)"
const CODE := "(room code)"
const MAP := "(a map of somebody's own)"
const FOLDER := "(a folder on this PC)"

# What `blank` takes out wherever it stands, in this order: [what to look for, what stands there instead].
const HIDDEN := [
	["<([A-Za-z0-9_]+)#-?\\d+>", "<$1>"],   # (one object after another in the same error: they fold into one line)
	[" - https://godotengine\\.org\\b.*$", ""],
	["(?i)\\b(?:file|smb|nfs|afp|ftp):[\\\\/].*", FOLDER],
	["(?i)\\b(?!(?:res|user|uid)://)[a-z][a-z0-9+.\\-]*://[^\\s'\"<>]+", ADDRESS],
	["user://([A-Za-z_]+)/.*", "user://$1/(a file)"],
	# a folder of this PC: all the rest of the line (names of folders hold spaces and quotes, so nobody can say where one ends)
	["(?i)(?<![a-z])[a-z]:[\\\\/].*|\\\\\\\\[^\\s\\\\].*|(?<![\\w:/])//[^\\s/].*|(?<![\\w.:/])(?:~|/(?:home|Users|Volumes|private|net|root|media|mnt|run|tmp|var|opt|srv|data))/.*", FOLDER],
	["[^\\s@'\"(]+@[^\\s@]+\\.[^\\s@'\")]+", ADDRESS],
	["(?i)(?<![\\w:])\\[?(?=[0-9a-f:]*::|(?:[0-9a-f]*:){3})[0-9a-f:]+(?:(?:\\d{1,3}\\.){3}\\d{1,3})?(?:%\\w+)?(?:\\](?::\\d+)?)?(?!\\w)", ADDRESS],
	["(?<![\\d.])(?:\\d{1,3}\\.){3}\\d{1,3}(?!\\d|\\.\\d)(?::\\d+)?", ADDRESS],
	["(?i)\\b(?:[0-9a-f]{2}-){5}[0-9a-f]{2}\\b", ADDRESS],
	["(?i)\\b(?:[a-z0-9](?:[a-z0-9\\-]*[a-z0-9])?\\.)+(?:com|net|org|io|gg|dev|app|me|info|tv|co|us|uk|de|fr|nl|eu|ca|au|xyz|online|site|home|lan|local|cloud|link)\\b(?::\\d+)?", ADDRESS],
	["HHV1.*", KEY],   # (its label may hold spaces)
	["(?<![/0-9A-Za-z])[0-9A-Fa-f]{16,}\\b", KEY],
	["(?<![\\w/.])(?=[^\\s]*[0-9])[A-Za-z0-9+/_=\\-]{28,}(?![\\w/.])", KEY],
	["\\b(?:[Rr]oom|ROOM|[Cc]ode|CODE)\\b[^A-Za-z0-9]{1,4}\\K[A-HJKMNP-Z2-9]{5}\\b", CODE],
	["(?<=key |index )'.*'(?= \\(?on (?:a )?base.*Dictionary)", "'(a word)'"],   # (a script error says which entry was missing: maybe a name)
]
const LONGEST := 600             # letters of one line that are looked at and shown

var shipped := {}                # map names that may be shown (and their files' names)
var left_out := 0                # lines of no known kind
var names := {}                  # a name in small letters -> its number
var _hidden := {}                # a word in small letters -> what stands there instead
var _rows := {}                  # "[host]" -> its rows: [RegEx, the text between, the tokens]
var _engine: Array[RegEx] = []
var _free: Array = []
var _sender := RegEx.create_from_string("^\\((?:All|Team Only)\\) (.{1,20}?): ")
var _in_list := RegEx.create_from_string("^(%s) (\\d+ (?:throws/|ms).*)$" % NAME)
var _met := {}                   # lines cleaned before
var _order := []                 # names and hidden words, the longest first ([]: to be sorted anew)


func _init() -> void:
	for text: String in ROWS:
		_rows.get_or_add(_kind(text), []).append(_compile(text))
	for e: String in ENGINE:
		_engine.append(RegEx.create_from_string(e))
	for h: Array in HIDDEN:
		_free.append([RegEx.create_from_string(h[0]), h[1]])


# What a line starts with that says whose it is: "[host]", "boot:", "" for none.
static func _kind(line: String) -> String:
	if line.begins_with("[") and "]" in line:
		var k := line.substr(0, line.find("]") + 1)
		return "" if k.substr(1, k.length() - 2).is_valid_int() else k   # ("[1] ...": a crash's own list)
	for k in ["boot:", "title stage:", "frames:"]:
		if line.begins_with(k):
			return k
	return ""


static func _compile(text: String) -> Array:
	var pattern := "^"
	var between := []
	var tokens := []
	var plain := ""
	var i := 0
	while i < text.length():
		if text[i] == "{" and i + 2 < text.length() and text[i + 2] == "}" and TOKENS.has(text[i + 1]):
			pattern += "(" + TOKENS[text[i + 1]] + ")"
			between.append(plain)
			tokens.append(text[i + 1])
			plain = ""
			i += 3
			continue
		pattern += ("\\" if text[i] in "\\.^$|?*+()[]{}" else "") + text[i]
		plain += text[i]
		i += 1
	between.append(plain)
	return [RegEx.create_from_string(pattern + "$"), between, tokens]


# ---------------------------------------------------------------- who and what

# "Player 3": whoever is asked about first is 1.
func name_of(who: String) -> String:
	var k := who.strip_edges().to_lower()
	if not names.has(k):
		names[k] = names.size() + 1
		_order = []
		_met = {}
	return "Player %d" % names[k]


# Another word that must not be seen, and what stands in its place.
func hide(word: String, instead: String) -> void:
	word = word.strip_edges().to_lower()
	if word.length() < 3 or word in PLAIN or _hidden.has(word):
		return
	_hidden[word] = instead
	_order = []
	_met = {}


# ---------------------------------------------------------------- lines

# Whom and what a line names. (All logs first, then `clean`: an error at the top may hold a name that is only said further down.)
func learn(line: String) -> void:
	var bare := _bare(line.strip_edges(false, true))
	var kind := _kind(bare)
	if kind == "[chat]":
		var m := _sender.search(bare.substr(7))
		if m != null:
			name_of(m.get_string(1))
		return
	var hit := _find(bare, kind)
	if hit.is_empty():
		return
	var tokens: Array = hit[0][2]
	for i in tokens.size():
		var said: String = hit[1].get_string(i + 1)
		match tokens[i]:
			"p": name_of(said)
			"l": _list(said)
			"c": hide(said, CODE)
			"m":
				if _maps(said) != said:
					for one in said.split(", "):
						if not shipped.has(one):
							hide(one, MAP)


# A line as it may be shown; "" for one that is left out.
func clean(line: String) -> String:
	line = line.strip_edges(false, true)
	if not _met.has(line):
		var out := _clean(line)   # (may meet a new name, which forgets what was met before)
		_met[line] = out
	left_out += int(_met[line] == "" and line != "")
	return _met[line]


func _clean(line: String) -> String:
	var bare := _bare(line)
	var before := line.substr(0, line.length() - bare.length())   # ("WARNING: ")
	var kind := _kind(bare)
	if kind != "" or before != "":
		var hit := _find(bare, kind)
		if DULL.has(kind) and (hit.is_empty() or "x" in hit[0][2]):
			return before + DULL[kind]
		if not hit.is_empty():
			return before + _shown(hit)
		if kind != "" and (_rows.has(kind) or before == ""):
			return ""
	for e in _engine:
		if e.search(line) != null:
			return blank(line)
	return ""


static func _bare(line: String) -> String:
	for b in ["WARNING: ", "ERROR: ", "USER WARNING: ", "USER ERROR: "]:
		if line.begins_with(b):
			return line.substr(b.length())
	return line


func _find(bare: String, kind: String) -> Array:
	for row: Array in _rows.get(kind, []):
		var m: RegExMatch = row[0].search(bare)
		if m != null:
			return [row, m]
	return []


func _shown(hit: Array) -> String:
	var out := ""
	var tokens: Array = hit[0][2]
	for i in tokens.size():
		var said: String = hit[1].get_string(i + 1)
		out += hit[0][1][i]
		match tokens[i]:
			"p": out += name_of(said)
			"l": out += _list(said)
			"m": out += _maps(said)
			"c": out += CODE
			"x", "v": out += "(left out)"
			"t": out += blank(said)
			_: out += said
	return out + hit[0][1][-1]


# "Ben 5 throws/2 hits, Ann 9 throws/9 hits" (a name with a comma in it comes apart: the piece without numbers is left out)
func _list(said: String) -> String:
	var out := PackedStringArray()
	for one in said.split(", "):
		var m := _in_list.search(one)
		out.append("%s %s" % [name_of(m.get_string(1)), m.get_string(2)] if m != null else "(left out)")
	return ", ".join(out)


func _maps(said: String) -> String:
	if shipped.has(said):
		return said
	var out := PackedStringArray()
	for one in said.split(", "):
		if shipped.has(one):
			out.append(one)
		elif out.is_empty() or out[-1] != MAP:
			out.append(MAP)
	return ", ".join(out)


# Words of nobody's in particular: whatever is known to be private is taken out, the rest stays.
func blank(text: String) -> String:
	text = text.substr(0, LONGEST)
	for f: Array in _free:
		text = f[0].sub(text, f[1], true)
	if _order.is_empty():
		for n: String in names:
			if n.length() > 1 and not n in PLAIN and not n.is_valid_float():   # (a name of one letter or a number would be found all over, and says nothing)
				_order.append([n, "Player %d" % names[n]])
		for h: String in _hidden:
			_order.append([h, _hidden[h]])
		_order.sort_custom(func(a, b): return a[0].length() > b[0].length())
	for o: Array in _order:
		text = _without(text, o[0], o[1])
	return text


# `word` as a whole word, in capitals or not.
static func _without(text: String, word: String, instead: String) -> String:
	var at := text.findn(word)
	while at >= 0:
		var end := at + word.length()
		if (at > 0 and _letter(text[at - 1]) and _letter(text[at])) or (end < text.length() and _letter(text[end]) and _letter(text[end - 1])):
			at = text.findn(word, at + 1)
			continue
		text = text.substr(0, at) + instead + text.substr(end)
		at = text.findn(word, at + instead.length())
	return text


static func _letter(ch: String) -> bool:
	return ch.to_lower() != ch.to_upper() or (ch >= "0" and ch <= "9") or ch == "_"
