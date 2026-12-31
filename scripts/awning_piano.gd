# The music store's awning is a keyboard five octaves long (music_store.gd), and it plays: whoever or whatever comes down on a
# key pushes it down, lights it and sounds its note (Dec 26). 35 white keys, C2 to B6, and the 25 black ones between.
#
# Nothing is sent: every screen plays the keys under what it draws, so what you hear is always what you see.
#
# Fair play. A key must never tell a disguised demon from the prop it looks like, so there is one rule for everything that could
# move (a loose prop, a player, a practice demon, a minion), and it asks only what everybody sees anyway (water_ripples.gd
# measure: where its middle is drawn, how it lies, what it looks like):
#   - The key under its middle is down while it stands on it, and plays once as it gets there: walked, knocked, rolled or
#     dropped, it is all the same. What lies still never plays, whatever it is, and the light goes out as the note dies.
#   - It has to come clearly onto another key to play that one (`EDGE`, `TOUCH`, `CLEAR`), so a hair's difference in how a
#     disguise and a prop lie never makes a note.
#   - What is seen for the first time, or has just turned into something else, holds its key down without a sound: a demon who
#     takes a prop's place on the keys, or leaves one there, plays nothing. A key stays down a moment after what held it is
#     gone, so nor does it bob up as they change places.
#   - Nobody invisible plays anything, on their own screen neither.
#   - Every key on the way counts, not only the one it stands on when the picture is drawn: a slow PC hears the same run.
extends Node3D

const Ripples = preload("res://scripts/water_ripples.gd")
static var PropLib: GDScript = load("res://scripts/prop_library.gd")   # (not a preload: that reads the whole of it once more, though it is there)
const Sfx = preload("res://scripts/sfx.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")

const WHITES := 35
const BLACK_AFTER := [0, 1, 3, 4, 5]     # (C D F G A: a black key after each)
const LOWEST := 36                       # C2, as MIDI counts; then up the white keys
const STEPS := [0, 2, 4, 5, 7, 9, 11]
# assets/awning_piano (a real upright, Dec 27): every fourth note is a file, the ones between are played a little faster or slower
const FILES_FROM := 37
const FILES_TO := 93
const FILES_EVERY := 4

const BACK := 0.08                       # m from the wall: where the keys begin (they turn about their back ends)
const BLACK_BACK := 0.095
const BLACK_LONG := 0.6                  # of the whole awning
const TOP := 0.049                       # the white keys' tops, over this node
const PROUD := 0.042                     # ...and the black ones' above that (what stands on one stands on the white keys' level)

# (first guesses, all of them)
const DIPS := 0.028                      # m a white key's front goes down
const BLACK_DIPS := 0.03
const DOWN_IN := 0.05                    # s
const UP_IN := 0.14
const TOUCH := 0.06                      # m over the keys: this near is on them...
const CLEAR := 0.12                      # ...and this far is off them again
const EDGE := 0.03                       # m past a key's edge before it is on the next
const STRIDE := 0.05                     # m between two looks along its way
const JUMPED := 3.0                      # m in one go: it was put there
const SETTLE := 0.35                     # s it stays quiet after it has turned into something else (water_ripples.gd SETTLE)
const LINGER := 0.4                      # s a key stays down when what held it is gone
const AGAIN := 0.09                      # s before the same key can play again
const GLOWS := 1.7                       # s a key held down takes to go dark...
const FADES := 0.5                       # ...and one let go
const RINGS := 0.22                      # s a note rings at the least, and then...
const DAMPS := 0.3                       # ...this long to die once its key is up
const VOICES := 16                       # notes at once; the oldest makes way
const LOUD := -7.0                       # dB
const NEAR := 9.0                        # m round the awning in which loose props are followed
const LOOK_AGAIN := 0.25

const GOLD := Color(1.0, 0.66, 0.2)      # the light in a white key
const EMBER := Color(1.0, 0.2, 0.05)     # ...and in a black one

