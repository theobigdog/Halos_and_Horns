# A basic women's head for the demons: sea-green skin, a sly sideways look out of bright amber slit-pupilled eyes, one brow up,
# a long fanged grin to one side, a sharp little nose, pointed ears; huge wild curls of dark wine red. All options of
# woman_head.gd; her horns are a separate slot.
extends RefCounted

const W = preload("res://scripts/tall/basics/woman_head.gd")

const NAME := "BasicWildDemon"
const LABEL := "Wild Curls"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {"skin": "#9dbbb4"}

const LOOK := {
	"skin": "#9dbbb4",
	"hair": "#865460", "hair_dark": "#3e2730", "hair_light": "#dca6a4", "hair_tip": "#a85a60",
	"eyes": "#f0a030", "eyes_ring": "#5a2408", "amber": "#fff08a", "white": "#f0ead0",
	"brows": "#4a2430", "lashes": "#100a10", "lids": "#5a7c84",
	"lips": "#8a4a68", "lips_dark": "#4c2038", "blush": "#7a9a9c", "freckle": "#5c8c88",
	"ears": 3, "ear_tip": 1.25, "ear_out": 1.0, "fangs": 0.0062, "style": "wild",
	"eye": Vector2(0.0394, 0.0056), "eye_w": 0.0264, "lid_h": 0.0082, "lid_p": 0.56, "lift": 0.0048, "pupil": 0.32, "gaze": Vector2(0.0034, 0.0002), "eye_glow": 0.35,
	"smile": 0.0026, "smirk": -0.0074, "mouth_w": 0.0252, "cheeks": 0.0, "soft": 0.35, "face_w": 0.96, "jaw_w": 0.94, "face_l": 1.02, "chin": 0.003,
	"nose": 0.56, "nose_w": 0.9, "ball": 0.86, "bridge": -0.0016, "tip": 0.0015, "brow_r": 0.0008, "lip_up": 0.9, "lip_lo": 1.0,
	"shadow": 0.55, "liner": 0.7, "brow_slant": 0.003, "brow_arch": 0.0074, "brow_cock": -0.0026, "brow_w": 0.0046,
	"lip_k": 0.75, "gloss": 0.45, "blush_k": 0.08, "freckles": 0.6, "back": Vector3(0.24, 0.36, 0.34),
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
