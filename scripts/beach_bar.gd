# "Sin & Tonic", the beach bar of the map The Last Resort (Dec 24 2026): a hipped roof of barrel tiles on timber posts, open in front, on both
# sides and at the back corners, and a counter with two ways behind it. beach_bar_build.gd has the house, beach_bar_inside.gd the
# counter, the back bar and what hangs under the roof, beach_bar_shapes.gd their parts, beach_bar_shaders.gd their paint; walls, railings and
# letters are the resort hotel's. Built once for each look.
extends RefCounted

const Build = preload("res://scripts/beach_bar_build.gd")
const BS = preload("res://scripts/beach_bar_shaders.gd")
const CH = preload("res://scripts/cloud_houses.gd")

const KINDS := {"beach_bar": "Beach bar, Sin & Tonic (walk-in)"}
const SIZES := {"beach_bar": Vector3(9.6, 5.76, 7.6)}   # x, y, z in meters; origin = bottom middle, front +z
const LOOKS := {"beach_bar": ["Red tiles, turquoise", "Hellish: soot, embers, a halo for a trophy"]}

static var _built := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func cats(_kind: String) -> Array:
	return ["Buildings"]


# Every material a piece here may use (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	return [Build.material(0), Build.material(1), BS.glass()]


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, (LOOKS[kind] as Array).size() - 1)
	if not _built.has(look):
		_built[look] = Build.build(look)
	var d: Dictionary = _built[look]
	var root := Node3D.new()
	root.name = kind.to_pascal_case()
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = d["mesh"]
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = 1
	root.add_child(body)
	for s: Array in d["shapes"]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.transform = s[1]
		body.add_child(cs)
	var ns := CH.NightSync.new()      # (bulbs and lamps after dark)
	ns.name = "NightSync"
	ns.mats = [Build.material(look), BS.glass()]
	root.add_child(ns)
	return root
