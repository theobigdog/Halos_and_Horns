# What works the Horn Mill (horn_mill.gd draws it): the node "Works" (halo_works_pieces.gd _mill) carries this. In a script of its own, so that a
# finished mill (finished_pieces.gd) is put back without the one that draws it, and a pull of its lever doesn't have to wait for that one either.
#
# press(), called by the mill's power link (power_links.gd) each time its lever is switched either way, is one stroke. Nothing else sets it off,
# ever, and it takes no notice of anybody.
#
# Every player sees the same pair at the same moment: what is shown follows from `strokes`, `begun` and the host's clock (Rides.host_now) and
# nothing else. A pull while it works does nothing, and whether it still worked is judged by the host's clock too, never by when word of it
# arrives. Somebody who joins is told both numbers (power_links.gd states()), and is in the same place of the same stroke.
extends Node3D

const Horns = preload("res://scripts/horn_mill_horns.gd")
const Shaders = preload("res://scripts/horn_mill_shaders.gd")   # (the horns' glow is made with it at the first pull: it has been read by then)
static var Rides: GDScript:     # (not a preload: that reads the whole of it once more, though it is there)
	get:
		if Rides == null:
			Rides = load("res://scripts/rides.gd")
		return Rides

const STAND := 1.92                        # how far a stand is from the middle
const CROWN := 1.76                        # where a head's horns are measured from
const HEAD := 2.5                          # how big the heads are: times a demon's own
const BELL_AT := Vector3(0.0, 3.27, STAND) # the bell's origin at rest: the middle of its rim
const STROKE := 1.12                       # m it comes down

# A stroke, in seconds. (assets/sfx/horn_mill.ogg is made to these: tools/sound_lab/horn_mill.py)
const TURNS := [0.1, 1.5]                  # the table goes round by one stand, tooth by tooth, and locks
const FALL := [1.55, 2.35]                 # the bell comes down, and strikes at the second
const SWAP := 2.6                          # the new pair is there, unseen
const RISE := [3.05, 4.65]
const LONG := 6.0
const STANDS := 6

var strokes := 0                           # how many pulls it has taken since the round began
var begun := -1000.0                       # the host's clock at the last one
var since := LONG                          # seconds into the stroke
var _turning: ShaderMaterial               # this mill's own copies: another one stands still meanwhile
var _steam: ShaderMaterial
var _cloud: MeshInstance3D
var _voice: AudioStreamPlayer3D
var _holders: Array[Node3D] = []           # seven: six stands and, out of sight, a scrap of the pair that comes next, or its materials would first be seen as the bell lifts
var _glowing: Node3D


func _ready() -> void:
	add_to_group("horn_mill")
	set_process(since < LONG)


# ---------------------------------------------------------------- working it

# Its link was switched, either way. moment: the host's clock then (under 0: this is the host, or practice).
func press(moment := -1.0) -> void:
	var at: float = moment if moment >= 0.0 else Rides.host_now()
	if strokes > 0 and at < begun + LONG:
		return
	strokes += 1
	begun = at
	_begin()


# For somebody who joins: [strokes, begun]; and putting it there, in the middle of a stroke if there is one.
func mark() -> Array:
	return [strokes, begun]


func set_mark(m: Array) -> void:
	if m.size() != 2 or not m.all(func(v: Variant) -> bool: return typeof(v) in [TYPE_INT, TYPE_FLOAT] and is_finite(v)):
		return
	strokes = clampi(int(m[0]), 0, 1000000)
	begun = float(m[1])
	_begin()


# A round starts: everything as it was made.
func reset() -> void:
	strokes = 0
	begun = -1000.0
	since = LONG
	set_process(false)
	if _voice != null:
		_voice.stop()
	_show(LONG)


func working() -> bool:
	return since < LONG


func _begin() -> void:
	since = clampf(Rides.host_now() - begun, 0.0, LONG) if strokes > 0 else LONG
	_own()
	_show(since)
	set_process(since < LONG)
	if since >= LONG or DisplayServer.get_name() == "headless":
		return
	if _voice == null:
		if not ResourceLoader.exists("res://assets/sfx/horn_mill.ogg"):
			return
		var sfx: GDScript = load("res://scripts/sfx.gd")
		_voice = AudioStreamPlayer3D.new()
		sfx.put(_voice, sfx.file("horn_mill"))
		_voice.unit_size = 9.0
		_voice.max_distance = 90.0
		_voice.volume_db = -9.0              # (as the Great Press)
		add_child(_voice)
	_voice.play(since if since > 0.05 else 0.0)


