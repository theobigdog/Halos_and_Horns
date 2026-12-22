# A basic women's head: a warm, confident woman with deep brown skin, dark brown eyes, high cheekbones, full lips and a broad
# soft nose, smiling; her natural curls in a full round shape of real ringlets. All options of woman_head.gd.
extends RefCounted

const W = preload("res://scripts/tall/basics/woman_head.gd")

const NAME := "BasicCurlsAngel"
const LABEL := "Natural Curls"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {"skin": "#a5836c"}

const LOOK := {
	"skin": "#a5836c",
	"hair": "#6a564c", "hair_dark": "#30221d", "hair_light": "#c9a488", "hair_tip": "#6e5648",
	"eyes": "#6b4428", "eyes_ring": "#1a0d07", "amber": "#99683a", "white": "#ece4da",
	"brows": "#2a1a14", "lashes": "#0c0605", "lids": "#7a5442",
	"lips": "#a8686a", "lips_dark": "#5e3034", "blush": "#c27860",
	"ears": 0, "style": "curls",
	"eye": Vector2(0.0408, 0.0052), "eye_w": 0.0264, "lid_h": 0.0104, "lid_p": 0.72, "lift": 0.0022, "iris": 0.0146,
	"smile": 0.0066, "open": 0.0024, "mouth_w": 0.0246, "cheeks": 0.25, "soft": 0.62, "face_w": 1.0, "jaw_w": 0.98, "face_l": 1.0, "chin": 0.0008,
	"nose": 0.32, "nose_w": 1.26, "ball": 1.16, "bridge": -0.001, "fore": 0.003, "lip_up": 1.32, "lip_lo": 1.34,
	"brow_w": 0.0048, "brow_arch": 0.006, "brow_k": 0.95,
	"shadow": 0.4, "liner": 0.35, "lip_k": 0.85, "gloss": 0.42, "blush_k": 0.2, "contour": 1.0, "back": Vector3(0.45, 0.34, 0.28),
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
