# STAND-IN (Dec 23 2026): the shapes here are plain boxes until the real builder is written. The names and functions below are what
# hollow_buildings.gd, building_looks.gd, editor.gd, fx_warmup.gd and test_faces.gd already call: keep them.
extends RefCounted

const KINDS := {"wet_street": "Rain-wet shine (lay it over a street)"}
const SIZES := {"wet_street": Vector3(1.0, 0.01, 1.0)}   # x, y, z in metres; origin = bottom middle; scaled to the street by the piece's "size"
const LOOKS := {}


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
