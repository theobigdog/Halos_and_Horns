# The Circuit halo's three tries beside today's (work in progress, goes once one is chosen): films of each on the Master Crafter's head.
#   tools/render_hidden.ps1 --fixed-fps 30 -s res://tools/circuit_tries.gd '--' --looks=now,snake,reboot,plug --shots=close,back --from=15 --step=0.1 --frames=150
# Every picture goes to tools/previews/circuit/<look>_<shot>_000.png.  --at=1.5,4.2 instead of from/step/frames: those moments of the round.
extends SceneTree

const Bodies = preload("res://scripts/bodies.gd")
const Characters = preload("res://scripts/characters.gd")
const Halo = preload("res://scripts/tall/theo_angel_halo.gd")

# [yaw round him from the front, how much higher than the halo (a share of the distance), how far, field of view, how far under the halo it looks]
const SHOTS := {"close": [PI - 0.35, 0.42, 1.12, 26.0, -0.03], "front": [-0.4, 0.3, 1.5, 26.0, 0.05], "back": [PI - 0.22, 0.12, 6.0, 24.0, 0.75], "low": [PI - 0.6, -0.1, 1.5, 26.0, 0.0],
		"above": [PI - 0.3, 1.4, 1.3, 26.0, 0.0]}


func _initialize() -> void:
	_go.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.get_slice("=", 1)
	return def


func _go() -> void:
	var out := ProjectSettings.globalize_path("res://tools/previews/circuit")
	DirAccess.make_dir_recursive_absolute(out)
	var tile := int(_arg("tile", "400"))
	var worn := _arg("worn", "TheoAngel")
	var shots := _arg("shots", "close,back").split(",")
	var views := []
	for look in _arg("looks", "now,snake,reboot,plug").split(","):
		var world: World3D
		var stage := Node3D.new()
		var heads := Vector3.ZERO
		for shot in shots:
			var vp := SubViewport.new()
			vp.size = Vector2i(tile, tile)
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			vp.msaa_3d = Viewport.MSAA_4X
			get_root().add_child(vp)
			if world == null:
				vp.own_world_3d = true
				world = vp.find_world_3d()
				vp.add_child(stage)
				heads = _stage(stage, look, worn)
			else:
				vp.world_3d = world
			var how: Array = SHOTS[shot]
			var cam := Camera3D.new()
			vp.add_child(cam)
			cam.fov = how[3]
			cam.position = heads + Vector3(0, float(how[1]), -1.0).normalized().rotated(Vector3.UP, float(how[0])) * float(how[2])
			cam.look_at(heads - Vector3(0, float(how[4]), 0))
			cam.current = true
			views.append([vp, "%s_%s" % [look, shot]])
	var times := []
	if _arg("at", "") != "":
		for x in _arg("at", "").split(","):
			times.append(float(x))
	else:
		for f in int(_arg("frames", "12")):
			times.append(float(_arg("from", "1.0")) + float(_arg("step", "0.1")) * f)
	for f in times.size():
		while Engine.get_process_frames() < int(times[f] * 30.0):
			await process_frame
		await RenderingServer.frame_post_draw
		for v in views:
			(v[0] as SubViewport).get_texture().get_image().save_png("%s/%s_%03d.png" % [out, v[1], f])
	print("%d pictures" % (times.size() * views.size()))
	OS.kill(OS.get_process_id())


func _stage(root: Node3D, look: String, who: String) -> Vector3:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.36, 0.42, 0.5)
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
	var o := Characters.default_outfit("angel")
	for s in ["head", "upper", "lower"]:
		o[s] = who
	o["crown"] = "none"
	o["skin"] = "natural"
	var b: Node3D = Bodies.make("angel", o)
	root.add_child(b)
	b.set_process(false)
	var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
	ap.play(_arg("anim", "Idle"), 0.0)
	if _arg("anim", "") == "":
		ap.seek(0.0, true)
		ap.pause()
	var at := Vector3(0, 1.7, 0)
	for ba: BoneAttachment3D in b.find_children("*", "BoneAttachment3D", true, false):
		if ba.bone_name == "head":
			var hull: PackedVector3Array = Characters.tall_script(who).hull()
			var c: Node3D = Halo.look(look, hull)
			ba.add_child(c)
			var n := 0
			for mi: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
				n += mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3
			print("%s: %d triangles, %d meshes" % [look, n, c.find_children("*", "MeshInstance3D", true, false).size()])
			at = (c.get_child(0) as Node3D).global_position
			break
	at.x = 0.0
	return at
