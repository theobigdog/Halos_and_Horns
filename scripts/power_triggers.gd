# Powerables, the triggers (Ted, Dec 10: "levers, vertical and horizontal pressure plates and any other trigger(s)
# you can think of... a more current themed set of stuff, and then a more medieval themed set"). Map pieces of type
# "building" (kinds below), placed, turned and raised in Creative like the hooks; power_links.gd wires them to what
# they switch (the piece key "power": a link number) and runs them in a round.
#
#   levers (wall and floor), push buttons, pull cords, wheels: a player in reach looking at one presses X ("power")
#   pressure plates: touching the plate's face. The floor plate is stood on, the wall plate bumped into, the ceiling
#                    plate hit with your head; a plate turned to any angle works along its own face (a thin Touch
#                    area just in front of the face: whatever stands against the face is in it).
#
# Each kind comes modern and medieval; "look" 0..3 is its finish (Creative's Colors 1-4). Wall kinds: the back is
# the -z face at z = 0, facing +z, from y = 0 up (as hooks.gd). Floor kinds stand on y = 0. Ceiling kinds hang from
# y = 0 down (as the disco ball: a click on a ceiling hangs it there).
#
# Only the trigger that was worked moves (Ted, Dec 14: "more like a 3-way switch... the only toggle that should be
# animated is the one that was used, while all props would be animated"): a lever or wheel keeps its OWN position,
# flipped each time it is worked, so two levers on one link can stand either way while the link is on or off. Buttons,
# pulls and plates spring back: they show a press. Every move is a short eased tween (nothing snaps, nothing strobes).
# The status lamp on the modern wall lever follows its own lever (green thrown, red back), a steady low glow.
#
# Sounds (Ted, Dec 14: "way too loud... quietly and brief, and less jarring"): a lever a soft click, a plate a soft
# click-thunk, a button almost nothing, a pull a small click (the bell pull a faint muffled bell), a wheel a quiet
# squeak and hiss while it turns. Made in code here (`_make_sound`, SOUNDS), levels measured against the doors' and
# the E actions' quiet sounds (peak and loudest-50-ms RMS, with each player's volume_db).
extends Node3D

const CP = preload("res://scripts/classic_props.gd")
const RM = preload("res://scripts/refined_models.gd")
const P = preload("res://scripts/kitchen_parts.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Finish = preload("res://scripts/finish_switches.gd")

const KINDS := {
	"power_lever_wall_modern": "Lever on a wall (modern, industrial)",
	"power_lever_wall_medieval": "Lever on a wall (medieval, iron on oak)",
	"power_lever_floor_modern": "Floor lever (modern, steel)",
	"power_lever_floor_medieval": "Floor lever (medieval, pole in a stone block)",
	"power_button_modern": "Push button (modern, wall box)",
	"power_button_medieval": "Push button (medieval, carved stone)",
	"power_plate_modern": "Pressure plate, floor (modern: stand on it)",
	"power_plate_medieval": "Pressure plate, floor (medieval: stand on it)",
	"power_plate_wall_modern": "Pressure plate, wall (modern: bump into it)",
	"power_plate_wall_medieval": "Pressure plate, wall (medieval: bump into it)",
	"power_plate_ceiling_modern": "Pressure plate, ceiling (modern: hit it with your head)",
	"power_plate_ceiling_medieval": "Pressure plate, ceiling (medieval: hit it with your head)",
	"power_pull_modern": "Pull cord (modern, ceiling, T-handle)",
	"power_pull_medieval": "Bell pull (medieval, ceiling)",
	"power_wheel_modern": "Valve wheel (modern, wall)",
	"power_wheel_medieval": "Windlass wheel (medieval, wall)",
}
# (as built: width, height, depth)
const SIZES := {
	"power_lever_wall_modern": Vector3(0.15, 0.38, 0.24), "power_lever_wall_medieval": Vector3(0.24, 0.5, 0.3),
	"power_lever_floor_modern": Vector3(0.36, 0.83, 0.62), "power_lever_floor_medieval": Vector3(0.44, 1.12, 0.84),
	"power_button_modern": Vector3(0.12, 0.12, 0.09), "power_button_medieval": Vector3(0.24, 0.24, 0.09),
	"power_plate_modern": Vector3(0.84, 0.05, 0.84), "power_plate_medieval": Vector3(0.86, 0.06, 0.86),
	"power_plate_wall_modern": Vector3(0.84, 0.84, 0.05), "power_plate_wall_medieval": Vector3(0.86, 0.86, 0.06),
	"power_plate_ceiling_modern": Vector3(0.84, 0.05, 0.84), "power_plate_ceiling_medieval": Vector3(0.86, 0.06, 0.86),
	"power_pull_modern": Vector3(0.12, 0.8, 0.12), "power_pull_medieval": Vector3(0.12, 1.05, 0.12),
	"power_wheel_modern": Vector3(0.32, 0.36, 0.14), "power_wheel_medieval": Vector3(0.56, 0.56, 0.12),
}

const REACH := 2.4          # how far from your chest a switch can be worked (as a door)
const HOST_SLACK := 2.8     # the host's check allows this much more (its position for you is a little old)

# Finishes (look 0..3). Modern: housing, accent (handle, knob, button). Medieval: metal, wood, stone, cloth.
const M_HOUSING := [Color("d9ad22"), Color("8c9298"), Color("b3352b"), Color("e4e3de")]
const M_ACCENT := [Color("c02a20"), Color("1e1e20"), Color("202022"), Color("c02a20")]
const STEEL := Color("b8bdc3")
const STEEL_D := Color("5b6066")
const RUBBER := Color("26262a")
const O_METAL := [Color("2b2b2e"), Color("8c6a33"), Color("3a3a3e"), Color("c4a04c")]
const O_WOOD := [Color("6c4a2c"), Color("4b3321"), Color("97785a"), Color("3e2a1c")]
const O_STONE := [Color("8f8c86"), Color("b7a47e"), Color("66635f"), Color("c8c3b7")]
const O_CLOTH := [Color("8e1f24"), Color("23386e"), Color("2f5a33"), Color("5a2a66")]

static var _cache := {}
static var _sounds := {}
static var _glow := {}

var kind := ""
var look := 0
var mode := ""             # "lever", "button", "plate", "pull", "wheel"
var link := 0              # its link (power_links.gd sets it; a trigger nobody linked has one of its own)
var on := false            # (levers and wheels) thrown: its own position, not its link's (see the header)
var _move: Node3D
var _rest := Transform3D.IDENTITY
var _tw: Tween
var _snd: AudioStreamPlayer3D
var _touching := {}        # (plates) bodies standing against the face
var _fired_at := -100.0    # (plates) when our own player last set it off here
var _left_at := -100.0     # (plates) when our own player last stepped off


static func mode_of(k: String) -> String:
	for m: String in ["lever", "button", "plate", "pull", "wheel"]:
		if k.begins_with("power_" + m):
			return m
	return ""


static func is_modern(k: String) -> bool:
	return k.ends_with("_modern")


static func size(k: String) -> Vector3:
	return SIZES.get(k, Vector3(0.2, 0.2, 0.2))


# What X does, for the hint ("" for a plate: plates are touched).
static func verb_of(k: String) -> String:
	match mode_of(k):
		"lever": return "throw the lever"
		"button": return "press the button"
		"pull": return "pull the cord" if is_modern(k) else "pull the bell rope"
		"wheel": return "turn the wheel"
	return ""


# How the built shape sits in the piece: plates are made lying face up and turned onto a wall or a ceiling.
static func _mount(k: String) -> Transform3D:
	var half := size(k.replace("_wall", "").replace("_ceiling", "")).z * 0.5
	if k.begins_with("power_plate_wall"):
		return Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, half, 0.0))   # (face +z, bottom edge on y = 0)
	if k.begins_with("power_plate_ceiling"):
		return Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO)   # (face down, hanging from y = 0)
	return Transform3D.IDENTITY


