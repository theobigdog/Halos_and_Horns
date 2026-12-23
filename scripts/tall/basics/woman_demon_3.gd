# A basic women's head for the demons: violet skin, cool pale eyes with slit pupils, sharp straight brows, a level, sure look, a
# strong jaw and a small set mouth with fangs, pointed ears; silver hair in a high ponytail, her right side cut close with a
# razored line. All options of woman_head.gd; her horns are a separate slot.
extends RefCounted

const W = preload("res://scripts/tall/basics/woman_head.gd")

const NAME := "BasicPonyDemon"
const LABEL := "High Ponytail"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {"skin": "#b9adc6"}

const LOOK := {
	"skin": "#b9adc6",
	"hair": "#bfbac8", "hair_dark": "#7c758a", "hair_light": "#f2eefa", "hair_tip": "#d6d0e0", "tie": "#4a3a58",
	"eyes": "#a8d8d0", "eyes_ring": "#2c4a5c", "amber": "#e8fff0", "white": "#f0ecee",
	"brows": "#3c3048", "lashes": "#0e0814", "lids": "#7c5e94",
	"lips": "#8c5a86", "lips_dark": "#4c2a50", "blush": "#b688bc",
	"ears": 3, "ear_tip": 0.62, "ear_out": 0.42, "fangs": 0.0044, "style": "undercut",
	"eye": Vector2(0.0402, 0.0056), "eye_w": 0.0256, "lid_h": 0.0084, "lid_p": 0.52, "lift": 0.0036, "pupil": 0.34, "eye_glow": 0.2, "iris": 0.0138,
	"smile": 0.0034, "smirk": 0.0018, "mouth_w": 0.0212, "cheeks": 0.0, "soft": 0.3, "face_w": 1.0, "jaw_w": 1.06, "face_l": 1.0, "chin": 0.004,
	"nose": 0.58, "nose_w": 0.96, "bridge": 0.0028, "tip": -0.0006, "brow_r": 0.0018, "fore": -0.002, "lip_up": 1.0, "lip_lo": 1.12,
	"shadow": 0.6, "liner": 0.8, "brow_slant": 0.0036, "brow_arch": 0.0046, "brow_w": 0.005, "brow_len": 0.0276, "brow_y": -0.0012,
	"lip_k": 0.8, "gloss": 0.35, "blush_k": 0.12, "back": Vector3(0.34, 0.28, 0.4),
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
