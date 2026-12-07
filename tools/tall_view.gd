# A tall (or KayKit) body from several sides, for any spec tall_build.gd takes.
#   tools\render_hidden.ps1 -s res://tools/tall_view.gd '--' --spec=kk:Knight --out=knight_kk '--shots=front,three'
#   --spec    kk:Knight | kk:Knight:bare | a Characters.TALL name | res://scripts/tall/<x>.gd
#   --line    more specs (comma separated) stood in a row for the "lineup" shot
#   --sheet   shots to put side by side in one picture: tools/previews/tall_<out>_sheet.png (each also saved alone
#             unless --nosingles)
#   --skin    a skin id ; --crown a crown id
# Writes tools/previews/tall_<out>_<shot>.png
extends SceneTree

const B = preload("res://tools/tall_build.gd")

# [name, body yaw, camera position, look at, fov, animation, fraction]
const SHOTS := [
	["front", 0.0, Vector3(0, 1.05, -4.6), Vector3(0, 0.9, 0), 30.0, "Idle", 0.0],
	["three", -0.6, Vector3(0, 1.05, -4.6), Vector3(0, 0.9, 0), 30.0, "Idle", 0.0],
	["side", -PI / 2, Vector3(0, 1.05, -4.6), Vector3(0, 0.9, 0), 30.0, "Idle", 0.0],
	["back", PI + 0.5, Vector3(0, 1.05, -4.6), Vector3(0, 0.9, 0), 30.0, "Idle", 0.0],
	["backs", PI, Vector3(0, 1.05, -4.6), Vector3(0, 0.9, 0), 30.0, "Idle", 0.0],
	["face", 0.0, Vector3(0, 1.62, -1.1), Vector3(0, 1.56, 0), 22.0, "Idle", 0.0],
	["face3", -0.5, Vector3(0, 1.62, -1.1), Vector3(0, 1.56, 0), 22.0, "Idle", 0.0],
	["faceside", -PI / 2, Vector3(0, 1.62, -1.1), Vector3(0, 1.56, 0), 22.0, "Idle", 0.0],
	["torso", -0.35, Vector3(0, 1.4, -2.2), Vector3(0, 1.25, 0), 30.0, "Idle", 0.0],
	["torsoback", PI + 0.35, Vector3(0, 1.4, -2.2), Vector3(0, 1.25, 0), 30.0, "Idle", 0.0],
	["tpose", 0.0, Vector3(0, 1.05, -4.6), Vector3(0, 0.9, 0), 34.0, "", 0.0],
	["tpose3", -0.7, Vector3(0, 1.3, -3.0), Vector3(0, 1.2, 0), 34.0, "", 0.0],
	["walk", -1.0, Vector3(0, 1.05, -4.6), Vector3(0, 0.9, 0), 30.0, "Walking_A", 0.3],
	["run", -1.2, Vector3(0, 1.05, -4.6), Vector3(0, 0.9, 0), 30.0, "Running_A", 0.25],
	["run2", -1.2, Vector3(0, 1.05, -4.6), Vector3(0, 0.9, 0), 30.0, "Running_A", 0.75],
	["sprint", -1.4, Vector3(0, 1.05, -4.6), Vector3(0, 0.9, 0), 30.0, "Sprinting", 0.3],
	["throw", -0.5, Vector3(0, 1.05, -4.6), Vector3(0, 0.9, 0), 30.0, "Throw", 0.45],
	["throw2", -1.3, Vector3(0, 1.05, -4.6), Vector3(0, 0.9, 0), 30.0, "Throw", 0.3],
	["jump", -0.8, Vector3(0, 1.05, -4.6), Vector3(0, 0.9, 0), 30.0, "Jump_Full_Short", 0.4],
	["cheer", -0.3, Vector3(0, 1.05, -4.6), Vector3(0, 0.9, 0), 30.0, "Cheer", 0.5],
	["lineup", 0.25, Vector3(0, 1.0, -6.4), Vector3(0, 0.85, 0), 34.0, "Idle", 0.0],
	["crouch", -1.2, Vector3(0, 1.0, -4.6), Vector3(0, 0.8, 0), 30.0, "Walking_A", 0.3],
	["crouchf", -0.4, Vector3(0, 1.0, -4.6), Vector3(0, 0.8, 0), 30.0, "Idle", 0.0],
	# side-on and close, for the cloth against the legs
	["walks", -PI / 2, Vector3(0, 0.95, -3.0), Vector3(0, 0.85, 0), 30.0, "Walking_A", 0.3],
	["runs", -PI / 2, Vector3(0, 0.95, -3.0), Vector3(0, 0.85, 0), 30.0, "Running_A", 0.25],
	["run2s", -PI / 2, Vector3(0, 0.95, -3.0), Vector3(0, 0.85, 0), 30.0, "Running_A", 0.75],
	["sprints", -PI / 2, Vector3(0, 0.95, -3.0), Vector3(0, 0.85, 0), 30.0, "Sprinting", 0.3],
	["crouchs", -PI / 2, Vector3(0, 0.9, -3.0), Vector3(0, 0.75, 0), 30.0, "Walking_A", 0.3],
	# looking down her neckline from a little above and in front (Ted, Dec 7: the bust from above)
	["down", 0.0, Vector3(0, 1.62, -0.62), Vector3(0, 1.17, 0), 34.0, "Idle", 0.0],
	["down3", -0.45, Vector3(0, 1.62, -0.62), Vector3(0, 1.17, 0), 34.0, "Idle", 0.0],
	["bustside", -PI / 2, Vector3(0, 1.22, -0.95), Vector3(0, 1.17, 0), 34.0, "Idle", 0.0],
	["bust3", -0.9, Vector3(0, 1.3, -0.8), Vector3(0, 1.17, 0), 34.0, "Idle", 0.0],
	["chest", 0.0, Vector3(0, 1.22, -0.9), Vector3(0, 1.2, 0), 34.0, "Idle", 0.0],
	# the Wardrobe's big picture zoomed in on her front (Ted's screenshot, Dec 7)
	["cleave", 0.0, Vector3(0, 1.36, -0.5), Vector3(0, 1.25, 0), 30.0, "Idle", 0.0],
	["ward", 0.0, Vector3(0, 1.36, -0.7), Vector3(0, 1.14, 0), 40.0, "Idle", 0.0],
	["crouchis", -PI / 2, Vector3(0, 0.9, -3.0), Vector3(0, 0.75, 0), 30.0, "Idle", 0.0],
]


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
	load("res://scripts/sara/sara_set.gd").force_owned = true
	var spec := _arg("spec", "kk:Knight")
	var out := _arg("out", "x")
	var want := _arg("shots", "front")
	var sheet := _arg("sheet", "")
	var vp := SubViewport.new()
	vp.size = Vector2i(int(_arg("w", "900")), int(_arg("h", "1100")))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.36, 0.5, 0.72)
	sm.sky_horizon_color = Color(0.72, 0.76, 0.82)
	sm.ground_horizon_color = Color(0.6, 0.6, 0.6)
	sm.ground_bottom_color = Color(0.3, 0.3, 0.32)
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.4
	e.ssao_enabled = true
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(float(_arg("sunx", "-40")), float(_arg("suny", "160")), 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.42, 0.47, 0.4)
	ground.material_override = gm
	root.add_child(ground)

	var t0 := Time.get_ticks_msec()
	var body := B.make(spec, _arg("skin", "natural"), _arg("crown", ""))
	print("built %s in %d ms" % [spec, Time.get_ticks_msec() - t0])
	root.add_child(body)
	var tris := 0
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		if m:
			for s in m.get_surface_count():
				var a := m.surface_get_arrays(s)
				tris += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3
	print("triangles: %d" % tris)
	var others := []
	var line := _arg("line", "")
	if line != "":
		var specs := line.split(",")
		for i in specs.size():
			var o := B.make(specs[i])
			o.position.x = 0.9 * ((i + 2) / 2) * (1 if i % 2 == 0 else -1)
			o.visible = false
			root.add_child(o)
			others.append(o)
	var demon := B.role_of(spec) == "demon"
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	for f in 10:
		await process_frame
	var imgs: Array[Image] = []
	for name in want.split(","):
		var s: Array = []
		for r in SHOTS:
			if r[0] == name:
				s = r
		if s.is_empty():
			print("no shot ", name)
			continue
		body.rotation.y = s[1]
		for o in others:
			o.visible = s[0] == "lineup"
			o.rotation.y = s[1]
		for b in [body] + others:
			var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
			b.set_process(false)
			if s[5] == "":
				ap.stop()
				var sk: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]
				sk.reset_bone_poses()
			else:
				ap.play(s[5], 0.0)
				ap.seek(ap.current_animation_length * s[6], true)
				ap.pause()
			if b.get("_crouch") != null and b._crouch:
				b._crouch.amount = 1.0 if s[0].begins_with("crouch") else 0.0
		var k := 0.6 if demon and s[0] != "lineup" else 1.0
		if s[0] == "lineup":
			k = float(_arg("linek", "1.0"))
		cam.position = s[2] * k
		cam.fov = s[4]
		cam.look_at(s[3] * k)
		for f in int(_arg("settle", "6")):
			await process_frame
		var img := vp.get_texture().get_image()
		if _arg("nosingles", "") == "":
			img.save_png("res://tools/previews/tall_%s_%s.png" % [out, s[0]])
		if sheet != "":
			imgs.append(img)
	if sheet != "" and not imgs.is_empty():
		var w := imgs[0].get_width()
		var h := imgs[0].get_height()
		var cols := mini(imgs.size(), int(_arg("cols", "3")))
		var rows := int(ceil(imgs.size() / float(cols)))
		var big := Image.create(w * cols, h * rows, false, Image.FORMAT_RGBA8)
		for i in imgs.size():
			imgs[i].convert(Image.FORMAT_RGBA8)
			big.blit_rect(imgs[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
		var sc := float(_arg("sheetscale", "0.5"))
		big.resize(int(big.get_width() * sc), int(big.get_height() * sc), Image.INTERPOLATE_LANCZOS)
		big.save_png(sheet if sheet.begins_with("res://") else "res://tools/previews/tall_%s_sheet.png" % out)
	print("saved")
	quit()
