# One instrument of the band, playing (band.gd has the props, band_music.gd the music and the idea). It sits
# inside the prop's animator (prop_animator.gd `_band`), so everything here is in the prop's own space.
#
# Sound: an AudioStreamPlayer3D on the prop plays this instrument's stem of the band's current song. Which song
# and where in it come from the wall clock (BandMusic.song_at / pos_at), so it starts in step with every other
# instrument, on every screen, with nothing sent over the network. It keeps checking it has not wandered (from
# the clock, and from the other instruments on this machine: see _physics_process) and eases back if it has;
# when the band moves on to its next song, so does this. A stem still being loaded simply comes in when it is
# ready.
#
# Looks: the parts the model marks (band.gd ANIMS) move to the notes of its own part: sticks and mallets tap,
# a bow saws, bellows pump, valves go down, a horn swells, strings shimmer, a harp's swing one by one, a bag is squeezed, a lute rocks; and little notes rise.
extends Node3D

const Band = preload("res://scripts/band.gd")
const BandMusic = preload("res://scripts/band_music.gd")
const MapFx = preload("res://scripts/map_fx.gd")
const Sfx = preload("res://scripts/sfx.gd")
const Models = preload("res://scripts/models.gd")
const HarpStrings = preload("res://scripts/harp_strings.gd")

# How it carries (first guesses, nobody has heard them: clearly heard at 25 m, about 21 dB down; gone by 70 m;
# and a handful at once, close by, well under full scale. All sixteen in one spot add up to 0.77 of it on the loudest
# beat: test_band.gd measures it).
const VOLUME_DB := -9.0
const UNIT_SIZE := 10.0
const MAX_DISTANCE := 70.0
const MAX_DB := 3.0           # (the engine's own: as loud as one gets, reached 2.5 m away)
# Instruments heard without the muffling the others get (the effects bus's low-pass, and the 3D player's own cut of
# the highs, deeper the further off): without its highs a trumpet passes for a saxophone. The numbers (dB, one for
# each of BandMusic.SONGS) take back what the highs add, so it is brighter and nowhere louder: measured through the
# game's own sound path at 2, 6 and 15 m. (The third song's is muted, nearly all highs: the cuts took most from it.)
const BRIGHT := {"trumpet": [-1.7, -1.7, -5.6, -1.7]}
const STEP_TOGETHER := 0.004 # s: two instruments on one machine are kept this close
const JUMP_BEYOND := 0.3     # s: further out than this it jumps instead of easing

static var _playing: Array = []   # the instruments sounding on this machine, the longest at it first

var id := ""
var inst := ""
var holder: Node3D
var on := false
var song := -1               # the song its player is on (-1: not started, or its stem is not ready)
var reseeks := 0             # times it has had to jump back onto the clock
var _asp: AudioStreamPlayer3D
var _notes: Node3D
var _parts := {}             # part -> its hinge
var _rest := {}              # part -> where the hinge sits at rest
var _times := {}             # "song:voice:n:k" -> PackedFloat32Array of that part's note times
var _built := false
var _settle := 0.0
var _late := 0.0
var _easing := false
var _out := 0
var _wait := 0.0
var _base := 0.0              # this machine's standing offset between sound card and clock
var _based := false
var _clock := 0.0
var _glow: Array = []        # the synth's lights: this one's own copies of their shader (band.gd led_material)
var _strings: ShaderMaterial   # the harp's strings: this one's own copy (harp_strings.gd)


func setup(type_id: String, visual: Node3D) -> void:
	id = type_id
	inst = Band.instrument(type_id)
	holder = visual
	set_process(false)
	set_physics_process(false)


func set_on(v: bool) -> void:
	if v == on:
		return
	on = v
	if on:
		_build()
		BandMusic.want(inst)
		song = -1
		_wait = 0.0
		_notes.visible = true
	else:
		_asp.stop()
		_playing.erase(self)
		song = -1
		_notes.visible = false
		for part: String in _parts:
			(_parts[part] as Node3D).transform = _rest[part]
		for m: ShaderMaterial in _glow:
			m.set_shader_parameter("pulse", 0.0)
			m.set_shader_parameter("note_i", -1.0)
		if _strings != null:
			HarpStrings.still(_strings)
	set_process(on)
	set_physics_process(on)


