# The lines several threads run for the first time at the same moment while the game starts (finished_ahead.gd, shader_pack.gd). With an operator the engine
# has to look up first, a second thread can call an address that isn't there yet, and the game is gone: finished_ahead.gd `_lane` says how.
#   godot --headless -s res://tests/test_race_start.gd
# It reads those lines and looks for what the engine has to look up. (Letting threads race here proves nothing: without a graphics card the engine's stand-in
# dies of materials made on two threads. In a finished game with one, four threads on fresh copies of the old lines died within 80 copies, Jan 1.)
# What it can't see: a name without a type on one side of an operator (`if size > most` with a `var most = ...`). So nothing of that here either.
extends SceneTree

const WHERE := {   # file -> [the first function, the one after the last ("": to the end)]
	"res://scripts/finished_ahead.gd": ["_lane", ""],
	"res://scripts/shader_pack.gd": ["_rest", "check"],
}
const NOT_THERE := ["take", "drop", "done", "note", "let_go", "be_out", "read_index", "_lighten", "_drop", "_clear_up", "_light_rest", "read_list", "save_list"]   # (one thread at a time)
const BAD := {
	"(==|!=) *null": "a comparison with null",
	"^\\s*match (?!what:)": "a `match` (only against plain numbers, and of a value with a type)",
	"[\\w)\\]] (/|%) (?!float\\()[\\w(]": "a division",
	"\\] *(==|!=|<=|>=|<|>|\\+|-|\\*|\\||&)(?!=) *\\w": "an operator on what comes out of a list",
	"(==|!=|<=|>=|<|>|\\+|-|\\*|\\||&) (\\w+\\.)?[a-z_]\\w*\\[": "an operator on what comes out of a list (on its right)",
	"^\\s*for \\w+ in (?!range\\(|\\w+\\.size\\(\\)|\\d|paints|words)\\w+\\[": "a loop over a list in a list, its variable without a type",
}
const PLAIN := ["_names_in[i]", "_sizes[i]", "c[i]", "c[at]", "paints[i]"]   # (packed arrays: what comes out has its type)

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _init() -> void:
	for p: String in WHERE:
		var found := look(FileAccess.get_file_as_string(p), WHERE[p][0], WHERE[p][1])
		check(int(found[0]) > 100, "%s: the lines are there (%d)" % [p.get_file(), found[0]])
		check(found[1].is_empty(), "%s: nothing in them that the engine has to look up%s" % [p.get_file(), "" if found[1].is_empty() else ":\n      " + "\n      ".join(found[1])])
	# (does it find them?)
	for line: String in ["\tif data != null:", "\tmatch r[0]:", "\tif r[0] == HOME:", "\treturn (n + 3) / 4", "\tvar a := to + e[0]", "\tat += n % 4", "\tfor e in b[3]:"]:
		check(look("static func a() -> void:\n" + line, "a", "")[1].size() == 1, "found: " + line.strip_edges())
	for line: String in ["\tif data is Array:", "\tif f:", "\tif what == HOME:", "\treturn (n + 3) & ~3", "\tvar a := to + str(e[0])", "\tfor e: Array in b[3]:", "\tvar n: int = r[0]   # (r[0] == 3)"]:
		check(look("static func a() -> void:\n" + line, "a", "")[1].is_empty(), "let through: " + line.strip_edges())
	print("ALL PASSED" if failures == 0 else "%d FAILURE(S)" % failures)
	quit(1 if failures > 0 else 0)


# [how many lines, those with something in them]
static func look(text: String, first: String, last: String) -> Array:
	var bad := {}
	for b: String in BAD:
		bad[RegEx.create_from_string(b)] = BAD[b]
	var quotes := RegEx.create_from_string("\"[^\"]*\"")
	var on := false
	var skip := false
	var lines := 0
	var out := []
	var n := 0
	for line in text.replace("\r", "").split("\n"):
		n += 1
		if line.begins_with("static func "):
			var name := line.trim_prefix("static func ").get_slice("(", 0)
			if name == first:
				on = true
			elif name == last:
				break
			skip = name in NOT_THERE
		if not on or skip or line.strip_edges().begins_with("#"):
			continue
		var code := quotes.sub(line, "\"\"", true).get_slice("#", 0)
		lines += 1
		for p: String in PLAIN:
			code = code.replace(p, "its(")
		for r: RegEx in bad:
			if r.search(code) != null and not "\"\" %" in code:   # (a text and its values: both have a type)
				out.append("%d, %s: %s" % [n, bad[r], line.strip_edges().left(110)])
				break
	return [lines, out]
