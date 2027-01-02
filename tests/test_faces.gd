# The see-through check (Ted, Dec 9: "scan structures a little better for missing rendered bits ... perform a
# more thorough scan for future builds and updates before passing QC and releasing"). Headless, mesh data only:
#   godot --headless -s res://tests/test_faces.gd [-- --kinds=bakery,den --looks=0,1 --all --verbose --shots]
# For every walk-in building kind and look it gathers every drawn triangle (the builder's mesh, the dressing,
# every child mesh and MultiMesh; each with its material's cull mode), welds corners 0.5 mm apart and looks for
#   hole      an open edge loop of a single-sided surface (a lathe or sweep with no cap, a box with a side
#             missing, a card whose back shows, a gap round a rim),
#   flipped   faces turned the other way from their neighbours (a lathe profile traced the wrong way),
#   inverted  a closed part whose every face points inward.
# A candidate only counts when a camera could see it: rays are cast through it from 26 directions, from 0.35 m
# and 1.2 m away, from open air (reachable from outside through a 20 cm voxel flood, not inside the walls'
# collision, not inside a drawn solid, and at least CAM_CLEAR from anything drawn: a pocket a few cm wide,
# such as the one behind an arch's lining, is no place for a camera), and the first thing two or more rays meet is the BACK of a single-sided
# face (what Ted saw as "doesn't render on top": you look through the near side into the far side's back).
# About 50 s for every kind and look (a look that only changes colours is skipped).
# What it finds fails the test unless it is on ALLOWED (open on purpose, below) or in tests/faces_known.gd
# (found on Dec 9 and not fixed yet; take a line out when you fix it: a whole run says "fixed?" for lines that
# matched nothing). --all prints allowed and known ones too.
# Looking at one: --near=x,y,z (only what is within 0.5 m, every ray printed); --shots prints a camera and aim
# per finding, which tools/_den_view.gd draws: --kind=<kind> --look=N '--pos=<cam>' '--at=<aim>'. To see the
# backs, give single-sided materials a magenta cull_front next_pass (how the Dec 9 sweep checked). --swap=
# res://path.gd draws the dressing with another copy of the kind's script (an older one out of git: does the
# check find what Ted saw? It found all four of his Dec 9 cases that way: the Demon Store's cauldron brew and
# the gap round its downpipe's hopper, the bakery dormers' frames, the Demon School's bell and ink bottle tops).
extends SceneTree

const HB = preload("res://scripts/hollow_buildings.gd")
const Models = preload("res://scripts/models.gd")
const KNOWN = preload("res://tests/faces_known.gd")
const PropLib = preload("res://scripts/prop_library.gd")
const GroundBlock = preload("res://scripts/ground_block.gd")
const Rides = preload("res://scripts/rides.gd")
const Ties = preload("res://tests/tie_check.gd")   # (faces at 45 degrees whose shader can't decide which way they look: Dec 22)
# world-border rows, normal and "+rough" (Dec 21); their looks are lengths of run, each a different row of houses
const ROWS := ["border:border_cottages", "border:border_cottages+rough", "border:border_houses+rough"]
const ROW_LENGTHS := [12.0, 20.0, 31.0, 13.0]

const KINDS := ["chapel", "den", "classroom", "bakery", "music", "demon_store", "demon_school", "ruin",
		"cottage", "townhouse", "shop", "barn", "tavern", "log_lodge", "computer_shop", "pawn_shop", "forge", "laundromat", "crooked_crypt", "cloister", "lighthouse", "darkhouse", "halo_cafe", "butcher_shop",
		"hell_gate", "pearly_gates",   # (Dec 20: the two gates, solid but walked through)
		"blanket", "sticker",   # (Dec 27)
		"sconce_modern_updown", "sconce_modern_globes", "sconce_modern_shade", "sconce_medieval_torch", "sconce_medieval_candles",
		"sconce_medieval_mirror",
		"chandelier_wheel", "ceiling_enamel", "ceiling_globes",   # (Dec 29: ceiling_lamps.gd)
		"village/sign_tavern", "village/sign_cobbler", "village/sign_baker", "village/sign_smith", "village/sign_locksmith", "village/sign_fishmonger",   # (village_street.gd)
		"village/sign_crossroads", "village/sign_notice", "village/sign_stake", "village/wagon_covered", "village/wagon_hay", "village/wagon_coach", "village/wagon_broken",
		# (Dec 20: the 36 solid Heavenly / Hellish buildings, holy_houses.gd; never scanned before, ~2,000 spots on Dec 18.
		# Two looks each: looks 2 and 3 are clamped to look 1, so they come out the same and are skipped.)
		"holy_home_a", "hell_home_a", "holy_home_b", "hell_home_b", "holy_blacksmith", "hell_blacksmith",
		"holy_tavern", "hell_tavern", "holy_archery", "hell_archery", "holy_lumbermill", "hell_lumbermill",
		"holy_barracks", "hell_barracks", "holy_castle", "hell_castle", "holy_church", "hell_church",
		"holy_market", "hell_market", "holy_windmill", "hell_windmill", "holy_watermill", "hell_watermill",
		"holy_well", "hell_well", "holy_cottage", "hell_cottage", "holy_townhouse", "hell_townhouse",
		"holy_town_a", "hell_town_a", "holy_town_c", "hell_town_c", "holy_town_e", "hell_town_e"]
