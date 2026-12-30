# Sounds for animated props (Ted's prop list, Nov 26): a lamp's chain click, a lighter's click, chewing,
# a cork pop, coins, a keg's glug, a squirt, scribbling, a gas burner, the
# oven's ding, a rocking chair's creak, a fuse's fizz and the big KABOOM. All quiet (Ted: "quiet click",
# "quiet clatter"...), short, synthesized here from fixed-seed noise and tones (no samples), and cached.
extends RefCounted

const Sfx = preload("res://scripts/sfx.gd")
const RATE := 22050

# Real recordings (picked by ear, Dec 29: tools/sound_lab/prop_sounds.py), each a finished file under the name the props' lists call it by.
# How loud one is, is in the file: a 3D player takes the highs off whatever it plays softly, so their rows play them at about -9 dB (or -5).
const FILES := [
	"change_motor", "change_coins", "coin_slot", "coins_back", "coins_spill", "coin_flick", "coins_in_glass", "till_bell", "till_shut",
	"vend_key", "vend_coil", "vend_drop", "vend_flap", "vend_shut", "vend_heave",
	"duck_squeak_a", "duck_squeak_b", "sock_hm", "sock_dunno", "teddy_moo", "ball_rub_a", "ball_rub_b", "ball_rub_c",
	"ball_bounce_a", "ball_bounce_b", "ball_bounce_c", "ball_bounce_d", "ball_bounce_e",
	"balloon_creak_a", "balloon_creak_b", "balloon_creak_c", "balloon_creak_d", "splash_a", "splash_b", "splash_c", "pond_knock_a", "pond_knock_b", "pond_knock_c",
	"striker_mallet", "striker_up", "striker_bell", "striker_down", "striker_home",
	"spoon_stirs", "spoon_taps", "bottle_ring_a", "bottle_ring_b", "glass_lid_up", "glass_lid_down", "cups_rattle", "cup_down", "cheese_knife", "cheese_out", "cheese_back",
	"chair_folds", "casters", "casters_click", "cart_rattles", "wicker", "scale_chain_a", "scale_chain_b",
	# (the props that all had the one creak made in code: Dec 30)
	"toolbox_opens", "toolbox_swings", "toolbox_shut", "fridge_opens", "fridge_shut", "cage_opens", "cage_shut",
	"outhouse_latch", "outhouse_opens", "outhouse_pulled", "outhouse_slams", "casks_lean", "casks_land", "casks_settle",
	"dummy_struck", "dummy_creak_a", "dummy_creak_b", "dummy_creak_c", "scarecrow_turns", "scarecrow_back", "handcart_creak_a", "handcart_creak_b", "wheel_spins",
	"book_tips", "books_part", "books_close", "book_home", "sofabed_out", "sofabed_in", "recliner_up", "recliner_down",
]

static var _cache := {}
static var _lock := Mutex.new()
static var _warming := false


static func get_sound(sound_name: String) -> AudioStream:
	if sound_name in FILES:
		return Sfx.file(sound_name)
	match sound_name:   # (these are files: the oven's bell; the bicycle's and the tricycle's horn, tools/sound_lab/bike_bell_horn.py, Dec 26)
		"ding": return Sfx.file("prop_ding")
		"s_bell": return Sfx.file("bicycle_bell")
		"s_honk": return Sfx.file("bulb_horn")
		"n_creak": return Sfx.file("toy_lid_creak")   # (the toy chest and the toy train, toy_props.gd: tools/sound_lab/toy_sounds.py, Dec 27; every other chest and trunk, Dec 30)
		"n_shut": return Sfx.file("toy_lid_shut")
		"n_tap": return Sfx.file("toy_lid_tap")
		"n_wheels": return Sfx.file("toy_train_roll")
		"h_gasp": return Sfx.file("closet_gasp")   # (the closet, household_props_closet.gd: tools/sound_lab/closet_sounds.py, Dec 27)
		"h_hangers": return Sfx.file("closet_hangers")
		"i_snap": return Sfx.file("camera_snap")   # (the instant camera, camera_props.gd: tools/sound_lab/camera_sounds.py, Dec 28)
		"i_motor": return Sfx.file("camera_motor")
		"p_laugh_b": return Sfx.file("ducky_laugh_b")   # (the devil ducky, pool_props.gd: tools/sound_lab/train_gate_duck.py, Dec 29)
		"p_laugh_c": return Sfx.file("ducky_laugh_c")
	if sound_name.begins_with("cut_"):   # (the wooden cutouts, cutout_props.gd: Dec 29)
		return load("res://scripts/cutout_props.gd").voice(sound_name)
	_lock.lock()
	var have: AudioStreamWAV = _cache.get(sound_name)
	_lock.unlock()
	if have != null:
		return have
	if true:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(sound_name)
		var buf: PackedFloat32Array
		match sound_name:
			"chain": buf = _chain(rng)
			"lighter": buf = _lighter(rng)
			"squish": buf = _squish(rng)
			"chew": buf = _chew(rng, false)
			"gag": buf = _chew(rng, true)
			"clatter": buf = _clatter(rng, 5, 1.0)
			"pop": buf = _pop(rng)
			"glug": buf = _glug(rng)
			"squirt": buf = _squirt(rng)
			"scribble": buf = _scribble(rng)
			"rush": buf = _rush(rng)
			"thump": buf = _thump(rng)
			"rustle": buf = _rustle(rng)
			"rock": buf = _creak(rng, 0.6, 170.0)
			"fuse": buf = _fuse(rng)
			"kaboom": buf = _kaboom(rng)
			"buzz": buf = _buzz()
			"whoosh": buf = _whoosh(rng)
			"smack": buf = _smack(rng)
			"mixer": buf = _mixer()
			"grate": buf = _grate(rng)
			"splat": buf = _splat(rng)
			"royal": buf = _royal()
			"packets": buf = _packets(rng)
			"screech": buf = _roar(rng, true)
			"croon": buf = _roar(rng, false)
			"poke": buf = _poke(rng)
			"gnash_hiss": buf = _gnash_hiss(rng, 0.85, 1.0)
			"gnash_growl": buf = _gnash_hiss(rng, 0.32, 0.35)
			"gnash_snap": buf = _gnash_snap(rng)
			"rainbow": buf = _rainbow(rng)
			"eyes_wake": buf = _eyes_wake(rng)
			"sarge_squeak": buf = _sarge_squeak(rng, false)   # (Sarge the penguin: Dec 10)
			"sarge_squeak2": buf = _sarge_squeak(rng, true)
			"sarge_flap": buf = _sarge_flap(rng)
			"print_run": buf = _print_run(rng)   # ("HP" the printer: Dec 11)
			"eyes_stare": buf = _eyes_stare(rng)
			"disco_on": buf = _disco_on()   # (Dec 13: the disco ball prop)
			"carol": buf = _carol(rng)   # (Dec 13: the snow angel)
			"cackle": buf = _cackle(rng)   # (Dec 13: the snow demon)
			"snow_splat": buf = _snow_splat(rng)
			"foam_spray": buf = _foam_spray(rng, 0.0)   # (Dec 16: the fire extinguisher)
			"foam_more": buf = _foam_spray(rng, 0.3)   # (a press while it sprays: carries straight on)
			"o_hm": buf = _hm(rng)   # (Dec 21: the demon in the outhouse)
			"s_bounce": buf = _ball_bounce(rng)   # (Dec 21: sports_props.gd)
			"y_putter": buf = _putter(rng)   # (Dec 22: the toy digger and dump truck, sandbox_props.gd)
			"y_hydro": buf = _hydro(rng, 1.0)
			"y_hydro_down": buf = _hydro(rng, -1.0)
			"y_swing": buf = _hydro(rng, 0.0)
			"y_sand": buf = _sand_slide(rng, false)
			"y_scrape": buf = _sand_slide(rng, true)
			"y_clack": buf = _clack(rng)
			"y_flutter": buf = _wings(rng)   # (Dec 22: the birdhouse, yard_props.gd)
			"y_rustle": buf = _cloth_sound(rng, false)   # (the beach umbrella)
			"y_fwump": buf = _cloth_sound(rng, true)
			"y_latch": buf = _clack(rng, 0.09)
			"y_strap": buf = _clack(rng, 0.05)
			"y_creak": buf = _hinge(rng)   # (a deck chair, a chalkboard, a closet)
			"y_clank": buf = _clank(rng)
			"y_cheep": buf = _chirps([[0.0, 3300.0, 4300.0, 0.09]])
			"y_chirps": buf = _chirps([[0.0, 3000.0, 4500.0, 0.1], [0.19, 3300.0, 4700.0, 0.09], [0.36, 4600.0, 3100.0, 0.07], [0.44, 3300.0, 4900.0, 0.13]])
			"s_pat": buf = _ball_pat(rng)   # (Dec 22: the volleyball)
			"f_clop": buf = _hollow(rng, 640.0, 26.0)   # (Dec 23: tropical_fruit.gd: coconut halves, a ripe melon, a pip)
			"f_clip": buf = _hollow(rng, 860.0, 32.0)
			"f_melon": buf = _hollow(rng, 128.0, 13.0)
			"f_pip": buf = _hollow(rng, 1450.0, 75.0)
			"p_bar_0", "p_bar_1", "p_bar_2", "p_bar_3", "p_bar_4", "p_bar_5", "p_bar_6", "p_flop", "p_boing", "p_squeak_big", "p_squeak_big2", "p_slosh", "p_pat", "p_noodle":
				buf = load("res://scripts/pool_sounds.gd").make(rng, sound_name)   # (Dec 24: pool_props.gd)
			"b_lid", "b_clang", "b_whoomp", "b_fire", "b_gasoff", "b_dent", "b_pops", "b_paper", "b_tin":
				buf = load("res://scripts/town_sounds.gd").make(rng, sound_name)   # (Dec 25: town_props.gd)
			"k_ring", "k_door", "k_cuckoo", "k_run", "k_bong", "k_ding", "k_clank", "k_bar_0", "k_bar_1", "k_bar_2", "k_bar_3", "k_doom":
				buf = load("res://scripts/clock_sounds.gd").make(rng, sound_name)   # (Dec 26: clock_props.gd)
			"c_flump", "c_glint", "v_on", "v_off": buf = load("res://scripts/home_sounds.gd").make(rng, sound_name)   # (Dec 25: sandcastle.gd, flat_tv.gd)
			"e_groove", "e_tape", "e_ring", "e_monitor_on", "e_monitor_off", "e_crt_on", "e_crt_off", "e_tower_on", "e_tower_off", "e_computer_on", "e_computer_off", "e_laptop_on", "e_laptop_off", "e_console_on", "e_console_off", "e_arcade_on", "e_arcade_off":
				buf = load("res://scripts/electronics_sounds.gd").make(rng, sound_name)   # (Dec 26: electronics_props.gd)
			"d_click", "d_rattle", "d_bar_0", "d_bar_1", "d_bar_2", "d_bar_3", "d_bar_4", "d_tada", "d_heap":
				buf = load("res://scripts/coffin_dance.gd").make(rng, sound_name)   # (Dec 26)
			"h_flump", "h_drips", "h_steam", "h_pop", "h_click", "h_vacuum", "h_sew", "h_fan_on", "h_fan_off", "l_washer_on", "l_washer_off", "l_dryer_on", "l_dryer_off":
				buf = load("res://scripts/household_props_sounds.gd").make(rng, sound_name)   # (Dec 27: household_props.gd, laundry_props.gd)
			_: buf = _tool(rng, sound_name) if sound_name.begins_with("t_") else PackedFloat32Array([0.0])   # (Dec 20: the tools)
		have = _wav(buf, 0.64 if sound_name.begins_with("p_squeak_big") else 0.8, sound_name in ["buzz", "mixer", "b_fire"])
		_lock.lock()
		_cache[sound_name] = have
		_lock.unlock()
	return have


