# The handprint on the Hellish Butcher Shop's front (butcher_blood.gd), close and far, in the game's own light. Run hidden:
#   tools/render_hidden.ps1 -s res://tools/blood_view.gd '--' --out=new [--looks=0,1,2,3] [--shots=arm,m3,m10] [--times=day,night,lamp] [--low] [--yaw=0]
# writes tools/previews/_b_<out>_<look>_<shot>_<time>.png. "lamp": night, with a warm street lamp close by;
# --sheet=<png> tries another print's picture.
extends SceneTree

const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const Graphics = preload("res://scripts/graphics.gd")
const P := Vector3(2.325, 1.48, 5.5)
const SHOTS := {   # camera, looking at, fov
	"macro": [P + Vector3(0.02, 0.02, 0.38), P, 42.0],
	"arm": [P + Vector3(-0.1, 0.2, 0.75), P, 45.0],
	"side": [P + Vector3(0.75, 0.15, 0.55), P, 40.0],
	"m3": [P + Vector3(-0.7, 0.35, 2.9), P + Vector3(-0.2, 0.0, 0.0), 45.0],
	"m10": [P + Vector3(-2.0, 0.4, 9.8), P + Vector3(-0.6, 0.3, 0.0), 45.0],
	"back": [Vector3(-5.45, 1.35, -5.72), Vector3(-4.65, 1.28, -5.5), 60.0],
	"in1": [Vector3(2.35, 1.35, -1.75), Vector3(2.35, 1.24, -0.92), 45.0],
	"in2": [Vector3(4.9, 1.3, 1.55), Vector3(5.75, 1.15, 1.55), 45.0],
	"in3": [Vector3(-4.2, 1.35, -1.75), Vector3(-4.2, 1.28, -0.92), 45.0],
	"till": [Vector3(0.8, 1.0, 2.2), Vector3(0.75, 0.65, 1.3), 45.0],
}


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	Graphics.quality = 0 if args.has("low") else 2
	var vp := SubViewport.new()
	vp.size = Vector2i(1200, 900)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	var g = Graphics.new()
	vp.add_child(g)
	vp.msaa_3d = Viewport.MSAA_DISABLED if args.has("low") else Viewport.MSAA_4X
	if args.has("low"):
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.4, 0.38, 0.35)
	pm.material = gm
	ground.mesh = pm
	ground.position.y = -0.005
	vp.add_child(ground)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.78, 0.52)
	lamp.light_energy = 2.5
	lamp.omni_range = 9.0
	lamp.light_specular = 0.0
	var turn := Node3D.new()
	turn.rotation_degrees.y = float(args.get("yaw", "0"))
	vp.add_child(turn)
	lamp.position = Vector3(4.6, 3.0, 8.3)
	turn.add_child(lamp)
	var cam := Camera3D.new()
	cam.near = 0.05
	turn.add_child(cam)
	cam.current = true
	for look: String in str(args.get("looks", "0")).split(","):
		var b := HollowBuildings.make("butcher_shop", int(look))
		turn.add_child(b)
		if args.has("sheet"):
			var BB = load("res://scripts/butcher_blood.gd")
			var img := Image.load_from_file(args["sheet"])
			img.generate_mipmaps()
			for plain: bool in [false, true]:
				BB.print_material(plain).set_shader_parameter("print_tex", ImageTexture.create_from_image(img))
		for time: String in str(args.get("times", "day")).split(","):
			g.set_time_of_day("night" if time == "lamp" else time)
			lamp.visible = time == "lamp"
			for shot: String in str(args.get("shots", "arm")).split(","):
				var s: Array = SHOTS[shot]
				cam.position = s[0]
				cam.fov = s[2]
				cam.look_at(turn.to_global(s[1]))
				for f in 30:
					await process_frame
				var name := "_b_%s_%s_%s_%s" % [args.get("out", "x"), look, shot, time]
				vp.get_texture().get_image().save_png("res://tools/previews/%s.png" % name)
				print("saved ", name)
		b.queue_free()
		await process_frame
	OS.kill(OS.get_process_id())
