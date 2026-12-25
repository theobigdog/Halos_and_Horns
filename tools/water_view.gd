# Pictures of the water pieces (water_sheet.gd, water_deep.gd) with the game's own sky and light, 1600 x 900. Run hidden:
#   tools\render_hidden.ps1 -s res://tools/water_view.gd '--' --out=C:/some/folder '--shots=still_before;still_after;depths;wading|low'
# After a "|": low, medium, night, dusk, fog, sunny. Writes <out>/<shot>[_low].png (JPG with --jpg). --measure prints what each costs.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const Water = preload("res://scripts/water_sheet.gd")
const Ripples = preload("res://scripts/water_ripples.gd")
const RemotePlayer = preload("res://scripts/remote_player.gd")
const Characters = preload("res://scripts/characters.gd")

var vp: SubViewport
var cam: Camera3D
var args := {}
var stage: Node3D
var movers := []     # [node, from, to, m/s, form or role, t]
var clock := 0.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	_go.call_deferred()


func block(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, kind: String) -> Dictionary:
	var looks: Array = load("res://scripts/ground_block.gd").KINDS.keys()
	return {"type": "ground", "look": looks.find(kind), "pos": [(x0 + x1) * 0.5, y0, (z0 + z1) * 0.5], "size": [x1 - x0, y1 - y0, z1 - z0]}


func _go() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(1920, 1080) if args.has("measure") else Vector2i(1600, 900)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	var main: Node = load("res://main.tscn").instantiate()
	vp.add_child(main)
	while main.graphics == null or main.world_root == null:
		await process_frame
	# a terrace with three pools let into it (their water at 2.5 m), and a lawn with a river's banks behind it
	var pieces := []
	for z: Array in [[-6.0, -2.5], [2.5, 7.0]]:
		pieces.append(block(-11.0, 11.0, 0.0, 2.6, z[0], z[1], "paving"))
	for x: Array in [[-11.0, -8.0], [-4.0, -2.0], [2.0, 4.0], [8.0, 11.0]]:
		pieces.append(block(x[0], x[1], 0.0, 2.6, -2.5, 2.5, "paving"))
	pieces.append(block(-8.0, -4.0, 0.0, 2.2 - 0.03, -2.5, 2.5, "paving"))
	pieces.append(block(-2.0, 2.0, 0.0, 1.5 - 0.03, -2.5, 2.5, "paving"))
	for z: Array in [[-24.0, -21.0], [-16.0, -13.0]]:
		pieces.append(block(-20.0, 20.0, 0.0, 1.1, z[0], z[1], "earth"))
	var m := MapData.clean({"name": "water", "size": 40, "pieces": pieces, "time": "day", "weather": str(args.get("weather", "clear")), "backdrop": str(args.get("backdrop", "none"))})
	await main.load_map(m)
	var graphics: Node = main.graphics
	var world: Node = main.world_root
	for n: Node in [graphics, world]:
		n.reparent(vp)
	main.free()
	vp.disable_3d = false
	cam = Camera3D.new()
	cam.far = 4000.0
	vp.add_child(cam)
	cam.current = true
	var out := str(args.get("out", "res://tools/previews"))
	DirAccess.make_dir_recursive_absolute(out)
	for s: String in str(args.get("shots", "still_before;still_after;river_before;river_after;depths;wading")).split(";"):
		var mods := s.split("|")
		if is_instance_valid(stage):
			stage.free()
		Ripples.clear()
		movers.clear()
		stage = Node3D.new()
		vp.add_child(stage)
		graphics.apply(0 if "low" in mods else 1 if "medium" in mods else 2)
		graphics.set_time_of_day("night" if "night" in mods else "dusk" if "dusk" in mods else "day")
		graphics.set_weather("fog" if "fog" in mods else "sunny_cloudy" if "sunny" in mods else "clear")
		if not has_method("shot_" + mods[0].get_slice("@", 0)):
			print("no shot called ", mods[0])
			continue
		call("shot_" + mods[0].get_slice("@", 0))
		cam.current = true
		for f in 50 if movers.is_empty() else 260:
			var before := Time.get_ticks_usec()
			await process_frame
			_walk(0.0167 if not args.has("measure") else (Time.get_ticks_usec() - before) / 1e6)
		if args.has("measure"):
			await _measure(mods[0])
			continue
		var file := "%s/%s%s" % [out, mods[0], "_" + "_".join(mods.slice(1)) if mods.size() > 1 else ""]
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var err := im.save_jpg(file + ".jpg", 0.93) if args.has("jpg") else im.save_png(file + ".png")
		print("saved " + file if err == OK else "FAILED " + file)
	OS.kill(OS.get_process_id())


func _measure(name: String) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var id := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(id, true)
	var gpu := []
	var cpu := []
	for f in 240:
		var t := Time.get_ticks_usec()
		await process_frame
		_walk((Time.get_ticks_usec() - t) / 1e6)
		_most_rings()
		if f >= 40:
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(id))
	gpu.sort()
	print("COST %-14s card %.3f ms (best %.3f), rings %d" % [name, gpu[gpu.size() / 2], gpu[0], Ripples.rings.size()])


