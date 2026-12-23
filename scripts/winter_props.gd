# STAND-IN (Dec 23 2026): plain boxes until the real presents and sled are built (winter_shapes.gd). Laid out as sports_props.gd; the
# names and functions below are what prop_library.gd, palette_cats.gd and test_faces.gd already call: keep them.
extends RefCounted

# id: [label, size, its palette sections]   (nothing under about 0.15 m2 seen from the side: prop_library.gd SMALL)
const SPECS := {
	"winter_present_box": ["Present (red, gold ribbon)", Vector3(0.62, 0.66, 0.62), ["Decorations", "Party"]],
	"winter_present_tall": ["Present (tall, green)", Vector3(0.44, 0.94, 0.44), ["Decorations", "Party"]],
	"winter_present_flat": ["Present (flat, blue)", Vector3(0.9, 0.36, 0.64), ["Decorations", "Party"]],
	"winter_present_round": ["Present (round hatbox)", Vector3(0.62, 0.5, 0.62), ["Decorations", "Party"]],
	"winter_sled": ["Wooden sled", Vector3(0.62, 0.46, 1.36), ["Decorations", "Playground"]],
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
	return out


static func make(id: String) -> Node3D:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.name = "Standin"
	var bm := BoxMesh.new()
	bm.size = SPECS[id][1]
	mi.mesh = bm
	mi.position.y = bm.size.y * 0.5
	root.add_child(mi)
	return root
