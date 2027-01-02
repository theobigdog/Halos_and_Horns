# How heavy a map is to build and to hold. (map_data.gd has the limits of each single piece.)
#
# Every piece has limits of its own; here what a whole map puts into the world is added up: 1 for about 25 KB of nodes and
# solids, more for what is dear to light or to draw. Counted, not timed: most of the time our own maps take is their models
# being read for the first time.
# The dearest of our maps and Ted's comes to about 7,500; MOST is three times that. A floor at MOST takes half a second to build, the
# dearest houses at MOST 10 s and 550 MB. (Everything here is a first guess.)
# Asked of a map a host sends, of the one a host plays, and of every edit in Build together. Opening, building and saving a map
# of your own never asks.
extends RefCounted

const MOST := 22000.0
const TOO_HEAVY := "That map is too heavy to play with others: it has too many tiles, buildings or squares of ground."
const KINDS := {"building": 4.0, "prop": 2.0, "light": 3.0, "effect": 4.0, "portal": 4.0, "water": 2.0, "ground": 2.0}
const GROUND_M2 := 25.0          # so many square metres of ground for 1...
const GROUND_SQUARES := 100.0    # ...and so many squares of a cut shape

# The dear ones: buildings over 100 KB a copy and models over 40, KB / 25 (measured Dec 28, without a window: the memory five
# more copies took). tests/test_map_cost.gd says when a new one belongs here.
const DEAR := {
	"hell_castle": 86, "hell_barracks": 70, "cloister": 66, "holy_castle": 66, "darkhouse": 61, "lighthouse": 58, "hell_archery": 50, "ruin": 48,
	"tavern": 48, "classroom": 47, "hell_townhouse": 46, "hell_lumbermill": 43, "hell_market": 43, "big_wheel": 40, "hell_watermill": 38,
	"resort_hotel": 38, "holy_lumbermill": 36, "holy_watermill": 36, "chapel": 35, "hell_windmill": 33, "pawn_shop": 33, "holy_market": 32,
	"holy_townhouse": 31, "holy_barracks": 29, "bakery": 27, "holy_archery": 27, "holy_windmill": 27, "log_lodge": 27, "townhouse": 27,
	"demon_school": 26, "den": 26, "hell_tavern": 26, "cloud_villa": 25, "hell_town_e": 25, "hell_church": 24, "holy_town_e": 22, "halo_cafe": 21,
	"hell_cottage": 21, "holy_church": 21, "holy_cottage": 21, "shop": 21, "demon_store": 20, "hell_home_b": 20, "barn": 19, "crooked_crypt": 18,
	"holy_home_b": 18, "qliphoth": 18, "cloud_cottage": 17, "glory_rotunda": 17, "hell_town_c": 17, "holy_tavern": 17, "music": 17, "cottage": 16,
	"hell_blacksmith": 16, "acre_catacomb": 16, "beach_bar": 15, "butcher_shop": 15, "computer_shop": 15, "hell_gate": 15, "holy_town_c": 15, "tree_of_life": 15,
	"cloud_tower": 14, "conveyor_belt": 14, "holy_blacksmith": 14, "holy_town_a": 14, "carousel": 13, "hell_town_a": 13, "bone_bridge": 12,
	"choir_stage": 12, "laundromat": 12, "acre_bell_tower": 11, "bone_ribcage": 10, "choir_dome": 10, "forge": 10, "pearly_gates": 10, "hell_home_a": 9, "hot_tub": 9,
	"city/trafficlight_A": 8, "glory_cupola": 8, "hell_well": 8, "holy_home_a": 8, "hw_mill": 8, "choir_balcony": 7, "city/trafficlight_B": 7, "hw_press": 7,
	"lava_moat_corner": 7, "lf_barn": 7, "mu_dino": 7, "sign_railroad": 7, "bone_spine": 6, "fountain_large_neutral": 6, "holy_well": 6, "resort_pool": 6,
	"stone_tree": 6, "cascade_stair": 5, "choir_organ": 5, "city/trafficlight_C": 5, "dc_crib": 5, "jungle_gym": 5, "tn_shelf": 5, "charred_snag": 4,
	"city/building_G_withoutBase": 4, "cumulus_tower": 4, "curb_corner": 4, "dc_bookcase": 4, "evil_tree_large": 4, "evil_tree_med": 4, "fountain": 4,
	"fountain_large_holy": 4, "fountain_small_holy": 4, "lifeguard_tower": 4, "nr_kiosk": 4, "restaurant/wall_decorated": 4, "sign_noentry": 4,
	"sign_speed": 4, "swing_oak_rope": 4, "city/building_B_withoutBase": 3, "city/building_D_withoutBase": 3, "city/building_E_withoutBase": 3,
	"city/building_F_withoutBase": 3, "city/building_H_withoutBase": 3, "furniture/cabinet_medium_decorated": 3, "restaurant/stove_multi_decorated": 3,
	"city/building_A_withoutBase": 2, "city/building_C_withoutBase": 2, "city/car_ambulance": 2, "city/car_bus": 2, "city/car_bus_angel": 2,
	"city/car_bus_demon": 2, "city/car_firetruck": 2, "city/car_police": 2, "dungeon/banner_shield_blue": 2, "dungeon/banner_shield_red": 2,
	"dungeon/bed_decorated": 2, "dungeon/pillar_decorated": 2, "dungeon/table_long_tablecloth_decorated_A": 2, "dungeon/trunk_large_B": 2,
	"dungeon/trunk_large_C": 2, "dungeon/trunk_medium_B": 2, "dungeon/trunk_medium_C": 2, "dungeon/trunk_small_B": 2, "dungeon/trunk_small_C": 2,
	"dungeon/wall_door_double": 2, "furniture/cabinet_small_decorated": 2, "furniture/shelf_B_large_decorated": 2, "furniture/shelf_B_small_decorated": 2,
	"halloween/bench_decorated": 2, "halloween/post_lantern_base": 2, "halloween/tree_dead_large_decorated": 2, "medieval/building_archeryrange_blue": 2,
	"medieval/building_barracks_blue": 2, "medieval/building_blacksmith_blue": 2, "medieval/building_castle_blue": 2,
	"medieval/building_lumbermill_blue": 2, "medieval/building_market_blue": 2, "medieval/building_mine_blue": 2, "medieval/building_scaffolding": 2,
	"medieval/building_watermill_blue": 2, "medieval/building_windmill_blue": 2, "medieval/flag_blue": 2, "medieval/flag_green": 2,
	"medieval/flag_red": 2, "medieval/flag_yellow": 2, "medieval/hills_A": 2, "medieval/hills_A_trees": 2, "medieval/hills_B_trees": 2,
	"medieval/hills_C_trees": 2, "medieval/mountain_A_grass_trees": 2, "medieval/mountain_B_grass": 2, "medieval/mountain_B_grass_trees": 2,
	"medieval/mountain_C_grass_trees": 2, "restaurant/food_vegetableburger": 2, "restaurant/fridge_A": 2, "restaurant/fridge_A_decorated": 2,
	"restaurant/kitchencounter_straight_decorated": 2, "restaurant/kitchentable_sink_large_decorated": 2, "restaurant/shelf_papertowel_decorated": 2,
	"restaurant/stove_multi": 2, "restaurant/table_round_A_decorated": 2, "yard/privacy_gate_push": 2,
}


# (a piece that has been through MapData.clean)
static func piece(p: Dictionary) -> float:
	match p["type"]:
		"ground":
			var s: Array = p.get("size", [4.0, 0.3, 4.0])
			return KINDS["ground"] + float(s[0]) * float(s[2]) / GROUND_M2 + str(p.get("cells", "")).length() / GROUND_SQUARES
		"building":
			return float(DEAR.get(p.get("kind"), KINDS["building"])) * float(p.get("repeat", 1))
		"model":
			var copies := float(p.get("repeat", 1)) * float(p.get("repeat2", 1))
			return float(DEAR.get(p.get("model"), 1.0)) * copies * (2.0 if p.has("color") and copies > 1.0 else 1.0)   # (tinted: each a copy of its own)
	return KINDS.get(p["type"], 1.0)


static func of(map: Dictionary) -> float:
	var sum: float = float(map.get("random_props", 0)) * KINDS["prop"]
	for p: Dictionary in map.get("pieces", []):
		sum += piece(p)
	return sum


# (`more`: pieces about to be added to it)
static func too_heavy(map: Dictionary, more := []) -> bool:
	return of(map) + of({"pieces": more}) > MOST
