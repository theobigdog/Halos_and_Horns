# Lost things you can be: umbrellas left open, suitcases that have been places, backpacks, a pair of socks rolled up, a box of marbles. Laid
# out as beach_props.gd; the shapes are in lost_props_shapes.gd, the one material all of them share in lost_props_shaders.gd: each is one
# mesh and one draw, and a second copy costs nothing.
# E shuts an umbrella where it lies and opens it again (TOGGLES, as yard_props.gd's: toggle(id, acts, u), u from 1, open, to 0).
extends RefCounted

const Shapes = preload("res://scripts/lost_props_shapes.gd")
const Mats = preload("res://scripts/lost_props_shaders.gd")
const Fold = preload("res://scripts/umbrella_fold.gd")
const BROLLY := "u_brolly"
# (one placed shut has a slim solid of its own: prop_library.gd with_state. Shut or opened with E it keeps the solid it came with, as the
# folding chairs do: nobody is pushed or caught in it.)
const SHUT := Vector3(0.508, 0.207, 0.796)

# id: [label, size (measured: built_size()), its palette sections]   (nothing under about 0.15 m2 seen from the side: prop_library.gd SMALL)
const SPECS := {
	"lost_umbrella_red": ["Umbrella (red)", Vector3(1.067, 0.857, 0.836), ["Decorations"]],
	"lost_umbrella_yellow": ["Umbrella (yellow)", Vector3(1.067, 0.857, 0.836), ["Decorations"]],
	"lost_umbrella_blue": ["Umbrella (blue)", Vector3(1.067, 0.857, 0.836), ["Decorations"]],
	"lost_umbrella_green": ["Umbrella (green)", Vector3(1.067, 0.857, 0.836), ["Decorations"]],
	"lost_umbrella_pink": ["Umbrella (pink)", Vector3(1.067, 0.857, 0.836), ["Decorations"]],
	"lost_suitcase_brown": ["Suitcase (brown)", Vector3(0.748, 0.546, 0.283), ["Furniture", "Decorations"]],
	"lost_suitcase_teal": ["Suitcase (teal)", Vector3(0.748, 0.546, 0.266), ["Furniture", "Decorations"]],
	"lost_suitcase_burgundy": ["Suitcase (burgundy)", Vector3(0.772, 0.546, 0.264), ["Furniture", "Decorations"]],
	"lost_backpack_purple": ["Backpack", Vector3(0.444, 0.505, 0.361), ["Decorations"]],
	"lost_backpack_olive": ["Rucksack", Vector3(0.435, 0.525, 0.365), ["Decorations"]],
	"lost_socks_stripes": ["Rolled-up socks (stripes)", Vector3(0.473, 0.41, 0.475), ["Decorations"]],
	"lost_socks_argyle": ["Rolled-up socks (argyle)", Vector3(0.473, 0.41, 0.475), ["Decorations"]],
	"lost_socks_dots": ["Rolled-up socks (dots)", Vector3(0.473, 0.41, 0.475), ["Decorations"]],
	"lost_marbles": ["Box of marbles", Vector3(0.461, 0.288, 0.403), ["Playground", "Decorations"]],
}


static func has(t: String) -> bool:
	return SPECS.has(t)


static func cats(id: String) -> Array:
	return (SPECS[id][2] as Array).duplicate() if SPECS.has(id) else []


static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var s: Vector3 = SPECS[id][1]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		out[id] = {"shape": "box", "size": s, "label": SPECS[id][0], "cat": "Decorations", "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
		if act(id) == BROLLY:
			out[id]["shut"] = SHUT
	return out


# Its row in the palette: one for all the umbrellas, one for the suitcases...
static func family(id: String) -> String:
	return {"umbrella": "Umbrella", "suitcase": "Suitcase", "backpack": "Backpack", "socks": "Rolled-up socks"}.get(id.get_slice("_", 1), "")


# Every material a prop here may use (fx_warmup.gd draws each once behind the menus).
static func materials() -> Array:
	return Mats.materials()


static var _cache := {}   # id -> [mesh, how it is moved to stand on the ground, its size, an umbrella's: [furled, on its way there]]


static func make(id: String) -> Node3D:
	if not _cache.has(id):
		var mesh: ArrayMesh = Shapes.build(id).mesh()
		var box := mesh.get_aabb()
		_cache[id] = [mesh, Vector3(-box.get_center().x, -box.position.y, -box.get_center().z), box.size, Shapes.umbrella_stages(_look(id)) if act(id) == BROLLY else []]
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.name = "Act_Body" if act(id) == BROLLY else "m_lost"
	if act(id) == BROLLY:
		mi.set_meta("stages", [_cache[id][0]] + _cache[id][3])
	mi.mesh = _cache[id][0]
	mi.position = _cache[id][1]
	mi.material_override = Mats.material()
	Mats.dress(mi)
	root.add_child(mi)
	return root


static func built_size(id: String) -> Vector3:
	make(id).free()
	return _cache[id][2]


# ---------------------------------------------------------------- E

const TIME := {BROLLY: 0.8}
const VERBS := {BROLLY: "open or shut"}
const TOGGLES := {BROLLY: ["open", "shut"]}   # what they are called at 1 and at 0


static func act(id: String) -> String:
	return BROLLY if id.begins_with("lost_umbrella_") else ""


static func _look(id: String) -> int:
	return Shapes.UMBRELLAS.keys().find(id.get_slice("_", 2))


static func sounds(_kind: String) -> Array:
	return []


# [when (0..1 of the way), sound (prop_anim_sounds.gd), dB]: `opening` or not
static func toggle_sounds(_kind: String, opening: bool) -> Array:
	return [[0.0, "y_rustle", -17.0], [0.5, "y_fwump", -10.0], [0.86, "y_latch", -13.0]] if opening else [[0.0, "y_latch", -14.0], [0.08, "y_rustle", -12.0], [0.84, "y_strap", -16.0]]


static func ease_of(_kind: String, opening: bool, x: float) -> float:
	return Fold.ease_of(opening, x)


static func toggle(_id: String, acts: Dictionary, u: float) -> void:
	Fold.show(acts["Body"], (acts["Body"] as MeshInstance3D).get_meta("stages"), u)