# Structures that are not walk-in but have a hollow you can look into (Dec 14: the crypt's entablature was open
# underneath; the archery hall's spire hips and bows were open tubes. Its slot between the floors, Ted's note, was
# too narrow for this check's 20 cm air: seen on renders). Built by Models.make_structure.
# Dec 14, later: the whole village set (refined_village_a/b/c.gd: open tube ends, rings and straps a single sheet,
# lathes and sweeps wound the wrong way, a gate turret inside out) and the broken graveyard pillar (flora_graves.gd
# `_border`'s end caps stood out past its chamfers).
const MODELS := ["halloween/crypt", "halloween/fence_pillar_broken",
		"medieval/building_archeryrange_blue", "medieval/building_barracks_blue", "medieval/building_blacksmith_blue",
		"medieval/building_bridge_A", "medieval/building_bridge_B", "medieval/building_castle_blue", "medieval/building_church_blue",
		"medieval/building_destroyed", "medieval/building_dirt", "medieval/building_grain", "medieval/building_home_A_blue",
		"medieval/building_home_B_blue", "medieval/building_lumbermill_blue", "medieval/building_market_blue",
		"medieval/building_mine_blue", "medieval/building_scaffolding", "medieval/building_stage_A", "medieval/building_stage_B",
		"medieval/building_stage_C", "medieval/building_tavern_blue", "medieval/building_tower_A_blue", "medieval/building_tower_B_blue",
		"medieval/building_tower_base_blue", "medieval/building_tower_catapult_blue", "medieval/building_watermill_blue",
		"medieval/building_well_blue", "medieval/building_windmill_blue", "medieval/tent",
		"medieval/wall_straight", "medieval/wall_straight_gate", "medieval/wall_corner_A_gate", "medieval/wall_corner_A_inside",
		"medieval/wall_corner_A_outside", "medieval/wall_corner_B_inside", "medieval/wall_corner_B_outside",
		"medieval/fence_stone_straight", "medieval/fence_stone_straight_gate", "medieval/fence_wood_straight",
		"medieval/fence_wood_straight_gate",
		# (Dec 15: every other user of the two shared helpers that left see-through faces: KitchenParts.tube, whose ends
		# stood open, and refined_rubble.gd's chips, cut faces and mound. A kind without a slash is HB.make's.)
		"city/building_A_withoutBase", "city/building_B_withoutBase", "city/building_C_withoutBase",
		"city/building_D_withoutBase", "city/building_E_withoutBase", "city/building_F_withoutBase",
		"city/building_G_withoutBase", "city/building_H_withoutBase", "city/trafficlight_A", "city/trafficlight_B",
		"city/trafficlight_C", "city/watertower", "city/dumpster", "dungeon/banner_blue", "dungeon/banner_patternA_blue",
		"dungeon/banner_patternA_red", "dungeon/banner_patternB_blue", "dungeon/banner_patternB_red",
		"dungeon/banner_patternC_blue", "dungeon/banner_patternC_red", "dungeon/banner_red",
		"dungeon/banner_shield_blue", "dungeon/banner_shield_red", "dungeon/banner_thin_blue",
		"dungeon/banner_thin_red", "dungeon/banner_triple_blue", "dungeon/banner_triple_red",
		"dungeon/barrel_large_decorated", "dungeon/bed_decorated", "dungeon/box_small_decorated", "dungeon/box_stacked",
		"dungeon/coin_hoard", "dungeon/floor_tile_small_decorated", "dungeon/keg_decorated", "dungeon/keyring_hanging",
		"dungeon/pillar_decorated", "dungeon/rubble_half", "dungeon/rubble_large", "dungeon/rubble_plaster",
		"dungeon/rubble_stone", "dungeon/rubble_wood", "dungeon/shelf_small_candles",
		"dungeon/stairs", "dungeon/stairs_narrow", "dungeon/stairs_wide", "dungeon/stairs_walled", "dungeon/stairs_wall_left",
		"dungeon/stairs_wall_right", "dungeon/stairs_wood", "dungeon/stairs_wood_decorated",   # (Dec 27: refined_stonework.gd)
		"dungeon/sword_shield",
		"dungeon/sword_shield_broken", "dungeon/sword_shield_gold", "dungeon/table_long_decorated_A",
		"dungeon/table_long_decorated_C", "dungeon/table_long_tablecloth_decorated_A",
		"dungeon/table_medium_decorated_A", "dungeon/table_medium_tablecloth_decorated_B",
		"dungeon/table_small_decorated_A", "dungeon/torch_mounted", "dungeon/wall_archedwindow_gated",
		"dungeon/wall_archedwindow_gated_scaffold", "dungeon/wall_cell_door", "dungeon/wall_corner_gated",
		"dungeon/wall_door", "dungeon/wall_door_double", "dungeon/wall_door_scaffold", "dungeon/wall_doorway",
		"dungeon/wall_doorway_scaffold", "dungeon/wall_gated", "dungeon/wall_shelves", "restaurant/door_A",
		"restaurant/door_B", "restaurant/food_ingredient_carrot_chopped", "restaurant/food_ingredient_onion_chopped",
		"restaurant/kitchencounter_sink", "restaurant/kitchencounter_sink_backsplash",
		"restaurant/kitchencounter_straight_A", "restaurant/kitchencounter_straight_A_backsplash",
		"restaurant/kitchencounter_straight_A_decorated", "restaurant/kitchencounter_straight_decorated",
		"restaurant/kitchentable_A_large_decorated", "restaurant/kitchentable_sink_large_decorated",
		"restaurant/shelf_papertowel", "restaurant/shelf_papertowel_decorated", "restaurant/stove_multi_decorated",
		"restaurant/towelrail",
		"disco_ball_stand", "hook_bracket", "hook_ceiling", "hook_coat", "hook_rail", "hook_wall", "power_pull_medieval",
		"power_wheel_medieval", "power_wheel_modern", "outhouse",   # (outhouse: Dec 21)
		"hoop_wall", "hoop_pole",   # (Dec 21: hoops.gd)
		"volley_net", "volley_sand", "volley_gym",   # (Dec 22: volley_net.gd)
		"lamp_post_1", "lamp_post_2", "lamp_post_3", "lamp_post_5",   # (Dec 22: street_lamps.gd)
		"firepit_stone", "firepit_paver", "firepit_bowl",   # (Dec 22: firepit.gd)
		"swamp_stump", "bone_rib", "bone_ribcage", "bone_spine", "bone_skull", "bone_heap",   # (Dec 22: swamp_pieces.gd, sculpted meshes)
		"swamp_tree_snag", "swamp_tree_split", "swamp_tree_stump",
		"basalt_hill", "basalt_ring", "basalt_tall", "basalt_road",   # (Dec 27: swamp_field.gd, sculpted parts put together)
		"backbone_road_west", "backbone_road_east", "backbone_road_skull",   # (every look is checked by itself)
		"lava_tube_w", "lava_tube_e", "lava_tube_n", "picker_shack",
		"table_tomb", "mourning_angel",   # (Dec 23: acre_pieces.gd)
		"uc_arch", "uc_crawl", "uc_column", "uc_column_tall", "uc_vault", "uc_stair", "uc_hearth", "uc_wine_rack", "uc_niche", "uc_door_arch", "uc_runner",   # (Dec 23: undercroft_pieces.gd)
		"acre_bell_tower", "acre_rope_bridge", "acre_staging", "acre_coffin_chute", "acre_catacomb",   # (Jan 1: acre_heights.gd)
		"wd_wall", "wd_opening", "wd_ceiling", "wd_oven", "wd_range", "wd_rack", "wd_sign", "wd_stage", "wd_train",   # (Dec 25: well_done_pieces.gd)
		"wd_train:at5.28", "wd_train:at8.21", "wd_train:at14.66", "wd_train:at23.45",   # (Dec 29: the little train further on, on each side and in a bend: turned otherwise, other rays find its cracks)
		"mu_wall", "mu_opening", "mu_hatch", "mu_vent", "mu_ceiling", "mu_dome", "mu_column", "mu_dino", "mu_pedestal", "mu_case", "queue_rope", "mu_desk", "mu_label", "mu_sign", "mu_shelf", "mu_stair", "mu_balcony", "mu_doors", "mu_bell", "mu_crates",   # (Dec 25: museum_pieces.gd)
		"nr_tent", "nr_canvas", "nr_stall", "nr_kiosk", "nr_striker", "nr_wagon", "nr_stage", "nr_gate",   # (Dec 26: funfair_pieces.gd)
		"tn_duct", "tn_duct#1", "tn_duct#2", "tn_lift", "tn_speaker", "tn_small", "tn_wall", "tn_opening", "tn_hatch", "tn_vent", "tn_window", "tn_glass", "tn_floor", "tn_ceiling", "tn_stair", "tn_deck", "tn_counter", "tn_board", "tn_ticket", "tn_cubicle", "tn_desk", "tn_shelf", "tn_pigeon", "tn_exit", "tn_snack", "tn_snack#1", "tn_complaints", "tn_plant", "tn_sign",   # (Dec 26: office_pieces.gd)
		"hw_wall", "hw_window", "hw_door", "hw_hatch", "hw_vent", "hw_belt", "hw_belt_low", "hw_arcade", "hw_ceiling", "hw_catwalk", "hw_stair", "hw_press", "hw_pot", "hw_wheel", "hw_rail", "hw_sign", "hw_mill",   # (Dec 26: halo_works_pieces.gd)
		"lf_barn", "lf_wall", "lf_opening", "lf_hatch", "lf_vent", "lf_beltgate", "lf_doors", "lf_rack", "lf_deck", "lf_rail", "lf_post", "lf_stair", "lf_mount", "lf_umbrella", "lf_umbrella:furled", "lf_counter", "lf_sign",   # (Dec 26: lost_pieces.gd)
		"winter_tree", "light_string", "neon_sign", "neon_blade", "neon_arch", "neon_wall",   # (Dec 23)
		"glory_rotunda", "glory_cupola", "cascade_stair", "cascade_rill", "cascade_pool", "cascade_pool_slim", "garden_wall", "garden_steps", "gilt_balustrade", "garden_pier", "cumulus_bank", "cumulus_tower", "cumulus_puff", "cloud_step", "ember_vent", "beach_parasol", "beach_parasol:furled", "beach_jetty", "beach_jetty_end", "rowing_boat", "lifeguard_tower", "resort_sign", "surf_rack", "beach_bar", "resort_hotel", "resort_pool",   # (Dec 23: day_pieces.gd)
		"palm", "palm_curl", "palm_swept", "palm_low", "palm_pair", "palm_tall", "palm_young",   # (palms.gd)
		"fruit_coconut_green", "fruit_coconut_brown", "fruit_coconut_shelled", "fruit_coconut_half", "fruit_coconut_green_half", "fruit_watermelon_slice", "fruit_pineapple", "fruit_mango", "fruit_mango_cut",
		"fruit_banana", "fruit_banana_green", "fruit_banana_hand", "fruit_banana_hand_green", "fruit_banana_scale",   # (tropical_fruit.gd)
		"medieval/tent#1", "medieval/tent#2",   # (Dec 23: #1 is a model's second style; weathered and tattered)
		"yard/privacy_gate_shut", "yard/privacy_gate_shut#5", "yard/privacy_gate_shut#10", "yard/privacy_gate_shut#15", "yard/privacy_gate_shut#20",
		"yard/privacy_gate_open", "yard/privacy_gate_push", "yard/privacy_gate_push#5", "yard/privacy_gate_push#10", "yard/privacy_gate_push#15", "yard/privacy_gate_push#20",
		"charred_snag", "charred_leaning", "charred_hollow", "charred_fallen", "charred_stump",   # (Dec 24: ash_wood.gd, sculpted meshes)
		"stone_tree", "stone_pillar_leaning", "slab_mound_small", "slab_mound_large", "slab_ledge_low", "slab_ledge_mid", "slab_ledge_high",   # (Dec 24: ash_rock.gd)
		"dc_wall", "dc_block", "dc_crib", "dc_toy_chest", "dc_bookcase", "dc_track", "dc_train", "dc_mobile",   # (Dec 25: day_care_pieces.gd)
		"yard_garage", "folding_table", "sale_sign", "clothes_rack", "sale_banner", "tree_house", "trampoline", "tube_man",   # (Dec 25: everything_must_go_pieces.gd)
		"tennis_court", "tennis_net", "badminton_court", "badminton_net", "pickle_court", "pickle_net", "pong_table", "pong_net", "umpire_chair", "hot_tub",   # (Dec 25: everything_must_go_pieces.gd)
		"conveyor_belt", "big_wheel"]   # (Dec 25: rides on a path of their own)
