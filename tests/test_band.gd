# The band (band.gd, band_music.gd, band_player.gd): instruments a demon can be, that play their own part of
# the same song in step with each other.
#   godot --headless -s res://tests/test_band.gd
#   (add  -- --save=C:/some/folder  to also write every stem, and each song mixed, as .wav files to listen to)
# Every instrument is a prop that fits its box, stays in the triangle budget, is listed under Music and has an
# E action; the clock sums; every song has a part for every instrument on one tempo grid and one set of
# chords; every stem (finished performances, shipped in assets/band) is exactly as long as the song, as loud as it
# should be, loops, starts anywhere, and was made from its part as it is written now; and instruments switched on at
# different moments are playing the same song at the same place, and stop when switched off.
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Band = preload("res://scripts/band.gd")
const BandMusic = preload("res://scripts/band_music.gd")
const Models = preload("res://scripts/models.gd")
const PaletteCats = preload("res://scripts/palette_cats.gd")
const BandParts = preload("res://tools/band_parts.gd")
const CacheGuard = preload("res://scripts/cache_guard.gd")
const Sfx = preload("res://scripts/sfx.gd")

const PROP_TRIANGLES := 14000
const RATE := 44100   # of every stem

var main: Node
var failures := 0


func _initialize() -> void:
	seed(20261129)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


# The effects on an audio bus, in order.
func effects_of(bus: String) -> Array:
	var idx := AudioServer.get_bus_index(bus)
	return range(AudioServer.get_bus_effect_count(idx)).map(func(i): return AudioServer.get_bus_effect(idx, i).get_class())


# Wait until `ready` says so, `most` seconds at the longest (a busy PC: never judge by a fixed number of frames).
# True if it did.
func wait_for(ready: Callable, most := 12.0) -> bool:
	var until := Time.get_ticks_msec() + int(most * 1000.0)
	while Time.get_ticks_msec() < until:
		if ready.call():
			return true
		await physics_frame
	return ready.call()


# What a stem sounds like from `from` (s) on, as the mixer plays it: one frame for each of its own (the hair
# over keeps a rounding from making it a shade less than one).
func played(st: AudioStream, rate: int, from: float, frames_wanted: int) -> PackedVector2Array:
	var pb := st.instantiate_playback()
	pb.start(from)
	var out := pb.mix_audio(AudioServer.get_mix_rate() / rate * 1.000001, frames_wanted)
	pb.stop()
	return out


# How loud a stem sounds, in dB (ITU-R BS.1770: the ear's own curve, then the power of every 0.4 s, leaving out the
# rests: an instrument that plays half the time is as loud as it is while it plays).
func loudness(x: PackedFloat32Array, rate := RATE) -> float:
	var w := tan(PI * 1681.9745 / rate)
	var a0 := 1.0 + w / 0.7071752 + w * w
	var b0 := (1.5848647 + 1.2587209 * w / 0.7071752 + w * w) / a0
	var b1 := 2.0 * (w * w - 1.5848647) / a0
	var b2 := (1.5848647 - 1.2587209 * w / 0.7071752 + w * w) / a0
	var a1 := 2.0 * (w * w - 1.0) / a0
	var a2 := (1.0 - w / 0.7071752 + w * w) / a0
	var v := tan(PI * 38.135471 / rate)
	var c0 := 1.0 + v / 0.5003270 + v * v
	var c1 := 2.0 * (v * v - 1.0) / c0
	var c2 := (1.0 - v / 0.5003270 + v * v) / c0
	var step := rate / 10
	var tenths := PackedFloat64Array()
	var sum := 0.0
	var s1 := 0.0
	var s2 := 0.0
	var t1 := 0.0
	var t2 := 0.0
	for i in x.size():
		var y := b0 * x[i] + s1
		s1 = b1 * x[i] - a1 * y + s2
		s2 = b2 * x[i] - a2 * y
		var z := y + t1
		t1 = -2.0 * y - c1 * z + t2
		t2 = y - c2 * z
		sum += z * z
		if i % step == step - 1:
			tenths.append(sum / step)
			sum = 0.0
	var powers := []
	for i in tenths.size():
		var p := 0.0
		for j in 4:
			p += tenths[(i + j) % tenths.size()] * 0.25
		powers.append(p)
	var gate := 1.2e-7                  # -70 dB
	var mean := 0.0
	for turn in 2:
		var heard := powers.filter(func(p): return p > gate)
		if heard.is_empty():
			return -99.0
		mean = heard.reduce(func(p, q): return p + q, 0.0) / heard.size()
		gate = maxf(gate, mean * 0.1)
	return -0.691 + 10.0 * log(mean) / log(10.0)


