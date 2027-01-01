# The pipeline cache file Godot saves too long (and then refuses at the next start) is cut to the size its own header
# gives; any other file is left alone (cache_guard.gd `mend`, Dec 20).
#   godot --headless -s res://tests/test_cache_guard.gd
extends SceneTree

const Guard = preload("res://scripts/cache_guard.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")
const Kept = preload("res://scripts/kept_shaders.gd")
const PATH := "user://guard_test.cache"

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _file(magic: int, says: int, holds: int) -> PackedByteArray:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_32(magic)
	f.store_32(says)
	while f.get_position() < Guard.HEADER:
		f.store_8(7)
	for i in holds:
		f.store_8(i % 251)
	f.close()
	return FileAccess.get_file_as_bytes(PATH)


func _initialize() -> void:
	var was := _file(Guard.MAGIC, 1000, 1300)
	check(Guard.mend(PATH), "300 bytes too long: mended")
	check(FileAccess.get_file_as_bytes(PATH) == was.slice(0, Guard.HEADER + 1000), "...to what the header says, the rest untouched")
	check(not Guard.mend(PATH), "...once")
	for e in [[Guard.MAGIC, 1000, 1000, "the right length"], [Guard.MAGIC, 1000, 700, "cut short"], [1, 1000, 1300, "some other file"], [Guard.MAGIC, 0, 300, "an empty one"]]:
		was = _file(e[0], e[1], e[2])
		check(not Guard.mend(PATH) and FileAccess.get_file_as_bytes(PATH) == was, "%s: left alone" % e[3])
	DirAccess.remove_absolute(PATH)
	check(not Guard.mend(PATH), "no file: nothing done")
	var t := Time.get_ticks_msec()
	while not Guard.drained() and Time.get_ticks_msec() - t < 5000:
		OS.delay_msec(1)
	check(Time.get_ticks_msec() - t < 5000, "an idle thread pool counts as drained")
	_kept()
	_soon()
	_saved()
	_shown()
	_looks()
	await _heard_of()
	await _not_seen_to_end()
	print("\n%s: %d failure(s)" % ["ALL PASSED" if failures == 0 else "FAILURES", failures])
	BgTasks.finish_all()   # (as main._exit_tree does: a task never waited for crashes the engine as it closes)
	quit(1 if failures else 0)


# As the game closes, what was drawn is only written down if the pipelines were saved after it.
func _saved() -> void:
	var dir := "user://" + RenderingServer.get_current_rendering_driver_name()
	DirAccess.make_dir_recursive_absolute(dir)
	var p := dir.path_join("pipelines.guard_test.cache")
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_8(1)
	f.close()
	var now := Time.get_unix_time_from_system()
	check(Guard.saved_since(now - 60.0) and Guard.saved_within(60.0), "pipelines saved a moment ago hold what was drawn before")
	check(not Guard.saved_since(now + 60.0), "...and not what is drawn later")
	DirAccess.remove_absolute(p)


# Which sets this PC has shown all of (first_draw.gd): kept from start to start, forgotten with the pipelines.
func _shown() -> void:
	var FirstDraw := preload("res://scripts/first_draw.gd")
	var Graphics := preload("res://scripts/graphics.gd")
	FirstDraw.shown_file = "user://guard_test_sets.txt"
	FirstDraw.forget_shown()
	FirstDraw.fresh = false
	check(not FirstDraw.known("title"), "a set never shown is not known, though the last start left its pipelines")
	FirstDraw.now_known("title")
	FirstDraw.now_known("title")
	FirstDraw.now_known("map user://maps/a b.json")
	check(FirstDraw.known("title") and FirstDraw.known("map user://maps/a b.json") and not FirstDraw.known("map user://maps/c.json"), "one shown is, and no other")
	check(FirstDraw._shown().size() == 2, "...written down once")
	FirstDraw.fresh = true
	check(not FirstDraw.known("title"), "without the last start's pipelines none is")
	FirstDraw.fresh = false
	var was := Graphics.quality
	Graphics.quality = (was + 1) % 3
	check(not FirstDraw.known("title"), "...nor with other graphics settings")
	Graphics.quality = was
	FirstDraw.forget_shown()
	check(not FirstDraw.known("title"), "...nor once they are forgotten")


