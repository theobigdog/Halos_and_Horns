# Scratch tool: angels at 3, 8, 16 and 30 m with the game's glow, no MSAA (Low quality), to see the halos far off
# (tools/previews/_halo_far.png).
#   tools/render_hidden.ps1 -s res://tools/_halo_far.gd
extends SceneTree


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var C = load("res://scripts/characters.gd")
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.42, 0.5, 0.62)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.7, 0.75)
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	vp.add_child(sun)
	var kinds := ["halo", "halo_double", "halo_star", "halo_thorn"]
	var dists := [3.0, 8.0, 16.0, 30.0]
	for i in 4:
		var o: Dictionary = C.default_outfit("angel")
		o["crown"] = kinds[i]
		var m: Node3D = C.build("angel", o, 1.7)
		vp.add_child(m)
		var d: float = dists[i]
		m.position = Vector3((i - 1.5) * d * 0.32, 0, -d)
		m.rotation.y = PI
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.position = Vector3(0, 1.6, 0)
	vp.add_child(cam)
	cam.look_at(Vector3(0, 1.4, -10))
	for i in 8:
		await process_frame
	var img := vp.get_texture().get_image()
	img.save_png("res://tools/previews/_halo_far.png")
	print("saved tools/previews/_halo_far.png")
	quit()