static func make(k: String, lk := 0) -> Node3D:
	if not KINDS.has(k):
		k = "power_lever_wall_modern"
	lk = clampi(lk, 0, 3)
	var root = load("res://scripts/power_triggers.gd").new()
	root.name = "PowerTrigger"
	root.kind = k
	root.look = lk
	root.mode = mode_of(k)
	root.set_meta("power_trigger", k)
	var key := "%s|%d" % [k, lk]
	if not _cache.has(key):
		_cache[key] = _build(k, lk)
	var b: Dictionary = _cache[key]
	var mount := Node3D.new()
	mount.name = "Mount"
	mount.transform = _mount(k)
	root.add_child(mount)
	for e: Array in b["fixed"]:
		mount.add_child(_mi(e))
	var mv := Node3D.new()
	mv.name = "Move"
	mv.transform = b["pivot"]
	mount.add_child(mv)
	for e: Array in b["move"]:
		mv.add_child(_mi(e))
	root._move = mv
	root._rest = b["pivot"]
	root._pose(0.0)   # (levers start thrown back: off)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	if root.mode != "plate":
		body.add_to_group("power_switch")   # (X finds a switch by its body: power_links.gd pick())
	for bx: Array in b["boxes"]:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = bx[0]
		cs.shape = box
		cs.position = bx[1]
		body.add_child(cs)
	mount.add_child(body)
	if b.has("touch"):
		# Just in front of the plate's face (as it stands at rest): what is pressed against the face is in here.
		var area := Area3D.new()
		area.name = "Touch"
		area.collision_layer = 0
		area.collision_mask = 1
		area.monitorable = false
		var acs := CollisionShape3D.new()
		var abox := BoxShape3D.new()
		abox.size = b["touch"][0]
		acs.shape = abox
		acs.position = b["touch"][1]
		area.add_child(acs)
		mount.add_child(area)
	if b.has("lamp"):
		var lamp := MeshInstance3D.new()
		lamp.name = "StatusLamp"
		lamp.mesh = b["lamp"][0]
		lamp.position = b["lamp"][1]
		lamp.material_override = _lamp_mat(false)
		mount.add_child(lamp)
	return root


static func _mi(e: Array) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "m_" + str(e[0])
	mi.mesh = e[1]
	mi.material_override = _mat(e[0])
	return mi


static func _mat(m: String) -> Material:
	if Finish.owns(m):
		return Finish.material(m)
	match m:
		"paint": return RM._paint(Color.WHITE, 0.42, 0.2)
		"steel": return CP._vmat("metal", 0.32, 0.85)
		"iron": return RM._paint(Color.WHITE, 0.6, 0.55)
		"wood": return CP._vmat("wood", 0.78)
		"stone": return CP._vmat("stone")
		"cloth": return CP._vmat("cloth", 0.92)
	return CP._vmat("", 0.8)


# The modern lever's status lamp: a soft steady green when on, a dim red when off (low emission: under glow).
static func _lamp_mat(lit: bool) -> Material:
	if not _glow.has(lit):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.25, 0.85, 0.35) if lit else Color(0.45, 0.1, 0.08)
		m.emission_enabled = true
		m.emission = Color(0.3, 0.95, 0.4) if lit else Color(0.5, 0.08, 0.05)
		m.emission_energy_multiplier = 0.55 if lit else 0.15
		m.roughness = 0.25
		_glow[lit] = m
	return _glow[lit]


# ---------------------------------------------------------------- in a round

func _ready() -> void:
	var area := get_node_or_null("Mount/Touch") as Area3D
	if area != null:
		area.body_entered.connect(_on_touch.bind(true))
		area.body_exited.connect(_on_touch.bind(false))


func key() -> Vector3:
	return global_position


func is_switch() -> bool:
	return mode != "plate"


# Where it is worked from: the handle's pivot (a plate: the middle of its face).
func reach_point() -> Vector3:
	return _move.global_position if _move != null else global_position


func verb() -> String:
	return verb_of(kind)


func _on_touch(body: Node, entered: bool) -> void:
	if not (body.is_in_group("snow_walker") or body.is_in_group("demon") or body.is_in_group("prop")):
		return   # (people and props: not the floor it lies on)
	# (a real prop lying on a plate holds it down too, as a disguise does: only our own player sets it off,
	# power_links.plate_touched)
	if entered:
		_touching[body.get_instance_id()] = true
	else:
		_touching.erase(body.get_instance_id())
	_plate_pose()
	load("res://scripts/power_links.gd").plate_touched(self, body, entered)


