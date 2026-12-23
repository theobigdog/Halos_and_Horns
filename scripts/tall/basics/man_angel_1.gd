# An ordinary, friendly young man (basics, RL #5): warm tan skin, short textured brown hair, green eyes, an easy smile. No
# costume, no crown of his own. Everything about him is the options below, on man_head.gd's men's head.
extends RefCounted

const H = preload("res://scripts/tall/basics/man_head.gd")

const NAME := "BasicManAngel"
const LABEL := "Brown Crop"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {"skin": "#e7c6ab", "tan": "#b97c54", "lids": "#9c6549", "lips": "#96493d", "lips_low": "#a55649", "blush": "#cc7558",
	"hair": "#58392a", "hair_dark": "#22140d", "hair_light": "#ab8258", "eyes": "#7d8a4c", "eyes_ring": "#2c2f16", "hazel": "#a07434"}

const MAN := {
	"id": "man_angel_1", "pal": PALETTE, "skin_seen": false,
	"slope": 0.001, "nose_out": -0.002, "nose": 0.98, "scoop": 0.0032, "tip_up": 0.004, "nose_l": -0.001, "face_l": -0.0015, "chin": 0.001, "jaw": -0.005, "ear_k": 0.96, "ear_out": 0.0014,
	"age": 0.12, "brow_y": 0.0214, "brow_arch": 0.0014,
	"m_xr": -0.0325, "m_yr": 0.0052, "m_xl": 0.0335, "m_yl": 0.006, "m_y0": -0.0026, "gap": 0.0052, "g0": 0.1, "g1": 0.92,
	"cheek_l": 0.0026, "cheek_r": 0.0024, "fold_l": 0.42, "fold_r": 0.38,
	"hair": "crop",
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "head":
		H.add(sk, MAN, skin_hex)


static func hull() -> PackedVector3Array:
	return H.hull(MAN)


static func crown(_h: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin: String) -> Node3D:
	return Node3D.new()
