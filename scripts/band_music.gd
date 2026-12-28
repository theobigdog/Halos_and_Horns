# The band's music (Ted, Nov 29: "toggleable musical instruments... They would all play the same songs at the
# same time, so if multiple demons were instruments, everything is still on beat and in-tune together... Each
# song would only play the component of the music that corresponds to the instrument/prop that the demon is").
#
# Every song is written here as note patterns, one PART per instrument (all original). What is heard is a finished
# performance of each part, its "stem": played note by note from real recordings by tools/band_stems.py (the synth is
# made in code there) and shipped in assets/band (its README has the sources). Ted picked every one by ear, Dec 21; until
# then they were synthesized in the game, and he disliked the sound.
# After changing a part, or a song's chords or tempo, run that tool: test_band.gd fails until it is done.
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

const SONG_LENGTH := 32.0             # s: every song, exactly
const SLOT_LOOPS := 4                 # times a song goes round before the band moves on (first guess)
const SONG_SLOT := SONG_LENGTH * SLOT_LOOPS
const TOLERANCE := 0.04               # s an instrument may be off the clock before it is put right

const INSTRUMENTS := ["bass", "guitar", "violin", "trumpet", "tuba", "accordion", "organ", "xylophone", "snare",
		"bassdrum", "tambourine", "synth", "bagpipes", "lute", "harpsichord", "harp"]
const PERCUSSION := ["snare", "bassdrum", "tambourine"]
# How loud each stem SOUNDS (K-weighted, as broadcasters measure it: dB; -21 is twice as strong as -27). They were set by
# their highest peaks until Dec 21, which left the tuba 5 dB louder than the synth; Ted: "make sure they match well in
# volume, and still sound beautiful together", and the lot "turned down a tad" (3 dB). A drum is all peaks: it cuts
# through at less. (tools/band_stems.py has the same table and sets them; test_band.gd measures them.)
const LOUD := {"bass": -21.0, "guitar": -21.5, "violin": -20.5, "trumpet": -20.5, "tuba": -21.0, "accordion": -21.5,
		"organ": -22.0, "xylophone": -21.0, "snare": -24.5, "bassdrum": -24.5, "tambourine": -25.0, "synth": -21.5,
		"bagpipes": -20.5, "lute": -20.5, "harpsichord": -21.0, "harp": -21.0}

