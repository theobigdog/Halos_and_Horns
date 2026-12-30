# The four wooden cutouts, things you can be (Dec 29): an angel and a demon from an old village play and two from a school fair. Numbers, voices
# and moves; the shapes are in cutout_props_shapes.gd, the wood and the paint in cutout_props_shaders.gd, all the rest in coffee_props_kit.gd (SETS).
# E rocks one on its foot while it says one of the taunts the players had till now, another each time. Which one is told by the number of the
# press and by nothing else (ORDER), and that number is the same in every game, of a real one on a lever as of a disguise. It feels like
# chance because the presser's own game skips ahead by a die of its own (`another`; power_links.gd next_press): the others get the number.
extends RefCounted

const FAIR := ["Decorations", "Party", "Playground"]
const SPECS := {
	"cutout_angel_medieval": ["Angel cutout (medieval)", Vector3(0.961, 1.270, 0.340), ["Decorations", "Castle"], false],
	"cutout_angel_modern": ["Angel cutout (contemporary)", Vector3(0.968, 1.213, 0.300), FAIR, false],
	"cutout_demon_medieval": ["Demon cutout (medieval)", Vector3(0.972, 1.288, 0.340), ["Decorations", "Castle"], false],
	"cutout_demon_modern": ["Demon cutout (contemporary)", Vector3(0.972, 1.169, 0.300), FAIR, false],
}
const SCALE := {}
const TIME := {"cutout_angel_medieval": 3.4, "cutout_angel_modern": 3.4, "cutout_demon_medieval": 3.4, "cutout_demon_modern": 3.4}
const VERBS := {"cutout_angel_medieval": "rock and taunt", "cutout_angel_modern": "rock and taunt", "cutout_demon_medieval": "rock and taunt", "cutout_demon_modern": "rock and taunt"}
const TOGGLES := {}
const SOUNDS := {}   # (another each time: `said`)

# The voices: [its file in assets/sfx ("": made in code, demon_taunts.gd), its syllables, measured: [seconds into it, how strong], ...]. They were the
# players' own taunts; the players may get others, these stay here.
const VOICES := {
	"demon": {
		"laugh": ["demon_laugh_a", [[0.35, 0.8], [0.63, 0.6], [0.77, 0.65], [1.0, 0.7], [1.14, 0.85], [1.36, 0.85], [1.5, 0.9], [1.68, 0.95], [1.9, 1.0]]],
		"nyah": ["", [[0.02, 0.8], [0.19, 0.9], [0.42, 0.85], [0.72, 0.9], [0.90, 0.85], [1.13, 1.0]]],
		"over_here": ["demon_over_here_a", [[0.2, 1.0], [0.53, 0.75], [0.83, 0.55], [1.34, 0.75]]],
		"signature": ["demon_signature_a", [[0.22, 0.7], [0.5, 1.0], [0.92, 0.85]]],
		"whistle": ["demon_whistle_a", [[0.12, 0.9], [0.52, 1.0]]],
		"wolf_whistle": ["demon_wolf_whistle_a", [[0.16, 0.9], [0.67, 1.0]]],
	},
	"angel": {
		"laugh": ["angel_laugh_b", [[0.13, 0.75], [0.38, 0.85], [0.55, 1.0], [0.76, 0.6], [0.93, 0.55], [1.08, 0.6], [1.25, 0.6], [1.49, 0.75]]],
		"sing_song": ["angel_sing_song_a", [[0.17, 0.6], [0.41, 0.5], [0.59, 1.0], [0.8, 0.8], [0.97, 0.5]]],
		"signature": ["angel_signature_a", [[0.12, 0.6], [0.51, 1.0]]],
		"whistle": ["angel_whistle_a", [[0.2, 0.9], [0.57, 1.0]]],
		"giggle_a": ["angel_giggle_a", [[0.12, 0.6], [0.39, 0.7], [0.55, 0.7], [0.76, 0.8], [0.89, 0.7], [1.23, 0.8], [1.51, 0.7], [1.66, 0.6]]],
		"giggle_b": ["angel_giggle_b", [[0.18, 0.7], [0.35, 0.7], [0.52, 0.8], [0.73, 0.8], [0.93, 0.8]]],
		"giggle_c": ["angel_giggle_c", [[0.28, 0.7], [0.46, 0.7], [0.62, 0.8], [0.81, 0.8], [0.99, 0.7], [1.14, 0.7], [1.36, 0.7]]],
		"giggle_e": ["angel_giggle_e", [[0.18, 0.8], [0.34, 0.8], [0.56, 1.0]]],
		"giggle_g": ["angel_giggle_g", [[0.28, 0.7], [0.48, 0.7], [0.72, 0.8], [0.96, 0.8], [1.32, 0.8], [1.73, 0.8], [1.92, 0.7]]],
	},
}
# What the first press says, the second, and so on, and round again. Shuffled by hand: each as often as the others, never the same twice running (not
# round the end either), and the tee-hee-hee another one each time. (`giggle_d` and `giggle_f` stay the angels' own.)
const ORDER := {
	"demon": ["laugh", "wolf_whistle", "nyah", "wolf_whistle", "over_here", "whistle", "signature", "over_here", "laugh", "signature", "laugh", "nyah", "over_here", "nyah", "wolf_whistle",
		"signature", "whistle", "nyah", "laugh", "over_here", "signature", "whistle", "laugh", "wolf_whistle", "nyah", "wolf_whistle", "whistle", "signature", "whistle", "over_here"],
	"angel": ["laugh", "whistle", "laugh", "giggle_c", "laugh", "signature", "whistle", "sing_song", "signature", "sing_song", "giggle_a", "signature", "whistle",
		"laugh", "giggle_e", "sing_song", "giggle_b", "whistle", "signature", "laugh", "sing_song", "whistle", "signature", "sing_song", "giggle_g"],
}
const SAID_AT := 0.06              # s after the press it starts to speak
const DB := -7.0                   # (as the devil ducky's laughs)
const KNOCKS := [[0.24, 0.34, -19.0], [0.15, 0.15, -25.0]]   # it comes to rest: [how long it is up once more, how far (of LEAN), the knock as it lands, dB]
const LEAN := 0.085                # rad: 5 cm up at the far edge of its foot (first guess)


