# The lists of looks and their stand-ins (looks_ahead.gd): a look is told, written down, read back and made again as the same one; the list that comes with the
# game; and what happens in the menu, as far as that goes without a graphics card. (Every look of a whole map: tests/test_piece_copies.gd.)
extends SceneTree

const LooksAhead = preload("res://scripts/looks_ahead.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")
const Ahead = preload("res://scripts/finished_ahead.gd")
const BgTasks = preload("res://scripts/bg_tasks.gd")
const ShaderAhead = preload("res://scripts/shader_ahead.gd")
const FILE := "user://looks_test.looks"
const PACK := "user://looks_test.pack"
var fails := 0


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	fails += 0 if ok else 1


func _init() -> void:
	_run.call_deferred()


func _shader(line: String) -> Shader:
	var s := Shader.new()
	s.code = "shader_type spatial;\nvoid fragment() { ALBEDO = vec3(%s); }\n" % line
	return s


# A few of every sort: [what it is, the thing].
func _things() -> Array:
	var out := []
	var tool := SurfaceTool.new()
	for sort in ["bare", "coloured", "own values", "boned", "squeezed"]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		if sort == "own values":
			tool.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
		for v in [Vector3.ZERO, Vector3.RIGHT, Vector3.UP]:
			tool.set_normal(Vector3.BACK)
			tool.set_uv(Vector2(v.x, v.y))
			if sort == "coloured":
				tool.set_color(Color.RED)
			if sort == "own values":
				tool.set_custom(0, Color.BLUE)
			if sort == "boned":
				tool.set_bones([0, 0, 0, 0])
				tool.set_weights([1.0, 0.0, 0.0, 0.0])
			tool.add_vertex(v)
		tool.index()
		if sort == "squeezed":   # (a layout without tangents is not)
			tool.generate_tangents()
		var mesh := tool.commit(null, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if sort == "squeezed" else 0)
		var m := ShaderMaterial.new()
		m.shader = _shader("0.5")
		mesh.surface_set_material(0, m)
		var g := MeshInstance3D.new()
		g.mesh = mesh
		out.append([sort, g])
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_texture = GradientTexture2D.new()
	glass.next_pass = ShaderMaterial.new()
	(glass.next_pass as ShaderMaterial).shader = _shader("0.25")
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.material_override = glass
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.append(["a box of glass with a second pass", box])
	var many := MultiMeshInstance3D.new()
	many.multimesh = MultiMesh.new()
	many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	many.multimesh.use_custom_data = true
	many.multimesh.mesh = (out[0][1] as MeshInstance3D).mesh
	many.multimesh.instance_count = 3
	many.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	out.append(["a crowd that fades with distance", many])
	return out


