# The Circuit halo as it moves: films of it on the Master Crafter's head, close up and from behind as a player sees it, by day and by night.
#   tools/render_hidden.ps1 -s res://tools/circuit_halo_view.gd '--' --shots=close,back,night --times=0,2.2,4.5,6.7
#   --shots   of SHOTS below; --times=a,b,c moments of its round, or --frames=108: that many even steps of one whole round (a film that
#             repeats without a jump: his run and every light on him go by the same clock)
#   --worn    whose body (default TheoAngel); --tag a word before the file names; --tile pixels; --plain 1: flat gray sky (for a small GIF)
#   --card    1: nothing but its Wardrobe card, as bake_wardrobe.gd makes it, three times over (the light stands elsewhere in each)
#   --potato  1: as on the lowest graphics (no bloom)
#   --energy  a try at another strength (theo_angel_mat.gd ENERGY)
# Pictures: tools/previews/circuit/<tag><shot>_000.png
extends SceneTree

const Bodies = preload("res://scripts/bodies.gd")
const Characters = preload("res://scripts/characters.gd")
const Halo = preload("res://scripts/tall/theo_angel_halo.gd")

const ROUND := 9.0      # the halo's whole round, s (theo_angel_mat.gd ROUND)

# [yaw round him from the front, how much higher than the halo (a share of the distance), how far, field of view, how far under the halo
#  it looks, time of day, running]. 24 degrees on 400 pixels at 6 m: as big as on a 1440p screen
const SHOTS := {
	"close": [PI - 0.35, 0.42, 1.12, 26.0, -0.03, "day", false], "closenight": [PI - 0.35, 0.42, 1.12, 26.0, -0.03, "night", false],
	"front": [-0.4, 0.3, 1.5, 26.0, 0.05, "day", false], "macro": [PI - 0.2, 0.5, 0.62, 26.0, -0.01, "day", false],
	"back": [PI - 0.22, 0.12, 6.0, 24.0, 0.75, "day", true], "night": [PI - 0.22, 0.12, 6.0, 24.0, 0.75, "night", true],
	"cat": [PI - 0.1, 0.3, 1.5, 24.0, 0.12, "day", false],
}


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
	if _arg("card", "") != "":
		var thumbs = load("res://scripts/outfit_thumbs.gd").new()
		thumbs.use_disk = false
		get_root().add_child(thumbs)
		var pieces = load("res://scripts/wardrobe_pieces.gd")
		for j: Dictionary in pieces.jobs().filter(func(x): return x["id"] == "angel-crown-circuit_halo"):
			for i in 3:
				var model: Node3D = pieces.build(j["role"], j["outfit"], "all")
				pieces.show_only(model, j["show"])
				var img: Image = await thumbs.shoot(model, j["show"], str(j["outfit"]["head"]))
				img.save_png("%s/%scard_%d.png" % [out, _arg("tag", ""), i])
				await create_timer(1.3).timeout
		OS.kill(OS.get_process_id())
		return
	var tile := int(_arg("tile", "400"))
	var times := []
	if int(_arg("frames", "0")) > 0:
		for f in int(_arg("frames", "0")):
			times.append(ROUND * f / int(_arg("frames", "0")))
	else:
		for x in _arg("times", "0,2.2,4.5,6.7").split(","):
			times.append(float(x))
	var views := []
	for shot in _arg("shots", "close,back,night").split(","):
		var how: Array = SHOTS[shot]
		var vp := SubViewport.new()
		vp.size = Vector2i(tile, tile)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.msaa_3d = Viewport.MSAA_4X
		vp.own_world_3d = true
		get_root().add_child(vp)
		var g: Node = load("res://scripts/graphics.gd").new()      # (the game's own sky, sun and bloom)
		vp.add_child(g)
		if _arg("potato", "") != "":
			g.potato = true
			g.apply(0)
		g.set_time_of_day(how[5])
		if _arg("plain", "") != "":
			g.env.background_mode = Environment.BG_COLOR
			g.env.background_color = Color(0.56, 0.66, 0.78) if how[5] == "day" else Color(0.03, 0.035, 0.06)
		var b := _body(vp, how[6])
		var at: Vector3 = b[2].global_position
		at.x = 0.0
		var cam := Camera3D.new()
		vp.add_child(cam)
		cam.fov = how[3]
		cam.position = at + Vector3(0, float(how[1]), -1.0).normalized().rotated(Vector3.UP, float(how[0])) * float(how[2])
		cam.look_at(at - Vector3(0, float(how[4]), 0))
		cam.current = true
		views.append([vp, shot, b])
	for i in 20:
		await process_frame
	for f in times.size():
		for v in views:
			var b: Array = v[2]
			for m: ShaderMaterial in b[3]:
				m.set_shader_parameter("clock", times[f])
			var ap: AnimationPlayer = b[1]
			var long: float = ap.current_animation_length
			ap.seek(fposmod(times[f] * roundf(ROUND / long) * long / ROUND, long), true)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		for v in views:
			(v[0] as SubViewport).get_texture().get_image().save_png("%s/%s%s_%03d.png" % [out, _arg("tag", ""), v[1], f])
	print("%d pictures" % (times.size() * views.size()))
	OS.kill(OS.get_process_id())


# [his body, its AnimationPlayer (held still), the halo's ring, every material with a clock]
func _body(root: Node, running: bool) -> Array:
	var who := _arg("worn", "TheoAngel")
	var o := Characters.default_outfit("angel")
	for s in ["head", "upper", "lower"]:
		o[s] = who
	o["crown"] = "none"
	o["skin"] = "natural"
	var b: Node3D = Bodies.make_now("angel", o)
	root.add_child(b)
	b.process_mode = Node.PROCESS_MODE_DISABLED
	var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
	ap.play("Running_A" if running else "Idle", 0.0)
	ap.seek(0.0, true)
	var ring: Node3D = null
	for ba: BoneAttachment3D in b.find_children("*", "BoneAttachment3D", true, false):
		if ba.bone_name == "head" and ring == null:
			var c: Node3D = Halo.crown(Characters.tall_script(who).hull())
			ba.add_child(c)
			ring = c.get_child(0)
			var n := 0
			for mi: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
				n += mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3
			print("halo: %d triangles, %d meshes" % [n, c.find_children("*", "MeshInstance3D", true, false).size()])
	var mats := []
	for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as ShaderMaterial
		if m == null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			m = mi.get_active_material(0) as ShaderMaterial
		if m == null or not m.shader.code.contains("uniform float clock"):
			continue
		# (materials are shared: each body here gets its own, so its clock is its own)
		m = m.duplicate()
		mi.material_override = m
		mats.append(m)
		if m.shader.code.contains("uniform vec4 pose"):
			m.set_shader_parameter("pose", Vector4(0.1, 0.0, 0.0, 1.0))      # (his cat holds still)
		if _arg("energy", "") != "" and m.shader.code.contains("uniform float energy"):
			m.set_shader_parameter("energy", float(m.get_shader_parameter("energy")) * float(_arg("energy", "")))
	return [b, ap, ring, mats]