# What this PC has drawn, look by look (first_draw.gd): the same number for the same look made another time, another one for whatever makes another pipeline.
func _looks() -> void:
	var FirstDraw := preload("res://scripts/first_draw.gd")
	var Graphics := preload("res://scripts/graphics.gd")
	FirstDraw.looks_file = "user://guard_test_looks.bin"
	FirstDraw.forget_looks()
	var a := _look_of("shader_type spatial;\nvoid fragment() { ALBEDO = vec3(0.5); }", Color.RED)
	var b := _look_of("shader_type spatial;\nvoid fragment() { ALBEDO = vec3(0.5); }", Color.BLUE)
	var other := _look_of("shader_type spatial;\nvoid fragment() { ALBEDO = vec3(0.6); }", Color.RED)
	check(not FirstDraw.drawn(a), "a look never drawn is not known")
	FirstDraw.now_drawn([a])
	check(FirstDraw.drawn(a) and FirstDraw.drawn(b), "drawn once it is, and so is the same made another time in another color")
	check(not FirstDraw.drawn(other), "...but not one with other code")
	var plain: MeshInstance3D = b.get_child(0)
	var m: StandardMaterial3D = plain.material_override
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	check(not FirstDraw.drawn(b), "...nor a plain material that has become see-through")
	m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	m.normal_enabled = true
	check(not FirstDraw.drawn(b), "...or bumpy")
	m.normal_enabled = false
	check(FirstDraw.drawn(b), "...and it is again once that is taken back")
	b.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	check(not FirstDraw.drawn(b), "...nor one that fades with distance")
	b.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	var ball := b.mesh
	b.mesh = QuadMesh.new()
	check(FirstDraw.drawn(b), "...but a square instead of a ball needs nothing new: the engine lays them out alike")
	var own := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
	own.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	b.mesh = own
	check(not FirstDraw.drawn(b), "...nor another kind of mesh")
	b.mesh = ball
	var was := Graphics.quality
	Graphics.quality = (was + 1) % 3
	check(not FirstDraw.drawn(a), "...nor with other graphics settings")
	Graphics.quality = was
	FirstDraw.how = "another way"
	check(not FirstDraw.drawn(a), "...nor with shaders put into the driver's words another way")
	FirstDraw.how = ""
	FirstDraw.keep_looks()
	FirstDraw._drawn = {}
	FirstDraw._drawn_read = false
	check(FirstDraw.drawn(a) and not FirstDraw.drawn(other), "written down and read again: the same")
	FirstDraw.now_drawn([other])
	FirstDraw._drawn = {}
	FirstDraw._drawn_read = false
	check(not FirstDraw.drawn(other), "what was drawn since the pipelines were saved last is not known after a crash")
	FirstDraw.forget_looks()
	check(not FirstDraw.drawn(a) and not FileAccess.file_exists(FirstDraw.looks_file), "without the pipelines none is")
	for n in [a, b, other]:
		n.free()


# Two meshes: one with code of its own, and one with a plain material.
func _look_of(code: String, c: Color) -> MeshInstance3D:
	var s := Shader.new()
	s.code = code
	var m := ShaderMaterial.new()
	m.shader = s
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.material_override = m
	var plain := MeshInstance3D.new()
	plain.mesh = BoxMesh.new()
	var sm := StandardMaterial3D.new()
	sm.albedo_color = c
	plain.material_override = sm
	mi.add_child(plain)
	return mi


# What a worker made for a map is known as soon as nobody is at its pipelines any more, and not before (first_draw.gd `_hear`).
func _heard_of() -> void:
	var FirstDraw := preload("res://scripts/first_draw.gd")
	var Graphics := preload("res://scripts/graphics.gd")
	var Bg := FirstDraw.BgTasks
	FirstDraw.looks_file = "user://guard_test_looks.bin"
	FirstDraw.forget_looks()
	FirstDraw.settings_now()
	FirstDraw._eye = SubViewport.new()
	root.add_child(FirstDraw._eye)
	await process_frame   # (nothing is in the tree before the first one)
	FirstDraw._turned = ["a look"]
	var go := [false]
	var now := Time.get_ticks_msec()
	FirstDraw._hear(Bg.mark(), true, now)
	var its_pipeline := WorkerThreadPool.add_task(func(): while not go[0]: OS.delay_msec(2))
	for busy: bool in [true, false]:
		go[0] = not busy
		while not busy and not WorkerThreadPool.is_task_completed(its_pipeline):
			await process_frame
		for i in 2:   # (the picture comes, the engine is asked, and answers)
			await process_frame
			await process_frame
			now += 5000   # (it asks again only after a while)
			FirstDraw._hear(Bg.mark(), true, now)
			while FirstDraw._heard_round >= 0 and not WorkerThreadPool.is_task_completed(FirstDraw._heard_round):
				await process_frame
		FirstDraw._hear(Bg.mark(), true, now)
		check(FirstDraw.has_drawn("a look", FirstDraw._as_set) != busy, "a look made on a worker is %s while its pipeline is %s" % [["known", "not known"][int(busy)], ["there", "being made"][int(busy)]])
	WorkerThreadPool.wait_for_task_completion(its_pipeline)
	FirstDraw._turned = ["another"]
	FirstDraw._hear(Bg.mark(), true, now)
	var was: int = Graphics.quality
	Graphics.quality = (was + 1) % 3
	FirstDraw.settings_now()
	check(FirstDraw._heard.is_empty() and FirstDraw._turned.is_empty(), "...and what was on its way as the graphics setting changed is forgotten")
	Graphics.quality = was
	FirstDraw.settings_now()
	FirstDraw._eye.queue_free()
	FirstDraw.forget_looks()


