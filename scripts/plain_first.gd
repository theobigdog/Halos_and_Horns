# Into a map this PC has never drawn as soon as its pieces stand (a trial, Dec 31: off, but for a run with HH_PLAIN_FIRST=1 in its environment).
#
# The graphics driver takes half a minute to make its own code of a new map's shaders, on a weak PC minutes, and nothing is drawn without its own: the picture
# would stand still. So what this PC never drew is covered first: the RenderingServer is told to draw it in one plain shader, in about its own color (colors),
# or as nothing at all (what one sees through, what glows). The nodes keep what they have: the game compares and copies that.
# Then a stand-in for each look (same mesh, same materials, never in a world) has the driver make what it needs, the biggest to the eye first, so many at a time that
# the game goes on. When all of it is there, everything of that look gets its own back.
#
#   cover(main)     behind the loading screen, the pieces standing, nothing of them drawn yet in any view
#   busy            some of it is still plain. What comes into the world meanwhile (props, players, effects) is met before it is first drawn
extends RefCounted

const FirstDraw = preload("res://scripts/first_draw.gd")
const ShaderAhead = preload("res://scripts/shader_ahead.gd")
const LooksAhead = preload("res://scripts/looks_ahead.gd")

static var on := FirstDraw.plain
const FEW := 20                # so many new looks at least, else it isn't worth it (a first guess)
const SHARE := 0.35            # of the engine's pool the driver may have while one plays (first guesses, all of them)
const SAVES := "rendering/rendering_device/pipeline_cache/save_chunk_size_mb"
const HAND_OVER := 6           # looks a frame that get their own back
const IN_SIGHT := 3.0           # what is ahead of the eye counts so much more than what is behind it
const LOOK_AGAIN_MS := 500     # which is the biggest to the eye now?

enum {NODES, PLACES, STATE, STAND_IN, MARK, TILL, FRAME, UNSEEN, TEXTS, BITS, COUNT, SINCE}   # what is known of a look
enum {WAITS, ASKED, TRIED, THERE}

static var busy := false
static var began := 0             # when the first picture could be drawn (msec)
static var report := {}           # for whoever times it
static var colors := {}           # what a surface's paint comes to, by its name (paint_name): measured once (a table), else guessed
static var keys := {}             # (for the one who measures) name -> [mesh, surface, material, node, whether parts are cut out]
static var layouts := {}
static var want_keys := OS.get_environment("HH_PLAIN_KEYS") == "1"
static var flight := int(OS.get_environment("HH_PLAIN_FLIGHT"))   # pipelines on their way at once while one plays (0: SHARE)

static var _main: Node
static var _looks := {}           # its name (first_draw.gd) -> [as above]
static var _of := {}              # a covered node's id -> its look's name
static var _new: Array = []       # came into the world since the last picture
static var _mats := {}            # first_draw.gd `_look`: the materials looked at so far
static var _texts := {}           # material -> the text of its shader, while it waits for that
static var _through := {}         # a text -> whether one sees through it (or it glows)
static var _uniforms := {}        # a text -> its values' names
static var _asked: Array = []     # looks the driver is at...
static var _tried: Array = []     # ...and those that seem to be there
static var _order: Array = []     # those that wait, the next one last
static var _order_at := 0
static var _left := 0
static var _saves := 0.0          # (the setting as it was)


# ---------------- behind the loading screen ----------------

# As a map is asked for, before any of its pieces is made (a picture asks for all there is): what the plain shader needs itself is made while they come. A tiny view with
# the game's own surroundings tells the engine first what else it has to make ready for: ambient occlusion, shadows of lamps.
const LAYOUTS := [7, 0xc07, 1]   # (Mesh.ARRAY_FORMAT_VERTEX, _NORMAL, _TANGENT; with _BONES and _WEIGHTS: who has a skeleton is laid out otherwise)
static var _prepared := false

static func prepare(main: Node) -> void:
	if not on or _prepared or DisplayServer.get_name() == "headless":
		return
	_prepared = true
	var t := Time.get_ticks_msec()
	var lot := _lot()
	OmniLight3D.new().free()
	var view := SubViewport.new()
	view.size = Vector2i(64, 64)
	view.own_world_3d = true
	view.msaa_3d = main.get_viewport().msaa_3d
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	cam.environment = main.graphics.env
	view.add_child(cam)
	main.add_child(view)
	cam.current = true
	for i in 2:
		await main.get_tree().process_frame
	var bones := RenderingServer.skeleton_create()
	RenderingServer.skeleton_allocate_data(bones, 1)
	var stand_ins := []
	for l: int in LAYOUTS:
		var mesh := ArrayMesh.new()
		mesh.set(&"_surfaces", [LooksAhead._surface(l | RenderingServer.ARRAY_FLAG_FORMAT_CURRENT_VERSION, Mesh.PRIMITIVE_TRIANGLES, null)])
		var s := MeshInstance3D.new()
		s.mesh = mesh
		s.material_override = _hide()
		if l & Mesh.ARRAY_FORMAT_BONES:
			RenderingServer.instance_attach_skeleton(s.get_instance(), bones)
		stand_ins.append(s)
	for i in 2:
		await main.get_tree().process_frame
	_end_lot(lot)
	view.queue_free()
	report["prepared"] = Time.get_ticks_msec() - t
	(func():
		for i in 200:
			await main.get_tree().process_frame
		for s in stand_ins:
			s.free()
		RenderingServer.free_rid(bones)).call()