# Sounds are made in the background at startup (like taunts), so the first press doesn't stall.
static func warm_up() -> void:
	if _warming:
		return
	_warming = true
	preload("res://scripts/bg_tasks.gd").add(_make_all, "prop sounds")


static func _make_all() -> void:
	for s in ["chain", "lighter", "squish", "chew", "gag", "clatter", "pop",
			"glug", "squirt", "scribble", "rush", "thump", "rustle", "rock", "fuse", "kaboom", "buzz", "whoosh", "smack",
			"mixer", "grate", "splat", "royal", "packets", "screech", "croon", "poke",
			"gnash_hiss", "gnash_growl", "gnash_snap", "rainbow", "eyes_wake", "eyes_stare"]:
		get_sound(s)
	for s in ["sarge_squeak", "sarge_squeak2", "sarge_flap", "print_run"]:   # (Sarge the penguin: Dec 10; the printer: Dec 11)
		get_sound(s)
	for s in ["t_whish", "t_thud", "t_snap", "t_chop", "t_saw", "t_brush", "t_slosh", "t_drill", "t_crank", "t_shave", "t_puff", "t_clang", "t_grind", "t_rattle", "t_tape", "t_ratchet", "t_tap"]:   # (the tools: Dec 20)
		get_sound(s)
	get_sound("cut_demon_nyah")
	for s in ["disco_on", "carol", "cackle", "snow_splat", "foam_spray", "foam_more", "o_hm"]:   # (Dec 13; foam: Dec 16)
		get_sound(s)
	for s in ["y_putter", "y_hydro", "y_hydro_down", "y_swing", "y_sand", "y_scrape", "y_clack", "y_rustle", "y_fwump", "y_latch", "y_strap", "y_creak", "y_clank", "y_flutter", "y_cheep", "y_chirps"]:   # (Dec 22: sandbox_props.gd, yard_props.gd)
		get_sound(s)
	for s in load("res://scripts/town_sounds.gd").ALL + load("res://scripts/home_sounds.gd").ALL + load("res://scripts/clock_sounds.gd").ALL:   # (Dec 25)
		get_sound(s)
	for s in load("res://scripts/electronics_sounds.gd").ALL:   # (Dec 26)
		get_sound(s)
	for s in load("res://scripts/household_props_sounds.gd").ALL:   # (Dec 27)
		get_sound(s)
	for s in load("res://scripts/coffin_dance.gd").ALL:   # (Dec 26)
		get_sound(s)
	for s in load("res://scripts/pool_sounds.gd").ALL:   # (Dec 24)
		get_sound(s)
	for s in ["s_bounce", "s_pat", "f_clop", "f_clip", "f_melon", "f_pip"]:   # (Dec 21: sports_props.gd; Dec 23: tropical_fruit.gd)
		get_sound(s)


static func _new(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(RATE * seconds))
	return b


# A short bright tick (a click): a burst of noise through a resonance at `hz`.
static func _tick(b: PackedFloat32Array, at: float, hz: float, loud: float, decay: float, rng: RandomNumberGenerator) -> void:
	var i0 := int(at * RATE)
	var y1 := 0.0
	var y2 := 0.0
	var w := TAU * hz / RATE
	var r := 0.985
	for j in int(RATE * 0.12):
		if i0 + j >= b.size():
			break
		var t := float(j) / RATE
		var x := rng.randf_range(-1.0, 1.0) * exp(-t * 900.0)
		var y := x + 2.0 * r * cos(w) * y1 - r * r * y2
		y2 = y1
		y1 = y
		b[i0 + j] += y * 0.08 * loud * exp(-t * decay)


# A ringing metal/ceramic ping: a few inharmonic partials.
static func _ping(b: PackedFloat32Array, at: float, hz: float, loud: float, decay: float) -> void:
	var i0 := int(at * RATE)
	for j in int(RATE * minf(5.0 / decay, 1.5)):
		if i0 + j >= b.size():
			break
		var t := float(j) / RATE
		var e := minf(t / 0.002, 1.0) * exp(-t * decay)
		b[i0 + j] += (sin(TAU * hz * t) + 0.5 * sin(TAU * hz * 2.76 * t) * exp(-t * decay) + 0.25 * sin(TAU * hz * 5.4 * t)) * e * loud


static func _chain(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.35)
	_tick(b, 0.0, 2400.0, 1.0, 60.0, rng)
	_tick(b, 0.09, 1900.0, 0.8, 70.0, rng)
	for k in 4:   # the little beads of the chain settling
		_ping(b, 0.11 + k * 0.035 + rng.randf() * 0.01, 3100.0 + rng.randf() * 600.0, 0.05, 60.0)
	return b


static func _lighter(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.45)
	_tick(b, 0.0, 3000.0, 0.9, 50.0, rng)    # the flint wheel
	_tick(b, 0.02, 2200.0, 0.5, 60.0, rng)
	# the flame catching: a soft low "fwump"
	var lp := 0.0
	for i in range(int(0.05 * RATE), b.size()):
		var t := float(i) / RATE - 0.05
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.06)
		b[i] += lp * 1.6 * minf(t / 0.03, 1.0) * exp(-t * 9.0)
	return b


static func _squish(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.6)
	var lp := 0.0
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.08)
		ph += TAU * (120.0 + 80.0 * sin(t * 31.0)) / RATE
		var env := minf(t / 0.04, 1.0) * exp(-t * 4.5)
		b[i] = (lp * 1.2 + sin(ph) * 0.25) * env * (0.6 + 0.4 * sin(t * 47.0))
	for k in 3:   # little wet bubbles
		_bubble(b, 0.08 + k * 0.13, 260.0 + k * 60.0, 0.35)
	return b