# This trigger was the one worked (its link has already switched everything in it): only this one moves and sounds.
func used() -> void:
	match mode:
		"lever", "wheel":
			on = not on
			_lamp_show()
			_swing()
			_play()
		"button", "pull":
			_spring()
			_play()
		"plate":
			if _touching.is_empty():
				_spring()   # (someone pressed it on another screen: it dips and comes back)
			_play()


# A lever or wheel put straight to a position, no sound (a round starting: all back; a joiner told how each stands).
func set_thrown(v: bool) -> void:
	if mode != "lever" and mode != "wheel":
		return
	on = v
	_lamp_show()
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_set_t(1.0 if on else 0.0)


func _lamp_show() -> void:
	var lamp := get_node_or_null("Mount/StatusLamp") as MeshInstance3D
	if lamp != null:
		lamp.material_override = _lamp_mat(on)


# t: 0 rest .. 1 thrown / pressed
func _pose(t: float) -> void:
	if _move == null:
		return
	var xf := _rest
	match mode:
		"lever":
			var floor_lever := kind.begins_with("power_lever_floor")
			var a0 := -0.5 if floor_lever else PI - 0.62
			var a1 := 0.5 if floor_lever else 0.62
			xf.basis = Basis(Vector3.RIGHT, lerpf(a0, a1, t))
		"wheel":
			xf.basis = Basis(Vector3.BACK, -PI * t)
		"button":
			xf.origin += Vector3(0, 0, -(0.009 if is_modern(kind) else 0.015)) * t
		"plate":
			xf.origin += Vector3(0, -(0.012 if is_modern(kind) else 0.014), 0) * t
		"pull":
			xf.origin += Vector3(0, -0.07, 0) * t
			xf.basis = Basis(Vector3.RIGHT, 0.05 * sin(t * PI))
	_move.transform = xf


func _new_tween() -> Tween:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = create_tween()
	return _tw


var _t := 0.0


func _set_t(t: float) -> void:
	_t = t
	_pose(t)


func _swing() -> void:
	if not is_inside_tree():
		_pose(1.0 if on else 0.0)
		return
	var tw := _new_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(_set_t, _t, 1.0 if on else 0.0, 0.6 if mode == "wheel" else 0.32)


# Pressed and let go (a button, a pull, a plate someone stepped on elsewhere).
func _spring() -> void:
	if not is_inside_tree():
		return
	var tw := _new_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_method(_set_t, _t, 1.0, 0.12 if mode != "pull" else 0.18)
	tw.tween_interval(0.15)
	tw.set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(_set_t, 1.0, 0.0, 0.3 if mode != "pull" else 0.45)


# A plate stays down while anyone stands against it.
func _plate_pose() -> void:
	if mode != "plate" or not is_inside_tree():
		return
	var want := 0.0 if _touching.is_empty() else 1.0
	var tw := _new_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_method(_set_t, _t, want, 0.14 if want > 0.5 else 0.3)


# ---------------------------------------------------------------- sounds (made here, their own random numbers)
# (Ted, Dec 14: "way too loud... quietly and brief, and less jarring". Each is soft-edged and low-passed; the level
# is the player's volume_db (SOUNDS), the file itself peaks at 0.8. Every number here is a first guess.)

const RATE := 22050
# name -> [volume_db, seconds]
const SOUNDS := {
	"lever_m": [-12.0, 0.4],    # a soft click as the handle seats (and a fainter one as it leaves)
	"lever_o": [-12.5, 0.42],   # the same in iron on oak: a duller, woodier click
	"button_m": [-20.0, 0.36],  # barely there: a tiny tick in, a tinier one out
	"button_o": [-22.0, 0.36],
	"plate_m": [-15.0, 0.3],    # a soft, damped click-thunk (no ring: it rang like a tapped tray before)
	"plate_o": [-15.0, 0.32],   # stone settling in its well
	"pull_m": [-16.0, 0.5],     # a small click down and back
	"pull_o": [-22.5, 0.9],     # the bell pull: a faint, muffled bell somewhere off
	"wheel_m": [-9.5, 0.72],   # a valve: a quiet squeak over a hiss while it turns
	"wheel_o": [-9.0, 0.72],   # a windlass: a quiet wooden squeak, a breath of rope
}


static func sound_names() -> Array:
	return SOUNDS.keys()


static func sound_db(nm: String) -> float:
	return float(SOUNDS.get(nm, [-20.0, 0.3])[0])


func _play() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _snd == null:
		_snd = AudioStreamPlayer3D.new()
		_snd.bus = Sfx.BUS
		_snd.unit_size = 4.0
		_snd.max_distance = 24.0
		add_child(_snd)
	var nm := _sound_name()
	if not _sounds.has(nm):
		_sounds[nm] = _make_sound(nm)
	_snd.position = to_local(reach_point())
	_snd.stream = _sounds[nm]
	_snd.volume_db = sound_db(nm)
	_snd.pitch_scale = 0.95 + 0.1 * fposmod(key().x * 0.37 + key().z * 0.61, 1.0)
	_snd.play()


func _sound_name() -> String:
	return "%s_%s" % [mode, "m" if is_modern(kind) else "o"]


