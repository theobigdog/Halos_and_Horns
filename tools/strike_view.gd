# An animated prop through its E action, moment by moment: --jobs=prop|t,t,t,...|x:y:z (the eye, in prop sizes)|field of view. Writes tools/previews/strike_<n>.png.
#   tools\render_hidden.ps1 -s res://tools/strike_view.gd '--' '--jobs=tool_anvil|0,0.1,0.28,0.4,0.45,0.7,0.95,1.1,1.3,1.5,1.7,2|1.2:1.3:1.6|22'
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const Tools = preload("res://scripts/tool_props.gd")


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var jobs := "tool_anvil|0,0.1,0.28,0.4,0.45,0.7,0.95,1.1,1.3,1.5,1.7,2|0.35:0.95:1.9|24"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--jobs="):
			jobs = a.trim_prefix("--jobs=")
	var number := 0
	for job in jobs.split(";"):
		number += 1
		var j := job.split("|")
		var vp := SubViewport.new()
		vp.size = Vector2i(360, 320)
		vp.own_world_3d = true
		vp.msaa_3d = Viewport.MSAA_4X
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color(0.5, 0.53, 0.58)
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.85, 0.87, 0.95)
		env.environment.ambient_light_energy = 0.7
		vp.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation = Vector3(-0.7, 0.5, 0)
		vp.add_child(sun)
		var v := PropLib.make_visual(j[0])
		vp.add_child(v)
		var size: Vector3 = Tools.SPECS[j[0]][1]
		var cam := Camera3D.new()
		cam.fov = float(j[3])
		vp.add_child(cam)
		var e := j[2].split_floats(":")
		cam.position = Vector3(e[0], e[1], e[2]) * size.length()
		cam.look_at(Vector3(0, size.y * 0.85, 0))
		var acts := {}
		for n: Node in v.find_children("Act_*", "Node3D", true, false):
			n.set_meta("rest", (n as Node3D).transform)
			acts[str(n.name).trim_prefix("Act_")] = n
		var shots: Array[Image] = []
		for t in j[1].split_floats(","):
			Tools.pose(j[0], acts, t)
			for f in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			shots.append(vp.get_texture().get_image())
		var w := shots[0].get_width()
		var h := shots[0].get_height()
		var out := Image.create(w * 6, h * ceili(shots.size() / 6.0), false, Image.FORMAT_RGBA8)
		for i in shots.size():
			shots[i].convert(Image.FORMAT_RGBA8)
			out.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i((i % 6) * w, (i / 6) * h))
		out.save_png("res://tools/previews/strike_%d.png" % number)
		print("saved strike_%d of %s, parts %s" % [number, j[0], acts.keys()])
		vp.queue_free()
	OS.kill(OS.get_process_id())
