# Taunts: one key (1), a random one of your side's every time (Ted, Dec 25: "just make all taunts random from the full
# list of taunts"; there was a second key for a "signature" taunt, now one of the list). Angels are female (giggles, sing-song), demons are male
# (grunts, chuckles) - the reverse of Witch It, on purpose.
# Most are finished files (sfx.gd), a few are still made in code.
# A taunt's full name says whose it is and which: "demon:nyah". One that was performed more than once (TAKES) also says
# which take, "angel:giggle:c": whoever taunts picks it, and the name is what the others get, so all hear the same one.
extends RefCounted

const Sfx = preload("res://scripts/sfx.gd")

const AngelTaunts = preload("res://scripts/angel_taunts.gd")
const DemonTaunts = preload("res://scripts/demon_taunts.gd")

# The taunts themselves come from angel_taunts.gd / demon_taunts.gd (Sara's list, Nov 25: holy trumpet,
# heavenly laugh, angel choir, come-here whistle; maniacal laugh, over-here whistle, deep nyah-nyah, low wolf
# whistle, "Ooover heeere!"). Key -> label shown on screen.
const TAUNTS := {"angel": AngelTaunts.TAUNTS, "demon": DemonTaunts.TAUNTS}

const TAKES := {"angel": AngelTaunts.TAKES, "demon": {}}

static var _cache := {}
static var _last_take := {}                        # taunt -> the take we picked last
static var _dice := RandomNumberGenerator.new()    # (its own: the global one belongs to the maps)
const GameRules = preload("res://scripts/game_rules.gd")


# The side's voice pitch from the Custom rules ("angel:..." / "demon:...": the taunt says whose it is).
static func pitch(full_name: String) -> float:
	return GameRules.f("demon_pitch") if full_name.begins_with("demon") else GameRules.f("angel_pitch")


# Random pick from all the side has. Never the same one twice in a row; nor the same take as the last time that taunt came up.
static func pick_random(role: String, last: String) -> String:
	last = ":".join(last.split(":").slice(0, 2))
	var names: Array = TAUNTS[role].keys()
	var options := []
	for taunt_name in names:
		var full: String = role + ":" + taunt_name
		if full != last:
			options.append(full)
	return _with_take(options[randi() % options.size()])


static func _with_take(full: String) -> String:
	var takes := _takes(full)
	if takes.is_empty():
		return full
	var left := takes.filter(func(t): return t != _last_take.get(full))
	_last_take[full] = left[_dice.randi() % left.size()]
	return full + ":" + _last_take[full]


static func _takes(full_name: String) -> Array:
	var parts := full_name.split(":")
	return TAKES[parts[0]].get(parts[1], [])


# Every taunt a side can make, by its full name: each take.
static func all(role: String) -> Array:
	var out := []
	for k in TAUNTS[role]:
		var takes := _takes(role + ":" + k)
		out.append_array([role + ":" + k] if takes.is_empty() else takes.map(func(t): return role + ":" + k + ":" + t))
	return out


# The taunt of a demon that sat still too long is this much of the whole one, the same on every screen (Ted, Jan 1: "maybe to 2/3 as long as it is now").
const FORCED_PART := 2.0 / 3.0
const FADE := 0.12     # s it takes to go quiet


# What `voice` has just begun to play stops after `part` of it. (One that begins meanwhile is left alone.)
static func cut_short(voice: AudioStreamPlayer3D, part: float) -> void:
	if part >= 1.0 or voice.stream == null:
		return
	var loud := voice.volume_db
	var t := voice.create_tween()
	t.tween_interval(maxf(voice.stream.get_length() * part / voice.pitch_scale - FADE, 0.0))
	t.tween_property(voice, "volume_db", loud - 40.0, FADE)
	t.tween_callback(voice.stop)
	t.tween_callback(voice.set_volume_db.bind(loud))
	voice.set_meta("cut", [t, loud])


# Before anything else is played: a cut that is still to come is called off.
static func whole_again(voice: AudioStreamPlayer3D) -> void:
	var c: Array = voice.get_meta("cut", [])
	voice.remove_meta("cut")
	if not c.is_empty() and c[0].is_valid():
		c[0].kill()
		voice.volume_db = c[1]


# Is this one of the game's taunts? (names come from other players' games)
static func known(full_name: String) -> bool:
	var role := full_name.get_slice(":", 0)
	return TAUNTS.has(role) and full_name in all(role)


static func label(full_name: String) -> String:
	var parts := full_name.split(":")
	return TAUNTS[parts[0]][parts[1]]


static var _lock := Mutex.new()
static var _warming := false


static func stream(full_name: String) -> AudioStream:
	_lock.lock()
	var have: AudioStream = _cache.get(full_name)
	_lock.unlock()
	if have:
		return have
	var parts := full_name.split(":")
	var made: AudioStream = AngelTaunts.make(parts[1], parts[2] if parts.size() > 2 else "") if parts[0] == "angel" else DemonTaunts.make(parts[1])
	_lock.lock()
	if not _cache.has(full_name):
		_cache[full_name] = made
	made = _cache[full_name]
	_lock.unlock()
	return made


# A taunt made in code takes up to half a second, and the first one used to be made right when it played,
# stalling the game (playtest, Nov 26). This makes them all in the background as the game starts.
static func warm_up() -> void:
	if _warming:
		return
	_warming = true
	var names := []
	for role in TAUNTS:
		names.append_array(all(role))
	preload("res://scripts/bg_tasks.gd").add(func():
		for n in names:
			stream(n))
