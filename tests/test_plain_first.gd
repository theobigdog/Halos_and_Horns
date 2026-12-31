# Into a new map as soon as its pieces stand (plain_first.gd), as far as that goes without a graphics card: the table of colors that comes with the game, what a
# surface is known by in it, and what is drawn plain, as far as one sees through it, or not at all.
#   godot --headless -s res://tests/test_plain_first.gd
extends SceneTree

const PlainFirst = preload("res://scripts/plain_first.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const FirstDraw = preload("res://scripts/first_draw.gd")
var failures := 0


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
	print("ALL PASSED" if failures == 0 else "FAILURES: %d failure(s)" % failures)
	quit(mini(failures, 1))
