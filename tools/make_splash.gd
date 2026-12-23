# Draws the opening screens' pictures (Dec 10 rebuild, Ted: the old splash had "very old models in it"):
#   assets/splash/splash_bg.png   the chapel and the Demon Den at dusk, Amari and Krampus (today's default skins) in front
#   assets/splash/splash.png      the same with the logo (title_art.gd Logo) baked in: the boot splash (project.godot)
# Run hidden (it needs a real renderer):
#   tools\render_hidden.ps1 -s res://tools/make_splash.gd
#   tools\render_hidden.ps1 -s res://tools/make_splash.gd '--' --dir=res://tools/_ag_splash
# Options: --dir=<folder> (somewhere else, for trying things), --anims (animation names).
# Re-run it when the chapel, the Den or the default outfits change a lot, and after `py tools/make_wordmark.py`
# (the wordmark's shapes; Dec 14) or a change to title_art.gd's logo shaders, since the boot splash has the logo baked
# in. --logo_t=<seconds> picks the logo's moment (embers, highlights). --keep_bg redraws only the
# logo over the splash_bg.png already there: for a logo-only change, so the set isn't re-rendered.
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
	await _splash(dir)
	quit()


func _splash(dir: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	get_root().add_child(vp)
	if args.has("keep_bg"):
		# (--keep_bg: only the logo changed; lay it over the splash_bg.png already in `dir` instead of re-rendering the set)
		var bg := TextureRect.new()
		bg.texture = _fresh(dir.path_join("splash_bg.png"))
		bg.size = Vector2(W, H)
		vp.add_child(bg)
	else:
		await _render_set(vp, dir)
	var layer := CanvasLayer.new()
	vp.add_child(layer)
	var logo := TitleArt.Logo.new()
	logo.animate = false
	var r := TitleArt.SPLASH_LOGO
	logo.position = Vector2(r.position.x * W, r.position.y * H)
	logo.size = Vector2(r.size.x * W, r.size.y * H)
	layer.add_child(logo)
	# (the wordmark pictures straight from disk: right after `py tools/make_wordmark.py` the imported copies are still
	# the old ones until the editor re-imports them, and a -s run never does; Dec 13, the S-curve horns)
	logo._tex = _fresh(TitleArt.WORDMARK_PATH)
	(logo.material as ShaderMaterial).set_shader_parameter("nrm", _fresh(TitleArt.WORDMARK_NRM_PATH))
	(logo.material as ShaderMaterial).set_shader_parameter("fx", _fresh(TitleArt.WORDMARK_FX_PATH))
	(logo.material as ShaderMaterial).set_shader_parameter("flow", _fresh(TitleArt.WORDMARK_FLOW_PATH))
	# (Dec 14: the logo is lit and animated by its shaders; the still is taken at a moment with embers on the move
	# round HORNS and the highlights well placed on the gold)
	logo._t = float(args.get("logo_t", "3.2"))
	logo._tick()
	logo.queue_redraw()
	for f in 6:
		await process_frame
	vp.get_texture().get_image().save_png(dir.path_join("splash.png"))
	print("splash written: ", dir)
	vp.queue_free()
	await process_frame


# The same set as the title screen's live backdrop (title_stage.gd), posed and framed for a still: splash_bg.png.
func _render_set(vp: SubViewport, dir: String) -> void:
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


static func _fresh(path: String) -> Texture2D:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		return load(path)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
