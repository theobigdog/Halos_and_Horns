# The live figures of Take a Number (office_pieces.gd: the number board and the ticket machine), and the ding or buzz that goes with them.
# The last ticket is FIRST plus how often a switch of its power link was pressed (power_links.gd hands on the count, to late joiners too).
# "Now serving" goes by the host's clock alone (Rides.host_now, the same on every screen): 7, and for part of every ROUND s it is 6.
# Nothing a player does near it changes it: figures that noticed anybody would point at the demons.
extends Node3D

const FIRST := 4881206
const ROUND := 100.0        # seconds: 7 ...
const DROP := 64.0          # ... from here on 6
const Pen = preload("res://scripts/office_pen.gd")
const S = preload("res://scripts/beach_pieces_shaders.gd")
static var Rides: GDScript:   # (not a preload: that reads the whole of it once more, though it is there)
	get:
		if Rides == null:
			Rides = load("res://scripts/rides.gd")
		return Rides
# what: [place of the middle of its foot, height, how wide it may get, color, glows?]
const WHERE := {
	"board": {"last": [Vector3(-0.50, 0.24, 0.1015), 0.17, 1.1, Color(1.0, 0.62, 0.16, 1.0), true], "now": [Vector3(1.05, 0.22, 0.1015), 0.86, 0.7, Color(1.0, 0.24, 0.12, 1.0), true]},
	"ticket": {"last": [Vector3(0.0, 0.862, 0.2745), 0.021, 0.082, Color(0.16, 0.16, 0.18, 1.0), false]},
}

@export var what := "board"
var count := 0
var serving := 7
var _voice: AudioStreamPlayer3D
static var _meshes := {}   # what, which, words -> mesh


func _ready() -> void:
	add_to_group("office_numbers")
	set_process(what == "board")
	serving = serving_at(Rides.host_now())
	_write()


# What the board says at this moment of the host's clock.
static func serving_at(t: float) -> int:
	return 6 if fposmod(t, ROUND) >= DROP else 7


# 4881206 -> "4,881,206"
static func commas(n: int) -> String:
	var s := str(n)
	var out := ""
	for i in s.length():
		out += s[i]
		if (s.length() - i) % 3 == 1 and i < s.length() - 1:
			out += ","
	return out


func set_count(n: int, loud := true) -> void:
	if n == count:
		return
	var more := n > count
	count = n
	_write()
	if loud and more and what == "ticket":
		_sound("ticket_buzz", -8.0)


func _process(_delta: float) -> void:
	var s := serving_at(Rides.host_now())
	if s != serving:
		serving = s
		_write()
		_sound("prop_ding", -10.0)


func _write() -> void:
	for key: String in WHERE[what]:
		var mi := get_node_or_null(NodePath(key.capitalize())) as MeshInstance3D
		if mi == null:
			mi = MeshInstance3D.new()
			mi.name = key.capitalize()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("no_collide", true)
			mi.set_meta("no_grime", true)
			add_child(mi)
		mi.mesh = _figures(what, key, commas(FIRST + count) if key == "last" else str(serving))


static func _figures(of: String, key: String, text: String) -> ArrayMesh:
	var id := "%s %s %s" % [of, key, text]
	if not _meshes.has(id):
		if _meshes.size() > 60:   # (everybody on the button)
			_meshes.clear()
		var e: Array = WHERE[of][key]
		var k := Pen.new()
		k.words(text, Pen.flat(Transform3D(Basis(), e[0])), e[1], e[3], {"weight": 0.17 if key == "now" else 0.15, "gap": 0.26, "sub": S.GLOW if e[4] else S.GLOSS, "fit": e[2]})
		_meshes[id] = k.mesh()
	return _meshes[id]


func _sound(file: String, db: float) -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var sfx: GDScript = load("res://scripts/sfx.gd")
	if not sfx.FILES.has(file):
		return
	if _voice == null:
		_voice = AudioStreamPlayer3D.new()
		_voice.unit_size = 6.0
		_voice.max_distance = 45.0
		add_child(_voice)
	sfx.put(_voice, sfx.file(file))
	_voice.volume_db = db
	_voice.play()
