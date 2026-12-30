# Pictures of any walk-in or "building" kind under the game's own sky, light and graphics settings: several shots in one run. Hidden:
#   tools\render_hidden.ps1 -s res://tools/building_view.gd '--' '--shots=street=cloud_villa#1:9,1.7,14>0,4,0@55;wall=cloud_villa:2,2.5,5.4>2,2.5,2.4@45|low' --out=new
# A shot is name=kind#look:eye>target@field of view, then |low, |potato, |night, |dusk, |wait=N (frames before the picture), |up=1.5 (how high it stands).
# A model works too (village/wagon_hay#3), |color=2f6fb0 gives it a Color as a map does, and |man stands a figure 1.8 m tall at its left. |hide=Name takes out its nodes of that name. Writes tools/previews/<out>_<shot>.png and prints each kind's triangles, shapes, the time its
# first build took, and what each picture costs the graphics card.
extends SceneTree

const Graphics = preload("res://scripts/graphics.gd")
const Surfaces = preload("res://scripts/surfaces.gd")
const HollowBuildings = preload("res://scripts/hollow_buildings.gd")
const Models = preload("res://scripts/models.gd")

var args := {}


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	_go.call_deferred()


func _v3(s: String) -> Vector3:
	var p := s.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))


static func triangles(n: Node) -> int:
	var total := 0
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		total += (n as MeshInstance3D).mesh.get_faces().size() / 3
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null and (n as MultiMeshInstance3D).multimesh.mesh != null:
		total += (n as MultiMeshInstance3D).multimesh.mesh.get_faces().size() / 3 * (n as MultiMeshInstance3D).multimesh.instance_count
	for c in n.get_children():
		total += triangles(c)
	return total


func _go() -> void:
	var quality := -1
	var vp: SubViewport
	var g: Node
	var world: Node3D
	var cam: Camera3D
	var stands := ""
	var time := ""
	var away := []
	for s: String in str(args["shots"]).split(";", false):
		var opt := s.split("|")
		var name := opt[0].get_slice("=", 0)
		var rest := opt[0].substr(name.length() + 1)
		var what := rest.get_slice(":", 0)
		var eye := rest.substr(what.length() + 1).get_slice(">", 0)
		var at := rest.get_slice(">", 1).get_slice("@", 0)
		var q := 0 if "low" in opt or "potato" in opt else 2
		if q != quality:   # (the graphics quality is read as pieces are built: a fresh world for each)
			quality = q
			if vp != null:
				vp.queue_free()
			Graphics.quality = q
			vp = SubViewport.new()
			vp.size = Vector2i(1600, 1000)
			vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			vp.own_world_3d = true
			root.add_child(vp)
			RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
			g = Graphics.new()
			vp.add_child(g)
			if "potato" in opt:
				g.potato = true
			g.snowed = args.has("snowed")   # (--weather=snow --snowed: all of it has settled)
			g.set_weather(args.get("weather", "sunny_cloudy"))
			g.apply(q)
			vp.msaa_3d = Viewport.MSAA_4X if q == 2 else Viewport.MSAA_DISABLED
			var lawn := MeshInstance3D.new()
			var pm := PlaneMesh.new()
			pm.size = Vector2(300, 300)
			lawn.mesh = pm
			var gm := StandardMaterial3D.new()
			gm.albedo_color = Color(0.35, 0.5, 0.3)
			Surfaces.apply(gm, "ground")
			lawn.material_override = gm
			vp.add_child(lawn)
			cam = Camera3D.new()
			cam.near = 0.05
			vp.add_child(cam)
			cam.current = true
			stands = ""
			time = ""
		var t := "night" if "night" in opt else ("dusk" if "dusk" in opt else str(args.get("time", "day")))
		if t != time:
			time = t
			g.set_time_of_day(t)
		var color := ""
		for o: String in opt:
			color = o.substr(6) if o.begins_with("color=") else color
		if what + color != stands:
			stands = what + color
			if world != null:
				world.queue_free()
			world = Node3D.new()
			vp.add_child(world)
			var kind := what.get_slice("#", 0)
			var look := int(what.get_slice("#", 1)) if "#" in what else 0
			var t0 := Time.get_ticks_msec()
			var made: Node3D
			if color != "":   # (checked and built the way a round does it)
				var p := {"type": "model", "model": kind} if "/" in kind else {"type": "building", "kind": kind}
				p.merge({"pos": [0, 0, 0], "look": look, "color": "#" + color})
				made = load("res://scripts/main.gd")._make_piece(load("res://scripts/map_data.gd").clean({"pieces": [p]})["pieces"][0], {})
			else:
				made = Models.make_structure(kind, Vector3.ONE, look) if "/" in kind else HollowBuildings.make(kind, look)
			var ms := Time.get_ticks_msec() - t0
			world.add_child(made)
			print("%s look %d: %d triangles, %d shapes, size %s, built in %d ms" % [kind, look, triangles(made), made.find_children("*", "CollisionShape3D", true, false).size(),
					Models.size(kind) if "/" in kind else HollowBuildings.size(kind), ms])
			if "man" in opt:
				var man := MeshInstance3D.new()
				var cap := CapsuleMesh.new()
				cap.radius = 0.25
				cap.height = 1.8
				man.mesh = cap
				man.position = Vector3(-(Models.size(kind) if "/" in kind else HollowBuildings.size(kind)).x * 0.5 - 0.6, 0.9, 0)
				world.add_child(man)
		world.position.y = 0.0
		var wait := 24
		for n: Node3D in away:
			if is_instance_valid(n):
				n.show()
		away = world.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return n.visible and ("hide=" + String(n.name)) in opt)
		for n: Node3D in away:
			n.hide()
		for o: String in opt:
			if o.begins_with("up="):
				world.position.y = float(o.substr(3))
			elif o.begins_with("wait="):
				wait = int(o.substr(5))
		cam.fov = float(rest.get_slice("@", 1)) if "@" in rest else 55.0
		cam.position = _v3(eye)
		cam.look_at(_v3(at))
		var cost: Array[float] = []
		for f in wait:
			await process_frame
			cost.append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
		cost = cost.slice(cost.size() / 2)
		cost.sort()
		print("%s: %.2f ms on the card" % [name, cost[cost.size() / 2]])
		var file := "res://tools/previews/%s_%s.png" % [args.get("out", "building"), name]
		if vp.get_texture().get_image().save_png(file) != OK:
			print("NOT SAVED ", file)
	print("done")
	OS.kill(OS.get_process_id())   # (quit() can hang for minutes after the village's models: contact_sheet.gd)
