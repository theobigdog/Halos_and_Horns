# An ordinary demon guy (basics, RL #5): a handsome face in red skin, slightly pointed ears, amber eyes with slit pupils
# under a sharp brow, small fangs in a smirk, dark hair swept back off a widow's peak. His horns are the crown slot's.
# Everything about him is the options below, on man_head.gd's men's head.
extends RefCounted

const H = preload("res://scripts/tall/basics/man_head.gd")

const NAME := "BasicManDemon"
const LABEL := "Slicked-back Charmer"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {
	"skin": "#a23a30", "tan": "#8c2c26", "lids": "#571c1c", "lips": "#571a20", "lips_low": "#68232a", "blush": "#ab2c2c",
	"hair": "#2b1f24", "hair_dark": "#0e090b", "hair_light": "#8a6a72",
	"eyes": "#f0a51e", "eyes_ring": "#6a2c06", "hazel": "#ffd35a", "white": "#efe0c4",
	"brows": "#1b1013", "lashes": "#12080a", "mouth": "#3a0f10", "stubble": "#4a1a1a",
}

const MAN := {
	"id": "man_demon_1", "pal": PALETTE, "skin_seen": true,
	"slope": 0.006, "nose_out": 0.003, "nose": 1.3, "bump": 0.0056, "bump_y": 0.003, "nasion": -0.0008, "nose_l": 0.002, "tip_up": -0.0006, "chin": 0.0045, "chin_out": 0.004, "jaw_drop": 0.003,
	"jaw": 0.02, "ridge": 0.0022, "cheek": 0.0016, "hollow": 0.0014, "age": 0.16, "contour": 0.6,
	"eye_up": 0.0078, "eye_lo": 0.0042, "eye_tilt": 0.0017, "eye_round": 0.56, "slit": 1.0, "eye_glow": 0.35, "socket": 0.55, "lash": 1.15,
	"brow_y": 0.0196, "brow_tilt": 0.0034, "brow_arch": 0.0022, "brow_w": 0.0056, "brow_w2": 0.0018, "brow_l": 0.03, "brow_cock": 0.6,
	"m_xr": -0.03, "m_yr": 0.0006, "m_xl": 0.0365, "m_yl": 0.0094, "m_y0": -0.0028, "gap": 0.0018, "g0": 0.35, "g1": 0.95,
	"cheek_l": 0.0032, "cheek_r": 0.0006, "fold_l": 0.75, "fold_r": 0.25, "fang": 0.8,
	"ear": 0.85, "hair": "swept",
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
