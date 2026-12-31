# The sound effects, of two sorts:
#   made in code: warm, soft tones (detuned sine pairs, slow fade-ins, low-passed "air"), 22 kHz, played through a
#     low-pass and a room (BUS: see setup_bus);
#   finished files (assets/sfx: FILES, file()), 44 kHz, played through the room alone (BRIGHT_BUS), or their highs are lost.
# One player often plays both, one after the other, so the channel goes with the sound: put(player, stream) sets the two.
extends RefCounted

const RATE := 22050
const BUS := "SFX"
# The same room without the low-pass, for what needs its highs: the finished files (put) and the band's trumpet (band_player.gd).
# Everything done to one is done to both: the volume slider and mute (set_volume), and heal_bus.
const BRIGHT_BUS := "SFX bright"
# ...and one with nothing on it, for a voice that must be understood word for word (the Tutorial's narrators): the low-pass takes
# the edge off every s, t and f, and their recordings have a room of their own.
const VOICE_BUS := "Voice"
const BUSES := [BUS, BRIGHT_BUS, VOICE_BUS]
# What a Tutorial clip's sounds go through on their way to those two (tutorial_stage.gd), in the same order.
const CLIP_BUSES := ["Clips", "Clips bright"]

# The finished files: assets/sfx/<name>.ogg (its README has how they were made, and the credits). Everything in that folder is
# in here and played somewhere (tests/test_sounds.gd). Five go round and round: fire_burn, fly_loop, vacuum_suck, vacuum_caught, train_rattle.
const FILES := [
	"hit", "caught", "boom", "possess", "powerup", "fear_2", "hurt_a", "distress_a", "distress_b",
	"angel_trumpet_a", "angel_laugh_b", "angel_whistle_a", "angel_sing_song_a", "angel_signature_a",
	"angel_giggle_a", "angel_giggle_b", "angel_giggle_c", "angel_giggle_d", "angel_giggle_e", "angel_giggle_f", "angel_giggle_g",
	"demon_laugh_a", "demon_whistle_a", "demon_wolf_whistle_a", "demon_over_here_a", "demon_signature_a",
	"counter_bell", "hoop_buzzer", "hoop_rocket", "hoop_pop",
	"dash", "kick", "word_a", "throw_book", "impact_book", "impact_vacuum",
	"throw_harp_a", "throw_harp_b", "throw_harp_c", "impact_harp_a", "impact_harp_b", "impact_harp_c",
	"vacuum_open", "vacuum_suck", "vacuum_caught", "vacuum_close", "neutralize_cast", "neutralize_quench",
	"stomp_1", "stomp_2", "stomp_3", "fire_ignite", "fire_burn", "fly_loop", "fly_burst",
	"chapel_bell", "shrine_chime", "door_wood_shut", "door_iron_shut", "door_wood_opens_a", "door_wood_opens_b", "door_wood_closes_a", "door_wood_closes_b",
	"door_iron_opens_a", "door_iron_opens_b", "door_iron_closes_a", "door_iron_closes_b", "switch_pull_o", "window_breaks", "prop_ding", "alarm_bell", "great_press", "horn_mill", "bicycle_bell", "bulb_horn",
	"toy_lid_creak", "toy_lid_shut", "toy_lid_tap", "toy_train_roll", "camera_snap", "camera_motor",
	"train_rattle", "train_whistle", "gate_open", "gate_back", "gate_shut", "ducky_laugh_b", "ducky_laugh_c",
	# (what props do on E: prop_anim_sounds.gd FILES, all from tools/sound_lab/prop_sounds.py, Dec 29)
	"change_motor", "change_coins", "coin_slot", "coins_back", "coins_spill", "coin_flick", "coins_in_glass", "till_bell", "till_shut",
	"vend_key", "vend_coil", "vend_drop", "vend_flap", "vend_shut", "vend_heave",
	"duck_squeak_a", "duck_squeak_b", "sock_hm", "sock_dunno", "teddy_moo", "ball_rub_a", "ball_rub_b", "ball_rub_c",
	"ball_bounce_a", "ball_bounce_b", "ball_bounce_c", "ball_bounce_d", "ball_bounce_e",
	"balloon_creak_a", "balloon_creak_b", "balloon_creak_c", "balloon_creak_d", "splash_a", "splash_b", "splash_c", "pond_knock_a", "pond_knock_b", "pond_knock_c",
	"striker_mallet", "striker_up", "striker_bell", "striker_down", "striker_home",
	"spoon_stirs", "spoon_taps", "bottle_ring_a", "bottle_ring_b", "glass_lid_up", "glass_lid_down", "cups_rattle", "cup_down", "cheese_knife", "cheese_out", "cheese_back",
	"chair_folds", "casters", "casters_click", "cart_rattles", "wicker", "scale_chain_a", "scale_chain_b",
	# (...and what used to be one creak made in code for them all: Dec 30)
	"toolbox_opens", "toolbox_swings", "toolbox_shut", "fridge_opens", "fridge_shut", "cage_opens", "cage_shut",
	"outhouse_latch", "outhouse_opens", "outhouse_pulled", "outhouse_slams", "casks_lean", "casks_land", "casks_settle",
	"dummy_struck", "dummy_creak_a", "dummy_creak_b", "dummy_creak_c", "scarecrow_turns", "scarecrow_back", "handcart_creak_a", "handcart_creak_b", "wheel_spins",
	"book_tips", "books_part", "books_close", "book_home", "sofabed_out", "sofabed_in", "recliner_up", "recliner_down",
	# (...and the last five with a hinge squeak made in code: Dec 30)
	"deck_creaks", "deck_canvas_out", "deck_click", "deck_canvas_in", "wait_chair_squeaks", "wait_chair_falls",
	"board_creak_a", "board_creak_b", "board_creak_c", "board_stops", "board_settles", "valve_opens", "valve_shuts", "closet_groans", "rocker_a", "rocker_b", "rocker_c", "rocker_d",
	"closet_gasp", "closet_hangers",
	# (the skills that had no sound, the melee, a Minion's end: skill_fx.gd, and vanish_ in the user's own ears alone, main.gd)
	"teleport_out", "teleport_in", "fire_burst", "leap", "minion_pop", "vanish_on", "vanish_off",
	"melee_stick_1", "melee_stick_2", "melee_stick_3", "melee_pillow_1", "melee_pillow_2", "melee_pillow_3",
	"mini_shine", "mini_combo", "mini_ouch",
	"ticket_buzz", "office_now_serving_six", "office_wait_important", "office_remain_seated", "office_form_one", "office_no_exit",
	"curtain_run", "organ_chord_a", "organ_chord_b", "organ_chord_c", "organ_chord_d", "organ_chord_e",
	# (what an instrument says when it is knocked: choir_works.gd SAYS)
	"knock_accordion_a", "knock_accordion_b", "knock_accordion_c", "knock_bagpipes_a", "knock_bagpipes_b", "knock_bagpipes_c",
	"knock_bass_a", "knock_bass_b", "knock_bass_c", "knock_bassdrum_a", "knock_bassdrum_b", "knock_bassdrum_c",
	"knock_case_a", "knock_case_b", "knock_case_c", "knock_guitar_a", "knock_guitar_b", "knock_guitar_c",
	"knock_harp_a", "knock_harp_b", "knock_harp_c", "knock_harpsichord_a", "knock_harpsichord_b", "knock_harpsichord_c",
	"knock_lute_a", "knock_lute_b", "knock_lute_c", "knock_organ_a", "knock_organ_b", "knock_organ_c",
	"knock_snare_a", "knock_snare_b", "knock_snare_c", "knock_stand_a", "knock_stand_b", "knock_stand_c",
	"knock_tambourine_a", "knock_tambourine_b", "knock_tambourine_c", "knock_trumpet_a", "knock_trumpet_b", "knock_trumpet_c",
	"knock_tuba_a", "knock_tuba_b", "knock_tuba_c", "knock_violin_a", "knock_violin_b", "knock_violin_c",
	"knock_xylophone_a", "knock_xylophone_b", "knock_xylophone_c",
]
static var _files := {}
static var _files_lock := Mutex.new()


