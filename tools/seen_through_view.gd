# The power-ups of both teams as their own side sees them: in the open, behind a wall, behind a row of crates, and far off behind a house (powerups.gd, powerup_looks.gd through_walls).
#   tools\render_hidden.ps1 -s res://tools/seen_through_view.gd '--' --out=C:/x/pu
extends SceneTree

const PowerUps = preload("res://scripts/powerups.gd")
const PropLib = preload("res://scripts/prop_library.gd")

class Game extends Node3D:
	func fx_parent() -> Node:
		return self
	func puff_at(_a, _b, _c) -> void:
		pass


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := "res://tools/previews/seen_through"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.shadow_enabled = true
	vp.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.6, 0.8)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.85, 1.0)
	env.environment.ambient_light_energy = 0.6
	vp.add_child(env)
	var game := Game.new()
	vp.add_child(game)
	_box(vp, Vector3(0, -0.5, 0), Vector3(200, 1, 200), Color(0.35, 0.5, 0.3))
	_box(vp, Vector3(-1.5, 1.5, -10), Vector3(5, 3, 0.3), Color(0.7, 0.66, 0.6))
	_box(vp, Vector3(-9, 3, -52), Vector3(14, 6, 6), Color(0.6, 0.45, 0.4))
	for i in 3:
		var c: Node3D = PropLib.make_visual("crate")
		vp.add_child(c)
		c.position = Vector3(3.6 + i * 1.05, 0.5, -8)
	var cam := Camera3D.new()
	cam.fov = 75
	vp.add_child(cam)
	cam.position = Vector3(0, 1.7, 2)
	cam.current = true
	for team: String in ["angels", "demons"]:
		var pu := PowerUps.new()
		pu.main = game
		vp.add_child(pu)
		var kinds: Array = PowerUps.ANGEL_KINDS if team == "angels" else ["fast_hatred", "fire_burst", "heal", "vanish"]
		var at := [Vector3(1.6, 0.45, -6), Vector3(-1.5, 0.45, -14), Vector3(4.6, 0.45, -10.5), Vector3(-9, 0.45, -60)]
		for i in 4:
			pu.show_item(i, kinds[i], at[i])
		for i in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s_%s.png" % [out, team])
		print("saved %s_%s.png" % [out, team])
		for n in pu.items.values():
			n.queue_free()
		pu.queue_free()
		await process_frame
	quit()


func _box(to: Node, at: Vector3, size: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.mesh.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	mi.material_override = m
	mi.position = at
	to.add_child(mi)
