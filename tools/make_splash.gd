# Draws the game's splash screen (shown while the game starts): the chapel and the Demon Den facing each other
# across the ground, an angel and a demon in front, the title over it. Writes res://assets/splash/splash.png.
# Run hidden (it needs a real renderer):
#   $r = { param($a) & tools\render_hidden.ps1 @a }; & $r @('-s', 'res://tools/make_splash.gd')
# Options: --out=<path> (another file, for trying things), --anims (prints the characters' animation names).
extends SceneTree

const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const Characters = preload("res://scripts/characters.gd")
const Bodies = preload("res://scripts/bodies.gd")
const Backdrop = preload("res://scripts/backdrop.gd")

const W := 1920
const H := 1080


func _initialize() -> void:
	_go.call_deferred()


func _anim_player(n: Node) -> AnimationPlayer:
	for c in n.find_children("*", "AnimationPlayer", true, false):
		return c
	return null


func _pose(body: Node3D, wanted: Array, at: float, show: bool) -> void:
	var ap := _anim_player(body)
	if ap == null:
		return
	if show:
		print("animations: ", ", ".join(ap.get_animation_list()))
	for w in wanted:
		if ap.has_animation(w):
			ap.play(w)
			ap.seek(at, true)
			ap.pause()
			return


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.transparent_bg = false
	get_root().add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)

	# Sky: dusk, gold over the chapel's side, smouldering red over the Den's.
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = """
shader_type sky;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { s += a * vn(p); p *= 2.03; a *= 0.5; } return s; }
void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, -0.2, 1.0);
	float side = smoothstep(-0.55, 0.55, d.x);           // 0 heaven (left) .. 1 hell (right)
	vec3 heaven_lo = vec3(1.0, 0.86, 0.6);
	vec3 heaven_hi = vec3(0.42, 0.62, 0.95);
	vec3 hell_lo = vec3(0.95, 0.36, 0.12);
	vec3 hell_hi = vec3(0.16, 0.05, 0.08);
	float t = pow(clamp(up, 0.0, 1.0), 0.55);
	vec3 col = mix(mix(heaven_lo, heaven_hi, t), mix(hell_lo, hell_hi, t), side);
	// clouds: soft gold puffs on the left, dark smoke on the right
	vec2 uv = d.xz / max(d.y + 0.25, 0.05);
	float c = smoothstep(0.45, 0.85, fbm(uv * 1.4 + vec2(3.1, 0.7)));
	vec3 cloud = mix(vec3(1.0, 0.95, 0.85), vec3(0.12, 0.06, 0.06), side);
	col = mix(col, cloud, c * 0.75 * smoothstep(0.0, 0.25, up));
	// a sun glow low over the chapel, an ember glow low over the Den
	col += vec3(1.0, 0.8, 0.45) * pow(max(dot(d, normalize(vec3(-0.75, 0.18, -0.6))), 0.0), 24.0) * 1.4;
	col += vec3(1.0, 0.25, 0.05) * pow(max(dot(d, normalize(vec3(0.8, 0.05, -0.6))), 0.0), 10.0) * 0.8;
	COLOR = col;
}
"""
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.78, 0.75)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.55   # (the game's own glow: graphics.gd)
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 0.95
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	e.fog_enabled = true
	e.fog_density = 0.004
	e.fog_sky_affect = 0.0
	e.fog_light_color = Color(0.8, 0.6, 0.5)
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-24, -62, 0)    # low, from the chapel's side
	sun.light_color = Color(1.0, 0.88, 0.7)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	root.add_child(sun)
	var ember := OmniLight3D.new()
	ember.light_color = Color(1.0, 0.32, 0.08)
	ember.light_energy = 3.0
	ember.omni_range = 18.0
	ember.light_specular = 0.0
	ember.position = Vector3(8, 3.0, -2.0)
	root.add_child(ember)

	# Ground: meadow under the chapel, cinders and brimstone under the Den, a strip of earth between.
	var base := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	base.mesh = pm
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.3, 0.36, 0.24)
	base.material_override = bm
	base.position.y = -0.02
	root.add_child(base)
	for g in [["grass", Vector3(-30, 0, -20), Vector3(60, 0.1, 80)], ["hell_cinders", Vector3(30, 0, -20), Vector3(60, 0.1, 80)],
			["earth", Vector3(0, 0.005, -10), Vector3(5, 0.1, 60)]]:
		var gb := GroundBlock.make(g[0], g[2])
		gb.position = g[1]
		root.add_child(gb)

	root.add_child(Backdrop.make(str(args.get("backdrop", "hills")), 40.0, "splash", 0.0))
	var chapel := HollowBuildings.make("chapel", 0)
	chapel.position = Vector3(-13.5, 0, -13)
	chapel.rotation_degrees.y = 32
	root.add_child(chapel)
	var den := HollowBuildings.make("den", 0)
	den.position = Vector3(13.5, 0, -13)
	den.rotation_degrees.y = -32
	root.add_child(den)

	var angel := Bodies.make("angel", Characters.default_outfit("angel"))
	angel.position = Vector3(-1.3, 0, 6.2)
	angel.rotation_degrees.y = 180 + 35    # (bodies face -Z: turned toward the camera and the demon)
	root.add_child(angel)
	var demon := Bodies.make("demon", Characters.default_outfit("demon"))
	demon.position = Vector3(1.2, 0, 6.4)
	demon.rotation_degrees.y = 180 - 40
	root.add_child(demon)
	for f in 4:
		await process_frame
	_pose(angel, ["Cheer", "Spellcast_Raise", "Idle"], 0.5, args.has("anims"))
	_pose(demon, ["Taunt", "Interact", "Idle"], 0.6, false)

	var cam := Camera3D.new()
	cam.fov = 56.0
	cam.near = 0.1
	cam.far = 500.0
	root.add_child(cam)
	cam.current = true
	cam.position = Vector3(0, 1.8, 12.0)
	cam.look_at(Vector3(0, 4.2, -6))

	# The title, drawn into the picture (a system serif at render time: no font ships with the game).
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Georgia", "Times New Roman"])
	font.font_weight = 700
	var layer := CanvasLayer.new()
	vp.add_child(layer)
	var title := Label.new()
	title.text = "HALOS & HORNS"
	title.add_theme_font_override("font", font)
	title.add_theme_font_size_override("font_size", 150)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.5))
	title.add_theme_color_override("font_outline_color", Color(0.16, 0.05, 0.03))
	title.add_theme_constant_override("outline_size", 22)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	title.add_theme_constant_override("shadow_offset_x", 6)
	title.add_theme_constant_override("shadow_offset_y", 8)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, 60)
	title.size = Vector2(W, 200)
	layer.add_child(title)
	var sub := Label.new()
	sub.text = "angels hunt  ·  demons hide"
	sub.add_theme_font_override("font", font)
	sub.add_theme_font_size_override("font_size", 46)
	sub.add_theme_color_override("font_color", Color(1.0, 0.95, 0.88))
	sub.add_theme_color_override("font_outline_color", Color(0.12, 0.04, 0.03))
	sub.add_theme_constant_override("outline_size", 12)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 238)
	sub.size = Vector2(W, 70)
	layer.add_child(sub)

	for f in int(args.get("wait", "60")):
		await process_frame
	var out := str(args.get("out", "res://assets/splash/splash.png"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out.get_base_dir()))
	vp.get_texture().get_image().save_png(out)
	print("splash written: ", out)
	quit()
