# The band (band.gd, band_music.gd, band_player.gd): instruments a demon can be, that play their own part of
# the same song in step with each other.
#   godot --headless -s res://tests/test_band.gd
#   (add  -- --save=C:/some/folder  to also write every stem, and each song mixed, as .wav files to listen to)
# Every instrument is a prop that fits its box, stays in the triangle budget, is listed under Music and has an
# E action; the clock sums; every song has a part for every instrument on one tempo grid and one set of
# chords; every stem renders the right length without clipping; and instruments switched on at different
# moments are playing the same song at the same place, and stop when switched off.
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const Band = preload("res://scripts/band.gd")
const BandMusic = preload("res://scripts/band_music.gd")
const Models = preload("res://scripts/models.gd")
const PaletteCats = preload("res://scripts/palette_cats.gd")

const PROP_TRIANGLES := 14000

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
	check(songs >= 3 and is_equal_approx(BandMusic.SONG_SLOT, BandMusic.SONG_LENGTH * BandMusic.SLOT_LOOPS) and BandMusic.FRAMES == int(BandMusic.SONG_LENGTH * BandMusic.RATE),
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
			var spelled: bool = inst in ["tuba", "guitar", "accordion", "organ", "xylophone"]   # (written from the chords)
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
	check(ids.size() == songs, "the songs' cache names are their own")

	# ---- the stems ----
	var now_song := BandMusic.song_at(BandMusic.now())
	var next_song := (now_song + 1) % songs
	var slowest := 0
	var bad_stems := []
	var mixes := {}
	for s in songs:
		for inst: String in BandMusic.INSTRUMENTS:
			var ms0 := Time.get_ticks_msec()
			var wav := BandMusic.render(inst, s)
			slowest = maxi(slowest, Time.get_ticks_msec() - ms0)
			var data := wav.data
			var peak := 0
			var sum := 0.0
			for i in BandMusic.FRAMES:
				var v := absi(data.decode_s16(i * 2))
				peak = maxi(peak, v)
				sum += v
			var avg := sum / BandMusic.FRAMES
			var seam := absi(data.decode_s16((BandMusic.FRAMES - 1) * 2) - data.decode_s16(0))
			var want_peak := int(float(BandMusic.PEAK[inst]) * 32767.0)
			if data.size() != BandMusic.FRAMES * 2 or wav.stereo or wav.mix_rate != BandMusic.RATE or wav.loop_mode != AudioStreamWAV.LOOP_FORWARD or wav.loop_end != BandMusic.FRAMES \
					or peak >= 32000 or peak < want_peak - 1500 or avg < 150.0 or seam > 5000:
				bad_stems.append("%s/%s size %d peak %d avg %d seam %d" % [BandMusic.SONGS[s]["id"], inst, data.size(), peak, int(avg), seam])
			if s == now_song or s == next_song:
				BandMusic.put(inst, s, wav)
			if save_dir != "":
				wav.save_to_wav(save_dir.path_join("%s_%s.wav" % [BandMusic.SONGS[s]["id"], inst]))
				if not mixes.has(s):
					var blank := PackedFloat32Array()
					blank.resize(BandMusic.FRAMES)
					mixes[s] = blank
				var mix: PackedFloat32Array = mixes[s]
				for i in BandMusic.FRAMES:
					mix[i] += data.decode_s16(i * 2) / 32768.0
				mixes[s] = mix
	check(bad_stems.is_empty(), "all %d stems render: %.0f s each, mono, looping, never clipping, never silent, no click at the loop %s" % [songs * BandMusic.INSTRUMENTS.size(), BandMusic.SONG_LENGTH, bad_stems.slice(0, 4)])
	check(slowest < 6000, "...each in a moment (the slowest: %d ms; they are made in the background)" % slowest)
	for s: int in mixes:   # (the whole band together, for listening: a third of each so the sum cannot clip)
		var mix: PackedFloat32Array = mixes[s]
		var bytes := PackedByteArray()
		bytes.resize(BandMusic.FRAMES * 2)
		for i in BandMusic.FRAMES:
			bytes.encode_s16(i * 2, int(clampf(mix[i] * 0.3, -1.0, 1.0) * 32767.0))
		var all := AudioStreamWAV.new()
		all.format = AudioStreamWAV.FORMAT_16_BITS
		all.mix_rate = BandMusic.RATE
		all.data = bytes
		all.save_to_wav(save_dir.path_join("%s_ALL.wav" % BandMusic.SONGS[s]["id"]))
	var kept: AudioStreamWAV = BandMusic.stem("tuba", now_song)
	BandMusic._save_cache("tuba", now_song, kept)
	var back := BandMusic._load_cache("tuba", now_song)
	check(back != null and back.data == kept.data and back.loop_mode == AudioStreamWAV.LOOP_FORWARD and "_v%d" % BandMusic.VERSION in BandMusic.cache_path("tuba", now_song),
			"a stem is kept on disk and read back the same (%s)" % BandMusic.cache_path("tuba", now_song))
	check(not BandMusic.auto and BandMusic._queue.is_empty() and not BandMusic._working, "nothing is rendered behind a headless game's back")
	check(BandMusic.stem("tuba", (now_song + 2) % songs) == null if songs > 2 else true, "a stem that is not made yet is simply not there")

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
	await frames(240)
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
		var held: AudioStreamWAV = BandMusic.stem("violin", bs.song)
		BandMusic._stems.erase("violin:%d" % bs.song)
		PropAnims.press(fiddle, "band_violin", 1)
		await frames(20)
		var bf = _band_of(fiddle)
		check(bf.on and not bf._asp.playing and bf.song == -1, "an instrument whose music is still being made is on, and silent")
		BandMusic.put("violin", bs.song, held)
		await frames(200)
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
		PropAnims.press(snare, "band_snare", 3)
		await frames(200)
		check(bs.on and bs._asp.playing and absf(BandMusic.drift(bs._asp.get_playback_position(), bt._asp.get_playback_position())) < BandMusic.TOLERANCE and bs.get_script().leader(bs.song) == bt,
				"...and it comes back in where the band is, not where it left off (the tuba leads now)")
		fiddle.free()
	# One placed on a map already playing.
	var placed_type := PropLib.with_state("band_tuba", 1)
	var placed: Node3D = PropLib.make_visual(placed_type)
	root.add_child(placed)
	placed.position = Vector3(48, 0, 40)
	await frames(30)
	var bp = _band_of(placed)
	check(placed_type == "band_tuba#1" and bp != null and bp.on and bp._asp.playing, "an instrument placed in Creative as \"playing\" plays when the round starts")
	for v: Node3D in [snare, tuba, squeeze, placed]:
		v.free()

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
	await frames(45)
	var mine = player.visual_root.find_child("Band", true, false)
	check(mine != null and mine.on and mine._asp.playing and mine.inst == "bassdrum", "...its own drum plays its part")
	check(player.try_animate(), "E again")
	await frames(5)
	check(mine != null and not mine.on and not mine._asp.playing, "...and it stops")

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)
