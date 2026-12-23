# An ordinary man with light coming off him (basics, RL #5): deep brown skin, short black coils over faded sides, warm
# brown eyes, a broad kind smile; soft gold-white motes and a few tiny feathers of light drift up off his hair and from
# beside his shoulders (motes.gd). His face is the options below, on man_head.gd's men's head.
extends RefCounted

const H = preload("res://scripts/tall/basics/man_head.gd")
const MO = preload("res://scripts/tall/basics/motes.gd")

const NAME := "BasicGlowAngel"
const LABEL := "Drifting Light"
const ROLE := "angel"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {
	"skin": "#b9977f", "tan": "#6b4029", "lids": "#54301f", "lips": "#5f2f24", "lips_low": "#7c4236", "blush": "#8e4a34",
	"hair": "#2c211d", "hair_dark": "#0d0908", "hair_light": "#8d7058",
	"eyes": "#6a3f1e", "eyes_ring": "#1e0f07", "hazel": "#8a5526", "brows": "#160e0b", "lashes": "#0a0605", "mouth": "#35130f",
	"stubble": "#22150f", "beard": "#231813",
}

const MAN := {
	"id": "glow_angel", "pal": PALETTE, "skin_seen": false,
	"slope": -0.003, "dome": 0.01, "nose_out": -0.0045, "nose": 0.86, "nose_w": 0.0024, "nose_x": 0.0026, "tip": 0.0022, "nasion": 0.0012, "lips_out": 0.0074, "chin": -0.001, "chin_out": -0.001,
	"jaw": -0.02, "cheek": 0.0018, "age": 0.1, "sun": 0.1, "contour": 0.2, "ear_k": 0.9,
	"eye_up": 0.0093, "eye_lo": 0.0043, "eye_round": 0.58, "brow_y": 0.0218, "brow_w": 0.0056, "brow_arch": 0.0018,
	"m_xr": -0.0345, "m_yr": 0.0056, "m_xl": 0.0345, "m_yl": 0.0058, "m_y0": -0.003, "gap": 0.0, "lip_up": 0.0066, "lip_low": 0.0088,
	"cheek_l": 0.0024, "cheek_r": 0.0024, "fold_l": 0.35, "fold_r": 0.35,
	"hair": "coils",
}


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	if slot == "head":
		H.add(sk, MAN, skin_hex)
		var pts := MO.shoulders(9)
		pts.append_array(H.roots(MAN, 21))
		MO.attach(sk, "light", pts)


static func hull() -> PackedVector3Array:
	return H.hull(MAN)


static func crown(_h: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin: String) -> Node3D:
	return Node3D.new()