# The dearest it gets: as many rings as there can be, all in the water the first one walks through.
func _most_rings() -> void:
	for w: Node3D in get_nodes_in_group("wade_water"):
		if movers.is_empty() or not stage.is_ancestor_of(w):
			continue
		var at := w.to_local(movers[0][0].global_position)
		if absf(at.x) > w.size.x * 0.5 or absf(at.z) > w.size.y * 0.5:
			continue
		Ripples.rings.clear()
		for i in Ripples.MOST:
			var p: Vector3 = (movers[0][1] as Vector3).lerp(movers[0][2], float(i) / Ripples.MOST)
			Ripples.rings.append([p.x, p.z, Ripples.LASTS * 0.95 * (1.0 - float(i) / Ripples.MOST), 1.0, 0.3, float(w.body_no)])
		return


# ---- things to put in it

func look(from: Vector3, to: Vector3, fov := 60.0) -> void:
	cam.position = from
	cam.look_at(to)
	cam.fov = fov


func water(at: Vector3, sz: Vector2, more := {}, turn := 0.0) -> Node3D:
	var p := {"type": "water", "size": [sz.x, 0.06, sz.y]}
	p.merge(more)
	var plan = null
	if p.has("round"):
		plan = load("res://scripts/ground_outline.gd").plan_of(p, Vector3(sz.x, 0.06, sz.y))
	var w: Node3D = Water.from_piece(p, plan)
	w.position = at
	w.rotation.y = turn
	stage.add_child(w)
	return w


func prop(type: String, at: Vector3, turn := 0.0) -> Node3D:
	var b := StaticBody3D.new()
	b.add_to_group("prop")
	b.set_meta("prop_type", type)
	b.add_child(PropLib.make_visual(type))
	b.position = at
	b.rotation.y = turn
	stage.add_child(b)
	return b


# Somebody walking from one spot to another, as another player's screen shows them, there when the picture is taken.
func walker(role: String, form: String, from: Vector3, to: Vector3, fast: float) -> void:
	var r := RemotePlayer.new()
	r.outfit = Characters.default_outfit(role)
	stage.add_child(r)
	movers.append([r, from, to, fast, role, form, 0.0])


func pushed(type: String, from: Vector3, to: Vector3, fast: float) -> void:
	movers.append([prop(type, from), from, to, fast, "", "", 0.0])


# (everybody arrives at 4.2 s, a moment before the picture)
func _walk(delta: float) -> void:
	clock += delta
	for m: Array in movers:
		m[6] += delta
		var all: float = (m[2] - m[1]).length() / maxf(m[3], 0.01)
		var f := clampf((m[6] - (4.2 - all)) / maxf(all, 0.01), 0.0, 1.0)
		var at: Vector3 = (m[1] as Vector3).lerp(m[2], f)
		var d: Vector3 = m[2] - m[1]
		if m[4] == "":
			m[0].position = at
		else:
			m[0].apply_state(at, atan2(-d.x, -d.z) if d.length() > 0.01 else 0.0, m[5], m[4], clock)


# ---- the pictures

func shot_still_before() -> void:
	water(Vector3(0, 2.63, 4.6), Vector2(16, 4.4))
	prop("barrel", Vector3(-1.5, 2.66, 4.2))
	look(Vector3(4.5, 4.3, 9.6), Vector3(0, 2.7, 3.2))


func shot_still_after() -> void:
	water(Vector3(0, 2.63, 4.6), Vector2(16, 4.4), {"flow": -1})
	prop("barrel", Vector3(-1.5, 2.66, 4.2))
	look(Vector3(4.5, 4.3, 9.6), Vector3(0, 2.7, 3.2))


func shot_river_before() -> void:
	water(Vector3(0, 0.9, -18.5), Vector2(40, 5), {"flow": 5})
	look(Vector3(-7, 3.2, -13.5), Vector3(1, 0.7, -19))


func shot_river_after() -> void:
	water(Vector3(0, 0.03, -18.5), Vector2(40, 5), {"flow": 5, "depth": 0.9, "wade": true})
	look(Vector3(-7, 3.2, -13.5), Vector3(1, 0.7, -19))


func pools(flow := 0) -> void:
	for e: Array in [[-6.0, 0.3], [0.0, 1.0], [6.0, 2.5]]:
		water(Vector3(e[0], 2.5 - e[1] + 0.03, 0.0), Vector2(4, 5), {"flow": flow, "depth": e[1], "wade": true})


func shot_depths() -> void:
	pools()
	for x in [-6.0, 0.0, 6.0]:
		var bed: float = {-6.0: 2.2, 0.0: 1.5, 6.0: 0.03}[x]
		prop("crate", Vector3(x + 0.9, bed, -1.0), 0.4)
		walker("angel", "", Vector3(x - 0.6, bed, 0.3), Vector3(x - 0.6, bed, 0.3), 1.0)
	look(Vector3(0, 7.6, 8.4), Vector3(0, 2.0, 0.1), 66.0)


