# Draws the opening screens' pictures: one set (title_stage.gd: the chapel and the Demon Den, the default angel and demon in front),
# posed once and then stood still, in three lights that lie exactly over each other:
#   assets/splash/splash_night.png   night, every lamp out. Its alpha is the two characters' shape: what drifts over the picture
#                                    passes behind them (loading_screen.gd)
#   assets/splash/splash_lamps.png   the same night with every lamp lit
#   assets/splash/splash_bg.png      sunrise: the title screen's own light (the loading screen ends in it, title_screen.gd starts in it)
#   assets/splash/splash.png         the night with the logo (title_art.gd Logo) baked in: the boot splash (project.godot), which the
#                                    loading screen's first frame has to match
# They are as high as a 16:9 picture and wider, so an ultra-wide window is filled too; the middle 16:9 is the picture as
# framed, and narrower windows see a little less of its sides (title_art.gd SPLASH_*).
# Run hidden (it needs a real renderer), then `--import`:
#   tools\render_hidden.ps1 -s res://tools/make_splash.gd
#   tools\render_hidden.ps1 -s res://tools/make_splash.gd '--' --dir=res://tools/previews/splash
# Options: --dir=<folder> (somewhere else, for trying things), --at=<seconds> (which moment of the angel's open_wings.gd),
# --demon_at=<seconds> (which of his taunt).
# Re-run it when the chapel, the Den or the default outfits change a lot, and after `py tools/make_wordmark.py`
# (the wordmark's shapes; Dec 14) or a change to title_art.gd's logo shaders, since the boot splash has the logo baked
# in. --keep_bg redraws only the logo over the splash_night.png already there: for a logo-only change, so the set isn't
# re-rendered. After a change to the set, look at loading_screen.gd's LAMPS too: they are places in these pictures.
extends SceneTree

const Characters = preload("res://scripts/characters.gd")
const Bodies = preload("res://scripts/bodies.gd")
const TitleArt = preload("res://scripts/title_art.gd")
const TitleStage = preload("res://scripts/title_stage.gd")
const OpenWings = preload("res://scripts/open_wings.gd")

const H := 1080
const W := int(H * TitleArt.SPLASH_ASPECT)

const NIGHT_SKY := """
shader_type sky;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { s += a * vn(p); p *= 2.03; a *= 0.5; } return s; }
void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, 0.0, 1.0);
	float side = smoothstep(-0.5, 0.5, d.x);           // 0 heaven (left) .. 1 hell (right), as in title_stage.gd
	vec3 col = mix(mix(vec3(0.045, 0.07, 0.165), vec3(0.006, 0.012, 0.045), pow(up, 0.5)), mix(vec3(0.12, 0.028, 0.032), vec3(0.018, 0.006, 0.02), pow(up, 0.5)), side);
	vec2 uv = d.xz / max(d.y + 0.25, 0.05);
	float c = smoothstep(0.42, 0.85, fbm(uv * 1.3 + vec2(3.1, 0.7)));
	col = mix(col, mix(vec3(0.10, 0.13, 0.22), vec3(0.09, 0.03, 0.035), side), c * 0.7 * smoothstep(0.0, 0.25, up));
	// the stars, fewer and fainter on hell's side
	vec2 g = d.xy / max(-d.z, 0.05) * 60.0;
	vec2 id = floor(g);
	float r = h21(id);
	float s = smoothstep(0.16, 0.0, length(fract(g) - 0.5 - (vec2(h21(id + 3.1), h21(id + 7.7)) - 0.5) * 0.6));
	col += vec3(0.9, 0.93, 1.0) * s * step(0.93, r) * (1.0 - c) * smoothstep(0.05, 0.3, up) * mix(1.0, 0.35, side) * (0.35 + 0.65 * h21(id + 1.3));
	COLOR = col;
}
"""

var args := {}


func _initialize() -> void:
	_go.call_deferred()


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
	if not args.has("keep_bg"):
		await _render_set(vp, dir)
		for c in vp.get_children():
			c.queue_free()
	vp.disable_3d = true
	vp.transparent_bg = false
	Engine.time_scale = 1.0
	var night := Image.load_from_file(ProjectSettings.globalize_path(dir.path_join("splash_night.png")))
	night.convert(Image.FORMAT_RGB8)   # (without the characters' shape)
	var bg := TextureRect.new()
	bg.texture = ImageTexture.create_from_image(night)
	bg.size = Vector2(W, H)
	vp.add_child(bg)
	var layer := CanvasLayer.new()
	vp.add_child(layer)
	var logo := TitleArt.Logo.new()
	logo.animate = false
	var r := TitleArt.splash_logo(Rect2(0, 0, W, H))
	logo.position = r.position
	logo.size = r.size
	layer.add_child(logo)
	# (the wordmark pictures straight from disk: right after `py tools/make_wordmark.py` the imported copies are still
	# the old ones until the editor re-imports them, and a -s run never does; Dec 13, the S-curve horns)
	logo._tex = _fresh(TitleArt.WORDMARK_PATH)
	(logo.material as ShaderMaterial).set_shader_parameter("nrm", _fresh(TitleArt.WORDMARK_NRM_PATH))
	(logo.material as ShaderMaterial).set_shader_parameter("fx", _fresh(TitleArt.WORDMARK_FX_PATH))
	(logo.material as ShaderMaterial).set_shader_parameter("flow", _fresh(TitleArt.WORDMARK_FLOW_PATH))
	# (Dec 14: the logo is lit and animated by its shaders; the still is taken at a moment with embers on the move
	# round HORNS and the highlights well placed on the gold. The loading screen's live one goes on from that moment)
	logo._t = TitleArt.SPLASH_LOGO_T
	logo._tick()
	logo.queue_redraw()
	for f in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_png(dir.path_join("splash.png"))
	print("splash written: ", dir)
	vp.queue_free()
	await process_frame