# The first time: copies of the materials that change during a stroke.
func _own() -> void:
	if _turning != null or get_parent() == null:
		return
	for path in [^"HmTurn", ^"Ram/HmTurn"]:
		var mi := get_parent().get_node_or_null(path) as MeshInstance3D
		if mi != null:
			if _turning == null:
				_turning = mi.material_override.duplicate()
			mi.material_override = _turning
	_cloud = get_parent().get_node_or_null(^"HmSteam") as MeshInstance3D
	if _cloud != null:
		_steam = _cloud.material_override.duplicate()
		_cloud.material_override = _steam


func _process(_delta: float) -> void:
	since = clampf(Rides.host_now() - begun, 0.0, LONG)
	if since >= LONG:
		set_process(false)
	_show(since)


# Everything as it is t seconds into the last stroke (LONG: at rest).
func _show(t: float) -> void:
	var mill := get_parent()
	if mill == null:
		return
	var table := mill.get_node_or_null(^"Table") as Node3D
	if table != null:
		table.rotation.y = table_angle(strokes, t)
	var ram := mill.get_node_or_null(^"Ram") as Node3D
	if ram != null:
		ram.position = BELL_AT - Vector3(0.0, STROKE * down(t), 0.0)
	_dress(table, strokes, t >= SWAP)
	var hot := heat(t)
	_glow(_holder(strokes) if hot > 0.0 and _turning != null else null, hot)
	if _turning != null:
		_turning.set_shader_parameter("press", pressure(t))
		_turning.set_shader_parameter("heat", pressure(t))
		_turning.set_shader_parameter("brow", smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(float(RISE[1]) - 0.4, float(RISE[1]) + 0.5, t)))
		_turning.set_shader_parameter("lamp", (0.55 + 0.45 * cos(t * TAU * 1.6)) * smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(float(RISE[1]), RISE[1] + 0.4, t)))
	if _cloud != null:
		_cloud.visible = t > FALL[1] and t < LONG
		if _steam != null:
			_steam.set_shader_parameter("since", t - FALL[1])


# How far round the table is: a sixth of a turn for each stroke; the last one in nine small jerks, one for each tooth, and a knock as it locks.
static func table_angle(n: int, t: float) -> float:
	if n <= 0:
		return 0.0
	var u := clampf((t - TURNS[0]) / (TURNS[1] - TURNS[0]), 0.0, 1.0)
	var even := smoothstep(0.0, 1.0, u) * 9.0
	var tooth := floorf(even) + smoothstep(0.1, 0.75, even - floorf(even))
	var go := lerpf(even, tooth, 0.75) / 9.0
	if t > TURNS[1]:
		var on := t - float(TURNS[1])
		go = 1.0 + 0.012 * exp(-on * 16.0) * sin(on * 52.0)
	return -TAU / STANDS * (n - 1 + go)


# How far down the bell is, 0 to 1: gathering speed, then a shiver, a rest, and up without haste.
static func down(t: float) -> float:
	if t <= FALL[0] or t >= RISE[1]:
		return 0.0
	if t < FALL[1]:
		var u: float = (t - FALL[0]) / (FALL[1] - FALL[0])
		return 0.3 * u * u + 0.7 * pow(u, 4.5)
	var on: float = t - FALL[1]
	if t < RISE[0]:
		return 1.0 - 0.016 * exp(-on * 13.0) * absf(sin(on * 46.0))
	return 1.0 - smoothstep(float(RISE[0]), float(RISE[1]), t)


# What the gauges say and how the fire burns, 0 to 1: it builds, jumps with the strike, holds while the bell is down, and dies away.
static func pressure(t: float) -> float:
	if t < FALL[1]:
		return 0.62 * smoothstep(0.0, float(FALL[1]), t)
	var on: float = t - FALL[1]
	return (0.62 + 0.38 * (1.0 - exp(-on * 9.0)) + 0.07 * sin(on * 21.0) * exp(-on * 2.5)) * (1.0 - smoothstep(float(RISE[0]), LONG, t))


