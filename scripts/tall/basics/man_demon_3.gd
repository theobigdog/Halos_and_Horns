# An ordinary demon guy with long locs (basics, RL #5): deep garnet-brown skin, golden eyes, full lips in an easy half smile, a
# short goatee; his locs run back from his forehead into a cord at the nape and hang down his back, a few with metal cuffs
# (man_locs.gd). In profile: a tall round forehead, a broad straight nose, full lips, a strong chin, long pointed ears. His horns are
# the crown slot's. Everything about him is the options below, on man_head.gd's men's head.
extends RefCounted

const H = preload("res://scripts/tall/basics/man_head.gd")

const NAME := "BasicLocsDemon"
const LABEL := "Tied-back Locs"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {
	"skin": "#6e352b", "tan": "#602b23", "lids": "#4e211d", "lips": "#743636", "lips_low": "#964e49", "blush": "#944434",
	"hair": "#3a2622", "hair_dark": "#120a09", "hair_light": "#a07058",
	"eyes": "#f2b93a", "eyes_ring": "#5a2a08", "hazel": "#ffe07a", "white": "#efe2cc",
	"brows": "#1a0d0b", "lashes": "#0e0606", "mouth": "#320f0f", "stubble": "#24100d", "beard": "#2c1916", "metal": "#d0a24c", "tie": "#93602c",
}

const MAN := {
	"id": "man_demon_3", "pal": PALETTE, "skin_seen": true,
	"slope": -0.002, "dome": 0.005, "nose": 1.0, "nasion": -0.0006, "nose_w": 0.0022, "nose_x": 0.0032, "tip": 0.002, "nose_l": 0.001, "face_l": 0.003,
	"lips_out": 0.0052, "jaw": 0.01, "chin": 0.003, "chin_out": 0.0016, "cheek": 0.0026, "cheek_x": 0.0014, "hollow": 0.001, "age": 0.1, "sun": 0.1, "contour": 0.4,
	"eye_w": 0.0242, "eye_up": 0.0084, "eye_lo": 0.0042, "eye_tilt": 0.0016, "eye_round": 0.58, "slit": 0.9, "eye_glow": 0.35, "socket": 0.25, "lash": 1.2,
	"brow_y": 0.0212, "brow_tilt": 0.0018, "brow_arch": 0.0022, "brow_w": 0.0056, "brow_w2": 0.002, "brow_l": 0.029, "brow_cock": 0.3,
	"m_xr": -0.0335, "m_yr": 0.0062, "m_xl": 0.033, "m_yl": 0.0036, "m_y0": -0.0028, "lip_up": 0.0068, "lip_low": 0.009,
	"cheek_l": 0.0016, "cheek_r": 0.0028, "fold_l": 0.3, "fold_r": 0.5, "fang": 0.5,
	"ear": 1.0, "beard": 0.0036, "beard_strap": 0.0, "beard_soft": 0.8, "hair": "locs",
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
