# What grows in the ground is scenery, not a disguise (Ted, Dec 2: "Anything growing from the ground should NOT be
# transformable/possessable by a demon... For anything potted (bushes, plants, flowers, etc), those should be props").
# These are "building" kinds (HollowBuildings.PLANTS), placed, turned and resized in Creative like the trees. Each one
# keeps the look it had as a prop (classic_props.gd, flora.gd, evil_flora.gd) and a cylinder you bump into, about its
# stems: you walk through the leaves of a big one. Old maps' prop pieces of these load as these (MapData.clean).
extends RefCounted

const ClassicProps = preload("res://scripts/classic_props.gd")
const EvilFlora = preload("res://scripts/evil_flora.gd")

# kind -> [label, radius, height] (the old prop's collision shape)
const SPECS := {
	"bush": ["Bush", 0.72, 1.0],
	"bush_flowering": ["Flowering bush", 0.62, 0.86],
	"flowers_daisies": ["Daisies", 0.32, 0.4],
	"flowers_tulips": ["Tulips", 0.28, 0.5],
	"fern": ["Fern", 0.45, 0.55],
}


static func kinds() -> Array:
	return SPECS.keys() + EvilFlora.GROWING.keys()


static func has(kind: String) -> bool:
	return SPECS.has(kind) or EvilFlora.GROWING.has(kind)


static func label(kind: String) -> String:
	if SPECS.has(kind):
		return SPECS[kind][0]
	return EvilFlora.GROWING[kind]["label"]


static func _shape(kind: String) -> Vector2:
	if SPECS.has(kind):
		return Vector2(SPECS[kind][1], SPECS[kind][2])
	var e: Dictionary = EvilFlora.GROWING[kind]
	return Vector2(e["radius"], e["height"])


static func size(kind: String) -> Vector3:
	var s := _shape(kind)
	return Vector3(s.x * 2.0, s.y, s.x * 2.0)


static func make(kind: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Plant"
	if not EvilFlora.make(kind, root):
		ClassicProps.make(kind, root)
	var s := _shape(kind)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = s.x * (0.75 if s.x > 0.4 else 0.9)
	cyl.height = s.y
	cs.shape = cyl
	cs.position.y = s.y * 0.5
	body.add_child(cs)
	root.add_child(body)
	return root