# Where in the song its player is right now (s), or -1 if it is not sounding.
func playhead() -> float:
	if _asp == null or not _asp.playing:
		return -1.0
	return fposmod(_asp.get_playback_position() + AudioServer.get_time_since_last_mix(), BandMusic.SONG_LENGTH)


func _build() -> void:
	if _built:
		return
	_built = true
	var pivots: Dictionary = holder.get_meta("band_parts", {})
	for part: String in pivots:
		var pv := Node3D.new()
		pv.name = part.capitalize()
		pv.position = pivots[part]
		add_child(pv)
		for c in holder.find_children("m_%s__*" % part, "MeshInstance3D", true, false):
			var mi: MeshInstance3D = c
			var xf := Models._to_holder(mi, holder)
			mi.get_parent().remove_child(mi)
			pv.add_child(mi)
			mi.transform = pv.transform.affine_inverse() * xf
		_parts[part] = pv
		_rest[part] = pv.transform
	for a: Dictionary in Band.ANIMS.get(id, []):   # (a part that carries others with it: the lute its strings)
		for part: String in a.get("carries", []):
			var pv: Node3D = _parts[part]
			var under: Node3D = _parts[a["part"]]
			var rest := under.transform.affine_inverse() * pv.transform
			remove_child(pv)
			under.add_child(pv)
			pv.transform = rest
			_rest[part] = rest
	for c in find_children("m_*__led", "MeshInstance3D", true, false):   # (its own, so only it flashes)
		var lit: MeshInstance3D = c
		lit.material_override = lit.material_override.duplicate()
		_glow.append(lit.material_override)
	for c in find_children("m_strings__harp", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		_strings = mi.material_override.duplicate()
		mi.material_override = _strings
	var at: Vector3 = holder.get_meta("band_notes", Vector3(0.0, 0.5, 0.0))
	_asp = AudioStreamPlayer3D.new()
	_asp.name = "Sound"
	_asp.bus = Sfx.BUS
	_asp.volume_db = VOLUME_DB   # (_set_level, for each song)
	_asp.unit_size = UNIT_SIZE
	_asp.max_distance = MAX_DISTANCE
	if BRIGHT.has(inst):
		_asp.bus = Sfx.BRIGHT_BUS
		_asp.attenuation_filter_cutoff_hz = 20500.0   # (the engine's word for "off")
	_asp.position = at
	add_child(_asp)
	_notes = MapFx.make({"kind": "notes", "scale": 0.25, "amount": 0.5, "own_time": fposmod(hash(id) * 0.37, 40.0)})
	_notes.name = "Notes"
	_notes.position = at
	_notes.visible = false
	add_child(_notes)


# The sound is steered from the physics tick. Starting on the clock is only as exact as the sound card's
# blocks (a player starts on the tick after play() is called, and the card takes sound a block at a time: tens
# of milliseconds), which is close enough between two machines but not between two instruments in the same
# room. So on each machine the instrument that has been sounding longest LEADS, and every other one reads its
# own place in the song against the leader's (the same two numbers from the same mixer: exact) and plays a
# shade fast or slow until they agree to within STEP_TOGETHER.
func _physics_process(delta: float) -> void:
	if not on or not is_inside_tree():
		return
	var t := BandMusic.now()
	var now_song := BandMusic.song_at(t)
	if song != now_song or not _asp.playing:
		_playing.erase(self)
		var wav := BandMusic.stem(inst, now_song)
		if wav != null:
			_asp.stream = wav
			_set_level(now_song)
			song = now_song
			_start(t)
		else:
			if _asp.playing:
				_asp.stop()   # (the last song's stem: the band has moved on)
			song = -1
			_wait -= delta
			if _wait <= 0.0:
				_wait = 1.0
				BandMusic.want(inst)
		return
	var lead := leader(song)
	if lead != null and lead != self:
		# (the mixer moves both on a block at a time, about 6 ms: a look that falls between the two moving reads
		# a block out, so an error has to be there three ticks running before it is believed)
		var theirs: float = lead._asp.get_playback_position()
		var err := BandMusic.drift(_asp.get_playback_position(), theirs)
		if theirs != lead._asp.get_playback_position():
			return
		if absf(err) > STEP_TOGETHER and not _easing:
			_out += 1
			if _out < 3:
				return
		else:
			_out = 0
		_steer(err, STEP_TOGETHER)
		return
	var off := BandMusic.drift(playhead(), BandMusic.pos_at(t))
	if not _based:
		# What the sound card reads against the clock just after a clean start is this machine's own
		# standing offset (how it reports, how far ahead it mixes). Only a CHANGE from it is wandering.
		_settle -= delta
		if _settle <= 0.0:
			_based = true
			_base = off
		return
	# The leader holds its speed unless it is plainly and lastingly off the clock (a sound card's own clock is
	# out by a second or so a day), and then eases back too gently to hear: the whole band follows it.
	var err := off - _base
	if absf(err) > JUMP_BEYOND:
		_steer(err, 0.0)
	elif absf(err) > BandMusic.TOLERANCE:
		_late += delta
		if _late > 2.0:
			_asp.pitch_scale = 1.0 - signf(err) * 0.005
	elif _asp.pitch_scale == 1.0 or absf(err) < BandMusic.TOLERANCE * 0.25:
		_late = 0.0
		_asp.pitch_scale = 1.0


# Put right an error of `err` seconds (ahead if positive): a jump if it is far out (the clock was changed, the
# game hung), otherwise a little slower or faster until it is well inside `dead` (measured on this PC's sound
# card with the sound muted: instruments start within 3 ms of each other as it is, so this rarely has anything
# to do; it eases until it is inside 0.6 of `dead` and then leaves well alone rather than hunt back and forth).
func _steer(err: float, dead: float) -> void:
	if absf(err) > JUMP_BEYOND:
		reseeks += 1
		_start(BandMusic.now())
	elif absf(err) > dead or (_easing and absf(err) > dead * 0.6):
		_easing = true
		var most := 0.025 if absf(err) < 0.05 else 0.08
		_asp.pitch_scale = 1.0 - signf(err) * clampf(absf(err) * 1.5, 0.004, most)
	elif _asp.pitch_scale != 1.0 or _easing:
		_easing = false
		_asp.pitch_scale = 1.0


func _start(t: float) -> void:
	_asp.pitch_scale = 1.0
	_asp.play(_from(t))
	_settle = 0.5
	_late = 0.0
	_easing = false
	_based = false
	_playing.erase(self)
	_playing.append(self)


# How loud its player is set for a song. (Its limit goes down with it, or close by the player would still reach it.)
func _set_level(of_song: int) -> void:
	var less: float = BRIGHT[inst][of_song] if BRIGHT.has(inst) else 0.0
	_asp.volume_db = VOLUME_DB + less
	_asp.max_db = MAX_DB + less


# Everything playing on this machine, stopped (leaving a test round, or Creative's "Stop music").
static func stop_all() -> void:
	for p in _playing.duplicate():
		if is_instance_valid(p) and p.on:
			p.set_on(false)
	_playing.clear()


static func any_playing() -> bool:
	for p in _playing:
		if is_instance_valid(p) and p.on:
			return true
	return false


# The instrument the others on this machine keep step with: the one sounding longest on this song.
static func leader(of_song: int) -> Node:
	var i := 0
	while i < _playing.size():
		var p = _playing[i]
		if not is_instance_valid(p) or not p.on:
			_playing.remove_at(i)
			continue
		if p.song == of_song and p._asp.playing:
			return p
		i += 1
	return null


func _exit_tree() -> void:
	_playing.erase(self)


# How far it is from where it should be (s): from the leader if it follows one, else from the clock since it
# started.
func wander() -> float:
	if playhead() < 0.0:
		return 0.0
	var lead := leader(song)
	if lead != null and lead != self:
		return BandMusic.drift(_asp.get_playback_position(), lead._asp.get_playback_position())
	if not _based:
		return 0.0
	return BandMusic.drift(playhead(), BandMusic.pos_at(BandMusic.now())) - _base


# Where to start the stem so that it is on the clock when the sound card next takes a block of sound.
func _from(t: float) -> float:
	return BandMusic.pos_at(t + AudioServer.get_time_to_next_mix())


func _process(delta: float) -> void:
	if not on:
		return
	_clock += delta
	var t := BandMusic.now()
	_move(BandMusic.song_at(t), BandMusic.pos_at(t))


# [seconds since this part's last note, seconds until its next, how many it has played this time round]
func _around(sg: int, pos: float, voice: int, of: Array) -> Array:
	var key := "%d:%d:%d:%d" % [sg, voice, of[0], of[1]]
	if not _times.has(key):
		var list := PackedFloat32Array()
		var k := 0
		for o: Array in BandMusic.onsets(sg, inst):
			if int(o[1]) != voice:
				continue
			if k % int(of[0]) == int(of[1]):
				list.append(o[0])
			k += 1
		_times[key] = list
	var times: PackedFloat32Array = _times[key]
	if times.is_empty():
		return [1000.0, 1000.0, 0]
	var i := times.bsearch(pos + 0.0001)
	var since := pos - times[i - 1] if i > 0 else pos + BandMusic.SONG_LENGTH - times[times.size() - 1]
	var until := times[i] - pos if i < times.size() else times[0] + BandMusic.SONG_LENGTH - pos
	return [since, until, i]


static func _breath(pos: float, since: float) -> float:
	return 0.5 - 0.5 * cos(TAU * pos * 12.0 / BandMusic.SONG_LENGTH) + 0.12 * exp(-since / 0.1)


func _move(sg: int, pos: float) -> void:
	for a: Dictionary in Band.ANIMS.get(id, []):
		var pv: Node3D = _parts.get(a["part"])
		if pv == null:
			continue
		var rest: Transform3D = _rest[a["part"]]
		var hit := _around(sg, pos, int(a.get("voice", 0)), a.get("of", [1, 0]))
		var since: float = hit[0]
		var until: float = hit[1]
		var amt: float = a["amt"]
		var axis: Vector3 = a.get("axis", Vector3.UP)
		match a["do"]:
			"tap":      # held up ready, down on the note, up again
				pv.basis = Basis(axis, amt * minf(since / 0.11, 1.0) * minf(until / 0.07, 1.0))
			"rock":     # a struck cymbal tips and wobbles level again
				pv.basis = Basis(axis, amt * exp(-since / 0.3) * sin(since * 21.0))
			"swell":
				pv.scale = Vector3.ONE + (a.get("mask", Vector3.ONE) as Vector3) * amt * exp(-since / 0.14)
			"press":
				pv.position = rest.origin + axis * amt * exp(-since / 0.12)
			"saw":      # one way on one note, back on the next
				var x := cos(minf(since / 0.3, 1.0) * PI) * (1.0 if int(hit[2]) % 2 == 0 else -1.0)
				pv.position = rest.origin + axis * amt * x
			"squeeze", "follow":
				var v := 0.5 - 0.5 * cos(minf(since / 0.4, 1.0) * PI)
				if int(hit[2]) % 2 == 1:
					v = 1.0 - v
				if a["do"] == "squeeze":
					pv.scale = Vector3.ONE - axis.abs() * amt * v
				else:
					pv.position = rest.origin + axis * amt * v
			"shake":
				var p := exp(-since / 0.1)
				pv.rotation = Vector3(sin(_clock * 61.0), 0.0, cos(_clock * 53.0)) * amt * p
				pv.position = rest.origin + Vector3.UP * 0.03 * p
			"shimmer":
				pv.position = rest.origin + axis * amt * exp(-since / 0.25) * sin(_clock * 95.0)
			"breathe":  # the pipes' bag, squeezed and let go twelve times in the loop, a nudge of the arm on each note
				pv.scale = Vector3.ONE + axis * amt * _breath(pos, since)
			"ride":     # what stands on the bag goes with it; the chanter flicks at the fingers
				var b := _breath(pos, since)
				pv.position = rest.origin + axis * amt * b
				pv.rotation = (a["tip"] as Vector3) * b + Vector3(0.0, float(a.get("flick", 0.0)) * exp(-since / 0.09) * sin(since * 40.0), 0.0)
			"sway":     # the lute rocks on its round back, one way in one bar and back in the next
				var bar := 60.0 / float(BandMusic.SONGS[sg]["bpm"]) * float(BandMusic.SONGS[sg]["beats"])
				pv.basis = Basis(axis, amt * sin(PI * pos / bar) + amt * 0.12 * exp(-since / 0.12))
			"glow":     # the synth's lights flash on each note, the step light counting along the row
				for m: ShaderMaterial in _glow:
					m.set_shader_parameter("pulse", amt * exp(-since / 0.16))
					m.set_shader_parameter("note_i", float(hit[2]))
			"strum":    # each of the harp's strings swings when it is plucked, and dies away
				HarpStrings.play(_strings, sg, pos, _clock)
