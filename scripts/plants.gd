# What grows in the ground is scenery, not a disguise (Ted, Dec 2: "Anything growing from the ground should NOT be
# transformable/possessable by a demon... For anything potted (bushes, plants, flowers, etc), those should be props").
# These are "building" kinds (HollowBuildings.PLANTS), placed, turned and resized in Creative like the trees. Each one
# keeps the look it had as a prop (classic_props.gd, flora.gd, evil_flora.gd) and a cylinder you bump into, about its
# stems: you walk through the leaves of a big one. Old maps' prop pieces of these load as these (MapData.clean).
# Dec 6: the ordinary garden (flora_garden.gd) and heaven's (flora_divine.gd) list theirs the same way as the hell
# garden (GROWING: label, radius, height; "box" for a flat thing like a trellis, "hit" for a smaller cylinder).
extends RefCounted

const ClassicProps = preload("res://scripts/classic_props.gd")
const EvilFlora = preload("res://scripts/evil_flora.gd")
const FloraGarden = preload("res://scripts/flora_garden.gd")
const FloraDivine = preload("res://scripts/flora_divine.gd")

# kind -> [label, radius, height] (the old prop's collision shape)
const SPECS := {
	"bush": ["Bush", 0.72, 1.0],
	"bush_flowering": ["Flowering bush", 0.62, 0.86],
	"flowers_daisies": ["Daisies", 0.32, 0.4],
	"flowers_tulips": ["Tulips", 0.28, 0.5],
	"fern": ["Fern", 0.45, 0.55],
}
# Walked through, not bumped into (Ted, Dec 13: "All cindergrass and most hell garden varieties should not have hit
# boxes, things like trees and large bushes should still have hit boxes"): grasses, small plants and flowers. A
# GROWING entry says so with "walk": true; these three are the classic ones. Their shape is kept for Creative to
# click ("pick_only": on no layer in a game; editor.gd puts it back on layer 1 with pickable()).
const WALK := ["flowers_daisies", "flowers_tulips", "fern"]
const Brush = preload("res://scripts/brush.gd")
const KEEPS_BODY := ["flowers_bed_round"]   # (its rim and soil, 10 cm high, you step up on)


static func _book(kind: String) -> Dictionary:
	if EvilFlora.GROWING.has(kind):
		return EvilFlora.GROWING[kind]
	if FloraGarden.GROWING.has(kind):
		return FloraGarden.GROWING[kind]
	if FloraDivine.GROWING.has(kind):
		return FloraDivine.GROWING[kind]
	return {}


static func kinds() -> Array:
	return SPECS.keys() + EvilFlora.GROWING.keys() + FloraGarden.GROWING.keys() + FloraDivine.GROWING.keys()


static func has(kind: String) -> bool:
	return SPECS.has(kind) or not _book(kind).is_empty()


static func label(kind: String) -> String:
	if SPECS.has(kind):
		return SPECS[kind][0]
	return _book(kind)["label"]


static func _shape(kind: String) -> Vector2:
	if SPECS.has(kind):
		return Vector2(SPECS[kind][1], SPECS[kind][2])
	var e: Dictionary = _book(kind)
	return Vector2(e["radius"], e["height"])


static func size(kind: String) -> Vector3:
	var e := _book(kind)
	if e.has("box"):
		return e["box"]
	var s := _shape(kind)
	return Vector3(s.x * 2.0, s.y, s.x * 2.0)


# (Dec 20: everything here but the timber lattices and the little tree: brush.gd says how much it slows you)
static func walk_through(kind: String) -> bool:
	return (kind in WALK or bool(_book(kind).get("walk", false)) or Brush.DENSE.has(kind)) and not kind in KEEPS_BODY


# Creative: a walk-through plant's shape back on layer 1, so it can be clicked and selected.
static func pickable(n: Node) -> void:
	for b in n.find_children("*", "StaticBody3D", true, false):
		if (b as Node).has_meta("pick_only"):
			(b as StaticBody3D).collision_layer = 1


static func make(kind: String, look := 0) -> Node3D:   # (look: a flower's color, flower_colors.gd)
	var root := Node3D.new()
	root.name = "Plant"
	if not EvilFlora.make(kind, root) and not FloraGarden.make(kind, root, look) and not FloraDivine.make(kind, root, look):
		if kind == "flowers_daisies" or kind == "flowers_tulips":
			load("res://scripts/flora.gd").call(kind.trim_prefix("flowers_"), root, look)
		else:
			ClassicProps.make(kind, root)
	var s := _shape(kind)
	var e := _book(kind)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	if walk_through(kind):   # (nothing bumps into it in a game: no layer, no mask)
		body.collision_layer = 0
		body.collision_mask = 0
		body.set_meta("pick_only", true)
	if Brush.DENSE.has(kind):
		var full := CylinderShape3D.new()
		full.radius = s.x
		full.height = s.y
		var z := Brush.zone(Brush.DENSE[kind], full, Vector3.UP * s.y * 0.5, Vector3(s.x * 2.0, s.y, s.x * 2.0))
		if z != null:
			root.add_child(z)
	if e.has("boxes"):   # (several boxes: the rose arch's two sides, nothing under its top)
		for bx: Array in e["boxes"]:
			var bcs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = bx[1]
			bcs.shape = bs
			bcs.position = bx[0]
			body.add_child(bcs)
		root.add_child(body)
		return root
	var cs := CollisionShape3D.new()
	if e.has("box"):
		var bx := BoxShape3D.new()
		bx.size = e["box"]
		cs.shape = bx
		cs.position.y = (e["box"] as Vector3).y * 0.5
	else:
		var cyl := CylinderShape3D.new()
		cyl.radius = s.x * (0.75 if s.x > 0.4 else 0.9)
		cyl.height = s.y
		if e.has("hit"):
			cyl.radius = float(e["hit"][0])
			cyl.height = float(e["hit"][1])
		cs.shape = cyl
		cs.position.y = cyl.height * 0.5
	body.add_child(cs)
	root.add_child(body)
	return root
