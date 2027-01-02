# The thrown blessings' sounds, one set per kind (blessings.gd KINDS, plus "book" for Holy Scripture and
# "vacuum" for the Vacuum Orb, whose throw nothing plays). Synthesized here, but for the book's two, the harp's and
# the orb landing, which are files (sfx.gd); each made once and cached. Each sound uses its own RandomNumberGenerator with a fixed seed, never the global randf().
#   throw(kind):  a short whoosh with character as it leaves the angel's hand (~0.25-0.45 s).
#   impact(kind): where it lands on something that isn't a demon (~0.2-0.55 s).
# Players throw constantly, so everything is short, soft-edged and mostly below ~3 kHz (the SFX bus
# low-passes at 3.2 kHz anyway); the character comes from shape, pitch movement and texture, not loudness.
# Each sound is built from a few small layers (decaying partials, band-passed noise, bubbles, a sung
# chord through vowel formants), then peak-normalized so the kinds sit at the same level.
extends RefCounted

const Sfx = preload("res://scripts/sfx.gd")
const RATE := Sfx.RATE

# Loudness targets: the loudest 50 ms of each sound (RMS) is set to these. Throws play another -4 dB down in main.gd, so they sit a little under it.
const THROW_LOUD := 0.04
const IMPACT_LOUD := 0.042
const MAX_PEAK := 0.25

static var _cache := {}


# Thrown (plays from the thrower: main.gd, on the player's "threw" signal).
static func throw(kind: String) -> AudioStream:
	var key := "throw_" + kind
	if not _cache.has(key):
		_cache[key] = _make_throw(kind)
	return _cache[key]


# It hit something that isn't a demon (a wall, the ground, a prop): plays where it landed (projectile.gd).
static func impact(kind: String) -> AudioStream:
	var key := "impact_" + kind
	if not _cache.has(key):
		_cache[key] = _make_impact(kind)
	return _cache[key]


static func _make_throw(kind: String) -> AudioStream:
	match kind:
		"holy_light":
			return _light_throw()
		"blessed_water":
			return _water_throw()
		"halo_ring":
			return _halo_throw()
		"feather":
			return _feather_throw()
		"choir":
			return _choir_throw()
		"book":
			return Sfx.file("throw_book")
		"vacuum":
			return _vacuum_throw()
		"sara_pixie":
			return _pixie_throw()
		"stained_glass":
			return _glass_throw()
		"storm_bolt":
			return _storm_throw()
		"holy_fire":
			return _fire_throw()
		"prismatic":
			return _prism_throw()
		"unicorn_horn":
			return _horn_throw()
		"lantern":
			return _lantern_throw()
		"warden_orb":
			return _warden_throw()
		"potion":
			return _potion_throw()
		"acorn":
			return _acorn_throw()
		"herald_dagger":
			return _herald_throw()
		"rainbow_bubble":
			return _bubble_throw()
		"rolling_pin":
			return _pin_throw()
		"harp_note":
			return _harp("throw")
		"moon_crescent":
			return _moon_throw()
		"coffee_cup":
			return _coffee_throw()
		"chrome_wheel":
			return _wheel_throw()
		"mirror_ball":
			return _disco_throw()
		"snowball":
			return _snow_throw()
		"circuit_block":
			return _circuit_throw()
		"synth_wave":
			return _synth_throw()
		"arc_spark":
			return _arc_throw()
		"singing_bolt":
			return _sing_throw()
	return _light_throw()


static func _make_impact(kind: String) -> AudioStream:
	match kind:
		"holy_light":
			return _light_impact()
		"blessed_water":
			return _water_impact()
		"halo_ring":
			return _halo_impact()
		"feather":
			return _feather_impact()
		"choir":
			return _choir_impact()
		"book":
			return Sfx.file("impact_book")
		"vacuum":
			return Sfx.file("impact_vacuum")
		"sara_pixie":
			return _pixie_impact()
		"stained_glass":
			return _glass_impact()
		"storm_bolt":
			return _storm_impact()
		"holy_fire":
			return _fire_impact()
		"prismatic":
			return _prism_impact()
		"unicorn_horn":
			return _horn_impact()
		"lantern":
			return _lantern_impact()
		"warden_orb":
			return _warden_impact()
		"potion":
			return _potion_impact()
		"acorn":
			return _acorn_impact()
		"herald_dagger":
			return _herald_impact()
		"rainbow_bubble":
			return _bubble_impact()
		"rolling_pin":
			return _pin_impact()
		"harp_note":
			return _harp("impact")
		"moon_crescent":
			return _moon_impact()
		"coffee_cup":
			return _coffee_impact()
		"chrome_wheel":
			return _wheel_impact()
		"mirror_ball":
			return _disco_impact()
		"snowball":
			return _snow_impact()
		"circuit_block":
			return _circuit_impact()
		"synth_wave":
			return _synth_impact()
		"arc_spark":
			return _arc_impact()
		"singing_bolt":
			return _sing_impact()
	return _light_impact()


# ---------- building blocks ----------

static func _buf(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(RATE * seconds))
	return b


# Chamberlin state-variable filter coefficient (kept well below its stability limit).
static func _svf_f(hz: float) -> float:
	return 2.0 * sin(PI * clampf(hz, 20.0, 3600.0) / RATE)


# A decaying sine added at `start` s. glide: the pitch starts at hz and slides towards hz * glide at
# `glide_rate` (1/s). trem_hz/trem_depth: a loudness wobble whose speed doubles over the note (a coin
# or ring settling). Stops once it has died away.
static func _partial(buf: PackedFloat32Array, start: float, hz: float, amp: float, decay: float,
		attack := 0.002, glide := 1.0, glide_rate := 0.0, trem_hz := 0.0, trem_depth := 0.0,
		phase := 0.0) -> void:
	var n := buf.size()
	var i0 := int(start * RATE)
	var len_n := mini(n - i0, int(RATE * 7.0 / maxf(decay, 1.0)) + int(attack * RATE))
	var ph := phase
	var tph := 0.0
	for j in len_n:
		var t := float(j) / RATE
		var f := hz * lerpf(glide, 1.0, exp(-t * glide_rate))
		ph += TAU * f / RATE
		var env := sin(minf(t / attack, 1.0) * PI * 0.5) * exp(-t * decay)
		if trem_depth > 0.0:
			tph += TAU * trem_hz * (1.0 + float(j) / len_n) / RATE
			env *= 1.0 - trem_depth * (0.5 - 0.5 * cos(tph))   # starts at full loudness
		buf[i0 + j] += sin(ph) * amp * env


# Band-passed (mode 0) or low-passed (mode 1) noise from `start` for `dur` s. The centre sweeps from f0 to
# f1 (exponentially); the loudness eases in over `attack` s and fades out as (1 - u)^power. flutter_hz /
# flutter_depth chop it into soft pulses (wing beats, a spinning ring). The output is roughly
# level-matched across centre frequencies, so `amp` means about the same thing for every band.
static func _noise(buf: PackedFloat32Array, rng: RandomNumberGenerator, start: float, dur: float,
		f0: float, f1: float, q: float, amp: float, attack: float, power: float, mode := 0,
		flutter_hz := 0.0, flutter_depth := 0.0, flutter_hz_end := -1.0) -> void:
	var n := buf.size()
	var i0 := int(start * RATE)
	var len_n := mini(n - i0, int(dur * RATE))
	var lo := 0.0
	var band := 0.0
	var fph := 0.0
	var fl_end := flutter_hz if flutter_hz_end < 0.0 else flutter_hz_end
	for j in len_n:
		var t := float(j) / RATE
		var u := float(j) / len_n
		var fc := f0 * pow(f1 / f0, u)
		var f := _svf_f(fc)
		var hi := rng.randf_range(-1.0, 1.0) - lo - q * band
		band += f * hi
		lo += f * band
		var out: float
		if mode == 0:
			out = band * q * sqrt(RATE * 0.5 / maxf(fc * q, 60.0))
		else:
			out = lo * sqrt(RATE * 0.5 / fc)
		var env := sin(minf(t / attack, 1.0) * PI * 0.5) * pow(1.0 - u, power)
		if flutter_depth > 0.0:
			fph += TAU * lerpf(flutter_hz, fl_end, u) / RATE
			var p := 0.5 + 0.5 * sin(fph)
			env *= 1.0 - flutter_depth + flutter_depth * p * p
		buf[i0 + j] += out * amp * 0.35 * env


# A water bubble "bloop": a sine whose pitch rises quickly as it dies (that rise is what reads as liquid).
static func _bubble(buf: PackedFloat32Array, start: float, hz: float, amp: float, dur: float, rise := 1.6) -> void:
	var n := buf.size()
	var i0 := int(start * RATE)
	var len_n := mini(n - i0, int(dur * RATE))
	var ph := 0.0
	for j in len_n:
		var t := float(j) / RATE
		var u := float(j) / len_n
		ph += TAU * hz * (1.0 + (rise - 1.0) * u * u) / RATE
		var env := sin(minf(t / 0.003, 1.0) * PI * 0.5) * pow(1.0 - u, 1.5)
		buf[i0 + j] += sin(ph) * amp * env


# A tiny crisp tick (paper edge, droplet, spark): a few ms of high-passed noise ringing at `hz`.
static func _tick(buf: PackedFloat32Array, rng: RandomNumberGenerator, start: float, hz: float, amp: float,
		decay := 400.0, ring := 0.5) -> void:
	var n := buf.size()
	var i0 := int(start * RATE)
	var len_n := mini(n - i0, int(RATE * 6.0 / decay))
	var prev := 0.0
	for j in len_n:
		var t := float(j) / RATE
		var w := rng.randf_range(-1.0, 1.0)
		var hp := w - prev
		prev = w
		buf[i0 + j] += amp * exp(-t * decay) * (hp * 0.5 + ring * sin(TAU * hz * t))


