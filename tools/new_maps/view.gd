# Draws any map file with the game's own sky, weather and graphics settings, at 1600 x 900. Run hidden (one render at a time, never a window):
#   tools\render_hidden.ps1 -s res://tools/new_maps/view.gd '--' --map=res://tools/previews/cloud_nine.json --out=cloud_nine '--shots=above;top;door:0,1.7,30>0,3,0@72'
# A shot is above (from the south-east, all of it), top (straight down, a plan), or name:eye>target@field of view. Changes go after a "|":
# door:0,1.7,30>0,3,0@72|low|night|fog (or potato, medium). --cut=3.5 leaves out every piece that stands higher than that (to see into rooms).
# name~x,y,z,yaw,pitch@a (or @d) is the view of an angel (a demon) standing there, through the game's own camera behind them.
# ...|ssao_enabled=false: any setting of the Environment (it stays that way for the shots after it).
# Writes tools/previews/<out>_<shot>.png.
# --measure draws at 1920 x 1080 and prints, instead of a picture, what each shot costs: the graphics card's time a frame, draws, triangles.
# --walk=x,z,x,z;... leaves the footprints of somebody who walked that way (a snowy map).
# --parts with it: the first shot again and again, each time without one sort of thing, to see what that sort costs.
# --plain leaves out the words over the shrine.
# --clock=20: the round's clock stands at that second (where belts and wheels are, what Take a Number's board says).
# --low loads the map on Low from the start, as a player on Low has it. Compare maps with it on a card nothing else is using
# (on a busy one the "best" frame comes nearest to the truth). --potato the same on Potato, the lowest.
# --spots=<file from tests/test_own_faces.gd or test_map_faces.gd --spots=> draws each place where two faces share a plane, from seven eyes a tenth of a
# millimeter apart, and prints how much of the picture jumps from one to the next: under 0.05 % means nobody will ever see it flicker. Two faces that
# fight show 0.3 % to 60 %. <out>_spots.txt has the numbers, <out>_spots.png is a sheet: for each place the picture and, beside it, what jumped (look at
# it: fine tiles far off jump a little by themselves). --least=N leaves out places under N cm2.
extends SceneTree

const MapData = preload("res://scripts/map_data.gd")
var vp: SubViewport
var cam: Camera3D
var args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	if args.has("clock"):
		load("res://scripts/rides.gd").preview_time = float(args["clock"])
	_go.call_deferred()