# Props that use those helpers too (PropLib.make_visual; "prop:<type>", as --kinds= takes them).
const PROPS := [
		# (Dec 21: the medieval props, medieval_props.gd)
		"prop:med_cauldron", "prop:med_dummy", "prop:med_handcart", "prop:med_stall", "prop:med_lectern", "prop:med_cage",
		"prop:med_bucket", "prop:med_sack", "prop:med_apples", "prop:med_casks", "prop:med_rope", "prop:med_jar",
		"prop:med_workbench", "prop:med_candles", "prop:med_banner", "prop:med_tankard", "prop:med_scarecrow", "prop:med_churn",
		"prop:med_wheel", "prop:med_throne", "prop:outhouse_prop", "prop:powder_keg",   # (the outhouse and the keg: Dec 21)
		"prop:outhouse_prop_timber", "prop:outhouse_prop_holy", "prop:outhouse_prop_garden", "prop:outhouse_prop_boat",   # (Dec 23)
		"prop:outhouse_prop_pine", "prop:outhouse_prop_green", "prop:outhouse_prop_yellow", "prop:outhouse_prop_barn",   # (Dec 24)
		"prop:fruit_watermelon", "prop:fruit_watermelon_cut", "prop:fruit_watermelon_giant", "prop:fruit_pineapple_big", "prop:fruit_bananas_yellow",
		"prop:fruit_bananas_green", "prop:fruit_coconut_pile", "prop:fruit_crate", "prop:fruit_bowl", "prop:fruit_banana_giant",   # (Dec 23: tropical_fruit.gd)
		"prop:sport_basketball", "prop:sport_beachball", "prop:sport_bicycle", "prop:sport_tricycle",   # (Dec 21: sports_props.gd)
		"prop:winter_present_box", "prop:winter_present_tall", "prop:winter_present_flat", "prop:winter_present_round", "prop:winter_sled",   # (Dec 23)
		"prop:acre_cross", "prop:acre_obelisk", "prop:acre_tablet_halo", "prop:acre_tablet_horns", "prop:acre_urn", "prop:acre_leaf_heap",
		"prop:acre_lamp", "prop:acre_basket",   # (Dec 23: acre_props.gd)
		"prop:waiting_chair", "prop:office_chair", "prop:file_box", "prop:water_cooler", "prop:office_plant", "prop:snack_machine", "prop:snack_machine_empty",   # (Dec 26: office_props.gd)
		"prop:halo_stack", "prop:halo_box", "prop:halo_blank", "prop:halo_locker",   # (Dec 26: halo_works_props.gd)
		"prop:beach_lounger", "prop:beach_surfboard", "prop:beach_ring", "prop:beach_cooler", "prop:beach_towels", "prop:beach_basket",   # (Dec 23: beach_props.gd)
		"prop:lost_umbrella_red", "prop:lost_suitcase_brown", "prop:lost_suitcase_teal", "prop:lost_suitcase_burgundy", "prop:lost_backpack_purple", "prop:lost_backpack_olive", "prop:lost_socks_stripes", "prop:lost_marbles",   # (Dec 26: lost_props.gd)
		"prop:tiki_torch",   # (Dec 24)
		"prop:town_grill", "prop:town_grill#1", "prop:town_bin", "prop:beehive_hanging", "prop:trash_can", "prop:trash_can#1", "prop:wheelie_bin",   # (Dec 25: town_props.gd)
		"prop:tv_flat_stand", "prop:tv_flat_stand#1", "prop:tv_flat_mounted", "prop:sandbox_sandcastle#1",   # (Dec 25: flat_tv.gd, sandcastle.gd)
		"prop:choir_music_stand", "prop:choir_chair", "prop:choir_harp", "prop:choir_case", "prop:choir_hat_box",   # (Dec 26: choir_props.gd)
		"prop:elec_monitor", "prop:elec_crt_tv", "prop:elec_tower", "prop:elec_computer", "prop:elec_laptop", "prop:elec_speaker", "prop:elec_boombox", "prop:elec_phone", "prop:elec_console", "prop:elec_arcade",   # (Dec 26: electronics_props.gd)
		"prop:clock_school_mounted", "prop:clock_cuckoo_mounted", "prop:clock_halo_mounted", "prop:clock_horns_mounted", "prop:clock_grandfather", "prop:clock_mantel", "prop:clock_castle", "prop:clock_angel", "prop:clock_coffin",   # (Dec 26: clock_props.gd)
		"prop:toy_chest_blue", "prop:toy_chest_blue#1", "prop:toy_chest_pink", "prop:toy_train", "prop:propane_tank",   # (Dec 27: toy_props.gd; #1: open)
		# (Dec 27: household_props.gd, laundry_props.gd; #1: open, on, folded)
		"prop:house_closet", "prop:house_closet#1", "prop:house_clothes_stack", "prop:house_clothes_stack@2.0", "prop:house_broom", "prop:house_mop_bucket", "prop:house_dustpan", "prop:house_feather_duster", "prop:house_vacuum",
		"prop:house_ironing_board", "prop:house_laundry_basket", "prop:house_fan", "prop:house_sewing_machine", "prop:house_toaster",
		"prop:laundry_washer", "prop:laundry_dryer", "prop:laundry_cart", "prop:laundry_table", "prop:laundry_table#1", "prop:laundry_detergent", "prop:laundry_powder", "prop:laundry_change", "prop:laundry_vending", "prop:laundry_sock_jar",
		"prop:coffee_espresso", "prop:coffee_grinder", "prop:coffee_pourover", "prop:coffee_pastry_dome", "prop:coffee_tip_jar", "prop:coffee_menu_board", "prop:coffee_menu_board#1", "prop:coffee_syrups", "prop:coffee_cup_tower", "prop:coffee_beans", "prop:coffee_latte",   # (Dec 27: coffee_props.gd)
		"prop:market_scale", "prop:market_crate_oranges", "prop:market_crate_peppers", "prop:market_crate_corn", "prop:market_crate_eggplants", "prop:market_eggs", "prop:market_fish", "prop:market_cheese", "prop:market_register", "prop:market_trolley", "prop:market_spices", "prop:market_sunflowers",   # (Dec 27: market_props.gd)
		"prop:carnival_popcorn", "prop:carnival_cotton_candy", "prop:carnival_ducks", "prop:carnival_ring_toss", "prop:carnival_striker", "prop:carnival_balloons", "prop:carnival_teddy", "prop:carnival_goldfish", "prop:carnival_tickets", "prop:carnival_fortune", "prop:carnival_snow_cone",   # (Dec 27: carnival_props.gd)
		"prop:camera_red", "prop:camera_black", "prop:rowboat_red", "prop:rowboat_wood", "prop:lost_umbrella_red#1", "prop:yard_umbrella_red#1",   # (Dec 28: camera_props.gd, boat_props.gd; #1: shut)
		"prop:cutout_angel_medieval", "prop:cutout_angel_modern", "prop:cutout_demon_medieval", "prop:cutout_demon_modern",   # (Dec 29: cutout_props.gd)
		"prop:sport_volleyball", "prop:sport_volleyball_color",   # (Dec 22)
		"prop:sport_tennis_ball", "prop:sport_pickleball", "prop:sport_shuttlecock", "prop:sport_ball_basket", "prop:sport_ball_machine", "prop:sport_racket_bag", "prop:sport_court_bench",   # (Dec 25: net_gear.gd)
		"prop:yard_birdhouse_cedar", "prop:yard_birdhouse_barn", "prop:yard_birdhouse_cottage",
		"prop:yard_umbrella_red", "prop:yard_umbrella_rainbow", "prop:yard_chair_black", "prop:yard_chair_black#1",   # (#1: folded)
		# (Dec 24: pool_props.gd; #1: folded, flat)
		"prop:pool_deck_natural", "prop:pool_sling_blue", "prop:pool_sling_red#1", "prop:pool_lounger_teak", "prop:pool_lounger_white#1", "prop:pool_lounger_leaves", "prop:pool_lawn_green",
		"prop:pool_ducky_yellow", "prop:pool_ducky_devil", "prop:pool_ducky_angel", "prop:pool_float_yellow", "prop:pool_float_pink", "prop:pool_ring_candy",
		"prop:pool_ring_donut", "prop:pool_ring_wave", "prop:pool_ball_sunset", "prop:pool_mattress_rainbow", "prop:pool_noodles",
		# (Dec 20: the tools, tool_props.gd)
		"prop:tool_axe_felling", "prop:tool_axe_medieval", "prop:tool_axe_maul", "prop:tool_axe_block", "prop:tool_hammer_claw",
		"prop:tool_hammer_sledge", "prop:tool_hammer_smith", "prop:tool_hammer_mallet", "prop:tool_pickaxe", "prop:tool_pickaxe_medieval",
		"prop:tool_tongs", "prop:tool_tongs_hot", "prop:tool_tongs_rack", "prop:tool_chisel", "prop:tool_chisel_roll",
		"prop:tool_brush", "prop:tool_brush_medieval", "prop:tool_paint_white", "prop:tool_paint_red", "prop:tool_saw",
		"prop:tool_saw_bow", "prop:tool_spade", "prop:tool_spade_medieval", "prop:tool_wrench", "prop:tool_screwdriver",
		"prop:tool_pliers", "prop:tool_level", "prop:tool_drill", "prop:tool_drill_brace", "prop:tool_plane",
		"prop:tool_crowbar", "prop:tool_trowel", "prop:tool_bellows", "prop:tool_anvil", "prop:tool_grindstone",
		"prop:tool_box", "prop:tool_box_medieval", "prop:tool_sawhorse", "prop:tool_nails", "prop:tool_tape",
		"prop:band_bagpipes", "prop:band_harpsichord", "prop:band_lute",   # (Dec 20: band_early.gd)
		"prop:bakery_baguette", "prop:bakery_loaf", "prop:bread_basket", "prop:cake_layer", "prop:cake_tiered",
		"prop:cakie", "prop:cheese_grater", "prop:donut_tower", "prop:dungeon/candle", "prop:dungeon/candle_lit",
		"prop:dungeon/candle_melted", "prop:dungeon/candle_thin", "prop:dungeon/candle_thin_lit",
		"prop:dungeon/candle_triple", "prop:dungeon/chest", "prop:dungeon/chest_gold", "prop:dungeon/keg",
		"prop:dungeon/key", "prop:dungeon/keyring", "prop:dungeon/plate_food_A", "prop:dungeon/plate_food_B",
		"prop:dungeon/trunk_large_A", "prop:dungeon/trunk_large_B", "prop:dungeon/trunk_large_C",
		"prop:dungeon/trunk_medium_A", "prop:dungeon/trunk_medium_B", "prop:dungeon/trunk_medium_C",
		"prop:dungeon/trunk_small_A", "prop:dungeon/trunk_small_B", "prop:dungeon/trunk_small_C", "prop:flour_sack",
		"prop:honey_pot", "prop:medieval/flag_blue", "prop:medieval/target", "prop:medieval/weaponrack",
		"prop:bookshelf_low_plain", "prop:bookcase_tall_plain", "prop:bookshelf_low_modern", "prop:bookcase_tall_modern",
		"prop:bookshelf_low_medieval", "prop:bookcase_tall_medieval", "prop:bookshelf_low_holy", "prop:bookcase_tall_holy",
		"prop:bookshelf_low_hell", "prop:bookcase_tall_hell",   # (Dec 20: bookshelves.gd)
		"prop:pokey_cactus", "prop:potion_eye_jar", "prop:potion_jar_squat", "prop:potion_jar_tall",
		"prop:potion_test_tubes", "prop:potion_vial_large", "prop:restaurant/chair_A", "prop:restaurant/chair_B",
		"prop:restaurant/crate_carrots", "prop:restaurant/crate_ham", "prop:restaurant/crate_onions",
		"prop:restaurant/crate_tomatoes", "prop:restaurant/cuttingboard", "prop:restaurant/dishrack",
		"prop:restaurant/dishrack_plates", "prop:restaurant/food_dinner", "prop:restaurant/food_ingredient_carrot",
		"prop:restaurant/food_ingredient_ham", "prop:restaurant/food_ingredient_ham_cooked",
		"prop:restaurant/food_ingredient_ham_trash", "prop:restaurant/food_ingredient_onion",
		"prop:restaurant/food_ingredient_tomato", "prop:restaurant/fridge_A", "prop:restaurant/fridge_A_decorated",
		"prop:restaurant/fridge_B", "prop:restaurant/kitchentable_sink", "prop:restaurant/kitchentable_sink_large",
		"prop:restaurant/oven", "prop:restaurant/pot_A", "prop:restaurant/pot_A_stew", "prop:restaurant/pot_B",
		"prop:restaurant/pot_B_stew", "prop:restaurant/pot_large", "prop:restaurant/stove_multi",
		"prop:restaurant/stove_single", "prop:rocket_big", "prop:rocket_classic", "prop:rocket_halo",
		"prop:rocket_heart", "prop:rocket_horns", "prop:rocket_palm", "prop:rocket_ring", "prop:rocket_small",
		"prop:rocket_sparkler", "prop:rocket_spiral", "prop:rocket_star", "prop:rocket_willow",
		"prop:sandbox_excavator", "prop:sandbox_sandcastle", "prop:sandbox_shovel", "prop:server_rack",
		"prop:stand_mixer", "prop:weapon_angel_spear", "prop:weapon_angel_sword", "prop:weapon_crossbow", "prop:weapon_lance", "prop:weapon_shield_round",
		"prop:weapon_demon_blade", "prop:weapon_flail", "prop:weapon_flail_triple", "prop:weapon_greatsword",
		"prop:weapon_longbow", "prop:weapon_pitchfork", "prop:weapon_quiver", "prop:weaponrack_armed"]