# What the engine asks the driver for between two moments, by the numbers of its tasks: [first and last number, how many of these are pipelines].
static var _lots: Array = []

static func _asked_all() -> int:
	var n := 0
	for what in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += RenderingServer.get_rendering_info(what)
	return n


static func _lot() -> Array:
	return [_own_mark(), _asked_all()]


static func _end_lot(lot: Array) -> void:
	_lots.append([[lot[0] + 1, _own_mark()], _asked_all() - int(lot[1])])


static func _lots_done() -> bool:
	var says := Engine.print_error_messages
	Engine.print_error_messages = false
	var all := true
	for lot in _lots:
		var n := 0
		for id in range(lot[0][0], lot[0][1]):
			if WorkerThreadPool.is_task_completed(id) and not FirstDraw.BgTasks.ours(id) and not FirstDraw._marks.has(id):
				n += 1
		if n < lot[1]:
			all = false
			break
	Engine.print_error_messages = says
	return all


# No view draws anything of the world from the moment somebody waits for a map till it is covered: with the first picture, of whatever, the engine asks for the
# pipelines of everything there is.
static func hold(main: Node, still: bool) -> void:
	if not on or main.title_screen == null:
		return
	main.title_screen._vp.disable_3d = still


# True: it is on its way. False: there is next to nothing new here.
static func cover(main: Node) -> bool:
	var tree := main.get_tree()
	var t0 := Time.get_ticks_msec()
	_main = main
	_casts = StandardMaterial3D.new()   # (it has its shader some frames later)
	FirstDraw.watch()
	_read_colors()
	var all := []
	for c in main.get_children():
		if c != main.title_screen and c != main._map_screen:
			all.append_array(FirstDraw.parts(c))
	_texts = ShaderAhead.wait_for()
	busy = true
	if _saves == 0.0:   # (each time so much is new the engine writes all it has, up to a second with nothing drawn: once, when nobody plays)
		_saves = float(ProjectSettings.get_setting(SAVES, 32.0))
		ProjectSettings.set_setting(SAVES, 1000000.0)
	tree.node_added.connect(_came)
	var t := Time.get_ticks_msec()
	for g in all:
		if is_instance_valid(g):
			_meet(g)
		if Time.get_ticks_msec() - t > 24:
			await tree.process_frame
			t = Time.get_ticks_msec()
	report["covered"] = Time.get_ticks_msec() - t0
	if _looks.size() < FEW:
		_end()
		return false
	RenderingServer.frame_pre_draw.connect(_before_picture)
	# (what the plain shader itself needs, and all the engine finds out about as it draws a world: shadows, the sky. First with nothing in sight.)
	var view := SubViewport.new()
	view.size = Vector2i(256, 144)
	view.msaa_3d = main.get_viewport().msaa_3d
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = main.MAP_HALF * 2.4
	cam.far = 400.0
	cam.position = Vector3(0, 60, 0)
	cam.rotation.x = -PI / 2
	cam.cull_mask = 0
	view.add_child(cam)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var lot := _lot()
	main.add_child(view)
	cam.current = true
	for i in 4:
		await tree.process_frame
	_end_lot(lot)
	while not _lots_done() and Time.get_ticks_msec() - t0 < 15000:
		await tree.process_frame
	report["plain there"] = Time.get_ticks_msec() - t0
	report["its own"] = _lots.map(func(l): return l[1])
	_lots.clear()
	cam.cull_mask = 0xfffff
	for i in 3:
		await tree.process_frame
	report["drawn once"] = Time.get_ticks_msec() - t0
	view.queue_free()
	began = Time.get_ticks_msec()
	report["looks"] = _looks.size()
	report["nodes"] = _of.size()
	report["unseen"] = _looks.values().filter(func(l): return l[UNSEEN]).size()
	report["guessed"] = _guessed.size()
	report["colors"] = _plains.size()
	tree.process_frame.connect(_tick)
	return true


static func _came(n: Node) -> void:
	if n is GeometryInstance3D:
		_new.append(n)


# Just before a picture is drawn: what came since the last one is met.
static func _before_picture() -> void:
	if _new.is_empty():
		return
	var t := Time.get_ticks_usec()
	var these := _new
	_new = []
	var root := _main.get_viewport()
	for g in these:
		if is_instance_valid(g) and g.is_inside_tree() and g.get_viewport() == root:
			_meet(g)
	t = Time.get_ticks_usec() - t
	if t > 20000:
		report["met"] = report.get("met", []) + ["%d in %d ms" % [these.size(), t / 1000]]


# ---------------- plain ----------------