static func _bubble(b: PackedFloat32Array, at: float, hz: float, loud: float) -> void:
	var i0 := int(at * RATE)
	var ph := 0.0
	for j in int(RATE * 0.06):
		if i0 + j >= b.size():
			break
		var t := float(j) / RATE
		ph += TAU * hz * (1.0 + t * 14.0) / RATE   # a bubble's pitch rises as it pops
		b[i0 + j] += sin(ph) * loud * sin(minf(t / 0.06, 1.0) * PI)


static func _chew(rng: RandomNumberGenerator, gag: bool) -> PackedFloat32Array:
	var b := _new(1.5 if gag else 0.85)
	for k in 3:   # nom, nom, nom: a crunchy-wet bite each
		var at := k * 0.24
		var lp := 0.0
		for j in int(0.16 * RATE):
			var i := int(at * RATE) + j
			var t := float(j) / RATE
			lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.25)
			b[i] += lp * sin(t / 0.16 * PI) * (0.7 + 0.3 * rng.randf())
		_bubble(b, at + 0.05, 180.0, 0.2)
	if gag:   # "hurk": a throaty, voiced retch
		var ph := 0.0
		var lp2 := 0.0
		for j in int(0.55 * RATE):
			var i := int(0.8 * RATE) + j
			var t := float(j) / RATE
			ph += TAU * (115.0 - 30.0 * t + 6.0 * sin(t * 40.0)) / RATE
			lp2 = lerpf(lp2, rng.randf_range(-1.0, 1.0), 0.2)
			var voice := sin(ph) + 0.5 * sin(ph * 2.0) + 0.3 * sin(ph * 3.0)
			b[i] += (voice * 0.5 + lp2 * 0.6) * sin(minf(t / 0.55, 1.0) * PI) * 0.8
	return b


static func _clatter(rng: RandomNumberGenerator, count: int, pitch: float) -> PackedFloat32Array:
	var b := _new(0.7)
	for k in count:
		var at := rng.randf() * 0.35 + (0.0 if k == 0 else 0.03)
		_ping(b, at, (900.0 + rng.randf() * 900.0) * pitch, 0.12 + rng.randf() * 0.08, 28.0 + rng.randf() * 20.0)
		_tick(b, at, 2500.0, 0.3, 80.0, rng)
	return b


static func _pop(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.3)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		ph += TAU * (650.0 - 900.0 * t) / RATE
		b[i] = sin(ph) * exp(-t * 28.0) * minf(t / 0.001, 1.0)
	_tick(b, 0.0, 1400.0, 1.4, 90.0, rng)
	return b


static func _creak(rng: RandomNumberGenerator, seconds: float, hz: float) -> PackedFloat32Array:
	var b := _new(seconds)
	var ph := 0.0
	var f := hz
	for i in b.size():
		var t := float(i) / RATE
		f = lerpf(f, hz * (0.8 + 0.5 * rng.randf()), 0.002)   # a wobbling, stick-slipping squeak
		ph += TAU * f / RATE
		var saw := fposmod(ph / TAU, 1.0) * 2.0 - 1.0
		var grit := 0.6 + 0.4 * sin(t * 90.0 + sin(t * 23.0) * 3.0)
		b[i] = saw * grit * sin(minf(t / seconds, 1.0) * PI) * 0.35
	return b


static func _glug(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(1.3)
	for k in 6:
		_bubble(b, 0.05 + k * 0.19 + rng.randf() * 0.04, 140.0 + rng.randf() * 70.0, 0.5)
	var lp := 0.0
	for i in b.size():   # the trickle under it
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.15)
		b[i] += lp * 0.25 * sin(float(i) / b.size() * PI)
	return b


static func _squirt(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.55)
	var hp := 0.0
	var last := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		hp = n - last
		last = n
		var sputter := 0.55 + 0.45 * sin(t * 140.0 + sin(t * 37.0) * 4.0)
		b[i] = hp * 0.5 * sputter * minf(t / 0.02, 1.0) * exp(-t * 3.5)
	_bubble(b, 0.0, 300.0, 0.3)
	return b


static func _scribble(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(1.3)
	var bp1 := 0.0
	var bp2 := 0.0
	for i in b.size():
		var t := float(i) / RATE
		bp1 = lerpf(bp1, rng.randf_range(-1.0, 1.0), 0.5)
		bp2 = lerpf(bp2, bp1, 0.5)
		var stroke := maxf(sin(t * TAU * 5.5 + sin(t * 9.0) * 2.0), 0.0)   # pen strokes back and forth
		b[i] = (bp1 - bp2) * stroke * 1.4 * minf((1.3 - t) / 0.1, 1.0)
	return b


static func _rush(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(2.2)
	_tick(b, 0.0, 2800.0, 0.8, 60.0, rng)   # the igniter
	var lp := 0.0
	var lp2 := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.12)
		lp2 = lerpf(lp2, lp, 0.3)
		b[i] += lp2 * 1.5 * minf(t / 0.15, 1.0) * minf((2.2 - t) / 0.4, 1.0)
	return b


# An arrow going by: a short breath, rising and gone.
static func _whoosh(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.3)
	var y1 := 0.0
	var y2 := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var w := TAU * (900.0 + 2600.0 * minf(t / 0.2, 1.0)) / RATE
		var r := 0.93
		var y := rng.randf_range(-1.0, 1.0) + 2.0 * r * cos(w) * y1 - r * r * y2
		y2 = y1
		y1 = y
		b[i] = y * 0.14 * pow(minf(t / 0.19, 1.0), 2.5) * (1.0 - smoothstep(0.2, 0.3, t))
	return b


# ...and striking straw: a hard smack, the thud of the boss under it, the shaft humming as it quivers.
static func _smack(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.5)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.3)
		b[i] = (n - lp) * 0.55 * exp(-t * 260.0) + lp * 1.1 * exp(-t * 55.0) + sin(TAU * (150.0 - 160.0 * t) * t) * 0.75 * exp(-t * 24.0) \
				+ sin(TAU * 96.0 * t) * 0.16 * exp(-t * 8.0) * (0.5 + 0.5 * sin(TAU * 21.0 * t))
	return b