# How hot the new pair is: white under the bell, its own colors again by the end.
static func heat(t: float) -> float:
	if t < SWAP or t >= LONG:
		return 0.0
	return 1.0 - smoothstep(float(RISE[0]) + 0.35, LONG, t)


# Which pair of horns stand i carries after n strokes (its number in the endless row; Horns.KINDS over and over). The one coming to the front
# keeps its old pair until the bell is over it.
static func pair_on(i: int, n: int, swapped: bool) -> int:
	var k := n - posmod(n - i, STANDS)
	return k - STANDS if k == n and n > 0 and not swapped else k


# ---------------------------------------------------------------- its horns

func _holder(k: int) -> Node3D:
	for h in _holders:
		if h.get_meta(&"pair") == posmod(k, Horns.KINDS.size()):
			return h
	return null


# Puts every pair where it belongs. (Nothing is taken off a stand that stays as it is: only what changes is touched.)
func _dress(table: Node3D, n: int, swapped: bool) -> void:
	if table == null:
		return
	if _holders.is_empty():
		for i in STANDS + 1:
			var h := Node3D.new()
			h.name = "Horns%d" % i
			h.set_meta(&"pair", -1)
			table.add_child(h)
			_holders.append(h)
		for kind: String in Horns.KINDS:      # (all twelve now, so that nobody's pull of the lever has to wait for a pair)
			Horns.parts(kind)
	var want := {}   # pair -> its stand, or -1: ready, unseen
	for i in STANDS:
		want[posmod(pair_on(i, n, swapped), Horns.KINDS.size())] = i
	want[posmod(n + 1 if swapped or n == 0 else n, Horns.KINDS.size())] = -1
	var free := _holders.filter(func(h: Node3D) -> bool: return not want.has(h.get_meta(&"pair")))
	for k: int in want:
		var h := _holder(k)
		if h == null:
			h = free.pop_back()
			_fill(h, k, want[k] < 0)
		var i: int = want[k]
		if h.get_meta(&"stand", -2) == i:
			continue
		if i >= 0 and h.get_meta(&"scrap", false):
			_fill(h, k)
		h.set_meta(&"stand", i)
		h.visible = i >= 0
		if i >= 0:
			var b := Basis(Vector3.UP, TAU * i / STANDS)
			h.transform = Transform3D(b.scaled(Vector3.ONE * HEAD), b * Vector3(0.0, CROWN, STAND))


func _fill(h: Node3D, k: int, scrap := false) -> void:
	for c in h.get_children():
		h.remove_child(c)
		if c.is_inside_tree():
			c.queue_free()
		else:
			c.free()
	h.set_meta(&"pair", k)
	h.set_meta(&"scrap", scrap)
	h.set_meta(&"stand", -2)
	for e: Array in Horns.parts(Horns.KINDS[k]):
		var mi := MeshInstance3D.new()
		mi.name = e[0]
		mi.mesh = e[6] if scrap else e[1]
		mi.material_override = e[2]
		mi.transform = e[3]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e[0].begins_with("Horn") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = e[5]
		mi.set_meta("no_collide", true)
		mi.set_meta("no_grime", true)
		mi.set_meta(&"film", e[7])
		if scrap:
			mi.material_overlay = e[7]      # (cold, so there is nothing to see: its shader has to be ready too)
		h.add_child(mi)


# Only this pair is hot, and this much. (A film of its own for each of its horns: another mill's may be hot at another time.)
func _glow(h: Node3D, hot := 0.0) -> void:
	if h != _glowing:
		if _glowing != null:
			for mi: MeshInstance3D in _glowing.get_children():
				mi.material_overlay = null
		_glowing = h
	if h != null:
		for mi: MeshInstance3D in h.get_children():
			if mi.get_meta(&"film", null) != null:
				if mi.material_overlay == null:
					mi.material_overlay = mi.get_meta(&"film").duplicate()
				(mi.material_overlay as ShaderMaterial).set_shader_parameter("hm_hot", hot)