# One thing of the world. If this PC never drew its look, it is covered.
static func _meet(g: GeometryInstance3D) -> void:
	var kind := _kind(g)
	var same: Array = _kinds.get(kind, [])
	if same.is_empty():
		same = [FirstDraw._look(g, _mats) if _texts.is_empty() else _named(g), []]
		if FirstDraw.NAKED in same[0]:   # (a shader that was asked for since)
			_texts = ShaderAhead.wait_for()
			same[0] = _named(g)
		if kind != "":
			_kinds[kind] = same
	var k: String = same[0]
	var its: Array = _looks.get(k, [])
	if its.is_empty():
		if FirstDraw.has_drawn(k, FirstDraw._as_set):
			return
		its = [[], [], WAITS, null, -1, -1, 0, false, [], [], 0, 0]
		its[TEXTS] = _texts_of(g)
		_where[k] = str(g.get_path()) if g.is_inside_tree() else str(g)
		_lengths[k] = _materials(g).map(func(m): return "%s:%d" % [FirstDraw.name_of(_text(m)), _text(m).length()])
		_looks[k] = its
		_left += 1
	elif its[STATE] == THERE:
		return
	if not _of.has(g.get_instance_id()):
		_of[g.get_instance_id()] = k
		its[NODES].append(g)
		var box := g.global_transform * g.get_aabb() if g.is_inside_tree() else g.get_aabb()
		its[PLACES].append(Vector4(box.get_center().x, box.get_center().y, box.get_center().z, box.size.length() * 0.5))
	if same[1].is_empty():
		same[1] = _paints(g)
	_put_on(g, same[1])
	if _nothing() in same[1]:
		its[UNSEEN] = true


static func _named(g: GeometryInstance3D) -> String:
	for m: Material in _materials(g):
		_name(m)
	return FirstDraw._look(g, _mats)


# (first_draw.gd calls one that waits for its shader "naked". Here it is known which it will be.)
static func _name(m: Material, deep := 0) -> String:
	if m == null or deep > 8:
		return "-"
	if _mats.has(m):
		return _mats[m]
	if not _texts.has(m) or m.shader != null:
		if m.next_pass != null:
			_name(m.next_pass, deep + 1)
		return FirstDraw._mat(m, _mats)
	_mats[m] = FirstDraw.name_of(_texts[m]) + ">" + _name(m.next_pass, deep + 1)
	return _mats[m]


static func _materials(g: GeometryInstance3D) -> Array:
	var out := []
	if g.material_override != null:
		out.append(g.material_override)
	if g.material_overlay != null:
		out.append(g.material_overlay)
	var mesh := _mesh_of(g)
	if mesh != null:
		for i in mesh.get_surface_count():
			var m: Material = g.get_active_material(i) if g is MeshInstance3D else mesh.surface_get_material(i)
			if m != null:
				out.append(m)
	return out


static func _mesh_of(g: GeometryInstance3D) -> Mesh:
	if g is MeshInstance3D:
		return g.mesh
	if g is MultiMeshInstance3D and g.multimesh != null:
		return g.multimesh.mesh
	return null


static func _text(m: Material) -> String:
	return m.shader.code if m is ShaderMaterial and m.shader != null else _texts.get(m, "")


static func _texts_of(g: GeometryInstance3D) -> Array:
	var out := {}
	for m: Material in _materials(g):
		var deep := 0
		while m != null and deep < 8:
			var t := _text(m)
			out[FirstDraw.name_of(t) if t != "" else FirstDraw._mat(m, _mats)] = true
			m = m.next_pass
			deep += 1
	return out.keys()


# What tells one of the same mesh and materials ("": it isn't one of those).
static var _kinds := {}           # -> [its look's name, its paints]
static func _kind(g: GeometryInstance3D) -> String:
	var mesh := _mesh_of(g)
	if mesh == null or g.transparency > 0.0:
		return ""
	var k := "%d %d %d %d %d" % [mesh.get_instance_id(), g.cast_shadow, g.visibility_range_fade_mode, g.material_override.get_instance_id() if g.material_override != null else 0, g.material_overlay.get_instance_id() if g.material_overlay != null else 0]
	if g is MultiMeshInstance3D:
		return k + (" %s %s" % [g.multimesh.use_colors, g.multimesh.use_custom_data])
	for i in g.get_surface_override_material_count():
		var m: Material = g.get_surface_override_material(i)
		k += " %d" % (m.get_instance_id() if m != null else 0)
	return k


static func _paints(g: GeometryInstance3D) -> Array[RID]:
	var mesh := _mesh_of(g)
	var paints: Array[RID] = []
	if mesh != null:
		for i in mesh.get_surface_count() if g.material_override == null else mini(mesh.get_surface_count(), 1):
			var m: Material = g.material_override if g.material_override != null else (g.get_active_material(i) if g is MeshInstance3D else mesh.surface_get_material(i))
			var kind := _unseen(m)
			var paint := RID() if kind == SEEN_THROUGH else _plain(mesh, i, m, g, kind == CUT)
			paints.append(paint if paint.is_valid() else _nothing())
	if paints.is_empty():
		paints.append(_nothing())
	return paints


