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
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment.glow_enabled = true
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