# A small choir singing `notes` (Hz) on "ah": two slightly detuned band-limited saw voices per note with
# vibrato, through vowel formants. Each note scoops up from `swoop` semitones below over `swoop_t` s.
static func _choir(buf: PackedFloat32Array, rng: RandomNumberGenerator, start: float, dur: float,
		notes: Array, amp: float, attack: float, power: float, swoop := 0.0, swoop_t := 0.08,
		formants := [[780.0, 1.0, 0.12], [1180.0, 0.6, 0.1], [2700.0, 0.2, 0.08]]) -> void:
	var n := buf.size()
	var i0 := int(start * RATE)
	var len_n := mini(n - i0, int(dur * RATE))
	var voices := notes.size() * 2
	var phases := PackedFloat32Array()
	var detune := PackedFloat32Array()
	for v in voices:
		phases.append(rng.randf())
		detune.append(1.0 + (0.004 if v % 2 == 0 else -0.004) + rng.randf_range(-0.002, 0.002))
	var fl := PackedFloat32Array()
	var fb := PackedFloat32Array()
	for k in formants.size():
		fl.append(0.0)
		fb.append(0.0)
	var breath := 0.0
	for j in len_n:
		var t := float(j) / RATE
		var u := float(j) / len_n
		var bend := pow(2.0, -swoop * (1.0 - smoothstep(0.0, swoop_t, t)) / 12.0)
		var vib := 1.0 + 0.012 * sin(TAU * 5.8 * t) * minf(t / 0.1, 1.0)
		var src := 0.0
		for v in voices:
			var dt: float = notes[v / 2] * bend * vib * detune[v] / RATE
			var p := phases[v] + dt
			p -= floorf(p)
			phases[v] = p
			# polyBLEP saw: bright enough for formants to shape, without aliasing hash
			var s := 2.0 * p - 1.0
			if p < dt:
				var x := p / dt
				s -= x + x - x * x - 1.0
			elif p > 1.0 - dt:
				var x := (p - 1.0) / dt
				s -= x * x + x + x + 1.0
			src += s
		src /= voices
		breath = lerpf(breath, rng.randf_range(-1.0, 1.0), 0.3)
		src += breath * 0.08
		var out := 0.0
		for k in formants.size():
			var q: float = formants[k][2] * 2.0
			var f := _svf_f(formants[k][0])
			var hi: float = src - fl[k] - q * fb[k]
			fb[k] += f * hi
			fl[k] += f * fb[k]
			out += fb[k] * formants[k][1]
		var env := sin(minf(t / attack, 1.0) * PI * 0.5) * pow(1.0 - u, power)
		buf[i0 + j] += out * amp * env


# An electric buzz: a raw saw-square tone sliding from hz0 to hz1 (exponentially), chopped at random every
# millisecond or so by `grit` (0..1: the crackle in it), easing in over `attack` s, fading as (1 - u)^power.
static func _buzz(buf: PackedFloat32Array, rng: RandomNumberGenerator, start: float, dur: float, hz0: float, hz1: float,
		amp: float, attack: float, power: float, grit := 0.0) -> void:
	var n := buf.size()
	var i0 := int(start * RATE)
	var len_n := mini(n - i0, int(dur * RATE))
	var ph := 0.0
	var chop := 1.0
	var hold := 0
	for j in len_n:
		var t := float(j) / RATE
		var u := float(j) / len_n
		ph += hz0 * pow(hz1 / hz0, u) / RATE
		ph -= floorf(ph)
		var s := (2.0 * ph - 1.0) * 0.6 + (0.4 if ph < 0.5 else -0.4)
		hold -= 1
		if hold <= 0:
			hold = rng.randi_range(10, 40)
			chop = 1.0 - grit * rng.randf()
		var env := sin(minf(t / attack, 1.0) * PI * 0.5) * pow(1.0 - u, power)
		buf[i0 + j] += s * chop * amp * env


# To 16-bit at loudness `loud` (the RMS of its loudest 50 ms, bass-reduced, so short clicky peaks don't decide how
# loud a sound is), never peaking above MAX_PEAK, with a short fade at the very end (always ends silent).
static func _to_wav(buf: PackedFloat32Array, loud: float) -> AudioStreamWAV:
	var n := buf.size()
	# a gentle two-pole roll-off above ~4 kHz first: keeps noise layers from turning to hiss
	var a := 1.0 - exp(-TAU * 4000.0 / RATE)
	var l1 := 0.0
	var l2 := 0.0
	for i in n:
		l1 += (buf[i] - l1) * a
		l2 += (l1 - l2) * a
		buf[i] = l2
	var top := 0.0001
	var win := 0.0
	var best := 0.0
	var wn := int(RATE * 0.05)
	# loudness is judged on a high-passed copy (~250 Hz): deep thuds sound quieter than their RMS says
	var hp := PackedFloat32Array()
	hp.resize(n)
	var ah := 1.0 - exp(-TAU * 250.0 / RATE)
	var low := 0.0
	for i in n:
		top = maxf(top, absf(buf[i]))
		low += (buf[i] - low) * ah
		hp[i] = buf[i] - low
		win += hp[i] * hp[i]
		if i >= wn:
			win -= hp[i - wn] * hp[i - wn]
		best = maxf(best, win)
	var gain := minf(loud / maxf(sqrt(best / wn), 0.00001), MAX_PEAK / top)
	var tail := mini(int(RATE * 0.012), n)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var s := buf[i] * gain
		if i >= n - tail:
			s *= float(n - 1 - i) / tail
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


