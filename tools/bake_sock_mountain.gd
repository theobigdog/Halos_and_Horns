# Saves what tools/make_sock_mountain.py build has worked out as the resources scripts/lost_mount.gd loads:
#   godot --headless --path . -s res://tools/bake_sock_mountain.gd
# Reads tools/previews/sock_mountain/*.bin, writes assets/lost_found/mount_*.res.
extends SceneTree

const FROM := "res://tools/previews/sock_mountain/"
const TO := "res://assets/lost_found/"


func _initialize() -> void:
	for n: String in ["heap", "knit", "socks", "solid"]:
		var f := FileAccess.open(FROM + n + ".bin", FileAccess.READ)
		if f == null:
			print("FAIL no ", FROM, n, ".bin: run tools/make_sock_mountain.py build first")
			quit(1)
			return
		var head: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
		var points := int(head["points"])
		var p := f.get_buffer(points * 12).to_vector3_array()
		var nn := f.get_buffer(points * 12).to_vector3_array()
		var c := f.get_buffer(points * 16).to_color_array()
		var u := f.get_buffer(points * 8).to_vector2_array()
		var w := f.get_buffer(points * 8).to_vector2_array()
		var i := f.get_buffer(int(head["faces"]) * 12).to_int32_array()
		var made: Resource
		if n == "solid":
			var faces := PackedVector3Array()
			for k in i:
				faces.append(p[k])
			var s := ConcavePolygonShape3D.new()
			s.backface_collision = true
			s.set_faces(faces)
			made = s
		else:
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = p
			a[Mesh.ARRAY_NORMAL] = nn
			a[Mesh.ARRAY_COLOR] = c
			a[Mesh.ARRAY_TEX_UV] = u
			a[Mesh.ARRAY_TEX_UV2] = w
			a[Mesh.ARRAY_INDEX] = i
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			made = m
		var file := TO + "mount_%s.res" % n
		var e := ResourceSaver.save(made, file, ResourceSaver.FLAG_COMPRESS)
		print("PASS " if e == OK else "FAIL ", file, " ", int(head["faces"]), " faces, ", FileAccess.get_file_as_bytes(file).size() / 1024, " KB")
	quit()