# The tools (tool_props.gd sounds()): all worked up from filtered noise and a few ringing tones.
static func _tool(rng: RandomNumberGenerator, what: String) -> PackedFloat32Array:
	var long: float = {"t_whish": 0.35, "t_thud": 0.4, "t_snap": 0.25, "t_chop": 0.6, "t_saw": 1.75, "t_brush": 1.3, "t_slosh": 1.7, "t_drill": 1.95, "t_crank": 1.9, "t_shave": 0.75, "t_puff": 0.7,
			"t_clang": 1.6, "t_grind": 2.5, "t_rattle": 1.0, "t_tape": 1.1, "t_ratchet": 0.7, "t_tap": 0.2}[what]
	var b := _new(long)
	match what:
		"t_snap":
			_ring(b, 0.0, [2350.0, 3710.0, 5230.0], 0.5, 38.0)
			_tick(b, 0.0, 1800.0, 1.2, 90.0, rng)
			return b
		"t_clang":   # an anvil: high partials out of step, a long tail
			_ring(b, 0.0, [1046.0, 2113.0, 2871.0, 4120.0, 5560.0], 0.75, 4.2)
			_tick(b, 0.0, 2600.0, 0.9, 120.0, rng)
			return b
		"t_rattle":
			for i in 15:
				var at := 0.03 + i * 0.058 + rng.randf() * 0.02
				_ring(b, at, [1700.0 + rng.randf() * 1900.0, 3900.0 + rng.randf() * 1500.0], 0.24 * (1.0 - 0.6 * i / 15.0), 34.0)
				_tick(b, at, 2400.0, 0.35, 120.0, rng)
			return b
		"t_ratchet":
			for i in 14:
				_tick(b, 0.02 + i * 0.045, 2900.0 + 200.0 * (i % 2), 0.8, 170.0, rng)
			return b
		"t_tap":
			_tick(b, 0.0, 1300.0, 1.4, 75.0, rng)
			_tick(b, 0.0, 420.0, 0.9, 45.0, rng)
			return b
	var lo := 0.0
	var mid := 0.0
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		lo = lerpf(lo, n, 0.06)
		mid = lerpf(mid, n, 0.35)
		var hiss := n - mid
		var fade := smoothstep(0.0, 0.04, t) * (1.0 - smoothstep(long - 0.12, long, t))
		match what:
			"t_whish": b[i] = (mid - lo) * 0.55 * pow(sin(PI * t / long), 2.0)
			"t_thud": b[i] = lo * 2.6 * exp(-t * 20.0) + mid * 0.7 * exp(-t * 60.0) + sin(TAU * (92.0 - 60.0 * t) * t) * 0.9 * exp(-t * 15.0)
			"t_chop": b[i] = (mid * 1.1 + hiss * 0.5) * exp(-t * 48.0) + sin(TAU * (178.0 - 90.0 * t) * t) * 0.8 * exp(-t * 17.0) + mid * 0.5 * exp(-absf(t - 0.11) * 40.0) * float(t > 0.05)
			"t_saw":   # to and fro, teeth catching in it
				var s := sin(t * TAU * 2.1)
				var v := absf(cos(t * TAU * 2.1))
				b[i] = (mid - lo * 0.6) * (0.55 + 0.45 * signf(sin(TAU * (120.0 + 40.0 * s) * t))) * pow(v, 1.4) * 0.8 * fade
			"t_brush": b[i] = (mid - lo) * 0.42 * (0.7 + 0.3 * sin(t * 31.0)) * fade
			"t_slosh":
				b[i] = lo * (1.1 + 0.9 * sin(t * 11.0)) * fade * 0.9
				if i % 5200 == 900:
					_bubble(b, t, 170.0 + rng.randf() * 90.0, 0.35)
			"t_drill":   # up to speed and down again
				var sp := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(long - 0.5, long, t))
				ph += (90.0 + 330.0 * sp) / RATE
				b[i] = (0.28 * signf(sin(TAU * ph)) * 0.5 + 0.3 * sin(TAU * ph * 2.01) + 0.2 * sin(TAU * ph * 5.03) + hiss * 0.12) * sp * 0.75
			"t_crank": b[i] = (sin(TAU * (215.0 + 45.0 * sin(t * 6.6)) * t) * 0.1 + mid * 0.35) * (0.5 + 0.5 * sin(t * 6.6 * 2.0)) * fade + (hiss * 0.5 if fposmod(t, 0.11) < 0.006 else 0.0) * fade
			"t_shave": b[i] = (hiss * 0.35 + mid * 0.6) * pow(sin(PI * clampf(t / 0.62, 0.0, 1.0)), 0.7) * (0.75 + 0.25 * t / long)
			"t_puff": b[i] = (mid - lo * 0.3) * 0.6 * pow(sin(PI * clampf(t / 0.62, 0.0, 1.0)), 1.6) + lo * 0.6 * exp(-t * 12.0)
			"t_grind": b[i] = (hiss * 0.45 + mid * 0.4) * (0.7 + 0.3 * sin(t * 23.0)) * fade * 0.75 + sin(TAU * 2870.0 * t) * 0.035 * fade * (0.6 + 0.4 * sin(t * 17.0))
			"t_tape": b[i] = (hiss * 0.4 + sin(TAU * (700.0 + 900.0 * t) * t) * 0.09) * fade * (0.6 + 0.4 * signf(sin(TAU * 63.0 * t)))
	return b


# Tones struck together at `at` s, each dying at its own rate (the higher the sooner).
static func _ring(b: PackedFloat32Array, at: float, tones: Array, amp: float, decay: float) -> void:
	var from := int(at * RATE)
	for i in range(from, b.size()):
		var t := float(i - from) / RATE
		var v := 0.0
		for j in tones.size():
			v += sin(TAU * float(tones[j]) * t + j) * exp(-t * decay * (1.0 + 0.55 * j)) / (1.0 + 0.5 * j)
		b[i] += v * amp * minf(t * 1500.0, 1.0) * 0.6


static func _thump(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.3)
	var ph := 0.0
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		ph += TAU * (110.0 - 120.0 * t) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.2)
		b[i] = (sin(ph) * 0.8 + lp * 0.6) * exp(-t * 18.0)   # soft thump, a little splat
	return b


static func _rustle(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.9)
	var hp := 0.0
	var last := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		hp = n - last
		last = n
		var crinkle := 1.0 if rng.randf() < 0.08 else 0.35   # paper bags crinkling
		b[i] = hp * 0.3 * crinkle * sin(minf(t / 0.9, 1.0) * PI)
	for k in 3:   # things rolling and knocking
		_ping(b, 0.1 + k * 0.2 + rng.randf() * 0.05, 500.0 + rng.randf() * 300.0, 0.08, 40.0)
	return b


