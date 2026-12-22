# A women's head with golden dust drifting off her hair (basics, RL #5): warm brown skin, large dark kohl-lined eyes under
# strong brows, a fine straight nose, a calm closed smile; long loose black-brown hair over her shoulders and down her
# back, fine grains of gold light hanging round it and sinking away (motes.gd). All options of woman_head.gd.
extends RefCounted

const W = preload("res://scripts/tall/basics/woman_head.gd")
const MO = preload("res://scripts/tall/basics/motes.gd")

const NAME := "BasicDustAngel"
const LABEL := "Golden Dust"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {"skin": "#c8ab92"}

const LOOK := {
	"skin": "#c8ab92",
	"hair": "#6e5a50", "hair_dark": "#3c2f29", "hair_light": "#d8b294", "hair_tip": "#7a5c48",
	"eyes": "#5e3c22", "eyes_ring": "#170b05", "amber": "#96642e",
	"brows": "#2a1c16", "lashes": "#0a0504", "lids": "#8a6454",
	"lips": "#b97c78", "lips_dark": "#784442", "blush": "#cf8c74",
	"ears": 0, "style": "long",
	"eye": Vector2(0.0396, 0.0058), "eye_w": 0.0272, "lid_h": 0.0108, "lid_p": 0.66, "lid_lo": 0.0062, "lift": 0.0026, "iris": 0.015,
	"smile": 0.0044, "mouth_w": 0.0212, "cheeks": 0.0, "soft": 0.5, "face_w": 0.965, "jaw_w": 0.96, "face_l": 1.035, "chin": 0.0012,
	"nose": 0.72, "nose_w": 0.98, "bridge": 0.0024, "tip": -0.0008, "lip_up": 1.1, "lip_lo": 1.18,
	"brow_w": 0.0054, "brow_arch": 0.0056, "brow_len": 0.0276, "brow_k": 0.95, "brow_y": -0.0006,
	"shadow": 0.42, "liner": 0.5, "lip_k": 0.7, "blush_k": 0.14,
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "head":
		W.add(sk, NAME, LOOK, skin_hex)
		MO.attach(sk, "dust", W.roots(LOOK, 59, 1.62))


static func hull() -> PackedVector3Array:
	return W.hull(LOOK)


static func crown(_h) -> Node3D:
	return Node3D.new()


static func wings(_skin) -> Node3D:
	return Node3D.new()
