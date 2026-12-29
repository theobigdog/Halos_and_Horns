# A little rowing boat one can become (Dec 28): the rowing boat of the beach (beach_pieces_big.gd) as a dinghy, 2.3 m long, about as long as a bed. That
# one is a structure, 3.6 m, longer than any prop: no doorway lets it through, and its box would stand far out over its bows. Same planks, same
# four looks, its floor higher, so that it stays dry where the sea is ankle-deep. A box to bump into, as every prop; its front (+z) is its bow.
extends RefCounted

const BIG := "res://scripts/beach_pieces_big.gd"   # (read when the first one is made, not before the menu: main.gd PROP_PARTS)

const K := 0.645          # of the big one (first guess)
const FLOOR := 0.31       # m over its keel, before that
const SIZE := Vector3(0.978, 0.487, 2.313)
const SPECS := {
	"rowboat_red": "Little rowing boat (white and red)", "rowboat_teal": "Little rowing boat (turquoise)", "rowboat_wood": "Little rowing boat (varnished)",
	"rowboat_charred": "Little rowing boat (charred)",
}

static var _cache := {}   # id -> [mesh, how it is moved to stand on the ground, its size]


static func has(t: String) -> bool:
	return SPECS.has(t)


static func cats(_id: String) -> Array:
	return ["Decorations", "Playground"]


static func types() -> Dictionary:
	var out := {}
	var k := pow(SIZE.x * SIZE.y * SIZE.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
	for id: String in SPECS:
		out[id] = {"shape": "box", "size": SIZE, "label": SPECS[id], "cat": "Decorations", "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
	return out


static func make(id: String) -> Node3D:
	if not _cache.has(id):
		var k = load(BIG).Kit.new()
		k.at = Transform3D(Basis().scaled(Vector3.ONE * K), Vector3.ZERO)
		load(BIG)._boat(k, SPECS.keys().find(id), FLOOR)
		var mesh: ArrayMesh = k.mesh()
		var box := mesh.get_aabb()
		_cache[id] = [mesh, Vector3(-box.get_center().x, -box.position.y, -box.get_center().z), box.size]
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.name = "m_boat"
	mi.mesh = _cache[id][0]
	mi.position = _cache[id][1]
	mi.set_meta("no_grime", true)   # (it is weathered by its own shader)
	root.add_child(mi)
	return root


static func built_size(id: String) -> Vector3:
	make(id).free()
	return _cache[id][2]
