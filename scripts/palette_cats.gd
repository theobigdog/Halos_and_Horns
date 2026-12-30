# Creative's palette categories (Ted's wife, Nov 27: "Organize props and structures menus into the following
# categories... If some props fit in multiple places, list it in both"). cats() gives every category a prop or
# structure belongs in, from its name and the model pack it came from. Anything that fits nowhere is "Other".
extends RefCounted

const ORDER := ["Apothecary", "Bakery", "Buildings", "Carnival", "Castle", "Coffee shop", "Creatures", "Decorations", "Dungeon", "Electronics", "Explosives", "Factory", "Fences/pillars/walls", "Food",
		"Furniture", "Graveyard", "Ground", "Heavenly garden", "Hell garden", "Household", "Kitchen", "Laundromat", "Lighting", "Market", "Museum", "Music", "Office", "Opera house", "Party", "Plants/landscaping", "Playground", "Powerables", "Signs", "Street/Road", "Tools", "Warehouse",
		"Weapons", "World border", "Other"]   # (World border, Dec 14: tall hedges and border pieces, GroundBlock.BORDER_CATS)

# name fragment -> categories (checked against the name without its pack)
const WORDS := [
	[["tnt", "dynamite", "powder_keg", "rocket_"], ["Explosives"]],
	[["plush_"], ["Decorations", "Creatures"]],
	[["apron_"], ["Bakery", "Kitchen", "Decorations"]],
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
	[["swing_oak"], ["Playground"]],   # (Dec 13: the big oak with a branch for a rope swing, swing_oak.gd; "oak" lists it in Plants too)
	[["cake_", "cupcake", "bread_basket", "pie_cherry", "donut_tower", "stand_mixer", "cheese_grater", "flour_sack", "cakie", "bakery_"], ["Bakery", "Food"]],   # (Dec 3)
	[["potion_", "bottle_"], ["Apothecary"]],   # (Ted, Dec 9: the Demon Store's jars, vials and tubes, potion_props.gd; the dungeon bottles)
	[["pteranodon_"], ["Creatures"]],
	[["sarge_penguin"], ["Creatures", "Decorations"]],   # (Dec 10: Sarge the penguin, penguin_prop.gd)
	[["printer_hp"], ["Furniture", "Decorations", "Electronics"]],   # (Dec 11: "HP" the printer, printer_prop.gd)
	[["bookshelf_", "bookcase_"], ["Furniture"]],   # (Dec 20: bookshelves.gd)
	[["painting"], ["Decorations"]],   # (Dec 21, Ted 3: paintings.gd)
	[["bookshelf_low_medieval", "bookcase_tall_medieval"], ["Castle"]],
	[["tool_"], ["Tools"]],   # (Dec 20: tool_props.gd; the medieval ones in Castle too: cats())
	[["fire_extinguisher"], ["Decorations", "Kitchen"]],   # (Dec 16: fire_extinguisher.gd)
	[["honey_pot"], ["Food", "Decorations"]],
	[["pokey_cactus"], ["Plants/landscaping", "Decorations"]],
	[["server_rack"], ["Decorations", "Electronics"]],
	[["coffin", "grave", "crypt", "skull", "bone_", "ribcage", "pumpkin", "jack_o_lantern", "shrine", "tree_dead",
			"post_skull"], ["Graveyard"]],
	[["building_castle", "building_tower", "building_barracks", "building_archeryrange", "flag_", "banner",
			"wall_straight", "wall_corner_a", "wall_corner_b", "catapult", "target", "weaponrack"], ["Castle"]],
	[["fruit_"], ["Food"]],   # (Dec 23: tropical_fruit.gd)
]

# Whole-pack extras: everything from the Halloween pack is graveyard-ish, the dungeon pack is the dungeon.
const PACKS := {"halloween": ["Graveyard"], "dungeon": ["Dungeon"], "city": ["Street/Road"]}