func _run() -> void:
	var root_node := Node3D.new()
	var looks := {}
	var texts := {}
	var each := {}
	for e: Array in _things():
		root_node.add_child(e[1])
		each[e[0]] = FirstDraw._look(e[1], {})
	LooksAhead.of(root_node, looks, texts)
	check(looks.size() == each.size() and each.values().all(func(k): return looks.has(k)), "every sort is on the list (%d of %d: %s)" % [looks.size(), each.size(),
			each.keys().map(func(s): return "%s %s" % [s, each[s].right(40)]) if looks.size() != each.size() else ""])
	check(texts.size() == 2, "each shader's text once (%d)" % texts.size())
	check(LooksAhead.write(FILE, "somewhere", looks, texts), "written")
	var got = LooksAhead.read(FILE)
	check(got != null and got[0] == "somewhere" and str(got[1]) == str(looks) and got[2] == texts, "read back the same")
	var shaders := {}
	for t: String in got[2]:
		shaders[t] = Shader.new()
		shaders[t].code = got[2][t]
	for what: String in each:
		var how: Array = got[1][each[what]]
		check(LooksAhead._needs(how).all(func(t): return texts.has(t)), "%s: its texts are there" % what)
		var n := LooksAhead.stand_in(how, shaders)
		check(FirstDraw._look(n, {}) == each[what], "%s: the stand-in is the same look" % what)
		check(not n.is_inside_tree() and n.get_child_count() == 0, "%s: a thing by itself, in no world" % what)
		n.free()
	root_node.free()
	check(LooksAhead.read("user://no such.looks") == null, "no file, no list")
	_pack(looks, texts)
	_menu()
	_waits()
	for f in [FILE, PACK]:
		DirAccess.remove_absolute(f)
	print("ALL PASSED" if fails == 0 else "FAILURES: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)


# The list of the game's own maps.
func _pack(looks: Dictionary, texts: Dictionary) -> void:
	var every := looks.keys().map(func(k): return [k, looks[k]])
	var first: String = load("res://scripts/map_data.gd").BUILT_IN[0]
	Ahead.store_file(PACK, [{"res://maps/one.json 1": PackedInt32Array([0, 2]), "%s 1" % first: PackedInt32Array([1]), "%s 1" % LooksAhead.EVERY: PackedInt32Array([0, 1, 2])}, every, texts, 1])
	LooksAhead.pack = PACK
	check(LooksAhead.comes_along("res://maps/one.json", 1), "a map of the pack's")
	check(not LooksAhead.comes_along("res://maps/one.json", 2) and not LooksAhead.comes_along("res://maps/two.json", 1), "not on another setting, and no other map")
	LooksAhead._fetch("res://maps/one.json 1")
	check(LooksAhead._read_in[1].keys() == [every[0][0], every[2][0]], "it has its looks, those only")
	LooksAhead._pack = []
	LooksAhead._read_in = []
	LooksAhead._fetch("res://maps/one.json 1")
	check(LooksAhead._read_in.size() == 3 and LooksAhead._read_in[1].size() == 2, "read again when it is needed again")
	# (what one of every piece draws is for the maps players build themselves, and comes after all the maps)
	LooksAhead._find(1, "no such settings")
	check(LooksAhead._lists.has("%s 1" % first) and LooksAhead._lists[0] == "%s 1" % LooksAhead.EVERY and LooksAhead._lists.size() > 1, "the list of every piece is gone through last")
	check(LooksAhead._to_come == 3, "...and what is in two lists counts once (%d)" % LooksAhead._to_come)
	var quality: int = load("res://scripts/graphics.gd").quality
	var own := "user://looks_test_mine.json"
	FileAccess.open(own, FileAccess.WRITE).store_string("{}")
	check(not LooksAhead.is_ready(own), "a map nobody has a list of is not ready")
	LooksAhead._through.append("%s %d" % [LooksAhead.EVERY, quality])
	check(LooksAhead.is_ready(own), "...and is once every piece was gone through")
	DirAccess.remove_absolute(own)
	LooksAhead.all = 4
	LooksAhead.done = 1
	LooksAhead._look_for_room(LooksAhead.ROOM_MB - 1)
	check(LooksAhead.short and LooksAhead.far() == 1.0, "with little memory left nothing more is made ready, and the menu says nothing of it")
	LooksAhead._look_for_room(LooksAhead.ROOM_MB + 1)
	check(LooksAhead.short, "...not till there is a good deal more")
	LooksAhead._look_for_room(LooksAhead.ROOM_MB * 2)
	check(not LooksAhead.short and LooksAhead.far() < 1.0, "...then it goes on")
	LooksAhead._look_for_room(0)
	check(not LooksAhead.short, "(a system that doesn't say is taken to have enough)")
	LooksAhead.all = 0
	LooksAhead.done = 0
	LooksAhead._start_over()
	LooksAhead._pack = []
	LooksAhead._fetch("res://maps/one.json 1")


# A shader this PC has drawn with before is known by its text, and nobody waits for it or counts it.
func _turns() -> void:
	FirstDraw._as_set = FirstDraw._set_up(null)
	var text := "shader_type spatial;\nvoid fragment() { ALBEDO = vec3(0.31); }"
	FirstDraw.new_texts = 0
	check(not FirstDraw.knows(text), "a shader nobody has drawn with here is not known")
	FirstDraw.met(text)
	check(FirstDraw.new_texts == 1, "...and counts as new for this map")
	FirstDraw.now_known_texts([FirstDraw.name_of(text)])
	FirstDraw.met(text)
	check(FirstDraw.knows(text) and FirstDraw.new_texts == 1, "made ready in the menu it is known, and doesn't count")
	FirstDraw._as_set += " another"
	check(not FirstDraw.knows(text), "on other settings it isn't")
	FirstDraw._as_set = FirstDraw._set_up(null)
	# (given to its materials some frames ago, and nothing on its way any more)
	var other := text.replace("0.31", "0.32")
	FirstDraw._met[FirstDraw.name_of(other)] = FirstDraw.pictures() - 10
	FirstDraw._idle_since = Time.get_ticks_msec()
	FirstDraw._look_on()
	check(FirstDraw.knows(other) and FirstDraw._met.is_empty(), "one that was drawn is known from then on")
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.material_override = ShaderMaterial.new()
	m.material_override.shader = Shader.new()
	m.material_override.shader.code = text.replace("0.31", "0.33")
	FirstDraw.now_drawn([m])
	check(FirstDraw.knows(m.material_override.shader.code), "...and so is one that was on a map somebody played on")
	m.free()
	FirstDraw.asked = 40
	FirstDraw.ready = 40
	FirstDraw.begin()
	FirstDraw.asked = 60
	FirstDraw.ready = 50
	check(FirstDraw.new_texts == 0 and is_equal_approx(FirstDraw.progress(0), 0.5) and is_equal_approx(FirstDraw.progress(5), 0.25), "how far the driver is counts from where the map began")
	FirstDraw.asked = 0
	FirstDraw.ready = 0
	FirstDraw._base = 0


# Whoever waits for the graphics driver never keeps the last threads that could do its work, and nothing is left over as the game closes.
func _waits() -> void:
	var threads := BgTasks.pool_size()
	var was := FirstDraw._watching
	FirstDraw._watching = true
	FirstDraw._room = 1
	check(FirstDraw.has_room() and FirstDraw.take_room() and FirstDraw._room == 1 - FirstDraw.A_LOOK, "there is room for one more look: it is taken")
	check(not FirstDraw.has_room() and not FirstDraw.take_room() and FirstDraw._room == 1 - FirstDraw.A_LOOK, "...and then there is none")
	FirstDraw._looked = Time.get_ticks_msec() + 600000   # (as if the main thread looked every frame, and never found any)
	FirstDraw._moved = FirstDraw._looked
	for i in threads - 1:
		BgTasks.hold(true)
	check(not BgTasks.may_wait(), "all but one of the pool's %d threads stand still" % threads)
	var t := Time.get_ticks_msec()
	FirstDraw.wait_for_room()
	check(Time.get_ticks_msec() - t < 1000, "...so the next one doesn't wait as well")
	for i in threads - 1:
		BgTasks.hold(false)
	check(BgTasks._held == 0 and BgTasks.may_wait() == (threads > 1), "(all of them at work again)")
	FirstDraw._moved = Time.get_ticks_msec() - FirstDraw.STUCK_MS - 1
	t = Time.get_ticks_msec()
	FirstDraw.wait_for_room()
	check(Time.get_ticks_msec() - t < 1000 and BgTasks._held == 0, "nobody waits when nothing has moved for a while")
	FirstDraw._watching = was
	FirstDraw._taken = [0, 0]
	var n := Node3D.new()
	LooksAhead._out = [[n, 1, 0, -1], [null, 2, 0, -1]]
	LooksAhead.let_go()
	check(not is_instance_valid(n) and LooksAhead._out.is_empty(), "closing the game frees the stand-ins")
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	ShaderAhead._giving = [sh, [m]]
	ShaderAhead.sure(m)
	ShaderAhead._giving = []
	check(m.shader == sh, "a material that waits for its turn to get its shader gets it at once when somebody can't wait")
	check(load("res://scripts/piece_copies.gd").free_mb() > 0, "the PC says how much memory it has left")


# Which of a list's looks are new here, the longest shader first; and other settings start over.
func _menu() -> void:
	FirstDraw.looks_file = "user://looks_test.bin"
	var its: Dictionary = LooksAhead._read_in[1]
	LooksAhead._now = "res://maps/one.json 1"
	LooksAhead._begin()
	check(LooksAhead._todo.size() == 2 and LooksAhead.all == 2 and LooksAhead.far() == 0.0, "two looks are new here")
	LooksAhead._todo = []
	FirstDraw._note(FirstDraw._number_of(its.keys()[0], root))
	LooksAhead._read_in = ["", its, LooksAhead._pack[2]]
	LooksAhead.all = 0
	LooksAhead._begin()
	check(LooksAhead._todo.size() == 1 and LooksAhead._todo[0][1] == its.keys()[1], "one that this PC has drawn isn't made again")
	var graphics = load("res://scripts/graphics.gd")
	var was: int = graphics.quality
	graphics.quality = 2 if was != 2 else 1
	check(LooksAhead._set != FirstDraw._set_up(null), "other settings are noticed")
	LooksAhead._start_over()
	check(LooksAhead._todo.is_empty() and LooksAhead.far() == 1.0 and LooksAhead._lists.is_empty(), "...and it starts over")
	graphics.quality = was
	LooksAhead.tick(true)
	check(LooksAhead._task == -1, "nothing at all without a window")
	const SAVE := "rendering/rendering_device/pipeline_cache/save_chunk_size_mb"
	var every = ProjectSettings.get_setting(SAVE)
	LooksAhead._saving(true)
	check(ProjectSettings.get_setting(SAVE) == LooksAhead.SAVE_MB, "while it is at it the engine saves less often")
	LooksAhead.BgTasks.stopping = true
	ProjectSettings.set_setting(SAVE, 1000000.0)   # (cache_guard.gd as the game closes)
	LooksAhead._saving(false)
	check(ProjectSettings.get_setting(SAVE) == 1000000.0, "...and not at all once the game closes")
	LooksAhead.BgTasks.stopping = false
	LooksAhead._saves = 0.0
	ProjectSettings.set_setting(SAVE, every)
	_turns()
	FirstDraw._drawn.clear()
	FirstDraw.looks_file = FirstDraw.LOOKS
