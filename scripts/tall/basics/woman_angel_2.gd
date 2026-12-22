# STUB (a copy of woman_angel_1.gd): not built yet.
# A basic women's head (Ted, Dec 22: ordinary faces that go with anything). An ordinary, friendly young woman: light brown
# skin, warm brown eyes, an easy smile, almost no makeup; dark wavy hair to just above her shoulders, tucked behind her left
# ear. All options of woman_head.gd; no costume, no crown.
extends RefCounted

const W = preload("res://scripts/tall/basics/woman_head.gd")

const NAME := "BasicPonyAngel"
const LABEL := "Blonde Ponytail"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {"skin": "#dfb89e"}

const LOOK := {
	"skin": "#dfb89e",
	"hair": "#725645", "hair_dark": "#412b20", "hair_light": "#d8ab84", "hair_tip": "#94694c",
	"eyes": "#8a5c34", "eyes_ring": "#22120a", "amber": "#b07a3c",
	"brows": "#4a2f20", "lashes": "#170c07", "lids": "#b98468",
	"lips": "#d08478", "lips_dark": "#984f46", "blush": "#e8907c",
	"ears": 1, "style": "waves",
	"smile": 0.0062, "mouth_w": 0.0226, "cheeks": 0.15, "soft": 0.9, "face_w": 0.97, "nose": 0.8, "nose_w": 1.06, "lip_up": 1.05, "lip_lo": 1.05,
	"lift": 0.0014, "shadow": 0.22, "liner": 0.1, "lip_k": 0.55, "blush_k": 0.16,
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "head":
		W.add(sk, NAME, LOOK, skin_hex)


static func hull() -> PackedVector3Array:
	return W.hull(LOOK)


static func crown(_h) -> Node3D:
	return Node3D.new()


static func wings(_skin) -> Node3D:
	return Node3D.new()
