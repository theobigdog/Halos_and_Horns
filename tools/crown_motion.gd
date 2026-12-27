# A crown that moves, as strips of pictures: the same moments from several sides at once, a row for each side.
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools/render_hidden.ps1 --gpu-index 1 --fixed-fps 30 -s res://tools/crown_motion.gd '--' --only=halo_koi '--shots=front,side' --from=3 --out=E:/.../koi
#   (--fixed-fps 30 makes every frame a thirtieth of a second of the shaders' TIME, however slow the graphics card)
#   --only    one crown id                                 --out     a folder (default tools/previews/crowns)
#   --shots   front, three, side, back, above, low, game (as big as it is in the game, 7 m off, on a 1440p screen)
#   --from    TIME of the first picture, --step seconds between two (0.1), --frames how many (12), --cols pictures in a row
#   --tile    how big each is (400)                        --name    the picture's name (default <id>_motion)
#   --film    every picture to a file of its own instead, <name>_<shot>_000.png and on, for a clip
#   --worn    a body's name instead of the team's plain one (a head)       --bare   the crown alone, nobody under it
#   --script  a crown's script anywhere on the disk, bare (what it was before, say)
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Bodies = preload("res://scripts/bodies.gd")

# [how far round him, how high over the crown (a share of the distance), how far off (0: so that it fills the picture), field of view]
const SHOTS := {"front": [0.0, 0.12, 0.0, 30.0], "three": [-0.65, 0.35, 0.0, 30.0], "side": [-PI / 2, 0.12, 0.0, 30.0], "back": [PI - 0.4, 0.3, 0.0, 30.0],
		"above": [-0.4, 1.3, 0.0, 30.0], "low": [-0.5, -0.3, 0.0, 30.0], "game": [-0.5, 0.08, 7.0, 24.0]}


func _initialize() -> void:
	_go.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.get_slice("=", 1)
		if a == "--" + name:
			return "1"
	return def


func _go() -> void:
	var out := _arg("out", ProjectSettings.globalize_path("res://tools/previews/crowns"))
	DirAccess.make_dir_recursive_absolute(out)
	var id := _arg("only", "halo_koi")
	var tile := int(_arg("tile", "400"))
	var file := _arg("name", id + "_motion")
	var film := _arg("film", "") != ""
	var root := Node3D.new()
	get_root().add_child(root)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.33, 0.36, 0.42)
	e.sky = Sky.new()
	e.sky.sky_material = ProceduralSkyMaterial.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.4
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 160, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	root.add_child(sun)

	var worn: Node3D
	if _arg("script", "") != "":
		worn = load(_arg("script", "")).crown(PackedVector3Array())
		root.add_child(worn)
	for role in ["angel", "demon"] if worn == null else []:
		for c in Characters.MORE_CROWNS[role]:
			if str(c[0]) != id:
				continue
			if _arg("bare", "") != "":
				worn = load(c[2]).crown(PackedVector3Array())
				root.add_child(worn)
				continue
			var o := Characters.default_outfit(role)
			for s in ["head", "upper", "lower"]:
				o[s] = _arg("worn", "AngelNovice" if role == "angel" else "DemonBrawler")
			o["crown"] = id
			o["skin"] = "natural"
			var b: Node3D = Bodies.make(role, o)
			root.add_child(b)
			b.set_process(false)
			var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
			ap.play("Idle", 0.0)
			ap.seek(0.0, true)
			ap.pause()
			var made: Node3D = load(c[2]).crown(PackedVector3Array())
			worn = b.find_child(str(made.name), true, false)
			made.free()
	await process_frame
	await process_frame
	var box := AABB()
	for mi: MeshInstance3D in worn.find_children("*", "MeshInstance3D", true, false):
		var g := mi.global_transform * mi.mesh.get_aabb()
		box = g if box.size == Vector3.ZERO else box.merge(g)
	var shots := _arg("shots", "front,side,game").split(",")
	var views := []
	for shot: String in shots:
		var how: Array = SHOTS[shot]
		var vp := SubViewport.new()
		vp.size = Vector2i(tile, tile)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.msaa_3d = Viewport.MSAA_4X
		vp.world_3d = get_root().world_3d
		get_root().add_child(vp)
		var cam := Camera3D.new()
		vp.add_child(cam)
		cam.fov = how[3]
		var mid := box.get_center() + Vector3(0, 0.03, 0)
		var far := float(how[2])
		if far == 0.0:
			far = maxf(box.size.x, box.size.z) * 0.5 / tan(deg_to_rad(cam.fov * 0.5)) + box.size.z * 0.4
		var dir := Vector3(0, float(how[1]), -1.0).normalized().rotated(Vector3.UP, float(how[0]))
		cam.position = mid + dir * far
		cam.look_at(mid if float(how[2]) == 0.0 else mid - Vector3(0, 0.7, 0))
		cam.current = true
		views.append(vp)
	var from := float(_arg("from", "1.0"))
	var step := float(_arg("step", "0.1"))
	var frames := int(_arg("frames", "12"))
	var cols := int(_arg("cols", str(frames)))
	var rows := int(ceil(float(frames) / cols))
	var sheet: Image
	for f in frames:
		while Engine.get_process_frames() < int((from + step * f) * 30.0):
			await process_frame
		await RenderingServer.frame_post_draw
		for i in views.size():
			var img: Image = (views[i] as SubViewport).get_texture().get_image()
			if film:
				img.save_png("%s/%s_%s_%03d.png" % [out, file, shots[i], f])
				continue
			if sheet == null:
				sheet = Image.create(tile * cols, tile * rows * views.size(), false, img.get_format())
			sheet.blit_rect(img, Rect2i(0, 0, tile, tile), Vector2i(f % cols * tile, (i * rows + f / cols) * tile))
	if sheet != null:
		sheet.save_png("%s/%s.png" % [out, file])
	print("%s/%s.png  %d x %d moments" % [out, file, views.size(), frames])
	OS.kill(OS.get_process_id())