const SHADER := "shader_type spatial;
render_mode cull_back;
uniform vec3 glow : source_color;
varying float lit;
void vertex() { lit = INSTANCE_CUSTOM.x; }
void fragment() {
	vec3 c = mix(pow((COLOR.rgb + vec3(0.055)) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	ALBEDO = mix(c, glow, lit * 0.9);
	ROUGHNESS = 0.2;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.1;
	EMISSION = glow * lit * 1.5;
}
"

static var _mats := {}                   # ...and the two keys' meshes (kept on disk: map_cache.gd STORES)
static var _streams := {}
static var heard: Array = []             # (tests, while `keep`: every note, [when, key])
static var keep := false

var wide := 10.64                        # m, all the white keys together
var long := 1.41                         # m, wall to front
var _kw := 0.304
var _white: MultiMeshInstance3D
var _black: MultiMeshInstance3D
var _notes: Array[int] = []              # key -> its note. Keys: the white ones first, left to right, then the black
var _after: Array[int] = []              # black key -> the white one it comes after
var _black_at := {}                      # ...and back
var _down := PackedFloat32Array()        # 0 up .. 1 down
var _lit := PackedFloat32Array()
var _held := PackedInt32Array()          # by how many
var _until := PackedFloat32Array()       # it stays down till then all the same
var _struck := PackedFloat32Array()
var _seen := {}                          # instance id -> what we know of it
var _props: Array = []
var _look := 0.0
var _clock := 0.0
var _busy := true
var _players: Array = []                 # [player, its key, when it was struck]


# `at`: the keyboard's place: x along the keys (low notes at -x), y out of them, z from the wall down to the street.
static func make(at: Transform3D, all_wide: float, out: float, ivory: Color, ebony: Color) -> Node3D:
	var n: Node3D = load("res://scripts/awning_piano.gd").new()
	n.name = "Keys"
	n.set_meta("own_look", true)
	n.transform = at
	n.wide = all_wide
	n.long = out
	n._build(ivory, ebony)
	return n


static func material(black: bool) -> ShaderMaterial:
	if not _mats.has(black):
		var m := ShaderMaterial.new()
		if not _mats.has("shader"):
			_mats["shader"] = load("res://scripts/shader_ahead.gd").of(SHADER)
		m.shader = _mats["shader"]
		m.set_shader_parameter("glow", EMBER if black else GOLD)
		_mats[black] = m
	return _mats[black]


static func _key_mesh(size: Vector3, r: float, col: Color, black: bool) -> ArrayMesh:
	var id := "%s %s %s %s" % [size, r, col.to_html(), black]
	if not _mats.has(id):
		var P = load("res://scripts/kitchen_parts.gd")
		var st: SurfaceTool = P.begin()
		P.sb(st, Vector3(0, 0, size.z * 0.5), size, r, col, Basis(), 2)
		st.generate_normals()
		st.index()
		var m := st.commit()
		m.surface_set_material(0, material(black))
		_mats[id] = m
	return _mats[id]


func _build(ivory: Color, ebony: Color) -> void:
	_kw = wide / WHITES
	for i in WHITES:
		_notes.append(LOWEST + 12 * (i / 7) + int(STEPS[i % 7]))
	for i in WHITES - 1:
		if i % 7 in BLACK_AFTER:
			_black_at[i] = WHITES + _after.size()
			_after.append(i)
			_notes.append(_notes[i] + 1)
	var n := _notes.size()
	_down.resize(n)
	_lit.resize(n)
	_until.resize(n)
	_struck.resize(n)
	_struck.fill(-INF)
	_held.resize(n)
	_white = _row("White", _key_mesh(Vector3(_kw - 0.016, 0.05, long - 0.06), 0.012, ivory, false), WHITES)
	_black = _row("Black", _key_mesh(Vector3(_kw * 0.56, 0.075, long * BLACK_LONG), 0.016, ebony, true), n - WHITES)
	_put()


func _row(what: String, mesh: Mesh, n: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = n
	var mmi := MultiMeshInstance3D.new()
	mmi.name = what
	mmi.multimesh = mm
	add_child(mmi)
	return mmi


# ---------------------------------------------------------------- the keys

func key_count() -> int:
	return _notes.size()


func note(key: int) -> int:
	return _notes[key]


# The middle of a key, on the keyboard: x, z.
func middle(key: int) -> Vector2:
	if key < WHITES:
		return Vector2(_kw * (key + 0.5) - wide * 0.5, long * 0.82)
	return Vector2(_kw * (_after[key - WHITES] + 1) - wide * 0.5, BLACK_BACK + long * BLACK_LONG * 0.5)


# Which key is at this place of the keyboard? -1: none.
func key_at(x: float, z: float) -> int:
	var u := (x + wide * 0.5) / _kw
	if u < 0.0 or u >= WHITES or z < 0.0 or z > long + 0.02:
		return -1
	if z < _black_end():
		var b := roundi(u) - 1
		if _black_at.has(b) and absf(u - (b + 1)) < 0.28:
			return _black_at[b]
	return int(u)


func _black_end() -> float:
	return BLACK_BACK + long * BLACK_LONG


# ...still on this one, give or take EDGE?
func _on_key(key: int, x: float, z: float) -> bool:
	if key < 0 or z < -EDGE or z > long + 0.02 + EDGE:
		return false
	var u := x + wide * 0.5
	if key >= WHITES:
		return absf(u - _kw * (_after[key - WHITES] + 1)) < _kw * 0.28 + EDGE and z < _black_end() + EDGE
	if u < _kw * key - EDGE or u > _kw * (key + 1) + EDGE:
		return false
	var k := key_at(x, z)
	return k < WHITES or k < 0 or not _well_on_black(k, x, z)


func _well_on_black(k: int, x: float, z: float) -> bool:
	return absf(x + wide * 0.5 - _kw * (_after[k - WHITES] + 1)) < _kw * 0.28 - EDGE and z < _black_end() - EDGE


# ---------------------------------------------------------------- who is on them

func _process(delta: float) -> void:
	_clock += delta
	_look -= delta
	if _look <= 0.0:
		_look = LOOK_AGAIN
		_find()
	var now := {}
	for n in _props:
		if is_instance_valid(n) and n.is_inside_tree() and n.is_in_group(&"prop"):
			_follow(n, now)
	for g in [&"snow_walker", &"demon"]:
		for n in get_tree().get_nodes_in_group(g):
			if n is Node3D and _by(n, NEAR):
				_follow(n, now)
	for id in _seen.keys():
		if not now.has(id):
			_let_go(_seen[id], true)
			_seen.erase(id)
	if _busy:
		_move(delta)


func _by(n: Node3D, far: float) -> bool:
	var q := global_transform.affine_inverse() * n.global_position
	return absf(q.x) < wide * 0.5 + far and absf(q.y) < far and absf(q.z - long * 0.5) < long * 0.5 + far


func _find() -> void:
	_props.clear()
	for n in get_tree().get_nodes_in_group(&"prop"):
		if n is Node3D and n.has_meta("prop_type") and _by(n, NEAR):
			_props.append(n)


# Where it stands on the keyboard: [x, z, how high over the white keys].
func _stands(m: Array) -> Vector3:
	var up := global_basis.y.normalized()
	var top := global_transform * Vector3(0.0, TOP, 0.0)
	var mid: Vector3 = m[0]
	var least: float
	if m[2] == "":
		mid.y -= (m[3] as Vector2).y * 0.5   # (its feet)
		least = (mid - top).dot(up)
	else:
		var b: Basis = m[1]
		var d: Dictionary = PropLib.TYPES[m[2]]
		var reach := 0.0
		if d["shape"] == "box":
			var s: Vector3 = d["size"]
			reach = (absf(b.x.dot(up)) * s.x + absf(b.y.dot(up)) * s.y + absf(b.z.dot(up)) * s.z) * 0.5
		else:
			var u := absf(b.y.dot(up))
			reach = float(d["height"]) * 0.5 * u + float(d["radius"]) * sqrt(maxf(1.0 - u * u, 0.0))
		least = (mid - top).dot(up) - reach
	# straight down from its middle to the keys
	var p := mid - Vector3.UP * ((mid - top).dot(up) / maxf(up.y, 0.2))
	var q := global_transform.affine_inverse() * p
	return Vector3(q.x, q.z, least)


func _follow(n: Node3D, now: Dictionary) -> void:
	var id := n.get_instance_id()
	if now.has(id):
		return
	var m: Array = Ripples.measure(n)
	if m.is_empty():
		return
	now[id] = true
	var s: Dictionary = _seen.get(id, {})
	var fresh := s.is_empty()
	if fresh:
		s = {"type": m[2], "mid": m[0], "how": m[1], "key": -1, "at": Vector3.ZERO, "quiet": -INF}
		_seen[id] = s
	elif s["type"] != m[2]:
		s["type"] = m[2]
		s["quiet"] = _clock + SETTLE
		_let_go(s, true)
	elif s["mid"] == m[0] and s["how"] == m[1]:
		return   # (nearly all of them, nearly always)
	var leapt: bool = not fresh and (s["mid"] as Vector3).distance_to(m[0]) > JUMPED
	s["mid"] = m[0]
	s["how"] = m[1]
	var from: Vector3 = s["at"]
	var to := _stands(m)
	s["at"] = to
	var silent := fresh or leapt or _clock < float(s["quiet"]) or _hushed()
	var was: int = s["key"]
	if was < 0 or silent:
		# (a hand's breadth above it as it came down, it was already over this key)
		_step(s, to, silent)
		return
	var far := Vector2(to.x - from.x, to.y - from.y).length()
	var looks := clampi(ceili(far / STRIDE), 1, 64)
	for i in range(1, looks + 1):
		_step(s, from.lerp(to, float(i) / looks), false)


func _step(s: Dictionary, at: Vector3, silent: bool) -> void:
	var key: int = s["key"]
	var on := at.z < (CLEAR if key >= 0 else TOUCH) and at.z > -0.3
	if on and key >= 0 and _on_key(key, at.x, at.y):
		return
	var k := key_at(at.x, at.y) if on else -1
	if k == key:
		return
	if key >= 0:
		_let_go(s, false)
	s["key"] = k
	if k >= 0:
		_held[k] += 1
		_busy = true
		if not silent:
			_strike(k)


func _let_go(s: Dictionary, gone: bool) -> void:
	var k: int = s["key"]
	if k < 0:
		return
	s["key"] = -1
	_held[k] = maxi(_held[k] - 1, 0)
	if gone:
		_until[k] = _clock + LINGER
	_busy = true


# Creative, while the map is being built: nothing plays (what is moved about there isn't in a round).
static func _hushed() -> bool:
	var main: Node = load("res://scripts/power_links.gd")._m()
	return main != null and main.get("editor") != null and main.editor.active()


# ---------------------------------------------------------------- light and sound

func _strike(k: int) -> void:
	if _clock - _struck[k] < AGAIN:
		return
	_struck[k] = _clock
	_lit[k] = 1.0
	_until[k] = maxf(_until[k], _clock + DOWN_IN * 1.5)   # (one only brushed goes all the way down too)
	if keep:
		heard.append([_clock, k])
	if DisplayServer.get_name() != "headless":
		_sound(k)


func _move(delta: float) -> void:
	var still := true
	for k in _notes.size():
		var on := _held[k] > 0 or _until[k] > _clock
		var d := move_toward(_down[k], 1.0 if on else 0.0, delta / (DOWN_IN if on else UP_IN))
		var l := maxf(_lit[k] - delta / (GLOWS if on else FADES), 0.0)
		if d != _down[k] or l != _lit[k]:
			_down[k] = d
			_lit[k] = l
			_put_key(k)
			still = false
		elif on and _held[k] == 0:
			still = false
	for e: Array in _players:
		var asp: AudioStreamPlayer3D = e[0]
		if not asp.playing:
			continue
		still = false
		if _held[e[1]] == 0 and _clock - float(e[2]) > RINGS:
			asp.volume_db -= 50.0 * delta / DAMPS
			if asp.volume_db < LOUD - 45.0:
				asp.stop()
	_busy = not still


func _put() -> void:
	if is_inside_tree():
		for k in _notes.size():
			_put_key(k)
		return
	var fill := [load("res://scripts/multi_fill.gd").of(_white.multimesh), load("res://scripts/multi_fill.gd").of(_black.multimesh)]   # (just made: in one go, so that they can be kept)
	for k in _notes.size():
		_put_key(k, fill)
	for f in fill:
		f.done()


func _put_key(k: int, fill := []) -> void:
	var black := k >= WHITES
	var mm = (_black if black else _white).multimesh if fill.is_empty() else fill[int(black)]
	var i := k - WHITES if black else k
	var x := middle(k).x
	var y := TOP + PROUD - 0.0375 if black else TOP - 0.025
	var size := long * BLACK_LONG if black else long
	var turn := _down[k] * (BLACK_DIPS if black else DIPS) / size
	mm.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, turn), Vector3(x, y, BLACK_BACK if black else BACK)))
	mm.set_instance_custom_data(i, Color(_lit[k] * _lit[k], 0, 0, 0))