static func _fuse(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(1.6)
	var hp := 0.0
	var last := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		hp = n - last
		last = n
		b[i] = hp * 0.35 * minf(t / 0.05, 1.0) * (0.8 + 0.2 * sin(t * 60.0))
		if rng.randf() < 0.004:   # sparks crackling
			b[i] += rng.randf_range(0.6, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	return b


static func _kaboom(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(2.6)
	var ph := 0.0
	var lp := 0.0
	var lp2 := 0.0
	for i in b.size():
		var t := float(i) / RATE
		ph += TAU * (30.0 + 70.0 * exp(-t * 7.0)) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.18 * exp(-t * 1.5) + 0.02)
		lp2 = lerpf(lp2, lp, 0.25)
		var crack := rng.randf_range(-1.0, 1.0) * exp(-t * 40.0)
		b[i] = (sin(ph) * 1.1 * exp(-t * 2.2) + lp2 * 3.0 * exp(-t * 1.6) + crack * 0.8) * minf(t / 0.002, 1.0)
	for k in 10:   # debris pattering down
		_tick(b, 0.4 + rng.randf() * 1.6, 900.0 + rng.randf() * 1500.0, 0.6, 50.0, rng)
	return b


# Bees: many slightly different wingbeats (whole numbers of cycles a second, so the 2 s loop joins up), drifting
# louder and softer.
static func _buzz() -> PackedFloat32Array:
	var b := _new(2.0)
	var bees := [[210.0, 0.0], [224.0, 1.3], [236.0, 2.1], [198.0, 0.7], [251.0, 2.9], [217.0, 4.1], [243.0, 5.3]]
	for i in b.size():
		var t := float(i) / RATE
		var v := 0.0
		for k in bees.size():
			var f: float = bees[k][0]
			var ph: float = bees[k][1]
			var saw := 2.0 * fmod(t * f + ph, 1.0) - 1.0
			var amp := 0.55 + 0.45 * sin(TAU * (0.5 + k * 0.5) * t + ph)
			v += saw * amp
		b[i] = v / bees.size()
	return b


# A stand mixer running: a motor's whine with its gear rattle, and the beater slapping round the bowl twice a
# second. Two seconds that loop (whole cycles of everything, so the join is clean).
static func _mixer() -> PackedFloat32Array:
	var b := _new(2.0)
	for i in b.size():
		var t := float(i) / RATE
		var motor := sin(TAU * 180.0 * t) * 0.35 + sin(TAU * 360.0 * t) * 0.18 + (2.0 * fmod(t * 90.0, 1.0) - 1.0) * 0.12
		var gear := sin(TAU * 1200.0 * t) * (0.5 + 0.5 * sin(TAU * 30.0 * t)) * 0.08
		var slap := exp(-fmod(t * 2.0, 1.0) * 14.0) * sin(TAU * 95.0 * t) * 0.35
		b[i] = (motor + gear) * (0.85 + 0.15 * sin(TAU * 4.0 * t)) + slap
	return b


# Cheese across a grater: six quick rasps, each a burst of scratchy noise that rises and falls.
static func _grate(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(1.3)
	var last := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var stroke := fmod(t, 0.2) / 0.2
		var env := sin(PI * stroke) * minf((1.3 - t) / 0.1, 1.0)
		var n := rng.randf_range(-1.0, 1.0)
		var hp := n - last
		last = n
		var teeth := 0.6 + 0.4 * signf(sin(TAU * 420.0 * t))
		b[i] = hp * env * teeth * 0.6
	return b


# A wet splat of frosting: a soft thump and a squelch with a few little bubbles after it.
static func _splat(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.6)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.18)
		var thump := sin(TAU * (120.0 - t * 90.0) * t) * exp(-t * 18.0)
		b[i] = thump * 0.8 + lp * exp(-t * 9.0) * 1.4
	_bubble(b, 0.12, 520.0, 0.25)
	_bubble(b, 0.22, 660.0, 0.18)
	return b


# The Queen's lap of honour: a happy buzz that climbs an arpeggio and lands on a bright chord, a bell on top.
static func _royal() -> PackedFloat32Array:
	var b := _new(3.2)
	var notes := [261.6, 329.6, 392.0, 523.3, 659.3]
	for i in b.size():
		var t := float(i) / RATE
		var k := mini(int(t / 0.32), notes.size() - 1)
		var f: float = notes[k] * (1.0 + 0.012 * sin(TAU * 6.0 * t))
		var saw := 2.0 * fmod(t * f, 1.0) - 1.0
		var env := minf(t / 0.05, 1.0) * (1.0 - smoothstep(2.6, 3.2, t))
		var buzz := saw * 0.22 + sin(TAU * f * 0.5 * t) * 0.15
		var chord := 0.0
		if t > 1.6:
			for c: float in [523.3, 659.3, 784.0]:
				chord += sin(TAU * c * t) * 0.12 * exp(-(t - 1.6) * 1.2)
		b[i] = (buzz * (0.6 + 0.4 * sin(TAU * 18.0 * t))) * env + chord
	_ping(b, 1.6, 1568.0, 0.35, 2.5)
	_ping(b, 1.75, 2093.0, 0.25, 3.0)
	return b


# A packet storm: a cascade of quick digital chirps at random pitches over a rising hiss.
static func _packets(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(2.8)
	var last := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		var hp := n - last
		last = n
		b[i] = hp * 0.08 * smoothstep(0.0, 0.4, t) * (1.0 - smoothstep(2.2, 2.8, t))
	var at := 0.0
	while at < 2.5:
		var hz := rng.randf_range(900.0, 3200.0)
		var i0 := int(at * RATE)
		for j in int(RATE * 0.035):
			if i0 + j >= b.size():
				break
			var tt := float(j) / RATE
			b[i0 + j] += signf(sin(TAU * hz * tt)) * 0.12 * (1.0 - tt / 0.035)
		at += rng.randf_range(0.02, 0.07)
	return b


# A pteranodon's roar, kept quiet. fierce: a rising, rasping shriek with a rattle in it (Jessique). Not: a deep,
# hollow, rolling call that falls away (Father Sky).
static func _roar(rng: RandomNumberGenerator, fierce: bool) -> PackedFloat32Array:
	var len := 1.5 if fierce else 1.9
	var b := _new(len)
	var ph := 0.0
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var f := t / len
		var hz: float
		if fierce:
			hz = 420.0 + 380.0 * sin(PI * minf(f * 1.4, 1.0)) + 40.0 * sin(TAU * 23.0 * t)
		else:
			hz = 150.0 - 50.0 * f + 10.0 * sin(TAU * 5.0 * t)
		ph += TAU * hz / RATE
		var tone := sin(ph) + 0.5 * sin(ph * 2.0 + 0.3) + (0.35 * sin(ph * 3.0) if fierce else 0.2 * sin(ph * 0.5))
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.35 if fierce else 0.08)
		var rasp := lp * (0.9 if fierce else 0.3)
		var flutter := (0.6 + 0.4 * signf(sin(TAU * 32.0 * t))) if fierce else 1.0
		var env := minf(t / 0.08, 1.0) * (1.0 - smoothstep(0.65, 1.0, f))
		b[i] = (tone * 0.5 + rasp) * flutter * env
	return b


static func _wav(buf: PackedFloat32Array, peak_to: float, looped := false) -> AudioStreamWAV:
	var peak := 0.0001
	for v in buf:
		peak = maxf(peak, absf(v))
	var n := buf.size()
	var fade := mini(int(RATE * 0.02), n / 4)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var g := peak_to / peak
		if i > n - fade and not looped:
			g *= float(n - i) / fade
		data.encode_s16(i * 2, int(clampf(buf[i] * g, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	if looped:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


# The Pokey Cactus: a quick "thwip" as the spine leaves, then a springy cartoon "boi-oi-oing" that rises at the
# end, like a smirk.
static func _poke(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.62)
	var ph := 0.0
	var ph2 := 0.0
	for i in b.size():
		var t := float(i) / RATE
		# the thwip: a fast falling chirp
		ph += TAU * (2400.0 - 1900.0 * minf(t / 0.06, 1.0)) / RATE
		var thwip := sin(ph) * exp(-t * 45.0) * minf(t / 0.002, 1.0) * 0.7
		# the boing: a sprung note wobbling fast, the wobble dying away, the pitch sliding up at the end
		var bt := maxf(t - 0.05, 0.0)
		var hz := 260.0 + 90.0 * smoothstep(0.25, 0.55, bt) + 70.0 * sin(TAU * 17.0 * bt) * exp(-bt * 4.0)
		ph2 += TAU * hz / RATE
		var boing := (sin(ph2) + 0.3 * sin(ph2 * 2.0) + 0.12 * sin(ph2 * 3.0)) * minf(bt / 0.01, 1.0) * exp(-bt * 5.5) * (1.0 if t > 0.05 else 0.0)
		b[i] = thwip + boing * 0.55
	_tick(b, 0.0, 3200.0, 0.8, 120.0, rng)
	return b


# The potted gnasher opening up (Sara, Dec 8: "scary noises"; Dec 13: "scarier/growlier... like a slobbery mouth
# chomping down when it closes"). A deep, gargling monster growl: a low voice (55-75 Hz, with a sub-octave under it
# for size) buzzed by vocal fry, pushed through two throat resonances and squashed hard (tanh) so it rasps, over a
# wet, strangled hiss through the teeth; spit crackling and slobbery bubbles on top. hiss: how much of the hiss
# (the short growl as it opens again has less, and is all throat).
static func _gnash_hiss(rng: RandomNumberGenerator, seconds: float, hiss: float) -> PackedFloat32Array:
	var b := _new(seconds)
	var last := 0.0
	var h1 := 0.0
	var h2 := 0.0
	var wh := TAU * 2600.0 / RATE
	var rh := 0.8
	var ph := 0.0
	var sub := 0.0
	var a1 := 0.0
	var a2 := 0.0
	var c1 := 0.0
	var c2 := 0.0
	var jit := 0.0
	var wet := 0.0
	var wet2 := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var f := t / seconds
		# the hiss: breath forced through teeth and spit, sharp but not shrill
		var n := rng.randf_range(-1.0, 1.0)
		var hp := n - last
		last = n
		var y := hp + 2.0 * rh * cos(wh) * h1 - rh * rh * h2
		h2 = h1
		h1 = y
		var hiss_env := minf(t / 0.06, 1.0) * (1.0 - smoothstep(0.6, 1.0, f))
		# the voice: low, unsteady, swelling as the jaws open, with a sub-octave growl under it
		jit = lerpf(jit, rng.randf_range(-1.0, 1.0), 0.002)
		var hz := 58.0 + 16.0 * sin(PI * minf(f * 1.3, 1.0)) + 9.0 * jit + 3.0 * sin(TAU * 5.5 * t)
		ph += TAU * hz / RATE
		sub += TAU * hz * 0.5 / RATE
		var saw := 2.0 * fmod(ph / TAU, 1.0) - 1.0
		var pulse := saw + 0.7 * sin(sub) + 0.35 * (2.0 * fmod(sub / TAU, 1.0) - 1.0)
		# vocal fry: the throat rattling, ~24-30 times a second, uneven
		var fry := 0.45 + 0.55 * pow(absf(sin(TAU * (26.0 + 4.0 * jit) * t + 1.7 * sin(TAU * 3.0 * t))), 0.6)
		var src := pulse * fry + rng.randf_range(-1.0, 1.0) * 0.35   # (a breathy, ragged edge)
		# two throat resonances (a gargled "grrraw"): F1 low and dark, F2 opening up as the mouth does
		var w1 := TAU * (320.0 + 120.0 * f) / RATE
		var w2 := TAU * (780.0 + 260.0 * sin(PI * minf(f * 1.2, 1.0))) / RATE
		var y1 := src * 0.12 + 2.0 * 0.975 * cos(w1) * a1 - 0.975 * 0.975 * a2
		a2 = a1
		a1 = y1
		var y2 := src * 0.07 + 2.0 * 0.96 * cos(w2) * c1 - 0.96 * 0.96 * c2
		c2 = c1
		c1 = y2
		var voice := tanh((y1 + y2 * 0.8 + pulse * 0.25) * 2.2)
		var growl_env := smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.62, 1.0, f))
		# wet: lumpy low noise (gargled spit) and a crackle of saliva strings breaking
		wet = lerpf(wet, rng.randf_range(-1.0, 1.0), 0.04)
		wet2 = lerpf(wet2, rng.randf_range(-1.0, 1.0), 0.3)
		var crackle := wet2 * (2.5 if rng.randf() < 0.012 else 0.0)
		b[i] = y * 0.07 * hiss * hiss_env + voice * 0.75 * growl_env + (wet * 0.45 * (0.5 + 0.5 * sin(TAU * 7.0 * t)) + crackle * 0.35) * hiss_env
	for k in (6 if hiss > 0.5 else 3):   # slobbery bubbles popping in its throat and on its lips
		_bubble(b, seconds * (0.1 + 0.14 * k) + rng.randf() * 0.04, rng.randf_range(140.0, 260.0), 0.32)
	return b


# ...and CHOMP: a slobbery mouth slamming shut on something. A wet squelch (noise through a band sweeping down: lips
# and tongue slapping together), a meaty thud under it, the teeth crunching home (duller than wood: bone through
# meat), then a slurp of spit and drips, and the growl rumbling on for a moment.
static func _gnash_snap(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.7)
	var y1 := 0.0
	var y2 := 0.0
	var lp := 0.0
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		# the squelch: a resonance sweeping 1700 -> 260 Hz over the first ~90 ms
		var w := TAU * lerpf(1700.0, 260.0, minf(t / 0.09, 1.0)) / RATE
		var r := 0.94
		var y := n + 2.0 * r * cos(w) * y1 - r * r * y2
		y2 = y1
		y1 = y
		var squelch := y * 0.11 * minf(t / 0.004, 1.0) * exp(-t * 26.0)
		# the meaty thud of the jaws meeting
		var thud := sin(TAU * (88.0 - 70.0 * minf(t, 0.3)) * t) * 0.9 * exp(-t * 16.0)
		lp = lerpf(lp, n, 0.12)
		var slap := lp * 1.2 * exp(-t * 40.0)
		# the growl carrying on underneath, fading
		ph += TAU * (52.0 + 6.0 * sin(TAU * 4.0 * t)) / RATE
		var rumble := tanh((2.0 * fmod(ph / TAU, 1.0) - 1.0) * 1.5) * 0.22 * smoothstep(0.05, 0.12, t) * exp(-t * 4.0) * (0.5 + 0.5 * absf(sin(TAU * 27.0 * t)))
		b[i] = squelch + thud + slap + rumble
	for k in 5:   # the teeth grinding home: short, dull cracks
		_tick(b, 0.01 + k * 0.014 + rng.randf() * 0.006, rng.randf_range(700.0, 1600.0), 0.75 - k * 0.1, 90.0, rng)
	for k in 5:   # spit: a slurp and drips
		_bubble(b, 0.09 + k * 0.08 + rng.randf() * 0.03, rng.randf_range(220.0, 420.0), 0.28 - k * 0.03)
	return b


# The rack of test tubes running through a rainbow (Ted, Dec 9): a run of glassy chimes up a pentatonic scale, one a
# tube and a little higher each time round, with bubbles fizzing under it, then two notes falling back.
static func _rainbow(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(2.9)
	var scale := [1.0, 1.125, 1.25, 1.5, 1.667]
	var t := 0.02
	for k in 12:
		var hz: float = 660.0 * float(scale[k % 5]) * pow(2.0, floorf(k / 5.0))
		_ping(b, t, hz, 0.22 - k * 0.008, 6.0)
		_ping(b, t + 0.004, hz * 2.0, 0.05, 9.0)
		t += 0.13 - k * 0.003
	_ping(b, t + 0.15, 1320.0 * 1.25, 0.16, 3.5)
	_ping(b, t + 0.42, 1320.0, 0.14, 2.5)
	for k in 22:
		_bubble(b, rng.randf_range(0.05, 2.3), rng.randf_range(500.0, 1300.0), rng.randf_range(0.04, 0.1))
	return b


# The jar of eyes waking (Ted, Dec 9): a slow wet squelch, eyes rolling in their brew, a few gloopy bubbles rising.
static func _eyes_wake(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(1.4)
	var lp := 0.0
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.05)
		ph += TAU * (70.0 + 45.0 * sin(t * 9.0) + 25.0 * sin(t * 23.0)) / RATE
		var env := minf(t / 0.08, 1.0) * exp(-t * 2.2)
		b[i] = (lp * 1.4 * (0.5 + 0.5 * sin(t * 19.0)) + sin(ph) * 0.3) * env
	for k in 9:
		_bubble(b, 0.05 + k * 0.13 + rng.randf_range(0.0, 0.06), rng.randf_range(160.0, 320.0), 0.3 - k * 0.02)
	return b


# ...and every eye turning out the front at once: a wet snap and a low, uneasy hum that swells and fades.
static func _eyes_stare(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(1.1)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.2)
		var snap := lp * exp(-t * 40.0) * 1.3
		var swell := sin(minf(t / 1.1, 1.0) * PI)
		var hum := (sin(TAU * 98.0 * t) + 0.7 * sin(TAU * 104.0 * t) + 0.35 * sin(TAU * 147.0 * t + sin(t * 30.0))) * 0.22 * swell
		b[i] = snap + hum
	_bubble(b, 0.03, 240.0, 0.4)
	return b


# Sarge the penguin (Ted, Dec 10: "squeak or something"): a little rubbery chirp, like a squeezed bath toy crossed
# with a baby bird. A reedy tone (a few harmonics, the second strong: nasal) leaps up, wobbles and droops off, with a
# hint of breath. hi: the second, higher, shorter squeak.
static func _sarge_squeak(rng: RandomNumberGenerator, hi: bool) -> PackedFloat32Array:
	var dur := 0.22 if hi else 0.3
	var b := _new(dur + 0.04)
	var base := 1480.0 if hi else 1150.0
	var ph := 0.0
	var air := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var f := clampf(t / dur, 0.0, 1.0)
		var hz := base * (0.78 + 0.55 * smoothstep(0.0, 0.22, f) - 0.28 * smoothstep(0.35, 1.0, f))
		hz *= 1.0 + 0.025 * sin(TAU * 31.0 * t)   # (the rubber wobble)
		ph += TAU * hz / RATE
		var tone := sin(ph) + 0.62 * sin(ph * 2.0) + 0.3 * sin(ph * 3.0) + 0.12 * sin(ph * 4.0)
		air = lerpf(air, rng.randf_range(-1.0, 1.0), 0.35)
		var env := smoothstep(0.0, 0.025, t) * (1.0 - smoothstep(0.62, 1.0, f))
		var trem := 0.85 + 0.15 * sin(TAU * 31.0 * t + 1.0)
		b[i] = (tone * 0.5 * trem + air * 0.06) * env
	return b


# ...and his flippers patting his sides: soft, low, feathery pats, about five a second, fading out.
static func _sarge_flap(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.95)
	var lp := 0.0
	var lp2 := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.22)
		lp2 = lerpf(lp2, lp, 0.3)
		var k := fmod(t, 1.0 / 5.2) * 5.2   # (where in a flap: each pat as the flipper comes back in)
		var pat := exp(-k * 9.0) * smoothstep(0.0, 0.02, k / 5.2)
		var fade := 1.0 - smoothstep(0.5, 0.95, t)
		b[i] = (lp - lp2 * 0.5) * pat * fade
	return b


# "HP" the printer (Ted, Dec 11): a desk laser printer's job. A clunk as it wakes and the pickup roller grabs a
# page, the motor's whirr with a little gear whine and the paper path's soft ticking while the page goes through,
# a papery slide and a soft chunk as it lands in the tray, then the motor winding down. ~2.3 s (printer_prop.gd's
# PRINT_TIME: the page lands at FEED_TO, 1.85 s).
static func _print_run(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(2.4)
	var ph := 0.0
	var lp := 0.0
	var lp2 := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var run := smoothstep(0.08, 0.4, t) * (1.0 - smoothstep(1.9, 2.3, t))
		var hz := 96.0 * (0.7 + 0.3 * run)
		ph += TAU * hz / RATE
		var motor := (sin(ph) * 0.5 + 0.3 * sin(ph * 2.0) + 0.18 * sin(ph * 3.0 + 0.4) + 0.06 * sin(ph * 9.4)) * run
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.5)
		lp2 = lerpf(lp2, lp, 0.25)
		var hiss := (lp - lp2) * run * 0.35   # (the fan)
		var feed := smoothstep(0.5, 0.6, t) * (1.0 - smoothstep(1.75, 1.85, t))
		var k := fmod(t, 1.0 / 9.0) * 9.0   # (the paper path's ticking, nine a second while the page goes through)
		var tick := exp(-k * 30.0) * feed * lp * 0.6
		var slide := lp * 0.25 * smoothstep(1.45, 1.75, t) * (1.0 - smoothstep(1.78, 1.86, t))   # (paper on the tray)
		b[i] = (motor * 0.32 + hiss + tick + slide) * 0.8
	_tick(b, 0.04, 220.0, 2.2, 60.0, rng)    # (waking: a clunk)
	_tick(b, 0.48, 340.0, 3.0, 45.0, rng)    # (the pickup roller grabs the page)
	_tick(b, 1.85, 180.0, 2.6, 50.0, rng)    # (the page lands)
	return b


# ---------------------------------------------------------------- Dec 13 (Sara's list)

# The disco ball switched on: a soft shimmer of high chimes rising over a gentle swell (no beat, nothing sharp).
static func _disco_on() -> PackedFloat32Array:
	var b := _new(1.6)
	var notes := [1046.5, 1318.5, 1568.0, 2093.0, 2637.0]
	for k in notes.size():
		_ping(b, 0.05 + 0.16 * k, notes[k], 0.16, 3.2)
	for i in b.size():
		var t := float(i) / RATE
		b[i] += (sin(TAU * 523.25 * t) + 0.5 * sin(TAU * 784.0 * t)) * 0.05 * sin(PI * minf(t / 1.6, 1.0)) * (0.8 + 0.2 * sin(TAU * 5.0 * t))
	return b


# One cycle of a sung "ah" at f0 (n samples): harmonics weighted by the vowel's three formants.
static func _ah_cycle(f0: float, n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	var amps := []
	var k := 1
	while k * f0 < 4200.0 and k < 40:
		var f := k * f0
		var a := exp(-pow((f - 750.0) / 260.0, 2.0)) + 0.6 * exp(-pow((f - 1150.0) / 220.0, 2.0)) + 0.18 * exp(-pow((f - 2700.0) / 400.0, 2.0)) + 0.05
		amps.append(a / pow(k, 0.5))
		k += 1
	for i in n:
		var ph := TAU * i / n
		var v := 0.0
		for h in amps.size():
			v += float(amps[h]) * sin(ph * (h + 1))
		out[i] = v
	return out


# The snow angel's carol: a short choir phrase of our own, four voices on "ah" (soprano, alto, tenor, bass), each a
# little out of step with a twin for the choir's width, a slow vibrato, and a soft hall around it. ~4.4 s.
static func _carol(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(4.6)
	# [midi note, beats] per voice; a beat is 0.5 s
	var voices := [
		[[72, 1], [74, 1], [76, 1.5], [74, 0.5], [72, 1], [71, 1], [72, 2.4]],
		[[67, 1], [69, 1], [67, 1.5], [67, 0.5], [65, 1], [67, 1], [64, 2.4]],
		[[64, 1], [65, 1], [64, 1.5], [62, 0.5], [60, 1], [62, 1], [60, 2.4]],
		[[48, 1], [53, 1], [48, 1.5], [55, 0.5], [57, 1], [55, 1], [48, 2.4]],
	]
	var gain := [0.9, 0.7, 0.65, 0.75]
	var table_n := 512
	for vi in voices.size():
		var t0 := 0.0
		for nt: Array in voices[vi]:
			var f0 := 440.0 * pow(2.0, (float(nt[0]) - 69.0) / 12.0)
			var dur := float(nt[1]) * 0.5
			var tab := _ah_cycle(f0, table_n)
			var i0 := int(t0 * RATE)
			var n := int((dur + 0.08) * RATE)
			for twin in 2:
				var det := 1.0 + (0.0035 if twin == 1 else -0.0025)
				var ph := rng.randf()
				var vib_ph := rng.randf() * TAU
				for j in n:
					if i0 + j >= b.size():
						break
					var t := float(j) / RATE
					var vib := 1.0 + 0.004 * sin(TAU * 5.2 * t + vib_ph) * smoothstep(0.1, 0.4, t)
					ph = fmod(ph + f0 * det * vib / RATE, 1.0)
					var x := ph * table_n
					var xi := int(x)
					var s := lerpf(tab[xi % table_n], tab[(xi + 1) % table_n], x - xi)
					var env := smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(dur - 0.02, dur + 0.08, t))
					b[i0 + j] += s * env * float(gain[vi]) * 0.12
			t0 += dur
	# a soft hall: three feedback echoes mixed back in
	var wet := b.duplicate()
	for d: float in [0.031, 0.047, 0.067]:
		var dn := int(d * RATE)
		var buf := PackedFloat32Array()
		buf.resize(b.size())
		for i in b.size():
			var fb := buf[i - dn] if i >= dn else 0.0
			buf[i] = b[i] + fb * 0.62
			wet[i] += buf[i] * 0.18
	var tail := int(0.25 * RATE)
	for i in tail:
		wet[wet.size() - tail + i] *= 1.0 - float(i) / tail
	return wet


# The snow demon's cackle: a wicked little "heh-heh-heh-HEH", a voiced, nasal laugh stepping up, each burst breathy.
static func _cackle(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(1.1)
	var ph := 0.0
	var a1 := 0.0
	var a2 := 0.0
	for k in 4:
		var at := 0.05 + k * 0.2
		var hz := 190.0 + 22.0 * k
		var len := 0.13 if k < 3 else 0.3
		for j in int(len * RATE):
			var i := int(at * RATE) + j
			if i >= b.size():
				break
			var t := float(j) / RATE
			ph += TAU * (hz - 40.0 * t / len + 8.0 * sin(TAU * 30.0 * t)) / RATE
			var src := (2.0 * fmod(ph / TAU, 1.0) - 1.0) + rng.randf_range(-0.5, 0.5) * 0.6
			var w := TAU * 900.0 / RATE   # (a nasal "eh" resonance)
			var y := src * 0.15 + 2.0 * 0.96 * cos(w) * a1 - 0.96 * 0.96 * a2
			a2 = a1
			a1 = y
			b[i] += tanh(y * 1.5) * sin(PI * minf(t / len, 1.0)) * (0.8 + 0.2 * k / 3.0)
	return b


# A snowball bursting where it lands: a soft, crunchy "pfff-thud", packed snow breaking up.
static func _snow_splat(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.45)
	var lp := 0.0
	var hp_last := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.35)
		var crunch := (n - hp_last) * (1.0 if rng.randf() < 0.25 else 0.3)
		hp_last = n
		b[i] = sin(TAU * (95.0 - 60.0 * t) * t) * 0.6 * exp(-t * 22.0) + lp * 0.9 * exp(-t * 14.0) + crunch * 0.25 * exp(-t * 9.0)
	return b


# ---------------------------------------------------------------- Dec 16

# The fire extinguisher (fire_extinguisher.gd, timed to its E action): the pin's click and scrape, the lever's clack,
# then a pressurised "PSSHHH" of foam (bright hiss over a wet rush, little bubbles popping, easing off as the pressure
# drops and swaying with the sweep), a few sputters as the lever lets go, the clack back and the pin home. `from`:
# start that far in (a press while it's still spraying carries straight on from the foam).
static func _foam_spray(rng: RandomNumberGenerator, from: float) -> PackedFloat32Array:
	var b := _new(2.7)
	_tick(b, 0.02, 3100.0, 1.4, 70.0, rng)   # (the pin pulled)
	_ping(b, 0.02, 2650.0, 0.05, 30.0)
	_tick(b, 0.27, 900.0, 2.2, 55.0, rng)    # (the lever goes down)
	var lp := 0.0
	var lp2 := 0.0
	var wet := 0.0
	var wet2 := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.55)
		lp2 = lerpf(lp2, lp, 0.18)
		var hiss := lp - lp2   # (a bright band: the jet)
		wet = lerpf(wet, n, 0.07)
		wet2 = lerpf(wet2, wet, 0.3)   # (a low, wet rush: the foam)
		var on := smoothstep(0.295, 0.315, t) * (1.0 - smoothstep(2.03, 2.12, t))
		var burst := 1.0 + 0.5 * exp(-maxf(t - 0.3, 0.0) * 9.0)   # (the first rush of pressure)
		var press := 1.0 - 0.25 * clampf((t - 0.3) / 1.75, 0.0, 1.0)   # (easing off as the tank empties)
		var sweep := 1.0 + 0.08 * sin(t * 3.4 + 0.4)
		var scrape := (lp - lp2) * 0.35 * smoothstep(0.03, 0.05, t) * (1.0 - smoothstep(0.12, 0.16, t))   # (the pin sliding out)
		b[i] += (hiss * 1.2 + wet2 * 1.6) * on * burst * press * sweep * 0.55 + scrape
		# sputters as it stops: three short, weaker bursts
		for s: Array in [[2.13, 0.55], [2.21, 0.35], [2.27, 0.2]]:
			var d := t - float(s[0])
			if d > 0.0 and d < 0.06:
				b[i] += (hiss * 1.2 + wet2 * 1.4) * float(s[1]) * 0.55 * sin(d / 0.06 * PI)
	for j in 70:   # (bubbles popping in the foam)
		var at := rng.randf_range(0.35, 2.05)
		_bubble(b, at, rng.randf_range(700.0, 1900.0), rng.randf_range(0.015, 0.045))
	_tick(b, 2.31, 820.0, 1.6, 60.0, rng)   # (the lever springs back)
	_tick(b, 2.5, 2900.0, 1.1, 75.0, rng)   # (the pin home)
	if from <= 0.0:
		return b
	return b.slice(int(from * RATE))


# The demon in the outhouse, caught: a small gravelly "hm?" through closed lips, rising at the end like a question.
static func _hm(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.62)
	var ph := 0.0
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var f0 := 128.0 + 30.0 * smoothstep(0.22, 0.5, t) + 3.0 * sin(TAU * 5.5 * t)
		ph += TAU * f0 / RATE
		var hum := 0.0
		for h in range(1, 11):
			hum += sin(ph * h) * exp(-0.5 * h) * (1.4 if h == 2 else 1.0)
		hum += 0.35 * sin(ph * 0.5)   # (a growl under it: he is a demon)
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.08
		var env := smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.42, 0.6, t))
		b[i] = (hum * 0.32 + lp * 0.25) * env
	return b


# ---------------------------------------------------------------- the sports props (Dec 21: sports_props.gd)

# A pumped-up ball off a hard floor: a slap, a hollow low "pung" dropping a little in pitch, the skin ringing faintly.
static func _ball_bounce(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.4)
	var lp := 0.0
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.25)
		ph += TAU * (205.0 - 70.0 * minf(t / 0.12, 1.0)) / RATE
		b[i] = (n - lp) * 0.35 * exp(-t * 380.0) + lp * 0.5 * exp(-t * 120.0) + sin(ph) * 0.95 * exp(-t * 26.0) \
				+ sin(ph * 4.3) * 0.12 * exp(-t * 45.0)
	return b


