# The top of the chest, close, for any number of bodies: who shows collarbones, and how they look (Dec 23).
#   tools\render_hidden.ps1 -s res://tools/collar_view.gd '--' --who=TallMageLiora,Rowan --out=a
#   --who     Characters.TALL names (or tall_build.gd's mix:Head+Upper+Lower), comma separated; "angel" / "demon": every
#             listed head's own set of that team, "tops": the basic tops on both shared figures
#   --light   ward (the Wardrobe's preview light), day, side (a low sun from one side), and the game's own light
#             (graphics.gd): gday, gdusk, gnight (default ward,day)
#   --shots   front,three,left,top,run (default front,three)
#   --cols    pictures in a row (default: one body to a row) ; --size (default 420) ; --rows a sheet (default 6)
#   --warm    (headless) only build them into the cache   --from, --max  a part of the list   --cache  the cache's name
#   --hair    0: leave out the head's hair (nothing but the body)
# Writes tools/previews/collar_<out>_<n>.png and <out>_<who>_<light>_<shot>.png with --singles
extends SceneTree

const B = preload("res://tools/tall_build.gd")
const Characters = preload("res://scripts/characters.gd")
const Bodies = preload("res://scripts/bodies.gd")
const PieceCache = preload("res://scripts/piece_cache.gd")

# yaw, camera (at scale 1), look at, fov
const SHOTS := {
	"front": [0.0, Vector3(0, 1.5, -1.25), Vector3(0, 1.42, 0), 27.0],
	"three": [0.6, Vector3(0, 1.5, -1.25), Vector3(0, 1.42, 0), 27.0],
	"left": [-0.6, Vector3(0, 1.5, -1.25), Vector3(0, 1.42, 0), 27.0],
	"top": [0.35, Vector3(0, 1.95, -0.95), Vector3(0, 1.4, 0), 30.0],
	"near": [0.45, Vector3(0, 1.52, -0.8), Vector3(0, 1.43, 0), 27.0],
	"run": [0.6, Vector3(0, 1.5, -1.5), Vector3(0, 1.4, -0.1), 30.0],
	"full": [0.25, Vector3(0, 1.1, -4.4), Vector3(0, 0.95, 0), 30.0],
}

const Graphics = preload("res://scripts/graphics.gd")

var _env: Environment
var _we: WorldEnvironment
var _gfx: Node
var _root: Node3D
var _sun: DirectionalLight3D
var _ground: MeshInstance3D


func _initialize() -> void:
	_go.call_deferred()


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.substr(name.length() + 3)
		if a == "--" + name:
			return "1"
	return def


func _light(l: String) -> void:
	var e := _env
	if l.begins_with("g"):     # (the game's own: sun, fill, sky, haze)
		_we.environment = null
		_sun.visible = false
		_ground.visible = true
		if _gfx == null:
			_gfx = Graphics.new()
			_root.add_child(_gfx)
		for c in _gfx.get_children():
			if c is WorldEnvironment:
				c.environment = _gfx.env
		_gfx.sun.visible = true
		_gfx.fill.visible = true
		_gfx.set_time_of_day(l.substr(1))
		_gfx.sun.rotation.y = deg_to_rad(155)     # (onto her front: she looks along -z)
		_gfx.fill.rotation.y = deg_to_rad(-25)
		return
	if _gfx != null:
		for c in _gfx.get_children():
			if c is WorldEnvironment:
				c.environment = null
		_gfx.sun.visible = false
		_gfx.fill.visible = false
	_we.environment = e
	_sun.visible = true
	if l == "ward":     # (wardrobe.gd's Preview)
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0.13, 0.13, 0.17)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.8, 0.78, 0.85)
		e.ambient_light_energy = 0.8
		e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		e.glow_enabled = false
		e.ssao_enabled = false
		_sun.rotation_degrees = Vector3(-35, -30, 0)
		_sun.light_energy = 1.0
		_sun.shadow_enabled = false
		_ground.visible = false
	else:
		e.background_mode = Environment.BG_SKY
		e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		e.ambient_light_energy = 0.8
		e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		e.glow_enabled = true
		e.glow_intensity = 0.4
		e.ssao_enabled = true
		_sun.rotation_degrees = Vector3(-40, 160, 0) if l == "day" else Vector3(-24, 98, 0)
		_sun.light_energy = 1.1
		_sun.shadow_enabled = true
		_ground.visible = true