func _ready() -> void:
	if _streams.is_empty() and DisplayServer.get_name() != "headless":
		BgTasks.add(_read_all, "the awning's notes")


# (read before anybody runs along them, away from the game's own thread)
static func _read_all() -> void:
	var got := {}
	for m in range(FILES_FROM, FILES_TO + 1, FILES_EVERY):
		got[m] = load("res://assets/awning_piano/note_%d.ogg" % m)
	(func() -> void: _streams.merge(got)).call_deferred()


static func _stream(m: int) -> AudioStream:
	if not _streams.has(m):
		_streams[m] = load("res://assets/awning_piano/note_%d.ogg" % m)
	return _streams[m]


# Which file plays this note, and how much faster: [file, pitch].
static func sample(m: int) -> Array:
	var f := clampi(FILES_FROM + FILES_EVERY * roundi((m - FILES_FROM) / float(FILES_EVERY)), FILES_FROM, FILES_TO)
	return [f, pow(2.0, (m - f) / 12.0)]


func _sound(k: int) -> void:
	var e: Array = []
	for p: Array in _players:
		if not (p[0] as AudioStreamPlayer3D).playing:
			e = p
			break
	if e.is_empty() and _players.size() < VOICES:
		var asp := AudioStreamPlayer3D.new()
		asp.unit_size = 7.0
		asp.max_distance = 45.0
		add_child(asp)
		e = [asp, k, _clock]
		_players.append(e)
	if e.is_empty():
		e = _players[0]
		for p: Array in _players:
			if p[2] < e[2]:
				e = p
	var asp: AudioStreamPlayer3D = e[0]
	var s := sample(_notes[k])
	Sfx.put(asp, _stream(s[0]))
	asp.pitch_scale = s[1]
	asp.volume_db = LOUD
	var c := middle(k)
	asp.position = Vector3(c.x, TOP, c.y)
	asp.play()
	e[1] = k
	e[2] = _clock
