# Map terrain templates (Ted, Dec 2), to look over. Run it hidden:
#   tools/render_hidden.ps1 -s res://tools/_terrain_view.gd '--' --biome=meadow --shot=0 --out=t_meadow
# writes tools/previews/_s_t_meadow.png.  --half=28 map size, --seed=1, --low
extends SceneTree

const Terrain = preload("res://scripts/terrain.gd")
const Graphics = preload("res://scripts/graphics.gd")


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if args.has("low"):
		Graphics.quality = 0
	load("res://scripts/models.gd").grime_material()
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 900)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.82, 0.9)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 140, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	root.add_child(sun)
	var half := float(args.get("half", "28"))
	var t0 := Time.get_ticks_msec()
	var t := Terrain.generate(str(args.get("biome", "meadow")), half, int(args.get("seed", "1")))
	var t1 := Time.get_ticks_msec()
	root.add_child(Terrain.make(t))
	var h := Terrain.unpack(t)
	var lo := 999.0
	var hi := -999.0
	for v in h:
		lo = minf(lo, v)
		hi = maxf(hi, v)
	print("%s: n %d step %.2f, %d ms to make, %d ms to build, heights %.2f..%.2f, %d chars" % [t["biome"], t["n"], t["step"], t1 - t0, Time.get_ticks_msec() - t1, lo, hi, str(t["h"]).length()])
	var cam := Camera3D.new()
	cam.fov = 60
	cam.far = 500
	root.add_child(cam)
	cam.current = true
	if int(args.get("shot", "0")) == 0:
		cam.position = Vector3(-half * 0.9, half * 0.9, half * 1.3)
		cam.look_at(Vector3(0, 0, 0))
	else:
		var gy := Terrain.height_at(t, h, -half * 0.5, half * 0.6)
		cam.position = Vector3(-half * 0.5, gy + 1.7, half * 0.6)
		cam.look_at(Vector3(half * 0.2, gy + 0.5, -half * 0.2))
	for f in 30:
		await process_frame
	var name := str(args.get("out", "terrain"))
	vp.get_texture().get_image().save_png("res://tools/previews/_s_%s.png" % name)
	print("terrain %s" % name)
	quit()