# A toy's little engine: a quick soft put-put-put that starts, runs and dies away.
static func _putter(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(1.95)
	var lp := 0.0
	var ph := 0.0
	var beat := 0.0
	for i in b.size():
		var t := float(i) / RATE
		beat += (15.0 + 5.0 * smoothstep(0.0, 0.35, t) + 0.8 * sin(t * 9.0)) / RATE
		var u := fposmod(beat, 1.0)
		ph += TAU * (128.0 + 40.0 * (1.0 - u)) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.12)
		var put := exp(-u * 5.5) * minf(u / 0.03, 1.0)
		b[i] = (sin(ph) * 0.55 + sin(ph * 2.0) * 0.2 + lp * 0.7) * put * smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(1.65, 1.95, t))
	return b


# A toy's motor straining: a thin whine that climbs (way 1), sinks (-1) or holds (0), with a little hiss of oil in it.
static func _hydro(rng: RandomNumberGenerator, way: float) -> PackedFloat32Array:
	var b := _new(1.05 if way != 0.0 else 0.7)
	var T := float(b.size()) / RATE
	var ph := 0.0
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		ph += TAU * (330.0 + 130.0 * way * (t / T - 0.5) + 6.0 * sin(t * 60.0)) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.4)
		var env := smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(T - 0.12, T, t))
		b[i] = (sin(ph) * 0.3 + sin(ph * 2.0) * 0.16 + sin(ph * 3.01) * 0.1 + (n - lp) * 0.1 + lp * 0.08) * env
	return b


