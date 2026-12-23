# A demon with embers in his hair (basics, RL #5): dusky ash-plum skin, a leaner, longer face with stubble, orange eyes, wild
# black hair with a few strands alight at their tips; embers and thin dark smoke curl up off it (motes.gd). His horns are
# the crown slot's. His face is the options below, on man_head.gd's men's head.
extends RefCounted

const H = preload("res://scripts/tall/basics/man_head.gd")
const MO = preload("res://scripts/tall/basics/motes.gd")

const NAME := "BasicEmberDemon"
const LABEL := "Smoldering Mop"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {
	"skin": "#7d4a4c", "tan": "#6b3b3e", "lids": "#3f2027", "lips": "#43202a", "lips_low": "#532a33", "blush": "#8e4442",
	"hair": "#2a2325", "hair_dark": "#0b0809", "hair_light": "#7c6a68",
	"eyes": "#ff7a1c", "eyes_ring": "#5a1404", "hazel": "#ffc04a", "white": "#e8d6c0",
	"brows": "#151012", "lashes": "#0c0708", "mouth": "#260b0d", "stubble": "#1c1114", "beard": "#1f1719", "glow": "#ff8424",
}

const MAN := {
	"id": "ember_demon", "pal": PALETTE, "skin_seen": true,
	"slope": 0.003, "nose_l": 0.007, "face_l": 0.0085, "tip_up": -0.004, "nasion": 0.0022, "tip": 0.0008, "lips_out": -0.0008, "ear_lean": 0.6,
	"jaw": -0.05, "chin": -0.0025, "nose_out": 0.004, "chin_out": -0.003, "nose": 1.24, "bump": 0.0026, "bump_y": -0.008, "ridge": 0.0012, "cheek": 0.0022, "hollow": 0.0022, "age": 0.3, "contour": 0.8,
	"eye_up": 0.0074, "eye_lo": 0.0046, "eye_tilt": 0.001, "eye_round": 0.5, "slit": 0.85, "eye_glow": 0.6, "socket": 0.7, "lash": 1.2,
	"brow_y": 0.0188, "brow_tilt": 0.0022, "brow_arch": 0.0006, "brow_w": 0.007, "brow_w2": 0.0026, "brow_cock": -0.5,
	"m_xr": -0.036, "m_yr": 0.0074, "m_xl": 0.0305, "m_yl": 0.001, "m_y0": -0.0024, "gap": 0.0, "lip_up": 0.0044, "lip_low": 0.0066,
	"cheek_l": 0.0006, "cheek_r": 0.0026, "fold_l": 0.3, "fold_r": 0.7, "fang": 0.62,
	"ear": 0.8, "stubble": 0.75, "hair": "tousled", "hair_o": {"glow": 0.17},
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "head":
		H.add(sk, MAN, skin_hex)
		MO.attach(sk, "ember", H.roots(MAN, 34))


static func hull() -> PackedVector3Array:
	return H.hull(MAN)


static func crown(_h: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin: String) -> Node3D:
	return Node3D.new()