# One of FILES, read once and kept (fx_warmup.gd reads them all while the game starts). From any thread.
static func file(what: String) -> AudioStream:
	_files_lock.lock()
	var have: AudioStream = _files.get(what)
	_files_lock.unlock()
	if have == null:
		have = load("res://assets/sfx/%s.ogg" % what)
		_files_lock.lock()
		_files[what] = have
		_files_lock.unlock()
	return have


# Hand a player (2D or 3D) its sound, and the channel that sound wants. A Tutorial clip's player stays on the clips' channels.
static func put(player: Node, stream: AudioStream) -> void:
	player.set("stream", stream)
	player.set("bus", bus_for(stream, String(player.get("bus")) in CLIP_BUSES))


static func bus_for(stream: AudioStream, in_clip := false) -> String:
	var bright := stream != null and not stream is AudioStreamWAV   # (what is made in code is always a WAV)
	return (CLIP_BUSES if in_clip else [BUS, BRIGHT_BUS])[1 if bright else 0]


# Creates the SFX audio bus: a low-pass filter to remove harsh highs, then
# reverb so sounds feel like they're in a space instead of right in your ear. And its bright twin.
static func setup_bus() -> void:
	for bus: String in BUSES:
		if AudioServer.get_bus_index(bus) != -1:
			continue
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus)
		AudioServer.set_bus_send(idx, "Master")
		_add_effects(idx)