func _go() -> void:
	load("res://scripts/sara/sara_set.gd").force_owned = true
	PieceCache.dir = "user://body_cache_collar_%s/" % _arg("cache", "x")   # (never the game's own)
	PieceCache.use_shipped = false
	var whos := PackedStringArray()
	for w in _arg("who", "TallMageLiora").split(","):
		match w:
			"angel", "demon":
				for e in Characters.LISTED_HEADS[w]:
					if Characters.TALL.has(e[0]):
						whos.append(e[0])
			"tops":
				for role in ["angel", "demon"]:
					for t in Characters.BASICS[role]:
						if t[1] == "upper":
							for h in (["BasicBuzzAngel", "BasicPonyAngel"] if role == "angel" else ["BasicManDemon", "BasicPonyDemon"]):
								whos.append("mix:%s+%s+%s" % [h, t[0], "JeansAngel" if role == "angel" else "JeansDemon"])
			_:
				whos.append(w)
	var from := int(_arg("from", "0"))
	whos = whos.slice(from, from + int(_arg("max", "400")))
	if _arg("warm", "") != "":     # (headless: only builds the bodies into the cache, for the pictures after)
		for who in whos:
			var t1 := Time.get_ticks_msec()
			B.make(who, _arg("skin", "natural"), "").free()
			print("warm %s %d ms" % [who, Time.get_ticks_msec() - t1])
		OS.kill(OS.get_process_id())
		return
	var size := int(_arg("size", "420"))
	var vp := SubViewport.new()
	vp.size = Vector2i(size, size)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	_root = root
	var we := WorldEnvironment.new()
	_we = we
	_env = Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.36, 0.5, 0.72)
	sm.sky_horizon_color = Color(0.72, 0.76, 0.82)
	sm.ground_horizon_color = Color(0.6, 0.6, 0.6)
	sm.ground_bottom_color = Color(0.3, 0.3, 0.32)
	sky.sky_material = sm
	_env.sky = sky
	we.environment = _env
	root.add_child(we)
	_sun = DirectionalLight3D.new()
	root.add_child(_sun)
	_ground = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	_ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.42, 0.47, 0.4)
	_ground.material_override = gm
	root.add_child(_ground)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.near = 0.02
	cam.current = true
	# (a label over each picture)
	var lab := Label.new()
	lab.add_theme_font_size_override("font_size", maxi(12, size / 22))
	lab.add_theme_color_override("font_color", Color.WHITE)
	lab.add_theme_color_override("font_outline_color", Color.BLACK)
	lab.add_theme_constant_override("outline_size", 6)
	lab.position = Vector2(6, 2)
	vp.add_child(lab)
	var lights := _arg("light", "ward,day").split(",")
	var shots := _arg("shots", "front,three").split(",")
	var cols := int(_arg("cols", str(lights.size() * shots.size())))
	var per := cols * int(_arg("rows", "6"))
	var imgs: Array[Image] = []
	var page := 0
	for who in whos:
		var t0 := Time.get_ticks_msec()
		var role := B.role_of(who)
		var body := B.make(who, _arg("skin", "natural"), "")
		print("%s %s %d ms" % [who, role, Time.get_ticks_msec() - t0])
		root.add_child(body)
		var k: float = Bodies.scale_for(role)
		if _arg("hair", "1") == "0":
			for mi in body.find_children("*", "MeshInstance3D", true, false):
				if "hair" in str(mi.name).to_lower():
					mi.visible = false
		var ap: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
		body.set_process(false)
		for l in lights:
			_light(l)
			for s in shots:
				var d: Array = SHOTS[s]
				body.rotation.y = d[0]
				var an := "Running_A" if s == "run" else "Idle"
				ap.play(an, 0.0)
				ap.seek(ap.current_animation_length * (0.25 if s == "run" else 0.0), true)
				ap.pause()
				cam.position = (d[1] as Vector3) * k
				cam.fov = d[3]
				cam.look_at((d[2] as Vector3) * k)
				lab.text = "%s %s" % [who.trim_prefix("mix:"), l] if _arg("label", "1") == "1" else ""
				for f in 5:
					await process_frame
				var img := vp.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				if _arg("singles", "") != "":
					img.save_png("res://tools/previews/collar_%s_%s_%s_%s.png" % [_arg("out", "x"), who.replace(":", "_").replace("+", "_"), l, s])
				imgs.append(img)
				if imgs.size() == per:
					_sheet(imgs, cols, page)
					page += 1
					imgs.clear()
		body.queue_free()
		await process_frame
	if not imgs.is_empty():
		_sheet(imgs, cols, page)
	OS.kill(OS.get_process_id())


func _sheet(imgs: Array[Image], cols: int, page: int) -> void:
	var w := imgs[0].get_width()
	var h := imgs[0].get_height()
	var big := Image.create(w * mini(cols, imgs.size()), h * int(ceil(imgs.size() / float(cols))), false, Image.FORMAT_RGB8)
	for i in imgs.size():
		big.blit_rect(imgs[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	var p := "res://tools/previews/collar_%s_%d.png" % [_arg("out", "x"), page]
	big.save_png(p)
	print("saved ", p)