func shot_depths_still() -> void:
	pools(-1)
	prop("crate", Vector3(-5.1, 2.2, -1.0), 0.4)
	prop("crate", Vector3(0.9, 1.5, -1.0), 0.4)
	prop("crate", Vector3(6.9, 0.03, -1.0), 0.4)
	look(Vector3(0, 7.6, 8.4), Vector3(0, 2.0, 0.1), 66.0)


func shot_deep() -> void:
	pools()
	prop("crate", Vector3(6.9, 0.03, -1.0), 0.4)
	prop("barrel", Vector3(5.2, 0.03, 0.6))
	look(Vector3(5.0, 4.4, 4.6), Vector3(6.2, 1.6, -0.4), 62.0)


func shot_wading() -> void:
	water(Vector3(0, 1.53, 0.0), Vector2(4, 5), {"flow": -1, "depth": 1.0, "wade": true})
	walker("angel", "", Vector3(0.9, 1.5, -2.0), Vector3(-0.4, 1.5, 0.7), 2.2)
	look(Vector3(2.4, 4.5, 4.4), Vector3(0, 2.3, 0.0), 62.0)


func shot_wading_wide() -> void:
	water(Vector3(0, 2.66, 4.6), Vector2(20, 4.6), {"flow": 0, "depth": 0.35, "wade": true})
	walker("angel", "", Vector3(-7.0, 2.66, 4.4), Vector3(-1.2, 2.66, 5.0), 4.5)
	walker("demon", "", Vector3(7.0, 2.66, 3.4), Vector3(3.4, 2.66, 5.4), 3.5)
	pushed("barrel", Vector3(3.0, 2.66, 3.2), Vector3(0.8, 2.66, 3.6), 1.6)
	walker("demon", "barrel", Vector3(-1.4, 2.66, 3.2), Vector3(-3.6, 2.66, 3.6), 1.6)
	look(Vector3(0.2, 5.4, 10.4), Vector3(0, 2.6, 4.2), 62.0)


func shot_wide_sheet() -> void:   # (the same with the old sheet, and dry: for --measure)
	shot_wading_wide()
	get_nodes_in_group("wade_water").map(func(w: Node) -> void: w.free())
	water(Vector3(0, 2.66, 4.6), Vector2(20, 4.6))


func shot_wide_dry() -> void:
	shot_wading_wide()
	get_nodes_in_group("wade_water").map(func(w: Node) -> void: w.free())


func shot_river_wading() -> void:
	water(Vector3(0, 0.03, -18.5), Vector2(40, 5), {"flow": 3, "depth": 0.6, "wade": true})
	walker("angel", "", Vector3(-3.0, 0.03, -19.5), Vector3(1.0, 0.03, -17.6), 4.0)
	look(Vector3(-4, 3.4, -13.5), Vector3(0.5, 0.6, -18.6))


func shot_block() -> void:   # (standing free on the lawn: its sides, one square, one round, two that touch)
	water(Vector3(-4.0, 0.03, 15.0), Vector2(5, 4), {"depth": 1.4})
	water(Vector3(2.5, 0.03, 15.0), Vector2(5, 5), {"flow": -1, "depth": 1.0, "wade": true, "round": 100})
	water(Vector3(7.5, 0.03, 13.0), Vector2(3, 4), {"depth": 0.8, "wade": true})
	water(Vector3(10.5, 0.03, 13.0), Vector2(3, 4), {"depth": 0.8, "wade": true})
	walker("angel", "", Vector3(3.6, 0.03, 15.4), Vector3(2.2, 0.03, 15.8), 1.6)
	prop("crate", Vector3(7.2, 0.03, 13.5), 0.3)
	look(Vector3(1.5, 3.4, 23.0), Vector3(2.0, 0.5, 14.0), 60.0)


func shot_shallow() -> void:   # (a beach's edge: the bed under it, 10 to 40 cm)
	for i in 4:
		water(Vector3(-6.0 + i * 4.0, 2.66, 4.6), Vector2(3.6, 4.2), {"depth": 0.1 + i * 0.1, "wade": true, "flow": 0 if i % 2 else -1})
	walker("demon", "", Vector3(4.6, 2.66, 3.2), Vector3(6.2, 2.66, 5.2), 2.5)
	look(Vector3(0.2, 6.4, 11.4), Vector3(0, 2.6, 4.2), 62.0)


func shot_under() -> void:   # (the eye under water)
	pools()
	prop("crate", Vector3(6.9, 0.03, -1.0), 0.4)
	walker("angel", "", Vector3(6.6, 0.03, -1.0), Vector3(5.6, 0.03, -0.6), 1.6)
	look(Vector3(6.6, 1.2, 2.2), Vector3(5.9, 1.4, -1.0), 75.0)