const WELD := 2000.0          # corners closer than 0.5 mm are one corner
const MIN_AREA := 0.0002      # a hole smaller than ~1.4 x 1.4 cm is not worth a look
const DIST := [0.35, 1.2]     # how far the test cameras stand from what they look at
const RAY_LAYER := 1 << 19
# The ray target is a copy of the building this many times its size; `_ray` and `_open_air`'s ball match it.
# GodotPhysics takes a triangle for edge-on and lets the ray through when ray length x twice its area x the cosine is
# under 1e-5. At life size and 0.35 m that is every triangle under 0.1 to 0.2 cm2: rays went straight through small
# bolts, rivets and domes and met the back of whatever lay behind (Dec 23). All that isn't asked of RAY_LAYER stays
# life size, the building's own walls (layer 1) included.
const RAY_SCALE := 20.0
# Added to every point `_look` aims at: a ray running exactly along a seam (a model's middle, x = 0 or z = 0) can miss
# the triangles on both sides of it. Three different numbers, so diagonal rays leave diagonal seams too.
const AIM_NUDGE := Vector3(0.0004, 0.0003, -0.0005)
const SHEET := 0.0002         # a front and a back closer than this are one sheet drawn from both sides (`_ray`)
const CAM_CLEAR := 0.06      # (the game's camera is a 0.2 m ball, and no eye stands inside a gap thinner than this)

# Open on purpose: [kind, what ("hole" / "flipped" / "inverted"), where (building space), within m, why].
const ALLOWED := [
	# (an open bell: the chapel bell is a turned shell, its inside a single-sided surface you look up into)
]

var failures := 0
var verbose := false
var near := Vector3.INF   # --near=x,y,z: only what is within 0.5 m of there, every ray printed
var swap := ""   # --swap=res://path.gd: draw the dressing with that copy of the kind's script (e.g. one from git)
var show_all := false
var under := false   # (set per kind: structures also get the underside check, `_underside`)
var flat := false    # (set per kind: FLAT_KINDS also get the same-plane check, `_same_plane`)
var flat_box := {}    # (_flat_seen: each welded part's box and triangles)
var flat_tris := {}
var cur_kind := ""
var flat_list := false   # --flat: the same-plane check on every kind (to count them; FLAT_KINDS fail on any)
var detail := false   # --detail: each finding's loop and the box of the part it is on (to find it in the code)
var known_hit := {}   # which KNOWN lines matched something this run
var dirs: Array[Vector3] = []

# One building's triangles.
var pos := PackedVector3Array()      # welded corners
var tv := PackedInt32Array()         # 3 corner ids a triangle
var tcull := PackedByteArray()       # 0 single-sided (cull back), 1 cull front, 2 double-sided
var tveil := PackedByteArray()       # 1: see-through and leaves no depth (a flame and its halo in one plane don't fight)
var tsrc := PackedInt32Array()       # which surface it came from (srcs)
var tn := PackedVector3Array()       # front-facing normal (unit; zero for a degenerate triangle)
var srcs: PackedStringArray = []
var tcomp := PackedInt32Array()      # welded part a triangle belongs to
var last_cam := []   # the first ray that saw through: [camera, aimed at]
# The air a camera can reach: a grid of VOX cells over the building, cells a drawn face passes through blocked,
# flooded from outside (an attic, a wall's cavity, the inside of a closed cabinet are never reached).
const VOX := 0.2
var g_org := Vector3.ZERO
var g_n := Vector3i.ZERO
var g_cell := PackedByteArray()   # 0 unreached air, 1 drawn face, 2 outside air


func _initialize() -> void:
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				if x != 0 or y != 0 or z != 0:
					dirs.append(Vector3(x, y, z).normalized())
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _run() -> void:
	var kinds: Array = KINDS + MODELS + PROPS + ROWS
	var looks := [0, 1, 2, 3]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kinds="):
			kinds = Array(a.substr(8).split(","))
		elif a.begins_with("--looks="):
			looks = []
			for s in a.substr(8).split(","):
				looks.append(int(s))
		elif a.begins_with("--near="):
			var n := a.substr(7).split(",")
			near = Vector3(float(n[0]), float(n[1]), float(n[2]))
			verbose = true
		elif a == "--verbose":
			verbose = true
		elif a == "--all":
			show_all = true
		elif a == "--detail":
			detail = true
		elif a == "--flat":
			flat_list = true
		elif a.begins_with("--swap="):
			swap = a.substr(7)
	var t_all := Time.get_ticks_msec()
	for kind in kinds:
		var seen_geo := {}
		var all := looks == [0, 1, 2, 3]
		# (the outhouse has twelve, nine of them shapes of their own: Dec 24. A prop has none: once is enough. A clock whose pendulum swings came
		# out a little different each time, and was looked at once or four times as chance would have it: Dec 29)
		for look in (range(HB.Outhouse.LOOKS.size()) if all and kind == "outhouse" else [0] if all and kind.begins_with("prop:") else looks):
			var t0 := Time.get_ticks_msec()
			Rides.preview_time = float(kind.get_slice(":at", 1)) if ":at" in kind else -1.0   # (it stands there for the whole scan)
			var b: Node3D
			if kind.begins_with("prop:"):
				b = Node3D.new()
				b.add_child(PropLib.make_visual(PropLib.with_state(kind.substr(5), int(kind.get_slice("#", 1)) if "#" in kind else 0)))
			elif kind.begins_with("border:"):
				var rk: String = kind.substr(7).trim_suffix("+rough")
				var rs: Vector3 = GroundBlock.DEFAULT_SIZES[rk]
				b = GroundBlock.make(rk, Vector3(ROW_LENGTHS[look], rs.y, rs.z), Color.WHITE, 0, kind.ends_with("+rough"))
				_fill(b)
			elif kind.ends_with(":furled"):   # (an umbrella that folds up: parasol_fold.gd)
				b = HB.make(kind.trim_suffix(":furled"), look)
				b.get_node("Fold").set_open(true, true)   # (as a door, a furled one is an open one)
			elif ":at" in kind:   # (what goes by the clock of the rides, so many seconds from its start)
				b = HB.make(kind.get_slice(":at", 0), look)
				for c in b.find_children("*", "Node3D", true, false):
					if c.has_method("go"):
						c.go(Rides.preview_time)
			elif "#" in kind:
				Models.set_style({"style": int(kind.get_slice("#", 1))})
				b = Models.make_structure(kind.get_slice("#", 0), Vector3.ONE, look)
				Models.set_style({})
			else:
				b = Models.make_structure(kind, Vector3.ONE, look) if "/" in kind else HB.make(kind, look)
			under = kind in UNDER_KINDS
			flat = kind in FLAT_KINDS or flat_list
			cur_kind = kind
			if swap != "":   # (an older copy of the kind's script draws the dressing: does the check find what Ted saw?)
				for c in b.get_children():
					if c.name != "Mesh" and c.name != "Body":
						c.free()
				load(swap).dress(b, look)
			root.add_child(b)
			_gather(b)
			var geo := "%d_%d_%.3f" % [tv.size(), pos.size(), _pos_sum()]
			if seen_geo.has(geo):   # (a look that only changes colours: same triangles, nothing new to find)
				print("  %s look %d: same triangles as look %d" % [kind, look, seen_geo[geo]])
				b.free()
				continue
			seen_geo[geo] = look
			var found := await _scan(b)
			found.append_array(Ties.find(b))
			var bad := 0
			var known := 0
			for f in found:
				var why := _allowed(kind, f)
				var tag := "allowed"
				if why == "":
					why = _known(kind, f)
					tag = "known"
					if why != "":
						known += 1
				if why == "":
					bad += 1
				if why == "" or show_all:
					print("  %s %s look %d: %s at %s (%s), %.0f cm across, seen through from %s%s" % [("FLICKER" if f["what"] in ["same plane", "tied projection"] else "SEE-THROUGH") if why == "" else tag, kind, look, f["what"],
							_v(f["at"]), f["src"], f["size"] * 100.0, f["from"], "" if why == "" else " [" + why + "]"])
					if detail and f.has("comp"):
						print("      %s; part %s" % [f.get("info", ""), _part_box(f["comp"])])
					if verbose or OS.get_cmdline_user_args().has("--shots"):
						print("SHOT %s|%d|%s|%s" % [kind, look, _c(f["cam"][0]), _c(f["cam"][1])])
			if known > 0:
				print("  %s look %d: %d known, not fixed yet (tests/faces_known.gd)" % [kind, look, known])
			check(bad == 0, "%s look %d: nothing to see through (%d triangles, %d candidates, %d ms)" % [kind, look,
					tv.size() / 3, found.size(), Time.get_ticks_msec() - t0])
			b.free()
	if looks.size() >= 4 and near == Vector3.INF and swap == "":   # (a whole run: say which known lines found nothing)
		for i in KNOWN.LIST.size():
			var a: Array = KNOWN.LIST[i]
			if kinds.has(a[0]) and not known_hit.has(i):
				print("  fixed? tests/faces_known.gd line %d (%s %s at %s) matched nothing: take it out" % [i + 11, a[0], a[1], _v(a[2])])
	print("faces check took %.1f s" % ((Time.get_ticks_msec() - t_all) / 1000.0))
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)


