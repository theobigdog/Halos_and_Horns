# The lists of looks and their stand-ins (looks_ahead.gd): a look is told, written down, read back and made again as the same one; the list that comes with the
# game; and what happens in the menu, as far as that goes without a graphics card. (Every look of a whole map: tests/test_piece_copies.gd.)
extends SceneTree

const LooksAhead = preload("res://scripts/looks_ahead.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")
const Ahead = preload("res://scripts/finished_ahead.gd")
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
	for f in [FILE, PACK]:
		DirAccess.remove_absolute(f)
	print("ALL PASSED" if fails == 0 else "FAILURES: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)


# The list of the game's own maps.
func _pack(looks: Dictionary, texts: Dictionary) -> void:
	var every := looks.keys().map(func(k): return [k, looks[k]])
	Ahead.store_file(PACK, [{"res://maps/one.json 1": PackedInt32Array([0, 2])}, every, texts, 1])
	LooksAhead.pack = PACK
	check(LooksAhead.comes_along("res://maps/one.json", 1), "a map of the pack's")
	check(not LooksAhead.comes_along("res://maps/one.json", 2) and not LooksAhead.comes_along("res://maps/two.json", 1), "not on another setting, and no other map")
	LooksAhead._fetch("res://maps/one.json 1")
	check(LooksAhead._read_in[1].keys() == [every[0][0], every[2][0]], "it has its looks, those only")
	LooksAhead._pack = []
	LooksAhead._read_in = []
	LooksAhead._fetch("res://maps/one.json 1")
	check(LooksAhead._read_in.size() == 3 and LooksAhead._read_in[1].size() == 2, "read again when it is needed again")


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
	FirstDraw._drawn.clear()
	FirstDraw.looks_file = FirstDraw.LOOKS
