# STUB (a copy of woman_demon_1.gd): not built yet.
# A basic women's head for the demons (Ted, Dec 22: ordinary faces that go with anything). An ordinary demon woman: dusky
# rose-red skin, golden slit-pupilled eyes a little narrowed, brows angled down to her nose, small fangs over a half smile,
# pointed ears through a sleek black bob with a straight fringe. All options of woman_head.gd; her horns are a separate slot.
extends RefCounted

const W = preload("res://scripts/tall/basics/woman_head.gd")

const NAME := "BasicPonyDemon"
const LABEL := "High Ponytail"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const PALETTE := {"skin": "#cb8d90"}

const LOOK := {
	"skin": "#cb8d90",
	"hair": "#5a505e", "hair_dark": "#342c38", "hair_light": "#b4aac0", "hair_tip": "#5a505e",
	"eyes": "#e0a020", "eyes_ring": "#5a2c08", "amber": "#ffe07a", "white": "#efe3cc",
	"brows": "#3a2028", "lashes": "#0c0508", "lids": "#8c4a5c",
	"lips": "#a83a50", "lips_dark": "#6a1a2c", "blush": "#d8606c",
	"ears": 3, "ear_tip": 1.0, "ear_out": 0.9, "fangs": 0.0048, "style": "bob",
	"smile": 0.0022, "smirk": 0.0058, "mouth_w": 0.0222, "nose": 0.84, "nose_w": 0.94, "soft": 0.55, "face_w": 0.975, "jaw_w": 0.97, "lip_lo": 1.08,
	"lift": 0.0042, "lid_h": 0.0086, "lid_p": 0.58, "pupil": 0.36, "gaze": Vector2(0.0012, 0.0), "eye_glow": 0.3,
	"shadow": 0.62, "liner": 0.75, "brow_slant": 0.0026, "brow_arch": 0.0062, "brow_cock": 0.0012, "brow_w": 0.0042,
	"lip_k": 0.8, "gloss": 0.5, "blush_k": 0.12,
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
