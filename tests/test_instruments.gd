# Every instrument in the game can be played (Dec 27: the opera house's harp could not).
#   godot --headless --fixed-fps 60 -s res://tests/test_instruments.gd
# Whatever is listed under Music and is an instrument plays its own part in the band with E, from real recordings, and looks the same
# at rest whoever it is; the harp's strings swing one by one to the notes it plays, go still again, and nobody else's swing with them;
# a demon who is a harp plays with E and stops with E.
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const PropAnims = preload("res://scripts/prop_anims.gd")
const PaletteCats = preload("res://scripts/palette_cats.gd")
const Band = preload("res://scripts/band.gd")
const BandMusic = preload("res://scripts/band_music.gd")
const HarpStrings = preload("res://scripts/harp_strings.gd")

# What is listed under Music and is nothing to play: furniture of the trade. Anything new there has to be playable, or be put in here.
const NOT_PLAYED := ["choir_music_stand", "choir_chair", "choir_case"]

var main: Node
var failures := 0


func _initialize() -> void:
	seed(20261227)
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


func wait_for(ready: Callable, most := 12.0) -> bool:
	var until := Time.get_ticks_msec() + int(most * 1000.0)
	while Time.get_ticks_msec() < until:
		if ready.call():
			return true
		await physics_frame
	return ready.call()


func _band_of(v: Node3D) -> Node:
	return v.get_node_or_null("PropAnim/Band")


func _strings_of(v: Node3D) -> MeshInstance3D:
	var got := v.find_children("m_strings__harp", "MeshInstance3D", true, false)
	return got[0] if got.size() == 1 else null


func _swings(m: ShaderMaterial) -> Array:
	return Array(m.get_shader_parameter("swing"))