func _light(stage: Node3D, at: Vector3, color: Color, energy: float, reach: float, shadow := false) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.light_specular = 0.1
	l.shadow_enabled = shadow
	stage.add_child(l)


func _shot(vp: SubViewport) -> Image:
	for f in int(args.get("wait", "50")):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


# The same set as the title screen's live backdrop (title_stage.gd), posed and framed for a still.
func _render_set(vp: SubViewport, dir: String) -> void:
	var stage := TitleStage.new()
	stage.still = true
	vp.add_child(stage)
	await stage.build_set()
	var angel := Bodies.make_now("angel", Characters.default_outfit("angel"))
	var demon := Bodies.make_now("demon", Characters.default_outfit("demon"))
	demon.set("wings_open", true)   # (a demon shuts his wings standing still; in the picture they are open)
	stage.put_bodies(angel, demon)
	stage.frame_for_splash()
	for f in 40:
		await process_frame
	# the angel with her wings spread (open_wings.gd, which holds them wide from 1.85 to 3 seconds in), the demon laughing at it
	while not OpenWings.prepare(angel):
		await process_frame
	OpenWings.play(angel)
	var at := float(args.get("at", "2.6"))
	while (angel.get("anim") as AnimationPlayer).current_animation_position < at:
		await process_frame
	angel.process_mode = Node.PROCESS_MODE_DISABLED
	demon.play_first(["Taunt", "Interact"], 60.0)
	while (demon.get("anim") as AnimationPlayer).current_animation_position < float(args.get("demon_at", "0.6")):
		await process_frame
	demon.process_mode = Node.PROCESS_MODE_DISABLED
	Engine.time_scale = 0.0   # (the grass, the trees, the clouds and the fires stand still too)

	# sunrise: the title screen's light
	var img := await _shot(vp)
	img.convert(Image.FORMAT_RGB8)
	img.save_png(dir.path_join("splash_bg.png"))

	# night, every lamp out
	var env: Environment = (stage.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	var sky: ShaderMaterial = env.sky.sky_material
	var night_sky := Shader.new()
	night_sky.code = NIGHT_SKY
	sky.shader = night_sky
	env.ambient_light_color = Color(0.42, 0.52, 0.95)
	env.ambient_light_energy = 0.17
	env.fog_light_color = Color(0.07, 0.08, 0.16)
	var sun: DirectionalLight3D = stage.find_children("*", "DirectionalLight3D", true, false)[0]
	sun.light_color = Color(0.55, 0.68, 1.0)   # (the moon)
	sun.light_energy = 0.16
	for l in stage.find_children("*", "OmniLight3D", true, false):
		if l.get_parent() == stage:
			l.visible = false
	var night := await _shot(vp)

	# every lamp lit: the chapel's door and windows spill gold, the Den's mouth and braziers spill embers
	var gold := Color(1.0, 0.72, 0.34)
	_light(stage, TitleStage.from_chapel(0.0, 4.4) + Vector3.UP * 2.2, gold, 14.0, 12.0, true)
	_light(stage, TitleStage.from_chapel(0.0, 9.4) + Vector3.UP * 1.7, gold, 4.4, 15.0)                           # (out over the grass)
	_light(stage, TitleStage.from_chapel(0.0, 8.4) + Vector3.UP * 5.2, Color(1.0, 0.8, 0.46), 2.8, 10.0)         # (the rose window)
	_light(stage, TitleStage.from_chapel(0.0, 5.4) + Vector3.UP * 10.2, Color(1.0, 0.76, 0.38), 9.0, 7.0, true)  # (under the bell)
	_light(stage, TitleStage.from_den(0.0, 3.2) + Vector3.UP * 1.6, Color(1.0, 0.25, 0.05), 14.0, 11.0, true)
	_light(stage, TitleStage.from_den(0.0, 8.4) + Vector3.UP * 1.3, Color(1.0, 0.27, 0.05), 7.0, 14.0)
	_light(stage, TitleStage.from_den(-2.9, 6.4) + Vector3.UP * 2.0, Color(1.0, 0.42, 0.1), 5.0, 6.5)
	_light(stage, TitleStage.from_den(2.9, 6.4) + Vector3.UP * 2.0, Color(1.0, 0.42, 0.1), 5.0, 6.5)
	_light(stage, TitleStage.from_den(0.0, 8.0) + Vector3.UP * 5.4, Color(1.0, 0.34, 0.08), 4.0, 7.5)
	_light(stage, angel.position + Vector3(0.1, 2.1, 0.7), Color(1.0, 0.84, 0.5), 1.8, 4.0)
	_light(stage, demon.position + Vector3(-0.45, 0.7, 0.8), Color(1.0, 0.36, 0.09), 1.6, 3.2)
	img = await _shot(vp)
	img.convert(Image.FORMAT_RGB8)
	img.save_png(dir.path_join("splash_lamps.png"))

	# the two characters' shape, into the night's alpha
	for c in stage.get_children():
		if c is Node3D and not c in [angel, demon, stage.cam] and not c is Light3D and not c is WorldEnvironment:
			(c as Node3D).visible = false
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.glow_enabled = false
	env.fog_enabled = false
	vp.transparent_bg = true
	var pair := await _shot(vp)
	var px := night.get_data()
	var shape := pair.get_data()
	for i in range(3, px.size(), 4):
		px[i] = shape[i]
	Image.create_from_data(night.get_width(), night.get_height(), false, Image.FORMAT_RGBA8, px).save_png(dir.path_join("splash_night.png"))


static func _fresh(path: String) -> Texture2D:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		return load(path)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
