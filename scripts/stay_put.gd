# A pattern that stays put (Dec 25). Some surfaces take their grain, streaks, lichen and moss from where a piece stands, so no two
# gravestones of a row look alike. On something that moves that is wrong: the pattern crawled over a stone urn as it slid along
# (Ted). A prop can always move, knocked about, rolling or with somebody in it, so none of them may look at its place at all.
#   In the shader: `uniform bool still = true;` and `uniform vec3 own_seed;`, then `vec3 seed = still ? MODEL_MATRIX[3].xyz : own_seed;`
#   (still: it never moves). on() gives a prop's look its own copy of every such material with `still` off.
# Fair play: PropLib.make_visual builds a real prop and a disguise alike, and the seed comes from what KIND of prop it is and nothing
# else, so the two are the same to the last crumb of lichen. (Two of a kind side by side are twins now. That is the price.)
# Structures never come here: theirs is as it always was. tests/test_stay_put.gd goes through every prop and says so if a shader
# reads the place again.
extends RefCounted

static var _asks := {}      # shader's id -> has it the switch?
static var _twins := {}     # "material's id|kind" -> its copy


static func on(root: Node3D, kind: String) -> void:
	for gi: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		gi.material_override = _loose(gi.material_override, kind)
		gi.material_overlay = _loose(gi.material_overlay, kind)
		var mi := gi as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var was := mi.get_surface_override_material(i)
			if was == null:
				was = mi.mesh.surface_get_material(i)
			var now := _loose(was, kind)
			if now != was:
				mi.set_surface_override_material(i, now)


static func _loose(m: Material, kind: String) -> Material:
	load("res://scripts/shader_ahead.gd").sure(m)
	var s := m as ShaderMaterial
	if s == null or s.shader == null:
		return m
	var id := s.shader.get_instance_id()
	if not _asks.has(id):
		_asks[id] = "uniform bool still " in s.shader.code
	if not _asks[id] or s.get_shader_parameter("still") == false:   # (the grime's own are switched already: models.gd)
		return m
	var key := "%d|%s" % [s.get_instance_id(), kind]
	if not _twins.has(key):
		var t := s.duplicate() as ShaderMaterial
		t.set_shader_parameter("still", false)
		t.set_shader_parameter("own_seed", seed_of(kind))
		_twins[key] = t
	return _twins[key]


static func seed_of(kind: String) -> Vector3:
	var h := hash("stay " + kind)
	return Vector3(h & 1023, (h >> 10) & 1023, (h >> 20) & 1023) * 0.02
