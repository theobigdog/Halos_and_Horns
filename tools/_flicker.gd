# Scratch tool (headless): the flicker check and triangle counts for the chapel and the Den.
#   godot --headless -s res://tools/_flicker.gd
extends SceneTree

const HollowBuildings = preload("res://scripts/hollow_buildings.gd")


func _initialize() -> void:
	for kind in (OS.get_cmdline_user_args()[0].split(",") if OS.get_cmdline_user_args().size() > 0 else ["chapel", "den", "music", "ruin"]):
		var worst := 0
		for look in 4:
			var f: Array = HollowBuildings.coplanar_faces(kind, look)
			worst = maxi(worst, f.size())
			if look == 0:
				for e in f:
					print("  FLICKER %s at %s and %s, materials %s / %s, %.4f m2, facing %s" % [kind, e[0], e[5], e[1], e[2], e[3], e[4]])
		var root: Node3D = HollowBuildings.make(kind, 0)
		var tris := 0
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			var m: Mesh = mi.mesh
			if m == null:
				continue
			for s in m.get_surface_count():
				var arr := m.surface_get_arrays(s)
				var idx = arr[Mesh.ARRAY_INDEX]
				tris += (idx.size() if idx != null and idx.size() > 0 else arr[Mesh.ARRAY_VERTEX].size()) / 3
		print("%s: flicker spots %d, triangles %d (budget 50000)" % [kind, worst, tris])
		root.free()
	quit()
