# Scratch tool: close-ups of a town building's door handles, as the game draws them (tools/previews/_door_<n>.png).
#   tools/render_hidden.ps1 -s res://tools/_door_view.gd '--' --ids=city/building_A,city/building_B [--at=x,y,z:nx,nz]
# Each view: the point in the model's own units (the gltf's), seen from straight out along (nx, 0, nz).
extends SceneTree

const Models = preload("res://scripts/models.gd")
const Graphics = preload("res://scripts/graphics.gd")


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var views: Array = []   # [model point, outward]
	for s in str(args.get("at", "-0.33,0.38,-0.607:0,-1;0.603,0.39,-0.23:1,0")).split(";"):
		var pq: PackedStringArray = s.split(":")
		var p := pq[0].split(",")
		var n := pq[1].split(",")
		views.append([Vector3(float(p[0]), float(p[1]), float(p[2])), Vector3(float(n[0]), 0, float(n[1]))])
	var vp := SubViewport.new()
	vp.size = Vector2i(900, 600)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	var g = Graphics.new()
	vp.add_child(g)
	g.set_time_of_day("day")
	var cam := Camera3D.new()
	cam.fov = 40.0
	vp.add_child(cam)
	var k := 0
	for id in str(args.get("ids", "city/building_A")).split(","):
		Models.set_style({"style": int(args.get("style", "0")), "hours": int(args.get("hours", "1")), "letters": int(args.get("letters", "0"))})
		var n: Node3D = Models.make_structure(id) if Models.is_structure(id) else Models.instance(id)
		Models.set_style({})
		vp.add_child(n)
		await process_frame
		var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
		var these := views
		if args.has("front"):   # (--front=2.5: straight at the door handle from that far, the whole doorway in view)
			var hs := n.find_children("Fronts", "Node3D", true, false)
			if not hs.is_empty():
				var hp: Vector3 = (hs[0].get_child(0) as Node3D).position
				these = [[Vector3(hp.x, hp.y + float(args.get("up", "0.22")), hp.z), Vector3(0, 0, 1)]]
		for v in these:
			var at: Vector3 = mi.global_transform * v[0]
			var out: Vector3 = (mi.global_transform.basis * v[1]).normalized()
			for far in ([float(args["front"])] if args.has("front") else [1.2, 3.5]):
				cam.position = at + out * far + Vector3.UP * 0.25 * far / 1.2 + out.cross(Vector3.UP) * (0.08 if args.has("front") else 0.3) * far
				cam.look_at(at)
				for f in 6:
					await process_frame
				vp.get_texture().get_image().save_png("res://tools/previews/_door_%d.png" % k)
				print("saved _door_%d.png  %s at %s from %.1f m" % [k, id, at, far])
				k += 1
		n.queue_free()
	quit()
