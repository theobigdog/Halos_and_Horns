# Pictures of loose props being knocked about, in the real game, hidden: the same shoves at the same physics steps every time, so a run on
# another branch shows what a change to knock.gd does.
#   $env:APPDATA = <an empty folder>
#   tools\render_hidden.ps1 --fixed-fps 60 --resolution 1280x720 -s res://tools/knock_view.gd '--' --out=C:/some/folder '--job=MAP;STEP;STEP' ...
# (--out left out: tools/previews.) MAP: a file's name in maps/, or "yard": nothing but a floor, and "yard:20": one that slopes by 20 degrees
# down toward +x from x = 0 on. STEPs, each with the physics step it happens in:
#   =TYPE@x,y,z,yaw,pitch,roll       a prop is put down (before anything else)
#   +30@x,y,z>vx,vy,vz               the prop nearest to there gets that shove
#   NAME+120@eye>target@fov          a picture, tools/previews/NAME_120.jpg
extends SceneTree

class Main extends "res://scripts/main.gd":
	func _refresh_mouse() -> void:
		player.input_enabled = false

const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const AWAY := Vector3(0, 60, 0)   # where whoever plays waits

var main: Node
var out := "res://tools/previews"


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	main.set_script(Main)
	root.add_child(main)
	_go.call_deferred()


func _go() -> void:
	if not main.booted:
		await main.boot_done
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--job="):
			await _job(a.trim_prefix("--job=").split(";", false))
	OS.kill(OS.get_process_id())


static func v3(s: String) -> Vector3:
	var f := s.split_floats(",")
	return Vector3(f[0], f[1], f[2])


func _map(name: String) -> Dictionary:
	if not name.begins_with("yard"):
		return MapData.load_file("res://maps/%s.json" % name)
	var pieces := [{"type": "angel_spawn", "pos": [-16, 0, 16]}, {"type": "demon_spawn", "pos": [-16, 0, -16]}]
	if ":" in name:
		var a := deg_to_rad(float(name.get_slice(":", 1)))
		# (its upper edge at x = 0, 12 m long, its top one plane)
		var mid := Vector3(cos(a), -sin(a), 0) * 6.0 - Vector3(sin(a), cos(a), 0) * 0.2
		pieces.append({"type": "block", "pos": [mid.x, mid.y + 12.0 * sin(a), 0], "size": [12.0, 0.4, 14.0], "rot": [0.0, 0.0, -rad_to_deg(a)]})
		pieces.append({"type": "block", "pos": [-3.0, 6.0 * sin(a), 0], "size": [6.0, 12.0 * sin(a), 14.0]})
	return MapData.clean({"name": "Yard", "size": 30, "random_props": 0, "time": "day", "weather": "clear", "pieces": pieces})


func _job(steps: PackedStringArray) -> void:
	main.load_map(_map(steps[0]))
	main.role = "angel"
	main.start_practice()
	for i in 5:
		await physics_frame
	main._start_hunting()
	for b in main.demon_targets():
		b.queue_free()
	for c in main.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	main.time_left = 600.0
	var cam := Camera3D.new()
	cam.far = 1000.0
	main.world_root.add_child(cam)
	var todo := []
	for s: String in steps.slice(1):
		if s.begins_with("="):
			var f := s.get_slice("@", 1).split_floats(",")
			f.resize(6)
			main._spawn_prop(s.substr(1).get_slice("@", 0), Vector3(f[0], f[1], f[2]), Vector3(deg_to_rad(f[4]), deg_to_rad(f[3]), deg_to_rad(f[5])))
		else:
			var name := s.get_slice("+", 0)
			var rest := s.substr(name.length() + 1)
			todo.append([int(rest.get_slice("@", 0)), name, rest.substr(rest.find("@") + 1)])
	todo.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	var step := 0
	while not todo.is_empty():
		main.player.global_position = AWAY
		main.player.velocity = Vector3.ZERO
		while not todo.is_empty() and todo[0][0] <= step:
			var e: Array = todo.pop_front()
			var from := v3(str(e[2]).get_slice(">", 0))
			if e[1] == "":
				_shove(from, v3(str(e[2]).get_slice(">", 1)))
			else:
				var aim := str(e[2]).get_slice(">", 1)
				cam.look_at_from_position(from, v3(aim.get_slice("@", 0)), Vector3.UP)
				cam.fov = float(aim.get_slice("@", 1)) if "@" in aim else 60.0
				cam.current = true
				await _shot("%s_%d" % [e[1], e[0]])
		await physics_frame
		step += 1


func _shove(at: Vector3, push: Vector3) -> void:
	var best := -1
	for i in main.props.size():
		var p = main.props[i]
		if is_instance_valid(p) and p.is_in_group("prop") and (best < 0 or p.global_position.distance_to(at) < main.props[best].global_position.distance_to(at)):
			best = i
	print("shoved %s at %.2v by %.1v" % [main.props[best].get_meta("prop_type"), main.props[best].global_position, push])
	main.knock_prop(best, push)


func _shot(name: String) -> void:
	# (the world stands still while the picture settles)
	var was := main.process_mode
	main.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, name], 0.9)
	print("saved %s" % name)
	main.process_mode = was
