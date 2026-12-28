# The factory map's things to be (Dec 26 2026): a stack of finished halos on a post, a shipping box with two of them in straw, a raw
# casting that hasn't been trimmed yet, and the lockers the shift hangs its wings in. Laid out as acre_props.gd; a halo's section is halo_works_things.gd's. None of them glows: a
# halo that glows is somebody's.
extends RefCounted

# id: [label, size (a round one: across, height, across), round?, its palette sections]
const SPECS := {
	"halo_stack": ["Stack of halos", Vector3(0.6, 0.55, 0.6), true, ["Factory", "Decorations"]],
	"halo_box": ["Box of halos", Vector3(0.6, 0.46, 0.435), false, ["Factory", "Decorations"]],
	"halo_blank": ["Raw halo casting", Vector3(0.8, 0.22, 0.8), true, ["Factory", "Decorations"]],
	"halo_locker": ["Factory lockers", Vector3(0.78, 1.86, 0.48), false, ["Factory", "Furniture"]],
}


static func has(t: String) -> bool:
	return SPECS.has(t)


static func cats(id: String) -> Array:
	return (SPECS[id][3] as Array).duplicate() if SPECS.has(id) else []


static func types() -> Dictionary:
	var out := {}
	for id: String in SPECS:
		var s: Vector3 = SPECS[id][1]
		var k := pow(s.x * s.y * s.z, 1.0 / 3.0)   # (health, speed and weight as every model prop's: prop_library.gd _by_size)
		out[id] = {"label": SPECS[id][0], "cat": "Decorations", "hp": int(clampf(20.0 + 100.0 * k, 30.0, 220.0)),
				"speed": snappedf(clampf(8.2 - 3.0 * k, 4.0, 8.0), 0.1), "mass": snappedf(clampf(2.3 * k, 0.3, 4.0), 0.1)}
		out[id].merge({"shape": "cylinder", "radius": s.x * 0.5, "height": s.y} if SPECS[id][2] else {"shape": "box", "size": s})
	return out


# (Their shapes, and all those are drawn with, are read as the first one is built: this file is read before the menu.)
static func make(id: String) -> Node3D:
	return load("res://scripts/halo_works_props_shapes.gd").make(id)