func _v(p: Vector3) -> String:
	return "(%.2f, %.2f, %.2f)" % [p.x, p.y, p.z]


func _pos_sum() -> float:
	var s := 0.0
	for i in range(0, pos.size(), 7):
		s += pos[i].x + pos[i].y * 1.3 + pos[i].z * 1.7
	return s


func _known(kind: String, f: Dictionary) -> String:
	for i in KNOWN.LIST.size():
		var a: Array = KNOWN.LIST[i]
		if a[0] == kind and a[1] == f["what"] and (f["at"] as Vector3).distance_to(a[2]) <= a[3]:
			known_hit[i] = true
			return a[4]
	return ""


func _allowed(kind: String, f: Dictionary) -> String:
	if f["what"] == "open underneath" and UNDER_KNOWN.has(kind):
		return UNDER_KNOWN[kind]
	for a in ALLOWED:
		if a[0] == kind and a[1] == f["what"] and (f["at"] as Vector3).distance_to(a[2]) <= a[3]:
			return a[4]
	return ""


# 0 single-sided, 1 cull front, 2 double-sided, -1 not drawn as a surface (billboards, shadow-only)
static func cull_of(mat: Material) -> int:
	if mat is BaseMaterial3D:
		if mat.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED:
			return -1
		return [0, 1, 2][mat.cull_mode]
	if mat is ShaderMaterial and mat.shader != null:
		var code: String = mat.shader.code
		var rm := ""
		var at := code.find("render_mode")
		if at >= 0:
			rm = code.substr(at, code.find(";", at) - at)
		if rm.contains("cull_disabled"):
			return 2
		if code.contains("MODELVIEW_MATRIX =") or code.contains("MODELVIEW_MATRIX=") or rm.contains("billboard"):
			return -1
		return 1 if rm.contains("cull_front") else 0
	return 0


# Blended and writing no depth: two such faces in one plane are drawn one over the other, always the same way.
static func _veil(mat: Material) -> bool:
	if mat is BaseMaterial3D:
		return mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and mat.depth_draw_mode != BaseMaterial3D.DEPTH_DRAW_ALWAYS
	if mat is ShaderMaterial and mat.shader != null:
		var code: String = mat.shader.code
		if code.contains("depth_draw_always") or code.contains("depth_prepass_alpha") or code.contains("ALPHA_SCISSOR"):
			return false
		return code.contains("depth_draw_never") or code.contains("blend_add") or code.contains("ALPHA =")
	return false


func _gather(b: Node3D) -> void:
	pos = PackedVector3Array()
	tv = PackedInt32Array()
	tcull = PackedByteArray()
	tveil = PackedByteArray()
	tsrc = PackedInt32Array()
	srcs = []
	var weld := {}
	var inv := b.global_transform.affine_inverse()
	var lists := []   # [mesh, [transforms], material_override, node]
	for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null and mi.is_visible_in_tree() and mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			lists.append([mi.mesh, [inv * mi.global_transform], mi])
	for mm: MultiMeshInstance3D in b.find_children("*", "MultiMeshInstance3D", true, false):
		var m: MultiMesh = mm.multimesh
		if m == null or m.mesh == null or not mm.is_visible_in_tree() or m.transform_format != MultiMesh.TRANSFORM_3D:
			continue
		var xs := []
		var n := m.instance_count if m.visible_instance_count < 0 else m.visible_instance_count
		for i in n:
			xs.append(inv * mm.global_transform * m.get_instance_transform(i))
		lists.append([m.mesh, xs, mm])
	for l in lists:
		var mesh: Mesh = l[0]
		var gi: GeometryInstance3D = l[2]
		for s in mesh.get_surface_count():
			if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var mat: Material = gi.material_override
			if mat == null and gi is MeshInstance3D:
				mat = (gi as MeshInstance3D).get_surface_override_material(s)
			if mat == null:
				mat = mesh.surface_get_material(s)
			var cull := cull_of(mat)
			if cull < 0:
				continue
			var veil := 1 if _veil(mat) else 0
			var sname: String = (mesh as ArrayMesh).surface_get_name(s) if mesh is ArrayMesh else ""
			var name := "%s/%s" % [b.get_path_to(gi), sname if sname != "" else "surface %d" % s]
			srcs.append(name)
			var si := srcs.size() - 1
			var arr := mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			if idx == null or (idx as PackedInt32Array).size() == 0:
				idx = PackedInt32Array(range(vs.size()))
			for xf: Transform3D in l[1]:
				var flip := xf.basis.determinant() < 0.0
				var ids := PackedInt32Array()
				ids.resize(vs.size())
				for i in vs.size():
					var p: Vector3 = xf * vs[i]
					var key := Vector3i(roundi(p.x * WELD), roundi(p.y * WELD), roundi(p.z * WELD))
					var id = weld.get(key)
					if id == null:
						id = pos.size()
						weld[key] = id
						pos.append(p)
					ids[i] = id
				for t in range(0, idx.size() - 2, 3):
					var a: int = ids[idx[t]]
					var c1: int = ids[idx[t + 1]]
					var c2: int = ids[idx[t + 2]]
					if a == c1 or a == c2 or c1 == c2:
						continue
					if flip:
						var x := c1
						c1 = c2
						c2 = x
					tv.append(a)
					tv.append(c1)
					tv.append(c2)
					tcull.append(cull)
					tveil.append(veil)
					tsrc.append(si)
	tn = PackedVector3Array()
	tn.resize(tv.size() / 3)
	for t in tv.size() / 3:
		var a := pos[tv[t * 3]]
		# Godot draws clockwise triangles as front faces: the front is (c - a) x (b - a)
		var n := (pos[tv[t * 3 + 2]] - a).cross(pos[tv[t * 3 + 1]] - a)
		tn[t] = n.normalized() if n.length_squared() > 1e-14 else Vector3.ZERO


func _find(par: PackedInt32Array, i: int) -> int:
	while par[i] != i:
		par[i] = par[par[i]]
		i = par[i]
	return i


