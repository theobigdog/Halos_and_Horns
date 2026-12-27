# Gives halo_blank (halo_works_props.gd) its plain solid in assets/prop_solids.res. Run it after every bake that made halo_blank again: a full one, or
#   godot --headless -s res://tools/bake_prop_solids.gd -- --only=halo_blank        (its size and middle of mass come from there)
#   godot --headless -s res://tools/halo_blank_solid.gd
# The solid: a ring square in section with three four-cornered stubs, and eight wide wedges for the one that moves.
extends SceneTree
const OUT := "res://assets/prop_solids.res"
const T := "halo_blank"
func _initialize() -> void:
	var kinds: Dictionary = (load(OUT) as Resource).get_meta("kinds")
	var s: Dictionary = kinds[T]
	var top: float = (s["size"] as Vector3).y
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	const N := 24
	for j in N:
		var a := TAU * j / N
		for e: Array in [[0.388, 0.0], [0.388, 0.134], [0.262, 0.134], [0.262, 0.0]]:
			v.append(Vector3(cos(a) * e[0], e[1], sin(a) * e[0]))
	for j in N:
		for i in 4:
			var p := j * 4 + i
			var q := j * 4 + (i + 1) % 4
			var p2 := ((j + 1) % N) * 4 + i
			var q2 := ((j + 1) % N) * 4 + (i + 1) % 4
			idx.append_array([p, q, q2, p, q2, p2])
	var parts := []
	for w in 8:
		var h := PackedVector3Array()
		for j in 2:
			var a := TAU * (w + j) / 8.0
			for e: Array in [[0.4, 0.0], [0.4, 0.134], [0.25, 0.134], [0.25, 0.0]]:
				h.append(Vector3(cos(a) * e[0], e[1], sin(a) * e[0]))
		parts.append(h)
	for a: float in [0.5, 2.55, 4.65]:
		var c := Vector3(cos(a), 0, sin(a)) * 0.323
		var from := v.size()
		var h := PackedVector3Array()
		for y: float in [0.1, top]:
			for j in 4:
				var b := TAU * (j + 0.5) / 4.0 - a
				h.append(c + Vector3(cos(b) * 0.064, y, -sin(b) * 0.064))
		v.append_array(h)
		parts.append(h)
		for j in 4:
			var j2 := (j + 1) % 4
			idx.append_array([from + j, from + 4 + j, from + 4 + j2, from + j, from + 4 + j2, from + j2])
		idx.append_array([from + 4, from + 5, from + 6, from + 4, from + 6, from + 7])
	s["v"] = v
	s["i"] = idx
	s["parts"] = parts
	var res := Resource.new()
	res.set_meta("kinds", kinds)
	print("%s: %d parts, %d triangles, %d kinds (%s)" % [T, parts.size(), idx.size() / 3, kinds.size(), error_string(ResourceSaver.save(res, OUT, ResourceSaver.FLAG_COMPRESS))])
	print("SOLID DONE")
	quit()
