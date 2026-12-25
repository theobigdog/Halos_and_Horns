# The graveyard map's structures (Dec 23 2026): a chest tomb on six legs with a gap under it a demon can sneak into, autumn leaves
# drifting down out of a tree, and the statue in the middle of each plot. The props of the set are acre_props.gd's.
# Shapes: acre_shapes.gd; the leaves' shader: acre_shaders.gd; the stone: flora_graves.gd.
extends RefCounted

const Shapes = preload("res://scripts/acre_shapes.gd")
const Shade = preload("res://scripts/acre_shaders.gd")

const KINDS := {"table_tomb": "Table tomb", "leaf_fall": "Falling autumn leaves", "mourning_angel": "Mourning statue", "dry_grass": "Dry autumn grass (patch)"}
const SIZES := {"table_tomb": Vector3(2.3, 1.02, 1.15), "leaf_fall": Vector3(8, 6, 8), "mourning_angel": Vector3(1.1, 2.6, 1.1), "dry_grass": Vector3(2.0, 0.42, 2.0)}   # x, y, z in metres; origin = bottom middle
const LOOKS := {"table_tomb": ["Halo", "Horns"], "leaf_fall": ["Orange and gold", "Red"], "mourning_angel": ["Mourning angel", "Resting demon"], "dry_grass": ["Straw", "Rusty, with dead stalks"]}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func cats(kind: String) -> Array:
	return ["Graveyard", "Plants/landscaping"] if kind in ["leaf_fall", "dry_grass"] else ["Graveyard"]


# Every material a piece here may use (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	return [Shapes.stone(), Shapes.globe_lit(), Shade.heap(), Shade.fall(), Shade.grass(0), Shade.grass(1)]


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, looks(kind).size() - 1)
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	match kind:
		"table_tomb": Shapes.table_tomb(root, look)
		"mourning_angel": Shapes.statue(root, look)
		"leaf_fall": Shapes.leaf_fall(root, look, SIZES[kind])
		"dry_grass": Shapes.dry_grass(root, look, SIZES[kind])
	return root
