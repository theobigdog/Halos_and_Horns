# A basic women's head: an open, cheerful young woman, fair and freckled over a small turned-up nose, blue-green eyes, a
# round face and a wide smile showing her teeth; blonde hair drawn back into a ponytail, wisps loose at her temples. All
# options of woman_head.gd.
extends RefCounted

const W = preload("res://scripts/tall/basics/woman_head.gd")

const NAME := "BasicPonyAngel"
const LABEL := "Blonde Ponytail"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {"skin": "#e6d5ca"}

const LOOK := {
	"skin": "#e6d5ca",
	"hair": "#dcc8a4", "hair_dark": "#b09a78", "hair_light": "#fff4dc", "hair_tip": "#ecdfc0", "tie": "#8fb4cf",
	"eyes": "#6aa0a4", "eyes_ring": "#1f3a44", "amber": "#a9c4a0",
	"brows": "#8a6a48", "lashes": "#4a3020", "lids": "#d8b0a0", "freckle": "#b98460",
	"lips": "#dc9690", "lips_dark": "#a35c58", "blush": "#ee9f92",
	"ears": 3, "ear_out": 0.12, "style": "pony",
	"eye": Vector2(0.0405, 0.0052), "lid_h": 0.0106, "lid_p": 0.78, "lift": 0.0006, "iris": 0.0146,
	"smile": 0.0078, "open": 0.0052, "mouth_w": 0.0248, "cheeks": 0.7, "soft": 1.0, "face_w": 1.03, "jaw_w": 1.03, "face_l": 0.965, "chin": -0.0026,
	"nose": 0.24, "nose_w": 1.0, "ball": 0.96, "bridge": -0.0018, "tip": 0.0015, "fore": 0.003, "lip_up": 0.86, "lip_lo": 0.92,
	"brow_w": 0.0042, "brow_arch": 0.0048, "brow_slant": -0.0006, "brow_k": 0.8,
	"shadow": 0.14, "liner": 0.05, "lip_k": 0.5, "blush_k": 0.24, "freckles": 1.0,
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
