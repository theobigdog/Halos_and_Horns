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
# --move=eye>target@field of view>>eye>target@field of view --of=bone_spine,light_string (or a mesh: res://....res): the eye glides from the one place to the other in --steps=120, and
# at every step the pieces named are drawn as they are, whole (their plainer versions from far off left out) and not at all, everything else standing still.
# It counts the steps where a plainer version comes or goes and how much of the piece changes with it (jumps), and the white blobs that
# are there only because the pieces are (puffs: broken pixels that glow; for thin pieces, a pale solid one counts itself). <out>_move.txt has the numbers, <out>_move.png the worst steps;
# --keep=12,80 also saves those steps whole. --low, --potato and --medium as above; High without them.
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
	if args.has("spots") or args.has("move"):
		if args.has("spots"):
			await _spots(world, graphics)
		else:
			await _move(world, graphics)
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


# Does anything jump or flash while somebody walks or looks round? (--move, see the top)
func _move(world: Node, graphics: Node) -> void:
	const W := 1600
	const H := 896
	const FAR_OFF := 10      # (of 255: a pixel that changed by more than this can be seen to)
	const BLOB := 8          # (pixels a side: puffs are looked for in squares this big, so the bulbs themselves don't count)
	graphics.apply(0 if args.has("low") or args.has("potato") else 1 if args.has("medium") else 2)
	vp.size = Vector2i(W, H)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var ends := []
	for e: String in str(args["move"]).split(">>"):
		_look(_v(e.get_slice(">", 0)), _v(e.get_slice(">", 1).get_slice("@", 0)), float(e.get_slice("@", 1)) if "@" in e else 75.0)
		ends.append([cam.transform, cam.fov])
	var those: Array[MeshInstance3D] = []
	for kind: String in str(args["of"]).split(","):
		var like := _meshes(kind)
		for mi: MeshInstance3D in world.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh in like:
				those.append(mi)
	print("%d meshes of %s" % [those.size(), args["of"]])
	cam.transform = ends[0][0]
	cam.fov = ends[0][1]
	for f in 60:      # (fog, exposure and shadows settle)
		await process_frame
	paused = true     # (lamps that flicker by the wall clock hold still)
	var steps := int(args.get("steps", "120"))
	var keep := str(args.get("keep", "")).split_floats(",", false)
	var id := vp.get_viewport_rid()
	var was := -1
	var words := ""
	var sheets := []
	var jumps := []
	var puffs := 0
	var flashed := 0
	var off := []
	for i in steps + 1:
		var t := float(i) / steps
		Engine.time_scale = 1.0
		cam.transform = (ends[0][0] as Transform3D).interpolate_with(ends[1][0], t)
		cam.fov = lerpf(ends[0][1], ends[1][1], t)
		await process_frame
		Engine.time_scale = 0.0
		var is_now: Image = await _snap(those, 1.0, true)
		var less := RenderingServer.viewport_get_render_info(id, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		var whole: Image = await _snap(those, 128.0, true)
		less = RenderingServer.viewport_get_render_info(id, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) - less
		var none: Image = await _snap(those, 1.0, false)
		if keep.has(float(i)):
			is_now.save_png(_out(args) + "_step%03d.png" % i)
		# how much of the piece looks other than the whole one, and by how much it jumped since the last step
		var part := _covers(those)
		var differs := _changed(is_now, whole, none, part, FAR_OFF) if less != 0 else 0.0
		off.append(differs)
		var jump := 0.0
		if was >= 0 and absi(less - was) > 60:
			var before: Image = await _snap(those, 1.12 if less > was else 1.0 / 1.12, true)
			jump = _changed(is_now, before, none, part, FAR_OFF)
			jumps.append(jump)
			sheets.append([1000.0 + jump, i, is_now, before])      # (jumps first, then puffs)
		was = less
		# white blobs
		var sa: Image = is_now.duplicate()
		var so: Image = none.duplicate()
		for k in 3:
			sa.shrink_x2()
			so.shrink_x2()
		var blobs := _blobs(sa, so)
		if not blobs.is_empty():
			puffs += blobs.size()
			flashed += 1
			var most := 0
			for b: Array in blobs:
				most = maxi(most, b[0])
			sheets.append([most, i, is_now, none])
		words += "step %3d  %5.2f m  %6d triangles left out  %5.1f %% of it not as the whole one  jump %5.1f %%  puffs %s\n" % [i, cam.position.distance_to(those[0].global_position) if those else 0.0, less, differs, jump, blobs]
	var bad := jumps.filter(func(x: float) -> bool: return x > 3.0)
	var sum := "%s, %s: %d steps. Plainer versions came or went %d times, %d of them seen (over 3 %% of the piece changed; worst %.1f %%). At most %.1f %% of it was not as the whole one. White puffs: %d, in %d steps." % [
			args["map"], args["of"], steps + 1, jumps.size(), bad.size(), jumps.max() if jumps else 0.0, off.max(), puffs, flashed]
	print(sum)
	FileAccess.open(_out(args) + "_move.txt", FileAccess.WRITE).store_string(sum + "\n" + words)
	sheets.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	sheets = sheets.slice(0, 6)
	if not sheets.is_empty():
		var pic := Image.create(W * 2 + 8, sheets.size() * (H + 8), false, Image.FORMAT_RGB8)
		for i in sheets.size():
			for k in 2:
				pic.blit_rect(sheets[i][2 + k], Rect2i(0, 0, W, H), Vector2i(k * (W + 8), i * (H + 8)))
		pic.resize(pic.get_width() / 2, pic.get_height() / 2, Image.INTERPOLATE_LANCZOS)
		pic.save_png(_out(args) + "_move.png")
		print("worst steps: ", sheets.map(func(x: Array) -> int: return x[1]))


# The meshes a kind of piece is drawn with.
func _meshes(kind: String) -> Array:
	if kind.begins_with("res://"):
		return [load(kind)]
	var out := []
	var n: Node = load("res://scripts/hollow_buildings.gd").make(kind)
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		out.append(mi.mesh)
	n.free()
	return out


func _snap(those: Array[MeshInstance3D], bias: float, seen: bool) -> Image:
	for mi in those:
		mi.lod_bias = bias
		mi.visible = seen
	for f in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


# The part of the picture the pieces are in.
func _covers(those: Array[MeshInstance3D]) -> Rect2i:
	var r := Rect2()
	for mi in those:
		for k in 8:
			var p := mi.global_transform * mi.get_aabb().get_endpoint(k)
			if cam.is_position_behind(p):
				return Rect2i(Vector2i.ZERO, vp.size)
			var at := cam.unproject_position(p)
			r = r.expand(at) if r != Rect2() else Rect2(at, Vector2.ONE)
	return Rect2i(r.grow(4.0)).intersection(Rect2i(Vector2i.ZERO, vp.size))


# How much of the piece (what isn't there without it) differs between two pictures by more than `by`, in %.
func _changed(one: Image, two: Image, without: Image, part: Rect2i, by: int) -> float:
	if part.size.x < 2 or part.size.y < 2:
		return 0.0
	var a := one.get_region(part).get_data()
	var b := two.get_region(part).get_data()
	var none := without.get_region(part).get_data()
	if a == b:
		return 0.0
	var piece := 0
	var other := 0
	for q in range(0, a.size() - 2, 6):      # (every other pixel)
		if absi(a[q] - none[q]) + absi(a[q + 1] - none[q + 1]) + absi(a[q + 2] - none[q + 2]) > 12:
			piece += 1
		if absi(a[q] - b[q]) > by or absi(a[q + 1] - b[q + 1]) > by or absi(a[q + 2] - b[q + 2]) > by:
			other += 1
	return 100.0 * other / maxi(piece, 1)


# Soft white blobs in picture a that aren't in b, both shrunk: [how much lighter in the middle, how many squares, x, y]
func _blobs(a: Image, b: Image) -> Array:
	var w := a.get_width()
	var h := a.get_height()
	var pa := a.get_data()
	var pb := b.get_data()
	var on := {}
	for q in w * h:
		var lighter := mini(pa[q * 3] - pb[q * 3], mini(pa[q * 3 + 1] - pb[q * 3 + 1], pa[q * 3 + 2] - pb[q * 3 + 2]))
		if lighter > 5:
			on[q] = lighter
	var out := []
	while not on.is_empty():
		var todo := [on.keys()[0]]
		var most := 0
		var n := 0
		var at := 0
		while not todo.is_empty():
			var q: int = todo.pop_back()
			if not on.has(q):
				continue
			if on[q] > most:
				most = on[q]
				at = q
			on.erase(q)
			n += 1
			for d: int in [1, -1, w, -w]:
				if on.has(q + d):
					todo.append(q + d)
		if n >= 6:
			out.append([most, n, at % w * 8, at / w * 8])
	return out
