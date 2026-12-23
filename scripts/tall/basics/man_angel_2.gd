# An ordinary older man (basics, RL #5): in his sixties, light olive skin, silver hair combed over from a side parting and gone
# back a little at the temples, a short salt-and-pepper beard, warm hazel eyes with the lines of a lot of smiling. In
# profile: a high forehead that leans back, a long nose with a soft bump, large ears. Everything about him is the
# options below, on man_head.gd's men's head.
extends RefCounted

const H = preload("res://scripts/tall/basics/man_head.gd")

const NAME := "BasicElderAngel"
const LABEL := "Silver Beard"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {
	"skin": "#eccfb4", "tan": "#c2875d", "lids": "#aa6f52", "lips": "#a85c4a", "lips_low": "#b66c5a", "blush": "#d27455",
	"hair": "#bbb3a7", "hair_dark": "#665f57", "hair_light": "#f0eadd",
	"eyes": "#6f7447", "eyes_ring": "#2f2a16", "hazel": "#a87a3c", "white": "#ebe2d6",
	"brows": "#6b6057", "lashes": "#2a1e17", "stubble": "#8f8372", "beard": "#ada290",
}

const MAN := {
	"id": "man_angel_2", "pal": PALETTE, "skin_seen": false,
	"slope": 0.0065, "dome": 0.002, "nose": 1.12, "bump": 0.0019, "nose_l": 0.0035, "tip_up": -0.0016, "tip": 0.0012, "nasion": 0.001, "face_l": 0.0035,
	"jaw": -0.01, "chin": 0.0015, "ridge": 0.0016, "cheek": 0.001, "hollow": 0.0012, "jowl": 0.0012, "age": 1.0, "sun": 0.35, "contour": 0.45,
	"eye_w": 0.0228, "eye_up": 0.0078, "eye_lo": 0.0041, "eye_tilt": -0.0013, "eye_round": 0.7, "socket": 0.12,
	"brow_y": 0.0205, "brow_tilt": -0.0016, "brow_arch": 0.0016, "brow_w": 0.0074, "brow_w2": 0.0034,
	"m_xr": -0.0325, "m_yr": 0.0052, "m_xl": 0.0325, "m_yl": 0.0056, "m_y0": -0.0024, "lip_up": 0.0038, "lip_low": 0.006,
	"cheek_l": 0.0026, "cheek_r": 0.0026, "fold_l": 0.95, "fold_r": 0.95,
	"ear_k": 1.13, "ear_out": 0.0022, "ear_y": -0.003,
	"beard": 0.0062, "beard_full": 0.72, "beard_soft": 1.0, "beard_salt": 0.55, "hair": "silver",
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
