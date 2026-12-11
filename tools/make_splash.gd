# Draws the opening screens' pictures (Dec 10 rebuild, Ted: the old splash had "very old models in it"):
#   assets/splash/splash_bg.png   the chapel and the Demon Den at dusk, Amari and Krampus (today's default skins) in front
#   assets/splash/splash.png      the same with the logo (title_art.gd Logo) baked in: the boot splash (project.godot)
#   assets/splash/run_angel.png / run_demon.png   the loading screen's chase: RUN_FRAMES run frames + one standing
#   assets/splash/pumpkin.png     the prop the demon hides as
# Run hidden (it needs a real renderer):
#   tools\render_hidden.ps1 -s res://tools/make_splash.gd
#   tools\render_hidden.ps1 -s res://tools/make_splash.gd '--' --only=splash --dir=res://tools/_ag_splash
# Options: --only=splash|sprites, --dir=<folder> (somewhere else, for trying things), --anims (animation names).
# Re-run it when the chapel, the Den or the default outfits change a lot, and after `py tools/make_wordmark.py`
# (the wordmark picture, Dec 11) since the boot splash has the logo baked in.
extends SceneTree

const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const Characters = preload("res://scripts/characters.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Backdrop = preload("res://scripts/backdrop.gd")
const TitleArt = preload("res://scripts/title_art.gd")
const TitleStage = preload("res://scripts/title_stage.gd")

const W := 1920
const H := 1080

var args := {}


func _initialize() -> void:
	_go.call_deferred()


static func anim_player(n: Node) -> AnimationPlayer:
	for c in n.find_children("*", "AnimationPlayer", true, false):
		return c
	return null


func _pose(body: Node3D, wanted: Array, at: float) -> String:
	var ap := anim_player(body)
	if ap == null:
		return ""
	if args.has("anims"):
		print("animations: ", ", ".join(ap.get_animation_list()))
	for w in wanted:
		if ap.has_animation(w):
			ap.play(w)
			ap.seek(at, true)
			ap.pause()
			return w
	return ""


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var dir := str(args.get("dir", "res://assets/splash"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var only := str(args.get("only", ""))
	if only in ["", "splash"]:
		await _splash(dir)
	if only in ["", "sprites"]:
		await _sprites(dir)
	quit()


func _splash(dir: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	get_root().add_child(vp)
	# The same set as the title screen's live backdrop (title_stage.gd), posed and framed for a still.
	var stage := TitleStage.new()
	stage.still = true
	vp.add_child(stage)
	await stage.build_set()
	var angel := Bodies.make_now("angel", Characters.default_outfit("angel"))
	var demon := Bodies.make_now("demon", Characters.default_outfit("demon"))
	stage.put_bodies(angel, demon)
	for f in 4:
		await process_frame
	_pose(angel, ["Cheer", "Spellcast_Raise", "Idle"], 0.55)
	_pose(demon, ["Taunt", "Interact", "Idle"], 0.6)
	stage.frame_for_splash()
	for f in int(args.get("wait", "50")):
		await process_frame
	vp.get_texture().get_image().save_png(dir.path_join("splash_bg.png"))
	var layer := CanvasLayer.new()
	vp.add_child(layer)
	var logo := TitleArt.Logo.new()
	logo.animate = false
	var r := TitleArt.SPLASH_LOGO
	logo.position = Vector2(r.position.x * W, r.position.y * H)
	logo.size = Vector2(r.size.x * W, r.size.y * H)
	layer.add_child(logo)
	for f in 6:
		await process_frame
	vp.get_texture().get_image().save_png(dir.path_join("splash.png"))
	print("splash written: ", dir)
	vp.queue_free()
	await process_frame


# Side-on sprite strips for the loading screen's chase (transparent, facing right).
func _sprites(dir: String) -> void:
	var fw := TitleArt.SPRITE_SIZE.x
	var fh := TitleArt.SPRITE_SIZE.y
	var vp := SubViewport.new()
	vp.size = Vector2i(fw, fh)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	get_root().add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.9, 0.85, 0.85)
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	root.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, -30, 0)
	key.light_energy = 1.3
	key.light_color = Color(1.0, 0.93, 0.82)
	root.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 150, 0)
	rim.light_energy = 0.8
	rim.light_color = Color(1.0, 0.6, 0.4)
	root.add_child(rim)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.75
	cam.position = Vector3(0, 1.12, 10)
	root.add_child(cam)
	cam.current = true
	for role in ["angel", "demon"]:
		var body := Bodies.make_now(role, Characters.default_outfit(role))
		body.rotation_degrees.y = -68.0    # (bodies face -Z: turned to run right, a little toward us)
		root.add_child(body)
		for f in 4:
			await process_frame
		var ap := anim_player(body)
		var strip := Image.create(fw * (TitleArt.RUN_FRAMES + 1), fh, false, Image.FORMAT_RGBA8)
		var run := _pose(body, ["Running_A", "Running_B", "Sprinting", "Walking_A"], 0.0)
		var length := ap.get_animation(run).length if ap != null and run != "" else 1.0
		for i in TitleArt.RUN_FRAMES + 1:
			if i < TitleArt.RUN_FRAMES:
				_pose(body, [run], length * i / TitleArt.RUN_FRAMES)
			else:
				_pose(body, ["Idle", "Unarmed_Idle"], 0.3)
			for f in 3:
				await process_frame
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			strip.blit_rect(img, Rect2i(0, 0, fw, fh), Vector2i(fw * i, 0))
		strip.save_png(dir.path_join("run_%s.png" % role))
		body.queue_free()
		await process_frame
	# the pumpkin, a little from above
	var pumpkin := preload("res://scripts/prop_library.gd").make_visual("pumpkin")
	root.add_child(pumpkin)
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 22.0
	cam.position = Vector3(0, 1.4, 3.4)
	cam.look_at(Vector3(0, 0.3, 0))
	vp.size = Vector2i(256, 256)
	for f in 6:
		await process_frame
	var pi := vp.get_texture().get_image()
	pi.convert(Image.FORMAT_RGBA8)
	pi.save_png(dir.path_join("pumpkin.png"))
	print("sprites written: ", dir)
	vp.queue_free()
	await process_frame
