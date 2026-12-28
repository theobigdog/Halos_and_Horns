# Pictures of a basket's fireworks (hoop_cheer.gd) and of the harp being played (harp_strings.gd), for looking them over. It needs a window to
# draw: tools/render_hidden.ps1 -s res://tools/basket_view.gd   writes tools/previews/_v_basket_*.png and _v_harp_*.png
extends SceneTree

const PropLib = preload("res://scripts/prop_library.gd")
const Hoops = preload("res://scripts/hoops.gd")
const Cheer = preload("res://scripts/hoop_cheer.gd")
const Strings = preload("res://scripts/harp_strings.gd")

var vp: SubViewport
var world: Node3D
var cam: Camera3D


func _initialize() -> void:
	_go.call_deferred()


func _stage(dark: bool) -> void:
	if vp != null:
		vp.free()
	vp = SubViewport.new()
	vp.size = Vector2i(960, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	world = Node3D.new()
	vp.add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.09, 0.1, 0.18) if dark else Color(0.62, 0.72, 0.85)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.72, 0.85)
	env.environment.ambient_light_energy = 0.3 if dark else 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 0.25 if dark else 1.0
	world.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.4, 0.42, 0.4)
	floor_mi.material_override = fm
	world.add_child(floor_mi)
	cam = Camera3D.new()
	world.add_child(cam)
	cam.current = true


func _shot(name: String) -> void:
	vp.get_texture().get_image().save_png("res://tools/previews/_v_%s.png" % name)
	print("wrote ", name)


func _go() -> void:
	for dark: bool in [false, true]:
		for kind: String in ["hoop_pole", "hoop_wall"]:
			_stage(dark)
			var h := Hoops.make(kind, 0)
			world.add_child(h)
			if kind == "hoop_wall":   # (a roof over it, too)
				var roof := StaticBody3D.new()
				var cs := CollisionShape3D.new()
				cs.shape = BoxShape3D.new()
				(cs.shape as BoxShape3D).size = Vector3(12, 0.2, 12)
				roof.add_child(cs)
				roof.position.y = 7.0
				world.add_child(roof)
				var mi := MeshInstance3D.new()
				mi.mesh = BoxMesh.new()
				(mi.mesh as BoxMesh).size = Vector3(12, 0.2, 12)
				roof.add_child(mi)
			cam.fov = 60
			cam.position = Vector3(2.5, 1.7, 9.5)
			cam.look_at(Vector3(0, 5.0, 0))
			for f in 12:
				await physics_frame
			var t0 := Time.get_ticks_msec()
			Cheer.go(h, 1, world)
			for at: float in [0.45, 0.95, 1.35, 1.9, 2.7]:
				while Time.get_ticks_msec() < t0 + at * 1000.0:
					await process_frame
				_shot("basket_%s_%s_%d" % [kind.trim_prefix("hoop_"), "night" if dark else "day", roundi(at * 100.0)])
	_stage(false)
	var harp: Node3D = PropLib.make_visual("choir_harp")
	world.add_child(harp)
	cam.fov = 26
	cam.position = Vector3(0.3, 1.15, 2.3)
	cam.look_at(Vector3(0.0, 1.05, 0))
	for f in 12:
		await process_frame
	_shot("harp_rest")
	var mi: MeshInstance3D = harp.find_children("m_strings__harp", "MeshInstance3D", true, false)[0]
	mi.material_override = mi.material_override.duplicate()
	for i in 3:
		Strings.play(mi.material_override, 0, [9.35, 9.55, 0.7][i], 0.013 * i)   # (as a run gets to its top, just after it, and in an easy bar)
		for f in 4:
			await process_frame
		_shot("harp_play_%d" % i)
	OS.kill(OS.get_process_id())
