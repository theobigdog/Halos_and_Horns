# An ordinary demon bruiser (basics, RL #5): bald, terracotta skin, a heavy brow, a wide jaw on a thick neck, a nose that has
# been broken once, an old scar through one brow, and two small tusks out of an underbite, one of them chipped. He looks like
# trouble and is pleased to see you. In profile: a low forehead that leans back, the brow over it all, the jaw in front.
# His horns are the crown slot's. Everything about him is the options below, on man_head.gd's men's head.
extends RefCounted

const H = preload("res://scripts/tall/basics/man_head.gd")

const NAME := "BasicBruiserDemon"
const LABEL := "Bald Bruiser"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {
	"skin": "#b5593c", "tan": "#9d472e", "lids": "#6d2b20", "lips": "#79322a", "lips_low": "#8d4034", "blush": "#c04a34",
	"hair": "#2b1a16", "hair_dark": "#120908", "hair_light": "#80584a",
	"eyes": "#e8b02a", "eyes_ring": "#5e2c08", "hazel": "#ffdc6a", "white": "#efe0c4",
	"brows": "#2a1410", "lashes": "#170a08", "mouth": "#3a1410", "stubble": "#5a2a20", "beard": "#3a1c16", "teeth": "#f0e2c2",
}

const MAN := {
	"id": "man_demon_2", "pal": PALETTE, "skin_seen": true,
	"slope": 0.008, "dome": 0.004, "ridge": 0.012, "nasion": 0.003, "nose_out": -0.0045, "nose": 0.9, "bump": 0.003, "bump_y": 0.002, "crook": 0.006, "nose_w": 0.002, "nose_x": 0.0036, "tip": 0.0014, "nose_l": -0.0015,
	"jaw": 0.17, "jaw_drop": 0.009, "chin": 0.0075, "chin_out": 0.008, "lip_lo_out": 0.0032, "cheek": 0.002, "cheek_x": 0.0015, "jowl": 0.002, "neck": 0.014, "knobs": 1.0,
	"age": 0.4, "contour": 0.7,
	"eye_w": 0.0222, "eye_up": 0.007, "eye_lo": 0.0044, "eye_tilt": 0.0006, "eye_round": 0.5, "iris": 0.0102, "slit": 0.8, "eye_glow": 0.3, "socket": 0.5, "lash": 1.0,
	"brow_y": 0.0172, "brow_tilt": 0.0014, "brow_arch": 0.0004, "brow_w": 0.0082, "brow_w2": 0.0042, "brow_l": 0.029, "brow_cock": 0.75,
	"m_xr": -0.0365, "m_yr": 0.0044, "m_xl": 0.0385, "m_yl": 0.0074, "m_y0": -0.0014, "lip_up": 0.004, "lip_low": 0.0078,
	"cheek_l": 0.0034, "cheek_r": 0.0022, "fold_l": 0.7, "fold_r": 0.5, "tusk": 1.0, "scar": 1.0,
	"ear": 0.5, "ear_k": 0.86, "ear_out": 0.003, "ear_y": -0.002, "hair": "bald",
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