# How loud the sound effects are (0 to 1, 0 = mute).
static func set_volume(linear: float) -> void:
	for bus: String in BUSES:
		var idx := AudioServer.get_bus_index(bus)
		if idx != -1:
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.00001)))
			AudioServer.set_bus_mute(idx, linear <= 0.000001)


# Sound effects went silent for good for one player, mid-game (Ted, Nov 27; music still played). One bad sample
# (not-a-number) poisons a reverb for ever, so the bus's effects are made fresh at the start of every round, and
# whenever its level reads as not-a-number (main.gd checks every couple of seconds).
static func heal_bus(force := false) -> bool:
	var healed := false
	for bus: String in BUSES:
		healed = _heal(AudioServer.get_bus_index(bus), force) or healed
	return healed


static func _heal(idx: int, force: bool) -> bool:
	if idx == -1:
		return false
	var peak := AudioServer.get_bus_peak_volume_left_db(idx, 0) + AudioServer.get_bus_peak_volume_right_db(idx, 0)
	var bad := is_nan(peak) or (is_inf(peak) and peak > 0.0)
	if not force and not bad:
		return false
	while AudioServer.get_bus_effect_count(idx) > 0:
		AudioServer.remove_bus_effect(idx, 0)
	_add_effects(idx)
	return true


static func _add_effects(idx: int) -> void:
	if AudioServer.get_bus_name(idx) == VOICE_BUS:
		return
	if AudioServer.get_bus_name(idx) != BRIGHT_BUS:
		var lowpass := AudioEffectLowPassFilter.new()
		lowpass.cutoff_hz = 3200.0
		AudioServer.add_bus_effect(idx, lowpass)
	var reverb := AudioEffectReverb.new()
	reverb.room_size = 0.55
	reverb.damping = 0.65
	reverb.spread = 0.8
	reverb.wet = 0.22
	reverb.dry = 0.85
	AudioServer.add_bus_effect(idx, reverb)


