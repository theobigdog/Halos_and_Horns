# The band's music (Ted, Nov 29: "toggleable musical instruments... They would all play the same songs at the
# same time, so if multiple demons were instruments, everything is still on beat and in-tune together... Each
# song would only play the component of the music that corresponds to the instrument/prop that the demon is").
#
# Every song is written here as note patterns, one PART per instrument, and each instrument's part is
# synthesized in code into its own "stem" (no samples, all original, like music.gd). A stem is rendered once,
# in a background thread, and kept in user://band_cache/ (bump VERSION after changing a song or a sound).
#
# Staying together needs no network at all: the song and the place in it come from the wall clock.
#     song     = floor(unix time / SONG_SLOT) mod the number of songs
#     position = unix time mod SONG_LENGTH
# Every song is exactly SONG_LENGTH long (a whole number of bars at its own tempo) and a slot is a whole number
# of loops, so any instrument switched on at any moment, on any screen, drops in on the beat (band_player.gd).
#
# How a part is written ("bars": one string per bar, repeated in order to fill the song; "over": {bar: string}
# replaces single bars; "res": tokens per beat):
#   c4 f#3 bb2   a note            -  keep holding      .  rest       ! on the end: accent    ' : soft
#   1 3 5 7 8    the bar's chord by degree, from "lo" up (8: the root an octave up; 5_ an octave down, 5^ up)
#   x            the whole chord, close voiced from "clo" up
#   a b c d      one note of that voicing, lowest first (d of a triad: the lowest again, an octave up)
#   drums        s snare, g ghost note, r roll (hold it with -);  k kick, c crash, h choked cymbal;
#                t tambourine hit, j jingle.  k+c: both at once.
extends RefCounted

const RATE := 22050
const VERSION := 3                    # bump after changing any song or instrument
const CACHE_DIR := "user://band_cache"
const SONG_LENGTH := 32.0             # s: every song, exactly
const SLOT_LOOPS := 4                 # times a song goes round before the band moves on (first guess)
const SONG_SLOT := SONG_LENGTH * SLOT_LOOPS
const FRAMES := 705600                # SONG_LENGTH * RATE
const TOLERANCE := 0.04               # s an instrument may be off the clock before it is put right
const TABLE := 1024

const INSTRUMENTS := ["bass", "guitar", "violin", "trumpet", "tuba", "accordion", "organ", "xylophone", "snare",
		"bassdrum", "tambourine", "synth"]
const PERCUSSION := ["snare", "bassdrum", "tambourine"]
# How loud each stem's loudest moment is (first guesses: nobody has heard these yet).
const PEAK := {"bass": 0.7, "guitar": 0.66, "violin": 0.5, "trumpet": 0.45, "tuba": 0.55, "accordion": 0.7,
		"organ": 0.42, "xylophone": 0.62, "snare": 0.7, "bassdrum": 0.85, "tambourine": 0.62, "synth": 0.5}

