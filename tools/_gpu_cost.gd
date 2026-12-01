# Scratch tool: what each walk-in building costs the graphics card, 1920 x 1080, from outside and (the same camera
# for all) from inside its doorway. Run hidden: tools/render_hidden.ps1 -s res://tools/_gpu_cost.gd
# Prints milliseconds a frame (median), the bare scene's own cost taken off. Compare rows; don't quote them alone.
extends SceneTree

const HollowBuildings = preload("res://scripts/hollow_buildings.gd")


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	get_root().add_child(vp)
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.glow_enabled = true
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.shadow_enabled = true
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 80
	vp.add_child(cam)
	cam.current = true
	var bare := {}
	for kind: String in ["", "cottage", "townhouse", "shop", "barn", "ruin", "chapel", "den"]:
		var n: Node3D = null
		if kind != "":
			n = HollowBuildings.make(kind, 0)
			vp.add_child(n)
		var row := []
		for v: Array in [["outside", Vector3(5, 2.5, 13), Vector3(0, 3, 0)], ["inside", Vector3(0, 1.7, 3.4), Vector3(0, 1.8, -4)]]:
			cam.position = v[1]
			cam.look_at(v[2])
			var times := []
			for f in 260:
				await process_frame
				if f > 100:
					times.append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
			times.sort()
			var mid: float = times[times.size() / 2]
			if kind == "":
				bare[v[0]] = mid
			row.append("%s %.2f ms" % [v[0], mid - float(bare[v[0]])])
		print("%s: %s%s" % [kind if kind != "" else "bare", ", ".join(row), "  (bare itself %.2f)" % bare["outside"] if kind == "" else ""])
		if n != null:
			n.free()
	quit()
