# Whoever asks another script of the game for something by its name finds it there: every `X.NAME` and every `load("res://scripts/x.gd").NAME` in scripts/, tools/ and tests/.
# The engine says so itself for a `const X = preload(...)`, as it reads the script. But most scripts are asked for by a getter since Jan 1 (`static var Rides: GDScript:` / `get:`, prop_kits.gd)
# or by a load() in place, and there it only comes out as that very line runs: in the middle of a round, or in a tool that then makes next to nothing and calls it done (make_piece_pack.gd
# still asked main.gd for MADE_AHEAD, which had moved to map_pieces.gd: a release would have gone out without the ready made maps).
# godot --headless -s res://tests/test_asked_names.gd
extends SceneTree

const DIRS := ["res://scripts", "res://tools", "res://tests", "res://addons"]
const NAME := "[A-Za-z_]\\w*"

var _fails := 0
var _code := {}      # a script -> its text without comments
var _of := {}        # a script -> what it has: name -> true
var _classes := {}   # a class_name -> its script
var _own := {}       # what every script can be asked for (new, call, resource_path...)
var _rx := {}


func check(cond: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if cond else "FAIL", what])
	if not cond:
		_fails += 1


func _initialize() -> void:
	for p: Dictionary in ClassDB.class_get_property_list("GDScript"):
		_own[p["name"]] = true
	_own["new"] = true
	_self_test()
	var files := []
	for d: String in DIRS:
		_list(d, files)
	for f: String in files:
		_take(f, FileAccess.get_file_as_string(f))
	var asked := 0
	var by_getter := 0
	var missing := []
	for f: String in _code:
		var got := _asks(f)
		asked += got[0]
		by_getter += got[1]
		missing.append_array(got[2])
	check(files.size() > 1500 and asked > 20000 and by_getter > 100, "%d scripts ask each other for something %d times; %d ask by a getter" % [files.size(), asked, by_getter])
	check(missing.is_empty(), "...and it is always there%s" % ("" if missing.is_empty() else ": " + "; ".join(missing.slice(0, 20)) + (" and %d more" % (missing.size() - 20) if missing.size() > 20 else "")))
	print("\n%s" % ("ALL PASSED" if _fails == 0 else "FAILURES: %d failure(s)" % _fails))
	quit(0 if _fails == 0 else 1)


# It does find them.
func _self_test() -> void:
	_take("res://a.gd", "extends Node\nconst HERE := 1   # const NOT_HERE := 2\nenum {ONE, TWO = 5}\nenum Kind { X }\nstatic func go() -> void:\n\tvar inside := 1\nclass Part:\n\tconst DEEP := 1\n")
	_take("res://b.gd", "extends \"res://a.gd\"\n@export var more := 2\n")
	_take("res://c.gd", "static var A: GDScript:\n\tget:\n\t\tif A == null:\n\t\t\tA = load(\"res://a.gd\")\n\t\treturn A\nconst B = preload(\"res://b.gd\")\nfunc f():\n\tprint(A.HERE, A.ONE, A.Kind.X, A.Part.DEEP, B.HERE, B.more, B.new(), \"A.NO_STRING\")   # A.NO_COMMENT\n"
			+ "\tA.go()\n\tprint(A.NOT_HERE, A.inside, B.DEEP, load(\"res://b.gd\").nowhere)\n")
	var got := _asks("res://c.gd")
	check(got[0] == 12 and got[1] == 1 and got[2] == ["c.gd: a.gd has no NOT_HERE", "c.gd: a.gd has no inside", "c.gd: b.gd has no DEEP", "c.gd: b.gd has no nowhere"], "tried out on three made-up scripts: it finds what is missing, and nothing else (%s)" % [got])
	_code.clear()
	_of.clear()


func _list(dir: String, out: Array) -> void:
	for d: String in DirAccess.get_directories_at(dir):
		_list(dir + "/" + d, out)
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)


func _r(pattern: String) -> RegEx:
	if not _rx.has(pattern):
		_rx[pattern] = RegEx.create_from_string(pattern)
	return _rx[pattern]


const STRING := "\"\"\"[\\s\\S]*?\"\"\"|\"(?:\\\\.|[^\"\\\\\\n])*\"|'(?:\\\\.|[^'\\\\\\n])*'"

func _take(f: String, text: String) -> void:
	_code[f] = _r("(" + STRING + ")|#[^\\n]*").sub(text.replace("\r\n", "\n"), "$1", true)
	var c := _r("(?m)^class_name\\s+(" + NAME + ")").search(_code[f])
	if c != null:
		_classes[c.get_string(1)] = f


# What a script has by name: its own, and what it takes over from the one it extends.
func _has(f: String) -> Dictionary:
	if _of.has(f):
		return _of[f]
	var out := {}
	_of[f] = out
	var text: String = _code.get(f, "")
	for m in _r("(?m)^(?:@\\w+(?:\\([^)\\n]*\\))?\\s+)*(?:static\\s+)?(?:const|var|func|signal|class|enum)\\s+(" + NAME + ")").search_all(text):
		out[m.get_string(1)] = true
	for m in _r("(?m)^enum\\s*\\{([^}]*)\\}").search_all(text):
		for n: String in m.get_string(1).split(",", false):
			out[n.get_slice("=", 0).strip_edges()] = true
	var e := _r("(?m)^extends\\s+(?:\"(res://[^\"]+)\"|(" + NAME + "))").search(text)
	if e != null:
		out.merge(_has(e.get_string(1) if e.get_string(1) != "" else _classes.get(e.get_string(2), "")))
	return out


# [how often this script asks another one for something, how many it has getters for, what isn't there]
func _asks(f: String) -> Array:
	var text: String = _code[f]
	var who := {}        # a name here -> the script it stands for ("": more than one, or none of ours)
	var getters := 0
	for m in _r("(?m)^(\\s*)(?:static\\s+)?(const|var)?\\s*([A-Z]\\w*)\\s*(?::\\s*(?:GDScript|Script)\\s*)?:?=\\s*(?:(?:pre)?load\\(\"(res://[^\"]+\\.gd)\"\\)\\s*$)?").search_all(text):
		var path := m.get_string(4)
		if who.has(m.get_string(3)) and who[m.get_string(3)] != path:
			path = ""
		elif m.get_string(2) == "" and m.get_string(1).length() == 3 and path != "":
			getters += 1
		who[m.get_string(3)] = path
	_n = 0
	_missing = []
	for m in _r("(?<![\\w.$%])([A-Z]\\w*)\\.(" + NAME + ")").search_all(_r(STRING).sub(text, "\"\"", true)):
		_ask(f, who.get(m.get_string(1), ""), m.get_string(2))
	for m in _r("load\\(\"(res://[^\"]+\\.gd)\"\\)\\.(" + NAME + ")").search_all(text):
		_ask(f, m.get_string(1), m.get_string(2))
	return [_n, getters, _missing]


var _n := 0
var _missing := []

func _ask(f: String, path: String, name: String) -> void:
	if path == "" or not _code.has(path):
		return
	_n += 1
	if not _has(path).has(name) and not _own.has(name) and not ClassDB.class_has_method("GDScript", name):
		_missing.append("%s: %s has no %s" % [f.get_file(), path.get_file(), name])