const NOTE := {"c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11}
const QUALITY := {"": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "m7": [0, 3, 7, 10], "dim": [0, 3, 6, 9],
		"6": [0, 4, 7, 9], "m6": [0, 3, 7, 9]}

static var SONGS: Array = _songs()

static var auto := DisplayServer.get_name() != "headless"   # (tests and servers: nothing to hear, load nothing)
static var _stems := {}       # "inst:song" -> AudioStream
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


# ---------------------------------------------------------------- stems: loaded in the background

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
static func stem(inst: String, song: int) -> AudioStream:
	_lock.lock()
	var w: AudioStream = _stems.get("%s:%d" % [inst, song])
	_lock.unlock()
	return w


static func put(inst: String, song: int, st: AudioStream) -> void:
	_lock.lock()
	_stems["%s:%d" % [inst, song]] = st
	_lock.unlock()


# One thread works through the queue (a whole band is 60 stems: never more than one at a time).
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
		var st := recording(inst, song)
		_lock.lock()
		if st != null:
			_stems["%s:%d" % [inst, song]] = st
		_queued.erase("%s:%d" % [inst, song])
		_lock.unlock()


# The finished stem: SONG_LENGTH long and looping, as it was imported. Any thread.
static func recording(inst: String, song: int) -> AudioStreamOggVorbis:
	return load("res://assets/band/%s_%s.ogg" % [SONGS[song]["id"], inst])


# Quitting must not wait for the rest of the queue: a node under the root says when the tree is going.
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
			"synth": {"clo": 57, "bars": ["a! c d c b c", "a! d c^ d c b"]},
			"bagpipes": {"home": "d", "bars": [
				"d5 - - e5 f5 -", "a5 - - - f5 -", "g5 - - f5 d5 -", "e5 - - d5 c#5 -",
				"f5 - d5 - a4 -", "bb4 - d5 - f5 -", "d5 - - - g5 f5", "e5 - - - - .",
				"d5 - - e5 f5 -", "f5 - a5 - d5 -", "bb4 - d5 - g5 -", "a5 - f5 - - -",
				"f5 - - e5 d5 -", "bb4 - - a4 g4 -", "a4 - c#5 - e5 -", "d5 - - - - .",
				"a5 - - g5 f5 -", "e5 - - - g5 -", "f5 - a5 - f5 -", "g5 - - f5 e5 -",
				"f5 - - - d5 -", "g5 - bb4 - d5 -", "c#5 - e5 - g5 e5", "d5 - - - - ."]},
			"lute": {"lo": 45, "clo": 57, "bars": ["1+a - c d - c", "1 b c - d b", "1+a - b d - c", "1+c b a - b c",
				"1+a - c d c b", "1 c d - b c", "1+b - d c - b", "1+x - - d c b"], "over": {15: "1+x - - 5 a b", 23: "1+x - - - - ."}},
			"harpsichord": {"lo": 38, "clo": 63, "bars": ["1+d! - c b c -", "1+a b c - d -", "1+d! - b c 5+b -", "1+c b a b c d",
				"1+d! - c b c b", "1 a b - 5+c d", "1+d! - c - b c", "1+x - d c b -"], "over": {15: "1+x - - d c b", 23: "1+x - d! - - ."}},
			# (the harp, Dec 27: every accent is run up to over the strings below it: harp_strings.gd, tools/band_stems.py)
			"harp": {"lo": 43, "clo": 55, "bars": [
				"1 5 a b c d", "b^ - d c b a", "1 5 a b c d", "c^ b^ d c b -", "1 5 a b c d", "c^ - b^ d c b", "1 a b c d -", "1+x^! - - - d c",
				"1 - x - x^ -", "1 - x - d b", "1 - x - x^ -", "1 - x - b^ d", "1 - x - x^ -", "1 - x - d b", "1 a b c - -", "1+x^! - - - - .",
				"1 a c b^ d c", "b d c b^ c^ -", "1 a c b^ d c", "c^ b^ d c b a", "1 a c b^ d c", "b d c b^ c^ -", "1 a b c - -", "1+x^! - - - - ."]},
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
			"synth": {"res": 4, "clo": 55, "bars": ["a! . c a^ . c a . b! . d . c . b .", "a! . c a^ . c a . d! . c^ . a^ . c ."]},
			"bagpipes": {"home": "g", "res": 4, "bars": [
				"g4 - - a4 bb4 - - g4 d5 - - - bb4 - d5 -", "g5 - - f5 d5 - - bb4 d5 - - - - - . .",
				"c5 - - d5 eb5 - - c5 g5 - - - eb5 - c5 -", "a4 - - d5 f#5 - - a5 d5 - - - - - . .",
				"g4 - - a4 bb4 - - g4 d5 - - - g5 - d5 -", "eb5 - - f5 g5 - - eb5 bb4 - - - eb5 - g5 -",
				"c5 - - eb5 g5 - - eb5 f#5 - - d5 a4 - - d5", "g5 - - - d5 - - - g4 - - - . . . .",
				"bb4 - - c5 d5 - - f5 bb5 - - - f5 - d5 -", "c5 - - f5 a5 - - f5 eb5 - - - c5 - a4 -",
				"d5 - - eb5 f5 - - d5 bb4 - - - d5 - f5 -", "f#5 - - a5 d5 - - c5 a4 - - - - - . .",
				"bb4 - - g4 d5 - - bb4 g5 - - - d5 - bb4 -", "g5 - - eb5 c5 - - eb5 g5 - - - eb5 - c5 -",
				"a5 - - f#5 d5 - - f#5 a5 - - - f#5 - d5 -", "g5 - - d5 bb4 - - g4 a4 - - d5 f#5 - . ."]},
			"lute": {"res": 4, "lo": 43, "clo": 58, "bars": [
				"1+a - - b c - - d c - b - 5+a - b c", "1+c - d - b - c b a - - b 5+c - - -",
				"1+a - - b c - d - b c d - 5+c - b -", "1+x - - - c - b - 5+a b c b a - - -"]},
			"harpsichord": {"res": 4, "lo": 38, "clo": 62, "bars": [
				"1+x - - c d! - c - 5+b - c - d - - c", "1+x - - b c - b a 5+b - - - d - c b",
				"1+x - - c d! - c b 5+c - b - c - d -", "1+x - d c b c b a 5+x - - - - - . ."]},
			"harp": {"res": 4, "lo": 43, "clo": 55, "bars": [
				"1 - a b c d b^ c^ d^ - c^ b^ d - c -", "1 - b c d b^ c^ - b^ - d - c - b -", "1 - a b c d b^ c^ d^ - c^ - b^ - - -",
				"1+x^! - - - d - c - x - - - c - b -"], "over": {7: "1+x^! - - - d - c - 1 - - - . . . .", 15: "1+x^! - - - - - . . 1 - c d b^ - - -"}},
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
			"synth": {"clo": 57, "bars": ["a! . c d . c b! . d a^ . d", "d^! . c b . a c! . b a . ."]},
			"bagpipes": {"home": "a", "bars": [
				"a4 - - - - c5 e5 - - - - d5", "d5 - - - - f5 a5 - - - - -",
				"g5 - - e5 - - c5 - d5 e5 - -", "a4 - - - - - - - . . . .",
				"d5 - - - - f5 a5 - - - - g5", "f5 - - d5 - - c5 - a4 d5 - -",
				"e5 - g5 a5 - - g5 - e5 c5 - -", "a4 - - - - - - - . . . .",
				"c5 - - f5 - - a5 - - eb5 - -", "b4 - - e5 - - g#5 - - d5 - -",
				"e5 - - - - d5 c5 - - a4 - -", "b4 - - - - - g#4 - - . . ."]},
			"lute": {"lo": 45, "clo": 57, "bars": [
				"1+a - c d - b 5+c - - a - c", "1+d - b c - - 1+b - c d c b", "1+a - c - - d 5+c - b a - -", "1+x - - - - c 5+d - b c - a"]},
			"harpsichord": {"lo": 38, "clo": 62, "bars": [
				"1+a - d c - b 5+d! - - b - a", "1+d - - c - a^ 5+c - b a - b", "1+a - d c - - 5+b - c d! - c", "1+x - - - - b 5+c d c b - -"]},
			"harp": {"lo": 43, "clo": 55, "bars": [
				"1 - - x - - c d a^ - - c", "5 - - x - b^ a^ - d c - b", "1 - - x - - a b c d - -", "1+x^! - - - - d c - - b - a"],
				"over": {11: "1+x^! - - - - - . . . . . ."}},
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
			"synth": {"clo": 60, "bars": ["a_! a b_ b c_! c b_ b", "a_! a c b a_! a c b"]},
			"bagpipes": {"home": "c", "bars": [
				"c5 - e5 - g5 - e5 -", "c5 e5 g5 - e5 - . .", "b4 - d5 - g5 - f5 -", "d5 f5 g5 - d5 - . .",
				"b4 - d5 g5 f5 - d5 -", "g5 - f5 - d5 - b4 -", "c5 - e5 g5 c5 - e5 -", "g5 - e5 - d5 - g4 -",
				"a4 - c5 - e5 - c5 -", "a5 - e5 - c5 - . .", "b4 - e5 - g#5 - e5 -", "d5 - b4 - g#4 - . .",
				"c5 - e5 - a5 - e5 -", "f5 - d5 - a4 - d5 -", "e5 - d5 - b4 - g#4 -", "g4 - b4 - d5 - f5 -",
				"g5 - e5 c5 g5 - e5 -", "c5 e5 g5 - e5 - . .", "f5 - d5 b4 g5 - d5 -", "b4 d5 g5 - d5 - . .",
				"a5 - f5 - c5 - f5 -", "g5 - e5 - c5 - e5 -", "d5 - f5 - g5 f5 d5 b4", "c5 - - - - - . ."]},
			"lute": {"lo": 43, "clo": 57, "bars": ["1+a c b - 5+d - b c", "1+a - c b 5+d c b -", "1+a c b c 5+d - c -", "1+b - c - 5+x - - -"],
				"over": {23: "1+x - - - 1+d - . ."}},
			"harpsichord": {"lo": 36, "clo": 62, "bars": ["1+a d c d 5+b - c -", "1+a - c d 5+b d c -", "1+d c b a 5+b - d -", "1+d! - b - 5+x - x -"]},
			"harp": {"lo": 43, "clo": 55, "bars": ["1 - b c d b^ c^ -", "b^ d c b x - x -", "1 - b c d - - -", "1+x^! - - - d c b -"],
				"over": {7: "1+x^! - - - 1 b d -", 23: "1+x^! - - - - . . ."}},
		}})
	return songs
