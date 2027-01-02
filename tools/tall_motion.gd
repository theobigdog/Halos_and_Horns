# Motion strips (a frame every --every seconds) for any tall body in Characters.TALL, with
# strafing and backpedalling, and the skeleton's modifiers (the cape, the crouch) stepped by hand at the same DT as
# the animation, so the cloth's springs see game-speed motion.
#   tools\render_hidden.ps1 -s res://tools/tall_motion.gd '--' --who=TallKnight --move=run --out=kn_run
#   --move   run | sprint | strafe (sideways to his left) | backpedal | walk | sneak | crouch (on the spot, down at the second frame) | fly | fastfly (a demon's, with its fire)
#            | jump (hop after hop at a run) | hop (on the spot)
#   --act=throw (at the second frame; with any move), --look=0.8 (up, radians; -0.8: down)
#   --fov=14 --at=0.4   closer in, and at which share of the height
#   --view   side | back | front ; --every=0.0333 ; --n=12 ; --skip=1.2
# Writes tools/previews/tall_m_<out>.png (frames left to right, top to bottom).
extends SceneTree

const Bodies = preload("res://scripts/bodies.gd")
const Characters = preload("res://scripts/characters.gd")
const DT := 1.0 / 120.0

var args := {}


func _arg(name: String, def: String) -> String:
	return args.get(name, def)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_all.call_deferred()


# --jobs=FILE: a strip for each line of it ("--who=... --move=... --out=..."), in one run.
func _all() -> void:
	var lines := PackedStringArray([""])
	if args.has("jobs"):
		lines = FileAccess.get_file_as_string(args["jobs"]).strip_edges().split("\n")
	for line in lines:
		if line != "":
			args = {}
			for a in line.strip_edges().split(" ", false):
				var kv := a.trim_prefix("--").split("=", true, 1)
				args[kv[0]] = kv[1] if kv.size() > 1 else "1"
		await _go()
	quit()


func _go() -> void:
	# --jobs=who/move/view/out/fov/at,who/...   several strips in one run (the rest of the options hold for all)
	var jobs := _arg("jobs", "")
	for job in jobs.split(",") if jobs != "" else PackedStringArray([""]):
		var f := job.split("/")
		for i in f.size():
			if f[i] != "":
				args[["who", "move", "view", "out", "fov", "at"][i]] = f[i]
		await _strip()
	OS.kill(OS.get_process_id())   # (Godot can hang for minutes on quit() right after drawing)


func _strip() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(360, 400)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.65, 0.8)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.environment.ambient_light_energy = 0.6
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.52, 0.42)
	ground.material_override = gm
	root.add_child(ground)

	var who := _arg("who", "TallKnight")
	var s = load(Characters.TALL[who])
	var role: String = s.ROLE
	var crown: String = Characters.set_crown(who) if Characters.set_crown(who) != "" else Characters.default_outfit(role)["crown"]
	var b := Bodies.make(role, {"head": who, "upper": who, "lower": who, "crown": crown, "skin": "natural", "trail": ""})
	root.add_child(b)
	b.rotation.y = -PI / 2   # (bodies face -Z: this faces +X)
	b.set_process(false)
	var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var sk: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]
	sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	var cam := Camera3D.new()
	cam.fov = float(_arg("fov", "30"))
	root.add_child(cam)
	cam.current = true
	await process_frame

	var move := _arg("move", "run")
	var every := float(_arg("every", "0.0333"))
	var n := int(_arg("n", "12"))
	var skip := float(_arg("skip", "1.2"))
	var view := _arg("view", "side")
	var h := Bodies.height_for(role)
	b.crouching = move == "sneak"
	var base_v := 6.0 if role == "angel" else 6.5
	var dirs := {"run": Vector3(base_v, 0, 0), "sprint": Vector3(base_v * 1.6, 0, 0), "walk": Vector3(3, 0, 0),
			"sneak": Vector3(base_v * 0.45, 0, 0), "strafe": Vector3(0, 0, -base_v), "backpedal": Vector3(-base_v, 0, 0), "crouch": Vector3.ZERO, "fly": Vector3(base_v, 0, 0), "fastfly": Vector3(base_v * 1.6, 0, 0),
			"jump": Vector3(base_v, 0, 0), "hop": Vector3.ZERO}
	var vel: Vector3 = dirs.get(move, Vector3(base_v, 0, 0))
	var p := Vector3.ZERO
	var t := 0.0
	var frames: Array[Image] = []
	var next_shot := skip
	var acted := false
	b._last = b.global_position
	if move in ["fly", "fastfly"]:
		b.flying = true
		p.y = 1.5
		var fire := preload("res://scripts/effects.gd").fly_flames()
		b.get_parent().add_child(fire)
		fire.emitting = true
		preload("res://scripts/effects.gd").flame_body(fire, func() -> Array: return [b, ""])
		b.set_meta("fire", fire)
		await process_frame
		await process_frame
	while frames.size() < n:
		p += vel * DT
		if move in ["jump", "hop"]:   # (up at the game's 5.6 m/s, down by its gravity, a moment on the ground)
			var at := fmod(t, 0.95)
			p.y = maxf(5.6 * at - 7.5 * at * at, 0.0)
		b.global_position = p
		ap.advance(DT)
		b._process(DT)
		if b.has_meta("fire"):
			var fx: Node3D = b.get_meta("fire").get_meta("fx")
			fx.set_process(false)
			b.get_meta("fire").position = p + Vector3.UP * 0.1
			fx._process(DT)
		sk.advance(DT)
		t += DT
		if move == "crouch" and t >= skip + every * 0.5:
			b.crouching = true
		if b.get("look") != null:
			b.look = Vector2(float(_arg("look", "0")), 0.0)
		if args.has("act") and not acted and t >= skip + every * 0.5:
			acted = true
			b.play_action({"throw": "Throw"}.get(args["act"], args["act"]), 0.45)
		if t + 0.0001 >= next_shot:
			next_shot += every
			var look := Vector3(p.x, p.y + h * float(_arg("at", "0.55")), p.z)
			match view:
				"side": cam.position = look + Vector3(0, h * 0.5, h * 3.4)
				"front": cam.position = look + Vector3(h * 3.0, h * 0.5, h * 1.2)
				_: cam.position = look + Vector3(-h * 2.4, h * 0.9, h * 1.9)
			cam.look_at(look)
			await process_frame
			await RenderingServer.frame_post_draw
			frames.append(vp.get_texture().get_image())
	var cols := mini(frames.size(), 6)
	var rows := int(ceil(frames.size() / float(cols)))
	var w := frames[0].get_width()
	var hh := frames[0].get_height()
	var out := Image.create(w * cols, hh * rows, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		var f := frames[i]
		f.convert(Image.FORMAT_RGBA8)
		out.blit_rect(f, Rect2i(0, 0, w, hh), Vector2i((i % cols) * w, (i / cols) * hh))
	var path := "res://tools/previews/tall_m_%s.png" % _arg("out", who + "_" + move)
	out.save_png(path)
	print("saved ", path)
	vp.queue_free()
	await process_frame
