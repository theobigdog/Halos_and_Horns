# Makes the table of plain_first.gd (assets/shaders/plain.colors): what each surface of the maps and props comes to in one plain color, how much of it there is where it is cut
# out or seen through, and what it glows with. Run in a window (hidden: tools/render_hidden.ps1) or in a finished game: it needs a real graphics card. In the menu, as one after
# another of the maps stands there:
#
#   var t = load("res://tools/plain_colors.gd").new(main);  await t.world();  await t.props();  t.write(file)
#
# Each surface on what it is on, alone, in a small picture from two sides (from below, if nothing of it is to be seen from there), in the middle of nothing: under a white sky, once before black and once before white (how much of the
# picture it fills is what these two don't differ by); under even white light with nothing to mirror (what shines a little off everything isn't its color; what is all shine,
# metal, is); and in the dark: what it shines with itself.
# A table that is there already is added to: another map, another graphics setting (a shader's text can be another one there). ~1 min for 2,000 surfaces.
extends RefCounted

const PlainFirst = preload("res://scripts/plain_first.gd")
const AT_ONCE := 64
const PX := 64
const LIGHTS := 4

var main: Node
var rows := {}      # name -> 8 bytes
var told := []      # [how big, where, which surface, what], for the log
var _views := []
var _envs := []


func _init(m: Node) -> void:
	main = m


func read(file: String) -> void:
	if not FileAccess.file_exists(file):
		return
	var b := FileAccess.get_file_as_bytes(file)
	var n := b.decode_u32(0)
	for i in n:
		rows[b.decode_s64(4 + i * 8)] = b.slice(4 + n * 8 + i * 8, 4 + n * 8 + i * 8 + 8)


func write(file: String) -> int:
	var names := PackedInt64Array(rows.keys())
	names.sort()
	var b := PackedByteArray([0, 0, 0, 0])
	b.encode_u32(0, names.size())
	b.append_array(names.to_byte_array())
	for n in names:
		b.append_array(rows[n])
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_buffer(b)
	f.close()
	return b.size()


# Everything of the map that stands there now, and all else under main.
func world() -> void:
	var all := []
	for c in main.get_children():
		if c != main.title_screen:
			all.append_array(PlainFirst.FirstDraw.parts(c))
	await _measure(all)


# Every prop once: any map can have it, and anybody can be disguised as it.
func props() -> void:
	var lib: GDScript = load("res://scripts/prop_library.gd")
	var made := []
	var all := []
	for type: String in lib.type_names():
		var n: Node = lib.make_visual(type)
		made.append(n)
		all.append_array(PlainFirst.FirstDraw.parts(n))
		if made.size() % 20 == 0:
			await main.get_tree().process_frame
	while not PlainFirst.ShaderAhead.dressed():
		await main.get_tree().process_frame
	await _measure(all)
	for n in made:
		n.free()


func _measure(all: Array) -> void:
	PlainFirst._paint.clear()
	PlainFirst.keys.clear()
	PlainFirst.want_keys = true
	for g in all:
		if is_instance_valid(g):
			PlainFirst._paints(g)
	PlainFirst.want_keys = false
	PlainFirst._paint.clear()
	var keys := PlainFirst.keys.duplicate()
	PlainFirst.keys.clear()
	for k in keys.keys():
		if rows.has(k):
			keys.erase(k)
	_set_up()
	var sums := {}   # name -> what each light gave, both sides together; then the first two again for the same thing as a solid shape
	var sides := [Vector3(0.6, 0.8, 1.0), Vector3(-0.9, 0.5, -0.7)]
	await _go_through(keys, keys.keys(), sums, false, sides)
	await _go_through(keys, keys.keys().filter(func(k): return keys[k][4] != PlainFirst.SOLID), sums, true, sides)
	var unseen := keys.keys().filter(func(k): return _fills(sums[k][0], sums[k][1]) < 0.0005)
	for k in unseen:
		sums.erase(k)
	await _go_through(keys, unseen, sums, false, sides + [Vector3(0.5, -0.8, 0.9), Vector3(-0.8, -0.6, 0.7)], false)
	for k in sums:
		_note(k, keys[k], sums[k])


func _set_up() -> void:
	if not _views.is_empty():
		return
	for i in LIGHTS:
		var env := Environment.new()
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		if i < 2:
			var sh := Shader.new()
			sh.code = "shader_type sky;\nvoid sky() { COLOR = AT_CUBEMAP_PASS ? vec3(1.0) : vec3(%.1f); }" % i
			var m := ShaderMaterial.new()
			m.shader = sh
			var sky := Sky.new()
			sky.sky_material = m
			sky.radiance_size = Sky.RADIANCE_SIZE_64
			env.background_mode = Environment.BG_SKY
			env.sky = sky
			env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
			env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		else:
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color.BLACK
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color.WHITE
			env.ambient_light_energy = 1.0 if i == 2 else 0.0
			env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		_envs.append(env)
	for i in AT_ONCE:
		var v := SubViewport.new()
		v.size = Vector2i(PX, PX)
		v.own_world_3d = true
		v.use_hdr_2d = true
		v.msaa_3d = main.get_viewport().msaa_3d
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var we := WorldEnvironment.new()
		we.environment = _envs[0]
		v.add_child(we)
		var c := Camera3D.new()
		c.projection = Camera3D.PROJECTION_ORTHOGONAL
		c.near = 0.01
		v.add_child(c)
		main.add_child(v)
		c.current = true
		_views.append([v, c, we])