# partials: [[Hz, loudness], ...]. Each partial is doubled with a copy detuned by
# `detune_cents`, which beats gently against it - that's what makes it warm.
# attack: fade-in seconds (longer = softer start, no click or "pop").
# air: soft low-passed noise mixed in (a breathy whoosh). glide: pitch at the end
# relative to the start.
static func tone(partials: Array, seconds: float, volume: float, attack: float,
		detune_cents := 7.0, air := 0.0, glide := 1.0) -> AudioStreamWAV:
	var n := int(RATE * seconds)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phases := []
	for k in partials.size() * 2:
		phases.append(randf() * TAU)   # random start phases: no identical clicky starts
	var detune := pow(2.0, detune_cents / 1200.0)
	var noise := 0.0
	var noise2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var u := float(i) / n
		# Smooth (sine-shaped) fade-in, then a gentle curved fade-out to exact silence.
		var env := sin(minf(t / attack, 1.0) * PI * 0.5)
		env *= pow(1.0 - u, 1.6)
		var bend := lerpf(1.0, glide, u)
		var s := 0.0
		for k in partials.size():
			var f: float = partials[k][0] * bend
			phases[k * 2] += TAU * f / RATE
			phases[k * 2 + 1] += TAU * f * detune / RATE
			s += (sin(phases[k * 2]) + sin(phases[k * 2 + 1])) * 0.5 * partials[k][1]
		if air > 0.0:
			# Two-stage smoothing makes the noise a soft "fff", not a hiss.
			noise = lerpf(noise, randf_range(-1.0, 1.0), 0.05)
			noise2 = lerpf(noise2, noise, 0.05)
			s += noise2 * air * 12.0
		data.encode_s16(i * 2, int(clampf(s * env * volume, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


# The sounds a round plays to whoever they concern, by name, each made or read once: main.gd gets all of them on a worker while
# the game starts; the Tutorial's clips ask for one at a time.
const GAME := ["hit", "caught", "boom", "distress", "possess", "sense", "bounce", "powerup", "fear", "hurt", "vanish_on", "vanish_off"]
static var game_sounds := {}


static func game(what: String) -> AudioStream:
	if not game_sounds.has(what):
		game_sounds[what] = make(what)
	return game_sounds[what]


static func make(what: String) -> AudioStream:
	match what:
		"distress":   # hit as a demon: a yelp. Two of them, taking turns
			var both := AudioStreamRandomizer.new()
			both.playback_mode = AudioStreamRandomizer.PLAYBACK_SEQUENTIAL
			both.random_pitch = 1.0
			both.random_volume_offset_db = 0.0
			both.add_stream(-1, file("distress_a"))
			both.add_stream(-1, file("distress_b"))
			return both
		"sense":      # Cherub Sense alarm: the cherub's little horn fanfare.
			return voice([[784, 784, 0.09, 1.0, 0.02], [988, 988, 0.09, 1.0, 0.02], [1175, 1175, 0.22, 1.0, 0.0]], 0.24, 0.0, 0.03, 0.03)
		"bounce":
			return voice([[180, 520, 0.16, 0.9, 0.0], [520, 380, 0.12, 0.5, 0.0]], 0.18, 0.0, 0.02, 0.02)
		"fear":       # Fear: a hellish roar.
			return file("fear_2")
		"hurt":       # hit as a demon, under the yelp: a gravelly grunt
			return file("hurt_a")
	return file(what)   # ("hit", "caught", "boom", "possess", "powerup", "vanish_on", "vanish_off")


# ---------- voices ----------
# syllables: [[pitch_start_Hz, pitch_end_Hz, seconds, loudness, gap_after_seconds], ...]
# Pitches are the voice's fundamental; harmonics on top make it sound vocal.
# rasp = gravelly growl (demons), breath = airy noise, vibrato = pitch wobble depth.
static func voice(syllables: Array, volume := 0.25, rasp := 0.0, breath := 0.05,
		vibrato := 0.02) -> AudioStreamWAV:
	var total := 0.0
	for s in syllables:
		total += s[2] + s[4]
	total += 0.05
	var n := int(RATE * total)
	var data := PackedByteArray()
	data.resize(n * 2)
	var harmonics := [1.0, 0.6, 0.45, 0.3, 0.2, 0.12]
	var phase := 0.0
	var noise := 0.0
	var i0 := 0
	for s in syllables:
		var len_n := int(RATE * s[2])
		for j in len_n:
			var u := float(j) / len_n
			var t := float(j) / RATE
			# soft start and end per syllable
			var env: float = minf(t / 0.015, 1.0) * minf((s[2] - t) / 0.04, 1.0) * s[3]
			var f: float = lerpf(s[0], s[1], u) * (1.0 + vibrato * sin(TAU * 5.5 * t))
			phase += TAU * f / RATE
			var v := 0.0
			for k in harmonics.size():
				v += sin(phase * (k + 1)) * harmonics[k]
			v /= 2.0
			if rasp > 0.0:   # flutter the loudness ~35 times a second: gravelly
				v *= 1.0 - rasp * (0.5 + 0.5 * sin(TAU * 35.0 * t + randf() * 0.6))
			noise = lerpf(noise, randf_range(-1.0, 1.0), 0.15)
			v += noise * breath * 3.0
			var idx := i0 + j
			if idx < n:
				data.encode_s16(idx * 2, int(clampf(v * env * volume, -1.0, 1.0) * 32767.0))
		i0 += len_n + int(RATE * s[4])
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
