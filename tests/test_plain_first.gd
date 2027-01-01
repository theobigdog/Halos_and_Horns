# Into a new map as soon as its pieces stand (plain_first.gd), as far as that goes without a graphics card: the table of colors that comes with the game, what a
# surface is known by in it, and what is drawn plain, as far as one sees through it, or not at all.
#   godot --headless -s res://tests/test_plain_first.gd
extends SceneTree

const PlainFirst = preload("res://scripts/plain_first.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")
var failures := 0

# As much of the game as plain_first.gd asks after.
class Game extends Node:
	enum State {LOBBY, HIDING, HUNTING, ENDED}
	var title_screen = null
	var state := State.HUNTING
	var FxWarmup = preload("res://scripts/fx_warmup.gd")


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	failures += 0 if cond else 1


func _init() -> void:
	_run.call_deferred()


func _material(text: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial;\n" + text
	return m


# A box with that on it, made anew: [mesh, material].
func _box(size: Vector3, tone: Color, wind := 0.0) -> Array:
	var tool := SurfaceTool.new()
	var box := BoxMesh.new()
	box.size = size
	tool.create_from(box, 0)
	var m := _material("uniform vec4 tone : source_color;\nuniform float wind = 1.0;\nvoid fragment() { ALBEDO = tone.rgb * wind; }\n")
	m.set_shader_parameter("tone", tone)
	m.set_shader_parameter("wind", wind)
	return [tool.commit(), m]


# What gets other materials while it is still plain: E on a prop, the end of one's own invisibility.
func _changes(one: Array) -> void:
	var game := Game.new()
	root.add_child(game)
	PlainFirst._main = game
	PlainFirst._set = FirstDraw._set_up(null)
	PlainFirst.busy = true
	var lamp := MeshInstance3D.new()
	lamp.mesh = one[0]
	lamp.material_override = one[1]
	game.add_child(lamp)
	var look := func() -> String:
		PlainFirst._before_picture()
		return PlainFirst._of.get(lamp.get_instance_id(), "")
	PlainFirst._new = [lamp]
	var dark: String = look.call()
	PlainFirst.again(lamp)
	lamp.material_override = _material("void fragment() { EMISSION = vec3(1.0); }")
	var lit: String = look.call()
	var had := [PlainFirst._looks[dark][PlainFirst.NODES].size(), PlainFirst._looks[lit][PlainFirst.NODES].size()] if dark != "" and lit != "" else []
	lamp.material_override = one[1]
	check(dark != "" and lit != "" and lit != dark and had == [0, 1], "a plain lamp that is lit goes on being plain, among those that look like it now")
	check(look.call() == dark and PlainFirst._looks[dark][PlainFirst.NODES] == [lamp] and PlainFirst._looks[lit][PlainFirst.NODES].is_empty() and PlainFirst.is_plain(game), "...and put out again it is among the first ones")
	lamp.set_meta(PlainFirst.GHOST, true)
	lamp.material_override = _material("void fragment() { EMISSION = vec3(1.0); }")
	check(look.call() == dark, "...but not while it is drawn as a ghost")
	PlainFirst._restless.clear()
	# a body whose look is there, but that was in no world yet, comes into a view of its own
	var view := SubViewport.new()
	view.own_world_3d = true
	root.add_child(view)
	var arm := MeshInstance3D.new()
	view.add_child(arm)
	PlainFirst._outside[arm.get_instance_id()] = arm
	PlainFirst._new = [arm]
	PlainFirst._before_picture()
	check(PlainFirst._outside.is_empty() and not PlainFirst._of.has(arm.get_instance_id()), "a body that is shown somewhere else (the Wardrobe, a picture of an outfit) has its own look there")
	PlainFirst.busy = false
	for d in [PlainFirst._looks, PlainFirst._of, PlainFirst._kinds, PlainFirst._mats, PlainFirst._paint]:
		d.clear()
	PlainFirst._left = 0
	PlainFirst._main = null
	game.free()
	view.free()


# Which of these tasks is the engine still at? (One whose end somebody has waited for is unknown to it, and "not completed".)
func _who_is_at_it() -> void:
	var go := [false]
	var slow := WorkerThreadPool.add_task(func() -> void:
		while not go[0]:
			OS.delay_msec(2))
	var over := WorkerThreadPool.add_task(func() -> void: pass)
	WorkerThreadPool.wait_for_task_completion(over)
	var done := WorkerThreadPool.add_task(func() -> void: pass)
	while not WorkerThreadPool.is_task_completed(done):
		OS.delay_msec(1)
	var says := []
	var id := BgTasks.add(BgTasks.who_is_at_it.bind([slow, over, done], says), "", true)
	while not WorkerThreadPool.is_task_completed(id):
		OS.delay_msec(1)
	check(says == [slow] and Engine.print_error_messages, "of three tasks, one at work, one over and one waited for, only the first is still at it")
	go[0] = true
	WorkerThreadPool.wait_for_task_completion(slow)
	WorkerThreadPool.wait_for_task_completion(done)


# While somebody waits, the small views with a world of their own draw nothing either, and nobody keeps a picture of that.
func _meanwhile() -> void:
	var game := Game.new()
	root.add_child(game)
	var views: Array[SubViewport] = []
	for i in 3:
		views.append(SubViewport.new())
		PlainFirst.rests(views[i])
	root.add_child(views[0])
	PlainFirst.begun = true
	PlainFirst._hold(game)
	root.add_child(views[1])   # (the lobby's figures come as its page opens)
	check(root.disable_3d and views[0].disable_3d and views[1].disable_3d, "while somebody waits no small view draws, nor one that comes meanwhile")
	var thumbs = load("res://scripts/outfit_thumbs.gd").new()
	thumbs._view = views[0]
	var taken := [false]
	(func() -> void:
		await thumbs._drawn(2)
		taken[0] = true).call()
	for i in 5:
		RenderingServer.frame_post_draw.emit()
	var early: bool = taken[0]
	PlainFirst.go_on(game)
	root.add_child(views[2])
	check(not root.disable_3d and not views.any(func(v: SubViewport): return v.disable_3d), "...and all of them do again afterwards")
	RenderingServer.frame_post_draw.emit()
	early = early or taken[0]
	RenderingServer.frame_post_draw.emit()
	check(not early and taken[0], "...a picture of an outfit is taken so many pictures after that, not of nothing")
	var builder: GDScript = load("res://scripts/body_builder.gd")
	var of_builder: Array = builder._views()
	var figure = load("res://scripts/wardrobe.gd").Preview.new()
	check(of_builder.size() == 2 and (of_builder + [figure._view]).all(func(v): return v.is_in_group(PlainFirst.RESTS)), "...the lobby's figures are among them, and where a body is drawn for the first time")
	figure.free()
	thumbs.free()
	# (a body that is just being drawn for the first time as somebody begins to wait, at whatever moment of it: not one of its views is through with it before that is over)
	var PieceCache: GDScript = load("res://scripts/piece_cache.gd")
	PieceCache.dir = "user://plain_first_test/"   # (what is known there by then isn't the game's)
	var through := []
	for at in 24:
		var body := Node3D.new()
		for i in 3:
			body.add_child(MeshInstance3D.new())
		var before: int = builder.predrawn
		builder._draw_once(body, "a body %d" % at)
		for i in at:
			await process_frame
		var modes := func() -> Array: return of_builder.map(func(v): return v.render_target_update_mode)
		var was: Array = modes.call()
		if builder.predrawn == before:   # (not done with already)
			PlainFirst.waits += 1
			PlainFirst.begun = true
			PlainFirst._hold(game)
			for i in 20:
				await process_frame
			if modes.call() != was and not (was.max() == SubViewport.UPDATE_DISABLED) or builder.predrawn != before:
				through.append(at)
			PlainFirst.go_on(game)
		var till := Time.get_ticks_msec() + 10000   # (by the clock: a busy PC has hundreds of these pictures while its pool gets round to it)
		while builder.predrawn == before and Time.get_ticks_msec() < till:
			await process_frame
		if builder.predrawn != before + 1:
			through.append("%d: never" % at)
	check(through.is_empty(), "a body's first picture begins once more after such a wait %s" % [through])
	for f in DirAccess.get_files_at(PieceCache.dir):
		DirAccess.remove_absolute(PieceCache.dir + f)
	for v in views:
		v.free()
	game.free()


func _run() -> void:
	PlainFirst.begin(null)
	PlainFirst.at_once(null)
	check(not PlainFirst.begun and not PlainFirst.busy and not PlainFirst.at_it(), "without a graphics card nothing is ever plain")

	# the table
	var b := FileAccess.get_file_as_bytes(PlainFirst.TABLE)
	var n := b.decode_u32(0) if b.size() >= 4 else 0
	check(n > 5000 and b.size() == 4 + n * 16, "the table of colors comes with the game: %d of them" % n)
	PlainFirst._read_table()
	var names: PackedInt64Array = PlainFirst._names
	var in_order := names.size() == n
	for i in range(1, names.size()):
		in_order = in_order and names[i] > names[i - 1]
	check(in_order, "...each once, in order (it is looked for by halves)")
	var there := 0
	var all := 0
	var types: Array = PropLib.type_names()
	for i in range(0, types.size(), 6):
		var prop: Node = PropLib.make_visual(types[i])
		for g: GeometryInstance3D in FirstDraw.parts(prop):
			var mesh: Mesh = PlainFirst._mesh_of(g)
			for s in mesh.get_surface_count() if mesh != null else 0:
				var m: Material = PlainFirst._material_on(g, mesh, s)
				if PlainFirst._sort(m) != PlainFirst.UNSEEN:
					all += 1
					var name: int = PlainFirst.paint_name(mesh, s, m)
					var at := names.bsearch(name)
					there += int(at < names.size() and names[at] == name)
		prop.free()
	check(all > 50 and there > all * 0.9, "%d of %d surfaces of every sixth prop are in it (too few: their shaders have changed since, and tools/plain_colors.gd has to make it again)" % [there, all])

	# what a surface is known by
	var one := _box(Vector3(1, 2, 3), Color.RED)
	var same := _box(Vector3(1, 2, 3), Color.RED, 0.7)
	var its: int = PlainFirst.paint_name(one[0], 0, one[1])
	check(its == PlainFirst.paint_name(same[0], 0, same[1]), "the same thing made again is known by the same number, whatever the wind")
	var other := _box(Vector3(1, 2, 3), Color.BLUE)
	var bigger := _box(Vector3(1, 2, 4), Color.RED)
	check(its != PlainFirst.paint_name(other[0], 0, other[1]) and its != PlainFirst.paint_name(bigger[0], 0, bigger[1]), "...in another color or size by another")
	check(PlainFirst._guess(one[1]).is_equal_approx(Color.RED), "one that isn't in the table gets the color it was given")

	# what is drawn of it meanwhile
	var sorts := {
		"void fragment() { ALBEDO = vec3(0.5); } // no ALPHA here": PlainFirst.SOLID,
		"void fragment() { ALPHA = 0.5; ALPHA_SCISSOR_THRESHOLD = 0.5; }": PlainFirst.CUT,
		"void fragment() { if (UV.x > 0.5) { discard; } }": PlainFirst.CUT,
		"void fragment() { ALPHA = 0.5; }": PlainFirst.THROUGH,
		"render_mode blend_add;\nvoid fragment() { ALBEDO = vec3(1.0); }": PlainFirst.UNSEEN,
		"void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }": PlainFirst.UNSEEN,
	}
	var right := 0
	for text: String in sorts:
		right += int(PlainFirst._sort(_material(text)) == sorts[text])
	check(right == sorts.size() and PlainFirst._sort(StandardMaterial3D.new()) == PlainFirst.SOLID, "solid, cut out, seen through and only light are told apart (%d of %d)" % [right, sorts.size()])
	check(PlainFirst._paint_of(Color(0.5, 0.2, 0.1)) == PlainFirst._paint_of(Color(0.5, 0.2, 0.1)) and PlainFirst._paint_of(Color(0.5, 0.2, 0.1)) != PlainFirst._paint_of(Color(0.5, 0.2, 0.9)), "one paint for each color")
	check(PlainFirst.hidden().get_shader_parameter("size") == 0.0, "...and one in which nothing is to be seen")
	_changes(one)
	_who_is_at_it()
	await _meanwhile()
	BgTasks.finish_all()
	print("ALL PASSED" if failures == 0 else "FAILURES: %d failure(s)" % failures)
	quit(mini(failures, 1))