func done() -> void:
	for v in _views:
		v[0].queue_free()
	_views.clear()


func _go_through(keys: Dictionary, names: Array, sums: Dictionary, solid: bool, sides: Array, near := true) -> void:
	var tree := main.get_tree()
	var grey := PlainFirst._paint_of(Color.GRAY)
	for side: Vector3 in sides:
		for at in range(0, names.size(), AT_ONCE):
			var these := names.slice(at, at + AT_ONCE)
			var made := []
			for j in these.size():
				made.append(_put(keys[these[j]], _views[j], side.normalized(), grey if solid else null, near))
			for k in 2 if solid else LIGHTS:
				for v in _views:
					v[2].environment = _envs[k]
				for w in 3:
					await tree.process_frame
				await RenderingServer.frame_post_draw
				for j in these.size():
					var img: Image = _views[j][0].get_texture().get_image()
					img.convert(Image.FORMAT_RGBAF)
					while img.get_width() > 1:
						img.shrink_x2()
					var c := img.get_pixel(0, 0)
					if not sums.has(these[j]):
						sums[these[j]] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
					sums[these[j]][k + (LIGHTS if solid else 0)] += Vector3(c.r, c.g, c.b)
			for n in made:
				n.queue_free()
			await tree.process_frame


# One surface of one thing, the others left out.
func _put(e: Array, view: Array, side: Vector3, instead: Material, near: bool) -> GeometryInstance3D:
	var mesh: Mesh = e[0]
	var g = e[3]
	var there: bool = is_instance_valid(g) and g.is_inside_tree()
	var at: Transform3D = g.global_transform if there else Transform3D.IDENTITY
	var n: GeometryInstance3D
	if is_instance_valid(g) and g is MultiMeshInstance3D and g.multimesh != null:
		n = MultiMeshInstance3D.new()
		n.multimesh = g.multimesh
		n.material_override = instead if instead != null else g.material_override
		if g.multimesh.instance_count > 0 and g.multimesh.transform_format == MultiMesh.TRANSFORM_3D:
			at = at * g.multimesh.get_instance_transform(0)
	else:
		n = MeshInstance3D.new()
		n.mesh = mesh
		for k in mesh.get_surface_count():
			n.set_surface_override_material(k, PlainFirst.hidden() if k != e[1] else (instead if instead != null else e[2]))
	view[0].add_child(n)
	if there:
		n.global_transform = g.global_transform
	var box := at * mesh.get_aabb()
	var wide := maxf(box.size.length(), 0.02)
	var from := (side + Vector3.UP * 6.0).normalized() if box.size.y / wide < 0.12 and wide > 3.0 else side   # (a floor, a field, a road: from above)
	var cam: Camera3D = view[1]
	var middle := box.get_center()
	var far := wide * 1.5 + 0.05
	if near and wide > 600.0:   # (the land around the map, in the haze of the distance: what of it is near counts)
		middle.y = box.end.y
		wide = 500.0
		far = 150.0
	cam.size = wide
	cam.far = far * 2.0 + box.size.length() + 1.0
	cam.look_at_from_position(middle + from * far, middle)
	return n


func _note(k: int, e: Array, s: Array) -> void:
	var fill := _fills(s[0], s[1])
	if fill < 0.0005:   # (nothing of it is to be seen)
		rows[k] = PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])
		return
	var part := clampf(fill / maxf(_fills(s[4], s[5]), 0.0001), 0.0, 1.0) if e[4] != PlainFirst.SOLID and s[5] != Vector3.ZERO else 1.0
	var lit: Vector3 = s[0] / fill
	var even: Vector3 = s[2] / fill
	var glow: Vector3 = s[3] / fill
	even += (lit - even - Vector3.ONE * 0.05).max(Vector3.ZERO)
	var tone := (even - glow).max(Vector3.ZERO)
	tone /= maxf(maxf(tone.x, maxf(tone.y, tone.z)), 1.0)
	var bright := maxf(glow.x, maxf(glow.y, glow.z))
	var t := Color(tone.x, tone.y, tone.z).linear_to_srgb()
	var c := Color(glow.x / bright, glow.y / bright, glow.z / bright).linear_to_srgb() if bright > 0.02 else Color.BLACK
	var row := PackedByteArray()
	for x in [t.r, t.g, t.b, part, c.r, c.g, c.b, bright / 16.0 * 256.0 / 255.0 if bright > 0.02 else 0.0]:
		row.append(clampi(roundi(x * 255.0), 0, 255))
	rows[k] = row
	var g = e[3]
	if is_instance_valid(g) and g.is_inside_tree():
		told.append([(g.global_transform * g.get_aabb()).size.length(), str(g.get_path()).trim_prefix("/root/Main/"), e[1], "%s, %d %% of it%s" % [t.to_html(false), roundi(part * 100.0), ", glows %s x %.2f" % [c.to_html(false), bright] if bright > 0.02 else ""]])


# (of the two pictures)
static func _fills(black: Vector3, white: Vector3) -> float:
	return 2.0 - (white.x - black.x + white.y - black.y + white.z - black.z) / 3.0