static func _rng(seed_value: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r


# ---------- Holy Light: a radiant star ----------

# A bright shimmering "zing": a rising glassy sweep with a fast shimmer, chimes ringing out of it, over
# an airy rush.
static func _light_throw() -> AudioStreamWAV:
	var b := _buf(0.34)
	var rng := _rng(7101)
	# the zing: a sweep up an octave, shimmering (fast tremolo) as it goes
	_partial(b, 0.0, 880.0, 0.5, 7.0, 0.012, 2.0, 6.0, 32.0, 0.45)
	_partial(b, 0.0, 1320.0, 0.25, 9.0, 0.02, 2.0, 6.0, 41.0, 0.5)
	# chimes ringing out of the sweep, rising
	_partial(b, 0.03, 1568.0, 0.32, 11.0, 0.004)
	_partial(b, 0.07, 1976.0, 0.26, 12.0, 0.004)
	_partial(b, 0.11, 2637.0, 0.18, 14.0, 0.004)
	# the rush of air, brightening as it flies
	_noise(b, rng, 0.0, 0.34, 1200.0, 2800.0, 0.7, 0.55, 0.05, 1.8)
	return _to_wav(b, THROW_LOUD)


# A crisp sparkle burst: a bright snap, a scatter of tiny high tinkles and a soft glowing "pff".
static func _light_impact() -> AudioStreamWAV:
	var b := _buf(0.4)
	var rng := _rng(7102)
	_tick(b, rng, 0.0, 2400.0, 0.9, 260.0, 0.4)
	_noise(b, rng, 0.0, 0.12, 2600.0, 1800.0, 0.8, 0.5, 0.002, 2.5)
	_noise(b, rng, 0.0, 0.2, 700.0, 500.0, 1.0, 0.35, 0.004, 2.0)
	var scale := [1568.0, 1760.0, 1976.0, 2349.0, 2637.0, 2960.0, 3136.0]   # G major-ish sparkle
	for k in 9:
		var at := 0.004 + 0.16 * pow(rng.randf(), 1.4)
		var hz: float = scale[rng.randi_range(0, scale.size() - 1)]
		_partial(b, at, hz, rng.randf_range(0.18, 0.32) * exp(-at * 6.0), rng.randf_range(16.0, 26.0), 0.002)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Blessed Water: a wobbling droplet ----------

# A liquid swoosh with a "bloop" as it leaves the hand and a smaller one trailing.
static func _water_throw() -> AudioStreamWAV:
	var b := _buf(0.34)
	var rng := _rng(7201)
	_noise(b, rng, 0.0, 0.34, 450.0, 1300.0, 0.9, 0.7, 0.06, 1.6, 0, 11.0, 0.35)
	_bubble(b, 0.0, 330.0, 0.75, 0.09, 2.6)
	_bubble(b, 0.1, 520.0, 0.4, 0.06, 2.2)
	_bubble(b, 0.17, 700.0, 0.22, 0.05, 2.0)
	return _to_wav(b, THROW_LOUD)


# A splash: a wet slap, a spray of noise, and droplets plinking down around it.
static func _water_impact() -> AudioStreamWAV:
	var b := _buf(0.48)
	var rng := _rng(7202)
	_partial(b, 0.0, 170.0, 0.6, 22.0, 0.002, 0.6, 30.0)   # the slap's body
	_noise(b, rng, 0.0, 0.32, 1900.0, 900.0, 1.1, 1.0, 0.003, 2.4)   # the spray
	_noise(b, rng, 0.0, 0.12, 600.0, 400.0, 1.2, 0.6, 0.002, 2.0)
	for k in 10:
		var at := 0.02 + 0.36 * pow(rng.randf(), 1.3)
		_bubble(b, at, rng.randf_range(650.0, 1300.0), rng.randf_range(0.15, 0.35) * exp(-at * 4.0),
				rng.randf_range(0.025, 0.05), rng.randf_range(1.5, 2.3))
	return _to_wav(b, IMPACT_LOUD)


# ---------- Halo Ring: a spinning gold ring ----------

# Metallic ring partials (a thin ring's inharmonic modes) whirring as it spins, a little "ting" up front.
const RING := [[1.0, 1.0], [2.32, 0.55], [4.25, 0.3], [6.63, 0.14]]


# (Wife's notes, Nov 26: "make it a more ethereal sound".) No metal ting any more: a soft, glowing chord
# that swells in and floats upward, doubled a few Hz off so it shimmers like a choir, with slow sparkles
# above it and a breath of air.
static func _halo_throw() -> AudioStreamWAV:
	var b := _buf(0.62)
	var rng := _rng(7301)
	var base := 660.0
	for p in [[1.0, 0.36], [1.5, 0.26], [2.0, 0.2], [3.0, 0.07]]:
		_partial(b, 0.0, base * p[0], p[1], 3.2, 0.07, 1.05, 2.5, 6.5, 0.25)
		_partial(b, 0.0, base * p[0] + 2.2 * p[0], p[1] * 0.7, 3.0, 0.09, 1.05, 2.5, 5.0, 0.3, rng.randf() * TAU)
	# sparkles high up, fading in a little later
	for k in 3:
		_partial(b, 0.06 + 0.07 * k, [1760.0, 1976.0, 2349.0][k], 0.06, 7.0, 0.03, 1.02, 4.0, 11.0, 0.5)
	# a soft breath of air
	_noise(b, rng, 0.0, 0.55, 1300.0, 2200.0, 0.6, 0.3, 0.09, 1.6, 0)
	return _to_wav(b, THROW_LOUD)


# A ringing metallic clang/ting that wobbles as the ring settles (the wobble speeds up, like a dropped coin).
static func _halo_impact() -> AudioStreamWAV:
	var b := _buf(0.58)
	var rng := _rng(7302)
	_tick(b, rng, 0.0, 2200.0, 0.8, 500.0, 0.3)   # the strike
	var base := 560.0
	for p in RING:
		var d: float = 3.5 + 3.5 * p[0]
		_partial(b, 0.0, base * p[0], 0.45 * p[1], d, 0.0015, 1.0, 0.0, 8.0, 0.7, rng.randf() * TAU)
		# a twin a few Hz off: the beating shimmer of real metal
		_partial(b, 0.0, base * p[0] + 3.0 + p[0], 0.25 * p[1], d * 1.2, 0.0015, 1.0, 0.0, 8.0, 0.5, rng.randf() * TAU)
	_noise(b, rng, 0.0, 0.06, 2400.0, 1600.0, 1.0, 0.4, 0.001, 2.0)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Feather: a fluttering feather ----------

# A soft fluttering whiff: breathy noise beating like little wings, with the faintest airy tone.
static func _feather_throw() -> AudioStreamWAV:
	var b := _buf(0.32)
	var rng := _rng(7401)
	_noise(b, rng, 0.0, 0.32, 1300.0, 750.0, 0.9, 0.9, 0.04, 1.3, 0, 24.0, 0.85, 15.0)
	_noise(b, rng, 0.0, 0.25, 400.0, 300.0, 1.0, 0.3, 0.03, 1.5, 1)
	_partial(b, 0.0, 1046.0, 0.05, 8.0, 0.04, 0.9, 6.0)
	return _to_wav(b, THROW_LOUD * 0.85)


# A soft puff as it lands, with a last little flutter.
static func _feather_impact() -> AudioStreamWAV:
	var b := _buf(0.26)
	var rng := _rng(7402)
	_noise(b, rng, 0.0, 0.18, 700.0, 450.0, 1.0, 0.9, 0.008, 2.2, 1)
	_noise(b, rng, 0.0, 0.14, 1400.0, 900.0, 1.0, 0.4, 0.006, 2.4)
	_noise(b, rng, 0.08, 0.16, 1100.0, 800.0, 0.9, 0.3, 0.02, 1.5, 0, 26.0, 0.9)
	return _to_wav(b, IMPACT_LOUD * 0.75)


# ---------- Choir Note: a glowing musical note ----------

# A short sung chord swooping up into place (G major), over a breath of air.
static func _choir_throw() -> AudioStreamWAV:
	var b := _buf(0.42)
	var rng := _rng(7501)
	_choir(b, rng, 0.0, 0.42, [392.0, 494.0, 587.0, 784.0], 1.0, 0.035, 1.4, 4.0, 0.12)
	_noise(b, rng, 0.0, 0.3, 900.0, 1500.0, 0.9, 0.18, 0.04, 1.6)
	return _to_wav(b, THROW_LOUD)


# A little sung "ahh!" stab (C major, bright and open), with a bell tink on top.
static func _choir_impact() -> AudioStreamWAV:
	var b := _buf(0.4)
	var rng := _rng(7502)
	_choir(b, rng, 0.0, 0.4, [523.0, 659.0, 784.0, 1046.0], 1.0, 0.01, 1.8, 1.0, 0.04,
			[[850.0, 1.0, 0.12], [1250.0, 0.7, 0.1], [2800.0, 0.25, 0.08]])
	_partial(b, 0.0, 2093.0, 0.06, 14.0, 0.003)
	return _to_wav(b, IMPACT_LOUD * 0.95)


# ---------- Holy Scripture: a heavy glowing book ----------

# ---------- Vacuum Orb: a heavenly swirling orb ----------

# A deep airy hum-swoosh: a low warm hum rising a little, with swirling air around it.
static func _vacuum_throw() -> AudioStreamWAV:
	var b := _buf(0.45)
	var rng := _rng(7701)
	_partial(b, 0.0, 110.0, 0.5, 4.0, 0.06, 1.25, 5.0, 7.0, 0.3)
	_partial(b, 0.0, 165.0, 0.3, 5.0, 0.06, 1.25, 5.0)
	_partial(b, 0.0, 220.0, 0.18, 6.0, 0.06, 1.25, 5.0)
	_noise(b, rng, 0.0, 0.45, 350.0, 1100.0, 0.6, 0.8, 0.07, 1.4, 0, 8.0, 0.55, 14.0)
	return _to_wav(b, THROW_LOUD)


# ---------- Pixie Dust: a fairy's spark ----------

# A celesta-like run tinkling up a pentatonic scale, over an airy shimmer that beats like tiny wings.
static func _pixie_throw() -> AudioStreamWAV:
	var b := _buf(0.5)
	var rng := _rng(7801)
	var run := [1175.0, 1319.0, 1480.0, 1760.0, 1976.0, 2349.0, 2637.0]   # D major pentatonic, up
	for k in run.size():
		var at := 0.012 + k * 0.034 + rng.randf_range(-0.003, 0.003)
		var hz: float = run[k]
		var amp := 0.3 * (1.0 - 0.06 * k)
		_partial(b, at, hz, amp, 9.0 + k, 0.002)
		_partial(b, at, hz * 2.0, amp * 0.28, 16.0 + k, 0.002)   # the bright octave a celesta bar has
		_partial(b, at, hz + 3.0, amp * 0.35, 10.0 + k, 0.003, 1.0, 0.0, 0.0, 0.0, rng.randf() * TAU)   # a twin: shimmer
	# gossamer air, fluttering fast like wings, brightening as it goes
	_noise(b, rng, 0.0, 0.46, 2000.0, 3200.0, 0.7, 0.32, 0.04, 1.5, 0, 34.0, 0.8, 26.0)
	_noise(b, rng, 0.0, 0.3, 700.0, 1300.0, 0.9, 0.18, 0.05, 1.8)
	return _to_wav(b, THROW_LOUD * 0.9)


# A soft "poof" of dust, then a little cluster of chimes and one clear bell left ringing.
static func _pixie_impact() -> AudioStreamWAV:
	var b := _buf(0.7)
	var rng := _rng(7802)
	_noise(b, rng, 0.0, 0.22, 650.0, 320.0, 1.0, 0.7, 0.006, 2.2, 1)   # the poof
	_noise(b, rng, 0.0, 0.16, 2600.0, 1800.0, 0.8, 0.25, 0.004, 2.4)
	var notes := [1760.0, 2217.0, 2637.0, 2960.0, 3520.0]   # A major-ish sparkle
	for k in 6:
		var at := 0.01 + 0.2 * pow(rng.randf(), 1.3)
		var hz: float = notes[rng.randi_range(0, notes.size() - 1)]
		var amp := rng.randf_range(0.14, 0.24) * exp(-at * 4.0)
		_partial(b, at, hz, amp, rng.randf_range(12.0, 18.0), 0.002)
		_partial(b, at, hz + 4.0, amp * 0.5, rng.randf_range(12.0, 18.0), 0.002, 1.0, 0.0, 0.0, 0.0, rng.randf() * TAU)
	# the last bell: soft, clear, slowly shimmering away
	_partial(b, 0.06, 1760.0, 0.22, 5.0, 0.004, 1.0, 0.0, 5.0, 0.3)
	_partial(b, 0.06, 1763.0, 0.12, 5.5, 0.004, 1.0, 0.0, 0.0, 0.0, 1.3)
	_partial(b, 0.06, 3520.0, 0.05, 9.0, 0.004)
	_noise(b, rng, 0.05, 0.4, 2400.0, 3000.0, 0.7, 0.12, 0.05, 1.6, 0, 30.0, 0.8)   # glitter settling
	return _to_wav(b, IMPACT_LOUD * 0.85)


# ---------- Stained-glass Saint: a rose window of coloured glass ----------

# A glassy chime: three glass notes struck one after another, rising (each a clear tone, a twin a few Hz off that
# makes it shimmer, and the high ring a glass bar has), over a soft breath of air.
static func _glass_throw() -> AudioStreamWAV:
	var b := _buf(0.55)
	var rng := _rng(7901)
	var notes := [1046.0, 1397.0, 1568.0]
	for k in notes.size():
		var at := 0.008 + k * 0.05
		var hz: float = notes[k]
		_partial(b, at, hz, 0.32, 6.5 + k, 0.002)
		_partial(b, at, hz + 2.5, 0.18, 7.0 + k, 0.002, 1.0, 0.0, 0.0, 0.0, rng.randf() * TAU)
		_partial(b, at, hz * 2.76, 0.07, 16.0, 0.002)
	_noise(b, rng, 0.0, 0.42, 1500.0, 2600.0, 0.7, 0.32, 0.05, 1.7)
	_noise(b, rng, 0.0, 0.3, 600.0, 1100.0, 0.9, 0.18, 0.05, 1.8)
	return _to_wav(b, THROW_LOUD)


# A bright crystalline shatter: a crack, a burst of breaking glass, then the shards tinkling down, thinning out.
static func _glass_impact() -> AudioStreamWAV:
	var b := _buf(0.65)
	var rng := _rng(7902)
	_tick(b, rng, 0.0, 2600.0, 1.0, 320.0, 0.35)                     # the crack
	_noise(b, rng, 0.0, 0.1, 3000.0, 2200.0, 0.7, 0.9, 0.001, 2.6)   # the glass giving way
	_noise(b, rng, 0.0, 0.26, 2400.0, 1600.0, 0.8, 0.3, 0.003, 2.0)
	_noise(b, rng, 0.0, 0.12, 520.0, 320.0, 1.0, 0.3, 0.002, 2.5, 1)
	for k in 22:   # shards tinkling down
		var at := 0.006 + 0.46 * pow(rng.randf(), 1.7)
		var hz := rng.randf_range(1700.0, 3200.0)
		var amp := rng.randf_range(0.12, 0.26) * exp(-at * 4.0)
		_partial(b, at, hz, amp, rng.randf_range(22.0, 40.0), 0.001)
		_partial(b, at, hz * 1.52, amp * 0.35, rng.randf_range(30.0, 50.0), 0.001)
		_tick(b, rng, at, hz, amp * 0.5, 900.0, 0.2)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Storm Seraph: a crackling ball of lightning ----------

# An electric zap: a crackling buzz diving down in pitch, a higher one over it, sizzling hiss and a few sparks.
static func _storm_throw() -> AudioStreamWAV:
	var b := _buf(0.36)
	var rng := _rng(7911)
	_buzz(b, rng, 0.0, 0.3, 1100.0, 150.0, 0.32, 0.002, 1.5, 0.55)
	_buzz(b, rng, 0.0, 0.2, 2300.0, 520.0, 0.12, 0.002, 2.0, 0.7)
	_noise(b, rng, 0.0, 0.34, 2400.0, 1300.0, 0.8, 0.45, 0.003, 1.8, 0, 55.0, 0.75, 30.0)
	for k in 7:
		_tick(b, rng, rng.randf() * 0.24, rng.randf_range(1500.0, 3000.0), rng.randf_range(0.2, 0.4), 600.0, 0.2)
	return _to_wav(b, THROW_LOUD)


# A small crack of thunder: a sharp snap, crackling, and a short rumble rolling away.
static func _storm_impact() -> AudioStreamWAV:
	var b := _buf(0.8)
	var rng := _rng(7912)
	_tick(b, rng, 0.0, 1800.0, 1.0, 180.0, 0.25)                        # the crack
	_noise(b, rng, 0.0, 0.08, 2600.0, 1400.0, 0.7, 1.0, 0.0008, 2.2)    # its snap
	for k in 8:   # crackling
		_tick(b, rng, 0.004 + 0.13 * pow(rng.randf(), 1.3), rng.randf_range(1200.0, 2800.0), rng.randf_range(0.25, 0.55), 500.0, 0.15)
	_noise(b, rng, 0.006, 0.75, 300.0, 70.0, 1.0, 1.6, 0.012, 1.5, 1, 9.0, 0.45, 4.0)   # the rumble, rolling
	_partial(b, 0.0, 72.0, 0.55, 6.0, 0.004, 0.7, 8.0)
	_buzz(b, rng, 0.0, 0.1, 600.0, 120.0, 0.12, 0.001, 2.0, 0.8)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Rising Phoenix: holy fire ----------

# A rush of flame leaving the hand (a roaring, fluttering whoosh), crackles, and a bird's cry soaring up through it.
static func _fire_throw() -> AudioStreamWAV:
	var b := _buf(0.44)
	var rng := _rng(8011)
	_noise(b, rng, 0.0, 0.42, 380.0, 1100.0, 0.9, 0.8, 0.03, 1.4, 0, 24.0, 0.55, 14.0)   # the flame's roar
	_noise(b, rng, 0.0, 0.3, 160.0, 260.0, 1.0, 0.5, 0.02, 1.8, 1)                       # its body
	_partial(b, 0.02, 740.0, 0.32, 5.5, 0.03, 1.6, 7.0, 9.0, 0.25)                        # the cry, rising
	_partial(b, 0.05, 1110.0, 0.14, 7.0, 0.03, 1.5, 7.0, 11.0, 0.3)
	for k in 8:   # crackles
		_tick(b, rng, rng.randf() * 0.36, rng.randf_range(900.0, 2200.0), rng.randf_range(0.15, 0.35), 550.0, 0.25)
	return _to_wav(b, THROW_LOUD)


# Fire catching ("fwoomp"), crackling as it burns, and a short bright sung "ah" over it.
static func _fire_impact() -> AudioStreamWAV:
	var b := _buf(0.62)
	var rng := _rng(8012)
	_noise(b, rng, 0.0, 0.5, 240.0, 110.0, 1.0, 1.0, 0.012, 1.6, 1)                       # the fwoomp
	_noise(b, rng, 0.0, 0.32, 900.0, 600.0, 0.9, 0.5, 0.01, 1.8, 0, 30.0, 0.5, 18.0)      # flame flutter
	for k in 12:   # crackling, thinning out
		_tick(b, rng, 0.01 + 0.45 * pow(rng.randf(), 1.5), rng.randf_range(800.0, 2400.0), rng.randf_range(0.2, 0.45), 520.0, 0.2)
	_choir(b, rng, 0.02, 0.4, [587.0, 740.0, 880.0], 0.55, 0.02, 1.8, 2.0, 0.06)          # D major, bright
	_partial(b, 0.0, 1480.0, 0.06, 10.0, 0.004)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Prismatic Seraph: a crystal of light in rainbow orbits ----------

# A shimmering "shing": an airy sweep rising, a clear tone gliding up an octave through it, and a dreamy chord of six
# glassy notes, one for each colour of the rainbow, fanning in one after another almost together (light splitting
# through a prism), each with a twin a few Hz off so it shimmers.
static func _prism_throw() -> AudioStreamWAV:
	var b := _buf(0.5)
	var rng := _rng(8111)
	_noise(b, rng, 0.0, 0.44, 900.0, 2600.0, 0.8, 0.4, 0.03, 1.6)                     # the sweep
	_noise(b, rng, 0.0, 0.3, 500.0, 900.0, 0.9, 0.16, 0.04, 1.8)
	_partial(b, 0.0, 660.0, 0.22, 6.0, 0.015, 2.0, 14.0)                               # the glide
	var fan := [880.0, 988.0, 1109.0, 1245.0, 1319.0, 1661.0]                           # A lydian
	for k in fan.size():
		var at := 0.03 + k * 0.018 + rng.randf_range(-0.002, 0.002)
		var hz: float = fan[k]
		var amp := 0.2 * (1.0 - 0.05 * k)
		_partial(b, at, hz, amp, 7.0 + k * 0.5, 0.004, 1.0, 0.0, 7.0, 0.3)
		_partial(b, at, hz + 2.0 + k * 0.4, amp * 0.5, 7.5 + k * 0.5, 0.004, 1.0, 0.0, 0.0, 0.0, rng.randf() * TAU)
		_partial(b, at, hz * 2.0, amp * 0.12, 14.0, 0.003)
	return _to_wav(b, THROW_LOUD)


# A crystal bloom: a glassy ping, a soft rush of air, a bell chord left ringing and shimmering, and a cascade of bright
# notes falling down through it (the rainbow's colours spilling out).
static func _prism_impact() -> AudioStreamWAV:
	var b := _buf(0.8)
	var rng := _rng(8112)
	_tick(b, rng, 0.0, 2400.0, 0.8, 380.0, 0.45)                                        # the ping
	_noise(b, rng, 0.0, 0.2, 520.0, 300.0, 1.0, 0.55, 0.004, 2.2, 1)                    # its soft body
	_noise(b, rng, 0.0, 0.36, 2200.0, 1500.0, 0.8, 0.28, 0.006, 1.8)                    # a rush of light
	for hz in [880.0, 1109.0, 1319.0, 1661.0]:                                          # A major 7, ringing
		_partial(b, 0.005, hz, 0.2, 4.5, 0.004, 1.0, 0.0, 6.0, 0.25)
		_partial(b, 0.005, hz + 3.0, 0.1, 5.0, 0.004, 1.0, 0.0, 0.0, 0.0, rng.randf() * TAU)
	var fall := [2637.0, 2489.0, 2217.0, 1976.0, 1865.0, 1661.0, 1480.0]                # spilling down
	for k in fall.size():
		var at := 0.03 + k * 0.042 + rng.randf_range(-0.004, 0.004)
		var hz: float = fall[k]
		var amp := 0.16 * exp(-k * 0.12)
		_partial(b, at, hz, amp, 14.0, 0.002)
		_partial(b, at, hz + 4.0, amp * 0.4, 15.0, 0.002, 1.0, 0.0, 0.0, 0.0, rng.randf() * TAU)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Pegasus Maiden: a little unicorn horn ----------

# A quick harp run rising (plucked notes, each with a twin a few Hz off so it glimmers), the horn's spin humming up
# through the air it parts, a few twinkles.
static func _horn_throw() -> AudioStreamWAV:
	var b := _buf(0.48)
	var rng := _rng(8211)
	_noise(b, rng, 0.0, 0.4, 700.0, 2000.0, 0.8, 0.32, 0.03, 1.6)                      # the air it parts
	_partial(b, 0.0, 520.0, 0.14, 7.0, 0.01, 1.5, 10.0, 18.0, 0.4)                      # the spin, humming up
	var harp := [784.0, 988.0, 1175.0, 1319.0, 1568.0, 1976.0]                          # G major, rising
	for k in harp.size():
		var at := 0.005 + k * 0.024 + rng.randf_range(-0.002, 0.002)
		var hz: float = harp[k]
		_partial(b, at, hz, 0.22, 9.0 + k, 0.002)
		_partial(b, at, hz + 2.0, 0.08, 10.0 + k, 0.002, 1.0, 0.0, 0.0, 0.0, rng.randf() * TAU)
		_partial(b, at, hz * 2.0, 0.06, 18.0, 0.002)
	for k in 5:
		_tick(b, rng, 0.05 + rng.randf() * 0.3, rng.randf_range(2000.0, 3000.0), rng.randf_range(0.12, 0.22), 700.0, 0.4)
	return _to_wav(b, THROW_LOUD)


# Two hoofbeats (a hollow clip and clop, a soft thump under each) and a shimmer of bright notes ringing out after.
static func _horn_impact() -> AudioStreamWAV:
	var b := _buf(0.72)
	var rng := _rng(8212)
	for k in 2:
		var at := k * 0.11
		var p := 1.0 if k == 0 else 0.82
		_partial(b, at, 1250.0 * p, 0.45, 60.0, 0.0008)                                  # the hollow knock
		_partial(b, at, 830.0 * p, 0.42, 45.0, 0.0008)
		_partial(b, at, 190.0 * p, 0.4, 28.0, 0.001)                                     # its thump
		_noise(b, rng, at, 0.05, 1700.0, 900.0, 1.0, 0.5, 0.0008, 3.0)
		_tick(b, rng, at, 1500.0 * p, 0.5, 500.0, 0.3)
	var bells := [1319.0, 1568.0, 1976.0, 2637.0]                                       # the shimmer
	for k in bells.size():
		var at := 0.16 + k * 0.03
		var hz: float = bells[k]
		_partial(b, at, hz, 0.16 * (1.0 - 0.1 * k), 6.0 + k, 0.003, 1.0, 0.0, 7.0, 0.3)
		_partial(b, at, hz + 3.0, 0.07, 6.5 + k, 0.003, 1.0, 0.0, 0.0, 0.0, rng.randf() * TAU)
	_noise(b, rng, 0.15, 0.45, 2000.0, 2600.0, 0.7, 0.14, 0.05, 1.6)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Lantern Guide: his lantern ----------

# The lantern swung out of the hand: its handle clinking twice, the flame fluttering as it rushes through the air, a
# warm low hum of light.
static func _lantern_throw() -> AudioStreamWAV:
	var b := _buf(0.45)
	var rng := _rng(8311)
	_noise(b, rng, 0.0, 0.4, 300.0, 700.0, 0.9, 0.6, 0.03, 1.5, 0, 12.0, 0.45, 7.0)    # the swing, the flame fluttering
	_noise(b, rng, 0.0, 0.25, 140.0, 220.0, 1.0, 0.35, 0.02, 1.8, 1)                  # the flame's soft body
	for at in [0.012, 0.19]:                                                          # the handle clinking
		_partial(b, at, 1870.0, 0.22, 26.0, 0.001)
		_partial(b, at, 2490.0, 0.12, 34.0, 0.001)
		_tick(b, rng, at, 2200.0, 0.35, 650.0, 0.3)
	_partial(b, 0.0, 392.0, 0.12, 4.0, 0.04, 1.0, 0.0, 5.0, 0.2)                       # the warm hum
	_partial(b, 0.0, 588.0, 0.05, 5.0, 0.04)
	return _to_wav(b, THROW_LOUD)


# The glass rattling down, a soft "fwoom" as its light blooms out, a warm chord ringing like a little lantern bell, and
# moths fluttering off.
static func _lantern_impact() -> AudioStreamWAV:
	var b := _buf(0.75)
	var rng := _rng(8312)
	_tick(b, rng, 0.0, 2100.0, 0.7, 400.0, 0.35)                                       # the glass
	_partial(b, 0.0, 2300.0, 0.12, 30.0, 0.001)
	_noise(b, rng, 0.0, 0.4, 280.0, 140.0, 1.0, 0.85, 0.01, 1.6, 1)                    # the fwoom
	var bell := [392.0, 494.0, 587.0, 784.0]                                            # G major, warm
	for k in bell.size():
		var hz: float = bell[k]
		_partial(b, 0.01 + k * 0.014, hz, 0.2, 4.0 + k * 0.4, 0.004, 1.0, 0.0, 5.0, 0.2)
		_partial(b, 0.01 + k * 0.014, hz * 2.76, 0.03, 12.0, 0.003)
	_noise(b, rng, 0.06, 0.5, 1200.0, 900.0, 0.9, 0.16, 0.05, 1.4, 0, 38.0, 0.8, 28.0) # moths fluttering off
	return _to_wav(b, IMPACT_LOUD)


# ---------- Veiled Warden: his orb ----------

# A deep arcane hum swelling as it leaves the hand, a slow shimmer of two tones beating against each other over it, and
# a rush of air rising.
static func _warden_throw() -> AudioStreamWAV:
	var b := _buf(0.48)
	var rng := _rng(8411)
	_partial(b, 0.0, 98.0, 0.42, 4.5, 0.02, 1.7, 9.0)                                   # the hum, swelling up
	_partial(b, 0.0, 196.0, 0.2, 5.0, 0.02, 1.7, 9.0)
	_partial(b, 0.01, 330.0, 0.14, 6.0, 0.03, 1.0, 0.0, 6.0, 0.4)                      # the shimmer
	_partial(b, 0.01, 333.5, 0.12, 6.0, 0.03, 1.0, 0.0, 0.0, 0.0, rng.randf() * TAU)
	_noise(b, rng, 0.0, 0.42, 250.0, 900.0, 1.2, 0.45, 0.04, 1.5)                      # the whoom
	_noise(b, rng, 0.0, 0.35, 1400.0, 2200.0, 0.7, 0.12, 0.05, 1.8)
	return _to_wav(b, THROW_LOUD)


# A deep pulse ("vwomm"), its push of air wobbling outward, and a tone ringing on like a struck singing bowl.
static func _warden_impact() -> AudioStreamWAV:
	var b := _buf(0.85)
	var rng := _rng(8412)
	_partial(b, 0.0, 130.0, 0.6, 5.0, 0.004, 0.55, 14.0)                                # the pulse, dropping
	_noise(b, rng, 0.0, 0.3, 600.0, 160.0, 1.0, 0.8, 0.003, 2.0, 1)                     # its push of air
	_noise(b, rng, 0.0, 0.5, 900.0, 400.0, 1.4, 0.3, 0.005, 1.6, 0, 8.0, 0.5, 4.0)     # wobbling out
	_tick(b, rng, 0.0, 1500.0, 0.45, 300.0, 0.3)
	_partial(b, 0.005, 523.0, 0.22, 3.0, 0.006, 1.0, 0.0, 4.0, 0.35)                    # the bowl
	_partial(b, 0.005, 526.0, 0.1, 3.2, 0.006, 1.0, 0.0, 0.0, 0.0, rng.randf() * TAU)
	_partial(b, 0.005, 1386.0, 0.08, 5.0, 0.006)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Alchemist: a corked potion bottle ----------

# A bottle tumbling through the air: a whoosh, the potion sloshing and glugging inside, a clink of the glass and the
# cork knocking in its neck.
static func _potion_throw() -> AudioStreamWAV:
	var b := _buf(0.4)
	var rng := _rng(8511)
	_noise(b, rng, 0.0, 0.36, 700.0, 1500.0, 0.8, 0.5, 0.04, 1.7)                      # the whoosh
	_noise(b, rng, 0.0, 0.3, 300.0, 520.0, 1.3, 0.4, 0.02, 1.5, 1, 14.0, 0.6, 9.0)     # the potion sloshing
	_partial(b, 0.0, 1975.0, 0.18, 26.0, 0.001)                                         # a clink of the glass
	_partial(b, 0.0, 2960.0, 0.08, 34.0, 0.001)
	_bubble(b, 0.05, 420.0, 0.4, 0.06, 2.2)                                             # glugs inside
	_bubble(b, 0.14, 560.0, 0.28, 0.05, 2.0)
	_bubble(b, 0.22, 480.0, 0.18, 0.05, 2.2)
	_tick(b, rng, 0.1, 900.0, 0.2, 500.0, 0.4)                                          # the cork knocking
	return _to_wav(b, THROW_LOUD)


# It smashes: the glass breaking, a wet slap and splash of the potion, shards tinkling down, drops plinking round it
# and the spilled potion fizzing a moment.
static func _potion_impact() -> AudioStreamWAV:
	var b := _buf(0.72)
	var rng := _rng(8512)
	_tick(b, rng, 0.0, 2300.0, 0.9, 300.0, 0.35)                                        # the bottle breaking
	_noise(b, rng, 0.0, 0.09, 2800.0, 2000.0, 0.7, 0.75, 0.001, 2.6)
	_partial(b, 0.0, 160.0, 0.5, 20.0, 0.002, 0.6, 30.0)                                # the wet slap
	_noise(b, rng, 0.004, 0.3, 1700.0, 800.0, 1.1, 0.8, 0.004, 2.3)                     # the splash
	_noise(b, rng, 0.0, 0.12, 560.0, 380.0, 1.2, 0.5, 0.002, 2.0, 1)
	for k in 14:   # shards tinkling down
		var at := 0.01 + 0.4 * pow(rng.randf(), 1.6)
		var hz := rng.randf_range(1800.0, 3200.0)
		var amp := rng.randf_range(0.1, 0.22) * exp(-at * 4.0)
		_partial(b, at, hz, amp, rng.randf_range(24.0, 40.0), 0.001)
		_tick(b, rng, at, hz, amp * 0.5, 900.0, 0.2)
	for k in 8:    # drops
		var at := 0.03 + 0.35 * pow(rng.randf(), 1.3)
		_bubble(b, at, rng.randf_range(600.0, 1200.0), rng.randf_range(0.12, 0.28) * exp(-at * 4.0),
				rng.randf_range(0.025, 0.045), rng.randf_range(1.5, 2.2))
	_noise(b, rng, 0.08, 0.6, 2600.0, 3000.0, 0.6, 0.12, 0.08, 1.2, 0, 30.0, 0.5)      # the fizz
	return _to_wav(b, IMPACT_LOUD)


# ---------- DJ Sqrltail_: an acorn ----------

# An acorn spinning through the air: a short whoosh, a quick record-scratch "wicka" and the acorn rattling in its cap.
static func _acorn_throw() -> AudioStreamWAV:
	var b := _buf(0.38)
	var rng := _rng(8611)
	_noise(b, rng, 0.0, 0.34, 600.0, 1300.0, 0.8, 0.45, 0.04, 1.7)                     # the whoosh
	_noise(b, rng, 0.0, 0.07, 700.0, 1900.0, 2.6, 0.32, 0.004, 1.4)                    # the scratch: forward...
	_noise(b, rng, 0.07, 0.08, 1900.0, 650.0, 2.6, 0.28, 0.004, 1.6)                   # ...and back
	_tick(b, rng, 0.05, 1150.0, 0.22, 650.0, 0.55)                                     # rattling in its cap
	_tick(b, rng, 0.17, 1250.0, 0.16, 650.0, 0.55)
	return _to_wav(b, THROW_LOUD)


# It bonks: a hollow woody tok with a cartoon drop in pitch, the shell cracking a beat later, the cap clattering
# away and crumbs pattering down.
static func _acorn_impact() -> AudioStreamWAV:
	var b := _buf(0.55)
	var rng := _rng(8612)
	_partial(b, 0.0, 760.0, 0.55, 38.0, 0.001)                                          # the tok
	_partial(b, 0.0, 1210.0, 0.25, 55.0, 0.001)
	_tick(b, rng, 0.0, 1400.0, 0.7, 520.0, 0.6)
	_partial(b, 0.0, 420.0, 0.42, 11.0, 0.002, 0.62, 14.0)                              # the "bonk", dropping
	_tick(b, rng, 0.022, 2300.0, 0.65, 320.0, 0.3)                                      # the crack
	_noise(b, rng, 0.02, 0.06, 2700.0, 1900.0, 0.8, 0.6, 0.001, 2.6)
	_tick(b, rng, 0.21, 1050.0, 0.26, 600.0, 0.5)                                       # the cap landing
	_tick(b, rng, 0.27, 1150.0, 0.14, 600.0, 0.5)
	for k in 7:    # crumbs
		var at := 0.06 + 0.32 * pow(rng.randf(), 1.3)
		_tick(b, rng, at, rng.randf_range(1600.0, 2800.0), rng.randf_range(0.06, 0.14) * exp(-at * 3.0), 900.0, 0.25)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Doom Herald: a little throwing dagger ----------

# Steel leaving the hand: a quick bright "shing", the blade whirring as it tumbles end over end, a low dark tone under it
# and a faint holy shimmer.
static func _herald_throw() -> AudioStreamWAV:
	var b := _buf(0.42)
	var rng := _rng(8711)
	_noise(b, rng, 0.0, 0.13, 1900.0, 2900.0, 2.2, 0.38, 0.003, 1.6)                   # the shing
	_partial(b, 0.0, 2350.0, 0.14, 22.0, 0.002)
	_partial(b, 0.0, 3130.0, 0.06, 28.0, 0.002)
	_noise(b, rng, 0.03, 0.39, 480.0, 900.0, 1.0, 0.6, 0.03, 1.5, 0, 10.0, 0.85, 8.0)  # the whirr, end over end
	_partial(b, 0.0, 147.0, 0.24, 5.0, 0.03, 1.0, 0.0, 5.0, 0.2)                       # the dark tone (D)
	_partial(b, 0.0, 220.0, 0.1, 6.0, 0.03)
	_partial(b, 0.02, 1175.0, 0.07, 9.0, 0.004)                                         # the shimmer
	_partial(b, 0.02, 1178.0, 0.05, 9.5, 0.004, 1.0, 0.0, 0.0, 0.0, rng.randf() * TAU)
	return _to_wav(b, THROW_LOUD)


# It thunks in and sticks, the blade quivering ("dwoing"), then (herald_dagger.gd STICK, 0.38 s) the blades sweep out:
# a rush of steel and a low open chord ringing like a struck bell, a little shimmer over it.
static func _herald_impact() -> AudioStreamWAV:
	var b := _buf(0.95)
	var rng := _rng(8712)
	_partial(b, 0.0, 180.0, 0.7, 30.0, 0.001, 0.7, 40.0)                                # the thunk
	_noise(b, rng, 0.0, 0.07, 900.0, 500.0, 1.0, 0.7, 0.001, 2.5, 1)
	_tick(b, rng, 0.0, 1300.0, 0.6, 450.0, 0.3)
	_partial(b, 0.004, 430.0, 0.34, 7.0, 0.003, 1.0, 0.0, 12.7, 0.8)                    # the quiver
	_partial(b, 0.004, 1190.0, 0.1, 11.0, 0.003, 1.0, 0.0, 12.7, 0.8)
	var at := 0.38
	_noise(b, rng, at, 0.32, 1500.0, 2600.0, 1.6, 0.4, 0.02, 1.8)                      # the blades sweeping out
	for hz in [147.0, 220.0, 294.0, 440.0]:                                             # D and A, open, ringing
		_partial(b, at, hz, 0.2, 4.0, 0.006, 1.0, 0.0, 5.0, 0.25)
		_partial(b, at, hz + 1.5, 0.09, 4.4, 0.006, 1.0, 0.0, 0.0, 0.0, rng.randf() * TAU)
	_partial(b, at + 0.02, 1175.0, 0.06, 7.0, 0.004)
	_partial(b, at + 0.05, 1480.0, 0.04, 8.0, 0.004)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Rainbow Keeper: a soap bubble ----------

# A soft "bloop" as it leaves the hand (a low bubble, its pitch rising), wobbling (a tone under it bending up while its
# loudness wobbles, as the bubble does), a breath of air, and two tiny bubbles trailing.
static func _bubble_throw() -> AudioStreamWAV:
	var b := _buf(0.42)
	var rng := _rng(8811)
	_noise(b, rng, 0.0, 0.38, 480.0, 950.0, 0.9, 0.32, 0.05, 1.8)                      # the breath of air
	_bubble(b, 0.0, 240.0, 0.8, 0.17, 1.9)                                              # the bloop
	_partial(b, 0.012, 290.0, 0.28, 8.0, 0.02, 1.3, 10.0, 7.0, 0.65)                    # its wobble
	_bubble(b, 0.16, 610.0, 0.3, 0.05, 2.0)                                             # tiny bubbles trailing
	_bubble(b, 0.25, 760.0, 0.2, 0.045, 2.0)
	return _to_wav(b, THROW_LOUD)


# It pops: a wet little "pop" (a tick and a quick bubble jumping up in pitch, a puff of spray), droplets pattering
# round it, then a soft fizz of tiny bubbles fading out.
static func _bubble_impact() -> AudioStreamWAV:
	var b := _buf(0.62)
	var rng := _rng(8812)
	_tick(b, rng, 0.0, 1650.0, 0.75, 520.0, 0.5)                                        # the pop
	_bubble(b, 0.0, 480.0, 0.7, 0.05, 3.2)
	_noise(b, rng, 0.0, 0.06, 1500.0, 2300.0, 1.0, 0.45, 0.001, 2.4)                    # the spray
	for k in 6:    # droplets
		var at := 0.03 + 0.25 * pow(rng.randf(), 1.3)
		_bubble(b, at, rng.randf_range(800.0, 1500.0), rng.randf_range(0.1, 0.24) * exp(-at * 4.0),
				rng.randf_range(0.02, 0.04), rng.randf_range(1.5, 2.2))
	_noise(b, rng, 0.05, 0.5, 2400.0, 2900.0, 0.6, 0.13, 0.05, 1.3, 0, 30.0, 0.6)       # the fizz
	for k in 5:    # tiny bubbles in it
		var at := 0.08 + 0.38 * rng.randf()
		_tick(b, rng, at, rng.randf_range(2000.0, 2900.0), rng.randf_range(0.05, 0.1) * exp(-at * 3.0), 900.0, 0.3)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Sugarwing Seraph: a rolling pin ----------

# A heavy wooden pin tumbling through the air: a woody "whup-whup-whup" (a low whoosh pulsing as each end comes round),
# a little weight under it, and a dusting of flour puffing off as it leaves the hand.
static func _pin_throw() -> AudioStreamWAV:
	var b := _buf(0.44)
	var rng := _rng(8911)
	_noise(b, rng, 0.0, 0.42, 300.0, 600.0, 1.1, 0.8, 0.02, 1.3, 0, 7.5, 0.9, 6.0)      # whup-whup-whup
	_partial(b, 0.0, 140.0, 0.16, 6.0, 0.03, 1.0, 0.0, 7.0, 0.8)                        # the weight of it
	_tick(b, rng, 0.0, 900.0, 0.16, 500.0, 0.5)                                         # leaving the hand
	_noise(b, rng, 0.0, 0.18, 1900.0, 2400.0, 0.7, 0.12, 0.01, 2.0)                     # flour puffing off
	return _to_wav(b, THROW_LOUD)


# BONK: a hollow wooden knock (a few short wooden modes over a crack), a cartoon "bonk" dropping in pitch under it,
# a soft "poof" of flour, and the pin landing again a moment later, lighter.
static func _pin_impact() -> AudioStreamWAV:
	var b := _buf(0.8)
	var rng := _rng(8912)
	_partial(b, 0.0, 470.0, 0.6, 26.0, 0.001)                                           # the hollow knock
	_partial(b, 0.0, 1260.0, 0.26, 40.0, 0.001)
	_partial(b, 0.0, 2080.0, 0.1, 55.0, 0.001)
	_tick(b, rng, 0.0, 1100.0, 0.7, 480.0, 0.55)
	_partial(b, 0.0, 310.0, 0.45, 9.0, 0.002, 0.6, 12.0)                                # the "bonk", dropping
	_noise(b, rng, 0.012, 0.42, 900.0, 320.0, 0.8, 0.6, 0.025, 1.6, 1)                  # the flour "poof"
	_noise(b, rng, 0.012, 0.26, 1800.0, 1100.0, 0.8, 0.16, 0.02, 2.0)
	_partial(b, 0.62, 560.0, 0.2, 34.0, 0.001)                                          # landing again
	_tick(b, rng, 0.62, 1200.0, 0.22, 600.0, 0.5)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Harpist: a lyre-shaped note ----------

# Real strings, a concert harp's (Ted, Dec 29: they were made in code): a quick run up five of them that wants to resolve, and where it lands one snaps and the
# rest fall into the chord it was asking for. Three takes of each, taking turns, as nobody plays the same run twice (tools/sound_lab/choir_sounds.py).
static func _harp(what: String) -> AudioStreamRandomizer:
	var takes := AudioStreamRandomizer.new()
	takes.playback_mode = AudioStreamRandomizer.PLAYBACK_SEQUENTIAL
	takes.random_pitch = 1.0
	takes.random_volume_offset_db = 0.0
	for take in "abc":
		takes.add_stream(-1, Sfx.file("%s_harp_%s" % [what, take]))
	return takes


# ---------- Moon Priestess: a crescent moon ----------

# A glassy whoosh coming round and round as it turns, a high cool ring riding on it.
static func _moon_throw() -> AudioStreamWAV:
	var b := _buf(0.46)
	var rng := _rng(9111)
	_noise(b, rng, 0.0, 0.44, 900.0, 1900.0, 2.4, 0.6, 0.05, 1.5, 0, 7.0, 0.6, 5.5)     # the whoosh, turning
	_noise(b, rng, 0.0, 0.36, 450.0, 700.0, 0.9, 0.24, 0.05, 1.7)
	_partial(b, 0.01, 1174.7, 0.12, 7.0, 0.03, 1.0, 0.0, 5.0, 0.35)                     # the glass
	_partial(b, 0.01, 1760.0, 0.07, 8.0, 0.04, 1.0, 0.0, 6.0, 0.35)
	_partial(b, 0.02, 2349.0, 0.03, 10.0, 0.04)
	return _to_wav(b, THROW_LOUD)


# A soft low bell (struck with felt: no clang), humming on as the moon fills, a faint shimmer over it.
static func _moon_impact() -> AudioStreamWAV:
	var b := _buf(0.95)
	var rng := _rng(9112)
	_noise(b, rng, 0.0, 0.09, 420.0, 260.0, 0.9, 0.3, 0.006, 2.2, 1)                    # the felt
	for m in [[0.5, 0.3, 2.4], [1.0, 0.55, 3.0], [1.19, 0.2, 3.8], [1.5, 0.2, 4.4], [2.0, 0.3, 4.2], [2.51, 0.08, 6.5], [3.01, 0.07, 7.5]]:
		_partial(b, 0.0, 293.7 * m[0], m[1], m[2], 0.012)
		_partial(b, 0.0, 293.7 * m[0] + 1.1, m[1] * 0.35, m[2] * 1.05, 0.012, 1.0, 0.0, 0.0, 0.0, rng.randf() * TAU)
	_partial(b, 0.12, 1174.7, 0.05, 4.5, 0.1)
	_partial(b, 0.2, 1762.0, 0.03, 5.0, 0.1)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Night-shift Guardian: a paper cup of coffee ----------

# Card flapping through the air end over end, and the coffee going "glug-slosh" inside it.
static func _coffee_throw() -> AudioStreamWAV:
	var b := _buf(0.44)
	var rng := _rng(9211)
	_noise(b, rng, 0.0, 0.42, 900.0, 1500.0, 1.0, 0.5, 0.02, 1.5, 0, 8.5, 0.8, 7.0)     # the papery whoosh
	_tick(b, rng, 0.0, 1300.0, 0.2, 380.0, 0.2)                                         # card giving under his fingers
	_tick(b, rng, 0.035, 1700.0, 0.12, 500.0, 0.2)
	_noise(b, rng, 0.07, 0.16, 380.0, 620.0, 1.6, 0.4, 0.03, 1.8)                       # the slosh
	_bubble(b, 0.08, 230.0, 0.42, 0.09, 1.7)
	_bubble(b, 0.17, 320.0, 0.3, 0.07, 1.8)
	_bubble(b, 0.27, 270.0, 0.26, 0.08, 1.7)
	return _to_wav(b, THROW_LOUD)


# "Splat": a wet slap, coffee pattering down, a last glug, and then the little plastic lid landing and rattling round
# and round to a stop.
static func _coffee_impact() -> AudioStreamWAV:
	var b := _buf(0.95)
	var rng := _rng(9212)
	_noise(b, rng, 0.0, 0.13, 1300.0, 420.0, 0.8, 0.9, 0.001, 2.2, 1)                   # the slap
	_noise(b, rng, 0.004, 0.2, 1900.0, 900.0, 1.2, 0.35, 0.006, 2.2)
	_partial(b, 0.0, 150.0, 0.45, 24.0, 0.001, 0.7, 30.0)
	_tick(b, rng, 0.0, 900.0, 0.35, 420.0, 0.3)
	_bubble(b, 0.015, 300.0, 0.4, 0.07, 2.2)
	for k in 9:    # drops coming down
		var at := 0.05 + 0.3 * pow(rng.randf(), 1.2)
		_bubble(b, at, rng.randf_range(480.0, 1100.0), rng.randf_range(0.1, 0.24) * exp(-at * 3.0), rng.randf_range(0.02, 0.045), rng.randf_range(1.5, 2.2))
	_bubble(b, 0.3, 200.0, 0.2, 0.1, 1.6)                                               # the last glug
	var t := 0.5   # the lid: taps closing up as it settles
	var gap := 0.1
	var amp := 0.34
	while t < 0.88:
		_tick(b, rng, t, 1450.0, amp, 520.0, 0.5)
		_partial(b, t, 1130.0, amp * 0.3, 60.0, 0.001)
		t += gap
		gap *= 0.76
		amp *= 0.82
		if gap < 0.014:
			break
	return _to_wav(b, IMPACT_LOUD)


# ---------- Heaven's Road Captain: a motorcycle wheel ----------

# An engine: soft thumps, two to a turn and unevenly spaced (a big twin's gait), each a low thud with a bark of exhaust on
# it, `hz0` -> `hz1` -> `hz2` turns a second over `dur`.
static func _twin(b: PackedFloat32Array, rng: RandomNumberGenerator, start: float, dur: float, hz0: float, hz1: float, hz2: float, amp: float) -> void:
	var t := 0.0
	var k := 0
	while t < dur:
		var u := t / dur
		var hz := lerpf(hz0, hz1, minf(u / 0.45, 1.0)) if u < 0.45 else lerpf(hz1, hz2, (u - 0.45) / 0.55)
		var g := amp * sin(minf(u / 0.12, 1.0) * PI * 0.5) * pow(1.0 - u, 0.8)
		_partial(b, start + t, 105.0 + hz * 1.2, g * 0.42, 42.0, 0.002, 0.8, 30.0)
		_partial(b, start + t, 290.0 + hz * 3.0, g * 0.6, 60.0, 0.001, 0.85, 30.0)
		_noise(b, rng, start + t, 0.035, 620.0 + hz * 6.0, 420.0, 1.1, g * 0.8, 0.001, 2.0)
		t += (0.42 if k % 2 == 0 else 0.58) / hz
		k += 1


# "Vrum": a short blip of the throttle, up and off again.
static func _wheel_throw() -> AudioStreamWAV:
	var b := _buf(0.46)
	var rng := _rng(9311)
	_twin(b, rng, 0.0, 0.42, 17.0, 44.0, 24.0, 0.5)
	_buzz(b, rng, 0.0, 0.4, 62.0, 96.0, 0.1, 0.05, 1.4, 0.3)                           # the hum joining the thumps up
	_noise(b, rng, 0.02, 0.4, 500.0, 900.0, 0.8, 0.14, 0.06, 1.6)                      # the air it goes through
	return _to_wav(b, THROW_LOUD)


# A tyre's chirp (two short rubbery squeaks sliding down, the grip breaking), a soft burst of smoke, sparks ticking and
# the rim ringing faintly as it winds down.
static func _wheel_impact() -> AudioStreamWAV:
	var b := _buf(0.95)
	var rng := _rng(9312)
	_partial(b, 0.0, 120.0, 0.5, 26.0, 0.001, 0.7, 30.0)                                # the tyre landing
	_noise(b, rng, 0.0, 0.05, 700.0, 400.0, 0.9, 0.4, 0.001, 2.2, 1)
	for c in [[0.012, 0.15, 1180.0, 860.0, 0.3], [0.17, 0.09, 1040.0, 820.0, 0.18]]:     # the chirps
		_buzz(b, rng, c[0], c[1], c[2] * 0.5, c[3] * 0.5, c[4] * 0.35, 0.01, 0.9, 0.55)
		_noise(b, rng, c[0], c[1], c[2], c[3], 0.14, c[4] * 1.5, 0.01, 0.9)
		_partial(b, c[0], c[2], c[4] * 0.5, 9.0 / c[1] * 0.4, 0.008, c[3] / c[2], 9.0)
	_noise(b, rng, 0.08, 0.6, 1200.0, 600.0, 0.6, 0.22, 0.08, 1.7)                      # smoke
	_noise(b, rng, 0.16, 0.66, 300.0, 210.0, 1.4, 0.3, 0.04, 1.4, 0, 11.0, 0.75, 4.5)    # the wheel winding down
	_partial(b, 0.01, 1568.0, 0.05, 6.0, 0.003, 1.0, 0.0, 9.0, 0.6)                      # the rim
	_partial(b, 0.01, 2217.0, 0.03, 8.0, 0.003, 1.0, 0.0, 9.0, 0.6)
	for k in 5:
		_tick(b, rng, 0.06 + 0.4 * rng.randf(), rng.randf_range(1900.0, 2900.0), rng.randf_range(0.05, 0.1), 900.0, 0.4)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Disco Angel: a mirror ball ----------

# A plucked electric bass: a round low note with a woody snap at its front, stopped by the finger after `dur`.
static func _bass(b: PackedFloat32Array, rng: RandomNumberGenerator, start: float, hz: float, amp: float, decay: float) -> void:
	_partial(b, start, hz, amp, decay, 0.003, 0.98, 40.0)
	_partial(b, start, hz * 2.0, amp * 0.75, decay * 1.3, 0.002)
	_partial(b, start, hz * 3.0, amp * 0.42, decay * 1.9, 0.002)
	_partial(b, start, hz * 4.0, amp * 0.26, decay * 2.6, 0.001)
	_partial(b, start, hz * 6.0, amp * 0.12, decay * 4.0, 0.001)
	_tick(b, rng, start, hz * 8.0, amp * 0.22, 600.0, 0.3)


static func _hat(b: PackedFloat32Array, rng: RandomNumberGenerator, start: float, dur: float, amp: float) -> void:
	_noise(b, rng, start, dur, 3300.0, 3500.0, 0.7, amp, 0.001, 2.4)
	_tick(b, rng, start, 3100.0, amp * 0.3, 800.0, 0.1)


# Three notes of our own (D, then a pushed F and the D above it) round two hi-hats: a bar's worth of strut in under half a
# second.
static func _disco_throw() -> AudioStreamWAV:
	var b := _buf(0.48)
	var rng := _rng(9411)
	_bass(b, rng, 0.0, 73.4 * 2.0, 0.5, 15.0)
	_hat(b, rng, 0.085, 0.05, 0.3)
	_bass(b, rng, 0.17, 87.3 * 2.0, 0.4, 20.0)
	_bass(b, rng, 0.255, 146.8 * 2.0, 0.38, 14.0)
	_hat(b, rng, 0.255, 0.13, 0.34)
	return _to_wav(b, THROW_LOUD)


# One low note and a hat, and the ball coming apart: a shower of tiny glass chimes (D minor's five notes, high up, never two
# together) tinkling down and thinning out.
static func _disco_impact() -> AudioStreamWAV:
	var b := _buf(0.95)
	var rng := _rng(9412)
	_bass(b, rng, 0.0, 146.8, 0.42, 11.0)
	_hat(b, rng, 0.0, 0.09, 0.4)
	_noise(b, rng, 0.0, 0.16, 2700.0, 2100.0, 0.9, 0.4, 0.001, 2.2)                     # the break
	var notes := [1174.7, 1396.9, 1568.0, 1760.0, 2093.0, 2349.3, 2793.8]
	for k in 22:
		var at := 0.01 + 0.036 * k + rng.randf_range(0.0, 0.014)
		var hz: float = notes[rng.randi() % notes.size()]
		var amp := 0.2 * exp(-at * 2.6) * rng.randf_range(0.6, 1.0)
		_partial(b, at, hz, amp, 15.0, 0.001)
		_partial(b, at, hz * 1.51, amp * 0.25, 26.0, 0.001)
		_tick(b, rng, at, hz, amp * 0.35, 900.0, 0.2)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Snow Angel: a snowball ----------

# A soft muffled whoosh, a mitten letting go.
static func _snow_throw() -> AudioStreamWAV:
	var b := _buf(0.4)
	var rng := _rng(9511)
	_noise(b, rng, 0.0, 0.38, 420.0, 850.0, 0.9, 0.7, 0.06, 1.7)
	_noise(b, rng, 0.0, 0.09, 900.0, 600.0, 0.8, 0.22, 0.008, 2.0, 1)                   # the mitten
	_noise(b, rng, 0.08, 0.3, 1700.0, 2100.0, 0.7, 0.08, 0.05, 1.6)                     # powder coming off
	return _to_wav(b, THROW_LOUD)


# "Crumf": packed snow giving way (a rush of tiny crunches, thick at first, thinning), a soft deep poof under it, powder
# sifting down.
static func _snow_impact() -> AudioStreamWAV:
	var b := _buf(0.72)
	var rng := _rng(9512)
	_noise(b, rng, 0.0, 0.24, 480.0, 210.0, 0.8, 0.8, 0.004, 1.9, 1)                    # the poof
	_partial(b, 0.0, 130.0, 0.34, 22.0, 0.002, 0.75, 24.0)
	for k in 26:    # the crunch
		var at := 0.17 * pow(rng.randf(), 1.5)
		_noise(b, rng, at, rng.randf_range(0.006, 0.016), rng.randf_range(1100.0, 2600.0), 1200.0, 1.3, rng.randf_range(0.35, 0.8) * exp(-at * 7.0), 0.001, 1.6)
	_noise(b, rng, 0.05, 0.6, 1900.0, 1300.0, 0.6, 0.13, 0.06, 1.8)                     # powder sifting down
	for k in 6:
		_tick(b, rng, 0.2 + 0.35 * rng.randf(), rng.randf_range(1000.0, 1800.0), rng.randf_range(0.04, 0.08), 700.0, 0.2)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Master Crafter: a block of wired stone ----------

# A small stone leaving the hand ("tok"), a switch closing in it, and two low notes a fifth apart as it comes alive, over a soft hum
# climbing with them.
static func _circuit_throw() -> AudioStreamWAV:
	var b := _buf(0.44)
	var rng := _rng(9611)
	_partial(b, 0.0, 205.0, 0.42, 34.0, 0.001, 0.8, 30.0)                               # the stone
	_partial(b, 0.0, 560.0, 0.16, 60.0, 0.001)
	_noise(b, rng, 0.0, 0.05, 900.0, 500.0, 1.0, 0.35, 0.001, 2.2)
	_tick(b, rng, 0.055, 1500.0, 0.2, 700.0, 0.5)                                       # the switch
	_tick(b, rng, 0.072, 1150.0, 0.13, 800.0, 0.5)
	_buzz(b, rng, 0.05, 0.36, 110.0, 165.0, 0.09, 0.05, 1.5, 0.15)                      # the hum
	for v in [[0.06, 220.0], [0.14, 330.0]]:
		_partial(b, v[0], v[1], 0.3, 13.0, 0.006)
		_partial(b, v[0], v[1] * 2.0, 0.12, 18.0, 0.005)
		_partial(b, v[0], v[1] * 3.0, 0.05, 24.0, 0.004)
	_noise(b, rng, 0.04, 0.34, 520.0, 820.0, 0.8, 0.16, 0.08, 1.6)                      # the air it goes through
	return _to_wav(b, THROW_LOUD)


# Stone landing and breaking: a deep knock and chips skittering off; then the lines on the ground coming on one after another
# (a switch and a soft note each, spreading out from the first), and the hum running down as they go dark.
static func _circuit_impact() -> AudioStreamWAV:
	var b := _buf(1.0)
	var rng := _rng(9612)
	_partial(b, 0.0, 124.0, 0.62, 24.0, 0.001, 0.72, 28.0)                              # the knock
	_partial(b, 0.0, 318.0, 0.24, 44.0, 0.001, 0.9, 20.0)
	_noise(b, rng, 0.0, 0.09, 760.0, 380.0, 0.9, 0.6, 0.001, 2.2, 1)
	for k in 9:    # chips
		var at := 0.03 + 0.36 * pow(rng.randf(), 1.4)
		var amp := 0.3 * exp(-at * 5.0) * rng.randf_range(0.6, 1.0)
		_noise(b, rng, at, rng.randf_range(0.008, 0.018), rng.randf_range(1200.0, 2400.0), 1300.0, 1.4, amp, 0.001, 1.8)
		_partial(b, at, rng.randf_range(820.0, 1350.0), amp * 0.24, 95.0, 0.001)
	var notes := [220.0, 330.0, 293.7, 440.0, 392.0]
	for k in notes.size():    # the lines coming on
		var at := 0.07 + 0.062 * k
		var amp := 0.24 * exp(-at * 1.2)
		_tick(b, rng, at, 1300.0 + 130.0 * k, amp * 0.5, 800.0, 0.5)
		_partial(b, at, notes[k], amp, 7.0, 0.008)
		_partial(b, at, notes[k] * 2.0, amp * 0.4, 10.0, 0.006)
		_partial(b, at, notes[k] * 3.0, amp * 0.14, 14.0, 0.005)
	_buzz(b, rng, 0.06, 0.86, 116.0, 70.0, 0.085, 0.12, 1.5, 0.15)                      # the hum running down
	return _to_wav(b, IMPACT_LOUD)


# ---------- The Oddest Cadet: a note of light ----------

# One key of an old analog synthesizer: two oscillators a hair apart (`mellow` 0 all sawtooth .. 1 all triangle) and a soft one an
# octave down, through a low-pass filter that starts open at `f0` and falls shut to `f1` (`sweep`: how fast, 1/s), `reso`: how much
# the filter sings along (0..1). The note dies away at `decay` (1/s).
static func _key(b: PackedFloat32Array, start: float, dur: float, hz: float, amp: float, decay: float, f0: float, f1: float,
		sweep: float, reso: float, mellow := 0.0, attack := 0.004) -> void:
	var n := b.size()
	var i0 := int(start * RATE)
	var len_n := mini(n - i0, int(dur * RATE))
	var ph := [0.13, 0.61]
	var sub := 0.0
	var lo := 0.0
	var band := 0.0
	var damp := lerpf(1.4, 0.35, reso)
	for j in len_n:
		var t := float(j) / RATE
		var src := 0.0
		for v in 2:
			var dt := hz * (1.0035 if v == 0 else 0.9965) / RATE
			var p: float = ph[v] + dt
			p -= floorf(p)
			ph[v] = p
			var saw := 2.0 * p - 1.0   # (polyBLEP, as _choir's)
			if p < dt:
				var x := p / dt
				saw -= x + x - x * x - 1.0
			elif p > 1.0 - dt:
				var x := (p - 1.0) / dt
				saw -= x * x + x + x + 1.0
			src += lerpf(saw, 1.0 - 4.0 * absf(p - 0.5), mellow) * 0.5
		sub += TAU * hz * 0.5 / RATE
		src += sin(sub) * 0.35
		var f := _svf_f(f1 + (f0 - f1) * exp(-t * sweep))
		band += f * (src - lo - damp * band)
		lo += f * band
		var out := minf(float(len_n - j) / (RATE * 0.03), 1.0)
		b[i0 + j] += lo * amp * sin(minf(t / attack, 1.0) * PI * 0.5) * exp(-t * decay) * out


# A warm pluck: one low key, its filter snapping shut ("byow"), a quiet fifth above it, a breath of the air it goes through.
static func _synth_throw() -> AudioStreamWAV:
	var b := _buf(0.44)
	var rng := _rng(9711)
	_key(b, 0.0, 0.42, 196.0, 0.5, 8.5, 3000.0, 260.0, 17.0, 0.75)
	_key(b, 0.03, 0.36, 293.7, 0.2, 11.0, 2400.0, 320.0, 20.0, 0.55)
	_noise(b, rng, 0.0, 0.34, 520.0, 1000.0, 0.8, 0.12, 0.05, 1.7)
	return _to_wav(b, THROW_LOUD)


# Three soft keys going up (a second, then a fourth above that: ours, no tune), each ringing on under the next, the filter
# opening gently with each; the last keeps a faint slow echo.
static func _synth_impact() -> AudioStreamWAV:
	var b := _buf(0.86)
	var rng := _rng(9712)
	_partial(b, 0.0, 98.0, 0.3, 20.0, 0.004, 0.8, 24.0)                                 # (where it lands: hardly a thud)
	_noise(b, rng, 0.0, 0.1, 700.0, 420.0, 0.9, 0.2, 0.006, 2.0, 1)
	var notes := [329.6, 370.0, 493.9]
	for k in 3:
		var at := 0.115 * k
		_key(b, at, 0.62, notes[k], 0.36 + 0.03 * k, 8.4 - 2.0 * k, 1300.0 + 300.0 * k, 520.0, 6.0, 0.3, 0.75, 0.014)
	_key(b, 0.46, 0.4, notes[2], 0.1, 7.0, 1000.0, 480.0, 6.0, 0.2, 0.9, 0.02)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Blessed Djinn (Dec 31) ----------

# An arc catching: a breath of air, then uneven crackle, a low hum under it.
static func _arc_throw() -> AudioStreamWAV:
	var b := _buf(0.42)
	var rng := _rng(9811)
	_noise(b, rng, 0.0, 0.34, 420.0, 900.0, 0.8, 0.22, 0.04, 1.8)
	_partial(b, 0.02, 118.0, 0.16, 9.0, 0.03)
	var at := 0.03
	while at < 0.34:
		_noise(b, rng, at, rng.randf_range(0.008, 0.022), rng.randf_range(1300.0, 2600.0), rng.randf_range(900.0, 1700.0), 1.1, rng.randf_range(0.12, 0.38), 0.001, 2.4)
		at += rng.randf_range(0.012, 0.038)
	return _to_wav(b, THROW_LOUD)


# Hot metal set down: a dull clank of two bars that don't quite agree, and a sizzle dying away.
static func _arc_impact() -> AudioStreamWAV:
	var b := _buf(0.72)
	var rng := _rng(9812)
	for p in [[212.0, 0.34, 15.0], [571.0, 0.22, 12.0], [1173.0, 0.14, 15.0], [1891.0, 0.07, 21.0]]:
		_partial(b, 0.0, p[0], p[1], p[2], 0.002)
		_partial(b, 0.011, p[0] * 1.037, p[1] * 0.5, p[2] * 1.2, 0.002)
	_noise(b, rng, 0.0, 0.05, 900.0, 500.0, 0.8, 0.4, 0.002, 2.2)
	var at := 0.05
	while at < 0.6:
		_noise(b, rng, at, rng.randf_range(0.006, 0.02), rng.randf_range(1500.0, 2800.0), rng.randf_range(1100.0, 1900.0), 1.0, rng.randf_range(0.05, 0.2) * (1.0 - at / 0.66), 0.001, 2.2)
		at += rng.randf_range(0.01, 0.03) * (1.0 + at * 2.0)
	return _to_wav(b, IMPACT_LOUD)


# ---------- Valkyrie (Dec 31) ----------

# The string let go: a low wooden thump and a twang that settles, the bolt's fork humming as it leaves.
static func _sing_throw() -> AudioStreamWAV:
	var b := _buf(0.44)
	var rng := _rng(9821)
	_noise(b, rng, 0.0, 0.05, 420.0, 240.0, 1.0, 0.5, 0.002, 2.0)
	for p in [[147.0, 0.42, 11.0], [295.5, 0.26, 13.0], [444.0, 0.15, 17.0], [743.0, 0.07, 24.0]]:
		_partial(b, 0.004, p[0], p[1], p[2], 0.003)
	_noise(b, rng, 0.02, 0.3, 600.0, 1100.0, 0.8, 0.14, 0.05, 1.8)
	_partial(b, 0.04, 587.3, 0.08, 6.0, 0.05)
	return _to_wav(b, THROW_LOUD)


# A short chord sung where it lands, the fork ringing through it.
static func _sing_impact() -> AudioStreamWAV:
	var b := _buf(0.9)
	var rng := _rng(9822)
	_noise(b, rng, 0.0, 0.05, 700.0, 380.0, 0.9, 0.3, 0.002, 2.0)
	_choir(b, rng, 0.02, 0.8, [293.7, 440.0, 587.3], 0.8, 0.07, 2.2, 4.2, 0.1)
	_partial(b, 0.0, 587.3, 0.16, 4.5, 0.004)
	_partial(b, 0.0, 1480.0, 0.05, 12.0, 0.003)
	return _to_wav(b, IMPACT_LOUD)