static func _make_sound(nm: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(nm) & 0x7fffffff
	var b := PackedFloat32Array()
	b.resize(int(RATE * float(SOUNDS.get(nm, [0.0, 0.3])[1])))
	match nm:
		"lever_m":
			_knock(b, 0.0, [2400.0, 3900.0], 260.0, 0.3, 2200.0, rng)
			_knock(b, 0.27, [1900.0, 3100.0], 200.0, 1.0, 1800.0, rng)   # (the swing is 0.32 s: it seats here)
			_knock(b, 0.27, [420.0], 140.0, 0.45, 900.0, rng)
		"lever_o":
			_knock(b, 0.0, [900.0, 1700.0], 240.0, 0.25, 1500.0, rng)
			_knock(b, 0.28, [640.0, 1350.0], 170.0, 1.0, 1200.0, rng)
			_knock(b, 0.28, [190.0], 110.0, 0.5, 600.0, rng)
		"button_m":
			_knock(b, 0.0, [3000.0, 4600.0], 420.0, 1.0, 3000.0, rng)
			_knock(b, 0.27, [2700.0], 420.0, 0.55, 3000.0, rng)   # (pressed 0.12 s, held 0.15: let go)
		"button_o":
			_knock(b, 0.0, [1100.0, 2100.0], 360.0, 1.0, 2500.0, rng)
			_knock(b, 0.27, [950.0], 360.0, 0.5, 2500.0, rng)
		"plate_m":
			_knock(b, 0.0, [150.0, 235.0], 75.0, 1.0, 380.0, rng)   # (the plate going down on its stops: a dull thunk)
			_knock(b, 0.008, [1700.0], 320.0, 0.35, 2500.0, rng)    # (and a small click in it)
		"plate_o":
			_knock(b, 0.0, [105.0, 168.0], 65.0, 1.0, 300.0, rng)
			_knock(b, 0.006, [1150.0], 300.0, 0.3, 2200.0, rng)
			_grit(b, 0.0, 0.05, 0.12, rng)
		"pull_m":
			_knock(b, 0.0, [2100.0, 3300.0], 320.0, 1.0, 2400.0, rng)
			_knock(b, 0.33, [1800.0], 320.0, 0.5, 2400.0, rng)
		"pull_o":
			_knock(b, 0.0, [1300.0], 300.0, 0.25, 2000.0, rng)
			_bell(b, 0.02, 760.0, 1.0)
		"wheel_m":
			_hiss(b, 0.0, 0.66, 0.8, 1200.0, 3600.0, rng)
			_squeak(b, 0.05, 0.6, 1450.0, 34.0, 0.7, rng)
		"wheel_o":
			_hiss(b, 0.0, 0.66, 0.4, 900.0, 3200.0, rng)
			_squeak(b, 0.04, 0.62, 620.0, 24.0, 1.0, rng)
	# soften the very top, then the file peaks at 0.8 with a short fade at its end
	var lp := 0.0
	var peak := 0.0001
	for i in b.size():
		lp = lerpf(lp, b[i], 0.6)
		b[i] = lp
		peak = maxf(peak, absf(lp))
	var n := b.size()
	var fade := mini(int(RATE * 0.03), n / 4)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var g := 0.8 / peak
		if i > n - fade:
			g *= float(n - i) / fade
		data.encode_s16(i * 2, int(clampf(b[i] * g, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


# A soft knock added in at `at` s: a puff of noise (dying at `ex` per s, eased in over 1.5 ms so it never cracks)
# through a few damped body modes (dying at `decay` per s), scaled so its own peak is `loud`.
static func _knock(b: PackedFloat32Array, at: float, freqs: Array, decay: float, loud: float, ex: float, rng: RandomNumberGenerator) -> void:
	var i0 := int(at * RATE)
	var n := mini(b.size() - i0, int(RATE * 7.0 / decay))
	if n <= 0:
		return
	var tmp := PackedFloat32Array()
	tmp.resize(n)
	var modes := []
	for f in freqs:
		modes.append([0.0, 0.0])
	var peak := 0.0001
	for j in n:
		var t := float(j) / RATE
		var e := rng.randf_range(-1.0, 1.0) * exp(-t * ex) * minf(t / 0.0015, 1.0)
		var s := 0.0
		for m in freqs.size():
			var md: Array = modes[m]
			var w := TAU * float(freqs[m]) / RATE
			var damp := exp(-decay * (1.0 + m * 0.6) / RATE)
			var y: float = 2.0 * damp * cos(w) * float(md[0]) - damp * damp * float(md[1]) + e
			md[1] = md[0]
			md[0] = y
			s += y * (1.0 if m == 0 else 0.6 / m)
		tmp[j] = s
		peak = maxf(peak, absf(s))
	for j in n:
		b[i0 + j] += tmp[j] * loud / peak


# Stone grit: a little rough low noise under a stone plate's thunk.
static func _grit(b: PackedFloat32Array, at: float, secs: float, loud: float, rng: RandomNumberGenerator) -> void:
	var i0 := int(at * RATE)
	var lp := 0.0
	for j in mini(int(secs * RATE), b.size() - i0):
		var u := float(j) / (secs * RATE)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.15)
		b[i0 + j] += lp * loud * 2.5 * sin(u * PI) * (0.6 + 0.4 * rng.randf())


# A faint bell somewhere off: a few partials, the bright ones dying first, muffled.
static func _bell(b: PackedFloat32Array, at: float, hz: float, loud: float) -> void:
	var i0 := int(at * RATE)
	var parts := [[1.0, 1.0, 4.5], [2.0, 0.35, 7.0], [2.4, 0.22, 9.0], [3.0, 0.12, 12.0]]
	for j in b.size() - i0:
		var t := float(j) / RATE
		var s := 0.0
		for p: Array in parts:
			s += sin(TAU * hz * float(p[0]) * t) * float(p[1]) * exp(-t * float(p[2]))
		b[i0 + j] += s * loud * 0.6 * minf(t / 0.004, 1.0)


# A hiss: noise between lo and hi Hz, swelling and dying over the turn.
static func _hiss(b: PackedFloat32Array, at: float, secs: float, loud: float, lo: float, hi: float, rng: RandomNumberGenerator) -> void:
	var i0 := int(at * RATE)
	var a_hi := 1.0 - exp(-TAU * hi / RATE)
	var a_lo := 1.0 - exp(-TAU * lo / RATE)
	var l1 := 0.0
	var l2 := 0.0
	for j in mini(int(secs * RATE), b.size() - i0):
		var u := float(j) / (secs * RATE)
		var x := rng.randf_range(-1.0, 1.0)
		l1 += (x - l1) * a_hi     # (below hi)
		l2 += (l1 - l2) * a_lo    # (what is below lo, taken away next)
		var env := pow(sin(u * PI), 0.8) * (0.85 + 0.15 * sin(u * 31.0))
		b[i0 + j] += (l1 - l2) * loud * 1.6 * env


# A squeak: a thin tone that wanders in pitch and sticks and slips (pulses `slips` times a second), coming and going.
static func _squeak(b: PackedFloat32Array, at: float, secs: float, hz: float, slips: float, loud: float, rng: RandomNumberGenerator) -> void:
	var i0 := int(at * RATE)
	var ph := 0.0
	var f := hz
	var lp := 0.0
	for j in mini(int(secs * RATE), b.size() - i0):
		var t := float(j) / RATE
		var u := t / secs
		f = lerpf(f, hz * (0.88 + 0.3 * u + 0.12 * rng.randf()), 0.003)
		ph += f / RATE
		var tone := sin(TAU * ph) + 0.25 * sin(TAU * ph * 2.0) + 0.1 * sin(TAU * ph * 3.0)
		var slip := 0.35 + 0.65 * pow(maxf(0.0, sin(t * slips * TAU)), 3.0)
		var env := pow(sin(minf(u, 1.0) * PI), 1.4)
		lp = lerpf(lp, tone * slip * env, 0.5)
		b[i0 + j] += lp * loud * 0.45


# ---------------------------------------------------------------- building the shapes

static func _st(k: Dictionary, m: String) -> SurfaceTool:
	if not k.has(m):
		k[m] = P.begin()
	return k[m]


static func _end_all(k: Dictionary) -> Array:
	var out := []
	for m: String in k:
		var mesh := CP._end(k[m], true)
		if mesh.get_surface_count() > 0:
			out.append([m, mesh])
	return out


# A capped round rod from a to b (a little chamfer at each end).
static func _cyl(st: SurfaceTool, a: Vector3, b: Vector3, r: float, col: Color, n := 0) -> void:
	var d := b - a
	var L := d.length()
	if L < 0.0001:
		return
	var y := d / L
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	var e := minf(r * 0.25, minf(0.004, L * 0.2))
	var side := col.darkened(0.02)
	P.into(st, Transform3D(Basis(x, y, z), a), func(s: SurfaceTool):
		P.lathe(s, [[0.0, 0.0, col], [r - e, 0.0, side], [r, e], [r, L - e], [r - e, L, col], [0.0, L]], Vector3.ZERO, n))


# A lathe profile turned round an axis other than y (axis: where the profile's y goes).
static func _turned(st: SurfaceTool, at: Vector3, axis: Vector3, prof: Array, n := 0) -> void:
	var y := axis.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	P.into(st, Transform3D(Basis(x, y, z), at), func(s: SurfaceTool): P.lathe(s, prof, Vector3.ZERO, n))


# A ring of round bar (a wheel's rim) round c in the plane of u and v.
static func _ring(st: SurfaceTool, c: Vector3, u: Vector3, v: Vector3, big_r: float, r: float, col: Color) -> void:
	var segs := clampi(P.sides(big_r) * 2 / 3, 24, 48)
	var pts := P.arc(c, u, v, big_r, 0.0, TAU, segs)
	P.tube(st, pts, r, col, maxi(8, P.sides(r)))


# A screw or rivet head on a face pointing `out`.
static func _rivet(st: SurfaceTool, at: Vector3, out: Vector3, r: float, col: Color) -> void:
	_turned(st, at, out, [[r, 0.0, col], [r, r * 0.25], [r * 0.7, r * 0.6], [0.0, r * 0.7]], 10)


static func _build(k: String, lk: int) -> Dictionary:
	var fixed := {}
	var move := {}
	var out := {"pivot": Transform3D.IDENTITY, "boxes": []}
	var housing: Color = M_HOUSING[lk]
	var accent: Color = M_ACCENT[lk]
	var metal: Color = O_METAL[lk]
	var wood: Color = O_WOOD[lk]
	var stone: Color = O_STONE[lk]
	var mk := "iron" if lk != 1 and lk != 3 else "steel"   # (bronze and gilt shine; iron is dull)
	# (Dec 23: the shapes are finish_switches.gd's; what is below still sets the pivot, the boxes and the touch)
	var made := {"fixed": {}, "move": {}}
	var done: bool = Finish.trigger(k, made["fixed"], made["move"], {"housing": housing, "accent": accent, "metal": metal, "wood": wood, "stone": stone, "cloth": O_CLOTH[lk]}, lk)
	match k:
		"power_lever_wall_modern":
			var pv := Vector3(0.0, 0.18, 0.056)
			var paint := _st(fixed, "paint")
			P.sb(paint, Vector3(0.0, 0.18, 0.016), Vector3(0.15, 0.34, 0.032), 0.012, housing)
			var steel := _st(fixed, "steel")
			for x: float in [-0.024, 0.024]:
				P.sb(steel, Vector3(x, 0.15, 0.034), Vector3(0.012, 0.2, 0.008), 0.003, STEEL)   # (the slot's rails)
				P.sb(steel, Vector3(x * 1.25, pv.y, pv.z - 0.006), Vector3(0.01, 0.06, 0.046), 0.004, STEEL)   # (the hub's cheeks)
			P.hbox(_st(fixed, "rubber"), Vector3(0.0, 0.15, 0.0335), Vector3(0.034, 0.19, 0.003), RUBBER)
			for c: Vector2 in [Vector2(-0.055, 0.03), Vector2(0.055, 0.03), Vector2(-0.055, 0.33), Vector2(0.055, 0.33)]:
				_rivet(steel, Vector3(c.x, c.y, 0.032), Vector3.BACK, 0.007, STEEL_D)
			_turned(steel, Vector3(0.0, 0.315, 0.032), Vector3.BACK, [[0.016, 0.0, STEEL_D], [0.016, 0.004], [0.0, 0.004]], 16)   # (the lamp's bezel)
			out["lamp"] = [_lamp_mesh(0.011), Vector3(0.0, 0.315, 0.036)]
			var ms := _st(move, "steel")
			_cyl(ms, Vector3(-0.024, 0, 0), Vector3(0.024, 0, 0), 0.014, STEEL)
			_cyl(ms, Vector3(0, 0, 0), Vector3(0, 0.13, 0), 0.0085, STEEL)
			_turned(_st(move, "paint"), Vector3(0.0, 0.12, 0.0), Vector3.UP,
					[[0.0, 0.0, accent], [0.013, 0.0], [0.017, 0.015], [0.017, 0.075], [0.013, 0.088], [0.0, 0.09]], 18)
			out["pivot"] = Transform3D(Basis(), pv)
			out["boxes"] = [[Vector3(0.15, 0.36, 0.036), Vector3(0.0, 0.18, 0.018)], [Vector3(0.06, 0.4, 0.2), Vector3(0.0, 0.18, 0.12)]]
		"power_lever_wall_medieval":
			var pv := Vector3(0.0, 0.21, 0.092)
			P.sb(_st(fixed, "wood"), Vector3(0.0, 0.21, 0.02), Vector3(0.24, 0.42, 0.04), 0.01, wood)
			var ir := _st(fixed, mk)
			P.sb(ir, Vector3(0.0, 0.21, 0.044), Vector3(0.12, 0.32, 0.01), 0.004, metal)
			for c: Vector2 in [Vector2(-0.04, 0.07), Vector2(0.04, 0.07), Vector2(-0.04, 0.35), Vector2(0.04, 0.35), Vector2(-0.04, 0.21), Vector2(0.04, 0.21)]:
				_rivet(ir, Vector3(c.x, c.y, 0.049), Vector3.BACK, 0.009, metal.lightened(0.12))
			for x: float in [-0.032, 0.032]:
				P.sb(ir, Vector3(x, pv.y, 0.068), Vector3(0.012, 0.075, 0.05), 0.004, metal)
			var mi := _st(move, mk)
			_cyl(mi, Vector3(-0.026, 0, 0), Vector3(0.026, 0, 0), 0.017, metal)
			P.sb(mi, Vector3(0.0, 0.1, 0.0), Vector3(0.018, 0.2, 0.013), 0.005, metal)
			_turned(_st(move, "wood"), Vector3(0.0, 0.19, 0.0), Vector3.UP,
					[[0.0, 0.0, wood.lightened(0.15)], [0.016, 0.0], [0.021, 0.02], [0.02, 0.08], [0.016, 0.1], [0.0, 0.104]], 16)
			out["pivot"] = Transform3D(Basis(), pv)
			out["boxes"] = [[Vector3(0.24, 0.42, 0.04), Vector3(0.0, 0.21, 0.02)], [Vector3(0.07, 0.6, 0.26), Vector3(0.0, 0.21, 0.17)]]
		"power_lever_floor_modern":
			var pv := Vector3(0.0, 0.13, 0.0)
			P.sb(_st(fixed, "paint"), Vector3(0.0, 0.075, 0.0), Vector3(0.28, 0.12, 0.22), 0.015, housing)
			var steel := _st(fixed, "steel")
			P.sb(steel, Vector3(0.0, 0.009, 0.0), Vector3(0.36, 0.018, 0.28), 0.005, STEEL_D)
			for c: Vector2 in [Vector2(-0.155, -0.115), Vector2(0.155, -0.115), Vector2(-0.155, 0.115), Vector2(0.155, 0.115)]:
				_rivet(steel, Vector3(c.x, 0.018, c.y), Vector3.UP, 0.009, STEEL)
			for x: float in [-0.026, 0.026]:
				P.sb(steel, Vector3(x, 0.139, 0.0), Vector3(0.014, 0.012, 0.18), 0.003, STEEL)
			P.hbox(_st(fixed, "rubber"), Vector3(0.0, 0.1365, 0.0), Vector3(0.038, 0.004, 0.17), RUBBER)
			var ms := _st(move, "steel")
			_cyl(ms, Vector3(-0.02, 0, 0), Vector3(0.02, 0, 0), 0.018, STEEL)
			_cyl(ms, Vector3(0, 0, 0), Vector3(0, 0.56, 0), 0.013, STEEL)
			_turned(_st(move, "paint"), Vector3(0.0, 0.5, 0.0), Vector3.UP,
					[[0.0, 0.0, accent], [0.017, 0.0], [0.021, 0.02], [0.021, 0.17], [0.016, 0.19], [0.0, 0.195]], 18)
			out["pivot"] = Transform3D(Basis(), pv)
			out["boxes"] = [[Vector3(0.36, 0.15, 0.28), Vector3(0.0, 0.075, 0.0)], [Vector3(0.08, 0.66, 0.62), Vector3(0.0, 0.45, 0.0)]]
		"power_lever_floor_medieval":
			var pv := Vector3(0.0, 0.37, 0.0)
			P.sb(_st(fixed, "stone"), Vector3(0.0, 0.16, 0.0), Vector3(0.42, 0.32, 0.36), 0.025, stone)
			var ir := _st(fixed, mk)
			P.sb(ir, Vector3(0.0, 0.326, 0.0), Vector3(0.14, 0.014, 0.32), 0.004, metal)
			for x: float in [-0.036, 0.036]:
				P.sb(ir, Vector3(x, pv.y - 0.012, 0.0), Vector3(0.014, 0.075, 0.07), 0.004, metal)
			for c: Vector2 in [Vector2(-0.052, -0.13), Vector2(0.052, -0.13), Vector2(-0.052, 0.13), Vector2(0.052, 0.13)]:
				_rivet(ir, Vector3(c.x, 0.333, c.y), Vector3.UP, 0.008, metal.lightened(0.12))
			P.hbox(_st(fixed, "rubber"), Vector3(0.0, 0.3335, 0.0), Vector3(0.046, 0.002, 0.25), RUBBER)
			var mi := _st(move, mk)
			_cyl(mi, Vector3(-0.026, 0, 0), Vector3(0.026, 0, 0), 0.02, metal)
			_turned(mi, Vector3(0.0, 0.0, 0.0), Vector3.UP, [[0.0, 0.0, metal], [0.029, 0.0], [0.029, 0.09], [0.0, 0.09]], 16)
			_turned(mi, Vector3(0.0, 0.7, 0.0), Vector3.UP, [[0.0, 0.0, metal], [0.028, 0.0], [0.028, 0.03], [0.02, 0.045], [0.0, 0.05]], 16)
			_cyl(_st(move, "wood"), Vector3(0, 0.085, 0), Vector3(0, 0.705, 0), 0.024, wood)
			out["pivot"] = Transform3D(Basis(), pv)
			out["boxes"] = [[Vector3(0.42, 0.34, 0.36), Vector3(0.0, 0.17, 0.0)], [Vector3(0.08, 0.76, 0.72), Vector3(0.0, 0.74, 0.0)]]
		"power_button_modern":
			var pv := Vector3(0.0, 0.06, 0.06)
			P.sb(_st(fixed, "paint"), Vector3(0.0, 0.06, 0.03), Vector3(0.12, 0.12, 0.06), 0.012, housing)
			var steel := _st(fixed, "steel")
			_turned(steel, Vector3(0.0, 0.06, 0.059), Vector3.BACK, [[0.044, 0.0, STEEL], [0.044, 0.006], [0.04, 0.012], [0.033, 0.012, STEEL_D], [0.033, 0.002], [0.0, 0.002]], 28)
			for c: Vector2 in [Vector2(-0.045, 0.015), Vector2(0.045, 0.015), Vector2(-0.045, 0.105), Vector2(0.045, 0.105)]:
				_rivet(steel, Vector3(c.x, c.y, 0.06), Vector3.BACK, 0.005, STEEL_D)
			_turned(_st(move, "paint"), Vector3.ZERO, Vector3.BACK,
					[[0.0, 0.0, accent], [0.02, 0.0], [0.02, 0.012], [0.03, 0.014], [0.032, 0.02], [0.027, 0.027], [0.0, 0.03]], 28)
			out["pivot"] = Transform3D(Basis(), pv)
			out["boxes"] = [[Vector3(0.12, 0.12, 0.09), Vector3(0.0, 0.06, 0.045)]]
		"power_button_medieval":
			var pv := Vector3(0.0, 0.12, 0.06)
			var st := _st(fixed, "stone")
			P.sb(st, Vector3(0.0, 0.12, 0.03), Vector3(0.24, 0.24, 0.06), 0.012, stone)
			for s: Array in [[Vector3(0.0, 0.192, 0.064), Vector3(0.158, 0.014, 0.012)], [Vector3(0.0, 0.048, 0.064), Vector3(0.158, 0.014, 0.012)],
					[Vector3(-0.072, 0.12, 0.064), Vector3(0.014, 0.13, 0.012)], [Vector3(0.072, 0.12, 0.064), Vector3(0.014, 0.13, 0.012)]]:
				P.sb(st, s[0], s[1], 0.004, stone.darkened(0.08))   # (the carved frame round the button)
			P.sb(_st(move, "stone"), Vector3(0.0, 0.0, 0.012), Vector3(0.11, 0.11, 0.036), 0.008, stone.lightened(0.06))
			var em := _st(move, mk)
			_turned(em, Vector3(0.0, 0.0, 0.03), Vector3.BACK, [[0.032, 0.0, metal], [0.032, 0.004], [0.026, 0.006], [0.022, 0.006, metal.darkened(0.2)], [0.022, 0.003], [0.009, 0.003, metal], [0.009, 0.008], [0.0, 0.009]], 24)
			out["pivot"] = Transform3D(Basis(), pv)
			out["boxes"] = [[Vector3(0.24, 0.24, 0.09), Vector3(0.0, 0.12, 0.045)]]
		"power_plate_modern", "power_plate_wall_modern", "power_plate_ceiling_modern":
			P.sb(_st(fixed, "paint"), Vector3(0.0, 0.012, 0.0), Vector3(0.84, 0.024, 0.84), 0.01, housing)
			var ms := _st(move, "steel")
			P.sb(ms, Vector3(0.0, 0.031, 0.0), Vector3(0.72, 0.022, 0.72), 0.006, STEEL)
			# a diamond tread, the bars leaning alternately
			for i in 6:
				for j in 6:
					var c := Vector3(-0.275 + i * 0.11, 0.0435, -0.275 + j * 0.11)
					P.hbox(ms, c, Vector3(0.07, 0.005, 0.016), STEEL.lightened(0.05), Basis(Vector3.UP, PI * 0.25 if (i + j) % 2 == 0 else -PI * 0.25))
			out["boxes"] = [[Vector3(0.84, 0.042, 0.84), Vector3(0.0, 0.021, 0.0)]]
			out["touch"] = [Vector3(0.78, 0.07, 0.78), Vector3(0.0, 0.042 + 0.035, 0.0)]
		"power_plate_medieval", "power_plate_wall_medieval", "power_plate_ceiling_medieval":
			P.sb(_st(fixed, "stone"), Vector3(0.0, 0.013, 0.0), Vector3(0.86, 0.026, 0.86), 0.012, stone.darkened(0.15))
			var ms := _st(move, "stone")
			P.sb(ms, Vector3(0.0, 0.036, 0.0), Vector3(0.7, 0.03, 0.7), 0.01, stone)
			var em := _st(move, mk)
			_turned(em, Vector3(0.0, 0.05, 0.0), Vector3.UP, [[0.21, 0.0, metal], [0.21, 0.005], [0.205, 0.007], [0.175, 0.007, stone.darkened(0.22)], [0.17, 0.005], [0.17, 0.002], [0.0, 0.002]], 48)   # (a sunk stone well, an iron rose on it)
			_turned(em, Vector3(0.0, 0.05, 0.0), Vector3.UP, [[0.06, 0.0, metal], [0.06, 0.006], [0.045, 0.012], [0.0, 0.014]], 28)
			for a in 8:
				var d := Vector3(cos(TAU * a / 8.0), 0.0, sin(TAU * a / 8.0))
				P.sb(em, Vector3(0.0, 0.0535, 0.0) + d * (0.105 if a % 2 == 0 else 0.085), Vector3(0.11 if a % 2 == 0 else 0.07, 0.005, 0.016 if a % 2 == 0 else 0.012), 0.002, metal, Basis(Vector3.UP, -TAU * a / 8.0))   # (a compass rose: long and short arms)
			for c: Vector2 in [Vector2(-0.3, -0.3), Vector2(0.3, -0.3), Vector2(-0.3, 0.3), Vector2(0.3, 0.3)]:
				_rivet(em, Vector3(c.x, 0.051, c.y), Vector3.UP, 0.014, metal.lightened(0.1))
			out["boxes"] = [[Vector3(0.86, 0.05, 0.86), Vector3(0.0, 0.025, 0.0)]]
			out["touch"] = [Vector3(0.8, 0.07, 0.8), Vector3(0.0, 0.05 + 0.035, 0.0)]
		"power_pull_modern":
			var paint := _st(fixed, "paint")
			_turned(paint, Vector3(0.0, -0.024, 0.0), Vector3.UP, [[0.0, 0.0, Color("ece9e2")], [0.04, 0.0], [0.046, 0.008], [0.048, 0.024], [0.0, 0.024]], 28)
			var ms := _st(move, "rubber")
			_cyl(ms, Vector3(0, 0.0, 0), Vector3(0, -0.66, 0), 0.0075, Color("e9e4d8"), 10)   # (a thick braided cord)
			var mp := _st(move, "paint")
			_turned(mp, Vector3(0.0, -0.72, 0.0), Vector3.UP, [[0.0, 0.0, accent], [0.012, 0.0], [0.016, 0.02], [0.012, 0.06], [0.0, 0.065]], 16)
			_cyl(mp, Vector3(-0.055, -0.715, 0), Vector3(0.055, -0.715, 0), 0.014, accent, 16)
			out["pivot"] = Transform3D(Basis(), Vector3(0.0, -0.024, 0.0))
			out["boxes"] = [[Vector3(0.12, 0.76, 0.1), Vector3(0.0, -0.38, 0.0)]]
		"power_pull_medieval":
			var ir := _st(fixed, mk)
			_turned(ir, Vector3(0.0, -0.012, 0.0), Vector3.UP, [[0.0, 0.0, metal], [0.05, 0.0], [0.055, 0.006], [0.055, 0.012], [0.0, 0.012]], 24)
			var mi := _st(move, mk)
			# an eye hanging from the plate, and the band's brass bar
			_ring(mi, Vector3(0.0, -0.03, 0.0), Vector3.RIGHT, Vector3.UP, 0.016, 0.005, metal)
			_cyl(mi, Vector3(-0.05, -0.06, 0), Vector3(0.05, -0.06, 0), 0.008, metal)
			var cloth: Color = O_CLOTH[lk]
			P.sb(_st(move, "cloth"), Vector3(0.0, -0.48, 0.0), Vector3(0.075, 0.82, 0.014), 0.006, cloth)
			var trim := _st(move, mk)
			for x: float in [-0.034, 0.034]:
				P.sb(trim, Vector3(x, -0.48, 0.0), Vector3(0.008, 0.8, 0.018), 0.003, Color("c9a24a"))   # (gold braid down each edge)
			_turned(trim, Vector3(0.0, -1.0, 0.0), Vector3.UP, [[0.0, 0.0, Color("c9a24a")], [0.012, 0.0], [0.03, 0.06], [0.022, 0.09], [0.026, 0.1], [0.012, 0.112], [0.0, 0.112]], 18)   # (the tassel)
			out["pivot"] = Transform3D(Basis(), Vector3(0.0, -0.012, 0.0))
			out["boxes"] = [[Vector3(0.12, 1.0, 0.08), Vector3(0.0, -0.5, 0.0)]]
		"power_wheel_modern":
			var c := Vector3(0.0, 0.18, 0.0)
			var steel := _st(fixed, "steel")
			_turned(steel, c, Vector3.BACK, [[0.0, 0.0, STEEL_D], [0.055, 0.0], [0.055, 0.012], [0.03, 0.016, STEEL], [0.026, 0.02], [0.026, 0.095], [0.0, 0.095]], 28)
			for a in 4:
				var d := Vector3(cos(TAU * a / 4.0 + 0.4), sin(TAU * a / 4.0 + 0.4), 0.0)
				_rivet(steel, c + d * 0.043 + Vector3(0, 0, 0.012), Vector3.BACK, 0.006, STEEL)
			var mp := _st(move, "paint")
			_ring(mp, Vector3.ZERO, Vector3.RIGHT, Vector3.UP, 0.135, 0.012, accent)
			for a in 3:
				var d := Vector3(cos(TAU * a / 3.0 + PI * 0.5), sin(TAU * a / 3.0 + PI * 0.5), 0.0)
				_cyl(mp, d * 0.022, d * 0.13, 0.008, accent, 10)
			_turned(mp, Vector3(0.0, 0.0, -0.014), Vector3.BACK, [[0.0, 0.0, accent], [0.026, 0.0], [0.026, 0.022], [0.018, 0.028], [0.0, 0.028]], 20)
			out["pivot"] = Transform3D(Basis(), c + Vector3(0.0, 0.0, 0.105))
			out["boxes"] = [[Vector3(0.3, 0.3, 0.13), Vector3(0.0, 0.18, 0.065)]]
		"power_wheel_medieval":
			var c := Vector3(0.0, 0.28, 0.0)
			P.sb(_st(fixed, "wood"), Vector3(0.0, 0.28, 0.02), Vector3(0.46, 0.5, 0.04), 0.01, wood)
			var ir := _st(fixed, mk)
			_turned(ir, c + Vector3(0, 0, 0.04), Vector3.BACK, [[0.0, 0.0, metal], [0.06, 0.0], [0.06, 0.008], [0.02, 0.012], [0.02, 0.05], [0.0, 0.05]], 24)
			for a in 4:
				var d := Vector3(cos(TAU * a / 4.0 + PI * 0.25), sin(TAU * a / 4.0 + PI * 0.25), 0.0)
				_rivet(ir, c + d * 0.042 + Vector3(0, 0, 0.048), Vector3.BACK, 0.007, metal.lightened(0.12))
			var mw := _st(move, "wood")
			var lw := wood.lightened(0.12)
			_ring(mw, Vector3.ZERO, Vector3.RIGHT, Vector3.UP, 0.18, 0.016, lw)
			for a in 6:
				var d := Vector3(cos(TAU * a / 6.0), sin(TAU * a / 6.0), 0.0)
				_cyl(mw, d * 0.03, d * 0.18, 0.011, lw, 10)
				# a turned handle out past the rim
				_turned(mw, d * 0.19, d, [[0.0, 0.0, lw], [0.012, 0.0], [0.013, 0.04], [0.019, 0.06], [0.017, 0.075], [0.0, 0.08]], 12)
			_turned(_st(move, mk), Vector3(0.0, 0.0, -0.02), Vector3.BACK, [[0.0, 0.0, metal], [0.04, 0.0], [0.04, 0.03], [0.025, 0.04], [0.0, 0.042]], 20)
			out["pivot"] = Transform3D(Basis(), c + Vector3(0.0, 0.0, 0.075))
			out["boxes"] = [[Vector3(0.46, 0.5, 0.04), Vector3(0.0, 0.28, 0.02)], [Vector3(0.54, 0.54, 0.08), Vector3(0.0, 0.28, 0.08)]]
	out["fixed"] = Finish._end(made["fixed"]) if done else _end_all(fixed)
	out["move"] = Finish._end(made["move"]) if done else _end_all(move)
	return out


static func _lamp_mesh(r: float) -> Mesh:
	var st := P.begin()
	_turned(st, Vector3.ZERO, Vector3.BACK, [[r, 0.0, Color.WHITE], [r, 0.003], [r * 0.8, r * 0.7], [r * 0.4, r * 0.95], [0.0, r]], 16)
	return CP._end(st, true)