static func _put_on(g: GeometryInstance3D, paints: Array) -> void:
	var it := g.get_instance()
	if _fades(g):   # (that is drawn by another version of every shader: not before all is there)
		RenderingServer.instance_geometry_set_visibility_range(it, g.visibility_range_begin, g.visibility_range_end, g.visibility_range_begin_margin, g.visibility_range_end_margin, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
		_fading.append(g)
	if g.material_overlay != null:
		RenderingServer.instance_geometry_set_material_overlay(it, RID())
	if paints.count(paints[0]) == paints.size() or not g is MeshInstance3D:
		RenderingServer.instance_geometry_set_material_override(it, paints[0])
	else:
		for i in paints.size():
			RenderingServer.instance_set_surface_override_material(it, i, paints[i])


static func _fades(g: GeometryInstance3D) -> bool:
	return g.visibility_range_fade_mode != GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED and (g.visibility_range_begin > 0.0 or g.visibility_range_end > 0.0)


static var _fading: Array = []
static func _take_off(g: GeometryInstance3D) -> void:
	var it := g.get_instance()
	RenderingServer.instance_geometry_set_material_override(it, g.material_override.get_rid() if g.material_override != null else RID())
	if g.material_overlay != null:
		RenderingServer.instance_geometry_set_material_overlay(it, g.material_overlay.get_rid())
	if g is MeshInstance3D and g.mesh != null and g.mesh.get_surface_count() > 1:
		for i in g.get_surface_override_material_count():
			var m: Material = g.get_surface_override_material(i)
			RenderingServer.instance_set_surface_override_material(it, i, m.get_rid() if m != null else RID())


# Seen through: as a solid shape it would be a wall where there is a window, a lump where there is a flame (and a shell of which only the inside shows would be all one
# sees). With parts cut out of it: leaves, or a floor with a hole in
# it. The table knows how much of it there is (FULL).
enum {SOLID, SEEN_THROUGH, CUT}
const FULL := 0.8
static var _blend: RegEx
static var _cut: RegEx
static func _unseen(m: Material) -> int:
	if m == null:
		return SOLID
	if m is BaseMaterial3D:
		if m.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, BaseMaterial3D.TRANSPARENCY_ALPHA_HASH] and m.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED:
			return CUT
		return SEEN_THROUGH if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.blend_mode != BaseMaterial3D.BLEND_MODE_MIX \
				or m.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED or m.no_depth_test or m.cull_mode == BaseMaterial3D.CULL_FRONT else SOLID
	if not m is ShaderMaterial:
		return SEEN_THROUGH
	var t := _text(m)
	if not _through.has(t):
		if _blend == null:
			_blend = RegEx.create_from_string("\\b(blend_add|blend_sub|blend_mul|blend_premul_alpha|depth_draw_never|depth_test_disabled|cull_front|POSITION|MODELVIEW_MATRIX|hint_screen_texture|hint_depth_texture)\\b")
			_cut = RegEx.create_from_string("\\b(ALPHA_SCISSOR_THRESHOLD|discard)\\b")
		var bare := _bare(t)
		var cut := _cut.search(bare) != null
		_through[t] = SEEN_THROUGH if _blend.search(bare) != null or not cut and _see.search(bare) != null else (CUT if cut else SOLID)
	return _through[t]


static var _see := RegEx.create_from_string("\\bALPHA\\b")
static var _notes: RegEx
static func _bare(t: String) -> String:
	if _notes == null:
		_notes = RegEx.create_from_string("//[^\\n]*|/\\*[\\s\\S]*?\\*/")
	return _notes.sub(t, "", true)


# ---- the plain shader, one material for each color ----
# (One shader for all: its own pipelines are what one waits for behind the loading screen. Both sides, for flags and leaves; `size` 0: nothing is seen of it.)
const PLAIN := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 tone : source_color = vec3(0.5);
uniform float size = 1.0;

void vertex() {
	VERTEX *= size;
}

