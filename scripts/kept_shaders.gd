# Keeps one material of every kind that was drawn, so that its shader is never thrown away (Dec 25).
# Why: Godot makes a shader's pipelines in the background, and throwing the shader away (its last material goes) waits for all of them, on the
# main thread. A map just opened in Creative has hundreds under way. Test play pressed right then freed its pieces, one plain material was the
# last of its kind, and the game stood still until every pipeline of that shader was done: over a minute on a PC that had never drawn the map.
# Kept, there is nothing to wait for, and the next map with such a material finds its pipelines ready.
#   KeptShaders.of(nodes)   just before they are freed
extends RefCounted

static var _kinds := {}   # what makes a StandardMaterial3D's shader what it is -> one that has it; a shader of our own -> itself
static var _sets := PackedStringArray()   # (the names of those settings: all its switches and choices, none of its numbers, colors or pictures)


static func of(nodes: Array) -> void:
	if DisplayServer.get_name() == "headless":
		return   # (nothing is drawn: no pipelines)
	var seen := {}
	for n in nodes:
		if is_instance_valid(n) and n is Node:
			if n is GeometryInstance3D:
				_look(n, seen)
			for g in n.find_children("*", "GeometryInstance3D", true, false):
				_look(g, seen)


static func _look(g: GeometryInstance3D, seen: Dictionary) -> void:
	keep(g.material_override, seen)
	keep(g.material_overlay, seen)
	var mesh: Mesh = null
	if g is MeshInstance3D:
		mesh = g.mesh
		for i in g.get_surface_override_material_count():
			keep(g.get_surface_override_material(i), seen)
	elif g is MultiMeshInstance3D and g.multimesh != null:
		mesh = g.multimesh.mesh
	if mesh != null and not seen.has(mesh):
		seen[mesh] = true
		for i in mesh.get_surface_count():
			keep(mesh.surface_get_material(i), seen)


static func keep(m: Material, seen := {}) -> void:
	while m != null and not seen.has(m):
		seen[m] = true
		if m is BaseMaterial3D:
			var kind := kind_of(m)
			if not _kinds.has(kind):
				_kinds[kind] = m
		elif m is ShaderMaterial and m.shader != null:
			_kinds[m.shader] = true
		m = m.next_pass


# Two of the same kind share a shader. (Finer than the engine's own rule: a few kept twice, never one missed.)
static func kind_of(m: BaseMaterial3D) -> int:
	if _sets.is_empty():
		for p in ClassDB.class_get_property_list("BaseMaterial3D"):
			if p["type"] in [TYPE_BOOL, TYPE_INT] and p["usage"] & PROPERTY_USAGE_STORAGE:
				_sets.append(p["name"])
	var is_so := [m.get_class()]
	for s in _sets:
		is_so.append(m.get(s))
	return is_so.hash()


# How many are kept (tests, timing).
static func count() -> int:
	return _kinds.size()
