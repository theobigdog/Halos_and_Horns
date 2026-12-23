# STAND-IN (Dec 23 2026): the shapes here are plain boxes until the real builder is written. The names and functions below are what
# hollow_buildings.gd, building_looks.gd, editor.gd, fx_warmup.gd and test_faces.gd already call: keep them.
extends RefCounted

const KINDS := {"neon_sign": "Neon sign (flat on a wall)", "neon_blade": "Neon sign (stands out from a wall)", "neon_arch": "Neon street arch", "neon_wall": "Wall of lights"}
const SIZES := {"neon_sign": Vector3(2.4, 1.0, 0.16), "neon_blade": Vector3(0.24, 2.4, 1.1), "neon_arch": Vector3(12.6, 7.2, 0.6), "neon_wall": Vector3(9.0, 5.0, 0.3)}   # x, y, z in metres; origin = bottom middle; flat signs and the wall: back flat at z = 0, front +z; the blade sticks out along +z
const LOOKS := {"neon_sign": ["Look 1"], "neon_blade": ["Look 1"], "neon_arch": ["Look 1"], "neon_wall": ["Look 1"]}   # (up to 8 each: map_data.gd)


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])



# Every material a piece here may use (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	return []


static func make(kind: String, _look := 0) -> Node3D:
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	var mi := MeshInstance3D.new()
	mi.name = "Standin"
	var bm := BoxMesh.new()
	bm.size = size(kind)
	mi.mesh = bm
	mi.position.y = bm.size.y * 0.5
	root.add_child(mi)
	return root