func _go() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(1920, 1080) if args.has("measure") else Vector2i(1600, 900)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	var main: Node = load("res://main.tscn").instantiate()
	vp.add_child(main)
	# (the game is only started as far as its sky and its first map: its menus and title screen take a minute more)
	while main.graphics == null or main.world_root == null:
		await process_frame
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(args["map"])))
	if args.has("cut"):
		m["pieces"] = m["pieces"].filter(func(p): return float(p["pos"][1]) < float(args["cut"]))
	m = MapData.clean(m)
	if args.has("low") or args.has("potato"):
		main.graphics.potato = args.has("potato")
		main.graphics.apply(0)
	await main.load_map(m)
	var graphics: Node = main.graphics
	var world: Node = main.world_root
	var PL = load("res://scripts/prop_library.gd")
	for e: Array in main.PLACED_PROPS:   # (the game only puts a map's props out when a round starts)
		var v: Node3D = PL.make_visual(e[0])
		v.position = e[1]
		v.rotation = e[2]
		world.add_child(v)
	if m["weather"] in ["rain", "snow"]:   # (the game feels out where the roofs are first: roof_map.gd)
		await load("res://scripts/roof_map.gd").feel(main, m["size"], main.CEILING - 0.05, func(): return true, 60000)
	for n: Node in [graphics, world]:
		n.reparent(vp)
	main.free()
	vp.disable_3d = false
	graphics.set_scenery_rainbow(m["backdrop"] == "rainbow")
	graphics.set_scenery_hell(m["backdrop"] in ["hellscape", "lava_swamp"], graphics.SWAMP_LOOK if m["backdrop"] == "lava_swamp" else graphics.HELL_LOOK)
	graphics.set_scenery_ash(m["backdrop"] == "ash_day")
	for line: String in str(args.get("walk", "")).split(";", false):
		var at := line.split_floats(",")
		for t in world.get_children():
			if t.has_method("stamp"):
				for i in range(0, at.size() - 3, 2):
					var a := Vector3(at[i], 0, at[i + 1])
					var b := Vector3(at[i + 2], 0, at[i + 3])
					var side := (b - a).normalized().rotated(Vector3.UP, PI * 0.5) * 0.1
					for n in int(a.distance_to(b) / 0.28):
						t.stamp(a.move_toward(b, n * 0.28) + side * (1.0 if n % 2 else -1.0), 0.3)
	if args.has("plain"):
		for l: Label3D in world.find_children("*", "Label3D", true, false):
			l.visible = l.billboard == BaseMaterial3D.BILLBOARD_DISABLED
	cam = Camera3D.new()
	cam.far = 4000.0
	vp.add_child(cam)
	cam.current = true
	var half: float = m["size"]
	if args.has("spots"):
		await _spots(world, graphics)
		OS.kill(OS.get_process_id())
		return
	for s: String in str(args.get("shots", "above")).split(";"):
		var mods := s.split("|")
		var name := mods[0].get_slice(":", 0)
		if name == "above":
			_look(Vector3(half * 0.55, half * 1.15, half * 1.25), Vector3(0, -half * 0.06, half * 0.06), 58.0)
		elif name == "top":
			cam.position = Vector3(0, half * 2.6, 0)
			cam.rotation = Vector3(-PI * 0.5, 0, 0)
			cam.fov = rad_to_deg(2.0 * atan(half * 1.04 / (half * 2.6)))
		elif "~" in mods[0]:
			for f in 3:
				await physics_frame
			_behind(mods[0].get_slice("~", 1), world)
		else:
			var spec := mods[0].get_slice(":", 1)
			_look(_v(spec.get_slice(">", 0)), _v(spec.get_slice(">", 1).get_slice("@", 0)), float(spec.get_slice("@", 1)) if "@" in spec else 72.0)
		var time: String = "night" if "night" in mods else "dusk" if "dusk" in mods else "day" if "day" in mods else str(m["time"])
		var weather: String = "clear" if "clear" in mods else "fog" if "fog" in mods else str(m["weather"])
		graphics.potato = "potato" in mods
		graphics.set_time_of_day(time)
		graphics.set_weather(weather)
		graphics.apply(0 if "low" in mods or "potato" in mods or args.has("low") or args.has("potato") else 1 if "medium" in mods else 2)
		if "potato" in mods:   # (its sun may be weaker: map_moods.gd "bare_sun")
			graphics.set_time_of_day(time)
		for mod: String in mods.slice(1):
			if "=" in mod:
				graphics.env.set(mod.get_slice("=", 0), str_to_var(mod.get_slice("=", 1)))
		cam.current = true
		for f in 45:   # (fog, exposure and shadows settle)
			await process_frame
		if args.has("measure"):
			await _measure(name)
			if args.has("parts") and s == str(args["shots"]).split(";")[0]:
				await _parts(world, graphics)
			continue
		var path := _out(args) + "_%s.png" % name
		var err := vp.get_texture().get_image().save_png(path)
		print("saved %s" % path if err == OK else "FAILED to save %s" % path)
	OS.kill(OS.get_process_id())


