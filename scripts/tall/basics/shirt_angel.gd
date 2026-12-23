# A sky-and-white striped shirt for any angel, worn open over a white T-shirt with a small gold sun in a ring of light: a folded point
# collar, sleeves rolled to the elbow, gold buttons down one edge and buttonholes down the other, a chest pocket. Plain white wings.
# A basic (fronts.gd builds it, on whichever body the head brings): a new version is a copy of this file with other LOOK
# options (fronts.gd's SHIRT lists them all).
extends RefCounted

const Fronts = preload("res://scripts/tall/basics/fronts.gd")
const AB = preload("res://scripts/tall/starter/angel_body.gd")

const NAME := "ShirtAngel"
const LABEL := "Open striped shirt"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const LOOK := {
	"cut": "shirt",
	"cloth": "#f7f5ee",
	"stitch": "#7fa6cc",
	"paint": {"weave_kind": 1, "weave_p": 0.0267, "col2": "#86b8e4", "col3": "#4f86c0", "yoke_y": Vector2(1.806, 1.776), "arm_x": 0.205},
	"tee": "#fdfaf2",
	"print": "sun",
	"print_at": [0.0, 1.635, 0.062],
	"print_cols": ["#d9982a", "#f0bd4c", "#fff3c4"],
	"button": "#dfa93e",
	"hole": "#d9982a",
	"plain": "#6ea6da",
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "upper":
		Fronts.top(sk, NAME + "_", skin_hex if skin_hex != "" else "#f0c8a8", LOOK)


static func hull() -> PackedVector3Array:
	return PackedVector3Array()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return AB.wings({"white": "#fdfcf8", "cream": "#f3ede0", "shade": "#d3d8e4", "edge": "#efe3c4", "tip_k": 0.0})