# One that a picture has waited for is a number the engine knows nothing of any more: nobody waits for it, and for one that is still being made they do (first_draw.gd `_ask_round`; the loading
# screen stayed for 5 s more behind ten that had long been there. Dec 31).
func _not_seen_to_end() -> void:
	var FirstDraw := preload("res://scripts/first_draw.gd")
	var Bg := FirstDraw.BgTasks
	var go := [false]
	var from := Bg.mark()
	var at_work := WorkerThreadPool.add_task(func(): while not go[0]: OS.delay_msec(2))
	for i in 3:
		WorkerThreadPool.wait_for_task_completion(WorkerThreadPool.add_task(func(): pass))
	var till := Bg.mark()
	FirstDraw._lots = [[from + 1, till, 4, 0, till, 1, {}]]
	FirstDraw.asked += 4
	FirstDraw._ask_round(1 + FirstDraw.ASK_MS)
	check(FirstDraw._round < 0 and FirstDraw.on_the_way() == 4, "only after a moment the engine is asked who is at four pipelines that haven't been seen to end")
	var now := 1
	for busy: bool in [true, false]:
		go[0] = not busy
		while not busy and not WorkerThreadPool.is_task_completed(at_work):
			await process_frame
		now += 1 + FirstDraw.ASK_MS
		FirstDraw._ask_round(now)
		while not WorkerThreadPool.is_task_completed(FirstDraw._round):
			await process_frame
		FirstDraw._ask_round(now)
		check(FirstDraw.on_the_way() == int(busy) and FirstDraw._lots.size() == int(busy), "...%s" % ["three were there long ago, and one is being made: that one is waited for" if busy else "then it is there too, and nobody waits any more"])
	WorkerThreadPool.wait_for_task_completion(at_work)


# One material of each kind is kept (kept_shaders.gd): never two for one shader, or they would pile up map after map.
func _kept() -> void:
	var plain := StandardMaterial3D.new()
	Kept.keep(plain)
	var had := Kept.count()
	var red := StandardMaterial3D.new()
	red.albedo_color = Color.RED
	red.roughness = 0.2
	red.albedo_texture = GradientTexture2D.new()
	Kept.keep(red)
	check(had == 1 and Kept.count() == had, "a plain material is kept, one of another color, shine and picture is the same kind")
	var kinds := {Kept.kind_of(plain): true}
	for change: Array in [["transparency", BaseMaterial3D.TRANSPARENCY_ALPHA], ["cull_mode", BaseMaterial3D.CULL_DISABLED], ["shading_mode", BaseMaterial3D.SHADING_MODE_UNSHADED],
			["emission_enabled", true], ["normal_enabled", true], ["vertex_color_use_as_albedo", true], ["uv1_triplanar", true], ["billboard_mode", BaseMaterial3D.BILLBOARD_ENABLED],
			["blend_mode", BaseMaterial3D.BLEND_MODE_ADD], ["texture_filter", BaseMaterial3D.TEXTURE_FILTER_NEAREST], ["no_depth_test", true], ["rim_enabled", true]]:
		var other := StandardMaterial3D.new()
		other.set(change[0], change[1])
		kinds[Kept.kind_of(other)] = true
	check(kinds.size() == 13, "...one that is seen through, lit from within and so on is another (%d of 13)" % kinds.size())
	var under := ShaderMaterial.new()
	under.shader = Shader.new()
	red.next_pass = under
	Kept.keep(red)
	check(Kept.count() == had + 1, "...and what is drawn over it is kept with it")


# The pipelines saved as soon as the next one is done, and then as ever.
func _soon() -> void:
	var was = ProjectSettings.get_setting(Guard.SAVE_SETTING)
	Guard.save_soon()
	check(float(ProjectSettings.get_setting(Guard.SAVE_SETTING)) == 0.0, "a map is there: the next pipeline that is done has them saved")
	Guard.save_soon()
	Guard.tick()
	check(float(ProjectSettings.get_setting(Guard.SAVE_SETTING)) == 0.0, "...asked twice is asked once")
	Guard._save_till = 1
	Guard.tick()
	check(is_equal_approx(float(ProjectSettings.get_setting(Guard.SAVE_SETTING)), float(was)), "...and after a moment it is every so many MB again")