func _scan(b: Node3D) -> Array:
	var nt := tv.size() / 3
	# welded parts
	var par := PackedInt32Array(range(pos.size()))
	for t in nt:
		var r0 := _find(par, tv[t * 3])
		for k in [1, 2]:
			var r1 := _find(par, tv[t * 3 + k])
			if r1 != r0:
				par[r1] = r0
	tcomp = PackedInt32Array()
	tcomp.resize(nt)
	for t in nt:
		tcomp[t] = _find(par, tv[t * 3])
	# edges: how many triangles use each, and which way round
	var cnt := {}
	var dsum := {}
	var etri := {}
	for t in nt:
		for k in 3:
			var a := tv[t * 3 + k]
			var c := tv[t * 3 + (k + 1) % 3]
			var key := (mini(a, c) << 22) | maxi(a, c)
			cnt[key] = cnt.get(key, 0) + 1
			dsum[key] = dsum.get(key, 0) + (1 if a < c else -1)
			etri[key] = t
	# the triangles as a ray target (face_index = triangle), RAY_SCALE times their size
	var faces := PackedVector3Array()
	faces.resize(nt * 3)
	for i in nt * 3:
		faces[i] = pos[tv[i]] * RAY_SCALE
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var body := StaticBody3D.new()
	body.collision_layer = RAY_LAYER
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	b.add_child(body)
	await physics_frame
	await physics_frame
	var space := b.get_world_3d().direct_space_state
	_flood()

	var found := []
	# --- holes: open edges of single-sided triangles, chained into loops
	var bpar := {}
	var bedges := []
	for key in cnt:
		if cnt[key] != 1:
			continue
		var t: int = etri[key]
		if tcull[t] == 2:
			continue
		var a: int = key >> 22
		var c: int = key & 0x3FFFFF
		# (the way round it runs in its triangle)
		for k in 3:
			if tv[t * 3 + k] == c and tv[t * 3 + (k + 1) % 3] == a:
				var x := a
				a = c
				c = x
				break
		bedges.append([a, c, t])
		bpar[a] = bpar.get(a, a)
		bpar[c] = bpar.get(c, c)
		var ra := _bfind(bpar, a)
		var rc := _bfind(bpar, c)
		if ra != rc:
			bpar[rc] = ra
	var chains := {}
	for e in bedges:
		var r := _bfind(bpar, e[0])
		if not chains.has(r):
			chains[r] = []
		chains[r].append(e)
	for r in chains:
		var es: Array = chains[r]
		var cen := Vector3.ZERO
		var wsum := 0.0
		for e in es:
			var l := pos[e[0]].distance_to(pos[e[1]])
			cen += (pos[e[0]] + pos[e[1]]) * 0.5 * l
			wsum += l
		if wsum <= 0.0:
			continue
		cen /= wsum
		var nrm := Vector3.ZERO
		var ext := 0.0
		for e in es:
			nrm += (pos[e[0]] - cen).cross(pos[e[1]] - cen)
			ext = maxf(ext, pos[e[0]].distance_to(cen))
		var area := nrm.length() * 0.5
		if area < MIN_AREA or area < 0.05 * ext * ext:
			continue   # (a crack between parts that meet without sharing corners: no width, nothing to see)
		var pts := [cen]
		if ext > 0.03:
			for k in 4:
				var e: Array = es[k * es.size() / 4]
				pts.append(cen.lerp(pos[e[0]], 0.5))
				if ext > 0.06:   # (just inside the rim: a gap between a lid or a lining and the rim it sits in)
					pts.append(cen.lerp(pos[e[0]], 0.96))
		if near != Vector3.INF and cen.distance_to(near) > 0.5:
			continue
		if cen.y < 0.0 and srcs[tsrc[es[0][2]]].contains("/Sole/"):
			continue   # (a village sole's outline lies under the ground: it is open on purpose, and probing round it only
			           # finds what was never in reach of a camera; the underside rays check it)
		if verbose:
			print("  hole at %s, %d edges, area %.4f, normal %s, src %s, first edge %s - %s" % [_v(cen), es.size(), area, _v(nrm.normalized()), srcs[tsrc[es[0][2]]], _v(pos[es[0][0]]), _v(pos[es[0][1]])])
		var hit := _look(space, b, pts, nrm.normalized(), tcomp[es[0][2]], ext)
		if hit != "":
			found.append({"what": "hole", "at": cen, "size": ext * 2.0, "src": srcs[tsrc[es[0][2]]], "from": hit, "cam": last_cam, "info": "loop normal %s, %d edges, first %s - %s" % [_v(nrm.normalized()), es.size(), _v(pos[es[0][0]]), _v(pos[es[0][1]])], "comp": tcomp[es[0][2]]})
	# --- flipped: an edge two triangles share, both running it the same way
	var fpar := {}
	var fed := []
	for key in cnt:
		if cnt[key] == 2 and absi(dsum[key]) == 2 and tcull[etri[key]] != 2:
			var a: int = key >> 22
			var c: int = key & 0x3FFFFF
			fed.append([a, c, etri[key]])
			fpar[a] = fpar.get(a, a)
			fpar[c] = fpar.get(c, c)
			var ra := _bfind(fpar, a)
			var rc := _bfind(fpar, c)
			if ra != rc:
				fpar[rc] = ra
	var fch := {}
	for e in fed:
		var r := _bfind(fpar, e[0])
		if not fch.has(r):
			fch[r] = []
		fch[r].append(e)
	for r in fch:
		var es: Array = fch[r]
		var cen := Vector3.ZERO
		var ext := 0.0
		for e in es:
			cen += (pos[e[0]] + pos[e[1]]) * 0.5
		cen /= es.size()
		for e in es:
			ext = maxf(ext, pos[e[0]].distance_to(cen))
		if ext < 0.003:
			continue
		# aim at the triangles either side of the clash
		var pts := []
		for e in es.slice(0, 4):
			var t: int = e[2]
			pts.append((pos[tv[t * 3]] + pos[tv[t * 3 + 1]] + pos[tv[t * 3 + 2]]) / 3.0)
		if near != Vector3.INF and cen.distance_to(near) > 0.5:
			continue
		if verbose:
			for e in es.slice(0, 6):
				print("  flipped edge %s - %s (tri %s %s %s)" % [_v(pos[e[0]]), _v(pos[e[1]]), _v(pos[tv[e[2] * 3]]), _v(pos[tv[e[2] * 3 + 1]]), _v(pos[tv[e[2] * 3 + 2]])])
				for t2 in nt:
					var ids3 := [tv[t2 * 3], tv[t2 * 3 + 1], tv[t2 * 3 + 2]]
					if ids3.has(e[0]) and ids3.has(e[1]):
						print("      in %s: %s %s %s" % [srcs[tsrc[t2]], str(pos[ids3[0]]), str(pos[ids3[1]]), str(pos[ids3[2]])])
		var hit := _look(space, b, pts, Vector3.ZERO, tcomp[es[0][2]], maxf(ext, 0.05))
		if hit != "":
			found.append({"what": "flipped", "at": cen, "size": ext * 2.0, "src": srcs[tsrc[es[0][2]]], "from": hit, "cam": last_cam, "comp": tcomp[es[0][2]]})
	# --- inverted: a closed part (no open edge) whose faces all point inward
	var vol := {}
	var org := {}
	var open := {}
	var cbox := {}
	for e in bedges:
		open[tcomp[e[2]]] = true
	for t in nt:
		var cp := tcomp[t]
		if tcull[t] == 2 or open.has(cp):
			continue
		var a := pos[tv[t * 3]]
		if not cbox.has(cp):
			cbox[cp] = AABB(a, Vector3.ZERO)
		# (measured from the part's own first corner: from the building's origin a 1 cm part's volume was lost in
		# float32 rounding and a sound gem read as "inverted")
		var o: Vector3 = (cbox[cp] as AABB).position if not org.has(cp) else org[cp]
		org[cp] = o
		var ra := a - o
		var rb := pos[tv[t * 3 + 1]] - o
		var rc := pos[tv[t * 3 + 2]] - o
		vol[cp] = vol.get(cp, 0.0) + ra.dot(rc.cross(rb)) / 6.0
		cbox[cp] = (cbox[cp] as AABB).expand(a)
	for cp in vol:
		if vol[cp] < -1e-7:
			var bx: AABB = cbox[cp]
			var t0 := tcomp.find(cp)
			var hit := _look(space, b, [bx.get_center()], Vector3.ZERO, cp, bx.size.length())
			if hit != "":
				found.append({"what": "inverted", "at": bx.get_center(), "size": bx.size.length(), "src": srcs[tsrc[t0]], "from": hit, "cam": last_cam})
	if under:
		found.append_array(_underside(space))
	if flat:
		var sp := _same_plane()
		if FLAT_KNOWN.has(cur_kind) and sp.size() <= FLAT_KNOWN[cur_kind] and not flat_list:
			print("  %s: %d same-plane spots, known (at most %d)" % [cur_kind, sp.size(), FLAT_KNOWN[cur_kind]])
		else:
			found.append_array(sp)
	body.free()
	return found


# Flicker (Ted, Dec 17: the lumber mill "flickers a little between different wall-states ... coloring differences
# around the window and framing": its window sills and heads, and the rails, lay in the plaster's own plane; the
# gallery's corner posts were drawn twice; beams crossing at the corners shared their faces). Two triangles facing
# the same way, within 3 mm of one plane, that overlap by more than 4 cm2 fight in the depth buffer. A pair only
# counts where a camera could see it: not inside another closed part (two beams crossing in a post never show).
# Two faces of one part (joined across shared edges) are not counted: one helper, one colour, alike either way.
# One finding per 0.5 m and facing. FLAT_KINDS fail on any; --flat counts them on every kind.
const FLAT_KINDS := UNDER_KINDS + ["holy_windmill", "hell_windmill", "volley_net", "volley_sand", "volley_gym",
		"lamp_post_1", "lamp_post_2", "lamp_post_3", "lamp_post_5", "firepit_stone", "firepit_paver", "firepit_bowl",
		"tennis_court", "tennis_net", "badminton_court", "badminton_net", "pickle_court", "pickle_net", "pong_table", "pong_net", "umpire_chair", "hot_tub",
		"village/sign_tavern", "village/sign_cobbler", "village/sign_baker", "village/sign_smith", "village/sign_locksmith", "village/sign_fishmonger",   # (Dec 29: village_street.gd, ceiling_lamps.gd)
		"village/sign_crossroads", "village/sign_notice", "village/sign_stake", "village/wagon_covered", "village/wagon_hay", "village/wagon_coach", "village/wagon_broken",
		"chandelier_wheel", "ceiling_enamel", "ceiling_globes"]   # (every village model: refined_village_a.gd `unfight`; Dec 22: the mills)