func save_wav(x: PackedFloat32Array, gain: float, path: String) -> void:
	var bytes := PackedByteArray()
	bytes.resize(x.size() * 2)
	for i in x.size():
		bytes.encode_s16(i * 2, int(clampf(x[i] * gain, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	wav.save_to_wav(path)


# Every stem of one song, judged as the mixer plays it (any thread).
func judge(s: int, save_dir: String) -> Dictionary:
	var out := {"bad": [], "stale": [], "apart": 0.0, "loudest": 0.0}
	var frames_long := int(BandMusic.SONG_LENGTH) * RATE
	var made: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/band_stems.json"))
	var loudest := 0.0
	var mix := PackedFloat32Array()
	mix.resize(frames_long)
	for inst: String in BandMusic.INSTRUMENTS:
		var nm := "%s_%s" % [BandMusic.SONGS[s]["id"], inst]
		if made.get(nm, "") != BandParts.mark(inst, s):
			out["stale"].append(nm)
		var st := BandMusic.recording(inst, s)
		if st == null:
			out["bad"].append("%s missing" % nm)
			continue
		var rate := st.packet_sequence.sampling_rate
		var turn := played(st, RATE, 0.0, frames_long + 40000)   # (once round, and on into the next)
		var heard := PackedFloat32Array()
		heard.resize(frames_long)
		var peak := 0.0
		var wide := 0.0
		var steepest := 0.0   # (a tambourine struck on the first beat is as steep as a click: judged against its own strokes)
		for i in frames_long:
			var f := turn[i]
			heard[i] = f.x
			mix[i] += f.x
			peak = maxf(peak, absf(f.x))
			wide = maxf(wide, absf(f.x - f.y))
			if i > 1000 and i < frames_long - 1000:
				steepest = maxf(steepest, absf(f.x - heard[i - 1]))
		var loud := loudness(heard)
		var seam := 0.0
		for i in range(frames_long - 40, frames_long + 40):
			seam = maxf(seam, absf(turn[i + 1].x - turn[i].x))
		# (round again, and dropped in on at 20 s: the same sound, give or take the first moments of a start)
		var again := 0.0
		for i in range(2000, 40000):
			again = maxf(again, absf(turn[frames_long + i].x - turn[i].x))
		out["apart"] = maxf(out["apart"], again)
		var mid := played(st, RATE, 20.0, 20000)
		var dropped := 0.0
		for i in range(2000, 20000):
			dropped = maxf(dropped, absf(mid[i].x - turn[20 * RATE + i].x))
		if rate != RATE or absf(st.get_length() - BandMusic.SONG_LENGTH) > 0.5 / RATE or not st.loop or st.loop_offset != 0.0 or wide > 0.0001 \
				or peak >= 0.98 or absf(loud - float(BandMusic.LOUD[inst])) > 0.3 or seam > maxf(0.15, steepest) or again > 0.01 or dropped > 0.01:
			out["bad"].append("%s rate %d length %.5f loop %s wide %.4f peak %.2f loud %.1f seam %.3f (its own steepest %.3f) again %.4f dropped %.4f" % [nm, rate, st.get_length(), st.loop, wide, peak, loud, seam, steepest, again, dropped])
		if save_dir != "":
			save_wav(heard, 1.0, save_dir.path_join(nm + ".wav"))
	for i in frames_long:
		loudest = maxf(loudest, absf(mix[i]))
	if save_dir != "":   # (the whole band together, for listening: a third of each so the sum cannot clip)
		save_wav(mix, 0.3, save_dir.path_join("%s_ALL.wav" % BandMusic.SONGS[s]["id"]))
	out["loudest"] = loudest
	return out


# Whether these are all sounding, on one song, within `near` seconds of each other.
func together(them: Array, near: float) -> bool:
	for b in them:
		if b == null or not b.on or not b._asp.playing or b.song != them[0].song:
			return false
		if absf(BandMusic.drift(b._asp.get_playback_position(), them[0]._asp.get_playback_position())) >= near:
			return false
	return true


func _box(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		var b: AABB = Models._to_holder(mi, n) * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _tris(n: Node3D) -> int:
	var t := 0
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		for si in mi.mesh.get_surface_count():
			t += mi.mesh.surface_get_array_index_len(si) / 3
	return t


func _band_of(visual: Node3D) -> Node:
	return visual.get_node_or_null("PropAnim/Band")


func in_round() -> bool:
	return main.state == main.State.HIDING or main.state == main.State.HUNTING


func _run() -> void:
	await frames(5)
	var save_dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--save="):
			save_dir = a.trim_prefix("--save=")

	# ---- the props ----
	var names: Array = Band.SPECS.keys()
	check(names.size() >= 8 and names.all(func(nm): return PropLib.TYPES.has(nm)), "%d instruments are props" % names.size())
	var too_big := []
	var loose := []
	var heavy := []
	var off := []
	var unnamed := []
	var most := 0
	var heaviest := ""
	for nm: String in names:
		var v: Node3D = PropLib.make_visual(nm)
		root.add_child(v)
		var box := _box(v)
		var d: Dictionary = PropLib.TYPES[nm]
		var want: Vector3 = (d["size"] if d["shape"] == "box" else Vector3(d["radius"] * 2.0, d["height"], d["radius"] * 2.0)) / PropLib.grown(nm)   # (a prop grown to a sensible size: its TYPES size is the grown one)
		if box.size.x > want.x + 0.012 or box.size.y > want.y + 0.012 or box.size.z > want.z + 0.012:
			too_big.append("%s %s > %s" % [nm, box.size.snapped(Vector3.ONE * 0.01), want])
		if box.size.x < want.x - 0.06 or box.size.z < want.z - 0.06 or box.size.y < want.y - 0.07:
			loose.append("%s %s < %s" % [nm, box.size.snapped(Vector3.ONE * 0.01), want])
		if absf(box.position.y) > 0.01 or absf(box.get_center().x) > 0.02 or absf(box.get_center().z) > 0.02:
			off.append(nm)
		var t := _tris(v)
		if t > most:
			most = t
			heaviest = nm
		if t > PROP_TRIANGLES or t < 500:
			heavy.append(nm)
		for c in v.find_children("*", "MeshInstance3D", true, false):
			if not str(c.name).begins_with("m_"):
				unnamed.append("%s/%s" % [nm, c.name])
		v.free()
	check(too_big.is_empty(), "each fits inside the box it bumps with %s" % [too_big])
	check(loose.is_empty(), "...and fills it %s" % [loose])
	check(off.is_empty(), "...stands on the ground, centred %s" % [off])
	check(heavy.is_empty(), "...and is under %d triangles (the heaviest: %s, %d) %s" % [PROP_TRIANGLES, heaviest, most, heavy])
	check(unnamed.is_empty(), "every mesh has a name that is the same on every copy %s" % [unnamed.slice(0, 4)])
	var wrong_cat := names.filter(func(nm): return PaletteCats.cats(nm) != ["Music"] or PropLib.category(nm) != "Music")
	check(wrong_cat.is_empty() and "Music" in PaletteCats.ORDER, "they are listed under Music %s" % [wrong_cat])
	var no_action := names.filter(func(nm): return PropAnims.kind(nm) != "band" or PropAnims.verb(nm) == "" or not PropAnims.has_state(nm) or Band.instrument(nm) == "")
	check(no_action.is_empty(), "each plays with E (\"%s\"), and one placed on a map can start \"%s\" %s" % [PropAnims.verb(names[0]), PropAnims.state_name(names[0], 1), no_action])
	var insts := names.map(func(nm): return Band.instrument(nm))
	insts.sort()
	var all_insts: Array = BandMusic.INSTRUMENTS.duplicate()
	all_insts.sort()
	check(insts == all_insts and BandMusic.PERCUSSION.size() >= 2, "every prop has its own part of the music, %d of them percussion" % BandMusic.PERCUSSION.size())
	var bad_anim := []
	for nm: String in names:
		var v: Node3D = PropLib.make_visual(nm)
		var parts: Dictionary = v.get_meta("band_parts", {})
		for a: Dictionary in Band.ANIMS.get(nm, []):
			if not parts.has(a["part"]) or v.find_children("m_%s__*" % a["part"], "MeshInstance3D", true, false).is_empty():
				bad_anim.append("%s/%s" % [nm, a["part"]])
		if not Band.ANIMS.has(nm):
			bad_anim.append(nm)
		v.free()
	check(bad_anim.is_empty(), "each has something that moves while it plays %s" % [bad_anim])

	# ---- the clock ----
	var songs: int = BandMusic.SONGS.size()
	var t0 := 1795000000.25
	check(songs >= 3 and is_equal_approx(BandMusic.SONG_SLOT, BandMusic.SONG_LENGTH * BandMusic.SLOT_LOOPS),
			"%d songs, each %.0f s, the band changing song every %.0f s (a whole number of loops)" % [songs, BandMusic.SONG_LENGTH, BandMusic.SONG_SLOT])
	var clock_ok := true
	for k in 40:
		var ta := t0 + k * 7.31                    # one instrument switched on now...
		var tb := ta + 3.0 * BandMusic.SONG_LENGTH  # ...another three loops later
		var now := tb + 1.7                         # where each is a moment after that
		var pa := fposmod(BandMusic.pos_at(ta) + (now - ta), BandMusic.SONG_LENGTH)
		var pb := fposmod(BandMusic.pos_at(tb) + (now - tb), BandMusic.SONG_LENGTH)
		if absf(BandMusic.drift(pa, pb)) > 0.0005 or absf(BandMusic.drift(pa, BandMusic.pos_at(now))) > 0.0005:
			clock_ok = false
		if BandMusic.pos_at(ta) < 0.0 or BandMusic.pos_at(ta) >= BandMusic.SONG_LENGTH:
			clock_ok = false
	check(clock_ok, "two instruments started at different times are at the same place in the song")
	var slot0 := floorf(t0 / BandMusic.SONG_SLOT) * BandMusic.SONG_SLOT
	check(BandMusic.pos_at(slot0 + BandMusic.SONG_LENGTH - 0.01) > BandMusic.SONG_LENGTH - 0.02 and BandMusic.pos_at(slot0 + BandMusic.SONG_LENGTH + 0.01) < 0.02
			and BandMusic.pos_at(slot0) < 0.0001, "the position wraps at the end of the song, and a song starts at its beginning")
	var seen := {}
	var steady := true
	for k in songs:
		var s0 := BandMusic.song_at(slot0 + k * BandMusic.SONG_SLOT + 0.01)
		seen[s0] = true
		if BandMusic.song_at(slot0 + (k + 1) * BandMusic.SONG_SLOT - 0.01) != s0:
			steady = false
	check(seen.size() == songs and steady and BandMusic.song_at(slot0) == BandMusic.song_at(slot0 + songs * BandMusic.SONG_SLOT), "every machine picks the same song from the clock, and the band goes through all %d in turn" % songs)
	check(absf(BandMusic.drift(0.01, BandMusic.SONG_LENGTH - 0.01) - 0.02) < 0.0001 and absf(BandMusic.drift(5.0, 5.03) + 0.03) < 0.0001, "being off the clock is measured the short way round the loop")

	# ---- the songs ----
	var ids := {}
	for s in songs:
		var song: Dictionary = BandMusic.SONGS[s]
		ids[song["id"]] = true
		check(absf(BandMusic.written_length(s) - BandMusic.SONG_LENGTH) < 0.0001, "\"%s\" is %d bars at %d, exactly %.0f s" % [song["name"], song["bars"], song["bpm"], BandMusic.SONG_LENGTH])
		var missing := []
		var off_grid := []
		var out_of_range := []
		var wrong_notes := []
		var step := BandMusic.step_seconds(s)
		var bar_sec := float(song["beats"]) * 60.0 / float(song["bpm"])
		for inst: String in BandMusic.INSTRUMENTS:
			var ev := BandMusic.events(s, inst)
			if not BandMusic.has_part(s, inst) or ev.size() < 8:
				missing.append(inst)
			var spelled: bool = inst in ["tuba", "guitar", "accordion", "organ", "xylophone", "lute", "harpsichord"]   # (written from the chords)
			for e: Array in ev:
				var steps := float(e[0]) / step
				if absf(steps - roundf(steps)) > 0.001 or float(e[0]) < 0.0 or float(e[0]) >= BandMusic.SONG_LENGTH:
					off_grid.append("%s@%.3f" % [inst, e[0]])
				var bar := int(floorf((float(e[0]) + 0.0005) / bar_sec))
				var chord_names: PackedStringArray = (song["chords"][bar] as String).split("/")
				var ch: Array = BandMusic._chord(chord_names[mini(int((float(e[0]) + 0.0005 - bar * bar_sec) / bar_sec * chord_names.size()), chord_names.size() - 1)])
				var tones := (ch[1] as Array).map(func(iv): return (int(ch[0]) + int(iv)) % 12)
				for p in e[2]:
					if p is String:
						if not inst in BandMusic.PERCUSSION or not p in ["s", "g", "r", "k", "c", "h", "t", "j"]:
							out_of_range.append("%s:%s" % [inst, p])
					elif inst in BandMusic.PERCUSSION or int(p) < 28 or int(p) > 96:
						out_of_range.append("%s:%s" % [inst, p])
					elif spelled and not (int(p) % 12) in tones:
						wrong_notes.append("%s bar %d" % [inst, bar + 1])
		check(missing.is_empty(), "...with a part for every instrument %s" % [missing])
		check(off_grid.is_empty(), "...every note on the song's own grid (%.4f s a step) %s" % [step, off_grid.slice(0, 4)])
		check(out_of_range.is_empty(), "...every note one its instrument can play %s" % [out_of_range.slice(0, 4)])
		check(wrong_notes.is_empty() and (song["chords"] as Array).size() == int(song["bars"]), "...and the accompaniment all spelled from the same chords, bar by bar %s" % [wrong_notes.slice(0, 4)])
	check(ids.size() == songs, "the songs' stems have names of their own")

	# ---- the stems: judged as the mixer plays them ----
	var made: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/band_stems.json"))
	var stale := []
	var bad_stems := []
	var loudest := 0.0          # all fifteen in one spot, right beside you
	var apart := 0.0            # the most a second time round differs from the first
	var at_ear := db_to_linear(preload("res://scripts/band_player.gd").VOLUME_DB)
	var reports := []
	reports.resize(songs)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(s: int): reports[s] = judge(s, save_dir), songs, songs))
	for r: Dictionary in reports:   # (the songs side by side: 60 stems one after another take minutes)
		bad_stems.append_array(r["bad"])
		stale.append_array(r["stale"])
		loudest = maxf(loudest, r["loudest"] * at_ear)
		apart = maxf(apart, r["apart"])
	check(bad_stems.is_empty(), "all %d stems are right: %.0f s each to the sample, mono, as loud as they should sound, never clipping, going round without a click and starting anywhere (a second time round is within %.4f of the first) %s" % [songs * BandMusic.INSTRUMENTS.size(), BandMusic.SONG_LENGTH, apart, bad_stems.slice(0, 4)])
	check(stale.is_empty() and made.size() == songs * BandMusic.INSTRUMENTS.size(), "...and were played from the parts as they are written now (if not: tools/band_stems.py) %s" % [stale])
	check(loudest < 0.95, "the whole band in one spot does not clip (its loudest beat: %.2f of full scale)" % loudest)
	# (in the game they are fetched off the main thread when an instrument is about; here only what is asked for)
	var now_song := BandMusic.song_at(BandMusic.now())
	var later := (now_song + 2) % songs
	BandMusic._queue = [["lute", later]]
	BandMusic._working = true
	WorkerThreadPool.wait_for_task_completion(WorkerThreadPool.add_task(BandMusic._work))
	check(BandMusic.stem("lute", later) is AudioStreamOggVorbis and BandMusic.stem("tuba", later) == null, "a stem is fetched in the background, and one that has not been is simply not there")
	check(not BandMusic.auto and BandMusic._queue.is_empty() and not BandMusic._working, "nothing is loaded behind a headless game's back")
	for inst: String in BandMusic.INSTRUMENTS:
		for s: int in [now_song, (now_song + 1) % songs]:
			BandMusic.put(inst, s, BandMusic.recording(inst, s))
	# (until Dec 21 the game made them itself and kept them in user://band_cache: those are cleared away)
	DirAccess.make_dir_recursive_absolute("user://band_cache")
	FileAccess.open("user://band_cache/waltz_tuba_v4.wav", FileAccess.WRITE).store_string("old")
	CacheGuard._trim_versions("user://band_cache", 0)
	check(DirAccess.get_files_at("user://band_cache").is_empty(), "the stems older versions made and kept are cleared away")

	# ---- playing: on the beat with each other, and off again ----
	var snare: Node3D = PropLib.make_visual("band_snare")
	var tuba: Node3D = PropLib.make_visual("band_tuba")
	var squeeze: Node3D = PropLib.make_visual("band_accordion")
	for v: Node3D in [snare, tuba, squeeze]:
		root.add_child(v)
	snare.position = Vector3(40, 0, 40)
	tuba.position = Vector3(42, 0, 40)
	squeeze.position = Vector3(44, 0, 40)
	check(_band_of(snare) == null and snare.find_children("*", "AudioStreamPlayer3D", true, false).is_empty(), "an instrument nobody has played makes no sound and carries no player")
	PropAnims.press(snare, "band_snare", 1)
	await frames(47)
	PropAnims.press(tuba, "band_tuba", 1)
	await frames(31)
	PropAnims.press(squeeze, "band_accordion", 1)
	await frames(60)
	await wait_for(func(): return together([_band_of(snare), _band_of(tuba), _band_of(squeeze)], BandMusic.TOLERANCE))
	await frames(30)   # (and they stay so)
	await wait_for(func(): return together([_band_of(snare), _band_of(tuba), _band_of(squeeze)], BandMusic.TOLERANCE))
	var bs = _band_of(snare)
	var bt = _band_of(tuba)
	var ba = _band_of(squeeze)
	check(bs != null and bt != null and ba != null and bs.on and bt.on and ba.on and bs._asp.playing and bt._asp.playing and ba._asp.playing, "E starts each one playing")
	if bs != null and bt != null and ba != null:
		check(bs.song == bt.song and bt.song == ba.song and bs.song == BandMusic.song_at(BandMusic.now()), "...all on the song the clock says (\"%s\")" % BandMusic.SONGS[bs.song]["name"])
		check(bs._asp.stream == BandMusic.stem("snare", bs.song) and bt._asp.stream == BandMusic.stem("tuba", bt.song), "...each its own part of it")
		var d1 := BandMusic.drift(bs._asp.get_playback_position(), bt._asp.get_playback_position())
		var d2 := BandMusic.drift(bs._asp.get_playback_position(), ba._asp.get_playback_position())
		check(absf(d1) < BandMusic.TOLERANCE and absf(d2) < BandMusic.TOLERANCE, "...and at the same place in it, though started at different moments (%.1f and %.1f ms apart)" % [d1 * 1000.0, d2 * 1000.0])
		var late := BandMusic.drift(bs.playhead(), BandMusic.pos_at(BandMusic.now()))
		# (a headless game has no sound card: its stand-in keeps poor time, so this one is loose)
		check(absf(late) < 0.5 and absf(bs.wander()) < 0.2 and bs.reseeks + bt.reseeks + ba.reseeks <= 1, "...where the clock says, near enough (%.0f ms by this machine's sound card; wandered %.1f ms)" % [late * 1000.0, bs.wander() * 1000.0])
		check(bs.get_script().leader(bs.song) == bs and absf(bt.wander()) < BandMusic.TOLERANCE and absf(ba.wander()) < BandMusic.TOLERANCE, "...the one that started first leading, the others keeping step with it (%.1f and %.1f ms)" % [bt.wander() * 1000.0, ba.wander() * 1000.0])
		check(bs._asp.bus == "SFX" and bs._asp.max_distance > 25.0 and bs._asp.volume_db < 0.0, "it sounds from the prop, on the effects volume")
		check(bs._notes.visible, "little notes rise from it")
		var moved := {}
		var until := Time.get_ticks_msec() + 3500
		while Time.get_ticks_msec() < until:
			await process_frame
			for b in [bs, bt, ba]:
				for part: String in b._parts:
					if not (b._parts[part] as Node3D).transform.is_equal_approx(b._rest[part]):
						moved["%s/%s" % [b.inst, part]] = true
		check(moved.has("snare/stick1") and moved.has("snare/stick2") and moved.has("tuba/horn") and moved.has("accordion/bellows") and moved.has("accordion/box2"),
				"sticks tap, the horn swells and the bellows pump to the music %s" % [moved.keys()])
		# A stem that is not ready yet: silent until it is, then in with the rest.
		var fiddle: Node3D = PropLib.make_visual("band_violin")
		root.add_child(fiddle)
		fiddle.position = Vector3(46, 0, 40)
		var held: AudioStream = BandMusic.stem("violin", bs.song)
		BandMusic._stems.erase("violin:%d" % bs.song)
		PropAnims.press(fiddle, "band_violin", 1)
		await frames(20)
		var bf = _band_of(fiddle)
		check(bf.on and not bf._asp.playing and bf.song == -1, "an instrument whose music is still being loaded is on, and silent")
		BandMusic.put("violin", bs.song, held)
		await wait_for(func(): return together([bs, bf], BandMusic.TOLERANCE))
		check(bf._asp.playing and absf(BandMusic.drift(bf._asp.get_playback_position(), bs._asp.get_playback_position())) < BandMusic.TOLERANCE, "...and comes in on the beat when it is ready")
		# Off again.
		PropAnims.press(snare, "band_snare", 2)
		await frames(3)
		var rested := true
		for part: String in bs._parts:
			if not (bs._parts[part] as Node3D).transform.is_equal_approx(bs._rest[part]):
				rested = false
		check(not bs.on and not bs._asp.playing and not bs._notes.visible and rested, "E again stops it: no sound, no notes, sticks down")
		check(bt._asp.playing and ba._asp.playing, "...and the others play on")
		# (When the band moves on to its next song, or the tuba has to jump back on to the clock, everyone starts again
		# and who leads is anyone's: if that happened during the check it says nothing, and it is done again.)
		var n := 3
		var back_in := false
		for attempt in 4:
			var song0: int = bt.song
			var jumps: int = bt.reseeks
			PropAnims.press(snare, "band_snare", n)
			await wait_for(func(): return together([bt, bs], BandMusic.TOLERANCE))
			back_in = together([bt, bs], BandMusic.TOLERANCE) and bs.get_script().leader(bs.song) == bt
			if back_in or (bt.song == song0 and bt.reseeks == jumps):
				break
			PropAnims.press(snare, "band_snare", n + 1)   # (off, and in once more)
			n += 2
			await wait_for(func(): return bt._asp.playing and bt.song == BandMusic.song_at(BandMusic.now()))
			await frames(5)
		check(back_in, "...and it comes back in where the band is, not where it left off (the tuba leads now)")
		fiddle.free()
		# The older ones keep step with the rest.
		var old_ones := []
		for nm: String in ["band_lute", "band_harpsichord", "band_bagpipes"]:
			var v: Node3D = PropLib.make_visual(nm)
			root.add_child(v)
			v.position = Vector3(46, 0, 42 + old_ones.size() * 2)
			PropAnims.press(v, nm, 1)
			old_ones.append(v)
			await frames(13)
		var whole := [bt] + old_ones.map(func(v): return _band_of(v))
		await wait_for(func(): return together(whole, BandMusic.TOLERANCE))
		await frames(60)
		await wait_for(func(): return together(whole, BandMusic.TOLERANCE))
		check(together(whole, BandMusic.TOLERANCE) and whole[1]._asp.stream == BandMusic.stem("lute", whole[1].song), "the lute, the harpsichord and the bagpipes play in step with the tuba (%s ms off it)" % [whole.slice(1).map(func(b): return snappedf(b.wander() * 1000.0, 0.1))])
		for v: Node3D in old_ones:
			v.free()
	# One placed on a map already playing.
	var placed_type := PropLib.with_state("band_tuba", 1)
	var placed: Node3D = PropLib.make_visual(placed_type)
	root.add_child(placed)
	placed.position = Vector3(48, 0, 40)
	await wait_for(func(): return _band_of(placed) != null and _band_of(placed)._asp != null and _band_of(placed)._asp.playing)
	var bp = _band_of(placed)
	check(placed_type == "band_tuba#1" and bp != null and bp.on and bp._asp.playing, "an instrument placed in Creative as \"playing\" plays when the round starts")
	for v: Node3D in [snare, tuba, squeeze, placed]:
		v.free()

	# ---- the trumpet is not muffled (Dec 24): it keeps the highs the other instruments lose on their way out ----
	var Player: GDScript = PropAnims.BandPlayer
	var horn: Node3D = PropLib.make_visual("band_trumpet")
	root.add_child(horn)
	horn.position = Vector3(50, 0, 40)
	PropAnims.press(horn, "band_trumpet", 1)
	await wait_for(func(): return _band_of(horn)._asp.playing)
	var bh = _band_of(horn)
	var muffled := ["AudioEffectLowPassFilter", "AudioEffectReverb"]
	check(bh._asp.playing and bh._asp.bus == Sfx.BRIGHT_BUS and bh._asp.attenuation_filter_cutoff_hz >= 20500.0 and effects_of(Sfx.BRIGHT_BUS) == ["AudioEffectReverb"],
			"the trumpet is heard with its highs, in the same room as the rest %s" % [effects_of(Sfx.BRIGHT_BUS)])
	var trims: Array = Player.BRIGHT["trumpet"]
	check(trims.size() == songs and trims.max() <= 0.0 and is_equal_approx(bh._asp.volume_db, Player.VOLUME_DB + trims[bh.song]) and is_equal_approx(bh._asp.max_db, 3.0 + trims[bh.song]), "...and is turned down for them, song by song: brighter, not louder (%.1f dB)" % bh._asp.volume_db)
	var odd := []
	for inst: String in BandMusic.INSTRUMENTS:
		if inst == "trumpet":
			continue
		var v: Node3D = PropLib.make_visual("band_" + inst)
		root.add_child(v)
		PropAnims.press(v, "band_" + inst, 1)
		var p: AudioStreamPlayer3D = _band_of(v)._asp
		_band_of(v)._set_level(bh.song)
		if p.bus != Sfx.BUS or p.attenuation_filter_cutoff_hz != 5000.0 or p.attenuation_filter_db != -24.0 or p.volume_db != Player.VOLUME_DB or p.max_db != 3.0:
			odd.append(inst)
		v.free()
	check(odd.is_empty() and effects_of(Sfx.BUS) == muffled, "...the other %d as they were %s" % [BandMusic.INSTRUMENTS.size() - 1, odd])
	var uneven := []
	for at: float in [0.0, 0.03, 0.5, 1.0]:
		main.set_setting("sound", at)
		var a := AudioServer.get_bus_index(Sfx.BUS)
		var b := AudioServer.get_bus_index(Sfx.BRIGHT_BUS)
		if AudioServer.is_bus_mute(a) != (at == 0.0) or AudioServer.is_bus_mute(b) != (at == 0.0) or AudioServer.get_bus_volume_db(a) != AudioServer.get_bus_volume_db(b) \
				or (at > 0.0 and absf(AudioServer.get_bus_volume_db(b) - linear_to_db(at * at)) > 0.01):
			uneven.append(at)
	check(uneven.is_empty(), "...the Sound effects setting turns it down and off with everything else %s" % [uneven])
	AudioServer.remove_bus_effect(AudioServer.get_bus_index(Sfx.BRIGHT_BUS), 0)
	check(Sfx.heal_bus(true) and effects_of(Sfx.BRIGHT_BUS) == ["AudioEffectReverb"] and effects_of(Sfx.BUS) == muffled, "...and a new round makes both of their effects fresh")
	horn.free()

	# ---- the older instruments (Dec 20: band_early.gd) ----
	var early := {}
	for nm: String in ["band_bagpipes", "band_lute", "band_harpsichord"]:
		var v: Node3D = PropLib.make_visual(nm)
		root.add_child(v)
		PropAnims.press(v, nm, 1)
		var b = _band_of(v)
		b.set_process(false)   # (moved by hand here: the same bars whatever the clock says)
		early[nm] = v
		var moved := {}
		var astray := []
		for step in 400:
			b._clock = step * 0.0171
			b._move(0, step * 0.0171)
			for part: String in b._parts:
				var tf: Transform3D = b._parts[part].transform
				if not tf.is_equal_approx(b._rest[part]):
					moved[part] = true
				if tf.origin.distance_to(b._rest[part].origin) > 0.05 or not tf.is_finite() or absf(tf.basis.determinant()) < 0.7:
					astray.append(part)
		check(moved.size() == b._parts.size() and astray.is_empty(), "%s: every part of it moves as it plays, none of it far %s %s" % [Band.SPECS[nm][0], moved.keys(), astray.slice(0, 3)])
		var again: Node3D = PropLib.make_visual(nm)
		var other: Node3D = PropLib.make_visual(nm)
		check(_box(again).is_equal_approx(_box(other)) and _tris(again) == _tris(v), "...and two of them are the same model")
		again.free()
		other.free()
		PropAnims.press(v, nm, 2)
		var home := true
		for part: String in b._parts:
			home = home and b._parts[part].transform.is_equal_approx(b._rest[part])
		check(not b.on and home, "...and it goes back to rest")
	for nm: String in early:
		early[nm].free()
	# The bagpipes' drones never change (Ted chose it so): what they hold has to be the note the song calls home.
	for s in songs:
		var song: Dictionary = BandMusic.SONGS[s]
		var root_note: int = BandMusic._chord((song["chords"][0] as String).split("/")[0])[0]
		check(BandParts.home(s) == root_note, "\"%s\": the drones hold its home note" % song["name"])

	# ---- a demon as an instrument, in a practice round ----
	main.role = "demon"
	main.start_practice()
	await frames(20)
	var player = main.player
	player.global_position = Vector3(0.0, 0.2, 0.0)
	player.velocity = Vector3.ZERO
	await frames(10)
	player.force_possess("band_bassdrum")
	await frames(20)
	check(player.possessed_type == "band_bassdrum" and in_round(), "a demon can be a bass drum")
	check(player.try_animate(), "E strikes up")
	await frames(45)   # (E has a moment's rest between presses)
	var mine = player.visual_root.find_child("Band", true, false)
	await wait_for(func(): return mine != null and mine._asp != null and mine._asp.playing)
	check(mine != null and mine.on and mine._asp.playing and mine.inst == "bassdrum", "...its own drum plays its part")
	check(player.try_animate(), "E again")
	await frames(5)
	check(mine != null and not mine.on and not mine._asp.playing, "...and it stops")

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)
