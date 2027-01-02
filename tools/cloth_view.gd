# Somebody runs through a hanging banner (or up against one on a wall), as a strip: stopped by what is solid, as in a game, the cloth pushed by cloth_give.gd
# as their own screen would show it.   tools\render_hidden.ps1 -s res://tools/cloth_view.gd '--' [--jobs=who|banner|from|wall or free|camera,...]
# --disk: a banner read back from what the map keeps on the disk, as from the second visit on.
# who: a TALL name, or a prop's id. camera: x:y:z round the banner. Writes tools/previews/cloth_<n>.png.
extends SceneTree

const Bodies = preload("res://scripts/bodies.gd")
const Characters = preload("res://scripts/characters.gd")
const Models = preload("res://scripts/models.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const DT := 1.0 / 120.0
const DEF := "TallKnight|dungeon/banner_patternA_red|2.2|free|2.6:1.7:2.9,TallKnight|dungeon/banner_patternA_red|2.2|free|2.6:1.7:-2.9,crate|dungeon/banner_thin_red|1.8|free|2.6:1.7:2.9,TallKnight|dungeon/banner_patternA_red|2.2|wall|2.6:1.7:2.9"


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var jobs := DEF
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--jobs="):
			jobs = a.trim_prefix("--jobs=")
	var i := 0
	for j in jobs.split(","):
		i += 1
		await _strip(j.split("|"), i)
	OS.kill(OS.get_process_id())


func _strip(job: PackedStringArray, number: int) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(360, 400)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.environment.ambient_light_energy = 0.6
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 60, 0)
	sun.shadow_enabled = true
	vp.add_child(sun)
	for w: Array in [[Vector3(20, 0.2, 20), Vector3(0, -0.1, 0), true], [Vector3(6, 4, 0.3), Vector3(0, 2, -0.27), job[3] == "wall"]]:
		if w[2]:
			var sb := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			cs.shape = BoxShape3D.new()
			cs.shape.size = w[0]
			sb.add_child(cs)
			var mi := MeshInstance3D.new()
			mi.mesh = BoxMesh.new()
			mi.mesh.size = w[0]
			mi.material_override = StandardMaterial3D.new()
			mi.material_override.albedo_color = Color(0.45, 0.43, 0.42)
			sb.add_child(mi)
			sb.position = w[1]
			vp.add_child(sb)
	var banner := _banner(job[1])
	banner.position = Vector3(0, 0.45, 0)
	vp.add_child(banner)
	var who := job[0]
	var mover := CharacterBody3D.new()
	var half := 0.3
	var tall := 1.0
	var b: Node3D
	var ap: AnimationPlayer
	var sk: Skeleton3D
	var col := CollisionShape3D.new()
	if Characters.TALL.has(who):
		var role: String = load(Characters.TALL[who]).ROLE
		b = Bodies.make(role, {"head": who, "upper": who, "lower": who, "crown": Characters.default_outfit(role)["crown"], "skin": "natural", "trail": ""})
		b.set_process(false)
		tall = Bodies.height_for(role)
		col.shape = Bodies.make_shape(role)
		half = (col.shape as CapsuleShape3D).radius
	else:
		b = PropLib.make_visual(who)
		tall = PropLib.height(who)
		half = PropLib.half_width(who)
		col.shape = PropLib.make_shape(who)
	mover.add_child(b)
	col.position.y = tall * 0.5
	mover.add_child(col)
	mover.position = Vector3(0.12, 0.02, float(job[2]))
	vp.add_child(mover)
	if Characters.TALL.has(who):
		ap = b.find_children("*", "AnimationPlayer", true, false)[0]
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		sk = b.find_children("*", "Skeleton3D", true, false)[0]
		sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	var cam := Camera3D.new()
	cam.fov = 42.0
	vp.add_child(cam)
	var c := job[4].split_floats(":")
	cam.position = Vector3(c[0], c[1], c[2])
	cam.look_at(Vector3(0, 1.3, 0))
	cam.current = true
	for f in 4:
		await physics_frame
	var give: GDScript = load("res://scripts/cloth_give.gd") if ResourceLoader.exists("res://scripts/cloth_give.gd") else null
	var frames: Array[Image] = []
	var t := 0.0
	var next_shot := 0.05
	while frames.size() < 12:
		await physics_frame
		mover.move_and_collide(Vector3(0, 0, -5.0 * DT))
		if give != null:
			give.feel(mover.global_position, half, tall, true, DT)
		if ap != null:
			ap.advance(DT)
			b._process(DT)
			sk.advance(DT)
		t += DT
		if t >= next_shot:
			next_shot += 0.075
			await process_frame
			await RenderingServer.frame_post_draw
			frames.append(vp.get_texture().get_image())
	var w := frames[0].get_width()
	var h := frames[0].get_height()
	var out := Image.create(w * 6, h * 2, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		frames[i].convert(Image.FORMAT_RGBA8)
		out.blit_rect(frames[i], Rect2i(0, 0, w, h), Vector2i((i % 6) * w, (i / 6) * h))
	out.save_png("res://tools/previews/cloth_%d.png" % number)
	print("saved cloth_%d, got to z %.2f" % [number, mover.global_position.z])
	vp.queue_free()


func _banner(id: String) -> Node3D:
	var make := func() -> Node3D: return Models.make_structure(id)
	if "--disk" in OS.get_cmdline_user_args():
		return load("res://scripts/finished_pieces.gd").read(load("res://scripts/finished_writer.gd").write(make, make), {})
	return make.call()