# Sand running off plastic (a soft hiss, grains ticking in it), or a scoop pushed through it (shorter, rougher).
static func _sand_slide(rng: RandomNumberGenerator, scoop: bool) -> PackedFloat32Array:
	var b := _new(0.6 if scoop else 1.25)
	var T := float(b.size()) / RATE
	var lp := 0.0
	var low := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.55)
		low = lerpf(low, lp, 0.1)
		var env := smoothstep(0.0, 0.12 if scoop else 0.3, t) * (1.0 - smoothstep(T * 0.6, T, t))
		var grit := 1.0 + (1.1 if scoop else 0.5) * sin(t * 53.0) * sin(t * 31.0 + 1.0)
		b[i] = (lp - low) * 0.42 * env * grit + (n * 0.55 * env if rng.randf() < 0.006 else 0.0)
	return b


# Hollow plastic set down on something hard.
static func _clack(rng: RandomNumberGenerator, gap := 0.055) -> PackedFloat32Array:
	var b := _new(0.3)
	_tick(b, 0.0, 720.0, 5.0, 45.0, rng)
	_tick(b, 0.0, 1650.0, 2.2, 70.0, rng)
	_tick(b, gap, 880.0, 2.0, 60.0, rng)
	return b


# Small wings against wood: a quick dry flutter, soon still.
static func _wings(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.4)
	var lp := 0.0
	var low := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.3)
		low = lerpf(low, lp, 0.05)
		var beat := pow(maxf(sin(TAU * (24.0 - 14.0 * t) * t), 0.0), 2.0)
		b[i] = (lp - low) * beat * exp(-t * 6.0) * minf(t / 0.01, 1.0)
	return b


