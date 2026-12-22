# A basic women's head (Ted, Dec 22: ordinary faces that go with anything). An ordinary, friendly young woman: light olive
# skin, warm brown eyes, a straight nose with a soft arch, an easy smile, almost no makeup; brown wavy hair to just above
# her shoulders, tucked behind her left ear. All options of woman_head.gd; no costume, no crown.
extends RefCounted

const W = preload("res://scripts/tall/basics/woman_head.gd")

const NAME := "BasicWomanAngel"
const LABEL := "Wavy Hair"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {"skin": "#d6bfa9"}

const LOOK := {
	"skin": "#d6bfa9",
	"hair": "#86695a", "hair_dark": "#4c352a", "hair_light": "#dcb492", "hair_tip": "#9a7256",
	"eyes": "#8a5c34", "eyes_ring": "#22120a", "amber": "#b07a3c",
	"brows": "#4a3024", "lashes": "#170c07", "lids": "#bd9680",
	"lips": "#cf9088", "lips_dark": "#955850", "blush": "#dd9c8a",
	"ears": 1, "style": "waves",
	"smile": 0.0062, "mouth_w": 0.0226, "cheeks": 0.15, "soft": 0.9, "face_w": 0.97, "nose": 0.48, "nose_w": 1.02, "bridge": 0.0008, "lip_up": 1.05, "lip_lo": 1.05,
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