# Kept as types (old maps load and look the same) but no longer offered (Ted, Dec 10: "remove all the oddly-colored
# pine trees. Just keep the 3 green ones": evergreens are green; a Colour can still make one any shade).
# (and the flickering street light: an option of the street light now, RL 27 note 7; old maps keep theirs)
const NOT_LISTED := ["city/streetlight_flicker", "halloween/tree_pine_orange_large", "halloween/tree_pine_orange_medium", "halloween/tree_pine_orange_small",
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
	if name in ["town_grill", "town_bin", "beehive_hanging"]:
		out = load("res://scripts/town_props.gd").cats(name)   # (Dec 25)
	if id.begins_with("village/"):   # (Dec 29: village_street.gd)
		out = ["Castle", "Street/Road"] if name.begins_with("wagon_") else ["Castle", "Signs", "Street/Road"]
	if name.begins_with("clock_"):
		out = load("res://scripts/clock_props.gd").cats(name)   # (Dec 26)
	if name.begins_with("toy_"):
		out = load("res://scripts/toy_props.gd").cats(name)   # (Dec 27)
	if name.begins_with("house_") or name.begins_with("laundry_"):
		out = load("res://scripts/household_props.gd").cats(name)   # (Dec 27)
	if name == "propane_tank":
		out = load("res://scripts/propane_prop.gd").cats(name)   # (Dec 27)
	if name.begins_with("rowboat_"):
		out = load("res://scripts/boat_props.gd").cats(name)   # (Dec 28)
	if load("res://scripts/coffee_props_kit.gd").has(name):
		out = load("res://scripts/coffee_props_kit.gd").cats(name)   # (Dec 27: the coffee shop, the market, the carnival)
	if name.begins_with("tv_flat"):
		out = load("res://scripts/flat_tv.gd").cats(name)   # (Dec 25)
	if load("res://scripts/choir_props.gd").has(name):
		out = load("res://scripts/choir_props.gd").cats(name)   # (Dec 26)
	if name.begins_with("elec_"):
		out = load("res://scripts/electronics_props.gd").cats(name)   # (Dec 26)
	if name in ["halo_stack", "halo_box", "halo_blank", "halo_locker"]:
		out = load("res://scripts/halo_works_props.gd").cats(name)   # (Dec 26)
	if name == "arch":
		out = ["Fences/pillars/walls", "Graveyard"]
	if name.begins_with("potion_"):
		out = ["Apothecary", "Decorations"]   # ("jar_" would put the jars in the Kitchen)
	if name.begins_with("tool_"):
		out = ["Tools"] + (["Castle"] if load("res://scripts/tool_props.gd").medieval(name) else [])   # (Dec 20: only these, whatever words their names hold)
	if name.begins_with("med_"):
		out = load("res://scripts/medieval_props.gd").cats(name)   # (Dec 21)
	if name.begins_with("outhouse_prop"):
		out = ["Buildings"]   # (Dec 21: outhouse.gd)
	if name.begins_with("sport_"):
		out = load("res://scripts/sports_props.gd").cats(name)   # (Dec 21)
	if name.begins_with("winter_"):
		out = load("res://scripts/winter_props.gd").cats(name)   # (Dec 23)
	if name.begins_with("acre_"):
		out = load("res://scripts/acre_props.gd").cats(name)   # (Dec 23)
	if name.begins_with("beach_"):
		out = load("res://scripts/beach_props.gd").cats(name)   # (Dec 23)
	if name.begins_with("lost_"):
		out = load("res://scripts/lost_props.gd").cats(name)   # (Dec 26)
	if name.begins_with("yard_"):
		out = load("res://scripts/yard_props.gd").cats(name)   # (Dec 22)
	if name in ["waiting_chair", "office_chair", "file_box", "water_cooler", "office_plant", "snack_machine", "snack_machine_empty"]:
		out = load("res://scripts/office_props.gd").cats(name)   # (Dec 26)
	if name.begins_with("pool_"):
		out = load("res://scripts/pool_props.gd").cats(name)   # (Dec 24)
	if name.begins_with("tiki_"):
		out = load("res://scripts/tiki_torch.gd").cats(name)   # (Dec 24)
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
