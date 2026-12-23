# An ordinary man with a buzz cut (basics, RL #5): golden tan skin, broad high cheekbones, a broad soft nose with a low
# bridge, dark eyes, full lips closed in a friendly smile, black hair clipped to one short length. In profile: an upright
# round forehead, a short nose, a small round chin. Everything about him is the options below, on man_head.gd's men's head.
extends RefCounted

const H = preload("res://scripts/tall/basics/man_head.gd")

const NAME := "BasicBuzzAngel"
const LABEL := "Buzz Cut"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {
	"skin": "#e9cdad", "tan": "#bd8353", "lids": "#a5714c", "lips": "#a5594a", "lips_low": "#b76c5b", "blush": "#d07c58",
	"hair": "#2b2421", "hair_dark": "#120e0d", "hair_light": "#6f625a",
	"eyes": "#4a2e1b", "eyes_ring": "#170d07", "hazel": "#6e4524",
	"brows": "#1d1613", "lashes": "#0e0908", "stubble": "#3a2c25", "beard": "#2b2421",
}

const MAN := {
	"id": "man_angel_3", "pal": PALETTE, "skin_seen": false,
	"slope": -0.001, "dome": 0.011, "nose_out": -0.0075, "nose": 0.8, "nasion": 0.0022, "scoop": 0.0022, "tip": 0.0018, "tip_up": 0.001, "nose_l": -0.0025, "nose_w": 0.0018, "nose_x": 0.0034,
	"face_l": -0.003, "lips_out": 0.0022, "jaw": 0.075, "chin": -0.002, "jaw_drop": 0.004, "cheek": 0.003, "cheek_x": 0.0042, "age": 0.1, "contour": 0.35,
	"eye_w": 0.0238, "eye_up": 0.0076, "eye_lo": 0.0037, "eye_tilt": 0.0013, "eye_round": 0.66, "iris": 0.0106, "crease": 0.35,
	"brow_y": 0.0222, "brow_tilt": 0.0006, "brow_arch": 0.0004, "brow_w": 0.0058, "brow_w2": 0.0026, "brow_l": 0.0275,
	"m_xr": -0.0345, "m_yr": 0.0062, "m_xl": 0.0345, "m_yl": 0.0066, "m_y0": -0.003, "lip_up": 0.0062, "lip_low": 0.0082,
	"cheek_l": 0.0036, "cheek_r": 0.0036, "fold_l": 0.4, "fold_r": 0.4,
	"ear_k": 0.95, "ear_out": 0.0034, "hair": "buzz",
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
