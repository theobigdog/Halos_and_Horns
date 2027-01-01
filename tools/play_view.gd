# Pictures of things that only show in play, on a lawn in daylight: --shot=pools (lava beside holy water), descend (an angel coming down out of the sky).
#   tools\render_hidden.ps1 -s res://tools/play_view.gd '--' --shot=pools --out=res://tools/previews/pools
extends SceneTree

const GB = preload("res://scripts/ground_block.gd")

var vp: SubViewport
var cam: Camera3D
var out := "res://tools/previews/play_view"


class Game extends Node3D:
	func fx_parent() -> Node:
		return self


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var shot := "pools"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--shot="):
			shot = a.trim_prefix("--shot=")
	vp = SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.7, 0)
	sun.shadow_enabled = true
	vp.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = Sky.new()
	env.environment.sky.sky_material = ProceduralSkyMaterial.new()
	# (as graphics.gd has it)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.tonemap_exposure = 1.05
	env.environment.tonemap_white = 6.0
	env.environment.glow_enabled = true
	env.environment.glow_intensity = 0.55
	env.environment.glow_bloom = 0.04
	env.environment.glow_hdr_threshold = 0.95
	env.environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	vp.add_child(env)
	cam = Camera3D.new()
	cam.fov = 60
	vp.add_child(cam)
	cam.current = true
	_ground("grass", Vector3(0, -0.1, 0), Vector3(60, 0.1, 60))
	for s in shot.split(","):
		await call("_" + s)
	quit()


func _ground(kind: String, at: Vector3, size: Vector3) -> Node3D:
	var g: Node3D = GB.make(kind, size)
	vp.add_child(g)
	g.position = at
	return g


func _snap(name: String, wait := 8) -> void:
	for i in wait:
		await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s_%s.png" % [out, name])
	print("saved ", name)


func _pools() -> void:
	var a := _ground("lava_pool", Vector3(-3.4, 0, -4), Vector3(6, 0.08, 7))
	var b := _ground("holy_pool", Vector3(3.4, 0, -4), Vector3(6, 0.08, 7))
	cam.look_at_from_position(Vector3(0, 2.4, 5), Vector3(0, 0, -3))
	await _snap("pools", 20)
	cam.look_at_from_position(Vector3(3.4, 1.5, 0.6), Vector3(3.4, 0, -3))
	await _snap("holy_near", 20)
	a.free()
	b.free()


func _body(role: String, skin: String, at: Vector3, yaw: float) -> Node3D:
	var b: Node3D = load("res://scripts/bodies.gd").make(role, {"skin": skin} if skin != "" else {})
	vp.add_child(b)
	b.position = at
	b.rotation.y = yaw
	for i in 600:
		if str(b.get("pending")) == "":
			break
		await process_frame
	return b


# The chains over a patch of floor, a demon held in them.
func _chains() -> void:
	var demon := await _body("demon", "TallFiend", Vector3(0.4, 0, -3.2), 0.6)
	var c: Node3D = load("res://scripts/righteous_chains.gd").new()
	c.position = Vector3(0, 0, -3)
	vp.add_child(c)
	cam.look_at_from_position(Vector3(0, 2.3, 3.6), Vector3(0, 0.4, -3))
	await create_timer(1.2).timeout
	await _snap("chains", 2)
	cam.look_at_from_position(Vector3(1.6, 1.1, -0.2), Vector3(0.2, 0.4, -3))
	await _snap("chains_near", 4)
	await create_timer(3.0).timeout
	c.queue_free()
	demon.free()


# On all fours, past us: gathered and stretched.
func _hound() -> void:
	for skin: String in ["TallFiend", "TallKnight"]:
		var d := await _body("demon", skin, Vector3(-4, 0, -2), -PI / 2)
		d.hound = true
		cam.look_at_from_position(Vector3(0, 1.0, 1.2), Vector3(0, 0.45, -2))
		for i in 40:
			d.position.x += 0.02
			await process_frame
		var shots := 0
		var t := Time.get_ticks_msec()
		while shots < 4:
			d.position.x = -1.2 + 2.4 * shots / 3.0
			for i in 6:
				var now := Time.get_ticks_msec()
				d.position.x += 9.0 * (now - t) / 1000.0 * 0.15
				t = now
				await process_frame
			await _snap("hound_%s_%d" % [skin, shots], 0)
			shots += 1
		d.free()


# An angel coming down out of the sky, its light round it.
func _descend() -> void:
	var g := Game.new()
	vp.add_child(g)
	var a := await _body("angel", "", Vector3(0, 6, -5), 0.0)
	load("res://scripts/arrivals.gd").descend(g, Vector3(0, 0, -5), 20.0, 1.6, func(): pass)
	cam.look_at_from_position(Vector3(0, 1.7, 5.5), Vector3(0, 4.6, -5))
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 1350:
		a.position.y = maxf(20.0 * (1.0 - pow((Time.get_ticks_msec() - t) / 1600.0, 2.0)), 0.0)
		await process_frame
	await _snap("descend", 1)
	g.free()
	a.free()


# A demon's way in: one climbing up out of the ground.
func _climb() -> void:
	var g := Game.new()
	vp.add_child(g)
	var d := await _body("demon", "", Vector3(0, 0, -3), 0.3)
	cam.look_at_from_position(Vector3(0.6, 1.1, -0.2), Vector3(0, 0.5, -3))
	load("res://scripts/arrivals.gd").climb(d, g, d.position)
	for k in 3:
		await create_timer(0.24).timeout
		await _snap("climb_%d" % k, 1)
	g.free()
	d.free()


# The skills' pictures in the HUD, side by side.
func _icons() -> void:
	var v := SubViewport.new()
	v.size = Vector2i(1200, 260)
	v.transparent_bg = false
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var x := 20
	for id: String in ["hover", "chains", "dash", "hound", "guise", "fear"]:
		var i: Control = load("res://scripts/hud_skill_icon.gd").new()
		v.add_child(i)
		i.position = Vector2(x, 20)
		i.size = Vector2(180, 180)
		i.set_skill(id, "angel" if id in ["hover", "chains", "dash"] else "demon")
		x += 195
	for k in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_png(out + "_icons.png")
	print("saved icons")