const NOTE := {"c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11}
const QUALITY := {"": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "m7": [0, 3, 7, 10], "dim": [0, 3, 6, 9],
		"6": [0, 4, 7, 9], "m6": [0, 3, 7, 9]}

static var SONGS: Array = _songs()

static var auto := DisplayServer.get_name() != "headless"   # (tests and servers: nothing to hear, render nothing)
static var _stems := {}       # "inst:song" -> AudioStreamWAV
static var _queue: Array = []
static var _queued := {}
static var _lock := Mutex.new()
static var _working := false
static var _stop := false
static var _hooked := false
static var _onsets := {}


# ---------------------------------------------------------------- the clock

static func now() -> float:
	return Time.get_unix_time_from_system()


static func song_at(t: float) -> int:
	return int(floorf(t / SONG_SLOT)) % SONGS.size()


static func pos_at(t: float) -> float:
	return fposmod(t, SONG_LENGTH)


# How far a player at `have` is from where it should be (`want`), the short way round the loop.
static func drift(have: float, want: float) -> float:
	return fposmod(have - want + SONG_LENGTH * 0.5, SONG_LENGTH) - SONG_LENGTH * 0.5


# ---------------------------------------------------------------- stems: made in the background, cached

# This instrument is about (a prop of it was built): get its stems ready, the song playing now first.
static func want(inst: String) -> void:
	if not auto or not inst in INSTRUMENTS:
		return
	var first := song_at(now())
	_lock.lock()
	for k in SONGS.size():
		var s := (first + k) % SONGS.size()
		var key := "%s:%d" % [inst, s]
		if _stems.has(key) or _queued.has(key):
			continue
		_queued[key] = true
		if k == 0:
			_queue.push_front([inst, s])
		else:
			_queue.append([inst, s])
	var start := not _working and not _queue.is_empty()
	if start:
		_working = true
	_lock.unlock()
	if start:
		_hook_quit()
		preload("res://scripts/bg_tasks.gd").add(_work, "band stems")


# The stem if it is ready (null until then: the instrument simply comes in when it is).
static func stem(inst: String, song: int) -> AudioStreamWAV:
	_lock.lock()
	var w: AudioStreamWAV = _stems.get("%s:%d" % [inst, song])
	_lock.unlock()
	return w


static func put(inst: String, song: int, wav: AudioStreamWAV) -> void:
	_lock.lock()
	_stems["%s:%d" % [inst, song]] = wav
	_lock.unlock()


# One thread works through the queue (a whole band is 44 stems: never more than one at a time).
static func _work() -> void:
	while true:
		_lock.lock()
		if _queue.is_empty() or _stop:
			_working = false
			_lock.unlock()
			return
		var job: Array = _queue.pop_front()
		_lock.unlock()
		var inst: String = job[0]
		var song: int = job[1]
		var wav := _load_cache(inst, song)
		if wav == null:
			wav = render(inst, song)
			if wav != null and not _stop:
				_save_cache(inst, song, wav)
		_lock.lock()
		if wav != null:
			_stems["%s:%d" % [inst, song]] = wav
		_queued.erase("%s:%d" % [inst, song])
		_lock.unlock()


# Quitting must not wait for a half-made stem: a node under the root says when the tree is going.
static func _hook_quit() -> void:
	if _hooked:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_hooked = true
	var n := Node.new()
	n.name = "BandMusicQuit"
	n.tree_exiting.connect(_quit)
	tree.root.add_child.call_deferred(n)


static func _quit() -> void:
	_stop = true


static func cache_path(inst: String, song: int) -> String:
	return "%s/%s_%s_v%d.wav" % [CACHE_DIR, SONGS[song]["id"], inst, VERSION]


static func _load_cache(inst: String, song: int) -> AudioStreamWAV:
	var path := cache_path(inst, song)
	if not FileAccess.file_exists(path):
		return null
	var wav := AudioStreamWAV.load_from_file(path)
	if wav == null or wav.stereo or wav.data.size() != FRAMES * 2:
		return null
	_set_loop(wav)
	return wav


static func _save_cache(inst: String, song: int, wav: AudioStreamWAV) -> void:
	DirAccess.make_dir_recursive_absolute(CACHE_DIR)
	wav.save_to_wav(cache_path(inst, song))


static func _set_loop(wav: AudioStreamWAV) -> void:
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = FRAMES


# ---------------------------------------------------------------- reading a part

static func has_part(song: int, inst: String) -> bool:
	return (SONGS[song]["parts"] as Dictionary).has(inst)


static func step_seconds(song: int) -> float:
	var s: Dictionary = SONGS[song]
	return 60.0 / float(s["bpm"]) / float(s["steps"])


# Seconds one song lasts as written (bars x beats at its tempo): must come to SONG_LENGTH.
static func written_length(song: int) -> float:
	var s: Dictionary = SONGS[song]
	return float(s["bars"]) * float(s["beats"]) * 60.0 / float(s["bpm"])


# [[start s, length s, [midi notes or drum letters], loudness 0..1], ...] in time order.
static func events(song: int, inst: String) -> Array:
	var s: Dictionary = SONGS[song]
	var part: Dictionary = (s["parts"] as Dictionary).get(inst, {})
	var out := []
	if part.is_empty():
		return out
	var drums := inst in PERCUSSION
	var beats: int = s["beats"]
	var res: int = part.get("res", s["steps"])
	var per_bar := beats * res
	var tok_sec := 60.0 / float(s["bpm"]) / res
	var src: Array = part["bars"]
	var over: Dictionary = part.get("over", {})
	var lo: int = part.get("lo", 36)
	var clo: int = part.get("clo", 55)
	var chords: Array = s["chords"]
	var last := -1
	for b in int(s["bars"]):
		var line: String = over.get(b, src[b % src.size()])
		var tokens := line.split(" ", false)
		var names := (chords[b % chords.size()] as String).split("/")
		for i in per_bar:
			var tok: String = tokens[i] if i < tokens.size() else "."
			if tok == "-":
				if last >= 0:
					out[last][1] += tok_sec
				continue
			if tok == ".":
				last = -1
				continue
			var vel := 0.75
			if tok.ends_with("!"):
				vel = 1.0
				tok = tok.left(-1)
			elif tok.ends_with("'"):
				vel = 0.5
				tok = tok.left(-1)
			var pitches := []
			if drums:
				for d in tok.split("+", false):
					pitches.append(d)
			else:
				var ch := _chord(names[mini(i * names.size() / per_bar, names.size() - 1)])
				for p in tok.split("+", false):
					pitches.append_array(_pitches(p, ch, lo, clo))
			out.append([(b * per_bar + i) * tok_sec, tok_sec, pitches, vel])
			last = out.size() - 1
	return _busier(out, s, part) if part.get("busy", false) else out


# (Ted, Dec 1: "The number of notes per second... is just a little too slow. Sometimes, it's hard to even tell that
# the instrument is playing.") A "busy" part is written as its tune, and played in the fiddler's shuffle: a note
# of any length is struck again on the way, long, short, short, the last stroke of every other group going to the
# chord's nearest note below. A note with a rest after it is played on into the rest.
static func _busier(evs: Array, s: Dictionary, part: Dictionary) -> Array:
	var beat := 60.0 / float(s["bpm"])
	var sub := beat / (3.0 if int(s["steps"]) == 3 else 2.0)
	var bar := beat * int(s["beats"])
	var chords: Array = s["chords"]
	var out := []
	for i in evs.size():
		var e: Array = evs[i]
		var start: float = e[0]
		var next: float = evs[i + 1][0] if i + 1 < evs.size() else SONG_LENGTH
		var dur := maxf(float(e[1]), minf(next - start, sub * 4.0))
		var n := int(roundf(dur / sub))
		if n < 2:
			out.append(e)
			continue
		var at := 0
		var k := 0
		while at < n:
			var long: int = [2, 1, 1][k % 3]
			if int(s["steps"]) == 3:
				long = [2, 1][k % 2]
			long = mini(long, n - at)
			var t := start + at * sub
			var pitches: Array = (e[2] as Array).duplicate()
			if k % 6 == 5 and not part.get("plain", false):
				var b := int(t / bar + 0.0001)
				var names := (chords[b % chords.size()] as String).split("/")
				var ch := _chord(names[mini(int((t - b * bar) / bar * names.size()), names.size() - 1)])
				for j in pitches.size():
					for down in range(1, 8):
						if posmod(int(pitches[j]) - down - int(ch[0]), 12) in ch[1]:
							pitches[j] = int(pitches[j]) - down
							break
			out.append([t, sub * long, pitches, float(e[3]) * (1.0 if k == 0 else 0.8)])
			at += long
			k += 1
	return out


static func _chord(chord_name: String) -> Array:
	var pc: int = NOTE.get(chord_name.left(1).to_lower(), 0)
	var i := 1
	if chord_name.length() > 1 and chord_name[1] == "#":
		pc += 1
		i = 2
	elif chord_name.length() > 1 and chord_name[1] == "b":
		pc -= 1
		i = 2
	return [posmod(pc, 12), QUALITY.get(chord_name.substr(i), [0, 4, 7])]


# The chord's notes, each the lowest at or above `lo`, lowest first.
static func voiced(ch: Array, lo: int) -> Array:
	var out := []
	for iv: int in ch[1]:
		out.append(lo + posmod(int(ch[0]) + iv - lo, 12))
	out.sort()
	return out


static func midi(tok: String) -> int:
	var pc: int = NOTE.get(tok.left(1), 0)
	var i := 1
	if tok.length() > 2 and tok[1] == "#":
		pc += 1
		i = 2
	elif tok.length() > 2 and tok[1] == "b":
		pc -= 1
		i = 2
	return 12 * (int(tok.substr(i)) + 1) + pc


static func _pitches(tok: String, ch: Array, lo: int, clo: int) -> Array:
	var shift := 0
	if tok.ends_with("_"):
		shift = -12
		tok = tok.left(-1)
	elif tok.ends_with("^"):
		shift = 12
		tok = tok.left(-1)
	var iv: Array = ch[1]
	var root := lo + posmod(int(ch[0]) - lo, 12)
	match tok:
		"x":
			var v := voiced(ch, clo)
			return v.map(func(m): return m + shift)
		"1": return [root + shift]
		"3": return [root + int(iv[1]) + shift]
		"5": return [root + int(iv[2]) + shift]
		"7": return [root + (int(iv[3]) if iv.size() > 3 else 12) + shift]
		"8": return [root + 12 + shift]
		"a", "b", "c", "d":
			var v := voiced(ch, clo)
			var k := "abcd".find(tok)
			return [int(v[k % v.size()]) + 12 * (k / v.size()) + shift]
	return [midi(tok) + shift]


# When this instrument strikes a note in this song: [[time s, voice], ...] (voice 1: a bass drum's cymbal).
# The props move to these (band_player.gd). Main thread only.
static func onsets(song: int, inst: String) -> Array:
	var key := "%s:%d" % [inst, song]
	if not _onsets.has(key):
		var out := []
		for e: Array in events(song, inst):
			var t: float = e[0]
			var names: Array = e[2]
			if "r" in names:
				var k := 0
				while k * 0.09 < float(e[1]):
					out.append([t + k * 0.09, 0])
					k += 1
				continue
			var voices := {}
			for p in names:
				voices[1 if (p is String and (p == "c" or p == "h")) else 0] = true
			for v: int in voices:
				out.append([t, v])
		_onsets[key] = out
	return _onsets[key]


# ---------------------------------------------------------------- the synthesizer

# One instrument's part of one song as a mono looping stem, exactly FRAMES long (tails that run past the end
# wrap round to the start, so the loop is seamless). Pure maths: any thread. Null if the game is quitting.
static func render(inst: String, song: int) -> AudioStreamWAV:
	var buf := render_buffer(inst, song)
	if buf.is_empty():
		return null
	var data := PackedByteArray()
	data.resize(FRAMES * 2)
	for i in FRAMES:
		data.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	_set_loop(wav)
	return wav


static func render_buffer(inst: String, song: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(FRAMES)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%d" % [inst, song])
	var tables := {"rng": rng}
	if inst == "synth" and not _synth(song, out, tables):
		return PackedFloat32Array()
	for e: Array in (events(song, inst) if inst != "synth" else []):
		if _stop:
			return PackedFloat32Array()
		var start := int(round(float(e[0]) * RATE))
		var dur: float = e[1]
		var vel: float = e[3]
		var names: Array = e[2]
		var k := 0
		for p in names:
			if p is String and p == "r":   # a roll: quick soft strokes swelling for as long as it is held
				var strokes := maxi(2, int(dur / 0.043))
				for j in strokes:
					_add(out, _snare(vel * lerpf(0.3, 0.62, float(j) / strokes), false, rng), start + int(j * dur / strokes * RATE))
				continue
			var note: PackedFloat32Array
			if p is String:
				note = _drum(p, vel, rng, tables)
			else:
				note = _note(inst, int(p), dur, vel / sqrt(float(names.size())), tables)
			# (a guitar's chord is strummed: each string a moment after the last)
			_add(out, note, start + (int(k * 0.013 * RATE) if inst == "guitar" else 0))
			k += 1
	_body(inst, out)
	var peak := 0.0
	for i in FRAMES:
		peak = maxf(peak, absf(out[i]))
	if peak > 0.0:
		var gain: float = float(PEAK.get(inst, 0.6)) / peak
		for i in FRAMES:
			out[i] *= gain
	return out


# The instrument's own body, which every note it plays is heard through: resonances [Hz, how sharp, dB]. A note's
# vibrato rides up and down these, so its colour shimmers as a real fiddle's does. (Ted, Dec 1: "The violin sounds
# more like a clarinet", "The trumpet sounds way too much just like synth, no brass sound at all".)
const BODY := {
	"violin": [[275.0, 8.0, 7.0], [460.0, 7.0, 9.0], [540.0, 9.0, 6.0], [760.0, 5.0, -7.0], [1100.0, 5.0, 5.0], [1600.0, 4.0, -6.0], [2500.0, 2.2, 7.0], [4600.0, 1.4, -4.0]],
	"trumpet": [[500.0, 1.4, -3.0], [1250.0, 2.0, 7.0], [2300.0, 2.5, 6.0], [4600.0, 1.5, 3.0]],
}


static func _body(inst: String, out: PackedFloat32Array) -> void:
	for r: Array in BODY.get(inst, []):
		if _stop:
			return
		# (a peaking filter: Bristow-Johnson's)
		var w := TAU * float(r[0]) / RATE
		var amp := pow(10.0, float(r[2]) / 40.0)
		var al := sin(w) / (2.0 * float(r[1]))
		var a0 := 1.0 + al / amp
		var b0 := (1.0 + al * amp) / a0
		var b1 := -2.0 * cos(w) / a0
		var b2 := (1.0 - al * amp) / a0
		var a2 := (1.0 - al / amp) / a0
		var x1 := 0.0
		var x2 := 0.0
		var y1 := 0.0
		var y2 := 0.0
		for i in range(FRAMES - 3000, FRAMES):   # (run in on the end of the loop, so the seam does not click)
			var x := out[i]
			var y := b0 * x + b1 * (x1 - y1) + b2 * x2 - a2 * y2
			x2 = x1
			x1 = x
			y2 = y1
			y1 = y
		for i in FRAMES:
			var x := out[i]
			var y := b0 * x + b1 * (x1 - y1) + b2 * x2 - a2 * y2
			x2 = x1
			x1 = x
			y2 = y1
			y1 = y
			out[i] = y


static func _add(out: PackedFloat32Array, note: PackedFloat32Array, start: int) -> void:
	var k := start % FRAMES
	for j in note.size():
		out[k] += note[j]
		k += 1
		if k >= FRAMES:
			k = 0


static func hz_of(m: int) -> float:
	return 440.0 * pow(2.0, (m - 69) / 12.0)


# How loud harmonic n of a note at hz is, for an instrument's bright (struck, blown hard) and mellow sound.
static func _harm(inst: String, n: int, hz: float, bright: bool) -> float:
	var f := n * hz
	match inst:
		"bass":
			return (1.0 / n if n <= 12 else 0.0) if bright else ([1.0, 0.3, 0.08][n - 1] if n <= 3 else 0.0)
		"guitar":   # (plucked a fifth of the way along: every fifth harmonic is missing)
			return (absf(sin(n * PI * 0.19)) / pow(n, 0.8) if n <= 22 else 0.0) if bright else ([1.0, 0.45, 0.15, 0.05][n - 1] if n <= 4 else 0.0)
		"violin":   # (a bowed string's sawtooth through the body's two resonances)
			var body := 1.0 + 1.2 * exp(-pow((f - 2600.0) / 700.0, 2.0)) + 0.7 * exp(-pow((f - 480.0) / 150.0, 2.0))
			return (body / n) if bright else (body / pow(n, 1.7))
		"trumpet":
			var bell := 1.0 + exp(-pow((f - 1300.0) / 600.0, 2.0))
			return (bell / pow(n, 0.6)) if bright else (bell / pow(n, 1.6))
		"tuba":
			var bell := 1.0 + 0.8 * exp(-pow((f - 320.0) / 160.0, 2.0))
			return ((bell / pow(n, 1.1)) if bright else (bell / pow(n, 2.1))) if n <= 16 else 0.0
		"accordion":   # (a reed: buzzy, the odd harmonics stronger)
			return (1.25 if n % 2 == 1 else 0.8) / pow(n, 0.75 if bright else 1.3)
		"organ":   # (an 8 foot pipe with a 4 and a 2 drawn)
			return [1.0, 0.55, 0.3, 0.24, 0.08, 0.12, 0.03, 0.07][n - 1] if n <= 8 else 0.0
	return 1.0 / n


# One cycle of harmonics that fit under the top of what the stem can carry.
static func _table(inst: String, hz: float, bright: bool) -> PackedFloat32Array:
	var t := PackedFloat32Array()
	t.resize(TABLE)
	var top := mini(int(9500.0 / hz), 28)
	for n in range(1, maxi(top, 1) + 1):
		var a := _harm(inst, n, hz, bright)
		if a <= 0.0001:
			continue
		var ph := n * 0.7   # (not all in step: a gentler peak)
		for i in TABLE:
			t[i] += a * sin(TAU * n * i / TABLE + ph)
	var peak := 0.0001
	for i in TABLE:
		peak = maxf(peak, absf(t[i]))
	for i in TABLE:
		t[i] /= peak
	return t


const VOICE := {
	# att: s to full; tau: s it dies away in (0: held); sus: what a dying note settles to; rel: s to let go;
	# b0 -> b1 in bt s: how bright (0 mellow .. 1 bright) at the start and settled; hold: share of the written
	# length it sounds; ring: it sounds at least this long (a plucked string is not cut short)
	"bass": {"att": 0.004, "tau": 0.42, "rel": 0.08, "b0": 1.0, "b1": 0.04, "bt": 0.11, "hold": 0.95, "ring": 0.55},
	"guitar": {"att": 0.003, "tau": 0.45, "rel": 0.1, "b0": 1.0, "b1": 0.08, "bt": 0.17, "hold": 1.0, "ring": 0.5},
	"violin": {"att": 0.055, "rel": 0.09, "b0": 0.45, "b1": 1.0, "bt": 0.07, "hold": 0.96, "vib": 0.006, "vib_hz": 5.6, "vib_delay": 0.16},
	"trumpet": {"att": 0.028, "tau": 0.5, "sus": 0.78, "rel": 0.06, "b0": 1.0, "b1": 0.5, "bt": 0.14, "hold": 0.88, "vib": 0.004, "vib_hz": 5.2, "vib_delay": 0.3},
	"tuba": {"att": 0.045, "tau": 0.5, "sus": 0.72, "rel": 0.09, "b0": 0.9, "b1": 0.3, "bt": 0.12, "hold": 0.85},
	"accordion": {"att": 0.035, "rel": 0.07, "b0": 0.85, "b1": 0.7, "bt": 0.2, "hold": 0.82, "detune": 0.0035},
	"organ": {"att": 0.03, "rel": 0.12, "b0": 1.0, "b1": 1.0, "bt": 0.1, "hold": 0.97},
}


static func _note(inst: String, m: int, dur: float, vel: float, tables: Dictionary) -> PackedFloat32Array:
	var hz := hz_of(m)
	if inst == "xylophone":
		return _mallet(hz, vel)
	if inst == "violin":
		return _bowed(m, hz, dur, vel, tables)
	if inst == "trumpet":
		return _blown(hz, dur, vel, tables["rng"])
	var p: Dictionary = VOICE.get(inst, VOICE["organ"])
	for bright: bool in [true, false]:
		var key := "%d%s" % [m, "b" if bright else "m"]
		if not tables.has(key):
			tables[key] = _table(inst, hz, bright)
	var a: PackedFloat32Array = tables["%db" % m]
	var b: PackedFloat32Array = tables["%dm" % m]
	var att: float = p.get("att", 0.005)
	var tau: float = p.get("tau", 0.0)
	var sus: float = p.get("sus", 0.0)
	var rel: float = p.get("rel", 0.05)
	var b0: float = p.get("b0", 1.0)
	var b1: float = p.get("b1", 0.3)
	var vib: float = p.get("vib", 0.0)
	var vhz: float = p.get("vib_hz", 5.5)
	var vdel: float = p.get("vib_delay", 0.15)
	var det: float = p.get("detune", 0.0)
	var secs := maxf(dur * float(p.get("hold", 0.9)), float(p.get("ring", 0.0)))
	var held := int(secs * RATE)
	var n := held + int(rel * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var inc := hz / RATE
	var ph := 0.0
	var ph2 := 0.37
	var att_n := maxf(att * RATE, 1.0)
	var rel_n := maxf(rel * RATE, 1.0)
	var die := 1.0
	var die_k := exp(-1.0 / (tau * RATE)) if tau > 0.0 else 1.0
	var br := b0 - b1
	var br_k := exp(-1.0 / (float(p.get("bt", 0.1)) * RATE))
	var chiff := 0.0
	var lcg := m * 7919
	for i in n:
		var env := minf(i / att_n, 1.0)
		if tau > 0.0:
			die *= die_k
			env *= sus + (1.0 - sus) * die
		if i > held:
			env *= 1.0 - (i - held) / rel_n
		br *= br_k
		var f := inc
		if vib > 0.0:
			var t := float(i) / RATE - vdel
			if t > 0.0:
				f *= 1.0 + vib * minf(t * 4.0, 1.0) * sin(TAU * vhz * t)
		ph += f
		if ph >= 1.0:
			ph -= 1.0
		var k := int(ph * TABLE)
		var s := b[k] + (a[k] - b[k]) * (b1 + br)
		if det > 0.0:   # (an accordion's second reed, a hair sharp: the two beat against each other)
			ph2 += f * (1.0 + det)
			if ph2 >= 1.0:
				ph2 -= 1.0
			var k2 := int(ph2 * TABLE)
			s = 0.5 * (s + b[k2] + (a[k2] - b[k2]) * (b1 + br))
		if inst == "organ" and i < 900:   # (the puff of air as a pipe speaks)
			lcg = (lcg * 1103515245 + 12345) & 0x7fffffff
			chiff = chiff * 0.6 + 0.4 * (float(lcg % 2000) / 1000.0 - 1.0)
			s += chiff * 0.5 * (1.0 - i / 900.0)
		out[i] = s * env * vel
	return out


# A bowed string. The string sticks to the bow and slips once a cycle: a sawtooth, every harmonic in step, and in
# the moment of each slip a breath of rosin; the bow bites in (a scrape, the pitch settling from under) and never
# holds quite steady (pitch and pressure wander); the left hand rocks (vibrato), a second string sounds under the
# long notes as the bow leans over on to it. The body it is heard through is BODY.
static func _bowed(m: int, hz: float, dur: float, vel: float, tables: Dictionary) -> PackedFloat32Array:
	var key := "saw%d" % m
	if not tables.has(key):
		var t := PackedFloat32Array()
		t.resize(TABLE)
		var top := int(10000.0 / hz)
		for n in range(1, top + 1):
			var a := 1.0 / n
			for i in TABLE:
				t[i] += a * sin(TAU * n * i / TABLE)
		tables[key] = t
	var saw: PackedFloat32Array = tables[key]
	var rng: RandomNumberGenerator = tables["rng"]
	var held := int(dur * 0.97 * RATE)
	var rel := int(0.07 * RATE)
	var out := PackedFloat32Array()
	out.resize(held + rel)
	var inc := hz / RATE
	var ph := rng.randf()
	var ph2 := rng.randf()
	var wander := 0.0
	var hiss := 0.0
	var lo := 0.0
	var sp := rng.randf() * TAU
	var att := 0.035 if dur > 0.3 else 0.018
	for i in held + rel:
		var t := float(i) / RATE
		wander += (rng.randf_range(-1.0, 1.0) - wander) * 0.0016
		var vib := 0.0075 * clampf((t - 0.09) * 6.0, 0.0, 1.0) * sin(TAU * 5.7 * t + sp)
		var f := inc * (1.0 + vib + wander * 0.05 - 0.012 * exp(-t / 0.03))
		ph += f
		if ph >= 1.0:
			ph -= 1.0
		ph2 += f * 1.0031
		if ph2 >= 1.0:
			ph2 -= 1.0
		var s := saw[int(ph * TABLE)] * 0.72 + saw[int(ph2 * TABLE)] * 0.28
		var x := rng.randf_range(-1.0, 1.0)
		lo += 0.35 * (x - lo)
		hiss = x - lo
		var slip := 1.0 if ph < 0.16 else 0.25
		s += hiss * (0.055 * slip + 0.5 * exp(-t / 0.02))
		var env := minf(t / att, 1.0) * (1.0 + wander * 1.6) * (0.86 + 0.14 * minf(t / 0.2, 1.0))
		if i > held:
			env *= 1.0 - float(i - held) / rel
		out[i] = s * env * vel
	return out


# A blown brass note: one wave bending another at the same pitch, the bend following the breath, so the harmonics
# come in from the bottom up as it speaks and go as it fades (what makes brass brass); a split and a spit of air
# on the tongued start, two players a hair apart, vibrato only on what is held.
static func _blown(hz: float, dur: float, vel: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var held := int(dur * 0.9 * RATE)
	var rel := int(0.055 * RATE)
	var out := PackedFloat32Array()
	out.resize(held + rel)
	var w := TAU * hz / RATE
	var ph := 0.0
	var ph2 := 0.6
	var br := 0.0
	var most := minf(4.6, 9000.0 / hz - 1.0) * (0.72 + 0.28 * vel)
	for i in held + rel:
		var t := float(i) / RATE
		var breath := minf(t / 0.04, 1.0) * (0.78 + 0.22 * exp(-t / 0.12))
		if i > held:
			breath *= 1.0 - float(i - held) / rel
		br += (breath - br) * 0.004    # (the edge lags the breath: "wah")
		var vib := 0.005 * clampf((t - 0.22) * 4.0, 0.0, 1.0) * sin(TAU * 5.3 * t)
		var lip := -0.03 * exp(-t / 0.014) + 0.011 * exp(-t / 0.05) * sin(TAU * 31.0 * t)
		var step := w * (1.0 + vib + lip)
		ph += step
		ph2 += step * 1.0042
		var ix := most * br
		var s := sin(ph + ix * sin(ph)) * 0.62 + sin(ph2 + ix * 0.92 * sin(ph2 + 0.4)) * 0.38
		s += rng.randf_range(-1.0, 1.0) * (0.16 * exp(-t / 0.012) + 0.008 * br)
		out[i] = s * breath * vel
	return out


# A xylophone bar: its note, the partial three times up that the bar is tuned to, and the knock of the mallet.
static func _mallet(hz: float, vel: float) -> PackedFloat32Array:
	var tau := clampf(90.0 / hz, 0.07, 0.3)
	var n := int(minf(tau * 6.0, 1.1) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var w1 := TAU * hz / RATE
	var w3 := TAU * hz * 3.0 / RATE
	var w6 := TAU * hz * 6.27 / RATE
	var a6 := 0.12 if hz * 6.27 < 10000.0 else 0.0
	var a3 := 0.4 if hz * 3.0 < 10000.0 else 0.0
	var k1 := exp(-1.0 / (tau * RATE))
	var k3 := exp(-1.0 / (tau * 0.3 * RATE))
	var k6 := exp(-1.0 / (tau * 0.12 * RATE))
	var e1 := 1.0
	var e3 := 1.0
	var e6 := 1.0
	for i in n:
		e1 *= k1
		e3 *= k3
		e6 *= k6
		out[i] = (sin(w1 * i) * e1 + sin(w3 * i) * e3 * a3 + sin(w6 * i) * e6 * a6) * minf(i / 20.0, 1.0) * vel
	return out


static func _drum(letter: String, vel: float, rng: RandomNumberGenerator, kept := {}) -> PackedFloat32Array:
	match letter:
		"s": return _snare(vel, false, rng)
		"g": return _snare(vel * 0.4, true, rng)
		"k": return _kick(vel)
		"c": return _cymbal(vel, 0.5, 1.7, rng)
		"h": return _cymbal(vel * 0.6, 0.035, 0.16, rng)
		"t", "j":
			# (six of each are made and used in turn, louder and softer: no two in a row the same)
			var key := "jingles_" + letter
			if not kept.has(key):
				kept[key] = []
				for i in 6:
					kept[key].append(_jingle(1.0, letter == "t", rng))
			var one: PackedFloat32Array = (kept[key][rng.randi() % 6] as PackedFloat32Array).duplicate()
			var loud := vel * (1.0 if letter == "t" else 0.62)
			for i in one.size():
				one[i] *= loud
			return one
	return PackedFloat32Array()


# A snare drum: the head's two notes and the rattle of the wires under it.
static func _snare(vel: float, ghost: bool, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int((0.13 if ghost else 0.24) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var w1 := TAU * 188.0 / RATE
	var w2 := TAU * 335.0 / RATE
	var low := 0.0
	var wire_tau := (0.035 if ghost else 0.075) * RATE
	for i in n:
		var x := rng.randf_range(-1.0, 1.0)
		low += 0.25 * (x - low)
		var wires := (x - low) * exp(-i / wire_tau)          # (the highs of the noise)
		var head := sin(w1 * i) * exp(-i / (0.05 * RATE)) * 0.55 + sin(w2 * i) * exp(-i / (0.03 * RATE)) * 0.3
		out[i] = (wires * 0.75 + head) * minf(i / 8.0, 1.0) * vel
	return out


# A bass drum: a low note that drops as it dies, and the thud of the beater.
static func _kick(vel: float) -> PackedFloat32Array:
	var n := int(0.5 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var t := float(i) / RATE
		ph += TAU * (50.0 + 75.0 * exp(-t / 0.028)) / RATE
		out[i] = (sin(ph) * exp(-t / 0.15) + sin(ph * 2.3) * 0.25 * exp(-t / 0.012)) * minf(i / 12.0, 1.0) * vel
	return out


# A cymbal: a stack of tones that agree on nothing, in a hiss, dying in `tau` seconds.
static func _cymbal(vel: float, tau: float, secs: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(secs * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ws := []
	for hz: float in [3410.0, 4630.0, 5215.0, 6890.0, 8020.0, 9470.0]:
		ws.append(TAU * hz * rng.randf_range(0.97, 1.03) / RATE)
	var w0: float = ws[0]
	var w1: float = ws[1]
	var w2: float = ws[2]
	var w3: float = ws[3]
	var w4: float = ws[4]
	var w5: float = ws[5]
	var prev := 0.0
	var k := exp(-1.0 / (tau * RATE))
	var env := 1.0
	for i in n:
		env *= k
		var x := rng.randf_range(-1.0, 1.0)
		var hiss := x - prev
		prev = x
		var ring := sin(w0 * i) + sin(w1 * i) + sin(w2 * i) + sin(w3 * i) + sin(w4 * i) + sin(w5 * i)
		out[i] = (hiss * 0.45 + ring * 0.11) * (env + 0.35 * env * env) * minf(i / 10.0, 1.0) * vel
	return out


# A tambourine: five pairs of little brass cymbals in its frame, each pair clashing in its own moment and ringing
# on its own few notes, high and out of tune with one another, well after the hand has gone. (Ted, Dec 1: "sounds
# more like a snare drum, it should be a little more jingly": it was mostly hiss, and over in a tenth of a second.)
static func _jingle(vel: float, hit: bool, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int((0.55 if hit else 0.4) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for pair in (6 if hit else 4):
		var late := int(rng.randf_range(0.0, 0.028 if hit else 0.05) * RATE)
		var clashes := 1 if hit and pair < 3 else 2   # (some rattle: they meet, part and meet again)
		for c in clashes:
			var at := late + int(c * rng.randf_range(0.018, 0.04) * RATE)
			var loud := rng.randf_range(0.55, 1.0) * (0.6 if c > 0 else 1.0)
			var base := rng.randf_range(3900.0, 5600.0)
			for ratio: float in [1.0, 1.43, 1.79, 2.07]:
				var hz := base * ratio * rng.randf_range(0.985, 1.015)
				if hz > 10400.0:
					continue
				var w := TAU * hz / RATE
				var k := exp(-1.0 / (rng.randf_range(0.07, 0.2) * RATE / sqrt(ratio)))
				var env := loud * 0.2 / sqrt(ratio)
				var ph := rng.randf() * TAU
				for i in range(at, n):
					env *= k
					out[i] += sin(w * i + ph) * env
	var prev := 0.0
	for i in n:
		var t := float(i) / RATE
		var x := rng.randf_range(-1.0, 1.0)
		var s := (x - prev) * 0.13 * exp(-t / 0.018)
		prev = x
		if hit:   # (the heel of the hand on the skin, under it all)
			s += sin(TAU * 310.0 * t) * exp(-t / 0.011) * 0.16
		out[i] = (out[i] + s) * vel * minf(i / 6.0, 1.0) * (1.0 - smoothstep(0.85, 1.0, float(i) / n))
	return out


# ---------------------------------------------------------------- the synth
# (Ted, Dec 11: a tribute to a friend whose true passion is making synth music; the prop is band_synth.gd.) An
# analogue-style polysynth, two layers in one stem. Its written part is an arpeggio: two saws a few cents apart
# through a resonant low-pass that opens on every note and snaps shut again (the squelch), echoed a dotted eighth
# behind. Under it, spelled from the song's own chords, a slow pad: each note two saws drifting against each
# other with a slow seasick wobble of its own (the spooky part), swelling in and out, all through one filter
# that opens and closes over the loop.
const SYNTH_PAD := 0.6       # the pad against the arpeggio
const PAD_ATT := 0.35        # s
const PAD_REL := 0.6         # s
const ARP_REL := 0.1         # s


# Into out (FRAMES long); false if the game is quitting.
static func _synth(song: int, out: PackedFloat32Array, tables: Dictionary) -> bool:
	var s: Dictionary = SONGS[song]
	var part: Dictionary = s["parts"]["synth"]
	var beat := 60.0 / float(s["bpm"])
	var arp := PackedFloat32Array()
	arp.resize(FRAMES)
	for e: Array in events(song, "synth"):
		if _stop:
			return false
		for p in e[2]:
			_add(arp, _arp_note(int(p), float(e[1]), float(e[3]), tables), int(round(float(e[0]) * RATE)))
	# the echo: a dotted eighth behind (two thirds of a beat when the song swings), twice, round the loop
	var d := int(round(beat * (2.0 / 3.0 if int(s["steps"]) == 3 else 0.75) * RATE))
	for i in FRAMES:
		var j := i - d
		var j2 := j - d
		out[i] = arp[i] + 0.3 * arp[j if j >= 0 else j + FRAMES] + 0.1 * arp[j2 if j2 >= 0 else j2 + FRAMES]
	# the pad: one chord after another, a chord that carries on into the next bar held, not struck again
	var bar := beat * int(s["beats"])
	var plo: int = part.get("plo", 52)
	var chords: Array = s["chords"]
	var segs := []
	for b in int(s["bars"]):
		var names := (chords[b % chords.size()] as String).split("/")
		for j in names.size():
			var seg := bar / names.size()
			if not segs.is_empty() and segs[segs.size() - 1][2] == names[j]:
				segs[segs.size() - 1][1] += seg
			else:
				segs.append([b * bar + j * seg, seg, names[j]])
	var pad := PackedFloat32Array()
	pad.resize(FRAMES)
	for sg: Array in segs:
		if _stop:
			return false
		var ch := _chord(sg[2])
		var notes := voiced(ch, plo)
		notes.append(voiced([ch[0], [0]], plo - 12)[0])   # (and the root underneath)
		for m in notes:
			_add(pad, _pad_note(int(m), float(sg[1]), 0.8 if int(m) >= plo else 0.6, tables), int(round(float(sg[0]) * RATE)))
	# its filter: opening and closing once every quarter of the loop (so it meets itself at the seam), run in
	# over the end of the loop first so it starts settled
	var low := 0.0
	var band := 0.0
	var f := 0.0
	var per := SONG_LENGTH / 4.0 * RATE
	for pass_i in 2:
		for i in range(FRAMES - 8000 if pass_i == 0 else 0, FRAMES):
			if i % 64 == 0:
				var fc := 420.0 + 1500.0 * (0.5 - 0.5 * cos(TAU * i / per))
				f = 2.0 * sin(PI * fc / RATE)
			low += f * band
			band += f * (pad[i] - low - 0.8 * band)
			if pass_i == 1:
				out[i] += low * SYNTH_PAD
	return true


# One cycle of a saw with every harmonic up to 7 kHz (built from a shared sine table: quick).
static func _saw_table(m: int, tables: Dictionary) -> PackedFloat32Array:
	var key := "ssaw%d" % m
	if not tables.has(key):
		if not tables.has("sine"):
			var sn := PackedFloat32Array()
			sn.resize(TABLE)
			for i in TABLE:
				sn[i] = sin(TAU * i / TABLE)
			tables["sine"] = sn
		var sine: PackedFloat32Array = tables["sine"]
		var t := PackedFloat32Array()
		t.resize(TABLE)
		for n in range(1, maxi(int(7000.0 / hz_of(m)), 1) + 1):
			var a := 0.6 / n
			for i in TABLE:
				t[i] += a * sine[(n * i) & (TABLE - 1)]
		tables[key] = t
	return tables[key]


# An arpeggio note: struck hard, the filter snapping shut, settling to a held buzz.
static func _arp_note(m: int, dur: float, vel: float, tables: Dictionary) -> PackedFloat32Array:
	var saw := _saw_table(m, tables)
	var hz := hz_of(m)
	var held := int(maxf(dur * 0.8, 0.06) * RATE)
	var n := held + int(ARP_REL * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var a := hz / RATE
	var b := a * 1.006
	var p1 := 0.0
	var p2 := 0.25
	var amp := 1.0
	var ak := exp(-1.0 / (0.2 * RATE))
	var fenv := 1.0
	var fk := exp(-1.0 / (0.07 * RATE))
	var base := minf(hz * 1.5, 1200.0) + 300.0
	var top := 2400.0 * (0.6 + 0.4 * vel)
	var low := 0.0
	var band := 0.0
	var rel_n := ARP_REL * RATE
	for i in n:
		p1 += a
		if p1 >= 1.0:
			p1 -= 1.0
		p2 += b
		if p2 >= 1.0:
			p2 -= 1.0
		fenv *= fk
		amp = 0.45 + (amp - 0.45) * ak
		var x := PI * minf(base + top * fenv, 3300.0) / RATE
		var f := 2.0 * (x - x * x * x / 6.0)
		low += f * band
		band += f * ((saw[int(p1 * TABLE)] + saw[int(p2 * TABLE)]) * 0.5 - low - 0.35 * band)
		var e := amp * minf(i / 60.0, 1.0)
		if i > held:
			e *= 1.0 - (i - held) / rel_n
		out[i] = low * e * vel
	return out


# A pad note: two saws a hair apart, each wobbling slowly its own way, swelling in and fading out.
static func _pad_note(m: int, dur: float, vel: float, tables: Dictionary) -> PackedFloat32Array:
	var saw := _saw_table(m, tables)
	var held := int(dur * RATE)
	var n := held + int(PAD_REL * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var inc := hz_of(m) / RATE
	var p1 := 0.0
	var p2 := 0.5
	var a := inc
	var b := inc
	var att_n := PAD_ATT * RATE
	var rel_n := PAD_REL * RATE
	var w := TAU * 0.23 / RATE
	for i in n:
		if i % 128 == 0:
			a = inc * (0.9965 + 0.003 * sin(w * i + m))
			b = inc * (1.0035 + 0.003 * sin(w * 1.3 * i - m))
		p1 += a
		if p1 >= 1.0:
			p1 -= 1.0
		p2 += b
		if p2 >= 1.0:
			p2 -= 1.0
		var e := minf(i / att_n, 1.0)
		if i > held:
			e *= 1.0 - (i - held) / rel_n
		out[i] = (saw[int(p1 * TABLE)] + saw[int(p2 * TABLE)]) * e * e * vel
	return out


# ---------------------------------------------------------------- the songs

static func _rep(line: String, n: int) -> Array:
	var out := []
	for i in n:
		out.append(line)
	return out


# All four share their chords across every part (the patterns of the accompaniment are spelled from the
# bar's chord), so whoever is playing, it is the same harmony. Keep them original: no real tunes.
static func _songs() -> Array:
	var songs := []

	# 1. "Tombstone Waltz": D minor, a slow creepy oom-pah-pah. The fiddle sings, the trumpet answers under it.
	songs.append({"id": "waltz", "name": "Tombstone Waltz", "bpm": 135, "beats": 3, "steps": 2, "bars": 24,
		"chords": ["Dm", "Dm", "Gm", "A7", "Dm", "Bb", "Gm", "A7",
				"Dm", "Dm", "Gm", "Dm", "Bb", "Gm", "A7", "Dm",
				"F", "C", "Dm", "A7", "Bb", "Gm", "A7", "Dm"],
		"parts": {
			"violin": {"busy": true, "bars": [
				"a4 - - - d5 -", "f5 - - - e5 d5", "bb4 - - - d5 -", "c#5 - - - a4 -",
				"d5 - e5 - f5 -", "d5 - - - bb4 -", "g4 - bb4 - d5 -", "c#5 - - - - .",
				"a4 - - - d5 -", "f5 - - - a5 -", "g5 - f5 - e5 d5", "f5 - - - d5 -",
				"bb4 - d5 - f5 -", "g5 - - - d5 -", "e5 - c#5 - a4 -", "d5 - - - - .",
				"c5 - f5 - a5 -", "g5 - - - e5 -", "f5 - e5 - d5 -", "e5 - - - c#5 -",
				"d5 - f5 - bb5 -", "a5 - g5 - d5 -", "e5 - c#5 - a4 c#5", "d5 - - - - ."]},
			"trumpet": {"busy": true, "bars": [
				"f4 - - - - -", "a4 - - - - -", "g4 - - - - -", "e4 - - - g4 -",
				"f4 - - - - -", "f4 - - - - -", "d4 - - - g4 -", "e4 - g4 - a4 -",
				"f4 - - - - -", "d4 - - - f4 -", "bb4 - - - - -", "a4 - - - - -",
				"d4 - - - - -", "bb4 - - - g4 -", "g4 - - - e4 -", "f4 - a4 - d5 -",
				"a4 - - - - -", "e4 - - - g4 -", "a4 - - - - -", "g4 - - - - -",
				"f4 - - - - -", "bb4 - - - - -", "g4 - - - e4 -", "f4 - d4 - a3 ."]},
			"bass": {"lo": 28, "bars": ["1 . 3 . 5 3", "1 . 5 . 3 5"]},
			"tuba": {"lo": 33, "bars": ["1 - . 1 5 .", "1 - 5 . 5 .", "1 - . 1 5 .", "1 - 3 . 5 5"]},
			"guitar": {"lo": 40, "clo": 52, "bars": ["1 x x . x x", "1 . x x x x"]},
			"accordion": {"clo": 57, "bars": ["x . x x x x", "x . x . x x"]},
			"organ": {"clo": 50, "bars": ["x - a c x -", "x - c b a c"]},
			"xylophone": {"clo": 74, "bars": _rep("a b c d c b", 8) + _rep("a c d a^ d c", 8) + _rep("d c b a b c", 8)},
			"snare": {"bars": ["g . s g s g", "g g s . s g", "g . s g s g", "g g s g s s"],
				"over": {7: ". . g . s s", 15: ". . s . r -", 23: "s . s . r -"}},
			"bassdrum": {"bars": ["k . h' k' h' .", "k . h' . h' k'"], "over": {0: "k+c . h' . h' .", 8: "k+c . h' . h' .", 16: "k+c . h' . h' ."}},
			"tambourine": {"bars": ["j j t j t j", "j . t j t j"]},
			"synth": {"clo": 57, "plo": 50, "bars": ["a! c d c b c", "a! d c^ d c b"]},
		}})

	# 2. "Pitchfork Parade": G minor, a brass-band march that brightens to B flat. The trumpet leads here.
	songs.append({"id": "march", "name": "Pitchfork Parade", "bpm": 120, "beats": 4, "steps": 4, "bars": 16,
		"chords": ["Gm", "Gm", "Cm", "D7", "Gm", "Eb", "Cm/D7", "Gm",
				"Bb", "F7", "Bb", "D7", "Gm", "Cm", "D7", "Gm/D7"],
		"parts": {
			"trumpet": {"res": 2, "busy": true, "bars": [
				"g4 . g4 g4 bb4 - d5 -", "d5 . c5 bb4 g4 - d4 -", "eb5 . eb5 eb5 d5 - c5 -", "d5 - c5 - a4 - f#4 -",
				"g4 . g4 g4 bb4 - d5 -", "g5 - . eb5 g5 - eb5 -", "c5 - eb5 - d5 - f#4 a4", "g4 - - - . . d4 d4",
				"bb4 - d5 - f5 - d5 bb4", "c5 - eb5 - a4 - c5 -", "d5 - f5 - bb5 - f5 d5", "c5 - a4 - f#4 - d4 -",
				"g4 . bb4 . d5 - bb4 g4", "c5 . eb5 . g5 - eb5 c5", "d5 - f#5 - a5 - c5 -", "bb4 - g4 - a4 - f#4 -"]},
			"violin": {"res": 2, "busy": true, "bars": [
				"bb5 - - - g5 - - -", "d5 - g5 - bb5 - - -", "g5 - - - - - - -", "f#5 - - - a5 - - -",
				"bb5 - - - g5 - - -", "bb5 - - - g5 - bb5 -", "g5 - - - a5 - c6 -", "bb5 - a5 g5 d5 - . .",
				"f5 - - - d5 - f5 -", "a5 - - - f5 - eb5 -", "f5 - - - bb5 - - -", "a5 - - - f#5 - - -",
				"d5 - - - g5 - - -", "eb5 - - - g5 - - -", "a5 - - - f#5 - d5 -", "d5 - - - c5 - a4 -"]},
			"tuba": {"res": 2, "lo": 34, "bars": ["1 . 1 . 5_ . 5_ 3"], "over": {6: "1 . 1 . 1 . 1 5_", 15: "1 . 1 . 1 . 1 5_"}},
			"bass": {"res": 2, "lo": 31, "bars": ["1 1 3 5 8 5 3 5"]},
			"guitar": {"res": 2, "lo": 40, "clo": 55, "bars": ["1 x x x 5 x x x"], "over": {6: "1 x x x 1 x x x", 15: "1 x x x 1 x x x"}},
			"accordion": {"res": 2, "clo": 58, "bars": _rep("x . x x x . x x", 8) + _rep("x x x x . x x x", 8)},
			"organ": {"res": 2, "clo": 55, "bars": ["x - a c x - c b"], "over": {6: "x - a c x - a c", 15: "x - a c x - c b"}},
			"xylophone": {"res": 2, "clo": 74, "bars": _rep("a c d c b d c b", 8) + _rep("a b c d c b a b", 8)},
			"snare": {"bars": ["g . . g s! . g g g . . g s! . g g"],
				"over": {3: "g . . g s! . g g s! . s! . r - - -", 7: "g . . g s! . g g s! . s! . r - - -",
						11: "g . . g s! . g g s! . s! . r - - -", 15: "s! . g g s! . g g s! . s! . r - - -"}},
			"bassdrum": {"res": 2, "bars": ["k . h k k . h k"], "over": {0: "k+c . h . k . h .", 8: "k+c . h . k . h ."}},
			"tambourine": {"bars": ["t j j j t j t j t j j j t j t j"]},
			"synth": {"res": 4, "clo": 55, "plo": 50, "bars": ["a! . c a^ . c a . b! . d . c . b .", "a! . c a^ . c a . d! . c^ . a^ . c ."]},
		}})

	# 3. "Slink": a twelve-bar minor blues in A, swung, on tiptoe. Trumpet calls, fiddle answers, the bass walks.
	songs.append({"id": "swing", "name": "Slink", "bpm": 90, "beats": 4, "steps": 3, "bars": 12,
		"chords": ["Am7", "Dm7", "Am7", "Am7", "Dm7", "Dm7", "Am7", "Am7", "F7", "E7", "Am7", "E7"],
		"parts": {
			"trumpet": {"busy": true, "clo": 62, "bars": [
				"a4 - c5 e5 - - . . eb5 d5 - c5", "a4 - - - - - . . . . . .", "a . c d . c a . . c . d", "d . c a . . a . c d c a",
				"d5 - f5 a5 - - . . ab5 g5 - f5", "d5 - - - - - . . . . . .", "a . c d . c a . . c . d", "d . c a . . a . c d c a",
				"c5 - eb5 f5 - - eb5 - c5 a4 - -", "b4 - d5 e5 - - d5 - b4 g#4 - -",
				"a4 - - - - - . . . . . .", ". . . . . . e4 - g#4 b4 - d5"]},
			"violin": {"busy": true, "clo": 69, "bars": [
				"a . c d . c a . c d c a", "d . c a . . a . c d . c", "e5 - g5 a5 - - g5 - e5 c5 - a4", "c5 - - a4 - - . . . . . .",
				"a . c d . c a . c d c a", "d . c a . . a . c d . c", "a5 - g5 e5 - - eb5 - d5 c5 - a4", "a4 - - - - - . . . . . .",
				"a5 - - - - - f5 - - - - -", "g#5 - - - - - e5 - - - - -",
				"c5 - e5 a5 - - - - - . . .", "d5 - - - - - . . . . . ."]},
			"bass": {"res": 1, "busy": true, "plain": true, "bars": [
				"a1 c2 d2 e2", "d2 f2 a2 f2", "a1 c2 e2 g2", "a2 g2 e2 eb2",
				"d2 f2 a2 f2", "d2 e2 f2 g#2", "a2 g2 e2 c2", "a1 c2 d2 e2",
				"f2 a2 c3 a2", "e2 g#2 b2 g#2", "a2 e2 c2 a1", "e2 d2 b1 g#1"]},
			"tuba": {"lo": 33, "bars": ["1 - 1 5 - . 1 - 5 3 - 5"]},
			"guitar": {"clo": 52, "bars": ["x' . x' x . x' x' . x' x x' x'"]},
			"accordion": {"clo": 57, "bars": ["x . x . . x x . x . x x"],
				"over": {8: "x - - x - x x - - x - x", 9: "x - - x - x x - - x - x"}},
			"organ": {"clo": 57, "bars": ["x - a c - b x - c b - a"]},
			"xylophone": {"clo": 69, "bars": ["a . c d . c b . d c . a", "d . c a . c d . b c . d"]},
			"snare": {"bars": ["g . g s . g g . g s . g"], "over": {11: "g . g s . g s . s r - -"}},
			"bassdrum": {"bars": ["k' . . h . k' k' . . h . k'"], "over": {0: "k+c . . h . . k' . . h . ."}},
			"tambourine": {"bars": ["j . j t . j j . j t . j"]},
			"synth": {"clo": 57, "plo": 52, "bars": ["a! . c d . c b! . d a^ . d", "d^! . c b . a c! . b a . ."]},
		}})

	# 4. "Pandemonium Polka": C major and far too fast, with a turn through A minor. The fiddle saws away.
	songs.append({"id": "polka", "name": "Pandemonium Polka", "bpm": 180, "beats": 4, "steps": 2, "bars": 24,
		"chords": ["C", "C", "G7", "G7", "G7", "G7", "C", "C/G7",
				"Am", "Am", "E7", "E7", "Am", "Dm", "E7", "G7",
				"C", "C", "G7", "G7", "F", "C", "G7", "C"],
		"parts": {
			"violin": {"busy": true, "bars": [
				"e5 g5 e5 g5 c6 - g5 -", "e5 g5 e5 g5 c6 - . .", "d5 g5 d5 g5 b5 - g5 -", "f5 d5 b4 d5 f5 - d5 -",
				"g5 f5 d5 b4 g4 - b4 -", "d5 f5 a5 g5 f5 - d5 -", "e5 g5 c6 g5 e5 - c5 -", "e5 - c5 - d5 - b4 -",
				"a4 c5 e5 c5 a5 - e5 -", "c5 e5 a5 e5 c6 - . .", "b4 e5 g#5 e5 b5 - g#5 -", "d5 e5 d5 b4 g#4 - e4 -",
				"a4 c5 e5 a5 g#5 a5 e5 -", "f5 a5 d6 a5 f5 - d5 -", "e5 g#5 b5 g#5 e5 - d5 -", "b4 d5 g5 d5 f5 - d5 b4",
				"e5 g5 e5 g5 c6 - g5 -", "e5 g5 e5 g5 c6 - . .", "d5 g5 d5 g5 b5 - g5 -", "f5 d5 b4 d5 f5 - d5 -",
				"a5 f5 c5 f5 a5 - c6 -", "g5 e5 c5 e5 g5 - e5 -", "f5 d5 b4 g4 b4 d5 f5 g5", "e5 - c5 - c6 - . ."]},
			"trumpet": {"busy": true, "bars": [
				"g4 . . . e4 . g4 .", "g4 . . . . . g4 a4", "b4 . . . g4 . b4 .", "b4 . . . g4 . . .",
				"d5 . . . b4 . d5 .", "f4 . . . g4 . b4 .", "c5 . . . g4 . e4 .", "c5 - g4 - b4 - g4 -",
				"e4 . . . c5 . e4 .", "e4 . . . . . e5 e5", "g#4 . . . e4 . g#4 .", "b4 . . . d5 . . .",
				"c5 . . . e5 . c5 .", "a4 . . . d5 . a4 .", "g#4 . . . b4 . g#4 .", "g4 . b4 . d5 . f5 .",
				"g4 . . . e4 . g4 .", "g4 . . . . . g4 a4", "b4 . . . g4 . b4 .", "b4 . . . g4 . . .",
				"c5 . . . a4 . c5 .", "e5 . . . c5 . g4 .", "d5 . b4 . g4 . b4 .", "c5 . g4 . c5 - . ."]},
			"tuba": {"lo": 36, "bars": ["1 . 1 . 5_ . 5_ ."], "over": {7: "1 . 1 . 1 . 1 ."}},
			"bass": {"lo": 28, "bars": ["1 . 1 3 5 . 5 3", "1 . 3 . 5 . 3 5"], "over": {7: "1 . 1 3 1 . 3 5"}},
			"guitar": {"lo": 40, "clo": 55, "bars": ["1 . x x 5 . x x"], "over": {7: "1 . x x 1 . x x"}},
			"accordion": {"clo": 55, "bars": _rep("x . x x . x x .", 16) + _rep("x . x x x . x x", 8)},
			"organ": {"clo": 60, "bars": ["a c b c a c b c"]},
			"xylophone": {"clo": 72, "bars": _rep("a c d . b d c .", 8) + _rep("a c d c a c d c", 8) + _rep("a c d . b d c a", 8)},
			"snare": {"bars": ["g g s! g g g s! g"],
				"over": {7: "s! g s! g s! s! s! s!", 15: "s! g s! g s! s! s! s!", 23: "s! g s! g s! . s! ."}},
			"bassdrum": {"bars": ["k . h k k . h ."], "over": {0: "k+c . h . k . h .", 8: "k+c . h . k . h .", 16: "k+c . h . k . h ."}},
			"tambourine": {"bars": ["j j t j j j t j"]},
			"synth": {"clo": 60, "plo": 52, "bars": ["a_! a b_ b c_! c b_ b", "a_! a c b a_! a c b"]},
		}})
	return songs
