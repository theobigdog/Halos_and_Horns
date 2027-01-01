# A basic women's head for the demons (Ted, Dec 22: ordinary faces that go with anything). An ordinary demon woman: dusky
# rose skin, golden slit-pupilled eyes a little narrowed, brows angled down to her nose, small fangs over a half smile,
# pointed ears through a black bob cut in layers, long at her jaw and short over her nape, with a straight fringe. All options
# of woman_head.gd; her horns are a separate slot.
extends RefCounted

const W = preload("res://scripts/tall/basics/woman_head.gd")

const NAME := "BasicWomanDemon"
const LABEL := "Simple Bob"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {"skin": "#d3adae"}

const LOOK := {
	"skin": "#d3adae",
	"hair": "#6c6070", "hair_dark": "#3a323e", "hair_light": "#cabfd6", "hair_tip": "#6c6070",
	"eyes": "#e0a020", "eyes_ring": "#5a2c08", "amber": "#ffe07a", "white": "#efe3cc",
	"brows": "#3a2028", "lashes": "#0c0508", "lids": "#98606e",
	"lips": "#ad4a5c", "lips_dark": "#6a1e30", "blush": "#d87c84",
	"ears": 3, "ear_tip": 0.7, "ear_out": 0.62, "ear_away": 0.02, "fangs": 0.0048, "style": "bob",
	"smile": 0.0022, "smirk": 0.0058, "mouth_w": 0.0222, "nose": 0.42, "nose_w": 0.94, "soft": 0.55, "face_w": 0.975, "jaw_w": 0.97, "lip_lo": 1.08,
	"lift": 0.0042, "lid_h": 0.0086, "lid_p": 0.58, "pupil": 0.36, "gaze": Vector2(0.0012, 0.0), "eye_glow": 0.3,
	"shadow": 0.62, "liner": 0.75, "brow_slant": 0.0026, "brow_arch": 0.0062, "brow_cock": 0.0012, "brow_w": 0.0042,
	"lip_k": 0.8, "gloss": 0.5, "blush_k": 0.12, "back": Vector3(0.4, 0.31, 0.31),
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
