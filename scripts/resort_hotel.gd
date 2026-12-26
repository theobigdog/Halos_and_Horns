# The hotel of the map The Last Resort and its pool (Dec 23 2026): sun, stucco and painted tiles, run by heaven and hell together.
#   resort_hotel  an open lobby with three arches, a stair up to a terrace with a diving board, two closed storeys and two turrets
#                 (resort_hotel_build.gd)
#   resort_pool   a kidney of glass tiles to wade or swim in, behind a rim to sit on; made again at its size (resort_hotel_pool.gd)
# resort_hotel_shapes.gd holds the parts they are made of, resort_hotel_shaders.gd their paint. Each kind and look is built once.
extends RefCounted

const Build = preload("res://scripts/resort_hotel_build.gd")
const Pool = preload("res://scripts/resort_hotel_pool.gd")
const SH = preload("res://scripts/resort_hotel_shaders.gd")
const CH = preload("res://scripts/cloud_houses.gd")

const KINDS := {"resort_hotel": "Resort hotel (open lobby, terrace up a stair)", "resort_pool": "Resort pool (wade in)"}
const SIZES := {"resort_hotel": Vector3(14.9, 14.4, 13.4), "resort_pool": Vector3(11.0, 1.26, 6.5)}   # x, y, z in meters; origin = bottom middle, front +z
const LOOKS := {"resort_hotel": ["Cream stucco, turquoise", "Pink stucco, white", "Hellish: ember stucco, soot"], "resort_pool": ["Turquoise tiles", "Lava (hellish)"]}

static var _built := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func size(kind: String) -> Vector3:
	return SIZES[kind]


static func looks(kind: String) -> Array:
	return LOOKS.get(kind, [])


static func cats(_kind: String) -> Array:
	return ["Buildings", "Water"]


# Every material a piece here may use (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	var out := [CH.material("cloud")]
	for look in 3:
		out.append(Build.material(look))
	out.append_array(Pool.materials())
	return out


static func make(kind: String, look := 0) -> Node3D:
	look = clampi(look, 0, (LOOKS[kind] as Array).size() - 1)
	if kind == "resort_pool":
		var pool := Pool.make(look)
		var sync := CH.NightSync.new()
		sync.name = "NightSync"
		sync.mats = [(pool.get_node("Mesh") as MeshInstance3D).mesh.surface_get_material(0)]
		pool.add_child(sync)
		return pool
	var key := "%s_%d" % [kind, look]
	if not _built.has(key):
		_built[key] = Build.build(look)
	var d: Dictionary = _built[key]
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
	var ns := CH.NightSync.new()      # (lamps behind the panes after dark)
	ns.name = "NightSync"
	ns.mats = [(d["mesh"] as Mesh).surface_get_material(0), CH.material("cloud")]
	root.add_child(ns)
	return root