static func shapes() -> GDScript:
	return load("res://scripts/cutout_props_shapes.gd")


static func side(id: String) -> String:
	return "demon" if "_demon_" in id else "angel"


# ---------------------------------------------------------------- which one

static func turns(id: String) -> int:
	return ORDER[side(id)].size()


static func says(id: String, n: int) -> String:
	var o: Array = ORDER[side(id)]
	return o[posmod(n - 1, o.size())]


# The number of the next press after the nth: any that says something else.
static var _dice := RandomNumberGenerator.new()   # (its own: the global one belongs to the maps)
static func another(id: String, n: int) -> int:
	var on := range(1, turns(id)).filter(func(i: int) -> bool: return says(id, n + i).left(6) != says(id, n).left(6))   # (all giggles are one)
	return n + int(on[_dice.randi() % on.size()])


# [[when, sound, dB], ...] of the nth press.
static func said(id: String, n: int) -> Array:
	var out := [[SAID_AT, "cut_%s_%s" % [side(id), says(id, n)], DB]]
	for r: Array in rocks(side(id), says(id, n)):
		if r.size() > 3:
			out.append([r[1], "n_tap", r[3]])
	return out


static var _nyah: AudioStream
static var _lock := Mutex.new()
static func voice(sound_name: String) -> AudioStream:   # (prop_anim_sounds.gd get_sound: "cut_demon_laugh")
	var who := sound_name.get_slice("_", 1)
	var file: String = VOICES[who][sound_name.trim_prefix("cut_%s_" % who)][0]
	if file != "":
		return load("res://scripts/sfx.gd").file(file)
	_lock.lock()   # (it takes a tenth of a second to make: prop_anim_sounds.gd makes it ahead, in the background)
	if _nyah == null:
		_nyah = load("res://scripts/demon_taunts.gd").make("nyah")
	var w := _nyah
	_lock.unlock()
	return w


# ---------------------------------------------------------------- the rocking

# From one edge of its foot to the other, a lean a syllable: [[from, to, how far (rad, + to its left hand), the knock's dB if it makes one], ...]
static var _rocks := {}
static func rocks(who: String, what: String) -> Array:
	var key := who + what
	if _rocks.has(key):
		return _rocks[key]
	var syl: Array = VOICES[who][what][1]
	var out := []
	var way := 1.0
	if syl[0][0] > 0.15:   # (a small lean at once: some draw breath for a third of a second)
		out.append([0.02, SAID_AT + syl[0][0] - 0.02, -LEAN * 0.28])
	for i in syl.size():
		var from: float = SAID_AT + syl[i][0] - 0.02
		var lasts := clampf(float(syl[i + 1][0]) - float(syl[i][0]) if i + 1 < syl.size() else 0.40, 0.10, 0.42)
		out.append([from, from + lasts, way * LEAN * float(syl[i][1]) * clampf(lasts / 0.32, 0.35, 1.0)])   # (quick ones are small ones)
		way = -way
	for k: Array in KNOCKS:
		var from: float = out[-1][1]
		out.append([from, from + k[0], way * LEAN * k[1], k[2]])
		way = -way
	_rocks[key] = out
	return out


static func toggle(_id: String, _acts: Dictionary, _u: float) -> void:
	pass


static func pose(id: String, acts: Dictionary, t: float) -> void:
	var K: GDScript = load("res://scripts/coffee_props_kit.gd")
	var all := rocks(side(id), says(id, (acts["Body"] as Node3D).get_meta("n", 1)))
	var a := 0.0
	var shake := 0.0
	for r: Array in all:
		if t > r[0] and t < r[1]:
			a = r[2] * sin(PI * (t - r[0]) / (r[1] - r[0]))
		if t > r[1]:   # (each time it comes down its halo gets a jolt, the other way each time)
			shake += r[2] * 1.7 * sin((t - r[1]) * TAU * 4.6) * exp(-(t - r[1]) * 5.0)
	if a != 0.0:   # (about the lower edge of its foot on that side: that edge stays where it stands, and nothing goes into the ground)
		var foot: Array = shapes().FOOT[id]
		var edge := Vector3((float(foot[1]) - float(foot[2])) * signf(a), 0, 0)
		K.move(acts, "Body", Transform3D(Basis(), edge) * Transform3D(Basis(Vector3.BACK, -a), Vector3.ZERO) * Transform3D(Basis(), -edge))
	if acts.has("Halo"):
		shake = (shake - 0.7 * a) * (1.0 - smoothstep(float(TIME[id]) - 0.5, float(TIME[id]), t))
		K.move(acts, "Halo", Transform3D(Basis(Vector3.BACK, shake) * Basis(Vector3.RIGHT, absf(shake) * 0.5), Vector3.ZERO))