void fragment() {
	ALBEDO = tone;
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}
"""
static var _shader: Shader
static var _plains := {}      # its color -> material
static var _known := {}       # mesh, surface and material -> its RID
static var _guessed := {}
static var _where := {}       # (for the one who times it) a look's name -> the first of it
static var _lengths := {}

static func _hide() -> ShaderMaterial:
	return _paint_of(-Vector3i.ONE)


static func _nothing() -> RID:
	return _hide().get_rid()


# (5 bits a channel)
static func _paint_of(steps: Vector3i) -> ShaderMaterial:
	if not _plains.has(steps):
		if _shader == null:
			_shader = Shader.new()
			_shader.code = PLAIN
		var m := ShaderMaterial.new()
		m.shader = _shader
		if steps.x >= 0:
			m.set_shader_parameter("tone", Color(steps.x / 31.0, steps.y / 31.0, steps.z / 31.0))
		else:
			m.set_shader_parameter("size", 0.0)
		_plains[steps] = m
	return _plains[steps]


# (none: it is known, or thought, to have more holes than anything else)
static func _plain(mesh: Mesh, i: int, m: Material, g: GeometryInstance3D, cut := false) -> RID:
	var at := "%d.%d.%d" % [mesh.get_instance_id(), i, m.get_instance_id() if m != null else 0]
	var had = _known.get(at)
	if had != null:
		return had
	var name := paint_name(mesh, i, m)
	var c = colors.get(name)
	if want_keys and not keys.has(name):
		keys[name] = [mesh, i, m, g, cut]
	if c == null:
		c = _guess(m)
		_guessed[name] = true
		if cut:
			c.a = 1.0 if mesh is BoxMesh else 0.0   # (the map's floor: never a hole)
	if cut and c.a < FULL:
		_known[at] = RID()
		return RID()
	if want_keys:
		var layout := "%s %s %s %s" % [mesh.surface_get_format(i) & 0x20000007 if mesh is ArrayMesh else mesh.get_class(), mesh.surface_get_primitive_type(i) if mesh is ArrayMesh else 3, g is MeshInstance3D and g.get_skin_reference() != null, _mesh_of(g).get_blend_shape_count() if g is MeshInstance3D and mesh is ArrayMesh else 0]
		layouts[layout] = int(layouts.get(layout, 0)) + 1
	_known[at] = _paint_of(Vector3i(Vector3(c.r, c.g, c.b) * 31.0 + Vector3.ONE * 0.5)).get_rid()
	return _known[at]


# What a surface's paint is known by, the same from start to start and on every PC: its shader, the colors, numbers of kinds and pictures it was given, and the
# shape it is on. (Not the plain numbers: many of those change with the time of day.)
static func paint_name(mesh: Mesh, i: int, m: Material) -> int:
	var box := mesh.get_aabb().size.snappedf(0.01)
	var s := PackedStringArray([mesh.get_class(), str(box), str(i)])
	if mesh is ArrayMesh:
		s.append("%d %d" % [mesh.surface_get_array_len(i), mesh.surface_get_array_index_len(i)])
	if m is ShaderMaterial:
		var t := _text(m)
		s.append(FirstDraw.name_of(t))
		for n: String in _values_of(t):
			var v = m.get_shader_parameter(n)
			if v != null and not v is float:
				s.append(n + "=" + _say(v))
	elif m != null:
		s.append(FirstDraw._switches(m))
		if m is BaseMaterial3D:
			s.append(_say(m.albedo_color) + _say(m.albedo_texture) + _say(m.emission))
	return "|".join(s).sha1_buffer().decode_s64(0)


static func _say(v: Variant) -> String:
	if v is Color:
		return (v as Color).to_html()
	if v is Texture2D:
		return v.resource_path if v.resource_path != "" and not "::" in v.resource_path else "%s %d %d" % [v.get_class(), v.get_width(), v.get_height()]
	if v is Object:
		return v.get_class()
	if v is Vector3 or v is Vector2 or v is Vector4:
		return str(v.snappedf(0.001))
	return str(v) if not v is Array else str(v.size())


static var _uniform: RegEx
static func _values_of(t: String) -> PackedStringArray:
	if not _uniforms.has(t):
		if _uniform == null:
			_uniform = RegEx.create_from_string("(?m)^\\s*(?:group_uniforms\\s+\\w+;\\s*)?uniform\\s+(?:lowp\\s+|mediump\\s+|highp\\s+)?(\\w+)\\s+(\\w+)(?:\\s*\\[[^\\]]*\\])?([^;]*);")
		var names := PackedStringArray()
		for r in _uniform.search_all(_bare(t)):
			names.append(r.get_string(2))
		_uniforms[t] = names
	return _uniforms[t]


# No color was measured for it: the middle of the colors it was given, or that stand in its shader.
static func _guess(m: Material) -> Color:
	if m is BaseMaterial3D:
		return m.albedo_color if m.albedo_texture == null else m.albedo_color * Color(0.6, 0.6, 0.6)
	if not m is ShaderMaterial:
		return Color(0.5, 0.5, 0.5)
	var sum := Vector3.ZERO
	var n := 0
	_values_of("")
	for r in _uniform.search_all(_bare(_text(m))):
		if not "source_color" in r.get_string(3) or not r.get_string(1) in ["vec3", "vec4"]:
			continue
		var v = m.get_shader_parameter(r.get_string(2))
		if v == null:
			var at := r.get_string(3).find("vec")
			var parts := r.get_string(3).substr(at + 5).trim_suffix(")").split_floats(",") if at >= 0 else PackedFloat64Array()
			if parts.size() >= 3:
				v = Vector3(parts[0], parts[1], parts[2])
			elif parts.size() == 1:
				v = Vector3.ONE * parts[0]
		if v is Color:
			v = Vector3(v.r, v.g, v.b)
		if v is Vector3:
			sum += v
			n += 1
	if n == 0:
		return Color(0.42, 0.4, 0.38)
	return Color(sum.x / n, sum.y / n, sum.z / n)


# The table: names and colors, one after the other (8 bytes, 3 bytes, and one for how much of it there is).
static func _read_colors() -> void:
	var file := OS.get_environment("HH_PLAIN_COLORS")
	if not colors.is_empty() or file == "" or not FileAccess.file_exists(file):
		return
	var b := FileAccess.get_file_as_bytes(file)
	for i in range(0, b.size() - 11, 12):
		colors[b.decode_s64(i)] = Color8(b[i + 8], b[i + 9], b[i + 10], b[i + 11])


# ---------------- its own look, once the driver has it ----------------

# Every frame. The driver is asked for a look bit by bit, each a shader on one triangle laid out like the real thing (_ask), so the numbers of those tasks are known and
# each is seen to end. Then comes a stand-in, for the case that the real thing needs more than that: mostly it asks for nothing any more, and all of that look get
# their own back.
static func _tick() -> void:
	var frame := Engine.get_process_frames()
	var now := Time.get_ticks_msec()
	_see_who_is_done(now)
	var given := 0
	for k: String in _tried.duplicate():
		var its: Array = _looks[k]
		if frame < int(its[FRAME]) + 1 or given >= HAND_OVER:
			continue
		if its[TILL] < 0:
			if its[COUNT] == _surfaces_asked():   # (the picture with the stand-in asked for nothing new)
				_give_back(k, its)
				given += 1
				continue
			if frame < int(its[FRAME]) + 2:
				continue
			its[TILL] = FirstDraw._mark   # (between the two marks lies what it asked for)
			its[SINCE] = now
		if now - int(its[SINCE]) < WAIT_MS and FirstDraw._lots.any(func(lot): return lot[0] > its[MARK] and lot[0] <= its[TILL]):
			continue
		report["asked for more"] = report.get("asked for more", []) + [_where.get(k, "?")]
		_give_back(k, its)
		given += 1
	if _left == 0:
		_end()
		return
	var trying := false
	for k: String in _asked.duplicate():
		var its: Array = _looks[k]
		if k == _asking or its[BITS].any(func(b): return _bits[b].any(func(id): return _open.has(id))):
			continue
		_asked.erase(k)
		_slow.append([now - int(its[SINCE]), k])
		var g = its[NODES].filter(func(n): return is_instance_valid(n))
		if g.is_empty():
			_give_back(k, its)
			continue
		its[STATE] = TRIED
		its[STAND_IN] = _stand_in(g[0])
		its[MARK] = FirstDraw._mark
		its[FRAME] = frame
		its[COUNT] = _surfaces_asked()
		FirstDraw.stand_in_at = frame
		_tried.append(k)
		trying = true
	if trying:   # (what comes next has a picture of its own)
		return
	var pool := FirstDraw.BgTasks.pool_size()
	var most := flight if flight > 0 else maxi(int(pool * SHARE), 2)
	# (the quicker versions of what is there already are made beside it, by a third of the pool at most)
	most -= clampi(FirstDraw.on_the_way() - _open.size(), 0, maxi(int(pool * 0.3), 1))
	while _open.size() < most or _open.is_empty():
		if _asking == "":
			_asking = _next()
			if _asking == "":
				return
			var its: Array = _looks[_asking]
			var g = its[NODES].filter(func(n): return is_instance_valid(n))
			if g.is_empty():   # (nothing of it is left)
				_looks.erase(_asking)
				_left -= 1
				_asking = ""
				continue
			its[SINCE] = now
			its[STATE] = ASKED
			_asked.append(_asking)
			_to_ask = _bits_of(g[0])
			its[BITS] = _to_ask.keys()
		while not _to_ask.is_empty():
			var b: String = _to_ask.keys()[0]
			var surface: Dictionary = _to_ask[b]
			_to_ask.erase(b)
			if not _bits.has(b):
				_ask(b, surface)
				break
		if _to_ask.is_empty():
			_asking = ""


const WAIT_MS := 8000
const NEVER_MS := 60000
static var _asking := ""          # the look the driver is being asked for...
static var _to_ask := {}          # ...and what of it is still to be asked for
static var _bits := {}            # all that was asked for: shader and layout -> the numbers of the tasks it has to wait for
static var _open := {}            # those of them that aren't done -> since when
static var _of_text := {}         # a shader's name -> the numbers of all its tasks: on another layout it shares some, and these aren't asked for twice
static var _shadows: Array = []   # (the same for the one shader in which most cast their shadows)
static var _slow := []            # [how long the driver took, look's name]
static var _marks: Array = []

static func _surfaces_asked() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE)


static func _see_who_is_done(now: int) -> void:
	var says := Engine.print_error_messages   # (a number that is no task's is an error to the engine)
	Engine.print_error_messages = false
	for id: int in _open.keys():
		if WorkerThreadPool.is_task_completed(id) or now - int(_open[id]) > NEVER_MS:
			_open.erase(id)
	Engine.print_error_messages = says


# The shaders of one thing, each with the layout of what it is on: name -> a triangle like that.
static func _bits_of(g: GeometryInstance3D) -> Dictionary:
	var out := {}
	var mesh := _mesh_of(g)
	if mesh == null or mesh is ArrayMesh and mesh.get_blend_shape_count() > 0:
		return out
	for i in mesh.get_surface_count():
		var layout: int = mesh.surface_get_format(i) if mesh is ArrayMesh else PRIMITIVE
		var how: int = mesh.surface_get_primitive_type(i) if mesh is ArrayMesh else Mesh.PRIMITIVE_TRIANGLES
		var own: Material = g.material_override if g.material_override != null else (g.get_active_material(i) if g is MeshInstance3D else mesh.surface_get_material(i))
		for first: Material in [own, g.material_overlay]:
			var m := first
			for deep in 8:
				if m == null:
					break
				var name := "%s %d %d" % [FirstDraw.name_of(m.shader.code) if m is ShaderMaterial and m.shader != null else FirstDraw._switches(m), layout, how]
				if not out.has(name):
					var s := LooksAhead._surface(layout, how, null)
					s["material"] = m.get_rid()
					s["of"] = m
					out[name] = s
				m = m.next_pass
	return out


const PRIMITIVE := Mesh.ARRAY_FORMAT_VERTEX | Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT | Mesh.ARRAY_FORMAT_TEX_UV | Mesh.ARRAY_FORMAT_INDEX | RenderingServer.ARRAY_FLAG_FORMAT_CURRENT_VERSION

# The engine has the driver make what that triangle needs, in the background, and numbers these tasks one after the other.
static func _ask(name: String, surface: Dictionary) -> void:
	var layout := "%d %d" % [surface["format"], surface["primitive"]]
	if not _shadowed.has(layout):
		_shadowed[layout] = true
		var s := surface.duplicate()
		s["material"] = _casts.get_rid()
		_shadows.append_array(_tasks_of(s))
	var text := name.get_slice(" ", 0)
	var all: Array = _of_text.get_or_add(text, [])
	all.append_array(_tasks_of(surface))
	_bits[name] = all + _shadows


static var _shadowed := {}
static var _casts: StandardMaterial3D

static func _tasks_of(surface: Dictionary) -> Array:
	var from := _own_mark()
	var asked := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH)
	RenderingServer.free_rid(RenderingServer.mesh_create_from_surfaces([surface]))
	asked = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH) - asked
	var to := _own_mark()
	if to - from - 1 != asked:   # (somebody else's got in between)
		report["not only ours"] = int(report.get("not only ours", 0)) + 1
	var out := range(from + 1, to)
	for id: int in out:
		_open[id] = Time.get_ticks_msec()
	return out


# (first_draw.gd must not take these for pipelines)
static func _own_mark() -> int:
	var id := FirstDraw.BgTasks.mark()
	FirstDraw.BgTasks._lock.lock()
	FirstDraw.BgTasks._numbers[id] = -1
	FirstDraw.BgTasks._lock.unlock()
	_marks.append(id)
	return id


static func _give_back(k: String, its: Array) -> void:
	for g in its[NODES]:
		if is_instance_valid(g):
			_take_off(g)
			_of.erase(g.get_instance_id())
	if is_instance_valid(its[STAND_IN]):
		its[STAND_IN].free()
	its[STAND_IN] = null
	its[STATE] = THERE
	its[NODES] = []
	its[PLACES] = []
	_tried.erase(k)
	FirstDraw._note(FirstDraw._number_of(k, null))
	for t: String in its[TEXTS]:
		FirstDraw._note(FirstDraw._text_number(t, FirstDraw._as_set))
	_left -= 1
	last_back.append([Time.get_ticks_msec(), k])
	if last_back.size() > 12:
		last_back.pop_front()
	if not report.has("half") and _left * 2 <= _looks.size():
		report["half"] = Time.get_ticks_msec() - began


static var last_back := []        # (for whoever times it) [when, look's name]


# The biggest to the eye of those that wait, from where the picture is taken: how much of it they fill.
static func _next() -> String:
	var now := Time.get_ticks_msec()
	if now - _order_at > LOOK_AGAIN_MS or _order.is_empty():
		_order_at = now
		_order.clear()
		var cam := _main.get_viewport().get_camera_3d()
		var eye := cam.global_position if cam != null else Vector3.ZERO
		var ahead := -cam.global_basis.z if cam != null else Vector3.FORWARD
		_texts = ShaderAhead.wait_for()
		for k: String in _looks:
			var its: Array = _looks[k]
			if its[STATE] != WAITS:
				continue
			var big := 0.0
			for p: Vector4 in its[PLACES]:
				var to := Vector3(p.x, p.y, p.z) - eye
				var far := to.length()
				var d := maxf(far - p.w * 0.5, 1.0)
				big += p.w * p.w / (d * d) * (IN_SIGHT if to.dot(ahead) > far * 0.55 or far < p.w else 1.0)
			_order.append([big * (1.5 if its[UNSEEN] else 1.0), k])
		_order.sort()
	for i in range(_order.size() - 1, -1, -1):
		var k: String = _order[i][1]
		var its: Array = _looks[k]
		if its[STATE] != WAITS:
			_order.remove_at(i)
		elif _dressed(its):
			_order.remove_at(i)
			return k
	return ""


# Has the engine read all its shaders?
static func _dressed(its: Array) -> bool:
	for g in its[NODES]:
		if is_instance_valid(g):
			return not _materials(g).any(func(m): return _is_naked(m))
	return true


static func _is_naked(m: Material) -> bool:
	for i in 8:
		if m == null:
			return false
		if m is ShaderMaterial and m.shader == null:
			return _texts.has(m)
		m = m.next_pass
	return false


# (never in a world: as the next picture is drawn, the engine asks for what it needs)
static func _stand_in(g: GeometryInstance3D) -> GeometryInstance3D:
	if not (g is MeshInstance3D or g is MultiMeshInstance3D and g.multimesh != null):
		return g.duplicate(0)
	var s: GeometryInstance3D = MeshInstance3D.new() if g is MeshInstance3D else MultiMeshInstance3D.new()
	s.cast_shadow = g.cast_shadow
	s.transparency = g.transparency
	s.visibility_range_begin = g.visibility_range_begin
	s.visibility_range_end = g.visibility_range_end
	s.visibility_range_begin_margin = g.visibility_range_begin_margin
	s.visibility_range_end_margin = g.visibility_range_end_margin
	s.material_override = g.material_override
	s.material_overlay = g.material_overlay
	if g is MeshInstance3D:
		s.mesh = g.mesh
		for i in g.get_surface_override_material_count():
			s.set_surface_override_material(i, g.get_surface_override_material(i))
		var bones = g.get_skin_reference()
		if bones != null:
			RenderingServer.instance_attach_skeleton(s.get_instance(), bones.get_skeleton())
	else:
		var mm := MultiMesh.new()
		mm.transform_format = g.multimesh.transform_format
		mm.use_colors = g.multimesh.use_colors
		mm.use_custom_data = g.multimesh.use_custom_data
		mm.mesh = g.multimesh.mesh
		mm.instance_count = 1
		s.multimesh = mm
	return s


static func _end() -> void:
	var tree := _main.get_tree()
	if tree.node_added.is_connected(_came):
		tree.node_added.disconnect(_came)
	if RenderingServer.frame_pre_draw.is_connected(_before_picture):
		RenderingServer.frame_pre_draw.disconnect(_before_picture)
	if tree.process_frame.is_connected(_tick):
		tree.process_frame.disconnect(_tick)
	for k in _looks:   # (too few to begin with)
		for g in _looks[k][NODES]:
			if is_instance_valid(g):
				_take_off(g)
	report["all there"] = Time.get_ticks_msec() - began if began > 0 else 0
	busy = false
	_let_fade(_main, _fading)
	_fading = []
	_looks.clear()
	_of.clear()
	_new.clear()
	_mats.clear()
	_texts = {}
	_known.clear()
	_asked.clear()
	_tried.clear()
	_kinds.clear()
	for id: int in _marks:
		FirstDraw.BgTasks.unmark(id)
		FirstDraw.BgTasks._lock.lock()
		FirstDraw.BgTasks._numbers.erase(id)
		FirstDraw.BgTasks._lock.unlock()
	_marks.clear()
	_slow.sort()
	_slow.reverse()
	report["slowest"] = _slow.slice(0, 30).map(func(s): return [s[0], _where.get(s[1], ""), _lengths.get(s[1], [])])
	_bits.clear()
	_open.clear()
	_of_text.clear()
	_shadows.clear()
	_shadowed.clear()
	_asking = ""
	_to_ask = {}
	_order.clear()
	_left = 0


# All is there: now those that fade in the distance, a few at a time. When the driver is done with these too they fade as they should.
static func _let_fade(main: Node, all: Array) -> void:
	var tree := main.get_tree()
	var seen := {}
	var stand_ins := []
	FirstDraw.watch()
	for g in all:
		if not is_instance_valid(g):
			continue
		var bits := _bits_of(g)
		for b: String in bits:
			if seen.has(b):
				continue
			seen[b] = true
			var mesh := ArrayMesh.new()
			var m: Material = bits[b]["of"]
			mesh.set(&"_surfaces", [LooksAhead._surface(bits[b]["format"], bits[b]["primitive"], m)])
			var s := MeshInstance3D.new()
			s.mesh = mesh
			s.visibility_range_end = 10.0
			s.visibility_range_end_margin = 1.0
			s.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			stand_ins.append(s)
			await tree.process_frame
			await tree.process_frame
			while FirstDraw.on_the_way() > 4:
				await tree.process_frame
			if not is_instance_valid(main):
				return
			if not is_instance_valid(g):
				break
	var till := Time.get_ticks_msec() + 10000
	while FirstDraw.on_the_way() > 0 and Time.get_ticks_msec() < till:
		await tree.process_frame
	for g in all:
		if is_instance_valid(g):
			RenderingServer.instance_geometry_set_visibility_range(g.get_instance(), g.visibility_range_begin, g.visibility_range_end, g.visibility_range_begin_margin, g.visibility_range_end_margin, g.visibility_range_fade_mode)
	for s in stand_ins:
		s.free()
	report["fades"] = [all.size(), seen.size(), Time.get_ticks_msec() - began]


# Nobody is playing: what the driver made is saved.
static func rest() -> void:
	if _saves > 0.0:
		ProjectSettings.set_setting(SAVES, _saves)
		_saves = 0.0
