# Creative's palette categories (Ted's wife, Nov 27: "Organize props and structures menus into the following
# categories... If some props fit in multiple places, list it in both"). cats() gives every category a prop or
# structure belongs in, from its name and the model pack it came from. Anything that fits nowhere is "Other".
extends RefCounted

const ORDER := ["Apothecary", "Bakery", "Buildings", "Castle", "Creatures", "Decorations", "Dungeon", "Explosives", "Fences/pillars/walls", "Food",
		"Furniture", "Graveyard", "Ground", "Heavenly garden", "Hell garden", "Kitchen", "Lighting", "Music", "Party", "Plants/landscaping", "Playground", "Signs", "Street/Road",
		"Weapons", "Other"]

# name fragment -> categories (checked against the name without its pack)
const WORDS := [
	[["tnt", "dynamite", "powder_keg", "rocket_"], ["Explosives"]],
	[["food_", "crate_buns", "crate_carrots", "crate_cheese", "crate_ham", "crate_lettuce", "crate_onions",
			"crate_potatoes", "crate_steak", "crate_tomatoes", "apple", "pickle", "plate_food", "ketchup", "mustard",
			"coconut", "pot_a_stew", "pot_b_stew"], ["Food"]],
	[["bowl", "plate", "pan_", "pot_", "lid_", "knife", "cuttingboard", "dishrack", "fridge", "oven", "stove",
			"kitchen", "jar_", "papertowel", "menu", "ketchup", "mustard", "extractorhood", "towelrail",
			"orderwindow", "floor_kitchen", "cutlery_"], ["Kitchen"]],
	[["chair", "stool", "table", "bed_", "couch", "armchair", "cabinet", "shelves", "shelf", "bench", "pillow",
			"trunk", "chest", "kitchentable", "wall_shelves", "rocking"], ["Furniture"]],
	[["candle", "lamp", "lantern", "torch", "streetlight", "jack_o_lantern", "jackolantern"], ["Lighting"]],
	[["pictureframe", "rug_", "banner", "flag_", "book", "pillow", "plaque", "skull", "coin", "keyring", "key",
			"bottle", "shrine", "ribcage", "bone_", "jack_o_lantern", "jackolantern", "pumpkin", "keg_decorated",
			"snowman", "snowball"], ["Decorations"]],
	[["bush", "flower", "fern", "cactus", "tree_", "trees_", "oak", "birch", "waterlily", "waterplant", "hill", "mountain",
			"rock_", "hay", "wheelbarrow", "resource_stone", "beehive", "coconut", "snowball", "snowman"], ["Plants/landscaping"]],
	[["car_", "dumpster", "firehydrant", "road_", "streetlight", "trafficlight", "trash_", "wheelie", "parking",
			"sidewalk", "sign_"], ["Street/Road"]],
	[["divine_"], ["Heavenly garden", "Plants/landscaping"]],
	[["evil_"], ["Hell garden", "Plants/landscaping"]],   # (Ted, Dec 1: evil_flora.gd)
	[["sign_"], ["Signs"]],
	[["building_", "crypt", "tent", "watertower", "stairs", "ladder", "scaffold"], ["Buildings"]],
	[["fence", "pillar", "column", "wall", "barrier", "post", "arch_gate", "gate", "door_"], ["Fences/pillars/walls"]],
	[["weaponrack", "sword", "target", "projectile_catapult", "catapult", "weapon_"], ["Weapons"]],
	[["band_"], ["Music"]],   # (the instruments: band.gd)
	[["party_"], ["Party"]],   # (Dec 10: the disco ball prop, disco.gd)
	[["sandbox_"], ["Playground"]],   # (Dec 10: sandbox toys, sandbox_props.gd)
	[["cake_", "cupcake", "bread_basket", "pie_cherry", "donut_tower", "stand_mixer", "cheese_grater", "flour_sack", "cakie", "bakery_"], ["Bakery", "Food"]],   # (Dec 3)
	[["potion_", "bottle_"], ["Apothecary"]],   # (Ted, Dec 9: the Demon Store's jars, vials and tubes, potion_props.gd; the dungeon bottles)
	[["pteranodon_"], ["Creatures"]],
	[["sarge_penguin"], ["Creatures", "Decorations"]],   # (Dec 10: Sarge the penguin, penguin_prop.gd)
	[["printer_hp"], ["Furniture", "Decorations"]],   # (Dec 11: "HP" the printer, printer_prop.gd)
	[["honey_pot"], ["Food", "Decorations"]],
	[["pokey_cactus"], ["Plants/landscaping", "Decorations"]],
	[["server_rack"], ["Decorations"]],
	[["coffin", "grave", "crypt", "skull", "bone_", "ribcage", "pumpkin", "jack_o_lantern", "shrine", "tree_dead",
			"post_skull"], ["Graveyard"]],
	[["building_castle", "building_tower", "building_barracks", "building_archeryrange", "flag_", "banner",
			"wall_straight", "wall_corner_a", "wall_corner_b", "catapult", "target", "weaponrack"], ["Castle"]],
]

# Whole-pack extras: everything from the Halloween pack is graveyard-ish, the dungeon pack is the dungeon.
const PACKS := {"halloween": ["Graveyard"], "dungeon": ["Dungeon"], "city": ["Street/Road"]}


# Kept as types (old maps load and look the same) but no longer offered (Ted, Dec 10: "remove all the oddly-colored
# pine trees. Just keep the 3 green ones": evergreens are green; a Colour can still make one any shade).
const NOT_LISTED := ["halloween/tree_pine_orange_large", "halloween/tree_pine_orange_medium", "halloween/tree_pine_orange_small",
		"halloween/tree_pine_yellow_large", "halloween/tree_pine_yellow_medium", "halloween/tree_pine_yellow_small"]


static func listed(id: String) -> bool:
	return not id in NOT_LISTED


# (A piece not listed() is in no category: the palette shows it nowhere.)
static func cats(id: String, is_ground := false) -> Array:
	if not listed(id):
		return []
	var pack := id.get_slice("/", 0) if "/" in id else ""
	var name := (id.get_slice("/", 1) if "/" in id else id).to_lower()
	var out := []
	for rule in WORDS:
		for w in rule[0]:
			if w in name:
				for c in rule[1]:
					if not c in out:
						out.append(c)
				break
	for c in PACKS.get(pack, []):
		if not c in out and not (pack == "city" and (name.begins_with("building_") or name == "watertower") and c == "Street/Road"):
			out.append(c)
	if is_ground or name.begins_with("floor_") or name.begins_with("path_"):
		if not "Ground" in out:
			out.append("Ground")
		out.erase("Fences/pillars/walls")
	# a few that the words get wrong
	if name == "arch":
		out = ["Fences/pillars/walls", "Graveyard"]
	if name.begins_with("potion_"):
		out = ["Apothecary", "Decorations"]   # ("jar_" would put the jars in the Kitchen)
	if name == "pot":
		out = ["Kitchen"]
	if name in ["bed_floor"]:
		out = ["Furniture", "Dungeon"]
	if name.begins_with("wall_orderwindow"):
		out = ["Kitchen", "Fences/pillars/walls"]
	if name == "key" or name.begins_with("keyring"):
		out.erase("Kitchen")
	if out.is_empty():
		out.append("Other")
	return out


# Sorted in ORDER.
static func sort(names: Array) -> Array:
	var out := names.duplicate()
	out.sort_custom(func(a, b): return ORDER.find(a) < ORDER.find(b))
	return out