# Heavy cloth: folding up, a long soft rustle; pulled tight (`snap`), a deep puff of air with a slap in it.
static func _cloth_sound(rng: RandomNumberGenerator, snap: bool) -> PackedFloat32Array:
	var b := _new(0.45 if snap else 0.8)
	var lp := 0.0
	var low := 0.0
	var sub := 0.0
	var stir := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.35)
		low = lerpf(low, lp, 0.06)
		sub = lerpf(sub, low, 0.05)
		if i % 700 == 0:
			stir = rng.randf()
		if snap:
			b[i] = (sub * 9.0 * exp(-t * 11.0) + (lp - low) * 0.8 * exp(-t * 38.0)) * minf(t / 0.004, 1.0)
		else:
			b[i] = (lp - low) * 0.5 * (0.35 + 0.65 * stir) * sin(PI * clampf(t / 0.8, 0.0, 1.0))
	return b


# A dry steel hinge: a run of little catches, closer together as it goes.
static func _hinge(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.62)
	var t := 0.02
	while t < 0.52:
		_tick(b, t, 1150.0 + 500.0 * t + rng.randf_range(-60.0, 60.0), 0.55 * sin(PI * t / 0.56), 160.0, rng)
		t += lerpf(0.03, 0.013, t / 0.52) * rng.randf_range(0.8, 1.2)
	return b


# Thin steel tubes knocking together, twice, and ringing a moment.
static func _clank(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.42)
	for hit: Array in [[0.0, 1.0], [0.05, 0.45]]:
		_tick(b, hit[0], 640.0, 3.6 * hit[1], 34.0, rng)
		_tick(b, hit[0], 1730.0, 2.4 * hit[1], 24.0, rng)
		_tick(b, hit[0], 2910.0, 1.3 * hit[1], 30.0, rng)
	return b


# A small bird's notes: [when, from Hz, to Hz, how long], each a bent whistle with a quick trill on it.
static func _chirps(notes: Array) -> PackedFloat32Array:
	var last: Array = notes[notes.size() - 1]
	var b := _new(float(last[0]) + float(last[3]) + 0.06)
	for n: Array in notes:
		var i0 := int(float(n[0]) * RATE)
		var d: float = n[3]
		var ph := 0.0
		for j in int(d * RATE):
			if i0 + j >= b.size():
				break
			var t := float(j) / RATE
			var u := t / d
			ph += TAU * (lerpf(n[1], n[2], sin(u * PI * 0.62)) + 140.0 * sin(TAU * 42.0 * t)) / RATE
			b[i0 + j] += (sin(ph) + 0.12 * sin(ph * 2.0)) * 0.5 * pow(sin(PI * u), 0.7)
	return b


# A volleyball off a pair of forearms, or a soft floor: a dull leathery pat, light and hollow, quickly gone.
static func _ball_pat(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := _new(0.24)
	var lp := 0.0
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.16)
		ph += TAU * (300.0 - 90.0 * minf(t / 0.07, 1.0)) / RATE
		b[i] = (lp * 0.9 * exp(-t * 110.0) + sin(ph) * 0.6 * exp(-t * 38.0) + sin(ph * 2.4) * 0.14 * exp(-t * 70.0)) * minf(t / 0.0015, 1.0)
	return b


# Something round and hollow, knocked once: the air in it at `hz`, dying away at `decay`, and the knock itself.
static func _hollow(rng: RandomNumberGenerator, hz: float, decay: float) -> PackedFloat32Array:
	var b := _new(0.42 if hz < 300.0 else 0.2)
	var lp := 0.0
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), clampf(hz / 2400.0, 0.05, 0.6))
		ph += TAU * hz * (1.0 + 0.22 * exp(-t * decay * 2.2)) / RATE
		b[i] = (sin(ph) * 0.8 * exp(-t * decay) + sin(ph * 2.71) * 0.22 * exp(-t * decay * 2.0) + lp * 0.7 * exp(-t * 160.0)) * minf(t / 0.001, 1.0)
	return b