# Left after `unfight` (Dec 17: 1,106 spots on the village set down to these): at most this many a kind, so a new one
# still fails. The church's stone is left as built (see refined_village_a.gd `_build`). Take a kind out at 0.
const FLAT_KNOWN := {"medieval/building_church_blue": 64, "medieval/building_stage_C": 2}


func _same_plane() -> Array:
	var nt := tv.size() / 3
	flat_box = {}
	flat_tris = {}
	# parts as refined_village_a.gd `unfight` sees them: triangles joined across shared edges. Two faces of one part come
	# from one helper in one colour and shade alike either way, so they are not counted.
	var epar := PackedInt32Array(range(nt))
	var edge := {}
	for t in nt:
		for k in 3:
			var a := tv[t * 3 + k]
			var c := tv[t * 3 + (k + 1) % 3]
			var key := Vector2i(mini(a, c), maxi(a, c))
			var o = edge.get(key)
			if o == null:
				edge[key] = t
			else:
				var ra := _find(epar, t)
				var ro := _find(epar, o)
				if ra != ro:
					epar[ro] = ra
	for t in nt:
		epar[t] = _find(epar, t)
	var buckets := {}
	for t in nt:
		var n := tn[t]
		if n == Vector3.ZERO or tcull[t] == 1:
			continue
		var key := Vector4i(roundi(n.x * 40.0), roundi(n.y * 40.0), roundi(n.z * 40.0), floori(n.dot(pos[tv[t * 3]]) / 0.003))
		if not buckets.has(key):
			buckets[key] = PackedInt32Array()
		buckets[key].append(t)
	var cells := {}
	for key: Vector4i in buckets:
		var mine: PackedInt32Array = buckets[key]
		var near := mine.duplicate()
		var up := Vector4i(key.x, key.y, key.z, key.w + 1)
		if buckets.has(up):
			near.append_array(buckets[up])
		for i in mine.size():
			var t1 := mine[i]
			var n := tn[t1]
			var a1 := pos[tv[t1 * 3]]
			var d1 := n.dot(a1)
			if n.y < -0.9 and a1.y < 0.01:
				continue   # (undersides on the ground: never seen)
			var ax := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
			var ay := n.cross(ax)
			var q1 := PackedVector2Array()
			for k in 3:
				q1.append(Vector2(pos[tv[t1 * 3 + k]].dot(ax), pos[tv[t1 * 3 + k]].dot(ay)))
			for j in range(i + 1, near.size()):
				var t2 := near[j]
				if epar[t2] == epar[t1] or (tveil[t1] == 1 and tveil[t2] == 1) or n.dot(tn[t2]) < 0.9995 or absf(n.dot(pos[tv[t2 * 3]]) - d1) > 0.003:
					continue
				var q2 := PackedVector2Array()
				for k in 3:
					q2.append(Vector2(pos[tv[t2 * 3 + k]].dot(ax), pos[tv[t2 * 3 + k]].dot(ay)))
				for poly: PackedVector2Array in Geometry2D.intersect_polygons(q1, q2):
					var area := 0.0
					var cen := Vector2.ZERO
					for k in poly.size():
						area += poly[k].cross(poly[(k + 1) % poly.size()]) * 0.5
						cen += poly[k]
					area = absf(area)
					if area < 0.0004:
						continue
					cen /= poly.size()
					var p := ax * cen.x + ay * cen.y + n * d1
					var ck := Vector4i(floori(p.x * 2.0), floori(p.y * 2.0), floori(p.z * 2.0), key.x * 10000 + key.y * 100 + key.z)
					if cells.has(ck):
						cells[ck]["size"] += area
						continue
					if not _flat_seen(p, n):
						continue
					cells[ck] = {"what": "same plane", "at": p, "size": area, "src": "%s | %s" % [srcs[tsrc[t1]], srcs[tsrc[t2]]], "from": "facing " + _v(n), "cam": [p + n, p]}
	var out := []
	for ck in cells:
		cells[ck]["size"] = sqrt(cells[ck]["size"])   # (reported as the side of a square of that area)
		out.append(cells[ck])
	return out


# Seen unless 4 mm in front of it is inside a closed part (two beams crossing in a post; a rail's end in a wall):
# crossings of that part's faces counted along two rays, odd both ways. (Rays out from it to open air were fooled by
# parts that overlap: from inside a post the first face met can be the front of the plate the post stands in.)
func _flat_seen(p: Vector3, n: Vector3) -> bool:
	var o := p + n * 0.004
	if o.y < -0.001:
		return false   # (under the ground)
	if flat_box.is_empty():
		for t in tv.size() / 3:
			var cp := tcomp[t]
			if not flat_box.has(cp):
				flat_box[cp] = AABB(pos[tv[t * 3]], Vector3.ZERO)
				flat_tris[cp] = PackedInt32Array()
			for k in 3:
				flat_box[cp] = (flat_box[cp] as AABB).expand(pos[tv[t * 3 + k]])
			flat_tris[cp].append(t)
	for cp in flat_box:
		if not (flat_box[cp] as AABB).grow(0.001).has_point(o):
			continue
		var inside := true
		for d: Vector3 in [Vector3(0.31, 0.83, 0.46).normalized(), Vector3(-0.52, 0.27, -0.81).normalized()]:
			var hits := 0
			for t: int in flat_tris[cp]:
				if Geometry3D.ray_intersects_triangle(o, d, pos[tv[t * 3]], pos[tv[t * 3 + 1]], pos[tv[t * 3 + 2]]) != null:
					hits += 1
			if hits % 2 == 0:
				inside = false
				break
		if inside:
			return false
	return true


# Seen from below (Ted, Dec 17: the archery range "does not render properly from beneath": on a sculpted slope the land
# drops away under a building's edge and Creative's camera looks up into it). The rest of this check treats the ground
# as closed; here rays come up through y = 0 under the model, straight up and at 45 degrees, and a spot where two or
# more of them meet the BACK of a single-sided face first is open underneath. Reported once per square metre.
# Closed from below so far: the village buildings built by refined_village_a/b.gd (their shared `sole`). Still open
# underneath (Dec 17, not fixed): the town buildings A-H, the crypt, refined_village_c's walls and fences, the dungeon's
# walls and rubble, the coin hoard. Add a kind here once it is closed.
const UNDER_KINDS := ["medieval/tent", "medieval/tent#1", "medieval/tent#2", "medieval/building_well_blue", "medieval/building_home_A_blue",
		"medieval/building_home_B_blue", "medieval/building_church_blue", "medieval/building_tavern_blue",
		"medieval/building_market_blue", "medieval/building_barracks_blue", "medieval/building_blacksmith_blue",
		"medieval/building_archeryrange_blue", "medieval/building_castle_blue", "medieval/building_tower_A_blue",
		"medieval/building_tower_B_blue", "medieval/building_tower_base_blue", "medieval/building_tower_catapult_blue",
		"medieval/building_windmill_blue", "medieval/building_watermill_blue", "medieval/building_lumbermill_blue",
		"medieval/building_mine_blue", "medieval/building_grain", "medieval/building_bridge_A", "medieval/building_bridge_B",
		"medieval/building_scaffolding", "medieval/building_stage_A", "medieval/building_stage_B", "medieval/building_stage_C",
		"medieval/building_destroyed", "medieval/building_dirt"]
# Still open from below after the sole, on purpose or not fixed yet (Dec 17): a known finding, not a failure.
const UNDER_KNOWN := {
	"medieval/building_mine_blue": "the hill is a shell: the sole covers its foot, its slant shows from below",
	"medieval/building_church_blue": "three spots by the porch steps at a slant (not fixed)",
	"medieval/building_scaffolding": "open plank decks high up are seen from below at a slant",
	"medieval/building_destroyed": "two spots under the fallen wall at a slant (not fixed)",
	"medieval/building_bridge_B": "one spot under the ivy at a slant (not fixed)",
}
const UNDER_DIRS := [Vector3(0, 1, 0), Vector3(0.7071, 0.7071, 0), Vector3(-0.7071, 0.7071, 0), Vector3(0, 0.7071, 0.7071), Vector3(0, 0.7071, -0.7071)]
func _underside(space: PhysicsDirectSpaceState3D) -> Array:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for q in pos:
		lo = lo.min(q)
		hi = hi.max(q)
	var cells := {}
	var step := 0.25
	var x := lo.x + step * 0.5
	while x < hi.x:
		var z := lo.z + step * 0.5
		while z < hi.z:
			var p := Vector3(x, 0.0, z)
			var backs := 0
			var tri := -1
			for d: Vector3 in UNDER_DIRS:
				var r := _ray(space, p - d * 0.6, p + d * (hi.y + 1.0) * 1.5)
				if r.is_empty():
					continue
				var t: int = r["face_index"]
				var c := tcull[t]
				var front := tn[t].dot(d) < 0.0   # (the ray going up meets the front)
				if c == 2 or (c == 0 and front) or (c == 1 and not front) or tn[t] == Vector3.ZERO:
					continue
				backs += 1
				tri = t
			if backs >= 2:
				var key := Vector2i(floori(x), floori(z))
				if not cells.has(key):
					cells[key] = {"what": "open underneath", "at": p, "size": 1.0, "src": srcs[tsrc[tri]], "from": "below", "cam": [p - Vector3.UP, p], "n": 0}
				cells[key]["n"] += 1
			z += step
		x += step
	var out := []
	for k in cells:
		if cells[k]["n"] >= 2:   # (one spot in a metre: a ray down a seam)
			out.append(cells[k])
	return out


func _bfind(par: Dictionary, i: int) -> int:
	while par[i] != i:
		par[i] = par[par[i]]
		i = par[i]
	return i