func _measure(name: String) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var id := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(id, true)
	var gpu := []
	var cpu := []
	var began := Time.get_ticks_msec()
	for f in 120 if args.has("parts") else 220:
		if Time.get_ticks_msec() - began > 25000:
			break
		await process_frame
		if f >= 40 or Time.get_ticks_msec() - began > 9000:   # (a busy card: it draws two frames a second then)
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(id))
			cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(id))
	gpu.sort()
	cpu.sort()
	var kinds := [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]
	var draws := []
	var tris := []
	for k in kinds:
		draws.append(RenderingServer.viewport_get_render_info(id, k, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		tris.append(RenderingServer.viewport_get_render_info(id, k, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000)
	print("COST %-10s card %.2f ms (best %.2f), engine %.2f ms, draws %d + %d in shadows, thousand triangles %d + %d" % [name, gpu[gpu.size() / 2], gpu[0], cpu[cpu.size() / 2], draws[0], draws[1], tris[0], tris[1]])


func _parts(world: Node, graphics: Node) -> void:
	var sorts := {}
	for n: Node in world.get_children() + graphics.get_children():
		if not n is Node3D or not (n as Node3D).visible:
			continue
		var sort: String = str((n.get_meta("gmix", {}) as Dictionary).get("kind", ""))
		if sort == "":
			sort = (n.get_script() as Script).resource_path.get_file() if n.get_script() else str(n.name).rstrip("0123456789@_")
		if sort.begins_with("@"):
			sort = n.get_class()
		if not sorts.has(sort):
			sorts[sort] = []
		sorts[sort].append(n)
	for l: Node in world.find_children("*", "OmniLight3D", true, false):
		if not sorts.has("(lights in things)"):
			sorts["(lights in things)"] = []
		sorts["(lights in things)"].append(l)
	for sort: String in sorts:
		for n: Node3D in sorts[sort]:
			n.visible = false
		await _measure("no " + sort + " (%d)" % sorts[sort].size())
		for n: Node3D in sorts[sort]:
			n.visible = true
	var env: Environment = graphics.env
	for what: String in ["volumetric_fog_enabled", "ssao_enabled", "ssil_enabled", "sdfgi_enabled", "glow_enabled"]:
		if env.get(what):
			env.set(what, false)
			await _measure("no " + what)
			env.set(what, true)


# As the game's own camera behind somebody has it (player.gd _apply_camera, _update_boom, _roof_low: held off walls, and down under a low roof).
func _behind(spec: String, world: Node) -> void:
	const PL := preload("res://scripts/player.gd")
	var v := spec.get_slice("@", 0).split_floats(",")
	var tall := 1.12 if spec.ends_with("d") else 1.7
	var at := Vector3(v[0], v[1], v[2])
	var space := (world as Node3D).get_world_3d().direct_space_state
	var up := tall + PL.CAMERA_ABOVE_HEAD
	var roof := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * tall * 0.5, at + Vector3.UP * (up + PL.ROOF_GAP), 1))
	if not roof.is_empty():
		up = maxf(roof["position"].y - at.y - PL.ROOF_GAP, tall * 0.5)
	cam.rotation = Vector3(deg_to_rad(v[4]), deg_to_rad(v[3]), 0)
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = PL.BOOM_BALL
	q.shape = ball
	q.transform.origin = at + Vector3.UP * up
	q.motion = cam.basis.z * PL.THIRD_PERSON_DISTANCE
	q.collision_mask = 1
	var r := space.cast_motion(q)
	cam.position = q.transform.origin + q.motion * r[0]
	cam.fov = 75.0
	var who := MeshInstance3D.new()   # (somebody to see over)
	var body := CapsuleMesh.new()
	body.height = tall
	body.radius = 0.23 if tall < 1.5 else 0.33
	who.mesh = body
	who.position = at + Vector3.UP * tall * 0.5
	world.add_child(who)
	print("behind somebody at %.1v: %.2f m back, %.2f m up" % [at, PL.THIRD_PERSON_DISTANCE * r[0], up])


func _look(eye: Vector3, at: Vector3, fov: float) -> void:
	cam.position = eye
	cam.look_at(at)
	cam.fov = fov


func _v(s: String) -> Vector3:
	var p := s.split_floats(",")
	return Vector3(p[0], p[1], p[2])


func _out(args: Dictionary) -> String:      # (--out=C:/... writes there, anything else into tools/previews)
	var out := str(args.get("out", "map"))
	return out if ":" in out else "res://tools/previews/" + out


# Does it flicker? Everything stands still (no time passes), and the eye moves by less than anything could be seen to: what still changes is two faces fighting.
func _spots(world: Node, graphics: Node) -> void:
	const SIDE := 220
	graphics.apply(1)
	var env: Environment = graphics.env
	for what: String in ["volumetric_fog_enabled", "fog_enabled", "ssil_enabled", "sdfgi_enabled", "glow_enabled"]:
		env.set(what, false)
	env.ssao_enabled = true       # (without it a Radeon draws black holes, which look like fights: graphics.gd needs_normals)
	env.ssao_intensity = 0.0
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	vp.size = Vector2i(SIDE, SIDE)
	cam.fov = 14.0        # (as fine as the game itself shows it on a big screen)
	for f in 30:
		await process_frame
	Engine.time_scale = 0.0
	paused = true         # (lamps that flicker by the wall clock hold still too)
	var name := str(args["map"]).get_file().get_basename()
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string(str(args["spots"])))
	all = all.filter(func(p: Dictionary) -> bool: return p["map"] == name and p["seen"] and float(p["cm2"]) >= float(args.get("least", "0")))
	var tiles := []
	var words := ""
	var space := (world as Node3D).get_world_3d().direct_space_state
	for i in all.size():
		var p: Dictionary = all[i]
		var at := Vector3(p["at"][0], p["at"][1], p["at"][2])
		var n := Vector3(p["n"][0], p["n"][1], p["n"][2])
		# the freest way to look at it from, not too flat
		var side := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var best := n
		var far := 0.0
		for tilt: float in [25.0, 45.0, 62.0]:
			for k in 12:
				var d := n.rotated(side, deg_to_rad(tilt)).rotated(n, TAU * k / 12.0)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + n * 0.02, at + n * 0.02 + d * 3.0))
				var clear: float = 3.0 if hit.is_empty() else (at.distance_to(hit["position"]) - 0.12)
				if clear > far + 0.3:
					far = clear
					best = d
		far = maxf(far, 0.25)
		var pics: Array[PackedByteArray] = []
		var first: Image
		var rest: Array[PackedByteArray] = []      # (four more from one place: what jumps there too is a lamp, not a fight)
		for j in 11:
			var a := TAU * j / 7.0
			cam.position = at + best * far
			cam.look_at(at, Vector3.UP if absf(best.y) < 0.95 else Vector3.RIGHT)
			if j < 7:
				cam.position += (cam.basis.x * cos(a) + cam.basis.y * sin(a) + cam.basis.z * sin(a * 2.0)) * 0.0001
			for f in 6 if j == 0 else 2:
				await process_frame
			await RenderingServer.frame_post_draw
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			if first == null:
				first = img
			(pics if j < 7 else rest).append(img.get_data())
		var on := PackedByteArray()
		on.resize(SIDE * SIDE)
		var diff := PackedByteArray()
		diff.resize(SIDE * SIDE * 3)
		for q in range(0, SIDE * SIDE * 3, 3):
			var most := 0
			for c in 3:
				var lo := 255
				var hi := 0
				for pic: PackedByteArray in pics:
					var x := pic[q + c]
					lo = mini(lo, x)
					hi = maxi(hi, x)
				most = maxi(most, hi - lo)
				if hi - lo > 9:
					for pic: PackedByteArray in rest:
						if absi(pic[q + c] - rest[0][q + c]) > 4:
							most = -999
			if most > 9:
				on[q / 3] = most
				diff[q] = 255
				diff[q + 1] = mini(most * 4, 255)
			else:
				diff[q + 1] = pics[0][q + 1] / 3
		# (a dot or a line by itself is only a fine edge that moved a hair: what counts has others on three sides)
		var jumped := 0
		var by := 0.0
		for y in range(1, SIDE - 1):
			for x in range(1, SIDE - 1):
				var q := y * SIDE + x
				if on[q] > 0 and int(on[q - 1] > 0) + int(on[q + 1] > 0) + int(on[q - SIDE] > 0) + int(on[q + SIDE] > 0) > 2:
					jumped += 1
					by += on[q]
		var share := 100.0 * jumped / (SIDE * SIDE)
		words += ("%s %5.1f %% jumps by %3.0f | %s %.0f cm2 %.2f mm, %s (%s) | (%s) #%d  %.2v>%.2v" % ["FIGHTS" if share > 0.3 else "a bit " if share > 0.05 else "still ", share, by / maxi(jumped, 1), name,
				p["cm2"], p["mm"], p["a"], p["ma"], p["mb"], i, at + best * far, at]) + "\n"
		tiles.append([first, Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_RGB8, diff)])
	var cols := 5
	if not tiles.is_empty():
		var sheet := Image.create(cols * (SIDE * 2 + 6), (tiles.size() + cols - 1) / cols * (SIDE + 6), false, Image.FORMAT_RGB8)
		for i in tiles.size():
			for k in 2:
				sheet.blit_rect(tiles[i][k], Rect2i(0, 0, SIDE, SIDE), Vector2i(i % cols * (SIDE * 2 + 6) + k * SIDE, i / cols * (SIDE + 6)))
		var path := _out(args)
		sheet.save_png(path + "_spots.png")
		FileAccess.open(path + "_spots.txt", FileAccess.WRITE).store_string(words)      # (render_hidden.ps1 shows forty lines at most)
	print("%d places looked at" % all.size())
