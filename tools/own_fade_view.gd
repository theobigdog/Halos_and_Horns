# What a demon sees from inside a gap so tight that the camera has no room (own_fade.gd): each prop in each gap, through the
# player's own camera, as it was (the upper row) and as it is. Then what somebody else sees meanwhile: another player as the
# same prop beside the real thing, dot for dot the same with our own faint or not. And what the first faint picture costs.
#   tools\render_hidden.ps1 -s res://tools/own_fade_view.gd '--' --out=C:/x/fade ['--props=crate,barrel'] [--low]
extends SceneTree

const Player = preload("res://scripts/player.gd")
const Remote = preload("res://scripts/remote_player.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const SIZE := Vector2i(640, 360)
# name -> [how wide the gap is on either side of the prop, how close the wall behind it is, how high the roof over it (0: none), looking]
const GAPS := {"slot, looking down": [0.06, 0.05, 0.0, -0.9], "under a low roof": [0.5, 0.1, 0.12, -0.3], "closet": [0.05, 0.05, 0.3, -0.7]}

var _args := {}
var _vp: SubViewport
var _walls := []


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if _args.has("low"):
		load("res://scripts/graphics.gd").quality = 0
	_vp = SubViewport.new()
	_vp.size = SIZE
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.shadow_enabled = true
	_vp.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.5, 0.62, 0.78)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.85, 1.0)
	env.environment.ambient_light_energy = 0.6
	_vp.add_child(env)
	_wall(Vector3(0, -0.5, 0), Vector3(60, 1, 60), Color(0.42, 0.5, 0.33), true)
	for i in 8:   # (something ahead to see)
		_wall(Vector3(-4.0 + i * 1.2, 0.5 + 0.2 * (i % 3), -5.0 - (i % 2)), Vector3(0.7, 1.0 + 0.4 * (i % 3), 0.7), Color.from_hsv(i / 8.0, 0.5, 0.8), true)
	var props := str(_args.get("props", "crate,barrel,restaurant/fridge_A_decorated,furniture/bed_double_A,lamp,med_stall")).split(",")
	var p = Player.new()
	p.role = "demon"
	_vp.add_child(p)
	await _frames(10)
	for gap: String in GAPS:
		var rows := [[], []]
		var said := []
		for prop in props:
			_gap(prop, GAPS[gap])
			p.global_position = Vector3(0, 0.02, 0)
			p.velocity = Vector3.ZERO
			p.force_possess(prop)
			p.pivot.rotation.x = GAPS[gap][3]
			var worst := 0.0
			var before: float = Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)
			for f in 90:
				var was := Time.get_ticks_usec()
				await process_frame
				if f > 2:
					worst = maxf(worst, (Time.get_ticks_usec() - was) / 1000.0)
			said.append("%s %.2f of the view, faint %.2f (longest frame %.0f ms, %d pipelines made while drawing)" % [prop, p.OwnFade.share(p.shape_node, p.camera), p.own_fade.now, worst,
					int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) - before)])
			rows[1].append(await _shot())
			p.OwnFade._tell(p._prop_visual(), 0.0)
			p.set_physics_process(false)
			rows[0].append(await _shot())
			p.set_physics_process(true)
		print(gap, "\n    ", "\n    ".join(said))
		_save(rows, gap.replace(" ", "_").replace(",", ""))
	await _others(p, props)
	OS.kill(OS.get_process_id())


func _frames(n: int) -> void:
	for f in n:
		await physics_frame


func _wall(at: Vector3, size: Vector3, color: Color, stays := false) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = size
	b.add_child(cs)
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.mesh.size = size
	m.mesh.material = PropLib.mat(color)
	b.add_child(m)
	b.position = at
	_vp.add_child(b)
	if not stays:
		_walls.append(b)


func _gap(prop: String, how: Array) -> void:
	for w in _walls:
		w.free()
	_walls.clear()
	var s := PropLib.make_shape(prop)
	var half := Vector2((s as BoxShape3D).size.x, (s as BoxShape3D).size.z) * 0.5 if s is BoxShape3D else Vector2.ONE * (s as CylinderShape3D).radius
	var high := maxf(PropLib.height(prop) + 1.2, 2.4)
	for side: float in [-1.0, 1.0]:
		_wall(Vector3(side * (half.x + how[0] + 0.1), high * 0.5, -0.5), Vector3(0.2, high, 3.0), Color(0.72, 0.6, 0.5))
	_wall(Vector3(0, high * 0.5, half.y + how[1] + 0.1), Vector3(half.x * 2 + 1.4, high, 0.2), Color(0.6, 0.5, 0.45))
	if how[2] > 0.0:
		_wall(Vector3(0, PropLib.height(prop) + how[2] + 0.1, 0.0), Vector3(half.x * 2 + 1.4, 0.2, 4.0), Color(0.5, 0.42, 0.38))


func _shot() -> Image:
	for f in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var i := _vp.get_texture().get_image()
	i.convert(Image.FORMAT_RGBA8)
	return i


func _save(rows: Array, name: String) -> void:
	var out := Image.create(SIZE.x * rows[0].size(), SIZE.y * rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].size():
			out.blit_rect(rows[y][x], Rect2i(Vector2i.ZERO, SIZE), Vector2i(x, y) * SIZE)
	print("  ", error_string(out.save_png("%s_%s.png" % [_args.get("out", "user://fade"), name])))


# Another player's eyes: the real prop, and somebody else disguised as one. Our own, faint, is out of the picture; then its
# shadow alone is in it (it may not change either).
func _others(p: Node3D, props: PackedStringArray) -> void:
	for w in _walls:
		w.free()
	_walls.clear()
	var eye := Camera3D.new()
	_vp.add_child(eye)
	eye.current = true
	eye.position = Vector3(20, 2.2, 5.0)
	eye.look_at(Vector3(20, 0.5, 0))
	var rows := [[], []]
	var worst := 0.0
	for prop in props:
		var real: Node3D = PropLib.make_visual(prop)
		_vp.add_child(real)
		real.position = Vector3(18.8, 0, 0)
		var r = Remote.new()
		_vp.add_child(r)
		r.apply_state(Vector3(21.2, 0, 0), 0.0, prop, "demon")
		p.set_physics_process(false)
		p.global_position = Vector3(0, 0, 0)
		p.force_possess(prop)
		await _frames(40)
		r.set_process(false)
		r.set_physics_process(false)
		p.OwnFade._tell(p._prop_visual(), 0.0)
		rows[0].append(await _shot())
		p.OwnFade._tell(p._prop_visual(), 1.0 - p.OwnFade.LEFT)
		rows[1].append(await _shot())
		worst = maxf(worst, _differ(rows[0][-1], rows[1][-1]))
		real.free()
		r.free()
	print("somebody else's screen, our own faint or not: the most any dot differs %.4f" % worst)
	_save(rows, "others")
	# the shadow of our own: seen from high up, beside it
	var dark := []
	for clear: float in [0.0, 1.0 - p.OwnFade.LEFT]:
		p.OwnFade._tell(p._prop_visual(), clear)
		eye.position = Vector3(0, 7, 0.1)
		eye.look_at(Vector3.ZERO)
		dark.append(await _shot())
	_save([dark], "shadow")


func _differ(a: Image, b: Image) -> float:
	var x := a.get_data()
	var y := b.get_data()
	var most := 0
	for i in x.size():
		most = maxi(most, absi(x[i] - y[i]))
	return most / 255.0