func _run() -> void:
	await frames(5)

	# ---- all of them ----
	var music := PropLib.TYPES.keys().filter(func(t: String) -> bool: return "Music" in PaletteCats.cats(t))
	var silent := music.filter(func(t: String) -> bool: return not t in NOT_PLAYED and PropAnims.verb(t) == "")
	check(music.size() >= 19 and silent.is_empty(), "everything listed under Music does something with E, %d things, but for what is no instrument %s" % [music.size(), silent])
	var players: Array = Band.players()
	var insts := players.map(func(t: String) -> String: return Band.instrument(t))
	check(players.size() == BandMusic.INSTRUMENTS.size() and BandMusic.INSTRUMENTS.all(func(i: String) -> bool: return insts.count(i) == 1), "every part of the band's music has one prop that plays it (%d)" % players.size())
	var no_sound := []
	for i: String in BandMusic.INSTRUMENTS:
		for s in BandMusic.SONGS.size():
			var st := BandMusic.recording(i, s)
			if st == null or not st.loop:
				no_sound.append("%s %d" % [i, s])
	check(no_sound.is_empty(), "...and a recording of it in all %d songs, going round %s" % [BandMusic.SONGS.size(), no_sound])
	check(players.all(func(t: String) -> bool: return PropAnims.kind(t) == "band" and PropAnims.has_state(t) and PropAnims.verb(t) == PropAnims.verb("band_tuba")), "E does the same with every one: \"%s\"" % PropAnims.verb("choir_harp"))
	check(Band.instrument("choir_harp@0.7") == "harp" and Band.instrument("choir_harp#1") == "harp" and Band.instrument("choir_chair") == "", "a small harp and one placed playing are harps too, and a chair is not")

	# ---- the harp's strings ----
	var a: Node3D = PropLib.make_visual("choir_harp")
	var b: Node3D = PropLib.make_visual("choir_harp")
	for v: Node3D in [a, b]:
		root.add_child(v)
	a.position = Vector3(40, 0, 40)
	b.position = Vector3(43, 0, 40)
	var sa := _strings_of(a)
	var sb := _strings_of(b)
	check(sa != null and sb != null and sa.mesh == sb.mesh and sa.material_override == sb.material_override and sa.material_override == HarpStrings.material(), "two harps at rest are the same in every way")
	check(HarpStrings.material() in load("res://scripts/choir_props.gd").materials(), "...and the strings' shader is ready before a round")
	var arr := sa.mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var pts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var numbers := {}
	var foot := {}
	var wrong := 0
	for i in uv.size():
		var s := int(roundf(uv2[i].y))
		numbers[s] = true
		if uv[i].y < 0.001:
			foot[s] = pts[i]
		if absf(uv2[i].y - s) > 0.001 or uv[i].y < -0.001 or uv[i].y > 1.001:
			wrong += 1
	var in_order := true
	for s in range(1, HarpStrings.COUNT):
		in_order = in_order and foot.has(s) and (foot[s] as Vector3).x > (foot[s - 1] as Vector3).x
	check(numbers.size() == HarpStrings.COUNT and wrong == 0 and in_order, "%d strings, numbered from the longest to the shortest" % numbers.size())
	check(HarpStrings.string_of(43) == 0 and HarpStrings.string_of(55) == 7 and HarpStrings.string_of(82) == 23, "seven strings to the octave, from the G at the bottom")
	var beyond := []
	var used := {}
	for s in BandMusic.SONGS.size():
		for e: Array in BandMusic.events(s, "harp"):
			for p: int in e[2]:
				used[HarpStrings.string_of(p)] = true
				if p < 43 or p > 83:
					beyond.append(p)
	check(beyond.is_empty() and used.size() >= 14, "it plays no note it has no string for, on %d of them %s" % [used.size(), beyond])
	var tool_text := FileAccess.get_file_as_string("res://tools/band_stems.py")
	check(("RUN = %d " % HarpStrings.RUN) in tool_text and ("RUN_STEP = %s " % str(HarpStrings.RUN_STEP).trim_prefix("0")) in tool_text, "a run looks as the recording was played")
	var late := []
	var still := []
	for s in BandMusic.SONGS.size():
		for e: Array in BandMusic.events(s, "harp"):
			var now := HarpStrings.swings(s, fposmod(float(e[0]) + 0.03, BandMusic.SONG_LENGTH))
			for p: int in e[2]:
				if now[HarpStrings.string_of(p)] < 0.002:
					late.append([s, e[0], p])
		for k in 320:
			var all := HarpStrings.swings(s, k * 0.1)
			for x in all:
				if x > HarpStrings.WIDE.x or x < 0.0 or not is_finite(x):
					still.append([s, k])
	check(late.is_empty(), "every note's string swings as it sounds %s" % [late.slice(0, 4)])
	check(still.is_empty(), "...and none so far that it meets the next one (28 mm away) %s" % [still.slice(0, 4)])

	for s in BandMusic.SONGS.size():
		BandMusic.put("harp", s, BandMusic.recording("harp", s))
	PropAnims.press(a, "choir_harp", 1)
	await wait_for(func() -> bool: return _band_of(a) != null and _band_of(a)._asp != null and _band_of(a)._asp.playing)
	var band := _band_of(a)
	check(band != null and band.on and band._asp.playing and band.inst == "harp" and band._asp.stream == BandMusic.stem("harp", band.song), "E starts it on its own part of the song")
	if band != null and band._strings != null:
		var swung := {}
		var until := Time.get_ticks_msec() + 4000
		while Time.get_ticks_msec() < until:
			await process_frame
			var w := _swings(band._strings)
			for s in w.size():
				if w[s] > 0.002:
					swung[s] = true
		check(swung.size() >= 4, "its strings swing to the notes, %d of them in four seconds" % swung.size())
		check(_swings(HarpStrings.material()).max() == 0.0 and sb.material_override == HarpStrings.material(), "...and the harp beside it, which nobody plays, does not stir")
		PropAnims.press(a, "choir_harp", 2)
		await frames(3)
		check(not band.on and not band._asp.playing and _swings(band._strings).max() == 0.0, "E again stops it, and the strings are still")
	a.free()
	b.free()

	# ---- a demon who is a harp ----
	main.role = "demon"
	main.start_practice()
	await frames(20)
	var player = main.player
	player.global_position = Vector3(0.0, 0.2, 0.0)
	player.velocity = Vector3.ZERO
	await frames(10)
	player.force_possess("choir_harp")
	await frames(20)
	check(player.possessed_type == "choir_harp" and player.try_animate(), "a demon who is a harp strikes up with E")
	await frames(45)
	var mine = player.visual_root.find_child("Band", true, false)
	await wait_for(func() -> bool: return mine != null and mine._asp != null and mine._asp.playing)
	check(mine != null and mine.on and mine._asp.playing and mine.inst == "harp", "...playing the harp's part")
	check(player.try_animate(), "E again")
	await frames(5)
	check(mine != null and not mine.on and not mine._asp.playing, "...and it stops")

	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "SOME FAILED", failures])
	quit(1 if failures > 0 else 0)
