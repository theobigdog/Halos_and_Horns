# A women's head whose hair burns at its ends (basics, RL #5): ash-gray skin, orange eyes, full dark lips, a round soft face with
# a knowing smile, fangs, pointed ears; shaggy dark hair to her shoulders, every lock going from red to orange to yellow at its
# point, small tongues of fire and embers rising off the ends only (motes.gd). All options of woman_head.gd.
extends RefCounted

const W = preload("res://scripts/tall/basics/woman_head.gd")
const MO = preload("res://scripts/tall/basics/motes.gd")

const NAME := "BasicBurnDemon"
const LABEL := "Burning Ends"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {"skin": "#a79b97"}

const LOOK := {
	"skin": "#a79b97",
	"hair": "#604c4a", "hair_dark": "#322423", "hair_light": "#bd9486", "hair_tip": "#c0502c",
	"burn_a": "#ff7a30", "burn_b": "#ffe08a",
	"eyes": "#ff8a2a", "eyes_ring": "#6a1c06", "amber": "#ffe27a", "white": "#efe2d0",
	"brows": "#2a1c1c", "lashes": "#0a0505", "lids": "#5c4448",
	"lips": "#7c3a3c", "lips_dark": "#401618", "blush": "#b0705e",
	"ears": 3, "ear_tip": 1.0, "ear_out": 0.75, "fangs": 0.0046, "style": "shag",
	"eye": Vector2(0.0404, 0.005), "eye_w": 0.0262, "lid_h": 0.0096, "lid_p": 0.66, "lift": 0.003, "pupil": 0.4, "eye_glow": 0.55, "iris": 0.0146,
	"smile": 0.0052, "smirk": 0.002, "mouth_w": 0.0226, "cheeks": 0.55, "soft": 0.95, "face_w": 1.03, "jaw_w": 1.0, "face_l": 0.975, "chin": -0.0004,
	"nose": 0.28, "nose_w": 1.12, "ball": 1.08, "bridge": 0.0, "tip": 0.0006, "fore": 0.002, "lip_up": 1.22, "lip_lo": 1.26,
	"shadow": 0.6, "liner": 0.5, "brow_slant": 0.0014, "brow_arch": 0.0068, "brow_w": 0.0046,
	"lip_k": 0.85, "gloss": 0.4, "blush_k": 0.14, "back": Vector3(0.36, 0.29, 0.28),
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "head":
		W.add(sk, NAME, LOOK, skin_hex)
		MO.attach(sk, "tips", W.ends(LOOK))


static func hull() -> PackedVector3Array:
	return W.hull(LOOK)


static func crown(_h) -> Node3D:
	return Node3D.new()


static func wings(_skin) -> Node3D:
	return Node3D.new()