# The first drawn triangle between two points, front or back ({} if none). The points and the hit's position are life
# size; the ray itself is cast at the target's size (RAY_SCALE). Where a sheet has a front and a back in one plane (a
# slate, a card), rounding picked which of the two was met: the one that faces the ray is what the game draws.
func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from * RAY_SCALE, to * RAY_SCALE, RAY_LAYER)
	q.hit_back_faces = true
	var r := space.intersect_ray(q)
	if r.is_empty():
		return r
	if tcull[r["face_index"]] == 0 and tn[r["face_index"]].dot(to - from) > 0.0:
		q.hit_back_faces = false
		var f := space.intersect_ray(q)
		if not f.is_empty() and tcull[f["face_index"]] != 1 and (f["position"] as Vector3).distance_to(r["position"]) < SHEET * RAY_SCALE:
			r = f
	r["position"] = (r["position"] as Vector3) / RAY_SCALE
	return r


# Cast rays at each point from all round. Returns where a camera sees the back of a single-sided face of this
# part (or any back face close to the point) first: "" if nowhere.
func _look(space: PhysicsDirectSpaceState3D, b: Node3D, pts: Array, n: Vector3, comp: int, ext: float) -> String:
	var hits := []
	last_cam = []
	for d in dirs:
		if n != Vector3.ZERO and absf(d.dot(n)) < 0.3:
			continue   # (along the hole's own plane)
		var seen := false
		for aim: Vector3 in pts:
			var p := aim + AIM_NUDGE
			for L in DIST:
				var o: Vector3 = p + d * L
				if o.y < 0.03:
					continue   # (under the ground)
				var r := _ray(space, o, p - d * maxf(ext * 2.0, 0.3))
				if r.is_empty() or (r["position"] as Vector3).y < 0.0:
					continue
				var t: int = r["face_index"]
				var front := tn[t].dot(d)   # > 0: the ray (going -d) meets the front
				var cull := tcull[t]
				if cull == 2 or (cull == 0 and front >= 0.0) or (cull == 1 and front <= 0.0):
					continue
				if tcomp[t] != comp and (r["position"] as Vector3).distance_to(p) > maxf(ext * 1.5, 0.05):
					continue
				# the camera must stand in open air: not inside the building's walls, not inside a solid
				if not _open_air(space, o, d, comp):
					continue
				if verbose:
					print("    ray from %s at %s meets the back of %s at %s (tri %s %s %s, same part %s)" % [_v(o), _v(p), srcs[tsrc[t]], _v(r["position"]), _v(pos[tv[t * 3]]), _v(pos[tv[t * 3 + 1]]), _v(pos[tv[t * 3 + 2]]), tcomp[t] == comp])
				if last_cam.is_empty():
					last_cam = [o, p]
				seen = true
				break
			if seen:
				break
		if seen:
			hits.append(_dir_name(d))
	if hits.size() < 2:
		return ""   # (one stray ray down a seam is not a hole)
	return ", ".join(hits)


static func _dir_name(d: Vector3) -> String:
	var s := []
	if d.y > 0.3:
		s.append("above")
	elif d.y < -0.3:
		s.append("below")
	if d.x > 0.3:
		s.append("+x")
	elif d.x < -0.3:
		s.append("-x")
	if d.z > 0.3:
		s.append("+z")
	elif d.z < -0.3:
		s.append("-z")
	return "/".join(s)


# A row's houses are solid as closed skins (border_solids.gd), and nothing is ever "inside" one of those to a physics query, so
# the test's camera stood in the houses. Every skin gets a filled shape as well, for this check only (they are all convex).
func _fill(b: Node3D) -> void:
	for cs: CollisionShape3D in b.get_node("Body").get_children():
		if cs.shape is ConcavePolygonShape3D:
			var corners := {}   # (each once: a hull can't be made of repeated ones)
			for v in (cs.shape as ConcavePolygonShape3D).get_faces():
				corners[v.snappedf(0.0005)] = true
			var hull := ConvexPolygonShape3D.new()
			hull.points = PackedVector3Array(corners.keys())
			var full := CollisionShape3D.new()
			full.shape = hull
			full.position = cs.position
			b.get_node("Body").add_child(full)


# A test camera at `o` stands in open air: not inside the building's walls (its collision), and not inside a
# drawn solid or shell: no two opposite rays from it both meet the back of a single-sided face first (a camera
# above an open pot sees backs only downward). The ground closes a box that has no bottom.
func _open_air(space: PhysicsDirectSpaceState3D, o: Vector3, _d: Vector3, _comp: int) -> bool:
	var pq := PhysicsPointQueryParameters3D.new()
	pq.position = o
	pq.collision_mask = 1
	if not space.intersect_point(pq, 1).is_empty():
		return false
	if not _reachable(o):
		return false
	var sq := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = CAM_CLEAR * RAY_SCALE
	sq.shape = ball
	sq.transform = Transform3D(Basis(), o * RAY_SCALE)
	sq.collision_mask = RAY_LAYER
	if not space.intersect_shape(sq, 1).is_empty():
		return false
	for i in 13:
		var both := true
		for a: Vector3 in [dirs[i], -dirs[i]]:
			var r := _ray(space, o, o + a * 4.0)
			var back := false
			if not r.is_empty() and (r["position"] as Vector3).y >= 0.0:
				var t: int = r["face_index"]
				back = tcull[t] != 2 and (tn[t].dot(a) > 0.0) == (tcull[t] == 0)
			elif not r.is_empty() or a.y < 0.0:
				back = false   # (the ground, seen from above)
			if not back:
				both = false
				break
		if both:
			return false
	return true


func _c(p: Vector3) -> String:
	return "%.3f,%.3f,%.3f" % [p.x, p.y, p.z]


func _flood() -> void:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for p in pos:
		lo = lo.min(p)
		hi = hi.max(p)
	lo -= Vector3.ONE * 0.8
	hi += Vector3.ONE * 0.8
	g_org = lo
	g_n = Vector3i(ceili((hi.x - lo.x) / VOX), ceili((hi.y - lo.y) / VOX), ceili((hi.z - lo.z) / VOX))
	g_cell = PackedByteArray()
	g_cell.resize(g_n.x * g_n.y * g_n.z)
	g_cell.fill(0)
	var step := VOX * 0.5
	for t in tv.size() / 3:
		var a := pos[tv[t * 3]]
		var u := pos[tv[t * 3 + 1]] - a
		var v := pos[tv[t * 3 + 2]] - a
		var nu := maxi(1, ceili(u.length() / step))
		var nv := maxi(1, ceili(v.length() / step))
		for i in nu + 1:
			for j in nv + 1 - (i * nv) / nu:
				var p := a + u * (float(i) / nu) + v * (float(j) / nv)
				var c := Vector3i(int((p.x - lo.x) / VOX), int((p.y - lo.y) / VOX), int((p.z - lo.z) / VOX))
				g_cell[(c.y * g_n.z + c.z) * g_n.x + c.x] = 1
	# the ground: nothing under y = 0 is air
	for y in g_n.y:
		if lo.y + (y + 0.5) * VOX < 0.0:
			for z in g_n.z:
				for x in g_n.x:
					g_cell[(y * g_n.z + z) * g_n.x + x] = 1
	var todo := PackedInt32Array()
	for y in g_n.y:
		for z in g_n.z:
			for x in g_n.x:
				if x == 0 or z == 0 or x == g_n.x - 1 or z == g_n.z - 1 or y == g_n.y - 1:
					var i := (y * g_n.z + z) * g_n.x + x
					if g_cell[i] == 0:
						g_cell[i] = 2
						todo.append(i)
	var sx := 1
	var sz := g_n.x
	var sy := g_n.x * g_n.z
	var k := 0
	while k < todo.size():
		var i := todo[k]
		k += 1
		var x := i % g_n.x
		var z := (i / sx / g_n.x) % g_n.z
		var y := i / sy
		for e in [[x > 0, -sx], [x < g_n.x - 1, sx], [z > 0, -sz], [z < g_n.z - 1, sz], [y > 0, -sy], [y < g_n.y - 1, sy]]:
			if e[0] and g_cell[i + e[1]] == 0:
				g_cell[i + e[1]] = 2
				todo.append(i + e[1])


# A camera here stands in air reached from outside (in it, or beside it if its own cell holds a face).
func _reachable(o: Vector3) -> bool:
	var c := Vector3i(int((o.x - g_org.x) / VOX), int((o.y - g_org.y) / VOX), int((o.z - g_org.z) / VOX))
	if c.x < 0 or c.y < 0 or c.z < 0 or c.x >= g_n.x or c.y >= g_n.y or c.z >= g_n.z:
		return true
	var v := g_cell[(c.y * g_n.z + c.z) * g_n.x + c.x]
	if v != 1:
		return v == 2
	for dy in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				var q := c + Vector3i(dx, dy, dz)
				if q.x >= 0 and q.y >= 0 and q.z >= 0 and q.x < g_n.x and q.y < g_n.y and q.z < g_n.z and g_cell[(q.y * g_n.z + q.z) * g_n.x + q.x] == 2:
					return true
	return false


# The box round one welded part and its triangle count (for --detail).
func _part_box(comp: int) -> String:
	var bx := AABB()
	var n := 0
	for t in tcomp.size():
		if tcomp[t] != comp:
			continue
		for c in 3:
			var p := pos[tv[t * 3 + c]]
			bx = AABB(p, Vector3.ZERO) if n == 0 and c == 0 else bx.expand(p)
		n += 1
	return "%s to %s, %d triangles" % [_v(bx.position), _v(bx.end), n]
