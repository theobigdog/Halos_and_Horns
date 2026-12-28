# The giant things, and how much of their own size a real one is (Dec 26: "Please make all giant props able to size down to a normal size
# for that item"). Creative lets each of them down to that and a little under, and has a "Life size" button for them; everything else keeps
# the limits it had (a prop a quarter, a structure a tenth). First guesses, all of them. A new giant goes in here (tests/test_life_size.gd).
# A prop made smaller than a quarter is too small to find, so nobody can be one: prop_library.gd guard_small.
extends RefCounted

const PROPS := {
	"cutlery_fork": 0.17, "cutlery_spoon": 0.17, "cutlery_knife": 0.17, "cutlery_ladle": 0.3, "cutlery_spatula": 0.25,   # (20 cm; the ladle and the cake server 30)
	"med_tankard": 0.3, "cupcake_giant": 0.1, "pickle": 0.1,
	"fruit_watermelon_giant": 0.4, "fruit_pineapple_big": 0.4, "fruit_banana_giant": 0.2,
	"weapon_dagger": 0.5,
	"coffee_latte": 0.2,   # (Dec 27: 16 cm with its saucer)
}
const KINDS := {
	"dc_wall": 0.18, "dc_crib": 0.12, "dc_toy_chest": 0.1, "dc_bookcase": 0.12, "dc_mobile": 0.06,
	"dc_block": 0.035, "dc_track": 0.035, "dc_train": 0.035,   # (one number, or the train is off its rails: a block of 7 cm, an engine of 18)
	"bone_rib": 0.05, "bone_ribcage": 0.045, "bone_spine": 0.06, "bone_skull": 0.03, "bone_heap": 0.05,   # (a rib of 26 cm, a rib cage 34 across, a skull of 21)
	"evil_grass_giant": 0.4, "coconut": 0.5,
}
const UNDER := 0.75   # how far under life size they go


static func of(piece: Dictionary) -> float:   # (0: nothing giant about it)
	match str(piece.get("type", "")):
		"prop": return PROPS.get(str(piece.get("prop", "")), 0.0)
		"building": return KINDS.get(str(piece.get("kind", "")), 0.0)
	return 0.0


# The smallest a prop, or a structure's kind, may be made; `usual` is what everything else may.
static func least_prop(type_name: String, usual: float) -> float:
	return minf(usual, float(PROPS[type_name]) * UNDER) if PROPS.has(type_name) else usual


static func least_kind(kind: String, usual := 0.1) -> float:
	return minf(usual, float(KINDS[kind]) * UNDER) if KINDS.has(kind) else usual
