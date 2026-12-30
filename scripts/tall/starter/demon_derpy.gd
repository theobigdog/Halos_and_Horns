# The Derpy Brawler (v0.15, Dec 17; from a picture in the owner-only set's notes, the Brawler drawn derpy): an unlock
# set on the demons' starter body (demon_body.gd, DB: TALL_FIGURE "demon_starter", so every piece goes with any starter
# set's), NOT one of the starters handed out at the start. The Brawler's gear (demon_brawler.gd, DBR: the crossed
# harness, the spiked shoulder pad and bracers, the studded kilt, the boots), with:
#   - a darker crimson skin and a small red mohawk (DBR's crest, lower) over shaved sides;
#   - a face that hasn't quite worked out what just hit it (DB's shader, `derp`): crossed eyes, his left wide open and
#     staring with a big iris, his right small and heavy-lidded; his right brow hitched right up; a tongue poking out
#     between two snaggle fangs, one down over his lip and one up from below; plasters crossed on his forehead and
#     another on his cheek;
#   - his wings: the Brawler's, a shade darker.
# Lava ram horns go with it in the Wardrobe (horn_crowns.gd "horns_lava_ram"; a crown of their own, not this set's).
# Model space at rest (tall_kit.gd), skinned by K's Bag.
extends RefCounted

const K = preload("res://scripts/tall/tall_kit.gd")
const DB = preload("res://scripts/tall/starter/demon_body.gd")
const DBR = preload("res://scripts/tall/starter/demon_brawler.gd")

const NAME := "DemonDerpy"
const LABEL := "Bumbling Brawler"
const ROLE := "demon"
const CROWN := ""
const CROWN_LABEL := ""
const OUTFIT := 1
const PALETTE := {
	"skin": "#8e1c22",
	"hair": "#d8261c", "hair_dark": "#5a0806", "hair_light": "#ff8a5a",
	"eye": "#ffc21c", "brow": "#2a0806", "paint": "#1c0a0a",
}

static var _cache := {}


static func mat(skin_hex: String, opts := {}) -> ShaderMaterial:
	var o := opts.duplicate()
	o["stubble"] = 1.0
	o["derp"] = 1.0
	return DB.material(PALETTE, skin_hex, OUTFIT, o)


static func add(sk: Skeleton3D, slot: String, _role: String, skin_hex: String) -> void:
	match slot:
		"head":
			K.put(sk, "DDerpy_Head", _head_mesh(), mat(skin_hex))
			K.put(sk, "DDerpy_Neck", DB.neck_mesh(), mat(skin_hex, {"no_shadows": true}))
		"upper":
			K.put(sk, "DDerpy_Body", DB.upper_body_mesh(), mat(skin_hex))
			K.put(sk, "DDerpy_Gear", DBR._gear_mesh(), mat(skin_hex))
		"lower":
			K.put(sk, "DDerpy_Legs", DBR._legs_mesh(), mat(skin_hex))


static func hull() -> PackedVector3Array:
	return DB.skull_hull()


static func crown(_hull: PackedVector3Array) -> Node3D:
	return Node3D.new()


static func wings(_skin := "") -> Node3D:
	return DB.wings(Color("#480a0e"), Color("#160304"), Color("#280406"), Color("#ff3a1c"))


# ---------------- the head: DB's, a small mohawk, the snaggle fangs and the tongue ----------------

static func _head_mesh() -> ArrayMesh:
	if _cache.has("head"):
		return _cache["head"]
	var b := K.Bag.new()
	DB.head(b, true)
	DBR.crest(b, 0.62)
	# a snaggle fang up from his lower lip on his right (DB's own fang hangs over the lip on his left)
	var fx := -0.0105
	var bot := DB.surface_at(fx, DB.smirk_y(fx) - 0.0035)
	b.group()
	b.paint(Color(1, 1, 1, 1), DB.P_TOOTH)
	DB.blob_fixed(b, Vector3(bot.x, bot.y + 0.003, bot.z - 0.0004), 5, 8, func(d: Vector3) -> Vector3:
		var t := clampf(d.y * 0.5 + 0.5, 0.0, 1.0)
		var w := lerpf(1.0, 0.25, smoothstep(0.2, 1.0, t))
		return Vector3(d.x * 0.0026 * w, d.y * 0.0038, d.z * 0.002 * w))
	# the tongue: out of the middle of his mouth, a little to his left, lolling down over his lower lip (COLOR.g 0 tells
	# DB's shader it is the tongue, not a tooth)
	var tx := 0.0035
	var top := DB.surface_at(tx, DB.smirk_y(tx) - 0.0055)
	b.group()
	b.paint(Color(1, 0, 1, 1), DB.P_TOOTH)
	DB.blob_fixed(b, Vector3(top.x, top.y - 0.0015, top.z + 0.0022), 8, 12, func(d: Vector3) -> Vector3:
		var t := clampf(-d.y * 0.5 + 0.5, 0.0, 1.0)
		var w := 1.0 + 0.18 * smoothstep(0.2, 0.8, t)
		return Vector3(d.x * 0.0078 * w, d.y * 0.0085, d.z * 0.0032 * (1.0 - 0.3 * t)))
	_cache["head"] = b.commit()
	return _cache["head"]
